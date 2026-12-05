/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"sort"
	"strconv"
	"strings"
)

type Address struct {
	// Absolute is anchored at the document root rather than at the
	// link's own position.
	Absolute bool
	// Up counts the parent steps of a relative address (`..a` is one).
	Up int
	// Parts are the written segments, below the anchor.
	Parts []string
}

// addrSegmentOK is the grammar of a path segment: a map key or a list
// index, the same characters the published grammar's `segment` rule
// allows. A leading digit is legitimate, because a list index is one.
func addrSegmentOK(s string) bool {
	if "" == s {
		return false
	}
	for _, r := range s {
		switch {
		case 'a' <= r && r <= 'z':
		case 'A' <= r && r <= 'Z':
		case '0' <= r && r <= '9':
		case '_' == r || '-' == r:
		default:
			return false
		}
	}
	return true
}

func prefixMeet(a, b string) (string, bool) {
	pa, aok := parseAddress(a)
	pb, bok := parseAddress(b)
	if !aok || !bok { //coverage:ignore pegs are pre-validated by the capture
		return "", false
	}
	if pa.Absolute != pb.Absolute || pa.Up != pb.Up {
		return "", false
	}
	short, long, out := pa, pb, b
	if len(pb.Parts) < len(pa.Parts) {
		short, long, out = pb, pa, a
	}
	for i := range short.Parts {
		if short.Parts[i] != long.Parts[i] {
			return "", false
		}
	}
	return out, true
}

func textAddress(s string) string {
	if strings.HasPrefix(s, "$") || strings.HasPrefix(s, ".") {
		return s
	}
	return "." + s
}

func parseAddress(s string) (Address, bool) {
	if "$" == s {
		// The whole document is not a relation's target: an address must
		// name something with a position to be written back into.
		return Address{}, false
	}
	if strings.HasPrefix(s, "$.") {
		parts := strings.Split(s[2:], ".")
		for _, seg := range parts {
			if !addrSegmentOK(seg) {
				return Address{}, false
			}
		}
		return Address{Absolute: true, Parts: parts}, true
	}
	if !strings.HasPrefix(s, ".") {
		return Address{}, false
	}
	// A relative address: the leading dot anchors it at the sibling
	// scope, and every FURTHER leading dot is one step up from there --
	// the same reduction a relative reference's `.` segments perform.
	up := 0
	rest := s[1:]
	for strings.HasPrefix(rest, ".") {
		up++
		rest = rest[1:]
	}
	if "" == rest {
		return Address{}, false
	}
	parts := strings.Split(rest, ".")
	for _, seg := range parts {
		if !addrSegmentOK(seg) {
			return Address{}, false
		}
	}
	return Address{Absolute: false, Up: up, Parts: parts}, true
}

func addressPath(addr Address, at []string) ([]string, bool) {
	if addr.Absolute {
		return addr.Parts, true
	}
	// The SIBLING scope: drop the link's own key, then take the parent
	// steps. A link at `$.a.b.dep` spelling `.other` means `$.a.b.other`.
	cut := len(at) - 1 - addr.Up
	if 0 > cut {
		return nil, false
	}
	out := make([]string, 0, cut+len(addr.Parts))
	out = append(out, at[:cut]...)
	out = append(out, addr.Parts...)
	return out, true
}

// nodeSite is where an address lands: the value, and the bag slot
// holding it, so the flow can write back.
type nodeSite struct {
	parent Val
	key    string
	val    Val
}

func findAt(root Val, path []string) (nodeSite, bool) {
	if nil == root || 0 == len(path) {
		return nodeSite{}, false
	}
	site := nodeSite{val: root}
	for _, seg := range path {
		var next Val
		switch n := site.val.(type) {
		case *MapVal:
			next = n.peg[seg]
		case *ListVal:
			if i, err := strconv.Atoi(seg); nil == err && 0 <= i && i < len(n.peg) {
				next = n.peg[i]
			}
		}
		if nil == next {
			return nodeSite{}, false
		}
		site = nodeSite{parent: site.val, key: seg, val: next}
	}
	return site, true
}

