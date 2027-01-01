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
import { IntegerVal } from './IntegerVal'
import { ListVal } from './ListVal'


class RangeFuncVal extends FuncBaseVal {
  isRangeFunc = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new RangeFuncVal(spec)
  }


  funcname() {
    return 'range'
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const n = args[0].peg as number | bigint

    // A call resolved again at its place is counted once.
    const made = ctx._trials
    const key = 'range ' + JSON.stringify(ctx.path) + ' ' + n
    if (!made.memo.has(key)) {
      if (ctx.budget.range < made.range + Number(n)) {
        return this.place(makeNilErr(ctx, 'range_budget', this, undefined, undefined, {
          budget: String(ctx.budget.range),
        }))
      }
      made.range += Number(n)
      made.memo.set(key, true)
    }

    const peg: Val[] = []
    for (let i = 0; i < n; i++) {
      peg.push(new IntegerVal({ peg: i }, ctx.descend(String(i))))
    }
    return this.place(new ListVal({ peg }, ctx))
  }
} /* node:coverage ignore next 5 */


export {
  RangeFuncVal,
}
