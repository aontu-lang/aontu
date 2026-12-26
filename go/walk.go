/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"sort"
	"strings"
)

func walkVals(v Val, visit func(Val) bool, seen map[Val]bool) {
	if v == nil || seen[v] {
		return
	}
	seen[v] = true

	if !visit(v) {
		return
	}

	switch n := v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			walkVals(n.peg[k], visit, seen)
		}
		if n.spread != nil {
			walkVals(n.spread, visit, seen)
		}
	case *ListVal:
		for _, e := range n.peg {
			walkVals(e, visit, seen)
		}
		if n.spread != nil {
			walkVals(n.spread, visit, seen)
		}
	case *ConjunctVal:
		for _, t := range n.peg {
			walkVals(t, visit, seen)
		}
	case *DisjunctVal:
		for _, t := range n.peg {
			walkVals(t, visit, seen)
		}
	case *PrefVal:
		walkVals(n.peg, visit, seen)
		walkVals(n.superpeg, visit, seen)
	case *PlusOpVal:
		for _, t := range n.peg {
			walkVals(t, visit, seen)
		}
	case *FuncVal:
		for _, a := range n.peg {
			walkVals(a, visit, seen)
		}
	case *ExpectVal:
		walkVals(n.peg, visit, seen)
	case *NilVal:
		walkVals(n.primary, visit, seen)
		walkVals(n.secondary, visit, seen)
	case *ConstraintVal:
		// A pending atom's arguments are its peg in TypeScript
		// (`new ConstraintVal({peg: args})`), so the generic walk there
		// reaches them and this one must too. The musts and the folded
		// bounds are NOT peg entries in either port.
		if n.pending != nil {
			for _, a := range n.pending.args {
				walkVals(a, visit, seen)
			}
		}
		// The value a `must` checks against is off-peg too, and it is
		// the operand a failed check reports.
		for _, m := range n.musts {
			walkVals(m.v, visit, seen)
		}
		for _, b := range n.settledTrials() {
			walkVals(b, visit, seen)
		}
	}
}

func stampURL(v Val, url string) map[string]bool {
	urls := map[string]bool{url: true}
	seen := map[Val]bool{}
	var stamp func(Val) bool
	stamp = func(n Val) bool {
		if "" == n.srcurl() {
			n.setSrcurl(url)
		}
		urls[n.srcurl()] = true
		for _, w := range unwalked(n) {
			walkVals(w, stamp, seen)
		}
		return true
	}
	walkVals(v, stamp, seen)
	return urls
}

// unwalked is what a value holds as written that walkVals passes by:
// a variable in a path, a call's arguments before a refusal, and a
// custom expression's refused value.
func unwalked(v Val) []Val {
	switch n := v.(type) {
	case *RefVal:
		var vars []Val
		for _, p := range n.peg {
			if vv, ok := p.(*VarVal); ok {
				vars = append(vars, vv)
			}
		}
		return vars
	case *ConstraintVal:
		return n.asWritten
	case *ScalarVal:
		if nil != n.refusedIn {
			return []Val{n.refusedIn.nil}
		}
	case *NilVal:
		if nil != n.refusedCall {
			return []Val{n.refusedCall}
		}
	}
	return nil
}

func trialSchemas(c *ConstraintVal) []Val {
	if nil != c.pending && "nof" == c.pending.atom {
		return c.pending.args[1:]
	}
	if nil != c.pending && ("when" == c.pending.atom || "rest" == c.pending.atom) {
		return c.pending.args
	}
	if nil != c.pending && "contains" == c.pending.atom {
		return c.pending.args[:1]
	}
	return c.settledTrials()
}

// The elided values a declaration wrote, read as vet reads a schema:
// through its maps and lists, in key order.
func elisionsIn(v Val, key string) []*NilVal {
	var members []Val
	switch n := v.(type) {
	case *NilVal:
		if "elided_value" == n.why && key == n.declaredAt {
			return []*NilVal{n}
		}
		return nil
	case *MapVal:
		keys := append([]string(nil), n.keys...)
		sort.Strings(keys)
		for _, k := range keys {
			members = append(members, n.peg[k])
		}
	case *ListVal:
		members = n.peg
	}
	var out []*NilVal
	for _, m := range members {
		out = append(out, elisionsIn(m, key)...)
	}
	return out
}

