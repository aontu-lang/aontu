/* Copyright (c) 2026 Richard Rodger, MIT License */

package main

import (
	"bytes"
	"os"
	"path/filepath"
	"strings"
	"testing"

	aontu "github.com/aontu-lang/aontu/go"
)

var (
	upgradeLang  = strings.Join(strings.SplitN(aontu.VERSION, ".", 3)[:2], ".")
	upgradeDecl  = `%aontu = version: "` + upgradeLang + "\"\n"
	upgradeNewer = "%aontu = version: \"99.0\"\na: 1\n"
)

func upgradeRun(stdin string, args ...string) (string, string, int) {
	var out, errw bytes.Buffer
	code := run(append([]string{"upgrade"}, args...), strings.NewReader(stdin), &out, &errw, false)
	return out.String(), errw.String(), code
}

func upgradeRead(t *testing.T, file string) string {
	t.Helper()
	raw, err := os.ReadFile(file)
	if nil != err {
		t.Fatal(err)
	}
	return string(raw)
}

func TestUpgradePrintsOneFile(t *testing.T) {
	_, files := fmtFiles(t, "a: 1\n", upgradeDecl+"x: 1\n")
	out, errw, code := upgradeRun("", files[0])
	if 0 != code || upgradeDecl+"a: 1\n" != out || "" != errw {
		t.Fatalf("code %d out %q err %q", code, out, errw)
	}
	if out, _, code = upgradeRun("", files[1]); 0 != code || upgradeDecl+"x: 1\n" != out {
		t.Fatalf("current: code %d out %q", code, out)
	}
	if got := upgradeRead(t, files[0]); "a: 1\n" != got {
		t.Fatalf("printing wrote the file: %q", got)
	}
}

func TestUpgradeListCheckDiff(t *testing.T) {
	_, files := fmtFiles(t, "a: 1\n", upgradeDecl+"x: 1\n")
	out, _, code := upgradeRun("", append([]string{"--list"}, files...)...)
	if 0 != code || files[0]+"\n" != out {
		t.Fatalf("list: code %d out %q", code, out)
	}
	out, _, code = upgradeRun("", append([]string{"--check"}, files...)...)
	if 1 != code || files[0]+"\n" != out {
		t.Fatalf("check: code %d out %q", code, out)
	}
	if out, _, code = upgradeRun("", "--check", files[1]); 0 != code || "" != out {
		t.Fatalf("current check: code %d out %q", code, out)
	}
	out, _, code = upgradeRun("", append([]string{"-d"}, files...)...)
	want := "--- a/" + files[0] + "\n+++ b/" + files[0] + "\n" +
		"@@ -1,1 +1,2 @@\n+" + upgradeDecl + " a: 1\n"
	if 0 != code || want != out {
		t.Fatalf("diff: code %d out %q", code, out)
	}
	if got := upgradeRead(t, files[0]); "a: 1\n" != got {
		t.Fatalf("listing wrote the file: %q", got)
	}
}

