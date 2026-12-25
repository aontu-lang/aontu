/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"regexp"
	"slices"
	"strconv"
	"strings"
)

// A path steps through these as through the value they hold.
var cycleRiders = map[string]bool{
	"hide": true, "type": true, "meta": true, "deprecate": true,
	"ident": true, "close": true, "open": true,
}

var indexStepRe = regexp.MustCompile(`^(0|[1-9][0-9]*)$`)

// A generator merges what it makes into its own place, so a source
// beneath that place reads what it makes: a cycle (ruling 134).
var cycleMakers = map[string]bool{
	"pack": true, "each": true, "filter": true, "apply": true, "emit": true,
}

// The paths one walk follows and the searches one knot of places takes: past either, the first cycle found stands.
const cycleLimit = 1000

// What a generator makes is read as a place of its own, beneath the generator's.
const cycleMade = reservedKeyPrefix + "made"

// A result on the way to a term or a read: the choice it is of, and which one it is.
type cycleTook struct{ by, at int }

type cycleTerm struct {
	v    Val
	took []cycleTook
}

type cycleEdge struct {
	ref  *RefVal
	to   []string
	took []cycleTook
}

type cycleFollow func(path []string) []cycleEdge

type cycleFrame struct {
	id    string
	path  []string
	edges []cycleEdge
	at    int
}

func (f *cycleFrame) followed() cycleEdge { return f.edges[f.at-1] }

// A search from each place of `from` in turn, now at the place `at`: `state` holds the places read to the end.
type cycleSearch struct {
	from  [][]string
	at    int
	state map[string]int
}

// What a `match` still to be made stands for: the results it could take, and what it chooses by. Where that reads the
// place it stands at (`own`), the data supplies it.
type cycleOpened struct {
	results, choice []Val
	own             bool
}

type cycleOpen func(Val) *cycleOpened

type cycleBy func(*FuncVal) int

type cycleGraph struct {
	root    Val
	open    cycleOpen
	by      cycleBy
	reads   map[string][]cycleEdge
	made    map[string][]cycleEdge
	readers map[string][][]string
	beneath map[string][][]string
	led     map[string]map[string]bool
	spent   bool
}

// THE ALIAS-CYCLE RULE (decisions 1, 2 and 7 of sketch/DEFINITION.0.md section 7): a name or a path that reaches
// itself with no key and no element between has no finite derivation, so it is refused before evaluation instead of by
// a budget. A name is a path from the root, so one graph holds both, and a step into a member is the guard.
func aliasCycle(ctx *Ctx, root Val) *NilVal {
	places := &cyclePlaces{spread: map[string]bool{}}
	places.write(root, nil, nil)
	starts := [][]string{}
	for i, path := range places.all {
		if !places.idle[i] || places.spread[strings.Join(path[:len(path)-1], "\x00")] {
			starts = append(starts, path)
		}
	}
	ref, path := cycleClosed(cycleGraphOf(root, starts, nil, nil), starts, places.all)
	if nil == ref {
		return nil
	}
	n := makeNilErr(ctx, "path_cycle", ref, nil)
	n.path = path
	return n
}

// Once the tree settles, a `match` the schema leaves to the data stands for every result the data could take, so a
// cycle one of them closes, or what it chooses by, is the schema's error, whatever the data (ruling 142). One the
// schema settles, wherever another's result holds it, stands for the result it takes.
func resultCycle(ctx *Ctx, res Val) {
	opened := map[Val]*cycleOpened{}
	waits := false
	open := func(v Val) *cycleOpened {
		if !selects(v) {
			return nil
		}
		f := v.(*FuncVal)
		out, seen := opened[f]
		if !seen {
			out = &cycleOpened{own: matchReadsOwn(f)}
			taken, settled := matchSettledOn(ctx, f)
			if out.own || !settled {
				waits = true
				choice, results := matchParts(f.peg)
				for _, r := range results {
					out.results = append(out.results, instanceClone(r, f.path))
				}
				out.choice = choice
			} else if !taken.Nil() {
				out.results = []Val{taken}
			}
			opened[f] = out
		}
		return out
	}
	places := &cyclePlaces{spread: map[string]bool{}}
	places.write(res, nil, open)
	g := cycleGraphOf(res, places.all, open, nil)
	if waits {
		if ref, path := cycleClosed(g, places.all, places.all); nil != ref {
			makeNilErr(ctx, "path_cycle", ref, nil).path = path
		}
	}
}

