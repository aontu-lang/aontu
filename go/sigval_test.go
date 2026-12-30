/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"maps"
	"os"
	"path/filepath"
	"reflect"
	"regexp"
	"slices"
	"strings"
	"sync"
	"testing"
)

func sigFixture(t *testing.T, name string, width int) [][]string {
	t.Helper()
	raw, err := os.ReadFile(filepath.Join("..", "test", "spec", "files", name))
	if nil != err {
		t.Fatal(err)
	}
	rows := [][]string{}
	for _, line := range strings.Split(strings.ReplaceAll(string(raw), "\r\n", "\n"), "\n") {
		if "" == line || strings.HasPrefix(line, "#") {
			continue
		}
		row := strings.Split(line, "\t")
		if width != len(row) {
			t.Fatalf("%s: %q", name, line)
		}
		rows = append(rows, row)
	}
	if 0 == len(rows) {
		t.Fatalf("%s holds no line", name)
	}
	return rows
}

func sigTableTexts() []string {
	out := []string{}
	for _, sig := range funcSig {
		for _, text := range sigTexts(sig) {
			if !slices.Contains(out, text) {
				out = append(out, text)
			}
		}
	}
	slices.Sort(out)
	return out
}

// sigMemberOf is a nil where the document refuses the argument itself.
func sigMemberOf(t *testing.T, src string) Val {
	t.Helper()
	root, err := New().Unify("x: " + src)
	arg := root.(*MapVal).peg["x"]
	if (nil != err) != arg.Nil() {
		t.Fatalf("%s: %s, %v", src, arg.Canon(), err)
	}
	return arg
}

func sigArgOf(t *testing.T, src string) Val {
	t.Helper()
	arg := sigMemberOf(t, src)
	if arg.Nil() || DONE != arg.Dc() {
		t.Fatalf("not a value: %s", src)
	}
	return arg
}

func sigRefusal(text string) (msg string) {
	defer func() {
		if r := recover(); nil != r {
			msg = r.(string)
		}
	}()
	sigValue(text)
	return ""
}

var (
	sigBareWord = regexp.MustCompile(`[A-Za-z_]\w*`)
	sigNoWord   = regexp.MustCompile(`^(\s*\(|\??:)`)
	sigQuoted   = regexp.MustCompile(`"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'`)
)

// sigStrayWords is the bare words of a value the language reads as
// strings, as it does a misspelt kind. A call's name and a key are no
// words here.
func sigStrayWords(t *testing.T, text string) []string {
	t.Helper()
	bare := sigQuoted.ReplaceAllString(text, `""`)
	out := []string{}
	for _, at := range sigBareWord.FindAllStringIndex(bare, -1) {
		if sigNoWord.MatchString(bare[at[1]:]) {
			continue
		}
		word := bare[at[0]:at[1]]
		v, err := sigParse(word)
		if nil != err {
			t.Fatalf("%s: %v", word, err)
		}
		if s, ok := v.(*ScalarVal); ok && KindString == s.kind {
			out = append(out, word)
		}
	}
	return out
}

func TestSigValuesOfTheTableAreTheFixtures(t *testing.T) {
	canons := map[string]string{}
	for _, row := range sigFixture(t, "signature-values.txt", 2) {
		canons[row[0]] = row[1]
	}
	texts := sigTableTexts()
	if held := slices.Sorted(maps.Keys(canons)); !slices.Equal(texts, held) {
		t.Errorf("the table declares %q, the fixture has %q", texts, held)
	}
	for _, text := range texts {
		decl := sigValue(text)
		if got := decl.val.Canon(); got != canons[text] || text != decl.text {
			t.Errorf("%s: canon %s, the fixture has %s", text, got, canons[text])
		}
		if stray := sigStrayWords(t, text); 0 < len(stray) {
			t.Errorf("%s holds %q with no quotes", text, stray)
		}
	}
}

