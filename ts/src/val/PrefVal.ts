/* Copyright (c) 2021-2025 Richard Rodger, MIT License */

import type {
  Val,
  ValSpec,
} from '../type'

import {
  DONE,
} from '../type'

import { AontuContext } from '../ctx'
import { unite } from '../unify'
import { AontuError, lostToKind, makeNilErr, overKind } from '../err'

import {
  explainOpen,
  ec,
  explainClose,
  canonRiders,
  under,
} from '../utility'


import { top } from './top'

import { FeatureVal } from './FeatureVal'
import { inTrial, openWrap, prefMet, trialUnify } from './FuncBaseVal'
import { superOf, probeOf, unprobe } from './SuperFuncVal'
import { meetRanked, unread, unsettled } from './DisjunctVal'
import { ConjunctVal } from './ConjunctVal'
import { genHeld } from '../genrec'
import { member, reads } from './RefVal'
import { throughWrap } from './RecurseVal'
import { repathInstance, WRAPPERS, awaitedCheck } from './Val'
import { grouped } from './PlusOpVal'
import { riderText } from '../rider'


function prefInnerPeg(v: Val): Val {
  let out: any = v
  while (true === out?.isPref) {
    out = out.peg
  }
  return out
}


// An arm's path is the arm's to fail, a nested default's its own, maybe() takes a stray path, and a check's argument
// reads at the check's place.
function strayRef(v: Val, which: (ref: any, at: any[]) => boolean, at?: any[]): any {
  const n: any = prefInnerPeg(v)
  const args: any[] | undefined = n.pending?.args
  const kids: any[] = true === n.isBag || true === n.isConjunct || true === n.isOp ||
    (true === n.isFunc && true !== n.isMaybeFunc) ? Object.values(n.peg) : (args ?? [])
  return true === n.isRef ? (which(n, at ?? n.path) ? n : undefined) :
    kids.reduce((found, kid) => found ?? (true === kid.isPref ? undefined :
      strayRef(kid, which, undefined === args ? undefined : n.path)), undefined)
}


// An argument that reads where its instances land, not where the call stands: a generator's template, a link's terms.
function landsElsewhere(n: any, i: number): boolean {
  return true === n.isRelateFunc ||
    (0 < i && (true === n.isEachFunc || true === n.isPackFunc || true === n.isEmitFunc || true === n.isFilterFunc))
}


// The place an argument of a call at `at` reads from: there, the child a filter's condition is tried on, or none to say.
function argPlace(n: any, i: number, at: string[]): string[] | null {
  return !landsElsewhere(n, i) ? at : true === n.isFilterFunc ? [...at, '&'] : null
}


// The paths of a term nothing evaluates that still have to name something: none at the top of maybe(), a rider's value
// there but no default's, none in a filter's condition, and no relative one in a generator's, emit's or link's template.
function strictRefs(v: Val, found: (ref: any, at: any[]) => void, base?: [number, any[]], top?: boolean,
  tmpl?: boolean, waits?: (match: any, tmpl?: boolean) => void): void {
  const n: any = prefInnerPeg(v)
  const held = true === top && n === v
  const at = (): any[] => undefined === base ? n.path : base[1].concat(n.path.slice(base[0]))
  if (true === n.isRef) {
    if (!held && (true !== tmpl || true === n.absolute)) {
      found(n, at())
    }
  }
  else if (true === n.isConjunct) {
    n.peg.forEach((kid: Val) => strictRefs(kid, found, base, held, tmpl, waits))
  }
  else if (true === n.isMaybeFunc || true === n.isFilterFunc) {
    strictRefs(n.peg[0], found, base, true === n.isMaybeFunc, tmpl, waits)
  }
  else if (held && (true === n.isAtFunc || (true === n.isFunc && WRAPPERS.has(n.funcname())))) {
    n.peg.forEach((kid: Val, i: number) => strictRefs(kid, found, base, 0 === i, tmpl, waits))
  }
  else if (undefined !== waits && awaits(n)) {
    waits(n, tmpl)
  }
  else if (true === n.isBag || true === n.isOp || true === n.isFunc) {
    // path() takes the spelling of a path handed to it, and reads nothing there.
    const read = ([, kid]: [string, any]): boolean => true !== n.isPathFunc || true !== kid.isRef
    // A declaration stands at no place, so no match in it waits there.
    Object.entries(n.peg).filter(read).forEach(([k, kid]: [string, any], i: number) =>
      strictRefs(kid, found, base, false, tmpl || landsElsewhere(n, i),
        true === n.aliasKeys?.includes(k) ? undefined : waits))
    if (true === n.spread?.cj?.isRef) {
      strictRefs(n.spread.cj, found, base, false, tmpl, waits)
    }
  }
  else {
    // A check's arguments stand where the check does, whatever position its list of them gave each.
    (n.pending?.args ?? []).forEach((kid: Val) =>
      strictRefs(kid, found, [kid.path.length, at()], false, tmpl, waits))
  }
}


