/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import {
  walk,
  explainOpen,
  ec,
  explainClose,
} from '../utility'


import type {
  Val,
  ValSpec,
} from '../type'

import {
  DONE,
} from '../type'

import { AontuContext, type Reading } from '../ctx'
import { landedName } from '../aliasname'

import { makeNilErr } from '../err'
import { Site } from '../site'
import { RecurseVal, around, declaration, isRelative, leadsAs, leadsBack, markCopied, standingPath, standsNow, throughRider, throughWrap } from './RecurseVal'
import { fixSeals, liftCopy, plainCopy } from './SealVal'
import { rereadTerms, unite } from '../unify'


import {
  top
} from './top'


import { StringVal } from './StringVal'
import { IntegerVal } from './IntegerVal'
import { NumberVal } from './NumberVal'
import { bareDirective, ConjunctVal, holdsRef, unmarkedTemplate } from './ConjunctVal'
import { keepsChecks, keptCheck, trialUnify, WRAPPERS } from './FuncBaseVal'
import { templateKey } from './BagVal'
import { argPlace, freshPeer, lends, readsOwnArm, restTerms } from './PrefVal'
import { VarVal } from './VarVal'
import { AbsentVal } from './AbsentVal'
import { prefInnerPeg } from './PrefVal'
import { FeatureVal } from './FeatureVal'
import { landing, originId, pendingMarkWrapper, repathInstance, spreadId } from './Val'
import { walkVals } from '../walk'
import { integerDigits } from './numkind'
import { BigIntegerVal } from './BigIntegerVal'
import { BigDecimalVal } from './BigDecimalVal'


// A path segment no spelling can produce, used when append meets a Val
// class it has no rule for. A key cannot contain a NUL, so this can never
// match, which turns a silent path-shortening bug into a visible miss.
const UNSPELLABLE_SEGMENT = '\u0000unspellable'

// A longer numeral lexes as a number that does not read back as its key.
const BARE_SEGMENT_RE = /^(?:[A-Za-z_][A-Za-z0-9_]*|[0-9]{1,15})$/
const LITERAL_WORDS = ['_', 'true', 'false', 'null', 'nil']

function sameSteps(a: any[] = [], b: any[] = []): boolean {
  return a.length === b.length &&
    a.every((s: any, i: number) => s === b[i] || (true === s.isVal && s.canon === b[i].canon))
}

function printedSegment(seg: string): string {
  return UNSPELLABLE_SEGMENT === seg ||
    (BARE_SEGMENT_RE.test(seg) && !LITERAL_WORDS.includes(seg)) ?
    seg : JSON.stringify(seg)
}


// A wrapper's value is its argument, as `copy`'s is.
const holder = (v: any): boolean => true === v.isFunc && (WRAPPERS.has(v.funcname()) || true === v.isCopyFunc)


// A copy reads again the arguments of a call it makes again (`made`), and of what waits in it but for a staged call.
// At the top of a path's copy (`false`) a call is the place's own, and reads there.
function rereadKids(v: any, made?: boolean): any {
  const waits = !v.done && (false !== made || holder(v))
  const args = (true === made || true === v.folds || waits) && Array.isArray(v.peg) &&
    (true === v.isFunc || true === v.isOp || null != v.pending)
  return true === v.isMap || true === v.isList || args || true === v.isConjunct ||
    true === v.isDisjunct ? v.peg : true === v.isPref ? v : undefined
}


const beneath = (v: any, made?: boolean): boolean | undefined =>
  false === made && (true === v.isMap || true === v.isList || true === v.isPref) ? undefined : made


function holdsReread(v: any, made?: boolean): boolean {
  const kids = rereadKids(v, made)
  return undefined !== v.reread || (true === v.isPref ? holdsReread(v.peg) :
    Object.keys(kids ?? {}).some((k: string) => holdsReread(kids[k], beneath(v, made))))
}


// A path's copy keeps what its target read, but `key()` and its kind, and what a choice's own arm reads.
function asRead(v: any, arm = false): void {
  if (!(v.reread ?? []).some((t: any) => placed(t))) {
    v.reread = undefined
  }
  if (true === v.isRecurse) {
    v.away = undefined === v.reread
  }
  else if (true === v.isConjunct) {
    v.peg.forEach((t: any) => asRead(t, arm))
  }
  else if (true === v.isDisjunct) {
    v.peg.forEach((t: any) => true === t.fromPlace && asRead(t, true))
  }
  else if (true === v.isPref && (arm || true === v.fromPlace)) {
    asRead(v.peg, true)
  }
}


// Whether a default is still to read a path that names a place around the one that reads it.
function toReturn(v: any, at: string[], from: string[] = v.path): boolean {
  const terms = (t: any): any[] => true === t.isConjunct ? t.peg : [t]
  return terms(v).some((t: any) => true === t.isPref && terms(t.peg).some((p: any) => {
    const to = true === p.isRef ? p.plainRefPath(from) : undefined
    return undefined !== to && around(to, at)
  }))
}


// A default that leads back to a place around the one that copies it leads there wherever it's copied.
function returns(v: any, at: string[]): void {
  for (const t of true === v.isConjunct ? v.peg : [v]) {
    const r = true === t.isPref ? t.peg : undefined
    if (true === r?.isRecurse && around(r.target, at)) {
      r.reread = undefined
      r.was = r.rel ?? r.was
      r.rel = undefined
    }
  }
}


// A value that reads its place by a path, which another place may answer otherwise.
const reads = (v: any): boolean => holdsReread(v) || (!v.done && holdsRef(v, true))


// What a call reads by a path stays as its target reads it in every copy of the call; a member
// the call answers is a copy itself, and takes its paths `back`.
function asData(v: any, back = false): Val {
  if (undefined !== (back ? v.dataRead : v.reread)) {
    [v.reread, v.dataRead] = back ? [v.dataRead, undefined] : [undefined, v.reread]
  }
  const kids = true === v.isPref ? [v.peg] : Object.values(rereadKids(v) ?? {})
  kids.forEach((k: any) => asData(k, back))
  return v
}


const isTyped = (v: any): boolean => true === v?.mark?.type || true === v?.isTypeFunc ||
  (true === v?.isHideFunc && isTyped(v.peg[0]))


