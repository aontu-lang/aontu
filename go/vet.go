/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"maps"
	"path/filepath"
	"regexp"
	"slices"
	"sort"
	"strconv"
	"strings"
)

const (
	VetValid      = "valid"
	VetInvalid    = "invalid"
	VetIncomplete = "incomplete"
	VetError      = "error"
)

const (
	VetRoleData   = "data"
	VetRoleSchema = "schema"
)

const VetMaxErrors = 20

const (
	vetSchemaURL = "schema"
	vetDataURL   = "data"
)

type VetSite struct {
	Col int `json:"col"`
	// File is ALWAYS present, and empty when the value belongs to
	// neither document -- one unification minted, rather than one
	// either document wrote. A consumer reads `file` without a presence
	// check; the canonical port coerces the same way.
	File  string `json:"file"`
	Len   int    `json:"len"`
	Role  string `json:"role"`
	Row   int    `json:"row"`
	Src   string `json:"src"`
	Value string `json:"value"`
}

// VetFinding is one thing that does not hold. The optional fields are
// POINTERS so an absent one is omitted and a present-but-empty one is
// written: `omitempty` on a plain string cannot tell those apart, and
// the canonical emitter drops only what is undefined.
type VetFinding struct {
	Actual   *string `json:"actual,omitempty"`
	Class    string  `json:"class"`
	Code     string  `json:"code"`
	Expected *string `json:"expected,omitempty"`
	Hint     *string `json:"hint,omitempty"`

	Message string  `json:"message"`
	Note    *string `json:"note,omitempty"`
	Path    string  `json:"path"`
	// Pointer is the path as an RFC 6901 pointer, unambiguous where a key holds a dot.
	Pointer  *string   `json:"pointer,omitempty"`
	Severity string    `json:"severity"`
	Sites    []VetSite `json:"sites"`
}

// VetReport is the whole answer: one verdict, and the findings behind
// it (capped, with truncation declared rather than silent).
type VetReport struct {
	// Coverage is what the check actually EXAMINED (G11 phase 5).
	// Absent unless the run asked for it, so no existing report
	// changes shape. Declared first: the field order is LEXICOGRAPHIC
	// by JSON name, the canonical emitter's order.
	Coverage  *VetCoverage `json:"coverage,omitempty"`
	Findings  []VetFinding `json:"findings"`
	Truncated bool         `json:"truncated"`
	Verdict   string       `json:"verdict"`
}

type VetOptions struct {
	At        string // validate against this path of the schema
	Closed    bool   // close() the anchor for this run
	Partial   bool   // residue is not a failure
	MaxErrors int

	// Coverage accounts for what the check examined (G11 phase 5). Off
	// by default: the report gains a Coverage object only when this is
	// set, so no existing caller's report changes shape.
	Coverage bool
	// CoverageAt measures under this path of the DATA only, instead of
	// the whole document -- `render --coverage`'s --coverage-at, for
	// the same reason: a caller gating one subtree should not be
	// answered about the rest. Ignored unless Coverage is set.
	CoverageAt string

	SchemaURL string
	DataURL   string // provenance label for data sites

	Trust *TrustOptions

	// TextExt and BytesExt are what an include additionally reads as
	// text and as bytes: the CLI's --text-ext and --bytes-ext.
	TextExt  []string
	BytesExt []string

	// HostVars are the bindings of the CLI's --var and --var-text.
	HostVars map[string]HostVar

	SchemaPath string
	DataPath   string

	// NoFill requires the data to be an instance as written (G12): a member
	// the schema supplies and the data lacks is a vet_filled finding.
	NoFill bool
	// ExactNumbers reads every data number by its exact value (G12).
	ExactNumbers bool

	// ReadByExtension reads each document by its path's extension.
	ReadByExtension bool
}

func aontuForPathTrust(path string, trust *TrustOptions, textExt, bytesExt []string,
	hostVars map[string]HostVar, byExt bool) *Aontu {
	a := New()
	if "" != path {
		a = NewWithBase(filepath.Dir(path))
	}
	if nil != trust {
		a.Trust = trust
	}
	a.TextExt = textExt
	a.BytesExt = bytesExt
	a.HostVars = hostVars
	a.entry = path
	a.ReadByExtension = byExt
	return a
}

type vetSources map[string]string

type vetProv struct {
	// data holds the urls the data walk reached. Roles are decided by
	// membership, on the RAW url -- never by a name comparison.
	data       map[string]bool
	schemaURL  string
	schemaPath string
	dataURL    string
	dataPath   string
	// Each sum the data writes, by its place.
	sums map[string]Val
}

func (p vetProv) name(url, role string) string {
	if VetRoleData == role {
		return displayFile(url, orSelf(p.dataURL, url), p.dataPath)
	}
	return displayFile(url, orSelf(p.schemaURL, url), p.schemaPath)
}

// orSelf is the "this run has no label for that document" fallback: a
// url that is its own label is returned unchanged by displayFile.
func orSelf(label, url string) string {
	if "" == label {
		return url
	}
	return label
}

