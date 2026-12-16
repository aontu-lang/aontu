/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"math/big"
	"slices"
	"strings"
)

// PlaceVal is the hole.
type PlaceVal struct {
	base
}

func newPlace() *PlaceVal {
	p := &PlaceVal{}
	p.site.sp = unsited
	return p
}

func (p *PlaceVal) Canon() string { return "_" }

// A hole admits everything, so nothing sits above it -- the same
// answer TOP gives, for the same reason.
func (p *PlaceVal) superior() Val { return p }

// Silent, exactly as TopVal.Gen is: the enclosing bag decides whether
// an unfilled hole is an error (a direct child) or dropped (under a
// pref or optional subtree).
func (p *PlaceVal) Gen(ctx *Ctx) (any, error) { return nil, nil }

// A hole left unbound stands for any value, as the definition reads an
// unused declaration's body: against TOP it waits, never done, so a call
// holding it is never made around it.
func (p *PlaceVal) Unify(peer Val, ctx *Ctx) Val {
	if peer == nil || isTop(peer) {
		p.notdone()
		return p
	}
	return peer
}

func boundArgStart(fv *FuncVal) int {
	return boundFrom(fv.name)
}

// The calls whose arguments from the second on are templates.
func boundFrom(name string) int {
	if "pack" == name || "filter" == name || "emit" == name ||
		"each" == name || "apply" == name {
		return 1
	}
	return int(^uint(0) >> 1) // max int
}

// outerCall is an `outer` call of the arity its declaration admits.
func outerCall(v Val) (*FuncVal, bool) {
	f, ok := v.(*FuncVal)
	return f, ok && "outer" == f.name && len(f.peg) <= 1
}

func isOuterCall(v Val) bool {
	_, ok := outerCall(v)
	return ok
}

// outerUp is the generator an `outer` call names, counted out from the
// nearest (`_` is 0); false for a count that is not written as one.
func outerUp(v Val) (int, bool) {
	f, ok := outerCall(v)
	if !ok {
		return 0, false
	}
	if 0 == len(f.peg) {
		return 1, true
	}
	if !writtenCount(f.peg[0]) {
		return 0, false
	}
	switch n := f.peg[0].(*ScalarVal).peg.(type) {
	case int64:
		return int(n), true
	case *big.Int:
		if n.IsInt64() {
			return int(n.Int64()), true
		}
	}
	return maxLevel, true
}

func writtenCount(up Val) bool {
	sv, ok := up.(*ScalarVal)
	if !ok {
		return false
	}
	switch n := sv.peg.(type) {
	case int64:
		return KindInteger == sv.kind && 0 <= n
	case *big.Int:
		return 0 <= n.Sign()
	}
	return false
}

// maxLevel stands for a count past any nesting a document can write.
const maxLevel = int(^uint(0) >> 1)

// holeAt is the generator a hole or an `outer` call names, as outerUp.
func holeAt(v Val) (int, bool) {
	if _, ok := v.(*PlaceVal); ok {
		return 0, true
	}
	return outerUp(v)
}

// countRefused refuses an `outer` count that is not written as one.
func countRefused(ctx *Ctx, f *FuncVal, up Val, attempt string) *NilVal {
	sig := funcSig["outer"]
	return makeNilErrFull(ctx, "func_arg", f, up, attempt, map[string]string{
		"func": sig.Name,
		"sig":  renderSig(sig),
		"arg":  sig.Args[0].Name,
		"argn": "1",
		"got":  up.Canon(),
	})
}

// outerFunc is an `outer` call that resolves: with a written count, or
// none, one no generator filled. Twin of ts/src/val/OuterFuncVal.ts.
func outerFunc(ctx *Ctx, f *FuncVal, args []Val) Val {
	if 0 == len(args) || writtenCount(args[0]) {
		return makeNilErrFull(ctx, "hole_unbound", f, nil, "parse", nil)
	}
	return countRefused(ctx, f, args[0], "")
}

// strayOuter is whether a named table holds an `outer` that counts past
// the generators in it: no generator around the emit that uses it fills one.
func strayOuter(v Val, level int) bool {
	if _, ok := outerCall(v); ok {
		up, written := outerUp(v)
		return !written || level <= up
	}
	from := maxLevel
	if f, ok := v.(*FuncVal); ok {
		from = boundFrom(f.name)
	}
	for i, c := range partsOf(v) {
		inner := level
		if from <= i {
			inner++
		}
		if strayOuter(c, inner) {
			return true
		}
	}
	return false
}

