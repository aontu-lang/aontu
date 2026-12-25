/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"

	multisource "github.com/tabnas/multisource/go"
)

func srcPath(p string) string {
	return strings.ReplaceAll(p, "\\", "/")
}

func trustWorld(t *testing.T) (dir, root string) {
	t.Helper()
	dir = t.TempDir()
	root = filepath.Join(dir, "root")
	if err := os.MkdirAll(filepath.Join(root, "sub"), 0o700); err != nil {
		t.Fatal(err)
	}
	files := map[string]string{
		filepath.Join(root, "in.aontu"):          "f: 11",
		filepath.Join(root, "nest.aontu"):        "@\"./in.aontu\"\ng: 22",
		filepath.Join(root, "sub", "deep.aontu"): "h: 33",
		filepath.Join(dir, "secret.aontu"):       `secret: "outside"`,
	}
	for path, src := range files {
		if err := os.WriteFile(path, []byte(src), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	if err := os.Symlink(filepath.Join(dir, "secret.aontu"),
		filepath.Join(root, "link.aontu")); err != nil {
		// Not fatal: trustSymlink skips the calling test.
		t.Logf("symlink unavailable on this platform: %v", err)
	}
	return dir, root
}

// trustSymlink skips the calling test when the world's symlink could
// not be created, which on Windows is a privilege question rather than
// a defect in anything this suite is testing.
func trustSymlink(t *testing.T, root string) {
	t.Helper()
	if _, err := os.Lstat(filepath.Join(root, "link.aontu")); err != nil {
		t.Skip("symlink not available on this platform")
	}
}

func trustCode(t *testing.T, trust *TrustOptions, src string) string {
	t.Helper()
	a := New()
	a.Trust = trust
	_, err := a.Generate(src)
	if err == nil {
		return ""
	}
	ae, ok := err.(*AontuError)
	if !ok {
		t.Fatalf("expected *AontuError, got %T: %v", err, err)
	}
	return ae.Code
}

func TestTrustNoneDeniesEveryInclude(t *testing.T) {
	_, root := trustWorld(t)
	code := trustCode(t, &TrustOptions{IncludeNone: true},
		`a:@"`+srcPath(root)+`/in.aontu"`)
	if "include_denied" != code {
		t.Fatalf("code: %q", code)
	}
}

func TestTrustMemIsTheWholeWorld(t *testing.T) {
	mem := map[string]string{"/virtual/x.aontu": "m: 33"}
	a := New()
	a.Trust = &TrustOptions{IncludeMem: mem}
	out, err := a.Generate(`a:@"/virtual/x.aontu"`)
	if err != nil {
		t.Fatal(err)
	}
	if m := out.(map[string]any)["a"].(map[string]any); int64(33) != m["m"] {
		t.Fatalf("mem load: %v", out)
	}

	// A miss in the declared set is NOT-FOUND, not denial: the allowed
	// mechanism ran and missed.
	b := New()
	b.Trust = &TrustOptions{IncludeMem: mem}
	if _, err := b.Generate(`a:@"/nope.aontu"`); err == nil ||
		!strings.Contains(err.Error(), "not found") {
		t.Fatalf("mem miss: %v", err)
	}
}

func TestBundledModelIsNotShadowedByMem(t *testing.T) {
	a := New()
	a.Trust = &TrustOptions{IncludeMem: map[string]string{
		"aontu:system": "system: {HIJACKED: 1}",
	}}
	out, err := a.Generate("@\"aontu:system\"\np: $.aontu.System.Port & {}")
	if err != nil {
		t.Fatal(err)
	}
	m := out.(map[string]any)
	if _, hijacked := m["HIJACKED"]; hijacked {
		t.Fatalf("bundled model was shadowed: %v", out)
	}
	p, ok := m["p"].(map[string]any)
	if !ok || "in" != p["direction"] {
		t.Fatalf("engine copy not served: %v", out)
	}
}

func TestTrustRootConfinesBelowTheRoot(t *testing.T) {
	_, root := trustWorld(t)

	a := New()
	a.Trust = &TrustOptions{IncludeRoot: root}
	out, err := a.Generate(`a:@"` + srcPath(root) + `/sub/deep.aontu"`)
	if err != nil {
		t.Fatal(err)
	}
	if m := out.(map[string]any)["a"].(map[string]any); int64(33) != m["h"] {
		t.Fatalf("in-root load: %v", out)
	}

	code := trustCode(t, &TrustOptions{IncludeRoot: root},
		`a:@"`+srcPath(root)+`/../secret.aontu"`)
	if "include_denied" != code {
		t.Fatalf("escape code: %q", code)
	}
}

// Confinement is realpath-then-prefix-check: a symlink INSIDE the root
// pointing outside it is an escape, not a loophole.
func TestTrustRootDeniesASymlinkEscape(t *testing.T) {
	_, root := trustWorld(t)
	trustSymlink(t, root)
	code := trustCode(t, &TrustOptions{IncludeRoot: root},
		`a:@"`+srcPath(root)+`/link.aontu"`)
	if "include_denied" != code {
		t.Fatalf("symlink code: %q", code)
	}
}

// Mirrors atRoot in ts/test/trust.test.ts.
func trustEntry(root string, trust *TrustOptions, bytesExt []string, src string) (any, error) {
	a := NewWithBase(root)
	a.File = filepath.Join(root, "main.aontu")
	if err := os.WriteFile(a.File, []byte(src), 0o600); err != nil {
		return nil, err
	}
	a.Trust = trust
	a.BytesExt = bytesExt
	return a.Generate(src)
}

// Mirrors root-reads-no-package-file-above-the-root in ts/test/trust.test.ts.
func TestTrustRootReadsNoPackageFileAboveTheRoot(t *testing.T) {
	dir, root := trustWorld(t)
	if err := os.WriteFile(filepath.Join(root, "x.bin"), []byte("hello"), 0o600); err != nil {
		t.Fatal(err)
	}
	read := func(trust *TrustOptions, bytesExt []string) string {
		out, err := trustEntry(root, trust, bytesExt, `x: @"./x.bin"`)
		if ae, ok := err.(*AontuError); ok {
			return ae.Code
		} else if nil != err {
			t.Fatal(err)
		}
		j, _ := json.Marshal(out)
		return string(j)
	}
	confined := func(at string) [2]string {
		trust := &TrustOptions{IncludeRoot: at}
		return [2]string{read(trust, nil), read(trust, []string{"bin"})}
	}
	unpackaged := confined(root)
	if want := [2]string{"include_extension", `{"x":"aGVsbG8="}`}; want != unpackaged {
		t.Fatalf("no package: %q", unpackaged)
	}
	for _, c := range [][2]string{{"text_ext", `"hello"`}, {"bytes_ext", `"aGVsbG8="`}} {
		list, want := c[0], `{"x":`+c[1]+`}`
		if err := os.WriteFile(filepath.Join(dir, "pkg.aontu"),
			[]byte("pkg: "+list+": [\"bin\"]\n"), 0o600); err != nil {
			t.Fatal(err)
		}
		if got := confined(root); unpackaged != got {
			t.Fatalf("%s above the root: %q", list, got)
		}
		if got := confined(dir)[0]; want != got {
			t.Fatalf("%s at the root: %s", list, got)
		}
		if got := read(nil, nil); want != got {
			t.Fatalf("%s with no root: %s", list, got)
		}
	}
}

// Mirrors root-denies-a-package-file-linked-outside in ts/test/trust.test.ts.
func TestTrustRootDeniesAPackageFileLinkedOutside(t *testing.T) {
	dir, root := trustWorld(t)
	trustSymlink(t, root)
	outside := filepath.Join(dir, "outside.aontu")
	if err := os.WriteFile(outside, []byte("pkg: bytes_ext: [\"bin\"]\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	pkg := filepath.Join(root, "pkg.aontu")
	if err := os.Symlink(outside, pkg); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(root, "x.bin"), []byte("hello"), 0o600); err != nil {
		t.Fatal(err)
	}
	fail := func(src string) *AontuError {
		_, err := trustEntry(root, &TrustOptions{IncludeRoot: root}, nil, src)
		ae, _ := err.(*AontuError)
		if nil == ae {
			t.Fatalf("%s: %v", src, err)
		}
		return ae
	}
	link := fail(`x: @"./link.aontu"`)
	for _, src := range []string{`x: @"./x.bin"`, `x: @"x.bin"`, `x: @"./in.aontu"`} {
		got := fail(src)
		if link.Code != got.Code || strings.Replace(link.Msg, "./link.aontu", pkg, 1) != got.Msg ||
			link.Row != got.Row || link.Col != got.Col {
			t.Fatalf("%s: %+v", src, got)
		}
	}
	if got := fail(`x: @"corp.example/x"`); "module_missing" != got.Code {
		t.Fatalf("a module import read the package file: %+v", got)
	}
}

func trustPut(t *testing.T, dir, rel, src string) {
	t.Helper()
	file := filepath.Join(dir, filepath.FromSlash(rel))
	if err := os.MkdirAll(filepath.Dir(file), 0o700); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(file, []byte(src), 0o600); err != nil {
		t.Fatal(err)
	}
}

func trustAnswer(t *testing.T, root string, trust *TrustOptions, src string) string {
	t.Helper()
	out, err := trustEntry(root, trust, nil, src)
	if ae, ok := err.(*AontuError); ok {
		return strings.SplitN(ae.Msg, "\n", 2)[0]
	} else if nil != err {
		t.Fatal(err)
	}
	j, _ := json.Marshal(out)
	return string(j)
}

func trustVendorCfg(t *testing.T, root string) {
	trustPut(t, root, "aontu_meta/vendor/alias/cfg/pkg.aontu", "pkg: { path: \"corp.example/cfg\" }\n")
	trustPut(t, root, "aontu_meta/vendor/alias/cfg/main.aontu", "v: 1\n")
}

// trustPinned is an import of the module at path, pinned to what means
// means.
func trustPinned(path, means string) string {
	v, _ := New().Unify(means)
	return `x: @"` + path + "#" + CanonHash(v) + `"`
}

const (
	trustDeclaresCfg = "dep: { \"alias:cfg\": { pkg: \"corp.example/cfg\" } }\n"
	trustLocksCfg    = "{\"lock\":{\"alias:cfg\":{\"canon\":\"aon1-other\",\"pkg\":\"corp.example/cfg\"}}}\n"
	trustMovedX      = "pkg: { path: \"corp.example/x\" }\nmoved: \"corp.example/y\"\n"
)

// Mirrors root-resolves-no-module-from-above-the-root in ts/test/trust.test.ts.
func TestTrustRootResolvesNoModuleFromAboveTheRoot(t *testing.T) {
	dir, root := trustWorld(t)
	trustPut(t, root, "pkg.aontu", "pkg: { path: \"corp.example/app\" }\n")
	trustVendorCfg(t, root)
	alias, mod := `x: @"alias:cfg"`, `x: @"corp.example/x"`
	cfg := trustPinned("alias:cfg", "v: 1")
	confined := func(src string) string {
		return trustAnswer(t, root, &TrustOptions{IncludeRoot: root}, src)
	}
	open := func(src string) [2]string {
		return [2]string{trustAnswer(t, root, &TrustOptions{IncludeRoot: dir}, src),
			trustAnswer(t, root, nil, src)}
	}

	undeclared := confined(cfg)
	if want := "[aontu/module_missing]: alias not declared: alias:cfg " +
		"(declare it under dep in pkg.aontu)"; want != undeclared {
		t.Fatalf("undeclared: %s", undeclared)
	}
	trustPut(t, dir, "pkg.aontu", trustDeclaresCfg)
	if got := confined(cfg); undeclared != got {
		t.Fatalf("alias above the root: %s", got)
	}
	if got := open(cfg); [2]string{`{"x":{"v":1}}`, `{"x":{"v":1}}`} != got {
		t.Fatalf("alias inside: %q", got)
	}

	trustPut(t, dir, "aontu_meta/pkg-lock.aontu", trustLocksCfg)
	if got := confined(alias); undeclared != got {
		t.Fatalf("lockfile above the root: %s", got)
	}
	integrity := regexp.MustCompile(`^\[aontu/module_integrity\]: module integrity: alias:cfg expected aon1-other got `)
	for _, got := range open(alias) {
		if !integrity.MatchString(got) {
			t.Fatalf("lockfile inside: %s", got)
		}
	}

	missing := confined(mod)
	if want := "[aontu/module_missing]: module not fetched: corp.example/x (run: aontu sync)"; want != missing {
		t.Fatalf("vendored nowhere: %s", missing)
	}
	trustPut(t, dir, "aontu_meta/vendor/corp.example/x/pkg.aontu", trustMovedX)
	trustPut(t, dir, "aontu_meta/vendor/corp.example/x/main.aontu", "w: 1\n")
	if got := confined(mod); missing != got {
		t.Fatalf("vendored above the root: %s", got)
	}
	for _, got := range open(mod) {
		if !strings.HasPrefix(got, "[aontu/module_moved]: module moved: corp.example/x ") {
			t.Fatalf("vendored inside: %s", got)
		}
	}
}

// Mirrors root-resolves-a-module-from-inside-the-root in ts/test/trust.test.ts.
func TestTrustRootResolvesAModuleFromInsideTheRoot(t *testing.T) {
	_, root := trustWorld(t)
	alias, mod := `x: @"alias:cfg"`, trustPinned("corp.example/x", "w: 1")
	both := func(src, sub string) [2]string {
		at := filepath.Join(root, sub)
		return [2]string{trustAnswer(t, at, &TrustOptions{IncludeRoot: root}, src),
			trustAnswer(t, at, nil, src)}
	}
	trustVendorCfg(t, root)
	trustPut(t, root, "aontu_meta/vendor/corp.example/x/pkg.aontu", "pkg: { path: \"corp.example/x\" }\n")
	trustPut(t, root, "aontu_meta/vendor/corp.example/x/main.aontu", "w: 1\n")
	if got := both(mod, ""); [2]string{`{"x":{"w":1}}`, `{"x":{"w":1}}`} != got {
		t.Fatalf("vendored at the root: %q", got)
	}
	below := both(mod, "sub")
	if !strings.Contains(below[0], "module not fetched: corp.example/x") || below[0] != below[1] {
		t.Fatalf("no package file below the root: %q", below)
	}

	trustPut(t, root, "pkg.aontu", "pkg: { path: \"corp.example/app\" }\n"+trustDeclaresCfg)
	if got := both(trustPinned("alias:cfg", "v: 1"), ""); [2]string{`{"x":{"v":1}}`, `{"x":{"v":1}}`} != got {
		t.Fatalf("alias at the root: %q", got)
	}
	trustPut(t, root, "aontu_meta/pkg-lock.aontu", trustLocksCfg)
	got := both(alias, "")
	if !strings.HasPrefix(got[0], "[aontu/module_integrity]: module integrity: alias:cfg expected aon1-other got ") ||
		got[0] != got[1] {
		t.Fatalf("lockfile at the root: %q", got)
	}
}

// Mirrors root-denies-a-module-file-linked-outside in ts/test/trust.test.ts.
func TestTrustRootDeniesAModuleFileLinkedOutside(t *testing.T) {
	dir, root := trustWorld(t)
	trustSymlink(t, root)
	link := trustAnswer(t, root, &TrustOptions{IncludeRoot: root}, `x: @"./link.aontu"`)
	out := filepath.Join(dir, "out")
	for _, c := range [][3]string{
		{"aontu_meta/pkg-lock.aontu", trustLocksCfg, `x: @"alias:cfg"`},
		{"pkg.aontu", trustDeclaresCfg, `x: @"alias:cfg"`},
		{"aontu_meta/vendor", "", `x: @"corp.example/x"`},
		{"aontu_meta/vendor/corp.example/x/main.aontu", "w: 1\n", `x: @"corp.example/x"`},
	} {
		linked, src, imports := c[0], c[1], c[2]
		for _, p := range []string{filepath.Join(root, "aontu_meta"), filepath.Join(root, "pkg.aontu"), out} {
			if err := os.RemoveAll(p); err != nil {
				t.Fatal(err)
			}
		}
		trustPut(t, root, "pkg.aontu", "pkg: { path: \"corp.example/app\" }\n"+trustDeclaresCfg)
		trustVendorCfg(t, root)
		trustPut(t, root, "aontu_meta/vendor/corp.example/x/pkg.aontu", "pkg: { path: \"corp.example/x\" }\n")
		trustPut(t, root, "aontu_meta/vendor/corp.example/x/main.aontu", "w: 1\n")
		file := filepath.Join(root, filepath.FromSlash(linked))
		target, denied := filepath.Join(out, "file"), file
		if "" == src {
			target, denied = out, filepath.Join(file, "corp.example", "x", "pkg.aontu")
			if err := os.Rename(file, out); err != nil {
				t.Fatal(err)
			}
		} else {
			if err := os.RemoveAll(file); err != nil {
				t.Fatal(err)
			}
			trustPut(t, out, "file", src)
		}
		if err := os.Symlink(target, file); err != nil {
			t.Fatal(err)
		}
		want := strings.Replace(link, "./link.aontu", denied, 1)
		if got := trustAnswer(t, root, &TrustOptions{IncludeRoot: root}, imports); want != got {
			t.Fatalf("%s: %s", linked, got)
		}
	}
}

// A module's own files are read under the root too. Mirrors
// root-reads-a-module-file-confined in ts/test/trust.test.ts.
func TestTrustRootReadsAModuleFileConfined(t *testing.T) {
	dir, root := trustWorld(t)
	trustPut(t, root, "pkg.aontu", "pkg: { path: \"corp.example/app\" }\n")
	trustPut(t, dir, "entry.txt", "alt.aontu")
	trustPut(t, root, "aontu_meta/vendor/corp.example/x/pkg.aontu",
		"pkg: { path: \"corp.example/x\", main: @\""+srcPath(dir)+"/entry.txt\" }\n")
	trustPut(t, root, "aontu_meta/vendor/corp.example/x/main.aontu", "w: \"main\"\n")
	trustPut(t, root, "aontu_meta/vendor/corp.example/x/alt.aontu", "w: \"alt\"\n")
	want := "[aontu/package_invalid]: package file does not evaluate: " +
		filepath.Join(root, "aontu_meta/vendor/corp.example/x/pkg.aontu") +
		" (include_denied: include denied: " + filepath.Join(dir, "entry.txt") +
		" (capability: root:" + root + "))"
	if got := trustAnswer(t, root, &TrustOptions{IncludeRoot: root},
		trustPinned("corp.example/x", `w: "main"`)); want != got {
		t.Fatalf("confined: %s", got)
	}
	if got := trustAnswer(t, root, nil, trustPinned("corp.example/x", `w: "alt"`)); `{"x":{"w":"alt"}}` != got {
		t.Fatalf("open: %s", got)
	}
}

// A module's own files are read under the whole profile: the root, local
// mode and the budgets. Mirrors module-files-read-under-the-whole-profile
// in ts/test/trust.test.ts.
func TestTrustModuleFilesReadUnderTheWholeProfile(t *testing.T) {
	dir, root := trustWorld(t)
	vendored := "aontu_meta/vendor/corp.example/"
	trustPut(t, root, "pkg.aontu", "pkg: { path: \"corp.example/app\", bytes_ext: @\"corp.example/exts\" }\n")
	trustPut(t, dir, "entry.txt", "alt.aontu")
	trustPut(t, root, vendored+"a/pkg.aontu",
		"pkg: { path: \"corp.example/a\", main: @\""+srcPath(dir)+"/entry.txt\" }\n")
	trustPut(t, root, vendored+"a/main.aontu", "b: @\"corp.example/b\"\n")
	trustPut(t, root, vendored+"a/alt.aontu", "w: \"alt\"\n")
	trustPut(t, root, vendored+"d/pkg.aontu", "pkg: { path: \"corp.example/d\" }\n")
	trustPut(t, root, vendored+"d/main.aontu", "b: @\"corp.example/b\"\n")
	trustPut(t, root, vendored+"b/pkg.aontu", "pkg: { path: \"corp.example/b\" }\n")
	trustPut(t, root, vendored+"b/main.aontu", "c: upper(\"b\")\n")
	trustPut(t, root, vendored+"exts/pkg.aontu", "pkg: { path: \"corp.example/exts\" }\n")
	trustPut(t, root, vendored+"exts/main.aontu", "[\"png\"]\n")
	trustPut(t, root, "logo.png", "x")

	d, b := trustPinned("corp.example/d", `b: c: "B"`), trustPinned("corp.example/b", `c: "B"`)
	logo := `x: @"./logo.png"`
	refused := func(file, cause string) string {
		return "[aontu/package_invalid]: package file does not evaluate: " +
			filepath.Join(root, file) + " (" + cause + ")"
	}
	for _, c := range []struct {
		src   string
		trust TrustOptions
		want  string
	}{
		// A module's own import needs its pin, or local mode, and its package
		// file reads nothing outside the root in local mode either.
		{d, TrustOptions{IncludeRoot: root}, "[aontu/module_integrity]: module integrity: corp.example/d expected "},
		{d, TrustOptions{IncludeRoot: root, Unpinned: true}, `{"x":{"b":{"c":"B"}}}`},
		{`x: @"corp.example/a"`, TrustOptions{IncludeRoot: root, Unpinned: true},
			refused(vendored+"a/pkg.aontu", "include_denied: include denied: "+
				filepath.Join(dir, "entry.txt")+" (capability: root:"+root+")")},
		{`x: @"corp.example/a"`, TrustOptions{Unpinned: true}, `{"x":{"w":"alt"}}`},
		// So does a package file read for its lists.
		{logo, TrustOptions{IncludeRoot: root}, refused("pkg.aontu",
			"module_unpinned: module not pinned: corp.example/exts (run: aontu sync)")},
		{logo, TrustOptions{IncludeRoot: root, Unpinned: true}, `{"x":"eA=="}`},
		// And so does the budget.
		{b, TrustOptions{IncludeRoot: root}, `{"x":{"c":"B"}}`},
		{b, TrustOptions{IncludeRoot: root, Budget: TrustBudget{Depth: 1}},
			refused(vendored+"b/pkg.aontu", "max_depth: Cannot resolve value at path $")},
	} {
		if got := trustAnswer(t, root, &c.trust, c.src); !strings.HasPrefix(got, c.want) {
			t.Errorf("%s under %+v: %s", c.src, c.trust, got)
		}
	}
}

func TestTrustRootMissIsNotFoundNotDenied(t *testing.T) {
	_, root := trustWorld(t)
	a := New()
	a.Trust = &TrustOptions{IncludeRoot: root}
	if _, err := a.Generate(`a:@"` + srcPath(root) + `/nope.aontu"`); err == nil ||
		!strings.Contains(err.Error(), "not found") {
		t.Fatalf("root miss: %v", err)
	}
}

func TestTrustVerbOptionsConfineTheEngine(t *testing.T) {
	dir, root := trustWorld(t)
	entry := filepath.Join(root, "leak.aontu")
	src := `a:@"` + srcPath(dir) + `/secret.aontu"`
	if err := os.WriteFile(entry, []byte(src), 0o600); err != nil {
		t.Fatal(err)
	}
	none := &TrustOptions{IncludeNone: true}

	// Vet: the schema leg. Unconfined the escape resolves and the
	// document is valid; confined it cannot be read at all.
	if v := Vet(src, "{}", &VetOptions{SchemaPath: entry}).Verdict; VetValid != v {
		t.Fatalf("vet, unconfined: %s", v)
	}
	if v := Vet(src, "{}", &VetOptions{
		SchemaPath: entry, Trust: none}).Verdict; VetValid == v {
		t.Fatalf("vet ignored Trust: %s", v)
	}

	// Subsume, both sides through the same load.
	if v := Subsume(src, src, &SubsumeOptions{
		GeneralPath: entry, SpecificPath: entry}).Verdict; SubsumeYes != v {
		t.Fatalf("subsume, unconfined: %s", v)
	}
	if v := Subsume(src, src, &SubsumeOptions{
		GeneralPath: entry, SpecificPath: entry,
		Trust: none}).Verdict; SubsumeError != v {
		t.Fatalf("subsume ignored Trust: %s", v)
	}

	// PolicyCompatTrust: `breaking` reads its own mode by EVALUATING the
	// document, so that leg runs the resolver too. It answers "" for a
	// document that does not stand up, which a denied include makes it.
	policy := "aontu_policy: { compat: \"forward\" }\n" + src
	if m := PolicyCompatTrust(policy, entry, nil, nil, nil, nil); "forward" != m {
		t.Fatalf("policy, unconfined: %q", m)
	}
	if m := PolicyCompatTrust(policy, entry, none, nil, nil, nil); "" != m {
		t.Fatalf("policy ignored trust: %q", m)
	}

	// Patch: the vet underneath `set`. Its Trust field was declared and
	// never passed on -- the hole this test would have caught.
	if v := Patch(src, "", []string{"$.z=1"}, &PatchOptions{
		EntryPath: entry, OverlayPath: entry}).Verdict; VetValid != v {
		t.Fatalf("patch, unconfined: %s", v)
	}
	if v := Patch(src, "", []string{"$.z=1"}, &PatchOptions{
		EntryPath: entry, OverlayPath: entry,
		Trust: none}).Verdict; VetValid == v {
		t.Fatalf("patch ignored Trust: %s", v)
	}

	open := aontuForPathTrust(entry, nil, nil, nil, nil, false)
	if got := open.Get(src, "$.a.secret", nil); !got.OK {
		t.Fatalf("get, unconfined: %+v", got.Findings)
	}
	shut := aontuForPathTrust(entry, none, nil, nil, nil, false)
	if got := shut.Get(src, "$.a.secret", nil); got.OK {
		t.Fatal("get ignored the capability")
	}
	if got := aontuForPathTrust(entry, none, nil, nil, nil, false).Why(src, "$.a.secret"); got.OK {
		t.Fatal("why ignored the capability")
	}
}

// Mirrors entry-heads-the-include-chain in ts/test/trust.test.ts.
func TestEntryHeadsTheIncludeChain(t *testing.T) {
	dir := t.TempDir()
	write := func(name, src string) {
		if err := os.WriteFile(filepath.Join(dir, name), []byte(src), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	firstLine := func(name string) string {
		path := filepath.Join(dir, name)
		src, err := os.ReadFile(path)
		if err != nil {
			t.Fatal(err)
		}
		a := NewWithBase(dir)
		a.File = path
		if _, err := a.Generate(string(src)); err != nil {
			return strings.SplitN(err.Error(), "\n", 2)[0]
		}
		return ""
	}

	write("a.aontu", `x: @"./b.aontu"`)
	write("b.aontu", `y: @"./a.aontu"`)
	cycle := regexp.MustCompile(`^\[aontu/multisource_cycle\]: source includes itself: .*[\\/]a\.aontu$`)
	if got := firstLine("a.aontu"); !cycle.MatchString(got) {
		t.Fatalf("the cycle should name the entry: %q", got)
	}

	for i := 0; i < 64; i++ {
		write(fmt.Sprintf("d%d.aontu", i), fmt.Sprintf(`n: @"./d%d.aontu"`, i+1))
	}
	write("d64.aontu", "n: 1")
	depth := regexp.MustCompile(`^\[aontu/multisource_depth\]: source nesting is too deep: .*[\\/]d64\.aontu$`)
	if got := firstLine("d0.aontu"); !depth.MatchString(got) {
		t.Fatalf("the entry should count towards the depth: %q", got)
	}
}

// Mirrors an-entry-not-yet-saved-reads-beside-it in ts/test/trust.test.ts.
func TestAnEntryNotYetSavedReadsBesideIt(t *testing.T) {
	dir := t.TempDir()
	if err := os.Mkdir(filepath.Join(dir, "sub"), 0o700); err != nil {
		t.Fatal(err)
	}
	for name, src := range map[string]string{"y.aontu": "y: 1", "sub/y.aontu": "y: 2"} {
		if err := os.WriteFile(filepath.Join(dir, name), []byte(src), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	unsaved := filepath.Join(dir, "none.aontu")
	gen := func(path, src string, trust *TrustOptions) (string, string) {
		t.Helper()
		a := NewWithBase(filepath.Dir(path))
		a.File = path
		a.Trust = trust
		out, err := a.Generate(src)
		if nil != err {
			ae, ok := err.(*AontuError)
			if !ok {
				t.Fatalf("expected *AontuError, got %T: %v", err, err)
			}
			return "", ae.Code
		}
		b, _ := json.Marshal(out)
		return string(b), ""
	}
	want := func(path, src string, trust *TrustOptions, out, code string) {
		t.Helper()
		if gotOut, gotCode := gen(path, src, trust); out != gotOut || code != gotCode {
			t.Errorf("%s %s: got %q %q, want %q %q", path, src, gotOut, gotCode, out, code)
		}
	}

	want(unsaved, `x: @"./y.aontu"`, nil, `{"x":{"y":1}}`, "")
	want(unsaved, `x: @"./y.aontu"`, &TrustOptions{IncludeNone: true}, "", "include_denied")
	want(unsaved, `x: @"./y.aontu"`, &TrustOptions{IncludeRoot: dir}, `{"x":{"y":1}}`, "")

	// Outside the root, as an entry that exists there is.
	sub := &TrustOptions{IncludeRoot: filepath.Join(dir, "sub")}
	want(unsaved, `x: @"./y.aontu"`, sub, "", "include_denied")
	want(unsaved, `x: @"./sub/y.aontu"`, sub, `{"x":{"y":2}}`, "")

	// A folder not yet made holds nothing, and reaches what it names.
	lost := filepath.Join(dir, "nodir", "none.aontu")
	want(lost, `x: @"./y.aontu"`, nil, "", "multisource_not_found")
	want(lost, `x: @"../y.aontu"`, nil, `{"x":{"y":1}}`, "")
	want(lost, `x: @"`+srcPath(dir)+`/y.aontu"`, nil, `{"x":{"y":1}}`, "")
}

func TestTrustDepsListsTheSortedDedupedClosure(t *testing.T) {
	_, root := trustWorld(t)
	a := New()
	a.Trust = &TrustOptions{IncludeRoot: root}
	if _, err := a.Parse(
		`a:@"` + srcPath(root) + `/nest.aontu" b:@"` + srcPath(root) + `/in.aontu" c:@"` + srcPath(root) + `/in.aontu"`,
	); err != nil {
		t.Fatal(err)
	}
	want := []IncludeDep{
		{Path: filepath.Join(root, "in.aontu"), Capability: "file"},
		{Path: filepath.Join(root, "nest.aontu"), Capability: "file"},
	}
	if len(want) != len(a.IncludeDeps) {
		t.Fatalf("deps: %v", a.IncludeDeps)
	}
	for i, dep := range want {
		if dep != a.IncludeDeps[i] {
			t.Fatalf("deps[%d]: want %v got %v", i, dep, a.IncludeDeps[i])
		}
	}
}

func TestTrustDepsIsEmptyWithoutIncludes(t *testing.T) {
	a := New()
	if _, err := a.Parse("x: 1"); err != nil {
		t.Fatal(err)
	}
	if 0 != len(a.IncludeDeps) {
		t.Fatalf("deps: %v", a.IncludeDeps)
	}
}

// THE EXTENSION DECIDES INSIDE THE MEM CAPABILITY TOO. A
// virtual file set is still a file set: its keys carry extensions, and
// the same rule has to read them, or the capability becomes a way to
// include what the filesystem would refuse. The shared spec rows cannot
// reach this leg -- they resolve real files -- so it is pinned here.
func TestMemCapabilityGatesTheExtension(t *testing.T) {
	a := New()
	a.Trust = &TrustOptions{IncludeMem: map[string]string{"/v/rows.csv": "m: 1"}}
	_, err := a.Parse(`a:@"/v/rows.csv"`)
	if nil == err {
		t.Fatal("a .csv in the mem set was read")
	}
	if !strings.Contains(err.Error(), "include not readable") ||
		!strings.Contains(err.Error(), "extension: .csv") {
		t.Fatalf("err: %v", err)
	}
	// ... and a key the table DOES name is read, so the gate is the
	// extension and not the capability.
	b := New()
	b.Trust = &TrustOptions{IncludeMem: map[string]string{"/v/x.aontu": "m: 1"}}
	if _, err := b.Parse(`a:@"/v/x.aontu"`); err != nil {
		t.Fatal(err)
	}
}

func TestTrustDepsNamesTheMemCapability(t *testing.T) {
	a := New()
	a.Trust = &TrustOptions{IncludeMem: map[string]string{"/v/x.aontu": "m: 1"}}
	if _, err := a.Parse(`a:@"/v/x.aontu"`); err != nil {
		t.Fatal(err)
	}
	want := IncludeDep{Path: "/v/x.aontu", Capability: "mem"}
	if 1 != len(a.IncludeDeps) || want != a.IncludeDeps[0] {
		t.Fatalf("deps: %v", a.IncludeDeps)
	}
}

// Twin: ts/test/trust.test.ts a-mem-key-is-read-as-the-include-writes-it.
func TestTrustAMemKeyIsReadAsTheIncludeWritesIt(t *testing.T) {
	mem := map[string]string{
		"a.aontu": `q: @"lib/b.aontu"`, "./z.aontu": "q: 4", "a.foo": "q: 1",
		"lib/b.aontu": `@"c.aontu"`, "lib/c.aontu": "c: 3", "/on/disk/f.aontu": "q: 5",
	}
	for _, file := range []string{"", "/on/disk/entry.aontu"} {
		for spec, want := range map[string]string{
			"a.aontu": "map[x:map[q:map[c:3]]]", "./z.aontu": "map[x:map[q:4]]",
			"/on/disk/f.aontu": "map[x:map[q:5]]", "a.foo": "extension: .foo", "f.foo": "source not found: f.foo",
			"constructor": "source not found: constructor",
		} {
			a := New()
			a.File = file
			a.Trust = &TrustOptions{IncludeMem: mem}
			got, err := a.Generate(`x: @"` + spec + `"`)
			if text := fmt.Sprint(got, err); !strings.Contains(text, want) {
				t.Fatalf("%q from %q: %s", spec, file, text)
			}
		}
	}
}

// Twin: ts/test/trust.test.ts an-include-reads-only-the-file-its-path-names.
func TestTrustAnIncludeReadsOnlyTheFileItsPathNames(t *testing.T) {
	dir := t.TempDir()
	for name, src := range map[string]string{
		"node_modules/foo.aontu": "n: 1", "node_modules/dep/d.aontu": "n: 2",
		"node_modules/dep/index.aontu": "n: 3", "lib/index.lib.aontu": "n: 4",
		"sub/up.aontu": "n: 5", "all": "n: 6", "all.aontu": "n: 7", "dir.aontu": "n: 8",
		"dir/index.aontu": "n: 9", "idx/index.aontu": "n: 10", "own/in/main.aontu": "n: 11",
	} {
		file := filepath.Join(dir, filepath.FromSlash(name))
		if err := os.MkdirAll(filepath.Dir(file), 0o755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(file, []byte(src), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	missed := "[aontu/multisource_not_found]: source not found: "
	for _, trust := range []*TrustOptions{nil, {IncludeRoot: dir}} {
		for _, c := range [][3]string{
			// None of these is a file the path names.
			{"main.aontu", "./foo.aontu", missed + "./foo.aontu"},
			{"main.aontu", "dep/d.aontu", missed + "dep/d.aontu"},
			{"main.aontu", "dep/d", missed + "dep/d"},
			{"main.aontu", "./dep", missed + "./dep"},
			{"sub/main.aontu", "./foo.aontu", missed + "./foo.aontu"},
			{"sub/main.aontu", "../up.aontu", missed + "../up.aontu"},
			{"main.aontu", "./lib", missed + "./lib"},
			// Each of these is, and the first there wins.
			{"main.aontu", "./all", "[aontu/include_extension]: include not readable: ./all (no extension)"},
			{"main.aontu", "./dir", "map[x:map[n:8]]"},
			{"main.aontu", "./idx", "map[x:map[n:10]]"},
			{"main.aontu", "./own/in/main", "map[x:map[n:11]]"},
		} {
			file := filepath.Join(dir, filepath.FromSlash(c[0]))
			a := NewWithBase(filepath.Dir(file))
			a.File = file
			a.Trust = trust
			out, err := a.Generate(`x: @"` + c[1] + `"`)
			got := fmt.Sprint(out)
			if err != nil {
				got = strings.Split(err.Error(), "\n")[0]
			}
			if c[2] != got {
				t.Errorf("%s from %s: %s, not %s", c[1], c[0], got, c[2])
			}
		}
	}
}

// Twin: ts/test/trust.test.ts a-mem-path-names-the-same-three-files.
func TestTrustAMemPathNamesTheSameThreeFiles(t *testing.T) {
	mem := map[string]string{
		"/v/w.aontu": "n: 1", "/v/w/index.aontu": "n: 2", "/v/i/index.aontu": "n: 3",
		"/v/lib/index.lib.aontu": "n: 4", "bare.aontu": "n: 5", "./rel.aontu": "n: 6",
		"/v/m.aontu": `@"w"`, "k.aontu": `@"bare"`, "./j.aontu": `@"rel"`,
		".aontu": "n: 7", "/index.aontu": "n: 8",
	}
	missed := "[aontu/multisource_not_found]: source not found: "
	for _, c := range [][2]string{
		{"/v/w", "map[x:map[n:1]]"}, {"/v/i", "map[x:map[n:3]]"}, {"/v/lib", missed + "/v/lib"},
		{"bare", "map[x:map[n:5]]"}, {"./rel", "map[x:map[n:6]]"}, {"/v/m", "map[x:map[n:1]]"},
		{"k", "map[x:map[n:5]]"}, {"./j", "map[x:map[n:6]]"}, {"", missed},
	} {
		a := New()
		a.Trust = &TrustOptions{IncludeMem: mem}
		out, err := a.Generate(`x: @"` + c[0] + `"`)
		got := fmt.Sprint(out)
		if err != nil {
			got = strings.Split(err.Error(), "\n")[0]
		}
		if c[1] != got {
			t.Errorf("%s: %s, not %s", c[0], got, c[1])
		}
	}
}

// Twin: ts/test/trust.test.ts a-problem-in-a-mem-file-is-framed-there.
func TestTrustAProblemInAMemFileIsFramedThere(t *testing.T) {
	a := New()
	a.Trust = &TrustOptions{IncludeMem: map[string]string{"/v/x.aontu": "k: 1\nm: number"}}
	if _, err := a.Generate(`a: @"/v/x.aontu"`); nil == err || !strings.Contains(err.Error(), "/v/x.aontu:2:4\n") {
		t.Fatalf("framed elsewhere: %v", err)
	}
}

func TestTrustPassesBudgetExhaustsLoudly(t *testing.T) {
	chain := "a1:$.a2 a2:$.a3 a3:$.a4 a4:1"
	code := trustCode(t,
		&TrustOptions{Budget: TrustBudget{Passes: 1}}, chain)
	if "budget_passes" != code {
		t.Fatalf("code: %q", code)
	}
	if "" != trustCode(t, nil, chain) {
		t.Fatal("default budget should resolve the chain")
	}
}

// Mirrors trial-budget-refuses-every-trial-atom in ts/test/trust.test.ts.
func TestTrustTrialBudgetRefusesEveryTrialAtom(t *testing.T) {
	for _, c := range []struct {
		src    string
		trials int
	}{
		{"a: nof(1, 1, 2, 3) & 2", 2},
		{"a: when(1, number) & 1", 1},
		{"a: [1, 2] & contains(1)", 1},
	} {
		if code := trustCode(t, &TrustOptions{Budget: TrustBudget{Trials: c.trials}}, c.src); "trial_budget" != code {
			t.Fatalf("%s: code %q", c.src, code)
		}
		if code := trustCode(t, nil, c.src); "" != code {
			t.Fatalf("%s under the default budget: code %q", c.src, code)
		}
	}
}

// Mirrors range-budget-counts-every-call in ts/test/trust.test.ts.
func TestTrustRangeBudgetCountsEveryCall(t *testing.T) {
	for _, c := range []struct {
		src   string
		limit int
		code  string
	}{
		{"x: range(3)", 2, "range_budget"},
		{"x: range(3)", 3, ""},
		{"a: range(2)\nb: range(2)", 3, "range_budget"},
		{"x: each(range(2), range(2))", 6, ""},
		{"x: each(range(2), range(2))", 5, "range_budget"},
		{"x: range(100001)", 100001, ""},
	} {
		if code := trustCode(t, &TrustOptions{Budget: TrustBudget{Range: c.limit}}, c.src); c.code != code {
			t.Fatalf("%s under %d: code %q", c.src, c.limit, code)
		}
	}
	if code := trustCode(t, nil, "x: range(100001)"); "range_budget" != code {
		t.Fatalf("default budget: code %q", code)
	}
}

// Mirrors a-filter-past-the-trial-budget-still-selects in ts/test/trust.test.ts.
func TestTrustAFilterPastTheTrialBudgetStillSelects(t *testing.T) {
	a := New()
	a.Trust = &TrustOptions{Budget: TrustBudget{Trials: 1}}
	out, err := a.Generate(`a: filter([1, "x", 2], integer)`)
	if nil != err {
		t.Fatal(err)
	}
	if got, _ := json.Marshal(out); `{"a":[1,2]}` != string(got) {
		t.Fatalf("got %s", got)
	}
}

// A document nested past the budget is refused before it is evaluated;
// an evaluation that recurses past it trips the cycle guard.
func TestTrustDepthBudgetTripsUnifyCycle(t *testing.T) {
	for src, want := range map[string]string{
		"a:{b:{c:{d:{e:1}}}}":         "max_depth",
		"x: {y: $.a}\na: {b: {c: 1}}": "unify_cycle",
	} {
		code := trustCode(t, &TrustOptions{Budget: TrustBudget{Depth: 3}}, src)
		if want != code {
			t.Fatalf("%q: code %q", src, code)
		}
	}
}

// Mirrors a-document-that-keeps-running-past-its-depth-ends in ts/test/trust.test.ts.
func TestTrustADocumentThatKeepsRunningPastItsDepthEnds(t *testing.T) {
	run := func(n int) (string, error) {
		places := []string{}
		for i := range n {
			places = append(places, fmt.Sprintf("x%d: {&: {c: 1}, a: *$.x%d | {d: 2}}", i, i))
		}
		a := New()
		a.Trust = &TrustOptions{Budget: TrustBudget{Depth: 60}}
		out, err := a.Generate(strings.Join(places, "\n"))
		got, _ := json.Marshal(out)
		return string(got), err
	}
	if got, err := run(1); nil != err || `{"x0":{"a":{"c":1,"d":2}}}` != got {
		t.Fatalf("got %s, %v", got, err)
	}
	if _, err := run(40); nil == err || !strings.Contains(err.Error(),
		"[aontu/unify_cycle]: Cannot unify values at path $.x25\n") {
		t.Fatalf("got %v", err)
	}
}

// The staged-flip warning window (G5 phase 6): the 'system' posture
// still resolves, but an escape past TrustWarnRoot calls TrustWarn —
// once per resolution, however many times it repeats.
func TestTrustWarnOnEscape(t *testing.T) {
	dir, root := trustWorld(t)
	var warned []string
	a := NewWithBase(root)
	a.TrustWarn = func(kind, path string) { warned = append(warned, kind+" "+path) }
	a.TrustWarnRoot = root
	if _, err := a.Generate(
		`a:@"` + srcPath(dir) + `/secret.aontu" b:@"./in.aontu"`); err != nil {
		t.Fatal(err)
	}
	if 1 != len(warned) || !strings.HasPrefix(warned[0], "escape ") {
		t.Fatalf("warned: %v", warned)
	}
}

// A root that does not exist still confines: realpath falls back to
// the lexical form, and everything real is outside a nonexistent
// directory.
func TestTrustNonexistentRootStillConfines(t *testing.T) {
	_, root := trustWorld(t)
	code := trustCode(t,
		&TrustOptions{IncludeRoot: filepath.Join(root, "no-such-root")},
		`a:@"`+srcPath(root)+`/in.aontu"`)
	if "include_denied" != code {
		t.Fatalf("code: %q", code)
	}
}

func TestTrustSinkNilGuards(t *testing.T) {
	if nil != trustSinkOf(nil) {
		t.Fatal("nil ctx must yield nil sink")
	}
	recordDenied(nil, "p", "none")
	recordDep(nil, "p", "file")
	recordDep(&trustSink{}, "p", "file") // nil deps slice: must not panic
	recordLoad(nil, nil, multisource.Resolution{})

	// recordText is the same contract: a sink with no text map, and a
	// resolution with no path to file its text under, are both no-ops
	// rather than a panic or an entry keyed on "".
	recordText(nil, "p", "a:1")
	recordText(&trustSink{}, "p", "a:1")
	sink := &trustSink{texts: map[string]string{}}
	recordText(sink, "", "a:1")
	if 0 != len(sink.texts) {
		t.Fatalf("a pathless source was filed anyway: %+v", sink.texts)
	}
}

func TestTextExtWideningAndItsLimits(t *testing.T) {
	dir := t.TempDir()
	write := func(name, body string) string {
		p := filepath.Join(dir, name)
		if err := os.WriteFile(p, []byte(body), 0o644); err != nil {
			t.Fatal(err)
		}
		return p
	}
	md := write("doc.md", "# hi\n")
	js := write("exec.js", "module.exports={pwned:true}\n")
	toml := write("conf.toml", "port = 8080\n")

	// srcPath, because these paths are embedded in Aontu SOURCE and a
	// backslash there is a string escape: on Windows the raw path
	// arrived as `C:UsersRUNNER~1AppData...`, every separator eaten.
	// The helper above exists for this and this test did not use it.
	a := New()
	a.TextExt = []string{"md"}
	v, err := a.Parse(`x:@"` + srcPath(md) + `"`)
	if err != nil {
		t.Fatal(err)
	}
	if got := v.Canon(); `{"x":"# hi\n"}` != got {
		t.Fatalf("widened md: %s", got)
	}

	// The withdrawn spelling is not widened back in.
	aon := write("old.aon", "z:1\n")
	w := New()
	w.TextExt = []string{"aon"}
	if _, err := w.Parse(`x:@"` + srcPath(aon) + `"`); nil == err ||
		!strings.Contains(err.Error(), "extension: .aon") {
		t.Fatalf("aon was widened: %v", err)
	}

	b := New()
	b.TextExt = []string{"js"}
	if _, err := b.Parse(`x:@"` + srcPath(js) + `"`); nil == err ||
		!strings.Contains(err.Error(), "include not readable") ||
		!strings.Contains(err.Error(), "extension: .js") {
		t.Fatalf("js was widened: %v", err)
	}

	// A WIDENING NEVER OVERWRITES a format the table already names:
	// documents rely on what `.toml` means, so it stays parsed rather
	// than becoming its own source text.
	c := New()
	c.TextExt = []string{"toml"}
	tv, err := c.Parse(`x:@"` + srcPath(toml) + `"`)
	if err != nil {
		t.Fatal(err)
	}
	if got := tv.Canon(); `{"x":{"port":8080}}` != got {
		t.Fatalf("toml re-read as text: %s", got)
	}
}

func TestBytesExtWideningAndItsLimits(t *testing.T) {
	dir := t.TempDir()
	write := func(name, body string) string {
		p := filepath.Join(dir, name)
		if err := os.WriteFile(p, []byte(body), 0o644); err != nil {
			t.Fatal(err)
		}
		return srcPath(p)
	}
	read := func(path string, bytesExt []string, textExt []string) (string, error) {
		a := New()
		a.BytesExt = bytesExt
		a.TextExt = textExt
		v, err := a.Parse(`x:@"` + path + `"`)
		if nil != err {
			return "", err
		}
		return v.Canon(), nil
	}
	md := write("doc.md", "# hi\n")

	if got, err := read(md, []string{"md"}, nil); `{"x":bytes("IyBoaQo=")}` != got {
		t.Fatalf("widened md: %s %v", got, err)
	}
	if got, err := read(write("empty.bin", ""), []string{"bin"}, nil); `{"x":bytes("")}` != got {
		t.Fatalf("empty bin: %s %v", got, err)
	}

	// The withdrawn spelling and the refused one are not widened in ...
	if _, err := read(write("old.aon", "z:1\n"), []string{"aon"}, nil); nil == err ||
		!strings.Contains(err.Error(), "extension: .aon") {
		t.Fatalf("aon was widened: %v", err)
	}
	if _, err := read(write("exec.js", "module.exports={}\n"), []string{"js"}, nil); nil == err ||
		!strings.Contains(err.Error(), "extension: .js") {
		t.Fatalf("js was widened: %v", err)
	}

	// ... a format the table names keeps its meaning ...
	if got, err := read(write("conf.toml", "port = 8080\n"), []string{"toml"}, nil); `{"x":{"port":8080}}` != got {
		t.Fatalf("toml re-read as bytes: %s %v", got, err)
	}

	// ... and an extension in both lists reads as text, a pair the CLI refuses.
	if got, err := read(md, []string{"md"}, []string{"md"}); `{"x":"# hi\n"}` != got {
		t.Fatalf("md in both: %s %v", got, err)
	}
}

// In the entry's own package its declaration reads first, and a flag
// adds only an extension the declaration does not name. The command's
// twin is TestRunTheEntrysPackageReadsItsListsThenTheFlags in
// go/cmd/aontu/run_test.go.
func TestTheEntrysPackageReadsItsListsThenTheFlags(t *testing.T) {
	dir := t.TempDir()
	for name, body := range map[string]string{
		"pkg.aontu": "pkg: { path: \"corp.example/own\", text_ext: [\"md\"], bytes_ext: [\"png\"] }\n",
		"doc.md":    "# d\n", "logo.png": "\x89PNG", "q.sql": "select 1;\n", "seal.bin": "hi",
	} {
		if err := os.WriteFile(filepath.Join(dir, name), []byte(body), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	a := NewWithBase(dir)
	a.TextExt = []string{"png", "sql"}
	a.BytesExt = []string{"md", "bin"}
	v, err := a.Parse("doc: @\"./doc.md\"\nlogo: @\"./logo.png\"\nq: @\"./q.sql\"\nseal: @\"./seal.bin\"\n")
	if nil != err ||
		`{"doc":"# d\n","logo":bytes("iVBORw=="),"q":"select 1;\n","seal":bytes("aGk=")}` != v.Canon() {
		t.Fatalf("lists then flags: %v %v", v, err)
	}
}