// The other terms of the meets that hold a default apart, each with the steps a path takes from it.
function restTerms(ctx: AontuContext, to: any[]): [any, any[]][] {
  return to.flatMap((_, n) => (ctx._restAt?.get(to.slice(0, n).join('\u0000')) ?? [])
    .map((term: Val): [any, any[]] => [term, to.slice(n)]))
}


const lends = (term: any, parts: any[]): boolean =>
  (true === term.isDisjunct ? term.peg : [term]).some((arm: Val) => !namesNothing(arm, parts))


// Whether one of them has, or may still have, what the path names.
function restSupplies(ctx: AontuContext, to: any[]): boolean {
  return restTerms(ctx, to).some(([term, parts]) => lends(term, parts))
}


function strayIn(ctx: AontuContext, v: Val, path: any[]): any {
  return strayRef(v, (ref: any, at: any[]) => {
    const to = ([] as any[]).concat(ref.plainRefPath(at))
    ctx.readsAt(to)
    return strayHeld(ctx, to) ||
      under(path, to) && namesNothing(v, to.slice(path.length)) && !restSupplies(ctx, to)
  })
}


// Whether one of them may have lent a member to what was read from a point on.
function lent(ctx: AontuContext, from: number): boolean {
  return undefined !== ctx._restAt && ctx._read.slice(from).some((to) => restSupplies(ctx, to.split('\u0000')))
}


// Whether a path names nothing in a default that holds it, nor in what meets that.
function strayHeld(ctx: AontuContext, to: any[]): boolean {
  return !restSupplies(ctx, to) && to.some((_, n) => {
    const held = ctx._armAt?.get(to.slice(0, n).join('\u0000'))
    return undefined !== held && [held[0], held[1]].every((v) => undefined === v || namesNothing(v, to.slice(n)))
  })
}


// The first such path that leads below the place `path`, where a check's argument supplies nothing, with where it stands.
function strictStray(v: Val, path: any[]): [any, any[]] | undefined {
  let stray: [any, any[]] | undefined = undefined
  strictRefs(v, (ref: any, at: any[]) => {
    const to = ([] as any[]).concat(ref.plainRefPath(at))
    stray = stray ?? (path.length < to.length && under(path, to) ? [ref, at] : undefined)
  })
  return stray
}


// A match the schema leaves to the data, and the place of one: alone, or a term of a meet.
const awaits = (n: any): boolean => true === n.isMatchFunc && true !== n.done

const awaited = (n: any): boolean => awaits(n) || (true === n.isConjunct && n.peg.some(awaited))


// A `+` still to be made, alone, a term of a meet, or marked: what it may make is no step a path reads (ruling 147).
const sums = (n: any): boolean => (true === n.isPlusOp && true !== n.done) || (true === n.isConjunct && n.peg.some(sums))
  || ((true === n.isTypeFunc || true === n.isHideFunc) && true !== n.done && sums(n.peg[0]))


