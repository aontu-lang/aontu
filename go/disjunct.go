/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"maps"
	"reflect"
	"slices"
	"strings"
)

// DisjunctVal is the choice (|) between its members. Conjunction
// distributes over disjunction: unifying with a peer tries the peer
// against each member, dropping members that fail.
type DisjunctVal struct {
	base
	peg         []Val
	prefsRanked bool
	// lostArm: an arm was lost to a kind, so a copy may have it.
	lostArm bool
}

func newDisjunct(members []Val) *DisjunctVal {
	d := &DisjunctVal{peg: members}
	d.site.sp = -1
	return d
}

func (d *DisjunctVal) cjo() int { return 35000 }

func (d *DisjunctVal) superior() Val { return top() } //coverage:ignore no caller: the preference gate asks superOf

func (d *DisjunctVal) Canon() string {
	parts := make([]string, len(d.peg))
	for i, m := range d.peg {
		// Parenthesise nested junction children (see junctChildCanon).
		parts[i] = junctChildCanon(m)
	}
	return strings.Join(parts, "|")
}

func (d *DisjunctVal) Unify(peer Val, ctx *Ctx) Val {
	if peer == nil {
		peer = top()
	}

	// Members are driven at the disjunct's own location (TS trials each
	// branch with the same undescended ctx; the slot hint is single-use
	// per unite).
	slot := ctx.slot

	// Reading an arm can change it in place.
	var written *DisjunctVal
	if nil == d.rereads() && slices.ContainsFunc(d.peg, readsPlaceBy) {
		written = cloneAt(d, cp(d.path), true).(*DisjunctVal)
	}

	// An arm that isn't read yet is read, the peer held, before the disjunction meets the peer:
	// a default that reaches the arm stands as the arm it is whenever it settles (ruling 89).
	if !isTop(peer) && slices.ContainsFunc(d.peg, pends) && !d.readArms(peer, ctx, written) {
		return waitingMeet(d, peer, d.path)
	}

	if !d.prefsRanked {
		// A clash between equal-rank defaults refuses for the whole
		// disjunction (R2): the disagreement IS the answer.
		if ranked := d.rankPrefs(ctx); nil != ranked && ranked.Nil() {
			return ranked
		}
	}

	// What a path or a call gives meets the whole choice: arm by arm, each default would stand alone.
	if DONE != peer.Dc() && (isRef(peer) || isVar(peer) || isFunc(peer)) {
		ctx.slot = slot
		return peer.Unify(d, ctx)
	}

	done := true
	gate := map[int]Val{}

	// A rider still a call resolves first: met member by member it would
	// write its record on each (the arm mirrors TypeScript's).
	if f, ok := peer.(*FuncVal); ok && ridesCall(f.name) && DONE != f.Dc() { //coverage:ignore unite drives a rider call before a disjunction meets it, where TypeScript's pass shortcut can leave it undriven
		peer = f.Unify(top(), ctx)
	}
	// The peer's annotations ride the result once, not each member, so a
	// disjunction met with itself is itself.
	member := peer
	annotated := nil != peer.metaRec() || nil != peer.deprecRec() || nil != peer.viaRec() ||
		nil != peer.throughRec() || nil != peer.declRec()
	if annotated {
		if c := clonePath(peer, peer.vpath()); c != peer {
			c.setMetaRec(nil)
			c.setDeprecRec(nil)
			c.setViaRec(nil)
			c.setThroughRec(nil)
			c.setDeclRec(nil)
			member = c
		}
	}

	_, peerIsPref := member.(*PrefVal)
	pd, peerIsDisjunct := member.(*DisjunctVal)
	if peerIsPref || peerIsDisjunct && (0 < leadRank(d) || 0 < leadRank(pd)) {
		out := meetRanked(ctx, d, member)
		if annotated {
			ride(out, nil, peer)
		}
		return out
	}
	lost := d.lostArm
	oval := make([]Val, len(d.peg))
	for i, m := range d.peg {
		// Try the member against peer in isolation: a failed trial
		// must not pollute the real error list, so swap in a throwaway
		// error slice for the duration of the trial.
		saved := ctx.err
		savedTrial := ctx.trial
		savedUntaken := ctx.untaken
		trial := []*NilVal{}
		ctx.err = trial
		ctx.trial = true
		ctx.untaken = nil
		ctx.slot = slot
		placed := m.isFromPlace() || (!isTop(peer) && !readsPlaceBy(m))
		mine := freshPeer(member)
		r := ctx.holdArm(d.path, prefInnerPeg(m), member, false, func() Val { return unite(ctx, m, mine) })
		// An arm's path into its own place that names nothing fails the arm, once all has settled.
		errs := ctx.err
		failed := len(errs) > 0 || r.Nil() || holdsUnmetNil(r) ||
			(ctx.settle && !ctx.aside && nil != strayIn(ctx, r, d.path))
		ctx.err = saved
		ctx.trial = savedTrial
		ctx.untaken = savedUntaken
		if failed {
			oval[i] = nil
			lost = d.lose(written, errs) || lost
		} else {
			if m.isParentType() {
				r = parentMarked(r, true)
			}
			r.setFromPlace(placed)
			oval[i] = r
			if r.Dc() != DONE {
				done = false
			}
			if _, ok := m.(*PrefVal); ok && !isTop(peer) {
				// A candidate for the admission gate below: a non-pref,
				// non-top peer met a preference inside this disjunction.
				gate[i] = mine
			}
		}
	}

	// An arm `*x` is the arm `x` of rank one, with no parent type: a peer
	// its own value refuses kills it.
	wait, waits := false, false
	for _, gI := range slices.Sorted(maps.Keys(gate)) {
		pref := d.peg[gI].(*PrefVal)
		ctx.slot = slot
		var met Val
		var refused []*NilVal
		if nil != pref.tried && pref.tried.peer == gate[gI] {
			met, refused = pref.tried.met, pref.tried.refused
		} else {
			met, refused = pref.meetArm(ctx, prefInnerPeg(pref), member)
		}
		if nil == met {
			oval[gI] = nil
			lost = d.lose(written, refused) || lost
		} else if unsettled(met) {
			// Its gate can't answer yet, so the arm stands with no parent type to fall back on, where paths can read it.
			reads := unread(met)
			wait = wait || reads && !ctx.still
			if p, ok := oval[gI].(*PrefVal); ok && (isBag(peer) || !reads) {
				oval[gI] = p.armAlone()
			} else {
				waits = waits || reads
			}
		}
	}

	// Flatten nested disjuncts, drop failed members, dedup.
	var res []Val
	for _, v := range oval {
		if v == nil {
			continue
		}
		res = append(res, flatArms(v)...)
	}
	res = dedup(res, false)

	// The last arm left is no choice, so while its gate can't answer the meet is tried again.
	if wait && (waits || 1 == len(res)) {
		return waitingMeet(d, peer, d.path)
	}

	switch len(res) {
	case 1:
		if p, ok := res[0].(*PrefVal); ok {
			res[0] = p.armAlone()
		}
		res[0] = parentMarked(res[0], false)
		if annotated {
			ride(res[0], nil, peer)
		}
		return res[0]
	case 0:
		ctx.slot = slot
		out := makeNilErr(ctx, "empty", d, peer)
		out.overKind = lost
		return out
	}
	out := newDisjunct(res)
	if annotated {
		ride(out, nil, peer)
	}
	out.path = cp(d.path)
	out.site.sp = d.site.sp
	out.site.spu = d.site.spu
	out.site.url = d.site.url
	out.site.src = d.site.src
	if d.written() {
		out.setWritten()
	}
	if nil != d.innerOf() {
		out.setInnerOf(d.innerOf())
	}
	if done {
		out.setDc(DONE)
	} else {
		out.setDc(d.dc + 1)
	}
	return out
}

