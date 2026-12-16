/* Copyright (c) 2026 Richard Rodger, MIT License */

// The types made by the convention of `path()`, one entry of
// SCALAR_TYPES each. Twin of go/scalartype.go.


import type { Grammar } from './formatgrammar'
import { formatOf, grammarWhy } from './formatgrammar'
import { ENCODE_NAMES, decodeBytes, encodeBytes, encodedWhy, isEncodeName } from './encode'
import { cmpDigits } from './val/numcmp'


// The canonical text of what a type's grammar has read, or why there is none.
type Reading = [string, undefined] | [undefined, string]


type ScalarType = {
  name: string
  grammar: string
  canon: (text: string, grammar: string) => Reading
  order: (a: string, b: string) => number
  // Whether `order` places the pair by value. Absent, it places every
  // pair; present, `order` is a total order extending the partial one.
  ordered?: (a: string, b: string) => boolean
  // The grammars a second argument of the call may name in place of `grammar`.
  encodings?: string[]
  // The length `len` reads in a value. Absent, a value has none.
  size?: (text: string) => number
}


const DIGITS = /^[0-9]+$/

// An identifier of digits is numeric, and below any other.
function cmpIdent(a: string, b: string): number {
  const an = DIGITS.test(a)
  const bn = DIGITS.test(b)
  return an && bn ? cmpDigits(a, b) : an ? -1 : bn ? 1 : a < b ? -1 : a > b ? 1 : 0
}


// The build is no part of precedence.
function semverParts(s: string): [string[], string[] | undefined] {
  const plus = s.indexOf('+')
  const v = -1 === plus ? s : s.slice(0, plus)
  const dash = v.indexOf('-')
  return -1 === dash ? [v.split('.'), undefined] :
    [v.slice(0, dash).split('.'), v.slice(dash + 1).split('.')]
}


// Precedence, by section 11 of semver.org 2.0.0.
function semverOrder(a: string, b: string): number {
  const [ac, ap] = semverParts(a)
  const [bc, bp] = semverParts(b)
  for (let i = 0; i < 3; i++) {
    const c = cmpDigits(ac[i], bc[i])
    if (0 !== c) {
      return Math.sign(c)
    }
  }
  if (undefined === ap || undefined === bp) {
    return undefined === ap ? (undefined === bp ? 0 : 1) : -1
  }
  for (let i = 0; i < ap.length && i < bp.length; i++) {
    const c = cmpIdent(ap[i], bp[i])
    if (0 !== c) {
      return Math.sign(c)
    }
  }
  return ap.length === bp.length ? 0 : ap.length < bp.length ? -1 : 1
}


const SEMVER: ScalarType = {
  name: 'semver',
  grammar: 'semver',
  canon: (text: string) => [text, undefined],
  order: semverOrder,
}


function leapYear(y: number): boolean {
  return 0 === y % 4 && (0 !== y % 100 || 0 === y % 400)
}


function monthDays(y: number, m: number): number {
  return 2 === m ? (leapYear(y) ? 29 : 28) :
    4 === m || 6 === m || 9 === m || 11 === m ? 30 : 31
}


function pad(n: number, width: number): string {
  return String(n).padStart(width, '0')
}


// A full-time in UTC, and the days (-1, 0 or 1) its offset moves the date.
// The second is kept as written, so a leap second stays one.
function utcClock(text: string): [string, number] {
  const [, digits, zone] = /^.{8}(?:\.([0-9]+))?(.*)$/.exec(text) as string[]
  const frac = (digits ?? '').replace(/0+$/, '')
  const off = 'Z' === zone.toUpperCase() ? 0 : ('-' === zone[0] ? -1 : 1) *
    (Number(zone.slice(1, 3)) * 60 + Number(zone.slice(4, 6)))
  const at = Number(text.slice(0, 2)) * 60 + Number(text.slice(3, 5)) - off
  const shift = Math.floor(at / 1440)
  const min = at - shift * 1440
  return [pad(Math.floor(min / 60), 2) + ':' + pad(min % 60, 2) + text.slice(5, 8) +
    ('' === frac ? '' : '.' + frac) + 'Z', shift]
}


// The date-time's instant, written in UTC.
function datetimeCanon(text: string): Reading {
  let y = Number(text.slice(0, 4))
  let m = Number(text.slice(5, 7))
  let d = Number(text.slice(8, 10))
  const [clock, shift] = utcClock(text.slice(11))
  if (shift < 0) {
    if (1 < d) {
      d--
    }
    else {
      y = 1 === m ? y - 1 : y
      m = 1 === m ? 12 : m - 1
      d = monthDays(y, m)
    }
  }
  else if (0 < shift) {
    if (d < monthDays(y, m)) {
      d++
    }
    else {
      y = 12 === m ? y + 1 : y
      m = 12 === m ? 1 : m + 1
      d = 1
    }
  }
  return y < 0 ? [undefined, 'its instant in UTC is before 0000-01-01'] :
    9999 < y ? [undefined, 'its instant in UTC is after 9999-12-31'] :
      [pad(y, 4) + '-' + pad(m, 2) + '-' + pad(d, 2) + 'T' + clock, undefined]
}


