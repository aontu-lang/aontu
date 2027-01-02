/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"math"
	"slices"
	"sort"
	"strconv"
	"strings"
	"unicode/utf8"
)

type constraintBound struct {
	v    *ScalarVal
	open bool
}

type constraintMust struct {
	v   Val        // the value the peer must unify with
	msg *ScalarVal // the author's message (Canon renders the literal)
}

// constraintNof is a count of trial schemas that must admit the settled
// peer (nof()).
type constraintNof struct {
	count *ConstraintVal // over the integers, as len()'s count is
	cs    []Val          // canon-sorted, and never deduplicated
}

type constraintWhen struct {
	c, t, e Val // e is nil where no else branch was written
}

type constraintContains struct {
	c     Val            // the trial schema a member must meet
	count *ConstraintVal // over the integers, at least one unless written
}

type constraintRest struct {
	t      Val   // the trial schema a member no cover evaluates must meet
	covers []Val // cover records, canon-sorted, each canon once
}

type constraintPending struct {
	atom string
	args []Val
}

// constraintFormat is a format: the argument as written, the name a
// refusal gives, and the grammars it is, which regex alone has none of
// (ADR-105).
type constraintFormat struct {
	v    *ScalarVal
	src  string
	name string
	gs   []*fGrammar
}

type constraintRe struct {
	v *ScalarVal
	// src is the pattern text AS WRITTEN -- Canon and dedup use this,
	// never the normalised form, because canon round-trips source.
	src string
	// norm is the export's pattern, in ECMA-262's syntax, meaning the same.
	norm string
	prog []rxInst // compiled by aontu's own matcher (ADR-105)
}

const reRepeatMax = 1000

// The normative expansions. These are Aontu's definitions, not either
// host's; both hosts are rewritten to them.
const reClassDigit = "0-9"
const reClassWord = "0-9A-Za-z_"
const reClassSpace = ` \t\n\r\f\v`

// reEscapePunct are the metacharacters that may be escaped to mean
// themselves in both engines. `-` is handled separately: legal escaped
// only INSIDE a character class.
const reEscapePunct = `\.+*?()[]{}|^$/`

// reEscapePass are escapes passed through unchanged: the control
// characters. Each was probed in both engines.
const reEscapePass = "tnrfv"

func repeatWhy(src []rune, at int) (string, int) {
	bad := func(what string) (string, int) {
		return "a " + what +
			", which the two engines do not read the same way", -1
	}
	notCounted := "{ that does not open a counted quantifier"
	overCap := "a repeat count above " + strconv.Itoa(reRepeatMax) +
		", which RE2 refuses to compile"

	i := at + 1
	val := 0
	digitCount := 0
	tooBig := false
	bounds := []int{}
	commas := 0
	reset := func() {
		val, digitCount, tooBig = 0, 0, false
	}
	for ; i < len(src); i++ {
		c := src[i]
		if '0' <= c && c <= '9' {
			digitCount++
			d := int(c - '0')
			if tooBig {
				continue
			}
			if val > (math.MaxInt-d)/10 {
				// Saturate rather than wrap. Leading zeros cannot get
				// here, so this is the same set Atoi rejected.
				tooBig = true
				continue
			}
			val = val*10 + d
			continue
		}
		if ',' == c {
			if 0 == digitCount || 0 < commas {
				return bad(notCounted)
			}
			if tooBig {
				// Too many digits to be an int at all, so certainly
				// above the cap -- TypeScript's parseInt yields a float
				// far above it and refuses for the same reason.
				return overCap, -1
			}
			bounds = append(bounds, val)
			reset()
			commas++
			continue
		}
		if '}' == c {
			if 0 < digitCount {
				if tooBig {
					return overCap, -1
				}
				bounds = append(bounds, val)
			} else if 0 == commas {
				return bad(notCounted)
			}
			break
		}
		return bad(notCounted)
	}
	if i >= len(src) {
		return bad(notCounted)
	}
	for _, b := range bounds {
		if reRepeatMax < b {
			return overCap, -1
		}
	}
	// A descending range (`{5,2}`) is refused by both engines' own
	// compilers, so it needs no rule here.
	return "", i
}

func isHexDigit(c rune) bool {
	return ('0' <= c && c <= '9') || ('a' <= c && c <= 'f') || ('A' <= c && c <= 'F')
}

// normaliseEscape rewrites one `\<n>` into its engine-neutral form.
// Returns (emitted, why, extra): a non-empty why means refused, and
// extra counts source characters consumed beyond the backslash and n.
func normaliseEscape(n rune, at func(int) rune, i int, inClass bool) (string, string, int) {
	if 0 == n {
		return "", "a trailing backslash", 0
	}
	if '1' <= n && n <= '9' {
		return "", "a backreference (\\" + string(n) + "): RE2 has no equivalent, and a" +
			" pattern with one is not a regular expression", 0
	}
	if 'k' == n {
		return "", "a named backreference (\\k): RE2 has no equivalent", 0
	}
	if 'u' == n {
		return "", "a \\u escape, which RE2 spells \\x{...}: write the character" +
			" itself, or \\xHH for a byte", 0
	}
	if 'p' == n || 'P' == n {
		return "", "a Unicode class (\\" + string(n) + "), which JavaScript reads as a" +
			" literal \"" + string(n) + "\" without a flag aontu does not set", 0
	}
	if 'Z' == n {
		return "", "\\Z, which RE2 does not accept and JavaScript reads as a" +
			" literal \"Z\": write $ for end of text", 0
	}
	if 'x' == n {
		if '{' == at(i+2) {
			return "", "a \\x{...} escape, which JavaScript spells \\u: write the" +
				" character itself", 0
		}
		if !isHexDigit(at(i+2)) || !isHexDigit(at(i+3)) {
			return "", "an \\x escape without two hex digits", 0
		}
		return "\\x" + string(at(i+2)) + string(at(i+3)), "", 2
	}

	// The abbreviations, rewritten to Aontu's definitions. Inside a class
	// the expansion splices without its brackets (`[\dx]` -> `[0-9x]`).
	if 'd' == n || 'w' == n || 's' == n {
		set := reClassDigit
		if 'w' == n {
			set = reClassWord
		} else if 's' == n {
			set = reClassSpace
		}
		if inClass {
			return set, "", 0
		}
		return "[" + set + "]", "", 0
	}
	if 'D' == n || 'W' == n || 'S' == n {
		if inClass {
			// `[^...]` cannot be spliced into an enclosing class: the
			// negation would apply to the whole class, not this member.
			return "", "a negated abbreviation (\\" + string(n) + ") inside a character" +
				" class, which cannot be expanded in place: write the characters out", 0
		}
		set := reClassDigit
		if 'W' == n {
			set = reClassWord
		} else if 'S' == n {
			set = reClassSpace
		}
		return "[^" + set + "]", "", 0
	}

	// Anchors. `\A`/`\z` are RE2 spellings that JavaScript reads as
	// literals, so they are rewritten rather than refused. Inside a class
	// an anchor is meaningless, and `[\b]` is a BACKSPACE in JavaScript.
	if 'A' == n || 'z' == n || 'b' == n || 'B' == n {
		if inClass {
			return "", "\\" + string(n) + " inside a character class, where the two" +
				" engines do not agree what it means", 0
		}
		if 'A' == n {
			return "^", "", 0
		}
		if 'z' == n {
			return "$", "", 0
		}
		return "\\" + string(n), "", 0
	}

	if '-' == n {
		if inClass {
			return "\\-", "", 0
		}
		return "", "\\- outside a character class: it is a range separator inside" +
			" one and a syntax error outside one (write a bare -)", 0
	}
	if strings.ContainsRune(reEscapePass, n) || strings.ContainsRune(reEscapePunct, n) {
		return "\\" + string(n), "", 0
	}
	return "", "\\" + string(n) + ", an escape whose meaning the two engines do not" +
		" share", 0
}

type reGroup struct {
	q, alt bool
}

// formatWhy is why the format refuses s, or "" where it admits it
// (ADR-105).
func formatWhy(f constraintFormat, s string) string {
	head := "format " + f.name + ": "
	if nil == f.gs {
		if why := ecmaWhy(s); "" != why {
			return head + why
		}
		return ""
	}
	var why string
	if isEncodeName(f.src) {
		why = encodedWhy(s, f.src)
	} else {
		why = grammarWhy(f.gs, s)
	}
	if "" != why {
		return head + why
	}
	return ""
}

// normaliseRe rewrites a pattern into the engine-neutral subset.
// Returns (normalised, why): a non-empty why means the pattern is
// outside the subset and names the construct.
func normaliseRe(src string) (string, string) {
	inClass := false
	// Where the counted quantifier validated below closes, so its own
	// `}` is told apart from a stray one; and whether the atom just
	// emitted was `^` or `$`, which cannot be quantified.
	repeatEnd := -1
	anchorPrev := false
	r := []rune(src)
	var out strings.Builder

	at := func(i int) rune {
		if i >= 0 && i < len(r) {
			return r[i]
		}
		return 0
	}

	groups := []reGroup{}
	mark := func(q bool) {
		if 0 < len(groups) {
			if q {
				groups[len(groups)-1].q = true
			} else {
				groups[len(groups)-1].alt = true
			}
		}
	}

	for i := 0; i < len(r); i++ {
		c := r[i]
		afterAnchor := anchorPrev
		anchorPrev = false

		if '\\' == c {
			emit, why, extra := normaliseEscape(at(i+1), at, i, inClass)
			if "" != why {
				return "", why
			}
			out.WriteString(emit)
			if !inClass && ('b' == at(i+1) || 'B' == at(i+1)) {
				anchorPrev = true
			}
			i += 1 + extra
			continue
		}

		// A POSIX class opener, anywhere: the form lives inside an
		// ordinary class (`[[:alpha:]]`), and refusing it everywhere is
		// one rule rather than two.
		if '[' == c && ':' == at(i+1) {
			return "", "a POSIX class ([:...:]), which JavaScript does not have"
		}

		if inClass {
			if ']' == c {
				inClass = false
			}
			out.WriteRune(c)
			continue
		}

		if '[' == c {
			// `[]` is a never-matching class in JavaScript and a parse
			// error in RE2; `[^]` is the same disagreement one along.
			first := at(i + 1)
			if '^' == first {
				first = at(i + 2)
			}
			if ']' == first {
				return "", "an empty character class, which RE2 refuses"
			}
			inClass = true
			out.WriteRune(c)
			continue
		}

		if '.' == c {
			out.WriteString(`[^\n]`)
			continue
		}

		if '(' == c {
			if '?' == at(i+1) {
				if ':' != at(i+2) {
					return "", "a (?...) group other than the non-capturing (?:"
				}
				out.WriteString("(?:")
				i += 2
			} else {
				out.WriteRune(c)
			}
			groups = append(groups, reGroup{})
			continue
		}

		if ')' == c {
			if 0 == len(groups) {
				return "", "an unbalanced group"
			}
			g := groups[len(groups)-1]
			groups = groups[:len(groups)-1]
			nx := at(i + 1)
			quantified := '*' == nx || '+' == nx || '?' == nx || '{' == nx
			if quantified && (g.q || g.alt) {
				which := "an alternation"
				if g.q {
					which = "another quantifier"
				}
				return "", "a quantifier applied to a group containing " + which +
					", which backtracks exponentially in JavaScript"
			}
			if g.q {
				mark(true)
			}
			if g.alt {
				mark(false)
			}
			out.WriteRune(c)
			continue
		}

		if '|' == c {
			mark(false)
			out.WriteRune(c)
			continue
		}

		if '*' == c || '+' == c || '?' == c || '{' == c {
			if afterAnchor {
				return "", "a quantifier applied to `^`, `$`, `\\b` or " +
					"`\\B`, which has nothing to repeat"
			}
			if '{' == c {
				why, end := repeatWhy(r, i)
				if "" != why {
					return "", why
				}
				repeatEnd = end
			}
			mark(true)
			out.WriteRune(c)
			continue
		}

		if '}' == c {
			if i != repeatEnd {
				return "", "a `}` that closes no counted quantifier, which " +
					"the two engines do not read the same way"
			}
			out.WriteRune(c)
			continue
		}

		out.WriteRune(c)
		anchorPrev = ('^' == c || '$' == c)
	}

	if inClass {
		return "", "an unterminated character class"
	}
	if 0 < len(groups) {
		return "", "an unclosed group"
	}

	return out.String(), ""
}

