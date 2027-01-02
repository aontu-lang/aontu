/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  DONE,
} from '../type'

import { AontuContext } from '../ctx'

import { AontuError, descErr, lostToKind, makeNilErr, overKind } from '../err'
import { exactJSON } from '../exactjson'
import { rereadTerms, ride, unite } from '../unify'
import { sameRec } from '../rider'

import {
  walk,
  explainOpen,
  ec,
  explainClose,
} from '../utility'

import {
  Site
} from '../site'

import {
  top
} from './top'

import { TRIAL_NIL } from '../val/NilVal'
import { PrefVal, freshPeer, prefInnerPeg, strayIn } from '../val/PrefVal'
import { offKind, trialUnify } from '../val/FuncBaseVal'
import { holdsReread, reads } from '../val/RefVal'
import { armAdmits } from '../val/admission'
import { JunctionVal } from '../val/JunctionVal'
import { ConjunctVal, pends, waitsDefault } from '../val/ConjunctVal'
import { joinFlows } from '../val/PathVal'


class DisjunctVal extends JunctionVal {
  isDisjunct = true
  isGenable = true
  cjo = 35000

  prefsRanked = false

  // An arm was lost to a kind, so a copy may have it.
  lostArm = false

  constructor(
    spec: {
      peg: Val[]
    },
    ctx?: AontuContext,
    _sites?: Site[]
  ) {
    super(spec, ctx)
  }


  // NOTE: mutation!
  append(peer: Val): DisjunctVal {
    super.append(peer)
    this.prefsRanked = false
    return this
  }


  same(peer: any): boolean {
    return true === peer?.isDisjunct && this.sameParts(peer) &&
      this.peg.every((arm: any, i: number) => arm.rank === peer.peg[i].rank)
  }


