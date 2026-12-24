/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'


import { Val } from './Val'

import { top } from './top'

import { AontuError, descErr, makeNilErr } from '../err'


abstract class FeatureVal extends Val {
  isFeature = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  superior(): Val {
    return top()
  }


  // Parts that differ in a mark differ, though no canon prints it.
  protected samePart(mine: Val, theirs: Val): boolean {
    return mine.mark.type === theirs.mark.type && mine.mark.hide === theirs.mark.hide && mine.same(theirs)
  }


  protected sameParts(peer: Val): boolean {
    return this.peg.length === peer.peg.length &&
      this.peg.every((part: Val, i: number) => this.samePart(part, peer.peg[i]))
  }


  gen(ctx: AontuContext) {
    // Unresolved nil cannot be generated, so always an error.

    let nerr = makeNilErr(ctx, 'no_gen', this)
    descErr(nerr, ctx)
    ctx?.adderr(nerr)

    if (null == ctx || !ctx.collect) {
      const aerr = new AontuError(nerr.msg, [nerr])
      throw aerr
    }

    return undefined
  }

} /* node:coverage ignore next 6 */


export {
  FeatureVal,
}
