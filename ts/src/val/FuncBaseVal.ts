/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type {
  Val,
  ValSpec,
} from '../type'

import {
  DONE
} from '../type'

import { AontuContext } from '../ctx'
import { driveArg, holds, readsKind, rereadCall, rideOn, unite, unplaced } from '../unify'


import {
  propagateMarks,
  ec,
  explainClose,
  explainOpen,
} from '../utility'

import { makeNilErr, overKind, AontuError } from '../err'
import { sigRefuse } from '../siggate'

import {
  top
} from './top'

import { ConjunctVal } from '../val/ConjunctVal'
import { FeatureVal } from '../val/FeatureVal'
import { bagOf, plainCopy } from '../val/SealVal'
import { bagMembers } from './members'
import {
  repathInstance, WRAPPERS, heldBy, holdsKept, holdsUnread, keptCheck, settledButChecks, waitingCheck,
} from './Val'
import { walkVals } from '../walk'
import { hasPlace } from '../val/PlaceVal'


// Did the meet ADD a key or narrow a leaf, or only constrain? MEMBERS,
// not raw keys, so an unfilled optional is not something to add.
function sameKids(a: any, b: any, ctx: AontuContext, admit: boolean): boolean {
  if (admit && true === b?.isNil) {
    return false
  }
  if (admit && true === b?.isDisjunct && true !== a?.isDisjunct && Array.isArray(b.peg)) {
    return b.peg.some((arm: any) => sameKids(a, true === arm?.isPref ? arm.peg : arm, ctx, admit))
  }
  if (true === a?.isMap || true === a?.isList) {
    const am = bagMembers(a, ctx)
    let bm = bagMembers(b, ctx)
    if (null == am || null == bm) {
      return false
    }
    if (admit && true === b.isMap) {
      bm = bm.filter((m) => !b.optionalKeys.includes(m.key) || am.some((n) => n.key === m.key))
    }
    if (am.length !== bm.length) {
      return false
    }
    const peers = new Map(bm.map((m) => [m.key, m.val]))
    return am.every((m) =>
      peers.has(m.key) && sameKids(m.val, peers.get(m.key), ctx, admit))
  }
  return a?.canon === b?.canon
}


// A pref-free disjunction is several values at once: any match counts.
// Admitting, it reads the meet by arm, and an optional member the value lacks as none.
function sameMembers(a: any, b: any, ctx: AontuContext, admit: boolean = false): boolean {
  if (true === a?.isDisjunct && Array.isArray(a.peg) &&
    !a.peg.some((m: any) => true === m?.isPref)) {
    return true
  }
  return sameKids(a, b, ctx, admit)
}


// `whole` takes the meet with the members that failed in it, where only the meet itself has to stand.
function trialUnify(ctx: AontuContext, a: Val, b: Val, whole?: boolean): Val | undefined {
  return inTrial(ctx, (err: any[]) => {
    const out = unite(ctx, a, b, 'trial')
    return (true !== whole && 0 < err.length) || out.isNil ? undefined : out
  })
}


// Whether `v`, or a path it reads where `at` is, waits for a call still to be made, but the one at `own` that asks or
// one it feeds: a trial of `v` can't tell yet. A path in what a call is given waits for what it reads to be done too.
function awaitsCall(ctx: AontuContext, v: Val, own: string[], at: string[] = own): boolean {
  if (true === ctx.still || true === v.isScalar) {
    return false
  }
  const made = [JSON.stringify(own), ...((ctx as any).feeds ?? [])]
  const actx = ctx.clone({ path: at })
  const snap = true === (ctx as any).argsnap
  ;(actx as any).argsnap = false
  const inst = v.clone(actx, { dup: true })
  repathInstance(inst, at)
  let found = false
  const asked = new Set<string>()
  const seen = new Set()
  const visit = (t: any): boolean => {
    found ||= true === t.staged && !t.done && true !== ctx.settle
    // Each place is asked once, or a definition that names itself would be read level after level.
    const target = true === t.isRef ? (t.plainRefPath() ?? [t.canon]).join('\u0000') : undefined
    if (undefined !== target && !asked.has(target)) {
      asked.add(target)
      const read = t.find(actx.clone({ path: t.path }))
      found ||= t.stalled(made) || snap && false === read?.done
      walkVals(read, visit, seen)
    }
    return !found
  }
  inTrial(actx, () => walkVals(inst, visit, seen))
  return found
}


