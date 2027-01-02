/* Copyright (c) 2025 Richard Rodger, MIT License */

package lsp

import (
	"path/filepath"
	"regexp"
	"slices"
	"strconv"
	"strings"
	"unicode/utf16"
	"unicode/utf8"

	aontu "github.com/aontu-lang/aontu/go"
)

// Severity values (a subset of the LSP DiagnosticSeverity enum).
const (
	SeverityError       = 1
	SeverityWarning     = 2
	SeverityInformation = 3
	SeverityHint        = 4
)

// Position is a zero-based line / UTF-16 character offset, as defined by
// the LSP specification.
type Position struct {
	Line      int `json:"line"`
	Character int `json:"character"`
}

// Range is an inclusive-start, exclusive-end span of source text.
type Range struct {
	Start Position `json:"start"`
	End   Position `json:"end"`
}

// TextEdit replaces a range of the document with new text.
type TextEdit struct {
	Range   Range  `json:"range"`
	NewText string `json:"newText"`
}

// Formatting is the document as `aontu fmt` writes it; nil where it doesn't parse.
func Formatting(text string) []TextEdit {
	report := aontu.New().Format(text)
	if "formatted" != report.Verdict {
		return nil
	}
	if !report.Changed {
		return []TextEdit{}
	}
	lines := strings.Split(text, "\n")
	last := lines[len(lines)-1]
	return []TextEdit{{
		Range: Range{End: Position{Line: len(lines) - 1,
			Character: len(utf16.Encode([]rune(last)))}},
		NewText: report.Text,
	}}
}

type DiagnosticRelatedInformation struct {
	Location Location `json:"location"`
	Message  string   `json:"message"`
}

type Diagnostic struct {
	Range    Range  `json:"range"`
	Severity int    `json:"severity"`
	Code     string `json:"code,omitempty"`
	Source   string `json:"source"`
	Message  string `json:"message"`
	// LSP DiagnosticTag values; 1 is Unnecessary, 2 is Deprecated —
	// the native tag editors strike through (G3 phase 4).
	Tags               []int                          `json:"tags,omitempty"`
	RelatedInformation []DiagnosticRelatedInformation `json:"relatedInformation,omitempty"`
}

func Diagnostics(src string) []Diagnostic {
	return DiagnosticsVars(src, nil)
}

// DiagnosticsVars is Diagnostics with $name variables resolved from vars.
func DiagnosticsVars(src string, vars map[string]aontu.Val) []Diagnostic {
	return DiagnosticsTrust(src, vars, nil, "")
}

func DiagnosticsTrust(src string, vars map[string]aontu.Val, trust *aontu.TrustOptions, base string) []Diagnostic {
	a := newAontu(trust, base)
	probs := a.CheckVars(src, vars)
	idx := newLineIndex(src)

	out := make([]Diagnostic, 0, len(probs))
	// A conflict copied to another path is still one conflict at one site.
	said := map[string]bool{}
	for _, p := range probs {
		var rng Range
		if p.Pos < 0 {
			// No known position: flag the start of the document.
			rng = Range{Position{0, 0}, Position{0, 1}}
		} else {
			start := idx.position(p.Pos)
			end := idx.position(p.Pos + p.Len)
			if p.Len < 0 {
				end = Position{start.Line, start.Character + 1}
			}
			rng = Range{start, end}
		}
		key := strings.Join([]string{strconv.Itoa(rng.Start.Line), strconv.Itoa(rng.Start.Character),
			strconv.Itoa(rng.End.Line), strconv.Itoa(rng.End.Character), p.Why, p.Message}, "\x00")
		if said[key] {
			continue
		}
		said[key] = true
		d := Diagnostic{
			Range:    rng,
			Severity: SeverityError,
			Code:     p.Why,
			Source:   "aontu",
			Message:  p.Message,
		}
		if o := p.Origin; 0 < o.Row && 0 < o.Col && filepath.IsAbs(o.File) {
			start := Position{o.Row - 1, o.Col - 1}
			d.RelatedInformation = []DiagnosticRelatedInformation{{
				Location: Location{URI: pathToURI(o.File), Range: Range{start, start}},
				Message:  "Problem in the included file.",
			}}
		}
		out = append(out, d)
	}

	for _, d := range a.DeprecationsVars(src, vars) {
		start := idx.position(d.Pos)
		end := idx.position(d.Pos + d.Len)
		msg := "deprecated"
		if m := d.Record["msg"]; "" != m {
			msg += ": " + m
		}
		if u, ok := d.Record["use"]; ok {
			msg += " (use " + u + ")"
		}
		if sv, ok := d.Record["since"]; ok {
			msg += " (since " + sv + ")"
		}
		out = append(out, Diagnostic{
			Range:    Range{start, end},
			Severity: SeverityHint,
			Code:     "deprecated",
			Source:   "aontu",
			Message:  msg,
			Tags:     []int{2},
		})
	}
	return out
}

