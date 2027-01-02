/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

var lawAtoms = loadLawAtoms()

func loadLawAtoms() []string {
	path := filepath.Join("..", "test", "spec", "files", "constraint-atoms.txt")
	data, err := os.ReadFile(path)
	if err != nil {
		panic("cannot read shared atom vocabulary " + path + ": " + err.Error())
	}
	var atoms []string
	for _, line := range strings.Split(string(data), "\n") {
		line = strings.TrimSpace(strings.TrimSuffix(line, "\r"))
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		atoms = append(atoms, line)
	}
	return atoms
}

// Associativity is cubic, so it runs over a representative prefix --
// the same prefix length as the TypeScript twin.
var lawTripleAtoms = lawAtoms[:8]

func lawObs(src string) string {
	v, err := New().Unify(src)
	if err != nil {
		if ae, ok := err.(*AontuError); ok {
			return "ERR:" + ae.Code
		}
		return "ERR:unknown"
	}
	return v.Canon()
}

// TestConstraintLawCommutativity: a & b == b & a.
func TestConstraintLawCommutativity(t *testing.T) {
	for _, a := range lawAtoms {
		for _, b := range lawAtoms {
			ab := lawObs(fmt.Sprintf("x: %s & %s", a, b))
			ba := lawObs(fmt.Sprintf("x: %s & %s", b, a))
			if ab != ba {
				t.Errorf("commutativity: %s & %s\n  ab: %s\n  ba: %s", a, b, ab, ba)
			}
		}
	}
}

// TestConstraintLawIdempotence: a & a == a.
func TestConstraintLawIdempotence(t *testing.T) {
	for _, a := range lawAtoms {
		aa := lawObs(fmt.Sprintf("x: %s & %s", a, a))
		one := lawObs(fmt.Sprintf("x: %s", a))
		if aa != one {
			t.Errorf("idempotence: %s\n  a&a: %s\n  a:   %s", a, aa, one)
		}
	}
}

// TestConstraintLawAssociativity: (a & b) & c == a & (b & c).
func TestConstraintLawAssociativity(t *testing.T) {
	for _, a := range lawTripleAtoms {
		for _, b := range lawTripleAtoms {
			for _, c := range lawTripleAtoms {
				l := lawObs(fmt.Sprintf("x: (%s & %s) & %s", a, b, c))
				r := lawObs(fmt.Sprintf("x: %s & (%s & %s)", a, b, c))
				if l != r {
					t.Errorf("associativity: %s & %s & %s\n  (ab)c: %s\n  a(bc): %s", a, b, c, l, r)
				}
			}
		}
	}
}

// TestConstraintLawConvergence: re-canonning a residual is a fixpoint,
// so a constraint's canonical text is stable under round-trip -- the
// property the spec runners assert for every canon row.
func TestConstraintLawConvergence(t *testing.T) {
	for _, a := range lawAtoms {
		for _, b := range lawAtoms {
			c1 := lawObs(fmt.Sprintf("x: %s & %s", a, b))
			if len(c1) > 4 && c1[:4] == "ERR:" {
				continue
			}
			if c2 := lawObs(c1); c2 != c1 {
				t.Errorf("convergence: %s & %s\n  c1: %s\n  c2: %s", a, b, c1, c2)
			}
		}
	}
}

func TestConstraintReadsItsArgumentsByTheirDeclaration(t *testing.T) {
	for _, c := range []struct{ line, given, code string }{
		{"min(n: string) : constraint", "min(1) & 2", "func_arg"},
		{"max(n: string) : constraint", "max(1) & 1", "func_arg"},
		{"above(n: string) : constraint", "above(1) & 2", "func_arg"},
		{"below(n: string) : constraint", "below(1) & 0", "func_arg"},
		{"neq(...vals: string) : constraint", `neq(1) & 2`, "func_arg"},
		{"mulof(n: integer & above(2)) : constraint", "mulof(2) & 4", "func_arg"},
		{`re(text p: string & min("b")) : constraint`, `re("a") & "a"`, "func_arg"},
		{`format(text g: string & min("t")) : constraint`, `format("date") & "2020-01-01"`, "func_arg"},
		{"unique(projector k?: string & len(min(2))) : constraint", `unique("a") & [{a: 1}]`, "func_arg"},
		{"must(trial c: any, text msg: string & len(min(2))) : constraint", `must(1, "m") & 1`, "func_arg"},
	} {
		t.Run(c.given, func(t *testing.T) {
			if got := lawObs("x: " + c.given); strings.HasPrefix(got, "ERR:") {
				t.Errorf("by the table's own line: %s", got)
			}
			sigRedeclare(t, c.line)
			if got := lawObs("x: " + c.given); "ERR:"+c.code != got {
				t.Errorf("redeclared: %s", got)
			}
		})
	}
}

func TestConstraintDivisorIsANumberAboveZero(t *testing.T) {
	for src, want := range map[string]string{
		"mulof(5e-324) & 0": `{"x":0}`,
		"mulof(0d0.1) & 1":  `{"x":1}`,
		"mulof(0) & 1":      "ERR:func_arg",
		"mulof(0d0) & 1":    "ERR:func_arg",
		"mulof(-2) & 4":     "ERR:func_arg",
		`mulof("a") & 1`:    "ERR:func_arg",
		"mulof(true) & 1":   "ERR:func_arg",
		"mulof([1]) & 1":    "ERR:func_arg",
	} {
		if got := lawObs("x: " + src); want != got {
			t.Errorf("%s: %s, want %s", src, got, want)
		}
	}
}

