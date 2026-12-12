/* Copyright (c) 2026 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { IntegerVal } from '../val/IntegerVal'
import { Integer, ScalarKindVal } from '../val/ScalarKindVal'

import { KeyFuncVal } from './KeyFuncVal'
import { makeNilErr } from '../err'


const POSITION = /^(0|[1-9][0-9]*)$/


class IndexFuncVal extends KeyFuncVal {

  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new IndexFuncVal(spec)
  }

  funcname() {
    return 'index'
  }


  resolve(ctx: AontuContext, _args: Val[]) {
    const level = this.level(ctx)
    if (true === (level as any).isVal) {
      return level as Val
    }
    const { here, at, waits } = level as { here: string[], at: number, waits: boolean }
    let out: Val
    if (waits) {
      out = new ScalarKindVal({ peg: Integer } as any)
    }
    else if (POSITION.test(here[at] ?? '') &&
      !keyedBy(ctx, here.slice(0, at))) {
      out = new IntegerVal({ peg: Number(here[at]) })
    }
    else {
      return makeNilErr(ctx, 'index_not_position', this)
    }
    ; (out as any).reread = [this]
    ; (out as any).unplaced = waits

    return out
  }

}


// A key spelled as a numeral is a position only where a list was seen to hold it.
function keyedBy(ctx: AontuContext, at: string[]): boolean {
  return false !== ctx.keyedAt(at)
} /* node:coverage ignore next 6 */


export {
  IndexFuncVal,
}
