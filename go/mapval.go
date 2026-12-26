/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"slices"
	"sort"
	"strings"
)

// MapVal is a map of string keys to child Vals; canon and generation keep the insertion order.
type MapVal struct {
	base
	keys []string
	peg  map[string]Val
	seals
	// isData: a bag of the data vet meets the schema with, whose keys a bare close()'s seal refuses.
	isData   bool
	spread   Val      // &: spread constraint applied to every key (nil if none)
	optional []string // keys marked optional (a?:1) — dropped if unresolved

	aliasKeys []string

	// THE NAMES THIS FILE PUBLISHES, read at parse time by a destructure,
	// so they do not travel through unify the way aliasKeys does.
	exportKeys []string

	// fileRoot: an included file's root, whose names landNames places.
	fileRoot bool
	// landedKeys: the names a splice brought in from a file; nil where the map is a file's own root.
	landedKeys []string
}

// An `export` answers to the root rule a declaration does.
func (m *MapVal) aliasDeclarationsAreRooted(ctx *Ctx) Val {
	named := declaredName(m.aliasKeys)
	if "" == named && 0 < len(m.exportKeys) {
		named = exportDeclName
	}
	if "" == named || 0 == len(m.path) {
		return nil
	}
	nv := newNil("alias_not_toplevel")
	nv.site.sp, nv.site.url, nv.site.src = m.site.sp, m.site.url, m.site.src
	nv.path = append([]string{}, m.path...)
	nv.path = append(nv.path, named)
	return nv
}

// templateDeclares: a template stands below the root, so a declaration in it is refused there.
func templateDeclares(spread Val, path []string) Val {
	if nil == spread {
		return nil
	}
	t, ok := unmarkedTemplate(spread).(*MapVal)
	if !ok {
		return nil
	}
	named := declaredName(t.aliasKeys)
	if "" == named && 0 < len(t.exportKeys) {
		named = exportDeclName
	} else if "" == named {
		return nil
	}
	nv := newNil("alias_not_toplevel")
	nv.site.sp, nv.site.url, nv.site.src = t.site.sp, t.site.url, t.site.src
	nv.path = append(append([]string{}, path...), named)
	return nv
}

func (m *MapVal) isAliasKey(k string) bool {
	for _, a := range m.aliasKeys {
		if a == k {
			return true
		}
	}
	return false
}

func (m *MapVal) isOptional(k string) bool {
	for _, o := range m.optional {
		if o == k {
			return true
		}
	}
	return false
}

func newMap() *MapVal {
	m := &MapVal{peg: map[string]Val{}}
	m.site.sp = unsited
	return m
}

// set assigns a key, preserving insertion order for new keys.
func (m *MapVal) set(k string, v Val) {
	if _, ok := m.peg[k]; !ok {
		m.keys = append(m.keys, k)
	}
	m.peg[k] = v
}

func (m *MapVal) remove(k string) {
	delete(m.peg, k)
	m.keys = slices.DeleteFunc(m.keys, func(o string) bool { return o == k })
}

func mergeVals(a, b Val) Val {
	if cj, ok := a.(*ConjunctVal); ok {
		cj.peg = append(cj.peg, b)
		return cj
	}
	return newConjunct([]Val{a, b})
}

func (m *MapVal) superior() Val { return top() } //coverage:ignore no caller: superOf lifts a bag child by child

func (m *MapVal) Canon() string {
	var b strings.Builder
	keys := make([]string, 0, len(m.keys))
	for _, k := range m.keys {
		if !m.isAliasKey(k) {
			keys = append(keys, k)
		}
	}
	sort.Strings(keys)
	b.WriteString(relateText(m))
	b.WriteByte('{')
	b.WriteString(spreadText(m.spread, 0 < len(keys), CanonRiders))
	first := true
	for _, k := range keys {
		if !first {
			b.WriteByte(',')
		}
		first = false
		b.WriteString(jsonString(k))
		if m.isOptional(k) {
			b.WriteByte('?')
		}
		b.WriteByte(':')
		// CanonRiders, not Canon: a deprecated field renders back
		// as its `deprecate(x, m)` call, reparseably (G3).
		b.WriteString(CanonRiders(m.peg[k]))
	}
	b.WriteByte('}')
	return b.String()
}

