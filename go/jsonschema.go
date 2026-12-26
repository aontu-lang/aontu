/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"encoding/json"
	"fmt"
	"math"
	"math/big"
	"regexp"
	"slices"
	"sort"
	"strconv"
	"strings"
)

const jsonSchemaDraft = "https://json-schema.org/draft/2020-12/schema"

// SchemaLoss is one construct the schema could not carry.
type SchemaLoss struct {
	// Construct is the Aontu construct's own name, so a reader can grep
	// their source for it.
	Construct string `json:"construct"`
	// Path is the `$.a.b` spelling every other report uses.
	Path string `json:"path"`
	// Reason is one sentence: why JSON Schema cannot say it, and what
	// the schema says instead.
	Reason string `json:"reason"`
}

// SchemaReport is the result of an export.
type SchemaReport struct {
	// Errors carries WHY the run could not be made, in vet's finding
	// shape. Present only on an error verdict.
	Errors []VetFinding `json:"errors,omitempty"`
	// Lossy names every construct that could not be carried, in document
	// order.
	Lossy  []SchemaLoss   `json:"lossy"`
	Schema map[string]any `json:"schema"`
	// Verdict: ok everything carried, lossy the schema is a WEAKER
	// statement than the model, error the document does not stand up.
	Verdict string `json:"verdict"`
}

// schemaDef is a definition a reference names, written once under $defs,
// its losses reported at path.
type schemaDef struct {
	name   string
	base   string
	target []string
	path   []string
	value  Val
	used   bool
	schema any
	// refers once a $ref is written inside the definition.
	refers bool
}

type schemaPlain struct {
	schema any
	text   string
}

type schemaRefs struct {
	root   Val
	defs   map[string]*schemaDef
	names  map[string]bool
	plain  map[Val]*schemaPlain
	inside []*schemaDef
	// The definitions whose sealed copies are being written.
	sealing  map[*schemaDef]bool
	anchored bool
}

// schemaCtx is the exporter's running state: the losses collected so far,
// in the order the walk meets them, and the definitions references name.
// A scratch walk names definitions without writing them or their losses.
type schemaCtx struct {
	lossy   []SchemaLoss
	refs    *schemaRefs
	scratch bool
}

func (sc *schemaCtx) lose(path []string, construct, reason string) {
	sc.lossy = append(sc.lossy,
		SchemaLoss{Path: schemaPathText(path), Construct: construct,
			Reason: reason})
}

const schemaReadLost = "a path reads the value the data gives at its target, and JSON Schema reads only " +
	"what the target declares, so the two differ on data that gives the target a value of its own; " +
	"a name (%T) reads only what it declares"

// loseRead: the data gives every key a path reads but a name's own, a name's at each use, and a
// key holding a constant only that constant; anchored, vet --at reads a path against what the
// document declares.
func (sc *schemaCtx) loseRead(path []string, targets []string) {
	if sc.refs.anchored {
		return
	}
	root, _ := unmarked(sc.refs.root).(*MapVal)
	for _, t := range targets {
		if nil != root && slices.Contains(root.aliasKeys, t) {
			continue
		}
		if _, fixed := throughRider(walkPlace(sc.refs.root, strings.Split(t, "\x00"))).(*ScalarVal); !fixed {
			sc.lose(path, "reference", schemaReadLost)
			return
		}
	}
}

func schemaPathText(path []string) string {
	if 0 == len(path) {
		return "$"
	}
	return "$." + strings.Join(path, ".")
}

var kindType = map[Kind]string{
	KindString:     "string",
	KindBoolean:    "boolean",
	KindInteger:    "integer",
	KindBigInteger: "integer",
	KindFloat:      "number",
	KindBigDecimal: "number",
	KindNumber:     "number",
	// A path value is its address string at the JSON boundary
	// (sketch/PATHS.0.md), so the projection says string -- the
	// same lossy-projection rule the exact numeric leaves follow.
	KindPath: "string",
}

var schemaCountKeys = map[string][2]string{
	"string": {"minLength", "maxLength"},
	"map":    {"minProperties", "maxProperties"},
	"list":   {"minItems", "maxItems"},
}

// scalarSchemaJSON is the JSON value of a concrete scalar. An exact
// leaf's digits are written directly rather than through a float64:
// JSON Schema compares numbers by their value.
func scalarSchemaJSON(sv *ScalarVal) any {
	switch sv.kind {
	case KindBigInteger:
		return json.Number(bigIntDigits(sv.peg.(*big.Int)))
	case KindBigDecimal:
		return json.Number(sv.peg.(*Decimal).digits())
	}
	return sv.peg
}

// schemaLiteral is a bag closed at every level whose members are values,
// each with nothing riding it, as the importer writes a `const`: its JSON.
func schemaLiteral(v Val) (any, bool) {
	of := func(m Val) (any, bool) {
		if nil != m.deprecRec() || nil != m.metaRec() || m.markedHide() || m.markedType() {
			return nil, false
		}
		if sv, ok := m.(*ScalarVal); ok {
			return scalarSchemaJSON(sv), nil == sv.heldBy
		}
		return schemaLiteral(m)
	}
	switch t := v.(type) {
	case *MapVal:
		if !t.closed || nil != t.spread || 0 < len(t.optional) || 0 < len(t.aliasKeys) {
			return nil, false
		}
		out := map[string]any{}
		for _, k := range t.keys {
			lit, ok := of(t.peg[k])
			if !ok {
				return nil, false
			}
			out[k] = lit
		}
		return out, true
	case *ListVal:
		if !t.closed || nil != t.spread {
			return nil, false
		}
		out := make([]any, 0, len(t.peg))
		for _, el := range t.peg {
			lit, ok := of(el)
			if !ok {
				return nil, false
			}
			out = append(out, lit)
		}
		return out, true
	}
	return nil, false
}

// schemaValueKey is one JSON value by its meaning: 1 and 1.0 are one number.
func schemaValueKey(v any) string {
	raw, _ := json.Marshal(v)
	if n, ok := readExactNumber(string(raw)); ok {
		if text, ok := exactNumberText(n); ok {
			return text
		}
	}
	return string(raw)
}

// schemaDedupeJSON carries one value once, however its members are spelt.
func schemaDedupeJSON(vals []any) []any {
	seen := map[string]bool{}
	out := []any{}
	for _, v := range vals {
		key := schemaValueKey(v)
		if !seen[key] {
			seen[key] = true
			out = append(out, v)
		}
	}
	return out
}

// schemaLoseTextKind: a path, or a value of a scalar type, is its text
// at the JSON boundary, and the schema cannot say which strings are
// values of the kind.
func schemaLoseTextKind(sc *schemaCtx, path []string, name string) {
	sc.lose(path, name,
		article(name)+" "+name+" admits only "+name+" values, but JSON Schema has no "+name+
			" type; the schema says \"string\" and admits any string here")
}

// schemaContentEncodings are the grammars of RFC 4648 that JSON Schema's
// contentEncoding names.
var schemaContentEncodings = map[string]bool{"base64": true}

// schemaTypedKind: a value of a scalar type is its text, in the format or
// the content encoding JSON Schema names for the type's grammar where it
// names one.
func schemaTypedKind(sc *schemaCtx, path []string, name string) map[string]any {
	format := scalarTypeNamed(name).grammar
	if schemaContentEncodings[format] {
		sc.lose(path, name,
			article(name)+" "+name+" admits only "+name+" values, but JSON Schema has no "+name+
				" type; the schema says \"string\" in the content encoding \""+format+"\", which "+
				"JSON Schema 2020-12 annotates and never asserts, so it admits any string here")
		return map[string]any{"type": "string", "contentEncoding": format}
	}
	if !IsDefinedFormat(format) {
		schemaLoseTextKind(sc, path, name)
		return map[string]any{"type": "string"}
	}
	sc.lose(path, name,
		article(name)+" "+name+" admits only "+name+" values, but JSON Schema has no "+name+
			" type; the schema says \"string\" in the format \""+format+"\", which JSON Schema "+
			"2020-12 asserts only where a validator is asked to, so it may admit any string here")
	return map[string]any{"type": "string", "format": format}
}

// schemaLoseLeafKind: a kind narrowed to one leaf of a number has no
// JSON Schema type, since JSON Schema reads a number by its value.
func schemaLoseLeafKind(sc *schemaCtx, path []string, k Kind) {
	switch k {
	case KindBigInteger, KindBigDecimal:
		schemaLoseExactKind(sc, path, k.String(), kindType[k])
	case KindInteger:
		sc.lose(path, "integer",
			"JSON Schema reads a number by its value, so its integer also admits "+
				"1.0 and whole numbers past the integer leaf, which this kind refuses; "+
				"number & mulof(1) is the integer it means")
	case KindFloat:
		sc.lose(path, "float",
			"JSON Schema has no float: its number also admits the integer leaf, "+
				"which this kind refuses")
	}
}

const schemaGenLost = "JSON Schema says what a value is and not how it is written, " +
	"so the schema leaves the annotation out"

func schemaLoseExactKind(sc *schemaCtx, path []string, leaf, t string) {
	sc.lose(path, leaf,
		"JSON Schema has no type for one leaf of a number: the schema says \""+t+
			"\", which admits the other leaves too, where this kind refuses them")
}

// schemaAtLeastOne reports whether an exported length bound is already
// at least 1.
func schemaAtLeastOne(v any) bool {
	n, ok := v.(int64)
	return ok && 1 <= n
}

func scalarSchemaType(sv *ScalarVal) string {
	switch sv.kind {
	case KindBigDecimal, KindFloat:
		return "number"
	case KindInteger, KindBigInteger:
		return "integer"
	case KindBoolean:
		return "boolean"
	}
	return "string"
}

// schemaKindOfLiteral is what a bare `*x` admits beside x.
func schemaKindOfLiteral(sc *schemaCtx, path []string, sv *ScalarVal) map[string]any {
	if typed := typeOfKind(sv.kind); nil != typed {
		return schemaTypedKind(sc, path, typed.name)
	}
	if KindPath == sv.kind {
		schemaLoseTextKind(sc, path, "path")
	}
	t := scalarSchemaType(sv)
	schemaLoseLeafKind(sc, path, sv.kind)
	if "string" == t {
		return map[string]any{"type": t, "minLength": 1}
	}
	return map[string]any{"type": t}
}

// schemaBoundOut reports what JSON cannot say about a bound, never approximates it.
func schemaBoundOut(sc *schemaCtx, path []string, out map[string]any,
	b *constraintBound, isLo bool) {
	atom, key := "min", "minimum"
	if isLo && b.open {
		atom, key = "above", "exclusiveMinimum"
	} else if !isLo && b.open {
		atom, key = "below", "exclusiveMaximum"
	} else if !isLo {
		atom, key = "max", "maximum"
	}
	switch b.v.kind {
	case KindInteger, KindFloat, KindBigInteger, KindBigDecimal:
	default:
		on := "a string"
		if t := typeOfKind(b.v.kind); nil != t {
			on = article(t.name) + " " + t.name
		}
		sc.lose(path, atom,
			"JSON Schema has no keyword for a bound on "+on+" (minimum and "+
				"maximum take numbers only), so this bound is DROPPED and the "+
				"schema admits strings outside it")
		return
	}
	out[key] = scalarSchemaJSON(b.v)
}

// schemaWholeCount is the whole number at or above a count's bound (up),
// or at or below it, exactly: a count past int64 keeps its digits.
func schemaWholeCount(sv *ScalarVal, up bool) *big.Int {
	switch p := sv.peg.(type) {
	case int64:
		return big.NewInt(p)
	case *big.Int:
		return p
	case *Decimal:
		w := p.ceilFloor(up)
		return new(big.Int).Quo(w.coeff, pow10(int64(w.scale)))
	}
	f := math.Floor(sv.peg.(float64))
	if up {
		f = math.Ceil(sv.peg.(float64))
	}
	n, _ := new(big.Float).SetFloat64(f).Int(nil)
	return n
}

