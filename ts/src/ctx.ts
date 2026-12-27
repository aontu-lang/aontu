/* Copyright (c) 2021-2025 Richard Rodger, MIT License */


import type { Val, FST, AontuOptions } from './type'
import type { IncludeLoad } from './site'

import { DEFAULT_OPTS } from './type'


import { MapVal } from './val/MapVal'
import { ListVal } from './val/ListVal'
import { NilVal } from './val/NilVal'


import {
  descErr
} from './err'


type AontuContextConfig = {
  cc?: number
  err?: any[] // Omit<NilVal[], "push">
  explain?: any[] | boolean | null

  // The provenance recorder (G7 phase 3), or absent for an uninstrumented run.
  prov?: any

  reads?: Set<string>
  fs?: any
  errfs?: any
  path?: string[]
  root?: Val
  seen?: Record<string, number>
  seenI?: number
  src?: string
  srcpath?: string
  vars?: Record<string, Val>
  texts?: Record<string, string>
  vc?: number
  collect?: boolean
  opts?: AontuOptions
  deps?: Record<string, any>
}


// What a value read when it met top in a pass, and what was held above that: with the same held there, it stands.
type Met = {
  pass: any, root: any, path: any[], trial: boolean, places: string[], errs: any[], end: number, view: any[]
}

// One reading of a written path at a place, still being made while `met` is unset, and how many maybe()s it began under.
type Reading = { root: any, asked: number, met?: Met, val?: Val, errs?: any[], back?: Val }


const REFUSED = '\u0004'


class AontuContext {
  root?: Val   // Starting Val, root of paths.
  path: string[]  // Path to current Val.
  vc: number  // Val counter to create unique val ids.
  cc: number = -1

  settle: boolean = false
  // A settling pass changed nothing: what still waits, waits for nothing.
  still: boolean = false
  // Only a copy reads what stands here: a declaration's body, or one a type() or a hide() marks.
  aside: boolean = false
  // Templates meet: what a path within them names stands at a member, not here.
  tmpl: boolean = false
  // A verdict is on the schema as written, so what only a copy reads counts in it too.
  judged: boolean = false
  // The data are still to come, or meet the schema here: a check over a field with no value waits for one.
  awaits: boolean = false
  _finds: [Val[], string][] = []
  member: boolean = false
  keeps: boolean = false
  vars: Record<string, Val> = {}
  // The source of a value with no file, by its site's url: a binding's.
  texts?: Record<string, string>
  src?: string
  fs?: FST
  // The error renderer's own reader; see type.ts's `errfs`.
  errfs?: FST

  seenI: number
  seen: Record<string, number>
  // The least level at which a definition met with a value ran past the depth budget in this pass.
  tooDeep: Map<string, number>
  // Whether a value read from this root leads back to the target it was read by.
  ways: Map<Val, Map<string, boolean>>
  // Each definition unfolded from this root, as it stood when it first was.
  bodies: Map<string, Val>

  collect: boolean

  probe: boolean = false

  genat?: string[]
  plain?: boolean

  // The provenance recorder: every descended and cloned context inherits it, so one run has one record.
  prov?: any

  // The read set (RENDER.0.md P7), or undefined for an uninstrumented run. Inherited exactly as `prov` is.
  reads?: Set<string>

  err: any[]
  explain: any[] | null

  srcpath?: string

  deps: Record<string, any>
  opts: AontuOptions

  _pathstr: string | undefined
  _pathidx: number | undefined
  _pathmap: Map<string, number>
  _pathTrie: Map<number, Map<string, { idx: number, path: string[] }>>
  // Whether the container at a place is a map, as it unifies or a generator makes it.
  _keyed: Map<string, boolean>

  // The first element of each list that could still be absent, by the list's place.
  _undecided: Map<string, number>
  // Each maybe() being read, and whether the read came back to it.
  _asking: Map<string, boolean>
  _pathidxNext: { n: number }

  // The recursion depth, how often it was refused, the last refusal, and the one each definition ran into.
  _depth: { n: number, reach: number, spent: number, cycles: number, cycle?: Val, of: Map<string, Val> }

  _fixroot: any

  _names?: Val
  // The recursions a level of which is being lifted, before any data.
  _lifting?: string[]

  _tableNames?: Set<string>

  _refused?: [Val, string[]]
  _loops?: Val[]

  _ownroot: any

  _armAt?: Map<string, [Val, Val | undefined, boolean]>

  _meetsHeld?: string[]

  // A default read as it stands alone.
  _apart?: boolean

  // The place of the call whose argument is read: an arm written there stands at no place of the document.
  _callAt?: string

  _besideAt?: Map<string, [Val | undefined, Val | undefined]>