func (d *DisjunctVal) Gen(ctx *Ctx) (any, error) {
	val, unresolved := d.forGen(ctx)
	if d.admitsToward(ctx) {
		return ctx.toward.v, nil
	}
	if unresolved {
		if out, same := d.genAlike(ctx); same {
			return out, nil
		}
		return nil, residueErr(ctx, d, "disjunct_no_gen")
	}
	if val == nil {
		// Registered code for an alternatives-exhausted disjunct. (TS
		// generates nothing for an empty disjunct and lets the bag
		// report — an edge no shared row pins; this Code is
		// classification, not pinned parity.)
		return nil, &AontuError{Msg: "Cannot generate value: empty disjunct", Code: "empty"}
	}
	return val.Gen(ctx)
}

// admitsToward is whether, in a generation toward the data, an arm admits
// the data at this place as written.
func (d *DisjunctVal) admitsToward(ctx *Ctx) bool {
	if nil == ctx || nil == ctx.toward || len(d.peg) < 2 {
		return false
	}
	for _, arm := range d.peg {
		if armAdmits(arm, ctx) {
			return true
		}
	}
	return false
}

// An arm that reads its place by a path, which another place may answer otherwise.
func readsPlaceBy(v Val) bool {
	return holdsReread(v, rereadWaits) || (DONE != v.Dc() && holdsRelative(v))
}

// lose: a copy makes again, where it lands, an arm lost to the kind a path read here (ruling 26).
func (d *DisjunctVal) lose(written *DisjunctVal, errs []*NilVal) bool {
	over := lostToKind(errs)
	if over && nil != written {
		written.lostArm = true
		d.setRereads([]Val{written})
	}
	return over
}

