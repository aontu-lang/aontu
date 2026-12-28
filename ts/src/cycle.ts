/* Copyright (c) 2026 Richard Rodger, MIT License */


import type { Val } from './type'

import { makeNilErr } from './err'
import { trialMeet } from './val/admission'
import { bagMembers } from './val/members'
import { packMembers } from './val/PackFuncVal'
import { fillPlace } from './val/PlaceVal'
import { argPlace, landsElsewhere, placed, walked } from './val/PrefVal'
import { top } from './val/top'
import { walkVals } from './walk'


// A step into one of these reads through to what its first argument holds.
const RIDERS = new Set(['hide', 'type', 'meta', 'deprecate', 'ident', 'close', 'open'])
const HOLDERS = new Set([...RIDERS, 'copy', 'move', 'pref', 'super'])

// The members of a place wait for nothing these read: a check, an annotation, an address, a position, and a `maybe()`.
const ASKS = new Set(['acyclic', 'inverse', 'relate', 'path', 'gen', 'key', 'index', 'outer', 'maybe'])

// A generator merges what it makes into its own place, so its source is read before any member there (ruling 134).
const MAKERS = new Set(['pack', 'each', 'apply', 'emit'])

// Before the index of an element that leaves its list, where no path leads.
const LEFT = '\u0001'

const OPEN = 1
const DONE = 2

// What a value holds: a reference, a path among them, a template with a path in it, and of a name, a choice.
const REF = 1
const PATH = 2
const LANDS = 4
const PICKS = 8


// The searches one knot of places takes, and the places one waits for: past either, the first cycle found stands.
const LIMIT = 1000

// The ways to a place or to what stands there that are told apart, and how much further down than it one may lead.
const WAYS = 100
const DEEPER = 32


// An arm of a choice or a result of a `match` on the way to a term or a read: the choice it is of, and which one it is.
type Took = { by: number, at: number }

// Which result a `match` takes is evaluation's to say, so before it a cycle that takes one is refused only where the
// document writes all it passes. What anything else gives counts as the other side of one more choice.
const RESULT: Took = { by: -1, at: 0 }
const GIVEN: Took = { by: -1, at: 1 }

// The names a term is read through, the last one first. One without a key parts those at a place from those above it.
type Via = { key?: string, up?: Via, n: number }

// A term at a place: `again` below a name it's read through once more, `inner` in an arm, a default, a call or a name,
// `called` in a call that isn't a generator's source, `more` by a further way to what stands there already, `raw` in a
// result still to be taken or in a template, where no spread has met a member yet, `laid` in a template, `use` its uses
// of names, and the arguments it `asks` for, where the others stand as terms of their own.
type Term = {
  v: any, took: Took[], via?: Via, again: boolean, made: boolean, inner?: boolean, called?: boolean, more?: boolean,
  raw?: boolean, laid?: boolean, use?: string, asks?: number[], steps?: Ways & { on?: number }
}

// The members a place surely has for a spread, those one has yet to meet, and a source's for `pack`, a list's strings,
// or `each`. A term leaves one out in the arms of `hid`, or, where it `moves` them, any. `unsure`: there could be more.
type Mode = 'steps' | 'unmet' | 'texts' | 'items'
type Ways = Map<string, Took[][]>
type Steps = Ways & { on?: number, hid: Ways, moves: boolean, unsure: boolean }

// What stands at a place: the terms that read something or have members, and the arms the others stand in. `above`
// holds the places above it whose terms give members of their own.
type Place = {
  path: string[], terms: Term[], bare: Took[][], above: Place[],
  on?: number, steps?: Steps, texts?: Steps, items?: Steps, unmet?: Steps, hands?: Read[], leads?: Leads
}

// The terms that paths lead to, by value, each with the arms that do.
type Leads = { terms: Map<any, { t: Term, ways: Took[][] }>, on?: number }

// A place read: by which reference, in a term at which place, whether a generator there hands it to its members, and
// whether the places beneath that one read what stands beneath it (`on`).
type Read = { ref: any, to: string[], took: Took[], at: string[], made: boolean, on?: boolean }

type Follow = (path: string[]) => Read[]

type Frame = { id: string, path: string[], reads: Read[], at: number }

// A search from each place of `from` in turn, now at the place `at`: `state` holds the places read to the end.
type Search = { from: string[][], at: number, state: Map<string, number> }

// What a `match` still to be made at a place stands for: the results it could take, what it chooses by, the arguments
// that `asks` for, and whether the tree has `said` what that reads.
type Opened = { results: any[], choice: any[], asks: number[], said: boolean }

// How a search reads a settled tree: what a `match` opens to at a place, a generator's members, its template with the
// one it's handed, and whether a waiting spread `lands`: not beside data, whose members close no cycle of the schema's.
type Open = {
  match: (v: any, at: string[]) => Opened
  members: (v: any, at: string[]) => Map<string, any>
  hand: (v: any, at: string[], step: string) => any
  lands: boolean
}

type By = (v: any, at: string[], use?: string) => number

// A way to what stands at a place: the place it has come to, the arms it takes, and the way it comes `from`.
type Way = { path: string[], took: Took[], from: number }

// `kept` for a table an `emit` takes by name: evaluation leaves its body as written, to be read where it's used.
type Name = { bodies: any[], holds: number, climbs: boolean, uses: Set<string>, kept: boolean }

// `plain` is the graph with the choices not told apart, `ways` the arms in which something stands at a place, `stands`
// whether anything does, `gone` whether it could be absent, `lacks` whether anything could, `deep` how far down a path
// may lead, `far` the steps left for that, and `kept` what lists hold.
type Graph = {
  root: any
  open?: Open
  by?: By
  plain?: Graph
  names: Map<string, Name>
  holds: Map<any, number>
  places: Map<string, Place>
  reads: Map<string, Read[]>
  ways: Map<string, Took[][]>
  stands: Map<string, boolean>
  gone: Map<string, boolean>
  lacks?: boolean
  deep?: number
  far: number
  kept: Map<any, any>
  left: number
  on: number
  low: number
  loose: (() => unknown)[]
}


// THE ALIAS-CYCLE RULE (decisions 1, 2 and 7 of sketch/DEFINITION.0.md section 7): a name or a path that reaches
// itself with no key and no element between has no finite derivation, so it is refused before evaluation instead of by
// a budget. A name is a path from the root, so one graph holds both, and a step into a member is the guard. An arm of a
// choice that closes a cycle refuses the document (ruling 139).
function aliasCycle(ctx: any, root: Val): Val | undefined {
  const found = closed(ctx, root)
  if (undefined !== found) {
    const nil: any = makeNilErr(ctx, 'path_cycle', found.ref)
    nil.path = asWritten(found.at)
    return nil
  }
  return undefined
}


