/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

const modSource = "name: string\nport: *8080 | integer\n"

// modWorld is a consumer with one dependency, held in the vendor tree
// or in the content-addressed cache under (canon-hash, package path).
func modWorld(t *testing.T, store string) (dir, main, hash, cache string) {
	t.Helper()
	dir = t.TempDir()
	cache = filepath.Join(dir, "cache")

	v, _ := New().Unify(modSource)
	hash = CanonHash(v)

	moddir := filepath.Join(dir, "aontu_meta", "vendor", "corp.example", "schemas", "service")
	if "cache" == store {
		moddir = cacheStoreDir(cache, hash, "corp.example/schemas/service")
	}
	if err := os.MkdirAll(moddir, 0o755); nil != err {
		t.Fatal(err)
	}
	write(t, filepath.Join(moddir, "pkg.aontu"),
		"pkg: {path: \"corp.example/schemas/service\", main: \"service.aontu\"}\n")
	write(t, filepath.Join(moddir, "service.aontu"), modSource)

	write(t, filepath.Join(dir, "pkg.aontu"), "pkg: {path: \"corp.example/app\"}\n")
	main = filepath.Join(dir, "main.aontu")
	write(t, main,
		"svc: @\"corp.example/schemas/service#"+hash+"\"\nsvc: name: \"auth\"\n")

	return dir, main, hash, cache
}

// Twin: ts/test/mod.test.ts an-entry-with-a-base-reads-from-it.
func TestAnEntryWithABaseReadsFromIt(t *testing.T) {
	dir, main, _, _ := modWorld(t, "vendor")
	write(t, filepath.Join(dir, "b.aontu"), "name: \"auth\"\n")
	data, err := os.ReadFile(main)
	if nil != err {
		t.Fatal(err)
	}
	src := string(data) + "svc: @\"./b.aontu\"\n"
	got, err := NewWithBase(dir).Generate(src)
	if nil != err || "map[svc:map[name:auth port:8080]]" != fmt.Sprint(got) {
		t.Fatalf("got %v, %v", got, err)
	}
	if _, err := New().Generate(src); nil == err || !strings.Contains(err.Error(), "module not fetched:") {
		t.Fatalf("want module not fetched, got %v", err)
	}
}

func write(t *testing.T, file, src string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(file), 0o755); nil != err {
		t.Fatal(err)
	}
	if err := os.WriteFile(file, []byte(src), 0o600); nil != err {
		t.Fatal(err)
	}
}

func modGen(t *testing.T, a *Aontu, main string) (any, error) {
	t.Helper()
	return a.Generate("x: @\"" + srcPath(main) + "\"\n")
}

func TestAnUnpinnedImportLoadsOnlyInLocalMode(t *testing.T) {
	files, _ := filepath.Abs(filepath.Join("..", "test", "spec", "files"))
	unpinned := filepath.Join(files, "modunpinned", "main.aontu")
	if _, err := modGen(t, New(), unpinned); nil == err ||
		!strings.Contains(err.Error(), "module not pinned: corp.example/schemas/service") {
		t.Fatalf("want module not pinned, got %v", err)
	}
	local := New()
	local.Trust = &TrustOptions{Unpinned: true}
	if got, err := modGen(t, local, unpinned); nil != err ||
		"map[x:map[svc:map[name:auth port:8080]]]" != fmt.Sprint(got) {
		t.Fatalf("local mode: %v %v", got, err)
	}
	// A module that imports itself has no meaning to pin. In local mode
	// its own import is found, and refused as its own ancestor.
	selfLocal := New()
	selfLocal.Trust = &TrustOptions{Unpinned: true}
	_, err := modGen(t, selfLocal, filepath.Join(files, "modself", "main.aontu"))
	if ae, isAontu := err.(*AontuError); !isAontu || "syntax" != ae.Code {
		t.Fatalf("self: %v", err)
	}
}

