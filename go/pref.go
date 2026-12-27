/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"slices"
	"strings"
)

type PrefVal struct {
	base
	peg      Val
	superpeg Val
	rank     int

	narrowed Val
	alone    Val

	// An arm with no parent type: its own value is all a peer may leave of it.
	sole bool
	// armed: an arm of the choice that reads it now, whose parent type is no arm.
	armed bool

	// tried: the last peer its value met, what the two make, and what refused them.
	tried *triedPeer
	// absent: its value reads as absent.
	absent bool
	// before: its value as it was before its paths were read, which changes what stands there.
	before Val
}

type triedPeer struct {
	peer, met Val
	refused   []*NilVal
}

func newPref(v Val) *PrefVal {
	p := &PrefVal{peg: v}
	p.resuper()
	if inner, ok := v.(*PrefVal); ok {
		p.rank = 1 + inner.rank
	}
	return p
}

func (p *PrefVal) resuper() {
	p.superpeg = superOf(cp(p.path), p.lone(), func(*RefVal) Val { return nil })
}

func (p *PrefVal) regate(ctx *Ctx) {
	if p.sole {
		p.superpeg = clonePath(prefInnerPeg(p), cp(p.path))
		return
	}
	p.resuper()
	if nil != p.narrowed {
		p.superpeg = unite(ctx, clonePath(p.superpeg, cp(p.path)), instanceClone(p.narrowed, cp(p.path)))
	}
}

// relift: a call that reached into the default reaches its parent type too.
func (p *PrefVal) relift() {
	if nil == p.narrowed {
		p.regate(nil)
	}
}

func (p *PrefVal) restand(met Val) Val {
	out := met
	for rI := 0; rI <= p.rank; rI++ {
		np := newPref(out)
		np.site.sp, np.site.spu, np.site.url, np.site.src = p.site.sp, p.site.spu, p.site.url, p.site.src
		np.path = cp(p.path)
		out = np
	}
	out.(*PrefVal).alone = p.lone()
	return out
}

// lone is the default's value as it reads alone, before any peer met it.
func (p *PrefVal) lone() Val {
	if nil != p.alone {
		return p.alone
	}
	return prefInnerPeg(p)
}

// readOn: what the parent type lifts reads on alone, beside the reading the default's peers narrow.
func (p *PrefVal) readOn(ctx *Ctx, was Val) Val {
	rest, apart := ctx.restAt, ctx.apart
	ctx.restAt, ctx.apart = nil, true
	defer func() { ctx.restAt, ctx.apart = rest, apart }()
	if own := p.readIn(ctx, was, nil, false); nil != own {
		return own
	}
	return was
}

func (p *PrefVal) readIn(ctx *Ctx, v, beside Val, own bool) Val {
	return ctx.holdArm(p.path, v, beside, own, func() Val {
		return trialUnify(ctx, instanceClone(v, cp(p.path)), top())
	})
}

// own is the default read on its own, before any data: in the schema's own tree under vet, with what that has
// here where the default lacks a member (ruling 40).
func (p *PrefVal) own(ctx *Ctx) Val { return p.ownOf(ctx, p.lone()) }

func (p *PrefVal) ownOf(ctx *Ctx, alone Val) Val {
	// A definition the pass has unfolded may hold data, so none is read here.
	apart, bodies := ctx.apart, ctx.bodies
	ctx.apart, ctx.bodies = true, map[string]Val{}
	defer func() { ctx.apart, ctx.bodies = apart, bodies }()
	if nil == ctx.ownroot {
		return p.readIn(ctx, alone, nil, true)
	}
	root := ctx.root
	ctx.root = ctx.ownroot
	defer func() { ctx.root = root }()
	own := p.readIn(ctx, alone, nil, true)
	if at := standing(ctx.ownroot, p.path); (nil == own || unread(own)) && nil != at {
		if read := p.readIn(ctx, alone, prefInnerPeg(at), true); nil != read {
			return read
		}
	}
	return own
}

// Ruling 40: the parent arm lifts the default as read on its own. A template reads its paths
// at a member, so each meets one first, and the value that holds it is read again.
func (p *PrefVal) parentArm(ctx *Ctx) Val {
	return unite(ctx, p.typeOver(ctx, false), clonePath(p.superpeg, cp(p.path)))
}

