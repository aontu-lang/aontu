/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"regexp"
	"slices"
	"sync"
)

// sigArm is one member of a declared choice, or a declared value that
// is no choice. Its kind says how sigArmFits reads it: "top",
// "scalar", "map", "list", "constraint" or "other".
type sigArm struct {
	kind string
	val  Val
}

// sigDeclared is the aontu value an argument slot declares. Every
// caller shares it, so it is only read. Twin of ts/src/sigval.ts.
type sigDeclared struct {
	text string
	val  Val
	arms []sigArm
	top  bool
}

// sigParse is set by init, since the parser's own tables derive from
// `funcSig` and an initialiser naming the parser would be a cycle.
var sigParse func(text string) (Val, error)

func init() {
	sigParse = func(text string) (Val, error) {
		return parseWithTrust(text, "", "", "", &trustSink{none: true}, false, maxUniteDepth)
	}
}

var sigValues sync.Map

// A string is taken whole, so no call is read in it.
var sigCall = regexp.MustCompile(`"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|([a-z][a-z0-9]*) *\(`)

const sigHolds = "holds what a declaration can't"

// A bad declaration is a build defect, so produceSig panics.
func sigRefused(text, why string) string {
	return sigBad("a declared value "+why, text).Error()
}

func sigValue(text string) *sigDeclared {
	decl, made := sigValues.Load(text)
	if !made {
		decl, _ = sigValues.LoadOrStore(text, produceSig(text))
	}
	return decl.(*sigDeclared)
}

func produceSig(text string) *sigDeclared {
	if sigAsks(text, text, map[string]bool{}) {
		panic(sigRefused(text, "asks for itself"))
	}
	v, err := sigParse(text)
	// Text that holds nothing reads as a map with no place.
	if m, ok := v.(*MapVal); nil != err || (ok && 0 == len(m.keys) && unsited == m.pos()) {
		panic(sigRefused(text, "does not parse"))
	}
	if !sigDeclarable(v) {
		panic(sigRefused(text, sigHolds))
	}
	sigWalk(v, func(n Val) bool {
		n.setPos(unsited)
		n.setSrctext("")
		return true
	})

	ctx := trialCtx(nil)
	v = trialMeet(ctx, v, top())
	if DONE != v.Dc() || v.Nil() || 0 < len(ctx.err) {
		panic(sigRefused(text, "does not settle"))
	}

	out := &sigDeclared{text: text, val: v}
	members := []Val{v}
	if d, ok := v.(*DisjunctVal); ok {
		members = d.peg
	}
	for _, m := range members {
		kind := sigArmKind(m)
		if "" == kind {
			panic(sigRefused(text, sigHolds))
		}
		out.arms = append(out.arms, sigArm{kind: kind, val: m})
		out.top = out.top || "top" == kind
	}
	return out
}

// sigAsks is whether producing `from` would ask for `text`, through the
// slots of the functions it calls.
func sigAsks(from, text string, seen map[string]bool) bool {
	for _, call := range sigCall.FindAllStringSubmatch(from, -1) {
		sig, ok := funcSig[call[1]]
		if !ok {
			continue
		}
		for _, slot := range sigTexts(sig) {
			if text == slot {
				return true
			}
			if !seen[slot] {
				seen[slot] = true
				if sigAsks(slot, text, seen) {
					return true
				}
			}
		}
	}
	return false
}

func sigTexts(sig *FuncSig) []string {
	out := []string{}
	for _, a := range sig.Args {
		if nil == a.Group {
			out = append(out, a.Type)
		}
		for _, g := range a.Group {
			out = append(out, g.Type)
		}
	}
	return out
}

// Read as parsed, since a call settles to its answer.
func sigDeclarable(v Val) bool {
	fits := true
	sigWalk(v, func(n Val) bool {
		switch t := n.(type) {
		case *TopVal, *ScalarVal, *ScalarKindVal, *MapKindVal, *ListKindVal, *ConstraintKindVal,
			*EmptyVal, *ListVal, *ConjunctVal, *DisjunctVal:
		case *MapVal:
			fits = fits && 0 == len(t.aliasKeys)
		case *ConstraintVal:
			fits = fits && "" == t.invalid
		default:
			fits = false
		}
		return fits
	})
	return fits
}

// sigWalk also reaches a constraint's arguments, which are its members
// in TypeScript and which walkVals passes by.
func sigWalk(v Val, visit func(Val) bool) {
	seen := map[Val]bool{}
	var each func(Val) bool
	each = func(n Val) bool {
		if !visit(n) {
			return false
		}
		for _, w := range unwalked(n) {
			walkVals(w, each, seen)
		}
		return true
	}
	walkVals(v, each, seen)
}

