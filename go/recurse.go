/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"slices"
	"strings"
)

// How each segment of a path counts a list's elements: as they stand, as a path is written, or as a file's root was
// placed.
type counts func(at int) int

const countStands, countWritten, countPlaced = -1, 0, 1

type RecurseVal struct {
	base
	// The target path, absolute from the root, as the reference spelled it.
	target []string
	counts counts
	// Expansion depth so far along this chain, charged against the
	// depth budget (the T-1 backstop).
	xc int
	// The path itself, while only a call that may answer without it leads back here: it's asked again on each pass.
	reask *RefVal
	// The relative path this is, which each level reads again where it stands.
	rel *RefVal
	// Copied by a path to where the relative one, which is `was` in a default, would name another place.
	away bool
	was  *RefVal
	// How many times each level is lifted to its parent type as it unfolds (ruling 169).
	lifted int
	// The copy() and the open() around it, which each level is under too.
	calls []string
	// Each level is a closed copy, as one of a type() is.
	seals bool
}

func newRecurse(target []string, xc int) *RecurseVal {
	r := &RecurseVal{target: target, xc: xc}
	r.site.sp = unsited
	// A settled residual: a type() body carrying one must settle, and
	// an unmet recursion is its own value until data arrives.
	r.dc = DONE
	return r
}

// LAST in a conjunct fold, after even the graph atoms: the residual
// wants to see the assembled concrete structure it expands against.
func (r *RecurseVal) cjo() int      { return 47000 }
func (r *RecurseVal) superior() Val { return top() }

// body is what the recursion unfolds, and whether a path reads it, which reads its top where it stands, as a name doesn't.
func (r *RecurseVal) body(ctx *Ctx) (Val, bool) {
	byPath := !r.ofName()
	if nil == ctx {
		return nil, byPath
	}
	var place []string
	read := func(path []string, how counts) Val {
		at := func(root Val) Val {
			there, _ := standingPath(root, path, how, false)
			node := walkPlace(root, there)
			if nil != node {
				place = there
			}
			return node
		}
		first, last := ctx.fixroot, ctx.root
		// A relative path reads the data that stand there too.
		if nil != r.rel {
			first, last = last, first
		}
		if node := at(first); nil != node {
			return node
		}
		return at(last)
	}
	// A hide() or type() still to settle marks the definition, not what a use of it unfolds, and one that is a path
	// unfolds as what it names.
	node := read(r.target, r.counts)
	for seen := map[Val]bool{}; nil != node && !seen[node]; {
		seen[node] = true
		switch n := node.(type) {
		case *RefVal:
			to, own := n.namedPlace(), 0
			if nil == to && byPath && n.isRelative() {
				to, own = n.pathFrom(place), n.keeps(place)
			}
			if nil != to {
				if named := read(to, n.counts(own)); nil != named {
					_, name := n.aliasKey()
					node, byPath = named, !name
				}
			}
		case *FuncVal:
			if pendingMarkWrapper(n) && 0 < len(n.peg) {
				node = n.peg[0]
			}
		}
	}
	// A pass changes a definition where it stands, so every use of it unfolds one copy, whichever is read first.
	at := strings.Join(place, "\x00")
	kept := ctx.bodies[at]
	if nil == kept && nil != node {
		kept = instanceClone(node, cp(node.vpath()))
		if nil != ctx.bodies {
			ctx.bodies[at] = kept
		}
	}
	return kept, byPath
}

// level is one level of the definition, once it has assembled, as its own path copies it here.
func (r *RecurseVal) level(ctx *Ctx) Val {
	bodyv, byPath := r.body(ctx)
	if nil == bodyv || (nil != r.rel && pendingCall(bodyv)) || 0 < r.lifted && !ctx.still && holdsStaged(bodyv) {
		return nil
	}
	// The parent type of a meet is that of what it makes.
	if met, ok := bodyv.(*ConjunctVal); ok && DONE != met.Dc() && (0 < r.lifted || nil != r.rel && slices.ContainsFunc(met.peg, isDisjunct)) {
		return nil
	}
	level := undeclared(instanceClone(bodyv, cp(r.path)))
	forceRootPath(level, cp(r.path))
	// A body that sits deeper than this place takes its paths from the place, as a copy does.
	if at := bodyv.vpath(); len(r.path) < len(at) && !slices.Contains(at, "&") {
		setPaths(level, cp(r.path))
	}
	root := r.path
	if byPath {
		asRead(level, false)
		if met, ok := level.(*ConjunctVal); ok {
			for _, t := range met.peg {
				if ref, ok := t.(*RefVal); ok && ref.isRelative() {
					if to := ref.pathFrom(bodyv.vpath()); nil != to {
						ref.fromTop(to)
					}
				}
			}
		}
	}
	if nil != r.rel {
		root = nil
	}
	level = liftCopy(rereadAt(level, cp(r.path), rereadWaits, root), r.seals && !slices.Contains(r.calls, "copy"))
	// Each level lifts as a default holding it does: read on its own first, before any data. The schema's own tree has
	// the level's names under others, so they're read in this one.
	names, lifting := ctx.names, ctx.lifting
	defer func() { ctx.names, ctx.lifting = names, lifting }()
	for range r.lifted {
		ctx.names, ctx.lifting = ctx.root, append(slices.Clip(lifting), r.key())
		markCopied(level, r.key())
		held := &PrefVal{peg: level}
		held.path = cp(r.path)
		held.resuper()
		level = held.typeOver(ctx, true)
	}
	// The calls go round the lift, as one still to be made has no parent type.
	return r.underCalls(level)
}