// The parent type of a default vet can't read alone, each call around a bag in it opened as the data would.
function liftOpen(ctx: AontuContext, v: any): Val {
  if (true === v.isPref) {
    return liftOpen(ctx, v.peg)
  }
  if (true === v.isFunc) {
    const opened: any = openWrap(ctx, v, true)
    return true === opened.isFunc && WRAPPERS.has(opened.funcname()) && 0 < opened.peg.length &&
      true === opened.peg[0].isPref ? liftOpen(ctx, opened.peg[0]) : superOf(ctx, opened)
  }
  if (true === v.isConjunct && !v.peg.some(awaitedCheck)) {
    return v.peg.reduce((out: Val, term: Val) => unite(ctx, out, liftOpen(ctx, term), 'pref/lift'), top())
  }
  return superOf(ctx, v)
}


// A term read where another stands, as a match reads the result it takes.
function placed(v: Val, ctx: AontuContext, path: string[] = ctx.path): Val {
  const out = v.clone(ctx, { dup: true })
  repathInstance(out, path)
  return out
}


// Whether a choice in what stands at a place, or a template there gives, holds a path into its own place, which its arm
// answers there alone.
function readsOwnArm(v: any, at: any[] = v.path): boolean {
  return true === v.isDisjunct || true === v.isPref ? unread(v, (ref: any) => {
    const to = true === ref.absolute || undefined !== ref.froot ? ref.plainRefPath() : undefined
    return undefined !== to && at.length < to.length && under(at, to)
  }) : !v.done && (true === v.isConjunct ? v.peg.some((t: any) => readsOwnArm(t, at)) : true === v.isBag &&
    (undefined !== v.spread.cj && readsOwnArm(v.spread.cj, at) || Object.values(v.peg).some((k: any) => readsOwnArm(k))))
}


// A trial leaves on its peer what a path there reads and the marks the arm carries, so each meets a copy.
function freshPeer(ctx: AontuContext, peer: Val): Val {
  return peer.isTop ? peer : peer.clone(ctx, { dup: true, path: peer.path })
}


function madeResults(ctx: AontuContext, n: any): Val[] {
  return n.results(ctx).map((result: Val) => trialUnify(ctx.clone({ path: n.path }), result, top(), true))
    .filter((result: Val | undefined) => undefined !== result)
}


// Whether a spread's template stands at a place, which may give a member there anything once the match is made.
function templated(ctx: AontuContext, n: any): boolean {
  return true === n.isBag ? undefined !== n.spread.cj :
    true === n.isConjunct ? n.peg.some((term: Val) => templated(ctx, term)) :
      awaits(n) && madeResults(ctx, n).some((result: Val) => templated(ctx, result))
}


// What the place of such a match supplies below it (ruling 124): a bag its members, a meet any term's, the match
// any result's, a path what it names, and a call still to be made, or a member under a template, whatever it will.
function supplies(ctx: AontuContext, root: Val, n: any, parts: any[], seen: string[]): boolean {
  if (0 === parts.length) {
    return true
  }
  if (true === n.isBag) {
    const kid = member(n, parts[0])
    return undefined !== kid && (undefined !== n.spread.cj || supplies(ctx, root, kid, parts.slice(1), seen))
  }
  if (true === n.isConjunct) {
    const by = (path: any[]) => n.peg.some((term: Val) => supplies(ctx, root, term, path, seen))
    return by(parts) || (templated(ctx, n) && by(parts.slice(0, 1)))
  }
  if (awaits(n)) {
    return madeResults(ctx, n).some((result: Val) => supplies(ctx, root, result, parts, seen))
  }
  if (true === n.isRef) {
    const on = onward(n, parts, seen)
    return undefined === n.plainRefPath() || (undefined !== on && !namesNothing(root, on[0], ctx, on[1], true))
  }
  return (true === n.isFunc || true === n.isOp) && true !== n.done
}


// What stands at a place of the schema's own tree: through a default, and through the one arm of a choice that has it.
function standing(v: Val, parts: any[]): any {
  const [node, left] = walked(v, parts) ?? [undefined, []]
  if (0 === left.length) {
    return node
  }
  const held = node.isPref ? [node] : node.isDisjunct ? node.peg : []
  const found = held.map((arm: Val) => standing(arm, left)).filter((n: any) => undefined !== n)
  return 1 === found.length ? found[0] : undefined
}


