/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"strings"
	"testing"
)

// sigRedeclare gives a builtin another declaration for the length of a
// test.
func sigRedeclare(t *testing.T, line string) {
	t.Helper()
	sig, err := parseSigLine(line)
	if nil != err {
		t.Fatal(err)
	}
	was := funcSig[sig.Name]
	funcSig[sig.Name] = sig
	t.Cleanup(func() { funcSig[sig.Name] = was })
}

func TestSigLateCheckHoldsACallToItsDeclaration(t *testing.T) {
	for _, c := range []struct{ line, src, answer, refusal string }{
		{"sum(d: list) : number", "sum({a: 1})", "1",
			"argument 1 (`d`) was `{\"a\":1}`."},
		{"nom(name: string & empty(), style?: list, acronyms?: list) : string|map",
			`nom("ab_cd", "camel")`, `"abCd"`,
			"argument 2 (`style`) was `\"camel\"`."},
	} {
		t.Run(c.src, func(t *testing.T) {
			if got := lawObs("x: " + c.src); `{"x":`+c.answer+`}` != got {
				t.Errorf("by the table's own line: %s", got)
			}
			sigRedeclare(t, c.line)
			_, err := New().Unify("x: " + c.src)
			if nil == err || "func_arg" != err.(*AontuError).Code {
				t.Fatalf("redeclared: %v", err)
			}
			for _, want := range []string{c.refusal, c.line} {
				if !strings.Contains(err.Error(), want) {
					t.Errorf("no %q in %s", want, err)
				}
			}
		})
	}
}

func TestSigLateCheckLeavesACallsOwnRefusal(t *testing.T) {
	sigRedeclare(t, "pick(d: list, k: string & empty() | integer) : any")
	for src, want := range map[string]string{
		`x: pick({a: {b: 1}}, "c")`: "ERR:pick_key",
		`x: pick({a: {b: 1}}, "b")`: "ERR:func_arg",
		`x: pick([[1]], 0)`:         `{"x":[1]}`,
	} {
		if got := lawObs(src); want != got {
			t.Errorf("%s: %s, want %s", src, got, want)
		}
	}
}
