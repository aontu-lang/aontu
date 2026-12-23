/* Copyright (c) 2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  DONE,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'
import { ALIAS_NAME_RE, aliasBareName, aliasPathSegment } from '../aliasname'

import { FeatureVal } from './FeatureVal'
import { undeclared } from './IdentFuncVal'
import { ConjunctVal } from './ConjunctVal'
import { unite } from '../unify'
import { propagateMarks, walkPrefs } from '../utility'
import { repathInstance } from './Val'


class RecurseVal extends FeatureVal {
  isRecurse = true
  isGenable = true
  // LAST in a conjunct fold, after even the graph atoms: the residual
  // wants to see the assembled concrete structure it expands against.
  cjo = 47000

  // The target path, absolute from the root, as the reference spelled it.
  target: string[]
  // Expansion depth so far along this chain, charged against the
  // depth budget (the T-1 backstop).
  xc: number

  constructor(spec: ValSpec, ctx?: AontuContext) {
    super(spec, ctx)
    this.target = (spec as any).target ?? []
    this.xc = (spec as any).xc ?? 0
    // A settled residual: a type() body carrying one must settle, and
    // an unmet recursion is its own value until data arrives.
    this.dc = DONE
  }

  clone(ctx: AontuContext, spec?: ValSpec): Val {
    const out: any = super.clone(ctx, spec)
    out.target = this.target
    out.xc = this.xc
    return out
  }

  private body(ctx: AontuContext): Val | undefined {
    let node: any = walkTarget(ctx.root, this.target)
      ?? walkTarget((ctx as any)._fixroot, this.target)
    // A hide() or type() still to settle marks the definition, not what a use of it unfolds.
    while ((true === node?.isHideFunc || true === node?.isTypeFunc) && !node.done && null != node.peg?.[0]) {
      node = node.peg[0]
    }
    return node
  }

  unify(peer: Val, ctx: AontuContext): Val {
    const p: any = peer

    if (null == peer || true === p.isTop) {
      return this
    }

    // The same fixpoint twice is one fixpoint.
    if (true === p.isRecurse && this.target.length === p.target.length
      && this.target.every((s, i) => s === p.target[i])) {
      return this
    }

    // A disjunction distributes over the residual, branch by branch.
    if (true === p.isDisjunct) {
      return peer.unify(this, ctx)
    }

    const concrete = true === p.isMap || true === p.isList || true === p.isScalar ||
      true === p.isScalarKind || true === p.isMapKind || true === p.isListKind ||
      (true === p.isConstraint && null != p.domain && null == p.pending)

    // Its own expansion's copy is not data: decision 7 of sketch/DEFINITION.0.md section 7.
    const key = this.target.join('\u0000')
    if (concrete && key === p.copied) {
      return this
    }

    // CONCRETE STRUCTURE, or a kind or a scalar's bound, which pick the
    // body's branch as structure does: expand one level against it.
    if (concrete) {
      if (ctx.budget.depth <= this.xc) {
        return makeNilErr(ctx, 'recursion_budget', this, peer, 'recurse',
          { target: this.targetSpelling })
      }
      // A definition this evaluation has refused as a cycle is not unfolded again, nor, in one pass, one that ran
      // past the depth budget with the same value: where a level is tried twice, each would double the work.
      const refused = ctx._depth.of.get(key)
      if (undefined !== refused) {
        if ((ctx.err as any[]).includes(refused)) {
          return refused
        }
        if ((ctx.tooDeep.get(key + '\u0000' + peer.canon) ?? Infinity) <= this.xc) {
          ctx._depth.cycles++
          return makeNilErr(ctx, 'unify_cycle', this, peer)
        }
      }
      const body = this.body(ctx)
      if (undefined === body) {
        // The definition has not assembled yet (an early pass): wait.
        const out = new ConjunctVal({ peg: [this, peer] }, ctx)
        propagateMarks(this, out)
        out.path = this.path
        out.waits = true
        return out
      }
      const level: any = undeclared(body.clone(ctx, {
        dup: true, path: [...ctx.path],
      } as any))
      repathInstance(level, level.path)
      walkPrefs(level, (_key: string | number | undefined, v: Val) => {
        v.mark.type = false
        v.mark.hide = false
        v.copied = key
        return v
      })
      bumpRecurse(level, this.xc + 1)
      const cycles = ctx._depth.cycles
      const out = unite(ctx, level, peer, 'recurse-expand')
      if (cycles !== ctx._depth.cycles) {
        ctx.tooDeep.set(key + '\u0000' + peer.canon, this.xc)
        ctx._depth.of.set(key, ctx._depth.cycle as Val)
      }
      return out
    }

    // Anything else waits beside the residual, and beside a settled
    // peer the meet is settled until data arrives.
    const out = new ConjunctVal({ peg: [this, peer] }, ctx)
    propagateMarks(this, out)
    out.path = this.path
    if (true === peer.done) {
      out.dc = DONE
    }
    return out
  }

  // A residual spells as the reference that made it, an alias by name.
  get targetSpelling(): string {
    const path = this.target.map(aliasPathSegment)
    return 1 === path.length && ALIAS_NAME_RE.test(path[0]) ? path[0] :
      '$.' + path.join('.')
  }

  get canon(): string {
    return this.targetSpelling
  }

  gen(ctx: AontuContext) {
    makeNilErr(ctx, 'recursion_unexpanded', this, undefined, 'recurse',
      { target: this.targetSpelling })
    return undefined
  }
}


// walkTarget answers the node at a target, read as a path reads one while the tree still unifies.
function walkTarget(root: any, target: string[]): Val | undefined {
  let node: any = root
  for (const seg of target) {
    node = unmarked(node)
    node = true === node?.isConjunct ? declaration(node, seg) :
      true === node?.isMap || true === node?.isList ? node.peg[seg] : undefined
  }
  return null != node && true === node.isVal ? node : undefined
}


// A seal's value is its argument, as a rider's is: a path reads a member through one that waits.
export function throughWrap(v: any): any {
  v = throughRider(v)
  while (true === v?.isFunc && (true === v.isCloseFunc || true === v.isOpenFunc) && !v.done &&
    null != v.peg?.[0]) {
    v = throughRider(v.peg[0])
  }
  return v
}


function unmarked(v: any): any {
  v = throughWrap(v)
  return true === v?.isFunc && (true === v.isHideFunc || true === v.isTypeFunc) && !v.done &&
    null != v.peg?.[0] ? throughWrap(v.peg[0]) : v
}


// A value-transparent rider still being resolved stands for its value:
// the walk reads through it as it reads through a pending mark.
export function throughRider(v: any): any {
  while (true === v?.isFunc
    && (true === v.isMetaFunc || true === v.isDeprecateFunc || true === v.isIdentFunc)
    && !v.done && null != v.peg?.[0]) {
    v = v.peg[0]
  }
  return v
}


// The declaration an alias names, held by the map term of a meet that
// is still folding. A declaration is not a field, so no other term
// contributes to it and the map term's slot is the whole of it.
export function declaration(cj: any, key: string): Val | undefined {
  for (const t of cj.peg) {
    const term = throughRider(t)
    const decl = true === term?.isConjunct ? declaration(term, key) :
      true === term?.isMap && term.aliasKeys.includes(key) ? term.peg[key] : undefined
    if (undefined !== decl) {
      return decl
    }
  }
  return undefined
}


function namedPlace(ref: any): string[] | undefined {
  return undefined !== ref.aliasKey ? [ref.aliasKey] :
    ref.absolute && 0 < ref.peg.length && ref.peg.every((p: any) => 'string' === typeof p) ?
      ref.peg : undefined
}


// bumpRecurse stamps the expansion depth onto every residual inside a
// freshly cloned level, so descent is charged along the chain.
function bumpRecurse(v: any, xc: number): void {
  if (null == v || true !== v.isVal) {
    return
  }
  if (true === v.isRecurse) {
    v.xc = Math.max(v.xc, xc)
    return
  }
  if (true === v.isRef) {
    v.rxc = Math.max(v.rxc ?? 0, xc)
    return
  }
  const peg: any = v.peg
  if (true === v.isMap && null != peg) {
    for (const k of Object.keys(peg)) {
      bumpRecurse(peg[k], xc)
    }
  }
  else if (true === v.isList && Array.isArray(peg)) {
    for (const e of peg) {
      bumpRecurse(e, xc)
    }
  }
  else if (true === v.isConjunct && Array.isArray(peg)) {
    for (const e of peg) {
      bumpRecurse(e, xc)
    }
  }
  if (null != v.spread?.cj) {
    bumpRecurse(v.spread.cj, xc)
  }
}


// Each name or path v holds is followed to what it names too, given the root.
function containsRecurseOf(v: any, target: string[], d: number, root?: any,
  seen: Set<string> = new Set(), links = false): boolean {
  v = unmarked(v)
  if (null == v || true !== v.isVal || 8 < d) {
    return false
  }
  if (true === v.isRecurse || (true === v.isRef && Array.isArray(v.peg))) {
    const spelt: any[] = true === v.isRecurse ? v.target : v.peg
    if (spelt.length === target.length && spelt.every((s: any, i: number) => s === target[i])) {
      return true
    }
    // A residual or a path reaches what the place it names reaches, as a name does.
    const at: string[] | undefined = true === v.isRecurse ? v.target : namedPlace(v)
    const key = at?.join('\u0000')
    if (undefined === root || undefined === at || seen.has(key as string)) {
      return false
    }
    seen.add(key as string)
    return containsRecurseOf(walkTarget(root, at), target, d + 1, root, seen, links)
  }
  const peg: any = v.peg
  if (true === v.isMap && null != peg) {
    for (const k of Object.keys(peg)) {
      if (containsRecurseOf(peg[k], target, d + 1, root, seen, links)) {
        return true
      }
    }
  }
  else if ((true === v.isList || true === v.isConjunct || true === v.isDisjunct)
    && Array.isArray(peg)) {
    for (const e of peg) {
      if (containsRecurseOf(e, target, d + 1, root, seen, links)) {
        return true
      }
    }
  }
  if (null != v.spread?.cj && containsRecurseOf(v.spread.cj, target, d + 1, root, seen, links)) {
    return true
  }
  const named = links || (1 === target.length && ALIAS_NAME_RE.test(aliasBareName(target[0])))
  const linkTemplates: any[] = !named ? [] :
    true === v.isRelateFunc ? v.peg : [v.tval, ...(v.relates ?? [])]
  return linkTemplates.some((t: any) => containsRecurseOf(t, target, d + 1, root, seen, links))
} /* node:coverage ignore next 9 */


export {
  RecurseVal,
  bumpRecurse,
  containsRecurseOf,
  unmarked,
  walkTarget,
}
