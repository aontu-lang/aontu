#!/usr/bin/env node
// docs.cjs SET : the documents of one sweep set, one per line on stdout.
//
// A line is id <TAB> - <TAB> - <TAB> schema <TAB> data, with a newline
// inside the schema or the data written as \n. The data is aontu source,
// so a runner evaluates the one document `schema + data`. The id is
// bag/wrap/place/data, and names the same document in every build.
//
// A bag is a map or list with a check that reads the member beside it. A
// wrap is what stands around the bag, a place is where the wrapped bag
// stands, and the data is what the document gives that place.
//
//   first   a required bag, written where it is used
//   second  the same with each member optional
//   third   a path or a name to the bag
//   fourth  a choice with the bag in an arm, written or behind a path or
//           a name, and bags whose check reads a field outside them
'use strict'

const set = process.argv[2]

const REQUIRED = [
  ['min', '{a: integer, b: min(.a)}'],
  ['opt', '{a: integer, b?: min(.a)}'],
  ['kind', '{a: integer, b: integer & min(.a)}'],
  ['pref', '{a: *1 | integer, b: min(.a)}'],
  ['neq', '{a: integer, b: neq(.a)}'],
  ['must', '{a: integer, b: must(min(.a), "m")}'],
  ['arm', '{a: integer, b: *5 | min(.a)}'],
  ['deep', '{a: integer, b: {c: min(..a)}}'],
  ['clo', '{a: integer, b: close(min(.a))}'],
  ['two', '{a: integer, b: min(.a), d?: max(.b)}'],
  ['plain', '{a: integer, b?: integer}'],
  ['list', '[integer, min(.0)]'],
]
const OPTIONAL = [
  ['omin', '{a?: integer, b?: min(.a)}'],
  ['okind', '{a?: integer, b?: integer & min(.a)}'],
  ['opref', '{a?: *1 | integer, b?: min(.a)}'],
  ['oneq', '{a?: integer, b?: neq(.a)}'],
  ['omust', '{a?: integer, b?: must(min(.a), "m")}'],
  ['oarm', '{a?: integer, b?: *5 | min(.a)}'],
  ['odeep', '{a?: integer, b?: {c?: min(..a)}}'],
  ['oclo', '{a?: integer, b?: close(min(.a))}'],
  ['otwo', '{a?: integer, b?: min(.a), d?: max(.b)}'],
  ['oplain', '{a?: integer, b?: integer}'],
  ['half', '{a: integer, b?: min(.a), c?: integer}'],
]
const REL = ['rel', '{a: integer, b: .a}']
const OREL = ['orel', '{a?: integer, b?: .a}']
const OUTSIDE = [['out', '{a: integer, b: min($.k)}'], ['oout', '{a?: integer, b?: min($.k)}']]

const W = {
  'as': (b) => b,
  'star': (b) => '*' + b,
  'close': (b) => 'close(' + b + ')',
  'star-close': (b) => '*close(' + b + ')',
  'open': (b) => 'open(' + b + ')',
  'star-open': (b) => '*open(' + b + ')',
  'hide': (b) => 'hide(' + b + ')',
  'star-hide': (b) => '*hide(' + b + ')',
  'copy': (b) => 'copy(' + b + ')',
  'star-copy': (b) => '*copy(' + b + ')',
  'type': (b) => 'type(' + b + ')',
  'deprecate': (b) => 'deprecate(' + b + ')',
  'star-deprecate': (b) => '*deprecate(' + b + ')',
  'or-string': (b) => b + ' | string',
  'star-or-string': (b) => '*' + b + ' | string',
  'star-close-or-string': (b) => '*close(' + b + ') | string',
  'close-or-string': (b) => 'close(' + b + ') | string',
  'meet': (b) => b + ' & {}',
  'close-meet': (b) => 'close(' + b + ') & {a: integer}',
  'maybe': (b) => 'maybe(' + b + ')',
  'must': (b) => 'must(' + b + ', "m")',
  'star-must': (b) => '*must(' + b + ', "m")',
  'close-must': (b) => 'close(must(' + b + ', "m"))',
  'star-type': (b) => '*type(' + b + ')',
  'close-copy': (b) => 'close(copy(' + b + '))',
  'star-close-close': (b) => '*close(close(' + b + '))',
  'pref': (b) => 'pref(' + b + ')',
  'pref-close': (b) => 'pref(close(' + b + '))',
}
const WRITTEN = ['as', 'star', 'close', 'star-close', 'open', 'star-open', 'hide', 'star-hide', 'copy',
  'star-copy', 'type', 'deprecate', 'star-deprecate', 'or-string', 'star-or-string', 'star-close-or-string',
  'close-or-string', 'meet', 'close-meet', 'maybe', 'must', 'star-type', 'close-copy', 'star-close-close',
  'pref', 'pref-close']
