/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import "slices"

// SealVal is `close()` or `open()` with no argument. `close()` folds
// LAST in a conjunct, so it closes the whole meet rather than the first
// term it finds; `open()` folds first, so it lifts a seal before anything is added.
type SealVal struct {
	base
	closed bool
	// beneath: beside a member a sealed bag finds still to be made, it seals what arrives as a member
	// is sealed (ruling 128).
	beneath bool
	// lent: that seal is one a copy lifts from a template (ruling 164).
	lent bool
}

// seals is what a map or a list holds of the calls that open and close it.
type seals struct {
	closed bool // close() — no keys beyond those present may be added
	opened bool // an explicit open(): a recursive close stops here
	// dirSealed: a bare close() sealed it, so it takes what every term at its place declares (decision 44).
	dirSealed bool
	// lent: closed by a close() around the template that holds it, which a copy lifts (ruling 164).
	lent bool
	// What a close() around it covers and a copy brings back: a bare close()'s seal, and an open().
	dirUnder, openUnder bool
	// reshut: whether its template closed it, where a copy lifted that seal and the same template can close it again.
	reshut shutness
}

func sealsOn(v Val) seals {
	switch b := v.(type) {
	case *MapVal:
		return b.seals
	case *ListVal:
		return b.seals
	}
	return seals{}
}

func (s *seals) seal(closed, dir, lent bool) {
	s.lent = closed && (s.lent || (lent && (!s.closed || s.dirSealed)))
	s.dirUnder = closed && (s.dirUnder || (s.dirSealed && !dir))
	// A bare close() over a sealed bag adds no key to it.
	s.dirSealed = closed && dir && (!s.closed || s.dirSealed)
	s.closed, s.opened, s.reshut = closed, !closed, shutUnknown
}

type shutness int

const (
	shutUnknown shutness = iota
	shutNot
	shutByTemplate
)

func (s *seals) noteShut(spread Val) {
	lent := lentTemplate(spread)
	switch {
	case !s.closed && !lent:
		s.reshut = shutNot
	case s.lent && !s.dirSealed && !s.dirUnder && (nil == spread || lent):
		s.reshut = shutByTemplate
	default:
		s.reshut = shutUnknown
	}
}

// lift is what copy() leaves of them on the value it makes, and reports whether it lifted a seal.
func (s *seals) lift(path bool) bool {
	was, kept := s.closed, !path && (s.dirSealed || s.dirUnder)
	*s = seals{closed: kept, dirSealed: kept, opened: s.opened || s.openUnder, reshut: s.reshut}
	return was && !kept
}

// giveBack is what they were in a template before a close() around it reached in.
func (s *seals) giveBack() {
	if s.lent {
		s.closed, s.dirSealed = s.dirUnder, s.dirUnder
		s.lent, s.dirUnder = false, false
	}
}

func newSeal(closed bool) *SealVal {
	v := &SealVal{closed: closed}
	v.site.sp = unsited
	v.dc = DONE
	return v
}

func sealCjo(closed bool) int {
	if closed {
		return 130000
	}
	return 25000
}

func (s *SealVal) cjo() int      { return sealCjo(s.closed) }
func (s *SealVal) superior() Val { return top() }

func (s *SealVal) Canon() string {
	if s.closed {
		return "close()"
	}
	return "open()"
}

func (s *SealVal) Gen(ctx *Ctx) (any, error) {
	return nil, residueErr(ctx, s, "no_gen")
}

func (s *SealVal) Unify(peer Val, ctx *Ctx) Val {
	if peer == nil || isTop(peer) {
		return s
	}
	switch p := peer.(type) {
	case *SealVal:
		if s.closed || !p.closed {
			return s
		}
		return p
	// A copy, not the peer: a disjunction trials every alternative
	// against one peer, and a seal set in place would leak across them.
	case *MapVal, *ListVal:
		if s.beneath {
			return sealChild(p, true, false, s.lent)
		}
		c := instanceClone(p, cp(pathOf(p)))
		sealBag(c, s.closed, true, false)
		return c
	}
	if s.closed {
		return shutLater(peer)
	}
	return peer
}