// The read a cycle is refused at, if any. No data takes a choice both ways, so a cycle that has to is none (decision
// 158): where there is one, it's looked for again with the choices told apart, from all places, since each one beneath
// a generator reads what it makes then.
func cycleClosed(g *cycleGraph, starts, all [][]string) (*RefVal, []string) {
	cycle := (&cycleSearch{from: starts, state: map[string]int{}}).next(g.edges)
	if nil == cycle {
		return nil, nil
	}
	told := cycleGraphOf(g.root, all, g.open, cycleTeller())
	agreed := cycleAgreeing(all, func(path []string) []cycleEdge {
		if told.spent {
			return nil
		}
		return told.edges(path)
	})
	if !told.spent {
		cycle = agreed
	}
	if nil == cycle {
		return nil, nil
	}
	at := cycle[max(0, slices.IndexFunc(cycle, func(f *cycleFrame) bool { return slices.Contains(f.path, cycleMade) }))]
	return at.followed().ref, slices.DeleteFunc(cp(at.path), func(step string) bool { return cycleMade == step })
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
		follow := func(path []string) []cycleEdge {
			return slices.DeleteFunc(all(path), func(e cycleEdge) bool {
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

// Numbers the choice a `match` makes: what it chooses by as written, each path spelled from the root, so that those
// spelled alike take the same result. What reads otherwise elsewhere, a template's path too, ties it to its own place.
func cycleTeller() cycleBy {
	known, keys := map[*FuncVal]int{}, map[string]int{}
	return func(f *FuncVal) int {
		by, ok := known[f]
		if !ok {
			own, spelt := false, []string{}
			for _, arg := range matchAsked(f) {
				arg = instanceClone(arg, f.path)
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
							n.peg, n.absolute, n.filed, n.global = cycleSteps(to), true, false, false
						} else {
							own = own || named || !n.absolute
						}
					}
					return true
				}, map[Val]bool{})
				spelt = append(spelt, arg.Canon())
			}
			if own {
				spelt = append(spelt, strings.Join(f.path, "\x00"))
			}
			key := fmt.Sprintf("%v %q", own, spelt)
			if by, ok = keys[key]; !ok {
				by = len(keys)
				keys[key] = by
			}
			known[f] = by
		}
		return by
	}
}