func schemaCountJSON(n *big.Int) any {
	if n.IsInt64() && -(1<<53)+1 <= n.Int64() && n.Int64() <= (1<<53)-1 {
		return n.Int64()
	}
	return json.Number(n.String())
}

// schemaCountEndpoint: the whole number a count keyword takes; above(2) is at least 3.
func schemaCountEndpoint(b *constraintBound, isLo bool) (*big.Int, bool) {
	if nil == b {
		return nil, false
	}
	one := big.NewInt(1)
	switch {
	case isLo && b.open:
		return new(big.Int).Add(schemaWholeCount(b.v, false), one), true
	case isLo:
		return schemaWholeCount(b.v, true), true
	case b.open:
		return new(big.Int).Sub(schemaWholeCount(b.v, true), one), true
	}
	return schemaWholeCount(b.v, false), true
}

// schemaFromConstraint maps the residual's atoms onto keywords; `bag`
// names what a count counted ("map", "list" or "").
const schemaNotYet = "this is not a value yet, so there is nothing to constrain a " +
	"consumer to; the schema admits anything here"

func schemaFormatAnnotates(f constraintFormat) string {
	return "the format \"" + f.name + "\" asserts here, and " +
		"JSON Schema 2020-12 asserts a format only where a validator is asked to, so the " +
		"schema may admit a string it refuses"
}

func schemaFormatUnread(f constraintFormat) string {
	what := "JSON Schema has no keyword for a grammar, so the format \"" + f.name + "\""
	if f.src == f.name {
		what = "JSON Schema defines no format \"" + f.name + "\", so it"
	}
	return what + " is written as x-aontu-format, which only aontu reads; the schema " +
		"admits any string here"
}

func schemaFromConstraint(sc *schemaCtx, path []string,
	c *ConstraintVal, bag string) map[string]any {
	out := map[string]any{}
	// An atom whose arguments have not settled: a template's, read where
	// it cannot be read alone. A count is written from its branches as
	// they stand.
	nofs := c.nofs
	if waiting, ok := pendingNof(c.pending); ok {
		nofs = append(append([]constraintNof{}, c.nofs...), waiting)
	} else if nil != c.pending {
		sc.lose(path, c.pending.atom, schemaNotYet)
	}
	// allOf members: a second pattern or exclusion has no keyword of its own.
	extra := []any{}
	nots := []any{}

	if t, ok := kindType[c.kind]; ok {
		out["type"] = t
		schemaLoseLeafKind(sc, path, c.kind)
	} else if "string" == c.domain {
		out["type"] = "string"
	} else if "number" == c.domain {
		out["type"] = "number"
	} else if "" != c.domain {
		for k, v := range schemaTypedKind(sc, path, c.domain) {
			out[k] = v
		}
	}

	for _, b := range c.sideBounds(true) {
		schemaBoundOut(sc, path, out, b, true)
	}
	for _, b := range c.sideBounds(false) {
		schemaBoundOut(sc, path, out, b, false)
	}

	// neq(1,2) is "not one of these", which is exactly not: {enum}.
	if 0 < len(c.neqs) {
		vals := make([]any, 0, len(c.neqs))
		for _, n := range c.neqs {
			vals = append(vals, scalarSchemaJSON(n))
		}
		nots = append(nots, map[string]any{"enum": schemaDedupeJSON(vals)})
	}

	// A number with no leaf that is a multiple of 1 is JSON Schema's integer.
	mults := c.mults
	if KindTop == c.kind && "number" == out["type"] {
		kept := []*ScalarVal{}
		for _, m := range mults {
			if 0 != cmpScaled(scaledOfShown(m), scaled{unscaled: big.NewInt(1)}) {
				kept = append(kept, m)
			}
		}
		if len(kept) < len(mults) {
			out["type"] = "integer"
			mults = kept
		}
	}
	divisors := []any{}
	for _, m := range mults {
		divisors = append(divisors, scalarSchemaJSON(m))
	}
	if 1 == len(divisors) {
		out["multipleOf"] = divisors[0]
	} else {
		for _, n := range divisors {
			extra = append(extra, map[string]any{"multipleOf": n})
		}
	}

	if 1 == len(c.res) {
		out["pattern"] = c.res[0].norm
	} else if 1 < len(c.res) {
		for _, r := range c.res {
			extra = append(extra, map[string]any{"pattern": r.norm})
		}
	}

	// ADR-105: a JSON Schema format by its name, a grammar or an encoding under
	// x-aontu-format, which only aontu reads.
	for _, kind := range []struct {
		key    string
		named  bool
		reason func(constraintFormat) string
	}{{"format", true, schemaFormatAnnotates}, {"x-aontu-format", false, schemaFormatUnread}} {
		fs := []constraintFormat{}
		for _, f := range c.fmts {
			if (f.src == f.name && IsDefinedFormat(f.name)) == kind.named {
				fs = append(fs, f)
			}
		}
		if 1 == len(fs) {
			out[kind.key] = fs[0].src
		} else {
			for _, f := range fs {
				extra = append(extra, map[string]any{kind.key: f.src})
			}
		}
		for _, f := range fs {
			sc.lose(path, "format", kind.reason(f))
		}
	}

	if nil != c.count && typedDomain(c.domain) {
		sc.lose(path, "len",
			"JSON Schema counts the characters of a string and not the bytes they encode, "+
				"so this length is DROPPED and the schema admits strings of any length")
	} else if nil != c.count {
		domain := bag
		if "string" == c.domain || "string" == out["type"] {
			domain = "string"
		}
		keys := schemaCountKeys["list"]
		if "" != domain {
			keys = schemaCountKeys[domain]
		}
		// A whole-number count's zero lower bound says nothing.
		if lo, ok := schemaCountEndpoint(c.count.lo, true); ok && 0 < lo.Sign() {
			out[keys[0]] = schemaCountJSON(lo)
		}
		if hi, ok := schemaCountEndpoint(c.count.hi, false); ok {
			out[keys[1]] = schemaCountJSON(hi)
		}
		// An excluded length is exactly not both bounds at it.
		for _, n := range c.count.neqs {
			k := schemaWholeCount(n, true)
			if 0 == k.Cmp(schemaWholeCount(n, false)) {
				nots = append(nots, map[string]any{keys[0]: schemaCountJSON(k), keys[1]: schemaCountJSON(k)})
			}
		}
		if "" == domain {
			sc.lose(path, "len",
				"a count with no domain is exported as minItems/maxItems; "+
					"JSON Schema has no keyword that counts a string OR a container")
		}
		if 0 < len(c.count.mults) {
			sc.lose(path, "len",
				"JSON Schema has no keyword for a divisor of a count, so it is "+
					"DROPPED and the schema admits lengths the model refuses")
		}
	}

	for _, n := range nofs {
		branches := func() []any {
			out := make([]any, len(n.cs))
			for i, b := range n.cs {
				out[i] = false
				if !b.Nil() {
					out[i] = schemaFromVal(sc, path, b)
				}
			}
			return out
		}
		counts := nofCounts(n)
		only := func(at ...int) bool {
			for i, ok := range counts {
				in := false
				for _, a := range at {
					in = in || a == i
				}
				if ok != in {
					return false
				}
			}
			return true
		}
		k := len(n.cs)
		all := make([]int, k+1)
		for i := range all {
			all[i] = i
		}
		switch {
		case only(all...):
		case only(all[1:]...):
			extra = schemaKeyword(out, extra, "anyOf", branches())
		case only(1):
			extra = schemaKeyword(out, extra, "oneOf", branches())
		case only(0):
			if 1 == k {
				nots = append(nots, branches()[0])
			} else {
				nots = append(nots, map[string]any{"anyOf": branches()})
			}
		case only(k):
			extra = append(extra, branches()...)
		case only():
			extra = append(extra, false)
		default:
			sc.lose(path, "nof",
				"JSON Schema counts its branches only as anyOf, oneOf, allOf and not, "+
					"so this count is DROPPED and the schema admits values the model refuses")
		}
	}

	for _, w := range c.whens {
		extra = schemaWhen(sc, path, out, extra, w)
	}

	for _, k := range c.contains {
		extra = schemaContains(sc, path, out, extra, k, bag)
	}

	for _, r := range c.rests {
		extra = schemaRest(sc, path, extra, r, bag)
	}

	for _, m := range c.musts {
		extra = append(extra, schemaFromVal(sc, path, m.v))
	}

	if 1 == len(nots) {
		out["not"] = nots[0]
	} else if 1 < len(nots) {
		for _, n := range nots {
			extra = append(extra, map[string]any{"not": n})
		}
	}
	if 0 < len(extra) {
		out["allOf"] = extra
	}

	if c.nonEmpty && !c.emptyOk && !schemaAtLeastOne(out["minLength"]) {
		out["minLength"] = 1
	}
	if c.pathKind {
		schemaLoseTextKind(sc, path, "path")
	}

	if c.uniq {
		out["uniqueItems"] = true
	}

	for _, key := range c.uniqBy {
		sc.lose(path, "unique("+key+")",
			"JSON Schema has no uniqueness-by-property keyword; uniqueItems "+
				"compares whole items, so this constraint is DROPPED and the "+
				"schema admits records sharing a `"+key+"`")
	}

	if 0 < len(c.musts) {
		sc.lose(path, "must",
			"JSON Schema has no keyword for a check's message, so the check "+
				"crosses as allOf of its trial schema and its message is DROPPED")
	}

	return out
}

// schemaKeyword sets a keyword a schema object has once; a second goes
// under allOf.
// schemaContains writes a member count as contains, with its endpoints
// as minContains and maxContains; JSON Schema counts an array's items
// only.
func schemaContains(sc *schemaCtx, path []string, out map[string]any, extra []any,
	k constraintContains, bag string) []any {
	if "map" == bag {
		sc.lose(path, "contains",
			"JSON Schema counts only the items of an array, so a count of a "+
				"map's members is DROPPED and the schema admits maps the model refuses")
		return extra
	}
	if "" == bag {
		sc.lose(path, "contains",
			"JSON Schema applies contains to an array only and passes any other "+
				"value, where the model refuses a scalar and counts a map's members")
	}
	if 0 < len(k.count.neqs)+len(k.count.mults) {
		sc.lose(path, "contains",
			"JSON Schema bounds a count of matching items only above and below, "+
				"so an excluded count or a divisor is DROPPED")
	}
	part := map[string]any{"contains": false}
	if !k.c.Nil() {
		part["contains"] = schemaFromVal(sc, path, k.c)
	}
	if lo, _ := schemaCountEndpoint(k.count.lo, true); 0 != lo.Cmp(big.NewInt(1)) {
		part["minContains"] = schemaCountJSON(lo)
	}
	if hi, ok := schemaCountEndpoint(k.count.hi, false); ok {
		part["maxContains"] = schemaCountJSON(hi)
	}
	if _, has := out["contains"]; has {
		return append(extra, part)
	}
	for key, v := range part {
		out[key] = v
	}
	return extra
}

var schemaIndexName = regexp.MustCompile(`^(0|[1-9][0-9]*)$`)

const schemaCoverLost = "JSON Schema evaluates a member only by its name, a pattern of " +
	"its name, its index in a prefix or its match of contains, so a check whose " +
	"cover reaches past these is DROPPED and the schema admits members the model refuses"

