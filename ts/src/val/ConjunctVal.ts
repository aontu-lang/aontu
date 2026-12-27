/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  DONE,
} from '../type'

import { AontuContext } from '../ctx'

import { makeNilErr } from '../err'
import { drives, rideOn, unite } from '../unify'
import { rides } from '../rider'

import {
  AontuError
} from '../err'


import { WRAPPERS } from './FuncBaseVal'
import { JunctionVal } from './JunctionVal'
import { SealVal, shutLater, shutTerms } from './SealVal'
import { sizingResidue, unexpanded } from './BagVal'
import { spreadId } from './Val'
import { walkVals } from '../walk'

import {
  explainOpen,
  ec,
  explainClose,
} from '../utility'


import {
  top
} from './top'


class ConjunctVal extends JunctionVal {
  isConjunct = true
  isGenable = true
  cjo = 40000
  waits = false
  // What a kind refused, left as written for the copies: no progress.
  left = false
  // Made by `&`: `written` while no parenthesis is around it yet, `infix` whatever is.
  written = false
  infix = false
  // The bare open() and the close() one chain writes: a conflict where it stands.
  clash?: Val[]
  own = false
  // The meet with its data that a default left unmade over the mark that is its value.
  unmade = false

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
    this.mark.type = !!spec.mark?.type
    this.mark.hide = !!spec.mark?.hide
    this.peg = (Array.isArray(this.peg) ? this.peg : [])
      .filter((p: Val) => null != p && p.isVal)
  }

  same(peer: any): boolean {
    const within = (a: Val[], b: Val[]) => a.every((t) => b.some((u) => this.samePart(t, u)))
    return true === peer?.isConjunct && within(this.peg, peer.peg) && within(peer.peg, this.peg)
  }

  unify(peer: Val, ctx: AontuContext): Val {
    peer = peer ?? top()

    const te = ctx.explain && explainOpen(ctx, ctx.explain, 'Conjunct', this, peer)

    if (undefined !== this.clash) {
      const nil = makeNilErr(ctx, 'seal_clash', this.clash[0], this.clash[1])
      explainClose(te, nil)
      return nil
    }

    const carried: Val[] = []
    this.peg = norm(this.peg, carried, true === peer.isTop)

    if (true === (peer as any).isData && this.sealsOwn(ctx)) {
      const alone = this.apart(peer, ctx)
      if (undefined !== alone) {
        return alone
      }
    }

    // A value and its checks meet a disjunction as one: term by term, each would take every arm.
    if (true === (peer as any).isDisjunct && 1 < this.peg.length && !this.peg.some(drives)) {
      const out = peer.unify(this, ctx)
      explainClose(te, out)
      return out
    }

    // Unify each term of conjunct against peer
    let upeer: Val[] = []

    let newtype = this.mark.type || peer.mark.type
    let newhide = this.mark.hide || peer.mark.hide

    for (let vI = 0; vI < this.peg.length; vI++) {
      newtype = this.peg[vI].mark.type || newtype
      newhide = this.peg[vI].mark.hide || newhide
    }

    const data = this.peg.find((t: any) => true === t.isData)
    const lit = this.peg.some(chooses) ? this.peg.find((t: any) => isBag(t) && true !== t.isData) : undefined
    const beside = undefined === data && undefined === lit ? ctx : ctx.holdBeside(this.path, data, lit)
    // A default that settles does so with what the rest of the meet may supply in view.
    const apart = (at: AontuContext, rest: () => Val[]) => at.settle ? at.holdRest(this.path, rest()) : at

    for (let vI = 0; vI < this.peg.length; vI++) {
      const octx = apart(true === (this.peg[vI] as any).own || chooses(this.peg[vI]) ? beside : ctx,
        () => this.peg.filter((_: Val, i: number) => i !== vI))
      upeer[vI] = (this.peg[vI].done && peer.isTop) ? this.peg[vI] :
        unite(te ? octx.clone({ explain: ec(te, 'OWN') }) : octx, this.peg[vI], peer, 'cj-own')

      newtype = newtype || upeer[vI].mark.type
      newhide = newhide || upeer[vI].mark.hide

      if (upeer[vI].isNil) {
        return upeer[vI]
      }
    }

    upeer = norm(upeer, carried, false)

    // Unify terms against each other

    let outvals: Val[] = []
    let val: Val
    let open = false
    let unmet = false
    let unmade = false


    let t0 = upeer[0]

    // next_term:
    for (let pI = 0; pI < upeer.length; pI++) {
      let t1 = upeer[pI + 1]


      if (null == t1) {
        outvals.push(t0)
      }

      // Can't unite with a RefVal, unless also a RefVal with same path.
      // else if (t0 instanceof RefVal && !(t1 instanceof RefVal)) {
      else if (t0.isRef && !(t1.isRef)) {
        outvals.push(t0)
        t0 = t1
      }

      else if (t1.isRef && !(t0.isRef)) {
        outvals.push(t0)
        t0 = t1
      }

      // A close() a term that is no bag would drop seals the bag met before it, or waits for one to come.
      else if (closes(t1) && !bagOrDrives(t0)) {
        const bagI = outvals.map(isBag).lastIndexOf(true)
        if (0 <= bagI) {
          outvals[bagI] = unite(ctx, outvals[bagI], t1, 'cj-seal')
        }
        else if (outvals.some(pending)) {
          outvals.push(t0)
          t0 = t1
        }
        else {
          unmet = true
        }
      }

      else if (closes(t0) && !bagOrDrives(t1) && outvals.some(pending)) {
        outvals.push(t0)
        t0 = t1
      }


      else {
        const u0 = this.unheld(t0, t1, ctx)
        const u1 = this.unheld(t1, t0, ctx)
        val = unite(apart(te ? ctx.clone({ explain: ec(te, 'DEF') }) : ctx,
          () => [...outvals, ...upeer.slice(pI + 2)]), u0, u1, 'cj-peer-t0t1')
        newtype = newtype || val.mark.type
        newhide = newhide || val.mark.hide

        // A conjunct answer is no progress, unless it is a sizing residue
        // of other terms: a decided disjunction or one level of an
        // expanded recursion is the meet so far.
        const moved = undefined !== sizingResidue(val) && !sameTerms(val, u0, u1)
        if (val.isConjunct && !moved &&
          (true === (val as any).left || !(t0.isDisjunct || t1.isDisjunct) || sameTerms(val, u0, u1))) {
          open = open || true === (val as any).waits
          unmade = unmade || true === (val as any).unmade
          outvals.push(t0)
          t0 = t1
        }
        else if (val.isNil) {
          return val
        }
        else {
          t0 = val
        }
      }
    }

    if (unmet) {
      outvals = outvals.map((v) => shutLater(ctx, v))
    }

    let out: Val


    if (0 === outvals.length) {

      // Empty conjuncts evaporate.
      out = top()
    }

    else if (1 === outvals.length) {
      out = outvals[0]
      out.mark.type = newtype
      out.mark.hide = newhide
    }
    else {
      out = new ConjunctVal({ peg: outvals, mark: { type: newtype, hide: newhide } }, ctx)
      ; (out as ConjunctVal).own = this.own
      ; (out as ConjunctVal).unmade = unmade
      out.site.row = this.site.row
      out.site.col = this.site.col
      out.site.url = this.site.url
      out.site.len = this.site.len
      out.site.src = this.site.src
    }

    // A residual still waiting for its definition keeps the meet open.
    out.dc = !open && outvals.every((v: Val) => DONE === v.dc) ? DONE : this.dc + 1

    // A meet flattened in leaves its riders on the whole.
    for (const c of carried) {
      out = rideOn(ctx, out, c, undefined)
    }

    explainClose(te, out)

    return out
  }


  // A rider lands on a copy of a term the meet holds, as a `+` writes it.
  private unheld(t: Val, other: any, ctx: AontuContext): Val {
    return (rides(other) || null != other.reldecl) && this.peg.includes(t) ?
      t.clone(ctx, { path: t.path }) : t
  }


  // Whether a directive seals its terms, or a member they share, in a name's body too (ruling 161).
  private sealsOwn(ctx: AontuContext): boolean {
    let found = this.peg.some(sealish)
    const seen = new Set()
    const visit = (t: any): boolean => {
      found = found || sealish(t)
      if (!found && true === t.isRef) {
        walkVals(t.declared(ctx), visit, seen)
      }
      return !found
    }
    if (!found && 1 < this.peg.length) {
      this.peg.forEach((t: Val) => walkVals(t, visit, seen))
    }
    return found
  }


  // A directive's seal covers the place's own terms, not the data's (decision 44): they meet first.
  apart(peer: Val, ctx: AontuContext): Val | undefined {
    if (this.peg.some(pending)) {
      this.own = true
      const out = this.place(new ConjunctVal({ peg: [this, peer] }, ctx))
      out.dc = this.dc + 1
      return out
    }
    const bags = this.peg.every((t: any) => sealish(t) || true === t.isMap || true === t.isList)
    return bags ? unite(ctx, this.unify(top(), ctx), peer, 'cj-apart') : undefined
  }


  clone(ctx: AontuContext, spec?: ValSpec): Val {
    let out = (super.clone(ctx, spec) as ConjunctVal)
    out.own = this.own
    out.unmade = this.unmade
    out.clash = this.clash
    return out
  }


  getJunctionSymbol(): string {
    return '&'
  }


  gen(ctx?: AontuContext) {
    const residue = sizingResidue(this)
    if (undefined !== residue && null == residue.con.pending) {
      return residue.con.settleContainer(residue.bag, ctx).gen(ctx)
    }
    const recursion = unexpanded(this)
    if (undefined !== recursion) {
      return recursion.gen(ctx)
    }

    // Unresolved conjunct cannot be generated, so always an error.
    let nil = makeNilErr(
      ctx,
      'conjunct',
      this, // (formatPath(this.peg, this.absolute) as any),
      undefined
    )

    nil.path = this.path
    nil.site.url = this.site.url
    nil.site.row = this.site.row
    nil.site.col = this.site.col


    if (null == ctx) {
      throw new AontuError(nil.msg)
    }

    return undefined
  }
}