func TestAPackageListFromAnUnpinnedImportNeedsLocalMode(t *testing.T) {
	dir := t.TempDir()
	exts := filepath.Join(dir, "aontu_meta", "vendor", "corp.example", "exts")
	if err := os.MkdirAll(exts, 0o755); nil != err {
		t.Fatal(err)
	}
	main := filepath.Join(dir, "main.aontu")
	for file, text := range map[string]string{
		filepath.Join(exts, "pkg.aontu"):  "pkg: {path: \"corp.example/exts\"}\n",
		filepath.Join(exts, "main.aontu"): "[\"png\"]\n",
		filepath.Join(dir, "pkg.aontu"): "pkg: {path: \"corp.example/app\"," +
			" bytes_ext: @\"corp.example/exts\"}\n",
		filepath.Join(dir, "logo.png"): "x",
		main:                           "logo: @\"./logo.png\"\n",
	} {
		if err := os.WriteFile(file, []byte(text), 0o644); nil != err {
			t.Fatal(err)
		}
	}
	_, err := modGen(t, New(), main)
	if ae, isAontu := err.(*AontuError); !isAontu || "package_invalid" != ae.Code ||
		!strings.Contains(ae.Msg, "(module_unpinned: module not pinned: corp.example/exts ") {
		t.Fatalf("want package_invalid, got %v", err)
	}
	local := New()
	local.Trust = &TrustOptions{Unpinned: true}
	if got, err := modGen(t, local, main); nil != err ||
		"map[x:map[logo:eA==]]" != fmt.Sprint(got) {
		t.Fatalf("local mode: %v %v", got, err)
	}
}

// Twin: ts/test/mod.test.ts a-package-file-that-does-not-evaluate-refuses-the-import.
func TestAPackageFileThatDoesNotEvaluateRefusesTheImport(t *testing.T) {
	dir, err := filepath.EvalSymlinks(t.TempDir())
	if nil != err {
		t.Fatal(err)
	}
	put := func(file, src string) { write(t, filepath.Join(dir, file), src) }
	app := "pkg: {path: \"corp.example/app\"}\n"
	x := "aontu_meta/vendor/corp.example/x/"
	vendored := filepath.Join(dir, "aontu_meta", "vendor", "corp.example", "x")
	put(x+"main.aontu", "v: 1\n")
	put(x+"name.aontu", "a: 1\nb: ]\n")
	put("local.aontu", "v: 3\n")
	put("logo.png", "x")
	read := func(src string) string {
		put("main.aontu", "x: "+src+"\n")
		a := New()
		a.Trust = &TrustOptions{Unpinned: true}
		out, err := a.Generate("@\"" + srcPath(filepath.Join(dir, "main.aontu")) + "\"")
		if nil != err {
			return headline(err.Error())
		}
		text, _ := json.Marshal(out)
		return string(text)
	}
	refused := func(file, cause string) string {
		return "[aontu/package_invalid]: package file does not evaluate: " + file + " (" + cause + ")"
	}
	check := func(got, want string) {
		t.Helper()
		if want != got {
			t.Errorf("want %s\ngot  %s", want, got)
		}
	}

	put("pkg.aontu", app)
	for _, c := range [][2]string{
		{"pkg: {main: 1 & 2}\n", "scalar_value: Cannot unify values at path $.pkg.main"},
		{"pkg: {version: string}\n", "mapval_no_gen: Cannot resolve value at path $.pkg.version"},
		{"pkg: {main: ]}\n", "unexpected: unexpected character(s): ] at 1:13"},
		{"pkg: {main: @\"./name.aontu\"}\n", "unexpected: unexpected character(s): ] at DIR/name.aontu:2:4"},
	} {
		put(x+"pkg.aontu", c[0])
		check(read(`@"corp.example/x"`), refused(filepath.Join(vendored, "pkg.aontu"),
			strings.Replace(c[1], "DIR", srcPath(vendored), 1)))
	}
	// A file that evaluates and declares no entry has the default one.
	for _, src := range []string{"", "1\n", "pkg: 1\n"} {
		put(x+"pkg.aontu", src)
		check(read(`@"corp.example/x"`), `{"x":{"v":1}}`)
	}

	// The project's own file answers for an alias and for the lists, and
	// for nothing that needs neither.
	put("pkg.aontu", app+"dep: {\"alias:x\": {v: \"1.0.0\", pkg: \"corp.example/x\"}}\nn: 1 & 2\n")
	own := refused(filepath.Join(dir, "pkg.aontu"), "scalar_value: Cannot unify values at path $.n")
	check(read(`@"alias:x"`), own)
	check(read(`@"./logo.png"`), own)
	check(read(`@"./local.aontu"`), `{"x":{"v":3}}`)
	check(read(`@"corp.example/x"`), `{"x":{"v":1}}`)
}