func displayFile(url, label, path string) string {
	if url == label || "" == path || "" == url || !filepath.IsAbs(url) {
		return url
	}
	base, err := filepath.Abs(path)
	if err != nil { //coverage:ignore Abs fails only on an unreadable cwd
		return url
	}
	rel, err := filepath.Rel(filepath.Dir(base), url)
	if err != nil { //coverage:ignore needs two drives, so no test can reach it
		return url
	}
	dir := filepath.Dir(label)
	if "." == dir {
		return rel
	}
	return filepath.Join(dir, rel)
}

// vetPath spells a finding's path as a message does: no alias scope.
func vetPath(path []string) string {
	segs := make([]string, len(path))
	for i, p := range path {
		segs[i] = aliasPathSegment(p)
	}
	return subPathText(segs)
}

type filedPath struct {
	ref   *RefVal
	at    []string
	froot []string
	canon string
}

// The lint of ruling 34: each `$` path of a file included below the top, which reads from where the file landed.
func filedPaths(root Val) []filedPath {
	out := []filedPath{}
	eachRef(root, []string{}, func(rv *RefVal, at []string) {
		if rv.filed {
			out = append(out, filedPath{ref: rv, at: at, froot: cp(rv.froot), canon: rv.Canon()})
		}
	})
	return out
}

func pointed(f VetFinding, path []string) VetFinding {
	segs := make([]string, len(path))
	for i, p := range path {
		segs[i] = aliasPathSegment(p)
	}
	ptr := pointerOf(segs)
	f.Pointer = &ptr
	return f
}

// writtenIn is where to read a meet that was made, not written: at a check in it, or at its first written term.
func writtenIn(v Val) Val {
	cj, ok := v.(*ConjunctVal)
	if !ok || 0 <= cj.pos() {
		return v
	}
	out := v
	for _, term := range cj.peg {
		t := writtenIn(term)
		if _, check := t.(*ConstraintVal); check && 0 <= t.pos() {
			return t
		}
		if 0 > out.pos() {
			out = t
		}
	}
	return out
}

// ownLoop is a path by which a check reads its own place, and that place.
type ownLoop struct {
	ref  *RefVal
	path []string
}

// firstLoop is the first check, as the schema writes them, that holds one of these paths, and where. A template's stand
// elsewhere, so a cycle that only those close is the first one met.
func firstLoop(schema Val, loops []ownLoop) ownLoop {
	first, found := loops[0], false
	passed := map[Val]bool{}
	pass := func(Val) bool { return true }
	walkVals(schema, func(v Val) bool {
		switch bag := v.(type) {
		case *MapVal:
			walkVals(bag.spread, pass, passed)
		case *ListVal:
			walkVals(bag.spread, pass, passed)
		case *ConstraintVal:
			walkVals(v, func(t Val) bool {
				_, isRef := t.(*RefVal)
				for _, loop := range loops {
					if isRef && !found && t.pos() == loop.ref.pos() && t.srcurl() == loop.ref.srcurl() {
						first, found = ownLoop{loop.ref, v.vpath()}, true
					}
				}
				return !found
			}, map[Val]bool{})
		}
		return !found
	}, passed)
	return first
}

// waits: a check over what has no value yet.
func waits(v Val) bool {
	c, ok := v.(*ConstraintVal)
	return ok && nil != c.pending
}

// checkIn is the schema's first written check among the arms of a choice that it was met into and emptied.
func checkIn(v Val, prov vetProv) Val {
	var arms []Val
	switch t := v.(type) {
	case *ConstraintVal:
		if 0 <= t.pos() && !prov.data[t.srcurl()] {
			return t
		}
	case *ConjunctVal:
		arms = t.peg
	case *DisjunctVal:
		arms = t.peg
	case *PrefVal:
		arms = []Val{t.peg}
	}
	var out Val
	for _, arm := range arms {
		if c := checkIn(arm, prov); nil != c && (nil == out || c.pos() < out.pos()) {
			out = c
		}
	}
	return out
}

func siteOf(made Val, prov vetProv, sources vetSources) *VetSite {
	if made == nil {
		return nil
	}
	v := writtenIn(made)
	file := v.srcurl()
	role := VetRoleSchema
	if prov.data[file] {
		role = VetRoleData
	}
	src, haveSrc := sources[file]
	row, col := -1, -1
	if haveSrc && 0 <= v.pos() {
		row, col = rowCol(src, v.pos())
	}
	return &VetSite{
		Col: col, File: prov.name(file, role), Len: v.srclen(), Role: role,
		Row: row, Src: v.srctext(), Value: framed(made),
	}
}

