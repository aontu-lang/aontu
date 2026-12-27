/* Copyright (c) 2025 Richard Rodger, MIT License */


import type { HostVars, TrustOptions, Val } from './type'

import { sharedEngine } from './engine'
import { holds, overOpen } from './unify'
import {
  dirname, isAbsolute, join as pathJoin, relative as pathRelative,
  resolve as pathResolve,
} from 'node:path'

import { descErr, framed, getHint, makeNilErr } from './err'
import { codeClass } from './hints'
import { aliasPathSegment } from './aliasname'
import { ownRead } from './val/ConstraintVal'
import { ConjunctVal, bareDirective, holdsRef, placeTerms, unmarkedTemplate } from './val/ConjunctVal'
import { CloseFuncVal } from './val/CloseFuncVal'
import { OpenFuncVal } from './val/OpenFuncVal'
import { spreadId } from './val/Val'
import { bagOf } from './val/SealVal'
import { walkVals, collectNils, nilWithin, refusedIn, unreached } from './walk'
import { sizingResidue, templateDeclares } from './val/BagVal'
import { MapVal } from './val/MapVal'
import { collectDeprecations, walkBagVals, deprecationMessage,
  includeOpts,
} from './utility'
import { subsumeNode, effectiveDefault, newPairs } from './subsume'
import { noPathFinding } from './query'
import { fillDiff } from './admit'
import { genToward } from './val/admission'
import { genPlain } from './val/genwrite'
import { relationErrors } from './relation'
import { aliasErrors } from './alias'
import { cmpCodePoint } from './keyorder'
import { pointerOf } from './sourcemap'
import { filedPaths } from './lang'


export type VetVerdict = 'valid' | 'invalid' | 'incomplete' | 'error'

export type VetRole = 'data' | 'schema'

export type VetSite = {
  file: string
  row: number
  col: number
  len: number
  role: VetRole
  src?: string
  value?: string
}

export type VetFinding = {
  code: string
  class: string
  severity: 'error' | 'warning' | 'info'
  path: string
  message: string

  hint?: string

  sites: VetSite[]
  expected?: string
  actual?: string
  note?: string
  // The path as an RFC 6901 pointer, unambiguous where a key holds a dot.
  pointer?: string
}

export type VetCoverage = {
  checked: number
  declared: number
  // Data leaves in all, under `coverageAt` when it is given. `checked`
  // over this is the ratio a reader wants.
  leaves: number
  unchecked: string[]
  // The SHALLOWEST declarations no data path met.
  unused: string[]
  // NO data leaf was constrained, over a document that has leaves.
  // The exact condition of the `"*"` failure, and what
  // `--strict-coverage` exits 1 on.
  vacuous: boolean
}

export type VetReport = {
  verdict: VetVerdict
  truncated: boolean
  findings: VetFinding[]
  // Absent unless the run asked for it.
  coverage?: VetCoverage
}

export type VetOptions = {
  at?: string          // validate against this path of the schema
  closed?: boolean     // close() the anchor for this run
  partial?: boolean    // residue is not a failure
  maxErrors?: number   // cap the finding list (default 20)

  // Account for what the check examined (G11 phase 5). Off by default:
  // the report gains a `coverage` object only when this is set, so no
  // existing caller's report changes shape.
  coverage?: boolean
  coverageAt?: string
  schemaUrl?: string
  dataUrl?: string     // provenance label for data sites

  schemaPath?: string
  dataPath?: string

  // G12: a member the schema supplies and the data lacks is vet_filled.
  noFill?: boolean
  // G12: every data number read by its exact value.
  exactNumbers?: boolean

  trust?: TrustOptions

  // Extensions additionally read as text (the CLI's `--text-ext`).
  // Rides beside `trust` because it is the other half of what an
  // include may read.
  textExt?: string[]
  bytesExt?: string[]

  hostVars?: HostVars
  readByExtension?: boolean
}


// The default cap, exported because the CLI applies it to the WHOLE
// report across several data files and must not carry a second copy of
// the number (ts/src/cli.ts).
export const VET_MAX_ERRORS = 20

const DEFAULT_SCHEMA_URL = 'schema'
const DEFAULT_DATA_URL = 'data'


function stampUrl(v: any, url: string, seen?: Set<string>): Set<string> {
  const urls = seen ?? new Set<string>()
  urls.add(url)
  const seenVals = new Set<any>()
  const stamp = (n: any): boolean => {
    if (null == n.site.url || '' === n.site.url) {
      n.site.url = url
    }
    urls.add(n.site.url)
    // The refused value of a custom expression, which the walk passes by.
    undefined !== n.refusal && walkVals(n.refusal[0], stamp, seenVals)
    return true
  }
  walkVals(v, stamp, seenVals)
  return urls
}


type Prov = {
  // The urls the data walk reached. Roles are decided by membership,
  // on the RAW url -- never by a name comparison.
  data: Set<string>
  schemaUrl?: string
  schemaPath?: string
  dataUrl?: string
  dataPath?: string
  // Each sum the data writes, by its place.
  sums?: Map<string, any>
}


