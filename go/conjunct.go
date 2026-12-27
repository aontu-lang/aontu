/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"slices"
	"sort"
	"strings"
)

// ConjunctVal is the unification (&) of its terms.
type ConjunctVal struct {
	base
	peg []Val
	// waits: a residual's meet before its definition has assembled.
	waits bool
	// left: what a kind refused, left as written for the copies: no progress.
	left bool
	// unmarked: this spread template without its marks (unmarkedTemplate).
	unmarked Val
	// chained: one step of an `&` chain as the parser read it, no parenthesis around it yet.
	chained bool
	// infix: made by `&`, whatever parenthesis is around it.
	infix bool
	// clash: the bare open() and the close() one chain writes: a conflict where it stands.
	clash []Val
	own   bool
}

// waitingMeet is the meet of a value that waits with its peer, standing where the value is written.
func waitingMeet(v, peer Val, path []string) *ConjunctVal {
	held := newConjunct([]Val{v, peer})
	held.path = cp(path)
	held.site.sp, held.site.spu, held.site.url, held.site.src = v.pos(), v.posu(), v.srcurl(), v.srctext()
	return held
}

func newConjunct(terms []Val) *ConjunctVal {
	c := &ConjunctVal{peg: terms}
	c.site.sp = -1
	return c
}

func (c *ConjunctVal) cjo() int      { return 40000 }
func (c *ConjunctVal) superior() Val { return top() }

func (c *ConjunctVal) Canon() string {
	terms, parts := spelled(c.peg, junctChildCanon)
	return strings.Join(meetOrder(terms, parts), "&")
}

// spelled is a meet's terms with their texts, where they have one.
func spelled(peg []Val, text func(Val) string) ([]Val, []string) {
	terms := make([]Val, 0, len(peg))
	parts := make([]string, 0, len(peg))
	for _, t := range peg {
		if s := text(t); "" != s {
			terms = append(terms, t)
			parts = append(parts, s)
		}
	}
	return terms, parts
}

// templateKey is a template's canon, the pending links canon leaves out, and its seals, which canon
// leaves out too.
func templateKey(cj Val) string {
	key := cj.Canon()
	links := []Val{cj}
	if c, ok := cj.(*ConjunctVal); ok {
		links = c.peg
	}
	for _, t := range links {
		if l, ok := t.(*PendingLinkVal); ok {
			key += "\x00"
			if nil != l.tval {
				key += l.tval.Canon()
			}
		}
	}
	return key + sealsOf(cj, "", true)
}

// sealsOf is each seal a value holds, by its place: a sealed bag, and a seal that arrives. lent tells one a
// copy lifts.
func sealsOf(v Val, at string, lent bool) string {
	out := ""
	seal := func(lifts bool) {
		if lent && lifts {
			out += "\x03" + at
		} else {
			out += "\x01" + at
		}
	}
	kids := func(peg []Val) {
		for i, t := range peg {
			out += sealsOf(t, at+"\x02"+itoa(i), lent)
		}
	}
	switch n := v.(type) {
	case *MapVal:
		if n.closed {
			seal(n.lent)
		}
		for _, k := range sortedKeys(n.peg) {
			out += sealsOf(n.peg[k], at+"\x02"+k, lent)
		}
		out += sealsOf(n.spread, at+"\x02&", lent)
	case *ListVal:
		if n.closed {
			seal(n.lent)
		}
		kids(n.peg)
		out += sealsOf(n.spread, at+"\x02&", lent)
	case *FuncVal:
		if n.arrives {
			seal(n.lent)
		}
		kids(n.peg)
	case *ConjunctVal:
		kids(n.peg)
	case *DisjunctVal:
		kids(n.peg)
	case *RecurseVal:
		out = strings.Join(n.calls, ",")
	case *PrefVal:
		out += sealsOf(n.peg, at+"\x02", lent)
	}
	return out
}

// spreadText is a bag's template as canon writes it, where it has a text.
func spreadText(sp Val, members bool, text func(Val) string) string {
	if nil == sp {
		return ""
	}
	s := text(sp)
	if "" == s {
		return ""
	}
	if members {
		return "&:" + s + ","
	}
	return "&:" + s
}

