/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"path/filepath"
	"strconv"
	"strings"
)

type Problem struct {
	// Pos is the byte offset into the source of the offending value, or
	// -1 when no position is known.
	Pos int

	// Len is the byte length of the value at Pos; a refusal has none, -1.
	Len int

	// Why is the engine error code (e.g. "scalar_value", "no_path",
	// "unknown_function").
	Why string

	// Class is Why's class from the shared registry
	// (test/spec/errcodes.tsv): conflict | incomplete | reference |
	// parse | budget | internal.
	Class string

	// Message is the human-readable error message.
	Message string
}

// place is the byte offset in src where a refusal stands, or -1: for a
// refusal inside an included file, the include that loaded it.
func (e *AontuError) place(src string, in includes) int {
	if at, ok := in.at(e.url, e.load); ok {
		return at
	}
	return offsetAt(src, e.Row, e.Col)
}

// includes is where a document loaded the files it includes, and the
// name an include there would give each. Mirrors includesOf in
// ts/src/lsp.ts.
type includes struct {
	first map[string]*loadSite
	texts map[string]string
	base  string
}

func includesOf(loads []includeLoad, base string) includes {
	in := includes{first: map[string]*loadSite{}, texts: map[string]string{}, base: base}
	for _, l := range loads {
		if _, seen := in.first[l.url]; !seen {
			at := l.at
			in.first[l.url], in.texts[l.url] = &at, l.text
		}
	}
	return in
}

// at is the offset of the `@` of the include written in the document
// that loaded url, by way of every file between, starting from a value's
// own load where it has one.
func (in includes) at(url string, own *loadSite) (int, bool) {
	at := own
	if nil == at {
		at = in.first[url]
	}
	// A file's first load is written in a file read before it, so the walk ends.
	for ; nil != at; at = in.first[at.url] {
		if "" == at.url {
			return at.sp, true
		}
	}
	return -1, false
}

// where is a place in an included file, as a message's `file:line:column: `.
func (in includes) where(url string, row, col int) string {
	return in.name(url) + ":" + strconv.Itoa(row) + ":" + strconv.Itoa(col) + ": "
}

func (in includes) name(url string) string {
	if filepath.IsAbs(in.base) && filepath.IsAbs(url) {
		if rel, err := filepath.Rel(in.base, url); nil == err {
			rel = filepath.ToSlash(rel)
			if strings.HasPrefix(rel, "../") {
				return rel
			}
			return "./" + rel
		}
	}
	return url
}

// ownLoad is where an include loaded v, when v is the value it loaded.
func ownLoad(v Val) *loadSite {
	if sp, url, ok := v.load(); ok {
		return &loadSite{sp: sp, url: url}
	}
	return nil
}

func (a *Aontu) Check(src string) []Problem {
	return a.CheckVars(src, nil)
}

// CheckVars is Check with $name variables resolved from vars.
func (a *Aontu) CheckVars(src string, vars map[string]Val) []Problem {
	v, perr := a.parseEntry(src)
	in := includesOf(a.loads, a.base)
	if perr != nil {
		// The refusal's own code (`syntax`, `include_denied`, ...), as errc
		// rows pin it, not a generic "parse".
		code, pos, where := "parse", -1, ""
		if ae, ok := perr.(*AontuError); ok {
			pos = ae.place(src, in)
			if "" != ae.Code {
				code = ae.Code
			}
			if "" != ae.url && 0 < ae.Row {
				where = in.where(ae.url, ae.Row, ae.Col)
			}
		}
		return []Problem{{Pos: pos, Len: -1, Why: code, Class: codeClass(code), Message: where + headline(perr.Error())}}
	}

	ctx := (&Ctx{root: v, vars: vars, src: src}).budgeted(a.Trust)
	res := unifyRoot(v, ctx)
	ctx.root = res

	var nils []*NilVal
	seen := map[Val]bool{}
	collectNils(res, &nils, seen)

	for _, n := range ctx.err {
		if !seen[Val(n)] {
			seen[Val(n)] = true
			nils = append(nils, n)
		}
	}

	out := make([]Problem, 0, len(nils))
	for _, n := range nils {
		p := Problem{Pos: n.site.sp, Len: 1, Why: n.why, Class: n.Class(), Message: n.Message()}
		if p.Pos < 0 {
			p.Pos = -1
		}
		if n.primary != nil {
			p.Len = srcSpanLen(n.primary)
		}
		// An included file's offset means nothing here: use this file's
		// operand, or else the include here that loaded the value, naming
		// its place.
		from := Val(n)
		if nil != n.primary {
			from = n.primary
		}
		if url := from.srcurl(); "" != url && 0 > from.pos() {
			// A data file's value carries its file but no place in it (in
			// ts/src/lsp.ts, neither), so it stays where it stood.
			if nil != n.secondary && "" == n.secondary.srcurl() {
				p.Pos, p.Len = n.secondary.pos(), srcSpanLen(n.secondary)
			} else if sp, lurl, ok := from.load(); ok && "" == lurl {
				p.Pos, p.Len = sp, 1
			}
		} else if "" != url {
			if nil != n.secondary && "" == n.secondary.srcurl() && 0 <= n.secondary.pos() {
				p.Pos, p.Len = n.secondary.pos(), srcSpanLen(n.secondary)
			} else if at, ok := in.at(url, ownLoad(from)); ok {
				row, col := rowCol(in.texts[url], from.pos())
				p.Pos, p.Len, p.Message = at, 1, in.where(url, row, col)+p.Message
			}
		}
		out = append(out, p)
	}
	return out
}

func srcSpanLen(v Val) int {
	n := 1
	if c := v.Canon(); 0 < len(c) {
		n = len(c)
	}
	if t := v.srctext(); "" != t {
		n = len(t)
	}
	return n
}

