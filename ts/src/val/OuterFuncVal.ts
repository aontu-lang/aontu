/* Copyright (c) 2026 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'
import { funcSig, renderSig } from '../sig'
import { FuncBaseVal } from './FuncBaseVal'


class OuterFuncVal extends FuncBaseVal {
  isOuterFunc = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  funcname() {
    return 'outer'
  }


  // A written count is filled where it stands (fillPlace), so a call
  // that resolves has a count that is not one.
  resolve(ctx: AontuContext, args: Val[]) {
    const sig = funcSig.outer
    return makeNilErr(ctx, 'func_arg', this, args[0], undefined, {
      func: sig.name,
      sig: renderSig(sig),
      arg: sig.args[0].name,
      argn: '1',
      got: args[0].canon,
    })
  }
} /* node:coverage ignore next 5 */


export {
  OuterFuncVal,
}