// schemaRest writes rest() as an allOf member whose own keywords
// evaluate what its covers do, so its unevaluated keyword sees those and
// no more. A condition rides `not: {not: …}`, which keeps its own
// annotations out.
func schemaRest(sc *schemaCtx, path []string, extra []any, r constraintRest, bag string) []any {
	kinds := []string{bag}
	if "" == bag {
		kinds = []string{"map", "list"}
	}
	part := map[string]any{}
	var branches []any
	for _, cv := range r.covers {
		c := cv.(*MapVal)
		kw := map[string]any{}
		for _, kind := range kinds {
			if !schemaCover(sc, path, c, kind, kw) {
				sc.lose(path, "rest", schemaCoverLost)
				return extra
			}
		}
		var cond any = map[string]any{}
		if v, ok := c.peg["if"]; ok {
			cond = false
			if !v.Nil() {
				cond = schemaFromVal(sc, path, v)
			}
		}
		m, isMap := cond.(map[string]any)
		always := true == cond || (isMap && 0 == len(m))
		if false == cond || 0 == len(kw) || (always && schemaMergeCover(part, kw)) {
			continue
		}
		if !always {
			kw["not"] = map[string]any{"not": cond}
		}
		branches = append(branches, kw)
	}
	if 0 < len(branches) {
		part["anyOf"] = append(branches, true)
	}
	var t any = false
	if !r.t.Nil() {
		t = schemaFromVal(sc, path, r.t)
	}
	for _, kind := range kinds {
		if "map" == kind {
			part["unevaluatedProperties"] = t
		} else {
			part["unevaluatedItems"] = t
		}
	}
	return append(extra, part)
}

// schemaCover sets the keywords that evaluate what one cover does in a
// container of this kind; false where none can.
func schemaCover(sc *schemaCtx, path []string, c *MapVal, kind string, kw map[string]any) bool {
	all := func() {
		if "map" == kind {
			kw["additionalProperties"] = true
		} else {
			kw["items"] = true
		}
	}
	if m, ok := c.peg["members"]; ok && !m.Nil() {
		switch {
		case isTop(m):
			all()
		case "map" == kind:
			return false
		default:
			kw["contains"] = schemaFromVal(sc, path, m)
			kw["minContains"] = 0
		}
	}
	k, ok := c.peg["keys"]
	if !ok || k.Nil() {
		return true
	}
	if isTop(k) {
		all()
		return true
	}
	terms := []Val{k}
	if d, ok := k.(*DisjunctVal); ok {
		terms = d.peg
	}
	tests := make([]schemaArmTest, len(terms))
	for i, t := range terms {
		if tests[i] = schemaArmTestOf(sc, path, t); !tests[i].isName && !tests[i].isRe {
			return false
		}
	}
	if "map" == kind {
		for _, t := range tests {
			key, name := "properties", t.name
			if t.isRe {
				key, name = "patternProperties", t.re
			}
			named, _ := kw[key].(map[string]any)
			if nil == named {
				named = map[string]any{}
				kw[key] = named
			}
			named[name] = true
		}
		return true
	}
	// A list member's key is its index, so only "0" to "n-1" is a prefix.
	at := map[int]bool{}
	for _, t := range tests {
		if t.isRe {
			return false
		}
		if schemaIndexName.MatchString(t.name) {
			n, err := strconv.Atoi(t.name)
			if nil != err {
				return false
			}
			at[n] = true
		}
	}
	prefix := make([]any, len(at))
	for i := range prefix {
		if !at[i] {
			return false
		}
		prefix[i] = true
	}
	if 0 < len(prefix) {
		kw["prefixItems"] = prefix
	}
	return true
}

// schemaMergeCover joins one unconditional cover to the member's own
// keywords, but for a second contains, which takes a branch of its own.
func schemaMergeCover(part, kw map[string]any) bool {
	if _, has := kw["contains"]; has {
		if _, had := part["contains"]; had {
			return false
		}
	}
	for k, v := range kw {
		switch k {
		case "properties", "patternProperties":
			named, _ := part[k].(map[string]any)
			if nil == named {
				named = map[string]any{}
				part[k] = named
			}
			for n, b := range v.(map[string]any) {
				named[n] = b
			}
		case "prefixItems":
			if old, _ := part[k].([]any); len(old) < len(v.([]any)) {
				part[k] = v
			}
		default:
			part[k] = v
		}
	}
	return true
}

// schemaWhen writes a conditional on one key's presence as a dependent
// keyword, and one whose branch only asks for keys as dependentRequired.
func schemaWhen(sc *schemaCtx, path []string, out map[string]any, extra []any,
	w constraintWhen) []any {
	arm := func(b Val) any {
		if b.Nil() {
			return false
		}
		return schemaFromVal(sc, path, b)
	}
	if key := presentKeys(w.c); 1 == len(key) && nil == w.e {
		dep, val := "dependentSchemas", any(nil)
		if names := presentKeys(w.t); nil != names {
			dep, val = "dependentRequired", names
		} else {
			val = arm(w.t)
		}
		held, _ := out[dep].(map[string]any)
		if _, has := held[key[0]]; has {
			return append(extra, map[string]any{dep: map[string]any{key[0]: val}})
		}
		if nil == held {
			held = map[string]any{}
			out[dep] = held
		}
		held[key[0]] = val
		return extra
	}
	if isTop(w.t) && nil == w.e {
		return extra
	}
	cond := map[string]any{"if": arm(w.c)}
	if !isTop(w.t) {
		cond["then"] = arm(w.t)
	}
	if nil != w.e {
		cond["else"] = arm(w.e)
	}
	if _, has := out["if"]; has {
		return append(extra, cond)
	}
	for k, v := range cond {
		out[k] = v
	}
	return extra
}

// presentKeys is the keys of a map that holds each of them as `any`, and
// nothing else.
func presentKeys(v Val) []string {
	m, ok := v.(*MapVal)
	if !ok || nil != m.spread || m.closed || 0 == len(m.keys) {
		return nil
	}
	keys := append([]string{}, m.keys...)
	sort.Strings(keys)
	for _, k := range keys {
		if !isTop(m.peg[k]) || m.isOptional(k) {
			return nil
		}
	}
	return keys
}

func schemaKeyword(out map[string]any, extra []any, key string, val any) []any {
	if _, has := out[key]; !has {
		out[key] = val
		return extra
	}
	return append(extra, map[string]any{key: val})
}

var schemaDeprecationText = []string{"msg", "use", "since"}

// schemaFromVal is a schema object, or false where a value admits nothing.
// A use read from a $dynamicRef keeps its $ref until schemaDynamicRefs knows
// the definitions' anchors. A fragment that is no anchor never
// asked the dynamic scope, nor did a use whose schema is written in place.
func schemaFromVal(sc *schemaCtx, path []string, v Val) any {
	out := schemaFromValRef(sc, path, v)
	m, ok := out.(map[string]any)
	text, has := m["$dynamicRef"].(string)
	if !ok || !has {
		return out
	}
	name := ""
	if hash := strings.Index(text, "#"); -1 != hash {
		name = text[hash+1:]
	}
	if "" == name || strings.HasPrefix(name, "/") || nil == m["$ref"] {
		delete(m, "$dynamicRef")
	} else {
		m["$dynamicRef"] = "#" + name
	}
	return out
}

func schemaFromValRef(sc *schemaCtx, path []string, v Val) any {
	if f, ok := v.(*FuncVal); ok && f.arrives {
		return schemaSealedOut(sc, path, f.peg[0])
	}
	if nil != v && nil != v.throughRec() {
		sc.loseRead(path, v.throughRec())
	}
	if nil == v || nil == v.viaRec() {
		return schemaWithRiders(schemaFromValInner(sc, path, v), v)
	}
	defs := []*schemaDef{}
	for _, key := range v.viaRec() {
		defs = append(defs, schemaDefOf(sc, []string{key}, nil))
	}
	own := schemaPlainOf(sc, path, v)
	for _, def := range defs {
		if own.text == schemaPlainOf(sc, def.path, def.value).text {
			return schemaRefTo(sc, def.target, nil)
		}
	}
	out := own.schema
	if !sc.scratch {
		out = schemaWithRiders(schemaFromValInner(sc, path, v), v)
	}
	defs = slices.DeleteFunc(defs, func(def *schemaDef) bool { return outgrown(def.value, v) })
	if 0 == len(defs) {
		return out
	}
	return schemaBeside(sc, defs, out)
}

// outgrown reports whether a use adds a key to what a bare close() in its name's body seals, which the
// definition then refuses.
func outgrown(def, use Val) bool {
	switch d := def.(type) {
	case *MapVal:
		if u, ok := use.(*MapVal); ok {
			return slices.ContainsFunc(u.keys, func(k string) bool {
				held := d.peg[k]
				// A sealed map's spread admits no key its body lacks, where a sealed list's admits a further element.
				if nil == held && !d.dirSealed {
					held = d.spread
				}
				return outgrownAt(held, u.peg[k], d.dirSealed)
			})
		}
	case *ListVal:
		if u, ok := use.(*ListVal); ok {
			for i, e := range u.peg {
				held := d.spread
				if i < len(d.peg) {
					held = d.peg[i]
				}
				if outgrownAt(held, e, d.dirSealed) {
					return true
				}
			}
			return false
		}
	case *SealVal:
		return false
	}
	return sealsBare(def)
}

func outgrownAt(held, use Val, sealed bool) bool {
	if nil == held {
		return sealed
	}
	return outgrown(held, use)
}

// unsealed is a name in a waiting meet without its bare close(), which seals the meet and no term of it.
func unsealed(v Val) Val {
	held := v
	switch r := v.(type) {
	case *RefVal:
		held = r.expansion
	case *MapVal, *ListVal, *DisjunctVal, *PrefVal:
	default:
		return v
	}
	if !sealsBare(held) {
		return v
	}
	out := clonePath(held, cp(held.vpath()))
	switch b := out.(type) {
	case *MapVal:
		b.closed, b.dirSealed = b.closed && !b.dirSealed, false
		for _, k := range b.keys {
			b.peg[k] = unsealed(b.peg[k])
		}
	case *ListVal:
		b.closed, b.dirSealed = b.closed && !b.dirSealed, false
		unsealAll(b.peg)
	case *ConjunctVal:
		unsealAll(b.peg)
	case *DisjunctVal:
		unsealAll(b.peg)
	case *PrefVal:
		b.peg = unsealed(b.peg)
	}
	return out
}

func unsealAll(vs []Val) {
	for i, v := range vs {
		vs[i] = unsealed(v)
	}
}

func sealsBare(v Val) bool {
	found := false
	seen := map[Val]bool{}
	var visit func(Val) bool
	visit = func(t Val) bool {
		found = found || sealish(t)
		if rv, ok := t.(*RefVal); ok {
			walkVals(rv.expansion, visit, seen)
		}
		return !found
	}
	walkVals(v, visit, seen)
	return found
}

// schemaPlainOf is a value's schema as a scratch walk writes it, short of
// its own $ref: the same wherever it sits, so written once, or nested
// copies cost exponential time.
func schemaPlainOf(sc *schemaCtx, path []string, v Val) *schemaPlain {
	plain, ok := sc.refs.plain[v]
	if !ok {
		scratch := &schemaCtx{refs: sc.refs, scratch: true}
		schema := schemaWithRiders(schemaFromValInner(scratch, path, v), v)
		plain = &schemaPlain{schema: schema, text: schemaText(schema)}
		sc.refs.plain[v] = plain
	}
	return plain
}

// schemaBeside: a copy of an alias the meet has narrowed is the alias's
// $ref beside the keywords the copy says otherwise, exact as $ref with
// siblings reads, and its type beside a kind's keyword, which the import
// would read as a kind split. The alias it says least beside is written.
func schemaBeside(sc *schemaCtx, defs []*schemaDef, out any) any {
	obj, _ := out.(map[string]any)
	differ := func(def *schemaDef) []string {
		plain, _ := schemaPlainOf(sc, def.path, def.value).schema.(map[string]any)
		differs := func(k string) bool {
			px, has := plain[k]
			return !has || schemaText(obj[k]) != schemaText(px)
		}
		scoped := false
		read := map[string]bool{}
		for k := range obj {
			scoped = scoped || differs(k) && schemaKindScoped(k)
			for _, g := range schemaTogether {
				if differs(k) && slices.Contains(g, k) {
					for _, r := range g {
						read[r] = true
					}
				}
			}
		}
		keys := []string{}
		for k := range obj {
			if differs(k) || read[k] || "type" == k && scoped {
				keys = append(keys, k)
			}
		}
		return keys
	}
	best := defs[0]
	for _, def := range defs[1:] {
		if len(differ(def)) < len(differ(best)) {
			best = def
		}
	}
	res := map[string]any{}
	for _, k := range differ(best) {
		res[k] = obj[k]
	}
	for k, x := range schemaRefTo(sc, best.target, nil).(map[string]any) {
		res[k] = x
	}
	return res
}

