/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  ValSpec,
} from '../type'

import {
  AontuContext,
} from '../ctx'

import {
  items,
} from '../utility'

import { makeNilErr } from '../err'
import { codeClass } from '../hints'
import { parseNilIn } from '../walk'
import { empty, pendingMarkWrapper, repathInstance } from './Val'
import { towardMember } from './admission'

import { Val } from './Val'
import { unmarkedTemplate } from './ConjunctVal'
import { NilVal } from './NilVal'
import { FeatureVal } from './FeatureVal'
import { ExpectVal } from './ExpectVal'
import { cmpCodePoint } from '../keyorder'
import { declaredName, EXPORT_DECL_NAME } from '../aliasname'
import { genWriteBag, genWrites } from './genwrite'


abstract class BagVal extends FeatureVal {
  isBag = true
  isGenable = true

  closed: boolean = false
  opened: boolean = false
  // Sealed by a bare close(), taking every term at its place (decision 44); the data, which it refuses.
  dirSealed: boolean = false
  isData: boolean = false
  // Closed by a close() around the template that holds it, which a copy lifts (ruling 164).
  lent: boolean = false
  // What a close() around it covers and a copy brings back: a bare close()'s seal, and an open().
  dirUnder: boolean = false
  openUnder: boolean = false
  optionalKeys: string[] = []

  aliasKeys: string[] = []

  // THE NAMES THIS FILE PUBLISHES, read at parse time by a destructure,
  // so they do not travel through unify the way aliasKeys does.
  exportKeys: string[] = []

  spread = {
    cj: (undefined as Val | undefined),
  }

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }

  clone(ctx: AontuContext, spec?: ValSpec): Val {
    const bag = super.clone(ctx, spec) as BagVal
    // Its own spread, so a template the clone is given stays the clone's.
    bag.spread = { cj: this.spread.cj }
    return bag
  }


  // Members share a template that reads nothing where it stands.
  spreadClone(ctx: AontuContext): Val {
    return this.isPathDependent ? super.spreadClone(ctx) : this
  }


  handleExpectedVal(key: string, val: Val, parent: Val, ctx: AontuContext): Val {
    if (val.isGenable || val.isOp || [val, this].some((v: Val) => v.mark.type || v.mark.hide)) {
      return val
    }
    const expectVal = new ExpectVal({ peg: val.isExpect ? val.peg : val }, ctx)
    expectVal.key = key
    expectVal.parent = parent
    return expectVal
  }


  same(peer: any): boolean {
    if (this === peer) {
      return true
    }
    if (null == peer || true !== peer.isBag) {
      return false
    }
    if (this.isMap !== peer.isMap ||
      this.closed !== peer.closed ||
      this.mark.type !== peer.mark.type ||
      this.mark.hide !== peer.mark.hide) {
      return false
    }
    const scj: any = (this as any).spread?.cj
    const pcj: any = peer.spread?.cj
    if ((null == scj) !== (null == pcj) ||
      (null != scj && null != pcj && templateKey(scj, false) !== templateKey(pcj, false))) {
      return false
    }

    const keys = Object.keys(this.peg)
    if (keys.length !== Object.keys(peer.peg).length) {
      return false
    }
    if (this.optionalKeys.length !== peer.optionalKeys.length ||
      this.optionalKeys.some((k) => !peer.optionalKeys.includes(k))) {
      return false
    }

    for (const k of keys) {
      const mine: any = (this.peg as any)[k]
      const theirs: any = (peer.peg as any)[k]
      if (null == mine || null == theirs || !this.samePart(mine, theirs)) {
        return false
      }
    }

    return true
  }


  gen(ctx: AontuContext) {
    let out: any = this.isMap ? {} : []

    if ((this.mark.type || this.mark.hide) && true !== ctx?.probe) {
      return undefined
    }

    const outer = ctx?.genat

    let entries = items(this.peg)
    if (this.isMap) {
      entries = entries
        .slice()
        .sort((a: any, b: any) => cmpCodePoint(String(a[0]), String(b[0])))
    }

    let stalled = false

    for (let item of entries) {
      const p = item[0]
      let child = item[1]

      const at = [...this.path, String(p)]
      if (true !== child.isScalar && true !== child.isExpect && true !== child.isNil && child.path.join('\u0000') !== at.join('\u0000')) {
        child = child.clone(ctx, { path: at })
        repathInstance(child, at)
      }

      if ((child.mark.type || child.mark.hide || pendingMarkWrapper(child)) && true !== ctx?.probe) {
        continue
      }

      // An alias declaration contributes no field, and unlike a marked
      // one it is skipped even under `probe`: the probe descends
      // through output marks to check what a `--at` anchor really
      // holds, and an alias is not part of the document at all.
      if (this.aliasKeys.includes('' + p)) {
        continue
      }

      const optional = this.optionalKeys.includes('' + p)

      // Past a member that can't generate, the rest still say what else is incomplete.
      if (stalled) {
        if (null != ctx && !optional && bagGenable(child)) {
          const sctx = ctx.clone({ err: [], collect: true })
          child.gen(towardAt(this, sctx, p, out, at))
          sctx.err.filter((e: any) => 'incomplete' === codeClass(e.why))
            .forEach((e: any) => ctx.adderr(e))
        }
        continue
      }

      // Lists append compactly, as in Go: a skipped element leaves no hole at its index.
      const put = (v: any) => {
        if (this.isMap) {
          putKey(out, String(p), v)
        }
        else {
          out.push(v)
        }
      }

      // An optional disjunct is dropped unresolved or empty, as any optional is.
      if (child.isDisjunct && optional) {
        const dctx = ctx.clone({ err: [], collect: true })

        let cval = child.gen(towardAt(this, dctx, p, out, at))

        if (raiseParse(dctx, child, ctx) || undefined === cval || empty(cval)) {
          continue
        }

        put(cval)
      }

      else if (bagGenable(child) && !heldRefuses(child, ctx)) {
        const cctx = optional ? ctx.clone({ err: [], collect: true }) : ctx

        let cval = child.gen(towardAt(this, cctx, p, out, at))

        if (optional &&
          (raiseParse(cctx, child, ctx) || undefined === cval || empty(cval))) {
          continue
        }

        // A child that generates nothing contributes nothing: setting
        // `undefined` would leave husk entries like {"q k": undefined}
        // (the Go port also drops such children). Any real failure has
        // already been recorded on ctx and raises below.
        if (undefined === cval) {
          continue
        }

        put(cval)
      }
      else if (child.isNil) {
        ctx.adderr(child)
      }
      else if (!optional) {
        const prefix = this.isMap ? 'map' : 'list'
        let code = this.closed ? prefix + 'val_required' : prefix + 'val_no_gen'
        let va = child
        let vb = undefined

        if (va.isExpect) {
          code = prefix + 'val_spread_required'
          if (va.parent) {
            vb = new NilVal({}, ctx)
            va.parent.place(vb)
          }
          va = va.peg
        }

        const details = { key: p }

        const nerr = makeNilErr(ctx, code, va, vb, undefined, details)
        nerr.path = [...this.path, p]

        stalled = true
      }

    }

    if (null != ctx) {
      ctx.genat = outer
    }

    return genWrites(ctx, this) ? genWriteBag(ctx, this, out) : out
  }

} /* node:coverage ignore next 6 */


