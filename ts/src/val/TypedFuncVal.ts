/* Copyright (c) 2026 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'
import { SCALAR_TYPES, article, readScalar } from '../scalartype'
import type { ScalarType } from '../scalartype'

import { FuncBaseVal } from './FuncBaseVal'
import { operandOf } from './operand'
import { ScalarKindVal } from './ScalarKindVal'
import { TypedVal } from './TypedVal'


// The call of a scalar type: with no argument the kind, and with text
// the value the type's grammar reads in it, or the grammar a second
// argument names.
class TypedFuncVal extends FuncBaseVal {
  isTypedFunc = true

  stype: ScalarType

  constructor(
    stype: ScalarType,
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
    this.stype = stype
  }


  funcname() {
    return this.stype.name
  }


  resolve(ctx: AontuContext, args: Val[]) {
    if (0 === args.length) {
      return this.place(new ScalarKindVal({ peg: this.stype }, ctx))
    }
    const arg: any = operandOf(args[0])
    const name: any = operandOf(args[1])
    if (true === arg.isNil || true === name?.isNil) {
      return true === arg.isNil ? arg : name
    }
    if (undefined !== name && true !== name.isString) {
      return makeNilErr(ctx, 'invalid-arg', this)
    }
    if (undefined !== name && !(this.stype.encodings as string[]).includes(name.peg)) {
      return makeNilErr(ctx, 'encode_name', this)
    }
    if (true === arg.isTyped && this.stype === arg.kind) {
      return arg
    }
    if (true !== arg.isString) {
      return makeNilErr(ctx, 'invalid-arg', this)
    }
    const [text, why] = readScalar(this.stype, arg.peg, name?.peg)
    return this.place(undefined === text ?
      makeNilErr(ctx, 'scalar_text', this, arg, undefined,
        { a: article(this.stype.name), type: this.stype.name, reason: why as string }) :
      new TypedVal({ peg: text, kind: this.stype }, ctx))
  }

} /* node:coverage ignore next 3 */


function typedFuncClass(stype: ScalarType): any {
  class Typed extends TypedFuncVal {
    constructor(spec: ValSpec, ctx?: AontuContext) {
      super(stype, spec, ctx)
    }

    make(_ctx: AontuContext, spec: ValSpec): Val {
      return new Typed(spec)
    }
  }
  return Typed
}


const TYPED_FUNCS: Record<string, any> = {}
for (const stype of SCALAR_TYPES) {
  TYPED_FUNCS[stype.name] = typedFuncClass(stype)
} /* node:coverage ignore next 6 */


export {
  TYPED_FUNCS,
  TypedFuncVal,
}
