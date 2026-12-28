/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"slices"
	"strings"
)

// A step into one of these reads through to what its first argument holds. The true ones are riders.
var cycleHolders = map[string]bool{
	"hide": true, "type": true, "meta": true, "deprecate": true, "ident": true, "close": true, "open": true,
	"copy": false, "move": false, "pref": false, "super": false,
}

// The members of a place wait for nothing these read: a check, an annotation, an address, a position, and a `maybe()`.
var cycleAsks = map[string]bool{
	"acyclic": true, "inverse": true, "relate": true, "path": true, "gen": true, "key": true, "index": true,
	"outer": true, "maybe": true,
}

// A generator merges what it makes into its own place, so its source is read before any member there (ruling 134).
var cycleMakers = map[string]bool{"pack": true, "each": true, "apply": true, "emit": true}

// Before the index of an element that leaves its list, where no path leads.
const cycleLeft = "\x01"

// What a value holds: a reference, a path among them, a template with a path in it, and of a name, a choice.
const (
	cycleRef = 1 << iota
	cyclePath
	cycleLands
	cyclePicks
)

// The searches one knot of places takes, and the places one waits for: past either, the first cycle found stands.
const cycleLimit = 1000

// The ways to a place or to what stands there that are told apart, and how much further down than it one may lead.
const (
	cycleWays   = 100
	cycleDeeper = 32
)

// An arm of a choice or a result of a `match` on the way to a term or a read: the choice it is of, and which one it is.
type cycleTook struct{ by, at int }

// Which result a `match` takes is evaluation's to say, so before it a cycle that takes one is refused only where the
// document writes all it passes. What anything else gives counts as the other side of one more choice.
var cycleResult, cycleGiven = cycleTook{-1, 0}, cycleTook{-1, 1}

// The names a term is read through, the last one first. One without a key parts those at a place from those above it.
type cycleVia struct {
	key string
	up  *cycleVia
	n   int
}

// A term at a place: `again` below a name it's read through once more, `inner` in an arm, a default, a call or a name,
// `called` in a call that isn't a generator's source, `more` by a further way to what stands there already, `raw` in a
// result still to be taken or in a template, where no spread has met a member yet, `laid` in a template, `use` its uses
// of names, and the arguments it `asks` for, where the others stand as terms of their own.
type cycleTerm struct {
	v                                           Val
	took                                        []cycleTook
	via                                         *cycleVia
	again, made, inner, called, more, raw, laid bool
	use                                         string
	asks                                        []int
	steps                                       *cycleSteps
}

// The members a place has for sure for what reads it so, in order, each with the arms that lead to it. A term leaves
// one out in the arms of `hid`, or, where it `moves` them, any. `unsure`: there could be more.
type cycleSteps struct {
	keys          []string
	ways          map[string][][]cycleTook
	hid           *cycleSteps
	moves, unsure bool
	on            int
}

// What reads a place's members: a spread, or one that has some still to meet, or a source's `pack`, which takes a
// list's strings, or its `each`.
const (
	cycleLanding = iota
	cycleUnmet
	cycleTexts
	cycleItems
)

// The values a map or a list holds, by the step each stands at, in order.
type cycleKids struct {
	steps []string
	at    map[string]Val
}

// What stands at a place: the terms that read something or have members, and the arms the others stand in. `above`
// holds the places above it whose terms give members of their own.
type cyclePlace struct {
	path  []string
	terms []*cycleTerm
	bare  [][]cycleTook
	above []*cyclePlace
	steps [4]*cycleSteps
	hands []cycleRead
	leads *cycleLeads
	on    int
}

// The terms that paths lead to, each with the arms that do, in order.
type cycleLeads struct {
	terms []*cycleLead
	at    map[Val]*cycleLead
	on    int
}

type cycleLead struct {
	t    cycleTerm
	ways [][]cycleTook
}

// A place read: by which reference, in a term at which place, whether a generator there hands it to its members, and
// whether the places beneath that one read what stands beneath it (`on`).
type cycleRead struct {
	ref      *RefVal
	to       []string
	took     []cycleTook
	at       []string
	made, on bool
}

type cycleFollow func(path []string) []cycleRead

type cycleFrame struct {
	id    string
	path  []string
	reads []cycleRead
	at    int
}

func (f *cycleFrame) followed() cycleRead { return f.reads[f.at-1] }

// A search from each place of `from` in turn, now at the place `at`: `state` holds the places read to the end.
type cycleSearch struct {
	from  [][]string
	at    int
	state map[string]int
}

// What a `match` still to be made at a place stands for: the results it could take, what it chooses by, the arguments
// that `asks` for, and whether the tree has `said` what that reads.
type cycleOpened struct {
	results, choice []Val
	asks            []int
	said            bool
}

// How a search reads a settled tree: what a `match` opens to at a place, a generator's members, its template with the
// one it's handed, and whether a waiting spread `lands`: not beside data, whose members close no cycle of the schema's.
type cycleOpen struct {
	match   func(f *FuncVal, at []string) *cycleOpened
	members func(f *FuncVal, at []string) *cycleKids
	hand    func(f *FuncVal, at []string, step string) Val
	lands   bool
}

type cycleBy func(v Val, at []string, use string) int

// `kept` for a table an `emit` takes by name: evaluation leaves its body as written, to be read where it's used.
type cycleName struct {
	bodies []Val
	holds  int
	climbs bool
	kept   bool
}

// `plain` is the graph with the choices not told apart, `arms` those in which something stands at a place, `stood`
// whether anything does, `gone` whether it could be absent, `maybe` whether anything could, `deep` how far down a path
// may lead, `far` the steps left for that, and `kept` what lists hold.
type cycleGraph struct {
	root   Val
	open   *cycleOpen
	by     cycleBy
	plain  *cycleGraph
	names  map[string]*cycleName
	held   map[Val]int
	places map[string]*cyclePlace
	read   map[string][]cycleRead
	arms   map[string][][]cycleTook
	stood  map[string]bool
	gone   map[string]bool
	maybe  *bool
	deep   int
	far    int
	kept   map[*ListVal]*cycleKids
	left   int
	on     int
	low    int
	loose  []func()
}

// THE ALIAS-CYCLE RULE (decisions 1, 2 and 7 of sketch/DEFINITION.0.md section 7): a name or a path that reaches
// itself with no key and no element between has no finite derivation, so it is refused before evaluation instead of by
// a budget. A name is a path from the root, so one graph holds both, and a step into a member is the guard. An arm of a
// choice that closes a cycle refuses the document (ruling 139).
func aliasCycle(ctx *Ctx, root Val) *NilVal {
	found := cycleClosed(root, nil, ctx.tableNames)
	if nil == found {
		return nil
	}
	n := makeNilErr(ctx, "path_cycle", found.ref, nil)
	n.path = cycleAsWritten(found.at)
	return n
}

// Once the tree settles, the paths still in it are searched again, with what evaluation has made. A `match` the schema
// leaves to the data stands for every result the data could take, so a cycle one of them closes, or what it chooses by,
// is the schema's error, whatever the data (ruling 142). One the schema settles, wherever another's result holds it,
// stands for the result it takes.
func resultCycle(ctx *Ctx, res Val) {
	type key struct {
		v        Val
		at, what string
	}
	// What reads alike at a place is one value there, so that a choice in it is one choice.
	opened, known, filled := map[key]*cycleOpened{}, map[key]*cycleKids{}, map[key]Val{}
	match := func(f *FuncVal, at []string) *cycleOpened {
		at = cycleAsWritten(at)
		id := key{f, cycleID(at), ""}
		if out := opened[id]; nil != out {
			return out
		}
		m, out, settled := f, &cycleOpened{said: true}, false
		opened[id] = out
		if !slices.Equal(at, f.path) {
			m = instanceClone(f, at).(*FuncVal)
		}
		// The data supplies what one reads at its own place.
		if !matchReadsOwn(m) {
			var taken Val
			if taken, settled = matchSettledOn(ctx, m); settled && !taken.Nil() {
				out.results = []Val{taken}
			}
		}
		if !settled {
			choice, results := matchParts(m.peg)
			for _, r := range results {
				out.results = append(out.results, instanceClone(r, m.path))
			}
			for _, k := range choice {
				out.asks, out.said = append(out.asks, slices.Index(m.peg, k)), out.said && cycleSays(res, k)
			}
			out.choice = choice
		}
		return out
	}
	members := func(f *FuncVal, at []string) *cycleKids {
		at = cycleAsWritten(at)
		id := key{f, cycleID(at), ""}
		if nil == known[id] {
			known[id] = cycleMembers(ctx, f, at)
		}
		return known[id]
	}
	hand := func(f *FuncVal, at []string, step string) Val {
		member := members(f, at).at[strings.TrimPrefix(step, cycleLeft)]
		if nil == member {
			return f.peg[1]
		}
		id := key{f, cycleID(cycleAsWritten(at)), member.Canon()}
		if nil == filled[id] {
			filled[id] = fillPlace(f.peg[1], member)
		}
		return filled[id]
	}
	if found := cycleClosed(res, &cycleOpen{match, members, hand, nil == ctx.ownroot}, ctx.tableNames); nil != found {
		makeNilErr(ctx, "path_cycle", found.ref, nil).path = cycleAsWritten(found.at)
	}
}

