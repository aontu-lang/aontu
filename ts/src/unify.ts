/* Copyright (c) 2021-2023 Richard Rodger, MIT License */


import type { Val } from './type'

import { AontuContext } from './ctx'

import { DONE } from './type'

import { makeNilErr } from './err'
import { findAt } from './val/RelateFuncVal'
import { namesNothing } from './val/PrefVal'
import { given, heldToMatch } from './val/MatchFuncVal'
import { heldBy, holdsUnread, pendingMarkWrapper } from './val/Val'
import { resultCycle } from './cycle'
import { cmpCodePoint } from './keyorder'
import { addressPath, linkAt, parseAddress } from './val/PathVal'
import type { Address } from './val/PathVal'

import { NilVal } from './val/NilVal'
import { ConjunctVal, holdsRef } from './val/ConjunctVal'
import { ListVal } from './val/ListVal'
import { MapVal } from './val/MapVal'
import { keyTable } from './val/BagVal'
import { holdsReread, landedAt } from './val/RefVal'
import { WRAPPERS, trialUnify, wrapsBag } from './val/FuncBaseVal'
import { waitsOnHole } from './val/PlaceVal'
import { expandAliases } from './alias'
import { riderText, rides, unionDecls, unionRecords, unionVia } from './rider'

import {
  Lang
} from './lang'


import {
  explainOpen, ec, explainClose,
} from './utility'


import {
  top
} from './val/top'

import { genOn } from './genrec'


// On the way back from a refused cycle, no other branch of it is unfolded as deep again.
const CYCLE_FLOOR = 20
// A trial drops the refusal and tries its next arm as deep, so past this many all is refused.
const REFUSAL_LIMIT = 100
// After a RangeError, the depth stays this far short of where it came, and no shallower than the floor.
const RANGE_MARGIN = 40
const RANGE_FLOOR = 100

const refusedCycle = (ctx: AontuContext, a: any, b: any): Val | undefined => {
  const depth = ctx._depth
  const deep = Math.min(ctx.budget.depth, depth.reach) <= depth.n
  const spent = REFUSAL_LIMIT <= depth.spent
  if (!deep && (undefined === depth.cycle || !(spent || CYCLE_FLOOR <= depth.n))) {
    return undefined
  }
  if (!deep && ctx.stands(depth.cycle)) {
    return depth.cycle
  }
  depth.spent += deep && depth.n <= depth.reach ? 1 : 0
  return deep || spent ? refuse(ctx, makeNilErr(ctx, 'unify_cycle', a, b), deep) : undefined
}


const refuse = (ctx: AontuContext, cycle: Val, deep: boolean): Val => {
  ctx._depth.cycles += deep ? 1 : 0
  ctx._depth.cycle = cycle
  ctx.refuses()
  return cycle
}


// A trial records its first error alone, so what fails after that is met again.
const noteMet = (ctx: AontuContext, out: any, from: number[]): void => {
  if (!out.done) {
    out._met = true === ctx._trialMode && 0 < ctx.err.length ? undefined : ctx.metSince(from[0], ctx.err.slice(from[1]))
  }
}


// An argument is driven alone, in its caller's stead.
const driveArg = (ctx: AontuContext, arg: any): any => {
  if (ctx.metAgain(arg._met)) {
    return arg
  }
  const from = [ctx._read.length, ctx.err.length]
  const cycle = refusedCycle(ctx, arg, top())
  if (undefined !== cycle) {
    return cycle
  }
  ctx._depth.n++
  try {
    const met = arg.unify(top(), ctx)
    const out = true === met.isNil ? leftToCopies(ctx, met, arg, top(), from[1]) : met
    noteMet(ctx, out, from)
    return undefined === arg.reread ? out : rereadOn(ctx, out, arg, top())
  }
  finally {
    ctx._depth.n--
  }
}


// Vals should only have to unify downwards (in .unify) over Vals they understand.
// and for complex Vals, TOP, which means self unify if not yet done
// The meet's riders are the union of its operands'.
function ride(out: any, a: any, b: any): void {
  if (null != out.deprecation || null != a?.deprecation || null != b?.deprecation) {
    out.deprecation = unionRecords([out.deprecation, a?.deprecation, b?.deprecation],
      (s: string) => s)
  }
  if (null != out.meta || null != a?.meta || null != b?.meta) {
    out.meta = unionRecords([out.meta, a?.meta, b?.meta], (v: any) => v.canon)
  }
  if (null != out.via || null != a?.via || null != b?.via) {
    out.via = unionVia(out.via, a?.via, b?.via)
  }
  if (null != out.through || null != a?.through || null != b?.through) {
    out.through = unionVia(out.through, a?.through, b?.through)
  }
  if (null != out.identity || null != a?.identity || null != b?.identity) {
    out.identity = unionRecords([out.identity, a?.identity, b?.identity], (v: any) => v.canon)
  }
  if (null != out.reldecl || null != a?.reldecl || null != b?.reldecl) {
    out.reldecl = unionDecls([out.reldecl, a?.reldecl, b?.reldecl])
  }
}


