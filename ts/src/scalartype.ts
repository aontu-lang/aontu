/* Copyright (c) 2026 Richard Rodger, MIT License */

// The types made by the convention of `path()`, one entry of
// SCALAR_TYPES each. Twin of go/scalartype.go.


import type { Grammar } from './formatgrammar'
import { formatOf, grammarWhy } from './formatgrammar'
import { cmpDigits } from './val/numcmp'


type ScalarType = {
  name: string
  grammar: string
  canon: (text: string) => string
  order: (a: string, b: string) => number
}


const DIGITS = /^[0-9]+$/

// An identifier of digits is numeric, and below any other.
function cmpIdent(a: string, b: string): number {
  const an = DIGITS.test(a)
  const bn = DIGITS.test(b)
  return an && bn ? cmpDigits(a, b) : an ? -1 : bn ? 1 : a < b ? -1 : a > b ? 1 : 0
}


// The build is no part of precedence.
function semverParts(s: string): [string[], string[] | undefined] {
  const plus = s.indexOf('+')
  const v = -1 === plus ? s : s.slice(0, plus)
  const dash = v.indexOf('-')
  return -1 === dash ? [v.split('.'), undefined] :
    [v.slice(0, dash).split('.'), v.slice(dash + 1).split('.')]
}


// Precedence, by section 11 of semver.org 2.0.0.
function semverOrder(a: string, b: string): number {
  const [ac, ap] = semverParts(a)
  const [bc, bp] = semverParts(b)
  for (let i = 0; i < 3; i++) {
    const c = cmpDigits(ac[i], bc[i])
    if (0 !== c) {
      return Math.sign(c)
    }
  }
  if (undefined === ap || undefined === bp) {
    return undefined === ap ? (undefined === bp ? 0 : 1) : -1
  }
  for (let i = 0; i < ap.length && i < bp.length; i++) {
    const c = cmpIdent(ap[i], bp[i])
    if (0 !== c) {
      return Math.sign(c)
    }
  }
  return ap.length === bp.length ? 0 : ap.length < bp.length ? -1 : 1
}


const SEMVER: ScalarType = {
  name: 'semver',
  grammar: 'semver',
  canon: (text: string) => text,
  order: semverOrder,
}


const SCALAR_TYPES: ScalarType[] = [SEMVER]


const grammars = new Map<ScalarType, Grammar[]>()


// The type of a kind marker, or of a type's name.
function scalarType(marker: any): ScalarType | undefined {
  return SCALAR_TYPES.find((t) => marker === t || marker === t.name)
}


// The canonical text of the value, or why there is none.
function readScalar(t: ScalarType, text: string): [string, undefined] | [undefined, string] {
  let gs = grammars.get(t)
  if (undefined === gs) {
    gs = formatOf(t.grammar)[0]?.gs as Grammar[]
    grammars.set(t, gs)
  }
  const why = grammarWhy(gs, text)
  return undefined === why ? [t.canon(text), undefined] : [undefined, why]
} /* node:coverage ignore next 9 */


export type { ScalarType }

export {
  SCALAR_TYPES,
  readScalar,
  scalarType,
}