// The members a generator hands its template, by the step each lands at: those the schema settles.
func cycleMembers(ctx *Ctx, f *FuncVal, at []string) *cycleKids {
	from, out := trialCtx(ctx), &cycleKids{at: map[string]Val{}}
	from.slot, from.argsnap = at, true
	put := func(step string, v Val) {
		if DONE == v.Dc() && !v.Nil() && !isAbsent(v) {
			out.steps, out.at[step] = append(out.steps, step), v
		}
	}
	source := trialMeet(from, instanceClone(f.peg[0], at), top())
	if "apply" == f.name {
		put("", source)
	} else if "pack" == f.name {
		for _, m := range packMembers(from, []Val{source}, at).members {
			put(m.key, m.val)
		}
	} else if isBag(source) {
		for i, m := range bagMembers(source, from) {
			put(itoa(i), m.val)
		}
	}
	return out
}

// Whether a tree holds what a value reads, a kind the data fills too.
func cycleSays(root, v Val) bool {
	return !cycleHas(v, func(k Val) bool {
		ref, isRef := k.(*RefVal)
		if !isRef {
			return cycleReadsMember(k)
		}
		to := ref.plainRefPath()
		at, rest, _ := walked(root, to)
		return nil == to || nil == at || 0 < len(rest) || DONE != at.Dc()
	})
}

func cycleHas(v Val, is func(Val) bool) bool {
	out := false
	walkVals(v, func(k Val) bool {
		out = out || is(k)
		return !out
	}, map[Val]bool{})
	return out
}

func cycleReadsMember(v Val) bool {
	if f, ok := v.(*FuncVal); ok {
		return "outer" == f.name
	}
	_, ok := v.(*PlaceVal)
	return ok
}

// The read a cycle is refused at, if any. No data takes more than one arm of a choice, or more than one result of a
// `match`, so a cycle that has to is none (decision 158): where there is one, it's looked for again with the choices
// told apart.
func cycleClosed(root Val, open *cycleOpen, tables map[string]bool) *cycleRead {
	g := cycleGraphOf(root, open, nil, tables)
	if 0 == g.holds(root)&cycleRef {
		return nil
	}
	cycle := (&cycleSearch{from: g.starts(), state: map[string]int{}}).next(g.reads)
	if nil == cycle {
		return nil
	}
	told := cycleGraphOf(root, open, cycleTeller(), tables)
	told.plain = g
	if agreed := cycleAgreeing(told.starts(), told.reads); nil != agreed || 0 <= told.left {
		cycle = agreed
	}
	if nil == cycle {
		return nil
	}
	at := cycle[max(0, slices.IndexFunc(cycle, func(f *cycleFrame) bool { return f.followed().made }))].followed()
	return &at
}

// The first cycle that takes one result of each choice. Where one takes two, the places it could pass are searched
// again under each result of that choice alone.
func cycleAgreeing(starts [][]string, all cycleFollow) []*cycleFrame {
	order := map[string]int{}
	for i, path := range starts {
		order[strings.Join(path, "\x00")] = i
	}
	placeOf := func(path []string) int {
		if i, ok := order[strings.Join(path, "\x00")]; ok {
			return i
		}
		return len(order)
	}
	left := cycleLimit
	var search func(from [][]string, by map[int]int, knot map[string]bool) []*cycleFrame
	search = func(from [][]string, by map[int]int, knot map[string]bool) []*cycleFrame {
		s := &cycleSearch{from: from, state: map[string]int{}}
		follow := func(path []string) []cycleRead {
			return slices.DeleteFunc(all(path), func(e cycleRead) bool {
				return (nil != knot && !knot[strings.Join(e.to, "\x00")]) || slices.ContainsFunc(e.took, func(t cycleTook) bool {
					at, told := by[t.by]
					return told && at != t.at
				})
			})
		}
		for {
			left--
			if nil == knot {
				left = cycleLimit
			}
			cycle, took := s.next(follow), []cycleTook{}
			for _, frame := range cycle {
				took = append(took, frame.followed().took...)
			}
			twice, clashes := cycleClash(took)
			if !clashes || left < 0 {
				return cycle
			}
			places, within := cycleKnot(cycle[0].path, follow)
			slices.SortStableFunc(places, func(a, b []string) int { return placeOf(a) - placeOf(b) })
			results := []int{}
			for _, path := range places {
				for _, e := range follow(path) {
					for _, t := range e.took {
						if twice == t.by && !slices.Contains(results, t.at) {
							results = append(results, t.at)
						}
					}
				}
			}
			slices.Sort(results)
			for _, at := range results {
				under := map[int]int{twice: at}
				for k, v := range by {
					under[k] = v
				}
				if found := search(places, under, within); nil != found {
					return found
				}
			}
			for id := range within {
				s.state[id] = 2
			}
		}
	}
	return search(starts, nil, nil)
}

// The places a cycle through `at` could pass: those it leads to that lead back to it.
func cycleKnot(at []string, follow cycleFollow) ([][]string, map[string]bool) {
	reach := func(next func(path []string, id string) [][]string) ([][]string, map[string]bool) {
		out, has, todo := [][]string{}, map[string]bool{}, [][]string{at}
		for 0 < len(todo) {
			path := todo[len(todo)-1]
			todo = todo[:len(todo)-1]
			if id := strings.Join(path, "\x00"); !has[id] {
				has[id] = true
				out = append(out, path)
				todo = append(todo, next(path, id)...)
			}
		}
		return out, has
	}
	readers := map[string][][]string{}
	reach(func(path []string, _ string) [][]string {
		out := [][]string{}
		for _, e := range follow(path) {
			id := strings.Join(e.to, "\x00")
			readers[id] = append(readers[id], path)
			out = append(out, e.to)
		}
		return out
	})
	return reach(func(_ []string, id string) [][]string { return readers[id] })
}

// A choice these take both ways, if any.
func cycleClash(took []cycleTook) (int, bool) {
	at := map[int]int{}
	for _, t := range took {
		if first, ok := at[t.by]; ok && first != t.at {
			return t.by, true
		}
		at[t.by] = t.at
	}
	return 0, false
}

// Numbers the choice a value makes at a place: a disjunction's by the value and the place, a `match`'s by what it
// chooses by as written, each path spelled from the root, so that those spelled alike take the same result. What reads
// otherwise elsewhere, a template's path too, ties it to its own place.
func cycleTeller() cycleBy {
	known, keys, next := map[Val]map[string]int{}, map[string]int{}, 0
	return func(v Val, at []string, use string) int {
		seen := known[v]
		if nil == seen {
			seen = map[string]int{}
			known[v] = seen
		}
		id := cycleID(at) + use
		by, ok := seen[id]
		if ok {
			return by
		}
		key := ""
		if f, isMatch := v.(*FuncVal); isMatch {
			key = cycleChoiceOf(f, at)
			by, ok = keys[key]
		}
		if !ok {
			by = next
			next++
		}
		if "" != key {
			keys[key] = by
		}
		seen[id] = by
		return by
	}
}

