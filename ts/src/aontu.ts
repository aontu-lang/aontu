/* Copyright (c) 2021-2025 Richard Rodger, MIT License */

// FIX: 1+2+3


import type { Val, AontuOptions, HostVars } from './type'
import type { PackageFile, Verified } from './mod'

import { Lang, operandFormat } from './lang'
import { Unify } from './unify'
import { AontuContext, AontuContextConfig } from './ctx'
import { MapVal } from './val/MapVal'
import { StringVal } from './val/StringVal'
import { Decimal } from './val/Decimal'
import { exactJSON } from './exactjson'
import { canonRiders, formatExplain } from './utility'
import { makeNilErr, descErr, failureText, AontuError, setColor, colorActive } from './err'
import { vet } from './vet'
import { sarifReport } from './report-sarif'
import { subsume } from './subsume'
import { trimCheck } from './trim'
import { hcanon, canonHash } from './hcanon'
import { get, why } from './query'
import { patch } from './patch'
import { diff } from './diff'
import { agentsMd } from './agentsmd'
import { allow } from './allow'
export type {
  AllowDecision, AllowOptions, AllowReason, AllowReport, AllowVerdict,
} from './allow'
import { graphOf } from './graph'
import { relationCheck, relationErrors } from './relation'
import { reachCheck } from './reach'
import { jsonSchema } from './jsonschema'
import { importJsonSchema } from './jsonschema-import'
import { readSourceMap, vetOutput } from './sourcemap'
export type { OutputUnit, SourceMap, SourceSpan, VetOutput } from './sourcemap'
import { aliasBudget, aliasErrors } from './alias'
import { unboundHole, unknownCall, tableNames } from './val/PlaceVal'
import { aliasCycle } from './cycle'
import { view, viewSet, viewTree } from './view'
import { loadProfile } from './profile'
import { desugarTemplate, resugarTemplate, markerFor } from './template'
import { format, unifiedDiff } from './format'
import { Site } from './site'
import { cmpCodePoint } from './keyorder'
import { elidedIn, unreached } from './walk'
export type { LintFinding, FormatReport, FormatOptions } from './format'
import { upgrade } from './upgrade'
export type { SourceUpgradeReport, UpgradeOptions } from './upgrade'


const VERSION = '0.77.1'


class Aontu {
  opts: AontuOptions
  lang: Lang


  constructor(popts?: AontuOptions) {
    this.opts = popts ?? {}

    ;(this.opts as any).mod = {
      ...((this.opts as any).mod ?? {}),
      eval: (this.opts as any).mod?.eval ?? ((src: string, path: string, packageFile?: PackageFile,
        verified?: Verified) => {
        const inner = new Aontu({
          ...this.opts,
          exactNumbers: undefined,
          textExt: undefined,
          bytesExt: undefined,
          packageFile: 'lists' === packageFile,
          mod: {
            // Never absent: the assignment this closure is part of has
            // already run by the time it is called.
            ...(this.opts as any).mod,
            eval: undefined,
            verified,
            depth: (((this.opts as any).mod?.depth ?? 0) as number) + 1,
          },
          hostVars: undefined,
        } as any)
        const ctx = inner.ctx({ collect: true })
        if (undefined !== packageFile) {
          const gen = inner.generate(src, { path }, ctx)
          return { gen, failed: failureText(ctx, path) }
        }
        return { hash: canonHash(inner.unify(src, { path }, ctx)) }
      }),
    }

    this.lang = new Lang(this.opts)
  }


  // Create a new context.
  ctx(cfg?: AontuContextConfig): AontuContext {
    cfg = cfg ?? {}
    cfg.fs = cfg.fs ?? this.opts.fs
    ;(cfg as any).errfs = (cfg as any).errfs ?? (this.opts as any).errfs
    // The trust profile rides the instance (its resolver is built once,
    // in the Lang constructor); the context needs it too, for the
    // budgets (G5, docs/trust.md).
    cfg.opts = cfg.opts ?? {}
    ; (cfg.opts as any).trust = (cfg.opts as any).trust ?? this.opts.trust
    if (undefined === cfg.vars && undefined !== this.opts.hostVars) {
      const host = hostValues(this.opts.hostVars)
      cfg.vars = host.vars
      cfg.texts = host.texts
    }
    const ac = new AontuContext(cfg)
    return ac
  }


