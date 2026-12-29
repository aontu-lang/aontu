/* Copyright (c) 2026 Richard Rodger, MIT License */

import { describe, test } from 'node:test'
import * as Assert from 'node:assert'
import * as Path from 'node:path'

const conformance = require(
  Path.join(__dirname, '..', 'scripts', 'conformance.cjs'))
const ruleTags = require(
  Path.join(__dirname, '..', 'scripts', 'rule-tags.cjs'))
const ruleTagCases = require(
  Path.join(__dirname, '..', '..', 'test', 'rule-tags', 'cases.json'))


describe('conformance', () => {

  test('every theorem says what its row says', () => {
    const { wrong, count } = conformance.checkRows()
    Assert.deepStrictEqual(wrong, [])
    Assert.ok(0 < count)
  })


  test('every tag names a rule, and no rule loses its last tag', (t: any) => {
    const { wrong, tagged, rules, without } = ruleTags.checkTags()
    t.diagnostic(`${tagged} of ${rules} rules tagged; untagged: ${without.join(' ')}`)
    Assert.deepStrictEqual(wrong, [])
  })


  test('the gate of the tags finds what both ports have to find', () => {
    for (const { what, wrong, tagged, ...input } of ruleTagCases) {
      const found = ruleTags.checkTags(input)
      Assert.deepStrictEqual(found.wrong, wrong, what)
      Assert.strictEqual(found.tagged, tagged, what)
    }
  })


  test('a row that changes changes its theorem', () => {
    const row = conformance.loadRows('def-choice.tsv').get('d3')
    const says = (change: any) =>
      conformance.statement({ ...row, ...change }).says
    const now = says({})
    for (const change of [
      { src: 'v: (1) | (3)' },
      { src: 'v: (1) | *2' },
      { src: 'v?: (1) | (2)' },
      { data: 'v: 1.0' },
      { expect: '{"verdict":"invalid"}' },
      { expect: '{"verdict":"valid","opts":{"partial":true}}' },
    ]) {
      Assert.notStrictEqual(says(change), now, JSON.stringify(change))
    }
  })


  test('what the translation does not know is refused', () => {
    const row = conformance.loadRows('def-choice.tsv').get('d3')
    for (const change of [
      { src: 'v: @"none.aontu"' },
      { src: 'v: }' },
      { data: 'v: integer' },
      { data: 'v?: 1' },
      { expect: '{"verdict":"valid","opts":{"exactNumbers":true}}' },
      { expect: '{"verdict":["valid","incomplete"]}' },
      { expect: '{"verdict":"valid","out":"v: 1"}' },
      { mode: 'canon' },
    ]) {
      Assert.throws(() => conformance.statement({ ...row, ...change }),
        conformance.Untranslated, JSON.stringify(change))
    }
  })


  test('a string keeps its white space where a statement is folded', () => {
    const { fold } = conformance
    Assert.strictEqual(fold(' f\n  "a" \t b '), 'f "a" b')
    for (const held of ['a\u00a0b', 'a\u2003b', 'a  b', 'a\nb', '\\"a  b', '\\\\']) {
      Assert.strictEqual(fold(`f  "${held}"  "c  d"`), `f "${held}" "c  d"`)
    }
    const row = conformance.loadRows('def-choice.tsv').get('d3')
    const says = (src: string) => fold(conformance.statement({ ...row, src }).says)
    Assert.notStrictEqual(says('v: "a b"'), says('v: "a\u00a0b"'))
  })


  test('open() and close() of two statements are not one written meet', () => {
    const row = conformance.loadRows('def-choice.tsv').get('d3')
    const says = (src: string) => conformance.statement({ ...row, src }).says
    for (const src of [
      'a: open()\na: close({x:1})',
      'a: close()\na: {x:1}\na: open()',
      'a: open() & {}\na: close({x:1})',
      '&: open()\n&: close({x:1})',
      '%n = open() & {}\n%n = close({x:1})\na: %n',
    ]) {
      Assert.throws(() => says(src), conformance.Untranslated, src)
    }
    for (const src of [
      'a: open() & close({x:1})',
      'a: open() & ({x:1} & close())',
      'a: {y:2}\na: open() & close({x:1})',
      'a: open() & close({x:1})\na: {y:2}',
      'a: open({x:1})\na: close({x:1})',
      'a: {x:1}\na: close()',
      '{x: open()} & {x: close({y:1})}',
      'a: b: open()\na: b: close({x:1})',
    ]) {
      Assert.match(says(src), /\.close/, src)
    }
  })

})
