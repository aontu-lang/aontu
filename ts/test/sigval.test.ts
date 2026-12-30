/* Copyright (c) 2026 Richard Rodger, MIT License */


import * as Fs from 'node:fs'
import * as Path from 'node:path'

import { test, describe } from 'node:test'

import { expect } from './expect'

import '../dist/aontu'
import { AontuContext } from '../dist/ctx'
import { Unify } from '../dist/unify'
import { Site } from '../dist/site'
import { funcSig, parseSigLine } from '../dist/sig'
import {
  declFits, sigDecl, sigFits, sigHooks, sigTrial, sigValue,
} from '../dist/sigval'


const FILES = Path.join(__dirname, '..', '..', 'test', 'spec', 'files')


function fixture(name: string): string[][] {
  const lines = Fs.readFileSync(Path.join(FILES, name), 'utf8').split(/\r?\n/)
    .filter((line) => '' !== line && !line.startsWith('#'))
  expect(0 < lines.length).equal(true)
  return lines.map((line) => line.split('\t'))
}


function member(src: string): { ctx: any, val: any } {
  const ctx: any = new AontuContext({ err: [], collect: true })
  return { ctx, val: (new Unify('x: ' + src, undefined, ctx).res as any).peg.x }
}


function settled(src: string): { ctx: any, val: any } {
  const { ctx, val } = member(src)
  if (0 < ctx.err.length || true !== val.done) {
    throw new Error('not a value: ' + src)
  }
  return { ctx, val }
}


function tableValues(): string[] {
  const texts = new Set<string>()
  for (const name of Object.keys(funcSig)) {
    for (const a of funcSig[name].args) {
      for (const g of a.group ?? [a]) {
        texts.add(g.type)
      }
    }
  }
  return [...texts]
}


