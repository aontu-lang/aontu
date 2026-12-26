/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import { existsSync, readFileSync, realpathSync } from 'node:fs'
import {
  basename as pathBasename,
  dirname as pathDirname,
  isAbsolute as pathIsAbsolute,
  join as pathJoin,
  relative as pathRelative,
  posix as pathPosix,
  resolve as pathResolve,
  sep as pathSep,
  win32 as pathWin32,
} from 'node:path'

import {
  Jsonic,
  Plugin,
  Rule,
  RuleSpec,
  Context as JsonicContext,
  JsonicError,
} from '@tabnas/jsonic'


import { funcSig } from './sig'
import type { FuncSig } from './sig'

import { make as makeJsonParser } from '@tabnas/json'
import { Toml } from '@tabnas/toml'
import { Jsonc } from '@tabnas/jsonc'
import { Json5 } from '@tabnas/json5'
import { Yaml } from '@tabnas/yaml'
import { Ini } from '@tabnas/ini'

import { Debug } from '@tabnas/debug'

import {
  MultiSource,
  isDriveAbsolute,
  resolvePathSpec,
} from '@tabnas/multisource'

import {
  makeJsonicProcessor,
} from '@tabnas/multisource/processor/jsonic'

import { AONTU_SOURCES, AONTU_SCHEME, AONTU_MODELS } from './aontumodel'
import {
  parseModuleRef, resolveModule, modCacheDir, MODULE_REFUSAL_CODES,
  localFileExt, refuseLocalFile, refusePackageExt, refusePackageFile, nothingLoaded, PKG_FILE, NO_READS,
  packageReads,
} from './mod'
import type { PackageReads } from './mod'
import { encodeBytes, textBytes } from './encode'

import {
  Expr,
  Op,
} from '@tabnas/expr'

import {
  Path
} from '@tabnas/path'

import type {
  Val,
  AontuOptions,
} from './type'

import {
  SPREAD,
  DEFAULT_OPTS,
} from './type'

import {
  Site
} from './site'
import type { LoadSite } from './site'

import {
  top
} from './val/top'


import {
  ScalarKindVal,
  BigDecimal,
  BigInteger,
  Float,
  Integer,
} from './val/ScalarKindVal'


import { BigDecimalVal } from './val/BigDecimalVal'
import { BigIntegerVal } from './val/BigIntegerVal'
import { BIG_LITERAL_RE, Decimal, readBigLiteral } from './val/Decimal'
import { BooleanVal } from './val/BooleanVal'
import { ConjunctVal } from './val/ConjunctVal'
import { DisjunctVal } from './val/DisjunctVal'
import { IntegerVal } from './val/IntegerVal'
import { ListVal } from './val/ListVal'
import { MapVal } from './val/MapVal'
import { keyTable } from './val/BagVal'
import { repathInstance } from './val/Val'
import { landElisions, refusedIn, walkVals } from './walk'
import { AontuContext } from './ctx'
import { descErr } from './err'
import { NilVal } from './val/NilVal'
import { NullVal } from './val/NullVal'
import { NumberVal } from './val/NumberVal'
import { isIntegerKind, isLossyIntegerLiteral, readExactNumber } from './val/numkind'
import type { ExactNumber } from './val/numkind'
import { PrefVal } from './val/PrefVal'
import { RefVal } from './val/RefVal'
import { StringVal } from './val/StringVal'
import { VarVal } from './val/VarVal'
import { PlusOpVal } from './val/PlusOpVal'
import { UpperFuncVal } from './val/UpperFuncVal'
import { LowerFuncVal } from './val/LowerFuncVal'
import { CopyFuncVal } from './val/CopyFuncVal'
import { KeyFuncVal } from './val/KeyFuncVal'
import { IndexFuncVal } from './val/IndexFuncVal'
import { TypeFuncVal } from './val/TypeFuncVal'
import { HideFuncVal } from './val/HideFuncVal'
import { AbnfFuncVal, ParseFuncVal } from './val/AbnfFuncVal'
import { DeprecateFuncVal } from './val/DeprecateFuncVal'
import { MetaFuncVal } from './val/MetaFuncVal'
import { IdentFuncVal } from './val/IdentFuncVal'
import { GenFuncVal } from './val/GenFuncVal'
import { RelateFuncVal } from './val/RelateFuncVal'
import { AcyclicFuncVal, InverseFuncVal } from './val/GraphAtomVal'
import { PackFuncVal } from './val/PackFuncVal'
import { CMP_FUNCS } from './val/CmpFuncVal'
import { TYPED_FUNCS } from './val/TypedFuncVal'
import { SCALAR_TYPES, scalarType } from './scalartype'
import type { ScalarType } from './scalartype'
import { TypedVal } from './val/TypedVal'
import { MaybeFuncVal } from './val/MaybeFuncVal'
import { NomFuncVal } from './val/NomFuncVal'
import { TranslateFuncVal } from './val/TranslateFuncVal'
import { EachFuncVal } from './val/EachFuncVal'
import { ApplyFuncVal } from './val/ApplyFuncVal'
import { FilterFuncVal } from './val/FilterFuncVal'
import { AtFuncVal } from './val/AtFuncVal'
import { RangeFuncVal } from './val/RangeFuncVal'
import { OuterFuncVal } from './val/OuterFuncVal'
import { MatchFuncVal, KeyedFuncVal } from './val/MatchFuncVal'
import { EmitFuncVal } from './val/EmitFuncVal'
import {
  EscFuncVal, UscFuncVal, EncodeFuncVal, DecodeFuncVal, RepFuncVal, SplitFuncVal,
} from './val/StrFuncVal'
import {
  AddFuncVal, SubFuncVal, MulFuncVal, DivFuncVal, ModFuncVal, RemFuncVal,
} from './val/ArithFuncVal'
import {
  SumFuncVal, LeastFuncVal, GreatestFuncVal, PickFuncVal, SortFuncVal,
  JoinFuncVal,
} from './val/AggFuncVal'
import { PlaceVal } from './val/PlaceVal'
import { MoveFuncVal } from './val/MoveFuncVal'
import { PathFuncVal } from './val/PathFuncVal'
import { MapKindVal, ListKindVal } from './val/ContainerKindVal'
import { ConstraintKindVal } from './val/ConstraintKindVal'
import { EmptyVal } from './val/EmptyVal'
import { PathKindVal, parseAddress } from './val/PathVal'
import { PrefFuncVal } from './val/PrefFuncVal'
import { CloseFuncVal } from './val/CloseFuncVal'
import { OpenFuncVal } from './val/OpenFuncVal'
import { SuperFuncVal } from './val/SuperFuncVal'
import {
  MinConstraintVal,
  MaxConstraintVal,
  AboveConstraintVal,
  BelowConstraintVal,
  NeqConstraintVal,
  MulofConstraintVal,
  ReConstraintVal,
  LenConstraintVal,
  UniqueConstraintVal,
  MustConstraintVal,
  NofConstraintVal,
  WhenConstraintVal,
  ContainsConstraintVal,
  RestConstraintVal,
  FormatConstraintVal,
} from './val/ConstraintVal'


const asPlugin = (p: unknown): Plugin => p as Plugin


function negsrc(src: string): string {
  return src.startsWith('-') ? src.slice(1) : '-' + src
}


// A data number under exactNumbers: the leaf its value selects.
function exactNumberVal(n: ExactNumber, src: string): Val {
  return 'integer' === n.leaf ? new IntegerVal({ peg: n.int, src }) :
    'biginteger' === n.leaf ? new BigIntegerVal({ peg: n.int, src }) :
      'bigdecimal' === n.leaf ?
        new BigDecimalVal({ peg: new Decimal(n.unscaled, n.scale), src }) :
        new NilVal({ why: n.code })
}


function bigVal(res: RegExpExecArray): Val {
  const lit = readBigLiteral(res)
  const src = res[0]
  return 'biginteger' === lit.leaf ? new BigIntegerVal({ peg: lit.int, src }) :
    'bigdecimal' === lit.leaf ? new BigDecimalVal({ peg: lit.dec, src }) :
      new NilVal({ why: lit.code })
}


// Char codes of the literal's fixed opening, for the guard below.
const CC_0 = 48
const CC_d = 100
const CC_D = 68

const CC_PCT = 37
import type { AliasBind } from './aliasname'
import {
  ALIAS_RE,
  ALIAS_SET,
  ALIAS_SHORTHAND_RE,
  EXPORT_DECL_NAME,
  LANDED,
  RESERVED_KEY_PREFIX,
  exportHoldKey,
  aliasBareName,
  checkKey,
  declaredKeys,
  aliasScopedKey,
  aliasSetItems,
} from './aliasname'
import { ANNOTATION_NAME, annotationRefusal, noteAnnotation } from './langversion'

const CC_EQ = 61
const CC_SP = 32
const CC_TAB = 9
const CC_OB = 123
const WS_RE = /\s/

let SCOPE_SEQ = 0
const MERGE_KEY = RESERVED_KEY_PREFIX + 'merge'
const ALIAS_MARK_KEY = RESERVED_KEY_PREFIX + 'alias'
const FILE_ROOT_MARK = RESERVED_KEY_PREFIX + 'fileroot'
const LANDED_KEYS_MARK = RESERVED_KEY_PREFIX + 'landedkeys'
const OPTIONAL_MARK_KEY = RESERVED_KEY_PREFIX + 'optional'
// Keys a merged statement declared REQUIRED, so required wins.
const REQUIRED_MARK_KEY = RESERVED_KEY_PREFIX + 'required'

// `{ %a } = @"f.aontu"` is the pair `<head>: <include>`, so the head is
// one token and the grammar needs nothing new.
const IMPORT_HEAD_RE = new RegExp('^(' + ALIAS_SET + ')[ \\t]*=(?!=)')
const EXPORT_RE = /^export[ \t]*\([ \t]*([^()\s][^()]*?)[ \t]*\)/

const CC_9 = 57
const CC_A = 65
const CC_Z = 90
const CC_a = 97
const CC_z = 122
const CC_E = 69
const CC_e = 101
const CC_US = 95
const CC_MINUS = 45
const CC_PLUS = 43

// Beyond ASCII a letter, a digit or a combining mark is text (`café`);
// a dash, a symbol or a space of any other kind is not.
const UNICODE_TEXT_RE = /^[\p{L}\p{N}\p{M}]$/u

function textChar(c: number): boolean {
  return (CC_0 <= c && c <= CC_9) ||
    (CC_a <= c && c <= CC_z) ||
    (CC_A <= c && c <= CC_Z) ||
    CC_US === c ||
    CC_MINUS === c ||
    (127 < c && UNICODE_TEXT_RE.test(String.fromCodePoint(c)))
}

// The lexer's text ender, at i. The regexp is the text matcher's own
// ender alternation (cfg.rePart.ender) made sticky, built once per
// config and cached on it.
function enderAt(cfg: any, src: string, i: number): boolean {
  let re: RegExp = cfg.aontu_ender_re
  if (null == re) {
    re = cfg.aontu_ender_re = new RegExp(cfg.rePart.ender.join(''), 'y')
  }
  re.lastIndex = i
  return re.test(src)
}

// Where the run ends, the index of its first BAD character (-1 when the
// run is clean) and that character.
type BareRun = { end: number, bad: number, ch: string }

function scanBareRun(cfg: any, src: string, start: number, expo: boolean): BareRun {
  let i = start
  let bad = -1
  let ch = ''
  while (i < src.length) {
    const c = src.codePointAt(i) as number
    const w = 0xffff < c ? 2 : 1
    if (textChar(c)) {
      i += w
      continue
    }
    if (expo && CC_PLUS === c && start < i) {
      const p = src.charCodeAt(i - 1)
      const n = src.charCodeAt(i + 1)
      if ((CC_e === p || CC_E === p) && CC_0 <= n && n <= CC_9) {
        i += 1
        continue
      }
    }
    if (enderAt(cfg, src, i)) {
      break
    }
    if (-1 === bad) {
      bad = i
      ch = String.fromCodePoint(c)
    }
    i += w
  }
  return { end: i, bad, ch }
}

// A run the number matcher may lex: its own number grammar, less the
// fraction -- `.` is a fixed token, so a run never holds one, and the
// matcher reads it past the run by itself (`1.5` is the run `1`).
const NUMBER_RUN_RE =
  /^[-+]?(?:0(?:[xX][0-9a-fA-F_]+|[oO][0-7_]+|[bB][01_]+)|[0-9][0-9_]*(?:[eE][-+]?[0-9][0-9_]*)?)$/

// The number matcher's hook result where the run is not its to lex.
const NOT_A_NUMBER = { done: true, token: undefined }