// A copy reads each relative path again where it stands (ruling 26), and a call made again (`made`) its arguments.
// A level of a recursion keeps what a path within it, from `root`, read.
function rereadAt(ctx: AontuContext, v: any, path: string[], made?: boolean, root?: string[]): Val {
  const out = (t: any): boolean => t.back || true === t.isRef && !around(root as string[], ([] as any[]).concat(t.plainRefPath(path)))
  const terms: any[] | undefined = undefined === root || undefined !== v.rel || v.reread?.some(out) ?
    v.reread : undefined
  if (undefined !== terms) {
    const again = terms.map((t: Val) => {
      const c: any = t.clone(ctx, { path, dup: true })
      repathInstance(c, path)
      c.reread = undefined
      c.again = true === c.isRef
      c.back = false
      return rereadAt(ctx, c, path, true)
    })
    const out: any = 1 === again.length ? again[0] :
      new ConjunctVal({ peg: again, path } as any, ctx)
    out.dc = 0
    out.fromPlace = v.fromPlace
    return out
  }
  const kids = rereadKids(v, made)
  for (const k of true === v.isPref ? ['peg'] : Object.keys(kids ?? {})) {
    // A list's position is a number in a path, as the parser records it.
    const at = true === v.isMap ? [...path, k] : true === v.isList ? [...path, +k as any] : path
    const kid = rereadAt(ctx, kids[k], at, beneath(v, made), root)
    if (kid !== kids[k]) {
      kids[k] = kid
      v.dc = 0
    }
    else if (true !== kid.done && true === v.done) {
      v.dc = 0
    }
  }
  return v
}


// A staged call's copy shares its arguments with the call it copies, an operation its operands, and a preference
// and a member a map expects their value, so each takes its own before the copy changes.
function ownArgs(ctx: AontuContext, v: Val): Val {
  return walk(v, (_key: string | number | undefined, val: any) => {
    if (null != val.spread?.cj) {
      val.spread.cj = ownArgs(ctx, val.spread.cj)
    }
    if (true === val.isPref && true === val.peg?.isVal) {
      const pref: any = val.clone(ctx, { path: [...val.path] })
      pref.peg = ownArgs(ctx, val.peg.clone(ctx, { path: [...val.peg.path] }))
      return pref
    }
    if (true === val.isExpect) {
      return val.clone(ctx, { path: [...val.path], peg: ownArgs(ctx, val.peg.clone(ctx, { path: [...val.peg.path] })) })
    }
    const waits = null != val.pending
    if ((true !== val.isFunc && true !== val.isOp && !waits) || !Array.isArray(val.peg)) {
      return val
    }
    const out: any = val.clone(ctx, { path: [...val.path] })
    out.path = [...val.path]
    // A fold's argument reads where the fold stands (ruling 26).
    out.peg = val.peg.map((a: Val) =>
      a.clone(ctx, { path: [...(true === val.folds ? val.path : a.path)] }))
    if (waits) {
      out.pending = { atom: val.pending.atom, args: out.peg }
    }
    return out
  })
}


// A value's own checks: its terms', and those a choice met, which stand in each arm where an arm's stand in one alone.
function ownChecks(v: any): any[] {
  if (true === v.isPref) {
    v.superpeg = v.superpeg.clone(undefined, { path: v.superpeg.path })
    return [...ownChecks(v.peg), ...ownChecks(v.superpeg)]
  }
  if (true === v.isDisjunct) {
    const arms: any[][] = v.peg.map(ownChecks)
    return arms.flat().filter((check) => arms.every((arm) => arm.some((other) => sameSite(check.site, other.site))))
  }
  const held = true === v.isConjunct || holder(v) ? v.peg : true === v.isExpect ? [v.peg] : undefined
  return undefined !== held ? held.flatMap(ownChecks) : true === v.isConstraint && null != v.pending ? [v] : []
}

const sameSite = (a: any, b: any): boolean => a.row === b.row && a.col === b.col && a.url === b.url


// A path's copy holds the checks of its target, which read where the target stands (ruling 104).
function readFrom(ctx: AontuContext, v: any, target: string[]): void {
  for (const check of ownChecks(v)) {
    check.peg = check.pending.args.map((arg: Val) => arg.clone(ctx, { dup: true }))
    check.pending = { atom: check.pending.atom, args: check.peg }
    check.peg.forEach((arg: Val) => walkVals(arg, (t: any) => {
      const to = true === t.isRef && !t.absolute ?
        t.plainRefPath([...target, ...t.path.slice(check.path.length)]) : undefined
      // What the check reads in the value it is asked of, the copy has too.
      if (undefined !== to && target.some((seg, i) => seg !== to[i])) {
        t.fromTop(to)
      }
      return true
    }, new Set()))
  }
}


const waitingWrap = (t: any): boolean => t !== throughWrap(t)
const readsAsBag = (t: any): boolean => true === throughWrap(t)?.isMap || true === throughWrap(t)?.isList


// A call, an operation or a check still to be made, or a path a meet holds: what a place computes its value by.
// A copy makes a default again, and a call that reads where it stands, `key()` and its kind, at any depth.
function pendingCall(v: any): boolean {
  if (true === v.isConjunct && Array.isArray(v.peg)) {
    return v.peg.some((t: any) => (true === t.isRef && undefined === t.aliasKey) || pendingCall(t))
  }
  if (true === v.isDisjunct) {
    return v.peg.some((t: any) => true === t.fromPlace && pendingCall(prefInnerPeg(t)))
  }
  if (true === v.isConstraint) {
    return null != v.pending ? 'data' !== v.kept : true === v.overKind
  }
  if (!v.done && holder(v) && null != v.peg[0]) {
    return true === v.peg[0].isRef || (!keepsChecks(v) && pendingCall(v.peg[0]))
  }
  return (true === v.isFunc || true === v.isOp) && !v.done && true !== v.isPrefFunc && !placed(v)
}


const stuck = (v: any): boolean => true === v.isConjunct ?
  v.peg.every((t: any) => !pendingMarkWrapper(t) || stuck(t)) : true === v.stuck || keepsChecks(v)


function callToCome(v: any): boolean {
  return true === v?.isConjunct ? v.peg.some((t: any) => callToCome(t)) :
    (true === v?.isFunc || true === v?.isOp) && !v.done
}


function placed(v: any): boolean {
  if (true !== v?.isVal || true === v.isRef) {
    return false
  }
  if (true === v.isKeyFunc || true === v.isPathFunc || true === v.isMoveFunc ||
    true === v.isSuperFunc || (true === v.isFunc && 'relate' === v.funcname())) {
    return true
  }
  const peg: any = v.peg
  const kids: any[] = true === peg?.isVal ? [peg] :
    null != peg && 'object' === typeof peg ? Object.values(peg) : []
  return kids.some((k: any) => placed(k)) || placed(v.spread?.cj)
}


// The same, or a bare `close()` or `open()`, or a type, which seals its copies.
function byPlace(v: Val): boolean {
  let found = placed(v)
  walkVals(v, (t: any) => !(found = found || true === t.isTypeFunc || bareDirective(t)), new Set())
  return found
}


// The map or list a term holds, under a rider, a seal, a hide() or a type().
function bagIn(t: any): any {
  const v: any = throughWrap(t)
  const held = true === v?.isHideFunc || true === v?.isTypeFunc ? v.peg?.[0] : v
  return true === held?.isMap || true === held?.isList ? held : undefined
}


