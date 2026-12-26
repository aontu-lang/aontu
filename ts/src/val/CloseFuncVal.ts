/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'



import { framed } from '../err'
import { FuncBaseVal } from './FuncBaseVal'
import { SealVal, sealCjo, sealBag, sealChild } from './SealVal'


// Whether a seal has a map or a list to take where a term arrives: a name by what it names, a path, a
// variable, a meet of such terms, beside `map` or `list` too, and a call but for the calls that say
// themselves whether it is sealed. One sealed or held open already stays as it is, a choice and a
// preference are sealed in no position, and a scalar has nothing to seal.
function mayBag(v: any): boolean {
  if (true === v.isMap || true === v.isList) {
    return true !== v.closed && true !== v.opened
  }
  if (true === v.isRef) {
    return undefined === v.expansion || mayBag(v.expansion)
  }
  if (true === v.isConjunct) {
    return v.peg.some(mayBag) &&
      v.peg.every((t: any) => true === t.isMapKind || true === t.isListKind || mayBag(t))
  }
  return true === v.isVar || (true === v.isFunc && true !== v.isCloseFunc && true !== v.isOpenFunc)
}


function later(cj: any, lent: boolean): Val | undefined {
  if (!mayBag(cj)) {
    return undefined
  }
  const out: any = new CloseFuncVal({ peg: [cj], arrives: true, lent } as any)
  out.path = cj.path
  out.site = cj.site
  return out
}


// A value as a seal reads it where it arrives: sealed as a member is, its own templates too.
function arrived(ctx: AontuContext, v: Val, lent = false): Val {
  return sealChild(ctx, v, false, later, lent)
}


class CloseFuncVal extends FuncBaseVal {
  isCloseFunc = true
  // Put around a template that arrives under a seal: it seals what arrives as a member is sealed (ruling 119).
  arrives: boolean
  // The seal is one a copy lifts from the template (ruling 164).
  lent: boolean
  // That call met its template unsealed too, and a member meets the two's value from its own side.
  joined = false

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
    this.arrives = true === (spec as any).arrives
    this.lent = true === (spec as any).lent
    this.validateArgs(spec.peg, 1)
    if (0 === spec.peg.length) {
      this.cjo = sealCjo(true)
    }
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new CloseFuncVal({ ...spec, arrives: this.arrives, lent: this.lent } as any)
  }

  clone(ctx: AontuContext, spec?: ValSpec): Val {
    const out = super.clone(ctx, { arrives: this.arrives, lent: this.lent, ...(spec ?? {}) } as any) as CloseFuncVal
    out.joined = this.joined
    return out
  }

  funcname() {
    return 'close'
  }


  // The seal on a template that arrives is its bag's to write, as canon writes a literal's.
  get canon() {
    return this.arrives ? (this.peg[0] as any).canon : super.canon
  }


  get framed(): string {
    return this.arrives ? framed(this.peg[0]) : super.framed
  }


  resolve(ctx: AontuContext, args: Val[]) {
    let argval: any = args[0]

    if (null == argval) {
      return this.place(new SealVal({ closed: true } as any, ctx))
    }

    if (this.arrives) {
      return arrived(ctx, argval, this.lent)
    }

    sealBag(argval, true, false, ctx, later)

    return argval
  }

} /* node:coverage ignore next 8 */


export {
  CloseFuncVal,
  arrived,
  mayBag,
}