let AontuJsonic: Plugin = function AontuLang(jsonic: Jsonic) {

  jsonic.use(asPlugin(Path))

  let dotRef = (r: Rule, ctx: JsonicContext, terms: any, op: Op) => {
    terms = dropUnfilled(terms)
    if (0 === terms.length) return incompleteNil(r, ctx)
    const at = op.prefix ? atOp(op) : atTerm(terms[0])

    // A refusal stands where the whole reference is written.
    const refused = terms.find((t: any) => 'alias_in_path' === t?.why)
    if (undefined !== refused) {
      return siteAt(refused, at)
    }

    // A quoted segment is verbatim; only an alias reference is refused.
    if (terms.some((t: any) => t instanceof RefVal && undefined !== t.aliasKey)) {
      return opsite(new NilVal({ why: 'alias_in_path' }), r, ctx, at)
    }

    return opsite(new RefVal({ peg: terms, prefix: op.prefix }), r, ctx, at)
  }

  jsonic.options({ comment: { def: null } })
  jsonic.options({
    comment: {
      lex: true,
      def: {
        hash: { line: true, start: '#', lex: true },
      },
    },
  })

  jsonic.options({
    number: {
      exclude: /__|^[-+]?0[xXoObB]_|_$/,

      check: (lex: any) => {
        const pnt = lex.pnt
        const src = lex.src
        const c = src.charCodeAt(pnt.sI)
        if (!(CC_0 <= c && c <= CC_9)) {
          return NOT_A_NUMBER
        }
        const run = scanBareRun(lex.cfg, src, pnt.sI, true)
        if (-1 !== run.bad || !NUMBER_RUN_RE.test(src.slice(pnt.sI, run.end))) {
          return NOT_A_NUMBER
        }
        return undefined
      },
    },
  })

  // THE FIXED MATCHER'S CHECK RUNS AT EVERY POSITION: `{` opens a fixed
  // token the text check never sees.
  jsonic.options({
    fixed: {
      check: (lex: any) => {
        const pnt = lex.pnt
        const ex = lex.aontu_export

        // The `(` is the pair's separator, the argument its value.
        if (null != ex && pnt.sI === ex.cl) {
          const cltkn = lex.token('#CL', undefined, '(', pnt)
          pnt.cI += ex.arg - pnt.sI
          pnt.sI = ex.arg
          return { done: true, token: cltkn }
        }

        if (null != ex && pnt.sI === ex.arg) {
          delete lex.aontu_export
          const atkn = lex.token('#TX', ex.src, ex.src, pnt)
          pnt.cI += ex.end - pnt.sI
          pnt.sI = ex.end
          return { done: true, token: atkn }
        }

        // THE SHORTHAND IS READ OFF THE SOURCE: a name lexes as its pair.
        const sh = lex.aontu_shorthand
        if (null != sh && pnt.sI === sh.at) {
          if (1 === sh.stage) {
            sh.stage = 2
            return { done: true, token: lex.token('#CL', undefined, ':', pnt) }
          }
          delete lex.aontu_shorthand
          return {
            done: true, token: lex.token(
              '#VL',
              (r: Rule, ctx: JsonicContext) =>
                addsite(new RefVal(
                  { peg: [aliasScopedKey(sh.name, srcUrl(ctx))], absolute: true }),
                  r, ctx),
              sh.name, pnt)
          }
        }

        if (CC_OB === lex.src.charCodeAt(pnt.sI)) {
          const sres = ALIAS_SHORTHAND_RE.exec(lex.refwd())
          if (null != sres) {
            lex.aontu_shorthand_end = pnt.sI + sres[0].length
          }
          const hres = IMPORT_HEAD_RE.exec(lex.refwd())
          if (null != hres) {
            const hsrc = hres[1]
            lex.aontu_eq_at = pnt.sI + hres[0].length - 1
            const htkn = lex.token('#TX', hsrc, hsrc, pnt, {
              aontu_import: aliasSetItems(hsrc) as AliasBind[],
            })
            pnt.sI += hsrc.length
            pnt.cI += hsrc.length
            return { done: true, token: htkn }
          }
        }

        return undefined
      },
    },
  })

  jsonic.options({
    text: {
      check: (lex: any) => {
        const pnt = lex.pnt
        const src = lex.src

        const ares = CC_PCT === src.charCodeAt(pnt.sI) ?
          ALIAS_RE.exec(lex.refwd()) : null
        if (null != ares) {
          const asrc = ares[0]

          let j = pnt.sI + asrc.length
          while (j < src.length &&
            (CC_SP === src.charCodeAt(j) || CC_TAB === src.charCodeAt(j))) {
            j++
          }
          if (CC_EQ === src.charCodeAt(j) && CC_EQ !== src.charCodeAt(j + 1)) {
            lex.aontu_eq_at = j
          }

          // The name is the KEY; separator and reference follow it.
          const shend = lex.aontu_shorthand_end
          if (null != shend && pnt.sI < shend) {
            let k = pnt.sI + asrc.length
            while (k < src.length && WS_RE.test(src[k])) {
              k++
            }
            const ktkn = lex.token('#TX', asrc.substring(1), asrc, pnt)
            pnt.cI += k - pnt.sI
            pnt.sI = k
            lex.aontu_shorthand = { at: k, name: asrc, stage: 1 }
            if (shend - 1 <= k) {
              delete lex.aontu_shorthand_end
            }
            return { done: true, token: ktkn }
          }

          const atkn = lex.token(
            '#VL',
            (r: Rule, ctx: JsonicContext) =>
              addsite(new RefVal(
                { peg: [aliasScopedKey(asrc, srcUrl(ctx))], absolute: true }),
                r, ctx),
            asrc,
            pnt)
          pnt.sI += asrc.length
          pnt.cI += asrc.length
          return { done: true, token: atkn }
        }

        // `export(...)`: the word is the key, spelled unwritably.
        if (CC_e === src.charCodeAt(pnt.sI)) {
          const eres = EXPORT_RE.exec(lex.refwd())
          if (null != eres) {
            const open = eres[0].indexOf('(')
            const arg = eres[0].indexOf(eres[1], open)
            lex.aontu_export = {
              cl: pnt.sI + open,
              arg: pnt.sI + arg,
              end: pnt.sI + eres[0].length,
              src: eres[1],
            }
            const etkn = lex.token(
              '#TX', exportHoldKey(), EXPORT_DECL_NAME, pnt,
              { aontu_export: true, aontu_export_items: aliasSetItems(eres[1]) })
            pnt.sI += EXPORT_DECL_NAME.length
            pnt.cI += EXPORT_DECL_NAME.length
            return { done: true, token: etkn }
          }
        }

        if (CC_EQ === src.charCodeAt(pnt.sI) && lex.aontu_eq_at === pnt.sI) {
          delete lex.aontu_eq_at
          const eqtkn = lex.token('#CL', undefined, '=', pnt, { aontu_eq: true })
          pnt.sI += 1
          pnt.cI += 1
          return { done: true, token: eqtkn }
        }

        if (CC_0 === src.charCodeAt(pnt.sI)) {
          const c1 = src.charCodeAt(pnt.sI + 1)
          if (CC_d === c1 || CC_D === c1) {
            const res = BIG_LITERAL_RE.exec(lex.refwd())
            if (null != res) {
              const msrc = res[0]
              const tkn = lex.token(
                '#VL',
                (r: Rule, ctx: JsonicContext) => addsite(bigVal(res), r, ctx),
                msrc,
                pnt)
              pnt.sI += msrc.length
              pnt.cI += msrc.length
              return { done: true, token: tkn }
            }
          }
        }

        const run = scanBareRun(lex.cfg, src, pnt.sI, false)
        const msrc = src.slice(pnt.sI, run.end)

        if (-1 !== run.bad) {
          const ch = run.ch
          const tkn = lex.token(
            '#VL',
            (r: Rule, ctx: JsonicContext) => {
              const nv: any = addsite(new NilVal({ why: 'bare_punct' }), r, ctx)
              nv.details = { char: ch, text: msrc }
              return nv
            },
            msrc,
            pnt,
            { aontu_bad: ch })
          pnt.sI += msrc.length
          pnt.cI += msrc.length
          return { done: true, token: tkn }
        }

        if (-1 !== msrc.indexOf('-')) {
          const tkn = lex.token('#TX', msrc, msrc, pnt)
          pnt.sI += msrc.length
          pnt.cI += msrc.length
          return { done: true, token: tkn }
        }

        return undefined
      },
    },
  })

  type TokenSite = { row: number, col: number, src: string, len: number }
  const NO_SITE: TokenSite = { row: -1, col: -1, src: '', len: -1 }
  const tokenSite = (tkn: any): TokenSite => {
    const src: string = tkn.src
    const bad = tkn.use?.aontu_bad
    if (null != bad) {
      const ch = '' + bad
      return { row: tkn.rI, col: tkn.cI + src.indexOf(ch), src: ch, len: ch.length }
    }
    return { row: tkn.rI, col: tkn.cI, src, len: '' === src ? -1 : src.length }
  }
  const siteAt = (v: Val, ts: TokenSite): Val => {
    v.site.row = ts.row
    v.site.col = ts.col
    v.site.src = ts.src
    v.site.len = ts.len
    return v
  }
  // An elided value stands where its value was due, and keeps that site
  // when it stands for its map.
  const dueSited = new WeakSet<Val>()
  const elidedAt = (v: Val, due: any): Val => {
    dueSited.add(v)
    return siteAt(v, tokenSite(due))
  }
  const dueOf = (child: Rule): any => child.u.aontu_due ?? child.o0
  // An elision is the declaration's that wrote it, not a copy's.
  const declareElisions = (v: any, key: string): void => walkVals(v, (n: any) => {
    if (true === n.isNil && 'elided_value' === n.why) {
      n.declaredAt ??= key
    }
    return true
  }, new Set())
  // A key's elision reaches a map that loads it as a value, and outranks
  // the map's own elision of that key.
  const keyElided = new WeakSet<Val>()
  const elisionOf = (v: any): Val | undefined => keyElided.has(v) ? v :
    true === v?.isConjunct ?
      v.peg.map(elisionOf).find((e: any) => null != e) : undefined

  // `export` publishes a name; it renames none, and `{%}` is theirs.
  const publishedNames = (items?: AliasBind[]): string[] | undefined =>
    undefined === items || 0 === items.length ? undefined :
      items.every((i) => i.local === i.remote) ?
        items.map((i) => i.local) : undefined

  // A ROOT MAY BE WRAPPED: a file's names are its MAP'S, not open()'s.
  const declaringMap = (val: any): any => {
    let cur = val
    while (true === cur?.isFunc && 1 === cur.peg?.length) {
      cur = cur.peg[0]
    }
    return cur
  }

  // The file a value was written in, and so any alias name's scope. A
  // DOCUMENT IS ITS OWN SCOPE too, so a fileless parse is tagged.
  const srcUrl = (ctx: JsonicContext): string => {
    const url = ctx.meta.multisource && ctx.meta.multisource.path
    return url ? url : ((ctx.meta as any).aontu_scope ??= '#' + (++SCOPE_SEQ))
  }

  // A value another file wrote keeps the site that file gave it (ruling
  // 50), whatever `@` or `(` is written around it here.
  const writtenElsewhere = (v: any, ctx: JsonicContext): boolean =>
    !!v.site.url && v.site.url !== (ctx.meta.multisource && ctx.meta.multisource.path)

  let addsite = (v: Val, r: Rule, ctx: JsonicContext) => {
    // The source text comes from the SAME token the row and column
    // come from. jsonic has carried it all along; not reading it is
    // what left a site uneditable (ts/src/site.ts).
    siteAt(v, null == r.o0 ? NO_SITE : tokenSite(r.o0))
    v.site.url = ctx.meta.multisource?.path ?? ''
    // A keyed rule always carries a path array; a keyless one has none.
    v.path = r.k ? [...r.k.path] : []

    return v
  }

  const isAliasDecl = (ktkn: any, sep: any): boolean =>
    null != ktkn && VL === ktkn.tin && ALIAS_RE.test('' + ktkn.src) &&
    true === sep?.use?.aontu_eq
  const isAliasKey = (ktkn: any, sep: any): boolean =>
    null != ktkn && VL === ktkn.tin && ALIAS_RE.test('' + ktkn.src) && ':' === sep?.src
  const keyName = (ktkn: any): string =>
    'string' === typeof ktkn?.val ? ktkn.val : '' + ktkn?.src

  // EVERY `%aontu` A FILE DECLARES is read as written, before anything
  // evaluates, and refused at what is wrong in it.
  const readAnnotation = (ntkn: any, val: any, ctx: JsonicContext): void => {
    if (ANNOTATION_NAME !== '' + ntkn.src) {
      return
    }
    const refusal = annotationRefusal(val, { row: ntkn.rI, col: ntkn.cI },
      (v: any) => !writtenElsewhere(v, ctx) && null == v.site.load && 0 < v.site.row)
    if (undefined !== refusal) {
      const err: any = new Error(refusal.msg)
      err.code = refusal.code
      err.lineNumber = refusal.at.row
      err.columnNumber = refusal.at.col
      err.meta = ctx.meta
      throw err
    }
    noteAnnotation(val.peg.version)
  }

  const keyRefusalOf = (ktkn: any, _sep: any):
    { why: string, details?: Record<string, any> } | undefined => {
    // THE SENTINEL NAMESPACE IS THE ENGINE'S; it writes `export` here.
    if (keyName(ktkn).startsWith(RESERVED_KEY_PREFIX) &&
      true !== ktkn.use?.aontu_export) {
      return { why: 'reserved_key' }
    }
    if (null == ktkn || VL !== ktkn.tin) {
      return undefined
    }
    const kname = '' + ktkn.src
    const bad = ktkn.use?.aontu_bad
    return null == bad ? undefined :
      { why: 'bare_punct', details: { char: '' + bad, text: kname } }
  }


  jsonic.options({
    hint: {
      unknown: `
Since the error is unknown, this is probably a bug. Please consider
posting a github issue - thanks!

Code: {code}, Details: 
{details}`,

      unexpected: `
The character(s) {src} were not expected at this point as they do not
match the expected syntax. Use the # character to comment out lines to
help isolate the syntax error.`,

    },
    error: {
      include_operand: '@ takes the string right after it as the path to load',
    },
    errmsg: {
      name: 'aontu',
      suffix: false,
    },
    fixed: {
      token: {
        '#QM': '?'
      },
    },
    value: {
      def: {
        'string': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ScalarKindVal({ peg: String }), r, ctx)
        },
        // `number` is a pure supertype: it matches a concrete value of
        // any numeric leaf and never tags one itself. `integer` and
        // `float` are the leaves (see ScalarKindVal for the lattice).
        'number': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ScalarKindVal({ peg: Number }), r, ctx)
        },
        'integer': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ScalarKindVal({ peg: Integer }), r, ctx)
        },
        'float': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ScalarKindVal({ peg: Float }), r, ctx)
        },
        'biginteger': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ScalarKindVal({ peg: BigInteger }), r, ctx)
        },
        'bigdecimal': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ScalarKindVal({ peg: BigDecimal }), r, ctx)
        },

        'boolean': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ScalarKindVal({ peg: Boolean }), r, ctx)
        },
        'nil': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new NilVal({ why: 'literal_nil' }), r, ctx)
        },

        'any': { val: (r: Rule, ctx: JsonicContext) => addsite(top(), r, ctx) },

        'map': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new MapKindVal({}), r, ctx)
        },
        'list': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ListKindVal({}), r, ctx)
        },
        'path': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new PathKindVal({}), r, ctx)
        },
        ...Object.fromEntries(SCALAR_TYPES.map((t) => [t.name, {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ScalarKindVal({ peg: t }), r, ctx)
        }])),
        'constraint': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new ConstraintKindVal({}), r, ctx)
        },

        // G8 phase 3: the placeholder. A BARE `_` is the hole; `"_"`
        // quoted, and any longer bare word containing it, stay text.
        // Reserving it is a breaking change, pinned by place.tsv.
        '_': {
          val: (r: Rule, ctx: JsonicContext) =>
            addsite(new PlaceVal({}), r, ctx)
        },
      }
    },

    map: {
      merge: (prev: any, curr: any, r: Rule, ctx: JsonicContext) => {
        // A DECLARATION IS NOT A FIELD: it waits until the map is built.
        const holder: any = r.parent
        const kname = keyName(r.o0)
        const declared = true ===
          holder?.u?.aontu_alias_keys?.some((d: any) => d.name === kname)
        const aside: any = (holder.u.aontu_alias_vals ||= {})
        if (isAliasDecl(r.o0, r.o1)) {
          if (undefined !== aside[kname]) {
            aside[kname] = addsite(
              new ConjunctVal({ peg: [aside[kname], curr] }), aside[kname], ctx)
            return prev
          }
          if (!declared) {
            aside[kname] = curr
            return prev
          }
        }
        else if (declared && undefined === aside[kname]) {
          aside[kname] = prev
          return curr
        }

        let pval = (prev as Val)
        let cval = (curr as Val)

        // The map refuses an elided key as it closes.
        if (pval?.isVal && null == cval) {
          return prev
        }

        if (pval?.isVal && cval?.isVal) {

          if (pval.isConjunct && cval.isConjunct) {
            (pval as ConjunctVal).append(cval)
            return pval
          }
          else if (pval.isConjunct) {
            (pval as ConjunctVal).append(cval)
            return pval
          }
          else {
            return addsite(new ConjunctVal({ peg: [pval, cval] }), prev, ctx)
          }
        }

        // Handle defered conjuncts, where MapVal does not yet
        // exist, by creating ConjunctVal later.
        else {
          if (true === (cval as any)?.isMap) {
            const lm: any = cval
            const required: string[] = (prev[REQUIRED_MARK_KEY] ||= [])
            for (const k of Object.keys(lm.peg)) {
              const own = (prev as any)[k]
              ;(prev as any)[k] = (null == own) ? lm.peg[k] :
                (own?.isVal
                  ? new ConjunctVal({ peg: [own, lm.peg[k]] })
                  : lm.peg[k])
              if (!lm.optionalKeys.includes(k) && !required.includes(k)) {
                required.push(k)
              }
            }
            if (null != lm.spread?.cj) {
              ;(prev as any)[SPREAD] =
                ((prev as any)[SPREAD] || { o: '&', v: [] })
              ;(prev as any)[SPREAD].v.push(lm.spread.cj)
            }
            prev[OPTIONAL_MARK_KEY] = (prev[OPTIONAL_MARK_KEY] || [])
            for (const k of lm.optionalKeys) { prev[OPTIONAL_MARK_KEY].push(k) }
            prev[ALIAS_MARK_KEY] = (prev[ALIAS_MARK_KEY] || [])
            for (const k of lm.aliasKeys) { prev[ALIAS_MARK_KEY].push(k) }
            if (FILE_ROOTS.has(lm)) {
              // The file's names land in the host; a name the host declares itself stays its own.
              prev[FILE_ROOT_MARK] = true
              prev[LANDED_KEYS_MARK] = [...(prev[LANDED_KEYS_MARK] ?? []), ...lm.aliasKeys]
            }
            return prev
          }
          prev[MERGE_KEY] = (prev[MERGE_KEY] || [])
          prev[MERGE_KEY].push(curr)
          return prev
        }
      }
    }
  })


  // With no prototype, as every table a document's names are looked up in.
  const funcMap: Record<string, any> = {
    __proto__: null,
    upper: UpperFuncVal,
    lower: LowerFuncVal,
    copy: CopyFuncVal,
    key: KeyFuncVal,
    index: IndexFuncVal,
    type: TypeFuncVal,
    hide: HideFuncVal,
    move: MoveFuncVal,
    path: PathFuncVal,
    pref: PrefFuncVal,

    close: CloseFuncVal,
    open: OpenFuncVal,
    super: SuperFuncVal,

    min: MinConstraintVal,
    max: MaxConstraintVal,
    above: AboveConstraintVal,
    below: BelowConstraintVal,
    neq: NeqConstraintVal,
    mulof: MulofConstraintVal,

    // G1 phase 2: pattern membership, read and matched by aontu's own
    // engine (ADR-105).
    re: ReConstraintVal,

    len: LenConstraintVal,
    empty: EmptyVal,
    unique: UniqueConstraintVal,

    must: MustConstraintVal,
    nof: NofConstraintVal,
    when: WhenConstraintVal,
    contains: ContainsConstraintVal,
    rest: RestConstraintVal,
    format: FormatConstraintVal,

    abnf: AbnfFuncVal,
    parse: ParseFuncVal,

    // G3 phase 4: the deprecation mark. Unification-transparent; the
    // record rides the result (Val.deprecation) and canon renders the
    // call back (canonRiders).
    deprecate: DeprecateFuncVal,
    meta: MetaFuncVal,
    ident: IdentFuncVal,
    gen: GenFuncVal,

    relate: RelateFuncVal,

    // RELATIONS P2 (sketch/RELATIONS.0.md §3.3): the graph
    // atoms, conjoined at the field whose key is the predicate they
    // govern. Lattice-inert; the verdict lands at generation.
    acyclic: AcyclicFuncVal,
    inverse: InverseFuncVal,

    pack: PackFuncVal,

    each: EachFuncVal,
    apply: ApplyFuncVal,

    filter: FilterFuncVal,
    match: MatchFuncVal,

    add: AddFuncVal,
    sub: SubFuncVal,
    mul: MulFuncVal,
    div: DivFuncVal,
    mod: ModFuncVal,
    rem: RemFuncVal,

    sum: SumFuncVal,
    least: LeastFuncVal,
    greatest: GreatestFuncVal,

    maybe: MaybeFuncVal,

    pick: PickFuncVal,
    at: AtFuncVal,
    range: RangeFuncVal,
    outer: OuterFuncVal,
    sort: SortFuncVal,

    join: JoinFuncVal,

    emit: EmitFuncVal,

    esc: EscFuncVal,
    usc: UscFuncVal,
    encode: EncodeFuncVal,
    decode: DecodeFuncVal,
    rep: RepFuncVal,
    split: SplitFuncVal,

    ...CMP_FUNCS,

    ...TYPED_FUNCS,

    nom: NomFuncVal,

    translate: TranslateFuncVal,
  }


  const dropUnfilled = (terms: any) => terms.filter((t: any) => null != t)

  const incompleteNil = (r: Rule, ctx: JsonicContext) =>
    addsite(new NilVal({ why: 'incomplete_expression' }), r, ctx)

  // Build a call from a NAME and the argument terms as the author
  // wrote them: the arity check, the comma-group rule and the
  // raw-value conversion, stated once.
  const buildCall = (r: Rule, ctx: JsonicContext,
    fname: string, argterms: any[]): any => {
    const funcval = funcMap[fname]
    const arity = funcArity[fname]

    // A SPREAD IS NO ARGUMENT, and is refused before the arguments are counted.
    const written = writtenArgs(argterms)
    if (written.some(isSpreadMark)) {
      const nil: any = new NilVal({ why: null == arity ? 'unknown_function' : 'invalid-arg' })
      nil.refusedCall = {
        name: fname,
        args: written.flatMap((a: any) => isSpreadMark(a) ? a.slice(1) : [a]).map(rawToVal),
      }
      return addsite(nil, r, ctx)
    }

    if (null != arity) {
      const got = writtenArgCount(argterms)
      if (got < arity[0] || (-1 !== arity[1] && got > arity[1])) {
        const nil: any = new NilVal({ why: 'func_arity' })
        nil.details = {
          func: fname,
          want: arityText(arity[0], arity[1]),
          got: '' + got,
        }
        nil.refusedCall = { name: fname, args: writtenArgs(argterms).map(rawToVal) }
        return addsite(nil, r, ctx)
      }
    }

    let terms = argterms
    if (true === POSITIONAL_ARG_FUNCS[fname] && 1 === terms.length &&
      Array.isArray(terms[0])) {
      terms = terms[0]
    }
    const args = terms.map(rawToVal)
    // keyed IS CARRIED OUT BY THE MATCH ON key(0) IT MEANS, and keeps its name.
    if ('keyed' === fname) {
      const up = addsite(new IntegerVal({ peg: 0 }), r, ctx)
      const key = addsite(new KeyFuncVal({ peg: [up] }), r, ctx)
      return new KeyedFuncVal({
        peg: [key, args[0], args[1], args[2] ?? addsite(top(), r, ctx)],
      })
    }
    const val: any = null == funcval ?
      new NilVal({ why: 'unknown_function' }) :
      new funcval({ peg: args })
    if (null == funcval) {
      val.refusedCall = { name: fname, args }
    }
    else if (true === val.isConstraint && args.some((a: any) => undefined !== refusedIn(a))) {
      val.refuseArg()
    }

    return val
  }


  // AN OPERATOR'S RESULT STANDS WHERE IT IS WRITTEN: a prefix's at its own
  // token, an infix's at its first term, not at the rule's first token.
  const opsite = (v: Val, r: Rule, ctx: JsonicContext, at: TokenSite): Val =>
    siteAt(addsite(v, r, ctx), at)

  const atOp = (op: Op): TokenSite => tokenSite(op.token)

  const atTerm = (term: any): TokenSite => {
    const { row, col, src, len } = new Site(term)
    return { row, col, src, len }
  }

  // The leaves of terms in order, `step` giving a term's own or undefined
  // for a leaf: a loop, as each `&` walks the chain so far.
  const walkTerms = (peg: any[], step: (t: any) => any[] | undefined): any[] => {
    const out: any[] = []
    const stack = peg.slice().reverse()
    while (0 < stack.length) {
      const t = stack.pop()
      const inner = step(t)
      if (undefined === inner) {
        out.push(t)
        continue
      }
      for (let k = inner.length - 1; 0 <= k; k--) {
        stack.push(inner[k])
      }
    }
    return out
  }

  // The terms one written `&` chain holds, through its own steps and
  // no parenthesis.
  const chainTerms = (peg: any[]): any[] => walkTerms(peg, (t: any) =>
    true === t?.isConjunct && true === t.written ? t.peg : undefined)

  // The operands one `&` chain writes, a parenthesised chain read through; an include's are its file's.
  const operands = (peg: any[], ctx: JsonicContext): any[] => walkTerms(peg, (t: any) =>
    true === t?.isVal && writtenElsewhere(t, ctx) ? [] :
      true === t?.isConjunct && true === t.infix ? t.peg : undefined)

  const sealClash = (peg: any[], ctx: JsonicContext): any[] | undefined => {
    const ops = operands(peg, ctx)
    const lifts = ops.find((t) => true === t?.isOpenFunc && 0 === t.peg.length)
    const seals = ops.find((t) => true === t?.isCloseFunc)
    return undefined === lifts || undefined === seals ? undefined : [lifts, seals]
  }

  const plainString = (t: any): boolean =>
    true === t?.isScalarKind && String === t.peg && true !== t.emptyOk

  // `string & empty()` is a kind of its own, not a meet (decision 3): a
  // chain that writes both reads them as it, where the first `string` stood.
  const foldEmpty = (r: Rule, ctx: JsonicContext, chain: any[]): any[] => {
    const words = (t: any) => plainString(t) || true === t?.folded
    if (!chain.some((t) => true === t?.isEmptyConstraint || true === t?.folded) ||
      !chain.some(plainString)) {
      return chain
    }
    const head = chain.find(words)
    const kind = true === head.folded ? head : opsite(
      new ScalarKindVal({ peg: String, emptyOk: true } as any), r, ctx, atTerm(head))
    kind.folded = true
    return chain.filter((t) => t === head || !(words(t) || true === t?.isEmptyConstraint))
      .map((t) => t === head ? kind : t)
  }

  let opmap: any = {
    'conjunct-infix': (r: Rule, ctx: JsonicContext, _op: Op, terms: any) => {
      let peg = dropUnfilled(terms)
      const chain = chainTerms(peg)
      const read = foldEmpty(r, ctx, chain)
      if (read !== chain) {
        if (1 === read.length) {
          return read[0]
        }
        peg = read
      }
      const out = new ConjunctVal({ peg })
      out.written = true
      out.infix = true
      out.clash = sealClash(peg, ctx)
      return opsite(out, r, ctx, atTerm(peg[0]))
    },

    'disjunct-infix': (r: Rule, ctx: JsonicContext, _op: Op, terms: any) => {
      const peg = dropUnfilled(terms)
      return opsite(new DisjunctVal({ peg }), r, ctx, atTerm(peg[0]))
    },

    // `.a` (prefix) and `a.b` (infix) build the same reference; only the
    // prefix flag differs, and both need the same missing-operand guard,
    // so they share one builder.
    'dot-prefix': (r: Rule, ctx: JsonicContext, op: Op, terms: any) =>
      dotRef(r, ctx, terms, op),

    'dot-infix': (r: Rule, ctx: JsonicContext, op: Op, terms: any) =>
      dotRef(r, ctx, terms, op),

    'star-prefix': (r: Rule, ctx: JsonicContext, op: Op, terms: any) => {
      if (null == terms[0]) return incompleteNil(r, ctx)

      const bag: any = terms[0]
      if ((bag.isMap && '{' !== bag.site.src) ||
        (bag.isList && '[' !== bag.site.src)) {
        return opsite(new NilVal({ why: 'pref_implicit_bag' }), r, ctx, atOp(op))
      }

      return opsite(new PrefVal({ peg: terms[0] }), r, ctx, atOp(op))
    },

    'dollar-prefix': (r: Rule, ctx: JsonicContext, op: Op, terms: any) => {
      if (null == terms[0]) return incompleteNil(r, ctx)
      // A refusal from the dot rule below (an alias used as a path
      // segment) rides straight through: wrapping it in a VarVal would
      // replace `alias_in_path` with a var whose peg is a nil.
      if (terms[0]?.isNil) {
        return 'alias_in_path' === terms[0].why ? siteAt(terms[0], atOp(op)) : terms[0]
      }
      // `$%foo` -- the sigil directly after the root -- reaches here
      // as the alias reference rather than through the dot rule, and
      // is refused for the same reason.
      if (terms[0] instanceof RefVal && undefined !== terms[0].aliasKey) {
        return opsite(new NilVal({ why: 'alias_in_path' }), r, ctx, atOp(op))
      }
      if (terms[0] instanceof RefVal) {
        terms[0].global = terms[0].absolute
        terms[0].absolute = true
        terms[0].quoted = undefined !== terms[0].aliasKey
        return siteAt(terms[0], atOp(op))
      }
      // `$` takes a name or a path; anything else is refused where written.
      if (!('string' === typeof terms[0] || true === terms[0]?.isString)) {
        return opsite(new NilVal({ why: 'var_name' }), r, ctx, atOp(op))
      }
      return opsite(new VarVal({ peg: terms[0] }), r, ctx, atOp(op))
    },

    'plus-infix': (r: Rule, ctx: JsonicContext, _op: Op, terms: any) => {
      if (null == terms[0] || null == terms[1]) return incompleteNil(r, ctx)
      return opsite(new PlusOpVal({ peg: [terms[0], terms[1]] }), r, ctx,
        atTerm(terms[0]))
    },

    'negative-prefix': (r: Rule, ctx: JsonicContext, op: Op, terms: any) => {
      let val = terms[0]
      if (null == val) return incompleteNil(r, ctx)
      if (val instanceof BigIntegerVal) {
        return opsite(new BigIntegerVal(
          { peg: -val.peg, src: negsrc(val.src) }), r, ctx, atOp(op))
      }
      if (val instanceof BigDecimalVal) {
        return opsite(new BigDecimalVal(
          { peg: val.peg.negate(), src: negsrc(val.src) }), r, ctx, atOp(op))
      }
      // Negating a non-numeric operand (`k-x` splits into k, -x) is an
      // error nil, not NaN (mirrors negate() in go/lang.go).
      if (!(val instanceof IntegerVal) && !(val instanceof NumberVal)) {
        return opsite(new NilVal({ why: 'negative' }), r, ctx, atOp(op))
      }
      let peg = -1 * val.peg
      // Normalize -0 to 0 (keeps the AST and canon free of negative zero).
      if (0 === peg) peg = 0
      const out = val instanceof IntegerVal && isIntegerKind(peg)
        ? new IntegerVal({ peg })
        : new NumberVal({ peg })
      return opsite(out, r, ctx, atOp(op))
    },

    'positive-prefix': (r: Rule, ctx: JsonicContext, op: Op, terms: any) => {
      let val = terms[0]
      if (null == val) return incompleteNil(r, ctx)
      return opsite(val, r, ctx, atOp(op))
    },

    'func-paren': (r: Rule, ctx: JsonicContext, _op: Op, terms: any) => {
      let val = terms[1]
      // `path` and each scalar type are both the type keyword and a
      // function name, and the keyword has already been lexed as a value
      // by the time the paren arrives.
      const fname = true === terms[0]?.isPathKind ? 'path' :
        true === terms[0]?.isScalarKind ? scalarType(terms[0].peg)?.name ?? terms[0] : terms[0]

      if ('' !== fname) {
        val = buildCall(r, ctx, fname, terms.slice(1))
      }
      // `a:()` — grouping parens with nothing inside.
      if (null == val) return incompleteNil(r, ctx)
      // A parenthesis ends the chain a `string & empty()` is read in.
      if (true === val?.written) {
        val.written = false
      }
      else if (true === val?.folded) {
        val.folded = false
      }
      // ... and the same for a GROUPING paren, whose value is passed
      // straight through: `(([]%))` yielded a raw array, and addsite went
      // on to write a site onto it, throwing a TypeError that escaped the
      // unifier entirely ("Cannot set properties of undefined").
      const grouped = Array.isArray(val) ? bareList(val, r.k.path) : rawToVal(val)
      const out = writtenElsewhere(grouped, ctx) || dueSited.has(grouped) ?
        grouped : addsite(grouped, r, ctx)
      // A later argument was pathed as an element of the argument list,
      // and reads from the call's place, as the first does.
      if ('' !== fname && (true === out.isFunc || true === (out as any).isConstraint)) {
        out.peg.forEach((arg: any) => argumentAt(arg, out.path))
      }
      return out
    },
  }


  jsonic
    .use(asPlugin(Expr), {
      op: {
        'conjunct': {
          infix: true, src: '&', left: 16_000_000, right: 17_000_000
        },

        'disjunct': {
          infix: true, src: '|', left: 14_000_000, right: 15_000_000
        },

        'plus-infix': {
          src: '+',
          infix: true,
          left: 20_000_000,
          right: 21_000_000,
        },

        'negative': {
          src: '-',
          prefix: true,
          right: 22_000_000,
        },

        'positive': {
          src: '+',
          prefix: true,
          right: 22_000_000,
        },

        'dollar-prefix': {
          src: '$',
          prefix: true,
          right: 31_000_000,
        },

        'dot-infix': {
          src: '.',
          infix: true,
          left: 25_000_000,
          right: 24_000_000,
        },

        'dot-prefix': {
          src: '.',
          prefix: true,
          right: 24_000_000,
        },

        'star': {
          src: '*',
          prefix: true,
          right: 24_000_000,
        },

        'func': {
          paren: true,
          preval: {
            active: true,
            // allow: ['floor'], //Object.keys(funcMap)
          },
          osrc: '(',
          csrc: ')',
        },

        plain: null,
        addition: null,
        subtraction: null,
        multiplication: null,
        division: null,
        remainder: null,
      },
      evaluate: (r: Rule, ctx: JsonicContext, op: Op, terms: any) => {

        if (
          'func-paren' === op.name
          && !r.u?.paren_preval
        ) {
          terms = ['', ...terms]
        }


        let val: Val = opmap[op.name](r, ctx, op, terms)


        return val
      }
    })


  const CJ = jsonic.token['#E&']
  const CL = jsonic.token.CL
  const ST = jsonic.token.ST
  const TX = jsonic.token.TX
  const NR = jsonic.token.NR

  const QM = jsonic.token.QM

  const VL = jsonic.token.VL

  // A value keyword is a key wherever a key is written, optional or not.
  const OPTKEY = [TX, ST, NR, VL]


  jsonic.rule('expr', (rs: RuleSpec) => {
    rs.close([
      { s: [CJ, CL], b: 2, n: { expr: 0 }, g: 'expr,expr-end,spread' },
      // An argument after the first closes into the list its call holds, which the plugin would make a member of itself.
      { c: endsArgument, n: { expr: 0 }, g: 'expr,expr-end,aontu-argument' },
    ])
    return rs
  })


  jsonic.rule('val', (rs: RuleSpec) => {

    rs
      // @tabnas/path keeps one set of path arrays, and a nested parse writes over it.
      .bo((r: Rule) => { r.k.path = [...r.k.path] })

      // Before the core implicit-map alts: a value prefix, not a key.
      .open([
        {
          s: [VL, CL],
          c: (r: Rule) => 0 !== r.d && isAliasDecl(r.o0, r.o1),
          p: 'val',
          a: (r: Rule) => { r.u.aontu_alias_val = '' + r.o0.src },
          g: 'aontu-alias-val',
        },
      ], { append: false })
      .open([
        {
          s: [CJ, CL], p: 'map', b: 2, n: { pk: 1 },
          // @tabnas seeds a descended rule's node from its parent; without
          // a fresh node here the nested spread map (`a:&:{x:1}`) would
          // share the parent map's node object and self-reference.
          a: (r: Rule) => { r.node = keyTable() },
          g: 'spread'
        },

        {
          s: [OPTKEY, QM],
          c: (r) => 0 == r.d,
          p: 'map',
          b: 2,
          // Fresh node (see spread alt above): the optional dive descends
          // to a map and must not share the parent's node object.
          a: (r: Rule) => { r.node = keyTable() },
          g: 'pair,jsonic,top,aontu-optional',
        },

        {
          s: [OPTKEY, QM],
          p: 'map',
          b: 2,
          n: { pk: 1 },
          a: (r: Rule) => { r.node = keyTable() },
          g: 'pair,jsonic,top,dive,aontu-optional',
        },

      ])

      .ac((r: Rule, ctx: JsonicContext) => {
        const aname = r.u.aontu_alias_val
        // A PREFIX WHOSE VALUE IS ELIDED leaves its place elided, declared where it was due.
        if (null != aname && null == r.child.node) {
          r.node = undefined
          r.u.aontu_due = r.child.o0
          const en = elidedAt(addsite(new NilVal({ why: 'elided_value' }), r, ctx), r.child.o0)
          readAnnotation(r.o0, en, ctx)
          ; ((ctx as any).aontu_alias_hoist ||= []).push(
            { name: aliasScopedKey('' + aname, srcUrl(ctx)), val: en })
          return undefined
        }

        let valnode: Val = r.node
        let valtype = typeof valnode

        if ('string' === valtype) {
          valnode = addsite(new StringVal({ peg: r.node }), r, ctx)
        }
        else if ('number' === valtype) {
          const exact = true === ctx.meta.aontu?.exactNumbers ?
            readExactNumber(r.o0.src) : undefined
          // An overflowing literal (1e999) lexes to Infinity; that is an
          // error value, not a number (mirrors not_number in go/lang.go).
          if (undefined !== exact) {
            valnode = addsite(exactNumberVal(exact, r.o0.src), r, ctx)
          }
          else if (!Number.isFinite(r.node)) {
            valnode = addsite(new NilVal({ why: 'not_number' }), r, ctx)
          }
          else if (isLossyIntegerLiteral(r.node, r.o0.src)) {
            const nil = new NilVal({ why: 'lossy_integer_literal' })
            nil.details = { src: r.o0.src }
            valnode = addsite(nil, r, ctx)
          }
          // A literal is integer kind only if its source has no '.', its
          // value is integral, and it fits the int64 range: `1.0` is a
          // number, and so are 1e21 and 100000000000000000000 (see
          // isIntegerKind).
          else if (isIntegerKind(r.node, r.o0.src)) {
            valnode = addsite(new IntegerVal({ peg: r.node, src: r.o0.src }), r, ctx)
          }
          else {
            valnode = addsite(new NumberVal({ peg: r.node, src: r.o0.src }), r, ctx)
          }
        }
        else if ('boolean' === valtype) {
          valnode = addsite(new BooleanVal({ peg: r.node }), r, ctx)
        }
        else if (null === valnode) {
          valnode = addsite(new NullVal({ peg: r.node }), r, ctx)
        }

        const here = ctx.meta.multisource?.path ?? ''
        // A prefix's value keeps the site its own rule gave it.
        if (null == aname && null != valnode && 'object' === typeof valnode && valnode.site) {
          if (!writtenElsewhere(valnode, ctx) && !dueSited.has(valnode) &&
            !UNPLACED.has(valnode)) {
            siteAt(valnode, tokenSite(r.o0))
            valnode.site.url = here
          }
          // Where this file loaded it, which is where its key is written.
          else if ('multisource' === r.child?.name) {
            valnode.site.load = { row: r.o0.rI, col: r.o0.cI, url: here }
          }
        }
        // else { ERROR? }

        r.node = valnode

        if (null != aname && null != valnode) {
          readAnnotation(r.o0, valnode, ctx)
          const hoist = ((ctx as any).aontu_alias_hoist ||= [])
          hoist.push(
            { name: aliasScopedKey('' + aname, srcUrl(ctx)), val: valnode })
        }

        return undefined
      })

      .close([{ s: [CJ, CL], b: 2, g: 'spread,json,more' }])

      // `@` TAKES THE STRING RIGHT AFTER IT and nothing more (ruling 69),
      // so `@"a" | 3` is `(@"a") | 3`: the operand ends at its first
      // token, ahead of the expression rules, and only a string loads.
      .close([{
        c: (r: Rule) => 'multisource' === r.parent?.name,
        e: (r: Rule) => ST === r.o0.tin ? undefined : r.o0.bad('include_operand'),
        g: 'aontu-include-operand',
      }])

    return rs
  })


  jsonic.rule('map', (rs: RuleSpec) => {
    rs
      .open([
        { s: [CJ, CL], p: 'pair', b: 2, g: 'spread' },

        { s: [OPTKEY, QM], p: 'pair', b: 2, g: 'pair,list,val,imp,jsonic,aontu-optional' },
      ])

      .bc((r: Rule, ctx: JsonicContext) => {
        const optionalKeys = r.u.aontu_optional_keys ?? []
        // REQUIRED WINS between the statements of one map.
        const requiredKeys: string[] = r.u.aontu_required_keys ?? []
        for (const k of requiredKeys) {
          const oi = optionalKeys.indexOf(k)
          if (-1 !== oi) { optionalKeys.splice(oi, 1) }
        }
        const aliasDecls = r.u.aontu_alias_keys ?? []
        const aliasKeys: string[] = []
        const exportKeys: string[] = []

        let mo = r.node
        const landsFile = true === mo[FILE_ROOT_MARK]
        const landedKeys: string[] = mo[LANDED_KEYS_MARK] ?? []
        delete mo[FILE_ROOT_MARK]
        delete mo[LANDED_KEYS_MARK]

        // A REFUSED KEY TAKES NO KEY and is not OPTIONAL: its name is a
        // mark's, and the elision below would put it back.
        for (const kr of (r.u.aontu_key_refusals ?? []) as any[]) {
          if ('reserved_key' === kr.why) {
            delete mo[kr.key]
            const oi = optionalKeys.indexOf(kr.key)
            if (-1 !== oi) {
              optionalKeys.splice(oi, 1)
            }
          }
        }

        for (const k in mo) {
          // A KEY ELIDED ANYWHERE IS REFUSED, whatever value it also met.
          const loaded = elisionOf(mo[k])
          if ((null == mo[k] || null != loaded || null != r.u.aontu_elided_at?.[k]) &&
            MERGE_KEY !== k && REQUIRED_MARK_KEY !== k &&
            OPTIONAL_MARK_KEY !== k && ALIAS_MARK_KEY !== k) {
            // Pathed at the KEY, not at the enclosing map. addsite takes
            // the rule's path, which here is the map's, so the error
            // would otherwise name the container and leave the reader to
            // work out which key was elided.
            const en: any = loaded ?? elidedAt(addsite(new NilVal({ why: 'elided_value' }), r, ctx),
              r.u.aontu_elided_at[k])
            en.path = [...(r.k?.path ?? []), k]
            keyElided.add(en)
            mo[k] = en

            const oi = optionalKeys.indexOf(k)
            if (-1 !== oi) {
              optionalKeys.splice(oi, 1)
            }
          }
          // So is a map or list refused for its elided spread.
          else if (dueSited.has(mo[k])) {
            mo[k].path = [...(r.k?.path ?? []), k]
          }
        }

        for (const k of optionalKeys) {
          if (!(k in mo)) {
            mo[k] = addsite(new NilVal({ why: 'elided_value' }), r, ctx)
          }
        }

        const sp: any = (mo as any)[SPREAD]
        if (sp && sp.v.some((sv: any) => null == sv)) {
          r.node = elidedAt(addsite(new NilVal({ why: 'elided_value' }), r, ctx), sp.due)
          return undefined
        }

        const reservedRefusals: [string, Val][] = []
        for (const { key, tkn, why, details } of
          (r.u.aontu_key_refusals ?? []) as any[]) {
          const en: any = siteAt(addsite(new NilVal({ why }), r, ctx), tokenSite(tkn))
          if (null != details) {
            en.details = details
          }
          en.path = [...(r.k?.path ?? []), key]
          // A RESERVED KEY WAITS: its name is where the marks are kept.
          if ('reserved_key' === why) {
            reservedRefusals.push([key, en])
          }
          else {
            mo[key] = en
          }
        }

        // A NAME BELONGS TO THE FILE THAT DECLARED IT. Renamed here and
        // not at the key, so an elided value is still reported by the
        // name the source spells; rebuilt, as key order is resolution.
        const renamed = new Map<string, string>()
        for (const { name, key } of aliasDecls as any[]) {
          renamed.set(name, key)
          if (!aliasKeys.includes(key)) {
            aliasKeys.push(key)
          }
        }
        if (0 < renamed.size) {
          // A declaration set aside lands under its scoped key.
          const aside: Record<string, any> = r.u.aontu_alias_vals ?? {}
          const entries = Object.entries(mo)
          for (const [k] of entries) {
            delete mo[k]
          }
          for (const [k, v] of entries) {
            const key = renamed.get(k)
            if (undefined === key || undefined !== aside[k]) {
              mo[k] = v
            }
            else {
              mo[key] = v
              repathInstance(v, [...(r.k?.path ?? []), key])
              declareElisions(v, key)
            }
          }
          for (const [name, key] of renamed) {
            if (undefined !== aside[name]) {
              mo[key] = aside[name]
              repathInstance(aside[name], [...(r.k?.path ?? []), key])
              declareElisions(aside[name], key)
            }
          }
        }

        // `export` PUBLISHES NAMES AND NOTHING ELSE; a bare name, a key
        // and the wildcard are refused, and the argument is erased.
        for (const { items, tkn } of (r.u.aontu_export_decls ?? []) as any[]) {
          delete mo[tkn.val]
          const names = publishedNames(items)
          if (undefined === names) {
            const en: any =
              siteAt(addsite(new NilVal({ why: 'export_arg' }), r, ctx), tokenSite(tkn))
            en.path = [...(r.k?.path ?? []), EXPORT_DECL_NAME]
            mo[EXPORT_DECL_NAME] = en
          }
          else {
            exportKeys.push(...names.map((n) => aliasScopedKey(n, srcUrl(ctx))))
          }
        }

        // THE DESTRUCTURE IS ADDITIVE: the values land where the head
        // stands, each name binds in THIS file's scope, and a file
        // publishes only what IT declares. A DECLARATION IS THE
        // DOCUMENT'S, so the names go to the root and the values may
        // sit under a key.
        for (const im of (r.u.aontu_import_decls ?? []) as any[]) {
          const hoist = ((ctx as any).aontu_alias_hoist ||= [])
          const iv: any = mo[im.key]
          delete mo[im.key]
          const dv: any = declaringMap(iv)
          const ex: string[] = dv.exportKeys ?? []
          const ak: string[] = dv.aliasKeys ?? []
          for (const k of ak) {
            hoist.push({ name: k, val: dv.peg[k] })
            delete dv.peg[k]
          }
          if (0 < ak.length + ex.length) {
            dv.aliasKeys = []
            dv.exportKeys = []
          }
          repathInstance(iv, [...(r.k?.path ?? [])])
          ; (mo[MERGE_KEY] = mo[MERGE_KEY] || []).push(iv)
          const binds: AliasBind[] = 0 === im.names.length ?
            ex.map((k: string) =>
              ({ local: aliasBareName(k), remote: aliasBareName(k) })) : im.names
          for (const { local, remote } of binds) {
            const from = ex.find((k: string) => aliasBareName(k) === remote)
            let bind: Val
            if (undefined === from || !ak.includes(from)) {
              bind = siteAt(addsite(
                new NilVal({ why: 'import_not_exported' }), r, ctx), tokenSite(im.tkn))
              ; (bind as any).details = { name: remote }
                  const en: any = siteAt(addsite(
                new NilVal({ why: 'import_not_exported' }), r, ctx), tokenSite(im.tkn))
              en.details = { name: remote }
              mo[MERGE_KEY].push(en)
            }
            else {
              bind = addsite(new RefVal({ peg: [from], absolute: true }), r, ctx)
            }
            hoist.push({ name: aliasScopedKey(local, im.url), val: bind })
          }
        }

        // Marks carried over from a map include folded in the merge
        // hook above, applied here where the MapVal is built.
        if (mo[OPTIONAL_MARK_KEY] || mo[ALIAS_MARK_KEY] || mo[REQUIRED_MARK_KEY]) {
          const required = [...requiredKeys, ...(mo[REQUIRED_MARK_KEY] || [])]
          for (const k of required) {
            const oi = optionalKeys.indexOf(k)
            if (-1 !== oi) { optionalKeys.splice(oi, 1) }
          }
          for (const k of (mo[OPTIONAL_MARK_KEY] || [])) {
            if (!optionalKeys.includes(k) && !required.includes(k)) {
              optionalKeys.push(k)
            }
          }
          delete mo[REQUIRED_MARK_KEY]
          for (const k of (mo[ALIAS_MARK_KEY] || [])) {
            if (!aliasKeys.includes(k)) { aliasKeys.push(k) }
          }
          delete mo[OPTIONAL_MARK_KEY]
          delete mo[ALIAS_MARK_KEY]
        }

        // A value-prefix declaration lands here, at the document root
        // (ALIASES.0.md), as a copy pathed at its name.
        if (1 === r.d) {
          for (const { name, val } of ((ctx as any).aontu_alias_hoist ?? [])) {
            const acx = new AontuContext({ path: [name] })
            const copy: any = (val as any).clone(acx, { dup: true, path: [name] })
            repathInstance(copy, [name])
            mo[name] = null == mo[name] ? copy :
              addsite(new ConjunctVal({ peg: [mo[name], copy] }), r, ctx)
            if (!aliasKeys.includes(name)) { aliasKeys.push(name) }
          }
        }

        for (const k of aliasKeys) {
          declareIdent(mo[k])
        }

        //  Handle defered conjuncts, e.g. `{x:1 @"foo"}`
        const deferred = mo[MERGE_KEY]
        delete mo[MERGE_KEY]

        const refuseReserved = (map: any): void =>
          reservedRefusals.forEach(([key, en]) => { map.peg[key] = en })

        if (deferred) {
          let mop = { ...mo }

          let mopv = addsite(new MapVal({ peg: mop }), r, ctx) as MapVal
          mopv.optionalKeys = optionalKeys
          mopv.aliasKeys = aliasKeys
          mopv.exportKeys = exportKeys
          refuseReserved(mopv)

          r.node =
            addsite(new ConjunctVal({ peg: [mopv, ...deferred] }), r, ctx)
        }
        else {
          r.node = addsite(new MapVal({ peg: mo }), r, ctx)
          r.node.optionalKeys = optionalKeys
          r.node.aliasKeys = aliasKeys
          r.node.exportKeys = exportKeys
          refuseReserved(r.node)
        }
        if (landsFile) {
          for (const m of declaringMaps(r.node)) {
            if (!FILE_ROOTS.has(m)) {
              FILE_ROOTS.add(m)
              LANDED_KEYS.set(m, landedKeys)
            }
          }
        }

        return undefined
      })

      .close([{ s: [CJ, CL], b: 2, g: 'spread,json,more' }])

    return rs
  })


  jsonic.rule('list', (rs: RuleSpec) => {
    rs

      .bc((r: Rule, ctx: JsonicContext) => {
        const optionalKeys = r.u.aontu_optional_keys ?? []

        let ao = r.node

        // A LIST WITHOUT BRACKETS is the array its first value's rule
        // holds, which the parse answers, so bareList makes it a list.
        const bare = true === r.prev?.u?.implist && ao === r.prev.node

        const sp: any = (ao as any)[SPREAD]
        if (sp && sp.v.some((sv: any) => null == sv)) {
          r.node = elidedAt(addsite(new NilVal({ why: 'elided_value' }), r, ctx), sp.due)
          if (bare && 0 === r.d) {
            r.prev.node = r.node
          }
          else if (bare) {
            ao.push([SPREAD_MARK, r.node])
          }
          return undefined
        }

        if (bare) {
          if (null != sp) {
            ao.push([SPREAD_MARK, ...sp.v])
          }
          return undefined
        }

        for (let i = 0; i < ao.length; i++) {
          if (null == ao[i]) {
            // Pathed at the INDEX, for the same reason as the map case.
            const en: any = addsite(new NilVal({ why: 'elided_value' }), r, ctx)
            en.path = [...(r.k?.path ?? []), '' + i]
            ao[i] = en
          }
          else if (dueSited.has(ao[i])) {
            ao[i].path = [...(r.k?.path ?? []), '' + i]
          }
        }

        // No merge-key arm here: the deferred map.merge that writes it
        // only ever fires for a `pair` rule, whose parent is always a
        // `map` rule with a plain-object node — never a list.
        {
          r.node = addsite(new ListVal({ peg: ao }), r, ctx)
          r.node.optionalKeys = optionalKeys
          if (1 === r.d && 0 < ((ctx as any).aontu_alias_hoist ?? []).length) {
            r.node = addsite(new NilVal({ why: 'alias_not_toplevel' }), r, ctx)
          }
        }

        return undefined
      })


    return rs
  })


  const pairkey = (r: Rule) => {
    const key_token = r.o0
    const key =
      ST === key_token.tin || TX === key_token.tin
        ? key_token.val
        : key_token.src // Was number, use original text

    r.u.key = key
  }


  // A destructure head as a list element stands below the root, refused there under the first name it
  // takes; the wildcard, which takes them all, under its own spelling.
  const headBelowTop =
    (name: string, head: any, rule: Rule, ctx: JsonicContext): Val => {
      const at = [...rule.k.path, '' + rule.node.length]
      const nv: any = siteAt(
        addsite(new NilVal({ why: 'alias_not_toplevel' }), rule, ctx), tokenSite(head))
      nv.path = [...at, name]
      const mv: any = addsite(new MapVal({ peg: { [name]: nv } }), rule, ctx)
      mv.path = at
      return mv
    }

  const asSlots = (r: Rule): Record<string, any> => r.node as any

  const snapshotPairSlot = (r: Rule, key: string) => {
    const node = asSlots(r)
    r.u.aontu_pair_slot = {
      key,
      had: Object.prototype.hasOwnProperty.call(node, key),
      was: node[key],
      len: node.length,
    }
  }

  const restorePairSlot = (r: Rule) => {
    const slot: any = r.u.aontu_pair_slot
    if (null == slot) {
      return
    }
    const node = asSlots(r)
    if (slot.had) {
      node[slot.key] = slot.was
    }
    else {
      delete node[slot.key]
    }
    node.length = slot.len
  }


  jsonic.rule('pair', (rs: RuleSpec) => {
    rs
      .open([
        {
          s: [VL, CL], p: 'val',
          c: (r) => isAliasKey(r.o0, r.o1),
          u: { pair: true },
          a: (r) => { r.u.key = ('' + r.o0.src).substring(1) },
          g: 'aontu-alias-key',
        },

        {
          s: [CJ, CL], p: 'val',
          u: { spread: true },
          g: 'spread'
        },

        {
          s: [OPTKEY, QM], b: 1, r: 'pair', u: { aontu_optional: true },
          g: 'aontu-optional-key'
        },

        {
          s: [QM, CL],
          c: (r) => r.prev.u.aontu_optional,
          p: 'val',
          u: { pair: true },
          a: (r) => {
            pairkey(r.prev)
            r.u.key = r.prev.u.key

            r.parent.u.aontu_optional_keys = (r.parent.u.aontu_optional_keys || [])
            r.parent.u.aontu_optional_keys.push('' + r.u.key)
          },
          g: 'aontu-optional-pair'
        }
      ])

      // NOTE: manually adjust path - @tabnas/path ignores as not pair:true
      .ao((r) => {
        if (0 < r.d && r.u.spread) {
          r.child.k.path = [...r.k.path, '&']
          r.child.k.key = '&'
        }
      })

      // A DECLARATION'S ELISION IS ITS VALUE, not an elided key of its spelling.
      .bc(false, (rule: Rule, ctx: JsonicContext) => {
        if (!isAliasDecl(rule.o0, rule.o1)) {
          return
        }
        const key = '' + rule.u.key
        if (null == rule.child.node) {
          const en: any = elidedAt(
            addsite(new NilVal({ why: 'elided_value' }), rule, ctx), dueOf(rule.child))
          en.path = [...en.path, key]
          rule.child.node = en
        }
        // A key that was elided keeps its slot.
        if (key in rule.node && null == rule.node[key]) {
          rule.node[key] = elidedAt(addsite(new NilVal({ why: 'elided_value' }), rule, ctx),
            rule.parent.u.aontu_elided_at[key])
        }
      })

      .bc((rule: Rule, ctx: JsonicContext) => {
        // TRAVERSE PARENTS TO GET PATH

        // AN OPTIONAL PAIR OPENS ON ITS `?`: the rule before read the key.
        const ktkn: any = true === rule.prev?.u?.aontu_optional ?
          rule.prev.o0 : rule.o0
        const holder: any = rule.parent
        const kr = keyRefusalOf(ktkn, rule.o1)
        if (null != kr) {
          holder.u.aontu_key_refusals = (holder.u.aontu_key_refusals || [])
          holder.u.aontu_key_refusals.push(
            { key: keyName(ktkn), tkn: ktkn, url: srcUrl(ctx), ...kr })
        }
        else if (isAliasKey(ktkn, rule.o1) && null != rule.child.node) {
          readAnnotation(ktkn, rule.child.node, ctx)
          ; ((ctx as any).aontu_alias_hoist ||= []).push({
            name: aliasScopedKey('' + ktkn.src, srcUrl(ctx)), val: rule.child.node,
          })
        }
        else if (isAliasDecl(ktkn, rule.o1)) {
          readAnnotation(ktkn, rule.child.node, ctx)
          holder.u.aontu_alias_keys = (holder.u.aontu_alias_keys || [])
          holder.u.aontu_alias_keys.push({
            name: '' + ktkn.src,
            key: aliasScopedKey('' + ktkn.src, srcUrl(ctx)),
          })
        }
        else if (true === ktkn?.use?.aontu_export) {
          holder.u.aontu_export_decls = (holder.u.aontu_export_decls || [])
          holder.u.aontu_export_decls.push(
            { items: ktkn.use.aontu_export_items, tkn: ktkn })
        }
        else if (null != ktkn?.use?.aontu_import) {
          holder.u.aontu_import_decls = (holder.u.aontu_import_decls || [])
          holder.u.aontu_import_decls.push({
            key: '' + ktkn.src,
            names: ktkn.use.aontu_import,
            url: srcUrl(ctx),
            tkn: ktkn,
          })
        }
        else if (!rule.u.spread && true !== rule.prev?.u?.aontu_optional &&
          'multisource' !== rule.child?.name) {
          holder.u.aontu_required_keys = (holder.u.aontu_required_keys || [])
          holder.u.aontu_required_keys.push(keyName(ktkn))
        }

        if (rule.u.spread) {
          rule.node[SPREAD] =
            (rule.node[SPREAD] || { o: rule.o0.src, v: [] })

          rule.node[SPREAD].v.push(rule.child.node)
          if (null == rule.child.node) {
            rule.node[SPREAD].due ??= dueOf(rule.child)
          }
        }
        // `{,}` reads a pair that holds neither a key nor a value.
        else if (null == rule.child.node && ctx.NOTOKEN !== rule.child.o0) {
          (holder.u.aontu_elided_at ||= Object.create(null))['' + rule.u.key] ??=
            dueOf(rule.child)
        }

        return undefined
      })

      .close([
        { s: [CJ, CL], c: (r) => r.lte('pk', 0) || r.lte('dmap', 1), r: 'pair', b: 2, g: 'spread,json,pair' },
        { s: [CJ, CL], b: 2, g: 'spread,json,more' }
      ])


    return rs
  })


  jsonic.rule('elem', (rs: RuleSpec) => {
    rs
      .open([
        {
          s: [VL, CL], p: 'val',
          c: (r) => isAliasKey(r.o0, r.o1),
          u: { spread: true, done: true, list: true, pair: true },
          a: (r) => {
            r.u.key = ('' + r.o0.src).substring(1)
            snapshotPairSlot(r, '' + r.u.key)
          },
          g: 'aontu-alias-key-elem',
        },

        {
          s: [CJ, CL],
          p: 'val',
          u: { spread: true, done: true, list: true },
          g: 'spread'
        },

        {
          s: [OPTKEY, QM], b: 1, r: 'elem', u: { aontu_optional: true },
          g: 'aontu-optional-key-elem'
        },

        {
          s: [QM, CL],
          c: (r) => r.prev.u.aontu_optional,
          p: 'val',
          u: {
            spread: true, done: true, list: true, pair: true,
            aontu_optional_elem: true,
          },
          a: (r) => {
            pairkey(r.prev)
            r.u.key = r.prev.u.key
            snapshotPairSlot(r, '' + r.u.key)
          },
          g: 'aontu-optional-elem'
        },

        {
          s: [OPTKEY, CL], p: 'val',
          u: { spread: true, done: true, list: true, pair: true },
          a: (r) => {
            pairkey(r)
            snapshotPairSlot(r, '' + r.u.key)
          },
          g: 'aontu-plain-pair-elem'
        }
      ])


      .ao((r) => {
        if (0 < r.d && r.u.spread && !r.u.pair) {
          r.k.index = r.k.index - 1

          const seg = '&'
          r.child.k.path = [...r.k.path, seg]
          r.child.k.key = seg
        }
        else if (0 < r.d && r.u.pair) {
          const at = '' + (r.node?.length ?? 0)
          const seg = '' + r.u.key
          // A declaration prefixes the element, which keeps its path.
          const decl = isAliasDecl(
            true === r.u.aontu_optional_elem ? r.prev.o0 : r.o0, r.o1)
          r.child.k.path = decl ? [...r.k.path, at] : [...r.k.path, at, seg]
          r.child.k.key = decl ? at : seg
        }
      })

      .bc((rule: Rule, ctx: JsonicContext) => {
        // TRAVERSE PARENTS TO GET PATH

        // A list without brackets that an expression opens skips the list rule.
        if (rule.u.spread && !rule.u.pair && 'list' !== rule.parent.name) {
          rule.node.push([SPREAD_MARK, rule.child.node ??
            elidedAt(addsite(new NilVal({ why: 'elided_value' }), rule, ctx), dueOf(rule.child))])
        }
        else if (rule.u.spread && !rule.u.pair) {
          rule.node[SPREAD] =
            (rule.node[SPREAD] || { o: rule.o0.src, v: [] })
          rule.node[SPREAD].v.push(rule.child.node)
          if (null == rule.child.node) {
            rule.node[SPREAD].due ??= dueOf(rule.child)
          }
        }

        restorePairSlot(rule)

        if (true === rule.u.pair) {
          const key = '' + rule.u.key
          const ktkn: any = true === rule.u.aontu_optional_elem ?
            rule.prev.o0 : rule.o0
          let v: any = rule.child.node
          const kr = keyRefusalOf(ktkn, rule.o1)
          const heads: AliasBind[] | undefined = ktkn?.use?.aontu_import
          if (undefined !== heads) {
            rule.node.push(headBelowTop(heads[0]?.local ?? '%', ktkn, rule, ctx))
            return undefined
          }
          if (null == v) {
            v = elidedAt(addsite(new NilVal({ why: 'elided_value' }), rule, ctx), dueOf(rule.child))
            v.path = [...(rule.k?.path ?? []), '' + rule.node.length,
              ...(null == kr && isAliasDecl(ktkn, rule.o1) ? [] : [key])]
          }
          // THE KEY IS HELD TO THE MAP'S RULES: a key the map rule would
          // refuse (a bare-text refusal) is refused
          // here too, in the value's place and sited at the key, rather
          // than generated as the element `[{"x=y": 1}]`.
          else if (null != kr) {
            v = siteAt(addsite(new NilVal({ why: kr.why }), rule, ctx), tokenSite(ktkn))
            if (null != kr.details) {
              v.details = kr.details
            }
            v.path = [...(rule.k?.path ?? []),
              '' + rule.node.length, key]
          }
          // An element is a value position, so the prefix form applies.
          if (null == kr && isAliasDecl(ktkn, rule.o1)) {
            readAnnotation(ktkn, v, ctx)
            ; ((ctx as any).aontu_alias_hoist ||= [])
              .push({ name: aliasScopedKey(key, srcUrl(ctx)), val: v })
            rule.node.push(v)
            return undefined
          }

          if (isAliasKey(ktkn, rule.o1) && null != rule.child.node) {
            readAnnotation(ktkn, v, ctx)
            ; ((ctx as any).aontu_alias_hoist ||= []).push({
              name: aliasScopedKey('' + ktkn.src, srcUrl(ctx)), val: v,
            })
          }

          const mv: any = addsite(
            new MapVal({ peg: { [key]: v } }), rule, ctx)
          // The element's path is the list's plus its index, as any
          // element's is (and as the Go port paths it): the map rule's
          // "is this the top level" test reads the path, so an element
          // of a top-level list must not read as the root.
          mv.path = [...(rule.k?.path ?? []), '' + rule.node.length]
          // A REFUSED KEY IS NOT OPTIONAL: the refusal would be dropped.
          if (true === rule.u.aontu_optional_elem && null == kr) {
            mv.optionalKeys = [key]
          }
          rule.node.push(mv)
        }

        return undefined
      })

      .close([{ s: [CJ, CL], r: 'elem', b: 2, g: 'spread,json,more' }])

    return rs
  })

}


