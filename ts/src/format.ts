/* Copyright (c) 2026 Richard Rodger, MIT License */


import { Aontu } from './aontu'
import { failureFinding } from './vet'
import type { VetFinding } from './vet'
import type { Resolver } from './type'
import { desugarTemplate, resugarTemplate, templateOutputs } from './template'
import { ALIAS_RE, EXPORT_DECL_NAME, isExportHoldKey } from './aliasname'


const BUDGET = 80

// The gap behind a comment that ends a line of code.
const TRAIL_GAP = '  '

const MAX_DEPTH = 1000

export type FormatOptions = {
  // The file's name, for the site of a parse failure.
  path?: string
  // Report the style findings of §4 -- key case, repeated shapes --
  // beside the text. The formatter never acts on them.
  lint?: boolean
  template?: string
}

// A style finding (§4): what the formatter points at and never
// touches. `line` and `col` are 1-based, of the key or the container.
export type LintFinding = {
  rule: 'style/key-case' | 'style/repeat'
  line: number
  col: number
  message: string
}

// The self-check, injectable so the refusal it guards can be exercised
// (the `hooks` precedent of `view`): a formatter that is right never
// takes that arm on its own.
export type FormatHooks = {
  same?: (root: any, after: string) => boolean
  meet?: (before: string, after: string) => boolean
}

export type FormatReport =
  | { verdict: 'formatted', text: string, changed: boolean, findings: LintFinding[] }
  | { verdict: 'error', errors: VetFinding[] }


// ---------------------------------------------------------------------
// The tokens

export type Tok = { name: string, src: string, val: any, sI: number, rI: number, cI: number }

const stubResolver: Resolver = ((spec: any) => ({
  ...spec, kind: 'aontu', full: '__fmt__.aontu', src: '', found: true, search: [],
})) as any

let ENGINE: Aontu | undefined
let SINK: Tok[] | undefined

function engine(): Aontu {
  if (undefined === ENGINE) {
    ENGINE = new Aontu({ resolver: stubResolver })
    ENGINE.lang.jsonic.sub({
      lex: (tkn: any) => {
        if (undefined !== SINK && '#SP' !== tkn.name && '#ZZ' !== tkn.name) {
          SINK.push({
            name: tkn.name, src: tkn.src, val: tkn.val, sI: tkn.sI, rI: tkn.rI, cI: tkn.cI,
          })
        }
      },
    })
  }
  return ENGINE
}


export type Parsed = { root?: any, errors?: VetFinding[] }

// One parse, with the token stream collected when a sink is given. The
// failure shape is the one every verb reports (`view`'s load).
export function parseDoc(src: string, path: string | undefined, sink: Tok[] | undefined): Parsed {
  const aontu = engine()
  const ctx = aontu.ctx({ collect: true })
  SINK = sink
  let parsed: any
  try {
    parsed = aontu.parse(src, undefined === path ? undefined : { path }, ctx)
  }
  finally {
    SINK = undefined
  }
  if (0 < ctx.err.length) {
    return { errors: [failureFinding(ctx, path, parsed)] }
  }
  return { root: parsed }
}


// One node shape for the whole tree, so the Go twin is one struct:
// the kind says which fields are meaningful.
type Node = {
  t: 'pair' | 'spread' | 'include' | 'comment' | 'blank' | 'map' | 'list'
  | 'atom' | 'call' | 'paren' | 'expr' | 'op' | 'prefix' | 'note'

  text?: string

  key?: string
  opt?: boolean
  // Preserve the separator: '=' declares; ':' also creates a field.
  alias?: boolean
  value?: Node

  // map, list: the entries, and the comment on the opener's line.
  body?: Node[]
  open?: string

  // call: the name and the arguments; paren: what it groups, which the
  // parser reads as a call's argument list does (commas and all).
  name?: string
  args?: Node[]
  inner?: Node[]

  // expr: operands, binary operators, prefix operators and notes (a
  // comment inside the expression), in source order.
  items?: Node[]

  brk?: boolean

  // A comment on the last line of this entry.
  trail?: string

  // An argument or a spread: a comma stood before it (§3.6).
  sep?: boolean

  // pair: the statements this one replaces, where the lawful tier
  // merged them, or rewrote something below them.
  orig?: Node[]

  // The source index of the node's first token: the lint's positions.
  at?: number

  // The node begins a line of the target's own file (§3.14), so it has
  // no one-line form and every container holding it opens.
  held?: boolean
}

const BINARY: Record<string, boolean> = { '#E&': true, '#E|': true, '#E+': true }
const PREFIX: Record<string, boolean> = { '#E*': true, '#E-': true }
const KEYISH: Record<string, boolean> = { '#TX': true, '#ST': true, '#NR': true, '#VL': true }
const CLOSER: Record<string, boolean> = { '#CB': true, '#CS': true, '#E)': true }

// The parts of one atom: a reference is `$`, dots and segments lexed
// one by one, and a bare word with a dot in it is the same run; what
// was adjacent in the source stays glued.
const GLUE: Record<string, boolean> = {
  '#TX': true, '#ST': true, '#NR': true, '#VL': true, '#E.': true, '#E$': true,
}

const BARE = /^[A-Za-z_][A-Za-z0-9_]*$/

// A single-quoted string becomes double-quoted unless it holds a double
// quote, which the swap would have to escape (§3.9). The body is copied
// as written: the escapes are the same under both quotes.
function normStr(src: string): string {
  if ("'" === src[0]) {
    const body = src.slice(1, -1)
    return body.includes('"') ? src : '"' + body + '"'
  }
  return src
}

function atomText(tok: Tok): string {
  return '#ST' === tok.name ? normStr(tok.src) : tok.src
}

// A quoted key whose text is a legal bare key is written bare; the
// keywords are legal keys too (`string: 1` is the key `string`), so no
// word is reserved. Anything else keeps its spelling.
function keyText(tok: Tok): string {
  if ('#ST' === tok.name) {
    return BARE.test(tok.val) ? tok.val : normStr(tok.src)
  }
  return tok.src
}

function newlines(src: string): number {
  return src.split('\n').length - 1
}


class Reader {
  T: Tok[]
  i = 0
  depth = 0
  // Past the depth budget: the reader answers '' for every token from
  // here on, so every loop unwinds, and the document is refused.
  deep = false

  constructor(toks: Tok[]) {
    this.T = toks
  }

  // The name of the token k ahead, or '' past the end.
  name(k: number): string {
    const t = this.T[this.i + k]
    return this.deep || undefined === t ? '' : t.name
  }

  // The offset of the next token that is not a line run or a comment.
  significant(): number {
    let k = 0
    while ('#LN' === this.name(k) || '#CM' === this.name(k)) {
      k++
    }
    return k
  }

