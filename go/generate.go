/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"slices"
	"sort"
	"strconv"
	"strings"
)

// packRead is what a pack reads before it fires: each member under the
// key its child takes, the code naming what is wrong, or the refusal
// its key template answered.
type packRead struct {
	members []member
	code    string
	refused Val
}

// packMembers reads the members of a pack's data, nil while its key
// template waits. For a list without one the strings themselves are the
// keys: keys are DATA, never position, or reordering the list would
// churn every generated child (the Terraform `count` lesson).
func packMembers(ctx *Ctx, args []Val, base []string) *packRead {
	// The candidates are the bag's MEMBERS -- what generation would
	// emit (members.go, BUGS.md §79) -- so a hidden key, or a hidden
	// name in a list of names, packs nothing.
	data := args[0]
	if !isBag(data) {
		return &packRead{code: "pack_data"}
	}
	members := bagMembers(data, ctx)
	if 3 == len(args) {
		out := make([]member, 0, len(members))
		for _, m := range members {
			read := readKey(ctx, args[2], m.val, append(cp(base), m.key))
			if DONE != read.Dc() {
				return nil
			}
			if read.Nil() {
				return &packRead{refused: read}
			}
			name, ok := nameOf(unpref(read))
			if !ok {
				return &packRead{code: "pack_key"}
			}
			out = append(out, member{key: name, val: m.val})
		}
		return &packRead{members: out}
	}
	if _, isMap := data.(*MapVal); isMap {
		return &packRead{members: members}
	}
	out := make([]member, 0, len(members))
	for _, m := range members {
		name, ok := nameOf(unpref(m.val))
		if !ok {
			return &packRead{code: "pack_key"}
		}
		out = append(out, member{key: name, val: m.val})
	}
	return &packRead{members: out}
}

func nameOf(v Val) (string, bool) {
	sv, ok := v.(*ScalarVal)
	if !ok || KindString != sv.kind {
		return "", false
	}
	s, _ := sv.peg.(string)
	return s, true
}

// readKey reads the key template for one member where it stands, run to a
// fixpoint as the admission trial runs its meet, its refusals kept until
// it answers.
func readKey(ctx *Ctx, k, m Val, slot []string) Val {
	inst := instanceClone(k, slot)
	setPaths(inst, slot)
	out := fillPlace(inst, m)
	ctx.trialsOf()
	kctx := *ctx
	kctx.err = nil
	maxcc := ctx.budgetPasses
	if 0 == maxcc {
		maxcc = 9
	}
	kctx.settle, kctx.still = false, false
	last := ""
	for cc := 0; DONE != out.Dc() && cc < maxcc; cc++ {
		kctx.begins(cc)
		kctx.slot = slot
		out = unite(&kctx, out, top())
		now := out.Canon()
		if kctx.still && now == last {
			break
		}
		kctx.still = kctx.settle && now == last
		kctx.settle = now == last
		last = now
	}
	if out.Nil() {
		ctx.err = append(ctx.err, kctx.err...)
	}
	return out
}

func bagValues(data Val, ctx *Ctx) ([]Val, bool) {
	if !isBag(data) {
		return nil, false
	}
	return memberVals(data, ctx), true
}

func packFunc(ctx *Ctx, f *FuncVal, base []string, args []Val) Val {
	read := f.packed
	if "" != read.code {
		return makeNilErr(ctx, read.code, f, nil)
	}
	if nil != read.refused {
		return read.refused
	}

	ctx.holds(base, true)
	tmpl := args[1]
	out := newMap()
	for _, m := range read.members {
		key := m.key
		kslot := append(cp(base), key)
		inst := instanceClone(tmpl, kslot)
		setPaths(inst, kslot)
		child := fillPlace(inst, m.val)
		if prev, seen := out.peg[key]; seen {
			// Duplicate generated keys are not an error: the colliding
			// children unify, exactly as duplicate source keys merge.
			ctx.slot = kslot
			out.peg[key] = unite(ctx, prev, child)
			continue
		}
		out.keys = append(out.keys, key)
		out.peg[key] = child
	}
	out.setvpath(cp(base))
	return out
}

// trialUnify is a TRIAL meet: does a unify with b, and if so as what?
// Failure is an ANSWER rather than an error, so the error list is
// swapped for a throwaway one exactly as DisjunctVal's member trials do
// (disjunct.go). Mirrors trialUnify in ts/src/val/FuncBaseVal.ts.
func trialUnify(ctx *Ctx, a, b Val) Val {
	return trialWith(ctx, a, b, false)
}

// trialWhole takes the meet with the members that failed in it, where only the meet itself has to stand.
func trialWhole(ctx *Ctx, a, b Val) Val {
	return trialWith(ctx, a, b, true)
}

func trialWith(ctx *Ctx, a, b Val, whole bool) Val {
	var out Val
	errs := inTrial(ctx, func() { out = unite(ctx, a, b) })
	if (!whole && 0 < len(errs)) || (nil != out && out.Nil()) {
		return nil
	}
	return out
}

// inTrial answers the errors a trial makes: those, and the paths it leaves untaken, are its own.
func inTrial(ctx *Ctx, trial func()) []*NilVal {
	saved, savedTrial, savedUntaken := ctx.err, ctx.trial, ctx.untaken
	ctx.err, ctx.trial, ctx.untaken = []*NilVal{}, true, nil
	defer func() { ctx.err, ctx.trial, ctx.untaken = saved, savedTrial, savedUntaken }()
	trial()
	return ctx.err
}

// Did the meet ADD a key or narrow a leaf, or only constrain? MEMBERS,
// not raw keys, so an unfilled optional is not something to add.
func sameKids(a, b Val, ctx *Ctx, admit bool) bool {
	if nil == a || nil == b {
		return nil == a && nil == b
	}
	if admit && b.Nil() {
		return false
	}
	if d, ok := b.(*DisjunctVal); ok && admit {
		if _, both := a.(*DisjunctVal); !both {
			for _, arm := range d.peg {
				if p, isPref := arm.(*PrefVal); isPref {
					arm = p.peg
				}
				if sameKids(a, arm, ctx, admit) {
					return true
				}
			}
			return false
		}
	}
	if isBag(a) {
		if !isBag(b) {
			return false
		}
		am := bagMembers(a, ctx)
		bm := bagMembers(b, ctx)
		if bmap, isMap := b.(*MapVal); isMap && admit {
			bm = heldMembers(bmap, am, bm)
		}
		if len(am) != len(bm) {
			return false
		}
		peers := make(map[string]Val, len(bm))
		for _, m := range bm {
			peers[m.key] = m.val
		}
		for _, m := range am {
			peer, has := peers[m.key]
			if !has || !sameKids(m.val, peer, ctx, admit) {
				return false
			}
		}
		return true
	}
	return a.Canon() == b.Canon()
}