export {
  BagVal,
}


function towardAt(
  bag: BagVal, ctx: AontuContext, p: any, out: any, at: string[]
): AontuContext {
  const tctx = undefined === ctx?._toward ? ctx :
    towardMember(ctx, bag.isMap ? String(p) : out.length)
  if (null != tctx) {
    tctx.genat = at
  }
  return tctx
}


// An optional key drops what does not resolve, never a parse refusal.
function raiseParse(gctx: AontuContext, child: Val, ctx: AontuContext): boolean {
  const refusal = 0 < gctx.err.length ? parseNilIn(child) : undefined
  if (undefined === refusal) {
    return false
  }
  refusal.gen(ctx)
  return true
}


// A key is data, never a property lookup: a key table has no prototype.
// A template's identity: its canon, and the pending links and the seals that canon leaves out.
export function templateKey(cj: any, lent = true): string {
  const links: any[] = true === cj.isPendingLink ? [cj]
    : true === cj.isConjunct ? cj.peg.filter((t: any) => true === t.isPendingLink) : []
  return cj.canon + links.map((l) => '\x00' + l.tval.canon).join('') + seals(cj, '', lent)
}


// Each seal a value holds, by its place: a sealed bag, and a seal that arrives. With `lent`, a seal a copy
// lifts from a template is told from one it keeps.
function seals(v: any, at: string, lent: boolean): string {
  const peg: any = v.peg
  const kids: any[][] = true === v.isMap ? Object.keys(peg).sort().map((k) => [k, peg[k]]) :
    true === v.isPref ? [['', peg]] :
      true === v.isList || true === v.isConjunct || true === v.isDisjunct || true === v.isFunc ?
        peg.map((t: any, i: number) => [i, t]) : []
  return (true === v.closed || true === v.arrives ? (lent && v.lent && !v.dirUnder ? '\x03' : '\x01') + at : '') +
    kids.map(([k, t]) => seals(t, at + '\x02' + k, lent)).join('') +
    (null == v.spread?.cj ? '' : seals(v.spread.cj, at + '\x02&', lent))
}