// ConstraintVal is immutable after construction: meets build NEW
// residuals, so clones may share one (clonePath copies the struct
// shallowly, like a ScalarKindVal).
type ConstraintVal struct {
	base
	domain   string // "number", "string", or ""
	kind     Kind   // KindTop when unnarrowed; a numeric leaf otherwise
	lo, hi   *constraintBound
	los, his []*constraintBound // further bounds a partial order cannot place, never alone
	neqs     []*ScalarVal
	mults    []*ScalarVal       // divisors, each a positive number (mulof())
	res      []constraintRe     // accumulated patterns, sorted by source
	fmts     []constraintFormat // formats, sorted by source, each once
	// count is the len() residual: itself a residual over the integer
	// domain, because the count atom reuses this same algebra
	// recursively. nil when the residual says nothing about length.
	count *ConstraintVal
	uniq  bool // members must be pairwise distinct (unique())
	// uniqBy: ... and distinct ON EACH OF THESE KEYS (unique(k)),
	// sorted and deduplicated.
	uniqBy []string
	// musts are Band B checks, kept in written order and never
	// simplified: each carries its own author message.
	musts []constraintMust
	// nofs are Band B counts, canon-sorted, each canon once.
	nofs []constraintNof
	// whens are Band B conditionals, canon-sorted, each canon once.
	whens []constraintWhen
	// contains are member counts, canon-sorted, each canon once.
	contains []constraintContains
	// rests are evaluated-coverage checks, canon-sorted, each canon once.
	rests []constraintRest
	// pending holds an atom whose arguments have not settled yet (G1
	// phase 4), until Unify has a Ctx to resolve them through. Never
	// present on a residual.
	pending *constraintPending
	// asWritten keeps the arguments before atomArgs reads them or a
	// refusal drops them, for the walk that finds an unbound hole.
	asWritten []Val
	// clash records a kind disagreement inside a len() argument. That
	// meet runs at construction, where there is no Ctx to fail through,
	// so emptiness carries the news instead.
	clash   bool
	invalid string // why-code when the atom's arguments were unusable
	// refusedArg marks a check with a value the parser refused among its arguments.
	refusedArg bool
	// refusedLate keeps such a check in the place of the meet its atom has.
	refusedLate bool
	// nonEmpty met a string kind; emptyOk met `empty()` or
	// `string & empty()`, and no plain `string`.
	nonEmpty bool
	emptyOk  bool
	// pathKind met `path`, which shares string's domain but not its kind.
	pathKind bool
	// invalidWhy is the human half of a constraint_pattern refusal: why
	// the pattern is refused. Injected into the hint as {reason}; the TS
	// twin carries the same string.
	invalidWhy string
	overKind   bool
	// never: over a kind it takes no value of, so it waits for none.
	never bool
	drove *drovenArgs
	ahead *aheadArgs
	// awaited: left waiting under vet, where the data may yet settle it; behind: on another check that waits.
	awaited, behind bool
	// kept: why a check stays as written, for a copy of its place to read again: it reads the "place", or a kind the
	// "data" replaces.
	kept string
	// admits: what a check that waits for the data may still admit, nil where that is anything. late: it meets last.
	admits []string
	late   bool
	// asked: the call as written, where a kind refused it.
	asked string
	// sites is the call each part of a residual met from several was
	// written as, so a refusal is sited at the atom that
	// refused: bounds, excluded values and divisors by pointer, every
	// other part by its key.
	sites map[any]site
}

const sizingCjo = 150000

func lateAtom(atom string) bool {
	return "len" == atom || "unique" == atom || "contains" == atom || "rest" == atom || bandB[atom]
}

var bandB = map[string]bool{"must": true, "nof": true, "when": true}

// trialAtoms are the atoms whose arguments are trial schemas, which may
// not move.
var trialAtoms = map[string]bool{"must": true, "nof": true, "when": true, "contains": true, "rest": true}

// valueArgs: where an atom reads a value among its schemas; any other atom reads only values.
var valueArgs = map[string][]int{"unique": {0}, "must": {1}, "nof": {0}, "contains": {1}, "when": {}, "rest": {}}

// byValue: each value an atom reads, by value (ruling 133).
func byValue(atom string, args []Val) []Val {
	at, some := valueArgs[atom]
	out := make([]Val, len(args))
	for i, a := range args {
		if !some || slices.Contains(at, i) {
			a = unpref(a)
		}
		out[i] = a
	}
	return out
}

// argKinds and peerKinds: the kinds an atom reads and admits; one that names none here reads any that orders, and
// admits what it read.
var textKinds = []string{"string", "path"}
var argKinds = map[string][]string{
	"re": {"string"}, "format": {"string"}, "unique": {"string"}, "must": {"string"},
	"mulof": {"number"}, "len": {"number"}, "nof": {"number"}, "contains": {"number"},
}
var peerKinds = map[string][]string{
	"re": textKinds, "format": textKinds, "unique": {"bag"}, "contains": {"bag"}, "must": nil, "nof": nil,
	"len": append([]string{"string", "path", "bag"}, sizedTypes()...),
}

func sizedTypes() []string {
	out := []string{}
	for _, t := range scalarTypes {
		if nil != t.size {
			out = append(out, t.name)
		}
	}
	return out
}

// values: what an atom reads as a value.
func (c *ConstraintVal) values(args []Val) []Val {
	at, some := valueArgs[c.pending.atom]
	out := []Val{}
	for i, a := range atomArgs(c.pending.atom, args) {
		if !some || slices.Contains(at, i) {
			out = append(out, a)
		}
	}
	return out
}

// readsKind: a value still a kind, or a default the data may replace, is among what was read.
func readsKind(read []Val) bool {
	return !slices.ContainsFunc(read, Val.Nil) && slices.ContainsFunc(read, func(a Val) bool { return !given(a) })
}

// coverKeys are what a cover record of rest() may hold: the condition on
// the whole value, and the trial schemas of the keys and members it
// evaluates.
var coverKeys = []string{"if", "keys", "members"}

func (c *ConstraintVal) bandBs() int {
	return len(c.musts) + len(c.nofs) + len(c.whens) + len(c.rests)
}

func (c *ConstraintVal) cjo() int {
	if c.refusedLate || c.late || nil != c.count || c.uniq || 0 < len(c.uniqBy) || 0 < c.bandBs()+len(c.contains) ||
		(nil != c.pending && lateAtom(c.pending.atom)) {
		return sizingCjo
	}
	return 50000
}

func (c *ConstraintVal) superior() Val { return top() }

// constraintAtoms are the funcSet members routed to newConstraint by
// the func-paren handler in lang.go.
var constraintAtoms = map[string]bool{
	"min": true, "max": true, "above": true, "below": true, "neq": true,
	"re": true, "len": true, "unique": true, "must": true, "mulof": true,
	"nof": true, "when": true, "contains": true, "rest": true, "format": true,
}

// orderableScalar reports the algebra domain of a scalar: numeric
// leaves and strings have an order; booleans and null do not. NaN can
// never be constructed from source but is refused defensively.
func orderableScalar(v Val) (sv *ScalarVal, domain string) {
	s, ok := v.(*ScalarVal)
	if !ok {
		return nil, ""
	}
	switch s.kind {
	case KindInteger, KindBigInteger, KindBigDecimal:
		return s, "number"
	case KindFloat:
		if math.IsNaN(s.peg.(float64)) {
			return nil, ""
		}
		return s, "number"
	case KindString:
		return s, "string"
	case KindPath:
		return s, "string"
	}
	if t := typeOfKind(s.kind); nil != t {
		return s, t.name
	}
	return nil, ""
}

// typedDomain is whether a domain is a scalar type's, which orders its
// own values.
func typedDomain(d string) bool {
	return nil != scalarTypeNamed(d)
}

// sizeOf is the length len reads: a spelling's code points, or a scalar
// type's own.
func sizeOf(s *ScalarVal) (int, bool) {
	if KindString == s.kind || KindPath == s.kind {
		return utf8.RuneCountInString(s.peg.(string)), true
	}
	if t := typeOfKind(s.kind); nil != t && nil != t.size {
		return t.size(s.peg.(string)), true
	}
	return 0, false
}

// sameConstraintScalar is scalar identity — leaf AND value — with the
// value half decided exactly for numeric leaves.
func sameConstraintScalar(a, b *ScalarVal) bool {
	if KindPath == a.kind || KindPath == b.kind ||
		nil != typeOfKind(a.kind) || nil != typeOfKind(b.kind) {
		return a.kind == b.kind && a.peg.(string) == b.peg.(string)
	}
	an := a.kind != KindString
	bn := b.kind != KindString
	if an && bn {
		return a.kind == b.kind && 0 == cmpNumeric(a, b)
	}
	if !an && !bn {
		return a.peg.(string) == b.peg.(string)
	}
	return false
}

// cmpConstraintVal is the domain-aware value comparison. Go string
// comparison is byte-wise UTF-8, which IS code-point order — the
// shared lexical rule (the TS side adapts; numcmp.ts cmpCodePoints).
func cmpConstraintVal(domain string, a, b *ScalarVal) int {
	if "number" == domain {
		return cmpNumeric(a, b)
	}
	if t := scalarTypeNamed(domain); nil != t {
		return t.order(a.peg.(string), b.peg.(string))
	}
	return strings.Compare(a.peg.(string), b.peg.(string))
}

// newConstraint normalises one atom call into a residual. Arguments
// must be concrete orderable scalars in phase 1; reference-valued
// arguments are phase 4 (residuation).
func newConstraint(atom string, args []Val, sp int) *ConstraintVal {
	return makeConstraint(atom, args, sp)
}

// refuseArg: a refused value among the arguments refuses the check where it stands, built or waiting.
func (c *ConstraintVal) refuseArg() {
	c.refusedLate = sizingCjo == c.cjo()
	if nil != c.pending {
		c.asked = c.Canon()
	}
	c.refusedArg, c.invalid, c.pending = true, "invalid-arg", nil
	c.dc = 0
}

func makeConstraint(atom string, args []Val, sp int) *ConstraintVal {
	c := &ConstraintVal{kind: KindTop, asWritten: args}
	c.site.sp = sp

	bad := func(why string) *ConstraintVal {
		c.invalid = why
		c.dc = DONE
		return c
	}

	args = atomArgs(atom, args)
	if bandB[atom] {
		c.asWritten = args
	}

	if trialAtoms[atom] {
		for _, a := range args {
			if holdsMove(a) {
				return bad("invalid-arg")
			}
		}
	}

	for _, a := range args {
		if DONE != a.Dc() || (trialAtoms[atom] && starWaits(a)) {
			c.pending = &constraintPending{atom: atom, args: args}
			c.notdone()
			return c
		}
	}

	c.dc = DONE
	args = byValue(atom, args)

	if "unique" == atom {
		if 0 == len(args) {
			c.uniq = true
			return c
		}
		sv, ok := args[0].(*ScalarVal)
		if 1 != len(args) || !ok || sv.kind != KindString {
			c.invalid = "invalid-arg"
			if 1 == len(args) && namesKind("unique", 0, args[0]) {
				c.invalid = "name_kind"
			}
			return c
		}
		c.uniqBy = []string{sv.peg.(string)}
		return c
	}

	if "must" == atom {
		if 2 != len(args) { //coverage:ignore parse-time arity guarantees two; see above
			return bad("arg")
		}
		msv, md := orderableScalar(args[1])
		if nil == msv || "string" != md || KindPath == msv.kind {
			// A message is a plain string, never a path (the TS twin's
			// stringLeaf test is strict).
			return bad("invalid-arg")
		}
		// Below the top only a conflict's nil refuses: a written one stands (ruling 54).
		if args[0].Nil() || holdsNil(args[0], conflictNil) {
			return bad("invalid-arg")
		}
		// (An effectful argument is refused at construction, above: by
		// the time this arm sees a settled `move($.b)` the move has
		// already run.)
		c.musts = []constraintMust{{v: args[0], msg: msv}}
		return c
	}

	if "nof" == atom {
		arg := countArgState(args[0])
		if nil == arg {
			return bad("invalid-arg")
		}
		count := meetCount(countBase(), arg)
		if stateEmpty(count) {
			return bad("constraint")
		}
		c.nofs = []constraintNof{{count: count, cs: canonSorted(args[1:])}}
		return c
	}

	if "contains" == atom {
		arg := atLeastOne()
		if 2 == len(args) {
			arg = countArgState(args[1])
		}
		if nil == arg {
			return bad("invalid-arg")
		}
		count := meetCount(countBase(), arg)
		if stateEmpty(count) {
			return bad("constraint")
		}
		c.contains = []constraintContains{{c: args[0], count: count}}
		return c
	}

	// A cover that conflicts evaluates nothing, as its condition admits
	// nothing; any other record holds only the cover keys, each a schema.
	if "rest" == atom {
		covers := []Val{}
		for _, r := range args[1:] {
			if r.Nil() {
				continue
			}
			m, ok := r.(*MapVal)
			if !ok || nil != m.spread || 0 < len(m.optional) ||
				slices.ContainsFunc(m.keys, func(k string) bool { return !slices.Contains(coverKeys, k) }) {
				return bad("invalid-arg")
			}
			covers = append(covers, r)
		}
		c.rests = []constraintRest{{t: args[0], covers: canonUnique(covers)}}
		return c
	}

	if "when" == atom {
		w := constraintWhen{c: args[0], t: args[1]}
		if 3 == len(args) {
			w.e = args[2]
		}
		c.whens = []constraintWhen{w}
		return c
	}

	if "neq" == atom {
		if 0 == len(args) {
			return bad("arg")
		}
		neqs := make([]*ScalarVal, 0, len(args))
		// The domain settles only once every argument agrees, so an
		// invalid call leaves none behind: its canon is the TS twin's.
		domain := ""
		for _, a := range args {
			sv, d := orderableScalar(a)
			if nil == sv || ("" != domain && d != domain) {
				return bad("invalid-arg")
			}
			domain = d
			neqs = append(neqs, sv)
		}
		c.domain = domain
		c.neqs = dedupSortedNeqs(c.domain, neqs)
		return c
	}

	if 1 != len(args) {
		return bad("arg")
	}

	if "mulof" == atom {
		sv, d := orderableScalar(args[0])
		if nil == sv || "number" != d || 0 >= scaledOfShown(sv).unscaled.Sign() {
			return bad("invalid-arg")
		}
		c.domain = "number"
		c.mults = []*ScalarVal{sv}
		return c
	}

	// `re` is the one atom whose argument is not an ORDER point: a
	// pattern is a membership test, so it takes the string domain
	// outright rather than inferring a domain from the argument's leaf.
	if "re" == atom {
		psv, pd := orderableScalar(args[0])
		if nil == psv || "string" != pd || KindPath == psv.kind {
			// A pattern is text, never a path (the TS twin's stringLeaf
			// test is strict), exactly as the must() message below.
			return bad("invalid-arg")
		}
		src := psv.peg.(string)
		prog, why := compilePattern(src, "aontu")
		if nil == prog {
			c.invalidWhy = why
			return bad("constraint_pattern")
		}
		norm, _ := exportForm(src)
		c.domain = "string"
		c.res = []constraintRe{{v: psv, src: src, norm: norm, prog: prog}}
		return c
	}

	// A committed name or a grammar, read and checked once (ADR-105).
	if "format" == atom {
		psv, pd := orderableScalar(args[0])
		if nil == psv || "string" != pd || KindPath == psv.kind {
			if namesKind("format", 0, args[0]) {
				return bad("name_kind")
			}
			return bad("invalid-arg")
		}
		src := psv.peg.(string)
		name, gs, code, why := formatOf(src)
		if "" != code {
			c.invalidWhy = why
			return bad(code)
		}
		c.domain = "string"
		c.fmts = []constraintFormat{{v: psv, src: src, name: name, gs: gs}}
		return c
	}

	if "len" == atom {
		arg := countArgState(args[0])
		if nil == arg {
			return bad("invalid-arg")
		}
		inner := meetCount(countBase(), arg)
		c.count = inner
		// Its bounds were written as calls of their own.
		if cv, ok := args[0].(*ConstraintVal); ok {
			c.sites = cv.sites
		}
		// `len(min(5)&max(3))` is unsatisfiable with no peer in sight,
		// so it is refused at composition time like any other empty meet.
		if stateEmpty(inner) {
			return bad("constraint")
		}
		return c
	}

	sv, d := orderableScalar(args[0])
	if nil == sv {
		return bad("invalid-arg")
	}
	c.domain = d

	open := "above" == atom || "below" == atom
	b := &constraintBound{v: sv, open: open}
	if "min" == atom || "above" == atom {
		c.lo = b
	} else {
		c.hi = b
	}
	return c
}