// schemaHeldBeside writes a constraint held beside a bag, a kind or a
// path value into that schema; one carrying riders keeps them on an allOf
// member of its own, where they annotate what it asserts, as the import
// read them.
func schemaHeldBeside(sc *schemaCtx, path []string, out map[string]any, con *ConstraintVal,
	counted string) map[string]any {
	own := schemaFromConstraint(sc, path, con, counted)
	if nil == con.deprecRec() && nil == con.metaRec() {
		for k, val := range own {
			out[k] = val
		}
		return out
	}
	prior, _ := out["allOf"].([]any)
	out["allOf"] = append(append([]any{}, prior...), schemaWithRiders(own, con))
	return out
}

func schemaWithRiders(out any, v Val) any {
	if obj, ok := out.(map[string]any); ok && nil != v &&
		(nil != v.deprecRec() || nil != v.metaRec()) {
		schemaAnnotate(obj, v)
	}
	return out
}

// schemaText is a schema as one comparable text, its keys in order.
func schemaText(v any) string {
	b, _ := json.Marshal(v)
	return string(b)
}

// schemaSealedWithin is whether a recursion's definition holds a seal outside its templates: a copy() or an open() of it
// is a definition of its own.
func schemaSealedWithin(root, v Val, seen map[string]bool) bool {
	kids := arms(v)
	switch n := v.(type) {
	case *RecurseVal:
		at := strings.Join(n.target, "\x00")
		if seen[at] {
			return false
		}
		seen[at] = true
		return schemaSealedWithin(root, walkTarget(root, n.target), seen)
	case *MapVal:
		for _, k := range n.keys {
			kids = append(kids, n.peg[k])
		}
	case *ListVal:
		kids = n.peg
	}
	return sealsOn(v).closed || slices.ContainsFunc(kids, func(kid Val) bool { return schemaSealedWithin(root, kid, seen) })
}

// schemaDefOf is the definition a reference names, by the path it reaches
// from the root, through a rider or into the map term of a meet as a
// recursion's walk does: an alias by its name, as the importer spelled
// the $defs key it came from, and any other target by its path. A name
// another target took gains a number.
func schemaDefOf(sc *schemaCtx, target []string, rec *RecurseVal) *schemaDef {
	refs := sc.refs
	key := strings.Join(target, "\x00")
	own := nil != rec && 0 < len(rec.calls) && schemaSealedWithin(refs.root, rec, map[string]bool{})
	if own {
		key = rec.key()
	}
	if def, ok := refs.defs[key]; ok {
		return def
	}
	value := walkTarget(refs.root, target)
	if nil == value {
		return nil
	}
	if own {
		value = rec.underCalls(instanceClone(value, cp(value.vpath())))
	}
	path := make([]string, len(target))
	for i, seg := range target {
		path[i] = aliasPathSegment(seg)
	}
	base := strings.Join(path, ".")
	if declared := identTexts(value, "defs"); 1 == len(declared) {
		base = declared[0]
	} else if 1 == len(target) && aliasNameRe.MatchString(path[0]) {
		base = schemaDefName(path[0][1:])
	}
	if own {
		base += "_" + strings.Join(rec.calls, "_")
	}
	name := base
	for i := 2; refs.names[name]; i++ {
		name = base + "_" + itoa(i)
	}
	refs.names[name] = true
	def := &schemaDef{name: name, base: base, target: target, path: path, value: value}
	refs.defs[key] = def
	return def
}

var schemaDefNameRe = regexp.MustCompile(`^d_((?:[A-Za-z0-9]|_[0-9a-f]+_)+)$`)
var schemaDefCharRe = regexp.MustCompile(`_([0-9a-f]+)_`)

// schemaDefName: the importer names the alias of #/$defs/k d_ and k, each
// character outside [A-Za-z0-9] as its code point between underscores;
// that is read back to k, and any other alias name is its own.
func schemaDefName(alias string) string {
	m := schemaDefNameRe.FindStringSubmatch(alias)
	if nil == m {
		return alias
	}
	return schemaDefCharRe.ReplaceAllStringFunc(m[1], func(code string) string {
		n, _ := strconv.ParseInt(code[1:len(code)-1], 16, 32)
		return string(rune(n))
	})
}

// schemaDefRef is a definition's $ref: a JSON pointer, its tokens
// escaped, then written as a URI fragment.
func schemaDefRef(def *schemaDef) string {
	token := strings.ReplaceAll(strings.ReplaceAll(def.name, "~", "~0"), "/", "~1")
	out := "#/$defs/"
	for _, b := range []byte(token) {
		if b < 128 && strings.IndexByte(
			"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~!$&'()*+,;=:@/?", b) >= 0 {
			out += string(rune(b))
		} else {
			out += fmt.Sprintf("%%%02X", b)
		}
	}
	return out
}

// schemaRefTo is a reference's $ref, its definition written out the
// first time a walk that is not scratch uses it; nil where it reaches
// nothing.
func schemaRefTo(sc *schemaCtx, target []string, rec *RecurseVal) any {
	def := schemaDefOf(sc, target, rec)
	if nil == def {
		return nil
	}
	inside := sc.refs.inside
	if !sc.scratch && 0 < len(inside) {
		inside[len(inside)-1].refers = true
	}
	if !sc.scratch && !def.used {
		def.used = true
		sc.refs.inside = append(inside, def)
		def.schema = schemaFromVal(sc, def.path, def.value)
		sc.refs.inside = inside
	}
	return map[string]any{"$ref": schemaDefRef(def)}
}

// schemaWithDefs: the definitions the schema uses go under $defs, but one
// that says what the whole schema says is #, an alias's losses the
// schema's. A loss reached twice, through a definition and in place, is
// one loss.
func schemaWithDefs(sc *schemaCtx, schema map[string]any, body any) []SchemaLoss {
	used := []*schemaDef{}
	for _, d := range sc.refs.defs {
		if d.used {
			used = append(used, d)
		}
	}
	sort.Slice(used, func(i, j int) bool { return used[i].name < used[j].name })
	schemaUnclone(schema, body, used)
	used = slices.DeleteFunc(used, func(d *schemaDef) bool { return !d.used })
	whole := schemaText(body)
	to := map[string]string{}
	gone := []string{}
	folded, rest := []*schemaDef{}, []*schemaDef{}
	for _, d := range used {
		if schemaText(d.schema) == whole {
			folded = append(folded, d)
			to[schemaDefRef(d)] = "#"
			if 0 < len(d.path) && aliasNameRe.MatchString(d.path[0]) {
				gone = append(gone, schemaPathText(d.path))
			}
		} else {
			rest = append(rest, d)
		}
	}
	schemaIdentify(schema, folded, rest)
	kept := map[string]any{}
	for _, d := range rest {
		kept[d.name] = d.schema
	}
	if 0 < len(kept) {
		schema["$defs"] = kept
	}
	schemaRelink(schema, to)
	schemaDynamicRefs(schema, rest)
	seen := map[string]bool{}
	lossy := []SchemaLoss{}
	for _, l := range sc.lossy {
		key := l.Path + "\x00" + l.Construct + "\x00" + l.Reason
		under := false
		for _, g := range gone {
			under = under || l.Path == g || strings.HasPrefix(l.Path, g+".")
		}
		if !seen[key] && !under {
			seen[key] = true
			lossy = append(lossy, l)
		}
	}
	return lossy
}

// schemaIdentify writes a definition's identity on it, and a folded
// one's on the schema. An identifier a $ref inside would
// resolve against is not written, nor is an anchor its resource already
// holds, nor a key the declarations gave several values.
func schemaIdentify(schema map[string]any, folded, kept []*schemaDef) {
	one := func(defs []*schemaDef, key string) (string, bool) {
		all := []string{}
		for _, d := range defs {
			for _, v := range identTexts(d.value, key) {
				if !slices.Contains(all, v) {
					all = append(all, v)
				}
			}
		}
		if 1 == len(all) {
			return all[0], true
		}
		return "", false
	}
	write := func(out map[string]any, keyword, value string, has bool) {
		if has {
			out[keyword] = value
		}
	}

	id, hasID := one(folded, "id")
	top, hasTop := one(folded, "anchor")
	topDynamic, hasTopDynamic := one(folded, "dynamicAnchor")
	write(schema, "$id", id, hasID)
	write(schema, "$anchor", top, hasTop)
	write(schema, "$dynamicAnchor", topDynamic, hasTopDynamic)
	schemaDeclared(folded, schema)

	// An anchor and a dynamic anchor share one namespace in a resource.
	anchors := map[string]bool{}
	if hasTop {
		anchors[top] = true
	}
	if hasTopDynamic {
		anchors[topDynamic] = true
	}
	for _, d := range kept {
		id, hasID := "", false
		if !d.refers {
			id, hasID = one([]*schemaDef{d}, "id")
		}
		own := map[string]bool{}
		named := func(key string) (string, bool) {
			name, has := one([]*schemaDef{d}, key)
			if !has || (!hasID && anchors[name] && !own[name]) {
				return "", false
			}
			own[name] = true
			return name, true
		}
		anchor, hasAnchor := named("anchor")
		dynamic, hasDynamic := named("dynamicAnchor")
		if !hasID {
			for a := range own {
				anchors[a] = true
			}
		}
		if hasID || 0 < len(own) || schemaHasOtherKeys(d.value) {
			out, ok := d.schema.(map[string]any)
			if !ok {
				out = map[string]any{"not": map[string]any{}}
			}
			write(out, "$id", id, hasID)
			write(out, "$anchor", anchor, hasAnchor)
			write(out, "$dynamicAnchor", dynamic, hasDynamic)
			schemaDeclared([]*schemaDef{d}, out)
			d.schema = out
		}
	}
}

var schemaIdentityKeys = map[string]bool{"id": true, "anchor": true, "dynamicAnchor": true, "defs": true}

// identTexts is the text a declaration's record holds under one key, which
// is all the exporter reads an identity from.
func identTexts(v Val, key string) []string {
	out := []string{}
	for _, t := range v.identRec()[key] {
		if sv, ok := t.(*ScalarVal); ok {
			if s, ok := sv.peg.(string); ok {
				out = append(out, s)
			}
		}
	}
	return out
}

// schemaHasOtherKeys is whether a declaration's record holds a key beyond
// its identity, or an identity key holding something other than text.
func schemaHasOtherKeys(v Val) bool {
	for k, vs := range v.identRec() {
		if !schemaIdentityKeys[k] || len(identTexts(v, k)) < len(vs) {
			return true
		}
	}
	return false
}