export function displayFile(
  url: string, label: string, path?: string): string {
  if (url === label || null == path || '' === url || !isAbsolute(url)) {
    return url
  }
  const rel = pathRelative(dirname(pathResolve(path)), url)
  const dir = dirname(label)
  return '.' === dir ? rel : pathJoin(dir, rel)
}


function displayOf(file: string, role: VetRole, prov: Prov): string {
  return 'data' === role
    ? displayFile(file, prov.dataUrl ?? file, prov.dataPath)
    : displayFile(file, prov.schemaUrl ?? file, prov.schemaPath)
}


function roleOf(file: string, prov: Prov): VetRole {
  return prov.data.has(file) ? 'data' : 'schema'
}


function pathText(path?: string[]): string {
  return '$' + (null != path && 0 < path.length ? '.' + path.map((p: any) =>
    'string' === typeof p ? aliasPathSegment(p) : p).join('.') : '')
}


function atPath(at: string): string[] {
  return at.replace(/^\$\.?/, '').split('.').filter((s: string) => '' !== s)
}


function pointed(f: VetFinding, path: any[]): VetFinding {
  return { ...f, pointer: pointerOf(path.map((p: any) => aliasPathSegment(String(p)))) }
}


// The lint of ruling 34: each `$` path of a file included below the top, which reads from where the file landed.
function filedFindings(docs: any[], prov: Prov): VetFinding[] {
  return docs.flatMap((doc: any) => filedPaths(doc).map(({ ref, at }) => pointed({
    code: 'file_root_path',
    class: codeClass('file_root_path'),
    severity: 'warning',
    path: pathText(at),
    message: ref.canon + ' reads from ' + pathText(ref.froot) +
      ', where its file is included; $$ reads the global root',
    sites: [siteOf(ref, prov) as VetSite],
  }, at)))
}


// Where to read a meet that was made, not written: at a check in it, or at its first written term.
function writtenIn(v: any): any {
  if (true !== v.isConjunct || 0 <= v.site.row) {
    return v
  }
  let out = v
  for (const term of v.peg) {
    const t = writtenIn(term)
    if (true === t.isConstraint && 0 <= t.site.row) {
      return t
    }
    if (0 > out.site.row) {
      out = t
    }
  }
  return out
}


// The first check, as the schema writes them, that holds one of these paths, and where. A template's stand elsewhere, so
// a cycle that only those close is the first one met.
function firstLoop(schema: any, loops: { ref: any, path: string[] }[]): { ref: any, path: string[] } {
  let first: { ref: any, path: string[] } | undefined
  const passed = new Set<any>()
  const each = (v: any, visit: (t: any) => void, seen: Set<any> = new Set()) =>
    walkVals(v, (t: any) => (visit(t), undefined === first), seen)
  each(schema, (v: any) => {
    each(v.spread?.cj, () => undefined, passed)
    each(true === v.isConstraint ? v : undefined, (t: any) => {
      first ??= loops.filter(({ ref }) => true === t.isRef && t.site.row === ref.site.row &&
        t.site.col === ref.site.col && t.site.url === ref.site.url).map(({ ref }) => ({ ref, path: v.path }))[0]
    })
  }, passed)
  return first ?? loops[0]
}


const waits = (v: any): boolean => null != v.pending


// The schema's first written check among the arms of a choice that it was met into and emptied.
function checkIn(v: any, prov: Prov): any {
  if (true === v?.isConstraint) {
    return 0 <= v.site.row && 'schema' === roleOf(v.site.url, prov) ? v : undefined
  }
  const arms = true === v?.isConjunct || true === v?.isDisjunct ? v.peg : true === v?.isPref ? [v.peg] : []
  return arms.map((arm: any) => checkIn(arm, prov)).filter((c: any) => undefined !== c)
    .sort((a: any, b: any) => a.site.row - b.site.row || a.site.col - b.site.col)[0]
}


function siteOf(made: any, prov: Prov): VetSite | undefined {
  if (null == made) {
    return undefined
  }
  const v = writtenIn(made)
  const file = v.site.url
  const role = roleOf(file, prov)
  return {
    file: displayOf(file, role, prov),
    row: v.site.row,
    col: v.site.col,
    len: v.site.len,
    role,
    src: v.site.src,
    value: framed(made),
  }
}


// The data site first — it is the thing to fix — then the schema site.
// The underlying NilVal fields are untouched: this is a report-layer
// projection, so the existing error.tsv assertions do not move.
function sitesOf(nil: any, prov: Prov): VetSite[] {
  const sites: VetSite[] = [siteOf(nil.primary ?? nil, prov) as VetSite]

  const emptied = true === nil.primary?.isDisjunct && true === nil.secondary?.isTop
  const secondary = siteOf((emptied && checkIn(nil.primary, prov)) || nil.secondary, prov)
  if (null != secondary) {
    sites.push(secondary)
  }

  // A sum of literals is made as it is read, at no place: beside no value of the data's the finding names it as written.
  const sum = siteOf(prov.sums?.get(nil.path.join('\u0000')), prov)
  const minted = sites.findIndex((s) => s.row < 0)
  if (undefined !== sum && 0 <= minted && !sites.some((s) => 'data' === s.role)) {
    sites[minted] = { ...sum, len: -1, src: '' }
  }

  return [
    ...sites.filter((s) => 'data' === s.role),
    ...sites.filter((s) => 'schema' === s.role),
  ]
}