// typeOver: a relative path to a place the default lacks stays, and reads where it stands.
func (p *PrefVal) typeOver(ctx *Ctx, level bool) Val {
	own := p.own(ctx)
	if (level || nil == ctx.ownroot) && (nil == own || unread(own)) {
		// In one document its peers are the schema's too, so what it can't read alone lifts as they let it read.
		own = prefInnerPeg(p)
	}
	if nil == own {
		own = p.lone()
	}
	was := own
	if probe := probeOf(own); nil != probe {
		if met := trialUnify(ctx, instanceClone(own, cp(p.path)), probe); nil != met {
			if read := p.ownOf(ctx, met); nil != read {
				own = read
			}
		}
	}
	// Under vet the root is a meet, which holds the declared names alone; a path is found in the schema's own tree.
	root := func(ref *RefVal) Val {
		if _, named := ref.aliasKey(); !named && nil != ctx.ownroot {
			return ctx.ownroot
		}
		return ctx.root
	}
	return unprobe(superOf(cp(p.path), own, func(ref *RefVal) Val {
		to, depth := ref.plainRefPath(), len(p.path)
		held := !level && depth < len(to) && slices.Equal(p.path, to[:depth]) && nil != standing(was, to[depth:])
		if lift := liftedAt(root(ref), ref); nil != lift || !ref.isRelative() || held {
			return lift
		}
		return instanceClone(ref, cp(ref.path))
	}), was)
}

// A trial leaves on its peer what a path there reads and the marks the arm carries, so each meets a copy.
func freshPeer(peer Val) Val {
	if isTop(peer) {
		return peer
	}
	return instanceClone(peer, peer.vpath())
}

const probeKey = reservedKeyPrefix + "probe"

// probeOf gives each template that holds a path a member, or an element, to read it at; nil where none does.
func probeOf(v Val) Val {
	switch n := v.(type) {
	case *MapVal:
		out := newMap()
		out.optional = slices.Clone(n.optional)
		for _, k := range n.keys {
			if kid := probeOf(n.peg[k]); nil != kid {
				out.set(k, kid)
			}
		}
		if inner := probeAt(n.spread); nil != inner {
			out.set(probeKey, inner)
		}
		if 0 < len(out.keys) {
			return out
		}
	case *ListVal:
		peg := make([]Val, 0, len(n.peg)+1)
		found := false
		for _, e := range n.peg {
			kid := probeOf(e)
			found = found || nil != kid
			if nil == kid {
				kid = top()
			}
			peg = append(peg, kid)
		}
		if inner := probeAt(n.spread); nil != inner {
			return newList(append(peg, inner))
		}
		if found {
			return newList(peg)
		}
	}
	return nil
}

func probeAt(t Val) Val {
	if nil == t {
		return nil
	}
	inner := probeOf(t)
	if nil == inner && unread(t) {
		switch t.(type) {
		case *MapVal:
			return newMap()
		case *ListVal:
			return newList(nil)
		}
		return top()
	}
	return inner
}

// unprobe: the member or the element a template was read at is the template's lift, and `was` is what was probed.
func unprobe(v, was Val) Val {
	switch n := v.(type) {
	case *MapVal:
		from, ok := was.(*MapVal)
		if !ok {
			return v
		}
		if lift, has := n.peg[probeKey]; has {
			n.spread = unprobe(lift, from.spread)
			delete(n.peg, probeKey)
			n.keys = slices.DeleteFunc(n.keys, func(k string) bool { return probeKey == k })
		}
		for _, k := range n.keys {
			unprobe(n.peg[k], from.peg[k])
		}
	case *ListVal:
		from, ok := was.(*ListVal)
		if !ok {
			return v
		}
		if at := len(from.peg); at < len(n.peg) {
			n.spread = unprobe(n.peg[at], from.spread)
			n.peg = n.peg[:at]
		}
		for i, e := range n.peg {
			unprobe(e, from.peg[i])
		}
	}
	return v
}

