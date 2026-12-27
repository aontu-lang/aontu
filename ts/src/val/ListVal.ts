/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValList,
  ValSpec,
} from '../type'

import {
  DONE,
  SPREAD,
} from '../type'

import { AontuContext } from '../ctx'
import { unite } from '../unify'

import { joinSeals, sealChild, takes } from './SealVal'

import {
  propagateMarks,
  canonRiders,
  explainOpen,
  ec,
  explainClose,
} from '../utility'

import { makeNilErr, AontuError } from '../err'


import {
  top
} from './top'

import { ConjunctVal, sealsMade, unmarkedTemplate } from './ConjunctVal'
import { meetTemplates } from './RefVal'
import { NilVal } from './NilVal'
import { BagVal, templateDeclares, templateKey, undecided } from './BagVal'
import { repathInstance, spreadId, spreadWaits } from './Val'
import { markSpread } from '../provenance'
import { joinRelates, relateText } from './PathVal'
import { bare } from '../rider'


const leftOut = (list: Val, e: Val): boolean =>
  (e.mark.hide && !list.mark.hide) || (e.mark.type && !list.mark.type)


const mayLeave = (e: Val): boolean => undecided(e, true)


// The elements a list holds a position for: none for absence, nor for
// one its own mark leaves out, a mark the list doesn't carry. Undefined
// while an element is undecided, since its answer moves every position
// after it.
function standing(list: Val, peg: Val[]): Val[] | undefined {
  const out: Val[] = []
  for (const key in peg) {
    const e: any = peg[key]
    if (mayLeave(e)) {
      return undefined
    }
    if (true !== e.isAbsent && !leftOut(list, e)) {
      out.push(e)
    }
  }
  return out
}


const count = (n: number): number[] => Array.from({ length: n }, (_, i) => i)


// Where each element stands, by its position as a path counts them and as a file's root was placed among them: a path
// counts one found absent, at -1, and none that its own mark leaves out.
type Stands = number[][]


function numbered(list: Val, peg: Val[], was: Stands | undefined): Stands {
  let at = 0
  const to = peg.map((e: Val) => leftOut(list, e) ? undefined : e.isAbsent ? -1 : at++)
  const [paths, files] = was ?? [count(peg.length), count(peg.length)]
  return [paths.flatMap((i) => 0 > i ? i : to[i] ?? []), files.map((i) => to[i] ?? -1)]
}


// A meet's: a position the lists met count apart is the meet's own.
function numberedMeet(mine: Stands | undefined, len: number, theirs: Stands | undefined, plen: number): Stands | undefined {
  return undefined === mine && undefined === theirs ? undefined : [0, 1].map((how) => {
    const left = mine?.[how] ?? count(len)
    const right = theirs?.[how] ?? count(plen)
    return count(Math.max(left.length, right.length)).map((at) => {
      const [a, b] = [left[at] ?? -1, right[at] ?? -1]
      return 0 > a || 0 > b || a === b ? Math.max(a, b) : at
    })
  })
}


function placed(list: ListVal, from: Val[], kept: Val[], ctx: AontuContext): Val[] {
  ctx.prov?.moved(ctx.path, list.teller, kept.map((e: Val) => from.indexOf(e)))
  return kept.map((e: Val, i: number) => {
    if (String(e.path[e.path.length - 1]) === String(i)) {
      return e
    }
    const moved = e.clone(ctx)
    repathInstance(moved, [...list.path, i as unknown as string])
    return moved
  })
}


// A list's elements where it keeps them: each that could be absent answers first, and moves those after it.
function askedFirst(list: ListVal, ctx: AontuContext, spread_cj: Val): { own: Val[], asked: boolean[], was?: Stands } {
  const asked = list.peg.map(mayLeave)
  const was = list.was
  if (!asked.includes(true)) {
    return { own: list.peg, asked, was }
  }
  const answers = new Set<Val>()
  const own: Val[] = list.peg.map((e: any, i: number) => {
    if (!asked[i]) {
      return e
    }
    propagateMarks(list, e)
    const keyctx = ctx.descend('' + i)
    let out: any = unite(keyctx, e, top(), 'list-own')
    if (undefined !== e._spr) {
      out._spr = e._spr
    }
    // The template may still refuse what its own mark leaves out.
    if (!spread_cj.isTop && out._spr !== spreadId(spread_cj) && leftOut(list, out)) {
      out = unite(keyctx, out, spread_cj.spreadClone(keyctx), 'list-own')
    }
    answers.add(out)
    return out
  })
  const kept = standing(list, own)
  return undefined === kept || kept.length === own.length ? { own, asked, was } :
    { own: placed(list, own, kept, ctx), asked: kept.map((e) => answers.has(e)), was: numbered(list, own, was) }
}


