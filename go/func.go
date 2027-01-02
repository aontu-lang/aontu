/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"math"
	"math/big"
	"slices"
	"sort"
	"strings"

	"golang.org/x/text/cases"
	"golang.org/x/text/language"
)

// riderFuncs are the riders: each one's value is its own argument, with a
// record beside it.
var riderFuncs = map[string]bool{"meta": true, "deprecate": true}

// ridesCall: a call whose record rides a value written elsewhere.
func ridesCall(name string) bool {
	return riderFuncs[name] || "gen" == name
}

// answersAt: a link met with an address answers the address, where it is written.
func answersAt(f *FuncVal, out Val) bool {
	sv, ok := out.(*ScalarVal)
	return "relate" == f.name && ok && KindPath == sv.kind
}

var wrapperFuncs = map[string]bool{"meta": true, "deprecate": true, "ident": true,
	"type": true, "hide": true, "close": true, "open": true}

// A rider, a mark or a seal around a container holding a hole, or, `waits`, around any: no call.
// A mark over a call still to be made would leave it unmade.
func wrapsBag(v Val, waits bool) bool {
	f, ok := v.(*FuncVal)
	if !ok || !wrapperFuncs[f.name] || 0 == len(f.peg) ||
		(waits && ("type" == f.name || "hide" == f.name) && !keepsChecks(f)) {
		return false
	}
	switch bag := bagOf(f.peg[0]).(type) {
	case *MapVal, *ListVal:
		return waits || holeIn(bag, true)
	}
	return wrapsBag(f.peg[0], waits)
}

// No call in a wrapped map or list makes it another kind, so a peer of one refuses it while they wait.
func offKind(v, peer Val) (string, Val) {
	if f, ok := v.(*FuncVal); ok && wrapperFuncs[f.name] && 0 < len(f.peg) {
		return offKind(f.peg[0], peer)
	}
	bag := bagOf(v)
	_, isMap := bag.(*MapVal)
	_, isList := bag.(*ListVal)
	switch peer.(type) {
	case *ListVal, *ListKindVal:
		isList = false
	case *MapVal, *MapKindVal:
		isMap = false
	default:
		isMap, isList = isMap && isLeaf(peer), isList && isLeaf(peer)
	}
	if isMap {
		return "map", bag
	}
	if isList {
		return "list", bag
	}
	return "", nil
}

func wrapSettled(args []Val, waits bool) bool {
	for _, a := range args[1:] {
		if a.Dc() != DONE {
			return false
		}
	}
	return !wrapsBag(args[0], waits) || wrapSettled(args[0].(*FuncVal).peg, waits)
}

// An outer seal reaches the container once the wrappers inside resolve.
func openWrap(ctx *Ctx, base []string, v Val, waits bool) Val {
	f, ok := v.(*FuncVal)
	if !ok || !wrapsBag(f, waits) {
		return v
	}
	return f.resolve(ctx, base, append([]Val{openWrap(ctx, base, f.peg[0], waits)}, f.peg[1:]...))
}

// placesResult names the calls whose answer TypeScript's `place` stamps
// with the call's provenance, so `model why` lists it where it is read.
var placesResult = map[string]bool{
	"abnf": true, "parse": true, "sum": true, "least": true, "greatest": true,
	"pick": true, "sort": true, "join": true, "at": true, "close": true, "open": true, "range": true,
	"add": true, "sub": true, "mul": true, "div": true, "mod": true, "rem": true,
	"upper": true, "lower": true, "nom": true, "super": true,
	"esc": true, "usc": true, "encode": true, "decode": true, "rep": true, "split": true,
	"project": true, "folder": true, "file": true, "content": true, "line": true,
	"fragment": true, "slot": true, "inject": true, "copyfiles": true, "listitems": true,
}

func placed(f *FuncVal, args []Val, out Val) Val {
	_, absent := out.(*AbsentVal)
	if (placesResult[f.name] && !slices.Contains(args, out)) || ("maybe" == f.name && absent) {
		out.setPos(f.site.sp)
		out.setPosu(f.site.spu)
		out.setSrcurl(f.site.url)
		out.setSrctext(f.srctext())
		if f.written() {
			out.setWritten()
		}
		if nil != f.innerOf() {
			out.setInnerOf(f.innerOf())
		}
	}
	return out
}

var funcSet = map[string]bool{
	"upper": true, "lower": true, "copy": true, "key": true, "index": true,
	"pref": true, "super": true, "type": true, "hide": true,
	"move": true, "path": true, "close": true, "open": true,
	"maybe": true,
	"min":   true, "max": true, "above": true, "below": true, "neq": true,
	"re": true, "len": true, "empty": true, "unique": true, "must": true,
	"mulof":     true,
	"nof":       true,
	"when":      true,
	"contains":  true,
	"rest":      true,
	"format":    true,
	"deprecate": true,
	"meta":      true,
	"ident":     true,
	"gen":       true,
	"relate":    true,
	"acyclic":   true,
	"inverse":   true,
	"pack":      true,
	"each":      true,
	"apply":     true,
	"filter":    true,
	"outer":     true,
	"match":     true,
	"keyed":     true,
	"emit":      true,
	"esc":       true,
	"usc":       true,
	"encode":    true,
	"decode":    true,
	"rep":       true,
	"split":     true,
	"nom":       true,
	"translate": true,
	"add":       true,
	"sub":       true,
	"mul":       true,
	"div":       true,
	"mod":       true,
	"rem":       true,
	"sum":       true,
	"least":     true,
	"greatest":  true,
	// Projection, which is what lets the aggregates reach a bag of
	// RECORDS. Not a clever each template -- each MEETS each child, and
	// a meet cannot select.
	"pick":  true,
	"at":    true,
	"range": true,
	// Ordering, which generation cannot supply.
	"sort": true,
	// G9 phase 2: the fold to a STRING. sum folds with add; this folds
	// with `+`, so it inherits the one number-to-text rule and the
	// language does not grow a second.
	"join":  true,
	"abnf":  true,
	"parse": true,
}

var stagedFuncs = map[string]bool{
	"key": true, "index": true, "pack": true, "each": true, "apply": true, "filter": true,
	"match": true,
	"emit":  true,
	"sum":   true, "least": true, "greatest": true, "pick": true,
	"at":   true,
	"sort": true,
	// A fold over a bag still being merged into folds the wrong bag.
	"join": true,
	// Both arguments are data and must settle before a declaration can
	// be spelled: a half-unified type lowers to the wrong text.
}

var foldFuncs = map[string]bool{
	"sum": true, "least": true, "greatest": true, "pick": true, "join": true,
	"sort": true, "at": true,
}

var positionalArgFuncs = derivePositional()

func derivePositional() map[string]bool {
	out := map[string]bool{}
	for name, sig := range funcSig {
		if 2 <= len(sig.Args) && "constraint" != sig.Out {
			out[name] = true
		}
	}
	// A trial schema may be a list, so the count is read by position.
	out["contains"] = true
	out["rest"] = true
	return out
}

