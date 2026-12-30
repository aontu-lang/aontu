/* Copyright (c) 2021-2026 Richard Rodger, MIT License */


import type { Val } from './type'

import { SIGDECL } from './sigdecl'


type ArgMode = 'value' | 'capture' | 'template' | 'trial' | 'projector' | 'text'

// One group member of a rest-group argument (match's pattern/result
// pair): a mode and a type, no name -- the group repeats.
type GroupSig = {
  mode: ArgMode
  type: string
}

type ArgSig = {
  name: string
  mode: ArgMode
  type: string
  opt?: boolean
  rest?: boolean
  group?: GroupSig[]
}

type FuncSig = {
  name: string
  args: ArgSig[]
  out: string
}

// The parser of a declared value, set by lang.ts, which reads this module as it loads.
const sigHooks: {
  parse?: (text: string) => Val
} = {}


const ARG_MODES = ['capture', 'template', 'trial', 'projector', 'text']

const CLOSER: Record<string, string> = { '(': ')', '[': ']', '{': '}' }

const LINE_MAX = 400

const HEAD = /^([a-z][a-z0-9]*)\(/
const ARG = /^(?:(\.\.\.)|([a-z]+) )?([a-z]+)(\?)?: (.+)$/
const MEMBER = new RegExp('^(?:(' + ARG_MODES.join('|') + ') )?(.+)$')
const RESULT = /^[a-z][a-z0-9]*(\|[a-z][a-z0-9]*)*$/

// Words alone are a choice of them: two side by side are a mode that is
// no mode, and a list to the language's parser.
const WORDS = /^[\w |]*$/
const CHOICE = /^\w+( ?\| ?\w+)*$/


function bad(why: string, text: string): Error {
  return new Error('signature: ' + why + ': ' + text)
}


// The index past the quoted string that starts at `i`.
function pastString(s: string, i: number): number {
  const quote = s[i]
  for (i++; i < s.length; i++) {
    if (quote === s[i]) {
      return i + 1
    }
    i += '\\' === s[i] ? 1 : 0
  }
  throw bad('unterminated string', s)
}


// The index of the first `stop` at or after `i` outside every bracket
// and string, or the length.
function scan(s: string, i: number, stop: string): number {
  const held: string[] = []
  while (i < s.length) {
    const c = s[i]
    if (0 === held.length && stop === c) {
      return i
    }
    if ('"' === c || "'" === c) {
      i = pastString(s, i)
      continue
    }
    if ('`' === c || '#' === c) {
      throw bad('a ' + c + ' outside a string', s)
    }
    if (undefined !== CLOSER[c]) {
      held.push(CLOSER[c])
    }
    else if ((')' === c || ']' === c || '}' === c) && c !== held.pop()) {
      throw bad('unbalanced bracket', s)
    }
    i++
  }
  if (0 < held.length) {
    throw bad('unbalanced bracket', s)
  }
  return i
}


function parts(s: string): string[] {
  const out: string[] = []
  for (let i = 0; i <= s.length;) {
    const end = scan(s, i, ',')
    out.push(s.slice(i, end).trim())
    i = end + 1
  }
  return out
}


function valueText(text: string): string {
  if (WORDS.test(text) && !CHOICE.test(text)) {
    throw bad('no choice of words', text)
  }
  if (scan(text, 0, ':') < text.length) {
    throw bad('a colon outside a bracket', text)
  }
  return text
}


function readMember(text: string): GroupSig {
  const m = MEMBER.exec(text)
  if (null === m) {
    throw bad('incomplete group member', text)
  }
  return { mode: (m[1] ?? 'value') as ArgMode, type: valueText(m[2].trim()) }
}


function readArg(text: string): ArgSig {
  const m = ARG.exec(text)
  if (null === m) {
    throw bad('incomplete argument', text)
  }
  const [, rest, mode, name, opt] = m
  if (undefined !== mode && !ARG_MODES.includes(mode)) {
    throw bad('unknown mode', text)
  }
  const type = m[5].trim()
  const arg: ArgSig = { name, mode: (mode ?? 'value') as ArgMode, type: '' }
  if (undefined !== rest) {
    arg.rest = true
  }
  if (undefined !== opt) {
    arg.opt = true
  }
  if (true === arg.rest && '(' === type[0] && type.length - 1 === scan(type, 1, ')')) {
    arg.group = parts(type.slice(1, -1)).map(readMember)
  }
  else {
    arg.type = valueText(type)
  }
  return arg
}


// Read one declaration line. A malformed line is an Error: the
// declaration is repository content, read at build and test time.
function parseSigLine(line: string): FuncSig {
  if (LINE_MAX < line.length) {
    throw bad('too long', line)
  }
  if (/[^ -~]/.test(line)) {
    throw bad('not plain text', line)
  }
  const head = HEAD.exec(line)
  if (null === head) {
    throw bad('incomplete declaration', line)
  }
  const from = head[0].length
  const end = scan(line, from, ')')
  const out = line.slice(end + 4)
  if (') : ' !== line.slice(end, end + 4) || !RESULT.test(out)) {
    throw bad('incomplete declaration', line)
  }
  const sig = {
    name: head[1],
    args: from === end ? [] : parts(line.slice(from, end)).map(readArg),
    out,
  }
  if (line !== renderSig(sig)) {
    throw bad('not as rendered', line)
  }
  return sig
}


// Render one argument of a signature -- the piece the LSP's
// signatureHelp parameters share with the whole-line renderer.
function renderSigArg(a: ArgSig): string {
  const type = undefined === a.group ? a.type :
    '(' + a.group.map((g: GroupSig) =>
      ('value' === g.mode ? '' : g.mode + ' ') + g.type).join(', ') + ')'
  return (true === a.rest ? '...' : '') +
    ('value' === a.mode || true === a.rest ? '' : a.mode + ' ') +
    a.name +
    (true === a.opt ? '?' : '') +
    ': ' + type
}


// Render the canonical line for a parsed signature -- the round-trip
// twin of parseSigLine, and the one renderer every consumer (hints,
// docs, LSP) uses.
function renderSig(sig: FuncSig): string {
  return sig.name + '(' +
    sig.args.map(renderSigArg).join(', ') + ') : ' + sig.out
}


// Read the whole declaration text: comment (#) and blank lines are
// the loader's to skip, one FuncSig per remaining line, name-keyed.
// A duplicate name is an error for the same reason a bad line is.
function parseSigText(text: string): Record<string, FuncSig> {
  const reg: Record<string, FuncSig> = Object.create(null)
  for (const rawline of text.split('\n')) {
    const line = rawline.replace(/^[ \t\r]+|[ \t\r]+$/g, '')
    if ('' === line || line.startsWith('#')) {
      continue
    }
    const sig = parseSigLine(line)
    if (undefined !== reg[sig.name]) {
      throw new Error('signature: duplicate declaration: ' + sig.name)
    }
    reg[sig.name] = sig
  }
  return reg
}


export type {
  ArgMode,
  ArgSig,
  GroupSig,
  FuncSig,
}

const funcSig: Record<string, FuncSig> =
  parseSigText(SIGDECL) /* node:coverage ignore next 10 */


export {
  funcSig,
  parseSigLine,
  parseSigText,
  renderSig,
  renderSigArg,
  sigHooks,
}