// PendingLinkVal is one link waiting for its address, at a position
// `relate()` covers.
type PendingLinkVal struct {
	base
	// tval is the type to flow into the target; nil when `relate()` was
	// written with no argument.
	tval Val
	// addr is the address, once a path has been met; addrsrc as written.
	addr    *Address
	addrsrc string
	// held carries constraints met while the address was still pending
	// — a kind, a regex, a preference — which meet the LINK once made.
	held Val
	// root says the `relate()` was written at this position, not above it.
	root bool
	// from is the `relate()` this link is part of, which an error names.
	from Val
}

func newPendingLink(tval Val) *PendingLinkVal {
	r := &PendingLinkVal{tval: tval}
	r.site.sp = unsited
	return r
}

func (r *PendingLinkVal) cjo() int { return 120000 }

func (r *PendingLinkVal) superior() Val { return top() }

// Canon writes the `relate()` this link is part of where it was written.
func (r *PendingLinkVal) Canon() string {
	if nil == r.held {
		return ""
	}
	return r.held.Canon()
}

// call is the link read on its own, apart from the container that writes
// its call.
func (r *PendingLinkVal) call() string {
	t := ""
	if nil != r.tval && !isTop(r.tval) {
		t = r.tval.Canon()
	}
	out := "relate(" + t + ")"
	if nil != r.held {
		out += "&" + r.held.Canon()
	}
	return out
}

func (r *PendingLinkVal) Gen(ctx *Ctx) (any, error) {
	return nil, nil
}

// shown is the value an error names: the `relate()` the link is part of.
func (r *PendingLinkVal) shown() Val {
	if nil != r.from {
		return r.from
	}
	return r
}

func (r *PendingLinkVal) Unify(peer Val, ctx *Ctx) Val {
	if ck, ok := peer.(*ConstraintKindVal); ok {
		return ck.Unify(r, ctx)
	}
	// Another link at the same position: one constraint, both types.
	if pr, ok := peer.(*PendingLinkVal); ok {
		out := r.reshape()
		switch {
		case nil == r.tval:
			out.tval = pr.tval
		case nil == pr.tval:
			out.tval = r.tval
		default:
			out.tval = unite(ctx, r.tval, pr.tval)
		}
		if nil == r.addr {
			out.addr, out.addrsrc = pr.addr, pr.addrsrc
		}
		switch {
		case nil == r.held:
			out.held = pr.held
		case nil == pr.held:
			out.held = r.held
		default:
			out.held = unite(ctx, r.held, pr.held)
		}
		return out.settle(ctx, r)
	}

	if nil == peer || isTop(peer) {
		// A held value still resolving may be the address, so it meets the
		// link again once it moves.
		if nil == r.addr && nil != r.held && DONE != r.held.Dc() {
			if held := unite(ctx, r.held, top()); held.Canon() != r.held.Canon() {
				bare := r.reshape()
				bare.held = nil
				return bare.Unify(held, ctx)
			}
		}
		return r.settle(ctx, r)
	}
	if peer.Nil() {
		return peer
	}

	sv, isscalar := peer.(*ScalarVal)

	if nil == r.addr && isscalar && KindPath == sv.kind {
		str, _ := sv.peg.(string)
		addr, _ := parseAddress(str)
		out := r.reshape()
		out.addr, out.addrsrc = &addr, str
		out.site = sv.site
		return out.settle(ctx, peer)
	}

	if nil != r.addr && isscalar && KindPath == sv.kind {
		merged, mok := prefixMeet(r.addrsrc, sv.peg.(string))
		if !mok {
			return makeNilErr(ctx, "scalar_value", r.shown(), peer)
		}
		addr, _ := parseAddress(merged)
		out := r.reshape()
		out.addr, out.addrsrc = &addr, merged
		return out.settle(ctx, peer)
	}

	_, ismap := peer.(*MapVal)
	_, islist := peer.(*ListVal)
	if (isscalar && KindPath != sv.kind) ||
		ismap || islist {
		return makeNilErrFull(ctx, "rel_address", r.shown(), peer, "relate", nil)
	}

	out := r.reshape()
	if nil == r.held {
		out.held = peer
	} else {
		out.held = unite(ctx, r.held, peer)
	}
	return out.settle(ctx, r)
}

