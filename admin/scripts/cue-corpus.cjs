#!/usr/bin/env node
/* Copyright (c) 2026 Richard Rodger, MIT License */

// Holds the CUE half of test/cue/ to the versions of CUE that
// test/cue/index.tsv has a column for, each built from its Go module:
//
//   node admin/scripts/cue-corpus.cjs
//
// An answer that a release moves fails; one that a candidate moves is
// reported only (rulings 14 and 15 of part 2 of the plan). Needs Go 1.21
// or later and Node 22 or later. To take a new version, rename its column
// and give its checksum here, as `go mod download -json` prints it.

'use strict'

const { spawnSync } = require('node:child_process')
const Fs = require('node:fs')
const Os = require('node:os')
const Path = require('node:path')

const MODULE = 'cuelang.org/go'
const SUMS = {
  '0.17.1': 'h1:liOkxZDqTHrzq0USJX+6bMYOZ5PSf+wzvQr15AHpDCQ=',
  '0.18.1': 'h1:Podsr/afFN+cPJCZO3zRgoCaoG/c5yGy2DzKve8H1uA=',
}

const CORPUS = Path.join(__dirname, '..', '..', 'test', 'cue')
const WORK = Fs.mkdtempSync(Path.join(Os.tmpdir(), 'cue-corpus-'))


function go(args, env) {
  // setup-go exports GOTOOLCHAIN=local, and CUE may ask for a newer Go.
  const run = spawnSync('go', args, {
    cwd: WORK, encoding: 'utf8', env: { ...process.env, GOFLAGS: '', GOTOOLCHAIN: 'auto', ...env },
  })
  if (0 !== run.status) {
    throw new Error(`go ${args.join(' ')}: ${run.error ?? run.stderr}`)
  }
  return run.stdout
}


function build(version) {
  const at = `v${version}`
  const sum = JSON.parse(go(['mod', 'download', '-json', `${MODULE}@${at}`])).Sum
  if (sum !== SUMS[version]) {
    throw new Error(`${MODULE}@${at} has the checksum ${sum}, and the pin is ${SUMS[version]}`)
  }
  const dir = Path.join(WORK, at)
  go(['install', `${MODULE}/cmd/cue@${at}`], { GOBIN: dir })
  return Path.join(dir, 'cue')
}


// JSON with its members sorted, its spacing gone and its numbers as written.
function canon(value) {
  if (Array.isArray(value)) {
    return `[${value.map(canon).join(',')}]`
  }
  if (null !== value && 'object' === typeof value && !JSON.isRawJSON(value)) {
    return `{${Object.keys(value).sort()
      .map((key) => JSON.stringify(key) + ':' + canon(value[key])).join(',')}}`
  }
  return JSON.stringify(value)
}


// A probe's answer, in the form index.tsv records.
function answer(cue, { id, mode, members }) {
  Fs.copyFileSync(Path.join(CORPUS, id + '.cue'), Path.join(WORK, 'p.cue'))
  const args = 'canon' === mode ? ['eval', 'p.cue'] : ['export', '--out', 'json', 'p.cue']
  const run = spawnSync(cue, args, { cwd: WORK, encoding: 'utf8' })
  if (0 !== run.status) {
    return 'ERR ' + (run.stderr || String(run.error)).trim().split('\n').slice(0, 2)
      .map((line) => line.trim()).join(' ¦ ')
  }
  if ('canon' === mode) {
    return 'ok ' + run.stdout.trim().replace(/\s+/g, ' ')
  }
  const value = JSON.parse(run.stdout,
    (_key, val, context) => 'number' === typeof val ? JSON.rawJSON(context.source) : val)
  return 'ok ' + canon('' === members ? value :
    Object.fromEntries(members.split(',').map((name) => [name, value[name]])))
}


function main() {
  const lines = Fs.readFileSync(Path.join(CORPUS, 'index.tsv'), 'utf8').trimEnd().split('\n')
  const columns = lines.find((line) => line.startsWith('# id<TAB>')).slice(2).split('<TAB>')
  const probes = lines.filter((line) => !line.startsWith('#')).map((line) => {
    const cells = line.split('\t')
    return Object.fromEntries(columns.map((name, i) => [name, cells[i]]))
  })
  const versions = columns.filter((name) => name.startsWith('cue-')).map((name) => name.slice(4))

  let failed = false
  for (const version of versions) {
    const cue = build(version)
    const candidate = version.includes('-')
    const moved = probes.flatMap((probe) => {
      const cell = probe['cue-' + version]
      const recorded = 'same' === cell ? probe['cue-' + versions[0]] : cell
      const measured = answer(cue, probe)
      return recorded === measured ? [] : [{ id: probe.id, recorded, measured }]
    })
    for (const { id, recorded, measured } of moved) {
      console.log(`${id}\n  recorded ${recorded}\n  measured ${measured}`)
    }
    console.log(`CUE ${version}: ${probes.length - moved.length} of ${probes.length} answers ` +
      'are as recorded')
    if (0 < moved.length) {
      console.log(`::${candidate ? 'warning' : 'error'}::CUE ${version} moves ` +
        `${moved.map((probe) => probe.id).join(', ')}: revise test/cue/index.tsv and ` +
        'docs/how-to/aontu-for-cue-users.md in one change')
      failed ||= !candidate
    }
  }

  const latest = go(['list', '-m', '-f', '{{.Version}}', `${MODULE}@latest`]).trim().slice(1)
  if (!versions.includes(latest)) {
    console.log(`::warning::CUE ${latest} is out, and test/cue/index.tsv has no column for it`)
  }
  return failed ? 1 : 0
}


try {
  process.exitCode = main()
}
finally {
  Fs.rmSync(WORK, { recursive: true })
}