func TestSigMisspeltKindIsSeen(t *testing.T) {
	for text, want := range map[string][]string{
		"integer | strnig":                       {"strnig"},
		"string & len(intger)":                   {"intger"},
		`"asc" | 'desc' | re("a") | null | true`: {},
	} {
		if got := sigStrayWords(t, text); !slices.Equal(got, want) {
			t.Errorf("%s: %q", text, got)
		}
	}
}

func TestSigVerdictsAreTheFixtures(t *testing.T) {
	args := map[string]Val{}
	for _, row := range sigFixture(t, "signature-trials.txt", 3) {
		text, src, want := row[0], row[1], row[2]
		if nil == args[src] {
			args[src] = sigMemberOf(t, src)
		}
		got := "refused"
		if declFits(sigValue(text), args[src]) {
			got = "fits"
		}
		if got != want {
			t.Errorf("%s, given %s: %s", text, src, got)
		}
	}
}

func TestSigComparisonIsTheTrial(t *testing.T) {
	args := map[string]*ScalarVal{}
	for _, row := range sigFixture(t, "signature-trials.txt", 3) {
		if s, ok := sigMemberOf(t, row[1]).(*ScalarVal); ok {
			args[row[1]] = s
		}
	}
	verdicts := map[bool]int{}
	for _, text := range sigTableTexts() {
		for _, arm := range sigValue(text).arms {
			if "scalar" != arm.kind {
				continue
			}
			for src, arg := range args {
				got := sigArmFits(arm, arg)
				verdicts[got]++
				if got != sigTrial(arm.val, arg) {
					t.Errorf("%s of %s, given %s: compared %v", arm.val.Canon(), text, src, got)
				}
			}
		}
	}
	if 2 != len(verdicts) {
		t.Fatalf("the grid decides nothing: %v", verdicts)
	}
}

func TestSigArmsAreClassified(t *testing.T) {
	cases := []struct {
		text       string
		arms       []string
		top        bool
		scalarOnly bool
	}{
		{"any", []string{"top"}, true, false},
		{"any|string", []string{"top", "scalar"}, true, false},
		{"string & empty()", []string{"scalar"}, false, true},
		{"path", []string{"scalar"}, false, true},
		{"number|semver", []string{"scalar", "scalar"}, false, true},
		{"map|list", []string{"map", "list"}, false, false},
		{"string|map", []string{"scalar", "map"}, false, false},
		{"number|constraint", []string{"scalar", "constraint"}, false, false},
		{"integer & min(0)", []string{"other"}, false, true},
		{"(integer|biginteger) & min(0)", []string{"other", "other"}, false, true},
		{`"asc" | "desc"`, []string{"other", "other"}, false, true},
		{"empty()", []string{"other"}, false, true},
		{"constraint", []string{"constraint"}, false, false},
		{"string & len(2)", []string{"other"}, false, true},
		{`boolean & must(true, "m")`, []string{"other"}, false, true},
		{`1 | null | (map | "a")`, []string{"other", "other", "map", "other"}, false, false},
	}
	for _, c := range cases {
		decl := sigValue(c.text)
		kinds := []string{}
		for _, a := range decl.arms {
			kinds = append(kinds, a.kind)
		}
		if !slices.Equal(kinds, c.arms) || decl.top != c.top || decl.scalarOnly != c.scalarOnly {
			t.Errorf("%s: %v top %v scalarOnly %v", c.text, kinds, decl.top, decl.scalarOnly)
		}
		if decl != sigValue(c.text) {
			t.Errorf("%s is made again", c.text)
		}
	}
}

func TestSigScalarOnlyMeetHoldsNoBag(t *testing.T) {
	number, check := newInteger(1), makeConstraint("unique", nil, unsited)
	for _, c := range []struct {
		terms []Val
		want  bool
	}{
		{[]Val{number, check}, true}, {[]Val{check}, false}, {[]Val{number, newMapKind()}, false},
		{[]Val{number, newListKind()}, false}, {[]Val{newMap(), number}, false}, {[]Val{newList(nil), number}, false},
	} {
		if got := sigScalarOnly(newConjunct(c.terms)); got != c.want {
			t.Errorf("%s: %v", newConjunct(c.terms).Canon(), got)
		}
	}
}

