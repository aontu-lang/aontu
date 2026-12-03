/* Copyright (c) 2026 Richard Rodger, MIT License */

// Each golden of subsume.tsv is an answer def-subsume-rows.tsv allows.

import { describe, test } from 'node:test'
import * as Assert from 'node:assert'
import * as Fs from 'node:fs'
import * as Path from 'node:path'

import { Aontu } from '../dist/aontu'
import { hcanon } from '../dist/hcanon'
import { subsume } from '../dist/subsume'

const Rows = require('../../ts/scripts/subsume-rows.cjs')


const SPEC = Path.join(__dirname, '..', '..', 'test', 'spec')

const unesc = (t: string) =>
  t.replace(/\\(.)/g, (_, c) => 'n' === c ? '\n' : 't' === c ? '\t' : c)

function rows(file: string): string[][] {
  return Fs.readFileSync(Path.join(SPEC, file), 'utf8').split('\n')
    .filter((l) => '' !== l && !l.startsWith('#'))
    .map((l) => l.split('\t'))
}

function canon(src: string): string {
  return hcanon(new Aontu().unify(src))
}

function same(a: string, b: string): boolean {
  return canon(a) === canon(b) || (
    'subsumes' === subsume(a, b, { profile: 'values' }).verdict &&
    'subsumes' === subsume(b, a, { profile: 'values' }).verdict)
}


// Rows both ports read otherwise than the definition's reader does.
const AWAITS: Record<string, number> = {}


describe('subsume-contract', () => {
  const golden = new Map(rows('subsume.tsv')
    .filter((r) => 'subsume' === r[1])
    .map((r) => [r[0], r]))
  const contract = rows('def-subsume-rows.tsv')

  test('the-cases-are-the-rows-read-now', () => {
    // A Windows checkout hands the file back with CRLF.
    Assert.strictEqual(Fs.readFileSync(Rows.OUT, 'utf8').replace(/\r\n/g, '\n'),
      Rows.generated(), 'run node ts/scripts/subsume-rows.cjs, then make spec')
  })

  test('every-contract-row-names-a-golden-row', () => {
    Assert.ok(50 < contract.length, `only ${contract.length} rows`)
    for (const c of contract) {
      Assert.ok(golden.has(c[0].replace(/^def-/, '')), c[0])
    }
  })

  test('every-golden-verdict-is-one-the-contract-allows', () => {
    for (const c of contract) {
      const g = golden.get(c[0].replace(/^def-/, '')) as string[]
      const want: string[] = JSON.parse(unesc(c[4])).verdict
      const got: string = JSON.parse(unesc(g[4])).verdict
      Assert.ok(want.includes(got), `${g[0]}: ${got}, where the contract allows ${want}`)
    }
  })

  test('every-document-reads-as-the-definition-read-it', () => {
    for (const c of contract) {
      const g = golden.get(c[0].replace(/^def-/, '')) as string[]
      const both = same(unesc(c[2]), unesc(g[2])) && same(unesc(c[3]), unesc(g[3]))
      Assert.strictEqual(both, undefined === AWAITS[g[0]],
        undefined === AWAITS[g[0]] ? `${g[0]} reads otherwise` :
          `${g[0]} reads alike now: drop it from AWAITS (#${AWAITS[g[0]]})`)
    }
  })
})
