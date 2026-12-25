/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"os"
	"path/filepath"
	"slices"
	"sort"
	"strings"

	jsonic "github.com/tabnas/jsonic/go"
	multisource "github.com/tabnas/multisource/go"

	inip "github.com/tabnas/ini/go"
	jsonp "github.com/tabnas/json/go"
	json5p "github.com/tabnas/json5/go"
	jsoncp "github.com/tabnas/jsonc/go"
	tomlp "github.com/tabnas/toml/go"
	yamlp "github.com/tabnas/yaml/go"
)

func fileResolver(spec multisource.PathSpec, opts *multisource.MultiSourceOptions, ctx *jsonic.Context) multisource.Resolution {
	res := multisource.Resolution{PathSpec: spec}
	sink := trustSinkOf(ctx)

	// The include capability (G5 trust profile, docs/trust.md), from the
	// per-parse trust sink. 'none' denies every @"..." outright.
	if nil != sink && sink.none {
		recordDenied(ctx, res.Path, "none")
		res.Kind = deniedKind
		res.Found = true
		return res
	}

	if strings.HasPrefix(spec.Path, aontuScheme) {
		if src, ok := aontuSources[spec.Path]; ok {
			res.Full = spec.Path
			res.Kind = "aontu"
			res.Src = toValidSource(src)
			res.Found = true
			recordDep(sink, spec.Path, "aontu")
			recordText(sink, spec.Path, res.Src)
			recordLoad(ctx, sink, res)
			return res
		}
		recordNotFoundMsg(ctx, "source not found: "+spec.Path+
			" (the language-supplied models are "+strings.Join(aontuModels, ", ")+")")
		res.Kind = notFoundKind
		res.Found = true
		return res
	}

	if nil != sink && nil != sink.mem {
		for _, key := range append(sourceCandidates(spec.Full, "/"), sourceCandidates(spec.Path, "/")...) {
			if src, ok := sink.mem[key]; ok {
				ext := extOf(key)
				format := includeFormat(ext, widening(sink, specDir(spec), key))
				if "" == format {
					recordExtension(ctx, res.Path, ext)
					res.Full = key
					res.Kind = extensionKind
					res.Found = true
					return res
				}
				res.Full = key
				res.Kind = formatKind(format, ext)
				res.Src = toValidSource(src)
				res.Found = true
				recordDep(sink, key, "mem")
				recordText(sink, key, res.Src)
				recordLoad(ctx, sink, res)
				return res
			}
		}
		recordNotFound(ctx, res.Path)
		res.Kind = notFoundKind
		res.Found = true
		return res
	}

	if ref, ok := parseModuleRef(spec.Path); ok {
		scope := moduleScope{loaded: nothingLoaded()}
		if nil != sink {
			scope = sink.modules
		}
		out := resolveModule(ref, moduleFrom(spec), scope)
		// A bare `config.json` routes here now the major has left the
		// name (ADR-111); the message says what was meant.
		from := specDir(spec)
		if ext := localFileExt(ref.Path); "" != ext {
			reads := widening(sink, from, from)
			if "" != reads.denied {
				recordDenied(ctx, reads.denied, "root:"+sink.root)
				res.Kind = deniedKind
				res.Found = true
				return res
			}
			if widens(ext) && "" != reads.invalid {
				out = refuseModule("package_invalid", reads.invalid)
			}
			if "" != includeFormat(ext, reads) {
				out = refuseModule("module_local", localFileMsg(ref.Path))
			}
		}
		if withdrawnExt == localFileExt(ref.Path) {
			recordExtension(ctx, res.Path, withdrawnExt)
			res.Full = ref.Path
			res.Kind = extensionKind
			res.Found = true
			return res
		}

		if "" != out.Denied {
			recordDenied(ctx, out.Denied, "root:"+sink.root)
			res.Kind = deniedKind
			res.Found = true
			return res
		}

		if "" != out.Code {
			recordModErr(sink, out.Code, out.Msg)
			res.Kind = deniedKind
			res.Found = true
			return res
		}

		res.Full = out.Full
		res.Kind = "aontu"
		res.Src = out.Src
		res.Found = true
		recordDep(sink, out.Full, "mod")
		recordText(sink, out.Full, out.Src)
		recordLoad(ctx, sink, res)
		return res
	}

	from := spec.Full
	if filepath.IsAbs(spec.Path) {
		from = spec.Path
	}

	var potentials []string
	if from != "" {
		full, _ := filepath.Abs(from)
		for _, p := range sourceCandidates(full, string(filepath.Separator)) {
			potentials = append(potentials, filepath.Clean(p))
		}
	}
	res.Search = potentials

	for _, p := range potentials {
		if data, err := os.ReadFile(p); err == nil {
			if nil != sink && "" != sink.root && outsideRoot(sink.root, p) {
				recordDenied(ctx, res.Path, "root:"+sink.root)
				res.Kind = deniedKind
				res.Found = true
				return res
			}
			if nil != sink && "" == sink.root && nil != sink.warn &&
				"" != sink.warnRoot && outsideRoot(sink.warnRoot, p) {
				sink.warn("escape", p)
			}
			ext := extOf(p)
			reads := widening(sink, specDir(spec), p)
			if "" != reads.denied {
				recordDenied(ctx, reads.denied, "root:"+sink.root)
				res.Kind = deniedKind
				res.Found = true
				return res
			}
			if code, why := reads.refusal(filepath.Join(sink.packageOf(specDir(spec)), pkgFile)); widens(ext) && "" != code {
				recordModErr(sink, code, why)
				res.Kind = deniedKind
				res.Found = true
				return res
			}
			format := includeFormat(ext, reads)
			if "" == format {
				recordExtension(ctx, res.Path, ext)
				res.Full = p
				res.Kind = extensionKind
				res.Found = true
				return res
			}
			res.Full = p
			res.Kind = formatKind(format, ext)
			res.Src = toValidSource(string(data))
			if bytesKind == res.Kind {
				res.Src = string(data)
			}
			res.Found = true
			recordDep(sink, p, "file")
			recordText(sink, p, toValidSource(string(data)))
			recordLoad(ctx, sink, res)
			return res
		}
	}
	recordNotFound(ctx, res.Path)
	res.Kind = notFoundKind
	res.Found = true
	return res
}