// lift is the parent type of the recursion, which no path asks again: a level reads whatever its target comes to.
func (r *RecurseVal) lift(path []string) Val {
	out := *r
	out.path, out.reask, out.dc = cp(path), nil, DONE
	out.lifted++
	return &out
}

// key tells one recursion from another: its target, and how often it's lifted.
func (r *RecurseVal) key() string {
	return itoa(r.lifted) + strings.Join(r.calls, ",") + "\x00" + strings.Join(r.target, "\x00")
}

func (r *RecurseVal) within(call string) {
	if !slices.Contains(r.calls, call) {
		r.calls = slices.Sorted(slices.Values(append(slices.Clip(r.calls), call)))
	}
}

// uncopied: a close() over a copy leaves the definition the seal that the copy lifts.
func (r *RecurseVal) uncopied() {
	r.calls = slices.DeleteFunc(slices.Clone(r.calls), func(call string) bool { return "copy" == call })
}

// shuts is a bare close(), which seals the meet it is a term of.
func shuts(t Val) bool {
	f, ok := t.(*FuncVal)
	_, seal := t.(*SealVal)
	return seal || (ok && "close" == f.name && 0 == len(f.peg))
}

// openLater opens what a level still waits for once it is there, so that the level stays the map it is.
func openLater(v Val) Val {
	if DONE == v.Dc() {
		return v
	}
	each := func(peg []Val) {
		for i, t := range peg {
			peg[i] = openLater(t)
		}
	}
	switch n := v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			n.peg[k] = openLater(n.peg[k])
		}
	case *ListVal:
		each(n.peg)
	case *ConjunctVal:
		if slices.ContainsFunc(n.peg, shuts) {
			return openCall(v)
		}
		each(n.peg)
	case *DisjunctVal:
		each(n.peg)
	case *PrefVal:
		n.peg = openLater(n.peg)
	case *RefVal, *FuncVal:
		return openCall(v)
	}
	return v
}

func openCall(v Val) Val {
	open := newFunc("open", []Val{v})
	open.path = cp(v.vpath())
	open.site.sp, open.site.spu, open.site.url, open.site.src = v.pos(), v.posu(), v.srcurl(), v.srctext()
	return open
}

// ofName is whether the recursion is a name's.
func (r *RecurseVal) ofName() bool {
	return 1 == len(r.target) && isAliasName(aliasBareName(r.target[0]))
}

// underCalls is a level of the recursion, which the copy() and the open() around it reach as they reach any other value.
func (r *RecurseVal) underCalls(level Val) Val {
	if slices.Contains(r.calls, "open") {
		sealBag(level, false, false, false)
		level = openLater(level)
	}
	if slices.Contains(r.calls, "copy") {
		return plainCopy(level, !r.ofName())
	}
	return level
}

// asked is what the path comes to now: this recursion again, or a value that doesn't lead back.
func (r *RecurseVal) asked(ctx *Ctx) Val {
	path := r.reask
	setPaths(path, cp(r.path))
	path.mtype, path.mhide = r.mtype, r.mhide
	path.setCopiedBy(r.copiedBy())
	path.rxc = r.xc
	return r.underCalls(path.Unify(top(), ctx))
}

// beside is a term the recursion waits with, which is settled beside a settled one until data arrives.
func (r *RecurseVal) beside(peer Val, waits bool) Val {
	out := newConjunct([]Val{r, peer})
	copyMarks(out, r)
	out.path = cp(r.path)
	out.waits = waits
	if !waits && DONE == peer.Dc() {
		out.setDc(DONE)
	}
	return out
}