  unify(peer: Val, ctx: AontuContext): Val {
    peer = peer ?? top()

    const te = ctx.explain && explainOpen(ctx, ctx.explain, 'Disjunct', this, peer)

    // Reading an arm can change it in place.
    const written = undefined === this.reread && this.peg.some(reads) ?
      this.clone(ctx, { path: this.path, dup: true }) as DisjunctVal : undefined

    // An arm that isn't read yet is read, the peer held, before the disjunction meets the peer:
    // a default that reaches the arm stands as the arm it is whenever it settles (ruling 89).
    if (!peer.isTop && this.peg.some(pends) && !this.readArms(peer, ctx, written)) {
      const held = this.place(new ConjunctVal({ peg: [this, peer] }, ctx))
      explainClose(te, held)
      return held
    }

    if (!this.prefsRanked) {
      const ranked = this.rankPrefs(ctx)
      // A clash between equal-rank defaults refuses for the whole
      // disjunction (R2): the disagreement IS the answer.
      if (null != ranked && ranked.isNil) {
        return ranked
      }
    }


    // What a path or a call gives meets the whole choice: arm by arm, each default would stand alone.
    const p: any = peer
    if (!p.done && (true === p.isRef || true === p.isVar || true === p.isFunc)) {
      const out = peer.unify(this, ctx)
      explainClose(te, out)
      return out
    }

    let done = true

    let oval: Val[] = []

    // The peer's annotations ride the result once, not each member, so a
    // disjunction met with itself is itself.
    const annotated = null != (peer as any).meta || null != (peer as any).deprecation ||
      null != (peer as any).via || null != (peer as any).through || null != (peer as any).reldecl
    const member: any = annotated ? peer.clone(ctx, { path: peer.path }) : peer
    if (annotated) {
      member.meta = undefined
      member.deprecation = undefined
      member.via = undefined
      member.through = undefined
      member.reldecl = undefined
    }

    if (member instanceof PrefVal ||
      member instanceof DisjunctVal && undefined !== (leadRank(this) ?? leadRank(member))) {
      const out = meetRanked(ctx, this, member)
      if (annotated) {
        ride(out, undefined, peer)
      }
      explainClose(te, out)
      return out
    }

    const savedErr = ctx.err
    const savedTrialMode = ctx._trialMode
    const ownErr = Object.prototype.hasOwnProperty.call(ctx, 'err')
    const ownTrialMode =
      Object.prototype.hasOwnProperty.call(ctx, '_trialMode')
    ctx._trialMode = true
    const ownUntaken = Object.prototype.hasOwnProperty.call(ctx, 'untaken')
    const savedUntaken = (ctx as any).untaken
    ; (ctx as any).untaken = undefined
    let gate: [number, Val][] | undefined = undefined
    let waits: boolean | undefined = undefined
    let lost = this.lostArm
    try {
      for (let vI = 0; vI < this.peg.length; vI++) {
        const v = this.peg[vI]
        const trialErr: any[] = []
        ctx.err = trialErr
        const placed = true === v.fromPlace || (!peer.isTop && !reads(v))

        const mine = freshPeer(ctx, member)
        oval[vI] = unite((te ? ctx.clone({ explain: ec(te, 'DIST:' + vI) }) : ctx)
          .holdArm(this.path, prefInnerPeg(v), member), v, mine, 'dj-peer')

        // An arm's path into its own place that names nothing fails the arm, once all has settled.
        if (0 < trialErr.length || holdsUnmetNil(oval[vI]) ||
          (ctx.settle && !ctx.aside && undefined !== strayIn(ctx, oval[vI], this.path))) {
          oval[vI] = TRIAL_NIL
          lost = this.lose(written, trialErr) || lost
        }
        else if (v instanceof PrefVal && !peer.isTop) {
          // A candidate for the admission gate below: a non-pref,
          // non-top peer met a preference inside this disjunction.
          ; (gate = gate ?? []).push([vI, mine])
        }
        else if (true === v.parentType) {
          oval[vI] = parentMarked(ctx, oval[vI], true)
        }
        if (!oval[vI].isNil) {
          oval[vI].fromPlace = placed
        }

        done = done && DONE === oval[vI].dc
      }

      if (undefined !== gate) {
        // An arm `*x` is the arm `x` of rank one, with no parent type:
        // a peer its own value refuses kills it.
        for (const gated of gate) {
          const gI = gated[0]
          // The trial is against a CLONE: the preferred value must
          // stay pristine for the surviving preference (the
          // MatchFuncVal.resolve precedent).
          const pref = this.peg[gI] as PrefVal
          const tried: any[] = pref.tried?.[0] === gated[1] ? pref.tried.slice(1) :
            pref.meetArm(ctx, prefInnerPeg(pref), member)
          const met = tried[0]
          if (undefined === met) {
            oval[gI] = TRIAL_NIL
            lost = this.lose(written, tried[1]) || lost
          }
          else if (unsettled(met)) {
            // Its gate can't answer yet, so the arm stands with no parent type to fall back on, where paths can read it.
            const reads = unread(met)
            const stands = oval[gI] instanceof PrefVal && (true === (peer as any).isBag || !reads)
            waits = reads ? !stands || true === waits : waits
            oval[gI] = stands ? (oval[gI] as PrefVal).armAlone(ctx) : oval[gI]
          }
        }
      }
    }
    finally {
      if (ownTrialMode) {
        ctx._trialMode = savedTrialMode
      }
      else {
        delete (ctx as any)._trialMode
      }
      if (ownUntaken) {
        ; (ctx as any).untaken = savedUntaken
      }
      else {
        delete (ctx as any).untaken
      }
      if (ownErr) {
        ctx.err = savedErr
      }
      else {
        delete (ctx as any).err
      }
    }

    // Remove duplicates, and normalize
    if (1 < oval.length) {
      for (let vI = 0; vI < oval.length; vI++) {
        oval.splice(vI, 1, ...flatArms(oval[vI]))
      }

      dedupArms(ctx, oval, false)
    }

    // Outside the 1<length block: a SINGLE-member disjunction (e.g. a
    // rankPrefs collapse) whose one member fails the trial or the
    // admission gate must reach the `empty` refusal below, not
    // return the trial sentinel as if it were the answer.
    oval = oval.filter(v => !v.isNil)

    // The last arm left is no choice, so while its gate can't answer the meet is tried again.
    if (true !== ctx.still && undefined !== waits && (waits || 1 === oval.length)) {
      const held = this.place(new ConjunctVal({ peg: [this, peer] }, ctx))
      explainClose(te, held)
      return held
    }

    let out: Val

    if (1 == oval.length) {
      out = oval[0] instanceof PrefVal ? oval[0].armAlone(ctx) : parentMarked(ctx, oval[0], false)
    }
    else if (0 == oval.length) {
      const nil = makeNilErr(ctx, 'empty', this, peer)
      return lost ? overKind(ctx, nil) : nil
    }
    else {
      out = new DisjunctVal({ peg: oval }, ctx)
      this.place(out)
      out.dc = done ? DONE : this.dc + 1
    }

    if (annotated) {
      ride(out, undefined, peer)
    }

    explainClose(te, out)

    return out
  }


