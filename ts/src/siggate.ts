/* Copyright (c) 2021-2026 Richard Rodger, MIT License */


import type { Val } from './type'
import { AontuContext } from './ctx'
import { makeNilErr } from './err'

import { funcSig, renderSig } from './sig'
import type { FuncSig, ArgSig } from './sig'

import { declFits, sigDecl } from './sigval'
import type { SigDecl } from './sigval'
import { isEscVariant } from './escape'
import { formatOf } from './formatgrammar'


// Whether a call takes a word as a name in a slot.
const NAME_SLOTS: Record<string, (i: number, word: string) => boolean> = {
  at: (i) => 0 < i,
  esc: (i, word) => 1 === i && isEscVariant(word),
  usc: (i, word) => 1 === i && isEscVariant(word),
  format: (_i, word) => undefined !== formatOf(word)[0],
  pick: (i) => 1 === i,
  sort: (i) => 1 === i,
  unique: () => true,
  inverse: () => true,
}


// A kind where the call takes its word, quoted, as a name: a bare word
// that is a kind is the kind, never a name (`name_kind`).
function namesKind(call: string, i: number, arg: any): boolean {
  const kind = true === arg?.isScalarKind || true === arg?.isMapKind ||
    true === arg?.isListKind || true === arg?.isConstraintKind || true === arg?.isTop
  return kind && true === NAME_SLOTS[call]?.(i, arg.canon)
}


// The func_arg refusal, or undefined. Asked before the call of a slot only
// a scalar can meet, and, `late`, after it of every other.
function sigRefuse(
  ctx: AontuContext, fn: any, args: Val[], late: boolean
): Val | undefined {
  const sig: FuncSig | undefined = funcSig[fn.funcname()]

  // key() reads its level off the written peg and `key_level` names
  // what is wrong with a bad one; the gate leaves the meaning where
  // it lives.
  if (undefined === sig || 'key' === sig.name) {
    return undefined
  }

  for (let i = 0; i < sig.args.length; i++) {
    const a: ArgSig = sig.args[i]
    if (true === a.rest) {
      break
    }
    if ('value' !== a.mode) {
      continue
    }
    const decl = sigDecl(sig.name, i) as SigDecl
    if (decl.top || late === decl.scalarOnly) {
      continue
    }
    const arg: any = args[i]
    if (undefined === arg || true === arg.isNil || true !== arg.done) {
      continue
    }
    const shaped = (true === arg.isScalar) ||
      (true === arg.isMap) || (true === arg.isList) ||
      (true === arg.isScalarKind)
    if (shaped && !declFits(decl, arg)) {
      return namesKind(sig.name, i, arg) ? makeNilErr(ctx, 'name_kind', fn, arg) :
        makeNilErr(ctx, 'func_arg', fn, arg, undefined, {
          func: sig.name,
          sig: renderSig(sig),
          arg: a.name,
          argn: '' + (i + 1),
          got: arg.canon,
        })
    }
  }

  return undefined
}


// The gate stops at a rest argument; a call that reads its rest as data
// asks for each one here.
function restRefuse(
  ctx: AontuContext, fn: any, args: Val[]
): Val | undefined {
  const sig: FuncSig = funcSig[fn.funcname()]
  const fixed = sig.args.length - 1
  const rest: ArgSig = sig.args[fixed]
  const decl = sigDecl(sig.name, fixed) as SigDecl
  for (let i = fixed; i < args.length; i++) {
    const arg: any = args[i]
    if (!declFits(decl, arg)) {
      return namesKind(sig.name, i, arg) ? makeNilErr(ctx, 'name_kind', fn, arg) :
        makeNilErr(ctx, 'func_arg', fn, arg, undefined, {
          func: sig.name,
          sig: renderSig(sig),
          arg: rest.name,
          argn: '' + (i + 1),
          got: arg.canon,
        })
    }
  }
  return undefined
} /* node:coverage ignore next 7 */


export {
  namesKind,
  restRefuse,
  sigRefuse,
}
