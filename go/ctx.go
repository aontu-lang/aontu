/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"maps"
	"slices"
	"strings"
)

// A path a match result not taken holds, and the place it names (ruling 107).
type untakenRef struct {
	ref *RefVal
	to  []string
}

// Ctx carries unification state: the root Val, for paths, and the collected errors.
type Ctx struct {
	root Val
	src  string
	// The entry source's display name in an error's frame; empty renders <no-file>.
	file      string
	texts     map[string]string
	err       []*NilVal
	depth     int             // unite recursion depth (cycle guard)
	cc        int             // current fixpoint pass (for late-resolving funcs)
	tooDeep   map[string]int  // the least level at which a definition met with a value ran past the depth budget in this pass
	ways      map[wayKey]bool // whether a value read in this pass leads back to the target it was read by
	bodies    map[string]Val  // each definition unfolded in this pass, as it stood when it first was
	trial     bool
	matchRead bool
	fixroot   Val
	ownroot   Val
	names     Val
	// lifting: the recursions a level of which is being lifted, before any data.
	lifting []string
	settle  bool
	// still: a settling pass changed nothing, so what still waits, waits for nothing.
	still bool
	// aside: only a copy reads what stands here, a declaration's body or one a type() or a hide() marks.
	aside bool
	// tmpl: templates meet, so what a path within them names stands at a member, not here.
	tmpl bool
	// judged: a verdict is on the schema as written, so what only a copy reads counts in it too.
	judged bool
	// awaits: the data are still to come, or meet the schema here, so a check over a field with no value waits for one.
	awaits bool
	// finds: the trials a member is being found by.
	finds []foundTrial
	// member: a schema is tried, so what a check in it reads stands beside it, and leads back to nothing.
	member bool
	// loops: the checks that read their own places, while the schema stands alone.
	loops *[]*ConstraintVal
	// keeps: what a check tries stays as written while a field it reads has no value.
	keeps    bool
	vars     map[string]Val // user-provided variables, resolved by $name
	collect  bool
	dropped  bool
	probe    bool
	snapmap  map[string]Val
	untaken  map[string]untakenRef
	trialRun bool
	checkArg bool
	slot     []string

	toward *towardData

	tableNames map[string]bool
	refused    *refusedAt

	// Generation: its container's place, whether it only reads, whether a null was written.
	at        []string
	plain     bool
	wroteNull bool

	argsnap bool
	argseen bool
	feeds   []string

	budgetPasses int
	budgetDepth  int
	budgetAlias  int
	budgetTrials int
	budgetRange  int

	trials *trialState

	prov *Provenance

	reads map[string]bool

	// Whether the container at a place is a map, as it unifies or a generator makes it.
	keyed map[string]bool

	// The first element of each list that could still be absent, by the list's place.
	undecided map[string]int

	// Each maybe() being read, and whether the read came back to it.
	asking map[string]bool

	// The arm a disjunction holds at a path, with the peer it meets.
	armAt     map[string]heldArm
	meetsHeld []string

	// The place of the call whose argument is read: an arm written there stands at no place of the document.
	callAt []string

	// What a selection reads beside itself at its place.
	besideAt map[string]besideTerms

	// Set while a default's value is read, which one still to come could overrule.
	starred bool

	// The other terms of a meet at a path, one of which is read apart from them.
	restAt map[string][]Val

	// Which of these is held now.
	heldNow *int

	// A default read as it stands alone.
	apart bool

	// The places read so far, in order, and what the paths of this pass read.
	log  *[]string
	pass *passReads
}

// What a value read when it met top in a pass, and what was held above that: with the same held there, it stands.
type met struct {
	pass    *passReads
	root    Val
	at, own []string
	trial   bool
	places  []string
	errs    []*NilVal
	end     int
	view    []any
}