// Once the tree settles, the paths still in it are searched again, with what evaluation has made. A `match` the schema
// leaves to the data stands for every result the data could take, so a cycle one of them closes, or what it chooses by,
// is the schema's error, whatever the data (ruling 142). One the schema settles, wherever another's result holds it,
// stands for the result it takes.
function resultCycle(ctx: any, res: Val): void {
  const known = new Map<string, any>()
  // What reads alike at a place is one value there, so that a choice in it is one choice.
  const alike = (v: any, from: string[], what: string, make: (at: string[]) => any): any => {
    const at = asWritten(from)
    const id = v.id + idOf(at) + ' ' + what
    known.has(id) || known.set(id, make(at))
    return known.get(id)
  }
  const members = (v: any, at: string[]): Map<string, any> => alike(v, at, 'members', (at) => membersOf(ctx, v, at))
  const found = closed(ctx, res, {
    members,
    match: (v, at) => alike(v, at, 'match', (at) => {
      const match = idOf(at) === idOf(v.path) ? v : placed(v, ctx, at)
      // The data supplies what one reads at its own place.
      const taken: any = match.readsOwn() ? undefined : match.settledOn(ctx)
      if (undefined !== taken) {
        return { results: taken.isNil ? [] : [taken], choice: [], asks: [], said: true }
      }
      const choice: any[] = match.choice()
      return {
        results: match.results(ctx), choice, asks: choice.map((k) => match.peg.indexOf(k)),
        said: choice.every((k) => says(res, k))
      }
    }),
    hand: (v, at, step) => {
      const member = members(v, at).get(asWritten([step])[0])
      return undefined === member ? v.peg[1] : alike(v, at, '=' + member.canon, () => fillPlace(v.peg[1], member, ctx))
    },
    lands: null == ctx._ownroot,
  })
  if (undefined !== found) {
    makeNilErr(ctx, 'path_cycle', found.ref).path = asWritten(found.at)
  }
}


// The members a generator hands its template, by the step each lands at: those the schema settles.
function membersOf(ctx: any, call: any, at: string[]): Map<string, any> {
  const from = Object.assign(ctx.clone({ err: [], path: at, collect: true }),
    { untaken: undefined, taken: new Map(), argsnap: true })
  const source = trialMeet(from, placed(call.peg[0], from, at), top())
  const all: any = true === call.isApplyFunc ? [{ key: '', val: source }] :
    true === call.isPackFunc ? packMembers(from, source, undefined) :
      bagMembers(source, from)?.map(({ val }, i) => ({ key: '' + i, val }))
  return new Map((Array.isArray(all) ? all : [])
    .filter(({ val }) => true === val.done && true !== val.isNil && true !== val.isAbsent)
    .map(({ key, val }) => [key, val]))
}


// Whether a tree holds what a value reads, a kind the data fills too.
function says(root: any, value: any): boolean {
  return !has(value, (v) => {
    const to = true === v.isRef ? v.plainRefPath() : undefined
    const at = undefined === to ? undefined : walked(root, to)
    return true === v.isRef ? 0 !== at?.[1].length || true !== at[0].done : readsMember(v)
  })
}


function has(value: any, is: (v: any) => boolean): boolean {
  let out = false
  walkVals(value, (v: any) => !(out ||= is(v)), new Set())
  return out
}


function selects(v: any): boolean {
  return true === v.isMatchFunc && true !== v.done
}


function readsMember(v: any): boolean {
  return true === v.isPlace || true === v.isOuterFunc
}


