package aontu

import (
	"os"
	"path/filepath"
	"reflect"
	"regexp"
	"slices"
	"strings"
	"testing"
)

func TestSigDeclIsTheSharedDeclaration(t *testing.T) {
	shared, err := os.ReadFile(filepath.Join("..", "test", "spec", "signature.tsv"))
	if nil != err {
		t.Fatal(err)
	}
	norm := func(s string) string { return strings.ReplaceAll(s, "\r\n", "\n") }
	if norm(string(shared)) != norm(sigDeclText) {
		t.Fatal("go/sigdecl.txt does not match " +
			"test/spec/signature.tsv — run `make sig`")
	}
}

func TestSigEveryDeclarationLineRoundTrips(t *testing.T) {
	for _, rawline := range strings.Split(sigDeclText, "\n") {
		line := strings.TrimSpace(rawline)
		if "" == line || strings.HasPrefix(line, "#") {
			continue
		}
		sig, err := parseSigLine(line)
		if nil != err {
			t.Fatalf("parse: %v", err)
		}
		if got := renderSig(sig); got != line {
			t.Fatalf("round-trip: %q => %q", line, got)
		}
	}
}

func TestSigRicherValuesRoundTrip(t *testing.T) {
	cases := []struct {
		line string
		args []ArgSig
	}{
		{`f(n: integer & min(0)) : constraint`,
			[]ArgSig{{Name: "n", Mode: ModeValue, Type: `integer & min(0)`}}},
		{`f(trial c: any, n?: must(min(1), "a, b") & number) : any`,
			[]ArgSig{{Name: "c", Mode: ModeTrial, Type: "any"},
				{Name: "n", Mode: ModeValue, Type: `must(min(1), "a, b") & number`, Opt: true}}},
		{`f(s: "a,b: c)" | "say \"hi\", (" | '\'[') : string`,
			[]ArgSig{{Name: "s", Mode: ModeValue, Type: `"a,b: c)" | "say \"hi\", (" | '\'['`}}},
		{`f(n: (integer|biginteger) & min(0), s: "#") : list`,
			[]ArgSig{{Name: "n", Mode: ModeValue, Type: `(integer|biginteger) & min(0)`},
				{Name: "s", Mode: ModeValue, Type: `"#"`}}},
		{`f(o?: {a?: number, b: [1, 2]}) : map|list`,
			[]ArgSig{{Name: "o", Mode: ModeValue, Type: `{a?: number, b: [1, 2]}`, Opt: true}}},
		{`f(...pr: (trial string & empty(), {a: number, b?: 1}), d?: any) : any`,
			[]ArgSig{{Name: "pr", Mode: ModeValue, Rest: true, Group: []GroupSig{
				{Mode: ModeTrial, Type: "string & empty()"},
				{Mode: ModeValue, Type: "{a: number, b?: 1}"}}},
				{Name: "d", Mode: ModeValue, Type: "any", Opt: true}}},
		{`f(...k?: (string & empty()) | number) : any`,
			[]ArgSig{{Name: "k", Mode: ModeValue, Type: `(string & empty()) | number`, Opt: true, Rest: true}}},
		{`f(text: text) : any`, []ArgSig{{Name: "text", Mode: ModeValue, Type: "text"}}},
		{`f() : any`, []ArgSig{}},
	}
	for _, c := range cases {
		sig, err := parseSigLine(c.line)
		if nil != err {
			t.Fatal(err)
		}
		if got := renderSig(sig); got != c.line {
			t.Errorf("round-trip: %q => %q", c.line, got)
		}
		if !reflect.DeepEqual(sig.Args, c.args) {
			t.Errorf("%s: read as %#v", c.line, sig.Args)
		}
	}
}

func TestSigDeclaredNamesAreTheBuiltinNames(t *testing.T) {
	for name := range funcSig {
		if _, ok := funcArity[name]; !ok {
			t.Fatalf("declared but not a builtin: %s", name)
		}
	}
	for name := range funcArity {
		if _, ok := funcSig[name]; !ok {
			t.Fatalf("builtin but not declared: %s", name)
		}
	}
}

