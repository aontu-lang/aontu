/* Copyright (c) 2025 Richard Rodger, MIT License */

// Coverage for the command entry: run() drives everything main does
// except the final os.Exit, on in-memory pipes.

package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"

	aontu "github.com/aontu-lang/aontu/go"
)

func TestRunHelpVersionAndBadOption(t *testing.T) {
	var out, errw bytes.Buffer
	if code := run([]string{"--help"}, nil, &out, &errw, true); code != 0 ||
		!strings.Contains(out.String(), "Usage: aontu") {
		t.Fatalf("help: %d %q", code, out.String())
	}
	out.Reset()
	if code := run([]string{"-v"}, nil, &out, &errw, true); code != 0 ||
		strings.TrimSpace(out.String()) != aontu.VERSION {
		t.Fatalf("version: %d %q", code, out.String())
	}
	if code := run([]string{"--bogus"}, nil, &out, &errw, true); code != 2 ||
		!strings.Contains(errw.String(), "unknown option") {
		t.Fatalf("bad option: %d %q", code, errw.String())
	}
}

func TestRunMistypedVerbIsAUsageError(t *testing.T) {
	var out, errw bytes.Buffer
	code := run([]string{"vet2", "schema.aontu", "data.json"},
		nil, &out, &errw, true)
	if code != 2 {
		t.Fatalf("code: %d", code)
	}
	if !strings.Contains(errw.String(), "evaluates one document, and 3 were given") ||
		!strings.Contains(errw.String(), "mistyped verb reads as a file name") {
		t.Fatalf("stderr: %q", errw.String())
	}
	if out.String() != "" {
		t.Fatalf("stdout: %q", out.String())
	}
}

// The same refusal, reached the other way: the bare form is documented
// as `aontu [options] [file]`, singular, and a second file is a usage
// error rather than a silent discard.
func TestRunTwoFilesIsAUsageError(t *testing.T) {
	var out, errw bytes.Buffer
	code := run([]string{"a.aontu", "b.aontu"}, nil, &out, &errw, true)
	if code != 2 ||
		!strings.Contains(errw.String(), "evaluates one document, and 2 were given") {
		t.Fatalf("%d %q", code, errw.String())
	}
}

func TestRunFileModes(t *testing.T) {
	dir := t.TempDir()
	file := filepath.Join(dir, "m.aontu")
	if err := os.WriteFile(file, []byte("a:1 b:$.a"), 0644); err != nil {
		t.Fatal(err)
	}
	var out, errw bytes.Buffer
	if code := run([]string{file}, nil, &out, &errw, true); code != 0 ||
		!strings.Contains(out.String(), `"b": 1`) {
		t.Fatalf("file json: %d %q", code, out.String())
	}
	out.Reset()
	if code := run([]string{"-c", file}, nil, &out, &errw, true); code != 0 ||
		strings.TrimSpace(out.String()) != `{"a":1,"b":1}` {
		t.Fatalf("file canon: %d %q", code, out.String())
	}
	if code := run([]string{filepath.Join(dir, "missing.aontu")}, nil, &out, &errw, true); code != 1 ||
		!strings.Contains(errw.String(), "cannot read") {
		t.Fatalf("missing file: %d %q", code, errw.String())
	}
	errw.Reset()
	if code := run([]string{filepath.Join(dir, "old.aon")}, nil, &out, &errw, true); code != 2 ||
		!strings.Contains(errw.String(), "withdrawn .aon extension") {
		t.Fatalf("withdrawn extension: %d %q", code, errw.String())
	}
	errw.Reset()
	if code := run([]string{"hash", filepath.Join(dir, "old.aon")}, nil, &out, &errw, true); code != 2 ||
		!strings.Contains(errw.String(), "withdrawn .aon extension") {
		t.Fatalf("withdrawn extension, named verb: %d %q", code, errw.String())
	}
}