function sameTerms(cj: any, t0: Val, t1: Val): boolean {
  return 2 === cj.peg.length && cj.peg.includes(t0) && cj.peg.includes(t1)
}


const bareDirective = (t: any): boolean =>
  (true === t.isCloseFunc || true === t.isOpenFunc) && 0 === t.peg.length

const isBag = (t: any): boolean => true === t.isMap || true === t.isList

const closes = (t: any): boolean => true === t.isSeal && t.closed

// A selection or a must that waits, or a choice or a wrapper with one in it: each reads what stands beside it.
const chooses = (t: any): boolean => (true === t.isMatchFunc && true !== t.done) || 'must' === t.pending?.atom ||
  ((true === t.isDisjunct || true === t.isConjunct) && t.peg.some(chooses)) || (true === t.isPref && chooses(t.peg)) ||
  (true === t.isFunc && WRAPPERS.has(t.funcname()) && t.peg.slice(0, 1).some(chooses))

const bagOrDrives = (t: any): boolean => isBag(t) || true === t.isSeal || true === t.isTop || drives(t)

// A path or a call whose value is still to come, which a seal at its place waits for (ruling 121).
const pending = (t: any): boolean =>
  true === t.isRef || (true === t.isFunc && !bareDirective(t) && DONE !== t.dc)

