/* Copyright (c) 2026 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'

import { styleName } from '../casing'

import { MapVal } from './MapVal'
import { StringVal } from './StringVal'
import { FuncBaseVal } from './FuncBaseVal'
import { textOf } from './operand'


const NOM_STYLES = [
  'camel',   // userId
  'dot',
  'kebab',
  'pascal',  // UserId
  'path',
  'snake',
  'text',
  'title',
  'upper',   // USER_ID
]

// An acronym set, or undefined when a member is no concrete string.
function acronymsOf(list: Val): string[] | undefined {
  const out: string[] = []
  for (const el of list.peg as Val[]) {
    const t = textOf(el)
    if (undefined === t || '' === t) {
      return undefined
    }
    out.push(t)
  }
  return out
}


class NomFuncVal extends FuncBaseVal {
  isNamerFunc = true

  constructor(spec: ValSpec, ctx?: AontuContext) {
    super(spec, ctx)
  }

  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new NomFuncVal(spec)
  }

  funcname() {
    return 'nom'
  }


  resolve(ctx: AontuContext, args: Val[]): Val {
    // Arity is checked at parse (funcArity); see the translate twin.
    const name = args[0].peg as string
    if ('' === name) {
      return makeNilErr(ctx, 'invalid-arg', this, args[0], 'name')
    }

    let style: string | undefined
    let acronyms: string[] = []

    const listed = true === (args[1] as any)?.isList
    if (listed && 3 === args.length) {
      return makeNilErr(ctx, 'invalid-arg', this, args[2], 'arity')
    }
    const list = listed ? args[1] : args[2]
    if (undefined !== list) {
      const acr = acronymsOf(list)
      if (undefined === acr) {
        return makeNilErr(ctx, 'invalid-arg', this, list, 'acronyms')
      }
      acronyms = acr
    }
    if (!listed) {
      style = args[1]?.peg as string | undefined
    }

    // One style: the string.
    if (undefined !== style) {
      const out = styleName(name, style, acronyms)
      if (undefined === out) {
        return makeNilErr(ctx, 'invalid-arg', this, args[1], 'style')
      }
      return this.place(new StringVal({ peg: out }, ctx))
    }

    const peg: Record<string, Val> = {}
    for (const s of NOM_STYLES) {
      const out = styleName(name, s, acronyms)
      if (undefined === out) {
        return makeNilErr(ctx, 'invalid-arg', this, args[0], 'name')
      }
      peg[s] = new StringVal({ peg: out }, ctx)
    }
    const map = new MapVal({ peg }, ctx)
    map.closed = true

    return this.place(map)
  }

} /* node:coverage ignore next 6 */


export {
  NOM_STYLES,
  NomFuncVal,
}