  // A copy makes again, where it lands, an arm lost to the kind a path read here (ruling 26).
  private lose(written: DisjunctVal | undefined, errs: any[]): boolean {
    const over = lostToKind(errs)
    if (over && undefined !== written) {
      written.lostArm = true
      this.reread = [written]
    }
    return over
  }


  // Reads each arm that isn't read yet; false where one still waits.
  readArms(peer: Val, ctx: AontuContext, written?: DisjunctVal): boolean {
    const arms: Val[] = []
    for (const v of this.peg) {
      if (!pends(v)) {
        arms.push(v)
        continue
      }
      const rctx: any = ctx.holdArm(this.path, prefInnerPeg(v), peer).holdRest(this.path, [peer])
      rctx.err = []
      rctx._trialMode = true
      rctx.untaken = undefined
      const read = offKind(rctx, prefInnerPeg(v), peer) ?? unite(rctx, v, top(), 'dj-read')
      if (0 === rctx.err.length && !read.isNil &&
        !(ctx.settle && !ctx.aside && undefined !== strayIn(rctx, read, this.path))) {
        read.fromPlace = v.fromPlace
        arms.push(...flatArms(read))
      }
      else {
        this.lostArm = this.lose(written, rctx.err) || this.lostArm
      }
    }
    this.peg = arms
    this.prefsRanked = false
    // An arm that waits for a check alone meets the peer as it is, once all has settled.
    return !arms.some((v: any) => pends(v) && !(true === ctx.settle && true === v.isConjunct && !v.peg.some(pends)))
  }


  rankPrefs(ctx: AontuContext): Val | undefined {
    const prefs: number[] = []

    // A star over a call or a path adds to the rank of what it reads as (ruling 89).
    for (let vI = 0; vI < this.peg.length; vI++) {
      const v: any = this.peg[vI]
      if (v instanceof PrefVal && !v.peg.done && (true === v.peg.isRef || true === v.peg.isPrefFunc)) {
        const rctx = ctx.clone({ err: [], collect: true })
        const read: any = unite(rctx, v.clone(ctx), top(), 'dj-rank')
        if (0 < rctx.err.length || true === read.isNil) {
          continue
        }
        if (!read.peg?.done) {
          return undefined
        }
        this.peg[vI] = read
      }
    }

    for (let vI = 0; vI < this.peg.length; vI++) {
      const v = this.peg[vI]
      if (v.isDisjunct) {
        const subrank = (v as DisjunctVal).rankPrefs(ctx)
        if (null != subrank && subrank.isNil) {
          return subrank
        }
        if (subrank instanceof PrefVal) {
          this.peg[vI] = subrank
        }
      }
      if (this.peg[vI] instanceof PrefVal) {
        prefs.push(vI)
      }
    }

    // Only the defaults the rank rule picks fold.
    const lead = Math.min(...prefs.map((vI) => this.peg[vI].rank))
    const written = this.peg.slice()
    let first: number | undefined = undefined
    let at: number | undefined = undefined
    for (const vI of prefs) {
      const pref = this.peg[vI]
      if (lead === pref.rank && undefined === at) {
        at = vI
      }
      else if (lead === pref.rank) {
        // Twins that differ in their output records do not fold into one.
        const folded = sameRec(pref, this.peg[at as number]) ? pref.unify(this.peg[at as number], ctx) :
          makeNilErr(ctx, 'pref_rank_clash', pref, this.peg[at as number], 'unify')
        if (folded.isNil) {
          return folded
        }
        this.peg[at as number] = folded
        // The arms the fold stands for stay at rank 0, so the disjunction admits no wider.
        this.peg[vI] = unranked(written[vI], ctx)
        first = at
      }
    }

    if (undefined !== first) {
      this.peg.splice(first + 1, 0, unranked(written[first], ctx))
    }
    this.peg = this.peg.filter((p: any) => null != p)
    this.prefsRanked = true

    if (1 === this.peg.length && this.peg[0] instanceof PrefVal) {
      return this.peg[0]
    }

    return undefined
  }