// The bare words of a value the language reads as strings, as it does a
// misspelt kind. A call's name and a key are no words here.
function strayWords(text: string): string[] {
  const bare = text.replace(/"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'/g, '""')
  return (bare.match(/[A-Za-z_]\w*\b(?!\s*\(|\??:)/g) ?? [])
    .filter((word) => true === (sigHooks.parse as any)(word).isString)
}


function refusal(text: string): string {
  try {
    sigValue(text)
  }
  catch (err: any) {
    return String(err.message)
  }
  return ''
}


describe('sigval', () => {

  test('every-declared-value-is-the-one-the-fixture-holds', () => {
    const canons = new Map(fixture('signature-values.txt') as [string, string][])
    const texts = tableValues()
    expect(0 < texts.length).equal(true)
    expect([...canons.keys()].sort()).equal([...texts].sort())
    for (const text of texts) {
      const decl = sigValue(text)
      expect(text + '\t' + decl.val.canon).equal(text + '\t' + canons.get(text))
      expect(decl.text).equal(text)
      expect(strayWords(text)).equal([])
    }
  })


  test('a-misspelt-kind-is-seen', () => {
    expect(strayWords('integer | strnig')).equal(['strnig'])
    expect(strayWords('string & len(intger)')).equal(['intger'])
    expect(strayWords('"asc" | \'desc\' | re("a") | null | true')).equal([])
  })


  test('every-verdict-is-the-one-the-fixture-holds', () => {
    const args = new Map<string, any>()
    const wrong: string[] = []
    for (const [text, src, want] of fixture('signature-trials.txt')) {
      const arg = args.get(src) ?? member(src).val
      args.set(src, arg)
      const got = declFits(sigValue(text), arg) ? 'fits' : 'refused'
      if (got !== want) {
        wrong.push([text, src, got].join('\t'))
      }
    }
    expect(wrong).equal([])
  })


  test('the-comparison-answers-as-the-unification-does', () => {
    const args = [...new Set(fixture('signature-trials.txt').map((row) => row[1]))]
      .map((src) => ({ src, val: member(src).val })).filter(({ val }) => true === val.isScalar)
    const wrong: string[] = []
    const verdicts = new Set<boolean>()
    for (const text of tableValues()) {
      const decl = sigValue(text)
      for (const arm of decl.arms.filter((a) => 'scalar' === a.kind)) {
        for (const { src, val } of args) {
          const got = declFits({ ...decl, arms: [arm], top: false }, val)
          verdicts.add(got)
          if (got !== sigTrial(arm.val, val)) {
            wrong.push(arm.val.canon + ' against ' + src)
          }
        }
      }
    }
    expect(verdicts.size).equal(2)
    expect(wrong).equal([])
  })


  test('a-declared-value-is-split-by-its-choices', () => {
    const cases: [string, string[], boolean, boolean][] = [
      ['any', ['top'], true, false],
      ['any|string', ['top', 'scalar'], true, false],
      ['string & empty()', ['scalar'], false, true],
      ['path', ['scalar'], false, true],
      ['number|semver', ['scalar', 'scalar'], false, true],
      ['map|list', ['map', 'list'], false, false],
      ['string|map', ['scalar', 'map'], false, false],
      ['number|constraint', ['scalar', 'constraint'], false, false],
      ['integer & min(0)', ['other'], false, true],
      ['(integer|biginteger) & min(0)', ['other', 'other'], false, true],
      ['"asc" | "desc"', ['other', 'other'], false, true],
      ['empty()', ['other'], false, true],
      ['constraint', ['constraint'], false, false],
      ['string & len(2)', ['other'], false, true],
      ['boolean & must(true, "m")', ['other'], false, true],
      ['1 | null | (map | "a")', ['other', 'other', 'map', 'other'], false, false],
    ]
    for (const [text, kinds, top, scalarOnly] of cases) {
      const decl = sigValue(text)
      expect([text, decl.arms.map((a) => a.kind), decl.top, decl.scalarOnly])
        .equal([text, kinds, top, scalarOnly])
      expect(sigValue(text) === decl).equal(true)
    }
  })


  test('a-declared-value-has-no-site', () => {
    const sites = (root: any): any[] => {
      const out: any[] = []
      const seen = new Set<any>()
      const visit = (v: any): void => {
        if (null == v || 'object' !== typeof v || seen.has(v)) {
          return
        }
        seen.add(v)
        if (v instanceof Site) {
          out.push(v)
        }
        ;[...(v instanceof Map ? [...v.entries()].flat() : []), ...Object.values(v)].forEach(visit)
      }
      visit(root)
      return out
    }
    for (const text of ['integer & min(0)', '"asc" | "desc"', 'string & len(integer & max(3))',
      'boolean & must({a: true}, "m")', 'number & neq(1) & neq(2)']) {
      const found = sites(sigValue(text).val)
      expect(0 < found.length).equal(true)
      for (const s of found) {
        expect([s.row, s.col, s.len, s.src, s.url]).equal([-1, -1, -1, '', ''])
      }
    }
  })


  test('only-a-value-fits', () => {
    const open = ['string', 'any', 'min(1)', '1 | 2', '*1 | integer', 'constraint', 'map']
      .map((src) => settled(src).val)
    for (const arg of [undefined, null, (sigHooks.parse as any)('nil'), ...open]) {
      for (const text of ['number|constraint', 'map|list', 'integer & min(0)']) {
        expect([arg?.canon, text, declFits(sigValue(text), arg)]).equal([arg?.canon, text, false])
      }
      expect(declFits(sigValue('any'), arg)).equal(true)
    }
    expect(declFits(sigValue('map'), settled('{a: string}').val)).equal(true)
    expect(declFits(sigValue('list'), settled('[&: number]').val)).equal(true)
  })


  // A trial of these would read a path from a root it has not got.
  test('a-bag-is-never-tried', () => {
    for (const src of ['{a: 1, &: $.b}', '[1, &: $.b]', '{}', '[]']) {
      const arg = (sigHooks.parse as any)(src)
      for (const text of ['integer & min(0)', '"asc" | 1', 'empty()', 'boolean & must(true, "m")',
        'constraint']) {
        expect([src, text, declFits(sigValue(text), arg)]).equal([src, text, false])
      }
    }
  })


  test('a-trial-is-judged-by-generation', () => {
    const cases: [string, string, boolean][] = [
      ['path & re("^z")', 'path($.a)', false],
      ['path & re("a$")', 'path($.a)', true],
      ['integer & must(min(3), "m")', '2', false],
      ['integer & must(min(3), "m")', '4', true],
      ['boolean & must(true, "m")', 'false', false],
      ['boolean & must(true, "m")', 'true', true],
      ['null | false', 'null', true],
      ['integer & min(0)', '1 & gen({as: "string"})', true],
      ['string & empty() & max("m")', '"" & string & empty() & gen({empty: "omit"})', true],
      ['integer & min(0)', 'hide(1)', true],
      ['format("date") | re("a")', 'path($.a)', false],
      ['format("date") | neq("a")', 'path($.a)', false],
      ['path | neq(1) | format("date")', 'path($.a)', false],
    ]
    for (const [text, src, want] of cases) {
      expect([text, src, declFits(sigValue(text), settled(src).val)]).equal([text, src, want])
    }
  })


  test('a-slot-has-the-value-its-signature-declares', () => {
    const text = (fn: string, i: number) => sigDecl(fn, i)?.text
    const { lower, neq, match, nof } = funcSig
    expect([0, 1, 2, 3].map((i) => text('lower', i)))
      .equal([...lower.args.map((a) => a.type), undefined])
    expect([0, 1, 7].map((i) => text('neq', i))).equal(Array(3).fill(neq.args[0].type))
    const pair = (match.args[1].group as any[]).map((g) => g.type)
    expect([0, 1, 2, 3, 4].map((i) => text('match', i)))
      .equal([match.args[0].type, ...pair, ...pair])
    expect(text('nof', 0)).equal(nof.args[0].type)
    expect(text('nof', 5)).equal((nof.args[1].group as any[])[0].type)
    expect(text('empty', 0)).equal(undefined)
    expect(text('nosuch', 0)).equal(undefined)

    expect(sigFits('range', 0, settled('3').val)).equal(true)
    expect(sigFits('range', 0, settled('"3"').val)).equal(false)
    expect(sigFits('at', 4, settled('"k"').val)).equal(true)
    expect(sigFits('at', 4, settled('1.5').val)).equal(false)
    expect(sigFits('empty', 0, settled('1').val)).equal(false)
  })


  test('a-trial-touches-neither-the-document-nor-the-argument', () => {
    const texts = ['integer & min(9)', 'string & re("a") | map', 'path & re("a")',
      'boolean & must(true, "m") | list', 'string']
    for (const src of ['{a: 1}', 'close({a: 1, c: 2})', '{&: number, a: 1}', '[1, 2]', '""', '3',
      '{a: 1} & gen({})', 'meta("a", {doc: "x"})']) {
      const { ctx, val } = settled(src)
      const state = () => JSON.stringify([
        ctx.err.length, ctx._depth.n, ctx._depth.spent, ctx._depth.cycles, ctx.seen, [...ctx._keyed],
        [...ctx._undecided], ctx._read.length, ctx._trials.n, ctx._trialMode, ctx.explain,
        undefined === ctx.prov, val.canon, val.inspect(), Object.keys(val.peg ?? {}),
        val.spread?.cj?.inspect(), val.meta?.doc?.length, val.genopts,
      ])
      const before = state()
      for (const text of texts) {
        const canon = sigValue(text).val.canon
        declFits(sigValue(text), val)
        expect(sigValue(text).val.canon).equal(canon)
      }
      expect(state()).equal(before)
    }
  })


  test('a-text-that-declares-no-value-is-refused', () => {
    const refused: Record<string, string[]> = {
      'does not parse': ['', ' ', 'min(', '"a', '& 1', '@"x"', '@"aontu:gen"', '#x'],
      'holds what a declaration can\'t': ['nil', 'minn(0)', 'min()', 'min(0, 1)', 'integer & minn(0)',
        '$.a', '.a', '{a: .b}', 'min($.a)', 'integer & min($.a)', 'integer & must($.a, "m")',
        'integer & must(maybe($.a), "m")', '%a', '{%a: 1, b: 1}', '$x', '_', '*1 | integer', 'len(*3)',
        'upper("a")', 'semver("1.2.3")', 'path($.a)', '1 + 1', 'type(1)', 'close({a: 1})', 'acyclic()',
        'relate()', 'min(string)', 'format("nosuch")', '{&: $.a}', '[any, nil]', 'string string',
        '{a: integer}', '{}', '[integer]', '[&: integer]', 'string | {a: integer}', 'any | [1]',
        'list & len(min(2))', '(map|list) & unique()', 'len(1)', 'unique()', 'must(1, "m")',
        'constraint & min(1)', 'constraint & min($.a)'],
      'does not settle': ['1 & 2', 'integer & "a"', 'integer & max(1) & min(2)', 'semver & min("1.0.0")',
        'integer & unique()'],
    }
    for (const why of Object.keys(refused)) {
      for (const text of refused[why]) {
        const want = 'signature: a declared value ' + why + ': ' + text
        expect(refusal(text)).equal(want)
        expect(refusal(text)).equal(want)
      }
    }
  })


  test('a-declared-value-that-asks-for-itself-is-refused', () => {
    const lines = [
      'selfone(n: integer & selfone(0)) : any',
      'selftwo(s: string, ...n: (trial any, selfthree("a"))) : any',
      'selfthree(n: map | selftwo(1)) : any',
    ]
    const sigs = lines.map(parseSigLine)
    try {
      sigs.forEach((sig) => funcSig[sig.name] = sig)
      for (const text of ['integer & selfone(0)', 'selfthree("a")', 'map | selftwo(1)']) {
        expect(refusal(text)).equal('signature: a declared value asks for itself: ' + text)
      }
      expect(refusal('selfone(0)'))
        .equal('signature: a declared value holds what a declaration can\'t: selfone(0)')
      expect(refusal('"integer & selfone(0)"')).equal('')
    }
    finally {
      sigs.forEach((sig) => delete funcSig[sig.name])
    }
  })

})