class ListVal extends BagVal {
  isList = true

  // Where its elements stand, once some have moved.
  was?: Stands
  // The place each of a path's positions names, once no element could still be left out.
  counted?: number[]
  // The list written, which a provenance record names (provenance.ts).
  told?: number

  constructor(
    spec: {
      peg: ValList
    },
    ctx?: AontuContext
  ) {
    super(spec, ctx)

    if (null == this.peg) {
      throw new AontuError('ListVal spec.peg undefined')
    }

    let spread = (this.peg as any)[SPREAD]
    delete (this.peg as any)[SPREAD]

    if (spread) {
      if ('&' === spread.o) {

        // Multiple same-level spreads conjoin; an unequal spread from
        // another statement meets this one in unify's combination
        // below (see the MapVal constructor note — the combined
        // template is stateless, BUGS.md §6-§7).
        this.spread.cj =
          Array.isArray(spread.v) ?
            1 < spread.v.length ?
              new ConjunctVal({ peg: spread.v }, ctx) :
              spread.v[0] :
            spread.v

      }
    }
  }


  // NOTE: order of keys is not preserved!
  // not possible in any case - consider {a,b} unify {b,a}
  get teller(): number {
    return this.told ?? this.id
  }


  unify(peer: Val, ctx: AontuContext): Val {
    return undefined === ctx.prov ? this.met(peer, ctx) :
      ctx.prov.within(ctx.path.length, this.teller, () => this.met(peer, ctx))
  }


