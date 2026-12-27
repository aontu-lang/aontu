#!/usr/bin/env node
// compare.cjs BASE NEW : two result files of the same documents.
//
// Prints, for each file, the documents where vet and evaluation part:
// accepted by vet and refused by evaluation, and refused by vet and
// taken by evaluation. Then every move from BASE to NEW, as
// `verdict evaluation -> verdict evaluation`, with its count and one
// document, and the documents whose findings alone differ.
'use strict'

const Fs = require('node:fs')

function load(file) {
  const rows = new Map()
  for (const line of Fs.readFileSync(file, 'utf8').split('\n')) {
    if ('' === line) continue
    const c = line.split('\t')
    rows.set(c[0], { verdict: c[1], evaluates: c[2], schema: c[3], data: c[4], found: c[5] || '' })
  }
  return rows
}

function parted(rows) {
  let accepts = 0, refuses = 0
  for (const r of rows.values()) {
    if ('valid' === r.verdict && '0' === r.evaluates) accepts++
    if ('valid' !== r.verdict && '1' === r.evaluates) refuses++
  }
  return { accepts, refuses }
}

const base = load(process.argv[2])
const next = load(process.argv[3])
for (const [name, rows] of [['base', base], ['new', next]]) {
  const p = parted(rows)
  console.log(`${name}: ${rows.size} documents; vet accepts and evaluation refuses ${p.accepts}; ` +
    `vet refuses and evaluation takes ${p.refuses}`)
}

const moves = new Map()
let findings = 0, missing = 0
for (const [id, b] of base) {
  const n = next.get(id)
  if (undefined === n) { missing++; continue }
  if (b.verdict === n.verdict && b.evaluates === n.evaluates) {
    if (b.found !== n.found) findings++
    continue
  }
  const key = `${b.verdict} ${b.evaluates} -> ${n.verdict} ${n.evaluates}`
  const m = moves.get(key) || { count: 0, id, schema: n.schema, data: n.data }
  m.count++
  moves.set(key, m)
}
for (const [key, m] of [...moves].sort((x, y) => y[1].count - x[1].count)) {
  console.log(`${String(m.count).padStart(7)}  ${key.padEnd(34)} ${m.id}`)
  console.log(`${' '.repeat(9)}${m.schema} | ${m.data}`)
}
console.log(`moved ${[...moves.values()].reduce((a, m) => a + m.count, 0)}; ` +
  `findings only ${findings}; not in both ${missing + next.size - (base.size - missing)}`)
