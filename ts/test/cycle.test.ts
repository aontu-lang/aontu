/* Copyright (c) 2026 Richard Rodger, MIT License */


import { describe, test } from 'node:test'
import * as Assert from 'node:assert'

import { Aontu } from '../dist/aontu'
import { aliasCycle, resultCycle } from '../dist/cycle'


function refused(src: string): string | undefined {
  const aontu = new Aontu()
  const root: any = aontu.parse(src)
  const nil: any = aliasCycle(aontu.ctx({ src }), root)
  return nil?.why
}


// A cycle that no data closes is refused only past a limit of the search (docs/trust.md); go/cycle_test.go pins the
// same limits.
describe('cycle-limits', () => {

  test('the-ways-to-what-stands-at-a-place', () => {
    const doc = (ways: number) =>
      'z: {a: 5}\nx: {k: $.x.up.a, up: $.x.k | {a: 5}' + ' | $.z'.repeat(ways) + '} | {b: 1}'
    Assert.equal(refused(doc(99)), undefined)
    Assert.equal(refused(doc(100)), 'path_cycle')
  })

  test('the-steps-of-one-search', () => {
    const doc = (uses: number) => [
      'x: {a: $.x.b, b: 1} | {a: 1, b: $.x.a}',
      'q: 1',
      '%n0 = {p: ..q}',
      ...Array.from({ length: 99 }, (_, i) => `%n${i + 1} = %n${i}`),
      'u: {q: 1' + Array.from({ length: uses }, (_, i) => `, m${i}: %n99`).join('') + '}',
    ].join('\n')
    Assert.equal(refused(doc(300)), undefined)
    Assert.equal(refused(doc(301)), 'path_cycle')
  })

  test('the-steps-of-a-place-far-down', () => {
    // Each path above the place reads what lies as far beneath the one it names; the last closes a cycle.
    const doc = (paths: number) => [
      'w: ' + '$.v & '.repeat(paths) + '$.r',
      'r: $.w' + '.a'.repeat(199),
      'v: ' + '{a: '.repeat(199) + '1' + '}'.repeat(199),
    ].join('\n')
    Assert.equal(refused(doc(499)), 'path_cycle')
    Assert.equal(refused(doc(500)), undefined)
  })

  test('the-uses-of-names-told-apart', () => {
    // The cycle takes one arm of `%t` at `x` and the other at `y`.
    const doc = (uses: number) => [
      '%c = "a" | "b"',
      '%t = {a: $.y.b, b: 1} | {a: 1, b: $.x.a}',
      'u: ' + '{a: '.repeat(99) + '{' + Array.from({ length: uses }, (_, i) => `m${i}: %c`).join(', '),
      '}'.repeat(100),
      'x: %t',
      'y: %t',
    ].join('\n')
    Assert.equal(refused(doc(490)), 'path_cycle')
    Assert.equal(refused(doc(491)), undefined)
  })

  test('steps-that-run-out-between-two-arms', () => {
    // The first cycle takes both arms, and the path in the second leads ever further down its own place.
    Assert.equal(refused('x: {a: $.x | (pack({}, .a.b) & .a.b), b: .a}'), 'path_cycle')
  })

  test('the-ways-to-a-member', () => {
    const doc = (ways: number) => [
      's: ' + Array.from({ length: ways }, (_, i) => `{m: {}, u: ${i}} | `).join('') + '{u: $.x.m.v}',
      'x: pack($.s, {v: $.y})',
      'y: $.s.u',
    ].join('\n')
    Assert.equal(refused(doc(100)), undefined)
    Assert.equal(refused(doc(101)), 'path_cycle')
  })

  test('the-arms-an-each-counts-its-members-in', () => {
    const doc = (arms: number) => 'x: each($.s, {v: $.x.1.v | 3})\ns: ' +
      Array.from({ length: arms }, (_, i) => `{k${i}: 1}`).join(' | ')
    Assert.equal(refused(doc(99)), undefined)
    Assert.equal(refused(doc(100)), 'path_cycle')
  })

  test('the-links-to-what-could-be-absent', () => {
    // Past the limit, evaluation says whether the source's member is there.
    const doc = (links: number) => [
      'x: pack({k: $.z0}, {a: .a})',
      'y: maybe($.none)',
      ...Array.from({ length: links }, (_, i) => `z${i}: $.z${i + 1}`),
      `z${links}: 1`,
    ].join('\n')
    Assert.equal(refused(doc(31)), 'path_cycle')
    Assert.equal(refused(doc(32)), undefined)
  })

  test('the-paths-to-a-spread-that-waits', () => {
    // As evaluation leaves it: past the limit, the data has to take the result before the spread closes the cycle.
    const doc = (links: number) => [
      'k: integer',
      'x: $.v0 & {q: {}}',
      'y: $.x.q.b',
      ...Array.from({ length: links }, (_, i) => `v${i}: $.v${i + 1}`),
      `v${links}: match($.k, 2, {&: {b: $.y}}, {})`,
    ].join('\n')
    const deep = (keys: number) => [
      'k: integer',
      'x: $.v & {q: {}}',
      'v: $' + '.d'.repeat(keys),
      'y: $.x.q.b',
      'd: {'.repeat(keys - 1) + 'd: match($.k, 2, {&: {b: $.y}}, {})' + '}'.repeat(keys - 1),
    ].join('\n')
    const settled = (src: string): string[] => {
      const aontu = new Aontu()
      const ctx: any = aontu.ctx({ src })
      const root: any = aontu.parse(src)
      resultCycle(ctx, root)
      return ctx.err.map((err: any) => err.why)
    }
    Assert.deepEqual(settled(doc(998)), ['path_cycle'])
    Assert.deepEqual(settled(doc(999)), [])
    Assert.deepEqual(settled(deep(100)), ['path_cycle'])
    Assert.deepEqual(settled(deep(101)), [])
  })

  test('places-that-take-their-members-from-each-other', () => {
    const doc = (links: number, made: string, end: string) => [
      'x: {a: $.x.b, b: 1} | {a: 1, b: $.x.a}',
      ...Array.from({ length: links }, (_, i) => `a${i}: ${made.replace('NEXT', `$.a${i + 1}`)}`),
      `a${links}: ${end}`,
    ].join('\n')
    // A generator, its source, and what the source names; the last is priced by the arms on the way.
    const cases: [number, string, string][] = [
      [999, 'NEXT & {&: {v: $.x.a}}', '{k: {}}'],
      [333, 'pack(NEXT, {v: $.x.a})', '{k: {}}'],
      [84, 'pack(NEXT, {v: $.x.a}) | {z: 1}', '{k: {}, l: {}, m: {}}'],
    ]
    for (const [links, made, end] of cases) {
      Assert.equal(refused(doc(links, made, end)), undefined, `${links} of ${made}`)
      Assert.equal(refused(doc(links + 1, made, end)), 'path_cycle', `${links + 1} of ${made}`)
    }
  })
})