  clone(ctx: AontuContext, spec?: ValSpec): Val {
    let out = (super.clone(ctx, spec) as DisjunctVal)
    return out
  }


  getJunctionSymbol(): string {
    return '|'
  }


  gen(ctx: AontuContext) {
    if (0 < this.peg.length) {
      // Ranking may not have run when gen is reached without a prior
      // unify (a library caller generating a freshly parsed tree), and
      // it is what guarantees at most one preference stands here.
      if (!this.prefsRanked) {
        this.rankPrefs(ctx)
      }

      const toward = ctx?._toward
      if (undefined !== toward && 1 < this.peg.length && this.peg.some((arm: any) =>
        armAdmits(true === arm.isPref ? arm.peg : arm, ctx, toward.v))) {
        return toward.v
      }

      const best: Val = this.arm()

      if (!(best instanceof PrefVal) && 1 < this.peg.length) {
        const read = armsAlike(this.peg, ctx, true)
        const alike = undefined === read || true === ctx.plain ? read : armsAlike(this.peg, ctx, false)
        if (undefined !== alike) {
          return alike.out
        }

        const nerr = makeNilErr(ctx, 'disjunct_no_gen', this)
        descErr(nerr, ctx)
        ctx?.adderr(nerr)

        if (null == ctx || !ctx.collect) {
          throw new AontuError(nerr.msg, [nerr])
        }

        return undefined
      }

      return best.gen(ctx)
    }

    return super.gen(ctx)
  }


  // What the choice comes to: its best default, or any of its arms where they are alike.
  arm(): Val {
    const prefs = this.peg.filter((v: Val) => v instanceof PrefVal) as PrefVal[]
    return 0 === prefs.length ? this.peg[0] : prefs.reduce((best, p) => p.rank < best.rank ? p : best)
  }
}


// A default's parent type is no arm of the disjunction the default reaches (ruling 89).
function flatArms(v: any): Val[] {
  const arms: Val[] = true === v.isDisjunct ? v.peg.filter((m: Val) => true !== m.parentType) : [v]
  arms.forEach((m: Val) => m.fromPlace = v.fromPlace)
  return arms
}


// The arm preferring nothing, however deep its disjunctions go.
function unranked(v: Val, ctx: AontuContext): Val {
  const arm: any = prefInnerPeg(v)
  return true === arm.isDisjunct ?
    arm.place(new DisjunctVal({ peg: arm.peg.map((a: Val) => unranked(a, ctx)) }, ctx)) : arm
}


function inParts(v: any, which: (part: any) => boolean): boolean {
  const parts = true === v.isBag || true === v.isJunction || true === v.isFunc || true === v.isOp
  return parts && Object.values(v.peg).some(which)
}


function unread(v: any, which?: (ref: any) => boolean): boolean {
  const n: any = prefInnerPeg(v)
  return true === n.isRef ? undefined === which || which(n) : inParts(n, (k) => unread(k, which))
}


// Whether a path, a call, a sum, or a check in it still waits; a kind that nothing meets waits for nothing.
function unsettled(v: any): boolean {
  const n: any = true === v.isExpect ? v.peg : prefInnerPeg(v)
  return true !== n.done && (true === n.isRef || true === n.isFunc || true === n.isOp || null != n.pending ||
    inParts(n, unsettled))
}


// A mark on one arm cannot hide its visible twin. Compare a marked bag
// without the marks the wrapper put on its members, leaving the arm intact.
function unmarkedBagArm(ctx: AontuContext, v: Val): Val {
  if (!v.isBag) {
    return v
  }
  return walk(v.clone(ctx, { dup: true }), (_, t) => {
    t.mark.type = false
    t.mark.hide = false
    return t
  })
}