// unboundHole finds a hole nothing binds where it is written (ruling
// 34): one outside the template of a generator, an apply or a filter's
// condition, one in a spread's template, and a name whose body holds
// one, though not as an emit's table. It is reported at the member it
// is written in.
func unboundHole(ctx *Ctx, root Val) *NilVal {
	decls := map[string]Val{}
	declsIn(root, decls, map[Val]bool{})
	holed := map[string]bool{}
	tables := map[string]bool{}
	for key, body := range decls {
		level := 1
		if f, ok := body.(*FuncVal); ok && "emit" == f.name {
			level = 0
		}
		tables[key] = strayOuter(body, level)
	}
	for grew := true; grew; {
		grew = false
		for key, body := range decls {
			if holed[key] {
				continue
			}
			if hole, _ := looseIn(body, holed, tables, 0, nil, false); nil != hole {
				holed[key] = true
				grew = true
			}
		}
	}
	hole, path := looseIn(root, holed, tables, 0, nil, false)
	if nil == hole {
		return nil
	}
	var n *NilVal
	if _, written := outerUp(hole); !written && isOuterCall(hole) {
		n = countRefused(ctx, hole.(*FuncVal), hole.(*FuncVal).peg[0], "parse")
	} else {
		n = makeNilErrFull(ctx, "hole_unbound", hole, nil, "parse", nil)
	}
	n.path = path
	return n
}

// An unknown name, a wrong count or a spread among the arguments is refused
// wherever it stands, even where a trial or maybe would read it as admitting
// nothing (decision 77 of sketch/DEFINITION.0.md). A declaration's body
// counts, reported where it is declared, and of several the least by path is
// reported.
func unknownCall(ctx *Ctx, root Val) *NilVal {
	var found []refusedAt
	seen := map[Val]bool{}
	refusedCallIn(root, nil, false, seen, &found)
	for _, d := range declBodies(root) {
		refusedCallIn(d.body, d.path, true, seen, &found)
	}
	var least *refusedAt
	for i := range found {
		if nil == least || strings.Join(found[i].path, "\x00") < strings.Join(least.path, "\x00") {
			least = &found[i]
		}
	}
	if nil == least {
		return nil
	}
	least.nil.path = least.path
	ctx.adderr(least.nil)
	return least.nil
}

type refusedAt struct {
	nil  *NilVal
	path []string
}

// `maybe()` is how canon writes an absence, so it is read back as one.
func refusedCall(n *NilVal) bool {
	return "unknown_function" == n.why ||
		("invalid-arg" == n.why && nil != n.refusedCall) ||
		("func_arity" == n.why &&
			!(nil != n.refusedCall && "maybe" == n.refusedCall.name && 0 == len(n.refusedCall.peg)))
}

type callStep struct {
	v     Val
	path  []string
	calls bool
}

// Both walks keep their own stack, as the TypeScript port must: a document
// may nest deeper than the host's stack, and the order is the recursive one.
func refusedCallIn(start Val, startPath []string, startCalls bool, seen map[Val]bool, found *[]refusedAt) {
	stack := []callStep{{start, startPath, startCalls}}
	for 0 < len(stack) {
		top := stack[len(stack)-1]
		stack = stack[:len(stack)-1]
		v, path, calls := top.v, top.path, top.calls
		if nil == v || seen[v] {
			continue
		}
		seen[v] = true
		step := func(k string) []string {
			if calls {
				return path
			}
			return append(path[:len(path):len(path)], k)
		}
		var next []callStep
		switch n := v.(type) {
		case *NilVal:
			if refusedCall(n) {
				*found = append(*found, refusedAt{n, path})
			} else if nil != n.refusedCall {
				next = append(next, callStep{n.refusedCall, path, calls})
			}
		case *FuncVal:
			for _, a := range n.peg {
				next = append(next, callStep{a, path, true})
			}
		case *MapVal:
			for _, k := range n.keys {
				if !slices.Contains(n.aliasKeys, k) {
					next = append(next, callStep{n.peg[k], step(k), calls})
				}
			}
			next = append(next, callStep{n.spread, path, calls})
		case *ListVal:
			for i, e := range n.peg {
				next = append(next, callStep{e, step(itoa(i)), calls})
			}
			next = append(next, callStep{n.spread, path, calls})
		default:
			switch v.(type) {
			case *ConstraintVal, *PlusOpVal:
				calls = true
			}
			for _, c := range partsOf(v) {
				next = append(next, callStep{c, path, calls})
			}
		}
		for i := len(next) - 1; 0 <= i; i-- {
			stack = append(stack, next[i])
		}
	}
}

