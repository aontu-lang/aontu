/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"slices"
	"strconv"
	"strings"
)

// ListVal is an ordered list of element Vals. Unification is
// element-wise by index; a longer peer extends the result.
type ListVal struct {
	base
	peg       []Val
	closed    bool
	opened    bool
	dirSealed bool
	isData    bool
	spread    Val // &: spread applied to every element
	// Where its elements stand, once some have moved.
	was stands
	// The place each of a path's positions names, once no element could still be left out.
	counted []int
	// The list written, which a provenance record names (provenance.go).
	told *ListVal
}

// Where each element stands, by its position as a path counts them and as a file's root was placed among them: a path
// counts one found absent, at -1, and none that its own mark leaves out.
type stands [2][]int

func newList(elems []Val) *ListVal {
	l := &ListVal{peg: elems}
	l.site.sp = unsited
	return l
}

func (l *ListVal) superior() Val { return top() } //coverage:ignore no caller: superOf lifts a bag child by child

func (l *ListVal) Canon() string {
	var b strings.Builder
	b.WriteString(relateText(l))
	b.WriteByte('[')
	b.WriteString(spreadText(l.spread, 0 < len(l.peg), CanonRiders))
	for i, e := range l.peg {
		if i > 0 {
			b.WriteByte(',')
		}
		// CanonRiders, not Canon: a deprecated element renders back
		// as its `deprecate(x, m)` call, reparseably (G3).
		b.WriteString(CanonRiders(e))
	}
	b.WriteByte(']')
	return b.String()
}

func (l *ListVal) Gen(ctx *Ctx) (any, error) {
	if (l.mtype || l.mhide) && !probing(ctx) {
		return nil, nil
	}
	out := make([]any, 0, len(l.peg))
	outer := genPlace(ctx)
	stalled := false
	for i, e := range l.peg {
		at := append(cp(l.path), itoa(i))
		e = placeShared(e, at)
		// A type() or hide() still waiting on its argument is left out, as its mark will leave it (ruling 149).
		if (e.markedType() || e.markedHide() || pendingMarkWrapper(e)) && !probing(ctx) {
			continue
		}
		if stalled {
			if nil != ctx && genable(e) {
				alsoIncomplete(ctx, e, len(out), at)
			}
			continue
		}
		if !genable(e) || heldRefuses(e, ctx) {
			code := "listval_no_gen"
			if l.closed {
				code = "listval_required"
			}
			va, vb := e, Val(nil)
			if ev, ok := e.(*ExpectVal); ok {
				// The TS isExpect branch, list prefix. Only maps create
				// expects (see go/expect.go), so this is exactly as
				// reachable as it is in TS — the shared BagVal.gen shape,
				// mirrored for both bags.
				code = "listval_spread_required"
				if ev.parent != nil {
					nb := newNil("")
					nb.site.sp = ev.parent.pos()
					nb.site.spu = ev.parent.posu()
					nb.site.url = ev.parent.srcurl()
					nb.site.src = ev.parent.srctext()
					vb = nb
				}
				va = ev.peg
			}
			details := map[string]string{"key": strconv.Itoa(i)}
			// Recorded before the truncating break, as in MapVal.Gen --
			// and in BOTH modes, for the reason given there: the bag
			// records and walks on so sibling subtrees each contribute
			// a finding, and the raise belongs to the caller.
			makeNilErrFull(ctx, code, va, vb, "", details)
			stalled = true
			continue
		}
		ev, err := genAt(e, ctx, len(out), at)
		if err != nil {
			if ctx != nil && ctx.collect {
				ctx.dropped = true
				continue
			}
			return nil, err
		}
		if ev == nil && !wroteNull(ctx) && !gensNullAt(ctx, e, len(out)) {
			continue
		}
		out = append(out, ev)
	}
	if nil != ctx {
		ctx.at = outer
	}
	if genWrites(ctx, l.genopts) {
		return genFinish(ctx, l, l.genopts, out)
	}
	return out, nil
}

