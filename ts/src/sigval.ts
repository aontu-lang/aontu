/* Copyright (c) 2026 Richard Rodger, MIT License */


import type { Val } from './type'

import { AontuContext } from './ctx'
import { Site } from './site'
import { walkVals } from './walk'

import { funcSig, sigHooks } from './sig'
import type { FuncSig } from './sig'

import { trialMeet } from './val/admission'
import { genPlain } from './val/genwrite'
import { kindSubsumes } from './val/ScalarKindVal'
import { top } from './val/top'


type SigArm = {
  kind: 'top' | 'scalar' | 'map' | 'list' | 'constraint' | 'other'
  val: Val
}

// The value an argument slot declares, by its choices.
type SigDecl = {
  text: string
  val: Val
  arms: SigArm[]
  top: boolean
  scalarOnly: boolean
}


const decls = new Map<string, SigDecl>()

// A string is taken whole, so no call is read in it.
const CALL = /"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|([a-z][a-z0-9]*) *\(/g

const HOLDS = 'holds what a declaration can\'t'


function refuse(text: string, why: string): Error {
  return new Error('signature: a declared value ' + why + ': ' + text)
}


// One value text produced, once, when it is asked for.
function sigValue(text: string): SigDecl {
  let decl = decls.get(text)
  if (undefined === decl) {
    decl = produce(text)
    decls.set(text, decl)
  }
  return decl
}


function produce(text: string): SigDecl {
  if (sigAsks(text, text, new Set())) {
    throw refuse(text, 'asks for itself')
  }
  let val: any = (sigHooks.parse as any)(text)
  if (undefined === val || 0 < val.err.length) {
    throw refuse(text, 'does not parse')
  }
  if (!declarable(val)) {
    throw refuse(text, HOLDS)
  }
  walkVals(val, (v: any) => {
    v.site = new Site()
    return true
  }, new Set())

  const ctx = new AontuContext({ err: [] })
  val = trialMeet(ctx, val, top())
  if (!val.done || true === val.isNil || 0 < ctx.err.length) {
    throw refuse(text, 'does not settle')
  }

  const arms = (true === val.isDisjunct ? val.peg : [val]).map((arm: Val) => {
    const kind = sigArmKind(arm)
    if (undefined === kind) {
      throw refuse(text, HOLDS)
    }
    return { kind, val: arm }
  })
  return {
    text,
    val,
    arms,
    top: arms.some((arm: SigArm) => 'top' === arm.kind),
    scalarOnly: arms.every((arm: SigArm) => sigScalarOnly(arm.val)),
  }
}


// Whether producing `from` would ask for `text`, through the slots of
// the functions it calls.
function sigAsks(from: string, text: string, seen: Set<string>): boolean {
  return [...from.matchAll(CALL)].some((call) =>
    sigTexts(funcSig[call[1]]).some((slot) => text === slot ||
      (!seen.has(slot) && sigAsks(slot, text, seen.add(slot)))))
}


function sigTexts(sig?: FuncSig): string[] {
  return (sig?.args ?? []).flatMap((a) => (a.group ?? [a]).map((g) => g.type))
}


// Read as parsed, since a call settles to its answer.
function declarable(val: any): boolean {
  let fits = true
  walkVals(val, (v: any) => {
    fits &&= true === v.isTop || true === v.isScalar || true === v.isScalarKind ||
      true === v.isMapKind || true === v.isListKind || true === v.isConstraintKind ||
      true === v.isEmptyConstraint || true === v.isList || true === v.isJunction ||
      (true === v.isConstraint && undefined === v.invalid) ||
      (true === v.isMap && 0 === v.aliasKeys.length)
    return fits
  }, new Set())
  return fits
}


// The kind of a settled arm, or undefined where no slot may declare it.
function sigArmKind(val: any): SigArm['kind'] | undefined {
  return true === val.isTop ? 'top' : true === val.isScalarKind ? 'scalar' :
    true === val.isMapKind ? 'map' : true === val.isListKind ? 'list' :
      true === val.isConstraintKind && undefined === val.held ? 'constraint' :
        sigScalarOnly(val) ? 'other' : undefined
}


function sigScalarOnly(val: any): boolean {
  return true === val.isScalarKind || true === val.isScalar || true === val.isEmptyConstraint ||
    (true === val.isConstraint && undefined !== val.domain) ||
    (true === val.isConjunct && val.peg.some(sigScalarOnly) && !val.peg.some((v: any) =>
      true === v.isMap || true === v.isList || true === v.isMapKind || true === v.isListKind))
}


// The declared value of slot `i` of a builtin. A slot at or past a rest
// argument has the rest's, a group's by position.
function sigDecl(fn: string, i: number): SigDecl | undefined {
  const args = funcSig[fn]?.args ?? []
  const rest = args.findIndex((a) => true === a.rest)
  const at = -1 < rest && rest < i ? rest : i
  const group = args[at]?.group
  const type = undefined === group ? args[at]?.type : group[(i - at) % group.length].type
  return undefined === type ? undefined : sigValue(type)
}


// Whether the argument of slot `i` is a value that unifies with the one
// the slot declares.
function sigFits(fn: string, i: number, arg: Val): boolean {
  const decl = sigDecl(fn, i)
  return undefined !== decl && declFits(decl, arg)
}


// A scalar is tried against the whole value, not arm by arm: a choice
// left open between different results is refused.
function declFits(decl: SigDecl, arg: any): boolean {
  if (decl.top || (true !== arg?.isScalar && true !== arg?.isMap && true !== arg?.isList)) {
    return decl.top
  }
  return true === arg.isScalar && decl.arms.some((arm) => 'other' === arm.kind) ?
    sigTrial(decl.val, arg) : decl.arms.some((arm) => armFits(arm, arg))
}


// A bare kind is answered by comparing kinds, which costs far less than
// a trial. No settled value meets the bare kind `constraint`.
function armFits(arm: SigArm, arg: any): boolean {
  return 'map' === arm.kind ? true === arg.isMap :
    'list' === arm.kind ? true === arg.isList :
      'scalar' === arm.kind && true === arg.isScalar && kindFits(arm.val, arg)
}


function kindFits(kind: any, arg: any): boolean {
  return kindSubsumes(kind.peg, arg.superior().peg) &&
    ('' !== arg.peg || true === kind.emptyOk || String !== kind.peg)
}


// The document `value & arg`, in a context of its own. Generation is the
// judge: only there are `string & ""` and a path's spelling refused.
function sigTrial(value: Val, arg: Val): boolean {
  const ctx = new AontuContext({ err: [] })
  const out = genPlain(trialMeet(ctx, value.clone(ctx, { dup: true }), arg), ctx)
  return undefined !== out && 0 === ctx.err.length
} /* node:coverage ignore next 16 */


export type {
  SigArm,
  SigDecl,
}


export {
  declFits,
  sigDecl,
  sigFits,
  sigHooks,
  sigTrial,
  sigValue,
}
