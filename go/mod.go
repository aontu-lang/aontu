/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"encoding/json"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strconv"
	"strings"
)

// ModuleRef is one module import: a package path, or the alias key
// `alias:<name>` when the import spells one; an alias is resolved by
// lookup, never by shape.
type ModuleRef struct {
	Path string
	// Hash is the inline canon-hash pin, if the import froze one.
	Hash string
}

// A package path is `<domain>/<path>` and carries no major (ADR-111).
var moduleRe = regexp.MustCompile(
	`^([a-z0-9][a-z0-9-]*(?:\.[a-z0-9][a-z0-9-]*)+(?:/[A-Za-z0-9._-]+)*)(?:#(aon1-[A-Za-z0-9_-]+))?$`)

var moduleAliasRe = regexp.MustCompile(`^(alias:[A-Za-z0-9._-]+)(?:#(aon1-[A-Za-z0-9_-]+))?$`)

const aliasPrefix = "alias:"

// parseModuleRef answers the module an import string names, or false.
func parseModuleRef(spec string) (ModuleRef, bool) {
	m := moduleRe.FindStringSubmatch(spec)
	if nil == m {
		m = moduleAliasRe.FindStringSubmatch(spec)
	}
	if nil == m {
		return ModuleRef{}, false
	}
	return ModuleRef{Path: m[1], Hash: m[2]}, true
}

func isAlias(path string) bool {
	return strings.HasPrefix(path, aliasPrefix)
}

const (
	moduleMaxPath  = 512
	moduleMaxElems = 32
)

// Windows refuses these as file names whatever the extension, so a
// module path containing one cannot be materialised there at all. The
// check is on the element up to its first dot, which is where Windows
// stops looking too.
var reservedElems = map[string]bool{
	"con": true, "prn": true, "aux": true, "nul": true,
	"com1": true, "com2": true, "com3": true, "com4": true, "com5": true,
	"com6": true, "com7": true, "com8": true, "com9": true,
	"lpt1": true, "lpt2": true, "lpt3": true, "lpt4": true, "lpt5": true,
	"lpt6": true, "lpt7": true, "lpt8": true, "lpt9": true,
}

func validateModulePath(path string) string {
	if moduleMaxPath < len(path) {
		return "longer than " + strconv.Itoa(moduleMaxPath) + " characters"
	}

	elems := strings.Split(path, "/")
	if moduleMaxElems < len(elems) {
		return "more than " + strconv.Itoa(moduleMaxElems) + " elements"
	}

	for _, elem := range elems {
		if "" == elem {
			return "an element is empty"
		}
		if strings.HasPrefix(elem, ".") || strings.HasSuffix(elem, ".") {
			return `an element begins or ends with "."`
		}
		if reservedElems[strings.ToLower(strings.Split(elem, ".")[0])] {
			return "an element is a reserved device name"
		}
	}

	return ""
}

// localFileExt is the extension of a routed path's final element, when
// it carries one: the sign the import was meant as a file (ADR-111
// part 4).
func localFileExt(path string) string {
	elems := strings.Split(path, "/")
	last := elems[len(elems)-1]
	dot := strings.LastIndex(last, ".")
	if dot < 0 || dot == len(last)-1 {
		return ""
	}
	return strings.ToLower(last[dot+1:])
}

func localFileMsg(path string) string {
	return "local files need a ./ prefix: " + path + " (write @\"./" + path + "\")"
}

func escapeElem(elem string) string {
	var b strings.Builder
	for _, r := range elem {
		if 'A' <= r && r <= 'Z' {
			b.WriteByte('!')
			b.WriteRune(r + ('a' - 'A'))
			continue
		}
		b.WriteRune(r)
	}
	return b.String()
}

// moduleDir is the directory a key lives at under a store: one
// directory per element, uppercase escaped; an alias under
// `alias/<name>`, which no package path can spell because a domain
// carries a dot.
func moduleDir(store string, path string) string {
	elems := strings.Split(path, "/")
	if isAlias(path) {
		elems = []string{"alias", strings.TrimPrefix(path, aliasPrefix)}
	}
	parts := []string{store}
	for _, elem := range elems {
		parts = append(parts, escapeElem(elem))
	}
	return filepath.Join(parts...)
}

const (
	pkgFile   = "pkg.aontu"
	lockFile  = "pkg-lock.aontu"
	metaDir   = "aontu_meta"
	vendorDir = "vendor"
)