type declBody struct {
	body Val
	path []string
}

func declBodies(start Val) []declBody {
	var out []declBody
	seen := map[Val]bool{}
	stack := []declBody{{start, nil}}
	for 0 < len(stack) {
		top := stack[len(stack)-1]
		stack = stack[:len(stack)-1]
		v, path := top.body, top.path
		if nil == v || seen[v] {
			continue
		}
		seen[v] = true
		var next []declBody
		if m, ok := v.(*MapVal); ok {
			for _, k := range m.aliasKeys {
				out = append(out, declBody{m.peg[k], path})
			}
			for _, k := range m.keys {
				if !slices.Contains(m.aliasKeys, k) {
					next = append(next, declBody{m.peg[k], append(path[:len(path):len(path)], k)})
				}
			}
			next = append(next, declBody{m.spread, path})
		} else {
			for _, c := range partsOf(v) {
				next = append(next, declBody{c, path})
			}
		}
		for i := len(next) - 1; 0 <= i; i-- {
			stack = append(stack, next[i])
		}
	}
	return out
}

// tableNames are the names an emit takes as its table whose bodies are
// written as a map or a list: each is left as written, as the body of
// `emit(_, t)` is.
func tableNames(root Val) map[string]bool {
	decls := map[string]Val{}
	declsIn(root, decls, map[Val]bool{})
	out := map[string]bool{}
	seen := map[Val]bool{}
	stack := []Val{root}
	for 0 < len(stack) {
		v := stack[len(stack)-1]
		stack = stack[:len(stack)-1]
		if nil == v || seen[v] {
			continue
		}
		seen[v] = true
		call, _ := v.(*FuncVal)
		if n, ok := v.(*NilVal); ok && nil != n.refusedCall {
			call = n.refusedCall
		}
		if nil != call && "emit" == call.name && 1 < len(call.peg) && namedRef(call.peg[1]) {
			key, _ := call.peg[1].(*RefVal).aliasKey()
			switch decls[key].(type) {
			case *MapVal, *ListVal:
				out[key] = true
			}
		}
		stack = append(stack, partsOf(v)...)
	}
	return out
}

func declsIn(v Val, decls map[string]Val, seen map[Val]bool) {
	if nil == v || seen[v] {
		return
	}
	seen[v] = true
	if m, ok := v.(*MapVal); ok {
		for _, k := range m.aliasKeys {
			decls[k] = m.peg[k]
		}
	}
	for _, c := range partsOf(v) {
		declsIn(c, decls, seen)
	}
}

func partsOf(v Val) []Val {
	switch n := v.(type) {
	case *MapVal:
		parts := make([]Val, 0, len(n.keys)+1)
		for _, k := range n.keys {
			parts = append(parts, n.peg[k])
		}
		return append(parts, n.spread)
	case *ListVal:
		return append(append([]Val{}, n.peg...), n.spread)
	case *FuncVal:
		return n.peg
	case *NilVal:
		if nil != n.refusedCall {
			return n.refusedCall.peg
		}
	case *ConstraintVal:
		return n.asWritten
	case *ConjunctVal:
		return n.peg
	case *DisjunctVal:
		return n.peg
	case *PlusOpVal:
		return n.peg
	case *PrefVal:
		return []Val{n.peg}
	}
	return nil
}

