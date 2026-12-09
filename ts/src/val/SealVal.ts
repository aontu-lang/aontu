/* Copyright (c) 2026 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  DONE,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { FeatureVal } from './FeatureVal'


// `close()` and `open()` with no argument. `close()` folds LAST in a
// conjunct, so it closes the whole meet rather than the first term it
// finds; `open()` folds first, so it lifts a seal before anything is added.
class SealVal extends FeatureVal {
  isSeal = true
  closed: boolean
  beneath: boolean

  constructor(spec: ValSpec, ctx?: AontuContext) {
    super({ ...spec, peg: [] }, ctx)
    this.closed = true === (spec as any).closed
    this.beneath = true === (spec as any).beneath
    this.cjo = sealCjo(this.closed)
    this.dc = DONE
  }

  clone(ctx: AontuContext, spec?: ValSpec): Val {
    return super.clone(ctx, { closed: this.closed, beneath: this.beneath, ...(spec ?? {}) } as any)
  }

  unify(peer: Val, ctx: AontuContext): Val {
    const p: any = peer
    if (null == p || true === p.isTop) {
      return this
    }
    if (true === p.isSeal) {
      return this.closed || !p.closed ? this : p
    }
    // A copy, not the peer: a disjunction trials every alternative
    // against one peer, and a seal set in place would leak across them.
    if (true === p.isMap || true === p.isList) {
      if (this.beneath) {
        return sealChild(ctx, p, true)
      }
      const out: any = p.clone(ctx)
      sealBag(out, this.closed, true)
      return out
    }
    return peer
  }

  get canon() {
    return this.closed ? 'close()' : 'open()'
  }

  same(peer: any): boolean {
    return true === peer?.isSeal && this.closed === peer.closed
  }

} /* node:coverage ignore next 2 */


// What a sealed bag's template that is no literal becomes, or nothing where no bag can arrive by it.
type Later = (cj: Val) => Val | undefined


function sealCjo(closed: boolean): number {
  return closed ? 130000 : 25000
}


// Closing is recursive, except into a subtree an explicit `open()`
// holds; opening is recursive and marks each bag so a later close stops.
// Given a context, a template is sealed too: a new template to the members that met it open, which its
// bag meets again. A literal is sealed as a copy (ruling 105), and `later` seals one that arrives (ruling 119).
function sealTree(v: any, closed: boolean, dir: boolean = false, ctx?: AontuContext, later?: Later): boolean {
  if ((true !== v?.isMap && true !== v?.isList) || (closed && true === v.opened)) {
    return false
  }
  v.closed = closed
  v.opened = !closed
  v.dirSealed = closed && dir
  const cj: any = v.spread.cj
  let tmpl: any = undefined
  if (undefined !== ctx && (true === cj?.isMap || true === cj?.isList)) {
    if (true !== cj.closed) {
      tmpl = cj.clone(ctx, { path: cj.path })
      tmpl._sid = undefined
      sealTree(tmpl, true, false, ctx, later)
    }
  }
  else if (undefined !== ctx && null != cj) {
    tmpl = later?.(cj)
  }
  let again = undefined !== tmpl
  if (again) {
    v.spread.cj = tmpl
  }
  for (const key of Object.keys(v.peg)) {
    again = sealTree(v.peg[key], closed, dir, ctx, later) || again
  }
  if (again) {
    v.dc = 0
  }
  return again
}


// A plain copy: no seal, held nowhere.
function unsealTree(v: any): void {
  if (true === v?.isMap || true === v?.isList) {
    v.closed = false
    v.opened = false
    v.dirSealed = false
    for (const key of Object.keys(v.peg)) {
      unsealTree(v.peg[key])
    }
  }
}


// A copy stands at another place, so a seal its target's place made is a seal of the value there.
function fixSeals(v: any): void {
  if (true === v?.isMap || true === v?.isList) {
    v.dirSealed = false
    for (const key of Object.keys(v.peg)) {
      fixSeals(v.peg[key])
    }
  }
}


// An explicit seal: the bag it names obeys whatever it said before.
function sealBag(v: any, closed: boolean, dir: boolean = false, ctx?: AontuContext, later?: Later): void {
  if (true === v?.isMap || true === v?.isList) {
    v.opened = false
    sealTree(v, closed, dir, ctx, later)
  }
}


// A child of a closed bag closes as a copy (a reference answers a shared value).
function sealChild(ctx: AontuContext, child: any, dir: boolean = false, later?: Later): Val {
  if (true !== child?.isMap && true !== child?.isList) {
    return child
  }
  if (true === child.closed || true === child.opened) {
    return child
  }
  const out: any = child.clone(ctx)
  sealTree(out, true, dir, undefined === later ? undefined : ctx, later)
  return out
}


// A directive's seal takes the keys of the other terms at its place, and refuses the data's.
const takes = (bag: any, peer: any): boolean => true === bag.dirSealed && true !== peer?.isData /* node:coverage ignore next 12 */


export {
  SealVal,
  sealCjo,
  sealTree,
  sealBag,
  sealChild,
  takes,
  fixSeals,
  unsealTree,
}