// sigPlaces is every place a value or a part of it keeps.
func sigPlaces(v reflect.Value, seen map[uintptr]bool, out *[]string) {
	switch v.Kind() {
	case reflect.Interface:
		sigPlaces(v.Elem(), seen, out)
	case reflect.Pointer:
		if !v.IsNil() && !seen[v.Pointer()] {
			seen[v.Pointer()] = true
			sigPlaces(v.Elem(), seen, out)
		}
	case reflect.Slice:
		for i := range v.Len() {
			sigPlaces(v.Index(i), seen, out)
		}
	case reflect.Map:
		for _, k := range v.MapKeys() {
			sigPlaces(k, seen, out)
			sigPlaces(v.MapIndex(k), seen, out)
		}
	case reflect.Struct:
		if reflect.TypeFor[site]() == v.Type() {
			*out = append(*out, fmt.Sprintf("%v %q %q", v.FieldByName("sp"), v.FieldByName("src"), v.FieldByName("url")))
			return
		}
		for i := range v.NumField() {
			sigPlaces(v.Field(i), seen, out)
		}
	}
}

// The text stands past 0, which a part the engine builds itself has.
func TestSigDeclaredValueHasNoPlace(t *testing.T) {
	for _, text := range []string{"integer & min(0)", `"asc" | "desc"`, "string & len(integer & max(3))",
		`boolean & must({a: true}, "m")`, "number & neq(1) & neq(2)", "integer & nof(1, min(2), 3)",
		`string & re("a") & format("date")`} {
		found := []string{}
		sigPlaces(reflect.ValueOf(sigValue(" "+text).val), map[uintptr]bool{}, &found)
		if 0 == len(found) {
			t.Errorf("%s: no place is read", text)
		}
		for _, at := range found {
			if `-1 "" ""` != at && `0 "" ""` != at {
				t.Errorf("%s keeps a place: %s", text, at)
			}
		}
	}
}

func TestSigOnlyAValueFits(t *testing.T) {
	args := []Val{nil, newNil("x")}
	for _, src := range []string{"string", "any", "min(1)", "1 | 2", "*1 | integer", "constraint", "map"} {
		args = append(args, sigArgOf(t, src))
	}
	for i, arg := range args {
		for _, text := range []string{"number|constraint", "map|list", "integer & min(0)"} {
			if declFits(sigValue(text), arg) {
				t.Errorf("argument %d fits %s", i, text)
			}
		}
		if !declFits(sigValue("any"), arg) {
			t.Errorf("argument %d does not fit any", i)
		}
	}
	if !declFits(sigValue("map"), sigArgOf(t, "{a: string}")) ||
		!declFits(sigValue("list"), sigArgOf(t, "[&: number]")) {
		t.Error("a bag that is not concrete does not fit its kind")
	}
}

// A trial of these would read a path from a root it has not got.
func TestSigBagIsNeverTried(t *testing.T) {
	a := New()
	for _, src := range []string{"{a: 1, &: $.b}", "[1, &: $.b]", "{}", "[]"} {
		arg, err := a.parseEntry(src)
		if nil != err {
			t.Fatal(err)
		}
		for _, text := range []string{"integer & min(0)", `"asc" | 1`, "empty()", `boolean & must(true, "m")`, "constraint"} {
			if declFits(sigValue(text), arg) {
				t.Errorf("%s fits %s", src, text)
			}
		}
	}
}