// The meet's riders go to its result, a top's on a fresh top where they
// add to its own, since an operand top may be a value written elsewhere.
// An output record is unified, not joined, so it can refuse the meet.
function rideOn(ctx: AontuContext, out: any, a: any, b: any): any {
  if (!out.isTop) {
    ride(out, a, b)
    return genOn(ctx, out, a, b)
  }
  if (!rides(a) && !rides(b)) {
    return out
  }
  const t = genOn(ctx, out.clone(ctx), a, b)
  if (t.isNil) {
    return t
  }
  ride(t, a, b)
  return riderText('', t) === riderText('', out) ? out : t
}


// A meet carries the marks of both its sides (ruling 38), `any`'s
// included, a top taking them on a fresh top as it takes the riders.
function markOn(ctx: AontuContext, out: any, a: any, b: any): any {
  const hide = (true === a?.mark?.hide || true === b?.mark?.hide) && !out.mark.hide
  const type = (true === a?.mark?.type || true === b?.mark?.type) && !out.mark.type
  if (!hide && !type) {
    return out
  }
  const t = out.isTop ? out.clone(ctx) : out
  t.mark.hide = t.mark.hide || hide
  t.mark.type = t.mark.type || type
  return t
}


function drives(v: any): boolean {
  return v.isConjunct
    || v.isDisjunct
    || v.isRef
    || v.isPref
    || v.isVar
    || v.isFunc
    || v.isExpect
    || v.isPendingLink
    // An op DRIVES while an operand has not decided.
    || (v.isOp && (waitsOnHole(v) || v.holdsStaged))
    // A graph atom DRIVES: no peer knows it, and it hands each back.
    || v.isGraphAtom
    // The recursive residual DRIVES for the same reason: its peer is the
    // concrete structure it expands against.
    || v.isRecurse
}


const plain = (t: any): boolean => null == t || (true === t.isTop && undefined === t.reread)

// What a value stands for as written: what a relative path read there, or the value itself.
const rereadTerms = (t: any): Val[] => plain(t) ? [] : (t.reread ?? [t])


// Whether a value, or one a map, a list or a meet in it holds, carries the mark.
function holds(v: any, mark: (v: any) => boolean): boolean {
  const kids = true === v.isMap || true === v.isList || true === v.isConjunct ? v.peg : {}
  return mark(v) || Object.keys(kids).some((k: string) => holds(kids[k], mark))
}

// Whether a bound in it is over a value still a kind, or, with `nils`, over a default too.
const overOpen = (v: any, nils?: boolean): boolean =>
  holds(v, (n: any) => 'data' === n.kept || (true === n.overKind && true !== n.never && (true === nils || true !== n.isNil)))


// A disjunction a meet or a call leaves ranks its defaults as a written one does (foldArms in
// spec/Aontu/Meet.lean), in a spread's template too (ruling 90). A copy is ranked.
function rankSettled(ctx: AontuContext, v: any, seen: Set<any>): void {
  if (seen.has(v)) {
    return
  }
  seen.add(v)
  if (true === v.isDisjunct && !v.prefsRanked && !landsRead(v)) {
    v.clone(ctx, { path: v.path }).rankPrefs(ctx.clone({ path: v.path }))
  }
  const marks = true === v.isTypeFunc || true === v.isHideFunc
  const kids = true === v.isPref ? [v.peg] :
    true === v.isBag || true === v.isJunction || marks ? Object.values(v.peg) : []
  const tmpl = v.spread?.cj
  const made = null == tmpl ? [] : landsRead(tmpl, true) ? [tmpl] :
    [trialUnify(ctx.clone({ path: [...v.path, '&'] }), tmpl.clone(ctx), top()) ?? tmpl]
  kids.concat(made).forEach((k: any) => rankSettled(ctx, k, seen))
}


// Whether a template reads the member it lands on, at any depth: a key, a hole or a relative
// path, and with `any` a path of either kind or a trial, which settling it early would read or move.
function landsRead(v: any, any: boolean = false): boolean {
  const kids = true === v?.isRef || null == v?.peg || 'object' !== typeof v.peg ? [] :
    true === v.peg.isVal ? [v.peg] : Object.values(v.peg)
  return true === v?.isKeyFunc || true === v?.isPlace || (any && true === v?.isConstraint) ||
    (true === v?.isRef && (any || !v.absolute)) ||
    kids.concat(v?.spread?.cj ?? []).some((k: any) => landsRead(k, any))
}

const rereads = (v: any): boolean => undefined !== v.reread
const readsData = (v: any): boolean => rereads(v) || undefined !== v.dataRead
const unplaced = (v: any): boolean => true === v.unplaced