func cycleChoiceOf(f *FuncVal, at []string) string {
	own, spelt := false, []string{}
	for _, arg := range matchAsked(f) {
		arg = instanceClone(arg, at)
		lands := map[Val]bool{}
		walkVals(arg, func(v Val) bool {
			switch n := v.(type) {
			case *PlaceVal:
				own = true
			case *FuncVal:
				if "path" == n.name {
					// An address is the text its path spells.
					n.capture(nil)
				}
				for i, t := range n.peg {
					if landsElsewhere(n, i) {
						walkVals(t, func(Val) bool { return true }, lands)
					}
				}
				own = own || "key" == n.name || "index" == n.name || isOuterCall(n)
			case *RefVal:
				_, named := n.aliasKey()
				if to := n.plainRefPath(); !named && nil != to && (n.absolute || !lands[n]) {
					n.peg, n.absolute, n.filed, n.global = cyclePegged(to), true, false, false
				} else {
					own = own || named || !n.absolute
				}
			}
			return true
		}, map[Val]bool{})
		spelt = append(spelt, arg.Canon())
	}
	if own {
		spelt = append(spelt, cycleID(at))
	}
	return fmt.Sprintf("%v %q", own, spelt)
}

func cyclePegged(path []string) []any {
	out := make([]any, 0, len(path))
	for _, step := range path {
		out = append(out, step)
	}
	return out
}

// The frames of the next cycle a search finds, the place it comes back to first.
func (s *cycleSearch) next(follow cycleFollow) []*cycleFrame {
	// The search keeps its own stack, as the TypeScript port must: a
	// chain of names can run deeper than the host's.
	stack := []*cycleFrame{}
	enter := func(path []string) []*cycleFrame {
		id := strings.Join(path, "\x00")
		switch s.state[id] {
		case 1:
			for _, frame := range stack {
				delete(s.state, frame.id)
			}
			return stack[slices.IndexFunc(stack, func(frame *cycleFrame) bool { return frame.id == id }):]
		case 0:
			s.state[id] = 1
			stack = append(stack, &cycleFrame{id: id, path: path, reads: follow(path)})
		}
		return nil
	}

	// A cycle is reported where the document first reaches it, as the
	// engines report one they meet while evaluating.
	for ; s.at < len(s.from); s.at++ {
		found := enter(s.from[s.at])
		for nil == found && 0 < len(stack) {
			top := stack[len(stack)-1]
			if top.at < len(top.reads) {
				top.at++
				found = enter(top.followed().to)
			} else {
				s.state[top.id] = 2
				stack = stack[:len(stack)-1]
			}
		}
		if nil != found {
			return found
		}
	}
	return nil
}

func cycleGraphOf(root Val, open *cycleOpen, by cycleBy, tables map[string]bool) *cycleGraph {
	return &cycleGraph{root: root, open: open, by: by, names: cycleNames(root, tables), held: map[Val]int{},
		places: map[string]*cyclePlace{}, read: map[string][]cycleRead{}, arms: map[string][][]cycleTook{},
		stood: map[string]bool{}, gone: map[string]bool{}, kept: map[*ListVal]*cycleKids{}, left: 100 * cycleLimit,
		far: 100 * cycleLimit}
}

// Whether a place no walk down the document reaches, or a name's use, is still to be paid for: a chain of names or of
// paths can lead to ever more of them.
func (g *cycleGraph) pays(cost int) bool {
	g.left -= cost
	return 0 <= g.left
}

// Whether a search that tells the choices apart has taken all its steps: the first cycle found stands then.
func (g *cycleGraph) spent() bool { return nil != g.by && g.left < 0 }

// What is asked for on the way to itself isn't whole yet: `low` is the outermost such one, by how deep it's built.
func (g *cycleGraph) asked(on int) {
	if 0 < on && (0 == g.low || on < g.low) {
		g.low = on
	}
}

// Ends the building of something. What was built from one that wasn't whole yet is forgotten once that one is.
func (g *cycleGraph) whole(on *int, forget func()) {
	if 0 < g.low && g.low < *on {
		g.loose = append(g.loose, forget)
	} else {
		for _, forget := range g.loose {
			forget()
		}
		g.loose, g.low = nil, 0
	}
	g.on--
	*on = 0
}

// A template's `match` is left to evaluation where it chooses by what the tree doesn't say yet.
func (g *cycleGraph) opens(v Val, at []string, laid bool) *cycleOpened {
	if nil == g.open || !selects(v) {
		return nil
	}
	opened := g.open.match(v.(*FuncVal), at)
	if laid && !opened.said {
		return &cycleOpened{choice: opened.choice, asks: opened.asks}
	}
	return opened
}

func (g *cycleGraph) handedTo(f *FuncVal, at []string, step string) Val {
	if nil == g.open || !cycleHas(f.peg[1], cycleReadsMember) {
		return f.peg[1]
	}
	return g.open.hand(f, at, step)
}

func cycleID(path []string) string {
	out := strings.Builder{}
	for _, step := range path {
		out.WriteString("\x00" + step)
	}
	return out.String()
}

// The names a document declares, with what their bodies hold, through the names they use too, and whether one holds a
// relative path that leads out of it, which reads otherwise at each use.
func cycleNames(root Val, tables map[string]bool) map[string]*cycleName {
	names, users, todo := map[string]*cycleName{}, map[string][]string{}, []string{}
	var declare func(Val)
	declare = func(v Val) {
		switch n := v.(type) {
		case *ConjunctVal:
			for _, k := range n.peg {
				declare(k)
			}
		case *MapVal:
			for _, key := range n.aliasKeys {
				if nil == names[key] {
					names[key] = &cycleName{kept: tables[key]}
					todo = append(todo, key)
				}
				names[key].bodies = append(names[key].bodies, n.peg[key])
			}
		}
	}
	declare(root)
	for _, key := range todo {
		name := names[key]
		for _, body := range name.bodies {
			name.holds |= name.survey(body, []string{key}, users)
		}
	}
	for 0 < len(todo) {
		key := todo[len(todo)-1]
		todo = todo[:len(todo)-1]
		for _, by := range users[key] {
			name, user := names[key], names[by]
			if more := user.holds | name.holds; more != user.holds || name.climbs && !user.climbs {
				user.holds, user.climbs = more, name.climbs || user.climbs
				todo = append(todo, by)
			}
		}
	}
	return names
}

func (name *cycleName) survey(v Val, at []string, users map[string][]string) int {
	if ref, ok := v.(*RefVal); ok {
		if key, named := ref.aliasKey(); named {
			users[key] = append(users[key], at[0])
			return cycleRef
		}
		name.climbs = name.climbs || !ref.absolute && cycleLeadsOut(ref, at)
		return cycleRef | cyclePath
	}
	out := 0
	if _, ok := v.(*DisjunctVal); ok || selects(v) {
		out = cyclePicks
	}
	for _, kid := range cycleParts(v, at) {
		out |= name.survey(kid.v, kid.at, users)
	}
	for _, kid := range cycleTemplates(v) {
		held := name.survey(kid, append(cp(at), "&"), users)
		if 0 != held&cyclePath {
			held |= cycleLands
		}
		out |= held
	}
	return out
}

// Whether a relative path in a name's body at `at` names a place outside the name's own.
func cycleLeadsOut(ref *RefVal, at []string) bool {
	to := ref.pathFrom(at)
	return (!ref.filed || slices.Contains(ref.froot, "&")) && (0 == len(to) || to[0] != at[0])
}

type cyclePart struct {
	v  Val
	at []string
}

// The values one holds, each with the place it stands at, its templates aside.
func cycleParts(v Val, at []string) []cyclePart {
	out := []cyclePart{}
	add := func(kid Val, at []string) {
		if nil != kid {
			out = append(out, cyclePart{kid, at})
		}
	}
	switch n := v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			add(n.peg[k], append(cp(at), k))
		}
	case *ListVal:
		for i, e := range n.peg {
			add(e, append(cp(at), itoa(i)))
		}
	case *ConstraintVal:
		for _, k := range cycleTrialArgs(n) {
			add(k, at)
		}
	case *FuncVal:
		tmpls := cycleTemplates(n)
		for i, k := range n.peg {
			if to := cycleArgPlace(n, i, at); slices.Contains(tmpls, k) {
				continue
			} else if nil == to {
				add(k, append(cp(at), "&"))
			} else {
				add(k, to)
			}
		}
	default:
		for _, k := range cycleJoined(v) {
			add(k, at)
		}
	}
	return out
}

