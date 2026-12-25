/* Copyright (c) 2025 Richard Rodger, MIT License */


import { after, describe, test } from 'node:test'
import { Worker } from 'node:worker_threads'
import * as Assert from 'node:assert'
import * as Fs from 'node:fs'
import * as Path from 'node:path'

import {
  Aontu, exactJSON, vet, subsume, trimCheck, hcanon, canonHash, get, why,
  graphOf, relationCheck,
  patch, diff, agentsMd, format, upgrade,
} from '../dist/aontu'
import { jsonSchema } from '../dist/jsonschema'
import { sharedEngine } from '../dist/engine'
import type { AontuOptions } from '../dist/type'
import { importJsonSchema, upgradeJsonSchema } from '../dist/jsonschema-import'
import { vetOutput } from '../dist/sourcemap'
import { reachCheck } from '../dist/reach'
import { view, viewSet } from '../dist/aontu'
import { desugarTemplate, resugarTemplate } from '../dist/template'
import { traceRun } from '../dist/trace'
import { codeClasses } from '../dist/hints'
import { engineVersion } from '../dist/langversion'
import { canonRiders } from '../dist/utility'
import { tlogRunGroup } from './tlog-vectors'
import { computePathAt, computeSitesOf } from '../dist/lsp'
import {
  actionsAt, describeAt, definitionAt, membersAt, referencesAt, renameAt, symbolsOf,
} from '../dist/cursor'
import { IntegerVal } from '../dist/val/IntegerVal'
import { StringVal } from '../dist/val/StringVal'
import { BooleanVal } from '../dist/val/BooleanVal'
import { MapVal } from '../dist/val/MapVal'
import { NumberVal } from '../dist/val/NumberVal'
import { NullVal } from '../dist/val/NullVal'
import { BigIntegerVal } from '../dist/val/BigIntegerVal'
import { BigDecimalVal } from '../dist/val/BigDecimalVal'
import { Integer, ScalarKindVal } from '../dist/val/ScalarKindVal'
import { Decimal } from '../dist/val/Decimal'


const SPEC_DIR = Path.join(__dirname, '..', '..', 'test', 'spec')


// Use forward slashes even on Windows: this path is spliced into Aontu
// source as a quoted @"..." load target, where backslashes would be parsed
// as string escapes (\t -> tab, \a -> a, ...) and corrupt the path.
const FIXTURES_DIR = Path.join(SPEC_DIR, 'files').replaceAll('\\', '/')

// __LANG__ is this engine's language version and __LANG_NEXT__ the minor
// after it, so a row can hold the boundary wherever the release is.
const LANG = engineVersion()
const LANG_NEXT = LANG.replace(/\d+$/, (minor) => String(Number(minor) + 1))

function langVersions(text: string): string {
  return text.replaceAll('__LANG_NEXT__', LANG_NEXT).replaceAll('__LANG__', LANG)
}

type Row = {
  file: string
  name: string
  mode: string
  src: string
  // The second document, present only for `vet` rows (the five-column
  // mode): src is the schema and this is the data.
  data?: string
  expect: string
  // A row of the definition's (test/spec/def-fragment.tsv) that
  // spec/ledger.tsv names: the engine does not answer it yet, and it
  // must keep failing until its cause is fixed.
  ledgered?: boolean
}


const LEDGER = Path.join(SPEC_DIR, '..', '..', 'spec', 'ledger.tsv')
const LEDGER_BOUND = 0


function loadLedger(): Set<string> {
  const names = new Set<string>()
  if (!Fs.existsSync(LEDGER)) {
    return names
  }
  for (const line of Fs.readFileSync(LEDGER, 'utf8').split('\n')) {
    const row = line.replace(/\r$/, '')
    if ('' !== row && !row.startsWith('#')) {
      names.add(row.split('\t')[0])
    }
  }
  if (LEDGER_BOUND < names.size) {
    throw new Error(
      `spec/ledger.tsv holds ${names.size} rows, above its bound of ${LEDGER_BOUND}`)
  }
  const defined = new Set<string>()
  for (const file of Fs.readdirSync(SPEC_DIR)
    .filter((f) => f.startsWith('def-') && f.endsWith('.tsv'))) {
    for (const line of Fs.readFileSync(Path.join(SPEC_DIR, file), 'utf8').split('\n')) {
      const row = line.replace(/\r$/, '')
      if ('' !== row && !row.startsWith('#')) {
        defined.add(row.split('\t')[0])
      }
    }
  }
  for (const name of names) {
    if (!defined.has(name)) {
      throw new Error(
        `spec/ledger.tsv names ${name}, which no row of the definition carries`)
    }
  }
  return names
}


function unescape(s: string): string {
  let out = ''
  for (let i = 0; i < s.length; i++) {
    const c = s[i]
    if ('\\' === c && i + 1 < s.length) {
      const n = s[++i]
      out += 'n' === n ? '\n' : 't' === n ? '\t' : n
    }
    else {
      out += c
    }
  }
  return out
}


