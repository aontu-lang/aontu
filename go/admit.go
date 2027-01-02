/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"math/big"
	"strconv"
)

// trialBudget is the admission trials one evaluation may run.
const trialBudget = 100000

// The admission trial (G12): whether a settled value IS an instance of a
// trial schema, rather than whether the two can be made consistent. The
// meet may add nothing the value lacks, and must generate the value's
// own JSON.

// admitMember is the child of a settled value at one path segment, read
// for its optional keys.
func admitMember(v Val, seg string) Val {
	switch n := v.(type) {
	case *MapVal:
		return n.peg[seg]
	case *ListVal:
		if i, err := strconv.Atoi(seg); nil == err && 0 <= i && i < len(n.peg) {
			return n.peg[i]
		}
	}
	return nil
}

func optionalIn(v Val, k string) bool {
	m, ok := v.(*MapVal)
	return ok && m.isOptional(k)
}

// fillDiff lists the members `generated` holds that `data` lacks. A key
// the settled value `val` makes optional is the schema's to supply and
// is not a difference; a required key, or a longer list, is.
func fillDiff(generated, data any, val Val, path []string, out [][]string) [][]string {
	val = throughResidue(prefInnerPeg(val))
	switch g := generated.(type) {
	case map[string]any:
		d, _ := data.(map[string]any)
		for _, k := range sortedKeys(g) {
			if dv, has := d[k]; has {
				out = fillDiff(g[k], dv, admitMember(val, k), append(cp(path), k), out)
			} else if !optionalIn(val, k) {
				out = append(out, append(cp(path), k))
			}
		}
	case []any:
		d, _ := data.([]any)
		for i := range g {
			seg := strconv.Itoa(i)
			if len(d) <= i {
				out = append(out, append(cp(path), seg))
			} else {
				out = fillDiff(g[i], d[i], admitMember(val, seg), append(cp(path), seg), out)
			}
		}
	}
	return out
}

// withoutOptionalFills keeps what the data carries: once fillDiff finds
// nothing, every other member the meet generated is an optional fill.
func withoutOptionalFills(generated, data any) any {
	switch g := generated.(type) {
	case map[string]any:
		d, _ := data.(map[string]any)
		out := map[string]any{}
		for k, gv := range g {
			if dv, has := d[k]; has {
				out[k] = withoutOptionalFills(gv, dv)
			}
		}
		return out
	case []any:
		d, _ := data.([]any)
		out := append([]any{}, g...)
		for i := 0; i < len(g) && i < len(d); i++ {
			out[i] = withoutOptionalFills(g[i], d[i])
		}
		return out
	}
	return generated
}

// asBigInt reads an integral generated number as a big.Int.
func asBigInt(v any) (*big.Int, bool) {
	switch n := v.(type) {
	case int64:
		return big.NewInt(n), true
	case *big.Int:
		return n, true
	}
	return nil, false
}

func sameJSON(a, b any) bool {
	switch x := a.(type) {
	case map[string]any:
		y, ok := b.(map[string]any)
		if !ok || len(x) != len(y) {
			return false
		}
		for k, xv := range x {
			yv, has := y[k]
			if !has || !sameJSON(xv, yv) {
				return false
			}
		}
		return true
	case []any:
		y, ok := b.([]any)
		if !ok || len(x) != len(y) {
			return false
		}
		for i := range x {
			if !sameJSON(x[i], y[i]) {
				return false
			}
		}
		return true
	case *Decimal:
		y, ok := b.(*Decimal)
		return ok && x.equal(y)
	}
	if ia, ok := asBigInt(a); ok {
		ib, ok := asBigInt(b)
		return ok && 0 == ia.Cmp(ib)
	}
	return a == b
}

// trialCtx is a context whose failures go to a throwaway list.
func trialCtx(ctx *Ctx) *Ctx {
	trial := &Ctx{}
	if nil != ctx {
		ctx.trialsOf()
		t := *ctx
		t.err = nil
		t.untaken = nil
		t.aside = false
		t.dropped = false
		trial = &t
	}
	trial.collect = true
	trial.plain = true
	return trial
}

type towardData struct {
	v any
}

// genToward is the generation an admission reads: a disjunction with an
// arm that admits the data as written generates the data there.
func genToward(v Val, ctx *Ctx, own any) (any, error) {
	prev := ctx.toward
	ctx.toward = &towardData{v: own}
	defer func() { ctx.toward = prev }()
	return v.Gen(ctx)
}