func snapshotRefSpread(cj *RefVal, ctx *Ctx) Val {
	if ctx.snapmap == nil {
		ctx.snapmap = map[string]Val{}
	}
	sk := refSnapKey(cj)
	if snap, ok := ctx.snapmap[sk]; ok {
		return snap
	}
	// snap mode: the pending-mark-wrapper defer in find must not apply
	// here — the snapshot WANTS the pre-resolution structure.
	tgt := cj.find(ctx, true)
	spreadWaits(ctx, cj, nil == tgt)
	// A ref to a type() resolves to its inner template — snapshot that,
	// so a type-wrapped ref spread behaves like a plain-map ref spread.
	if fv, ok := tgt.(*FuncVal); ok && fv.name == "type" && len(fv.peg) > 0 {
		tgt = fv.peg[0]
	}
	if nil != tgt && pendingMarkWrapper(tgt) {
		return nil
	}
	// A relative path back to its own template is a recursion, which each member reads.
	if nil != tgt && cj.isRelative() {
		if back, unsure := leadsBack(ctx, cj, tgt, cj.plainRefPath()); back || unsure {
			return nil
		}
	}
	// Only snapshot a found, path-dependent target; otherwise retry on
	// a later pass.
	if tgt != nil && !tgt.Nil() && hasPathFunc(tgt) {
		snap := clonePath(tgt, cp(cj.path))
		// Clear TYPE marks on the snapshot: a type() template constrains
		// values but must not make the destination type-invisible.
		clearMarks(snap, true, false)
		snap = dropPendingMarkWrappers(snap)
		ctx.snapmap[sk] = snap
		return snap
	}
	return nil
}

func hasPathFunc(v Val) bool {
	switch v.(type) {
	case *MapVal, *ListVal, *FuncVal, *ConjunctVal, *DisjunctVal, *PrefVal,
		*PlusOpVal:
		if pc, ok := v.(pdepVal); ok {
			switch pc.getPdep() {
			case 1:
				return true
			case 2:
				return false
			}
			dep := computePathFunc(v)
			if dep {
				pc.setPdep(1)
			} else {
				pc.setPdep(2)
			}
			return dep
		}
	}
	return computePathFunc(v)
}

func computePathFunc(v Val) bool {
	return pathFuncBy(v, hasPathFunc, func(*RefVal) bool { return true })
}

// pathFuncBy is computePathFunc with its parts read by rec and a
// reference by ref.
func pathFuncBy(v Val, rec func(Val) bool, ref func(*RefVal) bool) bool {
	switch n := v.(type) {
	case *RefVal:
		return ref(n)
	case *FuncVal:
		switch n.name {
		case "key", "index", "path", "move", "super":
			return true
		}
		for _, a := range n.peg {
			if rec(a) {
				return true
			}
		}
	case *MapVal:
		for _, k := range n.keys {
			if rec(n.peg[k]) {
				return true
			}
		}
		if n.spread != nil && rec(n.spread) {
			return true
		}
	case *ConstraintVal:
		if nil != n.pending {
			for _, a := range n.pending.args {
				if rec(a) {
					return true
				}
			}
		}
		for _, m := range n.musts {
			if rec(m.v) {
				return true
			}
		}
		for _, b := range n.settledTrials() {
			if rec(b) {
				return true
			}
		}
		if nil != n.count && rec(n.count) {
			return true
		}
	case *ListVal:
		for _, e := range n.peg {
			if rec(e) {
				return true
			}
		}
		if n.spread != nil && rec(n.spread) {
			return true
		}
	case *PlusOpVal:
		for _, t := range n.peg {
			if rec(t) {
				return true
			}
		}
	case *ConjunctVal:
		for _, t := range n.peg {
			if rec(t) {
				return true
			}
		}
	case *DisjunctVal:
		for _, t := range n.peg {
			if rec(t) {
				return true
			}
		}
	case *PrefVal:
		return rec(n.peg)
	case *ExpectVal:
		return rec(n.peg)
	}
	return false
}