// meetOrder: a meet is one value whatever order its terms were met in, so
// terms of one rank are written in code-point order.
func meetOrder(terms []Val, parts []string) []string {
	idx := make([]int, len(terms))
	for i := range idx {
		idx[i] = i
	}
	sort.SliceStable(idx, func(a, b int) bool {
		ca, cb := terms[idx[a]].cjo(), terms[idx[b]].cjo()
		if ca != cb {
			return ca < cb
		}
		return parts[idx[a]] < parts[idx[b]]
	})
	out := make([]string, len(parts))
	for i, j := range idx {
		out[i] = parts[j]
	}
	return out
}

func junctChildCanon(v Val) string {
	switch t := v.(type) {
	case *ConjunctVal:
		if len(t.peg) > 1 {
			return "(" + CanonRiders(t) + ")"
		}
	case *DisjunctVal:
		if len(t.peg) > 1 {
			return "(" + CanonRiders(t) + ")"
		}
	}
	return CanonRiders(v)
}

func (c *ConjunctVal) Gen(ctx *Ctx) (any, error) {
	if con, bag, ok := sizingResidue(c); ok && nil == con.pending {
		settled := con.settleContainer(bag, ctx)
		if n, isNil := settled.(*NilVal); isNil {
			if nil != ctx {
				ctx.adderr(n)
				if ctx.collect {
					return nil, nil
				}
				return nil, &AontuError{
					Msg: n.FullMessage(ctx.src, ctx.file, ctx.texts), Code: n.why}
			}
			return nil, &AontuError{Msg: n.FullMessage("", "", nil), Code: n.why}
		}
		return settled.Gen(ctx)
	}
	if rec := unexpanded(c); nil != rec {
		return rec.Gen(ctx)
	}

	// An unresolved conjunct is not a concrete value. Code mirrors TS
	// ConjunctVal.gen ('conjunct').
	return nil, residueWalkOn(ctx, c, "conjunct")
}