const INCLUDE_KINDS: { [kind: string]: string } = {
  aontu: 'source',

  json: 'json',
  jsonld: 'json',
  jsonc: 'jsonc',
  json5: 'json5',
  jsonic: 'jsonic',
  jsc: 'jsonic',
  toml: 'toml',
  yaml: 'yaml',
  yml: 'yaml',
  ini: 'ini',

  txt: 'text',
}


export function includeFormat(
  ext: string, textExt?: string[], bytesExt?: string[]): string | undefined {
  const known = INCLUDE_KINDS[ext]
  if (undefined !== known) {
    return known
  }
  if (REFUSED_EXT.has(ext) || WITHDRAWN_EXT === ext) {
    return undefined
  }
  return textExt?.includes(ext) ? 'text' : bytesExt?.includes(ext) ? 'bytes' : undefined
}


export function widens(ext: string): boolean {
  return undefined === INCLUDE_KINDS[ext] && !REFUSED_EXT.has(ext) && WITHDRAWN_EXT !== ext
}


// The data format an entry document is read in, where its extension
// names one. JSON stays aontu source, whose reading of a number is exact.
export function operandFormat(path: string | undefined): string | undefined {
  const format = includeFormat(extKindOf(path ?? ''))
  return 'source' === format || 'text' === format || 'json' === format ?
    undefined : format
}