// waitsForPath: only a path to a place outside the default; one into it,
// a peer alone can answer.
func (p *PrefVal) waitsForPath(ctx *Ctx) bool {
	own := prefInnerPeg(p)
	if nil != p.alone || nil != ctx.ownroot && ctx.root != ctx.ownroot {
		own = p.own(ctx)
	}
	return !p.absent && nil != own && unreadWhich(own, func(r *RefVal) bool {
		to := r.plainRefPath()
		return nil == to || !(len(p.path) <= len(to) && slices.Equal(p.path, to[:len(p.path)]))
	})
}

// Whether what stands beside may have lent a member to what was read from a point on.
func lent(ctx *Ctx, from int) bool {
	return nil != ctx.restAt && nil != ctx.log && slices.ContainsFunc((*ctx.log)[from:], func(to string) bool {
		return restSupplies(ctx, strings.Split(to, "\x00"))
	})
}

// Whether a path names nothing in a default that holds it, nor in what meets that.
func strayHeld(ctx *Ctx, to []string) bool {
	for n := range to {
		held, ok := ctx.armAt[strings.Join(to[:n], "\x00")]
		if ok && namesNothing(held.arm, to[n:], nil, nil, false) &&
			(nil == held.peer || namesNothing(held.peer, to[n:], nil, nil, false)) {
			return !restSupplies(ctx, to)
		}
	}
	return false
}

// Ruling 53: a path into the default's own place that names no member there, once all has settled.
func (p *PrefVal) stray(ctx *Ctx, v Val) Val {
	stray := strayIn(ctx, v, p.path)
	if nil == stray {
		return nil
	}
	return makeNilErr(ctx, "no_path", stray, nil)
}

// The first path into a place of its own that names no member of the value there.
func strayIn(ctx *Ctx, v Val, path []string) *RefVal {
	return strayRef(v, func(r *RefVal) bool {
		to := r.plainRefPath()
		ctx.readsAt(strings.Join(to, "\x00"))
		return strayHeld(ctx, to) || len(path) <= len(to) && slices.Equal(path, to[:len(path)]) &&
			namesNothing(v, to[len(path):], nil, nil, false) && !restSupplies(ctx, to)
	})
}

// Another term of a meet that holds a default apart, with the steps a path takes from it.
type restTerm struct {
	term  Val
	parts []string
}

func restTerms(ctx *Ctx, to []string) []restTerm {
	var out []restTerm
	for n := 0; n < len(to) && nil != ctx.restAt; n++ {
		for _, term := range ctx.restAt[strings.Join(to[:n], "\x00")] {
			out = append(out, restTerm{term, to[n:]})
		}
	}
	return out
}

// A declaration is no member, so no other term answers for a name.
func (r restTerm) below() Val {
	v := r.term
	for _, part := range r.parts {
		if m, ok := v.(*MapVal); nil == v || ok && slices.Contains(m.aliasKeys, part) {
			return nil
		}
		v = markedChild(v, part)
	}
	return v
}

// Whether the term has, or may still have, what the path names.
func (r restTerm) lends() bool {
	arms := []Val{r.term}
	if d, ok := r.term.(*DisjunctVal); ok {
		arms = d.peg
	}
	return slices.ContainsFunc(arms, func(a Val) bool { return !namesNothing(a, r.parts, nil, nil, false) })
}

func restSupplies(ctx *Ctx, to []string) bool {
	return slices.ContainsFunc(restTerms(ctx, to), restTerm.lends)
}

// An arm's path is the arm's to fail, a nested default's its own, and maybe() takes a path that names nothing.
func strayRef(v Val, which func(*RefVal) bool) *RefVal {
	var kids []Val
	switch n := prefInnerPeg(v).(type) {
	case *RefVal:
		if which(n) {
			return n
		}
	case *MapVal:
		for _, k := range n.keys {
			kids = append(kids, n.peg[k])
		}
	case *ListVal:
		kids = n.peg
	case *ConjunctVal:
		kids = n.peg
	case *PlusOpVal:
		kids = n.peg
	case *FuncVal:
		if "maybe" != n.name {
			kids = n.peg
		}
	case *ConstraintVal:
		if nil != n.pending {
			kids = n.pending.args
		}
	}
	for _, kid := range kids {
		if _, own := kid.(*PrefVal); own {
			continue
		}
		if r := strayRef(kid, which); nil != r {
			return r
		}
	}
	return nil
}