// The meet's members but those it makes optional and the value leaves out.
func heldMembers(b *MapVal, am, bm []member) []member {
	held := make(map[string]bool, len(am))
	for _, m := range am {
		held[m.key] = true
	}
	out := make([]member, 0, len(bm))
	for _, m := range bm {
		if held[m.key] || !b.isOptional(m.key) {
			out = append(out, m)
		}
	}
	return out
}

// A pref-free disjunction is several values at once: any match counts.
// A condition that admits reads the meet's disjunction by any arm, and a
// member it makes optional, which the value leaves out, as no member;
// emit's dispatch, a meet that narrows nothing, does neither.
func sameMembers(a, b Val, ctx *Ctx, admit bool) bool {
	if d, isDis := a.(*DisjunctVal); isDis {
		for _, m := range d.peg {
			if _, isPref := m.(*PrefVal); isPref {
				return sameKids(a, b, ctx, admit)
			}
		}
		return true
	}
	return sameKids(a, b, ctx, admit)
}

var makers = map[string]bool{"pack": true, "each": true, "apply": true, "match": true, "emit": true}

func making(v Val) bool {
	if _, ok := v.(*RefVal); ok {
		return true
	}
	f, ok := v.(*FuncVal)
	return ok && DONE != f.dc && makers[f.name]
}

// A member a generator or a path is still to make is not yet where a path reads it; a generator's input is.
func unmade(ctx *Ctx, path []string) bool {
	for i := range path {
		if slices.Contains(ctx.feeds, fmt.Sprintf("%q", path[:i])) {
			continue
		}
		node := unmarked(walkPlace(ctx.root, path[:i]))
		if cj, ok := node.(*ConjunctVal); making(node) || (ok && slices.ContainsFunc(cj.peg, making)) {
			return true
		}
	}
	return false
}

// Whether v, or a path it reads where at is, waits for a call still to be made, but the one at own that asks or one it
// feeds: a trial of v can't tell yet. A path in what a call is given waits for what it reads to be done too.
func awaitsCall(ctx *Ctx, v Val, own, at []string) bool {
	if ctx.still || isScalarVal(v) {
		return false
	}
	made := append(cp(ctx.feeds), fmt.Sprintf("%q", own))
	saved, snap, inst := ctx.slot, ctx.argsnap, instanceClone(v, at)
	ctx.argsnap = false
	setPaths(inst, at)
	found, asked, seen := false, map[string]bool{}, map[Val]bool{}
	var visit func(Val) bool
	visit = func(t Val) bool {
		if f, ok := t.(*FuncVal); ok && (stagedFuncs[f.name] || "maybe" == f.name) && DONE != f.dc && !ctx.settle {
			found = true
		}
		if rv, ok := t.(*RefVal); ok {
			place := rv.plainRefPath()
			if nil == place {
				place = []string{rv.Canon()}
			}
			// Each place is asked once, or a definition that names itself would be read level after level.
			if target := strings.Join(place, "\x00"); !asked[target] {
				asked[target] = true
				ctx.slot = rv.path
				read := rv.find(ctx, false)
				found = found || rv.stalled(made...) || snap && nil != read && DONE != read.Dc()
				walkVals(read, visit, seen)
			}
		}
		return !found
	}
	inTrial(ctx, func() { walkVals(inst, visit, seen) })
	ctx.slot, ctx.argsnap = saved, snap
	return found
}

func filterFunc(ctx *Ctx, f *FuncVal, base []string, args []Val) Val {
	var data Val = top()
	if 0 < len(args) {
		data = args[0]
	}
	var cond Val = top()
	if 1 < len(args) {
		cond = args[1]
	}

	keeps := func(child Val, slot []string) bool {
		ctx.slot = slot
		inst := unmarkedTrial(instanceClone(cond, slot), false)
		setPaths(inst, slot)
		test := fillPlace(inst, child)
		// Each value the child admits must be admitted: a disjunction is read arm by arm (ruling 51), and one a
		// member holds by the meet, which has to leave it as it is.
		arms := []Val{child}
		if d, ok := child.(*DisjunctVal); ok {
			arms = d.peg
		}
		decided, all := true, true
		if m, ok := test.(*MapVal); ok && 0 < len(m.aliasKeys) {
			decided = false
			arms = nil
		}
		// A list is its own length however it reaches the condition (ruling 114).
		read := test
		if 0 < len(arms) {
			ctx.slot = slot
			if r := trialUnify(ctx, clonePath(test, cp(slot)), top()); nil != r {
				read = r
			}
		}
		for _, arm := range arms {
			arm = prefInnerPeg(arm)
			own, gens := ownJSON(arm, ctx, slot)
			if !gens || defaulted(arm) {
				decided = false
				break
			}
			admits, ok := admitsAs(ctx, test, arm, own, slot, true)
			if !ok {
				decided = false
				break
			}
			all = all && admits && !sealedMiss(read, own)
		}
		// A default alone also stands for its parent type, which the condition must admit whole.
		if pc, lone := child.(*PrefVal); lone && decided && all {
			st := &subState{profile: "values", pairs: newSubPairs()}
			switch subsumeNode(st, nil, test, pc.superpeg) {
			case subYes:
			case subNo:
				all = false
			default:
				decided = false
			}
		}
		if decided {
			return all
		}
		ctx.slot = slot
		met := trialUnify(ctx, clonePath(child, slot), test)
		return nil != met && sameMembers(child, met, ctx, true)
	}

	// The candidates are the bag's MEMBERS -- what generation would
	// emit (members.go, BUGS.md §79) -- so a hidden child is never
	// selected into the result.
	switch data.(type) {
	case *MapVal:
		ctx.holds(base, true)
		out := newMap()
		for _, m := range bagMembers(data, ctx) {
			kslot := append(cp(base), m.key)
			if keeps(m.val, kslot) {
				out.keys = append(out.keys, m.key)
				out.peg[m.key] = clonePath(m.val, kslot)
			}
		}
		out.setvpath(cp(base))
		return out
	case *ListVal:
		ctx.holds(base, false)
		elems := []Val{}
		for _, m := range bagMembers(data, ctx) {
			islot := append(cp(base), itoa(len(elems)))
			if keeps(m.val, islot) {
				elems = append(elems, clonePath(m.val, islot))
			}
		}
		out := newList(elems)
		out.setvpath(cp(base))
		return out
	}

	return makeNilErr(ctx, "filter_data", f, nil)
}