function loadRows(): Row[] {
  const rows: Row[] = []
  const ledger = loadLedger()
  const files = Fs.readdirSync(SPEC_DIR)
    .filter((f) => f.endsWith('.tsv'))
    .filter((f) => 'signature.tsv' !== f)
    .sort()

  for (const file of files) {
    const text = Fs.readFileSync(Path.join(SPEC_DIR, file), 'utf8')
    // Split on \n and tolerate CRLF checkouts (e.g. Windows) by dropping
    // any trailing \r so the last field never carries a stray carriage return.
    let lineno = 0
    for (const line of text.split('\n').map((l) => l.replace(/\r$/, ''))) {
      lineno++
      if ('' === line || line.startsWith('#')) {
        continue
      }
      const parts = line.split('\t')
      const vetRow = 'vet' === parts[1] || 'verdict' === parts[1] ||
        'subsume' === parts[1] || 'subsumption' === parts[1] ||
        'query' === parts[1] || 'why' === parts[1] || 'patch' === parts[1] ||
        'diff' === parts[1] || 'agentsmd' === parts[1] ||
        'fmt-template' === parts[1] || 'fmt-template-lint' === parts[1] ||
        'jsonschema-output' === parts[1] || 'at' === parts[1] ||
        'describe' === parts[1] || 'define' === parts[1] || 'members' === parts[1] ||
        'refs' === parts[1] || 'rename' === parts[1] || 'actions' === parts[1]
      const want = vetRow ? 5 : 4
      if (parts.length < want) {
        throw new Error(
          `malformed spec row: ${file} line ${lineno}: ${want} columns` +
          ` required for mode "${parts[1]}", found ${parts.length}`)
      }
      rows.push({
        file,
        name: parts[0],
        mode: parts[1],
        // __FIXTURES__ -> absolute test/spec/files dir, so file-loading
        // (@"file") rows resolve to the shared fixtures from any cwd.
        src: langVersions(unescape(parts[2]).replaceAll('__FIXTURES__', FIXTURES_DIR)),
        data: vetRow ?
          langVersions(unescape(parts[3]).replaceAll('__FIXTURES__', FIXTURES_DIR)) : undefined,
        expect: langVersions(unescape(parts[vetRow ? 4 : 3])),
        ledgered: file.startsWith('def-') && ledger.has(parts[0]),
      })
    }
  }

  return rows
}


// SHARES shares of the rows, one per test file, run side by side: this file
// runs the first; spec-share-2.test.ts through spec-share-6.test.ts, which
// import it, take theirs from their names. ENTRY keeps the rest to this file.
export const SHARES = 6

const SHARE_FILE = /^spec(?:-share-(\d+))?\.test\.js$/

// The runner holds a file's report until the file ends, so a share that
// stalls says nothing. A second thread names the row and where the engine
// stands in it, then ends the file.
const STALL_MS = Number(process.env.AONTU_SPEC_STALL_MS ?? 180000)

const WATCH = `
const { workerData: d } = require('node:worker_threads')
const say = (s) => require('node:fs').writeSync(2, s + '\\n')
const end = () => process.kill(process.pid, 'SIGKILL')
let seen = -1, since = Date.now()
const tick = setInterval(() => {
  const now = Atomics.load(d.at, 0)
  if (now !== seen) {
    seen = now
    since = Date.now()
    return
  }
  if (Date.now() - since < d.stall) {
    return
  }
  clearInterval(tick)
  say('spec share ' + d.share + ' stalled for ' + Math.round(d.stall / 1000) + 's ' +
    (1 === Atomics.load(d.at, 1) ? 'after its last row' : 'on ' + d.names[now]))
  const s = new (require('node:inspector').Session)()
  const files = {}
  s.connectToMainThread()
  s.on('Debugger.scriptParsed', (m) => { files[m.params.scriptId] = m.params.url.replace(/^.*[/]ts[/]/, '') })
  s.on('Debugger.paused', (m) => {
    say(m.params.callFrames.slice(0, 40).map((f) => '  at ' + (f.functionName || '(anonymous)') + ' ' +
      files[f.location.scriptId] + ':' + (1 + f.location.lineNumber)).join('\\n'))
    end()
  })
  s.post('Debugger.enable', () => s.post('Debugger.pause'))
  setTimeout(() => {
    say('  the main thread did not pause in 10s: it is idle or in a native call')
    end()
  }, 10000)
}, Math.min(5000, d.stall))
`

function watchShare(share: number, names: string[]): Int32Array {
  const at = new Int32Array(new SharedArrayBuffer(8))
  new Worker(WATCH, { eval: true, workerData: { at, names, share: 1 + share, stall: STALL_MS } }).unref()
  return at
}

export function specShare(file: string): void {
  const m = SHARE_FILE.exec(Path.basename(file))
  if (null == m) {
    throw new Error(`not a spec share file: ${file}`)
  }
  const share = null == m[1] ? 0 : Number(m[1]) - 1
  // test/covrun.js asks for one share, and then spec.test.ts runs every row.
  const shares = '1' === process.env.AONTU_SPEC_SHARES ? 1 : SHARES
  if (shares <= share) {
    return
  }

  describe('spec', () => {
    const rows = loadRows()

    if (0 === share) {
      // Sanity: ensure the shared spec files were actually found.
      test('spec-files-present', () => {
        Assert.ok(0 < rows.length, 'no spec rows loaded from ' + SPEC_DIR)
      })

      test('every-share-has-its-file', () => {
        const files = Fs.readdirSync(__dirname).filter((f) => SHARE_FILE.test(f)).sort()
        const want = ['spec.test.js']
        for (let k = 2; k <= SHARES; k++) {
          want.push(`spec-share-${k}.test.js`)
        }
        Assert.deepStrictEqual(files, want.sort())
      })
    }

    // One share alone is a coverage run or a filtered one, and a row is slower there.
    const at = 1 === shares ? undefined : watchShare(share, rows.map((row) => `${row.file}:${row.name}`))

    rows.forEach((row, i) => {
      if (share === i % shares) {
        test(`${row.file}:${row.name}`, () => {
          at && Atomics.store(at, 0, i)
          runRow(row)
        })
      }
    })

    after(() => at && Atomics.store(at, 1, 1))
  })
}


const ENTRY = require.main === module

if (ENTRY) {
  specShare(__filename)
}


const CANON_NO_REPARSE: Record<string, string> = {}