func lostToKind(errs []*NilVal) bool {
	return slices.ContainsFunc(errs, func(e *NilVal) bool { return e.overKind })
}

// readArms reads each arm that isn't read yet; false where one still waits.
func (d *DisjunctVal) readArms(peer Val, ctx *Ctx, written *DisjunctVal) bool {
	slot := ctx.slot
	arms := make([]Val, 0, len(d.peg))
	for _, m := range d.peg {
		if !pends(m) {
			arms = append(arms, m)
			continue
		}
		saved, savedTrial, savedUntaken := ctx.err, ctx.trial, ctx.untaken
		ctx.err = []*NilVal{}
		ctx.trial = true
		ctx.untaken = nil
		ctx.slot = slot
		stray := false
		r := ctx.holdRest(d.path, []Val{peer}, func() Val {
			return ctx.holdArm(d.path, prefInnerPeg(m), peer, false, func() Val {
				if why, bag := offKind(prefInnerPeg(m), peer); "" != why {
					return makeNilErr(ctx, why, bag, peer)
				}
				read := unite(ctx, m, top())
				stray = ctx.settle && !ctx.aside && nil != strayIn(ctx, read, d.path)
				return read
			})
		})
		errs := ctx.err
		ctx.err, ctx.trial, ctx.untaken = saved, savedTrial, savedUntaken
		if 0 < len(errs) || r.Nil() || stray {
			d.lostArm = d.lose(written, errs) || d.lostArm
			continue
		}
		r.setFromPlace(m.isFromPlace())
		arms = append(arms, flatArms(r)...)
	}
	ctx.slot = slot
	d.peg = arms
	d.prefsRanked = false
	// An arm that waits for a check alone meets the peer as it is, once all has settled.
	return !slices.ContainsFunc(arms, func(v Val) bool {
		cj, meets := v.(*ConjunctVal)
		return pends(v) && !(ctx.settle && meets && !slices.ContainsFunc(cj.peg, pends))
	})
}

// A default's parent type is no arm of the disjunction the default reaches (ruling 89).
func flatArms(v Val) []Val {
	dj, ok := v.(*DisjunctVal)
	if !ok {
		return []Val{v}
	}
	arms := slices.DeleteFunc(slices.Clone(dj.peg), Val.isParentType)
	for _, m := range arms {
		m.setFromPlace(v.isFromPlace())
	}
	return arms
}

func pends(v Val) bool {
	if DONE == v.Dc() {
		return false
	}
	switch v.(type) {
	case *RefVal, *FuncVal, *ConjunctVal:
		return true
	}
	return false
}

func unread(v Val) bool {
	return unreadWhich(v, func(*RefVal) bool { return true })
}

// inParts: whether `which` takes a member, a term or an argument of a value.
func inParts(v Val, which func(Val) bool) bool {
	switch n := v.(type) {
	case *PrefVal:
		return which(n.peg)
	case *MapVal:
		return slices.ContainsFunc(n.keys, func(k string) bool { return which(n.peg[k]) })
	case *ListVal:
		return slices.ContainsFunc(n.peg, which)
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, which)
	case *DisjunctVal:
		return slices.ContainsFunc(n.peg, which)
	case *FuncVal:
		return slices.ContainsFunc(n.peg, which)
	case *PlusOpVal:
		return slices.ContainsFunc(n.peg, which)
	}
	return false
}

// unreadWhich: whether a value holds an unread path that `which` takes.
func unreadWhich(v Val, which func(*RefVal) bool) bool {
	if n, ok := v.(*RefVal); ok {
		return which(n)
	}
	return inParts(v, func(k Val) bool { return unreadWhich(k, which) })
}

// Whether a path, a call, a sum, or a check in it still waits; a kind that nothing meets waits for nothing.
func unsettled(v Val) bool {
	if DONE == v.Dc() {
		return false
	}
	switch n := v.(type) {
	case *RefVal, *FuncVal, *PlusOpVal:
		return true
	case *ConstraintVal:
		return nil != n.pending
	case *ExpectVal:
		return unsettled(n.peg)
	}
	return inParts(v, unsettled)
}

func (d *DisjunctVal) forGen(ctx *Ctx) (Val, bool) {
	if len(d.peg) == 0 {
		return nil, false
	}
	if !d.prefsRanked {
		if clash := d.rankPrefs(ctx); nil != clash && clash.Nil() {
			return clash, false
		}
	}
	var prefs []Val
	for _, m := range d.peg {
		if isPref(m) {
			prefs = append(prefs, m)
		}
	}
	if 0 == len(prefs) {
		if 1 < len(d.peg) {
			return nil, true
		}
		return d.peg[0], false
	}
	best := prefs[0]
	for _, m := range prefs {
		if m.(*PrefVal).rank < best.(*PrefVal).rank {
			best = m
		}
	}
	return best, false
}