func (c *ConstraintVal) Unify(peer Val, ctx *Ctx) Val {
	if nil != c.pending {
		return c.settle(peer, ctx)
	}
	if "" != c.invalid {
		return c.refuse(ctx)
	}
	if nil == peer || isTop(peer) {
		return c
	}
	if peer.Nil() {
		return peer
	}
	// A waiting peer has no state yet to merge: it settles against c.
	if pc, ok := peer.(*ConstraintVal); ok {
		if nil != pc.pending {
			return pc.settle(c, ctx)
		}
		return c.meetConstraint(pc, ctx)
	}
	if pk, ok := peer.(*ScalarKindVal); ok {
		return c.meetKind(pk, ctx)
	}
	if ps, ok := peer.(*ScalarVal); ok {
		return c.admit(ps, ctx)
	}
	if pm, ok := peer.(*MapVal); ok {
		return c.admitContainer(pm, pm.optional, ctx, peer)
	}
	if pl, ok := peer.(*ListVal); ok {
		return c.admitContainer(pl, nil, ctx, peer)
	}
	switch peer.(type) {
	case *MapKindVal, *ListKindVal:
		if "" != c.domain {
			return c.fail(ctx, peer)
		}
		return c.beside(peer)
	}
	//coverage:ignore-block no Val kind reaches this arm; see above
	return c.fail(ctx, peer)
}

// beside is the residual next to a kind it does not narrow: it waits for
// an instance and moves no further, so it is settled, as a trial argument
// must be.
func (c *ConstraintVal) beside(peer Val) Val {
	out := newConjunct([]Val{c, peer})
	if DONE == c.Dc() && DONE == peer.Dc() {
		out.dc = DONE
	}
	return out
}

func boundAtom(atom string) bool {
	switch atom {
	case "min", "max", "above", "below", "neq", "mulof", "len":
		return true
	}
	return false
}

func holdsChoice(args []Val) bool {
	for _, a := range args {
		if isDisjunct(a) || isPref(a) {
			return true
		}
	}
	return false
}

func askedText(args []Val) string {
	out := make([]string, len(args))
	for i, a := range args {
		terms := a.rereads()
		if nil == terms {
			terms = []Val{a}
		}
		texts := make([]string, len(terms))
		for j, t := range terms {
			texts[j] = CanonRiders(t)
		}
		out[i] = strings.Join(texts, "&")
	}
	return strings.Join(out, ",")
}

func (c *ConstraintVal) refuse(ctx *Ctx) Val {
	out := makeNilErrFull(ctx, c.invalid, c, nil, "constrain", c.reasonDetails())
	out.overKind = c.overKind
	return out
}

// condition: a must's condition, as written while a bound in it reads a kind. One that reads the must's own place waits
// for what the place holds, and a bound in it takes a default there.
func (c *ConstraintVal) condition(ctx *Ctx, arg, peer Val) Val {
	was := c.kept
	c.kept = ""
	defer func(member bool) { ctx.member = member }(ctx.member)
	ctx.member = true
	if !readsPlace(arg, c.path) {
		next := driveArg(ctx, cloneAt(arg, arg.vpath(), true))
		// A must over a path that waits for its own condition lends it: what one requires, the other does.
		for ctx.awaits && pendingMust(next) && readsPath(arg) {
			next = next.(*ConstraintVal).pending.args[0]
		}
		if !overOpen(next, false) {
			return next
		}
		if ctx.settle || ctx.awaits {
			c.kept = "data"
		}
		return arg
	}
	c.kept = "place"
	// Another check says nothing of the place.
	if _, check := peer.(*ConstraintVal); check && "" != was {
		c.kept = was
	}
	if !ctx.settle {
		return arg
	}
	at := c.placed(ctx, peer)
	if nil == at {
		return arg
	}
	drive := func(at Val) Val {
		a := cloneAt(arg, arg.vpath(), true)
		return ctx.holdCall(c.path, at, nil, func() Val { return driveArg(ctx, a) })
	}
	// A trial that a member refuses returns from inside it, so the place is put back for the reading that counts.
	saved, trial, judged, slot := ctx.err, ctx.trial, ctx.judged, ctx.slot
	ctx.err, ctx.trial, ctx.judged = []*NilVal{}, false, true
	tried := drive(at)
	ctx.err, ctx.trial, ctx.judged, ctx.slot = saved, trial, judged, slot
	over := overOpen(tried, true)
	if over && !generates(at) {
		c.kept = "data"
		return arg
	}
	// What it reads is refused where it stands, and once is enough.
	if !over && holdsNil(at, conflictNil) && (DONE != tried.Dc() || holdsNil(tried, nil)) {
		c.kept = ""
		return top()
	}
	if !over && DONE != tried.Dc() && (nil == peer || isTop(peer)) {
		return arg
	}
	c.kept = ""
	if over {
		at = taken(at)
	}
	return drive(at)
}

// placed: the map, list or scalar a must stands beside, which is the one it meets or what its meet holds, with what
// stands beside that.
func (c *ConstraintVal) placed(ctx *Ctx, peer Val) Val {
	ctx.readsAt("\x01" + strings.Join(c.path, "\x00"))
	beside := ctx.besideAt[strings.Join(c.path, "\x00")]
	at := peer
	if nil == at || isTop(at) {
		if at = beside.lit; nil == at {
			at = beside.data
		}
	}
	if _, scalar := at.(*ScalarVal); nil == at || !isBag(at) && !scalar {
		return nil
	}
	if nil == beside.data || beside.data == at {
		return at
	}
	if met := trialUnify(ctx, clonePath(at, at.vpath()), clonePath(beside.data, beside.data.vpath())); nil != met {
		return met
	}
	return at
}

// taken: a place as generation writes it, each default in it taken.
func taken(v Val) Val {
	value := effectiveScrutinee(v)
	switch t := clonePath(value, value.vpath()).(type) {
	case *MapVal:
		for _, k := range t.keys {
			t.peg[k] = taken(t.peg[k])
		}
		return t
	case *ListVal:
		for i, m := range t.peg {
			t.peg[i] = taken(m)
		}
		return t
	}
	return value
}

// drovenArgs: what a check that waits read in a pass.
type drovenArgs struct {
	pass *passReads
	root Val
	at   []string
	view []any
	args []Val
}

// heldView: what a check's reading turns on beside the tree, so one pass reads it again where a default holds another
// arm over it.
func (c *ConstraintVal) heldView(ctx *Ctx) []any {
	return ctx.view([]string{strings.Join(c.path, "\x00")})
}

// aheadArgs: what a path copied to a check's place, kept while a call in it waits for all to settle.
type aheadArgs struct {
	at   []string
	args []Val
}

// awaitsData: whether the data may still give the values a check was refused for want of, and one the peer takes.
func (c *ConstraintVal) awaitsData(written, read []Val, peer Val) bool {
	c.admits = nil
	if !slices.ContainsFunc(written, readsField) ||
		slices.ContainsFunc(read, func(a Val) bool {
			// No data gives a path back to where it stands a value.
			_, back := a.(*RecurseVal)
			return back || generates(a) && defaulted(a)
		}) {
		return false
	}
	atom := c.pending.atom
	over, met := mayTake(atom, read), mayBe(peer)
	admits, named := peerKinds[atom]
	if !named {
		admits, met = over, orders(met)
	}
	if none(over) || none(narrow(admits, met)) {
		return false
	}
	c.admits = admits
	return true
}

// mayTake: the kinds a check's arguments may still turn out to be, of those it takes.
func mayTake(atom string, read []Val) []string {
	var over []string
	for _, a := range read {
		if need, named := argKinds[atom]; named {
			over = narrow(over, narrow(mayBe(a), need))
		} else {
			over = narrow(over, orders(mayBe(a)))
		}
	}
	return over
}

func (c *ConstraintVal) settle(peer Val, ctx *Ctx) Val {
	settled, moved := true, false
	if "must" != c.pending.atom {
		c.kept = ""
	}
	if nil != ctx.loops && !ctx.member && !slices.Contains(c.path, "&") {
		if nil != c.ownRead(c.path, nil) {
			*ctx.loops = append(*ctx.loops, c)
		}
	}
	args := make([]Val, 0, len(c.pending.args))
	// A check that waits is met again beside each term of its meet, and reads once for them all.
	drove := c.drove
	if !ctx.awaits || nil == ctx.pass || nil != drove && (drove.pass != ctx.pass || drove.root != ctx.root ||
		!slices.Equal(drove.at, c.path) || !slices.Equal(drove.view, c.heldView(ctx))) {
		drove = nil
	}
	var ahead []Val
	if ctx.awaits && nil != c.ahead && slices.Equal(c.ahead.at, c.path) {
		ahead = c.ahead.args
	}
	copied := make([]bool, len(c.pending.args))
	// A check that waits is read where it's written, so a path to one is left as it stands.
	behind := false
	slot, member := ctx.slot, ctx.member
	// What an argument reads is copied to the place, and doesn't stand there.
	ctx.member = true
	for i, arg := range c.pending.args {
		// Driving a list or map moves it.
		ctx.slot = slot
		next := arg
		waits := ctx.awaits && readsWaiting(ctx, arg, "must" == c.pending.atom && 0 == i)
		behind = behind || waits
		if nil != drove {
			next = drove.args[i]
		} else if waits {
			next = arg
		} else if "rest" == c.pending.atom && 0 < i {
			next = coverArg(ctx, arg, c.path)
		} else if ("nof" == c.pending.atom && 0 < i) || "when" == c.pending.atom || "rest" == c.pending.atom ||
			("contains" == c.pending.atom && 0 == i) {
			next = trialArg(ctx, arg)
		} else if DONE != arg.Dc() {
			if "must" == c.pending.atom && 0 == i {
				next = c.condition(ctx, arg, peer)
			} else if ctx.awaits {
				copied[i] = isRef(arg)
				if nil != ahead && nil != ahead[i] {
					next = driveArg(ctx, ahead[i])
				} else {
					next = driveArg(ctx, cloneAt(arg, arg.vpath(), true))
				}
			} else {
				next = driveArg(ctx, arg)
			}
		}
		if ctx.keeps && trialAtoms[c.pending.atom] && readsOpen(ctx, arg) {
			next = arg
		}
		settled = settled && DONE == next.Dc() && !starWaits(next) && !awaitsCall(ctx, next, c.path, c.path)
		moved = moved || next.Canon() != arg.Canon()
		args = append(args, next)
	}

	ctx.member = member
	driven := args

	built := makeConstraint(c.pending.atom, args, c.site.sp)
	built.path = cp(c.path)
	built.site.spu = c.site.spu
	built.site.url = c.site.url
	if c.pending.atom != c.srctext() {
		// A check a call left in its own place is shown as that call.
		built.setSrctext(c.srctext())
	}
	built.mtype = c.mtype
	built.mhide = c.mhide

	var open func() []Val
	if ctx.awaits {
		read := c.values(args)
		held := slices.ContainsFunc(read, func(a Val) bool {
			k, ok := a.(*ConstraintVal)
			return ok && "data" == k.kept || isConjunct(a) && overOpen(a, false)
		})
		// An argument waits for a field it reads itself, and for one a check in it reads.
		wrote := c.values(c.pending.args)
		open = func() []Val {
			var out []Val
			for i, a := range read {
				if len(wrote) != len(read) || DONE != a.Dc() || overOpen(a, false) ||
					(!given(a) && (isRef(wrote[i]) || readsOpen(ctx, wrote[i]))) {
					out = append(out, a)
				}
			}
			return out
		}
		if behind || held || (settled && "" != built.invalid && !slices.ContainsFunc(read, Val.Nil) && readsKind(open())) {
			// A path to a check that waits is no argument yet, whatever kinds that check admits.
			if c.awaitsData(wrote, read, peer) || behind ||
				(held && slices.ContainsFunc(c.pending.args, func(a Val) bool { _, ref := a.(*RefVal); return ref })) {
				c.kept, c.late = "data", true
				args, settled, moved = c.pending.args, false, false
			} else if held {
				ctx.awaits = false
				defer func() { ctx.awaits = true }()
				return c.settle(peer, ctx)
			}
		}
		if slices.ContainsFunc(args, func(a Val) bool { return overOpen(a, false) }) {
			c.kept = "data"
		}
		// Kept as read, checks that read each other would double at every pass.
		doubles := false
		for i, a := range args {
			_, choice := a.(*DisjunctVal)
			doubles = doubles || choice && isRef(c.pending.args[i]) && unsettled(a)
		}
		if nil == drove {
			// But for a copy with a call that settling makes: read again, it is the field's own value where the
			// field is written first.
			var keep []Val
			for i, a := range args {
				if !settled && copied[i] && DONE != a.Dc() && holdsStaged(a) {
					if nil == keep {
						keep = make([]Val, len(args))
					}
					keep[i] = a
				}
			}
			c.ahead = nil
			if nil != keep {
				c.ahead = &aheadArgs{c.path, keep}
			}
		}
		// A must's condition is the value at its place, read on from pass to pass.
		if (!settled || doubles) && "must" != c.pending.atom {
			args, settled, moved = c.pending.args, false, false
		}
	}

	waiting := func() *ConstraintVal {
		again := *c
		again.pending = &constraintPending{atom: c.pending.atom, args: args}
		return &again
	}

	if settled {
		built.overKind = "" != built.invalid && readsKind(c.values(args))
		if built.overKind {
			built.never = ctx.awaits && (none(mayTake(c.pending.atom, c.values(args))) || !readsKind(open()))
			built.asked = c.pending.atom + "(" + askedText(c.pending.args) + ")"
		}
		// A bound's residual stands against the top, but a choice in the
		// arguments it reads is no argument; any other peer meets it. So
		// does another atom's whose arguments hold only written nils, which
		// refuses what it meets as one written there does.
		bound := boundAtom(c.pending.atom)
		var out Val = built
		if !((nil == peer || isTop(peer)) &&
			((bound && !holdsChoice(byValue(c.pending.atom, atomArgs(c.pending.atom, args)))) || (!bound && writtenNilsOnly(args)))) {
			out = built.Unify(peer, ctx)
		}
		return rereadCall(out, args, peer, func() Val { return waiting() }, c.pending.atom)
	}

	// Settled, a path that leads below the check's own place is the schema's error: no argument supplies a member.
	if ctx.settle && ("when" == c.pending.atom || "nof" == c.pending.atom) && (nil == peer || isTop(peer)) {
		for _, a := range driven {
			if stray := strictStray(a, c.path); nil != stray {
				return makeNilErr(ctx, "no_path", stray, nil)
			}
		}
	}

	c.notdone()

	// Where nothing moved the atom is still this one, so a meet beside
	// another waiting atom sees no progress, not a new term. A check that
	// waits for the data never moves.
	if !moved {
		built = c
	} else if nil == built.pending {
		built = waiting()
	}
	built.drove = nil
	built.awaited = ctx.awaits
	built.behind = behind
	if ctx.awaits && "must" != built.pending.atom {
		built.drove = &drovenArgs{ctx.pass, ctx.root, built.path, built.heldView(ctx), driven}
	}
	if nil == peer || isTop(peer) {
		return built
	}
	// No scalar has members, whatever the check waits for.
	if _, ok := peer.(*ScalarVal); ok && ctx.awaits && ctx.settle && "contains" == c.pending.atom {
		return built.fail(ctx, peer)
	}
	out := newConjunct([]Val{built, peer})
	out.path = cp(c.path)
	return out
}

