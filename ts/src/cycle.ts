/* Copyright (c) 2026 Richard Rodger, MIT License */


import type { Val } from './type'

import { RESERVED_KEY_PREFIX } from './aliasname'
import { makeNilErr } from './err'
import { under } from './utility'
import { argPlace, landsElsewhere, placed } from './val/PrefVal'
import { walkVals } from './walk'


// A path steps through these as through the value they hold.
const RIDERS = new Set(['hide', 'type', 'meta', 'deprecate', 'ident', 'close', 'open'])

// A generator merges what it makes into its own place, so a source
// beneath that place reads what it makes: a cycle (ruling 134).
const MAKERS = new Set(['pack', 'each', 'filter', 'apply', 'emit'])

const OPEN = 1
const DONE = 2

// What a generator makes is read as a place of its own, beneath the generator's.
const MADE = RESERVED_KEY_PREFIX + 'made'


// The paths one walk follows and the searches one knot of places takes: past either, the first cycle found stands.
const LIMIT = 1000


// A result on the way to a term or a read: the choice it is of, and which one it is.
type Took = { by: number, at: number }

type Term = { v: any, took: Took[], raw?: boolean }

type Read = { ref: any, to: string[], took: Took[] }

type Follow = (path: string[]) => Read[]

type Frame = { id: string, path: string[], reads: Read[], at: number }

// A search from each place of `from` in turn, now at the place `at`: `state` holds the places read to the end.
type Search = { from: string[][], at: number, state: Map<string, number> }

// What a `match` still to be made stands for: the results it could take, and what it chooses by. Where that reads the
// place it stands at (`own`), the data supplies it.
type Opened = { results: any[], choice: any[], own: boolean }

// Where the data stands beside the schema no spread is read: a member the data gives closes no cycle of the schema's.
type Open = { match: (v: any) => Opened | undefined, spread?: (bag: any, step: string) => Val }

type By = (match: any) => number

type Graph = {
  root: any
  open?: Open
  by?: By
  reads: Map<string, Read[]>
  made: Map<string, Read[]>
  readers: Map<string, string[][]>
  beneath: Map<string, string[][]>
  led: Map<string, Set<string>>
  spent: boolean
}

// A walk to a place once the tree settles: what the results it passes are chosen by, and the paths it has followed,
// each once under the same results.
type Walk = { passed: Term[], seen: Map<any, Set<string>>, count: number }


// THE ALIAS-CYCLE RULE (decisions 1, 2 and 7 of sketch/DEFINITION.0.md section 7): a name or a path that reaches
// itself with no key and no element between has no finite derivation, so it is refused before evaluation instead of by
// a budget. A name is a path from the root, so one graph holds both, and a step into a member is the guard.
function aliasCycle(ctx: any, root: Val): Val | undefined {
  const { all, idle, spread } = positions([{ v: root, took: [] }])
  const starts = all.filter((path, i) => !idle[i] || spread.has(path.slice(0, -1).join('\u0000')))
  const found = closed(ctx, graph(root, starts), starts, all)
  if (undefined !== found) {
    const nil: any = makeNilErr(ctx, 'path_cycle', found.ref)
    nil.path = found.path
    return nil
  }
  return undefined
}


// Once the tree settles, a `match` the schema leaves to the data stands for every result the data could take, so a
// cycle one of them closes, or what it chooses by, is the schema's error, whatever the data (ruling 142). One the
// schema settles, wherever another's result holds it, stands for the result it takes.
function resultCycle(ctx: any, res: Val): void {
  const opened = new Map<any, Opened>()
  let waits = false
  const match = (v: any): Opened | undefined => {
    if (true !== v.isMatchFunc || true === v.done) {
      return undefined
    }
    let out = opened.get(v)
    if (undefined === out) {
      const own = v.readsOwn()
      const taken: any = own ? undefined : v.settledOn(ctx)
      waits ||= undefined === taken
      out = undefined !== taken ? { results: taken.isNil ? [] : [taken], choice: [], own } :
        { results: v.results(ctx), choice: v.choice(), own }
      opened.set(v, out)
    }
    return out
  }
  // One copy for each step of a bag as written, however a walk comes to it, so that a walk ends.
  const stood = new Map<any, Map<string, Val>>()
  const spread = (bag: any, step: string): Val => {
    const steps = stood.get(bag) ?? new Map<string, Val>()
    stood.set(bag, steps)
    const out = steps.get(step) ?? placed(bag.spread.cj, ctx, [...bag.path, step])
    steps.set(step, out)
    return out
  }
  const open: Open = { match, spread: null == ctx._ownroot ? spread : undefined }
  const { all } = positions([{ v: res, took: [] }], open)
  const g = graph(res, all, open)
  const found = waits ? closed(ctx, g, all, all) : undefined
  if (undefined !== found) {
    makeNilErr(ctx, 'path_cycle', found.ref).path = found.path
  }
}