  // Set while a default's value is read, which one still to come could overrule.
  _starred?: boolean

  // The other terms of a meet at a path, one of which is read apart from them.
  _restAt?: Map<string, Val[]>

  // The places read so far, in order, and what the paths of this pass read, by the path as written and its place.
  _read: string[]
  taken: Map<string, Reading[]>

  // The list a reading gathers its errors in, and the refused cycles that stand around it.
  _around?: any[]

  budget: {
    passes: number, revisits: number, depth: number, alias: number,
    trials: number, range: number
  }

  // This evaluation's admission trials, and their verdicts by key.
  _trials: { n: number, memo: Map<string, boolean>, range: number }

  // Every include the resolver reads (docs/trust.md), which Aontu.parse() puts in the result's `deps`.
  manifest: { path: string, capability: string, src?: string }[]

  loads: IncludeLoad[]

  _trialMode?: boolean

  // Within a trial, a maybe() reads with errors of its own.
  _tried?: boolean

  _matchRead?: boolean

  // The data's JSON here, in a generation an admission reads.
  _toward?: { v: any }

  _childCache?: Map<string, AontuContext>


  constructor(cfg: AontuContextConfig) {
    this.root = cfg.root
    this.path = [...(cfg.path ?? [])]
    this.src = cfg.src

    this.collect = cfg.collect ?? null != cfg.err
    this.prov = cfg.prov
    this.reads = cfg.reads

    this.err = cfg.err ?? []
    this.explain = Array.isArray(cfg.explain) ? cfg.explain : null

    this.fs = cfg.fs ?? null
    this.errfs = cfg.errfs ?? null

    // Multiple unify passes will keep incrementing Val counter.
    this.vc = null == cfg.vc ? 1_000_000_000 : cfg.vc

    this.cc = null == cfg.cc ? this.cc : cfg.cc

    this.vars = cfg.vars ?? this.vars
    this.texts = cfg.texts
    this.seenI = cfg.seenI ?? 0
    this.seen = cfg.seen ?? {}
    this.tooDeep = new Map()
    this.ways = new Map()
    this.bodies = new Map()

    this.srcpath = cfg.srcpath ?? undefined

    this.deps = cfg.deps ?? {}

    this._pathmap = new Map()
    this._pathTrie = new Map()
    this._keyed = new Map()
    this._undecided = new Map()
    this._asking = new Map()
    this._pathidxNext = { n: 1 }  // 0 reserved for the root path
    this._depth = { n: 0, reach: Infinity, spent: 0, cycles: 0, of: new Map() }
    this._pathidx = 0

    this.manifest = []
    this.loads = []

    this.opts = DEFAULT_OPTS()
    this.addopts(cfg.opts)

    // The shared defaults, whose boundaries test/spec/budget.tsv pins; a trust profile may set its own.
    const budget = (this.opts as any).trust?.budget ?? {}
    this.budget = {
      passes: budget.passes ?? 9,
      revisits: 999,
      depth: budget.depth ?? 1000,
      alias: budget.alias ?? 1000000,
      trials: budget.trials ?? 100000,
      range: budget.range ?? 100000,
    }
    this._trials = { n: 0, memo: new Map(), range: 0 }
    this._read = []
    this.taken = new Map()
  }


  begins(cc: number): void {
    this.cc = cc
    this.seen = {}
    this.tooDeep = new Map()
    this.taken = new Map()
  }


  get tries(): boolean {
    return true === this._trialMode || true === this._tried
  }


  readsAt(path: any[]): void {
    this._read.push(path.join('\u0000'))
  }


  // What was read from a point on, each place once, and the errors recorded. A refused cycle depends on how deep it was
  // met, so what met one is kept for no more than who asks next, with all the same held.
  metSince(from: number, errs: any[] = []): Met {
    const refused = this.refusedSince(from)
    const places = refused ? [REFUSED] : [...new Set(this._read.splice(from))]
    refused || places.forEach((to) => this._read.push(to))
    return {
      pass: this.taken, root: this.root, path: this.path, trial: this.tries, places, errs,
      end: this._read.length, view: this.view(places),
    }
  }


  metAgain(met?: Met): boolean {
    const refused = REFUSED === met?.places[0]
    const same = undefined !== met && met.pass === this.taken && met.root === this.root && sameItems(met.path, this.path) &&
      (!met.trial || this.tries) && met.errs.every((e) => this.err.includes(e)) &&
      (!refused || met.end === this._read.length) && sameItems(met.view, this.view(met.places))
    if (same && !refused) {
      met.places.forEach((to) => this._read.push(to))
      met.places.filter((to) => to.startsWith('\u0003') && this._asking.has(to.slice(1)))
        .forEach((to) => this._asking.set(to.slice(1), true))
    }
    return same
  }


