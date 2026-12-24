/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  DONE,
  SPREAD,
} from '../type'

import { AontuContext } from '../ctx'
import { unite } from '../unify'

import { sealChild, takes } from './SealVal'

import {
  propagateMarks,
  canonRiders,
  walk,
  explainOpen,
  ec,
  explainClose,
} from '../utility'

import { makeNilErr, AontuError } from '../err'

import {
  top
} from './top'
import { dropPendingMarkWrappers } from './RefVal'


import { ConjunctVal, sealsMade, templateCopy, unmarkedTemplate } from './ConjunctVal'
import { NilVal } from './NilVal'
import { BagVal, keyTable, templateDeclares, templateKey, undecided } from './BagVal'
import { pendingMarkWrapper, repathInstance, spreadId, spreadWaits } from './Val'
import { cmpCodePoint } from '../keyorder'
import { bare } from '../rider'
import { declaredName, EXPORT_DECL_NAME } from '../aliasname'
import { markSpread } from '../provenance'
import { elisionsIn } from '../walk'
import { joinRelates, relateText } from './PathVal'


function spreadSnapKey(cj: any): string {
  return cj.spelling + '~' + cj.site.url + '~' + cj.site.row + ':' + cj.site.col
}

function snapshotRefSpread(cj: any, ctx: AontuContext): Val | undefined {
  let snapmap: Map<string, Val> | undefined = (ctx as any).snapmap
  if (undefined === snapmap) {
    // Direct Val.unify use without a Unify run: degrade to a ctx-local
    // map (snapshots then live only for that subtree, as before).
    snapmap = new Map()
    ; (ctx as any).snapmap = snapmap
  }
  const sk = spreadSnapKey(cj)
  let snap: Val | undefined = snapmap.get(sk)
  if (undefined === snap) {
    // snap mode: the pending-mark-wrapper defer in find must not
    // apply here — the snapshot WANTS the pre-resolution structure.
    let tgt: Val | undefined = cj.find(ctx, true)
    spreadWaits(ctx, cj, undefined === tgt)
    // A ref to a type() resolves to its inner template — snapshot that,
    // so a type-wrapped ref behaves like a plain-map ref spread.
    if (tgt && (tgt as any).isTypeFunc) tgt = (tgt as any).peg?.[0]
    if (tgt && pendingMarkWrapper(tgt)) {
      return undefined
    }
    // Only snapshot a found, path-dependent target. If the target is not
    // present yet (it may be introduced by a later conjunct/merge), do
    // NOT cache — retry on the next fixpoint pass.
    if (tgt && tgt.isVal && tgt.isPathDependent) {
      snap = tgt.clone(ctx)
      // Clear TYPE marks on the snapshot (recursively): a type() template
      // constrains values but must not make the spread destination
      // type-invisible at any depth. HIDE marks are preserved.
      walk(snap, (_k: any, v: Val) => {
        v.mark.type = false
        return v
      })
      snap = dropPendingMarkWrappers(snap)
      snapmap.set(sk, snap)
    }
  }
  return snap
}


// A written `nil` meets a supplied value as itself, keeping the
// value's site for the finding a key it then leaves unmet makes.
function literalNilMeets(n: any, v: any): boolean {
  return 'literal_nil' === n.why && true === v.isGenable && !v.isTop && !v.isNil &&
    !(true === v.isDisjunct && !v.peg.some((m: any) => true === m.isPref))
}