func towardMember(tw *towardData, key any) *towardData {
	switch k := key.(type) {
	case string:
		if m, ok := tw.v.(map[string]any); ok {
			if v, has := m[k]; has {
				return &towardData{v: v}
			}
		}
	case int:
		if l, ok := tw.v.([]any); ok && k < len(l) {
			return &towardData{v: l[k]}
		}
	}
	return nil
}

func genAt(child Val, ctx *Ctx, key any, at []string) (any, error) {
	if nil != ctx {
		ctx.at = at
		ctx.wroteNull = false
	}
	if nil == ctx || nil == ctx.toward {
		return child.Gen(ctx)
	}
	prev := ctx.toward
	ctx.toward = towardMember(prev, key)
	defer func() { ctx.toward = prev }()
	return child.Gen(ctx)
}

func gensNullAt(ctx *Ctx, child Val, key any) bool {
	if nil == ctx || nil == ctx.toward {
		return gensNull(ctx, child)
	}
	at := *ctx
	at.toward = towardMember(ctx.toward, key)
	return gensNullToward(&at, child)
}

// A disjunction that generated the data's own null stands for JSON null,
// whatever its default.
func gensNullToward(ctx *Ctx, v Val) bool {
	if d, ok := v.(*DisjunctVal); ok && nil != ctx.toward && nil == ctx.toward.v && d.admitsToward(ctx) {
		return true
	}
	return gensNull(ctx, v)
}

func armAdmits(arm Val, ctx *Ctx) bool {
	if p, ok := arm.(*PrefVal); ok {
		arm = p.peg
	}
	actx := trialCtx(ctx)
	out, err := arm.Gen(actx)
	return nil == err && 0 == len(actx.err) && (nil != out || gensNullToward(actx, arm)) &&
		0 == len(fillDiff(out, ctx.toward.v, arm, nil, nil)) &&
		sameJSON(withoutOptionalFills(out, ctx.toward.v), ctx.toward.v)
}

// sealedMiss: a list literal in a pattern is sealed to its own length.
func sealedMiss(pattern Val, own any) bool {
	switch p := pattern.(type) {
	case *ListVal:
		j, ok := own.([]any)
		if !ok || nil != p.spread {
			return false
		}
		elements := unhidden(p)
		if len(j) != len(elements) {
			return true
		}
		for i, e := range elements {
			if sealedMiss(e, j[i]) {
				return true
			}
		}
	case *MapVal:
		j, _ := own.(map[string]any)
		for k, e := range p.peg {
			if c, in := j[k]; in && sealedMiss(e, c) {
				return true
			}
		}
	}
	return false
}

func ownJSON(v Val, ctx *Ctx, path []string) (any, bool) {
	gctx := trialCtx(ctx)
	out, err := clonePath(v, path).Gen(gctx)
	return out, nil == err && 0 == len(gctx.err) && !gctx.dropped
}

var wraps = map[string]bool{"meta": true, "deprecate": true, "ident": true, "close": true, "open": true}

// unmarkedTrial: a schema tried against a value is asked for whole, so a mark on it hides none of it. A
// filter's condition loses its own marks, and any other trial (all) those of its members too, a marked
// element being none.
func unmarkedTrial(v Val, all bool) Val {
	f, isFunc := v.(*FuncVal)
	if isFunc && 1 == len(f.peg) && ("hide" == f.name || "type" == f.name) {
		return unmarkedTrial(f.peg[0], all)
	}
	clearMarks(v, v.markedType(), v.markedHide())
	each := func(peg []Val) {
		for i := range peg {
			peg[i] = unmarkedTrial(peg[i], all)
		}
	}
	template := func(t Val) Val {
		if nil == t {
			return nil
		}
		return unmarkedTrial(instanceClone(t, t.vpath()), all)
	}
	switch n := v.(type) {
	case *ConjunctVal:
		each(n.peg)
	case *FuncVal:
		if wraps[n.name] && 0 < len(n.peg) {
			n.peg[0] = unmarkedTrial(n.peg[0], all)
		}
	case *PrefVal:
		if all {
			n.peg = unmarkedTrial(n.peg, all)
		}
	case *DisjunctVal:
		if all {
			each(n.peg)
		}
	case *MapVal:
		if all {
			for _, k := range n.keys {
				n.peg[k] = unmarkedTrial(n.peg[k], all)
			}
			n.spread = template(n.spread)
		}
	case *ListVal:
		if all {
			n.peg = unhidden(n)
			each(n.peg)
			n.spread = template(n.spread)
		}
	}
	return v
}