  parse(src: string, opts?: AontuOptions, ac?: AontuContext): Val | undefined {
    let out: Val | undefined
    let errs: any[] = []

    if (null == src) {
      src = ''
    }

    ac = ac ?? this.ctx()
    ac.addopts({ ...(opts ?? {}), src })

    if ('string' !== typeof src) {
      out = makeNilErr(ac, 'parse_bad_src')
      errs.push(out)
    }
    else {
      const marker = findConflictMarker(src)
      const url = ac.opts.path ?? this.opts.path
      const data = this.opts.readByExtension && undefined !== operandFormat(url)
      const deep = findDeepNesting(src, 2 * ac.budget.depth, !data)
      if (-1 !== marker.offset || -1 !== deep) {
        const nil: any = makeNilErr(ac, -1 !== marker.offset ? 'merge_conflict' : 'max_depth')
        const before = src.slice(0, deep)
        nil.site.row = -1 !== marker.offset ? marker.row : before.split('\n').length
        nil.site.col = -1 !== marker.offset ? marker.col : deep - before.lastIndexOf('\n')
        nil.site.url = url
        out = nil
        errs.push(nil)
      }
    }

    if (0 === errs.length) {
      out = runparse(src, this.lang, ac)
      const past = pastDepth(out, ac.budget.depth)
      if (undefined !== past) {
        out = makeNilErr(ac, 'max_depth')
        const { row, col, url, src } = past.val.site
        out.site = new Site({ row, col, url, src })
        out.site.load = past.load
        errs.push(out)
      }
      out.deps = manifestOf(ac.manifest)
      ac.texts = includedTexts(ac)
      ac.root = out
    }

    handleErrors(errs, out, ac)

    return out
  }


  // Unify source or Val, returning a fully unified Val.
  unify(src: string | Val, opts?: AontuOptions, ac?: AontuContext | any): Val {
    let out: Val | undefined
    let errs: any[] = []

    ac = ac ?? this.ctx()
    ac.addopts({ ...(opts ?? {}), src })

    let pval: Val | undefined

    if (null == src) {
      src = ''
    }

    if ('string' === typeof src) {
      pval = this.parse(src, undefined, ac)
    }
    else if (src && src.isVal) {
      pval = src
    }
    else {
      out = makeNilErr(ac, 'unify_no_src')
      errs.push(out)
    }

    if (null != pval && 0 === errs.length) {
      // T-1: EXPANDED SIZE IS CHARGED BEFORE EVALUATION, here rather
      // than in generate, because an editor unifies on each keystroke
      // and a document too big to evaluate must be turned away there
      // too.
      const over = aliasBudget(ac as any, pval) ?? unboundHole(ac as any, pval) ??
        aliasCycle(ac as any, pval) ?? unknownCall(pval)

      if (undefined !== over) {
        out = over
        errs = [over]
      }
      else {
        ac._tableNames = tableNames(pval)
        ac._elided = elidedIn(pval)
        let uni = new Unify(pval, this.lang, ac, src)
        errs = uni.err

        // Never nullish: Unify.res starts as the root Val, unite() returns a
        // Val on every arm, and its catch-all turns a throwing node into an
        // 'internal' NilVal.
        out = uni.res
        out.graph = graphOf(out)
      }

      out.deps = pval.deps
      out.err = errs
      ac.root = out
    }

    handleErrors(errs, out, ac)

    return out as Val
  }


  generate(src: string, opts?: any, ac?: AontuContext): any {
    try {
      let out = undefined

      ac = ac ?? this.ctx()
      ac.addopts({ ...(opts ?? {}), src })

      let pval = this.parse(src, undefined, ac)

      if (undefined !== pval && 0 === pval.err.length) {

        let uval = this.unify(pval, undefined, ac)

        if (undefined !== uval && 0 === uval.err.length) {

          // An unfilled ROOT (`any`, `_`) has no bag to refuse it.
          if (true === (uval as any).isTop || true === (uval as any).isPlace) {
            ac.adderr(descErr(makeNilErr(ac as any, 'no_gen', uval), ac as any))
          }

          // A root left out of the output generates nothing, whatever its kind.
          const marked = true === (uval as any).mark?.hide || true === (uval as any).mark?.type
          out = uval.isNil ? (ac.adderr(uval as any), undefined)
            : 0 < ac.err.length || marked ? undefined
              : uval.gen(ac as any)

          if (!uval.isNil && 0 === ac.err.length) {
            aliasErrors(ac as any, uval)
            relationErrors(ac as any, uval)
            const held = 0 < ac.err.length ? undefined : unreached(uval, ac._elided)
            if (undefined !== held) {
              ac.adderr(held)
            }
            if (0 < ac.err.length) {
              out = undefined
            }
          }

          if (0 < ac.err.length) {
            if (!ac.collect) {
              throw new AontuError(ac.errmsg(), ac.err)
            }
            out = undefined
          }
        }
      }

      return out
    }
    catch (err: any) {
      if (err instanceof AontuError || true === err.aontu) {
        throw err
      }
      const unex = new AontuError('aontu: unexpected error: ' + err.message)
      Object.assign(unex, err)
      unex.stack = err.stack
      throw unex
    }
  }
}