// --- Hover ------------------------------------------------------------

type MarkupContent struct {
	Kind  string `json:"kind"` // "markdown" | "plaintext"
	Value string `json:"value"`
}

// HoverResult is the LSP hover response.
type HoverResult struct {
	Contents MarkupContent `json:"contents"`
	Range    *Range        `json:"range,omitempty"`
}

// Hover resolves the value at a cursor position and describes it, or
// returns nil when the position is not over a concrete value. Because it
// reads the *unified* tree, a value shows its resolved canon and kind.
func Hover(src string, line, character int, provenance bool) *HoverResult {
	return HoverTrust(src, line, character, provenance, nil, "")
}

func HoverTrust(
	src string, line, character int, provenance bool,
	trust *aontu.TrustOptions, base string,
) *HoverResult {
	// A NAME IS NOT A VALUE: the tree holds what it resolves to, at the
	// declaration's site, so a use has no span for the search below.
	if at, bind, ok := aliasBindingAt(src, line, character); ok {
		return &HoverResult{
			Contents: MarkupContent{Kind: "markdown", Value: aliasMarkdown(bind)},
			Range: &Range{
				Start: Position{Line: line, Character: at.start},
				End:   Position{Line: line, Character: at.end},
			},
		}
	}

	a := newAontu(trust, base)

	// On a key or a reference, what stands at the path it names.
	if at := a.DescribeAt(src, aontu.CursorPosition{Line: line, Character: character}); nil != at {
		s := aontu.ValueSpan{Canon: at.Canon, Kind: at.Kind, Path: at.Path,
			Titles: at.Titles, Descriptions: at.Descriptions}
		r := toRange(at.Range)
		return &HoverResult{
			Contents: MarkupContent{Kind: "markdown", Value: hoverMarkdown(s) +
				provenanceOf(src, s, provenance, trust, base)},
			Range: &r,
		}
	}

	spans := a.Spans(src)
	if spans == nil {
		return nil
	}
	idx := newLineIndex(src)
	cur := idx.offsetAt(line, character)

	// A span measured by its canon stops at the end of its line.
	end := func(s aontu.ValueSpan) int { return min(s.Pos+s.Len, idx.lineEnd(s.Pos)) }
	best := -1
	for i, s := range spans {
		if s.Pos <= cur && cur < end(s) {
			// Most specific (smallest) span wins.
			if best < 0 || end(s)-s.Pos < end(spans[best])-spans[best].Pos {
				best = i
			}
		}
	}
	if best < 0 {
		return nil
	}
	s := spans[best]
	return &HoverResult{
		Contents: MarkupContent{Kind: "markdown", Value: hoverMarkdown(s) +
			provenanceOf(src, s, provenance, trust, base)},
		Range: &Range{Start: idx.position(s.Pos), End: idx.position(end(s))},
	}
}