  refuses(): void {
    this._read.push(REFUSED)
  }


  refusedSince(from: number): boolean {
    return this._read.includes(REFUSED, from)
  }


  // Whether a refused cycle is recorded here, or around the reading that gathers its errors here.
  stands(cycle: any): boolean {
    const stands = this.err.includes(cycle) || this._around?.[0] === this.err && this._around.includes(cycle)
    stands && this.refuses()
    return stands
  }


  around(own: any[]): any[] {
    return [own, ...(this._around?.[0] === this.err ? this._around.slice(1) : []),
      ...this.err.filter((e: any) => e === this._depth.cycle || 'unify_cycle' === e.why)]
  }


  // Whether the maybe() at a place is being asked.
  asks(at: string): boolean {
    this._read.push('\u0002' + at)
    return this._asking.has(at)
  }


  // What the maybe() at a place asks has led back to it.
  asksBack(at: string): void {
    this._read.push('\u0003' + at)
    this._asking.set(at, true)
  }


  // What reading these places depends on beside the tree: how the context reads, and what is held above them, or at all.
  private view(places: string[]): any[] {
    const it: any = this
    const reads = [it.settle, it.still, it.aside, it.tmpl, it.judged, it._starred, it._apart, it._lifting?.join('\u0001'), it.argsnap, it.argseen,
      it.checkArg, it.member, it._callAt, it._meetsHeld?.join('\u0001'), it._matchRead, it.feeds?.join('\u0000')]
    return REFUSED === places[0] ? [...reads, this._armAt, this._restAt, this._besideAt] : [...reads,
      ...places.filter((to) => to.startsWith('\u0002')).map((to) => this._asking.has(to.slice(1))),
      ...heldAbove(this._armAt, places), ...heldAbove(this._restAt, places),
      ...[...(this._besideAt ?? [])].filter(([key]) => places.includes('\u0001' + key)).flat(2)]
  }


  clone(cfg: {
    root?: Val,
    path?: string[],
    err?: any[],
    collect?: boolean,
    explain?: any[] | boolean | null
  }): AontuContext {
    const ctx = Object.create(this)
    ctx.path = cfg.path ?? this.path
    ctx.root = cfg.root ?? this.root
    if (undefined !== cfg.root) {
      ctx.ways = new Map()
      ctx.bodies = new Map()
    }
    ctx.var = Object.create(this.vars)

    ctx.collect = null != cfg.collect ? !!cfg.collect : ctx.collect
    ctx.err = cfg.err ?? ctx.err
    // A trial's errors are read where it's made.
    if (undefined !== cfg.err) {
      ctx.aside = false
    }
    ctx.explain = Array.isArray(cfg.explain) ? cfg.explain : ctx.explain

    ctx._pathstr = undefined
    if (cfg.path !== undefined) {
      ctx._pathidx = undefined
    }

    return ctx
  }

  holdArm(path: string[], arm: Val, peer?: Val, own?: boolean): AontuContext {
    const ctx = Object.create(this)
    if (undefined === this._callAt) {
      ctx._armAt = new Map(this._armAt)
        .set(path.join('\u0000'), [arm, true === peer?.isTop ? undefined : peer, true === own])
    }
    return ctx
  }

  holdCall(path: string[], arm: Val, peer?: Val): AontuContext {
    const ctx = this.holdArm(path, arm, peer, true)
    ctx._callAt = this._callAt ?? path.join('\u0000')
    return ctx
  }

  holdRest(path: string[], terms: Val[]): AontuContext {
    const rest = terms.filter((t) => !t.isTop)
    if (0 === rest.length) {
      return this
    }
    const ctx = Object.create(this)
    const key = path.join('\u0000')
    ctx._restAt = new Map(this._restAt).set(key, [...this._restAt?.get(key) ?? [], ...rest])
    return ctx
  }

  // What a selection reads beside itself at its place: the data or the map its meet stands beside, and a literal in it.
  holdBeside(path: string[], data?: Val, lit?: Val): AontuContext {
    const ctx = Object.create(this)
    const key = path.join('\u0000')
    const was = this._besideAt?.get(key)
    ctx._besideAt = new Map(this._besideAt).set(key, [data ?? was?.[0] ?? was?.[1], lit])
    return ctx
  }

  setAside(tmpl: boolean = this.tmpl): AontuContext {
    const ctx = Object.create(this)
    ctx.aside = true
    ctx.tmpl = tmpl
    return ctx
  }