func cycleSteps(path []string) []any {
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
			stack = append(stack, &cycleFrame{id: id, path: path, edges: follow(path)})
		}
		return nil
	}

	// A cycle is reported where the document first reaches it, as the
	// engines report one they meet while evaluating.
	for ; s.at < len(s.from); s.at++ {
		found := enter(s.from[s.at])
		for nil == found && 0 < len(stack) {
			top := stack[len(stack)-1]
			if top.at < len(top.edges) {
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

// Each place's reads, the places that read each place, and the places read beneath each one, so that a generator's
// check walks back from what lies beneath its place instead of on from each of its sources.
func cycleGraphOf(root Val, starts [][]string, open cycleOpen, by cycleBy) *cycleGraph {
	g := &cycleGraph{root: root, open: open, by: by, reads: map[string][]cycleEdge{}, made: map[string][]cycleEdge{},
		readers: map[string][][]string{}, beneath: map[string][][]string{}, led: map[string]map[string]bool{}}
	for _, from := range starts {
		for _, e := range g.read(from) {
			id := strings.Join(e.to, "\x00")
			if _, ok := g.readers[id]; !ok {
				for i := range e.to {
					up := strings.Join(e.to[:i], "\x00")
					g.beneath[up] = append(g.beneath[up], e.to)
				}
			}
			g.readers[id] = append(g.readers[id], from)
		}
	}
	return g
}

// What a place reads. A generator there whose source leads beneath the place reads what it makes, a cycle of its own
// until the results on the way are told: then what it makes reads the source, and each place beneath reads that.
func (g *cycleGraph) edges(path []string) []cycleEdge {
	last := len(path) - 1
	if 0 <= last && cycleMade == path[last] {
		return slices.Clone(g.makes(path[:last]))
	}
	out := slices.Clone(g.read(path))
	if nil == g.by {
		for _, e := range g.makes(path) {
			out = append(out, cycleEdge{e.ref, path, nil})
		}
		return out
	}
	for i := 0; i <= len(path); i++ {
		if made := g.makes(path[:i]); 0 < len(made) {
			out = append(out, cycleEdge{made[0].ref, append(cp(path[:i]), cycleMade), nil})
		}
	}
	return out
}

// A generator a result holds is no source here: which one the data takes is still to say (ruling 139).
func (g *cycleGraph) makes(path []string) []cycleEdge {
	id := strings.Join(path, "\x00")
	out, ok := g.made[id]
	if !ok {
		for _, term := range (&cycleWalk{g: g}).termsAt(path, nil) {
			for _, source := range cycleSources(term.v, nil) {
				out = g.unguarded(cycleTerm{v: source}, true, true, out)
			}
		}
		out = slices.DeleteFunc(out, func(e cycleEdge) bool { return !g.beneathFrom(path, e.to) })
		g.made[id] = out
	}
	return out
}

func (g *cycleGraph) read(path []string) []cycleEdge {
	id := strings.Join(path, "\x00")
	out, ok := g.reads[id]
	if !ok {
		w := &cycleWalk{g: g, open: g.open, seen: map[*RefVal]map[string]bool{}}
		terms := w.termsAt(path, nil)
		for _, term := range append(terms, w.passed...) {
			out = g.unguarded(term, true, false, out)
		}
		g.reads[id] = out
	}
	return out
}

// The sources of the generators a term stands for at its own place.
func cycleSources(v Val, out []Val) []Val {
	kids := cycleJoined(v)
	if f, ok := v.(*FuncVal); ok && 0 < len(f.peg) {
		if cycleMakers[f.name] {
			return append(out, f.peg[0])
		}
		if cycleRiders[f.name] {
			kids = f.peg[:1]
		}
	}
	for _, k := range kids {
		if nil != k {
			out = cycleSources(k, out)
		}
	}
	return out
}

// Whether a place, or one its names lead to, lies beneath `at`: the
// places that lead beneath `at` are found once for each `at`.
func (g *cycleGraph) beneathFrom(at, from []string) bool {
	under := len(at) < len(from)
	for i := 0; under && i < len(at); i++ {
		under = at[i] == from[i]
	}
	if under {
		return true
	}
	id := strings.Join(at, "\x00")
	led, ok := g.led[id]
	if !ok {
		led = map[string]bool{}
		todo := append([][]string{}, g.beneath[id]...)
		for 0 < len(todo) {
			pid := strings.Join(todo[len(todo)-1], "\x00")
			todo = todo[:len(todo)-1]
			if !led[pid] {
				led[pid] = true
				todo = append(todo, g.readers[pid]...)
			}
		}
		g.led[id] = led
	}
	return led[strings.Join(from, "\x00")]
}

// The place a reference names, or none where it can't say statically:
// a variable step, or a relative path whose place depends on where a
// call or a template stands.
func cycleTarget(ref *RefVal, placed bool) ([]string, bool) {
	if !ref.absolute && !placed {
		return nil, false
	}
	parts := make([]string, 0, len(ref.peg))
	for _, p := range ref.peg {
		s, ok := p.(string)
		if !ok {
			return nil, false
		}
		parts = append(parts, s)
	}
	scope := ref.scope(ref.path)
	return reduceDots(append(scope, parts...), ref.floor(scope))
}

// A walk to a place. Once the tree settles, a step reads through a path to what it names, once each under the same
// results, and through a `match` to its results, where what the `match` chooses by goes to `passed`.
type cycleWalk struct {
	g      *cycleGraph
	open   cycleOpen
	seen   map[*RefVal]map[string]bool
	passed []cycleTerm
	count  int
}

func (w *cycleWalk) termsAt(path []string, took []cycleTook) []cycleTerm {
	at := []cycleTerm{{w.g.root, took}}
	for _, step := range path {
		next, spreads := []cycleTerm{}, []cycleTerm{}
		for _, t := range at {
			for _, u := range w.bags(t) {
				switch n := u.v.(type) {
				case *MapVal:
					if m, ok := n.peg[step]; ok {
						next = append(next, cycleTerm{m, u.took})
					}
					spreads = cycleSpread(n.spread, u.took, spreads)
				case *ListVal:
					if indexStepRe.MatchString(step) {
						if i, err := strconv.Atoi(step); nil == err && i < len(n.peg) {
							next = append(next, cycleTerm{n.peg[i], u.took})
						}
					}
					spreads = cycleSpread(n.spread, u.took, spreads)
				}
			}
		}
		// A spread that is a path or a name meets each member there is (ruling 146). A settled tree's members hold it.
		if nil == w.open && 0 < len(next) {
			next = append(next, spreads...)
		}
		at = next
	}
	return at
}

func cycleSpread(spread Val, took []cycleTook, out []cycleTerm) []cycleTerm {
	if r, ok := spread.(*RefVal); ok {
		return append(out, cycleTerm{r, took})
	}
	return out
}

func (w *cycleWalk) bags(t cycleTerm) []cycleTerm {
	out := []cycleTerm{}
	for _, u := range w.unwrap(t) {
		ref, isRef := u.v.(*RefVal)
		if nil == w.open || !isRef || !w.follows(ref, u.took) {
			out = append(out, u)
			continue
		}
		if to, ok := cycleTarget(ref, true); ok {
			for _, t := range w.termsAt(to, u.took) {
				out = append(out, w.bags(t)...)
			}
		}
	}
	return out
}

func (w *cycleWalk) follows(ref *RefVal, took []cycleTook) bool {
	under := fmt.Sprint(took)
	if w.seen[ref][under] {
		return false
	}
	if nil == w.seen[ref] {
		w.seen[ref] = map[string]bool{}
	}
	w.seen[ref][under] = true
	w.count++
	w.g.spent = w.g.spent || (nil != w.g.by && cycleLimit < w.count)
	return !w.g.spent
}

func (w *cycleWalk) unwrap(t cycleTerm) []cycleTerm {
	kids, joins := []cycleTerm{}, false
	switch n := t.v.(type) {
	case *ConjunctVal:
		joins = true
		for _, k := range n.peg {
			kids = append(kids, cycleTerm{k, t.took})
		}
	case *FuncVal:
		if cycleRiders[n.name] && 0 < len(n.peg) {
			kids, joins = []cycleTerm{{n.peg[0], t.took}}, true
		} else if opened := w.opens(n); nil != opened {
			kids, joins = w.g.taken(n, t.took, opened), true
			for _, c := range opened.choice {
				if !opened.own {
					w.passed = append(w.passed, cycleTerm{c, t.took})
				}
			}
		}
	}
	if !joins {
		return []cycleTerm{t}
	}
	out := []cycleTerm{}
	for _, k := range kids {
		out = append(out, w.unwrap(k)...)
	}
	return out
}

func (w *cycleWalk) opens(f *FuncVal) *cycleOpened {
	if nil == w.open {
		return nil
	}
	return w.open(f)
}

// The results a `match` stands for, each told as its choice's where the data still makes the choice.
func (g *cycleGraph) taken(f *FuncVal, took []cycleTook, opened *cycleOpened) []cycleTerm {
	out := []cycleTerm{}
	for at, r := range opened.results {
		if nil == g.by || 0 == len(opened.choice) {
			out = append(out, cycleTerm{r, took})
		} else {
			out = append(out, cycleTake(took, g.by(f), at, r)...)
		}
	}
	return out
}

// A result as its choice's, or none where the way to it took another of them.
func cycleTake(took []cycleTook, by, at int, v Val) []cycleTerm {
	for _, t := range took {
		if by == t.by {
			if at == t.at {
				return []cycleTerm{{v, took}}
			}
			return nil
		}
	}
	took = append(slices.Clone(took), cycleTook{by, at})
	slices.SortFunc(took, func(a, b cycleTook) int { return a.by - b.by })
	return []cycleTerm{{v, took}}
}

// The places a term reads with no key and no element between, where `placed` says a relative path in it still stands
// where it is written. Only a trial's count and branches are read, so `contains` keeps its member term and `rest` all
// but a cover's `if`, as the definition reads them.
func (g *cycleGraph) unguarded(t cycleTerm, placed, source bool, out []cycleEdge) []cycleEdge {
	var kids, choice []Val
	call := true
	f, _ := t.v.(*FuncVal)
	switch n := t.v.(type) {
	case *RefVal:
		if to, ok := cycleTarget(n, placed); ok {
			out = append(out, cycleEdge{n, to, t.took})
		}
		return out
	case *ConstraintVal:
		kids = cycleTrialArgs(n)
	case *FuncVal:
		if opened := (&cycleWalk{open: g.open}).opens(n); nil != opened {
			for _, c := range opened.choice {
				out = g.unguarded(cycleTerm{c, t.took}, placed && !opened.own, source, out)
			}
			for _, r := range g.taken(n, t.took, opened) {
				out = g.unguarded(r, placed, source, out)
			}
			return out
		}
		kids = cycleCallArgs(n, source)
		if "match" == n.name {
			choice, _ = matchParts(n.peg)
		}
	default:
		kids, call = cycleJoined(t.v), false
	}
	for i, k := range kids {
		if nil != k {
			terms := []cycleTerm{{k, t.took}}
			if nil != g.by && nil != f && "match" == f.name && !slices.Contains(choice, k) {
				terms = cycleTake(t.took, g.by(f), i, k)
			}
			here := placed && (!call || (nil != g.open && !landsElsewhere(t.v, i)))
			for _, term := range terms {
				out = g.unguarded(term, here, source, out)
			}
		}
	}
	return out
}

// Which result a `match` in a source takes is evaluation's to say, so there the check reads its subject alone.
func cycleCallArgs(f *FuncVal, source bool) []Val {
	switch {
	case "path" == f.name:
		return nil
	case source && "match" == f.name:
		return f.peg[:min(1, len(f.peg))]
	}
	return f.peg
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

// Every place the document writes, in the order it writes them. An `idle` one holds a literal, a map or a list, so it
// reads nothing, unless it's a member of a place in `spread`, where a path spread over the members meets it.
type cyclePlaces struct {
	all    [][]string
	idle   []bool
	spread map[string]bool
}

func (p *cyclePlaces) write(v Val, path []string, open cycleOpen) {
	w := &cycleWalk{g: &cycleGraph{}, open: open}
	for _, u := range w.unwrap(cycleTerm{v: v}) {
		var spread Val
		switch n := u.v.(type) {
		case *MapVal:
			spread = n.spread
			for _, k := range n.keys {
				p.member(n.peg[k], append(cp(path), k), open)
			}
		case *ListVal:
			spread = n.spread
			for i, e := range n.peg {
				p.member(e, append(cp(path), strconv.Itoa(i)), open)
			}
		}
		if _, ok := spread.(*RefVal); ok {
			p.spread[strings.Join(path, "\x00")] = true
		}
	}
}

func (p *cyclePlaces) member(v Val, at []string, open cycleOpen) {
	idle := false
	switch v.(type) {
	case *MapVal, *ListVal, *ScalarVal:
		idle = true
	}
	p.all, p.idle = append(p.all, at), append(p.idle, idle)
	p.write(v, at, open)
}