// provenanceOf is the gate: nothing at all unless the editor asked.
func provenanceOf(
	src string, s aontu.ValueSpan, on bool, trust *aontu.TrustOptions, base string,
) string {
	if !on {
		return ""
	}
	return provenanceMarkdown(src, s.Path, trust, base)
}

func hoverMarkdown(s aontu.ValueSpan) string {
	out := "```aontu\n" + s.Canon + "\n```\n\n*" + s.Kind + "*"
	for _, t := range s.Titles {
		out += "\n\n**" + t + "**"
	}
	for _, d := range s.Descriptions {
		out += "\n\n" + d
	}
	return out
}

func provenanceMarkdown(
	src string, path []string, trust *aontu.TrustOptions, base string,
) string {
	if 0 == len(path) {
		return ""
	}
	// A document with an error ELSEWHERE still hovers — the tree the
	// hover walked is there — while Why refuses it, so the record may
	// be absent for a value the cursor is sitting on.
	report := newAontu(trust, base).Why(src, "$."+strings.Join(path, "."))
	if !report.OK || nil == report.Record {
		return ""
	}
	return contributionsMarkdown(report.Record.Conjuncts)
}

// contributionsMarkdown renders the contributions as hover markdown.
// Separated for the direct test (ADR-103): a siteless contribution and
// a named file are both shapes the record allows and no hover
// produces, hover evaluating one unnamed document.
func contributionsMarkdown(conjuncts []aontu.WhyConjunct) string {
	if 0 == len(conjuncts) {
		return ""
	}
	lines := make([]string, 0, len(conjuncts))
	for _, c := range conjuncts {
		where := ""
		if 0 <= c.Site.Row {
			name := ""
			if "" != c.Site.File {
				name = c.Site.File + ":"
			}
			where = " (" + name +
				strconv.Itoa(c.Site.Row) + ":" + strconv.Itoa(c.Site.Col) + ")"
		}
		lines = append(lines, "- `"+c.Canon+"` — "+c.Role+where)
	}
	return "\n\n---\n\nContributions:\n" + strings.Join(lines, "\n")
}

// PathAt is the path under a cursor, nil where there is none.
func PathAt(src string, line, character int, trust *aontu.TrustOptions) *aontu.CursorPath {
	a := aontu.New()
	a.Trust = trust
	return a.PathAt(src, aontu.CursorPosition{Line: line, Character: character})
}

// SitesOf is every site that writes a path.
func SitesOf(src string, path []string, trust *aontu.TrustOptions) []aontu.PathSite {
	a := aontu.New()
	a.Trust = trust
	return a.SitesOf(src, path)
}

// Symbols is the outline of the keys a document writes.
func Symbols(src string, trust *aontu.TrustOptions, base string) []aontu.DocSymbol {
	return newAontu(trust, base).SymbolsOf(src)
}

// RequestFailed is the JSON-RPC code LSP gives a request the server
// refuses.
const RequestFailed = -32803

type WorkspaceEdit struct {
	Changes map[string][]TextEdit `json:"changes"`
}

type PrepareRenameResult struct {
	Range       Range  `json:"range"`
	Placeholder string `json:"placeholder"`
}

// renamed is a rename's answer under the workspace root, the open
// document's folder where there is none, and the refusal of a document
// outside it.
func renamed(uri, root string, ask func(root string) *aontu.CursorRename) (*aontu.CursorRename, string) {
	path := uriToPath(uri)
	if "" != path {
		if "" == root {
			root = filepath.Dir(path)
		}
		if why := aontu.FileRefusal(path, root, true); "" != why {
			return nil, "cannot rename: the document" + why[len(path):]
		}
	}
	r := ask(root)
	if nil != r && "" != r.Refused {
		return nil, r.Refused
	}
	return r, ""
}