// reshape is the residual copied for one more constraint, never mutated:
// a spread template's residual is shared by every child it is applied to.
func (r *PendingLinkVal) reshape() *PendingLinkVal {
	out := *r
	out.path = cp(r.path)
	out.notdone()
	return &out
}

// linkInfo is a link's record: the node it names and each template with
// its target. relates is the templates of the `relate()` calls met, and
// root says one was written at the value itself, where canon writes it.
type linkInfo struct {
	to      []string
	flows   []*linkFlow
	relates []Val
	root    bool
}

type linkFlow struct {
	key string
	t   Val
}

// joinFlows is the templates of the links met at one position, each once.
func joinFlows(a, b []*linkFlow) []*linkFlow {
	out := a
	for _, f := range b {
		seen := false
		for _, g := range a {
			seen = seen || f == g
		}
		if !seen {
			out = append(append([]*linkFlow{}, out...), f)
		}
	}
	return out
}

// joinRelates is the templates of the `relate()` calls met, each once.
func joinRelates(a, b []Val) []Val {
	out := a
	for _, t := range b {
		seen := false
		for _, g := range a {
			seen = seen || t.Canon() == g.Canon()
		}
		if !seen {
			out = append(append([]Val{}, out...), t)
		}
	}
	return out
}

// relateText is the `relate()` written at a value, as canon writes it.
func relateText(v Val) string {
	li := v.linkInfo()
	if !li.root {
		return ""
	}
	if 0 == len(li.relates) {
		return "relate()&"
	}
	calls := make([]string, len(li.relates))
	for i, t := range li.relates {
		calls[i] = "relate(" + t.Canon() + ")&"
	}
	sort.Strings(calls)
	return strings.Join(calls, "")
}

// linkAt is the link a path written at `at` is, carrying each template to
// the node it names; not ok where a relative path climbs off the tree.
func linkAt(addrsrc string, at []string, flows []*linkFlow, relates []Val, root bool) (*ScalarVal, bool) {
	addr, _ := parseAddress(addrsrc)
	target, ok := addressPath(addr, at)
	if !ok {
		return nil, false
	}
	li := linkInfo{to: target, flows: flows, relates: relates, root: root}
	key := strings.Join(target, "\x00")
	for _, t := range relates {
		flow := t
		if hasMark(flow) {
			flow = clonePath(flow, cp(flow.vpath()))
			walkMark(flow, true, false, true, false)
		}
		li.flows = joinFlows(li.flows, []*linkFlow{{key: key, t: flow}})
	}
	out := newPath(addrsrc)
	out.setLinkAddr("$." + strings.Join(target, "."))
	out.lk = li
	out.path = cp(at)
	return out, true
}

