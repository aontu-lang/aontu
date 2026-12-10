/* Copyright (c) 2026 Richard Rodger, MIT License */

// A FILE BROUGHT TO THE ENGINE'S LANGUAGE (LV3, ruling 129) by the
// smallest edit. The table of translations is empty: no form changes.

import type { VetFinding } from './vet'
import { parseDoc } from './format'
import type { Tok } from './format'
import { engineVersion, readingAnnotations } from './langversion'
import type { AnnotationNote } from './langversion'


type UpgradeOptions = { path?: string }

type SourceUpgradeReport =
  | { verdict: 'upgraded', text: string, changed: boolean }
  | { verdict: 'error', errors: VetFinding[] }


// Parsed as fmt parses, so no include is followed.
function upgrade(src: string, opts?: UpgradeOptions): SourceUpgradeReport {
  const toks: Tok[] = []
  const notes: AnnotationNote[] = []
  const parsed = readingAnnotations(notes, () => parseDoc(src, opts?.path, toks))
  if (undefined !== parsed.errors) {
    return { verdict: 'error', errors: parsed.errors }
  }
  const version = engineVersion()
  if (0 < notes.length) {
    const text = restated(src, toks, notes, version)
    return { verdict: 'upgraded', text, changed: text !== src }
  }
  const text = declared(src, toks, '%aontu = version: "' + version + '"')
  if (undefined !== parseDoc(text, opts?.path, undefined).errors) {
    return { verdict: 'error', errors: [placeFinding()] }
  }
  return { verdict: 'upgraded', text, changed: true }
}


// Each older version names the engine's, in its own quotes.
function restated(src: string, toks: Tok[], notes: AnnotationNote[], version: string): string {
  const at = new Map(toks.map((t) => [t.rI + ':' + t.cI + ':' + t.src, t.sI]))
  const older = new Map<number, string>()
  for (const n of notes) {
    if (version !== n.version) {
      older.set(at.get(n.row + ':' + n.col + ':' + n.src) as number, n.src)
    }
  }
  let text = src
  for (const [sI, tok] of [...older].sort((a, b) => b[0] - a[0])) {
    text = text.slice(0, sI) + tok[0] + version + tok[0] + text.slice(sI + tok.length)
  }
  return text
}


// In the braces of a file that is one map in braces, else first, or below
// an opening comment block a blank line ends: a comment keeps its entry.
function declared(src: string, toks: Tok[], decl: string): string {
  const ob = bracedRoot(toks)
  if (-1 < ob) {
    return inBraces(src, ob + 1, decl)
  }
  const eol = (/\r\n?|\n/.exec(src) ?? ['\n'])[0]
  const line = /[ \t]*([^\r\n]*)(\r\n?|\n)?/y
  let end = 0
  for (;;) {
    line.lastIndex = end
    const m = line.exec(src) as RegExpExecArray
    if ('#' !== m[1][0]) {
      return 0 === end || '' !== m[1] ? decl + eol + src :
        src.slice(0, end) + decl + eol + src.slice(end)
    }
    if (undefined === m[2]) {
      return src + eol + decl
    }
    end = line.lastIndex
  }
}

// The brace that opens a file whose last token closes it, or -1.
function bracedRoot(toks: Tok[]): number {
  const sig = toks.filter((t) => '#CM' !== t.name && '#LN' !== t.name)
  let depth = 0
  const close = sig.findIndex((t) =>
    0 === (depth += '#OB' === t.name ? 1 : '#CB' === t.name ? -1 : 0))
  return '#OB' === sig[0]?.name && close === sig.length - 1 ? sig[0].sI : -1
}

// Its own line after a brace that ends its line, else before the entry.
function inBraces(src: string, p: number, decl: string): string {
  const ends = /^[ \t]*(?:#[^\r\n]*)?(\r\n?|\n)/.exec(src.slice(p))
  if (null !== ends) {
    const q = p + ends[0].length
    const indent = (/^[ \t]*/.exec(src.slice(q)) as RegExpExecArray)[0]
    return src.slice(0, q) + indent + decl + ends[1] + src.slice(q)
  }
  const q = p + (/^[ \t]*/.exec(src.slice(p)) as RegExpExecArray)[0].length
  return src.slice(0, q) + decl + ('}' === src[q] ? '' : ', ') + src.slice(q)
}


function placeFinding(): VetFinding {
  return {
    code: 'version_place',
    class: 'parse',
    severity: 'error',
    path: '$',
    message: 'the top level of this file is not a map, so %aontu cannot be declared in it',
    sites: [],
  }
} /* node:coverage ignore next 9 */


export type { SourceUpgradeReport, UpgradeOptions }

export {
  upgrade,
}