// PrepareRename is the range and the name a rename at the position would
// replace, or why it is refused.
func PrepareRename(
	src string, line, character int, uri, root string, trust *aontu.TrustOptions, open map[string]string,
) (*PrepareRenameResult, string) {
	r, refused := renamed(uri, root, func(root string) *aontu.CursorRename {
		return newAontu(trust, baseOf(uri, trust)).RenameAt(src, aontu.CursorPosition{Line: line, Character: character}, "",
			aontu.RenameOptions{Root: root, Prepare: true, Open: open})
	})
	if nil == r {
		return nil, refused
	}
	return &PrepareRenameResult{Range: toRange(*r.Range), Placeholder: *r.Placeholder}, ""
}

// Rename is the edits of a rename, each in its own document, or why no
// edit of text keeps the document true.
func Rename(
	src string, line, character int, uri, newName, root string, trust *aontu.TrustOptions, open map[string]string,
) (*WorkspaceEdit, string) {
	r, refused := renamed(uri, root, func(root string) *aontu.CursorRename {
		return newAontu(trust, baseOf(uri, trust)).RenameAt(src, aontu.CursorPosition{Line: line, Character: character}, newName,
			aontu.RenameOptions{Root: root, Open: open})
	})
	if nil == r {
		return nil, refused
	}
	out := &WorkspaceEdit{Changes: map[string][]TextEdit{}}
	for _, e := range r.Edits {
		at := uri
		if "" != e.File {
			at = pathToURI(e.File)
		}
		out.Changes[at] = append(out.Changes[at], TextEdit{Range: toRange(e.Range), NewText: e.NewText})
	}
	return out, ""
}

type CodeAction struct {
	Title string        `json:"title"`
	Kind  string        `json:"kind"`
	Edit  WorkspaceEdit `json:"edit"`
}

// CodeActions is the quick fixes at a range, none where the client asks
// only for kinds a quick fix is not.
func CodeActions(src string, rng Range, uri string, only []any, trust *aontu.TrustOptions) []CodeAction {
	if nil != only && !slices.Contains(only, any("quickfix")) && !slices.Contains(only, any("")) {
		return []CodeAction{}
	}
	acts := newAontu(trust, baseOf(uri, trust)).ActionsAt(src, aontu.CursorRange{
		Start: aontu.CursorPosition{Line: rng.Start.Line, Character: rng.Start.Character},
		End:   aontu.CursorPosition{Line: rng.End.Line, Character: rng.End.Character},
	})
	if nil == acts {
		return nil
	}
	out := []CodeAction{}
	for _, act := range acts {
		edits := []TextEdit{}
		for _, e := range act.Edits {
			edits = append(edits, TextEdit{Range: toRange(e.Range), NewText: e.NewText})
		}
		out = append(out, CodeAction{Title: act.Title, Kind: "quickfix",
			Edit: WorkspaceEdit{Changes: map[string][]TextEdit{uri: edits}}})
	}
	return out
}

// LSP DocumentHighlightKind subset.
const (
	HighlightRead  = 2
	HighlightWrite = 3
)

type DocumentHighlight struct {
	Range Range `json:"range"`
	Kind  int   `json:"kind"`
}

// References is every site that writes the path a key or a reference
// names, where the client asks for them, and every reference that reads it.
func References(
	src string, line, character int, uri string, includeDeclaration bool, trust *aontu.TrustOptions,
) []Location {
	refs := newAontu(trust, baseOf(uri, trust)).ReferencesAt(
		src, aontu.CursorPosition{Line: line, Character: character})
	if nil == refs {
		return nil
	}
	out := []Location{}
	places := refs.Reads
	if includeDeclaration {
		places = append(refs.Writes, refs.Reads...)
	}
	for _, p := range places {
		at := uri
		if "" != p.File {
			at = pathToURI(p.File)
		}
		out = append(out, Location{URI: at, Range: toRange(p.Range)})
	}
	return out
}