// Canonical texts in UTC order as their first `width` characters do,
// and then as their fractions of a second, which carry no trailing zero.
function clockOrder(width: number): (a: string, b: string) => number {
  return (a: string, b: string) => {
    const c = cmpText(a.slice(0, width), b.slice(0, width))
    return 0 !== c ? c : cmpText(a.slice(width + 1, -1), b.slice(width + 1, -1))
  }
}


function cmpText(a: string, b: string): number {
  return a < b ? -1 : a > b ? 1 : 0
}


const DAY = 86400n

// The mean month of the Gregorian calendar's 400-year cycle, in seconds.
const MEAN_MONTH = 146097n * DAY / 4800n

const DATE_UNITS: Record<string, [bigint, bigint]> = {
  Y: [12n, 0n], M: [1n, 0n], W: [0n, 7n * DAY], D: [0n, DAY],
}

const TIME_UNITS: Record<string, [bigint, bigint]> = {
  H: [0n, 3600n], M: [0n, 60n], S: [0n, 1n],
}


// A duration's value: its months, and its seconds.
function durationValue(text: string): [bigint, bigint] {
  let months = 0n
  let seconds = 0n
  let units = DATE_UNITS
  let digits = ''
  for (const c of text.slice(1).toUpperCase()) {
    if ('T' === c) {
      units = TIME_UNITS
    }
    else if (c <= '9') {
      digits += c
    }
    else {
      months += units[c][0] * BigInt(digits)
      seconds += units[c][1] * BigInt(digits)
      digits = ''
    }
  }
  return [months, seconds]
}


// The units from the first that is not zero to the last, as RFC 3339's
// grammar skips no unit between the first and the last.
function unitRun(ns: bigint[], names: string): string {
  let first = 0
  let last = ns.length - 1
  while (first <= last && 0n === ns[first]) {
    first++
  }
  while (first < last && 0n === ns[last]) {
    last--
  }
  let out = ''
  for (let i = first; i <= last; i++) {
    out += ns[i] + names[i]
  }
  return out
}


function durationCanon(text: string): Reading {
  const [months, seconds] = durationValue(text)
  const date = unitRun([months / 12n, months % 12n, seconds / DAY], 'YMD')
  const rest = seconds % DAY
  const time = unitRun([rest / 3600n, rest % 3600n / 60n, rest % 60n], 'HMS')
  return ['P' + date + ('' !== time ? 'T' + time : '' === date ? 'T0S' : ''), undefined]
}


// The days from the first of each month of two 400-year cycles to the
// first of the next, and for each count of months below a cycle the
// fewest and most days it spans from the first of a month.
let monthStarts: number[] | undefined
const monthSpans = new Map<number, [bigint, bigint]>()


function monthSpan(k: bigint): [bigint, bigint] {
  const r = Number(k % 4800n)
  let span = monthSpans.get(r)
  if (undefined === span) {
    if (undefined === monthStarts) {
      monthStarts = [0]
      for (let i = 0; i < 9600; i++) {
        monthStarts.push(monthStarts[i] + monthDays(Math.floor(i / 12), i % 12 + 1))
      }
    }
    let lo = Infinity
    let hi = 0
    for (let i = 0; i < 4800; i++) {
      const days = monthStarts[i + r] - monthStarts[i]
      lo = Math.min(lo, days)
      hi = Math.max(hi, days)
    }
    span = [BigInt(lo), BigInt(hi)]
    monthSpans.set(r, span)
  }
  const cycles = k / 4800n * 146097n
  return [cycles + span[0], cycles + span[1]]
}


// By mean length, which extends the order of `durationOrdered`.
function durationOrder(a: string, b: string): number {
  const [am, as] = durationValue(a)
  const [bm, bs] = durationValue(b)
  const d = (am - bm) * MEAN_MONTH + as - bs
  return d < 0n ? -1 : 0n < d ? 1 : 0
}


// One duration is at most another when it is not longer from the first
// of any month, so P1M and P30D are neither.
function durationOrdered(a: string, b: string): boolean {
  const [am, as] = durationValue(a)
  const [bm, bs] = durationValue(b)
  if (am === bm) {
    return true
  }
  const [lo, hi] = monthSpan(am < bm ? bm - am : am - bm)
  const ds = am < bm ? bs - as : as - bs
  return 0n <= lo * DAY + ds || hi * DAY + ds <= 0n
}