// The value at a generated path, for the site a filled member is blamed on.
function valAt(root: any, path: string[]): any {
  let v = root
  for (const seg of path) {
    const next = Array.isArray(v?.peg) ? v.peg[Number(seg)] : v?.peg?.[seg]
    if (null == next) {
      return v
    }
    v = next
  }
  return v
}


function writtenKey(v: any, path: any[]): string {
  return [v.site.url, v.site.row, v.site.col, ...path].join('\u0000')
}


function moveTo(nil: any, path: any[]): void {
  nil.path = path
  // The message names the path.
  nil.msg = ''
}


type Anchored = { written: Set<string>, refused: Map<string, any[]> }

// A reference still reads by the path it was written at, so only what the data has refused moves here,
// and a refusal at one of the other places moves as it's reported.
function anchorRefusals(data: any, anchored: string[], ctx: any): Anchored {
  const written = new Set<string>()
  const refused = new Map<string, any[]>()
  walkVals(data, (v: any) => {
    if (true === v.isNil || (0 < v.path.length &&
      undefined !== (v.aliasDeclarationsAreRooted?.(ctx) ?? templateDeclares(v, ctx)))) {
      v.path = [...anchored, ...v.path]
      refused.set(writtenKey(v, [v.why]), v.path)
    }
    else {
      written.add(writtenKey(v, v.path))
    }
    return true
  }, new Set())
  return { written, refused }
}


function materialise(nil: any, ctx: any): void {
  if (null == nil.msg || '' === nil.msg) {
    descErr(nil, ctx)
  }
}


const UNSHAPED = 'unify_failed'


// The terminal colour escapes the parser puts in its message text. A
// RegExp built from a string, not a literal: the escape is a control
// character, and spelling it `\u001b` keeps the source readable.
const ANSI_RE = new RegExp('\u001b\\[[0-9;]*m', 'g')

function stripAnsi(s: string): string {
  return s.replace(ANSI_RE, '')
}


// The registry's hint and a code's own `details` fields: the same set
// on every finding reporting an ENGINE code.
function fromRegistry(finding: VetFinding, nil: any): VetFinding {
  const details = nil.details ?? {}

  const hint = getHint(nil.why, nil.details)
  if (null != hint && '' !== hint) {
    finding.hint = stripAnsi(hint).replace(/\s+$/, '')
  }

  if ('string' === typeof details.expected) {
    finding.expected = details.expected
  }
  if ('string' === typeof details.actual) {
    finding.actual = details.actual
  }
  if ('string' === typeof details.message) {
    finding.note = details.message
  }

  return finding
}


function findingOf(nil: any, prov: Prov): VetFinding {
  return fromRegistry({
    code: nil.why,
    class: nil.class,
    severity: 'error',
    path: pathText(nil.path),
    message: stripAnsi(nil.msg.split('\n')[0]),
    sites: sitesOf(nil, prov),
  }, nil)
}


const ORDER_PAD = 9


function pad(n: number): string {
  return String(n).padStart(ORDER_PAD, '0')
}


function orderKey(f: VetFinding, index: number): string {
  const site = f.sites[0]
  return [
    site.file,
    pad(site.row),
    pad(site.col),
    f.code,
    f.path,
    pad(index),
  ].join('\u0000')
}


// An ENGINE code at a path the caller names: class from the registry
// through NilVal.class, message materialised first (a `gen` nil has none).
export function engineFinding(
  nil: any, ctx: any, path: string): VetFinding {
  if (null == nil) {
    return fromRegistry({
      code: UNSHAPED,
      class: codeClass(UNSHAPED),
      severity: 'error',
      path,
      message: 'The document does not evaluate.',
      sites: [],
    }, { why: UNSHAPED })
  }

  materialise(nil, ctx)

  return fromRegistry({
    code: nil.why,
    class: nil.class,
    severity: 'error',
    path,
    message: stripAnsi(nil.msg.split('\n')[0]),
    sites: [],
  }, nil)
}


export function failureFinding(
  ctx: any, url?: string, failed?: any): VetFinding {
  const nil: any = ctx.err[0] ?? failed
  materialise(nil, ctx)

  const at = url ?? ''
  const urls = new Set([at])
  for (const v of [nil, nil.primary, nil.secondary]) {
    if (null == v || null == v.site) {
      continue
    }
    if (null == v.site.url || '' === v.site.url) {
      v.site.url = at
    }
    urls.add(v.site.url)
  }

  return findingOf(nil, { data: urls })
}