// Highlights is the same in the document alone, a site that writes the
// path apart from a reference that reads it.
func Highlights(src string, line, character int, trust *aontu.TrustOptions, base string) []DocumentHighlight {
	refs := newAontu(trust, base).ReferencesAt(src, aontu.CursorPosition{Line: line, Character: character})
	if nil == refs {
		return nil
	}
	out := []DocumentHighlight{}
	for i, ps := range [][]aontu.PathPlace{refs.Writes, refs.Reads} {
		for _, p := range ps {
			if "" == p.File {
				out = append(out, DocumentHighlight{Range: toRange(p.Range), Kind: HighlightWrite - i})
			}
		}
	}
	return out
}

// --- Aliases ----------------------------------------------------------

// Location is the LSP textDocument/definition response.
type Location struct {
	URI   string `json:"uri"`
	Range Range  `json:"range"`
}

// aliasSpan is the alias name the cursor sits on. A `%` inside a string
// is text (`a: "%foo"`), so quoted runs are stepped over.
type aliasSpan struct {
	name       string
	start, end int
}

func aliasAt(src string, line, character int) (aliasSpan, bool) {
	lines := strings.Split(src, "\n")
	if line < 0 || line >= len(lines) {
		return aliasSpan{}, false
	}
	text := lines[line]
	for i := 0; i < len(text); i++ {
		c := text[i]
		if '"' == c || '\'' == c {
			for i++; i < len(text) && text[i] != c; i++ {
			}
			continue
		}
		if '%' != c {
			continue
		}
		m := aontu.AliasNameAt(text[i:])
		if "" == m {
			continue
		}
		if i <= character && character < i+len(m) {
			return aliasSpan{name: m, start: i, end: i + len(m)}, true
		}
		i += len(m) - 1
	}
	return aliasSpan{}, false
}

// Nothing where the name is used but never bound: diagnostics report it.
func aliasBindingAt(
	src string, line, character int,
) (aliasSpan, aontu.AliasBinding, bool) {
	at, ok := aliasAt(src, line, character)
	if !ok {
		return at, aontu.AliasBinding{}, false
	}
	for _, bind := range aontu.AliasScope(src) {
		if bind.Name == at.name {
			return at, bind, true
		}
	}
	return at, aontu.AliasBinding{}, false
}

func aliasMarkdown(bind aontu.AliasBinding) string {
	from := ""
	if "" != bind.From {
		from = ", taken from " + bind.From
	}
	return "```aontu\n" + bind.Decl + "\n```\n\n*alias" + from + "*"
}

// Definition goes to where the name is BOUND: its declaration, or the
// destructure, which is where this file gets it.
func Definition(src string, line, character int, uri string) *Location {
	_, bind, ok := aliasBindingAt(src, line, character)
	if !ok {
		return nil
	}
	row := bind.Row - 1
	col := bind.Col - 1
	return &Location{URI: uri, Range: Range{
		Start: Position{Line: row, Character: col},
		End:   Position{Line: row, Character: col + len(bind.Name)},
	}}
}

// PathDefinition is every site that writes the path a key or a reference
// names, here or in a file it includes; nil where there is none.
func PathDefinition(
	src string, line, character int, uri string, trust *aontu.TrustOptions,
) []Location {
	var out []Location
	for _, p := range newAontu(trust, baseOf(uri, trust)).DefinitionAt(src, aontu.CursorPosition{Line: line, Character: character}) {
		at := uri
		if "" != p.File {
			at = pathToURI(p.File)
		}
		out = append(out, Location{URI: at, Range: toRange(p.Range)})
	}
	return out
}

func newAontu(trust *aontu.TrustOptions, base string) *aontu.Aontu {
	a := aontu.NewWithBase(base)
	a.Trust = trust
	return a
}

func toRange(r aontu.CursorRange) Range {
	return Range{
		Start: Position{Line: r.Start.Line, Character: r.Start.Character},
		End:   Position{Line: r.End.Line, Character: r.End.Character},
	}
}