// The child a term of the walk can supply for one path segment, if any:
// a map's or a list's own member, or a PENDING type()/hide()'s argument's,
// as the wrapper only marks and its argument is what the path names.
function markedChild(v: any, part: any): Val | undefined {
  const bag = bagIn(v)
  return undefined === bag ? undefined : member(bag, part)
}


// What a meet's terms hold of a member, met as the place will meet it where each is known and settled.
function termsHold(ctx: AontuContext, terms: Val[], kids: Val[], part: any): Val {
  if (1 === kids.length) {
    return kids[0]
  }
  const known = (t: Val): boolean => keptCheck(t) || (undefined !== bagIn(t) &&
    (null == bagIn(t).spread.cj || undefined !== (markedChild(t, part) as any)?._spr))
  // A path in what is met here leads back to it: the terms as they stand are what it reads.
  const tctx = ctx.finding([terms, part])
  let met: Val | undefined = undefined !== tctx && terms.every(known) && kids.every((k: any) => k.done) ? kids[0] : undefined
  for (const kid of kids.slice(1)) {
    met = undefined === met ? met : trialUnify(tctx as AontuContext, met.clone(ctx), kid.clone(ctx))
  }
  return met ?? new ConjunctVal({ peg: kids, path: kids[0].path } as any, ctx)
}


function childAt(v: any, parts: string[]): any {
  return parts.reduce((at, part) => undefined === at ? undefined : markedChild(at, part), v)
}


// Every member a template reaches shares it, so it meets another as a copy.
function templateCopy(cj: Val, ctx: AontuContext): Val {
  const t = unmarkedTemplate(cj, ctx)
  return t.clone(ctx, { path: t.path })
}


// Whether a path leads out of a template, its own or one in what it names, and so is read from each member's place.
function leadsOut(tmpl: Val | undefined, root: Val, named: Set<any>, depth = 0): boolean {
  let out = false
  walkVals(tmpl, (t: any): boolean => {
    if (out) {
      return false
    }
    if (true === t.isRef && t.absolute) {
      const to = t.plainRefPath()
      const at = undefined === to ? undefined : childAt(root, to)
      out = undefined === at || (!named.has(at) && leadsOut(at, root, named.add(at)))
    }
    else if (true === t.isRef) {
      let level = depth - 1
      out = 0 > level || t.peg.some((step: any) => 0 > (level += '.' === step ? -1 : 1))
    }
    else if (true === t.isBag) {
      out = leadsOut(t.spread.cj, root, named) ||
        Object.values(t.peg as Val[]).some((kid) => leadsOut(kid, root, named, depth + 1))
      return false
    }
    return !out
  }, new Set())
  return out
}


// A default's parent type holds any for a call, which a close() around it seals.
function lentAny(t: any): boolean {
  return true === t?.isCloseFunc && true === t.lent && true === t.peg[0].isTop
}


// A template still to be read that meets itself sealed: the sealed one, for met as two every level below meets both.
function oneTemplate(a: any, b: any, ctx: AontuContext): Val | undefined {
  if (lentAny(a) || lentAny(b)) {
    return lentAny(a) ? b : a
  }
  const lent: any = [a, b].find((t) => true === t.isCloseFunc && true === t.lent)
  if (undefined === lent || originId(a) !== originId(b) || [a, b].some((t) => true === t.isMap || true === t.isList)) {
    return undefined
  }
  spreadId(lent)
  return lent.clone(ctx, { path: lent.path })
}


// Templates meet as one, but where a path leads out of either: there both stand, and each member reads them.
function meetTemplates(a: Val, b: Val, ctx: AontuContext, why: string): Val {
  const one = oneTemplate(a, b, ctx)
  if (undefined !== one) {
    return one
  }
  const [own, met]: any[] = [templateCopy(a, ctx), templateCopy(b, ctx)]
  if (![own, met].some((t) => leadsOut(t, ctx.root as Val, new Set()))) {
    // However late they meet, each member makes a template's calls.
    const tctx = ctx.setAside(true)
    tctx.settle = tctx.still = false
    return unite(tctx, own, met, why)
  }
  const terms = (t: any): Val[] => true === t.isConjunct ? t.peg : [t]
  const known = new Set(terms(own).map((t) => templateKey(t)))
  const more = terms(met).filter((t: Val) => !known.has(templateKey(t)))
  return 0 === more.length ? a : a.place(new ConjunctVal({ peg: [...terms(own), ...more], path: a.path }, ctx))
}


// A declaration is no member, so no other term answers for a name.
function below([term, parts]: [Val, string[]]): Val | undefined {
  return parts.reduce((v: any, part) => undefined === v || true === v.aliasKeys?.includes(part) ? undefined :
    markedChild(v, part), term)
}


type HeldArm = [Val, Val | undefined, boolean]

// What answers for the members a held arm (Decls.armChosen) lacks: its peer and the other terms of the meets around it.
function besideArm(ctx: AontuContext, [, peer, own]: HeldArm, refpath: string[], at: number): [Val, string[]][] {
  const beside: [Val, string[]][] = undefined === peer ? [] : [[peer, refpath.slice(at)]]
  return own ? beside : beside.concat(restTerms(ctx, refpath))
}


function heldAt(ctx: AontuContext, refpath: string[], pI: number): HeldArm | undefined {
  const held = ctx._armAt?.get(refpath.slice(0, pI).join('\u0000'))
  return undefined === held || undefined === markedChild(held[0], refpath[pI]) &&
    !besideArm(ctx, held, refpath.slice(0, pI + 1), pI).some((r) => undefined !== below(r)) ? undefined : held
}


// A held arm answers from its own level, however the levels above it stand.
function heldFrom(ctx: AontuContext, refpath: string[], pI: number): number {
  for (let hI = refpath.length - 1; undefined !== ctx._armAt && pI < hI; hI--) {
    if (undefined !== heldAt(ctx, refpath, hI)) {
      return hI
    }
  }
  return pI
}


// A path written in a call's argument reads what the call holds, not the place around it.
function callHolds(ctx: AontuContext, refpath: string[]): boolean {
  const at = heldFrom(ctx, refpath, 0)
  return ctx._callAt === refpath.slice(0, at).join('\u0000') && undefined !== heldAt(ctx, refpath, at)
}


// Met with what they have; one a later meet could still narrow waits (null). A path read while they meet
// takes only what is done there, as it can lead back here, and one that does waits.
function heldMet(ctx: AontuContext, mine: Val, held: HeldArm, refpath: string[], at: number): Val | null {
  let met = mine
  let waits = true !== ctx.settle
  const around = ctx._meetsHeld ?? []
  const here = refpath.join('\u0000')
  if (around.includes(here)) {
    return null
  }
  const mctx = Object.create(ctx)
  mctx._meetsHeld = [...around, here]
  for (const beside of besideArm(ctx, held, refpath, at)) {
    const theirs = below(beside)
    waits ||= undefined === theirs ? lends(...beside) : !theirs.done
    if (undefined !== theirs && true !== (met as any).isScalar && met.done &&
      (theirs.done || 0 === around.length)) {
      met = trialUnify(mctx, met.clone(ctx, { path: met.path }), freshPeer(ctx, theirs)) ?? met
    }
  }
  return held[2] || true === (met as any).isScalar || !waits ? met : null
}