// Either throw an exception or add collected errors to result.
function handleErrors(errs: any[], out: Val | undefined, ac: AontuContext) {

  errs.map((err: any) => ac.adderr(err))

  if (out) {
    out.err.map((err: any) => ac.adderr(err))
  }

  if (0 < ac.err.length) {
    // Error message formatting is deferred by adderr (many NilVals are
    // transient). Materialize msgs here before the caller sees them.
    for (const err of ac.err) {
      if (null == err?.msg || '' === err.msg) {
        descErr(err, ac)
      }
    }

    if (ac.collect) {
      if (out) {
        out.err = ac.err
      }
    }
    else {
      throw new AontuError(ac.errmsg(), ac.err)
    }
  }
}


// The first value nested more than `bound` levels below the root,
// members read in key order, with where the document loaded it when an
// include wrote it, or undefined. Read without recursion, so nothing
// recurses into a tree too deep to evaluate. Mirrors pastDepth in
// go/lang.go.
function pastDepth(root: any, bound: number): { val: any, load: any } | undefined {
  const stack: [any, number, any][] = [[root, 0, undefined]]
  while (0 < stack.length) {
    const [val, d, held] = stack.pop() as [any, number, any]
    const load = held ?? val.site.load
    if (bound < d) {
      return { val, load }
    }
    const kids = treeKids(val)
    for (let i = kids.length - 1; 0 <= i; i--) {
      stack.push([kids[i], d + 1, load])
    }
  }
  return undefined
}


function treeKids(v: any): any[] {
  if (true === v.isMap || true === v.isList) {
    const members = true === v.isMap ?
      Object.keys(v.peg).sort(cmpCodePoint).map((k) => v.peg[k]) : v.peg
    return null == v.spread?.cj ? members : [...members, v.spread.cj]
  }
  if (true === v.isConjunct || true === v.isDisjunct) {
    return sameOpTerms(v)
  }
  if (true === v.isPlusOp || true === v.isFunc) {
    return v.peg
  }
  return true === v.isPref ? [v.peg] : []
}


// A chain of one operator is one level, as a meet or a choice reads it.
function sameOpTerms(v: any): any[] {
  const kind = true === v.isConjunct ? 'isConjunct' : 'isDisjunct'
  const terms: any[] = []
  const stack = [...v.peg].reverse()
  while (0 < stack.length) {
    const t = stack.pop()
    if (true === t[kind]) {
      stack.push(...[...t.peg].reverse())
    }
    else {
      terms.push(t)
    }
  }
  return terms
}


const PARTS_TOKENS = ' \t\r\n?'
const ENDS_TOKEN = PARTS_TOKENS + '#"\'`[]{}(),:'

// The first opener, or chained key, that nests past `bound`, or -1. A
// string or a comment holds no structure. A key is chained where one
// token parts its colon from the last: `a: b: 1`, and not `a: 1 b: 1`.
function findDeepNesting(src: string, bound: number, chains: boolean): number {
  const held: number[] = []
  let [depth, chain, tokens, at] = [0, 0, 1, 0]
  for (let i = 0; i < src.length; i++) {
    const c = src[i]
    if ('#' === c) {
      while (i < src.length && '\n' !== src[i]) {
        i++
      }
    }
    else if ('"' === c || "'" === c || '`' === c) {
      [tokens, at] = [tokens + 1, i]
      for (i++; i < src.length && c !== src[i] && ('`' === c || '\n' !== src[i]); i++) {
        i += '\\' === src[i] ? 1 : 0
      }
    }
    else if ('[' === c || '{' === c || '(' === c) {
      held.push(chain)
      if (bound < ++depth) {
        return i
      }
      [chain, tokens] = [0, 1]
    }
    else if (']' === c || '}' === c || ')' === c) {
      if (0 < held.length) {
        depth -= chain + 1
        chain = held.pop() as number
      }
      tokens = 1
    }
    else if (',' === c || (':' === c && (1 !== tokens || !chains))) {
      depth -= chain
      ;[chain, tokens] = [0, ',' === c ? 1 : 0]
    }
    else if (':' === c) {
      [chain, tokens] = [chain + 1, 0]
      if (bound < ++depth) {
        return at
      }
    }
    else if (!PARTS_TOKENS.includes(c)) {
      [tokens, at] = [tokens + 1, i]
      while (i + 1 < src.length && !ENDS_TOKEN.includes(src[i + 1])) {
        i++
      }
    }
  }
  return -1
}