// A copy makes a call over what a relative path read again (ruling 26), but for a wrapper's: its value is its argument.
// A filter's condition is still to be read, so a relative path in it counts.
function rereadCall(ctx: AontuContext, out: any, args: any[], peer: any, again: () => Val,
  kind?: 'wraps' | 'chooses' | 'folds' | 'checks'): Val {
  const marked = (a: any): boolean => 'wraps' === kind ? rereads(a) : 'checks' === kind ? holdsReread(a) :
    holds(a, 'folds' === kind ? readsData : rereads) || ('chooses' === kind && holdsRef(a, true))
  if (true === out.isNil || !args.some(marked)) {
    return out
  }
  const kept = out.clone(ctx, { path: out.path })
  kept.reread = [again(), ...rereadTerms(peer)]
  return kept
}


// A meet keeps what a relative path read as written, beside the term it met (ruling 26).
// The mark goes on a value of this place's own, a meet's residue or a copy, and on none that holds a conflict.
function rereadOn(ctx: AontuContext, out: any, a: any, b: any): any {
  const alone = plain(a) || plain(b)
  if (null == out || (alone && (out === a || out === b || undefined !== out.reread)) ||
    holds(out, (v: any) => true === v.isNil)) {
    return out
  }
  const kept = true === out.isConjunct ? out : out.clone(ctx, { path: out.path })
  kept.reread = [...rereadTerms(a), ...rereadTerms(b)]
  return kept
}


// A call or a check refused over a kind, or over a default the data may replace, may stand where a copy reads.
const readsKind = (read: Val[]): boolean => !read.some((a: any) => a.isNil) && !read.every(given)


// A staged call drives its arguments in place.
const writtenArgs = (t: any): Val[] | undefined => true === t.staged ? t.written : undefined


// In what only a copy reads, what a kind refused waits as written, and each copy reads its own.
function leftToCopies(ctx: AontuContext, out: any, a: any, b: any, errs: number): any {
  const aside = (v: any): boolean => true === v?.mark?.type || true === v?.mark?.hide
  // A fold's map or list shows what its paths read in what it gave, not in what was written.
  const reads = (v: any): boolean => [v, ...(v.given ?? [])].some((g: any) => holdsReread(g, true)) ||
    (!v.done && holdsRef(v, false, true))
  const terms: any[] = [...rereadTerms(a), ...rereadTerms(b)]
  const lost = terms.some((t) => true === t.lostArm)
  if (ctx.tries || ctx.judged || !(ctx.aside || aside(a) || aside(b)) ||
    true === a?.isNil || true === b?.isNil || !terms.some(reads) ||
    ![out, ...ctx.err.slice(errs)].every((e: any) => lost || true === e.overKind)) {
    return out
  }
  ctx.err.length = errs
  const path = a.path
  const written = terms.map((t: any) => {
    const c: any = t.clone(ctx, { path, dup: true })
    c.peg = writtenArgs(t)?.map((w: Val) => w.clone(ctx, { dup: true })) ?? c.peg
    return c
  })
  const held: any = 1 === written.length ? written[0] : new ConjunctVal({ peg: written }, ctx)
  held.path = path
  held.site = a.site
  held.left = true
  return held
}


const unite = (ctx: AontuContext, a: any, b: any, whence: string) => {
  const errs = ctx.err.length
  const met = meet(ctx, a, b, whence)
  const out = true === met?.isNil ? leftToCopies(ctx, met, a, b, errs) : met
  return undefined === a?.reread && undefined === b?.reread ? out : rereadOn(ctx, out, a, b)
}


