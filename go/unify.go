/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"slices"
	"sort"
	"strconv"
	"strings"
)

func unite(ctx *Ctx, a, b Val) Val {
	if nil != ctx.prov {
		outer := ctx.prov.place
		defer func() { ctx.prov.place = outer }()
		if nil != ctx.slot {
			ctx.prov.place = ctx.slot
		} else if nil == outer && nil != a {
			ctx.prov.place = a.vpath()
		}
	}

	errs := len(ctx.err)
	out := uniteRaw(ctx, a, b)
	if nil != out && out.Nil() {
		out = leftToCopies(ctx, out, a, b, errs)
	}

	if nil != ctx.prov {
		ctx.prov.record(ctx.prov.place, a, b, out)
	}
	if nil != out && !out.Nil() {
		out = rideOn(ctx, markOn(out, a, b), a, b)
	}
	if nil != ctx.reads && nil != out && !isTop(out) && !out.Nil() {
		if "" == out.readAddr() {
			org := ""
			if nil != a {
				org = a.readAddr()
			}
			if "" == org && nil != b {
				org = b.readAddr()
			}
			if "" != org {
				out.setReadAddr(org)
			}
		}
	}
	if (nil != a && nil != a.rereads()) || (nil != b && nil != b.rereads()) {
		out = rereadOn(out, a, b)
	}
	return out
}

// leftToCopies: in what only a copy reads, what a kind refused waits as written, and each copy reads its own.
func leftToCopies(ctx *Ctx, out, a, b Val, errs int) Val {
	aside := func(v Val) bool { return nil != v && (v.markedType() || v.markedHide()) }
	reads := func(v Val) bool { return holdsReread(v, rereadMade) || (DONE != v.Dc() && holdsRef(undriven(v, true))) }
	terms := append(append([]Val{}, rereadTerms(a)...), rereadTerms(b)...)
	lost := slices.ContainsFunc(terms, func(t Val) bool { d, isChoice := t.(*DisjunctVal); return isChoice && d.lostArm })
	stands := func(e *NilVal) bool { return !lost && !e.overKind }
	if ctx.trial || ctx.judged || !(ctx.aside || aside(a) || aside(b)) || nil == a || a.Nil() || (nil != b && b.Nil()) ||
		!slices.ContainsFunc(terms, reads) ||
		slices.ContainsFunc(append([]*NilVal{out.(*NilVal)}, ctx.err[errs:]...), stands) {
		return out
	}
	ctx.err = ctx.err[:errs]
	for i, t := range terms {
		terms[i] = cloneAt(undriven(t, false), a.vpath(), true)
	}
	if 1 == len(terms) {
		return terms[0]
	}
	held := newConjunct(terms)
	held.left = true
	held.path = cp(a.vpath())
	held.site.sp, held.site.spu, held.site.url, held.site.src = a.pos(), a.posu(), a.srcurl(), a.srctext()
	return held
}

// A staged call drives its arguments in place. Where `data`, a fold shows what it gave its data.
func undriven(v Val, data bool) Val {
	f, isCall := v.(*FuncVal)
	if !isCall || nil == f.writtenArgs {
		return v
	}
	w := *f
	w.peg, w.writtenArgs = f.writtenArgs, nil
	if data && nil != f.given {
		w.peg = f.given
	}
	return &w
}

func isPlain(t Val) bool { return nil == t || (isTop(t) && nil == t.rereads()) }

// What a value stands for as written: what a relative path read there, or the value itself.
func rereadTerms(t Val) []Val {
	if isPlain(t) {
		return nil
	}
	if terms := t.rereads(); nil != terms {
		return terms
	}
	return []Val{t}
}

// Whether a value, or one a map, a list or a meet in it holds, carries the mark.
func holds(v Val, mark func(Val) bool) bool {
	if mark(v) {
		return true
	}
	var kids []Val
	switch n := v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			kids = append(kids, n.peg[k])
		}
	case *ListVal:
		kids = n.peg
	case *ConjunctVal:
		kids = n.peg
	}
	return slices.ContainsFunc(kids, func(k Val) bool { return holds(k, mark) })
}

// overOpen: whether a bound in it is over a value still a kind, or, with `nils`, over a default too.
func overOpen(v Val, nils bool) bool {
	return holds(v, func(n Val) bool {
		switch t := n.(type) {
		case *ConstraintVal:
			return (t.overKind && !t.never) || "data" == t.kept
		case *NilVal:
			return nils && t.overKind
		}
		return false
	})
}

