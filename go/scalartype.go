/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"cmp"
	"regexp"
	"strings"
)

// scalarType is a scalar type made by the convention of `path()`: the
// call reads text by a grammar under grammar/format/ into a value of the
// type's own kind, and the bare word is the kind. A type is one entry of
// scalarTypes. Twin of ts/src/scalartype.ts.
type scalarType struct {
	// The call, the kind word, and what canon writes of both.
	name string
	// The format grammar that reads the text.
	grammar string
	// The one spelling of a value, from text the grammar admits.
	canon func(text string) string
	// The order of two values by their canonical text; 0 where neither
	// precedes the other.
	order func(a, b string) int
	kind  Kind
	gs    []*fGrammar
}

var semverDigits = regexp.MustCompile(`^[0-9]+$`)

// cmpIdent orders pre-release identifiers: one of digits is numeric, and
// below any other.
func cmpIdent(a, b string) int {
	an := semverDigits.MatchString(a)
	bn := semverDigits.MatchString(b)
	switch {
	case an && bn:
		return cmpDigits(a, b)
	case an:
		return -1
	case bn:
		return 1
	}
	return strings.Compare(a, b)
}

// semverParts is the core, and the pre-release identifiers where there
// are any; the build is no part of precedence.
func semverParts(s string) ([]string, []string) {
	v, _, _ := strings.Cut(s, "+")
	core, pre, found := strings.Cut(v, "-")
	if !found {
		return strings.Split(core, "."), nil
	}
	return strings.Split(core, "."), strings.Split(pre, ".")
}

// semverOrder is precedence, by section 11 of semver.org 2.0.0.
func semverOrder(a, b string) int {
	ac, ap := semverParts(a)
	bc, bp := semverParts(b)
	for i := 0; i < 3; i++ {
		if c := cmpDigits(ac[i], bc[i]); 0 != c {
			return cmp.Compare(c, 0)
		}
	}
	if nil == ap || nil == bp {
		switch {
		case nil == ap && nil == bp:
			return 0
		case nil == ap:
			return 1
		}
		return -1
	}
	for i := 0; i < len(ap) && i < len(bp); i++ {
		if c := cmpIdent(ap[i], bp[i]); 0 != c {
			return cmp.Compare(c, 0)
		}
	}
	return cmp.Compare(len(ap), len(bp))
}

var scalarTypes = []*scalarType{
	{name: "semver", grammar: "semver", canon: func(text string) string { return text }, order: semverOrder},
}

func init() {
	for i, t := range scalarTypes {
		t.kind = KindTyped + Kind(i)
		_, t.gs, _, _ = formatOf(t.grammar)
		funcSet[t.name] = true
		placesResult[t.name] = true
		sigKindWords[t.name] = t.kind
	}
}

// typeOfKind is the scalar type a kind is, or nil.
func typeOfKind(k Kind) *scalarType {
	if i := int(k - KindTyped); 0 <= i && i < len(scalarTypes) {
		return scalarTypes[i]
	}
	return nil
}

// scalarTypeNamed is the scalar type of a name, or nil.
func scalarTypeNamed(name string) *scalarType {
	for _, t := range scalarTypes {
		if name == t.name {
			return t
		}
	}
	return nil
}

// readScalar is the canonical text of the value the text spells, or why
// it spells none.
func readScalar(t *scalarType, text string) (string, string) {
	if why := grammarWhy(t.gs, text); "" != why {
		return "", why
	}
	return t.canon(text), ""
}

// typedCall is the call of a scalar type: with no argument the kind, and
// with text the value the type's grammar reads in it.
func typedCall(ctx *Ctx, f *FuncVal, t *scalarType, args []Val) Val {
	if 0 == len(args) {
		return newScalarKind(t.kind)
	}
	a := unpref(args[0])
	if a.Nil() {
		return a
	}
	sv, ok := a.(*ScalarVal)
	if !ok || (KindString != sv.kind && t.kind != sv.kind) {
		return makeNilErr(ctx, "invalid-arg", f, nil)
	}
	if t.kind == sv.kind {
		return sv
	}
	text, why := readScalar(t, sv.peg.(string))
	if "" != why {
		return makeNilErrFull(ctx, "scalar_text", f, sv, "",
			map[string]string{"type": t.name, "reason": why})
	}
	return newScalar(t.kind, text)
}