// definition is what each level unfolds in a document, nil where a relative path makes the levels differ.
func (r *RecurseVal) definition(root Val) Val {
	if nil != r.rel {
		return nil
	}
	return walkTarget(root, r.target)
}

// walkTarget descends a tree by the residual's absolute target path,
// answering the definition node or nil.
func walkTarget(root Val, target []string) Val {
	node := root
	for _, seg := range target {
		switch n := throughRider(node).(type) {
		case *MapVal:
			node = n.peg[seg]
		case *ConjunctVal:
			node = declaration(n, seg)
		default:
			return nil
		}
		if nil == node {
			return nil
		}
	}
	return node
}

// walkPlace is walkTarget in a tree still unifying: it reads a list's element, and through a
// seal or a hide() or type() still to settle, as a path does.
func walkPlace(root Val, at []string) Val {
	node := root
	for _, seg := range at {
		switch n := unmarked(node).(type) {
		case *MapVal:
			node = n.peg[seg]
		case *ListVal:
			idx, ok := listIndex(seg)
			if !ok || len(n.peg) <= idx {
				return nil
			}
			node = n.peg[idx]
		case *ConjunctVal:
			node = declaration(n, seg)
		default:
			return nil
		}
		if nil == node {
			return nil
		}
	}
	return node
}

// termsAt is what each term of a meet still to make holds at a place.
func termsAt(node Val, at []string) []Val {
	if nil == node || 0 == len(at) {
		return slices.DeleteFunc([]Val{node}, func(v Val) bool { return nil == v })
	}
	cj, ok := unmarked(node).(*ConjunctVal)
	if !ok {
		return termsAt(walkPlace(node, at[:1]), at[1:])
	}
	var out []Val
	for _, t := range cj.peg {
		out = append(out, termsAt(t, at)...)
	}
	return out
}

// standingPath is a path with each position as where its element stands now, whatever the list has dropped since (rulings
// 18 and 24): a path counts an element found absent, but none that its own mark leaves out. False is a path to an absent
// element; one through it is read in the value the document comes to, whose lists count neither: `final`.
func standingPath(root Val, path []string, counts counts, final bool) ([]string, bool) {
	how := make([]int, len(path))
	moves := false
	for at := range path {
		how[at] = countWritten
		if _, ok := listIndex(path[at]); !ok {
			how[at] = countStands
		} else if nil != counts {
			how[at] = counts(at)
		}
		moves = moves || countStands != how[at]
	}
	if !moves {
		return path, true
	}
	out := cp(path)
	hide, typ := false, false
	node := root
	for at := 0; at < len(path) && nil != node; at++ {
		for _, v := range []Val{throughWrap(node), unmarked(node)} {
			f, call := v.(*FuncVal)
			hide = hide || v.markedHide() || (call && "hide" == f.name)
			typ = typ || v.markedType() || (call && "type" == f.name)
		}
		switch n := unmarked(node).(type) {
		case *MapVal:
			node = n.peg[out[at]]
		case *ListVal:
			to, ok := listIndex(path[at])
			if countStands != how[at] {
				to = standsAt(n, to, how[at], hide, typ, final)
				if !final && (0 > to || (to < len(n.peg) && isAbsent(n.peg[to]))) {
					if len(path)-1 == at {
						return path, false
					}
					return standingPath(root, path, counts, true)
				}
				out[at] = itoa(to)
			}
			node = nil
			if ok && 0 <= to && to < len(n.peg) {
				node = n.peg[to]
			}
		case *ConjunctVal:
			node = declaration(n, out[at])
		default:
			node = nil
		}
	}
	return out, true
}

// standsAt is where a position's element stands. One before it that could still be left out holds a path back, which
// waits with it.
func standsAt(l *ListVal, at, how int, hide, typ, final bool) int {
	if countPlaced == how && nil == l.was[0] {
		return at
	}
	places := l.counted
	if countPlaced == how {
		places = l.was[1]
	} else if final || nil == places {
		order, size := l.was[0], len(l.was[0])
		if final || nil == order {
			order, size = nil, len(l.peg)
		}
		places = []int{}
		for to := range size {
			if nil != order {
				to = order[to]
			}
			if 0 <= to && couldLeave(l.peg[to], hide, typ, final) {
				if at < len(places) {
					return places[at]
				}
				return to
			}
			if 0 > to || !(leavesItself(l.peg[to], hide, typ) || (final && isAbsent(l.peg[to]))) {
				places = append(places, to)
			}
			if final && at < len(places) {
				return to
			}
		}
		if !final {
			l.counted = places
		}
	}
	if len(places) <= at {
		return len(l.peg)
	}
	return places[at]
}

