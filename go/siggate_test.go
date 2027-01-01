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

func TestSigCheckHoldsACallToItsDeclaration(t *testing.T) {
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

func TestSigCheckIsAskedBeforeTheCall(t *testing.T) {
	for src, want := range map[string]string{
		`x: sum("a")`:    "func_arg",
		`x: file(5)`:     "func_arg",
		`x: nom("a", 5)`: "func_arg",
	} {
		if got := sigCodes(t, src); want != got {
			t.Errorf("%s: %s, want %s", src, got, want)
		}
	}

	waits := "s: {a: {kind: sqs}}\nx: emit($.s, [{match: kind: sqs, body: [$.w]}])\n" +
		"w: each($.q, _)\nq: list"
	if got := sigCodes(t, waits); "func_arg" != got {
		t.Errorf("by the table's own line: %s", got)
	}
	sigRedeclare(t, "emit(s: list, template t: map|list) : list")
	if got := sigCodes(t, waits); "func_arg,func_arg" != got {
		t.Errorf("redeclared: %s", got)
	}
}

func TestSigCheckComesAheadOfACallsOwnRefusal(t *testing.T) {
	sigRedeclare(t, "pick(d: list, k: string & empty() | integer) : any")
	for src, want := range map[string]string{
		`x: pick({a: {b: 1}}, "c")`: "ERR:func_arg",
		`x: pick({a: {b: 1}}, "b")`: "ERR:func_arg",
		`x: pick([[1]], 0)`:         `{"x":[1]}`,
	} {
		if got := lawObs(src); want != got {
			t.Errorf("%s: %s, want %s", src, got, want)
		}
	}
}

// Every route to a function's own code is asked, and what is no value of a
// slot is refused ahead of the function.
func TestSigCheckIsOnEveryRoute(t *testing.T) {
	for src, want := range map[string]string{
		`x: close(meta({a: 1, b: $.q}, 5)) & {b: 1}
q: 1`: "func_arg",
		`x: {y: key("a")}`:                        "func_arg",
		`x: {y: key(1+0)}`:                        "key_level",
		`x: {y: key(*1)}`:                         "key_level",
		`x: [index(*0)]`:                          "key_level",
		`x: path("a b")`:                          "path_address",
		`x: path(path("a b"))`:                    "path_address,func_arg",
		`x: path(*"a b")`:                         "path_address",
		`x: rep("a", 5, "b")`:                     "func_arg",
		`x: pick([{a:1}], string)`:                "name_kind",
		`x: inverse(*string)`:                     "name_kind",
		`x: pack([], 1, 5)`:                       "",
		`x: pack(["a"], 1, 5)`:                    "func_arg",
		`x: pack(["a"], 1, $.gone)`:               "no_path,func_arg",
		`x: pack(["a"], 1, maybe($.gone))`:        "pack_key",
		`x: emit([1], 5)`:                         "func_arg",
		`x: emit([1], emit(_, 5))`:                "func_arg",
		`x: split("a,b", min(1))`:                 "split_sep",
		`x: split("a,b", constraint)`:             "func_arg",
		`x: nom("a", ["A"], ["B"])`:               "invalid-arg",
		`x: join(*["a", integer], "-")`:           "",
		`x: uri(nil)`:                             "func_arg",
		`x: ident(1, 2)`:                          "func_arg",
		`x: pack(5, 1)`:                           "func_arg",
		`x: pack(maybe($.gone), 1)`:               "",
		`x: {a: pack(5, $.x.a.a)}`:                "func_arg",
		`x: each(5, $.x.0)`:                       "func_arg",
		`x: file("a", [1&2])`:                     "scalar_value",
		`x: upper("abc", 0d99999999999999999999)`: "invalid-arg",
	} {
		if got := sigCodes(t, src); want != got {
			t.Errorf("%s: %s, want %s", src, got, want)
		}
	}
}

// A copy replaces a default a call read: the call keeps what it was given.
func TestSigReadValuesStayOutOfTheCall(t *testing.T) {
	for src, want := range map[string]string{
		"T: type({a: *[1], x: sum(.a)})\ny: $.T & {a: [5]}": `{"T":{"a":*[1],"x":1},"y":{"a":[5],"x":5}}`,
		"T: {a: *[1], x: each(.a, _)}\ny: $.T & {a: [5]}":   `{"T":{"a":*[1],"x":[1]},"y":{"a":[5],"x":[5]}}`,
		`x: sum(*[1, 2])`:                                  `{"x":3}`,
		`x: pack(*["a"], _, *"b")`:                         `{"x":{"b":"a"}}`,
		`x: emit([1], *{match: any, body: ["p"]})`:         `{"x":["p"]}`,
		`x: emit([1], emit(_, {match: any, body: ["p"]}))`: `{"x":["p"]}`,
		`x: split("a,b", *re(","))`:                        `{"x":["a","b"]}`,
		`x: path(*"$.a")`:                                  `{"x":path($.a)}`,
		`x: 1 & nof(0, each(5, _))`:                        `{"x":1}`,
	} {
		if got := lawObs(src); want != got {
			t.Errorf("%s: %s, want %s", src, got, want)
		}
	}
}