// An argument that reads where its instances land, not where the call stands: a generator's template, an emit's table
// at its node, a link's terms.
func landsElsewhere(v Val, i int) bool {
	f, ok := v.(*FuncVal)
	return ok && ("relate" == f.name || (0 < i && slices.Contains([]string{"each", "pack", "emit", "filter"}, f.name)))
}

// How many children below the place it's written at a call's argument reads, where the call itself reads `below` of
// them: as many, one more where a filter's condition is tried on a child, or -1 where the walk can't say.
func argBelow(v Val, i, below int) int {
	if below < 0 || !landsElsewhere(v, i) {
		return below
	}
	if "filter" == v.(*FuncVal).name {
		return below + 1
	}
	return -1
}

// The paths of a term nothing evaluates that still have to name something: none at the top of maybe(), a rider's
// value there but no default's, none in a filter's condition, and no relative one in a generator's or a link's template.
func strictRefs(v Val, found func(*RefVal), top, tmpl bool, waits func(*FuncVal, bool)) {
	inner := prefInnerPeg(v)
	top = top && inner == v
	switch n := inner.(type) {
	case *RefVal:
		if !top && (!tmpl || n.absolute) {
			found(n)
		}
	case *ConjunctVal:
		for _, kid := range n.peg {
			strictRefs(kid, found, top, tmpl, waits)
		}
	case *MapVal:
		for _, k := range n.keys {
			held := waits
			// A declaration stands at no place, so no match in it waits there.
			if n.isAliasKey(k) {
				held = nil
			}
			strictRefs(n.peg[k], found, false, tmpl, held)
		}
		spreadRefs(n.spread, found, tmpl, waits)
	case *ListVal:
		for _, kid := range n.peg {
			strictRefs(kid, found, false, tmpl, waits)
		}
		spreadRefs(n.spread, found, tmpl, waits)
	case *PlusOpVal:
		for _, kid := range n.peg {
			strictRefs(kid, found, false, tmpl, waits)
		}
	case *FuncVal:
		if "maybe" == n.name || "filter" == n.name {
			strictRefs(n.peg[0], found, "maybe" == n.name, tmpl, waits)
			return
		}
		if top && ("at" == n.name || wrapperFuncs[n.name]) {
			for i, kid := range n.peg {
				strictRefs(kid, found, 0 == i, tmpl, waits)
			}
			return
		}
		if nil != waits && selects(n) {
			waits(n, tmpl)
			return
		}
		for i, kid := range n.peg {
			// path() takes the spelling of a path handed to it, and reads nothing there.
			if _, spelt := kid.(*RefVal); spelt && "path" == n.name {
				continue
			}
			strictRefs(kid, found, false, tmpl || landsElsewhere(n, i), waits)
		}
	case *ConstraintVal:
		if nil != n.pending {
			for _, kid := range n.pending.args {
				strictRefs(kid, found, false, tmpl, waits)
			}
		}
	}
}

// A spread that is a path or a name reads at one place, beside the members (ruling 146).
func spreadRefs(spread Val, found func(*RefVal), tmpl bool, waits func(*FuncVal, bool)) {
	if r, ok := spread.(*RefVal); ok {
		strictRefs(r, found, false, tmpl, waits)
	}
}

// The first such path that leads below the place `path`, where a check's argument supplies nothing.
func strictStray(v Val, path []string) *RefVal {
	var stray *RefVal
	strictRefs(v, func(r *RefVal) {
		to := r.plainRefPath()
		if nil == stray && len(path) < len(to) && slices.Equal(path, to[:len(path)]) {
			stray = r
		}
	}, false, false, nil)
	return stray
}

// What stands at a place of the schema's own tree: through a default, and through the one arm of a choice that has it.
func standing(v Val, parts []string) Val {
	node, left, _ := walked(v, parts)
	if 0 == len(left) {
		return node
	}
	var held, found []Val
	switch n := node.(type) {
	case *PrefVal:
		held = []Val{n}
	case *DisjunctVal:
		held = n.peg
	}
	for _, arm := range held {
		if at := standing(arm, left); nil != at {
			found = append(found, at)
		}
	}
	if 1 != len(found) {
		return nil
	}
	return found[0]
}