// matchHasDefault reports whether the last argument is a trailing
// default rather than half of a pattern/result pair.
func matchHasDefault(peg []Val) bool {
	return 0 == len(peg)%2
}

func effectiveScrutinee(v Val) Val {
	out := v
	if d, ok := out.(*DisjunctVal); ok {
		// Generation picks the LOWEST rank (subEffectiveDefault in
		// subsume.go; `a:**1|*2` generates 2). rankPrefs leaves at most
		// one pref standing in a settled disjunct, so the scan is
		// defensive.
		var best *PrefVal
		for _, m := range d.peg {
			if p, ok := m.(*PrefVal); ok && (nil == best || p.rank < best.rank) {
				best = p
			}
		}
		if nil == best {
			return v
		}
		out = best
	}
	return prefInnerPeg(out)
}

// outputOf is the scrutinee as the output reads it: a member the generated value leaves out is no member.
func outputOf(v Val, own any) Val {
	m, ok := v.(*MapVal)
	j, jok := own.(map[string]any)
	if !ok || !jok {
		return v
	}
	out := clonePath(m, m.vpath()).(*MapVal)
	peg := map[string]Val{}
	keys := []string{}
	for _, k := range out.keys {
		if c, in := j[k]; in && nil != out.peg[k] {
			peg[k] = outputOf(out.peg[k], c)
			keys = append(keys, k)
		}
	}
	optional := []string{}
	for _, k := range out.optional {
		if _, in := peg[k]; in {
			optional = append(optional, k)
		}
	}
	out.peg, out.keys, out.optional = peg, keys, optional
	return out
}

// Where a match's results stand among its arguments, the default first.
func matchResults(args []Val) []int {
	last := len(args)
	results := []int{}
	if matchHasDefault(args) {
		last--
		results = append(results, last)
	}
	for ri := 2; ri < last; ri += 2 {
		results = append(results, ri)
	}
	return results
}

// What a match chooses by, its scrutinee and each pattern, and the results it could take, each in the order written.
func matchParts(args []Val) (choice, results []Val) {
	last := len(args)
	if matchHasDefault(args) {
		last--
	}
	for i, arg := range args {
		if 0 < i && (0 == i%2 || i == last) {
			results = append(results, arg)
		} else {
			choice = append(choice, arg)
		}
	}
	return choice, results
}

// matchAsked: what a match chooses by, as written.
func matchAsked(f *FuncVal) []Val {
	if nil != f.asks {
		return f.asks
	}
	choice, _ := matchParts(f.peg)
	return choice
}

// matchReadsOwn: whether the scrutinee or a pattern reads the match's own place.
func matchReadsOwn(f *FuncVal) bool {
	choice, _ := matchParts(f.peg)
	return slices.ContainsFunc(choice, func(arg Val) bool { return readsPlace(arg, f.path) })
}

func untakenKey(r *RefVal, to []string) string {
	key := "\x00"
	if nil != to {
		key = strings.Join(to, "\x00")
	}
	return strings.Join(r.path, "\x00") + "\x00\x00" + key
}

// One record to a path and its place, whichever match holds it.
func noteUntaken(ctx *Ctx, r *RefVal) {
	to := r.plainRefPath()
	// A path of written steps that has no place climbs off the top, and names nothing.
	if nil != to || r.written() {
		ctx.untaken[untakenKey(r, to)] = untakenRef{r, to}
	}
}

// A spread that is a path, read before its place settles, is read again once the tree does (ruling 146).
func spreadWaits(ctx *Ctx, r *RefVal, waits bool) {
	if nil != ctx.untaken {
		if waits {
			noteUntaken(ctx, r)
		} else {
			delete(ctx.untaken, untakenKey(r, r.plainRefPath()))
		}
	}
}

// The paths of the results not taken still have to name something once the document settles (ruling 107), but not a
// spread an emit leaves to its node, which nothing reads there (ruling 146).
func matchTaking(ctx *Ctx, args []Val, base []string, taken int) Val {
	if nil != ctx.untaken {
		for _, ri := range matchResults(args) {
			if ri != taken {
				strictRefs(instanceClone(args[ri], base), func(r *RefVal) {
					if !r.unbound {
						noteUntaken(ctx, r)
					}
				}, false, false, nil)
			}
		}
	}
	return clonePath(args[taken], base)
}

// Once the tree settles, a path that waits on a match the schema leaves to the data, or on a `+` (ruling 147), and
// each path such a match holds, read where the match stands, is held to what the place supplies (ruling 124). A match
// whose scrutinee or a pattern reads the match's own place is the data's to settle, its results with it.
func heldToMatch(ctx *Ctx, res Val) {
	strictRefs(res, func(r *RefVal) {
		if to := r.plainRefPath(); nil != to && awaitedAt(res, to, nil) {
			noteUntaken(ctx, r)
		}
	}, false, false, func(match *FuncVal, tmpl bool) {
		if !matchReadsOwn(match) {
			strictRefs(instanceClone(match, match.path), func(r *RefVal) { noteUntaken(ctx, r) }, false, tmpl, nil)
		}
	})
}