// The read a cycle is refused at, if any. No data takes a choice both ways, so a cycle that has to is none (decision
// 158): where there is one, it's looked for again with the choices told apart, from all places, since each one beneath
// a generator reads what it makes then.
function closed(ctx: any, g: Graph, starts: string[][], all: string[][]): { ref: any, path: string[] } | undefined {
  const found = cycleIn({ from: starts, at: 0, state: new Map() }, (path) => edges(g, path))
  if (undefined === found) {
    return undefined
  }
  const told = graph(g.root, all, g.open, teller(ctx))
  const agreed = agreeing(all, (path) => told.spent ? [] : edges(told, path))
  const cycle = told.spent ? found : agreed
  const at = cycle?.find((frame) => frame.path.includes(MADE)) ?? cycle?.[0]
  return undefined === at ? undefined :
    { ref: followed(at).ref, path: at.path.filter((step) => MADE !== step) }
}


// The first cycle that takes one result of each choice. Where one takes two, the places it could pass are searched
// again under each result of that choice alone.
function agreeing(starts: string[][], all: Follow): Frame[] | undefined {
  const order = new Map(starts.map((path, i) => [path.join('\u0000'), i]))
  const placeOf = (path: string[]): number => order.get(path.join('\u0000')) ?? order.size
  let left = LIMIT
  const search = (from: string[][], by: Map<number, number>, knot?: Map<string, string[]>): Frame[] | undefined => {
    const s: Search = { from, at: 0, state: new Map() }
    const follow = (path: string[]): Read[] => all(path).filter((read) =>
      false !== knot?.has(read.to.join('\u0000')) && read.took.every((t) => t.at === (by.get(t.by) ?? t.at)))
    while (true) {
      left = undefined === knot ? LIMIT : left - 1
      const cycle = cycleIn(s, follow)
      const twice = clash((cycle ?? []).flatMap((frame) => followed(frame).took))
      if (undefined === twice || 0 > left) {
        return cycle
      }
      const within = knotOf((cycle as Frame[])[0].path, follow)
      const places = [...within.values()].sort((a, b) => placeOf(a) - placeOf(b))
      const took = places.flatMap(follow).flatMap((read) => read.took).filter((t) => twice === t.by).map((t) => t.at)
      for (const at of [...new Set(took)].sort((a, b) => a - b)) {
        const found = search(places, new Map(by).set(twice, at), within)
        if (undefined !== found) {
          return found
        }
      }
      within.forEach((_, id) => s.state.set(id, DONE))
    }
  }
  return search(starts, new Map())
}


// The places a cycle through `at` could pass: those it leads to that lead back to it.
function knotOf(at: string[], follow: Follow): Map<string, string[]> {
  const reach = (next: (path: string[], id: string) => string[][]): Map<string, string[]> => {
    const out = new Map<string, string[]>()
    const todo = [at]
    while (0 < todo.length) {
      const path = todo.pop() as string[]
      const id = path.join('\u0000')
      if (!out.has(id)) {
        out.set(id, path)
        todo.push(...next(path, id))
      }
    }
    return out
  }
  const readers = new Map<string, string[][]>()
  reach((path) => follow(path).map((read) => {
    add(readers, read.to.join('\u0000'), path)
    return read.to
  }))
  return reach((_, id) => readers.get(id) as string[][])
}


// A choice these take both ways, if any.
function clash(took: Took[]): number | undefined {
  const at = new Map<number, number>()
  took.forEach((t) => at.has(t.by) || at.set(t.by, t.at))
  return took.find((t) => t.at !== at.get(t.by))?.by
}