// A path walked through the bags it meets: where it stops and the steps left there, or a member the bag lacks.
func walked(v Val, parts []string) (Val, []string, bool) {
	node := prefInnerPeg(v)
	for i, part := range parts {
		var kid Val
		switch n := throughWrap(node).(type) {
		case *MapVal:
			kid = n.peg[part]
		case *ListVal:
			if idx, ok := listIndex(part); ok && idx < len(n.peg) {
				kid = n.peg[idx]
			}
		default:
			return node, parts[i:], false
		}
		if nil == kid {
			return nil, nil, true
		}
		node = kid
	}
	return node, nil, false
}

// The place of a match the schema leaves to the data, where it stands alone or as a term of a meet.
func awaited(v Val) bool {
	if cj, ok := v.(*ConjunctVal); ok {
		return slices.ContainsFunc(cj.peg, awaited)
	}
	return selects(v)
}

// A `+` still to be made, alone, a term of a meet, or marked: what it may make is no step a path reads (ruling 147).
func sums(v Val) bool {
	switch n := v.(type) {
	case *PlusOpVal:
		return DONE != n.Dc()
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, sums)
	case *FuncVal:
		return ("type" == n.name || "hide" == n.name) && DONE != n.Dc() && sums(n.peg[0])
	}
	return false
}

func madeResults(ctx *Ctx, n *FuncVal) []Val {
	out := []Val{}
	for _, ri := range matchResults(n.peg) {
		if made := trialWhole(ctx, instanceClone(n.peg[ri], n.path), top()); nil != made {
			out = append(out, made)
		}
	}
	return out
}

// Whether a spread's template stands at a place, which may give a member there anything once the match is made.
func templated(ctx *Ctx, v Val) bool {
	switch n := v.(type) {
	case *MapVal:
		return nil != n.spread
	case *ListVal:
		return nil != n.spread
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, func(term Val) bool { return templated(ctx, term) })
	case *FuncVal:
		return selects(n) && slices.ContainsFunc(madeResults(ctx, n), func(made Val) bool { return templated(ctx, made) })
	}
	return false
}

// What the place of such a match supplies below it (ruling 124): a bag its members, a meet any term's, the match
// any result's, a path what it names, and a call still to be made, or a member under a template, whatever it will.
func supplies(ctx *Ctx, root, v Val, parts, seen []string) bool {
	if 0 == len(parts) {
		return true
	}
	switch n := v.(type) {
	case *MapVal, *ListVal:
		kid, rest, _ := walked(n, parts[:1])
		return nil != kid && 0 == len(rest) && (templated(ctx, n) || supplies(ctx, root, kid, parts[1:], seen))
	case *ConjunctVal:
		by := func(path []string) bool {
			return slices.ContainsFunc(n.peg, func(term Val) bool { return supplies(ctx, root, term, path, seen) })
		}
		return by(parts) || (templated(ctx, n) && by(parts[:1]))
	case *RefVal:
		to, on := onward(n, parts, seen)
		return nil == n.plainRefPath() || (nil != to && !namesNothing(root, to, ctx, on, true))
	case *FuncVal:
		if selects(n) {
			return slices.ContainsFunc(madeResults(ctx, n), func(made Val) bool { return supplies(ctx, root, made, parts, seen) })
		}
	case *PlusOpVal:
	default:
		return false
	}
	return DONE != v.Dc()
}

// Where a path that still waits leads on: what it names with the steps left, each such path followed once.
func onward(node Val, rest, seen []string) ([]string, []string) {
	r, ok := node.(*RefVal)
	if !ok {
		return nil, nil
	}
	to := r.plainRefPath()
	key := strings.Join(to, "\x00")
	if nil == to || slices.Contains(seen, key) {
		return nil, nil
	}
	return append(to, rest...), append(seen[:len(seen):len(seen)], key)
}

