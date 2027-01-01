/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'


import { makeScalarLike } from '../val/valutil'
import { Decimal } from '../val/Decimal'
import { caseRange, rangeArg } from './caserange'


import { FuncBaseVal } from './FuncBaseVal'


class UpperFuncVal extends FuncBaseVal {
  isUpperFunc = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new UpperFuncVal(spec)
  }

  funcname() {
    return 'upper'
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const arg: any = args[0]
    const oldpeg: string | number | bigint | Decimal = arg.peg
    const start = rangeArg(args[1])
    const len = rangeArg(args[2])
    const ranged = undefined !== start || undefined !== len
    if (ranged &&
      (Number.isNaN(start as number) || Number.isNaN(len as number) ||
        'string' !== typeof oldpeg)) {
      return this.place(makeNilErr(ctx, 'invalid-arg', arg))
    }
    const peg = 'string' === typeof oldpeg ?
      caseRange(oldpeg, start ?? 0, len ?? -1, true) :
      'number' === typeof oldpeg ? Math.ceil(oldpeg) :
        'bigint' === typeof oldpeg ? oldpeg : oldpeg.ceil()
    // The ceiling keeps the argument's kind: upper(2) is an integer
    // 2, upper(1.1) is a number 2.
    return this.place(makeScalarLike(peg, arg))
  }
} /* node:coverage ignore next 6 */


export {
  UpperFuncVal,
}