// Numbers the choice a `match` makes: what it chooses by as written, each path spelled from the root, so that those
// spelled alike take the same result. What reads otherwise elsewhere, a template's path too, ties it to its own place.
function teller(ctx: any): By {
  const known = new Map<any, number>()
  const keys = new Map<string, number>()
  return (match) => {
    let by = known.get(match)
    if (undefined === by) {
      let own = false
      const spelt = match.asked().map((arg: any) => {
        const copy = placed(arg, ctx, match.path)
        const lands = new Set<any>()
        walkVals(copy, (v: any) => {
          // An address is the text its path spells.
          if (true === v.isPathFunc) {
            v.peg = v.prepare(undefined, v.peg)
          }
          if (true === v.isFunc) {
            v.peg.forEach((t: any, i: number) => landsElsewhere(v, i) && walkVals(t, () => true, lands))
          }
          const to = true === v.isRef && undefined === v.aliasKey && (true === v.absolute || !lands.has(v)) ?
            v.plainRefPath() : undefined
          own ||= true === v.isKeyFunc || true === v.isPlace || true === v.isOuterFunc ||
            (true === v.isRef && undefined === to && (true !== v.absolute || undefined !== v.aliasKey))
          if (undefined !== to) {
            Object.assign(v, { peg: to, absolute: true, froot: undefined, global: false })
          }
          return true
        }, new Set())
        return copy.canon
      })
      const key = JSON.stringify([spelt, own ? match.path : []])
      by = keys.get(key) ?? keys.size
      keys.set(key, by)
      known.set(match, by)
    }
    return by
  }
}


function followed(frame: Frame): Read {
  return frame.reads[frame.at - 1]
}


// The frames of the next cycle a search finds, the place it comes back to first.
function cycleIn(s: Search, follow: Follow): Frame[] | undefined {
  // The search keeps its own stack: a chain of names can run deeper than the host's.
  const stack: Frame[] = []
  const enter = (path: string[]): Frame[] | undefined => {
    const id = path.join('\u0000')
    if (OPEN === s.state.get(id)) {
      stack.forEach((frame) => s.state.delete(frame.id))
      return stack.slice(stack.findIndex((frame) => frame.id === id))
    }
    if (undefined === s.state.get(id)) {
      s.state.set(id, OPEN)
      stack.push({ id, path, reads: follow(path), at: 0 })
    }
    return undefined
  }

  // A cycle is reported where the document first reaches it, as the engines report one they meet while evaluating.
  for (; s.at < s.from.length; s.at++) {
    let found = enter(s.from[s.at])
    while (undefined === found && 0 < stack.length) {
      const top = stack[stack.length - 1]
      if (top.at < top.reads.length) {
        found = enter(top.reads[top.at++].to)
      }
      else {
        s.state.set(top.id, DONE)
        stack.pop()
      }
    }
    if (undefined !== found) {
      return found
    }
  }
  return undefined
}


// Each place's reads, the places that read each place, and the places read beneath each one, so that a generator's
// check walks back from what lies beneath its place instead of on from each of its sources.
function graph(root: any, starts: string[][], open?: Open, by?: By): Graph {
  const g: Graph = {
    root, open, by, reads: new Map(), made: new Map(), readers: new Map(), beneath: new Map(), led: new Map(),
    spent: false,
  }
  for (const from of starts) {
    for (const { to } of reads(g, from)) {
      const id = to.join('\u0000')
      if (!g.readers.has(id)) {
        for (let i = 0; i < to.length; i++) {
          add(g.beneath, to.slice(0, i).join('\u0000'), to)
        }
      }
      add(g.readers, id, from)
    }
  }
  return g
}


function add(map: Map<string, string[][]>, id: string, path: string[]): void {
  const at = map.get(id)
  if (undefined === at) {
    map.set(id, [path])
  }
  else {
    at.push(path)
  }
}


