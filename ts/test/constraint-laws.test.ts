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
  return (new Aontu().unify('x: ' + src) as any).peg.x.invalid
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
        Assert.strictEqual(why(off), 'invalid-arg', off)
        Assert.strictEqual(why(on), undefined, on)
      })
    }
    for (const src of ['mulof(0)', 'mulof(-1)', 'mulof("a")', 'neq(1, "a")', 'neq(1, true)',
      'min(true)', 're(1)', 'must(1, 2)', 'unique(1)', 'format(1)']) {
      Assert.strictEqual(why(src), 'invalid-arg', src)
    }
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
        Assert.throws(() => G(off), /constraint/, off)
        Assert.deepStrictEqual(G(on), want)
      })
    }

    // A count that waits on its branches is read where a schema is exported.
    const waits = '%d_r = { n?: number }\na?: [&: nof(max(1), string, %d_r)]'
    const items = () => Object.keys((jsonSchema(waits).schema as any).properties.a.items)
    Assert.deepStrictEqual(items(), [])
    redeclare(counts[1][0], () => Assert.deepStrictEqual(items(), ['oneOf']))

    Assert.strictEqual(G('len(0) & ""'), '')
    for (const two of ['2.0', '0d2', 'min(2)']) {
      Assert.strictEqual(G('len(' + two + ') & "ab"'), 'ab')
    }
    for (const [src, code] of [['len(-1)', 'constraint'], ['len(2.5)', 'constraint'],
      ['nof(-1, 1)', 'constraint'], ['contains(1, -1)', 'constraint'], ['len("a")', 'invalid-arg'],
      ['len(string)', 'invalid-arg'], ['nof("a", 1)', 'invalid-arg'],
      ['contains(1, "a")', 'invalid-arg']]) {
      Assert.strictEqual(why(src), code, src)
    }
  })

})
