#!/usr/bin/env node
/* Copyright (c) 2026 Richard Rodger, MIT License */

// Writes the two shared fixtures of the declared call surface from both
// engines' command lines, and refuses to where the engines differ:
//
//   node admin/scripts/sig-fixtures.cjs           writes both
//   node admin/scripts/sig-fixtures.cjs --check   fails if either would change
//
// Run `make build-ts` first, so the TypeScript command holds the table.
// Needs Go and takes several minutes.

'use strict'

const { execFile, execFileSync } = require('node:child_process')
const Fs = require('node:fs')
const Os = require('node:os')
const Path = require('node:path')

const ROOT = Path.join(__dirname, '..', '..')
const TABLE = Path.join(ROOT, 'test', 'spec', 'signature.tsv')
const VALUES = Path.join(ROOT, 'test', 'spec', 'files', 'signature-values.txt')
const TRIALS = Path.join(ROOT, 'test', 'spec', 'files', 'signature-trials.txt')
const WORK = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'sig-fixtures-'))

// Values a slot may come to declare, tried beside the ones the table holds.
const MORE = [
  'integer & min(0)',
  '(integer|biginteger) & min(0)',
  'number & above(0)',
  '"asc" | "desc"',
  'string & re("^a")',
  'integer & min(1) & max(3)',
  'number & mulof(2)',
  'string & len(2)',
  'boolean',
  'null',
  'float',
  'bigdecimal',
  'string & format("date")',
  'integer & neq(2)',
]

const ARGS = [
  '""', '"a"', '"ab"', '"asc"', '"2026-02-28"',
  '0', '1', '2', '3', '-1', '2.0', '2.5', '-0.5', '0d2', '-0d2', '0d2.5',
  'true', 'false', 'null',
  'path($.a)', 'semver("1.2.3")', 'date("2026-02-28")', 'time("10:00:00Z")',
  'datetime("2026-02-28T10:00:00Z")', 'duration("P1D")',
  'uuid("123e4567-e89b-12d3-a456-426614174000")', 'uri("https://a.example/b")',
  'ipv4("1.2.3.4")', 'ipv6("::1")', 'email("a@b.example")', 'bytes("aGk=")',
  '{}', '{a: 1}', '[]', '[1]',
]

const VALUES_HEAD = [
  '# The value each argument slot of test/spec/signature.tsv declares, and',
  '# the canon both engines answer for it. One value per line: its text as',
  '# the table writes it, a tab, its canon. Each suite refuses a value the',
  '# table holds and this file does not, and a line the table no longer has.',
]

const TRIALS_HEAD = [
  '# What a declared value answers a concrete argument. One pair per line:',
  '# the declared value as test/spec/signature.tsv would write it, a tab,',
  '# the argument as a document writes it, a tab, and `fits` where both',
  '# engines generate the document `x: (declared) & (argument)`, `refused`',
  '# where both refuse it. Each suite asks its argument check the same',
  '# question and requires this answer.',
]


// The distinct value texts of the table, in the order it writes them.
function declared() {
  const text = Fs.readFileSync(TABLE, 'utf8')
  if (text !== require(Path.join(ROOT, 'ts', 'dist', 'sigdecl')).SIGDECL) {
    throw new Error('the TypeScript build does not hold this table: run make build-ts')
  }
  const sigs = require(Path.join(ROOT, 'ts', 'dist', 'sig')).parseSigText(text)
  const seen = new Set()
  for (const name of Object.keys(sigs)) {
    for (const arg of sigs[name].args) {
      for (const slot of arg.group ?? [arg]) {
        seen.add(slot.type)
      }
    }
  }
  return [...seen]
}


function run(cmd, args) {
  return new Promise((resolve) => {
    execFile(cmd, args, { encoding: 'utf8' }, (err, stdout) =>
      resolve({ ok: null == err, out: stdout.trim() }))
  })
}


// Both engines' answers to each document, in order, a few at a time.
async function both(goBin, docs, canon, what) {
  const out = new Array(docs.length)
  let next = 0
  let done = 0
  const start = Date.now()
  const beat = setInterval(() => console.log(`  ${what} ${done}/${docs.length}, ` +
    `${Math.round(100 * done / docs.length)}%, ${Math.round((Date.now() - start) / 1000)} s`), 20000)
  const worker = async () => {
    while (next < docs.length) {
      const i = next++
      const file = Path.join(WORK, what + i + '.aontu')
      Fs.writeFileSync(file, docs[i] + '\n')
      const args = canon ? ['-c', file] : [file]
      const [ts, go] = await Promise.all([
        run('node', [Path.join(ROOT, 'ts', 'bin', 'aontu.js'), ...args]),
        run(goBin, args),
      ])
      Fs.rmSync(file)
      if (ts.ok !== go.ok || (ts.ok && ts.out !== go.out)) {
        throw new Error(`the engines differ on ${docs[i]}: ${ts.out} | ${go.out}`)
      }
      out[i] = ts
      done++
    }
  }
  try {
    await Promise.all(Array.from({ length: Math.min(4, Os.cpus().length) }, worker))
  }
  finally {
    clearInterval(beat)
  }
  return out
}


async function main() {
  const check = process.argv.includes('--check')
  const goBin = Path.join(WORK, 'aontu')
  console.log('building the Go command')
  execFileSync('go', ['build', '-o', goBin, './cmd/aontu'],
    { cwd: Path.join(ROOT, 'go'), stdio: 'inherit' })

  const texts = declared()
  const canons = await both(goBin, texts.map((t) => 'x: ' + t), true, 'values')
  const values = texts.map((t, i) => {
    const m = /^\{"x":([\s\S]*)\}$/.exec(canons[i].out)
    if (!canons[i].ok || null == m) {
      throw new Error('no canon for ' + t + ': ' + canons[i].out)
    }
    return t + '\t' + m[1]
  })

  const tried = [...new Set([...texts.filter((t) => 'any' !== t), ...MORE])]
  const pairs = tried.flatMap((d) => ARGS.map((a) => [d, a]))
  const verdicts = await both(goBin, pairs.map(([d, a]) => `x: (${d}) & (${a})`), false, 'trials')
  const trials = pairs.map(([d, a], i) => d + '\t' + a + '\t' + (verdicts[i].ok ? 'fits' : 'refused'))

  let stale = 0
  for (const [file, lines] of [[VALUES, VALUES_HEAD.concat(values)], [TRIALS, TRIALS_HEAD.concat(trials)]]) {
    const text = lines.join('\n') + '\n'
    const name = Path.relative(ROOT, file)
    if (text === Fs.readFileSync(file, 'utf8')) {
      console.log(name + ' is current')
    }
    else if (check) {
      console.log(name + ' would change')
      stale++
    }
    else {
      Fs.writeFileSync(file, text)
      console.log('wrote ' + name)
    }
  }
  console.log(`values ${values.length}, pairs ${trials.length}`)
  return stale
}


main().then((stale) => {
  Fs.rmSync(WORK, { recursive: true, force: true })
  process.exitCode = 0 < stale ? 1 : 0
}, (err) => {
  Fs.rmSync(WORK, { recursive: true, force: true })
  console.error('sig-fixtures: ' + err.message)
  process.exitCode = 1
})