// What a place reads. A generator there whose source leads beneath the place reads what it makes, a cycle of its own
// until the results on the way are told: then what it makes reads the source, and each place beneath reads that.
function edges(g: Graph, path: string[]): Read[] {
  if (undefined === g.by) {
    return reads(g, path).concat(made(g, path).map((read) => ({ ...read, to: path })))
  }
  if (MADE === path[path.length - 1]) {
    return made(g, path.slice(0, -1))
  }
  const upto = path.map((_, i) => path.slice(0, i)).concat([path])
  return reads(g, path).concat(upto.flatMap((at) =>
    made(g, at).slice(0, 1).map(({ ref }) => ({ ref, to: [...at, MADE], took: [] }))))
}


// A generator a result holds is no source here: which one the data takes is still to say (ruling 139).
function made(g: Graph, path: string[]): Read[] {
  const id = path.join('\u0000')
  let out = g.made.get(id)
  if (undefined === out) {
    out = termsAt(g, path).flatMap((term) => sources(term.v, []))
      .flatMap((v) => unguarded(g, { v, took: [] }, undefined, true, []))
      .filter((read) => beneathFrom(g, path, read.to))
    g.made.set(id, out)
  }
  return out
}


function reads(g: Graph, path: string[]): Read[] {
  const id = path.join('\u0000')
  let out = g.reads.get(id)
  if (undefined === out) {
    const walk: Walk = { passed: [], seen: new Map(), count: 0 }
    out = termsAt(g, path, undefined === g.open ? undefined : walk).concat(walk.passed)
      .flatMap((term) => unguarded(g, term, undefined, false, []))
    g.reads.set(id, out)
  }
  return out
}


// The sources of the generators a term stands for at its own place.
function sources(v: any, out: any[]): any[] {
  if (true === v?.isFunc && MAKERS.has(v.funcname())) {
    out.push(v.peg[0])
  }
  else if (true === v?.isVal && true !== v.isMap && true !== v.isList &&
    true !== v.isRef && true !== v.isConstraint) {
    const kids: any[] = true === v.isFunc ?
      (RIDERS.has(v.funcname()) ? [v.peg[0]] : []) :
      Array.isArray(v.peg) ? v.peg : [v.peg]
    for (const k of kids) {
      sources(k, out)
    }
  }
  return out
}


// Whether a place, or one its names lead to, lies beneath `at`: the
// places that lead beneath `at` are found once for each `at`.
function beneathFrom(g: Graph, at: string[], from: string[]): boolean {
  if (at.length < from.length && under(at, from)) {
    return true
  }
  const id = at.join('\u0000')
  let led = g.led.get(id)
  if (undefined === led) {
    led = new Set<string>()
    const todo = [...(g.beneath.get(id) ?? [])]
    while (0 < todo.length) {
      const pid = (todo.pop() as string[]).join('\u0000')
      if (!led.has(pid)) {
        led.add(pid)
        for (const reader of g.readers.get(pid) ?? []) {
          todo.push(reader)
        }
      }
    }
    g.led.set(id, led)
  }
  return led.has(from.join('\u0000'))
}


// The place a reference names, or none where a call or a template's place decides it.
function target(ref: any, from: From): string[] | undefined {
  return true !== ref.absolute && null === from ? undefined : ref.plainRefPath(from)
}


// The terms at a place. Once the tree settles, a step reads through a path to what it names and through a `match` to
// its results.
function termsAt(g: Graph, path: string[], walk?: Walk, took: Took[] = []): Term[] {
  const bags = (term: Term): Term[] => unwrap(term, walk && g.open, g.by, walk?.passed).flatMap((u) => {
    if (undefined === walk || true !== u.v.isRef || !follows(g, walk, u)) {
      return [u]
    }
    const to = target(u.v, undefined)
    return undefined === to ? [] : termsAt(g, to, walk, u.took).flatMap(bags)
  })
  let at: Term[] = [{ v: g.root, took }]
  for (const step of path) {
    const terms = at.flatMap(bags)
    const holders = terms.filter(({ v }) => holds(v, step))
    const lands = undefined === walk || undefined === g.open ? [] : landed(g.open, terms, holders, step)
    const next = holders.map((h) => ({ ...h, v: h.v.peg[step] })).concat(lands)
    // A spread that is a path or a name meets each member (ruling 146), not a declared name. A settled tree holds it.
    if (undefined === walk && 0 < next.length && !terms.some(({ v }) => true === v.aliasKeys?.includes(step))) {
      next.push(...terms.filter(({ v }) => true === v.spread?.cj?.isRef).map(({ v, took }) => ({ v: v.spread.cj, took })))
    }
    at = next
  }
  return at
}


