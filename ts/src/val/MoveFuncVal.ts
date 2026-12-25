/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'


import { FuncBaseVal, WRAPPERS } from './FuncBaseVal'
import { PrefFuncVal } from './PrefFuncVal'


class MoveFuncVal extends FuncBaseVal {
  isMoveFunc = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new MoveFuncVal(spec)
  }

  funcname() {
    return 'move'
  }

  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }

  // What is moved away is the value a path names, a rider, a mark or a seal around the path read through.
  resolve(ctx: AontuContext, args: Val[]) {
    if (undefined === args[0] || args[0].isNil) {
      return args[0] ?? makeNilErr(ctx, 'arg', this)
    }
    const src = args[0].clone(ctx, { dup: true })
    let named: any = src
    while (true === named?.isFunc && WRAPPERS.has(named.funcname())) {
      named = named.peg[0]
    }
    if (true === named?.isRef) {
      named.mark._hide_found = true
    }
    return this.place(new PrefFuncVal({ peg: [src] }, ctx))
  }
} /* node:coverage ignore next 6 */


export {
  MoveFuncVal,
}