// shutLater: a name's body stands where the name is used, so its bare close() waits on a term that holds
// no key (ruling 161).
func shutLater(t Val) Val {
	switch t.(type) {
	case *MapKindVal, *ListKindVal, *ConstraintVal:
	default:
		return t
	}
	at := t.vpath()
	if 0 == len(at) || !aliasNameRe.MatchString(aliasBareName(at[0])) {
		return t
	}
	out := clonePath(t, cp(at))
	out.setShuts(true)
	return out
}

// shutTerms: the terms a term adds to a meet, the close() that waits on it acting there.
func shutTerms(t Val) []Val {
	if !t.shut() {
		return []Val{t}
	}
	bare := clonePath(t, cp(t.vpath()))
	bare.setShuts(false)
	return []Val{bare, newSeal(true)}
}

func pathOf(v Val) []string {
	switch b := v.(type) {
	case *MapVal:
		return b.path
	case *ListVal:
		return b.path
	}
	return nil
}

func isOpened(v Val) bool { return sealsOn(v).opened }

// Where a seal is lifted and none is set.
func arms(v Val) []Val {
	switch b := v.(type) {
	case *ConjunctVal:
		return b.peg
	case *DisjunctVal:
		return b.peg
	case *PrefVal:
		return []Val{b.peg}
	}
	return nil
}

// bagOf is the one map or list a meet holds beside its checks, whose keys are the meet's; any other value itself.
func bagOf(v Val) Val {
	c, ok := v.(*ConjunctVal)
	if !ok {
		return v
	}
	var held []Val
	for _, t := range c.peg {
		if _, check := t.(*ConstraintVal); !check {
			held = append(held, t)
		}
	}
	if 1 == len(held) {
		return held[0]
	}
	return v
}

// Closing is recursive, except into a subtree an explicit `open()`
// holds; opening is recursive and marks each bag so a later close stops.
// With tmpl, a template is a level it seals too, and its bag meets it
// again, with the members it holds: a literal as a copy (ruling 105), and
// one that arrives where it is read (ruling 119). lent says that the seal reached the value through a template.
func sealTree(v Val, closed, dir, tmpl, lent bool) bool {
	return sealFit(v, closed, dir, tmpl, lent, false, false)
}

// sealFit is sealTree with fits, that v fits the template sealed with it, and under, that an open() bag in it holds v.
func sealFit(v Val, closed, dir, tmpl, lent, fits, under bool) bool {
	again := false
	if bag := bagOf(v); bag != v {
		again = sealFit(bag, closed, dir, tmpl, lent, fits, under)
		if again {
			v.setDc(0)
		}
		return again
	}
	if fits && closed {
		switch v.(type) {
		case *PrefVal, *DisjunctVal:
			for _, arm := range arms(v) {
				again = sealFit(arm, closed, dir, tmpl, lent, true, true) || again
			}
			if again {
				v.setDc(0)
			}
			return again
		}
	}
	on := sealsOn(v)
	held := closed && on.opened
	under = fits && (under || held)
	if isBag(v) && under && shutByTemplate != on.reshut || held && !under {
		return false
	}
	lent = lent || under
	if !closed {
		for _, arm := range arms(v) {
			sealTree(arm, false, false, false, false)
		}
		switch n := v.(type) {
		case *RecurseVal:
			n.within("open")
		case *PrefVal:
			n.relift()
		}
	}
	var met Val
	sealed := func(k, spread Val) bool {
		has := nil != met && met == k.(sprVal).getFits() && DONE == k.Dc() && meetsAlike(k, false)
		out := sealFit(k, closed, dir, tmpl, lent, fits || has, under)
		if has {
			setSprOn(k, spreadID(spread))
		}
		return out
	}
	switch b := v.(type) {
	case *RecurseVal:
		if closed {
			b.uncopied()
		}
	case *MapVal:
		b.seal(closed, dir, lent)
		b.opened = b.opened || held
		if tmpl {
			met, b.spread, again = resealed(b.spread, dir, fits)
		}
		for _, k := range b.keys {
			made := tmpl && toCome(b.peg[k])
			if made {
				b.peg[k] = laterSeal(b.peg[k], lent)
			}
			again = made || sealed(b.peg[k], b.spread) || again
		}
		if again {
			b.dc = 0
		}
	case *ListVal:
		b.seal(closed, dir, lent)
		b.opened = b.opened || held
		if tmpl {
			met, b.spread, again = resealed(b.spread, dir, fits)
		}
		for i, e := range b.peg {
			made := tmpl && toCome(e)
			if made {
				b.peg[i] = laterSeal(e, lent)
			}
			again = made || sealed(e, b.spread) || again
		}
		if again {
			b.dc = 0
		}
	}
	return again
}