  private met(peer: Val, ctx: AontuContext): Val {
    ctx.holds(false)
    const declared = templateDeclares(this, ctx)
    if (undefined !== declared) {
      return declared
    }
    // A relate() peer drives: the relation constraint rewrites this list
    // leaf by leaf (RELATIONS.0.md §3.2); see the twin arm in MapVal.
    if (true === (peer as any)?.isRelate) {
      return (peer as any).unify(this, ctx)
    }

    const TOP = top()
    peer = peer ?? TOP

    if (true === (peer as any).isConstraint) {
      return peer.unify(this, ctx)
    }

    if (true === ctx._trialMode && (true === peer.isMap || true === peer.isScalar || true === (peer as any).isScalarKind)) {
      return makeNilErr(ctx, 'list', this, peer)
    }

    if (true === ctx._trialMode && true === (peer as any).isList
      && null == this.spread.cj && null == (peer as any).spread.cj) {
      const mineNow = standing(this, this.peg)
      const theirsNow = standing(peer, (peer as any).peg)
      if (undefined !== mineNow && undefined !== theirsNow && mineNow.length !== theirsNow.length) {
        return makeNilErr(ctx, 'list_length', this, peer)
      }
    }

    const te = ctx.explain && explainOpen(ctx, ctx.explain, 'List', this, peer)
    let done: boolean = true
    let exit = false

    // A list met with its kind is the list met with nothing.
    const alone = peer.isTop || true === (peer as any).isListKind

    // NOTE: not a clone! needs to be constructed.
    let out: ListVal | NilVal = (alone ? this : new ListVal({ peg: [] }, ctx))
    out.copied = alone || this.copied === peer.copied ? this.copied : undefined
    out.told = this.teller

    out.closed = this.closed
    out.dirSealed = this.dirSealed && (true !== (peer as any).closed || true === (peer as any).dirSealed)
    joinSeals(out, this, peer)
    // A member any term holds open stays open, whichever side holds it.
    out.opened = this.opened || true === (peer as any).opened
    out.optionalKeys = [...this.optionalKeys]
    out.spread.cj = this.spread.cj
    out.relates = this.relates
    out.relroot = this.relroot
    out.site = this.site

    // A side sealed with no spread fixes the length, and the meet then keeps no spread.
    let fixed = false

    if (peer instanceof ListVal) {
      if (!this.closed && peer.closed) {
        out = peer.unify(this, te ? ctx.clone({ explain: ec(te, 'PMC') }) : ctx) as ListVal
        exit = true
      }
      else {
        fixed = (this.closed && null == this.spread.cj) || (peer.closed && null == peer.spread.cj)
        out.closed = out.closed || peer.closed
        out.relates = joinRelates(out.relates, peer.relates)
        out.relroot = out.relroot || peer.relroot
        out.spread.cj = null == out.spread.cj ? peer.spread.cj : (
          null == peer.spread.cj ? out.spread.cj :
            templateKey(out.spread.cj) === templateKey(peer.spread.cj) ? out.spread.cj :
              meetTemplates(out.spread.cj, peer.spread.cj,
                te ? ctx.clone({ explain: ec(te, 'SPR') }) : ctx, 'list-peer')
        )
      }
    }


    if (!exit) {
      out.dc = this.dc + 1

      let spread_cj = unmarkedTemplate(out.spread.cj || TOP, ctx)
      // A template's path names its target where the template stands, as a map's does (ruling 148).
      if (spread_cj.isRef && (spread_cj as any).find) {
        spreadWaits(ctx, spread_cj, undefined === (spread_cj as any).find(ctx, true))
      }
      if (fixed) {
        out.spread.cj = undefined
      }

      const { own, asked, was } = askedFirst(this, ctx, spread_cj)
      if (out.was !== was) {
        out.was = was
        out.counted = undefined
      }
      if (alone) {
        out.peg = own
      }

      const open = own.findIndex(mayLeave)
      if (0 <= open || 0 < ctx._undecided.size) {
        ctx._undecided.set(ctx.path.join('\u0000'), 0 <= open ? open : Infinity)
      }

      // Always unify children first
      for (let key in own) {
        const keyctx = ctx.descend(key)
        const child: Val = own[key]

        propagateMarks(this, child)

        let oval: Val
        if (!spread_cj.isTop
          && (child as any)._spr === spreadId(spread_cj)) {
          oval = child.done || asked[key] ? child :
            unite(te ? keyctx.clone({ explain: ec(te, 'PEG:' + key) }) : keyctx,
              child, TOP, 'list-own')
          ; (oval as any)._spr = spreadId(spread_cj)
        }
        else if (undecided(child) || (spread_cj.isTop ? asked[key] : child.isAbsent)) {
          oval = child
        }
        else if (!spread_cj.isTop && peer instanceof ListVal
          && (peer.peg[key] as any)?._spr === spreadId(spread_cj)) {
          oval = child
        }
        else {
          // No spread: the shared top, which nothing writes on.
          const key_spread_cj = TOP === spread_cj ? TOP : spread_cj.spreadClone(keyctx)
          // The spread mark the provenance recorder reads (G7 phase 3),
          // as in MapVal: this is where a template becomes a per-element
          // contribution. Instrumented runs only.
          if (undefined !== keyctx.prov) {
            markSpread(key_spread_cj)
          }

          // child is non-nullish: propagateMarks above dereferences it.
          oval =
            child.isNil ? child :
                key_spread_cj.isNil ? key_spread_cj :
                  bare(key_spread_cj) && child.done
                    && undefined === keyctx.prov ? child :
                    bare(child) && key_spread_cj.done ? key_spread_cj :
                      unite(te ? keyctx.clone({ explain: ec(te, 'PEG:' + key) }) : keyctx,
                        child, key_spread_cj, 'list-own')

          if (!spread_cj.isTop && !oval.isNil) {
            ; (oval as any)._spr = spreadId(spread_cj)
          }
        }

        out.peg[key] = oval

        done = (done && DONE === oval.dc)
      }

      const mine = standing(this, out.peg)
      if (undefined !== mine && mine.length !== Object.keys(out.peg).length) {
        out.was = numbered(this, out.peg, was)
        out.counted = undefined
        out.peg = placed(out, out.peg, mine, ctx)
      }

      const allowedKeys: string[] = this.closed ? Object.keys(out.peg) : []
      let bad: NilVal | undefined = undefined

      if (peer instanceof ListVal) {
        let upeer: ListVal = peer.done ? peer as ListVal : (unite(
          te ? ctx.clone({ explain: ec(te, 'PER') }) : ctx,
          peer, TOP, 'list-peer-list') as ListVal)

        // Pairing by position waits until each list knows which of its elements stand: a maybe() knows once the tree
        // settles, a hide() or type() once what it marks is made.
        const theirs = standing(upeer, upeer.peg)
        const marks = !ctx.still && true !== ctx._trialMode &&
          [...out.peg, ...upeer.peg].some((e) => mayLeave(e) && !undecided(e))
        if ((undefined === mine || undefined === theirs) && (!ctx.settle || marks)) {
          out.dc = this.dc + 1
          const held = new ConjunctVal({ peg: [out, upeer] }, ctx)
          held.dc = out.dc
          held.waits = true
          ctx.explain && explainClose(te, held)
          return held
        }
        const stand = undefined === theirs || theirs.length === Object.keys(upeer.peg).length
        const peerpeg: Val[] = stand ? upeer.peg : placed(upeer, upeer.peg, theirs, ctx)
        ctx.prov?.joined(ctx.path, upeer.teller, this.teller)
        out.was = numberedMeet(out.was, out.peg.length,
          stand ? upeer.was : numbered(upeer, upeer.peg, upeer.was), peerpeg.length)

        if (upeer.closed && null == upeer.spread.cj && !takes(upeer, this) &&
          peerpeg.length < out.peg.length) {
          bad = makeNilErr(ctx, 'closed', out.peg[peerpeg.length], undefined)
        }

        // NOTE: peerkey is the index
        for (let peerkey in peerpeg) {
          let peerchild = peerpeg[peerkey]

          // A spread declares every element, so a closed list with one
          // fixes nothing here; the template judges the element.
          if (this.closed && !takes(this, upeer) && null == this.spread.cj &&
            !allowedKeys.includes(peerkey)) {
            bad = makeNilErr(ctx, 'closed', peerchild, undefined)
          }

          let child = out.peg[peerkey]

          const peerctx = ctx.descend(peerkey)

          if (this.closed && undefined !== child) {
            child = out.peg[peerkey] = sealsMade(peerctx, sealChild(peerctx, child, this.dirSealed, undefined, this.lent), this.lent)
          }

          let oval = out.peg[peerkey] =
            undefined === child ? peerchild :
              bare(child) && peerchild.done ? peerchild :
                child.isNil ? child :
                  peerchild.isNil ? peerchild :
                    unite(te ? peerctx.clone({ explain: ec(te, 'CHD') }) : peerctx,
                      child, peerchild, 'list-peer')

          // The spread meets an element once, and a meet with a marked element
          // keeps the mark: met again, a recursive spread expanded at every meet.
          if (undefined !== child) {
            if (!spread_cj.isTop && !oval.isNil &&
              ((child as any)._spr === spreadId(spread_cj) ||
                (peerchild as any)._spr === spreadId(spread_cj))) {
              ; (oval as any)._spr = spreadId(spread_cj)
            }
          }
          else if (this.spread.cj && undecided(oval)) {
            done = false
          }
          else if (this.spread.cj && !oval.isAbsent) {
            let key_spread_cj = spread_cj.spreadClone(peerctx)
            if (undefined !== peerctx.prov) {
              markSpread(key_spread_cj)
            }

            oval = out.peg[peerkey] =
              unite(te ? peerctx.clone({ explain: ec(te, 'PSP:' + peerkey) }) : peerctx,
                out.peg[peerkey], key_spread_cj, 'list-spread')
            if (!spread_cj.isTop && !oval.isNil) {
              ; (oval as any)._spr = spreadId(spread_cj)
            }
          }

          done = (done && DONE === oval.dc)
        }
      }
      else if (true === (peer as any).isContainerKind) {
        // The container KIND delegates to its own arm, exactly as a
        // scalar delegates to a ScalarKindVal peer (MapVal has the
        // same arm).
        out = peer.unify(this, ctx) as any
      }
      else if (!peer.isTop) {
        out = makeNilErr(ctx, 'list', this, peer)
      }

      if (null != bad) {
        out = bad
      }

      if (!out.isNil && (out as any).closed) {
        for (const key of Object.keys(out.peg)) {
          out.peg[key] = sealChild(ctx.descend(key), out.peg[key], (out as any).dirSealed, undefined, (out as any).lent)
        }
      }

      if (!out.isNil) {
        ;(out.uh ??= []).push(peer.id)

        out.dc = done ? DONE : out.dc
        propagateMarks(peer, out)
        propagateMarks(this, out)
      }
    }

    ctx.explain && explainClose(te, out)

    return out
  }


