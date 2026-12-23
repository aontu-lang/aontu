/* Copyright (c) 2025 Richard Rodger, MIT License */

package main

import (
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func reachesRun(args ...string) (string, string, int) {
	var out, errw bytes.Buffer
	code := run(append([]string{"reaches"}, args...),
		strings.NewReader(""), &out, &errw, false)
	return out.String(), errw.String(), code
}

func reachesFile(t *testing.T, src string) string {
	t.Helper()
	file := filepath.Join(t.TempDir(), "doc.aontu")
	if err := os.WriteFile(file, []byte(src), 0o600); err != nil {
		t.Fatal(err)
	}
	return file
}

const reachesDoc = `a: {dependsOn: [&: relate(), path($.b)]}
b: {dependsOn: [&: relate(), path($.c)], usedBy: [&: relate(), path($.d)]}
c: {}
d: {}
`

func TestReachesAnswersWithThePathAndItsExitCode(t *testing.T) {
	file := reachesFile(t, reachesDoc)

	// THE PATH IS THE ANSWER: "yes" is worth little to an operator
	// asking what a failure would take out.
	out, _, code := reachesRun("$.a", "$.c", file)
	if 0 != code {
		t.Fatalf("code %d: %s", code, out)
	}
	if !strings.Contains(out, "verdict: reaches") ||
		!strings.Contains(out, "$.a -> $.b -> $.c") {
		t.Fatalf("path missing: %s", out)
	}

	// An unreachable pair is a FAILED CHECK, not an error: the question
	// was answered, and the answer was no.
	out, _, code = reachesRun("$.c", "$.a", file)
	if 1 != code || !strings.Contains(out, "$.c does not reach $.a") {
		t.Fatalf("unreachable = %d: %s", code, out)
	}

	// --relation follows one relation, which is the difference between
	// "can this reach that at all" and "can it reach it THIS way".
	if _, _, code = reachesRun("$.a", "$.d", file); 0 != code {
		t.Fatalf("a reaches d over every edge = %d", code)
	}
	if _, _, code = reachesRun(
		"$.a", "$.d", "--relation", "dependsOn", file); 1 != code {
		t.Fatalf("a reaches d over dependsOn alone = %d", code)
	}

	// An endpoint that names no entity is a REFUSAL, not a `no`:
	// answering no would report a typo as a fact about the model.
	out, _, code = reachesRun("$.a", "$.nope", file)
	if 4 != code || !strings.Contains(out, "refer_unresolved") ||
		!strings.Contains(out, "nodes with links: $.a, $.b, $.c, $.d") {
		t.Fatalf("bad endpoint = %d: %s", code, out)
	}

	out, _, code = reachesRun("$.a", "$.c", "--format", "json", file)
	if 0 != code {
		t.Fatalf("code %d", code)
	}
	var report map[string]any
	if err := json.Unmarshal([]byte(out), &report); err != nil {
		t.Fatalf("not JSON: %v", err)
	}
	if nil == report["aontu"] {
		t.Fatalf("envelope missing: %s", out)
	}
	path, _ := report["path"].([]any)
	if 3 != len(path) || "$.a" != path[0] || "$.c" != path[2] {
		t.Fatalf("path: %v", report["path"])
	}
	if _, ok := report["errors"]; ok {
		t.Fatalf("a clean answer carried errors: %s", out)
	}

	// A document that does not stand up has no graph to ask about.
	broken := reachesFile(t, "a: 1\na: 2\n")
	out, _, code = reachesRun("$.a", "$.b", broken)
	if 4 != code || !strings.Contains(out, "scalar_value") {
		t.Fatalf("broken document = %d: %s", code, out)
	}
}

func TestReachesArgumentErrors(t *testing.T) {
	file := reachesFile(t, reachesDoc)
	for _, c := range []struct {
		args []string
		want string
	}{
		{[]string{}, "needs two node paths and one file"},
		{[]string{"a", file}, "needs two node paths and one file"},
		{[]string{"--bogus", "a", "b", file}, "unknown reaches option"},
		{[]string{"a", "b", "--format", "yaml", file}, "--format needs"},
		{[]string{"a", "b", "--relation"}, "--relation needs a name"},
		{[]string{"--trust", "nonsense", "a", "b", file}, "--trust"},
		{[]string{"a", "b", "/no/such/file.aontu"}, "cannot read"},
	} {
		_, errw, code := reachesRun(c.args...)
		if 2 != code || !strings.Contains(errw, c.want) {
			t.Fatalf("%v = %d: %s", c.args, code, errw)
		}
	}

	out, _, code := reachesRun("--help")
	if 0 != code || !strings.Contains(out, "aontu reaches") {
		t.Fatalf("--help = %d", code)
	}
}

// Twin: ts/test/cli.test.ts a-refusal-in-an-included-file-keeps-its-place.
func TestARefusalInAnIncludedFileKeepsItsPlace(t *testing.T) {
	file := reachesFile(t, "k: 1\n@\"./part.aontu\"\n")
	part := filepath.Join(filepath.Dir(file), "part.aontu")
	if err := os.WriteFile(part, []byte("T: { a: length(1) }\n"), 0o600); nil != err {
		t.Fatal(err)
	}
	for _, args := range [][]string{
		{"relations", file},
		{"reaches", "a", "b", file},
		{"jsonschema", file},
		{"trim", "--check", file},
		{"trace", file},
		{"view", "tree", file},
	} {
		var out, errw bytes.Buffer
		run(args, strings.NewReader(""), &out, &errw, false)
		if !strings.Contains(out.String()+errw.String(), "part.aontu:1:9") {
			t.Fatalf("%v lost the place: %s%s", args, out.String(), errw.String())
		}
	}
}

func TestANilRootWithNoCollectedErrorIsReportedNotPanicked(t *testing.T) {
	file := reachesFile(t, "&:\n")
	for _, args := range [][]string{
		{"relations", file},
		{"reaches", "$.b", "$.b", file},
		{"jsonschema", file},
		{"trim", "--check", file},
	} {
		var out, errw bytes.Buffer
		code := run(args, strings.NewReader(""), &out, &errw, false)
		if 4 != code {
			t.Fatalf("%v = %d: %s%s", args, code, out.String(), errw.String())
		}
		// out OR err: jsonschema puts its refusal on stderr, because
		// stdout is the schema's stream.
		if !strings.Contains(out.String()+errw.String(), "elided_value") {
			t.Fatalf("%v did not name the refusal: %s%s",
				args, out.String(), errw.String())
		}
	}
}