const CANONICAL_LIST_INDEX = /^(0|[1-9][0-9]*)$/

// Whether a template may still give a member something at the rest of a path, so that the path waits
// until the two have met. What the member holds there is read at once in the path's own place, or as a scalar.
function gives(t: any, rest: string[], root?: any): boolean {
  const [step, ...below] = rest
  if (true === t.isTop || undefined === step) {
    return true !== t.isTop
  }
  if (true === t.isMap || true === t.isList) {
    const at = member(t, step) ?? t.spread.cj
    return undefined !== at && gives(at, below, root)
  }
  if (true === t.isConjunct || true === t.isDisjunct) {
    return t.peg.some((a: any) => gives(a, rest, root))
  }
  if (true === t.isPref) {
    return gives(t.peg, rest, root)
  }
  const to = undefined !== root && true === t.isRef ? t.plainRefPath() : undefined
  const at = undefined === to ? undefined : childAt(root, to)
  return undefined !== at ? gives(at, rest) :
    true !== t.isScalar && true !== t.isScalarKind && true !== t.isContainerKind
}


function member(v: any, part: any): any {
  if (true === v.isList && !CANONICAL_LIST_INDEX.test(String(part))) {
    return undefined
  }
  return v.peg[part]
}


// A path of a template's file in a name a landing hoisted: it reads where the name's use stands.
function memberShort(v: any): boolean {
  return v instanceof RefVal && undefined !== v.froot && v.froot.includes('&') && landedName(v.path)
}


// A link's template reads where it lands, at the link's target, a rooted path below its root and a
// relative one inside it (ruling 50); one that climbs past the template reads where the link is written.
function landPaths(tmpl: Val, base: string[]): void {
  walkVals(tmpl, (t: any) => {
    if (true === t.isRef && (t.absolute || undefined !== t.froot)) {
      t.lands = t.lands || t !== tmpl
    }
    else if (true === t.isRef) {
      let climbs = 0
      while ('.' === t.peg[climbs]) {
        climbs++
      }
      t.lands = t.lands || climbs < t.path.length - base.length
    }
    return true
  }, new Set())
}


// Whether a template waits for nothing but the paths it reads where it lands.
function landsOnly(tmpl: Val): boolean {
  let lands = false
  let other = false
  walkVals(tmpl, (t: any) => {
    lands = lands || (true === t.isRef && t.lands)
    other = other || (true === t.isRef && !t.lands) ||
      (true === t.isFunc && 0 === t.peg.length && !t.done)
    return !other
  }, new Set())
  return lands && !other
}


// The template as it lands: each such path read at the target.
function landedAt(ctx: AontuContext, tmpl: Val, to: string[]): Val {
  const out = tmpl.clone(ctx, { dup: true })
  if (landsOnly(tmpl)) {
    repathInstance(out, to)
  }
  walkVals(out, (t: any) => {
    t.lands = false
    return true
  }, new Set())
  return out
}


import { ALIAS_NAME_RE, aliasBareName } from '../aliasname'
import { unionVia } from '../rider'
import { undeclared } from './IdentFuncVal'


// A copy of a reading, its calls' arguments standing where they do.
function placedCopy(v: Val, ctx: AontuContext): Val {
  const out = v.clone(ctx, { dup: true, path: v.path })
  repathInstance(out, out.path)
  return out
}


// A reading begun, whose meet with top is still to be made in `rctx`, or what it found without one.
type Begun = { found?: Val, rctx?: any, mine?: Reading, again?: boolean, from?: number }


const recorded = (ctx: AontuContext, errs: any[]): void =>
  errs.filter((e) => !ctx.err.includes(e)).forEach((e) => ctx.err.push(e))


class RefVal extends FeatureVal {
  isRef = true
  isGenable = true
  cjo = 32500

  absolute: boolean = false

  // The value an alias reference canons as, attached by expandAliases
  // after unification (see `canon` below). Not a ValSpec field: it is
  // a rendering of the settled tree, never a parse-time property.
  expansion: Val | undefined = undefined

  rxc: number = 0

  // A relative path in a link's template, which reads where the template lands (ruling 50).
  lands: boolean = false
  // The place of the call a path waits for.
  waits: string | undefined = undefined
  leads: RefVal | undefined = undefined
  template: boolean = false
  prefix: boolean = false
  copyFound: boolean = false

  // `$."%a"` written quoted is a key, not an alias, and prints quoted so it reads back.
  quoted: boolean = false

  // `$$`: the global root, wherever the path is written.
  global: boolean = false

  // A `$` path from a file included below the top: where the file landed, `&` where a template's member stands.
  froot: string[] | undefined = undefined
  fdepth: number = 0

  // A relative path an emit's body writes as a spread, which the binding leaves to the node (ruling 146).
  unbound: boolean = false

  // The path as written that this is a copy of.
  written: number = this.id

  // Whether, when last read, it led back to where it's written.
  back?: boolean

  // Whether that way leads through another relative path.
  across?: boolean

  constructor(
    spec: {
      peg: any[],
      absolute?: boolean,
      prefix?: boolean
    },
    ctx?: AontuContext
  ) {
    super(spec, ctx)
    this.peg = []

    // The field initialiser (absolute = false) has just run, so only
    // the spec can carry absoluteness in (RefVal.clone re-passes it).
    this.absolute = true === spec.absolute

    this.prefix = true === spec.prefix

    for (let pI = 0; pI < spec.peg.length; pI++) {
      this.append(spec.peg[pI])
    }

  }


  append(part: any) {
    let partval


    if ('string' === typeof part) {
      partval = part
      this.peg.push(partval)
    }

    else if (part instanceof StringVal) {
      partval = part.peg
      this.peg.push(partval)
    }

    else if (part instanceof IntegerVal) {
      partval = part.src
      this.peg.push(partval)
    }

    else if (part instanceof NumberVal) {
      let partvals: string[] = part.src.split('.')
      this.peg.push(...partvals)
    }

    else if (part instanceof BigIntegerVal || part instanceof BigDecimalVal) {
      this.peg.push(...part.src.split('.'))
    }

    else if (part instanceof VarVal) {
      partval = part
      this.peg.push(partval)
    }

    else if (part instanceof RefVal) {
      if (part.absolute) {
        this.absolute = true
        this.global = this.global || part.global
      }

      if (this.prefix) {
        if (part.prefix) {
          this.peg.push('.')
        }
      }
      else {
        if (part.prefix) {
          if (0 === this.peg.length) {
            this.prefix = true
          }

          else if (0 < this.peg.length) {
            this.peg.push('.')
          }
        }
      }

      this.peg.push(...part.peg)
    }

    else if (true === part?.isScalarKind || true === part?.isContainerKind ||
      true === part?.isTop ||
      (true === part?.isConstraintKind && null == part.held)) {
      this.peg.push(part.canon)
    }

    else {
      this.peg.push(UNSPELLABLE_SEGMENT)
    }
  }