func spreadCloneFor(s Val, path []string, ctx *Ctx) Val {
	if isTop(s) {
		return s
	}
	switch s.(type) {
	case *MapVal, *ListVal:
		// A recursion's level stands at the member it is met at.
		if !hasPathFunc(s) && !holdsRecurse(s) {
			markSpread(s, ctx)
			return s
		}
	}
	out := instanceClone(s, path)
	setPaths(out, clonePlace(path, s.vpath()))
	markSpread(out, ctx)
	return out
}

func markSpread(v Val, ctx *Ctx) {
	markSpreadSeen(v, ctx, map[Val]bool{})
}

func markSpreadSeen(v Val, ctx *Ctx, seen map[Val]bool) {
	if nil == ctx.prov || nil == v || seen[v] {
		return
	}
	seen[v] = true
	v.setFromSpread()
	for _, k := range whyKids(v) {
		markSpreadSeen(k, ctx, seen)
	}
}

func (m *MapVal) Gen(ctx *Ctx) (any, error) {
	if (m.mtype || m.mhide) && !probing(ctx) {
		return nil, nil
	}
	out := map[string]any{}
	keys := append([]string(nil), m.keys...)
	sort.Strings(keys)
	outer := genPlace(ctx)
	stalled := false
	for _, k := range keys {
		at := append(cp(m.path), k)
		child := placeShared(m.peg[k], at)
		// Type and hidden values are excluded from generation (a key
		// whose source was moved away carries the hide mark set by
		// RefVal.find's hide-found handling), and so is a type() or hide()
		// still waiting on its argument, as its mark will leave it (ruling 149).
		if (child.markedType() || child.markedHide() || pendingMarkWrapper(child)) && !probing(ctx) {
			continue
		}
		if m.isAliasKey(k) {
			continue
		}
		optional := m.isOptional(k)

		if stalled {
			if nil != ctx && !optional && genable(child) {
				alsoIncomplete(ctx, child, k, at)
			}
			continue
		}
		if !genable(child) || heldRefuses(child, ctx) {
			if optional {
				continue
			}
			code := "mapval_no_gen"
			if m.closed {
				code = "mapval_required"
			}
			va, vb := child, Val(nil)
			if ev, ok := child.(*ExpectVal); ok {
				code = "mapval_spread_required"
				if ev.parent != nil {
					// place() copies the parent's whole site, url (the clone
					// mark) too, which gates the operand order as in TS.
					nb := newNil("")
					nb.site.sp = ev.parent.pos()
					nb.site.spu = ev.parent.posu()
					nb.site.url = ev.parent.srcurl()
					nb.site.src = ev.parent.srctext()
					vb = nb
				}
				va = ev.peg
			}
			details := map[string]string{"key": k}
			n := makeNilErrFull(ctx, code, va, vb, "", details)
			n.path = append(cp(m.path), k)
			stalled = true
			continue
		}

		// An optional child generates in an isolated collect context so
		// inner failures drop parts of the subtree rather than raising.
		gctx := ctx
		if optional && ctx != nil {
			ctx.trialsOf()
			c2 := *ctx
			c2.err = nil
			c2.collect = true
			c2.dropped = false
			gctx = &c2
		}

		cv, err := genAt(child, gctx, k, at)
		// An optional key drops what does not resolve, never a refusal
		// the parser made: the one vet reports there is raised instead.
		if gctx != ctx && (nil != err || 0 < len(gctx.err) || gctx.dropped) {
			if n := parseNilIn(child); nil != n {
				if ctx.collect {
					ctx.adderr(n)
					continue
				}
				_, perr := n.Gen(ctx)
				return nil, perr
			}
		}
		if err != nil {
			// An optional key that does not resolve is dropped, not an error.
			if optional {
				continue
			}
			if ctx != nil && ctx.collect {
				ctx.dropped = true
				continue
			}
			return nil, err
		}
		// A JSON null child survives even when optional; other nils and optional empties contribute nothing.
		if cv == nil && (wroteNull(gctx) || gensNullAt(ctx, child, k)) {
			out[k] = nil
			continue
		}
		if optional && (cv == nil || isEmptyGen(cv)) {
			continue
		}
		// A nil from a child that doesn't stand for JSON null (a pref
		// of top, a silent leaf) contributes nothing.
		if cv == nil {
			continue
		}
		out[k] = cv
	}
	if nil != ctx {
		ctx.at = outer
	}
	if genWrites(ctx, m.genopts) {
		return genWriteMap(ctx, m, out)
	}
	return out, nil
}

