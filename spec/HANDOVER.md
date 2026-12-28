# Handover: the rulings in flight

Where the work on the definition and its rulings stands on 2026-12-23,
for the session that takes it on. It's a snapshot. The design note,
[`sketch/DEFINITION.0.md`](../sketch/DEFINITION.0.md), with its
decisions in §7, [this folder's README](README.md),
[`CHANGELOG.md`](../CHANGELOG.md), and the merged pull requests stay
current, and this note doesn't. The handover before it,
[`admin/handover-definition.md`](../admin/handover-definition.md),
holds the state on 2026-12-03 and what was learned up to then.

Read first: [`AGENTS.md`](../AGENTS.md),
[`DEV-PROCESS.md`](../DEV-PROCESS.md), and ADR-102, ADR-103, and
ADR-105 in [`ADR.md`](../ADR.md).

## How the maintainer wants the work done

- **Scope: the definition and both engines.** On 2026-12-16 the
  maintainer asked whether the work builds a specification or an
  implementation, and chose to keep both, with proofs as current
  practice has them. On 2026-12-17 they confirmed it: fix the open pull
  request and carry on with the engines.
- **A ruling for each difference no decision settles.** Where the
  definition and the engines part, file an issue that shows the rows in
  all three, asks one question, and recommends an answer, then put the
  question to the maintainer with the recommended answer first. Each
  answer becomes a decision in §7 of the design note, numbered on from
  the last, and the issue's rows follow the ruling.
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

## Where it stands

- `main` holds the code and the definition with rulings 142 and 158.
- **Rows.** About 51,000 of the 66,400 rows in `test/spec/*.tsv`
  (77 %) are the oracle's, in the `def-*.tsv` files, and both engines
  answer every one as the definition does.
- **The definition.** 29 modules in `spec/Aontu/`, 43,178 lines and
  1,442 theorems, none resting on `sorry`. The oracle is `Oracle.lean`
  and 74 modules in `spec/Oracle/`, 19,061 lines.
- **The thirteen rulings of 2026-12-10**, decisions 139 to 151: 142 and
  145 to 151 are built and merged, 143 is begun, 139, 140 and 144 are
  built since, and 141 comes next.
- **Two rulings of 2026-12-17**, decisions 157 and 158: 158 is built,
  and 157, which isn't started, comes next. #1246, yes: a relative path
  inside a list element that a mark leaves out,
  `a: [hide({k: 1, m: .k})]`, reads the element it's written in, as a
  map's marked member does. The definition moves: it places the
  element's paths where the element stands, not at an index the list
  doesn't hold. Both engines stand.

## Ruling 142: built, in #1254

Ruling 142 (#1207): a path cycle that any result of a `match` the data
decides closes is the schema's error. Once the tree settles,
`resultCycle` in `ts/src/cycle.ts` and `go/cycle.go` walks it with a
`match` that's still waiting standing for its results and for what it
chooses by, and with one the schema settles standing for the result it
takes, wherever another's result holds it. The cases are in
`spec/Oracle/ResultCycles.lean`, rows `wc0` to `wc362` of
`test/spec/def-path.tsv`. The definition moved for one reading: a
`match` with a pattern that is a path not read yet waits for it
(`selectRead`).

Ruling 139's build has since settled the cycles that one side missed.
What's left:

- The definition refuses a `match` inside a result that reads beneath
  its own place, `x: match($.k, 2, {b: integer} & match($.x.b, 1, {c: 1},
  {c: 2}), {c: 3})`, which both engines answer as decision 63 rules:
  `Val.dropSelf` doesn't look inside a selection's results (#1183).

## Ruling 158: built

Ruling 158 (#1256): a path cycle has to close within one result of a
waiting `match`, since no data takes two. Decision 158 in §7 of the
design note says what counts as one `match`, and how each reads its
results apart. The cases are in `spec/Oracle/ResultsApart.lean`, rows
`ra0` to `ra167` of `test/spec/def-path.tsv`, and the engines' own, on
generators and on the limit both stop at, are in `test/spec/budget.tsv`.

What's left, each in an issue of its own:

- The definition refuses a generator over a waiting `match` whether or
  not a result closes a cycle, since no call over one reads yet (#1203).
- `ra` has no case of a name whose body chooses by its own member,
  `%c = {k: integer, a: match(.k, 2, .b, 1), b: match(.k, 2, 1, .a)}`.
  The definition takes about a minute over it in Lean's interpreter.

## Ruling 139: built

Ruling 139 (#1228): a cycle in any arm of a choice is the schema's
error. The definition dropped a failing arm with a generator beneath its
own place, and both engines missed a cycle in an arm below the top
(#1255), so all three moved. All three now ask for the cycles of the
document as it's written: which places it writes, what each needs before
it's known, and which arms lead there. In the definition that is
`Decls.cyclic`, which `Decls.unread` asks before the rounds, and
`Decls.cyclicD` for a member only the data writes. In the engines it's
`closed` in `ts/src/cycle.ts` and `cycleClosed` in `go/cycle.go`, before
evaluation and once the tree settles. Decision 139 in §7 of the design
note says what was left to the build. The cases are in
`spec/Oracle/ArmCycles.lean`, rows `ac0` on of
`test/spec/def-path.tsv` and of `test/spec/def-gen.tsv`.

What's left, each in an issue of its own:

- `d: $.d.y`, where nothing stands beneath `d`, is the definition's
  `error` and a lost path in both engines (#1310).
- A template that is a path back to its own call, `each([1], $.a)` at
  `a`, is a cycle in both engines and none in the definition (#1302,
  which needs a ruling).
- The definition gives no answer for a cycle beside a `match` that
  stands at one of its places (#1206), since its rounds don't finish.
- A `match` in a generator's template, where the source waits or the
  `match` chooses by a member beside it in a result that isn't taken:
  the definition refuses a cycle through it, and both engines leave it to
  the data (#1232). `x: match($.k, 2, pack({q: 1}, {c: 1, b: match((.c),
  1, $.y, 1)}), {z: 1})` beside `k: integer` and `y: maybe($.x.q.b)` is
  an `error` there, and in both engines `invalid` once `k` is 2.
- A member that a waiting `match` could hide or leave absent, in a
  generator's source or beside a spread: the definition refuses a cycle
  at it, and both engines leave it to the data (#1232). In an arm, and
  in a result that isn't taken, they also leave open the members of a
  source whose spread holds a mark, and those of two lists that meet
  where an element could leave one.
- Both engines make a generator's member for an absent one of a map, and a
  spread's template lands on one that a path leaves absent (#1330). A
  template that reads its own place is a cycle there in both, in an arm
  as at the top, and none in the definition.
- Where a meet leaves a hidden value of an element that was a choice or a
  default, both engines drop the element, and still find a cycle at the
  written positions after it (#1299): evaluation does at the top, and the
  search in an arm.

## Ruling 144: built

Ruling 144 (#1233): a name spells its value, so a table that an `emit`
takes by name makes what the same table makes written in the `emit`. In
the definition `Decls.tabled` reads each name a table stands for under a
name of its own once the document is loaded, so nothing reads or judges
its body where it's declared. In the engines the cycle search before
evaluation starts at no such place, and an `emit` in what another call
is given finds its table as any other does. Decision 144 in §7 of the
design note has the details. The cases are in
`spec/Oracle/NamedTables.lean`, rows `tt0` on of
`test/spec/def-path.tsv`.

What's left, each in an issue of its own:

- A table written as a meet, a seal, a default, or a `copy()`: both
  engines evaluate it where it's declared or refuse it, and the
  definition refuses some (#1334, which needs a ruling).
- A table that names itself,
  `%w = {match: any, body: [.0, emit(.1, %w)]}`: the definition gives no
  answer, and both engines stop where the nodes do (#1074).

## Ruling 143: begun, not pushed

Ruling 143 (#1232): the cycle checks read a `match` the schema settles
by the result it takes, so `a: match(0, 1, $.a, 2)` is `valid`, and
`a: {t: {k: {}}} & pack(match(1, 1, $.a.t, {k: {}}), {x: 1})` is the
schema's error once evaluation takes its result. A `keyed` in a
generator's source stays as both engines read it.

The work began on #1254's first commit, `e1880fdf`, and wasn't pushed.
Its diff is the appendix. Rulings 139, 142 and 158 have since rewritten
the walk it touches, so apply it by hand. The late search,
`resultCycle`, already runs over every path left in a settled tree, so
the second document is an `error` in all three. What's left to take from
the diff:

- `ts/src/cycle.ts` and `go/cycle.go`: before evaluation the search
  reads a `match` by what it chooses by alone, its subject and its
  patterns, and leaves its results to the late search. It leaves them
  already where anything but the document's own maps, lists, and meets
  leads there, what a generator reads of its source aside: `RESULT` and
  `GIVEN` (`cycleResult` and `cycleGiven` in Go) mark the two sides of a
  choice no cycle can take both of. Once every result is left to the
  late search, both marks go.
- The same two files: what's left of a recursion (`RecurseVal`) reads
  the path it came from. The definition refuses
  `x: pack(each([1], "s"), {k: $.x.s.k})`, and both engines answer
  `incomplete` with `recursion_unexpanded`.
- `ts/src/val/RefVal.ts` and `go/ref.go`: a path that names its own
  whole place counts as degenerate except while a call's arguments are
  read (`argsnap`), and the chase for a reference cycle follows what a
  `match` chooses by alone.

What the ruling has to move, with the answers since ruling 139's build:

| Schema | The ruling | The definition | Both engines |
|---|---|---|---|
| `a: match(0, 1, $.a, 2)` | `valid`, `incomplete`, `valid` | as the ruling | `error` |
| `b: match(0, 1, $.c, 2)`, `c: $.b` | `valid`, `incomplete`, `valid` | as the ruling | `error` |
| `k: 0`, `x: match($.k, 1, $.x, 2)` | `valid`, `incomplete`, `valid` | `error` | `error` |

The definition answers the third wrongly since ruling 158's build, which
declares each result apart before it knows which one the schema settles
the `match` on. Its repair belongs to this ruling: `Decls.withPathsFrom`
tells results apart only where the declarations left after the settled
calls are made still hold a cycle.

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

## The other rulings to build

| Ruling | Issue | What moves |
|---|---|---|
| 141 | #1230 | the definition and both engines: a generator's source that reads beneath the generator's place anywhere, its members included, is a cycle; a condition in it is one since ruling 139's build |
| 157 | #1246 | the definition, as above |

## Defects filed and open

- **#1245:** a copy of a marked member still waiting on a call is
  `valid` in the definition once the copy's meet settles the call, and
  `incomplete` in both engines.
- **#1248:** TypeScript overflows the stack reading a `match` over a
  path whose result is a one-step path with another argument after it,
  inside the pinned `@tabnas/expr`, where Go answers. Keep that shape
  out of rows until it's fixed.
- **#1251:** an `emit` body's spread that names the piece's own member
  is an `error` in the definition and `incomplete` in both engines.
- **#1271:** both engines leave a `match` waiting inside
  `deprecate(…)`, `close(…)`, `open(…)` or a mark where the data has
  settled it.
- **#1274:** the definition is `incomplete` on `hide(…)` or `type(…)`
  around a whole document.
- **#1275 is ruled and built:** a cycle a spread closes in one result of
  a waiting `match` is the schema's error in all three (decision 162).
  Beside the data such a spread still waits, by `Under.late` in the
  definition and by `land` in the engines' search after evaluation.
- **#1277:** a `match` whose pattern waits for the data takes its
  default in the definition, where both engines wait.
- **To file:** the last two rows of ruling 143's table.

## How the work goes

**Gates before a push.** `make quick` first. For a change to an engine,
then the rows of the generated file it touches, in both engines, the
whole shared spec, and the unit files it touches:

```sh
cd go && go test -run 'TestSpec$/^def-path\.tsv:' -count=1 .
cd ts && AONTU_SPEC_SHARES=1 node --test --test-name-pattern='(^|[ :])def-path\.tsv:' dist-test/spec.test.js
cd ts && AONTU_SPEC_SHARES=1 node --experimental-test-coverage --test-coverage-exclude='dist-test/**' --test dist-test/spec.test.js
cd go && go test -count=1 -coverprofile=go.cover .
cd ts && node --test dist-test/vet.test.js dist-test/func.test.js dist-test/cli.test.js
```

`AONTU_SPEC_SHARES=1` makes `spec.test.js` run every row, not its
sixth. No line, branch, or block a change adds may go uncovered
(ADR-103), and `ts/test/covcheck.test.ts` holds each
`/* node:coverage ignore next N */` count to the end of the list it
covers, so raise `N` when that list grows. Rebuild `ts/dist` and
`ts/dist-test` and commit them with the source.

**The prose gate**, for a page it covers:
`vale --minAlertLevel=error $(node ts/scripts/gated-docs.cjs)` reports
no error, and `node ts/scripts/vale-counts.cjs` reports the counts as
recorded in `STYLE-GUIDE.md`, 6,095 alerts across 99 files on
2026-12-23. It takes five to nine minutes. A new checkout needs `vale sync` first, since
`.vale/styles/Google/` isn't committed. This page, `CHANGELOG.md`, and
`sketch/` aren't gated.

**The definition.** `cd spec && lake build` builds it, and a change to
one oracle module rebuilds that module alone. Run one build at a time:
one proof needs 13.5 GB (#1214).
`lake exe oracle paths > ../test/spec/def-path.tsv` regenerates the
path rows in about six minutes, and [this folder's README](README.md)
lists the rest. The `def-*.tsv` files are only ever generated: each
case gives three rows, the default mode, `noFill`, and `partial`,
numbered on within its prefix.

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
for Go.

**GitHub from these sessions** is REST alone, through `gh api`. Review
threads are at `repos/aontu-lang/aontu/pulls/N/ccr/review_threads`, a
thread resolves by a `POST` to `pulls/N/ccr/comments/ID/resolve`, a
reply is a `POST` to `pulls/N/comments/ID/replies`, a merge is a `PUT`
to `pulls/N/merge` with the head's SHA, and checks are at
`commits/SHA/check-runs`.

## Appendix: ruling 143's begun work

The diff against `e1880fdf`, in the TypeScript and Go sources alone.
Rebuild `ts/dist` after applying it.

<details>
<summary>The diff</summary>

```diff
diff --git a/ts/src/cycle.ts b/ts/src/cycle.ts
index 7e014682..4a0715ca 100644
--- a/ts/src/cycle.ts
+++ b/ts/src/cycle.ts
@@ -74,7 +74,7 @@ function resultCycle(ctx: any, res: Val): void {
   const starts: string[][] = []
   const roots = rootMaps(res)
   positions(roots, [], starts, open)
-  const found = 0 === opened.size ? undefined : cycleIn(roots, starts, open)
+  const found = cycleIn(roots, starts, open)
   if (undefined !== found) {
     makeNilErr(ctx, 'path_cycle', found.ref).path = found.path
   }
@@ -159,7 +159,7 @@ function edges(g: Graph, path: string[]): [any, string[]][] {
   const out = [...reads(g, path)]
   for (const term of termsAt(g.roots, path, g.open)) {
     for (const source of sources(term, [])) {
-      for (const [ref, to] of refsOf(source, true)) {
+      for (const [ref, to] of refsOf(source)) {
         if (beneathFrom(g, path, to)) {
           out.push([ref, path])
         }
@@ -174,16 +174,16 @@ function reads(g: Graph, path: string[]): [any, string[]][] {
   const id = path.join('\u0000')
   let out = g.reads.get(id)
   if (undefined === out) {
-    out = termsAt(g.roots, path, g.open).flatMap((v: any) => refsOf(v, false))
+    out = termsAt(g.roots, path, g.open).flatMap((v: any) => refsOf(v))
     g.reads.set(id, out)
   }
   return out
 }
 
 
-function refsOf(v: any, source: boolean): [any, string[]][] {
+function refsOf(v: any): [any, string[]][] {
   const out: [any, string[]][] = []
-  for (const [ref, at] of unguarded(v, true, [], source)) {
+  for (const [ref, at] of unguarded(v, true, [])) {
     const to = target(ref, at)
     if (undefined !== to) {
       out.push([ref, to])
@@ -289,7 +289,7 @@ function unwrap(v: any, open?: Open): any[] {
 // with whether a relative one still stands where it is written. Only a
 // trial's count and branches are read, so `contains` keeps its member
 // term and `rest` all but a cover's `if`, as the definition reads them.
-function unguarded(v: any, placed: boolean, out: [any, boolean][], source: boolean): [any, boolean][] {
+function unguarded(v: any, placed: boolean, out: [any, boolean][]): [any, boolean][] {
   if (true !== v?.isVal || true === v.isMap || true === v.isList) {
     return out
   }
@@ -298,21 +298,21 @@ function unguarded(v: any, placed: boolean, out: [any, boolean][], source: boole
     return out
   }
   const kids: any[] = true === v.isConstraint ? trialArgs(v) :
-    true === v.isFunc ? callArgs(v, source) :
+    true === v.isFunc ? callArgs(v) :
       Array.isArray(v.peg) ? v.peg : [v.peg]
   const inner = placed && true !== v.isConstraint && true !== v.isFunc
   for (const k of kids) {
-    unguarded(k, inner, out, source)
+    unguarded(k, inner, out)
   }
   return out
 }
 
 
-// Which result a `match` in a source takes is evaluation's to say, so
-// there the check reads its subject alone.
-function callArgs(v: any, source: boolean): any[] {
+// Which result a `match` takes is evaluation's to say, so the check reads
+// its subject alone, and the result where it lands once the tree settles.
+function callArgs(v: any): any[] {
   const name = v.funcname()
-  return 'path' === name ? [] : source && 'match' === name ? v.peg.slice(0, 1) : v.peg
+  return 'path' === name ? [] : 'match' === name ? v.peg.slice(0, 1) : v.peg
 }
 
 
diff --git a/ts/src/val/RefVal.ts b/ts/src/val/RefVal.ts
index 87d2fd2f..becd9827 100644
--- a/ts/src/val/RefVal.ts
+++ b/ts/src/val/RefVal.ts
@@ -572,7 +572,7 @@ class RefVal extends FeatureVal {
     let pI = 0
 
     if (isprefixpath) {
-      let degenerate = 0 === this.path.length
+      let degenerate = 0 === this.path.length || (pegged.length === this.path.length && true !== (ctx as any).argsnap)
       let target: string[] = []
       for (let i = 0; i < pegged.length && !degenerate; i++) {
         if ('string' !== typeof pegged[i] || '' === pegged[i]) {
@@ -907,7 +907,7 @@ class RefVal extends FeatureVal {
         found = chase(node, ancestors)
       }
       else if (node.isFunc && Array.isArray(node.peg)) {
-        for (const arg of node.peg) {
+        for (const arg of 'match' === node.funcname() ? node.peg.slice(0, 1) : node.peg) {
           if (null != arg && arg.isRef && chase(arg, ancestors)) {
             found = true
             break
diff --git a/go/cycle.go b/go/cycle.go
index 634fe8ca..358eb362 100644
--- a/go/cycle.go
+++ b/go/cycle.go
@@ -84,11 +84,9 @@ func resultCycle(ctx *Ctx, res Val) {
 	}
 	roots := cycleRootMaps(res)
 	starts := cyclePositions(cycleRootTerms(roots), nil, nil, open)
-	if 0 < len(opened) {
-		if found := cycleIn(roots, starts, open); nil != found {
-			n := makeNilErr(ctx, "path_cycle", found.ref, nil)
-			n.path = found.path
-		}
+	if found := cycleIn(roots, starts, open); nil != found {
+		n := makeNilErr(ctx, "path_cycle", found.ref, nil)
+		n.path = found.path
 	}
 }
 
@@ -171,7 +169,7 @@ func (g *cycleGraph) edges(path []string) []cycleEdge {
 	out := append([]cycleEdge{}, g.read(path)...)
 	for _, term := range cycleTermsAt(g.roots, path, g.open) {
 		for _, source := range cycleSources(term, nil) {
-			for _, e := range cycleRefsOf(source, true) {
+			for _, e := range cycleRefsOf(source) {
 				if g.beneathFrom(path, e.to) {
 					out = append(out, cycleEdge{e.ref, path})
 				}
@@ -187,16 +185,16 @@ func (g *cycleGraph) read(path []string) []cycleEdge {
 	if !ok {
 		out = []cycleEdge{}
 		for _, term := range cycleTermsAt(g.roots, path, g.open) {
-			out = append(out, cycleRefsOf(term, false)...)
+			out = append(out, cycleRefsOf(term)...)
 		}
 		g.reads[id] = out
 	}
 	return out
 }
 
-func cycleRefsOf(v Val, source bool) []cycleEdge {
+func cycleRefsOf(v Val) []cycleEdge {
 	out := []cycleEdge{}
-	for _, u := range cycleUnguarded(v, true, source, nil) {
+	for _, u := range cycleUnguarded(v, true, nil) {
 		if to, ok := cycleTarget(u.ref, u.placed); ok {
 			out = append(out, cycleEdge{u.ref, to})
 		}
@@ -356,7 +354,7 @@ type cycleRef struct {
 // with whether a relative one still stands where it is written. Only a
 // trial's count and branches are read, so `contains` keeps its member
 // term and `rest` all but a cover's `if`, as the definition reads them.
-func cycleUnguarded(v Val, placed, source bool, out []cycleRef) []cycleRef {
+func cycleUnguarded(v Val, placed bool, out []cycleRef) []cycleRef {
 	var kids []Val
 	switch n := v.(type) {
 	case *RefVal:
@@ -364,25 +362,25 @@ func cycleUnguarded(v Val, placed, source bool, out []cycleRef) []cycleRef {
 	case *ConstraintVal:
 		kids, placed = cycleTrialArgs(n), false
 	case *FuncVal:
-		kids, placed = cycleCallArgs(n, source), false
+		kids, placed = cycleCallArgs(n), false
 	default:
 		kids = cycleJoined(v)
 	}
 	for _, k := range kids {
 		if nil != k {
-			out = cycleUnguarded(k, placed, source, out)
+			out = cycleUnguarded(k, placed, out)
 		}
 	}
 	return out
 }
 
-// Which result a `match` in a source takes is evaluation's to say, so
-// there the check reads its subject alone.
-func cycleCallArgs(f *FuncVal, source bool) []Val {
+// Which result a `match` takes is evaluation's to say, so the check reads
+// its subject alone, and the result where it lands once the tree settles.
+func cycleCallArgs(f *FuncVal) []Val {
 	switch {
 	case "path" == f.name:
 		return nil
-	case source && "match" == f.name:
+	case "match" == f.name:
 		return f.peg[:min(1, len(f.peg))]
 	}
 	return f.peg
diff --git a/go/ref.go b/go/ref.go
index ea09bcbb..ab09adc8 100644
--- a/go/ref.go
+++ b/go/ref.go
@@ -717,7 +717,7 @@ func (rv *RefVal) find(ctx *Ctx, snap bool) Val {
 	}
 	pegged := rv.pegged()
 	if isPrefixPath(pegged, rv.path) && !rv.heldSelf(ctx) {
-		degenerate := 0 == len(rv.path)
+		degenerate := 0 == len(rv.path) || (len(pegged) == len(rv.path) && !ctx.argsnap)
 		target := make([]string, 0, len(pegged))
 		for _, p := range pegged {
 			seg, ok := p.(string)
@@ -978,7 +978,11 @@ func (rv *RefVal) chaseRefCycle(ctx *Ctx, ancestors map[string]bool) bool {
 	case *RefVal:
 		return n.chaseRefCycle(ctx, ancestors)
 	case *FuncVal:
-		for _, arg := range n.peg {
+		args := n.peg
+		if "match" == n.name {
+			args = args[:min(1, len(args))]
+		}
+		for _, arg := range args {
 			if aref, ok := arg.(*RefVal); ok && aref.chaseRefCycle(ctx, ancestors) { //coverage:ignore the alias-cycle rule refuses a cycle of paths before evaluation
 				return true
 			}
```

</details>