  unify(peer: Val, ctx: AontuContext): Val {
    peer = peer ?? top()

    const te = ctx.explain && explainOpen(ctx, ctx.explain, 'Ref', this, peer)
    let out: Val = this

    if (this.id !== peer.id) {

      // The meet is made here, not where a reading begins or ends: a recursion takes this frame at every level.
      const begun = this.lands ? undefined : this.begin(ctx, te)

      // `?? this` makes resolved non-nullish, so an unresolved reference
      // takes the RefVal arm below rather than a separate null arm.
      const resolved = (undefined === begun?.rctx ? begun?.found :
        this.end(ctx, begun, unite(begun.rctx, begun.found as Val, top(), 'ref'))) ?? this

      // A path a copy reads again resolves here; any other reference found waits for its own place.
      if (resolved instanceof RefVal && (resolved === this || true !== (resolved as any).again)) {
        if (peer.isTop) {
          out = this
        }
        else if (peer.isNil) {
          out = makeNilErr(ctx, 'ref[' + this.peg + ']', this, peer)
        }

        else if (this.samePath(peer)) {
          // Beside the path itself, a copy() of it opens nothing.
          out = this.copyFound ? peer : this
        }

        else {
          this.dc = DONE === this.dc ? DONE : this.dc + 1
          out = new ConjunctVal({ peg: [this, peer] }, ctx)
        }
      }
      else {
        const rctx = undefined === ctx._callAt ? ctx : Object.assign(Object.create(ctx), { _callAt: undefined })
        out = peer.isTop ? resolved : unite(te ? rctx.clone({ explain: ec(te, 'MET') }) : rctx, resolved, peer, 'ref')
        if (!this.absolute && !out.isNil) {
          const kept: any = peer.isTop || true === out.isConjunct ? out :
            out.clone(ctx, { path: out.path })
          kept.reread = [this, ...rereadTerms(peer)]
          out = kept
        }
      }

      out.dc = DONE === out.dc ? DONE : this.dc + 1
    }


    explainClose(te, out)
    return out
  }


  private readingKey(ctx: AontuContext): string {
    return [this.written, this.mark.type, this.mark.hide, this.mark._hide_found, this.copyFound, this.rxc,
      this.template, ctx.path.length, ...ctx.path, ...this.path].join('\u0000')
  }


  // What it names, met with top where it stands. The copies of a written path share that: what a second reading at a
  // place makes is kept for the pass, and one met inside its own reading leads back with no key between: a cycle, both.
  private begin(ctx: AontuContext, te: any): Begun {
    const key = this.readingKey(ctx)
    const here = ctx.taken.get(key) ?? []
    const open = here.find((r) => undefined === r.met && r.root === ctx.root)
    if (undefined !== open) {
      // Each maybe() asked since is led back to, too.
      Array.from(ctx._asking.keys()).slice(open.asked).forEach((at) => ctx.asksBack(at))
      open.back = makeNilErr(ctx, 'path_cycle', this)
      return { found: open.back }
    }
    const was = here.find((r) => ctx.metAgain(r.met))
    if (undefined !== was?.val) {
      recorded(ctx, was.errs as any[])
      this.waits = this.leads = undefined
      return { found: was.val.isNil ? was.val : placedCopy(was.val, ctx) }
    }

    const from = ctx._read.length
    const found: any = this.find(ctx)
    if (null == found || (found instanceof RefVal && true !== (found as any).again)) {
      return { found }
    }
    // A NAME IS WHERE THE VALUE ENTERED THIS PATH; find() answers a clone, so the use travels with it.
    const aname = this.aliasName
    if (undefined !== aname) {
      found.site.via = {
        row: this.site.row, col: this.site.col,
        url: this.site.url, src: this.site.src, name: aname,
      }
    }
    // One to be asked again is asked once a pass.
    if (found.done || undefined !== found.reask) {
      return { found: found.done ? unite(ctx, found, top(), 'ref') : found }
    }
    const mine: Reading = was ?? { root: ctx.root, asked: 0 }
    mine.met = mine.back = undefined
    mine.asked = ctx._asking.size
    ctx.taken.set(key, undefined === was ? here.concat(mine) : here)
    const err: any[] = []
    const rctx: any = Object.assign(Object.create(te ? ctx.clone({ explain: ec(te, 'RES') }) : ctx),
      { _callAt: undefined, err, _around: ctx.around(err) })
    return { found, rctx, mine, again: undefined !== was, from }
  }


  private end(ctx: AontuContext, begun: Begun, read: Val): Val {
    const [mine, err] = [begun.mine as Reading, begun.rctx.err]
    const out: Val = err.find((e: any) => e === mine.back) ?? read
    recorded(ctx, err)
    if (begun.again) {
      Object.assign(mine, { val: out.isNil ? out : placedCopy(out, ctx), errs: err })
    }
    mine.met = ctx.metSince(begun.from as number)
    return out
  }


  // A path waits for a call, but one of those being `made`, with the paths it leads through.
  stalled(made: string[] = []): boolean {
    const seen = new Set<RefVal>()
    for (let at: RefVal | undefined = this; undefined !== at && !seen.has(at); at = at.leads) {
      if (undefined !== at.waits) {
        return !made.includes(at.waits)
      }
      seen.add(at)
    }
    return false
  }