// resealed is a template sealed again, and what a member that met it holds of it where it needn't meet it again.
func resealed(t Val, dir, fits bool) (met, out Val, again bool) {
	if out, again = sealedTemplate(t, fits); again {
		out.(sprVal).setOrg(originID(t))
		if !dir {
			met = spreadID(t)
		}
	}
	return met, out, again
}

// meetsAlike is what meets a template sealed as it met it unsealed: nothing in it is still to come, or held open with a seal no
// copy noted.
func meetsAlike(v Val, under bool) bool {
	kids := func(vs ...Val) bool {
		return !slices.ContainsFunc(vs, func(k Val) bool { return !meetsAlike(k, under) })
	}
	bag := func(on seals, spread Val) bool {
		under = under || on.opened
		if on.openUnder || under && shutUnknown == on.reshut {
			return false
		}
		return nil == spread || meetsAlike(spread, false)
	}
	switch n := v.(type) {
	case *MapVal:
		return bag(n.seals, n.spread) &&
			!slices.ContainsFunc(n.keys, func(k string) bool { return !meetsAlike(n.peg[k], under) })
	case *ListVal:
		return bag(n.seals, n.spread) && kids(n.peg...)
	case *ConjunctVal:
		return kids(n.peg...)
	case *PrefVal, *DisjunctVal:
		under = true
		return kids(arms(v)...)
	case *FuncVal:
		return "copy" == n.name && !givesSeal(n, false)
	}
	return sealless(v)
}

// sealless is a value with no map or list in it, which takes no seal and meets itself as itself.
func sealless(v Val) bool {
	switch n := v.(type) {
	case *ScalarVal, *ScalarKindVal:
		return true
	case *ConstraintVal:
		return nil == n.pending && 0 == len(n.nofs)+len(n.whens)+len(n.contains)+len(n.rests) &&
			!slices.ContainsFunc(n.musts, func(must constraintMust) bool { return !sealless(must.v) })
	case *ExpectVal:
		return sealless(n.peg)
	case *DisjunctVal, *PrefVal:
		return !slices.ContainsFunc(arms(v), func(arm Val) bool { return !sealless(arm) })
	}
	return false
}

// toCome: a member still to be made, whose value a seal takes once it is there.
func toCome(v Val) bool {
	switch v.(type) {
	case *MapVal, *ListVal:
		return false
	}
	return DONE != v.Dc() && mayBag(v)
}

func laterSeal(t Val, lent bool) Val {
	f := newFunc("close", []Val{t})
	f.arrives, f.lent = true, lent
	f.path = cp(t.vpath())
	f.site.sp, f.site.spu, f.site.url, f.site.src = t.pos(), t.posu(), t.srcurl(), t.srctext()
	return f
}

// A sealed template, new to the members that met the open one: a literal as a sealed copy, and one that
// may arrive as a map or a list under a close that seals it as a member is sealed.
func sealedTemplate(t Val, fits bool) (Val, bool) {
	switch b := t.(type) {
	case *MapVal:
		if b.closed {
			return t, false
		}
	case *ListVal:
		if b.closed {
			return t, false
		}
	default:
		if !mayBag(t) {
			return t, false
		}
		return laterSeal(t, true), true
	}
	c := clonePath(t, cp(pathOf(t)))
	c.(sprVal).setSid(nil)
	sealFit(c, true, false, true, true, fits, false)
	return c, true
}