// sigArmKind is the kind of a settled arm, or "" where no slot may
// declare it.
func sigArmKind(v Val) string {
	switch v.(type) {
	case *TopVal:
		return "top"
	case *ScalarKindVal:
		return "scalar"
	case *MapKindVal:
		return "map"
	case *ListKindVal:
		return "list"
	}
	// No settled value meets the bare kind, so it asks for no trial.
	if k, ok := v.(*ConstraintKindVal); ok && nil == k.held {
		return "constraint"
	}
	if sigScalarOnly(v) {
		return "other"
	}
	return ""
}

func sigScalarOnly(v Val) bool {
	switch n := v.(type) {
	case *ScalarKindVal, *ScalarVal, *EmptyVal:
		return true
	case *ConstraintVal:
		return "" != n.domain
	case *ConjunctVal:
		only := false
		for _, t := range n.peg {
			switch t.(type) {
			case *MapVal, *ListVal, *MapKindVal, *ListKindVal:
				return false
			}
			only = only || sigScalarOnly(t)
		}
		return only
	}
	return false
}

// sigSlotAt is slot i of a builtin, or nil where it has none. Every slot
// from a rest argument on is the rest's.
func sigSlotAt(fn string, i int) *GroupSig {
	sig, ok := funcSig[fn]
	if !ok || 0 > i {
		return nil
	}
	for at, a := range sig.Args {
		if a.Rest && nil != a.Group {
			return &a.Group[(i-at)%len(a.Group)]
		}
		if a.Rest || at == i {
			return &GroupSig{Mode: a.Mode, Type: a.Type}
		}
	}
	return nil
}

func sigDecl(fn string, i int) *sigDeclared {
	slot := sigSlotAt(fn, i)
	if nil == slot {
		return nil
	}
	return sigValue(slot.Type)
}

// slotReads is one argument read by value, or not ok where it is no value
// of its slot's. A slot that declares any takes its argument as it is.
func slotReads(fn string, i int, arg Val) (Val, bool) {
	decl := sigDecl(fn, i)
	if decl.top {
		return arg, true
	}
	v := unpref(arg)
	if isConstraint(v) {
		return v, slices.ContainsFunc(decl.arms, func(a sigArm) bool { return "constraint" == a.kind })
	}
	return v, declFits(decl, v)
}

// countReads is a count read by value: an integer its slot takes, or the meet
// of its slot's value with a numeric kind or with numeric bounds alone. The
// meet by itself would admit any, a choice and a check that is no count.
func countReads(fn string, i int, arg Val) (*ConstraintVal, bool) {
	v := unpref(arg)
	switch t := v.(type) {
	case *ScalarVal:
		_, fits := slotReads(fn, i, t)
		return countIs(t), fits
	case *ConstraintVal:
		if !countable(t) {
			return nil, false
		}
	case *ScalarKindVal:
	default:
		return nil, false
	}
	met, fits := trialMeet(trialCtx(nil), clonePath(sigDecl(fn, i).val, nil), clonePath(v, nil)).(*ConstraintVal)
	return met, fits
}

// countable: a check that asks no more of a number than where it lies.
func countable(c *ConstraintVal) bool {
	return "number" == c.domain && nil == c.count && !c.uniq &&
		0 == len(c.res)+len(c.fmts)+len(c.uniqBy)+c.bandBs()+len(c.contains)
}

func isConstraint(v Val) bool {
	switch v.(type) {
	case *ConstraintVal, *EmptyVal, *GraphAtomVal:
		return true
	}
	return false
}

// A trial is of the whole value: arms that each fit can clash.
func declFits(decl *sigDeclared, arg Val) bool {
	if decl.top {
		return true
	}
	fits := false
	for _, arm := range decl.arms {
		if s, ok := arg.(*ScalarVal); ok && "other" == arm.kind {
			return sigTrial(decl.val, s)
		}
		fits = fits || sigArmFits(arm, arg)
	}
	return fits
}

// sigArmFits answers a bare kind by comparison, which agrees with the
// trial and costs far less.
func sigArmFits(arm sigArm, arg Val) bool {
	fits := false
	switch t := arg.(type) {
	case *MapVal:
		fits = "map" == arm.kind
	case *ListVal:
		fits = "list" == arm.kind
	case *ScalarVal:
		fits = "scalar" == arm.kind && sigKindFits(arm.val.(*ScalarKindVal), t)
	}
	return fits
}

func sigKindFits(k *ScalarKindVal, s *ScalarVal) bool {
	return (k.kind == s.kind || kindSubsumes(k.kind, s.kind)) &&
		(KindString != k.kind || k.emptyOk || "" != s.peg)
}

// sigTrial is the document `v & arg`, in a context of its own.
// Generation is the judge: only there are `string & ""` and a path's
// spelling refused.
func sigTrial(v Val, arg *ScalarVal) bool {
	ctx := trialCtx(nil)
	_, err := genCollectPlain(ctx, trialMeet(ctx, clonePath(v, nil), arg))
	return nil == err && 0 == len(ctx.err)
}