func matchFunc(ctx *Ctx, f *FuncVal, base []string, args []Val) Val {
	scrutinee := effectiveScrutinee(args[0])
	// A pattern asks for the scrutinee whole, so a mark on it hides none of it.
	if scrutinee.markedType() || scrutinee.markedHide() {
		scrutinee = unmarkedTrial(instanceClone(scrutinee, base), false)
	}
	last := len(args)
	if matchHasDefault(args) {
		last--
	}

	tried := []string{}
	open := !generates(args[0])
	var output Val
	var own any
	if !open {
		if j, ok := ownJSON(scrutinee, ctx, base); ok {
			own, output = j, outputOf(scrutinee, j)
		}
	}
	for i := 1; i < last; i += 2 {
		tried = append(tried, args[i].Canon())
		if nil != output {
			if admits, ok := admitsSettled(ctx, args[i], output, own, base); ok {
				if admits && !sealedMiss(args[i], own) {
					return matchTaking(ctx, args, base, i+1)
				}
				continue
			}
		}
		ctx.slot = base
		met := trialUnify(ctx,
			clonePath(scrutinee, base), clonePath(args[i], base))
		if nil != met && (sameMembers(scrutinee, met, ctx, true) || (open && matchBelow(args[0], args[i]))) {
			// The RESULT is the answer: a match MAPS a value to another
			// value rather than narrowing the scrutinee by the arm (see
			// the TS MatchFuncVal header for why the design's `v & p & r`
			// cannot be what a match is for).
			return matchTaking(ctx, args, base, i+1)
		}
	}

	if matchHasDefault(args) {
		return matchTaking(ctx, args, base, len(args)-1)
	}

	return makeNilErrFull(ctx, "match_none", f, nil, "resolve",
		map[string]string{
			"value": scrutinee.Canon(),
			"tried": strings.Join(tried, " "),
		})
}

// stagedArgIdx is the arguments a staged func must have DRIVEN before
// it can fire: the ones whose value the decision reads. Everything
// else -- a generator's template, a match arm's result -- is left
// standing until it is chosen.
func stagedArgIdx(f *FuncVal) []int {
	switch f.name {
	case "pack", "each", "apply":
		return []int{0}
	case "emit":
		// The SELECTION only. The table is templates, instantiated at
		// each matched node, so its bodies may hold a `_` or a relative
		// reference -- neither of which has an answer at the call site.
		return []int{0}
	case "filter":
		// The DATA only. The condition is a template, tested against
		// each child at that child's position, so it may hold a `_` or
		// a relative reference — neither of which has an answer at the
		// call site (see the TS FilterFuncVal.prepare comment).
		return []int{0}
	case "match":
		out := []int{0}
		last := len(f.peg)
		if matchHasDefault(f.peg) {
			last--
		}
		for i := 1; i < last; i += 2 {
			out = append(out, i)
		}
		return out
	}
	// key() has nothing to settle but its own position.
	return nil
}

func stagedDrive(ctx *Ctx, f *FuncVal, base []string) bool {
	return stagedDriveAt(ctx, f, base, stagedArgIdx(f), false)
}

// matchDrive: a path to the match's own place reads the peer held there, as
// TypeScript's does; a scrutinee waits, read again, until it generates a value
// or no data could change the arm it takes (ruling 87).
func matchDrive(ctx *Ctx, f *FuncVal, base []string, peer Val) bool {
	idx := stagedArgIdx(f)
	ctx.readsAt("\x01" + strings.Join(f.path, "\x00"))
	beside := ctx.besideAt[strings.Join(f.path, "\x00")]
	if nil == peer || isTop(peer) {
		if peer = beside.data; nil == peer {
			peer = beside.lit
		}
	}
	drive := func(at []int, own bool) (ok bool) {
		if !own || nil == peer || isTop(peer) {
			return stagedDriveAt(ctx, f, base, at, 0 == at[0])
		}
		ctx.holdCall(f.path, peer, beside.lit, func() Val { ok = stagedDriveAt(ctx, f, base, at, 0 == at[0]); return nil })
		return ok
	}
	if nil == f.asks {
		for _, arg := range matchAsked(f) {
			f.asks = append(f.asks, cloneAt(arg, arg.vpath(), true))
		}
	}
	var scrut Val
	if f.peg[0].Dc() != DONE {
		scrut = cloneAt(f.peg[0], f.peg[0].vpath(), true)
	}
	ready := drive(idx[:1], true)
	open := ready && (!generates(f.peg[0]) || (!ctx.settle && defaulted(f.peg[0])))
	for _, i := range idx[1:] {
		// A pattern reads as the scrutinee does, and one that reads the match's own place once that has settled.
		own, asked := readsPlace(f.peg[i], f.path), f.peg[i]
		if DONE != asked.Dc() {
			asked = cloneAt(asked, asked.vpath(), true)
		}
		ready = (!own || ctx.settle) && drive([]int{i}, own) && ready &&
			!awaitsCall(ctx, f.peg[i], f.path, f.path)
		if DONE != asked.Dc() && overOpen(f.peg[i], false) {
			f.peg, ready = slices.Clone(f.peg), false
			f.peg[i] = asked
		}
	}
	if open && !(ready && matchCertain(ctx, f, base)) {
		if nil != scrut {
			peg := append([]Val{}, f.peg...)
			peg[0] = scrut
			f.peg = peg
		}
		ready = false
	}
	return ready
}

// matchSettledOn: the result as written that the schema settles a copy of a match on, a nil where it takes none, and
// false while the data could still choose (ruling 142).
func matchSettledOn(ctx *Ctx, f *FuncVal) (taken Val, settled bool) {
	m := instanceClone(f, f.path).(*FuncVal)
	slot := ctx.slot
	inTrial(ctx, func() {
		if settled = matchDrive(ctx, m, m.path, nil); settled {
			taken = instanceClone(matchFunc(ctx, m, m.path, m.peg), m.path)
		}
	})
	ctx.slot = slot
	return taken, settled
}

// matchCertain: the first arm the scrutinee shares a value with is taken where its pattern subsumes the scrutinee.
func matchCertain(ctx *Ctx, f *FuncVal, base []string) bool {
	last := len(f.peg)
	if matchHasDefault(f.peg) {
		last--
	}
	for i := 1; i < last; i += 2 {
		ctx.slot = base
		if nil != trialUnify(ctx, clonePath(f.peg[0], base), clonePath(f.peg[i], base)) {
			return matchBelow(f.peg[0], f.peg[i])
		}
	}
	return true
}

// matchBelow: whether every value the scrutinee admits satisfies the pattern, as subsume answers it.
func matchBelow(scrutinee, pattern Val) bool {
	st := &subState{profile: "values", pairs: newSubPairs()}
	return subYes == subsumeNode(st, nil, pattern, scrutinee)
}