// Extensions no widening may reach. `js` executes under multisource's
// default processor; `''` is the no-extension fallback, which names no
// file type at all.
const REFUSED_EXT = new Set(['js', ''])

// The extension the language once accepted beside `.aontu`.
const WITHDRAWN_EXT = 'aon'


function extKindOf(full: string): string {
  const seg = (full.match(/[^\\/]*$/) as string[])[0]
  return (seg.match(/\.([^.]*)$/) || ['', ''])[1].toLowerCase()
}

// The refusal message, naming the extension -- because the extension is
// the whole reason, and a reader told only "not readable" has to guess
// which part of the path the engine objected to. Byte-identical to Go's
// extensionMsg.
function rebasePaths(v: any, cut: number, base: string[], seen: Set<any>): void {
  if (true !== v?.isVal || seen.has(v)) {
    return
  }
  seen.add(v)
  if (Array.isArray(v.path) && cut <= v.path.length) {
    v.path = [...base, ...v.path.slice(cut)]
  }
  const peg: any = v.peg
  const kids: any[] = Array.isArray(peg) ? peg : true === peg?.isVal ? [peg] :
    null != peg && 'object' === typeof peg ? Object.values(peg) : []
  kids.forEach((c: any) => rebasePaths(c, cut, base, seen))
  rebasePaths(v.spread?.cj, cut, base, seen)
}