  continues(): boolean {
    const k = this.significant()
    return BINARY[this.name(k)] && !('#E&' === this.name(k) && '#CL' === this.name(k + 1))
  }

  // A key followed by a colon, the optional marker allowed between.
  atKey(): boolean {
    return KEYISH[this.name(0)] && ('#CL' === this.name(1) ||
      ('#QM' === this.name(1) && '#CL' === this.name(2)))
  }

  body(close: string, opened: boolean): { body: Node[], open?: string } {
    const body: Node[] = []
    let open: string | undefined
    let last: Node | undefined
    let opener = opened
    // Nothing since the opener or the last comma: a comma here is an
    // empty element, which the parser reads as nil in a list.
    let gap = true
    let comma = false
    for (;;) {
      const n = this.name(0)
      // The closer, or the end: the parser accepts a container the
      // source never closed (`a: {` is `{"a":{}}`).
      if ('' === n || n === close) {
        break
      }
      if ('#LN' === n) {
        if (1 < newlines(this.T[this.i].src) && 0 < body.length &&
          'blank' !== body[body.length - 1].t) {
          body.push({ t: 'blank' })
        }
        last = undefined
        opener = false
        this.i++
        continue
      }
      if ('#CA' === n) {
        if (gap && '#CS' === close) {
          const nil: Node = { t: 'atom', text: 'nil' }
          body.push(nil)
          last = nil
        }
        gap = true
        comma = true
        this.i++
        continue
      }
      if ('#CM' === n) {
        const text = this.T[this.i].src
        if (undefined !== last) {
          last.trail = text
        }
        else if (opener) {
          open = text
        }
        else {
          body.push({ t: 'comment', text })
        }
        this.i++
        continue
      }
      if (CLOSER[n]) {
        // A closer that is not this container's: the parser ignores a
        // stray one at the root (`a: 1 }` is `{"a":1}`), and so does
        // this.
        this.i++
        continue
      }
      const e = this.entry()
      if ('spread' === e.t) {
        e.sep = comma
      }
      body.push(e)
      last = e
      opener = false
      gap = false
      comma = false
    }
    // A blank line before the closer is no paragraph break: nothing
    // follows it, and the layout would drop it anyway.
    while (0 < body.length && 'blank' === body[body.length - 1].t) {
      body.pop()
    }
    return { body, open }
  }

  // One entry: an include, a spread, a pair, or -- as a list element or
  // at the root -- a value.
  entry(): Node {
    const n = this.name(0)
    const at = this.T[this.i].sI
    if ('#OD_multisource' === n) {
      const text = '@' + normStr(this.T[this.i + 1].src)
      this.i += 2
      return { t: 'include', text, at }
    }
    if ('#E&' === n && '#CL' === this.name(1)) {
      this.i += 2
      return { t: 'spread', value: this.value(), at }
    }
    // `export({ %a })` is ONE declaration lexed as a pair.
    if (isExportHoldKey(this.T[this.i].val) &&
      EXPORT_DECL_NAME === this.T[this.i].src && this.atKey()) {
      const text = EXPORT_DECL_NAME + '(' + this.T[this.i + 2].src + ')'
      this.i += 3
      return { t: 'atom', text, at }
    }
    if (this.atKey() && '#TX' === this.name(0) && ALIAS_RE.test('' + this.T[this.i].src) &&
      this.T[this.i].src === this.T[this.i + 2]?.src) {
      const text = '' + this.T[this.i].src
      this.i += 3
      return { t: 'atom', text, at }
    }
    if (this.atKey()) {
      const tok = this.T[this.i]
      const opt = '#QM' === this.name(1)
      const alias = '=' === this.T[this.i + (opt ? 2 : 1)].src
      this.i += opt ? 3 : 2
      return { t: 'pair', key: keyText(tok), opt, alias, value: this.value(), at }
    }
    return this.value()
  }

  // A value: operands and operators up to whatever ends it -- a
  // separator, a closer, the end, or a line run that no operator
  // continues past.
  value(): Node {
    if (MAX_DEPTH < ++this.depth) {
      this.deep = true
    }
    const v = this.valueAt()
    this.depth--
    return v
  }

  valueAt(): Node {
    const items: Node[] = []
    for (;;) {
      const n = this.name(0)
      if ('' === n || '#CA' === n || CLOSER[n]) {
        break
      }
      // An operand directly after an operand is the next element of a
      // list, `[1 -2]`, `[{a:1} {b:2}]`: this value is complete.
      if (!this.open(items) && !BINARY[n] && '#LN' !== n && '#CM' !== n) {
        break
      }
      const at = this.T[this.i].sI
      if ('#E&' === n && '#CL' === this.name(1)) {
        if (0 === items.length) {
          // A chain through a spread, `a: &: integer`. The braces are
          // the agreed spelling (X-7), so it is read as the map it is.
          this.i += 2
          return { t: 'map', body: [{ t: 'spread', value: this.value(), at }], at }
        }
        // A sibling spread in a list, `[1 &: 2]`: this value is complete.
        break
      }
      if ('#LN' === n) {
        // A break the author put before the value, after an operator
        // (`a: 1 &\n  2`) or before one (`a: 1\n  | 2`), or after a
        // comment inside the value; anything else, `&:` too, ends it.
        if (this.open(items) || this.continues()) {
          this.i++
          continue
        }
        break
      }
      if ('#CM' === n) {
        // A comment inside the value: after the colon, after an
        // operator, or on a line the value continues past. Otherwise
        // it trails the statement and the caller attaches it.
        if (this.open(items) || this.continues()) {
          items.push({ t: 'note', text: this.T[this.i].src, at })
          this.i++
          continue
        }
        break
      }
      if (BINARY[n]) {
        items.push({
          t: 'op', text: this.T[this.i].src,
          brk: '#LN' === this.name(-1) || '#LN' === this.name(1), at,
        })
        this.i++
        continue
      }
      if (PREFIX[n]) {
        items.push({ t: 'prefix', text: this.T[this.i].src, at })
        this.i++
        continue
      }
      if ('#E(' === n) {
        this.i++
        const inner = this.seq()
        this.i++
        items.push({ t: 'paren', inner, at })
        continue
      }
      if (('#TX' === n || '#VL' === n) && '#E(' === this.name(1)) {
        const name = this.T[this.i].src
        this.i += 2
        const args = this.seq()
        this.i++
        items.push({ t: 'call', name, args, at })
        continue
      }
      if ('#OB' === n) {
        this.i++
        const m = this.body('#CB', true)
        this.i++
        items.push({ t: 'map', body: m.body, open: m.open, at })
        continue
      }
      if ('#OS' === n) {
        this.i++
        const l = this.body('#CS', true)
        this.i++
        items.push({ t: 'list', body: l.body, open: l.open, at })
        continue
      }
      if ('#OD_multisource' === n) {
        items.push({ t: 'include', text: '@' + normStr(this.T[this.i + 1].src), at })
        this.i += 2
        continue
      }
      if (this.atKey()) {
        // A pair in value position is a chain, `a: b: 1`, and it is
        // the whole of the value.
        items.push(this.entry())
        break
      }
      items.push(this.atom())
    }
    if (1 === items.length && 'op' !== items[0].t && 'prefix' !== items[0].t &&
      'note' !== items[0].t) {
      return items[0]
    }
    // An empty value, `a:`, is an expression with nothing in it.
    return { t: 'expr', items, at: items[0]?.at }
  }