function findConflictMarker(src: string): {
  offset: number, row: number, col: number
} {
  const miss = { offset: -1, row: -1, col: -1 }
  let offset = 0
  let row = 1

  for (const rawline of src.split('\n')) {
    // A CRLF source leaves the \r on the line; it is not part of the run.
    const line = rawline.endsWith('\r') ? rawline.slice(0, -1) : rawline
    const c = line[0]

    if ('<' === c || '=' === c || '>' === c) {
      let run = 0
      while (run < line.length && line[run] === c) {
        run++
      }
      if (7 === run && (7 === line.length || ' ' === line[7])) {
        return { offset, row, col: 1 }
      }
    }

    offset += rawline.length + 1
    row++
  }

  return miss
}


function includedTexts(ac: AontuContext): Record<string, string> {
  const read = ac.manifest.map((m) => [m.path, m.src])
  return Object.assign(Object.create(null), Object.fromEntries(read), ac.texts)
}

// Sort and deduplicate the raw manifest sink into the deterministic
// include closure: by path then capability, code-point order, one entry
// per (path, capability) pair.
function manifestOf(
  sink: { path: string, capability: string }[]
): { path: string, capability: string }[] {
  const seen = new Set<string>()
  const out: { path: string, capability: string }[] = []
  for (const dep of sink) {
    const key = dep.path + ' ' + dep.capability
    if (!seen.has(key)) {
      seen.add(key)
      out.push({ path: dep.path, capability: dep.capability })
    }
  }
  // No equal case: entries were deduplicated on exactly this key.
  out.sort((a, b) => {
    const ka = a.path + ' ' + a.capability
    const kb = b.path + ' ' + b.capability
    return ka < kb ? -1 : 1
  })
  return out
}


// Perform parse of source code (minor customizations over Lang.parse).
function runparse(src: string, lang: Lang, ctx: AontuContext): Val {
  const popts = {
    deps: ctx.deps,
    fs: ctx.fs,
    path: ctx.opts.path,
    manifest: ctx.manifest,
    loads: ctx.loads,
    exactNumbers: ctx.opts.exactNumbers,
  }
  let val

  const tsrc = src.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, '')

  if ('string' === typeof src && '' !== tsrc) {
    val = lang.parse(src, popts)
  }

  if (undefined === val) {
    val = new MapVal({ peg: {} })
  }

  return val
}


// A context makes its own values of the host bindings, as a Val tree is
// single-use. A binding's source loads nothing, and its site is the
// option that bound it, with its text kept for an error to quote.
let BINDER: Aontu | undefined

function hostValues(hostVars: HostVars):
  { vars: Record<string, Val>, texts: Record<string, string> } {
  const vars: Record<string, Val> = Object.create(null)
  const texts: Record<string, string> = Object.create(null)
  for (const [name, b] of Object.entries(hostVars)) {
    const url = (b.from ?? (true === b.text ? '--var-text' : '--var')) + ' ' + name
    texts[url] = true === b.text ? new StringVal({ peg: b.value }).canon : b.value
    vars[name] = (BINDER = BINDER ?? new Aontu({ trust: { include: 'none' } }))
      .unify(texts[url], { path: url, collect: true })
  }
  return { vars, texts }
}


const util = {
  runparse,
}


export {
  VERSION,

  Aontu,
  AontuOptions,
  AontuContext,
  AontuError,
  setColor,
  colorActive,

  Val,
  Lang,
  runparse,
  util,
  formatExplain,

  exactJSON,
  Decimal,

  vet,
  sarifReport,

  // G3 -- subsumption as a first-class query: does the general value
  // admit every instance the specific value admits? Three-valued, with
  // G2-shaped findings (class `compat`).
  subsume,
  trimCheck,

  hcanon,
  canonHash,
  canonRiders,

  // G7 -- the machine-facing query surface: select one node by path
  // and render it, plainly (json/canon) or as a lattice ABSTRACTION
  // (types/depth/keys) that subsumes the truth it summarises.
  get,
  why,
  patch,
  diff,
  agentsMd,

  // The role gate (sketch/ALLOW.0.md): may a role modify a
  // subtree, by a role model that is itself an aontu document. The
  // question an agent asks before `set`.
  allow,
  graphOf,
  relationCheck,
  reachCheck,
  jsonSchema,
  importJsonSchema,
  // A vet report as JSON Schema's output units, located through
  // the importer's source map, and a map read back from its file.
  vetOutput,
  readSourceMap,
  view,
  viewSet,
  viewTree,

  loadProfile,

  desugarTemplate,
  resugarTemplate,
  markerFor,

  // The source formatter (sketch/FMT.0.md): the agreed form of a
  // document, and the unified diff `aontu fmt --diff` prints.
  format,
  unifiedDiff,

  // A file brought to the engine's language: `aontu upgrade`.
  upgrade,
}


export default Aontu