// sourceCandidates is every file a path can name, in order (ADR-105:
// the list is aontu's own).
func sourceCandidates(full, sep string) []string {
	if "" == full || strings.Contains(full[strings.LastIndex(full, sep)+1:], ".") {
		return []string{full}
	}
	return []string{full, full + ".aontu", full + sep + "index.aontu"}
}

func outsideRoot(root, full string) bool {
	realRoot := realOrAbs(root)
	realFull := realOrAbs(full)
	return realFull != realRoot &&
		!strings.HasPrefix(realFull, realRoot+string(filepath.Separator))
}

// realOrAbs is EvalSymlinks with a lexical-absolute fallback: a
// nonexistent confinement root still confines.
func realOrAbs(p string) string {
	real, err := filepath.EvalSymlinks(p)
	if err != nil {
		real, _ = filepath.Abs(p)
	}
	return real
}

var includeKinds = map[string]string{
	"aontu": "source",

	"json":   "json",
	"jsonld": "json",
	"jsonc":  "jsonc",
	"json5":  "json5",
	"jsonic": "jsonic",
	"jsc":    "jsonic",
	"toml":   "toml",
	"yaml":   "yaml",
	"yml":    "yaml",
	"ini":    "ini",

	"txt": "text",
}

func includeFormat(ext string, reads PackageReads) string {
	if known := includeKinds[ext]; "" != known {
		return known
	}
	if !widens(ext) {
		return ""
	}
	if slices.Contains(reads.Text, ext) {
		return "text"
	}
	if slices.Contains(reads.Bytes, ext) {
		return "bytes"
	}
	return ""
}

// widens says whether a package file's list may widen the table by ext.
func widens(ext string) bool {
	return "" == includeKinds[ext] && "js" != ext && "" != ext && withdrawnExt != ext
}

// refusal is why the lists of the package file cannot be read, as its
// code and its message, or "".
func (r PackageReads) refusal(file string) (code, why string) {
	switch {
	case "" != r.invalid:
		return "package_invalid", r.invalid
	case "" != r.Refused:
		return "package_ext", "package extensions: " + r.Refused + ", in " + file
	}
	return "", ""
}

// textKind and bytesKind name a widened extension's reading, so the
// reading follows the include that decided it rather than the extension.
const (
	textKind  = "aontu-text"
	bytesKind = "aontu-bytes"
)

func formatKind(format, ext string) string {
	switch format {
	case "text":
		return textKind
	case "bytes":
		return bytesKind
	}
	return ext
}

// specDir is the directory an include is written in.
func specDir(spec multisource.PathSpec) string {
	dir, _ := filepath.Abs(spec.Base)
	return dir
}

// widening is what an include written in a file of dir reads as text
// and as bytes (ruling 138): a package file's lists, for that package's
// own files, and the flags, outside any package but the entry's.
func widening(sink *trustSink, dir, full string) PackageReads {
	flags := PackageReads{Text: sink.textExt, Bytes: sink.bytesExt}
	pkg := ""
	if nil == sink.mem && !sink.packageFile {
		pkg = sink.packageOf(dir)
	}
	if "" == pkg {
		return flags
	}
	own := PackageReads{}
	if rel, err := filepath.Rel(pkg, full); nil == err && ".." != rel &&
		!strings.HasPrefix(rel, ".."+string(filepath.Separator)) {
		own = sink.declared(pkg)
	}
	if pkg != sink.packageOf(sink.entryDir) {
		return own
	}
	named := append(slices.Clone(own.Text), own.Bytes...)
	for _, e := range flags.Text {
		if !slices.Contains(named, e) {
			own.Text = append(slices.Clone(own.Text), e)
		}
	}
	for _, e := range flags.Bytes {
		if !slices.Contains(named, e) {
			own.Bytes = append(slices.Clone(own.Bytes), e)
		}
	}
	return own
}