// ExtName is an extension as a flag or a package file names it, or ""
// for none: the dot is optional, and case is not kept. It is ASCII
// alone, where strings.TrimSpace and strings.ToLower read Unicode.
func ExtName(raw string) string {
	m := extNameRe.FindStringSubmatch(raw)
	if nil == m {
		return ""
	}
	return strings.ToLower(m[1])
}

var extNameRe = regexp.MustCompile(`^[ \t\n\r\f\v]*\.?([A-Za-z0-9]+)[ \t\n\r\f\v]*$`)

// PackageReads is the extensions a package file says its own includes
// read as text and as bytes, or why they cannot be read.
type PackageReads struct {
	Text    []string
	Bytes   []string
	Refused string
	// denied is a package file whose real path is outside the root.
	denied  string
	invalid string
}

// packageReads reads the lists from a package file's generated pkg
// block, or from a manifest's top level with no prefix.
func packageReads(pkg any, prefix string) PackageReads {
	m, _ := pkg.(map[string]any)
	lists := [][]string{}
	for _, field := range []string{"text_ext", "bytes_ext"} {
		exts := []string{}
		if raw := m[field]; nil != raw {
			list, ok := raw.([]any)
			if !ok {
				list = []any{nil}
			}
			for _, e := range list {
				s, _ := e.(string)
				if ext := ExtName(s); "" != ext {
					exts = append(exts, ext)
					continue
				}
				return PackageReads{Refused: prefix + field + " (not a list of extensions)"}
			}
		}
		lists = append(lists, exts)
	}
	for _, e := range lists[0] {
		if slices.Contains(lists[1], e) {
			return PackageReads{Refused: prefix + "bytes_ext (" + e + " is in " + prefix + "text_ext too)"}
		}
	}
	return PackageReads{Text: lists[0], Bytes: lists[1]}
}

func packageReadsOf(file string, sink *trustSink) PackageReads {
	m, invalid := packageFileGen(file, sink.modules, true)
	if "" != invalid {
		return PackageReads{invalid: invalid}
	}
	return packageReads(m["pkg"], "pkg.")
}

// Under a root, a document outside it is in no project at all.
func projectRoots(from, root string) []string {
	outside := func(dir string) bool { return "" != root && outsideRoot(root, dir) }
	roots := []string{}
	for dir := from; !outside(dir); dir = filepath.Dir(dir) {
		if _, err := os.Stat(filepath.Join(dir, pkgFile)); nil == err {
			roots = append(roots, dir)
		}
		if filepath.Dir(dir) == dir {
			break
		}
	}
	if 0 == len(roots) && !outside(from) {
		return []string{from}
	}
	return roots
}

// answering names the projects whose lockfiles and vendor trees answer
// for an import written in from, innermost first. The package from is in
// is not one of them where a project imported or vendored it.
func (l *loadedModules) answering(from string, roots []string) []string {
	for dir := from; ; dir = filepath.Dir(dir) {
		if importers, ok := l.importers[dir]; ok {
			return importers
		}
		if filepath.Dir(dir) == dir {
			break
		}
	}
	out := []string{}
	for _, dir := range roots {
		vendored := slices.ContainsFunc(roots, func(r string) bool {
			return strings.HasPrefix(dir, filepath.Join(r, metaDir, vendorDir)+string(filepath.Separator))
		})
		if !vendored {
			out = append(out, dir)
		}
	}
	return out
}

func lockJSON(text string) string {
	out := []string{}
	for _, line := range strings.Split(text, "\n") {
		if strings.HasPrefix(strings.TrimLeft(line, " \t"), "#") {
			continue
		}
		out = append(out, line)
	}
	return strings.Join(out, "\n")
}

func cacheStoreDir(cache, hash, pkg string) string {
	return moduleDir(filepath.Join(cache, "store", hash), pkg)
}

func cacheDownloadDir(cache, pkg string) string {
	return filepath.Join(moduleDir(filepath.Join(cache, "download"), pkg), "@v")
}

func cacheSeenDir(cache, pkg string) string {
	return moduleDir(filepath.Join(cache, "seen"), pkg)
}

type lockPins struct {
	Canon string `json:"canon"`
	Pkg   string `json:"pkg"`
}