// The errors a trial makes, and the paths it leaves untaken, are its own.
function inTrial<T>(ctx: AontuContext, trial: (err: any[]) => T): T {
  const savedErr = ctx.err
  const savedTrial = ctx._trialMode
  // Restored by deletion where they were inherited: contexts are cached per (parent, key), and a property
  // written back would shadow the ancestor's, a later trial's among them.
  const ownErr = Object.prototype.hasOwnProperty.call(ctx, 'err')
  const ownTrial = Object.prototype.hasOwnProperty.call(ctx, '_trialMode')
  const trialErr: any[] = []

  ctx.err = trialErr
  ctx._trialMode = true
  const ownUntaken = Object.prototype.hasOwnProperty.call(ctx, 'untaken')
  const savedUntaken = (ctx as any).untaken
  ; (ctx as any).untaken = undefined

  try {
    return trial(trialErr)
  }
  finally {
    if (ownErr) {
      ctx.err = savedErr
    }
    else {
      delete (ctx as any).err
    }
    if (ownTrial) {
      ctx._trialMode = savedTrial
    }
    else {
      delete (ctx as any)._trialMode
    }
    if (ownUntaken) {
      ; (ctx as any).untaken = savedUntaken
    }
    else {
      delete (ctx as any).untaken
    }
  }
}



// A type() or hide() that waits only for checks kept as written, which each copy reads again.
const keepsChecks = (v: any): boolean =>
  (true === v.isTypeFunc || true === v.isHideFunc) && holdsKept(v) && settledButChecks(v)


// A must() holds a value of its own: no check alone.
const pendingMust = (v: any): boolean => null != v.pending && 'must' === v.pending.atom

// Is what a call wraps, through the calls and musts around it, a path and no name? A name's body stands as written.
function readsPath(w: any): boolean {
  while (true) {
    if (true === w.isFunc && WRAPPERS.has(w.funcname()) && 0 < w.peg.length) {
      w = w.peg[0]
    }
    else if (pendingMust(w)) {
      w = w.pending.args[0]
    }
    else {
      return true === w.isRef && undefined === w.aliasKey
    }
  }
}


// What waits for its checks alone, and holds no map or list: a call whose value is its argument is made at once, and
// the checks meet what it meets. pref() has a value to prefer, which may yet be met by the check beside it.
const passesCheck = (call: any, v: any): boolean => (waitingCheck(v) && !pendingMust(v)) ||
  (keepsChecks(v) && !wrapsBag(v, true)) ||
  ((true === v.isConjunct || true === v.isDisjunct) && v.peg.some((t: any) => passesCheck(call, t)) &&
    v.peg.every((t: any) => passesCheck(call, t) || (true === t.done && true !== t.isMap && true !== t.isList &&
      !(true === call.isPrefFunc && true === v.isConjunct && true === t.isScalar))))
const passes = (call: any): boolean => true === call.isPrefFunc ||
  (WRAPPERS.has(call.funcname()) && true !== call.isTypeFunc && true !== call.isHideFunc)


// A choice whose arms wait for their checks alone, or a must() over a path to one. A seal or a rider leaves the arms of
// a choice as they are, and pref() prefers what no check may yet refuse.
const prefMet = (v: any): boolean => (true === v.isConjunct && v.peg.some((t: any) => true === t.isScalar) &&
  v.peg.some(waitingCheck)) || true === heldBy(v)?.some(prefMet)
function armsWait(call: any, v: any, written: any): boolean {
  while (true !== call.isPrefFunc && pendingMust(v) && readsPath(written)) {
    v = v.pending.args[0]
  }
  return true === v.isDisjunct && 1 < v.peg.length &&
    settledButChecks(v) && !holdsUnread(v) && !(true === call.isPrefFunc && prefMet(v))
}