// Twin: ts/test/mod.test.ts a-vendored-packages-extensions-are-ascii.
// corp.example/kelvin names U+212A, M and D, so its own include of
// notes.kmd is refused, and nothing can pin it: local mode reads it.
func TestAVendoredPackagesExtensionsAreASCII(t *testing.T) {
	main, _ := filepath.Abs(filepath.Join("..", "test", "spec", "files", "modextname", "main.aontu"))
	local := New()
	local.Trust = &TrustOptions{Unpinned: true}
	_, err := modGen(t, local, main)
	if ae, isAontu := err.(*AontuError); !isAontu || "package_ext" != ae.Code ||
		!strings.Contains(ae.Msg, "package extensions: pkg.text_ext (not a list of extensions)") {
		t.Fatalf("want package_ext, got %v", err)
	}
}

func TestModCacheIsContentAddressed(t *testing.T) {
	_, main, _, cache := modWorld(t, "cache")
	a := New()
	a.ModCache = cache
	if _, err := modGen(t, a, main); nil != err {
		t.Fatalf("cache resolution: %v", err)
	}
}

func TestModCacheNotConsultedUnderRoot(t *testing.T) {
	// A confined evaluation sees the project's own aontu_meta/vendor/ and
	// nothing else: the cache lives outside any root (docs/trust.md).
	dir, main, _, cache := modWorld(t, "cache")
	a := New()
	a.ModCache = cache
	a.Trust = &TrustOptions{IncludeRoot: dir}
	if _, err := modGen(t, a, main); nil == err ||
		!strings.Contains(err.Error(), "module not fetched:") {
		t.Fatalf("want module not fetched, got %v", err)
	}
}

func TestModCacheDefaults(t *testing.T) {
	// With no host-named cache the platform's own is used: XDG first,
	// then the home directory, then none at all — a host with no home
	// has no cache, which is a MISS rather than a failure.
	dir, main, _, cache := modWorld(t, "cache")

	xdg := filepath.Join(dir, "xdg")
	if err := os.MkdirAll(filepath.Join(xdg, "aontu"), 0o755); nil != err {
		t.Fatal(err)
	}
	if err := os.Rename(cache, filepath.Join(xdg, "aontu", "pkg")); nil != err {
		t.Fatal(err)
	}
	t.Setenv("XDG_CACHE_HOME", xdg)
	if _, err := modGen(t, New(), main); nil != err {
		t.Fatalf("xdg cache: %v", err)
	}

	home := filepath.Join(dir, "home")
	if err := os.MkdirAll(filepath.Join(home, ".cache", "aontu"), 0o755); nil != err {
		t.Fatal(err)
	}
	if err := os.Rename(filepath.Join(xdg, "aontu", "pkg"),
		filepath.Join(home, ".cache", "aontu", "pkg")); nil != err {
		t.Fatal(err)
	}
	t.Setenv("XDG_CACHE_HOME", "")
	t.Setenv("HOME", home)
	if _, err := modGen(t, New(), main); nil != err {
		t.Fatalf("home cache: %v", err)
	}

	t.Setenv("HOME", "")
	if _, err := modGen(t, New(), main); nil == err ||
		!strings.Contains(err.Error(), "module not fetched:") {
		t.Fatalf("want module not fetched, got %v", err)
	}
}