// Walk the evaluated schema to the anchor path: `$`, `$.a.b`, or the
// bare `a.b` a shell is likely to hand over unquoted.
export function anchorAt(root: any, at: string): Val | undefined {
  const trimmed = at.startsWith('$') ? at.slice(1) : at
  return anchorParts(root, trimmed.split('.').filter((p) => '' !== p))
}


export function anchorParts(root: any, parts: string[]): Val | undefined {
  let node: any = root
  for (const part of parts) {
    node = throughResidue(node)

    if (true === node?.isMap) {
      const peg = node.peg
      if (null == peg || !Object.prototype.hasOwnProperty.call(peg, part)) {
        return undefined
      }
      node = peg[part]
    }
    else if (true === node?.isList) {
      // CANONICAL DECIMAL, the spelling a reference uses for a list
      // index (`0`, or a non-zero digit run) -- so `$.a.01` names
      // nothing here exactly as it names nothing there.
      const peg = node.peg
      const index = Number(part)
      if (!/^(0|[1-9][0-9]*)$/.test(part) ||
        !Array.isArray(peg) || peg.length <= index) {
        return undefined
      }
      node = peg[index]
    }
    else {
      return undefined
    }
  }

  return node
}


export function throughResidue(v: any): any {
  return sizingResidue(v)?.bag ?? v
}


const COVER_TEMPLATE = '&'


function coverKids(v: any): { key: string, val: any }[] {
  const out: { key: string, val: any }[] = []
  if (true === v.isMap && null != v.peg) {
    for (const k of Object.keys(v.peg).sort(cmpCodePoint)) {
      out.push({ key: k, val: v.peg[k] })
    }
  }
  else if (true === v.isList && Array.isArray(v.peg)) {
    v.peg.forEach((m: any, i: number) => out.push({ key: String(i), val: m }))
  }
  return out
}


function coverTemplate(v: any): any {
  const cj = v?.spread?.cj
  return null != cj && true === cj.isVal && true !== cj.isTop ? cj : undefined
}


function coverDeclare(
  v: any, path: string[], out: Map<string, any>): void {
  const tpl = coverTemplate(v)
  if (null != tpl) {
    const at = [...path, COVER_TEMPLATE]
    out.set(pathText(at), tpl)
    coverDeclare(tpl, at, out)
  }
  for (const { key, val } of coverKids(v)) {
    const at = [...path, key]
    out.set(pathText(at), val)
    coverDeclare(val, at, out)
  }
}


// Every path in the data, and whether it is a LEAF -- a node with no
// children, which is where a value lives.
function coverDataPaths(
  v: any, path: string[],
  out: { path: string, leaf: boolean }[]): void {
  const kids = coverKids(v)
  if (0 < path.length) {
    out.push({ path: pathText(path), leaf: 0 === kids.length })
  }
  for (const { key, val } of kids) {
    coverDataPaths(val, [...path, key], out)
  }
}


// A spread or a key can carry a shape-preserving call or a reference,
// and coverage wants the bag under it; the seen set settles a cycle.
export function coverThrough(v: any, root: any): any {
  let at = v
  const seen = new Set<any>()
  while (null != at && !seen.has(at)) {
    if (true === at.isMap || true === at.isList) {
      return at
    }
    seen.add(at)
    if ((true === at.isCloseFunc || true === at.isTypeFunc) &&
      Array.isArray(at.peg)) {
      at = at.peg[0]
      continue
    }
    // A relative reference reads from where it was WRITTEN, not where
    // the template lands, so the engine's own resolution is the rule.
    if (true === at.isRef) {
      at = coverRefTarget(root, at.plainRefPath())
      continue
    }
    if (true === at.isRecurse) {
      at = coverRefTarget(root, at.target)
      continue
    }
    return undefined
  }
  return undefined
}


// A reference descends a list by the segment AS WRITTEN: `$.Defs.0`.
function coverRefTarget(root: any, segs: string[] | undefined): any {
  if (null == segs) {
    return undefined
  }
  let at = root
  for (const seg of segs) {
    at = true === at?.isMap || true === at?.isList ? at.peg?.[seg] : undefined
  }
  return at
}


// Walk one data path down the schema, naming the declaration that
// constrains it -- the exact key where the schema has one, else the
// covering template. Undefined when the schema declares nothing there.
function coverMatch(
  anchor: any, segs: string[], root: any): string | undefined {
  let at: any = anchor
  let decl = ''
  for (const seg of segs) {
    at = coverThrough(at, root)
    if (null == at) {
      return undefined
    }
    const named = true === at.isMap && null != at.peg ? at.peg[seg]
      : true === at.isList && Array.isArray(at.peg) ? at.peg[Number(seg)]
        : undefined
    if (null != named && true === named.isVal) {
      decl = '' === decl ? seg : decl + '.' + seg
      at = named
      continue
    }
    const tpl = coverTemplate(at)
    if (null == tpl) {
      return undefined
    }
    decl = '' === decl ? COVER_TEMPLATE : decl + '.' + COVER_TEMPLATE
    at = tpl
  }
  return '$.' + decl
}