// A declared interval with no wording of its own fails here.
func TestEveryDeclaredIntervalIsWorded(t *testing.T) {
	wording := map[[2]int]string{
		{0, 0}:  "no arguments",
		{0, 1}:  "no arguments or one",
		{0, 2}:  "at most two arguments",
		{1, 1}:  "exactly one argument",
		{1, 2}:  "one argument or two",
		{1, 3}:  "one to three arguments",
		{1, -1}: "one or more arguments",
		{2, 2}:  "exactly two arguments",
		{2, 3}:  "two or three arguments",
		{2, -1}: "two or more arguments",
		{3, 3}:  "exactly three arguments",
		{3, -1}: "three or more arguments",
	}
	for name, ar := range funcArity {
		want, ok := wording[ar]
		if !ok {
			t.Fatalf("%s has an interval with no wording: %v", name, ar)
		}
		given := ar[1] + 1
		if 0 < ar[0] {
			given = ar[0] - 1
		}
		src := "x:" + name + "(" + strings.TrimSuffix(strings.Repeat("1,", given), ",") + ")"
		_, err := New().Generate(src)
		line := name + " takes " + want + ", but was given " + itoa(given)
		if nil == err || !strings.Contains(err.Error(), line) {
			t.Fatalf("%s: want %q in %v", src, line, err)
		}
	}
}

func TestCanonCallsAreDeclaredBuiltins(t *testing.T) {
	files, err := filepath.Glob(filepath.Join("..", "test", "spec", "*.tsv"))
	if nil != err {
		t.Fatal(err)
	}
	str := regexp.MustCompile(`"(?:[^"\\]|\\.)*"`)
	call := regexp.MustCompile(`([A-Za-z_][A-Za-z0-9_]*)\(`)
	rows := 0
	for _, file := range files {
		raw, err := os.ReadFile(file)
		if nil != err {
			t.Fatal(err)
		}
		for _, line := range strings.Split(string(raw), "\n") {
			cols := strings.Split(line, "\t")
			if strings.HasPrefix(line, "#") || 4 > len(cols) ||
				("canon" != cols[1] && "hcanon" != cols[1]) {
				continue
			}
			rows++
			for _, m := range call.FindAllStringSubmatch(str.ReplaceAllString(cols[3], `""`), -1) {
				if _, ok := funcSig[m[1]]; !ok {
					t.Errorf("%s:%s writes %s(, which is no builtin",
						filepath.Base(file), cols[0], m[1])
				}
			}
		}
	}
	if 0 == rows {
		t.Fatal("no canon rows read")
	}
}

// Canon writes a call the document wrote, never another in its
// place. What it may write beside one is listed: the range a count is
// read as, the value super() answers, and move()'s default.
func TestCanonWritesNoCallTheSourceLacks(t *testing.T) {
	files, err := filepath.Glob(filepath.Join("..", "test", "spec", "*.tsv"))
	if nil != err {
		t.Fatal(err)
	}
	beside := map[string][]string{
		"min": {"len", "contains", "nof"}, "max": {"len", "contains", "nof"}, "empty": {"super"}, "pref": {"move"},
	}
	str := regexp.MustCompile(`"(?:[^"\\]|\\.)*"`)
	call := regexp.MustCompile(`([A-Za-z_][A-Za-z0-9_]*)\(`)
	calls := func(text string) map[string]bool {
		out := map[string]bool{}
		for _, m := range call.FindAllStringSubmatch(str.ReplaceAllString(text, `""`), -1) {
			out[m[1]] = true
		}
		return out
	}
	rows := 0
	for _, file := range files {
		raw, err := os.ReadFile(file)
		if nil != err {
			t.Fatal(err)
		}
		for _, line := range strings.Split(string(raw), "\n") {
			cols := strings.Split(line, "\t")
			// An included model's text is not in the row.
			if strings.HasPrefix(line, "#") || 4 > len(cols) ||
				("canon" != cols[1] && "hcanon" != cols[1]) || strings.Contains(cols[2], `@"`) {
				continue
			}
			rows++
			written := calls(cols[2])
			for name := range calls(cols[3]) {
				allowed := slices.ContainsFunc(beside[name], func(b string) bool { return written[b] })
				if _, ok := funcSig[name]; ok && !written[name] && !allowed {
					t.Errorf("%s:%s writes %s(, which its source does not",
						filepath.Base(file), cols[0], name)
				}
			}
		}
	}
	if 0 == rows {
		t.Fatal("no canon rows read")
	}
}