// A path walked through the bags it meets: where it stops and the steps left there, or nothing at a missing member.
function walked(v: Val, parts: any[]): [any, any[]] | undefined {
  let node: any = prefInnerPeg(v)
  for (let i = 0; i < parts.length; i++) {
    const bag = throughWrap(node)
    if (true !== bag.isBag) {
      return [node, parts.slice(i)]
    }
    node = member(bag, parts[i])
    if (undefined === node) {
      return undefined
    }
  }
  return [node, []]
}


// Where a path that still waits leads on: what it names with the steps left, each such path followed once.
function onward(node: any, rest: any[], seen: string[]): [any[], string[]] | undefined {
  const to = true === node.isRef ? node.plainRefPath() : undefined
  const key = (to ?? []).join('\u0000')
  return undefined === to || seen.includes(key) ? undefined : [to.concat(rest), seen.concat(key)]
}


// A path that leads into its own place, or a maybe() of one, has nothing of its own there.
const asksBelow = (v: any): boolean => true === v.isMaybeFunc ? asksBelow(v.peg[0]) :
  true === v.isRef && under(v.path, ([] as any[]).concat(v.plainRefPath()))


// A step to a member a settled value lacks, into a nested default, or into a waiting `+` no match's result leads to;
// another still waiting proves nothing, but a match the data decides holds what its terms and results supply.
function namesNothing(v: Val, parts: any[], ctx?: AontuContext, seen: string[] = [], result = false): boolean {
  const at = walked(v, parts)
  if (undefined === at || 0 === at[1].length) {
    return undefined === at
  }
  if (undefined === ctx) {
    return true === at[0].isConstraint || asksBelow(at[0]) || (true === at[0].isConjunct ?
      at[0].peg.every((term: Val) => namesNothing(term, at[1])) : at[0].done)
  }
  if (awaited(at[0])) {
    return !supplies(ctx, v, at[0], at[1], seen)
  }
  if (!result && sums(at[0])) {
    return true
  }
  const on = onward(at[0], at[1], seen)
  return undefined === on ? at[0].done : awaitedAt(v, on[0], on[1]) && namesNothing(v, on[0], ctx, on[1], result)
}


// Whether a path leads into the place of such a match, or of such a `+`, through the paths that wait on it.
function awaitedAt(v: Val, parts: any[], seen: string[] = []): boolean {
  const at = walked(v, parts)
  if (undefined === at || 0 === at[1].length) {
    return false
  }
  const on = onward(at[0], at[1], seen)
  return awaited(at[0]) || sums(at[0]) || (undefined !== on && awaitedAt(v, on[0], on[1]))
}


class PrefVal extends FeatureVal {
  isPref = true
  isGenable = true
  cjo = 30000

  // Made when first read, as most copies are never asked for it, and of the value held when it was due.
  private gate?: Val | (() => Val)


  rank: number = 0

  narrowed?: Val

  alone?: Val

  // An arm with no parent type: its own value is all a peer may leave of it.
  sole?: boolean

  // The last peer its value met, what the two make, and what refused them.
  tried?: [Val, Val | undefined, any[]]

  // Its value reads as absent.
  absent?: boolean