const meet = (ctx: AontuContext, a: any, b: any, whence: string) => {
  if (a !== undefined && a !== null) {
    if (a === b) {
      if (a.done) return a
    }
    else if (b !== undefined && b !== null && undefined === ctx.prov) {
      if (a.done && b.done) {
        if (a.id === b.id) {
          // The riders and the marks survive the fast path (G3, G12).
          return rideOn(ctx, markOn(ctx, a, a, b), a, b)
        }
        if (a.constructor === b.constructor && a.peg === b.peg
            && (a as any).kind === (b as any).kind
            && (a as any).emptyOk === (b as any).emptyOk
            && (a as any).needsNonEmpty === (b as any).needsNonEmpty
            && (a as any).link === (b as any).link
            && (a as any).flows === (b as any).flows
            && (a as any).relates === (b as any).relates
            && (a as any).relroot === (b as any).relroot
            && (a as any).heldBy === (b as any).heldBy
            && (a as any).shuts === (b as any).shuts
            && !a.isNil && !b.isNil
            && !a.isMap && !a.isList
            && !a.isConjunct && !a.isDisjunct
            && !a.isRef && !a.isPref && !a.isFunc && !a.isExpect
            && !a.isTop && !b.isTop
            && !a.isPendingLink
            && !a.isRelate && !a.isGraphAtom && !a.isRecurse) {
          // The riders survive this fast path too: `deprecate(5) & 5`.
          ride(a, a, b)
          return genOn(ctx, markOn(ctx, a, a, b), a, b)
        }
      }
    }
  }

  if ((true === a?.shuts && false === b?.isTop) || (true === b?.shuts && false === a?.isTop)) {
    return new ConjunctVal({ peg: [a, b] }, ctx).unify(top(), ctx)
  }

  // ABSENCE IS THE UNIT OF THE MEET. The dispatch below is
  // the LEFT operand's, so `&` commutes only if it is answered here.
  if (null != a && null != b) {
    if (true === a.isAbsent) {
      return a.unify(b, ctx)
    }
    if (true === b.isAbsent) {
      return b.unify(a, ctx)
    }
  }

  const te = ctx.explain && explainOpen(ctx, ctx.explain, 'unite', a, b)

  let out = a
  let why = 'u'

  // A meet the pass memo answers does no work, so it is not a revisit.
  const memoised = null != a && (null == b || true === b.isTop) && !a.done
    && ctx.metAgain(a._met)

  // Cycle-detection key: the numeric path index for speed, or under debug the full string, to be readable.
  const saw = memoised ? undefined : ctx.opts.debug
    ? (a ? a.id + (a.done ? '' : '*') : '') + '~' +
      (b ? b.id + (b.done ? '' : '*') : '') + '@' + ctx.pathstr
    : (a ? a.id + (a.done ? 'd' : '') : 0) + '~' +
      (b ? b.id + (b.done ? 'd' : '') : 0) + '~' + ctx.pathidx

  // NOTE: if this error occurs "unreasonably", attemp to avoid unnecesary unification
  // See for example PrefVal peg.id equality inspection.
  const sawCount = undefined === saw ? 0 : ctx.seen[saw] ?? 0
  // Met with nothing, a done value goes no deeper.
  const cycle = true === a?.done && (null == b || b.isTop) ? undefined : refusedCycle(ctx, a, b)
  if (undefined !== cycle) {
    out = cycle
  }
  else if (ctx.budget.revisits < sawCount) {
    out = makeNilErr(ctx, 'unify_cycle', a, b)
  }
  else {
    if (undefined !== saw) {
      ctx.seen[saw] = sawCount + 1
    }
    ctx._depth.n++

    try {
      let unified = false

      if (a == null) {
        out = b
        why = 'b'
      }
      else if (b == null || b.isTop) {
        out = a
        why = 'a'
      }
      else if (a.isTop) {
        out = b
        why = 'b'
      }
      else if (a.isNil) {
        out = update(a, b)
        why = 'an'
      }
      else if (b.isNil) {
        out = update(b, a)
        why = 'bn'
      }
      else if (a.isConjunct || a.isExpect) {
        out = a.unify(b, te ? ctx.clone({ explain: ec(te, 'AC') }) : ctx)
        unified = true
        why = 'a*'
      }
      // A graph atom answers from either side, even beside a driver.
      else if (drives(b) && true !== a.isGraphAtom) {
        out = b.unify(a, te ? ctx.clone({ explain: ec(te, 'BW') }) : ctx)
        unified = true
        why = 'bv'
      }
      // These answer from either side, but a hole in a match matches nothing.
      else if ((true === (b as any).isConstraintKind
        || true === (b as any).isEmptyConstraint
        || true === (b as any).isSeal
        || (true === (b as any).isPlace && true !== ctx._matchRead))
        && !drives(a)) {
        out = b.unify(a, te ? ctx.clone({ explain: ec(te, 'BK') }) : ctx)
        unified = true
        why = 'bk'
      }
      else if (a.constructor === b.constructor && a.peg === b.peg
        && (a as any).kind === (b as any).kind
        && (a as any).emptyOk === (b as any).emptyOk
        && (a as any).needsNonEmpty === (b as any).needsNonEmpty
        && (a as any).link === (b as any).link
        && (a as any).flows === (b as any).flows
        && (a as any).relates === (b as any).relates
        && (a as any).relroot === (b as any).relroot
        && (a as any).heldBy === (b as any).heldBy
        && !a.isRelate && !a.isGraphAtom && !a.isRecurse) {
        out = update(a, b)
        why = 'up'
      }
      else if (true === b.isOp && !b.done && true !== a.isOp && (true === a.isDisjunct || !drives(a))) {
        out = b.unify(a, te ? ctx.clone({ explain: ec(te, 'BO') }) : ctx)
        unified = true
        why = 'bo'
      }
      else {
        out = a.unify(b, te ? ctx.clone({ explain: ec(te, 'GN') }) : ctx)
        unified = true
        why = 'ab'
      }

      if (!out || !out.unify) {
        out = makeNilErr(ctx, 'unite', a, b, whence + '/nil')
        why += 'N'
      }

      if (!out.done && !unified) {
        if (memoised || ctx.metAgain(out._met)) {
          why += 't'
        }
        else {
          const from = [ctx._read.length, ctx.err.length]
          out = out.unify(top(), te ? ctx.clone({ explain: ec(te, 'ND') }) : ctx)
          noteMet(ctx, out, from)
          why += 'T'
        }
      }
    }
    catch (err: any) {
      out = makeNilErr(ctx, 'internal', a, b, undefined, {
        error: String(err?.message ?? err),
        ...(err instanceof RangeError ? { overflow: true } : {}),
      })
      if (err instanceof RangeError) {
        ctx._depth.reach = Math.max(RANGE_FLOOR, ctx._depth.n - RANGE_MARGIN)
        refuse(ctx, out, true)
      }
    }
    finally {
      ctx._depth.n--
    }
  }

  ctx.explain && explainClose(te, out)

  if (undefined !== ctx.prov) {
    ctx.prov.record(ctx.path, a, b, out)
  }

  // Under an anchor, the data's choice or default stands where it lands, not where the data wrote it:
  // a check that waits in it reads from there.
  if (undefined !== (ctx as any)._fixroot && (true === out?.isDisjunct || true === out?.isPref)) {
    out.path = ctx.path
  }

  if (null != out && true === (out as any).isVal && !out.isNil) {
    out = rideOn(ctx, markOn(ctx, out, a, b), a, b)
  }

  if (undefined !== ctx.reads &&
    null != out && true === (out as any).isVal && !out.isTop && !out.isNil) {
    riders(a, b, out)
  }

  return out
}