func TestSigMalformedDeclarationsAreErrors(t *testing.T) {
	for _, c := range []struct{ line, why string }{
		{"", "incomplete declaration"},
		{"upper", "incomplete declaration"},
		{strings.Repeat("a", 401), "too long"},
		{"Upper(s: string) : string", "incomplete declaration"},
		{"upper(s: string)", "incomplete declaration"},
		{"upper(s: string):string", "incomplete declaration"},
		{"upper(s: string) : string trailing", "incomplete declaration"},
		{"upper(s: string) : string|", "incomplete declaration"},
		{"upper(s: string) : string # note", "incomplete declaration"},
		{"upper(s: string", "incomplete declaration"},
		{"upper(s: string)) : string", "incomplete declaration"},
		{"upper(s: (integer & min(0)) : string", "incomplete declaration"},
		{"upper(s:\tstring) : string", "not plain text"},
		{"upper(s: \"a\nb\") : string", "not plain text"},
		{"upper(s: \"\u00e9\") : string", "not plain text"},
		{"upper(s: \"\xff\") : string", "not plain text"},
		{"upper(s: \"\x7f\") : string", "not plain text"},
		{"upper(s: string) : string\r", "not plain text"},
		{"upper(s: string) : string\n", "not plain text"},
		{"upper(s:  string) : string", "not as rendered"},
		{"upper(s:  {a: 1}) : string", "not as rendered"},
		{"upper(s: string ) : string", "not as rendered"},
		{"upper(s: string,n: any) : string", "not as rendered"},
		{"upper(s: string,  n: any) : string", "not as rendered"},
		{"upper(...s: (trial  any)) : string", "not as rendered"},
		{"upper(...s: (trial  {a: 1})) : string", "not as rendered"},
		{"upper(...s:  (trial any)) : string", "not as rendered"},
		{"upper(...s: ( any)) : string", "not as rendered"},
		{"upper(bogus s: string) : string", "unknown mode"},
		{"upper(value s: string) : string", "unknown mode"},
		{"upper(...s: (bogus any)) : string", "no choice of words"},
		{"upper(s: trial any) : string", "no choice of words"},
		{"upper(s: string|) : string", "no choice of words"},
		{"upper(s: string||number) : string", "no choice of words"},
		{"upper(...trial s: string) : string", "incomplete argument"},
		{"upper(trial ...s: string) : string", "incomplete argument"},
		{"upper(s) : string", "incomplete argument"},
		{"upper(s: ) : string", "incomplete argument"},
		{"upper(s:string) : string", "incomplete argument"},
		{"upper( ) : string", "incomplete argument"},
		{"upper(, s: string) : string", "incomplete argument"},
		{"upper(s: string,) : string", "incomplete argument"},
		{"upper(s2: string) : string", "incomplete argument"},
		{"upper(...s: ()) : string", "incomplete group member"},
		{"upper(...s: (any, )) : string", "incomplete group member"},
		{"upper(s: a: number) : string", "a colon outside a bracket"},
		{"upper(...s: (trial a: 1)) : string", "a colon outside a bracket"},
		{"upper(s: (integer", "unbalanced bracket"},
		{"upper(s: {a: [1}) : string", "unbalanced bracket"},
		{"upper(s: any]) : string", "unbalanced bracket"},
		{`upper(s: "a) : string`, "unterminated string"},
		{`upper(s: "a\") : string`, "unterminated string"},
		{`upper(s: "a\`, "unterminated string"},
		{`upper(s: 'a") : string`, "unterminated string"},
		{"upper(s: `a`) : string", "a ` outside a string"},
		{"upper(s: string # note) : string", "a # outside a string"},
	} {
		_, err := parseSigLine(c.line)
		if nil == err || !strings.HasPrefix(err.Error(), "signature: "+c.why+": ") {
			t.Errorf("%q: %v, want %s", c.line, err, c.why)
		}
	}
	reg, err := parseSigText("\r\n # note\n \tupper(s: string) : string\t\r\n")
	if nil != err || 1 != len(reg) || nil == reg["upper"] {
		t.Errorf("read as %v, %v", reg, err)
	}
	for text, why := range map[string]string{
		"\u00a0upper(s: string) : string": "not plain text",
		"\u00a0":                          "not plain text",
		"nope\n":                          "incomplete declaration",
		"upper(s: string) : string\nupper(s: string) : string\n": "duplicate declaration",
	} {
		_, err := parseSigText(text)
		if nil == err || !strings.HasPrefix(err.Error(), "signature: "+why+": ") {
			t.Errorf("%q: %v, want %s", text, err, why)
		}
	}
}

func TestSigExportedAccessors(t *testing.T) {
	// The exported render surface the LSP consumes; cross-package
	// calls do not count toward this package's ADR-103 floor, so the
	// accessors are pinned here.
	if got := FuncSignature("pack"); "pack(d: map|list, template t: any, template k?: string & empty()) : map" != got {
		t.Fatalf("pack signature: %q", got)
	}
	if "" != FuncSignature("notafunc") {
		t.Fatal("notafunc has no signature")
	}
	params := FuncSignatureParams("pack")
	if 3 != len(params) || "d: map|list" != params[0] || "template t: any" != params[1] ||
		"template k?: string & empty()" != params[2] {
		t.Fatalf("pack params: %v", params)
	}
	if nil != FuncSignatureParams("notafunc") {
		t.Fatal("notafunc has no params")
	}
}
