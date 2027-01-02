/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"sort"
	"strconv"
	"strings"
)

func isBag(v Val) bool {
	switch v.(type) {
	case *ListVal, *MapVal:
		return true
	}
	return false
}

// aggregate folds a map or a list. f is the call the error is located at,
// and base the path the answer is placed at.
func aggregate(ctx *Ctx, op string, f *FuncVal, base []string, data Val) Val {
	children := memberVals(data, ctx)

	if "sum" == op {
		var total Val = newInteger(0)
		for _, child := range children {
			total = arithNamed(ctx, "add", op, f, total, child)
			if total.Nil() {
				return total
			}
		}
		return total
	}

	if 0 == len(children) {
		return makeNilErrFull(ctx, "aggregate_empty", f, nil, op, nil)
	}

	want := 1
	if "least" == op {
		want = -1
	}

	var best *ScalarVal
	vals := []*ScalarVal{}
	for _, child := range children {
		c, cok := unpref(child).(*ScalarVal)
		if !cok {
			return makeNilErrFull(ctx, "invalid-arg", f, nil, op, nil)
		}
		vals = append(vals, c)
		// Numbers, or the values of one scalar type, which orders its own.
		t := typeOfKind(c.kind)
		if (nil == t && !arithKinds[c.kind]) ||
			(nil != best && (nil != t || nil != typeOfKind(best.kind)) && best.kind != c.kind) {
			return makeNilErrFull(ctx, "invalid-arg", f, nil, op, nil)
		}
		if nil == best {
			best = c
		} else if nil != t && want == t.order(c.peg.(string), best.peg.(string)) {
			best = c
		} else if nil == t && want == cmpNumeric(c, best) {
			best = c
		}
	}
	// Under a partial order the least is placed below every other value.
	if t := typeOfKind(best.kind); nil != t && nil != t.ordered {
		for _, c := range vals {
			if !t.ordered(best.peg.(string), c.peg.(string)) {
				return makeNilErrFull(ctx, "invalid-arg", f, nil, op, nil)
			}
		}
	}
	// The winner is returned as itself, so it keeps its own kind: the
	// least of a bag of bigdecimals is a bigdecimal.
	return clonePath(best, cp(base))
}

// joinVerdict is what a value can be to join: text it can fold, a
// settled value it never can, or something not settled yet.
type joinVerdict int

const (
	joinText joinVerdict = iota
	// A SETTLED value that will never become text: a map, a list, a
	// null. This is join_member, class conflict.
	joinNever
	// An unresolved kind, a top, a stable residue. NOT a join failure:
	// the call stays residual and generation reports mapval_no_gen,
	// class incomplete, as docs/trust.md requires.
	joinNotYet
)

// joinText renders a value the way `+` would, or reports that `+` would
// not take it at all. A pref member contributes its preferred value, and
// therefore that value's kind too.
func joinTextOf(v Val) (string, bool) {
	sv, ok := unpref(v).(*ScalarVal)
	if !ok || nil != sv.heldBy {
		return "", false
	}
	switch sv.kind {
	case KindString, KindPath, KindInteger, KindFloat,
		KindBigInteger, KindBigDecimal, KindBoolean:
		return primStr(sv.peg), true
	}
	if nil != typeOfKind(sv.kind) {
		return sv.peg.(string), true
	}
	return "", false
}

func joinMember(v Val) joinVerdict {
	u := unpref(v)
	if _, ok := joinTextOf(u); ok {
		return joinText
	}
	if isBag(u) {
		return joinNever
	}
	if sv, ok := u.(*ScalarVal); ok && KindNull == sv.kind {
		return joinNever
	}
	return joinNotYet
}

func joinSep(v Val) joinVerdict {
	u := unpref(v)
	if sv, ok := u.(*ScalarVal); ok {
		if KindString == sv.kind {
			return joinText
		}
		return joinNever
	}
	if isBag(u) {
		return joinNever
	}
	return joinNotYet
}

func joinPending(ctx *Ctx, args []Val) bool {
	data, ok := slotReads("join", 0, args[0])
	if !ok {
		// Not a bag at all: the call is refused rather than left waiting
		// for a settling that has already happened.
		return false
	}
	if 1 < len(args) && joinNotYet == joinSep(args[1]) {
		return true
	}
	for _, child := range memberVals(data, ctx) {
		if joinNotYet == joinMember(child) {
			return true
		}
	}
	return false
}

// joinBag is join(d, sep?). f is the call the error is located at, base
// the path the answer is placed at. sep is nil when the call wrote only
// the bag, which makes the separator "" and join(coll) concatenation.
func joinBag(ctx *Ctx, f *FuncVal, base []string, data, sep Val) Val {
	sepText := ""
	if nil != sep {
		sepText = textPeg(sep)
	}

	parts := []string{}
	for _, child := range memberVals(data, ctx) {
		u := unpref(child)
		text, ok := joinTextOf(u)
		if !ok {
			return makeNilErrFull(ctx, "join_member", f, nil, "join",
				map[string]string{"member": u.Canon()})
		}
		parts = append(parts, text)
	}

	out := newString(strings.Join(parts, sepText))
	out.path = cp(base)
	return out
}