function riders(a: any, b: any, to: any): void {
  const av = Object(a)
  const bv = Object(b)
  if (null == to.origin) {
    const org = av.origin ?? bv.origin
    if (null != org) {
      to.origin = org
    }
  }
}


function update(x: Val, _y: Val) {
  return x
}


// The still-refining paths named by a budget_passes error: the first
// `max` non-done nodes of the residue, as `$.dotted.paths`. Depth-first
// over bag children only -- this feeds an error message, not a report,
// so a small deterministic sample beats completeness.
function residuePaths(v: Val, max: number): string[] {
  const out: string[] = []
  const visit = (n: any, isroot: boolean) => {
    if (null == n || max <= out.length) {
      return
    }
    if (!isroot && !n.done) {
      out.push('$' + (0 < (n.path?.length ?? 0) ? '.' + n.path.join('.') : ''))
    }
    if (n.isMap || n.isList) {
      for (const k in n.peg) {
        visit(n.peg[k], false)
      }
    }
  }
  visit(v, true)
  return out
}


// `hide(X) & Y` is refused as `hide(X & Y)` is. A mark whose argument never settles leaves the meet unmade, so each is
// made here where it stands, for its errors alone.
function unmadeMeets(uctx: AontuContext, root: Val): void {
  const err: any[] = []
  const tree: Val[] = [root]

  const bare = (t: any): Val => true === t.isFunc && pendingMarkWrapper(t) ? bare(t.peg[0]) : t

  const made = (cj: any, at: string[], put: (v: Val) => void): Val => {
    const terms = cj.peg.map((t: any) => bare(t).clone(uctx, { dup: true, path: at }))
    const meet = new ConjunctVal({ peg: terms, path: at } as any, uctx)
    const mark = cj.peg.find(pendingMarkWrapper)
    const out: Val = mark.make(uctx, { peg: [meet], path: at })
    out.site = mark.site
    return settleAt(uctx, tree, err, out, at, put, false)
  }

  const within = (v: any, at: string[]): void => {
    if (true === v.isMap || true === v.isList) {
      for (const key of Object.keys(v.peg)) {
        // A name an `emit` reads as its table is left as written, for the nodes to read.
        if (!(v.aliasKeys?.includes(key) && uctx._tableNames?.has(key))) {
          visit(v.peg[key], [...at, key], (w: Val) => { v.peg[key] = w })
        }
      }
    }
    else if (true === v.isConjunct) {
      v.peg.forEach((t: any) => within(t, at))
    }
    else if (true === v.isFunc && WRAPPERS.has(v.funcname())) {
      visit(v.peg[0], at, (w: Val) => { v.peg[0] = w })
    }
  }

  const visit = (v: any, at: string[], put: (v: Val) => void): void => {
    if (true !== v?.isVal || true === v.done) {
      return
    }
    if (true === v.isConjunct && pendingMarkWrapper(v)) {
      within(made(v, at, put), at)
      put(v)
    }
    else {
      within(v, at)
    }
  }

  visit(root, [], (v: Val) => { tree[0] = v })
  err.forEach((e: any) => uctx.adderr(e))
}


// Drives a value where it stands in a settled tree, by passes of its own, until it changes no more.
function settleAt(
  uctx: AontuContext, tree: Val[], err: any[], out: Val, at: string[], put: (v: Val) => void, left: boolean
): Val {
  let last: string | undefined
  for (let cc = 0, settle = false, still = false; cc < uctx.budget.passes && DONE !== out.dc; cc++) {
    put(out)
    let ctx: any = uctx.clone({ root: tree[0], err })
    Object.assign(ctx, { settle, still, left, explain: null, untaken: undefined, prov: undefined, reads: undefined })
    ctx.begins(cc)
    for (const key of at) {
      ctx = ctx.descend(key)
    }
    out = unite(ctx, out, top(), 'unmade')
    const same = last === out.canon
    if (still && same) {
      break
    }
    still = settle && same
    settle = same
    last = out.canon
  }
  put(out)
  return out
}