func couldLeave(e Val, hide, typ, final bool) bool {
	if DONE == e.Dc() {
		return false
	}
	f, call := e.(*FuncVal)
	return (final && undecided(e)) || (call && ("match" == f.name || "maybe" == f.name) &&
		slices.ContainsFunc(f.peg, func(arg Val) bool { return leavesItself(arg, hide, typ) }))
}

// leavesItself is whether an element's own mark, one its list has not, leaves it out.
func leavesItself(e Val, hide, typ bool) bool {
	e = throughWrap(e)
	switch n := e.(type) {
	case *FuncVal:
		if ("hide" == n.name && !hide) || ("type" == n.name && !typ) {
			return true
		}
	case *ConjunctVal:
		if slices.ContainsFunc(n.peg, func(t Val) bool { return leavesItself(t, hide, typ) }) {
			return true
		}
	}
	return (e.markedHide() && !hide) || (e.markedType() && !typ)
}

func unmarked(v Val) Val {
	v = throughWrap(v)
	if fv, ok := v.(*FuncVal); ok && pendingMarkWrapper(fv) && 0 < len(fv.peg) {
		return unmarked(fv.peg[0])
	}
	return v
}

func (r *RecurseVal) sameTarget(p *RecurseVal) bool {
	return r.key() == p.key() && r.sameRel(p)
}

func (r *RecurseVal) sameRel(p *RecurseVal) bool {
	return (nil == r.rel) == (nil == p.rel) && (nil == r.rel || r.rel.sameAs(p.rel))
}

// overCalled is whether it is met with itself under fewer calls: the seals and the marks they leave are the meet's.
func (r *RecurseVal) overCalled(p *RecurseVal) bool {
	return r.lifted == p.lifted && len(p.calls) < len(r.calls) && slices.Equal(r.target, p.target) && r.sameRel(p) &&
		!slices.ContainsFunc(p.calls, func(call string) bool { return !slices.Contains(r.calls, call) })
}

// copier marks a level's terms. One that a path from the top brings opens a level, but not one of a relative path: two
// could open without end.
func (r *RecurseVal) copier() string {
	if nil != r.rel {
		return relCopier + r.key()
	}
	return r.key()
}

const relCopier = "."

func (r *RecurseVal) fromTop(term Val) bool {
	by := term.copiedBy()
	_, target, _ := strings.Cut(by, "\x00")
	return nil != r.rel && !strings.HasPrefix(by, relCopier) && target != strings.Join(r.target, "\x00")
}

func (r *RecurseVal) Unify(peer Val, ctx *Ctx) Val {
	// The self-drive: the residual waits for structure. A nil-valued
	// peer never arrives; unite's ladder absorbs it.
	if nil == peer || isTop(peer) {
		if nil != r.reask {
			return r.asked(ctx)
		}
		return r
	}

	if pr, ok := peer.(*RecurseVal); ok && r.sameTarget(pr) {
		if nil != r.reask {
			return pr
		}
		return r
	}

	if pr, ok := peer.(*RecurseVal); ok && r.overCalled(pr) {
		return pr
	} else if ok && pr.overCalled(r) {
		return r
	}

	// A disjunction distributes over the residual, branch by branch.
	if dj, ok := peer.(*DisjunctVal); ok {
		return dj.Unify(r, ctx)
	}

	concrete := false
	switch p := peer.(type) {
	case *MapVal, *ListVal, *ScalarVal, *ScalarKindVal, *MapKindVal, *ListKindVal:
		concrete = true
	case *ConstraintVal:
		concrete = "" != p.domain && nil == p.pending
	}

	// CONCRETE STRUCTURE, or a kind or a scalar's bound, which pick the
	// body's branch as structure does: expand one level against it. An expansion's own copy
	// is not data, and waits for some: decision 7 of sketch/DEFINITION.0.md section 7.
	key := r.key()
	// A lift waits in a lift of its own level, read before any data.
	if concrete && ("" == peer.copiedBy() || r.fromTop(peer)) && !slices.Contains(ctx.lifting, key) {
		maxDepth := ctx.budgetDepth
		if 0 == maxDepth {
			maxDepth = maxUniteDepth
		}
		if maxDepth <= r.xc {
			return makeNilErrFull(ctx, "recursion_budget", r, peer, "recurse",
				map[string]string{"target": r.targetSpelling()})
		}
		// A definition this evaluation has refused as a cycle is not unfolded again, nor, in one pass, one that ran
		// past the depth budget with the same value: where a level is tried twice, each would double the work.
		trials := ctx.trialsOf()
		if refused := trials.cycleOf[key]; nil != refused {
			if ctx.stands(refused) {
				return refused
			}
			if past, seen := ctx.tooDeep[key+"\x00"+peer.Canon()]; seen && past <= r.xc {
				trials.cycles++
				ctx.readsAt(refusedMark)
				return makeNilErr(ctx, "unify_cycle", r, peer)
			}
		}
		level := r.level(ctx)
		if nil == level {
			// The definition has not assembled yet (an early pass).
			return r.beside(peer, true)
		}
		markCopied(level, r.copier())
		bumpRecurse(level, r.xc+1)
		cycles := trials.cycles
		// A default over another recursion opens against the term that opened this level.
		if "" != peer.copiedBy() && isPref(level) && isRecurse(prefInnerPeg(level)) {
			peer = instanceClone(peer, cp(peer.vpath()))
			peer.setCopiedBy("")
		}
		out := metData(unite(ctx, level, peer))
		// A level still to be read keeps the meet that holds it open.
		if c, ok := out.(*ConjunctVal); ok && DONE != c.dc {
			c.waits = true
		}
		if cycles != trials.cycles {
			trials.cycleOf[key] = trials.cycle
			if nil != ctx.tooDeep {
				ctx.tooDeep[key+"\x00"+peer.Canon()] = r.xc
			}
		}
		return out
	}

	return r.beside(peer, nil != r.reask)
}