// A rider, a mark or a seal around a container holding a hole, or, `waits`, around any: no call.
// A mark over a call still to be made would leave it unmade.
function wrapsBag(v: any, waits?: boolean): boolean {
  const inner = true === v?.isFunc && WRAPPERS.has(v.funcname()) ? v.peg[0] : undefined
  const bag = bagOf(inner)
  return null != inner && !(waits && (true === v.isTypeFunc || true === v.isHideFunc) && !keepsChecks(v)) &&
    (true === bag.isMap || true === bag.isList ? true === waits || hasPlace(bag) : wrapsBag(inner, waits))
}


// A mark that is a default's own value: vet doesn't open it for its checks, as evaluation has none waiting.
const starHeld = (ctx: AontuContext, call: any): boolean => true === ctx.awaits &&
  (true === call.isTypeFunc || true === call.isHideFunc) && true === ctx._armAt?.has(call.path.join('\u0000'))

// A mark in a default's value around a choice whose arms wait: made at once, so the default dies where no arm fits.
function underStar(ctx: AontuContext, call: any): boolean {
  if (true !== ctx.awaits || (true !== call.isTypeFunc && true !== call.isHideFunc)) {
    return false
  }
  for (let n = call.path.length; 0 <= n; n--) {
    if (true === ctx._armAt?.has(call.path.slice(0, n).join('\u0000'))) {
      return true
    }
  }
  return false
}


// No call in a wrapped map or list makes it another kind, so a peer of one refuses it while they wait.
function offKind(ctx: AontuContext, v: any, peer: any): Val | undefined {
  if (true === v?.isFunc && WRAPPERS.has(v.funcname())) {
    return offKind(ctx, v.peg[0], peer)
  }
  const bag = bagOf(v)
  const leaf = true === peer.isScalar || true === peer.isScalarKind
  const why = true === bag?.isMap && (leaf || true === peer.isList || true === peer.isListKind) ? 'map' :
    true === bag?.isList && (leaf || true === peer.isMap || true === peer.isMapKind) ? 'list' : undefined
  return undefined === why ? undefined : makeNilErr(ctx, why, bag, peer)
}


function wrapSettled(args: any[], waits?: boolean): boolean {
  return args.slice(1).every((a: Val) => a.done) &&
    (!wrapsBag(args[0], waits) || wrapSettled(args[0].peg, waits))
}


// An outer seal reaches the container once the wrappers inside resolve.
function openWrap(ctx: AontuContext, v: any, waits?: boolean): Val {
  return wrapsBag(v, waits) ? v.resolve(ctx, [openWrap(ctx, v.peg[0], waits), ...v.peg.slice(1)]) : v
}


// A member under a call whose data is being driven is its input, not its output.
function feeding(ctx: AontuContext, path: string[]): AontuContext {
  const out: any = ctx.clone({})
  out.feeds = [...((ctx as any).feeds ?? []), JSON.stringify(path)]
  return out
}


// What a call that waits for its place reads as: any value, which a use reads again.
function waiting(ctx: AontuContext): Val {
  const out: any = top().clone(ctx)
  out.unplaced = true
  return out
}


class FuncBaseVal extends FeatureVal {
  isFunc = true

  forgives = false
  isGenable = true

  staged = false

  // A fold drives its own argument, and a copy still makes it again (ruling 26).
  folds = false

  // What the call makes doesn't tell what chose it: a copy knows it by the call alone (ruling 26).
  chooses = false

  // copy() took the call, so what it makes is a copy.
  copyMade = false

  // An error's frame shows the arguments as written, where a fold drives a list in place.
  written?: Val[]

  // What a fold gave its data this pass, driven where a map or a list stands.
  given?: Val[]

  constructor(
    spec: ValSpec,
    ctx?: AontuContext
  ) {
    super(spec, ctx)
  }


