/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"testing"
)

func TestFormatGrammarsAreTheCommittedGrammars(t *testing.T) {
	dir := filepath.Join("..", "grammar", "format")
	read := func(at string) string {
		text, err := os.ReadFile(at)
		if nil != err {
			t.Fatal(err)
		}
		return strings.ReplaceAll(string(text), "\r\n", "\n")
	}
	entries, err := os.ReadDir(dir)
	if nil != err {
		t.Fatal(err)
	}
	want := map[string][]string{}
	lib := []string{}
	for _, e := range entries {
		if !e.IsDir() {
			want[strings.TrimSuffix(e.Name(), ".abnf")] = []string{read(filepath.Join(dir, e.Name()))}
			continue
		}
		parts, err := os.ReadDir(filepath.Join(dir, e.Name()))
		if nil != err {
			t.Fatal(err)
		}
		texts := []string{}
		main := e.Name() + ".abnf"
		names := []string{}
		for _, p := range parts {
			names = append(names, p.Name())
		}
		sort.SliceStable(names, func(i, j int) bool {
			return main == names[i] || (main != names[j] && names[i] < names[j])
		})
		for _, n := range names {
			texts = append(texts, read(filepath.Join(dir, e.Name(), n)))
		}
		if "lib" == e.Name() {
			lib = texts
		} else {
			want[e.Name()] = texts
		}
	}
	if len(want) != len(formatGrammars) {
		t.Fatalf("staged %d formats, committed %d: run `make formats`", len(formatGrammars), len(want))
	}
	for name, texts := range want {
		if strings.Join(texts, "\x00") != strings.Join(formatGrammars[name], "\x00") {
			t.Fatalf("go/formatgrammars/ is stale for %s: run `make formats`", name)
		}
	}
	if strings.Join(lib, "\n") != formatLibrary {
		t.Fatal("go/formatgrammars/lib/ is stale: run `make formats`")
	}
}

func TestFormatGrammarsPassTheDeterminismCheck(t *testing.T) {
	for name, texts := range formatGrammars {
		for _, text := range texts {
			if g, code, why := readGrammarOf(text, true); nil == g {
				t.Fatalf("%s: %s %s", name, code, why)
			}
		}
		if got, gs, _, _ := formatOf(name); got != name || len(gs) != len(texts) {
			t.Fatalf("%s reads as %s", name, got)
		}
	}
}

func TestFormatGrammarIsReadOnce(t *testing.T) {
	a, _, _ := readFormatGrammar(`v = "a"`)
	b, _, _ := readFormatGrammar(`v = "a"`)
	if a != b {
		t.Fatal("read twice")
	}
}

func TestFormatStepBound(t *testing.T) {
	g, _, _ := readFormatGrammar(`v = *"a"`)
	if _, ok := recogniseFormat(g, strings.Repeat("a", formatStepMax)); ok {
		t.Fatal("past the bound")
	}
	if stop, ok := recogniseFormat(g, strings.Repeat("a", 1000)); !ok || -1 != stop {
		t.Fatal("within the bound")
	}
}

// A scalar type's call reads its text the same way, under the same
// bound, but for an encoding, which its decoder reads.
func TestFormatStepBoundRefuses(t *testing.T) {
	long := strings.Repeat("a", formatStepMax)
	for _, c := range [][3]string{
		{`a: format("v = *\"a\"") & "` + long + `"`, "parse_failed", "format v: the step bound of 1000000 is reached"},
		{`a: semver("1.2.3-` + long + `")`, "scalar_text", "make one:\nthe step bound of 1000000 is reached"},
	} {
		_, err := New().GenerateVars(c[0], nil)
		ae, ok := err.(*AontuError)
		if !ok || c[1] != ae.Code || !strings.Contains(ae.Msg, c[2]) {
			t.Fatalf("%s: got %v", c[1], err)
		}
	}
}

func TestEncodingReadsAsItsGrammar(t *testing.T) {
	differ := []string{}
	for _, c := range []struct {
		name  string
		chars []string
	}{
		{"base64", []string{"A", "E", "B", "/", "=", "-", "!", "\U0001F600"}},
		{"base64url", []string{"A", "E", "B", "_", "=", "+", " ", "\xff"}},
		{"hex", []string{"0", "f", "F", "g", "=", " ", "é", "\U0001F600"}},
	} {
		_, gs, _, _ := formatOf(c.name)
		var each func(text string, left int)
		each = func(text string, left int) {
			if encodedWhy(text, c.name) != grammarWhy(gs, text) {
				differ = append(differ, c.name+" "+strconv.Quote(text))
			}
			for i := 0; i < len(c.chars) && 0 < left; i++ {
				each(text+c.chars[i], left-1)
			}
		}
		each("", 6)
	}
	if 0 < len(differ) {
		t.Fatal(differ)
	}
}

func TestEncodingReadsPastTheStepBound(t *testing.T) {
	long := strings.Repeat("QUJD", 100000)
	_, gs, _, _ := formatOf("base64")
	for _, c := range [][2]string{
		{grammarWhy(gs, long), "the step bound of 1000000 is reached"},
		{encodedWhy(long, "base64"), ""},
		{encodedWhy(long+"!", "base64"), "character 400001, %x21, is not admitted"},
		{encodedWhy(long+"Q", "base64url"), "the text ends too soon"},
		{encodedWhy(strings.Repeat("4142", 150000), "hex"), ""},
	} {
		if c[0] != c[1] {
			t.Fatalf("got %q, want %q", c[0], c[1])
		}
	}
}