func (r *RecurseVal) targetSpelling() string {
	segs := make([]string, len(r.target))
	for i, seg := range r.target {
		segs[i] = aliasPathSegment(seg)
	}
	if nil != r.rel && !r.away {
		return r.rel.Canon()
	}
	// A residual spells as the reference that made it, an alias by name.
	if 1 == len(segs) && aliasNameRe.MatchString(segs[0]) {
		return segs[0]
	}
	return "$." + strings.Join(segs, ".")
}

func (r *RecurseVal) Canon() string { return r.spelled(nil) }

// spelled: the calls lift seals, which the hash form writes and Canon leaves out.
func (r *RecurseVal) spelled(under []string) string {
	out := strings.Repeat("super(", r.lifted)
	for _, call := range under {
		out += call + "("
	}
	return out + r.targetSpelling() + strings.Repeat(")", r.lifted+len(under))
}

func (r *RecurseVal) Gen(ctx *Ctx) (any, error) {
	// An unexpanded residual in a demanded position refuses;
	// guardedness is emergent -- under an optional key the bag's
	// isolated context swallows this and drops the key.
	n := makeNilErrFull(ctx, "recursion_unexpanded", r, nil, "recurse",
		map[string]string{"target": r.targetSpelling()})
	if nil != ctx {
		return nil, nil
	}
	return nil, &AontuError{Msg: n.FullMessage("", "", nil), Code: "recursion_unexpanded"}
}

// A level that met data is data, whichever arm stands.
func metData(v Val) Val {
	v.setCopiedBy("")
	switch n := v.(type) {
	case *DisjunctVal:
		for _, arm := range n.peg {
			metData(arm)
		}
	case *PrefVal:
		metData(n.peg)
	}
	return v
}

func markCopied(level Val, target string) {
	walkMarkVals(level, func(n Val) { n.setCopiedBy(target) })
}

func writtenPlace(v Val) string {
	return fmt.Sprint(v.pos(), "\x00", v.srcurl())
}

// How a place is reached: in the open, in a call or a default that reads it, or in a call that may answer without it.
const (
	wayOpen = iota
	wayHeld
	wayPicked
)

// What a default or a call holds to answer with, beside what it chooses by, and how it holds it.
func answers(v Val) ([]Val, int) {
	switch n := v.(type) {
	case *PrefVal:
		return []Val{n.peg}, wayHeld
	case *FuncVal:
		switch n.name {
		case "copy", "move", "pref":
			return n.peg, wayOpen
		case "maybe", "super":
			return n.peg, wayHeld
		case "filter":
			return n.peg[min(1, len(n.peg)):], wayHeld
		}
		if generatorFuncs[n.name] && 0 < len(n.peg) {
			by := chosenBy(n, n.peg)
			return slices.DeleteFunc(slices.Clone(n.peg), func(a Val) bool { return slices.Contains(by, a) }), wayPicked
		}
	case *ConstraintVal:
		if nil != n.pending && "when" == n.pending.atom {
			return trialSchemas(n), wayPicked
		}
		if nil != n.pending && "must" == n.pending.atom {
			return n.pending.args[:1], wayHeld
		}
		out := slices.Clone(trialSchemas(n))
		for _, m := range n.musts {
			out = append(out, m.v)
		}
		return out, wayHeld
	}
	return nil, wayOpen
}