func (c *ConstraintVal) checkMusts(peer Val, ctx *Ctx) Val {
	return c.checkMustsFinal(peer, ctx, true)
}

// checkMustsFinal refuses at the meet only on a conflict, which no later
// member can retract, and holds the settled value to the admission trial.
func (c *ConstraintVal) checkMustsFinal(peer Val, ctx *Ctx, final bool) Val {
	for _, m := range c.musts {
		trial := &Ctx{}
		if nil != ctx {
			ctx.trialsOf()
			t := *ctx
			t.err = nil
			t.aside = false
			trial = &t
		}
		trial.collect = true
		got := unite(trial, clonePath(m.v, c.path), clonePath(peer, c.path))
		if _, _, ok := sizingResidue(got); ok && !final {
			continue
		}
		if (nil != got && got.Nil()) || 0 < len(trial.err) {
			return c.mustFails(ctx, peer, m)
		}
	}
	if 0 == len(c.musts) || !final {
		return nil
	}
	own, settled := ownJSON(peer, ctx, c.path)
	if !settled {
		return nil
	}
	for _, m := range c.musts {
		admits, ok := admitsSettled(ctx, m.v, peer, own, c.path)
		if !ok {
			return c.overBudget(ctx, peer)
		}
		if !admits {
			return c.mustFails(ctx, peer, m)
		}
	}
	return nil
}

func (c *ConstraintVal) mustFails(ctx *Ctx, peer Val, m constraintMust) Val {
	return makeNilErrFull(ctx, "must", c.at(mustKey(m)), peer, "", map[string]string{
		"message":  m.msg.peg.(string),
		"expected": m.v.Canon(),
		"actual":   peer.Canon(),
	})
}

// admit checks membership: the peer scalar passes every part of the
// residual, or the meet is a located conflict.
func (c *ConstraintVal) admit(peer *ScalarVal, ctx *Ctx) Val {
	// No scalar has members, so a `unique()` residual admits none -- and
	// neither does a `unique(k)` one, for the same reason.
	if c.uniq || 0 < len(c.uniqBy)+len(c.contains) {
		return c.fail(ctx, peer)
	}
	// A path value holds what reads its spelling until it settles (decision 23).
	if KindPath == peer.kind && !c.nonEmpty {
		if by, refused := stateRefuser(c, peer); !refused || nil != by {
			return c.holdOn(peer, ctx)
		}
	}
	return c.check(peer, ctx)
}

func (c *ConstraintVal) check(peer *ScalarVal, ctx *Ctx) Val {
	by, refused := stateRefuser(c, peer)
	if refused || (c.nonEmpty && KindPath == peer.kind) || (c.pathKind && KindPath != peer.kind) {
		return c.fail(ctx, peer, by)
	}
	if c.plainString() {
		peer = peer.withNonEmpty()
	}
	if c.emptyOk {
		peer = peer.withEmpty()
	}
	if nil != c.count {
		n, sized := sizeOf(peer)
		if !sized {
			return c.fail(ctx, peer)
		}
		if short, refused := stateRefuser(c.count, countVal(n)); refused {
			return c.fail(ctx, peer, short)
		}
	}
	for _, f := range c.fmts {
		if why := formatWhy(f, peer.peg.(string)); "" != why {
			return makeNilErrFull(ctx, "parse_failed", c.at("fmt:"+f.src), peer, "parse",
				map[string]string{"reason": why})
		}
	}
	if bad := c.checkMusts(peer, ctx); nil != bad {
		return bad
	}
	if bad := c.checkNofs(peer, ctx); nil != bad {
		return bad
	}
	if bad := c.checkWhens(peer, ctx); nil != bad {
		return bad
	}
	return peer
}

func (c *ConstraintVal) holdOn(peer *ScalarVal, ctx *Ctx) Val {
	own := c
	if c.pathKind {
		state := c.cloneState()
		state.pathKind = false
		if nil == c.lo && nil == c.hi && 0 == len(c.neqs)+len(c.res)+len(c.fmts) {
			state.domain = ""
		}
		own = c.finish(state, ctx, c).(*ConstraintVal)
	}
	held, refused := heldOf(ctx, peer.heldBy, own)
	if nil != refused {
		return refused
	}
	out := *peer
	out.heldBy = held
	return &out
}

// meetHeld is each residual a path value holds, met once.
func (c *ConstraintVal) meetHeld(peer *ConstraintVal, ctx *Ctx) (*ConstraintVal, Val) {
	if c.Canon() == peer.Canon() {
		return c, nil
	}
	met := c.meetConstraint(peer, ctx)
	if mc, ok := met.(*ConstraintVal); ok {
		return mc, nil
	}
	return nil, met
}

// refusalOf is what refuses the address a held path value spells, if anything does.
func (c *ConstraintVal) refusalOf(peer *ScalarVal, ctx *Ctx) *NilVal {
	bare := *peer
	bare.heldBy = nil
	cctx := &Ctx{}
	if nil != ctx {
		ctx.trialsOf()
		t := *ctx
		t.err = nil
		t.aside = false
		cctx = &t
	}
	cctx.collect = true
	n, _ := c.check(&bare, cctx).(*NilVal)
	return n
}

// checkWhens holds the peer to the branch its condition picks; a branch
// not written passes.
func (c *ConstraintVal) checkWhens(peer Val, ctx *Ctx) Val {
	if 0 == len(c.whens) {
		return nil
	}
	own, ok := ownJSON(peer, ctx, c.path)
	if !ok {
		return nil
	}
	for _, w := range c.whens {
		holds, ok := admitsSettled(ctx, w.c, peer, own, c.path)
		branch, taken, said := w.e, "else", "does not admit"
		if holds {
			branch, taken, said = w.t, "then", "admits"
		}
		admitted := true
		if ok && nil != branch {
			admitted, ok = admitsSettled(ctx, branch, peer, own, c.path)
		}
		if !ok {
			return c.overBudget(ctx, peer)
		}
		if !admitted {
			return makeNilErrFull(ctx, "when", c.at("when:"+whenCanon(w)), peer, "", map[string]string{
				"expected":  whenCanon(w),
				"actual":    peer.Canon(),
				"branch":    taken,
				"condition": said,
			})
		}
	}
	return nil
}

// checkRests holds every member no cover evaluates to the atom's own
// schema: a cover whose condition admits the settled peer
// evaluates each member its keys or members schema admits.
func (c *ConstraintVal) checkRests(bag Val, optional []string, peer Val, ctx *Ctx) Val {
	if 0 == len(c.rests) {
		return nil
	}
	own, ok := ownJSON(peer, ctx, c.path)
	keys, members := emittedEntries(bag, optional, ctx)
	if !ok || nil == members {
		return nil
	}
	admits := func(trial, v Val, json any) (bool, bool) {
		if nil == trial {
			return false, true
		}
		return admitsSettled(ctx, trial, v, json, c.path)
	}
	for _, r := range c.rests {
		applying := []*MapVal{}
		for _, cv := range r.covers {
			m := cv.(*MapVal)
			holds, ok := true, true
			if cond, has := m.peg["if"]; has {
				holds, ok = admits(cond, peer, own)
			}
			if !ok {
				return c.overBudget(ctx, peer)
			}
			if holds {
				applying = append(applying, m)
			}
		}
		for i, member := range members {
			mown, _ := ownJSON(member, ctx, c.path)
			covered, ok := false, true
			for _, m := range applying {
				covered, ok = admits(m.peg["keys"], newString(keys[i]), keys[i])
				if ok && !covered {
					covered, ok = admits(m.peg["members"], member, mown)
				}
				if !ok || covered {
					break
				}
			}
			if ok && !covered {
				covered, ok = admits(r.t, member, mown)
			}
			if !ok {
				return c.overBudget(ctx, peer)
			}
			if !covered {
				return makeNilErrFull(ctx, "rest", c.at("rest:"+restCanon(r)), peer, "", map[string]string{
					"expected": restCanon(r),
					"actual":   peer.Canon(),
					"key":      keys[i],
				})
			}
		}
	}
	return nil
}

// checkNofs tries every branch against the settled peer: the number
// that admit it must be one the count admits.
func (c *ConstraintVal) checkNofs(peer Val, ctx *Ctx) Val {
	if 0 == len(c.nofs) {
		return nil
	}
	own, ok := ownJSON(peer, ctx, c.path)
	if !ok {
		return nil
	}
	for _, n := range c.nofs {
		k, tried := 0, 0
		said := make([]string, len(n.cs))
		for i, b := range n.cs {
			said[i] = b.Canon() + " untried"
		}
		for "some" == countSpan(n.count, k, k+len(n.cs)-tried) {
			b := n.cs[tried]
			admits, ok := admitsSettled(ctx, b, peer, own, c.path)
			if !ok {
				return c.overBudget(ctx, peer)
			}
			said[tried] = b.Canon() + " refuses"
			if admits {
				k++
				said[tried] = b.Canon() + " admits"
			}
			tried++
		}
		open := len(n.cs) - tried
		if "none" == countSpan(n.count, k, k+open) {
			admitted := strconv.Itoa(k)
			if 0 < open {
				admitted += " to " + strconv.Itoa(k+open)
			}
			return makeNilErrFull(ctx, "nof", c.at("nof:"+nofCanon(n)), peer, "", map[string]string{
				"expected": nofCanon(n),
				"actual":   peer.Canon(),
				"count":    countCanon(n.count),
				"admitted": admitted,
				"branches": strings.Join(said, "; "),
			})
		}
	}
	return nil
}

func (c *ConstraintVal) settleContainer(bag Val, ctx *Ctx) Val {
	var optional []string
	if m, ok := bag.(*MapVal); ok {
		optional = m.optional
	}
	return c.admitContainerFinal(bag, optional, ctx, bag, true)
}

func (c *ConstraintVal) admitContainer(
	bag Val, optional []string, ctx *Ctx, peer Val) Val {
	return c.admitContainerFinal(bag, optional, ctx, peer, false)
}