func (c *ConjunctVal) Unify(peer Val, ctx *Ctx) Val {
	if peer == nil {
		peer = top()
	}
	if nil != c.clash {
		return makeNilErr(ctx, "seal_clash", c.clash[0], c.clash[1])
	}
	// The conjunct's members are driven at the conjunct's own location
	// (TS folds with the same undescended ctx).
	slot := ctx.slot
	at := c.path
	if 0 == len(at) {
		at = slot
	}

	var carried []Val
	c.peg = norm(c.peg, &carried, isTop(peer))
	terms := c.peg

	if dataBag(peer) && sealsOwn(ctx, terms) {
		if alone := c.apart(terms, peer, ctx); nil != alone {
			return alone
		}
	}

	// A value and its checks meet a disjunction as one: term by term, each would take every arm.
	if dj, ok := peer.(*DisjunctVal); ok && 1 < len(terms) && !slices.ContainsFunc(terms, drives) {
		return dj.Unify(c, ctx)
	}

	var data, lit Val
	if i := slices.IndexFunc(terms, dataBag); 0 <= i {
		data = terms[i]
	}
	if slices.ContainsFunc(terms, chooses) {
		if i := slices.IndexFunc(terms, func(t Val) bool { return isBag(t) && !dataBag(t) }); 0 <= i {
			lit = terms[i]
		}
	}
	// A default that settles does so with what the rest of the meet may supply in view.
	apart := func(before, after []Val, a, b Val) Val {
		meet := func() Val {
			ctx.slot = slot
			return unite(ctx, a, b)
		}
		if !ctx.settle {
			return meet()
		}
		return ctx.holdRest(at, slices.Concat(before, after), meet)
	}
	upeer := make([]Val, len(terms))
	for i, t := range terms {
		if t.Dc() == DONE && isTop(peer) {
			upeer[i] = t
		} else if (nil != data || nil != lit) && (ownTerms(t) || chooses(t)) {
			upeer[i] = ctx.holdBeside(at, data, lit, func() Val { return apart(terms[:i], terms[i+1:], t, peer) })
		} else {
			upeer[i] = apart(terms[:i], terms[i+1:], t, peer)
		}
		if upeer[i].Nil() {
			return upeer[i]
		}
	}

	upeer = norm(upeer, &carried, false)

	var outvals []Val
	open, unmet := false, false
	if len(upeer) == 0 {
		return top()
	}
	t0 := upeer[0]
	for pI := 0; pI < len(upeer); pI++ {
		var t1 Val
		if pI+1 < len(upeer) {
			t1 = upeer[pI+1]
		}
		if t1 == nil {
			outvals = append(outvals, t0)
			continue
		}
		// A path that waits stays apart from the term beside it.
		if isRef(t0) != isRef(t1) {
			outvals = append(outvals, t0)
			t0 = t1
			continue
		}
		if rec, ok := t0.(*RecurseVal); ok && closes(t1) {
			t0 = clonePath(rec, rec.path)
			t0.(*RecurseVal).uncopied()
		}
		// A close() a term that is no bag would drop seals the bag met before it, or waits for one to come.
		if closes(t1) && !bagOrDrives(t0) {
			if bagI := lastBag(outvals); 0 <= bagI {
				ctx.slot = slot
				outvals[bagI] = unite(ctx, outvals[bagI], t1)
			} else if slices.ContainsFunc(outvals, pending) {
				outvals = append(outvals, t0)
				t0 = t1
			} else {
				unmet = true
			}
			continue
		}
		if closes(t0) && !bagOrDrives(t1) && slices.ContainsFunc(outvals, pending) {
			outvals = append(outvals, t0)
			t0 = t1
			continue
		}
		u0, u1 := c.unheld(t0, t1), c.unheld(t1, t0)
		val := apart(outvals, upeer[pI+2:], u0, u1)
		_, t0dj := t0.(*DisjunctVal)
		_, t1dj := t1.(*DisjunctVal)
		_, _, residue := sizingResidue(val)
		cj, ok := val.(*ConjunctVal)
		moved := residue && !sameTerms(cj, u0, u1)
		if ok && !moved && (cj.left || !t0dj && !t1dj || sameTerms(cj, u0, u1)) {
			// A conjunct answer is no progress, unless it is a sizing
			// residue of other terms: a decided disjunction or one level
			// of an expanded recursion is the meet so far.
			open = open || cj.waits
			outvals = append(outvals, t0)
			t0 = t1
		} else if val.Nil() {
			return val
		} else {
			t0 = val
		}
	}

	if unmet {
		for i, v := range outvals {
			outvals[i] = shutLater(v)
		}
	}

	var out Val
	switch len(outvals) {
	case 0: //coverage:ignore a fold over >=1 term always appends
		out = top()
	case 1:
		out = outvals[0]
	default:
		nc := newConjunct(outvals)
		// The re-wrap lives where the fold ran (TS builds its wrapper
		// with the ctx, which stamps the path): budget_passes names a
		// still-refining node by this path, so a pathless wrapper
		// reported `$` where TypeScript reports the node's location.
		nc.path = cp(c.path)
		nc.site.sp, nc.site.spu, nc.site.url, nc.site.src = c.site.sp, c.site.spu, c.site.url, c.site.src
		nc.own = c.own
		out = nc
	}
	// Only the terms left after the fold decide, and a residual still
	// waiting for its definition keeps the meet open.
	done := !open
	for _, v := range outvals {
		done = done && v.Dc() == DONE
	}
	if done {
		out.setDc(DONE)
	} else {
		out.setDc(c.dc + 1)
	}

	// Marks propagate from the conjunct and its terms to the result, so
	// e.g. type({}) & {y:1} stays a type value (excluded from gen).
	mt := c.mtype || peer.markedType()
	mh := c.mhide || peer.markedHide()
	for _, t := range upeer {
		mt = mt || t.markedType()
		mh = mh || t.markedHide()
	}
	if mt {
		out.setMarkType(true)
	}
	if mh {
		out.setMarkHide(true)
	}
	// A meet flattened in leaves its riders on the whole.
	for _, cv := range carried {
		out = rideOn(ctx, out, cv, nil)
	}
	return out
}

// unheld: a rider lands on a copy of a term the meet holds, as a `+` writes it.
func (c *ConjunctVal) unheld(t, other Val) Val {
	if (rides(other) || nil != other.declRec()) && slices.Contains(c.peg, t) {
		return clonePath(t, t.vpath())
	}
	return t
}