// OperandFormat is the data format an entry document is read in, where
// its extension names one. JSON stays aontu source, whose reading of a
// number is exact.
func OperandFormat(path string) string {
	switch format := includeFormat(extOf(path), PackageReads{}); format {
	case "source", "text", "json":
		return ""
	default:
		return format
	}
}

var dataReaders = map[string]*jsonic.Jsonic{
	// The strict RFC 8259 reader.
	"json":   jsonp.Make(),
	"jsonc":  usePlugin(jsoncp.Jsonc),
	"json5":  usePlugin(json5p.Json5),
	"jsonic": jsonic.Make(),
	"toml":   tomlp.MakeJsonic(),
	"yaml":   yamlp.MakeJsonic(),
	"ini":    inip.MakeJsonic(),
}

// usePlugin builds a parser for a format published as a jsonic plugin
// rather than as its own constructor.
func usePlugin(plugin func(*jsonic.Jsonic, map[string]any) error) *jsonic.Jsonic {
	j := jsonic.Make()
	if err := plugin(j, nil); err != nil { //coverage:ignore a plugin that cannot install is a broken dependency, not an input
		panic("aontu: include format parser: " + err.Error())
	}
	return j
}

func dataProcessor(format string) multisource.Processor {
	return func(res *multisource.Resolution, _ *multisource.MultiSourceOptions, ctx *jsonic.Context, _ *jsonic.Jsonic) {
		out, err := dataReaders[format].ParseMeta(res.Src, map[string]any{"fileName": res.Full})
		if err != nil {
			res.Val = res.Src
			res.Err = err
			if je, ok := err.(*jsonic.JsonicError); ok {
				recordNestedSyntax(ctx, je, res)
			}
			return
		}
		val := dataToVal(out)
		stampResolved(val, res.Full)
		res.Val = dataNode(val)
	}
}

// dataNode hands a data include's value back as a parse NODE: a
// ROOT-level directive merges what is map-shaped, and a Val is not.
func dataNode(val Val) any {
	mv, ok := val.(*MapVal)
	if !ok {
		return map[string]any{dataValKey: val}
	}
	node := map[string]any{
		orderKey: append([]string{}, mv.keys...),
		posKey:   mv.site.sp,
		srcKey:   mv.srctext(),
	}
	for _, k := range mv.keys {
		node[k] = mv.peg[k]
	}
	return node
}

// extensionKind marks a Resolution whose extension is not on that list.
const extensionKind = "aontu-extension"

// deniedKind marks a Resolution refused by the trust profile.
const deniedKind = "aontu-denied"

const trustMetaKey = reservedKeyPrefix + "trust"

// trustSink carries one parse's include capability, its first denial,
// and the include manifest. A POINTER, like notFoundSink, so a nested
// include's writes reach the entry parse.
type trustSink struct {
	none     bool
	mem      map[string]string
	root     string
	denied   string // first denial's message ("" = none)
	deps     *[]IncludeDep
	texts    map[string]string
	warn     func(kind, path string)
	warnRoot string
	modules  moduleScope
	modCode  string
	modMsg   string
	textExt  []string
	bytesExt []string
	// packageFile marks the evaluation of a package file for its own
	// lists, whose includes read by the include table alone.
	packageFile  bool
	entryDir     string
	packageDirs  map[string]string
	packageReads map[string]PackageReads
	// Each include as the resolver read it, in order.
	loads []includeLoad
}

// includeLoad is an include the resolver read: the file it loaded, that
// file's text, and the `@` that loaded it. Mirrors IncludeLoad in
// ts/src/site.ts.
type includeLoad struct {
	path string
	text string
	load loadSite
}

// packageOf is the innermost directory at or above dir that holds a
// package file, looking no further than a root, or "".
func (s *trustSink) packageOf(dir string) string {
	if pkg, ok := s.packageDirs[dir]; ok {
		return pkg
	}
	pkg := ""
	if "" == s.root || !outsideRoot(s.root, dir) {
		if _, err := os.Stat(filepath.Join(dir, pkgFile)); nil == err {
			pkg = dir
		} else if up := filepath.Dir(dir); up != dir {
			pkg = s.packageOf(up)
		}
	}
	s.packageDirs[dir] = pkg
	return pkg
}