  find(ctx: AontuContext, snap?: boolean) {
    let out: Val | undefined = undefined
    this.waits = undefined
    this.leads = undefined
    if (memberShort(this) || (ctx.tmpl && !this.absolute)) {
      return undefined
    }

    // Check if self.path starts with the peg of a path from a root (cycle detection).
    // Element-by-element comparison avoids string join+startsWith allocations.
    const spelled: any[] = undefined === this.froot ? this.peg : [...this.scope(), ...this.peg]
    const pegged: any[] = standsNow(ctx.root, spelled, this.counts(0))
    let isprefixpath = (this.absolute || undefined !== this.froot) && pegged.length <= this.path.length &&
      !(this.absolute && undefined !== ctx._callAt && callHolds(ctx, pegged))
    if (isprefixpath) {
      for (let i = 0; i < pegged.length; i++) {
        if (pegged[i] !== this.path[i] && String(pegged[i]) !== String(this.path[i])) {
          isprefixpath = false
          break
        }
      }
    }
    // Degenerate case: peg is all empty strings (e.g. path("")) and path is empty.
    if (!isprefixpath && this.peg.length > 0 && this.path.length === 0) {
      let allEmpty = true
      for (let i = 0; i < this.peg.length; i++) {
        if ('' !== this.peg[i]) { allEmpty = false; break }
      }
      isprefixpath = allEmpty
    }

    let refpath: string[] = []
    let pI = 0

    if (isprefixpath) {
      ctx.readsAt(pegged)
      let degenerate = 0 === this.path.length
      let target: string[] = []
      for (let i = 0; i < spelled.length && !degenerate; i++) {
        if ('string' !== typeof spelled[i] || '' === spelled[i]) {
          degenerate = true
          break
        }
        target.push(spelled[i] as string)
      }
      if (degenerate) {
        out = makeNilErr(ctx, 'path_cycle', this)
      }
      else {
        out = this.residual(target, 0, ctx)
      }
    }
    else {

      let parts: string[] = []

      for (let pI = 0; pI < this.peg.length; pI++) {
        let part = this.peg[pI]
        if (UNSPELLABLE_SEGMENT === part) {
          return makeNilErr(ctx, 'no_path', this)
        }
        if (part instanceof VarVal) {
          {
            part = (part as VarVal).unify(top(), ctx)
            if (part.isNil) {
              return part as Val
            }
            else if (true !== part.isScalar || true === part.isNull) {
              return makeNilErr(ctx, 'no_path', this)
            }
            else {
              parts.push(part.isInteger ?
                integerDigits(part.peg as number) : '' + part.peg)
            }
          }
        }
        else {
          parts.push(part)
        }
      }

      const scope = this.scope()
      refpath = scope.concat(parts)

      // A PARENT STEP OFF THE TOP names nothing, and underflows; so does one out of a file's root.
      const floor = undefined === this.froot ? 0 : scope.length
      let offtop = false
      let own = scope.length
      const reduced: string[] = []
      for (const part of refpath) {
        if ('.' === part) {
          if (floor >= reduced.length) {
            offtop = true
            break
          }
          reduced.length = reduced.length - 1
          own = Math.min(own, reduced.length)
          continue
        }
        reduced.push(part)
      }
      const there = offtop ? reduced : standingPath(ctx.root, reduced, this.counts(own))
      if (undefined === there) {
        const absent = new AbsentVal({}, ctx)
        absent.site = new Site(this.site)
        absent.path = [...this.path]
        return absent
      }
      refpath = there

      ctx.readsAt(refpath)
      let node: any = ctx.root

      let nopath = offtop
      let held: [HeldArm, number] | undefined
      let back: boolean | undefined

      if (!offtop && null != node) {
        pI = heldFrom(ctx, refpath, pI)
        for (; pI < refpath.length; pI++) {
          let part = refpath[pI]

          const arm = heldAt(ctx, refpath, pI)
          if (undefined !== arm) {
            node = arm[0]
            held = [arm, pI]
          }
          node = throughWrap(node)
          const marked = (node as any).isHideFunc || (node as any).isTypeFunc ? (node as any).peg?.[0] : undefined
          if (true === marked?.isMap || true === marked?.isList) {
            node = marked
          }

          if (node.isMap || node.isList) {
            const kid = member(node, part)
            const below = refpath.slice(pI + 1)
            const there = childAt(kid ?? undefined, below)
            if (null != kid && !held && !node.done && null != node.spread.cj && undefined === kid._spr &&
              true !== ctx.still && true !== node.aliasKeys?.includes(part) && true !== there?.isScalar &&
              !(null != there && refpath.join('\u0000') === this.path.join('\u0000')) &&
              gives(unmarkedTemplate(node.spread.cj, ctx), below, ctx.root)) {
              break
            }
            node = kid
          }
          else if (true === (node as any).isConjunct && undefined !== this.aliasKey
            && Array.isArray((node as any).peg) && !pendingMarkWrapper(node)) {
            const decl = declaration(node, part)
            if (undefined === decl) {
              break
            }
            node = decl
          }
          else if (true === (node as any).isConjunct
            && Array.isArray((node as any).peg)
            && pendingMarkWrapper(node)) {
            const kids: Val[] = []
            for (const term of (node as any).peg) {
              const kid = markedChild(term, part)
              if (undefined !== kid && null !== kid) {
                kids.push(kid)
              }
            }
            // No term has it YET. Not a miss: the conjunct is still
            // folding, and the member may arrive with the fold.
            if (0 === kids.length) {
              break
            }
            node = termsHold(ctx, (node as any).peg, kids, part)
          }
          // A meet can't fold while its rider, its seal or a check of its own waits on this very member: each term answers.
          else if (true === (node as any).isConjunct && Array.isArray((node as any).peg) &&
            (node as any).peg.some((t: Val) => waitingWrap(t) || keptCheck(t))) {
            const kids: Val[] = (node as any).peg.map((t: Val) => markedChild(t, part))
              .filter((k: Val | undefined) => null != k)
            if (0 === kids.length || !(node as any).peg.every((t: Val) => readsAsBag(t) || keptCheck(t))) {
              break
            }
            node = termsHold(ctx, (node as any).peg, kids, part)
          }
          // A choice inside a held arm is read before the arm: wait for it.
          else if (node.done && !(undefined !== held && (true === (node as any).isDisjunct ||
            true === (node as any).isPref))) {
            node = undefined
          }
          else {
            break;
          }

          if (null == node && undefined !== held) {
            node = besideArm(ctx, held[0], refpath.slice(0, pI + 1), held[1]).map(below).find((kid) => undefined !== kid)
          }
          if (null == node) {
            nopath = undefined === held || held[0][2]
            break
          }

        }
        if (undefined !== held && !nopath && pI === refpath.length) {
          node = heldMet(ctx, node, held[0], refpath, held[1])
        }
      }

      const fixroot: any = ctx._fixroot ?? (undefined === this.aliasKey ? undefined : ctx._names)
      if (!offtop && null != fixroot
        && (nopath || this.absolute && pI !== refpath.length)) {
        const stopped: [boolean, number, string[]] = [nopath, pI, refpath]
        nopath = false
        pI = 0
        refpath = standsNow(fixroot, reduced, this.counts(own))
        let fnode: any = fixroot
        for (; pI < refpath.length; pI++) {
          const part = refpath[pI]
          fnode = throughRider(fnode)
          if (true === fnode.isMap || true === fnode.isList) {
            fnode = member(fnode, part)
          }
          else if (true === fnode.isConjunct && undefined !== this.aliasKey) {
            fnode = declaration(fnode, part)
          }
          else {
            break
          }
          if (null == fnode) {
            break
          }
        }
        if (null != fnode && pI === refpath.length) {
          node = fnode
        }
        else {
          [nopath, pI, refpath] = stopped
        }
      }

      if (nopath || (pI !== refpath.length && true === (node as any)?.asksOnly?.(ctx, this))) {
        out = makeNilErr(ctx, 'no_path', this)
      }
      else if (pI === refpath.length) {
        out = node
        const target = isRelative(this) ? reduced : spelled

        if (undefined !== ctx.reads && null != node) {
          // The root's own address is `$`, as the coverage walk spells
          // it: a dot with nothing after it would match no path there.
          // An alias is addressed by the NAME its source spells.
          const aname = this.aliasName
          const addr = undefined === aname ?
            '$' + refpath.map((seg: string) => '.' + seg).join('') :
            '$.' + aname
          // AN ALIAS IS NOT A PATH. `%wire` names a value the document
          // holds unevaluated and the tree never carries, so it is an
          // address a rule can be reported AT and never a path coverage
          // could call dead: it is stamped, and it is not in the set
          // the model is measured against.
          if (!refpath[0]?.startsWith('%')) {
            ctx.reads.add(addr)
          }
          if (null == (node as any).origin) {
            ; (node as any).origin = addr
          }
        }

        if (null != out && ((out as any).isRef || (out as any).isFunc) &&
          this.detectRefCycle(ctx)) {
          out = makeNilErr(ctx, 'path_cycle', this)
        }
        else if (null != out && !snap && true === (ctx as any).argsnap &&
          (!out.done || (!this.mark._hide_found && pendingMarkWrapper(out)))) {
          out = undefined
        }
        // A check's own member that names the one it is met with copies it, and a path back in the copy is the recursion.
        else if (null != out && !snap && refpath.join('\u0000') !== this.path.join('\u0000') &&
          (true === (back = leadsBack(ctx, this, out, target)) ||
            (undefined === back && (undefined !== this.aliasKey || !pendingCall(out))))) {
          const typed = isTyped(out)
          out = this.residual([...target], own, ctx, undefined === back)
          // A type() closes its members at every depth, but no arm of a choice.
          const arm = true === ctx._armAt?.has(this.path.join('\u0000'))
          ; (out as any).seals = (true === this.across || isRelative(this) && !arm) && !this.copyFound && typed
        }
        // A hide() or type() still to settle is waited for, unless it reached back here above, or it never will.
        else if (null != out && !snap && !this.mark._hide_found && true !== ctx.still &&
          pendingMarkWrapper(out) && !stuck(out)) {
          this.waits = JSON.stringify(refpath)
          out = undefined
        }
        // A path reads the value a place computes where the place stands (ruling 104), so it waits for it.
        else if (null != out && !snap && undefined === this.aliasKey &&
          (pendingCall(out) || true !== ctx.still && (readsOwnArm(out) || toReturn(out, this.path)))) {
          this.waits = JSON.stringify(refpath)
          out = undefined
        }
        // Types and hidden values are cloned and made concrete
        else if (null != out) { //  && (out.mark.type || out.mark.hide)) {
          this.leads = out instanceof RefVal ? out : undefined

          if (this.mark.type || this.mark.hide) {
            out.mark.type = this.mark.type
            out.mark.hide = this.mark.hide

          }

          if (this.mark._hide_found) {
            out.mark.hide = true
          }


          const lifted = true !== (ctx as any).argsnap || true === (ctx as any).argseen
            || true === out.mark.type || true === out.mark.hide
          const typed = true === out.mark.type

          const staged = out.holdsStaged
          // The copy stands at the reference's own place, on arguments of its own: the walk writes into each.
          const moved = (staged || ctx.path.length !== out.path.length) && !out.path.includes('&')
          const short = memberShort(out)
          out = out.clone(ctx, moved ? { dup: !staged, path: [...ctx.path] } : { dup: !staged })
          if (short) {
            (out as any).again = true
          }
          if (staged) {
            out = ownArgs(ctx, out)
          }
          if (moved) {
            repathInstance(out, out.path)
          }
          out = undeclared(out)
          // A path reads through a place that is a relative path; a name's use, and a place that holds `key()` or its kind, read it again (ruling 106).
          if (undefined === this.aliasKey) {
            returns(out, this.path)
            asRead(out)
          }
          // A staged call's argument is a value read, with no place of its own.
          if (true !== (ctx as any).argsnap) {
            const made = undefined === this.aliasKey ? false : undefined
            out = holdsReread(out, made) ? rereadAt(ctx, out, ctx.path, made) : out
          }
          else if (undefined === this.aliasKey) {
            asData(out)
          }
          if (ctx.awaits && undefined === this.aliasKey) {
            readFrom(ctx, out, refpath)
          }
          // A name stands for what it is written as, so a bare close() in its body is the place's (ruling 161).
          if (undefined === this.aliasKey) {
            fixSeals(out)
          }

          if (lifted) {
            out = liftCopy(out, typed && !this.copyFound)
          }
          if (this.copyFound) {
            out = plainCopy(out, undefined === this.aliasKey)
          }
          // An alias's copy remembers it; copy() unseals, so may admit more.
          else if (undefined !== this.aliasKey) {
            out.via = unionVia(out.via, [this.aliasKey])
          }
          // A path reads what the data gives at its target (ruling 130).
          if (undefined === this.aliasKey) {
            out.through = unionVia(out.through, [refpath.join('\u0000')])
          }
          // What a recursion's level reads is its definition's, not data.
          if (undefined !== this.copied) {
            markCopied(out, this.copied)
          }

        }
      }
      // It stops on its way at a call still to be made, or at another path, and waits with it.
      else {
        this.waits = callToCome(node) ? JSON.stringify(refpath.slice(0, pI)) : undefined
        this.leads = node instanceof RefVal ? node : undefined
      }
    }

    return out
  }


