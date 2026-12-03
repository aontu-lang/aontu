/* Copyright (c) 2026 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'
import { FuncBaseVal } from './FuncBaseVal'
import { countRefused, writtenCount } from './PlaceVal'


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


  // A written count, or none, that resolves is one no generator filled.
  resolve(ctx: AontuContext, args: Val[]) {
    return undefined === args[0] || writtenCount(args[0]) ?
      makeNilErr(ctx, 'hole_unbound', this, undefined, 'parse') :
      countRefused(ctx, this, args[0])
  }
} /* node:coverage ignore next 5 */


export {
  OuterFuncVal,
}