// The read a cycle is refused at, if any. No data takes more than one arm of a choice, or more than one result of a
// `match`, so a cycle that has to is none (decision 158): where there is one, it's looked for again with the choices
// told apart.
function closed(ctx: any, root: any, open?: Open): Read | undefined {
  const g = graph(root, open, undefined, ctx._tableNames)
  if (0 === (holds(g, root) & REF)) {
    return undefined
  }
  const found = cycleIn({ from: starts(g), at: 0, state: new Map() }, (path) => reads(g, path))
  if (undefined === found) {
    return undefined
  }
  const told = { ...graph(root, open, teller(ctx), ctx._tableNames), plain: g }
  const cycle = agreeing(starts(told), (path) => reads(told, path)) ?? (0 > told.left ? found : undefined)
  const at = cycle?.find((frame) => followed(frame).made) ?? cycle?.[0]
  return undefined === at ? undefined : followed(at)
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
  const readers = new Map<string, string[][]>([[at.join('\u0000'), []]])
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


// Numbers the choice a value makes at a place: a disjunction's by the value and the place, a `match`'s by what it
// chooses by as written, each path spelled from the root, so that those spelled alike take the same result. What reads
// otherwise elsewhere, a template's path too, ties it to its own place.
function teller(ctx: any): By {
  const known = new Map<any, Map<string, number>>()
  const keys = new Map<string, number>()
  let next = 0
  return (v, at, use = '') => {
    const seen = known.get(v) ?? new Map<string, number>()
    known.set(v, seen)
    const id = idOf(at) + use
    let by = seen.get(id)
    if (undefined === by) {
      const key = true === v.isMatchFunc ? choiceOf(ctx, v, at) : undefined
      by = keys.get(key ?? '') ?? next++
      undefined === key || keys.set(key, by)
      seen.set(id, by)
    }
    return by
  }
}


function choiceOf(ctx: any, match: any, at: string[]): string {
  let own = false
  const spelt = match.asked().map((arg: any) => {
    const copy = placed(arg, ctx, at)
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
  return JSON.stringify([spelt, own ? at : []])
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


function add(map: Map<string, string[][]>, id: string, path: string[]): void {
  const at = map.get(id)
  if (undefined === at) {
    map.set(id, [path])
  }
  else {
    at.push(path)
  }
}


function graph(root: any, open?: Open, by?: By, tables?: Set<string>): Graph {
  return {
    root, open, by, names: namesOf(root, tables), holds: new Map(), places: new Map(), reads: new Map(),
    ways: new Map(), stands: new Map(), gone: new Map(), kept: new Map(), left: 100 * LIMIT, far: 100 * LIMIT, on: 0,
    low: Infinity, loose: []
  }
}


// What is asked for on the way to itself isn't whole yet: `low` is the outermost such one, by how deep it's built.
function asked<T extends { on?: number }>(g: Graph, what: T): T {
  g.low = Math.min(g.low, what.on ?? g.low)
  return what
}


// Ends the building of something. What was built from one that wasn't whole yet is forgotten once that one is.
function whole<T extends { on?: number }>(g: Graph, what: T, forget: () => unknown): T {
  g.on--
  if (g.low < g.on) {
    g.loose.push(forget)
  }
  else {
    g.loose.splice(0).forEach((forget) => forget())
    g.low = Infinity
  }
  what.on = undefined
  return what
}


// Whether a place no walk down the document reaches, or a name's use, is still to be paid for: a chain of names or of
// paths can lead to ever more of them.
function pays(g: Graph, cost: number): boolean {
  g.left -= cost
  return 0 <= g.left
}


// Whether a search that tells the choices apart has taken all its steps: the first cycle found stands then.
function spent(g: Graph): boolean {
  return undefined !== g.by && 0 > g.left
}


function idOf(path: string[]): string {
  return path.map((step) => '\u0000' + step).join('')
}


// The names a document declares, with what their bodies hold, through the names they use too, and whether one holds a
// relative path that leads out of it, which reads otherwise at each use.
function namesOf(root: any, tables?: Set<string>): Map<string, Name> {
  const names = new Map<string, Name>()
  const roots = (v: any): any[] => true === v.isMap ? [v] : true === v.isConjunct ? v.peg.flatMap(roots) : []
  for (const m of roots(root)) {
    for (const key of m.aliasKeys) {
      const kept = true === tables?.has(key)
      const name = names.get(key) ?? { bodies: [], holds: 0, climbs: false, uses: new Set(), kept }
      name.bodies.push(m.peg[key])
      names.set(key, name)
    }
  }
  names.forEach((name, key) => name.bodies.forEach((body) => {
    name.holds |= survey(name, body, [key])
  }))
  const users = new Map<string, string[]>()
  names.forEach((name, key) => name.uses.forEach((use) => users.set(use, [...(users.get(use) ?? []), key])))
  const todo = [...names.keys()]
  while (0 < todo.length) {
    const key = todo.pop() as string
    const { holds, climbs } = names.get(key) as Name
    for (const user of users.get(key) ?? []) {
      const name = names.get(user) as Name
      const more = name.holds | holds
      if (more !== name.holds || climbs && !name.climbs) {
        Object.assign(name, { holds: more, climbs: climbs || name.climbs })
        todo.push(user)
      }
    }
  }
  return names
}


function survey(name: Name, v: any, at: string[]): number {
  if (true === v.isRef) {
    const key = v.aliasKey
    if (undefined !== key) {
      name.uses.add(key)
      return REF
    }
    name.climbs ||= true !== v.absolute && leadsOut(v, at)
    return REF | PATH
  }
  let out = true === v.isDisjunct || selects(v) ? PICKS : 0
  for (const [kid, place] of parts(v, at)) {
    out |= survey(name, kid, place)
  }
  for (const kid of templates(v)) {
    const held = survey(name, kid, [...at, '&'])
    out |= 0 === (held & PATH) ? held : held | LANDS
  }
  return out
}


// Whether a relative path in a name's body at `at` names a place outside the name's own.
function leadsOut(ref: any, at: string[]): boolean {
  return (undefined === ref.froot || ref.froot.includes('&')) && ref.plainRefPath(at)?.[0] !== at[0]
}


// The values one holds, each with the place it stands at, its templates aside.
function parts(v: any, at: string[]): [any, string[]][] {
  const kids: [any, string[]][] = true === v.isMap ? Object.keys(v.peg).map((k) => [v.peg[k], [...at, k]]) :
    true === v.isList ? v.peg.map((e: any, i: number) => [e, [...at, '' + i]]) :
      true === v.isConstraint ? trialArgs(v).map((k) => [k, at]) :
        true === v.isFunc ? v.peg.flatMap((k: any, i: number) => templates(v).includes(k) ? [] :
          [[k, argPlace(v, i, at) ?? [...at, '&']]]) :
          (Array.isArray(v.peg) ? v.peg : [v.peg]).map((k: any) => [k, at])
  return kids.filter(([k]) => true === k?.isVal)
}


// What a value lands on members: a spread's, or that of a `pack` or an `each` that names no key of its own.
function templates(v: any): any[] {
  return true === v.isMap || true === v.isList ? (null == v.spread?.cj ? [] : [v.spread.cj]) :
    (true === v.isPackFunc || true === v.isEachFunc) && 2 === v.peg.length ? [v.peg[1]] : []
}


function holds(g: Graph, v: any): number {
  // A default is done while the call in it waits, and so is a map around it.
  if (true === v.isScalar ||
    undefined !== g.open && true === v.done && (true === v.isFunc || true === v.isConstraint)) {
    return 0
  }
  let out = g.holds.get(v)
  if (undefined === out) {
    if (true === v.isRef) {
      out = REF | (undefined === v.aliasKey ? PATH : g.names.get(v.aliasKey)?.holds ?? 0)
    }
    else {
      out = 0
      for (const [kid] of parts(v, [])) {
        out |= holds(g, kid)
      }
      for (const kid of landing(g, v)) {
        const held = holds(g, kid)
        out |= 0 === (held & PATH) ? held : held | LANDS
      }
    }
    g.holds.set(v, out)
  }
  return out
}


// The arms both readings take together, in the order of their choices, or none where they part on one.
function both(a: Took[], b: Took[]): Took[] | undefined {
  const out: Took[] = []
  let i = 0
  for (const t of b) {
    while (i < a.length && a[i].by < t.by) {
      out.push(a[i++])
    }
    if (i < a.length && a[i].by === t.by && a[i++].at !== t.at) {
      return undefined
    }
    out.push(t)
  }
  return i === out.length ? a : [...out, ...a.slice(i)]
}


// Each of these ways with the arms already taken, where the two agree. What the document writes has one way to it, so a
// further one is paid for, and a long one.
function along(g: Graph, took: Took[], ways: Took[][]): Took[][] {
  return ways.flatMap((way, i) => {
    const cost = (0 < i ? 1 : 0) + (way.length >> 2)
    const on = 0 === cost || pays(g, cost) ? both(took, way) : undefined
    return undefined === on ? [] : [on]
  })
}


function arm(g: Graph, took: Took[], v: any, at: string[], i: number, use?: string): Took[] | undefined {
  return undefined === g.by ? took :
    both(took, [...(undefined === g.open && true === v.isMatchFunc ? [RESULT] : []), { by: g.by(v, at, use), at: i }])
}


function given(g: Graph, took: Took[]): Took[] {
  return undefined === g.by || undefined !== g.open ? took : both(took, [GIVEN]) as Took[]
}


// What stands at a place, from what stands at the place above it. A name's own place lies in no other.
function place(g: Graph, path: string[]): Place {
  const id = idOf(path)
  const had = g.places.get(id)
  if (undefined !== had) {
    return asked(g, had)
  }
  const out: Place = { path, terms: [], bare: [], above: [], on: g.on++ }
  g.places.set(id, out)
  const name = 1 === path.length ? g.names.get(path[0]) : undefined
  const up = 0 === path.length || undefined !== name ? undefined : place(g, path.slice(0, -1))
  const given: Term[] = undefined !== up ? members(g, up, path[path.length - 1]) :
    (name?.bodies ?? [g.root]).map((v) => ({ v, took: [], via: within(undefined, path[0]), again: false, made: false }))
  given.forEach((t) => stand(g, out, t))
  openNames(g, out)
  openPaths(g, out)
  out.above = undefined === up ? [] : up.terms.some((t) => gives(g, t)) ? [...up.above, up] : up.above
  return whole(g, out, () => g.places.delete(id))
}


// Adds what a term stands for at a place: a meet's terms, what a rider or a default holds, each arm of a choice, and
// once the tree settles, each result of a `match` that waits.
function stand(g: Graph, at: Place, t: Term): void {
  const { v } = t
  if (true === t.more && !pays(g, 1)) {
    return
  }
  const opened = opens(g, v, at.path, t.laid)
  const asks: number[] = [...opened?.asks ?? []]
  if (undefined !== opened) {
    opened.results.forEach((r, i) => {
      const took = 0 === opened.choice.length ? t.took : arm(g, t.took, v, at.path, i, t.use)
      undefined === took || stand(g, at, { ...t, v: r, took, raw: true })
    })
  }
  else if (true === v.isConjunct) {
    for (const k of v.peg) {
      stand(g, at, { ...t, v: k })
    }
  }
  else if (true === v.isDisjunct) {
    for (let i = 0; i < v.peg.length; i++) {
      const took = arm(g, t.took, v, at.path, i, t.use)
      undefined === took || stand(g, at, { ...t, v: v.peg[i], took, inner: true })
    }
  }
  else if (true === v.isPref) {
    stand(g, at, { ...t, v: v.peg, inner: true })
  }
  else if (true === v.isFunc && true === v.peg[0]?.isVal && (HOLDERS.has(v.funcname()) || true === v.isFilterFunc ||
    true === v.isMaybeFunc && true !== held(v.peg[0]).isRef)) {
    const call = !RIDERS.has(v.funcname())
    const made = t.made || true === v.isFilterFunc
    stand(g, at, { ...t, v: v.peg[0], made, inner: t.inner || call, called: t.called || call && !made })
    v.peg.forEach((_: any, i: number) => 0 < i && asks.push(i))
  }
  else if (true === v.isApplyFunc && true === v.peg[1]?.isVal) {
    // A call on an absent argument is no call.
    if (!lacks(g, v.peg[0], at.path) || true === g.open?.members(v, at.path).has('')) {
      stand(g, at, {
        ...t, v: handedTo(g, v, at.path, ''), inner: true, called: t.called || !t.made, laid: true
      })
    }
    asks.push(0)
  }
  else if (true === v.isMap || true === v.isList || 0 < templates(v).length || 0 !== holds(g, v)) {
    at.terms.push(t)
  }
  else if (true !== v.isAbsent && true !== v.isNil) {
    at.bare.push(t.took)
  }
  0 < asks.length && 0 !== holds(g, v) && at.terms.push({ ...t, asks })
}


// A template's `match` is left to evaluation where it chooses by what the tree doesn't say yet.
function opens(g: Graph, v: any, at: string[], laid?: boolean): Opened | undefined {
  const opened = selects(v) ? g.open?.match(v, at) : undefined
  return true === laid && false === opened?.said ? { ...opened, results: [] } : opened
}


function handedTo(g: Graph, v: any, at: string[], step: string): any {
  return undefined === g.open || !has(v.peg[1], readsMember) ? v.peg[1] : g.open.hand(v, at, step)
}


function held(v: any): any {
  return true === v?.isFunc && HOLDERS.has(v.funcname()) ? held(v.peg[0]) : v
}


function within(up?: Via, key?: string): Via | undefined {
  return undefined === key && undefined === up?.key ? up : { key, up, n: 1 + (up?.n ?? 0) }
}


// How many places up a term is read through a name, 0 for its own place.
function through(via: Via | undefined, key: string): number | undefined {
  let up = 0
  for (; undefined !== via; via = via.up) {
    if (key === via.key) {
      return up
    }
    up += undefined === via.key ? 1 : 0
  }
  return undefined
}


// A name's body is read at the name's own place, and here as well where it reads otherwise here: where a path in it
// leads out of it, or into what another term writes, or a template in it lands on what one does.
function openNames(g: Graph, at: Place): void {
  const { terms } = at
  const named = (t: Term): Name | undefined => true === t.v.isRef ? g.names.get(t.v.aliasKey) : undefined
  const due = terms.some((t, i) => {
    const name = named(t)
    return undefined !== name && (name.climbs || name.kept || picks(g, name, at.path) || 0 !== (name.holds & PATH) &&
      terms.some((o, j) => i !== j && (0 !== (name.holds & LANDS) || 0 !== (holds(g, o.v) & PATH))))
  })
  for (let i = 0; due && i < terms.length; i++) {
    const t = terms[i]
    const name = named(t)
    const key = t.v.aliasKey
    const up = through(t.via, key)
    const own = undefined !== name && picks(g, name, at.path)
    if (undefined !== name && 0 !== up && pays(g, at.path.length + 1 + ((t.via?.n ?? 0) >> 8))) {
      const more = {
        ...t, via: within(t.via, key), again: t.again || undefined !== up, inner: true, called: true,
        use: own ? [t.use, g.by?.(t.v, at.path, t.use)].join() : t.use, raw: t.raw || undefined !== g.open
      }
      name.bodies.forEach((body) => stand(g, at, { ...more, v: body }))
      own && terms.splice(i--, 1)
    }
  }
}


// A path or a name that a settled tree still holds leads to what waits, which has yet to meet what stands beside it: so
// it stands here too, for a template in it to land on that, but not again below itself (ruling 165).
function openPaths(g: Graph, at: Place): void {
  if (true !== g.open?.lands || 0 === (holds(g, g.root) & LANDS)) {
    return
  }
  const give = at.terms.filter(({ v, asks }) => undefined === asks &&
    (true === v.isRef || true === v.isFunc || 0 < Object.keys(written(g, v)).length))
  const out: Leads = { terms: new Map() }
  for (const t of 1 < give.length ? give : []) {
    const name = t.v.aliasKey
    const opened = undefined !== name && give.some((o) => 0 === through(o.via, name))
    const to = true === t.v.isRef && !opened ? target(g, t.v, at.path) : undefined
    undefined === to || leading(g, to).terms.forEach(({ t: o, ways }, v) => {
      const key = '#' + v.id
      undefined === through(t.via, key) &&
        lead(g, out, { ...o, via: within(t.via, key), made: t.made || o.made, raw: true, more: true }, t.took, ways)
    })
  }
  out.terms.forEach(({ t, ways }) => ways.forEach((took) => at.terms.push({ ...t, took })))
}


function lead(g: Graph, to: Leads, t: Term, took: Took[], ways: Took[][]): void {
  const had = to.terms.get(t.v) ?? { t, ways: [] }
  to.terms.set(t.v, had)
  follows(g, 1) && along(g, took, ways).forEach((on) => had.ways = widened(had.ways, on))
}


// The maps and lists that hold a path which a path to a place leads to: those there, and those the paths there, and
// above, lead on to.
function leading(g: Graph, path: string[]): Leads {
  const at = place(g, path)
  if (undefined !== at.leads) {
    return asked(g, at.leads)
  }
  const out: Leads = at.leads = { terms: new Map(), on: g.on++ }
  const next = [...at.terms.filter((t) => true === t.v.isRef && undefined === t.asks)
    .map((t) => ({ to: target(g, t.v, path), took: t.took })), ...beyond(g, path).next]
  at.terms.forEach((t) => (true === t.v.isMap || true === t.v.isList) && 0 !== (holds(g, t.v) & PATH) &&
    lead(g, out, t, [], [t.took]))
  // A path that leads into its own place leads ever further down, so a place further down than the last costs more.
  const deep = g.deep ??= Math.min(100, deepest(g.root))
  for (const { to, took } of LIMIT < g.on ? [] : next) {
    if (undefined !== to && to.length <= deep && follows(g, path.length < to.length ? 100 : 1)) {
      leading(g, to).terms.forEach(({ t, ways }) => lead(g, out, t, took, ways))
    }
  }
  return whole(g, out, () => at.leads = undefined)
}


function follows(g: Graph, cost: number): boolean {
  g.far -= cost
  return 0 <= g.far
}


function deepest(root: any): number {
  let out = 0
  walkVals(root, (v: any) => {
    out = Math.max(out, true === v.isRef ? v.path.length + v.peg.length : 0)
    return true
  }, new Set())
  return out
}


// Whether a name holds a choice, which the search tells apart at each use of it: its body stands there in its place.
// With half the steps spent, it's read at the name's own place alone, as it is on the way there.
function picks(g: Graph, name: Name, at: string[]): boolean {
  return undefined !== g.by && 0 !== (name.holds & PICKS) && !g.names.has(at[0]) && g.left > 50 * LIMIT
}


// What stands at a member: what each term of the place writes there, and its template where one of them does.
function members(g: Graph, up: Place, step: string): Term[] {
  const out: Term[] = []
  for (const t of up.terms) {
    const { v } = t
    const add = (kid: any, took: Took[], inner = t.inner, more = t.more, laid = t.laid): void => {
      out.push({
        v: kid, took: inner ? given(g, took) : took, via: within(t.via), again: t.again, made: false, more, use: t.use,
        raw: t.raw || laid, laid
      })
    }
    const kids = written(g, v)
    if (Object.prototype.propertyIsEnumerable.call(kids, step)) {
      add(kids[step], t.took)
    }
    for (const kid of landing(g, v)) {
      along(g, t.took, landsOn(g, up, t).get(step) ?? [])
        .forEach((on, i) => add(true === v.isFunc ? handedTo(g, v, up.path, step) : kid, on,
          t.inner || true !== kid.isRef, t.more || 0 < i, true))
    }
  }
  return out
}


// What a map or list holds, by step. No index leads to an element that leaves its list, nor to or past one that could.
function written(g: Graph, v: any): any {
  if (true !== v.isList) {
    return true === v.isMap ? v.peg : []
  }
  let out = g.kept.get(v)
  if (undefined === out) {
    const at: any = out = {}
    let to = 0
    let sure = true
    v.peg.forEach((e: any, i: number) => {
      const leaves = marked(e)
      sure &&= leaves || true === e.isPref || undefined !== g.open || !marked(e, true)
      at[leaves || !sure ? LEFT + i : '' + to++] = e
    })
    g.kept.set(v, out)
  }
  return out
}


function asWritten(path: string[]): string[] {
  return path.map((step) => LEFT === step[0] ? step.slice(1) : step)
}


function landing(g: Graph, v: any): any[] {
  return true === v.isFunc || false !== g.open?.lands ? templates(v) : []
}


// The members a template lands on. In a settled tree a spread has met those beside it, but none that waits, and one a
// waiting `match` holds has met none (ruling 165).
function landsOn(g: Graph, at: Place, t: Term): Ways {
  return true === t.v.isFunc ? madeBy(g, at.path, t) :
    stepsAt(g, at, undefined === g.open || true === t.raw ? 'steps' : 'unmet')
}


// Adds a way, unless one of those known takes no arm it doesn't. Past the limit any arms do.
function widened(ways: Took[][], took: Took[]): Took[][] {
  return ways.some((t) => took === both(took, t)) ? ways : WAYS > ways.length ? [...ways, took] : [[]]
}


function noted(steps: Ways, step: string, took: Took[]): void {
  steps.set(step, widened(steps.get(step) ?? [], took))
}


function stepsAt(g: Graph, at: Place, mode: Mode): Steps {
  const had = at[mode]
  if (undefined !== had) {
    return asked(g, had)
  }
  const out: Steps = Object.assign(new Map(), { on: g.on++, hid: new Map(), moves: false, unsure: false })
  at[mode] = out
  // A longer chain of places that rest on each other takes all the steps, since the walk nests once for each.
  if (LIMIT < g.on) {
    g.left = -1
  }
  else {
    const terms = at.terms.filter((t) => undefined === t.asks)
    const moves = terms.filter((t) => stepsOf(g, at.path, t, mode, out))
    out.moves = 0 < moves.length
    const met = moves.flatMap((t) => along(g, t.took, terms.filter((o) => o !== t).map((o) => o.took)))
      .reduce(widened, [])
    undefined === g.by || out.forEach((ways, step) => {
      const off = [...met, ...out.hid.get(step) ?? []]
      const clear = ways.filter((way) => off.every((by) => undefined === both(way, by)))
      0 < clear.length ? out.set(step, clear) : out.delete(step)
    })
  }
  return whole(g, out, () => at[mode] = undefined)
}


// Notes the members a term surely writes: none that could be absent or stands beneath a `filter`, nor in a source one
// that is optional or could be hidden. An element after one that could leave has no place, but a path counts an absent
// one. Says whether the term could leave out or move the members of those it's met with, as a spread's mark could.
function stepsOf(g: Graph, path: string[], t: Term, mode: Mode, out: Steps): boolean {
  const { v } = t
  const took = t.inner ? given(g, t.took) : t.took
  const list = true === v.isList || true === v.isEachFunc
  const source = 'texts' === mode || 'items' === mode
  const met = 'unmet' === mode && true !== t.raw && (true === v.isMap || true === v.isList)
  const veils = source && true !== v.isFunc && templates(v).some((k) => marked(k, true))
  let moves = veils
  const write = (step: string, val: any, ways: Took[][], optional: boolean = false): boolean => {
    const hides = (list || source) && marked(val, true) || lacks(g, val, [...path, step])
    const sure = !(hides || veils || t.made || optional)
    out.unsure ||= !sure
    moves ||= list && !sure
    sure && !met && ways.forEach((way) => noted(out, step, way))
    hides && !list && ways.forEach((way) => noted(out.hid, step, way))
    return sure
  }
  if (true === v.isMap) {
    Object.keys(v.peg).forEach((k) =>
      v.aliasKeys.includes(k) || write(k, v.peg[k], [took], source && v.optionalKeys.includes(k)))
  }
  else if (true === v.isList) {
    let to = 0
    let moved = false
    Object.values(written(g, v)).forEach((e: any, i: number) => {
      const sure = ('texts' !== mode || true === e.isString) && write('texts' === mode ? e.peg : '' + to, e, [took])
      to += sure || true === e.isNil ? 1 : 0
      moved ||= marked(e, true)
      sure && !moved && !source && !met && noted(out, '' + i, took)
    })
  }
  else if (true === v.isRef) {
    const to = target(g, v, path)
    const from = undefined === to ? undefined : stepsAt(g, place(g, to), 'unmet' === mode ? 'steps' : mode)
    out.unsure ||= t.made || false !== from?.unsure
    moves = false !== from?.moves
    if (undefined !== from) {
      t.made || handOn(g, from, took, out)
      handOn(g, from.hid, took, out.hid)
    }
  }
  else if (0 < templates(v).length && !('texts' === mode && list)) {
    madeBy(g, path, t).forEach((ways, step) => write(step, v.peg[1], ways))
  }
  return moves
}


// The members a generator makes, of those its source has. Of the unsure ones, a settled tree says which are there.
function madeBy(g: Graph, path: string[], t: Term): Ways {
  const { v } = t
  if (undefined !== t.steps) {
    return asked(g, t.steps)
  }
  const source: Place = { path, terms: [], bare: [], above: [] }
  const out: Ways & { on?: number } = Object.assign(new Map(), { on: g.on++ })
  t.steps = out
  stand(g, source, { ...t, v: v.peg[0], made: false, steps: undefined })
  const from = stepsAt(g, source, true === v.isPackFunc ? 'texts' : 'items')
  const left = true === v.isEachFunc && marked(v.peg[1]) ? LEFT : ''
  handOn(g, true === v.isPackFunc ? from : numbered(g, from, left), [], out)
  from.unsure && g.open?.members(v, path).forEach((_, step) => noted(out, left + step, t.took))
  return whole(g, out, () => t.steps = undefined)
}


// Notes the members another place or a source gives, where the arms `took` hold.
function handOn(g: Graph, from: Ways, took: Took[], out: Ways): void {
  const on = given(g, took)
  from.forEach((ways, step) => along(g, on, ways).forEach((way) => noted(out, step, way)))
}


// Whether a value at a place could be absent, or `nil`, which leaves an optional member out: a path to nothing, which
// only a `maybe` leaves so, or whatever but a default holds one of these outside its own members.
function lacks(g: Graph, v: any, at: string[], deep: number = DEEPER): boolean {
  g.lacks ??= has(g.root, (v) => true === v.isMaybeFunc || true === v.isAbsent || true === v.isNil)
  if (!g.lacks) {
    return false
  }
  if (true === v.isRef) {
    const to = 0 < deep ? target(g, v, at) : undefined
    const id = idOf(to ?? [])
    let out = undefined === to ? true : g.gone.get(id)
    if (undefined === out) {
      g.gone.set(id, true)
      const { terms, bare } = place(g, to as string[])
      out = 0 === terms.length + bare.length || terms.some((t) => lacks(g, t.v, to as string[], deep - 1))
      g.gone.set(id, out)
    }
    return out
  }
  return true === v.isAbsent || true === v.isNil ||
    true !== v.isPref && around(v, at).some(([k, on]) => lacks(g, k, on, deep))
}


function around(v: any, at: string[]): [any, string[]][] {
  return true === v.isMap || true === v.isList ? [] : parts(v, at)
}


// Whether a value carries a mark of its own, for sure or, with `could`, by what a call makes or the arm a choice keeps.
function marked(v: any, could: boolean = false): boolean {
  const call = true === v.isFunc ? v.funcname() : ''
  return true === v.mark?.hide || true === v.mark?.type || 'hide' === call || 'type' === call ||
    (could || true === v.isConjunct ? around(v, []) : RIDERS.has(call) ? around(v, []).slice(0, 1) : [])
      .some(([k]) => marked(k, could))
}


// The members an `each` makes: in any arms, as many as its source has there together. Past the limit all count.
function numbered(g: Graph, from: Ways, left: string): Ways {
  const out: Ways = new Map()
  const all = [...from.values()]
  const known = new Map<string, Took[]>([['[]', []]])
  new Map(all.flat().map((way) => [JSON.stringify(way), way])).forEach((way) =>
    [...known.values()].forEach((at) => {
      const on = WAYS >= known.size && pays(g, 1) && both(at, way)
      on && known.set(JSON.stringify(on), on)
    }))
  const past = WAYS < known.size
  known.forEach((at) => all.filter((ways) => past || ways.some((way) => pays(g, 1) && at === both(at, way)))
    .forEach((_, i) => noted(out, left + i, at)))
  return out
}


// The places a cycle is looked for from: the top, and each where a term that reads something stands itself, in the
// order the document writes them. Members that only templates reach, by the same ways, are alike.
function starts(g: Graph): string[][] {
  const out: string[][] = []
  const visit = (path: string[]): void => {
    if (spent(g)) {
      return
    }
    const at = place(g, path)
    const terms = at.terms.filter((t) => !t.again)
    if (terms.some((t) => true !== t.v.isMap && true !== t.v.isList && 0 !== holds(g, t.v))) {
      out.push(path)
    }
    const steps = new Map<string, string>()
    terms.forEach((t, i) => {
      const { v } = t
      const kids = written(g, v)
      for (const k of Object.keys(kids)) {
        0 === holds(g, kids[k]) || 0 === path.length && g.names.get(k)?.kept || steps.set(k, k)
      }
      for (const kid of landing(g, v)) {
        const bits = holds(g, kid)
        const own = 0 !== (bits & LANDS) ||
          undefined !== g.open && has(kid, (o) => selects(o) || readsMember(o))
        0 === bits || landsOn(g, at, t).forEach((ways, k) =>
          steps.set(k, own ? k : (steps.get(k) ?? '\u0000') + i + JSON.stringify(ways)))
      }
    })
    const seen = new Set<string>()
    steps.forEach((like, k) => seen.has(like) || (seen.add(like), visit([...path, k])))
  }
  visit([])
  return out
}


// What a place waits for: what each term there reads, and what each term above hands to all beneath it. With the
// choices told apart, a read is one in each of the arms that something stands in at the place it names.
function reads(g: Graph, path: string[]): Read[] {
  const id = idOf(path)
  let out = spent(g) ? [] : g.reads.get(id)
  if (undefined === out) {
    const at = place(g, path)
    out = at.terms.flatMap((t) => own(g, path, t, t.asks))
    for (const up of at.above) {
      up.hands ??= up.terms.flatMap((t) => gives(g, t) ? handed(g, up.path, t) : [])
      for (const read of up.hands) {
        const to = read.on ? [...read.to, ...path.slice(up.path.length)] : read.to
        if (read.on && !g.places.has(idOf(to)) && !pays(g, to.length)) {
          continue
        }
        undefined === read.ref.aliasKey && read.on && out.push(read)
        out.push({ ...read, to })
      }
    }
    out = undefined === g.by ? out : out.flatMap((read) => {
      const arms = read.made ? [read.took] : ways(g, read.to).map((way) => both(read.took, way))
      const on = arms.includes(read.took) ? [read] :
        arms.flatMap((took) => undefined === took ? [] : [{ ...read, took }])
      return read.made ? on : [...on, ...applied(g, read)]
    })
    g.reads.set(id, out)
  }
  return out
}


// What an `apply` above the place read asks for: a path beneath one waits for that, whatever its template has there.
function applied(g: Graph, { to, took }: Read): Read[] {
  return standing(g, to).above.flatMap((up) =>
    up.terms.flatMap((t) => true === t.v.isApplyFunc ? handed(g, up.path, t) : []).flatMap((read) => {
      const on = both(took, read.took)
      return undefined === on ? [] : [{ ...read, took: on }]
    }))
}


// The arms in which something stands at a place: where a term writes it, where a path above leads to such a place, and
// where a generator above may make it. Where nothing stands, a path names nothing, and no cycle passes. Past the limit
// any arms do, unless the ways left all lead ever further down.
function ways(g: Graph, to: string[]): Took[][] {
  const plain = g.plain as Graph
  let out = g.ways.get(idOf(to))
  if (undefined === out) {
    const seen = new Set<string>()
    const todo: Way[] = stands(plain, to) ? [{ path: to, took: [], from: -1 }] : []
    out = []
    for (let i = 0; i < todo.length; i++) {
      const { path, took } = todo[i]
      const id = idOf(path) + JSON.stringify(took)
      if (!seen.has(id)) {
        seen.add(id)
        if (WAYS < seen.size) {
          out = todo.slice(i).every((way) => descends(todo, way)) ? out : [[]]
          break
        }
        const { there, next } = beyond(g, path)
        for (const t of there) {
          const way = both(took, t)
          out = undefined === way ? out : widened(out, way)
        }
        if (out.some((way) => way.every((t) => GIVEN === t))) {
          break
        }
        next.forEach((lead) => {
          const way = both(took, lead.took)
          undefined !== way && lead.to.length < to.length + DEEPER && pays(g, lead.to.length) &&
            stands(plain, lead.to) && todo.push({ path: lead.to, took: way, from: i })
        })
      }
    }
    g.ways.set(idOf(to), out)
  }
  return out
}


// Whether a way passes a place that is its own with steps left out, as it does where a path leads into its own place.
function descends(todo: Way[], way: Way): boolean {
  const { path } = way
  for (let up = todo[way.from]; undefined !== up; up = todo[up.from]) {
    const more = path.length - up.path.length
    const at = up.path.findIndex((step, i) => step !== path[i])
    if (0 < more && (0 > at || up.path.every((step, i) => i < at || step === path[i + more]))) {
      return true
    }
  }
  return false
}


// Whether something stands at a place in any arms. A path that leads into its own place could lead ever further down.
function stands(g: Graph, to: string[]): boolean {
  const todo = [{ path: to, from: -1 }]
  const seen = new Set<string>()
  let known = g.stands.get(idOf(to))
  for (let i = 0; undefined === known && i < todo.length && LIMIT > seen.size; i++) {
    const { path } = todo[i]
    const id = idOf(path)
    if (!seen.has(id) && path.length < to.length + DEEPER) {
      seen.add(id)
      const { there, next } = beyond(g, path)
      if (0 < there.length || next.some((lead) => true === g.stands.get(idOf(lead.to)))) {
        known = true
        for (let at = i; -1 < at; at = todo[at].from) {
          g.stands.set(idOf(todo[at].path), true)
        }
      }
      next.forEach((lead) => false === g.stands.get(idOf(lead.to)) || todo.push({ path: lead.to, from: i }))
    }
  }
  if (undefined === known) {
    seen.forEach((id) => g.stands.set(id, false))
  }
  return true === known
}


// The arms in which a term stands at a place, or a generator or a `filter` above may make one, and the places the paths
// above lead to for it, with their arms.
function beyond(g: Graph, path: string[]): { there: Took[][], next: { to: string[], took: Took[] }[] } {
  const at = standing(g, path)
  const there = at.path.length === path.length ? [...at.terms.map((t) => t.took), ...at.bare] : []
  const next: { to: string[], took: Took[] }[] = []
  for (const up of at.above) {
    for (const t of up.terms.filter((t) => gives(g, t))) {
      const to = true === t.v.isRef ? target(g, t.v, up.path) : undefined
      undefined === to || next.push({ to: [...to, ...path.slice(up.path.length)], took: t.took })
      undefined === t.asks && (t.made || makes(t.v)) && there.push(t.took)
    }
  }
  return { there, next }
}


// The place itself where something stands there, or the nearest one on the way to it where nothing does.
function standing(g: Graph, path: string[]): Place {
  let at = place(g, [])
  for (let i = 1; i <= path.length; i++) {
    at = place(g, path.slice(0, i))
    if (0 === at.terms.length + at.bare.length) {
      break
    }
  }
  return at
}


function makes(v: any): boolean {
  return true === v.isFunc && MAKERS.has(v.funcname())
}


// What a term reads: all of it, or the arguments it `asks` for. A generator's source counts whatever stands there.
function own(g: Graph, at: string[], t: Term, asks?: number[], source: boolean = false): Read[] {
  const { v, via } = t
  const out: Read[] = []
  const add = (made: boolean): Add => (ref, to, took) => out.push({ ref, to, took, at, made })
  if (undefined === asks && !makes(v)) {
    // A name's body stands here as a term of its own.
    unguarded(g, { ...t, via: undefined === v.aliasKey ? via : within(via, v.aliasKey) }, at, source, add(t.made))
  }
  else {
    (asks ?? v.peg.map((_: any, i: number) => i)).forEach((i: number) =>
      unguarded(g, { ...t, v: v.peg[i] }, argPlace(v, i, at), source, add(t.made || makes(v) && 0 === i)))
  }
  return out
}


// Whether the members of a term's place wait for what it reads.
function gives(g: Graph, { v, asks }: Term): boolean {
  return true !== v.isMap && true !== v.isList && true !== v.isConstraint && 0 !== holds(g, v) &&
    (true !== v.isFunc || !ASKS.has(v.funcname()) &&
      (undefined === asks || true === v.isMatchFunc || true === v.isApplyFunc))
}


// What a term that gives members hands to all beneath its place: of a path, what it names, and what stands there; of a
// name, that alone; of a generator, its source; of a `match`, what it chooses by, unless that reads what it makes; of
// any other call, all it reads.
function handed(g: Graph, at: string[], t: Term): Read[] {
  const { v } = t
  const asks: number[] | undefined = true === v.isMatchFunc ?
    t.asks ?? v.choice().map((k: any) => v.peg.indexOf(k)) : makes(v) ? [0] : undefined
  const took = !t.called && (t.made || makes(v)) ? t.took : given(g, t.took)
  const all = own(g, at, { ...t, took }, asks, makes(v)).map((read) => ({ ...read, on: true === v.isRef }))
  return true === v.isMatchFunc && all.some(({ to }) => at.length < to.length && at.every((k, i) => k === to[i])) ?
    [] : all
}


type Add = (ref: any, to: string[], took: Took[]) => void


// The place a reference names, or none where a call or a template's place decides it, or a name's use does.
function target(g: Graph, ref: any, from: string[] | null): string[] | undefined {
  return true !== ref.absolute && (null === from || g.names.has(from[0]) && leadsOut(ref, from)) ? undefined :
    ref.plainRefPath(from)
}


// The places a term reads with no key and no element between, `from` the place it reads from, where the walk can say.
// Only a trial's count and branches are read, so `contains` keeps its member term and `rest` all but a cover's `if`, as
// the definition reads them.
function unguarded(g: Graph, t: Term, from: string[] | null, source: boolean, add: Add): void {
  const { v, via } = t
  let { took } = t
  if (true !== v?.isVal || true === v.isMap || true === v.isList || 0 === holds(g, v)) {
    return
  }
  if (true === v.isRef) {
    const to = target(g, v, from)
    // A relative path in a name's body reads as written there at the top alone.
    if (null !== from && 1 < from.length && true !== v.absolute && undefined !== via?.key && !g.names.has(from[0])) {
      took = given(g, took)
    }
    const name = null === from ? undefined : g.names.get(v.aliasKey)
    const own = undefined !== name && picks(g, name, from as string[])
    const opens = undefined !== name && (name.climbs || name.kept || own) && 0 !== through(via, v.aliasKey) &&
      pays(g, 1 + ((via?.n ?? 0) >> 2))
    undefined === to || opens && own || add(v, to, took)
    if (opens) {
      const more = { ...t, took, via: within(via, v.aliasKey) }
      name.bodies.forEach((body) => unguarded(g, { ...more, v: body }, from, source, add))
    }
    return
  }
  const opened = opens(g, v, from ?? v.path, t.laid)
  if (undefined !== opened) {
    opened.choice.forEach((c) => unguarded(g, { ...t, v: c }, from, source, add))
    opened.results.forEach((r, i) => {
      const on = 0 === opened.choice.length ? took : arm(g, took, v, from ?? v.path, i)
      undefined === on || unguarded(g, { ...t, v: r, took: on }, from, source, add)
    })
    return
  }
  const kids: any[] = true === v.isConstraint ? trialArgs(v) :
    true === v.isFunc ? callArgs(v, source) :
      Array.isArray(v.peg) ? v.peg : [v.peg]
  const asked: any[] = true === v.isMatchFunc ? v.choice() : kids
  kids.forEach((k: any, i: number) => {
    // Of a result, only what it names from the root is read before evaluation.
    const result = !asked.includes(k)
    const at = null === from || result ? null : true === v.isFunc ? argPlace(v, i, from) : from
    const on = result || true === v.isDisjunct ? arm(g, took, v, from ?? v.path, i) : took
    undefined === on || unguarded(g, { ...t, v: k, took: on }, at, source, add)
  })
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
} /* node:coverage ignore next 6 */


export {
  aliasCycle,
  resultCycle,
}