// sitesOf lists the data site first, the thing to fix, then the schema
// site: a report-layer projection, so the NilVal fields it reads and the
// error.tsv assertions on them do not move.
func sitesOf(n *NilVal, prov vetProv, sources vetSources) []VetSite {
	sites := []VetSite{}
	// The nil ITSELF when it has no operands: a failure raised about a
	// CONSTRUCT rather than about a failed meet -- a lossy integer
	// literal, say -- carries none, and reporting it about itself is
	// what ctx.adderr already does for the same reason.
	primary := n.primary
	if nil == primary {
		primary = n
	}
	if s := siteOf(primary, prov, sources); s != nil {
		sites = append(sites, *s)
	}
	secondary := n.secondary
	if _, choice := primary.(*DisjunctVal); choice && isTop(secondary) {
		if c := checkIn(primary, prov); nil != c {
			secondary = c
		}
	}
	if s := siteOf(secondary, prov, sources); s != nil {
		sites = append(sites, *s)
	}

	// A sum of literals is made as it is read, at no place: beside no value of the data's the finding names it as written.
	minted := slices.IndexFunc(sites, func(s VetSite) bool { return s.Row < 0 })
	if sum := prov.sums[strings.Join(n.pathSegments(), "\x00")]; nil != sum && 0 <= minted &&
		!slices.ContainsFunc(sites, func(s VetSite) bool { return VetRoleData == s.Role }) {
		sites[minted] = *siteOf(sum, prov, sources)
		sites[minted].Len, sites[minted].Src = -1, ""
	}

	out := make([]VetSite, 0, len(sites))
	for _, s := range sites {
		if VetRoleData == s.Role {
			out = append(out, s)
		}
	}
	for _, s := range sites {
		if VetRoleData != s.Role {
			out = append(out, s)
		}
	}
	return out
}

func hintOf(why string, details map[string]string) *string {
	hint := hints[why]
	if "" == hint {
		return nil
	}
	// A placeholder carries coloured engine text; stripped like the rest.
	text := strings.TrimRight(
		ansiRe.ReplaceAllString(strinject(hint, details), ""), " \t\r\n")
	return &text
}

func fromRegistry(f VetFinding, code string,
	details map[string]string) VetFinding {
	f.Hint = hintOf(code, details)

	if v, ok := details["expected"]; ok {
		f.Expected = &v
	}
	if v, ok := details["actual"]; ok {
		f.Actual = &v
	}
	if v, ok := details["message"]; ok {
		f.Note = &v
	}

	return f
}

func findingOf(n *NilVal, prov vetProv, sources vetSources) VetFinding {
	return fromRegistry(VetFinding{
		Class:    n.Class(),
		Code:     n.why,
		Message:  n.Headline(),
		Path:     n.Path(),
		Severity: "error",
		Sites:    sitesOf(n, prov, sources),
	}, n.why, n.details)
}

// vetOrderPad zero-pads row and column so lexicographic order is numeric
// order.
const vetOrderPad = 9

func vetOrderKey(f VetFinding, index int) string {
	site := VetSite{}
	if 0 < len(f.Sites) {
		site = f.Sites[0]
	}
	pad := func(n int) string {
		s := strconv.Itoa(n)
		if len(s) < vetOrderPad {
			s = strings.Repeat("0", vetOrderPad-len(s)) + s
		}
		return s
	}
	return strings.Join([]string{
		site.File, pad(site.Row), pad(site.Col), f.Code, f.Path, pad(index),
	}, "\x00")
}

func failureFinding(ctx *Ctx, url, src string, failed ...Val) VetFinding {
	var n *NilVal
	if 0 < len(ctx.err) {
		n = ctx.err[0]
	} else if 0 < len(failed) {
		n, _ = failed[0].(*NilVal)
	}
	if nil == n { //coverage:ignore the last resort for a root that is nil-the-INTERFACE rather than nil-the-value: every caller's condition is `nil == root || root.Nil() || 0 < len(ctx.err)`, and the first arm has never been observed to fire, but a typed-nil assertion that failed would otherwise dereference nil here — the panic this whole function was fixed to stop (use-cases/BUGS.md §43)
		n = newNil("internal")
		n.primary = n
	}

	urls, sources := map[string]bool{url: true}, vetSources{}
	maps.Copy(sources, ctx.texts)
	sources[url] = src
	for _, v := range []Val{n, n.primary, n.secondary} {
		if nil == v {
			continue
		}
		if "" == v.srcurl() {
			v.setSrcurl(url)
		}
		urls[v.srcurl()] = true
	}

	return findingOf(n, vetProv{data: urls}, sources)
}

// anchorAt walks the evaluated schema to the anchor path. `$` and
// `$.a.b` are both accepted, as is the bare `a.b` a shell is likely to
// hand over unquoted.
func anchorAt(root Val, at string) Val {
	return anchorParts(root, queryPathParts(at))
}

func anchorParts(root Val, parts []string) Val {
	node := root
	for _, part := range parts {
		node = throughResidue(node)
		switch n := node.(type) {
		case *MapVal:
			child, ok := n.peg[part]
			if !ok {
				return nil
			}
			node = child
		case *ListVal:
			// The same canonical-decimal index a reference takes
			// (listIndex, ref.go), so `$.a.01` names nothing here
			// exactly as it names nothing there.
			i, ok := listIndex(part)
			if !ok || len(n.peg) <= i {
				return nil
			}
			node = n.peg[i]
		default:
			return nil
		}
	}
	return node
}

