/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { canonRiders } from '../utility'
import { riderText } from '../rider'
import { cmpCodePoint } from '../keyorder'

import { FeatureVal } from './FeatureVal'


// Abstract base class for binary operations that work with arrays of Val objects
// (ConjunctVal and DisjunctVal)
abstract class JunctionVal extends FeatureVal {
  isJunction = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }

  // NOTE: mutation!
  append(peer: Val): JunctionVal {
    this.peg.push(peer)
    return this
  }

  clone(ctx: AontuContext, spec?: ValSpec): Val {
    let out = (super.clone(ctx, spec) as JunctionVal)
    const childspec: any = spec?.mark || spec?.dup ?
      { mark: spec?.mark, dup: spec?.dup, path: out.path }
      : { path: out.path }
    out.peg = this.peg.map((entry: Val) => entry.clone(ctx, childspec))
    return out
  }

  // A chain nests a junction per member: texts are made innermost first.
  get canon(): string {
    const text = new Map<Val, string>()
    const stack: JunctionVal[] = [this]
    while (0 < stack.length) {
      const v = stack[stack.length - 1]
      const inner = (v.peg as Val[]).filter((c) => c.isJunction && !text.has(c))
      if (0 < inner.length) {
        stack.push(...(inner as JunctionVal[]))
        continue
      }
      stack.pop()
      text.set(v, v.junctionText(text))
    }
    return text.get(this)!
  }

  junctionText(text: Map<Val, string>): string {
    // A pending link beside a template has no text of its own.
    const parts = (this.peg as Val[]).map((v: Val): [number, string] => {
      if (!v.isJunction) {
        return [v.cjo, canonRiders(v)]
      }
      const s = riderText(text.get(v)!, v)
      return [v.cjo, Array.isArray(v.peg) && 1 < v.peg.length ? '(' + s + ')' : s]
    }).filter((p) => '' !== p[1])
    // A meet is one value whatever order its terms were met in, so terms
    // of one rank are written in code-point order.
    if ('&' === this.getJunctionSymbol()) {
      parts.sort((a, b) => a[0] - b[0] || cmpCodePoint(a[1], b[1]))
    }
    return parts.map((p) => p[1]).join(this.getJunctionSymbol())
  }

  // Abstract method to be implemented by subclasses to define their junction symbol
  abstract getJunctionSymbol(): string
} /* node:coverage ignore next 6 */


export {
  JunctionVal,
}
