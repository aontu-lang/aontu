/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"regexp"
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

type cycleEdge struct {
	ref *RefVal
	to  []string
}

type cycleFrame struct {
	id    string
	path  []string
	edges []cycleEdge
	at    int
	ref   *RefVal
}

// What a `match` still to be made stands for: the results it could take, and what it chooses by. Where that reads the
// place it stands at (`own`), the data supplies it.
type cycleOpened struct {
	results, choice []Val
	own             bool
}

type cycleOpen func(Val) *cycleOpened

type cycleGraph struct {
	roots   []*MapVal
	reads   map[string][]cycleEdge
	readers map[string][][]string
	beneath map[string][][]string
	led     map[string]map[string]bool
	open    cycleOpen
}

// THE ALIAS-CYCLE RULE (decisions 1, 2 and 7 of sketch/DEFINITION.0.md
// section 7): a name or a path that reaches itself with no key and no
// element between has no finite derivation, so it is refused before
// evaluation instead of by a budget. A name is a path from the root, so
// one graph holds both, and a step into a member is the guard.
func aliasCycle(ctx *Ctx, root Val) *NilVal {
	roots := cycleRootMaps(root)
	starts := cyclePositions(cycleRootTerms(roots), nil, nil, nil)
	if found := cycleIn(cycleGraphOf(roots, starts, nil), starts); nil != found {
		n := makeNilErr(ctx, "path_cycle", found.ref, nil)
		n.path = found.path
		return n
	}
	return nil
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
	roots := cycleRootMaps(res)
	starts := cyclePositions(cycleRootTerms(roots), nil, nil, open)
	g := cycleGraphOf(roots, starts, open)
	if waits {
		if found := cycleIn(g, starts); nil != found {
			n := makeNilErr(ctx, "path_cycle", found.ref, nil)
			n.path = found.path
		}
	}
}

func cycleRootTerms(roots []*MapVal) []Val {
	terms := make([]Val, 0, len(roots))
	for _, m := range roots {
		terms = append(terms, m)
	}
	return terms
}

func cycleIn(g *cycleGraph, starts [][]string) *cycleFrame {
	state := map[string]int{}

	// The search keeps its own stack, as the TypeScript port must: a
	// chain of names can run deeper than the host's.
	stack := []*cycleFrame{}
	enter := func(path []string) *cycleFrame {
		id := strings.Join(path, "\x00")
		switch state[id] {
		case 1:
			for _, frame := range stack {
				if frame.id == id {
					return frame
				}
			}
		case 0:
			state[id] = 1
			stack = append(stack, &cycleFrame{id: id, path: path, edges: g.edges(path)})
		}
		return nil
	}

	// A cycle is reported where the document first reaches it, as the
	// engines report one they meet while evaluating.
	for _, start := range starts {
		found := enter(start)
		for nil == found && 0 < len(stack) {
			top := stack[len(stack)-1]
			if top.at < len(top.edges) {
				edge := top.edges[top.at]
				top.at++
				top.ref = edge.ref
				found = enter(edge.to)
			} else {
				state[top.id] = 2
				stack = stack[:len(stack)-1]
			}
		}
		if nil != found {
			return found
		}
	}
	return nil
}

