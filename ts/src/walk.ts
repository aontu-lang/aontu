/* Copyright (c) 2025 Richard Rodger, MIT License */


import { cmpCodePoint } from './keyorder'


export function walkVals(
  v: any,
  visit: (v: any) => boolean,
  seen: Set<any>
) {
  if (null == v || 'object' !== typeof v || true !== v.isVal) {
    return
  }
  if (seen.has(v)) {
    return
  }
  seen.add(v)

  if (!visit(v)) {
    return
  }

  const peg = v.peg
  if (Array.isArray(peg)) {
    for (const c of peg) {
      walkVals(c, visit, seen)
    }
  }
  else if (true === peg?.isVal) {
    walkVals(peg, visit, seen)
  }
  else if (null != peg && 'object' === typeof peg) {
    for (const k in peg) {
      walkVals(peg[k], visit, seen)
    }
  }

  const spread = v.spread?.cj
  if (spread) {
    walkVals(spread, visit, seen)
  }

  walkVals(v.superpeg, visit, seen)
  for (const must of (v.musts ?? [])) {
    walkVals(must?.v, visit, seen)
  }
  for (const c of settledTrials(v)) {
    walkVals(c, visit, seen)
  }

  walkVals(v.primary, visit, seen)
  walkVals(v.secondary, visit, seen)
}


export function settledTrials(v: any): any[] {
  return [
    ...(v.nofs ?? []).flatMap((n: any) => n.cs),
    ...(v.whens ?? []).flatMap((w: any) =>
      undefined === w.e ? [w.c, w.t] : [w.c, w.t, w.e]),
    ...(v.contains ?? []).map((k: any) => k.c),
    ...(v.rests ?? []).flatMap((r: any) => [r.t, ...r.covers]),
  ]
}


function trialSchemas(v: any): any[] {
  const atom = v.pending?.atom
  return 'nof' === atom ? v.pending.args.slice(1) :
    'when' === atom || 'rest' === atom ? v.pending.args :
      'contains' === atom ? v.pending.args.slice(0, 1) : settledTrials(v)
}


export function collectNils(root: any, seen: Set<any>): any[] {
  const out: any[] = []
  const walked = new Set<any>()
  walkVals(root, (v: any) => {
    if (true === v.isNil) {
      out.push(v)
      seen.add(v)
      return false
    }
    // A spread template is not an instance value: generation never emits
    // it, and each child it applies to carries its own copy.
    if (null != v.spread?.cj) {
      walked.add(v.spread.cj)
    }
    // A trial schema is no instance value, and a nil one admits nothing.
    for (const c of trialSchemas(v)) {
      walked.add(c)
    }
    // A built constraint reads its own arguments: walk what its musts check, as Go does.
    if (true === v.isConstraint && null == v.pending && Array.isArray(v.peg)) {
      const checked = new Set((v.musts ?? []).map((m: any) => m.v))
      v.peg.filter((a: any) => !checked.has(a)).forEach((a: any) => walked.add(a))
    }
    // A standing preference's override space only says what may still
    // replace it, so an empty one is no finding.
    if (true === v.isPref && null != v.superpeg) {
      walked.add(v.superpeg)
    }
    // A pending match's arms are what it returns where one is chosen, and
    // a nil arm is a choice, not yet a value.
    if (true === v.isMatchFunc) {
      v.peg.slice(1).forEach((arm: any) => walked.add(arm))
    }
    // A written `nil` under an optional key nobody supplied is no
    // finding.
    if (true === v.isMap) {
      for (const k of v.optionalKeys) {
        if (true === v.peg[k]?.isNil && 'literal_nil' === v.peg[k].why) {
          walked.add(v.peg[k])
        }
      }
    }
    return true
  }, walked)
  return out
}


// The parse refusal vet would report inside v, the least by path where
// there are several, so both ports raise the same one.
export function parseNilIn(v: any): any {
  let first: any = undefined
  for (const n of collectNils(v, new Set())) {
    if ('parse' === n.class && (undefined === first ||
      cmpCodePoint(n.path.join('\u0000'), first.path.join('\u0000')) < 0)) {
      first = n
    }
  }
  return first
}


// The elided values a declaration wrote, read as vet reads a schema:
// through its maps and lists, in key order.
export function elisionsIn(v: any, key: string): any[] {
  if (true === v?.isNil) {
    return 'elided_value' === v.why && key === v.declaredAt ? [v] : []
  }
  const members: any[] = true === v?.isMap ?
    Object.keys(v.peg).sort(cmpCodePoint).map((k) => v.peg[k]) :
    true === v?.isList ? v.peg : []
  return members.flatMap((m) => elisionsIn(m, key))
}

// A declaration that lands under a key takes its elisions with it.
export function landElisions(v: any, from: string, to: string): void {
  walkVals(v, (n: any) => {
    if (true === n.isNil && from === n.declaredAt) {
      n.declaredAt = to
    }
    return true
  }, new Set())
}


export function eachPart(root: any, visit: (v: any) => void): void {
  const seen = new Set<any>()
  const stack: any[] = [root]
  while (0 < stack.length) {
    const v = stack.pop()
    if (true !== v?.isVal || seen.has(v)) {
      continue
    }
    seen.add(v)
    visit(v)
    const peg: any = v.peg
    const kids: any[] = Array.isArray(peg) ? peg : true === peg?.isVal ? [peg] :
      null != peg && 'object' === typeof peg ? Object.values(peg) : []
    kids.forEach((kid: any) => stack.push(kid))
    stack.push(v.spread?.cj)
  }
}


// Whether a value still reads a path or a variable.
export function holdsReference(root: any): boolean {
  let holds = false
  eachPart(root, (v: any) => { holds = holds || true === v.isRef || true === v.isVar })
  return holds
}