// A declaration that lands under a key takes its elisions with it.
func landElisions(v Val, from, to string) {
	walkVals(v, func(n Val) bool {
		if nv, ok := n.(*NilVal); ok && from == nv.declaredAt {
			nv.declaredAt = to
		}
		return true
	}, map[Val]bool{})
}

func collectNils(v Val, out *[]*NilVal, seen map[Val]bool) {
	walked := map[Val]bool{}
	walkVals(v, func(n Val) bool {
		switch t := n.(type) {
		case *NilVal:
			*out = append(*out, t)
			seen[n] = true
			return false
		// A spread template is not an instance value: generation never
		// emits it, and each child it applies to carries its own copy.
		case *MapVal:
			if t.spread != nil {
				walked[t.spread] = true
			}
			// A written nil under an optional key nobody supplied is no
			// finding.
			for _, k := range t.optional {
				if nv, isNil := t.peg[k].(*NilVal); isNil && "literal_nil" == nv.why {
					walked[nv] = true
				}
			}
		case *ListVal:
			if t.spread != nil {
				walked[t.spread] = true
			}
		// An empty override space leaves its preference standing: no finding.
		case *PrefVal:
			if t.superpeg != nil {
				walked[t.superpeg] = true
			}
		// A trial schema is no instance value, and a nil one admits nothing.
		case *ConstraintVal:
			for _, b := range trialSchemas(t) {
				walked[b] = true
			}
		// A pending match's arms are what it returns where one is chosen,
		// and a nil arm is a choice, not yet a value.
		case *FuncVal:
			if "match" == t.name {
				for _, arm := range t.peg[1:] {
					walked[arm] = true
				}
			}
		}
		return true
	}, walked)
}

// Every value the parser refused, at the path it is written at, and of several
// the least: a template's members stand under `&`, a call's arguments where
// the call does. The walk keeps its own stack, as a document may nest deeper
// than the host's.
func refusedIn(root Val) *refusedAt {
	var least *refusedAt
	seen := map[Val]bool{}
	stack := []callStep{{root, nil, false}}
	for 0 < len(stack) {
		top := stack[len(stack)-1]
		stack = stack[:len(stack)-1]
		v, path := top.v, top.path
		if nil == v || seen[v] {
			continue
		}
		seen[v] = true
		step := func(k string) []string {
			return append(path[:len(path):len(path)], k)
		}
		take := func(n *NilVal, at []string) {
			if "literal_nil" != n.why && (nil == least ||
				strings.Join(at, "\x00") < strings.Join(least.path, "\x00")) {
				least = &refusedAt{n, at}
			}
		}
		switch n := v.(type) {
		case *NilVal:
			take(n, path)
		case *ScalarVal:
			if nil != n.refusedIn {
				take(n.refusedIn.nil, append(path[:len(path):len(path)], n.refusedIn.path...))
			}
		case *MapVal:
			for _, k := range n.keys {
				stack = append(stack, callStep{n.peg[k], step(aliasPathSegment(k)), false})
			}
			stack = append(stack, callStep{n.spread, step("&"), false})
		case *ListVal:
			for i, e := range n.peg {
				stack = append(stack, callStep{e, step(itoa(i)), false})
			}
			stack = append(stack, callStep{n.spread, step("&"), false})
		case *ConstraintVal:
			if n.refusedArg {
				take(n.refuse(nil).(*NilVal), path)
			}
		default:
			for _, c := range partsOf(v) {
				stack = append(stack, callStep{c, path, false})
			}
		}
	}
	return least
}

// What generation never reaches is refused all the same: first what vet
// refuses a schema for, then any value the parser refused.
func unreached(v Val, refused *refusedAt) *NilVal {
	held := nilWithin(v, "")
	if nil == held && nil != refused {
		refused.nil.path = refused.path
		return refused.nil
	}
	return held
}

// The parse refusal vet would report inside v, the least by path where
// there are several, so both ports raise the same one.
func parseNilIn(v Val) *NilVal {
	var nils []*NilVal
	collectNils(v, &nils, map[Val]bool{})
	var first *NilVal
	for _, n := range nils {
		if "parse" == n.Class() && (nil == first ||
			strings.Join(n.pathSegments(), "\x00") <
				strings.Join(first.pathSegments(), "\x00")) {
			first = n
		}
	}
	return first
}