// mayBag reports whether a seal has a map or a list to take where a term arrives: a name by what it
// names, a path, a variable, a meet of such terms, beside `map` or `list` too, and a call but for the
// calls that say themselves whether it is sealed. One sealed or held open already stays as it is, a
// choice and a preference are sealed in no position, and a scalar has nothing to seal.
func mayBag(t Val) bool {
	switch b := t.(type) {
	case *MapVal:
		return !b.closed && !b.opened
	case *ListVal:
		return !b.closed && !b.opened
	case *RefVal:
		return nil == b.expansion || mayBag(b.expansion)
	case *ConjunctVal:
		return slices.ContainsFunc(b.peg, mayBag) && !slices.ContainsFunc(b.peg, noBag)
	case *VarVal:
		return true
	case *FuncVal:
		return "close" != b.name && "open" != b.name
	}
	return false
}

// noBag reports whether a term of a meet rules a map or a list out of it.
func noBag(t Val) bool {
	switch t.(type) {
	case *MapKindVal, *ListKindVal:
		return false
	}
	return !mayBag(t)
}

func callHeld(v Val) Val {
	f, ok := v.(*FuncVal)
	if ok && 1 == len(f.peg) && slices.Contains([]string{"hide", "type", "close", "copy"}, f.name) {
		return callHeld(f.peg[0])
	}
	return v
}

// What copy() makes of a value: no mark and no seal, each reference in it the copy's, and what each call in
// it makes a copy too. A bare close() seals its own place, which a path's copy leaves; open() holds a copy.
func plainCopy(v Val, path bool) Val {
	out, _, _ := copied(v, path)
	return out
}

// With whether it lifted a seal, or will on what a path or a call brings, and whether a member has to meet its
// template again: a seal written in a template stays, so a member that took it from there takes it in the copy too.
func copied(v Val, path bool) (Val, bool, bool) {
	v = callHeld(v)
	f, isFunc := v.(*FuncVal)
	if path && (closes(v) || (isFunc && "close" == f.name)) {
		return newTop(), false, false
	}
	opened, again, gives := false, false, false
	var was, spread Val
	member := func(m Val) Val {
		kid, lifted, within := copied(m, path)
		meets := lifted && gives && nil != sprOf(kid)
		if meets {
			setSprOn(kid, nil)
		}
		kid.(sprVal).setFits(nil)
		// A member that met its template sealed fits it, unsealed here and sealed again by a close() around the copy.
		if !gives && nil != was && was == sprOf(kid) {
			setSprOn(kid, spreadID(spread))
			kid.(sprVal).setFits(sprOf(kid))
		}
		opened, again = opened || lifted, again || meets || within
		return kid
	}
	each := func(peg []Val) {
		for i := range peg {
			peg[i] = member(peg[i])
		}
	}
	switch n := v.(type) {
	case *RecurseVal:
		n.within("copy")
		opened = true
	case *RefVal:
		n.copyFound, opened = true, true
	case *FuncVal:
		// A bare directive acts where it stands, and a one-argument parse() on what it meets: neither
		// makes a value.
		n.copyMade = !bareDirective(n) && ("parse" != n.name || 1 < len(n.peg))
		opened = n.copyMade
	case *PrefVal:
		n.peg = member(n.peg)
		n.relift()
	case *ConjunctVal:
		each(n.peg)
	case *DisjunctVal:
		each(n.peg)
	case *MapVal:
		n.noteShut(n.spread)
		opened = n.lift(path)
		ownArgs(n.spread)
		if lentTemplate(n.spread) {
			was = spreadID(n.spread)
		}
		n.spread = unlent(liftSpread(n.spread))
		spread, gives = n.spread, nil != n.spread && (n.closed || givesSeal(n.spread, path))
		for _, k := range n.keys {
			n.peg[k] = member(n.peg[k])
		}
	case *ListVal:
		dropMarked(n)
		n.noteShut(n.spread)
		opened = n.lift(path)
		ownArgs(n.spread)
		if lentTemplate(n.spread) {
			was = spreadID(n.spread)
		}
		n.spread = unlent(liftSpread(n.spread))
		spread, gives = n.spread, nil != n.spread && (n.closed || givesSeal(n.spread, path))
		each(n.peg)
	}
	if again {
		v.setDc(0)
	}
	v.setMarkType(false)
	v.setMarkHide(false)
	return v, opened, again
}