func (d *DisjunctVal) rankPrefs(ctx *Ctx) Val {
	// A star over a call or a path adds to the rank of what it reads as (ruling 89).
	for vI, v := range d.peg {
		p, ok := v.(*PrefVal)
		if !ok || DONE == p.peg.Dc() {
			continue
		}
		if f, isFunc := p.peg.(*FuncVal); !isRef(p.peg) && !(isFunc && "pref" == f.name) {
			continue
		}
		rctx := trialCtx(ctx)
		read := unite(rctx, clonePath(p, p.vpath()), top())
		if 0 < len(rctx.err) || read.Nil() {
			continue
		}
		rp, ok := read.(*PrefVal)
		if !ok || DONE != rp.peg.Dc() {
			return nil
		}
		d.peg[vI] = rp
	}
	prefs := []int{}
	lead := -1
	for vI := 0; vI < len(d.peg); vI++ {
		if v, ok := d.peg[vI].(*DisjunctVal); ok {
			sub := v.rankPrefs(ctx)
			if nil != sub && sub.Nil() {
				return sub
			}
			if sp, ok := sub.(*PrefVal); ok {
				d.peg[vI] = sp
			}
		}
		if p, ok := d.peg[vI].(*PrefVal); ok {
			prefs = append(prefs, vI)
			if -1 == lead || p.rank < lead {
				lead = p.rank
			}
		}
	}

	// Only the defaults the rank rule picks fold.
	slot := ctx.slot
	at := -1
	written := append([]Val{}, d.peg...)
	folds := false
	for _, vI := range prefs {
		pref, ok := d.peg[vI].(*PrefVal)
		if !ok || lead != pref.rank {
			continue
		}
		if -1 == at {
			at = vI
			continue
		}

		// Twins that differ in their output records do not fold into one.
		var folded Val
		ctx.slot = slot
		if sameRec(pref, d.peg[at]) {
			folded = pref.Unify(d.peg[at], ctx)
		} else {
			folded = makeNilErr(ctx, "pref_rank_clash", pref, d.peg[at])
		}
		if folded.Nil() {
			return folded
		}
		d.peg[at] = folded
		// The arms the fold stands for stay at rank 0, so the disjunction admits no wider.
		d.peg[vI] = unranked(written[vI])
		folds = true
	}

	if folds {
		d.peg = append(d.peg[:at+1], append([]Val{unranked(written[at])}, d.peg[at+1:]...)...)
	}
	kept := d.peg[:0]
	for _, p := range d.peg {
		if p != nil {
			kept = append(kept, p)
		}
	}
	d.peg = kept
	d.prefsRanked = true

	if len(d.peg) == 1 {
		if p, ok := d.peg[0].(*PrefVal); ok {
			return p
		}
	}
	return nil
}

// unranked is the arm preferring nothing, however deep its disjunctions go.
func unranked(v Val) Val {
	arm := prefInnerPeg(v)
	d, ok := arm.(*DisjunctVal)
	if !ok {
		return arm
	}
	out := newDisjunct(make([]Val, len(d.peg)))
	out.site = d.site
	for i, a := range d.peg {
		out.peg[i] = unranked(a)
	}
	return out
}

// genAlike reads the members plain first: values that differ stay apart,
// though an output option could write them alike.
func (d *DisjunctVal) genAlike(ctx *Ctx) (any, bool) {
	out, same := d.genSame(ctx, true)
	if !same || (nil != ctx && ctx.plain) {
		return out, same
	}
	return d.genSame(ctx, false)
}

// genSame generates every member in isolation and answers the one
// value they all produce, or same=false when any refuses, generates
// nothing, or differs.
func (d *DisjunctVal) genSame(ctx *Ctx, plain bool) (any, bool) {
	var first any
	for i, m := range d.peg {
		gctx := &Ctx{}
		if nil != ctx {
			ctx.trialsOf()
			c := *ctx
			gctx = &c
		}
		gctx.err = nil
		gctx.collect = true
		gctx.plain = plain
		out, gerr := m.Gen(gctx)
		if nil != gerr || 0 < len(gctx.err) || nil == out {
			return nil, false
		}
		if 0 == i {
			first = out
		} else if !reflect.DeepEqual(first, out) {
			return nil, false
		}
	}
	return first, true
}

// A mark on one arm cannot hide its visible twin. Compare a marked bag
// without the marks the wrapper put on its members, leaving the arm intact.
func unmarkedBagArm(v Val) Val {
	if !isBag(v) {
		return v
	}
	out := clonePath(v, v.vpath())
	walkMarked(out, false, func(t Val) {
		t.setMarkType(false)
		t.setMarkHide(false)
	})
	return out
}