class MapVal extends BagVal {
  isMap = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)

    if (null == this.peg) {
      throw new AontuError('MapVal spec.peg undefined')
    }
    if (null !== Object.getPrototypeOf(this.peg)) {
      Object.setPrototypeOf(this.peg, null)
    }

    this.mark.type = !!spec.mark?.type
    this.mark.hide = !!spec.mark?.hide

    let spread = (this.peg as any)[SPREAD]
    delete (this.peg as any)[SPREAD]

    if (spread) {
      if ('&' === spread.o) {
        this.spread.cj =
          Array.isArray(spread.v) ?
            1 < spread.v.length ?
              new ConjunctVal({ peg: spread.v }, ctx) :
              spread.v[0] :
            spread.v
      }
    }

  }


  // An `export` answers to the root rule a declaration does.
  aliasDeclarationsAreRooted(ctx: AontuContext): Val | undefined {
    const named = declaredName(this.aliasKeys) ??
      (0 < this.exportKeys.length ? EXPORT_DECL_NAME : undefined)
    if (undefined === named || 0 === this.path.length) {
      return undefined
    }
    const nv: any = new NilVal({ why: 'alias_not_toplevel' }, ctx)
    nv.site = this.site
    nv.path = [...this.path, named]
    return nv
  }

  unify(peer: Val, ctx: AontuContext): Val {
    ctx.holds(true)
    const arooted = this.aliasDeclarationsAreRooted(ctx) ?? templateDeclares(this)
    if (undefined !== arooted) {
      return arooted
    }

    const TOP = top()
    peer = peer ?? TOP

    if (true === (peer as any).isConstraint) {
      return peer.unify(this, ctx)
    }

    // A default tries its value and then its kind at every level, and each would drive the whole map.
    if (true === ctx._trialMode && (true === peer.isList || true === peer.isScalar || true === (peer as any).isScalarKind)) {
      return makeNilErr(ctx, 'map', this, peer)
    }

    const te = ctx.explain && explainOpen(ctx, ctx.explain, 'Map', this, peer)

    let done: boolean = true
    let exit = false

    // NOTE: not a clone! needs to be constructed.
    let out: MapVal | NilVal = (peer.isTop ? this : new MapVal({ peg: keyTable() }, ctx))

    out.copied = peer.isTop || this.copied === peer.copied ? this.copied : undefined
    out.closed = this.closed
    out.dirSealed = this.dirSealed && (true !== (peer as any).closed || true === (peer as any).dirSealed)
    // A member any term holds open stays open, whichever side holds it.
    out.opened = this.opened || true === (peer as any).opened
    out.optionalKeys = [...this.optionalKeys]
    out.aliasKeys = [...this.aliasKeys]
    out.spread.cj = this.spread.cj
    out.relates = this.relates
    out.relroot = this.relroot
    out.site = this.site

    if (true === (peer as any)?.isRelate) {
      return peer.unify(this, te ? ctx.clone({ explain: ec(te, 'REL') }) : ctx)
    }

    if (peer instanceof MapVal) {
      if (!this.closed && peer.closed) {
        out = peer.unify(this, te ? ctx.clone({ explain: ec(te, 'PMC') }) : ctx) as MapVal
        exit = true
      }

      // ensure determinism of unification
      else if (this.closed && peer.closed) {
        const peerkeys = Object.keys(peer.peg)
        const selfkeys = Object.keys(this.peg)

        if (
          peerkeys.length < selfkeys.length
          || (peerkeys.length === selfkeys.length
            && peerkeys.join('~') < selfkeys.join('~')
          )
        ) {
          out = peer.unify(this, te ? ctx.clone({ explain: ec(te, 'SPC') }) : ctx) as MapVal
          exit = true
        }

      }

      if (!exit) {
        out.relates = joinRelates(out.relates, peer.relates)
        out.relroot = out.relroot || peer.relroot
        out.spread.cj = null == out.spread.cj ? peer.spread.cj : (
          null == peer.spread.cj ? out.spread.cj :
            templateKey(out.spread.cj) === templateKey(peer.spread.cj) ? out.spread.cj :
              unite(te ? ctx.clone({ explain: ec(te, 'SPR') }) : ctx,
                templateCopy(out.spread.cj, ctx), templateCopy(peer.spread.cj, ctx),
                'map-self')
        )
      }
    }
    else {
    }


    if (!exit) {
      out.dc = this.dc + 1


      let spread_cj = unmarkedTemplate(out.spread.cj ?? TOP, ctx)

      if (spread_cj.isRef && (spread_cj as any).find) {
        const snap = snapshotRefSpread(spread_cj, ctx)
        if (snap) spread_cj = snap
      }

      // Always unify own children first
      for (let key in this.peg) {
        const child = this.peg[key]
        const declared = this.aliasKeys.includes(key)
        const keyctx = declared ? ctx.descend(key).setAside() : ctx.descend(key)

        propagateMarks(this, child)

        let oval: Val
        // A DECLARATION IS NOT A CHILD: no template reaches it.
        if (declared) {
          oval = child.done || true === ctx._tableNames?.has(key) ? child :
            unite(te ? keyctx.clone({ explain: ec(te, 'KEY:' + key) }) : keyctx,
              child, TOP, 'map-own')
          // AN ELIDED VALUE IN A DECLARATION is refused there, used or not.
          elisionsIn(oval, key).forEach((e) => ctx.adderr(e))
        }
        // No `undefined !== child` here: propagateMarks above already
        // dereferenced it, so a missing child would have thrown there.
        else if (!spread_cj.isTop
          && (child as any)._spr === spreadId(spread_cj)) {
          oval = child.done ? child :
            unite(te ? keyctx.clone({ explain: ec(te, 'KEY:' + key) }) : keyctx,
              child, TOP, 'map-own')
          ; (oval as any)._spr = spreadId(spread_cj)
        }
        else if (!spread_cj.isTop && (child.isAbsent || undecided(child))) {
          oval = child.isAbsent ? child :
            unite(te ? keyctx.clone({ explain: ec(te, 'KEY:' + key) }) : keyctx,
              child, TOP, 'map-own')
          // Decided to be there: the template applies next pass.
          done = done && oval.isAbsent
        }
        else {
          // No spread: the shared top, which nothing writes on.
          const key_spread_cj = TOP === spread_cj ? TOP : spread_cj.spreadClone(keyctx)

          // The one place a spread is APPLIED, so the one place that
          // knows a contribution came from a template rather than
          // from the key itself (G7 phase 3). Only when someone is
          // recording: the walk is O(template) per key per pass.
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
                      unite(te ? keyctx.clone({ explain: ec(te, 'KEY:' + key) }) : keyctx,
                        child, key_spread_cj, 'map-own')

          if (!spread_cj.isTop && !oval.isNil) {
            ; (oval as any)._spr = spreadId(spread_cj)
          }
        }

        out.peg[key] = oval


        done = (done && DONE === oval.dc)
      }

      const allowedKeys: string[] = this.closed ? Object.keys(this.peg) : []
      let bad: NilVal | undefined = undefined

      if (peer instanceof MapVal) {
        let upeer: MapVal = peer.done ? peer as MapVal : (unite(
          te ? ctx.clone({ explain: ec(te, 'PER') }) : ctx,
          peer, TOP, 'map-peer-map') as MapVal)

        for (let peerkey in upeer.peg) {
          let peerchild = upeer.peg[peerkey]

          // An optional key the closed side lacks is one no instance holds.
          if (this.closed && !takes(this, upeer) && !allowedKeys.includes(peerkey) &&
            !upeer.aliasKeys.includes(peerkey)) {
            if (upeer.optionalKeys.includes(peerkey)) {
              continue
            }
            bad = makeNilErr(ctx, 'closed', peerchild, undefined)
          }

          // REQUIRED WINS: a key is optional only where every
          // side that declares it says so.
          const oi = out.optionalKeys.indexOf(peerkey)
          if (upeer.optionalKeys.includes(peerkey)) {
            if (!(peerkey in this.peg) && -1 === oi) {
              out.optionalKeys.push(peerkey)
            }
          }
          else if (-1 !== oi) {
            out.optionalKeys.splice(oi, 1)
          }

          if (upeer.aliasKeys.includes(peerkey) && !out.aliasKeys.includes(peerkey)) {
            out.aliasKeys.push(peerkey)
          }

          let child = out.peg[peerkey]

          const peerctx = ctx.descend(peerkey)

          if (this.closed && undefined !== child) {
            child = out.peg[peerkey] = sealsMade(peerctx, sealChild(peerctx, child, this.dirSealed))
          }

          let oval = out.peg[peerkey] =
            undefined === child
              ? ((undefined !== peerctx.prov && peerchild.isGenable) ||
                upeer.aliasKeys.includes(peerkey)
                ? unite(peerctx, peerchild, TOP, 'map-peer-only')
                : this.handleExpectedVal(peerkey, peerchild, this, ctx)) :
              bare(child) && peerchild.done ? peerchild :
                child.isNil ? (literalNilMeets(child, peerchild) ?
                  makeNilErr(undefined, 'literal_nil', child, peerchild) : child) :
                  peerchild.isNil ? (literalNilMeets(peerchild, child) ?
                    makeNilErr(undefined, 'literal_nil', peerchild, child) : peerchild) :
                    unite(te ? peerctx.clone({ explain: ec(te, 'CHD') }) : peerctx,
                      child, peerchild, 'map-peer')

          // A member the spread has met keeps its mark, as a list's element does.
          if (undefined !== child && !spread_cj.isTop && !oval.isNil &&
            ((child as any)._spr === spreadId(spread_cj) ||
              (peerchild as any)._spr === spreadId(spread_cj))) {
            ; (oval as any)._spr = spreadId(spread_cj)
          }

          if (this.spread.cj && undecided(oval)) {
            done = false
          }
          else if (this.spread.cj && !oval.isAbsent && !out.aliasKeys.includes(peerkey)) {
            // Applied once, as in the own-key loop: a value marked with
            // the constraint's id only self-unifies in later passes.
            if ((oval as any)._spr !== spreadId(spread_cj)) {
              let key_spread_cj = spread_cj.spreadClone(peerctx)

              if (undefined !== peerctx.prov) {
                markSpread(key_spread_cj)
              }

              oval = out.peg[peerkey] =
                unite(te ? peerctx.clone({ explain: ec(te, 'PSP:' + peerkey) }) : peerctx,
                  oval, key_spread_cj, 'map-peer-spread')

              if (!spread_cj.isTop && !oval.isNil) {
                ; (oval as any)._spr = spreadId(spread_cj)
              }
            }
          }

          done = (done && DONE === oval.dc)
        }
      }
      else if (true === (peer as any).isContainerKind) {
        // The container KIND delegates to its own arm, as a scalar does to its kind.
        out = peer.unify(this, ctx) as any
      }
      else if (!peer.isTop) {
        out = makeNilErr(ctx, 'map', this, peer)
      }

      // Both sides closed: each must declare the other's keys too.
      if (null == bad && this.closed && peer instanceof MapVal && peer.closed && !takes(peer, this) &&
        !out.isNil) {
        for (const key of [...allowedKeys].sort(cmpCodePoint)) {
          if (!(key in peer.peg) && !this.aliasKeys.includes(key)) {
            if ((out as MapVal).optionalKeys.includes(key)) {
              delete out.peg[key]
              ;(out as MapVal).optionalKeys =
                (out as MapVal).optionalKeys.filter((k) => k !== key)
            }
            else if (null == bad) {
              bad = makeNilErr(ctx, 'closed', this.peg[key], undefined)
            }
          }
        }
      }

      if (null != bad) {
        out = bad
      }

      if (!out.isNil && (out as any).closed) {
        for (const key of Object.keys(out.peg)) {
          out.peg[key] = sealChild(ctx.descend(key), out.peg[key], (out as any).dirSealed)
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


  spreadClone(ctx: AontuContext): Val {
    if (!this.isPathDependent) return this

    let allScalarKind = true
    for (let key in this.peg) {
      if (!(this.peg[key] as any)?.isScalarKind) {
        allScalarKind = false
        break
      }
    }

    if (!allScalarKind) {
      // A full instance (`dup`), paths normalised to the
      // destination: see Val.spreadClone and repathInstance.
      const out = this.clone(ctx, { dup: true })
      repathInstance(out, out.path)
      return out
    }

    let out = (super.clone(ctx) as MapVal)
    out.peg = keyTable()

    for (let entry of Object.entries(this.peg)) {
      out.peg[entry[0]] = entry[1]
    }

    // Must create a new spread object to avoid mutating the original.
    out.spread = {
      cj: this.spread.cj ? this.spread.cj.spreadClone(ctx) : undefined,
    }

    out.closed = this.closed
    out.opened = this.opened
    out.dirSealed = this.dirSealed
    out.isData = this.isData
    out.optionalKeys = [...this.optionalKeys]
    out.aliasKeys = [...this.aliasKeys]

    return out
  }


  clone(ctx: AontuContext, spec?: ValSpec): Val {
    let out = (super.clone(ctx, spec) as MapVal)
    out.peg = keyTable()

    for (let entry of Object.entries(this.peg)) {
      out.peg[entry[0]] =
        (entry[1] as any)?.isVal ?
          (entry[1] as Val).clone(ctx, {
            mark: spec?.mark ?? {},
            path: [...out.path, entry[0]],
            // The instantiation flag descends: a template's
            // children are part of the instance.
            dup: spec?.dup,
          }) :
          entry[1]
    }
    if (this.spread.cj) {
      out.spread.cj = this.spread.cj.clone(ctx,
        spec?.mark || spec?.dup ?
          { mark: spec?.mark, dup: spec?.dup } : {})
    }

    out.closed = this.closed
    out.opened = this.opened
    out.dirSealed = this.dirSealed
    out.isData = this.isData
    out.optionalKeys = [...this.optionalKeys]
    out.aliasKeys = [...this.aliasKeys]


    return out
  }


  get canon(): string {
    let keys = Object.keys(this.peg)
      .filter(k => !this.aliasKeys.includes(k))
      .sort(cmpCodePoint)
    const spread = this.spread.cj ? canonRiders(this.spread.cj) : ''
    return relateText(this) +
      // this.errcanon() +
      // (this.mark.type ? '<type>' : '') +
      // (this.id + '=') +
      '{' +
      ('' === spread ? '' : '&:' + spread + (0 < keys.length ? ',' : '')) +
      keys
        .map(k => [
          JSON.stringify(k) +
          (this.optionalKeys.includes(k) ? '?' : '') +
          ':' +
          (true === this.peg[k]?.isVal
            ? canonRiders(this.peg[k]) : this.peg[k])
        ])
        .join(',') +
      '}' // + '<' + (this.mark.hide ? 'H' : '') + '>'

  }


  inspection(d?: number) {
    return this.spread.cj ? '&:' + this.spread.cj.inspect(null == d ? 0 : d + 1) : ''
  }

} /* node:coverage ignore next 6 */


export {
  MapVal,
  spreadSnapKey,
}
