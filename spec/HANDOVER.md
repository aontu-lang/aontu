# Handover: the rulings in flight

Where the work on the definition and its rulings stands on 2026-12-28,
when the maintainer stopped it, for the session that takes it on. Two
rulings are built and not merged, one is begun, and two pieces are still
to start or to finish. It's a snapshot. The design note,
[`sketch/DEFINITION.0.md`](../sketch/DEFINITION.0.md), with its
decisions in §7, [this folder's README](README.md),
[`CHANGELOG.md`](../CHANGELOG.md), and the merged pull requests stay
current, and this note doesn't. The handover before it,
[`admin/handover-definition.md`](../admin/handover-definition.md), holds
the state on 2026-12-03 and what was learned up to then. The language
refinement plan is another session's work, with a handover of its own,
[`admin/handover.md`](../admin/handover.md).

`spec/` is a specification, not a third implementation. It says in Lean
what each document means, proves things about that meaning, and prints
the rows that both engines have to pass. What people run is the
TypeScript and the Go engine.

Read first: [`AGENTS.md`](../AGENTS.md),
[`DEV-PROCESS.md`](../DEV-PROCESS.md), and ADR-102, ADR-103, and
ADR-105 in [`ADR.md`](../ADR.md).

## Start here

**What is where.**

- `main` holds rulings 139, 140, 142, 145 to 151, and 158. It also has
  this page and the files it names in
  [`sketch/rulings-in-flight/`](../sketch/rulings-in-flight/). The change
  that lands a ruling deletes that ruling's files there.
- **#1328 is in front of everything below.** It's another session's pull
  request, an open draft that builds rulings 162, 163, and 165 to 167 of
  the refinement plan. That work is stopped too. Its handover,
  `admin/handover-rulings-162-169.md` on `main`, names two defects to
  mend before #1328 can land. Leave its branches, which all start
  `claude/happy-sagan-unfzdd`, to whoever takes that work on.
- `claude/happy-sagan-unfzdd-land` is #1328 joined with `main`. One of
  the two defects there calls `a: len([$.a])` a path cycle, which 0.77.1
  doesn't.
- **The branch of this work**, `claude/beautiful-dijkstra-1kkrzo`,
  stands on that landing branch at `67a0006af`, defects included. It
  adds ruling 144 as the commit `62d7a038a`, and this page with its
  files. No pull request is open for it.

**What to do, in this order.** Each step is a pull request of its own.

| Step | Work | State |
|---|---|---|
| 1 | Ruling 144 (#1233), with the repair of #1335 | built in all three, as `62d7a038a` on the branch of this work; waits for #1328 |
| 2 | Ruling 141 (#1230) | built in all three; a patch that applies on step 1 |
| 3 | Ruling 143 (#1232) | begun; a patch on an older `main`, to build again on the new search |
| 4 | Ruling 157 (#1246) | not started; the definition alone |
| 5 | #1303, paths spelled alike | begun in TypeScript; waits for ruling 168 of the refinement plan |

Ruling 144 goes before 141 because ruling 141 alone refuses documents
with a named `emit` table that 0.77.1 answers. Whether the two go before
#1328 is for the maintainer to say. As they stand they need its branch.

**Ask the maintainer** [the four questions below](#four-questions-for-the-maintainer)
in one go. They want open questions put to them, not left on a page.

**Ruling 141 also repairs `main`.** #1329, ruling 139's build, left two
faults there that 0.77.1 doesn't have. A generator's source behind more
than seven choices that double the ways to it can be refused as a cycle
that isn't one. And a call that takes a *name* whose body steps out of
it was read at the name's use, where evaluation reads the name's own
place, so `x: {y: $.x.a, a: match(%c, 1, 5, 6)}` beside `y: 1` and
`%c = .y & integer` is refused, and some cycles 0.77.1 reports are left
waiting. So don't release `main` without step 2, or say so in the
changelog.

## How the maintainer wants the work done

- **Scope: the definition and both engines.** On 2026-12-16 the
  maintainer asked whether the work builds a specification or an
  implementation, and chose to keep both, with proofs as current
  practice has them. On 2026-12-17 they confirmed it.
- **A ruling for each difference no decision settles.** Where the
  definition and the engines part, file an issue that shows the rows in
  all three, asks one question, and recommends an answer, then put the
  question to the maintainer with the recommended answer first. Each
  answer becomes a decision in §7 of the design note, and the issue's
  rows follow the ruling.
- **One pull request for each ruling**, from `main`, one open at a
  time. Its body names the ruling, the issue it closes, and the work
  item: delivery `lean-0`, task `ruling-N`.
- **Merging.** The maintainer approved merging each ruling's pull
  request once all six checks pass on its head (the happy path, the
  sampled TypeScript group, and Go, each run twice) and the automated
  review is answered, reporting each merge.
- **The automated review.** A comment of `@codex review` asks for one.
  Its summary comment carries `codex-review-state`, with the head it
  read and whether it found anything. Check each finding three ways,
  against the definition and both engines. Fix a real one in a new
  commit with generated rows. Answer the rest on their threads with the
  three answers, file what they show, and resolve the threads.
- **Two numberings.** A *decision* is a number of the design note's §7,
  and a *ruling* of the refinement plan is a number of
  [its plan](../sketch/LANG-REFINEMENT-PLAN.0.md): rulings 151 to 169
  there aren't decisions 151 to 164 here. Rulings 139 to 151, 157, and
  158 on this page are decisions of the design note. Decision 164 is the
  last on the landing branch, and the plan's rulings 164, 168, and 169
  bring more, so take the next number from `main` when you need one. In
  `admin/handover.md`, findings 366 to 399 are free for this work.

## Four questions for the maintainer

1. **#1302: is a template that's a path back to its own call a cycle?**
   `a: each([1], $.a)` is `path_cycle` in both engines and waits in the
   definition, and `contains()` and `rest()` wait in all three.
   Recommended: a cycle, as it is under every other check.
2. **#1334: what can an `emit`'s table be?** For
   `%R = close({match: any, body: [B]})`, a meet, a `copy()`, or a table
   a file publishes, both engines read the body where it's declared, and
   the definition refuses some. Either a table reads at its nodes
   however it's spelled, as the reference has it (recommended), or a
   table is a map, a list, `emit(_, T)`, or a name for one of these, and
   anything else is `emit_table`. The published table is the case people
   meet: a file can't share a table that reads its node.
3. **#1336: does a path written inside what a call reads show its
   target's hidden members?** An element, a template, a condition, or a
   result there keeps them hidden in both engines and shows them in the
   definition. Recommended: the definition's reading.
4. **Not filed yet: is a named source that reads its own member a
   cycle?** `a: pack(%c, {v: 1})` with `%c = {k: .t, t: 1}` is answered
   in all three. The same source written in the call is a cycle by
   ruling 141, since `.t` then reads what the `pack` makes. Decision 59
   (#738) would have every use of a name read as if written there.
   Recommended: keep today's answer. A name's body reads its own members
   first.

## Ruling 144: built

Ruling 144 (#1233): a name spells its value, so a table that an `emit`
takes by name makes what the same table makes written in the `emit`. The
build is the commit `62d7a038a`, and the rows, the decision's text, and
the changelog entry named here are in it. In the definition
`Decls.tabled` reads each name a table stands for under a name of its
own once the document is loaded, so nothing reads or judges its body
where it's declared. In the engines the cycle search before evaluation
starts at no such place, and an `emit` in what another call is given
finds its table as any other does. Decision 144 in §7 of the design note
has the details, and the changelog has the documents that move. Rows
`tt0` on of `test/spec/def-path.tsv` hold it, from
`spec/Oracle/NamedTables.lean`.

**#1335 goes with it**, since the ruling's own documents need it. A
`filter` or an `emit` that another call reads decided before a call
declared after it had made what it reads, so
`x: sum(filter([1, 2], $.v))` with `v: sum([0, 1])` was `0`. It's `1`
now, whatever the order. `awaitsCall` in `ts/src/val/FuncBaseVal.ts` and
`go/generate.go` is the whole of the change. Rows `gk0` on of
`def-path.tsv` and `gv0` on of `def-gen.tsv` hold it, from
`spec/Oracle/GivenCalls.lean`.

**Checked:** the whole shared spec and every Go test pass, with the unit
files of what changed, the documentation gates, and `make quick`. The
definition builds with every proof, and of its 15 generated files
`def-path.tsv` and `def-gen.tsv` alone change, by rows added. The two
engines give one verdict on each of 20,399 stored and random documents,
the one the landing branch gives.

**Not checked:** coverage of the new branches (ADR-103), which the daily
run measures, and the other parts of that run. Start it on the branch
before the merge.
[`pull-144.md`](../sketch/rulings-in-flight/pull-144.md) is the text for
its pull request.

**What's left, each in an issue of its own:** the spellings of #1334, a
table that names itself, for which the definition gives no answer
(#1074), and the hidden members of #1336.

## Ruling 141: built, to land on ruling 144

Ruling 141 (#1230): a generator waits for the whole of its source, so a
source with a member that reads at or beneath the generator's place is a
cycle, as a source that is such a path is. In the definition
`Decls.needsWhole` adds that to what `Decls.needs` says a place needs.
In the engines a second search does, `needs` in `ts/src/cycle.ts` and
`go/cycle.go`, once the first finds nothing. The decision's text in the
patch says what was left to the build.

[`ruling-141.patch`](../sketch/rulings-in-flight/ruling-141.patch) is
the whole change against the commit of ruling 144, with its generated
rows and its texts, but not `ts/dist`:

```sh
git apply --3way sketch/rulings-in-flight/ruling-141.patch
(cd ts && npx tsc --build src test --force)
```

[`pull-141.md`](../sketch/rulings-in-flight/pull-141.md) is the text for
its pull request.

**The join with ruling 144 is in the patch.** The names an `emit`'s
table stands for have no start in the second search either, and aren't
read whole. `tableNames` returns a map for that, with `true` only for a
name whose body evaluation leaves as written.

**Checked with ruling 144 joined:** the whole shared spec passes in
TypeScript, both engines build, the definition builds with every proof
and prints exactly the rows the patch gives `def-path.tsv`, and `go vet`
and the comment gate are clean. On its own, ruling 141 passed the shared
spec in both engines and every TypeScript unit file, with each new line
of `ts/src/cycle.ts` covered.

**Not checked with it joined:** the Go tests, TypeScript's unit files,
and the documentation gates.

**What's left, each in an issue of its own:**

- A name that a call reads as data, `pack(%c, 1)`. Below the top the
  definition reads what leads out of it at the use, and both engines at
  the name's own place, so they part on which neighbour closes a cycle
  (#738).
- A `match` in a source that chooses by a member the settled tree
  doesn't hold yet, and one in the condition of a `filter` in a source:
  the definition refuses a cycle through it, and both engines leave it
  to the data (#1232).
- A fold over a member that reads the fold's own place, `a: sum($.c)`
  beside `c: {k: $.a}`, waits in both engines whatever the data, and is
  an `error` in the definition (#1332). The second search could start
  from a fold's argument too.
- A relative path in a template inside a call's argument,
  `maybe(pack({q: 1}, {w: .j, j: 2}))`: nothing in the definition reads
  it, so the document is an `error`, and both engines make it (#1333).

## Ruling 143: begun

Ruling 143 (#1232): the cycle checks read a `match` the schema settles
by the result it takes, so `a: match(0, 1, $.a, 2)` is `valid`, and
`a: {t: {k: {}}} & pack(match(1, 1, $.a.t, {k: {}}), {x: 1})` is the
schema's error once evaluation takes its result. A `keyed` in a
generator's source stays as both engines read it.

[`ruling-143.patch`](../sketch/rulings-in-flight/ruling-143.patch) is a
whole build of it in all three against `2f9c5fc61`, a `main` before
#1329 wrote the search again. So the engines' half has to be built again
by hand, and the definition's should apply with little change.
[`ResultTaken.lean`](../sketch/rulings-in-flight/ResultTaken.lean) holds
its 60 cases for `spec/Oracle/`, and
[`pull-143.md`](../sketch/rulings-in-flight/pull-143.md) the start of
its pull request. What the patch does:

- **The search before evaluation** (`ts/src/cycle.ts`, `go/cycle.go`)
  reads a `match` by what it chooses by alone, its subject and its
  patterns, and leaves its results to the search of the settled tree,
  `resultCycle`, which then runs on every settled tree. The marks that
  keep apart what a source gives and what a result gives (`RESULT` and
  `GIVEN`) go.
- **What's left of a recursion** (`RecurseVal`) reads the place it
  names. The definition refuses `x: pack(each([1], "s"), {k: $.x.s.k})`,
  and both engines answer `incomplete` with `recursion_unexpanded`.
- **A path that names its own whole place** is a cycle where it's read
  (`namesOwn` in `RefVal.ts` and `ref.go`), in a trial too, so a choice,
  a `maybe()`, or a check that tries it can't drop it.
- **The definition moves back.** Decision 158's build declares each
  result apart before it knows which one the schema settles the `match`
  on. `Decls.withPathsFrom` now makes the settled calls first, and tells
  results apart only where what's left still holds a cycle.

What the ruling has to move:

| Schema | The ruling | The definition | Both engines |
|---|---|---|---|
| `a: match(0, 1, $.a, 2)` | `valid`, `incomplete`, `valid` | as the ruling | `error` |
| `b: match(0, 1, $.c, 2)`, `c: $.b` | `valid`, `incomplete`, `valid` | as the ruling | `error` |
| `k: 0`, `x: match($.k, 1, $.x, 2)` | `valid`, `incomplete`, `valid` | `error` | `error` |

Cycles through a result the data or the schema does take, which the
definition refuses and both engines still miss, or report as the data's:

| Schema | Both engines |
|---|---|
| `x: {a: match(1, 1, $.x.a, 1)} \| {z: 1}` | `incomplete` (`disjunct_no_gen`) |
| `x: {k: 1} & ({k: "never", a: match(1, 1, $.x.a, 1)} \| {a: 1})` | `valid` |
| `x: {a: $.y}`, `z: $.x`, `y: match(1, 1, $.z.a, 1)` | `invalid` (`path_cycle`) |
| `k: integer`, `x: *{a: match($.k, 1, 1, $.y)}`, `y: $.x.a \| 5` | `incomplete` (`mapval_no_gen`) |
| `k: integer`, `x: {a: $.y}`, `y: match($.k, 1, 1, .x.a) \| 5` | `incomplete` (`disjunct_no_gen`) |

The first is a recursion the settled tree still holds, which the late
search doesn't read. The second stands in an arm that another conflict
drops, so no tree is left to search. The last two wait for the data.

Two more shapes belong to it: a `match` in a spread's template that
chooses by a member beside it (finding 353 of `admin/handover.md`), and
a `match` in the condition of a `filter`, or in a generator's source,
that chooses by what the settled tree doesn't hold.

## Ruling 157: not started

Ruling 157 (#1246): a relative path inside a list element that a mark
leaves out, `a: [hide({k: 1, m: .k})]`, reads the element it's written
in, as a map's marked member does. The definition moves: it places the
element's paths where the element stands, not at an index the list
doesn't hold. Both engines stand.

## #1303: two paths spelled alike

Two relative paths, or two uses of a name, that are spelled alike but
name different places are taken for one. So
`x: {a: .b, b: {c: $.b}}` with `b: 1` is `recursion_unexpanded` in both
engines, and a name used below the top, `%c = .y & integer` with
`r: {x: %c, y: 1}` and `y: $.r.x`, can be a cycle that isn't one.

[`same-spelling.patch`](../sketch/rulings-in-flight/same-spelling.patch)
is a first form in TypeScript, on the landing branch or `main`. It
follows a path by the place it names and a name by each use of it
(`waysBack` in `RecurseVal.ts`, `detectRefCycle` in `RefVal.ts`). It has
no Go twin, no rows, and no tests. Build it after ruling 168 of the
refinement plan (#1304), which decides how each level of a recursion
reads its path, and which wins for `..n` recursions. Two documents that
the definition refuses and both engines leave waiting belong with it:

- `x: {n: {v: integer, k?: $.x.z}, z: .n, a: .z}` with
  `{"x": {"n": {"v": 3}, "a": {"v": 1, "k": {"v": 2}}}}`
- `x: {n: {v: integer, k?: $.x.z}, z: .n}` with
  `{"x": {"n": {"v": 3, "k": {"v": 2}}}}`

## What merged since 2026-12-23

| Pull request | What it built |
|---|---|
| #1280 | decision 158: a path cycle closes within one result of a waiting `match` (#1256) |
| #1286, #1287 | a relative path that spells its own place (#1283), and defaults read where they stand (#1184, #1138, #981) |
| #1305 | a path beside a choice reads the arm the data takes (#1288, #982, #1097) |
| #1313, #1321, #1325 | a path in an arm, a default, or an argument that leads back; how a default reads its value (#348); a named type over the whole document (#1324) |
| #1323 | ruling 140, a call whose argument names its own place (#1229, #1282) |
| #1329 | ruling 139, a cycle in any arm of a choice (#1228, #1255, #1269, #1272, #1273, #1322) |

What those left open, each in an issue: #1183, #1203, #1206, #1299,
#1302, #1310, #1330, and #1331. Decisions 139, 142, and 158 say how each
was built. This page as it stood on 2026-12-23 has more on what they
left: `git show 774abe38e:spec/HANDOVER.md`.

## Defects filed and open

- **In the definition:** #1251 (an `emit` body's spread that names the
  piece's own member), #1274 (`hide(…)` or `type(…)` around a whole
  document), #1277 (a `match` whose pattern waits takes its default),
  #1285 (four shapes read otherwise than in the engines), #1290 (a
  default's parent type beside a choice with a path in it), #1194,
  #1203, #1206, #1333, and #1074.
- **In both engines:** #1245 (a copy of a marked member that waits on a
  call), #1271 (a `match` inside `deprecate(…)`, `close(…)`, `open(…)`,
  or a mark), #1284 (a relative path to nothing in a call's source),
  #1196, #1198, #1202, #1143, #1310, #1330, #1331, and #1332.
- **Between the engines:** #1248, TypeScript's stack on a `match` over a
  one-step path. Write `match((.c), …)` in rows until it's mended.
- **To file:** the list in
  [`findings.md`](../sketch/rulings-in-flight/findings.md).

A document that keeps an engine from finishing, or crashes it, never
goes into an issue, a row, a commit, or a page like this one.
[`SECURITY.md`](../SECURITY.md) says where it goes.

## How the work goes

**Gates before a push.** `make quick` first. For a change to an engine,
then the rows of the generated file it touches, in both engines, the
whole shared spec, and the unit files it touches:

```sh
cd go && go test -run 'TestSpec$/^def-path\.tsv:' -count=1 .
cd ts && AONTU_SPEC_SHARES=1 node --test --test-name-pattern='(^|[ :])def-path\.tsv:' dist-test/spec.test.js
cd ts/dist-test && ls spec.test.js spec-share-*.test.js | xargs -P 3 -n 1 node --test
cd go && go test -count=1 .
cd ts && node --test dist-test/vet.test.js dist-test/func.test.js dist-test/veteval.test.js
```

`spec.test.js` and its five share files run a sixth of the rows each,
and `AONTU_SPEC_SHARES=1` makes one file run them all. The whole shared
spec takes three to six minutes on four cores when both engines run at
once. Rebuild `ts/dist` and `ts/dist-test` and commit them with the
source, and run `node ts/scripts/coverage-counts.cjs` once the rows are
final.

**Coverage** is the daily run's (ADR-103). No line, branch, or block a
change adds may go uncovered, so start the daily workflow on the branch
before the merge, and read its coverage and definition jobs:

```sh
gh api -X POST repos/aontu-lang/aontu/actions/workflows/daily.yml/dispatches -f ref=BRANCH
```

`ts/test/covcheck.test.ts` holds each `/* node:coverage ignore next N */`
count to the end of the list it covers, so raise `N` when that list
grows.

**The prose gate**, for a page it covers:
`vale --minAlertLevel=error $(node ts/scripts/gated-docs.cjs)` reports
no error, and `node ts/scripts/vale-counts.cjs` reports the counts as
`STYLE-GUIDE.md` records them. It takes five to nine minutes. A new
checkout needs `vale sync` first, since `.vale/styles/Google/` isn't
committed. This page, `CHANGELOG.md`, and `sketch/` aren't gated.

**The definition.** `cd spec && lake build` builds it, and a change to
one oracle module rebuilds that module alone. Run one build at a time:
one proof needs 13.5 GB (#1214).
`lake exe oracle paths > ../test/spec/def-path.tsv` regenerates the
path rows in about six minutes, and [this folder's README](README.md)
lists the rest. The `def-*.tsv` files are only ever generated: each case
gives three rows, the default mode, `noFill`, and `partial`, numbered on
within its prefix. With ruling 144 the definition holds 29 modules in
`spec/Aontu/`, with 1,475 theorems, none resting on `sorry`, and its
oracle prints 58,922 of the 78,537 rows in `test/spec/*.tsv`.

**Asking the definition.** A Lean file run from `spec/` with
`lake env lean FILE` prints any document's verdicts in the three modes,
written with the oracle's helpers from `Oracle/Base.lean`: `m`, `p`,
`int`, `str`, `j`, `dm`, `.select`, `.or`, and `.meet`. A `match` the
schema settles, in a member of a result:

```lean
import Oracle.Base
open Aontu
open Case
def vn : Verdict → String
  | .valid => "valid" | .invalid => "invalid" | .incomplete => "incomplete" | .error => "error"
def show3d (name : String) (ds : Decls) (v : Val) (d : Data := dm []) : IO Unit :=
  IO.println (name ++ "\t" ++ vn (vetP {} ds v d) ++ "/" ++ vn (vetP { fill := false } ds v d) ++ "/" ++ vn (vetP { lax := true } ds v d))
def t1 : Val := m [("k", .integer), ("x", .select (p ["k"]) [(int 2, m [("a", .select (int 1) [(int 2, p ["y"])] (some (int 1)))])] (some (m [("a", int 1)]))), ("y", p ["x", "a"])]
#eval show3d "t1" [] t1 (dm [("k", j 1)])
```

**Asking the engines.** `aontu vet FILE DATA`, then with `--no-fill`
and with `--partial`, and with `--format json` for the codes:
`node ts/bin/aontu.js` for TypeScript, and a build of `go/cmd/aontu`
for Go. Ask 0.77.1 too (`npm install aontu@0.77.1` in a folder of its
own), since the changelog says what a release gave.

**GitHub from these sessions** is REST alone, through `gh api`. Review
threads are at `repos/aontu-lang/aontu/pulls/N/ccr/review_threads`, a
thread resolves by a `POST` to `pulls/N/ccr/comments/ID/resolve`, a
reply is a `POST` to `pulls/N/comments/ID/replies`, a merge is a `PUT`
to `pulls/N/merge` with the head's SHA, and checks are at
`commits/SHA/check-runs`.

## What was learned

- **Read a name where evaluation reads it.** The search for cycles read
  a name that a call takes as data at its use, and evaluation reads it
  at the name's own place. That made false cycles and missed real ones.
- **A limit that turns a search's answer into "yes" makes false
  cycles.** Past a limit, leave the way out and let evaluation find the
  cycle, and keep the limit a flat number. One taken from the document's
  own longest path moved answers when an unrelated member was added.
- **Ask whether an answer turns on the order of the members.** Swapping
  two members found #1335, which rows written in one order never would.
- **Compare with the last release, not with `main`.** Both faults named
  under [Start here](#start-here) were on `main` and not in 0.77.1.
- **Two rulings can each be right and wrong together.** Ruling 141 alone
  refused named tables, since it read the whole of a table's body where
  it's declared. Ask each ruling's documents of the joined build.
- **A generated row proves the definition, not the ruling.** For each
  new family also ask the engines and 0.77.1, and read the ones that
  part by hand.
- **A test file can fail and exit 0.** `veteval.test.js` reads every
  `vet` row as it loads, and a row it can't parse ends the file with no
  failure counted and exit code 0. Look for `not ok` lines, and for the
  number of tests that ran. In a `vet` row's expectation each `\"` is
  written `\\"`.
- **A failed `tsc` leaves the old `ts/dist`**, which then passes. Read
  the compiler's output, not the tests alone.