// The terms a term joins where it stands.
func cycleJoined(v Val) []Val {
	switch n := v.(type) {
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

// What a value lands on members: a spread's, or that of a `pack` or an `each` that names no key of its own.
func cycleTemplates(v Val) []Val {
	switch n := v.(type) {
	case *MapVal:
		if nil != n.spread {
			return []Val{n.spread}
		}
	case *ListVal:
		if nil != n.spread {
			return []Val{n.spread}
		}
	case *FuncVal:
		if ("pack" == n.name || "each" == n.name) && 2 == len(n.peg) {
			return n.peg[1:]
		}
	}
	return nil
}

// Where a call's argument reads from, or nil where no walk can say.
func cycleArgPlace(f *FuncVal, i int, at []string) []string {
	if nil == at || !landsElsewhere(f, i) {
		return at
	}
	if "filter" == f.name {
		return append(cp(at), "&")
	}
	return nil
}

func (g *cycleGraph) holds(v Val) int {
	switch v.(type) {
	case *ScalarVal:
		return 0
	case *FuncVal, *ConstraintVal:
		// A default is done while the call in it waits, and so is a map around it.
		if nil != g.open && DONE == v.Dc() {
			return 0
		}
	}
	out, ok := g.held[v]
	if ok {
		return out
	}
	if ref, isRef := v.(*RefVal); isRef {
		out = cycleRef
		if key, named := ref.aliasKey(); !named {
			out |= cyclePath
		} else if name := g.names[key]; nil != name {
			out |= name.holds
		}
	} else {
		for _, kid := range cycleParts(v, []string{}) {
			out |= g.holds(kid.v)
		}
		for _, kid := range g.landing(v) {
			held := g.holds(kid)
			if 0 != held&cyclePath {
				held |= cycleLands
			}
			out |= held
		}
	}
	g.held[v] = out
	return out
}

// The arms both readings take together, in the order of their choices, or none where they part on one.
func cycleBoth(a, b []cycleTook) ([]cycleTook, bool) {
	i, more := 0, false
	for _, t := range b {
		for i < len(a) && a[i].by < t.by {
			i++
		}
		if i == len(a) || a[i].by != t.by {
			more = true
		} else if a[i].at != t.at {
			return nil, false
		}
	}
	if !more {
		return a, true
	}
	out := slices.Concat(a, b)
	slices.SortFunc(out, func(s, t cycleTook) int { return s.by - t.by })
	return slices.Compact(out), true
}

// Each of these ways with the arms already taken, where the two agree. What the document writes has one way to it, so a
// further one is paid for, and a long one.
func (g *cycleGraph) along(took []cycleTook, ways [][]cycleTook) [][]cycleTook {
	out := [][]cycleTook{}
	for i, way := range ways {
		if cost := min(1, i) + len(way)>>2; 0 < cost && !g.pays(cost) {
			continue
		}
		if on, ok := cycleBoth(took, way); ok {
			out = append(out, on)
		}
	}
	return out
}

func (g *cycleGraph) arm(took []cycleTook, v Val, at []string, i int, use string) ([]cycleTook, bool) {
	if nil == g.by {
		return took, true
	}
	on := []cycleTook{{g.by(v, at, use), i}}
	if f, ok := v.(*FuncVal); ok && "match" == f.name && nil == g.open {
		on = []cycleTook{cycleResult, on[0]}
	}
	return cycleBoth(took, on)
}

func (g *cycleGraph) given(took []cycleTook) []cycleTook {
	if nil != g.by && nil == g.open {
		took, _ = cycleBoth(took, []cycleTook{cycleGiven})
	}
	return took
}

// What stands at a place, from what stands at the place above it. A name's own place lies in no other.
func (g *cycleGraph) place(path []string) *cyclePlace {
	id := cycleID(path)
	if at, ok := g.places[id]; ok {
		g.asked(at.on)
		return at
	}
	g.on++
	at := &cyclePlace{path: path, on: g.on}
	g.places[id] = at
	var up *cyclePlace
	given := []*cycleTerm{}
	root := func(v Val, via *cycleVia) { given = append(given, &cycleTerm{v: v, via: via}) }
	if 0 == len(path) {
		root(g.root, nil)
	} else if name := g.names[path[0]]; nil != name && 1 == len(path) {
		for _, body := range name.bodies {
			root(body, (*cycleVia)(nil).within(path[0]))
		}
	} else {
		up = g.place(path[:len(path)-1])
		given = g.members(up, path[len(path)-1])
	}
	for _, t := range given {
		g.stand(at, *t)
	}
	g.openNames(at)
	g.openPaths(at)
	if nil != up {
		at.above = up.above
		if slices.ContainsFunc(up.terms, g.gives) {
			at.above = append(slices.Clip(up.above), up)
		}
	}
	g.whole(&at.on, func() { delete(g.places, id) })
	return at
}

// Adds what a term stands for at a place: a meet's terms, what a rider or a default holds, each arm of a choice, and
// once the tree settles, each result of a `match` that waits.
func (g *cycleGraph) stand(at *cyclePlace, t cycleTerm) {
	if t.more && !g.pays(1) {
		return
	}
	v, asks, raw, laid := t.v, []int{}, t.raw, t.laid
	put := func(kid Val, took []cycleTook, made, inner, call bool) {
		if nil != kid {
			u := t
			u.v, u.took, u.made, u.inner, u.called = kid, took, made, t.inner || inner, t.called || call && !made
			u.raw, u.laid = raw, laid
			g.stand(at, u)
		}
	}
	each := func(kids []Val) {
		for i, k := range kids {
			if took, ok := g.arm(t.took, v, at.path, i, t.use); ok {
				put(k, took, t.made, true, false)
			}
		}
	}
	term := func() {
		if _, isMap := v.(*MapVal); isMap || cycleIsList(v) || 0 < len(cycleTemplates(v)) || 0 != g.holds(v) {
			at.terms = append(at.terms, &t)
		} else if !isAbsent(v) && !v.Nil() {
			at.bare = append(at.bare, t.took)
		}
	}
	opened := g.opens(v, at.path, t.laid)
	raw = raw || nil != opened
	switch n := v.(type) {
	case *ConjunctVal:
		for _, k := range n.peg {
			put(k, t.took, t.made, false, false)
		}
	case *DisjunctVal:
		each(n.peg)
	case *PrefVal:
		put(n.peg, t.took, t.made, true, false)
	case *FuncVal:
		rider, holder := cycleHolders[n.name]
		switch {
		case nil != opened && 0 == len(opened.choice):
			for _, r := range opened.results {
				put(r, t.took, t.made, true, false)
			}
		case nil != opened:
			asks = append(asks, opened.asks...)
			each(opened.results)
		case 0 < len(n.peg) && (holder || "filter" == n.name || "maybe" == n.name && !cycleHoldsRef(n.peg[0])):
			put(n.peg[0], t.took, t.made || "filter" == n.name, !rider, !rider)
			for i := range n.peg[1:] {
				asks = append(asks, i+1)
			}
		case "apply" == n.name && 1 < len(n.peg):
			laid = true
			// A call on an absent argument is no call.
			if !g.lacks(n.peg[0], at.path, cycleDeeper) || nil != g.open && nil != g.open.members(n, at.path).at[""] {
				put(g.handedTo(n, at.path, ""), t.took, t.made, true, true)
			}
			asks = append(asks, 0)
		default:
			term()
		}
	default:
		term()
	}
	if 0 < len(asks) && 0 != g.holds(v) {
		t.asks = asks
		at.terms = append(at.terms, &t)
	}
}

func cycleIsList(v Val) bool {
	_, ok := v.(*ListVal)
	return ok
}

func cycleHoldsRef(v Val) bool {
	if f, ok := v.(*FuncVal); ok && 0 < len(f.peg) {
		if _, holder := cycleHolders[f.name]; holder {
			return cycleHoldsRef(f.peg[0])
		}
	}
	_, ok := v.(*RefVal)
	return ok
}

func (g *cycleGraph) named(v Val) (string, *cycleName) {
	if ref, ok := v.(*RefVal); ok {
		if key, named := ref.aliasKey(); named {
			return key, g.names[key]
		}
	}
	return "", nil
}

func (via *cycleVia) len() int {
	if nil == via {
		return 0
	}
	return via.n
}

func (via *cycleVia) within(key string) *cycleVia {
	if "" == key && (nil == via || "" == via.key) {
		return via
	}
	return &cycleVia{key, via, 1 + via.len()}
}

// How many places up a term is read through a name, 0 for its own place, or -1.
func (via *cycleVia) through(key string) int {
	up := 0
	for ; nil != via; via = via.up {
		if key == via.key {
			return up
		}
		if "" == via.key {
			up++
		}
	}
	return -1
}

// A name's body is read at the name's own place, and here as well where it reads otherwise here: where a path in it
// leads out of it, or into what another term writes, or a template in it lands on what one does.
func (g *cycleGraph) openNames(at *cyclePlace) {
	due := false
	for i, t := range at.terms {
		_, name := g.named(t.v)
		due = due || nil != name && (name.climbs || name.kept || g.picks(name, at.path))
		for j, o := range at.terms {
			due = due || nil != name && i != j && 0 != name.holds&cyclePath &&
				(0 != name.holds&cycleLands || 0 != g.holds(o.v)&cyclePath)
		}
	}
	for i := 0; due && i < len(at.terms); i++ {
		t := at.terms[i]
		key, name := g.named(t.v)
		up := t.via.through(key)
		own := nil != name && g.picks(name, at.path)
		if nil != name && 0 != up && g.pays(len(at.path)+1+t.via.len()>>8) {
			more := *t
			more.via, more.again, more.inner, more.called = t.via.within(key), t.again || 0 < up, true, true
			more.raw = t.raw || nil != g.open
			if own {
				more.use = fmt.Sprint(t.use, ",", g.by(t.v, at.path, t.use))
			}
			for _, more.v = range name.bodies {
				g.stand(at, more)
			}
			if own {
				at.terms = slices.Delete(at.terms, i, i+1)
				i--
			}
		}
	}
}

// A path or a name that a settled tree still holds leads to what waits, which has yet to meet what stands beside it: so
// it stands here too, for a template in it to land on that, but not again below itself (ruling 165).
func (g *cycleGraph) openPaths(at *cyclePlace) {
	if nil == g.open || !g.open.lands || 0 == g.holds(g.root)&cycleLands {
		return
	}
	give := []*cycleTerm{}
	for _, t := range at.terms {
		_, ref := t.v.(*RefVal)
		_, call := t.v.(*FuncVal)
		if nil == t.asks && (ref || call || 0 < len(g.written(t.v).steps)) {
			give = append(give, t)
		}
	}
	out := cycleLeads{at: map[Val]*cycleLead{}}
	for _, t := range give {
		ref, ok := t.v.(*RefVal)
		if !ok || 2 > len(give) {
			continue
		}
		name, named := ref.aliasKey()
		opened := named && slices.ContainsFunc(give, func(o *cycleTerm) bool { return 0 == o.via.through(name) })
		to := g.target(ref, at.path)
		if opened || nil == to {
			continue
		}
		for _, o := range g.leading(to).terms {
			if key := fmt.Sprintf("#%p", o.t.v); -1 == t.via.through(key) {
				more := o.t
				more.via, more.made, more.raw, more.more = t.via.within(key), t.made || o.t.made, true, true
				g.lead(&out, more, t.took, o.ways)
			}
		}
	}
	for _, o := range out.terms {
		for _, took := range o.ways {
			t := o.t
			t.took = took
			at.terms = append(at.terms, &t)
		}
	}
}

func (g *cycleGraph) lead(to *cycleLeads, t cycleTerm, took []cycleTook, ways [][]cycleTook) {
	had := to.at[t.v]
	if nil == had {
		had = &cycleLead{t: t}
		to.at[t.v] = had
		to.terms = append(to.terms, had)
	}
	if g.follows(1) {
		for _, on := range g.along(took, ways) {
			had.ways = cycleWidened(had.ways, on)
		}
	}
}

// The maps and lists that hold a path which a path to a place leads to: those there, and those the paths there, and
// above, lead on to.
func (g *cycleGraph) leading(path []string) *cycleLeads {
	at := g.place(path)
	if nil != at.leads {
		g.asked(at.leads.on)
		return at.leads
	}
	g.on++
	out := &cycleLeads{at: map[Val]*cycleLead{}, on: g.on}
	at.leads = out
	next := []cycleWay{}
	for _, t := range at.terms {
		if ref, ok := t.v.(*RefVal); ok && nil == t.asks {
			next = append(next, cycleWay{to: g.target(ref, path), took: t.took})
		}
		if isBag(t.v) && 0 != g.holds(t.v)&cyclePath {
			g.lead(out, *t, nil, [][]cycleTook{t.took})
		}
	}
	_, above := g.beyond(path)
	// A path that leads into its own place leads ever further down, so a place further down than the last costs more.
	for _, way := range append(next, above...) {
		cost := 1
		if len(path) < len(way.to) {
			cost = 100
		}
		if g.on <= cycleLimit && nil != way.to && len(way.to) <= g.deepest() && g.follows(cost) {
			for _, o := range g.leading(way.to).terms {
				g.lead(out, o.t, way.took, o.ways)
			}
		}
	}
	g.whole(&out.on, func() { at.leads = nil })
	return out
}

func (g *cycleGraph) follows(cost int) bool {
	g.far -= cost
	return 0 <= g.far
}

// How far down a path may lead: as far down the tree as its paths stand, with their own steps, up to 100.
func (g *cycleGraph) deepest() int {
	if 0 == g.deep {
		walkVals(g.root, func(v Val) bool {
			if ref, ok := v.(*RefVal); ok {
				g.deep = max(g.deep, len(ref.vpath())+len(ref.peg))
			}
			return true
		}, map[Val]bool{})
	}
	return min(100, g.deep)
}

// picks answers whether a name holds a choice, which the search tells apart at each use of it: its body stands there
// in its place. With half the steps spent, it's read at the name's own place alone, as it is on the way there.
func (g *cycleGraph) picks(name *cycleName, at []string) bool {
	if nil == g.by || 0 == name.holds&cyclePicks || g.left <= 50*cycleLimit {
		return false
	}
	return 0 == len(at) || nil == g.names[at[0]]
}

// What stands at a member: what each term of the place writes there, and its template where one of them does.
func (g *cycleGraph) members(up *cyclePlace, step string) []*cycleTerm {
	out := []*cycleTerm{}
	for _, t := range up.terms {
		call, _ := t.v.(*FuncVal)
		add := func(kid Val, took []cycleTook, inner, more, laid bool) {
			if inner {
				took = g.given(took)
			}
			out = append(out, &cycleTerm{v: kid, took: took, via: t.via.within(""), again: t.again, more: more,
				raw: t.raw || laid, laid: laid, use: t.use})
		}
		if kid := g.written(t.v).at[step]; nil != kid {
			add(kid, t.took, t.inner, t.more, t.laid)
		}
		for _, kid := range g.landing(t.v) {
			_, bare := kid.(*RefVal)
			for i, took := range g.along(t.took, g.landsOn(up, t).ways[step]) {
				if nil != call {
					kid = g.handedTo(call, up.path, step)
				}
				add(kid, took, t.inner || !bare, t.more || 0 < i, true)
			}
		}
	}
	return out
}

// What a map or list holds, by step. No index leads to an element that leaves its list, nor to or past one that could.
func (g *cycleGraph) written(v Val) *cycleKids {
	switch n := v.(type) {
	case *MapVal:
		return &cycleKids{n.keys, n.peg}
	case *ListVal:
		out, left, sure := g.kept[n], []string{}, true
		if nil == out {
			out = &cycleKids{at: map[string]Val{}}
			for i, e := range n.peg {
				step, leaves := itoa(len(out.steps)), cycleMarked(e, false)
				_, stays := e.(*PrefVal)
				sure = sure && (leaves || stays || nil != g.open || !cycleMarked(e, true))
				if leaves || !sure {
					step = cycleLeft + itoa(i)
					left = append(left, step)
				} else {
					out.steps = append(out.steps, step)
				}
				out.at[step] = e
			}
			out.steps = append(out.steps, left...)
			g.kept[n] = out
		}
		return out
	}
	return &cycleKids{}
}

func cycleAsWritten(path []string) []string {
	out := cp(path)
	for i, step := range out {
		out[i] = strings.TrimPrefix(step, cycleLeft)
	}
	return out
}

func (g *cycleGraph) landing(v Val) []Val {
	if _, call := v.(*FuncVal); nil == g.open || call || g.open.lands {
		return cycleTemplates(v)
	}
	return nil
}

// The members a template lands on. In a settled tree a spread has met those beside it, but none that waits, and one a
// waiting `match` holds has met none (ruling 165).
func (g *cycleGraph) landsOn(at *cyclePlace, t *cycleTerm) *cycleSteps {
	if _, call := t.v.(*FuncVal); call {
		return g.madeBy(at.path, t)
	}
	if nil == g.open || t.raw {
		return g.stepsAt(at, cycleLanding)
	}
	return g.stepsAt(at, cycleUnmet)
}

// Adds a way, unless one of those known takes no arm it doesn't. Past the limit any arms do.
func cycleWidened(ways [][]cycleTook, took []cycleTook) [][]cycleTook {
	if slices.ContainsFunc(ways, func(t []cycleTook) bool {
		on, ok := cycleBoth(took, t)
		return ok && len(on) == len(took)
	}) {
		return ways
	}
	if cycleWays <= len(ways) {
		return [][]cycleTook{{}}
	}
	return append(ways, took)
}

func (s *cycleSteps) note(step string, took []cycleTook) {
	if nil == s.ways {
		s.ways = map[string][][]cycleTook{}
	}
	if _, ok := s.ways[step]; !ok {
		s.keys = append(s.keys, step)
	}
	s.ways[step] = cycleWidened(s.ways[step], took)
}

func (g *cycleGraph) stepsAt(at *cyclePlace, mode int) *cycleSteps {
	if known := at.steps[mode]; nil != known {
		g.asked(known.on)
		return known
	}
	g.on++
	out := &cycleSteps{on: g.on, hid: &cycleSteps{}}
	at.steps[mode] = out
	// A longer chain of places that rest on each other takes all the steps, since the walk nests once for each.
	if cycleLimit < g.on {
		g.left = -1
	} else {
		terms, moves, met := []*cycleTerm{}, []*cycleTerm{}, [][]cycleTook{}
		for _, t := range at.terms {
			if nil == t.asks {
				terms = append(terms, t)
			}
		}
		for _, t := range terms {
			if g.stepsOf(at.path, t, mode, out) {
				moves = append(moves, t)
			}
		}
		out.moves = 0 < len(moves)
		for _, t := range moves {
			beside := [][]cycleTook{}
			for _, o := range terms {
				if o != t {
					beside = append(beside, o.took)
				}
			}
			for _, way := range g.along(t.took, beside) {
				met = cycleWidened(met, way)
			}
		}
		if nil != g.by {
			out.keys = slices.DeleteFunc(out.keys, func(k string) bool {
				off := slices.Concat(met, out.hid.ways[k])
				out.ways[k] = slices.DeleteFunc(out.ways[k], func(way []cycleTook) bool {
					return slices.ContainsFunc(off, func(by []cycleTook) bool {
						_, ok := cycleBoth(way, by)
						return ok
					})
				})
				return 0 == len(out.ways[k])
			})
		}
	}
	g.whole(&out.on, func() { at.steps[mode] = nil })
	return out
}

// Notes the members a term surely writes: none that could be absent or stands beneath a `filter`, nor in a source one
// that is optional or could be hidden. An element after one that could leave has no place, but a path counts an absent
// one. Says whether the term could leave out or move the members of those it's met with, as a spread's mark could.
func (g *cycleGraph) stepsOf(path []string, t *cycleTerm, mode int, out *cycleSteps) bool {
	took, source := t.took, cycleUnmet < mode
	if t.inner {
		took = g.given(took)
	}
	f, _ := t.v.(*FuncVal)
	list := cycleIsList(t.v) || nil != f && "each" == f.name
	_, isMap := t.v.(*MapVal)
	met := cycleUnmet == mode && !t.raw && (isMap || cycleIsList(t.v))
	marks := func(k Val) bool { return cycleMarked(k, true) }
	veils := source && nil == f && slices.ContainsFunc(cycleTemplates(t.v), marks)
	moves := veils
	write := func(step string, v Val, ways [][]cycleTook, optional bool) bool {
		hides := (list || source) && cycleMarked(v, true) || g.lacks(v, append(cp(path), step), cycleDeeper)
		sure := !(hides || veils || t.made || optional)
		out.unsure, moves = out.unsure || !sure, moves || list && !sure
		for _, way := range ways {
			if sure && !met {
				out.note(step, way)
			} else if hides && !list {
				out.hid.note(step, way)
			}
		}
		return sure
	}
	switch n := t.v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			if !n.isAliasKey(k) {
				write(k, n.peg[k], [][]cycleTook{took}, source && n.isOptional(k))
			}
		}
	case *ListVal:
		to, moved, kids := 0, false, g.written(n)
		for i, at := range kids.steps {
			e, step := kids.at[at], itoa(to)
			if cycleTexts == mode {
				s, ok := e.(*ScalarVal)
				if !ok || KindString != s.kind {
					continue
				}
				step = s.peg.(string)
			}
			sure := write(step, e, [][]cycleTook{took}, false)
			if sure || e.Nil() {
				to++
			}
			moved = moved || cycleMarked(e, true)
			if sure && !moved && !source && !met {
				out.note(itoa(i), took)
			}
		}
	case *RefVal:
		var from *cycleSteps
		of := mode
		if cycleUnmet == mode {
			of = cycleLanding
		}
		if to := g.target(n, path); nil != to {
			from = g.stepsAt(g.place(to), of)
			if !t.made {
				g.handOn(from, took, out)
			}
			g.handOn(from.hid, took, out.hid)
		}
		out.unsure, moves = out.unsure || t.made || nil == from || from.unsure, nil == from || from.moves
	case *FuncVal:
		if 0 < len(cycleTemplates(n)) && !(cycleTexts == mode && list) {
			made := g.madeBy(path, t)
			for i := 0; i < len(made.keys); i++ {
				write(made.keys[i], n.peg[1], made.ways[made.keys[i]], false)
			}
		}
	}
	return moves
}

