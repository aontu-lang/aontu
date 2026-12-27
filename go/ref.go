/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"maps"
	"math/big"
	"regexp"
	"slices"
	"strconv"
	"strings"
)

// RefVal is a path reference (e.g. `$.a.b`, `.x.a`, `x.a`). It resolves
// against the root during the fixpoint unification loop. Ported from
// ts/src/val/RefVal.ts.
type RefVal struct {
	base
	peg       []any // path parts: string or *VarVal
	absolute  bool
	prefix    bool
	hideFound bool // move(): hide the resolution target in place
	copyFound bool // copy(): clear all marks on the resolved copy
	// expansion: what an alias reference canons as, set by expandAliases (go/alias.go) to render the settled tree, never read.
	expansion Val
	rxc       int
	// again: a relative path a copy reads again, which resolves where the copy stands.
	again bool

	// back: a relative path that led back to where it's written when last read.
	back bool

	// across: the way back leads through another relative path.
	across bool
	// template: a link's whole template, which reaches itself through other links' templates too.
	template bool
	// lands: a relative path in a link's template, which reads where the template lands (ruling 50).
	lands bool
	// quoted: `$."%a"` written quoted is a key, not an alias, and prints quoted so it reads back.
	quoted bool
	// global: `$$`, the global root, wherever the path is written.
	global bool
	// filed: a `$` path from a file included below the top, read from froot, where the file landed,
	// `&` where a template's member stands; fileDepth is how far below the file's root it is written.
	filed     bool
	froot     []string
	fileDepth int
	// waits: the place of the call a path waits for, which a bag reports as it reports the call; reached: how far it got.
	waits   string
	reached []string
	leads   *RefVal
	// unbound: a relative path an emit's body writes as a spread, which the binding leaves to the node (ruling 146).
	unbound bool
	// source: the path as written that this is a copy of.
	source *RefVal
}

func (rv *RefVal) asWritten() *RefVal {
	if nil != rv.source {
		return rv.source
	}
	return rv
}

// walkOutcome says how a reference walk ended: it landed on a value,
// it missed a segment for good (no_path), or the tree is not settled
// enough to tell yet and the reference DEFERS to a later pass.
type walkOutcome int

const (
	walkFound walkOutcome = iota
	walkMissed
	walkDefer
)

// throughRider reads through a value-transparent rider still being resolved,
// as the walk reads through a pending mark. Mirrors throughRider in
// ts/src/val/RecurseVal.ts.
func throughRider(v Val) Val {
	for {
		fv, ok := v.(*FuncVal)
		if !ok || DONE == fv.dc || ("meta" != fv.name && "deprecate" != fv.name && "ident" != fv.name) ||
			0 == len(fv.peg) || nil == fv.peg[0] {
			return v
		}
		v = fv.peg[0]
	}
}

// A seal's value is its argument, as a rider's is: a path reads a member through one that waits.
func throughWrap(v Val) Val {
	v = throughRider(v)
	for {
		fv, ok := v.(*FuncVal)
		if !ok || DONE == fv.dc || ("close" != fv.name && "open" != fv.name) ||
			0 == len(fv.peg) || nil == fv.peg[0] {
			return v
		}
		v = throughRider(fv.peg[0])
	}
}

func waitingWrap(t Val) bool { return t != throughWrap(t) }

func keptCheck(t Val) bool {
	c, ok := t.(*ConstraintVal)
	return ok && "" != c.kept
}

func readsAsBag(t Val) bool {
	switch throughWrap(t).(type) {
	case *MapVal, *ListVal:
		return true
	}
	return false
}

// declaration finds the value an alias names in the map term of a meet
// that is still folding. A declaration is not a field, so no other term
// contributes to it. Mirrors declaration in ts/src/val/RecurseVal.ts.
func declaration(cj *ConjunctVal, key string) Val {
	for _, t := range cj.peg {
		switch term := throughRider(t).(type) {
		case *ConjunctVal:
			if decl := declaration(term, key); nil != decl {
				return decl
			}
		case *MapVal:
			for _, ak := range term.aliasKeys {
				if ak == key {
					return term.peg[key]
				}
			}
		}
	}
	return nil
}

func childAt(v Val, parts []string) Val {
	for _, part := range parts {
		if nil != v {
			v = markedChild(v, part)
		}
	}
	return v
}

// What answers for the members a held arm (Decls.armChosen) lacks: its peer and the other terms of the meets around it.
func besideArm(ctx *Ctx, held heldArm, refpath []string, at int) []restTerm {
	var out []restTerm
	if nil != held.peer {
		out = append(out, restTerm{held.peer, refpath[at:]})
	}
	if !held.own {
		out = append(out, restTerms(ctx, refpath)...)
	}
	return out
}

func armHeldAt(ctx *Ctx, refpath []string, pI int) (heldArm, bool) {
	held, ok := ctx.armAt[strings.Join(refpath[:pI], "\x00")]
	return held, ok && (nil != markedChild(held.arm, refpath[pI]) ||
		slices.ContainsFunc(besideArm(ctx, held, refpath[:pI+1], pI), func(r restTerm) bool { return nil != r.below() }))
}

// A held arm answers from its own level, however the levels above it stand.
func heldFrom(ctx *Ctx, refpath []string) int {
	for hI := len(refpath) - 1; 0 < hI && 0 < len(ctx.armAt); hI-- {
		if _, ok := armHeldAt(ctx, refpath, hI); ok {
			return hI
		}
	}
	return 0
}

// Met with what they have; one a later meet could still narrow waits (nil). A path read while they meet
// takes only what is done there, as it can lead back here, and one that does waits.
func heldMet(ctx *Ctx, mine Val, held heldArm, refpath []string, at int) Val {
	met, waits, around := mine, !ctx.settle, ctx.meetsHeld
	here, within := strings.Join(refpath, "\x00"), 0 < len(around)
	if slices.Contains(around, here) {
		return nil
	}
	ctx.meetsHeld = append(slices.Clip(around), here)
	defer func() { ctx.meetsHeld = around }()
	for _, r := range besideArm(ctx, held, refpath, at) {
		theirs := r.below()
		waits = waits || nil == theirs && r.lends() || nil != theirs && DONE != theirs.Dc()
		if _, scalar := met.(*ScalarVal); nil != theirs && !scalar && DONE == met.Dc() && (DONE == theirs.Dc() || !within) {
			if m := trialUnify(ctx, clonePath(met, met.vpath()), freshPeer(theirs)); nil != m {
				met = m
			}
		}
	}
	if _, scalar := met.(*ScalarVal); scalar || held.own || !waits {
		return met
	}
	return nil
}

// Whether a template may still give a member something at the rest of a path, so that the path waits
// until the two have met.
func gives(t Val, rest []string, root Val) bool {
	if isTop(t) || 0 == len(rest) {
		return !isTop(t)
	}
	some := func(a Val) bool { return gives(a, rest, root) }
	member := func(spread Val) bool {
		at := markedChild(t, rest[0])
		if nil == at {
			at = spread
		}
		return nil != at && gives(at, rest[1:], root)
	}
	switch n := t.(type) {
	case *MapVal:
		return member(n.spread)
	case *ListVal:
		return member(n.spread)
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, some)
	case *DisjunctVal:
		return slices.ContainsFunc(n.peg, some)
	case *PrefVal:
		return gives(n.peg, rest, root)
	case *RefVal:
		if to := n.plainRefPath(); nil != to {
			if at := childAt(root, to); nil != at {
				return gives(at, rest, nil)
			}
		}
	case *ScalarVal, *ScalarKindVal, *MapKindVal, *ListKindVal:
		return false
	}
	return true
}

// What the member holds there is read at once in the path's own place, or as a scalar.
func (rv *RefVal) unmet(ctx *Ctx, bag, template, kid Val, refpath []string, pI int) bool {
	rest := refpath[pI+1:]
	there := childAt(kid, rest)
	_, scalar := there.(*ScalarVal)
	return nil != kid && nil != template && DONE != bag.Dc() && nil == sprOf(kid) && !ctx.still && !scalar &&
		(nil == there || !slices.Equal(refpath, rv.path)) && gives(unmarkedTemplate(template), rest, ctx.root)
}