function assertCanonConverges(row: Omit<Row, 'file'> & { file?: string }): void {
  if (row.name in CANON_NO_REPARSE) {
    return
  }
  const a1 = rowAontu(row)
  const c2 = canonRiders(a1.unify(row.expect, undefined, makeVarsCtx(a1)))
  const a2 = rowAontu(row)
  const c3 = canonRiders(a2.unify(c2, undefined, makeVarsCtx(a2)))
  Assert.strictEqual(c3, c2, `canon does not converge: ${row.name}`)
}


function assertFormatSameDocument(
  row: Omit<Row, 'file'> & { file?: string }): void {
  const a1 = rowAontu(row)
  const c1 = makeVarsCtx(a1)
  c1.collect = true
  let v1: any
  try {
    v1 = a1.unify(row.src, undefined, c1)
  }
  catch {
    // An include in value position with no file behind it THROWS out
    // of the resolver rather than collecting (a defect of the include
    // path, not of the row): no hash either way.
    return
  }
  if (0 < c1.err.length || true === v1.isNil) {
    return
  }
  const a2 = rowAontu(row)
  const c2 = makeVarsCtx(a2)
  c2.collect = true
  const v2: any = a2.unify(row.expect, undefined, c2)
  Assert.strictEqual(canonHash(v2), canonHash(v1),
    `formatting moved the hash: ${row.name}`)
}


function assertHcanonRoundTrips(
  row: Omit<Row, 'file'> & { file?: string }): void {
  const a1 = rowAontu(row)
  Assert.strictEqual(
    hcanon(a1.unify(row.expect, undefined, makeVarsCtx(a1))),
    row.expect,
    `hash form does not round-trip: ${row.name}`)
}


function assertViewSubsumes(
  row: Omit<Row, 'file'> & { file?: string },
  report: { ok: boolean; out: string },
  opts: any): void {
  const view = opts.view ?? 'json'
  if (!report.ok || ('canon' !== view && 'types' !== view)) {
    return
  }
  const truth = get(row.src, row.data as string, { view: 'canon' })
  Assert.strictEqual(
    subsume(report.out, truth.out, { profile: 'values' }).verdict,
    'subsumes',
    `view does not subsume the truth: ${row.name}`)
}


function stripProse(findings: any[]): any[] {
  return findings.map(({ message, hint, ...rest }: any) => rest)
}


function vetGolden(report: any): string {
  return exactJSON({
    verdict: report.verdict,
    truncated: report.truncated,
    findings: report.findings.map(
      ({ message, hint, ...rest }: any) => rest),
    // Absent unless the row asked for it (G11 phase 5), so every row
    // written before coverage existed compares exactly as it did.
    ...(null == report.coverage ? {} : { coverage: report.coverage }),
  })
}


// The definition's subsumption rows, read as runVerdict reads the verdict
// rows: the golden names the verdicts the profile's contract allows.
function runSubsumption(row: Omit<Row, 'file'> & { file?: string }): void {
  const golden = JSON.parse(row.expect)
  const want: string[] =
    Array.isArray(golden.verdict) ? golden.verdict : [golden.verdict]
  const got = subsume(row.src, row.data as string, golden.opts).verdict
  const agrees = want.includes(got)
  if (row.ledgered) {
    Assert.ok(!agrees,
      `ledgered case now agrees with the definition (${got});` +
      ` remove it from spec/ledger.tsv: ${row.name}`)
  }
  else {
    Assert.ok(agrees,
      `subsumption mismatch: ${row.name}: want ${want.join('|')}, got ${got}`)
  }
}


const TRUST_FILES: Record<string, boolean> = {
  'include-trust.tsv': true,
  'file.tsv': true,
  // Module resolution reads the filesystem (G6 phase 2), so mod.tsv's
  // rows run under the same fixture root for the same reason file.tsv's
  // do: no row may read outside the repository.
  'mod.tsv': true,
  'alias.tsv': true,
  // fmt.tsv's include rows name files that are not there, so that the
  // hash comparison is skipped for them rather than made through a
  // resolver that reads the working directory.
  'fmt.tsv': true,
  'root-paths.tsv': true,
  'version.tsv': true,
}

function rowOpts(row: { file?: string }): AontuOptions {
  return null != row.file && true === TRUST_FILES[row.file]
    ? { trust: { include: { root: FIXTURES_DIR } } }
    : {}
}

function rowAontu(row: { file?: string }): Aontu {
  return sharedEngine(rowOpts(row))
}

// For the repeatability checks: a fresh engine against the shared one.
function freshAontu(row: { file?: string }): Aontu {
  return new Aontu(rowOpts(row))
}


// The definition's rows (sketch/DEFINITION.0.md): the golden names
// the verdict, or the verdicts it may be, and nothing else in the
// report is compared.
function runVerdict(row: Omit<Row, 'file'> & { file?: string }): void {
  const golden = JSON.parse(row.expect)
  const want: string[] =
    Array.isArray(golden.verdict) ? golden.verdict : [golden.verdict]
  const got = vet(row.src, row.data as string, golden.opts).verdict
  const agrees = want.includes(got)
  if (row.ledgered) {
    Assert.ok(!agrees,
      `ledgered case now agrees with the definition (${got});` +
      ` remove it from spec/ledger.tsv: ${row.name}`)
  }
  else {
    Assert.ok(agrees,
      `verdict mismatch: ${row.name}: want ${want.join('|')}, got ${got}`)
  }
}