// The members a generator makes, of those its source has. Of the unsure ones, a settled tree says which are there.
func (g *cycleGraph) madeBy(path []string, t *cycleTerm) *cycleSteps {
	if nil != t.steps {
		g.asked(t.steps.on)
		return t.steps
	}
	g.on++
	f, source, from, mode, left := t.v.(*FuncVal), &cyclePlace{path: path}, *t, cycleTexts, ""
	out := &cycleSteps{on: g.on}
	t.steps = out
	from.v, from.made, from.steps = f.peg[0], false, nil
	g.stand(source, from)
	if "each" == f.name {
		mode = cycleItems
		if cycleMarked(f.peg[1], false) {
			left = cycleLeft
		}
	}
	steps := g.stepsAt(source, mode)
	unsure := steps.unsure
	if cycleItems == mode {
		steps = g.numbered(steps, left)
	}
	g.handOn(steps, nil, out)
	if unsure && nil != g.open {
		for _, step := range g.open.members(f, path).steps {
			out.note(left+step, t.took)
		}
	}
	g.whole(&out.on, func() { t.steps = nil })
	return out
}

// Notes the members another place or a source gives, where the arms `took` hold.
func (g *cycleGraph) handOn(from *cycleSteps, took []cycleTook, out *cycleSteps) {
	took = g.given(took)
	for i := 0; i < len(from.keys); i++ {
		for _, way := range g.along(took, from.ways[from.keys[i]]) {
			out.note(from.keys[i], way)
		}
	}
}