func (rv *RefVal) walkFrom(ctx *Ctx, root Val, refpath []string, arms bool) (Val, walkOutcome) {
	node := root
	inArm := false
	var held heldArm
	heldAt := 0
	_, isAlias := rv.aliasKey()
	pI := 0
	if arms {
		pI = heldFrom(ctx, refpath)
	}
	for ; pI < len(refpath); pI++ {
		part := refpath[pI]
		rv.reached = refpath[:pI]
		if arm, ok := armHeldAt(ctx, refpath, pI); arms && ok {
			node, inArm, held, heldAt = arm.arm, true, arm, pI
		}
		node = throughWrap(node)
		// A mark still closed in the schema behind an anchor waits: what the data gave stands in the tree.
		if fv, ok := node.(*FuncVal); ok && arms && DONE != fv.dc &&
			("hide" == fv.name || "type" == fv.name) && 0 < len(fv.peg) {
			switch inner := fv.peg[0].(type) {
			case *MapVal:
				node = inner
			case *ListVal:
				node = inner
			}
		}

		if cj, ok := node.(*ConjunctVal); ok && isAlias && !pendingMarkWrapper(cj) {
			decl := declaration(cj, part)
			if nil == decl {
				return node, walkDefer
			}
			node = decl
			continue
		}

		if cj, ok := node.(*ConjunctVal); ok && arms && pendingMarkWrapper(cj) {
			kids := []Val{}
			for _, t := range cj.peg {
				if kid := markedChild(t, part); nil != kid {
					kids = append(kids, kid)
				}
			}
			// No term has it YET. Not a miss: the conjunct is still
			// folding, and the member may arrive with the fold.
			if 0 == len(kids) {
				return node, walkDefer
			}
			node = termsHold(ctx, cj.peg, kids, part)
			continue
		}
		// A meet can't fold while its rider, its seal or a check of its own waits on this very member: each term answers.
		if cj, ok := node.(*ConjunctVal); ok && slices.ContainsFunc(cj.peg, func(t Val) bool { return waitingWrap(t) || keptCheck(t) }) {
			kids := []Val{}
			for _, t := range cj.peg {
				if kid := markedChild(t, part); nil != kid {
					kids = append(kids, kid)
				}
			}
			if 0 == len(kids) || slices.ContainsFunc(cj.peg, func(t Val) bool { return !readsAsBag(t) && !keptCheck(t) }) {
				return node, walkDefer
			}
			node = termsHold(ctx, cj.peg, kids, part)
			continue
		}
		switch n := node.(type) {
		case *MapVal:
			node = n.peg[part]
			if !inArm && !n.isAliasKey(part) && rv.unmet(ctx, n, n.spread, node, refpath, pI) {
				return nil, walkDefer
			}
		case *ListVal:
			idx, ok := listIndex(part)
			if !ok || idx >= len(n.peg) {
				node = nil
			} else {
				node = n.peg[idx]
			}
			if !inArm && rv.unmet(ctx, n, n.spread, node, refpath, pI) {
				return nil, walkDefer
			}
		default:
			// A choice inside a held arm is read before the arm: wait for it.
			_, dj := node.(*DisjunctVal)
			_, pf := node.(*PrefVal)
			if node.Dc() != DONE || inArm && (dj || pf) {
				return node, walkDefer
			}
			node = nil
		}
		// What a held arm lacks its peer may have, and one it's yet to meet may supply.
		if nil == node && inArm {
			for _, r := range besideArm(ctx, held, refpath[:pI+1], heldAt) {
				if nil == node {
					node = r.below()
				}
			}
		}
		if nil == node {
			if inArm && !held.own {
				return nil, walkDefer
			}
			return nil, walkMissed
		}
	}
	if inArm {
		if node = heldMet(ctx, node, held, refpath, heldAt); nil == node {
			return nil, walkDefer
		}
	}
	return node, walkFound
}

func newRef(terms []any, prefix bool) *RefVal {
	rv := &RefVal{prefix: prefix}
	rv.site.sp = unsited
	for _, t := range terms {
		rv.append(t)
	}
	return rv
}

func (rv *RefVal) cjo() int      { return 32500 }
func (rv *RefVal) superior() Val { return top() }

// A path segment no spelling can produce, used when append meets a
// value it has no rule for. A key cannot contain a NUL, so this can
// never match, which turns a silent path-shortening bug into a visible
// miss. Mirrors UNSPELLABLE_SEGMENT in ts/src/val/RefVal.ts.
const unspellableSegment = "\u0000unspellable"

// A longer numeral lexes as a number that does not read back as its key.
var bareSegmentRe = regexp.MustCompile(`^(?:[A-Za-z_][A-Za-z0-9_]*|[0-9]{1,15})$`)

func printedSegment(seg string) string {
	switch seg {
	case unspellableSegment:
		return seg
	case "_", "true", "false", "null", "nil":
		return jsonString(seg)
	}
	if bareSegmentRe.MatchString(seg) {
		return seg
	}
	return jsonString(seg)
}

// append builds the path parts, mirroring RefVal.append.
func (rv *RefVal) append(part any) {
	switch p := part.(type) {
	case string:
		rv.peg = append(rv.peg, p)
	case float64:
		rv.peg = append(rv.peg, numStr(p))
	case *ScalarVal:
		switch p.kind {
		case KindString:
			rv.peg = append(rv.peg, p.peg.(string))
		case KindInteger:
			rv.peg = append(rv.peg, p.src)
		case KindFloat:
			for _, s := range strings.Split(p.src, ".") {
				rv.peg = append(rv.peg, s)
			}
		case KindBigInteger:
			rv.peg = append(rv.peg, p.src)
		case KindBigDecimal:
			for _, s := range strings.Split(p.src, ".") {
				rv.peg = append(rv.peg, s)
			}
		default:
			// A boolean or null operand has no spelling that addresses a
			// key; it must miss loudly, not shorten the path — see the
			// trailing default below.
			rv.peg = append(rv.peg, unspellableSegment)
		}
	case *VarVal:
		rv.peg = append(rv.peg, p)
	case *RefVal:
		if p.absolute {
			rv.absolute = true
			rv.global = rv.global || p.global
		}
		if rv.prefix {
			if p.prefix {
				rv.peg = append(rv.peg, ".")
			}
		} else if p.prefix {
			if len(rv.peg) == 0 {
				rv.prefix = true
			} else {
				rv.peg = append(rv.peg, ".")
			}
		}
		rv.peg = append(rv.peg, p.peg...)
	case *ScalarKindVal, *MapKindVal, *ListKindVal, *TopVal:
		rv.peg = append(rv.peg, p.(Val).Canon())
	case *ConstraintKindVal:
		if nil == p.held {
			rv.peg = append(rv.peg, p.Canon())
		} else {
			rv.peg = append(rv.peg, unspellableSegment)
		}
	default:
		rv.peg = append(rv.peg, unspellableSegment)
	}
}

func numStr(f float64) string {
	if f == float64(int64(f)) {
		return strconv.FormatInt(int64(f), 10)
	}
	return formatNumber(f)
}

func (rv *RefVal) Unify(peer Val, ctx *Ctx) Val {
	if peer == nil {
		peer = top()
	}
	if Val(rv) == peer {
		return rv
	}

	// The resolved target is driven at the ref's location (TS unites it
	// with the ref's own ctx).
	slot := ctx.slot

	var out Val
	var found Val
	if !rv.lands {
		found = rv.read(ctx, slot)
	}
	if found == nil {
		// Not yet resolved: defer.
		switch {
		case isTop(peer):
			out = rv
		case peer.Nil():
			out = makeNilErr(ctx, "ref", rv, peer)
		case rv.sameAs(peer):
			out = rv.uncopied(peer)
		default:
			out = newConjunct([]Val{rv, peer})
		}
	} else if fr, chain := found.(*RefVal); chain && !fr.again {
		// A path a copy reads again resolves here; any other reference found waits for its own place.
		switch {
		case isTop(peer):
			out = rv
		case peer.Nil():
			out = makeNilErr(ctx, "ref", rv, peer)
		case rv.sameAs(peer):
			out = rv.uncopied(peer)
		default:
			out = newConjunct([]Val{rv, peer})
		}
	} else {
		if slot == nil {
			slot = rv.path
		}
		out = found
		if !isTop(peer) {
			ctx.slot = slot
			call := ctx.callAt
			ctx.callAt = nil
			out = unite(ctx, found, peer)
			ctx.callAt = call
		}
		if !rv.absolute && !out.Nil() {
			if !isTop(peer) && !isConjunct(out) {
				out = clonePath(out, cp(out.vpath()))
			}
			out.setRereads(append([]Val{rv}, rereadTerms(peer)...))
		}
	}

	if out.Dc() != DONE {
		out.setDc(rv.dc + 1)
	}
	return out
}