// The path steps through members only: a list or a map inside a call's
// arguments is no member, and the engines shape those differently.
// `level` counts the templates `v` stands in.
func looseIn(v Val, holed map[string]bool, tables map[string]bool, level int, path []string, calls bool) (Val, []string) {
	step := func(k string) []string {
		if calls {
			return path
		}
		return append(path[:len(path):len(path)], k)
	}
	_, isOuter := outerCall(v)
	if up, ok := holeAt(v); ok || isOuter {
		if ok && up < level {
			return nil, nil
		}
		return v, path
	}
	switch n := v.(type) {
	case *RefVal:
		if key, named := n.aliasKey(); named && holed[key] {
			return n, path
		}
		return nil, nil
	case *FuncVal:
		from := boundFrom(n.name)
		for i, a := range n.peg {
			if "emit" == n.name && 1 == i && namedRef(a) {
				if key, _ := a.(*RefVal).aliasKey(); tables[key] {
					return a, path
				}
				continue
			}
			inner := level
			if from <= i {
				inner++
			}
			if hole, at := looseIn(a, holed, tables, inner, path, true); nil != hole {
				return hole, at
			}
		}
		return nil, nil
	case *NilVal:
		if nil != n.refusedCall {
			return looseIn(n.refusedCall, holed, tables, level, path, calls)
		}
		return nil, nil
	case *MapVal:
		for _, k := range n.keys {
			if slices.Contains(n.aliasKeys, k) {
				continue
			}
			if hole, at := looseIn(n.peg[k], holed, tables, level, step(k), calls); nil != hole {
				return hole, at
			}
		}
		return looseIn(n.spread, holed, tables, 0, path, calls)
	case *ListVal:
		for i, e := range n.peg {
			if hole, at := looseIn(e, holed, tables, level, step(itoa(i)), calls); nil != hole {
				return hole, at
			}
		}
		return looseIn(n.spread, holed, tables, 0, path, calls)
	case *ConstraintVal, *PlusOpVal:
		calls = true
	}
	for _, c := range partsOf(v) {
		if hole, at := looseIn(c, holed, tables, level, path, calls); nil != hole {
			return hole, at
		}
	}
	return nil, nil
}

func namedRef(v Val) bool {
	rv, ok := v.(*RefVal)
	if !ok {
		return false
	}
	_, named := rv.aliasKey()
	return named
}

// A call waits on a hole outside its container arguments, which fill their own.
func waitsOnHole(v Val) bool { return holeIn(v, false) }

func holeIn(v Val, bags bool) bool {
	switch n := v.(type) {
	case *PlaceVal:
		return true
	case *FuncVal:
		bound := boundArgStart(n)
		for i, a := range n.peg {
			if bound <= i {
				break
			}
			if holeIn(a, bags) {
				return true
			}
		}
	case *PlusOpVal:
		for _, a := range n.peg {
			if holeIn(a, bags) {
				return true
			}
		}
	case *ConjunctVal:
		for _, a := range n.peg {
			if holeIn(a, bags) {
				return true
			}
		}
	case *DisjunctVal:
		for _, a := range n.peg {
			if holeIn(a, bags) {
				return true
			}
		}
	case *PrefVal:
		return holeIn(n.peg, bags)
	case *ConstraintVal:
		if nil != n.pending {
			return slices.ContainsFunc(n.pending.args, func(a Val) bool { return holeIn(a, bags) })
		}
	case *MapVal:
		for _, k := range n.keys {
			if bags && holeIn(n.peg[k], bags) {
				return true
			}
		}
	case *ListVal:
		for _, e := range n.peg {
			if bags && holeIn(e, bags) {
				return true
			}
		}
	}
	return false
}

// fillPlace binds each hole an instance's template holds to the value it
// is made from, and each `outer` a nested generator's template holds that
// counts out to this one: a hole there is that generator's own.
func fillPlace(v Val, fill Val) Val {
	return fillAt(v, fill, 0)
}