  // Whether the expression so far wants an operand: nothing yet, or an
  // operator, a prefix or a comment last.
  open(items: Node[]): boolean {
    if (0 === items.length) {
      return true
    }
    const t = items[items.length - 1].t
    return 'op' === t || 'prefix' === t || 'note' === t
  }

  // The token under the cursor, and the parts glued to it.
  atom(): Node {
    const at = this.T[this.i].sI
    let text = atomText(this.T[this.i])
    this.i++
    while (GLUE[this.name(0)] &&
      this.T[this.i - 1].sI + this.T[this.i - 1].src.length === this.T[this.i].sI) {
      text += atomText(this.T[this.i])
      this.i++
    }
    return { t: 'atom', text, at }
  }

  // A call's arguments, or a parenthesis's contents, up to the closing
  // parenthesis: values separated by commas, with a comment among them
  // kept as a note.
  seq(): Node[] {
    const out: Node[] = []
    let gap = true
    let comma = false
    for (;;) {
      const n = this.name(0)
      if ('' === n || CLOSER[n]) {
        break
      }
      if ('#LN' === n) {
        this.i++
        continue
      }
      if ('#CA' === n) {
        if (gap) {
          out.push({ t: 'atom', text: 'nil', sep: comma })
        }
        gap = true
        comma = true
        this.i++
        continue
      }
      if ('#CM' === n) {
        out.push({ t: 'note', text: this.T[this.i].src })
        this.i++
        continue
      }
      // `&:` after an element is the list's spread; first, it opens a map.
      let v: Node
      if ('#E&' === n && '#CL' === this.name(1) && out.some((x) => 'note' !== x.t)) {
        const at = this.T[this.i].sI
        this.i += 2
        v = { t: 'spread', value: this.value(), at }
      }
      else {
        v = this.value()
      }
      v.sep = comma
      out.push(v)
      gap = false
      comma = false
    }
    return out
  }
}


// THE ROOT MAP HAS NO BRACES (§3.12). A document written as one braced
// map is its entries; the comments on the braces' lines become entries
// of their own, where nothing is lost.
function unwrap(root: Node[]): Node[] {
  const entries = root.filter((n) => 'comment' !== n.t && 'blank' !== n.t)
  if (1 !== entries.length || 'map' !== entries[0].t) {
    return root
  }
  const m = entries[0]
  const out: Node[] = []
  for (const n of root) {
    if (n !== m) {
      out.push(n)
      continue
    }
    if (undefined !== m.open) {
      out.push({ t: 'comment', text: m.open })
    }
    out.push(...m.body!)
    if (undefined !== m.trail) {
      out.push({ t: 'comment', text: m.trail })
    }
  }
  return out
}


// ---------------------------------------------------------------------
// The layout

// `z: %m = 1` is `z: 1`: a declaration declares only inside braces.
function chainable(node: Node): boolean {
  return 'pair' === node.t && !node.alias
}

function joinTrails(inner: string | undefined, outer: string): string {
  return undefined === inner ? outer : inner + TRAIL_GAP + outer
}

function chain(node: Node): Node {
  if ('map' !== node.t || undefined !== node.open || 1 !== node.body!.length ||
    !chainable(node.body![0])) {
    return node
  }
  const p = node.body![0]
  if (undefined === node.trail) {
    return p
  }
  return { ...p, trail: joinTrails(p.trail, node.trail) }
}

// Braces stay before `(` or `.`, which would call the map or path into it.
function entryOf(node: Node, next: Node | undefined): Node {
  return undefined !== next && opensOnto(next) ? node : chain(node)
}

function opensOnto(node: Node): boolean {
  switch (node.t) {
    case 'paren':
      return true
    case 'atom':
      return node.text!.startsWith('.')
    case 'expr':
      return 0 < node.items!.length && opensOnto(node.items![0])
    default:
      return false
  }
}

// A value wanting an operand (`a:`, `%t =`, `1 &`) takes what follows
// it, but for a comma.
function endsOpen(node: Node): boolean {
  switch (node.t) {
    case 'pair':
      return endsOpen(chain(node.value!))
    case 'spread':
      return endsOpen(node.value!)
    case 'expr': {
      const last = node.items![node.items!.length - 1]
      return undefined === last || 'op' === last.t || 'prefix' === last.t ||
        'note' === last.t || endsOpen(last)
    }
    default:
      return false
  }
}

function width(s: string): number {
  return Array.from(s).length
}

function pairHead(node: Node, tight: boolean, value?: string): string {
  // An alias declaration is `%name = value` at every width: the `=` is
  // an operator, and operators are spaced (§3.2).
  if (node.alias) {
    return node.key! + ' = '
  }
  const pad = !tight ||
    (undefined !== value && '' !== value && OPENS.includes(value[0]))
  return node.key! + (node.opt ? '?' : '') + (pad ? ': ' : ':')
}

function inline(node: Node, tight: boolean): string | undefined {
  if (undefined !== node.trail || node.held) {
    return undefined
  }
  switch (node.t) {
    case 'atom':
    case 'include':
      return node.text!.includes('\n') ? undefined : node.text
    case 'pair': {
      const v = inline(chain(node.value!), tight)
      return undefined === v ? undefined : pairHead(node, tight, v) + v
    }
    case 'spread': {
      // `{ &: integer }`, padded inside braces too: the marker reads as
      // a marker and not as a key.
      const v = inline(node.value!, tight)
      return undefined === v ? undefined : '&: ' + v
    }
    case 'map':
    case 'list': {
      if (undefined !== node.open) {
        return undefined
      }
      const parts: string[] = []
      const body = node.body!
      for (let k = 0; k < body.length; k++) {
        const e = 'list' === node.t ? entryOf(body[k], body[k + 1]) : body[k]
        const s = inline(e, true)
        if (undefined === s) {
          return undefined
        }
        parts.push(k + 1 < body.length && endsOpen(e) ? rtrim(s) + ',' : s)
      }
      if ('list' === node.t) {
        return '[' + parts.join(' ') + ']'
      }
      return 0 === parts.length ? '{}' : '{ ' + parts.join(' ') + ' }'
    }
    case 'call': {
      const a = inlineSeq(node.args!)
      return undefined === a ? undefined : node.name + '(' + a + ')'
    }
    case 'paren': {
      const a = inlineSeq(node.inner!)
      return undefined === a ? undefined : '(' + a + ')'
    }
    case 'expr':
      return inlineExpr(node.items!)
    default:
      // comment, blank: never on a line with anything else.
      return undefined
  }
}

