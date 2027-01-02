/* Copyright (c) 2026 Richard Rodger, MIT License */

// The conformance library, spec/Conformance, states shared rows as Lean
// theorems about the specification. This script writes the statement a
// row makes, and so is TRUSTED: a theorem says what its row says only as
// far as the translation here is right. It holds the parser of ts/ to
// read a row, and a table from each node of the parsed tree to a term of
// spec/Aontu/Syntax.lean. A node, or a field of one, that the table does
// not name is refused, so what it does not know is left out, not guessed.
//
//   node scripts/conformance.cjs            check every theorem and tag
//   node scripts/conformance.cjs tag        write the tags proofs give
//   node scripts/conformance.cjs row F ID.. print the theorem of a row
//   node scripts/conformance.cjs rows F     print every one it can state
//
// The proof printed with a statement is a guess at one, and not trusted.

const Fs = require('node:fs')
const Path = require('node:path')

const { SPEC, ROWS, UNTAGGED, FIVE, TAG, read, cells: cellsOf, tagAt, tables,
  tags, checkTags } = require('./rule-tags.cjs')

const cells = (file) => cellsOf(read(file))

class Untranslated extends Error { }
const refuse = (why) => { throw new Untranslated(why) }


// ------------------------------------------------------------ rows

function unescape(s) {
  return s.replace(/\\([^])/g, (_, c) => 'n' === c ? '\n' : 't' === c ? '\t' : c)
}

function loadRows(file) {
  const rows = new Map()
  for (const cell of cells(Path.join(SPEC, file))) {
    if (rows.has(cell[0])) {
      rows.set(cell[0], { file, name: cell[0], twice: true })
      continue
    }
    const five = FIVE.has(cell[1])
    rows.set(cell[0], {
      file, name: cell[0], mode: cell[1], src: unescape(cell[2] ?? ''),
      data: five ? unescape(cell[3] ?? '') : undefined,
      expect: unescape(cell[five ? 4 : 3] ?? ''),
    })
  }
  return rows
}


// ------------------------------------------------------------ Lean text

// What ends a statement is escaped, so that a string cannot hold it, and
// so is a second space, so that a reader can count them.
const leanString = (s) => '"' + Array.from(s).map((c) =>
  '"' === c ? '\\"' : '\\' === c ? '\\\\' : '\n' === c ? '\\n' :
    '\t' === c ? '\\t' : c < ' ' || '\x7f' === c ?
      '\\x' + c.codePointAt(0).toString(16).padStart(2, '0') : c)
  .join('').replaceAll('  ', ' \\x20').replaceAll(':=', ':\\x3d') + '"'