func dedup(vals []Val, ranked bool) []Val {
	var out []Val
	vals = append([]Val{}, vals...)
	for vI := 0; vI < len(vals); vI++ {
		v := vals[vI]
		dup := false
		for eI, e := range out {
			ep, eok := e.(*PrefVal)
			vp, vok := v.(*PrefVal)
			// Twin defaults leave the value at rank 0 beside the default, as the fold does.
			if !ranked && eok && vok && ep.rank == vp.rank && valSame(prefInnerPeg(ep), prefInnerPeg(vp)) && sameRec(e, v) {
				vals = append(vals[:vI+1], append([]Val{unranked(ep)}, vals[vI+1:]...)...)
			}
			em, vm := e.markedHide() || e.markedType(), v.markedHide() || v.markedType()
			keep, drop := e, v
			if em && !vm {
				keep, drop = v, e
			}
			other := drop
			if em != vm && isBag(keep) {
				other = unmarkedBagArm(drop)
			}
			if valSame(keep, other) && sameRec(e, v) {
				dup = true
				out[eI] = eitherRead(keepRiders(keep, drop, true), e, v)
				break
			}
			if eok && vok && valSame(prefInnerPeg(ep), prefInnerPeg(vp)) && sameRec(e, v) {
				dup = true
				if vp.rank < ep.rank {
					out[eI] = eitherRead(keepRiders(v, e, true), e, v)
				} else {
					out[eI] = eitherRead(keepRiders(e, v, true), e, v)
				}
				break
			}
			// A plain arm the ranked meet makes beside a preferred one of the
			// same value adds nothing to it.
			if ranked && eok != vok && valSame(prefInnerPeg(e), prefInnerPeg(v)) && sameRec(e, v) {
				dup = true
				if vok {
					out[eI] = eitherRead(keepRiders(v, e, true), e, v)
				} else {
					out[eI] = eitherRead(keepRiders(e, v, true), e, v)
				}
				break
			}
		}
		if !dup {
			out = append(out, v)
		}
	}
	return out
}

// eitherRead: arms alike where the choice stands may read apart in a copy, so the one kept stands for each there.
func eitherRead(kept, a, b Val) Val {
	if !holdsReread(a, rereadWaits) && !holdsReread(b, rereadWaits) {
		return kept
	}
	written := make([]Val, 2)
	for i, v := range []Val{a, b} {
		switch terms := rereadTerms(v); len(terms) {
		case 0:
			written[i] = v
		case 1:
			written[i] = terms[0]
		default:
			cj := newConjunct(terms)
			rankedPlace(v, &cj.base)
			written[i] = cj
		}
	}
	either := newDisjunct(written)
	rankedPlace(a, &either.base)
	out := clonePath(kept, cp(kept.vpath()))
	out.setRereads([]Val{either})
	out.setFromPlace(a.isFromPlace() && b.isFromPlace())
	return out
}

// keepRiders gives a dedup's survivor the dropped member's riders, at
// every depth, so the join is as order-free as the meet, and
// its links' templates where the output takes both twins alike.
func keepRiders(keep, drop Val, sends bool) Val {
	if !ridden(drop) {
		return keep
	}
	out := instanceClone(keep, keep.vpath())
	ride(out, keep, drop)
	if kp, ok := keep.(*PrefVal); ok {
		if dp, ok := drop.(*PrefVal); ok && kp.rank != dp.rank {
			sends = false
		}
	}
	if sends {
		li := out.linkInfo()
		li.flows = joinFlows(li.flows, drop.linkInfo().flows)
		out.setLinkInfo(li)
	}
	if dp, ok := drop.(*PrefVal); ok {
		if _, kp := out.(*PrefVal); !kp {
			// A twin of a higher rank holds one more preference layer.
			return keepRiders(out, dp.peg, sends)
		}
	}
	var mine []Val
	meet := isConjunct(out)
	switch o := out.(type) {
	case *MapVal:
		for _, k := range o.keys {
			o.peg[k] = keepRiders(o.peg[k], drop.(*MapVal).peg[k], sends)
		}
	case *PrefVal:
		o.peg = keepRiders(o.peg, drop.(*PrefVal).peg, sends)
	case *ListVal:
		mine = o.peg
	case *ConjunctVal, *DisjunctVal, *PlusOpVal, *FuncVal:
		mine = partsOf(out)
	}
	for i := range mine {
		for j, u := range partsOf(drop) {
			if !meet && i == j || meet && valSame(mine[i], u) {
				mine[i] = keepRiders(mine[i], u, sends)
			}
		}
	}
	return out
}

func ridden(v Val) bool {
	return nil != v && (nil != v.deprecRec() || nil != v.metaRec() || 0 < len(v.linkInfo().flows) ||
		nil != v.declRec() || slices.ContainsFunc(partsOf(v), ridden))
}