// settle answers the address as a path value carrying the link and its
// template, which meet their target once the document is evaluated
// (unifyRoot). site is the value whose position the path takes.
func (r *PendingLinkVal) settle(ctx *Ctx, site Val) Val {
	if nil == r.addr {
		r.dc = DONE
		if nil != r.held && DONE != r.held.Dc() {
			r.dc = 0
		}
		return r
	}

	var there linkInfo
	var held *ConstraintVal
	if sv, ok := site.(*ScalarVal); ok && KindPath == sv.kind {
		there = sv.lk
		held = sv.heldBy
	}
	var mine []Val
	if nil != r.tval && !isTop(r.tval) {
		mine = []Val{r.tval}
	}
	out, ok := linkAt(r.addrsrc, r.path, there.flows, mine, r.root || there.root)
	// A relative address climbing off the top of the tree refuses at once.
	if !ok {
		return makeNilErrFull(ctx, "rel_unresolved", r.shown(), nil, "relate",
			map[string]string{"addr": r.addrsrc})
	}
	out.lk.relates = joinRelates(there.relates, mine)
	out.heldBy = held
	li := out.lk
	link := out.link
	copyMarks(out, r)
	out.setLinkAddr(link)
	out.lk = li
	out.site.sp, out.site.spu, out.site.url = site.pos(), site.posu(), site.srcurl()
	out.setSrctext(site.srctext())
	out.setVia(site.via())
	if nil == r.held {
		return out
	}
	return unite(ctx, out, r.held)
}

type RelateVal struct {
	base
	tval Val
	held Val
}

func newRelate(tval Val) *RelateVal {
	r := &RelateVal{tval: tval}
	r.site.sp = unsited
	r.dc = DONE
	return r
}

func (r *RelateVal) cjo() int      { return 45000 }
func (r *RelateVal) superior() Val { return top() }

func (r *RelateVal) Canon() string {
	t := ""
	if nil != r.tval && !isTop(r.tval) {
		t = r.tval.Canon()
	}
	out := "relate(" + t + ")"
	if nil != r.held {
		out += "&" + r.held.Canon()
	}
	return out
}

func (r *RelateVal) Gen(ctx *Ctx) (any, error) {
	// Silent, as every residual is: an unmet relate under an optional key
	// drops with it, and a required one is an ordinary unresolved
	// constraint.
	return nil, nil
}

func (r *RelateVal) leafLink(at []string, root bool) *PendingLinkVal {
	lv := newPendingLink(r.tval)
	lv.root = root
	lv.from = r
	lv.site = r.site
	lv.path = cp(at)
	return lv
}

// rewrite is rewriteUnder at the container the `relate()` was written at.
func (r *RelateVal) rewrite(ctx *Ctx, container Val) Val {
	out := r.rewriteUnder(ctx, container)
	li := out.linkInfo()
	li.root = true
	if nil != r.tval && !isTop(r.tval) {
		li.relates = joinRelates(li.relates, []Val{r.tval})
	}
	out.setLinkInfo(li)
	return out
}

// rewriteUnder is a container with every leaf wrapped as a link. Nested
// containers descend; a leaf already STAMPED as a link is left alone,
// which is what makes a second application a no-op.
func (r *RelateVal) rewriteUnder(ctx *Ctx, container Val) Val {
	out := clonePath(container, cp(container.vpath()))
	base := ctx.slot
	if nil == base {
		base = container.vpath()
	}
	pending := false
	nested := false
	isContainer := func(v Val) bool {
		switch v.(type) {
		case *MapVal, *ListVal:
			return true
		}
		return false
	}
	switch n := out.(type) {
	case *MapVal:
		for _, k := range n.keys {
			ctx.slot = append(cp(base), k)
			nested = nested || isContainer(n.peg[k])
			cv := r.rewriteChild(ctx, n.peg[k], base)
			n.peg[k] = cv
			pending = pending || DONE != cv.Dc()
		}
	case *ListVal:
		for i, c := range n.peg {
			ctx.slot = append(cp(base), itoa(i))
			nested = nested || isContainer(c)
			cv := r.rewriteChild(ctx, c, base)
			n.peg[i] = cv
			pending = pending || DONE != cv.Dc()
		}
	}
	ctx.slot = base
	if pending {
		out.setDc(0)
	}
	if !nested {
		switch n := out.(type) {
		case *MapVal:
			n.spread = r.leafSpread(ctx, base, n.spread)
		case *ListVal:
			n.spread = r.leafSpread(ctx, base, n.spread)
		}
	}
	return out
}