function holds(v: any, step: string): boolean {
  return true === v.isMap ? Object.prototype.hasOwnProperty.call(v.peg, step) :
    true === v.isList && /^(0|[1-9][0-9]*)$/.test(step) && +step < v.peg.length
}


// The spreads of the bags at a place, each as it stands on the member at a step, where one result of each choice holds
// both (ruling 165). A bag's own members have met its spread already unless it's `raw`, as a result writes it.
function landed(open: Open, bags: Term[], holders: Term[], step: string): Term[] {
  const { spread } = open
  if (undefined === spread || bags.some(({ v }) => true === v.aliasKeys?.includes(step))) {
    return []
  }
  const ways = (hs: Term[]): Term[] => apart(hs.map(({ took }) => ({ v: undefined, took })))
  const all = ways(holders)
  return apart(bags.filter(({ v }) => undefined !== v.spread?.cj).flatMap((bag) =>
    (true === bag.raw ? all : ways(holders.filter((h) => bag.v !== h.v)))
      .flatMap((h) => h.took.reduce((terms: Term[], { by, at }) => terms.flatMap((t) => take(t, by, at)), [bag]))
      .map(({ took }) => ({ v: spread(bag.v, step), took, raw: true }))))
}


// Each term by the fewest results it takes, which answer for more; past the limit, by those all its ways take.
function apart(terms: Term[]): Term[] {
  const within = (a: Term, b: Term): boolean => a.took.every((t) => b.took.some((u) => t.by === u.by && t.at === u.at))
  const kept = new Map<any, Term[]>()
  for (const term of terms) {
    const had = kept.get(term.v) ?? []
    if (!had.some((h) => within(h, term))) {
      const ways = had.filter((h) => !within(term, h)).concat(term)
      const took = LIMIT < ways.length ? term.took.filter((t) => ways.every((w) => within({ v: w.v, took: [t] }, w))) : []
      kept.set(term.v, LIMIT < ways.length ? [{ ...term, took }] : ways)
    }
  }
  return [...kept.values()].flat()
}


function follows(g: Graph, walk: Walk, term: Term): boolean {
  const under = term.took.map((t) => t.by + ':' + t.at).join()
  const seen = walk.seen.get(term.v) ?? new Set()
  walk.seen.set(term.v, seen)
  if (seen.has(under)) {
    return false
  }
  seen.add(under)
  g.spent ||= undefined !== g.by && LIMIT < ++walk.count
  return !g.spent
}


function unwrap(term: Term, open?: Open, by?: By, passed?: Term[]): Term[] {
  const { v, took } = term
  const opened = open?.match(v)
  if (undefined !== opened) {
    passed?.push(...(opened.own ? [] : opened.choice.map((c) => ({ v: c, took }))))
    return taken(term, opened, by).flatMap((r) => unwrap(r, open, by, passed))
  }
  if (true === v?.isConjunct && Array.isArray(v.peg)) {
    return v.peg.flatMap((t: any) => unwrap({ ...term, v: t }, open, by, passed))
  }
  return true === v?.isFunc && RIDERS.has(v.funcname()) && null != v.peg[0] ?
    unwrap({ ...term, v: v.peg[0] }, open, by, passed) : [term]
}


// The results a `match` stands for, each told as its choice's where the data still makes the choice.
function taken({ v, took }: Term, opened: Opened, by?: By): Term[] {
  return opened.results.map((r) => ({ v: r, took, raw: true })).flatMap((r, at) =>
    undefined === by || 0 === opened.choice.length ? [r] : take(r, by(v), at))
}


// A result as its choice's, or none where the way to it took another of them.
function take(term: Term, by: number, at: number): Term[] {
  const had = term.took.find((t) => by === t.by)
  return undefined === had ? [{ ...term, took: [...term.took, { by, at }].sort((a, b) => a.by - b.by) }] :
    at === had.at ? [term] : []
}


// Where a relative reference reads from: its own place, the one its call reads it from, or nowhere the walk can say.
type From = string[] | null | undefined


