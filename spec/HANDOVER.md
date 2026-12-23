# Handover: the rulings in flight

Where the work on the definition and its rulings stands on 2026-12-17,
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

- `main` holds the code and the definition as #1253 left them, at
  `b3409fc2`; only handover notes have landed since.
- **Rows.** About 48,900 of the 64,100 rows in `test/spec/*.tsv`
  (76 %) are the oracle's, in the `def-*.tsv` files, and both engines
  answer every one as the definition does.
- **The definition.** 28 modules in `spec/Aontu/`, 42,154 lines and
  1,431 theorems, none resting on `sorry`. The oracle is `Oracle.lean`
  and 71 modules in `spec/Oracle/`, 18,208 lines.
- **The thirteen rulings of 2026-12-10**, decisions 139 to 151: 145 to
  151 are built and merged, 142 is in flight (#1254), 143 is begun, and
  139, 140, 141, and 144 aren't started.
- **Two rulings of 2026-12-17**, not yet recorded in §7. They take the
  next free numbers there, 154 and 155 as it stands.
  - **#1246, yes.** A relative path inside a list element that a mark
    leaves out, `a: [hide({k: 1, m: .k})]`, reads the element it's
    written in, as a map's marked member does. The definition moves: it
    places the element's paths where the element stands, not at an
    index the list doesn't hold. Both engines stand.
  - **#1256, yes.** A cycle closes within one result of a waiting
    `match`: the definition reads the results apart, as it reads a
    choice's arms, and both engines move, in a pull request after
    #1254's. A cycle search that passes through one result of a `match`
    leaves its other results out, so `k: integer` with
    `x: match($.k, 2, {a: $.x.b, b: 1}, {a: 1, b: $.x.a})` is `valid`,
    `incomplete`, `valid` with `{"k": 1}` again.

## Ruling 142: pull request #1254

Ruling 142 (#1207): a path cycle that any result of a `match` the data
decides closes is the schema's error. Once the tree settles,
`resultCycle` in `ts/src/cycle.ts` and `go/cycle.go` walks it with a
`match` that's still waiting standing for its results, each placed at
the `match`'s place, and with one the schema settles standing for the
result it takes: `settledOn` in `ts/src/val/MatchFuncVal.ts` and
`matchSettledOn` in `go/generate.go` drive a copy in a trial, as
evaluation does. The cases are in `spec/Oracle/ResultCycles.lean`, rows
`wc0` to `wc95` of `test/spec/def-path.tsv`.

Its branch is `claude/beautiful-dijkstra-1kkrzo`, at `d41ed584`, and
all six checks pass on it. Three review rounds:

1. A `match` that a result holds, which the schema settles: fixed in
   `d41ed584`, with fourteen cases.
2. Two findings that both engines answer as the definition does,
   answered on their threads. The definition reads a waiting `match`'s
   results together, now ruled otherwise (#1256, above), and reads an
   arm whose pattern no data meets, as ruling 139 reads a choice's arm
   that fails. They also turned up #1255.
3. **Open, and real.** The thread on line 185 of `ts/src/cycle.ts`: a
   `match` the schema settles, written as a member inside a result, is
   read by every result it holds. `termsAt` opens a `match` on its way
   down a path but returns the terms at the path itself as they stand,
   so `reads` and `edges` in TypeScript, and the `read` and `edges`
   methods of `cycleGraph` in Go, read the references of the inner
   `match`'s untaken results. Open those terms through `unwrap`
   (`cycleUnwrap` in Go) before reading their references.

What the definition answers, against both engines with #1254. The three
answers are `aontu vet` in its default mode, with `--no-fill`, and with
`--partial`:

| Schema beside `k: integer` | Data | The definition | Both engines with #1254 |
|---|---|---|---|
| `x: match($.k, 2, {a: match(1, 2, $.y, 1)}, {a: 1})`, `y: $.x.a` | `{"k": 1}` | `valid`, `incomplete`, `valid` | `error` (`path_cycle`) |
| the same | `{"k": 2}` | `valid`, `incomplete`, `valid` | `error` |
| the same | none | `incomplete`, `incomplete`, `valid` | `error` |
| `x: match($.k, 2, {a: match(1, 1, $.y, 1)}, {a: 1})`, `y: $.x.a` | `{"k": 1}` | `error` | `error`, where `main` answers `valid`, `incomplete`, `valid` |
| `x: match($.k, 2, {a: {b: match(1, 2, $.y, 1)}}, {a: {b: 1}})`, `y: $.x.a.b` | `{"k": 1}` | `valid`, `incomplete`, `valid` | `error` |

Add the five as cases in `ResultCycles.lean`, regenerate
`def-path.tsv`, run the gates, and push the fix as a new commit on the
branch. Then answer and resolve the thread, and ask for a review.
Merging closes #1207.

## Ruling 143: begun, not pushed

Ruling 143 (#1232): the cycle checks read a `match` the schema settles
by the result it takes, so `a: match(0, 1, $.a, 2)` is `valid`, and
`a: {t: {k: {}}} & pack(match(1, 1, $.a.t, {k: {}}), {x: 1})` is the
schema's error once evaluation takes its result. A `keyed` in a
generator's source stays as both engines read it.

The work began on #1254's first commit, `e1880fdf`, and wasn't pushed.
Its diff is the appendix. The checks before evaluation read a `match`
by its subject alone, and the result-cycle pass reads where each
`match` lands:

- `ts/src/cycle.ts` and `go/cycle.go`: `callArgs` gives a `match`'s
  subject alone everywhere, not only in a generator's source, so
  `refsOf` and `unguarded` lose their `source` parameter, and the
  result-cycle search runs on every tree that isn't done.
- `ts/src/val/RefVal.ts` and `go/ref.go`: a path that names its own
  whole place counts as degenerate except while a call's arguments are
  read (`argsnap`), and the chase for a reference cycle follows a
  `match`'s subject alone.

On #1254's head the search runs only while some `match` waits
(`waits`). The diff runs it always, so drop that gate and its variable
when applying it after #1254 merges, and check that no existing row
moves. Against the definition:

| Schema | The definition | Both engines on `main` | Both engines with the diff |
|---|---|---|---|
| `a: match(0, 1, $.a, 2)` | `valid`, `incomplete`, `valid` | `error` | as the definition |
| `a: match(0, $.a, 1, 2)` | `valid`, `incomplete`, `valid` | `error` | as the definition |
| `b: match(0, 1, $.c, 2)`, `c: $.b` | `valid`, `incomplete`, `valid` | `error` | as the definition |
| `a: {t: {k: {}}} & pack(match(1, 1, $.a.t, {k: {}}), {x: 1})` | `error` | `incomplete` | as the definition |
| `a: {t: {k: {}}} & pack(match(0, 1, {k: {}}, $.a.t), {x: 1})` | `error` | `incomplete` | as the definition |
| `a: match($.a, 1, 2, 3)` | `incomplete`, `incomplete`, `valid` | `error` | `error` |
| `k: 0`, `x: match($.k, 1, $.x, 2)` | `valid`, `incomplete`, `valid` | TypeScript throws (#1248), Go `error` | TypeScript throws, Go as the definition |
| `a: {t: {k: {}}} & pack(match(0, $.a.t, {q: 1}, {k: {}}), {x: 1})` | `valid`, `incomplete`, `valid` | `incomplete` | `incomplete` |
| `a: match(0, $.b, 1, 2)`, `b: $.a` | `valid`, `incomplete`, `valid` | `error` | `incomplete` |

Six more cases agree in all three already, with the diff and without
it. The sixth row is ruling 140's, which moves the definition to the
engines' `error`, and the seventh is #1248. The last two read a path in
a pattern, which the definition answers and both engines, with the
diff, wait on. That's an engine defect to file, outside ruling 143.

## The other rulings to build

| Ruling | Issue | What moves |
|---|---|---|
| 139 | #1228 | the definition: a cycle in any arm of a choice is the schema's error, an arm that fails included; both engines stand, and #1255, their half below the top, can go with it |
| 140 | #1229 | the definition: a `match` or an `apply` over its own whole place is a cycle, as `pack` is |
| 141 | #1230 | the definition and both engines: a generator's source that reads beneath the generator's place anywhere, its members included, is a cycle |
| 144 | #1233 | the definition: a named `emit` table is `valid` as the inline one is; both engines read a path into the node, in a named table, from the node |
| #1246 | #1246 | the definition, as above |
| #1256 | #1256 | the definition and both engines, as above, after #1254 |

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
- **#1255:** a path cycle in an arm of a choice, below the top: the
  definition refuses the schema, and both engines miss the cycle.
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
recorded, 6,054 alerts across 99 files on `main`. It takes five to nine
minutes. A new checkout needs `vale sync` first, since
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
`int`, `str`, `j`, `dm`, `.select`, `.or`, and `.meet`. The first case
of ruling 142's open thread:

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
