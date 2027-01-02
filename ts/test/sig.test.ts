/* Copyright (c) 2021-2026 Richard Rodger, MIT License */


import * as Fs from 'node:fs'
import * as Path from 'node:path'

import { test, describe } from 'node:test'

import { expect } from './expect'
import { redeclare } from './redeclare'

import { parseSigLine, parseSigText, renderSig } from '../dist/sig'
import { SIGDECL } from '../dist/sigdecl'
import { BUILTIN_FUNCS } from '../dist/lsp'
import { Aontu } from '../dist/aontu'


const SHARED = Path.join(__dirname, '..', '..', 'test', 'spec', 'signature.tsv')


describe('sig', () => {

  test('sigdecl-is-the-shared-declaration', () => {
    const norm = (s: string) => s.replace(/\r\n/g, '\n')
    const shared = Fs.readFileSync(SHARED, 'utf8')
    expect(norm(SIGDECL)).equal(norm(shared))
  })


  test('every-declaration-line-round-trips', () => {
    for (const rawline of SIGDECL.split('\n')) {
      const line = rawline.trim()
      if ('' === line || line.startsWith('#')) {
        continue
      }
      const sig = parseSigLine(line)
      expect(renderSig(sig)).equal(line)
    }
  })


  test('a-declared-value-is-kept-as-written', () => {
    const values = (line: string) => parseSigLine(line).args.map((a) =>
      undefined === a.group ? a.type : a.group.map((g) => g.mode + ' ' + g.type))
    const cases: [string, any[]][] = [
      ['f(n: integer & min(0)) : constraint', ['integer & min(0)']],
      ['f(n: (integer|biginteger) & min(0)) : list', ['(integer|biginteger) & min(0)']],
      ['f(n: nof(1, min(0), max(9)), s?: string) : any', ['nof(1, min(0), max(9))', 'string']],
      ['f(s: ")" | "a,b: c" | "\\"(" | \'\\\'#`\') : any',
        ['")" | "a,b: c" | "\\"(" | \'\\\'#`\'']],
      ['f(trial o: {a: number, b?: [1, "]"]}, text p?: string) : map|list',
        ['{a: number, b?: [1, "]"]}', 'string']],
      ['f(...k: (string & empty()) | number) : any', ['(string & empty()) | number']],
      ['f(...k?: string & empty()) : any', ['string & empty()']],
      ['f(...pr: (trial string & empty(), {a: 1, &: any}), d?: any) : any',
        [['trial string & empty()', 'value {a: 1, &: any}'], 'any']],
      ['f(p: (trial & any)) : any', ['(trial & any)']],
    ]
    for (const [line, want] of cases) {
      expect(renderSig(parseSigLine(line))).equal(line)
      expect(values(line)).equal(want)
    }
    expect(parseSigLine('f(text p?: any, ...r: (trial map)) : any').args).equal([
      { name: 'p', mode: 'text', type: 'any', opt: true },
      { name: 'r', mode: 'value', type: '', rest: true, group: [{ mode: 'trial', type: 'map' }] },
    ])
  })


  // A declared interval with no wording of its own fails here.
  test('every-declared-interval-is-worded', () => {
    const wording: Record<string, string> = {
      '0,0': 'no arguments',
      '0,1': 'no arguments or one',
      '0,2': 'at most two arguments',
      '1,1': 'exactly one argument',
      '1,2': 'one argument or two',
      '1,3': 'one to three arguments',
      '1,-1': 'one or more arguments',
      '2,2': 'exactly two arguments',
      '2,3': 'two or three arguments',
      '2,-1': 'two or more arguments',
      '3,3': 'exactly three arguments',
      '3,-1': 'three or more arguments',
    }
    const reg = parseSigText(SIGDECL)
    for (const name of Object.keys(reg)) {
      let lo = 0
      let hi = 0
      for (const a of reg[name].args) {
        lo += true === a.opt ? 0 : true === a.rest && undefined !== a.group ? a.group.length : 1
        hi = true === a.rest || -1 === hi ? -1 : hi + 1
      }
      const want = wording[lo + ',' + hi]
      if (undefined === want) {
        throw new Error(name + ' has an interval with no wording: ' + lo + ',' + hi)
      }
      const given = 0 < lo ? lo - 1 : hi + 1
      const src = 'x:' + name + '(' + Array(given).fill('1').join(',') + ')'
      let msg = ''
      try {
        new Aontu().generate(src)
      }
      catch (err: any) {
        msg = String(err.message)
      }
      expect(msg).include(name + ' takes ' + want + ', but was given ' + given)
    }
  })


  test('declared-names-are-the-builtin-names', () => {
    const reg = parseSigText(SIGDECL)
    const declared = Object.keys(reg).sort()
    const builtin = [...BUILTIN_FUNCS].sort()
    expect(declared).equal(builtin)
  })


  test('canon-calls-are-declared-builtins', () => {
    const declared = parseSigText(SIGDECL)
    const dir = Path.dirname(SHARED)
    const undeclared: string[] = []
    let rows = 0
    for (const file of Fs.readdirSync(dir).filter((f) => f.endsWith('.tsv')).sort()) {
      for (const line of Fs.readFileSync(Path.join(dir, file), 'utf8').split('\n')) {
        const cols = line.split('\t')
        if (line.startsWith('#') || ('canon' !== cols[1] && 'hcanon' !== cols[1])) {
          continue
        }
        rows++
        const text = cols[3].replace(/"(?:[^"\\]|\\.)*"/g, '""')
        for (const m of text.matchAll(/([A-Za-z_][A-Za-z0-9_]*)\(/g)) {
          if (!(m[1] in declared)) {
            undeclared.push(file + ':' + cols[0] + ' writes ' + m[1] + '(')
          }
        }
      }
    }
    expect(0 < rows).equal(true)
    expect(undeclared).equal([])
  })


  // Canon writes a call the document wrote, never another in
  // its place. What it may write beside one is listed: the range a count
  // is read as, the value super() answers, and move()'s default.
  test('canon-writes-no-call-the-source-lacks', () => {
    const declared = parseSigText(SIGDECL)
    const beside: Record<string, string[]> = {
      min: ['len', 'contains', 'nof'], max: ['len', 'contains', 'nof'], empty: ['super'], pref: ['move'],
    }
    const calls = (text: string) => new Set(Array.from(
      text.replace(/"(?:[^"\\]|\\.)*"/g, '""').matchAll(/([A-Za-z_][A-Za-z0-9_]*)\(/g),
      (m) => m[1]))
    const dir = Path.dirname(SHARED)
    const strays: string[] = []
    let rows = 0
    for (const file of Fs.readdirSync(dir).filter((f) => f.endsWith('.tsv')).sort()) {
      for (const line of Fs.readFileSync(Path.join(dir, file), 'utf8').split('\n')) {
        const cols = line.split('\t')
        // An included model's text is not in the row.
        if (line.startsWith('#') || ('canon' !== cols[1] && 'hcanon' !== cols[1]) ||
          cols[2].includes('@"')) {
          continue
        }
        rows++
        const written = calls(cols[2])
        for (const name of calls(cols[3])) {
          if (name in declared && !written.has(name) &&
            !(beside[name] ?? []).some((b) => written.has(b))) {
            strays.push(file + ':' + cols[0] + ' writes ' + name + '(')
          }
        }
      }
    }
    expect(0 < rows).equal(true)
    expect(strays).equal([])
  })


  test('malformed-declarations-are-errors', () => {
    const bad: [string, string][] = [
      ['upper(s: "' + 'a'.repeat(400) + '") : string', 'too long'],
      ['', 'incomplete declaration'],
      ['upper', 'incomplete declaration'],
      ['Upper(s: string) : string', 'incomplete declaration'],
      ['upper(s: string)', 'incomplete declaration'],
      ['upper(s: string):string', 'incomplete declaration'],
      ['upper(s: string) : string trailing', 'incomplete declaration'],
      ['upper(s: string) : string|', 'incomplete declaration'],
      ['upper(s: string) : string # note', 'incomplete declaration'],
      ['upper(s: string)) : string', 'incomplete declaration'],
      ['upper(s:\tstring) : string', 'not plain text'],
      ['upper(s: "a\nb") : string', 'not plain text'],
      ['upper(s: "\u00e9") : string', 'not plain text'],
      ['upper(s: string) : string\r', 'not plain text'],
      ['upper(s: string) : string\n', 'not plain text'],
      ['upper(s: "\x7f") : string', 'not plain text'],
      ['upper(s:  string) : string', 'not as rendered'],
      ['upper(s:  {a: 1}) : string', 'not as rendered'],
      ['upper(s: string ) : string', 'not as rendered'],
      ['upper(s: string,n: any) : string', 'not as rendered'],
      ['upper(s: string,  n: any) : string', 'not as rendered'],
      ['upper(...s: (trial  any)) : string', 'not as rendered'],
      ['upper(...s: (trial  {a: 1})) : string', 'not as rendered'],
      ['upper(...s:  (trial any)) : string', 'not as rendered'],
      ['upper(...s: ( any)) : string', 'not as rendered'],
      ['upper(s: string', 'incomplete declaration'],
      ['upper(bogus s: string) : string', 'unknown mode'],
      ['upper(value s: string) : string', 'unknown mode'],
      ['upper(...s: (bogus any)) : string', 'no choice of words'],
      ['upper(s: trial any) : string', 'no choice of words'],
      ['upper(...trial s: string) : string', 'incomplete argument'],
      ['upper(trial ...s: string) : string', 'incomplete argument'],
      ['upper(s) : string', 'incomplete argument'],
      ['upper(s: ) : string', 'incomplete argument'],
      ['upper(s:string) : string', 'incomplete argument'],
      ['upper( ) : string', 'incomplete argument'],
      ['upper(, s: string) : string', 'incomplete argument'],
      ['upper(s: string,) : string', 'incomplete argument'],
      ['upper(...s: ()) : string', 'incomplete group member'],
      ['upper(...s: (any, )) : string', 'incomplete group member'],
      ['upper(s: string|) : string', 'no choice of words'],
      ['upper(s: string||number) : string', 'no choice of words'],
      ['upper(s2: string) : string', 'incomplete argument'],
      ['upper(s: a: number) : string', 'a colon outside a bracket'],
      ['upper(...s: (trial a: 1)) : string', 'a colon outside a bracket'],
      ['upper(s: (integer & min(0)) : string', 'incomplete declaration'],
      ['upper(s: (integer', 'unbalanced bracket'],
      ['upper(s: {a: [1}) : string', 'unbalanced bracket'],
      ['upper(s: any]) : string', 'unbalanced bracket'],
      ['upper(s: "a) : string', 'unterminated string'],
      ['upper(s: "a\\") : string', 'unterminated string'],
      ['upper(s: "a\\', 'unterminated string'],
      ['upper(s: \'a") : string', 'unterminated string'],
      ['upper(s: `a`) : string', 'a ` outside a string'],
      ['upper(s: string # note) : string', 'a # outside a string'],
    ]
    for (const [line, why] of bad) {
      let msg = ''
      try {
        parseSigLine(line)
      }
      catch (err: any) {
        msg = String(err.message)
      }
      expect(msg.startsWith('signature: ' + why + ': ')).equal(true)
    }
    const only = (text: string) => Object.keys(parseSigText(text))
    expect(only('\r\n # note\n \tupper(s: string) : string\t\r\n')).equal(['upper'])
    expect(() => only('\u00a0upper(s: string) : string')).throw(/not plain text/)
    expect(() => only('\u00a0')).throw(/not plain text/)
    expect(() => parseSigText(
      'upper(s: string) : string\nupper(s: string) : string\n')).throw(/duplicate declaration/)
  })


  // The table has the last word over a function's own reader.
  test('a-narrower-declaration-narrows-the-function', () => {
    const value = (src: string) => new Aontu().generate('x: ' + src).x
    const refusal = (src: string) => {
      const err: any[] = []
      new Aontu().generate('x: ' + src, { err, collect: true })
      const { func, arg, argn, got } = err[0].details
      return [err.length, err[0].why, func, arg, argn, got]
    }

    const cases: [string, string, any, any[]][] = [
      ['sum(d: list) : number', 'sum({a: 1})', 1,
        [1, 'func_arg', 'sum', 'd', '1', '{"a":1}']],
      ['nom(name: string & empty(), style?: list, acronyms?: list) : string|map',
        'nom("userId", "pascal")', 'UserId',
        [1, 'func_arg', 'nom', 'style', '2', '"pascal"']],
    ]
    for (const [line, src, want, refused] of cases) {
      expect(value(src)).equal(want)
      expect(redeclare(line, () => refusal(src))).equal(refused)
      expect(value(src)).equal(want)
    }

    // A slot the narrower line still admits, and a call that refuses or waits itself.
    redeclare('sum(d: list) : number', () => {
      expect(value('sum([1, 2])')).equal(3)
      expect(() => value('sum(["a"])')).throws(/invalid-arg/)
    })
  })


  test('an-argument-is-asked-before-the-call', () => {
    const codes = (src: string) => {
      const err: any[] = []
      new Aontu().generate(src, { err, collect: true })
      return err.map((e) => e.why)
    }
    expect(codes('x: sum("a")')).equal(['func_arg'])
    expect(codes('x: file(5)')).equal(['func_arg'])
    expect(codes('x: nom("a", 5)')).equal(['func_arg'])

    expect(codes('x: split("a,b", min(1))')).equal(['split_sep'])
    expect(codes('x: move(nil)')).equal(['literal_nil'])

    const waits = 's: {a: {kind: sqs}}\nx: emit($.s, [{match: kind: sqs, body: [$.w]}])\n' +
      'w: each($.q, _)\nq: list'
    expect(codes(waits)).equal(['func_arg'])
    redeclare('emit(s: list, template t: map|list) : list', () => {
      expect(codes(waits)).equal(['func_arg', 'func_arg'])
    })
  })


  test('a-preference-is-asked-by-its-value', () => {
    const G = (src: string) => new Aontu().generate('x: ' + src).x
    expect(G('range(*2)')).equal([0, 1])
    for (const src of ['range(-1)', 'range(*-1)', 'range(min(3))']) {
      expect(() => G(src)).throws(/func_arg/)
    }
  })

})