function dedupArms(ctx: AontuContext, oval: Val[], ranked: boolean): void {
  // Dedup: duplicate Vals in the disjunct are replaced with the
  // trial sentinel, which is filtered out a few lines below.
  for (let vI = 0; vI < oval.length; vI++) {
    for (let kI = vI + 1; kI < oval.length; kI++) {
      const a: any = oval[vI]
      const b: any = oval[kI]
      // Twin defaults leave the value at rank 0 beside the default, as the fold does.
      const plain = !ranked && true === a.isPref && true === b.isPref && a.rank === b.rank ?
        unranked(a, ctx) : TRIAL_NIL
      const markedA = a.mark.hide || a.mark.type
      const markedB = b.mark.hide || b.mark.type
      const [keep, drop] = markedA && !markedB ? [b, a] : [a, b]
      const other = markedA !== markedB && keep.isBag ? unmarkedBagArm(ctx, drop) : drop
      if (other.same(keep) && sameRec(b, a)) {
        oval[vI] = eitherRead(ctx, keepRiders(ctx, keep, drop), a, b)
        oval[kI] = plain
        continue
      }

      if (true === a.isPref && true === b.isPref
        && prefInnerPeg(a).same(prefInnerPeg(b)) && sameRec(a, b)) {
        if ((a as PrefVal).rank <= (b as PrefVal).rank) {
          oval[vI] = eitherRead(ctx, keepRiders(ctx, a, b), a, b)
          oval[kI] = plain
        }
        else {
          oval[kI] = eitherRead(ctx, keepRiders(ctx, b, a), a, b)
          oval[vI] = plain
          break
        }
      }
      // A plain arm the ranked meet makes beside a preferred one of the
      // same value adds nothing to it.
      else if (ranked && (true === a.isPref) !== (true === b.isPref)
        && prefInnerPeg(a).same(prefInnerPeg(b)) && sameRec(a, b)) {
        oval[vI] = eitherRead(ctx, true === a.isPref ? keepRiders(ctx, a, b) : keepRiders(ctx, b, a), a, b)
        oval[kI] = TRIAL_NIL
      }
    }
  }
}


// Arms alike where the choice stands may read apart in a copy, so the one kept stands for each there.
function eitherRead(ctx: AontuContext, kept: Val, a: Val, b: Val): Val {
  if (!holdsReread(a) && !holdsReread(b)) {
    return kept
  }
  const written = [a, b].map((v) => {
    const terms = rereadTerms(v)
    return 0 === terms.length ? v : 1 === terms.length ? terms[0] : v.place(new ConjunctVal({ peg: terms }, ctx))
  })
  const out: any = kept.clone(ctx, { path: kept.path })
  out.reread = [a.place(new DisjunctVal({ peg: written }, ctx))]
  out.fromPlace = a.fromPlace && b.fromPlace
  return out
}


// THE RANKED MEET: where a default meets another term, the side with the
// stronger rank goes outermost and the other meets each of its arms, so a
// weaker default stands under a stronger one (rulings 41 and 42), and where
// two lead with one rank each side's defaults meet the other's (decision
// 43). An arm's rank counts its stars.
type Arm = [number, Val, Val[], boolean?]


// With such a default the two are held, and meet once it's made: arm by arm, each meet before that would multiply the arms.
function meetRanked(ctx: AontuContext, a: Val, b: Val): Val {
  if (true !== ctx.still && (waitsDefault(a) || waitsDefault(b))) {
    const held: any = (a as any).place(new ConjunctVal({ peg: [a, b] }, ctx))
    held.waits = true
    return held
  }
  const arms = meetArms(ctx, a, b)
  return 0 === arms.length ? makeNilErr(ctx, 'empty', a, b) : armsVal(ctx, a, arms)
}


function nodeOf(v: Val): boolean {
  return v instanceof DisjunctVal || v instanceof PrefVal
}


// A preferred arm's preference layers carry its riders through the meet.
function armOf(v: Val, par?: boolean): Arm[] {
  return v instanceof PrefVal ? [[v.rank + 1, prefInnerPeg(v), prefLayers(v)]] :
    v instanceof DisjunctVal ? v.peg.flatMap((m: Val) => armOf(m, m.parentType)) : [[0, v, [], par]]
}


function prefLayers(v: Val): Val[] {
  const out: Val[] = []
  for (let p: any = v; true === p?.isPref; p = p.peg) {
    out.push(p)
  }
  return out
}


// A lone preference `*x` is `x | super(x)`, the second arm marked as its parent type.
function armsOf(v: Val, par?: boolean): Arm[] {
  return v instanceof PrefVal ? [[v.rank + 1, prefInnerPeg(v), []], [0, v.superpeg, [], true]] : armOf(v, par)
}


function leadRank(v: Val): number | undefined {
  const ranks = armsOf(v).map((p) => p[0]).filter((r) => 0 < r)
  return 0 === ranks.length ? undefined : Math.min(...ranks)
}