func fillAt(v Val, fill Val, level int) Val {
	if up, ok := holeAt(v); ok && level == up {
		// A FILL IS A POSITION: the hole knows where it sits in the
		// instance, the datum arriving in it does not. Mirrors
		// fillPlace in ts/src/val/PlaceVal.ts.
		out := clonePath(fill, cp(v.vpath()))
		out.setvpath(cp(v.vpath()))
		return out
	}
	if !fillsAt(v, level) {
		return v
	}

	switch n := v.(type) {
	case *FuncVal:
		out := *n
		out.peg = fillAtArgs(n.peg, fill, level, boundArgStart(n))
		out.dc = 0
		return &out
	case *PlusOpVal:
		out := *n
		out.peg = fillAtEach(n.peg, fill, level)
		out.dc = 0
		return &out
	case *ConjunctVal:
		out := *n
		out.peg = fillAtEach(n.peg, fill, level)
		out.dc = 0
		return &out
	case *DisjunctVal:
		out := *n
		out.peg = fillAtEach(n.peg, fill, level)
		out.dc = 0
		return &out
	case *PrefVal:
		out := *n
		out.peg = fillAt(n.peg, fill, level)
		out.dc = 0
		return &out
	case *ConstraintVal:
		// A waiting bound reads its arguments from `pending`.
		out := *n
		out.pending = &constraintPending{atom: n.pending.atom, args: fillAtEach(n.pending.args, fill, level)}
		return &out
	case *MapVal:
		out := *n
		out.keys = cp(n.keys)
		out.peg = map[string]Val{}
		for _, k := range n.keys {
			out.peg[k] = fillAt(n.peg[k], fill, level)
		}
		out.dc = 0
		return &out
	case *ListVal:
		out := *n
		out.peg = fillAtEach(n.peg, fill, level)
		out.dc = 0
		return &out
	}

	// UNREACHABLE: fillsAt answered true, which it does only for the
	// kinds this switch covers; the return is here because Go needs one.
	return v //coverage:ignore fillsAt true implies a case above
}

// fillsAt is whether fillAt has a hole to fill in v: holeIn with bags,
// reaching into a generator's template one level further out.
func fillsAt(v Val, level int) bool {
	if up, ok := holeAt(v); ok && level == up {
		return true
	}
	// A count is read as written, so no fill reaches into one.
	if _, ok := outerCall(v); ok {
		return false
	}
	in := func(a Val) bool { return fillsAt(a, level) }
	switch n := v.(type) {
	case *FuncVal:
		bound := boundArgStart(n)
		for i, a := range n.peg {
			inner := level
			if bound <= i {
				inner++
			}
			if fillsAt(a, inner) {
				return true
			}
		}
	case *PlusOpVal:
		return slices.ContainsFunc(n.peg, in)
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, in)
	case *DisjunctVal:
		return slices.ContainsFunc(n.peg, in)
	case *PrefVal:
		return fillsAt(n.peg, level)
	case *ConstraintVal:
		return nil != n.pending && slices.ContainsFunc(n.pending.args, in)
	case *MapVal:
		for _, k := range n.keys {
			if fillsAt(n.peg[k], level) {
				return true
			}
		}
	case *ListVal:
		return slices.ContainsFunc(n.peg, in)
	}
	return false
}

func fillAtEach(vals []Val, fill Val, level int) []Val {
	return fillAtArgs(vals, fill, level, len(vals))
}

// fillAtArgs fills the first `bound` values at `level` and the rest, a
// generator's templates, one level further in.
func fillAtArgs(vals []Val, fill Val, level int, bound int) []Val {
	out := make([]Val, 0, len(vals))
	for i, v := range vals {
		if bound <= i {
			out = append(out, fillAt(v, fill, level+1))
			continue
		}
		out = append(out, fillAt(v, fill, level))
	}
	return out
}

func holdsStaged(v Val) bool {
	switch n := v.(type) {
	case *FuncVal:
		if stagedFuncs[n.name] {
			return true
		}
		for _, a := range n.peg {
			if holdsStaged(a) {
				return true
			}
		}
	case *ConjunctVal:
		for _, t := range n.peg {
			if holdsStaged(t) {
				return true
			}
		}
	case *DisjunctVal:
		for _, t := range n.peg {
			if holdsStaged(t) {
				return true
			}
		}
	case *PrefVal:
		return holdsStaged(n.peg)
	case *MapVal:
		for _, k := range n.keys {
			if holdsStaged(n.peg[k]) {
				return true
			}
		}
		return holdsStaged(n.spread)
	case *ListVal:
		for _, e := range n.peg {
			if holdsStaged(e) {
				return true
			}
		}
		return holdsStaged(n.spread)
	case *PlusOpVal:
		for _, a := range n.peg {
			if holdsStaged(a) {
				return true
			}
		}
	}
	return false
}