// LSP CompletionItemKind subset.
const (
	CompletionFunction = 3
	CompletionField    = 5
	CompletionVariable = 6
	CompletionKeyword  = 14
)

// CompletionItem is a single LSP completion suggestion.
type CompletionItem struct {
	Label      string `json:"label"`
	Kind       int    `json:"kind,omitempty"`
	Detail     string `json:"detail,omitempty"`
	InsertText string `json:"insertText,omitempty"`
}

// The keys `aontu fmt` writes bare, and a list's positions.
var plainKey = regexp.MustCompile(`^([A-Za-z_][A-Za-z0-9_]*|0|[1-9][0-9]*)$`)

// What a path's segment reads as a value, not as a name.
var valueWords = []string{"_", "false", "nil", "null", "true"}

// memberItem writes a key not plain where it goes as the canon does.
func memberItem(m aontu.Member, on string) CompletionItem {
	detail := m.Canon
	if m.Optional {
		detail += " (optional)"
	}
	item := CompletionItem{Label: m.Key, Kind: CompletionField, Detail: detail}
	if !plainKey.MatchString(m.Key) || ("path" == on && slices.Contains(valueWords, m.Key)) {
		item.InsertText = aontu.NewString(m.Key).Canon()
	}
	return item
}

// CompletionsAt is the members at a position where there are any, or the
// path a dot began; else the built-ins and names, except after a dot.
func CompletionsAt(
	src string, line, character int, trigger string, trust *aontu.TrustOptions, base string,
) []CompletionItem {
	at := newAontu(trust, base).MembersAt(src, aontu.CursorPosition{Line: line, Character: character})
	if nil != at && ("path" == at.On || 0 < len(at.Members)) {
		out := make([]CompletionItem, 0, len(at.Members))
		for _, m := range at.Members {
			out = append(out, memberItem(m, at.On))
		}
		return out
	}
	if "." == trigger {
		return []CompletionItem{}
	}
	return Completions(src)
}

// Completions returns the built-in functions, scalar-kind keywords and
// literals, and the names this document binds. Clients filter by the
// typed prefix.
func Completions(src string) []CompletionItem {
	out := []CompletionItem{}
	for _, f := range aontu.BuiltinFuncNames() {
		// The detail is the rendered SIGNATURE (sketch/SIGNATURES.0.md),
		// from the renderer the hints use, so it cannot drift.
		out = append(out, CompletionItem{Label: f, Kind: CompletionFunction, Detail: aontu.FuncSignature(f)})
	}
	for _, k := range []string{"string", "number", "integer", "float",
		"biginteger", "bigdecimal", "boolean", "map", "list", "constraint"} {
		out = append(out, CompletionItem{Label: k, Kind: CompletionKeyword, Detail: "scalar kind"})
	}
	// `_` joins these as of G8 phase 3: it is a literal of the language
	// now, not text.
	for _, k := range []string{"_", "true", "false", "null", "any"} {
		out = append(out, CompletionItem{Label: k, Kind: CompletionKeyword, Detail: "keyword"})
	}
	// A name that binds more than once is still one name to offer.
	named := map[string]bool{}
	for _, bind := range aontu.AliasScope(src) {
		if named[bind.Name] {
			continue
		}
		named[bind.Name] = true
		detail := "alias"
		if "" != bind.From {
			detail = "alias from " + bind.From
		}
		out = append(out, CompletionItem{
			Label: bind.Name, Kind: CompletionVariable, Detail: detail})
	}
	return out
}

// SignatureInfo, ParameterInfo and SignatureHelpResult are the LSP
// signatureHelp shapes.
type ParameterInfo struct {
	Label string `json:"label"`
}

type SignatureInfo struct {
	Label      string          `json:"label"`
	Parameters []ParameterInfo `json:"parameters"`
}