const DATE: ScalarType = {
  name: 'date',
  grammar: 'date',
  canon: (text: string) => [text, undefined],
  order: cmpText,
}


const TIME: ScalarType = {
  name: 'time',
  grammar: 'time',
  canon: (text: string) => [utcClock(text)[0], undefined],
  order: clockOrder(8),
}


const DATETIME: ScalarType = {
  name: 'datetime',
  grammar: 'date-time',
  canon: datetimeCanon,
  order: clockOrder(19),
}


const DURATION: ScalarType = {
  name: 'duration',
  grammar: 'duration',
  canon: durationCanon,
  order: durationOrder,
  ordered: durationOrdered,
}


const UUID: ScalarType = {
  name: 'uuid',
  grammar: 'uuid',
  canon: (text: string) => [text.toLowerCase(), undefined],
  order: cmpText,
}


function ipv4Octets(text: string): number[] {
  return text.split('.').map(Number)
}


function cmpNumbers(a: number[], b: number[]): number {
  const i = a.findIndex((n, j) => n !== b[j])
  return -1 === i ? 0 : a[i] < b[i] ? -1 : 1
}


const IPV4: ScalarType = {
  name: 'ipv4',
  grammar: 'ipv4',
  canon: (text: string) => [text, undefined],
  order: (a: string, b: string) => cmpNumbers(ipv4Octets(a), ipv4Octets(b)),
}


// An address's groups, with `::` written out as zero groups. The octets
// of an embedded IPv4 address may carry the leading zeros an address
// literal allows.
function ipv6Groups(text: string): number[] {
  const groups = (part: string): number[] => '' === part ? [] :
    part.split(':').flatMap((g) => g.includes('.') ?
      [0, 2].map((i) => ipv4Octets(g)[i] * 256 + ipv4Octets(g)[i + 1]) : [parseInt(g, 16)])
  const gap = text.indexOf('::')
  if (-1 === gap) {
    return groups(text)
  }
  const head = groups(text.slice(0, gap))
  const tail = groups(text.slice(gap + 2))
  return [...head, ...Array(8 - head.length - tail.length).fill(0), ...tail]
}


// RFC 5952's text: section 4's, with section 5's dotted quad for an
// IPv4-mapped address.
function ipv6Text(gs: number[]): string {
  if (gs.slice(0, 5).every((g) => 0 === g) && 0xffff === gs[5]) {
    return '::ffff:' + [gs[6] >> 8, gs[6] & 255, gs[7] >> 8, gs[7] & 255].join('.')
  }
  let run = -1
  let len = 1
  for (let i = 0; i < 8; i++) {
    let j = i
    while (j < 8 && 0 === gs[j]) {
      j++
    }
    if (len < j - i) {
      run = i
      len = j - i
    }
    i = j
  }
  const hex = gs.map((g) => g.toString(16))
  return -1 === run ? hex.join(':') :
    hex.slice(0, run).join(':') + '::' + hex.slice(run + len).join(':')
}


const IPV6: ScalarType = {
  name: 'ipv6',
  grammar: 'ipv6',
  canon: (text: string) => [ipv6Text(ipv6Groups(text)), undefined],
  order: (a: string, b: string) => cmpNumbers(ipv6Groups(a), ipv6Groups(b)),
}


const UNRESERVED = /[A-Za-z0-9._~-]/

// A percent-encoded unreserved character decoded, and every other
// percent-encoding's hex digits upper case.
function pctNormal(text: string): string {
  return text.replace(/%([0-9A-Fa-f]{2})/g, (_m, hex: string) => {
    const c = String.fromCharCode(parseInt(hex, 16))
    return UNRESERVED.test(c) ? c : '%' + hex.toUpperCase()
  })
}


// A host in lower case, its percent-encodings' hex digits kept upper case.
function hostLower(host: string): string {
  return host.replace(/%..|[^%]+/g, (s) => '%' === s[0] ? s : s.toLowerCase())
}


// RFC 3986 section 5.2.4, for a path that begins with "/".
function removeDots(path: string): string {
  let out = ''
  let rest = path
  while ('' !== rest) {
    const end = rest.indexOf('/', 1)
    const seg = -1 === end ? rest : rest.slice(0, end)
    const after = -1 === end ? '' : rest.slice(end)
    if ('/..' === seg) {
      out = out.slice(0, Math.max(0, out.lastIndexOf('/')))
    }
    if ('/.' === seg || '/..' === seg) {
      rest = '/' + after.slice(1)
    }
    else {
      out += seg
      rest = after
    }
  }
  return out
}