// read is what the path names, met with top where it stands. The copies of a written path share that: what a second
// reading at a place makes is kept for the pass, and one met inside its own reading leads back with no key between.
func (rv *RefVal) read(ctx *Ctx, slot []string) Val {
	if nil == slot {
		slot = rv.path
	}
	if nil == ctx.pass {
		ctx.begins(ctx.cc)
	}
	key := readingKey{rv.asWritten(), rv.mtype, rv.mhide, rv.hideFound, rv.copyFound, rv.template, rv.rxc,
		strings.Join(slot, "\x00"), strings.Join(rv.path, "\x00")}
	here := ctx.pass.taken[key]
	var was *reading
	for _, r := range here {
		if nil == r.met && r.root == ctx.root {
			// Each maybe() asked since is led back to, too.
			for _, at := range slices.Sorted(maps.Keys(ctx.asking)) {
				if _, before := r.asked[at]; !before {
					ctx.asksBack(at)
				}
			}
			r.back = makeNilErr(ctx, "path_cycle", rv, nil)
			return r.back
		}
		if nil == was && ctx.metAgain(r.met, nil, nil) {
			was = r
		}
	}
	recorded := func(errs []*NilVal) {
		for _, e := range errs {
			ctx.adderr(e)
		}
	}
	if nil != was && nil != was.val {
		recorded(was.errs)
		rv.waits, rv.leads = "", nil
		if was.val.Nil() {
			return was.val
		}
		return instanceClone(was.val, was.val.vpath())
	}

	from := ctx.mark()
	found := rv.find(ctx, false)
	if fr, chain := found.(*RefVal); nil == found || chain && !fr.again {
		return found
	}
	if name, ok := rv.aliasName(); ok {
		found.setVia(rv.site.sp, rv.site.url, name)
	}
	// One to be asked again is asked once a pass.
	if rec, ok := found.(*RecurseVal); ok && nil != rec.reask {
		return found
	}
	ctx.slot = slot
	if DONE == found.Dc() {
		return unite(ctx, found, top())
	}
	mine := was
	if nil == mine {
		mine = &reading{root: ctx.root}
		ctx.pass.taken[key] = append(here, mine)
	}
	mine.met, mine.back, mine.asked = nil, nil, maps.Clone(ctx.asking)
	errs, call, stands := ctx.err, ctx.callAt, ctx.around()
	ctx.err, ctx.callAt = stands, nil
	out := unite(ctx, found, top())
	made := ctx.err[len(stands):]
	ctx.err, ctx.callAt = errs, call
	recorded(made)
	if nil != mine.back && slices.Contains(made, mine.back) {
		out = mine.back
	}
	if nil != was {
		mine.val, mine.errs = instanceClone(out, out.vpath()), made
	}
	mine.met = ctx.metSince(from, nil, nil, nil)
	return out
}

// residual is the recursion this path is, written where the path is.
func (rv *RefVal) residual(target []string, own int, unsure bool) *RecurseVal {
	rec := newRecurse(target, rv.rxc)
	rec.counts = rv.counts(own)
	if rv.isRelative() && !rv.spells(target) {
		rec.rel = rv
		rv.back = true
	}
	rec.site.sp, rec.site.spu, rec.site.url = rv.site.sp, rv.site.spu, rv.site.url
	// The source excerpt travels too, so a report frames the `$`.
	rec.site.src = rv.site.src
	rec.path = cp(rv.path)
	if unsure {
		rec.reask = clonePath(rv, cp(rv.path)).(*RefVal)
		rec.reask.site, rec.reask.template = rv.site, rv.template
		rec.dc = 0
	}
	if rv.copyFound {
		rec.within("copy")
	}
	return rec
}

// A path waits for a call, but one of those being made, with the paths it leads through.
func (rv *RefVal) stalled(made ...string) bool {
	seen := map[*RefVal]bool{}
	for at := rv; nil != at && !seen[at]; at = at.leads {
		if "" != at.waits {
			return !slices.Contains(made, at.waits)
		}
		seen[at] = true
	}
	return false
}

// Which arguments a copy reads again: those of what waits in it, but at the top of a path's copy, where a call
// is the place's own and reads there; and every one of a call made again.
type rereadMode int

const (
	rereadWaits rereadMode = iota
	rereadTop
	rereadMade
)

func (m rereadMode) beneath() rereadMode {
	if rereadTop == m {
		return rereadWaits
	}
	return m
}

func holdsReread(v Val, mode rereadMode) bool {
	if nil != v.rereads() {
		return true
	}
	held := func(m rereadMode) func(Val) bool { return func(k Val) bool { return holdsReread(k, m) } }
	switch n := v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			if holdsReread(n.peg[k], mode.beneath()) {
				return true
			}
		}
	case *ListVal:
		return slices.ContainsFunc(n.peg, held(mode.beneath()))
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, held(mode))
	case *DisjunctVal:
		return slices.ContainsFunc(n.peg, held(mode))
	case *PrefVal:
		return holdsReread(n.peg, mode.beneath())
	}
	return slices.ContainsFunc(rereadArgs(v, mode), held(mode))
}

func rereadArgs(v Val, mode rereadMode) []Val {
	made := rereadMade == mode
	waits := DONE != v.Dc() && (rereadTop != mode || holder(v))
	switch n := v.(type) {
	case *FuncVal:
		if made || foldFuncs[n.name] || waits {
			return n.peg
		}
	case *PlusOpVal:
		if made || waits {
			return n.peg
		}
	case *ConstraintVal:
		if nil != n.pending && (made || waits) {
			return n.pending.args
		}
	}
	return nil
}

// holder: a wrapper's value is its argument, as `copy`'s is.
func holder(v Val) bool {
	f, ok := v.(*FuncVal)
	return ok && (wrapperFuncs[f.name] || "copy" == f.name)
}

// ownChecks: a value's own checks: its terms', and those a choice met, which stand in each arm where an arm's stand in
// one alone.
func ownChecks(v Val) []*ConstraintVal {
	held := []Val{}
	switch n := v.(type) {
	case *DisjunctVal:
		arms, met := [][]*ConstraintVal{}, []*ConstraintVal{}
		for _, arm := range n.peg {
			arms = append(arms, ownChecks(arm))
		}
		for _, check := range slices.Concat(arms...) {
			if !slices.ContainsFunc(arms, func(arm []*ConstraintVal) bool {
				return !slices.ContainsFunc(arm, func(o *ConstraintVal) bool {
					return check.site.sp == o.site.sp && check.site.url == o.site.url
				})
			}) {
				met = append(met, check)
			}
		}
		return met
	case *ConstraintVal:
		if nil != n.pending {
			return []*ConstraintVal{n}
		}
	case *ConjunctVal:
		held = n.peg
	case *ExpectVal:
		held = []Val{n.peg}
	case *PrefVal:
		n.superpeg = clonePath(n.superpeg, cp(n.superpeg.vpath()))
		held = []Val{n.peg, n.superpeg}
	case *FuncVal:
		if holder(n) {
			held = n.peg
		}
	}
	out := []*ConstraintVal{}
	for _, t := range held {
		out = append(out, ownChecks(t)...)
	}
	return out
}

// fromTop writes a path as the steps from the top to what it reads.
func (rv *RefVal) fromTop(to []string) {
	rv.absolute, rv.quoted, rv.peg = true, true, []any{}
	for _, seg := range to {
		rv.peg = append(rv.peg, seg)
	}
}

// readFrom: a path's copy holds the checks of its target, which read where the target stands (ruling 104).
func readFrom(v Val, target []string) {
	for _, check := range ownChecks(v) {
		below := len(check.path)
		args := make([]Val, len(check.pending.args))
		for i, arg := range check.pending.args {
			args[i] = clonePath(arg, cp(arg.vpath()))
			walkVals(args[i], func(t Val) bool {
				ref, ok := t.(*RefVal)
				if !ok || ref.absolute {
					return true
				}
				at := ref.path
				ref.path = append(cp(target), at[min(below, len(at)):]...)
				to := ref.plainRefPath()
				ref.path = at
				// What the check reads in the value it is asked of, the copy has too.
				if nil != to && !(len(target) <= len(to) && slices.Equal(target, to[:len(target)])) {
					ref.fromTop(to)
				}
				return true
			}, map[Val]bool{})
		}
		check.pending = &constraintPending{atom: check.pending.atom, args: args}
	}
}

// asRead: a path's copy keeps what its target read, but `key()` and its kind, and what a choice's own arm reads.
func asRead(v Val, arm bool) {
	if !slices.ContainsFunc(v.rereads(), placedCall) {
		v.setRereads(nil)
	}
	switch n := v.(type) {
	case *RecurseVal:
		n.away = nil == n.rereads()
	case *ConjunctVal:
		for _, t := range n.peg {
			asRead(t, arm)
		}
	case *DisjunctVal:
		for _, t := range n.peg {
			if t.isFromPlace() {
				asRead(t, true)
			}
		}
	case *PrefVal:
		if arm || n.fromPlace {
			asRead(n.peg, true)
		}
	}
}