func lockEntry(file, key string) *lockPins {
	data, err := os.ReadFile(file)
	if nil != err {
		return nil
	}

	var lock struct {
		Lock map[string]json.RawMessage `json:"lock"`
	}
	if err := json.Unmarshal([]byte(lockJSON(string(data))), &lock); nil != err {
		return nil
	}
	raw, ok := lock.Lock[key]
	if !ok {
		return nil
	}
	var pins lockPins
	if err := json.Unmarshal(raw, &pins); nil != err {
		return nil
	}
	return &pins
}

const moduleMaxDepth = 16

// moduleResult is a resolved module, or the refusal that stands in its
// place. Every refusal is reported as a parse-stage error, exactly as a
// denied include is: a bare-member module import must not vanish in the
// merge and leave a plausible, silently-partial document.
type moduleResult struct {
	Full string
	Src  string
	Code string
	Msg  string
	// Denied is a file whose real path is outside the root.
	Denied string
}

// moduleScope is what an evaluation's modules are read under: its trust
// profile whole, that profile's root made absolute, and the user cache.
type moduleScope struct {
	trust  *TrustOptions
	root   string
	cache  string
	depth  int
	loaded *loadedModules
}

// loadedModules is what an evaluation keeps of the modules it loads. In
// importers, a package's directory names the projects whose lockfiles
// answer in it: those of the document that imported it.
type loadedModules struct {
	verified  map[string]verifiedModule
	importers map[string][]string
}

func nothingLoaded() *loadedModules {
	return &loadedModules{verified: map[string]verifiedModule{}, importers: map[string][]string{}}
}

// A file verified in an evaluation: its hash, and how deep, as the limit is on depth.
type verifiedModule struct {
	hash  string
	depth int
}

// unpinned is local mode: an import nothing pins loads unchecked.
func (s moduleScope) unpinned() bool {
	return nil != s.trust && s.trust.Unpinned
}

// refused: file is there, and its real path leaves the root.
func (s moduleScope) refused(file string) bool {
	if "" == s.root {
		return false
	}
	_, err := os.Stat(file)
	return nil == err && outsideRoot(s.root, file)
}

// evaluator reads a module's own file standalone, under the same profile.
func (s moduleScope) evaluator(file string) *Aontu {
	a := NewWithBase(filepath.Dir(file))
	a.modDepth = s.depth + 1
	a.File = file
	a.ModCache = s.cache
	a.Trust = s.trust
	a.loaded = s.loaded
	return a
}

func refuseModule(code, msg string) moduleResult {
	return moduleResult{Code: code, Msg: msg}
}

func resolveModule(ref ModuleRef, fromDir string, scope moduleScope) moduleResult {
	alias := isAlias(ref.Path)
	if !alias {
		if bad := validateModulePath(ref.Path); "" != bad {
			return refuseModule("module_path", "module path: "+ref.Path+" ("+bad+")")
		}
	}

	if moduleMaxDepth <= scope.depth {
		return refuseModule("module_depth",
			"module depth: "+ref.Path+
				" (verification nested past "+strconv.Itoa(moduleMaxDepth)+")")
	}

	enclosing := projectRoots(fromDir, scope.root)
	roots := scope.loaded.answering(fromDir, enclosing)
	var locked *lockPins
	for _, r := range roots {
		file := filepath.Join(r, metaDir, lockFile)
		if scope.refused(file) {
			return moduleResult{Denied: file}
		}
		if locked = lockEntry(file, ref.Path); nil != locked {
			break
		}
	}
	expect := ref.Hash
	if "" == expect && nil != locked {
		expect = locked.Canon
	}
	// The store is keyed by hash AND package path; an alias names its
	// package in the lockfile, else in the package file that declares it,
	// which may be the importing package's own.
	pkg := ref.Path
	if alias {
		pkg = ""
		if nil != locked {
			pkg = locked.Pkg
		}
		for _, r := range enclosing {
			if "" != pkg {
				break
			}
			file := filepath.Join(r, pkgFile)
			if scope.refused(file) {
				return moduleResult{Denied: file}
			}
			target, invalid := aliasTarget(file, ref.Path, scope)
			if "" != invalid {
				return refuseModule("package_invalid", invalid)
			}
			pkg = target
		}
		if "" == pkg {
			return refuseModule("module_missing",
				"alias not declared: "+ref.Path+" (declare it under dep in "+pkgFile+")")
		}
	}

	stores := []string{}
	for _, r := range roots {
		stores = append(stores, moduleDir(filepath.Join(r, metaDir, vendorDir), ref.Path))
	}
	if "" != scope.cache && "" != expect {
		stores = append(stores, cacheStoreDir(scope.cache, expect, pkg))
	}

	dir := ""
	for _, d := range stores {
		if _, err := os.Stat(filepath.Join(d, pkgFile)); nil == err {
			dir = d
			break
		}
	}
	if "" == dir {
		return refuseModule("module_missing",
			"module not fetched: "+ref.Path+" (run: aontu sync)")
	}

	scope.loaded.importers[dir] = roots

	file := filepath.Join(dir, pkgFile)
	if scope.refused(file) {
		return moduleResult{Denied: file}
	}
	self, invalid := packageSelfOf(file, scope)
	if "" != invalid {
		return refuseModule("package_invalid", invalid)
	}
	if "" != self.moved {
		return refuseModule("module_moved",
			"module moved: "+ref.Path+" (now "+self.moved+
				"; import that instead, nothing follows a move)")
	}

	full := filepath.Join(dir, self.main)
	if scope.refused(full) {
		return moduleResult{Denied: full}
	}
	data, err := os.ReadFile(full)
	if nil != err {
		return refuseModule("module_missing",
			"module not fetched: "+ref.Path+" (run: aontu sync)")
	}
	if "" == expect && !scope.unpinned() {
		return refuseModule("module_unpinned",
			"module not pinned: "+ref.Path+" (run: aontu sync)")
	}
	src := toValidSource(string(data))

	if "" != expect {
		// VERIFICATION IS ALWAYS LOCAL. The repository's manifest is a
		// claim; what decides is the hash of the module as it is on
		// this machine, recomputed now.
		id := strings.Join(roots, "\n") + "\n" + full
		got, seen := scope.loaded.verified[id]
		if !seen || got.depth < scope.depth {
			got = verifiedModule{moduleHash(src, full, scope), scope.depth}
		}
		if got.hash != expect {
			return refuseModule("module_integrity",
				"module integrity: "+ref.Path+
					" expected "+expect+" got "+got.hash)
		}
		scope.loaded.verified[id] = got
	}

	return moduleResult{Full: full, Src: src}
}