// filledFindings reports each member the schema supplied and the data
// does not carry, at the anchor's own paths.
func filledFindings(generated any, unified Val, dataSrc string,
	options VetOptions, prov vetProv, sources vetSources) []VetFinding {
	ownA := aontuForPathTrust(options.DataPath, options.Trust, options.TextExt, options.BytesExt,
		options.HostVars, options.ReadByExtension)
	ownA.ExactNumbers = options.ExactNumbers
	parsed, _ := ownA.Parse(dataSrc)
	stampURL(parsed, prov.dataURL)
	ownCtx := (&Ctx{root: parsed, awaits: true, vars: hostVals(options.HostVars), src: dataSrc,
		collect: true}).budgeted(options.Trust)
	own := unifyRoot(parsed, ownCtx)
	if 0 < len(ownCtx.err) {
		out := []VetFinding{}
		for _, e := range ownCtx.err {
			e.path = append(anchorSegs(options.At), e.pathSegments()...)
			out = append(out, pointed(findingOf(e, prov, sources), e.pathSegments()))
		}
		return out
	}
	gctx := &Ctx{root: own, src: dataSrc, collect: true, plain: true}
	ownGen, _ := own.Gen(gctx)
	out := []VetFinding{}
	prefix := anchorSegs(options.At)
	toward := generated
	tctx := &Ctx{root: unified, src: dataSrc, collect: true, probe: "" != options.At,
		plain: true}
	if out, err := genToward(unified, tctx, ownGen); nil == err && 0 == len(tctx.err) && nil != out {
		toward = out
	}
	filled := fillDiff(toward, ownGen, unified, nil, nil)
	// Data the schema must complete at its root is filled there.
	if nil == ownGen && 0 < len(gctx.err) {
		filled = [][]string{{}}
	}
	for _, p := range filled {
		sites := []VetSite{}
		if s := siteOf(valAt(unified, p), prov, sources); nil != s {
			sites = append(sites, *s)
		}
		out = append(out, pointed(fromRegistry(VetFinding{
			Class:    codeClass("vet_filled"),
			Code:     "vet_filled",
			Message:  "The schema supplies this member, and the data does not carry it.",
			Path:     vetPath(append(cp(prefix), p...)),
			Severity: "error",
			Sites:    sites,
		}, "vet_filled", nil), append(cp(prefix), p...)))
	}
	return out
}

// addressed is a document that holds v at path, and nothing else.
func addressed(v Val, path []string) Val {
	for i := len(path) - 1; 0 <= i; i-- {
		m := newMap()
		m.set(path[i], v)
		v = m
	}
	return v
}

// valAt is the value at a path, or the last on the way to it.
func valAt(root Val, path []string) Val {
	v := root
	for _, seg := range path {
		next := admitMember(v, seg)
		if nil == next {
			return v
		}
		v = next
	}
	return v
}

// The maps and lists whose template holds a bare directive at its own level, beside a term.
func directedTemplates(v Val) []Val {
	var found []Val
	walkVals(v, func(t Val) bool {
		var spread Val
		switch n := t.(type) {
		case *MapVal:
			spread = n.spread
		case *ListVal:
			spread = n.spread
		}
		terms := placeTerms(spread)
		if slices.ContainsFunc(terms, bareDirective) && slices.ContainsFunc(terms, func(t Val) bool { return !bareDirective(t) }) {
			found = append(found, t)
		}
		return true
	}, map[Val]bool{})
	return found
}

// A member only the data adds holds the template's terms alone: `close() & {x: 1}` reads there as
// `close({x: 1})`, and a member the schema declares, which met the template, keeps its mark.
func landTemplate(bag Val) {
	var spread *Val
	switch n := bag.(type) {
	case *MapVal:
		spread = &n.spread
	case *ListVal:
		spread = &n.spread
	}
	tmpl := *spread
	var terms []Val
	opens, closes := false, false
	for _, t := range placeTerms(tmpl) {
		if !bareDirective(t) {
			terms = append(terms, unmarkedTemplate(t))
			continue
		}
		closes = closes || "close" == t.(*FuncVal).name
		opens = opens || "open" == t.(*FuncVal).name
	}
	// An open() holds each term open before the terms meet.
	for i := range terms {
		if opens {
			terms[i] = newFunc("open", []Val{terms[i]})
		}
	}
	out := terms[0]
	if 1 < len(terms) {
		out = newConjunct(terms)
	}
	if closes {
		out = newFunc("close", []Val{out})
	}
	var place *base
	switch t := tmpl.(type) {
	case *ConjunctVal:
		place = &t.base
	case *FuncVal:
		place = &t.base
	}
	switch o := out.(type) {
	case *FuncVal:
		o.site, o.path = place.site, place.path
	case *ConjunctVal:
		o.site, o.path = place.site, place.path
	}
	out.(sprVal).setSid(spreadID(unmarkedTemplate(tmpl)))
	*spread = out
}

func writtenKey(v Val, path []string) string {
	return v.srcurl() + "\x00" + strconv.Itoa(v.pos()) + "\x00" + strings.Join(path, "\x00")
}

// A reference still reads by the path it was written at, so only what the data has refused moves here,
// and a refusal at one of the other places moves as it's reported.
func anchorRefusals(data Val, anchored []string) map[string]bool {
	written := map[string]bool{}
	walkVals(data, func(v Val) bool {
		if n, ok := v.(*NilVal); ok {
			n.path = append(cp(anchored), n.pathSegments()...)
		} else if 0 < len(v.vpath()) && declaresBelowTop(v) {
			v.setvpath(append(cp(anchored), v.vpath()...))
		} else {
			written[writtenKey(v, v.vpath())] = true
		}
		return true
	}, map[Val]bool{})
	return written
}

