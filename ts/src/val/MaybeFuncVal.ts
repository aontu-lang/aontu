/* Copyright (c) 2026 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'
import { rereadCall, unite } from '../unify'
import { holdsRecurse } from '../walk'
import { AbsentVal } from './AbsentVal'
import { holdsRef } from './ConjunctVal'
import { readsPlace } from './ConstraintVal'
import { strayHeld } from './PrefVal'
import { FuncBaseVal, WRAPPERS } from './FuncBaseVal'


import {
  top
} from './top'


const yetToRead = (v: any): boolean => true === v.isConjunct ? v.peg.some(yetToRead) :
  true === v.isFunc && WRAPPERS.has(v.funcname()) ? v.peg.slice(0, 1).some(yetToRead) :
    (true === v.isRef || true === v.isFunc) && !v.done

// A recursion with nothing met, which may yet be a path to something absent.
const unsure = (v: any): boolean => true === v.isConjunct ? v.peg.some(unsure) : true === v.isRecurse && !v.done


class MaybeFuncVal extends FuncBaseVal {
  isMaybeFunc = true

  forgives = true

  // A reference that has not resolved YET is not a reference to nothing.
  staged = true

  waits = false
  hit = false

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  funcname() {
    return 'maybe'
  }


  // Null so the base drives nothing: on the CALLER's context NilVal.make records the miss before resolve runs.
  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }


  unify(peer: Val, ctx: AontuContext): Val {
    this.hit = !ctx.settle && this.hits(ctx)
    if (!this.due(ctx)) {
      return this.residuate(peer, ctx)
    }

    this.waits = false
    // Taken first, as a choice decides its arms in place.
    const again = holdsRef(this.peg[0], true) ? this.clone(ctx, { dup: true }) : this
    const out = super.unify(peer, ctx)
    // A path or a call that still waits keeps its maybe(), which forgives it once it's read, and so does
    // whatever still waits in a check's argument, which the check reads.
    return (true === (ctx as any).checkArg || this.waits || unsure(out)) && !out.done && !out.isNil ?
      this.residuate(peer, ctx) :
      rereadCall(ctx, out, again.peg, peer, () => again, 'chooses')
  }


  due(ctx: AontuContext): boolean {
    return this.hit || true === ctx.settle
  }


  // Only a miss waits for what the document adds, but for a choice, whose chains a settled pass reads at once, a
  // read that comes back here, and what holds a recursion, whose definition a path copies as written meanwhile.
  private hits(ctx: AontuContext): boolean {
    const arg = this.peg[0]
    if (arg.isDisjunct || arg.isPref || readsPlace(arg, this.path)) {
      return false
    }
    const { out, back } = this.read(ctx, arg.clone(ctx, { dup: true }), [])
    return !back && out.done && !out.isNil && !out.isAbsent && !holdsRecurse(out)
  }


  get askedAt(): string {
    return [this.site.url, this.site.row, this.site.col, ...this.path].join('\u0000')
  }


  // Whether a path that stops here is all that is being asked: it has only itself to wait for, and finds nothing.
  asksOnly(ctx: AontuContext, path: Val): boolean {
    let arg: any = this
    while (true === arg.isMaybeFunc) {
      arg = arg.peg[0]
    }
    return ctx._asking.has(this.askedAt) && true === arg.isRef && arg.site.url === path.site.url &&
      arg.site.row === path.site.row && arg.site.col === path.site.col
  }


  // What the argument comes to, and whether it read this place: a cycle, which a choice drops with its arm.
  private read(ctx: AontuContext, arg: Val, sink: Val[]): { out: Val, back: boolean } {
    const at = this.askedAt
    if (ctx._asking.has(at)) {
      ctx._asking.set(at, true)
      sink.push(makeNilErr(undefined, 'unify_cycle', arg, top()))
      return { out: sink[0], back: true }
    }
    ctx._asking.set(at, false)
    // Cloned rather than swapped and restored, the own-property hazard trialUnify documents at length.
    const actx = ctx.clone({ err: sink, collect: true })
    ;(actx as any)._trialMode = false
    actx.aside = ctx.aside
    actx.judged = ctx.judged || true === ctx._trialMode
    const out = unite(actx, arg, top(), 'maybe')
    const back = true === ctx._asking.get(at)
    ctx._asking.delete(at)
    return { out, back }
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const sink: Val[] = []
    const { out, back } = this.read(ctx, args[0], sink)
    this.waits = back || yetToRead(out)
    if (true === out.isRef && !out.done && ctx.still &&
      strayHeld(ctx, ([] as any[]).concat((out as any).plainRefPath()))) {
      return this.place(new AbsentVal({}, ctx))
    }

    // ONLY a missing referent: a conflict inside the argument stays an error.
    if (out.isNil && 'reference' === (out as any).class) {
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