func spreadSame(a, b Val) bool {
	if (nil == a) != (nil == b) {
		return false
	}
	return nil == a || templateKey(a) == templateKey(b)
}

// valSame reports structural equality used for disjunct dedup.
func valSame(a, b Val) bool {
	if a == b {
		return true
	}
	if isTop(a) || isTop(b) {
		return isTop(a) && isTop(b)
	}
	if isAbsent(a) || isAbsent(b) {
		return isAbsent(a) && isAbsent(b)
	}
	if as, ok := a.(*ScalarVal); ok {
		if bs, ok := b.(*ScalarVal); ok {
			// Per-kind VALUE comparison (D2). A bare `as.peg == bs.peg`
			// compares *big.Int / *Decimal addresses, so `0d1|0d1` would
			// keep both members instead of deduping to one.
			return as.kind == bs.kind && scalarPegSame(as.kind, as.peg, bs.peg) &&
				heldText(as) == heldText(bs)
		}
		return false
	}
	if ak, ok := a.(*ScalarKindVal); ok {
		if bk, ok := b.(*ScalarKindVal); ok {
			return ak.kind == bk.kind
		}
		return false
	}
	switch ak := a.(type) {
	case *MapKindVal:
		_, ok := b.(*MapKindVal)
		return ok
	case *ListKindVal:
		_, ok := b.(*ListKindVal)
		return ok
	case *EmptyVal:
		_, ok := b.(*EmptyVal)
		return ok
	case *SealVal:
		bk, ok := b.(*SealVal)
		return ok && ak.closed == bk.closed
	case *ConstraintKindVal:
		bk, ok := b.(*ConstraintKindVal)
		return ok && (nil == ak.held) == (nil == bk.held) && (nil == ak.held || valSame(ak.held, bk.held))
	}
	if ap, ok := a.(*PrefVal); ok {
		if bp, ok := b.(*PrefVal); ok {
			// Two that hold one value are one only where they admit the same, which no canon prints.
			return valSame(ap.peg, bp.peg) && valSame(ap.superpeg, bp.superpeg)
		}
	}
	if ac, ok := a.(*ConstraintVal); ok {
		if bc, ok := b.(*ConstraintVal); ok {
			// Canon equality, exactly the TS ConstraintVal.same rule: the
			// canon is the residual's normal form, so equal canon IS
			// structural equality (`min(0)|min(0)` collapses).
			return ac.Canon() == bc.Canon()
		}
		return false
	}
	if am, ok := a.(*MapVal); ok {
		bm, ok := b.(*MapVal)
		if !ok || am.closed != bm.closed ||
			am.mtype != bm.mtype || am.mhide != bm.mhide ||
			len(am.peg) != len(bm.peg) ||
			len(am.optional) != len(bm.optional) ||
			!spreadSame(am.spread, bm.spread) {
			return false
		}
		for _, k := range am.optional {
			if !bm.isOptional(k) {
				return false
			}
		}
		for k, av := range am.peg {
			bv, has := bm.peg[k]
			if !has || !samePart(av, bv) {
				return false
			}
		}
		return true
	}
	if al, ok := a.(*ListVal); ok {
		bl, ok := b.(*ListVal)
		if !ok || al.closed != bl.closed ||
			al.mtype != bl.mtype || al.mhide != bl.mhide ||
			len(al.peg) != len(bl.peg) ||
			!spreadSame(al.spread, bl.spread) {
			return false
		}
		for i, av := range al.peg {
			if !samePart(av, bl.peg[i]) {
				return false
			}
		}
		return true
	}
	switch n := a.(type) {
	case *ConjunctVal:
		p, ok := b.(*ConjunctVal)
		return ok && termsWithin(n.peg, p.peg) && termsWithin(p.peg, n.peg)
	case *DisjunctVal:
		p, ok := b.(*DisjunctVal)
		return ok && slices.EqualFunc(n.peg, p.peg, func(s, t Val) bool {
			sp, sok := s.(*PrefVal)
			tp, tok := t.(*PrefVal)
			return sok == tok && (!sok || sp.rank == tp.rank) && samePart(s, t)
		})
	case *RefVal:
		p, ok := b.(*RefVal)
		return ok && n.sameAs(p) && n.waits == p.waits
	case *RecurseVal:
		p, ok := b.(*RecurseVal)
		return ok && n.sameTarget(p) && (nil == n.reask) == (nil == p.reask)
	case *PlusOpVal:
		p, ok := b.(*PlusOpVal)
		return ok && slices.EqualFunc(n.peg, p.peg, samePart)
	case *FuncVal:
		p, ok := b.(*FuncVal)
		return ok && n.name == p.name && n.arrives == p.arrives && slices.EqualFunc(n.peg, p.peg, samePart)
	}
	return false
}