func TestRunNestedSyntaxErrorIsFramedInItsFile(t *testing.T) {
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "bad.aontu"), []byte("a:1\nb:]\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	outer := filepath.Join(dir, "outer.aontu")
	if err := os.WriteFile(outer, []byte("x:1\ny: @\"./bad.aontu\"\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	var out, errw bytes.Buffer
	code := run([]string{outer}, nil, &out, &errw, true)
	if code != 1 || !strings.Contains(errw.String(), "bad.aontu:2:3") ||
		!regexp.MustCompile(`2 \| .*b:\]`).MatchString(errw.String()) {
		t.Fatalf("nested frame: %d %q", code, errw.String())
	}
}

func TestRunStdinPipe(t *testing.T) {
	var out, errw bytes.Buffer
	if code := run(nil, strings.NewReader("a:2"), &out, &errw, false); code != 0 ||
		!strings.Contains(out.String(), `"a": 2`) {
		t.Fatalf("stdin pipe: %d %q", code, out.String())
	}
	// A conflicting source reports on stderr with exit 1.
	if code := run(nil, strings.NewReader("a:1 a:2"), &out, &errw, false); code != 1 ||
		errw.Len() == 0 {
		t.Fatalf("stdin conflict: %d %q", code, errw.String())
	}
	// A failing stdin reader reports the read error.
	errw.Reset()
	if code := run(nil, errReader{}, &out, &errw, false); code != 1 ||
		!strings.Contains(errw.String(), "cannot read stdin") {
		t.Fatalf("stdin error: %d %q", code, errw.String())
	}
}

func TestRunReplPath(t *testing.T) {
	var out bytes.Buffer
	code := run(nil, strings.NewReader(":quit\n"), &out, &bytes.Buffer{}, true)
	if code != 0 || !strings.Contains(out.String(), "REPL") {
		t.Fatalf("repl path: %d %q", code, out.String())
	}
}

func TestReplCommandsAndErrors(t *testing.T) {
	var out bytes.Buffer
	in := strings.NewReader(":help\n:json\na:1 a:2\n:quit\n")
	repl("canon", false, trustArg{}, false, in, &out)
	s := out.String()
	for _, want := range []string{"Usage: aontu", "json output", "Cannot"} {
		if !strings.Contains(s, want) {
			t.Fatalf("repl output missing %q:\n%s", want, s)
		}
	}

	out.Reset()
	repl("json", false, trustArg{}, false, errReader{}, &out)
	if !strings.Contains(out.String(), "input error") {
		t.Fatalf("scanner error must be reported: %q", out.String())
	}
}

func TestRenderCanonError(t *testing.T) {
	if _, err := render(aontu.New(), "a:number > 0", "canon"); err == nil {
		t.Fatalf("canon parse error must surface")
	}
}

func TestStdinIsPipe(t *testing.T) {
	_ = stdinIsPipe()
	f, err := os.Open(os.DevNull)
	if err != nil {
		t.Fatal(err)
	}
	f.Close()
	old := os.Stdin
	os.Stdin = f
	defer func() { os.Stdin = old }()
	if !stdinIsPipe() {
		t.Fatalf("an unanswerable stdin must read, not open a REPL")
	}

	// A terminal is not a pipe, which is the arm that opens the REPL.
	if tty := terminalForTest(t); nil != tty {
		os.Stdin = tty
		if stdinIsPipe() {
			t.Fatalf("a terminal must open the REPL")
		}
	}
}

type errReader struct{}

func (errReader) Read([]byte) (int, error) { return 0, errors.New("boom") }

// aontuForFile: the Abs-failure fallback (working directory removed
// out from under a relative path).
func TestAontuForFileAbsFailure(t *testing.T) {
	dir := filepath.Join(t.TempDir(), "gone")
	if err := os.Mkdir(dir, 0755); err != nil {
		t.Fatal(err)
	}
	old, err := os.Getwd()
	if err != nil {
		t.Fatal(err)
	}
	if err := os.Chdir(dir); err != nil {
		t.Fatal(err)
	}
	defer os.Chdir(old)
	os.RemoveAll(dir)
	if a := aontuForFile("x.aontu"); a == nil {
		t.Fatalf("aontuForFile must always build an engine")
	}
}

func TestReplJSONLIsReachableOverAPipe(t *testing.T) {
	dir := t.TempDir()
	file := filepath.Join(dir, "m.aontu")
	if err := os.WriteFile(file, []byte("a: 1\n"), 0o600); nil != err {
		t.Fatal(err)
	}

	var out, errw bytes.Buffer
	// The path is NOT source here: `:load` hands its argument straight
	// to the file reader (repl.go), so a native separator is correct
	// and the sp() rule the trust suites need does not apply.
	in := strings.NewReader(":load " + file + "\n:get $.a\n")
	if code := run([]string{"--jsonl"}, in, &out, &errw, false); 0 != code {
		t.Fatalf("exit %d, stderr %q", code, errw.String())
	}

	text := out.String()
	if !strings.HasSuffix(text, "\n") {
		t.Fatalf("stream does not end in a newline: %q", text)
	}
	lines := strings.Split(strings.TrimSuffix(text, "\n"), "\n")
	if 2 != len(lines) {
		t.Fatalf("want one JSON line per command, got %d: %q", len(lines), text)
	}
	for _, line := range lines {
		var m map[string]any
		if err := json.Unmarshal([]byte(line), &m); nil != err {
			t.Fatalf("not JSON: %q", line)
		}
		if true != m["ok"] {
			t.Fatalf("command failed: %q", line)
		}
	}
	// The last answer is the value the document holds.
	var last map[string]any
	_ = json.Unmarshal([]byte(lines[1]), &last)
	if "1" != last["out"] {
		t.Fatalf("want out 1, got %v", last["out"])
	}
}

var notASCII = []string{"md\uFEFF", "md\u0085", "b\u0130n", "\u00A0md\u00A0", "\u212Amd"}

func TestRunTextExtFlag(t *testing.T) {
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "doc.md"),
		[]byte("# hi\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	entry := filepath.Join(dir, "main.aontu")
	if err := os.WriteFile(entry,
		[]byte("doc: @\"./doc.md\"\n"), 0o644); err != nil {
		t.Fatal(err)
	}

	var out, errw bytes.Buffer
	if code := run([]string{"--text-ext", "md", "-c", entry},
		nil, &out, &errw, true); code != 0 ||
		!strings.Contains(out.String(), `{"doc":"# hi\n"}`) {
		t.Fatalf("widened: %d %q %q", code, out.String(), errw.String())
	}

	// The dotted spelling is the same flag, and two of them accumulate.
	out.Reset()
	if code := run([]string{"--text-ext", ".sql", "--text-ext", "md",
		"-c", entry}, nil, &out, &errw, true); code != 0 ||
		!strings.Contains(out.String(), `{"doc":"# hi\n"}`) {
		t.Fatalf("repeated: %d %q", code, out.String())
	}

	// Every way of spelling it wrong is a usage error rather than a
	// flag that quietly does nothing, a name that is not ASCII too.
	for _, bad := range append([]string{"", ".", "md,", "a b", "md,,sql"}, notASCII...) {
		errw.Reset()
		if code := run([]string{"--text-ext", bad, entry},
			nil, &out, &errw, true); code != 2 ||
			!strings.Contains(errw.String(), "--text-ext needs extensions") {
			t.Fatalf("accepted %q: %d %q", bad, code, errw.String())
		}
	}
	// ... including the flag with no value at all.
	errw.Reset()
	if code := run([]string{entry, "--text-ext"},
		nil, &out, &errw, true); code != 2 ||
		!strings.Contains(errw.String(), "--text-ext needs extensions") {
		t.Fatalf("trailing flag: %d %q", code, errw.String())
	}
}

// THE SAME FLAG ON THE VERB ROAD. takeTrust strips it before a verb
// parses its own tail, and that is a different arm from the bare
// command's loop above -- the split that once let `--trust` reach one
// and not the other.
func TestRunTextExtOnVerbs(t *testing.T) {
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "doc.md"),
		[]byte("# hi\n"), 0o644); err != nil {
		t.Fatal(err)
	}
	entry := filepath.Join(dir, "main.aontu")
	if err := os.WriteFile(entry,
		[]byte("doc: @\"./doc.md\"\n"), 0o644); err != nil {
		t.Fatal(err)
	}

	var out, errw bytes.Buffer
	if code := run([]string{"model", "get", "$.doc", "--text-ext", "md", entry},
		nil, &out, &errw, true); code != 0 ||
		!strings.Contains(out.String(), "# hi") {
		t.Fatalf("verb: %d %q %q", code, out.String(), errw.String())
	}

	// Repeated and dotted, on the verb road too.
	out.Reset()
	if code := run([]string{"model", "get", "$.doc", "--text-ext", ".sql",
		"--text-ext", "md", entry}, nil, &out, &errw, true); code != 0 ||
		!strings.Contains(out.String(), "# hi") {
		t.Fatalf("verb repeated: %d %q", code, out.String())
	}

	for _, bad := range append([]string{"", ".", "md,", "a b"}, notASCII...) {
		errw.Reset()
		if code := run([]string{"model", "get", "$.doc", "--text-ext", bad, entry},
			nil, &out, &errw, true); code != 2 ||
			!strings.Contains(errw.String(), "--text-ext needs extensions") {
			t.Fatalf("verb accepted %q: %d %q", bad, code, errw.String())
		}
	}
	errw.Reset()
	if code := run([]string{"model", "get", "$.doc", entry, "--text-ext"},
		nil, &out, &errw, true); code != 2 ||
		!strings.Contains(errw.String(), "--text-ext needs extensions") {
		t.Fatalf("verb trailing flag: %d %q", code, errw.String())
	}
}

