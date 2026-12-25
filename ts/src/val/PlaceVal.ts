/* Copyright (c) 2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { Val as ValBase } from './Val'
import { keyTable } from './BagVal'
import { makeNilErr } from '../err'
import { funcSig, renderSig } from '../sig'
import { cmpCodePoint } from '../keyorder'


class PlaceVal extends ValBase {
  isPlace = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  // A hole left unbound stands for any value, as the definition reads an
  // unused declaration's body: against TOP it waits, never done, so a
  // call holding it is never made around it.
  unify(peer: Val, _ctx: AontuContext): Val {
    if (peer.isTop) {
      this.notdone()
      return this
    }

    return peer
  }


  get canon() {
    return '_'
  }


  // A hole admits everything, so nothing sits above it, as for TOP.
  superior(): Val {
    return this
  }


}


// The calls whose arguments from the second on are templates.
const BINDING = new Set(['pack', 'each', 'apply', 'filter', 'emit'])


function boundArgStart(v: any): number {
  return true === v?.isFunc ? boundFrom(v.funcname()) : Infinity
}


function boundFrom(name: string): number {
  return BINDING.has(name) ? 1 : Infinity
}


// The generator an `outer` call names, counted out from the nearest (`_`
// is 0); undefined for a count that is not written as one.
function outerUp(v: any): number | undefined {
  if (true !== v?.isOuterFunc) {
    return undefined
  }
  const up: any = v.peg[0]
  if (undefined === up) {
    return 1
  }
  return writtenCount(up) ? Number(up.peg) : undefined
}


function writtenCount(up: any): boolean {
  return (true === up.isInteger || true === up.isBigInteger) && 0 <= up.peg
}


// An `outer` count that is not written as one is refused as written.
function countRefused(ctx: AontuContext, call: Val, up: Val, attempt?: string): Val {
  const sig = funcSig.outer
  return makeNilErr(ctx, 'func_arg', call, up, attempt, {
    func: sig.name,
    sig: renderSig(sig),
    arg: sig.args[0].name,
    argn: '1',
    got: up.canon,
  })
}


// Whether a named table holds an `outer` that counts past the generators
// in it: no generator around the emit that uses it fills one.
function strayOuter(v: any, level: number): boolean {
  if (true === v?.isOuterFunc) {
    const up = outerUp(v)
    return undefined === up || level <= up
  }
  const call = true === v?.isVal ? callOf(v) : undefined
  const from = undefined === call ? Infinity : boundFrom(call.name)
  return true === v?.isVal &&
    partsOf(v).some((c: any, i: number) => strayOuter(c, from <= i ? level + 1 : level))
}


// A hole nothing binds where it is written (ruling 34): one outside the
// template of a generator, an apply or a filter's condition, one in a
// spread's template, and a name whose body holds one, though not as an
// emit's table. It is reported at the member it is written in.
function unboundHole(ctx: AontuContext, root: Val): Val | undefined {
  const decls = new Map<string, Val>()
  declsIn(root, decls, new Set())
  const holed = new Set<string>()
  const tables = new Set<string>()
  for (const [key, body] of decls) {
    if (strayOuter(body, true === (body as any).isFunc && 'emit' === (body as any).funcname() ? 0 : 1)) {
      tables.add(key)
    }
  }
  let grew = true
  while (grew) {
    grew = false
    for (const [key, body] of decls) {
      if (!holed.has(key) && undefined !== looseIn(body, holed, tables, 0, [])) {
        holed.add(key)
        grew = true
      }
    }
  }
  const found = looseIn(root, holed, tables, 0, [])
  if (undefined === found) {
    return undefined
  }
  const at: any = found[0]
  const nil: any = true === at.isOuterFunc && undefined === outerUp(at) ?
    countRefused(ctx, at, at.peg[0], 'parse') :
    makeNilErr(ctx, 'hole_unbound', at, undefined, 'parse')
  nil.path = found[1]
  return nil
}


// An unknown name, a wrong count or a spread among the arguments is refused
// wherever it stands, even where a trial or maybe would read it as admitting
// nothing (decision 77 of sketch/DEFINITION.0.md). A declaration's body
// counts, reported where it is declared, and of several the least by path is
// reported.
function unknownCall(root: Val): Val | undefined {
  const found: [Val, string[]][] = []
  const seen = new Set<Val>()
  refusedCallIn(root, [], false, seen, found)
  for (const [body, path] of declBodies(root)) {
    refusedCallIn(body, path, true, seen, found)
  }
  let least: [Val, string[]] | undefined = undefined
  for (const f of found) {
    if (undefined === least ||
      cmpCodePoint(f[1].join('\x00'), least[1].join('\x00')) < 0) {
      least = f
    }
  }
  if (undefined === least) {
    return undefined
  }
  const nil: any = least[0]
  nil.path = least[1]
  return nil
}


// `maybe()` is how canon writes an absence, so it is read back as one.
function refusedCall(v: any): boolean {
  return true === v.isNil && ('unknown_function' === v.why ||
    ('invalid-arg' === v.why && null != v.refusedCall) ||
    ('func_arity' === v.why &&
      !('maybe' === v.refusedCall?.name && 0 === v.refusedCall.args.length)))
}


// Both walks keep their own stack, as aliasCycle does: a document may nest
// deeper than the host's stack, and the order is the recursive one.
function refusedCallIn(start: any, startPath: string[], startCalls: boolean,
  seen: Set<Val>, found: [Val, string[]][]): void {
  const stack: [any, string[], boolean][] = [[start, startPath, startCalls]]
  while (0 < stack.length) {
    const [v, path, calls] = stack.pop() as [any, string[], boolean]
    if (true !== v?.isVal || seen.has(v)) {
      continue
    }
    seen.add(v)
    if (refusedCall(v)) {
      found.push([v, path])
      continue
    }
    const next: [any, string[], boolean][] = []
    const call = callOf(v)
    const peg: any = v.peg
    if (undefined !== call) {
      call.args.forEach((arg: any) => next.push([arg, path, true]))
    }
    else {
      if (Array.isArray(peg) || true === peg?.isVal) {
        [peg].flat().forEach((item: any, i: number) => next.push([item,
          true === v.isList && !calls ? [...path, '' + i] : path,
          calls || true === v.isOp || true === v.isConstraint]))
      }
      else if (null != peg && 'object' === typeof peg) {
        for (const k of Object.keys(peg)) {
          if (!(v.aliasKeys ?? []).includes(k)) {
            next.push([peg[k], calls ? path : [...path, k], calls])
          }
        }
      }
      next.push([v.spread?.cj, path, calls])
    }
    pushReversed(stack, next)
  }
}


// One push per item: a list's elements, spread as arguments, overflow the
// host's limit on them long before the stack does.
function pushReversed<T>(stack: T[], next: T[]): void {
  for (let i = next.length - 1; 0 <= i; i--) {
    stack.push(next[i])
  }
}


function declBodies(start: any): [Val, string[]][] {
  const out: [Val, string[]][] = []
  const seen = new Set<Val>()
  const stack: [any, string[]][] = [[start, []]]
  while (0 < stack.length) {
    const [v, path] = stack.pop() as [any, string[]]
    if (true !== v?.isVal || seen.has(v)) {
      continue
    }
    seen.add(v)
    for (const k of v.aliasKeys ?? []) {
      out.push([v.peg[k], path])
    }
    const next: [any, string[]][] = []
    const peg: any = v.peg
    if (true === v.isMap && null != peg && 'object' === typeof peg) {
      for (const k of Object.keys(peg)) {
        if (!(v.aliasKeys ?? []).includes(k)) {
          next.push([peg[k], [...path, k]])
        }
      }
      next.push([v.spread?.cj, path])
    }
    else {
      partsOf(v).forEach((c: any) => next.push([c, path]))
    }
    pushReversed(stack, next)
  }
  return out
}


function declsIn(v: any, decls: Map<string, Val>, seen: Set<Val>): void {
  if (true !== v?.isVal || seen.has(v)) {
    return
  }
  seen.add(v)
  for (const key of v.aliasKeys ?? []) {
    decls.set(key, v.peg[key])
  }
  partsOf(v).forEach((c: any) => declsIn(c, decls, seen))
}


// The names an emit takes as its table whose bodies are written as a map
// or a list: each is left as written, as the body of `emit(_, t)` is.
function tableNames(root: Val): Set<string> {
  const decls = new Map<string, Val>()
  declsIn(root, decls, new Set())
  const used = new Set<string>()
  const seen = new Set<Val>()
  const stack: any[] = [root]
  while (0 < stack.length) {
    const v = stack.pop()
    if (true !== v?.isVal || seen.has(v)) {
      continue
    }
    seen.add(v)
    const call = callOf(v)
    const named: any = 'emit' === call?.name ? call.args[1] : undefined
    if (undefined !== named?.aliasKey) {
      used.add(named.aliasKey)
    }
    pushReversed(stack, partsOf(v))
  }
  return new Set([...used].filter((key) => {
    const body: any = decls.get(key)
    return true === body?.isMap || true === body?.isList
  }))
}


// The path steps through members only: a list or a map inside a call's
// arguments is no member, and the engines shape those differently.
// `level` counts the templates `v` stands in.
function looseIn(v: any, holed: Set<string>, tables: Set<string>, level: number,
  path: string[], calls = false): [Val, string[]] | undefined {
  const up = true === v?.isPlace ? 0 : outerUp(v)
  if (undefined !== up || true === v?.isOuterFunc) {
    return undefined !== up && up < level ? undefined : [v, path]
  }
  if (true === v?.isRef) {
    return holed.has(v.aliasKey) ? [v, path] : undefined
  }
  if (true !== v?.isVal) {
    return undefined
  }
  const call = callOf(v)
  if (undefined !== call) {
    const from = boundFrom(call.name)
    for (let i = 0; i < call.args.length; i++) {
      const arg: any = call.args[i]
      if ('emit' === call.name && 1 === i && undefined !== arg?.aliasKey) {
        if (tables.has(arg.aliasKey)) {
          return [arg, path]
        }
        continue
      }
      const found = looseIn(arg, holed, tables, from <= i ? level + 1 : level, path, true)
      if (undefined !== found) {
        return found
      }
    }
    return undefined
  }
  const peg: any = v.peg
  if (Array.isArray(peg) || true === peg?.isVal) {
    const items = [peg].flat()
    for (let i = 0; i < items.length; i++) {
      const found = looseIn(items[i], holed, tables, level,
        true === v.isList && !calls ? [...path, '' + i] : path,
        calls || true === v.isOp || true === v.isConstraint)
      if (undefined !== found) {
        return found
      }
    }
  }
  else if (null != peg && 'object' === typeof peg) {
    for (const k of Object.keys(peg)) {
      if (!(v.aliasKeys ?? []).includes(k)) {
        const found = looseIn(peg[k], holed, tables, level, calls ? path : [...path, k], calls)
        if (undefined !== found) {
          return found
        }
      }
    }
  }
  return looseIn(v.spread?.cj, holed, tables, 0, path, calls)
}


// A call's name and arguments: a refused one's are as written.
function callOf(v: any): { name: string, args: Val[] } | undefined {
  return true === v.isFunc ? { name: v.funcname(), args: v.peg } : v.refusedCall
}


function partsOf(v: any): any[] {
  const peg: any = callOf(v)?.args ?? v.peg
  const parts = Array.isArray(peg) ? [...peg] : true === peg?.isVal ? [peg] :
    null != peg && 'object' === typeof peg ? Object.values(peg) : []
  return null == v.spread?.cj ? parts : [...parts, v.spread.cj]
}


// A hole at any depth, but in a nested generator's template; with bags
// false none a container holds, as a call waits on its own arguments' holes.
function holeIn(v: any, bags: boolean): boolean {
  if (true === v?.isPlace) {
    return true
  }
  if (!bags && (true === v?.isMap || true === v?.isList)) {
    return false
  }
  const peg: any = v?.peg
  const kids: any[] = Array.isArray(peg) ? peg.slice(0, boundArgStart(v)) :
    true === peg?.isVal ? [peg] : bags && null != peg && 'object' === typeof peg ? Object.values(peg) : []
  return kids.some((c: any) => true === c?.isVal && holeIn(c, bags))
}


function hasPlace(v: any): boolean {
  return holeIn(v, true)
}


function waitsOnHole(v: any): boolean {
  return holeIn(v, false)
}


// Each hole an instance's template holds, bound to the value it is made
// from, and each `outer` a nested generator's template holds that counts
// out to this one: a hole there is that generator's own.
function fillPlace(v: Val, fill: Val, ctx: AontuContext): Val {
  return fillAt(v, fill, ctx, 0)
}


function fillAt(v: Val, fill: Val, ctx: AontuContext, level: number): Val {
  if (level === (true === (v as any).isPlace ? 0 : outerUp(v))) {
    return fill.clone(ctx, { path: [...(v as any).path] })
  }
  // A count is read as written, so no fill reaches into one.
  if (true === (v as any).isOuterFunc) {
    return v
  }

  const peg: any = (v as any).peg
  const bound = boundArgStart(v)

  if (Array.isArray(peg)) {
    let changed = false
    const out = peg.map((c: any, cI: number) => {
      if (true !== c?.isVal) {
        return c
      }
      const f = fillAt(c, fill, ctx, bound <= cI ? level + 1 : level)
      changed = changed || f !== c
      return f
    })
    return changed ? rebuild(v, out, ctx) : v
  }

  if (true === peg?.isVal) {
    const f = fillAt(peg, fill, ctx, level)
    return f === peg ? v : rebuild(v, f, ctx)
  }

  if (null != peg && 'object' === typeof peg) {
    let changed = false
    const out: Record<string, Val> = keyTable()
    for (const k of Object.keys(peg)) {
      const c = peg[k]
      // No isVal guard: a slot holding something that is not a Val
      // answers itself, because fillAt's own first tests -- is it a
      // hole, has it a peg -- are all false for one.
      const f = fillAt(c, fill, ctx, level)
      changed = changed || f !== c
      out[k] = f
    }
    return changed ? rebuild(v, out, ctx) : v
  }

  return v
}


// A clone carrying a new peg. `clone` shares the peg by reference (see
// Val.clone), which is exactly what must NOT happen here: the tree
// being filled is a template, and the fill is one destination's.
function rebuild(v: Val, peg: any, ctx: AontuContext): Val {
  const out: any = v.clone(ctx)
  out.peg = peg
  // A waiting bound reads its arguments from `pending`, not its peg.
  if (null != out.pending) {
    out.pending = { atom: out.pending.atom, args: out.atomArgs(peg) }
  }
  out.dc = 0
  return out
} /* node:coverage ignore next 15 */


export {
  boundArgStart,
  countRefused,
  writtenCount,
  hasPlace,
  rebuild,
  unboundHole,
  tableNames,
  unknownCall,
  waitsOnHole,
  fillPlace,
  PlaceVal,
}