// Arguments on one line, each after the separator the author wrote
// (§3.6): a comma stays a comma, and a space a space, because the
// parser reads `must((v) => 0 <= v, "…")` as a run of arguments too.
function inlineSeq(items: Node[]): string | undefined {
  let out = ''
  for (let k = 0; k < items.length; k++) {
    const s = inline(items[k], true)
    if (undefined === s) {
      return undefined
    }
    out = 0 === k ? s : seqAfter(out, items[k]) + s
  }
  return out
}

// A comma hugs an argument left open: `(1 &, 2)`.
function seqAfter(out: string, node: Node): string {
  return node.sep ? rtrim(out) + ', ' : out + ' '
}

// A value that OPENS keeps the space after the colon (§3.2); `|` is
// tight within a line and spaced where it leads one (§3.11, §7.7).
const OPENS = '*{[('
const TIGHT_OP = '|'

// Binary operators spaced, prefixes and `|` tight (§3.11). An operand
// is never directly after an operand: the reader ends a value there.
function inlineExpr(items: Node[]): string | undefined {
  let out = ''
  for (const it of items) {
    if ('note' === it.t || ('op' === it.t && it.brk)) {
      return undefined
    }
    if ('op' === it.t) {
      out += TIGHT_OP === it.text ? it.text : ' ' + it.text + ' '
      continue
    }
    if ('prefix' === it.t) {
      out += it.text
      continue
    }
    const s = inline(it, true)
    if (undefined === s) {
      return undefined
    }
    out += s
  }
  return out
}


class Writer {
  lines: string[] = []
  line = ''
  started = false

  // A new line at an indentation, after a blank one when asked.
  open(indent: number, blank: boolean): void {
    if (this.started) {
      this.lines.push(rtrim(this.line))
      if (blank) {
        this.lines.push('')
      }
    }
    this.line = ' '.repeat(indent)
    this.started = true
  }

  text(s: string): void {
    this.line += s
  }

  // One gap behind the code; alone on its line it keeps its indent.
  trail(s: string): void {
    this.line = this.fresh() ? this.line + s : rtrim(this.line) + TRAIL_GAP + s
  }

  comma(): void {
    this.line = (this.fresh() ? this.line : rtrim(this.line)) + ','
  }

  // Nothing on the line yet but its indentation.
  fresh(): boolean {
    return '' === this.line.trim()
  }

  width(): number {
    return width(this.line)
  }

  // Where the page is, and the lines written since, the current line
  // included: the spelling of one statement, as it stands on the page.
  mark(): number {
    return this.lines.length
  }

  since(mark: number): string {
    return this.lines.slice(mark).concat([this.line]).map(rtrim).join('\n') + '\n'
  }

  gap(at: number): void {
    if (0 < at && '' !== this.lines[at - 1]) {
      this.lines.splice(at, 0, '')
    }
  }

  // The lines since a mark replaced by a text: the spelling before,
  // where a rewrite did not pass its check.
  replace(mark: number, text: string): void {
    const lines = text.split('\n')
    lines.pop()
    this.line = lines.pop()!
    this.lines.length = mark
    this.lines.push(...lines)
  }

  finish(): string {
    if (!this.started) {
      return ''
    }
    this.lines.push(rtrim(this.line))
    return this.lines.join('\n') + '\n'
  }
}

// A line never ends in a space: an operator the author left dangling
// (`a: 1 &`, which the parser accepts) would otherwise leave one.
function rtrim(s: string): string {
  return s.replace(/ +$/, '')
}


// `after`: an entry follows the body, as after a statement's spelling before.
function emitBody(
  w: Writer, body: Node[], indent: number, stmt: Stmt | undefined, root?: boolean,
  after?: boolean
): void {
  const next = following(body)
  let pending = false
  let count = 0
  let head = 0
  let noted = false
  let first = true
  for (let k = 0; k < body.length; k++) {
    const node = body[k]
    if ('blank' === node.t) {
      pending = 0 < count
      continue
    }
    const gapped = pending
    w.open(indent, pending)
    if (gapped || !noted) {
      head = w.mark()
    }
    pending = false
    count++
    if ('comment' === node.t) {
      noted = true
      w.text(node.text!)
      continue
    }
    noted = false
    const later = next[k]
    const more = undefined !== later || true === after
    const from = w.mark()
    if (undefined !== stmt && 'pair' === node.t) {
      emitStatement(w, node, indent, stmt, '', more)
    }
    else {
      // A map at the root is a list element: a pair would make the root a
      // map. `1 &: string` is no document, so the author's comma stays.
      const e = root ? node : entryOf(node, later)
      const listed = true === root && first && true === later?.sep && 'pair' !== e.t
      emitValue(w, e, indent, (more && endsOpen(e)) || listed)
      if (undefined !== e.trail) {
        w.trail(e.trail)
      }
    }
    first = false
    if (root && from < w.mark()) {
      w.gap(head)
      pending = true
    }
  }
}

function following(body: Node[]): (Node | undefined)[] {
  const out: (Node | undefined)[] = []
  let at: Node | undefined
  for (let k = body.length - 1; 0 <= k; k--) {
    out[k] = at
    if ('comment' !== body[k].t && 'blank' !== body[k].t) {
      at = body[k]
    }
  }
  return out
}

// A value onto the current line: its one-line spelling when there is
// one and it fits the budget, and otherwise its several-line form,
// which for a scalar is the same text, too wide and unbreakable.
function emitValue(w: Writer, node: Node, indent: number, comma = false): void {
  const s = inline(node, false)
  if (undefined !== s && w.width() + width(s) + (comma ? 1 : 0) <= BUDGET) {
    w.text(s)
  }
  else {
    switch (node.t) {
      case 'pair': {
        w.text(pairHead(node, false))
        const v = chain(node.value!)
        emitValue(w, v, indent, comma)
        if (undefined !== v.trail) {
          w.trail(v.trail)
        }
        return
      }
      case 'spread':
        w.text('&: ')
        emitValue(w, node.value!, indent, comma)
        return
      case 'map':
        emitBlock(w, '{', '}', node, indent, undefined)
        break
      case 'list':
        emitBlock(w, '[', ']', node, indent, undefined)
        break
      case 'expr':
        emitExpr(w, node.items!, indent)
        break
      case 'call':
      case 'paren':
        emitCall(w, node, indent)
        break
      default:
        w.text(node.text!)
    }
  }
  if (comma) {
    w.comma()
  }
}