  // The recursion this path is, written where the path is.
  private residual(target: string[], own: number, ctx: AontuContext, unsure?: boolean): Val {
    const reask: any = unsure ? this.clone(ctx, { path: this.path }) : undefined
    if (undefined !== reask) {
      reask.template = this.template
    }
    const rec = new RecurseVal({ target, xc: this.rxc, counts: this.counts(own), reask, rel: leadsAs(this, target) } as any, ctx)
    this.back = undefined !== (rec as any).rel
    rec.site = new Site(this.site)
    rec.path = [...this.path]
    if (this.copyFound) {
      rec.within('copy')
    }
    return rec
  }


  detectRefCycle(ctx: AontuContext): boolean {
    const chase = (ref: RefVal, ancestors: Set<string>, at?: string[] | null): boolean => {
      const rp = ref.plainRefPath(at)
      if (null == rp) {
        return false
      }
      const key = rp.join('\u0000')
      if (ancestors.has(key)) {
        return true
      }

      let node: any = ctx.root
      for (let i = 0; i < rp.length && null != node; i++) {
        node = (node.isMap || node.isList) ? member(node, rp[i]) : undefined
      }
      if (null == node) {
        return false
      }

      // Terminates: each level adds a path to `ancestors` and refuses a repeat, and the tree's paths are finite.
      ancestors.add(key)
      let found = false
      if (node.isRef) {
        found = chase(node, ancestors)
      }
      else if (node.isFunc && Array.isArray(node.peg)) {
        // Nothing reads a match's result before it's taken.
        const args: any[] = node.isMatchFunc ? node.choice() : node.peg
        found = args.some((arg: any, i: number) => {
          const at = argPlace(node, i, rp)
          return true === arg?.isRef && (arg.absolute || null !== at) && chase(arg, ancestors, at)
        })
      }
      ancestors.delete(key)

      return found
    }

    return chase(this, new Set<string>())
  }