// One reading of a written path at a place, still being made while `met` is unset, and the maybe()s it began under.
type reading struct {
	root  Val
	asked map[string]bool
	met   *met
	val   Val
	errs  []*NilVal
	back  *NilVal
}

// What the paths of a pass read, by the path as written and its place.
type passReads struct{ taken map[readingKey][]*reading }

type readingKey struct {
	ref               *RefVal
	mtype, mhide      bool
	hideFound, copied bool
	template          bool
	rxc               int
	at, own           string
}

const refusedMark = "\x04"

// Whether a refused cycle is recorded where the errors go now.
func (c *Ctx) stands(cycle *NilVal) bool {
	stands := slices.Contains(c.err, cycle)
	if stands {
		c.readsAt(refusedMark)
	}
	return stands
}

// The refused cycles a reading that gathers its own errors begins with, since they stand around it.
func (c *Ctx) around() []*NilVal {
	return slices.DeleteFunc(slices.Clone(c.err), func(e *NilVal) bool {
		return "unify_cycle" != e.why && (nil == c.trials || e != c.trials.cycle)
	})
}

func (c *Ctx) begins(cc int) {
	c.cc, c.tooDeep, c.pass = cc, map[string]int{}, &passReads{taken: map[readingKey][]*reading{}}
	if nil == c.log {
		c.log = &[]string{}
	}
}

func (c *Ctx) readsAt(path string) {
	if nil != c.log {
		*c.log = append(*c.log, path)
	}
}

// How far the log of places read has come.
func (c *Ctx) mark() int {
	if nil == c.log {
		c.begins(c.cc)
	}
	return len(*c.log)
}

// What was read from a point on, each place once, and the errors recorded. A refused cycle depends on how deep it was
// met, so what met one is kept for no more than who asks next, with all the same held.
func (c *Ctx) metSince(from int, at, own []string, errs []*NilVal) *met {
	seen, places := map[string]bool{}, []string{refusedMark}
	if !c.refusedSince(from) {
		places = []string{}
		for _, to := range (*c.log)[from:] {
			if !seen[to] {
				seen[to] = true
				places = append(places, to)
			}
		}
		*c.log = append((*c.log)[:from], places...)
	}
	return &met{c.pass, c.root, at, own, nil == c.untaken, places, slices.Clone(errs), len(*c.log), c.view(places)}
}

func (c *Ctx) refusedSince(from int) bool { return slices.Contains((*c.log)[from:], refusedMark) }

func isRefused(places []string) bool { return 0 < len(places) && refusedMark == places[0] }

func (c *Ctx) metAgain(m *met, at, own []string) bool {
	if nil == m || m.pass != c.pass || m.root != c.root || !slices.Equal(m.at, at) || !slices.Equal(m.own, own) ||
		m.trial && nil != c.untaken || isRefused(m.places) && m.end != len(*c.log) ||
		slices.ContainsFunc(m.errs, func(e *NilVal) bool { return !slices.Contains(c.err, e) }) ||
		!slices.Equal(m.view, c.view(m.places)) {
		return false
	}
	if isRefused(m.places) {
		return true
	}
	*c.log = append(*c.log, m.places...)
	for _, to := range m.places {
		if at, back := strings.CutPrefix(to, "\x03"); back && c.isAsking(at) {
			c.asking[at] = true
		}
	}
	return true
}