// A path that leads into its own place, or a maybe() of one, has nothing of its own there.
func asksBelow(v Val) bool {
	if f, ok := v.(*FuncVal); ok && "maybe" == f.name && 0 < len(f.peg) {
		return asksBelow(f.peg[0])
	}
	r, ok := v.(*RefVal)
	return ok && hasPrefix(r.plainRefPath(), r.path)
}

// A step to a member a settled value lacks, into a nested default, or into a waiting `+` no match's result leads to;
// another still waiting proves nothing, but a match the data decides holds what its terms and results supply.
func namesNothing(v Val, parts []string, ctx *Ctx, seen []string, result bool) bool {
	node, rest, missing := walked(v, parts)
	if missing || 0 == len(rest) {
		return missing
	}
	if nil == ctx {
		switch n := node.(type) {
		case *ConstraintVal:
			return true
		case *ConjunctVal:
			return !slices.ContainsFunc(n.peg, func(term Val) bool { return !namesNothing(term, rest, nil, nil, false) })
		}
		return DONE == node.Dc() || asksBelow(node)
	}
	if awaited(node) {
		return !supplies(ctx, v, node, rest, seen)
	}
	if !result && sums(node) {
		return true
	}
	to, on := onward(node, rest, seen)
	if nil == to {
		return DONE == node.Dc()
	}
	return awaitedAt(v, to, on) && namesNothing(v, to, ctx, on, result)
}

// Whether a path leads into the place of such a match, or of such a `+`, through the paths that wait on it.
func awaitedAt(v Val, parts, seen []string) bool {
	node, rest, _ := walked(v, parts)
	if 0 == len(rest) {
		return false
	}
	to, on := onward(node, rest, seen)
	return awaited(node) || sums(node) || (nil != to && awaitedAt(v, to, on))
}

// A preference met with another of its rank meets their override
// spaces as well, so a bound that narrowed either holds of the meet.
func (p *PrefVal) overMet(ctx *Ctx, pp *PrefVal, met Val) Val {
	mp := met.(*PrefVal)
	gate := p.superpeg
	if !valSame(p.superpeg, pp.superpeg) {
		gate = trialUnify(ctx, clonePath(p.superpeg, cp(p.path)), pp.superpeg)
	}
	if nil == gate || valSame(mp.superpeg, gate) {
		return met
	}
	mp.narrowed = gate
	mp.superpeg = gate
	mp.sole = false
	return mp
}

// The one arm a disjunction is left with has no parent type (ruling 115).
func (p *PrefVal) armAlone() Val {
	own := prefInnerPeg(p)
	if valSame(own, p.superpeg) {
		return p
	}
	out := clonePath(p, cp(p.path)).(*PrefVal)
	out.narrowed = clonePath(own, cp(p.path))
	out.superpeg = out.narrowed
	out.sole = true
	return out
}

// Unchanged on both counts is the SAME preference, returned as itself:
// minting a new one every pass would keep the fixpoint moving for ever.
func (p *PrefVal) stand(met, gate Val) Val {
	if valSame(met, prefInnerPeg(p)) && valSame(gate, p.superpeg) {
		return p
	}
	stood := p.restand(met)
	if sp, ok := stood.(*PrefVal); ok {
		sp.narrowed = gate
		sp.superpeg = gate
		sp.sole = p.sole
	}
	return stood
}

// Scalar defaults of one rank meet as the disjunctions they stand
// for: each stands only where the other's override space admits it.
func (p *PrefVal) meetPref(pp *PrefVal, ctx *Ctx, refuse func(string) *NilVal) Val {
	path := cp(p.path)

	gate := trialUnify(ctx, clonePath(p.superpeg, path),
		clonePath(pp.superpeg, path))
	if nil == gate {
		return refuse("empty")
	}

	strongMet := trialUnify(ctx, clonePath(prefInnerPeg(p), path),
		clonePath(pp.superpeg, path))
	weakMet := trialUnify(ctx, clonePath(p.superpeg, path),
		clonePath(prefInnerPeg(pp), path))

	if nil != strongMet && nil != weakMet {
		peg := trialUnify(ctx, clonePath(prefInnerPeg(p), path), prefInnerPeg(pp))
		if nil == peg {
			return refuse("pref_rank_clash")
		}
		return p.stand(peg, gate)
	}

	switch {
	case nil != strongMet:
		return p.stand(strongMet, gate)
	case nil != weakMet:
		return pp.stand(weakMet, gate)
	}
	return gate
}