// generates: a scalar, or a bag whose output members are such; a nil or an absence goes on as before.
func generates(v Val) bool {
	unseen := func(c Val) bool { return c.markedType() || c.markedHide() }
	s := effectiveScrutinee(v)
	switch t := s.(type) {
	case *ScalarVal:
		return true
	case *MapVal:
		for _, k := range t.keys {
			c := t.peg[k]
			if !t.isOptional(k) && !t.isAliasKey(k) && !unseen(c) && !generates(c) {
				return false
			}
		}
		return true
	case *ListVal:
		for _, c := range t.peg {
			if !unseen(c) && !generates(c) {
				return false
			}
		}
		return true
	}
	return s.Nil() || isAbsent(s)
}

// given: what the document gives, rather than a kind or a default the data may replace.
func given(v Val) bool { return generates(v) && !defaulted(v) }

// defaulted: a default the data could still replace, so the scrutinee is read again until the document settles.
func defaulted(v Val) bool {
	s := effectiveScrutinee(v)
	if s != v {
		return true
	}
	switch t := s.(type) {
	case *MapVal:
		for _, k := range t.keys {
			if defaulted(t.peg[k]) {
				return true
			}
		}
	case *ListVal:
		return slices.ContainsFunc(t.peg, defaulted)
	}
	return false
}

// foldTried: a conflict in a fold's data is refused now, not once the call is due. The fold waits as it
// was written, or keeps what was refused, or each pass would raise it again.
func foldTried(ctx *Ctx, f *FuncVal, base []string) {
	tried, raised := *f, len(ctx.err)
	idx := make([]int, len(f.peg))
	tried.peg = make([]Val, len(f.peg))
	for i, a := range f.peg {
		idx[i], tried.peg[i] = i, cloneAt(a, a.vpath(), true)
	}
	stagedDriveAt(ctx, &tried, base, idx, false)
	if !ctx.trial && raised < len(ctx.err) {
		f.peg, f.writtenArgs, f.given = tried.peg, tried.writtenArgs, tried.given
	}
}

// Where `seen`, a path's copy shows its hidden members, as a copy anywhere else does.
func stagedDriveAt(ctx *Ctx, f *FuncVal, base []string, idx []int, seen bool) bool {
	ready := true
	saved, was, fed := ctx.argsnap, ctx.argseen, ctx.feeds
	ctx.argsnap, ctx.argseen = true, seen
	ctx.feeds = append(cp(fed), fmt.Sprintf("%q", base))
	defer func() { ctx.argsnap, ctx.argseen, ctx.feeds = saved, was, fed }()
	// A list in a fold is driven in place.
	if foldFuncs[f.name] {
		f.given = f.peg
		if nil == f.writtenArgs {
			f.writtenArgs = make([]Val, len(f.peg))
			for i, a := range f.peg {
				f.writtenArgs[i] = cloneAt(a, a.vpath(), true)
			}
		}
	}
	// Every index stagedArgIdx answers is derived from len(f.peg), and
	// arity is checked at parse, so there is no bound to test here.
	for _, i := range idx {
		if f.peg[i].Dc() != DONE {
			ctx.slot = base
			f.peg[i].setMet(nil, nil)
			driven := unite(ctx, f.peg[i], top())
			if driven != f.peg[i] {
				if nil == f.writtenArgs {
					f.writtenArgs = f.peg
				}
				peg := append([]Val{}, f.peg...)
				peg[i] = driven
				f.peg = peg
			}
		}
		ready = ready && f.peg[i].Dc() == DONE
	}
	return ready
}

// emitTemplate is one entry of the rule table: the pattern to try, the
// body to instantiate, and -- sketch/TEMPLATE.0.md D3 and D4 --
// the `replace` map and the `esc` convention its values take, with the
// literal spots of the body the replacements are written into.
type emitTemplate struct {
	match   Val
	body    *ListVal
	replace *MapVal
	esc     string
	lits    []emitLit
	// idx is the rule's index in its table, which with the table's own
	// address is the address the trace names it by (RENDER.0.md P7).
	idx int
}

// emitOrigin is THE DISPATCH RECORD (RENDER.0.md D11, P7): the address
// of the node a rule matched, and the address of the rule that matched
// it -- the table's own address and the rule's index in it, joined by
// `#`, which no path holds. Mirrors EmitOrigin in ts/src/val/Val.ts.
type emitOrigin struct {
	node string
	rule string
}

// emitLit is one literal string of a body: element i, and within a map
// element the `n` index (-1 when it is not one) or the `text` key.
type emitLit struct {
	i    int
	n    int
	text bool
	s    string
}

// emitRefusal names what is wrong with a table, with the detail the
// message carries.
type emitRefusal struct {
	code    string
	details map[string]string
}

// emitWaits: a piece or a replacement reads a call still to be made.
var emitWaits = &emitRefusal{}

// emitPair is one replacement: the key, and the text it becomes.
type emitPair struct {
	key   string
	value string
}

// emitTemplates reads the table, or the refusal naming what is wrong
// with it. A map is one template; a list is many; a PLACEHELD emit is a
// named table (see the TS tableTemplates comment) and its own table is
// the table. A reference has been followed by emitFunc before this.
func emitTemplates(table Val) ([]emitTemplate, *emitRefusal) {
	switch t := table.(type) {
	case *FuncVal:
		if "emit" == t.name && 1 < len(t.peg) {
			return emitTemplates(t.peg[1])
		}
	case *MapVal:
		one, bad := oneEmitTemplate(t, 0)
		if nil != bad {
			return nil, bad
		}
		return []emitTemplate{one}, nil
	case *ListVal:
		out := make([]emitTemplate, 0, len(t.peg))
		for _, el := range t.peg {
			m, ok := el.(*MapVal)
			if !ok {
				return nil, &emitRefusal{code: "emit_template"}
			}
			one, bad := oneEmitTemplate(m, len(out))
			if nil != bad {
				return nil, bad
			}
			out = append(out, one)
		}
		return out, nil
	}
	return nil, &emitRefusal{code: "emit_table"}
}

