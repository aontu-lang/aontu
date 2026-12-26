# The lang refinement plan

**Status:** Ruled, 2026-11-22. Part 1's thirteen questions were put to
the maintainer on 2026-11-21, and each has its ruling beside it and in
[The rulings](#the-rulings): all five built-ins are adopted. Parts 2
to 7 were added that day and ruled that day: questions 14 to
29 have their rulings beside them and in
[The rulings on parts 2 to 7](#the-rulings-on-parts-2-to-7). Part 5,
OpenAPI, is deferred. Parts 8 to 11 take in the open issues, and
their questions, 30 to 51, were ruled on 2026-11-21 and 2026-11-22:
[The rulings on parts 8 to 11](#the-rulings-on-parts-8-to-11). Nothing
is scheduled. An adopted built-in becomes a phase of a gap document
under `sketch/capability-review/` and a row of the register, under
the same-commit rule
([capability-review.md](../docs/contributing/capability-review.md)).
The rulings here are numbered within this plan. A decision of the
definition has its own number, in section 7 of
[DEFINITION.0.md](DEFINITION.0.md), and is cited as one.
**Basis:** [CUE-COMPARISON.0.md](CUE-COMPARISON.0.md), which compares
aontu with CUE v0.17.1 and v0.18.0-rc.4, and its section
[What comprehensions do that the built-ins do not](CUE-COMPARISON.0.md#what-comprehensions-do-that-the-built-ins-do-not).
**Formerly:** `CUE-COMPARISON-PLAN.0.md`, "A plan from the CUE
comparison". The maintainer renamed it on 2026-11-21.
**Scope:** Eleven parts, listed under [The parts](#the-parts). Part 1
is what gives aontu the functionality that comprehensions give CUE.
Parts 2 to 7 take six more of the comparison's findings. Parts 8 to 10
answer three issues that ask for something new, and part 11 places
every open issue. Input and output have a note and rulings of their
own, [IO-FORMATS.0.md](IO-FORMATS.0.md). The rest is listed under
[What stays outside](#what-stays-outside).
**Handover:** where the work stood on 2026-11-27, after LS3, what waits
on whom, and what was learned, is in
[`admin/handover.md`](../admin/handover.md).

Every example below was run. The CUE code ran through `cue` v0.17.1 and
v0.18.0-rc.4, and the code under "aontu today" through both engines at
`main` (`967c5f3` for part 1, `7da884f` for parts 2 to 7). Each pair
gave the same answer, which is printed once. Code under "aontu,
proposed" is a proposal and doesn't give its answer today. Each
proposed line was run as well, to see what it does now. Of part 1's,
twelve are refused: as `unknown_function`, as `func_arity` for a third
argument to `pack`, or as `invalid-arg`, `each_data` or
`listval_no_gen` where the unknown call is an argument. One evaluates
and answers an empty list, because an unknown call in a `filter`
condition is silent today
([#870](https://github.com/aontu-lang/aontu/issues/870)). Parts 2 to 7
say beside each proposed line what it does today.

## The parts

| Part | Subject | Tasks | Questions |
|---|---|---|---|
| 1 | What comprehensions give: five built-ins, the defects on their routes, the rows that pin today's routes, and a guide to the idioms. It runs from [What is missing](#what-is-missing) to [Done when](#done-when) | C0 to C8 | 1 to 13, ruled |
| 2 | [The guide for CUE users, and the comparison's examples](#part-2-the-guide-for-cue-users-and-the-comparisons-examples) | CG1 to CG5 | 14, 15, ruled |
| 3 | [The language server](#part-3-the-language-server) | LS1 to LS9 | 16, 17, ruled |
| 4 | [A short form for a key pattern](#part-4-a-short-form-for-a-key-pattern) | KP1, KP2 | 18, 19, ruled |
| 5 | [OpenAPI](#part-5-openapi) | OA1 to OA6, deferred | 20, 21, ruled |
| 6 | [Host values on the command line](#part-6-host-values-on-the-command-line) | HV1 to HV4 | 22 to 24 and 29, ruled |
| 7 | [Binary types: bytes, sized numbers and multipliers](#part-7-binary-types-bytes-sized-numbers-and-multipliers) | BT1 to BT5 | 25 to 28, ruled |
| 8 | [Root path references](#part-8-root-path-references), issue #884 | RP1 to RP5 | 34 to 36, ruled |
| 9 | [Language versions](#part-9-language-versions), issue #881 | LV1 to LV5 | 37, ruled |
| 10 | [More scalar types](#part-10-more-scalar-types), issue #886 | ST1 to ST7 | 30 to 33 and 51, ruled |
| 11 | [The open issues](#part-11-the-open-issues), all 136 of them | IS1 to IS3 | 38 to 50, ruled |

One task came before the rest of parts 2 to 7. **P0** put their
questions to the maintainer and recorded each ruling beside its
question, as C0 did for part 1. It was done on 2026-11-21, so no task
below waits on a ruling. The parts' tasks are ordered together under
[The order across parts](#the-order-across-parts).

### The rulings on parts 2 to 7

Ruled by the maintainer on 2026-11-21. Of the first fifteen, eleven
follow the recommendation. Two do not: on question 23 the
recommendation was to accept, and on 26 it was `esc` and `usc`. Two,
20 and 21, defer part 5. Question 29 was put after the ruling on 23,
which raised it, and follows the recommendation.

| | Question | Ruling |
|---|---|---|
| 14 | Whether CI runs CUE | yes: the daily workflow, with two pinned binaries |
| 15 | A CUE answer that moves | a move in the release fails the daily run, and a move in the candidate is reported |
| 16 | The language server across files | it answers from the evaluation it already runs |
| 17 | What rename refuses | the whole rename, naming the site, and it edits only files under the workspace root |
| 18 | The short form for a key pattern | a call, `keyed(p, t, e?)` |
| 19 | A seal and a patterned key | unchanged: the short form means exactly the guarded spread |
| 20 | How far OpenAPI goes | deferred: OpenAPI is to be added separately |
| 21 | The export to OpenAPI 3.0 | deferred with it |
| 22 | The options for host values | `--var` reads aontu source, `--var-text` reads text, and `--vars` reads a file |
| 23 | A `--var` that no document reads | refused, as a usage error |
| 24 | Pinning under bindings | `hash` and `breaking` take the options, and `publish` and the package verbs refuse them |
| 25 | Bytes | text in a named encoding, and no kind. Changed by ruling 30: bytes are a type |
| 26 | Where the encodings are spelled | two built-ins, `encode(s, name)` and `decode(t, name)` |
| 27 | Sized numbers | a bundled model, `@"aontu:num"` |
| 28 | Multipliers | not adopted |
| 29 | A key of a `--vars` file that no document reads | accepted |

Two rulings touch a decision that
[G1](capability-review/g1-constraint-algebra.md) records, and G1 now
points at each. Ruling 18 takes up N3, which G1 holds as deferred, and
that record changes when KP1 lands. Ruling 27 keeps G1's decision on
sized kinds, since a bundled model adds no keyword.

### The rulings on parts 8 to 11

Ruled by the maintainer in six rounds, 30 to 33 on 2026-11-21 and 34
to 51 on 2026-11-22. Seventeen follow the recommendation. Four do
not: 32, 34, 41 and 51. On 31 all three groups offered were taken,
where two were recommended.

| | Question | Ruling |
|---|---|---|
| 30 | Bytes, under issue #886 | a type made by a call, which changes ruling 25 |
| 31 | Which scalar types first | dates and times, `semver`, and five identifiers, with bytes |
| 32 | A new type's kind | the bare word, as `path` is, from a file's version on |
| 33 | A string from data | strict, as `path` is: no string becomes one |
| 34 | How `$` changes in existing files | in every file at once, with a lint |
| 35 | A captured path in an included file | it generates the global address |
| 36 | A file's names when it is included under a key | the file is whole |
| 37 | A file with no version annotation | read as the last version before annotations |
| 38 | An unknown call inside a trial | refused wherever it stands |
| 39 | A default inside a map, read by a trial | the value the member generates |
| 40 | A fallback for an absent field | `maybe(v, fallback)` |
| 41 | Markdown conventions for `esc` and `usc` | `md`, `mdcell` and `mdcode` |
| 42 | The definition's decision 74 | the whole argument admits nothing, and the definition moves |
| 43 | The definition's decision 76 | the path reads the field as the data settles it |
| 44 | A key that holds a dot, in an address | a quoted segment |
| 45 | `*(` before a literal map or list | a preference |
| 46 | A generator over the bag that holds it | it reads the bag where no cycle is read |
| 47 | A file that is not valid UTF-8 | refused |
| 48 | A relation's template in a copy | one form wherever it is copied |
| 49 | A set of names written without commas | read as the comma form |
| 50 | Eight small questions, and the site of an included value | the repository's standing rules, and `resolve` as the headline of #313 |
| 51 | A bare word that is both a name and a kind | the name is quoted in a file of the new version |

Ruling 30 changes ruling 25 of this plan. Ten of these rulings are
rules of the language, and each is a decision of the definition too,
entered there on 2026-11-22: rulings 42 and 43 are its decisions 74
and 76, and rulings 38, 39 and 44 to 49 are its decisions 77 to 84,
in that order, entered by IS2 of part 11.

## What is missing

A CUE comprehension binds names: the member, its key or position, and
every name of a clause outside it. Each can be used in the body and in
the key of what the body makes. aontu's generators bind less:

| A comprehension has | aontu has today | So this takes a construction |
|---|---|---|
| a field of the member, `x.port` | `_`, the member whole; only an `emit` body reads a field, as `.port` | a projection that keeps its keys, a condition over two fields |
| a member by a computed key, `teams[s.team]`, `ys[i]` | paths whose steps are written, or named by a host variable | a lookup, a pairing by position |
| a computed key, `(x.name): …` | `pack`, keyed by its data's own keys or strings | a map keyed by a field, a prefix, two fields |
| the position as a number, `for i, x in xs` | `key()`, the position as text | an offset, a neighbour, a slice, a reversal |
| a loop over a number, `list.Range(0, n, 1)` | generators over bags that exist | no spelling at all |
| an outer clause's names in an inner clause | the nearest generator's `_` only | an inner loop that reads the outer member |

Five additions close the six rows. None is a keyword, a token or a
function a document defines.

## The decisions this plan keeps

| Decision | Recorded in | What it means here |
|---|---|---|
| No comprehension keywords, no computed-key syntax, no string interpolation | the boundary of [G8](capability-review/g8-generation.md) | each addition is a built-in, or an argument of one |
| No user-defined functions | G8, option D | nothing here names a function in a document |
| Evaluation terminates, and exhaustion is a coded error, never a truncation | [the trust contract](../docs/trust.md), clause 2 | a loop driven by a number needs a budget and a code |
| Generated children are keyed by data, not by position | G8's survey of Terraform's `count` | a computed key reads a field of the data; a position as a number is for a list's elements |
| The call surface is declared | [ADR-017](../ADR.md#adr-017--the-builtin-call-surface-is-declared-parsed-by-both-ports) | each addition is one line of `test/spec/signature.tsv` |
| Both ports, shared rows, and one definition | [ADR-001](../ADR.md#adr-001--typescript-and-go-stay-at-full-parity-driven-by-a-shared-spec), [ADR-002](../ADR.md#adr-002--test-coverage-stays-at-100--in-both-implementations) | a task is done when both engines pass rows that the parity probe wrote, and `spec/` states the meaning |
| A ruling comes before the code | [`admin/issue-plan.md`](../admin/issue-plan.md) | task C0 |

Two of the additions reopen questions that G8 recorded. Its question on
keying `pack` over a list of maps was settled as a refusal, with "add a
key-selector argument" the option not taken: C2 asks for that argument.
Its question on `_` under nesting left "an explicit depth argument
mirroring `key(n)`" open as an additive option: C5 is that option.

## The rulings

Ruled by the maintainer on 2026-11-21. Twelve follow the
recommendation. Question 4 does not: the recommendation was a miss,
and the ruling counts from the end.

| | Question | Ruling |
|---|---|---|
| 1 | The name of the lookup | `at` |
| 2 | A member that isn't there | refused as `no_path`, and absent under `maybe` |
| 3 | A marked member | read, as a path reads it |
| 4 | An index from the end | it counts from the end: `at(xs, -1)` is the last member |
| 5 | G8's settled question on keying `pack` | reopened: `pack` makes each child's key |
| 6 | The spelling of the key | an optional third argument |
| 7 | What the key template may read | `_` and `key(0)` only |
| 8 | The key's kind | a string only |
| 9 | A position as a number | `index(up?)` |
| 10 | A counted loop | `range(n)`, under a new budget |
| 11 | The budget | `trust.budget.range`, 100000 unless a host raises it, and `range_budget` past it |
| 12 | G8's open question on nesting | `_` stays innermost, and `outer(up?)` is added |
| 13 | What counts as a level | every construct that binds `_` |

Three rulings change a decision on record, and each lands with the
record it changes: ruling 5 reverses the refusal that G8 settled,
rulings 10 and 11 add a budget to clause 2 of the trust contract, and
ruling 2 has `maybeOf` in the definition count `at` as a reference.

## The tasks

Sizes use the register's scale: S, M and L.

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| C0 | Put the thirteen questions below to the maintainer, and record each ruling | ruling | nothing | S |
| C1 | `at(d, ...k)`: the member of a bag at a key or a position | built-in | C0 | M |
| C2 | `pack(d, t, k)`: a third argument that makes each child's key | built-in | C0, C1 | M |
| C3 | `index(up?)`: a position as an integer | built-in | C0 | S |
| C4 | `range(n)`: a loop driven by a number, under a budget | built-in | C0 | S |
| C5 | `outer(up?)`: the member of an enclosing generator | built-in | C0, C1 | M |
| C6 | Fix the five defects on these routes: [#754](https://github.com/aontu-lang/aontu/issues/754), [#850](https://github.com/aontu-lang/aontu/issues/850), [#868](https://github.com/aontu-lang/aontu/issues/868), [#870](https://github.com/aontu-lang/aontu/issues/870), [#871](https://github.com/aontu-lang/aontu/issues/871) | fix | nothing | M |
| C7 | Pin today's routes as shared rows, so each addition is held to the answer its route gives now | guard | nothing | S |
| C8 | A how-to guide that maps each comprehension idiom to aontu, every entry executed | docs | C7 | M |

C0 was done on 2026-11-21, so C1 to C5 no longer wait on it. C6 and
C7 needed no ruling. C1 comes first among the built-ins, because C2
and C5 are written with it.

### What a built-in task delivers

Each of C1 to C5 lands as one change that holds all of these:

- its line in `test/spec/signature.tsv`, and the copies `make sig`
  writes;
- the built-in in both engines, with the hints for its refusals;
- its name in the four published grammars under `grammar/`, and the
  copies the build makes of them;
- its entry in the language reference, the functions table that is
  generated from the signature, and both language servers' rosters;
- its meaning in the definition under `spec/`, with the generated rows
  that hold both engines to it;
- shared rows written by the parity probe, the row of each route it
  replaces among them (C7);
- a row in `test/spec/errcodes.tsv` for each new code;
- its row in the progress register, and the changelog.

## C1: the member at a key or a position

**Proposed:** `at(d: map|list, ...k: (string|integer)) : any`

`at(d, k)` reads what a path step reads: in a map the member under the
key `k` spells, in a list the member at the index it spells. More keys
step further, so `at(d, a, b)` is `at(at(d, a), b)`. Each key is read
as its value, so it can be computed: a relative path, `key()`, a sum,
another `at`. The answer is a copy, as a reference's is. A step that
names nothing is refused as a path's is. `maybe` forgives a reference
at the top of its argument and no call, so `maybe(upper($.gone))` is
`no_path` today. `at` counts as a reference there, and `maybe(at(…))`
is absence where a step names nothing. A negative position counts
from the end of a list, which a path step does not: `at(xs, -1)` is
the last member, and a position before the first member or past the
last names nothing.

This one built-in is both a field of the member, `at(_, port)`, and a
lookup, `at($.teams, .team)`.

### A field of each member, keys kept

CUE:

```cue
svc: {
	a: {port: 1, cfg: {x: 1}}
	b: {port: 2, cfg: {x: 2}}
}
ports: {for k, v in svc {(k): v.port}}
cfgs: {for k, v in svc {(k): v.cfg}}
```

aontu today. A number is unwrapped by an aggregate, and a record takes
a checked link with a built address:

```aontu
svc: {
  a: { port: 1, cfg: { x: 1 } }
  b: { port: 2, cfg: { x: 2 } }
}
ports: pack($.svc, sum(pick([_], port)))
cfgs: pack($.svc, {})
links: hide(emit(pack($.svc, _ & { id: key() }), {
  match: any
  body: [relate(.cfg) & path("$.cfgs." + .id)]
}))
```

Both answer:

```json
{ "ports": { "a": 1, "b": 2 }, "cfgs": { "a": { "x": 1 }, "b": { "x": 2 } } }
```

aontu, proposed:

```aontu
ports: pack($.svc, at(_, port))
cfgs: pack($.svc, at(_, cfg))
```

This closes [#861](https://github.com/aontu-lang/aontu/issues/861).

### A lookup by a field of the member

CUE:

```cue
teams: {core: {email: "core@x"}, web: {email: "web@x"}}
svc: {a: {team: "core"}, b: {team: "web"}}
owners: {for k, s in svc {(k): teams[s.team].email}}
```

aontu today. Each team is stamped with its own key, a `filter` finds
it by a climb of three dots, and `join` unwraps the one answer:

```aontu
teams: { core: { email: "core@x" }, web: { email: "web@x" } }
svc: { a: { team: core }, b: { team: web } }
tst: hide(pack($.teams, _ & { id: key() }))
svc: &: { owner: join(pick(filter($.tst, { id: ...team }), email)) }
owners: pack($.svc, join(pick([_], owner)))
```

Both answer:

```json
{ "owners": { "a": "core@x", "b": "web@x" } }
```

aontu, proposed:

```aontu
owners: pack($.svc, at($.teams, at(_, team), email))
```

### A condition over two fields, and two lists paired by position

CUE:

```cue
xs: [{a: 3, b: 1}, {a: 1, b: 2}]
big: [for x in xs if x.a > x.b {x.a}]

ks: ["a", "b"]
ys: [1, 2]
pairs: [for i, x in ks {k: x, y: ys[i]}]
```

aontu today. The condition needs a derived field, and the pairing a
stamp and a `filter` by `key(3)`:

```aontu
xs: [{ a: 3, b: 1 }, { a: 1, b: 2 }]
tmp: hide(each($.xs, _ & { d: sub(.a, .b) }))
big: pick(filter($.tmp, { d: above(0) }), a)

ks: [a, b]
ys: [1, 2]
yi: hide(each($.ys, { i: key(), y: _ }))
pairs: each($.ks, { k: _, y: sum(pick(filter($.yi, { i: key(3) }), y)) })
```

Both answer:

```json
{ "big": [3], "pairs": [{ "k": "a", "y": 1 }, { "k": "b", "y": 2 }] }
```

aontu, proposed:

```aontu
big: pick(filter($.xs, { a: above(at(_, b)) }), a)
pairs: each($.ks, { k: _, y: at($.ys, key()) })
```

### Questions for the ruling

1. **The name.** Ruled 2026-11-21: `at`. It is short, and no document
   uses it as a call. `member` and `get` were the others; `get` is
   already two verbs of the command line.
2. **A member that isn't there.** Ruled 2026-11-21: refused as
   `no_path`, and absence under `maybe`, as a path is. That makes `at`
   a reference under `maybe`'s rule, which `maybeOf` in the definition
   then says. The other reading was absence outright.
3. **A marked member.** Ruled 2026-11-21: `at` reads a `hide()` or
   `type()` member as a path does. The other reading skipped it, as a
   bag reader does.
4. **An index from the end.** Ruled 2026-11-21: it counts from the
   end, so `at(xs, -1)` is the last member and `at(xs, -2)` the one
   before it. The recommendation was the other reading, a miss as the
   path `$.xs.-1` is today. A position further back than the first
   member is still a miss.

Progress on 2026-11-27. C1 is built in both engines. `at(d, ...k)`
steps as a path steps and copies the member as a reference does, its
marks cleared and a type's copy sealed, through `liftCopy`, which the
reference's copy now shares. The three spellings proposed above for a
field of each member and for a lookup are the ones both engines answer;
the pairing by position answers as proposed. Five things the rulings
left open were settled in the building, and each is the maintainer's to
change:

- The signature is `at(d: map|list, ...k: string|integer) : any`. The
  parenthesised group proposed above doesn't parse, since a group's
  member is one word, and the rest slot written as `neq`'s is means the
  same.
- A key of another kind is `func_arg`, the signature gate's code, read
  off the rest slot the gate stops at; no code is added. A choice of
  keys such as `*a | b` is refused with it too, where the gate lets a
  choice through to a fixed slot.
- Only an integer counts from the end. A string names a position as a
  path segment does, in canonical digits, so `at(xs, "-1")` and
  `at(xs, "01")` name nothing.
- Under `maybe`, a miss of a step and a miss of the data are absence,
  `maybe(at($.gone, a))` as `maybe($.gone.a)` is; a key that is itself a
  reference naming nothing is still `no_path`, as `maybe(upper($.gone))`
  is.
- `key()` reads the level it reads anywhere: at the top of a `pack`
  template it is the template's own key, so the lookup by the member's
  key is written in a map, `{v: at($.m, key())}`, or as `key(0)`.

The condition over two fields doesn't answer as proposed. In
`filter($.xs, {a: above(at(_, b))})` the bound's argument holds the
hole, and in the trial it reads nothing, in either engine, so the
condition keeps no member, the answer k4 pins. `above(sum(pick([_], b)))`
does the same, and a `match` whose pattern is such a bound never
resolves. In TypeScript the fill of the hole doesn't reach a bound that
waits on its argument (`rebuild` in `ts/src/val/PlaceVal.ts` leaves the
bound's `pending` arguments as they were); the Go cause isn't traced.
It is not filed. The direct spelling is a `match` over
the difference,
`each($.xs, match(sub(at(_, a), at(_, b)), above(0), at(_, a), maybe($.none)))`,
and a row pins the silent answer beside it. `at($.xs, -1, -1)` overflows
the TypeScript stack, the parser defect IS3 holds, where Go answers;
`at(at($.xs, -1), -1)` answers in both.

Review then found that a lookup a reference copied before it answered
never answered in TypeScript, `b: at($.a, y)` with `c: $.b` where `a.y`
is the relative read `.x`. The waiting call held its driven bag, and the
copy moved the bag's `.x` to read from `c`. A waiting `at` now keeps the
arguments it was written with, as Go's does; ten rows hold it. `pick`
and the folds share the defect in TypeScript, `b: pick([$.a], y)` with
`c: $.b` answering a residue where Go answers, and it is not filed.
Ruling 56's second defect, fixed on 2026-11-30 in both engines: the
list `pick` or `sort` answers, copied whole into a template,
`out: each([1, 2], {v: $.b})` with `b: pick([$.a], y)`, was `no_path`
where the path twin `b: [$.a.y]` generates. Each member kept the
relative read it was answered from, `.x`, and the copy read it again
where the member landed. A member a fold answers is now a value read,
as a reference's copy is, its own relative reads left where it was read
(`foldMember` in `ts/src/val/AggFuncVal.ts` and `go/agg.go`). The
`-copied-list-into-each` rows of `test/spec/agg.tsv` and
`test/spec/sort.tsv` now generate, beside the path twin and a climb out
of the member, which names nothing in both, as in the twin.

The rows are the 115 of `test/spec/at.tsv`, and the eight `-at` rows of
`test/spec/comprehension.tsv`, one beside each of k4, k5, k18 to k21,
k33 and k37. The definition is owed: no Lean toolchain was installed
where it was built, so `at` has no meaning under `spec/`, and `maybeOf`
doesn't yet count it as a reference, as ruling 2 asks.

The definition is built, on 2026-11-27, and the owed definition is
paid. `at` is `Fn.at`, computed as `atOf` in `spec/Aontu/Verdict.lean`
(`restTerm` makes the call): each step read by `Val.atStep` and
`Decls.atSteps`, a list's position by `atIndex?` among the elements
with no mark of their own, and the member copied as a reference copies
it, sealed where it is a definition's or inside one. The data of an
`at` that is a reference is read with its bodies' marks kept
(`Decls.atRef` in `spec/Aontu/Alias.lean`), so that a `type()` member's
copy is sealed as the path to it is. For ruling 2, `atMissD` and
`Decls.atMisses` make `maybe(at(…))` absence where a step or the data
names nothing, `Val.forgiveAt` forgives that data, and a key that names
nothing stays `no_path`. The data is a call's data argument
(`Fn.readsData`, ruling 93). The 96 cases of `spec/Oracle/At.lean`
generate rows at0 to at287 of `test/spec/def-path.tsv`, 288 rows, and
both engines answer every one as the definition does; no engine
changed. Two readings the definition doesn't hold yet, both listed in
`spec/README.md`: an `at` under `maybe` as a side of a meet, an arm or
under a rider, `maybe(at($.m, b) & 2)`, which both engines read as
absence; and `maybe(at(at($.m, true), b))`, whose inner key is of
another kind, which both engines read as absence and the definition as
an error. Neither has a row.

Both are ruled (rulings 52 and 53), and the first is built in the
definition on 2026-11-30: `maybe` reads an `at` anywhere at its top
(`atMissTopD`, `fillAtD`, `maybeAtOf`), and rows am0 to am71 of
`test/spec/def-path.tsv` hold both engines to it, unchanged. The
second needed no change in the definition, and rows rk0 to rk26 hold
both engines to it once they moved.

Progress on 2026-11-30, ruling 53. A refused key under `maybe` is the
error `func_arg` in both engines, as the definition reads it: `at`
hands on an error in its data that isn't a missing reference
(`AtFuncVal.ts`, `go/at.go`), where it reported `no_path` and `maybe`
forgave it. The rows `at-maybe-refused-key-*` of `test/spec/at.tsv`
hold it at each depth and under a meet, beside a key reference naming
nothing (`no_path`, ruling 65), a conflict in the data, and data that
is a call naming nothing, `maybe(at(upper($.gone), a))`, which was
absence and is now `no_path`, as `maybe(upper($.gone))` is.

Ruling 58 confirms the reading built: a string is verbatim in `at`, so
`at(xs, "-1")` names no position. `at-list-index-text-negative` held
it, and `at-list-index-text-negative-maybe` adds it under `maybe` beside
the integer, `at(xs, -1)`.

Ruling 57, the definition's decision 112: a quoted path segment is a
verbatim string whatever it starts with, in both engines. A dot now
refuses only a term that is an alias reference, where TypeScript read
the text of every segment and both engines read the text of a nested
reference's segments, so `$.p."%a"`, `$.p.q."%a"`, `$.p."%a".b` and
`.p."%a"` read the key `%a` in both (`dotRef` in `ts/src/lang.ts`,
`refuseAliasSegment` in `go/lang.go`). An alias refused inside a path
now rides out as `alias_in_path`, where it became a segment no key
matches and read as `no_path` (`.p.%a`, `$."%a".b`). Settled in the
building, and the maintainer's to change: `$."%a"` at the root stays
`alias_in_path` in both, as Go refused it, since the root reference of
one segment spelled as a name is how the engines read the alias; a key
`%a` at the root is read relatively, `."%a"`. A path value with such a
segment, `path($.p."%a")` or `path("$.p.\"%a\"")`, stays
`path_address`, and a `reaches` endpoint `$.p."%a"` names no node, since
the address grammar spells segments bare. Rename allows a new name
starting with `%`, written in quotes, below the root, where the name
check that writes a key and a reference and evaluates finds it reads
back; at the root it stays refused, and `&` everywhere. The rows are
`alias-quoted-segment-*` and three more refusals in
`test/spec/alias.tsv`, `quoted-percent-segment-*` in
`test/spec/path.tsv`, `endpoint-quoted-segment-is-a-refusal` in
`test/spec/reach.tsv`, and four `rename` rows in `test/spec/cursor.tsv`.

Ruling 56, its first defect: the condition over two fields answers as
proposed. A bound whose argument holds `_` reads the member it tries,
in a `filter` pattern and in a `match` pattern, in both engines. In
TypeScript `rebuild` in `ts/src/val/PlaceVal.ts` gave the filled bound
its new arguments but left the `pending` ones it reads; in Go
`holeIn` and `fillPlace` in `go/place.go` didn't look inside a waiting
bound at all, so the hole was never filled. So
`pick(filter($.xs, {a: above(at(_, b))}), a)` is `[3]`,
`above(sum(pick([_], b)))` reads the member too, and a `match` whose
pattern is such a bound resolves. `at-condition-bound-reads-nothing`
became `at-condition-bound-reads-the-member`, beside two more rows in
`test/spec/at.tsv`, the `filter-bound-*` rows of
`test/spec/gen-filter.tsv` and the `match-pattern-*-hole` rows of
`test/spec/gen-match.tsv`. Two readings stay, each the maintainer's to
change: `{a: above(.b)}` still keeps nothing, since a relative path in
the pattern stays inside the member and names nothing, as the
reference says and as routes-k4 pins, so k4's row is unchanged; and
`above(pick([{b: 1}], b))` is `invalid-arg` on its own, a list being no
bound's argument, so it keeps nothing in a pattern.

## C2: a key for each child of `pack`

**Proposed:** `pack(d: map|list, template t: any, template k?: string) : map`

With `k`, each member's child stands under the key that `k` answers
for that member, in place of the member's own key or text. `k` is read
once for each member, where the member stands: `_` is the member and
`key(0)` its own key or position. It must settle to a string, or the
call is refused as `pack_key`. `t` is read at the child's place, as it
is today, and children whose keys collide unify, as they do today.

### A map keyed by a field, and by two

CUE:

```cue
xs: [{ns: "a", name: "web", port: 80}, {ns: "b", name: "db", port: 5432}]
byname: {for x in xs {(x.name): x}}
ports: {for x in xs {"\(x.ns)/\(x.name)": x.port}}
```

aontu today. The record takes links, and the built key a stamp, a
`pack` over the picked keys and a `filter` by `key(2)` back into the
source:

```aontu
xs: [{ ns: a, name: web, port: 80 }, { ns: b, name: db, port: 5432 }]
byname: pack(pick($.xs, name), {})
links: hide(emit($.xs, { match: any, body: [relate(_) & path("$.byname." + .name)] }))
st: hide(each($.xs, _ & { id: .ns + "/" + .name }))
ports: pack(pick($.st, id), sum(pick(filter($.st, { id: key(2) }), port)))
```

Both answer:

```json
{ "byname": { "db":  { "name": "db",  "ns": "b", "port": 5432 },
              "web": { "name": "web", "ns": "a", "port": 80 } },
  "ports": { "a/web": 80, "b/db": 5432 } }
```

aontu, proposed:

```aontu
byname: pack($.xs, _, at(_, name))
ports: pack($.xs, at(_, port), at(_, ns) + "/" + at(_, name))
```

The same argument gives a prefix on every key, `pack($.m, _, "svc-" +
key(0))`, and an inverted map once each member carries its key.

### Questions for the ruling

5. **Reopen G8's settled question?** Ruled 2026-11-21: reopened, and
   `pack` makes each child's key. Six probes (k10, k11 and k14 to k17)
   reach a keyed result only by packing over picked keys and looking
   each member up again. Keeping the refusal would have left that
   route, documented in C8.
6. **The spelling.** Ruled 2026-11-21: the optional third argument, so
   there is one keyed generator. The other was a new built-in that took
   the key before the value, as CUE writes `(key): value`.
7. **What `k` may read.** Ruled 2026-11-21: `_` and `key(0)` only. The
   other reading let a relative path in `k` name the member's field,
   as it does in a spread's template.
8. **The key's kind.** Ruled 2026-11-21: a string only, as `pack_key`
   holds today. The other reading took a number by its text.

Progress on 2026-11-27. C2 is built in both engines.
`pack(d, t, k)` reads `k` once for each member and puts the member's
child under the string it answers; the two idioms above, the prefix and
the inverted map answer as proposed, and children whose keys collide
unify. Six things the rulings left open were settled in the building,
and each is the maintainer's to change:

- `k` is read at the place the member's child would take under its own
  key. There `key(0)` is the member's key in a map and its position in
  a list, as text, and `key()` is the call's own key. A relative path
  reads from that place, as one in `t` does, so `.n` doesn't name the
  member's field: it reads the output being made, waits on the call,
  and never settles, `mapval_no_gen` when generated. An absolute path
  reads the document.
- `k` is run to a fixpoint with an error sink of its own, as the
  admission trial runs its meet. While any member's key waits the call
  waits, and it fires once every key has settled. A refusal `k`
  answers, such as `at`'s `no_path`, is the call's.
- Only a string is a key: a number, a kind, a choice with a default, a
  map, a boolean, and the absence `maybe` makes of a missing field are
  `pack_key`. The other reading of the last was to leave that member
  out.
- With `k`, a list's members need not be strings, since `k` makes the
  key.
- `t` reads `key(0)` at the child's place, so there it is the key `k`
  answered: `pack($.m, key(0), _)` is `{x: "x"}` for `{a: x}`. The
  inverted map is the route through a hidden `pack` that carries each
  key, `pack($.st, at(_, k), at(_, v))`.
- A call with three arguments was `func_arity` and is now this; the
  `gen-pack.tsv` row that pinned it holds four. The hint of `pack_key`
  gains a sentence for the new case, the same in both ports.

k12, k13 and k17 still wait on C5. In TypeScript a call whose first
argument is an absolute path and whose second a relative one, with a
third after it, such as `pack($.xs, .q, "a")`, overflows the stack in
the parser, where Go answers; it isn't `pack`'s, since
`match($.xs, .q, 1)` does the same, and it is not filed.

The rows are the 45 of `test/spec/gen-pack-key.tsv`, and the six `-pack`
rows of `test/spec/comprehension.tsv`, one beside each of k9, k10,
k11, k14, k15 and k16, each answer agreed by both engines. The
definition is owed: `spec/` doesn't read a third argument, so `pack`
with a key has no meaning there yet.

The definition is built, on 2026-11-27, and the owed definition is
paid. `Fn.takes` lets `pack` take two or three arguments, and
`resolveD` in `spec/Aontu/Verdict.lean` reads `pack(d, t, k)`: each
member of the data with the step its own place takes
(`Val.segMembers`, a map's key and a list's index), `k` read there,
the call waiting while any member's key waits and `nil` where one is no
string, and each instance of `t` read under the string `k` answered,
the instances of one string met. The 36 cases of
`spec/Oracle/PackKey.lean` generate rows pk0 to pk107 of
`test/spec/def-path.tsv`, 108 rows, and both engines answer every one
as the definition does; no engine changed. Two readings are left out,
each with no row: a marked field of a member that `k` reads with
`at`, `pack($.m, _, at(_, n))` over `m: {a: {n: hide(p), v: 1}}`, which
both engines read as `p` and the definition, which reads a generator's
source as the output has it (#1069), as no field; and a relative path
in `t` or `k` of a call with three arguments, which the definition's
reading of a template's relative paths (`Val.genTemplate`, `ntArgs`)
doesn't yet take.

The first is ruled (ruling 54) and built in the definition on
2026-11-30: a call's data keeps each member's own marked fields
(`Val.dataTop`), so `at(_, n)` keys the child as `p`, and rows mk0 to
mk74 of `test/spec/def-path.tsv` hold both engines to it, unchanged.
The second is built too: `Val.genTemplate`, `ntArgs` and `pmArgs` take
the three-argument form, so a relative path in `t` reads where each
child lands under the key `k` answered, rows kp0 to kp29. A relative
path in `k` still differs: the definition reads it where the call
stands, so `pack($.xs, _, .n)` is an error there, a path naming
nothing, where both engines leave the key unsettled, `incomplete`
under `vet`; it has no row.

## C3: a position as an integer

**Proposed:** `index(up?: integer|biginteger) : integer`

`index` answers what `key` answers, as an integer, where the level it
names is a position in a list. Where that level is a map's key, the
call is refused. `up` counts as `key`'s does: `0` is the value's own
level, and the default is `1`.

G8 records why children are keyed by data and not by position. `index`
keys nothing: it reads the position a list element already has, which
`key()` already answers as text.

### A number from each position

CUE:

```cue
hosts: ["a", "b", "c"]
nodes: [for i, h in hosts {host: h, port: 8000 + i}]
```

aontu today. A position is text, so a written list of numbers stands
in, and each member finds its number by `key(3)`:

```aontu
hosts: [a, b, c]
nums: hide(each([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], { i: key(), n: _ }))
nodes: each($.hosts, {
  host: _
  port: add(8000, sum(pick(filter($.nums, { i: key(3) }), n)))
})
```

Both answer:

```json
{ "nodes": [{ "host": "a", "port": 8000 }, { "host": "b", "port": 8001 },
            { "host": "c", "port": 8002 }] }
```

aontu, proposed:

```aontu
nodes: each($.hosts, { host: _, port: add(8000, index()) })
```

With C1, and positions counted from the end, it also reverses a list,
which the comparison's probe k34 does through a written list of
numbers:

```aontu
back: each($.xs, at($.xs, sub(-1, index(0))))
```

### Question for the ruling

9. **A position as a number at all.** Ruled 2026-11-21: `index(up?)`,
   the sibling of `key(up?)`. The others were a conversion from text
   to a number, which raises which numeric leaf a text names, or
   leaving positions as text.

Progress on 2026-12-03. C3 is built in both engines. `index(up?)` is
`IndexFuncVal` in `ts/src/val/IndexFuncVal.ts`, a `KeyFuncVal` that
reads its level by the `level` both now share, and `indexFunc` in
`go/index.go`, beside `keyFunc` and the `keyLevel` both now share in
`go/func.go`. It is declared in `test/spec/signature.tsv` as
`index(up?: integer|biginteger) : integer` and named in the four
grammars, the extension's copy of the TextMate one and both language
servers' rosters, with signature help tested in both. Everywhere a
`key()` is read as reading its place (the staged calls, the
path-dependent and template checks, the clone that leaves a settled
`key()` where it is), `index()` is read the same way. A refusal is the
new code `index_not_position`, class `conflict`, with one hint in both
ports.

Before it, #786: Go placed a `replace` map's instance at the emit's
place by overlaying each member's written path, so a member's `key(n)`
read the replacement's own key twice. Go now places it as it places a
body piece, and rows `emit-replace-key-0` to `emit-replace-key-2` of
`test/spec/gen-emit.tsv` hold both engines to `K`, `o` and `a`. An
`emit` inside another generator reads the same way: TypeScript had read
the template's own `replace` as a level there, so inside an `each`
`key(1)` was `"replace"` and `key(2)` the `each`'s position, and it now
places the replace map at the emit's place too, so `key(1)` is the
emit's position and `key(2)` the enclosing key, rows
`emit-replace-key-in-each-0` to `-2`. The definition writes each
replacement into the literal line before the body is read, so its
reading of a `key()` there is still to be checked.

The rows are `test/spec/index.tsv`, 61 of them; `emit-replace-index-0`
to `emit-replace-index-2`, `emit-replace-key-in-a-list-1` and
`emit-replace-index-in-a-list-1` of `test/spec/gen-emit.tsv`; and
`routes-k34-index`, beside k34, with `routes-c3-hosts` and
`routes-c3-hosts-index`, the example above, in
`test/spec/comprehension.tsv`. Every expectation is the answer both
engines gave. The comprehension guide shows the `index` spelling beside
the written-list routes of numbering each member and of the reversal,
each fence a row's agreed form.

Six things were settled in the building, each the maintainer's to
change:

- **The refusal is a new code**, `index_not_position`, class
  `conflict`, as `key_level` is. No code meant a level that is a key:
  `key_level` is an argument that is not a level.
- **A level is a position when its key is a numeral and a list holds
  it.** Paths carry keys as text in both engines, so the key is read as
  a path segment names an index, in canonical decimal, and the
  container at that level must have been seen to be a list. Each map
  and list records its kind at its place as it unifies, and `pack`,
  `each`, `emit` and `filter` record the kind of what they make before
  they read a template, so a map a generator makes, with numeral keys,
  `pack(["0", "1"], {i: index()}, _)` or an `each` template
  `{"0": index(0)}`, refuses `index` as a written one does (review,
  rows `index-a-numeral-key-*`). A container never seen is not a list.
- **A level past the top of the path is refused** with the same code,
  where `key` answers `""`, since there is no position to answer.
- **An `up` given by a reference is `key_level`**, as for `key`, whose
  level is read off the written argument; its hint names `key()`. A
  written `up` that is not an integer is `func_arg` from the signature
  gate, which `key` is exempt from and `index` is not.
- **In a `filter` condition `index()` reads the position the member
  would take in the result**, as `key()` there does, since the
  condition is tried where the member would land:
  `filter([0, 0, 2], index(0))` is `[0]`.
- **A declaration's body that climbs out of it waits as an `integer`**,
  where `key`'s waits as a `string`, and is read where a use places it.

## C4: a loop driven by a number

**Proposed:** `range(n: integer|biginteger) : list`

`range(n)` is the list of the integers from `0` up to, and not
including, `n`. `range(0)` is `[]`. A negative `n` is refused, and so
is an `n` past the budget `trust.budget.range`, as `range_budget`, of
class `budget`. It is never cut short.

This is the one comprehension idiom with no spelling today (k30), and
the one addition that touches the termination guarantee: every other
generator takes its size from data that exists, and `range` takes it
from a value.

### A list of `n` things

CUE:

```cue
import "list"

n: 3
nodes: [for i in list.Range(0, n, 1) {"node-\(i)"}]
```

aontu today. A written list is the bound. Past it the answer is the
bound's, with no finding (k32):

```aontu
n: 3
nodes: each(filter([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], below($.n)), "node-" + _)
```

Both answer:

```json
{ "nodes": ["node-0", "node-1", "node-2"] }
```

aontu, proposed:

```aontu
nodes: each(range($.n), "node-" + _)
```

With C1 it also sets each member against the one before it, which
probe k36 reaches through five helper fields. CUE writes
`[for i, x in xs if i > 0 {x - xs[i-1]}]`, and the proposed spelling
walks the positions before the last:

```aontu
steps: each(range(sub(sum(each($.xs, 1)), 1)), sub(at($.xs, add(_, 1)), at($.xs, _)))
```

Before the ruling on question 4 this note spelled it with a miss,
`sub(_, maybe(at($.xs, sub(index(0), 1))))`. A negative position now
counts from the end, so that line would set the first member against
the last.

### Questions for the ruling

10. **A counted loop at all.** Ruled 2026-11-21: `range(n)` under a new
    budget in clause 2 of the trust contract. The others were
    `range(n, max)`, where the document writes its own bound and a
    larger `n` is refused, or keeping the refusal, with the written
    list as the documented route.
11. **The budget.** Ruled 2026-11-21: a fourth number of
    `trust.budget`, `range`, that counts the members every `range` of
    one evaluation makes, as `trials` counts trials. It defaults to
    100000, as `trials` does, a host may raise it, and past it the code
    is `range_budget`, pinned from both sides in
    `test/spec/budget.tsv`. For scale, `each` over a written list of
    100000 numbers took 3.6 seconds in TypeScript and 1.7 in Go on the
    machine that ran the probes. The other readings were a smaller
    default, or a count for each call.

Progress on 2026-11-30. C4 is built in both engines. `range(n)` is
`RangeFuncVal` in `ts/src/val/RangeFuncVal.ts` and `rangeFunc` in
`go/range.go`, declared in `test/spec/signature.tsv` as
`range(n: integer|biginteger) : list` and named in the four grammars,
the copies the build makes and both language servers' rosters; the
signature help reads the declaration. The budget is `range` in
`trust.budget` (TypeScript) and `Range` in `TrustBudget` (Go), counted
in the state the admission trials keep, and `range_budget` is
registered, class `budget`, with one hint in both ports. Clause 2 of
the trust contract, its code table and the trust tests of both ports
gain it. Before it, #313: TypeScript's refusal of `upper(1, 2)` now
reads "Cannot resolve value", with the argument alone in its frame, as
Go's does, pinned by three rows of `test/spec/error.tsv`.

The rows are `test/spec/range.tsv`, 49 of them, three `budget-range-*`
rows of `test/spec/budget.tsv`, which hold the default from both sides
as ruling 11 asks, and a `-range` row beside each of k30, k31, k32, k35
and k36 in `test/spec/comprehension.tsv`. Every expectation is the
answer both engines gave. The comprehension guide shows the `range`
spelling beside the written-list routes of the loop and of the slice
and the neighbour idioms, each fence a row's agreed form.

Five things were settled in the building, each the maintainer's to
change:

- **A negative count is `func_arg`**, the signature gate's code, with
  the gate's details, so the message names argument 1 and its value.
  The section names no code for it, and `range_budget` is class
  `budget`, which a negative count can't be: no budget admits it. The
  other readings were `invalid-arg`, or a code of its own.
- **The count is once for each place and count**: a call read again at
  its place, in a later pass or a trial, is not counted again, as a
  trial isn't. Two calls at one place with one count count once, so
  `x: range(3) & range(3)` counts three.
- **No start and no step.** The section proposes one argument, and a
  list from `a` is `each(range(n), add(_, a))`.
- **A raised budget is a shared row.** A `vet` row's options carry a
  trust profile in both runners, and the differential between `vet`
  and evaluation evaluates under the same profile. Go's `vet` read no
  budget of a trust profile, where TypeScript's read them all; it now
  reads them, which also applies `passes`, `depth`, `alias` and
  `trials` there.
- **A lossy literal as the count is `func_arg`**, since the gate sees a
  nil argument; `upper` answers `invalid-arg` there. Both engines agree.

The definition is owed: `range` in `spec/` and the generated rows that
hold both engines to it follow separately.

The definition landed on 2026-11-30. `range` is `Fn.range`, computed as
`rangeOf` in `spec/Aontu/Verdict.lean` (`restTerm` makes the call): the
list of the integers from 0 up to, and not including, a count that is
an integer or a big integer of no sign, and a refusal for a negative
count or any other term, a float, a kind or a list among them. The
definition models no trust budget, so `range` has none there, and
`range_budget` has no row; the counts the rows use are small. The 28
cases of `spec/Oracle/Range.lean` generate rows rg0 to rg83 of
`test/spec/def-path.tsv`, and both engines answer every one as the
definition does; no engine changed.

## C5: the member of an enclosing generator

**Proposed:** `outer(up?: integer|biginteger) : any`

Inside a generator's template, `_` is the member the nearest generator
is working on. `outer()` is the member of the generator one level
further out, and `outer(2)` the one beyond it. Outside a nested
generator it is refused, as an unbound `_` is.

### An inner loop that reads the outer member

CUE:

```cue
svcs: [{name: "web", ports: [80, 443]}, {name: "db", ports: [5432]}]
out: [for s in svcs for p in s.ports {"\(s.name):\(p)"}]
```

aontu today. The outer member is kept, the inner list is built beside
it by a climb of two dots, and an `emit` flattens the result:

```aontu
svcs: [{ name: web, ports: [80, 443] }, { name: db, ports: [5432] }]
tmp: hide(each($.svcs, _ & { pairs: each(.ports, ..name + ":" + _) }))
out: emit($.tmp, { match: any, body: [.pairs] })
```

Both answer:

```json
{ "out": ["web:80", "web:443", "db:5432"] }
```

aontu, proposed, with C1:

```aontu
out: emit($.svcs, { match: any, body: [each(.ports, at(outer(), name) + ":" + _)] })
```

It also takes the counted level out of a grouping. CUE writes
`{for x in xs {(x.team): [for y in xs if y.team == x.team {y.name}]}}`,
today's route is `pack(pick($.xs, team), pick(filter($.xs, { team:
key(2) }), name))` (k12), where `key(3)` answers every group as `[]`
(k13), and with C1 and C2 the proposed spelling counts nothing:

```aontu
byteam: pack($.xs, pick(filter($.xs, { team: at(outer(), team) }), name), at(_, team))
```

### Questions for the ruling

12. **G8's open question.** Ruled 2026-11-21: innermost binding stands
    for `_`, and the depth form arrives as the function `outer(up?)`.
    The other was to leave nested loops to climbs, as k7 and k8 write
    them.
13. **What counts as a level.** Ruled 2026-11-21: each construct that
    binds `_`: `each`, `pack`, an `emit` body, a `filter` condition and
    `apply`. The other reading counted only `each`, `pack` and `emit`.

Progress on 2026-12-03. `outer(up?)` is built in both engines, as
`OuterFuncVal` (`ts/src/val/OuterFuncVal.ts`) and `outerFunc`
(`go/place.go`). A level is a template argument of `each`, `pack`,
`emit`, `filter` or `apply`, the arguments from the second on that
`boundArgStart` already names, so no construct needed new code. The
fill (`fillPlace` in `ts/src/val/PlaceVal.ts` and `go/place.go`) now
walks a nested generator's template one level further in instead of
stopping at it: `_` is filled at level 0 and `outer(n)` at level n, so
when a generator makes an instance, each `outer` that counts out to it
takes its member, and the inner generator finds its own `_` still
waiting. The static check (`looseIn`) counts the same levels, so an
`outer(n)` outside n + 1 binding constructs is `hole_unbound`, reported
at its member as an unbound `_` is, with the call in the frame; the
code's hint names `outer()` in both ports. The name is declared in
`test/spec/signature.tsv`, named in the four grammars, the extension's
TextMate copy and both language servers' rosters, with signature help
tested in both. Rows, each the answer both engines gave:
`test/spec/outer.tsv` (49), with each construct as the level `outer()`
reaches and as the level beside it, `up` of 0, 1, the default, 2 and a
big integer, the refusals, and the grouping above; and
`routes-k7-outer`, `routes-k8-outer` and `routes-k12-outer` in
`test/spec/comprehension.tsv`. The language, functions and errors
references, the comprehension guide (k7, k8 and k12 gain the direct
spelling), the register and the changelog record it. The definition is
owed.

Choices settled in the building:

- The count is read as written. Only an integer or big integer of no
  sign written in the call names a level; any other count, `outer(a)`,
  `outer(1.5)`, `outer(-1)` and a computed `outer(1+1)` alike, is never
  filled, and it is refused as `func_arg` where it is written, before
  any fill. The other reading would evaluate the count first, which the fill,
  made before the template is evaluated, cannot do.
- A count past the generators around it is `hole_unbound`, not a new
  code, and the existing hint gains `outer()`; `outer(0)` is `_` in
  every respect, refusals included. A call of the wrong arity is
  `func_arity` wherever it stands, and never a hole.
- `pack`'s key is a level as its template is, and an `emit`'s whole
  table is one, as both already are for `_`.
- The count restarts in a spread's template and in a name's body, as
  `_`'s binding does: `outer()` in either is `hole_unbound`, and a name
  whose body holds an `outer` that counts past the body's own
  generators is refused where it is used.
- An `outer` in a generator's data argument counts from the generator
  that binds `_` there, as a hole in a data argument is the outer
  generator's.

Review fixes, the same day. A named `emit` table is exempt from the
check of a name whose body holds a hole, so an `outer()` in it that
counts past the table's own generators reached evaluation unfilled: Go
panicked indexing its missing count, in the language server's
diagnostics too, and TypeScript answered `internal`. Such a table is now
refused where it is used, as `hole_unbound` (`strayOuter` beside
`looseIn`), and an `outer` call that resolves anyway, as in a `gen`
record's `custom`, answers `hole_unbound` for a written count or none
and `func_arg` otherwise, never a panic; a Go test holds the
diagnostics of such a document. And the fill read the count as the
enclosing fills had left it, so `each([0], each([7], outer(outer())))`
answered `[[7]]`: a count not written as one is now refused as
`func_arg` by the parse-time check, where it is written, and no fill
reaches into an `outer` call's argument. outer.tsv gains thirteen rows.

## C6: the defects on these routes

Five open issues sit on the routes above. They are defects, so they
are issues and not designs:

- [#754](https://github.com/aontu-lang/aontu/issues/754): in a member a
  generator makes, a `filter`'s condition reads no relative path and
  answers empty, in both ports.
- [#850](https://github.com/aontu-lang/aontu/issues/850): a `match`
  whose result is a relative reference overflows the TypeScript stack.
- [#868](https://github.com/aontu-lang/aontu/issues/868): a `match`
  whose pattern is a relative reference overflows the TypeScript stack,
  and one whose pattern is a bound over it is `mapval_no_gen`, where Go
  answers both.
- [#870](https://github.com/aontu-lang/aontu/issues/870): a call
  refused at parse, an unknown name or a wrong count, is silent inside
  a trial, in both ports. `filter($.xs, length(3))`, with the retired
  name, answers `[]`.
- [#871](https://github.com/aontu-lang/aontu/issues/871): in
  TypeScript, a `maybe` of a relative reference never resolves as a
  second or later argument of a call in a written field, where Go
  answers. `x: { b: 2, d: sub(5, maybe(.b)) }` is `mapval_no_gen`
  there, and with a climb the answer is a silent absence.

Each fix lands with the shared row that pins it. They matter more once
C1 and C5 make conditions inside generated members common. #870 bears
on every built-in here: until it is fixed, a name that becomes a
built-in changes the answer of any document that holds it in a trial
today, with no finding before or after. Ruling 38 says how it is
fixed: an unknown call is refused wherever it stands. #871 sits where C1 and C3 put
an optional lookup, a `maybe` as a later argument of a call.

Progress on 2026-11-22. #870 is fixed in both engines, as the
definition's decision 77. #850 and the first case of #868 are the same
defect as [#326](https://github.com/aontu-lang/aontu/issues/326): the
TypeScript `@tabnas/expr` builds a cyclic tree for an argument list
whose first argument and a later one start with a prefix operator,
`-1` or `.a` alike, so `match(.a, .b, true, false)` overflows where
`neq(-1, -2, -3)` does. One fix upstream closes all three, and IS3 of
part 11 holds it; the fix is in tabnas/expr#121. #871 and the second
case of #868 were another, fixed in TypeScript the same day: a later
argument of a call was pathed as an element of the argument list, so a
relative reference in it read from the wrong place. #754 is not
started.

Progress on 2026-11-27. #754 is fixed in both engines. The cause: a
member a generator makes is unified in the pass that makes it, while
the tree a path reads still holds the call, so a `filter` in it tried
its condition before the member was there, every path in the condition
found nothing, and each candidate was refused. Now a `filter` whose
condition holds a path waits while any place above it is a `pack`,
`each`, `apply` or `match` still to fire, and is tried once the
member is in the tree (`unmade` in `ts/src/val/FilterFuncVal.ts` and
`go/generate.go`). A filter in a call's data, or in a `match`'s
pattern, is the call's input and does not wait for it. A condition with
no path fires as before, so no document without one takes more passes.
The 23 rows `filter-in-*` of
`test/spec/gen-filter.tsv` pin it, each expectation from the parity
probe. No C7 row pinned the empty answer: k4 reads a path inside the
member it tries, which names nothing by the reference, and stays `[]`,
and k36 avoids the climb. An `emit`'s body is left as it is: the same
wait there moves rows eh7 and eh9 to eh11 of `test/spec/def-path.tsv`,
which the definition answers, so that route waits on a ruling. #850
and #868 still wait on the parser release.

Progress on 2026-11-30, ruling 55, the definition's decision 111. A
`filter` in an `emit` body reads its member in both engines: `emit` is
among the generators a filter waits for (`MAKERS` in
`ts/src/val/FilterFuncVal.ts`, `makers` in `go/generate.go`). The
earlier attempt's rows moved for a splicing defect, not for the
reading: a filter that is a body element, or in a list of one, waited
too, and its answer landed as one element where it should splice, so
`[filter(.a, …)]` answered `[[]]` for `[]`. Such a filter lands in no
member, so `emit` now tries it before the piece splices, with its own
place counted as fed (`settleSpliced` in `ts/src/val/EmitFuncVal.ts`
and `go/generate.go`), and it reads as it did. With that, no row of
`test/spec/def-path.tsv` changes in either engine: eh6 to eh11 answer
as before, `x` being `[]` in both. The 11 rows `filter-in-emit-*` of
`test/spec/gen-filter.tsv` hold the member read by `..lim`, by `$.`, by a
bound and by a map condition, a climb that names nothing, a condition
with no path, and the three splices.

## C7: pin today's routes

The comparison's probes k1 to k38 are aontu documents that both
engines answer alike. Done on 2026-11-22: they are the rows of
`test/spec/comprehension.tsv`, 36 generated values and two refusals,
each expectation from the parity probe. As shared rows they hold three
things:

- the routes that work today keep working;
- each built-in of C1 to C5 is written against the answer its route
  gives now, in the same file;
- the silent answers stay visible: the miscounted level (k13), the
  condition that reads nothing (k4) and the list past its written
  bound (k32).

Every expectation comes from the parity probe. The probes are also the
seed of the differential corpus that
[CONFIG-LANGUAGES-PLAN.0.md](CONFIG-LANGUAGES-PLAN.0.md) lists as L6,
which [part 2](#part-2-the-guide-for-cue-users-and-the-comparisons-examples)
takes up as CG1 to CG3.

## C8: the guide

A how-to page under `docs/how-to/` that maps each comprehension idiom
to aontu, in the order a CUE user reaches for them, with every example
executed by the documentation tests. It starts from what is direct
today, and each of C1 to C5 shortens its entries in the change that
lands it. This is the pattern catalogue that the same plan lists as M8,
and part of its H3. The rest of H3, the guide for CUE users, is CG4 of
[part 2](#part-2-the-guide-for-cue-users-and-the-comparisons-examples).

What is direct today, for the guide's first entries:

```cue
xs: [{name: "web", host: "h1", port: 80}, {name: "db", host: "h2", port: 5432}]
out: [for x in xs if x.port > 1000 {name: x.name, addr: "\(x.host):\(x.port)"}]

ns: [1, 2, 3]
twice: [for n in ns let y = n * 2 {v: y}]

m: {b: 1, a: 2}
pairs: [for k, v in m {"\(k)=\(v)"}]
```

```aontu
xs: [{ name: web, host: h1, port: 80 }, { name: db, host: h2, port: 5432 }]
out: emit(filter($.xs, { port: above(1000) }), {
  match: any
  body: [{ name: .name, addr: .host + ":" + .port }]
})

ns: [1, 2, 3]
twice: each($.ns, apply(mul(_, 2), { v: _ }))

m: { b: 1, a: 2 }
pairs: each(pack($.m, key(0) + "=" + _), _)
```

Both answer the same, but for `pairs`, which aontu writes in key
order and CUE in source order:

```json
{ "out": [{ "name": "db", "addr": "h2:5432" }],
  "twice": [{ "v": 2 }, { "v": 4 }, { "v": 6 }],
  "pairs": ["a=2", "b=1"] }
```

Progress on 2026-11-27. C8 is written, as
`docs/how-to/map-cue-comprehensions.md`, after C1 and C2. It takes the
idioms in the order a CUE user reaches for them: a list from each
member, flattening and joining, a choice under a condition, a local
value, the keys of a map, a field of the member, two fields compared, a
lookup, a pairing by position, the last member, a map keyed by a field,
and the members another list names, then the longer constructions. All
38 probes are shown. The 35 CUE fences quote `test/cue/`. Of the 42
aontu fences, one quotes `k30.aontu` and 41 are executed, each followed
by its answer. The corpus files aren't in the agreed form, which the
docs fence check requires, so an executed fence is the agreed form of a
row's source: a `routes-kNN`, `-at` or `-pack` row, `at.tsv`'s
`at-condition-bound-reads-nothing`, or one of four `guide-*` rows added
to `test/spec/comprehension.tsv` for the three entries above and one
more. `ts/test/cuecorpus.test.ts` holds each fence to that, each answer
to its row's, and the page to every probe. Both engines give every
answer, formatted alike. Three things were settled in the writing, and
each is the maintainer's to change:

- The direct entries give only the direct spelling, for C1's and C2's
  rows. The long routes those replace stay as rows and aren't shown.
- k26 has a direct spelling with C1 that the table doesn't list,
  `filter(each($.xs, apply(mul(at(_, a), 2), { v:_ })), { v:above(2) })`,
  and the guide gives it as the `let` entry.
- The page says that a bound reading the member in a `filter` pattern
  keeps nothing and isn't refused, with k4's route as the example, and
  writes the comparison with `match` and `sub`.

Progress on 2026-11-30, ruling 56. With the bound that holds `_` fixed,
the page writes the comparison of two fields directly,
`filter($.xs, { a:above(at(_, b)) })` for k4 and `pick` of it for k5,
from the rows `at-condition-bound-keeps-the-member` and
`at-condition-bound-reads-the-member`, and keeps k4's route,
`{ a:above(.b) }`, as the relative path that reads nothing.

The longer constructions are shown as today's routes and shorten as
the rest lands: k7, k8 and the outer half of k12, k13 and k17 with C5,
k34 with C3, and k30 to k32, k35 and k36 with C4. The CUE-users guide
now links this page for the comprehensions, in place of the reference
sections.

## Which task makes which idiom direct

| What the comprehension does | Probes | Direct with |
|---|---|---|
| reads a field of the member in a template | k37 | C1 |
| keeps the keys while projecting a field | k18, g1 | C1 |
| compares two fields of one member | k4, k5 | C1 |
| looks a value or a record up by a member's field | k19, k20 | C1 |
| pairs two lists by position | k21 | C1 |
| keeps the members another list names | k9 | C1 and C2 |
| keys a map by a field, a prefix or two fields | k10, k11, k15, k16 | C2, with C1 |
| inverts a map | k14 | C2, with C1 |
| groups by a field | k12, k13 | C2 and C5, with C1 |
| pairs every member of two lists, keyed by both | k17 | C2 and C5 |
| reads the outer member in an inner loop | k7, k8 | C5, with C1 |
| takes the last member | k33 | C1 |
| reverses a list | k34 | C3, with C1 |
| slices a list, or sets a member against the one before | k35, k36 | C4, with C1 |
| loops over a number | k30 to k32 | C4 |

## Order

1. C0, the rulings, done on 2026-11-21. C6 and C7 beside it, since
   neither waited on one.
2. C1, then C2. Together they make ten of the fifteen rows above
   direct or shorter.
3. C5, then C3.
4. C4, last, because it alone changes a trust number.
5. C8 starts after C7 and is revised by each landing.

## Not proposed

| Considered | Why it is left out |
|---|---|
| `for` and `if` keywords, computed keys in a map literal, interpolation | G8's boundary. Each addition above is a call. |
| A path anchored at the hole, `_.port` | a new form of path where a call does the same, and G8 prefers a function to a token |
| A relative path in an `each` or `pack` template that reads the member's field | it reads the instance today, and documents rely on that |
| A built-in that flattens | an `emit` body's lists splice, and `+` joins two lists |
| A built-in that groups members into lists | CUE has none either. The grouping above takes C2 and C5. |
| A built-in that counts | `sum(each(d, 1))` counts today. The ruling on question 4 gives the last member as `at(xs, -1)`, which was the usual reason to want a count. |
| A finding for a `filter` condition that reads nothing | it would change answers that rows pin. C7 pins the silent answer instead, and C1 removes the usual reason to write one. |

## Done when

Each row of the table under
[Which task makes which idiom direct](#which-task-makes-which-idiom-direct)
has a spelling of one call, or of calls nested without a helper field,
that answers what its route answers today.

## Part 2: the guide for CUE users, and the comparison's examples

"The comparison's examples" is read here as its 154 probes. Each was
written once in each language, and run through both engines and two
CUE releases.

### What there is today

- The probes are a table in a sketch,
  [The probes](CUE-COMPARISON.0.md#the-probes). No test reads it, so
  nothing holds an answer once the page is written. C7 pins the 38
  that are about comprehensions, and only their aontu half.
- No published page tells a CUE user what differs. The pages under
  `docs/` name CUE as the language aontu follows, and link its
  documentation for further reading.
- [CONFIG-LANGUAGES-PLAN.0.md](CONFIG-LANGUAGES-PLAN.0.md) lists the
  guide as H3, the pattern catalogue as M8 and the differential corpus
  as L6. L6 comes from
  [G1](capability-review/g1-constraint-algebra.md), which says that
  nothing in the repository runs a real `cue`.

### What the guide holds

Four sections, in the order a CUE user meets them:

1. **The same thing, written differently.** A table from each CUE form
   to its aontu spelling. The sample below is its first rows.
2. **The same text, a different answer.** The 22 rows of
   [Where the same text means different things](CUE-COMPARISON.0.md#where-the-same-text-means-different-things),
   each with both answers.
3. **What aontu has no form of.** Operators for constraints,
   interpolation, comprehension keywords, user-defined functions and
   workflows, each with the decision that rules it out and the nearest
   spelling.
4. **The commands.** `cue vet`, `export`, `eval`, `def`, `fmt`, `trim`
   and `mod`, each beside the `aontu` verb that does its work.

The comprehension idioms stay on C8's page, which the guide links.

A sample of the first section, one row to a line:

```cue
#Port:   int & >=1 & <=65535
_region: "eu"
svc: {
	name:     =~"^[a-z]+$" & "web"
	port:     #Port & 8080
	replicas: *1 | int
	note?:    string
	tags:     [...string] & ["a", _region]
	limits: [string]: int
	limits: cpu:      2
	addr: "\(name):\(port)"
}
```

```aontu
Port: type(integer & min(1) & max(65535))
region: hide("eu")
svc: {
  name: re("^[a-z]+$") & web
  port: $.Port & 8080
  replicas: *1 | integer
  note?: string
  tags: [&: string] & [a, $.region]
  limits: &: integer
  limits: cpu: 2
  addr: .name + ":" + .port
}
```

Both answer:

```json
{ "svc": { "name": "web", "port": 8080, "replicas": 1,
           "tags": ["a", "eu"], "limits": { "cpu": 2 },
           "addr": "web:8080" } }
```

One row of that table changes with the CUE release. The key as a
value is `[N=string]: name: N` in v0.17.1, and v0.18.0-rc.4 refuses the
`=` alias at its own language version. aontu writes `&: name: key(1)`,
with `key(1)` because `key(0)` inside the template reads `name`. The
guide gives a row like this both CUE spellings.

### How the examples are held

- **Two files for each probe**, its CUE source and its aontu source,
  with an index of what each answers and how the two relate: the same,
  different by design, or refused by one.
- **The aontu half runs on every push**, in both suites, each answer
  written by the parity probe. C7's rows are its first 38.
- **The CUE half runs in the daily workflow**, against two pinned `cue`
  binaries, the latest release and the newest candidate. v0.18 moved
  two probes, g12 and x8, and the run would have reported both.
- **The guide quotes the files.** Its CUE code is printed with the
  `test: quote` directive, so every CUE line a reader sees is one the
  daily run holds. Its aontu code is executed by
  `ts/test/docs.test.ts`, as on every other page.

### The tasks of part 2

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| CG1 | Commit the 154 probes as a corpus: a CUE file and an aontu file for each, and an index of what each answers | guard | nothing | M |
| CG2 | Hold the aontu half in both suites on every push, each answer written by the parity probe | guard | CG1 | S |
| CG3 | Hold the CUE half in the daily workflow against two pinned `cue` binaries. A move in the release fails the run, and a move in the candidate is reported | guard | CG1 | S |
| CG4 | The guide, `docs/how-to/aontu-for-cue-users.md`, in the four sections above | docs | CG1, CG2 | M |
| CG5 | The site's comparisons page, drawn from the guide, in `aontu-lang/web` | docs | CG4 | S |

Progress on 2026-11-22. CG1 and CG2 are built. The probes are under
`test/cue/`, a file in each language and `index.tsv` with what each
answers. Re-run that day, both engines gave every probe the answer the
comparison recorded. 89 answer as CUE v0.17.1 does, 14 differ, 30 are
refused by both, 8 by aontu alone and 13 by CUE alone. The 89 count two
canon probes that both answer, each in its own syntax, as the same. The 116
probes beyond k1 to k38 are the rows of `test/spec/cue.tsv`, byte-exact
`gens` where they generate, since three generate exact numbers, and
`ts/test/cuecorpus.test.ts` holds each file to its row. CG3, the CUE
half in the daily workflow, is not started.

Progress on 2026-11-27. CG4 is written, as
`docs/how-to/aontu-for-cue-users.md`, in the four sections above. The
first gives four pairs of examples and three tables, 43 rows from a CUE
form to its aontu spelling, with KP2's row for `keyed` beside the
guarded spread and a pair of its own. The second gives two examples
and the 22 rows of the comparison's table, each with both answers, and
a table of the three that move with the CUE release, n2, x8 and g12.
The third takes the five forms aontu has none of, with k30 and x3 as
examples, and the fourth puts each `cue` command beside its verb. The
comprehension idioms are linked to the reference's sections on `pack`,
`each`, `filter`, `match` and `emit`, since C8's page is not written.
Every CUE fence quotes a file of `test/cue/` under `test: quote`, and
every aontu fence quotes one too, but for the `keyed` pair, whose source
is a new row of `test/spec/keyed.tsv` that both engines answer alike.
A test in `ts/test/cuecorpus.test.ts` holds the page to that, and holds
each code span of a table row to the files and the `index.tsv` line of
the probes a comment above the table names for it. No `cue` binary is
here, so the CUE answers are the corpus's, which the comparison
recorded. The how-to index gains a group, "Coming from another
language", and `docs/index.md` points a CUE user to the page.

Progress on 2026-12-25. CG3 is built, as
`admin/scripts/cue-corpus.cjs` and the job `CUE corpus` of the daily
workflow. The script builds each version of CUE that
`test/cue/index.tsv` has a column for from its Go module, whose checksum
it holds, and compares all 161 answers with the recorded ones. A release
that moves one fails the run, a candidate that moves one is reported,
and so is a release that has no column. The recorded answers all hold on
v0.17.1 and v0.18.0-rc.4, those of t1 to t7 included, which had been
read from CUE's source. CUE released v0.18.0 on 2026-11-20 and v0.18.1
on 2026-12-16, and v0.18.1 answers every probe as the candidate did, so
the second column and the guide name v0.18.1 now.

C7 and CG2 are one mechanism: whichever starts first writes the rows
of the other. CG3 edits `.github/workflows/`, so its push needs an
account with the `workflow` scope. H3 also asks for a guide for JSON
Schema users, which this part leaves to that plan.

### Questions for the ruling on part 2

14. **Whether CI runs CUE.** Ruled 2026-11-21: yes, in the daily
    workflow only, each binary pinned by version and checksum. The
    other choice recorded CUE's answers by hand at each CUE release, as
    the comparison did, and then nothing reports a release that moves
    one.
15. **What a moved CUE answer does.** Ruled 2026-11-21: a move in the
    release fails the daily run until the row and the guide are
    revised in one change, and a move in the candidate is reported
    only. The other choices reported both and failed neither, or
    failed on both.

## Part 3: the language server

The comparison calls this the widest of the gaps, and the other plan
lists it as M5.

### What each server answers

One document, written in each language:

```cue
package p

base: {port: 8080, host: "h1"}
web: base & {name: "web"}
db: {port: base.port, name: "db"}
#Svc: {port: int, name: string, tier?: string}
api: #Svc & {port: 1, name: "api"}
```

```aontu
base: { port: 8080, host: "h1" }
web: $.base & { name: "web" }
db: { port: $.base.port, name: "db" }
Svc: type({ port: integer, name: string, tier?: string })
api: $.Svc & { port: 1, name: "api" }
```

Both evaluate to:

```json
{ "base": { "port": 8080, "host": "h1" },
  "web": { "port": 8080, "host": "h1", "name": "web" },
  "db": { "port": 8080, "name": "db" },
  "api": { "port": 1, "name": "api" } }
```

Eight requests were sent to `cue lsp` of each release and to both
aontu servers, TypeScript and Go, which answered alike:

| Request | CUE v0.17.1 | CUE v0.18.0-rc.4 | aontu, both servers |
|---|---|---|---|
| hover on the reference to `base.port` | nothing | `Unified with: 8080` | nothing |
| definition of that reference | the key `port` of `base` | the same | nothing |
| references to the key `port` of `base` | the key and the reference | the same | `-32601`, method not found |
| rename of that key to `listen` | one edit of both sites | the same | `-32601` |
| document symbols | the tree of fields | the same | `-32601` |
| completion inside `api` | the document's top-level names | `name`, `port` and `tier`, the fields of the schema | the built-ins, kinds and literals, wherever the cursor is |
| code actions | `Organize Imports` | the same | `-32601` |
| formatting | nothing | the edits `cue fmt` would make | `-32601` |

aontu's servers advertise hover, completion, definition and signature
help, and their definition answers for an alias name only
([lsp.md](../docs/lsp.md#limitations-and-extension-points)).

### What the engine already has

The answers are in the engine. The servers don't ask for them.

- **The sites of a path.** `aontu model why db.port` prints every site
  that wrote the path, across includes, and marks a reference as one.
  Both engines print the same two lines for the document above:
  `8080  doc.aontu:1:15` and `$.base.port  doc.aontu:3:13  (ref)`.
- **The agreed form.** `aontu fmt` writes it in both ports.
- **A repair.** `aontu trim --check` names each entry whose removal
  changes nothing, which is a code action with its edit already
  decided.

What is missing is the step `docs/lsp.md` names: a mapping from a
cursor to a path. Every feature below but formatting stands on it.

### The tasks of part 3

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| LS1 | Cursor to path, and path to sites, in the analysis layer of both ports: the path of the key, value or reference under a cursor, and the sites that write a path, from the provenance `model why` reads. A shared-row mode for a request at a position holds both servers to one answer | library | nothing | M |
| LS2 | Definition and hover on a key and on a path, across includes | server | LS1 | S |
| LS3 | Key completion: the keys a type or a spread's template declares and the map hasn't written, and the members of a path after `$.` and `.` | server | LS1 | M |
| LS4 | Formatting, by the text `aontu fmt` writes | server | nothing | S |
| LS5 | Document symbols: the outline of a document's keys | server | LS1 | S |
| LS6 | References and highlights: every reference that reads the path under the cursor | server | LS1 | M |
| LS7 | Rename: a key and every reference to it, as one edit, or a refusal that names the site it can't rewrite | server | LS6 | M |
| LS8 | Code actions, starting with the one whose edit is already decided: remove an entry that `trim --check` reports. Others follow as findings gain repairs | server | LS1 | M |
| LS9 | A JetBrains client through LSP4IJ, as thin as the three under `editors/` | client | nothing | S |

Progress on 2026-11-22. LS4 is built in both servers: formatting
answers with the text `aontu fmt` writes, one edit over the whole
document, none where it already is that text, and `null` where the
document doesn't parse. #747, which the order puts before it, is fixed
in both formatters in the same change: a comment on its own line
before a later `&:` entry keeps its line.

Progress on 2026-11-23. LS1 is built in both ports. `computePathAt`
and `PathAt` answer what a cursor is on, a key, a value or a
reference, and the path that stands there, with the absolute path a
reference reads; `computeSitesOf` and `SitesOf` answer every site that
writes a path, as `model why` reads them. A new shared-row mode, `at`,
holds the two ports to one answer in the 91 rows of
`test/spec/cursor.tsv`. #858 is fixed with it: two diagnostics alike
in range, code and message are sent once. #320 is still open: placing
a diagnostic sited in an included file needs the site of the include
in the open document, which neither parse keeps. Two parser faults
leave the mapping without an answer: a reference inside a call's
arguments is sited differently in each port (#327), and the second
reference of a conjunction is sited at the first in both.

Progress on 2026-11-24. Both faults are fixed in both parsers, and
with them a third, `+7`, which each port sited at a different column.
The cause was one rule in aontu's own grammar: an operator's result
was sited at the first token of the whole expression. It is now sited
where it is written, a prefix's at the operator and an infix's at its
first term, which is ruling 65 of the definition in its general form.
The cursor answers on a reference in a call and on a later operand,
and #327 and #391 are settled with it; the rows are in
`test/spec/site.tsv`. Nothing in the parser library changed. Go reads
a prefix operator's place back from its operand's, since the pinned
library gives an evaluator no token for the operator. The library has
one from 0.6, so Go takes the token when the pins rise. The
difference is registered in
[DIVERGENCE.md](../DIVERGENCE.md#structural-divergences).

Progress on 2026-11-25. LS9 is built: `editors/jetbrains/` holds a
template for LSP4IJ and a README, and nothing else. The template gives
the command `aontu lsp`, `cmd /C aontu lsp` on Windows where the npm
entry point is a shim, and one mapping, the pattern `*.aontu` as the
language `aontu`. The client carries no grammar: a JetBrains IDE reads
`editors/vscode` as a TextMate bundle, so the published grammar's one
copy serves both. `ts/test/editors.test.ts` holds the template to the
command and the extension the other clients use, and to the fields
LSP4IJ reads. No JetBrains IDE runs where the client was built, so it
was checked against the parts of one that do: the template by the
reader of LSP4IJ 0.30.1, on Linux, macOS and Windows settings; the
bundle by IntelliJ's TextMate library, build 261.27258.169, which
found the grammar and coloured a sample; and both servers through
LSP4J 1.0.0, the protocol library LSP4IJ ships, which read every
answer of a session alike from each. Opening a file in an IDE, and
the Windows command on Windows, are still to be tried by hand.

Progress on 2026-11-27. LS2 is built in both servers. Hover on a key
shows what unified at its path, containers included, and on a
reference what stands at the path it reads; go to definition on
either answers every site `model why` lists for that path, a site in
an included file being a location in that file. The library answers
are `describeAt` and `definitionAt` (`DescribeAt` and `DefinitionAt`
in Go), held to one answer by two new row modes, `describe` and
`define`, in 99 rows of `test/spec/cursor.tsv`. A differential probe
of both servers, hover and definition at every character of fourteen
documents, 2,346 requests, found one difference left, which is not the
servers': through a call's argument, `model why` lists the value the
argument read in TypeScript and not in Go. Three things changed on the
way. The kind under a hover is one word in both ports, which settles
#859. Ruling 50 is applied to an include: a value the include loads is
sited in its own file in both ports, which settles #845, and the site
keeps a record of where the include is written, from which the cursor
finds the key. A conflict between a value from an included file and
one the document wrote is placed at the document's operand, and an
error in the value an include loads at the include's `@`, which
settles the part of #320 those reach; an error deeper in the included
file, with no operand in the document, is still placed at that file's
row and column.
One limit is documented, not fixed: the servers evaluate an open
document's text, so a relative include is read from the server's
working directory, not from the document's folder.

Progress on 2026-11-27, later. LS3 is built in both servers. At a key,
completion offers the keys the map takes once unified and has not
written, from a type or a spread's template; after a dot in a
reference, the members of the path, across includes. The library
answer is `membersAt` (`MembersAt` in Go), held by a new row mode,
`members`, in 79 rows of `test/spec/cursor.tsv`; a probe of both
servers at every character of 22 documents, 1,430 requests, found no
difference. Completion reads the document with the word being typed
taken out, the reference being typed standing as `any` and open
brackets closed, so a half-written document still answers; a second
unfinished edit elsewhere leaves the general list. The probe found a
parser throw on an include written as a key, which took the TypeScript
server down once the cursor module read such a text; the module now
answers nothing there, and the throw itself is not filed. Review then
found seven cases the first build missed: a segment such as `true`
inserted bare, a control character left unescaped, a relative reference
after `+` or `*` or under a key chain, a quoted segment with an escape
or single quotes, a map with a size constraint, and a map or a
reference in a group. Both servers now read the reference with the
parser, as the engine reads it, and 25 rows hold the cases.

Progress on 2026-11-27, LS5. Document symbols are built in both
servers, which advertise `documentSymbolProvider`. The outline is of
what the document writes, read from the parse: each key where it is
written, so a key written twice is two symbols and a key chain nests,
a list's elements named by position, a spread's template named `&`,
and the keys of a map a call takes as an argument, a generator's
template among them. A key that holds an include is a symbol, and the
keys of the file are not. A declaration writes no key and is no
symbol. The range runs from the key to the end of the value, over
brackets, quoted text and comments, and the selection range is the
key; the kind is the LSP `SymbolKind` of the value the key is written
with, Variable for anything that is not a map, list or scalar. The
library answer is `symbolsOf` (`SymbolsOf` in Go), with `computeSymbols`
and `Symbols` in the servers, held by a new row mode, `symbols`, in 33
rows of `test/spec/cursor.tsv`, which both engines wrote alike. A
range on a line that names a fixture depends on where the fixtures
are, so both runners count a place after the fixture's name as the row
writes it. A probe of both servers over 50 documents found no
difference. A key the cursor cannot find, spelled with an escape or an
include in parentheses, has no symbol, as it has no hover.

Progress on 2026-11-27, LS6. References and highlights are built in
both servers, which advertise `referencesProvider` and
`documentHighlightProvider`. On a key or a reference, references answer
the sites that write the path it names, the ones go to definition
answers, where the client asks for the declaration, then every
reference that reads the path, in order of file, line and character;
a highlight answers the same within the open document, a site as Write
and a reference as Read. The references are found by a walk of the
parsed tree that enters a constraint's arguments, each read by the
path the parser records for it, as the engine's `plainRefPath` reads
it, so a relative reference, one under a key chain and one in a list
are all read where they stand, and so is one alone in a group. By
ruling 16, a reference in an included file is a location in that file,
ranged by its span as written there, read from the text the include
loaded: Go's parse keeps it, and TypeScript's include record now keeps
it too. Review found the first build ranging such a reference by its
spelling from its site, which a group or a quoted segment made wrong;
three rows over a second fixture, `cursor_refs_written.aontu`, hold
the fix. The library answer is `referencesAt` (`ReferencesAt` in Go),
with `computeReferences`, `computeHighlights`, `References` and
`Highlights` in the servers, held by a new row mode, `refs`, in 34 rows
of `test/spec/cursor.tsv`, 37 with the review's, which both engines
wrote alike, with a new fixture, `cursor_refs.aontu`, whose references read the including
document. A probe of both servers, references with and without the
declaration and highlights at every character of 57 documents, found no
difference. Three limits stand. The sites are those `model why` lists,
so a path that a reference writes has that reference and the value it
reads among its sites, and a document that does not evaluate has none.
An alias name's uses are not followed. Hover, definition and
references still do not start from a reference in a group or among a
constraint's arguments, which the cursor does not find.

Progress on 2026-11-27, LS7. Rename is built in both servers, which
advertise `renameProvider` with `prepareProvider`. On a key it renames
the key's path, and on a reference the path up to the segment the
cursor is in. The edit is read from the parse, not from the sites
`model why` lists: the key at every place the parse writes the path,
in the document or in an included file, and the segment that names it
in every reference that reads the path or a path inside it, relative
ones included, where the reference spells it. Each file it edits must
be under the workspace root, the first folder or `rootUri` of
`initialize`, else the document's folder. By ruling 17 the whole
rename is refused, the message naming the site, where no edit of text
keeps the document true: a key a generator makes (`pack`, `each`,
`apply`, `emit`, a `match` outside a spread), a key a pattern matches
(`keyed` or a `match` in a spread), a key `key()` reads, a key a
spread's template writes, a key written `%n:`, a site in a bundled
model, a package, a file outside the root or one whose text the server
does not hold, a key or reference it cannot find as written, a path no
key writes, and a new name that needs an escape or is taken. Read most
conservatively, a path a reference copies is refused where the copy is
written or read, as an instance of a type writes the type's keys, rather
than renamed at every copy; that is the question the ruling leaves
open. The library answer is `renameAt` (`RenameAt` in Go), with
`computePrepareRename`, `computeRename`, `PrepareRename` and `Rename`
in the servers, held by a new row mode, `rename`, in 79 rows of
`test/spec/cursor.tsv`, which both engines wrote alike. A probe of both
servers, prepare rename and rename to two names at every character of
96 documents, 12,271 requests, found no difference.
Review then found four cases the first build missed, now fixed in both
ports. An included file the client has open with text other than the
file's is refused, since the rename read the file the parse read and its
places are not the buffer's; both servers pass the open documents' texts
to the analysis. A key or a reference in a file included at two places
is refused where the same text is also another path's. A literal key
that `at()` steps by is renamed with the key, and `at()` that may read
it by a computed key, by position, for every member of a `pack` or
from an unknown map is refused; `pack`'s third argument, where it is a
literal, names the generated key and reads none. A new name is refused
where a key or a reference written with it does not read back as it once
the document unifies, `.` among them, and so are `&` and a name starting
with `%`: TypeScript refuses `$.a."%x"` and Go reads it, a divergence of
the engines not yet resolved. Ruling 57 resolved it: both read the key,
and rename allows such a name below the root (C1's progress note). The rows are 99 now, and a probe of 140
documents, 18,370 requests, found no difference.

Progress on 2026-11-27, LS8. Code actions are built in both servers,
which advertise `codeActionProvider` with the one kind `quickfix`. The
one action is the one whose edit was decided: removing an entry that
`trim --check` reports. It is offered where the requested range meets
the entry, and its edit deletes every place the document writes it, as
the outline ranges them: the key and its value, with the line where it
stands alone on a line that ends, a comment after it included, else
the comma beside it, else the blanks that part it from its neighbour,
overlapping deletions joined. The servers publish no diagnostic for
what trim finds, so the action is offered by range alone and is
attached to none. It is not offered where a place that writes the
entry is not found as written or is in an included file, where two
paths share the spelling trim reports, or where the text without it
does not unify to what the document unifies to, which a key chain's
last key is. The library answer is `actionsAt` (`ActionsAt` in Go), with
`computeCodeActions` and `CodeActions` in the servers, held by a new row
mode, `actions`, in 26 rows of `test/spec/cursor.tsv`, which both
engines wrote alike; twinned tests apply each edit and find that trim
no longer reports the entry. A probe of both servers, code actions over
every line range of up to three lines and at every character of 126
documents, 6,159 requests, found no difference, and rename, whose
module changed with it, probed again over the same documents, 15,988
requests, found none. Each request runs
`trim --check`, which evaluates the document once for each entry it
could remove.

Each feature lands in both servers with the same answer, and in
`docs/lsp.md` and
[wire-your-editor.md](../docs/how-to/wire-your-editor.md) in the same
change. The order of the table is the recommended order: LS2 to LS4
are what a writer feels first.

### Questions for the ruling on part 3

16. **How far across files.** A definition or a reference can sit in
    an included file. Ruled 2026-11-21: the server answers from the
    evaluation it already runs for diagnostics, so it reads what the
    document's includes read under the same capability, and nothing
    more. The other choice kept every answer inside the open document,
    as the alias features are kept today.
17. **What rename refuses.** Ruled 2026-11-21: it edits only files
    under the workspace root, and refuses the whole rename, naming the
    site, where no edit of text keeps the document true: a key a
    generator makes, a key read through `key()`, a key a pattern
    matches, and a site in a package. The other choice renamed what it
    could and listed the rest.

## Part 4: a short form for a key pattern

CUE holds every key that a pattern admits to a schema, as
`[=~"^env_"]: string`. aontu says the same with a guarded spread. The
other plan lists a short form as L2, and
[G1](capability-review/g1-constraint-algebra.md) records the first
proposal for one, N3, as deferred on 2026-08-28.

### The pattern today

```cue
cfg: {
	[=~"^env_"]:  string
	[=~"_port$"]: int & >0
}
cfg: {
	env_name:  "prod"
	http_port: 8080
	other:     true
}
```

```aontu
cfg: {
  &: match(key(0), re("^env_"), string, any)
  &: match(key(0), re("_port$"), integer & above(0), any)
}
cfg: {
  env_name: prod
  http_port: 8080
  other: true
}
```

Both answer:

```json
{ "cfg": { "env_name": "prod", "http_port": 8080, "other": true } }
```

Three things hold in both languages and both engines:

- A key that two patterns admit is held to both. `env_port: "x"` is
  refused by each.
- A key that no pattern admits is left alone, as `other` is.
- The JSON Schema importer already writes `patternProperties` as this
  guarded spread, and `additionalProperties: false` beside it as a
  spread whose last argument is `nil`.

### A seal differs

In CUE a pattern in a definition admits the keys it matches. In aontu
a spread declares no key. An instance of a `type()` refuses even a key
that its own pattern admits, as `closed`. So a type that takes
patterned keys is held open, and closed again by the spread's last
argument:

```cue
#Env: {[=~"^env_"]: string}
cfg: #Env & {env_name: "prod"}
```

```aontu
Env: type(open({ &: match(key(0), re("^env_"), string, nil) }))
cfg: $.Env & { env_name: prod }
```

Both answer:

```json
{ "cfg": { "env_name": "prod" } }
```

Both refuse `other: 1` there, CUE as `field not allowed` and aontu as
`literal_nil`.

### The short form

aontu, as KP1 built it:

```aontu
short: { &: keyed(re("^env_"), string), env_name: prod }
only: { &: keyed(re("^env_"), string, nil), env_name: prod }
```

`keyed(p, t, e?)` means `match(key(0), p, t, e)`, with `any` where `e`
is left out, and each engine carries it out by that match. Canon, the
hash form, the text of a refusal and a loss report write `keyed` under
its own name, since
[ADR-080](../ADR.md#adr-080--canon-writes-a-builtin-under-its-own-name)
has canon never write one builtin as another: what an engine builds to
carry out a call has no text of its own. So the two spellings are two
canonical forms with two hashes. L2 asked that they share one, and
that condition can't stand beside ADR-080. Each line was
`unknown_function` in both engines until KP1 built it.

This section first had the call rewritten as it is read, so that canon
wrote the guarded spread, and KP1 was first built so. The owner
pointed to ADR-080 on 2026-11-24, before that change merged, and KP1
was corrected in the same change.

The other spelling proposed was N3's, a pattern in the key, which
ruling 18 did not take:

```aontu
form: { &re("^env_"): string, env_name: prod }
```

It is the shortest, and it is syntax. Today it is a parse error,
`unexpected`, in both engines, and it would change the key production
of the four published grammars and of both parsers.

### The tasks of part 4

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| KP1 | `keyed(p, t, e?)`: the guarded spread as one call, read as the `match` it means | built-in | nothing | S |
| KP2 | Its section of the reference, a how-to on holding keys to a pattern, and its row of the guide for CUE users | docs | KP1 | S |

KP1 delivers what
[a built-in task delivers](#what-a-built-in-task-delivers), and
records in G1 that N3 is taken up.

Progress on 2026-11-24. KP1 is built in both engines. Each engine
carries the call out by the `match` on `key(0)` it means, and writes
it as `keyed` wherever a reader sees it: canon, the hash form, a
refusal, `model why`, a hover and the exporter's loss report. The
exporter writes `patternProperties` for it. The count is `keyed`'s
own, two or three, and a refusal for it names `keyed`. The formatter
keeps the spelling the author wrote, and both language servers list
the name. The rows are the 54 of `test/spec/keyed.tsv`. In the
definition `Val.keyedCall` is its meaning, and rows yk0 on of
`test/spec/def-trial.tsv` are generated from it. A probe of 432
documents, each written both ways, found the same meaning in both
engines, `keyed` in every canon, and every canon reading back to
itself. `subsume` compares such a spread by its text, so a `keyed`
call against the `match` it means is `undecided`, and a row holds
that. A test in each port now holds every canon row of the shared
suite to ADR-080. The wording of a wrong count is corrected in the same change,
since it would have said `keyed takes one to three arguments`: the
message now words each interval the signature table declares.

Progress on 2026-11-25. KP2 is written, apart from its row of the
guide for CUE users, which waits on CG4 as the guide does. The
reference gains a section, "Key patterns: `keyed`", after the one on
spreads: what the call holds, its rules for `nil`, several patterns, a
list, a call outside a spread and a seal, and what canon, the hash,
`subsume` and the JSON Schema export make of it. A how-to,
`docs/how-to/hold-keys-to-a-pattern.md`, solves the task in four
steps, and the pages on spreads and on sealing point to it. Every
example on both pages is run by the documentation tests.

### Questions for the ruling on part 4

18. **The spelling.** Ruled 2026-11-21: a call named `keyed`. L2 asks
    for a named form, and G8 prefers a function to a token. `keys` was
    passed over because it reads as the list of a map's keys. The
    others were N3's key form, `&p: t`, and no short form, with the
    guarded spread taught as the idiom.
19. **A seal.** Ruled 2026-11-21: unchanged. The short form means
    exactly the guarded spread, so a sealed map and a type's instance
    still refuse a key that only a pattern admits, and the guide for
    CUE users says so. The other choice followed CUE: a key that a
    pattern admits would count as declared. That is a new rule of the
    seal in the definition, and the short form would stop being a
    spelling.

## Part 5: OpenAPI

The other plan lists this as L3, a layer over the JSON Schema
importer that [G12](capability-review/g12-jsonschema-fidelity.md)
built.

**Deferred.** Ruled 2026-11-21, on questions 20 and 21: OpenAPI
support is to be added separately. None of this part's tasks is taken
up under this plan, and none is in
[The order across parts](#the-order-across-parts). What the part found
stands as the record for that work.

### What CUE does with a document

`cue import openapi+yaml: api.yaml` reads this document, and
`cue def --out openapi+yaml` writes one back:

```yaml
openapi: 3.0.3
info: {title: Pets, version: 1.0.0}
paths: {}
components:
  schemas:
    Pet:
      type: object
      required: [id, name]
      properties:
        id: {type: integer, format: int64}
        name: {type: string}
        tag: {type: string, nullable: true}
        photo: {type: string, format: byte}
        owner: {$ref: '#/components/schemas/Owner'}
    Owner:
      type: object
      required: [email]
      properties:
        email: {type: string, format: email}
```

- **The import** makes each member of `components.schemas` a
  definition, `#Pet` and `#Owner`, and `info` a pair of defaults. It
  reads no operation: a document with a path and a response imports to
  its schemas alone.
- **The export** writes OpenAPI 3.0.0: each definition as a member of
  `components.schemas`, a reference between two as a `$ref`, and
  `paths: {}`.

### What aontu does with one today

No verb reads the document. `aontu jsonschema import` reads one
component of it, through a one-line schema that refers into it. With
the document as `api.json` and `{"$ref":"api.json#/components/schemas/Pet"}`
as `pet.json`, both engines write:

```sh
$ aontu jsonschema import --doc api.json api.json pet.json
id: meta(number & mulof(1), { format:"int64" })
name: empty()
tag?: meta(empty(), { nullable:true })
photo?: meta(empty(), { format:"byte" })
owner?: email: meta(empty(), { format:"email" })
```

Keyword by keyword:

| In the document | CUE's import | aontu today |
|---|---|---|
| `nullable: true` | `null \| string` | carried as `meta()` and not applied, so `tag: null` is refused |
| `format: int64` | `int64` | carried as `meta()` |
| `format: byte` | `string` | carried as `meta()`: any string is admitted |
| a `$ref` to another component | a reference to its definition | followed, and written inline |
| the operations under `paths` | not read | not read |
| the document as YAML | read | refused, `jsonschema_schema`: the importer reads JSON |
| the whole document as the schema | n/a | `meta(any, …)`: every key is an unknown keyword, and anything is admitted |

The other way, `aontu jsonschema --at Pet` writes one 2020-12 schema
with its references inline, and leaves a `type()` entry out unless
`--at` names it. OpenAPI 3.1 takes a 2020-12 schema as it is. OpenAPI
3.0 doesn't, and G12 lists export to an older draft as a non-goal.

### The tasks of part 5

Deferred by ruling. They are listed as they were proposed.

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| OA1 | The OpenAPI 3.0 dialect in the importer, as a rewrite into 2020-12 like the earlier drafts': `nullable`, the boolean `exclusiveMinimum` and `exclusiveMaximum`, and the OpenAPI formats, `int32` and `int64` as bounds and `byte` as base64 text. 3.1's base dialect is 2020-12 with four annotation keywords | importer | P0 | M |
| OA2 | `aontu openapi import <file>`: each member of `components.schemas` as a `type()` under one key, a reference between two kept as a reference, the losses reported as the JSON Schema importer reports them. It reads JSON and YAML | verb | OA1 | M |
| OA3 | `aontu openapi <file>`: a document's `type()` entries as the `components.schemas` of an OpenAPI 3.1 document, a reference between two written as a `$ref` | verb | P0 | M |
| OA4 | The operations as a model: paths, parameters, and request and response bodies. Its shape is settled when the task starts, with `voxgig/apidef`, which L3 names, as the reference | verb | P0, OA2 | L |
| OA5 | Kubernetes custom resource definitions: the `openAPIV3Schema` of each version, with the `x-kubernetes-*` family applied | importer | OA1 | M |
| OA6 | A how-to and a use case: check data against the schema of a published API | docs | OA2 | S |

OA1's `byte` stands on BT2 of part 7. OA2's YAML stands on ruling E
of [IO-FORMATS.0.md](IO-FORMATS.0.md#the-rulings), a verb that reads
a data file by its extension. OA4 meets ADR-001 early: `voxgig/apidef`
is an npm package, so its model either gets a Go port or is written
as an aontu document that both engines read.

One defect sits on this route. A `vet` finding for a value read from
an included JSON or YAML file names a different file in each port, and
neither gives its place
([#887](https://github.com/aontu-lang/aontu/issues/887)). OA6's use
case is the first to meet it.

### Questions for the ruling on part 5

20. **How far support goes.** Ruled 2026-11-21: deferred. OpenAPI
    support is to be added separately. The recommendation was schemas
    first, in both directions, OA1 to OA3, which is all CUE has, with
    the operations, OA4, as a step of their own. The other choices
    were schemas only, and the operations from the start.
21. **The export to 3.0.** Ruled 2026-11-21: deferred with question
    20. CUE writes 3.0.0 and nothing newer. The recommendation was
    that aontu write 3.1 only, so that G12's non-goal stands. The
    other choice added a writer for the older dialect, which the
    importer's rewrite can't be run backwards to give.

## Part 6: host values on the command line

[#862](https://github.com/aontu-lang/aontu/issues/862) is the gap: a
document that reads a `$name` can be evaluated from a program and not
from a shell.

### What CUE does with a tag

With `env: string @tag(env)` and `replicas: int @tag(n, type=int)` in
`v.cue`, both releases answer:

```sh
$ cue export v.cue -t env=prod -t n=3
{
    "env": "prod",
    "replicas": 3
}
```

- A value is text unless its tag declares a type, so `n` needs
  `type=int`, and `-t n=x` is refused as an invalid number.
- A tag that no file declares is refused: `no tag for "nope"`.
- Without the tags the export is refused, `env: incomplete value
  string`.

### What aontu does with a variable today

With `env: $env` and `replicas: integer & $n` in `v.aontu`, both
engines answer:

```sh
$ aontu v.aontu
[aontu/unknown_var]: Cannot unify values at path $.env
$ aontu --var env=prod --var n=3 v.aontu
aontu: unknown option --var (try --help)
```

`vet`, `hash`, `trim --check` and `model get` refuse the document
with the same code. Both APIs bind the names, `ctx.vars` in TypeScript and
`UnifyVars` in Go, and the trust contract counts the bindings as the
third input of an evaluation
([trust.md](../docs/trust.md#clause-1-hermeticity)). A flag adds no
kind of input.

### The options

aontu, proposed:

```sh
$ aontu --var env=prod --var n=3 v.aontu
{
  "env": "prod",
  "replicas": 3
}
```

- **`--var name=value`** reads the value as aontu source, as
  `aontu model set` reads the value it is given. `n=3` is an integer,
  `env=prod` a string and `'tags=[a, b]'` a list.
- **`--var-text name=value`** reads the value as text whatever it looks
  like. A step that passes a short commit hash needs it:
  `--var sha=1234567` would bind an integer on the day the hash is all
  digits.
- **`--vars <file>`** binds every top-level key of a document, for a
  set of values that is kept under review.
- **A `--var` or `--var-text` that no document of the run reads is
  refused**, as a usage error, as CUE refuses a tag that no file
  declares. A key of a `--vars` file that nothing reads is accepted,
  so one file of values serves several documents.

There is no reading of the environment, the clock or the host's name,
which CUE gives with `-T`. The trust contract refuses each, and a
shell passes one where it is wanted, as `--var-text user="$USER"`.

### The tasks of part 6

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| HV1 | `--var` and `--var-text` on every verb that evaluates a document, in both commands, with one help text, and the refusal of one that no document reads | CLI | nothing | M |
| HV2 | `--vars <file>`: the bindings from a document whose keys are the names, a key that nothing reads being accepted | CLI | HV1 | S |
| HV3 | The same bindings in the REPL and in the tools of the MCP server | CLI | HV1 | S |
| HV4 | The command line in [inject-host-values.md](../docs/how-to/inject-host-values.md) and [validate-in-ci.md](../docs/how-to/validate-in-ci.md), and the options in the reference | docs | HV1 | S |

HV1 closes #862. Its options come under the review of every argument
that [#340](https://github.com/aontu-lang/aontu/issues/340) asks for.
By ruling 24, `hash` and `breaking` are among HV1's verbs and name the
bindings in their reports, and `publish` and the package verbs refuse
the options.

Progress on 2026-11-22. HV1 is built in both commands, and the two
answer alike on every case the parity probe put to them. Three choices
were made in the building:

- **What counts as read.** The documents named on the command line are
  parsed, their includes with them, and a binding none of them reads is
  refused. A template, a folder or a document that doesn't parse can't
  say what it reads, so a run with one refuses no binding as unread.
- **A binding is a value.** One whose source still reads a path or a
  variable once evaluated alone is refused, since a binding that
  points into the document has no meaning the rulings give it. The
  commands refuse it as a usage error. The engines' own option,
  `hostVars` and `HostVars`, let it through until 2026-11-25, and the
  ports then read `$.k` bound through a variable differently, which
  was recorded here and nowhere that ADR-001 asks. Both engines now
  refuse it where the document reads it, as `invalid_var_kind`, with
  rows in `test/spec/var.tsv`.
- **The REPL refuses the options** until HV3 gives it bindings of its
  own, and `fmt` refuses them with the package verbs, since it
  evaluates nothing.

A bound value is sited at the option that bound it, `--var n`, with its
text kept for an error frame to quote, in both engines. HV4 is written
the same day: the how-to on host values gains the command line, the CI
how-to a line, and the API reference the options, `hostVars` and
`HostVars`. HV2 is built the same day too: `--vars <file>` binds each
top-level key as its value's canon, accepts a key no document reads,
and refuses a name a `--var` binds as well, as bound twice; the rulings
left that case open, and refusing it can be relaxed later where
allowing it could not be withdrawn. HV3 follows on the same day: the
REPL takes the three options when it starts, in both commands, and
refuses none as unread; the MCP server's tools take `vars` and
`varsText`, refused as the options are, and `jsonschema_import` refuses
them. Part 6 is built.

### Questions for the ruling on part 6

22. **The options.** Ruled 2026-11-21: the three above, with `--var`
    reading aontu source. The other choices followed CUE, with `--var`
    reading text and a second option reading source, or gave `--var`
    alone. Both readings are needed either way, since no built-in
    turns text into a number.
23. **A binding that no document reads.** Ruled 2026-11-21: a `--var`
    or `--var-text` that no document reads is refused as a usage
    error, as CUE refuses one. It catches a misspelt name where the
    right name has a default. The recommendation was to accept it, as
    both APIs accept one today, so that one set of options serves
    several documents.
24. **Pinning under bindings.** A hash taken under bindings is the
    hash of one deployment and not of the model. Ruled 2026-11-21:
    `hash` and `breaking` take the options and name the bindings in
    their reports, and `publish` and the package verbs refuse them,
    since a package is published with no host. The other choice kept
    the options off `hash` and `breaking` as well.

One question followed from the ruling on 23:

29. **A key of a `--vars` file that no document reads.** Ruled
    2026-11-21: accepted, so one file of values serves several
    documents, and the refusal stays with the options written on the
    command line. The other choices refused it too, or accepted it
    with a notice.

## Part 7: binary types: bytes, sized numbers and multipliers

"Binary types" is read here as one row of the comparison: bytes, the
sized numeric types such as `uint8`, and multipliers such as `1Ki`.
The rulings took each in turn.

### Bytes

```cue
import "encoding/base64"

key:  bytes & 'k\x01\xff'
text: base64.Encode(null, "hello")
back: "\(base64.Decode(null, "aGVsbG8="))"
```

```aontu
B64: hide(string & re("^([A-Za-z0-9+/]{4})*([A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$"))
key: $.B64 & "awH/"
```

Both answer, for `key`:

```json
{ "key": "awH/" }
```

CUE writes bytes to JSON as base64 text, so the two agree at the
output. aontu holds that text and can check its alphabet. It has no
spelling for `text` or `back`, which CUE answers as `"aGVsbG8="` and
`"hello"`: no built-in encodes or decodes.

Three more things hold today, in both engines:

- `'…'` is a string, and `'k\x01\xff'` is three characters: `k`,
  U+0001 and `ÿ`.
- An include of a binary file is refused, `include_extension`. Named
  by `--text-ext`, the file is read as text, with each byte that is
  not UTF-8 replaced, and the two ports count the replacements
  differently
  ([#889](https://github.com/aontu-lang/aontu/issues/889)).
- The JSON Schema importer carries `contentEncoding` as an annotation.

aontu, proposed:

```aontu
text: encode("hello", base64)
back: decode("aGVsbG8=", base64)
code: encode("k", hex)
```

They would answer `"aGVsbG8="`, `"hello"` and `"6b"`. Today each is
`unknown_function` in both engines. An encoding acts on a string's
UTF-8 bytes, as the `uri` convention of `esc` does already. `decode`
refuses text that decodes to bytes that are not UTF-8, because a
string holds characters, so binary data stays in its encoded form from
the file to the output. The proposal was first written over `esc` and
`usc`, and ruling 26 gave the encodings built-ins of their own.

Ruling 30 then changed ruling 25: bytes are a type, made by a call,
which is ST5 of [part 10](#part-10-more-scalar-types). `encode` and
`decode` stay as conversions of text. The formats of BT2 stay for
data, which spells bytes as a string, and the include of BT3 yields a
value of the type.

### Sized numbers

```cue
a: uint8 & 200
b: int64 & 9223372036854775807
```

```aontu
Num: type({
  uint8: integer & min(0) & max(255)
  int64: (integer | biginteger) & min(-0d9223372036854775808) & max(0d9223372036854775807)
})
a: $.Num.uint8 & 200
b: $.Num.int64 & 0d9223372036854775807
```

Both answer:

```json
{ "a": 200, "b": 9223372036854775807 }
```

[G1](capability-review/g1-constraint-algebra.md) records sized kinds as
not being built, because a `type()` block of named constraints says
them, and
[name-a-reusable-constraint.md](../docs/how-to/name-a-reusable-constraint.md)
shows the block. The 64-bit name shows what the block costs to get
right: two kinds, both bounds as exact literals, and the lower one
spelled `-0d…`. A 64-bit bound written as a plain literal is refused,
`invalid-arg`, and `0d-…` is a bare string.

### Multipliers

CUE reads `1Ki` as `1024` and `2M` as `2000000`. aontu reads each as a
bare string, which is what a Kubernetes quantity is: `memory: 1Gi`
reaches the manifest as text.

### The tasks of part 7

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| BT1 | `encode(s, name)` and `decode(t, name)`, for `base64`, `base64url` and `hex`, over a string's UTF-8 bytes | built-in | nothing | M |
| BT2 | The same three as names `format()` reads, each a grammar of RFC 4648 under `grammar/format/`, so `format(base64)` admits the text | constraint | nothing | S |
| BT3 | An include reads a file's bytes, for the extensions an option names, as `--text-ext` names text. It yields a `bytes` value, by ruling 30 | include | BT1, ST5 | M |
| BT4 | The sized numbers as a bundled model, `@"aontu:num"`: the integer names CUE predeclares, and `Float32`, each a `type()` | model | nothing | S |
| BT5 | A how-to on carrying binary data, and a pointer to the bundled names from `name-a-reusable-constraint.md` | docs | BT1, BT4 | S |

BT1 delivers what
[a built-in task delivers](#what-a-built-in-task-delivers) for each of
its two names, with a code for a name that is no encoding and a code
for text that doesn't decode. Two of the others change a decision on
record, and each lands with the record it changes: BT2 adds names
beside the nineteen JSON Schema formats of
[ADR-059](../ADR.md#adr-059--a-format-is-a-grammar-aontu-reads-and-runs-itself),
and BT3 adds a row to ADR-012's table of extensions.

Progress on 2026-11-26. BT1 is built in both engines. `encode(s,
name)` writes a string's UTF-8 bytes in the encoding its name is, and
`decode(t, name)` reads the string back; the three answers proposed
above are the ones both engines give. Four things the plan left open
were settled in the building, and each is the maintainer's to change:

- `base64` is written with its padding, as RFC 4648 asks by default.
- `base64url` is written without padding, as aontu's own hashes are
  and as a token is.
- `hex` is written in lowercase, and read in either case.
- `decode` reads the text `encode` writes and no other spelling of the
  same bytes, hex in capitals aside. A host decoder takes line breaks,
  missing padding and stray low bits, each differently in each port,
  so each engine spells the encodings out by hand. The cost is that
  padded base64url, or base64 wrapped in lines, is refused.

The codes are `encode_name`, for a name that is no encoding, and
`decode_malformed`, for text the encoding doesn't write or whose bytes
aren't UTF-8. The rows are `test/spec/encode.tsv`, the definition is
`Encoding.encode` and `Encoding.decode` in `spec/Aontu/Text.lean`, and
its generated rows are ec0 on of `test/spec/def-call.tsv`. The law that
`decode(encode(s, n), n)` is `s` is held by rows, and isn't proved.

Progress on 2026-11-27. BT2 is built in both engines. `base64`,
`base64url` and `hex` are names `format()` reads, each a grammar of
RFC 4648 in `grammar/format/`: `base64.abnf`, `base64url.abnf` and
`hex.abnf`. Both engines read the directory, so the grammars are their
whole registration. Four things were settled in the building, and each
is the maintainer's to change:

- Each format admits the empty string, which `encode` writes for `""`.
- The grammars hold the bits that pad the last character to zero, as
  `decode` does. One character of lookahead can hold them: the second
  character of a group is split by its low four bits and the third by
  its low two, so `aG==` and `aGVsbG9=` are refused. Over 1.5 million
  texts, generated and mutated, each grammar admits exactly the texts
  whose bytes `decode` reads. What remains is the one difference a
  grammar can't close: a format reads no bytes, so it admits text whose
  bytes are not UTF-8, `/w==` among them, which `decode` refuses.
- The three are not JSON Schema formats. `isDefinedFormat` and
  `IsDefinedFormat` leave them out, so the import asserts a `format` of
  those names only with `--format-grammar`, and refuses one under the
  format-assertion vocabulary, as before. `--format-grammar` can still
  name them. The export writes one as `x-aontu-format`, which the
  import reads back as the same format, with a loss reason of its own.
- The step bound of the recognizer, 1,000,000 steps, admits a base64
  text of about 210,000 characters, a base64url text of about 170,000
  and a hex text of about 500,000. A longer text is refused with
  `parse_failed`, as for any format.

The plan named ADR-059 as the record BT2 changes. The record has since
been rewritten, ADR-059 is gone, and ADR-105 covers formats now. It
says aontu reads and runs format grammars itself and names no list of
formats, so it needs no change for BT2. The rows are 60 more in
`test/spec/format.tsv`, two in `test/spec/jsonschema.tsv` and three in
`test/spec/jsonschema-import.tsv`, each answer agreed by both engines.

Progress on 2026-11-27. BT4 is built in both engines, after #658, so a
refusal sited in a bundled model frames the model's text in both.
`@"aontu:num"` is `aontu/num/num.aontu`, and `$.aontu.Num` holds
`Int8`, `Int16`, `Int32`, `Int64`, `Int128`, `Uint8`, `Uint16`,
`Uint32`, `Uint64`, `Uint128` and `Float32`, each a `type()`. A bare
`int8` is still a string. Three things were settled in the building,
and each is the maintainer's to change:

- The members are PascalCase, as `aontu:system`'s are, so the model
  writes `$.aontu.Num.Uint8` where the example above writes
  `$.Num.uint8`.
- The names to 32 bits are `integer` alone, as the example's `uint8`
  is, so `0d5` is refused by them. The 64-bit and 128-bit names are
  `(integer | biginteger)` with `0d` bounds, the lower one `-0d…`.
- `Float32` is a `number` from `-0d340282346638528859811704183484516925440`
  to `0d340282346638528859811704183484516925440`, the largest finite
  float32 magnitude, 3.4028234663852886e38, written exactly. A
  constraint cannot say a precision, so it bounds the magnitude only:
  `16777217`, which a float32 rounds, is admitted.

The rows are `test/spec/num.tsv`: each name at both its bounds and one
past each, a project narrowing a name, `vet` against one, the model's
canon and hash, and the bare word. The model is listed in
`docs/reference-language.md`, and `name-a-reusable-constraint.md`
points at it.

BT5 is written: `docs/how-to/carry-binary-data.md` carries a string's
bytes through `encode` and `decode` in the three encodings, keeps raw
bytes in their encoded form, and bounds a binary record's numbers with
`aontu:num`, pointing to `name-a-reusable-constraint.md` for names
built on the bundled ones. It names no `format()`, which waits on BT2.
Every example on it runs in the documentation tests, and both engines
print each answer it shows.

Progress on 2026-12-16, BT3. An include reads a file's bytes, for the
extensions `--bytes-ext` names, as a value of `bytes`: the file's own
bytes, read raw with no grammar, so an empty file is `bytes("")`. An
extension named by both `--text-ext` and `--bytes-ext` is a usage
error. By ruling 138, a package's `pkg.aontu` lists the extensions its
own includes read, as `pkg.text_ext` and `pkg.bytes_ext`. Its archive
admits files of exactly those extensions beside the source and data
ones, its manifest restates the lists, and its includes read them with
no flag. By ruling 140, a consumer's flags stop at a package's
boundary: a file inside another package reads by that package's
declaration alone, and the package verbs and the verification of a
pinned module read no flag, which ends a difference between the
engines. A malformed list is the new code `package_ext`. Rows in
`test/spec/file.tsv` and `test/spec/mod.tsv`. The handover lists the
choices settled in the building.

### Questions for the ruling on part 7

25. **Bytes: a kind, or text.** Ruled 2026-11-21: text in a named
    encoding. JSON has no bytes, CUE's own output is base64 text, and
    JSON Schema says it with `contentEncoding`. A kind would have been
    a new scalar in the lattice, canon, the four grammars, the
    definition and both ports. Changed 2026-11-21 by ruling 30: the
    kind offered here had a literal form, and a type made by a call,
    as issue #886 asks, was taken in its place.
26. **Where the encodings are spelled.** Ruled 2026-11-21: a pair of
    built-ins, `encode(s, name)` and `decode(t, name)`, which reads
    better for base64 and adds two names. The recommendation was the
    other choice, three conventions of `esc` and `usc`.
27. **Sized numbers.** Ruled 2026-11-21: a bundled model, BT4. It
    keeps G1's decision: no keyword, `a: int8` still a string, and
    each name an ordinary value that a project can narrow. The others
    left each project to write its own block, as today, or predeclared
    the names as CUE's are, which would reverse G1.
28. **Multipliers.** Ruled 2026-11-21: not adopted, since a bare `1Ki`
    is a string that documents rely on. The other choices put the
    constants in a bundled model, as `mul(4, $.aontu.Num.Gi)`, or read
    `1Ki` as a number, as CUE does.

## Part 8: root path references

[#884](https://github.com/aontu-lang/aontu/issues/884) asks that `$`
mean the root of the source file it is written in, so that a file's
own references stay valid wherever it is included, and that `$$` mean
the global root.

### What `$` means today

Both engines agree on each of these. With `a: 1`, `b: $.a` and
`c: .a` in `part.aontu`:

| The including document | Answer |
|---|---|
| `@"./part.aontu"`, at the top | `b` is `1` |
| `v: @"./part.aontu"` | refused, `no_path` at `$.v.b`: the entry document has no `a` |
| `a: 9` and `v: @"./part.aontu"` | `v.b` is `9`, the entry document's `a` |

The relative path `.a` reads the file's own `a` wherever the file
lands: in the third document `v.c` is `1`. So a file that is included
under a key can reach its own members by relative paths only, and its
`$` paths reach the entry document.

Three more facts bear on the change:

- `$$.a` already evaluates today, as `$.a` does, so the new spelling
  is valid text already and keeps its meaning.
- A captured path keeps its spelling. `q: relate() & path($.a)`,
  written in a file that is included under `v`, is refused as
  `rel_unresolved`: the node is at `$.v.a`.
- The bundled models write `$.aontu.System.Port` and the like. Under
  #884 each could be included under a key.

### What changes

- **`$` is the file's root.** In an included file a `$` path is read
  at the point of insertion: at the key it lands under, and at each
  member where the include stands in a spread's template. In the entry
  document `$` and `$$` are one.
- **`$$` is the global root**, the root of the entry document.
- **A file is whole where it lands** (ruling 36). Its declarations and
  destructure heads are read in the file, so the document of
  [#842](https://github.com/aontu-lang/aontu/issues/842) evaluates.
- **An address in the output is global** (ruling 35). A captured path
  or a relation's address written in an included file generates the
  address of its node in the output.
- **Every file changes at once** (ruling 34). There is no old reading
  to select: the changelog names the change, and a lint names each `$`
  path in a file that the run includes under a key.

A `$` in an included file is then read at each use, as a relative path
in a template is. That is the reading the issue plan's workstream on
copies, bodies and templates builds, so this part stands on it:
[Part 11](#part-11-the-open-issues) lists its issues.

### The tasks of part 8

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| RP1 | `$` as the root of its source file and `$$` as the global root, in the definition, both engines and the reference | language | the copies workstream of the issue plan | L |
| RP2 | A file is whole where it lands: its declarations and destructure heads are read in the file. Closes #842 | language | RP1 | M |
| RP3 | A captured path or a relation's address from an included file generates the global address | language | RP1 | M |
| RP4 | The lint that names each `$` path in a file included under a key, the changelog entry, and the bundled models and use cases moved to the new reading | tool | RP1 | S |
| RP5 | The reference's section on paths, and the row of the guide for CUE users | docs | RP1 | S |

RP1 lands before part 9 fixes its baseline, so the baseline already
reads `$` as the file's root and ruling 34 breaks no file twice.

### Questions for the ruling on part 8

34. **How existing files keep their meaning.** Ruled 2026-11-22: they
    don't; `$` is the file's root in every file from the release that
    brings it, with a changelog entry and a lint. The recommendation
    was the other choice, to bring the new reading by the file's
    version, with an older file keeping `$` as the global root.
35. **What a captured path generates from an included file.** Ruled
    2026-11-22: the global address, so that every address in the
    output names its node there. The other choice kept the spelling in
    the file.
36. **A file's names when it is included under a key.** Ruled
    2026-11-22: the file is whole, and its declarations and destructure
    heads are read in it. The other choice refused such a file with
    one code in both ports.

Progress on 2026-12-04. RP1 is built in both engines and the
reference; the definition's side is the companion task. A `$` path in
a file included below the top reads from where the file landed. The
include processor (`fileDepths` in `ts/src/lang.ts`, the `eachRawRef`
pass in `aonProcessor`, `go/source.go`) stamps each `$` path of the
loaded file with its depth below the file's root, counted as an
instance's path counts it, a template's `&` included; the end of the
whole parse (`rootPaths`, both ports) turns the depth into the landing
place, `froot` on `RefVal`, and leaves a path whose file landed at the
top absolute, so a top include and the bundled models read as before.
A filed path is not absolute: `RefVal.scope` reads it from `froot`,
and a parent step that would leave `froot` is `no_path`, sited where
the file wrote it. `$$` is `global` on `RefVal`, set where the `$` rule
meets a path already absolute, carried by `append`, and printed `$$`;
both language servers read `$$` in a reference's text. A captured path
keeps its spelling, and an `emit` body does not bind a filed path to
the node. Rows: `test/spec/root-paths.tsv`, 30 rows, every answer the
two engines agree on: the plan's table with the new answers (`v.b` is
1 beside `a: 9`), `$$` in the entry document and in a file, nested
includes, a template include whose two members read two landings, a
climb past the file's root, copies out of the file and out of a
template's member, the module shape of use case 11, a captured path,
and two `refs` rows. The cursor fixtures `cursor_refs.aontu` and
`cursor_refs_written.aontu` now write `$$`, which kept the rows'
meaning, and their ranges moved by one. Use case 11's gap 5 closes:
the module's own `$.defaults.port` reads under a nested import, and its
check now asserts it.

Choices settled in the building:

- **A copy is not a landing** (the coordinator's ruling, 2026-12-04). A
  `$` in an included file names the file's root where it landed; a copy
  of a value out of the file keeps that reading, as a `$$` path keeps
  the global root, and only a template's member is a fresh landing. The
  plan's "read at each use, as a relative path in a template is" means
  each instantiation of the template, not each copy. `froot` holds `&`
  where the include stands in a template, read from the instance's own
  path, and a clone or re-path that moves a path off its member fixes
  the member there (`landing`, both ports).
- **A file at the top keeps the absolute reading**, so a copy of a value
  from such a file reads the root as before.
- **A `$` path at the file's own root place**, a file that is only
  `$.x`, reads the member of the value it defines, and is `ref` where
  it was `no_path`.
- **`def-path.tsv` rows lf51 to lf53** (`refs.aontu` under `r`) are now
  `valid` in both engines; the definition's side moves them.

Three fixes followed review, in both engines. `landing` compares
through the member segment, so a copy from one member of a spread to
another keeps the first member's reading, and it reads a path as an
instance's only at the instance's depth (`fdepth` in TypeScript,
`fileDepth` in Go), which keeps nested templates apart. `find` checks
for recursion against the file-scoped target, so a file under a key
equal to its first `$` segment is no longer `recursion_unexpanded`. The
depth walk (`eachRef`, `generated`) gives an `each` or `pack` template
and an `emit` body's piece the member marker `&`, at every level of
nesting; `filter` and `apply` need none, since a filter's included
condition and its written twin answer alike and `apply` instantiates at
the call's own place.

RP2 will need the declarations and destructure heads of a file read in
the file: an alias body hoisted to the root is stamped with its depth
in the file, so its `$` paths need the file's landing too. RP3 will
need a captured path and a relation's address from a filed path to
generate `froot` joined to the segments, where `captureSpelling` now
keeps `$.a`, and `landPaths` to count a filed path's climbs from
`froot`.

Progress on 2026-12-04, RP3, RP4 and RP5. RP3 is built in both
engines. `captureSpelling` (`ts/src/val/PathFuncVal.ts`, `go/func.go`)
spells a filed path as its scope, `froot` with the member in place of
`&`, joined to the written segments, so `path($.a)` and every relation
address that is a captured path generate the node's place in the
output; `landPaths` (`ts/src/val/RefVal.ts`, `go/ref.go`) reads a
filed path in a relation's template as it reads an absolute one, which
answers as before, since a filed path writes no climb. A string literal
that `path` captures in an included file, `path("$.a")`, becomes the
`$` path it spells when the file is read (`fileDepths` in
`ts/src/lang.ts`, `aonProcessor` in `go/source.go`), so it is the
capture `path($.a)` there too, as the reference says. Rows:
`test/spec/root-addresses.tsv`, 24 rows, every answer the two engines
agree on: `relate() & path($.a)` at the top, under a key, beside an
entry `a`, under nested keys, its canon and its `rel_unresolved`; each
form of a capture (`$`, `.`, `..`, `$$` and text); a template with two
members, a copy out of a member, copies the file takes at the
template's stage, a template copied from a member and a template in a
template; a
relation map of paths with a relative path beside it and its edges;
`acyclic()` and `inverse()` with a `gen("key")` form, the edges and a
`reaches`; a `$$` address; a `pack` template; and a path in a
relation's template, under a key and at two members. Row `rp-capture`
of `test/spec/root-paths.tsv` moves from `"$.a"` to `"$.v.a"`. The probe
the RP1 note raised, a copy taken at a template's stage, agrees in both:
`$.b` and `.b` copied inside the included file, a copy out of a member,
a template copied from a member and a template in a template each name
the right member. No `def-*.tsv` row moved.
RP4: `aontu vet` reports each `$` path of a file that the run includes
below the top, schema or data, at severity `warning` with the `compat`
code `file_root_path` (`filedFindings` in `ts/src/vet.ts`,
`filedPaths` in `go/vet.go`), its errcodes row appended; five vet rows
at the end of `test/spec/root-paths.tsv` hold both ports to it, and
both runners now write a vet site in a fixture as `__FIXTURES__`. The
bundled models include nothing under a key, so none moved; use case
11's `service.aontu` comment no longer claims a nested import cannot
read its own `$` paths, and its archive pin, the lockfile, the
manifest golden and the README moved with the bytes, the use case's
check passing whole. Use case 01 is the one RP3 moved: its
`candidate-badref.aontu` lands under `candidate`, and its address
`path($.catalog...)` now generated `$.candidate.catalog...`, refused by
the catalog-address pattern before `relate()` could answer; it spells
`$$` now, and every use case passes. The record rows of the table above say the ADRs
are retired. RP5: the reference's paths table points at the root of a
file, which gains the address rule with a run example and the lint,
the include section and the first-class paths section say the same,
and the guide for CUE users maps CUE's reference to `$` and `$$`.

Choices settled in the building, each with the recommendation taken:

- **A relative capture keeps its spelling.** `path(.a)` and
  `path(..auth)` in an included file name their node from where they
  stand in the output already; making them absolute would change what a
  relative address means.
- **A literal text address is the capture it spells; a computed one is
  read from the global root.** A computed string, `path("$." + k)`,
  carries no file, so it reads as it does in the entry document.
- **The lint lives in `vet`.** It needs the run's includes, which
  `fmt --lint` never reads, and a warning on every bare run would stay
  after the file is moved. The language servers carry no diagnostic for
  it: the path is in another file than the one open.
- **The canon of a filed reference still prints `$`.** A template's
  residue in canon, `{&: {q: relate({kind: $.kind})}}`, reads back as
  the entry document's root; the definition's side or a later task
  decides whether canon writes the global address.

The definition's side of RP3 will need a captured `$` path and a
relation's address in a source to generate the landing joined to the
segments, a template's member in place of its marker, and a literal
text address read as the capture it spells.


Progress on 2026-12-04, RP2. A file is whole where it lands, in both
engines and the reference; the definition's side is the companion task.
The include processor marks the map an included file declares its names
in (`FILE_ROOTS` in `ts/src/lang.ts`, `fileRoot` on `MapVal` and
`markFileRoot` in `go/source.go`), and a map that splices a file at its
own top is marked with it. At the end of the whole parse, before
`rootPaths` places the `$` paths, `landNames` (both ports) takes each
marked map that landed below the top, deepest first: each name it
declares, its own and those its heads and value prefixes brought up, is
renamed for the landing (the file's scoped key, then the landing path),
every alias reference below the landing that names it takes the new
key, and the declaration moves to the document root, where the alias
machinery already reads it. The `$` paths in a moved body are placed at
the file's landing first, so one file at two keys holds two bodies. An
`export` of a landed file is spent at the parse and dropped there. Go's
`import_not_exported` refusal now carries the file of the head, which
it lost under a key. Rows: `test/spec/root-paths.tsv` from `rn-842` on,
28 rows, every answer the two engines agree on: #842's three files
verbatim (`test/spec/files/rootnames/`), the head's file under a key,
nested, twice, in a list, spliced into a map, a head under a key in a
landed file, a value prefix, a wrapped root, a template with two
members and a conflict in one, one name in two files, the entry's name
and a file's name not reaching each other, a missing export, a `$` path
in a body at two landings and in a template, a root list, a frame, and
a `refs` row. `alias.tsv`'s include-under-key rows now answer the
file's value. The `alias_not_toplevel` hint drops its sentence on
includes, in both ports.

Choices settled in the building:

- **Names are a landing's, not only a file's.** The same file at two
  keys declares two sets of names, so a `$` path in a body reads each
  landing. Recommended: keep.
- **A template's landing has one set of names for all its members.** The
  declaration sits at the root once; each member reads it. A `$` path in
  such a body has no one landing and is refused with `no_path` at the
  declaration (row `rn-body-template`), where the plan's "each member
  reads its own instance" would read it per member. Recommended: keep
  the refusal until bodies are read at each use, which the copies
  workstream builds.
- **A map that splices a file is that file's landing.** `s: {
  @"./f.aontu" }` reads `f.aontu`'s names in `s`; a declaration the
  including file writes beside the splice in the same map is read there
  too, where a nested declaration alone is still `alias_not_toplevel`.
  Recommended: rule whether such a declaration is refused; both engines
  accept it today.
- **No leak either way, before or after.** The entry document's `%A`
  does not reach a file's `%A`, nor the reverse; both engines kept
  that already, by the file-scoped key.
- **A root list keeps the old answers.** With no root map there is no
  home for the names: `[@"./one.aontu"]` is `alias_not_toplevel` in
  both, and `[@"./c.aontu"]` (a head) is still `no_path` in TypeScript
  and `alias_not_toplevel` in Go, with Go framing the entry and
  TypeScript the file, as before. Recommended: a follow-up with #518.
- **`def-path.tsv` rows lu0 to lu15, lu24 to lu32 and lu42 to lu50**
  now answer `valid` or `incomplete` in both engines where the
  definition reads `error` (lu15: `incomplete` where it reads `valid`),
  since `Decls.readLoad` still reads a load below the root of a source
  that declares a name as a conflict. The definition's side of RP2
  moves `Decls.readLoad` to read such a load whole, with the source's
  names under the landing, and these rows with it.

## Part 9: language versions

[#881](https://github.com/aontu-lang/aontu/issues/881) asks that each
source file state the version of the language it is written in, so
that the language can change and every file keep its meaning. The
comparison lists the same thing in CUE, a language version for each
module and a command that migrates.

### What there is today

- **No file states a version.** `%aontu = { version: "0.76" }`, the
  spelling the issue suggests, parses and evaluates in both engines
  today, as a declaration that nothing uses. So today's engines read
  an annotated file.
- **A change of meaning is a changelog entry.** `refer()` became
  `relate()`, the function `form` became `each`, and `length` became
  `len`; a document that holds an old name is refused, or inside a
  trial is silent
  ([#870](https://github.com/aontu-lang/aontu/issues/870)).
- **A model can deprecate its own values**, with `deprecate()`. The
  language has nothing of the kind for its own forms.

### What changes

- **A file states its version** as `%aontu = { version: "…" }`, the
  version of the release whose language it is written in.
- **A file with none is read as the baseline** (ruling 37): the
  language as it stands in the last release before annotations. Every
  existing file keeps its meaning with no edit.
- **A change of meaning comes with its translation.** From the
  baseline on, a form that changes meaning is entered in a table, as a
  rule from the old form to the new. The engine applies the table in
  memory when it reads an older file, so the file answers as it did
  when it was written, and canon and the hash are taken after it.
- **A command rewrites a file** into the current forms and states the
  new version.
- **A file newer than the engine is refused**, with a code that names
  both versions.
- **A new built-in needs no version.** Ruling 38 refuses an unknown
  call wherever it stands, so a name that becomes a built-in can't
  change what a valid document answers.

What rides on a version first: the kinds of part 10, whose bare words
are strings in an older file (ruling 32), and the names that those
kinds take (ruling 51). The change of
[#777](https://github.com/aontu-lang/aontu/issues/777) to what
`relate(t)` means, and the rename of
[#825](https://github.com/aontu-lang/aontu/issues/825), either land
before the baseline or enter the table.

### The tasks of part 9

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| LV1 | The annotation, read in both engines: a file with none is the baseline, and a file newer than the engine is refused | language | RP1 | M |
| LV2 | The table of translations and its reading: an older file is read through it, and canon and the hash are taken after it. Its meaning in the definition | language | LV1 | L |
| LV3 | The command that rewrites a file into the current forms and states the new version, with a check for CI | CLI | LV2 | S |
| LV4 | The rule for a change: a change of meaning lands with its entry in the table, its shared rows for the old and the new reading, and its line in the changelog | process | LV2 | S |
| LV5 | The reference's section on versions, a how-to on upgrading a file, and the row of the guide for CUE users | docs | LV3 | S |

LV3's command and its options come under the review of every argument
that [#340](https://github.com/aontu-lang/aontu/issues/340) asks for.

### Question for the ruling on part 9

37. **A file with no annotation.** Ruled 2026-11-22: it is read as the
    last version before annotations, for good. The others refused it,
    as the issue first puts it, inferred its version from the oldest
    retired form it holds, as the issue suggests, or read it as the
    engine's own version, as CUE reads a file outside a module.

Four questions followed, put to the maintainer on 2026-12-05 before
LV1 was built, and ruled the same day in one question dialog.

118. **The version's spelling.** Ruled: the minor release, `"0.77"`.
    The language changes only at a minor release, so a file names its
    major and minor, and a full release, `"0.77.3"`, is refused with a
    hint to write `"0.77"`. The others accepted either form, read as
    its minor, or the full release, compared in full.
119. **The codes.** Ruled: `version_newer`, for a file whose version
    is newer than the engine's, its message naming both, and
    `version_form`, for an annotation not of the form
    `{ version: "x.y" }`. The others were one code, `version`, or two
    named after the declaration, `aontu_version` and `aontu_form`.
120. **What `%aontu` is.** Ruled: a declaration the engine also
    reads. A reference reads the map, and other fields are allowed and
    ignored. The question said two files of different versions spliced
    into one map would clash; they don't, since each file reads its own
    declarations, as two spliced files that both declare `%A` already
    do in both engines. The recommendation was the annotation alone,
    read before evaluation, applying only to its own file and refused
    anywhere else.
121. **A version older than the baseline.** Ruled: read as the
    baseline, as a file with no annotation is. The recommendation was
    to refuse it, since annotations begin at the baseline.

Progress on 2026-12-09, LV1. Built in both engines by rulings 37 and
118 to 121: each file, the entry and every file it includes, is read by
its own `%aontu` as the parse meets it (`readAnnotation` in
`ts/src/lang.ts` and `go/lang.go`, `annotationRefusal` and
`versionRefusal` in `ts/src/langversion.ts` and `go/langversion.go`),
the engine's language being the major and minor of `VERSION`. A newer
version is `version_newer`, naming both, and an annotation not of the
form, a full release among them, `version_form`, both of class `parse`
and framed at what is wrong; a file with none, or an older one, reads
as 0.76, and nothing about a value changes, the table being LV2's.
Rows in `test/spec/version.tsv`, with fixtures in
`test/spec/files/version/` and the runners' placeholders `__LANG__`
and `__LANG_NEXT__`, so no row depends on the engine's own version.
The handover lists the choices as questions for the maintainer, and
two rulings LV2 and ST1 wait on.
Rulings 122 and 123, under "The rulings after LV1", settle both: the
baseline is 0.77, and ST1 moves `VERSION` to 0.77.0.
Ruling 129, under "The rulings after ST1", closes LV2 by ruling 122
and has LV3 to LV5 built now, against the empty table.

Progress on 2026-12-10, LV3 to LV5. Built in both engines by ruling
129. `aontu upgrade [-w|-l|--check|-d] <file>...` gives each `%aontu`
a file declares the engine's version, inside the quotes it was written
in, keeping the map's other fields, and gives a file that declares
none `%aontu = version: "0.77"` on a line of its own after the comment
block that opens it, or as the first entry of a file that is one map
in braces (`upgrade` in `ts/src/upgrade.ts`, `(*Aontu).Upgrade` in
`go/upgrade.go`). A newer file is refused as `version_newer`, a
malformed declaration as `version_form`, and a file whose top level
is not a map with the new code `version_place`; includes are not
followed, and with LV2's table empty the rewriting of forms is the
identity. The verb's options and exit codes are `fmt`'s, less
`--trust`, `--var` and `--format`. Rows in `test/spec/upgrade.tsv`,
under the modes `upgrade` and `upgrade-refuse`. LV4's rule is
`docs/contributing/language-changes.md`, its boundary confirmed by
ruling 130; LV5 is the reference's section on `%aontu`,
`docs/how-to/upgrade-a-file.md` and the row of the guide for CUE
users. The handover lists the other choices settled in the building.

## Part 10: more scalar types

[#886](https://github.com/aontu-lang/aontu/issues/886) asks for more
scalar types, such as dates and bytes, with no new syntax, by the
convention of `path()`.

### The convention of `path()`

`path($.a.b)` is a value of its own kind. Both engines hold all of
this today:

- **The call is the literal.** `path($.a.b)` makes the value, and
  canon prints the call.
- **The kind has a name.** `path` and `path()` are both the kind.
- **It is no kind of string.** `path & "$.a"` is refused,
  `no_scalar_unify`, and outside the call a string never becomes a
  path.
- **It generates as a string**, its address.

`date("2026-11-21")`, `bytes("aGVsbG8=")` and `semver("1.2.3")` are
`unknown_function` in both engines today. The bare words `date`,
`bytes` and `semver` are strings, so `type: date` in a model means the
string.

A date is checked today as a string, and ordered as one:

```aontu
d: format("date") & min("2026-01-01") & "2026-11-21"
```

Both engines answer `"2026-11-21"`. The order is the order of
strings, which is right for one format of date and wrong for a
version: `"1.10.0"` sorts before `"1.9.0"`.

### What changes

Eleven types, each made by a call and each its own kind:

| Types | Read by | What the type adds to the string |
|---|---|---|
| `date`, `time`, `datetime`, `duration` | the RFC 3339 grammars under `grammar/format/` | equality and order by value, so two spellings of one instant are equal |
| `semver` | the grammar of semver.org | order by precedence |
| `uuid`, `uri`, `ipv4`, `ipv6`, `email` | the grammars of the formats of those names | a kind of its own, and one spelling for each value |
| `bytes` | RFC 4648 | length in bytes, and equality across encodings |

- **The bare word is the kind** (ruling 32): `born: date`, as `host:
  path`. A bare `date` is a string today, so the kind applies in a
  file whose version is at or past the release that brings it, and in
  an older file the word stays a string. This part waits on part 9.
- **No string becomes one** (ruling 33). `date & "2026-11-21"` is
  refused, as `path & "$.a"` is. Data spells a date as a string, and
  is checked as today with `format("date")`, which reads the same
  grammar.
- **A name is quoted** (ruling 51). `uri`, `date` and `email` are also
  written bare as names today: `esc(s, uri)`, and a format by its
  name. In a file of the new version the name is written in quotes,
  `esc(s, "uri")`, a bare word that is a kind is refused there, and
  LV3's command rewrites the bare names of an older file.
- **Bytes are a type** (ruling 30), which changes ruling 25 of
  part 7. `bytes("aGVsbG8=")` reads base64, and a second argument
  names another encoding. `encode` and `decode` stay as conversions of
  text, and the formats of BT2 stay for data, which spells bytes as a
  string.

### The tasks of part 10

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| ST1 | A scalar type by the convention of `path()`, in the definition and both engines: the call that makes the value from text a grammar reads, the bare word as the kind from its version on, no string becoming one, generation as the canonical text, and equality and order by value | language | LV1 | L |
| ST2 | `date`, `time`, `datetime` and `duration` | types | ST1 | M |
| ST3 | `semver` | type | ST1 | S |
| ST4 | `uuid`, `uri`, `ipv4`, `ipv6` and `email` | types | ST1 | M |
| ST5 | `bytes`, with `len` in bytes and equality across encodings. The include of BT3 yields one | type | ST1, BT1 | M |
| ST6 | A name written in quotes in a file of the new version, and a bare word that is a kind refused as a name | language | ST1 | S |
| ST7 | The reference's section on scalar types, a how-to on dates, and the rows of the guide for CUE users | docs | ST2 | S |

Each type delivers what
[a built-in task delivers](#what-a-built-in-task-delivers) for its
call. Two issues sit on the convention these types follow, and land
before ST1:
[#474](https://github.com/aontu-lang/aontu/issues/474), how a path
value meets a string constraint, and
[#756](https://github.com/aontu-lang/aontu/issues/756), how one meets
`join`.

Progress on 2026-12-09. Both issues are fixed in both ports, and LV1
is built, so ST1 waits only on the ruling the handover asks for. #474
by decision 23 of the definition's
design note: a string constraint or a trial met with a path value
holds of each address the value admits, held on the value
(`heldBy` in `ts/src/val/PathVal.ts` and `go/scalar.go`, `holdOn` in
`ts/src/val/ConstraintVal.ts` and `go/constraint.go`) until it
generates, a refused address generating nothing, so a schema refused
`constraint` before reads `incomplete`; rows `spell-*`, `canon-spell-*`
and `vet-spell-*` of `test/spec/path.tsv`, and the definition's ks14 on
of `test/spec/def-gen.tsv` and ks9 on of `test/spec/def-verdict.tsv`.
A held value has no text until it generates, so `+` and `join` wait on
it, as the definition's meet has none. #756 in Go's `join`, which reads
a path value as `+` does (`joinTextOf` in `go/agg.go`); rows
`join-path-*` of `test/spec/gen-join.tsv` and `plus-path-exact` of
`test/spec/plus.tsv`. The definition's `join` still waits on an address
in its bag, a gap recorded in `spec/README.md`. The handover lists the
choices as questions for the maintainer.
By ruling 123 ST1 moves `VERSION` to 0.77.0, and by ruling 122 every
file reads as 0.77 or newer, so the bare word is the kind in every
file.

Progress on 2026-12-10, ST1 and ST3. Built in both engines and the
definition. Both engines hold one registry of scalar types, an entry
each of name, grammar, canon and order (`ts/src/scalartype.ts`,
`go/scalartype.go`), and `semver` is its first entry, read by
`grammar/format/semver.abnf`. The call makes the value and refuses
text its grammar refuses as `scalar_text`; the bare word is the kind
in every file; no string becomes a value; a value generates its
canonical text; two values are equal by their whole text and ordered
by precedence, the build taking no part in the order. Rows in
`test/spec/semver.tsv`, which both engines answer alike. `VERSION`
is 0.77.0 by ruling 123. The definition's side is decision 137 of its
design note, `spec/Aontu/ScalarTypes.lean`, with 866 generated rows
across the `def-*` fragments that both engines answer as it does.
Ruling 128 takes a string's output options away from a scalar type,
as the definition has it already; the engines follow it next. The
choices settled in the building are listed in the handover under
"ST1 and ST3, as built".
Ruling 128 is built in both engines: every type of the registry takes
one family of output options, `Typed` in the bundled model
`aontu:gen`, which holds `custom` alone (`genFamily` in
`ts/src/genrec.ts` and `go/genrec.go`), so a type the registry gains
later takes it too.

Progress on 2026-12-10, ST2. `date`, `time`, `datetime` and
`duration` are built in both engines, entries of the registry read by
the RFC 3339 grammars under `grammar/format/`. An entry's canon may
now refuse, with the reason `scalar_text` carries, and an entry may
hold a partial order beside its total one. A time and a datetime are
written as their instant in UTC, with `Z`, a fraction without its
trailing zeros and the leap second kept; a duration is XML Schema's
pair of months and seconds, so `PT60M` is `PT1H` and `P1W` is `P7D`,
while `P1M` and `P30D` are two values. Durations are ordered
pointwise, one at most another when it is no longer from the start of
any month, counted over the 400-year cycle, and totally by the mean
length; a bound admits only what the order places inside it, a meet
keeps every bound on a side that no placed bound is tighter than, and
`sort`, `least` and `greatest` refuse a pair the order can't place.
`format()` reads the same grammars under JSON Schema's names, and the
JSON Schema export writes them. Rows in `test/spec/date.tsv`,
`time.tsv`, `datetime.tsv` and `duration.tsv`, 572 in all. Rulings
131 to 133 confirm the instant, the months and seconds, and the order.
The definition's side follows, from the engines' account of what it
must model. The handover lists the other choices settled in the
building.

Progress on 2026-12-16, ST2's definition. Built: decisions 152 and 153
of the definition's design note. `spec/Aontu/Calendar.lean` holds the
arithmetic beneath dates and durations, the proleptic Gregorian
calendar from year 0 and its 400-year cycle, and
`spec/Aontu/ScalarTypes.lean` holds the four types as instances of the
one structure. The order of durations is proved as ruling 133 states
it, from every start, with `order` a total preorder extending the
pointwise order and a bound's admission monotone in it. The kernel
can't evaluate the placement of two durations whose months differ, so
the compiled oracle computes it, and decision 153 lists what is stated
rather than proved, and why. 920 generated rows across the `def-*`
fragments, which both engines answer as the definition does.

Progress on 2026-12-16, ST4 and ST6. `uuid`, `uri`, `ipv4`, `ipv6`
and `email` are built in both engines, entries of the registry beside
the others. A uuid is written in lower case with its hyphens; an ipv4
refuses a leading zero; an ipv6 is written as RFC 5952 writes it; a
uri is RFC 3986's absolute URI, with the normalisation of ruling 137;
an email is RFC 5321's mailbox, its domain in lower case. A uuid
orders by its 128 bits, an address by its number, and a uri and an
email by their text, by ruling 135. ST6 came with them, since ST4
makes `uri` and `email` kinds: a kind written where a call takes a
name is refused as `name_kind`, a new code, and the name is written
in quotes, `esc(s, "uri")`. Both language servers offer the quotes as
a quick fix, and `aontu upgrade` keeps a bare kind in a file of an
older version. Rows in `test/spec/uuid.tsv`, `uri.tsv`, `ipv4.tsv`,
`ipv6.tsv`, `email.tsv` and `name-kind.tsv`, 788 in all; five stored
rows moved from `invalid-arg` or `func_arg` to `name_kind`. Building
it found TypeScript reading a scalar value as text in five places
where Go reads only a string, and Go reading a type keyword in
grouping parentheses as a call; both are aligned. The definition's
side is being built.

Progress on 2026-12-16, ST5. `bytes` is built in both engines.
`bytes(s)` reads padded base64, and `bytes(s, name)` reads base64url or
hex, by the grammars `decode` reads; the value is the byte sequence,
written as padded base64, so three spellings are one value. `len`
counts its bytes, the one string constraint that reads it; the order
is byte by byte; `encode` writes it in any of the three; and `+` and
`join` read it as its text, by ruling 136. The JSON Schema export
writes it as a string with its `contentEncoding`. Rows in
`test/spec/bytes.tsv`, 222. Building it found Go's subsumption
measuring a scalar type's text for `len`, since ST1, now fixed. The
include of BT3 is being built, and the definition's side.

Progress on 2026-12-16, ST7. The reference states once, before the
types, the convention every scalar type follows, under one heading
that names all eleven. A how-to,
`docs/how-to/use-dates-times-and-durations.md`, shows the calendar
types at work, and the guide for CUE users maps CUE's `time` package
to them, with rows `cue-t1` to `cue-t7` of `test/spec/cue.tsv`.

Progress on 2026-12-16, the definition of ST4 to ST6. Built: decisions
154 to 156 of the definition's design note. `spec/Aontu/ScalarTypes.lean`
holds the five identifiers and `bytes` as instances of the one
structure, which gains the encodings a second argument names and a
value's size. Each canonical text is computed by the definition from a
text the host's grammar reads, a uri by RFC 3986's normalisation on
syntax alone, by ruling 137; the orders are by number, by bits, by code
point and byte by byte; and `len` reads a value of `bytes` by its bytes
and no other scalar type's value. A kind's word where a call takes a
name needed no rule of its own, since a kind is no text. 1,299
generated rows for the types and 108 for the names, which both engines
answer as the definition does.

### Questions for the ruling on part 10

30. **Bytes.** Ruled 2026-11-21: a type, as #886 asks, which changes
    ruling 25. The kind offered under question 25 had a literal form,
    which #886 rules out; this one is made by a call. The other choice
    let ruling 25 stand and left bytes out of #886.
31. **Which types first.** Ruled 2026-11-21: all three groups offered,
    dates and times, `semver`, and the five identifiers, with bytes
    by ruling 30. The recommendation was the first two.
32. **The kind's spelling.** Ruled 2026-11-21: the bare word, as
    `string` and `path` are, so the types wait on the versions of
    part 9. The recommendation was the empty call, `date()`, which
    `path()` already is and which takes no word from any document.
33. **A string from data.** Ruled 2026-11-21: strict, as `path` is.
    The other choice made each type a kind of string, as `integer` is
    a kind of `number`, so that JSON data met a schema's `date`.

One question followed from rulings 31 and 32:

51. **A bare word that is both a name and a kind.** Ruled 2026-11-22:
    the name is quoted in a file of the new version. The
    recommendation was the other choice, a parameter that reads the
    word as written, so that `esc(s, uri)` meant the same in every
    version.

## Part 11: the open issues

Every open issue of the repository was read on 2026-11-21, with its
comments, and set against this plan. There were 137. One,
[#898](https://github.com/aontu-lang/aontu/issues/898), closed while
they were read, so 136 are open.

Two things moved on 2026-11-22, after the reading.
[#894](https://github.com/aontu-lang/aontu/issues/894) was built and
closed, as the definition's decision 75. And
[#907](https://github.com/aontu-lang/aontu/issues/907) was filed, an
arm of a disjunction that holds a written `nil`: the issue plan places
it with the generators and trials, and nothing in this plan bears on
it. So 136 are open after both, and the tables below are the reading
of 2026-11-21, with #894 still in them.

### Where the issues are

- **108 are placed already**, each in one workstream of
  [`admin/issue-plan.md`](../admin/issue-plan.md), with its kind, its
  size and the rows of `spec/ledger.tsv` it clears. That plan stays the
  record of the workstreams. This part says where each one meets parts 1
  to 10.
- **28 were placed here first**: the issues filed since 2026-11-19, the
  three that parts 8 to 10 answer among them. Since 2026-11-22 each has
  its row in the issue plan too, by IS1, the three in a workstream of
  their own, and that plan lists the rulings below beside the
  definition's decisions.

By kind: 44 are places where both engines differ from the definition or
from a ruling, 32 are a site, a frame or a message, 18 are a difference
between the two engines, 16 are a fault both engines share, 13 are
tools, 8 ask for something new, 3 are gaps in the definition itself, and
2 are documentation.

### The workstreams of the issue plan

The table lists the 108 issues that plan held before 2026-11-22. The 28
newer ones are in the next table, each with the workstream it joined.

| Workstream of the issue plan | Open issues | Where this plan meets them |
|---|---|---|
| Preferences and disjunction arms | [#348](https://github.com/aontu-lang/aontu/issues/348), [#349](https://github.com/aontu-lang/aontu/issues/349), [#431](https://github.com/aontu-lang/aontu/issues/431), [#482](https://github.com/aontu-lang/aontu/issues/482), [#700](https://github.com/aontu-lang/aontu/issues/700), [#702](https://github.com/aontu-lang/aontu/issues/702), [#704](https://github.com/aontu-lang/aontu/issues/704), [#719](https://github.com/aontu-lang/aontu/issues/719) | Ruling 45 answers [#349](https://github.com/aontu-lang/aontu/issues/349). The definition already reads [#857](https://github.com/aontu-lang/aontu/issues/857), by its decision 43. |
| Seals, marks, moves and generation-time checks | [#343](https://github.com/aontu-lang/aontu/issues/343), [#346](https://github.com/aontu-lang/aontu/issues/346), [#486](https://github.com/aontu-lang/aontu/issues/486), [#540](https://github.com/aontu-lang/aontu/issues/540), [#633](https://github.com/aontu-lang/aontu/issues/633), [#668](https://github.com/aontu-lang/aontu/issues/668), [#726](https://github.com/aontu-lang/aontu/issues/726), [#748](https://github.com/aontu-lang/aontu/issues/748), [#749](https://github.com/aontu-lang/aontu/issues/749), [#770](https://github.com/aontu-lang/aontu/issues/770), [#817](https://github.com/aontu-lang/aontu/issues/817) | Ruling 50 answers [#540](https://github.com/aontu-lang/aontu/issues/540) by the definition's reading. [#346](https://github.com/aontu-lang/aontu/issues/346) and [#726](https://github.com/aontu-lang/aontu/issues/726) are the seal's own rules, which `keyed` leaves as they are (ruling 19). |
| Where copies, bodies and templates read paths and key() | [#330](https://github.com/aontu-lang/aontu/issues/330), [#416](https://github.com/aontu-lang/aontu/issues/416), [#463](https://github.com/aontu-lang/aontu/issues/463), [#465](https://github.com/aontu-lang/aontu/issues/465), [#500](https://github.com/aontu-lang/aontu/issues/500), [#501](https://github.com/aontu-lang/aontu/issues/501), [#504](https://github.com/aontu-lang/aontu/issues/504), [#520](https://github.com/aontu-lang/aontu/issues/520), [#528](https://github.com/aontu-lang/aontu/issues/528), [#539](https://github.com/aontu-lang/aontu/issues/539), [#691](https://github.com/aontu-lang/aontu/issues/691), [#692](https://github.com/aontu-lang/aontu/issues/692), [#696](https://github.com/aontu-lang/aontu/issues/696), [#762](https://github.com/aontu-lang/aontu/issues/762), [#765](https://github.com/aontu-lang/aontu/issues/765) | `index(up?)` answers what `key(up?)` answers, so [#463](https://github.com/aontu-lang/aontu/issues/463), [#465](https://github.com/aontu-lang/aontu/issues/465), [#520](https://github.com/aontu-lang/aontu/issues/520), [#528](https://github.com/aontu-lang/aontu/issues/528) and [#539](https://github.com/aontu-lang/aontu/issues/539) land before C3 or with its rows. [#528](https://github.com/aontu-lang/aontu/issues/528) also sits under `keyed` in a named pattern. Part 8 reads `$` at each use by the rule this workstream builds. |
| Relations | [#491](https://github.com/aontu-lang/aontu/issues/491), [#542](https://github.com/aontu-lang/aontu/issues/542), [#661](https://github.com/aontu-lang/aontu/issues/661), [#746](https://github.com/aontu-lang/aontu/issues/746), [#771](https://github.com/aontu-lang/aontu/issues/771), [#773](https://github.com/aontu-lang/aontu/issues/773), [#777](https://github.com/aontu-lang/aontu/issues/777), [#778](https://github.com/aontu-lang/aontu/issues/778), [#779](https://github.com/aontu-lang/aontu/issues/779), [#780](https://github.com/aontu-lang/aontu/issues/780), [#810](https://github.com/aontu-lang/aontu/issues/810), [#811](https://github.com/aontu-lang/aontu/issues/811), [#815](https://github.com/aontu-lang/aontu/issues/815), [#819](https://github.com/aontu-lang/aontu/issues/819), [#878](https://github.com/aontu-lang/aontu/issues/878) | Ruling 48 answers [#779](https://github.com/aontu-lang/aontu/issues/779) and ruling 44 answers [#810](https://github.com/aontu-lang/aontu/issues/810). [#777](https://github.com/aontu-lang/aontu/issues/777) changes what `relate(t)` means, so it lands before the baseline of part 9 or enters its table. |
| Path steps and path values | [#472](https://github.com/aontu-lang/aontu/issues/472), [#474](https://github.com/aontu-lang/aontu/issues/474), [#475](https://github.com/aontu-lang/aontu/issues/475), [#479](https://github.com/aontu-lang/aontu/issues/479) | Ruling 44 answers [#472](https://github.com/aontu-lang/aontu/issues/472) and [#475](https://github.com/aontu-lang/aontu/issues/475). [#479](https://github.com/aontu-lang/aontu/issues/479) gives a miss of `at` under `maybe` its rule (ruling 2), and ruling 40 adds the fallback. [#474](https://github.com/aontu-lang/aontu/issues/474) lands before ST1. |
| Generators, folds and trials | [#527](https://github.com/aontu-lang/aontu/issues/527), [#743](https://github.com/aontu-lang/aontu/issues/743), [#751](https://github.com/aontu-lang/aontu/issues/751), [#754](https://github.com/aontu-lang/aontu/issues/754), [#783](https://github.com/aontu-lang/aontu/issues/783), [#786](https://github.com/aontu-lang/aontu/issues/786), [#812](https://github.com/aontu-lang/aontu/issues/812), [#818](https://github.com/aontu-lang/aontu/issues/818), [#892](https://github.com/aontu-lang/aontu/issues/892), [#894](https://github.com/aontu-lang/aontu/issues/894), [#895](https://github.com/aontu-lang/aontu/issues/895) | C6 holds [#754](https://github.com/aontu-lang/aontu/issues/754). Rulings 42, 43 and 46 answer [#892](https://github.com/aontu-lang/aontu/issues/892), [#895](https://github.com/aontu-lang/aontu/issues/895) and [#751](https://github.com/aontu-lang/aontu/issues/751), and ruling 50 answers [#786](https://github.com/aontu-lang/aontu/issues/786) and [#894](https://github.com/aontu-lang/aontu/issues/894). [#783](https://github.com/aontu-lang/aontu/issues/783) and [#786](https://github.com/aontu-lang/aontu/issues/786) land before C3 and C5, which count levels as `key(up?)` does. |
| Declarations, loads, includes and built-in models | [#517](https://github.com/aontu-lang/aontu/issues/517), [#518](https://github.com/aontu-lang/aontu/issues/518), [#616](https://github.com/aontu-lang/aontu/issues/616), [#658](https://github.com/aontu-lang/aontu/issues/658), [#731](https://github.com/aontu-lang/aontu/issues/731), [#734](https://github.com/aontu-lang/aontu/issues/734), [#738](https://github.com/aontu-lang/aontu/issues/738), [#805](https://github.com/aontu-lang/aontu/issues/805) | Ruling 49 answers [#517](https://github.com/aontu-lang/aontu/issues/517), and ruling 50 answers [#518](https://github.com/aontu-lang/aontu/issues/518) and the sites of [#658](https://github.com/aontu-lang/aontu/issues/658) and [#734](https://github.com/aontu-lang/aontu/issues/734). [#731](https://github.com/aontu-lang/aontu/issues/731) lands before the readers of ruling D: a `.csv` or `.jsonl` file has a list at its root. [#658](https://github.com/aontu-lang/aontu/issues/658) lands before the bundled model of BT4. |
| subsume and breaking | [#321](https://github.com/aontu-lang/aontu/issues/321), [#387](https://github.com/aontu-lang/aontu/issues/387), [#424](https://github.com/aontu-lang/aontu/issues/424), [#735](https://github.com/aontu-lang/aontu/issues/735), [#774](https://github.com/aontu-lang/aontu/issues/774) | [#774](https://github.com/aontu-lang/aontu/issues/774) meets HV1: `breaking` under an unbound variable has to give a finding. |
| Scalars and generated output | [#319](https://github.com/aontu-lang/aontu/issues/319), [#395](https://github.com/aontu-lang/aontu/issues/395), [#756](https://github.com/aontu-lang/aontu/issues/756), [#825](https://github.com/aontu-lang/aontu/issues/825) | [#825](https://github.com/aontu-lang/aontu/issues/825)'s rename lands before the baseline of part 9, or as the first entry of its table. [#756](https://github.com/aontu-lang/aontu/issues/756) lands before ST1. |
| Parser limits | [#325](https://github.com/aontu-lang/aontu/issues/325), [#326](https://github.com/aontu-lang/aontu/issues/326) | The pins of ruling A fix [#325](https://github.com/aontu-lang/aontu/issues/325) and not [#326](https://github.com/aontu-lang/aontu/issues/326): see [What the pins do to the parser issues](#what-the-pins-do-to-the-parser-issues). |
| Diagnostics: sites, messages and frames | [#313](https://github.com/aontu-lang/aontu/issues/313), [#324](https://github.com/aontu-lang/aontu/issues/324), [#327](https://github.com/aontu-lang/aontu/issues/327), [#328](https://github.com/aontu-lang/aontu/issues/328), [#331](https://github.com/aontu-lang/aontu/issues/331), [#332](https://github.com/aontu-lang/aontu/issues/332), [#333](https://github.com/aontu-lang/aontu/issues/333), [#391](https://github.com/aontu-lang/aontu/issues/391), [#457](https://github.com/aontu-lang/aontu/issues/457), [#685](https://github.com/aontu-lang/aontu/issues/685), [#755](https://github.com/aontu-lang/aontu/issues/755), [#772](https://github.com/aontu-lang/aontu/issues/772), [#775](https://github.com/aontu-lang/aontu/issues/775) | Ruling 50 answers [#313](https://github.com/aontu-lang/aontu/issues/313), [#328](https://github.com/aontu-lang/aontu/issues/328), [#332](https://github.com/aontu-lang/aontu/issues/332), [#333](https://github.com/aontu-lang/aontu/issues/333) and [#331](https://github.com/aontu-lang/aontu/issues/331), and the sites of [#755](https://github.com/aontu-lang/aontu/issues/755). [#313](https://github.com/aontu-lang/aontu/issues/313) lands before C4, since `range` becomes the name of a built-in and TypeScript's headline uses the word. |
| Tooling: coverage, LSP, CLI, playground, docs | [#318](https://github.com/aontu-lang/aontu/issues/318), [#320](https://github.com/aontu-lang/aontu/issues/320), [#322](https://github.com/aontu-lang/aontu/issues/322), [#340](https://github.com/aontu-lang/aontu/issues/340), [#732](https://github.com/aontu-lang/aontu/issues/732), [#733](https://github.com/aontu-lang/aontu/issues/733), [#747](https://github.com/aontu-lang/aontu/issues/747), [#789](https://github.com/aontu-lang/aontu/issues/789), [#814](https://github.com/aontu-lang/aontu/issues/814) | Part 3 takes [#320](https://github.com/aontu-lang/aontu/issues/320) with LS1, and LS4 formats as `fmt` does, so [#747](https://github.com/aontu-lang/aontu/issues/747) lands before it. The review of [#340](https://github.com/aontu-lang/aontu/issues/340) takes in the options of HV1, of LV3 and of the output flag, so that each is named once and means one thing on every verb. |
| The definition | [#403](https://github.com/aontu-lang/aontu/issues/403), [#432](https://github.com/aontu-lang/aontu/issues/432), [#829](https://github.com/aontu-lang/aontu/issues/829) | Nothing in this plan bears on these. |

### The 28 newer issues

| Issue | What it is | Workstream | Resolved by |
|---|---|---|---|
| [#840](https://github.com/aontu-lang/aontu/issues/840) | vet names a conflict with a taken name's body in TypeScript and with the literal beside it in Go | Diagnostics | TypeScript |
| [#841](https://github.com/aontu-lang/aontu/issues/841) | an `export_arg` refusal in an included file is framed in a different file by each port | Declarations, loads, includes | the site rule of ruling 50 |
| [#842](https://github.com/aontu-lang/aontu/issues/842) | a file that holds a destructure head, included under a key, is refused, differently by each port | Declarations, loads, includes | ruling 36, as RP2 of part 8 |
| [#845](https://github.com/aontu-lang/aontu/issues/845) | a value loaded under a key is framed at the `@` in TypeScript and in its own file in Go | Declarations, loads, includes | the site rule of ruling 50 |
| [#846](https://github.com/aontu-lang/aontu/issues/846) | a parse error after a source's last newline draws its caret a line lower in Go | Diagnostics | TypeScript |
| [#847](https://github.com/aontu-lang/aontu/issues/847) | `filter` and `match` miss a default inside a map | Generators, folds and trials | ruling 39 |
| [#848](https://github.com/aontu-lang/aontu/issues/848) | `esc` and `usc` have no convention for Markdown | Scalars and generated output | ruling 41 |
| [#849](https://github.com/aontu-lang/aontu/issues/849) | no rule can fall back when a member's field is absent | Scalars and generated output | ruling 40, with [#465](https://github.com/aontu-lang/aontu/issues/465) |
| [#850](https://github.com/aontu-lang/aontu/issues/850) | a `match` whose result is a relative reference overflows the TypeScript stack | Generators, folds and trials | C6 of part 1 |
| [#852](https://github.com/aontu-lang/aontu/issues/852) | an unbound variable step in a path is refused nine times in TypeScript and once in Go | Diagnostics | TypeScript reports once, as Go does |
| [#853](https://github.com/aontu-lang/aontu/issues/853) | a chain of 5,000 paths overflows the TypeScript unifier and is reported as `internal` | Parser limits | with [#325](https://github.com/aontu-lang/aontu/issues/325) |
| [#857](https://github.com/aontu-lang/aontu/issues/857) | a flattened meet clashes two narrowed defaults before their bounds apply | Preferences and disjunction arms | the definition's reading, decision 43 |
| [#858](https://github.com/aontu-lang/aontu/issues/858) | both language servers report a conflict once for each path that copies it | Tooling | LS1 of part 3 |
| [#859](https://github.com/aontu-lang/aontu/issues/859) | hover labels a recursive position differently in each server | Tooling | LS2 of part 3 |
| [#860](https://github.com/aontu-lang/aontu/issues/860) | `trim --check` examines nothing below a key stated twice, an explicit `&` or a call | Tooling | its own fix, then LS8 of part 3 |
| [#861](https://github.com/aontu-lang/aontu/issues/861) | no direct keyed projection of one field of each member | Generators, folds and trials | C1 and C2 of part 1 |
| [#862](https://github.com/aontu-lang/aontu/issues/862) | the command line can't bind `$name` | Tooling | HV1 of part 6 |
| [#866](https://github.com/aontu-lang/aontu/issues/866) | a `deprecated` finding on a preference is sited a column apart in the two ports | Diagnostics | TypeScript |
| [#868](https://github.com/aontu-lang/aontu/issues/868) | a `match` whose pattern is a relative reference overflows the TypeScript stack | Generators, folds and trials | C6 of part 1 |
| [#869](https://github.com/aontu-lang/aontu/issues/869) | two pages count 68 built-ins where 72 are declared | Tooling | a test that holds the count to the signature table |
| [#870](https://github.com/aontu-lang/aontu/issues/870) | a call refused at parse is silent inside a trial | Generators, folds and trials | ruling 38, as C6 of part 1 |
| [#871](https://github.com/aontu-lang/aontu/issues/871) | `maybe()` as a later argument of a call never resolves in TypeScript | Generators, folds and trials | C6 of part 1 |
| [#876](https://github.com/aontu-lang/aontu/issues/876) | a syntax error inside an included data file is reported in the including file | Declarations, loads, includes | the site rule of ruling 50 |
| [#881](https://github.com/aontu-lang/aontu/issues/881) | a language version stated in each source file | this plan | part 9 |
| [#884](https://github.com/aontu-lang/aontu/issues/884) | `$` as the root of the current source file, and `$$` as the global root | this plan | part 8 |
| [#886](https://github.com/aontu-lang/aontu/issues/886) | more scalar types, by the convention of `path()` | this plan | part 10 |
| [#887](https://github.com/aontu-lang/aontu/issues/887) | a `vet` site for a value from an included data file names a different file in each port | Declarations, loads, includes | the site rule of ruling 50 |
| [#889](https://github.com/aontu-lang/aontu/issues/889) | adjacent invalid UTF-8 sequences are replaced differently by the two ports | Declarations, loads, includes | ruling 47 |

Three of these close with a task of an earlier part and need no fix of
their own: [#861](https://github.com/aontu-lang/aontu/issues/861) with
C1 and C2, [#862](https://github.com/aontu-lang/aontu/issues/862) with
HV1, and [#869](https://github.com/aontu-lang/aontu/issues/869) with the
test that holds the count, which every built-in of this plan would
otherwise make stale again.

### What the pins do to the parser issues

The issue plan asks that the two parser issues be tried against the
newer `@tabnas/expr` before its pin moves. Ruling A of
[IO-FORMATS.0.md](IO-FORMATS.0.md#the-rulings) raises every pin. Both
issues were run on a scratch copy of `main` with all sixteen pins
raised, `@tabnas/expr` from 0.5.10 to 0.6.4:

| Issue | At the pins | With the pins raised |
|---|---|---|
| [#325](https://github.com/aontu-lang/aontu/issues/325), a chain of 1,950 members | TypeScript overflows its stack | `disjunct_no_gen`, as Go answers |
| the same, 2,000 members | TypeScript overflows | `max_depth`, as Go answers |
| the same, a dotted path of 5,000 steps | TypeScript overflows | `no_path`, as Go answers |
| [#326](https://github.com/aontu-lang/aontu/issues/326), `neq(-1, -2, -3)` | TypeScript overflows, at once | TypeScript runs out of memory after about fifty seconds; Go answers as before |

So the pins close #325, and they make #326 worse: a refusal that came at
once becomes a process that takes the machine's memory. The Go engine at
the raised pins answers `neq(-3,-2,-1)`. The fault is in the TypeScript
`@tabnas/expr` at 0.6.4.

### The tasks of part 11

Most of this part is the issues themselves, each fixed in its workstream
by the ruling beside it. Three tasks belong to no issue, and two of
them are done:

| ID | Task | Kind | Waits on | Size |
|---|---|---|---|---|
| IS1 | Give each of the 28 issues above its row in a workstream of `admin/issue-plan.md`, with its kind, its size and its ledger rows, and bring that plan's counts and its statement on the parser issues up to date. Done 2026-11-22: 25 are in seven of its workstreams and three in a new one, none has a ledger row, and every open issue has one row there | docs | nothing | S |
| IS2 | Enter rulings 38, 39 and 44 to 49 in section 7 of [`sketch/DEFINITION.0.md`](DEFINITION.0.md) as decisions of the definition. Rulings 42 and 43 are there already, as its decisions 74 and 76, and the `nil` of #894 as its decision 75. Done 2026-11-22, as its decisions 77 to 84: each says what both engines answer today, which was run in both, and what moves. No generated row holds any of them yet, so the rows land with each fix | definition | nothing | M |
| IS3 | Before the pins rise: a release of `@tabnas/expr` that reads `neq(-1, -2, -3)`, or a guard in the TypeScript engine that refuses the input, with the shared row #326 asks for. Found 2026-11-22: the same cyclic argument list is behind #850 and the first case of #868, and the cycle forms inside the library, before the engine sees a term, so the fix is upstream | fix | nothing | S |

IS3 comes before the task that raises the pins. IS2 is how a ruling made
here reaches the workstream that builds it: the rulings of this plan are
numbered here, and a decision of the definition has its own number
there. The pairs are 38 and 77, 39 and 78, 44 and 79, 45 and 80, 46 and
81, 47 and 82, 48 and 83, and 49 and 84.

### Questions for the ruling on part 11

Each was raised by an issue, and each ruling unblocks the issues named.

38. **An unknown call inside a trial**,
    [#870](https://github.com/aontu-lang/aontu/issues/870). Ruled
    2026-11-22: refused wherever it stands, since it is decided when the
    document is read, as an unbound `_` is. `maybe` forgives a missing
    referent and never an unknown function. The other choice read it as
    a call that can't be made, which admits nothing in silence. The
    definition records it as its decision 77.
39. **A default inside a map, read by a trial**,
    [#847](https://github.com/aontu-lang/aontu/issues/847). Ruled
    2026-11-22: the trial reads the value the member generates, as it
    already does for a default at the top of a scrutinee. The others
    answered `incomplete`, or kept today's reading, the member as
    written. The definition records it as its decision 78.
40. **A fallback for an absent field**,
    [#849](https://github.com/aontu-lang/aontu/issues/849). Ruled
    2026-11-22: `maybe(v, fallback)`, a second argument that `maybe`
    answers where `v` is absent. The others were a new built-in,
    `first(a, b, …)`, or both.
41. **Markdown conventions for `esc` and `usc`**,
    [#848](https://github.com/aontu-lang/aontu/issues/848). Ruled
    2026-11-22: `md`, `mdcell` and `mdcode`. The recommendation was the
    first two, and the other choice none.
42. **A conflict below the top of an argument read against a value**,
    [#892](https://github.com/aontu-lang/aontu/issues/892), the
    definition's decision 74. Ruled 2026-11-22: the whole argument
    admits nothing, as both engines answer, and the definition moves.
    The other reading left the conflict where it is written. The
    definition records this under that number.
43. **A path in `must`'s condition into the value under trial**,
    [#895](https://github.com/aontu-lang/aontu/issues/895), the
    definition's decision 76. Ruled 2026-11-22: the path reads the field
    as the data settles it, as the definition's decision 63 rules for
    `match`. The other reading made it an error in the schema. The
    definition records this under that number.
44. **A key that holds a dot, in an address**,
    [#472](https://github.com/aontu-lang/aontu/issues/472),
    [#475](https://github.com/aontu-lang/aontu/issues/475) and
    [#810](https://github.com/aontu-lang/aontu/issues/810). Ruled
    2026-11-22: a quoted segment, `$.a."x.y"`, which `path()`,
    `relate()`, `reaches` and a reference read back as one step. The
    other choice refused such a key. The definition records it as its
    decision 79.
45. **`*(` before a literal map or list**,
    [#349](https://github.com/aontu-lang/aontu/issues/349). Ruled
    2026-11-22: a preference, as `*(3)` is. The other choice refused it
    inside a disjunction too. The definition records it as its decision
    80.
46. **A generator over the bag that holds it**,
    [#751](https://github.com/aontu-lang/aontu/issues/751). Ruled
    2026-11-22: it reads the members of its own bag where what it reads
    doesn't depend on its own result, and a true cycle is refused and
    named as one. The other choice refused every such document, with a
    code that names the cycle. The definition records it as its decision
    81.
47. **A file that is not valid UTF-8**,
    [#889](https://github.com/aontu-lang/aontu/issues/889). Ruled
    2026-11-22: refused, with one code in both engines that names the
    file and the byte. The other choice replaced each invalid sequence
    by one rule in both. The definition records it as its decision 82.
48. **A relation's template in a copy**,
    [#779](https://github.com/aontu-lang/aontu/issues/779). Ruled
    2026-11-22: held in one form wherever the relation is copied, so
    canon prints one spelling. Canon text and hashes change for a
    document that holds such a relation. The other choice taught
    `subsume` to read the two forms as one. The definition records it as
    its decision 83.
49. **A set of names written without commas**,
    [#517](https://github.com/aontu-lang/aontu/issues/517). Ruled
    2026-11-22: `export` and a destructure head read it as the comma
    form, as a value does. The other choice refused it there. The
    definition records it as its decision 84.
50. **The small ones.** Ruled 2026-11-22: each takes the answer the
    repository's standing rules give it, with one exception.
    - TypeScript's reading, where the engines differ and nothing rules:
      the fold order of
      [#328](https://github.com/aontu-lang/aontu/issues/328), the paths
      of [#332](https://github.com/aontu-lang/aontu/issues/332) and
      [#333](https://github.com/aontu-lang/aontu/issues/333), the parse
      of [#518](https://github.com/aontu-lang/aontu/issues/518), and
      `key(n)` in a `replace` value,
      [#786](https://github.com/aontu-lang/aontu/issues/786).
    - The exception is the headline of
      [#313](https://github.com/aontu-lang/aontu/issues/313). Its word
      is `resolve`, which is Go's and is what every other refusal of an
      argument says, so TypeScript moves. The question listed it under
      TypeScript's reading in error: TypeScript says `range`. The word
      put to the maintainer, and accepted, was `resolve`.
    - The definition's reading, where it has one: the marked `nil` of
      [#540](https://github.com/aontu-lang/aontu/issues/540), by its
      decision 18, and the `nil` in `must` of
      [#894](https://github.com/aontu-lang/aontu/issues/894), by its
      decision 54, which its decision 75 now records for `must`.
    - A value from an included file is sited in its own file, as the API
      reference says:
      [#331](https://github.com/aontu-lang/aontu/issues/331),
      [#845](https://github.com/aontu-lang/aontu/issues/845),
      [#887](https://github.com/aontu-lang/aontu/issues/887),
      [#876](https://github.com/aontu-lang/aontu/issues/876),
      [#841](https://github.com/aontu-lang/aontu/issues/841),
      [#734](https://github.com/aontu-lang/aontu/issues/734),
      [#755](https://github.com/aontu-lang/aontu/issues/755),
      [#658](https://github.com/aontu-lang/aontu/issues/658) and
      [#320](https://github.com/aontu-lang/aontu/issues/320).

## The rulings after the third batch

Put to the maintainer on 2026-11-28, from what the third batch of this
plan settled in the building, and ruled between 2026-11-28 and
2026-11-30 in five rounds of question dialogs. Each names its task;
those the definition records name its decision.

51. **A choice as a key of `at`**, `at($.m, *a | b)`. Ruled: refused as
    `func_arg`; a key is a concrete string or integer. The other choice
    read a choice with a default as its default. C1 as built.
52. **`at` under `maybe` beyond its whole argument**,
    `maybe(at($.m, b) & 2)` or `maybe(at($.m, b) | 3)`. Ruled: the
    definition moves: `maybe` reads its whole top, meet sides, arms and
    riders included, as ruling 2 counts `at` as a reference there, so a
    step that names nothing is absence. Both engines already answer so.
    The definition records it as its decision 108.
53. **A refused key under `maybe`**, `maybe(at(at($.m, true), b))`.
    Ruled: the engines move: a refused key stays the error `func_arg`,
    as a missing key reference stays `no_path`; `maybe` forgives a step
    that names nothing and nothing else. Both engines answered absence.
    The definition records it as its decision 109.
54. **A hidden or typed field that a template reads with `at`**,
    `pack($.m, _, at(_, n))` with `m: {a: {n: hide(p), v: 1}}`. Ruled:
    the definition moves: a generator hands each member to its template
    with the member's own marked fields kept, and drops only the marked
    members themselves, as both engines do and as ruling 3 needs; the
    same holds for the two-argument `pack` and for `each`. The
    definition records it as its decision 110.
55. **A `filter` in an `emit` body.** Ruled: it reads its member, as a
    filter in a member the other generators make does since #754; both
    engines and the definition move, and rows eh6 to eh11 of
    `test/spec/def-path.tsv` move with them. The definition records it
    as its decision 111. As built, the rows stay: each has the filter as
    a body element, evaluated before the piece is spliced; only a filter
    in a body member moved. The definition has not moved yet: its checker
    places no filter, so the member is left undecided there.
56. **Two defects found on the way.** A bound whose argument holds `_`
    reads nothing in a trial, so `above(at(_, b))` in a filter pattern
    keeps nothing; and a list `pick` or `sort` answers is `no_path` when
    copied whole into a template, where the path twin generates. Ruled:
    fixed now in both engines, with rows, and no issue filed.
57. **A quoted path segment that starts with `%`**, `$.p."%a"`. Ruled:
    a quoted segment is a verbatim string, whatever it starts with, so
    it names the key `%a`; TypeScript, which refused it as
    `alias_in_path`, moves to Go's reading, with a shared row, and rename
    then allows a new name starting with `%`, written in quotes. The
    definition records it as its decision 112.
58. **A string position in `at` over a list.** Ruled: strings are
    verbatim: `"-1"` is that text, names no position and never counts
    from the end; only an integer counts. C1 as built.
59. **The member case of `aontu:num`.** Ruled: PascalCase, `Int8` to
    `Uint128` and `Float32`, as `aontu:system` names its members. BT4 as
    built.
60. **A `.json` operand on the command line.** Ruled: it stays aontu
    source until a JSON reader keeps exact numbers, and the reference
    says so. Ruling E of the input and output note, as built.
61. **Stray low bits in the format grammars.** Ruled: refused; the
    grammars are canonical, as `decode` reads. BT2 as built.
62. **A path a reference copies, under rename.** Ruled: refused wherever
    the copy is written or read; propagating a rename through plain
    references is a later feature if wanted. LS7 as built.
63. **The kind under a hover.** Ruled: `null` and `path` stay. LS2 as
    built.
64. **The handover's four gaps.** Ruled: fixed now in both engines, with
    rows or twin tests, and no issue filed: the TypeScript parser's
    throw on an include written as a key, Go's diagnostics ignoring a
    trust profile's budgets, the servers reading a relative include from
    their working directory, and `model why` through a call's argument.
65. **A missing key reference under `maybe`**, `maybe(at($.m, $.gone))`.
    Ruled: stays `no_path`, as `maybe(upper($.gone))` does. C1 as built.
66. **What comes next.** Ruled: C4, `range(n)`, now; C3 and C5 follow
    when their `key()` issues clear.
67. **Absence as a key of `pack`**, `pack($.xs, _, maybe(at(_, name)))`.
    Ruled: refused as `pack_key`; a key settles to a string for every
    member, so a document filters first and packs after. C2 as built.
68. **`key(0)` in a keyed `pack`'s template.** Ruled: the key `k`
    answered, since the template is read at the child's place. C2 as
    built.
69. **The narrow names of `aontu:num`.** Ruled: `Int8` to `Uint32` are
    `integer` alone, so they refuse an exact-decimal value such as
    `0d5`; the wide names admit `biginteger`. BT4 as built.
70. **`fmt` on a data operand.** Ruled: `fmt` and `canon` refuse a
    `.yaml`, `.yml`, `.toml`, `.ini`, `.json5`, `.jsonc`, `.jsonic` or
    `.jsc` operand, with one message in both ports and a new code that
    lands with its `errcodes.tsv` row. The other choice left `fmt`
    rewriting such a file as aontu text.

## The rulings after the fourth and fifth batches

Put to the maintainer on 2026-12-01, from what the fourth and fifth
batches settled in the building and what the definition's agent found,
and ruled on 2026-12-02 in four rounds of question dialogs. Each names
its task; those the definition records name its decision.

71. **Decision 111 in the definition.** The definition records a
    `filter` in an `emit` body's member reading that member, and its
    checker places no filter, so `vet` takes any value of such a member.
    Ruled: a focused follow-up now: `Val.landedRels` places a filter
    outside the fragment the proofs cover, and the nine saved cases
    become generated rows. The other readings left the gap recorded, or
    reversed ruling 55.
72. **Both arms missing under `maybe`**, `maybe($.m.b | $.m.c)` and the
    same with `at`. Ruled: the engines' reading, `empty`: a disjunction
    with no arm left is empty, and the definition moves, its rule
    becoming absence only where every reading is dead. The definition
    records it as its decision 116.
73. **A relative path in a keyed `pack`'s key**, `pack($.xs, _, .n)`.
    Ruled: the engines' reading, the key waits (`incomplete`), as
    ruling 7 has a key settle for every member; the definition moves to
    wait on such a key. The definition records it as its decision 117.
74. **`$."%a"` at the root.** Ruled: the key `%a` is read, as the
    definition reads it; both engines move, a quoted segment being
    verbatim at the root too, so only the bare `%a` names the alias,
    with rows. The definition records it as its decision 118.
75. **An address with a quoted segment**, `path($.p."%a")` and a
    `reaches` endpoint. Ruled: stays refused; the address grammar has no
    quoting, and a key that needs quoting is read by reference.
76. **A relative path in a `filter` pattern**, `{a: above(.b)}`. Ruled:
    stays as the reference says, naming nothing; `at(_, b)` reads the
    member. C6 and C8 as built.
77. **`maybe(at(upper($.gone), a))`.** Ruled: stays `no_path`; `maybe`
    forgives a step that names nothing and missing data, and nothing
    else. C1 as built under decision 109.
78. **Rows eh6 to eh11.** Ruled: confirmed as built: a spliced piece
    waits for no member, however wrapped; only a map's members wait. The
    rows and the note under ruling 55 stand.
79. **`model get -c` on a data operand.** Ruled: stays as built, printing
    the canonical form; only `fmt` and the bare `--canon` refuse
    (ruling 70).
80. **`fmt` on a generator in a `.yaml` or `.toml` file.** Ruled: stays
    formatted; a file whose marker lines carry aontu is source to `fmt`.
81. **The language servers' include root.** Ruled: both bounds stay: the
    root is the workspace's or the initialization option's, and a
    document with no folder on disk resolves a relative include from the
    working directory.
82. **The error frame of a staged call.** Ruled: the written form
    everywhere, Go's generators included.
83. **`range`'s five choices.** Ruled: accepted as built: a negative
    count and a lossy literal are `func_arg`, the budget counts once for
    each place and count, no start and no step, and a raised budget is a
    `vet` row's profile.
84. **`range` in the definition.** Ruled: no budget there;
    `test/spec/budget.tsv` holds the boundary from both sides.
85. **What comes next.** Ruled: these rulings first, in one batch; then
    C3 and C5 if their `key()` issues are clear.

## The rulings after the sixth and seventh batches

Put to the maintainer on 2026-12-03, from what the sixth and seventh
batches and their reviews settled in the building, and ruled the same
day in three rounds of question dialogs.

86. **What completing the definition covers.** Ruled: this session's
    owed items: `index`, `outer`, a `key()` in an emit's `replace`
    value, and decision 111's named table, each with generated rows both
    engines answer. The twenty gaps other sessions recorded in
    `spec/README.md` stay recorded.
87. **Decision 111's named table.** A member filter inside a named
    table, `%T = emit(_, t)`, was not covered by `Val.memberFilters`.
    Ruled: covered now, both engines probed, with rows.
88. **A table holding a member filter**, which stays as written as a
    whole, so its other relative paths read where the output lands.
    Ruled: accepted and recorded, with rows pinning the mixed table in
    both engines and the definition; the exact fix waits for a case that
    shows a difference.
89. **The error path of a refused `key("x")` in a `replace` value**,
    `$.a.o.0.replace.K` in TypeScript and `$.a.o.K` in Go after #786.
    Ruled: Go's, the replacement's place under the emit; TypeScript
    moves, with a row.
90. **`index`'s five choices.** Ruled: accepted as built: a level past
    the top is refused, an `up` given by a reference is `key_level`, in
    a `filter` condition `index` reads the position in the result, an
    alias body that climbs out waits as an `integer`, and a map level
    has its own code, `index_not_position`. C3 as built.
91. **`outer`'s five choices.** Ruled: accepted as built: the count is
    read only as written, a count past the generators is `hole_unbound`,
    `pack`'s key and `emit`'s table count as levels, the count restarts
    in a spread's template and a name's body, and an `outer` in a
    generator's data argument counts from the generator that binds `_`
    there. C5 as built.
92. **An `outer()` in a `gen` record's `custom` expression.** Ruled:
    stays `gen_custom` at writing; the expression is text until then.
93. **A named table with a bad `outer` count.** Ruled: stays
    `hole_unbound` at the table's use, as a name whose body holds a hole
    is refused where it is used.
94. **Printing a segment a bare name cannot spell**, `$."a b"` printed
    as `$.a b`. Ruled: fixed now, in both ports: any such segment is
    quoted in canon, frames and sites, with round-trip rows.
95. **A key path in an error headline or a finding.** Ruled: stays bare;
    a key path is an address, not a reference.
96. **`..n` in a keyed `pack`'s key**, which decision 117's placing
    moved to the sibling of the call. Ruled: kept; rows kw15 to kw20
    stand.
97. **A `key(n)` in an emit's `replace` value inside another
    generator.** Ruled: the emit's place, confirmed: `key(0)` is the
    replacement's own key, `key(1)` the emit's position and `key(2)` the
    enclosing key; both ports read so since #1154, and the definition
    follows. The definition records it as its decision 127.

## The rulings after the eighth batch

Put to the maintainer on 2026-12-04, from what the definition's probes
found while completing it and from the questions the eighth batch left,
and ruled the same day in two rounds of question dialogs.

98. **A named emit table written as a map and a filter that climbs to
    its hole** (the handover's finding 14): `%T = {match: any, body:
    [{lim: _, f: filter($.l, min(..lim))}]}` with `emit([2, 3], %T)`
    took any `f` in both engines, where the `emit(_, t)` form and the
    definition bind the hole per node. Ruled: both engines bind the hole
    as the `emit(_, t)` form does; the definition's reading stands and
    gains rows.
99. **A node path in a named emit table written as a map** (finding
    15): `%T = {match: any, body: [.k]}` with `emit([{k: 1}], %T)` was
    `no_path` in both engines, where the `emit(_, t)` form and the
    definition read the node. Ruled: both engines read the node, with
    rows.
100. **A bare segment**: the parser reads `$.a-b`, `$.é` and `$.1a`
    bare, the grammars' `segment` rule admits only letters, digits and
    `_`, and the printer quotes them since ruling 94. Ruled: kept as it
    is, a lenient parser and a canonical printer; nothing moves.
101. **What comes next.** Ruled: findings 14 and 15, then part 8, the
    root path references.
102. **When RP1 starts.** It was to wait on the issue plan's copies
    workstream, which `main` has since built in large part. Ruled: now,
    on today's `main`; where that workstream's remaining issues bite,
    they are recorded with the task.
103. **Part 8's order.** Ruled: RP1 in both engines with its definition
    first; RP2 and RP3 in parallel after it; RP4 and RP5 with RP3.
104. **Two printing edges of ruling 94.** Ruled: kept: a digit-led
    segment that is not all digits, `1a` or `1e3`, prints quoted, and
    the internal unspellable marker stays unquoted.
105. **The language servers' site range of a reference**, the `$`
    character alone. Ruled: kept, as pinned.

## The rulings after part 8

Put to the maintainer on 2026-12-04, from the questions part 8's build
and the definition's probes left (the handover's questions 85 to 110
and its findings 16 to 20), and ruled the same day in one question
dialog. Each ruling names the handover question it answers.

106. **Root lists that include a declaring file** (question 105).
    `[@"./one.aontu"]` was `alias_not_toplevel` in both engines with
    different frames, and a file with a destructure head in a root list
    `no_path` in TypeScript and `alias_not_toplevel` in Go. Ruled:
    settled now, with #518: both engines refuse `alias_not_toplevel`,
    framed at the entry document's list, with rows.
107. **A `$` path in a declaration body of a file used as a spread's
    template** (question 106). The engines refused it `no_path` at the
    declaration, the stopgap of question 103, where the definition
    reads each member's own landing (decision 131). Ruled: per-member
    reading; the engines move, with rows.
108. **An unused declaration body whose `$` path names nothing**
    (question 107). The engines refuse it `no_path`, in a landed file
    and in the entry document alike; the definition did not read a body
    nothing uses. Ruled: follow the engines; the definition checks each
    body once at its landing.
109. **Where a name a destructure takes below its file's top reads `$`**
    (question 108). Ruled: the taking file's root, as decision 131 has
    it; confirmed.
110. **Canon prints a filed reference as `$`** (question 100), so a
    template residue in canon such as `relate({kind: $.kind})` reads
    back as the entry document's root. Ruled: keep `$`.
111. **What the definition cannot yet express** (questions 109 and
    110): the splice host `s: { %A = 5, @"./f.aontu" }`, a `$..a`
    address, and the global address forms `path($$.a)` and
    `path("$.a")`. Ruled: a later phase.
112. **The choices settled in the building of part 8** (questions 85 to
    89, 94, 97 to 99, 103 and 104). Ruled: confirmed as built, question
    103 as the stopgap ruling 107 replaces.
113. **The findings of part 8** (findings 16, 17 and 19, and the absent
    `why` row for a filed path, questions 92 and 101). Ruled: fixed in
    the next engine change.

Progress on 2026-12-04. Rulings 106 to 108 and 113 are built in both
engines and the definition. Ruling 107 in the reference value
(`memberShort`, `find` and `scope` of `ts/src/val/RefVal.ts` and
`go/ref.go`): a `$` path of a template's file that stands at no member
waits, and the copy a name's use takes reads again at the member; rows
`rn-body-template*` of `test/spec/root-paths.tsv`. Ruling 106 in
`listedNames` (`ts/src/lang.ts`, `go/source.go`), which refuses a root
list before the names land; rows `rn-root-list*`. Ruling 113: the list
element parses alike (`headBelowTop` in both ports, the spread
alternative without the pair-key depth; rows in `test/spec/alias.tsv`
and `test/spec/spread-list.tsv`), the included file's frame shows the
file's lines through the API (`includedTexts` in `ts/src/aontu.ts`;
rows `ff-*`), both runners write the fixtures directory as
`__FIXTURES__` in a `why` report (rows `why-filed-*`), and the
playground bundle is rebuilt. Ruling 108 in the definition
(`Decls.landingChecks` in `spec/Aontu/Paths.lean`, decision 135; rows
wf66 to wf86), and the rows of ruling 107 (wf87 to wf116), which both
engines answer. The choices settled in the building are listed in the
handover under "The rulings after part 8, as built", each a question
for the maintainer; one is open: an unused body whose `$` names nothing
in a file used only as a spread's template is no error in both engines
and the definition today, where the definition's builder recommends
reading it at each member as ruling 107 reads a used body.

Put to the maintainer on 2026-12-05, from the choices the building of
rulings 106 to 113 settled (the handover's questions 111 to 118), and
ruled the same day in one question dialog.

114. **The choices settled in the building of rulings 106 to 113**
    (questions 111, 112, 114, 115 and 116): a template member that
    lacks the key a body reads is `no_path` at the member's own field,
    framed at the `$` path in the file; the hoisted declaration, at no
    member, is never reported, a template with no members answering
    `{}`; a destructure as a list element is refused under the first
    name it takes, the wildcard under its own spelling, framed at the
    head; a file under a map in a root list is refused at that map's
    element; Go's order of a map's names, its own after a splice's, is
    fixed rather than registered. Ruled: confirmed as built.
115. **How "stands at no member" is carried** (question 113): the
    place's first segment being a name a landing hoisted, spelled with
    the landed separator, a structural signal rather than a dedicated
    mark on the reference. Ruled: keep the structural signal.
116. **An unused declaration body whose `$` path names nothing, in a
    file used only as a spread's template or a call's argument**
    (question 117). Such a body is read at no landing, so it is no
    error in both engines and the definition today. Ruled: read at
    each member, as ruling 107 reads a used body, so a member lacking
    the key is `no_path` and a template with no members raises no
    error; both engines and the definition move, with rows.
117. **The canon of a captured address's conjunct in `model why`**
    (question 118, the handover's finding 21): `path(path($.a))` in
    both engines, in the entry document as in a file. Ruled: fixed in
    both ports, the row `why-filed-capture` moving with it.

Progress on 2026-12-05. Rulings 114 to 117 are built in both engines
and the definition. Ruling 116 in `landNames` (`ts/src/lang.ts`,
`go/source.go`): where a template's file lands, a declaration nothing
in the file uses is held at each member as a use under a check key
(`checkKey` of `ts/src/aliasname.ts` and `go/source.go`, which
`declaredKeys` and `declaredName` skip), so a member lacking the key
is `no_path` at the declaration's name below the member, `$.t.m.%U`,
framed at the `$` path in the file, and a template with no members
raises nothing; rows `rn-body-unused*` of `test/spec/root-paths.tsv`.
Ruling 117 in the path value (`captured` of
`ts/src/val/PathFuncVal.ts` and `go/func.go`): a call that captured a
written address has that address as its canon, so `model why` prints
`path($.a)` once; rows `why-filed-capture` and `why-entry-capture` of
`test/spec/why.tsv`. Ruling 116 in the definition (`Val.unlanded` and
`Decls.landedReads` in `spec/Aontu/Paths.lean`; decision 136, which
also records ruling 115; decision 135 amended; decision 131 confirmed
by ruling 114): a plain load at no place of the tree is met with a
reader for each body of a name the file declares, an optional member
under a name nothing writes, read at each member or element where the
file lands; rows wf117 to wf152 of `test/spec/def-path.tsv`, which
both engines answer. Rulings 114 and 115 confirm what was built. The
choices settled in the building are listed in the handover under
"Rulings 114 to 117, as built", each a question for the maintainer.

## The rulings after LV1

Put to the maintainer on 2026-12-09, from item 6 of the handover's
"What waits on the maintainer" and its findings 22 to 24, and ruled
the same day in one question dialog.

122. **The baseline** (item 6, for LV2). Ruled: the language of the
    release that first ships annotations, 0.77, where ruling 37 read
    0.76. A file with no annotation, or an older one (ruling 121),
    reads as 0.77, and LV2's table starts with the changes of 0.78,
    never translating back to 0.76.3. The other choice kept ruling 37
    as written, the table translating back each change since 0.76.3,
    #474's among them. Three things follow. Neither engine names the
    baseline: a file with none, or an older one, reads as the engine's
    own language, 0.77 once ruling 123 moves `VERSION`. The table is
    empty until a change of meaning after 0.77, so its reading lands
    with its first entry, under LV4's rule, a reading with no entry
    being code no test reaches. And the kinds come with 0.77, so
    ruling 32's bare word that stays a string in an older file stays
    one in no file, and ruling 51's quoted name holds in every file.
123. **The version of main** (item 6, for ST1). Ruled: ST1, the first
    change that gives 0.77 a meaning, moves `VERSION` on main to
    0.77.0, so a build of main reads a file naming 0.77 from then on,
    and the release ships as 0.77.x. The other choice kept `VERSION`
    at 0.76.0 until the release, a build of main also reading the next
    minor as its own until the release step took that away.
124. **The canon of `+`** (finding 24). Ruled: fixed, the hash
    changing. An operand of `+` whose canon has an operator binding
    looser than `+` is written in parentheses, in both engines with
    shared rows, so only a document whose canon was ambiguous gets a
    new canon and hash. The other choice left it, filed as an issue.
125. **Findings 22 and 23.** Ruled: both fixed. The two engines frame
    finding 22's held link at one site, with a shared row, and the two
    language servers send one coded diagnostic at a parse refusal's
    site, with tests in both. The other choice filed them as issues.

## The rulings after ST1

Put to the maintainer on 2026-12-09, from the handover's findings 25
to 32 and the questions that ST1's engines and part 9 left, and ruled
on 2026-12-10 in one question dialog.

126. **Findings 25 to 29.** Ruled: all five fixed, in both engines
    with shared rows. A view label reads the constraint a path value
    holds, so an address the constraint refuses labels its node as
    unresolved (25); TypeScript's `file()` takes a string name only, as
    Go does (26); a default's canon groups an operand of a looser
    operator, as ruling 124 does for `+`, so only a document whose
    canon was ambiguous gets a new canon and hash (27); Go writes a
    meet inside a `+` operand flattened and ordered, as TypeScript
    does (28); and a rider inside a `+` operand is written once (29).
    The other choices left 27, so that no hash changed, or filed all
    five as issues.
127. **The older defects of findings 30 to 32.** Ruled: all twelve
    fixed. The nine differences between the engines answer alike in
    both, with shared rows; a chain of colons past the nesting budget
    is `max_depth` in both; `x: }` is framed at the `}`; a lone default
    path value records its loss in the JSON Schema export, as a scalar
    type's does; and `docs/trust.md` names the format reader's step
    bound. The other choices fixed the nine differences alone, or filed
    all twelve as issues.
128. **A scalar type's output options** (decision 138 of the
    definition). Ruled: none. A scalar type takes none of a string's
    options, a family of its own as `path` has, so
    `semver("1.0.0-rc.1") & gen({case: "upper"})` is `gen_option`, and
    a value always writes its canonical text, as the definition has it.
    The other choice kept a string's options for a scalar type's text.
129. **The rest of part 9.** Ruled: LV3 to LV5 are built now. LV2
    closes by ruling 122, its reading landing with the table's first
    entry under LV4's rule. LV3's command writes the engine's version
    into a file's `%aontu`, with a check mode for CI, its rewriting of
    forms landing with the table's first entry; LV4's rule goes into the
    contributor docs; and LV5 writes the reference's section on
    versions, a how-to on upgrading a file and the row of the guide for
    CUE users. The other choice deferred part 9 to the first change of
    meaning after 0.77.

Progress on 2026-12-10. Rulings 126, 128 and 129 are built in both
engines: findings 25 to 29 as the handover records under each, and
ruling 128 and LV3 to LV5 as the progress notes of parts 9 and 10
say. Ruling 127 is built in both engines too (#1236), as the handover
records under findings 30 to 32: the nine differences answer alike,
a value nested past the depth budget is `max_depth` before it
evaluates, and an elided value is framed where its value was due.

## The rulings after LV3 and ST2

Put to the maintainer on 2026-12-10, from the choices that LV3 to LV5
and ST2 settled in the building, and ruled the same day in one
question dialog. The other choices those builds settled are listed in
the handover.

130. **LV4's boundary.** Ruled: an engine fixed to answer as the
    definition already says is a defect fix, landing with rows and a
    line in the changelog but no entry in the table and no change of
    version; `VERSION` moves with the first change that gives a minor
    release a meaning. The other choice gave every fix that changes an
    answer an entry, so a file stating an older version kept a
    defective answer.
131. **An offset in a time or a datetime** (ST2). Ruled: a value is
    its instant in UTC, so `datetime("2024-03-01T00:30:00+01:00")` is
    `datetime("2024-02-29T23:30:00Z")`, two spellings of one instant
    are one value, and equality, the bounds and `sort` agree; an
    instant whose date in UTC leaves the years 0000 to 9999 is
    `scalar_text`. The other choice kept the offset as written, so two
    spellings of one instant were unequal values.
132. **What a duration is** (ST2). Ruled: XML Schema 1.1's months and
    seconds, a year being twelve months and a day 24 hours, so `PT60M`
    is `PT1H`, `P1W` is `P7D` and `P1D` is `PT24H`, while `P1M` and
    `P30D` are two values; the canonical text has no weeks, and zero
    is `PT0S`. The other choice kept days a third count, so `P1D` and
    `PT24H` were unequal and unordered.
133. **The order of durations** (ST2). Ruled: one duration is at most
    another when it is no longer from the start of any month, counted
    exactly over the 400-year cycle, so `min(duration("P28D"))` admits
    `P1M`, and `P1M` is unordered with `P29D` and `P30D`; a bound
    admits only what the order places inside it, and `sort` refuses two
    values it can't place. The other choice compared from XML Schema's
    four fixed starts, leaving `P28D` and `P1M` unordered.

## The rulings after ruling 127, ST4 and ST5

Put to the maintainer on 2026-12-10, from finding 37 of the handover
and the choices that ST4 and ST5 settled in the building, and ruled
the same day in one question dialog. The other choices those builds
settled are listed in the handover.

134. **A refusal inside a loaded document, in a language server.**
    Ruled: both servers place it at the include that loaded the
    document, and its message names the loaded file with its line and
    column. The other choices kept the loaded file's coordinates on the
    open document, read by row and column in both, or published the
    refusal for the loaded file alone.
135. **The order of `uri` and `email`** (ST4). Ruled: by their
    canonical text's code points, as strings order, so the bounds,
    `sort`, `least` and `greatest` take them; the order is total and
    means nothing beyond the text. The other choice refused a bound on
    either, and a `sort` of them, as for a path.
136. **`+` and `join` of a `bytes` value** (ST5). Ruled: as for every
    scalar type, they read the value's canonical text, padded base64,
    so `bytes("aGk=") + bytes("aGk=")` is the string `"aGk=aGk="`; a
    concatenation of byte sequences would be a function of its own.
    The other choices refused the value, or joined the bytes.
137. **The canonical text of a `uri`** (ST4). Ruled: the normalisation
    RFC 3986 bases on syntax alone, section 6.2.2, for every scheme:
    the scheme and host in lower case, percent-encoding in upper case,
    a percent-encoded unreserved character decoded, and dot segments
    removed, so `uri("HTTP://Example.com/a/../%7euser")` is
    `uri("http://example.com/~user")`. No rule of a scheme's own, so a
    default port stays. The other choices kept the text as written, or
    added each scheme's own rules from a table of schemes.

Progress on 2026-12-16. Ruling 134 is built in both language servers.
A problem inside an included file stands at the `@` of the open
document's include that loaded it, one character, however many loads
deep it lies, and its message starts with its place in that file, such
as `./conf.aontu:2:8: `, the file named as an include in the
document's folder would name it.

## The rulings on BT3 and on ruling 127's findings

Put to the maintainer on 2026-12-16, from BT3's question of what a
package carries and from findings 38 to 45 of the handover, and ruled
the same day in one question dialog.

138. **What a package carries for an include read by an option**
    (BT3). Ruled: a package's declaration lists the extensions its own
    includes read as text and as bytes. Its archive admits files of
    exactly those extensions, and its includes read them so with no
    flag, so a consumer passes nothing. The other choices kept such
    files out of a package, or widened the archive by an option at
    packing that every consumer of the package repeats.
139. **Findings 38 to 45 of the handover.** Ruled: fix 38 to 42, 44
    and 45 in both engines, each answer the one both engines agree on.
    A repeated key whose value is elided, and an elided key pattern in
    a list, are `elided_value`; Go windows a long line in an error's
    excerpt as TypeScript does; and `docs/trust.md` names every code a
    budget raises. Finding 43, the depth budget's trip depending on the
    order of evaluation, is recorded in `docs/trust.md` as a known
    limit, and the budget is unchanged. The other choices also made
    the trip independent of that order, or left the eight as they are.

Progress on 2026-12-16. Ruling 139 is built in both engines. An elided
value is `elided_value` whatever another statement gives its key, in
either order and through a load; a list with an elided spread is
refused as a map with one is; and an alias declaration as a list
element keeps the element's path. Go frames a refused key in the
loaded document that writes it, in the CLI and `vet`, and windows a
long line in an error's excerpt as TypeScript does. `docs/trust.md`
names every code a budget raises, and records the depth budget's trip
depending on the order of evaluation as a known limit. Ruling 138 is
built with BT3.

## The rulings on the package boundary and on the findings of rulings 134 and 139

Put to the maintainer on 2026-12-16, from what building BT3 and
rulings 134 and 139 found, and ruled the same day in one question
dialog. The other choices those builds settled are listed in the
handover.

140. **A consumer's flags and a package** (BT3). Ruled: a consumer's
    `--text-ext` and `--bytes-ext` stop at a package's boundary. A file
    inside another package reads by that package's own declaration
    alone, and the package verbs and the verification of a pinned
    module read no flag, in both engines. That ends a difference
    between them: TypeScript read the consumer's flag into the
    verification, and Go read none. The other choice let a consumer's
    flags widen every package, the verification reading them in both.
141. **Two defects of an alias declaration's value** (findings 57 and
    58 of the handover). Ruled: fix both, in both engines. An elided
    value in a declaration nothing uses is refused at the
    declaration's path, framed where its value was due, used or not.
    A declaration written after a key's colon answers as one in a list
    element does: its value at the key's path, an elided one
    `elided_value` where it was due, and a refusal inside it framed at
    the value. The other choices fixed the second only, or recorded
    both.
142. **Four problems Go reports without their file** (finding 49).
    Ruled: Go's engine gives each its file, as finding 40's fix did for
    a refused key: an unknown variable that starts a path, an unbound
    hole, an alias below the top level and an argument of `export`. Go's
    CLI then frames them as TypeScript's does, and both servers place
    them at the include. The other choice kept them as a limitation of
    the Go server.
143. **A crash and two differences between the engines** (findings 54
    to 56). Ruled: fix TypeScript's crash on a value include of a file
    holding `foo = 1`; an include of a value that is not a map, merged
    into a map, which Go answered with nothing; and a list written
    without brackets, whose spread TypeScript dropped. Each answer is
    the one both engines agree on. The four differences of placement,
    findings 50 to 53, are recorded. The other choices fixed all seven,
    the crash alone, or none.

Progress on 2026-12-16. Rulings 141 to 143 are built. An elided value
in an alias declaration is refused where it was written, used or not,
and a declaration after a key's colon answers as one in a list element
does, in both engines. Go gives an unknown variable that starts a path,
an unbound hole, an alias below the top level and an argument of
`export` their file, so both servers place them at the include. A list
without brackets reads as a list in both engines, each element at its
own index, and an included value that is no map meets the map that
holds it. The definition's oracle doubles a backslash in every
expected cell it writes, and holds rows for each scalar type's output
options.

## The rulings on a large binary include, the package system and what building rulings 141 to 143 found

Put to the maintainer on 2026-12-16, from finding 59 and from what
building rulings 141 to 143 found, and ruled the same day in one
question dialog. The handover lists each finding.

144. **The canon of a large binary include** (finding 59). Ruled:
    `bytes()` decodes base64, base64url and hex directly, with no step
    bound, in both engines, as the definition already does. The cost
    stays linear in the text, and every canon reads back. The other
    choice kept the bound and stated the limit.
145. **The package system's closed types** (BT3). Ruled:
    `aontu-lang/system` learns a package file's `pkg.text_ext` and
    `pkg.bytes_ext`, and their restatement in a manifest, with a test,
    as a pull request there. Its write path's allowlist of archive
    entries then admits what a manifest's lists name, as the client's
    does. The other choice left it to the maintainer.
146. **Eight choices settled in building rulings 141 and 143.** Ruled:
    kept as built. The handover's last section lists them.
147. **Fourteen issues found in building rulings 141 and 143** (findings
    63 to 76). Ruled: fix all in both engines, each defect to one
    answer, and refuse each of the four tightenings, findings 63, 64,
    71 and 72, with the code both engines agree on. The other choices
    fixed the defects only, or recorded all. The defects of the same
    kinds that building ruling 142 and restoring the coverage gate
    found, findings 77 to 84, are fixed under the same ruling.

Ruling 145 is built and merged in the package system's repository, as
aontu-lang/system#33, on 2026-12-16. A file that only a manifest's
lists admit waits on a release of 0.77.0 before that repository's
Worker publishes it. Building it found two more defects of ruling
147's kinds, findings 89 and 90, fixed under the same ruling.

## The rulings on a confinement root, the package system's follow-ups and the release

Put to the maintainer on 2026-12-16, after ruling 147, from what
building ruling 145 and the review of #1252 found, and ruled the same
day in one question dialog.

148. **Module resolution under a confinement root** (finding 93).
    Ruled: under a root, module resolution looks no further than the
    root, as the walk for a package file does. A lockfile, an alias
    declaration or a vendored module inside the root still resolves,
    and the trust contract's "package resolution never runs" is made
    exact. The other choices refused every module import under a root,
    or kept the behaviour and rewrote the contract's sentence.
149. **The package system's two follow-ups** (finding 92). Ruled: both
    now, each as a pull request merged after its checks. Step 19 of
    `aontu-lang/system` checks no file read as bytes, and
    `aontu-lang/mod` says how acquire and sync read a package's
    extension lists. The other choices did step 19 alone, or left both
    to the maintainer.
150. **A release of 0.77.0.** Ruled: once the pull requests of rulings
    134 to 148 are merged, 0.77.0 is released as
    [the release page](../docs/release-and-tag.md) says, over OIDC,
    then pinned in the package system's Worker. The other choice left
    the release to the maintainer.

Rulings 144, 147 and 148 are built in both engines, in one pull request
with the coverage page's counts (findings 60 and 85), the problems
found bringing the package system to 0.77.0 (findings 142 to 146 and
149 to 151), and a default over a waiting call (#1184) with what the
definition's answers showed beside it (findings 152 to 165, 171, 172
and 188 to 194). The first half of ruling 149 is merged in the package
system's repository, as aontu-lang/system#42; the second half, the
client's text, describes 0.77.0 and waits for the release of ruling 150.

## The rulings on the open questions of rulings 144 to 149, on five issues and on 0.77.1

Put to the maintainer on 2026-12-23 and again, each with a
recommendation, on 2026-12-25, and ruled that day by one answer: every
recommendation is taken, and 0.77.1 is published first. The handover
lists each finding, and each issue holds its own table of answers.

151. **An include reads only the file its path names** (findings 99,
    100 and 131). Ruled: Go's answer. TypeScript no longer looks in
    `node_modules`, up the folders or at `<name>/index.<name>.aontu`.
    The other choices added the searches to Go, or recorded them in
    `DIVERGENCE.md`.
152. **Every parse refusal where nothing generates.** Ruled: a value
    that the parser refuses is refused in a value that is never
    generated too, as ruling 147 refuses an elided one there:
    `t: {&: {a: 50%}}` and `a: *1 | 50%`. A written `nil` stays out of
    it.
153. **A trial whose argument is a refused value.** Ruled:
    `invalid-arg` at the trial, whether the trial is built at parse or
    is pending, as for `neq` and `must`.
154. **A refused value inside a `gen()` custom expression.** Ruled:
    its own code and place are reported. Both engines read the
    expression's parsed value for refusals before it becomes text.
155. **The path `vet` reports under an anchor** (finding 103). Ruled:
    TypeScript's, `$.a.t.x`, the place in the document that the anchor
    makes of the data. Go moves.
156. **Two joined trailing comments.** Ruled: two spaces between them
    on every path of the formatter, `# inner  # outer`, and the rows
    move with it.
157. **A package file that fails to evaluate** (finding 125). Ruled:
    the import is refused and the refusal names the file, where it was
    resolved as if the file declared nothing.
158. **An operator's repeated refusal** (finding 109). Ruled: fixed
    under ruling 147, so `x: $foo+1` prints its refusal once.
159. **The choices settled in building rulings 144 and 147 to 149.**
    Ruled: kept as built, as ruling 146 kept the last batch's. A
    refused call named as written, the sixth question, stands with
    them.
160. **The lockfile that answers for a package in a closure** (finding
    141). Ruled: the importing project's lockfile answers for the
    whole closure, as the reference says of a flat vendor tree. The
    other choice let each package keep the versions its own lockfile
    pins.
161. **A bare `close()` in a name's body** (finding 180). Ruled: the
    definition's reading. The call is read where the name is used, so
    `%Y = close() & {b: 1}` with `x: %Y & {c: 1}` seals `{b: 1, c: 1}`.
    Both engines move.
162. **What a check reads of a hidden member** (finding 182). Ruled:
    the engines' answer. `nof(1, {a: 1, z: 2})` sees the `z` that
    `hide(2)` marks, as `match` does. The definition moves.
163. **Whether `vet` lets a check wait for the data.** Ruled: it does.
    A check that reads a field with no value yet, as in
    `r: {lo: integer, hi: integer & min(.lo)}`, is judged with the
    data, in the definition and both engines.
164. **A copy of a template that the `close()` around it closed**
    (finding 254). Ruled: the copy opens it, so `copy(close(v))` is
    `copy(v)` for any `v`, wherever the copy is written. Only a seal
    written in the template is the template's own. Both engines and
    the definition move.
165. **A cycle that a spread closes in one result of a waiting
    `match`** (#1275). Ruled: the schema's error, as the same cycle is
    with the member written out, in every mode of `vet`. All three
    move.
166. **A member beside a disjunction that reads a key of its arms**
    (#1289). Ruled: it reads its paths in each arm, as both engines
    do. The definition moves, and the reference's sentence on a path
    from outside into an arm with it.
167. **What a default's parent type lifts** (#1291). Ruled: a member
    that the default holds is lifted as the default alone holds it,
    not as the rest of the schema narrows it. The engines and the row
    `pref-lone-path-parent-arm-of-a-kind` stand, and the definition
    moves.
168. **A relative path in a template that leads back to it** (#1304).
    Ruled: each level reads the path where it stands, as the reference
    says of a relative path in a recursive name's body. The second
    level is `no_path` where the data reach it. The definition moves
    on the first row of the issue's table, and both engines on the
    second and third.
169. **The parent type of a recursive name** (#1315). Ruled: each
    level's own parent type. The name unfolds one level where it meets
    a map, and that level is lifted. Both engines and the definition
    move, and what `super($.N)` prints on its own stays.
170. **A release of 0.77.1.** Ruled: published as
    [the release page](../docs/release-and-tag.md) says, over OIDC,
    with the binaries, the Linux packages and the container image that
    0.77.0 went out without.

None of rulings 151 to 169 adds an entry to the table of translations
([Changing what the language means](../docs/contributing/language-changes.md)).
Each brings an engine or the definition to a rule that is already
published or ruled, or gives an answer to a document that every release
refused or left unresolved, so each lands as a defect fixed, with its
rows and a changelog entry that names the answers that move. That
reading is the building's, and the maintainer's to change.

Where a ruling moves the engines and the definition both, rulings 163
to 165, 168 and 169, one change carries the two: the definition's
generated rows are checked against both engines, and its ledger of
rows they answer otherwise is bounded at none.

Rulings 151 to 158, 160 and 161 are built in both engines, by the pull
request that carried this section, and ruling 170 is carried out.
Rulings 163 and 165 are built in both engines and the definition, and
rulings 162, 166 and 167 in the definition, where both engines stood.
[The handover](../admin/handover.md#start-here-what-is-left) holds the
state of the rest, the choices each building settled where its ruling
was silent, and what it found and left.

## Where the plan meets the decision records

On 2026-11-24 the owner asked that every decision record be confirmed
as followed. What this plan has built, and the plan itself, were read
against all 81 records of [ADR.md](../ADR.md). The built work broke
two. ADR-080 was broken in KP1 and corrected before it merged, as
[part 4](#part-4-a-short-form-for-a-key-pattern) says. ADR-001 was
broken in three places of merged work, corrected on 2026-11-25 and
listed first below. The plan also proposes things that a record
forbids or constrains as the record stands. Each is listed so that its
task lands with the record named, or waits on a ruling. None of those
is built.

### Corrected in merged work: ADR-001

| What | Was | Now |
|---|---|---|
| A host value that reads a path, bound through `hostVars` or `HostVars` | TypeScript read `.k` from the top and Go from where the name was read. Only the commands refused it | both engines refuse it where it is read, as `invalid_var_kind`, with rows in `test/spec/var.tsv` and a twin test in each port |
| The frame of a binding that has both a source option and `text` | `--vars f n` in TypeScript and `--var-text n` in Go | the option that bound it, in both |
| An error in a binding's own source | framed at the binding's option in TypeScript and at no file in Go, and named at the path inside the binding in TypeScript and at the path that read it in Go | the binding's option and the path inside the binding, in both, and the refusal is kept where a path stands beside it |
| Go reading a prefix operator's place back from its operand | recorded in part 3 here and in a comment | registered in [DIVERGENCE.md](../DIVERGENCE.md#structural-divergences) |

### Needs a ruling

| Record | Task | The conflict |
|---|---|---|
| ADR-080, decision 2 | LV2 of [part 9](#part-9-language-versions) | An older file is read through a table of translations, and canon and the hash are taken after it. Canon then writes a form the file never wrote, which ADR-080 forbids of a builtin. Either canon is taken before the translation, or the ADR says a translation between versions is no rewriting in its sense. |

### A record changes with the task

| Record | Task | What changes |
|---|---|---|
| ADR-014, ADR-015, ADR-016, retired | RP1 to RP3 | `$` becomes the root of its own file and `$$` the global root, and a captured path written in an included file generates the address of its node in the output. The records are retired: `ADR.md` holds only the fundamentals, and these exist only in history, at commit ae76d1f5. Nothing in `ADR.md` is amended; the change is recorded in the changelog and in the language reference. |
| ADR-029, retired | RP4 | A bundled model could be included under a key. The record is retired as the three above are, so nothing in `ADR.md` is amended; the change and its lint are recorded in the changelog and in the language reference and the error reference. |
| ADR-034 | ruling 40 | `maybe(v, fallback)` gives `maybe` a second argument. The ADR declares `maybe(v) : any` and sets a `default(v, d)` aside. |
| ADR-033 | ST3 | `semver` becomes a scalar type made by a call. The ADR has `Semver` use the pair and stay a list. |
| ADR-012 | ruling D of [IO-FORMATS.0.md](IO-FORMATS.0.md) | CSV is read through an include. The ADR keeps `.csv` out because the two ports' CSV readers disagree, so the task shows that they agree first. |
| ADR-038 | ruling B of IO-FORMATS.0.md | An output flag is a second way to write a value. The ADR asks to be superseded and not amended by a row. |
| ADR-039, part 7 | BT3, and ruling D of IO-FORMATS.0.md | New extensions reach a package. The archive allowlist admits exactly the files it names. |

### To be said when the task is written

| Record | Task | What the task says |
|---|---|---|
| ADR-003 | BT1, ST2 to ST5 | That aontu and not the host computes an instant, a canonical spelling and base64, with the input rewritten first. |
| ADR-005, rule 2 | C5 | How `outer(up?)` reads an enclosing generator without a fill walk crossing into a template from outside. |
| ADR-006, rule 2 | ruling 46 | How a generator over its own bag reads a source that hasn't finished resolving. |
| ADR-010 | LV1 | That the alias name `aontu` gains a meaning of the engine's. An alias name is no key of the tree. |
| ADR-052, item 5 | LV1 | That `%aontu = { version }` stays a declaration, outside the hash form. |
| ADR-044 | CG5 | That the site's page is drawn from the guide and restates no behaviour of the engine. |

Two things already on `main` strain a record, and this plan made
neither. A disjunction's arm order changes its canon and its hash,
where ADR-081 names the arms of `|`. A `move()` is written as
`pref(…)` in the canon rows `move-chain-canon` and
`move-chain-reorder-canon`, which also differ by member order. The
guard on canon rows, `canon-writes-no-call-the-source-lacks`, lists
the second as it stands.

## The order across parts

1. **The questions.** P0 and the rounds of parts 8 to 11 are done.
   Nothing in any part waits on a ruling now.
2. **What stands on nothing.** C6 and C7 of part 1, CG1 and CG2, LS1,
   LS4 and LS9, and IS3. IS1 and IS2 are done. The workstreams of the
   issue plan run beside all of it.
3. **The small and visible.** HV1, then KP1, then BT1, with the
   fallback of ruling 40 and the Markdown conventions of ruling 41.
   Each is one change in both ports.
4. **Before a built-in that reads a key or counts a level.** The
   issues on `key()` that part 11 names land before C3 and C5.
5. **Roots, then versions, then types.** RP1, then LV1, then ST1: the
   baseline of part 9 is fixed after `$` changes, and the kinds of
   part 10 need a file's version.
6. **The language server on LS1**, in the order of its table.
7. **The guide, CG4**, once the corpus holds its examples. Every other
   part's documentation task then adds its row to it.
8. **The pins.** IS3 comes before the task that raises them.

Part 5 has no place in this order: OpenAPI is deferred by ruling. Part
1 keeps its own [order](#order).

## What stays outside

These findings of the comparison are not taken up by this plan:

| Finding | Where it stands |
|---|---|
| OpenAPI import and export | deferred by ruling on 2026-11-21, to be added separately. [Part 5](#part-5-openapi) holds what was found |
| YAML, TOML and the other formats, in and out | ruled on 2026-11-21, in [IO-FORMATS.0.md](IO-FORMATS.0.md#the-rulings) |
| A package repository that serves | M6 of [CONFIG-LANGUAGES-PLAN.0.md](CONFIG-LANGUAGES-PLAN.0.md) |
| Type generation for a host language | L9 of that plan |
| Bindings beyond TypeScript and Go | L7 of that plan |
| A guide for JSON Schema users | the second half of its H3 |
| A `trim` that rewrites | in no plan. [#860](https://github.com/aontu-lang/aontu/issues/860), what `trim --check` examines, is placed in part 11 |
| Protobuf | in no plan. tabnas reads `.proto`, so reading could follow the readers that ruling D adds |
| A standard library: time, network addresses, hashes, number and text conversion | in no plan |
| A package of several files as the unit | in no plan |

The decisions that rule out CUE's other features are listed in the
comparison, under
[What this suggests for aontu](CUE-COMPARISON.0.md#what-this-suggests-for-aontu).

## Done when, for parts 2 to 11

- **Part 2:** every probe is held on both sides, and the guide prints
  no line that a test doesn't hold.
- **Part 3:** each request in the table of part 3 gets an answer from
  both servers, and the same one.
- **Part 4:** the pattern example has a spelling of one call that
  means what the guarded spread means, and canon writes that call.
- **Part 5:** deferred by ruling, so nothing here is owed.
- **Part 6:** the document of #862 evaluates, vets and hashes from the
  command line in both ports.
- **Part 7:** `text` and `back` have spellings, and a 64-bit integer
  has a name.
- **Part 8:** a file included under a key answers its own `$` paths,
  and the document of #842 evaluates in both engines.
- **Part 9:** a file written for the baseline answers the same after a
  change of meaning lands, and its rewritten copy has the same hash.
- **Part 10:** in a file of the new version `date("2026-11-21")` is a
  value of the kind `date`, and `semver("1.10.0")` sorts after
  `semver("1.9.0")`.
- **Part 11:** each open issue is closed or has its ruling built, and
  `admin/issue-plan.md` places every one.