var generatorFuncs = map[string]bool{
	"pack": true, "each": true, "apply": true, "filter": true, "match": true,
	// emit's TABLE is templates: driving it would resolve a body's
	// references at the call site, the one position a body is never
	// used at.
	"emit": true,
}

// What a generator chooses by, which the value it makes doesn't tell: a copy knows it by the call alone (ruling 26).
func chosenBy(f *FuncVal, args []Val) []Val {
	switch f.name {
	case "filter":
		return args
	case "pack":
		return append(args[:1:1], args[min(2, len(args)):]...)
	case "match":
		by := []Val{}
		for _, i := range stagedArgIdx(f) {
			by = append(by, args[i])
		}
		return by
	}
	if generatorFuncs[f.name] {
		return args[:1]
	}
	return args
}

var funcArity = deriveArity()

func deriveArity() map[string][2]int {
	out := map[string][2]int{}
	for name, sig := range funcSig {
		min, max := 0, 0
		for _, a := range sig.Args {
			if a.Rest {
				if !a.Opt && nil == a.Group {
					min++
				} else if !a.Opt {
					min += len(a.Group)
				}
				max = -1
			} else {
				if !a.Opt {
					min++
				}
				if -1 != max {
					max++
				}
			}
		}
		out[name] = [2]int{min, max}
	}
	return out
}

func writtenArgCount(terms []any) int {
	return len(writtenArgs(terms))
}

// The arguments as written: one comma group is the whole list.
func writtenArgs(terms []any) []any {
	if 1 == len(terms) {
		if raw, ok := terms[0].([]any); ok {
			return raw
		}
	}
	return terms
}

func writtenArgVals(terms []any) []Val {
	args := writtenArgs(terms)
	out := make([]Val, len(args))
	for i, a := range args {
		// A spread's value stands among the arguments that refuse it.
		ls, spread := a.(*listSpread)
		switch {
		case !spread:
			out[i] = asVal(a)
		case nil != ls.due:
			out[i] = elidedAt(-1, ls.due)
		default:
			out[i] = ls.val
		}
	}
	return out
}

func isListSpread(a any) bool {
	_, ok := a.(*listSpread)
	return ok
}

var countWords = []string{"no", "one", "two", "three"}

// arityText is a built-in's permitted count, in words. Each arm words an
// interval the signature table holds, and the suite refuses a declared
// one it lacks.
func arityText(lo, hi int) string {
	switch {
	case -1 == hi:
		return countWords[lo] + " or more arguments"
	case lo == hi && 0 == lo:
		return "no arguments"
	case lo == hi && 1 == lo:
		return "exactly one argument"
	case lo == hi:
		return "exactly " + countWords[lo] + " arguments"
	case 0 == lo && 1 == hi:
		return "no arguments or one"
	case 0 == lo:
		return "at most " + countWords[hi] + " arguments"
	case 2 == hi:
		return "one argument or two"
	case 1 == lo:
		return "one to three arguments"
	default:
		return countWords[lo] + " or " + countWords[hi] + " arguments"
	}
}

// BuiltinFuncNames returns the recognised built-in function names in
// sorted order. Exposed for tooling (e.g. LSP completion in go/lsp).
func BuiltinFuncNames() []string {
	names := make([]string, 0, len(funcSet))
	for n := range funcSet {
		names = append(names, n)
	}
	sort.Strings(names)
	return names
}

// FuncVal is a built-in function call (e.g. `upper(x)`). It follows the
// FuncBaseVal pattern (ts/src/val/FuncBaseVal.ts): operands are resolved
// to done, then resolve() computes the result; otherwise it defers.
type FuncVal struct {
	base
	name     string
	peg      []Val // arguments
	prepared bool
	// declared marks ident() as the whole value of an alias declaration.
	declared bool
	// keyed marks the match on key(0) that carries out a keyed() call.
	keyed bool
	// arrives marks the close a sealed bag puts around a template that
	// arrives: it seals what arrives as a member is sealed (ruling 119).
	arrives bool
	// captured marks a path() whose address was taken from a written reference or string: canon writes it once.
	captured bool
	// copyMade marks a call copy() took, so what it makes is a copy.
	copyMade bool
	unmarked Val
	packed   *packRead
	// writtenArgs keeps the arguments before a staged drive, for an error's frame; given, as a fold drove them.
	writtenArgs, given []Val
	// asks is what a match chooses by before a pattern is read, which each copy keeps (decision 158).
	asks []Val
	// waits marks a maybe() whose argument waits, or read its own place.
	waits bool
	// stuck marks a type() or hide() left as it was by a pass that makes what the document can: what it waits for
	// isn't coming.
	stuck bool
}

// A gen call's custom expression is taken where the call is built: its hole is the call's.
func newFunc(name string, args []Val) *FuncVal {
	if "gen" == name && 0 < len(args) {
		if record, ok := args[0].(*MapVal); ok {
			keptCustom(record)
		}
	}
	f := &FuncVal{name: name, peg: args}
	f.site.sp = unsited
	return f
}

// keptCustom holds the expression as its text: one record, by reference or written here.
func keptCustom(record *MapVal) {
	custom, has := record.peg["custom"]
	if sv, ok := custom.(*ScalarVal); !has || (ok && KindCustom == sv.kind) {
		return
	}
	text := newScalar(KindCustom, custom.Canon())
	text.refusedIn = refusedIn(custom)
	record.peg["custom"] = liftAt(custom.vpath(), custom, text)
}

func (f *FuncVal) superior() Val { return top() }

// callName is the name the document called it by.
func (f *FuncVal) callName() string {
	if f.keyed {
		return "keyed"
	}
	return f.name
}

// A keyed() call is written under its own name, not as the match that
// carries it out, its default left out where it is `any`.
func (f *FuncVal) Canon() string {
	// The seal on a template that arrives is its bag's to write, as canon writes a literal's.
	if f.arrives || f.captured {
		return f.peg[0].Canon()
	}
	peg := f.peg
	if f.keyed {
		peg = peg[1:]
		if isTop(peg[2]) {
			peg = peg[:2]
		}
	}
	parts := make([]string, len(peg))
	for i, a := range peg {
		parts[i] = a.Canon()
	}
	called := f.callName() + "(" + strings.Join(parts, ",") + ")"
	if f.copyMade {
		return "copy(" + called + ")"
	}
	return called
}

func (f *FuncVal) Gen(ctx *Ctx) (any, error) {
	return nil, residueErr(ctx, f, "no_gen")
}

func captureSpelling(rv *RefVal) (string, bool) {
	parts := []string{}
	up := 0
	lead := true
	for _, p := range rv.peg {
		seg, isStr := p.(string)
		if !isStr {
			return "", false
		}
		if "." == seg {
			if !lead {
				return "", false
			}
			up++
			continue
		}
		lead = false
		parts = append(parts, seg)
	}
	rooted := rv.absolute || rv.filed
	if 0 == len(parts) || (rooted && 0 < up) {
		return "", false
	}
	segs := parts
	if rooted {
		segs = append(rv.scope(rv.path), parts...)
	}
	// Checked before the join, where a dot in a landing key would split into another node's address.
	if slices.ContainsFunc(segs, func(s string) bool { return !addrSegmentOK(s) }) {
		return "", false
	}
	if rooted {
		return "$." + strings.Join(segs, "."), true
	}
	return strings.Repeat(".", up+1) + strings.Join(segs, "."), true
}