// A place after a fixture's name on its line is read as the row writes
// the name, so that an answer is the same wherever the fixtures are.
function asWritten(src: string, at: any): any {
  if (null == at || 'object' !== typeof at) {
    return at
  }
  if (Array.isArray(at)) {
    return at.map((a) => asWritten(src, a))
  }
  const out: any = Object.fromEntries(
    Object.entries(at).map(([k, v]) => [k, asWritten(src, v)]))
  if ('number' === typeof at.line && 'number' === typeof at.character) {
    const line = src.split('\n')[at.line] ?? ''
    const d = FIXTURES_DIR.length - '__FIXTURES__'.length
    for (let o = line.indexOf(FIXTURES_DIR); 0 <= o; o = line.indexOf(FIXTURES_DIR, o + 1)) {
      out.character -= at.character >= o + FIXTURES_DIR.length ? d : 0
    }
  }
  return out
}


// Execute one spec row. Shared by the TSV-driven tests above and the
// gens-mode self-test below, so both go through the same comparison.
function runRow(row: Omit<Row, 'file'> & { file?: string }): void {
  // A verdict row needs no engine of its own: vet builds what it runs,
  // and the rows of the definition would pay 11 ms each for one they
  // never use.
  if ('verdict' === row.mode) {
    runVerdict(row)
    return
  }
  if ('subsumption' === row.mode) {
    runSubsumption(row)
    return
  }
  const a0 = rowAontu(row)
  // Fresh context per row carrying the shared $var test variables.
  const ctx = makeVarsCtx(a0)

  if ('canon' === row.mode) {
    Assert.strictEqual(canonRiders(a0.unify(row.src, undefined, ctx)), row.expect)
    assertCanonConverges(row)
  }
  else if ('gen' === row.mode) {
    Assert.deepStrictEqual(
      a0.generate(row.src, undefined, ctx), JSON.parse(row.expect))
  }
  else if ('gens' === row.mode) {
    Assert.strictEqual(genJSON(a0.generate(row.src, undefined, ctx)), row.expect)

    const a1 = freshAontu(row)
    Assert.strictEqual(
      genJSON(a1.generate(row.src, undefined, makeVarsCtx(a1))),
      row.expect,
      `gens is not repeatable: ${row.name}`)
  }
  else if ('err' === row.mode) {
    Assert.throws(
      () => a0.generate(row.src, undefined, makeVarsCtx(a0)),
      (err: any) => {
        const msg = String(err && err.message)
        Assert.ok(
          msg.includes(row.expect),
          `expected error containing "${row.expect}", got: ${msg}`
        )
        return true
      }
    )
  }
  else if ('errc' === row.mode) {
    Assert.throws(
      () => a0.generate(row.src, undefined, makeVarsCtx(a0)),
      (err: any) => {
        const errs = 'function' === typeof err?.errs ? err.errs() : []
        const code = errs[0]?.why
        Assert.strictEqual(
          code,
          row.expect,
          `expected error code "${row.expect}", got "${code}"` +
          ` (message: ${String(err && err.message).split('\n')[0]})`
        )
        return true
      }
    )
  }
  else if ('vet' === row.mode) {
    // The golden carries the run's options under `opts`; everything
    // else in it is the report.
    const golden = JSON.parse(row.expect)
    const opts = golden.opts
    delete golden.opts

    const report = vet(row.src, row.data as string, opts)
    for (const f of report.findings) {
      f.sites.forEach((s: any) => s.file = s.file.replaceAll('\\', '/').replace(FIXTURES_DIR, '__FIXTURES__'))
    }
    Assert.strictEqual(
      vetGolden(report),
      exactJSON(golden),
      `vet report mismatch: ${row.name}`)
  }
  else if ('subsume' === row.mode) {
    // Same golden discipline as vet: `opts` rides the expect object.
    // Messages are part of the golden: the ports word them identically.
    const golden = JSON.parse(row.expect)
    const opts = golden.opts
    delete golden.opts

    const report = subsume(row.src, row.data as string, opts)
    Assert.strictEqual(
      exactJSON({
        verdict: report.verdict,
        findings: report.findings,
      }),
      exactJSON(golden),
      `subsume report mismatch: ${row.name}`)
  }
  else if ('at' === row.mode) {
    const [line, character] = (row.data as string).split(':').map(Number)
    const at = computePathAt(row.src, { line, character })
    Assert.strictEqual(
      exactJSON(null == at ? null : { ...at, sites: computeSitesOf(row.src, at.path) }),
      exactJSON(JSON.parse(row.expect)),
      `at mismatch: ${row.name}`)
  }
  else if ('members' === row.mode) {
    const [line, character] = (row.data as string).split(':').map(Number)
    Assert.strictEqual(
      exactJSON(membersAt(row.src, { line, character }) ?? null),
      exactJSON(JSON.parse(row.expect)),
      `members mismatch: ${row.name}`)
  }
  else if ('refs' === row.mode) {
    const [line, character] = (row.data as string).split(':').map(Number)
    const got = referencesAt(row.src, { line, character })
    const named = (ps: any[]) => ps.map((p) => ({
      ...p,
      file: '' === p.file ? '' :
        '__FIXTURES__/' + p.file.replaceAll('\\', '/').split('/').pop(),
    }))
    Assert.strictEqual(
      exactJSON(null == got ? null :
        { ...got, writes: named(got.writes), reads: named(got.reads) }),
      exactJSON(JSON.parse(row.expect)),
      `refs mismatch: ${row.name}`)
  }
  else if ('rename' === row.mode) {
    // The position, then the name to rename to after a colon; none asks the
    // prepare step. The fixtures are the workspace root.
    const [line, character, ...name] = (row.data as string).split(':')
    const got: any = renameAt(row.src, { line: +line, character: +character }, name.join(':'),
      { root: FIXTURES_DIR, prepare: 0 === name.length })
    const fixtured = (text: string) => [FIXTURES_DIR, FIXTURES_DIR.replaceAll('/', '\\')]
      .reduce((t, dir) => t.split(dir).join('__FIXTURES__'), text).replaceAll('__FIXTURES__\\', '__FIXTURES__/')
    Assert.strictEqual(
      exactJSON(null == got ? null : undefined !== got.refused ? { refused: fixtured(got.refused) } : {
        ...got,
        ...(undefined === got.edits ? {} : {
          edits: got.edits.map((e: any) => ({ ...e, file: fixtured(e.file) })),
        }),
      }),
      exactJSON(JSON.parse(row.expect)),
      `rename mismatch: ${row.name}`)
  }
  else if ('actions' === row.mode) {
    const [start, end] = (row.data as string).split('-').map((at) => {
      const [line, character] = at.split(':').map(Number)
      return { line, character }
    })
    Assert.strictEqual(
      exactJSON(actionsAt(row.src, { start, end: end ?? start }) ?? null),
      exactJSON(JSON.parse(row.expect)),
      `actions mismatch: ${row.name}`)
  }
  else if ('symbols' === row.mode) {
    Assert.strictEqual(
      exactJSON(asWritten(row.src, symbolsOf(row.src) ?? null)),
      exactJSON(JSON.parse(row.expect)),
      `symbols mismatch: ${row.name}`)
  }
  else if ('describe' === row.mode || 'define' === row.mode) {
    const [line, character] = (row.data as string).split(':').map(Number)
    // A place in an included file is named by the file alone: the
    // directory it is in is this machine's.
    const got = 'describe' === row.mode ?
      describeAt(row.src, { line, character }) :
      definitionAt(row.src, { line, character })?.map((p) => ({
        ...p,
        file: '' === p.file ? '' :
          '__FIXTURES__/' + p.file.replaceAll('\\', '/').split('/').pop(),
      }))
    Assert.strictEqual(
      exactJSON(got ?? null),
      exactJSON(JSON.parse(row.expect)),
      `${row.mode} mismatch: ${row.name}`)
  }
  else if ('trim' === row.mode) {
    const report = trimCheck(row.src)
    Assert.strictEqual(
      exactJSON({
        redundant: report.redundant,
        verdict: report.verdict,
        ...(null == report.errors
          ? {} : { errors: stripProse(report.errors) }),
      }),
      exactJSON(JSON.parse(row.expect)),
      `trim report mismatch: ${row.name}`)
  }
  else if ('jsonschema' === row.mode) {
    // `opts` rides the expect object, as in the vet and subsume rows. A
    // number a double cannot hold keeps its digits, as the export does.
    const golden = JSON.parse(row.expect, (_k: string, v: any, at?: any) =>
      'number' === typeof v && null != at?.source && String(v) !== at.source ?
        (JSON as any).rawJSON(at.source) : v)
    const opts = golden.opts
    delete golden.opts
    const report = jsonSchema(row.src, opts)
    Assert.strictEqual(
      exactJSON({
        lossy: report.lossy,
        schema: report.schema,
        verdict: report.verdict,
        ...(null == report.errors
          ? {} : { errors: stripProse(report.errors) }),
      }),
      exactJSON(golden),
      `jsonschema report mismatch: ${row.name}`)
  }
  else if ('jsonschema-import' === row.mode) {
    const golden = JSON.parse(row.expect)
    const report = importJsonSchema(row.src, golden.opts)
    delete golden.opts
    // Every import that stands is paired with JSON Schema's question.
    Assert.deepStrictEqual(report.vet, 'error' === report.verdict ?
      undefined : ['--no-fill', '--exact-numbers'],
      `jsonschema-import vet flags: ${row.name}`)
    Assert.strictEqual(
      exactJSON({
        aontu: report.aontu,
        lossy: report.lossy,
        verdict: report.verdict,
        ...(null == report.errors
          ? {} : { errors: stripProse(report.errors) }),
        ...(null == report.map ? {} : { map: report.map }),
      }),
      exactJSON(golden),
      `jsonschema-import report mismatch: ${row.name}`)
  }
  else if ('jsonschema-output' === row.mode) {
    // The schema imported with its source map, the data vetted
    // as JSON Schema asks, and the report as basic output units.
    const golden = JSON.parse(row.expect)
    const imported = importJsonSchema(row.src, { ...golden.opts, sourceMap: true })
    const report = vet(imported.aontu, row.data as string, { noFill: true, exactNumbers: true })
    Assert.strictEqual(
      exactJSON(vetOutput(report, 'basic', { text: imported.aontu, map: imported.map as any })),
      exactJSON(golden.output),
      `jsonschema-output mismatch: ${row.name}`)
  }
  else if ('jsonschema-upgrade' === row.mode) {
    // A number a double cannot hold keeps its digits, as the export does.
    const golden = JSON.parse(row.expect, (_k: string, v: any, at?: any) =>
      'number' === typeof v && null != at?.source && String(v) !== at.source ?
        (JSON as any).rawJSON(at.source) : v)
    const report = upgradeJsonSchema(row.src, golden.opts)
    delete golden.opts
    Assert.strictEqual(
      exactJSON({
        dialect: report.dialect,
        rewritten: report.rewritten,
        schema: report.schema,
        verdict: report.verdict,
        ...(null == report.errors
          ? {} : { errors: stripProse(report.errors) }),
      }),
      exactJSON(golden),
      `jsonschema-upgrade report mismatch: ${row.name}`)
  }
  else if ('reaches' === row.mode) {
    const golden = JSON.parse(row.expect)
    const ask = golden.ask
    delete golden.ask

    const report = reachCheck(row.src, ask.from, ask.to,
      null == ask.relation ? undefined : { relation: ask.relation })
    Assert.strictEqual(
      exactJSON(null == report.errors
        ? report : { ...report, errors: stripProse(report.errors) }),
      exactJSON(golden),
      `reach report mismatch: ${row.name}`)
  }
  else if ('view' === row.mode) {
    const golden = JSON.parse(row.expect)
    const ask = golden.ask ?? {}
    delete golden.ask

    const report = view(row.src, ask)
    Assert.strictEqual(
      exactJSON(null == report.errors
        ? report : { ...report, errors: stripProse(report.errors) }),
      exactJSON(golden),
      `view report mismatch: ${row.name}`)
  }
  else if ('trace' === row.mode) {
    const report = traceRun(row.src, {})
    Assert.strictEqual(
      exactJSON(report.trace),
      exactJSON(JSON.parse(row.expect)),
      `trace mismatch: ${row.name}`)
  }
  else if ('template' === row.mode) {
    const golden = JSON.parse(row.expect)
    const marker = golden.ask?.marker
    const out = desugarTemplate(row.src, marker)
    Assert.strictEqual(out, golden.out, `desugar mismatch: ${row.name}`)
    Assert.strictEqual(resugarTemplate(out, marker), golden.back,
      `resugar mismatch: ${row.name}`)
  }
  else if ('views' === row.mode) {
    // THE VIEW DOCUMENT (VIEWS.0.md, "6. The view document"): N figures
    // of one document, declared as data, compared as one report --
    // every figure's bytes and verdict, and every refusal, in the order
    // the declaration keys sort.
    const golden = JSON.parse(row.expect)
    const ask = golden.ask ?? {}
    delete golden.ask

    const report: any = viewSet(row.src, ask)
    Assert.strictEqual(
      exactJSON({
        ...report,
        ...(null == report.errors ? {} : { errors: stripProse(report.errors) }),
        views: report.views.map((v: any) => null == v.errors
          ? v : { ...v, errors: stripProse(v.errors) }),
      }),
      exactJSON(golden),
      `view set report mismatch: ${row.name}`)
  }
  else if ('relation' === row.mode) {
    const report = relationCheck(row.src)
    Assert.strictEqual(
      exactJSON(null == report.errors
        ? report : { ...report, errors: stripProse(report.errors) }),
      exactJSON(JSON.parse(row.expect)),
      `relation report mismatch: ${row.name}`)
  }
  else if ('graph' === row.mode) {
    const graph = graphOf(a0.unify(row.src, undefined, ctx))
    Assert.strictEqual(
      exactJSON(graph),
      exactJSON(JSON.parse(row.expect)),
      `graph mismatch: ${row.name}`)

    // ... and DETERMINISTIC is a property, not a claim: a fresh engine
    // over the same source answers the same bytes.
    const a1 = freshAontu(row)
    Assert.strictEqual(
      exactJSON(graphOf(a1.unify(row.src, undefined, makeVarsCtx(a1)))),
      exactJSON(graph),
      `graph is not repeatable: ${row.name}`)
  }
  else if ('hcanon' === row.mode) {
    Assert.strictEqual(hcanon(a0.unify(row.src, undefined, ctx)), row.expect)
    assertHcanonRoundTrips(row)
  }
  else if ('hash' === row.mode) {
    Assert.strictEqual(canonHash(a0.unify(row.src, undefined, ctx)), row.expect)
  }
  else if ('tlog' === row.mode) {
    Assert.deepStrictEqual(tlogRunGroup(row.src), JSON.parse(row.expect))
  }
  else if ('fmt' === row.mode) {
    const report: any = format(row.src)
    Assert.strictEqual(report.verdict, 'formatted',
      `does not format: ${row.name}: ${JSON.stringify(report.errors)}`)
    Assert.strictEqual(report.text, row.expect)
    Assert.strictEqual((format(row.expect) as any).text, row.expect,
      `not a fixed point: ${row.name}`)
    assertFormatSameDocument(row)
  }
  else if ('fmt-template' === row.mode) {
    const report: any = format(row.src, { template: row.data as string })
    Assert.strictEqual(report.verdict, 'formatted',
      `does not format: ${row.name}: ${JSON.stringify(report.errors)}`)
    Assert.strictEqual(report.text, row.expect)
    Assert.strictEqual(
      (format(row.expect, { template: row.data as string }) as any).text, row.expect,
      `not a fixed point: ${row.name}`)
  }
  else if ('fmt-template-lint' === row.mode) {
    // THE LINT OVER A GENERATOR (§3.14): the findings of --lint, in
    // the shape the fmt-lint rows pin them, over a template whose
    // marker is `data`. What this row is here for is the COLUMN: a
    // site is in the template, not in the document it carries.
    const report: any = format(row.src, { template: row.data as string, lint: true })
    Assert.strictEqual(report.verdict, 'formatted',
      `does not format: ${row.name}: ${JSON.stringify(report.errors)}`)
    Assert.strictEqual(
      report.findings.map((f: any) => `${f.line}:${f.col}: ${f.rule}: ${f.message}`).join('\n'),
      row.expect, `fmt lint: ${row.name}`)
  }
  else if ('fmt-refuse' === row.mode) {
    const report: any = format(row.src)
    Assert.strictEqual(
      report.verdict + ':' +
      (report.errors ?? []).map((f: any) => f.code).join(','),
      row.expect, `fmt refusal: ${row.name}`)
  }
  else if ('upgrade' === row.mode) {
    // A FILE BROUGHT TO THE ENGINE'S LANGUAGE (LV3): the text is what
    // `aontu upgrade` writes, it is a fixed point, and a source fmt
    // leaves as it is, fmt leaves as it is once upgraded.
    const report: any = upgrade(row.src)
    Assert.strictEqual(report.verdict, 'upgraded',
      `does not upgrade: ${row.name}: ${JSON.stringify(report.errors)}`)
    Assert.strictEqual(report.text, row.expect)
    Assert.strictEqual(report.changed, row.src !== row.expect, `changed: ${row.name}`)
    const again: any = upgrade(row.expect)
    Assert.deepStrictEqual([again.text, again.changed], [row.expect, false],
      `not a fixed point: ${row.name}`)
    if ((format(row.src) as any).text === row.src) {
      Assert.strictEqual((format(row.expect) as any).text, row.expect,
        `fmt --check fails once upgraded: ${row.name}`)
    }
  }
  else if ('upgrade-refuse' === row.mode) {
    const report: any = upgrade(row.src)
    Assert.strictEqual(
      report.verdict + ':' +
      (report.errors ?? []).map((f: any) => f.code).join(','),
      row.expect, `upgrade refusal: ${row.name}`)
  }
  else if ('fmt-lint' === row.mode) {
    const report: any = format(row.src, { lint: true })
    Assert.strictEqual(report.verdict, 'formatted',
      `does not format: ${row.name}: ${JSON.stringify(report.errors)}`)
    Assert.strictEqual(
      report.findings.map((f: any) => `${f.line}:${f.col}: ${f.rule}: ${f.message}`).join('\n'),
      row.expect, `fmt lint: ${row.name}`)
  }
  else if ('agentsmd' === row.mode) {
    const golden = JSON.parse(row.expect)
    const report = agentsMd(row.src,
      '' === row.data ? undefined : { name: row.data as string })

    Assert.strictEqual(report.ok, golden.ok, `agentsmd ok: ${row.name}`)
    Assert.strictEqual(
      report.stanza, golden.stanza ?? '', `agentsmd stanza: ${row.name}`)
    Assert.deepStrictEqual(
      0 === report.findings.length
        ? undefined : report.findings.map((f) => f.code),
      golden.codes, `agentsmd codes: ${row.name}`)
  }
  else if ('diff' === row.mode) {
    const input = JSON.parse(row.data as string)
    const golden = JSON.parse(row.expect)
    const report = diff(row.src, input.right,
      null == input.at ? undefined : { at: input.at })

    Assert.strictEqual(
      exactJSON({
        changes: report.changes,
        same: report.same,
        ...(0 === report.findings.length
          ? {} : { codes: report.findings.map((f) => f.code) }),
      }),
      exactJSON(golden),
      `diff report mismatch: ${row.name}`)

    // A diff is SYMMETRIC in what it detects: swapping the sides
    // reports the same number of changes at the same paths, with
    // added and removed exchanged. Asserted for every row that
    // stands up, which is cheap and catches a one-sided walk.
    if (report.ok) {
      const back = diff(input.right, row.src,
        null == input.at ? undefined : { at: input.at })
      Assert.deepStrictEqual(
        back.changes.map((c) => c.path), report.changes.map((c) => c.path),
        `diff is not symmetric: ${row.name}`)
      Assert.deepStrictEqual(
        back.changes.map((c) =>
          'added' === c.kind ? 'removed' : 'removed' === c.kind ? 'added'
            : c.kind),
        report.changes.map((c) => c.kind),
        `diff kinds are not symmetric: ${row.name}`)
    }
  }
  else if ('patch' === row.mode) {
    const input = JSON.parse(row.data as string)
    const golden = JSON.parse(row.expect)
    const report = patch(row.src, input.overlay, input.set,
      true === input.inPlace ? { inPlace: true } : undefined)

    Assert.strictEqual(
      exactJSON({
        appended: report.appended,
        overlay: report.overlay,
        verdict: report.verdict,
        ...(0 === report.replaced.length
          ? {} : { replaced: report.replaced }),
        ...(0 === report.findings.length
          ? {} : { codes: report.findings.map((f) => f.code) }),
      }),
      exactJSON(golden),
      `patch report mismatch: ${row.name}`)

    // IN-PLACE IS NEVER WORSE THAN APPEND. Every in-place row is run
    // again WITHOUT the flag and must reach a verdict at least as good
    // -- the whole safety claim of the mode is that asking for it
    // cannot turn a run that would have held into one that does not.
    if (true === input.inPlace) {
      const plain = patch(row.src, input.overlay, input.set)
      const rank: any = { valid: 0, incomplete: 1, invalid: 2, error: 3 }
      Assert.ok(rank[report.verdict] <= rank[plain.verdict],
        `in-place is worse than append: ${row.name} ` +
        `(${report.verdict} vs ${plain.verdict})`)
    }

    let overlayStandsAlone = true
    try {
      new Aontu().generate(report.overlay)
    }
    catch (e) {
      overlayStandsAlone = false
    }
    if ('error' !== report.verdict && overlayStandsAlone) {
      Assert.strictEqual(
        vet(report.overlay, row.src).verdict, report.verdict,
        `patch is not order-independent: ${row.name}`)
    }

    if (0 < report.replaced.length) {
      Assert.ok(overlayStandsAlone,
        `in-place left a self-contradicting overlay: ${row.name}`)
    }
  }
  else if ('why' === row.mode) {
    const golden = JSON.parse(row.expect)
    const report = why(row.src, row.data as string)
    report.record?.conjuncts.forEach((c: any) =>
      c.site.file = c.site.file.replaceAll('\\', '/').replace(FIXTURES_DIR, '__FIXTURES__'))

    Assert.strictEqual(
      report.record?.value, golden.value, `why value mismatch: ${row.name}`)
    Assert.strictEqual(
      exactJSON(report.record?.conjuncts ?? null),
      exactJSON(golden.conjuncts ?? null),
      `why conjuncts mismatch: ${row.name}`)
    Assert.strictEqual(
      report.findings[0]?.code, golden.code, `why code mismatch: ${row.name}`)
    Assert.strictEqual(
      report.findings[0]?.class, golden.class,
      `why class mismatch: ${row.name}`)
    Assert.strictEqual(
      report.findings[0]?.note, golden.note, `why note mismatch: ${row.name}`)
  }
  else if ('query' === row.mode) {
    // The golden carries the run's options under `opts`; `out` is the
    // rendered slice, and `class`/`code`/`note` the finding when the
    // answer is a refusal. `message` is excluded, as every other
    // verb's goldens exclude it: prose is per-port, codes are not.
    const golden = JSON.parse(row.expect)
    const opts = golden.opts ?? {}
    const report = get(row.src, row.data as string, opts)

    Assert.strictEqual(
      report.out, golden.out ?? '', `query out mismatch: ${row.name}`)
    Assert.strictEqual(
      report.findings[0]?.code, golden.code,
      `query code mismatch: ${row.name}`)
    Assert.strictEqual(
      report.findings[0]?.class, golden.class,
      `query class mismatch: ${row.name}`)
    Assert.strictEqual(
      report.findings[0]?.note, golden.note,
      `query note mismatch: ${row.name}`)

    assertViewSubsumes(row, report, opts)
  }
  else if ('errcode' === row.mode) {
    // Registry row: name IS the code, src is its class, expect the
    // version line at which the code was first registered. The reverse
    // direction (every engine code registered in the tsv) is asserted
    // by the spec-errcodes-registry set-equality test below.
    const cls = codeClasses[row.name]
    Assert.ok(
      undefined !== cls,
      `code "${row.name}" is not in the engine codeClasses table`
    )
    Assert.strictEqual(
      cls,
      row.src,
      `code "${row.name}": registry class "${row.src}",` +
      ` engine class "${cls}"`
    )
    Assert.ok(
      /^\d+\.\d+\.\d+$/.test(row.expect),
      `code "${row.name}": since-version "${row.expect}"` +
      ` is not a semver triple`
    )
  }
  else {
    throw new Error('unknown spec mode: ' + row.mode)
  }
}


