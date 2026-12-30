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

// sigCodes is every code a document collects, in order.
func sigCodes(t *testing.T, src string) string {
	t.Helper()
	a := New()
	v, err := a.parseEntry(src)
	if nil != err {
		t.Fatal(err)
	}
	_, ctx, _ := a.unifyCtx(v, nil, src)
	codes := []string{}
	for _, e := range ctx.err {
		codes = append(codes, e.why)
	}
	return strings.Join(codes, ",")
}

func TestSigLateCheckAsksOnlyACallThatAnswered(t *testing.T) {
	for src, want := range map[string]string{
		`x: sum("a")`:    "aggregate_data",
		`x: file(5)`:     "invalid-arg",
		`x: nom("a", 5)`: "invalid-arg",
	} {
		if got := sigCodes(t, src); want != got {
			t.Errorf("%s: %s, want %s", src, got, want)
		}
	}

	waits := "s: {a: {kind: sqs}}\nx: emit($.s, [{match: kind: sqs, body: [$.w]}])\n" +
		"w: each($.q, _)\nq: list"
	if got := sigCodes(t, waits); "each_data" != got {
		t.Errorf("by the table's own line: %s", got)
	}
	sigRedeclare(t, "emit(s: list, template t: map|list) : list")
	if got := sigCodes(t, waits); "each_data,func_arg" != got {
		t.Errorf("redeclared: %s", got)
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