function emitCall(w: Writer, node: Node, indent: number): void {
  const items = 'call' === node.t ? node.args! : node.inner!
  const open = ('call' === node.t ? node.name! : '') + '('
  const one = inlineSeq(items)
  if (undefined !== one && !items.some(holdsContainer)) {
    w.text(open + one + ')')
    return
  }
  const last = items[items.length - 1]
  if (0 < items.length && hugs(last)) {
    const head = inlineSeq(items.slice(0, -1))
    const lead = undefined === head || '' === head ? head : seqAfter(head, last)
    if (undefined !== lead && ('' === lead || w.width() + width(open + lead) <= BUDGET)) {
      w.text(open + lead)
      emitValue(w, last, indent)
      w.text(')')
      return
    }
  }
  w.text(open)
  let noted = false
  for (let k = 0; k < items.length; k++) {
    const it = items[k]
    if ('note' === it.t) {
      // A comment among the arguments trails the line it was on -- the
      // opener's, or an argument's -- and one that followed another
      // comment keeps its own line.
      if (noted) {
        w.open(indent + 2, false)
        w.text(it.text!)
      }
      else {
        w.trail(it.text!)
      }
      noted = true
      continue
    }
    const next = items.slice(k + 1).find((x) => 'note' !== x.t)
    w.open(indent + 2, false)
    emitValue(w, it, indent + 2, true === next?.sep)
    noted = false
  }
  w.open(indent, false)
  w.text(')')
}

// Whether a node holds a container anywhere: the argument has a
// several-line form of its own.
function holdsContainer(node: Node): boolean {
  switch (node.t) {
    case 'map':
    case 'list':
      return true
    case 'call':
      return node.args!.some(holdsContainer)
    case 'paren':
      return node.inner!.some(holdsContainer)
    case 'expr':
      return node.items!.some(holdsContainer)
    default:
      return false
  }
}

// Whether a last argument hugs the parentheses: a container; an
// expression with no break and no comment whose last operand is one;
// a call whose own last argument does.
function hugs(node: Node): boolean {
  if ('map' === node.t || 'list' === node.t) {
    return true
  }
  if ('call' === node.t) {
    return 0 < node.args!.length && hugs(node.args![node.args!.length - 1])
  }
  return 'expr' === node.t &&
    node.items!.every((it) => 'note' !== it.t && !('op' === it.t && it.brk)) &&
    hugs(node.items![node.items!.length - 1])
}

// A container on several lines (§3.5): the opener ends its line, the
// entries are statements one level in, the closer stands alone. An
// empty container is inline whatever the budget says.
function emitBlock(
  w: Writer, open: string, close: string, node: Node, indent: number, stmt: Stmt | undefined
): void {
  if (0 === node.body!.length && undefined === node.open) {
    w.text(open + close)
    return
  }
  w.text(open)
  if (undefined !== node.open) {
    w.trail(node.open)
  }
  emitBody(w, node.body!, indent + 2, stmt)
  w.open(indent, false)
  w.text(close)
}

function emitExpr(w: Writer, items: Node[], indent: number): void {
  const cont = w.fresh() ? indent : indent + 2
  let cur = indent
  for (const it of items) {
    if ('op' === it.t) {
      if (it.brk) {
        cur = cont
        if (!w.fresh()) {
          w.open(cur, false)
        }
        w.text(it.text + ' ')
      }
      else {
        w.text(TIGHT_OP === it.text ? it.text! : ' ' + it.text + ' ')
      }
      continue
    }
    if ('prefix' === it.t) {
      w.text(it.text!)
      continue
    }
    if ('note' === it.t) {
      w.trail(it.text!)
      cur = cont
      w.open(cur, false)
      continue
    }
    emitValue(w, it, cur)
  }
}


type Meet = (before: string, after: string) => boolean

// Statement position: the check, and whether the statement being laid
// out stands inside one that is checked as a whole, which covers it.
// Undefined anywhere else -- a list, an operand, an argument.
type Stmt = { meet: Meet, covered: boolean }

function plainEntries(v: Node): Node[] | undefined {
  if ('pair' === v.t) {
    return chainable(v) ? [v] : undefined
  }
  if ('map' !== v.t || undefined !== v.open || v.body!.some((e) => 'include' === e.t)) {
    return undefined
  }
  return v.body
}

// The entries of a statement as they stand once it is merged into a
// wider map: its trailing comment sunk onto its last entry, so that it
// travels with the entry it stood beside. Undefined where the value is
// not a plain map, or the comment has no entry to sit on.
function members(p: Node): Node[] | undefined {
  const entries = plainEntries(p.value!)
  if (undefined === entries || undefined === p.trail) {
    return entries
  }
  const last = entries[entries.length - 1]
  if (undefined === last || ('pair' !== last.t && 'spread' !== last.t)) {
    return undefined
  }
  return entries.slice(0, -1).concat([{ ...last, trail: joinTrails(last.trail, p.trail) }])
}

function mergeRuns(body: Node[]): Node[] {
  const out: Node[] = []
  let i = 0
  while (i < body.length) {
    const first = body[i]
    const entries = 'pair' === first.t ? members(first) : undefined
    if (undefined === entries) {
      out.push('pair' === first.t ? mergeDeep(first) : first)
      i++
      continue
    }
    const group = [first]
    let merged = entries
    let carry: Node[] = []
    let j = i + 1
    for (; j < body.length; j++) {
      const n = body[j]
      if ('comment' === n.t || 'blank' === n.t) {
        carry.push(n)
        continue
      }
      const more = 'pair' === n.t && n.key === first.key && n.opt === first.opt
        ? members(n) : undefined
      if (undefined === more || (spreads(merged) && spreads(more))) {
        break
      }
      group.push(...carry, n)
      merged = merged.concat(carry, more)
      carry = []
    }
    if (1 === group.length) {
      out.push(mergeDeep(first))
      i++
      continue
    }
    out.push({
      t: 'pair', key: first.key, opt: first.opt, alias: first.alias,
      value: { t: 'map', body: mergeRuns(merged) }, orig: group,
    })
    i = j - carry.length
  }
  return out
}

function spreads(entries: Node[]): boolean {
  return entries.some((e) => 'spread' === e.t)
}