// The SHALLOWEST members of a set of paths: one whose parent is also in
// the set is covered by naming the parent, and naming both is noise.
// `render --coverage`'s `dead` is built on the same rule.
function coverShallowest(paths: string[]): string[] {
  const held = new Set(paths)
  return paths.filter((p) => {
    for (let at = p; -1 !== at.lastIndexOf('.');) {
      at = at.slice(0, at.lastIndexOf('.'))
      if (held.has(at)) {
        return false
      }
    }
    return true
  }).sort(cmpCodePoint)
}


// The accounting itself: what the schema declared, what the data holds,
// and which of each the other met.
export function vetCoverage(
  anchor: any, dataVal: any, coverageAt: string | undefined,
  root: any): VetCoverage {
  const declarations = new Map<string, any>()
  coverDeclare(anchor, [], declarations)

  const dataPaths: { path: string, leaf: boolean }[] = []
  coverDataPaths(dataVal, [], dataPaths)

  // `--coverage-at` narrows the DATA side, which is the side a caller
  // gating one subtree is asking about. The schema side follows from
  // it: a declaration is unused only among the data actually measured.
  const under = null == coverageAt ? undefined
    : coverageAt.replace(/^\$\.?/, '')
  const inScope = (p: string): boolean => {
    if (null == under || '' === under) {
      return true
    }
    const want = '$.' + under
    return p === want || p.startsWith(want + '.')
  }

  const used = new Set<string>()
  const unchecked: string[] = []
  let checked = 0
  let leaves = 0
  for (const { path, leaf } of dataPaths) {
    if (!inScope(path)) {
      continue
    }
    const segs = path.replace(/^\$\.?/, '').split('.').filter((x) => '' !== x)
    const decl = coverMatch(anchor, segs, root)
    if (leaf) {
      leaves++
    }
    if (null == decl) {
      unchecked.push(path)
      continue
    }
    used.add(decl)
    if (leaf) {
      checked++
    }
  }

  // A declaration is met when it constrained a data path, or when a
  // declaration BENEATH it was: `$.a` is used by `$.a.b` meeting
  // `$.a.b`, and reporting the parent as unused would be false.
  const unused: string[] = []
  for (const decl of declarations.keys()) {
    const covered = used.has(decl) ||
      [...used].some((u) => u.startsWith(decl + '.'))
    if (!covered) {
      unused.push(decl)
    }
  }

  return {
    checked,
    declared: declarations.size,
    leaves,
    unchecked: coverShallowest(unchecked),
    unused: coverShallowest(unused),
    vacuous: 0 === checked && 0 < leaves,
  }
}


// The maps and lists whose template holds a bare directive at its own level, beside a term.
function directedTemplates(v: any): any[] {
  const found: any[] = []
  walkVals(v, (t: any) => {
    const terms = null == t.spread?.cj ? [] : placeTerms(t.spread.cj)
    if (terms.some(bareDirective) && !terms.every(bareDirective)) {
      found.push(t)
    }
    return true
  }, new Set())
  return found
}


// A member only the data adds holds the template's terms alone: `close() & {x: 1}` reads there as
// `close({x: 1})`, keeping its identity, so a member the schema declares doesn't meet it again.
function argumentForm(cj: any, ctx: any): any {
  const all = placeTerms(cj)
  const dirs = all.filter(bareDirective)
  // An open() holds each term open before the terms meet.
  const terms = all.filter((t: any) => !bareDirective(t)).map((t: any) =>
    dirs.some((d: any) => true === d.isOpenFunc) ?
      new OpenFuncVal({ peg: [unmarkedTemplate(t, ctx)] }, ctx) : unmarkedTemplate(t, ctx))
  let out: any = 1 === terms.length ? terms[0] : new ConjunctVal({ peg: terms }, ctx)
  if (dirs.some((t: any) => true === t.isCloseFunc)) {
    out = new CloseFuncVal({ peg: [out] }, ctx)
  }
  out.site = cj.site
  out.path = cj.path
  out._sid = spreadId(cj)
  return out
}