  validateArgs(args: Val[], min: number) {
    if (min < args.length) {
      throw new AontuError('The ' + this.funcname() + ' function needs at least ' +
        min + ' argument' + (1 === min ? '' : 's') + '.')
    }
  }


  make(ctx: AontuContext, spec: ValSpec): Val {
    return this.chooses ? new (this as any).constructor(spec, ctx) :
      makeNilErr(ctx, 'func:' + this.funcname(), this, undefined, 'make')
  }


  choice(): Val[] {
    return this.peg.slice(0, 1)
  }


  // Where `seen`, a path's copy shows its hidden members, as a copy anywhere else does.
  driveStagedArgs(ctx: AontuContext, count: number, seen = false): boolean {
    let alldone = true

    const actx: AontuContext = feeding(ctx, this.path)
    ; (actx as any).argsnap = true
    ; (actx as any).argseen = seen
    this.written ??= this.peg.map((a: Val) => this.folds ? a.clone(ctx, { dup: true }) : a)

    for (let i = 0; i < count && i < this.peg.length; i++) {
      const arg: Val = this.peg[i]
      if (!arg.done) {
        // Charged to the depth budget, as FuncBaseVal's own arg loop is:
        // this recurses without going through `unite`.
        arg._met = undefined
        this.peg[i] = driveArg(actx, arg)
      }
      alldone = alldone && true === this.peg[i].done
    }

    return alldone
  }


  due(ctx: AontuContext): boolean {
    return ctx.settle
  }


  stagedReady(ctx: AontuContext, count: number): boolean {
    const ready = this.driveStagedArgs(ctx, count)
    return ready && true === ctx.settle
  }


  // What a fold makes once its data is ready, if it is. It keeps the arguments it was written with: a copy
  // of it moves, and a driven bag would carry its relative reads along. A refusal they raised while it waits
  // is kept instead, or each pass would raise it again.
  folded(ctx: AontuContext, count: number, make: () => Val): Val | undefined {
    const written = this.peg
    const raised = ctx.err.length
    let was = this.canon
    this.peg = written.map((a: Val) => a.clone(ctx, { dup: true }))
    this.given = [...this.peg]
    let ready = this.stagedReady(ctx, count)
    // The next pass starts over, and a template meets what a maybe() makes a turn later: so take the turns here.
    for (let turn = 1; !ready && ctx.settle && turn < ctx.budget.passes &&
      raised === ctx.err.length && was !== this.canon; turn++) {
      was = this.canon
      ready = this.stagedReady(ctx, count)
    }
    const out = ready ? make() : undefined
    if (ready || raised === ctx.err.length || true === ctx._trialMode) {
      this.peg = written
    }
    return out
  }


  same(peer: any): boolean {
    return super.same(peer) || true === peer?.isFunc && this.funcname() === peer.funcname() &&
      (this as any).arrives === peer.arrives && this.sameParts(peer)
  }


  clone(ctx: AontuContext, spec?: ValSpec): Val {
    const out = super.clone(ctx, spec) as FuncBaseVal
    if (true === spec?.dup && Array.isArray(this.peg)) {
      out.peg = this.peg.map((a: Val) => a.clone(ctx, { dup: true, path: out.path }))
    }
    // A fold that keeps a refusal is framed as written, pass after pass.
    if (this.folds) {
      out.written = this.written
    }
    out.copyMade = this.copyMade
    return out
  }


  // The shape a staged func holds while it waits: not done, so the pass
  // loop keeps going; unchanged against TOP, so nothing reads an answer
  // it has not given; and collapsed against an identical twin at the
  // same position, so `key() & key()` does not grow a conjunct per pass.
  residuate(peer: Val, ctx: AontuContext): Val {
    this.notdone()

    if (peer.isTop || (peer.id === this.id)) {
      // Cloned rather than returned: a driver that met the same object twice in one pass would charge the
      // revisit budget and report `unify_cycle`.
      return this.clone(ctx)
    }

    if (peer.isNil) {
      return peer
    }

    if (peer.isFunc
      && (peer as any).funcname() === this.funcname()
      && peer.path.join('.') === this.path.join('.')
      && peer.canon === this.canon) {
      return this
    }

    const out = new ConjunctVal({ peg: [this, peer] }, ctx)
    out.site.row = this.site.row
    out.site.col = this.site.col
    out.site.url = this.site.url
    out.site.len = this.site.len
    out.site.src = this.site.src
    return out
  }