  // The resolved absolute path of a reference whose segments are all
  // plain strings; undefined when the ref has variable segments (no
  // cycle proof is attempted for those). Mirrors find's refpath
  // computation for the plain case, including the `.` prefix reduction.
  plainRefPath(at?: string[] | null): string[] | undefined {
    const parts: string[] = []
    for (const p of this.peg) {
      if ('string' !== typeof p) {
        return undefined
      }
      parts.push(p)
    }
    const scope = this.scope(at)
    const floor = undefined === this.froot ? 0 : scope.length
    const refpath = scope.concat(parts)
    const reduced: string[] = []
    for (const p of refpath) {
      if ('.' === p) {
        // A parent step off the top of the path proves nothing.
        if (floor >= reduced.length) {
          return undefined
        }
        reduced.length = reduced.length - 1
      }
      else {
        reduced.push(p)
      }
    }
    return reduced
  }


  // Writes the path as the steps from the top to what it reads.
  fromTop(to: string[]): void {
    this.peg = to
    this.absolute = true
    this.quoted = true
  }


  // How many segments of the scope at a place the path keeps, its steps all written.
  keeps(place: string[]): number {
    let depth = this.scope(place).length
    let own = depth
    for (const part of this.peg) {
      depth += '.' === part ? -1 : 1
      own = Math.min(own, depth)
    }
    return own
  }


  // How its segments count a list's elements, the first `own` being its own place's.
  counts(own: number): (at: number) => number | undefined {
    const froot = this.froot
    return (at) => undefined === froot ? (at < own ? undefined : 0) :
      '&' === froot[at] ? undefined : at < froot.length ? 1 : 0
  }


  // Where the written segments start: the root, the sibling scope, or the root of the file the path is written in.
  scope(at?: string[] | null): string[] {
    const place = at ?? this.path
    const member = !landedName(place)
    return undefined !== this.froot ?
      this.froot.map((seg: string, i: number) => '&' === seg && i < place.length && member ? String(place[i]) : seg) :
      this.absolute ? [] : place.slice(0, Math.max(0, place.length - 1))
  }


  // Not by spelling: a key can hold a dot, and each file can declare its own `%c`.
  samePath(peer: any): boolean {
    return true === peer?.isRef && this.absolute === peer.absolute && this.global === peer.global &&
      sameSteps(this.froot, peer.froot) && sameSteps(this.peg, peer.peg)
  }


  same(peer: any): boolean {
    return this.samePath(peer) && this.waits === peer.waits && this.copyFound === peer.copyFound
  }


  clone(ctx: AontuContext, spec?: ValSpec): Val {
    let out = (super.clone(ctx, {
      peg: this.peg,
      absolute: this.absolute,
      ...(spec || {})
    }) as RefVal)
    out.expansion = this.expansion
    // The recursion seed travels with the clone: a spread template is
    // cloned per destination, and each clone's residual must start
    // where the level it came from left off.
    out.rxc = this.rxc
    out.copyFound = this.copyFound
    out.lands = this.lands
    out.quoted = this.quoted
    out.global = this.global
    out.fdepth = this.fdepth
    out.unbound = this.unbound
    out.froot = landing(this, out.path)
    out.written = this.written
    out.back = this.back
    return out
  }


  // THE KEY THIS REFERENCE RESOLVES AGAINST, or undefined for a path
  // reference. `%u` is spelled internally as the root reference `$.%u`
  // (ALIASES.0.md), so an alias reference is an absolute reference of
  // one segment that is a name -- carrying the url of the file the
  // reference was WRITTEN in (ALIAS-FILE-SCOPE.0.md).
  get aliasKey(): string | undefined {
    return this.absolute && !this.quoted && 1 === this.peg.length &&
      'string' === typeof this.peg[0] &&
      ALIAS_NAME_RE.test(aliasBareName(this.peg[0])) ?
      this.peg[0] : undefined
  }


  // The value of the name it is, as it stands.
  declared(ctx: AontuContext): Val | undefined {
    const key = this.aliasKey
    return undefined === key ? undefined :
      declaration({ peg: [ctx.root, (ctx as any)._fixroot].filter((r) => null != r) }, key)
  }


  // What the source spells: the key without its scope.
  get aliasName(): string | undefined {
    const key = this.aliasKey
    return undefined === key ? undefined : aliasBareName(key)
  }


  // THE REFERENCE'S OWN SPELLING: the alias name, or the path. With its
  // site it keys the snapshot of a ref spread, which `canon` below
  // can't once an expansion is attached.
  get spelling(): string {
    return this.spelt(false)
  }


  private spelt(printed: boolean): string {
    const name = this.aliasName
    if (undefined !== name) {
      return name
    }
    return (this.global ? '$$' : this.absolute || undefined !== this.froot ? '$' : '') +
      (0 < this.peg.length ? '.' : '') +
      this.peg.map((p: any) => '.' === p ? '' :
        (p.isVal ? p.canon :
          printed ? printedSegment(p) : '' + p))
        .join('.')
  }


  get canon() {
    if (undefined !== this.expansion) {
      return this.expansion.canon
    }
    return this.spelt(true)
  }


  gen(ctx: AontuContext) {
    // Unresolved ref cannot be generated, so always an error: the call's, where it waits for one.
    let nil = makeNilErr(
      ctx,
      this.stalled() ? 'no_gen' : 'ref',
      this, // (formatPath(this.peg, this.absolute) as any),
      undefined,
    )

    nil.path = this.path
    nil.site.url = this.site.url
    nil.site.row = this.site.row
    nil.site.col = this.site.col

    return undefined
  }


  inspection() {
    return [
      this.absolute ? 'absolute' : '',
      this.prefix ? 'prefix' : '',
    ].filter(p => '' != p).join(',')
  }

} /* node:coverage ignore next 18 */


export {
  asData,
  byPlace,
  holdsReread,
  landPaths,
  landedAt,
  landsOnly,
  member,
  lentAny,
  meetTemplates,
  reads,
  asRead,
  pendingCall,
  rereadAt,
  RefVal,
}
