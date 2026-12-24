/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { StringVal } from '../val/StringVal'
import { ScalarKindVal } from '../val/ScalarKindVal'


import { FuncBaseVal } from './FuncBaseVal'
import { makeNilErr } from '../err'


class KeyFuncVal extends FuncBaseVal {
  isKeyFunc = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new KeyFuncVal(spec)
  }

  funcname() {
    return 'key'
  }


  staged = true


  // A list's position is read once no element before it could be absent.
  due(ctx: AontuContext): boolean {
    if (!super.due(ctx) || 0 === ctx._undecided.size) {
      return super.due(ctx)
    }
    const place = this.reads(ctx)
    return undefined === place || !ctx.movesAt(place.here, place.at)
  }


  // The path the level is read in and its place there: a bad level has none.
  reads(ctx: AontuContext): { here: string[], at: number } | undefined {
    const arg: any = this.peg?.[0]
    // A level far outside the path simply misses, whatever its kind, so Number() here needs no bound of its own.
    const move = null == arg ? 1 : arg.isInteger || arg.isBigInteger ? Number(arg.peg) : undefined
    if (undefined === move) {
      return undefined
    }
    const here = this.path.every((seg) => 'string' === typeof seg) ? this.path : ctx.path
    return { here, at: here.length - (1 + move) }
  }


  // That place, and whether it waits, or the refusal of a bad level.
  level(ctx: AontuContext): { here: string[], at: number, waits: boolean } | Val {
    const place = this.reads(ctx)
    if (undefined === place) {
      return makeNilErr(ctx, 'key_level', this)
    }
    const { here, at } = place
    // A key that climbs out of a declaration's body waits for the use that places it.
    return { here, at, waits: at <= 0 && true === (ctx.root as any)?.aliasKeys?.includes(here[0]) }
  }


  resolve(ctx: AontuContext, _args: Val[]) {
    const level = this.level(ctx)
    if (true === (level as any).isVal) {
      return level as Val
    }
    const { here, at, waits } = level as { here: string[], at: number, waits: boolean }
    const out: Val = waits ? new ScalarKindVal({ peg: String, emptyOk: true } as any) :
      new StringVal({ peg: here[at] ?? '' })
    // A copy reads its key again where it stands (ruling 22).
    ; (out as any).reread = [this]
    ; (out as any).unplaced = waits

    return out
  }


  gen(_ctx: AontuContext): any {
    return undefined
  }

} /* node:coverage ignore next 6 */


export {
  KeyFuncVal,
}
