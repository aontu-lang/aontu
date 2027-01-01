/* Copyright (c) 2025 Richard Rodger, MIT License */


import { describe, test } from 'node:test'
import Assert from 'node:assert'
import Fs from 'node:fs'
import Path from 'node:path'

import { Aontu } from '../dist/aontu'
import { jsonSchema } from '../dist/jsonschema'

import { redeclare } from './redeclare'


const ATOMS = Fs
  .readFileSync(
    Path.join(__dirname, '..', '..', 'test', 'spec', 'files',
      'constraint-atoms.txt'), 'utf8')
  .split('\n')
  .map((line) => line.trim())
  .filter((line) => '' !== line && !line.startsWith('#'))

// Associativity is cubic, so it runs over a representative prefix.
const TRIPLE_ATOMS = ATOMS.slice(0, 8)


function obs(src: string): string {
  try {
    return new Aontu().unify(src).canon
  }
  catch (e: any) {
    const errs = 'function' === typeof e?.errs ? e.errs() : []
    return 'ERR:' + (errs[0]?.why ?? 'unknown')
  }
}


// Why a call refuses its own arguments, if it does.
function why(src: string): string | undefined {
  try {
    return (new Aontu().unify('x: ' + src) as any).peg.x.invalid
  }
  catch (e: any) {
    return e.errs()[0].why
  }
}


