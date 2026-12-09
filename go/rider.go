/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"sort"
	"strings"
)

// unionRiders is the meet of rider records: each key holds a
// sorted set of distinct values, keyed by `key`, so the meet is
// commutative, idempotent, and never refuses.
func unionRiders[T any](key func(T) string, recs ...map[string][]T) map[string][]T {
	held := false
	sets := map[string]map[string]T{}
	for _, r := range recs {
		if nil == r {
			continue
		}
		held = true
		for k, vs := range r {
			if nil == sets[k] {
				sets[k] = map[string]T{}
			}
			for _, v := range vs {
				if _, has := sets[k][key(v)]; !has {
					sets[k][key(v)] = v
				}
			}
		}
	}
	if !held {
		return nil
	}
	out := map[string][]T{}
	for k, set := range sets {
		ids := make([]string, 0, len(set))
		for id := range set {
			ids = append(ids, id)
		}
		sort.Strings(ids)
		vs := make([]T, len(ids))
		for i, id := range ids {
			vs[i] = set[id]
		}
		out[k] = vs
	}
	return out
}

func sameString(s string) string { return s }

func valCanon(v Val) string { return v.Canon() }

// riderLayers is the records a rider is written as: the first holds each
// key's first value, the second each key's second, so a reparse unions
// them back.
func riderLayers[T any](rec map[string][]T) []map[string]T {
	n := 0
	for _, vs := range rec {
		if n < len(vs) {
			n = len(vs)
		}
	}
	out := make([]map[string]T, n)
	for i := range out {
		out[i] = map[string]T{}
		for k, vs := range rec {
			if i < len(vs) {
				out[i][k] = vs[i]
			}
		}
	}
	return out
}