// Whether a value at a place could be absent, or `nil`, which leaves an optional member out: a path to nothing, which
// only a `maybe` leaves so, or whatever but a default holds one of these outside its own members.
func (g *cycleGraph) lacks(v Val, at []string, deep int) bool {
	if nil == g.maybe {
		writes := cycleHas(g.root, func(k Val) bool {
			f, ok := k.(*FuncVal)
			return isAbsent(k) || k.Nil() || ok && "maybe" == f.name
		})
		g.maybe = &writes
	}
	if !*g.maybe {
		return false
	}
	switch n := v.(type) {
	case *RefVal:
		var to []string
		if 0 < deep {
			to = g.target(n, at)
		}
		if nil == to {
			return true
		}
		id := cycleID(to)
		out, ok := g.gone[id]
		if !ok {
			g.gone[id] = true
			on := g.place(to)
			out = 0 == len(on.terms)+len(on.bare) || slices.ContainsFunc(on.terms, func(t *cycleTerm) bool {
				return g.lacks(t.v, to, deep-1)
			})
			g.gone[id] = out
		}
		return out
	case *PrefVal:
		return false
	}
	return isAbsent(v) || v.Nil() || slices.ContainsFunc(cycleAround(v, at), func(k cyclePart) bool {
		return g.lacks(k.v, k.at, deep)
	})
}

func cycleAround(v Val, at []string) []cyclePart {
	if isBag(v) {
		return nil
	}
	return cycleParts(v, at)
}

