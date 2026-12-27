/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'


import {
  markHeld,
} from '../utility'


import { FuncBaseVal } from './FuncBaseVal'


class HideFuncVal extends FuncBaseVal {
  isHideFunc = true

  resolved?: Val

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)

    // The function does not mark itself!
    this.mark.type = false
    this.mark.hide = false
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new HideFuncVal(spec)
  }

  funcname() {
    return 'hide'
  }


  resolve(ctx: AontuContext, args: Val[]) {
    let out = args[0] ?? makeNilErr(ctx, 'arg', this)
    if (!out.isNil) {
      out = out.clone(ctx)
      markHeld(out, 'hide')
    }

    return out
  }
} /* node:coverage ignore next 6 */


export {
  HideFuncVal,
}