// Past a member that can't generate, the rest still say what else is incomplete.
func alsoIncomplete(ctx *Ctx, child Val, key any, at []string) {
	ctx.trialsOf()
	c2 := *ctx
	c2.err = nil
	c2.collect = true
	genAt(child, &c2, key, at)
	for _, e := range c2.err {
		if "incomplete" == codeClass(e.why) {
			ctx.adderr(e)
		}
	}
}

func withoutKey(keys []string, k string) []string {
	for i, ok := range keys {
		if ok == k {
			return append(keys[:i], keys[i+1:]...)
		}
	}
	return keys
}

// A written nil meets a supplied value as itself, keeping the
// value's site for the finding a key it then leaves unmet makes.
func literalNilMeets(n *NilVal, v Val) bool {
	if d, ok := v.(*DisjunctVal); ok && !slices.ContainsFunc(d.peg, isPref) {
		return false
	}
	return "literal_nil" == n.why && genable(v) && !isTop(v) && !v.Nil()
}

// heldRefuses: a path value whose held residual refuses its address waits, as a kind does.
func heldRefuses(v Val, ctx *Ctx) bool {
	s, ok := v.(*ScalarVal)
	if !ok {
		return false
	}
	n := s.heldRefusal(ctx)
	return nil != n && "trial_budget" != n.why
}

func genable(v Val) bool {
	switch n := v.(type) {
	case *RefVal:
		return !n.stalled()
	case *ScalarVal, *MapVal, *ListVal, *PrefVal,
		*DisjunctVal, *NilVal, *AbsentVal, *GraphAtomVal:
		return true
	}
	if _, _, ok := sizingResidue(v); ok {
		return true
	}
	// The recursive residual carries its own generation refusal
	// (recursion_unexpanded), which names the schema and the site --
	// the bag's generic residue error would bury both.
	return nil != unexpanded(v)
}

func sizingResidue(v Val) (*ConstraintVal, Val, bool) {
	cj, ok := v.(*ConjunctVal)
	if !ok || 2 != len(cj.peg) {
		return nil, nil, false
	}
	a, b := cj.peg[0], cj.peg[1]
	con, isA := a.(*ConstraintVal)
	bag := b
	if !isA {
		if con, ok = b.(*ConstraintVal); !ok {
			return nil, nil, false
		}
		bag = a
	}
	switch bag.(type) {
	case *MapVal, *ListVal:
		return con, bag, true
	}
	return nil, nil, false
}

// gensNull reports whether a child's generated nil means JSON null
// (rather than "nothing to contribute").
func gensNull(ctx *Ctx, v Val) bool {
	switch n := v.(type) {
	case *ScalarVal:
		return n.kind == KindNull && !(genWrites(ctx, n.genopts) &&
			("omit" == n.genopts["empty"] || nil != n.genopts["custom"]))
	case *PrefVal:
		if nil != n.genrec {
			return gensNull(ctx, heldVal(ctx, n))
		}
		return gensNull(ctx, n.peg)
	case *DisjunctVal:
		member, unresolved := n.forGen(ctx)
		if unresolved {
			return false
		}
		return gensNull(ctx, member)
	}
	return false
}