// A seal, or a call that says itself whether its value is sealed.
const sealsItself = (t: any): boolean => true === t.isSeal || true === t.isCloseFunc || true === t.isOpenFunc

// A member a sealed bag finds still to be made takes a seal of its own, which waits for its value (ruling 128).
function sealsMade(ctx: AontuContext, child: Val): Val {
  const terms: Val[] = true === child.isConjunct ? (child as any).peg : [child]
  if (!terms.some(pending) || terms.some(sealsItself)) {
    return child
  }
  const seal = new SealVal({ closed: true, beneath: true } as any, ctx)
  const out = child.place(new ConjunctVal({ peg: [...terms, seal] }, ctx))
  out.path = child.path
  return out
}

// A bare directive still to fold, or a bag one sealed.
const sealish = (t: any): boolean =>
  true === t.isSeal || bareDirective(t) || true === t.dirSealed || true === t.shuts

// Where `driven`, a staged call is read as it came to stand: a fold that waits shows its arguments as written.
function holdsRef(v: any, relative = false, driven = false): boolean {
  let found = false
  const seen = new Set()
  const visit = (t: any): boolean => {
    found = found || (true === t.isRef && !(relative && t.absolute))
    const args = driven && true === t.staged ? t.given ?? t.written : undefined
    args?.forEach((a: Val) => walkVals(a, visit, seen))
    return !found && undefined === args
  }
  walkVals(v, visit, seen)
  return found
}