// The merge down a statement's plain-map spine: a chain's inner pair,
// or the entries of a map value, are statements of the map they are
// in. The statement itself where nothing below it merged.
function mergeDeep(p: Node): Node {
  const v = p.value!
  const entries = plainEntries(v)
  if (undefined === entries) {
    return p
  }
  const body = mergeRuns(entries)
  if (body.length === entries.length && body.every((n, k) => n === entries[k])) {
    return p
  }
  return { ...p, value: 'pair' === v.t ? body[0] : { ...v, body }, orig: [p] }
}

function record(v: Node, entries: Node[]): boolean {
  if ('map' !== v.t) {
    return false
  }
  let pairs = 0
  for (const e of entries) {
    if ('spread' === e.t) {
      return false
    }
    if ('pair' !== e.t) {
      continue
    }
    if (undefined !== plainEntries(e.value!)) {
      return false
    }
    pairs++
  }
  return 1 < pairs
}

type Line = {
  t: 'text' | 'comment' | 'blank' | 'block'
  text?: string
  node?: Node
  trail?: string
  open?: boolean
}

function repeatLines(entries: Node[], prefix: string, indent: number): Line[] | undefined {
  if (0 === entries.length || 'comment' === entries[entries.length - 1].t ||
    1 < entries.filter((e) => 'spread' === e.t).length) {
    return undefined
  }
  const out: Line[] = []
  for (const e of entries) {
    if ('blank' === e.t) {
      out.push({ t: 'blank' })
      continue
    }
    if ('comment' === e.t) {
      out.push({ t: 'comment', text: e.text })
      continue
    }
    const trail = e.trail
    if ('spread' === e.t) {
      // The repeated spread entry is a one-entry map holding only a
      // spread, so by D1's exception it keeps its braces.
      const s = inline(e.value!, true)
      if (undefined === s || !fits(indent, prefix + '{ &: ' + s + ' }')) {
        return undefined
      }
      out.push({ t: 'text', text: prefix + '{ &: ' + s + ' }', trail })
      continue
    }
    // A declaration, a name or an export means what it does in its braces.
    if (!chainable(e)) {
      return undefined
    }
    const head = prefix + pairHead(e, false)
    const s = inline(chain(e.value!), false)
    if (undefined !== s && fits(indent, head + s)) {
      out.push({ t: 'text', text: head + s, trail, open: endsOpen(e) })
      continue
    }
    const sub = plainEntries(e.value!)
    if (undefined === sub) {
      return undefined
    }
    const lines = repeatLines(sub, head, indent)
    if (undefined === lines) {
      return undefined
    }
    if (record(e.value!, sub)) {
      out.push({ t: 'block', text: head, node: e.value!, trail })
      continue
    }
    if (undefined !== trail) {
      // Onto the last line written for this entry, after its CLOSER where
      // that line is a block.
      const last = lines[lines.length - 1]
      last.trail = joinTrails(last.trail, trail)
    }
    out.push(...lines)
  }
  return out
}

function fits(indent: number, text: string): boolean {
  return indent + width(text) <= BUDGET
}

function emitStatement(
  w: Writer, p: Node, indent: number, stmt: Stmt, prefix: string, more: boolean
): boolean {
  const mark = w.mark()
  let rewritten = undefined !== p.orig
  const entries = plainEntries(p.value!)
  const head = prefix + pairHead(p, false)
  const s = undefined === entries ? undefined : inline(p.value!, false)
  if (undefined === entries) {
    w.text(prefix)
    emitValue(w, p, indent, more && endsOpen(p))
  }
  else if (1 === entries.length && chainable(entries[0])) {
    rewritten = emitStatement(
      w, entries[0], indent, { meet: stmt.meet, covered: true }, head, more) || rewritten
  }
  else if (undefined !== s && fits(indent, head + s)) {
    w.text(head + s)
  }
  else {
    const lines = repeatLines(entries, head, indent)
    if (undefined !== lines) {
      let pending = false
      let count = 0
      let last = 0
      for (let k = 0; k < lines.length; k++) {
        if ('text' === lines[k].t || 'block' === lines[k].t) {
          last = k
        }
      }
      for (let k = 0; k < lines.length; k++) {
        const line = lines[k]
        if ('blank' === line.t) {
          pending = 0 < count
          continue
        }
        if (0 < count) {
          w.open(indent, pending)
        }
        pending = false
        count++
        w.text(line.text!)
        if ('block' === line.t) {
          // The record the descent stopped at: its entries are
          // statements in turn, and the whole statement this repeat
          // belongs to is what carries the check, so they are covered.
          emitBlock(w, '{', '}', line.node!, indent, { meet: stmt.meet, covered: true })
        }
        if (line.open && (k < last || more)) {
          w.comma()
        }
        if (undefined !== line.trail) {
          w.trail(line.trail)
        }
      }
      rewritten = true
    }
    else {
      w.text(head)
      emitBlock(w, '{', '}', p.value!, indent, { meet: stmt.meet, covered: stmt.covered || rewritten })
    }
  }
  if (undefined !== p.trail) {
    w.trail(p.trail)
  }
  if (rewritten && !stmt.covered) {
    const before = emitAt(p.orig ?? [p], indent, more)
    if (!stmt.meet(before, w.since(mark))) {
      w.replace(mark, before)
    }
  }
  return rewritten
}

// The syntactic tier's spelling of some statements at an indentation:
// a rewrite's spelling before.
function emitAt(nodes: Node[], indent: number, more: boolean): string {
  const w = new Writer()
  emitBody(w, nodes, indent, undefined, false, more)
  return w.finish()
}

// The document: by the syntactic tier alone, or with the lawful tier
// over it when given its check.
function emit(root: Node[], meet: Meet | undefined): string {
  const w = new Writer()
  emitBody(w, undefined === meet ? root : mergeRuns(root), 0,
    undefined === meet ? undefined : { meet, covered: false }, true)
  return w.finish()
}


// The shape width at which a repeat is worth an alias (§4.2): below
// it, `{ a:1 }` twice is the shorter spelling. Measured over the use
// cases when the lint landed (§7.10).
const REPEAT_MIN_WIDTH = 40

function lintOf(root: Node[], text: string): LintFinding[] {
  const out: LintFinding[] = []
  const nodes = root.map(lintNode)
  for (const n of nodes) {
    keyCase(n, text, out)
  }
  repeats(nodes, text, out)
  out.sort((a, b) => a.line - b.line || a.col - b.col)
  return out
}

// The tree the lint walks: a chain's inner pair as the one-entry map
// it is, so that `a: {b: 1}` and `a: b: 1` -- one document to the
// formatter -- are one shape to the lint.
function lintNode(node: Node): Node {
  if ('pair' === node.t && 'pair' === node.value!.t) {
    return { ...node, value: { t: 'map', body: [node.value!], at: node.value!.at } }
  }
  return node
}