// What a copy makes of the seal on the meet of two bags: a seal lent on each side is lent, and a bare close()'s
// is kept where no close() written beside it seals the other.
export function joinSeals(out: any, a: any, b: any): void {
  const sealed = [a, b].filter((v) => true === v.closed)
  const dir = (v: any): boolean => true === v.dirSealed || true === v.dirUnder
  const kept = sealed.filter((v) => true !== v.lent || dir(v))
  out.lent = sealed.some((v) => true === v.lent) && sealed.every((v) => true === v.lent || true === v.dirSealed)
  out.dirUnder = 0 < kept.length && kept.every(dir)
  out.openUnder = true === a.openUnder || true === b.openUnder
}


export function keyTable<T = any>(): Record<string, T> {
  return Object.create(null)
}


// A generated object keeps its prototype, so `__proto__` is defined.
export function putKey(out: any, key: string, val: any): void {
  if ('__proto__' === key) {
    Object.defineProperty(out, key, {
      value: val, writable: true, enumerable: true, configurable: true,
    })
  }
  else {
    out[key] = val
  }
}


// A template stands below the root, so a declaration in it is refused there.
export function templateDeclares(bag: any, ctx: AontuContext): Val | undefined {
  const cj = bag.spread?.cj
  const t: any = undefined === cj ? undefined : unmarkedTemplate(cj, ctx)
  if (true !== t?.isMap) {
    return undefined
  }
  const named = declaredName(t.aliasKeys) ??
    (0 < (t.exportKeys ?? []).length ? EXPORT_DECL_NAME : undefined)
  if (undefined === named) {
    return undefined
  }
  const nv: any = new NilVal({ why: 'alias_not_toplevel' })
  nv.site = t.site
  nv.path = [...bag.path, named]
  return nv
}


// A conjunct of exactly one sizing constraint and one container: the
// shape ConstraintVal.admitContainer leaves when its reading is still
// provisional, and the one ConjunctVal.gen knows how to finish. Kept
// here rather than as a flag on the conjunct because it is a question
// about the TERMS, and they can change until the meet converges.
export function sizingResidue(v: any): { con: any, bag: any } | undefined {
  if (true !== v?.isConjunct || 2 !== v.peg?.length) {
    return undefined
  }
  const [a, b]: any[] = v.peg
  const con = true === a?.isConstraint ? a :
    true === b?.isConstraint ? b : undefined
  const bag = true === a?.isConstraint ? b : a
  return undefined !== con && (true === bag?.isMap || true === bag?.isList) ?
    { con, bag } : undefined
}

// A path value whose held residual refuses its address waits, as a kind does.
function heldRefuses(child: any, ctx: any): boolean {
  const refused = child.heldBy?.refusalOf(child, ctx)
  return undefined !== refused && 'trial_budget' !== refused.why
}


export function bagGenable(child: any): boolean {
  // The recursive residual carries its own generation refusal
  // (recursion_unexpanded), which names the schema and the site --
  // the bag's generic residue error would bury both.
  return undefined !== unexpanded(child)
    || true === child.isScalar
    || true === child.isAbsent
    || true === child.isMap
    || true === child.isList
    || true === child.isPref
    || (true === child.isRef && !child.stalled())
    || true === child.isDisjunct
    || true === child.isNil
    || true === child.isGraphAtom
    || undefined !== sizingResidue(child)
}


// The recursion that a value comes to with nothing beside it but what an expansion copied.
export function unexpanded(v: any): any {
  const rest = true === v.isConjunct ? v.peg.filter((t: any) => undefined === t.copied || true === t.isRecurse) : [v]
  return 1 === rest.length && true === rest[0].isRecurse ? rest[0] : undefined
}


// A container template waits for a member that has not decided: a maybe still to answer, or a call or a
// meet over one. Where `marks`, a hide() or a type() still to be made counts too.
export function undecided(child: any, marks = false): boolean {
  if (true === child.done) {
    return false
  }
  if (true === child.isMaybeFunc || (marks && (true === child.isHideFunc || true === child.isTypeFunc))) {
    return true
  }
  return (true === child.isFunc || true === child.isOp || true === child.isConjunct) &&
    child.peg.some((a: any) => undecided(a, marks))
}
