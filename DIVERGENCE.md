# Divergences

TypeScript is the canonical implementation; the Go port tracks it. This
file is the single record of where they do **not** agree, and why.

There are two registers, and the difference between them matters:

- **This file** holds divergences that are PERMANENT — considered, decided,
  and not expected to change. Each says what differs, what it costs, and
  why the alternative was rejected.
- [`test/spec/divergent.tsv`](test/spec/divergent.tsv) is the DEBT
  register, for divergences that are expected to be fixed — the behaviour
  originates in a pinned `@tabnas` dependency, or which side is right is
  still open. It sits beside the suite so it is read whenever the spec is
  read, and it carries no data rows.

An entry moves from the ledger to this file only when a decision is taken
to keep the divergence. It leaves the ledger in the other direction — by
being fixed — far more often, and should.

The shared spec (`test/spec/*.tsv`) contains only rows that pass
identically in both implementations, so nothing under [the permanent
divergences](#the-permanent-divergences) may be added to it: those are
differences in what a port ANSWERS.

[Structural divergences](#structural-divergences) are the other kind,
and they are the ones most easily lost. ADR-102 asks the port to mirror
TypeScript's STRUCTURE, not only its results, and a shape difference
answers the same bytes: every shared row passes while the two files
drift apart. Such a divergence therefore belongs here AND keeps its
rows, and "nothing a user sees differs" is not a reason to leave it
out. It is a reason it would otherwise never be found.

> **Reclassified (2026-08-11).** This file previously carried six
> entries. By maintainer decision, five of them — error message text,
> parse-level canon of nested `&`/`|`, the canon/failure stage of
> invalid sources, lone surrogates in quoted strings, and the
> malformed-input acceptance edges — are no longer accepted as
> permanent: they are to be FIXED and the ports brought into parity.
> Each is now an OPEN entry in the ledger with a tracking issue
> (#29, #30, #31, #24 reopened, #32 respectively). Only the Unicode
> table vintage below remains permanent, because nothing in this
> repository can change it.

## Why a divergence is a bug by default

When a probe shows the two engines disagreeing, that is a **bug**, and the
default response is to fix the engine, not to write here. Writing the
expectation from one engine's output is how a divergence gets baselined as
the contract: the row then passes on the side it was copied from and fails
on the other, and the obvious next move — "make the other side match" —
quietly changes whichever engine happened to be right. Nothing in the suite
can warn you, because a row that was never probed carries no record of
having been agreed.

## The permanent divergences

- **Unicode table vintage.** `upper()`/`lower()` use FULL Unicode case
  mapping in both ports and agree exactly on the Unicode 15.0 repertoire.
  The Go port's tables (`golang.org/x/text`, and Go's own `unicode`
  package) are Unicode 15.0; Node ships newer ICU tables, so roughly 110
  code points assigned after Unicode 15 — Garay, some Latin Extended-D
  additions, a few Cyrillic — case-map in TypeScript and not in Go. This
  is a table-vintage gap, not an algorithmic one, and it closes on its own
  as Go's tables advance. No ledger entry: nothing in this repository can
  change it, and no spec rows pin it.

- **`.csv` is not a readable include**. Neither port ships a
  CSV reader, because the two `@tabnas` readers that would be wired in
  disagree about what a CSV file is: `@tabnas/csv` answers header-keyed
  records with string fields, `github.com/tabnas/csv/go` answers raw
  rows including the header, with numbers parsed. Rather than admit
  that divergence into documents, the extension is refused in both ports and
  `file.tsv:load-ext-csv` pins the refusal — so the day the two parsers
  agree, that row is what says so. Every other config format
  (`.toml`, `.yaml`, `.yml`, `.ini`, `.jsonc`, `.json5`, `.jsonic`,
  `.jsc`, `.json`, `.jsonld`) is byte-identical across the ports,
  because both run the same parser.

- **The MCP server is TypeScript-only.** `aontu mcp` in the Go port
  says so and exits 2; the Go module's role is embedding, and the
  library calls the server exposes (`Vet`, `Get`, `Why`, `Diff`,
  `JSONSchema`, …) are in the Go API for that. The server is
  a protocol adapter over the library, so a second one would be a
  second transport to keep in step rather than a second engine; the
  shared spec pins the reports the tools return, which is where parity
  is owed. Nothing on the MCP surface writes a file: `aontu render`
  is a verb of both CLIs and has no tool.

- **Go sumdb tile paths.** `TlogTilePath` and `TlogParseTilePath`
  (`go/tlog.go`) wrap the tile-path encoding of upstream
  `golang.org/x/mod/sumdb/tlog`, `tile/<H>/<L>/<N>`, and
  `ts/src/tlog.ts` has no twin. `@aontu/mod` ports that encoding to
  check its vectors and keeps it off its package surface, because the
  log the project federates to serves C2SP `tlog-tiles` paths, which it
  does export. So `test/spec/tlog.tsv` runs every group of
  `test/vectors/tlog.json` but `tilePath`, whose cases run in
  `go/tlog_test.go` and in `@aontu/mod`'s own suite. Closing it takes
  one of two changes: `@aontu/mod` exporting the encoding, or the Go
  pair leaving the package surface.

## Structural divergences

The two ports answer identically here. What differs is the shape, which
no row can see, so each entry is held to
[`ts/test/parity.test.ts`](ts/test/parity.test.ts): the member lists are
declared there, and a field added to one port and not the other fails
the build rather than passing unremarked.

- **A value's source position.** TypeScript stores a row and a column
  (`ts/src/site.ts`); Go stores a byte offset and derives the row and
  column at render time with `rowCol` (`go/val.go`). Both report the
  same row, column and file. Three things decide it, and the first is
  the one that makes it permanent: the `@tabnas` parser's lexer counts
  columns in RUNES, and aontu reports UTF-16 columns, which is what
  TypeScript's string indices give and what the LSP position encoding
  asks for — the two agree for BMP text and differ by one per astral
  character, so taking the token's column at face value would move Go
  off TypeScript. A position also travels the Go parser as a bare
  offset (of the 92 places that set one, 19 hold a token), and Go's LSP
  wants the offset besides: `Problem.Pos` is one and `lineIndex`
  converts it. Grouping is done — both ports reach a position through
  one member, `site` — so what is left is the spelling. For the same
  reason Go's record of an include, `includeLoad` (`go/source.go`),
  keeps the loaded file's text, from which the language server derives
  the row and column a message names; TypeScript's `IncludeLoad`
  (`ts/src/site.ts`) needs none.

- **Where a prefix operator's result is sited.** Both ports site the
  result of `-x`, `+x`, `*x`, `.a` and `$.a` at the operator
  (`test/spec/site.tsv` holds the answers). TypeScript reads the
  operator's own token, `op.token`, in `atOp` (`ts/src/lang.ts`). The
  Go parser library at the pinned `@tabnas/expr` 0.5.10 hands an
  evaluator no token, so Go reads the place back from the operand's
  position, over blanks and comments, in `siteAtOp` (`go/lang.go`).
  This one is not permanent: the library has the token from 0.6, and
  Go takes it when the pins rise. No member list differs, so
  `ts/test/parity.test.ts` cannot hold it, and the rows do.

- **A map while it is parsed.** TypeScript's map rule makes a `MapVal`
  as the map closes (`ts/src/lang.ts`); Go's leaves a `map[string]any`
  that carries its position, file and load under reserved keys
  (`posKey`, `urlKey` and `loadKey` of `go/lang.go`) until
  `asValDepth` makes it a value. So code that reads a map during the
  parse reads two shapes in Go, as `annotationRefusal`
  (`go/langversion.go`) does for a file's `%aontu`. No member list
  differs, so `ts/test/parity.test.ts` cannot hold it, and the rows of
  `test/spec/version.tsv` do.

- **How a parse hands `aontu upgrade` the versions it read.** Both
  ports' `readAnnotation` note each version string it reads, and where
  its token stands. TypeScript writes the note to a list that
  `readingAnnotations` (`ts/src/langversion.ts`) holds open for one
  parse, as the formatter's own sink is held; Go appends it to a list
  the caller puts in the parse's metadata under `annotationMetaKey`
  (`go/langversion.go`), as Go's other parse sinks travel, because a Go
  parse may run beside another one. The place is a row and a column in
  TypeScript and a byte offset in Go, as a value's source position is.
  No member list differs, so `ts/test/parity.test.ts` cannot hold it,
  and the rows of `test/spec/upgrade.tsv` do.

- **How a refused argument is remembered.** Both ports refuse the same
  arguments and name the same one. A check that waited keeps every
  argument that is no value of its slot in TypeScript, in `missed`
  (`ts/src/val/ConstraintVal.ts`), and `settle` picks from that list
  the one the data cannot replace. Go keeps the first, in `unfit`, and
  reads the arguments again in `settledUnfit` (`go/constraint.go`) for
  the same pick. A one-argument `parse` marks opposite facts:
  TypeScript a grammar written as it stands, `fixed`
  (`ts/src/val/AbnfFuncVal.ts`), and Go one that was not, `drove`
  (`go/func.go`). `emit` names the code of a table that is no table
  where it reads it in TypeScript (`tableTemplates` of
  `ts/src/val/EmitFuncVal.ts`) and leaves it to the caller in Go
  (`emitTemplates` of `go/generate.go`), and `pack` answers a key
  that is absent or no text from the read of its members in
  TypeScript (`ts/src/val/PackFuncVal.ts`) and from the record that
  read left in Go (`packFunc` of `go/generate.go`). No member list
  differs, so `ts/test/parity.test.ts` cannot hold it, and the rows of
  `test/spec/rest.tsv`, `test/spec/abnf.tsv`, `test/spec/gen-emit.tsv`
  and `test/spec/gen-pack.tsv` do.

## Previously divergent, now fixed

Kept because how each was closed is worth remembering.

> **`key()` under a call, in a template** (G8 phase 1). Both ports
> answer for the position the value is being DRIVEN at when the
> position it remembers is not one it has been placed at — the case a
> generator's template creates, where the stored path is the call site
> and the destination is somewhere else entirely. Neither port can use
> the other's test for it, because they path a function's ARGUMENTS
> differently: TypeScript's parser gives an argument a path with a
> segment that is not a key at all, so `KeyFuncVal.resolve` asks
> whether the stored path IS a position; Go gives it the enclosing
> call's own path, so `keyFunc` asks whether the driver is DEEPER than
> anything the value has been placed at. The answers are identical and
> pinned by test/spec/gen-key.tsv.

> **The canon of move()-hidden ghost nodes**, including the
> object-sharing artifacts. The Go port now
> mirrors TS's clone-graph sharing directly: func clones share their
> args array (TS `Val.clone` passes `peg` by reference) and pref clones
> share their peg, a TOP-peer map/list unify refines the bag IN PLACE
> (the `out = peer.isTop ? this : new ...` fast-path), and a driving
> func re-paths its (possibly shared) args to its own location each
> pass (`repathArg`, the equivalent of TS's ctx-path re-descent — with
> key()'s stored path frozen once it stops residuating, on the settle
> pass of G8 phase 0's staging rule). Hiding
> is mark-based: move() sets the hide mark on the found source node's
> ROOT only (TS `_hide_found`), bag unifies ratchet marks down one
> level per pass, and a marked func freezes against TOP but still
> resolves against a non-TOP peer (spread clones re-driving hidden
> children behave exactly as in TS). Chained moves wrap the moved copy
> in a pref() func immediately (TS MoveFuncVal), so intermediate frozen
> ghosts render `pref($.x.a)` / `pref({"k":key()})` identically. A
> reference's copy of a staged call gives each call its own arguments
> before its marks are cleared (#624), so a ghost keeps its own unmade
> `key()` rather than the key its copy takes. Ref
> spreads are snapshotted once per canon+site (the TS snapshotRefSpread
> port), and spread constraint roots are pathed under a literal `&`
> segment so relative refs used as spreads resolve one level deeper,
> as in TS. A ctx `slot` hint threads the TS ctx.path through unify
> (bag child loops, func arg loops, junction folds), so shared clones
> whose stored paths carry transplant overlay tails are driven at
> their actual slot — a close() ghost moved to a SHALLOWER destination
> re-keys as in TS. Go's hasPathFunc mirrors the TS isPathDependent
> getter including its recursion quirks (a pref-wrapped func's args
> array is invisible to the property walk, so `&:{q:*copy($.z)}`
> templates are shared and advance in place). Covered by the func.tsv
> ghost/move-chain rows and the spread.tsv close-template and
> template-pref-copy rows.

> **Root-level spreads over `$var` (and other expression) keys.**
> `k1:$flag &:boolean` used to raise an
> internal error in TS: the expr plugin consumed the `&` as an infix
> conjunct, choked on the `:`, and left a raw unevaluated expr node in
> the map. Both grammars now close an open expression when `&` `:`
> follows (backtracking so the enclosing map takes the spread), and TS
> VarVal.unify resolves the variable's NAME against TOP only, applying
> the peer constraint to the resolved VALUE (previously the constraint
> was unified with the name string, inverting the check). TS unite's
> dispatch ladder also gained the `isVar` case Go already had, so
> conjunct-driven constraints reach VarVal.unify instead of failing in
> ScalarKindVal (`p1:$foo &:integer&number`). TS RefVal.find now pushes
> a resolved variable path segment (`$seg.r` with seg="x" reads
> `...x.r`; previously the coerced value was silently dropped and the
> path read without it — Go's interpolation was already correct).
> Covered by the var.tsv spread and path-segment rows.

> **Numeric canon formatting at extreme magnitudes.**
> Go's `formatNumber` (go/scalar.go) now reproduces
> JavaScript `Number.toString` exactly — fixed notation for decimal
> exponents in [-6, 20], exponential with an unpadded signed exponent
> outside (`1e+21`, `1e-7`) — pinned by `go/scalar_format_test.go` and
> the `scalar.tsv` extreme-magnitude canon rows. Numeric canon rows no
> longer need to stay inside the old "safe decimal subset".

> **The classification of numeric kinds.**
> TypeScript decided a literal's kind with no range condition at
> all, and Go with a `float64` → `int64` round-trip (whose out-of-range
> behaviour the Go specification leaves implementation-dependent), so
> `a:1e21 & integer` succeeded in TS and failed in Go. Both ports now
> share one predicate — `isIntegerKind` (`ts/src/val/numkind.ts`,
> `go/lang.go`), comparing against the exact `float64` bounds and
> applied at every construction site, including the raw/implicit-list
> path where there is no source text. Five further rules landed with it:
> negative zero never reaches the AST, generated output or canon; scalar
> identity compares kind as well as value, so `1|1.0` keeps both
> alternatives; number-kind canon always carries a fraction or an
> exponent, so it reparses to the same kind (this flipped `scalar.tsv`'s
> `big-fixed-canon` and `hex-big-canon` to a `.0` suffix); `+`,
> `upper()` and `lower()` never narrow their operands' kind; and
> `super(x)` lifts its argument rather than itself. The `.0` suffix is
> canon-only — `+`'s string coercion keeps JS parity (`"a"+1.0` is
> `"a1"`), so `go/scalar_format_test.go` passes unchanged. Pinned by
> `test/spec/number-model.tsv`. Background:
> [`sketch/number-model.md`](sketch/number-model.md).

> **A colon-chain key whose value was a bare import** —
> `struct: minor: @"file"` — used to resolve to `{}` in Go
> (it loaded correctly in TS). Fixed upstream in `@tabnas/multisource/go`
> v0.3.1, and carried by every pin `go/go.mod` has taken since; covered
> by the shared-spec regression
> `file.tsv:load-colon-chain`. Background:
> [`sketch/nested-import-colon-chain.md`](sketch/nested-import-colon-chain.md).

> **A malformed config file's frame.** A data file its reader refuses
> (`.toml`, `.json`, …) was framed at the including file's `@` in Go,
> where the reader's error failed the outer parse afterwards, and in
> TypeScript at the data file's line and column under the including
> file's name. Go's processor for a data file now records the reader's
> error in the sink a nested source's syntax error reaches, through the
> parse context the processor is given (`dataProcessor` in
> `go/source.go`), and TypeScript names the file the reader read, so
> both frame the data file, its line and its caret, byte for byte.
> Pinned by `file.tsv:load-ext-broken-frame` and
> `file.tsv:load-ext-broken-line`.
