# Handover: the lang refinement plan

Where the work on [the lang refinement plan](../sketch/LANG-REFINEMENT-PLAN.0.md)
stands on 2026-12-25, with 0.77.1 released, rulings 151 to 169 ruled
and the first ten of them built, and what whoever takes it on needs to
know. Read
[the first section](#start-here-what-is-left) first, for what is left
and what each of it waits on. The plan is the design: its parts, its
rulings and its order. This note is the state of the work against it,
what waits on whom, and what was learned building it. It is a snapshot:
the plan's progress notes, [`CHANGELOG.md`](../CHANGELOG.md) and the
merged pull requests stay current, and this note does not.

## Start here: what is left

0.77.1 is released, on npm and as the tags `v0.77.1` and `go/v0.77.1`,
with the binaries, the Linux packages, the image and the release page
that 0.77.0 went without: #1318 fixed the packager, and builds the same
packages in the daily run. It carries what was found in 0.77.0 after its
release: finding 241, a conflict that a marked value lost, findings 248
to 250 and 253, and the search for cycles over plain data. Its entry in
the changelog opens with what a project moving to it meets. The image is
pushed and still private, which
[an owner of the organisation changes](#what-waits-on-the-maintainer).

The maintainer ruled on 2026-12-25 on every question put and on the five
issues that asked for a ruling, taking each recommendation: rulings 151
to 169 of the plan. The pull request that carries this note builds the
first ten in both engines, under Unreleased in the changelog. The rest
are in flight, and each pull request that lands one moves its row here:

| Rulings | What moves | State |
|---|---|---|
| 151, 157, 160 | an include's file, a package file that fails, a closure's lockfile | built in both engines |
| 152 to 154, 158 | the refusals still lost or repeated | built in both engines |
| 155, 156 | the anchored path of `vet`, joined trailing comments | built in both engines |
| 161 | a bare `close()` in a name's body | built in both engines, which now part from the definition where a name is an arm of a choice or its default: [the first question below](#settled-building-rulings-151-to-169) |
| 162, 167 | a hidden member in a check, a default's parent type | built in the definition, where both engines stood |
| 163, 165 | a check that waits in `vet`, #1275 | built in both engines and the definition; for #1275 the engines leave two kinds to the data and refuse one past a bound, findings 353 to 355 |
| 166 | a member beside a disjunction | built in the definition, where both engines stood |
| 164, 168, 169 | a copied template's seal, #1304, #1315 | built in both engines on the branches `claude/happy-sagan-unfzdd-r169`, `-r168` and `-r164`, each of which holds the one before it; each waits for the definition's half, since one change carries the two |

Ruling 159 keeps what was built, and ruling 170 is the release.

- **`aontu-lang/system`** is on 0.77.1, by #44 there. The move to
  0.77.0, #43 there, brought the specification, the Worker on the
  engine's own reading of a package file's lists (finding 126), and
  step 22 accepting a package whose own lists admit its files. That
  pull request lists six points for a decision, and changes none of
  them.
- **`aontu-lang/mod`**: #14 there says in `PROOF-CONTRACT.md` how a
  client's acquire and sync read a package's extension lists, the second
  half of ruling 149. It is merged.

What is left, in the order to take it:

1. **Build rulings 164, 168 and 169**, as the table above lists them.
   Where a ruling moves the engines and the definition both, one change
   carries the two, since the definition's generated rows are checked
   against both engines. Two issues close with their rulings: #1304 and
   #1315. Five findings of this building are defects to mend beside
   them: 337 in the definition, and in the engines 345, which the
   build of these rulings mends already, and 353 to 355.
2. **Release 0.77.2**, once the maintainer says so, with what is under
   Unreleased in the changelog. `package_invalid`, the one code these
   rulings add, says 0.77.2 in `test/spec/errcodes.tsv` and in the
   error reference, so a release under another number moves both.
3. **The six issues the definition already rules.** They still ask for
   a ruling in their titles, but are ruled in
   `sketch/DEFINITION.0.md` and wait to be built: #1228, #1229 and
   #1230 by its decisions 139 to 141, #1232 and #1233 by 143 and 144,
   and #1246 by 157. The definition's own work takes those in turn.
4. **After a release of `@tabnas/expr` past 0.6.4**: raise the pins,
   which closes IS3 and the rest of C6, then the input and output tasks.
5. **CG5**, with access to `aontu-lang/web`.

## Where it stands

The plan has 61 tasks. Part 5's six are deferred by ruling. Of the
other 55, which count P0, the rulings on parts 2 to 7, 52 are done, 2
are in progress and one has not started.

| Part | Done | In progress | Not started |
|---|---|---|---|
| 1, comprehensions | C0, C1, C2, C3, C4, C5, C7, C8 | C6 | |
| 2, the guide for CUE users | CG1 to CG4 | | CG5 |
| 3, the language server | LS1 to LS9 | | |
| 4, a short form for a key pattern | KP1, KP2 | | |
| 5, OpenAPI | deferred by ruling | | |
| 6, host values on the command line | HV1 to HV4 | | |
| 7, binary types | BT1 to BT5 | | |
| 8, root path references | RP1 to RP5 | | |
| 9, language versions | LV1 to LV5 | | |
| 10, more scalar types | ST1 to ST7 | | |
| 11, the open issues | IS1, IS2 | IS3 | |

The two in progress:

- **C6**, the five defects on the comprehension routes. #870, #871 and
  #754 are fixed. #850, and the half of #868 still open, are the parser
  defect that IS3 fixes, and close with it.
- **IS3**, the parse of negative arguments, `neq(-1, -2, -3)`. The fix
  is merged in the parser as tabnas/expr#121. A release of
  `@tabnas/expr` past 0.6.4, then the pins raised in aontu with the
  shared row, close it. The same family is behind two more findings
  below.

LV2 is done by ruling 129: its table stays empty until a change of
meaning after 0.77, and its reading lands with that first entry.

Beside the plan, of the five input and output tasks ruled in
[`IO-FORMATS.0.md`](../sketch/IO-FORMATS.0.md#the-rulings), the data
file operand read by its extension is done; the pins, the output flag,
`encode` in a named format and the readers wait on IS3.

## What each remaining task waits on

- **Nothing, or only work that is done:** none of the plan's tasks.
- **Something outside the plan:** IS3, the rest of C6 and the pins on
  the `@tabnas/expr` release. CG5 on access to `aontu-lang/web`.

## What waits on the maintainer

1. **A release of `@tabnas/expr`** carrying tabnas/expr#121. It
   unblocks IS3 and the rest of C6, then the pins and the input and
   output tasks after them. By ruling, raising the pins is a change of
   its own.
2. **The container image made public.** `ghcr.io/aontu-lang/aontu`
   holds 0.77.1 and `latest` for both architectures, and is private, as
   a new package of an organisation is. An owner makes it public once,
   in the package's settings, and nothing in a run can. Until then a
   pull without a login is refused.
3. **Access to `aontu-lang/web`**, for CG5.
4. **The kind under a hover.** Since LS2 both servers call `null`
   *null* and a `path(...)` value *path*, where TypeScript said
   *scalar*. Whether those two words stay is open.
5. **Whether to file the findings below that no ruling covers**: 1 to
   21, 33 to 36, 46 to 48, 91, 96 to 98, 102, 105 to 108, 110, 111, 113
   to 124, 127 to 129, 132 to 140, 147, 148, 166 to 170, 173 to 179,
   181, 183 to 187, 195 to 240, 242 to 247, 251, 252, 255 and 256 to
   289. Each of the others says whether it is ruled or fixed.
   And the questions in the last section, each settled conservatively in
   the building and each the maintainer's to change.
6. **The choices settled building rulings 151 to 169**, the last
   section's first part. The first of them is the one to read: after
   ruling 161 the engines part from the definition.
7. **A release of `@tabnas/parser`** whose rules share one accessor for
   `node`, which takes a third off TypeScript's time over plain data
   (finding 206).

## Found and not filed

Each was found on the way to something else, and none is in an issue.

1. **The TypeScript parser throws on an include written as a key**,
   `@"./b.aontu" : 1`, where Go refuses it with
   `multisource_not_found`. The cursor module catches the throw.
   Fixed: TypeScript refuses it as Go does, with the same code,
   message and no site; the cursor's catch stays, since
   `pack($.xs, .q, "a")` of item 5 still throws, and a cursor row
   holds it.
2. **Go's diagnostics ignore a trust profile's budgets.** `CheckVars` in
   `go/check.go` builds its own context and never reads the budgets that
   `DiagnosticsTrust` sets. TypeScript's diagnostics apply them.
   Fixed: Go's diagnostics and deprecations take the budgets, and a
   diagnostic's hint fills in its details as TypeScript's does.
3. **The language servers read an include with a relative path from
   their working directory**, not from the document's folder.
   Fixed: both servers resolve it from the open document's folder,
   under the same include root as before.
4. **`aontu model why` through a call's argument**: TypeScript lists the
   value the argument read, and Go does not.
   Fixed: Go stamps a call's answer with the call's site and
   provenance as TypeScript does, so both list it.
5. **The TypeScript parser overflows its stack** on a call whose first
   argument is an absolute path, the second a relative one, with a
   third after it, `pack($.xs, .q, "a")` or `match($.xs, .q, 1)`, on
   three paths, `match($.p, $.q, $.r, 2)`, and on `at($.xs, -1, -1)`,
   where Go answers. The IS3 family; the release should settle it.
6. **A bound whose argument holds `_` reads nothing in a trial.**
   `pick(filter($.xs, {a: above(at(_, b))}), a)` keeps nothing in both
   engines, and so does `above(.b)`, which is why the comprehension
   guide writes a condition over two fields with `match` and `sub`. In
   TypeScript, `rebuild` in `ts/src/val/PlaceVal.ts` replaces `peg` but
   not the constraint's `pending.args`; the Go cause is not traced. It
   bears on C5.
   Fixed: ruling 56; the fill of the hole reaches a waiting bound's
   arguments in both engines, so `{a: above(at(_, b))}` keeps the
   members whose `a` is above their `b`; `{a: above(.b)}` still names
   nothing, as the reference says.
7. **A list that `pick` or `sort` answers, copied whole into a
   template, is `no_path`** in both engines: `b: pick([$.a], y)` with
   `out: each([1, 2], {v: $.b})`, where the path twin `b: [$.a.y]`
   generates. The fold's list does not keep its members' relative reads.
   Fixed: ruling 56; a member a fold answers is a value read, as a
   reference's copy is, in both engines.
8. **A filter in an `emit` body still reads nothing** and answers `[]`,
   the defect #754 fixed for the other generators; the definition's
   rows eh6 to eh11 of `test/spec/def-path.tsv` hold today's reading,
   so it is a question for a ruling before it is fixed.
   Fixed: ruling 55, the definition's decision 111; a filter in a body
   member reads the member in both engines. Rows eh6 to eh11 keep their
   reading after all: each has the filter as a body element, which is
   evaluated before the piece is spliced.
9. **Go's poset comparison does not pass `--text-ext` to `subsume`**,
   where TypeScript does. Older than the operand work.
10. **The hint for `unexpected` says the text is not valid aontu
    syntax**, even where the operand is a YAML or TOML file read as
    data; and a `--var` beside a `.toml` operand is not refused as
    unread, since the commands' data-extension lists stop at the
    include's older set.
11. **The `format_unknown` hint still says "the nineteen"**, with the
    three encodings named beside; and the recognizer's step limit caps
    `format(base64)` at about 210,000 characters, `base64url` at about
    170,000 and `hex` at about 500,000, refused as `parse_failed`.
12. **A reference's printed form quotes only an alias-shaped segment.**
    `$."a b"` prints as `$.a b` and `$."a.b"` as `$.a.b`, which do not
    read back; both ports, older than the quoting of `%` names.
    Fixed: ruling 94; both ports quote any segment a bare name cannot
    spell, in canon, error frames, `model why` and the language
    servers' sites, so `$."a b"` prints as written and reads back.
13. **The error path of a refused `key("x")` in an emit's `replace`
    value differs**: `$.a.o.0.replace.K` in TypeScript, `$.a.o.K` in Go,
    after #786's fix; no row pins it.
    Fixed: ruling 89; both ports report the refusal at the replacement's
    place, `$.a.o.K`, as the clone at the place of the emit in
    `replacements` of `ts/src/val/EmitFuncVal.ts` already did, and rows
    `emit-replace-key-refused-path` and `-in-each` of
    `test/spec/gen-emit.tsv` pin the whole message in both.
14. **A named emit table written as a map does not bind `_` for a filter**
    whose condition climbs to it: `%T = {match: any, body: [{lim: _, f:
    filter($.l, min(..lim))}]}` with `emit([2, 3], %T)` takes any `f` in
    both engines, even `f: [1]`, where the `emit(_, t)` form and the
    definition bind the hole per node and refuse it. Found by the
    definition's probes for ruling 87; no row.
    Fixed: ruling 98; both ports leave a body an emit takes as its table
    as written, as the `emit(_, t)` form's, so the hole binds per node
    and rows `emit-map-table-hole-*` of `test/spec/gen-emit.tsv` pin it.
15. **A node path in a named emit table written as a map is `no_path`**
    in both engines, `%T = {match: any, body: [.k]}` with
    `emit([{k: 1}], %T)`, where the `emit(_, t)` form and the definition
    read the node. Found with 14; no row. Whether such a table's node
    paths read the node is the ruling to ask for.
    Fixed: ruling 99; both ports read the node, as the `emit(_, t)`
    form does, in rows `emit-map-table-node-path*`, `-nested*` and
    `-recursive*` of `test/spec/gen-emit.tsv`; a name nothing takes as
    a table still reads at its own place.
16. **TypeScript parses `s: [&: @"file"]` as a syntax error**, a spread
   template that is an include, in a list, where Go accepts it;
   `DIVERGENCE.md` does not record it.
   Fixed: ruling 113; both ports parse it, and each element reads the
   file as a template member; Go parses an include as a list pair's
   value, so a destructure as a list element is refused
   `alias_not_toplevel` at its head in both (#518), in rows
   `spread-list-include*` and `alias-import-list-element*`.
17. **TypeScript's error frame for an included file's site prints the
   entry document's lines**, a pre-existing misframe.
   Fixed: ruling 113; it held only where the caller gave no file
   reader, as the shared runner and the API do, and not in the CLI.
   TypeScript now frames with the text the parse read, as Go does, and
   rows from `ff-conflict` of `test/spec/root-paths.tsv` pin the path,
   the position and the file's line for each site an included file can
   own.
18. **A key a file lands under that the address grammar cannot spell
   refuses the file's `$` captures as `path_address`**, in both engines,
   since the grammar has no quoting: joined, `"a.b"` would have named
   another node, which the review of the tenth pull request found.
19. **The `web/` playground bundle carries the old `alias_not_toplevel`
   hint**, a generated snapshot RP2 left as it was.
   Fixed: ruling 113; the bundle and the page are rebuilt from the
   current `ts/dist` by `node build.mjs` in `web/build`, and the smoke
   run's sandbox gains `structuredClone`, which the engine now calls and
   every browser has, so `node smoke.mjs` passes all its checks.
20. **The definition's build of `spec/Oracle/PathsSources.lean` peaks near
   13 GB of memory**, so one Lean build runs at a time, with nothing
   heavy beside it. On 2026-12-05 the kernel killed the build at
   13.7 GB with only a prose check of a few hundred megabytes beside
   it, so nothing at all runs beside it, and it is rerun alone. The
   peak is one proof, `filterCondCases_reads`, 13.5 GB on its own,
   and the module's other proofs can overlap it: on 2026-12-09 the
   build was killed alone, and finished when rerun with
   `LEAN_NUM_THREADS=1` (#1214). The module now checks its proofs one
   at a time itself (`set_option Elab.async false`), so a plain
   `make spec` builds it, in seven minutes, the machine peaking about
   300 MiB under the 13.35 GiB a build in this container may use; its
   next growth needs that proof's case list split across theorems.
21. **`model why` prints the conjunct of a captured address doubled**,
   `path(path($.a))` for `q: path($.a)`, in both engines and in the
   entry document as in a file: the conjunct's canon wraps the address
   value, which already prints as `path($.a)`, in the call again. Older
   than part 8; row `why-filed-capture` of `test/spec/why.tsv` pins
   today's printing and moves with the fix.
   Fixed: ruling 117; a call that captured a written address has that
   address as its canon, in both ports, so the row prints `path($.a)`,
   and `why-entry-capture` pins the entry document's.
22. **A held link is framed at different sites in the two engines**
   where a closed disjunction's arm carries a list spread and the list
   is written twice. With
   `R: type(close({p: true, g: [&: relate() & path]}) | close({p: false, g: [&: relate() & path & neq(path($.a))]}))`,
   `a: {}`, `b: {}`, `rs: close({&: $.R, m: {p: false, g: [path($.b)]}})`
   and `rs: m: g: [path($.b), path($.a)]`, both engines answer
   `listval_required` at `$.rs.m.g.1`; TypeScript frames the element
   `path($.a)` of the last line, Go the arm's `relate()`. The two meet
   the conjuncts in different orders, which before #474 showed only in
   the frame's values: both said `constraint` at the same two sites,
   TypeScript printing `relate()&path($.a)` beside
   `path&neq(path($.a))` and Go `path($.a)` beside `neq(path($.a))`. No
   shared row frames it.
   Fixed: ruling 125; a held link is framed at the address it holds,
   the `path()` the document writes, in both engines (`answersAt` in
   `ts/src/val/FuncBaseVal.ts`, `ts/src/val/RelateFuncVal.ts` and
   `go/func.go`), so a dangling link in a spread's template is framed
   at the member's `path()`; rows `frame-held-link*` of
   `test/spec/path.tsv` and `rel-*-framed-at-the-address*` of
   `test/spec/rel.tsv`.
23. **The two language servers report a parse refusal differently.**
   TypeScript sends a `parse` diagnostic with no code at 0:0 and the
   coded one at the refusal's site; Go sends one coded diagnostic at
   0:0 with the full message. It holds for every parse refusal,
   `multisource_not_found` as much as LV1's `version_newer`, and is
   older than LV1; the language-server tests assert the code alone. One
   coded diagnostic at the site, in both, would end it.
   Fixed: ruling 125; both servers send one diagnostic with the
   refusal's code, one character long at its place, its message the
   first line of the CLI's text, a refusal inside an included file
   standing at the `@` of the outermost include the document writes
   (`refusalDiagnostic` in `ts/src/lsp.ts`, `CheckVars` in
   `go/check.go`); tests `refusal-is-one-diagnostic-at-its-site` in
   `ts/test/lsp.test.ts` and `TestDiagnosticsRefusalIsOneAtItsSite` in
   `go/lsp/lsp_test.go`. On the way, Go counts a syntax error's column
   in UTF-16 as TypeScript does, both frame a data file its reader
   refuses in that file, which ends the divergence of a malformed
   config file's prose, and Go's server names the attempt as
   TypeScript's does.
24. **`+` writes its canon without grouping its operands.** Its canon is
   the two operands' canons side by side (`PlusOpVal`'s `canon` and
   Go's), so a compound operand loses its parentheses:
   `x: "a" + (string & len(3))` and `x: ("a" + string) & len(3)` both
   canonicalise to `"a"+string&len(integer&min(3)&max(3))` and share one
   hash in both engines, and `("a" | "b") + "z"` writes
   `"a"|"b"+"z"`. Reparsing such a canon can change its meaning:
   `x: path($.b) + (path($.a) & len(3))`, held by #474 and `incomplete`,
   writes a canon that reparses to a `constraint` error. Older than
   #474, which adds the held path value as one more way in. Grouping
   any operand whose canon has an operator binding looser than `+`, in
   both engines, would end it, and changes the canon and the hash of
   every document it touches.
   Fixed: ruling 124; an operand whose canon holds `&` or `|` outside
   its brackets and strings is written in parentheses, and so is a sum
   on the right, since `+` is not associative (`operandCanon` in
   `ts/src/val/PlusOpVal.ts` and `go/op.go`); rows `plus-canon-*`,
   `plus-hash-*`, `plus-hcanon-*`, `plus-sum-*` and `plus-held-path-*`
   of `test/spec/plus.tsv`.
25. **A view label reads the address of a path value its constraint
   refuses.** With `a: {owner: path($.c) & len(9), dependsOn: [&:
   relate(), path($.b)]}`, `b: {owner: "t2"}` and `c: 1`, `aontu view
   graph --label owner` labels `a` as `$.c` in both engines (`fieldOf`
   in `ts/src/view.ts`, `viewFieldOf` in `go/view.go`), where
   `owner: string & len(9)` labels it `a` with `unresolved_field`. The
   label reads the address text and not the constraint #474 holds on
   it; reading it as unresolved where the constraint refuses would end
   it. Found in the sweep of the review fixes on #1217.
   Fixed: ruling 126; a label or a group gives no field where the
   constraint a path value holds refuses its address, so the node is
   `unresolved_field` (`fieldOf` in `ts/src/view.ts`, `viewFieldOf` in
   `go/view.go`); rows `graph-*-held-address-*` of
   `test/spec/view.tsv`.
26. **TypeScript's `file()` takes a path value as its name, where Go
   refuses it.** With `svc: {a: {n: "a"}}` and
   `out: file(path($.x), emit($.svc, {match: n: string body: ["line " + .n]}))`,
   `aontu trace` in TypeScript names the file `$.x`, held constraint or
   not, and Go answers `invalid-arg` at `$.out`. Not about held values
   and not registered in `DIVERGENCE.md`; TypeScript reading strings
   only, as Go does, would end it. Found in the same sweep.
   Fixed: ruling 126; TypeScript's `file()`, as every component's call,
   takes a string or a map for its spec, as Go's does (`resolve` in
   `ts/src/val/CmpFuncVal.ts`), with the same message in both; rows
   `cmp-spec-*`, `cmp-folder-spec-path` and `cmp-name-path` of
   `test/spec/cmp.tsv`.
27. **A default's canon drops its operand's grouping**, as `+`'s did
   before ruling 124. `PrefVal`'s canon (`ts/src/val/PrefVal.ts`,
   `go/pref.go`) writes `*` before its operand's canon as it is, so
   `x: *(1|2)` and `x: *1|2` share the canon `{"x":*1|2}` and one hash
   in both engines, though the first is `disjunct_no_gen` and the
   second `{"x":1}`; so do `x: *(string & len(3))` and
   `x: (*string) & len(3)`. Ruling 124's scan, with every infix
   operator as looser than `*`, would end it, and would change the
   canon and the hash of such a document. Found in ruling 124's sweep.
   Fixed: ruling 126; a default groups an operand whose canon writes
   `&`, `|` or `+` outside its brackets and strings, and a default a
   meet has narrowed groups only `|` and `+`, so it reads back as that
   meet (`prefText` in `ts/src/val/PrefVal.ts` and `go/pref.go`, which
   the hash form and `model get` share); rows `pref-canon-*`,
   `pref-hash-*`, `pref-hcanon-*` and `pref-query-*` of
   `test/spec/pref.tsv`, three stored rows moving.
28. **The two engines write a meet of three terms inside a `+` operand
   differently.** `x: "a" + (string & re("a") & re("b"))` canons as
   `"a"+(re("a")&re("b")&string)` in TypeScript, which flattens and
   orders the meet, and as `"a"+((re("a")&string)&re("b"))` in Go,
   which keeps the nesting it parsed, so the two hashes differ; so they
   did before ruling 124, without the outer parentheses. Not
   registered in `DIVERGENCE.md`; Go writing the meet as TypeScript
   does would end it. Found in the same sweep.
   Fixed: ruling 126; Go's meet keeps the terms it normalises, as
   TypeScript's does (`go/conjunct.go`), so a meet held in a `+`
   operand, or in a call that waits, is written flattened and in canon
   order in both; rows `plus-*-meet-of-three*` of
   `test/spec/plus.tsv`.
29. **A rider inside a `+` operand is written twice in canon**, in both
   engines: `x: (string & gen({case: "upper"})) + "a"` canons as
   `{"x":(string&gen({"case":"upper"})&gen({"case":"upper"}))+"a"}`.
   Older than ruling 124. Found in the same sweep.
   Fixed: ruling 126; the meet gives a rider to a copy of the term it
   lands on and keeps the term as written (`unheld` in
   `ts/src/val/ConjunctVal.ts` and `go/conjunct.go`), so `meta()`,
   `deprecate()`, `acyclic()` and `gen()` are written once; rows
   `plus-*-once*` of `test/spec/plus.tsv`.
30. **Seven older defects met while fixing findings 22 and 23**, six
   of them differences between the engines, none registered in
   `DIVERGENCE.md`:
   - `a: 1` and `b: $.%foo` is `alias_in_path`, framed at 2:4 in
     TypeScript and at 2:5 in Go;
   - `x: 9007199254740993` is `lossy_integer_literal`, one character
     saying "Cannot resolve value" in TypeScript's language server and
     sixteen saying "Cannot resolve value: nil" in Go's;
   - beside `a: {}` and `b: {}`, `x: [&: neq(path($.a))] & [path($.b)]`
     canons its template as `neq(path(path($.a)))` in Go and as
     `neq(path($.a))` in TypeScript;
   - in finding 22's document, TypeScript's `ConjunctVal` changes the
     shared spread template in place, so the two canons of the template
     differ;
   - with `a: {}`, `b: {}`,
     `R: type({p: false, g: [&: relate() & path & neq(path($.a))]} | {p: true, g: [&: relate() & path]})`
     and `rs: close({&: $.R, m: {p: false, g: [path($.b)]}})`, Go's
     `vet` of the data `{}` is invalid, `empty` at `$.rs.m`, and
     TypeScript's valid;
   - a chain of 1100 colons is `internal` at 2:2752 in TypeScript and
     `unify_cycle` at 2:3001 in Go;
   - and `x: }` is `elided_value` framed at the document's start, in
     both alike.
   Fixed: ruling 127 (#1236). The alias segment is framed at the
   reference's start in every spelling; Go's diagnostic of a refused
   literal names no value; Go prepares `path()` into a new list, so the
   template reads as written and `vet` is valid; both engines meet a
   template through a copy (`templateCopy` in
   `ts/src/val/ConjunctVal.ts` and `go/marks.go`); a value nested past
   the depth budget is `max_depth` before it evaluates, in both
   (`pastDepth` in `ts/src/aontu.ts` and `go/lang.go`); and an elided
   value is framed where its value was due, `x: }` at the `}`.
31. **Three differences between the engines met building ST1**, none
   held by a shared row and none registered in `DIVERGENCE.md`:
   - `a: 1`, `b: 2` and `v: sort([path($.b), path($.a)])` sort the
     addresses as text in TypeScript and are `sort_domain` in Go;
   - `d: [{n: 1}]` and `v: pick($.d, path(.n))` are `pick_key` in
     TypeScript and `invalid-arg` in Go;
   - and `v: min("a") & unique("k")` canons as itself in TypeScript
     and is `constraint` in Go, whose emptiness check counts a
     `unique()` projected on the string domain (`go/constraint.go`)
     where TypeScript's doesn't (`ts/src/val/ConstraintVal.ts`).
   Fixed: ruling 127 (#1236); TypeScript moves to Go's answers,
   `sort_domain`, `invalid-arg` and `constraint`, as the reference and
   the definition say.
32. **Three things alike in both engines met building ST1:**
   - a lone default path value, `v: *path($.a)`, exports to JSON
     Schema as `{"default":"$.a","minLength":1,"type":"string"}` with
     no recorded loss, where `*semver("1.2.3")` records one;
   - `docs/trust.md` names no budget for the format reader, whose step
     bound a `semver` read shares with `format()`;
   - and the package resolver orders versions by a dotted numeric
     compare with no pre-release rule (`VersionCompare` in `go/pkg.go`,
     `versionCompare` in `ts/src/pkg.ts`), which the `semver` type's
     precedence could replace.
   Fixed, the first two: ruling 127 (#1236); the export records
   the loss for `*path($.a)`, and `docs/trust.md` names the step bound,
   1000000. The third is no defect of what the resolver promises, and
   is not ruled.
33. **The two CLIs word a missing file differently.** Every verb that
   reads a file writes the host's own text after `cannot read <file>: `,
   so `aontu fmt missing.aontu` prints
   `ENOENT: no such file or directory, open 'missing.aontu'` in
   TypeScript and `open missing.aontu: no such file or directory` in
   Go, both exiting 2. Neither a row nor `DIVERGENCE.md` holds it.
   Wording the refusal aontu's own way in both, as ADR-105 has aontu
   define what a host only reports, would end it. Found building LV3.
34. **The guide's word count matches `wc -w` only in a UTF-8 locale.**
   `ts/test/agents-guide.test.ts` says it counts as `wc -w` does, and
   in the C locale `wc -w AGENTS.md` gave 1175 where the test counted
   1209. Found building LV5.
35. **A call on text frames a meet of three terms differently in the two
   engines.** `x: upper(string & re("a") & re("b"))` is `invalid-arg`
   in both; TypeScript frames it at 1:4 and names
   `upper(re("a")&re("b")&string)`, Go at 1:19 and names
   `string&re("a")&re("b")`. Older than ruling 126. Found fixing
   finding 28.
36. **`test/spec/cmp.tsv` says in its header that its expectations were
   taken from the canonical port**, where every row is obtained from
   both engines agreeing. Found fixing finding 26.
37. **The two language servers place a refusal inside a loaded document
   at that document's coordinates, applied to the open one.** Open
   `@"./incconf.aontu"` and `b: 1`, where `incconf.aontu` holds
   `c: 3` and `q: 1 & 2`: TypeScript ranges the `scalar_value` at 1:7,
   by the loaded file's row and column, and Go at 0:12, by its byte
   offset. An elided value there agreed only by chance, both framing it
   at a map's start; framed where its value was due by ruling 127, it
   now differs too, 1:4 against 0:8. The CLI and `vet` frame both in
   the loaded file, alike. Placing such a refusal at the include that
   loaded it, in both servers, which `placeOf` in `ts/src/lsp.ts` and
   `Check` in `go/check.go` already intend for a loaded root value,
   would end it. Ruled to be fixed so, in both servers: ruling 134.
   Found building ruling 127. Fixed in #1252.
38. **A data key spelling a declared alias's name crashes TypeScript.**
   `"%t": 1, %t =` is "Cannot read properties of null" in TypeScript
   and `{"%t":1}` in Go; with `, y: %t` added, TypeScript still crashes
   and Go frames `$.y` at 1:1. No shared row can hold it while
   TypeScript crashes. Found building ruling 127. Ruled to be fixed,
   in both engines: ruling 139. Fixed in #1252: the quoted key is a key
   beside the declaration, `{"%t":1}` in both.
39. **An alias declaration as a list element has two paths.**
   `a: [%t =]` is framed at `$.a.0.%t`, 1:9, in TypeScript and at
   `$.a.0`, 1:4, in Go. Found building ruling 127. Ruled to be fixed,
   in both engines: ruling 139. Fixed in #1252: `$.a.0` in both.
40. **Go frames a refused key inside a loaded document in the document
   that loads it.** A loaded file holding `x=y: 1` is `bare_punct` at
   `inc2.aontu:2:2` in TypeScript and at `p.aontu:1:7` in Go, whose
   `keyRefusal` records the file but never reads it. Found building
   ruling 127, which gave elided values their file the same way.
   Ruled to be fixed, in the CLI and `vet`: ruling 139. Fixed in
   #1252.
41. **A repeated key whose later value is elided answers two ways.**
   `a: 1` then `a:` is `{"a":1}` in TypeScript and `parse_unknown`,
   with no site, in Go; through a load the two engines differ the same
   way. `elided_value` in both would end it. Found building ruling 127.
   Ruled to be fixed so: ruling 139. Fixed in #1252.
42. **An elided key pattern in a list is no error.** `x: [&:]` answers
   without one in both engines, where `x: {&:}` is `elided_value`.
   Found building ruling 127. Ruled to be `elided_value` too: ruling
   139. Fixed in #1252.
43. **The depth budget's trip depends on the order of evaluation.**
   `y: {z: $.x}` written before an `x` nested 997 deep is
   `unify_cycle` in both engines, where the value itself is within the
   budget; the rows of ruling 127 hold that order. Found building
   ruling 127. Ruled to be recorded in `docs/trust.md` as a known
   limit, the budget unchanged: ruling 139. Recorded in #1252.
44. **TypeScript windows a long line in an error's excerpt**, where Go
   prints it whole. Found building ruling 127. Ruled: Go windows it as
   TypeScript does, ruling 139. Fixed in #1252.
45. **`docs/trust.md`'s list of the codes a budget raises names no
   `max_depth`**, nor `alias_budget`, `module_depth`,
   `view_rows_exceeded` or `jsonschema_budget`. Found building ruling
   127. Ruled to be named: ruling 139. Named in #1252.
46. **The `scalar_text` hint shows `semver`'s examples whatever the
   type.** `v: date("2026-02-30")` prints `Examples: v: semver("1.2.3")
   -> ...` under "This text is not a date", in both CLIs alike, and so
   do `duration("PT0.5S")` and `time("12:59:60Z")`. Message quality,
   not a wrong answer. Found building ST7.
47. **`string & date` refuses as `scalar-type` with the numeric-leaf
   hint**, whose examples are `number & integer` and `float & integer`
   and say nothing of a scalar type beside `string`. Both CLIs alike.
   Found building ST7.
48. **"ruling 133" still names the design note's decision 133** in
   `docs/tutorial-definition.md`'s prose, in `spec/Oracle/ArgValue.lean`,
   whose header line the oracle prints into generated rows, and in
   comments of 13 shared row files, where the plan's ruling 133 is now
   the order of durations. `spec/Aontu/Verdict.lean`'s comments say
   "decision 133" since the merge of ST2's definition, except the two
   the tutorial quotes, which state the rule without a number, since a
   published page cites none. A published page carries "ruling 133"
   only because the style gate has no pattern for it. Found merging
   ST2's definition.
49. **Go reports four problems inside an included file without the
   file that writes them**: an unknown variable that starts a path,
   `$ba.r`; an unbound hole; an alias below the top level; and an
   argument of `export`. Go's CLI frames them in the including file,
   where TypeScript's names the included file, and Go's server reads
   their place in that file as a place in the document. Found building
   ruling 134. Ruled to be fixed in Go's engine: ruling 142.
50. **A cycle value has no source position in TypeScript.** Rows 106 to
   109 of `test/spec/recursion.tsv`, included as `v: @"./inc.aontu"`:
   one `unify_cycle`, for `relate($.t.D)`, has no position in
   TypeScript and one in Go. Found building ruling 134. Recorded by
   ruling 143.
51. **The engines place an alias's value differently.** Row 194 of
   `test/spec/alias.tsv`, `%m = 1`, `z: %m = 2`, `y: %m`: TypeScript
   names the `%m`, Go the `2`, as the open document and through an
   include alike. Found building ruling 134. Recorded by ruling 143.
52. **The engines place a data file's values differently.**
   `@"./obj.json"` then `q: 1`, with `obj.json` holding `{"q": 2}`, is
   placed at 0:0 by TypeScript's server and 1:3 by Go's, and a meet of
   a data file's value with another names its two values in opposite
   orders. Found building ruling 134. Recorded by ruling 143.
53. **A deprecation in an included file is placed at its row and column
   in TypeScript, and at its byte offset in Go**, each read as a place
   in the document. Found building ruling 134. Recorded by ruling 143.
54. **TypeScript crashes on a value include of a file holding
   `foo = 1`.** `pastDepth` in `ts/src/aontu.ts` reads `val.site.load`
   on a value with no source position, and the CLI exits with
   "unexpected error"; Go answers `bare_punct`. Found building ruling
   134. Ruled to be fixed: ruling 143. Fixed in #1268: both engines
   answer `bare_punct` at `$.v.1`.
55. **An include of a value that is not a map, merged into a map, is a
   conflict in TypeScript and nothing in Go.** `b: 1` then
   `@"./one.aontu"`, with `one.aontu` holding `1`, and a text file
   included as a bare member, are refused by TypeScript and dropped by
   Go. Found building ruling 134 and BT3. Ruled to be fixed: ruling
   143. Fixed in #1268: it meets the map that holds it, so both
   engines refuse it as `map`, as `{b: 1} & 1` is.
56. **A list written without brackets drops its spread in TypeScript.**
   `1, &: string` is `[1]` in TypeScript and `no_scalar_unify` in Go,
   which keeps the spread as both do with brackets. Found building
   ruling 139. Ruled to be fixed: ruling 143. Fixed in #1268, each
   element now pathed at its own index in TypeScript too.
57. **An elided value in a declaration nothing uses is refused by
   neither engine**: `%t =` and `%t = {a:}` generate `{}`, where an
   unused body that is ill-formed is refused. Found building ruling
   139. Ruled to be refused: ruling 141. Fixed in #1268.
58. **A declaration after a key's colon has the defects finding 39 had
   in a list element.** `a: %t =` is `path_cycle` in both engines, and
   `a: %t =, y: %t` is `path_cycle` in TypeScript and `elided_value` in
   Go. Found building ruling 139. Ruled to be fixed as for the
   element: ruling 141. Fixed in #1268.
59. **The canonical text of a large bytes include does not read back.**
   An include reads a file's bytes whole, but `bytes()` reads its text
   under the format reader's step bound, so the canon of a file past
   about 157,000 bytes is refused as `scalar_text` when read back, in
   both engines. Reading `bytes()` text by a direct decoder with no
   step bound would end it. Found building BT3. Fixed in #1270 by ruling 144.
60. **`docs/test-coverage.md` heads its Go list "129 marked sites"**,
   where its own command counts 135, before BT3 and after it. Found
   building BT3. Fixed in #1270: the build writes the page's counts.
61. **Four writers of the definition's oracle print an expected JSON
   cell without doubling a backslash**, in `spec/Oracle/Gen.lean` and
   `spec/Oracle/Custom.lean`. None of their rows holds one yet; the
   writer of the generated rows was fixed when row ig3 needed it.
   Found building the definition of ST4 to ST6. Fixed in #1268: one
   helper writes every expected cell.
62. **The definition holds no row for a scalar type's output option**,
   which both engines refuse with `gen_option` by decision 138 and the
   definition refuses through `Shape.typed`. Found building the
   definition of ST4 to ST6. Fixed in #1268: 198 rows of
   `test/spec/def-path.tsv`, eleven types by six options by three
   modes, answered alike by the definition and both engines.
63. **An elided spread in a list without brackets in parentheses, or
   opening with an expression, is dropped silently**, in both engines:
   `a: (1, &:, 2)` generates `{"a":[1,2]}` and `1 & number, &:`
   generates `[1]`, where `1, &:` is refused. Found building ruling
   143. Fixed in #1270 by ruling 147.
64. **A spread among a call's arguments**: `x: upper(a, &: string)` is
   `{"x":"A"}` in TypeScript and `invalid-arg` in Go, and
   `x: len(1, &: number)` is `mapval_no_gen` in TypeScript and
   `func_arity` in Go. Found building ruling 143. Fixed in #1270 by ruling 147.
65. **The renderers frame a value with no position differently**: Go
   prints `<no-file>:-1:-1`, TypeScript `file:-1:-1` once the value has
   a file, so an included list without brackets carries no file in
   TypeScript and the two show different excerpts. Found building
   ruling 143. Fixed in #1270 by ruling 147.
66. **Go frames a reference in a parenthesised list's spread at
   -1:-1**: `a: (1, &: $.nope)`, which TypeScript frames at 1:11.
   Found building ruling 143. Fixed in #1270 by ruling 147.
67. **TypeScript prints one refusal three times**:
   `x: join([a, 1, $.nope], "-")`, which Go prints once. Found building
   ruling 143. Fixed in #1270 by ruling 147.
68. **Go's message for `a.b.c d:1` holds a NUL** where TypeScript's
   names `.a.b.c`. Found building ruling 143. Fixed in #1270 by ruling 147.
69. **The engines name a conflict with an included list in different
   orders** when the list opens with an expression. Found building
   ruling 143. Fixed in #1270 by ruling 147.
70. **`aontu fmt` breaks a list without brackets that holds a spread**:
   it writes `1, &: string` on two lines neither parser reads, and
   `a: (1, 2, &: number)` as `a: (1, 2, { &: number })`, both refused
   as `format_check`. Found building ruling 143. Fixed in #1270 by ruling 147.
71. **An unused declaration's body is refused for an elided value
   alone**: `%t = {a: 50%}`, `%t = {%u = 1}`, `%t = {x=y: 1}` and
   `%t = type({a:})` generate in both engines, while `vet` refuses
   them. Found building ruling 141. Fixed in #1270 by ruling 147.
72. **Elided values inside values never generated are accepted**:
   `t: type({x:})`, `t: hide({x:})` and `t: {&: {x:}}` with no members
   generate in both engines. Found building ruling 141. Fixed in #1270
   by ruling 147.
73. **`vet`'s data role places an elision that arrives through a
   reference at the declaration that references it**: data
   `%u =, %t = %u, k: 1` gives `$.%t`, where evaluation refuses
   `$.%u`. Found building ruling 141. Fixed in #1270 by ruling 147.
74. **The servers' message names `nil` for an elision raised during
   unification**, `Cannot resolve value: nil`, where one found in the
   tree reads `Cannot resolve value`. Found building ruling 141. Fixed
   in #1270 by ruling 147.
75. **A spread template's elided value has two paths**:
   `b: {&: {x:}, a: {}}` is refused at `$.b.&.x` in TypeScript and
   `$.b.x` in Go. Found building ruling 141. Fixed in #1270 by ruling 147.
76. **`aontu fmt` refuses a document with more after an elided value on
   its line**, such as `a:, d: 4`, since it writes the rest on the
   next line, where it reads as the value. Found building ruling 141.
   Fixed in #1270 by ruling 147.
77. **TypeScript prints an unknown variable inside a path nine times**:
   `K: $ba.r`, which Go prints once. Found building ruling 142. Fixed
   in #1270, as a defect of finding 67's kind.
78. **Go's `invalid-arg` refusal does not carry its call**:
   `K: upper($x)` is `Cannot resolve value: upper($"x")` at 1:4 in
   TypeScript and `Cannot resolve value: nil` at 1:10 in Go, and
   through an include Go frames the including document. Found building
   ruling 142. Fixed in #1270, as ruling 142 did for four other
   codes.
79. **An include of a list with brackets into a map** was `map` in
   TypeScript and nothing in Go. Found building ruling 142. Settled by
   ruling 143, in #1268.
80. **The divergence ledger's entry for #331 is stale**: its second
   input no longer refuses in either engine. Found building ruling
   142. Settled in #1270.
81. **The TypeScript server places a conflict between a data file and
   the document at the include**, where `docs/lsp.md` and the Go
   server place it at the document's operand. Found building ruling
   142. Fixed in #1270.
82. **TypeScript's `vet` sites a missing include in the schema at
   -1:-1**, where Go's `vet` and both CLIs use the include's place.
   Found building ruling 142. Fixed in #1270.
83. **Both formatters refuse a map whose only entry is an alias
   declaration**: `z: { %m = 1 }` would be written `z: %m = 1`, another
   document. Found building ruling 142. Fixed in #1270.
84. **TypeScript's formatter crashes on a long flat chain**:
   `a: 1 & 1 & ... & 1` with 1300 members exhausts the stack, where Go
   formats it and TypeScript evaluates it. Found restoring the coverage gate.
   Fixed in #1270.
85. **`docs/test-coverage.md`'s table of shared rows is stale**: 121
   files where the tree holds 170, and the counts in each of its
   tables have drifted. Found restoring the coverage gate. Fixed in #1270.
86. **`aontu fmt` refuses as `max_depth` a document nested in 1000
   parentheses that both engines evaluate**, since the formatter
   counts a parenthesis as a level and the parse does not. It stays,
   and the formatter's page says so under ruling 147. Found restoring
   the coverage gate, which it reaches.
87. **A package file's lists were read from above the confinement
   root**: under a root inside a package, an include read by the
   lists of the package's `pkg.aontu` outside the root, in both
   engines. Found in the review of #1252. Fixed in #1252.
88. **Go's poset comparison dropped `--bytes-ext`**, so `view` refused
   a bytes include that TypeScript compared, with no diagnostic. Found
   in the review of #1252. Fixed in #1252.
89. **The two engines read an extension name differently.**
   TypeScript's trim strips a trailing U+FEFF that Go keeps, Go's strips
   a trailing U+0085 that TypeScript keeps, and Go lowercases U+0130 to
   `i` where TypeScript writes `i` and U+0307. Both also accept a
   no-break space around a name and the Kelvin sign, which the package
   system's schema refuses. Found by the package system's change for
   ruling 145. Fixed in #1270 under ruling 147: an extension name is ASCII
   in both engines.
90. **The client passes an archive whose package file's lists are
   refused** when its manifest names no lists, although the manifest
   mint refuses such a package file. Found by the package system's
   change for ruling 145. Fixed in #1270 under ruling 147: the acquisition
   refuses it as lists that disagree.
91. **The package system's `Manifest.json` carries no pattern for an
   extension**: its export of `length(min(1)) & [&: $.T.Extension]`
   writes `items: {}`. Both engines here export a plain path template
   as a `$ref`, so the case is that form under the package system's
   pinned engine. Found by the package system's change for ruling 145.
   To check, then file.
92. **Three items for the package system**, recorded in its pull
   request: its step 19 reads a file admitted as bytes as text; the
   client text for acquire and sync in `aontu-lang/mod` does not name
   the lists yet; and its Worker pins an engine release that does not
   read the lists, so a file only the lists admit waits on the release
   of 0.77.0.
   Fixed: aontu-lang/system#42, aontu-lang/system#43 and
   aontu-lang/mod#14.
93. **Module resolution under a confinement root reads above the
   root.** The walk for a project's root climbs to the filesystem
   root in both engines, so an alias declared only in a `pkg.aontu`
   above the root resolves, a lockfile above it is checked, and a
   module vendored only above it is read and then denied, where the
   trust contract says package resolution never runs under a root.
   Both engines agree at every step. Found fixing the review of #1252.
   Fixed in #1270 by ruling 148.
94. **`view poset` prints `aontu: nothing to draw` on stderr while it
   draws a poset**, the same bytes in both engines. Found fixing the
   review of #1252. Fixed in #1270.
95. **The two libraries part on an entry path that does not exist**:
   TypeScript's `generate` throws an unexpected `ENOENT` where Go's
   reads the includes beside it. The command line never meets it; a
   host naming an unsaved buffer would. Found fixing the review of
   #1252. Fixed in #1270, as Go answers.

Findings 96 to 129 were found building rulings 144 and 147 to 149. Each
was run in both engines, on the build's base and on the build, and none
is fixed unless it says so.

96. **A file path's extension is lowercased by Unicode rules**, where
    an extension name is now ASCII: `@"./conf.İNI"` is
    `include_extension` in TypeScript and reads as INI in Go, and
    `pkg manifest` of a package holding that file refuses in TypeScript
    and mints in Go. A defect of ruling 147's kind; the answer that
    matches the extension names reads a path's extension by ASCII
    alone.
97. **Both engines mint an archive that every consumer refuses**: a
    package with `text_ext: ["kml"]` holding `notes.KML` written with a
    Kelvin sign mints, and the consumer's path alphabet refuses the
    entry as `archive_path_invalid`. Recommended: the mint applies the
    archive's path rule.
98. **The client accepts a manifest's list that the package system's
    schema refuses**, `.MD`, `" md "` or an empty list, and reads it as
    normalised. The engines agree, and only a manifest made by hand
    shows it. Recommended: leave it.
99. **TypeScript searches `node_modules` for a relative include.** The
    file resolver of `@tabnas/multisource` tries
    `<base>/node_modules/<spec>` up to seven folders up when a file is
    not found, so `x: @"./foo.aontu"` reads `node_modules/foo.aontu`,
    and `@"../y.aontu"` from a folder reads `./y.aontu` through
    `node_modules/../y.aontu`; under `root` the second is
    `include_denied`. Go answers `multisource_not_found`. Not in
    `DIVERGENCE.md`, and no page documents it. For a ruling: question 1
    of the last section.
100. **TypeScript tries `<name>/index.<name>.aontu`** for an include
    with no extension, so `@"./lib"` reads `lib/index.lib.aontu`. Go's
    `fileResolver` tries `<name>`, `<name>.aontu` and
    `<name>/index.aontu` only. For a ruling with finding 99.
101. **Under `mem`, TypeScript with an entry `path` misses a key
    written as the include writes it**: `mem` `{"./z.aontu": "z: 4"}`
    and `x: @"./z.aontu"` read `z` with no path or with `base`, and
    not with `path`. Go reads it each way. So was every key, with an
    entry `path`, unless it was the file's whole path. Fixed in #1270,
    as a defect of ruling 147's kind.
102. **Both servers resolve a document whose folder is not on disk from
    the working directory**, by ruling 64. Since TypeScript's library
    no longer throws on such a path, both could use the folder itself.
    For a later ruling.
103. **`vet --at` reports a data-side refusal at different paths**:
    schema `a: {b: number}`, data `b: 1` and `t: {x:}`, `--at '$.a'`:
    TypeScript `$.a.t.x`, Go `$.t.x`, the same for `t: {x: 50%}`. What
    the parser refuses in the data differs so, `elided_value`,
    `bare_punct` and `literal_nil`; a conflict or an unknown call is at
    `$.a.t.x` in both. For a ruling on which path `vet` reports under an
    anchor.
104. **An elided member of a template with members is pathed apart**:
    `t: {&: {x:}, b: {}}` is refused at `$.t.&.x` in TypeScript and
    `$.t.x` in Go, at the same frame. Fixed in #1270: `$.t.&.x` in
    both, for a refused map or list there too.
105. **The servers flag no elision in a template no member takes**,
    `t: {&: {x:}}`, in both ports, since they read the unified tree and
    not what generation reaches. The other refusals of ruling 147's
    tightenings are flagged in both, at the same offsets.
106. **Go's formatter check cannot see a refusal generation never
    reaches**: `formatMeetOf` decides through `genCollect`, where
    TypeScript's `meetOf` calls `generate`. No output differs today; a
    formatter defect that changed what generation reaches would be
    caught in TypeScript alone.
107. **An elided spread that opens or closes a list in parentheses is
    `unexpected`**: `a: (1, &:)` at 1:10, `a: (1, &:,)` and
    `a: (&:, 1)`, where `a: (1, &:, 2)` and `a: [1, &:]` are
    `elided_value`. Both engines alike.
108. **The formatter breaks a two-term list without brackets whose
    second term is an elided spread**: `1, &:` is laid out as `1` above
    `&:`, which does not parse, so `aontu fmt` refuses it as
    `format_check`. Three terms format to a fixed point. Both alike.
109. **An operator raises a refusal again on every pass**: `x:$foo+1`
    prints nine identical refusals and `a:(1+$.zz)&2` eighteen, in both
    engines. Ruling 147's first frame defect fixed the same for folds
    and references; question 9 of the last section.
110. **The whole messages of 42 stored `err` and `errc` rows differ
    between the engines** below the text each row asserts, in files
    from `abnf` to `types`; each differed on the base too.
111. **`vet` places a nested declaration in a hoisted value where
    evaluation does not**: `z: %T = { %m = 1 }` is found at `$.%T.%m`
    by both `vet`s and refused at `$.z.%m` by both evaluations.
112. **`vet` and evaluation disagree on an elision in a disjunct not
    chosen**: with schema `k: number`, data `x: *{b: 1} | {a:}, k: 1`
    is invalid in `vet` at `$.x.a` and generated in evaluation.
    Fixed in #1270: evaluation refuses it there too.
113. **A key's elision reached through a reference is placed apart**:
    `b: {y: $.a}, a:, k: 1` is found at `$.b.y` by `vet` and refused
    at `$.a` by evaluation, in both engines.
114. **An alias file included under a key reports its refusal twice**,
    at `$.a.y` and `$.%m`, where at the top level it reports once:
    `a: @"r.aontu"` with `r.aontu` holding `%m = 1`, `z: %m = 2` and
    `y: %m`. Both alike.
115. **`vet` sites a parse refusal in a loaded file at that file's row
    and column in the top document**: schema `x: @"./broken.toml"`
    gives `syntax` at the schema's 2:1, which is the TOML file's place.
    Recommended: name the loaded file.
116. **Both servers place a problem of data files alone at 0:0**, as
    with two data files `@"./d1.json"` and `@"./d2.json"`, where
    `docs/lsp.md` says it stands at the include that loaded the primary
    value. Recommended: place it there, as the page says.
117. **Go's `makeNilErr` does not copy the operand's file**, where
    TypeScript's `NilVal.make` does. Read in the code; no output found
    to differ.
118. **A dangling operator that ends an output line is not a fixed
    point of the formatter**: `x: { b: 1 & }` formats to `x: b: 1 &`,
    and that to `1` above `&`. Both alike. Recommended: the writer puts
    such an operator on its own line, as a second pass would.
119. **TypeScript's formatter crashes on a chain its parser cannot
    read**, about 1,950 members joined by ` & `, with a raw
    `RangeError` stack, where evaluation of the same document reports
    an unexpected error and Go formats it. Recommended: `fmtOne`
    reports it as evaluation does.
120. **Ledger #325's Go text is stale**: `a: 0|1|...|1999` answers
    `disjunct_no_gen` at `$.a` in Go, not `max_depth`, and a `&` chain
    of 1,998 `1`s answers `unify_cycle`, a cycle code for a depth
    bound, now in 1.6 seconds where the base took two minutes.
121. **The engines report a different first refusal** when a document
    holds a missing module and a denied include: `x: @"a.example/m"`,
    then `y: @"./link.aontu"` linked outside the root, under
    `--trust root`, is `module_missing` in TypeScript and
    `include_denied` in Go. Not in `DIVERGENCE.md`.
122. **An include linked outside the root is opened before it is
    denied**, in both engines: a link to a FIFO outside the root blocks
    the run. The module leg now denies by the real path before any
    open; recommended: the file leg does the same.
123. **A package whose `main` names a folder** crashes TypeScript with
    `EISDIR`, where Go answers `module_missing`, with or without a
    root.
124. **Only TypeScript warns of an escaping include in a vendored
    package file** under the default profile; standard output is the
    same in both.
125. **A package file that fails to evaluate declares nothing**, in
    both engines, so `pkg: { path: "corp.example/x", main: 1 & 2 }`
    resolves the module from `main.aontu`; a package file whose
    include the root denies does the same, and a test pins it. Question
    8 of the last section.
126. **The package system's Worker reads an extension with JavaScript's
    `trim()` and `toLowerCase()`**, so a package file listing `" md "`,
    `md` followed by U+FEFF or `Kmd` with a Kelvin sign passes its step
    17, and every client then refuses the version at acquisition.
    Fixed on that
    repository's branch: the Worker reads the lists as the engine does.
127. **The package system's specification omits two client rules**:
    `spec/acquire.aontu` and `spec/locked.aontu` state neither the
    comparison of a package file's lists with the manifest's nor the
    refusal of an extension in both lists. Recommended: restate the
    client text of `aontu-lang/mod`, or point to it.
128. **The Worker runs steps 18 and 19 file by file together**, so a
    bidirectional control in an earlier file is refused before a
    credential in a later one, though the specification puts step 18
    first.
129. **An acquisition caches a refused package's dependencies** before
    the comparison of the lists refuses the package itself. Each
    dependency is verified in its own right, so it is harmless; the
    client text's "caches nothing" is of the refused package.
130. **Reading a package file broke TypeScript's paths.** An import, and
    any include written inside a package, evaluates a package file
    during the parse, and `@tabnas/path` keeps one set of path arrays
    for every parse, so a reference beside the import, or inside a file
    included below the top level, was refused as `no_path`. 0.76.3 has
    it for an import. Found gathering #1270. Fixed in #1268.
131. **Only TypeScript looks for a bare include in `node_modules`.**
    With `node_modules/dep/d.aontu` beside the document,
    `@"dep/d.aontu"` loads there and is `multisource_not_found` in Go.
    The reference describes TypeScript's search, and `DIVERGENCE.md`
    has no entry. It belongs with question 1 below.

132. **A refused list in a choice inside a template is pathed apart**:
    `t: {&: {x: *[&:] | 1}, b: {}}` is refused at `$.t.x` in TypeScript
    and `$.t.b.x` in Go; as `vet`'s data at `$.t.x` and `$.t.&.x`. As
    `vet`'s schema both say `$.t.&.x`, the answer finding 104 settled.
133. **`vet` passes data that evaluation refuses**: `x: {&: {v: %Nope}}`
    against `any` is valid, and evaluation says `no_path` at `$.x.v`.
    Both engines alike. Recommended: `vet` checks its data side for an
    undeclared name, as it does its schema's.
134. **`vet` paths an elided value inside a template's member apart**:
    `t: {&: {x: {y:}}, b: {}}` as data is `$.t.b.x.y` in TypeScript and
    `$.t.x.y` in Go, and `t: {&: [y: ], b: []}` is `$.t.&.0.y` and
    `$.t.0.y`.
135. **`vet` sites an elided element apart**: `x: [1, , 2]` is `len` 1
    with `src` `[` in TypeScript, and `len` -1 with no `src` in Go.
136. **The hash that `module_integrity` reports differs** for a module
    refused while it is read, such as one whose text is `x: )`:
    TypeScript hashes `nil`, and Go hashes `{}`. A module refused later
    hashes alike.
137. **The frame of an elided element in an included list without
    brackets** shows the including line in TypeScript and the file's in
    Go: `t: @"./e.aontu"` with `1, , 2` there. Both say
    `<no-file>:-1:-1`.
138. **`vet` and evaluation report a different first refusal** when a
    document holds two: `%T = {v: 50%}` above `x: {&: {v: %Nope}}` is
    `bare_punct` in `vet` and `no_path` in evaluation, in both engines.
139. **A budget too small for a module reads as a mismatch.** Both
    engines answer `module_integrity`, "expected ... got ...", for a
    module whose verification spends a budget, where acquisition says
    `evaluation_budget`. Recommended: the resolution names the budget
    too.
140. **A frame counts one line too few** when a line above the error is
    long enough to be cut by the renderer's reach of 333 characters. In
    both engines, as in the parser package whose renderer they follow.
141. **A closure that needs one package at two versions is refused by
    every consumer.** `p` depends on `common` 1.1.0 and on `d1`, which
    depends on `common` 1.0.0. `p` syncs and publishes, evaluated over
    the vendor tree, where `common` is 1.1.0 for both; a consumer reads
    `d1` from its own store tree, whose lockfile pins `common` 1.0.0 and
    answers first, so `p` is `module_integrity`. In both engines, and in
    0.76.3. For a ruling: question 11 of the last section.
142. **Each level of a closure was verified twice for every level above
    it**, so a chain of eight packages took 20 seconds in TypeScript.
    Fixed in #1270: a module is verified once in an evaluation.
143. **The compatibility gate read a package's two versions under no
    trust profile**, so a package whose lockfile was missing an import
    could not publish a second version. Fixed in #1270.
144. **Go framed a problem in an imported module, or in a file under
    `mem`, at the importing document**, and six verbs placed a refusal
    in an included file at `-1:-1`. Fixed in #1270.
145. **TypeScript went on past a container's failed size check**, and
    reported a later refusal alone. Fixed in #1270.
146. **TypeScript's option types did not name `trust.unpinned` and
    `trust.budget.alias`**, which the engine reads and the trust
    contract documents. Fixed in #1270.
147. **A long chain of one operator spends the host before a budget
    does.** `1 + 1 + ... + 1` of 3,000 terms, 12 kB, is `max_depth` in
    Go and an uncaught stack overflow in TypeScript, as finding 119 is
    for the formatter; one of `&` overflows from about 2,000 terms, and
    Go takes over 30 seconds for it; and 4,000 prefix signs take 26
    seconds or more in both. A document can be untrusted text, as the
    package system's manifests are. Recommended: the expression parser
    evaluates a chain without recursing, and a chain's length has a
    budget.
148. **Under `mem`, neither engine reads a `./` include from a file whose
    key is relative**: `lib/b.aontu` holding `@"./c.aontu"` misses
    `lib/c.aontu`, which `@"c.aontu"` reads. Recommended: the joined key
    is normalised.
149. **A chain of 20,000 keys, 40 kB, ran TypeScript out of memory**,
    where Go took 4 seconds to answer `max_depth`. Fixed in #1270: the
    scan before the parse counts chained keys with the brackets.
150. **`vet --at` a definition inside `type()` or `hide()` counted none
    of a list's or a map's members**, so `len(min(1))` refused every
    document and `unique()` admitted a repeat, in both engines. Fixed in
    #1270.
151. **`vet --at` in Go refused an empty map or list whose template is a
    path**, `{&: $.T.D}` over `{}`, with `no_path`; 0.76.0 did not.
    Fixed in #1270.

Findings 152 to 206 were found bringing #1184 and the definition's
answers into #1270: some 40,000 random documents went through both
engines and 0.76.3, and the ones they part on, with every shape that
#1184 touches, went through the definition. "The definition" below is
the Lean one. Those marked so are fixed in #1270. The rest stand, and
the two engines answer each alike unless it says otherwise. Those sets
went through evaluation, and the ones with checks and calls in a type or
a name through `vet`, `get`, `why`, `hash` and `view` too; recommended:
all of them through `vet` and `fmt` before the next change that moves a
meet.

152. **TypeScript read the names every JavaScript object has off the
    host's own objects**: a call, a variable, a template's key or an
    error code named `constructor`, `toString` or `__proto__`. Fixed in
    #1270.
153. **An alias declaration was read as a key of its document** by the
    root projections, `agentsmd` and `trim --check`, and Go wrote
    `"default": null` for a default inside `type()` or `hide()`. Fixed
    in #1270.
154. **`copy()` read the arguments of the calls it copies as its own**,
    and lifted no seal or mark inside a choice. Fixed in #1270.
155. **A mark in a pattern, or on what a call reads, hid it from the
    call**, where the definition hides nothing there, and TypeScript
    marked the members of what a marked map met in place. Fixed in
    #1270, breaking.
156. **A default over a call that waits was never read** (#1184), nor a
    default beside a `maybe()` that is absent; and each meet of such a
    default with a choice multiplied its arms, so three templates of one
    read by a path never ended. Fixed in #1270.
157. **`move()` hid what its argument only reads**, gave nothing for
    `move(close({a: 1}))`, and lost a marked map that still waited for a
    call. Fixed in #1270, breaking.
158. **A call in a map that another statement marks was never made**
    where a path copied it. Fixed in #1270.
159. **A document that reads its own place unwound through every
    branch** of itself after the depth budget refused it, so
    `x: {&: 3, a: $.x, c: $.x}` never ended and Go could overflow its
    stack; and Go spent minutes on calls nested in each other's data.
    Fixed in #1270: past 100 refusals for depth the document is refused.
160. **Five answers went wrong with ruling 87's settling passes**, on
    `main` alone: a template that holds a `maybe()` ran out of passes,
    two defaults of one rank over a choice clashed, a `match` lost the
    hidden members of a scrutinee read by a path, a `match` that reads
    its own map waited for ever against a bound, and a template's choice
    met one given by a path, a name or a call arm by arm. Fixed in #1270.
161. **A template that is a waiting call was not made for a member
    written as a kind**, in 0.76.3 too: `x: {&: sum($.d)}` over
    `x: {b: number}`. Fixed in #1270.
162. **A copy kept what its target had made.** At its target's own depth
    a waiting call read at the target; a copy taken once a `match` or a
    `filter` was made did not make it again; and, on `main` alone, a
    copied call read the relative paths inside the data it reads at the
    copy. Fixed in #1270, breaking.
163. **A type whose member needs what only a use gives it was refused at
    every use**, as `T: type({a: .k + 1, k: integer})`, in 0.76.3 too.
    Fixed in #1270.
164. **TypeScript waited for ever on a fold over a template and a
    `maybe()`**, on `main` alone: `x: sum({&: min(0), a: maybe($.d)})`.
    Fixed in #1270.
165. **The definition's checker could outlive its time limit**, since
    `--timeout` of `ts/scripts/defcheck.cjs` left the prover running.
    Fixed in #1270.
166. **A marked element is dropped before it meets the list's
    template**: `copy([&: string, hide(3)])` and
    `[&: join(["b", "a"], "-"), hide(3)]` are `[]`, where the definition
    and 0.76.3 refuse the 3.
167. **A mark inside a marked scrutinee is still read as absent**:
    `match(hide({a: hide(1)}), {a: 1}, 2, 3)` is 2, in 0.76.3 too, and 3
    in the definition.
168. **A fold leaves out the hidden key it is asked for**, in 0.76.3
    too: `pick([{k: hide(1)}, {k: 2}], k)` is `[2]`, and `[1,2]` in the
    definition. A copy of `{a: filter({p: hide(1), q: 2}, integer)}`
    shows the `p` that its target leaves out.
169. **`filter` over a choice.** `filter({a: 2 | 3, b: 3}, 3)` is
    `{"b":3}` by ruling 51 (#963). The definition refuses it, as
    decision 51 of `sketch/DEFINITION.0.md` still says.
170. **`close()` around a call that makes a value held open seals it**,
    in 0.76.3 too: `close(copy(open({b: 1}))) & {c: 1}` is `closed`, and
    generates in the definition. The converse,
    `copy(close({b: 1}) & {c: 1})`, generates, where the definition and
    0.76.3 refuse.
171. **A call over a sibling's default or kind, in a type written in one
    statement, was refused**, in 0.76.3 too: with
    `T: type({a: sum(.l), l: *[5] | list})`, `x: $.T & {l: [1, 2]}` was
    `aggregate_data`, and so for `each`, `pack`, `filter`, `sort`,
    `join`, `split` and `upper`, with their own codes. Fixed in #1270.
172. **A choice whose default is a call over a conflict answered apart**:
    `y: *at({&: 1, c: true}, c) | (*1 | $.z)` with `z: true` was 1 in
    TypeScript and `disjunct_no_gen` in Go, since the settling passes of
    ruling 87, and so for `sum`, `join` and `pick`. Fixed in #1270: 1 in
    both, as in 0.76.3.
173. **A path to a member that an absent `maybe()` leaves out**:
    `x: {&: 3, b: maybe($.gone)}`, `y: $.x` gives `y` no `b` either,
    where the definition and 0.76.3 give it the template's 3. A call or
    an operation over an absent `maybe()`, as such a member, is absent
    too, and refused in both of those.
174. **A path through a call that a mark leaves unmade is `no_path`**:
    `x: type({})`, `x: {b: each($.d, _)}`, `y: $.x.b.0`, and the same
    for `x: hide(any)` with `x: close(match(...))`. A path to the call
    itself makes it.
175. **A type written over two statements and moved while it waits is
    not closed**: `x: type({b: sum([1])})`, `x: {}`,
    `y: move($.x) & {c: 1}` takes the key.
176. **Defaults that are not yet read clash**:
    `x: *maybe($.gone) | *"b" | string` met by `x: *"a" | string` is
    `pref_rank_clash`, and `"a"` in the definition; so is
    `x: *maybe($.d) | integer` met by `x: *2`, with `d: 3`.
177. **`d: *any` leaves `d` out of the output**, as a row pins
    (`pref-top-dropped`). The definition refuses it.
178. **A default read by a path beside another choice**:
    `x: (*3 | boolean) & (*$.d | "b")` with `d: *1` is `empty`, in
    0.76.3 too, and 3 in the definition.
179. **A path to a member of a type is a closed instance**:
    `T: type({u: {a: integer}})`, `x: $.T.u & {a: 1, b: 2}` is `closed`,
    where the definition and 0.76.3 generate. Question 14 of the last
    section.
180. **A bare `close()` in a name's body seals the name's use**:
    `%Y = close() & {b: 1}`, `x: %Y & {c: 1}` is `closed`, and generates
    in the definition. Question 12 of the last section.
181. **A conflict under a mark**: `x: hide(1 & 2)`,
    `x: {&: string, a: hide(3)}` and
    `x: hide((*number | (*"a" | 1)))` are refused, and the definition
    leaves the marked member out; so for an optional member in
    conflict, `x: {b?: 2 & 1}`. The converse: `x: hide(map)` met by
    `x: open(match(1, 1, {k: 1}, 2))` generates, and is refused in the
    definition.
182. **Hidden members in a trial**: on `{a: 1, z: hide(2)}`,
    `nof(1, {a: 1, z: 2})` admits and the definition refuses. Question
    13 of the last section.
183. **`hash`, `trim --check` and `agentsmd` accept a document that
    evaluation refuses at the parse**, `x: 50%` or `x: {a:}`, and `hash`
    mints an address for it, in 0.76.3 too.
184. **A missing file's message carries the host's wording**, `ENOENT`
    and its kin in TypeScript, `open x: no such file or directory` in
    Go. Not in `DIVERGENCE.md`.
185. **Some documents print a different first code in each engine**
    where they hold two refusals, such as `mapval_no_gen` and `no_path`,
    or `empty` and `map`.
186. **A copy of a list that `pick` or `sort` answers reads its members'
    own paths again.** With `a: {w: {m: {z: ...x}}, x: 1}` and
    `b: pick([$.a.w], m)`, `out: {v: $.b, x: 9}` has 9 for `z`, where
    0.76.3 kept the 1 that `b` holds and the definition refuses.
187. **The definition has answers of its own to look at.** Where a
    hand-written row holds one of these, it holds the engines' answer.
    - `y: {&: maybe($.z), a: maybe($.w)}` makes up `a` where `$.w` is
      absent; `(*"b" | 2) & copy(close() & number)` is `"b"`; a `filter`
      by `*type({a: 1}) | string` keeps a map; and it does not finish on
      a document that reads its own place.
    - A template that is a path to a `type()` whose body computes or
      checks from a sibling is an error, or takes the type's own answer:
      `t: type({a: *1 | integer, b: .a})` with
      `x: {&: $.t, p: {a: 2}}` gives 1 for `b`. A template whose name or
      type holds `*key() | string` is an error.
    - A type made from a type by a path is an error:
      `b: type({lo: integer, hi: *9 | integer & min(.lo)})`,
      `d: type($.b & {hi: 4})`, `x: $.d & {lo: 3}`.
    - `+`, `sum` or `sort` over a sibling of kind `list` is an error,
      as `x: {l: list, u: .l + [3]} & {l: [1]}`.
    - A `sum` or a `join` over a conflict keeps its arm, so
      `y: *sum([1 & 2]) | (*1 | true)` is an error, where `pick`, `sort`
      and `each` leave 1.
    - `close()` over a generator's call admits other keys; as a `pack`
      template, `close(open({...}))` around an `open(match(...))` and
      `close(meta({...}, ...))` around a path to a sibling are errors;
      and `neq([.a, &: integer])` is refused.
    - `move()` of a member that the container's template also states, a
      template that names its own key, `{&: {m: .m}}`, and
      `p: (*{l: 1} | {l: 2}) & {k: {c: 1}, n: match(.l, 1, "one", "two")}`
      answer apart from both engines.
188. **A path read a member before its container's template had met it**
    (#691), so the answer turned on the order of the statements:
    `y: $.x.p.n` above `x: {&: {n: 1}, p: {}}` was `no_path`. Fixed in
    #1270, breaking.
189. **Three more had gone wrong on `main` alone.** In Go, a `match`
    that chooses by a sibling, in the body of a name used at the top of a
    document, never settled (#1278). A path through a path to a value
    that waits was reported as naming nothing (#1279). In TypeScript,
    `at()` over a member that a template supplies was `no_path` (#1281).
    Fixed in #1270.
190. **A check in a copied body, and a default in a template, read the
    place they are written at** (#812, #465), so a rule over a record's
    own fields was dropped, or refused. Fixed in #1270, breaking.
191. **A sealed schema did not meet the data beside it until its calls
    were made**: `close({s: string, r: match(.s, "x", 1, 2)})` met by
    `{s: "x"}` never settled. Fixed in #1270.
192. **A type, a hidden map or a name that `each`, `pack` or a template
    uses computed its members with no data**, and said nothing, in 0.76.3
    too. Fixed in #1270, breaking.
193. **A type or a name could not join two of its fields, nor state a
    check, a call or a generator over a field that is still a kind.**
    Fixed in #1270.
194. **A choice that lost an arm to a kind lost it for its copies**, and
    a check that waits printed as `constraint()`, on `main` alone. Fixed
    in #1270.
195. **The engines' depth budgets counted an argument differently**, so
    43 of 432 generated rings of defaults answered apart. Nine still do
    after #1270, in the code alone: `unify_cycle` in Go and `empty` in
    TypeScript.
196. **Defaults that bound each other refuse the data that gives both**:
    `x: {lo: *1 | integer & max(.hi), hi: *9 | integer & min(.lo)}` met
    by `{lo: 3, hi: 5}` is `empty`, as in the definition. 0.76.3 dropped
    the checks, and took `{lo: 7, hi: 5}` too. Met by `{lo: 3}` it
    generates, where the definition refuses it; in a template, both
    generate and check. For three or more such defaults the answer can
    turn on the order of the statements. A type with
    `lo: *.hi | integer` and `hi: integer & min(.lo)` is `unify_cycle`
    at a use, and a value in the definition.
197. **A nullable record in a `type()` that a path copies** loses its
    arm: `t: type({a: integer, c: integer & min(.a)} | null)` with
    `x: $.t & {a: 1, c: 3}` is `scalar_kind`, and a value in the
    definition. In a declared name or as a template it generates.
198. **A path to a scalar that a member holds is read before a template
    that is a choice meets the member**, in 0.76.3 too, so the answer
    turns on the order: `b: *$.z.p.k | 7` beside
    `z: {&: *{n: 1} | map, p: {k: 2}}` is 2 written first and 7 written
    last. It is 7 in the definition.
199. **A path to a member that a waiting `match` gives in one arm of a
    choice**: `b: $.z.a` with `z: {a: 1} | {a: match($.k.n, 1, 2, 3)}`
    and `k: {n: integer}` is `invalid` under `vet`, where it is
    `incomplete`.
200. **A `match` that chooses by the member it stands at**:
    `x: {s: 1 & match(.s, 1, integer, 2)}` and
    `x: {s: integer | match(.s, 1, {t: 1}, 2)} & {s: 1}` are
    `mapval_no_gen`, and values in the definition. Written with `$.x.s`
    the second is `path_cycle`, and generated in 0.76.3.
201. **A field and a choice that read each other**:
    `x: {lo: .hi, hi: 4 & (*9 | min(.lo))}` gave 4 for both in 0.76.3,
    and is `empty` since an earlier change on `main`. The definition does
    not answer it.
202. **A conflict between two values or two kinds in a body that nothing
    reads**, `%T = {x: 1, y: .x & 2}` or `check: hide($.a & min(3))` with
    `a: 1`, or in one that a use would read elsewhere, is refused, as in
    0.76.3. It is no error of the definition's generation. Question 16 of
    the last section.
203. **A check on its own place in an arm of a choice**,
    `a: 9 | integer & min($.a)`, is `path_cycle`, and 9 in the definition
    and in 0.76.3. Read again on 2026-12-26: the definition says `error`
    too, in every mode, so the three agree.
204. **What the exports make of a value that waits**: `view doc` draws a
    waiting `type()` or `close()` as one leaf, and `aontu jsonschema`
    writes `{}` with a `lossy` note for a whole `close({...})` that
    waits, in 0.76.3 too.
205. **A generator in a body that only a copy reads, over a path from the
    root to a default the data may replace**: `y: hide(each($.z, _))`
    with `z: *1 | list` is `each_data`, as in 0.76.3, and so for `pack`
    and `filter`. The definition leaves it out, as both engines do for
    every other call there, and for `each(.z, _)` beside `z`.
206. **TypeScript takes about twice 0.76.3's time over large data**: a
    map of 2,000 members under a small schema is 1.4 s of processor time
    where it was 0.6. `main` had it before #1270, which adds 5 %. It
    grows as the data does, as before, and Go is no slower than 0.76.3.
    The search for cycles was a fifth of it over plain data, until it
    passed over the places that read nothing. The largest part left is in
    `@tabnas/parser`, 0.12.11 where 0.76.3 had 0.12.2: its `Rule`
    constructor gives each rule an accessor of its own for `node`, by
    `Object.defineProperty`. With one accessor on the class instead, 1.4
    MB of plain data takes 3.8 s and not 5.7, and data under a `type()`
    1.5 s and not 1.8, with the same output. The comment there says why
    it is the rule's own: an error spreads the rule into its details,
    which would have to name `node` then. The rest is what each default
    and copy reads, and many small walks.

Findings 207 to 219 were found settling what a second review of #1270
turned up, on the engines it leaves. The two engines answer each alike.

207. **A call beside a map whose argument reads that map's members by a
    relative path.** For the definition
    `x: {b: 5} & match({k: .b}, {k: 5}, {v: 2}, {v: 3})` is
    `{"x":{"b":5}}`, the call's own key lost, where the engines take the
    arm and add `v: 2`. It answers
    `x: {b: 5} & pack({p: .b}, {c: _})` with `p: {c: 5}`, and
    `x: {b: 5} & filter({p: .b, q: 6}, 5)` with `p: 5`, where the engines
    give up with `mapval_no_gen`. And it refuses
    `x: {b: 5} & pack({p: 1}, {c: ..b})`, `p: {c: 5}` in the engines.
208. **A `match` that chooses by a member of its own place.** For
    `x: {a: match(.a.k, 1, {v: 1}, {v: 2})} & {a: {k: 1}}` the engines
    give `a` both `k` and `v`; the definition leaves `v` out, and refuses
    the same `match` in a type.
209. **A `filter` whose condition reads what it makes**, `k: [1]`,
    `x: filter($.k, min($.q))`, `q: $.x`, is `path_cycle`, and `x: []`
    in the definition and in 0.76.3. Read again on 2026-12-26: the
    definition says `error` too, in every mode, so the three agree.
210. **A selection over a value that holds a written `nil`.** The
    engines find that such a value matches nothing, and the definition
    refuses the document.
211. **`must` over a list that holds a path beside data that breaks it**:
    `x: {b: 5, y: must([.b], "w")} & {y: [5]}` is `conjunct`, and a value
    in the definition and in 0.76.3.
212. **A template that is a path to a member the copy's data changes**
    keeps what the path read before the data:
    `%T = {c: {v: number, u: .v}, s: {&: ..c, z: {}}}` with
    `x: %T & {c: {v: 5}}` is `mapval_spread_required`, refused in 0.76.3
    too, and a value in the definition.
213. **The definition leaves out the members under `{&: hide($.c)}` and
    `{&: type($.c)}`**, where ruling 39 gives them no mark of their
    template's, as it has it for `{&: hide({v: 1})}`.
214. **`2 & (*1 | integer) & (*5 | integer)`** is 2 in the definition, and
    `pref_rank_clash` in the engines, as in 0.76.3: the two defaults
    clash, though the data has decided.
215. **A choice between a path to a map and another arm in a type.**
    `T: type({s: map, p: .s | map})` with
    `x: $.T & {s: {a: 1}, p: {b: 1}}` is refused by the definition, and
    `p: {b: 1}` in the engines. With `p: .s | string` the definition
    joins the two maps, and the engines refuse, since a map read from a
    type is closed. It turns on question 14 of the last section.
216. **What `maybe()` forgives.** The definition calls `maybe(.n.a)`
    absent while `n` is a bare `map`, and so in every copy; the engines
    read the copy's data. It refuses an absent path under `copy()`,
    `move()` or the arm that a `match` takes, and in an arm of a choice,
    which the engines forgive. In a type made with `open()`, a
    `maybe(.j)` over a key that only the data gives is 2 for `{j: 2}` in
    the engines, and left out in the definition.
217. **A choice whose default named nothing where it was written isn't
    read again in a copy**: `t: {n: {}, x: *.n.a | 9}` with
    `y: $.t & {n: {a: 1}}` has `y.x` at 9, as in 0.76.3, and at 1 in the
    definition. A list's element that `maybe()` left out isn't either:
    `x: [maybe(..n.a)]` stays `[]` in the copy, and is `[1]` in the
    definition.
218. **A path to a `match` that chooses a `type()` by a path** is closed:
    `t: match($.k, 1, type({x: integer}))` with `k: 1` and
    `v: $.t & {x: 1, y: 2}` is `closed`, and open in the definition,
    which closes it where the scrutinee is written as `1`.
219. **A chain written last to first takes a pass a link.** Of links that
    are calls, operations or checks, nine fit where 0.76.3 took any
    number, and of `sum`, `at` or `each` four. It is what plain paths
    always had, `docs/trust.md` states it, and
    `trust.budget.passes` raises it.
220. **Positions the definition counts otherwise.** A copy of a list
    counts only what stands there, so with `x: [maybe($.z), 5, 7]` and
    `y: $.x` the path `$.y.1` is 7 in the definition, and 5 in the
    engines and 0.76.3. An element that a `match` hides,
    `x: [match($.n, 1, hide(5), 6), 1, 2]` with `n: 1`, has a position
    there and in 0.76.3, and none in the engines. A path to position 1
    of `[maybe($.z), 5, 7] & [5, 7]`, which the two lists count apart, is
    refused there and is the meet's own in the engines, 7.
221. **An absent or hidden element under a template, copied.** With
    `q: [&: {k: 1}, maybe($.z)]` the definition's `$.q` holds the element
    that `q` leaves out, as 0.76.3's did; the engines leave it out of
    both. A hidden element is shown in the copy the same way.
222. **A `maybe()` that asks for its own list by position.**
    `x: [{k: 1}, maybe($.z), maybe($.x.1.k), {k: 5}]` is
    `[{k: 1}, 5, {k: 5}]` in the definition, and the element is absent in
    the engines, as in 0.76.3. And one that hides what it reads of its
    own place, `x: {n: 3 & maybe(hide(.n))}`, is `{"x":{}}` in the
    definition, `mapval_no_gen` in the engines and `unify_cycle` in
    0.76.3.
223. **A choice with a path back to the definition, read elsewhere.** For
    `x: {n?: $.x | {a: 3}}`, or `T: {next: *null | $.T}`, a copy that
    meets nothing, `y: $.x`, is `recursion_unexpanded` in every version,
    and a value in the definition. So is
    `x: {n?: map & (copy($.x) | {a: 3})}`, where 0.76.3 said `empty`.
224. **A plain path back from a template's member**,
    `T: {n?: {&: {m?: $.T}}}`: `t: $.T` is `recursion_unexpanded` in
    every version, and `{}` in the definition.
225. **What the definition refuses of recursion behind a call.** A copy
    of `T: {n?: maybe($.T), c: 1}` that meets nothing, which 0.76.3 and
    the engines answer; an expression tree of two levels or more; and an
    extension with a `key()` in it, `x: {n?: {k: key()} & $.x}`. It also
    accepts a wrong leaf two levels down behind `[&: copy($.T)]`, and
    refuses it one level down. Met with nothing, a definition that holds
    itself inside a call, `{&: close(%T)}` (`open`, `type`, `hide`,
    `copy`, `pref`, `super` and `deprecate` too), `must(%T, "m")`,
    `super(%T)`, `contains([&: %T])`, `match(1, 1, [&: %T])` or
    `maybe({&: %T})`, is `{"t":{}}` in the engines, as in 0.76.3. The
    other way round, `pref(pick({a: %T}, "a"))` is `pick_key` in every
    version, and `{"t":{}}` in the definition; a `super(%T)` met with
    data is `mapval_no_gen` in the engines and unfolds there; and
    `x: [maybe($.z), {a: 1, n?: $.x.1}]` beside `x: [{n: {n: {}}}]`
    unfolds there, where the engines refuse it as every version refuses
    the plain `x: [{a: 1, n?: $.x.0}]` beside it.
226. **A definition that extends itself is endless.** `x: {n?: {k: 1} &
    $.x}` shows a level cut in the engines, where 0.76.3 refused it and
    the definition doesn't finish. How many levels show can depend on the
    order of the statements when two definitions extend each other, and
    its canon, read back, unfolds one further.
227. **A definition given whole to a call that takes no shape.** With
    `%T = {v?: integer, n?: min(%T)}`, `t: %T & {v: 1}` is
    `{"t":{"v":1}}` written last, as in the definition, and
    `unify_cycle` written first; `unique(%T)` is `unify_cycle` in both
    orders. 0.76.3 refused each as `invalid-arg`. One extended by what a
    call builds, `%x = {n?: pack(["a"], 1) & %x}`, is `unify_cycle` in
    every version.
228. **The hash form of an absent arm**, `maybe()|7`, reads back as `7`,
    so the hash of that text differs. In every version.
229. **What a definition that refers to itself still takes from the
    order of the statements.** With the use first,
    `filter([{v: 1}, 2], C)` drops the member that the definition keeps
    where `C` is `super(%T)` or `at([%T], 0)`, as `at([F], 0)` does over
    such a filter `F`; where `C` is `*%T` it is dropped with the use
    last. `at([{w?: 1} & %T], 0)` and `{w?: 1} & at([%T], 0)` show a
    level more with the use first, and `[type(%T)]` and `[hide(%T)]`
    that meet nothing are refused there. 0.76.3 hangs on most of them
    with the use first.
230. **A mark under a default, in its own place**:
    `t: {n: *type({v: 1})}` is `{"t":{}}` in every version, and
    `{"t":{"n":{"v":1}}}` in the definition. A copy lifts the mark in
    all of them.
231. **What an `emit()` reads before it's made.** A piece whose data
    names a call written later, `filter([1, %q, 3], min(2))` with
    `%q = sum([2])`, nests in every version, and splices in the
    definition or with the name written first. And a table written as a
    call, `emit([1], each([1], {match: 1, body: ["x"]}))`, is
    `emit_table` in every version, and the table in the definition.
232. **What `model why` lists, where the engines differ.** Asked at
    every path of the 6,443 row documents that evaluate, 20,129 paths,
    they list something else at 126, in 94 documents, and give one value
    at all of them. What differs: the row of what follows a string that
    spans lines (finding 247); the column of an optional element of a
    list, `[x?: 1]`; the place of a member that two templates write,
    which neither knows; `_` in a call at a member, which TypeScript
    writes as the value it stood for; and a `pick()` or a `sort()` of
    a call, where TypeScript lists the answer, `[3]`, and Go the call.
233. **A template beside a check, in the definition.** It finds no place
    beneath a container that meets a check, as no path does in the
    engines (#748), so `x: {&: {i: key()}} & contains(any)` with
    `x: {a: {}}` gives `{"x":{"a":{}}}` there, and
    `{"x":{"a":{"i":"a"}}}` in both engines.
234. **A copied choice that reads its own place both ways, in the
    definition.** `x: {p: (*{m: $.x.p.k, n: .k} | {}) & {k: 1}}` with
    `y: $.x.p` gives `y: {"k":1}` there, as a copy reads the whole
    choice again once an arm holds a relative path, and `$.x.p.k` finds
    nothing from `y`. With no arm beside the default the document is
    refused. Either path alone copies as it reads. Both engines read
    only the relative path again, and give `{"k":1,"m":1,"n":1}`.
235. **A check that reads its own place, in the definition.** What the
    condition of a `must()` reads of the place it stands in passes there,
    whatever the document says: `a: {x: 3, y: 2} & must({y: min(.x)},
    "m")` is a value, as in 0.76.3, and `must` in the engines (#1312).
    By a relative path in a `type()`, a `hide()` or a name it refuses
    every record instead: with
    `T: type({x: integer, y: integer} & must({y: min(.x)}, "m"))`, `v:
    $.T & {x: 1, y: 2}` is refused there, and `vet` calls the schema an
    error. The rows whose record breaks such a rule, and most that write
    it in a type or a name, are therefore the engines' alone, and
    `vet-must-compares-over-a-default` is `invalid` in the definition.
    The changelog's first entry under 0.77.0 says what the engines do.
236. **`filter()` by a pattern with a check, in the definition.**
    `filter([{s: 2}], {s: integer} & must({s: min(0)}, "m"))` is `[]`
    there, as in 0.76.3, and `[{"s":2}]` in the engines. `match()` over
    the same pattern says that it fits, in all of them.
237. **A sealed template beside an empty member.** `v: close({&: {s:
    integer}, p: {}}) & {p: {s: 1}}` is `{"v":{"p":{"s":1}}}` in every
    version of the engines, and refused in the definition.
    In `vet`, `t: close({&: {v: integer}, k: {}})` is an `error` in the
    definition whatever the data, `{"t": {"k": {"v": 1}}}` too, which
    both engines and 0.77.1 call `valid`; with `{}` they say
    `incomplete`, `mapval_spread_required` at `$.t.k.v`. A check in the
    template has no part in it: `t: close({&: {v: integer, c?: any &
    neq(maybe(..t.v))}, k: {}})` answers the same way. Without the
    `close()`, or with `open()`, the definition says `incomplete` too,
    and with `k: {v: integer}` all three take the data.
238. **Error texts that the two engines still write otherwise.** Of 5,478
    refusals in a family of 10,034 documents, 49 print differently, 16
    of them by the parser's defect of finding 5. The others: a template
    or a name that a cycle runs through, where the second error or the
    order of the frames differs; a path in a check or a call of a name
    used one level down, `%T = {a: 1, b: min(.c)}` with
    `m: {n: %T & {b: 1}}`, `no_path` at `$.m.n.b` in TypeScript and at
    `$.%T.b` in Go; whether a frame points at a `hide()` or at what it
    holds; and the internal number in `$.%E@#3378`. The first error's
    code is the same in all but the parser's.

    A wider comparison since, 142,164 documents that a search for
    differences had kept, finds the same value or a refusal in both
    engines for every one. 190 of the refusals print differently, beside
    402 of the parser's defect, and 115 of the 190 printed alike in
    0.76.3. More that differ: the place of a `closed` or a `no_gen`
    refusal in a template, `$.x.p` against `$.x.b.p`; a conflict of two
    templates, `$.x` against `$.x.&`; a call printed as written against
    as read; a frame at a `maybe()` or at the call in it; and the text of
    a map that holds itself.
239. **A path beside a choice that nothing decides.**
    `p: (*{l: 1} | {l: 2}) & {n: .l}` reads the default,
    `{"l":1,"n":1}`, in the engines. The definition refuses it, as 0.76.3
    did (`ref`). And a default whose path leads through a copy of itself,
    `t: *{g: $.x.p.k} | {}` with `x: {p: $.t & {k: 1}}`, falls to `{}`
    for `t` in the engines, and is `{"g":1}` in the definition; `x` is
    the same in both.
240. **A check over the whole place that it stands in.**
    `x: 5 & must(min($.x), "m")` and `v: must($.v, "m") & 5` are
    `path_cycle`, where 0.76.3 said `invalid-arg` and `must`.
    `v: must({a: $.v}, "m") & {a: 1}` is `must` in every version, and
    `m: {a: 1, b: 1 & must(.b, "m")}`, which 0.76.3 called `unify_cycle`,
    is `mapval_no_gen`. All of them are values in the definition. So are
    three that 0.76.3 answered: `v: {a?: nil, c: 1} & must({c: .a}, "m")`
    and `v: must({q: $.v.a}, "m") & {a: {b?: {d?: $.v.a}, k: 1}, q: {k:
    1}}`, both `must` now, and a condition whose path names nothing,
    `v: {s: integer} & must({s: min(.t)}, "m") & {s: 1}`, `conjunct` now.
241. **A marked place with a member that nothing makes.** 0.77.0 left
    such a member unmade in a `type()` or a `hide()` that meets more
    terms, and lost the errors of that meet, which 0.76.3 and the
    definition refuse: `v: hide({s: integer, u: min(.t)}) & {s: 1}` and
    `v: type({s: integer, u: .t}) & {s: "a"}` were `{}`, and `vet`
    called each valid. Fixed: at the end of a run both engines make each
    such meet as if the mark stood around it, and keep only its errors.
    `T: type({s: integer, e: .s}) & map` stays `{}`, since `e` is what
    `s` is; 0.76.3 refuses it. In the definition a call that waits for a
    kind hides the conflict, `v: type({s: integer, u: upper(.w), w:
    string}) & {s: "a"}`, which both engines refuse now. What a path
    gives a type doesn't reach a call in it there either:
    `T: type({s: integer, e: match(.s, 1, 2, 3)}) & $.q`, with
    `q: {s: 1}` and `v: $.T.e`, is 3 in the definition and in 0.76.3, and
    2 in the engines, as it is with `{s: 1}` in place of `$.q`.
242. **A chain of copies, each with a check over its own members**,
    written last to first: `a: $.b & must({k: min(.j)}, "m")`,
    `b: $.c & …` and so on is `budget_passes` at four links. At three it
    has its value, and 0.76.3 answered none (`mapval_no_gen`).
243. **An arm that asks for the choice's own place and is still waited
    for.** The changelog's rule, that an arm whose path leads into the
    choice's own place finds nothing there, doesn't reach these, which
    0.76.3 and the definition answer: `n: (*{a: 1} | {b: 2}) & ($.n.a |
    {a: 1})`, the same with `$.n.b`, and `n: (*3 | integer) & (A | 3)`
    where `A` is `match($.n.a, 1, 2, 3)`, `upper($.n.a)` or `$.n.a + 1`.
    They are `mapval_no_gen` or `disjunct_no_gen`; with `$.n` for `A`,
    `path_cycle`. `n: ($.n.a | {b: 1}) & {a: 5}` is refused in every
    version and `{"a":5,"b":1}` in the definition. And
    `x: (*filter([2], 1) | $.x.b)` with `x: hide((3 | 2))` is `empty`,
    where 0.76.3 said `pref_rank_clash` and the definition `{}`. #1329
    moves three of them: the first two and `n: ($.n.a | {b: 1}) & {a:
    5}` are an `error`, `path_cycle` at `$.n`, in both engines and the
    definition, whatever the data, since ruling 139 makes a cycle in an
    arm of a choice the schema's error. The three with a call for `A`
    part as before.
244. **What `vet` says of a rule that no data reaches.** For
    `v: {start: integer, end: integer} & must({end: min(.start)}, "m")`
    and the data `{}` the finding is `conjunct` at `$.v`, where 0.76.3
    named the missing member, `mapval_no_gen` at `$.v.end`. The verdict,
    `incomplete`, is the same.
245. **An arm that is a list, met by a shorter one.** An arm is tried by
    length first, so `v: ([1, 2] | integer) & [1]` is `empty` in every
    version. The definition gives `[1,2]`, as all of them do for
    `[1, 2] & [1]`.
246. **A `close()` over children that a call makes, in the definition.**
    `d: close(pack(["a"], {x: 1})) & {a: {y: 2}}` is `closed` in the
    engines, as the reference says and `close-reaches-child-content` of
    `test/spec/gen-close.tsv` holds, and `{"d":{"a":{"x":1,"y":2}}}` in
    the definition. It takes a new child there too, `& {b: {y: 2}}`,
    which every version of the engines refuses. The same for `each()`.
247. **A quoted string with an escaped line break, in TypeScript.** Its
    lexer counts no line for a backslash at the end of a line within
    `"…"`, so every place after such a string is named that many lines
    too early, in an error's frame and in `model why`. Go counts them.
    The matcher is `@tabnas/parser`'s, and 0.76.3 does the same.
248. **A fold over a path to a kind, in a type.** `T: type({a: sum([..k,
    1]), k: integer})` with `x: $.T & {k: 1}` was refused in TypeScript,
    `invalid-arg`, where Go and the definition give
    `{"x":{"a":2,"k":1}}`; so were `sort()`, `least()` and the others
    that fold a list or a map, and the same in a `hide()` or a name.
    Fixed: TypeScript's fold waits for its copies as Go's does.
249. **The marks a template holds, in a copy.** Rulings 10 and 39 say
    that a copy clears each mark of what it copies. A mark on a field of
    a template stayed in the members that a use adds, and in every
    member where the path is written above the value it names, in both
    engines and in 0.76.3. In TypeScript a mark inside a default did
    too, and `copy()` of a map written in its call kept a template's
    marks in both. Fixed: both engines lift a template's marks as they
    lift its map's, and a copy shares no call of a template with its
    original.
250. **Places that the engines gave apart.** A written `any` had none in
    TypeScript, and a call in a template that reads beside its map was
    `no_path` over a member written so. `move()` of a choice had none in
    TypeScript, what `super()` answers stood elsewhere in Go, and of a
    conflict's two halves another one led where a document has no file.
    Fixed in both.
251. **An arm of a choice that holds a marked meet which waits.**
    `x: 1 | type({s: integer, u: .t}) & {s: "a"}` is `disjunct_no_gen`
    in every version of the engines. With the mark around the whole
    meet the arm conflicts and `x` is 1, as the definition answers both.
    The fix of finding 241 makes such a meet for its errors alone, after
    the arms are chosen.
252. **The marks of a template that holds a path, in the definition.**
    Its copy keeps them, on any field: `x: $.y` with
    `y: {&: {a: hide(.b), b: 2}, k: {}}` leaves `a` out of `x.k`, and so
    do `hide($.z)` and a `hide("c")` that stands beside `d: .b`. With no
    path in the template it lifts them as the engines do, and as
    `Val.unmark` of `spec/Aontu/Names.lean` says for a template too.
    Beside #1137.
253. **A seal that a template writes, in a copy.** 0.77.0's `copy()`
    lifted it from each member that the copied value held, where that
    value is written above the copy: with `y: {&: close({a: 1}), b: {}}`,
    `x: copy($.y) & {b: {c: 2}}` took the `c`, which 0.76.3, the
    definition and the other order refuse. Fixed in both: such a member
    meets its template again in the copy.
254. **A template that the `close()` around it closed, in a copy.** The
    engines open the map and leave the template closed, so with
    `y: close({&: {a: 1}, b: {}})` a copy takes a key more in `b`, and
    one in a new member only where the copy is written above `y`. The
    definition refuses both, and takes both with `y: close($.T)`, since
    it closes a literal's template as it reads it and a path's as it
    arrives. Question 17 of the last section.
255. **A list of hidden and absent elements alone, met with another.**
    `x: [&: {k: 1}, hide({}), maybe($.z)] & [any]` is `[{}]` in both
    engines, the template not met, and `[{"k":1}]` in the definition and
    with either element taken away.
256. **A shared dependency can't be raised.** A project holds `d1`
     1.0.0, whose own dependency is `common` 1.0.0. `aontu add
     corp.example/common@1.1.0` there is `verdict: error`, and the
     addition is taken back: "corp.example/d1: does not evaluate on its
     own; nothing to pin". `aontu get` answers the same. The resolution
     evaluates `d1` under the lockfile from before the change. Both
     engines do it, as in 0.77.1. A project whose `pkg.aontu` names both
     versions before its first `sync` resolves and evaluates. This
     stands next to ruling 160, and the building of that ruling
     recommends fixing it next.
257. **A project with a raised dependency needs its vendor tree.** The
     user cache keeps a package under the canon its publisher gave it,
     which is not what the lockfile pins once a dependency beneath it is
     raised. With `d1` over `common` 1.0.0 and the project's lockfile at
     1.1.0, and no vendor tree, the import of `d1` is `module_missing`
     in both engines, as in 0.77.1. Where another package imports `d1`,
     the refusal is `module_integrity` on that package, which
     `TestThePublishersClosureIsTheConsumers` of `go/pkgnet_test.go`
     holds. `aontu pkg vendor` repairs both, and the reference says so.
258. **A `pkg.aontu` that includes a package can't be synced.** With
     `note: @"corp.example/common"` in it, and that package not yet in
     the vendor tree, `aontu sync` is refused in both engines:
     `package_invalid`, whose cause is `module_missing`. That is ruling
     157's doing. 0.77.1 answered `verdict: ok`, having read the file as
     one with no dependencies, and fetched nothing. The reference says
     that the package must be vendored first.
259. **A relative include under a `{mem}` trust profile.** From the
     document `/v/main.aontu`, `@"./w.aontu"` does not find the key
     `/v/w.aontu` of the profile: both engines answer
     `multisource_not_found`, as in 0.77.1. `@"/v/w.aontu"` finds it.
260. **The path of a refused key in a template.** `a: {&: {x=y: 1}, b:
     {}}` is `bare_punct` in both engines, at `$.a.&.x=y` in TypeScript
     and at `$.a.x=y` in Go. 0.77.1 parted in the same way.
261. **A refused value in an option of `gen()` other than `custom`.**
     `x: 1 & gen({form: 50%})` is `func_arg` at `$.x` in both engines,
     as in 0.77.1, so the value's own code, `bare_punct`, and its place
     are lost. Ruling 154 speaks of `custom` alone.
262. **The path of a refused value in a list's template.** For the data
     `x: [&: {z: 50%}, {}]`, `vet` names `$.x.&.z` in TypeScript and
     `$.x.z` in Go, and so under an anchor, `$.a.x.&.z` and `$.a.x.z`.
     0.77.1 parted in the same way. For a map's template both say
     `$.x.z`.
263. **A path from the top, in data under an anchor.** With the schema
     `a: {b: number}`, `--at $.a` and a data file of the three lines `b:
     1`, `x: $.a.c` and `c: 5`, Go's `vet` says `valid` and TypeScript's
     `no_path` at `$.a.x`. 0.77.1 parted too.
264. **A relative path in data under an anchor.** With the same schema
     and anchor, and `x: .c` on the second line, both engines say
     `no_path` at `$.a.x`, as 0.77.1 did at `$.x`. The same data is
     `valid` against `b: number` with no anchor.
265. **The site of a key that `--closed` refuses, in Go.** With the
     schema `b: number` and data of the two lines `b: 1` and `x: 1&2`,
     the site of the `closed` finding is the data's 2:6 in TypeScript.
     In Go it has the role `schema` and no position. 0.77.1 parted in
     the same way.
266. **The key that `--closed` refuses in a data format.** For the
     schema `b: number` and a data file of YAML, TOML, INI, JSON5 or
     jsonic that writes `b` and `x`, the `closed` finding is at `$` in
     TypeScript and at `$.x` in Go. Under `--at $.a` it is at `$.a` and
     at `$.a.x`. For JSON both name the key. 0.77.1 parted in the same
     way.
267. **The column of a YAML syntax error.** It is one or two further on
     in TypeScript. For the two lines `b: 1` and ` c: 2`, the second
     indented by one space, Go's `vet` says 1:5 and TypeScript's 1:6.
     For the text ``b: `x``, Go reports the syntax error at 1:4 and
     TypeScript reads a string. The first is so in 0.77.1.
268. **The sites of `mapval_spread_required` in Go.** With the schema
     `a: {b: number} & {c: string}`, `--at $.a` and the data `b: 1`,
     both of the finding's sites have a position in TypeScript, 1:22 and
     1:4, and neither has one in Go. 0.77.1 parted in the same way.
269. **What `--no-fill` finds of data that is one marked value.** With
     the schema `a: {b: number}` and `--at $.a`, the data `hide({y:})`
     has the finding `vet_filled` at `$.a` in TypeScript, beside the two
     that both engines give, and not in Go. For `hide({b: 1})` the one
     finding is at `$.a` in TypeScript and at `$.a.b` in Go. The
     verdicts agree, and 0.77.1 parted in the same way.
270. **An anchor with a quoted key.** `--at '$."p q"'` is `no_path` in
     both engines, where `--at '$.p q'` reaches the key. A key that
     holds a dot has no spelling at all: for `"p.q": {b: number}`, both
     `$."p.q"` and `$.p.q` are `no_path`. 0.77.1 is the same.
271. **An `open()` beside a map, met with a sealed name.** With `%Y =
     open() & {b: 1}` and `%C = close({b: 1})`, `x: %Y & %C & {c: 1}` is
     `closed` in both engines and in 0.77.1, and `{"b":1,"c":1}` in the
     definition. `x: open() & {b: 1} & %C & {c: 1}` is refused in the
     same way: the engines give the `open()` to the first term only. `x:
     open() & %C & {c: 1}` has both keys.
272. **A bare `close()` beside a kind, met from outside.** With the
     schema `x: {u: {c: 1}} & {u: close() & map}`, `vet` calls the data
     `{"x":{"u":{"d":1}}}` `valid` in both engines and in 0.77.1, since
     they drop the `close()`. The definition says `invalid`. In a name's
     body the `close()` now waits, by ruling 161.
273. **An arm with a bare `close()`, in a template.** With the schema
     `x: {&: ((close() & {b: 1}) | 2) & {c: 1}}`, the data
     `{"x":{"m":{"c":1}}}` is `invalid` in both engines and in 0.77.1,
     `empty` at `$.x.m`. The definition says `valid`.
274. **A bare `close()` beside a template.** `x: close() & {&: {b: 1}} &
     {m: {c: 1}}` is `{"x":{"m":{"b":1,"c":1}}}` in both engines and in
     0.77.1. The definition refuses it, since it seals the template too.
     Ruling 161 carried that difference to a name with such a body: `%Y
     = close() & {&: {b: 1}}` with `x: %Y & {m: {c: 1}}` was `closed` in
     0.77.1, the definition's verdict, and generates now.
275. **An `open()` around a bare `close()`.** With the schema `x:
     open(close() & {b: 1})`, the data `{"x":{"d":1}}` is `valid` in
     both engines and in 0.77.1, and `invalid` in the definition.
276. **Two forms that the definition reads otherwise, met on the way.**
     `x: path() & path($.y)` beside `y: 1` is `"$.y"` in both engines,
     and the definition gives it no value. `x: contains(3) & [1, &:
     integer] & [_, 3]` is `hole_unbound` in both, and `[1,3]` in the
     definition. 0.77.1 answers as the engines do.
277. **A `copy()` over a bare `close()`, in the definition.** It
     generates nothing for `x: copy(close() & {b: 1})`, nor with the
     body in a name. Both engines and 0.77.1 give `{"x":{"b":1}}`.
278. **A bound over a field, exported to JSON Schema.** `{lo: integer,
     hi: min(.lo)}` exports `"hi": false`, a schema that refuses every
     value of a required member, and the loss report names `lo` alone.
     This shows since ruling 163 was built, and in 0.77.1. Both engines
     agree. Since that ruling `vet` judges such a check with the data,
     so the exported schema refuses `{"lo": 3, "hi": 4}`, which `vet`
     accepts.
279. **A length over a field, exported to JSON Schema.** `{n: integer,
     s: string & len(.n)}` exports `"minLength": 1` for `s`, and the
     loss report names `n` alone. This shows since ruling 163 was built,
     and in 0.77.1, and both engines agree.
280. **The value that a finding shows for a call in a sealed map.** With
     the schema `r: close({a: "a"|"b", b: pref(above($.r.a))})` and the
     data `{"r":{}}`, both engines say `incomplete`. The site of
     `mapval_required` at `$.r.b` shows `close(pref(above($.r.a)))` in
     TypeScript and `pref(above($.r.a))` in Go. This shows since ruling
     163 was built. 0.77.1 called the schema itself an `error`, in both
     engines.
281. **The place of a finding in a hidden template that a path copies.**
     With the schema `T: hide({c: boolean, b: pref(below(.c)), a: string
     & min($.r.b)})` and `r: $.T`, and the data `{"r":{"b":1}}`, one of
     the three findings is at `$.T.a` in TypeScript and at `$.r.a` in
     Go. The verdict is `invalid` in both. This shows since ruling 163
     was built. 0.77.1 called the schema an `error` at `$.T.a`, in both
     engines.
282. **A default's list template that names a name with no recursion.**
     With `%u = {k: 1}` and `x: *{a: [&: %u]}`, the data
     `{"x":{"a":[{"k":"s"}]}}` is `valid` in both engines, since such a
     template takes any element. With `{k: 1}` written out in place of
     `%u` it is `invalid`. This shows on the branch of ruling 169,
     `claude/happy-sagan-unfzdd-r169`, which is not merged yet, and in
     0.77.1. That branch lifts the name where it leads to a recursion,
     and its building recommends the same lift here, by dropping the
     test for one in `recursionAt`.
283. **A document compared with itself, where a default holds a
     recursive name.** For `%t = {k: 1, b?: %t}` with `x: *{a: %t}`,
     `aontu subsume` of the file against itself under the profile
     `defaults` is `subsumes` in TypeScript. In Go it is
     `does_not_subsume`, `compat_default_changed` at `$.x`. The profile
     `gen` parts in the same way, and `values` agrees. This shows on the
     same branch, on the tree without it and in 0.77.1. `DIVERGENCE.md`
     does not hold it.
284. **Data that two arms of a recursive choice could read.** With `%s =
     close({k: integer}) | close({k: integer, c: {&: %s}})` and `x: {a:
     %s}`, the data `{"x":{"a":{"k":2,"c":{"p":{"k":3}}}}}` is `invalid`
     in both engines, `empty` at `$.x.a`, though the second arm admits
     it. With `"c":{}` it is `valid`. This shows on the same branch and
     in 0.77.1, with no default in the document.
285. **A relative path and a path from the top that lead to each
     other.** `t: {k?: ..q}` with `q: {j?: $.t}` is `error` for all
     data, `no_path` at `$.q.j.k`, in both engines. This shows on the
     branch of ruling 168, `claude/happy-sagan-unfzdd-r168`, which is
     not merged yet, and in 0.77.1.
286. **The canonical form of a `must()` over a relative recursion.** `t:
     type({v: integer, k?: must(..t, "m")})` with `x: $.t` prints the
     template twice, under `t` and under `x`. That text does not read
     back: it is `no_path` at `$.x.k.k` for all data, in both engines.
     This shows on the branch of ruling 168,
     `claude/happy-sagan-unfzdd-r168`, which is not merged yet, and no
     row holds it. 0.77.1 refused the document itself.
287. **The place of a finding in a pair of relative templates.** With
     `a: {x?: ..b}` and `b: {y?: ..a}`, the data `{"a":{"x":{}}}` is
     `no_path` at `$.b.y.x.y` in both engines, where `$.a.x.y` would
     name the data. This shows on the branch of ruling 168,
     `claude/happy-sagan-unfzdd-r168`, which is not merged yet. 0.77.1
     named `$.a.x.y`, but called the schema an `error` for all data.
288. **A path in the middle of a call that opens with a path crashes
     TypeScript.** `x: match($.k, 2, $.y, 1)` beside `k: 2` and `y: 1`
     ends in "unexpected error: Maximum call stack size exceeded", and
     `q: match($.k, 1, $.k, 3)` beside `k: 1` does too. Go answers 1 for
     both. The recursion is in the parse, inside `@tabnas/expr` 0.5.10,
     so 0.77.1 has it. Every call seen to crash has a bare path as its
     first argument, and a path of one step as a later argument that is
     not the last: `match($.k, $.y, 1)`, `match(.k, 2, .y, 1)`,
     `match($.k, 2, $."y", 1)`, `match($.k, 2, $.y, 1, 3)` and
     `match($.k, 2, "a", 2, $.y, 1)`. So does `rep($.k, 2, $.y, 1)`,
     which Go refuses for its count of arguments. These don't crash:
     either path in parentheses; `$.y.z`, `$.y + 0` or a name, `%y`, in
     place of the later path; a value as the first argument; `match($.k,
     2, $.y)`, where the path is last; and a list, `[$.k, 2, $.y, 1]`.
     To avoid the crash, write `($.y)`.
289. **A slow runner alone can reach the daily run's time limit.** The
     job `TypeScript (ubuntu-latest, latest)` reached its 20 minutes on
     the release commit of 0.77.1 with no row stalled. Every timed test
     ran about 2.7 times slower than in the green run an hour earlier,
     on the same tree and the same Node: `helpdoc` took 147 s against 54
     s, the importer's forms 434 s against 157 s, and the JSON Schema
     round trip 548 s against 194 s. The run after it passed. The stall
     watchdog prints nothing in such a run, since no row stalls.
290. **A recursive type behind `maybe()` answers by the order it is
     written in.** With `T: type({v?: integer, n?: maybe($.T & {w:
     1})})` and `t: $.T & {v: 1}`, `t` is `{"v": 1}` when `T` is written
     first and `{"n": {"w": 1}, "v": 1}` when `t` is. The first is right
     by the reference: an optional member that names a definition stays
     out where the data give none. With `t: $.T & {n: {n: {v: 1}}}` the
     second order adds a level, `n.n.n: {w: 1}`. Without `maybe()`,
     without `type()`, or with a name `%T`, both orders answer alike.
     This shows in both engines and in 0.77.1.
291. **A `maybe()` of its own place in a template, given a value.** `x:
     {&: {n: maybe(.n)}, p: {n: 1}}` is `mapval_no_gen` at `$.x.p.n` in
     both engines, and so is `p: {n: integer}`. `p: {}` is `path_cycle`,
     and so is the same pair written without a template, `x: {n: 1} &
     {n: maybe(.n)}`. The reference states no exception for a template.
     This shows in both engines and in 0.77.1. So did four of its kin,
     which both engines accepted with no data:
     `x: {&: {n: maybe(.n) | 3}, p: {n: integer}}`, the same with
     `maybe(.m) | 3` beside `m: maybe(.n)`,
     `x: {&: {n: integer & (maybe(.m) | 3), m: maybe(.n)}, p: {}}`, and
     `x: {&: {n: (pref(.n) | 1) & integer}, k: {}}`. Settled building
     ruling 139: `path_cycle` in all three.
292. **A case of `unsure` that no document moves.** The conjunct case of
     `unsure`, in `go/maybe.go` and
     `ts/src/val/MaybeFuncVal.ts`, is reached by rows of
     `recursion.tsv`. With the case taken out of both engines, none of
     56 probe documents answers otherwise. Whether it can go is open:
     the check is both whole suites without it.
293. **A `close()` over a template of templates refuses its own
     member.** `y: close({&: {&: {a: 1}}, b: {d: {}}})` is `closed` at
     `$.y.b.d` in both engines: the seal reaches `d` before the inner
     template gives it `a`. Without the `close()` the member is `{a:
     1}`. A copy of the closed value under a name, `%y = close(...)`
     with `x: copy(%y)`, is refused the same way at `$.%y.b.d`, though
     ruling 164 makes that copy the copy of the unclosed value: the
     refusal is the value's own. This shows in both engines and in
     0.77.1.
294. **Data that writes a check under an anchor parts the engines.**
     Schema `a: {c: integer}`, data `c: min(.a)`, `vet --at '$.a'`:
     TypeScript says `incomplete`, `mapval_no_gen` at `$.a.c`; Go says
     `invalid`, `invalid-arg` and `no_path` at `$.a.c.c`. Schema `a: {c:
     1|2}` with data `c: .a + 1 | "bb"` parts the same way,
     `disjunct_no_gen` against `empty`. The data read `.a`, a key with
     the anchor's name. Go answers so in 0.77.1 too; ruling 163 does
     not bring it. A verdict parts, so this is a parity defect.
295. **`vet --no-fill` counts a member of the data's own choice as
     filled, in Go.** Schema `r: {a: [&: integer]}`, data `a: *"z" |
     [4]`, `vet --no-fill --at '$.r'`: TypeScript says `valid`; Go says
     `incomplete`, `vet_filled` at `$.r.a.0`, though the data carry the
     `4` in the arm the schema keeps. Go answers so in 0.77.1.
296. **A relative path the data write is lost under an anchor.** Schema
     `a: {lo: integer, hi: integer}`, data `lo: 3` and `hi: 5 &
     min(.lo)`, `vet --at '$.a'`: both engines say `invalid`, `no_path`
     at `$.a.hi` for `.lo`. The same data without the anchor, or
     written under `a:`, are `valid` in both. Go answers so in 0.77.1.
297. **The text and sites of a refused template member part.** `r: {&:
     {a: boolean}}`, data `{"a": {}}`, `vet --at '$.r'`: both say
     `incomplete`, `mapval_spread_required` at `$.r.a.a`. TypeScript
     prints "Cannot unify values" with the data's site and the
     schema's; Go prints "Cannot resolve value" with the schema's
     alone. 76 of 6,522 generated documents part this way.
298. **The place of an emptied choice under a template parts.** `a: {&:
     {d: *[3]}}`, data `a: {k: {d: 5|3}}`: both say `invalid`, `empty`.
     TypeScript stands at `$.a.k.d`, Go at `$.a.d`, the template's
     place and not the member's. 13 of the generated documents.
299. **The printed text of a value that still waits under `close()`
     parts in depth.** Schema `r: close({b: integer|string, c: ("bb" |
     5) & nof(.b, 7), d: nof(1, len(min(.c))) & (3 | true), a: mulof(.d
     + 1)})`, data `r: {c: "bb" | [4], a: 5}`: both engines say
     `incomplete` with the same three findings and codes. In the third,
     TypeScript prints `len(min(.c))` in the first arm and Go prints
     `len(min("bb"&nof(.b,7)))`: Go's `FuncVal.Unify` for `close()`
     drives its map once more before the data join. New with ruling
     163, where 0.77.1 said `error`; aligning the passes moves the
     order for every `close()`. Closed in #1328: both engines say
     `invalid` now, with the same four findings, text and sites. The
     data holds a choice, which the definition doesn't read, so nothing
     says which verdict is meant.
300. **Data that reads `.a` under `--at '$.a'`: the place of a refusal
     parts.** Schema `a: {c: path, a: pref(neq(.c))}`, data `{c:
     integer & min(.a) | 3, a: *5 | 6}`: both say `invalid`. The
     refusal of `3` against `path` stands at `$.a.a` in TypeScript and
     at `$.a.c` in Go, where 0.77.1 and the first wave have it. The
     data's `.a` copies the anchor's map: TypeScript stands the copy at
     `a.c` (`RefVal.find`), Go at `c` (`rv.path` in `go/ref.go`), with
     no landing place in `driveArg`. Same cause as finding 294; a fix
     moves every `--at` answer whose data read such a path. Closed in
     #1328 for this document: both stand the refusal at `$.a.c`, with
     the same text and sites. Finding 294 parts still.
301. **A cycle through two checks that a template closes.** `r: {&: {b:
     len(.a)}} & {k: {a: min(.b)}}` is `incomplete` in both engines,
     `valid` under `--partial`, and `error` in the definition. With the
     members side by side, `r: {a: min(.b), b: min(.a)}`, all three say
     `error`. The loop document of item 37 above, written wholly in the
     schema as
     `r: {&: {a: *1 | integer, b: 9 | len(.a)}} & {k: {a: min(.b) | 2}}`,
     parts the same way, and so does the cycle through a copy,
     `T: {b: min(.c), c: min($.r.b)}` with `r: $.T`. The definition's
     answer is the one to keep, as ruling 165 reasons for a spread in a
     result. 0.77.1 answers as the engines did. Settled building ruling
     139: all three say `error`.
302. **A cycle whose two halves stand in arms of choices, which the
     definition misses.** `r: {a: min(.b) | 2, b: 9 | len(.a)}` is
     `error`, `path_cycle` at `$.r.a`, in both engines, whatever the
     data. The definition says `valid`, and `incomplete` under
     `--no-fill`. Ruling 139 makes a cycle in any arm the schema's
     error, so the engines are right here, and the definition is not
     free of the defect that #1255 holds against them. Three generated
     rows held this form, and the case was taken out of the generator
     and left to #1255. 0.77.1 answers as the engines do. Settled
     building ruling 139: the definition says `error` too.
303. **A cycle in an arm of a choice inside a result of `match`
     (#1255).** With `k: integer` and `y: $.x.q.b`, `x: match($.k, 2,
     {q: {b: $.y}} | {q: {b: 1}}, {q: {b: 1}})` and the data `{"k":1}`
     is `valid` in both engines, and `error` in the definition. With a
     spread that puts the member there, `{q: {}} & ({&: {b: $.y}} | {&:
     {b: 1}})` as the first result, all three say `valid`. Both are the
     schema's error by ruling 139, so all three move on the second
     form, and they stand with #1255. 0.77.1 answers as the engines did.
     Settled building rulings 139 and 165 together: all three say `error`
     on both forms.
304. **A count over a value that holds none.** `v: integer &
     contains(1, 1)` is `incomplete` in both engines, `mapval_no_gen`
     at `$.v`, and `valid` under `--partial`. The definition says
     `error`, since a count is of a list or a map, and an integer has
     no members. The definition's answer is the better one, and the
     engines' is a gap. 0.77.1 answers as the engines do.
305. **A path inside the list that `neq` takes.** With `n: 1` and `v:
     neq([.n, 2])`, both engines read `.n` beside `v`: they refuse 1
     and 2 and admit 3, as `neq(.n, 2)` does. An earlier build of the
     definition read the path from inside the list, where it names
     nothing, and called the schema an `error`. Closed in #1328: the
     definition reads it beside `v` too, and all three agree on seven
     documents of the kind. 0.77.1 answers as they do, but for `n:
     integer` with `{"v": 3}`, which it called `invalid` and all three
     leave `incomplete` now.
306. **A size that is a string, over a list.** `v: list & len("a")` is
     `error`, `invalid-arg` at `$.v`, in both engines. The definition
     says `invalid` for `{"v": [1]}` and `incomplete` with no data.
     With the string behind a path, `s: "a"` and `v: list & len(.s)`,
     all three say `error`. The definition is the one to move. 0.77.1
     answers as the engines do.
307. **The definition's checker is slow on some documents.** Its `vetP`
     takes long, or recurses deeply, on some documents with nested
     `match`es or several of them. It did so before rulings 163 and
     165, and the building kept no small document for it.
308. **A `must` that fails beside a plain map.** `x: {a: 1, z: 2} &
     must({z: 3}, "m")` is `error` in both engines, whatever the data,
     as in 0.77.1. The definition says `invalid`, measured on #1328's
     build. With `z: integer` and `{"x": {"z": 2}}` all three say
     `invalid`, and so they do for `x: {z: 2} & nof(1, {z: 3})` with no
     data. So which verdict a trial takes where the schema alone fails
     it is open in the engines too.
309. **A sum over a member of a default, in its parent type.** `x: *{a:
     number, b: .a + 1} & {a: 5}` with the data `{"x": {"b": 2.5}}` is
     `invalid` in both engines, and `valid` in the definition, before
     ruling 167 as after it. 0.77.1 answers as the engines do.
310. **Two defaults that meet, overridden.** `x: *{a: number, b: .a} &
     *{a: 5}` with the data `{"x": {"b": 6}}` is `incomplete` in both
     engines, `valid` under `--partial`, and `valid` in the definition,
     before ruling 167 as after it. 0.77.1 answers as the engines do.
311. **A copy of a choice by a path, beside a member that reads its
     key.** `t: {k: 1} | {k: 2}` with `x: $.t & {k: 2, a: .k}` and the
     data `{"t": {"k": 2}, "x": {"k": 2, "a": 2}}` is `valid` in both
     engines and `invalid` in the definition. It is the document of
     ruling 166 with the choice behind a path, and that ruling's build
     doesn't settle it: a path copies the one arm `t` holds, where a
     name leaves each use its own choice. With the data `{"t": {"k": 2},
     "x": {"k": 1, "a": 1}}` both engines refuse `x: $.t & {a: .k}` and
     accept the same with a name for the choice. Reading `a` in each
     arm, as ruling 166 does, would let `x` take another arm than `t`,
     so the definition needs the value `t` ends with before `a` reads
     it. `x: $.t & {a: .k}` alone is `error` in the definition for every
     data. 0.77.1 answers as the engines do.
312. **What the search for a cycle in a waiting `match` costs.** Ruling
     165 has the engines read a result's spreads before any data, so
     the search costs what evaluating the result would. With `j:
     integer` and `x: match($.j, 1, T, {})`, where `T` is `{p: {}, q:
     {}, &: T}` nested 14 deep and ending in `{}`, the spreads make 2^14
     places: Go takes 6 s with no data, where 0.77.1 took 0.3 s. The
     same `T` outside a `match` is as steep in 0.77.1, since evaluation
     makes the places. A second shape still takes over 25 s in Go:
     sixteen `match`es whose results reach one place through spreads of
     different depths, beside a pair `a: match($.j0, 1, ($.c), 1)` and
     `c: match($.j0, 1, 1, $.a)` that the results then rule out. Both
     finish. A budget on places would end the first with a new answer,
     which is a decision. #1329 replaces this search, and is the place
     to time both.
313. **Past 1,000 ways of taking results, the search can refuse a cycle
     that no data closes.** It keeps the ways a value at a place is
     reached, each by the results it takes, and past 1,000 of them it
     reads the value under the results all the ways share. A schema of
     118 lines whose 1,058 ways to a member each conflict with the
     spread that reads `$.y`, half by one `match` and half by another,
     is `error`, `path_cycle` at `$.y`. With 968 ways it is `invalid`,
     as in 0.77.1. The two older bounds of the same search answer
     `path_cycle` past them too, by
     [clause 2](../docs/trust.md#clause-2-termination), so this one is
     built the same way and the clause names it. No row pins it. #1329
     replaces the search and keeps a bound of the kind, at 100 ways by
     its builder's report.
314. **Two `match`es over one subject whose patterns exclude each other
     count as two choices.** `x: match($.k, 2, {r: {b: $.x.r.c}}, {}) &
     match($.k, 3, {r: {c: $.x.r.b}}, {})` is `error`, `path_cycle`, in
     all three and in 0.77.1, though no `k` is 2 and 3. Decision 158
     counts a choice by its subject and its patterns as written, and
     the reference says so. Ruling 165 gives the spread form the same
     answer, in the rows `path-cycle-spread-over-two-choices-of-one-
     subject-*` of `test/spec/budget.tsv`. Telling such choices apart
     would move the rows `wc36` and `ra87` of `test/spec/def-path.tsv`,
     and is the maintainer's to ask for.
315. **A check whose argument is the map that holds it.** `r: {d:
     neq($.r)}` with `{"r": {"d": 5}}` is `invalid`, `invalid-arg` at
     `$.r.d`, in both engines, and `incomplete` with no data. The
     definition calls the schema an `error`, and so it does with
     `min($.r)`, and for `T: type({d: neq($.r)})` with `r: $.T`. A
     check over another map, `r: {a: {}, d: neq(.a)}`, is `invalid` for
     that data in all three, and `incomplete` with none. 0.77.1 answers
     as the engines do.
316. **A template's member that reads its own document by the full path,
     under an anchor, parted the engines.** `r: {&: {a?: integer, b?:
     integer & min($.r.k.a)}}` with the data `{"k": {"a": 1}}` and `vet
     --at '$.r'`: TypeScript said `invalid`, `invalid-arg` and `no_path`
     at `$.r.k.b`, in 0.77.1 too; Go said `valid`, as both do for the
     same data under `r`. `r: {&: {b?: any & format($.r.d)}}` with
     `{"k": {}}` parted the same way. Fixed in #1328: TypeScript says
     `valid` for both, and the rows `vet-at-template-member-*`
     of `test/spec/vet.tsv` hold them.
317. **A path under an anchor reads the schema, not the data.** `r:
     {b: maybe($.r.a)}` with `{"a": 3, "b": [3]}` and `vet --at '$.r'`
     is `valid` in both engines, and the same data under `r` are
     `invalid`. A member that is a path alone parts the same way: `r:
     {c: .a, a: integer}` with `{"a": 2, "c": 3}` is `valid` under the
     anchor and `invalid` as a whole document. No check is in either,
     so the repair of `contains`, `nof`, `when` and `must` under an
     anchor doesn't reach them. This shows in 0.77.1.
318. **A path from outside to a key of a choice's arms.** `x: ({k: 1} |
     {k: 2}) & {a: $.y}` with `y: $.x.k` and no data is `invalid` in
     both engines and an `error` in the definition. `x: *{k: 1} & *{k:
     1} & {a: .k}` with no data is `valid` in both engines and
     `incomplete` in the definition. Both are older than ruling 166,
     and 0.77.1 answers as the engines do.
319. **The definition refuses a spread whose `match` the schema
     settles.** `x: {q: {c: 2}, &: {b: match((.c), 1, {v: $.y}, {v:
     1})}}` with `y: maybe($.x.q.b.v)` and no data is `valid` in both
     engines, as in 0.77.1, and an `error` in the definition. `c: 2`
     settles the inner `match`, which takes `{v: 1}`, so nothing
     closes. The definition's check of decision 162 looks a subject up
     among the paths the document writes, and the spread's `.c` lands
     at `$.x.q.c`, which none writes. Without the key between, `b:
     match((.c), 1, $.y, 1)` with `y: maybe($.x.q.b)`, the definition
     refused the document before decision 162 too, by its alias-cycle
     rule. No row has either shape. #1329 reads a `match` in a template
     where the template lands: by its builder's measurement the first
     is `valid` there, and the second stays an `error` and belongs to
     #1232.
320. **A `match` in a spread that a member beside it settles, in a
     result of a waiting `match`.** `k: integer`, `x: match($.k, 2, {q:
     {c: 2}, &: {b: match((.c), 1, $.y, 1)}}, {z: 1})` and `y:
     maybe($.x.q.b)` is `error`, `path_cycle` at `$.x.q.b`, in all
     three and whatever the data. 0.77.1 said `incomplete` with no data
     and `valid` with `k` 2. Ruling 165 gives the spread the answer of
     the member written out, and written out the document is an `error`
     in all three and in 0.77.1. No data closes that cycle, though:
     where `k` is 2, `c` is 2 and the inner `match` takes 1. Ruling 142
     has a `match` the schema settles stand for the result it takes,
     and #1232 is open on how the cycle checks read one, so both forms
     may yet become `valid`. No row pins the spread form, so that such
     a change can move it. The rows `wc90` to `wc92` of
     `test/spec/def-path.tsv` hold a written form of the kind. The join
     with #1329's search answers the spread form otherwise: `incomplete`
     with no data and `valid` with `k` 2 in all three, as 0.77.1 did,
     since the member that settles the inner `match` stands in the same
     result. The written form is an `error` in all three still. Finding
     353 has the kinds where the three part.
321. **The definition refuses a path in the condition of a `must` that
     a name's body holds.** `%R = {start: integer, end: integer} &
     must({end: .start}, "m")` with `x: %R` and `{"x": {"start": 2,
     "end": 2}}` is `valid` in both engines, as in 0.77.1, and an
     `error` in the definition, which finds that the body doesn't
     stand. A `type()` around the body parts the same way. The same
     `must` written at `x` is `valid` in all three, and so is the name
     with `neq(5)` in the path's place. Decision 76 has such a path
     read the field. No check is in the document, so it is older than
     ruling 163. It is the fault of finding 235, shown with a bare path.
322. **A cycle of two checks that only the data closes.** `r: {&: {b:
     min(.c), c: min(.b)}}` with `{"r": {"k": {"b": 2}}}` is `invalid`
     in the definition, as it calls any cycle that only the data's tree
     holds, and `incomplete` in both engines, `valid` under
     `--partial`. 0.77.1 said `invalid` for it. With `c` given too,
     `{"r": {"k": {"b": 2, "c": 2}}}`, both engines say `incomplete`
     still, as in 0.77.1, though each bound holds: neither field gives
     the other a value to read. The definition says `invalid` there
     too. One check that reads its own place parts the same way, `r:
     {&: {e: neq(.e)}}` with `{"r": {"m": {"e": 1}}}`. Under `hide()`,
     `e: hide(neq(.e))`, both engines call that data `valid`, as 0.77.1
     does, and that is theirs to mend. Fixed in #1329: its search
     follows a cycle that only the data's tree holds, and both engines
     say `invalid`, `path_cycle` at `$.r.k.b`, for both documents, and
     at `$.r.m.e` for the check that reads its own place, under `hide()`
     too.
323. **The definition doesn't settle a `match` over a field beside it
     where it looks for a check that reads its own place.** `r: {a:
     integer & min(match((.k), 1, 3, 2, .a)), k: 1}` with `{"r": {"a":
     5}}` is `valid` in both engines, as in 0.77.1, and an `error` in
     the definition. `k: 1` settles the `match`, which takes 3, so the
     result that reads `$.r.a` is never taken. With the subject written
     as `1`, all three say `valid`. A cycle through two fields parts the
     same way, `r: {a: integer & min(.b), b: match(.k, 1, 3, 2,
     max(.a)), k: 1}`, and so does a subject that another field or a
     default settles. It is the fault of finding 319 in another place
     of the definition.
324. **A copy of a choice that the data settles isn't read again.** `r:
     {a: integer, b: 2 | min(.a)}` with `s: {a: integer, c: $.r.b}` and
     `{"r": {"a": 1, "b": 5}, "s": {"a": 9}}` is `valid` in both
     engines, `incomplete` under `--no-fill`, as in 0.77.1, and
     `invalid` in the definition. A path's copy reads the arms of a
     choice again where it stands (decision 104) and meets what the data
     writes at the target (decision 26), so `s.c` is `5` met with `2 |
     min(9)`, which holds nothing. Both engines refuse the same data for
     a member of a map, `b: {v: ..a}`, and take the target's 5 as it is
     for an arm, so they are the ones to move. Where the data leave
     `r.b` open, all three agree.
325. **A path in `nof` or `when` into the value under trial.** Decision
     76 has such a path in `must` read the field, and nothing says so of
     `nof` and `when`. `x: {b: integer} & nof(1, {b: min($.x.b)})` with
     `{"x": {"b": 2}}` is `invalid`, `nof` at `$.x`, in both engines,
     and an `error` in the definition, where `must({b: min($.x.b)},
     "m")` in its place is `valid` in all three. The engines never see
     the branch hold, so `nof(0, …)` there passes any value and `when`
     never asks for its second argument. A path to another field,
     `$.x.c`, is `no_path` in both. 0.77.1 answers as the engines do.
     Item 51 of the list for the maintainer asks which reading is
     meant.
326. **A path value as the end of a bound, in the definition.** `q: 1`
     with `r: {hi: string & neq(path($.q))}` and `{"r": {"hi": "b"}}`
     is `valid` in both engines, as in 0.77.1, and an `error` in the
     definition, as `min(path($.q))` is. The reference lets `neq` take
     a path value as its end. The definition has no such end
     (`Val.boundEnd?`), so a path that arrives with the data, `neq(.p,
     .n)` with `p: path($.q)`, makes the data `invalid`. That a path
     and a string may stand in one `neq` is the engines' reading, and
     no page states it.
327. **The definition holds a type to its own checks.** `T:
     type({tags: [&: string] & len(min(1))})` with `x: $.T` and `{"x":
     {"tags": ["b"]}}` is `valid` in both engines, as in 0.77.1, and
     `invalid` in the definition, whatever `x` holds. A type or a
     hidden map that could be made as it stands, `[]` or `{}` here, is
     tried as if it were output (`refusedAt`), and its size or its
     `must` refuses it. With a member that has no value yet, `name:
     string`, the definition agrees. A type is schema and isn't
     generated, so the engines are right. It is older than ruling 162,
     and the shape is an ordinary one.
328. **A check beside a kind it can't take.** `r: {c: integer &
     contains(5)}` is an `error` in the definition whatever the data.
     Both engines say `incomplete` with no data and `invalid`,
     `constraint` at `$.r.c`, for `{"r": {"c": 4}}`, as 0.77.1 does.
     `string & min(2)`, `integer & len(2)` and `integer & re("a")` are
     an `error` in all three. A bound over a field that holds only such
     a check parts the same way since ruling 163: `r: {d: contains(1),
     e: integer & min(.d)}` is an `error` in the definition, as it was
     in 0.77.1, and both engines wait for `d` now, `incomplete` with no
     data and `invalid` once `d` is a list. A bound over a field whose
     own bound admits nothing parts so too, in 0.77.1 as now: `r: {c:
     boolean, b: below(.c), a: string & min(.b)}` is an `error` in the
     definition whatever the data, and both engines say `incomplete`
     with none and `invalid` for `{"r": {"b": 1}}`. Without `a` all
     three agree. The row
     `vet-check-findings-of-a-check-refused-in-a-hidden-type-and-its-use`
     of `test/spec/vet.tsv` holds the form behind `hide()` and a path,
     which 0.77.1 called an `error`.
329. **A `match` over `key(n)` in a template.** The definition counts
     every result of a `match` over `key(n)` as read when it looks for
     a cycle, so `k: integer` with `x: {r: {c: 2}, &: {b: match(key(1),
     "q", $.y, 1)}}` and `y: maybe($.x.r.b)` is an `error`, though the
     result that reads `$.y` isn't taken. Both engines answer it by the
     data, `valid` for `{"k": 2}` and `incomplete` with none, as in
     0.77.1, but refuse the same `match` written at `r` as
     `path_cycle`, as the definition does. It belongs to #1232.
330. **`neq` of a list, read by a relative path beside a check.** A
     list is no end of a bound, so `neq` of one admits nothing: `b:
     (integer|string) & neq($.d)` beside `d: list` is an `error`,
     `empty` at `$.b`, in all three, and with `.d` too. With `d: list &
     contains(len(.b))` the definition says `error` still, for both
     spellings, and both engines said `incomplete`, as 0.77.1 does.
     Fixed in #1328: both engines say `error` for both spellings.
331. **A path to a field whose check waits left the check behind.**
     `r: {b: min(.a), a: integer, c: .b}` with `{"r": {"c": "x"}}` is
     `invalid` in the definition, under `--partial` too: its copy of
     `b` holds the check, and no integer bounds a string. Both engines
     read the value the data give `b` and left the check at `b`:
     `incomplete`, and `valid` under `--partial`, as in 0.77.1. A path
     from another map, `s: {a: $.r.b}`, parted the same way, and so did
     `b: len($.r.a)` beside `a: 1|2|3|4` with `{"s": {"a": 4}}`, an
     `error` in 0.77.1. Fixed in #1328: a path's copy holds the checks
     of the field it names while they wait, and all three say `invalid`
     for the three documents. A target written as two joined maps is
     left, in finding 338.
332. **A map as the count of `contains`.** `l: list & contains(1, {b:
     2})` is an `error`, `invalid-arg`, in both engines whatever the
     data. The definition says `incomplete` with no data and `invalid`
     for a list. With a path in the map, `contains(1, {b: min(.a)})`
     beside `a: integer`, it is the other way round: the definition
     says `error` whatever the data, and both engines `incomplete`,
     for `{"r": {"a": 1, "l": [1]}}` too. 0.77.1 answers as the engines
     do, so this is older than ruling 163. A list as the count of `nof`
     parts as the first form does: `r: {d: nof([1], 5)}` is an `error`,
     `invalid-arg` at `$.r.d`, in both engines whatever the data, and
     the definition says `incomplete` with no data and `invalid` for
     `{"r": {"d": 5}}`. The reference gives `nof` a number or a check
     for its count, so the engines are right there.
333. **A size over a list that reads the size's own check.** Three schemas
     that the definition refuses, an `error` whatever the data:
     `r: {a: min(.b), b: len(.p), p: [integer, max($.r.a)]}`,
     `r: {n: max(len(.l)), l: [&: max(..n)]}` and
     `r: {d: len(.e), e: [&: min(.d)]}`. Both engines answer the first
     two `incomplete` with all the data given, `valid` under
     `--partial`, and the third `incomplete` with none and `invalid`
     for `{"r": {"d": 1, "e": [4]}}`, each verdict as in 0.77.1. None
     is a cycle in the definition. In the first the names
     `a`, `b` and `p` lead back to themselves through the list, a name
     that does is read no further, and `Decls.illFormedR` refuses the
     bound left as a call. In the other two the check reads the list
     through a path, the list's template comes with it, and the relative
     path in the template (`..n`, `.d`) has no member there to be read
     at, so `Decls.resolvesB` refuses the document. By the reference, an
     argument outside a bound's domain, a container among them, makes a
     bound that admits nothing, whatever form the argument takes, and
     data that meets it is `invalid`. A list is no size, whatever its
     elements check, so the right answer is `invalid` for each once the
     data gives the field the check stands at, and `incomplete` over
     `{}`. With `p: [integer, integer]`, or `[&: integer]` for the
     template, all three say so. The definition is wrong on all three
     documents, and the engines on the first two.
334. **A bound over a list whose template reads a path.** `r: {c:
     above(.b), a: 3, b: [&: neq(.a)]}` with `{"r": {"b": [1, 2], "c":
     4}}` is an `error` in the definition and `invalid` in both
     engines, 0.77.1 too. `above(.b)` reads the list with its template,
     `.a` has no member there to be read at, and `Decls.resolvesB`
     refuses the document. With `[&: integer]` or `[&: neq(4)]` for the
     template all three say `invalid`. A list is no end of a bound, so
     `c: 4` meets a bound that admits nothing, and the engines'
     `invalid` is right by the same sentence of the reference. The
     definition is the one to move: a check needs only the kind of what
     the path leads to, so a path in the list's template that the check
     never reads should refuse nothing.
335. **A `match` under a check that holds no path, or reads a map.** The
     definition now waits with a check over a `match` whose subject is a
     path to a field with no value yet. Two forms are left. `c:
     min(match(integer, 2, 3, 4))`, the kind written in place, is an
     `error` in the definition and `incomplete` in both engines. `m:
     {x: integer}` with `c: min(match($.m, {x: 1}, 3, 4))` and `{"m":
     {"x": 1}, "c": 3}` is an `error` in the definition and `valid` in
     both engines, since a map is a value to `Decls.noValue` whatever it
     holds. Both engines answer as 0.77.1 does. The second is the
     definition's to mend. For the first no page says which is meant: no
     data can settle that `match`.
336. **TypeScript's parser overflows its stack on a call whose first
     two arguments each start with an operator and that takes a third,
     and a cycle through a `match` pattern in a template parts the
     engines.** `x: neq(.a, .z, 5)` throws `RangeError: Maximum call
     stack size exceeded` in TypeScript, whatever else the schema and
     the data hold. A path's leading dot counts as the operator, and so
     do `*` and `-`: `match(.a, .e, 5, any)`, `min(.a, .b, 5)`,
     `neq(..a, ..z, 5)`, `neq(*3, *4, 5)`, `neq(-1, -2, 5)` and
     `neq(.a, *3, 5)` throw too, and so does `neq($.a, $.z, 5)`. Go
     answers each. `neq(.a, .z)`, `neq(.a, 5, .z)`, `neq(5, .a, .b)`,
     `neq((.a), .z, 5)`, `neq(*$.a, 3, 5)` and `nof(1, .a, .z, 5)`
     don't throw. It is wider than two neighbours: `match(.b, 1, .b, 2,
     any)`, `neq(.b, 1, .b, 2)` and `match(.b, 1, 2, .b, any)` throw. A
     call throws where its first argument starts with an operator and so
     does any later one but the last: that holds of each of 4,608 calls
     of `neq` over eight kinds of argument, 3,168 of which throw.
     0.77.1 throws the same, so this is older than ruling
     163, and the fix is TypeScript's alone. It was found in `r: {b:
     match(.a, .e, 5, any), e: above(.b), a: integer}`, a cycle that Go
     calls an `error`, `path_cycle` at `$.r.b`, whatever the data. In a
     template, `r: {&: {b: match(.a, .e, 5, any), a: 1, e:
     above(.b)}}` with `{"r": {"k": {"a": 1, "b": 5}}}`, Go says
     `incomplete`, in 0.77.1 too.
     With a check for the pattern, `match(.a, nof(1, 3, .e), 5, any)`,
     a verdict parts on that data: TypeScript says `invalid`, as the
     definition does, with `path_cycle` at `$.r.k.b`, and Go says
     `incomplete`, `valid` under `--partial`. Both said `incomplete` in
     0.77.1, so this parting is new with #1328. With `min(.e)` for the
     pattern they parted so in 0.77.1 too. Written without the template,
     all three say `error`. Go is the one to move in the template.
     Fixed: TypeScript reads each of these calls as Go does. A guard in
     `ts/src/lang.ts` ends an argument after the first before the
     plugin makes the list a member of itself. The plain cycle is an
     `error` in both. The template half came with #1329: both engines
     say `invalid`, `path_cycle` at `$.r.k.b`, for each template here.
337. **The definition doesn't let a check in an arm of a choice wait.**
     Ruling 163 has a check wait wherever the schema writes it, and the
     definition judges one in an arm, or beside a default, by the
     schema of the field it reads. `r: {b: max(.a), a: integer, c: 8 |
     min(.b)}` with `{"r": {"b": 3, "c": 5}}` is `invalid` in the
     definition, under `--partial` too, as in 0.77.1, and `incomplete`
     in both engines, `valid` under `--partial`. With `c: min(.b)` all
     three wait. `r: {b: integer & min(.a), a: integer, e: 8 |
     neq(.b)}` with `{"r": {"a": 1, "b": 3, "e": 5}}` is an `error` in
     the definition, as in 0.77.1, and `valid` in both engines. With
     `e: neq(.b)` all three say `valid`. A bound over a path to such a
     choice is refused whatever the data settle: `r: {e: 8 | neq(.b),
     b: integer, a: integer}` beside `s: {c: integer & min($.r.e)}`
     with `{"r": {"a": 1, "b": 3, "e": 5}, "s": {"c": 5}}` is an
     `error` in the definition, and `valid` in both engines and in
     0.77.1. Of 808 documents compared, the engines give one verdict on
     each but one, where TypeScript throws as finding 336 says, and 82
     of the 693 generated ones part from the definition, every
     one with its check in an arm or beside a default: `8 | CHK`, `*5 |
     (integer & CHK)` or `(8 | CHK) & neq(.a)`. None of the 504 with the
     check at the top of its field parts. In 46 of the 82 the field
     read holds a check of its own, and the definition is the one to
     move. 12 read a field with a default, which is item 20 above, and
     24 read the choice through a path's copy, which is item 50 and
     finding 324.
338. **A map written as two maps joined with `&` is answered otherwise
     than the one map.** `r: {a: integer} & {e: min(.b), b: *3 |
     integer}` with `{"r": {"a": 1, "e": 5}}` is `invalid` in both
     engines, and the one map `r: {a: integer, e: min(.b), b: *3 |
     integer}` is an `error`, as both spellings are in the definition.
     With one member moved into a second operand, either way round, Go
     gives 103 of 5,382 spellings of 889 documents another verdict than
     the one map's, where 0.77.1 gave 522. 72 of the 103 hold a default
     in the schema, the family of item 20 above.
     The definition answers each of 98 sampled spellings as it answers
     the one map. One form is new with #1328: `r: {c: min(.a)} & {a:
     integer}` with `{"r": {"c": "x"}}` is `incomplete`, `valid` under
     `--partial`, where the one map, 0.77.1 and the definition say
     `invalid`, since no integer bounds a string. A check that waits in
     a joined map doesn't refuse a value of a kind it can't take, and
     nor does a path's copy of it: `r: {b: max(.a)} & {a: integer}`
     beside `s: {c: $.r.b}` with `{"s": {"c": "x"}}` waits too, as in
     0.77.1, where the one map is `invalid` now. The engines are to
     move.
     Fixed: for the waiting check. A field that another operand gives is
     read as the kind it holds, and a template's member too. Of 5,430
     spellings of 902 documents, 90 give another verdict than the one
     map's, where 117 did. 78 hold a default, and 12 are finding 349.
339. **A check that waits inside `close()`, `open()` or `pref()` doesn't
     refuse a value of a kind it can't take.** `r: {a: integer, b:
     close(min(.a))}` with `{"r": {"b": "x"}}` is `incomplete` in both
     engines, `valid` under `--partial`, where the definition and 0.77.1
     say `invalid`, as all three do with the check written bare.
     `open(min(.a))` and `pref(min(.a))` answer the same, and so does
     `close(integer & min(.a))`, where the kind beside the check refuses
     the string on its own and 0.77.1 called the schema an `error`. In
     a template and under `--at` it is the same. Once the data give
     `a`, both engines refuse the string. `hide()`, `type()` and
     `maybe()` around the check refuse it at once. New with #1328. A
     path's copy of the wrapped check waits too, `s: {c: $.r.b}` with
     `{"s": {"c": "x"}}`, as in 0.77.1, where the definition says
     `invalid` and the bare check's copy is `invalid` now. The engines
     are to move.
     Fixed: a call that gives back its argument is made while its check
     waits, so the check meets the data: `close()`, `open()`, `pref()`,
     `meta()`, `deprecate()` and `ident()`, one in another too.
     `pref(5 & min(.a))`, a check beside a value, still waits.
340. **`neq` over a path to a list that the data give.** `r: {c: list}`
     beside `s: {a: neq($.r.c)}` with `{"r": {"c": [1, 2]}, "s": {"a":
     3}}` is `invalid` in the definition and `valid` in both engines.
     With the list written in the schema, `r: {c: [1, 2]}` and `{"s":
     {"a": 3}}`, all three say `valid`. With a check beside the list,
     `r: {a: integer, c: when(len(.a), 5)}` and `{"r": {"a": 1, "c":
     [1, 2]}, "s": {"a": 3}}`, all three say `invalid`, with
     `invalid-arg` at `$.s.a` in the engines. 0.77.1 answers all three
     documents as the engines do now.
341. **A trial whose condition checks its own place, in a path's
     copy.** `T: type({d: when(min($.r.d), 7)})` with `r: $.T` is an
     `error`, `path_cycle` at `$.T.d`, in both engines whatever the
     data, as the member written at `r` is in all three and in 0.77.1.
     The definition answers the copy by the data: `incomplete` with
     none, and `invalid` for `{"r": {"d": 5}}`. `nof(1, min($.r.d))`
     and `nof(0, min($.r.d))` part the same way, and so does a plain
     map for the type, `T: {d?: when(min($.r.d), 7)}`. With the path
     alone for the condition, `when($.r.d, 7)`, with `must(min($.r.d),
     "m")`, with a bare check, `integer & min($.r.d)`, or with a name
     for the type, all three say `error`. 0.77.1 answered the copy of a
     trial by the data. A path's copy reads its members where it stands
     (decision 104), so the definition is the one to move. The row
     `vet-check-findings-of-a-cycle-in-a-condition` of
     `test/spec/vet.tsv` holds the engines' answer.
342. **A count over a value that holds no members, where the count's
     argument waits.** `r: {b: contains(min(.a)), a: integer}` with
     `{"r": {"b": 4}}` is `invalid`, `constraint` at `$.r.b`, in both
     engines, as in 0.77.1: a number has no members, whatever `a` is.
     The definition waits for `a`: `incomplete`, and `valid` under
     `--partial`. A string for `b`, a count beside the member,
     `contains(min(.a), 1)`, and `contains(neq(.a))` part the same way.
     So does a member read through a path, `c: min(.a)` beside `b: any
     & contains(.c)` with `{"r": {"b": "x"}}`, which 0.77.1 left
     `incomplete`. With `contains(.a)`, `contains(1)` or
     `len(min(.a))` all three refuse the number at once, and with a
     list for `b` all three wait. Inside a trial all three wait now,
     `must(contains(min(.a)), "m")` and `nof(1, contains(min(.a)))`
     over the same data, where 0.77.1 said `invalid`. The definition is
     the one to move on the count written bare, and all three on the
     trials. The rows `vet-check-waits-inside-a-count-over-no-list*`
     and `vet-check-findings-of-a-default-read-from-a-type` of
     `test/spec/vet.tsv` hold the engines' answer.
343. **A sum over a field whose check waits.** `b: (.c + 1)` beside `c:
     neq(.a)` and `a: integer`, with `{"c": 5, "b": 7}`, is `invalid`,
     `scalar_value` at `$.b`, in both engines, as in 0.77.1: the data
     give `c`, and 6 isn't 7 whatever `a` is. The definition holds the
     sum while the check at `c` waits: `incomplete`, and `valid` under
     `--partial`. With a path alone, `b: .c`, all three say `invalid`,
     and once the data give `a` all three agree. `c: integer & min(.a)`
     parts the same way, where 0.77.1 called the schema an `error`. The
     definition is the one to move. A call there, `b: upper(.c)` with
     `a: string` and `{"c": "x", "b": "Y"}`, is `incomplete` in both
     engines and an `error` in the definition, and belongs with item
     22 above. The row `vet-check-waits-at-a-field-an-operation-reads`
     of `test/spec/vet.tsv` holds the engines' answer.
344. **Go's parser drops the second argument of a call and reads the
     first twice.** With `a: 7`, Go prints `x: neq(*$.a, *3, 5)` in
     canonical form as `neq(5,7)`: the `*3` is gone, and `{"x": 3}` is
     `valid`. With `b: 3` beside it, `neq(*$.a, *$.b, 5)` takes `{"x":
     3}` too. It takes a first argument that is an operator over a
     path, a second that starts with the same operator, and a third
     argument: Go reads `neq((*$.a), *3, 5)`, `neq(*3, *$.a, 5)`,
     `neq(*3, *4, 5)` and `neq(*$.a, *3)` as written. TypeScript throws
     on the two that Go misreads, as finding 336 says, so no row can
     hold either yet. 0.77.1 does the same. Where the cause lies isn't
     settled. A call's arguments are read by `@tabnas/expr`, which both
     engines pin at 0.5.10, and its Go port is the first place to look.
     Fixed: on aontu's side, in `go/lang.go`. The cause is in the Go
     port of `@tabnas/expr`: with its own operators and an evaluator,
     `f(1*-x, 2*3, 5)` hands on `[1*-x, 1*-x, 5]`. It takes two
     expressions for one where they share an operator's record, so the
     engine gives each argument a record of its own. The paths need no
     star: `neq($.a, $.b, 5)` was misread too, and so was `match($.a,
     $.b, 5, 6)`.
345. **A check that waits takes a pass of the budget.** Since ruling 163
     a waiting check is read again on a later pass, so a schema whose
     fields settle one after another can run out of passes where 0.77.1
     finished. `r: *{a: *.e, e: integer, b: copy(.d), d: maybe(.f), f:
     min(.e)}` with no data is an `error`, `budget_passes` at `$`, in
     both engines and every mode. 0.77.1 and the definition say
     `incomplete`, and `valid` under `--partial`. `r: {a: .b & integer,
     b: .c & integer, c: min(.d), d: integer, f: integer | .g} | null`
     moves the same way in both engines. Of 9,000 documents generated to
     sit near the budget, chains and webs of checks, lists, matches and
     calls, 5 that 0.77.1 called `incomplete` are `budget_passes` now. A
     regression of #1328, and the engines' to mend: the change that
     builds rulings 164, 168 and 169 has a pass that changes nothing
     spend no budget, which answers each of the 5 as 0.77.1 did.
346. **A mark over a check on a list or a map loses the check.** `r: {b:
     hide(contains(3))}` with `{"r": {"b": [1]}}` is `valid` in both
     engines and in 0.77.1, and `invalid` in the definition. Evaluation
     loses it too: `b: hide(contains(3)) & [1]` is `{}`. The marks are
     `hide()` and `type()`, one in the other, and either with `close()`
     inside or around it. The checks are `len`, `contains`, `nof` and
     `when`, over a list or a map, alone, beside `list` or `map`, or in
     a choice: `hide(len(2))`, `hide(nof(1, [1], [2]))`,
     `type(when([1], [2]))` and `hide(contains(3) | 4)` all take a value
     that the definition refuses. `unique` and `must` under a mark
     refuse a list as they should, and so does every check over a
     scalar: `hide(min(3))` refuses 1, and `hide(contains(3))` refuses
     4. `close()`, `pref()`, `meta()`, `maybe()` and `copy()` keep the
     check. Such a check stands beside its list until the list is
     generated, and a marked field is never generated, which is the
     first place to look. The engines are to move.
347. **`pref()` over a value joined with a check.** The call isn't made
     while the check waits, since making it would settle the default and
     drop the check. In `r: {a: integer, b: pref(5 & min(.a))}`, `{"r":
     {"b": "x"}}` is `incomplete` in both engines, `valid` under
     `--partial`, and `invalid` in the definition. `{"r": {"a": 9}}` is
     `invalid`, `constraint` at `$.r.b`, in both engines, and
     `incomplete` in the definition, `valid` under `--partial`. 0.77.1
     called the schema an `error`. The bare `5 & min(.a)` is `invalid`
     in all three on both. With `a: 3` in the schema and `{"r": {"b":
     2}}` the engines say `valid`, as 0.77.1 does, and the definition
     `invalid`; `pref(5 & min(3))` is the same, while `*(5 & min(.a)) |
     integer` takes the 2 in all three. Of 9,672 wrapped documents asked
     in three modes, `pref()` gives another verdict than the bare check
     in 55 answers. 54 are of `5 & min(.a)`, on 18 documents, and the
     definition agrees with 48 of them: 36 are an `error`, `no_path` at
     `$.s.c`, for a path to such a field. It parts on 6, each a value of
     the wrong kind that `pref()` lets through. The last is `r: {a:
     integer, b: pref(8 | min(.a))}` beside `s: {c: $.r.b}` with `{"r":
     {"a": 3}, "s": {"c": 8}}`: `valid` in both engines and in 0.77.1,
     an `error` in the definition, and `incomplete` in all three with
     the choice bare.
348. **Data that isn't JSON parts the engines, and so does a site under
     `--at`.** Four documents part on data that aontu writes, all in
     0.77.1 too. The first two are finding 294, and the third is finding
     295. The fourth is schema `a: {&: {d: *[3]}}` with data `a: {k: {d:
     5|3}}`: `invalid`, `empty`, in both, at `$.a.d` in Go and at
     `$.a.k.d` in TypeScript, which is the member's own place. The
     definition reads data as JSON alone, so it answers none of the
     four. With JSON data, `r: {c: any} & {a: integer}` with `{"c": 5}`
     under `--at '$.r'` is `incomplete`, `mapval_spread_required` at
     `$.r.a`, in both, and the finding's second site, the map that lacks
     the member, is the schema's `{` in TypeScript and has no file, row
     or column in Go, as in 0.77.1. Go is the one to move on the site and
     on the fourth.
349. **A copy of a choice whose check waits answers by the order of the
     members.** `r: {e: (8 | above(.b)) & neq(.a), b: neq(.a), a:
     integer}` beside `s: {c: integer & $.r.e}`, with `{"r": {"a": 1,
     "b": 3, "e": 5}, "s": {"c": 5}}`, is `invalid`, `scalar_value` at
     `$.s.c`, in both engines and in 0.77.1. With `e` written after `b`
     it is `valid` in all of them. So a map written as two joined with
     `&` answers otherwise than the one map: 12 of 5,430 spellings, 6
     documents with two spellings each. Three are the one above, `b:
     min(.a)` with `e: (8 | min(.b)) & neq(.a)` read by a template, `s:
     {&: {c: $.r.e}}`, and the same with `neq(.b)` read by a list's, `s:
     [&: $.r.e]`. The other three have `b: integer & min(.a)`, which
     0.77.1 called an `error`. The definition gives one answer whatever
     the order or the spelling: `error` for four of the documents, and
     `invalid` for the two with `b: min(.a)`. The copy is taken while
     the check at `r.e` waits, and the `.b` in it then reads from `s`,
     as in finding 324. A further 78 spellings part that hold a default,
     the family of item 20 above.
350. **A default that a closed template's member lacks is reported at
     the root in Go.** `t: close({&: {v: integer, c: *.v | integer}, k:
     {}})` with `{}` is `incomplete` in both engines, with `no_gen` at
     `$` in Go and at `$.t.k.c` in TypeScript. 0.77.1 says `$` in both,
     and without the `close()` both say `$.t.k.c`. The definition calls
     the document an `error`, which is finding 237. Go is the one to
     move. Of 11,340 answers over copies of maps with a template, 36
     part between the engines, all so, and none in a verdict.
351. **A check over a `maybe()` whose path finds nothing.** `c: 1`
     beside `x: neq(maybe(.z))` with `{"x": 2}` is `invalid`,
     `invalid-arg` at `$.x`, in both engines and every mode, as in
     0.77.1. The definition says `valid`, and `incomplete` under
     `--no-fill` for `c`. The reference has an absence travel through
     `+` and leave a list without a hole, and doesn't say what a check
     makes of one: the engines read a check with no argument, and the
     definition no check. Older than ruling 163, and the maintainer's to
     settle.
352. **A macOS job of the daily run that gets no runner.** Of the 240
     macOS jobs in the sixty daily runs to 2026-12-26, 64 were cancelled
     with no step run and no log: 59 of them fifteen to seventeen
     minutes after they were queued, and five with their run. GitHub's
     annotation on such a job reads "The job was not acquired by Runner
     of type hosted even after multiple attempts", beside a notice of
     capacity limits on macOS runners. No job on Linux or Windows has
     it, and nothing in the tree causes it: the run's failed jobs are
     re-run once. One macOS job in the sixty ran and was cut at its time
     limit with a share of the shared rows silent, `TypeScript
     (macos-latest, latest)` on 2026-12-25 with Node 26.15.1, before the
     watch for a stalled share landed. None has since, so the watch has
     named no row yet.
353. **A `match` in a spread's template that chooses by a member, in a
     result of a waiting `match`.** With `k: integer` and `y: $.x.q.b`,
     `x: match($.k, 2, {q: {c: 2}, &: {b: match(.c, 1, 5, $.y)}}, {})`
     holds a cycle wherever `k` is 2: `c` is 2, so the inner `match`
     takes `$.y`. The definition says `error` whatever the data, as
     ruling 165 has it, and all three say so of the member written out,
     `{q: {c: 2, b: match(.c, 1, 5, $.y)}}`. Both engines say
     `incomplete` with no data, and with `{"k": 2}` too,
     `recursion_unexpanded` at `$.x.q.b` and `$.y`, which is `valid`
     under `--partial`. So did 0.77.1. They answer the same with `c:
     integer`, and with the member beside the `match`, `x: {q: {c: 2}} &
     match($.k, 2, {&: {b: match(.c, 1, 5, $.y)}}, {})`. The first build
     of ruling 165 refused these in both engines. #1329's search, which
     #1328 joins, leaves a `match` in a template to evaluation where it
     chooses by a member beside it, as its changelog entry says. With
     `q: {c: 1}` beside the `match` the inner one takes 5 and no data
     closes a cycle: the engines say `valid` where `k` is 2, as 0.77.1
     does, and the definition `error`. That one is the definition's to
     move, by its decision 143 (#1232). The rest is the engines' to
     mend, with rows then.
354. **Past 100 ways to a waiting spread, the search finds a cycle that
     isn't one.** Take a chain of `match`es that each lead on by either
     result, `p0: match($.j0, 1, $.p1, $.p1)` to `p6: match($.j6, 1,
     $.p7, $.p7)` with `j0?: 1|2` to `j6?: 1|2`, that ends at `p7:
     match($.k, 2, {&: {b: $.y}}, {})`, beside `x: $.p0 & match($.k, 2,
     {}, {q: {}})` and `y: $.x.q.b | 1`. No data closes a cycle: the
     spread stands where `k` is 2 and the member `q` where it isn't.
     With six `match`es in the chain every build says `incomplete` with
     no data, and `valid` with `k` 3 and each `j` 1. With seven, 128
     ways lead to the spread, past the 100 the search tells apart, and
     both engines say `error`, `path_cycle` at `$.x.q.b`, whatever the
     data. 0.77.1, #1329's search alone and the first build of ruling
     165 say `incomplete` and `valid`. The trust page states the bound's
     answer: past it the engine answers `path_cycle` as if one result
     closed the cycle. The same chain in front of a cycle through plain
     members, `p7: match($.k, 2, {c: $.y}, {c: 1})` with `y: match($.k,
     2, 1, $.p0.c)`, keeps its answer. The mirror is refused too, with
     the spread written in `x` and the member `q` behind the seven.
     #1329 has the same for a generator, on `main` too: with the chain
     ending at `p7: match($.k, 2, {}, {q: {}})`, `x: match($.k, 2,
     pack($.p0, {b: $.y}), {})` beside `y: maybe($.x.q.b)` is an `error`
     behind seven such `match`es and `incomplete` behind six, where
     0.77.1 says `incomplete` of both. So the changelog's line for
     ruling 139, that choices which double the ways no longer make a
     cycle where none is, holds up to the bound only. For a spread that
     waits, leaving the cycle to the data past the bound would keep the
     released answer: the engines' to mend, or the maintainer's to rule.
355. **The search for a waiting spread stops at a depth, and an
     unrelated member moves it.** With `k?: integer` and `y: $.x.q.b`,
     take `x: $.p.d.b & {q: {}}`, `p: match($.k, 2, ($.r.c.c.c), {})`,
     `r: match($.k, 2, {c: {c: {c: ($.s)}}}, {})` and `s: match($.k, 2,
     {d: {b: {&: {b: $.y}}}}, {})`. Where `k` is 2 the spread lands on
     `q` and closes a cycle, so ruling 165 makes the document an
     `error`, and the definition and the first build of the ruling say
     so. Both engines say `incomplete` with no data, as 0.77.1 did, and
     `invalid`, `path_cycle` at `$.x.q.b`, with `k` 2. Add `zz: a: a: a:
     a: a: a: a: a: match($.k, 2, ($.i), 1)` and `i: 1`, which touch
     nothing here, and both say `error`. The search follows a path only
     as far down as the longest place of a path and its own steps in the
     document, and the way to this spread passes a longer place,
     `$.r.c.c.c.d.b`, before it comes back to a short one. The trust
     page now records the limit of 100 keys down a path.

Numbers 356 to 365 are reserved for `-d15`. Numbers 366 to 399 belong to
the work on settled choices 54 to 69. The following comparisons were made
on 2026-12-28, except where dated otherwise.

400. **A `must()` under a default doesn't ask its condition while a check
     in its choice waits.** `u: type({a: integer, b: min(.a)} | string)`
     with `x: *must($.u, "m")` and `{"x": {}}` is `valid` on the landing
     branch. 0.77.1 says `invalid`, `must` at `$.x`, and evaluation
     refuses it. With the choice written in the call it is `valid` and
     evaluates in every build, and with `b: integer` it is `invalid` in
     every build. Both forms should be `invalid`. One mend was tried and
     taken out: with an arm allowed a path to a member that it declares
     itself (`strayIn` in `go/pref.go`), all data became `incomplete`.
401. **A hidden choice takes data that fail its check.** `u: type({a:
     integer, b: integer & min(.a)} | {z: integer})` with `x: hide($.u)`
     and `{"x": {"a": 3, "b": 1}}` is `valid` on the landing branch.
     0.77.1 says `invalid`, `closed` at `$.x.a` and `$.x.b`, and
     evaluation refuses it. The second arm takes the data: the seal of a
     type around a choice doesn't reach its arms, and a hidden map that
     lacks `z` isn't reported.
402. **A `type()` around a `deprecate()` loses its seal while a check
     waits.** `t: type(deprecate({a: integer, b: min(.a)}))` with
     `x: $.t` takes an extra key `c`, in `vet` and in evaluation, in every
     build. With `b: integer & min(.a)` 0.77.1 said `error`, and the
     landing branch takes the key. With `b: integer` it is `invalid`,
     `closed` at `$.x.c`, in every build.
403. **A `pref()` over a choice doesn't take the other arm where a value
     stands beside a check.** `x: pref({a: integer, b: 2 & min(.a)} |
     string)` with `{"x": "s"}` is `incomplete`, `mapval_no_gen` at `$.x`,
     on the landing branch. 0.77.1 says `valid`, and it evaluates. It
     should be `valid`.
404. **A default over a name takes a checked field of another kind.**
     `%U = {a: integer, b: min(.a)}` with `x: *%U` and `{"x": {"a": 1,
     "b": "s"}}` is `valid` and evaluates, in every build. Written in
     place, `x: *{a: integer, b: min(.a)}`, it is `invalid`, `empty` at
     `$.x`. In more than half of what the sweep leaves, the checked
     field is of another kind like this.
405. **A default over a `must()` is an error where its map reads its own
     field.** `t: type(must({a: integer, b: .a}, "m"))` with `x: *$.t` and
     `{"x": {"a": 1, "b": 1}}` is an `error`, `no_path` at `$.x.b`, in
     every build. It evaluates, and with `x: $.t` it is `valid`.
406. **A `close()` around a `must()` over a named choice refuses the
     other arm.** `%U = {a: integer, b: min(.a)} | string` with `x:
     close(must(%U, "m"))` and `{"x": "s"}` is `incomplete`,
     `mapval_no_gen` at `$.x`, and evaluation refuses it, in every build.
     Without the `close()`, or without the check, it is `valid`.
407. **A `must()` over optional members is incomplete where the data
     leave them out.** `x: must({a?: integer, b?: min(.a)}, "m")` with
     `{"x": {}}` is `incomplete`, `conjunct` at `$.x`, in every build.
     With `b?: integer` it is `valid`. It should be `valid` in both, since
     nothing is left to check.
408. **Where the definition parts from the engines.** Compared on
     2026-12-27, and not again since. The definition says `error` in every
     mode for a `must()` or a default over a path or a name whose target
     holds a check that waits, and for a `pref()` over a choice with one.
     It reads `*hide(X)` as `*X`. It takes an extra key under
     `type(maybe(MAP))` through a path, which the engines refuse with the
     seal through `maybe()`. It says `invalid` for the document of 407. Of 1,603
     sampled cases it agreed with the landing branch on 1,167 and with
     `main` on 389.

## The language server, for what follows

Every feature of part 3 is built. Where things are:

- **The analysis layer**, in `ts/src/cursor.ts` and `go/cursor.go`:
  `pathAt`, `sitesOf`, `describeAt`, `definitionAt`, `membersAt`,
  `symbolsOf`, `referencesAt`, `renameAt` and `actionsAt`, with their Go
  twins in PascalCase, and `cursorWalk`, which `findVal`, the outline and
  the references share. Positions come from `positionOf`, which counts a
  line's code units once and finds the line by binary search, so a long
  line stays linear.
- **The servers**, in `ts/src/lsp.ts` and `go/lsp/lsp.go`, with Go's
  message handler in `go/lsp/handler.go`. Each capability is advertised
  in `initialize`; rename refuses with a `ResponseError` of code
  `-32803` whose message names the site, the same text in both.
- **The shared rows**, in `test/spec/cursor.tsv`, in the modes `at`,
  `sites`, `describe`, `define`, `members`, `symbols`, `refs`, `rename`
  and `actions`, which [the shared spec](../docs/shared-spec.md)
  describes; a row that names a fixture file writes `__FIXTURES__` for
  the fixture directory's path.
- **The documentation**: [`docs/lsp.md`](../docs/lsp.md) and
  [`wire-your-editor.md`](../docs/how-to/wire-your-editor.md).

What the next change to a server will meet:

- **References' writes are the `model why` sites**, so a reference's
  path lists the value it reads; rename finds the written key spans
  itself, in the open document and in included files under the root,
  whose text the TypeScript include record now keeps as Go's did.
- **Rename refuses a path a reference copies** wherever the copy is
  written or read, so a type's field that its instances write cannot be
  renamed; a plain `&:` spread beside a key allows it. The root is
  `workspaceFolders`, then `rootUri`, then `rootPath`, as the include
  root already uses.
- **Code actions run `trim --check` on each request**, one evaluation
  per removable entry, and the servers publish no diagnostic for what
  `trim` finds, so the action is offered by range only.
- **The outline is of what the document writes**: a key by its text
  without quotes, a key written twice as two symbols, list elements by
  position, a spread's template as `&`, a type or a conjunction as kind
  Variable, and no declarations.

Parity for each feature was proved by a probe: both servers driven over
standard input with the same requests at every character of a set of
documents, 15,988 requests for rename and 8,929 for references at the
last count, and their answers compared. The scripts were scratch files
and are not in the repository; a feature that answers at a position
deserves one.

## How the work is done here

[`AGENTS.md`](../AGENTS.md), [`DEV-PROCESS.md`](../DEV-PROCESS.md),
[the testing page](../docs/contributing/testing.md) and
[`STYLE-GUIDE.md`](../STYLE-GUIDE.md) hold the rules. What they do not
say, learned on this work:

- **Rows from both engines.** Write the rows from the TypeScript engine,
  then run the Go runner over the same file. A row Go answers otherwise
  is a divergence to resolve, never a value to copy.
- **Parallel work in worktrees.** Independent tasks were built at once,
  each in its own `git worktree` on its own branch, sharing one
  `ts/node_modules` by symlink, and merged one at a time into the branch
  that opens the pull request. Two changes to one file that each pass
  the comment gate's density can fail it together; a resolved conflict
  in `ts/dist` must be rebuilt before the push, or the happy path
  refuses the tree, and `npm run build` can leave such a file as it
  was, so force it with `npx tsc --build --force src test` and search
  the tree for conflict markers; and two definition changes meet in
  `spec/Oracle.lean`'s imports and the oracle's `main`, whose nesting
  the compiler limits, so the `paths` rows are split into two lists.
- **One heavy job at a time.** With seven builders at once on four
  shared processors, every heavy job (a forced build, `make quick`, a
  whole TypeScript group, the whole Go suite, a coverage run, `lake
  build`) ran under one machine-wide `flock`, the integration's own
  jobs first, held only for the command. The lock, not the processors,
  set the pace. A focused coverage run names its tests or row files
  exactly: a `--test-name-pattern` that matches a suite's name runs the
  whole suite.
- **A base that moved.** `main` moved under each pull request several
  times an hour. Merge it in before the pull request merges and run
  again what the change touches; in `CHANGELOG.md` keep both entries.
  Another track's engine change can leave a unit test stale that only
  the sampled group runs: #971's canon and #1078's marked root both did,
  and the fix was the test's expectation, said once on the pull request.
- **The prose counts.** CI pins Vale 3.14.0, and a `master` build
  reports some two thousand more alerts, so the counts must be measured
  with the pinned version: `go install
  github.com/errata-ai/vale/v3/cmd/vale@v3.14.0` with `-ldflags "-X
  main.version=3.14.0"`, since the counts script reads the version. Then
  `vale sync`, `make prose`, and `node ts/scripts/vale-counts.cjs
  --write`.
- **The definition.** `elan` installs with no toolchain; `elan
  toolchain install leanprover/lean4:v4.24.1` fetches the pinned one, and
  a full `lake build` of `spec/` takes half an hour on a loaded machine.
  One build at a time.
- **Coverage stays at 100 % in both ports**, and the daily run checks
  it. An export list's coverage exclusion counts its lines, so `N` moves
  with each export added, and `covcheck.test.ts` checks it.
- **The comment gate**, `make comments`: a comment is only for
  surprising code and as short as it can be, and a file's comment lines
  are at most 12 % of its code lines. "UTF-16 units" reads as a count
  claim.
- **Before a push**, `make quick`, then the tests of what changed; for a
  change to evaluation, every shared row in both engines, about twenty
  minutes together on four shared processors.
- **The automatic review.** A review posts findings when a pull request
  opens, three on each of this session's three. Every one reproduced;
  check each in both engines, fix it in both, answer the thread and
  resolve it. One found a quadratic step the twin test then exposed in
  the other port.
- **Each task's records** land with it: a progress note in the plan, an
  entry under Unreleased in the changelog, the register where the task
  is a built-in or a model, and the documentation pages it changes.

## What has been built

| Pull request | What it carried |
|---|---|
| #856 | the comparison with CUE, and part 1 of the plan |
| #877 | parts 2 to 11 of the plan with their rulings, every open issue placed (IS1, IS2), and the input and output note |
| #911 | C6 in part (#870, #871), C7, HV1, HV2 and HV4 |
| #915 | HV3, CG1, CG2 and LS4 |
| #925 | LS1 |
| #934 | a value sited where it is written, by ruling 65 |
| #966 | KP1 |
| #972 | a host value that reads a path refused in both engines, and the plan's notes on the decision records |
| #989 | KP2 |
| #999 | LS9 |
| #1019 | BT1 |
| #1039 | LS2 |
| #1046 | LS3 |
| #1049 | this note's first version |
| #1087 | CG4, BT2, LS5, and the data file operand read by its extension |
| #1093 | C1, C2, #658 with BT4 and BT5, #754, LS6, and the fold divergence found with C1 |
| #1100 | C8, LS7, LS8, and the definitions of `at` and of `pack`'s key argument |
| #1109 | C4, rulings 51 to 70 where they move the engines, findings 1 to 4 and 6 to 8 below, and `fmt`'s refusal of a data operand |
| #1153 | rulings 71 to 85 where they move something: a quoted root segment reads the key, and the definition's decisions 111 and 116 to 118 |
| #1154 | C3 and C5 in both engines, with #786 fixed first |
| #1160 | the definition of `index`, `outer` and the replace value's `key()` (decision 127), decision 111's named table, and two engine rulings: quoting any unspellable segment and the replace value's error path |
| #1179 | findings 14 and 15 fixed (a map-written named emit table), RP1 in both engines and the definition (decision 126), and the review's three fixes: a copy between members of one spread, a landing key equal to the file's first segment, an include in a generator's template |
| #1188 | RP2 to RP5 in both engines and the definition: a file is whole where it lands (#842), a captured path from an included file generates its global address, the `vet` lint `file_root_path`, the docs |
| #1111 | the definition's decisions 108 to 112, the three-argument `pack`'s template paths, and the definition of `range` |
| #1193 | rulings 106 to 113 in both engines and the definition: a template file's declaration read at each member, a root list refused a file with names (#518), a list element parsed alike, an included file's frame through the API, `model why` rows over fixtures, the playground bundle, decision 135 |
| #1200 | rulings 114 to 117 in both engines and the definition: a template file's declaration nothing uses read at each member (decision 136), a captured address written once in `model why` |
| #1217 | LV1 in both engines by rulings 118 to 121; #474 and #756 in both engines, with the definition's rows; the definition's largest module built one proof at a time |
| #1221 | the review's two fixes on #1217: a held path value's constraint in the JSON Schema export, and TypeScript generating such a value with no context |
| #1222 | finding 24 by ruling 124: `+` groups an operand of a looser operator in canon |
| #1223 | findings 22 and 23 by ruling 125: a held link framed at the address it holds, and a refused document as one diagnostic in both language servers |
| #1234 | ST1 and ST3 in both engines and the definition (decisions 137 and 138), with `VERSION` at 0.77.0 |
| #1235 | LV3 to LV5; findings 25 to 29 by ruling 126; ruling 128; ST2 in both engines |
| #1236 | findings 30 to 32 by ruling 127: nine differences between the engines given one answer, the depth budget held before evaluation, an elided value framed where its value was due |
| #1242 | ST2's definition (decisions 152 and 153), and ST4 to ST7 in both engines: the five identifiers, `bytes`, a name in quotes refused bare as `name_kind`, and the pages on the scalar types |
| #1252 | ruling 134 in both language servers; findings 38 to 45 by ruling 139; BT3 with rulings 138 and 140; and the definition of ST4 to ST6 (decisions 154 to 156) |
| #1268 | rulings 141 to 143 in both engines: an elided value in a declaration, four problems Go framed outside the included file, includes of a value that is no map; findings 61 and 62 in the definition; and TypeScript's paths after a package file is read (finding 130) |
| #1270 | rulings 144, 147 and 148 in both engines: `bytes()` with no step bound, elided values refused where they are written, one refusal printed once with one frame and message, the formatter's lists, elisions and long chains, ASCII extension names, and module resolution confined to the root; the coverage page's counts from the tree; and the problems found bringing the package system to this engine: a module verified once, the compatibility gate's profile, and the places of refusals; a default over a waiting call (#1184), and what the definition answered beside it: marks in patterns and on arguments, seals and marks in a choice, `move()`, the calls a copy makes again, documents that read their own place, a path that waits for a member's template (#691), a check and a default that read the copy they stand in (#812, #465), a sealed schema that meets its data, and a type or a name that joins or checks its own fields; then a `must()` over a record's own fields that waits for the data (#1312), a seal that closes a map or a list beside a check, an arm whose path leads into the choice's own place, `vet --at` at the value's own address, a map whose calls wait refusing another kind at once, and a finding that shows a call as written |
| #1317 | what 0.77.0 is released from: its changelog, with what a project moving from 0.76 meets, and `model why` listing a call and a sum as their author wrote them (finding 232) |
| #1318 | the packaging script and the time limits 0.77.0's release ran into, the packages built daily, and CG3 |
| the one that carries this note | findings 241, 248 to 250 and 253 in both engines |

Outside this repository, tabnas/expr#121 is the parser fix that IS3
waits to release.

## Questions for the maintainer

### Settled building rulings 151 to 169

Where one of these rulings was silent, the building chose,
conservatively, and the maintainer can change any of the choices. Each
item says what was built and, where the building has one, its
recommendation. Item 1 comes first because the engines and the
definition no longer agree there, and item 44 is the second such
place. Items 2 to 35 follow the order of the rulings, and items 36 on
came with the definition's half of rulings 162, 163, 165 and 167.

1. **Does a name written as an arm or a default take the keys of its use
   (ruling 161)?** Here the engines part from the definition, where they
   agreed in 0.77.1. Each row below has `%Y = close() & {b: 1}`.
   TypeScript and Go answer alike on every one. The definition's answers
   are those of its build before these rulings, and match 0.77.1's.

   | `x` | Both engines now | 0.77.1 and the definition |
   |---|---|---|
   | `(%Y \| 2) & {c: 1}` | `{"b":1,"c":1}` | refused |
   | `(*%Y \| 2) & {c: 1}` | `{"b":1,"c":1}` | refused |
   | `*%Y & {c: 1}` | `{"b":1,"c":1}` | refused |
   | `%Z & {c: 1}`, with `%Z = %Y \| 2` | `{"b":1,"c":1}` | refused |
   | `({u: %Y} \| 2) & {u: {c: 1}}` | `{"u":{"b":1,"c":1}}` | refused |
   | `%Y \| 2`, then `x: {c: 1}` | `{"b":1,"c":1}` | refused |
   | `(%Y \| 2) & {b: 1, c?: 1}` | `{"b":1,"c":1}` | `{"b":1}` |
   | `(%Y \| {d: 1}) & {c: 1}` | `disjunct_no_gen` | `{"c":1,"d":1}` |

   The definition contradicts itself here. It accepts the key with the
   body written out, `((close() & {b: 1}) | 2) & {c: 1}`. It accepts it
   in a template, `{&: %Y | 2, m: {c: 1}}`, under `maybe(%Y | 2)`, and
   beside another choice, `(%Y | 2) & (3 | {c: 1})`. The engines give
   both keys for all four. It refuses only where the arm meets plain
   terms at its own place, since `Decls.readArms` reads an arm that
   writes a name before the meet.

   A recursive name is the second case. For `%R = close() & {v: integer,
   k?: %R}` with `x: %R & {v: 1, w: 5, k: {v: 2}}`, both engines
   generate the value, `w` in it, as 0.77.1 did. The definition refuses
   it, since it never expands a recursive name.

   Built: the engines read the call where the name is used, in every
   place. Recommended for both cases: the definition moves. To keep its
   present answer for an arm, the engines would have to seal an arm that
   writes a name before it meets the terms beside it, and only outside
   templates and calls. No shared row holds any of these documents.
2. **Does Go supply the extension under a `{mem}` trust profile (ruling
   151)?** With the keys `/v/w.aontu` and `/v/lib2/index.aontu`,
   `@"/v/w"` and `@"/v/lib2"` find them in both engines. In 0.77.1 Go
   answered `multisource_not_found`, and the ruling doesn't name this.
   Built: Go reads the same three names there as on disk. Recommended:
   keep it.
3. **Does a nested declaration that nothing generates stay accepted
   (ruling 152)?** `a: *1 | {%m = 1}` is `{"a":1}` in both engines, as
   in 0.77.1, though the reference calls `alias_not_toplevel` a refusal
   of the parse. The parser accepts such a map, and unification refuses
   it, as in `a: {%m = 1}`. A check for it was built and taken out
   again, since it refused two stored rows,
   `emit-alias-decl-is-not-a-member` and
   `filter-alias-decl-is-not-a-member`. Recommended: leave it.
4. **Does every check refuse a refused argument as `invalid-arg` (ruling
   153)?** The ruling's example is `nof`. Built: every constraint call
   does, so `1 & nof(0, 50%)`, `1 & min({x: 50%})`, `1 & neq(50%)` and
   `[1] & unique(50%)` are all `invalid-arg` at the call. 0.77.1 gave
   the value 1 for the first. Recommended: keep it.
5. **Does a call that is refused before evaluation keep its own code in
   a check's argument (ruling 153)?** `a: 1 & nof(0, nosuch(1))` is
   `unknown_function` and `a: 1 & nof(0, upper())` is `func_arity`, in
   both engines and in 0.77.1. Built: unchanged, since such a call is
   refused so anywhere. Recommended: keep it.
6. **Does canon drop an arm that a refused argument spoils (ruling
   153)?** `a: *1 | when({x:}, 2)` is refused in both engines, as it was
   in 0.77.1. Its canon was `{"a":*1|when({"x":nil},2)}` and is
   `{"a":*1}`, so its hash moves too, and that text generates where the
   document doesn't. The building gives no recommendation.
7. **Is a refused check reported at each path that reads it (ruling
   153)?** `b: $.a` above `a: 1 & nof(0, 50%)` reports `invalid-arg` at
   `$.b` and at `$.a`, as `1 & 2` in that place reports `scalar_value`
   at both. The ruling on repeated refusals says "once". Recommended:
   keep it, as for a conflict.
8. **Do an unknown function and a spread leave `gen_custom` too (ruling
   154)?** `"a" & gen({custom: nosuch(_)})` is now `unknown_function`,
   and `"a" & gen({custom: upper(_, &: 1)})` is `invalid-arg`, each at
   the field's `custom`. Both were `gen_custom` in 0.77.1. Recommended:
   keep it.
9. **Is a refused custom expression in a template reported at each
   member (ruling 154)?** `t: {&: gen({custom: 50%}), a: "x", b: "y"}`
   reports `bare_punct` at `$.t.a.custom` and at `$.t.b.custom`, in both
   engines. `vet` reports it once, at `$.t.&.custom`. Recommended: keep
   it.
10. **Do the refusals on which the engines agreed move under an anchor
    (ruling 155)?** The ruling speaks of Go. With the schema `a: {b:
    number}` and `--at $.a`, the data `x: 50%` was refused at `$.x` in
    both engines, and is refused at `$.a.x` now. Built: both moved, by
    the ruling's principle, for a refusal at the top of the data, in an
    arm or in a declaration. Recommended: keep it.
11. **Do `closed` and `no_path` move with them (ruling 155)?** With the
    same schema and anchor, `t: 2` under `--closed` is refused at
    `$.a.t`, and `x: $.nope` at `$.a.x`. Both were at the data's own
    path in 0.77.1. Six stored rows moved. A tool that added the anchor
    itself must stop, as the changelog says. Recommended: keep it.
12. **Where does data stand that doesn't parse (ruling 155)?** A YAML
    file of the two lines `b: 1` and ` c: 2` is `syntax` at `$` under
    `--at $.a`, in both engines, since it has no value to place.
    Recommended: keep it.
13. **Where does a refusal in a template of the data stand (ruling
    155)?** With `--at $.a`, the data `x: {&: {z: 50%}, w: {}}` is
    refused at `$.a.x.z` in both engines, the template's place, as it is
    at `$.x.z` with no anchor. TypeScript said `$.a.x.w.z`. Recommended:
    keep it.
14. **Do the warnings under an anchor move too (ruling 155)?** The
    schema `a: {old?: deprecate(integer, "gone"), b: number}` under
    `--at $.a` warns `deprecated` at `$.old`, and `a: {b: *1.5 |
    integer}` warns `pref_not_instance` at `$.b`, in both engines and in
    0.77.1. Built: left as they were, since the ruling speaks of
    refusals. The building asks this one, and gives no recommendation.
15. **Does an incomplete package file refuse the import (ruling 157)?**
    A vendored package whose `pkg.aontu` says `version: string` is
    `package_invalid`, and so is one that says `main: string`. 0.77.1
    read the entry `main.aontu` for both. Built: a file fails when
    `aontu pkg.aontu` refuses it. That moved one stored row, now
    `mod-file-does-not-evaluate`. Recommended: keep it.
16. **Is `package_invalid` the name, and `parse` the class (ruling
    157)?** No existing code fitted. Its text names the file and the
    cause, `package file does not evaluate: <file> (mapval_no_gen: …)`.
    Recommended: keep both.
17. **Does a written `nil` under an operator stay unresolved (ruling
    158)?** `a: 1 + nil` is `mapval_no_gen` at `$.a` in both engines, as
    in 0.77.1, where `a: 1 + $foo` is `unknown_var`, once. A written
    `nil` is no refusal. Recommended: keep it.
18. **Does a project inside another still fall back to the outer
    lockfile (ruling 160)?** `inner/pkg.aontu`, with no lockfile of its
    own, and an import of `corp.example/common` that the project around
    it pins: both engines read the package through the outer project, as
    in 0.77.1. The ruling doesn't say. Recommended: keep it.
19. **Is it right that the hash of `copy(%Y)` moves (ruling 161)?** With
    `%Y = close() & {b: 1}` and `x: copy(%Y)`, the data `{"x":{"c":1}}`
    was `valid` in 0.77.1 and is `invalid`, in both engines and in the
    definition. The copy keeps the seal, so its hash and its answer to
    `aontu subsume` change. `copy(close() & {b: 1})`, with no name,
    answered so already. Recommended: keep it.
20. **Does a check wait for a field that has a default (ruling 163)?**
    This and the next four came with the building of ruling 163, and
    the definition answers each as both engines do. `lo: *1 | integer`
    with `hi: min(.lo)` is `error` in all three, even for the data
    `{"lo":3,"hi":4}`, as in 0.77.1, since a default is a value.
    `min(.lo + 0)` over the same field is judged with the data: `valid`
    for that data, `invalid` for `"hi":2`. A default read through a
    path is one too: `r: {a: *3 | integer, b: .a, e: pref(.b)}` beside
    `s: {b: neq($.r.e)}` is an `error` in all three, as in 0.77.1. With
    `a: integer` there the definition says `error` still, since
    `pref(.b)` is a default, and both engines `incomplete`. Built:
    unchanged where the check reads the field itself.
    Recommended: a ruling that lets the default wait too, which moves
    the definition with the engines.
21. **Is a field left out under a lone check `incomplete` (ruling
    163)?** `lo: integer` with `t: min($.lo)` and the data `{"t":1}` was
    `invalid` in 0.77.1 and is `incomplete` in all three, `valid` under
    `--partial`. The definition's generated rows bd66 to bd71 moved with
    it. Recommended: keep it, since the ruling says so and the place of
    the check no longer matters.
22. **Do calls wait as checks do (ruling 163)?** `c: string` with `u:
    upper(.c)` is `error`, `func_arg` at `$.u`, in both engines, even
    for the data `{"c":"a","u":"A"}`. Built: the ruling is read as one
    on checks alone. The building gives no other recommendation.
23. **Are bounds that contradict each other judged with the data (ruling
    163)?** `lo: integer` and `hi: integer` with `t: min(.lo) &
    max(.hi)`, and the data `{"lo":3,"hi":1,"t":2}`, is `invalid`,
    `constraint` at `$.t`, where 0.77.1 called the schema an `error`.
    Built: before the data only the kinds are compared. The building
    gives no other recommendation.
24. **Does a name for a kind make a check wait (ruling 163)?** `%lo =
    integer` with `hi: min(%lo)` is refused with `invalid-arg` at `$.hi`
    in both engines, `invalid` for the data `{"hi":4}`, as in 0.77.1.
    Built: unchanged, since a name is no field that the data can fill.
    The building gives no other recommendation.
25. **Does a spread meet a member in another term of the meet (ruling
    165)?** This and the next came with the building of ruling 165.
    With `k: integer` and `y: $.x.q.b`, both `x: {q: {}} & match($.k, 2,
    {&: {b: $.y}}, {})` and `x: {&: {b: $.y}} & match($.k, 2, {q: {}},
    {})` are `path_cycle`, the schema's error, in both engines and the
    definition. In 0.77.1 they were `incomplete` with no data and
    `invalid` with `{"k":1}`. The ruling speaks of a cycle in one
    result, so this goes a step past its words. Recommended: keep it,
    since the cycle is an error already with the member written out, `x:
    {q: {b: $.y}} & match($.k, 2, {}, {})`.
26. **Is a cycle in an arm of a choice `path_cycle` too (#1255, beside
    ruling 165)?** `x: {q: {}, &: {b: $.y}} | {q: {b: 1}}` with
    `y: $.x.q.b` was `invalid` in both engines, `disjunct_no_gen` at
    `$.x`, and so it was with the member written out,
    `x: {q: {b: $.y}} | {q: {b: 1}}`. So it was in 0.77.1, and the
    definition said `error`. It is no question: ruling 139 makes a cycle
    in any arm of a choice the schema's error. Built with that ruling
    (#1228), so both forms are `path_cycle` in both engines too, and so
    is finding 302, which the definition missed.
27. **Is a level that the schema itself writes refused for all data
    (ruling 168)?** This and the next four show on the branch
    `claude/happy-sagan-unfzdd-r168`. `t: type({v: integer, k?: ..t &
    {w: 1}})` with `x: $.t` is `error`, `no_path` at `$.t.k.k`, for all
    data. 0.77.1 answered `valid` for `{"x":{"v":1}}`, which leaves `k`
    out. It is the one answer found that went from accepted to refused
    with no data at the level, and the ruling doesn't name it. Built so
    because the reference speaks of a level that "the data or the schema
    writes", and because `%T` with such a body already answers so.
    Recommended: keep it.
28. **Is a second level that the data reach `invalid` (ruling 168)?**
    For `t: type({v: integer, k?: ..t})` with `x: $.t`, the data
    `{"x":{"v":1,"k":{"v":2}}}` is `invalid`, `no_path` at `$.x.k.k`,
    and so is the data one level deeper. 0.77.1 said `incomplete`. The
    ruling says that the second level is `no_path` where the data reach
    it, so the building took `invalid`, in line with those words, since
    the fault comes with the data. The definition's half has yet to
    confirm it. Recommended: keep it.
29. **Does a level opened by a path from the top read its relative paths
    there (ruling 168)?** For `t: type({v: integer, j?: $.t, k?: ..t})`
    with `x: $.t`, the data `{"x":{"v":1,"j":{"v":2}}}` was `valid` in
    0.77.1 and is `no_path` at `$.x.j.k` in both engines. Recommended:
    keep it, since the path reads where that level stands.
30. **Does `maybe(..t)` stay as it was (ruling 168)?** For `t: type({v:
    integer, k?: maybe(..t)})` with `x: $.t`, the data
    `{"x":{"v":1,"k":{"v":2}}}` is `valid` in both engines, as in
    0.77.1: the second level is absent. Recommended: keep it.
31. **Does a choice drop the arm whose path is missing (ruling 168)?**
    For `t: type({v: integer, k?: null | ..t})` with `x: $.t`, the
    second level takes `null` alone. So
    `{"x":{"v":1,"k":{"v":2,"k":null}}}` is `valid`, and a map in that
    place is `invalid`, `scalar_kind` at `$.x.k.k`. 0.77.1 said
    `incomplete` for both. Recommended: keep it.
32. **Can a canon row hold a `super()` that its source doesn't write
    (ruling 169)?** This and the next three show on the branch
    `claude/happy-sagan-unfzdd-r169`. With `N: {k: 1, b?: $.N}`, the
    canon of `x: *{a: $.N} & {a: {k: 2}}` writes `x` as
    `{"a":{"b"?:super($.N),"k":2}}`. 0.77.1 wrote `super($.N)` there
    twice. The gate that canon writes no call its source lacks refuses a
    row for it, so no row holds the print. Recommended: list `super`
    beside a lone default in that gate,
    `TestCanonWritesNoCallTheSourceLacks` in Go, and add the rows.
33. **Does a default over a lifted value lift it again (ruling 169)?**
    With `%t = {k: 1, b?: %t}` and `y: *{a: %t} & {a: {k: 2}}`, the
    canon of `x: *$.y & {a: {k: 3}}` holds `super(super(%t))` in both
    engines. 0.77.1 wrote `{"a":{"k":3}}`. Recommended: keep it.
34. **Does a default that names its own place wait (ruling 169)?** For
    `x: *{k: 1, b?: $.x}`, the data `{"x":{"k":2,"b":{"k":3}}}` is
    `incomplete` in both engines, `mapval_no_gen` at `$.x.b`, as in
    0.77.1. The name is the place that holds the data, and unfolding it
    did not end. Recommended: keep it.
35. **What does a written `super()` give for a lifted recursion (ruling
    169)?** With the `%t` and the `y` of the second item before this
    one, `x: super($.y)` has the canon `{"a":{"b"?:any,"k":integer}}` in
    both engines, so the recursion is `any` there. 0.77.1 left the call
    as written. Recommended: leave it to later work on `super()`.
36. **Does a check wait when no value the field could still take would
    pass it (ruling 163)?** `r: {a: min(9), b: 9 | (1 & min(.a))}` with
    no data: every `a` from 9 up refuses the second arm of `b`. Both
    engines, the definition and 0.77.1 say `incomplete`, and `valid`
    under `--partial`. Built: the check waits, since only the kinds are
    compared before the field has a value. Recommended: keep it.
37. **What does each field hold where two checks wait on each other
    (ruling 163)?** The schema `r: {&: {a: *1 | integer, b: 9 |
    len(.a)}}` with the data `r: {k: {a: min(.b) | 2}}` is `incomplete`
    in both engines, `valid` under `--partial`, with `a` and `b` both
    waiting. 0.77.1 gave the same verdicts and settled `b` to 9. The
    definition's data holds plain values, so it reads no such document,
    and no generated row holds it. Built: a check waits until its field
    has a value, so neither field has one. Recommended: keep it. The
    same document written wholly in the schema is finding 301. Answered
    by #1329: its search calls the document `invalid`, `path_cycle` at
    `$.r.k.b`, in both engines and every mode, and the same written
    wholly in the schema an `error`, so neither field's value is in
    question.
38. **Does a size or a count wait over a number's kind (ruling 163)?**
    `n?: integer` with `t: len($.n)` and the data `{"t":[1]}` is `valid`
    in both engines, the definition and 0.77.1, as `len(integer)` is.
    Over `n?: any` all three say `incomplete`, where 0.77.1 said
    `invalid`, and over `n?: 1 | 2` the same, where 0.77.1 said `error`.
    `contains` and `nof` count alike. Built: a kind or a bound over
    numbers is a size already, and `any`, a trial and a choice with no
    default wait. Recommended: keep it.
39. **Is a count that no number can fill an error (ruling 163)?** `n?:
    string` with `t: contains(1, $.n)` and `{"t":[1]}` is `error` in
    all three and in 0.77.1, while `t: len($.n)` over the same field is
    `invalid`. Built: both as the engines had them. The building gives
    no other recommendation.
40. **Does a path to a check that waits say what kind it holds (ruling
    163)?** `lo: integer`, `p: string`, `a: min(.lo)` and `hi: integer &
    neq(.a, .p)` with no data is `incomplete` in all three and in
    0.77.1, `valid` under `--partial`, though `a` can only be a number
    and `p` a string. Built: the check waits. The building gives no
    other recommendation.
41. **Do a spread in one `match` and a member in another close a cycle
    (ruling 165)?** With `k: integer`, `j: integer` and `y: $.x.q.b`,
    `x: match($.k, 2, {&: {b: $.y}}, {}) & match($.j, 2, {q: {}}, {q:
    {b: 1}})` is `error` in all three, whatever the data. 0.77.1 said
    `valid` for `{"k":1,"j":1}`. Built: they do, at any depth, unless
    the two are different results of one choice, and one choice is the
    same subject with the same patterns (decision 158). So `match($.k,
    2, …) & match($.k, 2, …)` close a cycle across their first results
    and none across a first and a last. `match($.k, 2, …) & match($.k,
    3, …)` are two choices, and close one though no `k` is 2 and 3.
    Recommended: keep it, since members written out there do the same,
    in 0.77.1 too (rows `wc36` and `ra87` of `test/spec/def-path.tsv`).
42. **Which trials read a hidden member (ruling 162)?** The ruling is
    the engines' answer, and its example is `nof`. Built, in the
    definition alone: `nof`, `must`, `when` and a spread's template read
    a member that `hide()` or `type()` marks, while `contains`, `rest`,
    `len` and `unique` try the members the output holds. So `{a: 1, z:
    hide(2)} & len(1)` is `valid` and the same map with `contains(2)` is
    `invalid`. A hidden member with no value meets the trial too, so
    `nof(1, {a: 1, z: 2})` admits `{a: 1, z: hide(integer)}`. Data
    checked as written, under `--no-fill`, isn't held to such a trial,
    since it shows no hidden member. Both engines answered each so
    already, as 0.77.1 does. Recommended: keep it.
43. **What does a default's parent type lift for a member the default
    lacks (ruling 167)?** The ruling speaks of a member the default
    holds. Built, in the definition alone: a member the default lacks is
    read from the terms beside it, judged by the whole path, so `x: *{a:
    {m: number}, b: .a.n} & {a: {m: 5, n: 5}}` refuses `{"x": {"b":
    2.5}}` though `a` is the default's. Two lone defaults that meet read
    as one, so `x: *{a: number, b: .a} & *{a: 5}` refuses `{"x": {"a":
    6, "b": 2.5}}`. Both engines answered so already, as 0.77.1 does.
    Recommended: keep it.
44. **Does a default that is narrowed inside an arm, or beside a second
    default, keep its parent type (ruling 167)?** Here the definition
    parts from the engines on two documents where the two agreed
    before. Each row has `x` as written and the verdict of plain `vet`.

    | `x` | Data | The definition was | It is now | Both engines |
    |---|---|---|---|---|
    | `(*{a: number, b: .a} & {a: 5}) \| string` | `{"x": {"b": 2.5}}` | `invalid` | `valid` | `invalid` |
    | the same | `{"x": {"b": 6}}` | `valid` | `valid` | `invalid` |
    | `((*{a: number, b: .a}) & {a: 5}) \| {c: 1}` | `{"x": {"b": 2.5}}` | `valid` | `incomplete` | `valid` |
    | the same | `{"x": {"b": 6}}` | `incomplete` | `incomplete` | `valid` |
    | `*{a: number, b: .a} & *{c: 5} & {a: 5}` | `{"x": {"b": 2.5}}` | `invalid` | `valid` | `incomplete` |
    | the same | `{"x": {"b": 6}}` | `valid` | `valid` | `incomplete` |

    The parting is older than the ruling, as the rows with `"b": 6`
    show. The engines seem to give a default no parent type where a
    term meets it inside an arm, and the definition lifts it there as
    anywhere; the building didn't trace this in the engines' source.
    Where the definition agreed with the engines before, it did so by
    lifting the narrowed value, which the ruling ends. Built: ruling 167
    holds wherever a lone default stands, in an arm too. No stored row
    holds these documents, and none was added. Recommended: keep what
    is built, and a ruling on whether a default inside an arm keeps its
    parent type. If the engines' reading is the right one, the
    definition moves for `"b": 6` too.
45. **Does a trial whose condition is a bare path wait for the field's
    value (ruling 163)?** With `r: {a: string, b: string & nof(0, .a)}`,
    the data `{"r": {"b": "x"}}` are `invalid` in all three, as in
    0.77.1, and the same data with `"a": "y"` added are `valid`. `r:
    {a: integer, b: integer & when(.a, 5)}` with `{"r": {"b": 1}}` is
    `invalid` the same way. The condition reads a field with no value
    yet and is asked with the field's kind: `"x"` is a `string`, so
    `nof(0, …)` refuses it. Built: decision 164 lets a trial's
    condition wait by a check it holds, and a bare path holds none.
    Read plainly, the ruling says the check waits, which gives
    `incomplete`, and `valid` under `--partial`. Recommended: build
    that in all three, as a change of its own with item 20.
46. **Does the search of ruling 165 refuse past its bound?** Built: it
    does, as the two older bounds of clause 2 do, and finding 313 has
    the document. Recommended: keep it, since a bound that let a cycle
    through would leave the verdict to the data.
47. **Does a lone default that is itself the template take part in
    ruling 166?** `x: {&: *{k: 1}, p: {a: .k}}` with no data is `valid`
    in both engines and an `error` in the definition, before the ruling
    and after. The ruled forms work: a lone default beside the member,
    a template that is a choice, and one with a default among its
    arms. `x: hide({k: 1} | {k: 2}) & {a: .k}` is `valid` in both
    engines and an `error` in the definition too. Recommended: a later
    change that moves the definition on both.
48. **Does a recursive name for the choice take part in ruling 166?**
    `%c = {k: 1, n?: %c} | {k: 2, n?: %c}` with `x: %c & {a: .k}` and
    the data `{"x": {"k": 2, "a": 2}}` is `valid` in both engines and
    an `error` in the definition, which never opens a recursive name,
    as with ruling 161. Recommended: leave it.
49. **Is a check an error where the result its settled `match` takes
    reads the check's own place (ruling 163)?** `r: {a: integer &
    min(match(1, 1, .a, 2, 3))}` was `incomplete` in 0.77.1 for `{"r":
    {"a": 5}}`, and `valid` under `--partial`. It is an `error`,
    `path_cycle` at `$.r.a`, in all three now, whatever the data. Built
    so because a `match` the schema settles stands for the result it
    takes (ruling 142), and that result is the check's own field, the
    cycle that `a: integer & min(.a)` already was in 0.77.1. A result
    the `match` doesn't take isn't read: with the patterns `2` and `1`
    in the other order the same schema stays `valid`. Recommended:
    keep it.
50. **Is a copied arm of a choice an error where it reads the copy's
    own place (ruling 163)?** `r: {a: integer, b: 2 | min(.a)}` beside
    `s: {a: $.r.b}` is an `error`, `path_cycle` at `$.r.b`, in all
    three now, whatever the data. 0.77.1 said `valid` where the data
    settled the choice, and `incomplete` with none. Built so because a
    path's copy reads the arms of a choice where the copy stands
    (decision 104), so the arm `min(.a)` reads `$.s.a`, its own place,
    and a cycle in any arm of a choice is the schema's error (ruling
    139). The definition said so before this change. A check at the
    top of the place is read where the place stands, so `b: min(.a)`
    copied the same way stays `valid`. The choice copied under another
    name, `s: {c: $.r.b}`, stays `valid` in both engines where the data
    take the arm, `{"r": {"a": 1, "b": 5}}`, and is `invalid` in the
    definition there, which is finding 324. Recommended: keep it.
51. **How do `nof` and `when` read a path into the value under trial
    (decision 76)?** `x: {b: integer} & nof(1, {b: min($.x.b)})` with
    `{"x": {"b": 2}}` is `invalid` in both engines and an `error` in
    the definition, and `must({b: min($.x.b)}, "m")` in its place is
    `valid` in all three. Decision 76 has a path in `must`'s condition
    read the field under trial, and no text says so of `nof` and
    `when`. Finding 325 has the documents. Recommended: the reading of
    decision 76 for all three trials, since the reference has `must(c,
    m)` ask what `nof(1, c)` asks, as a change of its own in both
    engines and the definition.
52. **Does a member that a generator makes close a cycle in a result of
    a waiting `match` (ruling 165)?** With `k: integer` and `y:
    $.x.q.b`, in `x: match($.k, 2, pack({q: 1}, {}) & {&: {b: $.y}}, {q:
    {b: 1}})` the spread lands on the `q` that `pack` makes. Built: it
    does where the schema settles the generator's source, in the result
    or beside the `match`, so the document is an `error` in all three
    whatever the data. 0.77.1 said `incomplete` with no data, `valid`
    with `k` 1 and `invalid` with `k` 2. A source that only the data
    fill, `d: map` with `pack($.d, {})`, makes no member before they do
    and keeps its answers. The first build of the ruling read the other
    way, that a generated member closes none. Recommended: keep it,
    since the same two with no `match` around them, `x: pack({q: 1}, {})
    & {&: {b: $.y}}`, are an `error` in all three and in 0.77.1
    (decision 162; rows `wd165` to `wd167` and `we189` to `we224` of
    `test/spec/def-path.tsv`).
53. **What the last repairs of ruling 163 settled where nothing said.**
    A check that waits inside `close()`, `open()` or `deprecate()`
    answers as the bare check: `r: {a: integer, b: close(8 | min(.a))}`
    beside `s: {c: $.r.b}` with `{"r": {"b": 5}, "s": {"c": 5}}` is
    `incomplete`, where 0.77.1 said `invalid`. The definition says
    `invalid` of it, and of the bare `8 | min(.a)`, until finding 337 is
    mended. `pref()` over a value joined with a check isn't made while
    the check waits, which is finding 347. `ident()` over a check that
    waits is an `error`, `ident_place`, as in 0.77.1. And the site of a
    check under `pref()` in a closed map names the check, `min(.b)`,
    where it named `pref(min(.b))`, in the row
    `vet-check-findings-in-a-closed-default`. Recommended: keep all
    four.

### Put on 2026-12-23, ruled on 2026-12-25

Found or settled building rulings 144 and 147 to 149, and put to the
maintainer on 2026-12-23, each with a recommendation. The maintainer
took every recommendation on 2026-12-25: rulings 151 to 164 of the
plan, in the order of this list, and the five issues after them as 165
to 169.

Seventeen follow, the last seven found after the first ten were put. 14
and 16 turned out to be decided already, the sixth stands with the
tenth as ruling 159, and each of the others names its ruling:

1. **TypeScript's extra include searches** (findings 99, 100 and 131).
   Go's answer, that an include reads only the file its path names,
   is recommended; the other choices add the searches to Go, or record
   them in `DIVERGENCE.md`. Ruled so: ruling 151.
2. **Every refusal where nothing generates.** Ruling 147 refuses an
   elided value in a value never generated; other refusals there still
   pass in both engines: `t: {&: {a: 50%}}` gives `{"t":{}}` and
   `a: *1 | 50%` gives `{"a":1}`. Recommended: refuse every parse
   refusal there. The walk is in place; only the code it tests for, in
   `elidedIn` of `ts/src/walk.ts` and `go/walk.go`, widens, keeping a
   written `nil` out. Ruled so: ruling 152.
3. **A trial whose argument is a refused value.** Built at parse,
   `nof` and `when` take it as a schema that admits nothing, so
   `a: 1 & nof(0, [1, &:])` is now `elided_value` at `$.a`; while
   the trial is pending, the same argument is `invalid-arg` there,
   as it is for `neq` and `must`. Recommended: `invalid-arg` at the
   trial in both cases. Ruled so: ruling 153.
4. **A refused value inside a `gen()` custom expression** answers
   `gen_custom` with the cause `literal_nil`, its own code and place
   lost, since the expression is held as text; an elision under
   `type()` there is accepted. Recommended: read the expression's
   parsed value for refusals before it becomes text, in both ports.
   Ruled so: ruling 154.
5. **Which path `vet` reports under an anchor** (finding 103).
   Recommended: TypeScript's `$.a.t.x`, the place in the document that
   the anchor makes of the data. Ruled so: ruling 155.
6. **A refused call named as written.** Built as recommended, since a
   `vet` report names the call too and has to read the same in both
   engines: `m: {a: 1}` with `K: upper(join(["a", $.m]))` names
   `upper(join(["a",$.m]))` in both, where one named the argument as far
   as evaluation drove it, `{"a":1}`. The maintainer's to change.
7. **One spelling for two joined trailing comments.** The formatter's
   repeat path writes `# inner  # outer` with two spaces, and its chain
   and merge paths with one. Recommended: two spaces everywhere, the
   rows moving with it. Ruled so: ruling 156.
8. **A package file that fails to evaluate** (finding 125).
   Recommended: the import is refused, rather than resolved as if the
   file declared nothing. Ruled so: ruling 157.
9. **An operator's repeated refusal** (finding 109). Recommended:
   fixed under ruling 147, as its first frame defect was.
   Ruled so: ruling 158.
10. **The choices settled in the building**, below. Recommended: keep
    them all, as ruling 146 kept the last batch's. Ruled so: ruling 159.
11. **Which lockfile answers for a package in a closure** (finding 141).
    The language reference says the
    vendor tree is flat and holds each package once, at the highest of
    the minima asked for; the walk asks the nearest lockfile first, so a
    package in the store answers by its own. The choices: the importing
    project's lockfile answers for the whole closure, as the reference
    says, or each package keeps the versions its own lockfile pins.
    Recommended: the importing project's. Ruled so: ruling 160.
12. **A bare `close()` in a name's body** (finding 180). The engines
    seal the name's own value, so `%Y = close() & {b: 1}` refuses a use
    `%Y & {c: 1}`; the definition reads the call where the name is used,
    beside `{c: 1}`. Recommended: the definition's reading, since a name
    stands for what it is written as. Ruled so: ruling 161.
13. **What a check reads of a hidden member** (finding 182). For the
    engines `nof(1, {a: 1, z: 2})` sees the `z` that `hide(2)` marks,
    and for the definition it does not. Recommended: the engines'
    answer, since `match` reads hidden members too, and the definition
    moves. Ruled so: ruling 162.
14. **Whether a path to a member of a type is a closed instance**
    (finding 179). Decided: it is, the engines' answer, by decision 67
    of `sketch/DEFINITION.0.md`, under which the seal holds for an
    instance taken outside the block. The definition is still to move:
    for `type: type({A: {k: "x" | "y"}})` with
    `v: $.type.A & {k: "y", n: 2}`, which #770 lists as `closed`, it
    writes `v` with its `n`.
15. **Whether `vet` lets a check wait for the data.** As a schema,
    `r: {lo: integer, hi: integer & min(.lo)}` is an `error` whatever
    the data gives, in the definition and both engines, and so in a
    type's or a name's body, while `hi: min(.lo)` alone is judged with
    the data. Evaluation lets it wait in such a body since #1270, and
    `vet` a `must()` beside the map, `{…} & must({hi: min(.lo)}, "m")`
    (#1312). Recommended: `vet` lets it wait too, in all three, after
    0.77.0. Ruled so: ruling 163.
16. **A conflict in a body that nothing reads** (finding 202).
    Decided: refused. Decision 17 says so of a name's body, and the
    definition's verdict is `error` for one in a hidden value and in a
    type too, as `vet` answers in both engines. Only what the definition
    writes for such a document (`outputW` in `spec/Aontu/Writing.lean`)
    doesn't ask the verdict first.
17. **Whether a copy opens a template that the `close()` around it
    closed** (finding 254). Recommended: it does, so that
    `copy(close(v))` is `copy(v)` for any `v`, wherever the copy is
    written. The reference page calls a copy open, and only a seal
    written in the template is the template's own. Both engines and the
    definition would move. Ruled so: ruling 164.

The choices settled in the building:

- **Ruling 144**: `format()` of the three encodings reads
  directly too, since the definition holds it to the texts the scalar
  call reads; and a long invalid text is refused with what is wrong
  with it, `character 400001, %x21, is not admitted.`, where it was
  refused with the step bound.
- **Findings 60 and 85**: the generator rewrites only what lies
  between its markers, and refuses a Go marker with no reason and a
  tree where `divergent.tsv` or `signature.tsv` holds a case. Rule 5
  of `sketch/capability-review/progress.md`, which kept the suite's
  counts there "and nowhere else", is narrowed to counts kept by
  hand; the comment in `build.yml` that lists what `make build-ts`
  writes names the page; and the page's table of TypeScript's guarded
  sites stays by hand for now.
- **Findings 89 and 90**: one anchored ASCII pattern reads a
  name, since a trim by regular expression was quadratic in V8 on a
  package file; Go's `ExtName` is exported, so that its command line
  reads a flag the same way; a package file's refused lists reuse the
  comparison's message, "the package file inside P V disagrees with
  the manifest"; and the fixtures write the characters as escapes.
- **Findings 94 and 95**: the notice compares against the empty
  figure only for one document; below a folder not on disk an include
  is found where its path points and no package is looked up, as in
  Go; and a `base` naming a file, a `path` naming a folder and
  TypeScript's server with a file at the folder's path move to Go's
  answers.
- **Ruling 147's tightenings**: a spread among a call's
  arguments is `invalid-arg`, decided before the arguments are counted,
  for every built-in; `%u = {a: 50%}` with `%t = %u`, neither used, is
  refused at `$.%t.a`, `vet`'s answer; and with both kinds in a
  document, `vet`'s `nilWithin` finding comes first, then the least
  elided path.
- **Ruling 147's frames and messages**: `a: (1, &: $.nope)` is
  refused at `$.a.&`, Go's answer and that of the same list in
  brackets; a ranged refusal over a value that is no text still names
  the argument; nested spreads take TypeScript's paths, `$.b.x.&.y` and
  `$.b.&.&.y`, and a map or a list that a template holds, refused for
  its own elided spread, stands under the `&` too, `$.t.&.x` for
  `t: {&: {x: [&:]}, b: {}}`, where both engines said `$.t.x`; `vet` drops only a copy of a raised elision; every parse
  refusal before evaluation is sited where its frame points,
  `include_operand` with them; a refusal that is its own primary names
  no value in the servers; and TypeScript's data-file values carry
  their file, which moves the excerpt and `vet`'s data-file findings to
  Go's answers.
- **Ruling 147's formatter**: at the top level a map that is an
  element of a list keeps its braces; a top-level spread keeps the
  author's comma only after the first element; a comment between an
  open value and its comma stays, the comma alone on the next line; in
  a call the comma hugs an open value, `(1 &, 2)`; `s: %m = 1` is no
  longer merged with a neighbouring `s:`; the iterative canon is
  TypeScript's alone and needs no `DIVERGENCE.md` entry; and the
  remaining quadratic cost of a long `&` chain stays.
- **Ruling 148**: a document with no package file between it
  and the root is a project of its own, as without a root; a lockfile
  or vendor folder at the root is read; both servers already confine
  to the workspace root and need no change; a denial names the refused
  file; and existence is checked before the real path, so a dangling
  link is as if absent.
- **Ruling 149**: step 19 skips only an extension that
  `bytes_ext` lists and the allowlist does not already name, so `md`
  listed as bytes is still checked as text; step 18 still reads a bytes
  file; no vector, since a vector holds no file's content; and the
  client text states the reading as steps with the exact whitespace
  set, links the engine's archive allowlist, and says that
  `@aontu/mod` itself reads no archive.

### Settled in the building

Each was settled conservatively in the building, is stated in the
plan's progress note of its task, and is the maintainer's to change.

- **Long chains:** a field that reads one written below it waits for that
  value, through a call, an operation or a check as through a plain path,
  so nine such links fit the budget of passes, and ten are
  `budget_passes`. The other choice was to read the field before its
  value was made, as 0.76.3 did, and then a copy or a default could keep
  what was read too early.
- **A written `nil`:** a map or a list that holds one at a member it must
  have matches no pattern of `match` and no condition of `filter`, where
  0.76.3 matched the rest of the value or refused the document.
- **`at`:** `maybe(at(upper($.gone), a))` is `no_path` in both engines,
  a failing call not being missing data; `$."%a"` at the root stays
  `alias_in_path` in both, since that is how the engines spell the
  alias itself, and the address grammar of `path()` and `reaches` has
  no quoting.
- **`range`:** a negative count is `func_arg`; the budget counts once
  for each place and count, so `x: range(3) & range(3)` counts three;
  no start and no step; a lossy literal as the count is `func_arg`;
  Go's `vet` now reads every budget of a trust profile.
- **The error frame:** a staged call's frame renders its arguments as
  written, in both engines, the generators' frames in Go included.
- **`pack`'s key:** absence from `maybe` in `k` refuses the call rather
  than leaving the member out; `key(0)` in `t` reads the new key, not
  the member's; three arguments were `func_arity` and are now read.
- **The definition:** complete for this session's built-ins (#1160, by
  ruling 86): `index`, `outer`, the replace value's `key()` and decision
  111's named table, every generated row answered by both engines. Two
  `Fn` constructors pushed Lean's fixed heartbeat limit, so `callTerm`
  and `resolveD` now match the function first (`resolveCall`,
  `callRest`), with no `sorry`. The twenty gaps other sessions recorded
  in `spec/README.md` stay recorded. Findings 14 and 15 below are the
  engine work it found.
- **`index`:** a level is a position when its key is a plain number and
  the value there is not a map, so `pack(["0", "1"], {i: index()}, _)`
  answers 0 and 1 while the map is still made, with no row; a level past
  the top is refused where `key` answers `""`; an `up` given by a
  reference is `key_level`; in a `filter` condition `index` reads the
  position in the result, as `key()` does; a new code,
  `index_not_position`, for a map level.
- **`outer`:** the count is read only as written; a count past the
  generators is `hole_unbound`; `pack`'s key and `emit`'s table count as
  levels; the count restarts in a spread's template and a name's body;
  in a generator's data argument it counts from the generator that binds
  `_` there.
- **Printing:** a reference prints bare only a segment of letters,
  digits and `_` not starting with a digit, or a numeral of up to 15
  digits, that is not `_`, `true`, `false`, `null` or `nil`; every other
  segment prints as a JSON string (ruling 94), so a written `$.a-b` or
  `$.1a` prints quoted; an error headline's key path stays bare (ruling
  95).
- **`aontu:num`:** PascalCase members; the names up to 32 bits are
  `integer` alone, so they refuse a `0d` value; `Float32` bounds the
  magnitude only; `name-a-reusable-constraint.md` keeps its hand-written
  block beside the pointer.
- **The formats:** the three grammars refuse stray low bits, as `decode`
  does; the names are not JSON Schema formats, so import is unchanged
  and export writes `x-aontu-format`.
- **The data operand:** `.json` and `.jsonld` stay aontu source, since
  the strict JSON reader rounds a whole number no double holds and
  ignores `--exact-numbers`; `fmt` and the bare command's `--canon`
  refuse a data file as `operand_data` (ruling 70), where `model get -c`
  still prints its canonical form and a generator whose marker lines
  carry aontu is still formatted; a value read from a data operand
  carries no positions.
- **The language server:** references' writes are the `model why`
  sites; rename refuses a path a reference copies; a new name beyond
  ASCII is quoted; code actions run `trim --check` per request; the
  include root stays the workspace root, and a document under a virtual
  file set resolves a relative include from the working directory.
- **The guides:** a seventh how-to group, for readers coming from
  another language; the comprehension guide describes the silent `[]`
  of finding 6 and advises `match`.
- **The root of a file:** a file included at the top keeps the
  absolute reading, so `$` and `$$` are one there; a `$` in a file
  included below the top names the file's root where the file landed,
  and a copy out of the landed file keeps that anchor, only a template
  member being a fresh insertion; a file that is only `$.x` under a key
  is an unresolved reference where it was `no_path`; a `why` row names
  a fixture since ruling 113.
- **The global address:** a relative capture in an included file,
  `path(.a)`, keeps its spelling; a literal text address, `path("$.a")`,
  is the capture it spells and generates the global address, while a
  computed string reads from the global root, carrying no file; the
  lint of ruling 34 lives in `vet` as the `compat` warning
  `file_root_path`, over the schema and the data, not in `fmt --lint`
  nor in the language servers; canon prints a filed reference as `$`,
  so a template residue in canon reads back as the entry document's
  root; and `model why` rows name a filed path since ruling 113, both
  runners writing the fixtures directory as `__FIXTURES__`, in rows
  `why-filed-*` of `test/spec/why.tsv`.
- **The definition's reading of part 8:** decision 131 reads a load whole
  wherever it lands and a name whose bodies read `$` as its bodies at
  each use; decision 132 makes a captured `$` address global where the
  file lands. The three readings that differed from the engines' are
  ruled. A `$` body in a file used as a spread's template is read at
  each member, the definition's reading, and the engines move to it
  (ruling 107), with rows wf87 to wf116 of `test/spec/def-path.tsv`,
  which both engines answer. An unused body whose `$` names nothing is
  an error, as the engines have it, and the definition moves: it reads
  each body once where its file lands (ruling 108, decision 135), with
  rows wf66 to wf86; where the file is only a template, a spread's or a
  generator's, an unused body is read at each member instead, as a used
  body is (ruling 116, decision 136), with rows wf117 to wf152, which
  both engines answer. A name a destructure takes reads the root of the
  file that takes it (ruling 109), as
  decision 131 chose. Canon keeps printing a filed reference as `$`
  (ruling 110). The splice host `s: { %A = 5, @"./f.aontu" }`, a `$..a`
  address and the global address forms `path($$.a)` and `path("$.a")`,
  for which the definition's address gains a global flag, wait for a
  later phase (ruling 111).
- **A file whole where it lands:** names are a landing's, not only a
  file's, so one file at two keys gives two sets of names and two
  bodies; one declaration at the root serves every member of a spread's
  template, and a `$` path in such a body is read at each member, the
  member being the file's root, by ruling 107 in both engines (the
  declaration, at no member, waits and is not refused); a map that
  splices a file is the file's landing and only the file's names land
  there, so a declaration the includer writes beside
  the splice, `s: { %A = 5, @"./f.aontu" }`, is refused
  `alias_not_toplevel` in both engines, as the review of the tenth pull
  request asked, and two files spliced into one map both land their
  names; and a root list, having no root for a file's names, refuses
  a file that declares one or takes one by a head, `[@"./one.aontu"]`
  and `[@"./c.aontu"]`, `alias_not_toplevel` in both engines at the
  entry document's list element (ruling 106).
- **The rulings after part 8, as built:** a template member that lacks
  the key a body reads is `no_path` at the member's own field, framed
  at the `$` path in the file; the hoisted declaration, which stands at
  no member, waits and is never reported, a template with no members
  answering `{}`; that a path stands at no member is read from its
  place's first segment being a name a landing hoisted, spelled with
  the landed separator, a structural signal rather than a mark, a `%`
  prefix or an `&` segment, so a quoted `"%t"` key and a literal `"&"`
  key stay keys; a destructure as a list element is refused at
  `$.a.0.%uint8`, the first name it takes, framed at the head, where
  TypeScript once said `$.a.0.{%uint8}.%uint8`, and the wildcard head
  at `$.a.0.%`, its own spelling, where TypeScript threw; a file under a map in
  a root list is refused at that map's element, `$.1.a.%A`; Go's order
  of a map's names, its own after a splice's, was a structural
  divergence ruling 106 surfaced, and is fixed rather than recorded; an
  unused body in a file used only as a spread's or a generator's
  template is read at each member, as a use would read it, so a member
  lacking the key is `no_path` at the declaration's name below the
  member, `$.t.m.%U`, framed at the `$` path in the file (`t: {&:
  @"./u.aontu"}` with `u.aontu` holding `%U = $.zz` and `k: 1` needs
  `zz` in every member), a template with no members raising nothing, in
  both engines and the definition (ruling 116, decision 136); and
  `model why` prints a captured address once, `path($.a)`, in both
  engines, the call's canon being the address it captured (ruling 117,
  finding 21).
- **Rulings 114 to 117, as built:** the error for a template member
  that lacks the key an unused body reads names the member and the
  declaration, `$.t.n.%U`, and `$.x.0.%U` under `each`, framed at the
  `$` path in the file, where a keyed landing and the entry document
  keep `$.%U`, and the report adds the declaration's own site as where
  the value arrived through the name; `each` replaces its element with
  the template's instance, so `each([{zz: 1}], @"./u.aontu")` lands the
  file at `{k: 1}` and is `no_path`, while the per-element meet
  `each(d, _ & @"./u.aontu")` reads the body at each element, in both
  engines and the definition; only a body nothing in the landed file
  uses is checked at each member, a used body keeping ruling 107's
  error at the member's field, and a name only another unused name
  uses is checked through its user; in the definition's verdict rows a
  template member the schema writes that lacks the key is an error and
  a member only the data supplies is invalid, as a used body answers at
  a data-only member (rows wf135 to wf137); ruling 117 is fixed in the
  `path()` call's canon, the address it captured, not in the `model
  why` report, the value, canon mode and the hash having been right
  already; and the definition's reader, an optional member under a name
  nothing writes, is not probed against a template file that is itself
  closed, which no row covers.
- **The emit table:** a declaration body written as a map or a list
  that an `emit` takes by name is left as written and read as the
  `emit(_, t)` form's is, while a body that is a meet or a reference is
  still unified at its own place first; a copy of the name, `y: %T`,
  reads at `y`; and an unused map-written declaration with a node path
  is still `no_path` at its own place.
- **#474 and #756, as built:** a path value that holds a string
  constraint has no text until it generates, as the definition's meet
  has none, so `+` and `join` wait on it and an `emit` replacement
  refuses it `replace_value` even where the constraint admits the
  address: `(path($.a) & len(3)) + "/n"`, `"$.a/n"` in both ports
  before, is `incomplete`. The alternative is to read such a value as
  its address where the constraint admits it, `Val.plusOperand` in the
  definition, and move both ports back. The definition's `join` waits
  on an address in its bag, reading a member's text only once it is a
  literal, so it reads #756's documents as `incomplete` where both
  ports answer the text, a gap recorded in `spec/README.md` that
  `joinOf` reading its members through `Val.plusOperand`, as its `+`
  reads them, would close. Finding 22 is the one divergence the work
  surfaced.
- **LV1, as built:** both codes are of class `parse`, `version_newer`
  as `include_denied` is, since nothing in the file evaluates; each
  `%aontu` is read as the parse meets it, by one route in both ports,
  and refused at its place, so a newer version wins over a syntax error
  later in the file; `%aontu.version` is `alias_in_path`, as any path
  into a declaration is, while `%aontu` alone reads the map; a `%aontu`
  below the top level is still read, so a newer one is `version_newer`
  before it is `alias_not_toplevel`; a `%aontu` a destructure's head or
  an `export` takes is not checked, the included file's own declaration
  being; a missing `version`, or a body that is not a map written in
  the file, is `version_form` at the name; the version is a string
  literal in any quotes, escapes read, with no leading zero or blank;
  two declarations of one version are one, and of two versions
  `scalar_value`; rows spell the boundary with `"99.0"`, `"0.1000"` and
  the runners' placeholders `__LANG__` and `__LANG_NEXT__`, so none
  depends on the engine's own version; and `fmt` writes
  `%aontu = version: "0.76"`, its layout for any map of one field,
  which reads the same, where keeping the braces is open. Go reads
  the declaration in its raw parse maps as well as in values, now
  registered as a structural divergence; finding 23 is the
  language servers' older difference the work surfaced.
- **The review fixes on #1217, as built:** a path value's held
  constraint crosses to JSON Schema beside its `const`, read as a
  string, so `len` is `minLength` and `maxLength` and `re` is
  `pattern`, and a string bound or `format` is a loss; a refused
  address exports a schema no string satisfies, with the verdict `ok`
  rather than `lossy`, since the schema says exactly what generates. A
  trial's branch exports `len` as `minItems` and `maxItems` with a
  loss, as `string & must(len(5), "m")` already does, and a held
  `rest` writes a container keyword that has no effect on a string, as
  `string & rest(...)` already does; reading a branch's domain, and
  writing nothing for a `rest` beside a scalar, would end both.
- **Ruling 124, as built:** whether an operand of `+` is grouped is
  read from its written canon, `&` or `|` outside brackets and strings,
  and not from its kind, since many single values canon as a meet
  (`string&empty()`, a held path value); a sum on the right is grouped
  and one on the left is not, since `+` chains left to right and is not
  associative, `1 + (2 + "a")` being `"12a"` and `1 + 2 + "a"` `"3a"`;
  and the sign of a number's exponent, `1e+21`, is not a `+`. Three
  stored rows move: `disjunct-operand-unresolved-canon` and
  `pref-disjunct-operand-unresolved-canon` of
  `test/spec/number-tower.tsv`, and `canon-spell-plus-waits` of
  `test/spec/path.tsv`. The playground bundle under `web/` is not
  rebuilt, as finding 19 has it.
- **Ruling 125, as built:** a held link is framed at the address it
  holds, the `path()` the document writes, which is where both engines
  already framed a link written in place; a refused document's one
  diagnostic carries the first line of the CLI's text, as a finding of
  `vet` does, and not the whole; a refusal inside an included file
  stands at the `@` of the outermost include the diagnosed document
  writes; a refusal with no place in any file (`include_denied`,
  `include_extension`, a module's) stands at 0:0, where the CLI prints
  no frame either, siting it at the `@` changing both CLIs' frames; and
  no shared row holds the diagnostics, since Go's spec runner can't
  reach its language server, so twin tests in both ports do.
- **ST1 and ST3, as built:** one registry of scalar types in each
  engine, an entry each of name, grammar, canon and order
  (`ts/src/scalartype.ts`, `go/scalartype.go`), which the call, the
  kind, the signature gate, generation, the constraints and `sort`,
  `least` and `greatest` read; text the grammar refuses is the new
  code `scalar_text`, class `parse`; two values are equal by their whole
  text, so the build counts, while the bounds and the orderings read
  precedence and ignore it; of two bounds of equal precedence canon
  keeps the least text by code point, and `sort`, `least` and
  `greatest` keep the first written; `semver(semver(x))` is the value,
  as `path(path(x))` is; the string constraints refuse a `semver`
  value, where they read a path value's spelling; `+` and `join` read
  its text, as they read a path's; JSON Schema writes the kind as a
  string with a recorded loss, and `format("semver")` as
  `x-aontu-format`; the lattice view leaves a `semver` value unplaced,
  and placing it would move about 22 view rows and the figure; and no
  engine writes YAML or TOML but through a template's `replace`, so
  rows pin those bodies. The definition proves the order a total
  preorder and a bound's admission monotone in it, nothing more, since
  two versions apart only in their build are level; it holds both of
  two level bounds where the engines keep one text, a choice of
  printing its rows can't see; and its rows hold a refusal's class, the
  engines' `test/spec/semver.tsv` the codes. `make publish` now runs
  with `main` already at the version it names. The playground bundle
  under `web/` is not rebuilt.
- **Rulings 126 and 128, as built:** a default a meet has narrowed
  keeps its `&` ungrouped and passes the narrowing down a chain of
  ranks; a meet gives a rider to a copy of the term it lands on and
  judges its progress by the terms it passed; a spread template such
  as `[&: (re("a")&string)&re("b")]` keeps the nesting it parsed in
  both engines, so it is no divergence, and flattening templates too
  would want a ruling of its own; TypeScript's `nodeCmp` reads any
  scalar that holds text as a node's `cmp`, where Go reads only a
  string, which no value told apart before `uri` and `email`, so ST4's
  builder checks it; and the family of ruling 128 is named `Typed` and
  chosen from the registry, so its refusal reads `type: typed` with
  `options: {"custom"?:any}`, where the hint could name the type
  itself. The playground bundle under `web/` still carries the old
  copy of `aontu:gen`.
- **LV3 to LV5, as built:** the declaration `aontu upgrade` inserts
  goes on a line of its own after the comment block that opens a file
  when a blank line or the file's end closes the block, at the top
  otherwise, since a comment that runs into an entry belongs to it,
  and as the first entry of a file that is one map in braces, so a
  file `aontu fmt --check` passes still passes, unless a longer
  version carries a map written on one line past 80 columns, which the
  help and the reference say and no row can hold, since the runners
  require an upgrade row to keep a file `fmt`-clean; several
  declarations, a nested one among them, are all restated; the verb
  refuses `--trust`, `--var` and `--format` as unknown options, takes
  `.aontu` files and standard input only, and exits as `fmt` does, the
  other files given still processed; `version_place` carries no site;
  the transcripts in the docs show `0.77`, so LV4's page lists updating
  them with the change that moves `VERSION`; `aontu help tasks` has no
  entry for the verb, as it has none for `fmt`; AGENTS.md stands at its
  cap of 1200 words, the row for the new page reading "semantic
  changes"; and LV4's page counts an engine fixed to match the
  definition as a defect fix, not a change of meaning, `VERSION`
  moving with the first change that gives a minor release a meaning,
  as ruling 130 confirms. Go's `aontu fmt`
  now refuses a document nested past twice the depth budget at the
  parse, as `max_depth`, as TypeScript does.
- **ST2, as built:** the letters of a date, a time and a datetime are
  read in either case and written upper case, `T` alone separating the
  date from the time, since RFC 3339's space is not in its grammar; a
  datetime is its instant in UTC, by ruling 131, so an instant whose
  date in UTC leaves the years 0000 to 9999 is `scalar_text`, though
  `format("date-time")` admits the string; a time is normalised to UTC
  with a wrap at midnight, `time("00:30:00+01:00")` being `23:30:00Z`;
  every digit of a fraction is kept but its trailing zeros, and
  fractions order by value; `23:59:60` is kept where the grammar holds
  it, with no table of announced leap seconds, and a duration ignores
  it; a duration is XML Schema 1.1's months and seconds, by ruling 132,
  so `P1D` is `PT24H`, and its spelling runs each part from its first
  nonzero unit to its last; durations are ordered pointwise from the
  start of every month, by ruling 133, so `P1M` stands above `P28D` and
  below `P31D` and is unordered with `P29D` and `P30D`, where XML
  Schema's four fixed starts would leave `P28D` and `P1M` unordered, and
  the total order that extends it is the mean length; a bound admits
  only what the order places inside it, a meet keeps every unplaced
  bound on a side, an unplaced lower and upper pair is empty, and
  `sort`, `least` and `greatest` refuse a pair the order can't place;
  `above(date d) & below(date d+1)` stays a residual, sound but not
  complete, since a time has no successor; the four kinds meet neither
  each other nor a string; `format()` keeps JSON Schema's names, with no
  `format("datetime")`; the JSON Schema export writes a kind as a string
  of its format, a value as `const`, and drops a bound with a loss; a
  bare `format(date)` is the kind and so `invalid-arg`, which ST6
  settles; and the hint of `sort_domain` names a scalar type's own
  order, having been stale since ST1. The playground bundle under `web/`
  is not rebuilt.
- **Ruling 127, as built:** TypeScript was right for the literal's
  diagnostic, the template's `path()` and `vet`, and Go moves; Go was
  right for the template met in place, `sort` and `pick` of a path and
  the emptiness of `min("a") & unique("k")`, and TypeScript moves, as
  the reference and the definition say; a refused alias segment is
  framed at the reference's start, the site a `no_path` takes, in every
  spelling; a value nested more than 1000 levels below the root is
  `max_depth` before evaluation, framed at the first such value in key
  order, a chain of one operator counting one level, while evaluation
  past the budget still reports `unify_cycle`, and a language server
  places such a value inside an include at the include's `@`; an
  elided value is framed at the token after its colon, or at the end,
  and so are an elided spread, alias key and alias declaration; an
  elision inside a loaded document is framed in that document, a
  loaded file's elided key outranking the including map's own, the
  first of two loads standing, and a map's own elided spread outranking
  a loaded one, as TypeScript's framing by file answers; and a list's
  elided element, `[1,,2]`, is still framed at the `[` in both, which
  the ruling did not ask to move.
- **ST4 and ST6, as built:** a uuid only hyphenated, in lower case; a
  leading zero in an ipv4 refused; an ipv6 written as Go's `net/netip`
  writes it, the dotted quad kept for an IPv4-mapped address alone; a
  uri absolute, a relative reference being `scalar_text`; an email's
  local part as written, a quoted one read as its value, and its
  address literals written as the ipv4 and ipv6 types write them; the
  five kinds meeting none other; JSON Schema's format names kept, the
  export writing a string with its `format` and a loss; a bare word that
  is no kind still a name; `name_kind` of class parse, its site the
  bare word, its hint saying to quote the name; the article in a hint
  following the type's name ("an ipv4"). Rows moved to `name_kind`:
  `format-bare-word-is-the-kind` of `date.tsv`, `time.tsv` and
  `duration.tsv`, `pick-key-kind` of `agg.tsv` and `at-key-kind` of
  `at.tsv`. The reference's `join` example quotes `"email"`, since the
  bare word is now the kind.
- **ST5, as built:** a name outside the three encodings is
  `encode_name`, checked before the text; `bytes(v, name)` of a value
  answers the value; `decode` refuses a value as `func_arg`, and
  `encode` takes one; `len(5) & bytes("aGVsbG8=")` is the value and
  `bytes & len(3)` the kind of three-byte values; `re`, `format`, a
  string bound, `empty()` and `unique()` refuse a value; the export
  drops a `len` with a loss, since `minLength` counts characters;
  `bytes("")` is the empty value, which the kind admits; the call reads
  its text under the format reader's step bound of 1,000,000 steps, so
  at most 157,893 bytes from base64; and the hints of `encode_name` and
  `decode_malformed` name `bytes()`.
- **ST2's definition, as built:** the definition answers every one of
  the 920 rows as both engines do. It keeps every bound of a meet where
  the engines keep only those no placed bound is tighter than, which
  moves a canonical form and no verdict; `format("date-time")` admits
  `0000-01-01T00:30:00+01:00` by its grammar where `datetime()` refuses
  it by ruling 131's range, and all three sides agree; and `ScalarType.le_total`
  of decision 137 is `ScalarType.order_total`.
- **Ruling 134, as built:** the range is the `@` of the open document's
  include, one character; the message's prefix names the file as an
  include in the document's folder would write it, with `../` outside
  that folder and the full name where there is no path from it or no
  folder, then its line from 1 and its column from 1 in UTF-16 units; a
  file loaded more than once stands at the value's own load, else at
  the first load of its file in source order; a refusal in the open
  document stays where it is; and deprecations, hovers and the cursor
  features are unchanged. A data file's value, which keeps no line or
  column, and a refusal with no place in its file, such as a denied
  include, name no place. Go keeps an included file's text to turn an
  offset into a row and column, which `DIVERGENCE.md` records.
- **Ruling 139, as built:** a key elided in one statement is refused
  whatever another gives it, framed in the document that elides; a
  quoted `"%t"` is a key beside a declaration `%t =`, both kept, and a
  use of an elided declaration is refused where its value was due; a
  list with several elided spreads is framed at the first; and a
  declaration's value as a list element takes the element's path, so
  `key()` in it answers the list's key, as `a: [key()]` does.
- **BT3, as built:** the declaration's fields are `pkg.text_ext` and
  `pkg.bytes_ext`, restated in the manifest when not empty. A
  declaration governs the includes written in files under the
  directory of the nearest `pkg.aontu`, of files under it too, so an
  author's own `aontu main.aontu` honours it with no flag. The flags
  widen only the entry's own package, or no package, adding what the
  declaration does not name. A declared `js`, `aon` or table extension
  widens nothing and is not refused. `package_ext`, class parse, is
  raised only when an include needs the lists. A bytes include is read
  whole, past the call's step bound, so its canon may not read back
  (finding 59). The library takes `textExt` and `bytesExt` naming one
  extension as text, where the CLI refuses the pair.
- **The definition of ST4 to ST6, as built:** `format(k)` and
  `unique(k)` keep their name inside the term, so a kind there stays
  the engines' to refuse; an empty range of addresses stands, as both
  engines keep it; and the oracle doubles a backslash in an expected
  JSON cell, which row ig3 needed (finding 61).
- **Rulings 141 and 143, as built, kept by ruling 146:** a refusal of
  bare punctuation in a list without brackets stands at the element's
  own index, `foo = 1` at `$.1`, Go's reading, where an earlier ruling
  took TypeScript's `$.0`, which came from pathing each element one
  index early; the map a keyless include merges into is framed at its
  own site; an elided value nested in a declaration is refused at its
  own path below it, `%t = {a:}` at `$.%t.a`; only the declaration
  that wrote an elided value is refused for it; a used elided
  declaration is one refusal, at the declaration; a declaration
  prefix elsewhere, as in `x: {a?: %v =}`, is refused where an
  ordinary elision there would be; `vet` reports it where evaluation
  does; and a file loaded twice refuses once for each load.
- **Ruling 142, as built:** Go stamps the file on the values its walk
  skips, `export_arg` takes its file from the declaration, and Go's
  alias refusal takes the map's source text as TypeScript's does, so
  its `vet` site reads `{` of length 1, in the entry document too. The
  fixture of a nested alias keeps a second key, since the formatter
  refused a map whose only entry is a declaration (finding 83).
- **The coverage gate, as built:** the formatter's depth check is
  reached by parentheses in both engines and stays (finding 86). Go
  code that only the tests of `go/lsp` and `go/cmd/aontu` reached is
  covered by tests in Go's own package, since coverage counts per
  package, and an arm of `scopeAliasKeys` that no parse reaches is
  gone.

## Next

By rulings 101 to 103, findings 14 and 15 are fixed and part 8 is
merged whole (#1179, #1188), the definition's side with it; by rulings
106 to 113, the questions part 8 left are settled and built in both
engines and the definition (#1193), findings 16, 17 and 19 and #518
with them; by rulings 114 to 117, the eight choices that building
settled are confirmed, an unused body in a file used only as a spread's
template is read at each member and the capture's canon in `model why`
is fixed, both engines and the definition moving in #1200. Part 9
began with LV1, and #474 and #756, which land before ST1, are fixed in
both engines with the definition's rows, in #1217. By rulings 122
and 123 the baseline is 0.77 and ST1 moves `VERSION` to 0.77.0;
findings 22 to 24 are fixed by rulings 124 and 125 (#1222, #1223); and
ST1 and ST3, the scalar type and `semver`, are built in both engines
and the definition (#1234). By rulings 126, 128 and 129, findings 25
to 29 are fixed, a scalar type's output options are refused in both
engines, and LV3 to LV5 are built against LV2's empty table, with ST2
in both engines (#1235). By ruling 127, findings 30 to 32 are fixed
in both engines (#1236). ST2's definition, and ST4 to ST7 in both
engines, follow in #1242; ruling 134 in both language servers,
findings 38 to 45 by ruling 139, BT3 with rulings 138 and 140, the
definitions of ST4 to ST6 and the coverage gate restored, in #1252;
and rulings 141 to 143, which fix findings 49 and 54 to 58, with
findings 61 and 62, in #1268. Rulings 144, 147 and 148, with findings
60 and 85 and what bringing the package system over found, are in #1270;
ruling 145 and the first half of ruling 149 are merged in the package
system's repository, and the second half in the client's. 0.77.0 is
released by ruling 150, and 0.77.1 by ruling 170, with the packages
of a release. Rulings 151 to 158, 160 and 161 are built in both
engines (#1327). Next: rulings 162 to 169, as the first section orders
them. CG5 goes once the maintainer supplies the access; the pins, and
the input and output tasks after them, once the parser is released.
The 129 open issues each have their place in
[the issue plan](issue-plan.md).