func (s *trustSink) declared(dir string) PackageReads {
	if reads, ok := s.packageReads[dir]; ok {
		return reads
	}
	file := filepath.Join(dir, pkgFile)
	reads := PackageReads{denied: file}
	if "" == s.root || !outsideRoot(s.root, file) {
		reads = packageReadsOf(file, s)
	}
	s.packageReads[dir] = reads
	return reads
}

func trustSinkOf(ctx *jsonic.Context) *trustSink {
	if nil == ctx || nil == ctx.Meta {
		return nil
	}
	sink, _ := ctx.Meta[trustMetaKey].(*trustSink)
	return sink
}

// recordDenied notes a refused include in the parse's shared sink.
// Only the FIRST denial is kept, exactly as recordNotFound keeps the
// first miss: the canonical port raises on the first and stops.
func recordDenied(ctx *jsonic.Context, path, capability string) {
	sink := trustSinkOf(ctx)
	if nil == sink {
		return
	}
	if "" == sink.denied {
		sink.denied = "include denied: " + path + " (capability: " + capability + ")"
	}
}

func moduleFrom(spec multisource.PathSpec) string {
	base := strings.TrimSuffix(spec.Full, spec.Path)
	base = strings.TrimSuffix(base, "/")
	if "" == base {
		base = "."
	}
	abs, err := filepath.Abs(base)
	if nil != err { //coverage:ignore Abs fails only on an unreadable cwd
		return base
	}
	return abs
}

// recordModErr keeps the FIRST refused module, as recordDenied keeps
// the first denial.
func recordModErr(sink *trustSink, code, msg string) {
	if nil == sink || "" != sink.modCode {
		return
	}
	sink.modCode = code
	sink.modMsg = msg
}

// recordDep appends a resolved include to the manifest sink (G5: the
// include closure made observable; sorted and deduplicated at the API
// boundary, aontu.go manifestOf).
func recordDep(sink *trustSink, path, capability string) {
	if nil == sink || nil == sink.deps {
		return
	}
	*sink.deps = append(*sink.deps, IncludeDep{Path: path, Capability: capability})
}

// recordLoad notes where the include that read res was written.
func recordLoad(ctx *jsonic.Context, sink *trustSink, res multisource.Resolution) {
	if nil == sink {
		return
	}
	sink.loads = append(sink.loads, includeLoad{path: res.Full, text: res.Src,
		load: loadSite{sp: includeAt(ctx, res.Path), url: nestedURL(ctx)}})
}

// recordText keeps a resolved source's text by full path, so a report
// can turn a value's byte offset into a row and column in the file the
// value actually came from (see trustSink.texts).
func recordText(sink *trustSink, path, src string) {
	if nil == sink || nil == sink.texts || "" == path {
		return
	}
	sink.texts[path] = src
}

// deniedProcessor injects the include_denied nil (the twin of
// notFoundProcessor): the failure is DETECTED via the sink, this gives
// the tree an error value where the include was a value position.
func deniedProcessor(res *multisource.Resolution, _ *multisource.MultiSourceOptions, _ *jsonic.Context, _ *jsonic.Jsonic) {
	n := newNil("include_denied")
	n.msg = "include denied: " + res.Path
	res.Val = n
}

// extensionProcessor injects the include_extension nil (the twin of
// deniedProcessor): the failure is DETECTED in the resolver, this gives
// the tree an error value where the include was a value position.
func extensionProcessor(res *multisource.Resolution, _ *multisource.MultiSourceOptions, _ *jsonic.Context, _ *jsonic.Jsonic) {
	n := newNil("include_extension")
	n.msg = extensionMsg(res.Path, extOf(res.Full))
	res.Val = n
}

// TEXT IS NOT PARSED. The bytes the resolver read are the value, so
// this is the one processor with no reader behind it -- a text include
// cannot fail on content, only on being unreadable. The twin is
// textProcessor in ts/src/lang.ts.
func textProcessor(res *multisource.Resolution, _ *multisource.MultiSourceOptions, _ *jsonic.Context, _ *jsonic.Jsonic) {
	res.Val = newString(res.Src)
}

// The resolver keeps a bytes include's own bytes as its source.
func bytesProcessor(res *multisource.Resolution, _ *multisource.MultiSourceOptions, _ *jsonic.Context, _ *jsonic.Jsonic) {
	res.Val = newScalar(scalarTypeNamed("bytes").kind, encodeBytes([]byte(res.Src), "base64"))
}

const withdrawnExt = "aon"

// extOf is the multisource kind of a resolved path: the extension
// without its dot, lowercased, or "" for a name that has none.
func extOf(full string) string {
	return strings.ToLower(strings.TrimPrefix(filepath.Ext(full), "."))
}