// ways is what of a value leads back to a place: a path in the open, or those written in a call or a default, each of
// which leads back only for itself, since each copy of it would be read again.
type ways struct {
	open, called bool
	held         map[string]int
}

// wayKey is a value read from a root, and the place it's asked of.
type wayKey struct {
	root, v Val
	target  string
	links   bool
	across  bool
	written string
}

// standsWithout is whether a choice stands without its default, a relative path to a place that isn't around it.
func standsWithout(arm Val, place []string) bool {
	held, ok := arm.(*PrefVal)
	if !ok {
		return false
	}
	terms := append(slices.Clone(held.peg.rereads()), held.peg)
	if met, ok := held.peg.(*ConjunctVal); ok {
		terms = met.peg
	}
	return slices.ContainsFunc(terms, func(t Val) bool {
		ref, ok := t.(*RefVal)
		return ok && ref.isRelative() && !around(ref.pathFrom(place), place)
	})
}

// waysBack follows each name or path v holds to what it names too, given the root. A relative path, given as `rel`, leads
// back where it comes to one written alike; what only stands beside a recursion copies it.
func waysBack(v Val, target []string, root Val, links bool, rel *RefVal) *ways {
	return waysAcross(v, target, root, links, rel, false)
}

// waysAcross follows other relative paths too, where `across`.
func waysAcross(v Val, target []string, root Val, links bool, rel *RefVal, across bool) *ways {
	out := &ways{held: map[string]int{}}
	// The places followed, and how each was reached.
	seen := map[string]int{}
	named := links || (1 == len(target) && isAliasName(aliasBareName(target[0])))
	// Whether it's written as the path asked of is, and reached past a key or an element.
	itself := func(path *RefVal, past bool) bool {
		return nil == rel || past && nil != path && path.sameAs(rel)
	}
	// A path from the top to a place around it is a recursion of its own, which a relative one beside it copies.
	inItself := func(v Val, at []string) bool {
		return nil != rel && nil != at && around(at, v.vpath())
	}
	// `way` is how the walk came here, `inside` whether v is written in a call, and `each` whether in a template, whose
	// calls are read at its members. `past` is whether a key or an element lies between, `by` whether a relative path.
	var follow func(v Val, place []string, way int, inside, each, past, by bool) bool
	follow = func(v Val, place []string, way int, inside, each, past, by bool) bool {
		if nil == v {
			return false
		}
		// What a seal puts around a template that is a path is no call of the template's.
		if f, ok := v.(*FuncVal); ok && f.arrives {
			v = f.peg[0]
		}
		written := v
		v = unmarked(v)
		if each && written != v {
			way, inside = max(way, wayHeld), true
		}
		within := func(e Val) bool { return follow(e, place, way, inside, each, past, by) }
		member := func(e Val, k string) bool { return follow(e, append(cp(place), k), way, inside, each, true, by) }
		template := func(e Val) bool { return follow(e, append(cp(place), "&"), way, inside, true, true, by) }
		// What the place it names reaches, as a name does.
		reaches := func(at []string, by bool) bool {
			key := fmt.Sprint(past, by, "\x00", strings.Join(at, "\x00"))
			if was, any := seen[key]; nil == root || nil == at || (any && was <= way) {
				return false
			}
			seen[key] = way
			to := []Val{walkPlace(root, at)}
			if nil == to[0] && across && by {
				to = termsAt(root, at)
			}
			out.called = out.called || 0 == len(to) || nil == to[0]
			return slices.ContainsFunc(to, func(t Val) bool { return follow(t, at, way, false, false, past, by) })
		}
		found := func(at string) bool {
			if was, any := out.held[at]; inside && (!any || way < was) {
				out.held[at] = way
			}
			out.called = out.called || wayOpen != way
			return wayOpen == way
		}
		// A level the data has reached still leads where the path it read does.
		if (nil != rel || across) && slices.ContainsFunc(v.rereads(), within) {
			return true
		}
		if arms := v.choice(); across && nil == rel && nil != arms && within(arms) {
			return true
		}
		back, may := false, nil != rel || !across || by
		switch n := v.(type) {
		case *RecurseVal:
			if nil == n.rel && nil == n.was && inItself(n, n.target) {
				return false
			}
			if may && slices.Equal(n.target, target) && (nil != rel || nil == n.rel) && (itself(n.rel, past) || itself(n.was, past)) {
				return found(writtenPlace(n))
			}
			return (across || nil == n.rel) && reaches(n.target, by || nil != n.rel)
		case *RefVal:
			to := n.namedPlace()
			if inItself(n, to) {
				return false
			}
			back := n.spells(target)
			if n.isRelative() && !back {
				to = n.pathFrom(place)
				back = nil != rel && slices.Equal(to, target)
			}
			if may && back && itself(n, past) {
				return found(writtenPlace(n))
			}
			return (across || !n.isRelative()) && reaches(to, by || n.isRelative())
		case *MapVal:
			back = slices.ContainsFunc(n.keys, func(k string) bool { return member(n.peg[k], k) }) || template(n.spread)
		case *ListVal:
			for i := 0; !back && i < len(n.peg); i++ {
				back = member(n.peg[i], itoa(i))
			}
			back = back || template(n.spread)
		case *ConjunctVal:
			back = slices.ContainsFunc(n.peg, within)
		case *DisjunctVal:
			back = slices.ContainsFunc(n.peg, func(arm Val) bool {
				return !((nil != rel || by) && 1 < len(n.peg) && standsWithout(arm, place)) && within(arm)
			})
		default:
			given, how := answers(v)
			if f, ok := v.(*FuncVal); ok && nil != rel && "maybe" == f.name {
				given = nil
			}
			// A relative path leads through a default as through what the default holds.
			if _, ok := v.(*PrefVal); ok && (nil != rel || by) {
				how = wayOpen
			}
			if each {
				how = max(how, wayHeld)
			}
			back = slices.ContainsFunc(given, func(e Val) bool {
				return follow(e, place, max(way, how), inside || wayOpen != how, each, past, by)
			})
		}
		// A link's template is part of a name's body: the name inside it makes the body recursive.
		return back || (named && slices.ContainsFunc(linkTemplates(v), within))
	}
	out.open = follow(v, target, wayOpen, false, false, false, false)
	return out
}