func TestRunBytesExtFlag(t *testing.T) {
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "logo.png"),
		[]byte{0x89, 0x50, 0x4e, 0x47}, 0o644); err != nil {
		t.Fatal(err)
	}
	entry := filepath.Join(dir, "main.aontu")
	if err := os.WriteFile(entry,
		[]byte("logo: @\"./logo.png\"\n"), 0o644); err != nil {
		t.Fatal(err)
	}

	// The widening reads the file's bytes, dotted or not, on both roads.
	for _, args := range [][]string{
		{"--bytes-ext", "png", "-c", entry},
		{"--bytes-ext", ".PNG", "-c", entry},
		{"--bytes-ext", "\v\f\t .PNG \r\n", "-c", entry},
		{"model", "get", "$.logo", "--bytes-ext", "png", entry},
	} {
		var out, errw bytes.Buffer
		if code := run(args, nil, &out, &errw, true); code != 0 ||
			!strings.Contains(out.String(), "iVBORw==") {
			t.Fatalf("%v: %d %q %q", args, code, out.String(), errw.String())
		}
	}

	// It has the limits of --text-ext ...
	for _, road := range [][]string{{}, {"model", "get", "$.logo"}} {
		for _, bad := range append([]string{"", ".", "png,", "a b", "png,,wasm"}, notASCII...) {
			var out, errw bytes.Buffer
			args := append(append([]string{}, road...), "--bytes-ext", bad, entry)
			if code := run(args, nil, &out, &errw, true); code != 2 ||
				!strings.Contains(errw.String(), "--bytes-ext needs extensions, "+
					"without dots (--bytes-ext png,wasm)") {
				t.Fatalf("accepted %q: %d %q", bad, code, errw.String())
			}
		}
		var out, errw bytes.Buffer
		args := append(append([]string{}, road...), entry, "--bytes-ext")
		if code := run(args, nil, &out, &errw, true); code != 2 ||
			!strings.Contains(errw.String(), "--bytes-ext needs extensions") {
			t.Fatalf("trailing flag: %d %q", code, errw.String())
		}

		// ... and no extension is in both lists, however it is spelled.
		errw.Reset()
		args = append(append([]string{}, road...),
			"--text-ext", "md,png", "--bytes-ext", ".PNG", entry)
		if code := run(args, nil, &out, &errw, true); code != 2 || errw.String() !=
			"aontu: --text-ext and --bytes-ext need different extensions (png is in both)\n" {
			t.Fatalf("both: %d %q", code, errw.String())
		}
	}
}