// A disjunction a meet or a call leaves ranks its defaults as a written one does, so its clash is
// the same error (foldArms in spec/Aontu/Meet.lean), in a spread's template too, read with its
// calls made (ruling 90). A copy is ranked: generation folds the tree's own.
func rankSettled(ctx *Ctx, v Val, at []string, seen map[Val]bool) {
	if seen[v] {
		return
	}
	seen[v] = true
	under := func(k Val, seg string) { rankSettled(ctx, k, append(append([]string{}, at...), seg), seen) }
	template := func(tmpl Val) {
		if nil != tmpl {
			under(madeTemplate(ctx, tmpl, append(append([]string{}, at...), "&")), "&")
		}
	}
	var kids []Val
	switch n := v.(type) {
	case *DisjunctVal:
		if !n.prefsRanked && !landsRead(n, false) {
			slot := ctx.slot
			ctx.slot = at
			clonePath(n, at).(*DisjunctVal).rankPrefs(ctx)
			ctx.slot = slot
		}
		kids = n.peg
	case *PrefVal:
		kids = []Val{n.peg}
	case *MapVal:
		for _, k := range n.keys {
			under(n.peg[k], k)
		}
		template(n.spread)
	case *ListVal:
		for i, el := range n.peg {
			under(el, strconv.Itoa(i))
		}
		template(n.spread)
	case *ConjunctVal:
		kids = n.peg
	case *FuncVal:
		if "type" == n.name || "hide" == n.name {
			kids = n.peg
		}
	}
	for _, k := range kids {
		rankSettled(ctx, k, at, seen)
	}
}

// madeTemplate is a spread's template with its calls made, or as written where it can't be
// or where it reads the member it lands on.
func madeTemplate(ctx *Ctx, tmpl Val, at []string) Val {
	if landsRead(tmpl, true) {
		return tmpl
	}
	slot := ctx.slot
	ctx.slot = at
	made := trialUnify(ctx, clonePath(tmpl, at), top())
	ctx.slot = slot
	if nil == made {
		return tmpl
	}
	return made
}

// landsRead: whether a template reads the member it lands on, a key, a hole or a relative path,
// and with any a path of either kind or a trial, which settling it early would read or move.
func landsRead(v Val, any bool) bool {
	in := func(k Val) bool { return landsRead(k, any) }
	switch n := v.(type) {
	case *RefVal:
		return any || !n.absolute
	case *PlaceVal:
		return true
	case *FuncVal:
		return "key" == n.name || "index" == n.name || slices.ContainsFunc(n.peg, in)
	case *MapVal:
		for _, k := range n.keys {
			if in(n.peg[k]) {
				return true
			}
		}
		return nil != n.spread && in(n.spread)
	case *ListVal:
		return slices.ContainsFunc(n.peg, in) || (nil != n.spread && in(n.spread))
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, in)
	case *DisjunctVal:
		return slices.ContainsFunc(n.peg, in)
	case *PrefVal:
		return in(n.peg)
	case *PlusOpVal:
		return slices.ContainsFunc(n.peg, in)
	case *ConstraintVal, *SealVal, *RelateVal, *PendingLinkVal, *RecurseVal, *ExpectVal, *GraphAtomVal:
		return any
	}
	return false
}

func rereadsMark(v Val) bool { return nil != v.rereads() }
func readsData(v Val) bool   { return rereadsMark(v) || nil != v.dataReads() }

// A copy makes a call over what a relative path read again (ruling 26), but for a wrapper's: its value is its argument.
// A filter's condition is still to be read, so a relative path in it counts.
func rereadCall(out Val, args []Val, peer Val, again func() Val, name string) Val {
	marked := func(a Val) bool {
		return rereadsMark(a) || (!wrapperFuncs[name] && holds(a, rereadsMark)) ||
			((generatorFuncs[name] || "maybe" == name) && holdsRelative(a)) || (foldFuncs[name] && holds(a, readsData)) ||
			(constraintAtoms[name] && holdsReread(a, rereadWaits))
	}
	if out.Nil() || !slices.ContainsFunc(args, marked) {
		return out
	}
	out = clonePath(out, cp(out.vpath()))
	out.setRereads(append([]Val{again()}, rereadTerms(peer)...))
	return out
}