// The `gens` mode is byte-exact machinery with no shared rows using it
// yet (it exists so Phase 2's exact leaves CAN be asserted). Prove the
// mode itself here, against the same runRow path the TSV rows take, so
// it is known-good before anything depends on it.
if (ENTRY) {
  describe('spec-gens-mode', () => {

    test('gens-compares-bytes', () => {
      runRow({ name: 'g1', mode: 'gens', src: 'a:1', expect: '{"a":1}' })
      // Compact: no spaces, no indentation, keys in the engine's generated
      // order -- which is sorted, and matches Go's encoding/json for a map.
      runRow({
        name: 'g2', mode: 'gens',
        src: 'b:2\na:1\nc:[1,{d:x}]',
        expect: '{"a":1,"b":2,"c":[1,{"d":"x"}]}',
      })
      // Byte-exact, so integer 1 and float 1.0 both serialise as `1` --
      // gens pins the BYTES, canon pins the kind. Neither replaces the other.
      runRow({ name: 'g3', mode: 'gens', src: 'a:1.0', expect: '{"a":1}' })
      runRow({ name: 'g4', mode: 'gens', src: 'a:1.5', expect: '{"a":1.5}' })
      runRow({ name: 'g5', mode: 'gens', src: 'a:x', expect: '{"a":"x"}' })
    })

    test('gens-fails-on-any-byte-difference', () => {
      // A whitespace or ordering difference must fail: the point of the
      // mode is that it does not decode before comparing.
      Assert.throws(() => runRow(
        { name: 'g6', mode: 'gens', src: 'a:1', expect: '{"a": 1}' }))
      Assert.throws(() => runRow(
        { name: 'g7', mode: 'gens', src: 'b:2\na:1', expect: '{"b":2,"a":1}' }))
    })

    test('unknown-mode-still-fails-loudly', () => {
      Assert.throws(
        () => runRow({ name: 'g8', mode: 'genz', src: 'a:1', expect: '{"a":1}' }),
        /unknown spec mode: genz/)
    })

  })


  describe('spec-errcodes-registry', () => {

    test('registry-and-engine-agree', () => {
      const registered = loadRows()
        .filter((r) => 'errcode' === r.mode)
        .map((r) => r.name)
        .sort()
      const engine = Object.keys(codeClasses).sort()
      Assert.deepStrictEqual(
        engine,
        registered,
        'engine codeClasses table and test/spec/errcodes.tsv disagree'
      )
    })

  })
}