const list = (xs) => '[' + xs.join(', ') + ']'
const atom = (s) => /^[\w."]+$/.test(s) || s.startsWith('[') ? s : '(' + s + ')'
const option = (s) => null == s ? 'none' : '(some ' + atom(s) + ')'

// `n / d` in lowest terms, as a `Rat` is written.
function rational(n, d = 1n) {
  const gcd = (a, b) => 0n === b ? (a < 0n ? -a : a) : gcd(b, a % b)
  const g = gcd(n, d)
  const top = String(n / g)
  return d === g ? (n < 0n ? '(' + top + ')' : top) : '(' + top + ' / ' + d / g + ')'
}

function doubleParts(x) {
  let d = 1n
  while (!Number.isInteger(x)) {
    x *= 2
    d *= 2n
  }
  return [BigInt(x), d]
}

const LEAF = { Integer: 'integer', Float: 'float', BigInteger: 'biginteger',
  BigDecimal: 'bigdecimal' }


// ------------------------------------------------------------ terms

// What every node may carry and says nothing of the term.
const SAYS_NOTHING = new Set(['id', 'path', 'dc', 'err', 'explain', 'kind',
  '_site', 'rxc', 'fdepth', 'written', 'infix', 'uh', 'mark', 'cjo', 'src', 'unpacked'])

// The fields a node holds beside `is…` flags, but for those above.
function fields(v, allowed) {
  for (const key of Object.keys(v)) {
    const x = v[key]
    if (null == x || false === x || '' === x || SAYS_NOTHING.has(key) ||
      /^is[A-Z]/.test(key) || allowed.includes(key) ||
      (Array.isArray(x) && 0 === x.length)) {
      continue
    }
    refuse(v.constructor.name + '.' + key)
  }
  const mark = v.mark
  if (null != mark && (mark.type || mark.hide)) {
    refuse('mark')
  }
}

const KINDS = { String: 'string', Number: 'number', Boolean: 'boolean', Path: 'path' }

const scalar = (v, allowed = []) => (fields(v, ['peg', ...allowed]), v.peg)
const small = (n) => Number.isSafeInteger(n) ? BigInt(n) : refuse('an unsafe integer')

const DATA = {
  IntegerVal: (v) => 'int ' + rational(small(scalar(v))),
  NumberVal: (v) => 'float ' + rational(...doubleParts(scalar(v))),
  BigIntegerVal: (v) => 'big ' + rational(scalar(v)),
  BigDecimalVal: (v) => {
    const { unscaled, scale } = scalar(v)
    return 'dec ' + (0 <= scale ? rational(unscaled, 10n ** BigInt(scale)) :
      rational(unscaled * 10n ** BigInt(-scale)))
  },
  StringVal: (v) => '.str ' + leanString(scalar(v)),
  BooleanVal: (v) => '.bool ' + scalar(v),
  NullVal: (v) => (scalar(v), '.null'),
}

// A call, whose arguments the parser keeps as they are written. `known`
// are the fields it works out from them.
const call = (name, known = []) => (v, whole) => {
  fields(v, ['peg', ...known])
  return '.call .' + name + ' ' + list(v.peg.map((x) => term(x, whole)))
}

// `whole` is whether the term stands in an arm of a `|` or in a default,
// where a list is its own length ("What the reading settles").
const TERMS = {
  TopVal: (v) => (fields(v, []), '.any'),
  NilVal: (v) => (fields(v, ['why', 'nil', 'msg']),
    'literal_nil' === v.why ? '.nil' : refuse('does not parse')),
  ScalarKindVal: (v) => {
    fields(v, ['peg', 'folded', 'emptyOk'])
    const name = v.peg.name
    if (v.emptyOk) {
      return 'String' === name ? '.kind .anyString' : refuse('emptyOk')
    }
    return '.kind ' + (LEAF[name] ? '(.leaf .' + LEAF[name] + ')' :
      KINDS[name] ? '.' + KINDS[name] : refuse('the kind ' + name))
  },
  MapKindVal: (v) => (fields(v, []), '.kind .map'),
  ListKindVal: (v) => (fields(v, []), '.kind .list'),
  MapVal: (v, whole) => {
    fields(v, ['peg', 'spread', 'optionalKeys'])
    return '.map ' + list(Object.keys(v.peg).map((k) => '(' + leanString(k) + ', ' +
      v.optionalKeys.includes(k) + ', ' + term(v.peg[k], whole) + ')')) + ' ' +
      option(spread(v, whole))
  },
  ListVal: (v, whole) => {
    fields(v, ['peg', 'spread'])
    return '.list ' + list(Array.from(v.peg, (x) => term(x, whole))) + ' ' +
      option(spread(v, whole)) + ' ' + whole
  },
  ConjunctVal: (v, whole) => {
    fields(v, ['peg', 'written', 'clash'])
    if (sealsApart(v)) {
      refuse('open() and close() in two statements')
    }
    return v.peg.map((x) => term(x, whole))
      .reduce((a, b) => '.meet ' + atom(a) + ' ' + atom(b))
  },
  DisjunctVal: (v) => {
    fields(v, ['peg'])
    return '.or ' + list(v.peg.map((x) => 'PrefVal' === x.constructor.name ?
      '(' + rank(x) + ', ' + term(pegOf(x), true) + ')' :
      '(0, ' + term(x, true) + ')'))
  },
  MinConstraintVal: call('min', ['domain', 'lo', 'sites']),
  MaxConstraintVal: call('max', ['domain', 'hi', 'sites']),
  AboveConstraintVal: call('above', ['domain', 'lo', 'sites']),
  BelowConstraintVal: call('beneath', ['domain', 'hi', 'sites']),
  NeqConstraintVal: (v, whole) => (null == spread(v, whole) ? call('neq',
    ['neqs', 'domain', 'spread', 'sites'])(v, whole) : refuse('this spread')),
  LenConstraintVal: call('len', ['count', 'sites', 'pending']),
  MustConstraintVal: call('must', ['musts', 'sites', 'spread', 'pending']),
  NofConstraintVal: call('nof', ['nofs', 'sites', 'spread', 'pending']),
  WhenConstraintVal: call('when', ['whens', 'sites', 'spread', 'pending']),
  ContainsConstraintVal: call('contains', ['contains', 'sites', 'spread', 'pending']),
  RestConstraintVal: call('rest', ['rests', 'sites', 'pending']),
  CloseFuncVal: call('close'),
  OpenFuncVal: call('open_'),
  HideFuncVal: call('hide'),
  TypeFuncVal: call('type'),
  CopyFuncVal: call('copy'),
  MoveFuncVal: call('move'),
  RelateFuncVal: call('relate'),
  AcyclicFuncVal: call('acyclic'),
  InverseFuncVal: call('inverse'),
  MetaFuncVal: call('meta_'),
  DeprecateFuncVal: call('deprecate'),
  PlusOpVal: call('plus'),
  UpperFuncVal: call('upper'),
  LowerFuncVal: call('lower'),
  AddFuncVal: call('add', ['op']),
  SubFuncVal: call('sub', ['op']),
  MulFuncVal: call('mul', ['op']),
  DivFuncVal: call('div', ['op']),
  ModFuncVal: call('mod', ['op']),
  RemFuncVal: call('rem', ['op']),
  SumFuncVal: call('sum', ['folds', 'staged', 'op']),
  LeastFuncVal: call('least', ['folds', 'staged', 'op']),
  GreatestFuncVal: call('greatest', ['folds', 'staged', 'op']),
  PickFuncVal: call('pick', ['folds', 'staged']),
  SortFuncVal: call('sort', ['folds', 'staged']),
  JoinFuncVal: call('join', ['folds', 'staged']),
  RangeFuncVal: call('range', ['folds', 'staged']),
  KeyFuncVal: call('key', ['staged']),
  OuterFuncVal: call('outer'),
  PlaceVal: (v) => (fields(v, []), '.call .outer [.lit (int 0)]'),
  MaybeFuncVal: call('maybe', ['forgives', 'staged']),
  ApplyFuncVal: call('apply', ['staged', 'chooses']),
  EachFuncVal: call('each', ['staged', 'chooses']),
  PackFuncVal: call('pack', ['staged', 'chooses']),
  // `at(d, a, b)` is `at(at(d, a), b)`.
  AtFuncVal: (v, whole) => {
    fields(v, ['peg', 'staged', 'folds'])
    const [d, ...ks] = v.peg.map((x) => term(x, whole))
    return ks.length < 1 ? '.call .at_ ' + list(v.peg.map((x) => term(x, whole))) :
      ks.reduce((a, k) => '.call .at_ ' + list([a, k]), d)
  },
  // A list in a pattern of `match`, and in the condition of `filter`, is
  // its own length.
  MatchFuncVal: (v, whole) => patterned('match_', v, whole, (i) =>
    1 === i % 2 && i < v.peg.length - 1),
  KeyedFuncVal: (v, whole) => patterned('match_', v, whole, (i) => 1 === i),
  FilterFuncVal: (v, whole) => patterned('filter', v, whole, (i) => 1 === i),
  // A path of one dot in the body of a template reads the node, which this
  // does not write out. The specification has no rule for `replace`.
  EmitFuncVal: (v, whole) => {
    fields(v, ['peg', 'staged', 'chooses'])
    const table = 2 === v.peg.length ? v.peg[1] : undefined
    if (relative(table)) {
      refuse('a path in a table of emit')
    }
    if ([table, ...Object.values(table?.peg ?? {})].some((t) => null != t?.peg?.replace)) {
      refuse('replace in a table of emit')
    }
    return '.call .emit ' + list(v.peg.map((x) => term(x, whole)))
  },
  PrefVal: (v) => '.pref ' + rank(v) + ' ' + atom(term(pegOf(v), true)),
  SuperFuncVal: call('super'),
  PrefFuncVal: call('pref'),
  IndexFuncVal: call('index', ['staged']),
  PathFuncVal: call('path', ['prepared']),
  PathKindVal: (v) => (fields(v, ['peg']), '.kind .path'),
  // The runners give some variables a value, which a theorem does not.
  VarVal: (v) => (fields(v, ['peg']), 'nope' === v.peg.peg ? '.var ' + leanString(v.peg.peg) :
    refuse('a variable with a value')),
  // A name is parsed as a path of the one key the parser gives it. The
  // dots before a relative path are the steps `.` but for the first.
  RefVal: (v) => {
    fields(v, ['peg', 'absolute', 'global', 'rxc', 'prefix', 'fdepth'])
    const name = NAME.exec(v.peg[0])
    if (null != name) {
      return 1 === v.peg.length ? '.name ' + leanString(name[1]) : refuse('a path into a name')
    }
    const from = v.absolute ? 0 : v.peg.findIndex((s) => '.' !== s)
    if (v.peg.length <= Math.max(0, from) || v.peg.slice(from).includes('.')) {
      refuse('this path')
    }
    return '.path ⟨' + (v.absolute ? v.global ? '.global' : '.file' : '.up ' + (1 + from)) + ', ' +
      list(v.peg.slice(from).map((s) => 'string' === typeof s ? '.text ' + leanString(s) :
        refuse('a variable in a path'))) + '⟩'
  },
}

// Whether `v` holds a bare `open()` and a `close` that no one meet writes.
// Each acts, where in a `.meet` they clash, and the terms cannot say so.
function sealsApart(v) {
  const operands = (x) => 'ConjunctVal' === x.constructor.name ?
    [x, ...x.peg.flatMap(operands)] : [x]
  const held = operands(v)
  return held.some((x) => 'OpenFuncVal' === x.constructor.name && 0 === x.peg.length) &&
    held.some((x) => 'CloseFuncVal' === x.constructor.name) && !held.some((x) => null != x.clash)
}

const NAME = /^%(.+)@#\d+$/

// The names a document declares, each with its bodies in the order
// written, and the map that holds them without them.
function declared(tree) {
  const names = tree.aliasKeys ?? []
  const bodies = []
  const decls = names.flatMap((key) => {
    const body = tree.peg[key]
    const all = 'ConjunctVal' === body.constructor.name && !body.infix ? body.peg : [body]
    bodies.push([NAME.exec(key)[1], body])
    return all.map((x) => '(' + leanString(NAME.exec(key)[1]) + ', ' + term(x) + ')')
  })
  return [list(decls), 0 === names.length ? tree :
    Object.assign(Object.create(Object.getPrototypeOf(tree)), tree, { aliasKeys: [],
      peg: Object.fromEntries(Object.entries(tree.peg).filter(([k]) => !names.includes(k))) }), bodies]
}

const patterned = (name, v, whole, isPattern) => {
  fields(v, ['peg', 'staged', 'chooses'])
  return '.call .' + name + ' ' + list(v.peg.map((x, i) => term(x, whole || isPattern(i))))
}

const relative = (v) => null != v && 'object' === typeof v &&
  ('RefVal' === v.constructor?.name ? true !== v.absolute :
    ['peg', 'spread', 'cj'].some((k) => null != v[k] && 'object' === typeof v[k] &&
      (relative(v[k]) || Object.values(v[k]).some(relative))))

const pegOf = (v) => (fields(v, ['peg', 'rank', 'gate']), v.peg)

// `**x` is parsed as a default of a default, and its rank is of both.
const rank = (v) => 'PrefVal' === v.peg.constructor.name ? v.rank - v.peg.rank : 1 + v.rank

function spread(v, whole) {
  const keys = Object.keys(v.spread ?? {}).filter((k) => null != v.spread[k])
  if (keys.some((k) => 'cj' !== k) || Array.isArray(v.spread?.cj)) {
    refuse('this spread')
  }
  return 0 === keys.length ? undefined : term(v.spread.cj, whole)
}

function term(v, whole = false) {
  const name = v?.constructor?.name
  return DATA[name] ? '.lit ' + atom(DATA[name](v)) :
    TERMS[name] ? TERMS[name](v, whole) : refuse(name ?? String(v))
}

// The datum a data document writes: literals, maps and lists alone.
function datum(v) {
  const name = v?.constructor?.name
  if (DATA[name]) {
    return DATA[name](v)
  }
  if (null != v.spread && null != spread(v, false)) {
    refuse('data with a spread')
  }
  if ('MapVal' === name) {
    fields(v, ['peg', 'spread'])
    return '.map ' + list(Object.keys(v.peg).map((k) =>
      '(' + leanString(k) + ', ' + datum(v.peg[k]) + ')'))
  }
  if ('ListVal' === name) {
    fields(v, ['peg', 'spread'])
    return '.list ' + list(Array.from(v.peg, datum))
  }
  return refuse('data with ' + name)
}

// The JSON a row expects. A number is one its text and its double agree on.
function json(text) {
  const walk = (x) => null === x ? '.null' :
    'string' === typeof x ? '.str ' + leanString(x) :
      'boolean' === typeof x ? '.bool ' + x :
        Array.isArray(x) ? '.list ' + list(x.map(walk)) :
          'number' !== typeof x ? '.map ' + list(Object.entries(x).map(([k, y]) =>
            '(' + leanString(k) + ', ' + walk(y) + ')')) :
            Number.isInteger(x) ? 'int ' + rational(small(x)) : fraction(x)
  const fraction = (x) => {
    const [n, d] = doubleParts(x)
    const places = (/^-?\d+\.(\d+)$/.exec(String(x)) ?? refuse('a power'))[1].length
    const said = BigInt(String(x).replace('.', ''))
    return said * d === n * 10n ** BigInt(places) ? 'float ' + rational(n, d) :
      refuse('a rounded number')
  }
  return walk(JSON.parse(text))
}


// ------------------------------------------------------------ statements

let engine
const parse = (src) => {
  const { Aontu } = require('../dist/aontu')
  engine = engine ?? new Aontu()
  return engine.parse(src, { collect: true })
}

const MODES = { '{}': '{}', '{"partial":true}': '.partly', '{"noFill":true}': '.unfilled' }

// What a row says of the specification, and a guess at a proof.
function statement(row) {
  if (row.twice) {
    refuse('two rows of this name')
  }
  if (/__[A-Z]+__/.test(row.src + row.data)) {
    refuse('a value the runner fills in')
  }
  const [decls, tree, names] = declared(parse(row.src))
  const of = 0 === names.length ? 'row' : 'named'
  const doc = '(doc ' + decls + ' (' + term(tree) + '))'
  if ('gen' === row.mode || 'gens' === row.mode) {
    const out = atom(json(row.expect))
    return { says: `Outputs H ${doc} ${out}`,
      proof: `${of}_outputs ${over(tree, JSON.parse(row.expect), names, () => false)}` +
        ` standing ${over(tree, JSON.parse(row.expect), names)}` }
  }
  if ('err' === row.mode || 'errc' === row.mode) {
    return { says: `Fails H ${doc}`,
      proof: /no_gen|required|unexpanded/.test(row.expect) ? 'row_nothing' : 'row_fails' }
  }
  if ('verdict' !== row.mode) {
    refuse('the mode ' + row.mode)
  }
  const golden = JSON.parse(row.expect)
  const more = Object.keys(golden).find((k) => 'verdict' !== k && 'opts' !== k)
  if (undefined !== more) {
    refuse('an expected ' + more)
  }
  const mode = MODES[JSON.stringify(golden.opts ?? {})] ?? refuse('these options')
  const data = parse(row.data)
  const j = atom(datum(data))
  let given
  try {
    given = JSON.parse(row.data)
  }
  catch {
    // The data may be written as aontu, which only the hint cannot read.
  }
  if (Array.isArray(golden.verdict)) {
    return golden.verdict.includes('valid') ? refuse('an open verdict') :
      { says: `Rejects H ${mode} ${doc} ${j}`, proof: 'row_rejected' }
  }
  return {
    says: `Vet H ${mode} ${doc} ${j} .${golden.verdict}`,
    proof: 'valid' === golden.verdict ?
      `${of}_valid ${undefined === given || '.unfilled' === mode ? j : over(tree, given, names, filled)}` +
      ` standing ${over(tree, undefined, names)} ${undefined === given ? j : over(tree, given, names)}` :
      'invalid' === golden.verdict ? `${of}_invalid standing ${over(tree, undefined, names)}` :
          'error' === golden.verdict ? 'row_error' : 'sorry',
  }
}

const always = () => true

// A datum the schema may take, as a hint for the search: `given` where
// that has a value, and one of its kind for every other key. It decides
// nothing: a wrong one leaves the proof undone. With `keep` a key
// that `given` lacks is there only where that holds of what is written.
function over(tree, given, names = [], keep = always) {
  // What a name or a path from the root is written to stand for.
  const seen = []
  const told = (v) => {
    if ('RefVal' !== v?.constructor.name || seen.includes(v)) {
      return v
    }
    seen.push(v)
    const name = NAME.exec(v.peg[0])
    return told(null != name ? names.find(([k]) => k === name[1])?.[1] :
      v.absolute ? v.peg.reduce((at, k) => told(at)?.peg?.[k], tree) : v) ?? v
  }
  const at = (written, given) => {
    const v = told(written)
    const name = v?.constructor?.name
    const parts = ('ConjunctVal' === name ? v.peg : [v]).map(told)
    const maps = parts.filter((x) => x?.isMap)
    if (0 < maps.length && (undefined === given || !Array.isArray(given) && 'object' === typeof given)) {
      const written = maps.flatMap((x) => Object.keys(x.peg).filter((k) => k in (given ?? {}) ||
        keep(x.peg[k], x.optionalKeys?.includes(k))))
      const keys = [...new Set([...written, ...Object.keys(given ?? {})])]
      return '.map ' + list(keys.map((k) => {
        const under = maps.map((x) => x.peg[k]).filter((x) => null != x)
        return '(' + leanString(k) + ', ' + at(under.find((x) => DATA[x.constructor.name]) ?? under[0], given?.[k]) + ')'
      }))
    }
    if (undefined !== given) {
      const up = /^(\$|\.+)(.*)$/.exec('PathFuncVal' === parts.at(-1)?.constructor.name ? given : '')
      return null == up ? json(JSON.stringify(given)) : '.addr ⟨' + ('$' === up[1] ? 0 : up[1].length) +
        ', ' + list(up[2].split('.').filter((x) => '' !== x).map(leanString)) + '⟩'
    }
    return DATA[name] ? DATA[name](v) :
      'ListVal' === name ? '.list ' + list(Array.from(v.peg, (x) => at(x))) :
        'ScalarKindVal' === name ? ({ String: '.str "a"', Boolean: '.bool true',
          Float: 'float (1 / 2)', BigInteger: 'big 1', BigDecimal: 'dec 1' })[v.peg.name] ?? 'int 1' :
          'ConjunctVal' === name ? at(v.peg.find((x) => DATA[x.constructor.name]) ?? v.peg[0]) :
            'DisjunctVal' === name ? at(v.peg[0]) :
              'PrefVal' === name || 'PrefFuncVal' === name ? at([v.peg].flat()[0]) : 'int 1'
  }
  const at1 = (v, given) => (seen.length = 0, at(v, given))
  const out = at1(tree, given)
  return atom(0 === names.length || always !== keep ? out : out.replace(/^\.map \[/, (m) => m + names.map(([k, v]) =>
    '(' + leanString('%' + k) + ', ' + at1(v) + ')').join(', ') + ('.map []' === out ? '' : ', ')))
}

// What a schema fills in where the data has nothing.
const filled = (v, optional) =>
  !optional || null != DATA[v.constructor.name] || 'PrefVal' === v.constructor.name

function theorem(row) {
  const { says, proof } = statement(row)
  return `theorem «${row.file}:${row.name}» : ${says} := by\n  ${proof}\n`
}


// ------------------------------------------------------------ the gate

// White space folded, but for what a string holds.
const fold = (s) => s.replace(/("(?:[^"\\]|\\[^])*")|\s+/g, (_, held) => held ?? ' ').trim()

// Each theorem that names a row, as the text of the library states it.
function stated() {
  const found = []
  for (const name of Fs.readdirSync(ROWS).filter((f) => f.endsWith('.lean')).sort()) {
    const text = read(Path.join(ROWS, name))
    for (const m of text.matchAll(/^theorem «([^»:]+\.tsv):([^»]+)»\s*:([^]*?):=/gm)) {
      found.push({ module: name.replace(/\.lean$/, ''), file: m[1], name: m[2], says: fold(m[3]) })
    }
  }
  return found
}

// What Lean itself says each module proves, and by which rules.
function proved() {
  const found = []
  for (const name of Fs.readdirSync(ROWS).filter((f) => f.endsWith('.tsv')).sort()) {
    for (const [file, row, rules] of cells(Path.join(ROWS, name))) {
      found.push({ module: name.replace(/\.tsv$/, ''), file, name: row,
        rules: '' === (rules ?? '') ? [] : rules.split(',') })
    }
  }
  return found
}

const rowKey = (x) => x.file + ':' + x.name

function checkRows() {
  const wrong = []
  const files = new Map()
  const rowsOf = (file) => {
    if (!files.has(file)) {
      files.set(file, Fs.existsSync(Path.join(SPEC, file)) ? loadRows(file) : new Map())
    }
    return files.get(file)
  }
  const text = stated()
  for (const t of text) {
    const row = rowsOf(t.file).get(t.name)
    if (undefined === row) {
      wrong.push(`${t.module}: ${rowKey(t)} is no row`)
      continue
    }
    try {
      const { says } = statement(row)
      if (fold(says) !== t.says) {
        wrong.push(`${t.module}: ${rowKey(t)} says\n  ${fold(says)}\nand its theorem\n  ${t.says}`)
      }
    }
    catch (e) {
      if (!(e instanceof Untranslated)) {
        throw e
      }
      wrong.push(`${t.module}: ${rowKey(t)} is not translated: ${e.message}`)
    }
  }
  const inText = text.map((t) => t.module + ' ' + rowKey(t)).sort()
  const inLean = proved().map((t) => t.module + ' ' + rowKey(t)).sort()
  for (const x of inText.filter((k) => !inLean.includes(k))) {
    wrong.push(`${x} is stated, and Lean does not list it: run make spec`)
  }
  for (const x of inLean.filter((k) => !inText.includes(k))) {
    wrong.push(`${x} is listed, and no theorem states it: run make spec`)
  }
  const once = text.map(rowKey)
  for (const x of once.filter((k, i) => i !== once.indexOf(k))) {
    wrong.push(`${x} is stated twice`)
  }
  return { wrong, count: text.length }
}

// Tag each proved row with the rules its proof uses, beside any it has,
// and take the rules that are tagged off the list of those that are not.
function tag() {
  const wanted = new Map(proved().map((p) => [rowKey(p), p.rules]))
  for (const file of new Set(proved().map((p) => p.file))) {
    const path = Path.join(SPEC, file)
    const text = read(path).split('\n').map((line) => {
      const cell = line.split('\t')
      const rules = line.startsWith('#') ? undefined : wanted.get(file + ':' + cell[0])
      if (undefined === rules || 0 === rules.length) {
        return line
      }
      const at = tagAt(cell)
      const has = cell.slice(at).filter((x) => x.startsWith(TAG))
        .flatMap((x) => x.slice(TAG.length).split(','))
      const all = [...new Set([...has, ...rules])].sort()
      return [...cell.slice(0, at), TAG + all.join(',')].join('\t')
    }).join('\n')
    Fs.writeFileSync(path, text)
  }
  const tagged = new Set(tags(tables(SPEC)).found.flatMap((t) => t.rules))
  Fs.writeFileSync(UNTAGGED, read(UNTAGGED).split('\n')
    .filter((line) => !tagged.has(line)).join('\n'))
}


function main([command, file, ...names]) {
  if (undefined === command) {
    const rows = checkRows()
    const seen = checkTags()
    const wrong = [...rows.wrong, ...seen.wrong]
    wrong.forEach((w) => console.error(w))
    console.log(`conformance: ${rows.count} rows checked, ` +
      `${seen.tagged} of ${seen.rules} rules tagged`)
    process.exitCode = 0 < wrong.length ? 1 : 0
  }
  else if ('tag' === command) {
    tag()
  }
  else {
    const rows = loadRows(file)
    for (const name of 'rows' === command ? rows.keys() : names) {
      try {
        console.log(theorem(rows.get(name) ?? refuse('no such row')))
      }
      catch (e) {
        if (!(e instanceof Untranslated)) {
          throw e
        }
        console.error(`${file}:${name}: ${e.message}`)
      }
    }
  }
}

if (require.main === module) {
  main(process.argv.slice(2))
}

module.exports = { checkRows, checkTags, statement, loadRows, fold, Untranslated }
