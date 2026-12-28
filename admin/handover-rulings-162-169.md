# Handover: rulings 162 to 169

Where the build of rulings 162 to 169 stands on 2026-12-28, when the
maintainer stopped it, and what whoever takes it up needs to know.
[`handover.md`](handover.md) is the note on the whole plan, as of
2026-12-25. Where the two differ, go by this one.

## Where it stands

- **Rulings 151 to 158, 160 and 161 are on `main`**, unreleased.
- **#1328 carries rulings 162, 163, 165, 166 and 167.** It is an open
  draft, and must not merge as it is. What is to land is 14 commits
  further on, on the branch `claude/happy-sagan-unfzdd-land`, which this
  note calls the landing branch. Its CI run is green. No daily run has
  been made on its head.
- **The landing branch answers two kinds of document worse than 0.77.1
  does.** [Both need a mend](#two-defects-to-mend-first) before #1328
  lands.
- **The mend of the first was lost.** It was written and tested in both
  engines, but never committed. [The appendix](#appendix-the-lost-mend)
  has its code and its test documents, from notes.
- **Rulings 164, 168 and 169 are built**, the engines and the definition
  on separate branches that still have to be joined.
- **Eight questions wait on the maintainer**,
  [listed below](#questions-for-the-maintainer). None has to be answered
  before #1328 lands.
- **`main`'s last daily run, on 2026-12-28, is red** only for two macOS
  jobs that got no runner. The run of the day before was green, on the
  same commit.

Start with the two mends, on the landing branch.

## The branches

| Branch | Head | What it holds |
|---|---|---|
| `main` | 5fe57156b | rulings 151 to 161. `release` and the tag `v0.77.1` are at e22b3949b |
| `claude/happy-sagan-unfzdd` | 457b2f87f | #1328 as it was reviewed. It conflicts with `main` |
| `claude/happy-sagan-unfzdd-land` | 67a0006af | the landing branch: 457b2f87f joined with `main`, and the repairs since. #1328's branch can be fast-forwarded to it |
| `claude/happy-sagan-unfzdd-d15` | 61c803bf4 | for after #1328: the definition waits with a check in an arm of a choice or beside a default |
| `claude/happy-sagan-unfzdd-r169j` | 3f70286f4 | rulings 164, 168 and 169 in the engines, joined with the landing branch as it was at 05fe1e13f. Four files of the definition still hold conflict markers |
| `claude/happy-sagan-unfzdd-d16` | 4a4f13468 | rulings 164, 168 and 169 in the definition, built before that join |
| `claude/beautiful-dijkstra-1kkrzo` | a5b719047 | another line of work: rulings 144 (#1233) and 141 (#1230), which wait for #1328 |

`-d15` and `-r169j` are one commit each on 05fe1e13f, which is four
commits back on the landing branch. The branches ending in `-r163`,
`-r164`, `-r165`, `-r168`, `-r169` and `-d14` are older forms of the same
work, and nothing needs them.

## What was lost

The container this was built in was replaced before its last changes were
committed. Gone with it:

- the mend of [the first defect](#a-check-that-waits-lets-data-through),
  with 77 rows: 67 for `test/spec/vet.tsv` and 10 for
  `test/spec/seal.tsv`
- the script that asks each generated document beside its control;
  [its rule](#checking-a-change-to-vet) is short to write again
- the drafts of #1328's new description, of its two review replies and
  of the register's new entries; this note holds what they said

None of it has been put back in a tree.

## Two defects to mend first

### A check that waits lets data through

In `vet` a check waits until the data give the field it reads (ruling
163). A call around its map or list, such as `close()`, `hide()` or
`maybe()`, can't be made until then. Two things go wrong meanwhile:

- A default's parent type reads the unmade call as `any`, so the data may
  hold anything.
- A copy of a `type()` isn't sealed where a `maybe()` stands around its
  map, so the data may add a key.

0.77.1 has much of this already. These answers are new on the landing
branch, in both engines:

| Schema | Data | 0.77.1 and `main` | Landing branch |
|---|---|---|---|
| `t: type(maybe({a: integer, b: min(.a)}))`, `x: $.t` | `{"x": {"a": 1, "b": 2, "c": 1}}` | `invalid`, `closed` at `$.x.c` | `valid` |
| `t: type(maybe([integer, min(.0)]))`, `x: $.t` | `{"x": [1, 2, 3]}` | `invalid`, `closed` at `$.x.2` | `valid` |
| `u: type([integer, min(.0)] \| {z: integer})`, `x: *{k: maybe($.u)}` | `{"x": {"k": [1]}}` | `invalid`, `empty` at `$.x` | `valid` |
| `x: *{k: close({a: integer, b: integer & min(.a)})}` | `{"x": {"k": 5}}` | `error`, `invalid-arg` at `$.x.k.b` | `valid` |

Evaluation refuses the first three and takes the fourth.

302,552 generated documents give the size of it. Each was asked again
with its check taken out, which this note calls its control. Where `vet`
takes a document and refuses its control, the answer is most likely
wrong:

| Build | Taken, though the control is refused | Of these, not on `main` |
|---|---|---|
| `main` | 20,831 | |
| landing branch | 8,633 | 640 |
| landing branch with the lost mend | 4,510 | 140 |

So the landing branch is better than `main` overall, and worse on 640
documents. The mend leaves 140 of those, findings 400 to 402 below.

### A path to its own place in a list is called a cycle

A check may measure a list that holds a path to the check's own place.
On the landing branch `vet` calls that a path cycle:

| Schema | Data | 0.77.1 and `main` | Landing branch |
|---|---|---|---|
| `a: len([$.a])` | `{}` | `incomplete` | `error`, `path_cycle` |
| the same | `{"a": "x"}` | `invalid`, `invalid-arg` | `error`, `path_cycle` |
| `a: min(len([1, $.a]))` | `{}` | `incomplete` | `error`, `path_cycle` |
| `a: neq([[$.a]])` | `{"a": 5}` | `invalid`, `invalid-arg` | `error`, `path_cycle` |
| `a: when([$.a], 1, 2)` | `{"a": 2}` | `valid` | `error` in TypeScript, `valid` in Go |
| `a: nof(1, [$.a])` | `{"a": 5}` | `invalid`, `nof` | `error` in TypeScript, `invalid` in Go |

The cause is `ownRead`, in `ts/src/val/ConstraintVal.ts` and
`go/constraint.go`, which is new with #1328. It looks in a check for a
path to the check's own place. It stops at a map, but walks into a list.
The mend is to stop at a `ListVal` too, in both engines, with rows.

`a: neq([$.a])` is a true cycle, in every build and in evaluation. It has
to stay `path_cycle`.

The other line of work found this on 2026-12-27, and it was confirmed on
2026-12-28. Of its 160 documents TypeScript wrongly refuses 52 and Go 28.

## Landing #1328

1. Make the two mends on the landing branch, with rows that both engines
   answer alike.
2. Make [the changelog edits](#the-changelog-edits-it-needs) that go with
   the first.
3. Copy [the findings below](#findings-for-the-register) into
   `handover.md` on that branch. Say there why the numbers 356 to 399 are
   skipped: 356 to 365 are kept for `-d15`, and 366 to 399 for the other
   line of work, which also has items 54 to 69 of the settled choices.
4. Check it [as below](#checking-a-change-to-vet), and push.
5. Start `daily.yml` by hand on the landing branch. Only the daily run
   measures coverage, builds the proofs, and tests macOS and Windows. Its
   last run there was on 05fe1e13f: 15 jobs passed, three macOS jobs got
   no runner (finding 352 on that branch), and the coverage check failed
   on `ts/src/cursor.ts` lines 330 to 332 and
   `ts/src/val/CloseFuncVal.ts` line 94. Rows added since reach those
   lines by a local measurement that no CI run has confirmed. The
   branches in the lost mend were never measured.
6. Fast-forward `claude/happy-sagan-unfzdd` to the landing branch. Write
   the pull request's description anew, keep its `Closes` lines for
   #1275, #1289 and #1291, and mark it ready.
7. Answer the two open review threads, comments 5061933889 and
   5061933893. Commit e0570c9ad mends both. The two documents are
   `r: {a: integer, b: close(min(.a))}` with `{"r": {"b": "x"}}`, and
   `r: {c: min(.a)} & {a: integer}` with `{"r": {"c": "x"}}`. Both are
   `invalid` on the landing branch in both engines, with and without
   `--partial`, as on `main`.
8. Merge with a merge commit, once CI and the automatic review are
   through.

**Where to stop.** Since 2026-12-26 each new check has found another
family of documents, and most of them are as wrong in 0.77.1.
Recommended: hold #1328 only for what it answers worse than `main`, and
put the rest in the register.

## After #1328

1. **The definition's late rows**, `-d15`: 534 rows of
   `test/spec/def-path.tsv`, in a pull request of their own.
2. **Rulings 144 and 141**, by the other line of work. #1233 comes first.
   #1230 comes next, and settles findings 313, 354 and 355.
3. **Rulings 164, 168 and 169**: join `-r169j` and `-d16` with `main`,
   generate `def-path.tsv` again, and check them as #1328. One pull
   request carries the engines and the definition, and closes #1304 and
   #1315. Read the message of commit 3f70286f4 first. It says how each
   conflict was resolved, which answers move, and what wasn't checked,
   and it ends with four findings that still need numbers. The files
   under `/tmp` that it names are gone.
4. **Release 0.77.2**, when the maintainer says so.

## Questions for the maintainer

A to G were put on 2026-12-25. H is new. The items are those of
["Settled building rulings 151 to 169"](handover.md#settled-building-rulings-151-to-169).

| | Question | Recommended |
|---|---|---|
| A | May a use add a key to a sealed name that is an arm of a choice, or its default? `%Y = close() & {b: 1}` with `x: (%Y \| 2) & {c: 1}` gives both keys in the engines, and the definition refuses it (item 1) | yes: the definition moves |
| B | Does a check wait for a field that has a default? `lo: *1 \| integer` with `hi: min(.lo)` is an `error` in `vet`, even for `{"lo": 3, "hi": 4}`, which evaluates (item 20) | yes, in both engines |
| C | Do warnings under `vet --at '$.a'` name the anchored path, as refusals do? They say `$.old`, not `$.a.old` (item 14) | yes, in both engines |
| D | Does canon keep an arm that a refused argument spoils? `a: *1 \| when({x:}, 2)` prints as `{"a":*1}`, which generates where the source doesn't (item 6) | yes, as in 0.77.1 |
| E | Do calls wait in `vet` as checks do? `c: string` with `u: upper(.c)` is an `error` for `{"c": "a", "u": "A"}`, which evaluates (item 22) | yes, as a later change |
| F | May canon print a `super($.N)` that the source doesn't write? A test forbids it, so no row can hold such a print (item 32) | yes: the test allows it, and rows are added |
| G | Do the other 28 choices stay as built? They are items 2 to 35, without those above and without 26, which is no question | yes |
| H | Does evaluation follow `vet` where it can't make a check? Under a default it takes data that `vet` refuses. With the lost mend that was 17,260 of 323,450 generated documents | yes, with E, as one later change |

Items 36 to 53, on the landing branch, are choices made since 2026-12-25.
They haven't been put to the maintainer.

## Findings for the register

Both engines agree on each. All but 408 were asked again on 2026-12-28,
of 0.77.1, `main` and the landing branch. 400, 401, 403 and a part of 402
are new with #1328, so its changelog has to name what isn't mended.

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
     `$.x`. In more than half of what the lost mend leaves, the checked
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
     lost mend in. It says `invalid` for the document of 407. Of 1,603
     sampled cases it agreed with the landing branch on 1,167 and with
     `main` on 389.

Two entries that the landing branch has already need a change:

- **320**: its document answers as in 0.77.1 again, `incomplete` with no
  data and `valid` with `k` 2, in both engines.
- **355**: add that the search follows a path at most 100 keys down, as
  `docs/trust.md` says there.

## Checking a change to `vet`

[The testing page](../docs/contributing/testing.md) has the usual checks.
These found the defects above:

- **The sweep**, in `admin/scripts/vet-sweep/` on the landing branch, asks
  323,450 generated documents of `vet` and of evaluation. Its README has
  the commands. The four sets take about 8 minutes in Go and 40 in
  TypeScript. At 67a0006af the two engines gave the same verdicts and
  findings on every document.
- **The controls.** For each document of the sweep, write a second with
  `integer` in place of the check, so that `b: min(.a)` becomes
  `b: integer`. Leave out the bags `plain` and `oplain`, which have no
  check. List the documents that are `valid` where the control isn't, and
  compare the list with `main`'s. Key it on the set and the id together,
  since the third and fourth sets share ids. A control that is
  `disjunct_no_gen` says nothing: the check may be what picks the arm.
- **Both orders.** Ask each family again with its members, and its
  statements, in the other order.
- **Rows.** `ts/test/veteval.test.ts` and `go/veteval_test.go` ask each
  `vet` row of evaluation too.
  - Write a new row's data as statements, `x: {a: 1, b: 2}`, and not as
    JSON. With JSON data the test skips a row that holds `$.`, and fails
    once a quarter of the rows are skipped. With JSON data it also refuses
    a schema that declares a name, as `alias_not_toplevel`.
  - Where `vet` and evaluation part, use a `verdict` row, and a `vet` row
    under `partial`. The test asks neither.

`ts/` has no lock file, so its dependencies install with `npm install`.

## Appendix: the lost mend

It passed the row files and both `vet` against evaluation tests in both
engines. The code below is from notes and hasn't been compiled since.
Names and places are those of 67a0006af.

### The code

**`go/pref.go`.** `liftAlone` becomes `ownAlone`: the same body, but it
returns `own` and not its lift. `liftOpen` goes. `parentArm` becomes:

```go
func (p *PrefVal) parentArm(ctx *Ctx) Val {
	// Under vet it's read as written, as evaluation reads it: a check that waits would leave it unread.
	awaits := ctx.awaits
	ctx.awaits = false
	own := p.ownAlone(ctx)
	ctx.awaits = awaits
	if nil != own && !awaits {
		return unite(ctx, unprobe(superOf(cp(p.path), own)), clonePath(p.superpeg, cp(p.path)))
	}
	if nil == own {
		if own = p.own(ctx); nil == own {
			own = p.lone()
		}
	}
	// Under vet a call around a bag stays unmade while a check in it waits, so each is opened wherever it stands.
	lift := liftBy(ctx, awaits, cp(p.path), instanceClone(own, cp(p.path)))
	return unite(ctx, unprobe(lift), clonePath(p.superpeg, cp(p.path)))
}
```

**`go/func.go`.** The body of `superOf` becomes `liftBy(ctx *Ctx, deep
bool, path []string, v Val) Val`, and `superOf(path, v)` calls
`liftBy(nil, false, path, v)`. With a `ctx`, each call around a map or
list is opened as the data would open it. `deep` opens those inside a
map, a list or a choice too. In `liftBy`:

- it starts with `in := ctx`, and `in = nil` where `deep` is false
- members, elements and arms lift with `liftBy(in, deep, …)`, and a
  `PrefVal` with `liftBy(ctx, deep, path, tv.peg)`
- the `ConjunctVal` case starts with:

  ```go
  if nil != ctx && (deep || !slices.ContainsFunc(tv.peg, awaitedCheck)) {
  	var out Val = top()
  	for _, term := range tv.peg {
  		if !awaitedCheck(term) {
  			out = unite(ctx, out, liftBy(ctx, deep, path, term))
  		}
  	}
  	return out
  }
  ```

- the call case becomes:

  ```go
  case *FuncVal, *PlusOpVal:
  	if _, call := v.(*FuncVal); call && nil != ctx {
  		opened := openWrap(ctx, path, v, true)
  		f, unmade := opened.(*FuncVal)
  		if !unmade {
  			return liftBy(in, deep, path, opened)
  		}
  		// A wrapper still unmade around a starred value lifts as that value does, and a mark as what it marks.
  		if wrapperFuncs[f.name] && 0 < len(f.peg) {
  			_, starred := f.peg[0].(*PrefVal)
  			if starred || deep && "close" != f.name && "open" != f.name {
  				return liftBy(ctx, deep, path, f.peg[0])
  			}
  		}
  		// A maybe() still to be made lifts as what it reads.
  		if deep && "maybe" == f.name && 1 == len(f.peg) {
  			if read := trialUnify(ctx, instanceClone(f.peg[0], cp(path)), top()); nil != read {
  				return liftBy(ctx, deep, path, read)
  			}
  		}
  		return liftAt(path, opened, top())
  	}
  	return liftAt(path, v, top())
  ```

**`go/ref.go`.** In `liftCopy`, the seal goes through a `maybe()`. This
one moves evaluation too:

```go
if typed {
	// A maybe() still to be made is its argument once it is, so the seal goes there.
	sealed := out
	for fv, ok := sealed.(*FuncVal); ok && "maybe" == fv.name && 1 == len(fv.peg); fv, ok = sealed.(*FuncVal) {
		sealed = fv.peg[0]
	}
	sealTree(sealed, true, false, false)
}
```

**`ts/src/val/PrefVal.ts`.** `liftAlone` becomes `ownAlone(ctx)`, which
returns `read`. `liftOpen` goes, and the import of `awaitedCheck` with it.
`parentArm` becomes:

```ts
const opener = (ctx: AontuContext, deep: boolean) => ({
  deep,
  wrap: (v: Val) => openWrap(ctx, v, true),
  meet: (a: Val, b: Val) => unite(ctx, a, b, 'pref/lift'),
  read: (v: Val) => trialUnify(ctx, placed(v, ctx, v.path), top()),
})

private parentArm(ctx: AontuContext): Val {
  const space = placed(this.superpeg, ctx, this.path)
  const own = this.ownAlone(ctx.awaits ? ctx.asWritten() : ctx)
  if (undefined !== own && !ctx.awaits) {
    return unite(ctx, unprobe(superOf(ctx, own)), space, 'pref/lift')
  }
  const lone = own ?? this.readAlone(ctx) ?? this.alone ?? prefInnerPeg(this)
  return unite(ctx, unprobe(superOf(ctx, placed(lone, ctx, this.path), opener(ctx, true === ctx.awaits))), space, 'pref/lift')
}
```

**`ts/src/val/SuperFuncVal.ts`.** `superOf(ctx, v, opens?: Opener)`, with
`type Opener = { deep: boolean, wrap: (v: Val) => Val, meet: (a: Val, b:
Val) => Val, read: (v: Val) => Val | undefined }`. It starts with `const
inner = true === opens?.deep ? opens : undefined`, which it passes on to
members, elements and arms. A default passes `opens` on. The file imports
`WRAPPERS` beside `awaitedCheck`. Before the rules for a meet and for a
call:

```ts
if (undefined !== opens && true === v.isConjunct && (opens.deep || !v.peg.some(awaitedCheck))) {
  return v.peg.filter((t: Val) => !awaitedCheck(t))
    .reduce((out: Val, term: Val) => opens.meet(out, superOf(ctx, term, opens)), top())
}

if (true === v.isFunc && undefined !== opens) {
  const opened: any = opens.wrap(v)
  if (true !== opened.isFunc) {
    return superOf(ctx, opened, inner)
  }
  // A wrapper still unmade around a starred value lifts as that value does, and a mark as what it marks.
  const name = opened.funcname()
  if (WRAPPERS.has(name) && 0 < opened.peg.length &&
    (true === opened.peg[0].isPref || (opens.deep && 'close' !== name && 'open' !== name))) {
    return superOf(ctx, opened.peg[0], opens)
  }
  // A maybe() still to be made lifts as what it reads.
  const read = opens.deep && true === opened.isMaybeFunc && 1 === opened.peg.length ?
    opens.read(opened.peg[0]) : undefined
  return undefined === read ? opened.place(top()) : superOf(ctx, read, opens)
}
```

**`ts/src/val/SealVal.ts`.** In `liftCopy`:

```ts
if (typed) {
  // A maybe() still to be made is its argument once it is, so the seal goes there.
  let sealed: any = out
  for (; true === sealed.isMaybeFunc && 1 === sealed.peg.length; sealed = sealed.peg[0]) { }
  sealTree(sealed, true)
}
```

### The documents and what they answered

`MM` stands for `must(min(.a), "m")`. The last column is evaluation on the
landing branch, which takes most of these. 0.77.1 and `main` agree on
every line.

| Schema | Data | 0.77.1 | With the mend | Evaluation |
|---|---|---|---|---|
| `x: *{k: *close({a: integer, b: min(.a)})}` | `{"x":{"k":5}}` | `valid` | `invalid`, `empty` at `$.x` | takes it |
| `t: type({a: integer, b: MM})`, `x: *close($.t)` | `{"x":{"a":"s","b":2}}` | `valid` | `invalid`, `no_scalar_unify` at `$.x.a` | takes it |
| `%N = *close({a: integer, b: min(.a)})`, `x: *%N` | `{"x":{"a":1,"b":2,"c":1}}` | `valid` | `invalid`, `empty` at `$.x` | takes it |
| `t: type(close({a: integer, b: MM}))`, `x: *$.t` | `{"x":5}` | `valid` | `invalid`, `map` at `$.x` | takes it |
| `x: *(close({a: integer, b: MM}) & {a: integer})` | `{"x":5}` | `valid` | `invalid`, `empty` at `$.x` | takes it |
| `x: *{k: *type({a: integer, b: min(.a)})}` | `{"x":{"k":"s"}}` | `valid` | `invalid`, `empty` at `$.x` | takes it |
| `%N = *deprecate([integer, min(.0)])`, `x: *%N` | `{"x":[1,2,3]}` | `valid` | `invalid`, `empty` at `$.x` | takes it |
| `x: *hide({a: integer, b: MM})` | `{"x":{"a":"s","b":2}}` | `valid` | `invalid`, `no_scalar_unify` at `$.x.a` | takes it |
| `u: type({a: integer, b: MM})`, `x: *hide($.u)` | `{"x":{"a":1,"b":2,"c":1}}` | `valid` | `invalid`, `closed` at `$.x.c` | takes it |
| `x: *{k: *hide({a: integer, b: min(.a)})}` | `{"x":{"k":5}}` | `valid` | `invalid`, `empty` at `$.x` | takes it |
| `x: *{k: close({a: integer, b: integer & min(.a)})}` | `{"x":{"k":5}}` | `error`, `invalid-arg` at `$.x.k.b` | `invalid`, `empty` at `$.x` | takes it |
| the same | `{"x":{"k":{"a":3,"b":1}}}` | the same `error` | `valid` | takes it |
| `u: type({a: integer, b: min(.a)} \| string)`, `x: *{k: close($.u) & {a: integer}}` | `{"x":{"k":"s"}}` | `valid` | `invalid`, `empty` at `$.x` | refuses it |
| `u: type([integer, min(.0)] \| {z: integer})`, `x: *{k: maybe($.u)}` | `{"x":{"k":[1]}}` | `invalid`, `empty` at `$.x` | the same | refuses it |
| `t: type(maybe({a: integer, b: min(.a)}))`, `x: $.t` | `{"x":{"a":1,"b":2,"c":1}}` | `invalid`, `closed` at `$.x.c` | the same | refuses it |
| the same with `b: integer & min(.a)` | the same | `error`, `invalid-arg` at `$.t.b` | `invalid`, `closed` at `$.x.c` | refuses it |
| the same with `b: MM` | the same | `valid` | `invalid`, `closed` at `$.x.c` | **takes it, and refuses it with the mend** |
| the same with `b: min(.a), d?: max(.b)` | the same | `valid` | `invalid`, `closed` at `$.x.c` | **the same move** |
| the same with `a: *1 \| integer, b: min(.a)` | the same | `error`, `invalid-arg` at `$.t.b` | the same | **the same move** |
| `t: type(maybe([integer, must(min(.0), "m")]))`, `x: $.t` | `{"x":[1,2,3]}` | `valid` | `invalid`, `closed` at `$.x.2` | **the same move** |

The 67 rows for `vet.tsv` held these and their neighbours: the same maps
with data that fit, as a member, behind a name or a path, narrowed by a
second map, and as lists with an element more or fewer.

The ten rows for `seal.tsv`, for the seal through a `maybe()`, in the
file's own form with `\n` for a line break:

| Name | Mode | Source | Expected |
|---|---|---|---|
| `type-instance-behind-maybe-is-closed` | `errc` | `T: type(maybe({a: integer, b: min(.a)}))\nx: $.T & {a: 1, b: 2, c: 1}` | `closed` |
| `…-with-a-must-is-closed` | `errc` | `T: type(maybe({a: integer, b: MM}))\nx: $.T & {a: 1, b: 2, c: 1}` | `closed` |
| `…-with-two-checks-is-closed` | `errc` | `T: type(maybe({a: integer, b: min(.a), d?: max(.b)}))\nx: $.T & {a: 1, b: 2, c: 1}` | `closed` |
| `…-with-a-check-over-a-default-is-closed` | `errc` | `T: type(maybe({a: *1 \| integer, b: min(.a)}))\nx: $.T & {a: 1, b: 2, c: 1}` | `closed` |
| `…-is-closed-below` | `errc` | `T: type(maybe({a: integer, b: {c: must(min(..a), "m")}}))\nx: $.T & {a: 1, b: {c: 2, e: 1}}` | `closed` |
| `…-of-a-list-is-closed` | `errc` | `T: type(maybe([integer, must(min(.0), "m")]))\nx: $.T & [1, 2, 3]` | `closed` |
| `…-as-a-member-is-closed` | `errc` | `T: type(maybe({a: integer, b: MM}))\nx: {k: $.T} & {k: {a: 1, b: 2, c: 1}}` | `closed` |
| `type-instance-behind-two-maybes-is-closed` | `errc` | `T: type(maybe(maybe({a: integer, b: MM})))\nx: $.T & {a: 1, b: 2, c: 1}` | `closed` |
| `…-that-fits` | `gen` | `T: type(maybe({a: integer, b: MM}))\nx: $.T & {a: 1, b: 2}` | `{"x":{"a":1,"b":2}}` |
| `…-of-nothing-is-open` | `gen` | `T: type(maybe($.gone))\nx: $.T & {a: 1}` | `{"x":{"a":1}}` |

`…` stands for `type-instance-behind-maybe`.

### The changelog edits it needs

All in the entry "`vet` lets a check wait for the data" of
`CHANGELOG.md` on the landing branch:

- Take out the paragraph that says a `type()` around a `maybe()` doesn't
  seal the map through a path. With the mend it does.
- Add the documents above that go from `valid` to `invalid` to the table
  that ends with "Evaluation takes each of these still".
- Add the document that goes from `error` to `invalid` and `valid` to the
  table before that one.
- Add the form through a path, `close($.u) & {a: integer}`, to the
  paragraph on a member that is a sealed choice.
- Name the four documents marked in the table above, which evaluation
  took in 0.77.1 and refuses with the mend.
- Name findings 400 to 403 as answers that are worse than 0.77.1's, for
  as long as they stand.
