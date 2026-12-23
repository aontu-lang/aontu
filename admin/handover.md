# Handover: the lang refinement plan

Where the work on [the lang refinement plan](../sketch/LANG-REFINEMENT-PLAN.0.md)
stands on 2026-12-17, after rulings 126 to 150 were made and most of
them built, and what whoever takes it on needs to know. Much of the
built work is not merged yet: read
[the first section](#start-here-the-work-in-flight) first, for what is
built, where it is, what each piece still needs and the order to
finish in. The plan is the design: its parts, its rulings and its
order. This note is the state of the work against it, what waits on
whom, and what was learned building it. It is a snapshot: the plan's
progress notes, [`CHANGELOG.md`](../CHANGELOG.md) and the merged pull
requests stay current, and this note does not.

## Start here: the work in flight

On 2026-12-17 one pull request from this work is open, #1252, with
every check green. The rest is built and committed on branches pushed
to this repository, to `aontu-lang/system` and to `aontu-lang/mod`, and
none of it is merged. Below, **PR 22** is the pull request of the
integration branch and **PR 23** the one that gathers the wave's
branches; neither is open yet. When each opens, write its number in
place of the name throughout this note.

### #1252, open

It holds ruling 134 in both language servers, findings 38 to 45 by
ruling 139, BT3 with rulings 138 and 140, the definitions of ST4 to
ST6, main's nightly coverage gate restored, and the fixes of its
review (findings 87 and 88). On its head, `e3f0c61c`, CI passed (the
happy path, the sampled group and Go), and so did a forced build with
no drift after `make build-ts`, the comment gate, gofmt, `go vet`,
`make quick`, TypeScript groups 1, 2, 5 and 6, and Vale at error level
with its counts as recorded. Both review threads are resolved, and
`main` has not moved past #1253, which the branch has merged.

What is left before it merges:

- **Its description** predates the review fixes. Add the package-file
  walk stopped at the root, Go's poset comparison reading the include
  extensions, and the three `view.tsv` rows `poset-reads-*`.
- **Coverage of the review fixes.** A focused run reached every
  changed Go block but one, `go/source.go` lines 122 to 127, which deny
  a module resolved outside the root. The test that reaches it,
  `TestModVendorOutsideRootIsDenied` in `go/mod_test.go`, was outside
  that run's pattern, and the `e38` branch removes those lines. The
  run's TypeScript half measured no line of the changed range, so the
  TypeScript side is unmeasured until the nightly coverage gate runs.

Merge it with its head pinned, then restart the work branch from
`main`.

### PR 22: the integration branch

`claude/happy-sagan-unfzdd-int22` holds rulings 141 to 143 in both
engines and the definition, with findings 61 and 62, and the records:
the plan's rulings 144 to 147 and their note, and findings 89 to 95
here. Its base merged #1252's branch before the review fixes
(`cecae014`), so merge `main` in once #1252 merges. Checked on its head
on 2026-12-16: `make quick`, TypeScript groups 1 and 2 with no
failure, and no drift after `make build-ts`. Not checked after the
merge: the definition's path rows, `lake exe oracle paths` against
`test/spec/def-path.tsv`. Its own copy of this note is older: in a
conflict, take this one.

### The wave's branches, for PR 23

Each is a few commits on its base, and every gate its brief named
passed on it: a forced build with no drift, the comment gate, gofmt,
`make quick` with the whole Go suite uncached, the TypeScript groups
holding the tests it touched, its row files in both runners, focused
coverage of its changed lines, Vale and the counts. Each carries a
`CHANGELOG.md` entry citing its ruling, and its rows' answers are the
two engines agreeing. The branch names begin
`claude/happy-sagan-unfzdd-`.

| Branch | What it builds | Base | Stored rows moved |
|---|---|---|---|
| `e35` | findings 60 and 85: `make build-ts` writes the counts of `docs/test-coverage.md`, by `ts/scripts/coverage-counts.cjs`, and a gate-group test refuses a stale page | `2f6640ea` | none |
| `e30` | ruling 144: `bytes()` reads base64, base64url and hex directly, with no step bound, in both engines; its last commit does the same for `format()` of the three, which the definition requires, and can be dropped | `85ad67ac` | `bytes.tsv`: `largest-value-read`, `past-the-step-bound` and its message give way to the section "A long text" |
| `e36` | findings 89 and 90, under ruling 147: an extension name is ASCII letters and digits in both engines and Go's command line; acquisition refuses a package file whose lists the client refuses | `cecae014` | none |
| `e37` | findings 94 and 95, under ruling 147: `view` says "nothing to draw" only of one document; TypeScript's library reads an entry path not on disk as Go's does; its last commit, TypeScript's server finding a folder as Go's does, can be dropped | `cecae014` | none |
| `e38` | ruling 148: under a confinement root, module resolution reads nothing above the root; Go's nested evaluators now carry the trust profile, as TypeScript's did | `e3f0c61c` | none |
| `e31` | ruling 147's four tightenings, findings 63, 64, 71 and 72; and Go refuses a `gen()` custom expression whose output fails to generate, as TypeScript does | `85ad67ac` | none |
| `e32` | ruling 147's thirteen defects of frames, messages and places; TypeScript's data-file values now carry their file, as Go's do | `85ad67ac` | none, though the whole message of some `err` rows moved below the text they assert, now matching across the engines |
| `e33` | ruling 147's five formatter defects, and a crash both formatters had on a wide statement holding alias shorthand names or an `export` | `85ad67ac` | `fmt.tsv`: `fmt-refuse-multi-document` gives way to `fmt-root-maps-keep-braces` |

Gather them on one branch from `main` after PR 22 merges, in the
table's order. They meet in `CHANGELOG.md` (keep every entry), the
counts in `.vale.ini` and `STYLE-GUIDE.md` (re-measure with Vale
3.14.0, and correct the note's sub-count of `above` hits, which is
stale), `ts/dist` (rebuild), `docs/test-coverage.md` (run
`make coverage-counts` on the conflicted page), `docs/trust.md` and
`docs/reference-packages.md`, the module and include legs of
`ts/src/lang.ts` and `go/source.go`, and the conjunct builder and
`sealClash` in `ts/src/lang.ts` and `go/lang.go`. Gate the gathered
tree whole, the definition's path rows included, before PR 23 opens.

### The package system and the client

Ruling 149's two pull requests, built on branches named
`claude/happy-sagan-unfzdd-e39` in each repository:

- **`aontu-lang/system`**, on `8609810`: step 19 (`trojan_source`)
  skips a file whose extension the manifest's `bytes_ext` lists and the
  allowlist does not already name; step 18 still reads it. The pin
  moved, with its diagrams. A Worker test publishes a bytes file
  carrying a bidirectional control and finds it refused at step 22,
  not 19, because the Worker's engine, 0.76.0, reads no list. Root
  `npm test`, the Worker's suite with coverage at 100 %, Vale and the
  counts pass. It can open and merge now.
- **`aontu-lang/mod`**, on `2ed4f2d`: a section of `PROOF-CONTRACT.md`,
  indexed in its `AGENTS.md`, says how a client's acquire and sync
  read a package's extension lists: the refusal of an extension in
  both lists, the comparison of the package file's lists with the
  manifest's, and admission by each package's own lists. `npm test`,
  Vale and the counts pass. It describes the engine of the `e36`
  branch, so merge it with or after the release of 0.77.0.

### Rulings 148 to 150, not yet in the plan

Ruled on 2026-12-16 in one question dialog, after ruling 147. Record
them in the plan in a section of their own, as the earlier rulings
are.

148. **Module resolution under a confinement root** (finding 93).
    Ruled: under a root, module resolution looks no further than the
    root, as the walk for a package file does. A lockfile, an alias
    declaration or a vendored module inside the root still resolves,
    and the trust contract's "package resolution never runs" is made
    exact. Built in both engines, on `e38`. The other choices refused
    every module import under a root, or kept the behaviour and
    rewrote the contract's sentence.
149. **The package system's two follow-ups** (finding 92). Ruled: both
    now, each as a pull request merged after its checks: step 19 of
    `aontu-lang/system` checks no file read as bytes, and
    `aontu-lang/mod` says how acquire and sync read a package's
    extension lists. Built on the two `e39` branches. The other choices
    did step 19 alone, or left both to the maintainer.
150. **A release of 0.77.0.** Ruled: once #1252, PR 22 and PR 23 merge,
    release 0.77.0 as [the release page](../docs/release-and-tag.md)
    says, over OIDC, then pin it in the package system's Worker. The
    other choice left the release to the maintainer.

### The order to finish in

1. Put [the questions not yet put](#not-yet-put) to the maintainer.
   None blocks the next steps unless an answer reverses a choice a
   branch built.
2. Merge #1252, then PR 22, each after `main` is merged in and what
   the merge touched passes again.
3. Open and merge the `aontu-lang/system` pull request; it does not
   wait on the engine.
4. Gather the wave's branches as above, open PR 23, answer its review
   in both engines, and merge it.
5. Build what the answers rule.
6. Release 0.77.0 by ruling 150. `main` already names 0.77.0 in
   `ts/package.json`, so follow the release page's "When `main`
   already names the version", and its "Releasing without `gh`" where
   `gh` porcelain is refused: move `release`, dispatch `publish.yml`
   over OIDC, and check the tags `v0.77.0` and `go/v0.77.0`. The
   nightly run that a push to `release` starts checks coverage in both
   ports.
7. In `aontu-lang/system`, raise the Worker's `aontu` to 0.77.0 in the
   root `package.json` and in `worker/package.json`, turn the step-22
   refusal of the bytes test into a publish, and let step 17 read
   `packageSelf(...).reads` in place of its own reading of the package
   file (finding 126).
8. Merge the `aontu-lang/mod` pull request.

## Where it stands

The plan has 61 tasks. Part 5's six are deferred by ruling. Of the
other 55, which count P0, the rulings on parts 2 to 7, 51 are done, 2
are in progress and 2 have not started. One pull request from this
work is open, #1252; the first section lists what is built and not
merged.

| Part | Done | In progress | Not started |
|---|---|---|---|
| 1, comprehensions | C0, C1, C2, C3, C4, C5, C7, C8 | C6 | |
| 2, the guide for CUE users | CG1, CG2, CG4 | | CG3, CG5 |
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
  Beside the plan, findings 59, 60, 63 to 86, 89, 90 and 93 to 95
  below are fixed on the branches the first section lists, by rulings
  144, 147 and 148, and finding 92 by ruling 149; ruling 145 is merged
  in the package system's repository.
- **Something outside the plan:** IS3, the rest of C6 and the pins on
  the `@tabnas/expr` release. CG3 on a push from an account with the
  GitHub `workflow` scope, since it changes
  `.github/workflows/daily.yml`. CG5 on access to `aontu-lang/web`.

## What waits on the maintainer

1. **A release of `@tabnas/expr`** carrying tabnas/expr#121. It
   unblocks IS3 and the rest of C6, then the pins and the input and
   output tasks after them. By ruling, raising the pins is a change of
   its own.
2. **A push from an account with the `workflow` scope**, for CG3.
3. **Access to `aontu-lang/web`**, for CG5.
4. **The kind under a hover.** Since LS2 both servers call `null`
   *null* and a `path(...)` value *path*, where TypeScript said
   *scalar*. Whether those two words stay is open.
5. **Whether to file the findings below that no ruling covers**: 1 to
   21, 33 to 36, 46 to 48, 91 and 96 to 129. Each of the others says
   whether it is ruled, fixed or being fixed. And the questions in the
   last section, each settled conservatively in the building and each
   the maintainer's to change.
6. **The questions not yet put**, the last section's first part: nine
   that need a ruling, and the choices settled building rulings 144
   and 147 to 149. The release of 0.77.0, which waited here, is ruled
   (ruling 150) and is the work's to do.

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
   third after it, `pack($.xs, .q, "a")` or `match($.xs, .q, 1)`, and on
   `at($.xs, -1, -1)`, where Go answers. The IS3 family; the release
   should settle it.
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
   134. Ruled to be fixed: ruling 143. Fixed in PR 22: both engines
   answer `bare_punct` at `$.v.1`.
55. **An include of a value that is not a map, merged into a map, is a
   conflict in TypeScript and nothing in Go.** `b: 1` then
   `@"./one.aontu"`, with `one.aontu` holding `1`, and a text file
   included as a bare member, are refused by TypeScript and dropped by
   Go. Found building ruling 134 and BT3. Ruled to be fixed: ruling
   143. Fixed in PR 22: it meets the map that holds it, so both
   engines refuse it as `map`, as `{b: 1} & 1` is.
56. **A list written without brackets drops its spread in TypeScript.**
   `1, &: string` is `[1]` in TypeScript and `no_scalar_unify` in Go,
   which keeps the spread as both do with brackets. Found building
   ruling 139. Ruled to be fixed: ruling 143. Fixed in PR 22, each
   element now pathed at its own index in TypeScript too.
57. **An elided value in a declaration nothing uses is refused by
   neither engine**: `%t =` and `%t = {a:}` generate `{}`, where an
   unused body that is ill-formed is refused. Found building ruling
   139. Ruled to be refused: ruling 141. Fixed in PR 22.
58. **A declaration after a key's colon has the defects finding 39 had
   in a list element.** `a: %t =` is `path_cycle` in both engines, and
   `a: %t =, y: %t` is `path_cycle` in TypeScript and `elided_value` in
   Go. Found building ruling 139. Ruled to be fixed as for the
   element: ruling 141. Fixed in PR 22.
59. **The canonical text of a large bytes include does not read back.**
   An include reads a file's bytes whole, but `bytes()` reads its text
   under the format reader's step bound, so the canon of a file past
   about 157,000 bytes is refused as `scalar_text` when read back, in
   both engines. Reading `bytes()` text by a direct decoder with no
   step bound would end it. Found building BT3. Ruled to be read so:
   ruling 144.
60. **`docs/test-coverage.md` heads its Go list "129 marked sites"**,
   where its own command counts 135, before BT3 and after it. Found
   building BT3. To be fixed with finding 85, by generating the
   page's counts so that they cannot go stale.
61. **Four writers of the definition's oracle print an expected JSON
   cell without doubling a backslash**, in `spec/Oracle/Gen.lean` and
   `spec/Oracle/Custom.lean`. None of their rows holds one yet; the
   writer of the generated rows was fixed when row ig3 needed it.
   Found building the definition of ST4 to ST6. Fixed in PR 22: one
   helper writes every expected cell.
62. **The definition holds no row for a scalar type's output option**,
   which both engines refuse with `gen_option` by decision 138 and the
   definition refuses through `Shape.typed`. Found building the
   definition of ST4 to ST6. Fixed in PR 22: 198 rows of
   `test/spec/def-path.tsv`, eleven types by six options by three
   modes, answered alike by the definition and both engines.
63. **An elided spread in a list without brackets in parentheses, or
   opening with an expression, is dropped silently**, in both engines:
   `a: (1, &:, 2)` generates `{"a":[1,2]}` and `1 & number, &:`
   generates `[1]`, where `1, &:` is refused. Found building ruling
   143. Ruled to be refused: ruling 147.
64. **A spread among a call's arguments**: `x: upper(a, &: string)` is
   `{"x":"A"}` in TypeScript and `invalid-arg` in Go, and
   `x: len(1, &: number)` is `mapval_no_gen` in TypeScript and
   `func_arity` in Go. Found building ruling 143. Ruled to be refused
   in both: ruling 147.
65. **The renderers frame a value with no position differently**: Go
   prints `<no-file>:-1:-1`, TypeScript `file:-1:-1` once the value has
   a file, so an included list without brackets carries no file in
   TypeScript and the two show different excerpts. Found building
   ruling 143. Ruled to be fixed: ruling 147.
66. **Go frames a reference in a parenthesised list's spread at
   -1:-1**: `a: (1, &: $.nope)`, which TypeScript frames at 1:11.
   Found building ruling 143. Ruled to be fixed: ruling 147.
67. **TypeScript prints one refusal three times**:
   `x: join([a, 1, $.nope], "-")`, which Go prints once. Found building
   ruling 143. Ruled to be fixed: ruling 147.
68. **Go's message for `a.b.c d:1` holds a NUL** where TypeScript's
   names `.a.b.c`. Found building ruling 143. Ruled to be fixed:
   ruling 147.
69. **The engines name a conflict with an included list in different
   orders** when the list opens with an expression. Found building
   ruling 143. Ruled to be fixed: ruling 147.
70. **`aontu fmt` breaks a list without brackets that holds a spread**:
   it writes `1, &: string` on two lines neither parser reads, and
   `a: (1, 2, &: number)` as `a: (1, 2, { &: number })`, both refused
   as `format_check`. Found building ruling 143. Ruled to be fixed:
   ruling 147.
71. **An unused declaration's body is refused for an elided value
   alone**: `%t = {a: 50%}`, `%t = {%u = 1}`, `%t = {x=y: 1}` and
   `%t = type({a:})` generate in both engines, while `vet` refuses
   them. Found building ruling 141. Ruled to be refused: ruling 147.
72. **Elided values inside values never generated are accepted**:
   `t: type({x:})`, `t: hide({x:})` and `t: {&: {x:}}` with no members
   generate in both engines. Found building ruling 141. Ruled to be
   refused: ruling 147.
73. **`vet`'s data role places an elision that arrives through a
   reference at the declaration that references it**: data
   `%u =, %t = %u, k: 1` gives `$.%t`, where evaluation refuses
   `$.%u`. Found building ruling 141. Ruled to be fixed: ruling 147.
74. **The servers' message names `nil` for an elision raised during
   unification**, `Cannot resolve value: nil`, where one found in the
   tree reads `Cannot resolve value`. Found building ruling 141. Ruled
   to be fixed: ruling 147.
75. **A spread template's elided value has two paths**:
   `b: {&: {x:}, a: {}}` is refused at `$.b.&.x` in TypeScript and
   `$.b.x` in Go. Found building ruling 141. Ruled to be fixed: ruling
   147.
76. **`aontu fmt` refuses a document with more after an elided value on
   its line**, such as `a:, d: 4`, since it writes the rest on the
   next line, where it reads as the value. Found building ruling 141.
   Ruled to be fixed: ruling 147.
77. **TypeScript prints an unknown variable inside a path nine times**:
   `K: $ba.r`, which Go prints once. Found building ruling 142. Fixed
   under ruling 147, as a defect of finding 67's kind.
78. **Go's `invalid-arg` refusal does not carry its call**:
   `K: upper($x)` is `Cannot resolve value: upper($"x")` at 1:4 in
   TypeScript and `Cannot resolve value: nil` at 1:10 in Go, and
   through an include Go frames the including document. Found building
   ruling 142. Fixed under ruling 147, as ruling 142 did for four other
   codes.
79. **An include of a list with brackets into a map** was `map` in
   TypeScript and nothing in Go. Found building ruling 142; ruling 143
   is to settle it, checked under ruling 147.
80. **The divergence ledger's entry for #331 is stale**: its second
   input no longer refuses in either engine. Found building ruling
   142. Settled under ruling 147.
81. **The TypeScript server places a conflict between a data file and
   the document at the include**, where `docs/lsp.md` and the Go
   server place it at the document's operand. Found building ruling
   142. Fixed under ruling 147.
82. **TypeScript's `vet` sites a missing include in the schema at
   -1:-1**, where Go's `vet` and both CLIs use the include's place.
   Found building ruling 142. Fixed under ruling 147.
83. **Both formatters refuse a map whose only entry is an alias
   declaration**: `z: { %m = 1 }` would be written `z: %m = 1`, another
   document. Found building ruling 142. Fixed under ruling 147.
84. **TypeScript's formatter crashes on a long flat chain**:
   `a: 1 & 1 & ... & 1` with 1300 members exhausts the stack, where Go
   formats it and TypeScript evaluates it. Found restoring the coverage gate.
   Fixed under ruling 147.
85. **`docs/test-coverage.md`'s table of shared rows is stale**: 121
   files where the tree holds 170, and the counts in each of its
   tables have drifted. Found restoring the coverage gate. To be fixed
   with finding 60.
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
   ruling 145. Being fixed under ruling 147: an extension name is ASCII
   in both engines.
90. **The client passes an archive whose package file's lists are
   refused** when its manifest names no lists, although the manifest
   mint refuses such a package file. Found by the package system's
   change for ruling 145. Being fixed under ruling 147: the acquisition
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
93. **Module resolution under a confinement root reads above the
   root.** The walk for a project's root climbs to the filesystem
   root in both engines, so an alias declared only in a `pkg.aontu`
   above the root resolves, a lockfile above it is checked, and a
   module vendored only above it is read and then denied, where the
   trust contract says package resolution never runs under a root.
   Both engines agree at every step. Found fixing the review of #1252.
   For a ruling.
94. **`view poset` prints `aontu: nothing to draw` on stderr while it
   draws a poset**, the same bytes in both engines. Found fixing the
   review of #1252. Fixed under ruling 147.
95. **The two libraries part on an entry path that does not exist**:
   TypeScript's `generate` throws an unexpected `ENOENT` where Go's
   reads the includes beside it. The command line never meets it; a
   host naming an unsaved buffer would. Found fixing the review of
   #1252. Fixed under ruling 147, as Go answers.

Findings 96 to 129 were found building rulings 144 and 147 to 149, on
the branches the first section lists. Each was run in both engines,
on the branch's base and on the branch, and none is fixed unless it
says so.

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
    not with `path`. Go reads it each way. A defect of ruling 147's
    kind.
102. **Both servers resolve a document whose folder is not on disk from
    the working directory**, by ruling 64. Since TypeScript's library
    no longer throws on such a path, both could use the folder itself.
    For a later ruling.
103. **`vet --at` reports a data-side refusal at different paths**:
    schema `a: {b: number}`, data `b: 1` and `t: {x:}`, `--at '$.a'`:
    TypeScript `$.a.t.x`, Go `$.t.x`, the same for `t: {x: 50%}`. For a
    ruling on which path `vet` reports under an anchor.
104. **An elided member of a template with members is pathed apart**:
    `t: {&: {x:}, b: {}}` is refused at `$.t.&.x` in TypeScript and
    `$.t.x` in Go, at the same frame. The `e32` branch paths an elided
    member of a spread under its `&` in Go; check after gathering
    whether that closes it.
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
    is invalid in `vet` at `$.x.a` and generates in evaluation. Both
    engines alike.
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
    include the root denies does the same, and a test on `e38` pins
    it. Question 8 of the last section.
126. **The package system's Worker reads an extension with JavaScript's
    `trim()` and `toLowerCase()`**, so a package file listing `" md "`,
    `md` followed by U+FEFF or `Kmd` with a Kelvin sign passes its step
    17, and every client then refuses the version at acquisition.
    Recommended: the engine's ASCII reading, or `packageSelf(...).reads`
    once the Worker pins 0.77.0.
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
  refuses the tree; and two definition changes meet in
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

Outside this repository, tabnas/expr#121 is the parser fix that IS3
waits to release.

## Questions for the maintainer

### Not yet put

Found or settled building rulings 144 and 147 to 149, and not yet put
to the maintainer. Each carries its builder's recommendation.

Nine need a ruling:

1. **TypeScript's two extra include searches** (findings 99 and 100).
   Go's answer, that an include reads only the file its path names,
   is recommended; the other choices add the searches to Go, or record
   both in `DIVERGENCE.md`.
2. **Every refusal where nothing generates.** Ruling 147 refuses an
   elided value in a value never generated; other refusals there still
   pass in both engines: `t: {&: {a: 50%}}` gives `{"t":{}}` and
   `a: *1 | 50%` gives `{"a":1}`. Recommended: refuse every parse
   refusal there. The walk is in place; only the code it tests for, in
   `elidedIn` of `ts/src/walk.ts` and `go/walk.go`, widens, keeping a
   written `nil` out.
3. **A trial whose argument is a refused value.** Built at parse,
   `nof` and `when` take it as a schema that admits nothing, so
   `a: 1 & nof(0, [1, &:])` is now `elided_value` at `$.a.1`; while
   the trial is pending, the same argument is `invalid-arg` at `$.a`,
   as it is for `neq` and `must`. Recommended: `invalid-arg` at the
   trial in both cases.
4. **A refused value inside a `gen()` custom expression** answers
   `gen_custom` with the cause `literal_nil`, its own code and place
   lost, since the expression is held as text; an elision under
   `type()` there is accepted. Recommended: read the expression's
   parsed value for refusals before it becomes text, in both ports.
5. **Which path `vet` reports under an anchor** (finding 103).
6. **A refused call named as written.** `m: {a: 1}` with
   `K: upper(at($.m, b))` is `invalid-arg` in both engines; TypeScript
   names `upper(at({"a":1},"b"))`, the argument as far as evaluation
   drove it, and Go `upper(at($.m,"b"))`. Recommended: as written,
   Go's answer, by keeping a waiting call's written arguments in
   TypeScript.
7. **One spelling for two joined trailing comments.** The formatter's
   repeat path writes `# inner  # outer` with two spaces, and its chain
   and merge paths with one. Recommended: one spelling, the rows moving
   with it.
8. **A package file that fails to evaluate** (finding 125).
   Recommended: the import is refused, rather than resolved as if the
   file declared nothing.
9. **An operator's repeated refusal** (finding 109). Recommended:
   fixed under ruling 147, as its first frame defect was.

And the choices settled in the building, each recommended to keep, as
ruling 146 kept the last batch's:

- **Ruling 144** (`e30`): `format()` of the three encodings reads
  directly too, since the definition holds it to the texts the scalar
  call reads; and a long invalid text is refused with what is wrong
  with it, `character 400001, %x21, is not admitted.`, where it was
  refused with the step bound.
- **Findings 60 and 85** (`e35`): the generator rewrites only what lies
  between its markers, and refuses a Go marker with no reason and a
  tree where `divergent.tsv` or `signature.tsv` holds a case. Rule 5
  of `sketch/capability-review/progress.md`, which keeps the suite's
  counts there "and nowhere else", is to be narrowed to counts kept by
  hand; the comment in `build.yml` that lists what `make build-ts`
  writes takes the page at the next workflow change; and the page's
  table of TypeScript's guarded sites stays by hand for now.
- **Findings 89 and 90** (`e36`): one anchored ASCII pattern reads a
  name, since a trim by regular expression was quadratic in V8 on a
  package file; Go's `ExtName` is exported, so that its command line
  reads a flag the same way; a package file's refused lists reuse the
  comparison's message, "the package file inside P V disagrees with
  the manifest"; and the fixtures write the characters as escapes.
- **Findings 94 and 95** (`e37`): the notice compares against the empty
  figure only for one document; below a folder not on disk an include
  is found where its path points and no package is looked up, as in
  Go; and a `base` naming a file, a `path` naming a folder and
  TypeScript's server with a file at the folder's path move to Go's
  answers.
- **Ruling 147's tightenings** (`e31`): a spread among a call's
  arguments is `invalid-arg`, decided before the arguments are counted,
  for every built-in; `%u = {a: 50%}` with `%t = %u`, neither used, is
  refused at `$.%t.a`, `vet`'s answer; and with both kinds in a
  document, `vet`'s `nilWithin` finding comes first, then the least
  elided path.
- **Ruling 147's frames and messages** (`e32`): `a: (1, &: $.nope)` is
  refused at `$.a.&`, Go's answer and that of the same list in
  brackets; a ranged refusal over a value that is no text still names
  the argument; nested spreads take TypeScript's paths, `$.b.x.&.y` and
  `$.b.&.&.y`; `vet` drops only a copy of a raised elision; every parse
  refusal before evaluation is sited where its frame points,
  `include_operand` with them; a refusal that is its own primary names
  no value in the servers; and TypeScript's data-file values carry
  their file, which moves the excerpt and `vet`'s data-file findings to
  Go's answers.
- **Ruling 147's formatter** (`e33`): at the top level a map that is an
  element of a list keeps its braces; a top-level spread keeps the
  author's comma only after the first element; a comment between an
  open value and its comma stays, the comma alone on the next line; in
  a call the comma hugs an open value, `(1 &, 2)`; `s: %m = 1` is no
  longer merged with a neighbouring `s:`; the iterative canon is
  TypeScript's alone and needs no `DIVERGENCE.md` entry; and the
  remaining quadratic cost of a long `&` chain stays.
- **Ruling 148** (`e38`): a document with no package file between it
  and the root is a project of its own, as without a root; a lockfile
  or vendor folder at the root is read; both servers already confine
  to the workspace root and need no change; a denial names the refused
  file; and existence is checked before the real path, so a dangling
  link is as if absent.
- **Ruling 149** (`e39`): step 19 skips only an extension that
  `bytes_ext` lists and the allowlist does not already name, so `md`
  listed as bytes is still checked as text; step 18 still reads a bytes
  file; no vector, since a vector holds no file's content; and the
  client text states the reading as steps with the exact whitespace
  set, links the engine's archive allowlist, and says that
  `@aontu/mod` itself reads no archive.

### Settled in the building

Each was settled conservatively in the building, is stated in the
plan's progress note of its task, and is the maintainer's to change.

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
findings 61 and 62, in PR 22. Ruling 145 is merged in the package
system's repository, and rulings 144, 147 and 148, with findings 60
and 85, are built for PR 23, and ruling 149 for the package system and
the client. Next: the order in the first section, which ends with the
release of 0.77.0 by ruling 150, and the questions not yet put. CG3
and CG5 go once the maintainer supplies
the scope and the access; the pins, and the input and output tasks after them, once the parser is
released. The 129 open issues each have their place in
[the issue plan](issue-plan.md).