// givesSeal: whether a member that meets a template again could take a seal from it. A copy() of a path has none left,
// and one of a name none but what a copy by a path lifts: to meet it at each level of a chain of copies doubles the cost.
// A relative path reads another value where the copy stands.
func givesSeal(t Val, path bool) bool {
	some := func(kid Val) bool { return givesSeal(kid, path) }
	switch n := t.(type) {
	case *FuncVal:
		if "copy" == n.name {
			of := callHeld(n)
			if ref, ok := of.(*RefVal); ok {
				if _, named := ref.aliasKey(); named {
					return path
				}
				return ref.isRelative()
			}
			return some(of)
		}
		return true
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, some)
	case *MapVal:
		return n.closed || (nil != n.spread && some(n.spread)) ||
			slices.ContainsFunc(n.keys, func(k string) bool { return some(n.peg[k]) })
	case *ListVal:
		return n.closed || (nil != n.spread && some(n.spread)) || slices.ContainsFunc(n.peg, some)
	}
	return !sealless(t)
}

func lentTemplate(t Val) bool {
	switch n := t.(type) {
	case *FuncVal:
		return n.lent
	case *MapVal:
		return n.lent
	case *ListVal:
		return n.lent
	}
	return false
}

// unlent is a template as it was before a close() around it reached in (ruling 164); a seal written in it
// stays, with what it closed.
func unlent(t Val) Val {
	each := func(peg []Val) {
		for i := range peg {
			peg[i] = unlent(peg[i])
		}
	}
	switch n := t.(type) {
	case *FuncVal:
		if n.lent {
			return unlent(n.peg[0])
		}
	case *SealVal:
		if n.lent {
			return newTop()
		}
	case *PrefVal:
		n.peg = unlent(n.peg)
	case *ConjunctVal:
		each(n.peg)
	case *DisjunctVal:
		each(n.peg)
	case *MapVal:
		if n.closed && !n.lent {
			return n
		}
		n.noteShut(n.spread)
		n.giveBack()
		for _, k := range n.keys {
			n.peg[k] = unlent(n.peg[k])
		}
		n.spread = unlent(n.spread)
	case *ListVal:
		if n.closed && !n.lent {
			return n
		}
		n.noteShut(n.spread)
		n.giveBack()
		each(n.peg)
		n.spread = unlent(n.spread)
	}
	return t
}

// joinSeals is what a copy makes of the seal on a meet of bags: a seal lent on each side is lent, and a
// bare close()'s is kept where no close() written beside it seals the other.
func joinSeals(a, b Val) (lent, dirUnder, openUnder bool) {
	each, own := true, false
	for _, v := range []Val{a, b} {
		n := sealsOn(v)
		openUnder = openUnder || n.openUnder
		if n.closed {
			lent, each = lent || n.lent, each && (n.lent || n.dirSealed)
			dir := n.dirSealed || n.dirUnder
			dirUnder, own = dirUnder || dir, own || (!n.lent && !dir)
		}
	}
	return lent && each, dirUnder && !own, openUnder
}

// A copy stands at another place, so a seal its target's place made is a seal of the value there.
func fixSeals(v Val) {
	switch b := v.(type) {
	case *MapVal:
		b.dirSealed, b.dirUnder = false, false
		for _, k := range b.keys {
			fixSeals(b.peg[k])
		}
	case *ListVal:
		b.dirSealed, b.dirUnder = false, false
		for _, e := range b.peg {
			fixSeals(e)
		}
	default:
		for _, arm := range arms(v) {
			fixSeals(arm)
		}
	}
}

// An explicit seal: the bag it names obeys whatever it said before.
func sealBag(v Val, closed, dir, tmpl bool) {
	switch b := bagOf(v).(type) {
	case *MapVal:
		b.openUnder, b.opened = closed && (b.openUnder || b.opened), false
	case *ListVal:
		b.openUnder, b.opened = closed && (b.openUnder || b.opened), false
	}
	sealTree(v, closed, dir, tmpl, false)
}

// A child of a closed bag closes as a copy (a reference answers a shared value).
func sealChild(child Val, dir, tmpl, lent bool) Val {
	switch b := bagOf(child).(type) {
	case *MapVal:
		if b.closed || b.opened {
			return child
		}
	case *ListVal:
		if b.closed || b.opened {
			return child
		}
	default:
		return child
	}
	out := clonePath(child, cp(child.vpath()))
	sealTree(out, true, dir, tmpl, lent)
	return out
}
