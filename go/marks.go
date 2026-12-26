/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import "slices"

// propagateMarks copies type/hide marks from one Val to another (mirrors
// propagateMarks in ts/src/utility.ts).
func propagateMarks(from, to Val) {
	if from.markedType() {
		to.setMarkType(true)
	}
	if from.markedHide() {
		to.setMarkHide(true)
	}
}

// markOn gives a meet the marks of both its sides (ruling 38), any's
// included, a top taking them on a fresh top as rideOn gives the riders.
func markOn(out, a, b Val) Val {
	mt := (nil != a && a.markedType()) || (nil != b && b.markedType())
	mh := (nil != a && a.markedHide()) || (nil != b && b.markedHide())
	if (!mt || out.markedType()) && (!mh || out.markedHide()) {
		return out
	}
	if isTop(out) {
		out = clonePath(out, out.vpath())
	}
	if mt {
		out.setMarkType(true)
	}
	if mh {
		out.setMarkHide(true)
	}
	return out
}

// Every member a template reaches shares it, so it meets another as a copy.
func templateCopy(t Val) Val {
	u := unmarkedTemplate(t)
	return clonePath(u, u.vpath())
}

// leadsOut: whether a path leads out of a template, its own or one in what it names, and so is read from each
// member's place.
func leadsOut(root, tmpl Val, named map[Val]bool, depth int) bool {
	out := false
	walkVals(tmpl, func(t Val) bool {
		if out {
			return false
		}
		kids := []Val{}
		switch n := t.(type) {
		case *RefVal:
			if n.absolute {
				var at Val
				if to := n.plainRefPath(); nil != to {
					at = childAt(root, to)
				}
				out = nil == at
				if !out && !named[at] {
					named[at] = true
					out = leadsOut(root, at, named, 0)
				}
				return !out
			}
			level := depth - 1
			out = 0 > level || slices.ContainsFunc(n.peg, func(step any) bool {
				if "." == step {
					level--
				} else {
					level++
				}
				return 0 > level
			})
			return !out
		case *MapVal:
			out = leadsOut(root, n.spread, named, 0)
			for _, k := range n.keys {
				kids = append(kids, n.peg[k])
			}
		case *ListVal:
			out = leadsOut(root, n.spread, named, 0)
			kids = n.peg
		default:
			return true
		}
		out = out || slices.ContainsFunc(kids, func(kid Val) bool { return leadsOut(root, kid, named, depth+1) })
		return false
	}, map[Val]bool{})
	return out
}

// meetTemplates is one template of two, but where a path leads out of either: there both stand, and each member
// reads them. However late they meet, each member makes a template's calls.
// lentAny: a default's parent type holds any for a call, which a close() around it seals.
func lentAny(t Val) bool {
	f, ok := t.(*FuncVal)
	return ok && f.lent && isTop(f.peg[0])
}

func metBy(peer Val, k string, sid Val) bool {
	pm, ok := peer.(*MapVal)
	return ok && nil != pm.peg[k] && sprOf(pm.peg[k]) == sid
}

// oneTemplate is a template still to be read that meets itself sealed: the sealed one, for met as two every level below meets both.
func oneTemplate(a, b Val) Val {
	if lentAny(a) {
		return b
	}
	if lentAny(b) {
		return a
	}
	f, ok := a.(*FuncVal)
	if !ok || !f.lent {
		f, ok = b.(*FuncVal)
	}
	if !ok || !f.lent || originID(a) != originID(b) || isBag(a) || isBag(b) {
		return nil
	}
	spreadID(f)
	out := clonePath(f, f.path).(*FuncVal)
	out.joined = true
	return out
}

func meetTemplates(ctx *Ctx, a, b Val) Val {
	if one := oneTemplate(a, b); nil != one {
		return one
	}
	own, met := templateCopy(a), templateCopy(b)
	if !leadsOut(ctx.root, own, map[Val]bool{}, 0) && !leadsOut(ctx.root, met, map[Val]bool{}, 0) {
		return ctx.setTmpl(func() Val { return unite(ctx, own, met) })
	}
	terms := func(t Val) []Val {
		if c, ok := t.(*ConjunctVal); ok {
			return c.peg
		}
		return []Val{t}
	}
	all, known := terms(own), map[string]bool{}
	for _, t := range all {
		known[templateKey(t)] = true
	}
	had := len(all)
	for _, t := range terms(met) {
		if !known[templateKey(t)] {
			all = append(all, t)
		}
	}
	if had == len(all) {
		return a
	}
	out := newConjunct(all)
	out.path = cp(a.vpath())
	return out
}