func (r *RelateVal) leafSpread(ctx *Ctx, base []string, sp Val) Val {
	if nil == sp {
		return r.leafLink(base, false)
	}
	if !leafOnly(ctx.root, sp, map[string]bool{}) {
		return sp
	}
	// A later leaf meets the value's own spread, so the link joins it.
	return newConjunct([]Val{r.leafLink(base, false), sp})
}

// A spread that holds addresses alone, which a leaf's link can join, an
// alias read as the value it names.
func leafOnly(root Val, v Val, seen map[string]bool) bool {
	switch n := v.(type) {
	case *RefVal:
		key, alias := n.aliasKey()
		m, isMap := root.(*MapVal)
		if !alias || !isMap || seen[key] || nil == m.peg[key] {
			return false
		}
		seen[key] = true
		return leafOnly(root, m.peg[key], seen)
	case *ScalarVal:
		return KindPath == n.kind
	case *ScalarKindVal:
		return KindPath == n.kind
	case *FuncVal:
		return "path" == n.name
	case *ConstraintVal:
		return nil == n.count && !n.uniq && nil == n.pending &&
			0 == len(n.uniqBy)+len(n.musts)+len(n.nofs)+len(n.whens)+len(n.contains)+len(n.rests)
	case *ConjunctVal:
		for _, t := range n.peg {
			if !leafOnly(root, t, seen) {
				return false
			}
		}
		return true
	}
	return false
}

func (r *RelateVal) rewriteChild(ctx *Ctx, child Val, at []string) Val {
	// Children here are always Vals: the parse builds Vals, elision
	// builds a NilVal, and clonePath kept whatever the container held.
	switch child.(type) {
	case *MapVal, *ListVal:
		return r.rewriteUnder(ctx, child)
	}
	return unite(ctx, r.leafLink(at, false), child)
}

func (r *RelateVal) Unify(peer Val, ctx *Ctx) Val {
	if ck, ok := peer.(*ConstraintKindVal); ok {
		return ck.Unify(r, ctx)
	}
	// Two relate() at one field: one relation, both types.
	if pr, ok := peer.(*RelateVal); ok {
		out := newRelate(nil)
		switch {
		case nil == r.tval:
			out.tval = pr.tval
		case nil == pr.tval:
			out.tval = r.tval
		default:
			out.tval = unite(ctx, r.tval, pr.tval)
		}
		switch {
		case nil == r.held:
			out.held = pr.held
		case nil == pr.held:
			out.held = r.held
		default:
			out.held = unite(ctx, r.held, pr.held)
		}
		copyMarks(out, r)
		out.site = r.site
		out.path = cp(r.path)
		return out
	}

	if sv, ok := peer.(*ScalarVal); ok {
		if KindPath == sv.kind {
			at := ctx.slot
			if nil == at {
				at = r.path
			}
			out := unite(ctx, Val(r.leafLink(at, true)), peer)
			if nil == r.held {
				return out
			}
			return unite(ctx, out, r.held)
		}
		// A scalar that can never be an address.
		return makeNilErrFull(ctx, "rel_address", r, peer, "relate", nil)
	}

	// A SET OF LINKS: list or map, rewritten leaf by leaf; the held
	// constraints meet the rewritten container, as any meet would.
	switch peer.(type) {
	case *MapVal, *ListVal:
		out := r.rewrite(ctx, peer)
		if nil == r.held {
			return out
		}
		return unite(ctx, out, r.held)
	}

	// Everything else -- a reference still resolving, a kind, a
	// container constraint -- waits for the value.
	out := newRelate(r.tval)
	if nil == r.held {
		out.held = peer
	} else {
		out.held = unite(ctx, r.held, peer)
	}
	copyMarks(out, r)
	out.site = r.site
	out.path = cp(r.path)
	return out
}