// Under vet, a call around a bag that the data left out is made where it stands, as it is where they meet it.
function unmetWraps(uctx: AontuContext, root: any): void {
  const isBag = (v: any): boolean => true === v.isMap || true === v.isList
  const within = (bag: any, at: string[]): void => {
    for (const key of Object.keys(bag.peg)) {
      const v = bag.peg[key]
      if (isBag(v)) {
        within(v, [...at, key])
      }
      else if (reopen(v)) {
        settleAt(uctx, [root], uctx.err, v, [...at, key], (w: Val) => { bag.peg[key] = w }, true)
      }
    }
  }
  if (isBag(root)) {
    within(root, [])
  }
}


// Whether a value holds a call around a bag still to be made. A default is done once nothing moves, whatever its value
// waits for, so what holds such a call is opened to be read again. Evaluation leaves a call unmade that holds a must()
// or a check behind another, and a meet has met its peer, so those stay as they are.
function reopen(v: any): boolean {
  if (true === v.isConjunct || (true === v.isFunc && holdsUnread(v))) {
    return false
  }
  let opened = true === v.isFunc && wrapsBag(v, true)
  for (const t of true === v.isPref ? [v.peg] : heldBy(v) ?? []) {
    opened = reopen(t) || opened
  }
  if (opened) {
    v.dc = 0
  }
  return opened
}


// A link the output takes, where it stands, where its address is read
// from, a relation's for its leaf, and how to put a value in its place.
type LinkSite = { link: any, at: string[], from: string[], put: (v: Val) => void }


// The links a result holds where the output reads them: through maps,
// lists, marks and meets, the value a preference stands as, and the arms
// of a disjunction the rank rule picks, those of the lowest rank where
// any has one and every arm where none has. A spread's template holds
// no position, so its links are its members'.
function linksOf(root: Val): LinkSite[] {
  const out: LinkSite[] = []
  const visit = (
    node: any, put: (v: Val) => void, at: string[], under: string[] | undefined
  ): void => {
    if (true === node.isPath) {
      if (undefined !== node.linkto) {
        out.push({ link: node, at, from: true === node.relroot ? at : under ?? at, put })
      }
    }
    else if (true === node.isMap || true === node.isList) {
      const peg = node.peg
      const below = true === node.relroot ? at : under
      for (const k of Object.keys(peg)) {
        visit(peg[k], (v: Val) => { peg[k] = v }, [...at, k], below)
      }
    }
    else if (true === node.isDisjunct || true === node.isConjunct) {
      const arms: any[] = node.peg
      const ranks: number[] = true === node.isDisjunct
        ? arms.filter((a: any) => true === a.isPref).map((a: any) => a.rank) : []
      const rank = 0 === ranks.length ? undefined : Math.min(...ranks)
      arms.forEach((a: any, i: number) => {
        if (undefined === rank || (true === a.isPref && rank === a.rank)) {
          visit(a, (v: Val) => { arms[i] = v }, at, under)
        }
      })
    }
    else if (true === node.isPref) {
      visit(node.peg, (v: Val) => { node.peg = v }, at, under)
    }
  }
  visit(root, () => undefined, [], undefined)
  return out
}


// A link reads its address where it stands, so one a path reference
// copied is made again from its own place, and names nothing where its
// address climbs past the root. A template that is the recursive name
// the link stands in waits for data, and is not sent on from the copy.
function seatLinks(ctx: AontuContext, links: LinkSite[]): LinkSite[] {
  return links.filter((site) => {
    const link = site.link
    const addr = parseAddress(link.peg) as Address
    const to = addressPath(addr, site.from)
    if (undefined !== to && to.join('\x00') === link.linkto.join('\x00')) {
      return true
    }
    const made: any = linkAt(ctx, link.peg, site.from, undefined,
      link.relates.filter((t: any) => true !== t.isRecurse), true === link.relroot)
    if (undefined === made) {
      const nil = makeNilErr(ctx, 'rel_unresolved', link, undefined,
        'relate', { addr: link.peg })
      nil.path = site.at
      site.put(nil)
      return false
    }
    const seated = Object.assign(Object.create(Object.getPrototypeOf(link)), link)
    seated.link = made.link
    seated.linkto = made.linkto
    seated.flows = made.flows
    seated.path = site.from
    site.put(seated)
    site.link = seated
    return true
  })
}