func prefInnerPeg(v Val) Val {
	out := v
	for {
		p, ok := out.(*PrefVal)
		if !ok {
			return out
		}
		out = p.peg
	}
}

func (p *PrefVal) cjo() int { return 30000 }

func (p *PrefVal) superior() Val { return top() }
func (p *PrefVal) Canon() string { return prefText(p, CanonRiders, false) }

// prefText: an operand writing an infix operator is grouped (ruling 126); a
// default a meet narrowed reads back as that meet, so its `&` stands, down its
// ranks too.
func prefText(p *PrefVal, text func(Val) string, lent bool) string {
	narrowed := lent || nil != p.narrowed
	var inner string
	if q, ok := p.peg.(*PrefVal); ok && "" == riderText("", q) &&
		!q.markedType() && !q.markedHide() {
		inner = prefText(q, text, narrowed)
	} else {
		inner = text(p.peg)
	}
	if narrowed {
		return "*" + grouped(inner, "|+")
	}
	return "*" + grouped(inner, "&|+")
}

func (p *PrefVal) Gen(ctx *Ctx) (any, error) {
	if nil != p.genrec {
		return genHeld(ctx, p)
	}
	return p.peg.Gen(ctx)
}

// meetArm: an arm held at the default's place, met with the peer, and what refused them.
func (p *PrefVal) meetArm(ctx *Ctx, arm, peer Val) (out Val, refused []*NilVal) {
	refused = inTrial(ctx, func() {
		out = ctx.holdArm(p.path, arm, peer, false, func() Val {
			return unite(ctx, instanceClone(arm, cp(p.path)), freshPeer(peer))
		})
	})
	if 0 < len(refused) || out.Nil() {
		return nil, refused
	}
	return out, nil
}

