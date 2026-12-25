/* Copyright (c) 2026 Richard Rodger, MIT License */

// Write the counts docs/test-coverage.md states from the tree, between
// its `coverage-counts` markers: the cases of each shared spec file and
// the Go coverage markers. Run via `make coverage-counts`, which
// `make build-ts` runs, so a page the tree has moved past changes the tree.

const Fs = require('node:fs')
const Path = require('node:path')

const ROOT = Path.join(__dirname, '..', '..')
const PAGE = Path.join(ROOT, 'docs', 'test-coverage.md')
const SPEC = Path.join(ROOT, 'test', 'spec')
const GO = Path.join(ROOT, 'go')

const read = (file) => Fs.readFileSync(file, 'utf8').replaceAll('\r\n', '\n')

const WORDS = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven',
  'eight', 'nine']

const digits = (n) => String(n).replace(/\B(?=(\d{3})+$)/g, ',')
const spelled = (n) => n < WORDS.length ? WORDS[n] : digits(n)
const counted = (n, noun) => spelled(n) + ' ' + noun + (1 === n ? '' : 's')
const byName = (a, b) => a < b ? -1 : a > b ? 1 : 0


// The page's own rule: a case is a line that holds a tab and does not
// open with `#`.
function cases(file) {
  return read(file).split('\n')
    .filter((line) => line.includes('\t') && !line.startsWith('#')).length
}

function sharedBlock() {
  const files = Fs.readdirSync(SPEC).filter((name) => name.endsWith('.tsv'))
    .map((name) => ({ name, cases: cases(Path.join(SPEC, name)) }))
    .sort((a, b) => b.cases - a.cases || byName(a.name, b.name))

  for (const name of ['divergent.tsv', 'signature.tsv']) {
    const file = files.find((f) => name === f.name)
    if (undefined === file || 0 !== file.cases) {
      throw new Error('coverage-counts: the page says test/spec/' + name +
        ' holds no cases, and it ' + (undefined === file
          ? 'is not there' : 'holds ' + file.cases))
    }
  }

  const spread = files.filter((f) => f.name.startsWith('spread'))
  const listed = files.filter((f) => !f.name.startsWith('spread'))
  const half = Math.ceil(listed.length / 2)
  const cell = (f) => undefined === f ? ' | ' :
    '`' + f.name + '` | ' + digits(f.cases)
  const total = (some) => some.reduce((n, f) => n + f.cases, 0)

  return [
    'The suite holds **' + counted(total(files), 'case') + ' across ' +
    counted(files.length, 'file') + '**:',
    '',
    '| File | Cases | File | Cases |',
    '|------|------:|------|------:|',
    ...listed.slice(0, half).map((f, i) =>
      '| ' + cell(f) + ' | ' + cell(listed[half + i]) + ' |'),
    '',
    'plus the `spread*.tsv` family: **' + counted(spread.length, 'file') +
    ', ' + counted(total(spread), 'case') + '**, one spread topic per file.',
  ].join('\n')
}


// What `make cov-go` measures: every package but scripts/, as Go lists
// them, outside the tests.
function goSources(dir, rel) {
  const found = []
  for (const entry of Fs.readdirSync(dir, { withFileTypes: true })) {
    const sub = '' === rel ? entry.name : rel + '/' + entry.name
    if (entry.isDirectory()) {
      if ('scripts' !== sub && 'testdata' !== entry.name &&
        !/^[._]/.test(entry.name)) {
        found.push(...goSources(Path.join(dir, entry.name), sub))
      }
    }
    else if (entry.name.endsWith('.go') && !entry.name.endsWith('_test.go')) {
      found.push(sub)
    }
  }
  return found
}

// Each `//` comment of a Go source, past its strings, runes and block
// comments, which can hold a `//` that opens nothing.
function lineComments(src) {
  const found = []
  let line = 1
  let i = 0
  const past = (end) => {
    line += src.slice(i, end).split('\n').length - 1
    i = end
  }
  while (i < src.length) {
    const c = src[i]
    if ('/' === c && '/' === src[i + 1]) {
      const end = src.indexOf('\n', i)
      found.push({ line, text: src.slice(i + 2, -1 === end ? src.length : end) })
      past(-1 === end ? src.length : end)
    }
    else if ('/' === c && '*' === src[i + 1]) {
      const end = src.indexOf('*/', i + 2)
      past(-1 === end ? src.length : end + 2)
    }
    else if ('`' === c) {
      const end = src.indexOf('`', i + 1)
      past(-1 === end ? src.length : end + 1)
    }
    else if ('"' === c || '\'' === c) {
      let j = i + 1
      while (j < src.length && c !== src[j] && '\n' !== src[j]) {
        j += '\\' === src[j] ? 2 : 1
      }
      past(c === src[j] ? j + 1 : j)
    }
    else {
      past(i + 1)
    }
  }
  return found
}