// A link with no `relate()` at or above it has one where it stands, as
// a copy of one link out of a bag of them does, so canon writes the call.
function rootLinks(root: Val): void {
  const visit = (node: any, put: (v: Val) => void, under: boolean): void => {
    if (true === node.isPath) {
      if (undefined !== node.linkto && !under && true !== node.relroot) {
        const rooted = Object.assign(Object.create(Object.getPrototypeOf(node)), node)
        rooted.relroot = true
        put(rooted)
      }
    }
    else if (true === node.isMap || true === node.isList) {
      const peg = node.peg
      const below = under || true === node.relroot
      for (const k of Object.keys(peg)) {
        visit(peg[k], (v: Val) => { peg[k] = v }, below)
      }
    }
    else if (true === node.isDisjunct || true === node.isConjunct) {
      const arms: any[] = node.peg
      arms.forEach((a: any, i: number) => visit(a, (v: Val) => { arms[i] = v }, under))
    }
    else if (true === node.isPref) {
      visit(node.peg, (v: Val) => { node.peg = v }, under)
    }
  }
  visit(root, () => undefined, false)
}


type Flow = { to: string[], t: Val, id: string }


// The templates of the links the output takes whose targets the result
// holds, each once, in a fixed order.
function flowsOf(root: Val, links: LinkSite[]): Flow[] {
  const seen = new Map<string, Flow>()
  for (const { link } of links) {
    for (const [key, t] of link.flows ?? []) {
      const id = flowId(key, t)
      const to = key.split('\x00')
      if (!seen.has(id) && undefined !== findAt(root, to)) {
        seen.set(id, { to, t, id })
      }
    }
  }
  return [...seen.keys()].sort().map((id) => seen.get(id) as Flow)
}


// A template is the same as another only with the same templates in the
// links it holds, which its canon leaves out.
function flowId(key: string, t: Val): string {
  const inner = linksOf(t).flatMap(({ link }) => (link.flows ?? [])
    .map(([k, n]: [string, Val]) => flowId(k, n))).sort()
  return key + '\x01' + t.canon + (0 === inner.length ? '' : '\x02' + inner.join('\x03'))
}


// What meets each template at its target and asks nothing else: an open
// map holding the step's key as optional, or a list holding `any` before
// the step's position, as the result holds the container, down to the
// template.
function flowDoc(ctx: AontuContext, root: any, flows: Flow[], depth: number): Val {
  const here = flows.filter((f) => depth === f.to.length).map((f) => landedAt(ctx, f.t, f.to))
  const below = flows.filter((f) => depth < f.to.length)
  if (0 < below.length) {
    const steps = [...new Set(below.map((f) => f.to[depth]))]
    const path = below[0].to.slice(0, depth)
    const inner = (k: string) => flowDoc(ctx, root.peg[k],
      below.filter((f) => k === f.to[depth]), depth + 1)
    if (true === root.isList) {
      const last = Math.max(...steps.map(Number))
      const items: Val[] = []
      for (let i = 0; i <= last; i++) {
        items.push(steps.includes('' + i) ? inner('' + i) : top())
      }
      here.push(new ListVal({ peg: items, path } as any, ctx))
    }
    else {
      const peg: Record<string, Val> = keyTable()
      for (const k of steps) {
        peg[k] = inner(k)
      }
      const m = new MapVal({ peg, path }, ctx)
      m.optionalKeys = steps
      here.push(m)
    }
  }
  return 1 === here.length ? here[0] : new ConjunctVal({ peg: here }, ctx)
}


// Whether a tree holds a link anywhere, so that its evaluation has to
// start again with templates met in.
function holdsLink(v: any, seen: Set<any> = new Set()): boolean {
  if (null == v || true !== v.isVal || seen.has(v)) {
    return false
  }
  seen.add(v)
  if (true === v.isRelateFunc || true === v.isPendingLink
    || true === v.isRelate || undefined !== v.linkto) {
    return true
  }
  const peg = v.peg
  return (null != peg && 'object' === typeof peg &&
    (true === peg.isVal ? holdsLink(peg, seen)
      : Object.values(peg).some((c: any) => holdsLink(c, seen))))
    || holdsLink(v.spread?.cj, seen)
}


class Unify {
  root: Val
  res: Val
  // err: Omit<NilVal[], "push">
  err: any[]
  explain: any[] | null
  cc: number
  lang: Lang