func declaresBelowTop(v Val) bool {
	switch n := v.(type) {
	case *MapVal:
		return nil != n.aliasDeclarationsAreRooted(nil) || nil != templateDeclares(n.spread, n.path)
	case *ListVal:
		return nil != templateDeclares(n.spread, n.path)
	}
	return false
}

func anchorSegs(at string) []string {
	out := []string{}
	for _, part := range strings.Split(strings.TrimPrefix(at, "$"), ".") {
		if "" != part {
			out = append(out, part)
		}
	}
	return out
}

// throughResidue is the container inside a settled sizing residue, or
// the value itself.
func throughResidue(v Val) Val {
	if _, bag, ok := sizingResidue(v); ok {
		return bag
	}
	return v
}

// The parser's colour escapes: no place in a machine-readable report.
var ansiRe = regexp.MustCompile("\u001b\\[[0-9;]*m")

// headline is a rendered engine message cut to its first line.
func headline(msg string) string {
	text := ansiRe.ReplaceAllString(msg, "")
	if i := strings.IndexByte(text, '\n'); 0 <= i {
		text = text[:i]
	}
	return text
}

// engineFinding is an ENGINE code at a path the caller names: class and
// hint from the registry row, message the headline alone. Mirrors
// engineFinding in ts/src/vet.ts.
func engineFinding(err error, path string) VetFinding {
	code := "unify_failed"
	msg := "The document does not evaluate."
	var details map[string]string
	if ae, ok := err.(*AontuError); ok && nil != ae {
		if "" != ae.Code {
			code = ae.Code
		}
		msg = ae.Msg
		details = ae.Details
	}
	return fromRegistry(VetFinding{
		Class:    codeClass(code),
		Code:     code,
		Message:  headline(msg),
		Path:     path,
		Severity: "error",
		Sites:    []VetSite{},
	}, code, details)
}

func parseFinding(url, role string, err error) VetFinding {
	ae, ok := err.(*AontuError)
	if !ok { //coverage:ignore every parse failure path returns an *AontuError (lang.go)
		ae = &AontuError{Msg: err.Error(), Code: "parse", Row: -1, Col: -1}
	}
	code := ae.Code
	if "" == code { //coverage:ignore parseBase names a code on every failure path
		code = "parse"
	}
	row, col := ae.Row, ae.Col
	if 0 == row && 0 == col {
		// An error that carries no position: the zero value, not a
		// located 0:0, which cannot occur (rows and columns are
		// 1-based).
		row, col = -1, -1
	}
	return VetFinding{
		Class:    codeClass(code),
		Code:     code,
		Hint:     hintOf(code, nil),
		Message:  headline(ae.Msg),
		Path:     "$",
		Severity: "error",
		Sites: []VetSite{{
			Col:  col,
			File: url,
			// No value, so no span: this site names a document that did
			// not parse, not a value inside one.
			Len:   -1,
			Role:  role,
			Row:   row,
			Value: "nil",
		}},
	}
}