type ValueSpan struct {
	Pos   int
	Len   int
	Canon string
	Kind  string
	Path  []string
	// Titles and Descriptions are the value's annotations (meta()).
	Titles       []string
	Descriptions []string
}

// Spans parses and unifies src and returns a ValueSpan for every
// positioned non-container value in the result, so tooling can locate the
// value under a cursor. Returns nil on a parse error.
func (a *Aontu) Spans(src string) []ValueSpan {
	v, perr := a.parseEntry(src)
	if perr != nil {
		return nil
	}
	res, _, _ := a.unifyCtx(v, nil, src)

	var out []ValueSpan
	collectSpans(res, &out, map[Val]bool{})
	return out
}

func collectSpans(v Val, out *[]ValueSpan, seen map[Val]bool) {
	if v == nil || seen[v] {
		return
	}
	seen[v] = true

	switch t := v.(type) {
	case *MapVal:
		for _, k := range t.keys {
			collectSpans(t.peg[k], out, seen)
		}
		if t.spread != nil {
			collectSpans(t.spread, out, seen)
		}
		return
	case *ListVal:
		for _, e := range t.peg {
			collectSpans(e, out, seen)
		}
		if t.spread != nil {
			collectSpans(t.spread, out, seen)
		}
		return
	}

	if p := v.pos(); p >= 0 && "" == v.srcurl() {
		c := v.Canon()
		if len(c) > 0 {
			*out = append(*out, ValueSpan{
				Pos: p, Len: srcSpanLen(v), Canon: c, Kind: valKind(v),
				Path:   v.vpath(),
				Titles: metaTexts(v, "title"), Descriptions: metaTexts(v, "description"),
			})
		}
	}

	// After the junction itself, so that a tie finds the whole, as in TS.
	switch t := v.(type) {
	case *ConjunctVal:
		for _, e := range t.peg {
			collectSpans(e, out, seen)
		}
	case *DisjunctVal:
		for _, e := range t.peg {
			collectSpans(e, out, seen)
		}
	}
}

// valKind names a value's kind in a word, its type's where no arm does.
func valKind(v Val) string {
	switch t := v.(type) {
	case *ScalarVal:
		// A concrete value always carries a numeric LEAF kind, so a
		// binary64 value hovers as "float"; "number" is the supertype
		// and labels a ScalarKindVal (reported as "type") only.
		return t.kind.String()
	case *ScalarKindVal:
		return "type"
	case *ConstraintVal:
		return "constraint"
	case *RefVal:
		return "reference"
	case *NilVal:
		return "error"
	case *FuncVal:
		return "function"
	case *TopVal:
		return "any"
	}
	name := fmt.Sprintf("%T", v)
	return strings.ToLower(strings.TrimSuffix(name[1+strings.LastIndex(name, "."):], "Val"))
}

// Deprecation is one value carrying the deprecate() record after
// evaluation (G3 phase 4): its source position, the byte length of its
// canonical rendering (for a highlight range), and the record itself.
type Deprecation struct {
	Pos    int
	Len    int
	Record map[string]string
}

// joinedRecord reads a deprecation record as one, each field's values
// joined, as the message joins them.
func joinedRecord(rec map[string][]string) map[string]string {
	out := map[string]string{}
	for k, vs := range rec {
		out[k] = strings.Join(vs, "; ")
	}
	return out
}

// deprecatedVal is one record-carrying value found by the shared walk.
type deprecatedVal struct {
	v    Val
	path []string
}

func collectDeprecatedVals(root Val) []deprecatedVal {
	out := []deprecatedVal{}
	walkBagVals(root, func(n Val, path []string) {
		if nil != n.deprecRec() {
			out = append(out, deprecatedVal{v: n, path: append([]string{}, path...)})
		}
	})
	return out
}

func walkBagVals(root Val, fn func(v Val, path []string)) {
	var walk func(n Val, path []string)
	walk = func(n Val, path []string) {
		if nil == n {
			return
		}
		fn(n, path)
		switch b := n.(type) {
		case *MapVal:
			for _, k := range b.keys {
				walk(b.peg[k], append(path, k))
			}
		case *ListVal:
			for i, e := range b.peg {
				walk(e, append(path, itoa(i)))
			}
		}
	}
	walk(root, nil)
}

func (a *Aontu) DeprecationsVars(src string, vars map[string]Val) []Deprecation {
	v, perr := a.parseEntry(src)
	if perr != nil {
		return nil
	}
	ctx := (&Ctx{root: v, vars: vars, src: src}).budgeted(a.Trust)
	res := unifyRoot(v, ctx)

	out := []Deprecation{}
	for _, d := range collectDeprecatedVals(res) {
		if 0 <= d.v.pos() {
			out = append(out, Deprecation{
				Pos: d.v.pos(), Len: srcSpanLen(d.v), Record: joinedRecord(d.v.deprecRec()),
			})
		}
	}
	return out
}

func (a *Aontu) DeprecatedAt(src, path string) bool {
	v, perr := a.parseEntry(src)
	if perr != nil {
		return false
	}
	ctx := &Ctx{root: v, src: src}
	res := unifyRoot(v, ctx)

	segs := []string{}
	trimmed := strings.TrimPrefix(path, "$")
	for _, p := range strings.Split(trimmed, ".") {
		if "" != p {
			segs = append(segs, p)
		}
	}
	node := res
	for _, seg := range segs {
		switch b := node.(type) {
		case *MapVal:
			node = b.peg[seg]
		case *ListVal:
			i, err := strconv.Atoi(seg)
			if nil != err || i < 0 || len(b.peg) <= i {
				return false
			}
			node = b.peg[i]
		default:
			return false
		}
		if nil == node {
			return false
		}
	}
	return nil != node.deprecRec()
}
