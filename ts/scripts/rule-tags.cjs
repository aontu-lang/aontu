/* Copyright (c) 2026 Richard Rodger, MIT License */

// The rule tags of the shared rows (docs/shared-spec.md, "Rule tags"),
// and the gate that holds them to the specification's list of rules.
// go/rule_tags_test.go is its twin, and test/rule-tags/cases.json holds
// the two to the same findings.

const Fs = require('node:fs')
const Path = require('node:path')

const ROOT = Path.join(__dirname, '..', '..')
const SPEC = Path.join(ROOT, 'test', 'spec')
const ROWS = Path.join(ROOT, 'spec', 'Conformance', 'Rows')
const RULES = Path.join(ROOT, 'spec', 'rules.tsv')
const UNTAGGED = Path.join(ROOT, 'spec', 'untagged.tsv')

const FIVE = new Set(['vet', 'verdict', 'subsume', 'subsumption', 'query',
  'why', 'patch', 'diff', 'agentsmd', 'fmt-template', 'fmt-template-lint',
  'jsonschema-output', 'at', 'describe', 'define', 'members', 'refs',
  'rename', 'actions'])

const TAG = 'rules:'
const BLOCK = '#' + TAG

const read = (file) => Fs.readFileSync(file, 'utf8').replaceAll('\r\n', '\n')
const cells = (text) => text.split('\n')
  .filter((line) => '' !== line && !line.startsWith('#'))
  .map((line) => line.split('\t'))

// The place of the tag: after the columns the mode reads.
const tagAt = (cell) => FIVE.has(cell[1]) ? 5 : 4

// A directory's row files, as a map from name to text.
function tables(dir) {
  return Object.fromEntries(Fs.readdirSync(dir)
    .filter((f) => f.endsWith('.tsv') && 'signature.tsv' !== f)
    .map((f) => [f, read(Path.join(dir, f))]))
}

const load = () => ({
  rules: read(RULES), untagged: read(UNTAGGED),
  rows: tables(SPEC), proved: tables(ROWS),
})

// Every tag, of a row or of a block of rows, and what is wrong with it.
function tags(rows) {
  const found = []
  const wrong = []
  for (const file of Object.keys(rows).sort()) {
    let block
    const close = () => {
      if (undefined !== block && !block.used) {
        wrong.push(`${block.at} tags no row`)
      }
    }
    rows[file].split('\n').forEach((line, i) => {
      if (line.startsWith(BLOCK)) {
        close()
        block = { at: `${file} line ${i + 1}`, used: false }
        found.push({ at: block.at, rules: line.slice(BLOCK.length).split(',') })
      }
      else if ('' !== line && !line.startsWith('#')) {
        const cell = line.split('\t')
        const at = `${file}:${cell[0]}`
        if (undefined !== block) {
          block.used = true
        }
        cell.slice(tagAt(cell)).forEach((extra, k) => {
          if (0 === k && extra.startsWith(TAG)) {
            found.push({ at, rules: extra.slice(TAG.length).split(',') })
          }
          else {
            wrong.push(`${at} has a column that is no tag: ${extra}`)
          }
        })
      }
    })
    close()
  }
  return { found, wrong }
}

function checkTags({ rules, untagged, rows, proved } = load()) {
  const all = cells(rules).map(([rule]) => rule)
  const listed = cells(untagged).map(([rule]) => rule)
  const { found, wrong } = tags(rows)
  const tagged = new Set()
  const byRow = new Map()
  for (const tag of found) {
    byRow.set(tag.at, tag.rules)
    if (tag.rules.some((rule, i) => 0 < i && tag.rules[i - 1] >= rule)) {
      wrong.push(`${tag.at} does not list its rules in order, each once`)
    }
    for (const rule of tag.rules) {
      tagged.add(rule)
      if (!all.includes(rule)) {
        wrong.push(`${tag.at} is tagged ${rule}, which is no rule`)
      }
    }
  }
  for (const rule of all.filter((r) => !tagged.has(r) && !listed.includes(r))) {
    wrong.push(`no row is tagged ${rule}, and spec/untagged.tsv does not list it`)
  }
  for (const rule of listed.filter((r) => tagged.has(r) || !all.includes(r))) {
    wrong.push(`spec/untagged.tsv lists ${rule}, which is ` +
      (all.includes(rule) ? 'tagged' : 'no rule'))
  }
  for (const module of Object.keys(proved).sort()) {
    for (const [file, name, uses] of cells(proved[module])) {
      const has = byRow.get(`${file}:${name}`) ?? []
      const lacks = (uses ?? '').split(',').filter((r) => '' !== r && !has.includes(r))
      if (0 < lacks.length) {
        wrong.push(`${file}:${name} is proved by ${lacks.join(', ')}, and is not tagged so: ` +
          'run node ts/scripts/conformance.cjs tag')
      }
    }
  }
  return {
    wrong, tagged: all.filter((r) => tagged.has(r)).length, rules: all.length,
    without: all.filter((r) => !tagged.has(r)),
  }
}

module.exports = {
  SPEC, ROWS, UNTAGGED, FIVE, TAG, read, cells, tagAt, tables, tags, checkTags,
}