function lintChildren(node: Node): Node[] {
  switch (node.t) {
    case 'pair':
    case 'spread':
      return [lintNode(node).value!]
    case 'map':
    case 'list':
      return node.body!.map(lintNode)
    case 'call':
      return node.args!
    case 'paren':
      return node.inner!
    case 'expr':
      return node.items!
    default:
      return []
  }
}

// Line and column, 1-based, of a source index.
function lineCol(text: string, at: number): { line: number, col: number } {
  const before = text.slice(0, at)
  return { line: before.split('\n').length, col: at - before.lastIndexOf('\n') }
}

function keyCase(node: Node, text: string, out: LintFinding[]): void {
  if ('pair' === node.t && BARE.test(node.key!) && /[A-Za-z]/.test(node.key!)) {
    const why = node.key!.includes('_') ? 'holds an underscore'
      : /^[A-Z][A-Z]/.test(node.key!) ? 'begins with capitals' : ''
    if ('' !== why) {
      out.push({
        rule: 'style/key-case', ...lineCol(text, node.at!),
        message: `key ${node.key} ${why}; ${camel(node.key!)} would follow the form`,
      })
    }
  }
  for (const child of lintChildren(node)) {
    keyCase(child, text, out)
  }
}

function camel(key: string): string {
  const words = key.split('_').filter((w) => '' !== w)
    .map((w) => /^[A-Z]+$/.test(w) ? w.toLowerCase() : w)
  const head = words[0].replace(/^[A-Z]+(?=[A-Z][a-z])/, (run) => run.toLowerCase())
  return head.charAt(0).toLowerCase() + head.slice(1) +
    words.slice(1).map((w) => w.charAt(0).toUpperCase() + w.slice(1)).join('')
}

function repeats(nodes: Node[], text: string, out: LintFinding[]): void {
  const counts = new Map<string, number>()
  const tally = (node: Node): void => {
    if ('map' === node.t || 'list' === node.t) {
      const s = shape(node)
      counts.set(s, (counts.get(s) ?? 0) + 1)
    }
    lintChildren(node).forEach(tally)
  }
  nodes.forEach(tally)
  const sites = new Map<string, Node[]>()
  const visit = (node: Node): void => {
    if ('map' === node.t || 'list' === node.t) {
      const s = shape(node)
      if (2 <= counts.get(s)! && REPEAT_MIN_WIDTH <= width(s)) {
        sites.set(s, (sites.get(s) ?? []).concat([node]))
        return
      }
    }
    lintChildren(node).forEach(visit)
  }
  nodes.forEach(visit)
  for (const found of sites.values()) {
    if (2 <= found.length) {
      const [first, ...rest] = found.map((n) => lineCol(text, n.at!))
      out.push({
        rule: 'style/repeat', ...first,
        message: `this ${found[0].t} is written ${found.length} times (again at ` +
          rest.map((p) => p.line + ':' + p.col).join(', ') +
          '); an alias would name it once',
      })
    }
  }
}

function shape(node: Node): string {
  switch (node.t) {
    case 'map':
      return '{' + node.body!.filter(shaped).map((e) => shape(lintNode(e))).sort().join(' ') + '}'
    case 'list':
      return '[' + node.body!.filter(shaped).map((e) => shape(lintNode(e))).join(' ') + ']'
    case 'pair':
      return node.key! + (node.opt ? '?' : '') + ':' + shape(node.value!)
    case 'spread':
      return '&:' + shape(node.value!)
    case 'call':
      return node.name! + '(' + node.args!.filter(shaped).map(shape).join(',') + ')'
    case 'paren':
      return '(' + node.inner!.filter(shaped).map(shape).join(',') + ')'
    case 'expr':
      return node.items!.filter(shaped).map(shape).join('')
    default:
      return node.text!
  }
}

function shaped(node: Node): boolean {
  return 'comment' !== node.t && 'blank' !== node.t && 'note' !== node.t
}


// ---------------------------------------------------------------------
// The verb's library surface

function lf(text: string): string {
  return text.split('\r\n').join('\n')
}

// The check: the output parses, and to the same tree. Pre-unification
// canon is that tree, positions aside, and every rewrite of the
// syntactic tier leaves it unchanged (§7.3).
function sameDocument(root: any, after: string): boolean {
  const p = parseDoc(after, undefined, undefined)
  return undefined === p.errors && root.canon === p.root.canon
}

function sameByMeet(before: string, after: string): boolean {
  return meetOf(before) === meetOf(after)
}

function meetOf(text: string): string {
  const aontu = engine()
  const ctx = aontu.ctx({ collect: true })
  const v: any = aontu.unify(text, undefined, ctx)
  const gen = aontu.ctx({ collect: true })
  const out = aontu.generate(text, undefined, gen)
  const outcome = undefined !== out ? 'generated'
    : 0 < ctx.err.length ? kinds(ctx.err) : gen.err[0].why
  return v.canon + '\n' + kinds(ctx.err) + '\n' + outcome
}

function kinds(errs: any[]): string {
  const whys: string[] = errs.map((e) => e.why)
  return whys.filter((x, i) => i === whys.indexOf(x)).sort().join(',')
}

function depthFinding(): VetFinding {
  return {
    code: 'max_depth',
    class: 'budget',
    severity: 'error',
    path: '$',
    message: `The document nests more than ${MAX_DEPTH} levels deep, past what the formatter reads.`,
    sites: [],
  }
}

function checkFinding(path: string | undefined, expected: string, actual: string): VetFinding {
  return {
    code: 'format_check',
    class: 'internal',
    severity: 'error',
    path: '$',
    message: 'The formatted text is not the same document, so nothing was written.',
    note: 'a formatter defect: please report it with the source' +
      (undefined === path ? '' : ' (' + path + ')'),
    sites: [],
    expected,
    actual,
  }
}

function holdOutput(nodes: Node[], at: Set<number>): void {
  for (const node of nodes) {
    if (undefined !== node.at && at.has(node.at)) {
      node.held = true
    }
    holdOutput(node.body ?? [], at)
    holdOutput(node.args ?? [], at)
    holdOutput(node.inner ?? [], at)
    holdOutput(node.items ?? [], at)
    if (undefined !== node.value) {
      holdOutput([node.value], at)
    }
  }
}


// The offsets the flagged lines of a document begin at.
function outputAt(doc: string, flags: boolean[]): Set<number> {
  const at = new Set<number>()
  let off = 0
  const lines = doc.split('\n')
  for (let k = 0; k < lines.length; k++) {
    if (flags[k]) {
      at.add(off)
    }
    off += lines[k].length + 1
  }
  return at
}


function shiftFindings(findings: LintFinding[], mark: string | undefined): LintFinding[] {
  return undefined === mark ? findings :
    findings.map((f) => ({ ...f, col: f.col + mark.length + 1 }))
}