// extensionMsg names the extension, because the extension is the whole
// reason: a reader who is told only "not readable" has to guess which
// of the path's parts the engine objected to.
func extensionMsg(path, ext string) string {
	which := "no extension"
	if "" != ext {
		which = "extension: ." + ext
	}
	return "include not readable: " + path + " (" + which + ")"
}

// notFoundKind marks a Resolution for a source that could not be found.
const notFoundKind = "aontu-notfound"

const notFoundMetaKey = reservedKeyPrefix + "notfound"

type notFoundSink struct {
	msg  string
	code string
	// Where it happened; an included file's own path and text for a fault inside one.
	row, col int
	url, src string
	marker   string
	// Where the entry wrote the include a fault inside one came through.
	load *loadSite
}

// includeSite places a refused include at its `@`, in the file that writes it.
func includeSite(ctx *jsonic.Context, sink *notFoundSink, path string) {
	if at := includeAt(ctx, path); 0 <= at {
		sink.row, sink.col = rowCol(ctx.Lex.Src, at)
		sink.url, sink.src = nestedURL(ctx), ctx.Lex.Src
	}
}

// includeAt is the offset of an include's `@` in the file that writes it, or -1.
func includeAt(ctx *jsonic.Context, path string) int {
	for _, t := range []*jsonic.Token{ctx.V2, ctx.V1, ctx.T0} {
		if nil != t && "#ST" == t.Name && t.Val == path {
			return strings.LastIndexByte(ctx.Lex.Src[:t.SI], '@')
		}
	}
	return -1
}

// loading reads an included file, and when anything inside it is refused
// notes where the file was loaded from: the outermost note stands, as
// the entry's own include runs last.
func loading(read multisource.Processor) multisource.Processor {
	return func(res *multisource.Resolution, opts *multisource.MultiSourceOptions,
		ctx *jsonic.Context, j *jsonic.Jsonic) {
		sink, _ := ctx.Meta[notFoundMetaKey].(*notFoundSink)
		trust := trustSinkOf(ctx)
		refused := func() bool {
			return nil != res.Err || (nil != sink && "" != sink.msg) ||
				(nil != trust && ("" != trust.denied || "" != trust.modCode))
		}
		before := refused()
		read(res, opts, ctx, j)
		if nil != sink && !before && refused() {
			sink.load = &loadSite{sp: includeAt(ctx, res.Path)}
		}
	}
}

// The included file being parsed, or "" at the entry, which has no multisource path.
func nestedURL(ctx *jsonic.Context) string {
	ms, _ := ctx.Meta["multisource"].(map[string]any)
	path, _ := ms["path"].(string)
	return path
}

func recordNotFound(ctx *jsonic.Context, path string) {
	recordNotFoundMsg(ctx, "source not found: "+path)
}

// recordNotFoundMsg is recordNotFound with the message spelled by the
// caller: the aontu: leg names the set of language-supplied models in
// its refusal (sketch/MODELS.0.md D1), where a file that is not
// there names only itself.
func recordNotFoundMsg(ctx *jsonic.Context, msg string) {
	if nil == ctx || nil == ctx.Meta {
		return
	}
	sink, ok := ctx.Meta[notFoundMetaKey].(*notFoundSink)
	if !ok || nil == sink {
		return
	}
	if "" == sink.msg {
		sink.msg = msg
		sink.code = "multisource_not_found"
		includeSite(ctx, sink, strings.TrimPrefix(msg, "source not found: "))
	}
}

func recordExtension(ctx *jsonic.Context, path, ext string) {
	if nil == ctx || nil == ctx.Meta {
		return
	}
	sink, ok := ctx.Meta[notFoundMetaKey].(*notFoundSink)
	if !ok || nil == sink { //coverage:ignore parseBase always seats the sink
		return
	}
	if "" == sink.msg {
		sink.msg = extensionMsg(path, ext)
		sink.code = "include_extension"
	}
}

func notFoundProcessor(res *multisource.Resolution, _ *multisource.MultiSourceOptions, _ *jsonic.Context, _ *jsonic.Jsonic) {
	n := newNil("multisource_not_found")
	n.msg = "source not found: " + res.Path
	res.Val = n
}

