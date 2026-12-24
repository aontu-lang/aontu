/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"maps"
	"slices"
	"strings"
)

// Ctx carries unification state: the root Val (for path resolution,
// once references are ported) and the collected error list.
// A path a match result not taken holds, and the place it names (ruling 107).
type untakenRef struct {
	ref *RefVal
	to  []string
}

type Ctx struct {
	root Val
	src  string
	// file is the display name of the entry source for error frames
	// (Aontu.File); empty renders <no-file>.
	file      string
	texts     map[string]string
	err       []*NilVal
	depth     int // unite recursion depth (cycle guard)
	cc        int // current fixpoint pass (for late-resolving funcs)
	trial     bool
	matchRead bool
	fixroot   Val
	ownroot   Val
	settle    bool
	freeze    bool
	vars      map[string]Val // user-provided variables, resolved by $name
	collect   bool
	dropped   bool
	probe     bool
	snapmap   map[string]Val
	untaken   map[string]untakenRef
	trialRun  bool
	checkArg  bool
	slot      []string

	toward *towardData

	tableNames map[string]bool

	// Generation: its container's place, whether it only reads, whether a null was written.
	at        []string
	plain     bool
	wroteNull bool

	argsnap bool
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

	// The arm a disjunction holds at a path, with the peer it meets
	// (Decls.armChosen in spec/Aontu/Paths.lean).
	armAt     map[string]heldArm
	meetsHeld bool

	// The place of the call whose argument is read: an arm written there stands at no place of the document.
	callAt []string

	// What a selection reads beside itself at its place.
	besideAt map[string]besideTerms

	// The other terms of a meet at a path, one of which is read apart from them.
	restAt map[string][]Val
}

// The data a place's own terms are held apart from, and a literal among them.
type besideTerms struct{ data, lit Val }

type heldArm struct {
	arm, peer Val
	own       bool
}

// After a pass that changes nothing, one that makes the staged calls, then one that freezes the waiting defaults.
func (c *Ctx) turn(same bool) {
	c.freeze = same && c.settle
	c.settle = same && !c.freeze
}

func (c *Ctx) holdArm(path []string, arm, peer Val, own bool, fn func() Val) Val {
	if nil != c.callAt {
		return fn()
	}
	saved := c.armAt
	c.armAt = make(map[string]heldArm, len(saved)+1)
	for k, v := range saved {
		c.armAt[k] = v
	}
	if isTop(peer) {
		peer = nil
	}
	c.armAt[strings.Join(path, "\x00")] = heldArm{arm, peer, own}
	defer func() { c.armAt = saved }()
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

func (c *Ctx) holdRest(path []string, rest []Val, fn func() Val) Val {
	saved := c.restAt
	c.restAt = maps.Clone(saved)
	if nil == c.restAt {
		c.restAt = map[string][]Val{}
	}
	key := strings.Join(path, "\x00")
	c.restAt[key] = slices.Concat(c.restAt[key], rest)
	defer func() { c.restAt = saved }()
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

// budgeted takes a trust profile's budgets; nil keeps the defaults.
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
}

// trialsOf makes the state on first use; a copy shares it only once it
// exists, so every copy site asks for it before copying.
func (c *Ctx) trialsOf() *trialState {
	if nil == c.trials {
		c.trials = &trialState{memo: map[string]bool{}}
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
