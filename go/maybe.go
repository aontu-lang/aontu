/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"slices"
	"strings"
)

// Top, but generable: it generates nothing, so a bag drops it at a required key too.
type AbsentVal struct{ base }

func newAbsent() *AbsentVal {
	a := &AbsentVal{}
	a.dc = DONE
	a.site.sp = -1
	return a
}

func isAbsent(v Val) bool { _, ok := v.(*AbsentVal); return ok }

// absentAt is what a value that names nothing leaves at a place.
func absentAt(v Val, place []string) *AbsentVal {
	a := newAbsent()
	a.path = cp(place)
	a.site.sp, a.site.spu, a.site.url, a.site.src = v.pos(), v.posu(), v.srcurl(), v.srctext()
	return a
}

func (a *AbsentVal) Canon() string { return "maybe()" }

//coverage:ignore-block the interface requires it; nothing asks an absence for a supertype
func (a *AbsentVal) superior() Val { return a }

func (a *AbsentVal) Gen(ctx *Ctx) (any, error) { return nil, nil }

// The unit of the meet, for either operand, so `&` commutes. It doesn't yield to top: `+` answers an absence into a
// slot whose peer is top.
func (a *AbsentVal) Unify(peer Val, ctx *Ctx) Val {
	if isTop(peer) {
		return a
	}
	if nil != ctx && 0 < len(ctx.slot) && !pathEq(peer.vpath(), ctx.slot) {
		return instanceClone(peer, cp(ctx.slot))
	}
	return peer
}

// Whether what maybe() forgives is still to be read.
func yetToRead(v Val) bool {
	switch n := v.(type) {
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, yetToRead)
	case *FuncVal:
		if wrapperFuncs[n.name] {
			return 0 < len(n.peg) && yetToRead(n.peg[0])
		}
		return DONE != n.Dc()
	case *RefVal:
		return DONE != n.Dc()
	}
	return false
}

// A recursion with nothing met, which may yet be a path to something absent.
func unsure(v Val) bool {
	switch n := v.(type) {
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, unsure)
	case *RecurseVal:
		return DONE != n.Dc()
	}
	return false
}

// Only a miss waits for what the document adds, but for a choice, whose chains a settled pass reads at once, a read that
// comes back here, and what holds a recursion, whose definition a path copies as written meanwhile.
func hits(ctx *Ctx, f *FuncVal, base []string) bool {
	arg := instanceClone(f.peg[0], overlayPath(base, f.peg[0].vpath()))
	if isDisjunct(arg) || isPref(arg) || readsPlace(arg, base) {
		return false
	}
	out, _, back := forgiving(ctx, f, base, arg)
	return !back && DONE == out.Dc() && !out.Nil() && !isAbsent(out) && !holdsRecurse(out)
}

func askedAt(f *FuncVal, base []string) string {
	return fmt.Sprint(f.site.url, f.site.sp, "\x00", strings.Join(base, "\x00"))
}

// asksOnly is whether a path that stops at v is all that a maybe() there is asking: it has only itself to wait for, and
// finds nothing.
func asksOnly(ctx *Ctx, v Val, path *RefVal) bool {
	f, ok := v.(*FuncVal)
	if !ok || "maybe" != f.name || !ctx.isAsking(askedAt(f, f.path)) {
		return false
	}
	arg := f.peg[0]
	for {
		inner, nested := arg.(*FuncVal)
		if !nested || "maybe" != inner.name {
			break
		}
		arg = inner.peg[0]
	}
	rv, isPath := arg.(*RefVal)
	return isPath && rv.site.sp == path.site.sp && rv.site.url == path.site.url
}

// What the argument comes to, the errors on the way, and whether it read this place: a cycle, which a choice drops with
// its arm.
// Trial mode is NOT set: its shared nil carries no code to judge the failure by.
func forgiving(ctx *Ctx, f *FuncVal, base []string, arg Val) (Val, []*NilVal, bool) {
	at := askedAt(f, base)
	if ctx.isAsking(at) {
		ctx.asking[at] = true
		cycle := makeNilErr(nil, "unify_cycle", arg, top())
		return cycle, []*NilVal{cycle}, true
	}
	if nil == ctx.asking {
		ctx.asking = map[string]bool{}
	}
	ctx.asking[at] = false
	saved := ctx.err
	ctx.err = []*NilVal{}
	ctx.slot = base

	out := unite(ctx, arg, top())

	sink := ctx.err
	ctx.err = saved
	back := ctx.asking[at]
	delete(ctx.asking, at)
	return out, sink, back
}

func forgive(ctx *Ctx, f *FuncVal, base []string, arg Val) Val {
	out, sink, back := forgiving(ctx, f, base, arg)
	f.waits = back || yetToRead(out)

	n, failed := out.(*NilVal)
	r, waits := out.(*RefVal)
	if failed && "reference" == codeClass(n.why) ||
		waits && ctx.still && strayHeld(ctx, r.plainRefPath()) {
		return absentAt(f, base)
	}

	for _, err := range sink {
		ctx.adderr(err)
	}

	return out
}