// What a reading of these places depends on beside the tree: how the context reads, and what is held above them, or all
// that is held where a refused cycle stands for them.
func (c *Ctx) view(places []string) []any {
	above := func(key string) bool {
		return "" == key ||
			slices.ContainsFunc(places, func(to string) bool { return strings.HasPrefix(to, key+"\x00") })
	}
	out := []any{c.settle, c.still, c.aside, c.tmpl, c.judged, c.starred, c.apart, strings.Join(c.lifting, "\x01"), c.argsnap, c.argseen, c.checkArg, c.member,
		strings.Join(c.callAt, "\x00"), strings.Join(c.meetsHeld, "\x01"), c.matchRead, strings.Join(c.feeds, "\x00")}
	if isRefused(places) {
		return append(out, c.heldNow)
	}
	for _, to := range places {
		if at, asks := strings.CutPrefix(to, "\x02"); asks {
			_, asking := c.asking[at]
			out = append(out, asking)
		}
	}
	for _, key := range slices.Sorted(maps.Keys(c.armAt)) {
		if above(key) {
			out = append(out, key, c.armAt[key])
		}
	}
	for _, key := range slices.Sorted(maps.Keys(c.restAt)) {
		if above(key) {
			out = append(out, key)
			for _, term := range c.restAt[key] {
				out = append(out, term)
			}
		}
	}
	for _, key := range slices.Sorted(maps.Keys(c.besideAt)) {
		if slices.Contains(places, "\x01"+key) {
			out = append(out, key, c.besideAt[key])
		}
	}
	return out
}

// The data a place's own terms are held apart from, and a literal among them.
type besideTerms struct{ data, lit Val }

type heldArm struct {
	arm, peer Val
	own       bool
}

func (c *Ctx) holdArm(path []string, arm, peer Val, own bool, fn func() Val) Val {
	if nil != c.callAt {
		return fn()
	}
	saved, was := c.armAt, c.heldNow
	c.heldNow = new(int)
	c.armAt = make(map[string]heldArm, len(saved)+1)
	for k, v := range saved {
		c.armAt[k] = v
	}
	if isTop(peer) {
		peer = nil
	}
	c.armAt[strings.Join(path, "\x00")] = heldArm{arm, peer, own}
	defer func() { c.armAt, c.heldNow = saved, was }()
	return fn()
}

func (c *Ctx) holdCall(path []string, arm, peer Val, fn func() Val) Val {
	if nil != c.callAt {
		return fn()
	}
	defer func() { c.callAt = nil }()
	return c.holdArm(path, arm, peer, true, func() Val {
		c.callAt = cp(path)
		return fn()
	})
}

func (c *Ctx) setAside(fn func() Val) Val {
	saved := c.aside
	c.aside = true
	defer func() { c.aside = saved }()
	return fn()
}

func (c *Ctx) setTmpl(fn func() Val) Val {
	saved, settle, still := c.tmpl, c.settle, c.still
	c.tmpl, c.settle, c.still = true, false, false
	defer func() { c.tmpl, c.settle, c.still = saved, settle, still }()
	return c.setAside(fn)
}

func (c *Ctx) holdStar(fn func() Val) Val {
	saved := c.starred
	c.starred = true
	defer func() { c.starred = saved }()
	return fn()
}

func (c *Ctx) holdRest(path []string, terms []Val, fn func() Val) Val {
	rest := slices.DeleteFunc(slices.Clone(terms), isTop)
	if 0 == len(rest) {
		return fn()
	}
	saved, was := c.restAt, c.heldNow
	c.heldNow = new(int)
	c.restAt = maps.Clone(saved)
	if nil == c.restAt {
		c.restAt = map[string][]Val{}
	}
	key := strings.Join(path, "\x00")
	c.restAt[key] = slices.Concat(c.restAt[key], rest)
	defer func() { c.restAt, c.heldNow = saved, was }()
	return fn()
}

func (c *Ctx) holdBeside(path []string, data, lit Val, fn func() Val) Val {
	saved, was := c.besideAt, c.heldNow
	c.heldNow = new(int)
	key := strings.Join(path, "\x00")
	if nil == data {
		data = saved[key].data
	}
	if nil == data {
		data = saved[key].lit
	}
	c.besideAt = maps.Clone(saved)
	if nil == c.besideAt {
		c.besideAt = map[string]besideTerms{}
	}
	c.besideAt[key] = besideTerms{data, lit}
	defer func() { c.besideAt, c.heldNow = saved, was }()
	return fn()
}