func oneEmitTemplate(m *MapVal, idx int) (emitTemplate, *emitRefusal) {
	match, hasMatch := m.peg["match"]
	body, hasBody := m.peg["body"]
	if !hasMatch || !hasBody || nil == match || nil == body {
		return emitTemplate{}, &emitRefusal{code: "emit_template"}
	}
	list, ok := body.(*ListVal)
	if !ok {
		return emitTemplate{}, &emitRefusal{code: "emit_body"}
	}
	tmpl := emitTemplate{match: match, body: list, lits: emitLiterals(list),
		idx: idx}
	if rv, has := m.peg["replace"]; has && nil != rv {
		rm, ok := rv.(*MapVal)
		if !ok {
			return emitTemplate{}, &emitRefusal{code: "emit_template"}
		}
		tmpl.replace = rm
	}
	if ev, has := m.peg["esc"]; has && nil != ev {
		name, ok := funcText(ev)
		if !ok || ("none" != name && !isEscVariant(name)) {
			if namesKind("esc", 1, ev) {
				return emitTemplate{}, &emitRefusal{code: "name_kind"}
			}
			return emitTemplate{}, &emitRefusal{code: "esc_variant"}
		}
		tmpl.esc = name
	}
	if nil != tmpl.replace {
		if bad := emitCheckReplace(tmpl.replace, tmpl.lits); nil != bad {
			return emitTemplate{}, bad
		}
	}
	return tmpl, nil
}

func emitLiterals(body *ListVal) []emitLit {
	out := []emitLit{}
	for i, el := range body.peg {
		if s, ok := funcText(el); ok {
			out = append(out, emitLit{i: i, n: -1, s: s})
			continue
		}
		m, ok := el.(*MapVal)
		if !ok {
			continue
		}
		if of, ok := m.peg["n"].(*ListVal); ok {
			for j, p := range of.peg {
				if s, ok := funcText(p); ok {
					out = append(out, emitLit{i: i, n: j, s: s})
				}
			}
		}
		if s, ok := funcText(m.peg["text"]); ok {
			out = append(out, emitLit{i: i, n: -1, text: true, s: s})
		}
	}
	return out
}

func emitCheckReplace(replace *MapVal, lits []emitLit) *emitRefusal {
	keys := cp(replace.keys)
	sort.Strings(keys)
	for _, a := range keys {
		for _, b := range keys {
			if a != b && strings.Contains(b, a) {
				return &emitRefusal{"replace_overlap",
					map[string]string{"key": emitQuote(a), "other": emitQuote(b)}}
			}
		}
	}
	for _, k := range keys {
		held := false
		for _, l := range lits {
			if "" != k && strings.Contains(l.s, k) {
				held = true
				break
			}
		}
		if !held {
			return &emitRefusal{"replace_unused", map[string]string{"key": emitQuote(k)}}
		}
	}
	return nil
}

// emitQuote is a key as the message writes it, quoted so an empty key
// is visible.
func emitQuote(s string) string {
	return "\"" + s + "\""
}

// emitRefuse is the located error for a refusal, with the message's
// details when the refusal carries them.
func emitRefuse(ctx *Ctx, f *FuncVal, r *emitRefusal) Val {
	if nil == r.details {
		return makeNilErr(ctx, r.code, f, nil)
	}
	return makeNilErrFull(ctx, r.code, f, nil, "resolve", r.details)
}

func nodeField(rv *RefVal, node Val) Val {
	cur := node
	for _, seg := range rv.peg {
		name, ok := seg.(string)
		if !ok || "." == name {
			return nil
		}
		switch n := cur.(type) {
		case *MapVal:
			child, has := n.peg[name]
			if !has || nil == child {
				return nil
			}
			cur = child
		case *ListVal:
			i, err := strconv.Atoi(name)
			if nil != err || i < 0 || len(n.peg) <= i {
				return nil
			}
			cur = n.peg[i]
		default:
			return nil
		}
	}
	return cur
}

func hasNodeRef(v Val) bool {
	switch n := v.(type) {
	case *RefVal:
		return !n.absolute && !n.filed
	case *FuncVal:
		bound := boundArgStart(n)
		for i, a := range n.peg {
			if bound <= i {
				break
			}
			if hasNodeRef(a) {
				return true
			}
		}
	case *PlusOpVal:
		for _, a := range n.peg {
			if hasNodeRef(a) {
				return true
			}
		}
	case *ConjunctVal:
		for _, a := range n.peg {
			if hasNodeRef(a) {
				return true
			}
		}
	case *DisjunctVal:
		for _, a := range n.peg {
			if hasNodeRef(a) {
				return true
			}
		}
	case *PrefVal:
		return hasNodeRef(n.peg)
	case *ConstraintVal:
		return nil != n.pending && slices.ContainsFunc(n.pending.args, hasNodeRef)
	case *MapVal:
		for _, k := range n.keys {
			if hasNodeRef(n.peg[k]) {
				return true
			}
		}
	case *ListVal:
		for _, e := range n.peg {
			if hasNodeRef(e) {
				return true
			}
		}
	}
	return false
}

func bindNode(v Val, node Val, fail *string) Val {
	if rv, ok := v.(*RefVal); ok && !rv.absolute && !rv.filed {
		found := nodeField(rv, node)
		if nil == found {
			if "" == *fail {
				*fail = rv.Canon()
			}
			return v
		}
		out := clonePath(found, cp(rv.path))
		if "" == out.readAddr() && "" != node.readAddr() {
			addr := node.readAddr()
			for _, seg := range rv.peg {
				addr += "." + seg.(string)
			}
			out.setReadAddr(addr)
		}
		return out
	}
	if !hasNodeRef(v) {
		return v
	}

	switch n := v.(type) {
	case *FuncVal:
		out := *n
		out.peg = bindNodeArgs(n.peg, node, fail, boundArgStart(n))
		out.dc = 0
		return &out
	case *PlusOpVal:
		out := *n
		out.peg = bindNodeEach(n.peg, node, fail)
		out.dc = 0
		return &out
	case *ConjunctVal:
		out := *n
		out.peg = bindNodeEach(n.peg, node, fail)
		out.dc = 0
		return &out
	case *DisjunctVal:
		out := *n
		out.peg = bindNodeEach(n.peg, node, fail)
		out.dc = 0
		return &out
	case *PrefVal:
		out := *n
		out.peg = bindNode(n.peg, node, fail)
		out.dc = 0
		return &out
	case *ConstraintVal:
		out := *n
		out.pending = &constraintPending{atom: n.pending.atom, args: bindNodeEach(n.pending.args, node, fail)}
		return &out
	case *MapVal:
		out := *n
		out.keys = cp(n.keys)
		out.peg = map[string]Val{}
		for _, k := range n.keys {
			out.peg[k] = bindNode(n.peg[k], node, fail)
		}
		out.dc = 0
		return &out
	case *ListVal:
		out := *n
		out.peg = bindNodeEach(n.peg, node, fail)
		out.dc = 0
		return &out
	}

	// UNREACHABLE: hasNodeRef above answered true, and it answers true
	// only for the kinds this switch covers. The return is here because
	// Go needs one.
	return v //coverage:ignore hasNodeRef true implies a case above
}

