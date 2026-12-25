/* Copyright (c) 2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'
import { MapVal } from './MapVal'
import { keyTable } from './BagVal'
import { ListVal } from './ListVal'
import { FuncBaseVal, awaitsCall, trialUnify, sameMembers } from './FuncBaseVal'
import { defaulted } from './MatchFuncVal'
import { admitsSettled, ownJson, sealedMiss, unmarkedTrial } from './admission'
import { subsumeNode, newPairs } from '../subsume'
import { prefInnerPeg } from './PrefVal'
import { top } from './top'
import { repathInstance } from './Val'
import { fillPlace } from './PlaceVal'
import { bagMembers } from './members'
import { unmarked, walkTarget } from './RecurseVal'
import { holdsRef } from './ConjunctVal'


type Member = { key: string, val: Val }


const MAKERS = new Set(['pack', 'each', 'apply', 'match', 'emit'])


const making = (v: any): boolean =>
  true === v?.isRef || (true === v?.isFunc && !v.done && MAKERS.has(v.funcname()))


// A member a generator or a path is still to make is not yet where a path reads it; a generator's input is.
function unmade(ctx: AontuContext, path: string[]): boolean {
  const feeds: string[] = (ctx as any).feeds ?? []
  for (let i = 0; i < path.length; i++) {
    const at = path.slice(0, i)
    const node: any = unmarked(walkTarget(ctx.root, at))
    if (!feeds.includes(JSON.stringify(at)) &&
      (making(node) || (true === node?.isConjunct && node.peg.some(making)))) {
      return true
    }
  }
  return false
}


class FilterFuncVal extends FuncBaseVal {
  isFilterFunc = true

  // THE STAGING RULE (G8 phase 0). A subset of a bag that is still
  // being merged into is a subset of the wrong bag.
  staged = true

  chooses = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  funcname() {
    return 'filter'
  }


  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }


  choice(): Val[] {
    return this.peg
  }


  unify(peer: Val, ctx: AontuContext): Val {
    if (!this.stagedReady(ctx, 1) || (holdsRef(this.peg[1]) && unmade(ctx, this.path)) ||
      awaitsCall(ctx, this.peg[1], this.path, [...this.path, '0'])) {
      return this.residuate(peer, ctx)
    }

    return super.unify(peer, ctx)
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const data: any = args[0]
    const cond: Val = args[1]

    const keeps = (child: Val, kctx: AontuContext): boolean => {
      const inst = unmarkedTrial(cond.clone(kctx, { dup: true }), kctx, false)
      repathInstance(inst, inst.path)
      const test = fillPlace(inst, child, kctx)
      // Each value the child admits must be admitted: a disjunction is read arm by arm (ruling 51), and one a
      // member holds by the meet, which has to leave it as it is.
      const arms: Val[] = (true === (child as any).isDisjunct ? child.peg : [child]).map(prefInnerPeg)
      const owns = arms.map((arm: Val) => ownJson(arm, kctx))
      const declares = 0 < ((test as any).aliasKeys ?? []).length
      if (!declares && !arms.some(defaulted) && owns.every((own: any) => undefined !== own)) {
        // A list is its own length however it reaches the condition (ruling 114).
        const read = trialUnify(kctx, test.clone(kctx), top()) ?? test
        const verdicts = arms.map((arm: Val, i: number) =>
          !sealedMiss(read, owns[i]) && admitsSettled(kctx, test, arm, owns[i], kctx.path, true))
        // A default alone also stands for its parent type, which the condition must admit whole.
        const parent = true === (child as any).isPref && verdicts.every((v) => true === v) ?
          subsumeNode({ profile: 'values', findings: [], generalUrl: '', specificUrl: '', pairs: newPairs() } as any,
            [], test, (child as any).superpeg) : 'yes'
        if ('undecided' !== parent && verdicts.every((v) => undefined !== v)) {
          return 'yes' === parent && verdicts.every((v) => true === v)
        }
      }
      const met = trialUnify(kctx, child.clone(kctx), test)
      return undefined !== met && sameMembers(child, met, kctx, true)
    }

    // The candidates are the bag's MEMBERS -- what generation would
    // emit (./members.ts, BUGS.md §79) -- so a hidden child is never
    // selected into the result.
    if (true === data?.isMap) {
      ctx.holds(true)
      const peg: Record<string, Val> = keyTable()
      for (const { key, val } of bagMembers(data, ctx) as Member[]) {
        const kctx = ctx.descend(key)
        if (keeps(val, kctx)) {
          peg[key] = val.clone(kctx)
        }
      }
      return new MapVal({ peg }, ctx)
    }

    if (true === data?.isList) {
      ctx.holds(false)
      const peg: Val[] = []
      for (const { val: el } of bagMembers(data, ctx) as Member[]) {
        const ectx = ctx.descend(String(peg.length))
        if (keeps(el, ectx)) {
          peg.push(el.clone(ectx))
        }
      }
      return new ListVal({ peg }, ctx)
    }

    return makeNilErr(ctx, 'filter_data', this)
  }

} /* node:coverage ignore next 5 */


export {
  FilterFuncVal,
}