func aonProcessor(
	res *multisource.Resolution, opts *multisource.MultiSourceOptions,
	ctx *jsonic.Context, j *jsonic.Jsonic,
) {
	multisource.JsonicProcessor(res, opts, ctx, j)
	if je, ok := res.Err.(*jsonic.JsonicError); ok {
		recordNestedSyntax(ctx, je, res)
	}
	if "" == res.Full { //coverage:ignore a resolution always carries its full path
		return
	}
	// A list without brackets is still unread when an element is an
	// expression: read here, it carries this file as any other list does.
	if raw, ok := res.Val.([]any); ok {
		res.Val = asVal(raw)
	}
	stampResolved(res.Val, res.Full)
	eachRawVal(res.Val, func(v Val) {
		walkVals(v, func(c Val) bool {
			f, isCall := c.(*FuncVal)
			if isCall && "path" == f.name && 0 < len(f.peg) {
				if sv, isText := f.peg[0].(*ScalarVal); isText && KindString == sv.kind {
					if addr, ok := parseAddress(sv.peg.(string)); ok && addr.Absolute {
						rv := newRef(nil, false)
						rv.absolute, rv.site = true, sv.site
						for _, p := range addr.Parts {
							rv.append(p)
						}
						f.peg[0] = rv
					}
				}
			}
			return true
		}, map[Val]bool{})
	})
	markFileRoot(res.Val)
	eachRawRef(res.Val, []string{}, func(rv *RefVal, at []string) {
		if _, alias := rv.aliasKey(); rv.absolute && !rv.global && !rv.filed && !alias {
			rv.filed, rv.fileDepth = true, len(at)
		}
	})
}

// A `$` path in a file included below the top reads from where the file landed.
func rootPaths(root Val) Val {
	if listed := listedNames(root); nil != listed {
		return listed
	}
	landNames(root)
	eachRef(root, []string{}, placeRootPath)
	return root
}

// Where an include loaded v: a file that opens with a destructure arrives as a conjunct whose terms carry it.
func loadOf(v Val) (int, string, bool) {
	if sp, url, loaded := v.load(); loaded {
		return sp, url, true
	}
	if c, ok := v.(*ConjunctVal); ok {
		for _, t := range c.peg {
			if sp, url, loaded := loadOf(t); loaded {
				return sp, url, true
			}
		}
	}
	return -1, "", false
}

// A root list has no root to land a file's names at, so a file that declares one is refused at its element.
func listedNames(root Val) Val {
	list, ok := root.(*ListVal)
	if !ok {
		return nil
	}
	for i, el := range list.peg {
		name, at := "", []string(nil)
		eachPlaced(el, []string{itoa(i)}, func(v Val, place []string) {
			m, ok := v.(*MapVal)
			if "" != name || !ok || !m.fileRoot {
				return
			}
			keys := m.aliasKeys
			if nil != m.landedKeys {
				keys = m.landedKeys
			}
			if 0 < len(keys) {
				name, at = aliasBareName(keys[0]), place
			}
		})
		if "" != name {
			nv := newNil("alias_not_toplevel")
			nv.site.sp, nv.site.url = el.pos(), el.srcurl()
			if sp, url, loaded := loadOf(el); loaded {
				nv.site.sp, nv.site.url = sp, url
			}
			nv.path = append(at, name)
			return nv
		}
	}
	return nil
}

func placeRootPath(rv *RefVal, at []string) {
	if rv.filed && rv.absolute {
		rv.filed = rv.fileDepth < len(at)
		rv.absolute = !rv.filed
		if rv.filed {
			rv.froot = cp(at[:len(at)-rv.fileDepth])
			// `landing` reads a template's path, which keeps its `&`, as standing short of the member.
			if slices.Contains(rv.froot, "&") {
				rv.path = cp(at)
			}
		}
	}
}

const landedSep = "\x00"

// A landed file's names are renamed k + landedSep + at: a key that holds it was hoisted.
func landedName(place []string) bool {
	return 0 < len(place) && strings.Contains(place[0], landedSep)
}

func declaringMaps(v Val) []*MapVal {
	switch n := v.(type) {
	case *MapVal:
		return []*MapVal{n}
	case *ConjunctVal:
		out := []*MapVal{}
		for _, t := range n.peg {
			out = append(out, declaringMaps(t)...)
		}
		return out
	case *FuncVal:
		if 1 == len(n.peg) {
			return declaringMaps(n.peg[0])
		}
	}
	return nil
}