// toReturn: whether a default is still to read a path that names a place around the one that reads it.
func toReturn(v Val, at, from []string) bool {
	within := func(t Val) bool { return toReturn(t, at, from) }
	switch n := v.(type) {
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, within)
	case *PrefVal:
		if cj, ok := n.peg.(*ConjunctVal); ok {
			return slices.ContainsFunc(cj.peg, func(t Val) bool { return isPathAround(t, at, from) })
		}
		return isPathAround(n.peg, at, from)
	}
	return false
}

func isPathAround(v Val, at, from []string) bool {
	n, ok := v.(*RefVal)
	if !ok {
		return false
	}
	to := n.pathFrom(from)
	return nil != to && around(to, at)
}

// returns: a default that leads back to a place around the one that copies it leads there wherever it's copied.
func returns(v Val, at []string) {
	switch n := v.(type) {
	case *ConjunctVal:
		for _, t := range n.peg {
			returns(t, at)
		}
	case *PrefVal:
		if r, ok := n.peg.(*RecurseVal); ok && around(r.target, at) {
			r.setRereads(nil)
			if nil != r.rel {
				r.was, r.rel = r.rel, nil
			}
		}
	}
}

// What a call reads by a path stays as its target reads it in every copy of the call; a member
// the call answers is a copy itself, and takes its paths `back`.
func asData(v Val, back bool) Val {
	if !back && nil != v.rereads() {
		v.setDataReads(v.rereads())
		v.setRereads(nil)
	} else if back && nil != v.dataReads() {
		v.setRereads(v.dataReads())
		v.setDataReads(nil)
	}
	kids := []Val{}
	switch n := v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			kids = append(kids, n.peg[k])
		}
	case *ListVal:
		kids = n.peg
	case *ConjunctVal:
		kids = n.peg
	case *DisjunctVal:
		kids = n.peg
	case *PrefVal:
		kids = []Val{n.peg}
	}
	for _, k := range kids {
		asData(k, back)
	}
	return v
}

// readsOut is whether a value read at a path leads back, or out of the level at a root.
func readsOut(v Val, path, root []string) bool {
	r, ok := v.(*RecurseVal)
	return ok && nil != r.rel || slices.ContainsFunc(v.rereads(), func(t Val) bool {
		p, ok := t.(*RefVal)
		return ok && (p.back || !around(root, p.pathFrom(path)))
	})
}

// A copy reads each relative path again where it stands (ruling 26); what holds one isn't settled. A level of a recursion
// keeps what a path within it, from `root`, read.
func rereadAt(v Val, path []string, mode rereadMode, root []string) Val {
	if terms := v.rereads(); nil != terms && (nil == root || readsOut(v, path, root)) {
		again := make([]Val, len(terms))
		for i, t := range terms {
			c := instanceClone(t, cp(path))
			setPaths(c, cp(path))
			c.setRereads(nil)
			if r, ok := c.(*RefVal); ok {
				r.again, r.back = true, false
			}
			again[i] = rereadAt(c, path, rereadMade, nil)
		}
		out := again[0]
		if 1 < len(again) {
			cj := newConjunct(again)
			cj.path = cp(path)
			out = cj
		}
		out.setDc(0)
		out.setFromPlace(v.isFromPlace())
		return out
	}
	stale := false
	kid := func(k Val, at []string, mode rereadMode) Val {
		n := rereadAt(k, at, mode, root)
		stale = stale || n != k || (DONE != n.Dc() && DONE == v.Dc())
		return n
	}
	each := func(peg []Val) {
		for i := range peg {
			peg[i] = kid(peg[i], path, mode)
		}
	}
	switch n := v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			n.peg[k] = kid(n.peg[k], append(cp(path), k), mode.beneath())
		}
	case *ListVal:
		for i := range n.peg {
			n.peg[i] = kid(n.peg[i], append(cp(path), itoa(i)), mode.beneath())
		}
	case *ConjunctVal:
		each(n.peg)
	case *DisjunctVal:
		each(n.peg)
	case *PrefVal:
		n.peg = kid(n.peg, path, mode.beneath())
	default:
		each(rereadArgs(v, mode))
	}
	if stale {
		v.setDc(0)
	}
	return v
}

// liftCopy makes a copy an instance: its marks are cleared, and a type's
// copy is sealed, since a type is a definition its own statements extend.
func liftCopy(out Val, typed bool) Val {
	// A type() or hide() that a mark left unmade, or that a move() takes, is read through.
	for fv, ok := out.(*FuncVal); ok && ("type" == fv.name || "hide" == fv.name); fv, ok = out.(*FuncVal) {
		typed = typed || "type" == fv.name
		out = fv.peg[0]
	}
	out = liftMarks(out)
	if typed {
		sealTree(out, true, false, false, false)
	}
	return out
}

func isTyped(v Val) bool {
	f, ok := v.(*FuncVal)
	return v.markedType() || ok && ("type" == f.name || "hide" == f.name && 0 < len(f.peg) && isTyped(f.peg[0]))
}

func liftMarks(v Val) Val {
	dropMarkedElements(v)
	clearMarks(v, true, true)
	walkMarkVals(v, func(n Val) {
		switch bag := n.(type) {
		case *MapVal:
			bag.spread = liftSpread(bag.spread)
		case *ListVal:
			bag.spread = liftSpread(bag.spread)
		}
	})
	return dropPendingMarkWrappers(unwrapConstraintKind(v))
}

// A member the copy meets with its template takes the template's marks.
func liftSpread(spread Val) Val {
	if nil == spread {
		return nil
	}
	return liftMarks(withinMarks(spread))
}

func listIndex(part string) (int, bool) {
	if "" == part {
		return 0, false
	}
	if "0" != part && '0' == part[0] {
		return 0, false
	}
	for i := 0; i < len(part); i++ {
		if part[i] < '0' || '9' < part[i] {
			return 0, false
		}
	}
	// A digit run still overflows: `$.a.999999999999999999999999` is
	// syntactically an index and numerically not one.
	idx, err := strconv.Atoi(part)
	if err != nil {
		return 0, false
	}
	return idx, true
}

// bagIn is the map or list a term holds, under a rider, a seal, a hide() or a type().
func bagIn(t Val) Val {
	v := throughWrap(t)
	if fv, ok := v.(*FuncVal); ok && DONE != fv.dc &&
		("hide" == fv.name || "type" == fv.name) && 0 < len(fv.peg) {
		v = fv.peg[0]
	}
	switch v.(type) {
	case *MapVal, *ListVal:
		return v
	}
	return nil
}

func markedChild(v Val, part string) Val {
	switch n := bagIn(v).(type) {
	case *MapVal:
		return n.peg[part]
	case *ListVal:
		if idx, ok := listIndex(part); ok && idx < len(n.peg) {
			return n.peg[idx]
		}
	}
	return nil
}

// termsHold is what a meet's terms hold of a member, met as the place will meet it where each is known and settled.
func termsHold(ctx *Ctx, terms, kids []Val, part string) Val {
	if 1 == len(kids) {
		return kids[0]
	}
	known := func(t Val) bool {
		var template Val
		switch n := bagIn(t).(type) {
		case nil:
			return keptCheck(t)
		case *MapVal:
			template = n.spread
		case *ListVal:
			template = n.spread
		}
		kid := markedChild(t, part)
		return nil == template || (nil != kid && nil != sprOf(kid))
	}
	// A path in what is met here leads back to it: the terms as they stand are what it reads.
	at, finds, met := foundTrial{&terms[0], part}, ctx.finds, kids[0]
	if slices.Contains(finds, at) {
		met = nil
	}
	ctx.finds = append(slices.Clone(finds), at)
	defer func() { ctx.finds = finds }()
	for i, t := range terms {
		if !known(t) || (i < len(kids) && DONE != kids[i].Dc()) {
			met = nil
		}
	}
	for i := 1; i < len(kids) && nil != met; i++ {
		met = trialUnify(ctx, clonePath(met, met.vpath()), clonePath(kids[i], kids[i].vpath()))
	}
	if nil != met {
		return met
	}
	out := newConjunct(kids)
	out.path = cp(kids[0].vpath())
	return out
}