// Format one document. The text is the agreed form of the source;
// `changed` says whether it differs from what was given, which is
// what `--check` and `--list` report.
export function format(src: string, opts?: FormatOptions, hooks?: FormatHooks): FormatReport {
  const text = lf(src)
  const mark = opts?.template
  const doc = undefined === mark ? text : desugarTemplate(text, mark)
  const toks: Tok[] = []
  const parsed = parseDoc(doc, opts?.path, toks)
  if (undefined !== parsed.errors) {
    return { verdict: 'error', errors: parsed.errors }
  }
  const reader = new Reader(toks)
  const root = unwrap(reader.body('', false).body)
  if (reader.deep) {
    return { verdict: 'error', errors: [depthFinding()] }
  }
  if (undefined !== mark) {
    holdOutput(root, outputAt(doc, templateOutputs(text, mark)))
  }
  // The syntactic tier first, checked against the parse tree; then the
  // lawful tier over it, each rewrite checked by the meet.
  const plain = emit(root, undefined)
  const same = hooks?.same ?? sameDocument
  if (!same(parsed.root, plain)) {
    return {
      verdict: 'error',
      errors: [checkFinding(opts?.path, parsed.root.canon, plain)],
    }
  }
  const out = emit(root, hooks?.meet ?? sameByMeet)
  const done = undefined === mark ? out : resugarTemplate(out, mark)
  return {
    verdict: 'formatted', text: done, changed: done !== src,
    findings: opts?.lint ? shiftFindings(lintOf(root, doc), mark) : [],
  }
}


// A patience diff: lines unique to both sides, in order, are the
// anchors, and the gaps between them recurse. Not always the shortest
// edit script, but linear in space, and the same script from both
// ports, which is what a shared golden needs.

type Edit = { op: ' ' | '-' | '+', text: string }

const NO_NEWLINE = String.fromCharCode(0)

function textLines(text: string): string[] {
  if ('' === text) {
    return []
  }
  const lines = text.split('\n')
  if ('' === lines[lines.length - 1]) {
    lines.pop()
  }
  else {
    lines[lines.length - 1] += NO_NEWLINE
  }
  return lines
}

// The longest chain of anchors in order on both sides: patience
// sorting over the right-hand positions, with the left already
// ascending.
function longestChain(pairs: [number, number][]): [number, number][] {
  const tails: number[] = []
  const prev: number[] = []
  for (let k = 0; k < pairs.length; k++) {
    const j = pairs[k][1]
    let lo = 0
    let hi = tails.length
    while (lo < hi) {
      const mid = (lo + hi) >> 1
      if (pairs[tails[mid]][1] < j) {
        lo = mid + 1
      }
      else {
        hi = mid
      }
    }
    prev[k] = 0 < lo ? tails[lo - 1] : -1
    tails[lo] = k
  }
  const out: [number, number][] = []
  let k = 0 === tails.length ? -1 : tails[tails.length - 1]
  while (0 <= k) {
    out.push(pairs[k])
    k = prev[k]
  }
  return out.reverse()
}

function patience(
  a: string[], x0: number, x1: number, b: string[], y0: number, y1: number, out: Edit[]
): void {
  while (x0 < x1 && y0 < y1 && a[x0] === b[y0]) {
    out.push({ op: ' ', text: a[x0] })
    x0++
    y0++
  }
  let tail = 0
  while (x0 < x1 - tail && y0 < y1 - tail && a[x1 - 1 - tail] === b[y1 - 1 - tail]) {
    tail++
  }
  x1 -= tail
  y1 -= tail

  const countA = new Map<string, number>()
  const countB = new Map<string, number>()
  const posB = new Map<string, number>()
  for (let x = x0; x < x1; x++) {
    countA.set(a[x], (countA.get(a[x]) ?? 0) + 1)
  }
  for (let y = y0; y < y1; y++) {
    countB.set(b[y], (countB.get(b[y]) ?? 0) + 1)
    posB.set(b[y], y)
  }
  const pairs: [number, number][] = []
  for (let x = x0; x < x1; x++) {
    if (1 === countA.get(a[x]) && 1 === countB.get(a[x])) {
      pairs.push([x, posB.get(a[x])!])
    }
  }
  const anchors = longestChain(pairs)

  if (0 === anchors.length) {
    for (let x = x0; x < x1; x++) {
      out.push({ op: '-', text: a[x] })
    }
    for (let y = y0; y < y1; y++) {
      out.push({ op: '+', text: b[y] })
    }
  }
  else {
    let x = x0
    let y = y0
    for (const [ax, ay] of anchors) {
      patience(a, x, ax, b, y, ay, out)
      out.push({ op: ' ', text: a[ax] })
      x = ax + 1
      y = ay + 1
    }
    patience(a, x, x1, b, y, y1, out)
  }

  for (let k = 0; k < tail; k++) {
    out.push({ op: ' ', text: a[x1 + k] })
  }
}

export function unifiedDiff(name: string, before: string, after: string): string {
  const a = textLines(before)
  const b = textLines(after)
  const edits: Edit[] = []
  patience(a, 0, a.length, b, 0, b.length, edits)

  // Hunks: changes closer than twice the context share one.
  const hunks: [number, number][] = []
  for (let k = 0; k < edits.length; k++) {
    if (' ' === edits[k].op) {
      continue
    }
    const last = hunks[hunks.length - 1]
    if (undefined !== last && k - last[1] <= 6) {
      last[1] = k
    }
    else {
      hunks.push([k, k])
    }
  }
  if (0 === hunks.length) {
    return ''
  }

  const out: string[] = ['--- a/' + name, '+++ b/' + name]
  let ai = 0
  let bi = 0
  let next = 0
  for (const [s, e] of hunks) {
    const from = Math.max(s - 3, 0)
    const to = Math.min(e + 4, edits.length)
    for (; next < from; next++) {
      ai++
      bi++
    }
    let alen = 0
    let blen = 0
    const lines: string[] = []
    for (let k = from; k < to; k++) {
      const ed = edits[k]
      if ('+' !== ed.op) {
        alen++
      }
      if ('-' !== ed.op) {
        blen++
      }
      if (ed.text.endsWith(NO_NEWLINE)) {
        lines.push(ed.op + ed.text.slice(0, -1))
        lines.push('\\ No newline at end of file')
      }
      else {
        lines.push(ed.op + ed.text)
      }
    }
    out.push('@@ -' + (0 === alen ? ai : ai + 1) + ',' + alen +
      ' +' + (0 === blen ? bi : bi + 1) + ',' + blen + ' @@')
    out.push(...lines)
    ai += alen
    bi += blen
    next = to
  }
  return out.join('\n') + '\n'
}
