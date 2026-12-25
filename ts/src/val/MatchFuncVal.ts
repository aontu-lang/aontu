/* Copyright (c) 2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import { makeNilErr } from '../err'
import { driveArg, overOpen } from '../unify'
import { holdsRecurse } from '../walk'
import { top } from './top'
import { keyTable } from './BagVal'
import { prefInnerPeg, strictRefs, awaitedAt, placed } from './PrefVal'
import { FuncBaseVal, awaitsCall, feeding, inTrial, trialUnify, sameMembers } from './FuncBaseVal'
import { readsPlace } from './ConstraintVal'
import { byPlace } from './RefVal'
import { subsumeNode, newPairs } from '../subsume'
import { admitsSettled, ownJson, sealedMiss, unmarkedTrial } from './admission'
import { noteUntaken } from './Val'


export function effectiveScrutinee(v: Val): Val {
  let out: any = v
  if (true === out?.isDisjunct && Array.isArray(out.peg)) {
    const prefs = out.peg.filter((m: any) => true === m?.isPref)
    if (0 === prefs.length) {
      return v
    }
    out = prefs.reduce((a: any, b: any) => b.rank < a.rank ? b : a)
  }
  return prefInnerPeg(out)
}


// What a selection is made by, as the output reads it: a scalar, or a bag
// whose output members are such; a nil or an absence goes on as before.
function generates(v: Val): boolean {
  const s: any = effectiveScrutinee(v)
  const unseen = (k: string, c: any) => true === c.mark?.type || true === c.mark?.hide ||
    true === s.optionalKeys?.includes(k) || true === s.aliasKeys?.includes(k)
  return true === s?.isScalar || true === s?.isNil || true === s?.isAbsent ||
    ((true === s?.isMap || true === s?.isList) &&
      Object.entries(s.peg).every(([k, c]: [string, any]) => unseen(k, c) || generates(c)))
}


// A default the data could still replace: the scrutinee is read again until the document settles.
function defaulted(v: Val): boolean {
  const s: any = effectiveScrutinee(v)
  return s !== v || ((true === s?.isMap || true === s?.isList) && Object.values(s.peg as Val[]).some(defaulted))
}


// What the document gives, rather than a kind or a default the data may replace.
const given = (v: Val): boolean => generates(v) && !defaulted(v)


function below(scrutinee: Val, pattern: Val): boolean {
  const state: any = { profile: 'values', findings: [], generalUrl: '', specificUrl: '', pairs: newPairs() }
  return 'yes' === subsumeNode(state, [], pattern, scrutinee)
}


// The scrutinee as the output reads it: a member the generated value leaves out is no member.
function outputOf(v: any, own: any, ctx: AontuContext): Val {
  if (true !== v?.isMap || null == own || 'object' !== typeof own || Array.isArray(own)) {
    return v
  }
  const out: any = v.clone(ctx)
  const peg: any = keyTable()
  for (const k of Object.keys(out.peg)) {
    if (Object.prototype.hasOwnProperty.call(own, k)) {
      peg[k] = outputOf(out.peg[k], own[k], ctx)
    }
  }
  out.peg = peg
  out.optionalKeys = out.optionalKeys.filter((k: string) => undefined !== peg[k])
  return out
}


// Once the tree settles, a path that waits on a match the schema leaves to the data, or on a `+` (ruling 147), and
// each path such a match holds, read where the match stands, is held to what the place supplies (ruling 124). A match
// whose scrutinee or a pattern reads the match's own place is the data's to settle, its results with it.
function heldToMatch(ctx: AontuContext, res: Val): void {
  const untaken: Map<string, any> = (ctx as any).untaken
  strictRefs(res, (ref: any, at: any[]) => {
    const to = ref.plainRefPath(at)
    if (undefined !== to && awaitedAt(res, to)) {
      noteUntaken(untaken, ref, at)
    }
  }, undefined, false, false, (match: any, tmpl?: boolean) => {
    if (!match.readsOwn()) {
      strictRefs(placed(match, ctx, match.path), (ref: any, at: any[]) => noteUntaken(untaken, ref, at), undefined,
        false, tmpl)
    }
  })
}


class MatchFuncVal extends FuncBaseVal {
  isMatchFunc = true

  staged = true

  chooses = true

  // What the match chooses by before a pattern is read, which each copy keeps (decision 158).
  private asks?: Val[]

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  clone(ctx: AontuContext, spec?: ValSpec): Val {
    const out = super.clone(ctx, spec) as MatchFuncVal
    out.asks = this.asks
    return out
  }


  funcname() {
    return 'match'
  }


  callname() {
    return 'match'
  }


  prepare(_ctx: AontuContext, _args: Val[]) {
    return null
  }


  hasDefault() {
    return 0 === this.peg.length % 2
  }


  // The scrutinee and each pattern.
  choice(): Val[] {
    return this.peg.filter((_: Val, i: number) => 0 === i || (1 === i % 2 && !this.defaultAt(i)))
  }


  // The same, as written.
  asked(): Val[] {
    return this.asks ?? this.choice()
  }


  readsOwn(): boolean {
    return this.choice().some((arg: Val) => readsPlace(arg, this.path))
  }


  // The results the data could take, each read where the match stands.
  results(ctx: AontuContext): Val[] {
    return this.peg.filter((_: Val, i: number) => 0 < i && (0 === i % 2 || this.defaultAt(i)))
      .map((result: Val) => placed(result, ctx, this.path))
  }


  private defaultAt(i: number): boolean {
    return this.hasDefault() && i === this.peg.length - 1
  }


  unify(peer: Val, ctx: AontuContext): Val {
    const out = this.drive(peer, ctx) && this.due(ctx) ? super.unify(peer, ctx) : undefined
    // What holds a recursion is taken once the document settles, as maybe() takes it.
    return undefined === out || (!ctx.settle && holdsRecurse(out)) ? this.residuate(peer, ctx) : out
  }


  // Nothing changes a scalar, so a match that chooses by one waits only in a default or read by place.
  due(ctx: AontuContext): boolean {
    return ctx.settle || (true === (this.peg[0] as any).isScalar && !ctx._starred && !byPlace(this))
  }


  // The result as written that the schema settles a copy on, a nil where it takes none, or none while the data
  // could still choose (ruling 142).
  settledOn(ctx: AontuContext): Val | undefined {
    const at = ctx.clone({ path: this.path })
    const copy = placed(this, at, this.path) as MatchFuncVal
    return inTrial(at, () => copy.drive(top(), at) ? copy.resolve(at, copy.peg) : undefined)
  }


  // The scrutinee and the PATTERNS are driven; the results are not (see the header), and the odd positions one at a
  // time. A path to the match's own place reads the peer held there; a scrutinee waits, read again, until it generates
  // a value or no data could change the arm it takes (ruling 87).
  private drive(peer: Val, ctx: AontuContext): boolean {
    const beside = ctx._besideAt?.get(this.path.join('\u0000'))
    ctx.readsAt(['\u0001' + this.path.join('\u0000')])
    const at = peer.isTop ? beside?.[0] ?? beside?.[1] : peer
    const held = undefined === at ? ctx : ctx.holdCall(this.path, at, beside?.[1])
    this.asks ??= this.choice().map((arg: Val) => arg.done ? arg : arg.clone(ctx, { dup: true }))
    const scrut = this.peg[0].done ? undefined : this.peg[0].clone(ctx, { dup: true })
    let ready = this.driveStagedArgs(held, 1, true)
    const open = ready && (!generates(this.peg[0]) || (!ctx.settle && defaulted(this.peg[0])))
    const last = this.peg.length - (this.hasDefault() ? 1 : 0)
    for (let i = 1; i < last; i += 2) {
      const arg: Val = this.peg[i]
      const own = readsPlace(arg, this.path)
      // A pattern reads as the scrutinee does, and one that reads the match's own place once that has settled.
      if (!arg.done && (!own || ctx.settle)) {
        const pctx: any = feeding(own ? held : ctx, this.path)
        pctx.argsnap = true
        const next = driveArg(pctx, arg.clone(ctx, { dup: true }))
        this.peg[i] = overOpen(next) ? arg : next
      }
      ready = ready && true === this.peg[i].done && !awaitsCall(ctx, this.peg[i], this.path)
    }
    if (open && !(ready && this.certain(ctx))) {
      this.peg[0] = scrut ?? this.peg[0]
      ready = false
    }
    return ready
  }


  // The first arm the scrutinee shares a value with is taken where every value it admits satisfies the pattern.
  certain(ctx: AontuContext): boolean {
    const last = this.peg.length - (this.hasDefault() ? 1 : 0)
    for (let i = 1; i < last; i += 2) {
      if (undefined !== trialUnify(ctx, this.peg[0].clone(ctx), this.peg[i].clone(ctx))) {
        return below(this.peg[0], this.peg[i])
      }
    }
    return true
  }


  // The paths of the results not taken still have to name something once the document settles (ruling 107), but not a
  // spread an emit leaves to its node, which nothing reads there (ruling 146).
  private taking(ctx: AontuContext, args: Val[], taken: number): Val {
    const untaken: Map<string, any> | undefined = (ctx as any).untaken
    if (undefined !== untaken) {
      const last = args.length - (this.hasDefault() ? 1 : 0)
      const results: number[] = this.hasDefault() ? [last] : []
      for (let ri = 2; ri < last; ri += 2) {
        results.push(ri)
      }
      for (const ri of results.filter((ri) => ri !== taken)) {
        strictRefs(placed(args[ri], ctx), (ref: any, at: any[]) => true === ref.unbound || noteUntaken(untaken, ref, at))
      }
    }
    return placed(args[taken], ctx)
  }


  resolve(ctx: AontuContext, args: Val[]) {
    const read: Val = effectiveScrutinee(args[0])
    // A pattern asks for the scrutinee whole, so a mark on it hides none of it.
    const scrutinee: Val = read.mark.type || read.mark.hide ?
      unmarkedTrial(read.clone(ctx, { dup: true }), ctx, false) : read
    const dflt: Val | undefined = this.hasDefault() ?
      args[args.length - 1] : undefined
    const last = args.length - (undefined === dflt ? 0 : 1)

    const tried: string[] = []
    const open = !generates(args[0])
    const own = open ? undefined : ownJson(scrutinee, ctx)
    const output = undefined === own ? undefined : outputOf(scrutinee, own, ctx)

    for (let i = 1; i < last; i += 2) {
      const pattern: Val = args[i]
      tried.push(pattern.canon)

      const admits = undefined === output ? undefined :
        !sealedMiss(pattern, own) && admitsSettled(ctx, pattern, output, own, this.path)
      if (undefined !== admits) {
        if (admits) {
          return this.taking(ctx, args, i + 1)
        }
        continue
      }

      // Against clones: `unite` refines a bag in place, and a pattern that failed must stay as written.
      const met = trialUnify(ctx, scrutinee.clone(ctx), pattern.clone(ctx))
      if (undefined !== met && (sameMembers(scrutinee, met, ctx, true) || (open && below(args[0], pattern)))) {
        return this.taking(ctx, args, i + 1)
      }
    }

    if (undefined !== dflt) {
      return this.taking(ctx, args, args.length - 1)
    }

    return makeNilErr(ctx, 'match_none', this, undefined, 'resolve', {
      value: scrutinee.canon,
      tried: tried.join(' '),
    })
  }

}


// keyed() IS CARRIED OUT BY ITS MATCH AND WRITTEN UNDER ITS OWN NAME.
class KeyedFuncVal extends MatchFuncVal {
  callname() {
    return 'keyed'
  }


  get called() {
    const [, p, t, e] = this.peg
    return 'keyed(' + p.canon + ',' + t.canon + (true === e.isTop ? '' : ',' + e.canon) + ')'
  }
} /* node:coverage ignore next 11 */



export {
  MatchFuncVal,
  KeyedFuncVal,
  defaulted,
  generates,
  given,
  heldToMatch,
}