// capture takes the address a path() call spells, once.
func (f *FuncVal) capture(ctx *Ctx) {
	if f.prepared {
		return
	}
	f.prepared = true
	unshared := slices.Clone(f.peg)
	for i, arg := range f.peg {
		spelling := ""
		ok := false
		if rv, isRef := arg.(*RefVal); isRef {
			spelling, ok = captureSpelling(rv)
		} else if sv, isScalar := arg.(*ScalarVal); isScalar &&
			KindString == sv.kind {
			spelling, ok = sv.peg.(string)
			spelling = textAddress(spelling)
		} else {
			continue
		}
		if _, aok := parseAddress(spelling); !ok || !aok {
			unshared[i] = makeNilErr(ctx, "path_address", f, arg)
			continue
		}
		pv := newPath(spelling)
		pv.site.sp, pv.site.spu, pv.site.url = f.site.sp, f.site.spu, f.site.url
		pv.site.src = f.site.src
		unshared[i] = pv
		f.captured = true
	}
	f.peg = unshared
}

// cjo places a bare `close()` last in a conjunct and a bare `open()`
// first (SealVal), and `gen()` after every other term, the late atoms
// included: canon writes it last, as it writes one that rides a value.
func (f *FuncVal) cjo() int {
	if 0 == len(f.peg) && ("close" == f.name || "open" == f.name) {
		return sealCjo("close" == f.name)
	}
	if "gen" == f.name {
		return 160000
	}
	return 99999
}

// passesCheck: what waits for its checks alone, and holds no map or list. A call whose value is its argument is made at
// once, and the checks meet what it meets. pref() has a value to prefer, which may yet be met by the check beside it.
func passesCheck(name string, v Val) bool {
	f, isFunc := v.(*FuncVal)
	if waitingCheck(v) && !pendingMust(v) || isFunc && keepsChecks(f) && !wrapsBag(f, true) {
		return true
	}
	kids, joined := heldBy(v), isConjunct(v)
	if _, choice := v.(*DisjunctVal); !joined && !choice {
		return false
	}
	return slices.ContainsFunc(kids, func(t Val) bool { return passesCheck(name, t) }) &&
		!slices.ContainsFunc(kids, func(t Val) bool {
			_, scalar := t.(*ScalarVal)
			return !passesCheck(name, t) && (DONE != t.Dc() || isBag(t) || joined && scalar && "pref" == name)
		})
}

// armsWait: a choice whose arms wait for their checks alone, or a must() over a path to one. A seal or a rider leaves
// the arms of a choice as they are, and pref() prefers what no check may yet refuse.
func armsWait(name string, v, written Val) bool {
	for "pref" != name && pendingMust(v) && readsPath(written) {
		v = v.(*ConstraintVal).pending.args[0]
	}
	d, choice := v.(*DisjunctVal)
	return choice && 1 < len(d.peg) && settledButChecks(v) && !holdsUnread(v) && !("pref" == name && prefMet(v))
}

func prefMet(v Val) bool {
	c, joined := v.(*ConjunctVal)
	return joined && slices.ContainsFunc(c.peg, isScalarVal) && slices.ContainsFunc(c.peg, waitingCheck) ||
		slices.ContainsFunc(heldBy(v), prefMet)
}

// readsPath: is what a call wraps, through the calls and musts around it, a path and no name? A name's body stands as
// written, and vet answers of it as evaluation does.
func readsPath(w Val) bool {
	for {
		if f, call := w.(*FuncVal); call && wrapperFuncs[f.name] && 0 < len(f.peg) {
			w = f.peg[0]
		} else if pendingMust(w) {
			w = w.(*ConstraintVal).pending.args[0]
		} else {
			r, isRef := w.(*RefVal)
			if !isRef {
				return false
			}
			_, named := r.aliasKey()
			return !named
		}
	}
}

// A must() holds a value of its own: no check alone.
func pendingMust(v Val) bool {
	c, ok := v.(*ConstraintVal)
	return ok && nil != c.pending && "must" == c.pending.atom
}

func passes(name string) bool {
	return "pref" == name || wrapperFuncs[name] && "hide" != name && "type" != name
}