// sealsOwn reports whether a directive seals the terms, or a member they share, in a name's body too (ruling 161).
func sealsOwn(ctx *Ctx, terms []Val) bool {
	found := slices.ContainsFunc(terms, sealish)
	if found || len(terms) < 2 {
		return found
	}
	seen := map[Val]bool{}
	var visit func(Val) bool
	visit = func(t Val) bool {
		found = found || sealish(t)
		if rv, ok := t.(*RefVal); ok && !found {
			walkVals(rv.declared(ctx), visit, seen)
		}
		return !found
	}
	for _, t := range terms {
		walkVals(t, visit, seen)
	}
	return found
}

// A directive's seal covers the place's own terms, not the data's (decision 44): they meet first.
func (c *ConjunctVal) apart(terms []Val, peer Val, ctx *Ctx) Val {
	if slices.ContainsFunc(terms, pending) {
		c.own = true
		out := waitingMeet(c, peer, c.path)
		out.setDc(c.dc + 1)
		return out
	}
	for _, t := range terms {
		_, isMap := t.(*MapVal)
		_, isList := t.(*ListVal)
		if !sealish(t) && !isMap && !isList {
			return nil
		}
	}
	slot := ctx.slot
	met := c.Unify(top(), ctx)
	ctx.slot = slot
	return unite(ctx, met, peer)
}

// A bag of the data vet meets the schema with.
func dataBag(v Val) bool {
	switch b := v.(type) {
	case *MapVal:
		return b.isData
	case *ListVal:
		return b.isData
	}
	return false
}

// A bare directive still to fold, or a bag one sealed.
func sealish(t Val) bool {
	switch b := t.(type) {
	case *SealVal:
		return true
	case *MapVal:
		return b.dirSealed
	case *ListVal:
		return b.dirSealed
	}
	return t.shut() || bareDirective(t)
}

func sameTerms(cj *ConjunctVal, t0, t1 Val) bool {
	has := func(t Val) bool { return cj.peg[0] == t || cj.peg[1] == t }
	return 2 == len(cj.peg) && has(t0) && has(t1)
}

func bareDirective(t Val) bool {
	f, isF := t.(*FuncVal)
	return isF && ("close" == f.name || "open" == f.name) && 0 == len(f.peg)
}

func ownTerms(t Val) bool {
	cj, isCj := t.(*ConjunctVal)
	return isCj && cj.own
}

func selects(t Val) bool {
	f, isFunc := t.(*FuncVal)
	return isFunc && "match" == f.name && DONE != f.Dc()
}

// chooses: a selection or a must that waits, or a choice or a wrapper with one in it: each reads what stands beside it.
func chooses(t Val) bool {
	switch n := t.(type) {
	case *DisjunctVal:
		return slices.ContainsFunc(n.peg, chooses)
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, chooses)
	case *PrefVal:
		return chooses(n.peg)
	case *ConstraintVal:
		return nil != n.pending && "must" == n.pending.atom
	case *FuncVal:
		return selects(t) || (wrapperFuncs[n.name] && 0 < len(n.peg) && chooses(n.peg[0]))
	}
	return false
}

func closes(t Val) bool {
	s, isSeal := t.(*SealVal)
	return isSeal && s.closed
}

func bagOrDrives(t Val) bool {
	_, isSeal := t.(*SealVal)
	return isBag(t) || isSeal || isTop(t) || drives(t)
}

func lastBag(vs []Val) int {
	for i := len(vs) - 1; 0 <= i; i-- {
		if isBag(vs[i]) {
			return i
		}
	}
	return -1
}

// sealsMade gives a member a sealed bag finds still to be made a seal of its own, which waits for its
// value (ruling 128).
func sealsMade(child Val, lent bool) Val {
	terms := []Val{child}
	if c, ok := child.(*ConjunctVal); ok {
		terms = c.peg
	}
	if !slices.ContainsFunc(terms, pending) || slices.ContainsFunc(terms, sealsItself) {
		return child
	}
	s := newSeal(true)
	s.beneath, s.lent = true, lent
	out := newConjunct(append(slices.Clone(terms), s))
	out.path = cp(child.vpath())
	out.site.sp, out.site.spu, out.site.url, out.site.src = child.pos(), child.posu(), child.srcurl(), child.srctext()
	return out
}