// pendingCall: a call, an operation or a check still to be made, or a path
// a meet holds, which a place computes its own value by. A default is copied
// as it is written, and `key()` and its kind read where they stand, so a
// copy makes those again. Mirrors pendingCall in ts/src/val/RefVal.ts.
func pendingCall(v Val) bool {
	switch n := v.(type) {
	case *ConjunctVal:
		for _, t := range n.peg {
			if path, ok := t.(*RefVal); ok {
				if _, named := path.aliasKey(); !named {
					return true
				}
			} else if pendingCall(t) {
				return true
			}
		}
	case *DisjunctVal:
		return slices.ContainsFunc(n.peg, func(t Val) bool { return t.isFromPlace() && pendingCall(prefInnerPeg(t)) })
	case *ConstraintVal:
		return n.overKind || (nil != n.pending && "data" != n.kept)
	case *FuncVal:
		if DONE != n.dc && holder(n) && 0 < len(n.peg) {
			return isRef(n.peg[0]) || (!keepsChecks(n) && pendingCall(n.peg[0]))
		}
		return DONE != n.dc && "pref" != n.name && !placedCall(n)
	case *PlusOpVal:
		return DONE != n.dc && !placedCall(n)
	}
	return false
}

// readsOwnArm: whether a choice in what stands at a place, or a template there gives, holds a path into its own place,
// which its arm answers there alone.
func readsOwnArm(v Val, at []string) bool {
	kid := func(k Val, key string) bool { return readsOwnArm(k, append(cp(at), key)) }
	switch n := v.(type) {
	case *DisjunctVal, *PrefVal:
		return unreadWhich(v, func(r *RefVal) bool {
			to := r.plainRefPath()
			return (r.absolute || nil != r.froot) && len(at) < len(to) && hasPrefix(to, at)
		})
	case *ConjunctVal:
		return DONE != n.dc && slices.ContainsFunc(n.peg, func(t Val) bool { return readsOwnArm(t, at) })
	case *MapVal:
		return DONE != n.dc && (nil != n.spread && readsOwnArm(n.spread, at) ||
			slices.ContainsFunc(n.keys, func(k string) bool { return kid(n.peg[k], k) }))
	case *ListVal:
		i := -1
		return DONE != n.dc && (nil != n.spread && readsOwnArm(n.spread, at) ||
			slices.ContainsFunc(n.peg, func(k Val) bool { i++; return kid(k, strconv.Itoa(i)) }))
	}
	return false
}

func callToCome(v Val) bool {
	switch n := v.(type) {
	case *ConjunctVal:
		return slices.ContainsFunc(n.peg, callToCome)
	case *FuncVal, *PlusOpVal:
		return DONE != v.Dc()
	}
	return false
}

// placedCall: whether a value holds, at any depth, a call that reads where it
// stands; a path aside, which a copy reads again by its own rule.
func placedCall(v Val) bool {
	if n, ok := v.(*FuncVal); ok && "relate" == n.name {
		return true
	}
	return pathFuncBy(v, placedCall, func(*RefVal) bool { return false })
}

// byPlace: the same, or a bare `close()` or `open()`, or a type, which seals its copies.
func byPlace(v Val) bool {
	found := placedCall(v)
	walkVals(v, func(t Val) bool {
		f, ok := t.(*FuncVal)
		found = found || (ok && "type" == f.name) || bareDirective(t)
		return !found
	}, map[Val]bool{})
	return found
}

// pendingMarkWrapper: is this value an unresolved type()/hide() call —
// or a conjunct still carrying one? A reference landing on one defers
// rather than cloning it (see the guard in find). Mirrors
// pendingMarkWrapper in ts/src/val/RefVal.ts.
func pendingMarkWrapper(v Val) bool {
	switch n := v.(type) {
	case *FuncVal:
		return ("type" == n.name || "hide" == n.name) && DONE != n.dc
	case *ConjunctVal:
		for _, t := range n.peg {
			if pendingMarkWrapper(t) {
				return true
			}
		}
	}
	return false
}

func stuck(v Val) bool {
	if cj, ok := v.(*ConjunctVal); ok {
		return !slices.ContainsFunc(cj.peg, func(t Val) bool { return pendingMarkWrapper(t) && !stuck(t) })
	}
	f, ok := v.(*FuncVal)
	return ok && (f.stuck || keepsChecks(f))
}

// keepsChecks: a type() or hide() that waits only for checks kept as written, which each copy reads again.
func keepsChecks(f *FuncVal) bool {
	return ("type" == f.name || "hide" == f.name) && holdsKept(f) && settledButChecks(f)
}

func holdsKept(v Val) bool {
	return waitingCheck(v) || slices.ContainsFunc(heldBy(v), holdsKept)
}

func settledButChecks(v Val) bool {
	terms := heldBy(v)
	return DONE == v.Dc() || waitingCheck(v) ||
		(nil != terms && !slices.ContainsFunc(terms, func(t Val) bool { return !settledButChecks(t) }))
}

func waitingCheck(v Val) bool {
	c, ok := v.(*ConstraintVal)
	return keptCheck(v) || ok && nil != c.pending
}

func heldBy(v Val) []Val {
	if d, ok := v.(*DisjunctVal); ok {
		return d.peg
	}
	return termsOf(v)
}

// termsOf is what a map, a list, a meet, a rider, a mark or a seal holds, nil for any other value.
func termsOf(v Val) []Val {
	switch n := v.(type) {
	case *MapVal:
		out := make([]Val, 0, len(n.keys))
		for _, k := range n.keys {
			out = append(out, n.peg[k])
		}
		return out
	case *ListVal:
		return append([]Val{}, n.peg...)
	case *ConjunctVal:
		return n.peg
	case *FuncVal:
		if wrapperFuncs[n.name] {
			return n.peg
		}
	}
	return nil
}

// A copy takes `x` from a pending NESTED `hide(x)`/`type(x)`; a root
// wrapper is left for the caller, which defers on it. So is an `each`'s
// template, whose mark leaves every instance out of the list it makes.
func dropPendingMarkWrappers(v Val) Val {
	switch n := v.(type) {
	case *MapVal:
		for _, k := range n.keys {
			n.peg[k] = dropMarkWrapper(n.peg[k])
		}
	case *ListVal:
		dropEach(n.peg)
	case *ConjunctVal:
		dropEach(n.peg)
	case *DisjunctVal:
		dropEach(n.peg)
	case *PrefVal:
		if peg := dropMarkWrapper(n.peg); peg != n.peg {
			n.peg = peg
			n.resuper()
		}
	case *FuncVal:
		if "each" == n.name && 2 == len(n.peg) {
			n.peg[0] = dropMarkWrapper(n.peg[0])
			n.peg[1] = dropPendingMarkWrappers(n.peg[1])
		} else {
			dropEach(n.peg)
		}
	}
	return v
}

// A list holds no position for an element its own mark leaves out, so a
// copy drops the element where clearing the mark would show it.
func dropMarkedElements(v Val) {
	walkMarkVals(v, func(n Val) {
		if l, ok := n.(*ListVal); ok {
			dropMarked(l)
		}
	})
}

func dropMarked(l *ListVal) {
	l.peg = unhidden(l)
}

// unhidden is the elements of a list that no mark hides.
func unhidden(l *ListVal) []Val {
	kept := make([]Val, 0, len(l.peg))
	for _, e := range l.peg {
		if !markedElement(l, e) {
			kept = append(kept, e)
		}
	}
	return kept
}

func markedElement(l *ListVal, e Val) bool {
	if f, ok := e.(*FuncVal); ok && ("hide" == f.name || "type" == f.name) {
		return DONE != f.dc
	}
	return (e.markedHide() && !l.mhide) || (e.markedType() && !l.mtype)
}

// A staged call's copy shares its arguments with the call it copies, and
// a preference its value, so each takes its own before the copy changes.
func ownArgs(v Val) {
	walkMarkVals(v, func(n Val) {
		switch f := n.(type) {
		case *FuncVal:
			args := make([]Val, len(f.peg))
			for i, a := range f.peg {
				args[i] = clonePath(a, a.vpath())
			}
			f.peg = args
		case *PrefVal:
			f.peg = clonePath(f.peg, f.peg.vpath())
		case *MapVal:
			ownArgs(f.spread)
		case *ListVal:
			ownArgs(f.spread)
		}
	})
}

func dropEach(vals []Val) {
	for i, e := range vals {
		vals[i] = dropMarkWrapper(e)
	}
}

func dropMarkWrapper(v Val) Val {
	return dropPendingMarkWrappers(withinMarks(v))
}

func withinMarks(v Val) Val {
	if fv, ok := v.(*FuncVal); ok && ("type" == fv.name || "hide" == fv.name) &&
		DONE != fv.dc && 0 < len(fv.peg) {
		return withinMarks(fv.peg[0])
	}
	return v
}

