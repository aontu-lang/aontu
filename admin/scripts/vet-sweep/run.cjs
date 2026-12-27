#!/usr/bin/env node
// run.cjs DOCS OUT [SHARE/OF] [TSDIR] : the TypeScript engine's answers
// for the documents of docs.cjs.
//
// For each document, the verdict of vet(schema, data) and whether the
// one document `schema + data` evaluates, as ts/test/veteval.test.ts
// asks of the suite's own rows. A line of OUT is the document's line
// with the verdict and 1 or 0 in the second and third cells, and the
// findings as code@path in a sixth. TSDIR is the `ts` folder of the
// build to measure, this clone's by default.
'use strict'

const Fs = require('node:fs')
const Path = require('node:path')

const lines = Fs.readFileSync(process.argv[2], 'utf8').split('\n').filter((l) => '' !== l)
const out = Fs.createWriteStream(process.argv[3])
const [share, of] = (process.argv[4] || '0/1').split('/').map(Number)
const tsdir = Path.resolve(process.argv[5] || Path.join(__dirname, '..', '..', '..', 'ts'))
const { Aontu } = require(Path.join(tsdir, 'dist', 'aontu'))
const { vet } = require(Path.join(tsdir, 'dist', 'vet'))

function evaluates(src) {
  const aontu = new Aontu()
  const ctx = aontu.ctx({ collect: true })
  let o
  try { o = aontu.generate(src, undefined, ctx) } catch (e) { return false }
  return 0 === ctx.err.length && undefined !== o
}

function verdict(schema, data) {
  try {
    const r = vet(schema, data, { schemaUrl: 'schema', dataUrl: 'data' })
    return [r.verdict, r.findings.map((f) => f.code + '@' + f.path).join(' ')]
  } catch (e) {
    return ['THROW:' + String(e && e.message).split('\n')[0].slice(0, 40), '']
  }
}

const mine = lines.filter((_, i) => i % of === share)
const t0 = Date.now()
let last = t0, n = 0
for (const line of mine) {
  const c = line.split('\t')
  const schema = c[3].replace(/\\n/g, '\n')
  const data = c[4].replace(/\\n/g, '\n')
  const [v, found] = verdict(schema, data)
  const e = evaluates(schema + '\n' + data + '\n') ? 1 : 0
  out.write([c[0], v, e, c[3], c[4], found].join('\t') + '\n')
  n++
  if (Date.now() - last >= 20000) {
    last = Date.now()
    process.stderr.write(`vet-sweep ${share}/${of}: ${n} of ${mine.length}, ` +
      `${Math.floor(100 * n / mine.length)}%, ${Math.round((last - t0) / 1000)}s\n`)
  }
}
out.end(() => process.stderr.write(
  `vet-sweep ${share}/${of}: done ${n} of ${lines.length} in ${Math.round((Date.now() - t0) / 1000)}s\n`))