// isEmptyGen reports whether a generated value is an empty map or list.
func isEmptyGen(v any) bool {
	switch n := v.(type) {
	case map[string]any:
		return len(n) == 0
	case []any:
		return len(n) == 0
	}
	return false
}

func (m *MapVal) Unify(peer Val, ctx *Ctx) Val {
	if peer == nil {
		peer = top()
	}
	ctx.holds(m.path, true)
	if nv := m.aliasDeclarationsAreRooted(ctx); nv != nil {
		return nv
	}
	if nv := templateDeclares(m.spread, m.path); nv != nil {
		return nv
	}
	if pc, ok := peer.(*ConstraintVal); ok {
		return pc.Unify(m, ctx)
	}
	// A default tries its value and then its kind at every level, and each would drive the whole map.
	if _, list := peer.(*ListVal); nil != ctx && ctx.trial && (list || isLeaf(peer)) {
		return makeNilErr(ctx, "map", m, peer)
	}
	// A relate() peer drives for the same reason: the relation constraint
	// rewrites this container leaf by leaf (RELATIONS.0.md §3.2).
	if pr, ok := peer.(*RelateVal); ok {
		return pr.Unify(m, ctx)
	}
	// Let the closed side drive, so its key restriction is enforced
	// deterministically (mirrors MapVal.unify).
	if pm, ok := peer.(*MapVal); ok {
		if !m.closed && pm.closed {
			return pm.Unify(m, ctx)
		}
		// Both closed: pick a deterministic driver (fewer keys, then
		// lexicographic key order) so the result is independent of
		// operand order (mirrors ts/src/val/MapVal.ts).
		if m.closed && pm.closed {
			if len(pm.keys) < len(m.keys) ||
				(len(pm.keys) == len(m.keys) &&
					strings.Join(pm.keys, "~") < strings.Join(m.keys, "~")) {
				return pm.Unify(m, ctx)
			}
		}
	}
	// Only the root declares an alias, so a map it meets lands there.
	home := m.path
	if pm, ok := peer.(*MapVal); ok && 0 < len(pm.aliasKeys) {
		home = pm.path
	}
	dbase := ctx.slot
	if dbase == nil {
		dbase = home
	}

	// A map met with its kind is the map met with nothing.
	_, kind := peer.(*MapKindVal)
	alone := kind || isTop(peer)
	var out *MapVal
	if alone {
		out = m
	} else {
		out = newMap()
		if m.copied == peer.copiedBy() {
			out.copied = m.copied
		}
		out.closed = m.closed
		// A member any term holds open stays open, whichever side holds it.
		pm, isMap := peer.(*MapVal)
		out.opened = m.opened || (isMap && pm.opened)
		out.dirSealed = m.dirSealed && (!isMap || !pm.closed || pm.dirSealed)
		out.lent, out.dirUnder, out.openUnder = joinSeals(m, peer)
		out.path = cp(home)
		// The site survives unification, as TS's `out.site = this.site`
		// keeps it, so a unified bag frames at its brace and keeps its mark.
		out.site.sp = m.site.sp
		out.site.spu = m.site.spu
		out.site.url = m.site.url
		out.site.src = m.site.src
		out.spread = m.spread
		out.optional = append([]string{}, m.optional...)
		out.aliasKeys = append([]string{}, m.aliasKeys...)
		out.lk.relates, out.lk.root = m.lk.relates, m.lk.root
	}
	done := true

	// Combine spreads. REQUIRED WINS: a key is optional only
	// where every side that declares it says so.
	if pm, ok := peer.(*MapVal); ok {
		out.lk.relates = joinRelates(out.lk.relates, pm.lk.relates)
		out.lk.root = out.lk.root || pm.lk.root
		if out.spread == nil {
			out.spread = pm.spread
		} else if pm.spread != nil && templateKey(out.spread) != templateKey(pm.spread) {
			out.spread = meetTemplates(ctx, out.spread, pm.spread)
		}
		for _, ak := range pm.aliasKeys {
			if !out.isAliasKey(ak) {
				out.aliasKeys = append(out.aliasKeys, ak)
			}
		}
		for _, k := range pm.keys {
			if pm.isOptional(k) {
				if _, declared := m.peg[k]; !declared && !out.isOptional(k) &&
					(!m.closed || (m.dirSealed && !pm.isData) || pm.isAliasKey(k)) {
					out.optional = append(out.optional, k)
				}
			} else {
				out.optional = withoutKey(out.optional, k)
			}
		}
	}

	var spreadCj Val = top()
	if out.spread != nil {
		spreadCj = unmarkedTemplate(out.spread)
	}

	// Snapshot a path-dependent ref spread to its structural target once
	// (see snapshotRefSpread), so later passes don't capture the
	// source's own resolved key()/path() literals.
	if rv, ok := spreadCj.(*RefVal); ok {
		if snap := snapshotRefSpread(rv, ctx); snap != nil {
			spreadCj = snap
		}
	}

	// A template is numbered once a member meets it, and copies made before that number their own.
	var sid Val
	if pm, ok := peer.(*MapVal); 0 < len(m.keys) || ok && 0 < len(pm.keys) {
		sid = spreadID(spreadCj)
	}
	for _, k := range m.keys {
		child := m.peg[k]
		// Map marks ratchet onto children each pass (the
		// propagateMarks(this, child) in TS MapVal.unify).
		if m.mtype && !child.markedType() {
			child.setMarkType(true)
		}
		if m.mhide && !child.markedHide() {
			child.setMarkHide(true)
		}
		kslot := append(cp(dbase), k)
		var cv Val
		if m.isAliasKey(k) {
			// A DECLARATION IS NOT A CHILD: no template reaches it.
			cv = child
			if DONE != child.Dc() && !ctx.tableNames[k] {
				ctx.slot = kslot
				cv = ctx.setAside(func() Val { return unite(ctx, child, top()) })
			}
			// AN ELIDED VALUE IN A DECLARATION is refused there, used or not.
			for _, e := range elisionsIn(cv, k) {
				ctx.adderr(e)
			}
		} else if !isTop(spreadCj) && sprOf(child) == sid {
			if child.Dc() == DONE {
				cv = child
			} else {
				ctx.slot = kslot
				cv = unite(ctx, child, top())
			}
			setSprOn(cv, sid)
		} else if lentAny(m.spread) && metBy(peer, k, sid) {
			// A default's parent type has no template, and the peer's member met it.
			cv = child
		} else {
			// The template meets a member once it has decided.
			if !isTop(spreadCj) && undecided(child) {
				ctx.slot = kslot
				child = unite(ctx, child, top())
			}
			cv = child
			if isTop(spreadCj) || !(isAbsent(child) || undecided(child)) {
				sc := spreadCloneFor(spreadCj, kslot, ctx)
				ctx.slot = kslot
				cv = unite(ctx, child, sc)
				if !isTop(spreadCj) && !cv.Nil() {
					setSprOn(cv, sid)
				}
			}
		}
		out.set(k, cv)
		if cv.Dc() != DONE {
			done = false
		}
	}

	// The first refused surplus key, kept until every peer key has been
	// unified (see the closed arm below).
	var bad *NilVal

	if pm, ok := peer.(*MapVal); ok {
		out.closed = m.closed || pm.closed
		if pm.Dc() != DONE {
			ctx.slot = dbase
			if upm, uok := unite(ctx, pm, top()).(*MapVal); uok {
				pm = upm
			}
		}
		for _, pk := range pm.keys {
			pc := pm.peg[pk]
			// A DECLARATION IS NOT A FIELD: `close` never counts one. No
			// instance can hold an optional key the closed side does not
			// declare, so it adds nothing rather than refusing.
			if _, allowed := m.peg[pk]; m.closed && !(m.dirSealed && !pm.isData) && !allowed &&
				!pm.isAliasKey(pk) {
				if pm.isOptional(pk) {
					continue
				}
				bad = makeNilErr(ctx, "closed", pc, nil)
			}
			pkslot := append(cp(dbase), pk)
			_, pcIsOp := pc.(*PlusOpVal)
			var uv Val
			if ex, ok := out.peg[pk]; ok {
				ctx.slot = pkslot
				if m.closed {
					ex = sealsMade(sealChild(ex, m.dirSealed, false, m.lent), m.lent)
				}
				if nv, isNil := ex.(*NilVal); isNil && literalNilMeets(nv, pc) {
					uv = makeNilErr(nil, "literal_nil", ex, pc)
				} else if nv, isNil := pc.(*NilVal); isNil && literalNilMeets(nv, ex) {
					uv = makeNilErr(nil, "literal_nil", pc, ex)
				} else {
					uv = unite(ctx, ex, pc)
				}
				// A member the spread has met keeps its mark, as a list's element does.
				if !isTop(spreadCj) && !uv.Nil() && (sprOf(ex) == sid || sprOf(pc) == sid) {
					setSprOn(uv, sid)
				}
			} else if !expectGenable(pc) && !pcIsOp && !pc.markedType() && !pc.markedHide() &&
				!m.markedType() && !m.markedHide() && !pm.isAliasKey(pk) {
				peg := pc
				if ev, isex := pc.(*ExpectVal); isex {
					peg = ev.peg
				}
				uv = &ExpectVal{peg: peg, parent: m, key: pk}
			} else {
				uv = drivenMember(ctx, pc, pkslot)
			}
			// A spread on the receiving map also applies to peer keys —
			// once per child, same apply-once discipline as the own-key
			// loop (the peer-loop `_spr` stamp in TS MapVal.unify).
			if m.spread != nil && undecided(uv) {
				done = false
			} else if m.spread != nil && !isAbsent(uv) && (isTop(spreadCj) || sprOf(uv) != sid) &&
				!out.isAliasKey(pk) {
				sc := spreadCloneFor(spreadCj, pkslot, ctx)
				ctx.slot = pkslot
				uv = unite(ctx, uv, sc)
				if !isTop(spreadCj) && !uv.Nil() {
					setSprOn(uv, sid)
				}
			}
			out.set(pk, uv)
			if uv.Dc() != DONE {
				done = false
			}
		}
	} else if !alone {
		ctx.slot = dbase
		// The container KIND delegates to its own arm, as a scalar does to its kind.
		if ck, ok := peer.(*ListKindVal); ok {
			return ck.Unify(m, ctx)
		}
		return makeNilErr(ctx, "map", m, peer)
	}

	// Both sides closed: each must declare the other's keys too.
	if pm, ok := peer.(*MapVal); ok && nil == bad && m.closed && pm.closed && !(pm.dirSealed && !m.isData) {
		own := append([]string{}, m.keys...)
		sort.Strings(own)
		for _, k := range own {
			if _, declared := pm.peg[k]; !declared && !m.isAliasKey(k) {
				if out.isOptional(k) {
					out.remove(k)
					out.optional = withoutKey(out.optional, k)
				} else if nil == bad {
					bad = makeNilErr(ctx, "closed", m.peg[k], nil)
				}
			}
		}
	}

	if nil != bad {
		return bad
	}

	if out.closed {
		for _, k := range out.keys {
			ctx.slot = append(cp(dbase), k)
			out.peg[k] = sealChild(out.peg[k], out.dirSealed, false, out.lent)
		}
	}

	if done {
		out.setDc(DONE)
	} else {
		out.setDc(m.dc + 1)
	}
	// Marks on the map itself survive unification.
	propagateMarks(m, out)
	if !isTop(peer) {
		propagateMarks(peer, out)
	}
	return out
}

// A template's shared member generates at the key that holds it, so
// what it reports names this path rather than the template's.
func placeShared(child Val, at []string) Val {
	switch child.(type) {
	case *ScalarVal, *ExpectVal, *NilVal:
		return child
	}
	if !pathEq(child.vpath(), at) {
		return instanceClone(child, at)
	}
	return child
}
