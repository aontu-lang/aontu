/* Copyright (c) 2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'
import { namesKind } from '../siggate'
import { IntegerVal } from './IntegerVal'
import { ListVal } from './ListVal'
import { StringVal } from './StringVal'
import { FuncBaseVal } from './FuncBaseVal'
import { arith } from './arith'
import { cmpNumeric } from './numcmp'
import { cmpCodePoint } from '../keyorder'
import { memberVals } from './members'
import { plusText } from './PlusOpVal'
import { operandOf, textOf } from './operand'
import { asData } from './RefVal'


type AggOp = 'sum' | 'least' | 'greatest'


function bagChildren(data: any, ctx: AontuContext): Val[] | undefined {
  return memberVals(data, ctx)
}


class AggFuncVal extends FuncBaseVal {
  isAggFunc = true

  staged = true
  folds = true

  op: AggOp

  constructor(
    spec: ValSpec,
    ctx: AontuContext | undefined,
    op: AggOp
  ) {
    super(spec, ctx)
    this.op = op
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new (this.constructor as any)(spec)
  }


  funcname() {
    return this.op
  }


  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }


  unify(peer: Val, ctx: AontuContext): Val {
    if (!this.foldReady(ctx, 1)) {
      return this.residuate(peer, ctx)
    }

    return super.unify(peer, ctx)
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const children = bagChildren(args?.[0], ctx)

    if (undefined === children) {
      return this.place(makeNilErr(ctx, 'aggregate_data', this, undefined,
        this.op))
    }

    if ('sum' === this.op) {
      let total: Val = new IntegerVal({ peg: 0 })
      for (const child of children) {
        total = arith(ctx, 'add', this, total, child, this.op)
        // A refusal inside the fold IS the answer: adding on past a
        // non-numeric child or an overflow would report the wrong
        // reason, or none.
        if (true === (total as any).isNil) {
          return this.place(total)
        }
      }
      return this.place(total)
    }

    if (0 === children.length) {
      return this.place(makeNilErr(ctx, 'aggregate_empty', this, undefined,
        this.op))
    }

    const want = 'least' === this.op ? -1 : 1
    let best: any = undefined
    const vals: any[] = []
    for (const child of children) {
      const c: any = operandOf(child)
      vals.push(c)
      // Numbers, or the values of one scalar type, which orders its own.
      const typed = true === c?.isTyped
      if (!(c?.isVal && c.isScalar && (typed || ('string' !== typeof c.peg &&
        'boolean' !== typeof c.peg && !c.isNull)) &&
        (undefined === best || (typed ? best.kind === c.kind : true !== best.isTyped)))) {
        return this.place(makeNilErr(ctx, 'invalid-arg', this, undefined,
          this.op))
      }
      // The EXACT comparator (numcmp), never binary64: a bigdecimal and
      // an integer in one bag must order by their values and not by
      // whatever their float images happen to be.
      if (undefined === best ||
        want === (typed ? c.kind.order(c.peg, best.peg) : cmpNumeric(c, best))) {
        best = c
      }
    }
    // Under a partial order the least is placed below every other value.
    const ordered = true === best.isTyped ? best.kind.ordered : undefined
    if (undefined !== ordered && vals.some((c) => !ordered(best.peg, c.peg))) {
      return this.place(makeNilErr(ctx, 'invalid-arg', this, undefined,
        this.op))
    }
    // The winner is returned as itself, so it keeps its own kind: the
    // least of a bag of bigdecimals is a bigdecimal.
    return this.place(best.clone(ctx))
  }
}


class PickFuncVal extends FuncBaseVal {
  isPickFunc = true

  // The bag must settle before it is projected, exactly as it must
  // before it is folded.
  staged = true
  folds = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new PickFuncVal(spec)
  }


  funcname() {
    return 'pick'
  }


  // The base drives neither argument: `unify` drives both by hand, as a
  // staged func must advance what it waits on every pass, so a key given
  // through a rider, a name or a path is read as its value.
  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }


  unify(peer: Val, ctx: AontuContext): Val {
    if (!this.foldReady(ctx, 2)) {
      return this.residuate(peer, ctx)
    }

    return super.unify(peer, ctx)
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const children = bagChildren(args?.[0], ctx)
    const key: any = operandOf(args?.[1])

    if (undefined === children) {
      return this.place(makeNilErr(ctx, 'aggregate_data', this, undefined,
        'pick'))
    }

    // The key is a STRING for a map child and the decimal spelling of an
    // index for a list child -- the same rule a reference segment
    // follows, so `pick(d, 0)` and `$.d.0.x` agree about what `0` names.
    const name = null == key?.peg || true === key.isTyped || true === key.isPath ? undefined :
      'string' === typeof key.peg ? key.peg :
        'number' === typeof key.peg && key.isInteger ? String(key.peg) :
          undefined

    // `""` names no key: it is `sort`'s spelling of the member itself.
    if (undefined === name || '' === name) {
      return this.place(namesKind('pick', 1, key) ? makeNilErr(ctx, 'name_kind', this, key) :
        makeNilErr(ctx, 'invalid-arg', this, undefined, 'pick'))
    }

    const peg: Val[] = []
    for (const child of children) {
      const got = fieldOf(child, name)
      if (null == got) {
        return this.place(makeNilErr(ctx, 'pick_key', this, undefined, 'pick',
          { key: name }))
      }
      peg.push(foldMember(ctx.descend(String(peg.length)), got))
    }
    return this.place(new ListVal({ peg }, ctx))
  }
}


// A member a fold answers is a value read, as a reference's copy is: its
// own relative reads stay where it was read.
function foldMember(ctx: AontuContext, v: Val): Val {
  const out: any = asData(v.clone(ctx), true)
  out.reread = undefined
  return out
}


// `pick`'s rule, plus: the empty string is the member itself, which is
// how a keyless descending sort is spelled.
function projectorName(key: any): [string, boolean] {
  // Only an absent projector is the member itself: a supplied `null`,
  // written or reached through a rider or a path, is none.
  if (undefined === key) {
    return ['', true]
  }
  key = operandOf(key)
  if ('string' === typeof key.peg && true !== key.isTyped && true !== key.isPath) {
    return [key.peg, true]
  }
  if ('number' === typeof key.peg && key.isInteger) {
    return [String(key.peg), true]
  }
  return ['', false]
}


// A list member's index is the string's digits after one optional sign,
// as Go's strconv.Atoi reads them, never what Number() makes of it.
function fieldOf(child: any, name: string): Val | undefined {
  return true === child?.isMap ? child.peg[name] :
    true === child?.isList && /^[+-]?[0-9]+$/.test(name) ?
      child.peg[Number(name)] :
      undefined
}


const SORT_DIRECTIONS: Record<string, number> = { asc: 1, desc: -1 }


function directionOf(v: any): number | undefined {
  if (undefined === v) {
    return 1
  }
  const dir = operandOf(v)
  return 'string' === typeof dir.peg ? SORT_DIRECTIONS[dir.peg] : undefined
}


// Text by code point, numbers by the exact comparator, the values of a
// scalar type by its own order, nothing else.
function sortDomain(u: any): string | undefined {
  if (true !== u?.isVal || true !== u.isScalar || true === u.isNull || true === u.isPath) {
    return undefined
  }
  if (true === u.isTyped) {
    return u.kind.name
  }
  if ('string' === typeof u.peg) {
    return 'text'
  }
  return 'boolean' === typeof u.peg ? undefined : 'number'
}


type SortRow = { idx: number, val: Val, key: any }


class SortFuncVal extends FuncBaseVal {
  isSortFunc = true

  // The bag must settle before it is ordered, exactly as it must
  // before it is projected.
  staged = true
  folds = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new SortFuncVal(spec)
  }


  funcname() {
    return 'sort'
  }


  // The base drives no argument: `unify` drives all three by hand, as
  // `pick` drives its key.
  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }


  unify(peer: Val, ctx: AontuContext): Val {
    if (!this.foldReady(ctx, 3)) {
      return this.residuate(peer, ctx)
    }

    return super.unify(peer, ctx)
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const children = bagChildren(args?.[0], ctx)

    if (undefined === children) {
      return this.place(makeNilErr(ctx, 'aggregate_data', this, undefined,
        'sort'))
    }

    const [name, nameok] = projectorName(args?.[1])

    if (!nameok) {
      const key = operandOf(args[1])
      return this.place(namesKind('sort', 1, key) ? makeNilErr(ctx, 'name_kind', this, key) :
        makeNilErr(ctx, 'invalid-arg', this, undefined, 'sort'))
    }

    const dir = directionOf(args?.[2])

    if (undefined === dir) {
      return this.place(makeNilErr(ctx, 'sort_dir', this, undefined, 'sort',
        { dir: (args[2] as any).canon }))
    }

    const rows: SortRow[] = []
    let domain: string | undefined = undefined

    for (const child of children) {
      const at: any = '' === name ? child : fieldOf(child, name)

      if (null == at) {
        return this.place(makeNilErr(ctx, 'sort_key', this, undefined, 'sort',
          { key: name }))
      }

      const u = operandOf(at)
      const found = sortDomain(u)

      if (undefined === found ||
        (undefined !== domain && found !== domain)) {
        return this.place(makeNilErr(ctx, 'sort_domain', this, undefined,
          'sort', { member: u.canon }))
      }

      domain = found
      rows.push({ idx: rows.length, val: child, key: u })
    }

    // The source index breaks every tie, so the order is TOTAL and
    // neither port's sort algorithm can reorder equals.
    rows.sort((a, b) => {
      const c = 'text' === domain ?
        cmpCodePoint(a.key.peg as string, b.key.peg as string) :
        'number' === domain ? cmpNumeric(a.key, b.key) : a.key.kind.order(a.key.peg, b.key.peg)
      return 0 === c ? a.idx - b.idx : dir * c
    })

    // Under a partial order each value must be placed against the next.
    const ordered = true === rows[0]?.key.isTyped ? rows[0].key.kind.ordered : undefined
    const unplaced = undefined === ordered ? undefined :
      rows.find((r, i) => 0 < i && !ordered(rows[i - 1].key.peg, r.key.peg))
    if (undefined !== unplaced) {
      return this.place(makeNilErr(ctx, 'sort_domain', this, undefined, 'sort',
        { member: unplaced.key.canon }))
    }

    const peg: Val[] = rows.map((r, i) => foldMember(ctx.descend(String(i)), r.val))

    return this.place(new ListVal({ peg }, ctx))
  }
}


type MemberVerdict = 'text' | 'never' | 'notyet'


function memberVerdict(v: any): MemberVerdict {
  const u = operandOf(v)
  if (undefined !== plusText(u)) {
    return 'text'
  }
  if (true === u?.isMap || true === u?.isList || true === u?.isNull) {
    return 'never'
  }
  return 'notyet'
}


function sepVerdict(v: any): MemberVerdict {
  const u = operandOf(v)
  if (u?.isVal && u.isScalar) {
    return 'string' === typeof u.peg ? 'text' : 'never'
  }
  if (true === u?.isMap || true === u?.isList || true === u?.isNull) {
    return 'never'
  }
  return 'notyet'
}


class JoinFuncVal extends FuncBaseVal {
  isJoinFunc = true

  // The bag must settle before it is folded, exactly as it must before
  // it is summed or projected.
  staged = true
  folds = true

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  make(_ctx: AontuContext, spec: ValSpec): Val {
    return new JoinFuncVal(spec)
  }


  funcname() {
    return 'join'
  }


  // The base does not drive: `unify` drives by hand, because a staged
  // func must advance what it is waiting on every pass rather than only
  // on the pass it fires.
  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }


  unify(peer: Val, ctx: AontuContext): Val {
    if (!this.foldReady(ctx, 2)) {
      return this.residuate(peer, ctx)
    }

    return super.unify(peer, ctx)
  }


  deferResolve(ctx: AontuContext, args?: Val[]): boolean {
    const children = bagChildren(args?.[0], ctx)
    if (undefined === children) {
      // Not a bag at all: let `resolve` say so rather than waiting for
      // a settling that has already happened.
      return false
    }
    const sep = args?.[1]
    if (undefined !== sep && 'notyet' === sepVerdict(sep)) {
      return true
    }
    return children.some((c) => 'notyet' === memberVerdict(c))
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const children = bagChildren(args?.[0], ctx)

    if (undefined === children) {
      return this.place(makeNilErr(ctx, 'aggregate_data', this, undefined,
        'join'))
    }

    let sep = ''
    if (1 < args.length) {
      const text = textOf(args[1])
      if (undefined === text) {
        return this.place(makeNilErr(ctx, 'invalid-arg', this, undefined, 'join'))
      }
      sep = text
    }

    const parts: string[] = []
    for (const child of children) {
      const u: any = operandOf(child)
      const text = plusText(u)
      if (undefined === text) {
        return this.place(makeNilErr(ctx, 'join_member', this, undefined,
          'join', { member: String(u?.canon) }))
      }
      parts.push(text)
    }

    return this.place(new StringVal({ peg: parts.join(sep) }))
  }
}


class SumFuncVal extends AggFuncVal {
  constructor(spec: ValSpec, ctx?: AontuContext) { super(spec, ctx, 'sum') }
}

class LeastFuncVal extends AggFuncVal {
  constructor(spec: ValSpec, ctx?: AontuContext) { super(spec, ctx, 'least') }
}

class GreatestFuncVal extends AggFuncVal {
  constructor(spec: ValSpec, ctx?: AontuContext) {
    super(spec, ctx, 'greatest')
  }
} /* node:coverage ignore next 11 */


export {
  AggFuncVal,
  JoinFuncVal,
  PickFuncVal,
  SortFuncVal,
  SumFuncVal,
  LeastFuncVal,
  GreatestFuncVal,
}