// A bare directive in the argument of copy, pref or super acts where the value lands, beside the
// call (decision 46); not in a meet with a peer or beside a path, which may hold or read the data.
// An open() leaves only copy's, as the value of pref or super keeps its argument's seals.
function landed(t: any, lift: boolean): Val[] {
  if (lift && (true === t.isCopyFunc || true === t.isPrefFunc || true === t.isSuperFunc) &&
    1 === t.peg.length && !holdsRef(t.peg[0])) {
    const inner = placeTerms(t.peg[0])
    const lifts = (u: any): boolean => bareDirective(u) && (true === t.isCopyFunc || true === u.isCloseFunc)
    const rest = inner.filter((u: any) => !lifts(u))
    if (0 < rest.length && rest.length < inner.length) {
      const call: any = t.make(undefined, {
        peg: [1 === rest.length ? rest[0] : new ConjunctVal({ peg: rest })],
        mark: { type: t.mark.type, hide: t.mark.hide },
      })
      call.site = t.site
      call.path = t.path
      call.copyMade = t.copyMade
      return [...inner.filter(lifts), call]
    }
  }
  return [t]
}


// The terms a meet holds at its place, written as a chain or not.
function placeTerms(t: any): Val[] {
  return true === t.isConjunct && undefined === t.clash ? t.peg.flatMap(placeTerms) : landed(t, true)
}


// Normalize Conjunct:
// - flatten child conjuncts
// - consistent sorting of terms
function pends(v: any): boolean {
  return true !== v.done && (true === v.isRef || true === v.isFunc || true === v.isConjunct)
}


// A default whose value is a call still to be made.
function waitsDefault(v: any): boolean {
  return true === v.isPref ? (true === v.peg.isPref ? waitsDefault(v.peg) : pends(v.peg)) :
    true === v.isDisjunct && v.peg.some(waitsDefault)
}


function norm(terms: Val[], carried: Val[], lift: boolean): Val[] {

  let expand: Val[] = []
  for (const t of terms) {
    if (t.isConjunct && true !== (t as any).own && undefined === (t as any).clash) {
      if (rides(t)) {
        carried.push(t)
      }
      for (const u of t.peg) {
        expand.push(...landed(u, lift).flatMap(shutTerms))
      }
    }
    else {
      expand.push(...landed(t, lift).flatMap(shutTerms))
    }
  }


  // Consistent ordering ensures order independent unification.
  // Skip sort when already in order (common case).
  let sorted = true
  for (let i = 1; i < expand.length; i++) {
    if (expand[i - 1].cjo > expand[i].cjo) {
      sorted = false
      break
    }
  }

  if (!sorted) {
    expand.sort((a: Val, b: Val) => a.cjo - b.cjo)
  }


  // A repeated waiting match, check or default adds nothing, nor a residual met again.
  const seen = new Set<string>()
  return expand.filter((t: any) => {
    const key: string | undefined = true === t.isRecurse ?
      '\u0000' + t.target.join('\u0000') :
      null != t.pending ? t.canon + '\u0000' + t.path.join('\u0000') :
        (true === t.isMatchFunc && true !== t.done) || (waitsDefault(t) && !rides(t)) ? t.canon : undefined
    return undefined === key || seen.size !== seen.add(key).size
  })
}


// A spread's template meets each member without the marks written around
// it (ruling 39), through a meet and the other riders; a term rebuilt
// without them keeps its source's identity (spreadId), as members record it.
function unmarkedTemplate(cj: Val, ctx: AontuContext): Val {
  const t: any = cj
  if ((true === t.isHideFunc || true === t.isTypeFunc) && 0 < t.peg.length) {
    return unmarkedTemplate(t.peg[0], ctx)
  }
  const rider = true === t.isMetaFunc || true === t.isDeprecateFunc || true === t.isIdentFunc ||
    true === t.arrives
  if (!rider && true !== t.isConjunct) {
    return cj
  }
  if (undefined === t._unmarked) {
    const peg = rider ? [unmarkedTemplate(t.peg[0], ctx), ...t.peg.slice(1)] :
      t.peg.map((p: Val) => unmarkedTemplate(p, ctx))
    t._unmarked = cj
    if (peg.some((p: Val, i: number) => p !== t.peg[i])) {
      t._unmarked = cj.clone(ctx)
      t._unmarked.peg = peg
      t._unmarked._sid = spreadId(cj)
    }
  }
  return t._unmarked
} /* node:coverage ignore next 14 */


export {
  norm,
  pends,
  waitsDefault,
  bareDirective,
  sealish,
  sealsMade,
  holdsRef,
  placeTerms,
  ConjunctVal,
  unmarkedTemplate,
}
