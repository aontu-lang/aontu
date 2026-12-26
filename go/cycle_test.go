/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"slices"
	"strings"
	"testing"
)

// A cycle that no data closes is refused only past a limit of the search (docs/trust.md); ts/test/cycle.test.ts pins
// the same limits.
func TestCycleLimits(t *testing.T) {
	refused := func(src string) string {
		root, err := New().Parse(src)
		if nil != err {
			t.Fatal(err)
		}
		if n := aliasCycle(&Ctx{root: root}, root); nil != n {
			return n.why
		}
		return ""
	}
	ways := func(n int) string {
		return "z: {a: 5}\nx: {k: $.x.up.a, up: $.x.k | {a: 5}" + strings.Repeat(" | $.z", n) + "} | {b: 1}"
	}
	members := func(n int) string {
		src := "x: pack($.s, {v: $.y})\ny: $.s.u\ns: "
		for i := 0; i < n; i++ {
			src += fmt.Sprintf("{m: {}, u: %d} | ", i)
		}
		return src + "{u: $.x.m.v}"
	}
	counted := func(n int) string {
		src := "x: each($.s, {v: $.x.1.v | 3})\ns: {k: 1}"
		for i := 1; i < n; i++ {
			src += fmt.Sprintf(" | {k%d: 1}", i)
		}
		return src
	}
	// A generator, its source, and what the source names; the last chain is priced by the arms on the way.
	links := func(made, end string) func(int) string {
		return func(n int) string {
			src := "x: {a: $.x.b, b: 1} | {a: 1, b: $.x.a}\n"
			for i := 0; i < n; i++ {
				src += fmt.Sprintf("a%d: ", i) + strings.Replace(made, "NEXT", fmt.Sprintf("$.a%d", i+1), 1) + "\n"
			}
			return src + fmt.Sprintf("a%d: ", n) + end
		}
	}
	uses := func(n int) string {
		src := "x: {a: $.x.b, b: 1} | {a: 1, b: $.x.a}\nq: 1\n%n0 = {p: ..q}\n"
		for i := 1; i < 100; i++ {
			src += fmt.Sprintf("%%n%d = %%n%d\n", i, i-1)
		}
		src += "u: {q: 1"
		for i := 0; i < n; i++ {
			src += fmt.Sprintf(", m%d: %%n99", i)
		}
		return src + "}"
	}
	for _, c := range []struct {
		name string
		last int
		doc  func(int) string
	}{
		{"ways to what stands at a place", 99, ways},
		{"uses of a name", 300, uses},
		{"ways to a member", 100, members},
		{"arms an each counts in", 99, counted},
		{"links of a spread", 999, links("NEXT & {&: {v: $.x.a}}", "{k: {}}")},
		{"links of a generator", 333, links("pack(NEXT, {v: $.x.a})", "{k: {}}")},
		{"links in arms", 84, links("pack(NEXT, {v: $.x.a}) | {z: 1}", "{k: {}, l: {}, m: {}}")},
	} {
		if why := refused(c.doc(c.last)); "" != why {
			t.Errorf("%d %s: %q", c.last, c.name, why)
		}
		if why := refused(c.doc(c.last + 1)); "path_cycle" != why {
			t.Errorf("%d %s: %q", c.last+1, c.name, why)
		}
	}
	// Each path above the place reads what lies as far beneath the one it names; the last closes a cycle.
	far := func(n int) string {
		return "w: " + strings.Repeat("$.v & ", n) + "$.r\nr: $.w" + strings.Repeat(".a", 199) +
			"\nv: " + strings.Repeat("{a: ", 199) + "1" + strings.Repeat("}", 199)
	}
	if why, past := refused(far(499)), refused(far(500)); "path_cycle" != why || "" != past {
		t.Errorf("499 and 500 paths above a place far down: %q, %q", why, past)
	}
	// The cycle takes one arm of %t at x and the other at y.
	told := func(n int) string {
		src := "%c = \"a\" | \"b\"\n%t = {a: $.y.b, b: 1} | {a: 1, b: $.x.a}\nu: " + strings.Repeat("{a: ", 99) + "{"
		for i := 0; i < n; i++ {
			src += fmt.Sprintf("m%d: %%c, ", i)
		}
		return src + strings.Repeat("}", 100) + "\nx: %t\ny: %t"
	}
	if why, past := refused(told(490)), refused(told(491)); "path_cycle" != why || "" != past {
		t.Errorf("490 and 491 uses of a name told apart: %q, %q", why, past)
	}
	// Past the limit, evaluation says whether the source's member is there.
	absent := func(n int) string {
		src := "x: pack({k: $.z0}, {a: .a})\ny: maybe($.none)\n"
		for i := 0; i < n; i++ {
			src += fmt.Sprintf("z%d: $.z%d\n", i, i+1)
		}
		return src + fmt.Sprintf("z%d: 1", n)
	}
	if why, past := refused(absent(31)), refused(absent(32)); "path_cycle" != why || "" != past {
		t.Errorf("31 and 32 links to what could be absent: %q, %q", why, past)
	}
	// As evaluation leaves it: past the limit, the data has to take the result before the spread closes the cycle.
	settled := func(src string) (out []string) {
		root, err := New().Parse("k: integer\ny: $.x.q.b\n" + src)
		if nil != err {
			t.Fatal(err)
		}
		ctx := &Ctx{root: root}
		resultCycle(ctx, root)
		for _, e := range ctx.err {
			out = append(out, e.why)
		}
		return out
	}
	spread := "match($.k, 2, {&: {b: $.y}}, {})"
	chain := func(n int) string {
		src := "x: $.v0 & {q: {}}\n"
		for i := 0; i < n; i++ {
			src += fmt.Sprintf("v%d: $.v%d\n", i, i+1)
		}
		return src + fmt.Sprintf("v%d: ", n) + spread
	}
	deep := func(n int) string {
		return "x: $.v & {q: {}}\nv: $" + strings.Repeat(".d", n) + "\n" +
			strings.Repeat("d: {", n-1) + "d: " + spread + strings.Repeat("}", n-1)
	}
	for _, c := range [][2]string{{chain(998), chain(999)}, {deep(100), deep(101)}} {
		if why, past := settled(c[0]), settled(c[1]); !slices.Equal([]string{"path_cycle"}, why) || 0 < len(past) {
			t.Errorf("paths to a spread that waits, and one more: %q, %q", why, past)
		}
	}
	// The first cycle takes both arms, and the path in the second leads ever further down its own place.
	if why := refused("x: {a: $.x | (pack({}, .a.b) & .a.b), b: .a}"); "path_cycle" != why {
		t.Errorf("steps that run out between two arms: %q", why)
	}
}