// unmarkedTemplate strips the marks around a spread's template (ruling
// 39), through a meet and the other riders, caching what it rebuilds
// since members record their template by identity.
func unmarkedTemplate(t Val) Val {
	fv, isFunc := t.(*FuncVal)
	if isFunc && (fv.name == "hide" || fv.name == "type") && len(fv.peg) > 0 {
		return unmarkedTemplate(fv.peg[0])
	}
	if isFunc && (riderFuncs[fv.name] || fv.name == "ident" || fv.arrives) && len(fv.peg) > 0 {
		if fv.unmarked != nil {
			return fv.unmarked
		}
		inner := unmarkedTemplate(fv.peg[0])
		if inner == fv.peg[0] {
			return fv
		}
		nf := *fv
		nf.sid = spreadID(fv)
		nf.peg = append([]Val{inner}, fv.peg[1:]...)
		fv.unmarked = &nf
		return fv.unmarked
	}
	cj, ok := t.(*ConjunctVal)
	if !ok {
		return t
	}
	if cj.unmarked != nil {
		return cj.unmarked
	}
	terms := make([]Val, len(cj.peg))
	changed := false
	for i, p := range cj.peg {
		terms[i] = unmarkedTemplate(p)
		changed = changed || terms[i] != p
	}
	if !changed {
		return cj
	}
	unmarked := newConjunct(terms)
	unmarked.sid = spreadID(cj)
	cj.unmarked = unmarked
	return unmarked
}

// setMarks marks a Val and what it holds, but not a default's own value,
// which an export writes as the definition gives it.
func setMarks(v Val, typ, hide bool) {
	walkMarked(v, false, func(n Val) {
		if typ {
			n.setMarkType(true)
		}
		if hide {
			n.setMarkHide(true)
		}
	})
}

// clearMarks lifts the marks of a Val and of all it holds, a default's
// own value included.
func clearMarks(v Val, typ, hide bool) {
	walkMarkVals(v, func(n Val) {
		// A marked call is left unmade, and stamped done; its copy has it to make.
		if fv, ok := n.(*FuncVal); ok && DONE == fv.dc {
			fv.dc = 0
		}
		if typ {
			n.setMarkType(false)
		}
		if hide {
			n.setMarkHide(false)
		}
	})
}

func walkMarkVals(v Val, fn func(Val)) {
	walkMarked(v, true, fn)
}

func walkMarked(v Val, prefs bool, fn func(Val)) {
	fn(v)
	switch n := v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			walkMarked(n.peg[k], prefs, fn)
		}
	case *ListVal:
		for _, e := range n.peg {
			walkMarked(e, prefs, fn)
		}
	case *ConjunctVal:
		for _, t := range n.peg {
			walkMarked(t, prefs, fn)
		}
	case *DisjunctVal:
		for _, t := range n.peg {
			walkMarked(t, prefs, fn)
		}
	case *PrefVal:
		if prefs {
			walkMarked(n.peg, prefs, fn)
		}
	case *FuncVal:
		for _, a := range n.peg {
			walkMarked(a, prefs, fn)
		}
	case *PlusOpVal:
		for _, a := range n.peg {
			walkMarked(a, prefs, fn)
		}
	case *ConstraintVal:
		if prefs && nil != n.pending {
			for _, a := range n.pending.args {
				walkMarked(a, prefs, fn)
			}
		}
	}
}

func hasMark(v Val) bool {
	out := false
	walkMarkVals(v, func(n Val) {
		if n.markedType() || n.markedHide() {
			out = true
		}
	})
	return out
}

func copyMarks(to, from Val) {
	to.setMarkType(from.markedType())
	to.setMarkHide(from.markedHide())
	to.setDeprecRec(from.deprecRec())
	to.setMetaRec(from.metaRec())
	to.setGenRec(from.genRec(), from.genOpts())
	to.setViaRec(from.viaRec())
	to.setThroughRec(from.throughRec())
	to.setIdentRec(from.identRec())
	to.setDeclRec(from.declRec())
	to.setLinkAddr(from.linkAddr())
	to.setLinkInfo(from.linkInfo())
	// THE RENDER RIDERS TRAVEL WITH THE CLONE (P7), for the reason the
	// deprecation record does: a clone of a value read at `$.schema`
	// was read at `$.schema`, and a clone of an emitted piece is still
	// that dispatch's. Both are empty unless the run is instrumented.
	to.setReadAddr(from.readAddr())
	to.setEmitOrig(from.emitOrig())
}
