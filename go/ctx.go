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
	settle    bool
	// still: a settling pass changed nothing, so what still waits, waits for nothing.
	still bool
	// aside: only a copy reads what stands here, a declaration's body or one a type() or a hide() marks.
	aside bool
	// tmpl: templates meet, so what a path within them names stands at a member, not here.
	tmpl bool
	// judged: a verdict is on the schema as written, so what only a copy reads counts in it too.
	judged   bool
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
	elided     *refusedAt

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
	meetsHeld bool

	// The place of the call whose argument is read: an arm written there stands at no place of the document.
	callAt []string

	// What a selection reads beside itself at its place.
	besideAt map[string]besideTerms

	// Set while a default's value is read, which one still to come could overrule.
	starred bool

	// The other terms of a meet at a path, one of which is read apart from them.
	restAt map[string][]Val

	// Which of these is held now, for the memo of a pass.
	heldNow *int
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
	saved, was := c.starred, c.heldNow
	c.starred, c.heldNow = true, new(int)
	defer func() { c.starred, c.heldNow = saved, was }()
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
	saved := c.besideAt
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
	defer func() { c.besideAt = saved }()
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
	_, asking := c.asking[at]
	return asking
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