func (l *ListVal) teller() *ListVal {
	if nil == l.told {
		return l
	}
	return l.told
}

func (l *ListVal) Unify(peer Val, ctx *Ctx) Val {
	if nil == ctx || nil == ctx.prov {
		return l.met(peer, ctx)
	}
	return ctx.prov.within(l.teller(), func() Val { return l.met(peer, ctx) })
}

func (l *ListVal) met(peer Val, ctx *Ctx) Val {
	if peer == nil {
		peer = top()
	}
	ctx.holds(l.path, false)
	if nv := templateDeclares(l.spread, l.path); nv != nil {
		return nv
	}
	if pc, ok := peer.(*ConstraintVal); ok {
		return pc.Unify(l, ctx)
	}
	if _, isMap := peer.(*MapVal); nil != ctx && ctx.trial && (isMap || isLeaf(peer)) {
		return makeNilErr(ctx, "list", l, peer)
	}
	if pl, ok := peer.(*ListVal); ok && nil != ctx && ctx.trial &&
		nil == l.spread && nil == pl.spread {
		mineNow, mok := standingOf(l, l.peg)
		theirsNow, tok := standingOf(pl, pl.peg)
		if mok && tok && len(mineNow) != len(theirsNow) {
			return makeNilErrFull(ctx, "list_length", l, peer, "", nil)
		}
	}
	// A relate() peer drives for the same reason: the relation constraint
	// rewrites this list leaf by leaf (RELATIONS.0.md §3.2).
	if pr, ok := peer.(*RelateVal); ok {
		return pr.Unify(l, ctx)
	}
	if pl, ok := peer.(*ListVal); ok && !l.closed && pl.closed {
		return pl.Unify(l, ctx)
	}
	// A TOP peer refines the list IN PLACE, and a list met with its kind is the list met with nothing.
	_, kind := peer.(*ListKindVal)
	alone := kind || isTop(peer)
	var out *ListVal
	if alone {
		out = l
	} else {
		out = &ListVal{}
		if l.copied == peer.copiedBy() {
			out.copied = l.copied
		}
		out.closed = l.closed
		// A member any term holds open stays open, whichever side holds it.
		pl, isList := peer.(*ListVal)
		out.opened = l.opened || (isList && pl.opened)
		out.dirSealed = l.dirSealed && (!isList || !pl.closed || pl.dirSealed)
		out.path = cp(l.path)
		out.site.sp = l.site.sp
		out.site.spu = l.site.spu
		out.site.url = l.site.url
		out.site.src = l.site.src
		out.spread = l.spread
		out.lk.relates, out.lk.root = l.lk.relates, l.lk.root
	}
	out.told = l.teller()
	done := true

	// A side sealed with no spread fixes the length, and the meet then keeps no spread.
	fixed := false
	if pl, ok := peer.(*ListVal); ok {
		fixed = (l.closed && l.spread == nil) || (pl.closed && pl.spread == nil)
		out.lk.relates = joinRelates(out.lk.relates, pl.lk.relates)
		out.lk.root = out.lk.root || pl.lk.root
		if out.spread == nil {
			out.spread = pl.spread
		} else if pl.spread != nil && templateKey(out.spread) != templateKey(pl.spread) {
			out.spread = meetTemplates(ctx, out.spread, pl.spread)
		}
	}
	var spreadCj Val = top()
	if out.spread != nil {
		spreadCj = unmarkedTemplate(out.spread)
	}
	// A template's path names its target where the template stands, as a map's does (ruling 148).
	if rv, ok := spreadCj.(*RefVal); ok {
		spreadWaits(ctx, rv, nil == rv.find(ctx, true))
	}
	if fixed {
		out.spread = nil
	}

	// Driven base (see the matching comment in MapVal.Unify).
	dbase := ctx.slot
	if dbase == nil {
		dbase = l.path
	}

	inplace := out == l
	sid := spreadID(spreadCj)
	own, asked, was := askedFirst(ctx, l, dbase, spreadCj)
	if len(own) != len(l.peg) {
		out.counted = nil
	}
	out.was = was
	if inplace {
		out.peg = own
	}
	ctx.undecidedFrom(dbase, slices.IndexFunc(own, mayLeave))
	for i, e := range own {
		// List marks ratchet onto elements each pass (the
		// propagateMarks(this, child) in TS ListVal.unify).
		if l.mtype && !e.markedType() {
			e.setMarkType(true)
		}
		if l.mhide && !e.markedHide() {
			e.setMarkHide(true)
		}
		islot := append(cp(dbase), itoa(i))
		var ev Val
		if !isTop(spreadCj) && sprOf(e) == sid {
			if e.Dc() == DONE || asked[i] {
				ev = e
			} else {
				ctx.slot = islot
				ev = unite(ctx, e, top())
			}
			setSprOn(ev, sid)
		} else if isAbsent(e) || (isTop(spreadCj) && (asked[i] || undecided(e))) ||
			(!isTop(spreadCj) && beforeSpread(e, ctx)) {
			ev = e
		} else if pl, ok := peer.(*ListVal); ok && !isTop(spreadCj) && i < len(pl.peg) &&
			sprOf(pl.peg[i]) == sid {
			ev = e
		} else {
			sc := spreadCloneFor(spreadCj, islot, ctx)
			ctx.slot = islot
			ev = unite(ctx, e, sc)
			if !isTop(spreadCj) && !ev.Nil() {
				setSprOn(ev, sid)
			}
		}
		if inplace {
			out.peg[i] = ev
		} else {
			out.peg = append(out.peg, ev)
		}
		if ev.Dc() != DONE {
			done = false
		}
	}

	mine, mok := standingOf(l, out.peg)
	if mok && len(mine) != len(out.peg) {
		out.was, out.counted = numbered(l, out.peg, was), nil
		out.peg = placedAt(ctx, out, out.peg, mine)
	}

	var bad Val
	if pl, ok := peer.(*ListVal); ok {
		out.closed = l.closed || pl.closed
		// Self-unify the peer against TOP first (the `upeer` step in TS
		// ListVal.unify) — see the matching comment in MapVal.Unify.
		if pl.Dc() != DONE {
			ctx.slot = dbase
			if upl, uok := unite(ctx, pl, top()).(*ListVal); uok {
				pl = upl
			}
		}
		// Pairing by position waits until each list knows which of its elements stand: a maybe() knows once the tree
		// settles, a hide() or type() once what it marks is made.
		theirs, tok := standingOf(pl, pl.peg)
		marks := !ctx.still && !ctx.trial && slices.ContainsFunc(slices.Concat(out.peg, pl.peg), func(e Val) bool {
			return mayLeave(e) && !undecided(e)
		})
		if (!mok || !tok) && (!ctx.settle || marks) {
			out.setDc(l.dc + 1)
			held := newConjunct([]Val{out, pl})
			held.waits = true
			held.path = cp(l.path)
			held.site.sp, held.site.spu, held.site.url = l.site.sp, l.site.spu, l.site.url
			return held
		}
		peerPeg, peerWas := pl.peg, pl.was
		if tok && len(theirs) != len(pl.peg) {
			peerPeg, peerWas = placedAt(ctx, pl, pl.peg, theirs), numbered(pl, pl.peg, pl.was)
		}
		if nil != ctx.prov {
			ctx.prov.joined(pl.teller(), l.teller())
		}
		out.was = numberedMeet(out.was, len(out.peg), peerWas, len(peerPeg))
		if pl.closed && pl.spread == nil && !(pl.dirSealed && !l.isData) && len(peerPeg) < len(out.peg) {
			bad = makeNilErr(ctx, "closed", out.peg[len(peerPeg)], nil)
		}
		for i, pe := range peerPeg {
			// A spread declares every element; each past a closed list's end is refused.
			if l.closed && !(l.dirSealed && !pl.isData) && l.spread == nil && i >= len(l.peg) {
				bad = makeNilErr(ctx, "closed", pe, nil)
			}
			islot := append(cp(dbase), itoa(i))
			var uv Val
			if i < len(out.peg) {
				ctx.slot = islot
				if l.closed {
					out.peg[i] = sealsMade(sealChild(out.peg[i], l.dirSealed, false))
				}
				uv = unite(ctx, out.peg[i], pe)
				// The spread meets an element once, and meeting a marked one
				// keeps the mark: met again, a recursive spread re-expanded.
				if !isTop(spreadCj) && !uv.Nil() && (sprOf(out.peg[i]) == sid || sprOf(pe) == sid) {
					setSprOn(uv, sid)
				}
				out.peg[i] = uv
			} else {
				uv = drivenMember(ctx, pe, islot)
				if l.spread != nil && beforeSpread(uv, ctx) { //coverage:ignore the pairing above waits until each element has decided
					done = false
				} else if l.spread != nil && !isAbsent(uv) {
					sc := spreadCloneFor(spreadCj, islot, ctx)
					ctx.slot = islot
					uv = unite(ctx, uv, sc)
					if !isTop(spreadCj) && !uv.Nil() {
						setSprOn(uv, sid)
					}
				}
				out.peg = append(out.peg, uv)
			}
			if uv.Dc() != DONE {
				done = false
			}
		}
	} else if !alone {
		ctx.slot = dbase
		// The container KIND delegates to its own arm, exactly as a
		// scalar delegates to a ScalarKindVal peer (PATHS.0.md).
		if ck, ok := peer.(*MapKindVal); ok {
			return ck.Unify(l, ctx)
		}
		return makeNilErr(ctx, "list", l, peer)
	}
	if nil != bad {
		return bad
	}

	if out.closed {
		for i := range out.peg {
			ctx.slot = append(cp(dbase), itoa(i))
			out.peg[i] = sealChild(out.peg[i], out.dirSealed, false)
		}
	}

	if done {
		out.setDc(DONE)
	} else {
		out.setDc(l.dc + 1)
	}
	propagateMarks(l, out)
	if !isTop(peer) {
		propagateMarks(peer, out)
	}
	return out
}