// In the entry's own package its declaration reads first, and a flag
// adds only an extension the declaration does not name.
func TestRunTheEntrysPackageReadsItsListsThenTheFlags(t *testing.T) {
	dir := t.TempDir()
	for name, body := range map[string]string{
		"pkg.aontu": "pkg: { path: \"corp.example/own\", text_ext: [\"md\"]," +
			" bytes_ext: [\"png\"] }\n",
		"doc.md":   "# d\n",
		"logo.png": "\x89PNG",
		"q.sql":    "select 1;\n",
		"seal.bin": "hi",
		"main.aontu": "doc: @\"./doc.md\"\nlogo: @\"./logo.png\"\n" +
			"q: @\"./q.sql\"\nseal: @\"./seal.bin\"\n",
	} {
		if err := os.WriteFile(filepath.Join(dir, name), []byte(body), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	entry := filepath.Join(dir, "main.aontu")

	var out, errw bytes.Buffer
	if code := run([]string{"--text-ext", "png,sql", "--bytes-ext", "md,bin", "-c", entry},
		nil, &out, &errw, true); 0 != code || out.String() !=
		`{"doc":"# d\n","logo":bytes("iVBORw=="),"q":"select 1;\n","seal":bytes("aGk=")}`+"\n" {
		t.Fatalf("flags: %d %q %q", code, out.String(), errw.String())
	}

	out.Reset()
	errw.Reset()
	if code := run([]string{"-c", entry}, nil, &out, &errw, true); 1 != code ||
		!strings.Contains(out.String()+errw.String(),
			"include not readable: ./q.sql (extension: .sql)") {
		t.Fatalf("no flags: %d %q %q", code, out.String(), errw.String())
	}
}

// evalReportOf drives the bare command in json mode and reads the
// envelope back, so the assertions are about the SHAPE rather than
// about a formatting of it.
func evalReportOf(t *testing.T, args ...string) (evalReportJSON, int, string) {
	t.Helper()
	var out, errw bytes.Buffer
	code := run(args, strings.NewReader(""), &out, &errw, false)
	var report evalReportJSON
	if err := json.Unmarshal(out.Bytes(), &report); nil != err {
		t.Fatalf("not JSON (%v): %q", err, out.String())
	}
	return report, code, errw.String()
}

// THE DEFAULT ENTRY POINT WAS THE ONE AN AGENT HAD TO PARSE WITH A
// REGULAR EXPRESSION: every verb but this one could answer as an
// object, and this is the one an agent reaches for first.
func TestRunBareFormatJSON(t *testing.T) {
	dir := t.TempDir()
	good := filepath.Join(dir, "good.aontu")
	if err := os.WriteFile(good, []byte("a:1 b:$.a"), 0o644); nil != err {
		t.Fatal(err)
	}

	report, code, errs := evalReportOf(t, "--format", "json", good)
	if 0 != code || "" != errs {
		t.Fatalf("good: %d %q", code, errs)
	}
	if "eval" != report.Aontu.Verb || aontu.VERSION != report.Aontu.Version {
		t.Errorf("producer: %+v", report.Aontu)
	}
	if !report.OK || 0 != len(report.Findings) {
		t.Errorf("good: ok=%v findings=%d", report.OK, len(report.Findings))
	}
	// The `out` string is exactly what the text form prints.
	var text, errw bytes.Buffer
	if 0 != run([]string{good}, strings.NewReader(""), &text, &errw, false) {
		t.Fatalf("text form: %q", errw.String())
	}
	if strings.TrimSuffix(text.String(), "\n") != report.Out {
		t.Errorf("out differs from the text form:\n%q\n%q",
			report.Out, text.String())
	}

	// The canon answer travels the same way: `--canon` chooses what the
	// answer IS, `--format` how it is wrapped.
	canon, _, _ := evalReportOf(t, "-c", "--format", "json", good)
	if `{"a":1,"b":1}` != canon.Out {
		t.Errorf("canon out: %q", canon.Out)
	}
}

// THE FAILURE IS THE POINT. A finding with a code an agent can hand
// straight to `aontu explain`, and the class from the registry both
// ports hold set-equal.
func TestRunBareFormatJSONFailure(t *testing.T) {
	dir := t.TempDir()
	bad := filepath.Join(dir, "bad.aontu")
	if err := os.WriteFile(bad, []byte("a: 1 & 2\n"), 0o644); nil != err {
		t.Fatal(err)
	}

	report, code, errs := evalReportOf(t, "--format", "json", bad)
	if 1 != code {
		t.Fatalf("exit %d, want 1", code)
	}
	if "" != errs {
		t.Errorf("json mode wrote to stderr: %q", errs)
	}
	if report.OK || "" != report.Out {
		t.Errorf("failure: ok=%v out=%q", report.OK, report.Out)
	}
	if 1 != len(report.Findings) {
		t.Fatalf("findings: %+v", report.Findings)
	}
	f := report.Findings[0]
	if "scalar_value" != f.Code || "conflict" != f.Class ||
		"$" != f.Path || "error" != f.Severity {
		t.Errorf("finding: %+v", f)
	}
	// THE HEADLINE ONLY: the frames under it are drawn for a person,
	// and only the first line is held to parity between the ports.
	if "[aontu/scalar_value]: Cannot unify values at path $.a" != f.Message {
		t.Errorf("message: %q", f.Message)
	}
	if 0 != len(f.Sites) {
		t.Errorf("sites: %+v", f.Sites)
	}
	if nil != f.Hint {
		t.Errorf("the hint tables are not in cross-port parity: %q", *f.Hint)
	}
}

// The stdin entry answers the same way, and the flag itself is checked.
func TestRunBareFormatJSONOverStdin(t *testing.T) {
	var out, errw bytes.Buffer
	code := run([]string{"--format", "json"},
		strings.NewReader("a: 1 & 2\n"), &out, &errw, false)
	if 1 != code || !strings.Contains(out.String(), `"scalar_value"`) {
		t.Fatalf("stdin: %d %q %q", code, out.String(), errw.String())
	}

	for _, args := range [][]string{
		{"--format", "yaml"}, {"--format"},
	} {
		errw.Reset()
		if code := run(args, strings.NewReader(""), &out, &errw, false); 2 != code ||
			!strings.Contains(errw.String(), "--format needs text or json") {
			t.Errorf("%v: %d %q", args, code, errw.String())
		}
	}
}

// A THROW THE ENGINE DID NOT COLLECT carries no code, and is reported
// as the text alone rather than as an invented one. The path is
// reachable only through the emitter, so it is driven there.
func TestEmitJSONWithoutAFinding(t *testing.T) {
	var out, errw bytes.Buffer
	code := emit(aontu.New(), "a: 1 & 2\n", "json", "json", &out, &errw)
	if 1 != code || !strings.Contains(out.String(), `"findings"`) {
		t.Fatalf("emit: %d %q", code, out.String())
	}
	if 0 != len(evalFinding(errors.New("boom"))) {
		t.Error("a foreign error should carry no finding")
	}
}

func TestVacuitySignals(t *testing.T) {
	dir := t.TempDir()
	plain := filepath.Join(dir, "plain.aontu")
	if err := os.WriteFile(plain, []byte("a: { b: 1 }\n"), 0o644); nil != err {
		t.Fatal(err)
	}

	say := func(args ...string) (string, string, int) {
		t.Helper()
		var out, errw bytes.Buffer
		code := run(args, strings.NewReader(""), &out, &errw, false)
		return out.String(), errw.String(), code
	}

	// `pass` over NO declarations: the graph is not sound, it is
	// unexamined.
	out, errs, code := say("relations", plain)
	if 0 != code || !strings.Contains(out, "verdict: pass") ||
		!strings.Contains(errs, "declares no relations") {
		t.Errorf("relations: %d %q %q", code, out, errs)
	}

	// A figure identical to what the same kind draws for `{}`.
	out, errs, code = say("view", "graph", plain)
	if 0 != code || !strings.Contains(out, "flowchart LR") ||
		!strings.Contains(errs, "nothing to draw") {
		t.Errorf("view: %d %q %q", code, out, errs)
	}

	// AND THE NEGATIVE: a document that DOES declare says nothing.
	graph := filepath.Join(dir, "graph.aontu")
	if err := os.WriteFile(graph,
		[]byte("a: {dependsOn: relate() & acyclic() & [path($.b)]}\nb: {}\n"),
		0o644); nil != err {
		t.Fatal(err)
	}
	if _, errs, _ = say("relations", graph); strings.Contains(
		errs, "declares no relations") {
		t.Errorf("a declaring document was called vacuous: %q", errs)
	}
}

// Mirrors vacuity-of-a-poset-of-several-documents in ts/test/cli.test.ts.
func TestVacuityOfAPosetOfSeveralDocuments(t *testing.T) {
	dir := t.TempDir()
	doc := func(name, src string) string {
		file := filepath.Join(dir, name+".aontu")
		if err := os.WriteFile(file, []byte(src+"\n"), 0o644); nil != err {
			t.Fatal(err)
		}
		return file
	}
	g := doc("g", "a: number")
	s := doc("s", "a: 1")
	e := doc("e", "{}")
	view := func(args ...string) (string, string) {
		t.Helper()
		var out, errw bytes.Buffer
		if code := run(append([]string{"view", "poset"}, args...),
			strings.NewReader(""), &out, &errw, false); 0 != code {
			t.Fatalf("view poset %v: exit %d", args, code)
		}
		return out.String(), errw.String()
	}

	// The first document the most general: the order is drawn, and
	// nothing is said of it.
	out, errs := view(g, s)
	if "%% aontu subsumption poset  profile=defaults  documents=2  nodes=2\n"+
		"graph BT\n  n0[\"g\"]\n  n1[\"s\"]\n  n1 --> n0\n" != out || "" != errs {
		t.Errorf("drawn: %q %q", out, errs)
	}
	if _, errs = view(e, s); "" != errs {
		t.Errorf("empty first: %q", errs)
	}

	// One document has no order to draw, whatever it declares.
	out, errs = view(g)
	if !strings.Contains(out, "documents=1  nodes=1") ||
		!strings.HasPrefix(errs, "aontu: nothing to draw: ") {
		t.Errorf("one: %q %q", out, errs)
	}
}

// Mirrors bare-command-exact-numbers in ts/test/cli.test.ts.
func TestRunExactNumbers(t *testing.T) {
	const src = "x: 12345678901234567890.5\ny: 1.0\nz: 0.1\n"
	dir := filepath.Join(t.TempDir(), `a\b`)
	if err := os.MkdirAll(dir, 0o755); err != nil {
		t.Fatal(err)
	}
	file := filepath.Join(dir, "m.aontu")
	if err := os.WriteFile(file, []byte(src), 0o644); err != nil {
		t.Fatal(err)
	}
	var out, errw bytes.Buffer
	want := "{\n  \"x\": 12345678901234567890.5,\n  \"y\": 1,\n  \"z\": 0.1\n}\n"
	if code := run([]string{"--exact-numbers", file}, nil, &out, &errw, true); code != 0 ||
		out.String() != want {
		t.Fatalf("file: %d %q %q", code, out.String(), errw.String())
	}
	for _, c := range []struct {
		args []string
		want string
	}{
		{[]string{"--exact-numbers", "-c"}, `{"x":0d12345678901234567890.5,"y":1,"z":0d0.1}`},
		{[]string{"-c"}, `{"x":12345678901234567000.0,"y":1.0,"z":0.1}`},
	} {
		out.Reset()
		if code := run(c.args, strings.NewReader(src), &out, &errw, false); code != 0 ||
			strings.TrimSpace(out.String()) != c.want {
			t.Fatalf("stdin %v: %d %q", c.args, code, out.String())
		}
	}
	out.Reset()
	if code := run(nil, strings.NewReader("y: 1.0 & integer"), &out, &errw, false); code != 1 {
		t.Fatalf("1.0 is a float without the flag: %d %q", code, out.String())
	}

	out.Reset()
	session := ":canon\ny: 1.0 & integer\n:load " + file + "\n:get $.x\n:why $.z\n:json\n:get $.x\n:quit\n"
	repl("json", true, trustArg{}, true, strings.NewReader(session), &out)
	why, _ := json.Marshal(map[string]any{"ok": true, "out": "$.z = 0d0.1\n  1. 0d0.1  " + file + ":3:4"})
	for _, want := range []string{
		`{"ok":true,"out":"{\"y\":1}"}`,
		`{\"x\":0d12345678901234567890.5,\"y\":1,\"z\":0d0.1}"}`,
		`{"ok":true,"out":"0d12345678901234567890.5"}`,
		string(why),
		`{"ok":true,"out":"12345678901234567890.5"}`,
	} {
		if !strings.Contains(out.String(), want) {
			t.Fatalf("repl output missing %s:\n%s", want, out.String())
		}
	}
}

// Mirrors cli-canon-refuses-an-unknown-function in ts/test/cli.test.ts.
func TestRunCanonUnknownFunction(t *testing.T) {
	// An arm is no exception: the call is refused wherever it stands.
	for _, src := range []string{"x: nosuchfn(1)", "x: rel() & path($.a)", "x: {a: nosuchfn(1)}",
		"x: nosuchfn(1) | 2"} {
		var out, errw bytes.Buffer
		if code := run([]string{"-c"}, strings.NewReader(src), &out, &errw, false); code != 1 ||
			!strings.Contains(errw.String(), "[aontu/unknown_function]") {
			t.Fatalf("%s: %d %q", src, code, errw.String())
		}
	}
}