// A path written in a call's argument reads what the call holds, not the place around it.
func (rv *RefVal) callHolds(ctx *Ctx, pegged []any) bool {
	if !rv.absolute || nil == ctx.callAt {
		return false
	}
	parts := make([]string, 0, len(pegged))
	for _, p := range pegged {
		if s, ok := p.(string); ok {
			parts = append(parts, s)
		}
	}
	at := heldFrom(ctx, parts)
	if len(parts) != len(pegged) || at == len(parts) || !slices.Equal(ctx.callAt, parts[:at]) {
		return false
	}
	_, held := armHeldAt(ctx, parts, at)
	return held
}

// counts is how its segments count a list's elements, the first `own` being its own place's.
func (rv *RefVal) counts(own int) counts {
	filed, froot := rv.filed, rv.froot
	return func(at int) int {
		switch {
		case filed && at < len(froot) && "&" != froot[at]:
			return countPlaced
		case filed && at < len(froot) || !filed && at < own:
			return countStands
		}
		return countWritten
	}
}

// standingPeg is the segments as they are spelled, with each position as where its element stands.
func (rv *RefVal) standingPeg(ctx *Ctx, pegged []any) []any {
	path := make([]string, len(pegged))
	for i, p := range pegged {
		path[i], _ = p.(string)
	}
	to, _ := standingPath(ctx.root, path, rv.counts(0), false)
	out := slices.Clone(pegged)
	for i, seg := range to {
		if seg != path[i] {
			out[i] = seg
		}
	}
	return out
}

// A path of a template's file read at no member: it reads where a name's use stands.
func memberShort(v Val) bool {
	rv, ok := v.(*RefVal)
	return ok && rv.filed && slices.Contains(rv.froot, "&") && landedName(rv.path)
}

func (rv *RefVal) find(ctx *Ctx, snap bool) Val {
	rv.waits, rv.leads = "", nil
	if memberShort(rv) || (ctx.tmpl && !rv.absolute) {
		return nil
	}
	pegged := rv.pegged()
	stood := rv.standingPeg(ctx, pegged)
	rooted := rv.absolute || rv.filed || 0 == len(rv.path)
	if rooted && isPrefixPath(stood, rv.path) && !rv.callHolds(ctx, stood) {
		degenerate := 0 == len(rv.path)
		target := make([]string, 0, len(pegged))
		for _, p := range pegged {
			seg, ok := p.(string)
			if !ok || "" == seg {
				degenerate = true
				break
			}
			target = append(target, seg)
		}
		ctx.readsAt(strings.Join(target, "\x00"))
		if degenerate {
			return makeNilErr(ctx, "path_cycle", rv, nil)
		}
		return rv.residual(target, 0, false)
	}

	parts := make([]string, 0, len(rv.peg))
	for _, p := range rv.peg {
		if s, ok := p.(string); ok && unspellableSegment == s {
			return makeNilErr(ctx, "no_path", rv, nil)
		}
		if vv, ok := p.(*VarVal); ok {
			pv := vv.Unify(top(), ctx)
			if pv.Nil() {
				return pv
			}
			sv, ok := pv.(*ScalarVal)
			if !ok {
				// A non-scalar variable is not a usable path part
				// (TS coerces to a string that never matches).
				return makeNilErr(ctx, "no_path", rv, nil)
			}
			switch sv.kind {
			case KindString:
				parts = append(parts, sv.peg.(string))
			case KindInteger:
				parts = append(parts, strconv.FormatInt(sv.peg.(int64), 10))
			case KindFloat:
				parts = append(parts, formatNumber(sv.peg.(float64)))
			case KindBigInteger:
				// Plain digits, no `0d` marker — see RefVal.append.
				parts = append(parts, bigIntDigits(sv.peg.(*big.Int)))
			case KindBigDecimal:
				parts = append(parts, sv.peg.(*Decimal).digits())
			case KindBoolean:
				if sv.peg.(bool) {
					parts = append(parts, "true")
				} else {
					parts = append(parts, "false")
				}
			default:
				return makeNilErr(ctx, "no_path", rv, nil)
			}
			continue
		}
		s, ok := p.(string)
		if !ok {
			return nil
		}
		parts = append(parts, s)
	}

	scope := rv.scope(rv.path)
	written, ontree := reduceDots(append(scope, parts...), rv.floor(scope))
	if !ontree {
		return makeNilErr(ctx, "no_path", rv, nil)
	}
	own := keptOf(len(scope), parts)
	refpath, stands := standingPath(ctx.root, written, rv.counts(own), false)
	if !stands {
		return absentAt(rv, rv.path)
	}

	ctx.readsAt(strings.Join(refpath, "\x00"))
	node, outcome := rv.walkFrom(ctx, ctx.root, refpath, true)

	fixroot := ctx.fixroot
	if _, named := rv.aliasKey(); named && nil == fixroot {
		fixroot = ctx.names
	}
	if walkFound != outcome && (rv.absolute || walkMissed == outcome) && nil != fixroot &&
		fixroot != ctx.root {
		refpath, _ = standingPath(fixroot, written, rv.counts(own), false)
		if fnode, fout := rv.walkFrom(ctx, fixroot, refpath, false); walkFound == fout {
			node, outcome = fnode, fout
		}
	}

	switch outcome {
	case walkMissed:
		return makeNilErr(ctx, "no_path", rv, nil)
	case walkDefer:
		if asksOnly(ctx, node, rv) {
			return makeNilErr(ctx, "no_path", rv, nil)
		}
		// It stops on its way at a call still to be made, or at another path, and waits with it.
		if callToCome(node) {
			rv.waits = fmt.Sprintf("%q", rv.reached)
		}
		rv.leads, _ = node.(*RefVal)
		return nil
	}

	if nil != ctx.reads && nil != node {
		// The root is `$`, and an alias its own NAME.
		addr := "$"
		if aname, isAlias := rv.aliasName(); isAlias {
			addr += "." + aname
		} else {
			for _, seg := range refpath {
				addr += "." + seg
			}
		}
		if 0 == len(refpath) || !strings.HasPrefix(refpath[0], "%") {
			ctx.reads[addr] = true
		}
		if "" == node.readAddr() {
			node.setReadAddr(addr)
		}
	}

	switch node.(type) {
	case *RefVal, *FuncVal:
		if rv.detectRefCycle(ctx) {
			return makeNilErr(ctx, "path_cycle", rv, nil)
		}
	}

	// A hide() or type() still to settle is waited for, unless it reaches back here, or the document stands still.
	pending := !snap && !rv.hideFound && pendingMarkWrapper(node)
	if !snap && ctx.argsnap && (pending || node.Dc() != DONE) {
		return nil
	}

	if !snap {
		target := make([]string, 0, len(pegged))
		alls := true
		for _, p := range pegged {
			seg, ok := p.(string)
			if !ok {
				alls = false
				break
			}
			target = append(target, seg)
		}
		if rv.isRelative() {
			target = written
		}
		// A check's own member that names the one it is met with copies it, and a path back in the copy is the recursion.
		if alls && !slices.Equal(refpath, rv.path) {
			back, unsure := leadsBack(ctx, rv, node, target)
			if _, named := rv.aliasKey(); back || (unsure && (named || !pendingCall(node))) {
				rec := rv.residual(target, own, unsure)
				// A type() closes its members at every depth, but no arm of a choice.
				_, arm := ctx.armAt[strings.Join(rv.path, "\x00")]
				rec.seals = (rv.across || rv.isRelative() && !arm) && !rv.copyFound && isTyped(node)
				return rec
			}
		}
	}
	if pending && !ctx.still && !stuck(node) {
		rv.waits = fmt.Sprintf("%q", refpath)
		return nil
	}
	// A path reads the value a place computes where the place stands (ruling 104), so it waits for it.
	if _, named := rv.aliasKey(); !snap && !named && (pendingCall(node) || !ctx.still && (readsOwnArm(node, refpath) || toReturn(node, rv.path, node.vpath()))) {
		rv.waits = fmt.Sprintf("%q", refpath)
		return nil
	}

	rv.leads, _ = node.(*RefVal)

	// A ref carrying marks transfers them onto the found node in place,
	// as TS RefVal.find assigns them to `out` before the clone.
	if rv.mtype || rv.mhide {
		node.setMarkType(rv.mtype)
		node.setMarkHide(rv.mhide)
	}
	// move(): hide the source node in place — the mark lands on the
	// node's ROOT only; the bag unify loops ratchet it down one level
	// per pass, progressively freezing pending funcs in the ghost
	// (mirrors `out.mark.hide = true` for _hide_found in TS).
	if rv.hideFound {
		node.setMarkHide(true)
	}
	lifted := !ctx.argsnap || ctx.argseen || node.markedType() || node.markedHide()
	typed := node.markedType()
	var out Val
	staged := holdsStaged(node)
	if staged {
		out = clonePath(node, cp(rv.path))
	} else {
		out = instanceClone(node, cp(rv.path))
	}
	// The copy stands at the reference's own place, whatever the target's depth,
	// on arguments of its own: setting their paths would move the target's.
	moved := (staged || len(rv.path) != len(node.vpath())) && !slices.Contains(node.vpath(), "&")
	if r, ok := out.(*RefVal); ok && memberShort(node) {
		r.again = true
	}
	if staged {
		ownArgs(out)
	}
	if moved && (staged || len(rv.path) < len(node.vpath())) {
		setPaths(out, cp(rv.path))
	}
	out = undeclared(out)
	// A path reads through a place that is a relative path; a name's use, and a place that holds `key()` or its kind, read it again (ruling 106).
	if _, named := rv.aliasKey(); !named {
		returns(out, rv.path)
		asRead(out, false)
	}
	_, named := rv.aliasKey()
	// A staged call's argument is a value read, with no place of its own.
	if !ctx.argsnap {
		mode := rereadWaits
		if !named {
			mode = rereadTop
		}
		if holdsReread(out, mode) {
			out = rereadAt(out, rv.path, mode, nil)
		}
	} else if !named {
		asData(out, false)
	}
	if !named && ctx.awaits {
		readFrom(out, refpath)
	}
	// A name stands for what it is written as, so a bare close() in its body is the place's (ruling 161).
	if !named {
		fixSeals(out)
	}
	if lifted {
		out = liftCopy(out, typed && !rv.copyFound)
	}
	if rv.copyFound {
		out = plainCopy(out, !named)
		forceRootPath(out, cp(rv.path))
	} else if key, ok := rv.aliasKey(); ok {
		// An alias's copy remembers it; copy() unseals, so may admit more.
		out.setViaRec(unionVia(out.viaRec(), []string{key}))
		// A root reference's copy is at the root, not under its name.
		forceRootPath(out, cp(rv.path))
	}
	// A path reads what the data gives at its target (ruling 130).
	if _, named := rv.aliasKey(); !named {
		out.setThroughRec(unionVia(out.throughRec(), []string{strings.Join(refpath, "\x00")}))
	}
	// What a recursion's level reads is its definition's, not data.
	if "" != rv.copied {
		markCopied(out, rv.copied)
	}
	return out
}