// A term of an operator in a later argument was pathed as that argument was.
function argumentAt(v: any, at: string[]): void {
  if (true !== v?.isVal) {
    return
  }
  if (at.length < v.path.length) {
    rebasePaths(v, v.path.length, at, new Set())
  }
  if (Array.isArray(v.peg) && true !== v.isList && true !== v.isFunc && true !== v.isConstraint) {
    v.peg.forEach((c: any) => argumentAt(c, at))
  }
}


// What an expression in a call goes on with, or the call.
const GOES_ON = ['&', '|', '.', '+', '(', ')', ']', '}', '?', ':', '']

// Whether an argument after a call's first ends here, with no map, list or call between.
function endsArgument(_: Rule, ctx: any): boolean {
  const over = (i: number): number => ['expr', 'val'].includes(ctx.rs[i]?.name) ? over(i - 1) : i
  const at = over(ctx.rsI - 1)
  return !GOES_ON.includes(ctx.t0.src) && 'elem' === ctx.rs[at]?.name && 'paren' === ctx.rs[over(at - 1)]?.name
}


// An expression's evaluation copies a list without brackets element by
// element, so the list carries its spread as an element, headed so.
const SPREAD_MARK = {}

function isSpreadMark(e: any): boolean {
  return Array.isArray(e) && SPREAD_MARK === e[0]
}