// A meet keeps what a relative path read as written, beside the term it met (ruling 26).
// The mark goes on a value of this place's own, a meet's residue or a copy, and on none that holds a conflict.
func rereadOn(out, a, b Val) Val {
	terms := append(append([]Val{}, rereadTerms(a)...), rereadTerms(b)...)
	alone := isPlain(a) || isPlain(b)
	if nil == out || (alone && (out == a || out == b || nil != out.rereads())) || holds(out, Val.Nil) {
		return out
	}
	if !isConjunct(out) {
		out = clonePath(out, cp(out.vpath()))
	}
	out.setRereads(terms)
	return out
}

// refusedCycle: the refusal of a level past the depth budget.
func refusedCycle(ctx *Ctx, a, b Val) Val {
	maxDepth := ctx.budgetDepth
	if 0 == maxDepth {
		maxDepth = maxUniteDepth
	}
	if ctx.depth > maxDepth {
		t := ctx.trialsOf()
		t.spent++
		t.cycles++
		ctx.readsAt(refusedMark)
		t.cycle = makeNilErr(ctx, "unify_cycle", a, b)
		return t.cycle
	}
	if t := ctx.trials; nil != t && nil != t.cycle {
		spent := refusalLimit <= t.spent
		if (spent || cycleFloor < ctx.depth) && ctx.stands(t.cycle) {
			return t.cycle
		}
		if spent {
			ctx.readsAt(refusedMark)
			t.cycle = makeNilErr(ctx, "unify_cycle", a, b)
			return t.cycle
		}
	}
	return nil
}

// driveArg: an argument alone, in its caller's stead.
func driveArg(ctx *Ctx, a Val) Val {
	errs := len(ctx.err)
	ctx.depth++
	defer func() { ctx.depth-- }()
	if cycle := refusedCycle(ctx, a, top()); nil != cycle {
		return cycle
	}
	out := a.Unify(top(), ctx)
	if out.Nil() {
		return leftToCopies(ctx, out, a, top(), errs)
	}
	return out
}

func uniteRaw(ctx *Ctx, a, b Val) Val {
	if nil != a && nil != b && ((a.shut() && !isTop(b)) || (b.shut() && !isTop(a))) {
		return newConjunct([]Val{a, b}).Unify(top(), ctx)
	}

	// ABSENCE IS THE UNIT OF THE MEET. The dispatch below is
	// the LEFT operand's, so `&` commutes only if it is answered here.
	if nil != a && nil != b {
		if x, ok := a.(*AbsentVal); ok {
			return x.Unify(b, ctx)
		}
		if x, ok := b.(*AbsentVal); ok {
			return x.Unify(a, ctx)
		}
	}

	if a != nil && (b == nil || isTop(b)) && a.Dc() == DONE {
		return a
	}

	ctx.depth++
	defer func() { ctx.depth-- }()
	if cycle := refusedCycle(ctx, a, b); nil != cycle {
		return cycle
	}

	// Scope the caller's slot hint to the single dispatched Unify call,
	// so a hint never leaks across sibling drives.
	slot := ctx.slot
	ctx.slot = nil
	drive := func(v Val, peer Val) Val {
		ctx.slot = slot
		out := v.Unify(peer, ctx)
		ctx.slot = nil
		// Under an anchor, the data's choice or default stands where it lands, not where the data wrote it:
		// a check that waits in it reads from there.
		if nil != ctx.fixroot && nil != slot {
			switch out.(type) {
			case *DisjunctVal, *PrefVal:
				out.setvpath(cp(slot))
			}
		}
		return out
	}

	if a == nil {
		return b
	}
	if b == nil || isTop(b) {
		// No `a.Dc() == DONE` check: the fast path at the top already
		// returned for that case, so nothing reaching here is done.
		if ctx.metAgain(a.metBy(a), slot, a.vpath()) {
			return a
		}
		from, errs := ctx.mark(), len(ctx.err)
		out := drive(a, top())
		if DONE != out.Dc() {
			out.setMet(out, ctx.metSince(from, slot, out.vpath(), ctx.err[min(errs, len(ctx.err)):]))
		}
		return out
	}
	if isTop(a) {
		ctx.slot = slot
		return unite(ctx, b, top())
	}
	if a.Nil() {
		return a
	}
	if b.Nil() {
		return b
	}
	if isConjunct(a) || isExpect(a) {
		return drive(a, b)
	}
	// A graph atom answers from either side, even beside a driver.
	if drives(b) && !isGraphAtom(a) {
		return drive(b, a)
	}
	// These answer from either side, but a hole in a match matches nothing.
	switch b.(type) {
	case *ConstraintKindVal, *EmptyVal, *SealVal:
		if !drives(a) {
			return drive(b, a)
		}
	case *PlaceVal:
		if !drives(a) && !ctx.matchRead {
			return drive(b, a)
		}
	}
	_, opA := a.(*PlusOpVal)
	if _, opB := b.(*PlusOpVal); opB && DONE != b.Dc() && !opA && (isDisjunct(a) || !drives(a)) {
		return drive(b, a)
	}
	return drive(a, b)
}

