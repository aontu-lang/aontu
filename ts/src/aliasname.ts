/* Copyright (c) 2026 Richard Rodger, MIT License */

// ONE PATTERN FOR THE ALIAS NAME. See sketch/ALIASES.0.md
const ALIAS_NAME = '%[A-Za-z_][A-Za-z0-9_]*(?:-[A-Za-z0-9_]+)*'

const ALIAS_RE = new RegExp('^' + ALIAS_NAME)

const ALIAS_NAME_RE = new RegExp('^' + ALIAS_NAME + '$')

// What `export` takes and a destructure heads with: `{%}` binds none.
const ALIAS_ITEM =
  '(' + ALIAS_NAME + ')(?:[ \\t]*:[ \\t]*(' + ALIAS_NAME + '))?'
const ALIAS_SET =
  '\\{[ \\t]*(?:%|' + ALIAS_ITEM +
  '(?:[ \\t]*,[ \\t]*' + ALIAS_ITEM + ')*)[ \\t]*\\}'
const ALIAS_SET_RE = new RegExp('^' + ALIAS_SET + '$')
const ALIAS_ITEMS_RE = new RegExp(ALIAS_ITEM, 'g')

// THE SHORTHAND: `{ %a %b }` is `{ a: %a, b: %b }`. Names only.
const ALIAS_SHORTHAND =
  '\\{\\s*' + ALIAS_NAME +
  '(?:(?:\\s*,\\s*|\\s+)' + ALIAS_NAME + ')*\\s*\\}'
const ALIAS_SHORTHAND_RE = new RegExp('^' + ALIAS_SHORTHAND)

// A key carries the url of the file that declared the name.
const ALIAS_SCOPE = '@'

// THE ENGINE'S KEY NAMESPACE, refused to a source key.
const RESERVED_KEY_PREFIX = '\u0000aontu_'

const LANDED = '\u0000'

function landedName(place: string[]): boolean {
  return 0 < place.length && String(place[0]).includes(LANDED)
}

// Where a template's file lands, a declaration nothing uses is checked at each member under this key.
function checkKey(key: string): string {
  return key + LANDED
}

function declaredKeys(keys: string[]): string[] {
  return keys.filter((k: string) => !k.endsWith(LANDED))
}

function declaredName(keys: string[]): string | undefined {
  const key = declaredKeys(keys)[0]
  return undefined === key ? undefined : aliasBareName(key)
}

// `export(...)` is read as a pair, its value under a key that changes
// with each declaration, so a field of that name is the document's.
const EXPORT_DECL_NAME = 'export'
const EXPORT_HOLD_KEY = RESERVED_KEY_PREFIX + 'export@'
let EXPORT_SEQ = 0

function exportHoldKey(): string {
  return EXPORT_HOLD_KEY + (++EXPORT_SEQ)
}

function isExportHoldKey(val: unknown): boolean {
  return 'string' === typeof val && val.startsWith(EXPORT_HOLD_KEY)
}


type AliasBind = { local: string, remote: string }


function aliasScopedKey(name: string, url: string): string {
  return name + ALIAS_SCOPE + url
}


function aliasBareName(key: string): string {
  const at = key.indexOf(ALIAS_SCOPE)
  return -1 === at ? key : key.substring(0, at)
}


function aliasPathSegment(seg: string): string {
  const name = aliasBareName(seg)
  return ALIAS_NAME_RE.test(name) ? name : seg
}


// Undefined where the text is not a set; the wildcard answers EMPTY.
function aliasSetItems(text: string): AliasBind[] | undefined {
  if (!ALIAS_SET_RE.test(text)) {
    return undefined
  }
  return Array.from(text.matchAll(ALIAS_ITEMS_RE),
    (m) => ({ local: m[1], remote: m[2] ?? m[1] }))
} /* node:coverage ignore next 24 */


export {
  ALIAS_NAME,
  ALIAS_RE,
  ALIAS_NAME_RE,
  ALIAS_SET,
  ALIAS_SHORTHAND_RE,
  EXPORT_DECL_NAME,
  LANDED,
  RESERVED_KEY_PREFIX,
  exportHoldKey,
  isExportHoldKey,
  landedName,
  checkKey,
  declaredKeys,
  declaredName,
  aliasScopedKey,
  aliasBareName,
  aliasPathSegment,
  aliasSetItems,
}


export type {
  AliasBind,
}