type packageSelfPins struct {
	main  string
	moved string
}

func packageSelfOf(file string, scope moduleScope) (packageSelfPins, string) {
	self := packageSelfPins{main: "main.aontu"}
	gen, invalid := packageFileGen(file, scope, false)
	pkg, _ := gen["pkg"].(map[string]any)
	if main, _ := pkg["main"].(string); "" != main {
		self.main = main
	}
	self.moved, _ = gen["moved"].(string)
	return self, invalid
}

func aliasTarget(file, key string, scope moduleScope) (pkg, invalid string) {
	if _, err := os.Stat(file); nil != err {
		return "", ""
	}
	gen, invalid := packageFileGen(file, scope, false)
	dep, _ := gen["dep"].(map[string]any)
	entry, _ := dep[key].(map[string]any)
	pkg, _ = entry["pkg"].(string)
	return pkg, invalid
}

// packageFileGen is what a package file generates, or why it is refused;
// read for its lists, under the include table alone.
func packageFileGen(file string, scope moduleScope, lists bool) (map[string]any, string) {
	data, _ := os.ReadFile(file)
	a := scope.evaluator(file)
	a.packageFile = lists
	gen, err := a.Generate(toValidSource(string(data)))
	if nil != err {
		return nil, packageInvalid(file, err)
	}
	m, _ := gen.(map[string]any)
	return m, ""
}

func packageInvalid(file string, err error) string {
	return "package file does not evaluate: " + file + " (" + failureText(err, file) + ")"
}

var codeMarkerRe = regexp.MustCompile(`^\[aontu/([^\]]*)\]`)

// failureText is the first error in one line: its code, its message, and
// the place of one that stopped the parse.
func failureText(err error, file string) string {
	place := ""
	if ae, isAontu := err.(*AontuError); isAontu && 0 < ae.Row && "budget" != codeClass(ae.Code) {
		place = " at "
		if "" != ae.url && file != ae.url {
			place += ae.url + ":"
		}
		place += strconv.Itoa(ae.Row) + ":" + strconv.Itoa(ae.Col)
	}
	return codeMarkerRe.ReplaceAllString(headline(err.Error()), "$1") + place
}

func moduleHash(src string, path string, scope moduleScope) string {
	v, _ := scope.evaluator(path).Unify(src)
	if nil == v { //coverage:ignore Unify always answers a Val
		return ""
	}
	return CanonHash(v)
}
