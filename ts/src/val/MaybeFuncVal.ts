/* Copyright (c) 2026 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { unite } from '../unify'
import { AbsentVal } from './AbsentVal'
import { strayHeld } from './PrefVal'
import { FuncBaseVal } from './FuncBaseVal'


import {
  top
} from './top'


class MaybeFuncVal extends FuncBaseVal {
  isMaybeFunc = true

  forgives = true

  // A reference that has not resolved YET is not a reference to nothing.
  staged = true

  pathWaits = false

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  funcname() {
    return 'maybe'
  }


  due(ctx: AontuContext): boolean {
    return ctx.settle || ctx.freeze
  }


  // Null so the base drives nothing: on the CALLER's context NilVal.make records the miss before resolve runs.
  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }


  unify(peer: Val, ctx: AontuContext): Val {
    if (!this.due(ctx)) {
      return this.residuate(peer, ctx)
    }

    this.pathWaits = false
    const out = super.unify(peer, ctx)
    // A path that still waits keeps its maybe(), which forgives it once it's read, and so does whatever
    // still waits in a check's argument, which the check reads.
    return (true === (ctx as any).checkArg || this.pathWaits) && !out.done && !out.isNil ?
      this.residuate(peer, ctx) : out
  }


  resolve(ctx: AontuContext, args: Val[]) {
    // Cloned rather than swapped and restored, the own-property hazard trialUnify documents at length.
    const sink: Val[] = []
    const actx = ctx.clone({ err: sink, collect: true })
    ;(actx as any)._trialMode = false
    const out = unite(actx, args[0], top(), 'maybe')
    this.pathWaits = true === out.isRef && !out.done
    if (this.pathWaits && ctx.freeze && strayHeld(ctx, [].concat((out as any).plainRefPath()))) {
      return this.place(new AbsentVal({}, ctx))
    }

    // ONLY a missing referent: a conflict inside the argument, or a deeper path that names nothing, stays an error.
    const at = args[0].path
    const inside = at.length < out.path.length && at.every((p, i) => p === out.path[i])
    if (out.isNil && 'reference' === (out as any).class && !inside) {
      return this.place(new AbsentVal({}, ctx))
    }

    for (const err of sink) {
      ctx.adderr(err as any)
    }

    return out
  }

} /* node:coverage ignore next 6 */


export {
  MaybeFuncVal,
}