  // Its value as it was before its paths were read, which changes what stands there.
  before?: Val

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)


    if (spec.peg instanceof PrefVal) {
      this.rank = 1 + spec.peg.rank
    }

    this.resuper(ctx)
  }


  get superpeg(): Val {
    return this.gate = 'function' === typeof this.gate ? this.gate() : this.gate as Val
  }


  set superpeg(gate: Val) {
    this.gate = gate
  }


  resuper(ctx?: AontuContext) {
    const own = prefInnerPeg(this)
    if (this.sole) {
      this.gate = () => own.clone(ctx as AontuContext)
      return
    }
    const peg = this.alone ?? own
    // A copy shares both with the default it is of, whose paths and checks read where that stands.
    const here = (v: Val) => undefined !== ctx && (unread(v) || unsettled(v)) ? placed(v, ctx, this.path) : v
    this.gate = () => superOf(ctx as AontuContext, here(peg))

    // A gate that a meet has already narrowed stays narrowed: the override space only ever shrinks.
    if (null != this.narrowed) {
      this.superpeg = unite(ctx as AontuContext, this.superpeg, here(this.narrowed),
        'pref-narrow/' + this.id)
    }
  }


  private restand(met: Val, ctx: AontuContext, alone?: Val): Val {
    let out: Val = met
    for (let rI = 0; rI <= this.rank; rI++) {
      out = new PrefVal({ peg: out }, ctx)
    }
    (out as PrefVal).alone = alone ?? this.alone ?? prefInnerPeg(this)
    return this.place(out)
  }


  // A peer of one rank meets the override space too: either's bound holds.
  private overMet(peer: PrefVal, met: PrefVal, ctx: AontuContext): PrefVal {
    const gate = this.superpeg.same(peer.superpeg) ? this.superpeg :
      trialUnify(ctx, this.superpeg.clone(ctx), peer.superpeg)
    if (undefined === gate || met.superpeg.same(gate)) {
      return met
    }
    const stood = this.restand(prefInnerPeg(met), ctx, met.alone) as PrefVal
    stood.narrowed = gate
    stood.superpeg = gate
    return stood
  }


  // The default read on its own, before any data: in the schema's own tree under vet, with what that has
  // here where the default lacks a member (ruling 40).
  private readAlone(ctx: AontuContext, alone: Val = this.alone ?? prefInnerPeg(this)): Val | undefined {
    const root = (ctx as any)._ownroot
    const octx = ctx.clone({ root: root ?? ctx.root })
    octx._apart = true
    const read = (beside?: Val) =>
      trialUnify(octx.holdArm(this.path, alone, beside, true), placed(alone, ctx, this.path), top())
    const at = null == root ? undefined : standing(root, this.path)
    const own = read()
    return (undefined !== own && !unread(own)) || undefined === at ? own : read(prefInnerPeg(at)) ?? own
  }


  // What the parent type lifts reads on alone, beside the reading the default's peers narrow.
  private readOn(ctx: AontuContext, was: Val): Val {
    const apart = ctx.holdArm(this.path, was)
    apart._restAt = undefined
    apart._apart = true
    const here = placed(was, ctx, this.path)
    return trialUnify(apart, here.clone(ctx, { dup: true }), top()) ?? here
  }


  // Ruling 40: the parent arm lifts the default as read on its own, each template read at a member it meets first.
  private parentArm(ctx: AontuContext): Val {
    const space = placed(this.superpeg, ctx, this.path)
    // Under vet it's read as written, as evaluation reads it: a check that waits would leave it unread.
    return this.liftAlone(ctx.awaits ? ctx.asWritten() : ctx, space) ?? unite(ctx, unprobe(liftOpen(ctx,
      placed(this.readAlone(ctx) ?? this.alone ?? prefInnerPeg(this), ctx, this.path))), space, 'pref/lift')
  }


  private liftAlone(ctx: AontuContext, space: Val): Val | undefined {
    const alone = this.readAlone(ctx)
    // In one document its peers are the schema's too, so what it can't read alone lifts as they let it read.
    const own = null == (ctx as any)._ownroot && (undefined === alone || unread(alone)) ? prefInnerPeg(this) : alone
    const probe = undefined === own ? undefined : probeOf(ctx, own)
    const met = undefined === probe ? undefined : trialUnify(ctx, (own as Val).clone(ctx, { dup: true }), probe)
    const read = (undefined === met ? undefined : this.readAlone(ctx, met)) ?? own
    return undefined === read ? undefined : unite(ctx, unprobe(superOf(ctx, read)), space, 'pref/lift')
  }


  // Only a path to a place outside the default: one into it, a peer alone can answer.
  private waitsForPath(ctx: AontuContext): boolean {
    const own = undefined === this.alone && ctx.root === (ctx._ownroot ?? ctx.root) ? prefInnerPeg(this) :
      this.readAlone(ctx)
    return true !== this.absent && undefined !== own && unread(own, (ref: any) =>
      !under(this.path, ([] as any[]).concat(ref.plainRefPath())))
  }


  // Ruling 53: a path into the default's own place that names no member there, once all has settled.
  private stray(ctx: AontuContext, v: Val): Val | undefined {
    const stray = strayIn(ctx, v, this.path)
    return undefined === stray ? undefined : makeNilErr(ctx, 'no_path', stray)
  }


  // The one arm a disjunction is left with has no parent type (ruling 115).
  armAlone(ctx: AontuContext): Val {
    const own = prefInnerPeg(this)
    if (own.same(this.superpeg)) {
      return this
    }
    const out = this.clone(ctx) as PrefVal
    out.narrowed = own.clone(ctx)
    out.superpeg = out.narrowed
    out.sole = true
    return out
  }


  // Unchanged on both counts is the same preference: a new one every pass would keep the fixpoint moving for ever.
  private stand(met: Val, gate: Val, ctx: AontuContext): Val {
    if (met.same(prefInnerPeg(this)) && gate.same(this.superpeg)) {
      return this
    }
    const stood = this.restand(met, ctx) as PrefVal
    stood.narrowed = gate
    stood.superpeg = gate
    stood.sole = this.sole
    return stood
  }


  // Scalar defaults of one rank meet as the disjunctions they stand
  // for: each stands only where the other's override space admits it.
  private meetPref(peer: PrefVal, ctx: AontuContext): Val {
    const gate = trialUnify(ctx, this.superpeg.clone(ctx),
      peer.superpeg.clone(ctx))

    if (undefined === gate) {
      return makeNilErr(ctx, 'empty', this, peer, 'unify')
    }

    const strongMet = trialUnify(ctx, prefInnerPeg(this).clone(ctx),
      peer.superpeg.clone(ctx))
    const weakMet = trialUnify(ctx, this.superpeg.clone(ctx),
      prefInnerPeg(peer).clone(ctx))

    if (undefined !== strongMet && undefined !== weakMet) {
      const peg = trialUnify(ctx, prefInnerPeg(this).clone(ctx),
        prefInnerPeg(peer))

      return undefined === peg
        ? makeNilErr(ctx, 'pref_rank_clash', this, peer, 'unify')
        : this.stand(peg, gate, ctx)
    }

    return undefined !== strongMet ? this.stand(strongMet, gate, ctx)
      : undefined !== weakMet ? peer.stand(weakMet, gate, ctx)
        : gate
  }


  // An arm held at the default's place, met with the peer, and what refused them.
  meetArm(ctx: AontuContext, arm: Val, peer: Val): [Val | undefined, any[]] {
    const actx = ctx.holdArm(this.path, arm, peer)
    return inTrial(actx, (errs: any[]) => {
      const met = unite(actx, arm.clone(ctx, { dup: true }), freshPeer(ctx, peer), 'pref/arm')
      return [0 < errs.length || met.isNil ? undefined : met, errs]
    })
  }

  unify(peer: Val, ctx: AontuContext): Val {
    peer = peer ?? top()

    const te = ctx.explain && explainOpen(ctx, ctx.explain, 'Pref', this, peer)
    let out: Val = this
    let why = ''

    // Once nothing moves, a default with a path to nothing in it is read no further: that path is its error.
    let still = true === ctx.still
    if (!this.peg.done && !(still && 0 < this.dc && undefined !== strayIn(ctx, prefInnerPeg(this), this.path))) {
      const rctx = (te ? ctx.clone({ explain: ec(te, 'RES') }) : ctx)
        .holdArm(this.path, prefInnerPeg(this)).holdRest(this.path, [peer]).starred()
      const inner = prefInnerPeg(this)
      this.alone = true === ctx._apart ? undefined : this.alone
      this.before ??= true !== ctx._apart && unread(inner) ? inner.clone(ctx, { dup: true }) : undefined
      const lone = this.alone ?? (true === ctx._apart ? undefined : this.before)
      const from = ctx._read.length
      // A default its peers have met may die here, so a copy is read.
      const met = null != this.narrowed
      const peg = met ? this.peg.clone(ctx, { dup: true }) : this.peg
      rctx.err = met ? [] : rctx.err
      const errs = rctx.err.length
      const was = still ? this.peg.canon : undefined
      const read: any = unite(rctx, peg, top(), 'pref/resolve')
      const dies = read.isNil || errs < rctx.err.length
      const borrows = lent(rctx, from)
      // What stands beside can lend a path in the value a member the value lacks alone, and one that dies lifts as written.
      if (undefined !== lone && unread(lone) && (undefined !== this.alone || dies || borrows)) {
        const over = !met && dies || ctx.refusedSince(from)
        this.alone = !over && (undefined !== this.alone || borrows) ? this.readOn(ctx, lone) : lone
      }
      // One that dies leaves the parent arm, as `x | super(x)` does.
      if (met && dies) {
        out = unite(ctx, this.parentArm(ctx), peer, 'pref/over')
        explainClose(te, out)
        return out
      }
      // A default that reads as absent stays as written, since no value stands for it, and waits for nothing.
      this.absent = true === read.isAbsent
      if (!this.absent) {
        still &&= was === read.canon
        this.peg = read
        this.rank = read instanceof PrefVal ? 1 + read.rank : 0
        this.resuper(ctx)
      }
    }

    // `*nil` is `nil | super(nil)`: no arm holds a value, as in `nil | nil`.
    const inner: any = prefInnerPeg(this)
    if (true === inner.isNil && 'literal_nil' === inner.why) {
      const err = makeNilErr(ctx, 'empty', this, peer, 'unify')
      explainClose(te, err)
      return err
    }


    if (peer instanceof PrefVal) {
      why += 'pref-'
      if (this.id === peer.id) {
        out = this
        why += 'same'
      }

      else if (this.peg.id === peer.peg.id) {
        out = this.overMet(peer, this, ctx)
        why += 'same-peg'
      }

      else if (this.rank !== peer.rank) {
        out = meetRanked(ctx, this, peer)
        explainClose(te, out)
        return out
      }

      else if (true === (prefInnerPeg(this) as any).isScalar &&
        true === (prefInnerPeg(peer) as any).isScalar) {
        out = this.meetPref(peer, ctx)
        why += 'gated'
      }

      else {
        const peg = trialUnify(ctx.starred(), prefInnerPeg(this).clone(ctx, { dup: true }),
          prefInnerPeg(peer))

        out = undefined === peg
          ? makeNilErr(ctx, 'pref_rank_clash', this, peer, 'unify')
          : this.overMet(peer, this.restand(peg, ctx, peg.clone(ctx)) as PrefVal, ctx)
        why += 'rank-same'
      }
    }
    else if (true === (peer as any).isDisjunct) {
      out = meetRanked(ctx, this, peer)
      explainClose(te, out)
      return out
    }
    else if (!peer.isTop) {
      why += 'super-'

      // A path the value can't read on its own yet is read before a peer meets the preference.
      if (unread(prefInnerPeg(this)) && this.waitsForPath(ctx)) {
        const held = this.place(new ConjunctVal({ peg: [this, peer] }, ctx))
        explainClose(te, held)
        return held
      }

      const cycles = ctx._depth.cycles
      const own = this.meetArm(ctx, inner, peer)
      const met = own[0]
      // A mark that is the default's own value isn't opened: data beside a check that waits leave the meet unmade.
      if (ctx.awaits && undefined !== met && (inner.mark.hide || inner.mark.type) && prefMet(met)) {
        const held = inner.place(new ConjunctVal({ peg: [this, peer] }, ctx)) as ConjunctVal
        held.unmade = true
        this.tried = undefined
        explainClose(te, held)
        return held
      }
      // A cycle refused on the way depends on how deep it was met.
      this.tried = cycles === ctx._depth.cycles ? [peer, met, own[1]] : undefined
      // With no parent type but its value, what the value makes is all there is.
      const bare = inner.same(this.superpeg)

      if (undefined !== met) {
        // An override space the peer empties leaves the preference standing, not a conflict.
        const space = bare ? met : this.meetArm(te ? ctx.clone({ explain: ec(te, 'GATE') }) : ctx,
          this.superpeg, peer)[0]
        const gate = undefined !== space ? space : this.superpeg

        const placed = true === this.fromPlace || !reads(this)
        out = (!met.done && still ? this.stray(ctx, met) : undefined) ??
          this.stand(met, gate, ctx)
        out.fromPlace = placed

        why += 'stands'
        explainClose(te, out)
        out.dc = met.done || still ? DONE : this.dc + 1
        return out
      }

      // The override arm is trialled too, so that a failure of its own is not the code a reader sees.
      const over = bare ? own : this.meetArm(ctx, this.parentArm(ctx), peer)
      if (undefined !== over[0]) {
        explainClose(te, over[0])
        return over[0]
      }

      // A peer that arrived already failed keeps its own refusal, which isn't the default's.
      out = peer.isNil ? peer : makeNilErr(ctx, 'empty', this, peer, 'unify')
      out = lostToKind(over[1]) ? overKind(ctx, out) : out
    }
    else {
      why += 'none'
    }

    // DONE, but where its own value still waits, as a reference may: until a settling pass changes nothing.
    const waits = peer.isTop ? !this.peg.done : !prefInnerPeg(out).done
    if (waits && still) {
      out = this.stray(ctx, prefInnerPeg(peer.isTop ? this : out)) ?? out
    }
    out.dc = waits && !still ? this.dc + 1 : DONE


    ctx.explain && explainClose(te, out)

    return out
  }


  // Two that hold one value are one only where they admit the same, which no canon prints.
  same(peer: any): boolean {
    return true === peer?.isPref && (this.peg === peer.peg || this.peg.same(peer.peg)) &&
      (this.superpeg === peer.superpeg || this.superpeg.same(peer.superpeg))
  }


  clone(ctx: AontuContext, spec?: ValSpec): Val {
    let out = (super.clone(ctx, spec) as PrefVal)

    if (null != this.narrowed) {
      out.narrowed = this.narrowed
      out.superpeg = this.superpeg
    }
    out.alone = this.alone
    out.sole = this.sole
    out.absent = this.absent
    out.before = this.before
    if (true === spec?.dup && true === (this.peg as any)?.isVal) {
      out.peg = this.peg.clone(ctx, { dup: true })
    }
    return out
  }


  get canon() {
    return prefText(this, canonRiders)
  }


  gen(ctx?: AontuContext) {
    let val = this.peg

    if (val.isNil) {
      if (null == ctx) {
        throw new AontuError(val.msg)
      }
    }

    return null == this.genrec ? val.gen(ctx) : genHeld(ctx, this)
  }
}


// An operand writing an infix operator is grouped (ruling 126); a default a
// meet narrowed reads back as that meet, so its `&` stands, down its ranks too.
function prefText(v: any, text: (peg: Val) => string, lent = false): string {
  const narrowed = lent || null != v.narrowed
  const peg: any = v.peg
  const inner = true === peg.isPref && '' === riderText('', peg) &&
    !peg.mark.type && !peg.mark.hide ? prefText(peg, text, narrowed) : text(peg)
  return '*' + grouped(inner, narrowed ? '|+' : '&|+')
} /* node:coverage ignore next 21 */


export {
  PrefVal,
  prefInnerPeg,
  prefText,
  strayIn,
  strayHeld,
  restTerms,
  lends,
  freshPeer,
  readsOwnArm,
  strictRefs,
  strictStray,
  argPlace,
  landsElsewhere,
  namesNothing,
  awaitedAt,
  walked,
  placed,
}