func drives(v Val) bool {
	return isConjunct(v) || isDisjunct(v) || isPref(v) || isRef(v) || isVar(v) || isFunc(v) ||
		isExpect(v) || isPendingLink(v) || isGraphAtom(v) || isRecurse(v) || isDrivingOp(v)
}

const maxUniteDepth = 1000

// On the way back from a refused cycle, no other branch of it is unfolded as deep again.
const cycleFloor = 20

// A trial drops the refusal and tries its next arm as deep, so past this many all is refused.
const refusalLimit = 100

// linkSite is a link the output takes, where it stands, where its address
// is read from, a relation's for its leaf, and how to put a value there.
type linkSite struct {
	link *ScalarVal
	at   []string
	from []string
	put  func(Val)
}

// linksOf is the links a result holds where the output reads them:
// through maps, lists, marks and meets, the value a preference stands
// as, and the arms of a disjunction the rank rule picks, those of the
// lowest rank where any has one and every arm where none has. A
// spread's template holds no position, so its links are its members'.
func linksOf(root Val) []linkSite {
	var out []linkSite
	var visit func(n Val, put func(Val), at, under []string)
	visit = func(n Val, put func(Val), at, under []string) {
		switch v := n.(type) {
		case *ScalarVal:
			if nil != v.lk.to {
				from := under
				if v.lk.root || nil == under {
					from = at
				}
				out = append(out, linkSite{v, at, from, put})
			}
		case *MapVal:
			below := under
			if v.lk.root {
				below = append([]string{}, at...)
			}
			for _, k := range v.keys {
				k := k
				visit(v.peg[k], func(x Val) { v.peg[k] = x }, append(cp(at), k), below)
			}
		case *ListVal:
			below := under
			if v.lk.root {
				below = append([]string{}, at...)
			}
			for i := range v.peg {
				i := i
				visit(v.peg[i], func(x Val) { v.peg[i] = x }, append(cp(at), itoa(i)), below)
			}
		case *ConjunctVal:
			for i := range v.peg {
				i := i
				visit(v.peg[i], func(x Val) { v.peg[i] = x }, at, under)
			}
		case *DisjunctVal:
			rank := -1
			for _, a := range v.peg {
				if p, ok := a.(*PrefVal); ok && (0 > rank || p.rank < rank) {
					rank = p.rank
				}
			}
			for i, a := range v.peg {
				p, ok := a.(*PrefVal)
				if 0 > rank || (ok && rank == p.rank) {
					i := i
					visit(a, func(x Val) { v.peg[i] = x }, at, under)
				}
			}
		case *PrefVal:
			visit(v.peg, func(x Val) { v.peg = x }, at, under)
		}
	}
	visit(root, func(Val) {}, nil, nil)
	return out
}

// seatLinks: a link reads its address where it stands, so one a path
// reference copied is made again from its own place, and names nothing
// where its address climbs past the root. A template that is the
// recursive name the link stands in waits for data, and is not sent on
// from the copy.
func seatLinks(ctx *Ctx, links []linkSite) []linkSite {
	out := links[:0]
	for _, l := range links {
		text := l.link.peg.(string)
		addr, _ := parseAddress(text)
		if to, ok := addressPath(addr, l.from); ok && slices.Equal(to, l.link.lk.to) {
			out = append(out, l)
			continue
		}
		var sent []Val
		for _, t := range l.link.lk.relates {
			if !isRecurse(t) {
				sent = append(sent, t)
			}
		}
		made, ok := linkAt(text, l.from, nil, sent, l.link.lk.root)
		if !ok {
			n := makeNilErrFull(ctx, "rel_unresolved", l.link, nil, "relate",
				map[string]string{"addr": text})
			n.path = l.at
			l.put(n)
			continue
		}
		seated := *l.link
		seated.link = made.link
		seated.lk = made.lk
		seated.lk.relates = l.link.lk.relates
		seated.path = cp(l.from)
		l.put(&seated)
		l.link = &seated
		out = append(out, l)
	}
	return out
}