// leadsBack tells whether what a path reads leads back to it. A way by a call may open as the pass makes the call: it's
// looked for again. One by a call that may answer without this path is unsure until a settled pass changes nothing.
func leadsBack(ctx *Ctx, rv *RefVal, v Val, target []string) (back, unsure bool) {
	rv.across = false
	if back, unsure = leadsVia(ctx, rv, v, target); !back && !unsure {
		rv.across = true
		back, unsure = leadsVia(ctx, rv, v, target)
	}
	// Data that met a level on the way hides it, so the schema's own tree answers too.
	if !back && !unsure && nil != ctx.ownroot && rv.isRelative() && !rv.spells(target) {
		if own := walkPlace(ctx.ownroot, target); nil != own {
			back = waysAcross(own, target, ctx.ownroot, rv.template, rv, true).open
		}
	}
	return back || !unsure && rv.isRelative() && topReturns(ctx, v, target), unsure
}

// topReturns is whether the value of a place read its top by a relative path that leads back to the place.
func topReturns(ctx *Ctx, v Val, place []string) bool {
	return slices.ContainsFunc(v.rereads(), func(t Val) bool {
		ref, ok := t.(*RefVal)
		return ok && ref.isRelative() && waysAcross(ref, place, ctx.root, false, nil, true).open
	})
}

func leadsVia(ctx *Ctx, rv *RefVal, v Val, target []string) (back, unsure bool) {
	var rel *RefVal
	from := ""
	if rv.isRelative() && !rv.spells(target) {
		rel, from = rv, rv.Canon()
		// A place that the path stands in is one it leads back to, though it's still to assemble or to open.
		if around(target, rv.path) && (pendingCall(v) || holdsRecurse(v)) {
			return true, false
		}
	}
	key := wayKey{ctx.root, v, strings.Join(target, "\x00"), rv.template, rv.across, from}
	if open, known := ctx.ways[key]; known {
		return open, false
	}
	found := waysAcross(v, target, ctx.root, rv.template, rel, rv.across)
	if nil != ctx.ways && (found.open || !found.called) {
		ctx.ways[key] = found.open
	}
	held, any := found.held[writtenPlace(rv)]
	back = found.open || (any && (wayHeld == held || ctx.still))
	return back, any && !back
}