func layerText[T any](layer map[string]T, text func(T) string) string {
	keys := make([]string, 0, len(layer))
	for k := range layer {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	parts := make([]string, len(keys))
	for i, k := range keys {
		parts[i] = jsonString(k) + ":" + text(layer[k])
	}
	return "{" + strings.Join(parts, ",") + "}"
}

func sameRec(a, b Val) bool {
	ra, rb := a.genRec(), b.genRec()
	return ra == rb || (nil != ra && nil != rb && ra.Canon() == rb.Canon())
}

// declRecord is the graph atoms a value carries: `acyclic()`, and
// `inverse(k)` by name. Mirrors DeclRecord in ts/src/rider.ts.
type declRecord struct {
	acyclic  bool
	inverses []string
}

func unionDecls(recs ...*declRecord) *declRecord {
	var out *declRecord
	lists := [][]string{}
	for _, r := range recs {
		if nil == r {
			continue
		}
		if nil == out {
			out = &declRecord{}
		}
		out.acyclic = out.acyclic || r.acyclic
		lists = append(lists, r.inverses)
	}
	if nil != out {
		out.inverses = unionVia(lists...)
	}
	return out
}

func graphAtomsText(d *declRecord) string {
	parts := []string{}
	if d.acyclic {
		parts = append(parts, "acyclic()")
	}
	for _, k := range d.inverses {
		parts = append(parts, "inverse("+jsonString(k)+")")
	}
	return strings.Join(parts, "&")
}

// riderText wraps a value's rendering in its riders: its graph atoms and
// output record after it, then the deprecation and annotation records,
// each as the call that carries it. An atom met with nothing is its graph
// atoms already.
func riderText(s string, v Val) string {
	if d := v.declRec(); nil != d && !isGraphAtom(v) {
		if dj, ok := v.(*DisjunctVal); ok && 1 < len(dj.peg) {
			s = "(" + s + ")"
		}
		s += "&" + graphAtomsText(d)
	}
	if g := v.genRec(); nil != g {
		call := "gen(" + g.Canon() + ")"
		if isTop(v) {
			s = call
		} else {
			s += "&" + call
		}
	}
	if d := v.deprecRec(); nil != d {
		layers := riderLayers(d)
		if 0 == len(layers) {
			s = "deprecate(" + s + ")"
		}
		for _, l := range layers {
			s = "deprecate(" + s + "," + layerText(l, jsonString) + ")"
		}
	}
	if m := v.metaRec(); nil != m {
		parts := []string{s}
		for _, l := range riderLayers(m) {
			parts = append(parts, layerText(l, valCanon))
		}
		s = "meta(" + strings.Join(parts, ",") + ")"
	}
	return s
}

// CanonRiders is a value's canon inside its own riders, as its holder
// renders it: a container its members, the document its root.
func CanonRiders(v Val) string {
	return riderText(v.Canon(), v)
}

// ride gives the meet's result the union of its operands' riders.
func ride(out, a, b Val) {
	recs := []map[string][]string{out.deprecRec()}
	metas := []map[string][]Val{out.metaRec()}
	idents := []map[string][]Val{out.identRec()}
	decls := []*declRecord{out.declRec()}
	for _, v := range []Val{a, b} {
		if nil != v {
			recs = append(recs, v.deprecRec())
			metas = append(metas, v.metaRec())
			idents = append(idents, v.identRec())
			decls = append(decls, v.declRec())
		}
	}
	if dep := unionRiders(sameString, recs...); nil != dep {
		out.setDeprecRec(dep)
	}
	if decl := unionDecls(decls...); nil != decl {
		out.setDeclRec(decl)
	}
	if ident := unionRiders(valCanon, idents...); nil != ident {
		out.setIdentRec(ident)
	}
	if meta := unionRiders(valCanon, metas...); nil != meta {
		out.setMetaRec(meta)
	}
	if nil != out.viaRec() || (nil != a && nil != a.viaRec()) || (nil != b && nil != b.viaRec()) {
		vias := [][]string{out.viaRec()}
		for _, v := range []Val{a, b} {
			if nil != v {
				vias = append(vias, v.viaRec())
			}
		}
		out.setViaRec(unionVia(vias...))
	}
	if nil != out.throughRec() || (nil != a && nil != a.throughRec()) || (nil != b && nil != b.throughRec()) {
		through := [][]string{out.throughRec()}
		for _, v := range []Val{a, b} {
			if nil != v {
				through = append(through, v.throughRec())
			}
		}
		out.setThroughRec(unionVia(through...))
	}
}

// unionVia: a meet came through every alias either operand did.
func unionVia(lists ...[]string) []string {
	seen := map[string]bool{}
	out := []string{}
	for _, l := range lists {
		for _, k := range l {
			if !seen[k] {
				seen[k] = true
				out = append(out, k)
			}
		}
	}
	sort.Strings(out)
	return out
}

// rideOn gives the meet's riders to its result. A top takes them on a
// fresh top, and only where they add to its own, because an operand
// top may be a value written elsewhere. An output record is unified,
// not joined, so it can refuse the meet.
func rideOn(ctx *Ctx, out, a, b Val) Val {
	if !isTop(out) {
		ride(out, a, b)
		return genOn(ctx, out, a, b)
	}
	if !rides(a) && !rides(b) {
		return out
	}
	t := genOn(ctx, clonePath(out, out.vpath()), a, b)
	if t.Nil() {
		return t
	}
	ride(t, a, b)
	if riderText("", t) == riderText("", out) {
		return out
	}
	return t
}

func rides(v Val) bool {
	return nil != v && (nil != v.deprecRec() || nil != v.metaRec() || nil != v.genRec())
}

// deprecationMessage is the one-line prose for a deprecation record;
// records met on one value read as one, each field's values joined.
func deprecationMessage(rec map[string][]string) string {
	msg := "deprecated"
	if m := strings.Join(rec["msg"], "; "); "" != m {
		msg += ": " + m
	}
	if u, ok := rec["use"]; ok {
		msg += " (use " + strings.Join(u, "; ") + ")"
	}
	if sv, ok := rec["since"]; ok {
		msg += " (since " + strings.Join(sv, "; ") + ")"
	}
	return msg
}

// metaRecord reads a record: a map of concrete data, under any keys; ok
// is false where it is not one. What a key means is for the reader of the
// record to say; the JSON Schema exporter reads its own keys.
func metaRecord(r Val) (map[string][]Val, bool) {
	m, isMap := r.(*MapVal)
	if !isMap || !isData(r) {
		return nil, false
	}
	out := map[string][]Val{}
	for _, k := range m.keys {
		out[k] = []Val{m.peg[k]}
	}
	return out, true
}

// isData reports concrete JSON data: a scalar, or a map or list of them
// with no spread and no optional key.
func isData(v Val) bool {
	switch n := v.(type) {
	case *ScalarVal:
		return true
	case *MapVal:
		if nil != n.spread || 0 < len(n.optional) {
			return false
		}
		for _, k := range n.keys {
			if !isData(n.peg[k]) {
				return false
			}
		}
		return true
	case *ListVal:
		if nil != n.spread {
			return false
		}
		for _, e := range n.peg {
			if !isData(e) {
				return false
			}
		}
		return true
	}
	return false
}

// metaTexts is the text values a value's annotation record holds under
// one key.
func metaTexts(v Val, key string) []string {
	out := []string{}
	for _, t := range v.metaRec()[key] {
		if sv, ok := t.(*ScalarVal); ok {
			if str, ok := sv.peg.(string); ok {
				out = append(out, str)
			}
		}
	}
	return out
}

// identRecord reads a declaration's record: concrete data, any keys.
func identRecord(r Val) (map[string][]Val, bool) {
	m, ok := r.(*MapVal)
	if !ok || !isData(r) {
		return nil, false
	}
	out := map[string][]Val{}
	for _, k := range m.keys {
		out[k] = []Val{m.peg[k]}
	}
	return out, true
}

// undeclared is a copy, which is not the declaration it was taken from
// and so has no identity.
func undeclared(v Val) Val {
	if f, ok := v.(*FuncVal); ok && "ident" == f.name && 0 < len(f.peg) {
		return f.peg[0]
	}
	v.setIdentRec(nil)
	return v
}