// A file's names are its landing's: renamed for it and declared at the document root.
func landNames(root Val) {
	homes := declaringMaps(root)
	type landedMap struct {
		m  *MapVal
		at []string
	}
	landed := []landedMap{}
	eachPlaced(root, []string{}, func(v Val, at []string) {
		if m, ok := v.(*MapVal); ok && m.fileRoot && 0 < len(at) {
			landed = append(landed, landedMap{m, at})
		}
	})
	if 0 == len(homes) {
		return
	}
	home := homes[0]
	sort.SliceStable(landed, func(i, j int) bool { return len(landed[i].at) > len(landed[j].at) })
	for _, l := range landed {
		l.m.exportKeys = nil
		keys := l.m.aliasKeys
		if nil != l.m.landedKeys {
			keys = l.m.landedKeys
		}
		keys = declaredKeys(keys)
		l.m.landedKeys = nil
		if 0 == len(keys) {
			continue
		}
		names := map[string]string{}
		for _, k := range keys {
			names[k] = k + landedSep + strings.Join(l.at, landedSep)
		}
		used := map[string]bool{}
		eachRef(root, []string{}, func(rv *RefVal, place []string) {
			k, _ := rv.aliasKey()
			if to, ok := names[k]; ok && len(l.at) <= len(place) && slices.Equal(l.at, place[:len(l.at)]) {
				rv.peg = []any{to}
				used[to] = true
			}
		})
		var checks []string
		for _, k := range keys {
			to, body := names[k], l.m.peg[k]
			l.m.remove(k)
			// A body nothing uses is still read at each member: the member holds a use of it as a declaration.
			if slices.Contains(l.at, "&") && !used[to] {
				use := newRef([]any{to}, false)
				use.absolute = true
				use.site = siteOfBody(body)
				l.m.set(checkKey(k), use)
				checks = append(checks, checkKey(k))
			}
			eachRef(body, append(cp(l.at), k), placeRootPath)
			setPaths(body, []string{to})
			landElisions(body, k, to)
			if prev, seen := home.peg[to]; seen {
				home.set(to, mergeVals(prev, body))
			} else {
				home.set(to, body)
				home.aliasKeys = append(home.aliasKeys, to)
			}
		}
		l.m.aliasKeys = slices.DeleteFunc(l.m.aliasKeys, func(k string) bool { _, landed := names[k]; return landed })
		l.m.aliasKeys = append(l.m.aliasKeys, checks...)
	}
}

// Where a template's file lands, a declaration nothing uses is checked at each member under this key.
func checkKey(key string) string {
	return key + landedSep
}

// The names a map declares, its member checks aside.
func declaredKeys(keys []string) []string {
	return slices.DeleteFunc(slices.Clone(keys), func(k string) bool { return strings.HasSuffix(k, landedSep) })
}

func declaredName(keys []string) string {
	if named := declaredKeys(keys); 0 < len(named) {
		return aliasBareName(named[0])
	}
	return ""
}

func siteOfBody(v Val) site {
	return site{url: v.srcurl(), src: v.srctext(), sp: v.pos(), spu: v.posu()}
}

// Each reference in a parsed tree, with its place as an instance's path spells it, a template's `&` included.
func eachRef(v Val, at []string, fn func(*RefVal, []string)) {
	eachPlaced(v, at, func(c Val, place []string) {
		if rv, ok := c.(*RefVal); ok {
			fn(rv, place)
		}
	})
}

func eachPlaced(v Val, at []string, fn func(Val, []string)) {
	fn(v, at)
	switch n := v.(type) {
	case *RefVal:
	case *MapVal:
		if nil != n.spread {
			eachPlaced(n.spread, append(cp(at), "&"), fn)
		}
		for _, k := range n.keys {
			eachPlaced(n.peg[k], append(cp(at), k), fn)
		}
	case *ListVal:
		if nil != n.spread {
			eachPlaced(n.spread, append(cp(at), "&"), fn)
		}
		for i, e := range n.peg {
			eachPlaced(e, append(cp(at), itoa(i)), fn)
		}
	default:
		// First: a reference is placed at its first visit, so a template's `&` wins over the plain walk.
		for _, tmpl := range generated(v) {
			eachPlaced(tmpl, append(cp(at), "&"), fn)
		}
		walkVals(v, func(c Val) bool {
			if c == v {
				return true
			}
			eachPlaced(c, at, fn)
			return false
		}, map[Val]bool{})
	}
}

// The maps an included file declares its names in, until the whole parse places them.
func markFileRoot(node any) {
	switch n := node.(type) {
	case map[string]any:
		n[fileRootKey] = true
		ak, _ := n[aliasKeysKey].([]string)
		n[landedKeysKey] = cp(ak)
	case Val:
		for _, m := range declaringMaps(n) {
			m.fileRoot, m.landedKeys = true, nil
		}
	}
}

// The templates a generator instantiates at each member it makes: each and pack's template, emit's body pieces.
func generated(v Val) []Val {
	f, ok := v.(*FuncVal)
	if !ok || 2 > len(f.peg) {
		return nil
	}
	switch f.name {
	case "each", "pack":
		return f.peg[1:2]
	case "emit":
		maps := []Val{f.peg[1]}
		if l, ok := f.peg[1].(*ListVal); ok {
			maps = l.peg
		}
		out := []Val{}
		for _, t := range maps {
			if m, ok := t.(*MapVal); ok {
				if body, ok := m.peg["body"].(*ListVal); ok {
					out = append(out, body.peg...)
				}
			}
		}
		return out
	}
	return nil
}

func eachRawVal(node any, fn func(Val)) {
	switch n := node.(type) {
	case Val:
		fn(n)
	case map[string]any:
		for k, c := range n {
			if !strings.HasPrefix(k, reservedKeyPrefix) {
				eachRawVal(c, fn)
			}
		}
	}
}