// around is whether a place lies around a path.
func around(place, path []string) bool {
	return len(place) < len(path) && slices.Equal(place, path[:len(place)])
}

// isRelative is whether a path starts from the map around it.
func (rv *RefVal) isRelative() bool { return !rv.absolute && nil == rv.froot }

// spells tells whether a path is written as these steps.
func (rv *RefVal) spells(target []string) bool {
	same := len(rv.peg) == len(target)
	for i, p := range rv.peg {
		seg, ok := p.(string)
		same = same && ok && seg == target[i]
	}
	return same
}

// Whether what a value names comes back to a name on the way there; each name is followed once.
func recurs(root, v Val, trail []string, done map[string]bool) bool {
	found := false
	walkVals(v, func(e Val) bool {
		ref, ok := e.(*RefVal)
		found = found || isRecurse(e)
		if !ok || found {
			return !found
		}
		if to := ref.namedPlace(); nil != to {
			key := strings.Join(to, "\x00")
			found = slices.Contains(trail, key)
			if !found && !done[key] {
				done[key] = true
				found = recurs(root, walkTarget(root, to), append(cp(trail), key), done)
			}
		}
		return !found
	}, map[Val]bool{})
	return found
}

// liftedAt is the lift of the recursion a template's name leads to, as the value it stands for is read at no member yet.
func liftedAt(root Val, ref *RefVal) Val {
	target := ref.namedPlace()
	if nil == target || !recurs(root, ref, nil, map[string]bool{}) {
		return nil
	}
	return ref.residual(target, 0, false).lift(ref.path)
}

// The place a name or an absolute path of plain steps names.
func (rv *RefVal) namedPlace() []string {
	if key, ok := rv.aliasKey(); ok {
		return []string{key}
	}
	if !rv.absolute || 0 == len(rv.peg) {
		return nil
	}
	at := make([]string, len(rv.peg))
	for i, p := range rv.peg {
		seg, ok := p.(string)
		if !ok {
			return nil
		}
		at[i] = seg
	}
	return at
}

// The templates a relate() call, a relation or a link holds.
func linkTemplates(v Val) []Val {
	switch n := v.(type) {
	case *FuncVal:
		if "relate" == n.name {
			return n.peg
		}
	case *RelateVal:
		return []Val{n.tval}
	case *PendingLinkVal:
		return []Val{n.tval}
	case *ScalarVal:
		return n.lk.relates
	}
	return nil
}

func isRecurse(v Val) bool {
	_, ok := v.(*RecurseVal)
	return ok
}

// holdsRecurse is whether a value holds a recursion, or a template that may: its path is read at its members.
func holdsRecurse(v Val) bool {
	found := false
	walkVals(v, func(e Val) bool {
		var spread Val
		switch n := e.(type) {
		case *MapVal:
			spread = n.spread
		case *ListVal:
			spread = n.spread
		}
		found = found || isRecurse(e) || holdsRef(spread)
		return !found
	}, map[Val]bool{})
	return found
}

// unexpanded is the recursion that a value comes to with nothing beside it but what an expansion copied.
func unexpanded(v Val) *RecurseVal {
	rest := []Val{v}
	if cj, ok := v.(*ConjunctVal); ok {
		rest = slices.DeleteFunc(slices.Clone(cj.peg), func(t Val) bool { return "" != t.copiedBy() && !isRecurse(t) })
	}
	if 1 != len(rest) {
		return nil
	}
	rec, _ := rest[0].(*RecurseVal)
	return rec
}

// bumpRecurse stamps the expansion depth onto every residual inside a
// freshly cloned level, so descent is charged along the chain.
func bumpRecurse(v Val, xc int) {
	switch n := v.(type) {
	case *RecurseVal:
		if n.xc < xc {
			n.xc = xc
		}
	case *RefVal:
		if n.rxc < xc {
			n.rxc = xc
		}
	case *MapVal:
		for _, k := range n.keys {
			bumpRecurse(n.peg[k], xc)
		}
		if nil != n.spread {
			bumpRecurse(n.spread, xc)
		}
	case *ListVal:
		for _, e := range n.peg {
			bumpRecurse(e, xc)
		}
		if nil != n.spread {
			bumpRecurse(n.spread, xc)
		}
	case *ConjunctVal:
		for _, e := range n.peg {
			bumpRecurse(e, xc)
		}
	}
}

// A bare alias name, whole.
func isAliasName(name string) bool { return aliasRe.FindString(name) == name }