func (c *Ctx) budgeted(t *TrustOptions) *Ctx {
	if nil != t {
		c.budgetPasses = t.Budget.Passes
		c.budgetDepth = t.Budget.Depth
		c.budgetAlias = t.Budget.Alias
		c.budgetTrials = t.Budget.Trials
		c.budgetRange = t.Budget.Range
	}
	return c
}

// trialState is one evaluation's admission trials and their verdicts.
type trialState struct {
	n      int
	memo   map[string]bool
	ranged int

	// How often the depth was refused (cycles counts those it spares too), the last refusal, and each definition's.
	spent   int
	cycles  int
	cycle   *NilVal
	cycleOf map[string]*NilVal
}

// trialsOf makes the state on first use. A copy shares what is there, so each site asks for it before it copies.
func (c *Ctx) trialsOf() *trialState {
	if nil == c.trials {
		c.trials = &trialState{memo: map[string]bool{}, cycleOf: map[string]*NilVal{}}
	}
	return c.trials
}

func (c *Ctx) adderr(n *NilVal) {
	if n.primary == nil {
		n.primary = n
	}
	for _, e := range c.err {
		if e == n {
			return
		}
	}
	c.err = append(c.err, n)
}

func genErr(ctx *Ctx, gerr error) error {
	if nil != gerr {
		return gerr
	}
	if nil != ctx && 0 < len(ctx.err) {
		return &AontuError{Msg: ctx.errmsg(), Code: ctx.err[0].why,
			Details: ctx.err[0].details}
	}
	return nil
}

func genCollectPlain(ctx *Ctx, v Val) (any, error) {
	was := ctx.plain
	ctx.plain = true
	defer func() { ctx.plain = was }()
	return genCollect(ctx, v)
}

func genCollect(ctx *Ctx, v Val) (any, error) {
	before := 0
	if nil != ctx {
		before = len(ctx.err)
	}
	out, gerr := v.Gen(ctx)
	if nil != ctx && before < len(ctx.err) {
		n := ctx.err[before]
		return nil, &AontuError{
			Msg:     n.FullMessage(ctx.src, ctx.file, ctx.texts),
			Code:    n.why,
			Details: n.details,
		}
	}
	if nil != gerr {
		return out, gerr
	}
	return out, nil
}

func (c *Ctx) errmsg() string {
	parts := make([]string, 0, len(c.err))
	for _, e := range c.err {
		parts = append(parts, e.FullMessage(c.src, c.file, c.texts))
	}
	return strings.Join(parts, "\n------\n")
}

func (c *Ctx) holds(at []string, keyed bool) {
	if nil == c.keyed {
		c.keyed = map[string]bool{}
	}
	c.keyed[strings.Join(at, "\x00")] = keyed
}

func (c *Ctx) isAsking(at string) bool {
	c.readsAt("\x02" + at)
	_, asking := c.asking[at]
	return asking
}

// asksBack: what the maybe() at a place asks has led back to it.
func (c *Ctx) asksBack(at string) {
	c.readsAt("\x03" + at)
	c.asking[at] = true
}

func (c *Ctx) undecidedFrom(place []string, at int) {
	if key := strings.Join(place, "\x00"); 0 <= at {
		if nil == c.undecided {
			c.undecided = map[string]int{}
		}
		c.undecided[key] = at
	} else {
		delete(c.undecided, key)
	}
}

// movesAt is whether a list's element there may still move: one before it could be absent.
func (c *Ctx) movesAt(path []string, at int) bool {
	if c.still || 0 == len(c.undecided) || at < 0 || len(path) <= at {
		return false
	}
	from, open := c.undecided[strings.Join(path[:at], "\x00")]
	pos, ok := listIndex(path[at])
	return open && ok && from < pos
}

// foundTrial: a member of a meet's terms, being met to find it.
type foundTrial struct {
	terms *Val
	part  string
}
