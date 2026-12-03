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
import { unmarked, walkTarget } from '../val/RecurseVal'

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
      !keyedBy(walkTarget(ctx.root, here.slice(0, at)))) {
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


// A key spelled as a numeral is a map's key where the tree holds a map there.
function keyedBy(v: any): boolean {
  return true === unmarked(v)?.isMap
}


export {
  IndexFuncVal,
}