type SignatureHelpResult struct {
	Signatures      []SignatureInfo `json:"signatures"`
	ActiveSignature int             `json:"activeSignature"`
	ActiveParameter int             `json:"activeParameter"`
}

func SignatureHelp(text string, line, character int) *SignatureHelpResult {
	lines := strings.Split(text, "\n")
	if line < 0 {
		line = 0
	}
	if len(lines) <= line {
		line = len(lines) - 1
	}
	offset := 0
	for li := 0; li < line; li++ {
		offset += len(lines[li]) + 1
	}
	col := character
	if col < 0 {
		col = 0
	}
	if len(lines[line]) < col {
		col = len(lines[line])
	}
	offset += col

	depth := 0
	commas := 0
	open := -1
	for i := offset - 1; 0 <= i; i-- {
		c := text[i]
		if '"' == c || '\'' == c {
			for i--; 0 <= i && text[i] != c; i-- {
			}
			continue
		}
		if ')' == c {
			depth++
		} else if '(' == c {
			if 0 == depth {
				open = i
				break
			}
			depth--
		} else if ',' == c && 0 == depth {
			commas++
		} else if '\n' == c && 0 == depth {
			break
		}
	}
	if 0 > open {
		return nil
	}
	start := open
	for 0 < start && (isWordByte(text[start-1])) {
		start--
	}
	name := text[start:open]
	label := aontu.FuncSignature(name)
	if "" == label {
		return nil
	}
	params := aontu.FuncSignatureParams(name)
	pis := make([]ParameterInfo, 0, len(params))
	for _, p := range params {
		pis = append(pis, ParameterInfo{Label: p})
	}
	active := commas
	if last := len(params) - 1; last < active {
		if 0 > last {
			last = 0
		}
		active = last
	}
	return &SignatureHelpResult{
		Signatures:      []SignatureInfo{{Label: label, Parameters: pis}},
		ActiveSignature: 0,
		ActiveParameter: active,
	}
}

func isWordByte(c byte) bool {
	return ('a' <= c && c <= 'z') || ('A' <= c && c <= 'Z') ||
		('0' <= c && c <= '9') || '_' == c
}

type lineIndex struct {
	src        string
	lineStarts []int // byte offset of the start of each line
}

func newLineIndex(src string) *lineIndex {
	starts := []int{0}
	for i := 0; i < len(src); i++ {
		if src[i] == '\n' {
			starts = append(starts, i+1)
		}
	}
	return &lineIndex{src: src, lineStarts: starts}
}

func (li *lineIndex) lineEnd(off int) int {
	if nl := strings.IndexByte(li.src[off:], '\n'); 0 <= nl {
		return off + nl
	}
	return len(li.src)
}

func (li *lineIndex) position(off int) Position {
	if off < 0 {
		off = 0
	}
	if off > len(li.src) {
		off = len(li.src)
	}
	// Largest line start <= off (linear-from-end is fine; sources are
	// small and offsets are typically near the start of their line).
	line := 0
	for i := len(li.lineStarts) - 1; i >= 0; i-- {
		if li.lineStarts[i] <= off {
			line = i
			break
		}
	}
	col := utf16Len(li.src[li.lineStarts[line]:off])
	return Position{Line: line, Character: col}
}

// offsetAt converts an LSP Position (line, UTF-16 character) to a byte
// offset into the source — the inverse of position.
func (li *lineIndex) offsetAt(line, character int) int {
	if line < 0 {
		line = 0
	}
	if line >= len(li.lineStarts) {
		return len(li.src)
	}
	off := li.lineStarts[line]
	units := 0
	for off < len(li.src) && li.src[off] != '\n' && units < character {
		r, size := utf8.DecodeRuneInString(li.src[off:])
		off += size
		units += len(utf16.Encode([]rune{r}))
	}
	return off
}

func utf16Len(s string) int {
	n := 0
	for _, r := range s {
		n += len(utf16.Encode([]rune{r}))
	}
	return n
}