func TestConstraintCountStartsFromItsDeclaration(t *testing.T) {
	obs := func(t *testing.T, want map[string]string) {
		t.Helper()
		for src, w := range want {
			out, err := New().Generate("x: " + src)
			raw, _ := json.Marshal(out)
			got := string(raw)
			if nil != err {
				got = "ERR:" + err.(*AontuError).Code
			}
			if w != got {
				t.Errorf("%s: %s, want %s", src, got, w)
			}
		}
	}
	either := map[string]string{
		`len(min(2)) & "abc"`:   `{"x":"abc"}`,
		`len(2.0) & "ab"`:       "ERR:func_arg",
		`len(0d2) & "ab"`:       "ERR:func_arg",
		`len(-1) & "a"`:         "ERR:func_arg",
		`len(2.5) & "ab"`:       "ERR:func_arg",
		`len("a") & "a"`:        "ERR:func_arg",
		"contains(1) & [1]":     `{"x":[1]}`,
		"contains(1) & [2]":     "ERR:constraint",
		"nof(1, 1, 2) & 1":      `{"x":1}`,
		"nof(true, 1, 2) & 1":   "ERR:func_arg",
		"contains(1, {}) & [1]": "ERR:func_arg",
	}
	wide := map[string]string{
		`len(0) & ""`:          `{"x":""}`,
		"nof(0, 1, 2) & 3":     `{"x":3}`,
		"contains(1, 0) & [2]": `{"x":[2]}`,
	}
	obs(t, either)
	obs(t, wide)

	// A count that waits on its branches is read where a schema is exported.
	waits := "%d_r = { n?: number }\na?: [&: nof(max(1), string, %d_r)]"
	items := func() string {
		raw, _ := json.Marshal(New().JSONSchema(waits, "$.a").Schema["items"])
		return string(raw)
	}
	if got := items(); "{}" != got {
		t.Errorf("a waiting count by the table's own line: %s", got)
	}

	held := func() string {
		out := ""
		for _, fn := range []string{"len", "nof"} {
			decl := sigDecl(fn, 0).val.(*ConstraintVal)
			out += fmt.Sprintf("%p %+v %p %+v;", decl.lo, *decl.lo, decl.lo.v, *decl.lo.v)
		}
		return out
	}
	before := held()
	obs(t, either)
	if after := held(); before != after {
		t.Errorf("a count changes what its slot declares: %s, was %s", after, before)
	}

	for line, off := range map[string]string{
		"len(n: integer & min(1)) : constraint":                     `len(0) & ""`,
		"nof(n: integer & min(1), ...c: (trial any)) : constraint":  "nof(0, 1, 2) & 3",
		"contains(trial c: any, n?: integer & min(1)) : constraint": "contains(1, 0) & [2]",
	} {
		t.Run(line, func(t *testing.T) {
			sigRedeclare(t, line)
			narrowed := map[string]string{}
			for src, w := range wide {
				narrowed[src] = w
			}
			narrowed[off] = "ERR:func_arg"
			obs(t, either)
			obs(t, narrowed)
			if got := items(); strings.HasPrefix(line, "nof") != strings.Contains(got, "oneOf") {
				t.Errorf("a waiting count: %s", got)
			}
		})
	}
}

// Every argument of a check is checked against its slot, as a call's is.
func TestConstraintRefusesAnArgumentWhereItStands(t *testing.T) {
	for src, want := range map[string]string{
		`x: len(-1)`:                               "func_arg",
		`x: {a: [min(true)]}`:                      "func_arg",
		`x: must(1, 5)`:                            "func_arg",
		`x: neq([[1]])`:                            "func_arg",
		`x: neq(*[1, 3]) & 2`:                      "",
		`x: format(uri)`:                           "name_kind",
		`x: parse(5)`:                              "func_arg",
		`x: parse($.g) & "a"` + "\ng: 5":           "func_arg",
		`x: parse(maybe($.g))`:                     "",
		`x?: len(-1)`:                              "func_arg",
		`x: {&: len(-1)}`:                          "",
		`x: len(-1) | 1`:                           "",
		`x: 1 & nof(0, len(-1))`:                   "",
		`x: must(1, $.m)` + "\nm: 5":               "func_arg",
		`x: must(nof(0, nil), $.m)` + "\nm: \"a\"": "",
		`x: move($.a)` + "\na: len(-1)":            "func_arg",
		`x: neq($.a, true)` + "\na: integer":       "func_arg",
		`x: min($.a)` + "\na: integer":             "",
		// What is absent is no value to check.
		`x: "a" & len(maybe($.g))`:   "invalid-arg",
		`x: nof(maybe($.g), 1)`:      "invalid-arg",
		`x: 1 & must(1, maybe($.g))`: "invalid-arg",
		// A rule narrower than the slot keeps its own code.
		`x: min(1) & neq(1, "a")`: "invalid-arg",
		`x: neq(1, "a") & min(1)`: "invalid-arg",
		`x: "a" & re("(")`:        "constraint_pattern",
	} {
		if got := sigCodes(t, src); want != got {
			t.Errorf("%s: %q, want %q", src, got, want)
		}
	}
}

func TestConstraintWaitingIsWrittenAsItIsRead(t *testing.T) {
	for _, src := range []string{`{"x":{&:neq([[1]])}}`, `{"x":{&:neq([1,2])}}`, `{"x":{&:len(-1)}}`, `{"x":{&:neq(1)}}`} {
		once := lawObs(src)
		if again := lawObs(once); once != again {
			t.Errorf("%s: %s, read again %s", src, once, again)
		}
	}
	if got := lawObs(`x: {&: neq([[1]])}`); `{"x":{&:neq([[1]])}}` != got {
		t.Errorf("a list in neq's list: %s", got)
	}
}