// samePart holds parts that differ in a mark apart, though no canon prints it.
func samePart(a, b Val) bool {
	return a.markedType() == b.markedType() && a.markedHide() == b.markedHide() && valSame(a, b)
}

func termsWithin(as, bs []Val) bool {
	return !slices.ContainsFunc(as, func(a Val) bool {
		return !slices.ContainsFunc(bs, func(b Val) bool { return samePart(a, b) })
	})
}

// THE RANKED MEET: where a default meets another term, the side with the
// stronger rank goes outermost and the other meets each of its arms, so a
// weaker default stands under a stronger one (rulings 41 and 42), and where
// two lead with one rank each side's defaults meet the other's (decision
// 43). An arm's rank counts its stars.
type rankedArm struct {
	rank int
	val  Val
	src  []Val
	// par: an arm of rank 0 that is a lone preference's parent type.
	par bool
}

// armKind is what an arm of rank 0 is: a lone preference's parent type, or an arm a document wrote.
type armKind int

const (
	armValue armKind = iota
	armParent
	armWritten
)

func (a rankedArm) kind() armKind {
	if 0 < a.rank {
		return armValue
	}
	if a.par {
		return armParent
	}
	return armWritten
}

// waitsDefault: a default whose value is a call still to be made.
func waitsDefault(v Val) bool {
	switch n := v.(type) {
	case *PrefVal:
		return pends(prefInnerPeg(n))
	case *DisjunctVal:
		return slices.ContainsFunc(n.peg, waitsDefault)
	}
	return false
}

// With such a default the two are held, and meet once it's made: arm by arm, each meet before that would multiply the arms.
func meetRanked(ctx *Ctx, a, b Val) Val {
	if !ctx.still && (waitsDefault(a) || waitsDefault(b)) {
		cj := newConjunct([]Val{a, b})
		rankedPlace(a, &cj.base)
		cj.waits = true
		return cj
	}
	arms := meetArms(ctx, a, b, armValue, armValue)
	if 0 == len(arms) {
		return makeNilErr(ctx, "empty", a, b)
	}
	return armsVal(a, arms)
}

func nodeOf(v Val) bool {
	switch v.(type) {
	case *DisjunctVal, *PrefVal:
		return true
	}
	return false
}

// A preferred arm's preference layers carry its riders through the meet.
func armOf(v Val, par bool) []rankedArm {
	switch n := v.(type) {
	case *PrefVal:
		return []rankedArm{{n.rank + 1, prefInnerPeg(n), prefLayers(n), false}}
	case *DisjunctVal:
		out := []rankedArm{}
		for _, m := range n.peg {
			out = append(out, armOf(m, m.isParentType())...)
		}
		return out
	}
	return []rankedArm{{0, v, nil, par}}
}

func prefLayers(v Val) []Val {
	out := []Val{}
	for p, ok := v.(*PrefVal); ok; p, ok = p.peg.(*PrefVal) {
		out = append(out, p)
	}
	return out
}

// A lone preference `*x` is `x | super(x)`, the second arm marked as its parent type.
func armsOf(v Val, par bool) []rankedArm {
	if p, ok := v.(*PrefVal); ok {
		return []rankedArm{{p.rank + 1, prefInnerPeg(p), nil, false}, {0, p.superpeg, nil, true}}
	}
	return armOf(v, par)
}

func leadRank(v Val) int {
	lead := 0
	for _, a := range armsOf(v, false) {
		if 0 < a.rank && (0 == lead || a.rank < lead) {
			lead = a.rank
		}
	}
	return lead
}

// A parent type keeps its mark where it narrows, and gives way to an arm a document wrote.
func meetArms(ctx *Ctx, a, b Val, ka, kb armKind) []rankedArm {
	if !nodeOf(a) && !nodeOf(b) {
		met := trialUnify(ctx, freshPeer(a), freshPeer(b))
		if nil == met {
			return nil
		}
		return armsOf(met, (armParent == ka || armParent == kb) && armWritten != ka && armWritten != kb)
	}
	ra, rb := leadRank(a), leadRank(b)
	if 0 < ra && ra == rb {
		return tieArms(ctx, ra, a, b)
	}
	if 0 < ra && (0 == rb || ra < rb) || 0 == rb && nodeOf(a) {
		return spreadArms(a, armsOf(a, false), func(x rankedArm) []rankedArm { return meetArms(ctx, x.val, b, x.kind(), kb) })
	}
	return spreadArms(a, armsOf(b, false), func(y rankedArm) []rankedArm { return meetArms(ctx, a, y.val, ka, y.kind()) })
}

func spreadArms(home Val, arms []rankedArm, meet func(rankedArm) []rankedArm) []rankedArm {
	out := []rankedArm{}
	for _, a := range arms {
		out = append(out, rankArms(home, a.rank, meet(a), a.src)...)
	}
	return out
}