func TestSigTrialIsJudgedByGeneration(t *testing.T) {
	for _, c := range []struct {
		text, src string
		fits      bool
	}{
		{`path & re("^z")`, "path($.a)", false},
		{`path & re("a$")`, "path($.a)", true},
		{`integer & must(min(3), "m")`, "2", false},
		{`integer & must(min(3), "m")`, "4", true},
		{`boolean & must(true, "m")`, "false", false},
		{`boolean & must(true, "m")`, "true", true},
		{"null | false", "null", true},
		{"integer & min(0)", `1 & gen({as: "string"})`, true},
		{`string & empty() & max("m")`, `"" & string & empty() & gen({empty: "omit"})`, true},
		{"integer & min(0)", "hide(1)", true},
		{`format("date") | re("a")`, "path($.a)", false},
		{`format("date") | neq("a")`, "path($.a)", false},
		{`path | neq(1) | format("date")`, "path($.a)", false},
	} {
		if got := declFits(sigValue(c.text), sigArgOf(t, c.src)); got != c.fits {
			t.Errorf("%s, given %s: %v", c.text, c.src, got)
		}
	}
}

func TestSigDeclIsRestAware(t *testing.T) {
	for _, c := range []struct {
		fn   string
		i    int
		want string
	}{
		{"join", 0, "0"}, {"join", 1, "1"},
		{"neq", 0, "0"}, {"neq", 5, "0"},
		{"at", 1, "1"}, {"at", 4, "1"},
		{"nof", 1, "1.0"}, {"nof", 3, "1.0"},
		{"match", 1, "1.0"}, {"match", 2, "1.1"}, {"match", 3, "1.0"},
	} {
		want := ""
		for at, a := range funcSig[c.fn].Args {
			if c.want == itoa(at) {
				want = a.Type
			}
			for g, m := range a.Group {
				if c.want == itoa(at)+"."+itoa(g) {
					want = m.Type
				}
			}
		}
		if got := sigDecl(c.fn, c.i); nil == got || want != got.text {
			t.Errorf("%s %d: %v, want %s", c.fn, c.i, got, want)
		}
	}
	for _, none := range []*sigDeclared{
		sigDecl("join", 2), sigDecl("join", -1), sigDecl("empty", 0), sigDecl("nope", 0)} {
		if nil != none {
			t.Errorf("a slot that is not declared answers %s", none.text)
		}
	}
	if sigFits("empty", 0, newInteger(1)) || sigFits("nope", 0, newInteger(1)) {
		t.Error("an argument fits a slot that is not declared")
	}
}

// sigStates writes what a trial could change in a value, each part of it
// by address.
func sigStates(v Val) []string {
	out := []string{}
	walkVals(v, func(n Val) bool {
		out = append(out, fmt.Sprintf("%p %T %s %d %d %q %v %v %v", n, n, n.Canon(), n.Dc(), n.pos(),
			n.vpath(), n.markedType(), n.markedHide(), n.fromSpread()))
		return true
	}, map[Val]bool{})
	return out
}

func TestSigTrialLeavesItsCallerAsItWas(t *testing.T) {
	a := New()
	src := `x: {name: "a", b: {c: [1, "d"]}, &: any} y: [1, {z: hide(2)}] n: 3 e: "" k: type({a: 1})`
	root, err := a.parseEntry(src)
	if nil != err {
		t.Fatal(err)
	}
	ctx := &Ctx{root: root, src: src, prov: newProvenance(src, nil), slot: []string{"q"}}
	res := unifyRoot(root, ctx)
	texts := []string{"integer & min(9)", `string & re("a") | map`, `path & re("a")`,
		`boolean & must(true, "m") | list`, "string"}
	before, held := sigStates(res), *ctx
	prov, errs := len(ctx.prov.paths), slices.Clone(ctx.err)
	decls := []string{}
	for _, text := range texts {
		decls = append(decls, sigStates(sigValue(text).val)...)
	}
	for _, text := range texts {
		for _, arg := range res.(*MapVal).peg {
			declFits(sigValue(text), arg)
		}
	}
	if !slices.Equal(before, sigStates(res)) {
		t.Error("a trial changes its argument")
	}
	if !reflect.DeepEqual(held, *ctx) || prov != len(ctx.prov.paths) || !slices.Equal(errs, ctx.err) {
		t.Error("a trial changes its caller's context")
	}
	after := []string{}
	for _, text := range texts {
		after = append(after, sigStates(sigValue(text).val)...)
	}
	if !slices.Equal(decls, after) {
		t.Error("a trial changes what a slot declares")
	}
}