const REACHED = ['as', 'star', 'close', 'star-close', 'open', 'star-open', 'hide', 'star-hide', 'copy',
  'star-copy', 'type', 'deprecate', 'star-deprecate', 'or-string', 'star-or-string', 'star-close-or-string',
  'close-or-string', 'meet', 'close-meet', 'maybe', 'must', 'star-must', 'close-must', 'star-type',
  'close-copy', 'star-close-close', 'pref', 'pref-close']
const CHOSEN = ['as', 'star', 'close', 'star-close', 'open', 'star-open', 'hide', 'star-hide', 'copy',
  'star-copy', 'type', 'deprecate', 'star-deprecate', 'close-meet', 'maybe', 'must', 'star-must',
  'close-must', 'star-type', 'close-copy', 'star-close-close', 'pref', 'pref-close']

const field = ['field', (w) => 'x: ' + w, (d) => 'x: ' + d]
const member = ['member', (w) => 'x: {k: ' + w + '}', (d) => 'x: {k: ' + d + '}']
const template = ['template', (w) => 'x: {&: ' + w + '}', (d) => 'x: {k: ' + d + '}']
const starMember = ['star-member', (w) => 'x: *{k: ' + w + '}', (d) => 'x: {k: ' + d + '}']
const element = ['element', (w) => 'x: [' + w + ']', (d) => 'x: [' + d + ']']
const WRITTEN_PLACES = [
  field, member, template, starMember,
  ['closed-member', (w) => 'x: close({k: ' + w + '})', (d) => 'x: {k: ' + d + '}'],
  element,
  ['list-template', (w) => 'x: [&: ' + w + ']', (d) => 'x: [' + d + ']'],
  ['by-path', (w) => 't: type(' + w + ')\nx: $.t', (d) => 'x: ' + d],
  ['by-star-path', (w) => 't: type(' + w + ')\nx: *$.t', (d) => 'x: ' + d],
  ['by-name', (w) => '%N = ' + w + '\nx: %N', (d) => 'x: ' + d],
  ['by-star-name', (w) => '%N = ' + w + '\nx: *%N', (d) => 'x: ' + d],
  ['by-close-path', (w) => 't: type(' + w + ')\nx: close($.t)', (d) => 'x: ' + d],
  ['by-star-close-path', (w) => 't: type(' + w + ')\nx: *close($.t)', (d) => 'x: ' + d],
]

// [name, what is declared above `x`, what the wrap stands around]
const REACHED_SOURCES = [
  ['path', (bag) => 'u: type(' + bag + ')\n', () => '$.u'],
  ['name', (bag) => '%U = ' + bag + '\n', () => '%U'],
]
const CHOSEN_SOURCES = [
  ['direct', () => '', (bag) => '(' + bag + ' | string)'],
  ['path', (bag) => 'u: type(' + bag + ' | string)\n', () => '$.u'],
  ['name', (bag) => '%U = ' + bag + ' | string\n', () => '%U'],
  ['path-rev', (bag) => 'u: type(string | ' + bag + ')\n', () => '$.u'],
  ['path-map', (bag) => 'u: type(' + bag + ' | {z: integer})\n', () => '$.u'],
]