// Whether a value carries a mark of its own, for sure or, with `could`, by what a call makes or the arm a choice keeps.
func cycleMarked(v Val, could bool) bool {
	f, _ := v.(*FuncVal)
	if v.markedHide() || v.markedType() || nil != f && ("hide" == f.name || "type" == f.name) {
		return true
	}
	kids := cycleAround(v, []string{})
	if _, meets := v.(*ConjunctVal); !could && !meets {
		if nil == f || !cycleHolders[f.name] {
			return false
		}
		kids = kids[:min(1, len(kids))]
	}
	return slices.ContainsFunc(kids, func(k cyclePart) bool { return cycleMarked(k.v, could) })
}

// The members an `each` makes: in any arms, as many as its source has there together. Past the limit all count.
func (g *cycleGraph) numbered(from *cycleSteps, left string) *cycleSteps {
	out, ways, known, ids := &cycleSteps{}, [][]cycleTook{}, [][]cycleTook{nil}, map[string]bool{}
	for _, k := range from.keys {
		for _, way := range from.ways[k] {
			if id := fmt.Sprint(way); !ids[id] {
				ids[id], ways = true, append(ways, way)
			}
		}
	}
	ids = map[string]bool{"[]": true}
	for _, way := range ways {
		for _, at := range slices.Clone(known) {
			if on, ok := cycleBoth(at, way); cycleWays >= len(known) && g.pays(1) && ok && !ids[fmt.Sprint(on)] {
				ids[fmt.Sprint(on)], known = true, append(known, on)
			}
		}
	}
	for _, at := range known {
		n := 0
		for _, k := range from.keys {
			if cycleWays < len(known) || slices.ContainsFunc(from.ways[k], func(way []cycleTook) bool {
				on, ok := cycleBoth(at, way)
				return g.pays(1) && ok && len(on) == len(at)
			}) {
				out.note(left+itoa(n), at)
				n++
			}
		}
	}
	return out
}

// The places a cycle is looked for from: the top, and each where a term that reads something stands itself, in the
// order the document writes them. Members that only templates reach, by the same ways, are alike.
func (g *cycleGraph) starts() [][]string {
	out := [][]string{}
	var visit func([]string)
	visit = func(path []string) {
		if g.spent() {
			return
		}
		at := g.place(path)
		steps, like := []string{}, map[string]string{}
		note := func(step, as string) {
			if _, ok := like[step]; !ok {
				steps = append(steps, step)
			}
			like[step] = as
		}
		reads := false
		for i, t := range at.terms {
			if t.again {
				continue
			}
			switch n := t.v.(type) {
			case *MapVal, *ListVal:
				kids := g.written(n)
				for _, step := range kids.steps {
					if name := g.names[step]; 0 != g.holds(kids.at[step]) && (0 < len(path) || nil == name || !name.kept) {
						note(step, step)
					}
				}
			default:
				reads = reads || 0 != g.holds(n)
			}
			for _, kid := range g.landing(t.v) {
				bits := g.holds(kid)
				if 0 == bits {
					continue
				}
				lands := g.landsOn(at, t)
				own := nil != g.open && cycleHas(kid, func(k Val) bool { return selects(k) || cycleReadsMember(k) })
				for _, step := range lands.keys {
					as := step
					if 0 == bits&cycleLands && !own {
						if as = like[step]; "" == as {
							as = "\x00"
						}
						as += itoa(i) + fmt.Sprint(lands.ways[step])
					}
					note(step, as)
				}
			}
		}
		if reads {
			out = append(out, path)
		}
		seen := map[string]bool{}
		for _, step := range steps {
			if !seen[like[step]] {
				seen[like[step]] = true
				visit(append(cp(path), step))
			}
		}
	}
	visit([]string{})
	return out
}

// What a place waits for: what each term there reads, and what each term above hands to all beneath it. With the
// choices told apart, a read is one in each of the arms that something stands in at the place it names.
func (g *cycleGraph) reads(path []string) []cycleRead {
	if g.spent() {
		return nil
	}
	id := cycleID(path)
	if out, ok := g.read[id]; ok {
		return slices.Clone(out)
	}
	at, all := g.place(path), []cycleRead{}
	for _, t := range at.terms {
		all = append(all, g.own(path, t, t.asks, false)...)
	}
	for _, up := range at.above {
		if nil == up.hands {
			up.hands = []cycleRead{}
			for _, t := range up.terms {
				if g.gives(t) {
					up.hands = append(up.hands, g.handed(up.path, *t)...)
				}
			}
		}
		for _, read := range up.hands {
			on := read
			if read.on {
				on.to = append(cp(read.to), path[len(up.path):]...)
				if nil == g.places[cycleID(on.to)] && !g.pays(len(on.to)) {
					continue
				}
				if _, named := read.ref.aliasKey(); !named {
					all = append(all, read)
				}
			}
			all = append(all, on)
		}
	}
	out := []cycleRead{}
	for _, read := range all {
		if nil == g.by || read.made {
			out = append(out, read)
			continue
		}
		from := len(out)
		for _, way := range g.ways(read.to) {
			on := read
			if took, ok := cycleBoth(read.took, way); ok && len(took) == len(read.took) {
				out = append(out[:from], read)
				break
			} else if on.took = took; ok {
				out = append(out, on)
			}
		}
		out = append(out, g.applied(read)...)
	}
	g.read[id] = out
	return slices.Clone(out)
}

// What an `apply` above the place read asks for: a path beneath one waits for that, whatever its template has there.
func (g *cycleGraph) applied(read cycleRead) []cycleRead {
	out := []cycleRead{}
	for _, up := range g.standing(read.to).above {
		for _, t := range up.terms {
			if f, ok := t.v.(*FuncVal); !ok || "apply" != f.name {
				continue
			}
			for _, asked := range g.handed(up.path, *t) {
				if on, ok := cycleBoth(read.took, asked.took); ok {
					asked.took = on
					out = append(out, asked)
				}
			}
		}
	}
	return out
}

type cycleWay struct {
	to   []string
	took []cycleTook
	from int
}

// The arms in which something stands at a place: where a term writes it, where a path above leads to such a place, and
// where a generator above may make it. Where nothing stands, a path names nothing, and no cycle passes. Past the limit
// any arms do, unless the ways left all lead ever further down.
func (g *cycleGraph) ways(to []string) [][]cycleTook {
	out, ok := g.arms[cycleID(to)]
	if ok {
		return out
	}
	seen, todo := map[string]bool{}, []cycleWay{}
	if g.plain.stands(to) {
		todo = append(todo, cycleWay{to: to, from: -1})
	}
	for i := 0; i < len(todo); i++ {
		on := todo[i]
		id := cycleID(on.to) + fmt.Sprint(on.took)
		if seen[id] {
			continue
		}
		seen[id] = true
		if cycleWays < len(seen) {
			if slices.ContainsFunc(todo[i:], func(way cycleWay) bool { return !cycleDescends(todo, way) }) {
				out = [][]cycleTook{{}}
			}
			break
		}
		there, next := g.beyond(on.to)
		for _, t := range there {
			if way, ok := cycleBoth(on.took, t); ok {
				out = cycleWidened(out, way)
			}
		}
		if slices.ContainsFunc(out, func(way []cycleTook) bool {
			return !slices.ContainsFunc(way, func(t cycleTook) bool { return cycleGiven != t })
		}) {
			break
		}
		for _, lead := range next {
			way, ok := cycleBoth(on.took, lead.took)
			if ok && len(lead.to) < len(to)+cycleDeeper && g.pays(len(lead.to)) && g.plain.stands(lead.to) {
				todo = append(todo, cycleWay{to: lead.to, took: way, from: i})
			}
		}
	}
	g.arms[cycleID(to)] = out
	return out
}

// Whether a way passes a place that is its own with steps left out, as it does where a path leads into its own place.
func cycleDescends(todo []cycleWay, way cycleWay) bool {
	for from := way.from; -1 < from; from = todo[from].from {
		up := todo[from].to
		at, more := 0, len(way.to)-len(up)
		for at < min(len(up), len(way.to)) && up[at] == way.to[at] {
			at++
		}
		if 0 < more && slices.Equal(up[at:], way.to[at+more:]) {
			return true
		}
	}
	return false
}