function markedSpreads(els: any[]): any[] {
  return els.filter(isSpreadMark).flatMap((m: any[]) => m.slice(1))
}

// A spread written with no value refuses the list that holds it.
function elidedSpread(els: any[]): any {
  return markedSpreads(els).find((v: any) => true === v.isNil && 'elided_value' === v.why)
}

// A list without brackets has no position, and keeps none where it
// loads: it keeps the file it was written in.
const UNPLACED = new WeakSet<object>()

// The parser pathed each element of a list without brackets one place
// early, its spread too, and left an elided element empty.
function bareList(els: any[], path: any[]): Val {
  const refused = elidedSpread(els)
  if (undefined !== refused) {
    refused.path = [...path]
    return refused
  }
  const seen = new Set<any>()
  markedSpreads(els).forEach((v: any) =>
    rebasePaths(v, v.path?.length, [...path, '&'], seen))
  const list: any = rawToVal(els.map((el: any) =>
    null == el ? new NilVal({ why: 'elided_value' }) : el))
  list.peg.forEach((el: any, i: number) =>
    rebasePaths(el, el.path.length, [...path, i], seen))
  return list
}


function extensionMsg(path: string, ext: string): string {
  const which = '' === ext ? 'no extension' : 'extension: .' + ext
  return 'include not readable: ' + path + ' (' + which + ')'
}

const refuseProcessor = (res: any) => {
  // `full` is the one part a host resolution may leave out -- it is the
  // path the resolver CHOSE, and a resolver that answers from something
  // other than a filesystem need not have one. The written path always
  // reaches here, so it is the fallback.
  const err: any = new Error(extensionMsg(res.path, extKindOf(res.full ?? res.path)))
  err.code = 'include_extension'
  throw err
}


// ONE READER PER FORMAT, BUILT ONCE. These are stateless parsers and
// building a jsonic instance is not free, so they are made at module
// load rather than per include. The file name is passed through so a
// syntax error inside an included `.toml` names the `.toml`.
const DATA_READERS: { [format: string]: (src: string, fileName: string) => any } =
  (() => {
    const viaPlugin = (plugin: any) => {
      const jsonic = Jsonic.make().use(plugin)
      return (src: string, fileName: string) => jsonic(src, { fileName })
    }
    const toml = viaPlugin(Toml)
    // The strict RFC 8259 reader is its own parser rather than a
    // plugin, and it is `make().parse` rather than the module's bare
    // `parse`: only the instance carries the meta bag, and without it
    // a syntax error in an included `.json` says `<no-file>`.
    const json = makeJsonParser()
    return {
      json: (src: string, fileName: string) => json.parse(src, { fileName }),
      jsonc: viaPlugin(Jsonc),
      json5: viaPlugin(Json5),
      // Plain jsonic needs no plugin: it IS the base parser.
      jsonic: (src: string, fileName: string) => Jsonic(src, { fileName }),
      toml: (src: string, fileName: string) => tomlDates(toml(src, fileName)),
      yaml: viaPlugin(Yaml),
      ini: viaPlugin(Ini),
    }
  })()

function tomlDates(node: any): any {
  if (Array.isArray(node)) {
    return node.map(tomlDates)
  }
  if (null === node || 'object' !== typeof node) {
    return node
  }
  const keys = Object.keys(node)
  const mark = node.__toml__
  if (1 === keys.length && '__toml__' === keys[0] && null != mark &&
    'string' === typeof mark.kind && 'string' === typeof mark.src) {
    return mark.src
  }
  const out: Record<string, any> = keyTable()
  for (const k of keys) {
    out[k] = tomlDates(node[k])
  }
  return out
}

const dataProcessor = (format: string) => (res: any) => {
  res.val = sitedAt(rawToVal(DATA_READERS[format](res.src, res.path)), res.full)
}

const textProcessor = (res: any) => {
  res.val = new StringVal({ peg: res.src })
}

// The resolver keeps a bytes include's own bytes, which its text lost.
const bytesProcessor = (res: any) => {
  res.val = new TypedVal({
    peg: encodeBytes(res.bytes ?? textBytes(res.src), 'base64'),
    kind: scalarType('bytes') as ScalarType,
  })
}

// A widened extension's reading, named by the include that decided it.
const TEXT_KIND = 'aontu-text'
const BYTES_KIND = 'aontu-bytes'

// ident() is the whole of a declaration's value, or of one declaration
// of a name declared more than once, whose values meet.
function declareIdent(v: any): void {
  if (true === v?.isIdentFunc) {
    v.declared = true
  }
  else if (true === v?.isConjunct) {
    v.peg.forEach(declareIdent)
  }
}


// How far below its file's root each `$` path of an included file stands, until the whole parse places it.
const FILE_DEPTH = new WeakMap<RefVal, number>()

function fileDepths(root: Val): void {
  // Off the native stack: this runs before the depth budget is checked.
  eachPlaced(root, [], (v: any) => {
    const text = true === v?.isPathFunc ? v.peg[0] : undefined
    const addr = true === text?.isScalar && 'string' === typeof text.peg ? parseAddress(text.peg) : undefined
    if (addr?.absolute) {
      v.peg[0] = new RefVal({ peg: addr.parts, absolute: true })
      v.peg[0].site = text.site
    }
  })
  eachRef(root, [], (v: RefVal, at: string[]) => {
    if (v.absolute && !v.global && undefined === v.aliasKey && !FILE_DEPTH.has(v)) {
      FILE_DEPTH.set(v, at.length)
    }
  })
}

// A `$` path in a file included below the top reads from where the file landed.
function rootPaths(root: Val): Val {
  const listed = listedNames(root)
  if (undefined !== listed) {
    return listed
  }
  landNames(root)
  eachRef(root, [], placeRootPath)
  return root
}

// Where an include loaded v: an element that meets one with another value is a conjunct holding it as a term.
function loadOf(v: any): LoadSite | undefined {
  if (undefined !== v.site.load || true !== v.isConjunct) {
    return v.site.load
  }
  return v.peg.map(loadOf).find((l: any) => undefined !== l)
}