// sealsItself reports a seal, or a call that says itself whether its value is sealed.
func sealsItself(t Val) bool {
	switch b := t.(type) {
	case *SealVal:
		return true
	case *FuncVal:
		return "close" == b.name || "open" == b.name
	}
	return false
}

// A path or a call whose value is still to come, which a seal at its place waits for (ruling 121).
func pending(t Val) bool {
	return isRef(t) || (isFunc(t) && !bareDirective(t) && t.Dc() != DONE)
}

func holdsRef(v Val) bool {
	return holdsPath(v, func(*RefVal) bool { return true })
}

func holdsRelative(v Val) bool {
	return holdsPath(v, func(rv *RefVal) bool { return !rv.absolute })
}

func holdsPath(v Val, is func(*RefVal) bool) bool {
	found := false
	walkVals(v, func(t Val) bool {
		rv, isRef := t.(*RefVal)
		found = found || (isRef && is(rv))
		return !found
	}, map[Val]bool{})
	return found
}

// A bare directive in the argument of copy, pref or super acts where the value lands, beside the
// call (decision 46); not in a meet with a peer or beside a path, which may hold or read the data.
// An open() leaves only copy's, as the value of pref or super keeps its argument's seals.
func landed(t Val, lift bool) []Val {
	f, ok := t.(*FuncVal)
	if !lift || !ok || ("copy" != f.name && "pref" != f.name && "super" != f.name) || 1 != len(f.peg) ||
		holdsRef(f.peg[0]) {
		return []Val{t}
	}
	inner := placeTerms(f.peg[0])
	var dirs, rest []Val
	for _, u := range inner {
		if bareDirective(u) && ("copy" == f.name || "close" == u.(*FuncVal).name) {
			dirs = append(dirs, u)
		} else {
			rest = append(rest, u)
		}
	}
	if 0 == len(dirs) || 0 == len(rest) {
		return []Val{t}
	}
	arg := rest[0]
	if 1 < len(rest) {
		arg = newConjunct(rest)
	}
	call := newFunc(f.name, []Val{arg})
	call.site, call.path, call.mtype, call.mhide, call.copyMade = f.site, f.path, f.mtype, f.mhide, f.copyMade
	return append(dirs, call)
}

// The terms a meet holds at its place, written as a chain or not.
func placeTerms(v Val) []Val {
	cj, ok := v.(*ConjunctVal)
	if !ok || nil != cj.clash {
		return landed(v, true)
	}
	var terms []Val
	for _, t := range cj.peg {
		terms = append(terms, placeTerms(t)...)
	}
	return terms
}

// norm flattens nested conjuncts and orders terms by cjo so that
// unification is order-independent (lower cjo sorts first).
func norm(terms []Val, carried *[]Val, lift bool) []Val {
	var expand []Val
	add := func(ts []Val) {
		for _, t := range ts {
			expand = append(expand, shutTerms(t)...)
		}
	}
	for _, t := range terms {
		if cj, ok := t.(*ConjunctVal); ok && !cj.own && nil == cj.clash {
			if rides(cj) {
				*carried = append(*carried, cj)
			}
			for _, u := range cj.peg {
				add(landed(u, lift))
			}
		} else {
			add(landed(t, lift))
		}
	}
	sort.SliceStable(expand, func(i, j int) bool {
		return expand[i].cjo() < expand[j].cjo()
	})
	// A repeated waiting match, check or default adds nothing, nor a residual met again.
	seen := map[string]bool{}
	out := expand[:0]
	for _, t := range expand {
		key := ""
		if f, ok := t.(*FuncVal); ok && "match" == f.name && DONE != f.Dc() {
			key = f.Canon()
		} else if r, ok := t.(*RecurseVal); ok {
			key = "\x00" + r.key()
		} else if c, ok := t.(*ConstraintVal); ok && nil != c.pending {
			key = c.Canon() + "\x00" + strings.Join(c.path, "\x00")
		} else if waitsDefault(t) && !rides(t) {
			key = t.Canon()
		}
		if "" != key {
			if seen[key] {
				continue
			}
			seen[key] = true
		}
		out = append(out, t)
	}
	return out
}