func (c *ConstraintVal) admitContainerFinal(
	bag Val, optional []string, ctx *Ctx, peer Val, final bool) Val {
	// A scalar-domain residual has no reading over a container.
	if "" != c.domain {
		return c.fail(ctx, peer)
	}
	// Not yet settled: the container, or an optional child, may still
	// resolve, so the member set is not final. Defer rather than decide
	// — the same discipline OpBaseVal follows for a non-concrete operand.
	// At generation nothing more arrives, and what never settled is
	// read as it stands.
	if !containerSettled(bag) && !final {
		c.dc = 0
		return newConjunct([]Val{c, peer})
	}

	if bad := c.checkMustsFinal(peer, ctx, final); nil != bad {
		return bad
	}
	if final {
		if bad := c.checkNofs(peer, ctx); nil != bad {
			return bad
		}
		if bad := c.checkWhens(peer, ctx); nil != bad {
			return bad
		}
		if bad := c.checkRests(bag, optional, peer, ctx); nil != bad {
			return bad
		}
	}

	if !c.uniq && 0 == len(c.uniqBy)+len(c.contains) && nil == c.count {
		if final || 0 == c.bandBs() {
			return peer
		}
		return c.hold(peer)
	}

	members := emittedMembers(bag, optional, ctx)
	if nil == members {
		if final {
			return peer
		}
		return c.hold(peer)
	}

	n := len(members)
	if nil != c.count {
		// The provisional half, a lower bound still short, is decided
		// only when nothing more can arrive: a refusal at generation and
		// a residue before it.
		if by, refused := stateRefuser(provisional(c.count, final), countVal(n)); refused {
			return c.fail(ctx, peer, by)
		}
	}

	if c.uniq {
		seen := map[string]bool{}
		for _, m := range members {
			key := m.Canon()
			if seen[key] {
				return c.fail(ctx, peer, "uniq")
			}
			seen[key] = true
		}
	}

	for _, k := range c.contains {
		matches, ok := containsMatches(ctx, k, members, c.path)
		if !ok {
			return c.overBudget(ctx, peer)
		}
		if !stateAdmits(provisional(k.count, final), countVal(len(matches))) {
			return c.fail(ctx, peer, "contains:"+containsCanon(k))
		}
	}

	for _, field := range c.uniqBy {
		seen := map[string]bool{}
		for _, m := range members {
			mv, ok := m.(*MapVal)
			if !ok {
				return c.fail(ctx, peer, "by:"+field)
			}
			at, has := mv.peg[field]
			if !has {
				return c.fail(ctx, peer, "by:"+field)
			}
			key := at.Canon()
			if seen[key] {
				return c.fail(ctx, peer, "by:"+field)
			}
			seen[key] = true
		}
	}

	// WHAT IS LEFT IS PROVISIONAL, so the atom stays on the value. A
	// lower bound already met is the one reading that cannot be undone,
	// and an atom holding nothing else is spent: that is when it goes.
	spent := final || (0 == c.bandBs()+len(c.contains) && !c.uniq && 0 == len(c.uniqBy) &&
		(nil == c.count ||
			(nil == c.count.hi && 0 == len(c.count.neqs)+len(c.count.mults) &&
				stateAdmits(c.count, countVal(n)))))
	if spent {
		return peer
	}
	return c.hold(peer)
}

func (c *ConstraintVal) hold(peer Val) Val {
	c.dc = DONE
	held := newConjunct([]Val{c, peer})
	held.dc = DONE
	return held
}

func (c *ConstraintVal) meetKind(peer *ScalarKindVal, ctx *Ctx) Val {
	if KindPath == peer.kind {
		if c.emptyOk {
			return makeNilErr(ctx, "empty_domain", peer, c)
		}
		if ("" != c.domain && "string" != c.domain) || c.nonEmpty {
			return c.fail(ctx, peer)
		}
		if c.pathKind {
			return c
		}
		merged := c.cloneState()
		merged.domain = "string"
		merged.pathKind = true
		return c.finish(merged, ctx, peer)
	}
	if KindString == peer.kind && c.pathKind {
		return c.fail(ctx, peer)
	}
	// A scalar type has no members or text for the other atoms to read,
	// and a length only where its entry gives one.
	if t := typeOfKind(peer.kind); nil != t {
		if t.name == c.domain {
			return c
		}
		if "" != c.domain || (nil != c.count && nil == t.size) || c.uniq ||
			0 < len(c.uniqBy)+len(c.contains) {
			return c.fail(ctx, peer)
		}
		merged := c.cloneState()
		merged.domain = t.name
		return c.finish(merged, ctx, peer)
	}
	switch peer.kind {
	case KindNumber, KindString:
		d := "number"
		if KindString == peer.kind {
			d = "string"
		}
		nonEmpty := c.nonEmpty || KindString == peer.kind
		plain := c.plainString() || (KindString == peer.kind && !peer.emptyOk)
		emptyOk := !plain && (c.emptyOk || peer.emptyOk)
		if d == c.domain && nonEmpty == c.nonEmpty && emptyOk == c.emptyOk {
			return c
		}
		if "" != c.domain && d != c.domain {
			return c.fail(ctx, peer)
		}
		merged := c.cloneState()
		merged.domain = d
		merged.nonEmpty = nonEmpty
		merged.emptyOk = emptyOk
		return c.finish(merged, ctx, peer)
	case KindBoolean:
		// A Band B atom asserts nothing about a kind it does not test, so
		// the boolean kind stays beside a residual that holds only those.
		if "" == c.domain && nil == c.count && !c.uniq &&
			0 == len(c.uniqBy)+len(c.contains) {
			return c.beside(peer)
		}
	case KindInteger, KindFloat, KindBigInteger, KindBigDecimal:
		if "" != c.domain && "number" != c.domain {
			return c.fail(ctx, peer)
		}
		if KindTop != c.kind && c.kind != peer.kind {
			return c.fail(ctx, peer)
		}
		merged := c.cloneState()
		merged.domain = "number"
		merged.kind = peer.kind
		return c.finish(merged, ctx, peer)
	}
	return c.fail(ctx, peer)
}

// meetConstraint: interval intersection, exclusion union, kind union —
// then the eager emptiness rules.
func (c *ConstraintVal) meetConstraint(peer *ConstraintVal, ctx *Ctx) Val {
	if "" != peer.invalid {
		return peer.refuse(ctx)
	}
	if "" != c.domain && "" != peer.domain && c.domain != peer.domain {
		return c.fail(ctx, peer)
	}
	if KindTop != c.kind && KindTop != peer.kind && c.kind != peer.kind {
		return c.fail(ctx, peer)
	}
	if (c.pathKind && peer.nonEmpty) || (c.nonEmpty && peer.pathKind) {
		return c.fail(ctx, peer)
	}
	if (c.pathKind && peer.emptyOk) || (c.emptyOk && peer.pathKind) {
		return makeNilErr(ctx, "empty_domain", peer, c)
	}

	merged := c.cloneState()
	if "" == merged.domain {
		merged.domain = peer.domain
	}
	if KindTop == merged.kind {
		merged.kind = peer.kind
	}
	merged.lo, merged.los = splitBounds(meetBounds(merged.domain, append(c.sideBounds(true), peer.sideBounds(true)...), true))
	merged.hi, merged.his = splitBounds(meetBounds(merged.domain, append(c.sideBounds(false), peer.sideBounds(false)...), false))
	merged.neqs = dedupSortedNeqs(merged.domain, append(append([]*ScalarVal{}, c.neqs...), peer.neqs...))
	merged.mults = dedupMults(append(append([]*ScalarVal{}, c.mults...), peer.mults...))
	merged.res = dedupSortedRes(append(append([]constraintRe{}, c.res...), peer.res...))
	merged.fmts = dedupSortedFormats(append(append([]constraintFormat{}, c.fmts...), peer.fmts...))
	// `len(c1) & len(c2)` is `len(c1 & c2)`: the count atom reuses the
	// numeric algebra recursively, over the counts rather than the
	// values.
	switch {
	case nil == c.count:
		merged.count = peer.count
	case nil == peer.count:
		merged.count = c.count
	default:
		merged.count = meetCount(c.count, peer.count)
	}
	// `unique()` is idempotent: two of them are one.
	merged.uniq = c.uniq || peer.uniq
	merged.uniqBy = mergeUniqBy(c.uniqBy, peer.uniqBy)
	merged.musts = append(append([]constraintMust{}, c.musts...), peer.musts...)
	merged.nofs = mergeNofs(append(append([]constraintNof{}, c.nofs...), peer.nofs...))
	merged.whens = mergeWhens(append(append([]constraintWhen{}, c.whens...), peer.whens...))
	merged.contains = mergeContains(append(append([]constraintContains{}, c.contains...), peer.contains...))
	merged.rests = mergeRests(append(append([]constraintRest{}, c.rests...), peer.rests...))
	merged.nonEmpty = c.nonEmpty || peer.nonEmpty
	merged.emptyOk = !c.plainString() && !peer.plainString() && (c.emptyOk || peer.emptyOk)
	merged.pathKind = c.pathKind || peer.pathKind
	merged.sites = map[any]site{}
	for _, side := range []*ConstraintVal{peer, c} {
		for k, s := range side.partSites() {
			merged.sites[k] = s
		}
	}

	return c.finish(merged, ctx, peer)
}

// plainString: it met a `string` that no `empty()` stood beside, which
// refuses "".
func (c *ConstraintVal) plainString() bool {
	return c.nonEmpty && !c.emptyOk
}

// allowEmpty is the meet with `empty()`: a string residual, which admits
// "" unless it has met a plain `string`.
func (c *ConstraintVal) allowEmpty(ctx *Ctx, peer Val) Val {
	if ("" != c.domain && "string" != c.domain) || KindTop != c.kind || c.pathKind {
		return makeNilErr(ctx, "empty_domain", peer, c)
	}
	if (c.emptyOk || c.nonEmpty) && "string" == c.domain {
		return c
	}
	merged := c.cloneState()
	merged.domain = "string"
	merged.emptyOk = true
	return c.finish(merged, ctx, peer)
}

// finish applies the eager emptiness rules and builds the merged
// residual (a NEW value; residuals are immutable).
func (c *ConstraintVal) finish(state *ConstraintVal, ctx *Ctx, peer Val) Val {
	if stateEmpty(state) {
		return c.fail(ctx, peer)
	}

	state.dc = DONE
	state.path = cp(c.path)
	// The whole site, so a report frames the residual at its atom.
	state.site.sp = c.site.sp
	state.site.spu = c.site.spu
	state.site.url = c.site.url
	state.site.src = c.site.src
	return state
}

func (c *ConstraintVal) overBudget(ctx *Ctx, peer Val) Val {
	budget := trialBudget
	if nil != ctx && 0 != ctx.budgetTrials {
		budget = ctx.budgetTrials
	}
	return makeNilErrFull(ctx, "trial_budget", c, peer, "", map[string]string{
		"budget": strconv.Itoa(budget),
	})
}

func (c *ConstraintVal) fail(ctx *Ctx, peer Val, part ...any) Val {
	pcanon := ""
	if nil != peer {
		pcanon = peer.Canon()
	}
	var at Val = c
	if 0 < len(part) {
		at = c.at(part[0])
	}
	return makeNilErrFull(ctx, "constraint", at, peer, "", map[string]string{
		"expected": c.Canon(),
		"actual":   pcanon,
	})
}

// at is the residual, sited where the part that refused was written.
func (c *ConstraintVal) at(part any) Val {
	s, ok := c.sites[part]
	if !ok {
		return c
	}
	out := *c
	out.site = s
	return &out
}

// partSites is each part of a residual with the call it came from: its
// own record where it has met another, else the residual's own site.
func (c *ConstraintVal) partSites() map[any]site {
	parts := []any{}
	for _, b := range append(c.sideBounds(true), c.sideBounds(false)...) {
		parts = append(parts, b)
	}
	for _, v := range append(append([]*ScalarVal{}, c.neqs...), c.mults...) {
		parts = append(parts, v)
	}
	for _, r := range c.res {
		parts = append(parts, "re:"+r.src)
	}
	for _, f := range c.fmts {
		parts = append(parts, "fmt:"+f.src)
	}
	if nil != c.count {
		for _, b := range []*constraintBound{c.count.lo, c.count.hi} {
			if nil != b {
				parts = append(parts, b)
			}
		}
		for _, v := range append(append([]*ScalarVal{}, c.count.neqs...), c.count.mults...) {
			parts = append(parts, v)
		}
	}
	if c.uniq {
		parts = append(parts, "uniq")
	}
	for _, f := range c.uniqBy {
		parts = append(parts, "by:"+f)
	}
	for _, m := range c.musts {
		parts = append(parts, mustKey(m))
	}
	for _, n := range c.nofs {
		parts = append(parts, "nof:"+nofCanon(n))
	}
	for _, w := range c.whens {
		parts = append(parts, "when:"+whenCanon(w))
	}
	for _, k := range c.contains {
		parts = append(parts, "contains:"+containsCanon(k))
	}
	for _, r := range c.rests {
		parts = append(parts, "rest:"+restCanon(r))
	}
	out := map[any]site{}
	for _, p := range parts {
		s, ok := c.sites[p]
		if !ok {
			s = c.site
		}
		out[p] = s
	}
	return out
}

func mustKey(m constraintMust) string {
	return "must:" + m.v.Canon() + "\x00" + m.msg.Canon()
}

// provisional is a count with its lower bound dropped until nothing more
// can arrive.
func provisional(count *ConstraintVal, final bool) *ConstraintVal {
	if final {
		return count
	}
	noLo := *count
	noLo.lo = nil
	return &noLo
}

// cloneState is a fresh residual carrying this one's fields (bounds
// and exclusions share pointers; they are immutable).
func (c *ConstraintVal) cloneState() *ConstraintVal {
	out := &ConstraintVal{
		domain:  c.domain,
		kind:    c.kind,
		lo:      c.lo,
		hi:      c.hi,
		los:     c.los,
		his:     c.his,
		neqs:    append([]*ScalarVal{}, c.neqs...),
		mults:   append([]*ScalarVal{}, c.mults...),
		res:     append([]constraintRe{}, c.res...),
		fmts:    append([]constraintFormat{}, c.fmts...),
		count:   c.count,
		uniq:    c.uniq,
		uniqBy:  append([]string{}, c.uniqBy...),
		musts:   append([]constraintMust{}, c.musts...),
		nofs:    append([]constraintNof{}, c.nofs...),
		whens:   append([]constraintWhen{}, c.whens...),
		clash:   c.clash,
		invalid: c.invalid,
	}
	out.invalidWhy, out.overKind, out.never, out.asked = c.invalidWhy, c.overKind, c.never, c.asked
	out.contains = append([]constraintContains{}, c.contains...)
	out.rests = append([]constraintRest{}, c.rests...)
	out.nonEmpty = c.nonEmpty
	out.emptyOk = c.emptyOk
	out.pathKind = c.pathKind
	out.sites = c.sites
	out.dc = DONE
	return out
}