func Vet(schemaSrc, dataSrc string, opts *VetOptions) VetReport {
	options := VetOptions{}
	if opts != nil {
		options = *opts
	}
	schemaURL := vetSchemaURL
	if "" != options.SchemaURL {
		schemaURL = options.SchemaURL
	}
	dataURL := vetDataURL
	if "" != options.DataURL {
		dataURL = options.DataURL
	}
	maxErrors := VetMaxErrors
	if 0 < options.MaxErrors {
		maxErrors = options.MaxErrors
	}

	schemaA := aontuForPathTrust(
		options.SchemaPath, options.Trust, options.TextExt, options.BytesExt, options.HostVars,
		options.ReadByExtension)
	dataA := aontuForPathTrust(
		options.DataPath, options.Trust, options.TextExt, options.BytesExt, options.HostVars,
		options.ReadByExtension)
	dataA.ExactNumbers = options.ExactNumbers

	// 1. The schema alone. If it does not stand up on its own, the data
	//    is never blamed for it.
	schemaParsed, perr := schemaA.Parse(schemaSrc)
	if perr != nil {
		return VetReport{
			Verdict:   VetError,
			Truncated: false,
			Findings:  []VetFinding{pointed(parseFinding(schemaURL, VetRoleSchema, perr), nil)},
		}
	}
	schemaCtx := (&Ctx{root: schemaParsed, judged: true, awaits: true, vars: hostVals(options.HostVars),
		src: schemaSrc, collect: true}).budgeted(options.Trust)
	filed := filedPaths(schemaParsed)
	schemaCtx.loops = &[]*ConstraintVal{}
	schemaVal := unifyRoot(schemaParsed, schemaCtx)
	schemaCtx.root = schemaVal
	var loops []ownLoop
	for _, c := range *schemaCtx.loops {
		if ref := c.ownRead(c.path, schemaCtx); nil != ref {
			loops = append(loops, ownLoop{ref, c.path})
		}
	}
	if 0 < len(loops) {
		schemaCtx.err = nil
		fresh, _ := schemaA.Parse(schemaSrc)
		first := firstLoop(fresh, loops)
		makeNilErr(schemaCtx, "path_cycle", first.ref, nil).path = first.path
	}
	held := nilWithin(schemaVal, "")
	// As generation does (ruling 146), a name no declaration makes is refused
	// wherever it's written, and before a refused value nothing reaches.
	if 0 == len(schemaCtx.err) && nil == held && nil == aliasErrors(schemaCtx, schemaVal) {
		held = unreached(schemaVal, schemaCtx.refused)
	}
	if 0 < len(schemaCtx.err) || schemaVal.Nil() || nil != held {
		failure, _ := schemaVal.(*NilVal)
		if nil != held {
			failure = held
		}
		if 0 < len(schemaCtx.err) {
			failure = schemaCtx.err[0]
		}
		stampURL(schemaVal, schemaURL)
		stampURL(failure, schemaURL)
		sources := vetSources{schemaURL: schemaSrc, dataURL: dataSrc}
		for path, text := range schemaA.IncludeText {
			sources[path] = text
		}
		return VetReport{
			Verdict:   VetError,
			Truncated: false,
			// A schema that does not stand up: nothing here is data, so
			// the data-url set is empty and every site reads `schema`.
			Findings: []VetFinding{pointed(findingOf(failure, vetProv{},
				sources), failure.pathSegments())},
		}
	}

	// 2. The anchor: the whole schema, or the value at `--at`.
	anchor := schemaVal
	if "" != options.At {
		anchor = anchorAt(schemaVal, options.At)
		if nil == anchor {
			return VetReport{
				Verdict:   VetError,
				Truncated: false,
				Findings:  []VetFinding{pointed(noPathFinding(schemaVal, options.At), anchorSegs(options.At))},
			}
		}
	}

	lintFindings := []VetFinding{}
	walkBagVals(anchor, func(v Val, path []string) {
		if d, ok := v.(*DisjunctVal); ok {
			def, has, indet := subEffectiveDefault(d)
			if has && !indet && nil != def {
				rest := []Val{}
				for _, m := range d.peg {
					if !isPref(m) {
						rest = append(rest, m)
					}
				}
				st := &subState{
					profile:     "values",
					generalURL:  schemaURL,
					specificURL: schemaURL,
					generalSrc:  schemaSrc,
					specificSrc: schemaSrc,
					groot:       schemaVal,
					sroot:       schemaVal,
					pairs:       newSubPairs(),
				}
				admitted := false
				for _, m := range rest {
					// An alternative that waits for the data may yet admit a default it doesn't refuse.
					r := subsumeNode(st, path, m, def)
					if subYes == r || subNo != r && (overOpen(m, false) || holds(m, waits)) {
						admitted = true
						break
					}
				}
				if !admitted && 0 < len(rest) {
					row, col := -1, -1
					at := writtenIn(def)
					if 0 <= at.pos() {
						row, col = rowCol(schemaSrc, at.pos())
					}
					site := &VetSite{Col: col, File: schemaURL,
						Len: at.srclen(), Role: VetRoleSchema, Row: row,
						Src: at.srctext(), Value: def.Canon()}
					lintFindings = append(lintFindings, pointed(VetFinding{
						Code:     "pref_not_instance",
						Class:    "compat",
						Severity: "warning",
						Path:     vetPath(path),
						Message: "the default " + def.Canon() +
							" is not an instance of any remaining alternative of " +
							d.Canon(),
						Sites: []VetSite{*site},
					}, path))
				}
			}
		}
	})

	// 3. Both documents get their provenance stamped BEFORE they meet,
	//    so every site in the result knows which document it came from.
	dataVal, derr := dataA.Parse(dataSrc)
	if derr != nil {
		return VetReport{
			Verdict:   VetInvalid,
			Truncated: false,
			Findings:  []VetFinding{pointed(parseFinding(dataURL, VetRoleData, derr), nil)},
		}
	}
	filed = append(filed, filedPaths(dataVal)...)
	stampURL(schemaVal, schemaURL)
	dataURLs := stampURL(dataVal, dataURL)
	walkVals(dataVal, func(v Val) bool {
		switch b := v.(type) {
		case *MapVal:
			b.isData = true
		case *ListVal:
			b.isData = true
		}
		return true
	}, map[Val]bool{})
	// The projection every site in this report goes through: roles by
	// url-set membership, names by how the caller reached each document.
	prov := vetProv{
		data:       dataURLs,
		schemaURL:  schemaURL,
		schemaPath: options.SchemaPath,
		dataURL:    dataURL,
		dataPath:   options.DataPath,
		sums:       map[string]Val{},
	}
	walkBagVals(dataVal, func(v Val, path []string) {
		if _, sum := v.(*PlusOpVal); sum {
			prov.sums[strings.Join(append(anchorSegs(options.At), path...), "\x00")] = v
		}
	})

	sources := vetSources{schemaURL: schemaSrc, dataURL: dataSrc}
	for _, a := range []*Aontu{schemaA, dataA} {
		for path, text := range a.IncludeText {
			sources[path] = text
		}
	}
	for name, b := range options.HostVars {
		url, text := hostSite(name, b)
		sources[url] = text
	}

	written := map[string]bool{}
	if "" != options.At {
		written = anchorRefusals(dataVal, anchorSegs(options.At))
	}
	refusalOf := func(n *NilVal) VetFinding {
		blamed := n.primary
		if nil == blamed {
			blamed = n
		}
		at, anchored := n.pathSegments(), anchorSegs(options.At)
		if written[writtenKey(blamed, at)] || len(at) < len(anchored) || !slices.Equal(anchored, at[:len(anchored)]) {
			n.path = append(anchored, at...)
		}
		return pointed(findingOf(n, prov, sources), n.pathSegments())
	}

	var coverage *VetCoverage
	if options.Coverage {
		measured := dataVal
		coverA := aontuForPathTrust(
			options.DataPath, options.Trust, options.TextExt, options.BytesExt, options.HostVars,
			options.ReadByExtension)
		coverA.ExactNumbers = options.ExactNumbers
		if parsed, cerr := coverA.Parse(dataSrc); nil == cerr {
			coverCtx := (&Ctx{root: parsed, vars: hostVals(options.HostVars),
				src: dataSrc, collect: true}).budgeted(options.Trust)
			settled := unifyRoot(parsed, coverCtx)
			// A data document that does not stand alone is already
			// reported by the meet below; here it falls back to what was
			// parsed, which is the same paths minus whatever an include
			// would have added.
			if 0 == len(coverCtx.err) && !settled.Nil() {
				measured = settled
			}
		}
		got := vetCoverageOf(anchor, measured, options.CoverageAt, schemaVal)
		coverage = &got
	}

	shut := func(v Val) {
		switch n := bagOf(v).(type) {
		case *MapVal:
			n.closed = n.closed || options.Closed
		case *ListVal:
			n.closed = n.closed || options.Closed
		}
	}
	shut(anchor)

	meetAnchor, fixroot := anchor, schemaVal
	if "" != options.At {
		// The data meet the schema read again, where what a check tries stays as written while a field it reads has no
		// value.
		if fresh, ferr := schemaA.Parse(schemaSrc); nil == ferr {
			kept := unifyRoot(fresh, (&Ctx{root: fresh, judged: true, awaits: true, keeps: true,
				vars: hostVals(options.HostVars), src: schemaSrc, collect: true}).budgeted(options.Trust))
			if keptAnchor := anchorAt(kept, options.At); nil != keptAnchor {
				meetAnchor, fixroot = keptAnchor, kept
			}
			shut(meetAnchor)
			stampURL(kept, schemaURL)
		}
	} else {
		if freshSchema, ferr := schemaA.Parse(schemaSrc); nil == ferr {
			meetAnchor = freshSchema
			shut(meetAnchor)
			stampURL(meetAnchor, schemaURL)
			// A root meet or a template holding a bare directive settles before the data meets it, as a
			// key's does; beside a reference, which reads the data, the root's terms meet first as it's read.
			directs := slices.ContainsFunc(placeTerms(meetAnchor), bareDirective)
			if cj, ok := meetAnchor.(*ConjunctVal); ok {
				cj.own = directs
			}
			if (directs || 0 < len(directedTemplates(meetAnchor))) && !holdsRef(meetAnchor) {
				meetAnchor = unifyRoot(meetAnchor, &Ctx{root: meetAnchor, vars: hostVals(options.HostVars), src: schemaSrc, collect: true,
					awaits: true})
			}
		}
	}
	if directed := directedTemplates(meetAnchor); 0 < len(directed) && !holdsRef(meetAnchor) {
		for _, bag := range directed {
			landTemplate(bag)
		}
	}

	// The meet stands at its own address, so a path that leads into it finds it.
	anchored := anchorSegs(options.At)
	pair := newConjunct([]Val{meetAnchor, dataVal})
	pair.path = anchored
	root := addressed(pair, anchored)
	ctx := (&Ctx{root: root, judged: true, awaits: true, vars: hostVals(options.HostVars), src: dataSrc,
		collect: true}).budgeted(options.Trust)
	if "" != options.At {
		ctx.fixroot = fixroot
	}
	ctx.ownroot = schemaVal
	refused := refusedIn(dataVal)
	settled := unifyRoot(root, ctx)
	ctx.root = settled
	unified := valAt(settled, anchored)

	var nils []*NilVal
	seen := map[Val]bool{}
	collectNils(unified, &nils, seen)
	// A copy a reference took of an elision evaluation raised is that
	// refusal again.
	elisionAt := func(n *NilVal) string { return n.declaredAt + "\x00" + strconv.Itoa(n.site.sp) }
	raisedAt := map[string]bool{}
	for _, e := range ctx.err {
		raisedAt[elisionAt(e)] = true
	}
	again := func(n *NilVal) bool {
		return "elided_value" == n.why && "" != n.declaredAt &&
			!slices.Contains(ctx.err, n) && raisedAt[elisionAt(n)]
	}
	nils = slices.DeleteFunc(nils, again)
	for _, e := range ctx.err {
		if !seen[Val(e)] {
			seen[Val(e)] = true
			nils = append(nils, e)
		}
	}

	findings := []VetFinding{}
	for _, n := range nils {
		findings = append(findings, refusalOf(n))
	}

	genCtx := &Ctx{root: unified, src: dataSrc, collect: true,
		probe: "" != options.At, plain: true}
	generated, _ := unified.Gen(genCtx)
	for _, e := range slices.DeleteFunc(genCtx.err, again) {
		findings = append(findings, refusalOf(e))
	}
	if options.NoFill && nil != generated {
		findings = append(findings,
			filledFindings(generated, unified, dataSrc, options, prov, sources)...)
	}
	findings = append(findings, lintFindings...)
	for _, f := range filed {
		site := siteOf(f.ref, prov, sources)
		site.Value = f.canon
		findings = append(findings, pointed(VetFinding{
			Code:     "file_root_path",
			Class:    "compat",
			Severity: "warning",
			Path:     vetPath(f.at),
			Message:  f.canon + " reads from " + vetPath(f.froot) + ", where its file is included; $$ reads the global root",
			Sites:    []VetSite{*site},
		}, f.at))
	}

	for _, d := range collectDeprecatedVals(unified) {
		msg := deprecationMessage(d.v.deprecRec())
		site := siteOf(d.v, prov, sources)
		findings = append(findings, pointed(VetFinding{
			Code:     "deprecated",
			Class:    "compat",
			Severity: "warning",
			Path:     vetPath(d.path),
			Message:  msg,
			Sites:    []VetSite{*site},
		}, d.path))
	}

	// A graph atom judges the document generation writes, so one that refuses or waits isn't judged.
	if nil != generated && "" == options.At && !slices.ContainsFunc(findings, func(f VetFinding) bool {
		return "error" == f.Severity
	}) {
		relCtx := &Ctx{root: unified, src: dataSrc, collect: true}
		relationErrors(relCtx, unified)
		for _, e := range relCtx.err {
			findings = append(findings, refusalOf(e))
		}
	}

	// A refused value the data writes where nothing generated reaches it.
	if nil != refused && !slices.ContainsFunc(findings, func(f VetFinding) bool {
		return "error" == f.Severity
	}) {
		n := refused.nil
		n.path = append(cp(anchored), refused.path...)
		findings = append(findings, pointed(findingOf(n, prov, sources), n.pathSegments()))
	}

	keys := make([]string, len(findings))
	idx := make([]int, len(findings))
	for i, f := range findings {
		keys[i] = vetOrderKey(f, i)
		idx[i] = i
	}
	sort.Slice(idx, func(a, b int) bool { return keys[idx[a]] < keys[idx[b]] })
	ordered := make([]VetFinding, 0, len(findings))
	for _, j := range idx {
		ordered = append(ordered, findings[j])
	}

	causeOf := func(f VetFinding) string {
		cause := f.Code
		for _, s := range f.Sites {
			cause += "\x00" + s.File + "\x00" + strconv.Itoa(s.Row) +
				"\x00" + strconv.Itoa(s.Col) + "\x00" + s.Role + "\x00" + s.Value
		}
		return cause
	}
	deepest := map[string]int{}
	for i, f := range ordered {
		cause := causeOf(f)
		held, seen := deepest[cause]
		if !seen ||
			len(strings.Split(ordered[held].Path, ".")) <
				len(strings.Split(f.Path, ".")) {
			deepest[cause] = i
		}
	}
	causes := map[string]bool{}
	deduped := make([]VetFinding, 0, len(ordered))
	for i, f := range ordered {
		cause := causeOf(f)
		if causes[cause] || deepest[cause] != i {
			continue
		}
		causes[cause] = true
		deduped = append(deduped, f)
	}
	ordered = deduped

	truncated := maxErrors < len(ordered)
	kept := ordered
	if truncated {
		kept = ordered[:maxErrors]
	}

	errors := 0
	unmet := 0
	for _, f := range ordered {
		if "error" != f.Severity {
			continue
		}
		errors++
		if "incomplete" == f.Class {
			unmet++
		}
	}
	verdict := VetValid
	if unmet < errors {
		verdict = VetInvalid
	} else if 0 < unmet && !options.Partial {
		verdict = VetIncomplete
	}

	return VetReport{
		Coverage: coverage, Verdict: verdict,
		Truncated: truncated, Findings: kept,
	}
}

// The first failure a schema holds by key and index, but a written `nil`:
// one built as the schema is read stands in its tree, not among its errors.
// Under a declaration, an elision counts only where that declaration wrote it.
func nilWithin(v Val, decl string) *NilVal {
	var members []Val
	var decls []string
	switch n := v.(type) {
	case *NilVal:
		if "literal_nil" == n.why ||
			("elided_value" == n.why && "" != decl && decl != n.declaredAt) {
			return nil
		}
		return n
	case *MapVal:
		keys := append([]string(nil), n.keys...)
		sort.Strings(keys)
		for _, k := range keys {
			members = append(members, n.peg[k])
			if n.isAliasKey(k) {
				decls = append(decls, k)
			} else {
				decls = append(decls, decl)
			}
		}
	case *ListVal:
		members = n.peg
		for range n.peg {
			decls = append(decls, decl)
		}
	}
	for i, m := range members {
		if held := nilWithin(m, decls[i]); nil != held {
			return held
		}
	}
	return nil
}