describe('constraint-laws', () => {

  // a & b == b & a
  test('commutativity', () => {
    for (const a of ATOMS) {
      for (const b of ATOMS) {
        Assert.strictEqual(
          obs(`x: ${a} & ${b}`),
          obs(`x: ${b} & ${a}`),
          `commutativity: ${a} & ${b}`)
      }
    }
  })


  // a & a == a
  test('idempotence', () => {
    for (const a of ATOMS) {
      Assert.strictEqual(
        obs(`x: ${a} & ${a}`),
        obs(`x: ${a}`),
        `idempotence: ${a}`)
    }
  })


  // (a & b) & c == a & (b & c)
  test('associativity', () => {
    for (const a of TRIPLE_ATOMS) {
      for (const b of TRIPLE_ATOMS) {
        for (const c of TRIPLE_ATOMS) {
          Assert.strictEqual(
            obs(`x: (${a} & ${b}) & ${c}`),
            obs(`x: ${a} & (${b} & ${c})`),
            `associativity: (${a} & ${b}) & ${c}`)
        }
      }
    }
  })


  // Normalisation converges: re-canonning a residual is a fixpoint, so
  // a constraint's canonical text is stable under round-trip (the
  // property test/spec runners assert for every canon row).
  test('normalisation-convergence', () => {
    for (const a of ATOMS) {
      for (const b of ATOMS) {
        const c1 = obs(`x: ${a} & ${b}`)
        if (c1.startsWith('ERR:')) {
          continue
        }
        Assert.strictEqual(obs(c1), c1, `convergence: ${a} & ${b}`)
      }
    }
  })


  // Each value slot of an atom takes what its declaration takes.
  test('an-atom-reads-its-slot-by-declaration', () => {
    const cases: [string, string, string][] = [
      ['unique(projector k?: string & re("z")) : constraint', 'unique("a")', 'unique("z")'],
      ['must(trial c: any, text msg: string & re("z")) : constraint', 'must(1, "a")', 'must(1, "z")'],
      ['re(text p: string & neq("a")) : constraint', 're("a")', 're("z")'],
      ['format(text g: string & re("time")) : constraint', 'format("date")', 'format("time")'],
      ['min(n: integer) : constraint', 'min("a")', 'min(1)'],
      ['max(n: integer) : constraint', 'max(1.5)', 'max(1)'],
      ['above(n: integer) : constraint', 'above(1.5)', 'above(1)'],
      ['below(n: integer) : constraint', 'below(1.5)', 'below(1)'],
      ['neq(...vals: integer) : constraint', 'neq(1, 1.5)', 'neq(1, 2)'],
      ['mulof(n: number & above(2)) : constraint', 'mulof(2)', 'mulof(3)'],
    ]
    for (const [line, off, on] of cases) {
      Assert.strictEqual(why(off), undefined, off)
      redeclare(line, () => {
        Assert.strictEqual(why(off), 'func_arg', off)
        Assert.strictEqual(why(on), undefined, on)
      })
    }
    for (const src of ['mulof(0)', 'mulof(-1)', 'mulof("a")', 'neq(1, true)', 'neq([[1]])',
      'min(true)', 'max(nil)', 're(1)', 'must(1, 2)', 'unique(1)', 'format(1)', 'rest(1, 2)']) {
      Assert.strictEqual(why(src), 'func_arg', src)
    }
    Assert.strictEqual(why('neq(1, "a")'), 'invalid-arg')
    for (const src of ['unique(string)', 'format(date)']) {
      Assert.strictEqual(why(src), 'name_kind', src)
    }
  })


  // A count is the meet of its argument and what its slot declares.
  test('a-count-starts-from-its-declaration', () => {
    const G = (src: string) => new Aontu().generate('x: ' + src).x
    const counts: [string, string, string, any][] = [
      ['len(n: integer & min(1)) : constraint', 'len(0) & ""', 'len(min(2)) & "abc"', 'abc'],
      ['nof(n: integer & min(1), ...c: (trial any)) : constraint',
        'nof(0, integer) & "a"', 'nof(1, integer) & 2', 2],
      ['contains(trial c: any, n?: integer & min(1)) : constraint',
        'contains(1, 0) & [2]', 'contains(1) & [1, 2]', [1, 2]],
    ]
    for (const [line, off, on, want] of counts) {
      Assert.doesNotThrow(() => G(off), off)
      Assert.deepStrictEqual(G(on), want)
      redeclare(line, () => {
        Assert.throws(() => G(off), /aontu\/(func_arg|constraint)\]/, off)
        Assert.deepStrictEqual(G(on), want)
      })
    }

    // A count that waits on its branches is read where a schema is exported.
    const waits = '%d_r = { n?: number }\na?: [&: nof(max(1), string, %d_r)]'
    const items = () => Object.keys((jsonSchema(waits).schema as any).properties.a.items)
    Assert.deepStrictEqual(items(), [])
    redeclare(counts[1][0], () => Assert.deepStrictEqual(items(), ['oneOf']))

    Assert.strictEqual(G('len(0) & ""'), '')
    for (const two of ['2', '*2', 'min(2)', 'number', 'min(2.0) & max(2.0)']) {
      Assert.strictEqual(G('len(' + two + ') & "ab"'), 'ab')
    }
    for (const arg of ['-1', '2.5', '2.0', '0d2', '"a"', 'nil', 'any', '1|2', 'string', 'float',
      'max(-1)', 'len(2)', 'min(1) & must(2, "m")', 'min(5) & max(3)']) {
      for (const src of ['len(' + arg + ')', 'nof(' + arg + ', 1)', 'contains(1, ' + arg + ')']) {
        Assert.match(why(src) as string, /^(func_arg|constraint|literal_nil)$/, src)
      }
    }
    for (const src of ['len(-1)', 'nof(2.0, 1)', 'contains(1, "a")', 'len(any)']) {
      Assert.strictEqual(why(src), 'func_arg', src)
    }
  })


  // A refused check reads as its call as written, and re-reads as it.
  test('a-refused-check-prints-its-call', () => {
    const C = (src: string) => new Aontu().unify('x: {&: ' + src + '}').canon
    for (const src of ['len(-1)', 'nof(2.0,1,2)', 'neq(1,true)', 'neq([[1]])', 'neq(*[1,true])',
      'rest(1,2)', 'nof(min(2.0)&max(2.0),1,2)']) {
      const canon = C(src)
      Assert.strictEqual(new Aontu().unify(canon).canon, canon, src)
      Assert.doesNotMatch(canon, /constraint\(\)/)
    }
    Assert.strictEqual(C('len(-1)'), '{"x":{&:len(-1)}}')
    Assert.strictEqual(obs('x: nof(min(2.0)&max(2.0),1,2)'), '{"x":nof(min(2.0)&max(2.0),1,2)}')
    Assert.strictEqual(obs('x: nof(min(3)&max(3)&mulof(2),1,1,1)'),
      '{"x":nof(min(3)&max(3)&mulof(2),1,1,1)}')
  })


  // A waiting nof whose count is no count admits nothing in an export.
  test('a-waiting-count-that-fits-nothing-exports-false', () => {
    const x = (n: string) => (jsonSchema('x: {&: {n: integer, x: nof(' + n + ', .n)}}')
      .schema as any).properties.x.additionalProperties.properties.x
    Assert.deepStrictEqual(x('-1'), { allOf: [false] })
    Assert.deepStrictEqual(x('"a"'), { allOf: [false] })
    Assert.deepStrictEqual(x('string'), {})
  })


  // A reference written before a refused check waits for it, as for a call.
  test('a-refused-check-is-reported-where-it-is-written', () => {
    for (const read of ['$.a', 'move($.a)', 'copy($.a)', '$.a & 5', '$.a|1']) {
      for (const call of ['len(-1)', 'nof(-1, 1)', 'parse(5)', 'range(-2)']) {
        const src = 'x: ' + read + '\na: ' + call
        try {
          new Aontu().generate(src)
          Assert.fail(src)
        }
        catch (e: any) {
          Assert.deepStrictEqual(e.errs().map((n: any) => [n.why, n.path.join('.')]),
            [['func_arg', 'a']], src)
        }
      }
    }
  })


  // An absent argument is asked for before its slot is, and a check that is
  // no value of its own refuses whatever it meets.
  test('a-check-refused-by-a-narrower-rule', () => {
    for (const src of ['{} & len(maybe($.zz))', '1 & min(maybe($.zz))', '{} & rest(any, maybe($.zz))',
      'min(1) & neq(1, "a")']) {
      Assert.match(obs('x: ' + src), /^ERR:invalid-arg/, src)
    }
  })


  // A kind waits for data; a value beside it that is no argument does not.
  test('a-check-waits-over-a-kind-and-not-over-a-value', () => {
    for (const [src, canon] of [['min($.a)', 'min($.a)'], ['neq($.a, 1)', 'neq($.a,1)']]) {
      Assert.strictEqual(obs('a: integer, x: ' + src), '{"a":integer,"x":' + canon + '}')
    }
    for (const src of ['neq($.a, true)', 'neq($.a, nil)', 'integer & min($.a)', 're($.a)']) {
      Assert.match(obs('a: integer, x: ' + src), /^ERR:/, src)
    }
    Assert.strictEqual(obs('g: string, x: parse($.g)'), '{"g":string,"x":parse(string)}')
    Assert.match(obs('x: parse(string)'), /^ERR:func_arg$/)
    Assert.match(obs('g: 5, x: parse($.g)'), /^ERR:func_arg$/)
  })

})