// trialMeet runs the meet to a fixpoint as the document is, the calls
// that wait for a settled tree, `match` among them, resolving once a pass
// changes nothing.
func trialMeet(tctx *Ctx, trial, value Val) Val {
	maxcc := tctx.budgetPasses
	if 0 == maxcc {
		maxcc = 9
	}
	tctx.settle, tctx.still = false, false
	tctx.begins(0)
	met := unite(tctx, trial, value)
	last := ""
	for cc := 1; cc < maxcc && DONE != met.Dc(); cc++ {
		now := met.Canon()
		tctx.still = tctx.settle && now == last
		tctx.settle = now == last
		last = now
		tctx.begins(cc)
		met = unite(tctx, met, top())
	}
	return met
}

// admitsSettled is the trial inside the engine: `trial` admits the
// settled `value`, whose JSON is `own`, at `path`. One verdict per
// position, trial and value in an evaluation; ok is false once the
// trial budget is spent.
func admitsSettled(ctx *Ctx, trial, value Val, own any, path []string) (admits, ok bool) {
	return admitsAs(ctx, trial, value, own, path, false)
}

// admitsAs is admitsSettled for a trial that keeps the marks it has where
// it is marked.
func admitsAs(ctx *Ctx, trial, value Val, own any, path []string, marked bool) (admits, ok bool) {
	if trial.Nil() {
		return false, true
	}
	trials := ctx.trialsOf()
	key := fmt.Sprintf("%q %q %q %q %t", path, trial.Canon(), sealsOf(trial, ""), value.Canon(), marked)
	if known, seen := trials.memo[key]; seen {
		return known, true
	}
	budget := ctx.budgetTrials
	if 0 == budget {
		budget = trialBudget
	}
	if budget <= trials.n {
		return false, false
	}
	trials.n++
	verdict := trialVerdict(ctx, trial, value, own, path, marked)
	trials.memo[key] = verdict
	return verdict, true
}

func trialVerdict(ctx *Ctx, trial, value Val, own any, path []string, marked bool) bool {
	tctx := trialCtx(ctx)
	if nil != ctx.prov {
		outer := ctx.prov.place
		defer func() { ctx.prov.place = outer }()
		ctx.prov.place = path
	}
	if marked {
		trial = clonePath(trial, path)
	} else {
		trial = unmarkedTrial(instanceClone(trial, path), true)
	}
	met := trialMeet(tctx, trial, clonePath(value, path))
	if met.Nil() || 0 < len(tctx.err) {
		return false
	}
	var nils []*NilVal
	collectNils(met, &nils, map[Val]bool{})
	if 0 < len(nils) {
		return false
	}
	out, err := genToward(met, tctx, own)
	return nil == err && 0 == len(tctx.err) &&
		0 == len(fillDiff(out, own, met, nil, nil)) &&
		sameJSON(withoutOptionalFills(out, own), own)
}

func generatedOf(v Val, src string) (any, bool) {
	ctx := &Ctx{root: v, src: src, collect: true, plain: true}
	out, err := v.Gen(ctx)
	return out, nil == err && 0 == len(ctx.err)
}

// settledMeet is the meet of clones of trial and value, and whether it
// holds: nothing failed, and no nil sits in it for generation to skip.
func settledMeet(trial, value Val) (Val, bool) {
	pair := newConjunct([]Val{instanceClone(trial, nil), instanceClone(value, nil)})
	ctx := &Ctx{root: pair, collect: true, trialRun: true}
	met := unifyRoot(pair, ctx)
	var nils []*NilVal
	collectNils(met, &nils, map[Val]bool{})
	return met, 0 == len(ctx.err) && 0 == len(nils)
}

// Admits reports whether `trial` admits `value`. Both are cloned: a Val
// tree is single-use.
func Admits(trial, value Val) bool {
	value = unmarkedTrial(instanceClone(value, nil), false)
	met, held := settledMeet(unmarkedTrial(instanceClone(trial, nil), true), value)
	if !held {
		return false
	}
	own := instanceClone(value, nil)
	ownCtx := &Ctx{root: own, collect: true, trialRun: true}
	settled := unifyRoot(own, ownCtx)
	mine, ok := generatedOf(settled, "")
	if !ok || 0 < len(ownCtx.err) {
		return false
	}
	gctx := &Ctx{root: met, collect: true}
	out, err := genToward(met, gctx, mine)
	if nil != err || 0 < len(gctx.err) {
		return false
	}
	return 0 == len(fillDiff(out, mine, met, nil, nil)) &&
		sameJSON(withoutOptionalFills(out, mine), mine)
}