// A root list has no root to land a file's names at, so a file that declares one is refused at its element.
function listedNames(root: any): Val | undefined {
  if (true !== root?.isList) {
    return undefined
  }
  for (const [i, el] of Object.entries(root.peg) as [string, any][]) {
    let named: { name: string, at: string[] } | undefined
    eachPlaced(el, [i], (v: any, at: string[]) => {
      if (undefined === named && FILE_ROOTS.has(v)) {
        const keys: string[] = LANDED_KEYS.get(v) ?? v.aliasKeys
        named = 0 < keys.length ? { name: aliasBareName(keys[0]), at } : undefined
      }
    })
    if (undefined !== named) {
      const nv: any = new NilVal({ why: 'alias_not_toplevel' })
      const load = loadOf(el)
      nv.site = undefined === load ? el.site :
        new Site({ row: load.row, col: load.col, url: load.url })
      nv.path = [...named.at, named.name]
      return nv
    }
  }
  return undefined
}

function placeRootPath(v: RefVal, at: string[]): void {
  const depth = FILE_DEPTH.get(v)
  if (undefined !== depth && depth < at.length) {
    v.absolute = false
    v.froot = at.slice(0, at.length - depth)
    v.fdepth = depth
    // `landing` reads a template's path, which keeps its `&`, as standing short of the member.
    if (v.froot.includes('&')) {
      v.path = [...at]
    }
  }
  FILE_DEPTH.delete(v)
}


// Each `$` path of an included file that reads from where the file landed below the top, with its place.
function filedPaths(root: Val): { ref: RefVal, at: string[] }[] {
  const out: { ref: RefVal, at: string[] }[] = []
  eachRef(root, [], (ref: RefVal, at: string[]) => {
    if (undefined !== ref.froot) {
      out.push({ ref, at })
    }
  })
  return out
}


// The maps an included file declares its names in, until the whole parse places them.
const FILE_ROOTS = new WeakSet<object>()
// The names a splice brought into a map from a file; unset where the map is a file's own root.
const LANDED_KEYS = new WeakMap<object, string[]>()

function declaringMaps(v: any): any[] {
  return true === v?.isMap ? [v] :
    true === v?.isConjunct ? v.peg.flatMap(declaringMaps) :
      true === v?.isFunc && 1 === v.peg?.length ? declaringMaps(v.peg[0]) : []
}

// A file's names are its landing's: renamed for it and declared at the document root.
function landNames(root: Val): void {
  const home = declaringMaps(root)[0]
  const landed: [any, string[]][] = []
  eachPlaced(root, [], (v: any, at: string[]) => {
    if (FILE_ROOTS.has(v) && 0 < at.length) {
      landed.push([v, at])
    }
  })
  landed.sort((a, b) => b[1].length - a[1].length)
  for (const [m, at] of undefined === home ? [] : landed) {
    m.exportKeys = []
    const keys: string[] = declaredKeys(LANDED_KEYS.get(m) ?? m.aliasKeys)
    LANDED_KEYS.delete(m)
    if (0 === keys.length) {
      continue
    }
    const names = new Map<string, string>(
      keys.map((k: string) => [k, k + LANDED + at.join(LANDED)]))
    const used = new Set<string>()
    eachRef(root, [], (v: RefVal, place: string[]) => {
      const to = names.get(v.aliasKey as string)
      if (undefined !== to && at.every((seg: string, i: number) => seg === place[i])) {
        v.peg = [to]
        used.add(to)
      }
    })
    for (const [k, to] of names) {
      const body = m.peg[k]
      delete m.peg[k]
      // A body nothing uses is still read at each member: the member holds a use of it as a declaration.
      if (at.includes('&') && !used.has(to)) {
        const use = new RefVal({ peg: [to], absolute: true })
        use.site = body.site
        m.peg[checkKey(k)] = use
        m.aliasKeys.push(checkKey(k))
      }
      eachRef(body, [...at, k], placeRootPath)
      repathInstance(body, [to])
      landElisions(body, k, to)
      home.peg[to] = undefined === home.peg[to] ? body :
        new ConjunctVal({ peg: [home.peg[to], body] })
      if (!home.aliasKeys.includes(to)) {
        home.aliasKeys.push(to)
      }
    }
    m.aliasKeys = m.aliasKeys.filter((k: string) => !names.has(k))
  }
}


// Each reference in a parsed tree, with its place as an instance's path spells it, a template's `&` included.
function eachRef(v: any, at: string[], fn: (ref: RefVal, at: string[]) => void): void {
  eachPlaced(v, at, (kid: any, place: string[]) => kid instanceof RefVal && fn(kid, place))
}

// Each value in a parsed tree with its place; a reference is a leaf.
// An explicit stack, so a document's depth is not the native stack's, which the budget corpora outgrow cold.
function eachPlaced(root: any, start: string[], fn: (v: any, at: string[]) => void): void {
  const stack: [any, string[]][] = [[root, start]]
  while (0 < stack.length) {
    const [v, at] = stack.pop()!
    fn(v, at)
    if (v instanceof RefVal) {
      continue
    }
    const kids: [any, string[]][] = []
    if (true === v?.isMap || true === v?.isList) {
      if (null != v.spread?.cj) {
        kids.push([v.spread.cj, [...at, '&']])
      }
      for (const k of Object.keys(v.peg)) {
        kids.push([v.peg[k], [...at, k]])
      }
    }
    else if (true === v?.isVal) {
      // First: a reference is placed at its first visit, so a template's `&` wins over the plain walk.
      for (const tmpl of generated(v)) {
        kids.push([tmpl, [...at, '&']])
      }
      walkVals(v, (kid: any) => kid === v || (kids.push([kid, at]), false), new Set())
    }
    // Pushed last, visited first: the stack keeps the walk's order.
    for (let i = kids.length - 1; 0 <= i; i--) {
      stack.push(kids[i])
    }
  }
}


// The templates a generator instantiates at each member it makes: each and pack's template, emit's body pieces.
function generated(v: any): Val[] {
  if (true === v.isEachFunc || true === v.isPackFunc) {
    return v.peg.slice(1, 2)
  }
  if (true !== v.isEmitFunc) {
    return []
  }
  const table: any = v.peg[1]
  const maps: any[] = true === table.isList ? table.peg : [table]
  return maps.flatMap((m: any) => true === m.isMap && true === m.peg.body?.isList ? m.peg.body.peg : [])
}


function includeProcessors(textExt?: string[], bytesExt?: string[]):
  { [kind: string]: any } {
  const map: { [kind: string]: any } = {
    // multisource's fallback for an extension no entry names, so it is
    // the one that catches whatever the resolver's gate did not.
    '': refuseProcessor,
    // ... and the one upstream default that would EXECUTE the file.
    js: refuseProcessor,
    [TEXT_KIND]: textProcessor,
    [BYTES_KIND]: bytesProcessor,
  }
  const parse = makeJsonicProcessor()
  // A failure inside an included file carries that file's text out, so
  // its frame shows the file whatever reader the resolver used. The last
  // `@` written is the outermost, where the entry loaded the failure.
  const reading = (read: (res: any, ...rest: any[]) => any) =>
    (res: any, ...rest: any[]) => {
      try {
        return read(res, ...rest)
      }
      catch (e: any) {
        e.includedSrc ??= res.src
        e.includedUrl ??= res.full
        const at = rest[1].parent.o0
        e.loadAt = { row: at.rI, col: at.cI }
        throw e
      }
    }
  const source = reading((res: any, ...rest: any[]) => {
    const out = (parse as any)(res, ...rest)
    if (Array.isArray(res.val)) {
      res.val = bareList(res.val, rest[1].k.path)
      res.val.site.url = res.full
      UNPLACED.add(res.val)
    }
    fileDepths(res.val)
    for (const m of declaringMaps(res.val)) {
      FILE_ROOTS.add(m)
      LANDED_KEYS.delete(m)
    }
    return out
  })
  const forKind = (kind: string) => {
    const format = includeFormat(kind)
    if ('source' === format) return source
    if ('text' === format) return textProcessor
    return reading(dataProcessor(format as string))
  }
  for (const kind of Object.keys(INCLUDE_KINDS)) {
    map[kind] = forKind(kind)
  }
  // A host's own resolver names the extension, and the options read it.
  for (const [exts, read] of [[textExt, textProcessor], [bytesExt, bytesProcessor]] as const) {
    for (const ext of exts ?? []) {
      map[ext] ??= read
    }
  }
  return map
}


// Every file a path can name, in order (ADR-105: the list is aontu's own).
function sourceCandidates(full: string, sep: string = '/'): string[] {
  return full.slice(full.lastIndexOf(sep) + 1).includes('.') ? [full] :
    [full, full + '.aontu', full + sep + 'index.aontu']
}


// The folder of a source, '' for a virtual key that has none.
function folderOf(path: string): string {
  const dir = pathDirname(path)
  return '.' === dir && !path.startsWith('.') ? '' : dir
}


function readsDisk(fs: any): boolean {
  return null == fs || readFileSync === fs.readFileSync
}