// drivenMember: a member driven alone keeps its template's mark.
func drivenMember(ctx *Ctx, v Val, at []string) Val {
	ctx.slot = at
	out := unite(ctx, v, top())
	if sid := sprOf(v); nil != sid && !out.Nil() {
		setSprOn(out, sid)
	}
	return out
}

// A list's elements where it keeps them: each that could be absent answers first, and moves those after it.
func askedFirst(ctx *Ctx, l *ListVal, base []string, spreadCj Val) ([]Val, []bool, stands) {
	asked := make([]bool, len(l.peg))
	ask := func(e Val) bool { return mayLeave(e) || (!isTop(spreadCj) && beforeSpread(e, ctx)) }
	if !slices.ContainsFunc(l.peg, ask) {
		return l.peg, asked, l.was
	}
	own := slices.Clone(l.peg)
	answers := map[Val]bool{}
	for i, e := range l.peg {
		if asked[i] = ask(e); !asked[i] {
			continue
		}
		propagateMarks(l, e)
		islot := append(cp(base), itoa(i))
		own[i] = drivenMember(ctx, e, islot)
		// The template may still refuse what its own mark leaves out.
		if !isTop(spreadCj) && spreadID(spreadCj) != sprOf(own[i]) && leftOut(l, own[i]) {
			tmpl := spreadCloneFor(spreadCj, islot, ctx)
			ctx.slot = islot
			own[i] = unite(ctx, own[i], tmpl)
		}
		answers[own[i]] = true
	}
	kept, ok := standingOf(l, own)
	if !ok || len(kept) == len(own) {
		return own, asked, l.was
	}
	asked = asked[:len(kept)]
	for i, e := range kept {
		asked[i] = answers[e]
	}
	return placedAt(ctx, l, own, kept), asked, numbered(l, own, l.was)
}