func eachRawRef(node any, at []string, fn func(*RefVal, []string)) {
	switch n := node.(type) {
	case Val:
		eachRef(n, at, fn)
	case map[string]any:
		for k, c := range n {
			if spreadKey == k {
				eachRawRef(c, append(cp(at), "&"), fn)
			} else if !strings.HasPrefix(k, reservedKeyPrefix) {
				eachRawRef(c, append(cp(at), k), fn)
			}
		}
	}
}

// A syntax error inside an included file is reported there, not at its `@`.
func recordNestedSyntax(ctx *jsonic.Context, je *jsonic.JsonicError,
	res *multisource.Resolution) {
	sink, ok := ctx.Meta[notFoundMetaKey].(*notFoundSink)
	if !ok || "" != sink.msg {
		return
	}
	sink.msg, _, _ = strings.Cut(je.Detail, "\n")
	sink.code, sink.marker = "syntax", je.Code
	sink.row, sink.col = rowCol(res.Src, je.Pos)
	sink.url, sink.src = res.Full, res.Src
}

func stampResolved(node any, full string) {
	switch n := node.(type) {
	case Val:
		if nil != n {
			stampURL(n, full)
		}
	case map[string]any:
		if _, stamped := n[urlKey]; !stamped {
			n[urlKey] = full
		}
		for _, child := range n {
			stampResolved(child, full)
		}
	case map[string]*elidedDue:
		for _, d := range n {
			if "" == d.url {
				d.url = full
			}
		}
	}
}

func dataToVal(node any) Val { return dataToValDepth(node, 0) }

func dataToValDepth(node any, depth int) Val {
	if depth > maxNodeDepth { //coverage:ignore the readers cannot nest deeper than their own parser allows
		return newNil("max_depth")
	}
	switch n := node.(type) {
	case nil:
		return newNull()
	case *jsonic.OrderedMap:
		mv := newMap()
		for _, k := range n.Keys {
			mv.set(k, dataToValDepth(n.Vals[k], depth+1))
		}
		return mv
	case map[string]any:
		// A parser that answers with a plain map has already lost the
		// order, so SORT: an arbitrary order that is the same every run
		// beats Go's, which is not.
		mv := newMap()
		keys := make([]string, 0, len(n))
		for k := range n {
			keys = append(keys, k)
		}
		sort.Strings(keys)
		for _, k := range keys {
			mv.set(k, dataToValDepth(n[k], depth+1))
		}
		return mv
	case []any:
		vals := make([]Val, 0, len(n))
		for _, e := range n {
			vals = append(vals, dataToValDepth(e, depth+1))
		}
		return newList(vals)
	case *tomlp.TomlTime:
		return newString(n.Src)
	case string:
		return newString(n)
	case bool:
		return newBoolean(n)
	case float64:
		return numberVal(n, "", -1)
	}
	return newNil("parse_unknown") //coverage:ignore a JSON-shaped value has no other kind
}

// includeProcessors is the multisource processor map, built FROM the
// include table so the two cannot drift: every extension the table
// names gets the reader the table names for it, and the kinds that are
// not in the table refuse.
func includeProcessors() map[string]multisource.Processor {
	procs := map[string]multisource.Processor{
		"":            extensionProcessor,
		extensionKind: extensionProcessor,
		notFoundKind:  notFoundProcessor,
		deniedKind:    deniedProcessor,
		textKind:      meetsHolder(textProcessor),
		bytesKind:     meetsHolder(bytesProcessor),
	}
	for kind, format := range includeKinds {
		switch format {
		case "source":
			procs[kind] = meetsHolder(loading(aonProcessor))
		case "text":
			procs[kind] = meetsHolder(textProcessor)
		default:
			procs[kind] = meetsHolder(loading(dataProcessor(format)))
		}
	}
	return procs
}

// A BARE INCLUDE MEETS THE MAP THAT HOLDS IT. The plugin folds only a
// map into that map, so a value that is not one is handed over as a
// term to meet it, as the merge in ts/src/lang.ts hands it.
func meetsHolder(read multisource.Processor) multisource.Processor {
	return func(res *multisource.Resolution, opts *multisource.MultiSourceOptions,
		ctx *jsonic.Context, j *jsonic.Jsonic) {
		read(res, opts, ctx, j)
		if nil != res.Err || "pair" != ctx.Rule.Parent.Name {
			return
		}
		var v Val
		switch n := res.Val.(type) {
		case Val:
			v = n
		case map[string]any:
			v, _ = n[dataValKey].(Val)
		}
		if nil != v {
			res.Val = map[string]any{importMergeKey: []Val{v}}
		}
	}
}

func msOptions(base string, resolver multisource.Resolver) map[string]any {
	return map[string]any{
		"_opts": &multisource.MultiSourceOptions{
			Resolver:    resolver,
			Path:        base,
			Processor:   includeProcessors(),
			ImplicitExt: []string{".aontu"},
		},
	}
}