// reasonDetails carries the portable-subset refusal reason into the
// hint as {reason}; every other invalid code has no detail to inject.
func (c *ConstraintVal) reasonDetails() map[string]string {
	if "" == c.invalidWhy {
		return nil
	}
	return map[string]string{"reason": c.invalidWhy}
}

func dedupSortedFormats(fmts []constraintFormat) []constraintFormat {
	sorted := append([]constraintFormat{}, fmts...)
	sort.SliceStable(sorted, func(i, j int) bool {
		return sorted[i].src < sorted[j].src
	})
	out := []constraintFormat{}
	for _, f := range sorted {
		if 0 == len(out) || out[len(out)-1].src != f.src {
			out = append(out, f)
		}
	}
	return out
}

func dedupSortedRes(res []constraintRe) []constraintRe {
	sorted := append([]constraintRe{}, res...)
	sort.SliceStable(sorted, func(i, j int) bool {
		return sorted[i].src < sorted[j].src
	})
	out := []constraintRe{}
	for _, r := range sorted {
		if 0 == len(out) || out[len(out)-1].src != r.src {
			out = append(out, r)
		}
	}
	return out
}

// Canon renders the fixed canonical atom order: kind, lower bound,
// upper bound, neq (arguments sorted), re, length, unique. Reparses to a
// conjunct of atoms that normalises back to this exact residual.
func (c *ConstraintVal) Canon() string {
	if nil != c.pending {
		// A pending atom renders its call, a count's branches sorted.
		as := make([]string, len(c.pending.args))
		for i, a := range c.pending.args {
			as[i] = CanonRiders(a)
		}
		if "nof" == c.pending.atom && 1 < len(as) {
			sort.Strings(as[1:])
		}
		return c.pending.atom + "(" + strings.Join(as, ",") + ")"
	}
	if "" != c.asked {
		return c.asked
	}
	parts := []string{}
	if KindTop != c.kind {
		parts = append(parts, c.kind.String())
	} else if c.pathKind {
		parts = append(parts, "path")
	} else if "string" == c.domain && (c.nonEmpty ||
		(nil == c.lo && nil == c.hi && 0 == len(c.neqs) && 0 == len(c.res)+len(c.fmts) && !c.emptyOk)) {
		parts = append(parts, "string")
	} else if "number" == c.domain && nil == c.lo && nil == c.hi &&
		0 == len(c.neqs)+len(c.mults) {
		parts = append(parts, "number")
	} else if typedDomain(c.domain) && nil == c.lo && nil == c.hi && 0 == len(c.neqs) {
		parts = append(parts, c.domain)
	}
	for _, b := range c.sideBounds(true) {
		a := "min("
		if b.open {
			a = "above("
		}
		parts = append(parts, a+b.v.Canon()+")")
	}
	for _, b := range c.sideBounds(false) {
		a := "max("
		if b.open {
			a = "below("
		}
		parts = append(parts, a+b.v.Canon()+")")
	}
	if 0 < len(c.neqs) {
		ns := make([]string, len(c.neqs))
		for i, n := range c.neqs {
			ns[i] = n.Canon()
		}
		parts = append(parts, "neq("+strings.Join(ns, ",")+")")
	}
	for _, m := range c.mults {
		parts = append(parts, "mulof("+m.Canon()+")")
	}
	for _, r := range c.res {
		parts = append(parts, "re("+r.v.Canon()+")")
	}
	for _, f := range c.fmts {
		parts = append(parts, "format("+f.v.Canon()+")")
	}
	if nil != c.count {
		parts = append(parts, "len("+c.count.Canon()+")")
	}
	if c.uniq {
		parts = append(parts, "unique()")
	}
	for _, key := range c.uniqBy {
		parts = append(parts, "unique("+jsonString(key)+")")
	}
	for _, k := range c.contains {
		parts = append(parts, containsCanon(k))
	}
	for _, m := range c.musts {
		parts = append(parts, "must("+CanonRiders(m.v)+","+m.msg.Canon()+")")
	}
	for _, n := range c.nofs {
		parts = append(parts, nofCanon(n))
	}
	for _, w := range c.whens {
		parts = append(parts, whenCanon(w))
	}
	for _, r := range c.rests {
		parts = append(parts, restCanon(r))
	}
	if c.emptyOk {
		parts = append(parts, "empty()")
	}
	if 0 == len(parts) {
		// Raw invalid atom: render the call so the error frame shows it.
		return "constraint()"
	}
	return strings.Join(parts, "&")
}

func (c *ConstraintVal) Gen(ctx *Ctx) (any, error) {
	// A residual constraint is not a concrete value (mirrors the TS
	// FeatureVal no_gen family; the bag level reports mapval_no_gen).
	return nil, residueErr(ctx, c, "no_gen")
}

func atomArgs(atom string, args []Val) []Val {
	if ("neq" == atom || bandB[atom]) && 1 == len(args) {
		if lv, ok := args[0].(*ListVal); ok {
			return lv.peg
		}
	}
	return args
}

func canonSorted(vals []Val) []Val {
	sorted := append([]Val{}, vals...)
	sort.SliceStable(sorted, func(i, j int) bool {
		return CanonRiders(sorted[i]) < CanonRiders(sorted[j])
	})
	return sorted
}

// settledTrials lists the trial schemas of the settled Band B atoms.
func (c *ConstraintVal) settledTrials() []Val {
	out := []Val{}
	for _, n := range c.nofs {
		out = append(out, n.cs...)
	}
	for _, w := range c.whens {
		out = append(out, w.c, w.t)
		if nil != w.e {
			out = append(out, w.e)
		}
	}
	for _, k := range c.contains {
		out = append(out, k.c)
	}
	for _, r := range c.rests {
		out = append(append(out, r.t), r.covers...)
	}
	return out
}

// canonUnique sorts by canon and keeps each canon once.
func canonUnique(vals []Val) []Val {
	out := []Val{}
	for _, v := range canonSorted(vals) {
		if 0 == len(out) || CanonRiders(out[len(out)-1]) != CanonRiders(v) {
			out = append(out, v)
		}
	}
	return out
}

// mergeRests keeps each canon once, as mergeNofs does.
func mergeRests(rests []constraintRest) []constraintRest {
	byCanon := map[string]constraintRest{}
	keys := []string{}
	for _, r := range rests {
		key := restCanon(r)
		if _, has := byCanon[key]; !has {
			keys = append(keys, key)
		}
		byCanon[key] = r
	}
	sort.Strings(keys)
	out := make([]constraintRest, len(keys))
	for i, key := range keys {
		out[i] = byCanon[key]
	}
	return out
}

func restCanon(r constraintRest) string {
	parts := []string{CanonRiders(r.t)}
	for _, cv := range r.covers {
		parts = append(parts, CanonRiders(cv))
	}
	return "rest(" + strings.Join(parts, ",") + ")"
}

// mergeContains keeps each canon once, as mergeNofs does.
func mergeContains(cs []constraintContains) []constraintContains {
	byCanon := map[string]constraintContains{}
	keys := []string{}
	for _, k := range cs {
		key := containsCanon(k)
		if _, has := byCanon[key]; !has {
			keys = append(keys, key)
		}
		byCanon[key] = k
	}
	sort.Strings(keys)
	out := make([]constraintContains, len(keys))
	for i, key := range keys {
		out[i] = byCanon[key]
	}
	return out
}

// containsCanon leaves out a count of at least one, the default.
func containsCanon(k constraintContains) string {
	c := k.count
	one := nil != c.lo && !c.lo.open && 0 == cmpNumeric(c.lo.v, countVal(1)) &&
		nil == c.hi && 0 == len(c.neqs)+len(c.mults)
	if one {
		return "contains(" + CanonRiders(k.c) + ")"
	}
	return "contains(" + CanonRiders(k.c) + "," + countCanon(c) + ")"
}

func atLeastOne() *ConstraintVal {
	out := &ConstraintVal{
		domain: "number",
		lo:     &constraintBound{v: countVal(1), open: false},
	}
	out.dc = DONE
	return out
}

// containsMatches lists the members the trial schema admits, each
// settled member tried alone; ok is false once the trial budget is spent.
func containsMatches(ctx *Ctx, k constraintContains, members []Val, path []string) ([]Val, bool) {
	out := []Val{}
	for _, m := range members {
		own, settled := ownJSON(m, ctx, path)
		admits, ok := false, true
		if settled {
			admits, ok = admitsSettled(ctx, k.c, m, own, path)
		}
		if !ok {
			return nil, false
		}
		if admits {
			out = append(out, m)
		}
	}
	return out, true
}

// countSpan says whether the count admits every number from lo to hi,
// none of them, or some.
func countSpan(count *ConstraintVal, lo, hi int) string {
	yes := 0
	for n := lo; n <= hi; n++ {
		if stateAdmits(count, countVal(n)) {
			yes++
		}
	}
	if hi-lo+1 == yes {
		return "all"
	}
	if 0 == yes {
		return "none"
	}
	return "some"
}

// mergeWhens keeps each canon once, as mergeNofs does.
func mergeWhens(whens []constraintWhen) []constraintWhen {
	byCanon := map[string]constraintWhen{}
	keys := []string{}
	for _, w := range whens {
		k := whenCanon(w)
		if _, has := byCanon[k]; !has {
			keys = append(keys, k)
		}
		byCanon[k] = w
	}
	sort.Strings(keys)
	out := make([]constraintWhen, len(keys))
	for i, k := range keys {
		out[i] = byCanon[k]
	}
	return out
}

func whenCanon(w constraintWhen) string {
	parts := []string{CanonRiders(w.c), CanonRiders(w.t)}
	if nil != w.e {
		parts = append(parts, CanonRiders(w.e))
	}
	return "when(" + strings.Join(parts, ",") + ")"
}

// mergeNofs keeps each canon once: equal counts over one value are one
// check.
func mergeNofs(nofs []constraintNof) []constraintNof {
	byCanon := map[string]constraintNof{}
	keys := []string{}
	for _, n := range nofs {
		k := nofCanon(n)
		if _, has := byCanon[k]; !has {
			keys = append(keys, k)
		}
		byCanon[k] = n
	}
	sort.Strings(keys)
	out := make([]constraintNof, len(keys))
	for i, k := range keys {
		out[i] = byCanon[k]
	}
	return out
}

// countCanon writes a count bare where it is one integer, as `nof(1, …)`
// reads.
func countCanon(c *ConstraintVal) string {
	if nil != c.lo && nil != c.hi && !c.lo.open && !c.hi.open &&
		0 == cmpNumeric(c.lo.v, c.hi.v) {
		return c.lo.v.Canon()
	}
	k := c.cloneState()
	k.kind = KindTop
	return k.Canon()
}

// nofCanon sorts: a branch can settle after the atom sorted it.
func nofCanon(n constraintNof) string {
	branches := []string{}
	for _, b := range n.cs {
		branches = append(branches, CanonRiders(b))
	}
	sort.Strings(branches)
	return "nof(" + strings.Join(append([]string{countCanon(n.count)}, branches...), ",") + ")"
}

// nofCounts reports which counts, from none to every branch, a nof atom
// admits.
func nofCounts(n constraintNof) []bool {
	out := make([]bool, len(n.cs)+1)
	for i := range out {
		out[i] = stateAdmits(n.count, countVal(i))
	}
	return out
}

// pendingNof is a count still waiting on its branches, as the count it
// will be, where the count itself has settled.
func pendingNof(p *constraintPending) (constraintNof, bool) {
	if nil == p || "nof" != p.atom || DONE != p.args[0].Dc() {
		return constraintNof{}, false
	}
	arg := countArgState(p.args[0])
	if nil == arg {
		return constraintNof{}, false
	}
	return constraintNof{count: meetCount(countBase(), arg), cs: canonSorted(p.args[1:])}, true
}

// coverArg settles a cover record of rest() member by member, each a
// trial schema at the atom's path, so the record is never a value.
func coverArg(ctx *Ctx, arg Val, path []string) Val {
	m, ok := arg.(*MapVal)
	if !ok {
		return trialArg(ctx, arg)
	}
	if DONE == m.Dc() {
		return m
	}
	out := &MapVal{keys: append([]string{}, m.keys...), peg: map[string]Val{},
		spread: m.spread, optional: append([]string{}, m.optional...)}
	out.site, out.path = m.site, m.path
	done := true
	for _, k := range m.keys {
		at := m.peg[k]
		if DONE != at.Dc() {
			at = instanceClone(at, nil)
			setPaths(at, path)
		}
		out.peg[k] = trialArg(ctx, at)
		done = done && DONE == out.peg[k].Dc()
	}
	if done {
		out.dc = DONE
	}
	return out
}

// trialArg settles a trial schema apart from the document: one that
// conflicts admits nothing, while any other failure is the document's.
func trialArg(ctx *Ctx, arg Val) Val {
	if DONE == arg.Dc() && !starWaits(arg) {
		return arg
	}
	tctx := trialCtx(ctx)
	tctx.untaken, tctx.checkArg, tctx.aside = ctx.untaken, true, ctx.aside
	tctx.member = true
	next := driveArg(tctx, arg)
	conflicts := 0 < len(tctx.err)
	for _, e := range tctx.err {
		conflicts = conflicts && "conflict" == codeClass(e.why)
	}
	if !conflicts {
		for _, e := range tctx.err {
			ctx.adderr(e)
		}
		if next.Nil() {
			return next
		}
		return rideOn(ctx, next, arg, nil)
	}
	return newNil("nof")
}