func TestModCacheDirRule(t *testing.T) {
	env := func(vars map[string]string) func(string) string {
		return func(key string) string { return vars[key] }
	}
	for _, c := range []struct {
		name, goos string
		vars       map[string]string
		want       string
	}{
		// The explicit override wins on every platform.
		{"xdg on posix", "linux",
			map[string]string{"XDG_CACHE_HOME": "/x", "HOME": "/h"},
			filepath.Join("/x", "aontu", "pkg")},
		{"xdg on windows", "windows",
			map[string]string{"XDG_CACHE_HOME": "/x", "LOCALAPPDATA": "C:/L"},
			filepath.Join("/x", "aontu", "pkg")},

		{"windows honours HOME over LOCALAPPDATA", "windows",
			map[string]string{"LOCALAPPDATA": "C:/L", "HOME": "/h"},
			filepath.Join("/h", ".cache", "aontu", "pkg")},
		{"posix ignores LOCALAPPDATA", "linux",
			map[string]string{"LOCALAPPDATA": "C:/L", "HOME": "/h"},
			filepath.Join("/h", ".cache", "aontu", "pkg")},

		// And LOCALAPPDATA is the platform default BENEATH both, which
		// is the whole addition: Windows sets neither of the two above
		// by default.
		{"windows falls back to LOCALAPPDATA", "windows",
			map[string]string{"LOCALAPPDATA": "C:/L"},
			filepath.Join("C:/L", "aontu", "pkg")},
		{"posix has no such fallback", "linux",
			map[string]string{"LOCALAPPDATA": "C:/L"},
			""},

		// Nowhere to put one is a MISS, not a failure.
		{"nowhere", "windows", map[string]string{}, ""},
	} {
		if got := modCacheDirFor(c.goos, env(c.vars)); c.want != got {
			t.Fatalf("%s: want %q, got %q", c.name, c.want, got)
		}
	}

	// And the exported entry point is that rule on THIS host, not a
	// second spelling of it.
	t.Setenv("XDG_CACHE_HOME", "/x")
	if want := filepath.Join("/x", "aontu", "pkg"); want != ModCacheDir() {
		t.Fatalf("ModCacheDir: %q", ModCacheDir())
	}
}

// A project above the confinement root is as if absent (docs/trust.md).
// Twin: ts/test/mod.test.ts a-vendor-store-above-the-root-is-not-read.
func TestModVendorAboveTheRootIsNotRead(t *testing.T) {
	dir, main, _, _ := modWorld(t, "vendor")
	sub := filepath.Join(dir, "sub")
	if err := os.MkdirAll(sub, 0o755); nil != err {
		t.Fatal(err)
	}
	data, err := os.ReadFile(main)
	if nil != err {
		t.Fatal(err)
	}
	inner := filepath.Join(sub, "main.aontu")
	write(t, inner, string(data))

	a := New()
	a.Trust = &TrustOptions{IncludeRoot: sub}
	if _, err := modGen(t, a, inner); nil == err ||
		!strings.Contains(err.Error(), "module not fetched:") {
		t.Fatalf("want module not fetched, got %v", err)
	}
}

func TestModDepthIsBounded(t *testing.T) {
	_, main, _, _ := modWorld(t, "vendor")
	a := New()
	a.modDepth = moduleMaxDepth
	if _, err := modGen(t, a, main); nil == err ||
		!strings.Contains(err.Error(), "module depth:") {
		t.Fatalf("want module depth, got %v", err)
	}
}

// Twin: ts/test/mod.test.ts a-module-is-verified-once-in-an-evaluation.
func TestAModuleIsVerifiedOnceInAnEvaluation(t *testing.T) {
	dir, main, hash, _ := modWorld(t, "vendor")
	service := filepath.Join(dir, "aontu_meta", "vendor", "corp.example", "schemas", "service", "service.aontu")
	src := "svc: @\"corp.example/schemas/service#" + hash + "\"\n"

	// An evaluation inside another one shares its record.
	scope := moduleScope{verified: map[string]verifiedModule{}}
	moduleHash(src, main, scope)
	if hash != scope.verified[service].hash {
		t.Fatalf("verified %v", scope.verified)
	}
	// A file on record answers for itself, and isn't evaluated again.
	scope.verified[service] = verifiedModule{hash: "aon1-on-record"}
	if out := resolveModule(ModuleRef{Path: "corp.example/schemas/service", Hash: hash}, dir, scope); "module_integrity" != out.Code ||
		!strings.Contains(out.Msg, "got aon1-on-record") {
		t.Fatalf("resolved %+v", out)
	}

	// The record is of one evaluation: a file that changed is read again.
	a := NewWithBase(dir)
	if _, err := a.Generate(src + "svc: name: \"auth\"\n"); nil != err {
		t.Fatal(err)
	}
	write(t, service, "name: string\nport: 1\n")
	if _, err := a.Generate(src); nil == err || !strings.Contains(err.Error(), "module integrity:") {
		t.Fatalf("want module integrity, got %v", err)
	}
}