// What a resolved include may reach, and how it is confined:
// docs/trust.md.
function makeModelResolver(options: any) {
  const capability = options.trust?.include ?? 'system'

  const memCapability =
    'object' === typeof capability && null != (capability as any).mem
  // An EMPTY root denies: resolving it yields the process directory.
  const emptyRoot =
    'object' === typeof capability && '' === (capability as any).root
  const rootDir: string | undefined =
    'object' === typeof capability &&
      'string' === typeof (capability as any).root &&
      '' !== (capability as any).root
      ? pathResolve((capability as any).root) : undefined

  const memFiles: any =
    { __proto__: null, ...(memCapability ? (capability as any).mem : options.resolver?.mem) }

  const realpath = (p: string): string => {
    try {
      return realpathSync(p)
    }
    catch {
      const parent = pathDirname(p)
      if (parent === p) {
        return p
      }
      return pathJoin(realpath(parent), pathBasename(p))
    }
  }

  const outsideRoot = (root: string, full: string): boolean => {
    const rootReal = realpath(root)
    const fullReal = realpath(full)
    return fullReal !== rootReal && !fullReal.startsWith(rootReal + pathSep)
  }

  const deny = (path: string): never => {
    // Only 'none' and 'root' can deny: the mem capability's misses are
    // not-found (its set is the whole world), so there is no third arm.
    const capname = null == rootDir ? 'none' : 'root:' + rootDir
    const err: any = new Error(
      'include denied: ' + path + ' (capability: ' + capname + ')')
    err.code = 'include_denied'
    throw err
  }

  const refuseExtension = (path: string, full: string): never => {
    const err: any = new Error(extensionMsg(path, extKindOf(full)))
    err.code = 'include_extension'
    throw err
  }

  // A language-supplied model that does not exist throws, as a denial
  // does: a typo in an `aontu:` name must not go looking on disk.
  const modelNotFound = (path: string): never => {
    const err: any = new Error(
      'source not found: ' + path +
      ' (the language-supplied models are ' + AONTU_MODELS.join(', ') + ')')
    err.code = 'multisource_not_found'
    throw err
  }

  const flags: PackageReads = { text: options.textExt ?? [], bytes: options.bytesExt ?? [] }
  // A Lang made without an Aontu has no evaluator to read a package file.
  const readsPackages = !memCapability && true !== (options as any).packageFile &&
    null != options.mod?.eval

  // The innermost directory at or above dir that holds a package file,
  // looking no further than a root.
  const packageOf = (ctx: any, dir: string): string | undefined => {
    const known: Map<string, string | undefined> = ctx.meta.aontu.packageDirs
    if (!known.has(dir)) {
      const up = pathDirname(dir)
      known.set(dir, null != rootDir && outsideRoot(rootDir, dir) ? undefined :
        modFs(ctx).existsSync(pathJoin(dir, PKG_FILE)) ? dir :
        up === dir ? undefined : packageOf(ctx, up))
    }
    return known.get(dir)
  }

  const declared = (ctx: any, dir: string): PackageReads => {
    const known: Map<string, PackageReads> = ctx.meta.aontu.packageReads
    if (!known.has(dir)) {
      const file = pathJoin(dir, PKG_FILE)
      if (null != rootDir && outsideRoot(rootDir, file)) {
        deny(file)
      }
      const { gen, failed } =
        options.mod.eval(modFs(ctx).readFileSync(file, 'utf8'), file, 'lists', ctx.meta.aontu.loaded)
      known.set(dir, failed ? { ...NO_READS, failed } : packageReads(gen?.pkg))
    }
    return known.get(dir) as PackageReads
  }

  // What an include written in a file of dir reads as text and as bytes
  // (ruling 138): a package file's lists, for that package's own files,
  // and the flags, outside any package but the entry's.
  const widening = (ctx: any, dir: string, full: string): PackageReads => {
    const pkg = readsPackages ? packageOf(ctx, dir) : undefined
    if (undefined === pkg) {
      return flags
    }
    const rel = pathRelative(pkg, full)
    const own = '..' !== rel.split(pathSep)[0] && !pathIsAbsolute(rel) ?
      declared(ctx, pkg) : NO_READS
    if (pkg !== packageOf(ctx, ctx.meta.aontu.entryDir)) {
      return own
    }
    const named = [...own.text, ...own.bytes]
    return {
      ...own,
      text: [...own.text, ...flags.text.filter((e) => !named.includes(e))],
      bytes: [...own.bytes, ...flags.bytes.filter((e) => !named.includes(e))],
    }
  }

  // An extension only the lists could name asks for the package file, which failed.
  const needed = (ctx: any, reads: PackageReads, ext: string, from: string): void => {
    if (widens(ext) && undefined !== reads.failed) {
      refusePackageFile(reads.failed, pathJoin(packageOf(ctx, from) as string, PKG_FILE))
    }
  }

  // The gate every leg that RESOLVES A NAME passes through. The aontu:
  // and module legs do not: both state `kind: 'aontu'` because what they
  // serve is Aontu source by construction, not by its spelling.
  const gateExtension = (ctx: any, res: any, full: string, from: string): void => {
    const ext = extKindOf(full)
    const exts = widening(ctx, from, full)
    needed(ctx, exts, ext, from)
    if (widens(ext) && undefined !== exts.refused) {
      refusePackageExt(exts.refused, pathJoin(packageOf(ctx, from) as string, PKG_FILE))
    }
    const format = includeFormat(ext, exts.text, exts.bytes)
    if (undefined === format) {
      refuseExtension(res.path, full)
    }
    res.kind = 'text' === format ? TEXT_KIND : 'bytes' === format ? BYTES_KIND : res.kind
  }

  // A bytes include is read again, raw, through the same filesystem.
  const keepBytes = (ctx: any, res: any): void => {
    if (BYTES_KIND === res.kind) {
      res.bytes = [...Buffer.from((ctx.meta.fs ?? { readFileSync }).readFileSync(res.full))]
    }
  }

  // The user cache: whatever the host named, else the platform rule
  // (`modCacheDir`, ts/src/mod.ts) the tooling writes by.
  const modCache = (opts: any): string | undefined => {
    const named = opts.mod?.cache
    return 'string' === typeof named ? named : modCacheDir()
  }

  // The directory an include is being resolved FROM: the source that
  // holds it, or the entry path when the source is a string. Same base
  // the file leg computes (resolvePathSpec in @tabnas/multisource).
  const dirOf = (p: string): string => pathDirname(pathResolve(p))

  // The module store reader: the host's filesystem when one was
  // injected, so a sandboxed evaluation stays in the filesystem the
  // host gave it.
  const modFs = (ctx: any): any => {
    const hostfs = ctx?.meta?.fs
    return null == hostfs ? { existsSync, readFileSync } : {
      existsSync: (p: string) => {
        try {
          hostfs.statSync(p)
          return true
        }
        catch {
          return false
        }
      },
      readFileSync: (p: string, enc: string) => hostfs.readFileSync(p, enc),
    }
  }

  const readFile = (ctx: any, path: string): string | undefined => {
    try {
      return (ctx.meta.fs ?? { readFileSync }).readFileSync(path).toString()
    }
    catch {
      return undefined
    }
  }

  // The manifest and load sinks ride the parse meta (Lang.parse seeds
  // them, the multisource plugin's child-meta spread carries them to every
  // nested include), so the recorded closure covers the whole include tree.
  const record = (ctx: any, rule: Rule, path: string, cap: string, src?: string) => {
    const manifest = ctx?.meta?.aontu?.manifest
    if (Array.isArray(manifest)) {
      manifest.push({ path, capability: cap, src })
    }
    const loads = ctx?.meta?.aontu?.loads
    if (Array.isArray(loads)) {
      const at = rule.parent.o0
      loads.push({ path, load: { row: at.rI, col: at.cI, url: ctx.meta.multisource?.path ?? '' } })
    }
  }

  return function ModelResolver(
    spec: any,
    popts: any,
    rule: Rule,
    ctx: JsonicContext
  ) {

    // The aontu val rule's ac has already wrapped every raw string node
    // as a StringVal, but an include written as a key, `@"b.aontu": 1`,
    // hands over the pair's map, which names no path and so no site.
    if ('string' !== typeof spec?.peg) {
      const err: any = new Error('source not found: ')
      err.code = 'multisource_not_found'
      throw err
    }
    let path = spec.peg

    // An empty path, `@""`, names nothing: report it not found instead
    // of crashing in the underlying resolvers.
    if ('' === path) {
      return { found: false, path, search: [] }
    }

    if ('none' === capability || emptyRoot) {
      deny(path)
    }

    // The entry, which has no path of its own, resolves from the base.
    const msmeta = (ctx as any)?.meta?.multisource
    const from = null != msmeta?.path ? dirOf(msmeta.path) : pathResolve(options.base ?? '.')

    if ('string' === typeof path && path.startsWith(AONTU_SCHEME)) {
      const model = AONTU_SOURCES[path]
      if (null == model) {
        modelNotFound(path)
      }
      record(ctx, rule, path, 'aontu', model)
      return { found: true, path, full: path, kind: 'aontu', src: model, search: [] }
    }

    const base = null != msmeta?.path ? folderOf(msmeta.path) : options.base
    let res: any = resolvePathSpec(popts, ctx, path, () => base as string)
    const written = res.full as string

    const key = [...sourceCandidates(written), ...sourceCandidates(path)]
      .find((k) => null != memFiles[k])
    if (undefined !== key) {
      res = { ...res, found: true, full: key, kind: extKindOf(key), src: memFiles[key], search: [] }
      // THE EXTENSION DECIDES HERE TOO. A virtual file set is still a
      // file set: its keys carry extensions, and the same rule has to
      // read them, or the mem capability becomes a way to include what
      // the filesystem would refuse.
      gateExtension(ctx, res, res.full, from)
      record(ctx, rule, res.full, 'mem', res.src)
      return res
    }

    const modref = memCapability ? undefined : parseModuleRef(path)
    if (null != modref) {
      // A bare `config.json` routes here now the major has left the
      // name (ADR-111); the message says what was meant.
      const ext = localFileExt(modref.path)
      if (undefined !== ext) {
        const exts = widening(ctx, from, from)
        needed(ctx, exts, ext, from)
        if (undefined !== includeFormat(ext, exts.text, exts.bytes)) {
          refuseLocalFile(modref.path)
        }
      }
      // The withdrawn `.aon` spelling is a file name, never a module.
      if (WITHDRAWN_EXT === ext) {
        refuseExtension(path, modref.path)
      }
      const found = resolveModule(modref, from, modFs(ctx), {
        // The user cache lives outside any confinement root, so it is
        // consulted only when nothing confines this evaluation. A
        // rooted profile reads the projects inside the root and nothing
        // else, which is what `root` means.
        ...(null == rootDir ? { cache: modCache(options) } :
          { root: { outside: (p: string) => outsideRoot(rootDir, p), deny } }),
        eval: options.mod?.eval,
        depth: options.mod?.depth,
        loaded: ctx.meta.aontu.loaded,
        unpinned: true === options.trust?.unpinned,
      })
      record(ctx, rule, found.full, 'mod', found.src)
      return {
        found: true, path, full: found.full,
        kind: 'aontu', src: found.src, search: [],
      }
    }

    if (memCapability) {
      // A miss in the declared virtual set is NOT-FOUND, not denial:
      // the allowed mechanism ran and missed. Denial is reserved for a
      // capability refusing a mechanism outright.
      return res
    }

    // The real filesystem has native paths, and a host's own has POSIX ones.
    const P = readsDisk(ctx.meta.fs) ? { resolve: pathResolve, sep: pathSep } :
      isDriveAbsolute(written) ? pathWin32 : pathPosix
    const search = sourceCandidates(P.resolve(written), P.sep).map((p) => P.resolve(p))
    for (const full of search) {
      const src = readFile(ctx, full)
      if (undefined === src) {
        continue
      }
      res = { ...res, found: true, full, kind: extKindOf(full), src }
      if (null != rootDir && outsideRoot(rootDir, full)) {
        deny(path)
      }
      // After the trust check, not before: a file outside the
      // confinement root is denied whatever it is called, and answering
      // "extension" there would say the file exists.
      gateExtension(ctx, res, full, from)
      keepBytes(ctx, res)
      // The warning window for the staged default flip (G5 phase 6):
      // under 'system', the CLI supplies trustWarn and the entry root,
      // and every resolution escaping that root names the flag a future
      // default will require.
      if (null == rootDir && null != options.trustWarn &&
        null != options.trustWarnRoot &&
        outsideRoot(options.trustWarnRoot, full)) {
        options.trustWarn('escape', full)
      }
      record(ctx, rule, full, 'file', res.src)
      return res
    }

    return { ...res, search }
  }
}


const POSITIONAL_ARG_FUNCS: Record<string, boolean> = {}
for (const name in funcSig) {
  if (2 <= funcSig[name].args.length && 'constraint' !== funcSig[name].out) {
    POSITIONAL_ARG_FUNCS[name] = true
  }
}

for (const name of Object.keys(CMP_FUNCS)) {
  POSITIONAL_ARG_FUNCS[name] = true
}
POSITIONAL_ARG_FUNCS['nom'] = true
// A trial schema may itself be a list, so the count is read by position.
POSITIONAL_ARG_FUNCS['contains'] = true
POSITIONAL_ARG_FUNCS['rest'] = true
POSITIONAL_ARG_FUNCS['translate'] = true


function sigArity(sig: FuncSig): [number, number] {
  let min = 0
  let max = 0
  for (const a of sig.args) {
    if (true === a.rest) {
      min += true === a.opt ? 0 : undefined === a.group ? 1 : a.group.length
      max = -1
    }
    else {
      if (true !== a.opt) {
        min++
      }
      if (-1 !== max) {
        max++
      }
    }
  }
  return [min, max]
}

const funcArity: Record<string, [number, number]> = Object.create(null)
for (const name in funcSig) {
  funcArity[name] = sigArity(funcSig[name])
}


function writtenArgCount(terms: any[]): number {
  return writtenArgs(terms).length
}


// The arguments as written: one comma group is the whole list.
function writtenArgs(terms: any[]): any[] {
  const t: any = terms[0]
  return 1 === terms.length && true !== t?.isVal && Array.isArray(t) ? t : terms
}


const COUNT_WORDS = ['no', 'one', 'two', 'three']

// A built-in's permitted count, in words. Each arm words an interval the
// signature table holds, and the suite refuses a declared one it lacks.
function arityText(lo: number, hi: number): string {
  if (-1 === hi) {
    return COUNT_WORDS[lo] + ' or more arguments'
  }
  if (lo === hi) {
    return 0 === lo ? 'no arguments' :
      'exactly ' + COUNT_WORDS[lo] + (1 === lo ? ' argument' : ' arguments')
  }
  if (0 === lo) {
    return 1 === hi ? 'no arguments or one' : 'at most ' + COUNT_WORDS[hi] + ' arguments'
  }
  if (2 === hi) {
    return 'one argument or two'
  }
  return 1 === lo ? 'one to three arguments' :
    COUNT_WORDS[lo] + ' or ' + COUNT_WORDS[hi] + ' arguments'
}


// What a parse-stage refusal says and where: its first line without
// the renderer's marker, and the file it happened in -- an included
// file's own text when the fault is inside one.
function parseRefusal(e: any, src: string, path: string | undefined,
  tail: string) {
  const first = String(e.message).split('\n')[0]
    .replace(/\x1b\[[0-9;]*m/g, '')
    .replace(/^\[[^\]]*\]:\s*/, '')
  const nested = undefined !== e.includedSrc
  const row = 'number' === typeof e.lineNumber ? e.lineNumber : -1
  const col = 'number' === typeof e.columnNumber ? e.columnNumber : -1
  return {
    // The parser's own code names the kind of syntax error.
    code: e.code,
    msg: first,
    row,
    col,
    url: nested ? e.includedUrl : path,
    src: nested ? e.includedSrc : src,
    // Where the refusal stands in the document parsed.
    at: nested ? e.loadAt : { row, col },
    tail,
  }
}


function opCharHint(src: string): string {
  let q = ''
  for (let i = 0; i < src.length; i++) {
    const c = src[i]
    if ('' !== q) {
      if (c === q && '\\' !== src[i - 1]) {
        q = ''
      }
      continue
    }
    if ('"' === c || '\'' === c || '`' === c) {
      q = c
    }
    else if ('<' === c || '>' === c) {
      return '\nThe > and < characters are not aontu operators: write the ' +
        'bound functions min(x), max(x), above(x), below(x) instead.'
    }
  }
  return ''
}


function rawToVal(n: any): Val {
  if (true === n?.isVal) {
    return n
  }
  if (Array.isArray(n)) {
    const peg: any = n.filter((e: any) => !isSpreadMark(e)).map(rawToVal)
    const spread = markedSpreads(n)
    if (0 < spread.length) {
      peg[SPREAD] = { o: '&', v: spread.map(rawToVal) }
    }
    return new ListVal({ peg })
  }

  if (null == n) {
    return new NullVal({ peg: null })
  }
  const t = typeof n
  if ('string' === t) {
    return new StringVal({ peg: n })
  }
  if ('number' === t) {
    return isIntegerKind(n) ?
      new IntegerVal({ peg: n }) : new NumberVal({ peg: n })
  }
  if ('boolean' === t) {
    return new BooleanVal({ peg: n })
  }
  const peg: Record<string, Val> = keyTable()
  for (const k in n) {
    peg[k] = rawToVal(n[k])
  }
  return new MapVal({ peg })
}


function sitedAt(v: any, url: string | undefined): Val {
  v.site.url = url
  const peg: any = v.peg
  if (true === v.isList || true === v.isMap) {
    Object.values(peg).forEach((c: any) => sitedAt(c, url))
  }
  return v
}


class Lang {
  jsonic: Jsonic
  opts: AontuOptions
  idcount: number | undefined


  constructor(options?: Partial<AontuOptions>) {

    this.opts = Object.assign(DEFAULT_OPTS(), options) as AontuOptions

    const modelResolver = makeModelResolver(this.opts)

    this.jsonic = Jsonic.make()

    if (this.opts.debug) {
      this.jsonic.use(asPlugin(Debug), {
        trace: this.opts.trace
      })
    }

    this.jsonic
      .use(asPlugin(MultiSource), {
        resolver: options?.resolver || modelResolver,
        implictExt: ['aontu'],
        processor: includeProcessors(this.opts.textExt, this.opts.bytesExt)
      })
      .use(AontuJsonic)
  }


  parse(src: string, opts?: Partial<AontuOptions>): Val {
    // An empty path names no file, as in Go.
    const path = (opts?.path ?? this.opts.path) || undefined

    // JSONIC-UPDATE - check meta
    let jm: any = {
      fs: opts?.fs,
      fileName: path,
      multisource: {
        path,
        deps: (opts && opts.deps) || undefined
      },
      // The include-manifest sink (G5, docs/trust.md): the resolver
      // records every resolved include here, and the plugin's
      // child-meta spread carries the same array to nested includes.
      aontu: {
        manifest: (opts as any)?.manifest,
        loads: (opts as any)?.loads,
        exactNumbers: true === (opts?.exactNumbers ?? this.opts.exactNumbers),
        // Where the entry's includes resolve, and the packages, once a parse.
        // A context passed as the options carries its key path there.
        entryDir: 'string' === typeof path ? pathDirname(pathResolve(path)) :
          pathResolve(this.opts.base ?? '.'),
        packageDirs: new Map(),
        packageReads: new Map(),
        loaded: (this.opts as any).mod?.loaded ?? nothingLoaded(),
      },
    }

    if (null != opts?.idcount) {
      this.idcount = opts.idcount
    }

    // Pass through Jsonic debug log value
    if (opts && null != opts.log && Number.isInteger(opts.log)) {
      jm.log = opts.log
    }


    const format = true === this.opts.readByExtension ? operandFormat(path) : undefined
    let val: Val

    try {
      val = undefined === format ? this.jsonic(src, jm) :
        sitedAt(rawToVal(DATA_READERS[format](src, path as string)), path)

      if (Array.isArray(val)) {
        val = bareList(val, [])
      }
      val = rootPaths(val)
    }
    catch (e: any) {
      const versioned = 'version_newer' === e?.code || 'version_form' === e?.code
      const refused = versioned || 'include_denied' === e?.code ||
        'include_extension' === e?.code || 'include_operand' === e?.code ||
        'package_ext' === e?.code ||
        'multisource_not_found' === e?.code || MODULE_REFUSAL_CODES.has(e?.code)
      if (refused || e instanceof JsonicError || 'JsonicError' === e.constructor.name) {
        const why = refused ? e.code : 'syntax'
        const refusal: any = new NilVal({ why, err: e })
        refusal.parse = parseRefusal(e, src, path,
          refused || undefined !== format ? '' : opCharHint(src))
        refusal.site.row = refusal.parse.row
        refusal.site.col = refusal.parse.col
        descErr(refusal, { fs: opts?.fs } as any)
        val = new NilVal({ why: 'parse', err: refusal })
      }
      else {
        throw e
      }
    }

    return val
  }
} /* node:coverage ignore next 6 */

export {
  Lang,
  Site,
  filedPaths,
}