func (p *PrefVal) Unify(peer Val, ctx *Ctx) Val {
	if nil == peer {
		peer = top()
	}
	// The peg is driven at the pref's own location (TS resolves it with
	// the same undescended ctx).
	slot := ctx.slot
	// Resolve the preferred value (e.g. a function) before comparing.
	// Once nothing moves, a default with a path to nothing in it is read no further: that path is its error.
	still := ctx.still
	if p.peg.Dc() != DONE && !(still && 0 < p.Dc() && nil != strayIn(ctx, prefInnerPeg(p), p.path)) {
		inner := prefInnerPeg(p)
		if ctx.apart {
			p.alone = nil
		}
		if nil == p.before && !ctx.apart && unread(inner) {
			p.before = instanceClone(inner, cp(p.path))
		}
		lone := p.alone
		if nil == lone && !ctx.apart {
			lone = p.before
		}
		// A default its peers have met may die here, so a copy is read.
		peg, met := p.peg, nil != p.narrowed
		was, borrows, errs, from := "", false, ctx.err, ctx.mark()
		if met {
			peg = instanceClone(p.peg, cp(p.path))
			ctx.err = nil
		}
		made := len(ctx.err)
		if still {
			was = p.peg.Canon()
		}
		read := ctx.holdRest(p.path, []Val{peer}, func() Val {
			out := ctx.holdArm(p.path, inner, nil, false, func() Val {
				return ctx.holdStar(func() Val {
					ctx.slot = slot
					return unite(ctx, peg, top())
				})
			})
			borrows = lent(ctx, from)
			return out
		})
		dies := read.Nil() || made < len(ctx.err)
		if met {
			own := ctx.err
			ctx.err = errs
			// The last arm of a choice has no parent type to leave.
			if dies && p.sole {
				ctx.err = append(ctx.err, own...)
				for _, e := range own[:min(1, len(own))] {
					read = e
				}
				return read
			}
		}
		// What stands beside can lend a path in the value a member the value lacks alone, and one that dies lifts as written.
		if nil != lone && unread(lone) && (nil != p.alone || dies || borrows) {
			if over := !met && dies || ctx.refusedSince(from); !over && (nil != p.alone || borrows) {
				lone = p.readOn(ctx, lone)
			}
			p.alone = lone
		}
		ctx.slot = slot
		// One that dies leaves the parent arm, as `x | super(x)` does.
		if met && dies {
			return unite(ctx, p.parentArm(ctx), peer)
		}
		// A default that reads as absent stays as written, since no value stands for it, and waits for nothing.
		p.absent = isAbsent(read)
		if !p.absent {
			still = still && was == read.Canon()
			p.peg = read
			p.rank = 0
			if inner, ok := p.peg.(*PrefVal); ok {
				p.rank = 1 + inner.rank
			}
			p.regate(ctx)
		}
	}

	refuse := func(code string) *NilVal {
		ctx.slot = slot
		return makeNilErr(ctx, code, p, peer)
	}
	// `*nil` is `nil | super(nil)`: no arm holds a value, as in `nil | nil`.
	if n, ok := prefInnerPeg(p).(*NilVal); ok && "literal_nil" == n.why {
		return refuse("empty")
	}

	var out Val
	waits := false
	switch pp := peer.(type) {
	case *PrefVal:
		if p.rank != pp.rank {
			return meetRanked(ctx, p, pp)
		}
		_, ps := prefInnerPeg(p).(*ScalarVal)
		_, qs := prefInnerPeg(pp).(*ScalarVal)
		switch {
		case ps && qs:
			out = p.meetPref(pp, ctx, refuse)
		default:
			peg := ctx.holdStar(func() Val {
				return trialUnify(ctx, instanceClone(prefInnerPeg(p), cp(p.path)), prefInnerPeg(pp))
			})
			if nil == peg {
				out = refuse("pref_rank_clash")
			} else {
				// Ruling 53: defaults of one rank read as one value.
				st := p.restand(peg)
				st.(*PrefVal).alone = clonePath(peg, cp(p.path))
				out = p.overMet(ctx, pp, st)
			}
		}
		if op, ok := out.(*PrefVal); ok {
			waits = prefInnerPeg(op).Dc() != DONE
		}
	case *DisjunctVal:
		return meetRanked(ctx, p, pp)
	default:
		if isTop(peer) {
			out = p
			waits = p.peg.Dc() != DONE
		} else {
			if nil == p.superpeg {
				p.regate(ctx)
			}

			inner := prefInnerPeg(p)
			// A path the value can't read on its own yet is read before a peer meets the preference.
			if unread(inner) && p.waitsForPath(ctx) {
				return waitingMeet(p, peer, p.path)
			}
			trials := ctx.trialsOf()
			cycles := trials.cycles
			met, refused := p.meetArm(ctx, inner, peer)
			// A cycle refused on the way depends on how deep it was met.
			if p.tried = nil; cycles == trials.cycles {
				p.tried = &triedPeer{peer, met, refused}
			}
			// With no parent type but its value, what the value makes is all there is.
			gate, over := met, Val(nil)
			if !valSame(inner, p.superpeg) {
				if nil != met {
					gate, _ = p.meetArm(ctx, p.superpeg, peer)
				} else if !p.armed {
					over, refused = p.meetArm(ctx, p.parentArm(ctx), peer)
				}
			}
			switch {
			case nil != over:
				return over
			case nil != met:
				waits = met.Dc() != DONE
				// A peer that empties the override space leaves the preference standing.
				if nil == gate { //coverage:ignore a parent type admits what its own value admits, but for no parent at all
					gate = p.superpeg
				}
				placed := p.fromPlace || !readsPlaceBy(p)
				out = p.stand(met, gate)
				out.setFromPlace(placed)
			case peer.Nil():
				// A peer that arrived already failed keeps its own
				// refusal: that is its failure, not the default's.
				out = peer
			default:
				dead := refuse("empty")
				dead.overKind = lostToKind(refused)
				out = dead
			}
		}
	}
	// Only a default whose own value still waits, as a path does before its target stands, is read again.
	if waits && !still {
		out.setDc(p.Dc() + 1)
	} else {
		if op, ok := out.(*PrefVal); ok && waits {
			if err := p.stray(ctx, prefInnerPeg(op)); nil != err {
				out = err
			}
		}
		out.setDc(DONE)
	}
	return out
}