// Whether something stands at a place in any arms. A path that leads into its own place could lead ever further down.
func (g *cycleGraph) stands(to []string) bool {
	if known, ok := g.stood[cycleID(to)]; ok {
		return known
	}
	seen, todo := map[string]bool{}, []cycleWay{{to: to, from: -1}}
	for i := 0; i < len(todo) && len(seen) < cycleLimit; i++ {
		path := todo[i].to
		id := cycleID(path)
		if seen[id] || len(to)+cycleDeeper <= len(path) {
			continue
		}
		seen[id] = true
		there, next := g.beyond(path)
		if 0 < len(there) || slices.ContainsFunc(next, func(lead cycleWay) bool { return g.stood[cycleID(lead.to)] }) {
			for ; -1 < i; i = todo[i].from {
				g.stood[cycleID(todo[i].to)] = true
			}
			return true
		}
		for _, lead := range next {
			if _, known := g.stood[cycleID(lead.to)]; !known {
				todo = append(todo, cycleWay{to: lead.to, from: i})
			}
		}
	}
	for id := range seen {
		g.stood[id] = false
	}
	return false
}

// The arms in which a term stands at a place, or a generator or a `filter` above may make one, and the places the paths
// above lead to for it, with their arms.
func (g *cycleGraph) beyond(path []string) (there [][]cycleTook, next []cycleWay) {
	at := g.standing(path)
	if len(at.path) == len(path) {
		for _, t := range at.terms {
			there = append(there, t.took)
		}
		there = append(there, at.bare...)
	}
	for _, up := range at.above {
		for _, t := range up.terms {
			if !g.gives(t) {
				continue
			}
			if ref, ok := t.v.(*RefVal); ok {
				if to := g.target(ref, up.path); nil != to {
					next = append(next, cycleWay{to: append(to, path[len(up.path):]...), took: t.took})
				}
			}
			if f, ok := t.v.(*FuncVal); nil == t.asks && (t.made || ok && cycleMakers[f.name]) {
				there = append(there, t.took)
			}
		}
	}
	return there, next
}

// The place itself where something stands there, or the nearest one on the way to it where nothing does.
func (g *cycleGraph) standing(path []string) *cyclePlace {
	at := g.place([]string{})
	for i := 1; i <= len(path); i++ {
		if at = g.place(path[:i]); 0 == len(at.terms)+len(at.bare) {
			break
		}
	}
	return at
}

// What a term reads: all of it, or the arguments it `asks` for. A generator's source counts whatever stands there.
func (g *cycleGraph) own(at []string, t *cycleTerm, asks []int, source bool) []cycleRead {
	out := []cycleRead{}
	add := func(made bool) cycleAdd {
		return func(ref *RefVal, to []string, took []cycleTook) {
			out = append(out, cycleRead{ref, to, took, at, made, false})
		}
	}
	f, _ := t.v.(*FuncVal)
	makes := nil != f && cycleMakers[f.name]
	if nil == asks && !makes {
		u := *t
		if key, name := g.named(t.v); nil != name {
			// A name's body stands here as a term of its own.
			u.via = t.via.within(key)
		}
		g.unguarded(u, at, source, add(t.made))
		return out
	}
	for i, k := range f.peg {
		if nil == asks || slices.Contains(asks, i) {
			u := *t
			u.v = k
			g.unguarded(u, cycleArgPlace(f, i, at), source, add(t.made || makes && 0 == i))
		}
	}
	return out
}

// Whether the members of a term's place wait for what it reads.
func (g *cycleGraph) gives(t *cycleTerm) bool {
	switch n := t.v.(type) {
	case *MapVal, *ListVal, *ConstraintVal:
		return false
	case *FuncVal:
		if cycleAsks[n.name] || nil != t.asks && "match" != n.name && "apply" != n.name {
			return false
		}
	}
	return 0 != g.holds(t.v)
}

// What a term that gives members hands to all beneath its place: of a path, what it names, and what stands there; of a
// name, that alone; of a generator, its source; of a `match`, what it chooses by, unless that reads what it makes; of
// any other call, all it reads.
func (g *cycleGraph) handed(at []string, t cycleTerm) []cycleRead {
	f, _ := t.v.(*FuncVal)
	makes := nil != f && cycleMakers[f.name]
	if t.called || !t.made && !makes {
		t.took = g.given(t.took)
	}
	switch n := t.v.(type) {
	case *RefVal:
		out := g.own(at, &t, nil, false)
		for i := range out {
			out[i].on = true
		}
		return out
	case *FuncVal:
		if makes {
			return g.own(at, &t, []int{0}, true)
		}
		if "match" == n.name {
			asks := t.asks
			if choice, _ := matchParts(n.peg); nil == asks {
				for _, k := range choice {
					asks = append(asks, slices.Index(n.peg, k))
				}
			}
			all := g.own(at, &t, asks, false)
			if slices.ContainsFunc(all, func(r cycleRead) bool {
				return len(at) < len(r.to) && slices.Equal(at, r.to[:len(at)])
			}) {
				return nil
			}
			return all
		}
	}
	return g.own(at, &t, nil, false)
}

type cycleAdd func(ref *RefVal, to []string, took []cycleTook)

// The place a reference names, or none where a call or a template's place decides it, or a name's use does.
func (g *cycleGraph) target(ref *RefVal, from []string) []string {
	if !ref.absolute && (nil == from || 0 < len(from) && nil != g.names[from[0]] && cycleLeadsOut(ref, from)) {
		return nil
	}
	return ref.pathFrom(from)
}

// The places a term reads with no key and no element between, `from` the place it reads from, where the walk can say.
// Only a trial's count and branches are read, so `contains` keeps its member term and `rest` all but a cover's `if`, as
// the definition reads them.
func (g *cycleGraph) unguarded(t cycleTerm, from []string, source bool, add cycleAdd) {
	v, via := t.v, t.via
	if nil == v || 0 == g.holds(v) {
		return
	}
	at := from
	if nil == at {
		at = v.vpath()
	}
	kid := func(k Val, from []string) {
		u := t
		u.v = k
		g.unguarded(u, from, source, add)
	}
	arm := func(k Val, i int, from []string) {
		if on, ok := g.arm(t.took, v, at, i, ""); ok {
			u := t
			u.v, u.took = k, on
			g.unguarded(u, from, source, add)
		}
	}
	switch n := v.(type) {
	case *MapVal, *ListVal:
	case *RefVal:
		key, name := g.named(n)
		if 1 < len(from) && !n.absolute && nil != via && "" != via.key && nil == g.names[from[0]] {
			// A relative path in a name's body reads as written there at the top alone.
			t.took = g.given(t.took)
		}
		own := nil != from && nil != name && g.picks(name, from)
		opens := own || nil != from && nil != name && (name.climbs || name.kept)
		opens = opens && 0 != via.through(key) && g.pays(1+via.len()>>2)
		if to := g.target(n, from); nil != to && !(opens && own) {
			add(n, to, t.took)
		}
		if opens {
			t.via = via.within(key)
			for _, body := range name.bodies {
				kid(body, from)
			}
		}
	case *DisjunctVal:
		for i, k := range n.peg {
			arm(k, i, from)
		}
	case *ConstraintVal:
		for _, k := range cycleTrialArgs(n) {
			kid(k, from)
		}
	case *FuncVal:
		if opened := g.opens(n, at, t.laid); nil != opened {
			for _, c := range opened.choice {
				kid(c, from)
			}
			for i, r := range opened.results {
				if 0 < len(opened.choice) {
					arm(r, i, from)
				} else {
					kid(r, from)
				}
			}
			return
		}
		_, results := matchParts(n.peg)
		for i, k := range n.peg {
			switch {
			case "path" == n.name || source && "match" == n.name && 0 < i:
			case "match" == n.name && slices.Contains(results, k):
				// Of a result, only what it names from the root is read before evaluation, and in a source nothing.
				arm(k, i, nil)
			default:
				kid(k, cycleArgPlace(n, i, from))
			}
		}
	default:
		for _, k := range cycleJoined(v) {
			kid(k, from)
		}
	}
}

func cycleTrialArgs(c *ConstraintVal) []Val {
	out := []Val{}
	if nil != c.pending {
		args := c.pending.args
		switch c.pending.atom {
		case "contains":
			if 1 < len(args) {
				out = append(out, args[1:]...)
			}
		case "rest":
			for _, a := range args[min(1, len(args)):] {
				if m, ok := a.(*MapVal); ok {
					if w, has := m.peg["if"]; has {
						out = append(out, w)
					}
				}
			}
		default:
			out = append(out, args...)
		}
	}
	for _, m := range c.musts {
		out = append(out, m.v)
	}
	return out
}