func readsPlace(v Val, place []string) bool {
	var kids []Val
	switch t := v.(type) {
	case *RefVal:
		at := t.peg
		if !t.absolute {
			rp := t.plainRefPath()
			if nil == rp {
				return false
			}
			at = make([]any, len(rp))
			for i, s := range rp {
				at[i] = s
			}
		}
		if len(at) < len(place) {
			return false
		}
		for i, s := range place {
			if p, ok := at[i].(string); !ok || p != s {
				return false
			}
		}
		return true
	case *MapVal:
		for _, k := range t.keys {
			kids = append(kids, t.peg[k])
		}
	case *ListVal:
		kids = t.peg
	case *DisjunctVal:
		kids = t.peg
	case *ConjunctVal:
		kids = t.peg
	case *FuncVal:
		kids = t.peg
	case *PlusOpVal:
		kids = t.peg
	case *ConstraintVal:
		if nil != t.pending {
			kids = t.pending.args
		}
	}
	return slices.ContainsFunc(kids, func(c Val) bool { return nil != c && readsPlace(c, place) })
}

// readsField: whether it reads a path to a field, whose value the data may give, unlike a name's.
func readsField(v Val) bool {
	return holdsPath(v, func(t *RefVal) bool { _, named := t.aliasKey(); return !named })
}

// ownRead: the path a waiting check reads a place by itself: a member's schema and a bag step into what they hold. With a
// context, a match that the schema settles there stands for the result it takes.
func (c *ConstraintVal) ownRead(place []string, ctx *Ctx) *RefVal {
	if nil == c.pending {
		return nil
	}
	args := c.pending.args
	switch c.pending.atom {
	case "rest":
		args = nil
	case "contains":
		args = args[1:]
	}
	var own *RefVal
	var visit func(t Val) bool
	visit = func(t Val) bool {
		stands := false
		switch n := t.(type) {
		case *RefVal:
			if nil == own && n.readsAt(place) {
				own = n
			}
		case *ConstraintVal:
			if nil == own {
				own = n.ownRead(place, ctx)
			}
			stands = true
		case *MapVal, *ListVal:
			stands = true
		case *FuncVal:
			if nil != ctx && selects(n) && DONE != n.Dc() {
				var taken Val
				if taken, stands = matchSettledOn(ctx, n); stands && !taken.Nil() {
					walkVals(taken, visit, map[Val]bool{})
				}
			}
		}
		return nil == own && !stands
	}
	for _, arg := range args {
		walkVals(arg, visit, map[Val]bool{})
	}
	return own
}

// readsAt: whether the path names this very place.
func (rv *RefVal) readsAt(place []string) bool {
	if !readsPlace(rv, place) {
		return false
	}
	return len(place) == len(rv.peg) && rv.absolute || len(place) == len(rv.plainRefPath())
}

// readsWaiting: whether a path in what is written, but for a name's, leads to a check that waits and stands beside no map.
// A must() that `tries` it takes another must() as its condition.
func readsWaiting(ctx *Ctx, v Val, tries bool) bool {
	waits, tctx := false, trialCtx(ctx)
	// What a template requires settles only when read, so its check waits for its fields alone.
	var lead func(t Val) bool
	expects := false
	lead = func(t Val) bool {
		stands := false
		switch n := t.(type) {
		case *ConstraintVal:
			stands = true
			waits = waits || nil != n.pending && !(tries && "must" == n.pending.atom) &&
				(!expects || slices.ContainsFunc(n.pending.args, func(arg Val) bool { return readsOpen(ctx, arg) }))
		case *MapVal, *ListVal, *DisjunctVal:
			stands = true
		case *ConjunctVal:
			stands = slices.ContainsFunc(n.peg, isBag)
		case *ExpectVal:
			expects = true
		}
		return !waits && !stands
	}
	var visit func(t Val) bool
	visit = func(t Val) bool {
		stands := false
		switch n := t.(type) {
		case *RefVal:
			if _, named := n.aliasKey(); !named {
				expects = false
				walkVals(n.find(tctx, true), lead, map[Val]bool{})
			}
		case *ConstraintVal, *MapVal, *NilVal:
			stands = true
		case *FuncVal:
			if stands = selects(n) && DONE != n.Dc(); stands {
				choice, _ := matchParts(n.peg)
				taken, _ := matchSettledOn(tctx, n)
				for _, read := range append(slices.Clone(choice), taken) {
					walkVals(read, visit, map[Val]bool{})
				}
			}
		}
		return !waits && !stands
	}
	walkVals(v, visit, map[Val]bool{})
	return waits
}

// readsOpen: whether a field read outside every check in what is written has no value yet, looked up as driving it
// doubles by level.
func readsOpen(ctx *Ctx, v Val) bool {
	open, tctx := false, trialCtx(ctx)
	walkVals(v, func(t Val) bool {
		_, check := t.(*ConstraintVal)
		ref, field := t.(*RefVal)
		if field {
			_, named := ref.aliasKey()
			field = !named
		}
		if field && !open {
			at := ref.find(tctx, true)
			open = nil == at || !given(at)
		}
		return !open && !field && !check
	}, map[Val]bool{})
	return open
}

// mayBe: the kinds a value may still turn out to be, nil where that is any.
func mayBe(v Val) []string {
	switch t := v.(type) {
	case *PrefVal:
		return mayBe(t.peg)
	case *ExpectVal:
		return mayBe(t.peg)
	case *DisjunctVal:
		out := []string{}
		for _, m := range t.peg {
			arm := mayBe(m)
			if nil == arm {
				return nil
			}
			out = append(out, arm...)
		}
		return out
	case *ConjunctVal:
		var out []string
		for _, m := range t.peg {
			out = narrow(out, mayBe(m))
		}
		return out
	case *MapVal, *ListVal, *MapKindVal, *ListKindVal:
		return []string{"bag"}
	case *ConstraintVal:
		if nil != t.admits {
			return t.admits
		}
		if t.pathKind {
			return []string{"path"}
		}
		if "" != t.domain {
			return []string{t.domain}
		}
	case *ScalarKindVal:
		return []string{kindName(t.kind)}
	case *ScalarVal:
		return []string{kindName(t.kind)}
	}
	return nil
}

func kindName(k Kind) string {
	if t := typeOfKind(k); nil != t {
		return t.name
	}
	switch k {
	case KindString:
		return "string"
	case KindPath:
		return "path"
	case KindBoolean, KindNull:
		return "none"
	}
	return "number"
}

func none(kinds []string) bool { return nil != kinds && 0 == len(kinds) }

func narrow(a, b []string) []string {
	if nil == a {
		return b
	}
	if nil == b {
		return a
	}
	out := []string{}
	for _, k := range a {
		if slices.Contains(b, k) {
			out = append(out, k)
		}
	}
	return out
}

// orders: text and a path order against each other, and a truth, a null, a map and a list against nothing.
func orders(kinds []string) []string {
	if nil == kinds {
		return nil
	}
	out := []string{}
	for _, k := range kinds {
		if slices.Contains(textKinds, k) {
			out = append(out, textKinds...)
		} else if "none" != k && "bag" != k {
			out = append(out, k)
		}
	}
	return out
}

func holdsNil(v Val, only func(Val) bool) bool {
	if v.Nil() {
		return nil == only || only(v)
	}
	switch t := v.(type) {
	case *MapVal:
		for _, child := range t.peg {
			if holdsNil(child, only) {
				return true
			}
		}
	case *ListVal:
		for _, child := range t.peg {
			if holdsNil(child, only) {
				return true
			}
		}
	case *DisjunctVal:
		for _, child := range t.peg {
			if holdsNil(child, only) {
				return true
			}
		}
	case *ConstraintVal:
		for _, child := range t.asWritten {
			if holdsNil(child, only) {
				return true
			}
		}
	}
	return false
}

func conflictNil(v Val) bool { n, ok := v.(*NilVal); return !ok || "literal_nil" != n.why }

func writtenNilsOnly(args []Val) bool {
	return slices.ContainsFunc(args, func(a Val) bool { return holdsNil(a, nil) }) &&
		!slices.ContainsFunc(args, func(a Val) bool { return holdsNil(a, conflictNil) })
}

// starWaits: a default is done while the value it marks still waits, as on a call (ruling 91).
func starWaits(v Val) bool {
	inner := v
	for {
		p, ok := inner.(*PrefVal)
		if !ok {
			break
		}
		inner = p.peg
	}
	return inner != v && DONE != inner.Dc()
}

func holdsMove(v Val) bool {
	if f, ok := v.(*FuncVal); ok {
		if "move" == f.name {
			return true
		}
		for _, arg := range f.peg {
			if holdsMove(arg) {
				return true
			}
		}
	}
	switch t := v.(type) {
	case *MapVal:
		for _, child := range t.peg {
			if holdsMove(child) {
				return true
			}
		}
	case *ListVal:
		for _, child := range t.peg {
			if holdsMove(child) {
				return true
			}
		}
	case *DisjunctVal:
		for _, child := range t.peg {
			if holdsMove(child) {
				return true
			}
		}
	}
	return false
}

func constraintStateSubsumes(g, s *ConstraintVal) (bool, bool) {
	if 0 < g.bandBs()+len(g.contains) {
		return false, true
	}
	if "" != g.domain && g.domain != s.domain {
		return false, false
	}
	if KindTop != g.kind && g.kind != s.kind {
		return false, false
	}
	// The string-domain flags admit different sets: `path` and `string`
	// are disjoint kinds, and a non-empty general does not cover a
	// specific that admits "".
	if g.pathKind && !s.pathKind {
		return false, false
	}
	if g.nonEmpty && !g.emptyOk && !(s.nonEmpty && !s.emptyOk) {
		return false, false
	}
	d := g.domain
	// Interval containment: each general bound is implied by a specific one
	// on its side, and where the two coincide the general's may not be open.
	for _, lower := range []bool{true, false} {
		for _, gb := range g.sideBounds(lower) {
			implied := false
			for _, sb := range s.sideBounds(lower) {
				c := cmpConstraintVal(d, gb.v, sb.v)
				if !lower {
					c = -c
				}
				implied = implied || (orderPlaces(d, gb.v, sb.v) &&
					(c < 0 || (0 == c && !(gb.open && !sb.open))))
			}
			if !implied {
				return false, false
			}
		}
	}
	// Excluding FEWER values is more general: every general exclusion
	// must be excluded by the specific too.
	for _, n := range g.neqs {
		found := false
		for _, m := range s.neqs {
			if sameConstraintScalar(n, m) {
				found = true
				break
			}
		}
		if !found {
			return false, false
		}
	}
	// A general divisor holds where some specific divisor is its multiple,
	// or where the specific side is integral and 1 is.
	one := newInteger(1)
	for _, a := range g.mults {
		found := integralState(s) && isMultiple(one, a)
		for _, b := range s.mults {
			found = found || isMultiple(b, a)
		}
		if !found {
			return false, false
		}
	}
	// Patterns compare as TEXT sets (the sanctioned approximation).
	for _, r := range g.res {
		found := false
		for _, q := range s.res {
			if q.src == r.src {
				found = true
				break
			}
		}
		if !found {
			return false, false
		}
	}
	for _, f := range g.fmts {
		found := false
		for _, q := range s.fmts {
			found = found || q.src == f.src
		}
		if !found {
			return false, false
		}
	}
	// ... and a general `unique(k)` needs the same key on the specific
	// side: distinctness on `port` says nothing about distinctness on
	// `name`.
	for _, k := range g.uniqBy {
		if !containsString(s.uniqBy, k) {
			return false, false
		}
	}
	if g.uniq && !s.uniq {
		return false, false
	}
	// The count atom reuses this same table over the integer domain.
	if nil != g.count {
		if nil == s.count {
			return false, false
		}
		return constraintStateSubsumes(g.count, s.count)
	}
	return true, false
}

// constraintSubsumesKind: a numeric kind is the residual it names, so a
// general residual is compared with it as with any other.
func constraintSubsumesKind(g *ConstraintVal, k Kind) bool {
	switch k {
	case KindNumber, KindInteger, KindFloat, KindBigInteger, KindBigDecimal:
		s := &ConstraintVal{domain: "number"}
		if KindNumber != k {
			s.kind = k
		}
		ok, _ := constraintStateSubsumes(g, s)
		return ok
	}
	return false
}

func constraintAdmitsScalarQ(g *ConstraintVal, scalar *ScalarVal) (bool, bool) {
	if 0 < g.bandBs() {
		return false, true
	}
	if g.uniq || 0 < len(g.uniqBy)+len(g.contains) {
		return false, false
	}
	text, _ := scalar.peg.(string)
	if n, sized := sizeOf(scalar); nil != g.count && (!sized || !constraintAdmitsSize(g, n)) {
		return false, false
	}
	if (g.pathKind && KindPath != scalar.kind) ||
		(g.nonEmpty && KindPath == scalar.kind) ||
		(g.nonEmpty && !g.emptyOk && KindString == scalar.kind && "" == text) ||
		!stateAdmits(g, scalar) {
		return false, false
	}
	for _, f := range g.fmts {
		if "" != formatWhy(f, text) {
			return false, false
		}
	}
	return true, false
}

func constraintAdmitsSize(g *ConstraintVal, n int) bool {
	return nil == g.count || stateAdmits(g.count, countVal(n))
}

func stateAdmits(s *ConstraintVal, peer *ScalarVal) bool {
	_, refused := stateRefuser(s, peer)
	return !refused
}