// standingOf is the elements a list holds a position for: none for
// absence, nor for one its own mark leaves out, a mark the list doesn't
// carry. It is false while an element is undecided, since its answer
// moves every position after it.
func standingOf(marks *ListVal, peg []Val) ([]Val, bool) {
	out := make([]Val, 0, len(peg))
	for _, e := range peg {
		if mayLeave(e) {
			return nil, false
		}
		if !isAbsent(e) && !leftOut(marks, e) {
			out = append(out, e)
		}
	}
	return out, true
}

func leftOut(marks *ListVal, e Val) bool {
	return (e.markedHide() && !marks.mhide) || (e.markedType() && !marks.mtype)
}

func numbered(marks *ListVal, peg []Val, was stands) stands {
	to, at := make([]int, len(peg)), 0
	for i, e := range peg {
		switch {
		case leftOut(marks, e):
			to[i] = -2
		case isAbsent(e):
			to[i] = -1
		default:
			to[i] = at
			at++
		}
	}
	out := stands{make([]int, 0, len(peg)), make([]int, 0, len(peg))}
	for how := range out {
		for _, i := range orInOrder(was[how], len(peg)) {
			if 0 <= i {
				i = to[i]
			}
			if -2 != i {
				out[how] = append(out[how], i)
			} else if 1 == how {
				out[how] = append(out[how], -1)
			}
		}
	}
	return out
}