// rootLinks: a link with no `relate()` at or above it has one where it
// stands, as a copy of one link out of a bag of them does, so canon
// writes the call.
func rootLinks(root Val) {
	var visit func(n Val, put func(Val), under bool)
	visit = func(n Val, put func(Val), under bool) {
		switch v := n.(type) {
		case *ScalarVal:
			if nil != v.lk.to && !under && !v.lk.root {
				c := *v
				c.lk.root = true
				put(&c)
			}
		case *MapVal:
			for _, k := range v.keys {
				k := k
				visit(v.peg[k], func(x Val) { v.peg[k] = x }, under || v.lk.root)
			}
		case *ListVal:
			for i := range v.peg {
				i := i
				visit(v.peg[i], func(x Val) { v.peg[i] = x }, under || v.lk.root)
			}
		case *ConjunctVal:
			for i := range v.peg {
				i := i
				visit(v.peg[i], func(x Val) { v.peg[i] = x }, under)
			}
		case *DisjunctVal:
			for i := range v.peg {
				i := i
				visit(v.peg[i], func(x Val) { v.peg[i] = x }, under)
			}
		case *PrefVal:
			visit(v.peg, func(x Val) { v.peg = x }, under)
		}
	}
	visit(root, func(Val) {}, false)
}

// flowID: a template is the same as another only with the same
// templates in the links it holds, which its canon leaves out.
func flowID(key string, t Val, open map[Val]bool) string {
	if open[t] { //coverage:ignore a template is made before the link that carries it
		return key
	}
	open[t] = true
	var inner []string
	for _, l := range linksOf(t) {
		for _, f := range l.link.lk.flows {
			inner = append(inner, flowID(f.key, f.t, open))
		}
	}
	delete(open, t)
	sort.Strings(inner)
	id := key + "\x01" + t.Canon()
	if 0 < len(inner) {
		id += "\x02" + strings.Join(inner, "\x03")
	}
	return id
}

type flowAt struct {
	to []string
	t  Val
	id string
}