// stateRefuser is the part of a state that refuses a scalar: a bound,
// an excluded value, a divisor or a pattern's key; nil with true where
// its domain or kind does; false where nothing does.
func stateRefuser(s *ConstraintVal, peer *ScalarVal) (any, bool) {
	sv, d := orderableScalar(peer)
	if nil == sv {
		// A sizing atom reads no boolean or null, which have no order,
		// length or members; a Band B check reads anything.
		return nil, !("" == s.domain && nil == s.count && !s.uniq && 0 == len(s.uniqBy))
	}
	if "" == s.domain {
		// A residual with no domain admits any scalar its atoms can rule on.
		return nil, false
	}
	if d != s.domain || (KindTop != s.kind && peer.kind != s.kind) {
		return nil, true
	}
	for _, lower := range []bool{true, false} {
		for _, b := range s.sideBounds(lower) {
			cv := cmpConstraintVal(s.domain, peer, b.v)
			if !lower {
				cv = -cv
			}
			if !orderPlaces(s.domain, peer, b.v) || cv < 0 || (0 == cv && b.open) {
				return b, true
			}
		}
	}
	for _, n := range s.neqs {
		if sameConstraintScalar(peer, n) {
			return n, true
		}
	}
	for _, m := range s.mults {
		if !isMultiple(peer, m) {
			return m, true
		}
	}
	for _, r := range s.res {
		if !patternMatches(r.prog, peer.peg.(string)) {
			return "re:" + r.src, true
		}
	}
	return nil, false
}

func stateEmpty(s *ConstraintVal) bool {
	if s.clash {
		return true
	}

	d := s.domain

	// Empty interval, as is a lower bound the order cannot place below an upper.
	for _, lo := range s.sideBounds(true) {
		for _, hi := range s.sideBounds(false) {
			cv := cmpConstraintVal(d, hi.v, lo.v)
			if !orderPlaces(d, lo.v, hi.v) || cv < 0 || (0 == cv && (lo.open || hi.open)) {
				return true
			}
		}
	}

	integral := integralState(s)

	if integral && nil != s.lo && nil != s.hi {
		lo := scaledOfNumeric(s.lo.v)
		hi := scaledOfNumeric(s.hi.v)
		if 0 == lo.inf && 0 == hi.inf {
			n := scaledFloorBig(lo)
			if !scaledIsIntegral(lo) || s.lo.open {
				n.Add(n, oneBig)
			}
			m := scaledFloorBig(hi)
			if s.hi.open && scaledIsIntegral(hi) {
				m.Sub(m, oneBig)
			}
			if m.Cmp(n) < 0 {
				return true
			}
		}
	}

	if KindTop != s.kind && nil != s.lo && nil != s.hi &&
		!s.lo.open && !s.hi.open &&
		0 == cmpConstraintVal(d, s.lo.v, s.hi.v) {
		for _, n := range s.neqs {
			if n.kind == s.kind && 0 == cmpNumeric(n, s.lo.v) {
				return true
			}
		}
	}

	if "number" == d && (nil != s.count || s.uniq || 0 < len(s.uniqBy)) {
		return true
	}
	if "string" == d && (s.uniq || 0 < len(s.uniqBy)) {
		return true
	}
	if typedDomain(d) && (s.uniq || 0 < len(s.uniqBy) ||
		(nil != s.count && nil == scalarTypeNamed(d).size)) {
		return true
	}

	// An empty count residual makes the whole thing empty: no container
	// and no string has a length no integer can take.
	if nil != s.count && stateEmpty(s.count) {
		return true
	}

	return false
}

func countBase() *ConstraintVal {
	return &ConstraintVal{
		domain: "number",
		kind:   KindInteger,
		lo:     &constraintBound{v: countVal(0), open: false},
	}
}

// countVal renders a count as a Val, so the count residual can be
// applied by exactly the same membership function as any other numeric
// residual.
func countVal(n int) *ScalarVal {
	return newInteger(int64(n))
}

func meetCount(a, b *ConstraintVal) *ConstraintVal {
	kind := a.kind
	out := &ConstraintVal{
		domain: "number",
		kind:   kind,
		lo:     tighterBound("number", a.lo, b.lo, true),
		hi:     tighterBound("number", a.hi, b.hi, false),
		neqs: dedupSortedNeqs("number",
			append(append([]*ScalarVal{}, a.neqs...), b.neqs...)),
		mults: dedupMults(append(append([]*ScalarVal{}, a.mults...), b.mults...)),
		clash: a.clash || b.clash ||
			(KindTop != a.kind && KindTop != b.kind && a.kind != b.kind),
	}
	out.dc = DONE
	return out
}

func countArgState(arg Val) *ConstraintVal {
	if sv, d := orderableScalar(arg); nil != sv && "number" == d {
		out := &ConstraintVal{
			domain: "number",
			lo:     &constraintBound{v: sv, open: false},
			hi:     &constraintBound{v: sv, open: false},
		}
		out.dc = DONE
		return out
	}

	if cv, ok := arg.(*ConstraintVal); ok {
		// A pattern, a sizing atom or a string bound inside a count is
		// not a count constraint at all, and neither is a broken one.
		if "" != cv.invalid || 0 < len(cv.res) || cv.uniq ||
			0 < len(cv.uniqBy) || nil != cv.count ||
			"number" != cv.domain {
			return nil
		}
		out := &ConstraintVal{
			domain: "number",
			kind:   cv.kind,
			lo:     cv.lo,
			hi:     cv.hi,
			neqs:   append([]*ScalarVal{}, cv.neqs...),
			mults:  append([]*ScalarVal{}, cv.mults...),
		}
		out.dc = DONE
		return out
	}

	if kv, ok := arg.(*ScalarKindVal); ok {
		switch kv.kind {
		case KindNumber:
			out := &ConstraintVal{domain: "number"}
			out.dc = DONE
			return out
		case KindInteger, KindFloat, KindBigInteger, KindBigDecimal:
			out := &ConstraintVal{domain: "number", kind: kv.kind}
			out.dc = DONE
			return out
		}
		return nil
	}

	return nil
}

func containerSettled(bag Val) bool {
	// The bag's OWN done-counter is enough: MapVal.Unify/ListVal.Unify
	// set it from the AND over their children, so an unsettled child
	// already leaves the bag unsettled. Walking the children again would
	// be a second, drifting copy of that rule.
	return DONE == bag.Dc()
}

// bagChildren lists a map's children in code-point key order (Go keeps
// insertion order in `keys`, JavaScript hoists integer-like keys, and a
// duplicate report must name the same pair in both) or a list's in
// index order.
func bagChildren(bag Val) []Val {
	if m, ok := bag.(*MapVal); ok {
		keys := append([]string(nil), m.keys...)
		sort.Strings(keys)
		out := make([]Val, 0, len(keys))
		for _, k := range keys {
			out = append(out, m.peg[k])
		}
		return out
	}
	return bag.(*ListVal).peg
}

// bagKeys lists a bag's member keys in the same order bagChildren lists
// its children, so the optional test can be applied per child.
func bagKeys(bag Val) []string {
	if m, ok := bag.(*MapVal); ok {
		keys := append([]string(nil), m.keys...)
		sort.Strings(keys)
		return keys
	}
	keys := make([]string, len(bag.(*ListVal).peg))
	for i := range keys {
		keys[i] = strconv.Itoa(i)
	}
	return keys
}

func emittedMembers(bag Val, optional []string, ctx *Ctx) []Val {
	_, out := emittedEntries(bag, optional, ctx)
	return out
}

// emittedEntries is the members generation emits, each with its key, a
// list's as its index. A bag marked itself, as a definition read at its
// own path is, counts all.
func emittedEntries(bag Val, optional []string, ctx *Ctx) ([]string, []Val) {
	lifted := bag.markedType() || bag.markedHide()
	children := bagChildren(bag)
	keys := bagKeys(bag)
	out := []Val{}
	outKeys := []string{}

	m, _ := bag.(*MapVal)
	for i, child := range children {
		if (!lifted && (child.markedType() || child.markedHide())) || (nil != m && m.isAliasKey(keys[i])) {
			continue
		}

		opt := false
		for _, o := range optional {
			if o == keys[i] {
				opt = true
				break
			}
		}

		if !genable(child) {
			if opt {
				continue
			}
			return nil, nil
		}

		// Generation decides in an isolated collect context, so an
		// unresolved inner value neither raises here nor pollutes the
		// caller's errors — the same isolation MapVal.Gen uses for an
		// optional child.
		gctx := &Ctx{}
		if nil != ctx {
			ctx.trialsOf()
			c2 := *ctx
			c2.err = nil
			gctx = &c2
		}
		gctx.collect = true
		gctx.plain = true

		cv, err := child.Gen(gctx)
		// A required member that fails is a member: its own failure is
		// the finding, so the count does not decide on the members that
		// remain.
		if nil == cv && !opt && (nil != err || 0 < len(gctx.err)) {
			return nil, nil
		}
		if nil != err || nil == cv {
			// A child that generates nothing contributes nothing --
			// except a JSON null, which is a member like any other.
			if nil == err && nil == cv && gensNull(gctx, child) {
				out = append(out, child)
				outKeys = append(outKeys, keys[i])
			}
			continue
		}
		if opt && isEmptyGen(cv) {
			continue
		}

		out = append(out, child)
		outKeys = append(outKeys, keys[i])
	}

	return outKeys, out
}

func orderPlaces(domain string, a, b *ScalarVal) bool {
	t := scalarTypeNamed(domain)
	return nil == t || nil == t.ordered || t.ordered(a.peg.(string), b.peg.(string))
}

func (c *ConstraintVal) sideBounds(lower bool) []*constraintBound {
	one, more := c.hi, c.his
	if lower {
		one, more = c.lo, c.los
	}
	if nil == one {
		return nil
	}
	return append([]*constraintBound{one}, more...)
}

// meetBounds keeps all the bounds the order cannot place against each other.
func meetBounds(domain string, bs []*constraintBound, lower bool) []*constraintBound {
	out := []*constraintBound{}
	for _, b := range bs {
		looser := false
		for _, k := range out {
			looser = looser || (orderPlaces(domain, k.v, b.v) && tighterBound(domain, k, b, lower) == k)
		}
		if !looser {
			kept := []*constraintBound{}
			for _, k := range out {
				if !orderPlaces(domain, k.v, b.v) {
					kept = append(kept, k)
				}
			}
			out = append(kept, b)
		}
	}
	sort.SliceStable(out, func(i, j int) bool {
		if c := cmpConstraintVal(domain, out[i].v, out[j].v); 0 != c {
			return c < 0
		}
		return out[i].v.peg.(string) < out[j].v.peg.(string)
	})
	return out
}

func splitBounds(bs []*constraintBound) (*constraintBound, []*constraintBound) {
	switch len(bs) {
	case 0:
		return nil, nil
	case 1:
		return bs[0], nil
	}
	return bs[0], bs[1:]
}

func tighterBound(domain string, a, b *constraintBound, lower bool) *constraintBound {
	if nil == a {
		return b
	}
	if nil == b {
		return a
	}
	cv := cmpConstraintVal(domain, a.v, b.v)
	if 0 != cv {
		if (lower && 0 < cv) || (!lower && cv < 0) {
			return a
		}
		return b
	}
	if a.open != b.open {
		if a.open {
			return a
		}
		return b
	}
	if "number" == domain && towerRank(b.v) < towerRank(a.v) {
		return b
	}
	// Spellings at one place in a type's order: canon writes the one that
	// sorts first.
	if typedDomain(domain) && b.v.peg.(string) < a.v.peg.(string) {
		return b
	}
	return a
}

// dedupSortedNeqs sorts excluded scalars for canon (numeric: by point
// then tower rank; string: code-point order) and drops identity
// duplicates.
// dedupMults sorts divisors by the value they show and keeps one value
// once: the atoms accumulate, and no least common multiple is synthesised.
func dedupMults(ms []*ScalarVal) []*ScalarVal {
	sorted := append([]*ScalarVal{}, ms...)
	sort.SliceStable(sorted, func(i, j int) bool {
		if c := cmpScaled(scaledOfShown(sorted[i]), scaledOfShown(sorted[j])); 0 != c {
			return c < 0
		}
		return towerRank(sorted[i]) < towerRank(sorted[j])
	})
	out := []*ScalarVal{}
	for i, m := range sorted {
		if 0 == i || 0 != cmpScaled(scaledOfShown(sorted[i-1]), scaledOfShown(m)) {
			out = append(out, m)
		}
	}
	return out
}

func isMultiple(peer, d *ScalarVal) bool {
	return scaledIsMultiple(scaledOfShown(peer), scaledOfShown(d))
}

// integralState: an integer leaf, or a whole divisor, whose multiples are
// whole. A double shows a whole number exactly when it is one.
func integralState(s *ConstraintVal) bool {
	if KindInteger == s.kind || KindBigInteger == s.kind {
		return true
	}
	for _, m := range s.mults {
		if scaledIsIntegral(scaledOfShown(m)) {
			return true
		}
	}
	return false
}

func dedupSortedNeqs(domain string, neqs []*ScalarVal) []*ScalarVal {
	sorted := append([]*ScalarVal{}, neqs...)
	sort.SliceStable(sorted, func(i, j int) bool {
		cv := cmpConstraintVal(domain, sorted[i], sorted[j])
		if 0 != cv {
			return cv < 0
		}
		if "number" == domain {
			return towerRank(sorted[i]) < towerRank(sorted[j])
		}
		return sorted[i].peg.(string) < sorted[j].peg.(string)
	})
	out := []*ScalarVal{}
	for _, n := range sorted {
		if 0 == len(out) || !sameConstraintScalar(out[len(out)-1], n) {
			out = append(out, n)
		}
	}
	return out
}

func mergeUniqBy(a, b []string) []string {
	if 0 == len(a) && 0 == len(b) {
		return nil
	}
	seen := map[string]bool{}
	out := []string{}
	for _, k := range append(append([]string{}, a...), b...) {
		if !seen[k] {
			seen[k] = true
			out = append(out, k)
		}
	}
	sort.Strings(out)
	return out
}

func containsString(xs []string, want string) bool {
	for _, x := range xs {
		if x == want {
			return true
		}
	}
	return false
}
