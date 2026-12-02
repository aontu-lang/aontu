/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"sort"
	"strings"
)

// Edge is one checked link. Mirrors Edge in ts/src/graph.ts.
type Edge struct {
	From string `json:"from"`
	Key  string `json:"key"`
	To   string `json:"to"`
	// At is where the link is, as a `$.dotted.path`.
	At     string `json:"at"`
	Hidden bool   `json:"hidden,omitempty"`
}

type Graph struct {
	Edges []Edge `json:"edges"`
}

// relDecl is what the graph atoms met at one key name declare (RelDecl in ts/src/graph.ts).
type relDecl struct {
	acyclic  bool
	inverses map[string]bool
}

func graphPath(path []string) string {
	if 0 == len(path) {
		return "$"
	}
	return "$." + strings.Join(path, ".")
}

func cutEdge(at []string) (string, string) {
	i := len(at) - 1
	for ; 0 <= i && allDigits(at[i]); i-- {
	}
	if 0 > i {
		return graphPath(nil), ""
	}
	return graphPath(at[:i]), at[i]
}

// pickedArms are the arms generation writes: the preference of the lowest rank, or every arm, which it writes only alike.
func pickedArms(arms []Val) []Val {
	var best *PrefVal
	for _, m := range arms {
		if p, ok := m.(*PrefVal); ok && (nil == best || p.rank < best.rank) {
			best = p
		}
	}
	if nil == best {
		return arms
	}
	return []Val{best}
}

func graphWalk(root Val) ([]Edge, map[string]*relDecl, map[string]Val) {
	edges := []Edge{}
	written := map[Edge]bool{}
	decls := map[string]*relDecl{}
	sites := map[string]Val{}
	ancestors := map[Val]bool{}

	// ONE WALK for every verb: a disjunction reads as its default (ruling 94),
	// or as every arm where none is preferred (rulings 95 and 102).
	var visit func(node Val, path []string, hidden bool, under []string)
	visit = func(node Val, path []string, hidden bool, under []string) {
		if nil == node || ancestors[node] {
			return
		}

		hidden = hidden || node.markedHide()

		// A graph atom declares where it is met, as a link is an edge.
		if d := node.declRec(); nil != d &&
			0 < len(path) && predicateNameOK(path[len(path)-1]) {
			name := path[len(path)-1]
			rd := decls[name]
			if nil == rd {
				rd = &relDecl{inverses: map[string]bool{}}
				decls[name] = rd
			}
			rd.acyclic = rd.acyclic || d.acyclic
			for _, k := range d.inverses {
				rd.inverses[k] = true
			}
		}

		if link := node.linkAddr(); "" != link {
			from, key := cutEdge(path)
			if !node.linkInfo().root && nil != under {
				from, key = graphPath(under[:len(under)-1]), under[len(under)-1]
			}
			edge := Edge{From: from, Key: key, To: link, At: graphPath(path), Hidden: hidden}
			// An edge that arms write alike at one position is one fact.
			if !written[edge] {
				written[edge] = true
				edges = append(edges, edge)
				if _, held := sites[edge.At]; !held {
					sites[edge.At] = node
				}
			}
		}

		// The field a `relate()` was written at names the relation of the
		// links below it, which is what canon writes, so the two agree.
		switch node.(type) {
		case *MapVal, *ListVal:
			if node.linkInfo().root {
				under = nil
				if 0 < len(path) && predicateNameOK(path[len(path)-1]) {
					under = path
				}
			}
		}

		switch n := node.(type) {
		// An unresolved conjunction holds its terms at the SAME
		// position; every link among them is written there, and is an
		// edge.
		case *ConjunctVal:
			ancestors[node] = true
			for _, t := range n.peg {
				visit(t, path, hidden, under)
			}
			delete(ancestors, node)
		case *DisjunctVal:
			ancestors[node] = true
			for _, arm := range pickedArms(n.peg) {
				visit(arm, path, hidden, under)
			}
			delete(ancestors, node)
		case *PrefVal:
			ancestors[node] = true
			visit(n.peg, path, hidden, under)
			delete(ancestors, node)
		case *MapVal:
			ancestors[node] = true
			for _, k := range n.keys {
				visit(n.peg[k], append(cp(path), k), hidden, under)
			}
			delete(ancestors, node)
		case *ListVal:
			ancestors[node] = true
			for i, e := range n.peg {
				visit(e, append(cp(path), itoa(i)), hidden, under)
			}
			delete(ancestors, node)
		}
	}

	visit(root, nil, false, nil)
	// Stable, since arms can write at one position and TypeScript keeps their order.
	sort.SliceStable(edges, func(i, j int) bool { return edges[i].At < edges[j].At })
	return edges, decls, sites
}

// writtenOf reads what generation writes, a default's edges and atoms among them, with the value each edge is written at.
func writtenOf(root Val) (Graph, map[string]*relDecl, map[string]Val) {
	edges, decls, sites := graphWalk(root)
	return Graph{Edges: edges}, decls, sites
}

func GraphOf(root Val) Graph {
	edges, _, _ := graphWalk(root)
	return Graph{Edges: edges}
}

// declsOf reads every graph atom the finished value holds, by the key it is met at.
func declsOf(root Val) map[string]*relDecl {
	_, decls, _ := graphWalk(root)
	return decls
}