// RFC 3986 section 6.2.2's normalisation, which holds for every scheme.
function uriCanon(text: string): Reading {
  const colon = text.indexOf(':')
  const scheme = text.slice(0, colon).toLowerCase()
  let rest = pctNormal(text.slice(colon + 1))
  const tailAt = rest.search(/[?#]/)
  const tail = -1 === tailAt ? '' : rest.slice(tailAt)
  rest = -1 === tailAt ? rest : rest.slice(0, tailAt)
  let auth: string | undefined
  if (rest.startsWith('//')) {
    const end = rest.indexOf('/', 2)
    auth = -1 === end ? rest.slice(2) : rest.slice(2, end)
    rest = -1 === end ? '' : rest.slice(end)
    const at = auth.indexOf('@') + 1
    const [, host, port] = /^(\[[^\]]*\]|[^:]*)(.*)$/.exec(auth.slice(at)) as string[]
    auth = auth.slice(0, at) + (/^\[[0-9A-Fa-f:]/.test(host) ?
      '[' + ipv6Text(ipv6Groups(host.slice(1, -1))) + ']' : hostLower(host)) + port
  }
  let path = rest.startsWith('/') ? removeDots(rest) : rest
  path = undefined === auth && path.startsWith('//') ? '/.' + path : path
  return [scheme + ':' + (undefined === auth ? '' : '//' + auth) + path + tail, undefined]
}


const URI: ScalarType = {
  name: 'uri',
  grammar: 'uri',
  canon: uriCanon,
  order: cmpText,
}


const ATOMS = /^[A-Za-z0-9!#$%&'*+\/=?^_`{|}~-]+(\.[A-Za-z0-9!#$%&'*+\/=?^_`{|}~-]+)*$/

// RFC 5321's mailbox. A quoted local part is the text it quotes, written
// bare where that is a dot-string, the domain is lower case, and an
// address literal is the address as ipv4 and ipv6 write it.
function emailCanon(text: string): Reading {
  const at = text.lastIndexOf('@')
  let local = text.slice(0, at)
  const domain = text.slice(at + 1)
  if ('"' === local[0]) {
    const value = local.slice(1, -1).replace(/\\(.)/g, '$1')
    local = ATOMS.test(value) ? value : '"' + value.replace(/["\\]/g, '\\$&') + '"'
  }
  const literal = /^\[(?:([Ii][Pp][Vv]6:)(.*)|(.*))\]$/.exec(domain)
  return [local + '@' + (null == literal ? domain.toLowerCase() :
    undefined !== literal[1] ? '[IPv6:' + ipv6Text(ipv6Groups(literal[2])) + ']' :
      '[' + ipv4Octets(literal[3]).join('.') + ']'), undefined]
}


const EMAIL: ScalarType = {
  name: 'email',
  grammar: 'email',
  canon: emailCanon,
  order: cmpText,
}


// The bytes of a canonical text, which is standard base64 whatever the call read.
function canonBytes(text: string): number[] {
  return decodeBytes(text, 'base64') as number[]
}


// Byte by byte, unsigned, a prefix first.
function bytesOrder(a: string, b: string): number {
  const x = canonBytes(a)
  const y = canonBytes(b)
  for (let i = 0; i < x.length && i < y.length; i++) {
    if (x[i] !== y[i]) {
      return x[i] < y[i] ? -1 : 1
    }
  }
  return Math.sign(x.length - y.length)
}


const BYTES: ScalarType = {
  name: 'bytes',
  grammar: 'base64',
  canon: (text: string, grammar: string) =>
    [encodeBytes(decodeBytes(text, grammar) as number[], 'base64'), undefined],
  order: bytesOrder,
  encodings: ENCODE_NAMES,
  size: (text: string) => canonBytes(text).length,
}


const SCALAR_TYPES: ScalarType[] = [SEMVER, DATE, TIME, DATETIME, DURATION,
  UUID, URI, IPV4, IPV6, EMAIL, BYTES]


const grammars = new Map<string, Grammar[]>()


// "an" where a name begins with a vowel's sound: the u of uuid and uri
// is said "you".
function article(name: string): string {
  return /^[aeio]/.test(name) ? 'an' : 'a'
}


// The type of a kind marker, or of a type's name.
function scalarType(marker: any): ScalarType | undefined {
  return SCALAR_TYPES.find((t) => marker === t || marker === t.name)
}


function grammarsOf(grammar: string): Grammar[] {
  let gs = grammars.get(grammar)
  if (undefined === gs) {
    gs = formatOf(grammar)[0]?.gs as Grammar[]
    grammars.set(grammar, gs)
  }
  return gs
}


// The canonical text of the value, or why there is none.
function readScalar(t: ScalarType, text: string, grammar: string = t.grammar): Reading {
  const why = isEncodeName(grammar) ? encodedWhy(text, grammar) :
    grammarWhy(grammarsOf(grammar), text)
  return undefined === why ? t.canon(text, grammar) : [undefined, why]
} /* node:coverage ignore next 10 */


export type { ScalarType }

export {
  SCALAR_TYPES,
  article,
  readScalar,
  scalarType,
}