  unify(peer: Val, ctx: AontuContext): Val {
    if (this.staged && !this.due(ctx)) {
      return this.residuate(peer, ctx)
    }

    const met = !peer.isTop && !peer.isNil && this.id !== peer.id
    let through = met && wrapsBag(this)

    const te = ctx.explain && explainOpen(ctx, ctx.explain, 'Func:' + this.funcname(), this, peer)


    let why = ''
    let out: Val = this


    let pegdone = true

    if (this.id !== peer.id) {

      if (peer.isTop && (this.mark.type || this.mark.hide)) {
        this.dc = DONE
      }

      else {

        let newpeg: Val[] = []
        // A mark on an argument stays there: a call marked before it's made would be left unmade.
        const mark = { type: this.mark.type, hide: this.mark.hide }

        let pegprep = this.prepare(ctx, this.peg)

        if (null === pegprep) {
          pegdone = true
          newpeg = this.peg
        }
        else {
          this.peg = pegprep

          for (let arg of this.peg) {

            let newarg = arg
            if (!arg.done) {
              const inctx = this.isTypeFunc || this.isHideFunc ? ctx.setAside() : ctx
              const argctx = te ? inctx.clone({ explain: ec(te, 'ARG') }) : inctx
              newarg = driveArg(argctx, arg)
              // The argument's riders ride its value, as a meet's do.
              newarg = newarg.isNil ? newarg : rideOn(argctx, newarg, arg, undefined)
            }
            pegdone &&= this.argReady(newarg) ||
              (ctx.awaits && 0 === newpeg.length && ((passes(this) &&
                (passesCheck(this, newarg) || armsWait(this, newarg, arg))) ||
                (underStar(ctx, this) && armsWait(this, newarg, arg))))
            newpeg.push(newarg)
          }
        }

        // ABSENCE PROPAGATES, ahead of deferResolve.
        const gone = this.forgives ? undefined :
          newpeg.find((a: Val) => true === (a as any).isAbsent)

        const off = met && !pegdone ? offKind(ctx, this, peer) : undefined
        if (undefined !== off) {
          explainClose(te, this)
          return off
        }

        // What the document can't settle in a sealed or ridden bag waits for what the bag meets, or to be left out.
        const waits = (met || ctx.left) && !pegdone && !through && ctx.settle && wrapsBag(this, true) &&
          !starHeld(ctx, this)
        through ||= waits

        if ((pegdone || (through && wrapSettled(newpeg, waits))) &&
          (undefined !== gone || !this.deferResolve(ctx, newpeg))) {
          // The signature gate (sketch/SIGNATURES.0.md): the driven arguments against the declared
          // signature, before the builtin's own logic sees them.
          if (through) {
            newpeg = [openWrap(ctx, newpeg[0], waits), ...newpeg.slice(1)]
          }
          // A call over a key that waits for its place waits with it, as any value.
          const keyed = !newpeg.some((a: Val) => a.isNil) &&
            newpeg.some((a: Val) => holds(a, unplaced))
          let made = gone ?? (keyed ? waiting(ctx) :
            sigRefuse(ctx, this, newpeg) ?? this.resolve(ctx, newpeg))
          // A call that finds as it's made that it still has to wait answers itself.
          if (made === this) {
            explainClose(te, this)
            return this.residuate(peer, ctx)
          }
          if (made.isNil && readsKind(this.chooses ? newpeg.slice(0, 1) : newpeg)) {
            made = overKind(ctx, made)
          }
          const resolved = this.copyMade && !made.isNil ?
            plainCopy(made.clone(ctx, { dup: true }), false) : made

          // The TOP peer is DROPPED as the unit it is, and what a waiting maybe() read isn't driven twice.
          out = peer.isTop && (resolved.done || true === (this as any).waits) ? resolved :
            unite(te ? ctx.clone({ explain: ec(te, 'PEG') }) : ctx,
              resolved, peer, 'func-' + this.funcname() + '/' + this.id)
          propagateMarks(this, out)

          // A conflict with a template that arrives keeps its own place (ruling 119).
          if (!(out.isNil && (true === (this as any).arrives || true === (out as any).ownPlace || waits))) {
            // A rider's value is its argument, and a link's its address, written where it is.
            if (!(this.rides() || this.answersAt(out)) || out.site.row < 0) {
              out.site.row = this.site.row
              out.site.col = this.site.col
              out.site.url = this.site.url
              out.site.len = this.site.len
              out.site.src = this.site.src
            }
            // A meet with the root's declaring map lands at the root.
            out.path = true === peer.isMap && 0 < (peer as any).aliasKeys.length ?
              peer.path : this.path
          }

          if (null !== pegprep || this.folds || this.chooses) {
            out = rereadCall(ctx, out, this.chooses ? this.choice() : newpeg, peer, () => {
              const again: any = this.make(ctx, { peg: newpeg, mark })
              again.path = this.path
              again.site = this.site
              again.copyMade = this.copyMade
              return again
            }, WRAPPERS.has(this.funcname()) ? 'wraps' : this.chooses ? 'chooses' : this.folds ? 'folds' : undefined)
          }

          why += 'pegdone'
        }
        else if (peer.isTop) {
          this.notdone()
          out = this.make(ctx, { peg: newpeg, mark })

          ;(out as any).copyMade = this.copyMade
          // Left as it was by a pass that makes what the document can: what the mark waits for isn't coming.
          ;(out as any).stuck = ctx.settle && (this.isTypeFunc || this.isHideFunc) &&
            newpeg[0]?.canon === this.peg[0]?.canon
          out.site.row = this.site.row
          out.site.col = this.site.col
          out.site.url = this.site.url
          out.site.len = this.site.len
          out.site.src = this.site.src
          out.path = this.path
          ctx.prov?.drove(this, out)

          why += 'top'
        }
        else if (peer.isNil) {
          this.notdone()
          out = peer
          why += 'nil'
        }
        else {
          this.notdone()
          out = new ConjunctVal({ peg: [this, peer], mark }, ctx)

          out.site.row = this.site.row
          out.site.col = this.site.col
          out.site.url = this.site.url
          out.site.len = this.site.len
          out.site.src = this.site.src
          out.path = this.path

          why += 'defer'
        }
      }
    }

    explainClose(te, out)

    return out
  }