// A relative path a body writes as a spread, which the binding leaves to the node, names no place (ruling 146).
func markUnbound(piece Val) {
	walkVals(piece, func(v Val) bool {
		switch n := v.(type) {
		case *MapVal:
			unboundSpread(n.spread)
		case *ListVal:
			unboundSpread(n.spread)
		case *FuncVal:
			if boundArgStart(n) < len(n.peg) {
				markUnbound(n.peg[0])
				return false
			}
		}
		return true
	}, map[Val]bool{})
}

func unboundSpread(spread Val) {
	if r, ok := spread.(*RefVal); ok && !r.absolute && !r.filed {
		r.unbound = true
	}
}

func bindNodeEach(vals []Val, node Val, fail *string) []Val {
	return bindNodeArgs(vals, node, fail, len(vals))
}

// bindNodeArgs binds the first `bound` values and carries the rest
// through unchanged -- the generator-template boundary of the FuncVal
// arm above.
func bindNodeArgs(vals []Val, node Val, fail *string, bound int) []Val {
	out := make([]Val, 0, len(vals))
	for i, v := range vals {
		if bound <= i {
			out = append(out, v)
			continue
		}
		out = append(out, bindNode(v, node, fail))
	}
	return out
}

// emitSplice appends v to out, flattening a list into its elements:
// the fragment algebra is FLAT, so a body element that is itself a list
// splices rather than nesting.
func emitSplice(v Val, out []Val) []Val {
	if l, ok := v.(*ListVal); ok {
		for _, el := range l.peg {
			out = emitSplice(el, out)
		}
		return out
	}
	return append(out, v)
}

func emitTable(ctx *Ctx, args []Val, base []string) Val {
	var table Val
	if 1 < len(args) {
		table = args[1]
	}
	// A table a name holds is read as it is written, as one written in place is, whoever reads what the emit makes.
	if rv, ok := table.(*RefVal); ok {
		snap := ctx.argsnap
		ctx.slot, ctx.argsnap = base, false
		if found := rv.find(ctx, false); nil != found {
			table = found
		}
		ctx.argsnap = snap
	}
	// One that a rule of its own names is read again for the rule's node.
	if rec, ok := table.(*RecurseVal); ok {
		if level := rec.level(ctx); nil != level {
			table = level
		}
	}
	return table
}

func emitFunc(ctx *Ctx, f *FuncVal, base []string, args []Val) Val {
	var sel Val = top()
	if 0 < len(args) {
		sel = args[0]
	}
	if !isBag(sel) {
		return makeNilErr(ctx, "emit_data", f, nil)
	}
	nodes := bagMembers(sel, ctx)
	ctx.holds(base, false)

	table := emitTable(ctx, args, base)
	templates, refused := emitTemplates(table)
	if nil != refused {
		return emitRefuse(ctx, f, refused)
	}

	rec := nil != ctx.reads
	tableAddr := ""
	selAddr := ""
	if rec {
		tableAddr = table.readAddr()
		selAddr = sel.readAddr()
	}

	pieces := []Val{}
	for _, member := range nodes {
		node := member.val
		tmpl, tried := emitDispatch(ctx, base, node, templates)
		if nil == tmpl {
			return makeNilErrFull(ctx, "emit_none", f, nil, "resolve",
				map[string]string{
					"value": node.Canon(),
					"tried": strings.Join(tried, " "),
				})
		}

		var mark *emitOrigin
		if rec {
			naddr := emitNodeAddr(selAddr, member.key, node)
			if "" != naddr && "" == node.readAddr() {
				node.setReadAddr(naddr)
			}
			mark = &emitOrigin{node: naddr, rule: tableAddr + "#" +
				itoa(tmpl.idx)}
		}

		fail := ""
		var refused *emitRefusal
		pieces, refused = emitInstantiate(ctx, base, node, *tmpl, pieces, &fail,
			mark)
		if "" != fail {
			return makeNilErrFull(ctx, "emit_ref", f, nil, "resolve",
				map[string]string{
					"ref":   fail,
					"value": node.Canon(),
				})
		}
		if emitWaits == refused {
			return f
		}
		if nil != refused {
			return emitRefuse(ctx, f, refused)
		}
	}

	// THE PIECES ARE PATHED WHERE THEY LAND, once the splicing has
	// settled how many there are. A piece keeps no trace of the body it
	// was written in: the body is a template, and a template's parse
	// position is the one place it is never used.
	at := 0
	for _, p := range pieces {
		setPaths(p, append(cp(base), itoa(at)))
		if emitStands(p) {
			at++
		}
	}

	out := newList(pieces)
	out.setvpath(cp(base))
	return out
}

// emitDispatch answers the first template the node unifies with, in
// table order -- the same question match and filter ask, answered the
// same way. Answers the patterns tried when nothing matched, for the
// located error.
func emitDispatch(ctx *Ctx, base []string, node Val,
	templates []emitTemplate) (*emitTemplate, []string) {
	tried := []string{}
	for i := range templates {
		tried = append(tried, templates[i].match.Canon())
		ctx.slot = base
		// The trial is against CLONES: unite refines a bag in place
		// against a TOP peer, and a pattern that failed must be
		// untouched for the next node.
		// A hole standing in a pattern matches nothing, so a bare-hole
		// spread template here doesn't take the member as a template's meet does.
		savedRead := ctx.matchRead
		ctx.matchRead = true
		met := trialUnify(ctx, clonePath(node, base),
			clonePath(templates[i].match, base))
		ctx.matchRead = savedRead
		if nil != met && sameMembers(node, met, ctx, false) {
			return &templates[i], nil
		}
	}
	return nil, tried
}