func project(ctx *Ctx, f *FuncVal, base []string, data, key Val) Val {
	name := projectorName(key)
	if "" == name {
		return makeNilErrFull(ctx, "invalid-arg", f, nil, "pick", nil)
	}

	peg := []Val{}
	for _, child := range memberVals(data, ctx) {
		var got Val
		switch c := child.(type) {
		case *MapVal:
			got = c.peg[name]
		case *ListVal:
			if i, err := strconv.Atoi(name); nil == err &&
				0 <= i && i < len(c.peg) {
				got = c.peg[i]
			}
		}
		if nil == got {
			return makeNilErrFull(ctx, "pick_key", f, nil, "pick",
				map[string]string{"key": name})
		}
		peg = append(peg, foldMember(got, append(cp(base), strconv.Itoa(len(peg)))))
	}

	out := newList(peg)
	out.path = cp(base)
	return out
}

// projectorName is the member a key names, text or an index, and "" where
// there is no key. To sort, "" is the member itself, which is how a keyless
// descending sort is spelled.
func projectorName(key Val) string {
	if nil == key {
		return ""
	}
	if i, ok := key.(*ScalarVal).peg.(int64); ok {
		return strconv.FormatInt(i, 10)
	}
	return textPeg(key)
}

var sortDirections = map[string]int{"asc": 1, "desc": -1}

func sortDirection(v Val) (int, bool) {
	if nil == v {
		return 1, true
	}
	dir, known := sortDirections[textPeg(v)]
	return dir, known
}

// Text by code point, numbers by the exact comparator, the values of a
// scalar type by its own order, nothing else.
func sortDomain(v Val) (string, bool) {
	sv, ok := v.(*ScalarVal)
	if !ok {
		return "", false
	}
	if t := typeOfKind(sv.kind); nil != t {
		return t.name, true
	}
	if KindString == sv.kind {
		return "text", true
	}
	if !arithKinds[sv.kind] {
		return "", false
	}
	return "number", true
}

type sortRow struct {
	idx int
	val Val
	key *ScalarVal
}

// Twin of SortFuncVal in ts/src/val/AggFuncVal.ts.
func order(ctx *Ctx, f *FuncVal, base []string, data, key, dir Val) Val {
	name := projectorName(key)

	want, dirok := sortDirection(dir)
	if !dirok {
		return makeNilErrFull(ctx, "sort_dir", f, nil, "sort",
			map[string]string{"dir": dir.Canon()})
	}

	rows := []sortRow{}
	domain := ""

	for _, child := range memberVals(data, ctx) {
		at := child
		if "" != name {
			at = nil
			switch c := child.(type) {
			case *MapVal:
				at = c.peg[name]
			case *ListVal:
				if i, err := strconv.Atoi(name); nil == err &&
					0 <= i && i < len(c.peg) {
					at = c.peg[i]
				}
			}
			if nil == at {
				return makeNilErrFull(ctx, "sort_key", f, nil, "sort",
					map[string]string{"key": name})
			}
		}

		u := unpref(at)
		found, ok := sortDomain(u)
		if !ok || ("" != domain && found != domain) {
			return makeNilErrFull(ctx, "sort_domain", f, nil, "sort",
				map[string]string{"member": u.Canon()})
		}

		domain = found
		rows = append(rows, sortRow{len(rows), child, u.(*ScalarVal)})
	}

	// The source index breaks every tie, so the order is TOTAL and
	// sort.Slice cannot reorder equals.
	sort.Slice(rows, func(i, j int) bool {
		c := 0
		if "text" == domain {
			c = strings.Compare(rows[i].key.peg.(string), rows[j].key.peg.(string))
		} else if "number" == domain {
			c = cmpNumeric(rows[i].key, rows[j].key)
		} else {
			c = scalarTypeNamed(domain).order(rows[i].key.peg.(string), rows[j].key.peg.(string))
		}
		if 0 == c {
			return rows[i].idx < rows[j].idx
		}
		return 0 > want*c
	})

	// Under a partial order each value must be placed against the next.
	if t := scalarTypeNamed(domain); nil != t && nil != t.ordered {
		for i := 1; i < len(rows); i++ {
			if !t.ordered(rows[i-1].key.peg.(string), rows[i].key.peg.(string)) {
				return makeNilErrFull(ctx, "sort_domain", f, nil, "sort",
					map[string]string{"member": rows[i].key.Canon()})
			}
		}
	}

	peg := []Val{}
	for _, row := range rows {
		peg = append(peg, foldMember(row.val, append(cp(base), strconv.Itoa(len(peg)))))
	}

	out := newList(peg)
	out.path = cp(base)
	return out
}

// A member a fold answers is a value read, as a reference's copy is: its
// own relative reads stay where it was read.
func foldMember(v Val, at []string) Val {
	out := asData(clonePath(v, at), true)
	out.setRereads(nil)
	return out
}
