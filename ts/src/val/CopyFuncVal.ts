/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'

import { FuncBaseVal } from './FuncBaseVal'
import { plainCopy } from './SealVal'


class CopyFuncVal extends FuncBaseVal {
  isCopyFunc = true

  resolved?: Val

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
    this.mark.type = false
    this.mark.hide = false
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new CopyFuncVal(spec)
  }


  funcname() {
    return 'copy'
  }

  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const val = args?.[0]
    return null == val || null == ctx ?
      makeNilErr(ctx, 'invalid-arg', this) :
      plainCopy(val.clone(ctx, { dup: true }), false)
  }
} /* node:coverage ignore next 6 */


export {
  CopyFuncVal,
}