  get canon() {
    return this.copyMade ? 'copy(' + this.called + ')' : this.called
  }


  get called(): string {
    return this.funcname() + '(' + (this.peg.map((p: any) => p.canon).join(',')) + ')'
  }


  get framed(): string {
    return this.funcname() + '(' + (this.written ?? this.peg).map((p: any) => p.canon).join(',') + ')'
  }


  funcname() {
    return 'func'
  }


  rides(): boolean {
    return false
  }


  answersAt(_out: Val): boolean {
    return false
  }


  prepare(_ctx: AontuContext, args: Val[]): Val[] | null {
    return args
  }


  argReady(arg: Val): boolean {
    return arg.done
  }


  resolve(ctx: AontuContext, _args: Val[]): Val {
    return makeNilErr(ctx, 'func:' + this.funcname(), this, undefined, 'resolve')
  }


  deferResolve(_ctx: AontuContext, _args?: Val[]): boolean {
    return false
  }


} /* node:coverage ignore next 18 */


export {
  awaitsCall,
  trialUnify,
  inTrial,
  sameMembers,
  feeding,
  FuncBaseVal,
  WRAPPERS,
  keptCheck,
  keepsChecks,
  offKind,
  openWrap,
  prefMet,
  readsPath,
  wrapsBag,
}