func (f *FuncVal) Unify(peer Val, ctx *Ctx) Val {
	if peer == nil {
		peer = top()
	}
	if Val(f) == peer {
		return f
	}

	base := ctx.slot
	if base == nil {
		base = f.path
	}

	// One-argument parse meets its peer instead of resolving.
	if "parse" == f.name && 1 == len(f.peg) {
		return constrainParse(ctx, f, base, peer)
	}

	// Not resolved YET is not resolved to nothing.
	if "maybe" == f.name && !ctx.settle && !hits(ctx, f, base) {
		return residuate(f, base, peer)
	}

	if stagedFuncs[f.name] {
		var driven bool
		if "match" == f.name {
			driven = matchDrive(ctx, f, base, peer)
		} else {
			driven = stagedDrive(ctx, f, base)
		}
		// Nothing changes a scalar, so a match that chooses by one waits only in a default or read by place.
		due := (ctx.settle && !levelMoves(ctx, f, base)) ||
			("match" == f.name && isScalarVal(f.peg[0]) && !ctx.starred && !byPlace(f))
		ready := driven && due && ("filter" != f.name ||
			!(holdsRef(f.peg[1]) && unmade(ctx, base)) && !awaitsCall(ctx, f.peg[1], base, append(cp(base), "0")))
		if ready && "emit" == f.name {
			table := emitTable(ctx, f.peg, base)
			templates, refused := emitTemplates(table)
			if nil != refused {
				// A table that a path or a name reads may be one still to be made.
				ready = 2 > len(f.peg) || !isRef(f.peg[1]) || DONE == table.Dc() || ctx.still
			} else {
				ready = !slices.ContainsFunc(templates, func(t emitTemplate) bool {
					return awaitsCall(ctx, t.match, base, base)
				})
			}
		}
		if ready && "pack" == f.name {
			f.packed = packMembers(ctx, f.peg, base)
			ready = nil != f.packed
		}

		if !ready {
			if foldFuncs[f.name] {
				foldTried(ctx, f, base)
			}
			return residuate(f, base, peer)
		}
	}

	met := !isTop(peer) && !peer.Nil() && Val(f) != peer
	through := met && wrapsBag(f, false)

	if isTop(peer) && (f.mtype || f.mhide) {
		f.setDc(DONE)
		return f
	}

	if f.name == "path" {
		f.capture(ctx)
	}

	if f.name != "move" && f.name != "copy" {
		for i, arg := range f.peg {
			if generatorFuncs[f.name] && 0 < i {
				continue
			}
			repathArg(arg, base, ctx.settle)
		}
	}
	if "relate" == f.name && 0 < len(f.peg) {
		landPaths(f.peg[0], base)
		if rv, isPath := f.peg[0].(*RefVal); isPath {
			rv.template = true
		}
	}

	// Resolve operands into a scratch slice WITHOUT writing them back:
	// a stuck func keeps its original operands in canon (mirrors TS
	// FuncBaseVal/OpBaseVal, which only pass resolved args to resolve).
	var out Val = f
	pegdone := true
	newpeg := make([]Val, 0, len(f.peg))
	driven := !(f.name == "move" || f.name == "copy" || f.name == "maybe" || generatorFuncs[f.name])
	callWaits := false
	if !driven {
		newpeg = f.peg
	} else {
		for i, arg := range f.peg {
			na := arg
			if arg.Dc() != DONE {
				ctx.slot = base
				if 0 == i && foldFuncs[f.name] {
					saved, seen := ctx.argsnap, ctx.argseen
					ctx.argsnap, ctx.argseen = true, false
					na = unite(ctx, arg, top())
					ctx.argsnap, ctx.argseen = saved, seen
				} else if "type" == f.name || "hide" == f.name {
					na = ctx.setAside(func() Val { return unite(ctx, arg, top()) })
				} else {
					na = unite(ctx, arg, top())
				}
			}
			if na.Dc() != DONE && !("relate" == f.name && landsOnly(na)) &&
				!(ctx.awaits && 0 == i && (passes(f.name) && (passesCheck(f.name, na) || armsWait(f.name, na, arg)) ||
					underStar(ctx, f) && armsWait(f.name, na, arg))) {
				pegdone = false
			}
			newpeg = append(newpeg, na)
		}
	}

	if "super" == f.name && 0 < len(newpeg) {
		if _, isRec := newpeg[0].(*RecurseVal); isRec {
			pegdone = false
		}
	}

	// ABSENCE PROPAGATES, ahead of join's deferral.
	var absent Val
	if "maybe" != f.name {
		for _, a := range newpeg {
			if isAbsent(a) {
				absent = a
				break
			}
		}
	}

	if "join" == f.name && nil == absent && joinPending(ctx, newpeg) {
		pegdone = false
	}

	if met && !pegdone {
		if why, bag := offKind(f, peer); "" != why {
			ctx.slot = base
			return makeNilErr(ctx, why, bag, peer)
		}
	}

	// What the document can't settle in a sealed or ridden bag waits for what the bag meets, or to be left out.
	waits := (met || ctx.left) && !pegdone && !through && ctx.settle && wrapsBag(f, true) && !starHeld(ctx, f)
	through = through || waits
	if pegdone || (through && wrapSettled(newpeg, waits)) {
		if through {
			newpeg = append([]Val{openWrap(ctx, base, newpeg[0], waits)}, newpeg[1:]...)
		}
		written := newpeg
		if "maybe" == f.name && holdsRelative(f.peg[0]) {
			// Taken first, as a choice decides its arms in place.
			written = []Val{instanceClone(f.peg[0], f.peg[0].vpath())}
		}
		result := absent
		// A call over a key that waits for its place waits with it, as any value.
		if nil == result && !slices.ContainsFunc(newpeg, Val.Nil) &&
			slices.ContainsFunc(newpeg, func(a Val) bool { return holds(a, Val.isUnplaced) }) {
			w := newTop()
			w.unplaced = true
			result = w
		}
		if nil == result {
			result = sigRefuse(ctx, f, newpeg)
		}
		if nil == result {
			result = placed(f, newpeg, f.resolve(ctx, base, newpeg))
		}
		// A call that finds as it's made that it still has to wait answers itself.
		if Val(f) == result {
			return residuate(f, base, peer)
		}
		read := newpeg
		if generatorFuncs[f.name] {
			read = newpeg[:1]
		}
		if n, refused := result.(*NilVal); refused && !slices.ContainsFunc(read, Val.Nil) {
			n.overKind = n.overKind || slices.ContainsFunc(read, func(a Val) bool { return !given(a) })
		}
		if f.copyMade && !result.Nil() {
			result = plainCopy(instanceClone(result, cp(base)), false)
		}
		callWaits = "maybe" == f.name && f.waits
		if isTop(peer) && (callWaits || DONE == result.Dc()) {
			// The TOP peer is DROPPED as the unit it is. Mirrors the
			// same guard in ts/src/val/FuncBaseVal.ts.
			out = result
		} else {
			ctx.slot = base
			out = unite(ctx, result, peer)
		}
		propagateMarks(f, out)
		// A conflict with a template that arrives keeps its own place (ruling 119).
		refused, _ := out.(*NilVal)
		if nil == refused || !(f.arrives || refused.ownPlace || waits) {
			// A meet with the root's declaring map lands at the root.
			home := f.path
			if pm, ok := peer.(*MapVal); ok && 0 < len(pm.aliasKeys) {
				home = pm.path
			}
			out.setvpath(cp(home))
			// A rider's value is its argument, and a link's its address, written where it is.
			if !(ridesCall(f.name) || answersAt(f, out)) || out.pos() < 0 {
				out.setPos(f.site.sp)
				out.setPosu(f.site.spu)
				out.setSrcurl(f.site.url)
				out.setSrctext(f.srctext())
			}
		}
		if driven || generatorFuncs[f.name] || ("maybe" == f.name && !(callWaits && DONE != out.Dc())) {
			out = rereadCall(out, chosenBy(f, written), peer, func() Val {
				nf := newFunc(f.name, written)
				nf.declared, nf.keyed, nf.mtype, nf.mhide = f.declared, f.keyed, f.mtype, f.mhide
				nf.arrives, nf.copyMade = f.arrives, f.copyMade
				nf.path, nf.site = cp(f.path), f.site
				return nf
			}, f.name)
		}
	} else if isTop(peer) {
		f.notdone()
		nf := newFunc(f.name, newpeg)
		nf.declared, nf.keyed, nf.arrives, nf.copyMade = f.declared, f.keyed, f.arrives, f.copyMade
		nf.path = cp(f.path)
		nf.dc = f.dc
		nf.site.sp, nf.site.spu, nf.site.url = f.site.sp, f.site.spu, f.site.url
		nf.site.src = f.site.src
		nf.spr = f.spr
		// A mark on an argument stays there: a call marked before it's made would be left unmade.
		nf.mtype, nf.mhide = f.mtype, f.mhide
		nf.stuck = ctx.settle && pendingMarkWrapper(f) && 0 < len(newpeg) && newpeg[0].Canon() == f.peg[0].Canon()
		out = nf
	} else if peer.Nil() {
		f.notdone()
		out = peer
	} else {
		f.notdone()
		out = waitingMeet(f, peer, f.path)
	}

	// What holds a recursion is taken once the document settles, as maybe() takes it.
	if "match" == f.name && !ctx.settle && holdsRecurse(out) {
		return residuate(f, base, peer)
	}

	// A path or a call that still waits keeps its maybe(), which forgives it once it's read, and so does
	// whatever still waits in a check's argument, which the check reads.
	if (callWaits || ("maybe" == f.name && (ctx.checkArg || unsure(out)))) && DONE != out.Dc() && !out.Nil() {
		return residuate(f, base, peer)
	}

	if out.Dc() != DONE {
		out.setDc(f.dc + 1)
	}
	return out
}