  constructor(root: Val | string, lang?: Lang, ctx?: AontuContext | any, src?: any) {
    this.lang = lang || new Lang()
    if ('string' === typeof root) {
      root = this.lang.parse(root)
    }

    if ('string' !== typeof src) {
      src = ''
    }

    this.cc = 0
    this.root = root
    this.res = root
    // Always use a fresh array for mutable error collection to avoid
    // mutating the shared EMPTY_ERR singleton on Val instances.
    this.err = ctx?.err ?? (root.err.length > 0 ? root.err : [])
    this.explain = ctx?.explain ?? root.explain ?? null

    let res = root
    let uctx: AontuContext

    // Only unify if no syntax errors
    if (!(root as NilVal).isNil) {
      if (ctx instanceof AontuContext) {
        uctx = ctx
        // The first pass reads references from the root, as below.
        uctx.root = uctx.root ?? res
      }
      else {
        uctx = new AontuContext({
          ...(ctx || {}),
          root: res,
          err: this.err,
          explain: this.explain,
          src,
        })
      }

      uctx.err = this.err
      uctx.explain = this.explain

      const explain = null == ctx?.explain ? undefined : ctx?.explain
      const te = explain && explainOpen(uctx, explain, 'root', res)

      // A document with links is evaluated in rounds: each round the
      // document as written, with the templates of the links the last
      // round's output takes met at their targets, until no template is
      // new. A copy of the first tree is kept for the rounds after it.
      const errBase = this.err.length
      const pristine = holdsLink(res) ? res.clone(uctx, { dup: true }) : undefined
      let applied = ''
      let links: LinkSite[] = []
      for (let round = 0; ; round++) {
        // Ref-spread snapshot store (snapshotRefSpread in MapVal), shared across a round's passes.
        ; (uctx as any).snapmap = new Map()
        ; (uctx as any).untaken = new Map()

        // NOTE: if true === res.done already, then this loop never needs to run.
        const maxcc = uctx.budget.passes
        let prevCanon: string | undefined = undefined
        let lastCanon: string | undefined = undefined
        let settle = false
        let still = false
        for (this.cc = 0; this.cc < maxcc && DONE !== res.dc; this.cc++) {
          uctx.begins(this.cc)
          uctx._read.length = 0
          uctx.settle = settle
          uctx.still = still

          if (this.cc === maxcc - 1) {
            prevCanon = lastCanon ?? res.canon
          }

          res = unite(te ? uctx.clone({ explain: ec(te, 'run') }) : uctx, res, top(), 'unify')

          if (DONE !== res.dc) {
            const nowCanon = res.canon
            const same = undefined !== lastCanon && lastCanon === nowCanon
            still = settle && same
            settle = same
            lastCanon = nowCanon
          }

          uctx = uctx.clone({ root: res })
        }

        if (maxcc <= this.cc && DONE !== res.dc && 0 === uctx.err.length
          && undefined !== prevCanon && prevCanon !== res.canon) {
          makeNilErr(uctx, 'budget_passes', undefined, undefined, 'resolve', {
            budget: 'passes',
            limit: maxcc,
            paths: residuePaths(res, 4).join(' ') || '$',
          })
        }

        links = seatLinks(uctx, linksOf(res))
        const flows = undefined === pristine ? [] : flowsOf(res, links)
        const ids = flows.map((f) => f.id).join('\n')
        if (ids === applied) {
          break
        }
        if (uctx.budget.passes <= round) {
          if (0 === uctx.err.length) {
            const sent = applied.split('\n')
            makeNilErr(uctx, 'budget_passes', undefined, undefined, 'resolve', {
              budget: 'passes',
              limit: uctx.budget.passes,
              paths: [...new Set(flows.filter((f) => !sent.includes(f.id))
                .map((f) => '$.' + f.to.join('.')))].join(' '),
            })
          }
          break
        }
        applied = ids
        this.err.length = errBase
        res = new ConjunctVal({
          peg: [(pristine as Val).clone(uctx, { dup: true }), flowDoc(uctx, res, flows, 0)],
        }, uctx)
        uctx = uctx.clone({ root: res })
      }

      rankSettled(uctx, res, new Set())

      // A path in a match result not taken names something in the settled tree (ruling 107), and so does
      // one that waits on a match the schema leaves to the data, or stands in it (ruling 124), or on a `+` (ruling 147).
      const untaken: Map<string, any> = (uctx as any).untaken
      if (DONE !== res.dc) {
        heldToMatch(uctx, res)
        resultCycle(uctx, res)
        unmadeMeets(uctx, res)
      }
      if (uctx.awaits && null != uctx._ownroot) {
        unmetWraps(uctx, res)
      }
      for (const k of [...untaken.keys()].sort(cmpCodePoint)) {
        const u = untaken.get(k)
        if (undefined === u.to || namesNothing(res, u.to, uctx)) {
          makeNilErr(uctx, 'no_path', u.ref).path = u.at
        }
      }

      // A link the output takes names something the document holds.
      for (const { link, at, put } of links) {
        if (undefined === findAt(res, link.linkto)) {
          const nil = makeNilErr(uctx, 'rel_unresolved', link, undefined,
            'relate', { addr: link.peg })
          nil.path = at
          put(nil)
        }
      }

      rootLinks(res)

      // The settled tree's alias references canon as the values they
      // name (ts/src/alias.ts): attached here, once, after the last
      // pass, from the snapshot store this run kept.
      expandAliases(res, (uctx as any).snapmap, uctx.err)

      uctx.explain && explainClose(te, res)
    }

    this.res = res
  }
} /* node:coverage ignore next 19 */


export {
  Unify,
  rereadCall,
  rereadTerms,
  readsKind,
  holds,
  overOpen,
  drives,
  unplaced,
  holdsLink,
  linksOf,
  rootLinks,
  unite,
  driveArg,
  ride,
  rideOn,
}