func emitInstantiate(ctx *Ctx, base []string, node Val, tmpl emitTemplate,
	out []Val, fail *string, mark *emitOrigin) ([]Val, *emitRefusal) {
	pairs, refused := emitReplacements(ctx, base, node, tmpl, fail)
	if nil != refused {
		return out, refused
	}
	for i, el := range tmpl.body.peg {
		standing := 0
		for _, p := range out {
			if emitStands(p) {
				standing++
			}
		}
		islot := append(cp(base), itoa(standing))
		inst := instanceClone(el, islot)
		setPaths(inst, islot)
		if nil != pairs {
			inst = emitSubstituted(inst, i, tmpl.lits, pairs, islot)
		}
		piece := fillPlace(bindNode(inst, node, fail), node)
		// A refused emit reads no piece, which would report its own miss first.
		if "" != *fail {
			return out, nil
		}
		markUnbound(piece)

		piece = settleSpliced(ctx, piece, base, islot)
		if piece.Dc() != DONE {
			ctx.slot = islot
			piece = unite(ctx, piece, top())
		}
		if unsplit(ctx, piece, base) {
			return out, emitWaits
		}

		at := len(out)
		out = emitSplice(piece, out)
		if nil != mark {
			for k := at; k < len(out); k++ {
				if nil == out[k].emitOrig() {
					out[k].setEmitOrig(mark)
				}
			}
		}
	}
	return out, nil
}

// A spliced piece waits for no member, however wrapped; only a map's members do.
func settleSpliced(ctx *Ctx, v Val, base, slot []string) Val {
	if l, ok := v.(*ListVal); ok {
		for i, el := range l.peg {
			l.peg[i] = settleSpliced(ctx, el, base, append(cp(slot), itoa(i)))
		}
		return l
	}
	if _, isMap := v.(*MapVal); !isMap && DONE != v.Dc() {
		fed := ctx.feeds
		ctx.feeds = append(cp(fed), fmt.Sprintf("%q", base))
		defer func() { ctx.feeds = fed }()
		ctx.slot = slot
		return unite(ctx, v, top())
	}
	return v
}

// A piece that waits for a call it reads may still be a list, which splices.
func unsplit(ctx *Ctx, v Val, base []string) bool {
	if l, ok := v.(*ListVal); ok {
		return slices.ContainsFunc(l.peg, func(el Val) bool { return unsplit(ctx, el, base) })
	}
	if _, isMap := v.(*MapVal); isMap || DONE == v.Dc() {
		return false
	}
	fed := ctx.feeds
	defer func() { ctx.feeds = fed }()
	ctx.feeds = append(cp(fed), fmt.Sprintf("%q", base))
	return awaitsCall(ctx, v, v.vpath(), v.vpath())
}

// A piece that carries a mark or reads as absence takes no position (rulings 18 and 24).
func emitStands(p Val) bool {
	return !p.markedType() && !p.markedHide() && !isAbsent(p)
}

func emitNodeAddr(sel string, key string, node Val) string {
	if addr := node.readAddr(); "" != addr {
		return addr
	}
	if "" == sel {
		return ""
	}
	return sel + "." + key
}

func emitReplacements(ctx *Ctx, base []string, node Val, tmpl emitTemplate,
	fail *string) ([]emitPair, *emitRefusal) {
	if nil == tmpl.replace {
		return nil, nil
	}
	inst := instanceClone(tmpl.replace, base)
	setPaths(inst, base)
	inst = fillPlace(bindNode(inst, node, fail), node)
	if inst.Dc() != DONE {
		ctx.slot = base
		inst = unite(ctx, inst, top())
	}
	m, _ := inst.(*MapVal)
	pairs := []emitPair{}
	for _, k := range m.keys {
		v := unpref(m.peg[k])
		text, ok := joinTextOf(v)
		if !ok && awaitsCall(ctx, v, base, base) {
			return nil, emitWaits
		}
		if !ok {
			return nil, &emitRefusal{"replace_value",
				map[string]string{"key": emitQuote(k), "value": v.Canon()}}
		}
		if "none" != tmpl.esc {
			text = escapeText(text, tmpl.esc)
		}
		pairs = append(pairs, emitPair{k, text})
	}
	sort.SliceStable(pairs, func(a, b int) bool {
		if len(pairs[a].key) != len(pairs[b].key) {
			return len(pairs[a].key) > len(pairs[b].key)
		}
		return pairs[a].key < pairs[b].key
	})
	return pairs, nil
}

func emitSubstituted(inst Val, i int, lits []emitLit, pairs []emitPair,
	slot []string) Val {
	for _, l := range lits {
		if l.i != i {
			continue
		}
		s := newString(emitSubstitute(l.s, pairs))
		s.path = cp(slot)
		if 0 <= l.n {
			m, _ := inst.(*MapVal)
			chunks, _ := m.peg["n"].(*ListVal)
			chunks.peg[l.n] = s
		} else if l.text {
			m, _ := inst.(*MapVal)
			m.peg["text"] = s
		} else {
			inst = s
		}
	}
	return inst
}

func emitSubstitute(text string, pairs []emitPair) string {
	var b strings.Builder
	i := 0
	for i < len(text) {
		hit := -1
		for pi := range pairs {
			if strings.HasPrefix(text[i:], pairs[pi].key) {
				hit = pi
				break
			}
		}
		if hit < 0 {
			b.WriteByte(text[i])
			i++
			continue
		}
		b.WriteString(pairs[hit].value)
		i += len(pairs[hit].key)
	}
	return b.String()
}

// applyFunc makes the one instance each([v], f) would, standing where
// the call stands rather than at an index.
func applyFunc(base []string, args []Val) Val {
	inst := instanceClone(args[1], base)
	setPaths(inst, base)
	return fillPlace(inst, args[0])
}

func eachFunc(ctx *Ctx, f *FuncVal, base []string, args []Val) Val {
	var data Val = top()
	if 0 < len(args) {
		data = args[0]
	}
	vals, ok := bagValues(data, ctx)
	if !ok {
		return makeNilErr(ctx, "each_data", f, nil)
	}
	ctx.holds(base, false)

	var tmpl Val = top()
	if 1 < len(args) {
		tmpl = args[1]
	}

	elems := make([]Val, 0, len(vals))
	for i, v := range vals {
		islot := append(cp(base), itoa(i))
		// A full instance per element, to the leaves (instanceClone),
		// at the element's own position, with `_` bound to
		// the source child and NOTHING met into it.
		inst := instanceClone(tmpl, islot)
		setPaths(inst, islot)
		elems = append(elems, fillPlace(inst, v))
	}
	out := newList(elems)
	out.setvpath(cp(base))
	return out
}