func TestSigTextThatDeclaresNoValueIsRefused(t *testing.T) {
	for why, texts := range map[string][]string{
		"does not parse": {"", " ", "#x", "min(", `"a`, "& 1", `@"x"`, `@"aontu:gen"`},
		"holds what a declaration can't": {"nil", "minn(0)", "min()", "min(0, 1)", "integer & minn(0)",
			"$.a", ".a", "{a: .b}", "min($.a)", "integer & min($.a)", `integer & must($.a, "m")`,
			`integer & must(maybe($.a), "m")`, "%a", "{%a: 1, b: 1}", "$x", "_", "*1 | integer", "len(*3)",
			`upper("a")`, `semver("1.2.3")`, "path($.a)", "1 + 1", "type(1)", "close({a: 1})", "acyclic()",
			"relate()", "min(string)", `format("nosuch")`, "{&: $.a}", "[any, nil]", "string string",
			"{a: integer}", "{}", "[integer]", "[&: integer]", "string | {a: integer}", "any | [1]",
			"list & len(min(2))", "(map|list) & unique()", "len(1)", "unique()", `must(1, "m")`,
			"constraint & min(1)", "constraint & min($.a)"},
		"does not settle": {"1 & 2", `integer & "a"`, "integer & max(1) & min(2)", `semver & min("1.0.0")`,
			"integer & unique()"},
	} {
		for _, text := range texts {
			want := "signature: a declared value " + why + ": " + text
			for range 2 {
				if msg := sigRefusal(text); want != msg {
					t.Errorf("%q: %q", text, msg)
				}
			}
		}
	}
}

func TestSigValueThatAsksForItselfIsRefused(t *testing.T) {
	for _, line := range []string{
		"selfone(n: integer & selfone(0)) : any",
		`selftwo(s: string, ...n: (trial any, selfthree("a"))) : any`,
		"selfthree(n: map | selftwo(1)) : any",
		"selffour(n: selffour (0)) : any",
	} {
		sig, err := parseSigLine(line)
		if nil != err {
			t.Fatal(err)
		}
		funcSig[sig.Name] = sig
		defer delete(funcSig, sig.Name)
	}
	for text, want := range map[string]string{
		"integer & selfone(0)": "asks for itself",
		`selfthree("a")`:       "asks for itself",
		"map | selftwo(1)":     "asks for itself",
		"selffour (0)":         "asks for itself",
		"selfone(0)":           "holds what a declaration can't",
	} {
		if msg := sigRefusal(text); "signature: a declared value "+want+": "+text != msg {
			t.Errorf("%s: %q", text, msg)
		}
	}
	if msg := sigRefusal(`"integer & selfone(0)"`); "" != msg {
		t.Error(msg)
	}
}

func TestSigValuesAreSharedByEnginesAtOnce(t *testing.T) {
	const n = 16
	texts := []string{"map | integer & max(11)", `list | "race"`, `string & re("^r") | integer & min(11)`}
	args := []string{`{name: "a", b: 1}`, `[1, 2]`, `"race"`, `12`}
	var wg sync.WaitGroup
	wg.Add(n)
	for i := 0; i < n; i++ {
		go func() {
			defer wg.Done()
			fits := ""
			for _, src := range args {
				root, _ := New().Unify("x: " + src)
				arg := root.(*MapVal).peg["x"]
				for _, text := range texts {
					fits += map[bool]string{true: "+", false: "-"}[declFits(sigValue(text), arg)]
				}
				for fn := range funcSig {
					sigFits(fn, 0, arg)
				}
			}
			if "+---+--++--+" != fits {
				t.Errorf("answers %s", fits)
			}
		}()
	}
	wg.Wait()
}