func (rv *RefVal) detectRefCycle(ctx *Ctx) bool {
	return rv.chaseRefCycle(ctx, 0, map[string]bool{})
}

func (rv *RefVal) chaseRefCycle(ctx *Ctx, below int, ancestors map[string]bool) bool {
	if below < 0 && !rv.absolute {
		return false
	}
	rp := rv.pathBelow(below)
	if rp == nil {
		return false
	}
	key := strings.Join(rp, "\x00")
	if ancestors[key] {
		return true
	}

	var node Val = ctx.root
	for _, part := range rp {
		switch n := node.(type) {
		case *MapVal:
			node = n.peg[part]
		case *ListVal:
			idx, err := strconv.Atoi(part)
			if err != nil || idx < 0 || idx >= len(n.peg) {
				return false
			}
			node = n.peg[idx]
		default:
			return false
		}
		if node == nil {
			return false
		}
	}

	// Terminates: each level adds a path to ancestors and refuses a repeat, and the tree's paths are finite.
	ancestors[key] = true
	defer delete(ancestors, key)

	switch n := node.(type) {
	case *RefVal:
		return n.chaseRefCycle(ctx, 0, ancestors)
	case *FuncVal:
		// Nothing reads a match's result before it's taken.
		args := n.peg
		if "match" == n.name {
			args, _ = matchParts(args)
		}
		for i, arg := range args {
			if aref, ok := arg.(*RefVal); ok && aref.chaseRefCycle(ctx, argBelow(n, i, 0), ancestors) {
				return true
			}
		}
	}
	return false
}

// Whether every step of the path is written out, none a variable.
func (rv *RefVal) written() bool {
	for _, p := range rv.peg {
		if _, ok := p.(string); !ok {
			return false
		}
	}
	return true
}

func (rv *RefVal) plainRefPath() []string {
	return rv.pathBelow(0)
}

// The path a plain reference names, read that many children below where it's written.
func (rv *RefVal) pathBelow(below int) []string {
	place := cp(rv.path)
	for ; 0 < below; below-- {
		place = append(place, "&")
	}
	return rv.pathFrom(place)
}

// The path a plain reference names, read from a place, or from where it's written.
func (rv *RefVal) pathFrom(place []string) []string {
	if nil == place {
		place = rv.path
	}
	parts := make([]string, 0, len(rv.peg))
	for _, p := range rv.peg {
		s, ok := p.(string)
		if !ok {
			return nil
		}
		parts = append(parts, s)
	}
	scope := rv.scope(place)
	floor := rv.floor(scope)
	refpath := append(scope, parts...)
	reduced := make([]string, 0, len(refpath))
	for _, p := range refpath {
		if p == "." {
			if len(reduced) <= floor {
				return nil
			}
			reduced = reduced[:len(reduced)-1]
		} else {
			reduced = append(reduced, p)
		}
	}
	return reduced
}

// The written segments, after the root of the file a filed path is written in.
func (rv *RefVal) pegged() []any {
	if !rv.filed {
		return rv.peg
	}
	out := []any{}
	for _, seg := range rv.scope(rv.path) {
		out = append(out, seg)
	}
	return append(out, rv.peg...)
}

// isPrefixPath reports whether a rooted reference path is a prefix of this
// node's own path (a self/ancestor cycle).
func isPrefixPath(peg []any, path []string) bool {
	if len(peg) > 0 && 0 == len(path) {
		allEmpty := true
		for _, p := range peg {
			if s, ok := p.(string); !ok || s != "" {
				allEmpty = false
				break
			}
		}
		if allEmpty {
			return true
		}
	}
	if len(peg) == 0 || len(peg) > len(path) {
		return false
	}
	for i, p := range peg {
		s, ok := p.(string)
		if !ok || s != path[i] {
			return false
		}
	}
	return true
}

func varName(vv *VarVal) string {
	switch p := vv.peg.(type) {
	case string:
		return p
	case *ScalarVal:
		if p.kind == KindString {
			return p.peg.(string)
		}
	}
	return ""
}

// VarNames is every $name a parsed document reads, in order: the CLI
// refuses a binding that none of them is.
func VarNames(root Val) []string {
	names := map[string]bool{}
	eachPart(root, func(v Val) {
		if vv, ok := v.(*VarVal); ok && "" != varName(vv) {
			names[varName(vv)] = true
		}
	})
	return slices.Sorted(maps.Keys(names))
}

// MemberCanons is each top-level key of a map, in order, with its
// value's canon: the CLI binds a file of values by it. ok is false for
// a value that is no map.
func MemberCanons(v Val) (keys []string, canons []string, ok bool) {
	m, isMap := v.(*MapVal)
	if !isMap {
		return nil, nil, false
	}
	keys = slices.Sorted(maps.Keys(m.peg))
	for _, k := range keys {
		canons = append(canons, m.peg[k].Canon())
	}
	return keys, canons, true
}

// HoldsReference reports whether a value still reads a path or a
// variable: a binding that does is refused.
func HoldsReference(root Val) bool {
	holds := false
	eachPart(root, func(v Val) {
		switch v.(type) {
		case *RefVal, *VarVal:
			holds = true
		}
	})
	return holds
}

func eachPart(root Val, visit func(Val)) {
	seen := map[Val]bool{}
	stack := []Val{root}
	for 0 < len(stack) {
		v := stack[len(stack)-1]
		stack = stack[:len(stack)-1]
		if nil == v || seen[v] {
			continue
		}
		seen[v] = true
		visit(v)
		stack = append(stack, partsOf(v)...)
	}
}

// reduceDots collapses parent-navigation markers ("."). It answers
// false for a step off the top, which names nothing: no later pass can
// grow a tree upwards.
// Where the written segments start: the root, the sibling scope, or the root of the file the path is written in.
func (rv *RefVal) scope(place []string) []string {
	if rv.filed {
		member := !landedName(place)
		out := cp(rv.froot)
		for i, seg := range out {
			if "&" == seg && i < len(place) && member {
				out[i] = place[i]
			}
		}
		return out
	}
	if rv.absolute {
		return []string{}
	}
	return cp(place[:max(0, len(place)-1)])
}