export function vet(
  schemaSrc: string, dataSrc: string, opts?: VetOptions): VetReport {
  const options = opts ?? {}
  const at = '' === options.at ? undefined : options.at
  const schemaUrl = options.schemaUrl ?? DEFAULT_SCHEMA_URL
  const dataUrl = options.dataUrl ?? DEFAULT_DATA_URL
  const maxErrors = options.maxErrors ?? VET_MAX_ERRORS

  const aontu = sharedEngine(includeOpts(options))
  const schemaOpts = null == options.schemaPath ?
    undefined : { path: options.schemaPath }
  const dataOpts = {
    ...(null == options.dataPath ? {} : { path: options.dataPath }),
    ...(true === options.exactNumbers ? { exactNumbers: true } : {}),
  }

  // 1. The schema alone. If it does not stand up on its own, the data
  //    is never blamed for it.
  const schemaCtx = aontu.ctx({ collect: true })
  schemaCtx.judged = true
  schemaCtx.awaits = true
  schemaCtx._loops = []
  const schemaVal: any = aontu.unify(schemaSrc, schemaOpts, schemaCtx)
  schemaCtx.root = schemaVal
  const loops = schemaCtx._loops.map((v) => ({ ref: ownRead(v, v.path, schemaCtx), path: v.path }))
    .filter(({ ref }) => undefined !== ref)
  if (0 < loops.length) {
    schemaCtx.err = []
    const { ref, path } = firstLoop(aontu.parse(schemaSrc, schemaOpts, aontu.ctx({ collect: true })), loops)
    makeNilErr(schemaCtx, 'path_cycle', ref).path = path
  }
  let held = nilWithin(schemaVal)
  // As generation does (ruling 146), a name no declaration makes is refused
  // wherever it's written, and before a refused value nothing reaches.
  if (0 === schemaCtx.err.length && undefined === held) {
    aliasErrors(schemaCtx, schemaVal)
    held = 0 < schemaCtx.err.length ? undefined : unreached(schemaVal, schemaCtx._refused)
  }
  if (0 < schemaCtx.err.length || true === schemaVal?.isNil || undefined !== held) {
    const failure: any =
      0 < schemaCtx.err.length ? schemaCtx.err[0] :
        true === schemaVal?.isNil ? schemaVal : held
    stampUrl(schemaVal, schemaUrl)
    stampUrl(failure, schemaUrl)
    materialise(failure, schemaCtx)
    return {
      verdict: 'error',
      truncated: false,
      // A schema that does not stand up: nothing here is data, so the
      // data-url set is empty and every site reads `schema`.
      findings: [pointed(findingOf(failure, { data: new Set<string>() }), failure.path)],
    }
  }

  // 2. The anchor: the whole schema, or the value at `--at`.
  let anchor: any = schemaVal
  if (null != at) {
    anchor = anchorAt(schemaVal, at)
    if (null == anchor) {
      return {
        verdict: 'error',
        truncated: false,
        findings: [pointed(noPathFinding(schemaVal, at), atPath(at))],
      }
    }
  }

  // 3. Both documents are stamped BEFORE they meet, so every site knows its own.
  const dataCtx = aontu.ctx({ collect: true })
  const dataVal: any = aontu.parse(dataSrc, dataOpts, dataCtx)
  if (0 < dataCtx.err.length || null == dataVal) {
    const failure = dataCtx.err[0]
    if (null == failure) {
      return { verdict: 'error', truncated: false, findings: [] }
    }
    failure.site.url = dataUrl
    materialise(failure, dataCtx)
    return {
      verdict: 'invalid',
      truncated: false,
      findings: [pointed(findingOf(failure, { data: new Set([dataUrl]) }), failure.path)],
    }
  }
  stampUrl(schemaVal, schemaUrl)
  const dataUrls = stampUrl(dataVal, dataUrl)
  walkVals(dataVal, (v: any) => {
    v.isData = true === v.isMap || true === v.isList
    return true
  }, new Set())
  // The projection every site in this report goes through: roles by
  // url-set membership, names by how the caller reached each document.
  const prov: Prov = {
    data: dataUrls,
    schemaUrl, schemaPath: options.schemaPath,
    dataUrl, dataPath: options.dataPath,
    sums: new Map(),
  }
  const anchored = null == at ? [] : atPath(at)
  walkBagVals(dataVal, (v: any, path: string[]): void => {
    if (true === v.isOp) {
      prov.sums!.set([...anchored, ...path].join('\u0000'), v)
    }
  })
  const { written, refused }: Anchored = null == at ? { written: new Set(), refused: new Map() } :
    anchorRefusals(dataVal, anchored, dataCtx)
  const refusalOf = (nil: any, from: any): VetFinding => {
    if (written.has(writtenKey(nil.primary ?? nil, nil.path)) ||
      anchored.some((seg, i) => seg !== String(nil.path[i]))) {
      moveTo(nil, [...anchored, ...nil.path])
    }
    materialise(nil, from)
    return pointed(findingOf(nil, prov), nil.path)
  }
  const rootLint = filedFindings(
    [aontu.parse(schemaSrc, schemaOpts, aontu.ctx({ collect: true })), dataVal], prov)

  let coverage: VetCoverage | undefined
  if (true === options.coverage) {
    const coverCtx = aontu.ctx({ collect: true })
    const settledData: any = aontu.unify(dataSrc, dataOpts, coverCtx)
    // A data document that does not stand alone is already reported by
    // the meet below; here it falls back to what was parsed, which is
    // the same paths minus whatever an include would have added.
    const measured = 0 === coverCtx.err.length && true !== settledData?.isNil
      ? settledData : dataVal
    coverage = vetCoverage(anchor, measured, options.coverageAt, schemaVal)
  }

  const lintFindings: VetFinding[] = []
  const lintCtx = schemaCtx.clone({ err: [], collect: true })
  walkBagVals(anchor, (v: any, path: string[]): void => {
    if (true === v.isDisjunct && Array.isArray(v.peg)) {
      const d = effectiveDefault(v)
      if (null != d && 'indeterminate' !== d) {
        const rest = v.peg.filter((m: any) => true !== m?.isPref)
        const state: any = {
          profile: 'values', findings: [],
          generalUrl: schemaUrl, specificUrl: schemaUrl,
          groot: schemaVal, sroot: schemaVal, gctx: lintCtx, sctx: lintCtx, pairs: newPairs(), sealed: new Map(),
        }
        // An alternative that waits for the data may yet admit the default.
        const admitted = rest.some(
          (m: any) => overOpen(m) || holds(m, waits) || 'yes' === subsumeNode(state, path, m, d))
        if (!admitted && 0 < rest.length) {
          const { site } = writtenIn(d)
          lintFindings.push(pointed({
            code: 'pref_not_instance',
            class: 'compat',
            severity: 'warning',
            path: pathText(path),
            message: 'the default ' + d.canon +
              ' is not an instance of any remaining alternative of ' +
              v.canon,
            sites: [{
              file: schemaUrl,
              row: site.row,
              col: site.col,
              len: site.len,
              role: 'schema',
              src: site.src,
              value: d.canon,
            }],
          }, path))
        }
      }
    }
  })

  const shut = (v: Val): void => {
    const bag = bagOf(v)
    if (true === options.closed && (true === bag.isMap || true === bag.isList)) {
      bag.closed = true
    }
  }
  shut(anchor)

  const ctx = aontu.ctx({ collect: true })
  ctx.awaits = ctx.judged = true
  let meetAnchor: any = anchor
  if (null == at) {
    const meetCtx = aontu.ctx({ collect: true })
    const freshSchema: any = aontu.parse(schemaSrc, schemaOpts, meetCtx)
    if (0 === meetCtx.err.length && null != freshSchema) {
      meetAnchor = freshSchema
      shut(meetAnchor)
      stampUrl(meetAnchor, schemaUrl)
      // A root meet or a template holding a bare directive settles before the data meets it, as a
      // key's does; beside a reference, which reads the data, the root's terms meet first as it's read.
      meetAnchor.own = placeTerms(meetAnchor).some(bareDirective)
      if ((meetAnchor.own || 0 < directedTemplates(meetAnchor).length) && !holdsRef(meetAnchor)) {
        const ownCtx = aontu.ctx({ collect: true })
        ownCtx.awaits = true
        meetAnchor = aontu.unify(meetAnchor, undefined, ownCtx)
      }
    }
  }
  else {
    // The data meet the schema read again, where what a check tries stays as written while a field it reads has no value.
    const keptCtx = aontu.ctx({ collect: true })
    keptCtx.judged = keptCtx.awaits = keptCtx.keeps = true
    const kept: any = aontu.unify(schemaSrc, schemaOpts, keptCtx)
    const keptAnchor = anchorAt(kept, at)
    meetAnchor = keptAnchor ?? anchor
    ; (ctx as any)._fixroot = undefined === keptAnchor ? schemaVal : kept
    shut(meetAnchor)
    stampUrl(kept, schemaUrl)
  }
  const directed = directedTemplates(meetAnchor)
  if (0 < directed.length && !holdsRef(meetAnchor)) {
    for (const bag of directed) {
      bag.spread.cj = argumentForm(bag.spread.cj, ctx)
    }
  }
  ; (ctx as any)._ownroot = schemaVal
  // The meet stands at its own address, so a path that leads into it finds it.
  const pair: Val = anchored.reduceRight((v: Val, key: string) => new MapVal({ peg: { [key]: v } }, ctx),
    new ConjunctVal({ peg: [meetAnchor, dataVal] }, ctx))
  const unreachedRefusal = refusedIn(dataVal)
  const unified: any = valAt(aontu.unify(pair, undefined, ctx), anchored)

  const seen = new Set<any>()
  // A copy a reference took of an elision evaluation raised is that refusal again.
  const elisionAt = (n: any): string => n.declaredAt + '\u0000' + n.site.row + '\u0000' + n.site.col
  const raisedAt = new Set(ctx.err.map(elisionAt))
  const again = (n: any): boolean => 'elided_value' === n.why && undefined !== n.declaredAt &&
    !ctx.err.includes(n) && raisedAt.has(elisionAt(n))
  const nils: any[] = collectNils(unified, seen).filter((n) => !again(n))
  for (const err of ctx.err) {
    if (true === err?.isNil && '|:trial-nil' !== err.why && !seen.has(err)) {
      seen.add(err)
      nils.push(err)
    }
  }

  const findings: VetFinding[] = nils.map((n) => refusalOf(n, ctx))

  const genCtx: any = aontu.ctx({ collect: true })
  genCtx.root = unified
  genCtx.probe = null != at
  const generated = genPlain(unified, genCtx)
  for (const err of genCtx.err.filter((e: any) => !again(e))) {
    // A member's copy of its template has moved what the template refused.
    const from = refused.get(writtenKey(err.primary ?? err, [err.why]))
    if (undefined !== from && from[from.length - 1] === err.path[err.path.length - 1]) {
      moveTo(err, from)
    }
    findings.push(refusalOf(err, genCtx))
  }

  if (true === options.noFill && undefined !== generated) {
    const ownCtx: any = aontu.ctx({ collect: true })
    ownCtx.awaits = true
    const ownVal: any = aontu.parse(dataSrc, dataOpts, ownCtx)
    stampUrl(ownVal, dataUrl)
    const own: any = aontu.unify(ownVal, undefined, ownCtx)
    const genOwn: any = aontu.ctx({ collect: true })
    genOwn.root = own
    // Data that does not stand on its own: what stops it is the finding.
    for (const err of ownCtx.err) {
      moveTo(err, [...anchored, ...err.path])
      materialise(err, ownCtx)
      findings.push(pointed(findingOf(err, prov), err.path))
    }
    const ownGen = 0 === ownCtx.err.length ? genPlain(own, genOwn) : undefined
    // Under --at the paths are the anchor's, as every other finding's are.
    const towardCtx = genCtx.clone({ err: [], collect: true })
    const toward = undefined === ownGen ? undefined : genToward(unified, towardCtx, ownGen)
    // Data the schema must complete at its root is filled there.
    const filled = 0 === ownCtx.err.length && undefined === ownGen ? [[]] :
      fillDiff(0 === towardCtx.err.length && undefined !== toward ? toward : generated,
        ownGen, unified)
    for (const path of filled) {
      findings.push(pointed(fromRegistry({
        code: 'vet_filled',
        class: codeClass('vet_filled'),
        severity: 'error',
        path: pathText([...anchored, ...path]),
        message: 'The schema supplies this member, and the data does not carry it.',
        sites: [siteOf(valAt(unified, path), prov) as VetSite],
      }, { why: 'vet_filled' }), [...anchored, ...path]))
    }
  }

  findings.push(...lintFindings, ...rootLint)
  for (const { val, path } of collectDeprecations(unified)) {
    const v: any = val
    // The same file/role projection sitesOf makes: the url as stamped
    // (empty when the value belongs to neither document), the role by
    // comparing it to the data document's.
    const { site } = writtenIn(v)
    const file = site.url
    findings.push(pointed({
      code: 'deprecated',
      class: 'compat',
      severity: 'warning',
      path: pathText(path),
      message: deprecationMessage(v.deprecation),
      sites: [{
        file: displayOf(file, roleOf(file, prov), prov),
        row: site.row,
        col: site.col,
        len: site.len,
        role: roleOf(file, prov),
        src: site.src,
        value: v.canon,
      }],
    }, path))
  }

  // A graph atom judges the document generation writes, so one that refuses or waits isn't judged.
  if (undefined !== generated && null == at && !findings.some((f) => 'error' === f.severity)) {
    const relCtx: any = aontu.ctx({ collect: true })
    relationErrors(relCtx, unified)
    for (const err of relCtx.err) {
      findings.push(refusalOf(err, relCtx))
    }
  }

  // A refused value the data writes where nothing generated reaches it.
  if (undefined !== unreachedRefusal && !findings.some((f) => 'error' === f.severity)) {
    const nil: any = unreachedRefusal[0]
    nil.path = [...anchored, ...unreachedRefusal[1]]
    materialise(nil, ctx)
    findings.push(pointed(findingOf(nil, prov), nil.path))
  }

  const keyed = findings.map((f, i) => ({ key: orderKey(f, i), finding: f }))
  keyed.sort((a, b) => a.key < b.key ? -1 : 1)
  let ordered = keyed.map((k) => k.finding)

  const causeKey = (f: VetFinding): string =>
    f.code + '\u0000' + f.sites.map((s) =>
      [s.file, s.row, s.col, s.role, s.value].join('\u0000')).join('\u0000')
  const depth = (f: VetFinding): number => f.path.split('.').length
  const deepest = new Map<string, VetFinding>()
  for (const f of ordered) {
    const cause = causeKey(f)
    const held = deepest.get(cause)
    if (null == held || depth(held) < depth(f)) {
      deepest.set(cause, f)
    }
  }
  const causes = new Set<string>()
  ordered = ordered.filter((f) => {
    const cause = causeKey(f)
    if (causes.has(cause) || deepest.get(cause) !== f) {
      return false
    }
    causes.add(cause)
    return true
  })

  const truncated = maxErrors < ordered.length
  const kept = truncated ? ordered.slice(0, maxErrors) : ordered

  let verdict: VetVerdict = 'valid'
  const errors = ordered.filter((f) => 'error' === f.severity)
  const unmet = errors.filter((f) => 'incomplete' === f.class).length
  if (unmet < errors.length) {
    verdict = 'invalid'
  }
  else if (0 < unmet && true !== options.partial) {
    verdict = 'incomplete'
  }

  return {
    verdict, truncated, findings: kept,
    ...(null == coverage ? {} : { coverage }),
  }
}