// flowsOf is the templates of the links the output takes whose targets
// the result holds, each once, in a fixed order.
func flowsOf(root Val, links []linkSite) []flowAt {
	seen := map[string]flowAt{}
	for _, l := range links {
		for _, f := range l.link.lk.flows {
			id := flowID(f.key, f.t, map[Val]bool{})
			to := strings.Split(f.key, "\x00")
			if _, dup := seen[id]; !dup {
				if _, ok := findAt(root, to); ok {
					seen[id] = flowAt{to, f.t, id}
				}
			}
		}
	}
	ids := make([]string, 0, len(seen))
	for id := range seen {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	out := make([]flowAt, 0, len(ids))
	for _, id := range ids {
		out = append(out, seen[id])
	}
	return out
}

// flowDoc is what meets each template at its target and asks nothing
// else: an open map holding the step's key as optional, or a list
// holding `any` before the step's position, as the result holds the
// container, down to the template.
func flowDoc(root Val, flows []flowAt, depth int) Val {
	var here []Val
	var below []flowAt
	for _, f := range flows {
		if depth == len(f.to) {
			here = append(here, landedAt(f.t, f.to))
		} else {
			below = append(below, f)
		}
	}
	if 0 < len(below) {
		var steps []string
		for _, f := range below {
			if !slices.Contains(steps, f.to[depth]) {
				steps = append(steps, f.to[depth])
			}
		}
		path := cp(below[0].to[:depth])
		inner := func(k string) Val {
			var sub []flowAt
			for _, f := range below {
				if k == f.to[depth] {
					sub = append(sub, f)
				}
			}
			at, _ := findAt(root, []string{k})
			return flowDoc(at.val, sub, depth+1)
		}
		if _, ok := root.(*ListVal); ok {
			last := 0
			for _, k := range steps {
				i, _ := strconv.Atoi(k)
				last = max(last, i)
			}
			items := make([]Val, 0, last+1)
			for i := 0; i <= last; i++ {
				if slices.Contains(steps, itoa(i)) {
					items = append(items, inner(itoa(i)))
				} else {
					items = append(items, top())
				}
			}
			l := newList(items)
			l.path = path
			here = append(here, l)
		} else {
			m := newMap()
			for _, k := range steps {
				m.set(k, inner(k))
			}
			m.optional = steps
			m.path = path
			here = append(here, m)
		}
	}
	if 1 == len(here) {
		return here[0]
	}
	return newConjunct(here)
}

// holdsLink is whether a tree holds a link anywhere, so that its
// evaluation has to start again with templates met in.
func holdsLink(v Val, seen map[Val]bool) bool {
	if nil == v || seen[v] {
		return false
	}
	seen[v] = true
	var kids []Val
	switch n := v.(type) {
	case *PendingLinkVal, *RelateVal:
		return true
	case *ScalarVal:
		return nil != n.lk.to
	case *FuncVal:
		if "relate" == n.name {
			return true
		}
		kids = n.peg
	case *MapVal:
		for _, k := range n.keys {
			kids = append(kids, n.peg[k])
		}
		kids = append(kids, n.spread)
	case *ListVal:
		kids = append(append(kids, n.peg...), n.spread)
	case *ConjunctVal:
		kids = n.peg
	case *DisjunctVal:
		kids = n.peg
	case *PlusOpVal:
		kids = n.peg
	case *PrefVal:
		kids = []Val{n.peg}
	}
	for _, k := range kids {
		if holdsLink(k, seen) {
			return true
		}
	}
	return false
}

func unifyRoot(root Val, ctx *Ctx) Val {
	if root.Nil() {
		return root
	}
	ctx.trialsOf()
	if over := aliasBudget(ctx, root); nil != over {
		return over
	}
	if loose := unboundHole(ctx, root); nil != loose {
		return loose
	}
	if cyc := aliasCycle(ctx, root); nil != cyc {
		return cyc
	}
	if call := unknownCall(ctx, root); nil != call {
		return call
	}
	ctx.tableNames = tableNames(root)
	ctx.refused = refusedIn(root)
	if nil == ctx.snapmap {
		ctx.snapmap = map[string]Val{}
	}
	// A trial's own run records none: its paths aren't the document's.
	if !ctx.trialRun {
		ctx.untaken = map[string]untakenRef{}
	}
	res := root
	// The pass budget: the spec constant unless the trust profile set
	// one (ctx.budgetPasses, zero = default).
	maxcc := ctx.budgetPasses
	if 0 == maxcc {
		maxcc = 9
	}
	// A document with links is evaluated in rounds: each round the
	// document as written, with the templates of the links the last
	// round's output takes met at their targets, until no template is
	// new. A copy of the first tree is kept for the rounds after it.
	errBase := len(ctx.err)
	var pristine Val
	if holdsLink(root, map[Val]bool{}) {
		pristine = instanceClone(root, root.vpath())
	}
	applied := ""
	var links []linkSite
	for round := 0; ; round++ {
		prevCanon := ""
		sawPrev := false
		lastCanon := ""
		sawLast := false
		settle, still := false, false
		for cc := 0; cc < maxcc && res.Dc() != DONE; cc++ {
			ctx.root = res
			ctx.depth = 0
			ctx.log = nil
			ctx.begins(cc)
			ctx.ways, ctx.bodies = map[wayKey]bool{}, map[string]Val{}
			ctx.settle, ctx.still = settle, still

			if cc == maxcc-1 {
				if sawLast {
					prevCanon = lastCanon
				} else {
					prevCanon = res.Canon()
				}
				sawPrev = true
			}

			res = unite(ctx, res, top())

			if res.Dc() != DONE {
				nowCanon := res.Canon()
				same := sawLast && lastCanon == nowCanon
				still = settle && same
				settle = same
				lastCanon = nowCanon
				sawLast = true
			}
		}
		if res.Dc() != DONE && len(ctx.err) == 0 && sawPrev && prevCanon != res.Canon() {
			// The hint names the budget and the still-refining paths
			// ({limit}/{paths}), as the TS residuePaths details do.
			paths := residuePaths(res, 4)
			joined := strings.Join(paths, " ")
			if joined == "" {
				joined = "$"
			}
			makeNilErrFull(ctx, "budget_passes", nil, nil, "resolve",
				map[string]string{"limit": strconv.Itoa(maxcc), "paths": joined})
		}

		links = seatLinks(ctx, linksOf(res))
		var flows []flowAt
		if nil != pristine {
			flows = flowsOf(res, links)
		}
		ids := make([]string, 0, len(flows))
		for _, f := range flows {
			ids = append(ids, f.id)
		}
		now := strings.Join(ids, "\n")
		if now == applied {
			break
		}
		if maxcc <= round {
			if 0 == len(ctx.err) {
				sent := strings.Split(applied, "\n")
				var paths []string
				for _, f := range flows {
					p := "$." + strings.Join(f.to, ".")
					if !slices.Contains(sent, f.id) && !slices.Contains(paths, p) {
						paths = append(paths, p)
					}
				}
				makeNilErrFull(ctx, "budget_passes", nil, nil, "resolve",
					map[string]string{"limit": strconv.Itoa(maxcc), "paths": strings.Join(paths, " ")})
			}
			break
		}
		applied = now
		ctx.err = ctx.err[:errBase]
		ctx.snapmap = map[string]Val{}
		if !ctx.trialRun {
			ctx.untaken = map[string]untakenRef{}
		}
		res = newConjunct([]Val{instanceClone(pristine, pristine.vpath()), flowDoc(res, flows, 0)})
	}

	rankSettled(ctx, res, []string{}, map[Val]bool{})

	// A path in a match result not taken names something in the settled tree (ruling 107), and so does
	// one that waits on a match the schema leaves to the data, or stands in it (ruling 124), or on a `+` (ruling 147).
	if nil != ctx.untaken && DONE != res.Dc() {
		heldToMatch(ctx, res)
		resultCycle(ctx, res)
		unmadeMeets(ctx, res)
	}
	if ctx.awaits && nil != ctx.ownroot {
		unmetWraps(ctx, res)
	}
	held := make([]string, 0, len(ctx.untaken))
	for k := range ctx.untaken {
		held = append(held, k)
	}
	sort.Strings(held)
	for _, k := range held {
		if u := ctx.untaken[k]; nil == u.to || namesNothing(res, u.to, ctx, nil, false) {
			makeNilErr(ctx, "no_path", u.ref, nil)
		}
	}

	// A link the output takes names something the document holds.
	for _, l := range links {
		if _, ok := findAt(res, l.link.lk.to); !ok {
			n := makeNilErrFull(ctx, "rel_unresolved", l.link, nil, "relate",
				map[string]string{"addr": l.link.peg.(string)})
			n.path = l.at
			l.put(n)
		}
	}

	rootLinks(res)

	// The settled tree's alias references canon as the values they name
	// (go/alias.go): attached once, after the last pass, from the
	// snapshot store this run kept.
	expandAliases(res, ctx.snapmap, ctx.err)
	ctx.root = res
	return res
}

// `hide(X) & Y` is refused as `hide(X & Y)` is. A mark whose argument never settles leaves the meet unmade, so each is
// made here where it stands, for its errors alone.
func unmadeMeets(ctx *Ctx, root Val) {
	errs, tree := []*NilVal{}, root

	bare := func(t Val) Val {
		for {
			f, ok := t.(*FuncVal)
			if !ok || !pendingMarkWrapper(f) {
				return t
			}
			t = f.peg[0]
		}
	}

	made := func(cj *ConjunctVal, at []string, put func(Val)) Val {
		terms := make([]Val, len(cj.peg))
		for i, t := range cj.peg {
			terms[i] = instanceClone(bare(t), at)
		}
		meet := newConjunct(terms)
		meet.path = cp(at)
		mark := cj.peg[slices.IndexFunc(cj.peg, pendingMarkWrapper)].(*FuncVal)
		whole := newFunc(mark.name, []Val{meet})
		whole.path, whole.site = cp(at), mark.site

		return settleAt(ctx, &tree, &errs, whole, at, put, false)
	}

	var visit func(v Val, at []string, put func(Val))
	var within func(v Val, at []string)
	within = func(v Val, at []string) {
		switch n := v.(type) {
		case *MapVal:
			for _, k := range n.keys {
				// A name an `emit` reads as its table is left as written, for the nodes to read.
				if !(n.isAliasKey(k) && ctx.tableNames[k]) {
					visit(n.peg[k], append(cp(at), k), func(w Val) { n.peg[k] = w })
				}
			}
		case *ListVal:
			for i := range n.peg {
				visit(n.peg[i], append(cp(at), strconv.Itoa(i)), func(w Val) { n.peg[i] = w })
			}
		case *ConjunctVal:
			for _, t := range n.peg {
				within(t, at)
			}
		case *FuncVal:
			if wrapperFuncs[n.name] && 0 < len(n.peg) {
				visit(n.peg[0], at, func(w Val) { n.peg[0] = w })
			}
		}
	}
	visit = func(v Val, at []string, put func(Val)) {
		if DONE == v.Dc() {
			return
		}
		if cj, ok := v.(*ConjunctVal); ok && pendingMarkWrapper(cj) {
			within(made(cj, at, put), at)
			put(v)
		} else {
			within(v, at)
		}
	}

	visit(root, nil, func(v Val) { tree = v })
	for _, e := range errs {
		ctx.adderr(e)
	}
}

// settleAt drives a value where it stands in a settled tree, by passes of its own, until it changes no more.
func settleAt(ctx *Ctx, tree *Val, errs *[]*NilVal, out Val, at []string, put func(Val), left bool) Val {
	last, settle, still := "", false, false
	maxcc := ctx.budgetPasses
	if 0 == maxcc {
		maxcc = 9
	}
	for cc := 0; cc < maxcc && DONE != out.Dc(); cc++ {
		put(out)
		pass := *ctx
		pass.begins(cc)
		pass.root, pass.err, pass.depth = *tree, *errs, 0
		pass.ways, pass.bodies = map[wayKey]bool{}, map[string]Val{}
		pass.settle, pass.still, pass.left = settle, still, left
		pass.untaken, pass.prov, pass.reads = nil, nil, nil
		pass.slot = cp(at)
		out = unite(&pass, out, top())
		*errs = pass.err
		now := out.Canon()
		same := last == now
		if still && same {
			break
		}
		still, settle, last = settle && same, same, now
	}
	put(out)
	return out
}

// unmetWraps: under vet, a call around a bag that the data left out is made where it stands, as it is where they meet it.
func unmetWraps(ctx *Ctx, root Val) {
	var within func(bag Val, at []string)
	visit := func(v Val, at []string, put func(Val)) {
		switch v.(type) {
		case *MapVal, *ListVal:
			within(v, at)
		default:
			if reopen(v) {
				settleAt(ctx, &root, &ctx.err, v, at, put, true)
			}
		}
	}
	within = func(bag Val, at []string) {
		switch n := bag.(type) {
		case *MapVal:
			for _, k := range n.keys {
				visit(n.peg[k], append(cp(at), k), func(w Val) { n.peg[k] = w })
			}
		case *ListVal:
			for i := range n.peg {
				visit(n.peg[i], append(cp(at), strconv.Itoa(i)), func(w Val) { n.peg[i] = w })
			}
		}
	}
	within(root, nil)
}

// reopen: does this value hold a call around a bag still to be made? A default is done once nothing moves, whatever its
// value waits for, so what holds such a call is opened to be read again. Evaluation leaves a call unmade that holds a
// must() or a check behind another, and a meet has met its peer, so those stay as they are.
func reopen(v Val) bool {
	f, call := v.(*FuncVal)
	if isConjunct(v) || call && holdsUnread(f) {
		return false
	}
	opened := call && wrapsBag(f, true)
	terms := heldBy(v)
	if p, starred := v.(*PrefVal); starred {
		terms = []Val{p.peg}
	}
	for _, t := range terms {
		opened = reopen(t) || opened
	}
	if opened {
		v.setDc(0)
	}
	return opened
}

// residuePaths is the Go twin of the TS residuePaths (ts/src/unify.ts):
// the first max non-done nodes of the residue, as $.dotted.paths,
// depth-first over bag children only.
func residuePaths(v Val, max int) []string {
	var out []string
	var visit func(n Val, isroot bool)
	visit = func(n Val, isroot bool) {
		if n == nil || max <= len(out) {
			return
		}
		if !isroot && n.Dc() != DONE {
			p := "$"
			if vp := n.vpath(); len(vp) > 0 {
				p = "$." + strings.Join(vp, ".")
			}
			out = append(out, p)
		}
		switch t := n.(type) {
		case *MapVal:
			for _, k := range t.keys {
				visit(t.peg[k], false)
			}
		case *ListVal:
			for _, e := range t.peg {
				visit(e, false)
			}
		}
	}
	visit(v, true)
	return out
}

// isDrivingOp: an op DRIVES while it holds a placeholder hole (G8
// phase 3, see place.go) or an operand that has not decided.
func isDrivingOp(v Val) bool {
	_, ok := v.(*PlusOpVal)
	return ok && (waitsOnHole(v) || holdsStaged(v))
}

func isScalarVal(v Val) bool {
	_, ok := v.(*ScalarVal)
	return ok
}

func isLeaf(v Val) bool {
	_, kind := v.(*ScalarKindVal)
	return kind || isScalarVal(v)
}