// Twin: ts/test/mod.test.ts the-depth-limit-does-not-depend-on-the-order.
func TestTheDepthLimitDoesNotDependOnTheOrder(t *testing.T) {
	dir, _, hash, _ := modWorld(t, "vendor")
	pin := "corp.example/schemas/service#" + hash
	var imports []string
	for _, name := range []string{"m1", "m2"} {
		main := filepath.Join(dir, "aontu_meta", "vendor", "corp.example", name, "main.aontu")
		write(t, filepath.Join(filepath.Dir(main), "pkg.aontu"), "pkg: {path: \"corp.example/"+name+"\"}\n")
		src := "n: @\"" + pin + "\"\n"
		write(t, main, src)
		pin = "corp.example/" + name + "#" + moduleHash(src, main, moduleScope{})
		imports = append(imports, name+": @\""+pin+"\"\n")
	}
	for _, c := range []struct {
		src   string
		depth int
		ok    bool
	}{
		{imports[0] + imports[1], moduleMaxDepth - 3, true},
		{imports[0], moduleMaxDepth - 2, true},
		{imports[0] + imports[1], moduleMaxDepth - 2, false},
		{imports[1] + imports[0], moduleMaxDepth - 2, false},
	} {
		a := NewWithBase(dir)
		a.modDepth = c.depth
		if _, err := a.Unify(c.src); c.ok != (nil == err) {
			t.Fatalf("depth %d: %s%v", c.depth, c.src, err)
		}
	}
}

func TestPackageSelfShapes(t *testing.T) {
	dir := t.TempDir()
	for _, src := range []string{
		"1\n",
		"other: 1\n",
		"pkg: 1\n",
		"pkg: {main: 1}\n",
		"pkg: {main: \"\"}\n", // ... and an empty name is no name
		"moved: 1\n",
	} {
		file := filepath.Join(dir, "pkg.aontu")
		write(t, file, src)
		if got, _ := packageSelfOf(file, moduleScope{}); "main.aontu" != got.main || "" != got.moved {
			t.Fatalf("want the default entry for %q, got %+v", src, got)
		}
	}

	write(t, filepath.Join(dir, "pkg.aontu"),
		"pkg: {main: \"other.aontu\"}\nmoved: \"corp.example/new\"\n")
	got, _ := packageSelfOf(filepath.Join(dir, "pkg.aontu"), moduleScope{})
	if "other.aontu" != got.main || "corp.example/new" != got.moved {
		t.Fatalf("want the declared entry and destination, got %+v", got)
	}
	if got, _ := packageSelfOf(filepath.Join(dir, "gone.aontu"), moduleScope{}); "main.aontu" != got.main {
		t.Fatalf("missing file: %+v", got)
	}
}

func TestParseModuleRefSelfDescribes(t *testing.T) {
	for spec, want := range map[string]ModuleRef{
		"corp.example/schemas/service":          {Path: "corp.example/schemas/service"},
		"corp.example/schemas/service#aon1-abc": {Path: "corp.example/schemas/service", Hash: "aon1-abc"},
		"alias:legacy":                          {Path: "alias:legacy"},
		"alias:legacy#aon1-abc":                 {Path: "alias:legacy", Hash: "aon1-abc"},
	} {
		got, ok := parseModuleRef(spec)
		if !ok || want != got {
			t.Fatalf("%s: %v %+v", spec, ok, got)
		}
	}
	for _, local := range []string{"./f.aontu", "../g.json", "/abs/h.aontu", "local",
		"corp.example/x@1", "Corp.Example/x", "alias:", "alias:a b"} {
		if _, ok := parseModuleRef(local); ok {
			t.Fatalf("%s routed", local)
		}
	}
}

func TestModuleDirEscapesAndFilesAnAlias(t *testing.T) {
	if got := moduleDir("/s", "corp.example/Widgets"); filepath.Join("/s", "corp.example", "!widgets") != got {
		t.Fatalf("escape: %q", got)
	}
	if got := moduleDir("/s", "alias:legacy"); filepath.Join("/s", "alias", "legacy") != got {
		t.Fatalf("alias: %q", got)
	}
	if got := cacheStoreDir("/c", "aon1-x", "corp.example/w"); filepath.Join("/c", "store", "aon1-x", "corp.example", "w") != got {
		t.Fatalf("store: %q", got)
	}
	if got := cacheDownloadDir("/c", "corp.example/w"); filepath.Join("/c", "download", "corp.example", "w", "@v") != got {
		t.Fatalf("download: %q", got)
	}
	if got := cacheSeenDir("/c", "corp.example/w"); filepath.Join("/c", "seen", "corp.example", "w") != got {
		t.Fatalf("seen: %q", got)
	}
	if "" != localFileExt("corp.example/x") || "json" != localFileExt("my.dir/data.JSON") ||
		"" != localFileExt("corp.example/trailing.") {
		t.Fatal("localFileExt")
	}
}