// Each place's reads, the places that read each place, and the places
// read beneath each one, so that a generator's check walks back from
// what lies beneath its place instead of on from each of its sources.
func cycleGraphOf(roots []*MapVal, starts [][]string, open cycleOpen) *cycleGraph {
	g := &cycleGraph{roots, map[string][]cycleEdge{}, map[string][][]string{},
		map[string][][]string{}, map[string]map[string]bool{}, open}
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

// A generator a result holds is no source here: which one the data takes is still to say (ruling 139).
func (g *cycleGraph) edges(path []string) []cycleEdge {
	out := append([]cycleEdge{}, g.read(path)...)
	for _, term := range (&cycleWalk{roots: g.roots}).termsAt(path) {
		for _, source := range cycleSources(term, nil) {
			for _, e := range cycleRefsOf(source, true, g.open) {
				if g.beneathFrom(path, e.to) {
					out = append(out, cycleEdge{e.ref, path})
				}
			}
		}
	}
	return out
}

func (g *cycleGraph) read(path []string) []cycleEdge {
	id := strings.Join(path, "\x00")
	out, ok := g.reads[id]
	if !ok {
		out = []cycleEdge{}
		w := &cycleWalk{roots: g.roots, open: g.open, seen: map[*RefVal]bool{}}
		terms := w.termsAt(path)
		for _, term := range append(terms, w.passed...) {
			out = append(out, cycleRefsOf(term, false, g.open)...)
		}
		g.reads[id] = out
	}
	return out
}

func cycleRefsOf(v Val, source bool, open cycleOpen) []cycleEdge {
	out := []cycleEdge{}
	for _, u := range cycleUnguarded(v, true, source, open, nil) {
		if to, ok := cycleTarget(u.ref, u.placed); ok {
			out = append(out, cycleEdge{u.ref, to})
		}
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

func cycleRootMaps(v Val) []*MapVal {
	switch n := v.(type) {
	case *MapVal:
		return []*MapVal{n}
	case *ConjunctVal:
		out := []*MapVal{}
		for _, t := range n.peg {
			out = append(out, cycleRootMaps(t)...)
		}
		return out
	}
	return nil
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

// A walk to a place. Once the tree settles, a step reads through a path to what it names, once each, and through a
// `match` to its results, where what the `match` chooses by goes to `passed`.
type cycleWalk struct {
	roots  []*MapVal
	open   cycleOpen
	seen   map[*RefVal]bool
	passed []Val
}

func (w *cycleWalk) termsAt(path []string) []Val {
	at := cycleRootTerms(w.roots)
	for _, step := range path {
		next, spreads := []Val{}, []Val{}
		for _, t := range at {
			for _, v := range w.bags(t) {
				switch n := v.(type) {
				case *MapVal:
					if w, ok := n.peg[step]; ok {
						next = append(next, w)
					}
					spreads = cycleSpread(n.spread, spreads)
				case *ListVal:
					if indexStepRe.MatchString(step) {
						if i, err := strconv.Atoi(step); nil == err && i < len(n.peg) {
							next = append(next, n.peg[i])
						}
					}
					spreads = cycleSpread(n.spread, spreads)
				}
			}
		}
		// A spread that is a path or a name meets each member there is (ruling 146).
		if 0 < len(next) {
			next = append(next, spreads...)
		}
		at = next
	}
	return at
}

func cycleSpread(spread Val, out []Val) []Val {
	if r, ok := spread.(*RefVal); ok {
		return append(out, r)
	}
	return out
}

func (w *cycleWalk) bags(v Val) []Val {
	out := []Val{}
	for _, u := range w.unwrap(v) {
		ref, isRef := u.(*RefVal)
		if nil == w.open || !isRef || w.seen[ref] {
			out = append(out, u)
			continue
		}
		w.seen[ref] = true
		if to, ok := cycleTarget(ref, true); ok {
			for _, t := range w.termsAt(to) {
				out = append(out, w.bags(t)...)
			}
		}
	}
	return out
}

func (w *cycleWalk) unwrap(v Val) []Val {
	kids, joins := []Val{}, false
	if nil != w.open {
		if opened := w.open(v); nil != opened {
			kids, joins = opened.results, true
			if !opened.own {
				w.passed = append(w.passed, opened.choice...)
			}
		}
	}
	switch n := v.(type) {
	case *ConjunctVal:
		kids, joins = n.peg, true
	case *FuncVal:
		if cycleRiders[n.name] && 0 < len(n.peg) {
			kids, joins = n.peg[:1], true
		}
	}
	if !joins {
		return []Val{v}
	}
	out := []Val{}
	for _, k := range kids {
		out = append(out, w.unwrap(k)...)
	}
	return out
}

type cycleRef struct {
	ref    *RefVal
	placed bool
}

// The references a term holds with no key and no element between, each
// with whether a relative one still stands where it is written. Only a
// trial's count and branches are read, so `contains` keeps its member
// term and `rest` all but a cover's `if`, as the definition reads them.
func cycleUnguarded(v Val, placed, source bool, open cycleOpen, out []cycleRef) []cycleRef {
	var kids []Val
	call := true
	switch n := v.(type) {
	case *RefVal:
		return append(out, cycleRef{n, placed})
	case *ConstraintVal:
		kids = cycleTrialArgs(n)
	case *FuncVal:
		kids = cycleCallArgs(n, source)
		if nil != open {
			if opened := open(n); nil != opened {
				for _, c := range opened.choice {
					out = cycleUnguarded(c, placed && !opened.own, source, open, out)
				}
				kids, call = opened.results, false
			}
		}
	default:
		kids, call = cycleJoined(v), false
	}
	for i, k := range kids {
		if nil != k {
			here := placed && (!call || (nil != open && !landsElsewhere(v, i)))
			out = cycleUnguarded(k, here, source, open, out)
		}
	}
	return out
}

// Which result a `match` in a source takes is evaluation's to say, so
// there the check reads its subject alone.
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

// Every place the document writes, in the order it writes them.
func cyclePositions(terms []Val, path []string, out [][]string, open cycleOpen) [][]string {
	for _, t := range terms {
		for _, v := range (&cycleWalk{open: open}).unwrap(t) {
			switch n := v.(type) {
			case *MapVal:
				for _, k := range n.keys {
					at := append(append([]string{}, path...), k)
					out = append(out, at)
					out = cyclePositions([]Val{n.peg[k]}, at, out, open)
				}
			case *ListVal:
				for i, e := range n.peg {
					at := append(append([]string{}, path...), strconv.Itoa(i))
					out = append(out, at)
					out = cyclePositions([]Val{e}, at, out, open)
				}
			}
		}
	}
	return out
}