// A marker as go/scripts/covmerge reads one: the comment opens with it,
// and its reason follows a space, a tab or a colon.
const MARKER = /^coverage:ignore(-block)?(?=$|[ \t:])/

function markers(rel) {
  const found = []
  for (const { line, text } of lineComments(read(Path.join(GO, rel)))) {
    const body = text.trim()
    const m = MARKER.exec(body)
    if (null == m) {
      continue
    }
    const reason = body.slice(m[0].length).replace(/^[\s:]+/, '')
    if ('' === reason) {
      throw new Error('coverage-counts: go/' + rel + ':' + line +
        ' marks a site without saying why it cannot be reached')
    }
    found.push({ block: undefined !== m[1], reason })
  }
  return found
}

// A code span fenced past the reason's own backticks, its pipes escaped
// for the table.
function code(text) {
  const longest = Math.max(0, ...(text.match(/`+/g) ?? []).map((r) => r.length))
  const fence = '`'.repeat(longest + 1)
  const pad = /^`|`$/.test(text) ? ' ' : ''
  return fence + pad + text.replaceAll('|', '\\|') + pad + fence
}

function reasons(marks) {
  const runs = []
  for (const { reason } of marks) {
    const last = runs[runs.length - 1]
    if (undefined !== last && reason === last.reason) {
      last.n++
    }
    else {
      runs.push({ reason, n: 1 })
    }
  }
  return runs.map(({ reason, n }) => code(reason) + (1 === n ? '' : ' (× ' + n + ')'))
    .join('; ')
}

function goBlock() {
  const sites = goSources(GO, '').sort(byName)
    .map((rel) => ({ rel, marks: markers(rel) }))
    .filter((site) => 0 < site.marks.length)
  const all = sites.flatMap((site) => site.marks)
  const blocks = all.filter((m) => m.block).length

  return [
    'In the Go sources `make cov-go` measures, ' + counted(all.length, 'site') +
    (1 === all.length ? ' carries' : ' carry') + ' a `//coverage:ignore` marker, ' +
    (0 === blocks ? 'none of them an `ignore-block` marker' :
      1 === blocks ? 'one of them an `ignore-block` marker over a block' :
        spelled(blocks) + ' of them `ignore-block` markers over a block') + ':',
    '',
    '| Site | Why it cannot be reached, as the marker says |',
    '|------|--------------------------|',
    ...sites.map(({ rel, marks }) =>
      '| `' + rel + '` × ' + marks.length + ' | ' + reasons(marks) + ' |'),
  ].join('\n')
}


const BLOCKS = new Map([['shared', sharedBlock], ['go', goBlock]])

const REGION =
  /^<!-- coverage-counts:begin (\S+) -->\n[\s\S]*?^<!-- coverage-counts:end \1 -->$/gm

function rewrite(page) {
  const seen = []
  const out = page.replace(REGION, (_, name) => {
    const block = BLOCKS.get(name)
    if (undefined === block) {
      throw new Error('coverage-counts: docs/test-coverage.md has a region ' +
        name + ', and no count is written there')
    }
    seen.push(name)
    return '<!-- coverage-counts:begin ' + name + ' -->\n\n' + block() +
      '\n\n<!-- coverage-counts:end ' + name + ' -->'
  })
  const want = [...BLOCKS.keys()].sort(byName)
  if (seen.sort(byName).join() !== want.join()) {
    throw new Error('coverage-counts: docs/test-coverage.md holds the regions [' +
      seen.join(', ') + '], where it should hold [' + want.join(', ') +
      '], each once, between its begin and end markers')
  }
  return out
}

module.exports = { PAGE, rewrite }

if (require.main === module) {
  const before = read(PAGE)
  const after = rewrite(before)
  if (after !== before) {
    Fs.writeFileSync(PAGE, after)
  }
  console.log('coverage-counts: ' + (after === before
    ? 'docs/test-coverage.md is current' : 'wrote docs/test-coverage.md'))
}