// The places a term reads with no key and no element between. Only a trial's count and branches are read, so
// `contains` keeps its member term and `rest` all but a cover's `if`, as the definition reads them.
function unguarded(g: Graph, term: Term, from: From, source: boolean, out: Read[]): Read[] {
  const { v, took } = term
  if (true !== v?.isVal || true === v.isMap || true === v.isList) {
    return out
  }
  if (true === v.isRef) {
    const to = target(v, from)
    return undefined === to ? out : (out.push({ ref: v, to, took }), out)
  }
  const opened = g.open?.match(v)
  if (undefined !== opened) {
    opened.choice.forEach((c: any) => unguarded(g, { v: c, took }, undefined === from ? v.path : from, source, out))
    taken(term, opened, g.by).forEach((r) => unguarded(g, r, from, source, out))
    return out
  }
  const kids: any[] = true === v.isConstraint ? trialArgs(v) :
    true === v.isFunc ? callArgs(v, source) :
      Array.isArray(v.peg) ? v.peg : [v.peg]
  const call = true === v.isConstraint || true === v.isFunc
  const asked: any[] = true === v.isMatchFunc ? v.choice() : kids
  kids.forEach((k: any, i: number) => {
    const result = !asked.includes(k)
    // What a condition in a source reads from its child is still to be refused beneath the place (ruling 141).
    const unread = result && undefined === g.open || source && landsElsewhere(v, i)
    const at = !call || null === from ? from : unread ? null : argPlace(v, i, from ?? v.path)
    const terms = result && undefined !== g.by ? take({ v: k, took }, g.by(v), i) : [{ v: k, took }]
    terms.forEach((t) => unguarded(g, t, at, source, out))
  })
  return out
}


// Which result a `match` in a source takes is evaluation's to say, so there the check reads its subject alone.
function callArgs(v: any, source: boolean): any[] {
  const name = v.funcname()
  return 'path' === name ? [] : source && 'match' === name ? v.peg.slice(0, 1) : v.peg
}


function trialArgs(v: any): any[] {
  const atom = v.pending?.atom
  const args: any[] = v.pending?.args ?? []
  return [
    ...('contains' === atom ? args.slice(1) :
      'rest' === atom ? args.slice(1).filter((c: any) => true === c?.isMap)
        .map((c: any) => c.peg.if) : args),
    ...v.musts.map((m: any) => m.v),
  ]
}


// Every place the document writes, in the order it writes them. An `idle` one holds a literal, a map or a list, so it
// reads nothing, unless it's a member of a place in `spread`, where a path spread over the members meets it.
type Places = { all: string[][], idle: boolean[], spread: Set<string>, stands: Map<string, Term[]> }

// Once the tree settles, `bags` is all that stands at the place, and `terms` what is still to be walked, once each.
function positions(terms: Term[], open?: Open, path: string[] = [],
  out: Places = { all: [], idle: [], spread: new Set(), stands: new Map() }, bags?: Term[]): Places {
  const walked = terms.flatMap((t) => unwrap(t, open))
  const beside = bags ?? walked
  for (const bag of walked) {
    const { v } = bag
    if (true === v.isMap || true === v.isList) {
      if (true === v.spread?.cj?.isRef) {
        out.spread.add(path.join('\u0000'))
      }
      for (const k of Object.keys(v.peg)) {
        const { isMap, isList, isScalar } = v.peg[k]
        out.all.push([...path, k])
        out.idle.push(true === isMap || true === isList || true === isScalar)
        const own = { ...bag, v: v.peg[k] }
        const at = [...path, k]
        const id = at.join('\u0000')
        let stand = out.stands.get(id)
        const over: Term[] = []
        if (undefined !== open && undefined === stand) {
          const holders = beside.filter((b) => holds(b.v, k))
          over.push(...landed(open, beside, holders, k))
          stand = holders.map((h) => ({ ...h, v: h.v.peg[k] })).concat(over).flatMap((t) => unwrap(t, open))
          out.stands.set(id, stand)
        }
        positions([own, ...over], open, at, out, stand)
      }
    }
  }
  return out
} /* node:coverage ignore next 6 */


export {
  aliasCycle,
  resultCycle,
}