// residuate holds a call that cannot answer yet. The conjunct carries
// the call's own path, or a finding on it names the meet's root.
func residuate(f *FuncVal, base []string, peer Val) Val {
	f.notdone()
	switch {
	case isTop(peer):
		return clonePath(f, overlayPath(base, f.path))
	case peer.Nil():
		return peer
	default:
		if pf, ok := peer.(*FuncVal); ok && pf.name == f.name &&
			pathEq(pf.path, f.path) && pf.Canon() == f.Canon() {
			return f
		}
		return waitingMeet(f, peer, f.path)
	}
}

func pathEq(a, b []string) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i] != b[i] {
			return false
		}
	}
	return true
}

// resolve dispatches to the named function's implementation. base is
// the location the func is being driven at (see Unify) — resolution
// clones re-path to it, mirroring the ctx-path clones in TS.
func (f *FuncVal) resolve(ctx *Ctx, base []string, args []Val) Val {
	switch f.name {
	case "upper":
		return upperLower(ctx, f, args, true)
	case "lower":
		return upperLower(ctx, f, args, false)
	case "copy":
		if len(args) == 0 {
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		return plainCopy(clonePath(args[0], cp(base)), false)
	case "key":
		return keyFunc(ctx, f, base)
	case "index":
		return indexFunc(ctx, f, base)
	case "pack":
		return packFunc(ctx, f, base, args)
	case "each":
		return eachFunc(ctx, f, base, args)
	case "apply":
		if len(args) < 2 { //coverage:ignore arity {2,2} is refused at parse
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		return applyFunc(base, args)
	case "filter":
		return filterFunc(ctx, f, base, args)
	case "outer":
		return outerFunc(ctx, f, args)
	case "match":
		return matchFunc(ctx, f, base, args)
	case "emit":
		return emitFunc(ctx, f, base, args)
	case "esc":
		return escFunc(ctx, f, args)
	case "usc":
		return uscFunc(ctx, f, args)
	case "encode":
		return encodeFunc(ctx, f, args)
	case "decode":
		return decodeFunc(ctx, f, args)
	case "rep":
		return repFunc(ctx, f, args)
	case "split":
		return splitFunc(ctx, f, base, args)
	case "add", "sub", "mul", "div", "mod", "rem":
		// resolve is only reached once every argument has settled, so
		// arith may name a bad operand rather than waiting for it.
		if len(args) < 2 { //coverage:ignore arity {2,2} is refused at parse
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		return arith(ctx, f.name, f, args[0], args[1])
	case "sum", "least", "greatest":
		if len(args) < 1 { //coverage:ignore arity {1,1} is refused at parse
			// UNREACHABLE, and kept for the reason the arithmetic guard
			// above is: without it the index would PANIC rather than
			// report.
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		return aggregate(ctx, f.name, f, base, args[0])
	case "pick":
		if len(args) < 2 { //coverage:ignore arity {2,2} is refused at parse
			// UNREACHABLE, and kept for the reason the guards above are.
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		return project(ctx, f, base, args[0], args[1])
	case "at":
		return atFunc(ctx, f, base, args)
	case "range":
		return rangeFunc(ctx, f, base, args)
	case "maybe":
		if len(args) < 1 { //coverage:ignore arity {1,1} is refused at parse
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		return forgive(ctx, f, base, args[0])
	case "sort":
		if len(args) < 1 { //coverage:ignore arity {1,3} is refused at parse
			// UNREACHABLE, and kept for the reason the guards above are.
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		return order(ctx, f, base, args[0], argAt(args, 1), argAt(args, 2))
	case "nom":
		return nomFunc(ctx, f, args)
	case "translate":
		return translateFunc(ctx, f, args)
	case "project", "folder", "file", "content", "line", "fragment",
		"slot", "inject", "copyfiles", "listitems":
		return cmpFunc(ctx, f, args)
	case "abnf":
		if len(args) < 1 { //coverage:ignore arity is refused at parse
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		return grammarSource(ctx, f, args[0])
	case "parse":
		if len(args) < 2 { //coverage:ignore the 1-arg form returns from Unify
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		return applyGrammar(ctx, f, args[0], args[1])
	case "join":
		if len(args) < 1 { //coverage:ignore arity {1,2} is refused at parse
			// UNREACHABLE, and kept for the reason the guards above are.
			return makeNilErr(ctx, "invalid-arg", f, nil)
		}
		// The separator is nil when the call wrote only the bag, which
		// is what makes join(coll) concatenation.
		var sep Val
		if 1 < len(args) {
			sep = args[1]
		}
		return joinBag(ctx, f, base, args[0], sep)
	case "pref":
		if len(args) == 0 {
			return makeNilErr(ctx, "arg", f, nil)
		}
		return walkPref(clonePath(args[0], cp(base)), f.site)
	case "type":
		if len(args) == 0 {
			return makeNilErr(ctx, "arg", f, nil)
		}
		if args[0].Nil() {
			return args[0]
		}
		out := clonePath(args[0], cp(base))
		setMarks(out, true, false)
		return out
	case "hide":
		if len(args) == 0 {
			return makeNilErr(ctx, "arg", f, nil)
		}
		if args[0].Nil() {
			return args[0]
		}
		out := clonePath(args[0], cp(base))
		setMarks(out, false, true)
		return out
	case "close":
		return setClosed(ctx, f, args, true)
	case "open":
		return setClosed(ctx, f, args, false)
	case "path":
		if len(args) == 0 {
			k := newScalarKind(KindPath)
			k.site.sp, k.site.spu, k.site.url = f.site.sp, f.site.spu, f.site.url
			k.site.src = f.site.src
			k.path = f.path
			return k
		}
		if sv, ok := args[0].(*ScalarVal); ok {
			if KindPath == sv.kind {
				return sv
			}
			if KindString == sv.kind {
				str, _ := sv.peg.(string)
				str = textAddress(str)
				if _, aok := parseAddress(str); !aok {
					return makeNilErr(ctx, "path_address", f, args[0])
				}
				pv := newPath(str)
				pv.site.sp, pv.site.spu, pv.site.url = f.site.sp, f.site.spu, f.site.url
				pv.site.src = f.site.src
				return pv
			}
		}
		if args[0].Nil() {
			return args[0]
		}
		return makeNilErr(ctx, "invalid-arg", f, nil)
	case "deprecate":
		// G3 phase 4: unification-transparent — the result IS the
		// argument, with the record riding it (base.deprec). A nil
		// argument is returned unchanged (refusal over corruption, D7).
		if len(args) == 0 {
			return makeNilErr(ctx, "arg", f, nil)
		}
		if args[0].Nil() {
			return args[0]
		}
		out := clonePath(args[0], cp(base))
		rec := map[string][]string{}
		if len(args) > 1 {
			if m, ok := args[1].(*MapVal); ok {
				// The record's whole vocabulary; other keys are DROPPED
				// (see DEPRECATION_KEYS in ts/src/val/DeprecateFuncVal.ts).
				for _, key := range []string{"msg", "use", "since"} {
					if sv, ok := m.peg[key].(*ScalarVal); ok && KindString == sv.kind {
						if str, ok := sv.peg.(string); ok {
							rec[key] = []string{str}
						}
					}
				}
			}
		}
		// A second record on a deprecated value joins the first.
		out.setDeprecRec(unionRiders(sameString, out.deprecRec(), rec))
		return out
	case "ident":
		if !f.declared {
			return makeNilErr(ctx, "ident_place", f, nil)
		}
		if args[0].Nil() {
			return args[0]
		}
		rec, ok := identRecord(args[1])
		if !ok {
			return makeNilErrFull(ctx, "func_arg", f, args[1], "", map[string]string{
				"func": "ident",
				"sig":  renderSig(funcSig["ident"]),
				"arg":  "r",
				"argn": "2",
				"got":  args[1].Canon(),
			})
		}
		out := clonePath(args[0], cp(base))
		out.setIdentRec(unionRiders(valCanon, out.identRec(), rec))
		return out
	case "gen":
		// `any` carrying the record, which every meet takes to its
		// result. No option is no record, and a string is the form.
		if args[0].Nil() {
			return args[0]
		}
		spec := args[0]
		if sv, ok := spec.(*ScalarVal); ok && KindString == sv.kind {
			form := newMap()
			form.set("form", newString(sv.peg.(string)))
			spec = liftAt(sv.vpath(), sv, form)
		}
		rec, isMap := spec.(*MapVal)
		if isMap {
			if text, ok := rec.peg["custom"].(*ScalarVal); ok && nil != text.refusedIn {
				n := *text.refusedIn.nil
				n.path = append(append(cp(f.path), "custom"), text.refusedIn.path...)
				n.ownPlace = true
				ctx.adderr(&n)
				return &n
			}
		}
		if !isMap || !isData(rec) {
			return makeNilErrFull(ctx, "func_arg", f, args[0], "", map[string]string{
				"func": "gen",
				"sig":  renderSig(funcSig["gen"]),
				"arg":  "spec",
				"argn": "1",
				"got":  args[0].Canon(),
			})
		}
		out := top()
		if 0 < len(rec.keys) {
			// A record the call does not own is copied: a reference shares it.
			if sv, ok := rec.peg["custom"].(*ScalarVal); ok && KindCustom != sv.kind {
				rec = clonePath(rec, rec.vpath()).(*MapVal)
				keptCustom(rec)
			}
			out.setGenRec(rec, nil)
		}
		return out
	case "meta":
		if args[0].Nil() {
			return args[0]
		}
		recs := []map[string][]Val{}
		for i, r := range args[1:] {
			rec, ok := metaRecord(r)
			if !ok {
				return makeNilErrFull(ctx, "func_arg", f, r, "", map[string]string{
					"func": "meta",
					"sig":  renderSig(funcSig["meta"]),
					"arg":  "r",
					"argn": itoa(i + 2),
					"got":  r.Canon(),
				})
			}
			recs = append(recs, rec)
		}
		out := clonePath(args[0], cp(base))
		if meta := unionRiders(valCanon, append([]map[string][]Val{out.metaRec()}, recs...)...); 0 < len(meta) {
			out.setMetaRec(meta)
		}
		return out
	case "acyclic", "inverse":
		invname := ""
		if "inverse" == f.name {
			// The mirroring predicate is a NAME -- D-1, spelled bare
			// or quoted. A relation is a vocabulary term, not an
			// address.
			var ok bool
			invname, ok = predicateName(unpref(args[0]))
			if !ok {
				if namesKind("inverse", 0, unpref(args[0])) {
					return makeNilErr(ctx, "name_kind", f, unpref(args[0]))
				}
				return makeNilErrFull(ctx, "inverse_name", f, nil, "inverse", nil)
			}
		}
		d := &declRecord{acyclic: "acyclic" == f.name}
		if "" != invname {
			d.inverses = []string{invname}
		}
		out := newGraphAtom(d)
		out.site.sp, out.site.spu, out.site.url, out.site.src = f.site.sp, f.site.spu, f.site.url, f.site.src
		out.path = cp(base)
		return out
	case "relate":
		// RELATIONS.0.md §3.2: the relation constraint, sited on the
		// field. Mirrors RelateFuncVal.resolve in
		// ts/src/val/RelateFuncVal.ts.
		var rt Val
		if 0 < len(args) {
			rt = args[0]
		}
		out := newRelate(rt)
		out.site.sp, out.site.spu, out.site.url, out.site.src = f.site.sp, f.site.spu, f.site.url, f.site.src
		out.path = cp(base)
		return out
	case "super":
		return superOf(cp(base), args[0])
	case "move":
		if len(args) == 0 {
			return makeNilErr(ctx, "arg", f, nil)
		}
		// What is moved away is the value a path names, a rider, a mark or a seal around the path read through.
		src := instanceClone(args[0], cp(base))
		named := src
		for {
			w, ok := named.(*FuncVal)
			if !ok || !wrapperFuncs[w.name] || 0 == len(w.peg) {
				break
			}
			named = w.peg[0]
		}
		if rv, ok := named.(*RefVal); ok {
			rv.hideFound = true
		}
		nf := newFunc("pref", []Val{src})
		nf.path = cp(base)
		nf.site.sp = f.site.sp
		return nf
	}
	if t := scalarTypeNamed(f.name); nil != t {
		return typedCall(ctx, f, t, args)
	}
	return makeNilErr(ctx, "func:"+f.name, f, nil)
}

func superOf(path []string, v Val) Val {
	return liftBy(nil, false, path, v)
}

// Under vet, open calls around a default's members while a check waits for data.
func liftBy(ctx *Ctx, deep bool, path []string, v Val) Val {
	in := ctx
	if !deep {
		in = nil
	}
	switch tv := v.(type) {

	// A failed argument is the failure: super(1 & 2) reports the
	// conflict, it does not type it.
	case *NilVal:
		return v

	case *RecurseVal:
		nf := newFunc("super", []Val{clonePath(tv, cp(path))})
		nf.path = cp(path)
		nf.site.sp, nf.site.spu, nf.site.url, nf.site.src = tv.site.sp, tv.site.spu, tv.site.url, tv.site.src
		return nf

	case *MapVal:
		out := newMap()
		out.path = cp(path)
		out.site.sp, out.site.spu, out.site.url, out.site.src = tv.site.sp, tv.site.spu, tv.site.url, tv.site.src
		out.closed, out.dirSealed = tv.closed, tv.dirSealed
		out.optional = append([]string{}, tv.optional...)
		if tv.spread != nil {
			out.spread = superTemplate(append(cp(path), "&"), tv.spread)
		}
		for _, k := range tv.keys {
			out.set(k, liftBy(in, deep, append(cp(path), k), tv.peg[k]))
		}
		return out

	case *ListVal:
		elems := make([]Val, 0, len(tv.peg))
		for i, e := range tv.peg {
			elems = append(elems, liftBy(in, deep, append(cp(path), itoa(i)), e))
		}
		out := newList(elems)
		out.path = cp(path)
		out.site.sp, out.site.spu, out.site.url, out.site.src = tv.site.sp, tv.site.spu, tv.site.url, tv.site.src
		out.closed, out.dirSealed = tv.closed, tv.dirSealed
		if tv.spread != nil {
			out.spread = superTemplate(append(cp(path), "&"), tv.spread)
		}
		return out

	case *PrefVal:
		return liftBy(ctx, deep, path, tv.peg)

	case *DisjunctVal:
		arms := make([]Val, 0, len(tv.peg))
		seen := map[string]bool{}
		for _, a := range tv.peg {
			lift := liftBy(in, deep, path, a)
			if isTop(lift) {
				return liftAt(path, tv, top())
			}
			c := lift.Canon()
			if !seen[c] {
				seen[c] = true
				arms = append(arms, lift)
			}
		}
		if 1 == len(arms) {
			return liftAt(path, tv, arms[0])
		}
		out := newDisjunct(arms)
		out.path = cp(path)
		out.site.sp, out.site.spu, out.site.url, out.site.src = tv.site.sp, tv.site.spu, tv.site.url, tv.site.src
		return out

	// A check that waits for the data beside a kind lifts as that kind does.
	case *ConjunctVal:
		if nil != ctx && (deep || !slices.ContainsFunc(tv.peg, awaitedCheck)) {
			var out Val = top()
			for _, term := range tv.peg {
				if !awaitedCheck(term) {
					out = unite(ctx, out, liftBy(ctx, deep, path, term))
				}
			}
			return out
		}
		if slices.ContainsFunc(tv.peg, awaitedCheck) {
			for _, term := range tv.peg {
				if l := superOf(path, term); !awaitedCheck(term) && !isTop(l) {
					return l
				}
			}
		}

	case *ConstraintVal:
		if tv.kind != KindTop {
			return liftAt(path, tv, newScalarKind(tv.kind))
		}
		if "number" == tv.domain {
			return liftAt(path, tv, newScalarKind(KindNumber))
		}
		if "string" == tv.domain {
			return liftAt(path, tv, newScalarKind(KindString))
		}
		return liftAt(path, tv, top())

	case *FuncVal, *PlusOpVal:
		if _, call := v.(*FuncVal); call && nil != ctx {
			opened := openWrap(ctx, path, v, true)
			f, unmade := opened.(*FuncVal)
			if !unmade {
				return liftBy(in, deep, path, opened)
			}
			// A wrapper still unmade around a starred value lifts as that value does, and a mark as what it marks.
			if wrapperFuncs[f.name] && 0 < len(f.peg) {
				_, starred := f.peg[0].(*PrefVal)
				if starred || deep && "close" != f.name && "open" != f.name {
					return liftBy(ctx, deep, path, f.peg[0])
				}
			}
			// A maybe() still to be made lifts as what it reads.
			if deep && "maybe" == f.name && 1 == len(f.peg) {
				if read := trialUnify(ctx, instanceClone(f.peg[0], cp(path)), top()); nil != read {
					return liftBy(ctx, deep, path, read)
				}
			}
			return liftAt(path, opened, top())
		}
		return liftAt(path, v, top())

	// A kind argument climbs the KIND lattice -- super(integer) and
	// super(float) are `number`, super(number) is top. The struct's
	// own superior() cannot answer this: it is also PrefVal's
	// narrowing gate and must stay top there.
	case *ScalarKindVal:
		if p, has := kindParent(tv.kind); has {
			return liftAt(path, tv, newScalarKind(p))
		}
		return liftAt(path, tv, top())
	}

	// The lattice primitive answers for the forms it always served: a
	// concrete scalar lifts to its leaf kind, and top to itself. Where
	// it has no meaningful answer (superior() defaults to top), top is
	// the honest remainder.
	if sup := v.superior(); sup != nil && !isTop(sup) {
		return liftAt(path, v, sup)
	}
	return liftAt(path, v, top())
}

// A template written as `close(t)` lifts as `t` does, sealed still (ruling 105).
func superTemplate(path []string, t Val) Val {
	if f, ok := t.(*FuncVal); ok && "close" == f.name && 1 == len(f.peg) {
		lifted := newFunc("close", []Val{superOf(path, f.peg[0])})
		lifted.arrives = f.arrives
		return liftAt(path, t, lifted)
	}
	return superOf(path, t)
}

// A leaf super makes stands where the value it lifts did, as a container does.
func liftAt(path []string, v Val, out Val) Val {
	out.setvpath(cp(path))
	out.setPos(v.pos())
	out.setPosu(v.posu())
	out.setSrcurl(v.srcurl())
	out.setSrctext(v.srctext())
	return out
}

func caseUpper(s string) string {
	return cases.Upper(language.Und).String(s)
}

func caseLower(s string) string {
	return cases.Lower(language.Und).String(s)
}

func caseSpan(n, start, length int) (int, int) {
	span := length
	// Clamped to the string before it is added: a length near the int64
	// limit would otherwise wrap the end below the start.
	if span < 0 || span > n {
		span = n
	}
	if 0 <= start {
		lo := start
		if lo > n {
			lo = n
		}
		hi := lo + span
		if hi > n {
			hi = n
		}
		return lo, hi
	}
	// No `hi > n` clamp: start is negative here, so n+start is below n
	// by construction and the clamp could never fire.
	hi := n + start
	if hi < 0 {
		hi = 0
	}
	lo := hi - span
	if lo < 0 {
		lo = 0
	}
	return lo, hi
}

func caseRange(text string, start, length int, up bool) string {
	rs := []rune(text)
	lo, hi := caseSpan(len(rs), start, length)
	if hi <= lo {
		return text
	}
	mid := string(rs[lo:hi])
	if up {
		mid = caseUpper(mid)
	} else {
		mid = caseLower(mid)
	}
	return string(rs[:lo]) + mid + string(rs[hi:])
}

// The integer a range argument carries. present is false for an absent
// argument (they are optional); ok is false when the value is there but
// is not an integer index.
func rangeArg(args []Val, i int) (n int, present bool, ok bool) {
	if i >= len(args) || args[i] == nil {
		return 0, false, true
	}
	// ONE REFUSAL for every way an argument can fail to be an index: not
	// a scalar at all (a choice reaches here, the signature gate
	// having nothing to check), a scalar of another kind, or a
	// biginteger too large to be a position in a string.
	if sv, isScalar := unpref(args[i]).(*ScalarVal); isScalar {
		switch sv.kind {
		case KindInteger:
			return int(sv.peg.(int64)), true, true
		case KindBigInteger:
			if bi := sv.peg.(*big.Int); bi.IsInt64() {
				return int(bi.Int64()), true, true
			}
		}
	}
	return 0, true, false
}

// An argument that is no text or number refuses the call, as written.
func upperLower(ctx *Ctx, f *FuncVal, args []Val, up bool) Val {
	if len(args) == 0 {
		return makeNilErr(ctx, "arg", nil, nil)
	}
	sv, ok := unpref(args[0]).(*ScalarVal)
	// THE RANGE (caseSpan/caseRange above). Refused on a NUMBER, where a
	// run of characters means nothing -- the numeric arm below is a
	// ceiling or a floor, not a case mapping.
	start, hasStart, startOK := rangeArg(args, 1)
	length, hasLen, lenOK := rangeArg(args, 2)
	ranged := hasStart || hasLen
	if ranged && (!startOK || !lenOK || !ok || sv.kind != KindString) {
		return makeNilErr(ctx, "invalid-arg", args[0], nil)
	}
	if !ok {
		return makeNilErr(ctx, "invalid-arg", f, nil)
	}
	if !hasLen {
		length = -1
	}

	switch sv.kind {
	case KindString:
		s := sv.peg.(string)
		return newString(caseRange(s, start, length, up))
	case KindInteger, KindFloat:
		var fv float64
		if sv.kind == KindInteger {
			fv = float64(sv.peg.(int64))
		} else {
			fv = sv.peg.(float64)
		}
		res := math.Floor(fv)
		if up {
			res = math.Ceil(fv)
		}
		if sv.kind == KindInteger && isIntegerKind(res, "") {
			return newInteger(int64(res))
		}
		return newFloat(res)
	case KindBigInteger:
		// An exact integer is its own ceiling and floor, rebuilt so that
		// the result has its own peg, as every other branch's does.
		return newBigInteger(new(big.Int).Set(sv.peg.(*big.Int)))
	case KindBigDecimal:
		// Exact ceiling/floor by coefficient arithmetic (D6) — no
		// float64 goes near it — keeping the argument's BIGDECIMAL kind
		// (R5), so upper(0d1.1) is `0d2.0` and not `0d2`.
		return newBigDecimal(sv.peg.(*Decimal).ceilFloor(up))
	}
	return makeNilErr(ctx, "invalid-arg", f, nil)
}

func setClosed(ctx *Ctx, f *FuncVal, args []Val, closed bool) Val {
	if len(args) == 0 {
		s := newSeal(closed)
		s.site.sp, s.site.spu, s.site.url = f.site.sp, f.site.spu, f.site.url
		s.site.src = f.site.src
		s.path = f.path
		return s
	}
	if f.arrives {
		return sealChild(args[0], false, true)
	}
	sealBag(args[0], closed, false, closed)
	return args[0]
}

// levelMoves is whether the position key() or index() reads may still move.
func levelMoves(ctx *Ctx, f *FuncVal, base []string) bool {
	if 0 == len(ctx.undecided) || ("key" != f.name && "index" != f.name) {
		return false
	}
	here, idx, ok := levelRead(f, base)
	return ok && ctx.movesAt(here, idx)
}

// levelRead is the path a level is read in and its place there: a bad level has none.
func levelRead(f *FuncVal, base []string) ([]string, int, bool) {
	move := 1
	if len(f.peg) > 0 {
		sv, ok := f.peg[0].(*ScalarVal)
		if !ok {
			return nil, 0, false
		}
		switch sv.kind {
		case KindInteger:
			move = int(sv.peg.(int64))
		case KindBigInteger:
			// A level far outside the path simply misses, whatever its kind, so one
			// that does not fit an int is clamped to something as far out.
			b := sv.peg.(*big.Int)
			if b.IsInt64() {
				move = int(b.Int64())
			} else {
				move = -1
			}
		default:
			return nil, 0, false
		}
	}
	here := f.path
	if len(base) > len(here) {
		here = base
	}
	return here, len(here) - (1 + move), true
}

// keyLevel is that place, and whether it waits, or the refusal of a bad level.
func keyLevel(ctx *Ctx, f *FuncVal, base []string) ([]string, int, bool, Val) {
	here, idx, ok := levelRead(f, base)
	if !ok {
		return nil, 0, false, makeNilErr(ctx, "key_level", f, nil)
	}
	// A key that climbs out of a declaration's body waits for the use that places it.
	root, isMap := ctx.root.(*MapVal)
	waits := isMap && idx <= 0 && 0 < len(here) && root.isAliasKey(here[0])
	return here, idx, waits, nil
}

func keyFunc(ctx *Ctx, f *FuncVal, base []string) Val {
	here, idx, waits, bad := keyLevel(ctx, f, base)
	if nil != bad {
		return bad
	}
	var out Val
	if waits {
		k := newScalarKind(KindString)
		k.emptyOk = true
		k.unplaced = true
		out = k
	} else {
		key := ""
		if idx >= 0 && idx < len(here) {
			key = here[idx]
		}
		out = newString(key)
	}
	// A copy reads its key again where it stands (ruling 22).
	out.setRereads([]Val{f})
	return out
}

func walkPref(v Val, call site) Val {
	switch n := v.(type) {
	case *ScalarVal:
		return madePref(n, n.path, call)
	case *PrefVal:
		return madePref(n, n.path, call)
	case *MapVal:
		for _, k := range n.keys {
			n.peg[k] = walkPref(n.peg[k], call)
		}
		return n
	case *ListVal:
		for i := range n.peg {
			n.peg[i] = walkPref(n.peg[i], call)
		}
		return n
	case *DisjunctVal:
		for i := range n.peg {
			n.peg[i] = walkPref(n.peg[i], call)
		}
		return n
	case *ConjunctVal:
		for i := range n.peg {
			n.peg[i] = walkPref(n.peg[i], call)
		}
		return n
	}
	return v
}

// A preference pref() makes stands where its value does, sited at the call.
func madePref(v Val, path []string, call site) *PrefVal {
	p := newPref(v)
	p.path = cp(path)
	p.site = call
	p.resuper()
	return p
}

// awaitedCheck: a check that vet left waiting for the data.
func awaitedCheck(v Val) bool {
	c, ok := v.(*ConstraintVal)
	return ok && nil != c.pending && c.awaited
}

// starHeld: a mark that is a default's own value: vet doesn't open it for its checks, as evaluation has none waiting.
func starHeld(ctx *Ctx, f *FuncVal) bool {
	if !ctx.awaits || ("hide" != f.name && "type" != f.name) {
		return false
	}
	_, held := ctx.armAt[strings.Join(f.path, "\x00")]
	return held
}

// underStar: a mark in a default's value. Around a choice whose arms wait it's made at once, as a seal is, so that the
// default dies where no arm takes the data.
func underStar(ctx *Ctx, f *FuncVal) bool {
	if !ctx.awaits || ("hide" != f.name && "type" != f.name) {
		return false
	}
	for n := len(f.path); 0 <= n; n-- {
		if _, held := ctx.armAt[strings.Join(f.path[:n], "\x00")]; held {
			return true
		}
	}
	return false
}