  clone(ctx: AontuContext, spec?: ValSpec): Val {
    let out = (super.clone(ctx, spec) as ListVal)
    // The instantiation flag descends with the mark: a
    // template's elements are part of the instance.
    const childspec = spec?.mark || spec?.dup ?
      { mark: spec?.mark, dup: spec?.dup } : {}
    for (let entry of Object.entries(this.peg)) {
      out.peg[entry[0]] =
        (entry[1] as any)?.isVal ? (entry[1] as Val).clone(ctx, {
          ...childspec,
          path: [...out.path, entry[0]],
        }) : entry[1]
    }
    if (this.spread.cj) {
      out.spread.cj = this.spread.cj.clone(ctx, { ...childspec, path: [...out.path, '&'] })
    }

    out.closed = this.closed
    out.opened = this.opened
    out.dirSealed = this.dirSealed
    out.lent = this.lent
    out.dirUnder = this.dirUnder
    out.openUnder = this.openUnder
    out.reshut = this.reshut
    out.isData = this.isData
    out.was = this.was
    out.told = this.told
    out.optionalKeys = [...this.optionalKeys]

    return out
  }


  get canon(): string {
    let keys = Object.keys(this.peg)
    const spread = this.spread.cj ? canonRiders(this.spread.cj) : ''
    return relateText(this) +
      '[' +
      ('' === spread ? '' : '&:' + spread + (0 < keys.length ? ',' : '')) +
      keys.map(k => canonRiders(this.peg[k])).join(',') +
      ']'
  }
} /* node:coverage ignore next 8 */


export {
  ListVal,
}