func rankArms(home Val, r int, arms []rankedArm, src []Val) []rankedArm {
	if 0 == len(arms) {
		return nil
	}
	if 0 == r {
		return arms
	}
	return []rankedArm{{r, armsVal(home, arms), src, false}}
}

func tieArms(ctx *Ctx, r int, a, b Val) []rankedArm {
	at := func(v Val, want bool) []rankedArm {
		out := []rankedArm{}
		for _, p := range armsOf(v, false) {
			if want == (p.rank == r) {
				out = append(out, p)
			}
		}
		return out
	}
	pairs := [][]rankedArm{}
	srcs := [][]Val{}
	live := false
	for _, p := range at(a, true) {
		for _, q := range at(b, true) {
			m := meetArms(ctx, p.val, q.val, armValue, armValue)
			live = live || 0 < len(m)
			pairs = append(pairs, m)
			srcs = append(srcs, append(append([]Val{}, p.src...), q.src...))
		}
	}
	k := r
	if live {
		k = r + 1
	}
	arms := []rankedArm{}
	for i, m := range pairs {
		arms = append(arms, rankArms(a, r, m, srcs[i])...)
	}
	for _, p := range at(a, true) {
		arms = append(arms, rankArms(a, k, spreadArms(a, at(b, false),
			func(y rankedArm) []rankedArm { return meetArms(ctx, p.val, y.val, armValue, y.kind()) }), p.src)...)
	}
	for _, q := range at(b, true) {
		arms = append(arms, rankArms(a, k, spreadArms(a, at(a, false),
			func(x rankedArm) []rankedArm { return meetArms(ctx, x.val, q.val, x.kind(), armValue) }), q.src)...)
	}
	// Parent types on both sides meet in the parent type of the default the sides make.
	kind := func(arms []rankedArm) armKind {
		if slices.ContainsFunc(arms, func(p rankedArm) bool { return !p.par }) {
			return armWritten
		}
		return armParent
	}
	rest := meetArms(ctx, armsVal(a, at(a, false)), armsVal(a, at(b, false)), kind(at(a, false)), kind(at(b, false)))
	if live {
		arms = rankArms(a, r, arms, nil)
	}
	return append(arms, rest...)
}

// A member's mark is set on a copy, so the value met stays as it was.
func parentMarked(v Val, par bool) Val {
	if par == v.isParentType() {
		return v
	}
	out := clonePath(v, cp(v.vpath()))
	out.setParentType(par)
	return out
}

func armsVal(home Val, arms []rankedArm) Val {
	pegs := make([]Val, len(arms))
	done := true
	for i, a := range arms {
		v := a.val
		done = done && DONE == v.Dc()
		for rI := 0; rI < a.rank; rI++ {
			p := newPref(v)
			at := v
			if rI == a.rank-1 && 0 < len(a.src) {
				at = a.src[0]
			}
			rankedPlace(at, &p.base)
			v = p
		}
		for _, layer := range a.src {
			ride(v, layer, nil)
		}
		if 0 == a.rank {
			v = parentMarked(v, a.par)
		}
		pegs[i] = v
	}
	if pegs = dedup(pegs, true); 1 == len(pegs) {
		inner := prefInnerPeg(pegs[0])
		one := clonePath(inner, inner.vpath())
		// A preferred arm carries its own marks, even when the value inside it is hidden.
		one.setMarkHide(pegs[0].markedHide())
		one.setMarkType(pegs[0].markedType())
		ride(one, pegs[0], nil)
		one.setParentType(false)
		return one
	}
	out := newDisjunct(pegs)
	rankedPlace(home, &out.base)
	if done {
		out.setDc(DONE)
	} else {
		out.setDc(home.Dc() + 1)
	}
	return out
}

// What the ranked meet makes stands where the meet does, as TypeScript's
// Val.place sets it.
func rankedPlace(home Val, b *base) {
	b.path = cp(home.vpath())
	b.site.sp, b.site.spu, b.site.url, b.site.src = home.pos(), home.posu(), home.srcurl(), home.srctext()
	b.fwrt = home.written()
	b.finner = home.innerOf()
}

// An arm that holds a written nil at a member it must have refuses (ruling 54).
func holdsUnmetNil(v Val) bool {
	unmet := func(c Val) bool {
		n, ok := c.(*NilVal)
		return (ok && "literal_nil" == n.why) || holdsUnmetNil(c)
	}
	switch t := v.(type) {
	case *MapVal:
		for _, k := range t.keys {
			if !slices.Contains(t.optional, k) && unmet(t.peg[k]) {
				return true
			}
		}
	case *ListVal:
		return slices.ContainsFunc(t.peg, unmet)
	}
	return false
}