// What an arm of rank 0 is: a lone preference's parent type, or an arm a document wrote.
type Kind = 'par' | 'writ' | undefined


// A parent type keeps its mark where it narrows, and gives way to an arm a document wrote.
function meetArms(ctx: AontuContext, a: Val, b: Val, ka?: Kind, kb?: Kind): Arm[] {
  if (!nodeOf(a) && !nodeOf(b)) {
    const met = trialUnify(ctx, freshPeer(ctx, a), freshPeer(ctx, b))
    return undefined === met ? [] :
      armsOf(met, ('par' === ka || 'par' === kb) && 'writ' !== ka && 'writ' !== kb)
  }
  const ra = leadRank(a)
  const rb = leadRank(b)
  if (undefined !== ra && ra === rb) {
    return tieArms(ctx, ra, a, b)
  }
  return undefined !== ra && (undefined === rb || ra < rb) || undefined === rb && nodeOf(a) ?
    spread(ctx, a, armsOf(a), (x, kx) => meetArms(ctx, x, b, kx, kb)) :
    spread(ctx, a, armsOf(b), (y, ky) => meetArms(ctx, a, y, ka, ky))
}


function spread(ctx: AontuContext, home: Val, arms: Arm[], meet: (v: Val, k: Kind) => Arm[]): Arm[] {
  return arms.flatMap(([r, v, s, par]) =>
    ranked(ctx, home, r, meet(v, 0 < r ? undefined : par ? 'par' : 'writ'), s))
}


function ranked(ctx: AontuContext, home: Val, r: number, arms: Arm[], s: Val[]): Arm[] {
  return 0 === arms.length ? [] : 0 === r ? arms : [[r, armsVal(ctx, home, arms), s]]
}


function tieArms(ctx: AontuContext, r: number, a: Val, b: Val): Arm[] {
  const at = (v: Val) => armsOf(v).filter((p) => p[0] === r)
  const off = (v: Val) => armsOf(v).filter((p) => p[0] !== r)
  const pairs = at(a).flatMap((p) => at(b).map((q): [Arm[], Val[]] =>
    [meetArms(ctx, p[1], q[1]), [...p[2], ...q[2]]]))
  const live = pairs.some((m) => 0 < m[0].length)
  const k = live ? r + 1 : r
  const arms = [
    ...pairs.flatMap((m) => ranked(ctx, a, r, m[0], m[1])),
    ...at(a).flatMap((p) => ranked(ctx, a, k, spread(ctx, a, off(b), (y, ky) => meetArms(ctx, p[1], y, undefined, ky)), p[2])),
    ...at(b).flatMap((q) => ranked(ctx, a, k, spread(ctx, a, off(a), (x, kx) => meetArms(ctx, x, q[1], kx)), q[2])),
  ]
  // Parent types on both sides meet in the parent type of the default the sides make.
  const kind = (arms: Arm[]): Kind => arms.every((p) => true === p[3]) ? 'par' : 'writ'
  const rest = meetArms(ctx, armsVal(ctx, a, off(a)), armsVal(ctx, a, off(b)), kind(off(a)), kind(off(b)))
  return [...(live ? ranked(ctx, a, r, arms, []) : arms), ...rest]
}


// A member's mark is set on a copy, so the value met stays as it was.
function parentMarked(ctx: AontuContext, v: Val, par: boolean): Val {
  if (par === (true === v.parentType)) {
    return v
  }
  const out = v.clone(ctx, { path: v.path })
  out.parentType = par ? true : undefined
  return out
}


function armsVal(ctx: AontuContext, home: Val, arms: Arm[]): Val {
  const pegs = arms.map(([r, v, s, par]) => {
    for (let rI = 0; rI < r; rI++) {
      v = (rI === r - 1 ? s[0] ?? v : v).place(new PrefVal({ peg: v }, ctx))
    }
    for (const layer of s) {
      ride(v, layer, undefined)
    }
    return 0 === r ? parentMarked(ctx, v, true === par) : v
  })
  dedupArms(ctx, pegs, true)
  const kept = pegs.filter((v) => !v.isNil)
  if (1 === kept.length) {
    const one: any = prefInnerPeg(kept[0]).clone(ctx)
    // A preferred arm carries its own marks, even when the value inside it is hidden.
    one.mark.hide = kept[0].mark.hide
    one.mark.type = kept[0].mark.type
    ride(one, kept[0], undefined)
    one.parentType = undefined
    return one
  }
  const out = home.place(new DisjunctVal({ peg: kept }, ctx))
  out.dc = arms.every((p) => DONE === p[1].dc) ? DONE : home.dc + 1
  return out
}