// schemaDeclared writes the keys of the definitions' records beyond their
// identity on the schema they are written as, each a keyword of its own
// name, unless it names a JSON Schema keyword, the schema writes
// it already or the declarations gave it several values.
func schemaDeclared(defs []*schemaDef, out map[string]any) {
	recs := []map[string][]Val{}
	for _, d := range defs {
		recs = append(recs, d.value.identRec())
	}
	rec := unionRiders(valCanon, recs...)
	keys := make([]string, 0, len(rec))
	for k := range rec {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	for _, k := range keys {
		if _, has := out[k]; !schemaIdentityKeys[k] && !schemaKeywords[k] && 1 == len(rec[k]) && !has {
			json, _ := schemaGenerated(rec[k][0])
			out[k] = json
		}
	}
}

// schemaUnclone makes the declarations of one schema read in several
// dynamic scopes one definition where their schemas agree, the $refs of
// their uses included, so the scopes read the same there.
func schemaUnclone(schema map[string]any, body any, used []*schemaDef) {
	// Clones share the $defs key a clone's identity names.
	twins := func(u, d *schemaDef) bool {
		return u != d && u.used && u.base == d.base && u.name < d.name &&
			(slices.Contains(identTexts(u.value, "defs"), d.base) ||
				slices.Contains(identTexts(d.value, "defs"), d.base))
	}
	drop := func(d, into *schemaDef) {
		d.used = false
		to := map[string]string{schemaDefRef(d): schemaDefRef(into)}
		schemaRelink(schema, to)
		schemaRelink(body, to)
		for _, u := range used {
			if u.used {
				schemaRelink(u.schema, to)
			}
		}
	}
	for again := true; again; {
		again = false
		for _, d := range used {
			if !d.used {
				continue
			}
			for _, u := range used {
				if twins(u, d) && schemaText(u.schema) == schemaText(d.schema) {
					drop(d, u)
					again = true
					break
				}
			}
		}
	}
}

// schemaDynamicRefs writes a use read from a $dynamicRef as one where its
// anchor names, in the export, the schema its $ref reached, in the
// resource of the schema, so the dynamic scope reads it as the import did;
// otherwise its $ref stands.
func schemaDynamicRefs(schema map[string]any, kept []*schemaDef) {
	at := map[string]any{"#": schema}
	for _, d := range kept {
		at[schemaDefRef(d)] = d.schema
	}
	names := func(ref, name string) bool {
		s, ok := at[ref].(map[string]any)
		_, hasID := s["$id"]
		return ok && ("#" == ref || !hasID) && (name == s["$dynamicAnchor"] || name == s["$anchor"])
	}
	schemaEach(schema, func(t map[string]any) {
		text, isDynamic := t["$dynamicRef"].(string)
		ref, isRef := t["$ref"].(string)
		if isDynamic && isRef {
			if names(ref, text[1:]) {
				delete(t, "$ref")
			} else {
				delete(t, "$dynamicRef")
			}
		}
	})
}

// schemaRelink points every $ref a folded definition had at the schema
// itself.
func schemaRelink(v any, to map[string]string) {
	schemaEach(v, func(t map[string]any) {
		if s, ok := t["$ref"].(string); ok && "" != to[s] {
			t["$ref"] = to[s]
		}
	})
}

// schemaEach visits a schema the export writes and each schema inside it,
// by the keywords that hold one, so a walk over schemas never reads a
// value as one.
func schemaEach(v any, fn func(map[string]any)) {
	m, ok := v.(map[string]any)
	if !ok {
		return
	}
	fn(m)
	for _, k := range []string{"items", "additionalProperties", "unevaluatedProperties",
		"unevaluatedItems", "contains", "propertyNames", "if", "then", "else", "not",
		"contentSchema"} {
		schemaEach(m[k], fn)
	}
	for _, k := range []string{"prefixItems", "allOf", "anyOf", "oneOf"} {
		list, _ := m[k].([]any)
		for _, s := range list {
			schemaEach(s, fn)
		}
	}
	for _, k := range []string{"properties", "patternProperties", "$defs", "dependentSchemas"} {
		named, _ := m[k].(map[string]any)
		for _, s := range named {
			schemaEach(s, fn)
		}
	}
}

// schemaMetaKeyword is the record keys JSON Schema reads, each as its
// keyword and the kind of value that keyword holds. A record is open:
// these are the exporter's conventions, and any other key is
// written under its own name.
var schemaMetaKeyword = map[string][2]string{
	"title": {"title", "string"}, "description": {"description", "string"},
	"comment": {"$comment", "string"}, "default": {"default", "data"},
	"examples": {"examples", "list"}, "readOnly": {"readOnly", "boolean"},
	"writeOnly": {"writeOnly", "boolean"}, "format": {"format", "string"},
	"contentEncoding":  {"contentEncoding", "string"},
	"contentMediaType": {"contentMediaType", "string"},
	"contentSchema":    {"contentSchema", "data"}, "dynamicRef": {"$dynamicRef", "string"},
}

// schemaKeywords are the JSON Schema keywords: a record key that names one
// is not written, since its meaning there would be JSON Schema's.
var schemaKeywords = map[string]bool{}

func init() {
	for _, k := range []string{
		"$schema", "$id", "$ref", "$anchor", "$dynamicRef", "$dynamicAnchor", "$vocabulary",
		"$comment", "$defs", "allOf", "anyOf", "oneOf", "not", "if", "then", "else",
		"dependentSchemas", "prefixItems", "items", "contains", "properties",
		"patternProperties", "additionalProperties", "propertyNames", "unevaluatedItems",
		"unevaluatedProperties", "type", "enum", "const", "multipleOf", "maximum",
		"exclusiveMaximum", "minimum", "exclusiveMinimum", "maxLength", "minLength",
		"pattern", "maxItems", "minItems", "uniqueItems", "maxContains", "minContains",
		"maxProperties", "minProperties", "required", "dependentRequired", "title",
		"description", "default", "deprecated", "readOnly", "writeOnly", "examples",
		"format", "contentEncoding", "contentMediaType", "contentSchema",
	} {
		schemaKeywords[k] = true
	}
}

// schemaAnnotate writes a value's riders as annotations: the first record
// inline and any other in an allOf of annotation-only subschemas, and a
// deprecation record as `deprecated`, its fields under x-aontu-deprecate.
func schemaAnnotate(obj map[string]any, v Val) {
	if dep := v.deprecRec(); nil != dep {
		obj["deprecated"] = true
		rec := map[string]any{}
		for _, k := range schemaDeprecationText {
			vs, ok := dep[k]
			if !ok {
				continue
			}
			if 1 == len(vs) {
				rec[k] = vs[0]
				continue
			}
			list := make([]any, len(vs))
			for i := range vs {
				list[i] = vs[i]
			}
			rec[k] = list
		}
		if 0 < len(rec) {
			obj["x-aontu-deprecate"] = rec
		}
	}
	extra := []any{}
	for _, layer := range riderLayers(v.metaRec()) {
		part := map[string]any{}
		keys := make([]string, 0, len(layer))
		for k := range layer {
			keys = append(keys, k)
		}
		sort.Strings(keys)
		for _, k := range keys {
			json, _ := schemaGenerated(layer[k])
			known, isKnown := schemaMetaKeyword[k]
			// The record is anyone's, so what JSON Schema does not read in it
			// is not written, and is no loss.
			if isKnown && !schemaFitsKind(known[1], json) {
				continue
			}
			// A $dynamicRef is no annotation: schemaFromVal reads the first
			// beside the $ref it rides, and the meet the others reached is
			// written already.
			if "dynamicRef" == k {
				if _, has := obj["$dynamicRef"]; !has {
					obj["$dynamicRef"] = json
				}
				continue
			}
			// A format the constraint asserts is written already.
			if s, ok := json.(string); ok && "format" == k && schemaWritesFormat(obj, s) {
				continue
			}
			switch {
			case isKnown:
				part[known[0]] = json
			case !schemaKeywords[k]:
				part[k] = json
			}
		}
		free := true
		for k := range part {
			if _, has := obj[k]; has {
				free = false
			}
		}
		if 0 == len(extra) && free {
			for k, pv := range part {
				obj[k] = pv
			}
		} else if 0 < len(part) {
			extra = append(extra, part)
		}
	}
	if 0 < len(extra) {
		all, _ := obj["allOf"].([]any)
		obj["allOf"] = append(append([]any{}, all...), extra...)
	}
}

// schemaFitsKind is whether a record value is JSON of the kind a keyword
// holds.
func schemaFitsKind(kind string, json any) bool {
	switch kind {
	case "string":
		_, ok := json.(string)
		return ok
	case "boolean":
		_, ok := json.(bool)
		return ok
	case "list":
		_, ok := json.([]any)
		return ok
	}
	return true
}

// schemaWritesFormat is whether obj writes the format name, inline or as
// an allOf member of its own.
func schemaWritesFormat(obj map[string]any, name string) bool {
	if f, ok := obj["format"].(string); ok && f == name {
		return true
	}
	all, _ := obj["allOf"].([]any)
	for _, x := range all {
		if m, ok := x.(map[string]any); ok && 1 == len(m) && name == m["format"] {
			return true
		}
	}
	return false
}

// schemaKindResidue is a kind beside a constraint the meet holds until an
// instance arrives (boolean & nof(...), map & len(min(1))), read as one
// schema object.
func schemaKindResidue(cj *ConjunctVal) (Val, *ConstraintVal, string, bool) {
	var kind Val
	var con *ConstraintVal
	counted := ""
	for _, t := range cj.peg {
		switch k := t.(type) {
		case *ScalarKindVal:
			kind = k
		case *MapKindVal:
			kind, counted = k, "map"
		case *ListKindVal:
			kind, counted = k, "list"
		case *ConstraintVal:
			con = k
		}
	}
	return kind, con, counted, 2 == len(cj.peg) && nil != kind && nil != con
}

func schemaFromValInner(sc *schemaCtx, path []string, v Val) any {
	if nil == v { //coverage:ignore a bag never holds a nil child
		// Defensive. Every caller walks a bag's own children, and a bag
		// holds Vals; the guard is here so a degenerate parse cannot
		// panic a verb whose whole job is to describe a document.
		return map[string]any{}
	}

	if nil != v.genRec() {
		sc.lose(path, "gen", schemaGenLost)
	}

	switch t := v.(type) {
	case *PrefVal:
		// A bare `*x` admits every value of x's kind and prefers x,
		// so const: x would refuse what the model admits.
		if sv, ok := t.peg.(*ScalarVal); ok {
			inner := schemaKindOfLiteral(sc, path, sv)
			if nil == sv.heldBy {
				inner["default"] = scalarSchemaJSON(sv)
			} else if gen, ok := schemaGenerated(sv); ok {
				inner["default"] = gen
			}
			return inner
		}
		inner := schemaFromVal(sc, path, t.peg)
		if gen, ok := schemaGenerated(t.peg); ok {
			if obj, ok := inner.(map[string]any); ok {
				obj["default"] = gen
			}
		}
		return inner

	case *DisjunctVal:
		if alone, ok := schemaSettledAlone(t); ok {
			return schemaFromVal(sc, path, alone)
		}
		return schemaFromDisjunct(sc, path, t)

	case *ConstraintVal:
		// Arguments the constructor refused (neq(1, "a") spans domains)
		// leave a constraint that refuses every peer: it admits nothing.
		if "" != t.invalid {
			return false
		}
		return schemaFromConstraint(sc, path, t, "")

	case *ConjunctVal:
		if con, bag, ok := sizingResidue(t); ok {
			counted := "list"
			if _, isMap := bag.(*MapVal); isMap {
				counted = "map"
			}
			return schemaHeldBeside(sc, path, schemaFromVal(sc, path, bag).(map[string]any), con, counted)
		}
		if kind, con, counted, ok := schemaKindResidue(t); ok {
			return schemaHeldBeside(sc, path, schemaFromVal(sc, path, kind).(map[string]any), con, counted)
		}

	case *FuncVal:
		// A rider over a value the meet holds residual has not attached
		// yet; what it would attach rides the value's schema, as the
		// engine attaches it.
		if "meta" == t.name || "deprecate" == t.name {
			carrier := t.resolve(&Ctx{collect: true}, nil, append([]Val{top()}, t.peg[1:]...))
			if !carrier.Nil() {
				return schemaWithRiders(schemaFromVal(sc, path, t.peg[0]), carrier)
			}
		}

	// A reference the meet holds, in a template or at a recursion, is the
	// definition it names.
	case *RecurseVal:
		if nil != t.rel {
			break
		}
		if ref := schemaRefTo(sc, t.target, t); nil != ref {
			sc.loseRead(path, []string{strings.Join(t.target, "\x00")})
			return ref
		}

	case *RefVal:
		target := []string{}
		for _, p := range t.peg {
			if s, ok := p.(string); ok {
				target = append(target, s)
			}
		}
		if t.absolute && len(target) == len(t.peg) {
			if ref := schemaRefTo(sc, target, nil); nil != ref {
				sc.loseRead(path, []string{strings.Join(target, "\x00")})
				return ref
			}
		}

	case *ExpectVal:
		// The member a second map literal expects reads through to its constraint.
		return schemaFromVal(sc, path, t.peg)

	// A closed bag of values all the way down is the one value a `const` is.
	case *MapVal:
		if lit, ok := schemaLiteral(t); ok {
			return map[string]any{"type": "object", "const": lit}
		}
		return schemaFromMap(sc, path, t)

	case *ListVal:
		if lit, ok := schemaLiteral(t); ok {
			return map[string]any{"type": "array", "const": lit}
		}
		return schemaFromList(sc, path, t)

	case *MapKindVal:
		return map[string]any{"type": "object"}

	case *ListKindVal:
		return map[string]any{"type": "array"}

	case *ScalarKindVal:
		schemaLoseLeafKind(sc, path, t.kind)
		if KindPath == t.kind {
			schemaLoseTextKind(sc, path, "path")
		}
		if typed := typeOfKind(t.kind); nil != typed {
			return schemaTypedKind(sc, path, typed.name)
		}
		if jt, ok := kindType[t.kind]; ok {
			// `string` refuses "", and `string & empty()` does not.
			if KindString == t.kind && !t.emptyOk {
				return map[string]any{"type": jt, "minLength": 1}
			}
			return map[string]any{"type": jt}
		}
		// Defensive: kindType covers every kind a ScalarKindVal can
		// carry. An empty schema admits anything, which is the safe
		// direction if a kind is ever added and this table is not.
		return map[string]any{} //coverage:ignore every scalar kind has a JSON type

	case *ScalarVal:
		if KindNull == t.kind {
			return map[string]any{"type": "null"}
		}
		out := map[string]any{"type": scalarSchemaType(t), "const": scalarSchemaJSON(t)}
		if nil == t.heldBy {
			return out
		}
		// A residual a path value holds reads its spelling, so a count counts characters.
		return schemaHeldBeside(sc, path, out, t.heldBy, "string")

	case *NilVal:
		// A written nil is bottom and admits nothing; a minted one is a refusal nobody collected.
		if "literal_nil" == t.why {
			return false
		}
	}

	if isTop(v) {
		return map[string]any{}
	}

	// `empty()` admits exactly the strings, "" included.
	if _, ok := v.(*EmptyVal); ok {
		return map[string]any{"type": "string"}
	}

	if alone, ok := schemaSettledAlone(v); ok {
		return schemaFromVal(sc, path, alone)
	}

	// A meet still waiting is each of its terms at once, as allOf is.
	if cj, ok := v.(*ConjunctVal); ok {
		all := make([]any, 0, len(cj.peg))
		terms := make([]Val, len(cj.peg))
		for i, t := range cj.peg {
			terms[i] = unsealed(t)
		}
		if !slices.Equal(terms, cj.peg) {
			sc.lose(path, "close", schemaSealLost)
		}
		for _, t := range terms {
			all = append(all, schemaFromVal(sc, path, t))
		}
		return map[string]any{"allOf": all}
	}

	sc.lose(path, schemaResidueName(v), schemaNotYet)
	return map[string]any{}
}

// schemaSettledAlone is the value a value still waiting settles to where
// it reaches nothing outside itself, which means the same alone.
func schemaSettledAlone(v Val) (Val, bool) {
	if DONE == v.Dc() || !schemaIsolable(v, 0) {
		return nil, false
	}
	met, err := New().Unify(CanonRiders(v))
	return met, nil == err && DONE == met.Dc()
}

func schemaResidueName(v Val) string {
	switch t := v.(type) {
	case *NilVal:
		return "nil"
	case *RefVal:
		return "reference"
	case *FuncVal:
		return t.name
	}
	return "unresolved"
}

// schemaGenerated is the generated JSON of a value, or ok=false where it
// does not generate, as a map or list marked itself does not. A default
// and an enum member are VALUES in the schema: a shape there has none.
func schemaGenerated(v Val) (any, bool) {
	if _, _, bag := compatChildren(v); bag && (v.markedType() || v.markedHide()) {
		return nil, false
	}
	ctx := &Ctx{root: v, collect: true, plain: true}
	out, err := v.Gen(ctx)
	if nil != err || 0 < len(ctx.err) {
		return nil, false
	}
	return out, true
}

// schemaTypeFold: bare kinds fold to a type array; anything more keeps the anyOf.
// schemaKindScope is the keywords each JSON type's instances answer to;
// any other instance passes them, so a schema of one type's keywords
// constrains it alone.
var schemaNumberScope = []string{"minimum", "maximum", "exclusiveMinimum", "exclusiveMaximum",
	"multipleOf"}
var schemaKindScope = map[string][]string{
	"null": {}, "boolean": {}, "number": schemaNumberScope, "integer": schemaNumberScope,
	"string": {"minLength", "maxLength", "pattern", "format", "x-aontu-format", "contentEncoding",
		"contentMediaType", "contentSchema"},
	"object": {"properties", "required", "additionalProperties", "patternProperties",
		"propertyNames", "minProperties", "maxProperties", "dependentRequired",
		"dependentSchemas"},
	"array": {"prefixItems", "items", "minItems", "maxItems", "contains", "minContains",
		"maxContains", "uniqueItems"},
}

// schemaTogether: keywords that read one another, so one written beside a
// $ref brings the rest.
var schemaTogether = [][]string{
	{"properties", "patternProperties", "additionalProperties", "unevaluatedProperties"},
	{"prefixItems", "items", "unevaluatedItems"},
	{"contains", "minContains", "maxContains"},
	{"if", "then", "else"},
}

// schemaKindScoped: a keyword one JSON type's instances answer to.
func schemaKindScoped(k string) bool {
	for _, ks := range schemaKindScope {
		for _, x := range ks {
			if x == k {
				return true
			}
		}
	}
	return false
}

// schemaScoped: a member's own type may name its type; an allOf entry's may
// not, as a folded allOf applies to every instance.
func schemaScoped(m any, t string, top bool) bool {
	obj, ok := m.(map[string]any)
	if !ok {
		return false
	}
	for k, v := range obj {
		switch {
		case "type" == k:
			if s, isStr := v.(string); !top || !isStr || s != t {
				return false
			}
		case "allOf" == k:
			for _, x := range v.([]any) {
				if !schemaScoped(x, t, false) {
					return false
				}
			}
		case !inList(schemaKindScope[t], k):
			return false
		}
	}
	return true
}

// schemaTypeFold reads the kind split back: members of distinct types, each
// holding only its own type's keywords, are one schema object, typed unless
// every type is there. Anything else keeps the anyOf.
func schemaTypeFold(members []any) map[string]any {
	types := make([]any, 0, len(members))
	kinds := map[string]bool{}
	integral := false
	for _, m := range members {
		obj, _ := m.(map[string]any)
		t, isStr := obj["type"].(string)
		if _, known := schemaKindScope[t]; !isStr || !known || !schemaScoped(m, t, true) {
			return map[string]any{"anyOf": members}
		}
		kind := t
		if "integer" == t {
			kind, integral = "number", true
		}
		if kinds[kind] {
			return map[string]any{"anyOf": members}
		}
		kinds[kind] = true
		types = append(types, t)
	}
	out := map[string]any{}
	for _, m := range members {
		for k, v := range m.(map[string]any) {
			switch k {
			case "type":
			case "allOf":
				prev, _ := out["allOf"].([]any)
				out["allOf"] = append(prev, v.([]any)...)
			default:
				out[k] = v
			}
		}
	}
	if 6 != len(kinds) || integral {
		out["type"] = types
	}
	return out
}

func schemaFromDisjunct(sc *schemaCtx, path []string,
	v *DisjunctVal) map[string]any {
	var def any
	haveDef := false

	bare := make([]Val, 0, len(v.peg))
	for _, m := range v.peg {
		if pv, ok := m.(*PrefVal); ok {
			if !haveDef {
				def, haveDef = schemaGenerated(pv.peg)
			}
			bare = append(bare, pv.peg)
			continue
		}
		bare = append(bare, m)
	}

	allConst := true
	consts := make([]any, 0, len(bare))
	for _, m := range bare {
		lit, ok := any(nil), false
		sv, isScalar := m.(*ScalarVal)
		switch {
		case nil != m.deprecRec() || nil != m.metaRec():
		case isScalar:
			lit, ok = scalarSchemaJSON(sv), nil == sv.heldBy
		default:
			lit, ok = schemaLiteral(m)
		}
		if !ok {
			allConst = false
			break
		}
		consts = append(consts, lit)
	}

	var out map[string]any
	if allConst {
		out = map[string]any{"enum": schemaDedupeJSON(consts)}
	} else {
		members := make([]any, 0, len(bare))
		for _, m := range bare {
			members = append(members, schemaFromVal(sc, path, m))
		}
		if out = schemaUnshare(sc, path, bare, members); nil == out {
			out = schemaTypeFold(members)
		}
	}
	if haveDef {
		out["default"] = def
	}
	return out
}

// schemaShared is the applicators an atom writes, which apply to every
// kind.
var schemaShared = []string{"not", "anyOf", "oneOf", "if", "then", "else", "dependentSchemas",
	"dependentRequired"}

var schemaAtomTerm = regexp.MustCompile(`^(nof|when|must)\(`)

// schemaUnshare: atoms a disjunction was met with, held by each member
// they did not settle on and admitting those they did, are written once
// beside the members' fold, as the import read them.
func schemaUnshare(sc *schemaCtx, path []string, members []Val, schemas []any) map[string]any {
	terms := make([][]string, len(members))
	var atoms []string
	for i, m := range members {
		if _, ok := m.(*ScalarVal); ok {
			continue
		}
		for _, x := range schemaTopTerms(m.Canon()) {
			if schemaAtomTerm.MatchString(x) {
				terms[i] = append(terms[i], x)
			}
		}
		if nil == atoms && 0 < len(terms[i]) {
			atoms = terms[i]
		}
	}
	text := strings.Join(atoms, "&")
	v, settled := schemaSettle(text)
	if 0 == len(atoms) || !settled || text != v.Canon() {
		return nil
	}
	own, _ := schemaFromVal(&schemaCtx{refs: sc.refs, scratch: true}, path, v).(map[string]any)
	keys := []string{}
	for _, k := range schemaShared {
		if _, has := own[k]; has {
			keys = append(keys, k)
		}
	}
	holds := make([]bool, len(members))
	count := 0
	for i := range members {
		holds[i] = true
		for _, x := range atoms {
			holds[i] = holds[i] && inList(terms[i], x)
		}
		if holds[i] {
			count++
		}
	}
	if 0 == len(keys) || len(keys) != len(own) || count < 2 {
		return nil
	}
	rest := make([]any, len(schemas))
	for i, s := range schemas {
		rest[i] = s
		obj, _ := s.(map[string]any)
		if !holds[i] {
			met, ok := schemaSettle("(" + members[i].Canon() + ")&" + text)
			if !ok || members[i].Canon() != met.Canon() {
				return nil
			}
			continue
		}
		kept := map[string]any{}
		for k, val := range obj {
			kept[k] = val
		}
		for _, k := range keys {
			if schemaText(obj[k]) != schemaText(own[k]) {
				return nil
			}
			delete(kept, k)
		}
		rest[i] = kept
	}
	out := schemaTypeFold(rest)
	extra := []any{}
	for _, k := range keys {
		extra = schemaKeyword(out, extra, k, own[k])
	}
	if 0 < len(extra) {
		prev, _ := out["allOf"].([]any)
		out["allOf"] = append(prev, extra...)
	}
	return out
}

// schemaSettle is what a text evaluates to, where it does.
func schemaSettle(text string) (Val, bool) {
	v, err := New().Unify(text)
	return v, nil == err && nil != v && !v.Nil()
}

// schemaTopTerms is a canon's terms of its top-level meet.
func schemaTopTerms(text string) []string {
	out := []string{}
	depth, from := 0, 0
	for i := 0; i < len(text); i++ {
		switch c := text[i]; {
		case '"' == c:
			for i++; i < len(text) && '"' != text[i]; i++ {
				if '\\' == text[i] {
					i++
				}
			}
		case '(' == c || '[' == c || '{' == c:
			depth++
		case ')' == c || ']' == c || '}' == c:
			depth--
		case '&' == c && 0 == depth:
			out = append(out, text[from:i])
			from = i + 1
		}
	}
	return append(out, text[from:])
}

func schemaSpreadTerms(v Val) []Val {
	if cj, ok := v.(*ConjunctVal); ok {
		out := []Val{}
		for _, t := range cj.peg {
			out = append(out, schemaSpreadTerms(t)...)
		}
		return out
	}
	return []Val{v}
}

// schemaIsolableFuncs are the functions whose meaning does not depend on
// where they sit, given arguments that do not either.
var schemaIsolableFuncs = map[string]bool{
	"above": true, "below": true, "close": true, "contains": true, "deprecate": true,
	"empty": true, "format": true, "len": true, "lower": true, "match": true, "max": true, "meta": true,
	"min": true, "mulof": true, "must": true, "neq": true, "nof": true, "open": true,
	"pref": true, "re": true, "unique": true, "upper": true, "when": true,
}

// schemaKeyLevel is the level key() looks up, read as keyFunc reads it;
// false where its argument is not a level.
func schemaKeyLevel(f *FuncVal) (int64, bool) {
	if 0 == len(f.peg) {
		return 1, true
	}
	sv, ok := f.peg[0].(*ScalarVal)
	switch {
	case ok && KindInteger == sv.kind:
		return sv.peg.(int64), true
	case ok && KindBigInteger == sv.kind && sv.peg.(*big.Int).IsInt64():
		return sv.peg.(*big.Int).Int64(), true
	}
	return 0, false
}

// schemaIsolable: a template that reaches no key or path outside itself
// means the same wherever it sits, so it can be read alone. level counts
// the containers between the template's own node and v.
func schemaIsolable(v Val, level int64) bool {
	all := func(vs []Val, at int64) bool {
		for _, x := range vs {
			if !schemaIsolable(x, at) {
				return false
			}
		}
		return true
	}
	switch t := v.(type) {
	case *RefVal, *RecurseVal:
		return false
	case *FuncVal:
		if "key" == t.name {
			n, ok := schemaKeyLevel(t)
			return ok && n < level
		}
		return schemaIsolableFuncs[t.name] && all(t.peg, level)
	case *MapVal:
		kids := []Val{}
		for _, k := range t.keys {
			kids = append(kids, t.peg[k])
		}
		if nil != t.spread {
			kids = append(kids, t.spread)
		}
		return all(kids, level+1)
	case *ListVal:
		kids := append([]Val{}, t.peg...)
		if nil != t.spread {
			kids = append(kids, t.spread)
		}
		return all(kids, level+1)
	case *ConjunctVal:
		return all(t.peg, level)
	case *DisjunctVal:
		return all(t.peg, level)
	case *PrefVal:
		return schemaIsolable(t.peg, level)
	case *ConstraintVal:
		args := t.settledTrials()
		if nil != t.pending {
			args = append(args, t.pending.args...)
		}
		for _, m := range t.musts {
			args = append(args, m.v)
		}
		return all(args, level)
	}
	return DONE == v.Dc()
}

// schemaTemplate is a bag's template as it exports, read through the seal on one that arrives (ruling 119).
func schemaTemplate(t Val) Val {
	if f, ok := t.(*FuncVal); ok && f.arrives {
		return f.peg[0]
	}
	return t
}

// schemaTemplateSealed reports whether its bag sealed a template, written there or arriving (rulings 105
// and 119).
func schemaTemplateSealed(t Val) bool {
	switch b := t.(type) {
	case *FuncVal:
		return b.arrives
	case *MapVal:
		return b.closed
	case *ListVal:
		return b.closed
	}
	return false
}

const schemaSealLost = "close() seals what this template makes where it is read, and JSON Schema seals only " +
	"a schema that declares its own properties; the schema admits keys the template does not declare"

// schemaSealedOut writes a sealed template that is no literal to read alone. A name or a path is its
// definition's $ref beside what the seal adds, and a recursive one its $ref alone, which a seal leaves
// open. A term that names no bag keeps its schema with the seal reported, as does a definition met
// again inside its own seal.
func schemaSealedOut(sc *schemaCtx, path []string, r Val) any {
	refs := sc.refs
	var def *schemaDef
	links := false
	if t, ok := r.(*RefVal); ok && t.absolute {
		target := []string{}
		for _, p := range t.peg {
			if s, ok := p.(string); ok {
				target = append(target, s)
			}
		}
		if len(target) == len(t.peg) {
			def = schemaDefOf(sc, target, nil)
			links = t.template
		}
	}
	bag := r
	if nil != def {
		bag = def.value
	}
	switch bag.(type) {
	case *MapVal, *ListVal:
	default:
		out := schemaFromVal(sc, path, r)
		if m, ok := out.(map[string]any); ok && 0 < len(m) && mayBag(bag) {
			sc.lose(path, "close", schemaSealLost)
		}
		return out
	}
	if nil == def {
		return schemaFromVal(sc, path, sealChild(bag, false, true, false))
	}
	sealed := bag
	if !waysBack(bag, def.target, refs.root, links, nil).open {
		sealed = sealChild(bag, false, true, false)
	}
	if sealed == bag || refs.sealing[def] {
		if sealed != bag {
			sc.lose(path, "close", schemaSealLost)
		}
		return schemaFromVal(sc, path, r)
	}
	refs.sealing[def] = true
	defer delete(refs.sealing, def)
	sc.loseRead(path, []string{strings.Join(def.target, "\x00")})
	own := schemaPlainOf(sc, path, sealed)
	if own.text == schemaPlainOf(sc, def.path, def.value).text {
		return schemaRefTo(sc, def.target, nil)
	}
	if sc.scratch {
		return schemaBeside(sc, []*schemaDef{def}, own.schema)
	}
	return schemaBeside(sc, []*schemaDef{def},
		schemaWithRiders(schemaFromValInner(sc, path, sealed), sealed))
}

// schemaArmOut: a spread holds its templates unevaluated. One that can be
// read alone is read as the value it is, riders and all; one that cannot
// keeps its residue, which reports itself. A sealed one is read sealed.
func schemaArmOut(sc *schemaCtx, path []string, r Val, sealed bool) any {
	if DONE == r.Dc() || !schemaIsolable(r, 0) {
		if sealed {
			return schemaSealedOut(sc, path, r)
		}
		return schemaFromVal(sc, path, r)
	}
	met, err := New().Unify(CanonRiders(r))
	if nil != err {
		return false
	}
	if sealed {
		met = sealChild(met, false, true, false)
	}
	return schemaFromVal(sc, path, met)
}

type schemaArmTest struct {
	name, re     string
	isName, isRe bool
}

type schemaGuard struct {
	arms  [][2]Val
	def   Val
	tests []schemaArmTest
	name  string
}

// schemaKeyArms reads a spread guarded by its key, match(key(0), test,
// result, ..., default), as its arms and default; nil for any other spread.
func schemaKeyArms(v Val) *schemaGuard {
	f, ok := v.(*FuncVal)
	if !ok || "match" != f.name {
		return nil
	}
	k, ok := f.peg[0].(*FuncVal)
	if !ok || "key" != k.name {
		return nil
	}
	if n, ok := schemaKeyLevel(k); !ok || 0 != n {
		return nil
	}
	g := &schemaGuard{name: f.callName()}
	end := len(f.peg)
	if 0 == len(f.peg)%2 {
		g.def = f.peg[len(f.peg)-1]
		end--
	}
	for i := 1; i < end; i += 2 {
		g.arms = append(g.arms, [2]Val{f.peg[i], f.peg[i+1]})
	}
	return g
}

// schemaArmTestOf is an arm's key test: a name, or a pattern's normalised
// source.
// schemaBareRe is a key test that is a pattern alone, as the importer
// writes a patternProperties key; a propertyNames schema is a string's.
var schemaBareRe = regexp.MustCompile(`^re\("(?:[^"\\]|\\.)*"\)$`)

func schemaArmTestOf(sc *schemaCtx, path []string, test Val) schemaArmTest {
	if sv, ok := test.(*ScalarVal); ok && KindString == sv.kind {
		return schemaArmTest{name: sv.peg.(string), isName: true}
	}
	s, _ := schemaArmOut(&schemaCtx{refs: sc.refs, scratch: true}, path, test, false).(map[string]any)
	if p, ok := s["pattern"].(string); ok && "string" == s["type"] && 2 == len(s) {
		return schemaArmTest{re: p, isRe: true}
	}
	return schemaArmTest{}
}

// schemaRestOut is what a key the arms leave unmatched may hold: nothing
// without a default, and no keyword where anything goes.
func schemaRestOut(sc *schemaCtx, path []string, def Val, sealed bool) (any, bool) {
	switch {
	case nil == def || def.Nil():
		return false, true
	case isTop(def):
		return nil, false
	}
	return schemaArmOut(sc, path, def, sealed), true
}

// schemaAsNames is a key test as propertyNames: its type: string is
// dropped, which every key already is.
func schemaAsNames(s any) any {
	m, ok := s.(map[string]any)
	if !ok || "string" != m["type"] {
		return s
	}
	delete(m, "type")
	return m
}

// schemaArmsPart is the arms of one guarded spread as one schema object.
// Where arms repeat a key, the first takes it, as match does.
func schemaArmsPart(sc *schemaCtx, path []string, g *schemaGuard, def any, hasDef, sealed bool) map[string]any {
	part := map[string]any{}
	for i, arm := range g.arms {
		key, name := "properties", g.tests[i].name
		if !g.tests[i].isName {
			key, name = "patternProperties", g.tests[i].re
		}
		m, _ := part[key].(map[string]any)
		if nil == m {
			m = map[string]any{}
			part[key] = m
		}
		if _, taken := m[name]; !taken {
			m[name] = schemaArmOut(sc, path, arm[1], sealed)
		}
	}
	if hasDef {
		part["additionalProperties"] = def
	}
	return part
}

// schemaSealsEach is whether a sealed template's one term seals each result it
// makes. A seal over several terms seals their meet, which no one term's
// schema says.
func schemaSealsEach(sc *schemaCtx, at []string, terms []Val, guarded []*schemaGuard, sealed bool) bool {
	each := sealed && 1 == len(terms)
	lost := false
	for i, t := range terms {
		if g := guarded[i]; nil == g {
			lost = lost || mayBag(t)
		} else {
			lost = lost || mayBag(g.def) || slices.ContainsFunc(g.arms, func(arm [2]Val) bool { return mayBag(arm[1]) })
		}
	}
	if sealed && !each && lost {
		sc.lose(at, "close", schemaSealLost)
	}
	return each
}

// schemaSpreadKeywords writes a map's spreads guarded by their key as the
// keywords they came from (the design's section 6); nil when no term of
// the spread is one. declared is the map's own properties.
func schemaSpreadKeywords(sc *schemaCtx, path []string, declared []string, spr Val, sealed bool) map[string]any {
	terms := schemaSpreadTerms(spr)
	guarded := make([]*schemaGuard, len(terms))
	anyGuarded := false
	for i, t := range terms {
		guarded[i] = schemaKeyArms(t)
		anyGuarded = anyGuarded || nil != guarded[i]
	}
	if !anyGuarded {
		return nil
	}
	at := append(append([]string{}, path...), "&")
	each := schemaSealsEach(sc, at, terms, guarded, sealed)
	out := map[string]any{}
	extra := []any{}
	patterns := map[string]any{}
	rest := []*schemaGuard{}
	plain := []any{}
	for i, t := range terms {
		g := guarded[i]
		if nil == g {
			plain = append(plain, schemaArmOut(sc, at, t, false))
			continue
		}
		for _, arm := range g.arms {
			g.tests = append(g.tests, schemaArmTestOf(sc, at, arm[0]))
		}
		if 1 == len(g.arms) && g.tests[0].isRe && nil != g.def && isTop(g.def) {
			s := schemaArmOut(sc, at, g.arms[0][1], each)
			if _, taken := patterns[g.tests[0].re]; taken {
				extra = append(extra, map[string]any{"patternProperties": map[string]any{g.tests[0].re: s}})
			} else {
				patterns[g.tests[0].re] = s
			}
			continue
		}
		if 1 == len(g.arms) && isTop(g.arms[0][1]) && nil != g.def && g.def.Nil() &&
			((g.tests[0].isName && !inList(declared, g.tests[0].name)) || (!g.tests[0].isName &&
				(!g.tests[0].isRe || !schemaBareRe.MatchString(g.arms[0][0].Canon())))) {
			names := schemaAsNames(schemaArmOut(sc, at, g.arms[0][0], false))
			if _, taken := out["propertyNames"]; taken {
				extra = append(extra, map[string]any{"propertyNames": names})
			} else {
				out["propertyNames"] = names
			}
			continue
		}
		rest = append(rest, g)
	}
	if 0 < len(patterns) {
		out["patternProperties"] = patterns
	}
	// A plain spread holds every member, and a declared member's value
	// already holds it, so beside no pattern it is additionalProperties,
	// as the importer reads one.
	for i, s := range plain {
		if 0 == i && 0 == len(patterns) {
			out["additionalProperties"] = s
		} else {
			extra = append(extra, map[string]any{"additionalProperties": s})
		}
	}
	own := append([]string{}, declared...)
	sort.Strings(own)
	patternKeys := make([]string, 0, len(patterns))
	for p := range patterns {
		patternKeys = append(patternKeys, p)
	}
	sort.Strings(patternKeys)
	for _, g := range rest {
		names, res := []string{}, []string{}
		anyArm := true
		for i, t := range g.tests {
			if t.isName {
				names = append(names, t.name)
			} else if t.isRe {
				res = append(res, t.re)
			}
			anyArm = anyArm && isTop(g.arms[i][1])
		}
		sort.Strings(names)
		sort.Strings(res)
		def, hasDef := schemaRestOut(sc, at, g.def, each)
		_, addl := out["additionalProperties"]
		switch {
		case len(names)+len(res) < len(g.arms):
			sc.lose(at, g.name,
				"JSON Schema chooses a member's schema by its name or a pattern, so an "+
					"arm testing its key any other way has no spelling, and this spread is DROPPED")
		case anyArm && !addl && slices.Equal(names, own) && slices.Equal(res, patternKeys):
			if hasDef {
				out["additionalProperties"] = def
			}
		case anyArm || 0 == len(res) || 1 == len(g.arms):
			extra = append(extra, schemaArmsPart(sc, at, g, def, hasDef, each))
		default:
			sc.lose(at, g.name,
				"arms whose keys can overlap have no JSON Schema spelling, since every "+
					"matching keyword applies where match takes the first arm, so this "+
					"spread is DROPPED")
		}
	}
	if 0 < len(extra) {
		out["allOf"] = extra
	}
	return out
}

// schemaListKeywords writes a list's spreads, each guarded by the index
// with its arms "0" to "n-1" in order, as prefixItems and items; nil when
// no term is one.
func schemaListKeywords(sc *schemaCtx, path []string, spr Val, sealed bool) []any {
	terms := schemaSpreadTerms(spr)
	guarded := make([]*schemaGuard, len(terms))
	anyGuarded := false
	for i, t := range terms {
		guarded[i] = schemaKeyArms(t)
		anyGuarded = anyGuarded || nil != guarded[i]
	}
	if !anyGuarded {
		return nil
	}
	at := append(append([]string{}, path...), "&")
	each := schemaSealsEach(sc, at, terms, guarded, sealed)
	parts := []any{}
	for i, t := range terms {
		g := guarded[i]
		if nil == g {
			parts = append(parts, map[string]any{"items": schemaArmOut(sc, at, t, false)})
			continue
		}
		inOrder := true
		for j, arm := range g.arms {
			sv, ok := arm[0].(*ScalarVal)
			inOrder = inOrder && ok && KindString == sv.kind && itoa(j) == sv.peg
		}
		if !inOrder {
			sc.lose(at, g.name,
				"JSON Schema places a list member by its position from the first, so "+
					"arms that are not the positions in order have no spelling, and this "+
					"spread is DROPPED")
			continue
		}
		prefix := make([]any, 0, len(g.arms))
		for _, arm := range g.arms {
			prefix = append(prefix, schemaArmOut(sc, at, arm[1], each))
		}
		part := map[string]any{"prefixItems": prefix}
		if items, ok := schemaRestOut(sc, at, g.def, each); ok {
			part["items"] = items
		}
		parts = append(parts, part)
	}
	return parts
}

func schemaFromMap(sc *schemaCtx, path []string, v *MapVal) map[string]any {
	props := map[string]any{}
	required := []string{}

	optional := map[string]bool{}
	for _, k := range v.optional {
		optional[k] = true
	}

	keys := append([]string{}, v.keys...)
	sort.Strings(keys)

	for _, key := range keys {
		child := v.peg[key]

		if v.isAliasKey(key) {
			continue
		}

		// A hidden child does not generate, so it is not part of the
		// value a consumer produces -- and a schema that demanded it
		// would refuse every correct document.
		if schemaSkipMarked(sc, append(append([]string{}, path...), key), v, child) {
			continue
		}

		props[key] = schemaFromVal(sc,
			append(append([]string{}, path...), key), child)
		if !optional[key] {
			required = append(required, key)
		}
	}

	out := map[string]any{"type": "object", "properties": props}
	if 0 < len(required) {
		out["required"] = required
	}

	// A sealed map writes no template, so its template's seal is read only
	// where the map is held open.
	var spread any
	var shaped map[string]any
	spr := schemaTemplate(v.spread)
	sealed := !v.closed && schemaTemplateSealed(v.spread)
	if nil != spr {
		declared := make([]string, 0, len(props))
		for k := range props {
			declared = append(declared, k)
		}
		shaped = schemaSpreadKeywords(sc, path, declared, spr, sealed)
	}
	if nil != spr && nil == shaped {
		spread = schemaArmOut(sc, append(append([]string{}, path...), "&"), spr, sealed)
	}

	switch {
	case v.closed:
		out["additionalProperties"] = false
	case nil != shaped:
		for k, x := range shaped {
			out[k] = x
		}
	case nil != spread:
		out["additionalProperties"] = spread
	}

	return out
}

func markCall(v Val) bool {
	f, ok := v.(*FuncVal)
	return ok && ("hide" == f.name || "type" == f.name)
}

func schemaFromList(sc *schemaCtx, path []string, v *ListVal) map[string]any {
	// A template's marked element, no element, is still the call that marks it.
	idx := []int{}
	for i, el := range v.peg {
		if !markCall(el) && !schemaSkipMarked(sc, append(append([]string{}, path...), itoa(i)), v, el) {
			idx = append(idx, i)
		}
	}

	out := map[string]any{"type": "array"}
	if 0 < len(idx) {
		prefix := make([]any, 0, len(idx))
		for _, i := range idx {
			prefix = append(prefix, schemaFromVal(sc,
				append(append([]string{}, path...), itoa(i)), v.peg[i]))
		}
		out["prefixItems"] = prefix
		out["minItems"] = len(idx)
	}

	// An open list admits anything after its positions, as the meet does.
	var shaped []any
	spr := schemaTemplate(v.spread)
	sealed := schemaTemplateSealed(v.spread)
	if nil != spr {
		shaped = schemaListKeywords(sc, path, spr, sealed)
	}
	switch {
	case nil != shaped && 0 == len(idx) && 1 == len(shaped):
		for k, x := range shaped[0].(map[string]any) {
			out[k] = x
		}
	case 0 < len(shaped):
		out["allOf"] = shaped
	case nil != shaped:
	case nil != spr:
		out["items"] = schemaArmOut(sc, append(append([]string{}, path...), "&"), spr, sealed)
	case v.closed:
		out["items"] = false
	}
	return out
}

func schemaSkipMarked(sc *schemaCtx, path []string, bag, child Val) bool {
	// A mark the container carries too is read through (an export
	// anchored inside it); one of the child's own is not.
	if child.markedHide() && !bag.markedHide() {
		sc.lose(path, "hide",
			"a hidden entry is not generated, so it is omitted from the "+
				"schema; a consumer is neither asked for it nor allowed to "+
				"know about it")
		return true
	}
	if child.markedType() && !bag.markedType() {
		sc.lose(path, "type",
			"a type() entry is a definition and is not generated, so it is "+
				"omitted from the schema")
		return true
	}
	return false
}

// JSONSchema exports a document as a JSON Schema. `at`, when non-empty,
// names the subtree to export -- the same anchor vet --at takes.
func (a *Aontu) JSONSchema(src, at string) SchemaReport {
	empty := map[string]any{}

	parsed, perr := a.parseEntry(src)
	if nil != perr {
		return SchemaReport{Verdict: "error", Schema: empty,
			Lossy: []SchemaLoss{},
			Errors: []VetFinding{
				parseFinding(a.File, VetRoleData, perr)}}
	}

	root, ctx, _ := a.unifyCtx(parsed, nil, src)
	anchor := []string{}
	for _, part := range strings.Split(strings.TrimPrefix(at, "$"), ".") {
		if "" != part {
			anchor = append(anchor, part)
		}
	}
	// A written nil admits nothing, `not: {}`, under any anchor naming the root.
	if nv, ok := root.(*NilVal); ok && "literal_nil" == nv.why && 0 == len(ctx.err) && 0 == len(anchor) {
		return SchemaReport{Verdict: "ok", Lossy: []SchemaLoss{},
			Schema: map[string]any{"$schema": jsonSchemaDraft, "not": map[string]any{}}}
	}
	if nil == root || root.Nil() || 0 < len(ctx.err) {
		return SchemaReport{Verdict: "error", Schema: empty,
			Lossy:  []SchemaLoss{},
			Errors: []VetFinding{failureFinding(ctx, a.File, src, root)}}
	}

	node := root
	if "" != at {
		node = anchorAt(root, at)
		if nil == node {
			// The anchor names nothing. Reported as a no_path nil through
			// the same finding shape every other refusal here uses.
			ctx.err = append(ctx.err,
				makeNilErrFull(ctx, "no_path", root, nil, "at", nil))
			return SchemaReport{Verdict: "error", Schema: empty,
				Lossy:  []SchemaLoss{},
				Errors: []VetFinding{failureFinding(ctx, a.File, src, root)}}
		}
	}

	sc := &schemaCtx{lossy: []SchemaLoss{},
		refs: &schemaRefs{root: root, defs: map[string]*schemaDef{}, names: map[string]bool{},
			plain: map[Val]*schemaPlain{}, sealing: map[*schemaDef]bool{}, anchored: "" != at}}
	body := schemaFromVal(sc, anchor, node)

	schema := map[string]any{"$schema": jsonSchemaDraft}
	if obj, ok := body.(map[string]any); ok {
		for k, val := range obj {
			schema[k] = val
		}
	} else {
		// A root admitting nothing cannot carry $schema as false; not: {} can.
		schema["not"] = map[string]any{}
	}

	lossy := schemaWithDefs(sc, schema, body)
	verdict := "ok"
	if 0 < len(lossy) {
		verdict = "lossy"
	}
	return SchemaReport{Verdict: verdict, Schema: schema, Lossy: lossy}
}