// numberedMeet is a meet's: a position the lists met count apart is the meet's own.
func numberedMeet(mine stands, size int, theirs stands, psize int) stands {
	if nil == mine[0] && nil == theirs[0] {
		return stands{}
	}
	out := stands{}
	for how := range out {
		left, right := orInOrder(mine[how], size), orInOrder(theirs[how], psize)
		out[how] = orInOrder(nil, max(len(left), len(right)))
		for at := range out[how] {
			a, b := -1, -1
			if at < len(left) {
				a = left[at]
			}
			if at < len(right) {
				b = right[at]
			}
			if 0 > a || 0 > b || a == b {
				out[how][at] = max(a, b)
			}
		}
	}
	return out
}

func orInOrder(was []int, size int) []int {
	if nil != was {
		return was
	}
	out := make([]int, size)
	for i := range out {
		out[i] = i
	}
	return out
}

func placedAt(ctx *Ctx, l *ListVal, from, kept []Val) []Val {
	if nil != ctx.prov {
		at := make([]int, len(kept))
		for i, e := range kept {
			at[i] = slices.Index(from, e)
		}
		ctx.prov.moved(l.teller(), at)
	}
	out := make([]Val, len(kept))
	for i, e := range kept {
		at := append(cp(l.path), itoa(i))
		if pathEq(e.vpath(), at) {
			out[i] = e
		} else {
			out[i] = clonePath(e, at)
			ownArgs(out[i])
			setPaths(out[i], at)
		}
	}
	return out
}

// A container template waits for a member that has not decided: a
// maybe still to answer, or a call or a meet over one.
func undecided(v Val) bool { return yetToCome(v, "maybe") }

// mayLeave is whether an element could be absent, or be left out by a mark still to be made.
func mayLeave(v Val) bool { return yetToCome(v, "maybe", "hide", "type") }

func yetToCome(v Val, calls ...string) bool {
	if DONE == v.Dc() {
		return false
	}
	var peg []Val
	switch n := v.(type) {
	case *FuncVal:
		if slices.Contains(calls, n.name) {
			return true
		}
		peg = n.peg
	case *PlusOpVal:
		peg = n.peg
	case *ConjunctVal:
		peg = n.peg
	}
	return slices.ContainsFunc(peg, func(e Val) bool { return yetToCome(e, calls...) })
}

// A path or a name can copy an absence. Its template would turn that absence into a value.
func beforeSpread(v Val, ctx *Ctx) bool {
	if ref, ok := v.(*RefVal); ok && DONE != ref.Dc() && !ref.lands {
		if path := ref.plainRefPath(); nil != path {
			to := walkPlace(ctx.root, path)
			_, chain := to.(*RefVal)
			return nil == to || isAbsent(to) || chain || undecided(to)
		}
		return true
	}
	return undecided(v)
}