function genJSON(v: any): string {
  return exactJSON(v)
}


// The $var test variables, shared with the Go runner (go/spec_test.go).
function makeVarsCtx(a0: Aontu): any {
  const ctx = a0.ctx()
  ctx.vars.foo = new IntegerVal({ peg: 11 })
  ctx.vars.bar = new StringVal({ peg: 'hello' })
  ctx.vars.flag = new BooleanVal({ peg: true })
  ctx.vars.obj = new MapVal({ peg: { x: new IntegerVal({ peg: 1 }) } })
  ctx.vars.big = new IntegerVal({ peg: 1152921504606846976 })
  // One variable per remaining scalar kind, so shared rows can reach
  // every variable-as-path-segment rendering branch (coverage drive;
  // go/spec_test.go specVars mirrors these).
  ctx.vars.half = new NumberVal({ peg: 1.5 })
  ctx.vars.off = new BooleanVal({ peg: false })
  ctx.vars.bigi = new BigIntegerVal({ peg: 5n })
  ctx.vars.bigd = new BigDecimalVal({ peg: new Decimal(15n, 1) })
  ctx.vars.nul = new NullVal({ peg: null })
  ctx.vars.PARENT = new StringVal({ peg: 'q' })
  // A kind: a binding is any value the program builds.
  ctx.vars.kint = new ScalarKindVal({ peg: Integer })
  // A path: a binding that still reads one is refused where it is read.
  ctx.vars.pathed = sharedEngine({}).parse('.k') as any
  return ctx
}