func TestUpgradeWrite(t *testing.T) {
	_, files := fmtFiles(t, "a: 1\n", upgradeDecl+"x: 1\n",
		"%aontu = { version: \"0.5\", note: \"x\" }\r\na: 1\r\n")
	before, _ := os.Stat(files[1])
	out, _, code := upgradeRun("", append([]string{"-w"}, files...)...)
	if 0 != code || "" != out {
		t.Fatalf("write: code %d out %q", code, out)
	}
	if got := upgradeRead(t, files[0]); upgradeDecl+"a: 1\n" != got {
		t.Fatalf("not upgraded: %q", got)
	}
	if after, _ := os.Stat(files[1]); !after.ModTime().Equal(before.ModTime()) {
		t.Fatal("a current file was rewritten")
	}
	want := "%aontu = { version: \"" + upgradeLang + "\", note: \"x\" }\r\na: 1\r\n"
	if got := upgradeRead(t, files[2]); want != got {
		t.Fatalf("older: %q", got)
	}
	if err := os.WriteFile(files[0], []byte("a: 1\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	if out, _, code = upgradeRun("", "-l", "--write", files[0]); 0 != code || files[0]+"\n" != out {
		t.Fatalf("list+write: code %d out %q", code, out)
	}
	orig := upgradeWriteFile
	defer func() { upgradeWriteFile = orig }()
	upgradeWriteFile = func(string, []byte, os.FileMode) error { return os.ErrPermission }
	if err := os.WriteFile(files[0], []byte("a: 1\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, errw, code := upgradeRun("", "-w", files[0]); 2 != code || !strings.Contains(errw, "cannot write") {
		t.Fatalf("unwritable: %d %q", code, errw)
	}
	if got := upgradeRead(t, files[0]); "a: 1\n" != got {
		t.Fatalf("unwritable: %q", got)
	}
}

// A file that is not upgraded: exit 4, the finding on stderr, nothing
// written, and the other files given with it still done.
func TestUpgradeRefusalsExit4(t *testing.T) {
	_, files := fmtFiles(t, upgradeNewer, "b: 2\n", "%aontu = version: 1\n", "[1, 2]\n")
	out, errw, code := upgradeRun("", files[0])
	want := "aontu: " + files[0] + " was not upgraded\n" +
		"$: version_newer [parse]\n" +
		"  [aontu/version_newer]: this file is written in language version " +
		"99.0, newer than this engine's " + upgradeLang + "\n" +
		"  data: " + files[0] + ":1:19 (nil)\n"
	if 4 != code || "" != out || want != errw {
		t.Fatalf("newer: code %d out %q err %q", code, out, errw)
	}
	if _, _, code = upgradeRun("", "-w", files[0], files[1]); 4 != code {
		t.Fatalf("newer among others: %d", code)
	}
	if got := upgradeRead(t, files[0]); upgradeNewer != got {
		t.Fatalf("a newer file was written: %q", got)
	}
	if got := upgradeRead(t, files[1]); upgradeDecl+"b: 2\n" != got {
		t.Fatalf("the other file was not done: %q", got)
	}
	if _, errw, code = upgradeRun("", files[2]); 4 != code || !strings.Contains(errw, "version_form [parse]") {
		t.Fatalf("form: %d %q", code, errw)
	}
	want = "aontu: " + files[3] + " was not upgraded\n$: version_place [parse]\n" +
		"  the top level of this file is not a map, so %aontu cannot be declared in it\n"
	if _, errw, code = upgradeRun("", files[3]); 4 != code || want != errw {
		t.Fatalf("place: %d %q", code, errw)
	}
}

func TestUpgradeFollowsNoInclude(t *testing.T) {
	_, files := fmtFiles(t, "a: @\"d1.aontu\"\n", upgradeNewer)
	if out, errw, code := upgradeRun("", "-w", files[0]); 0 != code || "" != out+errw {
		t.Fatalf("code %d out %q err %q", code, out, errw)
	}
	if got := upgradeRead(t, files[0]); upgradeDecl+"a: @\"d1.aontu\"\n" != got {
		t.Fatalf("including file: %q", got)
	}
	if got := upgradeRead(t, files[1]); upgradeNewer != got {
		t.Fatalf("included file: %q", got)
	}
}

func TestUpgradeUsageErrorsExit2(t *testing.T) {
	dir, files := fmtFiles(t, "a: 1\n", "b: 1\n")
	out, errw, code := upgradeRun("", files...)
	want := "aontu: upgrade prints one file; with 2, say --write, --list, --check or --diff\n" +
		"aontu upgrade [-w|-l|--check|-d] <file>... (try --help)\n"
	if 2 != code || "" != out || want != errw {
		t.Fatalf("two files: code %d out %q err %q", code, out, errw)
	}
	for _, opt := range []string{"--bogus", "--trust", "--var", "--format"} {
		_, errw, code := upgradeRun("", opt, "x", files[0])
		if 2 != code || "aontu: unknown upgrade option "+opt+" (try --help)\n" != errw {
			t.Fatalf("%s: %d %q", opt, code, errw)
		}
	}
	if _, errw, code = upgradeRun("", "-w"); 2 != code || !strings.Contains(errw, "--write needs a file") {
		t.Fatalf("write stdin: %d %q", code, errw)
	}
	if _, errw, code = upgradeRun("", filepath.Join(dir, "missing.aontu")); 2 != code ||
		!strings.Contains(errw, "cannot read") {
		t.Fatalf("missing: %d %q", code, errw)
	}
	data := filepath.Join(dir, "d.json")
	if err := os.WriteFile(data, []byte("{}"), 0o600); err != nil {
		t.Fatal(err)
	}
	want = "aontu: " + data + " is not aontu source (.aontu), so there is no aontu in it to upgrade\n"
	if _, errw, code = upgradeRun("", data); 2 != code || want != errw {
		t.Fatalf("data: %d %q", code, errw)
	}
	if out, _, code = upgradeRun("", "--help"); 0 != code || !strings.Contains(out, "aontu upgrade") {
		t.Fatalf("help: %d %q", code, out)
	}
}

func TestUpgradeStdin(t *testing.T) {
	if out, _, code := upgradeRun("a: 1\n"); 0 != code || upgradeDecl+"a: 1\n" != out {
		t.Fatalf("stdin: code %d out %q", code, out)
	}
	if out, _, code := upgradeRun("a: 1\n", "--check"); 1 != code || "<stdin>\n" != out {
		t.Fatalf("stdin check: code %d out %q", code, out)
	}
	var errw bytes.Buffer
	code := run([]string{"upgrade"}, failingReader{}, &bytes.Buffer{}, &errw, false)
	if 2 != code || !strings.Contains(errw.String(), "cannot read standard input") {
		t.Fatalf("failing stdin: %d %q", code, errw.String())
	}
}