const DATA = {
  map: [
    ['right', '{a: 1, b: 2}'], ['fails', '{a: 3, b: 1}'], ['a-kind', '{a: "s", b: 2}'],
    ['b-kind', '{a: 1, b: "s"}'], ['extra', '{a: 1, b: 2, c: 1}'], ['no-b', '{a: 1}'],
    ['no-a', '{b: 2}'], ['empty', '{}'], ['scalar', '5'], ['string', '"s"'], ['list', '[1, 2]'],
    ['equal', '{a: 2, b: 2}'],
  ],
  deep: [
    ['right', '{a: 1, b: {c: 2}}'], ['fails', '{a: 3, b: {c: 1}}'], ['a-kind', '{a: "s", b: {c: 2}}'],
    ['b-kind', '{a: 1, b: 2}'], ['extra', '{a: 1, b: {c: 2}, c: 1}'], ['no-b', '{a: 1}'],
    ['no-a', '{b: {c: 2}}'], ['empty', '{}'], ['scalar', '5'], ['string', '"s"'],
    ['deep-extra', '{a: 1, b: {c: 2, e: 1}}'], ['deep-kind', '{a: 1, b: {c: "s"}}'],
  ],
  two: [
    ['right', '{a: 1, b: 2, d: 2}'], ['fails', '{a: 1, b: 2, d: 3}'], ['a-kind', '{a: "s", b: 2}'],
    ['b-kind', '{a: 1, b: "s", d: 1}'], ['extra', '{a: 1, b: 2, c: 1}'], ['no-b', '{a: 1, d: 1}'],
    ['no-a', '{b: 2, d: 1}'], ['empty', '{}'], ['scalar', '5'], ['string', '"s"'], ['no-d', '{a: 1, b: 2}'],
  ],
  list: [
    ['right', '[1, 2]'], ['fails', '[3, 1]'], ['a-kind', '["s", 2]'], ['b-kind', '[1, "s"]'],
    ['extra', '[1, 2, 3]'], ['short', '[1]'], ['empty', '[]'], ['scalar', '5'], ['string', '"s"'],
    ['map', '{a: 1}'],
  ],
}

function dataOf(bag, other) {
  const d = DATA[bag] || DATA[bag.slice(1)] || DATA.map
  return other ? d.concat([['other', '{z: 1}']]) : d
}

function write(id, schema, data) {
  process.stdout.write([id.join('/'), '-', '-', schema.replace(/\n/g, '\\n'), data.replace(/\n/g, '\\n')].join('\t') + '\n')
}

function written(bags) {
  for (const [bn, bag] of bags) {
    for (const wn of WRITTEN) {
      for (const [pn, sch, dat] of WRITTEN_PLACES) {
        for (const [dn, d] of dataOf(bn, false)) {
          write([bn, wn, pn, dn], sch(W[wn](bag)), dat(d))
        }
        write([bn, wn, pn, 'absent'], sch(W[wn](bag)), 'zz: 1')
      }
    }
  }
}

function behind(bags, wraps, sources, places, other) {
  for (const [bn, bag] of bags) {
    const outside = OUTSIDE.some(([n]) => n === bn)
    for (const wn of wraps) {
      for (const [sn, head, ref] of sources) {
        for (const [pn, sch, dat] of places) {
          for (const [dn, d] of dataOf(bn, other).concat([['absent', null]])) {
            const schema = (outside ? 'k: integer\n' : '') + head(bag) + sch(W[wn](ref(bag)))
            const base = null === d ? 'zz: 1' : dat(d)
            const given = outside ? [['', base], ['-k', base + '\nk: 1'], ['-k-low', base + '\nk: 9']] : [['', base]]
            for (const [kn, data] of given) {
              write([bn, wn, sn + '-' + pn, dn + kn], schema, data)
            }
          }
        }
      }
    }
  }
}

if ('first' === set) {
  written(REQUIRED)
}
else if ('second' === set) {
  written(OPTIONAL)
}
else if ('third' === set) {
  behind(REQUIRED.concat([REL], OPTIONAL, [OREL]), REACHED, REACHED_SOURCES,
    [field, member, template, starMember, element], false)
}
else if ('fourth' === set) {
  behind(REQUIRED.concat([REL], OPTIONAL.slice(0, 9), OUTSIDE), CHOSEN, CHOSEN_SOURCES,
    [field, member, starMember], true)
}
else {
  process.stderr.write('usage: docs.cjs first|second|third|fourth\n')
  process.exit(2)
}