func TestModAliasResolvesFromTheCacheByThePackageItNames(t *testing.T) {
	// The lock entry carries the alias's package, so the store lookup
	// has both halves of its key; without the lock, the package file's
	// own declaration supplies it.
	dir, main, hash, cache := modWorld(t, "cache")
	write(t, filepath.Join(dir, "pkg.aontu"),
		"pkg: {path: \"corp.example/app\"}\n"+
			"dep: {\"alias:legacy\": {pkg: \"corp.example/schemas/service\", v: \"1.0.0\"}}\n")
	write(t, main, "svc: @\"alias:legacy#"+hash+"\"\nsvc: name: \"auth\"\n")
	a := New()
	a.ModCache = cache
	if _, err := modGen(t, a, main); nil != err {
		t.Fatalf("alias from the declaration: %v", err)
	}

	write(t, filepath.Join(dir, "aontu_meta", "pkg-lock.aontu"),
		"{\"lock\":{\"alias:legacy\":{\"archive\":\"\",\"canon\":\""+hash+
			"\",\"pkg\":\"corp.example/schemas/service\",\"v\":\"1.0.0\"}}}\n")
	write(t, main, "svc: @\"alias:legacy\"\nsvc: name: \"auth\"\n")
	if _, err := modGen(t, a, main); nil != err {
		t.Fatalf("alias from the lockfile: %v", err)
	}

	// A lock entry that is not an object pins nothing.
	write(t, filepath.Join(dir, "aontu_meta", "pkg-lock.aontu"),
		"{\"lock\":{\"alias:legacy\":1}}\n")
	if _, err := modGen(t, a, main); nil == err ||
		!strings.Contains(err.Error(), "module not fetched") {
		t.Fatalf("alias with a hollow lock entry: %v", err)
	}
	// And a declaration whose entry is not a map, or whose package is
	// not a string, declares nothing.
	write(t, filepath.Join(dir, "pkg.aontu"), "dep: {\"alias:legacy\": 1}\n")
	if _, err := modGen(t, a, main); nil == err ||
		!strings.Contains(err.Error(), "alias not declared") {
		t.Fatalf("hollow declaration: %v", err)
	}
	write(t, filepath.Join(dir, "pkg.aontu"), "dep: 1\n")
	if _, err := modGen(t, a, main); nil == err ||
		!strings.Contains(err.Error(), "alias not declared") {
		t.Fatalf("no dep block: %v", err)
	}
	if err := os.Remove(filepath.Join(dir, "pkg.aontu")); nil != err {
		t.Fatal(err)
	}
	if _, err := modGen(t, a, main); nil == err ||
		!strings.Contains(err.Error(), "alias not declared: alias:legacy") {
		t.Fatalf("no package file: %v", err)
	}
}

// Twin: ts/test/mod.test.ts an-extension-name-is-ascii.
func TestExtNameIsASCII(t *testing.T) {
	for raw, ext := range map[string]string{
		"md": "md", ".MD": "md", "\v\f\t .Png \r\n": "png", "mp4": "mp4",
		"": "", ".": "", "..md": "", "tar.gz": "",
		"a b": "", "md\uFEFF": "", "md\u0085": "",
		"b\u0130n": "", "\u00A0md\u00A0": "", "\u212Amd": "",
		"x" + strings.Repeat(" ", 1<<20) + "x": "",
	} {
		if got := ExtName(raw); ext != got {
			t.Fatalf("%q reads as %q, want %q", raw, got, ext)
		}
	}
}

func TestValidateModulePathEmptyElement(t *testing.T) {
	if got := validateModulePath("corp.example//x"); "an element is empty" != got {
		t.Fatalf("empty element: %q", got)
	}
	if got := validateModulePath(""); "an element is empty" != got {
		t.Fatalf("empty path: %q", got)
	}
}