  // The context a member is found by a trial in, and none where that trial is being made.
  finding(at: [Val[], string]): AontuContext | undefined {
    if (this._finds.some(([terms, part]) => terms === at[0] && part === at[1])) {
      return undefined
    }
    const ctx = Object.create(this)
    ctx._finds = [...this._finds, at]
    return ctx
  }

  asWritten(): AontuContext {
    const ctx = Object.create(this)
    ctx.awaits = false
    return ctx
  }

  starred(): AontuContext {
    const ctx = Object.create(this)
    ctx._starred = true
    return ctx
  }

  holds(keyed: boolean): void {
    this._keyed.set(this.pathstr, keyed)
  }


  keyedAt(path: string[]): boolean | undefined {
    return this._keyed.get(path.map(p => String(p).replaceAll('.', '\\.')).join('.'))
  }

  // Whether a list's element there may still move: one before it could be absent.
  movesAt(path: string[], at: number): boolean {
    return true !== this.still && 0 < this._undecided.size &&
      (this._undecided.get(path.slice(0, at).join('\u0000')) ?? Infinity) < Number(path[at])
  }


  descend(key: string): AontuContext {
    let childCache: Map<string, AontuContext> | undefined
    if (Object.prototype.hasOwnProperty.call(this, '_childCache')) {
      childCache = this._childCache
      const cached = childCache!.get(key)
      if (cached !== undefined) return cached
    }
    else {
      childCache = new Map()
      this._childCache = childCache
    }

    const ctx = Object.create(this)
    ctx._pathstr = undefined

    const parentIdx = this._pathidx!
    let childMap = this._pathTrie.get(parentIdx)
    if (childMap === undefined) {
      childMap = new Map()
      this._pathTrie.set(parentIdx, childMap)
    }
    let entry = childMap.get(key)
    if (entry === undefined) {
      entry = { idx: this._pathidxNext.n++, path: this.path.concat(key) }
      childMap.set(key, entry)
    }
    ctx._pathidx = entry.idx
    ctx.path = entry.path

    childCache!.set(key, ctx)
    return ctx
  }


  addopts(opts?: AontuOptions) {
    if (null != opts) {
      Object.assign(this.opts, opts)
    }

    this.collect = this.opts.collect ?? (null != this.opts.err || this.collect)
    this.err = this.opts.err ?? this.err
    this.deps = this.opts.deps ?? this.deps
    this.fs = this.opts.fs ?? this.fs
    this.errfs = (this.opts as any).errfs ?? this.errfs
    this.explain = this.opts.explain ?? this.explain

    this.src = ('string' === typeof this.opts.src ? this.opts.src : undefined) ?? this.src

    this.srcpath = this.opts.path ?? this.srcpath
  }


  adderr(err: NilVal) {
    if (null != err && err.isNil) {
      if (null == err.primary) {
        err.primary = err
      }

      if (!this.err.includes(err)) {
        this.err.push(err)
      }
      // The message waits for errmsg() or NilVal.gen: most of these are
      // transient, a trial's, and formatting each was a major hot path.
    }
  }


  errmsg() {
    return this.err
      .map((err: any) => (err && (null == err.msg || '' === err.msg)
        ? (descErr(err, this), err.msg)
        : err?.msg))
      .filter(msg => null != msg)
      .join('\n------\n')
  }


  find(path: string[]): Val | undefined {
    let node: Val | undefined = this.root
    let pI = 0
    for (; pI < path.length; pI++) {
      let part = path[pI]

      if (node instanceof MapVal) {
        node = node.peg[part]
      }
      else if (node instanceof ListVal) {
        node = node.peg[part]
      }
      else {
        break;
      }
    }

    if (pI < path.length) {
      node = undefined
    }

    return node
  }


  get pathidx(): number {
    if (undefined === this._pathidx) {
      const key = this.path.join('\x00')
      let idx = this._pathmap.get(key)
      if (undefined === idx) {
        idx = this._pathmap.size
        this._pathmap.set(key, idx)
      }
      this._pathidx = idx
    }
    return this._pathidx
  }


  get pathstr() {
    return this._pathstr ??
      (this._pathstr = this.path.map(p => String(p).replaceAll('.', '\\.')).join('.'))
  }
}


const sameItems = (a: any[], b: any[]): boolean => a === b || (a.length === b.length && a.every((v, i) => v === b[i]))


function heldAbove(held: Map<string, any[]> | undefined, places: string[]): any[] {
  return [...(held ?? [])].filter(([key]) => places.some((to) => '' === key || to.startsWith(key + '\u0000'))).flat(2)
} /* node:coverage ignore next 9 */


export {
  AontuContext,
  AontuContextConfig,
  Met,
  Reading
}