// A copy moved off the member a template's include landed at keeps naming that member; only a path at the instance's depth stands on one.
func landing(rv *RefVal, to []string) []string {
	if nil == rv.froot {
		return nil
	}
	from := rv.path
	out := cp(rv.froot)
	for i, seg := range rv.froot {
		if "&" == seg && len(from) == len(rv.froot)+rv.fileDepth && "&" != from[i] && (len(from) < len(to) || !slices.Equal(from[:i+1], to[:i+1])) {
			out[i] = from[i]
		}
	}
	return out
}

// How far a parent step may climb: a file's `$` path names nothing above the file's root.
func (rv *RefVal) floor(scope []string) int {
	if rv.filed {
		return len(scope)
	}
	return 0
}

func reduceDots(path []string, floor int) ([]string, bool) {
	out := make([]string, 0, len(path))
	for _, p := range path {
		if p == "." {
			if len(out) <= floor {
				return nil, false
			}
			out = out[:len(out)-1]
		} else {
			out = append(out, p)
		}
	}
	return out, true
}

// keeps is how many segments of the scope at a place the path keeps, its steps all written.
func (rv *RefVal) keeps(place []string) int {
	parts := make([]string, len(rv.peg))
	for i, p := range rv.peg {
		parts[i], _ = p.(string)
	}
	return keptOf(len(rv.scope(place)), parts)
}

// keptOf is how many segments of a path's own place its parent steps leave.
func keptOf(scope int, parts []string) int {
	depth := scope
	for _, p := range parts {
		if "." == p {
			depth--
			scope = min(scope, depth)
		} else {
			depth++
		}
	}
	return scope
}

// Not by spelling: a key can hold a dot, and each file can declare its own `%c`.
func (rv *RefVal) sameAs(peer Val) bool {
	pr, ok := peer.(*RefVal)
	return ok && rv.absolute == pr.absolute && rv.global == pr.global && rv.filed == pr.filed &&
		slices.Equal(rv.froot, pr.froot) && slices.EqualFunc(rv.peg, pr.peg, sameStep)
}

// uncopied is a path or the same path beside it: a copy() of it there opens nothing.
func (rv *RefVal) uncopied(peer Val) Val {
	if rv.copyFound {
		return peer
	}
	return rv
}

func sameStep(a, b any) bool {
	av, aok := a.(*VarVal)
	bv, bok := b.(*VarVal)
	return a == b || aok && bok && av.Canon() == bv.Canon()
}

// THE KEY THIS REFERENCE RESOLVES AGAINST: one segment that is a name,
// carrying the url of the file it was written in.
func (rv *RefVal) aliasKey() (string, bool) {
	if rv.absolute && !rv.quoted && 1 == len(rv.peg) {
		if s, ok := rv.peg[0].(string); ok {
			if n := aliasBareName(s); isAliasName(n) {
				return s, true
			}
		}
	}
	return "", false
}

// declared is the value of the name it is, as it stands.
func (rv *RefVal) declared(ctx *Ctx) Val {
	key, named := rv.aliasKey()
	if !named {
		return nil
	}
	return declaration(&ConjunctVal{peg: []Val{ctx.root, ctx.fixroot}}, key)
}

func (rv *RefVal) aliasName() (string, bool) {
	if key, ok := rv.aliasKey(); ok {
		return aliasBareName(key), true
	}
	return "", false
}

// refSnapKey is the key a ref spread's structural snapshot is stored
// under (snapshotRefSpread): the reference's own spelling and its
// source position, so clones of the reference find the snapshot their
// parse-origin captured. Twin of spreadSnapKey in ts/src/val/MapVal.ts.
func refSnapKey(rv *RefVal) string {
	key := rv.spelling() + "~" + rv.srcurl() + "~" + itoa(rv.site.sp)
	// A relative path names another place in each copy.
	if rv.isRelative() {
		key += "~" + strings.Join(rv.plainRefPath(), "\x00")
	}
	return key
}

func (rv *RefVal) Canon() string {
	if nil != rv.expansion {
		return rv.expansion.Canon()
	}
	return rv.spelt(true)
}

func (rv *RefVal) spelling() string {
	return rv.spelt(false)
}

func (rv *RefVal) spelt(printed bool) string {
	if name, ok := rv.aliasName(); ok {
		return name
	}
	var b strings.Builder
	if rv.global {
		b.WriteByte('$')
	}
	if rv.absolute || rv.filed {
		b.WriteByte('$')
	}
	if len(rv.peg) > 0 {
		b.WriteByte('.')
	}
	parts := make([]string, len(rv.peg))
	for i, p := range rv.peg {
		switch pp := p.(type) {
		case string:
			if pp == "." {
				parts[i] = ""
			} else if printed {
				parts[i] = printedSegment(pp)
			} else {
				parts[i] = pp
			}
		case Val:
			parts[i] = pp.Canon()
		}
	}
	b.WriteString(strings.Join(parts, "."))
	return b.String()
}

func (rv *RefVal) Gen(ctx *Ctx) (any, error) {
	// The call's own error, where it waits for one.
	if rv.stalled() {
		return nil, residueWalkOn(ctx, rv, "no_gen")
	}
	return nil, residueWalkOn(ctx, rv, "ref")
}

// VarVal is a variable reference (e.g. `$name`). Full variable lookup
// is ported later; for now it resolves only via RefVal special names.
type VarVal struct {
	base
	peg any
}

func newVar(name any) *VarVal {
	v := &VarVal{peg: name}
	v.site.sp = unsited
	return v
}

func (vv *VarVal) superior() Val { return top() }

func (vv *VarVal) Canon() string {
	if v, ok := vv.peg.(Val); ok {
		return "$" + v.Canon()
	}
	if s, ok := vv.peg.(string); ok {
		return "$" + s
	}
	return "$"
}

func (vv *VarVal) Unify(peer Val, ctx *Ctx) Val {
	if peer == nil {
		peer = top()
	}
	// $.a.b form: an absolute path reference.
	if rv, ok := vv.peg.(*RefVal); ok {
		rv.absolute = true
		return rv.Unify(peer, ctx)
	}
	// $name form: look the variable up in the context (mirrors
	// VarVal.unify in ts/src/val/VarVal.ts).
	name := varName(vv)
	if name == "" {
		return makeNilErr(ctx, "var", vv, peer)
	}
	if ctx.vars != nil {
		if found, ok := ctx.vars[name]; ok {
			// A variable its own source refused keeps that refusal, where it stands.
			var refused []*NilVal
			if collectNils(found, &refused, map[Val]bool{}); 0 < len(refused) {
				return clonePath(found, cp(found.vpath()))
			}
			// A variable is a value: one that reads a path has no place to read it from.
			if HoldsReference(found) {
				return makeNilErr(ctx, "invalid_var_kind", vv, peer)
			}
			// Unify the resolved value with the peer so a constraint
			// unified against the var (e.g. a spread clone) applies to
			// its value rather than being silently dropped.
			out := clonePath(found, cp(vv.path))
			if peer != nil && !isTop(peer) {
				return unite(ctx, out, peer)
			}
			return out
		}
	}
	return makeNilErr(ctx, "unknown_var", vv, peer)
}

func (vv *VarVal) Gen(ctx *Ctx) (any, error) {
	// Silent (mirrors the TS FeatureVal gen pattern): the enclosing
	// bag reports unresolved vars.
	return nil, nil
}

// A link's template reads where it lands, at the link's target, a rooted path below its root and a
// relative one inside it (ruling 50); one that climbs past the template reads where the link is written.
func landPaths(tmpl Val, base []string) {
	walkVals(tmpl, func(t Val) bool {
		if r, ok := t.(*RefVal); ok && (r.absolute || r.filed) {
			r.lands = r.lands || t != tmpl
		} else if ok {
			climbs := 0
			for climbs < len(r.peg) && "." == r.peg[climbs] {
				climbs++
			}
			r.lands = r.lands || climbs < len(r.path)-len(base)
		}
		return true
	}, map[Val]bool{})
}

// The template as it lands: each such path read at the target.
func landedAt(t Val, to []string) Val {
	out := instanceClone(t, t.vpath())
	if landsOnly(t) {
		setPaths(out, cp(to))
	}
	walkVals(out, func(t Val) bool {
		if r, ok := t.(*RefVal); ok {
			r.lands = false
		}
		return true
	}, map[Val]bool{})
	return out
}

// Whether a template waits for nothing but the paths it reads where it lands.
func landsOnly(tmpl Val) bool {
	lands, other := false, false
	walkVals(tmpl, func(t Val) bool {
		r, isRef := t.(*RefVal)
		lands = lands || (isRef && r.lands)
		if f, isFunc := t.(*FuncVal); isFunc && 0 == len(f.peg) {
			other = other || DONE != t.Dc()
		}
		other = other || (isRef && !r.lands)
		return !other
	}, map[Val]bool{})
	return lands && !other
}