// Generated output with the number KINDS the JSON loses: `1` and
// `1.0` generate the same digits, and are still different values.
// A member dropped as a duplicate leaves its riders on the survivor, at
// every depth, so the join is as order-free as the meet.
function keepRiders(ctx: AontuContext, keep: Val, drop: any, sends: boolean = true): Val {
  if (!ridden(drop)) {
    return keep
  }
  const out: any = keep.clone(ctx, { dup: true })
  ride(out, keep, drop)
  // The twins' links are both sent only where neither outranks the other.
  sends = sends && !(true === keep.isPref && true === drop.isPref && (keep as any).rank !== drop.rank)
  if (sends) {
    out.flows = joinFlows(out.flows, drop.flows)
  }
  if (true === drop.isPref && true !== out.isPref) {
    // A twin of a higher rank holds one more preference layer.
    return keepRiders(ctx, out, drop.peg, sends)
  }
  if (true === out.isPref) {
    out.peg = keepRiders(ctx, out.peg, drop.peg, sends)
    return out
  }
  for (const k of inParts(out, () => true) ? Object.keys(out.peg) : []) {
    const twins: Val[] = true === out.isConjunct ? drop.peg.filter((t: Val) => t.same(out.peg[k])) : [drop.peg[k]]
    out.peg[k] = twins.reduce((kept, t) => keepRiders(ctx, kept, t, sends), out.peg[k])
  }
  return out
}


function ridden(v: any): boolean {
  return null != v.deprecation || null != v.meta || null != v.flows || null != v.reldecl ||
    inParts(v, ridden) || (true === v.isPref && ridden(v.peg))
}


// Read plain first: values that differ stay apart though an option writes them alike.
function armsAlike(arms: any[], ctx: AontuContext, plain: boolean): { out: any } | undefined {
  const gctx: any = ctx.clone({ err: [], collect: true })
  gctx.plain = plain
  let first: any
  for (let gI = 0; gI < arms.length; gI++) {
    const gout = arms[gI].gen(gctx)
    if (0 < gctx.err.length || undefined === gout) {
      return undefined
    }
    if (0 === gI) {
      first = gout
    }
    else if (genShape(arms[gI], gout) !== genShape(arms[0], first)) {
      return undefined
    }
  }
  return { out: first }
}


function genShape(v: any, out: any): string {
  // A bag may stand beside its checks.
  const held = true === v?.isPref ? v.peg : true === v?.isDisjunct ? v.arm() :
    true === v?.isConjunct ? v.peg.find((t: any) => true === t.isBag) : undefined
  if (undefined !== held) {
    return genShape(held, out)
  }
  if ('number' === typeof out && true === v?.isScalar) {
    return (true === v.isInteger ? 'i' : true === v.isNumber ? 'f' : 'n') + exactJSON(out)
  }
  if (null != out && 'object' === typeof out && !Array.isArray(out) && true === v?.isMap) {
    return '{' + Object.keys(out).sort().map((k) =>
      JSON.stringify(k) + ':' + genShape(v.peg[k], out[k])).join(',') + '}'
  }
  // Generation drops marked and absent elements, so pair what remains.
  const kids = true === v?.isList ? v.peg.filter((c: any) =>
    !(c.mark?.type || c.mark?.hide) && true !== c.isAbsent &&
    true !== c.isMaybeFunc) : []
  if (Array.isArray(out) && kids.length === out.length) {
    return '[' + out.map((o: any, i: number) => genShape(kids[i], o)).join(',') + ']'
  }
  return exactJSON(out)
}


// An arm that holds a written nil at a member it must have refuses (ruling 54).
function holdsUnmetNil(v: any): boolean {
  const unmet = (c: any): boolean =>
    (true === c?.isNil && 'literal_nil' === c.why) || holdsUnmetNil(c)
  return true === v?.isMap ?
    Object.keys(v.peg).some((k) => !v.optionalKeys.includes(k) && unmet(v.peg[k])) :
    true === v?.isList && v.peg.some(unmet)
} /* node:coverage ignore next 9 */


export {
  DisjunctVal,
  meetRanked,
  unread,
  unsettled,
}
