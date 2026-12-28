# Handover: the Lean definition

Where the work on aontu's Lean definition stands on 2026-12-03, and what
whoever takes it on needs to know. The plan is
[`sketch/DEFINITION.0.md`](../sketch/DEFINITION.0.md): its phases (§5),
its decisions and rulings (§7) and its risks. This note is the state of
the work against it, what waits on whom, and what was learned building
it. It is a snapshot: the plan's phase rows,
[`spec/README.md`](../spec/README.md), [`CHANGELOG.md`](../CHANGELOG.md)
and the merged pull requests stay current, and this note does not.

## Where it stands

- **Shared rows generated from the definition:** 45,792 of the 58,503
  rows in `test/spec/*.tsv` (78.3 %) are written by the oracle into the
  fourteen `test/spec/def-*.tsv` files, and both engines answer every
  one as the definition does. The ledger, `spec/ledger.tsv`, is empty.
  The share falls a little whenever engine work adds hand-written rows
  faster than the definition adds generated ones.
- **The definition:** 26 modules in `spec/Aontu/`, 39,583 lines and
  1,324 theorems, none resting on `sorry`. The oracle is
  `spec/Oracle.lean` and 64 modules in `spec/Oracle/`, 17,756 lines.
- **The phases:** P0, P1, P3, P4 and P6 are marked landed. P5 and P7
  to P12 are partial. P2's row carries no status word; what is left of
  it is the seal gaps in the README's list, #1123, #1128, #1156 and
  #1157 among them.

What each partial phase still lacks, from its row in the plan and the
README's list of gaps. That list names each case the definition doesn't
state yet, with its issue, and is the place to start:

| Phase | Left |
|---|---|
| P5, order and verdicts | of the 199 rows of `subsume.tsv` the subsume differential reads, 18 whose documents write a path, which the order doesn't read, and 44 where both engines commit and the order decides neither way (below); the proof that a verdict is independent of the order a document is written in, which the rows `od0` on and `mp0` on check by evaluation |
| P7, the migration | rules 054 and 062, which the definition states only as meaning or not at all; 052 is stated now (ruling 100), but for the canon text of a number that is no integer and the records a disjunction's duplicate arms pool |
| P8, calls on values | #1116 and #1117, where the mark of a parent type is lost or misplaced by a meet; #1119, `range` over a default, where both engines move; #1173, the arguments no ruling names yet, a bound, `sort`'s key and direction, a `pack` key, a component's spec and `len`, which still part on a default (for a ruling); #1174, `parse(g)` alone over a grammar that is a choice, a kind or no string; #1175, a pattern or an acronym list met with a kind; #1176, a grammar whose rule has no elements; #1178, a path under `join`; #1121, a list shorter than a list arm; the rest as its row in the plan lists it |
| P9, generation | rows for a named table that names itself over a selection the data alone supplies, which the definition now answers and the oracle is too slow to generate (below); #1074; the `null-guard-generates` row of #1073 |
| P10, names and documents | a `move` of a list's element (#668); the bundled vocabularies and the `aontu:` models as documents; #1137, what is left of the `key()` cluster and of a copy in a template (below) |
| P11, links and relations | rows for a link in a generator's template whose data another link's template makes (below); the proof for a relation in a spread's template, which the reading answers too slowly |
| P12, grammars | the shaping of a grammar's tree by its annotations, stated over a raw parse the host supplies |

**P11's first item reads already.** A link inside a disjunction or a
selection has been read since 2026-11-06, rows rf108 on and rf150 on.
A link in the template of a generator whose data another link's
template makes reads too: the definition and both engines write the
same output for an `each` and for a `pack` over a list a link's
template supplies, as below. Only rows for it are owed, and the plan's
P11 row now says so:

```aontu
src: {}
l: relate({items: ["a"]}) & path($.src)
x: each($.src.items, {d: relate({z: 1}) & path($.y)})
y: {z: integer}
```

## In flight

The five parallel sessions (tracks A to E) were closed on 2026-11-27.
A session on 2026-11-30 finished the three unbuilt branches of C, A and
D and the nightly's failures, in pull request #1104, which was open
when this note was written. What each track holds now:

- **C** (P5, then P12): finished for P5. `ts/scripts/subsume-rows.cjs`
  writes `spec/Oracle/SubsumeRowCases.lean` through `defterm.cjs`,
  reading 199 of `subsume.tsv`'s 201 rows, and
  `test/spec/def-subsume-rows.tsv` holds 127 rows, where it held 90.
  - **What the branch lacked.** As it stood it read rows the order
    cannot judge, and its first regeneration held two unsound rows: a
    stray path read as `does_not_subsume`, and a pattern the checker
    cannot read taken as a refusal. `rowAnswer` in
    `spec/Oracle/SubsumeRows.lean` now answers only where the order
    reads both sides whole (`rowPlain`) and neither is ill-formed, and
    an instance refutes only where the checker reads both sides
    (`rowReads`), which is a theorem, `row_witness_exact`.
    `rowSamples` builds data along a side's structure, since a side
    that writes a kind generates no document to try.
  - **Left:** of the 199 rows, 18 write a path, two are ill-formed,
    and 52 get no answer. 44 of the 52 have a committed golden: 21 the
    order doesn't show to hold, 12 the checker can't read, 11 with no
    witness. The two `at` rows are left out, since `defterm.cjs` has no
    term for `at`. No row is awaited: `self-spread-residue-closed`
    read otherwise in both engines until ruling 105 was built (#1103).
    P12 has not started: the shaping lives in
    `@tabnas/abnf`'s compiled builders, and the oracle's host parses
    only one-literal grammars, so its rows need a richer host.
- **A** (P9): #1088 is fixed. #1066, the `custom` output option, merged
  earlier.
  - **What was built.** `Val.members` and `Val.keyedMembers` in
    `spec/Aontu/Verdict.lean` read `list & [..]` and `map & {..}` as
    the bag, the kind on either side or met twice (`Val.bagKind?`),
    and `at` steps in it too (`Val.bag`). `Decls.readJ` expands the
    read schema again for the data's turns. Rows kb0 on and sd0 on of
    `test/spec/def-path.tsv` hold it, cases in
    `spec/Oracle/EmitData.lean`.
  - **The recursive document has no row.** The issue's named table
    over a tree the data supplies answers `valid` in the three modes,
    as both engines do, for a tree of one level and of three, and in
    the one mode run for a tree of six. One mode takes the oracle a
    minute for the first, four for the second and forty for the third,
    so a row stays impractical: take a smaller table, or prove a
    theorem over `Decls.readJ` instead.
  - **Left, in order:** #1074 and #1073's `null-guard-generates`, not
    started.
- **E** (the engine side): two pull requests were left open, #1095
  (#984) and #1096 (#983, the first half, stacked on #1095). Neither
  could merge as it stood. **Both are rebuilt from `main` since.**
  #984 is ruling 107, by the design below, and #1095 was closed on
  2026-12-03 as superseded; what follows is the record of why. #1096's
  Go fix is rebuilt too, with rows tr0 on of `def-path.tsv`, so #1096
  is superseded as well.
  - **Both fail the happy path and conflict with `main`.**
    `ts/test/covcheck.test.ts` wants the ignore count at
    `ts/src/val/PrefVal.ts:412` to be 9, where the branch has 7. The
    conflicts are in `CHANGELOG.md` and `ts/src/val/MatchFuncVal.ts`.
  - **#1095 doesn't hold the definition's rule yet.** The definition
    requires every path in a `match` result not taken to name
    something in the schema's final tree. A sibling conjunct and the
    taken result count. The untaken result's own members and the data
    do not. The pull request checks only a path into the match's own
    place, against the two results. Of 48 probe documents, run through
    the definition and both engines at its head, 28 agree and 20 part:

    | Document (`x:` unless written) | Definition | #1095, TypeScript | #1095, Go |
    |---|---|---|---|
    | `match(1, 2, {a: .d}, {a: 1}) & {d: 2}`, either order | no error | `error` | `error` |
    | `match(1, 2, {a: $.x.d}, {a: 1}) & {d: 2}` | no error | `error` | `error` |
    | `match(1, 2, {a: .d.e}, {a: 1}) & {d: {e: 1}}` | no error | `error` | `error` |
    | `t: {d: 2}`, `x: match(1, 2, {a: .d}, {a: 1}) & $.t` | no error | `error` | `error` |
    | `match(1, 2, {a: .d}, {a: 1}) & {d?: 2}` | no error | `error` | `error` |
    | `match(1, 2, {a: .d}, {a: 1}) & {d: *1 \| 2}` | no error | `error` | `error` |
    | `match(1, 2, {a: .d}, 3, {b: .e}, {a: 1}) & {d: 1, e: 2}` | no error | `error` | `error` |
    | `match(1, 1, {a: 1}, {b: .d}) & {d: 2}` | no error | `error` | `error` |
    | `match(1, 2, {a: .d, d: 5}, {a: 1})` | `error` | no error | no error |
    | `match(1, 2, {a: $.zz}, {a: 1})`, and with `..zz` | `error` | no error | no error |
    | `x: {y: match(1, 2, {a: ..d}, {a: 1})}` | `error` | no error | no error |
    | `match(1, 2, {a: when(true, .d, 2), d: 1}, {a: 1})` | `error` | no error | no error |
    | `match(1, 2, .d, 1)` | `error` | no error | no error |
    | `y: 1`, `x: {a: match(1, 2, .b, 1)}` | `error` | no error | no error |
    | `match(1, 2, {a: when(true, .d, 2)}, 3)`, and with `{a: 1}` last | `error` | no error | `error` |
    | `match(1, 2, {a: nof(1, .d)}, 3)` | `error` | no error | `error` |
    | `match(1, 2, {a: when(true, .d, 2)}, {a: 1}) & {d: 1}` | no error | no error | `error` |

    So it refuses documents the definition accepts, accepts documents
    the definition refuses, and the two engines part on a `when` or a
    `nof` inside a result not taken.
  - **A design that would hold the rule.** Record the placed
    references of each result not taken while the run makes its
    selections, and check them once the passes are done, against the
    tree the schema alone ends with, as `ts/src/unify.ts` checks links
    with `findAt`. A trial unification must not record. It is a
    change to both engines' pass loops, not to `match` alone, and was
    not started.
  - **Left, in order:** #983's second half, and the older shapes its
    issue lists, where both engines part from the definition once the
    data meets such a meet; #1010, not started.
  - **Merged:** #1060, #1068, #1080, #1083, #1085, #1086, #1089 and
    #1091, for ruling 91 and #1018, #1032, #971, #963 to #965, #970,
    #1071 and #1078.
- **B** (P11, the engine side, since its container couldn't install
  Lean): nothing open. #1059 merged earlier, so `view`, `reaches` and
  `graph` read a default's edges (ruling 94). #1098 merged at the
  wrap-up and closed #1007. An absolute path below a relation's
  template's root now lands at the link's target, as ruling 50 has a
  relative path do, with sixteen rows in `refer.tsv` that the
  definition answers alike.
  - **Left, in order:** #991, a lone default's parent arm lifting a
    template that is a path met with a kind, which ruling 40 settles;
    #812, TypeScript reading a `must()` in a spread's template at each
    member, as Go and the definition do. #1061 is built (ruling 102).
  - **Learned:** deferring a path that is a relation's whole template,
    rather than one below its root, breaks `def-path.tsv` row j159 and
    `refer.tsv`'s `type-through-a-reference`, since that path reads its
    own target.
- **D** (the gaps the bulk check found): #1065 is fixed. #1076 (the
  bulk check, `ts/scripts/defcheck.cjs`), #1081, #1090 (closing #1069)
  and #1092 merged earlier.
  - **What was built.** `Decls.movesMade` in `spec/Aontu/Paths.lean`
    also counts the moves of the document read at its positions, so a
    `move` beside a template's `key()` is made and its source hidden.
    Rows gm0 to gm3 of `test/spec/def-gaps.tsv` are the issue's
    documents, and gr5 to gr8 the four marked roots.
  - **`gap-1075-gen-super`**, parked: `Val.super` keeps a `gen` rider.
    It builds, with its proofs fixed, but hasn't been regenerated. It
    isn't the fix for #1075's boolean row, which is #1097.
  - **#1064 is fixed too**, the rest of ruling 93. A path at a data
    position (`Fn.readsData`, a `filter`'s source, a `match`'s
    scrutinee) is read as a second name of its own (`dataName`, by
    `Val.dataRefs`), declared as the term at the path with its keys
    read where the path lands (`Decls.dataBody`, by `Val.keysIn` from
    the path's own steps). Rows dk0 on of `test/spec/def-path.tsv`,
    cases in `spec/Oracle/DataArgs.lean`.
  - **#1072 is two questions more.** Its first row was #1105's question
    from the other side, and ruling 106 answers it: with
    `d: pack($.n, {k: key()})` over `n: [a]`, `e: $.d.a.k` is `""` in
    all three now, the key of the place the path stands in. The issue
    was closed on 2026-11-30 by the wording of a commit title, with its
    other rows still open, so #1137 holds them. They have their cause
    read, and no fix yet.
    `Val.perMember` in `spec/Aontu/Paths.lean` takes a spread whose
    template is itself an absolute path, or a bare name, as one that
    doesn't read its member's place, since the path names the same
    place for every member. So `Decls.membersRead` leaves it out, no
    member reads the template where it stands, and a `key()` the
    target or the body holds is never placed. `t: {n: key()}` with
    `a: {&: $.t, b: {}}` is `incomplete`, and so is `%T = {n: key()}`
    with `&: %T`, where both engines answer `valid`. `&: $.t & any`
    reads as both engines do, since a meet that holds a path is read
    at each member. For a bare name the meet doesn't help,
    `&: %T & {m: 1}` is `incomplete` too, since the key is in the body
    and not in the template's own term. The same documents written
    `&: $.t & any` agree with both engines in every case tried: a
    type, a hidden member, two members, none, and members the data
    supplies. Widening `Val.perMember` itself was tried and moves
    rows both engines hold, so it was taken back. Read at each member,
    a bare name loses the relation kind its elements, since the kind
    spreads its own name: 37 rows of `test/spec/def-path.tsv` move,
    `v: relate()` over `{"v": [1]}` from `invalid` to `valid` among
    them. And a bare path from the top is no longer read where no
    member stands: rows sp162 to sp164 move, where `%T = {&: ..x}`
    with `a: %T` must stay an `error`, since a use of the name places
    the spread as a path to `x`, which names nothing. So the fix is
    narrower: read a bare path, or a bare name, at each member only
    where what the document writes at the path, or a body of the
    name, holds a key, and keep such a path among those that must
    name something, as `Val.bares` keeps a relative one. `Decls.tmplCopy`
    is a way in since ruling 106: it writes out in a template what a
    use copies, where the copy reads its own place, and could do the
    same where the target or the body holds a key.
  - **#1105, found on the way, is built** (ruling 106, below).
  - **Left, in order:** #1137;
    #1073's `atom-relation-member-is-a-link-target`. That last one:
    with `p: {}`, `r: relate() & {a: path($.p)}` and
    `q: relate() & path($.r.a)`, the checks pass but the staged form
    writes `nil`, so a link to a member of a relation meets a conflict
    in the link flow. Without `relate()` on `q`, or with it on `r.a`
    instead of `r`, it writes as both engines do.

**The coverage gate.** The daily run's gate had failed since
2026-11-22, with TypeScript short by 17 items and Go by 8 blocks
(#939). #1104 closes each with a shared row, a twin unit test or the
removal of code no source reaches, and one Go block carries a marker.
Two rename tests that failed on Windows are fixed there too: an open
file was looked up by the exact spelling of its path. A pass of the
TypeScript suite under coverage takes about 25 of the job's 30
minutes on the hosted runner, so a retry still runs out of time, and
the limit is in `.github/workflows/daily.yml`, which needs the
`workflow` scope to change.

Beside these, #1093, from the lang refinement work, merged on
2026-11-27. It adds `at` and a third argument to `pack` in both engines,
and the definition of both is owed: they are gaps here now.

## What the maintainer ruled on 2026-11-30

Every question that waited was ruled on 2026-11-30, and each is in the
plan's §7 as rulings 97 to 107. Each is built as far as its row
says, ruling 97 last, once the three choices of 2026-12-03 below were
made. Two went otherwise than recommended, #997 and rule 052.

| Question | Ruled | Who moves |
|---|---|---|
| #997, a bare `open()` met with `close()` | they cannot unify: `open() & close(..)` in one meet is an error, in a call's argument or outside it; `open()` still lifts a seal that reaches it through a path, a copy or a name | both engines and the definition: built, with rows sx0 on of `def-alias.tsv` and sxp0 on of `def-path.tsv`; the 24 generated rows that wrote such a meet moved with it. Left: a seal that reaches the `open()` through `pref` or `super`, #1156, and a copy of a place that separate statements give both directives, #1157 |
| #998, a bare `close()` and the value its place ends up with | it seals that value, whichever call made it | the definition: built for a path's copy and for `copy`, `super` and `pref`, with rows sv0 on of `def-path.tsv`; what is left, in the engines and the definition, is #1128 |
| #1026, a preference under `+` | `&` distributes over `\|`: `(*1 \| string) & integer` is left with its one preferred arm, which `+` reads as its value, and a written `*1 \| integer` is a choice, so `+` waits | the definition, on both forms: built, with rows po0 on of `def-path.tsv` |
| rule 052, how two `meta()` records merge | the definition states it | the definition: built, as `Record.union`, with rows rd0 on of `def-gen.tsv`, the first generated `canon` rows |
| #1058, a `match` pattern written as a path | it reads its target where the target stands | TypeScript and the definition: built, with rows pp0 on of `def-path.tsv` |
| #1061, `view`, `reaches` and `graph` where no arm is preferred | they read every arm | both engines: built, one walk for every verb, with the rows of `graph.tsv`, `view.tsv`, `reach.tsv` and `relation.tsv` that hold it; #1132 and #1133 are two older differences found on the way |
| #1070, a list literal as a `match` or `filter` pattern | sealed to its own length | the definition: built, as the reader's convention, with rows pl0 on of `def-path.tsv` |
| #1073, a call or an operation over a relative path at the top of a copied place | read where the place stands | the definition and both engines: built, with rows tp0 and tq0 on of `def-path.tsv`; a path waits for a call still to be made at the top of its target, so the order the document is written in no longer tells |
| #1103, `close()` and a spread's template | it seals the template | both engines: built, for a template written as a map or a list, with rows ct0 on of `def-path.tsv`; ruling 119 seals one that arrives by a name or a path too |
| #1105, a path to a `key()` in a generator's template or to a key a generator made | where the copy stands (ruling 26) | both engines for the key, the definition for a relative path in a copied map: built, with rows ti0 and tk0 on of `def-path.tsv`; a template writes out what a use in it copies, so each instance reads the copy where it stands; four families are left, in #1137, and #1138 and #1141 are the engines' own |
| #1095 and #984, a path in a `match` result not taken | the definition's rule is the contract | both engines: built, by the design under track E above, with rows up0, uq0 and ur0 on of `def-path.tsv`; a `match` records the paths of the results it doesn't take and they are checked once the passes are done, and `when` and `nof` report a path below their own place, where an argument supplies nothing; #1142, #1143 and #1146 to #1149 hold what still differs |

Four questions were settled by existing decisions, without a ruling.
The maintainer can overturn any of them:

- **#983** and **#984**: the engines move to the definition. Go holds
  the arm where defaults of two ranks both stand. A path that names
  nothing is an error across ranks, under `when` and `nof`, and in a
  `match` result not taken, relative or absolute (decision 17, rulings
  53, 61 and 96). Across ranks, the stray path a lone default's own
  value holds is the schema's error, as at one rank, while an arm the
  schema writes as a disjunction still just fails (#982); the comment
  on #983 says so. Go's arm is built since, with rows tr0 on of
  `def-path.tsv`.
- **#1088**: the definition moves to the engines' `valid`. A generator
  in a spread's template reads the member's sibling as the data writes
  it (decisions 26 and 37).
- **A marked scalar root** writes `null`. The definition already did,
  and #1091 brought both engines to it.

One call went the other way. #1075's `gen-boolean-default-overridden`
row looked like a gap in the definition, but it is a leak in both
engines. They write the annotation of a preferred arm the data overrides
onto the arm that survives, so the definition stays, and the row's
expected value changed with the fix, #1097.

## What the maintainer ruled on 2026-12-01

Building rulings 99 and 103 raised three questions. Each was ruled on
2026-12-01 as its issue recommended, and each is in the plan's §7 as
rulings 113 to 115. All three are built.

| Question | Ruled | Who moves |
|---|---|---|
| #1108, several defaults of one value under a call: `*1 & *1`, `*1 & (1 \| string)`, `*1 \| **1` | by value: where every arm holds one value, a call reads that value, whatever the ranks and whoever wrote the arms | the definition on those; the definition and both engines on `*1 \| 1`, `*1 \| *1` and `(*1 \| integer) & 1`, which compute: built, with rows ov0 on of `def-path.tsv` |
| #1112, a list that reaches an arm, a pattern or a condition by a name, a path, `open()` or `copy()` | its own length, however it got there, as ruling 89 reads a default | the definition for an arm and a `match` pattern, with a rule of its own; both engines for `filter`: built, with rows ol0 and om0 on of `def-path.tsv` |
| #1107, a preferred arm that a meet or a dead arm leaves alone: `(*1 \| string) & integer` takes `2` in both engines, which one side of the meet refuses | the engines move: the arm stands with no parent type, as #1080 made `*1 \| *1` | both engines: built, with rows aa0 on of `def-path.tsv` |

## What the maintainer ruled on 2026-12-03

Building the rulings above left seven questions, and ruling 97 needed
three choices before it could be built. Each was ruled on 2026-12-03
as recommended, and each is in the plan's §7: ruling 97's choices
under 97, and the rest as rulings 119 to 125. All of them are built.

| Question | Ruled | Who moves |
|---|---|---|
| #997, ruling 97 in an arm of a choice: `v: (open() & close({x: 1})) \| string` | a conflict where it stands, as `1 & 2` is, so the arm drops out; the code is `seal_clash`, class `conflict` | both engines and the definition: built |
| #997, what a direct meet is | only the operands of one written `&` chain, parentheses included; two maps' members at one key, and a template's `open()` over a member's `close()`, stay valid | both engines and the definition: built, the definition as the reader's rule, `Val.readSeals` in `spec/Aontu/Clash.lean` |
| #1124, a spread's template that arrives by a name or a path under `close()` | sealed however it arrives, as a member is; `open(%T)` keeps one open | both engines and the definition: built, the definition as the rider `sealed`, which `Rider.reads` meets with `Val.arrived`, with rows sw0 on of `def-path.tsv`; the hash form writes the seal, `subsume` compares it, and the JSON Schema export writes it or reports it lost; #1169 is the definition's gap for a key-reading template in a name's body |
| #1118, `upper` over a default a meet folds away | by value, ruling 113 carried to the calls on text | both engines and the definition: built, every argument of every call on text read through `Val.text?` and `Val.operand`, with rows tv0 on of `def-path.tsv`; rows po138 to po140 and ov114 to ov116 moved, and po135 to po137, a written choice, stay |
| #1128, its third item: a generator beside a bare `close()` | it seals what the generator makes | both engines and the definition: built, the definition by leaving the directives on a term that still holds a call to make (`Val.makesHere` in `spec/Aontu/Alias.lean`) and reading them again once the calls are made, each engine by holding the seal until its place has a map or a list, with rows sb0 and se0 on of `def-path.tsv` and the `vet-directive` rows of `vet.tsv`; a `match` beside the directive, #1128's second item, came with it in both engines; a generator beneath the sealed place is ruling 128 below, and #1183, #1184 and #1185 are three older differences found on the way |
| #1134, a field of a node inside a disjunction, in `view` | what generation writes: a default's value, or the value every arm holds | both engines, for every option that names a field: built, as one reading over the arms the graph walk picks (`fieldAt` in `ts/src/view.ts`, `viewFieldAt` in `go/view.go`), with the rows from `graph-label-in-a-default` on of `view.tsv`; an anchor (`--at`, `--steps`) inside a disjunction still names nothing, which #1191 asks about |
| #1147, a generator's template in a `match` result not taken | a template nothing instantiates is left unread | the definition: built, as `Decls.taken`, which finds the result each selection takes, and `Val.untaken`, which reads every other result as one that makes no member, with rows us0 and ut0 on of `def-path.tsv`; a selection that itself stands in a template waits on #1194 |
| #1142, a path into a place whose `match` the schema leaves to the data | the place holds what its siblings and the match's results supply; a path nothing supplies whatever the data is stays the schema's `error` | the definition for the first, both engines for the second: built, the definition as `Decls.waitAt`, which reads a path that names nothing, into a place that holds a selection the schema leaves to the data, as what the place supplies, and both engines as `heldToMatch`, which holds such a path, and each strict path in such a `match`, to what the place supplies once the passes end; a `match` that reads its own place stays the data's in both engines, with rows uu0, uv0, ux0 and uy0 on of `def-path.tsv`; #1202 to #1207 hold what the probes found that is older |
| #1143, a disjunction inside a `match` result | read as a member's: an arm whose path names nothing drops out | the definition: built, as `Val.orNodes`, which lists the choices in each result of a selection with the member's, and `Val.chooseAt`, which reads each arm with the selection kept, so an arm in a result not taken reads the tree where the selection stands; a lone preference in a result isn't listed, so its path still has to name something; with rows uz0 on of `def-path.tsv`; #1212 and #1213 hold what the probes found that is older |

## What the maintainer ruled on 2026-12-04

Building rulings 119 to 121 left five questions, ruled on 2026-12-04
and in the plan's §7 as rulings 128 to 130, 133 and 134. The second
went otherwise than recommended. All five are built.

| Question | Ruled | Who moves |
|---|---|---|
| #1182, a generator beneath a place a bare `close()` seals: `a: close() & {m: each([1], {x: 1})}` | it seals them: a bare `close()` seals its place at every depth, whatever made the value there | both engines and the definition: built, each engine by giving a member still to be made a seal of its own, which waits for its value and seals it as a member written out is sealed, and the definition by reading the directive again wherever the seal so far stops at a call beneath the place (`closeWaits` in `spec/Aontu/Alias.lean`), with rows sk0 on of `def-path.tsv`; a `match` and a path beneath the place, #1128's first item, moved in both engines; a `copy` of a path to a value held open beneath the place, sealed in both engines and open in the definition, joins #1128's fifth item |
| #1164, two templates at one bag that share no value: `a: [&: integer] & [&: string]` | the schema is an error wherever it stands, as both engines read it | the definition: built, as `meetSpread` in `spec/Aontu/Meet.lean`, which marks a conflict the meet of two templates finds with the rider `failed`, read as the schema's error by `Val.metClash` in `Val.illFormed`, and `keepsTmpl`, which leaves as written two templates neither engine meets, two written alike but for the order of a map's members and a meet's terms (`Val.sameCanon`) and one beside the `any` of a bare `close()`, with rows tm0 on of `def-path.tsv`; #1218 to #1220 hold what the probes found that is older |
| #1171, the JSON Schema export of a path to a key the data can give | the export reports a loss | both engines: built, as the rider `through`, which holds the targets of the paths a value was read through, and `loseRead` in each exporter, which reports a `reference` loss at each place that reads such a target, unless the target holds a constant or the export is anchored with `at`, with rows from `js-path-to-a-key-the-data-gives-is-lossy` on of `jsonschema.tsv`; a hidden key, a `type()` key, and the key a path inside a name reads at each use of the name are such keys, though #1171 said otherwise of the first, and an element that holds a constant crosses exactly; #1225 holds an empty `--at`, which `vet` reads as an anchor at the root in TypeScript and as none in Go |
| #1173, the arguments rulings 113 and 120 don't name: a bound, `sort`'s key and direction, a `pack` key, a component's file name and `len` | by value: each reads a term whose arms all hold one value as that value, a lone default among them | both engines and the definition: built, each engine through the reading `+` gives an operand (`operandOf`, `unpref`) for every argument a call computes with or checks against, the schemas of `must`, `nof`, `when`, `contains`, and `rest` left as written, and the definition through `Val.operand` and `Val.text?` where it reads a bound, `sort`'s and `pick`'s projector, `sort`'s direction, a key of `at`, `inverse`'s name, a `pack` key, and a component's spec and children, a text spec held as the string it reads (`Val.textProp`), a size and a count read by value (`Decls.byValue`) and refused where they still hold a choice (`Decls.choiceArg`), with rows av0 on of `def-path.tsv` and 37 new hand-written rows in twelve files; both engines read `range`'s count so too, as the definition did already, which closes #1119 |
| #1185, a generator whose source is a member of its own place: `a: {t: {k: {}}} & pack($.a.t, {x: 1})` | the schema's error, as a source that is the whole place is | both engines, which report `path_cycle`: built, in the alias-cycle rule each runs before evaluation (`sources` and `beneathFrom` in `ts/src/cycle.ts`, `cycleSources` and `cycleGraph.beneathFrom` in `go/cycle.go`), which follows each reference in a generator's source through the names it reaches and refuses one that lands beneath the generator's place, reading a `match` there by its subject alone, with rows gb0 on of `def-path.tsv`, which the definition already gave, and the rows from `path-cycle-a-source-beneath-its-generator` on of `budget.tsv`; a generator in one arm of a choice is #1228, a `match` the checks read otherwise than the definition is #1232, and a named `emit` table whose generator reads the node is #1233 |

## What the maintainer ruled on 2026-12-10

Building rulings 122 to 134 left thirteen questions. Each was ruled on
2026-12-10 as recommended, and each is in the plan's §7 as rulings 139
to 151. Rulings 139, 140, 142, 144 and 146 to 151 are built, ruling
146's list clause with 148; ruling 145 moves nothing, and rows hold it;
the other two wait.

| Question | Ruled | Who moves |
|---|---|---|
| #1228, a generator beneath its own place in one arm of a choice: `a: {t: {k: {}}} & (pack($.a.t, {x: 1}) \| {z: 1})` | the document is refused, as a cycle in any arm is | the definition, and both engines, which missed such an arm below the top (#1255): built, as `Decls.cyclic` in the definition and the search place by place in `ts/src/cycle.ts` and `go/cycle.go`, with the rows from `ac0` on of `def-path.tsv` |
| #1229, a `match` or an `apply` over its own whole place: `a: {t: 1} & match($.a, {t: 1}, {y: 2})` | a cycle, as `pack` over its whole place is | the definition, and both engines where the path is relative: built, with the rows from `oc0` on of `def-path.tsv` |
| #1230, a generator's source that holds a member reading beneath its place: `a: {t: {y: 1}} & pack({k: $.a.t}, {x: 1})` | a cycle, as ruling 134 has a source beneath the place | the definition and both engines |
| #1207, a path cycle that one result of a `match` the data decides closes | the schema's error, whatever the data | both engines: built, as `resultCycle`, which searches the settled tree for a path cycle as the static check does, with each `match` that still waits standing for its results, placed where it stands, with the rows from `wc0` on of `def-path.tsv` |
| #1232, how the cycle checks read a `match` the schema settles | by the result it takes; a `keyed` in a generator's source stays as both engines read it | both engines |
| #1233, a generator in a named `emit` table whose source reads the node | valid, as the same table written inline is | the definition, and both engines for a path into the node: built, as `Decls.tabled` in the definition, which reads a table's name apart from the other names, and in both engines as a cycle search that leaves the table's own place alone, with the rows from `tt0` on of `def-path.tsv`; building it found #1334, a table written as a meet, a seal, or a copy |
| #1205, a path below a spread's template at the place of a `match` the data decides | as it is: `incomplete`, and `invalid` once the data takes a result | none: kept, with rows `ux129` to `ux134` of `def-path.tsv` for the two shapes no row held |
| #1195, a spread that is a bare path or a name, in a `match` result not taken | held to ruling 107; a list's bare spread read as a map's; an undeclared name refused wherever it's written | both engines: built, the list's bare spread with ruling 148, and the rest as `strictRefs` walking such a spread, `spreadWaits` reading one that waits again once the tree settles, `vet` refusing an undeclared name in the schema, and the static cycle check meeting such a spread with each member, with the rows from `bs0` and `bt0` on of `def-path.tsv`; a relative spread an `emit`'s body writes is the node's, which `markUnbound` marks, as `Val.nodePaths` has it; building it found #1251, where both engines read such a spread that names the piece's own member |
| #1204, `+` over two maps: `x: {a: 1} + {d: 2}` | no sum, and a path into it is the schema's error | both engines, for the path: built, as `namesNothing` reading a step into a `+` still to be made as naming nothing, whatever its operands, as the definition's `Val.atW` does, with the rows from `ps0` and `pt0` on of `def-path.tsv`; building it found #1248, a `match` that overflows the TypeScript stack |
| #1220, a relative path as a list's template: `a: [&: .x]` | the schema's error, as a map's is | both engines: built, as `ListVal` looking a template that is a path up where it's written, as `MapVal` does, with the rows from `sp165` on of `def-path.tsv` |
| #1197, a hidden member holding a call still to be made | valid: it's left out, as a kind is | both engines: built, as `pendingMarkWrapper` leaving out of the output a member whose `type()` or `hide()` still waits on its argument, with the rows from `pm0` on of `def-path.tsv`; building it found #1245, where both engines leave a copy of such a member waiting after its meet settles the call, and #1246, a relative path inside a list's marked element, which needs a ruling |
| #1225, `vet --at ''` | no anchor, as Go has it | TypeScript: built, as `vet` reading an empty `at` as none, with the rows from `vet-at-empty-is-no-anchor` on of `vet.tsv` |
| #1191, an anchor inside a disjunction, in `view` | the anchor reaches through a choice; `view doc` and `view treemap` keep a choice as one leaf | both engines: built, as `viewAnchor`, with the rows from `doc-at-through-a-default` on of `view.tsv` |

## How the work is done here

[`AGENTS.md`](../AGENTS.md), [`DEV-PROCESS.md`](../DEV-PROCESS.md),
[the testing page](../docs/contributing/testing.md) and
[`spec/README.md`](../spec/README.md#build-and-run) hold the rules. What
they do not say, learned on this work:

- **Building.** `lake build` in `spec/`, with `$HOME/.elan/bin` on the
  path. Where elan can't be installed, fetch the release
  `.github/workflows/spec.yml` names, check it against the hash there,
  and put its `bin` on the path. A change to `Syntax`, `Meet` or `Verdict` rebuilds almost
  everything, about 30 minutes. The heaviest chain of the oracle
  peaks near 12 GB, so run one build at a time.
- **Regenerating.** Run the oracle once for each of the fifteen files it
  writes (`make spec` on `main`), and require every file a change
  doesn't mean to touch to come out byte for byte. A row a change does
  mean to move is checked in both engines before it is committed:
  `go test -run 'TestSpec/def-path' -count=1 .` in `go/`, and
  `AONTU_SPEC_SHARES=1 node --test --test-name-pattern='def-path.tsv'
  dist-test/spec.test.js` in `ts/`. A case whose value holds a `match`
  or a `filter` is no `CheckableA` value, so a `by decide` theorem over
  a list that holds one is false and stops the build. Such cases go in
  a list of their own, printed under the same prefix, as
  `sealedMadeSelectCases` in `spec/Oracle/SealedMade.lean` does.
- **Probing the definition.** `ts/scripts/defterm.cjs` turns aontu text
  into the definition's terms. Print them into a Lean file that imports
  `Aontu` and `Oracle.Print`, evaluate `vetG` (with `{}`,
  `{ fill := false }` and `{ lax := true }`) or `outputW`, and run it
  with `lake env lean`. A probe like this answers in seconds, where the
  oracle takes minutes. `ts/scripts/defcheck.cjs` runs the same
  comparison over every hand-written row.
- **Three answers, never one.** An expected value is what both engines
  and the definition agree on. Where they part, the question is which
  moves. TypeScript is canonical between the engines. An existing
  decision settles most questions. One that changes a decision, or
  picks between two readings no decision covers, goes to the
  maintainer with a recommendation.
- **The documentation quotes the code.** `docs/tutorial-definition.md`
  quotes the definition under `<!-- test: quote FILE -->`, and the
  documentation tests require each quote to be a verbatim run of the
  file, so a change to a quoted function updates the quote. The prose
  gate's count must come out "as recorded".
- **Merging.** Merge `main` into a branch, never rebase. When `main`
  brings a change to `spec/` or `test/spec/def-*`, rebuild and
  regenerate again before merging.
