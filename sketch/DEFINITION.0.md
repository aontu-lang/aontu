# The formal definition — design note

Status: P0 LANDED 2026-10-16 (ADR-069); P1 LANDED 2026-11-21: the data model,
the integer leaf, `string` and `string & empty()`, scalar literals, and
`min`, `max`, and `mulof` landed 2026-10-17, the other three
numeric leaves 2026-10-18, with the prototype
folded into the one definition §3 lays out, made semantic only on
2026-10-18 (§3), and the bounds `above`, `below`, `neq`, `len`, and
`unique`, with `min` and `max` on strings, 2026-10-18, as the second
generated fragment, `test/spec/def-bounds.tsv`, on which both ports
agree with the definition on every row, and `re` and `format` the same
day as the opaque predicates of a `Host` the definition names and never
defines; the read modes wait on the verdicts (P5), and how each reads
a number the data writes, with the exactness budget as part of the big
decimal's type, landed 2026-11-21 (decisions 70 and 71). P2 PARTIAL: `|`
with each arm's rank, `*` alone as `x | super(x)` with `super` a
function on terms, the positional reading as the reader's, and sealed
lists landed 2026-10-18, probed against both ports first and run as the
third generated fragment, `test/spec/def-choice.tsv`, on which both
agree with the definition on every row, and the meet computed as
`meet` in `spec/Aontu/Meet.lean` on 2026-10-19, beside `admits_meet`,
which holds it to what both sides admit, and `Output` on 2026-10-19:
`Gen` in `spec/Aontu/Output.lean`, with `output_admits` (ADR-007) and
`output_unique`, run as the fourth generated fragment,
`test/spec/def-gen.tsv`, on which both ports agree with the definition
on every row; ADR-045, 046 and 053 moved as theorems the same day,
and `open()` was built 2026-11-11 and 2026-11-12 (decision 44), so what
P2 still waits on is the ports, the ledger's rows for seals and marks
and for copies. P5
PARTIAL: the verdicts landed 2026-10-19, `Vet` in
`spec/Aontu/Verdict.lean` with the fill and `--partial` as the mode's
two switches, held to `Instance` and `Output` by three theorems and
run as the fifth generated fragment, `test/spec/def-verdict.tsv`, on
which both ports agree with the definition on every row; the
subsumption table and the profile contracts remain. P3 LANDED
2026-10-19: the graph of names landed that day, `Decls`, `Recursive` and `Guarded`,
the alias-cycle rule, in `spec/Aontu/Names.lean`, with the closure
`close` admitted by `recursiveB_iff` and `guardedB_iff`; and the same
day a document's reading under its declarations, `expand` and `meetD`
in `spec/Aontu/Alias.lean`, a reference to a recursive name a residual
that expands against concrete structure alone, with `vet` an `error`
for a name declared nowhere or an unguarded cycle, run as the sixth
generated fragment, `test/spec/def-alias.tsv`, on which both ports
agree with the definition on every row, `%U = %U` and `%T = %T | 1`
since 2026-11-20, when both came to refuse them before evaluation under
decisions 1 and 2 of §7; the same day
the checker gained a hook for names, `checkWith` in
`spec/Aontu/Check.lean` and `checkR` in `spec/Aontu/Alias.lean`, which
unfolds a residual against the data with a stack the alias-cycle rule
bounds, so recursive names have rows, 210 in the fragment; and the
same day a path read by declaration, `spec/Aontu/Paths.lean`, each
path a name declared as the term at it in the root, run as the seventh
fragment, `test/spec/def-path.tsv`, 180 rows, on which both ports agree
with the definition on every row but the cycles through paths of
decision 7 of §7, which the ledger carries. The measure decision 2 of §7
asks of P3 is taken: the alias-cycle rule refuses no bundled model and
no use case, and in the suite three documents, `%a = %a` and
`%a = %b, %b = %a` in `test/spec/alias.tsv`, which the ports refuse
already as `recursion_unexpanded` and `path_cycle`, and `%A = %A | 1`
in `test/spec/recursion.tsv`, a `subsume` row the ports answer. P4
LANDED 2026-10-19: refusal beside admission as the two answers of one
relation, `Judge`, with the checker's `false` proved refusal, landed 2026-10-19
(§3), and `nof` and `must` inside values the same day, as the eighth
generated fragment, `test/spec/def-trial.tsv`, refusal at generation,
decision 8 of §7, `when`, `contains` and `rest` inside values, and
`match` and `filter` as selections, the same day, which lands P4. P5
partial the same day, with the profiles' contracts, the order decided
and its rows, and the tables for the containers and the constraints,
and decisions 9, 11 and 12 of §7 built 2026-10-20, and 10 on
2026-10-21;
P6 LANDED 2026-10-21, with the check of the importer's forms against
the definition and the three decisions it raised, ruled 2026-10-20 and
built: the riders (14) and the words `map` and `list` (15) the same
day, and the key at a position (13) on 2026-10-21; P7
partial the same day, with
thirteen ADRs read as moved and the reference citing the rules. The
definition is under `spec/`, its rows under `test/spec/`, and both
ports' runners hold the engines to them. P8 to P12, the rest of the
language, drafted 2026-10-20: PARTIAL, each begun on 2026-10-21 or
2026-10-22 as §6 records.
Date: 2026-10-16
Prompted by: the G12 walkthrough of 2026-10-15. The owner ruled that
an ADR records a software architecture decision and not a language
one, and asked how the language is defined without natural language.
The same day a 270-line Lean sketch of a fragment of the language was
run against both ports: 9,558 of 9,600 enumerated cases agreed, and the
42 that did not were one defect (#319), one open language decision
(`string & empty()` under the meet), and one question the definition
has to answer (what a contradictory schema is).

## 1. What the definition is

The definition is a set of **relations**, written in Lean 4, that say
what the right answer is without saying how to compute it. Three
relations carry the language, and every verb's verdict is defined from
them:

| Relation | The question it answers | The verb that asks it |
|---|---|---|
| `Admits env root v j` | is the data `j`, inside the instance `root`, an instance of the value `v`; the answer `true` of `Judge env root b v j`, the trial of `v` on `j`, whose answer `false` is `Refuses` | `vet` |
| `Output env root v j` | is `j` the one output `v` singles out, inside the output `root` | evaluation, `gen` |
| `Le env (ra, a) (rb, b)` | is every instance of `a` under its root `ra` an instance of `b` under its root `rb` | `subsume` under the `values` profile, `breaking` |

A root rides every relation because a path reference reads the whole
document: evaluation keeps one (`ctx.root`), and `subsume` unfolds
each side against its own (`groot` and `sroot` in `ts/src/subsume.ts`),
anchored by `--at` or not. Since 2026-10-19 no rule of `Admits` reads
it: a path reads by declaration, as a name declared from the root
(decision 6 of §7), so `subsume` is each side's declarations from its
own root, and the parameter waits on P5 to be used or dropped.
`subsume`'s other profiles ask more than
`Le`: the default profile also holds the effective default, which is
`Output`'s question (`pref-default-changed` in `test/spec/subsume.tsv`
refuses `*2|number` against `*1|number`, which admit the same numbers),
and the `gen` profile the marks as well. Each profile gets a contract
of its own, built from these relations; `Le` alone is the `values`
profile's.

Each relation is a `Prop`: a statement that is true or false and is established
by proof, never by running anything. Lean refuses to execute one
(`decide (Admits …)` fails to synthesise `Decidable`), which is the line
between a definition and a fourth implementation. Executable code is
admitted into the definition only beside a theorem that it agrees with
the relation it computes, as
`check_iff : check v j = b ↔ Judge env root b v j` does for every
value that reads no reference, its `true` admission and its `false`
refusal. Without that theorem a Lean program is a third port
with no more authority than the other two.

**Authority.** The definition is normative: the TypeScript and Go
engines are implementations of it, and a shared spec row's expected
value must agree with it wherever the definition covers the row. That
is an architecture decision and is recorded as an ADR (§5). ADR-001's
rule that parity is proved by the shared spec stands; the definition
adds what the spec cannot say, which is what the expected value in a
row *should* be.

**What stays out.** Budgets and the trust contract's event counts,
which finding a refusal reports and at which sites, messages and hints,
performance, the CLI, the language server, the MCP server, packages,
the transparency log, rendering, and `fmt`. These are architecture or
implementation, and ADRs and the shared spec keep governing them.
`canon` and the hash form are syntactic normal forms, and the
definition owes each one obligation. The hash form's is the strong
one, since the pin is documented to move on any semantic change, a
flipped default or a changed mark included: two values with one hash
form admit the same instances, single out the same outputs and carry
the same marks. Canon drops the `close()`, `type()` and `hide()` marks
the hash form keeps, so canon-equal values agree on everything but
what those marks decide, and the definition says exactly what that is.

## 2. The decisions it rests on

Each was ruled on 2026-10-15 and is recorded in the walkthrough log;
the definition encodes them rather than restating them in prose.

1. ADRs record architecture. A language decision is a change to the
   definition, and its record is the Lean diff with the theorems it
   adds or gives up.
2. JSON Schema is not a concept of the language, and the definition
   does not mention it. What the language owes JSON Schema is power:
   what the importer writes for each keyword it carries is an aontu
   value, which the definition defines on its own terms, as
   `number & mulof(1)` holds every whole number and
   `string & empty()` every string. The importer is a tool outside the
   definition, held to the JSON Schema suite. Ruled 2026-10-17,
   replacing the ruling of 2026-10-15 that put the import's two modes
   into the definition as two functions with two contracts; that the
   import writes the natural spelling by default (`type: integer` is
   `integer`) and `--faithful` the exact one stays a ruling about the
   tool.
3. The meet is a greatest lower bound. `string & empty()` is a kind of
   its own, and `string` met with it is `string`; the ports change, the
   definition does not. **Built in both ports 2026-11-25** (#343): each
   parser reads a `string` and an `empty()` that one written
   conjunction holds, no parenthesis between them, as the kind, and a
   plain `string` stands against it in every meet, as a kind, in a
   string value and in a string residual. An `empty()` standing apart
   is every string and lifts nothing: in another statement, outside a
   parenthesised group, behind a name or a path. The ten rows under
   this decision leave the ledger, whose bound falls to 39.
4. A schema that admits nothing because its own terms contradict
   (`integer & string`) is an **error**, not an empty value. The
   definition therefore carries a notion of an ill-formed value beside
   `Admits`, and the verdict classes are defined over both.
5. The loop stays a prototype until the fragment covers more of the
   language. This note is the plan for that growth.

## 3. The shape of the definition

A Lake project under `spec/`. Not beside `ts/` and `go/` as a third
implementation, which it is not, and not under `test/spec/`, which
holds the rows it feeds. The toolchain is pinned by a `lean-toolchain`
file. Core Lean only to begin with: the prototype needs no library,
and every library is a network dependency the build would then carry.
One module per layer:

| Module | Holds |
|---|---|
| `Aontu/Data.lean` | the data model, aontu's own values and scalars first: numbers in the four leaves, each held as what it is (an integer and a big integer as an `Int`, a float as its binary64 fields, a big decimal as a coefficient and a scale with no trailing zero), strings, maps, and lists |
| `Aontu/Syntax.lean` | the abstract value forms, one constructor per construct; the concrete grammar stays where it is, and a parser is an implementation |
| `Aontu/Admits.lean` | `Judge`, the trial of a value on a datum with its answer, admission and refusal as one relation with a rule per form and per answer; `judge_unique`, that no value gives both; and `Instance`, admission of a whole document |
| `Aontu/Output.lean` | from P2: `Gen` and `Output` under a document root, what evaluation singles out, and that it is unique |
| `Aontu/Order.lean` | `Le` with one root per side, and the meet as a greatest lower bound |
| `Aontu/Subsume.lean` | from P5: the reference's table of rules as theorems of `Le`, and `leDecF`, which decides the order where those rows do and which a `match` reads to take an arm before the data comes (ruling 87) |
| `Aontu/Profiles.lean` | from P5: one contract per `subsume` profile, `values` against `Le`, `defaults` also against `Output` at every position for the effective default, `gen` also against the marks, as a predicate until they are terms; and the order on documents |
| `Aontu/Trial.lean` | the trial schemas as theorems: ADR-055, ADR-049's `not`, ADR-050, ADR-051 and ADR-058 landed (P4) |
| `Aontu/Verdict.lean` | from P5: ill-formed values, and `valid`, `invalid`, `incomplete` and `error` defined over `Admits` and `Output`, with the `vet` modes as parameters |
| `Aontu/Check.lean` | the verified checker, each function beside its `_iff` theorem |
| `Aontu/Tour.lean` | the examples of [the tutorial](../docs/tutorial-definition.md), each proved |
| `Oracle.lean` | the executable that enumerates values and instances and prints each case with the definition's verdict |
| `Oracle/Print.lean` | the oracle's printer from abstract syntax and data to aontu and JSON text, the one trusted bridge to the ports, and no part of the definition |

Every module but `Output` and `Verdict` is under `spec/`, and they
are one definition: one model of the data, one syntax of values, and one
admission relation, which every other module reads. The prototype of
2026-10-15 came as three files that each declared their own values and
their own admission, with integer ranges, literals, and aliases that
disagreed. On 2026-10-17 it was folded into this layout, each rule
probed against both CLIs first. What the probes refuted was corrected:
`integer` is the leaf the number model states, not `|n| ≤ 2^53`; a
literal is a scalar; an undeclared alias admits nothing. What the
language reads otherwise than the prototype's rules said was left for
its phase: `|` and `*`, which P2 must read by position, and with them
`Output`. The prototype's rule for `%U = %U` was dropped too: §7 rules
it ill-formed, and the definition has no ill-formed values until P5.
Everything compiles with no `sorry`, on Lean 4.24.1 since ADR-077; no named theorem
rests on an axiom beyond `propext` and `Quot.sound`, and none on
`Classical.choice`.

On 2026-10-18 the owner directed that the definition hold semantics
only, since it had mixed reading into meaning. A number had carried
whether its text had a point, which no rule read and only the printer
needed, and the printer sat among the definition's modules. The point
went, so a number is its value in lowest terms, and the printer moved
under the oracle. How a text becomes a value is outside the
definition: the grammar and each port's reader. The rows test that
both ports read the oracle's text as the value it prints; no theorem
claims it. The vet modes stay parameters, as decision 5 of §7 rules,
since they change what `valid` means: the data model is the exact
mode's, a number its value, and the default mode waits on the other
leaves (P1). The same day the owner named the number, held as a
decimal coefficient, scale and point, as parsing, and asked for the
scalars first. A number became a rational,
`num / den` in lowest terms, and the modules and the tutorial now take
the integers first, then the numbers, the strings, and the booleans.
No row moved. Later that day the owner asked for the numbers as they
are, ints, floats, and bigs, and asked why a language with no JSON type
had one in Lean. A number is now one of the four leaves, an integer
and a big integer each an `Int`, a float its binary64 fields, and a big
decimal a coefficient and a scale, and the data is aontu's: maps,
lists, and scalars. Lean's own `Float` was not used, as its operations
are opaque to the kernel: `decide` can't compare two of them, and
`native_decide` brings `Lean.ofReduceBool` and `Classical.choice`. Again
no row moved. The owner then asked why vetting the language's own
examples took special flags, and it takes none. The rows had carried
`--no-fill` and `--exact-numbers` since P0, which stated the strict
mode while the data held only integers, on which the flags change
nothing; the fractions and the big integer added later were written
without their leaf and relied on `--exact-numbers` to read them, and
the tutorial copied the flags. The data is now aontu's, whose literals
name their leaf, so the oracle writes `0d1.5` where it wrote `1.5`,
and no term of the fragment holds a literal or a default for the
schema to supply. The rows and the tutorial run plain `vet`: every
row's text changed, and no verdict did. Decision 5 of §7 stands, and
P1 states the modes. The owner then asked why an integer and a big
integer were each a Lean `Int`, and for Lean types named as aontu names
them. The integer leaf's range had been a clause of `Data.WellFormed`,
carried over from the single number type, so a Lean term could hold an
integer the language has not. Each leaf now has its own type,
`Integer`, `Float`, `BigInteger`, and `BigDecimal`, each holding exactly
its leaf's numbers, `Integer` with the proof of its range; `ℤ` and `ℕ`
name Lean's `Int` and `Nat`, so that neither reads as an aontu type. No
row moved.

## 4. How a language decision is made, and recorded

```
a decision  ->  1. change the rules in lean/
                2. lake build: every proof re-checks     a law the decision breaks fails here
                3. the oracle regenerates expected answers from the proved checker
                4. both ports run the cases               a disagreement is a port defect or a missed rule
                5. the ports change until 4 is clean; CI runs 2 to 4 on every push
```

Step 2 is what prose cannot do. When the sketch was asked to keep the
`empty()` waiver (any `empty()` in a meet admits `""`), `meet_le_left`
stopped checking with `""` as the counterexample: the cost of the
decision, a law `subsume` leans on for every string, was named before
any code moved. Choosing the lattice instead changed nothing in the
definition and gave the ports ten cases to fix.

**The record.** The decision's text is the diff under `spec/`: the rule
that changed, the theorems added, the theorems given up and why, in
docstrings beside them. The CHANGELOG entry names the rule and the
theorems. No numbered log runs beside the ADRs (ruled 2026-10-16, §7).

**The migration.** About forty of the sixty-eight ADRs define the
language by their titles (ADR-004, 007, 011, 034, 037, 045 to 053, 055
to 063, 067 and 068 among them). Each moves as the definition reaches
its construct: its rule becomes rules and theorems, its consequences
become the theorems' docstrings, and the ADR keeps its number with a
status line naming the module that now holds it. Numbers are never
reused. `docs/reference-language.md` stays as the explanation of the
definition for a reader, and each section comes to cite the rule it
explains.

## 5. How the implementations are held to it

**Where the expected answers are.** The oracle derives them: it
enumerates values and instances and prints each case with the verdict
the proved checker gives, so an expected answer is never written by
hand and never copied out of an engine. They are stored (ruled
2026-10-16) as rows in the shared format, five columns under a new
mode, `verdict`, which
compares the verdict of `vet(schema, data)` and nothing else, since
the definition gives verdicts and not the codes, sites and messages
the `vet` mode also compares; an `Output` case is a `gens` row, which
the runners already have. The rows are committed, in files of their
own under `test/spec/` named for the generator (`def-*.tsv`), each
with a header naming the generator and the fragment, so a change in
what the definition expects is a diff a reviewer reads. They are
generated copies in the sense `ts/dist`, `sigdecl` and the help corpus
already are: `make spec` regenerates them, and CI fails when the
committed file differs from a fresh one. The mode is in both runners
since P0, and the first file is `test/spec/def-fragment.tsv`.

**How they are compared.** By the spec runners both ports already
have, which read every `.tsv` under `test/spec/`: a generated row runs
like a hand-written one, in both ports, with no Lean installed at test
time. Lean is needed only to regenerate. A case the ports do not yet
answer as the definition does goes in `spec/ledger.tsv`, one row per
case naming the cause and which side moves, read by both runners by
name as `test/vectors/jsonschema/skips.tsv` is: a listed case that
passes fails the run, the ledger is bounded, and the bound tightens as
causes are fixed and rises only for a case the definition finds. The
ledger holds 325 rows under twenty-two causes: decisions 3 and 4 of §2, under
the first of which the ports move and under the second the definition;
#346, the sealed list met with a spread, where the ports move; an
optional key of the general side compared only where the specific side
declares it, where the ports move (#377); and a path inside a rider's
value to a member beside it, which decision 14 of
§7 reads through the rider, where the ports move (#416); a default at a list position
under the `defaults` profile, which the ports do not compare, where the
ports move (#424); and a `+` that waits inside a `match` pattern, which the
definition reads as refusing, a call refusing every value, where both
ports wait and the definition moves (#432); a body that is itself a
relative path, which ruling 26 of §7 reads where each use stands, where
both ports read it at the body's own place and move (#504); and a path
reference to a place that writes a relative path, which ruling 26 reads
where the copy stands, where both ports read the place's paths where it
writes them when it comes first, or is reached through another path
reference, and move (#504); and a name whose body is such a reference,
or a use inside a body read at the body's own place, which ruling 26
reads where it stands, where both ports read what it copies where the
target or the used name writes it, by the order the document writes
the two, and move (#504), and read a name's reference written first
below the body's own place (#692); and a copy of a place holding a
spread whose template climbs out of it, which ruling 26 reads at the
copy's own members, where both ports read it where the target writes
it when the target comes first, and move (#504, #696); and a recursive
name used alone whose body links to its own member, which the
definition keeps residual where no data reaches it, as one with no
link, where both ports expanded it for the link, and moved on
2026-11-25 (#762: the walk that finds a name's residual in its body
reads a link's template, rows rx0 on); and a path
that names nothing among lone preferences met at one place,
which ruling 53 reads as an `error`, where both ports' `vet` answers
`invalid`, and move (#700); the parent arm of a lone preference whose
value holds a template with a path, which ruling 40 lifts from what the
value reads as on its own, where both ports lift the path to `any`, and
move (#704); and a path from a lone preference to a place outside it,
whose value the parent arm lifts as both ports' `eval` does, where both
ports' `vet` lifts it to `any` when the data overrides the default at
once, and move (#702); and a clash a meet makes,
two defaults of one rank that disagree, which the definition reads as
an `error` as both ports' `eval` does, where both ports' `vet` answers
`invalid`, and move (#482).
The ledger has been empty since 2026-11-26, its bound 0. The last 15
rows were #778's, one document in three orders: a type and a subtype of
it that name each other by path, which the definition reads alike in
every order (`order_verdicts_agree`) and both ports read by the order
written. The ports found a name recursive by following the names in its
body and a path only by its own spelling. They now follow a path to the
place it names, so a path that reaches itself through other paths names
a recursion as a name does, and the 35 cases of `mutualPathCases`, rows
mp0 on, hold them to it: a required member with an optional way back,
a ring of three, a list's elements (#1004) and a relation to a subtype
of the type that declares it (#771). A reference asks the same of a
`hide()` or `type()` still to settle before it waits for it, so two
definitions each under a mark of its own settle too (#1005).
The 81 rows of #426, a call no reading makes, with the wrong number of
arguments or a non-number negated, which the ports read as invalid,
retired on 2026-11-02 when both ports' `vet` read a failure the schema
holds, wherever it stands, as the schema's own.
The 4 rows of #420, a mark a key's second declaration carries, which
decision 10 of §7 keeps through the meet, retired on 2026-11-08 when
both ports' meets carried the marks of both sides (ruling 38).
The nine rows of #384, a spread on the general side compared with a
sealed specific side's missing spread as `any`, retired on 2026-10-20
when the ports built ruling 12 of §7.
Exhaustive enumeration of small values
over a small instance set is bounded per phase (600 values and 16
instances in the prototype: 9,600 cases, 109 s through both CLIs on
four cores), and random generation of larger ones is seeded, so a
failure reproduces. On 2026-10-17 the instances grew to 24, two
fractions, a whole number no double holds and an array, each also
under a key, numbered after the first 9,600 rows so that none was
renamed: 14,400 cases, every new one answered by both ports as the
definition answers it. The second fraction, `3.5`, replaced on
2026-10-18 a whole number written with a point, `1.0`, which is the
number `1` and differed from it only in its text.

**The shared rows.** The hand-written rows of `test/spec/` stay, and
keep covering what the definition does not: codes, sites, canon, the
hash form, formatting. Where the definition covers a row's construct,
the row's expected value must agree with it as well as with both
engines: the rule that an expectation is obtained by running both
engines and requiring them to agree gains a third voice, and a `vet`,
`gens` or `subsume` expectation the ports agree on but the definition
refuses is a defect in both ports, corrected with the fix. The check
needs the oracle to read a row's source, so P1 adds a reader for the
fragment's concrete syntax beside the oracle's printer, outside the
definition as the printer is; it is trusted the same way, and the two
are checked against each other by round trip.
Today that third voice is the one the probe lacks: two engines that
share a wrong answer pass every row, which is how #319 passed 2,302
suite tests.

- **The subsumption table.** The rules `subsume` applies are a finite
  list in the reference; each becomes a theorem against its profile's
  contract, so the table is sound by construction and a new rule lands
  with its proof.
- **`vet` asks what evaluation asks** (ADR-007) becomes the theorem
  `output_admits`: an output is an instance.
- **CI.** A `spec` job beside the TypeScript and Go jobs: fetch the
  pinned release archive by hash (elan's self-update check does not
  pass the build proxy), `lake build`, regenerate the rows and diff
  them against the committed copies. The ports' own jobs run the rows.
  `make spec` runs the same locally. The job is `build.yml`'s `spec`,
  written as `spec/ci.patch` and applied by hand (ruled 2026-10-16) on
  2026-10-18, since a workflow edit needs the `workflow` scope a push
  from an agent session may lack. Since ADR-070 it is `spec.yml`, and
  since ADR-071 it runs in the daily run only, with the Lake build
  directory cached between runs.

The one trusted piece is the oracle's printer, and from P1 the reader
beside it: it is the only place the abstract syntax meets aontu text,
and a wrong printer makes the rows say the wrong thing. Neither is part
of the definition, which says nothing about text. Each stays small, is
reviewed as the definition is, and is checked by printing each oracle
value and asking both ports for its canon.

## 6. Phases

Sizes follow the register's S, M and L. This note's status line tracks
the phases, as the other design notes do; the register holds the gap
documents only.

| Phase | Lands | Exit |
|---|---|---|
| **P0**: the seed (S) | **LANDED 2026-10-16**, [ADR-069](../ADR.md#adr-069--the-language-is-defined-in-lean-and-the-ports-implement-it): `spec/` as a Lake project holding the prototype; the `verdict` mode and the ledger read in both runners; the 9,600 cases as `test/spec/def-fragment.tsv`; `make spec`; the CI job, `build.yml`'s `spec`, applied 2026-10-18 from `spec/ci.patch` | every generated row passes in both ports or is in the ledger, which holds only the cases decisions 3 and 4 of §2 own, 10 and 32; the TypeScript runner takes about two minutes over the rows and the Go runner three seconds, the first figure of §5's bound |
| **P1**: data and scalars (M) | the data model (**LANDED 2026-10-17** as `spec/Aontu/Data.lean`; on 2026-10-18 aontu's own data: numbers in the four leaves, strings, maps and lists with unique keys, paths), and the two read modes, which stay parameters (§7, decision 5): the data holds every leaf either mode reads, and each mode's reading of a number the data writes is stated, `NumText.read` in `spec/Aontu/Read.lean`, with the exactness budget part of the big decimal's type (decisions 70 and 71, **LANDED 2026-11-21**); the four numeric leaves (`integer` **LANDED 2026-10-17**: a double, of magnitude below `2^63`; `float`, `biginteger`, and `bigdecimal` **LANDED 2026-10-18**, as kinds and literals); `string` and `string & empty()` (**LANDED**); literals (scalars **LANDED**, numbers of every leaf **LANDED 2026-10-18**); the bounds `min`, `max`, `above`, `below`, `neq`, `len`, `mulof`, `unique` (`min`, `max`, and `mulof` **LANDED**); `re` and `format` as opaque predicates | the oracle covers every scalar row of `types.tsv` and `vet.tsv`; the sketch's range for `integer` (`\|n\| ≤ 2^53`, wrong: `1e18` is admitted) is replaced by the rule the reference states (**done** 2026-10-17) |
| **P2**: containers (L) | maps with optional and required keys, spreads over every member, the duplicate-key merge, `close()` sealing every level and `open()`; lists with required positions, an open tail and spreads; `&`, `\|` and `*` over containers, read by position as the language reads them (an arm of a disjunction reads a list literal as its own length and `*x` as `x`, and elsewhere `*x` is `x \| super(x)`, so `*1` alone admits `2`: both engines, 2026-10-17, but for a preference arm over a map or a list, which both engines let fall back to its parent type until 2026-11-05, #637 and #365); `Output` for containers, which is where filling and ADR-004 live; ADR-045, 046 and 053 as theorems; the rule #319 needs | the ports agree with the oracle over two-level documents; the three ADRs read "moved" |
| **P3**: references (L) | **LANDED 2026-10-19**: aliases as the least fixpoint, path references read by declaration from the unified instance, recursion as the single `alias` rule; the meaning of `%U = %U` (§7); the alias-cycle rule, which refuses no model, no use case and three documents of the suite. On 2026-10-22 a path resolves in the schema read with its calls made (`Decls.Resolves` over `Decls.readU`, the root the paths read from), so that a path into a call's output resolves, as both ports read it; rows pc0 on in `test/spec/def-path.tsv`. The same day the definition reads the roots in rounds (`Decls.rounds`, `Decls.rootsS`, `Decls.rootsD`), each round declaring each path as the term at it in the first root before that reaches it (`Decls.pathIn`), as many rounds as the document writes paths, so that a path into what a call over a path makes resolves, as both ports read it; rows rn0 on | `recursion.tsv` and `alias.tsv` rows covered; `unify_cycle` is a meaning or an error, no longer only a budget |
| **P4**: trial schemas (L) | **LANDED 2026-10-19**: refusal beside admission as the two answers of one relation, `Judge`, with the checker's `false` proved refusal (`checkWith_judge`, `checkR_judge`), **landed 2026-10-19**; `nof` and `must` inside values, with ADR-055 and ADR-049's `not` as theorems, as the eighth generated fragment, `test/spec/def-trial.tsv`, **landed 2026-10-19**; refusal at generation, decision 8 of §7, **landed 2026-10-19**; `when` inside values, with ADR-050 as theorems (`judge_when_iff`, `when_nil_refuses`), **landed 2026-10-19**; `contains` inside values, with ADR-051 as theorems (`judge_contains_empty`, `contains_refuses_scalar`), **landed 2026-10-19**; `rest` inside values, with ADR-058 as theorems (`rest_admits_scalar`, `rest_nil_closes`), **landed 2026-10-19**; `match` and `filter` as selections made once a document is read (`resolveD`, `Decls.readR`), with the language's rules as theorems (`selectArm_first`, `selectArm_next`, `selectArm_default`, `resolveD_filter_list`, `resolveD_filter_scalar`), **landed 2026-10-19** | the go/no-go of §7 is settled; the `constraint-*.tsv` rows are covered |
| **P5**: order and verdicts (M) | **PARTIAL**: the verdict classes, the `vet` modes as parameters and ADR-007 (`output_admits`) landed with P2; on 2026-10-19 one contract per `subsume` profile (§1), `ProfileCorrect` in `Aontu/Subsume.lean`, `defaults` asking, at every position where the specific side declares a default, the same default of the general side (`DefaultsLe`, with `defaults_sees_the_default`, narrowed by decision 11 on 2026-10-20 to a declared default, `DefaultsLe.of_lit`) and `gen` the marks, as a predicate until decision 10 was built on 2026-10-21 and as `MarksAgree` since, and the table's rows for the ends, the kinds, the literals, the bounds under their kinds, disjunction, preference and the meet as theorems, among them `re_not_le_string`, where the table overstates `string`; the same day `leDecF`, the order decided with its proof where the scalars and the connectives decide it, `not_le_of_witness`, and the ninth fragment, `test/spec/def-subsume.tsv`; then the rows for maps and lists, `map_le`, `list_le` and `not_le_map_required`, on `judge_root`, that no rule reads the root, with `leDecF` deciding two maps and two lists; then the constraint algebra's own table, intervals, membership, `neq` and `len` (`min_le_min_iff` and the rest); then a spread on the general side, `map_le_spread` and `list_le_spread`, which hold every member of the specific side to the spread, a seal or the specific side's own spread covering the rest, and `mulof` under `mulof` (`mulof_le_mulof`, on `Number.multipleOf_trans`), with `leDecF` deciding them and the printer spelling a sealed map: 3,265 rows over 58 values pairwise (the general list's seal asking nothing beside a spread, a review finding on the first cut), both ports answering as the contract allows but for nineteen rows in the ledger, five under #346 (two of them an open list with the spread of a sealed one, which the ports put outside it), five under #377 and nine under #384, a false negative the rows found, which retired on 2026-10-20 with ruling 12 built; then the order on documents, `LeD`, each side read under its own declarations as `vet` reads it, with `SubsumeCorrectD` its contract, a recursion and its unrolling below each other (`alias_le_unroll`, `unroll_le_alias`, the reference's row for recursive positions), `leDecD` deciding two readings that read no name and `not_leD_of_witness` refuting by `checkR`, and the tenth fragment, `test/spec/def-subsume-docs.tsv`, 310 rows over 20 documents, two names recursive through each other and a recursion with a sealed base among them, both ports answering as the contract allows but for nine rows under #377, four of them through a recursion; a recursion through a list against `any` at its position, which both ports put below the recursion, is #387, which the oracle cannot write while its printer declines a sealed list holding a reference; then, on 2026-10-21, the `defaults` and `gen` profiles decided position by position, `defaultsAt` and `marksAt` at one position and `defaultsBelow` and `marksBelow` walking every position both normal forms have, with `defaultsLe_of_walk`, `genLe_of_walk` and the refutations at one position (`not_defaultsLe_of_refutes`, `not_genLe_of_refutes`), and the rows f0 on and w0 on of the ninth fragment, 288 pairs under `defaults` and 234 under `gen`, both ports answering as the contracts allow but for one row under #424, a default at a list position, which the ports do not compare; The first fragment's rows expect `error` from 2026-11-16 where `check` admits a value that `vet` reads as ill-formed (`rowDoc_error_exact`, by `vet_error_iff`), so that the 32 rows the ledger held under decision 4, an optional key whose declarations share no value, leave it, both ports answering `error` as the definition does. A written `nil` held the same day, by ruling 54: `Val.void`, `nil` inside the rider `void`, which `Val.illFormed` passes, which the meet keeps against the `nil` a conflict makes and against an atom over an argument outside its domain, with any riders and links around it (`meetStep`, `nothingOr`, `Val.isVoid`), a gap a review found on #797, whose parent is itself (`Val.super`), and which the order puts below every term as `nil` (`ride_nil_le`), so that an optional member that holds it is absent, a required one can't be met, `invalid`, and only a conflict is an `error`; the oracle writes every `nil` so, and the first fragment's rows no longer set a value that writes `nil` apart; rows nl0 on in `test/spec/def-path.tsv`, both ports answering as the definition does but where they refuse a written `nil` met with a value in another map, `literal_nil`, or read one met with a value in a trial's argument as a conflict, twelve rows the ledger held until both ports moved the same day (#796); on 2026-11-17, by ruling 56, both ports compared a general optional key that an open specific side lacks against the specific side's spread template or `any`, as the order asks, so the fourteen rows under #377 left the ledger, its bound 385; on 2026-11-26 two recursions compared through their names: `leCo` in `Aontu/Profiles.lean` assumes a pair of names while it compares their bodies and answers a pair met again below a key or an element by that assumption, `leCo_sound` proves it against `LeD` by induction on a value's weight, and `leCoD` carries the proof, so the fragment's other 90 pairs and 256 pairs of 16 recursions under other names, unrolled, wider, narrower and through a spread have rows (uw0 and ur0 on), both ports answering as the contract allows, with `undecided` where a recursion runs through a spread under two names; on 2026-11-27 a lone default whose own value fails, `*(1 & 2)`, a conflict where it stands as both ports read it (#1042): the meet reads it as its parent type under the mark `failed` (`Val.failedOf`), so `admits_meet` holds as it was, and `Val.illFormed` reads the mark, rows fd0 on of `test/spec/def-verdict.tsv` (`failed_verdict_exact`); the same day #1017 in both ports, a spread's template that is a name compared as the definition it names; and the subsume differential: `tools/subsume_rows.py` reads 156 of the 201 rows of `test/spec/subsume.tsv` as terms, `lake exe oracle subsumerows` writes the answers each row's profile allows for the 97 the definition decides (`test/spec/def-subsume-rows.tsv`), both ports answering as the contract allows, and `ts/test/subsume-contract.test.ts` and `go/subsume_contract_test.go` fail where a golden is not one of them or a document reads otherwise, which found #1071; on 2026-11-30 the rows read through `ts/scripts/defterm.cjs`, the bulk check's converter, which reads 199 of the 201, the two with an `at` option left out, and the Python reader gone (`ts/scripts/subsume-rows.cjs`, whose output `ts/test/subsume-contract.test.ts` holds to the rows as they read now): `rowAnswer` answers a row only where the order reads both documents whole, neither writing a path nor left a call, a `key(n)` or a link by its reading (`rowPlain`), and neither ill-formed as `vetP` reads it; an instance refutes only where the checker reads both sides (`row_witness_exact`, on `not_leD_of_witness`); and the instances tried include data built along the specific side's structure where it generates no document (`rowSamples`), so 127 rows have an answer, where 90 had, both ports answering as the contract allows, `self-spread-residue-closed` awaited under #1103, a `close()` over a spread's template; open: the order on a document with paths, which `LeD` reads as `Decls.readR` does, 18 rows; 44 rows where both ports commit and the order decides neither way, 21 it doesn't show to hold, 12 where the checker doesn't read a side and 11 no instance tried tells apart; and the order-independence proof, which the maintainer deferred | every `subsume` row of `test/spec/subsume.tsv` agrees with its profile's contract where decidable; a verdict class disagreement fails the differential |
| **P6**: the power to represent JSON Schema (M) | **LANDED 2026-10-21**: every value the importer writes for a keyword it carries is a form of the definition, defined on its own terms; the definition names no JSON Schema keyword (decision 2 of §2, ruled 2026-10-17, which retired this phase's first plan: `valid` for the 2020-12 keywords, the import's modes as contracts, and the export's round trip, all of which put JSON Schema in the definition). On 2026-10-19 the check, `ts/test/jsonschema-forms.test.ts` and `go/jsonschema_forms_test.go`: the importer's output for every schema of the suite in its five dialects, of Ajv's extras and of the SchemaStore subset, with and without defaults, 3,504 imports, strings removed, uses 21 calls and 9 words, each a row of `spec/forms.tsv`, the spelling of every form of `Aontu/Syntax.lean` as the oracle's printer writes it, or of `spec/forms-outside.tsv`, the six the definition lacked, each on its decision: `key(0)` under `match`, for `patternProperties` and `propertyNames` (decision 13 of §7), the riders `meta`, `deprecate` and `ident` (14), and the words `map` and `list` (15), which entered the definition as kinds on 2026-10-20 and left the file, leaving four, and the riders after them, as the one form `ride` the same day, leaving `key(0)` alone, which entered as the term `key` on 2026-10-21 and left the file empty, bounded at zero; a row of the outside file the importer stops writing fails the check | the importer's output over the suite's schemas uses only forms the definition holds, which is the outside file empty |
| **P7**: the migration (M, ongoing) | **PARTIAL**: the language ADRs moved as §4 says; the reference cites the rules; the language-change record settled. On 2026-10-19 thirteen ADRs carry the status line of §4, each naming the module and the theorems that hold its rule: ADR-004, 007, 011, 045, 046, 048, 049, 050, 051, 053, 055 and 058, and ADR-034 in part (`nil`; `maybe` is no term of the definition). ADR-037 moved in part on 2026-10-21 with `+` (P8), `plusOf_lists`, `plusOf_nil_list` and `plusOf_list_lit`, its sum of an absence waiting on `maybe` (P10). 052 moved on 2026-12-02 with `Record.union`, `Record.unionTexts_comm` and `Record.unionTexts_idem` (ruling 100 of §7), the canon text of a number that is no integer and the records a disjunction's duplicate arms pool still to state. Waiting on their construct: 054 and 062 (the trial and the residual strategies, which the definition states only as meaning: a count is what the `nof` rules say and a residual what the fixpoint says, and a theorem that the strategy computes them is the ports' to offer), and 067, moved in part the same day with `LeD` and the unrolling theorems, two recursions of one shape under different names staying undecided. The same day `docs/reference-language.md` came to cite the rule each of its sections explains, 32 citations naming the module and the theorems, and the three open decisions where a construct waits on one; the language-change record of §4 is settled by decision 4 and needs no step | no ADR after P7 defines a rule the definition holds |
| **P8**: calls on values (M) | **PARTIAL**: arithmetic built on 2026-10-21, the form `call` with the seven functions `add`, `sub`, `mul`, `div`, `mod`, `rem` and unary `-`, computed by `Number.arith` in `Aontu/Arith.lean` by the tower's rules (exact between integers, the nearest double where a float stands, a big decimal never divided, a zero divisor computing nothing) and made by `resolveD` once every argument reads as a number, a call no reading makes being ill-formed; the eleventh fragment, `test/spec/def-call.tsv`, both ports answering as the definition does but for nine rows under #426. The folds `sum`, `least` and `greatest` the same day, over the members of one bag the output would hold (`Val.members` in `Aontu/Verdict.lean`, a map's in key order, but a marked member and an optional one whose value generates nothing), each a number in its normal form, a lone preference read as its value (`Val.number?`): `sum` adds them from the left from the integer zero, each step an `add`, and `least` and `greatest` answer the first member no other is below or above, by exact value (`Number.least_mem`, `Number.least_lowest` and their twins); rows x129 on, both ports answering as the definition does but for three rows under #426; an optional member whose value generates an empty container is no member, by decision 19, built the same day, rows x1935 on. `+` the same day, the call `plus`, made by `callTerm` and `plusOf` from its operands' normal forms, each read through its riders and a lone preference: two numbers by `add`'s rules, a sum no leaf holds `nil`; a string beside a scalar the two texts, a number written as `Number.text` writes it, a float as JavaScript writes a number; two lists concatenated (ADR-037); two booleans either; and anything else waiting, a kind, `null`, a map, a list beside a scalar or a boolean beside a number, which generates nothing and refuses nothing, so the document is `incomplete`, a literal meeting it as a pair (`Val.callAt`); rows x300 on, both ports answering every one as the definition does. `join` the same day, `joinOf`, the members' texts as `+` writes them joined by the separator: where the bag is one and its separator or a member is not settled it waits, and otherwise a separator that is no string, a value that is no bag and a member with no text are errors; rows x507 on, both ports answering as the definition does but for three rows under #426, a `join` with three arguments. `pick` and `sort` the same day, `pickOf` and `sortOf`, over the members the folds read, neither waiting: a projector is a string or an integer, read through its riders, naming a key in a map member, an integer by its digits, and an index in a list member, a string by its digits after one optional sign (`Val.project?`), `""` naming no key in `pick` and the member itself in `sort`; `sort` orders by exact value or by code point, a bag whose keys mix the two or hold anything else having no order, equal keys keeping their order in both directions under a stable merge sort (`sortLe`), and the direction `asc` or `desc`, read through its riders; rows x597 on, both ports answering as the definition does but for nine rows under #426, a wrong number of arguments, a projector or a direction through a rider, a mark or a name reading as its value in both ports once TS drove them (#435), rows x1995 and z30 on, and a string naming an index by its digits alone, and `""` naming no key in `pick`, in both ports once TS read it so (#437), rows x2025 on. `upper` and `lower` the same day, `caseOf`: on a string, the run of code points a start and a length select (`caseSpan`, a negative start ending the run that far from the end, a negative length the whole string, both ends clamping) converted whole by the host's case conversion, `Host.upper` and `Host.lower` in `Aontu/Admits.lean`, which the definition leaves to the engines as it leaves patterns, Unicode's default case conversion at each engine's table version (DIVERGENCE.md); on a number with no range, the ceiling or the floor in its own leaf (`Number.round`); a range argument an integer, or a big integer that 64 bits hold; the oracle runs the host as `oracleHost` through `implemented_by`, converting ASCII letters alone, so the logical default stays free of axioms, and `asciiCase` refuses a row that converts another; rows x816 on, both ports answering as the definition does but for six rows under #426, and no row holding a big integer index between 2 ^ 53 and 2 ^ 63, which TS refuses (#439). `translate` the same day, `translateOf`: each set's ranges expanded left to right (`expandSet`, a `-` with nothing on one side standing for itself, a descending range an error), each code point the set names written as the `to` character at the position of its last naming, `to`'s last where `to` is shorter and nothing where `to` is empty or not given (`translateChar`), a range counting every code point it crosses, the surrogates too, and a surrogate written as U+FFFD (`scalar`); rows x966 on, both ports answering as the definition does but for six rows under #426, and a surrogate written from `to` as U+FFFD in both ports once TS wrote it so (#442), rows x2055 on. `esc` and `usc` the same day, `escOf` over the seven conventions of a new module, `Aontu/Text.lean`, each a function on a string's code points and a partial inverse that refuses text no text escapes to (a C escape the convention does not define or a lone surrogate, a lone quote where SQL doubles it, an `&` that opens no entity, percent-encoded bytes that are no strict UTF-8, a backslash before anything but a metacharacter), an unknown variant an error; rows x1068 on, both ports answering as the definition does but for six rows under #426. The oracle doubles each backslash in a row's cells (`Val.cell`, `Data.cell`), which the runners expand. `super` written as a call the same day, `Val.super` of the argument as `resolveD` leaves it, before the normal form, so that a preference reads as its default at any depth, as both ports read it; rows x1221 on, both ports answering as the definition does but for six rows under #426. `pref` written as a call on 2026-10-22, `Val.prefer` of the argument read before its normal form, as `super` reads it, so that a preference stays one, as both ports walk it: each scalar literal and each address a preference of rank one, each preference and each preferred arm a rank weaker, a leaf or a preference under a rider preferred whole, rider and all, a map's and a list's members, a meet's sides and the value under any other rider read so too, a kind and a bound left as they are, and a path not read yet or a call that waits read as `pref` of itself, which waits, standing where its argument does (`Val.illFormed`); rows pf0 on in `test/spec/def-path.tsv`, both ports answering as the definition does, and no row holding `pref` of plain literals in a disjunction, `pref(1 | 2)`, which is `*1 | *2`, a clash, and which both ports answer `invalid` where `*1 | *2` written so is an `error` (#482). `copy` written as a call on 2026-10-23, by decision 27: its argument's normal form, so that a name or a path has expanded into its value, a type's seal among it, with its marks cleared (`Val.unmark`) and every map and list in it unsealed (`Val.unseal`), a literal's as a reference's; rows cp0 on in `test/spec/def-path.tsv`, both ports answering every one as the definition does once each dropped the marks and seals a literal argument writes (#445). `split` the same day, `splitOf`: a string separator cuts at each occurrence from the left, the empty fields kept, `""` between every two code points (`splitText`); a pattern separator cuts at the pattern's matches; rows x1332 on, both ports answering as the definition does but for six rows under #426. `rep` the same day, `repOf`, and with it the host no longer cuts at a pattern: `Host.portable` says which patterns lie in the subset the two calls hand the host's regex engine, a subset the reference states on a pattern's syntax, and `Host.find` where such a pattern's leftmost match at or after a code point falls, with what its groups captured; what the calls make of the matches is the definition's, in `Aontu/Text.lean`, read as Go's regexp reads them: a scan from the left that resumes where the last match stopped, one code point on after an empty match, skipping an empty match that starts where the last one stopped (`scanMatches`), the fields Go's `Split` cuts (`cutFields`, and `Host.cut`, which cuts the empty text into one empty field at a pattern other than `""`), and a replacement's `$1` to `$9`, `$&` and `$$`, any other `$` refused (`expandSub`); neither call waits, so a call handed a pattern, which the checker cannot read as a term, still reads to one it can (`resolveD_expandF_split`, `resolveD_expandF_rep`); the oracle's host reads fixed patterns alone, text with unnested groups that every engine reads alike (`fixedPieces`, `fixedFind`), and `hostReads` refuses a row that hands the host any other pattern but four outside the subset; rows x1404 on for `rep` and v0 on for `split` at a pattern, both ports answering as the definition does but for six rows under #426, and no row splitting the empty text at a pattern, where TS answers no field and Go one (#447); a replacement is read against the pattern's groups before the text is scanned, by decision 20, built the same day, rows x1959 on. `nom` the same day, `nomOf`, over a name's words in `Aontu/Text.lean`, all of it ASCII case and none of it the host's: the runs between `_`, `-` and spaces, cut again where an ASCII capital follows a small letter or a digit, where a digit meets a non-digit, and before the last capital of a run that a small letter follows (`nameWords`, `wordStarts`), `.` and `/` read as `_` first; the nine spellings (`NameStyle.write`), an acronym written as it is given wherever a word is capitalised (`capitalise`), never the first word of `camel`; one spelling where a style is named, and otherwise the sealed map of all nine; rows x1521 on, both ports answering as the definition does but for six rows under #426, and no row writing the style as `""`, which Go reads as no style and TS refuses (#451). The ten component functions the same day, `Fn.cmp` over `Cmp` in `Aontu/Arith.lean`, `cmpOf` building each node as the sealed map of its component's name (`Cmp.node`), its props and its children, from the table both ports keep: the prop a string spec fills (`Cmp.text?`), written wherever it is required, all but `project`'s, and `""` only where it is a span of text, `content`'s and `line`'s; `listitems`'s `item` a list (`Cmp.bag?`); the props each admits (`Cmp.props`, `cmpPropsOk`); and the components each holds (`Cmp.kids`), its children read with each nested list spliced into its place and a bare string a line where it holds lines (`cmpKids`, `lineNode`), a node being any map whose `cmp` names a component (`Val.cmp?`); rows x1677 on, both ports answering as the definition does but for nine rows under #426, and no row closing a node, whose props and children both ports hold open against a `close()` from above, which waits on `open()` (P2). A bound written over terms on 2026-10-23, `bndOf` in `Aontu/Verdict.lean`, the call `Fn.bnd` making `min`, `max`, `above`, `below`, `neq` or `mulof` itself once each argument's normal form is a number or a string (`Val.boundEnd?`): an argument that names no end, a boolean, `null` or a container, refuses the bound (`Val.noEnd`), as a `neq` over both numbers and strings does, an error but in a `filter`'s condition, where it refuses each member, and an argument that never settles leaves the call waiting, so an error too; rows bd0 on in `test/spec/def-path.tsv`, `len` over a path among them, which needs no call since `len` takes a term, and bg0 on for a bound over a relative path in a generator's template or a `filter`'s condition, read where its instance lands, both ports answering every one as the definition does once #507 landed, and no row holding `mulof` over a path to zero or a negative number, or `len` over a path to anything but a count, which both ports read as an error where the literal admits nothing (#509). One rule carries the calls: a call denotes the value its function computes from its arguments' values, a function on `Data` stated beside the call, the leaf of a number by the tower's rules, and an argument outside the function's domain, a kind among them (`sub(integer, 1)`), is the verdict the reference gives it. `super`, which answers a term (`super(integer)` is `number`), and `split` over a pattern, which reads its separator as a term, have rules of their own. `copy` clears the marks, so it rests on ruling 10 of §7; the others rest on P1's numbers and P2's `Output` Both ports' `vet` read a call the schema can't build as an error wherever it stands from 2026-11-02 (#426), so every row under #426 above passes and leaves the ledger. A trial over a call that waits built on 2026-11-25 (#432): a `match` whose pattern, a `nof` whose count or branch, a `must` whose condition or a `when` whose argument holds a `+`, a `join` or a `pref` the reading left as written, anywhere but in a spread's template or under `*` (`Val.stalls`), reads as the term that waits, a `+` that takes neither operand (`Val.waiting`, `waitOr`, `selectRead`), a selection whichever arm its value would take, as both ports stage each argument before they try it; a selection whose patterns hold no call is made, a call in the result it takes read where the selection stood, and one whose pattern doesn't stand stays as written, an error; rows x498 and x499 of `test/spec/def-call.tsv` leave the ledger, whose bound falls to 37, and rows wt0 on of `test/spec/def-path.tsv` hold both ports to it, no other generated row changing. `contains`, `rest`, `len`, a branch under `*` and a spread's template over such a call read otherwise in both ports and in the definition (#977). | a generated fragment, `def-call.tsv`, every call over the fragment's data, both ports answering as the definition does; the reference's function entries cite their rules |
| **P9**: holes, templates and generation (L) | **PARTIAL**: the hole and `each` built on 2026-10-21: `Val.hole`, the placeholder `_`, which where no generator fills it admits every value, refuses none and generates nothing (`Judge.hole`); `resolveD` reading a term for `b`, the member a generator's template is read for, each hole reading as it, a spread read for none and a `filter`'s condition for each member it tries; and `each(d, t)`, the open list of `t` read for each member of `d`, in the order `Val.members` reads them, `nil` where `d` is no bag, a nested `each` binding its own hole while its data is read for the outer member; rows x1809 on in `test/spec/def-call.tsv`, both ports answering as the definition does but for six rows under #426, and until decision 21 was built no row holding a hole outside a template. `pack` built the same day: `pack(d, t)`, the open map of `t` read for each member `Val.keyedMembers` reads, under the member's key, a map's keys in key order with a member a fold skips left out, and a list's strings, each its own key, a key the list repeats making one member, its instances met; `nil` where a list holds anything but a string or the data is no bag; rows x2064 on, both ports answering as the definition does. `key(n)` at any position built on 2026-10-22: `Val.keyUp`, `key(n)` as written, read by `keyUpAt` at the position `resolveD` carries, a map's member one key below the map and a list's element one index below, `""` above the top; a template at the position its instance lands at, and a `filter`'s condition where the member it tries lands, under its key or at the index it takes among those kept; at a spread's own position `key(0)` the term ruling 13 reads and `key(1)` the container's key; the roots paths read placing nothing (`Decls.readU`), keeping as written each selection, call, generator and `filter` that computes with an unplaced key (`Val.holdsKey`), and a literal meeting an unplaced key as a pair (`Val.callAt`), so that a key a path reaches reads where the path lands, as both ports re-read it; rows x2121 on and r0 on, both ports answering as the definition does, and no row holding a key deeper in a spread, a path shallower than its target (#463), a preference on a key (#465), a path to a call whose list argument holds a key, which changes the call's own value in both ports (#468), a path to a `filter` whose condition holds a key, which leaves in the path's declaration a body the checker can't read, so that a literal meeting a term under it stays undecided, or a path into a generator's output, decision 22. `emit` built on 2026-10-23: `Fn.emit`, a selection and a rule table, `resolveD` checking the table and then reading it once for each node of the selection in the order `Val.members` reads them, its `match`es for no node and its bodies for the node, `emitPieces` taking the body of the first template whose `match` takes the node as both ports dispatch, the meet narrowing nothing of the node (`emitTakes`, `Val.alike`), a hole in the `match` matching nothing where it stands and the value it meets in a meet or an arm (`Val.matchRead`), a template's `match` fields met, a table of one template written as the template, and splicing each list in the body at any depth (`emitSpliceF`), so that a nested `emit` adds its pieces where it stands; a relative reference in a body, `.pin`, a field of the node rather than a place, at any depth of the body and at a position of a list, written with the step `Seg.node`, which `resolveD` reads for the node (`nodeRef`, `Val.fieldAt`) and which placing a document, its paths read as names and the paths that must name something all leave as written (`placePath`); the call left unmade, an error, for a selection other than a bag, a template without its `match` or its `body`, a body other than a list, a node no template takes and a reference the node doesn't answer, as both ports refuse each; rows et0 on in `test/spec/def-call.tsv` and em0 on in `test/spec/def-path.tsv`, both ports answering as the definition does. A `key(n)` in a body read where its piece lands built on 2026-11-14, by ruling 52: `emitTableD`, `emitPickD`, `emitTmplD`, `emitFieldsD`, `emitBodyD` and `emitElemsD`, reading each element of a body the table writes at the index its piece takes in the output, every earlier node's pieces and each earlier element's spliced pieces counted, a list in the body at its own elements' indexes and a nested `emit` at its own output's, an element that reads as absence or carries a mark of its own making no piece and taking no position; `emitPlan` choosing the template and reading one a call makes at no position, as before; `resolveD_emits_checkableA`, the induction that carries the pieces a term makes as a table or a body beside what it resolves to; rows ek0 on, both ports answering as the definition does, Go moved to TypeScript's reading the same day, the six rows ek72 to ek77, a marked piece, from 2026-11-24 (#539). A table written as an `emit` call built the same day: `expandF` reading an `emit`'s table that is itself an `emit` call, written in place or named, as the table it holds, at any depth (`Fn.tableArgs`, `innerTable`), so that `%w = emit(_, t)` serves each `emit` that takes it, its hole bound by the table's place alone; rows ew0 on and en0 on, both ports answering as the definition does, the six rows en15 to en20, a name for a template whose `key(0)` both read at the declaration's own place (#528), from 2026-11-24, when TypeScript's reading of a bare `key(n)` in a named table's body at the body's index (#783) went too. A named table that names itself built the same day: `expandF` reading an `emit`'s table that names a recursive name as that name's bodies, a level for each turn the expansion has left (`Decls.tableUnfold`), so the turns bound how deep a rule set walks and one that walks into itself without descending leaves its last level's `emit` unmade, an error; rows er0 on, both ports answering as the definition does. A template's `replace` map and `esc` convention built the same day: `Val.replaced`, which `Fn.tableArgs` applies to each template of an `emit`'s table before any reading, each key of the map in each literal line of the body (`bodySpots`), an element written as a string or a string a map element's `n` list or `text` holds, replaced by the key's value read for the node as its text, `"" + v`, escaped by `esc` in the convention the template's `esc` member names, C and JSON where it names none, or unchanged, `translate("" + v, "")`, where it names `none` (`escWrite`), so that the reading refuses a value with no text at its node; the line a `+` of its own text and the values, cut once from the left at the longest key (`scanKeys`, `replacedLine`), so that the scan never reads a value again and a piece a nested `emit` splices keeps its own table's replacements; and the template refused, `.nil`, before any node, where a key lies inside another, is empty or stands in no literal line, `replace` is no map, or `esc` is no string or names no convention (`replaceKeysOk`); rows ep0 on and eq0 on, both ports answering as the definition does, and none holding a `key(n)` in a replacement's value, which the definition reads where the line stands, where both ports read `key(0)` as the replacement's own key and read `key(1)` apart, which #786 tracks. A bag met with its own kind read as the bag built on 2026-11-30 (#1088): `Val.members` and `Val.keyedMembers` read `list & [..]` and `map & {..}` as the bag, the kind on either side or met twice (`Val.bagKind?`, `Val.kindOfBag`), and `at` steps in it too (`Val.bag`), with their cases in `Val.members_checkableA`, `Val.keyedMembers_checkableA` and `Val.checkableA_bag`, so that a fold, a generator or a step in a spread's template over a sibling the data alone supplies reads the sibling as the data writes it, where each made `nil` of it and `vet` answered `invalid`; and `Decls.readJ` expands the schema's recursive names again for as many turns as the data holds terms; rows kb0 on and sd0 on of `test/spec/def-path.tsv`, both ports answering as the definition does, and no other generated row changing. Not yet in a row: a recursion through a named table over a tree the data alone supplies, which rests on that expansion of `Decls.readJ` and is too slow to generate, one mode of the smallest such document taking a minute of the oracle, four for a tree of three levels, and seven with its tree written in the document; run by hand the same day, the issue's document answers `valid` in the three modes for a tree of one level and of three, as both ports do. The `_ & …` idiom held the same day: a template that meets its own hole read as each member met with the rest of the template, as `resolveD` reads any hole in a template as the member, so that it keeps the member and bounds it; rows ib0 on in `test/spec/def-path.tsv`, a map, a kind, a preference the member overrides, a list and a call on either side of the meet, in `each` over a list and a map and in `pack`, nested, with a relative path in the template, over an empty source, and a member the bound refuses, an error, both ports answering as the definition does. A generator an `emit`'s body holds built on 2026-11-16: `each`, `pack`, `apply` and `filter` over a field of the node, as any element of a body reads one, and the relative paths a generator's template keeps, which reading paths as names leaves as written (`Val.pathsToAliases`), each read where its instance lands in the output, after the body's lists splice: the `emit`'s table read neutral, its generators' templates holding their relative paths as `any` (`ntArgs`), and each term the output holds that keeps one placed where it landed and met there (`Val.landedRels`, through `Decls.instancesAt`), so that a path that climbs out of the instance reads the output around it and one that climbs further reads the document; rows eg0 on and eh0 on in `test/spec/def-path.tsv`, both ports answering as the definition does. The same through a named table built the same day: `Decls.emitsRel` reading a named table's bodies, `%T = emit(_, t)`, through its name, and the declaration reading each such path as `any` (`Val.relTable`), so that an `emit` that takes the table by its name lands its instances as one that writes the table does; rows ng0 on in `test/spec/def-path.tsv`, both ports answering as the definition does. Beside a `key(n)` in the template too, the same day (#801): `resolveD` making an `emit` where no place is yet unless its selection holds a `key(n)`, a `key(n)` in its table left as written in each piece, to read where the piece lands or where a path to it lands, so that the roots hold the output and a relative path beside such a key reads where its instance lands; rows kr0 on in `test/spec/def-path.tsv`, `key(0)` and `key(1)`, `each` and `pack`, a written and a named table, two nodes and a path from outside into the output, both ports answering as the definition does. A spread whose template reads its member's place inside a generator's template held the same day: `Val.genInst` places the part of the template that reads (`Val.relPart`) at each member of the output, and the spread inside it reads at each of its own members there, those the data adds among them, as one anywhere else does (inside an alias's body built on 2026-11-10, #694, and in a selection's result the same day); rows sg0 on in `test/spec/def-path.tsv`, a member's own sibling, `key(1)`, a path that climbs out to the instance, a list's spread and `pack` with `key(3)`, both ports answering as the definition does. Relative paths at a written position built on 2026-10-22: `Seg.up n`, the climb a relative path starts with, a step up for each dot; `Val.placed` making each absolute where it stands, a map's member one key down and a list's element one index down, a climb past the top staying as written and resolving nowhere; `Decls.placed` placing the schema from the top and each body at its name's own place, `%` and the name as a key at the top, as both ports place a body; `VetP` and `OutputP` placing a document before reading it, over `VetA` and `OutputA`; rows j0 on in `test/spec/def-path.tsv`, both ports answering as the definition does. A spread read at each member built the same day: a template that holds a path or a `key(n)` (`Val.perMember`) read at each member a tree holds wherever the spread lands, through meets, riders, members, spreads and path references as a link lands (`Val.instancesAt`), tried on the member's key, placed at the member and met at its path (`Val.spreadInst`), the spread left to admit any member (`Val.neutral`); the tree read from the schema with each such template blanked (`Val.opened`), so that it holds the members templates write; the schema's own tree for the error class and the one the data reads in for the others (`Decls.preparedS`, `Decls.preparedD`, `VetA` over two schemas), as both ports try a template only on the members there are; a spread that's a relative path read at each member too, so that a path reference's copy reads it where the copy stands, and where the schema writes it, declared under a name no term refers to (`Val.bares`), so that one naming nothing there is an error; the tree read with the links read first (`Decls.linked`), so that a member a link's template makes reads the template, and keeping what an absolute path in a template names (`Val.blank`); rows sp0 on, both ports answering as the definition does, with #500 and #501 filed for three shapes the ports read otherwise. A generator's template read at each member built on 2026-10-23: a relative path in `each`'s or `pack`'s template read at each member of the output, the generator's own instance reading each term that holds one as `any` (`Val.relBlank`, through `Val.neutral`) and the part that holds one (`Val.relPart`) met at each member, placed there (`Val.genTemplate`, `Val.genInst`), wherever the generator lands, a spread or a generator inside the template read at its own members in turn; rows gt0 on, both ports answering as the definition does. A template in a selection's result read where the selection stands built on 2026-11-10: `Decls.armsRead` reading each result at the members the tree holds there, the tree read with its selections made, a body at its own place reading its selections there and a copy where the document uses it (`Decls.usePlaces`, `Decls.copyArms`); rows st0 on, both ports answering as the definition does, and none holding a generator's template there, which TypeScript reads a step deeper (#698). A path in a disjunction's arm read where the disjunction holds the arm built the same day: `Decls.armChosen` reading each arm in the document with the arm in the disjunction's place (`Val.orNodes`, `Val.replaceAt`), each name it uses read as its bodies, its templates at the members it holds there, and its paths as names of its own declared from that document's roots (`Val.armed`), an arm whose path names nothing there dropped, as both ports drop it, and one whose path names a term the data kills dropped too, since the data kills the arm, a lone preference `*x` read as `x | super(x)`, `x` so and its parent arm the parent type of what `x` reads as on its own (ruling 40, `Decls.nodeChosen`), a literal meeting a map or a list in `nil` whatever the container holds (`litMeetD`), so that `x: (%T | null) & %T` with `%T = {a: 1, b: .a}` leaves its one arm before the path the copy beside it holds is read, a name whose body is such a disjunction read as its body where it's used (`Val.unfoldAt`) and each body's arms read at its own place in the one-member document it reads there (`ownDoc`, `Decls.readArms`); rows dj0 on, both ports answering as the definition does but on twelve rows, where they leave the path waiting while two arms are live and in a preferred arm for good (#700), which the ledger takes. A disjunction or a lone preference inside an arm read before the arm that holds it built the same day: `Val.orNodes` listing each node an arm or a preferred value holds before the node that holds it, `Decls.armsChosen` reading each node as the term holds it when its turn comes (`nodeIn`, `Val.termAt`), in the document with each arm its address passes through in place (`Val.chooseAt`), and putting its reading into the term with each name the reading declares read as its term (`expand`), so that an outer arm's document holds no name it doesn't declare; `Val.armed` renaming only the names paths are read as (`pathNamed`), not an inner arm's own names nor a variable; and a lone preference's parent arm lifting its value as the nodes inside it read before any data (`prefValue`, `underPref`); rows dj105 on and lp72 on, both ports answering as the definition does but on twenty-six rows, twenty under #700 and six under #704, which the ledger takes. A disjunction met with another at one place, or with a lone preference, read as one built the same day: `Val.meetOrs` reading a meet whose conjuncts (`Val.splitOrs`) hold a disjunction and another disjunction or a lone preference, an arm of one of which reads its place, as the disjunction the meet makes, each arm of one met with each arm of the other, ranked as the meet ranks them (`orMeet`), and each met with the other conjuncts, as `meetStep` meets a term with a disjunction arm by arm, and `Val.distributed` reading every such meet in the schema and in each body, the inner ones first, before any arm is read, so that a path in one disjunction's arm reads a member the other's arm supplies; rows dj135 on, both ports answering as the definition does but on ten rows, where both disjunctions' arms hold paths and the ports leave them waiting (#700), which the ledger takes, and none holding a preference among the arms, which the meet makes two defaults of one rank, where both ports answer `pref_rank_clash`. Two lone preferences or more met at one place with no disjunction beside them read as one so too built on 2026-11-16, by ruling 53: `Val.meetOrs` counting each lone preference among the nodes, its value at its rank and its parent arm kept as the preference one rank weaker (`Val.prefArms`), and `Val.chooseAt` reading a lone preference met beside a node at the node's own place as its value (`Val.meetsOnly`, `Val.prefsOpened`), so that where every preference takes its parent arm each reads its paths where the others hold their values; rows lq0 on in `test/spec/def-path.tsv`, both ports answering as the definition does but on twenty-three rows, twenty under #700, where they leave the path waiting, a path to nothing among them, and three under #704, where they lift it to `any` in the parent arms, which the ledger takes. A `filter`'s condition read where the member it tries lands built on 2026-10-23: `Val.placed` placing the condition one step below the filter, at a step no written path names (`.up 0`), so that a relative path that climbs out of the member names the same place for every member and one that stays inside it names nothing; `Val.forgive` exempting the condition from the references that must name something, so that one naming nothing refuses each member, as both ports answer; `vetP_iff_reads`, the verdict wherever the checker can read the two documents it hands `vet` (`Decls.readsPB`), as it can a document whose `filter` reads its source; rows fc0 on, both ports answering as the definition does. A hole its call's peer fills built on 2026-10-24, by decision 21: `Val.filled` in `Aontu/Verdict.lean`, which `Decls.readR` and `Decls.readU` read before `resolveD`, reading the meets beneath a meet first and then a meet with one side waiting on a hole (`Val.fillable`) and the other not as the waiting side with the hole bound to the other (`Val.bindHole`), a side waiting on a hole when it's the hole or a call over one through its arguments or a rider, a generator through its data alone, and a container on no hole of its members, in every form but a generator's template, an `emit`'s table and a `filter`'s condition; rows hv0 on in `test/spec/def-call.tsv`, both ports answering as the definition does, and no row holding a meet in a `match`'s scrutinee or pattern, a size or a trial, where neither port filled one in a scrutinee, a pattern, `len` or `must`, nor Go one in `contains`, `rest`, `when` or `nof` (#549), until both ports settled such a meet on 2026-11-01, rows hv411 on. Two maps or two lists met are met member by member the same day (`Val.fillMeet`), rows hv78 on, and read through meets and riders (`Val.memberAt`, `Val.elemAt`), rows hv111 on, a key's declarations in one map met in order and a list's elements paired among those that stand (`joinFields`, `standingAt`), rows hv129 on, a spread whose template waits on a hole met with each member it meets, once (`spreadFields`, `spreadWith`), rows hv168 on, both ports answering as the definition does, but neither reading through a rider, a mark or a seal around a container (#552), and Go filling a hole inside a call's list argument (#553). A spread's template that holds its hole inside a container, `{&: {n: upper(_)}}`, fills each member it meets once, member by member, built the same day (`Val.holdsFill`, `heldOnto`, `heldFields`, `Val.tmplAt`), rows hv228 on, both ports answering as the definition does, and from 2026-11-01 for a later meet that reaches the member again too, which both ports had filled again (#556), rows hv384 on. A call that meets more than one peer reads as the document groups its meets, where both ports read the conjunction as it's written (#512). A hole no peer in the document fills is the data's, by decision 29, built the same day (`Decls.readJ`), rows dv0 on, both ports answering as the definition does. A meet of two sides that both wait is `nil` wherever the fill meets it, however the document groups it, built on 2026-10-26 (#559), rows dg0 on, both ports answering as the definition does. A spread's template that waits on a hole at its own position, a meet or a disjunction among them, is met with each member side by side, each hole taking the member and each other side met with it as two terms at one position, by decision 31, built on 2026-10-27 (`Val.instAt`, `Val.instWith`, `peerFill`), rows dt0 on, both ports answering as the definition does. A hole on the right of a meet takes its peer in both ports from 2026-11-01 (#565), and a group of two sides that both wait is refused before either port flattens it, rows hv300 on, dv195 on, dg72 on and dt240 on, both ports answering as the definition does. Both ports read a rider, a mark or a seal around a container through the same day (#552), rows hv330 on and dt246 on, and neither fills a hole a call's container argument holds from the same day (#553), rows hv366 on, nor takes the peer of `+` into a hole its operand list holds, which `+` joins as written, from the same day (#570), rows hv450 on, and the definition joins such a `+` in its fill from the same day (#576), rows hv468 on, but where its right list holds a `key(n)` (#578). Both ports fail a call made from its arguments' values over a container that holds a hole once its arguments settle, as the definition reads it, from 2026-11-02 (#581), rows dh0 on, and the definition reads a hole a path names as the data's, and a `join`'s separator while its list holds a hole, from 2026-11-03 (#585, #587), rows dp0 on. Both ports read `super`, `pref`, `move`, `refer`, `rel` and the bounds through a container that holds a hole, and fail a call over a written hole beside a path to one, from the same day (#584, #589), rows dr0 on and dp33 on, and `super` over a list or a map that holds a call waiting on its own hole, which reads as any, from 2026-11-04 (#595), rows dr57 on, though `pref` over one still waits (#604); `rel` against a list answers as the definition does once its relation kind is declared, rows rl84 on, which #594 measured without. Both ports settle a group that fills its own hole before they flatten it from the same day (#568), rows dg126 on. TypeScript's calls over a container take a peer into their hole the same day too (#511), rows dv201 on and hv381 on. `Output` says what each generates. Rests on P8, whose calls sit inside templates, on P3's paths, on P4's `match` and `filter`, and on ruling 13 | a generated fragment per form, both ports agreeing; the ADRs that rule generation carry §4's status line |
| **P10**: names and documents (M) | **PARTIAL**: variables built on 2026-10-22: `$name` a name the calling program declares where a document declares an alias, `Val.var n` the alias `"$n"`, which no document can write, and `Decls.withVars` the program's bindings beside the document's declarations, each any value the program builds, a kind as well as data, so that a variable no program binds is a name declared nowhere, an error; rows i0 on in `test/spec/def-gen.tsv` under the bindings both runners make, both ports answering as the definition does. A variable as a path's step the same day: `Seg.var n`, bound to the text of the scalar the program binds (`Decls.bindSeg`), a string as itself, a number as `Number.text` writes it and a boolean as its word, any other binding naming no step, as in both ports; every written step read as text by the container it meets (`Val.atW`), a map by the key the text spells and a list by the index it spells in canonical decimal (`Seg.stepIn`), so `$.q.0` reads a map's key `"0"`; and `OutputP`, what a document with paths generates, the output of its reading from the schema alone; rows i22 on and p180 on, both ports answering as the definition does. `maybe` the same day: `maybeOf`, absence where a reference at the top of the argument, the argument itself, a side of a meet, an arm of a disjunction or the value under a rider, names nothing and that is all that is wrong with it, the argument read with each such reference as `nil` and as `any`, so that `maybe($.gone & 1)` is absence and `maybe(1 & 2)` the conflict; such a reference needn't name anything (`Val.forgive`, which `Declares` and `Decls.Resolves` read); and `Val.absent`, absence, which admits every value (`Judge.absent`), generates nothing, is the unit of the meet but met with `any` stays absence (`absentOr`), is left out of a map's output at a required key as at an optional one (`Val.leftOut`), holds no position in a list, and is what a call, a generator, a selection or a `filter` makes of it; rows mb0 on in `test/spec/def-path.tsv`, both ports answering as the definition does, and none holding another case #479 lists. A list's absent element before another, decision 24, built on 2026-10-24: rows la0 on, both ports moving to the definition's reading. Source loading built on 2026-10-22: `@"p"`, the call `load`, read in place before anything else reads the document (`Decls.loaded`), each source a term the document declares under `@` and its name, so that no text is read, aontu's own term, `Data.term` of data, or a string for text; a load's name read from the directory of the source it's written in (`loadPath`), a `.` dropped and a `..` taking back a step (`normSteps`), `.aontu` supplied where the name has no extension and none for an extension the table refuses or for a module, a bare name whose first step holds a dot (`moduleRef`); a source's own loads read in from there, a source the chain already holds stopping it (`Decls.loadIn`); a source with no term, a refused extension, a module and a cycle left as a load the reading can't make, which makes the document an `error` wherever it stands, an arm a selection leaves out among them (`Decls.loadsLeft`); `VetP` and `OutputP` reading the loaded document as `VetL` and `OutputL`; rows lf0 on in `test/spec/def-path.tsv`, over the files of `test/spec/files`, both ports answering as the definition does. A source's own declarations built on 2026-10-23: `Decls.ofSource`, the declarations a source adds to the document that loads it, its term and each name it declares, every name it declares or uses read as its own (`Val.scoped`, `scopedName`, `%`, the source's name, `%` and the name, which no document can write), so that a source reads its own names and none of the document's, the document none of the source's, and two sources that declare one name hold two, as both ports scope a name to the file that declares it; a variable stays the calling program's; a name a source declares reads its loads from the source's directory, a load of the source itself a cycle, and a source the document never reads adds no names (`scopeOf`, `Decls.sourcesRead`); rows ls0 on in `test/spec/def-path.tsv`, both ports answering as the definition does, and no row holding a declaring source loaded under a key, which both ports refuse and the definition reads as at the root; a document that loads a source at the root and declares a name the source declares too keeps its own, rows from ls30 on. `export` and the destructure built on 2026-10-23: `Decls.ofSource` declares each name a source exports under a name of the source's own (`exportName`, `!`, the source's name, `%` and the name), naming its declaration, a name it exports and doesn't declare, one that arrived through a load among them, published as `nil`, which no destructure can take; a destructure, `{ %b: %a } = @"p"` or `{ % } = @"p"`, the load with the names it takes written after its path, loading the source where it stands and binding each name it takes in the document's scope (`Val.takes`, `Decls.takeNames`, `Decls.takeBinds`), wherever the destructure stands but in a list's element, where the ports differ (#518), so that a name taken meets a declaration of the same name; a name a destructure asks for that its source doesn't publish an `error`, used or not (`Decls.takesLeft`); rows lx0 on in `test/spec/def-path.tsv`, both ports answering as the definition does. A destructure a body or a source writes built on 2026-11-16: `Decls.takeSites`, the schema, each body, a body a source declares in that source, and the term of each source the document reads (`Decls.readSources`), `Decls.takeBindsIn` binding each name a site's destructures take in the scope of the source that writes it, and `Decls.takesLeft` reading every site, so that a body's destructure binds its names whether or not anything uses the body, and one that asks for a name its source doesn't publish makes the document an error even where nothing uses the body, as every declaration is read; rows lb0 on in `test/spec/def-path.tsv`, a source's own destructure from lb24 on, both ports' `vet` answering as the definition does, their evaluation accepting the unused body's ask (#805). Module imports built on 2026-11-17, by ruling 47: a load whose name is bare and whose first step holds a dot, or `alias:` and a name (`moduleRef`), names the source the calling program supplies for the import as written, a pin with it, and a `/`, so that the module's own loads read from the module's path (`loadPath`); a module the tools can't resolve is one the program supplies no source for, an error; rows lm0 on in `test/spec/def-path.tsv` over the projects of `test/spec/files`, `moddefs` among them, both ports answering as the definition does. A destructure over a term that isn't a load is a load call whose source isn't a string, which the reading never makes, so no verdict stands it (`Val.illFormed`), and rows from ds0 on of `test/spec/def-alias.tsv`, built on 2026-11-21, hold both ports to it, as they refuse it with `import_not_exported`: a map, a number, a name, a name taken under another and two names. The shorthand `{ %a %b }` is its reader's, the map that binds each name under its own key, and rows from sh0 on of `test/spec/def-alias.tsv`, built on 2026-11-21, hold both ports to reading it so: names apart by spaces or by commas, one alone, and a set under a key. `move` built on 2026-10-22: `move(p)` the call `pref` makes of the value the path reads (`Val.prefer`), and the source hidden where the document is read, `VetP` and `OutputP` meeting the placed schema with `hide(any)` at each path a `move` reads that names something (`Decls.withMoves`, `hideAt`, `Decls.prepared`), a path to nothing hiding nothing and staying an error, so that the document generates the value once, at its new place, and the data needn't supply the source, which still refuses data that disagrees; a path into a list hides nothing yet, where both ports drop the element from the list, as a marked element holds no position (decision 18), and a `move` of a value written in place hides nothing and reads as `pref`; a `move` in a body hides its source, used or not, `movedSrc` reads a rider around the path through, and `Val.stepsW` reads the path's steps in the root by the containers they meet, variables bound; rows mv0 on in `test/spec/def-path.tsv` and i34 in `test/spec/def-gen.tsv`, both ports answering as the definition does, but for data that sets the copy of a path under a rider, which splits them and #486 tracks. Which moves the reading makes is read too (`Decls.movesMade`): a `move` in an arm no selection takes, or in a template no member instantiates, hides nothing, as both ports keep its source, rows mv51 to mv59 and mv72 to mv80 of `test/spec/def-path.tsv`. The moves of the document read at its positions count among them from 2026-11-30 (#1065): a `move` of a member whose value a spread's template makes with `key()` waited in the roots read with no position, where the key is never placed, so it was never made and its source stayed; rows gm0 on of `test/spec/def-gaps.tsv`, with a marked scalar, a type met with its kind and a hidden choice at the root in rows gr5 to gr8, each written `null`, both ports answering as the definition does. Rests on P3 | rows over sets of documents, a runner mode that takes several sources, both ports agreeing |
| **P11**: links and relations (M) | **PARTIAL**: path values built on 2026-10-22: `Addr`, an address, where it starts and its steps as written, and `Data.addr`, an address as a datum, which JSON writes as its text and no JSON text reads back, so `vet` refuses the string that data writes for a path value, as both ports do; `Val.addr`, `path(p)`, admitting each address its own opens (`Addr.Opens`), so two meet by the prefix rule in the longer (`addrMeet`) and a prefix subsumes its extensions (`addr_le_addr`); and `Val.pathKind`, `path`, admitting every address and sharing no value with another kind; rows k0 on in `test/spec/def-gen.tsv`, `test/spec/def-verdict.tsv` and `test/spec/def-subsume.tsv`, both ports answering as the definition does, and a string constraint met with a path value, built on 2026-10-24 (decision 23): each address the value opens admitted by its spelling, rows ks0 on in `test/spec/def-gen.tsv` and `test/spec/def-verdict.tsv` holding addresses that pass, both ports answering as the definition does, and none holding one a constraint refuses, which both ports refuse by the one address the value spells where the definition reads `incomplete` (#474). `path` of a string built the same day: `Addr.ofText?`, address text read as both ports read it, `$.` and its steps from the root or dots and their steps from a relative start, each step one or more letters, digits, `_` or `-`, text with no start read from one dot and `$` alone addressing nothing; and `Fn.path` with `pathOf`, the address a string spells, through its riders, refused where the text spells none and for any other scalar and a container, a path value handed back as it is, waiting for anything else; rows k0 on in `test/spec/def-call.tsv`, both ports answering as the definition does. `refer` built on 2026-10-22: `Fn.refer`, read as the path kind, so a string where an address must be is an error, as both ports refuse it with `refer_address`; `Decls.withRefers`, each link's template met into the target its address names from where the link stands (`Addr.from`, `Val.putW`), its marks cleared (`Val.unmark`), the targets read in passes so that one link's template can make another link's target in either order (`Decls.referPasses`), a target that names nothing in the schema's own tree or climbs past the top making the schema `nil`, an error, as both ports refuse it with `refer_unresolved`, even where the data supplies it; the schema's links read where they're written, through maps, lists, meets and riders (`Val.refers`), and a body's at the body's own place, used or not, as both ports evaluate a body; rows rf0 on in `test/spec/def-path.tsv`, both ports answering as the definition does, and none holding a body's relative link used elsewhere, which both ports read a second time from the use site under `vet`, as #488 tracks. `rel` built on 2026-10-22: `Fn.rel`, read as the relation kind (`relKind`), an address or a list or map of relation kinds, declared for every document under a name no document can write (`relName`, `Decls.withRel`), so a string, a number or `true` where an address must be is an error and data that writes the addresses as strings is invalid, as both ports answer; each leaf of a relation's value a link (`Val.addrs`, `linkAddrs`), read by `Decls.withRefers` as a `refer` is, its address from the relation's own position, and the passes one for each address the links hold; rows rl0 on in `test/spec/def-path.tsv`, both ports answering as the definition does, and none holding a relative address at a leaf, which the ports read from different places, TypeScript and Go apart once containers nest (#492) and `eval` and `vet` apart even at one level (#493). A constraint met with `rel()` built on 2026-10-24 (decision 25): both ports meet it with the relation's value, and a spread over the value's addresses holds each leaf a later list brings as a link; rows rh0 on in `test/spec/def-path.tsv`, both ports answering as the definition does. Links read where they land built on 2026-10-22: at each position of the schema's normal form (`Val.positions`), the terms the schema writes there, through meets, riders, a map's member and spread, a list's element and spread, a generator's template, `each`'s or `pack`'s, and a path reference's target within a budget (`landing`), each `refer` and `rel` among them a link read at that position (`Val.landedLinks`), so that a link in a `type()` a path reference copies, in a spread's template or in a generator's template, reads where it lands, its relative address from there; rows ld0 on and lg0 on in `test/spec/def-path.tsv`, both ports answering as the definition does. A link's template read for its member and at its place built on 2026-10-23 (#497): each term a link's landing reaches carries the member a generator's template is read for and the place it lands at, which a reference's own path leaves where it was (`LinkItem`, `linkStep`), each template read there (`Decls.linksAt`), so a hole stands for the member and `key(n)` reads the link's own place, as both ports read a template where its link stands; a generator's template landing only at the instances it makes (`genSteps`); and the links that land in a body read in the body's own tree, through its generators, spreads and references (`Decls.bodyRoot`); rows lt0 on in `test/spec/def-path.tsv`, both ports answering as the definition does, and none holding a link a path reference copies whole, which both ports flow once, its template read at one copy's place that the document's order picks (#536). A link inside a disjunction or a selection reads in the arm the output takes, rows rf108 on and rf150 on, and a link in the template of a generator whose data another link's template makes reads as both ports read it, which no row holds yet. The graph atoms `inverse(k)` and `acyclic()` built on 2026-11-26: `spec/Aontu/Graph.lean` judges the edges generation writes once the document generates (decisions 72 and 73), with `Holds` for what each atom asks, `cyclicB_iff` for the cycle check, `vetG` for the verdict and `outputG` for the output, rows gj0 on of `test/spec/def-path.tsv`, and both ports answer as it does since #491 and #878. A scalar type by the convention of `path()`, with `semver` the first, built on 2026-12-09 (decision 137): `spec/Aontu/ScalarTypes.lean` holds `ScalarSpec`, one structure for every type, its name, its canonical text and an order on texts, reflexive, transitive and total, and `semver` its one instance, ordered by the precedence of semver.org's §11 over the text its grammar reads, the grammar being the host's (`Host.scalar`); its kind, its call, its values, its bounds, its order in `least`, `greatest` and `sort`, its text in `+`, `join` and `emit`, its output as that text, and the order between its terms are built, with rows sc0 and st0 on of `test/spec/def-call.tsv`, sb0 on of `test/spec/def-bounds.tsv`, st0 on of `test/spec/def-fragment.tsv`, sg0 on of `test/spec/def-gen.tsv`, sv0 on of `test/spec/def-verdict.tsv` and st0 on of `test/spec/def-subsume.tsv`, both ports agreeing. A value takes no output options but `custom` (decision 138). The types `date`, `time`, `datetime` and `duration` built on 2026-12-10 (decisions 152 and 153): four more instances of `ScalarSpec`, each canonical text computed by the definition from the fields the host reads in the text (`Host.reading`), a value of `time` or `datetime` in UTC and a duration as its months and seconds, and the order of durations, which places two only where one is no longer from every start (`spec/Aontu/Calendar.lean`), with rows tc0 and tx0 on of `test/spec/def-call.tsv`, tb0 and tm0 on of `test/spec/def-bounds.tsv`, tk0 on of `test/spec/def-fragment.tsv`, tg0 on of `test/spec/def-gen.tsv` and ts0 on of `test/spec/def-subsume.tsv`, both ports agreeing. The types `uuid`, `uri`, `ipv4`, `ipv6`, `email` and `bytes` built on 2026-12-16 (decisions 154 and 155): six more instances of `ScalarSpec`, each canonical text computed by the definition from a text the host's grammar reads, a URI by RFC 3986's normalisation on syntax alone and bytes read in the encoding a second argument names and written in base64, ordered by number, by bits, by code point and byte by byte, a value of `bytes` sized by its bytes, with rows ic0, ix0, bc0 and bx0 on of `test/spec/def-call.tsv`, ib0 and bb0 on of `test/spec/def-bounds.tsv`, ik0 and bk0 on of `test/spec/def-fragment.tsv`, ig0 on of `test/spec/def-gen.tsv` and is0 on of `test/spec/def-subsume.tsv`, both ports agreeing. A kind's word where a call takes a name built the same day (decision 156): refused, the name written in quotes, with rows nk0 on of `test/spec/def-call.tsv`, both ports agreeing. Not yet proved here: a relation in a spread's template, which the reading answers too slowly to prove. Still to build: the bundled vocabularies and the `aontu:` models, as documents of P10. Rests on P3 and P10, and on G4's design | rows for each, both ports agreeing |
| **P12**: grammars (S) | **PARTIAL**: `abnf` and `parse` built on 2026-10-22 over a host that parses: `Host.compiles`, which grammars an RFC 5234 compiler compiles, and `Host.tree`, the tree its parser builds of a string a grammar reads whole, none where it doesn't; `abnf(g)` the grammar's source where it compiles and refused where it doesn't (`abnfOf`); `parse(g, v)` the tree as data, refused for the empty string and a string the grammar doesn't read (`parseOf`); and `parse(g)` alone, `Val.grammar`, the constraint of the non-empty strings a grammar parses whole (`Judge.grammar`), admitting none where it doesn't compile, which the checker reads since the host's tree is a function; rows g0 on in `test/spec/def-call.tsv` over the oracle's host, which reads grammars of one rule of one literal (`oneLiteral`), both ports answering as the definition does. Not yet built: the tree is the host's whole, its shaping by a grammar's annotations among it, where the plan states the shaping over a raw parse the host supplies. Rests on P1's opaque predicates | rows for the shaping over parses the host supplies, both ports agreeing |

The phases from P8 on, drafted 2026-10-20, take the definition from
the value language to the whole of it, each placed after what it rests
on. The open items of P2 to P5 come before them: decisions 16 to 18
and 21 to 28, each ruled on 2026-10-23 and to be built as §7 records
it, and #403, a selection inside a recursive name's body. P1's last two
landed on 2026-11-21 (decisions 70 and 71), P2's `open()` was built on
2026-11-11 and 2026-11-12, and P5's order on two recursions of one
shape under different names on 2026-11-26.

Outside the definition by design, whatever phase lands: text, which is
the grammar's and each port's reader's (the lexical structure, the
canonical and formatted forms, the precedence of the operators); error
codes, where the verdict classes stand instead (decision 3 of §7);
JSON Schema's keywords (decision 2 of §2); the surfaces of the verbs,
the command line, the language server, the MCP server and the views;
and the registry and the network behind modules. Still deferred, each
with its reason: the strings a pattern or a grammar admits, `re`'s
pattern language and the grammars of `format` and `abnf` (large, and
opaque predicates serve meanwhile); and the canon and hash obligation
of §1, which waits on the marks of ruling 10.

## 7. Decisions: ruled and open

Each changes a rule. The first five were ruled on 2026-10-16, the
next three on 2026-10-19, seven more on 2026-10-20, two on 2026-10-21
and the rest on 2026-10-23, but decision 29, raised on 2026-10-24 and
ruled on 2026-10-25, decision 30, raised on 2026-10-25 and ruled on
2026-10-26, and decision 31, raised on 2026-10-26 and ruled on
2026-10-27. Each was raised by the phase that found it, and each stands here
until the phase that encodes it lands.

1. **The meaning of `%U = %U`.** Ruled 2026-10-16: ill-formed, an
   `error`. An alias admitted only through itself
   has no finite derivation under the least fixpoint, so it admits
   nothing; the greatest fixpoint would admit everything. Both ports
   answered `unify_cycle`, class `budget`, reaching the least-fixpoint
   verdict by running out of steps, until both came to refuse it before
   evaluation on 2026-11-20 (#354). The ruling follows decision 4 of
   §2: a document that names nothing but itself is a contradiction of
   the same kind as `integer & string`, and it follows from the cycle
   rule below.
2. **The alias-cycle rule, and the go/no-go.** Ruled 2026-10-16: the
   rule is adopted; P3 encodes it and proves it before P4 starts, and
   the measure of what it refuses among the bundled models, the use
   cases and the suite is P3's to report. Lean's kernel refuses a
   rule that mentions its own negation, so a trial schema cannot sit
   inside `Admits` as written; the layer above handles `not`, `when`
   and `nof`, and a map holding `nof(…)`, which the importer writes
   constantly, is not yet expressible. The fix is a language rule such
   as "every alias cycle passes through a key or an element, so a
   recursion consumes data": it makes `%T = not(%T)` ill-formed and
   lets the trial layer nest. If the rule fits aontu, Lean fits all of
   aontu; if P3 finds a document it must refuse that the language
   cannot do without, the ruling is reopened there. Measured
   2026-10-19 over every `.aontu` file of `aontu/` and `use-cases/` and
   every row of `test/spec/`: the rule refuses no model and no use
   case, and three documents of the suite, `%a = %a` and
   `%a = %b, %b = %a` in `test/spec/alias.tsv`, which the ports refuse
   already as `recursion_unexpanded` and `path_cycle`, and `%A = %A | 1`
   in `test/spec/recursion.tsv`, which the ports run as the second arm
   and `subsume` answers; the ruling stands. Encoded 2026-10-19, the
   first step of P4: refusal is the second answer of the one relation,
   `Judge`, so a trial schema reads the branches that refuse a value
   without a negation, and the alias-cycle rule is what keeps a trial
   that reads only by itself, `%T = nof(0, %T)`, an `error`. **Built in
   both ports 2026-11-20**: a check before evaluation, `aliasCycle` in
   `ts/src/cycle.ts` and `go/cycle.go`, refuses every name or path that
   reaches itself with no key and no element between as `path_cycle`,
   reading a term's references as `Val.unguardedRefs` does.
3. **Error codes.** The codes are append-only and the ports agree on
   them row by row. In the definition they would be a function from a
   refusal's shape to a code, which is a large table to prove anything
   about. Ruled 2026-10-16: out, with the verdict classes in.
4. **The record of a language change.** Ruled 2026-10-16: the Lean
   diff and the CHANGELOG, as §4 says, and no numbered log beside the
   ADRs; one is cheap to add later and expensive to backfill, so the
   ruling can be revisited without cost.
5. **The vet modes.** `--no-fill` and `--exact-numbers` change what
   `valid` means, so they are parameters of the definition rather than
   options of a CLI; the definition then states what the default mode
   admits that `--no-fill --exact-numbers` refuses. Ruled 2026-10-16:
   parameters.
6. **A path reads by declaration.** Ruled 2026-10-19: a path, `$.a.b`,
   reads as the term at its position in the document, data and all,
   and the definition reads it as a name declared from the root, the
   normal form of the schema met with the data, so that the expansion,
   the residuals, the checker and the alias-cycle rule carry paths as
   they carry names (`spec/Aontu/Paths.lean`). `Admits` keeps no path
   rule and no rule of it reads its root. Both ports resolve a path in
   the schema's own tree, through maps by key and lists by index and
   through nothing else, and a key the data alone supplies is no
   position: a path to nothing is an `error`, as it is in both ports.
   Where the two readings part, the position of an optional key the
   data leaves out, or of a kind the data meets, the ports agree with
   the declaration, `a?: integer, b: $.a` admitting `{"b": 1}`, and a
   root that is the data alone cannot say so.
7. **Cycles through paths.** Ruled 2026-10-19: a document that reads
   only by its own paths falls under the alias-cycle rule of decision
   2 and is an `error`: `a: $.b, b: $.a`, where both ports answer
   `path_cycle`, and `a: $.a`, where both answered `unify_cycle`, class
   invalid, until both came to refuse it before evaluation as
   `path_cycle` on 2026-11-20. A recursive position, `then?: $.schema.Step` inside `Step`, is
   a name that refers to itself through a key: a residual that expands
   against the data as far as the data goes, as a recursive alias does,
   and as both ports read it through a copy, `doc: $.schema.Step`. Met
   with data in its own place, both ports answered `unify_cycle` where
   the definition expands it, until 2026-11-20 (#357): the data at the
   target is part of what the path names, so every expansion copied it
   a level down, and the residual expanded against the copy without
   end. Both ports now mark what an expansion copies, and what its
   paths read, with its target (`copied` on a value), and a residual
   waits beside a copy unexpanded, so it unfolds only where the data
   reaches, as the definition's checker does. Until 2026-12-24 it
   dropped the copy, and `%x = {l?: {side: "l"} & %x}` took any `side`
   below the first level.
8. **Refusal at generation.** Raised 2026-10-19 by the trial rows of
   P4 and ruled the same day. Both ports try a container once its
   members have all arrived and answer `invalid` where the trial refuses
   it, `nof(min(1), {x: 1}, {y: 2})` against `{"z": 1}`, where the
   definition met the data as a term, the meet stood, no value was
   singled out, and the answer was `incomplete`; a scalar the two decide
   alike, at the meet. Ruled: `invalid` also where the meet, read whole,
   refuses the value it gives with its trials and sizes unread, each
   `nof`, `must`, `len` and `unique` as `any` (`Val.untried`,
   `RefusedAt`), which reads a default inside a container as the ports
   do, tried with the container, and a scalar default a trial refuses
   as yielding at the meet. `vet_invalid_not_instance` gave way to
   `vet_invalid_refuses`: `invalid` refuses the data as written or as
   filled, since a fill a trial refuses is `invalid` in both ports
   though the data as written may be an instance, as
   `{a?: 1} & nof(0, {a: 1})` against `{}` shows. The twenty-one ledger
   rows retired.
9. **A size against a container literal at the meet.** Raised
   2026-10-19 (#366). Both ports answer `error` for
   `len(max(1)) & {x: 1, y: 2}`, a literal too long for its size, and
   `invalid` for `len(2) & [1]`, one too short; the definition, which
   decides a scalar against a size at the meet but tries a container
   at generation (decision 8), answers `invalid` for both. One reading
   makes the ports' asymmetry a rule: a size a literal can never meet,
   however it grows, is a conflict of the schema, since members only
   accumulate. If that is the rule, the definition gains it at the meet
   and the page that states it; if not, the ports move. No generated
   row carries the case until it is ruled. **Ruled 2026-10-20: that is
   the rule.** A literal longer than its size allows is a conflict of
   the schema, an `error` at the meet, since members only accumulate; a
   literal short of its size is tried at generation and is `invalid`
   (decision 8). The definition gains the rule at the meet and the
   reference states it; the ports stand. A sealed literal short of its
   size, which cannot grow either, is a short literal under the same
   rule, `invalid`, as both ports answer (`len(2) & close([1])` and
   `len(3) & close({x: 1})`, measured 2026-10-20): the rule reads the
   length against the size, not whether the literal may grow. **Built
   2026-10-20** as `sizeClash` in `spec/Aontu/Verdict.lean`, one case of
   `Val.illFormed`: a meet holding `len(c)` and container literals is
   ill-formed where `c`'s upper half, its lower ends dropped and an
   exact size read as its upper end, refuses the count of the literals
   met, each position, required key and optional key whose value
   generates. Measuring both ports found what the rule reads: only the
   lower end waits, so an exclusion or a multiple the count breaks is a
   conflict at the meet too, `len(neq(2)) & {x: 1, y: 2}` an `error`
   though `{"x": 1, "y": 2, "z": 3}` would meet it, while
   `len(neq(2)) & {x: 1, y: 2} & {z: 3}` counts the three members of
   the literals met and is `valid`. The rule cannot live in the meet,
   whose computed form admits what the written one does
   (`admits_meet`), since `len(neq(2)) & {x: 1, y: 2}` admits a map of
   three members; an ill-formed term admits it too, as a preference
   clash does. The verdict fragment gains 48 rows, l0 on, which both
   ports answer as the definition does. A disjunctive size, which both
   ports refuse as an argument, is ill-formed since decision 16 was
   built on 2026-10-23, with rows of its own. Measured again on
   2026-10-23 (#529): both ports decide a size at the meet only once
   they can read the container's members, each one it requires a
   container or a value that generates, a marked member counting for
   nothing, so `len(1) & [1, integer]` waits while
   `len(1) & [1, {a: integer}]` is an `error`. They decide `unique()`
   and `contains`'s upper count there the same way, so
   `unique() & [1, 1]` is an `error` too, and they read the data's
   container so: `n: any, t: len(1)` against `{"t": [1, 2]}` is
   `invalid` in every mode, where the definition tried it at generation
   and answered `incomplete`. A clash in a disjunction's arm drops the
   arm, so `(len(1) & [1, 2]) | 3` stands. **Built 2026-10-23** as
   `meetClash` and `Val.staged` in `spec/Aontu/Verdict.lean`, in place
   of `sizeClash`: the verdict reads the normal form with each meet that
   clashes read as `nil`, an `error` in the schema and `invalid` in its
   meet with the data. The verdict fragment gains rows l129 to l239,
   which both ports answer as the definition does.
10. **The marks in the definition.** Raised 2026-10-19 by P5.
   `type()` and `hide()` are no terms of the definition, which holds
   semantics only (§1), yet the `gen` profile of `subsume` compares
   them, so its contract, `GenLe`, takes their agreement as a
   predicate the engines supply, as `Admits` takes the patterns
   through `host`. Either the marks enter the syntax, with what each
   decides stated, which the hash form's obligation in §1 asks for
   anyway, or the predicate stays, and the `gen` profile is held to
   the definition only through `defaults`. **Ruled 2026-10-20: the
   marks enter the syntax**, each a term with what it decides stated,
   entering as the riders do (decision 14), so that `GenLe` reads them
   from the terms and `gen` is held to the definition directly. **Built
   2026-10-21**: `type` and `hide` are riders in
   `spec/Aontu/Syntax.lean`, printed `type(v)` and `hide(v)` with no
   record, so a marked value judges as its value does and a mark rides
   every meet (`Val.hasMark`). What each decides is stated in
   `spec/Aontu/Output.lean`: a member of a map whose value carries a
   mark is left out of the output and still meets the data at its key,
   which `Output` reads by generating from the term's visible part
   (`Val.visible`), a marked member optional and holding anything, as is
   a map's marked spread, and ADR-007 holds of the visible part
   (`output_admits`). Without the fill, `vet` asks the data to be an
   instance of the schema's visible part, as both ports answer, a
   member that refuses its datum still making the meet dead. `GenLe`
   reads the marks from the terms (`MarksAgree`), and `hide_not_genLe`
   shows a mark changes the `gen` order alone. The verdict fragment
   gains 117 rows, h0 on, which both ports answer as the definition does
   but four, a mark that a key's second declaration carries where the
   first's value is the meet's answer, which both drop (#420);
   TypeScript alone drops a mark in a direct meet whose answer is the
   unmarked side (#419), so those cases wait outside the rows. The same
   day a reference came to copy a body without its marks, at every
   depth (`Val.unmark` in `Decls.env`), so what a body hides, the place
   that refers to it asks for, and a mark written at that place stays:
   the alias fragment gains 57 rows, n0 on, which both ports answer as
   the definition does. Then the seal: a reference to a name that is
   not recursive and whose body carries `type()` reads as
   the expansion met with a restriction (`Val.restrict` in
   `spec/Aontu/Alias.lean`), a sealed map declaring the keys the
   conjuncts' maps declare, each optional and restricted in turn, a
   sealed list the same by position, and `any` where no conjunct is a
   container, so the seal stops at a kind, a disjunction, a preference
   and a name; a
   selection among the conjuncts restricts as a selection on the same
   scrutinee and patterns, so the seal follows it to the result it
   makes. A recursive name takes none, as both ports read it. The alias
   fragment gains 141 rows more, o0 on, which both ports answer as the
   definition does. A marked list element is decision 18.
11. **The effective default under `defaults`.** Raised 2026-10-19
   by P5. `DefaultsLe` (`spec/Aontu/Profiles.lean`) holds the general
   side to every value the specific side singles out at a position, a
   literal's own value included, since replacing `{a: 1}` by
   `{a: integer}` leaves a document that generated before incomplete,
   which is the reason the reference gives for `compat_default_changed`.
   The reference's definition of an effective default, a preference's
   value or the lowest-ranked preference's, counts no literal, and both
   ports follow it: `kind-over-scalar` in `test/spec/subsume.tsv`
   answers `subsumes` for `integer` over `1` under the default profile,
   which `ProfileCorrect .defaults` refuses. Either the contract narrows
   to the terms that declare a default, or the ports and the page move.
   The generated rows run under `values` until it is ruled. **Ruled
   2026-10-20: the contract narrows.** Only a term that declares a
   default counts, as the reference's definition and both ports read
   it: `DefaultsLe` holds the general side to the default the specific
   side declares at a position, a literal's own value is no default,
   and `integer` over `1` subsumes under `defaults`, as
   `kind-over-scalar` answers. **Built 2026-10-20**: `Val.declaresDefault`
   in `spec/Aontu/Subsume.lean` holds of a preference and of a
   disjunction the rank rule picks a preferred arm of. Only where the
   specific side declares a default does `DefaultsLe` ask the general
   side to declare one, singling out the same value.
   `DefaultsLe.of_lit` proves that a literal below a value in the order
   is below it under `defaults` too. The `defaults` rows came on
   2026-10-21 with the procedure that decides `DefaultsLe`
   (`defaultsLe_of_walk`), rows f0 on of `test/spec/def-subsume.tsv`.
   **Built in both ports 2026-11-24 (#424):** each port's `defaults`
   walk reads a list by position as it reads a map by key, at each
   position both sides have, so `[number]` over `[*1 | number]` is
   `does_not_subsume` and row f269 left the ledger.
12. **A `does_not_subsume` with no witness.** Raised 2026-10-19
   (#375). Both ports answer `does_not_subsume` for `string` over
   `min("a")`, `above("")` and a pattern that cannot match `""`, where
   the order holds, under the reference's "folds toward
   `does_not_subsume`"; `SubsumeCorrect` allows `doesNotSubsume` only
   where the order fails, as the reference's own description of the
   verdict, a failing path as the witness, asks. Either the ports answer
   `undecided` where they cannot decide, or the contract weakens to the
   paragraph, under which a `subsume` that always answers
   `does_not_subsume` is correct. The definition recommends the first.
   **Ruled 2026-10-20: the first.** The ports answer `undecided` where
   they find no failing case, so that `does_not_subsume` always has a
   witness; the contract stands, and the reference's "folds toward
   `does_not_subsume`" changes with the ports. **Built 2026-10-20** in
   both ports. Where no rule decides a pair, the walk looks for a value
   the specific side admits and the general side refuses, and answers
   `undecided`, `sub_no_witness`, where it finds none. `string` covers
   a residual that refuses `""` and every path, and a residual covers
   `string` where nothing in it refuses a non-empty string, so two cases
   of #375, `string ⊒ min("a")` and `above("") ⊒ string`, become
   `subsumes`, and `string ⊒ format("email")`, which no probe fails,
   `undecided`. A length
   demand admits a string of its length (`len(2) ⊒ "xy"`), and a
   general spread compares nothing more on a sealed specific side, which
   retires the nine rows of #384. Building it found one more question.
   The ports read a string bound against a path's spelling, so
   `string ⊒ above("")` keeps a witness in them, `path(.x)`. The
   definition has no path values to say so, and P11 owes them.
13. **The key at a position.** Raised 2026-10-19 by P6. The
   importer writes `patternProperties` and `propertyNames` as a spread
   that holds each member to its key, `&: match(key(0), p, any, nil)`:
   `key(0)` answers the key the value sits under, and no term of the
   definition reads its own position, since `Judge` is given a value
   and a datum and nothing else. Either the syntax gains the position,
   a term `key` that a map's spread rule reads from the member it is
   tried on, as `Output` is given the root, or the importer writes the
   two keywords without it, which the forms the definition has cannot
   do for a pattern over keys. The definition recommends the first,
   narrowed to the key of the member a spread is tried on and no more
   of the path, which is all the importer asks and all the reference's
   `key(0)` answers there. **Ruled 2026-10-20: the first, narrowed** as
   recommended: a term `key` that a map's spread rule reads from the
   member it is tried on. **Built 2026-10-21** as the term `key` in
   `spec/Aontu/Syntax.lean`, printed `key(0)`, which `Val.atKey` reads
   as a string at the spread's own position, through `&`, the riders
   and the scrutinee of a `match`, where the importer writes it, and at
   no other. The map rule of `Judge` tries its spread on each member
   under the member's key, and the list rule on each element under its
   position, written as a string, `"0"` first, as both ports read
   `key(0)` in a list. A `key` no spread has read refuses every value,
   as a path left unread does, and a `match` on a literal judges as its
   first arm whose pattern admits the literal, else as its default,
   and refuses with neither. The checker carries the key
   (`checkWithKey_judge`). The meet gives a declared member the spread
   read under its key, with the selection made where the checker reads
   every pattern (`Val.selectNow`, `admits_selectNow`), and keeps two
   spreads that read the key as written, since no one term stands for
   both before a key is known. The order proves no pair whose spreads
   read it (`map_le_spread`, `list_le_spread`). The trial fragment gains
   66 rows, y0 on, which both ports answer as the definition does.
   `key` leaves `spec/forms-outside.tsv`, which is empty and bounded at
   zero, and P6 lands. `key()` at any other position, with its levels,
   is P9's.
14. **The riders.** Raised 2026-10-19 by P6. `meta(v, r)`,
   `deprecate(v)` and `ident(v, r)` ride a value and change no
   admission, which is why §6 defers them, yet the importer writes them
   around most of what it imports, so the check cannot read its output
   as the definition's without them. Either the three enter the syntax
   as forms whose judgement is their value's own, one transparent rule
   each and `Output` passing through them, so that a rider is a term
   the definition reads and says nothing about, or they stay outside
   and the check strips them before it reads, which trusts the
   stripping. The definition recommends the first: three constructors
   and three rules, and the marks of decision 10, `hide()` and
   `type()`, would enter the same way. Since 2026-10-20 the `meta()`
   and `ident()` records are maps of concrete data under any keys
   ([ADR-072](../ADR.md#adr-072--a-meta-record-is-open-metadata),
   [ADR-073](../ADR.md#adr-073--an-ident-record-is-open-declaration-metadata)),
   so the first carries a record as data and names none of its keys.
   **Ruled 2026-10-20: the first.** The three riders enter the syntax as
   transparent forms, one rule each, with `Output` passing through
   them, and the marks of decision 10 enter the same way. `ident()`
   keeps its place: it is a form only as the value of an alias
   declaration, or one term of the meet that is that value, and is
   ill-formed anywhere else, as both ports refuse it with `ident_place`
   (`test/spec/ident.tsv`), so its rule belongs to the declaration and
   not to a value. **Built 2026-10-20** as one form, not three: `ride`
   in `spec/Aontu/Syntax.lean`, with a `Rider` naming the call and a
   record, the members of a map of data, since the three differ in
   nothing a rule reads and both ports take no other record. One rule
   of `Judge` makes it judge as its value (`judge_ride_iff`), and `Gen`,
   the meet, the checker, the parent type, the expansion and the
   selections pass through it, as do a path, a declared default and the
   kind that gives a meet its parent, so a rider and its value are
   below each other (`ride_le_iff`, `le_ride_iff`). `Decls.env` reads a
   body without the `ident()` at its top or on a term of its top meet,
   keeping one inside it (`Val.unident`), and `Decls.identMisplaced`
   holds of one anywhere else. It reads the text, so a body no
   reference reads is held to the place too, as both ports answer. The
   alias fragment gains 51 rows, r0 on, which both ports answer as the
   definition does, and the path fragment 24, q0 on, which both answer
   so but q21 and q22: a path inside a rider's value to a member beside
   it leaves both `incomplete` (#416), where the ports move. The riders
   leave `spec/forms-outside.tsv`, whose bound falls from 4 to 1. The
   marks of decision 10 wait. **Built 2026-11-24** in both ports: the
   meet of a rider that waits with the data couldn't fold until the
   member the path reads was known, so each term now answers for that
   member itself, and a path reads through a seal that waits as it
   reads through a rider, which also ends #749, a sealed map whose
   member reads a member beside it. The two rows leave the ledger, its
   bound 59.
15. **The words `map` and `list`.** Raised 2026-10-19 by P6. The
   importer writes `map` for `type: object` with no other keyword and
   `list` for `type: array`. Both ports admit every map or every list
   under the word and single nothing out, `mapval_no_gen` for `a: map`
   where `a: {}` gives `{}`. The definition has `{}` and `[]`, the open
   empty containers, which admit the same data and are singled out as
   themselves, and no term that admits every map and is not. Either the
   two words enter the syntax as kinds beside `string` and `number`,
   which admit by kind and are not singled out, or the importer writes
   `{}` and `[]`, which changes what an imported `type: object`
   generates from an error to `{}`. The definition recommends the
   first, which states what both ports do. **Ruled 2026-10-20: the
   first.** `map` and `list` enter the syntax as kinds beside `string`
   and `number`, admitting by kind and singling nothing out. **Built
   2026-10-20** as `mapKind` and `listKind` in `spec/Aontu/Syntax.lean`,
   one rule each for admission and refusal, no `Output`, the checker's
   cases, and the order: each map below `map` and each list below
   `list` (`map_le_mapKind`, `list_le_listKind`), and each kind below
   the open empty container (`mapKind_le_open_map`,
   `listKind_le_open_list`), which `leDecF` decides. The first
   fragment's file gains 312 rows for the words, k0 on, and the ninth's
   60, m0 on, appended so that no row is renamed. Both ports answer
   every row as the definition does, after a fix the rows found: both
   put `{}` and `[]` outside `map` and `list`, though the open empty
   containers admit every map and every list. The words leave
   `spec/forms-outside.tsv`, whose bound falls from 6 to 4.
16. **A disjunctive size.** Raised 2026-10-20 by decision 9's rows
   (#413). Both ports refuse `len(1 | 3)` with `invalid-arg`, whatever
   it meets, where the definition's `len(c)` judges a size as any term
   `c` does, so `len(1 | 3)` admits `[1]` and `[1, 2, 3]`. The
   reference calls the argument "any integer-domain constraint", which
   does not say whether a disjunction of integers is one. Either the
   definition narrows `len` to a conjunction of bounds, exclusions and
   multiples, and reads any other size as ill-formed, as the ports
   answer, or the ports accept a disjunctive size, whose upper half at
   the meet is each arm's, as `Val.upperHalf` reads it. No generated
   row carries a disjunctive size until it is ruled.
   **Ruled 2026-10-23: the first.** `len` takes a conjunction of
   integers, bounds, exclusions and multiples. A size that holds a
   disjunction or a preference, `len(1 | 3)` or `len(*1)`, is
   ill-formed, an `error` whatever it meets, as both ports answer; the
   ports stand. A size outside the integer domain, such as `len(any)`
   or `len(string)`, admits nothing in both ports, as decision 28 has
   it. **Built 2026-10-23**: `Val.sizeIll` in `spec/Aontu/Verdict.lean`
   holds where a size's normal form still holds a choice, a disjunction
   or a preference, through `&` and the riders (`Val.choiceLeft`), and
   `Val.illFormed` reads such a size as ill-formed. A choice the meet
   or a dead arm settles to one arm is that arm, and arms written alike
   are one (`Val.sameArm`), as both ports read `len(1 & (1 | 3))` and
   `len(1 | 1)` as `len(1)`. Rows l57 to l128 hold it, and both ports
   answer every one as the definition does (#413).
17. **A declaration nothing reads.** Raised 2026-10-21 by decision 14's
   rows (#417). Both ports evaluate every alias declaration, at `$.%T`,
   whether or not anything refers to it, so `%T = 1 & 2` beside `v: 1`
   is an `error`, `scalar_value`, where the definition reads a document
   as the expansion of its term and never reads a body no reference
   reaches, so the document is `valid`. Only the names a body refers to
   (`Decls.Declares`), the alias-cycle rule (`Decls.Guarded`) and the
   place of an `ident()` (`Decls.identMisplaced`) read every body.
   Either the definition reads every declaration, so that a dead or
   ill-formed body is an `error` whether or not anything reads it, as
   both ports answer, or a declaration nothing reads means nothing and
   the ports stop evaluating it. The definition recommends the first,
   which states what both ports do and refuses a document whose author
   wrote a broken declaration. **Ruled 2026-10-23: the first.** The
   definition reads every declaration, so that a dead or ill-formed
   body is an `error` whether or not anything reads it; the ports
   stand. **Built 2026-10-23**: `Decls.bodyIll` in
   `spec/Aontu/Verdict.lean` reads each body where no place is yet
   (`Decls.readU`), as the name and as the body itself, each part that
   holds a hole or a `key(n)` read as `any` while it waits for the use
   that places it (`Val.unplaced`), so that a conflict beside one is
   read and a body that names one waits too, a waiting call or trial
   read as `nil` where an argument both ports read as written doesn't
   stand, a template's hole and `key(n)` its member's and an `emit`'s
   table its node's (`Val.waits`),
   and a name a source publishes waits for the destructure that takes
   it; and `Decls.illFormedR` makes the document an error where a body
   doesn't stand. Forty-four cases of the alias fragment hold it, and
   both ports answer every one as the definition does (#417). A name
   whose body waits makes a body that names it wait too, through a call
   and through another name, as `Decls.waitNames` reads them, while
   the name itself stays a name, so what its body fixes holds. A
   waiting `key(n)` is any string, since a key is text wherever it
   lands. A waiting call with another count of arguments than its
   function takes is `nil` by `Fn.takes`, as both ports read it from
   2026-11-02 (#426). Twelve
   more cases hold the first two, rows a342 to a377, and both ports
   answer each one as the definition does. Both ports read a waiting
   `key(n)` at the declaration's own name until 2026-11-24, when each
   moved to the definition's reading for a key that climbs out of its
   body (#528). One that reads a member inside the body they read as
   that member's key, where the definition reads any string, which #942
   tracks. Both skip a
   conflict met with a call that waits through a name, which #530
   tracks.
18. **A marked list element.** Raised 2026-10-21 by ruling 10's rows
   (#421). Both ports leave a `hide()` or `type()` element of a list out
   of the output, so `[1, hide(2), 3]` gives `[1, 3]`, and still hold
   each element to its position, so `[hide(1), 2]` admits `[1, 2]`
   without the fill and refuses `[2]`. No reading by position makes the
   output an instance (ADR-007, `output_admits`), and the reference
   states the omission for a member of a map alone. Either a mark on a
   list element decides nothing, and the element is generated and held
   to its value as any other, which the ports would follow, or the
   definition reads a marked element as no element and states what a
   list admits around it, which the ports' answers by position would
   have to follow too. The definition recommends the first, which
   keeps ADR-007 and leaves the marks a member's affair, and reads a
   list's elements so meanwhile (`Val.visible`); no generated row holds
   a marked list element until it is ruled. **Ruled 2026-10-23: the
   second.** A marked list element is no element: it holds no
   position, as an element that is absence holds none (decision 24),
   so that `[1, hide(2), 3]` is `[1, 3]` for the meet as for the
   output, and both ports' reading by position follows. **Built
   2026-10-24**: `resolveD` (`spec/Aontu/Verdict.lean`) drops an
   element whose normal form carries a mark of its own as it reads the
   list, as it drops absence, and reads each element after it at the
   index it takes (`resolveElems`), so a `key()` there reads that index,
   as both ports read it. The element is still read: a list whose
   marked element is a conflict, alone or met with the list's spread,
   is `nil` where it stands (`Decls.markClashes`), as both ports read
   the element before they drop it. A disjunction of one arm carries
   the arm's mark (`Val.hasMark`), so `a: hide(1) | 2 & 3` leaves `a`
   out of the output, as both ports do. The profile rows of the
   subsumption fragment judge each value as a document reads it, so
   `[hide(integer)]` over `[integer]` subsumes under `gen`. Rows hl0 on
   in `test/spec/def-verdict.tsv` and gl0 on in `test/spec/def-gen.tsv`.
   An `each` leaves out an instance that carries a mark of its own the
   same way, and is `nil` where such an instance is a conflict, as both
   ports read it (#626, 2026-11-04): rows x2253 on in
   `test/spec/def-call.tsv`. A name's copy of a list leaves a marked
   element out too (#943, 2026-11-24): `Val.unmark` had cleared the
   element's mark and kept the element, so `%T = [hide("h"), "k"]`
   read through `%T` was `["h", "k"]` where a path to the same list,
   and both ports through either, gave `["k"]`. It now keeps only the
   elements whose written term carries no mark (`standingOf` in
   `spec/Aontu/Names.lean`): rows n57 to n77 in
   `test/spec/def-alias.tsv`, which both ports answer as it does.
   Both ports move, each list compacting once its own elements are
   read, and answer every row as the definition does. A marked `nil`
   still holds its position in both, which #540 tracks.
19. **An optional member whose value generates an empty map or list.**
   Raised 2026-10-21 by P8's rows for the folds (#428). Both ports leave
   such a member out of the output, so `{a?: {}}` and
   `{a?: {b?: integer}}` give `{}`, and out of the members a fold
   reads, so `sum({a?: {}, b: 2})` is `2`, where the definition's
   `genFields` generates every optional member whose value generates
   anything the spread admits, so `{a?: {}}` gives `{"a": {}}`. The
   ports also split on a disjunction: TS keeps `{a?: *[] | [1]}` as
   `{"a": []}`, Go leaves it out. The reference says only that an
   unresolved optional key is dropped. Either an optional member is
   generated wherever its value generates something, as the definition
   reads it, and both ports drop their check, or an optional member
   whose value generates an empty map or list is absent, as Go answers
   throughout, and `genFields` states it. The definition recommends the
   second: an optional structure of optional members, unsupplied,
   leaves no empty container in the output, the output is still an
   instance (ADR-007) since the key is optional, and only TS's branch
   for a disjunction moves. **Ruled 2026-10-21: the second.** An
   optional member whose value generates an empty map or list is
   absent, as Go answers. **Built 2026-10-21**: `genFields` and
   `genFieldsWith` in `spec/Aontu/Output.lean` leave such a member out
   (`Data.emptyBag`), `Val.members` skips it and `Val.genCount` doesn't
   count it, so `{a?: {}}` and `{a?: *[] | [1]}` give `{}` and
   `len(max(1)) & {x: 1, y?: {}}` admits `{x: 1}`. TS drops a disjunction
   whose default is an empty container, as it drops any other optional
   member's. Rows g75 to g92, l48 to l56 and x1935 to x1958 hold it, and
   both ports answer every one as the definition does (#428).
20. **A replacement that names a missing group, where the text holds
   no match.** Raised 2026-10-21 by P8's rows for `rep` (#449). Both
   ports read the replacement as they write it for a match, so
   `rep("abc", "b", "$9")` is an error (`rep_sub`) and
   `rep("abc", "x", "$9")` is `"abc"`, and the same holds of a `$` that
   names nothing. The reference says such a `$` is refused rather than
   expanded to the empty string, which reads either way. Either the
   replacement is read at each match, as both ports read it and the
   definition reads it meanwhile (`expandSub` inside `replaceMatches`),
   or it is read against the pattern's groups before the text is
   scanned, so that the error does not depend on the text, which both
   ports and the definition would follow. The definition recommends the
   second: a replacement that names a group its pattern has not got is
   broken whatever text it meets, and a generator that runs clean on
   today's data and fails on tomorrow's is the failure `rep_sub` exists
   to close. **Ruled 2026-10-21: the second.** **Built 2026-10-21**:
   `Host` in `spec/Aontu/Admits.lean` gains `groups`, how many groups a
   pattern of the subset captures, which the engines count on its text,
   and `repOf` refuses a replacement that `subReads` in
   `spec/Aontu/Text.lean` doesn't read against that count before the
   text is scanned. Both ports read the replacement up front too, so
   `rep("abc", "x", "$9")` and `rep("", "a", "$1")` are `rep_sub` in
   both. Rows x1959 to x1994 hold it, and both ports answer every one as
   the definition does (#449).
21. **A hole its call's peer fills.** Raised 2026-10-22 by P9's next
   slice. Outside a template, both ports fill a call's hole from what
   the call meets, and the reference documents it ("the peer goes into
   the call and is not also a constraint on the way out"):
   `upper(_) & "a"` is `"A"`, `add(_, 1) & 2` is `3`,
   `[upper(_)] & ["a"]` is `["A"]`, a spread `&: upper(_)` writes each
   member upper case, and two holes meeting are `place_pair`. The two
   ports agree on all 26 shapes probed. That isn't a meet:
   `admits_meet_iff` in `spec/Aontu/Meet.lean` says `a & b` admits what
   both admit, and `upper(_) & "a"` admits only `"A"`, which `"a"`
   refuses. Nor is it associative: `upper(_) & "a" & "a"` is a conflict
   in both ports, since the first `"a"` fills the hole and the second
   meets `"A"`. And `vet`
   reads `upper(_)` as admitting anything, `v: 1` among it. Either the
   meet takes the fill as a rule of its own, giving up
   `admits_meet_iff` and the order on terms built from it, or the fill
   is a reading the document gets before its meets mean anything: a
   meet with a free hole on one side and none on the other reads as that
   side with the hole bound to the other, as a template is read for its
   member (`resolveD` with `b`), in the order the document groups it,
   and a hole alone admits every value, as it does now. The definition
   recommends the second, which keeps `&` a meet, matches both ports on
   every shape with one peer, `vet` included, and reuses the binding
   that `each` and `pack` already read. No generated row holds a hole
   outside a template until it is ruled. **Ruled 2026-10-23: the
   second.** The fill is a reading before the meets: a meet with a free
   hole on one side and none on the other reads as that side with the
   hole bound to the other, in the order the document groups it, and a
   hole alone admits every value, so that `&` stays a meet. The ports
   stand where a call meets one peer, and move where it meets more,
   reading the conjunction as it groups rather than as it's written,
   which #512 tracks.

   Probed again on 2026-10-23, both ports read a conjunction that holds
   such a call in the order it's written, and parentheses change
   nothing, so `upper(_) & ("a" & "a")` is a conflict too. A call
   written after a peer takes that peer and meets the rest with its
   output. Written first, a call on a scalar takes the next conjunct and
   meets the rest, while a generator takes every later conjunct into its
   data. So `each(_, upper(_)) & ["a"] & ["A"]` is an error where
   `["a"] & each(_, upper(_)) & ["A"]` is `["A"]`, and `vet`, which
   meets the data last, reads `o: each(_, {v: _}) & ["a"]` against
   `{"o": [{"v": "a"}]}` as `invalid`, which #512 tracks. The
   recommendation reads a conjunction as it groups, so it parts from
   both ports wherever a call meets more than one peer. A call over a bag whose hole a peer fills,
   `sum(_) & [1, 2]`, is `3` in Go and was never generated in TypeScript
   (#511), so a row could hold no such call either. **Ported 2026-11-01
   (#511):** TypeScript's staged calls, `sum`, `least`, `greatest`,
   `sort`, `pick` and `join`, wait on a hole their peer fills, as Go's
   do and as its own generators do, so both ports make
   `sum(_) & [1, 2]`; rows dv201 on and hv381 on, 13 cases in each mode,
   both ports answering every row as the definition does. Where the
   data meets such a call beside a peer, `v: sum(_) & [1, 2]` against
   `v: 3`, both ports read the conjunction in the order #512 records and
   answer `invalid`, so no row holds that.

   **Built 2026-10-24** in the definition: `Val.filled` in
   `spec/Aontu/Verdict.lean` reads the meets beneath a meet first, and
   then a meet with one side waiting on a hole (`Val.fillable`) and the
   other not as the waiting side with the hole bound to the other
   (`Val.bindHole`). `Decls.readR` and `Decls.readU` read it before
   `resolveD`, so that every reading of a document fills its holes
   first, and `filled_checkableA` keeps a document the checker can
   read. The fill reads every form but where a hole is bound, a
   generator's template, an `emit`'s table and a `filter`'s condition,
   so that a meet in a `match`'s scrutinee, pattern, result or
   default, a `filter`'s source, a size or a trial is filled too, a
   review finding on the first cut. A side waits on a hole when it's the hole, or a call over one
   through its arguments or a rider. A generator waits through its data
   alone, since its template binds its holes to each member, and a
   container waits on no hole of its members, since filling it whole
   would hand the call the container. Rows hv0 on of
   `test/spec/def-call.tsv`, 26 cases in each of the three modes: a call
   on a string and on a number, written before its peer and after it,
   over a call, and with a second peer the document groups after the
   first; the hole alone; and, where the data leaves the member out so
   that the fill supplies it, a generator over a list on either side, a
   fill inside a map and a list, and a second peer that refuses the
   output; and a fill in a `match`'s result and in its default. Both
   ports answer every row as the definition does. Four shapes stayed out
   of the rows. A meet in a `match`'s scrutinee or pattern, in `len` or
   in `must`, which neither port filled, and in `contains`, `rest`,
   `when` or `nof`, which Go didn't fill (#549). **Ported 2026-11-01
   (#549):** a meet whose terms fold into one value is done when that
   value is, in both ports, so a size or a trial over such a meet
   settles; rows hv411 on, 13 cases in each mode, both ports answering
   every row as the definition does. A hole in a spread's
   template, `{&: upper(_)} & {a: "x"}`, which both ports fill at each
   member the spread meets, once, and the definition leaves unfilled. A
   call that meets more than one
   peer, where the ports read the conjunction as it's written (#512).
   And a call over a hole no peer in the document fills, which the data
   fills, as decision 29 rules, built later the same day.

   On 2026-10-25 the fill reached a container's members: two maps or two
   lists met are met member by member, by key or by position
   (`Val.fillMeet`, `fillFields`, `fillElems`), so that a member's hole
   is filled from the member it meets, nested containers in turn. The
   peer a hole takes is spent, read as `any`, and each container is kept
   whole, so a seal, a spread and a member one side lacks stand.
   `fillMeet_checkableA` keeps the two sides readable. Rows hv78 on, 11
   cases in each mode: a list on either side, a map with a member the
   peer lacks, two members, a nested map, a list longer than the other
   on either side, a member pair that both wait, an error, and a second
   peer. Both ports answer every row as the definition does.

   The same day the container fill read through meets and riders: each
   side reads through its own, in turn, and finds the other's member
   through the other's (`Val.memberAt`, `Val.putMember`, `Val.elemAt`,
   `Val.putElem`), so `({a: upper(_)} & {b: 1}) & {a: "x"}` fills `a`.
   Rows hv111 on, 6 cases in each mode: a meet of maps on either side
   and on both, a member pair across a meet, a list whose inner meet
   fills its hole first, an error, and a nested list. Both ports answer
   every row as the definition does. Neither port reads through a rider
   or a mark around a container, and both read
   `meta({a: upper(_)}, {d: 1}) & {a: "x"}` as an error (#552), so no
   row holds one.

   The review of #551 found three more shapes. A key declared more than
   once, which both ports read as one meet in the order it's written,
   in the peer and in the map itself, so `v: upper(_)` beside `v: "a"`
   is `"A"`. A marked list element, which holds no position. And a
   seal, which both ports read as a call over the hole, binding the
   whole peer to it, as they read a rider or a mark around a container.
   The first two were built the same day. `Val.filled` merges a key's
   declarations in one map into one, as the engines do: met in the
   order they're written and optional only where each is (`joinFields`).
   So a map the definition reads declares each key once, and one that
   declared a key twice, which generated nothing before, generates. The
   peer's member under a key is the meet of its declarations
   (`declsAt`), and a spent peer is written `any` at each later one
   (`putField`). A list's elements are paired among those that stand
   (`standingAt`, `setStanding`). Rows hv129 on, 13 cases in each mode,
   and both ports answer every row as the definition does. A list whose
   one hole no peer element fills, `[upper(_)] & [hide("a")]`, is left
   out here: the data fills it, by decision 29, which the dv rows hold.
   The seal stays as the definition reads it, part of its container,
   with the riders and marks (#552). An element that reads as absence
   only once a path is read, `[upper(_)] & [maybe($.nope), "b"]`, holds
   its position for the fill, where both ports skip it. **Ported
   2026-11-01 (#552):** both ports read a rider, a mark or a seal around
   a container through, so the peer meets the container member by
   member, through riders around riders, and a seal still refuses a key
   the peer adds; rows hv330 on and dt246 on, 16 cases in each mode,
   both ports answering every row as the definition does. **Ported
   2026-11-01 (#553):** both ports read a call as waiting on no hole a
   container argument holds, and bind its peer only to the holes it
   waits on, as `Val.fillable` and `Val.bindHole` do, so Go no longer
   fills `sum([_, 1]) & 3`; a rider's record is such an argument; rows
   hv366 on, 5 cases in each mode, both ports answering every row as the
   definition does. **Ported
   2026-11-01 (#570):** both ports join two lists with `+` whatever
   their elements hold, and read a `+` as waiting only on a hole among
   its operands, binding its peer there alone, as `plusOf`,
   `Val.fillable` and `Val.bindHole` do; rows hv450 on, 6 cases in each
   mode, both ports answering every row as the definition does.
   **Built 2026-11-01 (#576):** the fill joins a `+` over two lists
   written as lists before it meets them (`joinedArgs`), so a call over a
   hole in an operand list is filled from its member, as both ports fill
   it; rows hv468 on, 9 cases in each mode, both ports answering every
   row as the definition does. The fill keeps a `+` whose right list
   holds a `key(n)` as written, its index read where it's written, so a
   call over a hole beside it stays open in the definition, where both
   ports fill it (#578), and a `+` over a list with a spread, which
   meets the list's elements before the join. **Ported 2026-11-02
   (#581):** a call over a container that holds a hole is one the
   reading can't make, so `Val.illFormed` reads it as an error, and both
   ports fail it as `place_container` once its arguments settle: each
   marks, as it parses a call made from its arguments' values, the holes
   its container arguments hold, and fails the call at the settle pass
   where it waits on no hole of its own and its arguments are settled
   but for those holes, a `join` from its separator on, as a `join` over
   a list that holds a hole stands; rows dh0 on, 55 cases in each mode,
   both ports answering every row as the definition does. `super`,
   `pref`, `move`, `refer`, `rel` and `min` over a container that holds
   a hole wait in both ports, where the definition reads through them
   (#584). **Built 2026-11-03 (#585, #587):** a hole a path names is the
   data's to fill, as the data writes the place the path names, so the
   verdict reads the schema with each call that computes from its
   arguments' values (`Fn.computes`) and waits only through a path
   whose body holds a hole and no `key(n)` (`Decls.dataNames`) as
   waiting for the data (`Val.dataRead`, `Decls.dataS`), both where it
   asks whether the schema stands (`Decls.illFormedR`) and where it asks
   whether the data leaves a call unmade (`Val.fails`), as both ports
   read it: `sum($.x)` beside `x: [_, 1]` is `valid` against data that
   fills `x` and `incomplete` against data that doesn't. A `join` that
   waits on no hole of its own and whose separator is a list or a map
   that holds a hole doesn't stand (`joinSepHeld`), as both ports read
   it, whether its list holds one or not. Rows dp0 on, 11 cases in each
   mode, and two more `join` cases in rows dh0 on, both ports answering
   every row as the definition does. A call over a list that holds a
   written hole beside a path to one is an error in the definition and
   `invalid` in both ports, which fail it only once the data fills the
   path's hole (#589). **Ported 2026-11-03 (#584, #589):** both ports
   fail a call made from its arguments' values over a held hole that no
   meet reaches, under lists, maps and calls alone, at the settle pass
   whatever else it still waits on, so `v: sum([_, $.h])` beside `h: _`
   is an error, rows dp33 on. `super`, `pref`, `refer` and `rel` read a
   list or a map that holds only holes beyond its settled members as
   that container at the settle pass, and `move` follows `pref`; a bound
   holds the holes of its list or map argument as a call does, reads
   such a container as outside its domain, and `neq` fails on a held
   hole among its values; rows dr0 on, 19 cases in each mode, both ports
   answering every row as the definition does. `rel` over any template
   against a list is `invalid` in both ports but against the empty
   list, as the definition reads it with the relation kind declared,
   rows rl84 on; #594 read it without. **Ported 2026-11-04 (#595):**
   `super` over a list or a map that holds a call waiting on its own
   hole reads the call as any, as `Val.super` reads a call it can't
   make, and makes the container at the settle pass, rows dr57 on, 16
   cases in each mode, both ports answering every row as the definition
   does. **Ported 2026-11-04 (#604):** `pref` over such a list or map
   reads the call as `pref` of itself, as `Val.prefer` does, rows pf96
   on, 14 cases in each mode, both ports answering every row as the
   definition does.

   A spread whose template waits on a hole was built next. It fills
   each member it meets, once: its own map's or list's members in
   `Val.filled` (`spreadFields`, `spreadItems`), a peer's members
   (`spreadOnto`, `spreadOntoAt`), and a peer's spread the map's own
   (`spreadFrom`, `spreadFromAt`, since read in `fillFields` and
   `fillElems` through `peerFill`). The member reads as the template with
   the hole bound to it (`Val.spreadMeet`), and the spread then reads the
   key as `any`, a selection on the key (`spreadWith`), so a later meet's
   member under that key meets the filled value, and a key a later meet
   brings is filled in turn. List elements are read by the positions
   they hold among those that stand. Rows hv168 on, 20 cases in each
   mode, and both ports answer every row as the definition does. A
   template that holds its hole inside a container, `{&: {n: upper(_)}}`,
   fills member by member, built later the same day: the template meets
   each member through `Val.fillMeet` itself, read inside the spread so
   that the recursion stays structural (`Val.holdsFill`, `heldOnto`,
   `heldFields`, `Val.heldAt`, since `Val.tmplAt`), a member that is a disjunction met arm
   by arm (`fillWith`), rows hv228 on, 24 cases in each mode, both ports
   answering as the definition does. Both ports filled a map
   spread's container template again each time a later meet reached the
   member (#556), and Go's `vet` read that as a conflict between the
   template and itself (#557), so the rows held only shapes where
   filling once and filling again agree. **Ported 2026-11-01 (#556):**
   a map's member that the spread has met keeps the spread's mark
   through a later meet, as a list's element already did, so both ports
   fill it once and Go's `vet` no longer splits; rows hv384 on, 9 cases
   in each mode, both ports answering every row as the definition does. A spread whose template is the
   hole itself, `{&: _}`, is out of the rows: both ports meet the
   template after the member, as they read `1 & _`, and refuse it
   (#512). `{&: upper(_)} & ({a: "x"} & {a: "x"})` is
   out of the rows, since the definition reads the peer's meet first, as
   the document groups it, and both ports read the conjunction as it's
   written (#512). Two spreads that both wait on a hole are out too:
   both ports read them as one where their templates are alike, so
   `({&: add(_, 1)} & {a: 1}) & {&: add(_, 1)}` gives `a: 2`, and as
   `place_pair` where they differ, while the definition fills a member
   from each; reading them as one needs an equality of templates the
   definition has no use for elsewhere. A selection on the key whose
   arms aren't the filled keys' literals, `match(key(0), string, any,
   upper(_))`, is no spread the fill has made (`Val.filledArm`).

   **Superseded 2026-11-10 by ruling 34**, which reads `&` as a meet
   everywhere and a hole that nothing binds as an error.

22. **A path into a generator's output.** Raised 2026-10-22 by P9's
   `key(n)` slice. Both ports read a key a path reaches where the path
   lands, so `a: {x: key()}` and `b: $.a` give `b: {x: "b"}`, and a
   path to a generator rereads its template's keys the same way:
   `a: pack(["x"], {n: key(2)})` and `b: $.a` give `"b"` at `b.x.n`.
   A path into the generator's output, though, finds the keys the
   generator wrote: `x: pack(["a"], {n: key()})` and `y: $.x.a` give
   `y: {n: "a"}`, not `"y"`, and with `key(2)` and `y: z: $.x.a` the
   answer is `"x"`, not `"y"`. The reference says a key doesn't survive
   a reference, rereading at the referring site, and that generated
   children are ordinary children. Either every path rereads its keys
   where it lands, a generator's output included, as the definition
   reads it, since the roots paths read place nothing (`Decls.readU`),
   and both ports move for a path into generated output; or a
   generator's output holds the keys it wrote, as both ports answer,
   and the definition reads a template's keys at expansion in the root
   too, while a path to the generator itself still rereads them, which
   needs the root to tell a generator's position from its output's. The
   definition recommends the first: one rule for every path, which the
   reference already states, where the second makes a path's answer
   depend on whether its target came from a generator, which the
   referring document can't see. No generated row holds a path into a
   generator's output until it is ruled. **Ruled 2026-10-23: the
   first.** Every path rereads its keys where it lands, a generator's
   output included, and both ports move for a path into generated
   output, and for a path that lands above its target, whose `key()`
   they read wrong too: `y: $.x.a` over `x: {a: {n: key()}}` gives
   `"n"` at `y.n`, not `"y"`. #520 tracks both. **Built 2026-11-24** in
   both ports: a resolved key keeps its call as written, as a relative
   path does under ruling 26, so each copy reads it again where it
   stands, a path into a generator's output among them. Rows
   `key-reread-into-pack-output` on of `test/spec/gen-key.tsv`.
23. **A string constraint met with a path value.** Raised 2026-10-22 by
   P11's first slice (#474). ADR-016 gives a path value two rules. Two
   paths meet by the prefix rule, so `path($.a) & path($.a.b)` is
   `path($.a.b)` and `path($.a)` subsumes `path($.a.b)`: the definition
   reads `path($.a)` as every address `$.a` opens (`Judge.addr`), which
   the meet and the order both need. And a string constraint, `min`,
   `max`, `above`, `below`, `len`, `re` or `format`, reads a path value's
   spelling, `neq` taking path values as its ends. Both ports read the
   one address the value spells, where the two meet, so the answer
   depends on the order of the meets:
   `above("$.a") & path($.a) & path($.a.b)` refuses where
   `path($.a.b) & path($.a) & above("$.a")` is `"$.a.b"`,
   `{x: len(5) & path($.a)} & {x: path($.a.b)}` refuses where the flat
   meet is `"$.a.b"`, and `path($.a) & path($.a.b) & neq(path($.a))`
   refuses where `neq(path($.a)) & path($.a.b)` is `"$.a.b"`. No
   reading by admission gives both answers of a pair. Either a string
   constraint holds of each address a path value admits, by that
   address's spelling, so that `above("$.a") & path($.a)` is the
   addresses strictly under `$.a`, which generate nothing until a
   longer path arrives, and every order of the meets answers alike,
   which both ports would follow by holding such a constraint until the
   path is settled; or a string constraint admits no address, as
   `string` admits none, so that `len(3) & path($.a)` is `nil`, giving
   up the spelling ADR-016 grants and the rows of `test/spec/path.tsv`
   that read it. The definition recommends the first, which keeps the
   spelling and makes `&` a meet again, at the price of `incomplete`
   rather than `error` where a constraint asks more of a path than it
   spells yet. Meanwhile the definition reads the second, since no
   string constraint admits an address, and no generated row meets a
   path value with one. **Ruled 2026-10-23: the first.** A string
   constraint holds of each address a path value admits, by that
   address's spelling, so that every order of the meets answers alike;
   both ports hold such a constraint until the path settles, and where
   it asks more of a path than the path spells yet the answer is
   `incomplete`. **Ruled 2026-10-24, where no address satisfies the
   constraint**: an address a string constraint refuses reads
   `incomplete`, whether or not a longer one could pass. So
   `re("^y$") & path($.a)` and `max("$.a") & path($.b)`, which no
   address under the path satisfies, read `incomplete` too, where both
   ports answer `error`, and the definition needs no test of whether
   some address under the path satisfies the constraint, which an
   opaque pattern couldn't give. **Ruled 2026-10-24, for a trial**: a
   trial over a path value that refuses the address the value spells,
   `must`, `nof` or `when`, reads `incomplete` too, where decision 8
   reads a trial's refusal at generation as `invalid`: the schema
   writes the address, so no data can be at fault. So
   `path($.a) & must(len(5))` is `incomplete`, where both ports answer
   `invalid`, and `must`'s message is never reported for an address.
   **Built in the definition 2026-10-24**: `Judge` admits an address
   under `min`, `max`, `above` and `below` with a string end, `len`,
   `re` and `format` by its spelling (`minAddr` and its kin in
   `spec/Aontu/Admits.lean`, and `Data.size` of an address its
   spelling's length), so the meet of a path value with one admits
   each address the value opens whose spelling passes, and generates
   the value's own where it passes. `Val.untried` leaves a size and a
   trial unread on a map or a list only (`Val.onLeaves` in
   `spec/Aontu/Verdict.lean`), so a refusal at generation never falls
   on an address, and each refused address reads `incomplete`. Rows
   ks0 on of `test/spec/def-gen.tsv` and `test/spec/def-verdict.tsv`
   hold addresses that pass, both ports answering as the definition
   does. Both ports still read the one address the value spells when
   the two meet and refuse it where it doesn't pass, where the
   definition reads `incomplete`, so no row holds a refused address
   until they hold the constraint as the ruling has them do (#474).
   `neq` with path values as its ends isn't held yet.

24. **A list element that is absence.** Raised 2026-10-22 by P10's
   third slice (#479). ADR-034 drops absence from a list without
   leaving a hole, and ADR-007 makes what evaluation singles out an
   instance of the schema. Both ports hold an absent element at its
   position while the list meets another and drop it from the output
   only, so `a: [maybe($.gone), "a", 2]` evaluates to
   `{"a": ["a", 2]}`, which `vet` refuses against the same schema
   (`$.a.1: scalar_kind`) while it admits `{"a": [7, "a", 2]}`, and
   `[1, maybe($.gone), 2] & [1, 5, 2]` is `[1, 5, 2]`. No reading
   keeps all three of an output with no hole, a meet by position and
   an output that is an instance. Either a list holds no position for
   an element that is absence, read before the list meets anything, so
   that `[maybe($.gone), "a", 2]` is `["a", 2]` for the meet as for the
   output, `vet` admits `["a", 2]` and refuses `[7, "a", 2]`, and
   ADR-007 holds as stated; or the element keeps its position for the
   meet and only the output drops it, as both ports do, and ADR-007
   holds only of a list whose absent elements come last. The
   definition recommends the first and reads it meanwhile: `resolveD`
   drops the element as it reads the list. No generated row holds an
   absent element before another. A link after an absent element,
   `[maybe($.gone), rel(t) & [path($.a)]]`, is read at the index the
   document writes it at, which the dropped element shifts, so its
   template flows nowhere where both ports flow it (#494's review); the
   ruling settles that too. **Ruled 2026-10-23: the first.** A list
   holds no position for an element that is absence, as the definition
   reads it, and both ports move, a link after an absent element among
   what they read at the index the element leaves. **Built
   2026-10-24** in both ports: each drops an element that is absence
   before the list meets anything, and two lists pair by position only
   once each knows which of its elements stand, so
   `[1, maybe($.gone), 2] & [1, 5, 2]` is a conflict and
   `[maybe($.gone), "a", 2]` admits `["a", 2]`. Rows la0 on in
   `test/spec/def-path.tsv`. A `key()` after an absent element still
   reads the index the document writes in both ports, where the
   definition reads the index the element takes, which #539 tracks.
   A link after an absent or a marked element lands at the index its
   element takes (`Decls.holdsPlace`), as both ports read it.
   A map keeps the key, so there the rule sits in the meet: where it
   folds the spread into each member, it leaves alone a member that is
   absence on its own (`underSpread`, #1008). **Built 2026-11-26.** The
   template applies to no member that is absence, however the absence
   is made, and both ports hold it back from a call, a sum, a mark or a
   meet over a `maybe` as they did from the `maybe` itself. Rows ab0 on
   in `test/spec/def-path.tsv`. A path's copy of an absence under a
   template is #1010, where `vet` and generation differ in both ports.

25. **A constraint met with `rel()` before its value.** Raised
   2026-10-22 by P11's fourth slice (#496). Both ports hold a
   constraint that meets `rel()` before the relation's value arrives
   and meet it with each leaf once the value does, so
   `rel() & path & [path($.a)]` generates `["$.a"]` where
   `rel() & ([path($.a)] & path)` refuses, `path` meeting the list
   before the relation does, and `len` held the same way meets the
   list, not each leaf. No meet gives both answers of the pair. Either
   a constraint met with `rel()` meets the relation's value as any meet
   does, so that `rel() & path & [path($.a)]` is `nil`, as
   `path & [path($.a)]` is, and an author constrains each leaf with a
   spread, `[&: re("sa$")]`, which holds every element in any grouping;
   or `rel()` holds what meets it for its leaves, which a list met with
   a constraint first would have to wait for. The definition recommends
   the first and reads it meanwhile, and no generated row meets `rel()`
   with a constraint before its value. **Ruled 2026-10-23: the
   first.** A constraint met with `rel()` meets the relation's value as
   any meet does, as the definition reads it, and both ports move.
   **Built 2026-10-24**: both ports meet the constraint with the
   relation's value, the list or map of addresses, where they met it
   with each leaf (`RelVal` in `ts/src/val/ReferFuncVal.ts` and
   `go/refer.go`), so `rel() & re("sa$") & [path($.sa)]` is an error,
   as `re("sa$") & [path($.sa)]` is. A spread the value writes that
   holds addresses alone now holds each leaf's link beside it, so a
   leaf a later list brings is a link and the template flows into its
   target, as the definition reads every leaf of the value; before,
   both ports left such a leaf unlinked. Rows rh0 on of
   `test/spec/def-path.tsv`, and the shared rows of `test/spec/rel.tsv`
   that read a held `re()` at each leaf now write it in the spread. A
   spread that can hold a container keeps a later element unlinked in
   both ports, where the definition links every leaf of the value
   (#542).
26. **A relative path that a copy holds.** Raised 2026-10-23 by P3's
   alias bodies (#504). Both ports read a relative path inside a body
   that an alias or a path reference copies either where it's written
   or where the copy stands, by the order the document writes them.
   Evaluating `x: 1` and `a: {x: 2, b: %T}` with `%T = {v: ..x}` gives
   `a.b.v` 1, read at `$.%T`, where the alias is written before `a`,
   and 2, read at `a.b`, where it's written after; a path reference's
   copy reads the same way, so `c: {x: 3, d: $.a.b}` with `a.b`
   holding `v: ..x` gives `c.d.v` 2 or 3. `vet` reads an alias's body
   at the use in either order, so it refuses the output `aontu`
   generates for the first file, and the two ports split on a call in
   the body. Both ports read a body at its own place too, used or not,
   so a path that names nothing there is an error whatever each use
   reads, and a body that's itself a relative path, `%T = .x`, reads
   there in every order. No order-independent reading gives every
   answer. Either a relative path reads only where it's written and a
   copy copies its value, which is what evaluation answers where the
   alias or the target is written first; or a copy is a destination,
   as ADR-025 has a reference's copy, and reads each relative path
   again where it stands, which is what `vet` answers for an alias's
   body, and what the definition already does for `key()` and for the
   templates of spreads and generators, at the cost of reading
   `%T = .x` at each use too. The definition recommends the second, the
   one ADR-025 states and its templates follow, and reads the first
   meanwhile, as it did before the question arose; the generated rows
   hold only what both ports answer alike in every order. **Ruled
   2026-10-23: the second.** A copy is a destination: it reads each
   relative path again where it stands, as ADR-025 has a reference's
   copy, `%T = .x` at each use among them; the definition and both
   ports move.

   **Built for a name's uses 2026-11-10.** A use of a name whose body
   writes a relative path reads a copy of the body, placed where the
   use stands and declared under a name no document writes
   (`Decls.copies`, `useName`); the body still reads at its own place
   too, where it must stand. Rows cd0 to cd20 and cdl0 to cdl20 of
   `test/spec/def-path.tsv` hold it in both orders, as both ports'
   `vet` reads a use; rows j54 to j59 and jl15 to jl20, a body that is
   itself a relative path, move to the use and stand in the ledger,
   since both ports read such a body at its own place (#504).

   **Built for a recursion 2026-11-13.** A use of a recursive name
   whose body reads its own place reads as a copy of the body placed
   where it stands, at each level the data writes at or the document
   writes something besides the use (`Decls.reachesAt`), and as the
   body at its own place below that, where no member stands. So with
   `%T = {x: integer, y: .x, b?: %T}` and `a: %T`, `a.b.y` reads
   `a.b.x`, and `..w` in the body reads `a.w` at `a.b`. Both ports'
   `vet` reads every level so; their evaluation reads the levels below
   the first at the body's own place, which breaks ADR-007 (#765).
   Rows rr0 to rr38 of `test/spec/def-path.tsv` hold it. A path
   reference inside its own place stays as written, as below.

   **Built for a path reference's copy 2026-11-10.** A path reference
   to a place whose terms read their own place (`Decls.relTarget`) reads
   a copy of what the document writes there, through names and other
   path references (`Decls.written`), placed where the reference stands
   (`Decls.copies`, `refUse`). What the data writes at the place meets
   the copy too (`dataLit`), since `vet(S, D)` asks what `eval(S ∪ D)`
   asks (ADR-007). So data that sets a member of the place that a
   relative path reads differently at the copy is refused, the output
   evaluation generates among it. A place holding a template read at
   each member stayed as the schema's template reading read it until
   2026-11-10 (below). Rows rc0 to rc86 of `test/spec/def-path.tsv` hold
   it. Both ports answer as the definition
   does where the reference comes first, and 18 rows stand in the ledger,
   where the ports read the place's paths where it writes them, when it
   comes first or is reached through another path reference (#504).

   **Built for a name that holds a path reference, and a body's own
   place, 2026-11-10.** The names whose uses read as copies come with
   the places a reference copies (`Decls.copyNames`): a name whose body
   holds a path reference to such a place is one, so `%T = $.a.b` reads
   at each use as the reference would. A body reads at its own place as
   the schema does, its uses and its references each a copy where it
   stands, so `%T = {u: %U}` with `%U = {w: ..x}` reads `$.%T.x`, which
   `%T` must hold. A copy inside a copy meets what the data writes at
   the place it names: the classes of the verdict other than `error`
   read the declarations with the data met in (`Decls.preparedD`,
   `VetA`). Rows bc0 to bc17 and bcl0 to bcl17 of `test/spec/def-path.tsv`
   hold the first two, with the declarations written before the schema
   and after it, and rows rc78 to rc86 the third. Both ports answer the
   third as the definition does, and 21 rows of the first two stand in
   the ledger, where the ports read what a copy copies where it's
   written by the order of the two (#504), or a name's reference written
   first below the body's own place (#692).

   **Built for a copy's templates 2026-11-10 (#694).** A spread whose
   template reads its member's place is read at each member wherever it
   lands, a name's body among the places: the reading steps through each
   name used where it stands (`Decls.landingD`), each body is read so at
   its own place, at the members the normal form of its name's bodies
   holds there (`Decls.ownRead`, `Decls.ownRoot`), and the copies the reading reaches admit any
   member in their own templates (`Decls.reached`). A copy is placed as
   the schema is, a spread that is a relative path kept to be read at
   each member (`Val.placedT`), and a place holding such a template is
   one a reference copies. So `%H = {&: {url: .name}}` used at `hosts`
   reads each member's own `name`, which the definition read as an
   `error` before, and a template that climbs out of `a.b` reads, in
   `c.d`'s copy, where `c.d` stands. A copy used where the reading
   doesn't go, in a disjunction's arm, keeps its template as written,
   as a template written there does. Rows nt0 to nt26 and ntl0 to ntl26
   hold the first, and both ports answer each as the definition does;
   rows rc87 to rc98 the second, 3 of them in the ledger where the
   target comes first (#504, #696).

   **Built in both ports 2026-11-24 (#504).** A value a relative path
   read keeps the path as written (`reread`), with each term met at its
   place, and a call or an operation over such a value keeps the call
   (`rereadCall`); a meet carries both (`rereadOn`). A path reference's
   copy and a name's use read each one again where the copy stands
   (`rereadAt`), so the answer no longer follows the order the document
   writes the target and the reference in: both ports had copied what
   the target had already read when it was evaluated first. A path
   reads through a place that is itself a relative path, as the
   definition does (`Decls.written` follows it), while a name's use
   reads it again. A staged call's argument (`each`, `pack`, `pick`) is
   a value read, as before. The copy stands at the reference's own
   place whatever the target's depth (#463, #330, and #520 where a path
   lands above its target): a copy shallower or deeper than
   its target had taken a path with the target's tail, so a relative
   path, a call's argument or `key()` in it read a place that isn't
   there, and TypeScript and Go differed on a call in a name's body.
   The 54 rows of the ledger under #504 leave it, 6 of them also under
   #692 and 3 under #696, its bound 84; rows of `test/spec/ref.tsv` and
   `test/spec/vet.tsv` hold each shape in both orders. Left: a staged
   call over a relative path reads at the target in both orders, where
   the definition would read it at the copy, and a path into a
   generator's output kept the keys the generator wrote (#520), which
   ruling 22's build answered the same day. TypeScript read a fold
   over a relative path, `sum`, `least`, `greatest`, `sort`, `pick` or
   `join`, at the target too, where Go read it at the copy (#944), and
   moved the same day; #936 and #946 keep the generators.

27. **A copy's marks and seal.** Raised 2026-10-21 by P8 (#445). The
   reference says `copy(v)` clears the `type` and `hide` marks. Both
   ports clear them, and unseal, only through a reference:
   `copy(hide(1))` stays hidden and `copy(close({a: 1}))` stays sealed,
   while `x: close({a: 1})` with `v: copy($.x)` admits `{a: 1, b: 2}`.
   **Ruled 2026-10-23: `copy` clears the marks and the seal of any
   argument**, a literal's as a reference's, and the reference states
   that it unseals; both ports move for a literal argument, and the
   definition holds `copy` once they do. **Built 2026-10-23**: both
   ports copy any argument as written, so that each reference in it
   reads where the copy lands, drop each `hide()`, `type()` and
   `close()` it writes, at every depth, and read each reference in it
   as the copy's, which clears the marks and the seal of what it
   brings (`plainCopy` in both engines); `callTerm`
   in `spec/Aontu/Verdict.lean` makes a `copy` its argument's normal
   form with its marks cleared and every map and list in it unsealed
   (`Val.unseal`). Twenty-seven cases of the path fragment hold it, rows cp0
   on, and both ports answer every one as the definition does.

   **A template in the argument 2026-12-26.** The definition read no
   template written in the argument of `copy()` at the copy's members,
   so a `key(n)` or a relative path there named nothing, and
   `x: copy({r: {c: 2}, &: {b: match(key(1), "q", 5, 1)}})` was
   `invalid` where the same map without `copy()` is `valid`. It now
   reads the argument where the call stands (`landStep`, `Val.neutral`),
   as both ports do. Rows cg0 on of `test/spec/def-path.tsv` hold it.
28. **An atom over an argument outside its domain.** Raised 2026-10-23
   by P8's bounds over terms (#509). Both ports' `vet` reads an atom
   over a bare path to an argument outside its domain, such as `mulof`
   over a path to `0` or `len` over a path to a string, as an `error`,
   and the same argument written as a literal, or computed by an
   expression, as an atom that admits nothing, `invalid`. **Ruled 2026-10-23: an atom that admits
   nothing**, however the argument is written, so that the verdict is
   `invalid`; both ports move for the bare path. **Built 2026-10-23**:
   both ports leave a residual that admits nothing where a waiting atom
   settles with an argument outside its domain, as the literal does,
   rather than an error in the schema alone. A choice still to make, a
   disjunction or a preference, stays an error whatever the atom meets,
   as decision 16 has it of a size. The definition gains `Val.nothing`
   in `spec/Aontu/Syntax.lean`, the atom that admits nothing: it
   stands, refuses every value (`Judge.nothing`), generates nothing,
   and the meet makes it `nil` against all but `any` (`nothingOr`).
   `bndOf` in `spec/Aontu/Verdict.lean` makes it of a bound over an
   argument outside its domain, a kind, a bound, a pattern, a trial and
   a meet among them (`Val.noEnd`), and refuses a bound over a choice
   (`Val.isChoice`). Rows bd45 to bd71 and bd78 to bd80 read `invalid`
   where they read `error`, ten cases join them as rows bd102 to
   bd131, and both ports answer every row as the definition does
   (#509). A `neq` over a sole list that isn't empty reads the list's
   elements, as both ports do, so a choice among them stays an error,
   and both ports check the elements for one too. `len` over `any` or a
   trial admits no size (`Val.unsized` in `spec/Aontu/Admits.lean`), as
   both ports refuse either its argument, and `resolveD` makes such a
   size `Val.nothing`, as `bndOf` makes a bound, so that it refuses at
   the meet. Fourteen cases join the rows as bd132 to bd173. A trial
   alone in a bound, as in `min(contains(2))`, was left out of
   `Val.noEnd`, so the schema was refused where both ports refuse the
   data; it joined on 2026-12-26, with rows cz0 on.
29. **A call over a hole the document leaves unfilled.** Raised
   2026-10-24 by decision 21's build. The definition fills a hole from
   the document alone, and reads a call over a hole that no peer in the
   document fills as a call over a term outside its domain, an `error`
   in every mode, as both ports read `upper(any)` and
   `add(integer, 1)` (`func_arg`). Both ports' `vet` meets the data as
   one more conjunct, written last, so the data fills such a hole as
   the call's peer. `v: upper(_)` is `valid` against `v: "a"`, since
   `upper("a")` is `"A"` and the peer is no constraint on the way out,
   and against `v: 1`. `add(_, 1)` against `v: "a"`, `pack(_, {})`
   against `v: 1` and `each(_, upper(_))` against `v: 1` are `invalid`,
   the call refusing its argument. Where the data leaves the position
   out the call waits, `incomplete`, and `valid` under `--partial`.
   Evaluated alone, such a call generates nothing, `mapval_no_gen`.
   Two sides that both wait on a hole, one of them a call, meet as an
   error in both ports, `place_pair`: `upper(_) & _` and
   `upper(_) & lower(_)`, which the definition reads as an `error` too.
   Two bare holes meet as a hole, so `_ & _` generates nothing and
   refuses nothing, as the definition reads it.

   Either the data is the peer of a hole the document leaves unfilled,
   so that `vet` reads the schema met with the data through the fill,
   as both ports read it, or such a call is an `error` whatever the
   data, as the definition reads it now, and both ports' `vet` moves,
   which #548 tracks. The definition recommends the second. The data is what `vet` judges
   and no part of the document, and a hole alone admits every value, so
   a call over it is a call over `any`, which both ports refuse. It
   keeps `valid` meaning that the data is an instance, which
   `v: upper(_)` against `v: "a"` isn't, since what the schema makes of
   `"a"` is `"A"`. And it agrees with the reference, for which a hole
   unfilled at generation is an error.

   **Ruled 2026-10-25: the first.** The data is the peer of a hole the
   document leaves unfilled: `vet` reads the schema met with the data
   through the fill, the data last, so `v: upper(_)` is `valid` against
   `v: "a"`, `add(_, 1)` is `invalid` against `v: "a"`, and a call
   whose position the data leaves out waits, `incomplete`. The ports
   stand, and the definition moves.

   **Built 2026-10-25.** `vet` reads the schema against the data
   (`Decls.readJ`): the schema as read, met with the data through the
   fill, the data last, and read again, so that a call the data fills
   is made. A hole waits (`Val.pending`), so a call or a generator over
   one stays unmade until the data fills it. A call the data leaves the
   reading unable to make fails it (`Val.fails`), `invalid`, as both
   ports refuse `add(_, 1)` against `"a"`. A call that waits stands where
   it has as many arguments as its function takes (`Fn.takes`), a
   generator by its data alone, since its template is read at each
   member, so `each(_, upper({}))` passes `[]` as both ports answer; a
   disjunction is filled arm by arm (`fillArms`, `leafArms`), so
   `upper(_) | "fallback"` passes `"a"`, and an arm that does not stand
   drops as a conflict's arm does (`Val.staged`), so `add(_, 1) | "x"`
   passes `"x"` and `add("x", 1) | "x"` stands, as both ports answer; a
   lone preference is filled as the meet reads it, its preferred arm
   filled and its parent arm met, so `*upper(_)` passes `"a"`; a
   disjunction on the other side is met arm by arm too (`fillWith`); and
   two sides met that both wait, one of them more than the hole, are
   ill-formed (`Val.illFormed`), as both ports' `place_pair` is, while
   `_ & _` meets as one hole. Without the fill, the data is checked with
   each waiting part read as `any` (`Val.waitAny`). Rows dv0 on, 52
   cases in each mode, and rows da0 on, 10, and both ports answer every
   row as the definition does; no other row moved.

   **Built further 2026-10-26 (#559).** Such a meet is `nil` wherever
   the fill meets two sides that both wait (`Val.fillMeet`), and so is
   a meet of two such sides, so that no grouping and no third side
   repairs it: `(upper(_) & _) & "x"` is an error, and
   `(upper(_) & _) | "x"` passes `"x"`, as both ports answer, where the
   definition read through the group and filled `upper(_)` from `"x"`.
   Two holes meet as one (`Val.meetFilled`), so `(_ & _) & upper(_)` is
   an error too. Rows dg0 on, 24 cases in each mode, and both ports
   answer every row as the definition does; no other row moved. A
   spread's template that is such a meet is read as a template instead,
   by decision 31.

   **Superseded 2026-11-10 by ruling 34**, which reads `&` as a meet
   everywhere and a hole that nothing binds as an error.

30. **A lone preference over a call its peer fills.** Raised 2026-10-25
   by decision 29's build (#560). Both ports' `eval` reads
   `v: *upper(_) & "a"` as `"A"`, the peer filling the preferred arm's
   hole, and their `vet` refuses `"A"` and passes `"a"`, as if the data
   filled the hole and then met the call's output as well; without the
   preference, `upper(_) & "a"`, `vet` passes the value `eval` gives.
   Each port's `vet` answers the same in every mode. The definition
   reads a lone preference as the two arms the meet reads it as, `*x & b`
   as `*(x & b) | (super(x) & b)`, and fills the preferred arm from its
   peer, as it fills `upper(_) & "a"`, so its `vet` passes `"A"` through
   the preferred arm and `"a"` through the parent arm.

   **Ruled 2026-10-26: as `eval` does.** `vet` passes the value `eval`
   gives: the peer fills the preferred arm, so `*upper(_) & "a"` is
   `"A"`, and `vet` passes `"A"`, and `"a"` through the parent arm. The
   definition stands, and both ports' `vet` moves, which #560 tracks.

   **Ported 2026-10-27.** The cause was the meet, not `vet`: met with a
   peer, a preference narrowed the space that may still replace it with
   a meet that records, so a peer that emptied that space reported a
   conflict though the preferred arm stood, and the data `"A"` met
   `*"A"` over a space of `"a"`. Both ports now narrow it by trial
   (`PrefVal.unify`, `PrefVal.Unify`), an empty space kept as a quiet
   nil that the nil collector leaves alone. Rows dv156 on, 13 cases in
   each mode, both ports answering every row as the definition does.

   **Superseded 2026-11-10 by ruling 34**, which reads `&` as a meet
   everywhere and a hole that nothing binds as an error.

31. **A hole in a spread's template that is a meet.** Raised 2026-10-26
   by #559's build (#561). Both ports bind each hole of a spread's
   template to the member the template is tried on, at the hole's
   position, as a generator's template binds its holes, so
   `{&: upper(_) & _}` passes `{a: "X"}`, `upper("X") & "X"`, and
   `{&: upper(_) & "a"}` refuses every member, `upper("A") & "a"` a
   conflict. The definition fills a spread's template from its own meet
   first, as it fills every other meet (decision 21), so
   `{&: upper(_) & "a"}` is `{&: "A"}`, and `upper(_) & _`, two sides that
   both wait, refuses every member it meets.

   **Ruled 2026-10-27: the member.** Each hole of a spread's template
   takes the member's value at its position, as both ports read it and
   as `_` reads in a generator's template: `{&: upper(_) & _}` admits the
   members already in upper case, and `{&: upper(_) & "a"}` refuses every
   member. The ports stand, and the definition stops filling a spread's
   template from its own meet.

   **Built 2026-10-27.** A spread's template that is a meet or a
   disjunction waits where one of its sides or arms does
   (`Val.waitsTop`), the fill keeps its meets, arms and riders as written
   and fills each term beneath them (`Val.tmplNode`), and the
   member meets each side and each arm in turn, one that waits taking the
   member as its argument (`Val.instAt`), as both ports read it: so
   `{&: add(_, 1) & number}` refuses `{a: 1}`, `number` meeting `1` beside
   `add(1, 1)`. The ports bind a hole so at the template's own position
   alone: a container inside the template fills from its own meets
   first, as any other term does, so `{&: {n: upper(_) & "a"}}` passes
   `{a: {n: "A"}}`, as the definition already read it, and so does
   `{&: upper(_) | {n: upper(_) & "a"}}`. Rows dt0 on, 38 cases in each
   mode, and both ports answer every row as the definition
   does; no other row moved.

   A side that doesn't wait meets the member as two terms at one
   position (`Val.fillMeet`), built the same day after #563's review, so
   a hole beneath a container side takes the member's own member there:
   `{&: _ & {n: upper(_)}}` passes `{a: {n: "X"}}` and refuses
   `{a: {n: "x"}}`, as both ports read it, whether the spread meets the
   data, the map's own members or a peer on either side of a meet.
   `Val.instAt` makes that meet inside the fill's own recursion, each
   side a term the fill reads beneath the template; a peer's spread
   meets the map's own members through `Val.instWith`, each side met as
   the member meets it (`peerFill`); and a template that waits at its
   own position is no longer also read as one that holds its hole
   beneath (`Val.heldSpread`). Rows dt114 on, 32 cases in each mode,
   both ports answering every row as the definition does; no other row
   moved. Both ports bind a hole beneath a rider around a container
   side to the whole member, `{&: _ & type({n: upper(_)})}`, which #552
   records, and neither fills a disjunction a peer gives the hole beside
   a container side, since `_` on the right of a meet fills nothing
   there, which #565 records; no row holds either shape.

   A bare `_` as the template, alone or under a rider, ported the same
   day (#564): both ports met the member with the hole as a value, a
   `scalar_kind` conflict, and now let the hole lead that meet, so
   `{&: _} & {a: 1}` is `{a: 1}`. The dispatch of `emit` keeps the old order
   while it tests a `match`, where a hole standing in the pattern
   matches nothing (`Val.matchRead`). Rows dt210 on, 10 cases in each
   mode, both ports answering every row as the definition does. A hole
   on the right of any other meet fills nothing in either port, so
   `1 & _` is an error where the definition reads `1`, which #565
   records.

   **Ported 2026-11-01 (#565).** A hole on the right of a meet takes its
   peer in both ports, as one on the left does, where the peer doesn't
   wait on a hole itself and the meet isn't an `emit` dispatch's test of
   a `match`. That exposed rows dg3 to dg5, `"x" & (upper(_) & _)`,
   which both ports had answered `error` only because the hole on the
   right failed: they flatten a group into the meet around it, so the
   literal filled the call before the group's own two sides met. Both
   ports now refuse a group of two sides that both wait, where they
   stand or as a pair of members of two maps or two lists, before they
   flatten it, as the further build of decision 29 has it (#559), a side
   waiting where it's a hole, a call over one or a meet whose every side
   waits, so that `_ & "X"` pairs nothing, and TypeScript reads a kind
   met with `any` as the kind, so `_ & number` is `number`. Rows hv300
   on, dv195 on, dg72 on and dt240 on, 32 cases in each mode, both ports
   answering every row as the definition does; no other row moved. A
   group that holds a hole and only one side that waits was still
   flattened, so `upper(_) & (_ & "A")` was `place_pair` (#568).
   **Ported 2026-11-01 (#568):** both ports settle such a group before
   they flatten it, as `Val.fillMeet` reads the meet beneath first, so
   `upper(_) & (_ & "A")` is `"A"`; rows dg126 on, 6 cases in each mode,
   both ports answering every row as the definition does, Go's
   `"A" & (upper(_) & (_ & "A"))` among them, which #549 had already
   made. A group that holds no hole is still flattened, so a call with
   more than one peer, as in `upper(_) & ("a" & "a")`, reads as the
   conjunction is written, as #512 records.

   **Superseded 2026-11-10 by ruling 34**, which reads `&` as a meet
   everywhere and a hole that nothing binds as an error.

32. **`--no-fill` and an arm beside the default.** Raised 2026-11-05 by
   #630's rows (#631). Under `--no-fill` both ports reported each member
   a preference's default supplies as `vet_filled`, even where another
   arm admits the data as written, so `a: *{b: 1} | {}` against
   `{"a": {}}` was `incomplete`. The definition reads `--no-fill` as the
   question whether the data is an instance of the schema's visible
   part, and a disjunction admits what any arm admits, whatever its
   rank, so it answered `valid`. The API reference said both things.

   **Ruled 2026-11-05: an instance of any arm.** The data as written
   passes `--no-fill` where it's an instance of the schema, and a
   default adds nothing it must carry, as JSON Schema's `default` takes
   no part in validation. The definition stands, and both ports move.

   **Ported 2026-11-05.** Under `--no-fill` both ports now compare the
   data with a generation toward it (`genToward`): a disjunction with an
   arm that admits the data at its place generates the data there,
   whatever its default, and a member the data lacks elsewhere is still
   `vet_filled`. Rows na0 on, 14 cases in each mode, both ports
   answering every row as the definition does; no other row moved. The
   trials ask the same question and still read a disjunction by its
   default, or not at all, which #635 records.

   **Ported to the trials 2026-11-05 (#635).** The trials and the
   library's `admits` generate the meet toward the value they try, and
   `filter` and `match` read a disjunction their meet leaves arm by arm,
   so a member one arm admits as written is admitted. `emit`'s dispatch
   isn't admission: it takes a node where the meet narrows nothing, as
   both ports and the definition read it (`emitTakes`), so a `match`
   whose arms differ takes no node. Rows ta0 on, 13 cases in each mode,
   and x2271 on, 7 cases in each mode, both ports answering every row as
   the definition does. Two shapes parted the ports from the definition
   after it, and both closed the same day: a preference arm over a map
   or a list fell back to its parent type (#637, in #640), and `filter`
   and `match` counted a condition's optional member, which the value
   leaves out, as one the meet adds (#638). Rows x2298 on, 8 cases in
   each mode, hold the second.
33. **A link inside a preference or an arm of a disjunction.** Raised
   2026-11-05 while writing rows for #643. Both ports sent a link's
   template from inside `*x` and from each arm of `|` that the meet
   keeps (bug 66 of `use-cases/BUGS.md`, #644), so
   `x: *{d: refer({z: 1}) & path($.y)}` beside `y: {z: integer}` put
   `z: 1` in `y` and was `valid`. The definition's link walk (`linkStep`
   in `spec/Aontu/Paths.lean`) entered neither `*x` nor an arm of `|`,
   so it read that document `incomplete`. Both ports also sent from a
   kept arm the output passes over:
   `x: *{d: refer({z: 1}) & path($.y)} | {d: refer({w: 2}) & path($.y)}`
   gave `y` both `z` and `w`. Their `eval` sent from an arm the meet
   refuses, too, once the conjunct had met it with `any` on the way
   (#647).

   **Ruled 2026-11-06: the arms the output picks.** A link inside an arm
   sends its template where the rank rule that picks the output
   (`picked` in `spec/Aontu/Output.lean`) takes that arm: the default
   among the arms the meet keeps, or every kept arm where none is
   ranked. A kept arm the rule passes over sends nothing, and an arm the
   meet refuses sends nothing. A lone `*x` is `x | super(x)`, and the
   parent type holds no link, so the links in `x` send wherever `x`
   stands. The definition moves: its link walk enters `*` and `|`. Both
   ports move for a kept arm the rule passes over, and for #647.

   **Built in the definition 2026-11-06.** Each item of a link's
   landing carries the normal form it stands in (`LinkItem.nf`), and
   reads on in each arm the rank rule picks where that normal form is a
   disjunction. At a preference or a disjunction the schema writes, it
   follows the written arms the rule picks against that normal form
   (`Decls.pickedAt`), and the positions it reads go inside the picked
   arms (`Val.positionsP`), so each link reads its address in its own
   arm. Rows rf120 on, 8 cases in each mode, both ports answering every
   row as the definition does; no other row moved. Two more cases wait
   on the ports: a kept arm the rule passes over still sends in both
   (#648), and TypeScript drops the links of an arm the meet makes
   equal to another, where Go sends them (#649).

   **Ported in part 2026-11-06 (#649).** TypeScript merges the arms'
   flows before its dedup, as Go does, so an arm dropped there as equal
   to another still sends its links. Rows rf144 on, 2 cases in each
   mode, both ports answering every row as the definition does; no
   other row moved. Merging only the arms the rank rule picks (#648) was
   built and taken back on review (#651): a conjunct meets a disjunction
   with `any` before its other sides, so a fallback arm's flow was
   dropped while the default still stood, and a reference records its
   flow once, so the later meet that took the fallback had nothing to
   send. The second row holds that case. Both #648 and #647 wait on
   carrying an arm's flows with its value until the arm is final, which
   the consolidation study takes up.

   **Restated in the definition 2026-11-06** (the study's step 4.1,
   `sketch/CORE.0.md`). A link's template rides the value the link
   meets (`Val.link` in `spec/Aontu/Syntax.lean`), and the definition
   reads a document's links from its normal form (`Val.links`,
   `Decls.nfLinks` in `spec/Aontu/Paths.lean`), within the arms the
   rank rule picks, so this ruling is a property of the normal form and
   the walk with its clause per form is gone. Every row regenerates as
   before. The same reading sends from the arm a selection takes,
   which the walk had no clause for, as both ports send it (rows rf150
   to rf158); rows rf159 to rf170 pin what the walk already read in
   generators and bodies.

34. **A hole outside a generator, and the meet as application.** Raised
   2026-11-06 by the consolidation study (`sketch/CORE.0.md`, §4.2).
   Rulings 21, 29, 30 and 31 read a meet with a hole on one side as
   application: `upper(_) & "hello"` is `"HELLO"`, read before any meet
   means anything (`Val.filled` in `spec/Aontu/Verdict.lean`). That
   reading is the largest special region of the definition: 319
   definition lines and 902 proof lines, four rulings, limits 6 to 13 of
   `spec/README.md`, and #432, #512, #530 and #578, where `&` doesn't
   commute around a call whose argument is the hole. No use case fills a
   hole from its peer. Of the 40 holes in the use cases, 39 are a
   generator's placeholder, and the one that isn't, `match(_, …)` as a
   discriminated union in use case 07, is kept there as a failed
   attempt. Either application is made explicit, so `_` is a variable
   that a generator or an application form binds and `&` is a meet
   everywhere; or fill by peer is kept for one call over a hole met with
   values, and any other shape is an error; or it stays as it is.

   **Ruled 2026-11-06: application is explicit.** `_` is bound only by
   a generator or by a form that hands a call a value, whose syntax is a
   choice of its own; the study names it `apply(v, f)` to have a name.
   `&` meets a call over a hole with its peer as it meets any two
   values, and a spread's template binds no hole: a spread whose
   template holds one gives way to a generator. Rulings 21, 29, 30 and
   31 are superseded once this is built, and limits 6 to 13 go with
   them. What a call over a hole that nothing binds answers where the
   output reads it is settled with the rows that build this. The
   definition and both ports move after the study's first step, links
   as obligations (`sketch/CORE.0.md`, §6).

   **Syntax ruled 2026-11-08: `apply(v, f)`.** The value comes first,
   as `filter(data, cond)` and `each(src, tmpl)` take their data first:
   `apply("hello", upper(_))` is `"HELLO"`. It is a built-in call, so
   neither grammar changes.

   **Its reading ruled 2026-11-09.** `apply(v, f)` binds every hole of
   `f` that no generator or `apply` inside `f` binds, inside maps and
   lists too, so that it makes the one instance `each([v], f)` would:
   `apply(1, {n: _})` is `{n: 1}`, and an `f` with no such hole is `f`.
   A call over a hole that nothing binds, once the meet no longer
   applies it, is an `error` of the schema whatever the data, as a
   schema call the engines can't make is (#426).
   **`apply` built 2026-11-09**: `Fn.apply` in the definition, read in
   `resolveD` as the one instance of `each([v], f)` where the call
   stands, and `ApplyFuncVal` and `applyFunc` in the engines; rows ap0
   to ap44 of `test/spec/def-call.tsv` and ar0 to ar11 of
   `test/spec/def-path.tsv`. The meet as application, the
   spread template's hole and the error for a call over a hole that
   nothing binds remain to build.

   **A hole nothing binds, ruled 2026-11-10.** A bare `_` that no
   generator or `apply` binds is an `error` of the schema wherever it
   stands, as a call over one is, under the same code: `x: _`, `1 & _`,
   `{a: 1} & {a: _}` and `{&: _}` are errors, and `any` is how the top
   is written. A hole binds only where it is written: a generator or an
   `apply` binds the holes of its own template as written, not those of
   a declaration the template names, so with `%F = upper(_)`,
   `apply("a", %F)` and `each(["a"], %F)` leave `%F`'s hole unbound, as
   both engines and the definition already read them. A declaration
   that holds a hole serves as an `emit` table, which `emit` reads
   without reading the hole.

   **Built 2026-11-10.** The definition reads `&` as a meet everywhere
   and a hole that nothing binds as an `error` of the schema, its own or
   one a name's body holds (`Val.freeHole`, `Decls.holeNames`), and both
   engines refuse such a document before evaluation as `hole_unbound`.
   The fill is gone from the definition: 138 declarations of
   `spec/Aontu/Verdict.lean` with their proofs, 1,936 of its 6,869
   lines, the reading of a part that waits on a hole as `any` in the
   check without the fill (`Val.waitAny`) among them, since no hole that
   check reads is unbound once such a hole is an error. Every row the
   oracle writes is unchanged. Rulings 21, 29, 30 and 31 are superseded.

35. **A link in a declaration nothing uses.** Raised 2026-11-06 by the
   consolidation study (`sketch/CORE.0.md`, §4.1), and put with 36 and
   37 in one question, which numbered them 34 to 36. A declaration's
   body is read whether the document uses it or not (ruling 17), at
   its own place. A link in it, `%L = refer({k:1}) & path($.t)` beside
   `t: {}`, sends its template in both engines and in the definition,
   so `t` gets `k: 1`. Either the link keeps sending, read in the
   body's own normal form, or it sends only from the places that use
   the declaration.

   **Ruled 2026-11-07: it keeps sending.** A link in a declaration's
   body sends from the body's own place whether the document uses the
   declaration or not, as the rest of the body is read. Nothing moves:
   the definition collects each body's links from the body's own
   normal form, as both engines do.

36. **A link inside a call's argument.** Raised 2026-11-06 by the
   consolidation study (§4.1). A call can return a value that holds its
   argument: `x: close({p: refer({k:1}) & path($.a)})`. Both engines
   send the link's template, so `a` gets `k: 1`. The definition reads a
   document's links from the normal form of the schema's own tree,
   where this link is still a call's argument, and sends nothing (limit
   19 of `spec/README.md`). Either a link sends wherever the made call's
   value holds it, or a call's argument holds no link.

   **Ruled 2026-11-07: it sends where the call's value holds it.** A
   document's links are read from its normal form with its calls made,
   so a link a call's value holds sends as any other link does. Both
   engines keep their reading, and the definition moves; that part of
   limit 19 goes once it is built.

37. **An address the data supplies.** Raised 2026-11-06 by the
   consolidation study (§4.1). A link can take its address from the
   data: schema `b: refer({r: 3})`, data `b: path($.a)`. Both engines
   read the data's address, check it and meet the template into its
   target, so data `a: {p: 1, r: 4}` is invalid. The definition reads a
   document's links from the schema's own tree, before the data meets
   it, so nothing the data supplies counts (limit 19). Either links are
   read from the document the data meets, or only an address the
   schema writes counts.

   **Ruled 2026-11-07: it counts.** A document's links are read from
   the document the data meets, so an address the data supplies is
   checked, and the template meets its target, as in both engines. The
   definition moves; the last part of limit 19 goes once it is built.
   **Built 2026-11-07**: `Decls.preparedD` reads a document's links in
   the tree the data reads in (`Decls.linkReader` in
   `spec/Aontu/Paths.lean`), so a data address is checked and its
   template meets its target, and data that picks an arm without a link
   drops that link; rows rf252 to rf269 of `test/spec/def-path.tsv`.
   A document whose name refers to itself with nothing between, an
   `error` before any data, keeps its links read in the schema's own
   tree, since its data reading would unfold the name without end.

38. **`hide(any)` or `type(any)` met with a value.** Raised 2026-11-07
   by #673. In `a: {x: 1, y: 2} & {x: hide(any)}` both engines leave
   `x` unmarked, so it stays in the output and `vet --no-fill` asks the
   data for it, since TypeScript's `propagateMarks` skips a side that is
   `any` and Go does the same. The definition hides `x`, as
   `Val.hasMark` reads a mark through `&`, and its `move` hides a source
   by meeting `hide(any)` at the source's path (`hideAt`). #419 is the
   neighbouring case, `x & hide(y)` with a `y` that isn't `any`, where
   TypeScript drops the mark and Go keeps it. Either a meet carries the
   marks of both sides, whatever their values, or the mark of a side
   that is `any` is lost.

   **Ruled 2026-11-08: it marks.** A meet carries the marks of both
   sides, `any` included, so `x` is hidden, and `type(any)` met with a
   value marks it the same way. The definition stays as it is. Both
   engines move, and #419 settles the same way: TypeScript keeps the
   mark of either side, as Go does where neither side is `any`.
   **Built 2026-11-08**: both engines' `unite` gives the result the
   marks of both its sides (`markOn`), and rows hm0 to hm53 of
   `test/spec/def-path.tsv` hold them to it; #420's ledger rows retire.
   A `type()` spread template, which both engines unwrap so that it
   constrains its members without marking them (the `spread-type`
   rows), is left for a ruling of its own.

39. **A spread's template and its marks.** Raised 2026-11-08 by #678.
   Since ruling 38's build, `{&: hide(any)}` hides each member it meets
   in both engines and in the definition. A written `{&: type(T)}`
   constrains its members in both engines and leaves them in the output,
   as the `spread-type` rows of `test/spec/spread-type.tsv` record, where
   the definition marks them typed and leaves them out. Through an
   alias, `{&: %T}`, all three clear the marks, as a reference does.
   Either a template gives each member its marks, as any meet does, or
   it is copied to each member without them.

   **Ruled 2026-11-09: members don't take them.** A mark belongs to the
   field its wrapper was written at, so a spread's template is copied to
   each member without the marks written around it: `{&: hide(T)}` and
   `{&: type(T)}` both constrain their members and leave them in the
   output. A mark written on a field of the template belongs to that
   field, so `{&: {n: hide(1)}}` leaves `n` out of each member, as both
   engines read it before ruling 38's build; a reference, `{&: $.T}`,
   clears every mark of what it copies already (ruling 10). The
   definition moves, and so do both engines where ruling 38's build
   gave a member its template's mark, and where a map template's mark
   reached its members before it.
   **Built 2026-11-09**: the definition's meet meets a template with
   each member through `Val.dropMarks` (`meetKey`, `foldSpread`,
   `meetWrap`), its reading drops the marks around a template it fills
   (`tmplSpread`), and its visible part reads a map's spread whole, as
   it reads a list's. Both engines unwrap `hide()` and `type()` around a
   template, through a meet of templates and the other riders, as
   `Val.dropMarks` reads them, before it meets a member or another
   spread (`unmarkedTemplate`). Rows sm0 to sm59 of
   `test/spec/def-path.tsv` hold them to it, and `hide_spread_not_genLe`
   now holds of a mark on a field of the template.

40. **A path inside a lone preference.** Raised 2026-11-10 by P9's
   reading of paths in arms (#701). A lone `*x` reads as
   `x | super(x)`, the parent arm taking what overrides the default.
   Where `x` holds a path to its own member, `x: *{a: 1, b: .a}`, the
   definition read the path as naming a place inside a disjunction, an
   `error`. Both ports never resolve the path while the default is in
   play (#700), and in the parent arm lift it to `any`, so
   `{a: 2, b: "s"}` passes. Over a path to a place outside the
   preference, `y: 1` and `x: *{b: $.y}`, the definition and both
   ports' `eval` lift the path's value, `super(1)`, `integer`, so
   `{b: 3}` passes, where both ports' `vet` refuses it (#702). The
   parent arm could lift what `x` reads as, or keep each path as
   written and read it where the parent arm stands, so that `b` still
   equals `a` there, or lift a path inside `x` to `any`, as both ports
   do.

   **Ruled 2026-11-10: lift what `x` reads as.** The parent arm is the
   parent type of the value `x` reads as on its own: each path in `x`
   read where `x` stands, before any data, and the value lifted, so
   `x: *{a: 1, b: .a}` has the parent arm `{a: integer, b: integer}`,
   and `{a: 1, b: 2}`, `{a: 2, b: 3}` and `{a: 2, b: 2}` pass, and
   `{a: 2, b: "s"}` doesn't. This is how `super` already reads a path
   to a place outside the preference. `x` itself reads its paths where
   it stands, as an arm of a disjunction does. The definition moves,
   and both ports move for the waiting (#700), the parent arm (#704)
   and their `vet` (#702).
   **Built 2026-11-10**: `Val.orNodes` finds a lone preference as it
   finds a disjunction, and `Decls.nodeChosen` reads it as
   `x | super(x)`: `x` read where it stands (`Decls.armChosen`), and the
   parent arm `x` read in the schema's own tree (`Decls.rootsS`), each
   path put in its place as the term it names (`expand`) and the arm
   lifted (`Val.super`), so that `*{a: integer, b: .a & min(3)}` has
   the parent `integer` at `b`. Rows lp0 on and lpl0 on of
   `test/spec/def-path.tsv`, both ports answering 62 of 144 as the
   definition does, the other 82 in the ledger under #700, #702 and
   #704. A value that is a copy of a place writing relative paths
   still lifts what the data writes there, since `Decls.placed` meets
   it into the copy where the preference stands; both ports do the
   same, and the README lists it as a limit.
   **Built in both ports 2026-11-20** (#700, #702, #704): each engine
   holds a lone preference's value at its own path while the value
   reads, as it holds a disjunction's arm, and a walk starts at the
   deepest value held, so a path inside the value reads it before the
   levels above stand; a path into a choice a held value holds waits
   for the choice. A default its peers have met that dies once its
   paths read leaves the parent arm, and the parent arm lifts the
   default as read on its own, two defaults of one rank met at one
   place as their meet (ruling 53). 118 rows leave the ledger, 67 of
   #700, 12 of #702 and 39 of #704. A path in a held arm or value reads
   its member as the terms met there narrow it, and waits while a
   later meet could narrow it still, but in the settling pass, from
   2026-11-20 too (lp21). Left: a path that
   names nothing among met defaults, which both ports' `vet` reads as
   `invalid` (lq27 to lq29); a path in a template inside the value,
   which both lift to `any` in the parent arm (lp51 to lp53); and under
   `vet` a path to a place outside the value, where the data overrides
   the default at once (lp63 to lp65). **Built in both ports
   2026-11-25** (#702): a lone preference whose value can't read one
   of its paths on its own yet waits for the path before a peer meets
   it, as a disjunction waits for an arm, so the parent arm lifts what
   the path reads under `vet` as it does when evaluated. A path to a
   member of the value itself reads on its own, and the peer narrows
   it as before. The six rows lp63 to lp65 and lpl63 to lpl65 leave
   the ledger, whose bound falls to 49. From the same day the
   preference waits only for a path to a place outside its value
   (#979): one into its own place that the value doesn't hold, `.c` in
   `x: (*{a: 1, b: .c}) & {c: 2}`, only the peer answers, and the first
   cut waited for it for good, so that the document no longer
   evaluated in either port. **The template built in both ports
   2026-11-25** (#704): the own reading leaves a template's paths
   unread, since a template reads at a member, so each port gives every
   template that holds a path a member to meet, reads the value again
   with that member in it, and takes the member's lift as the
   template's. The six rows lp51 to lp53 and lpl51 to lpl53 leave the
   ledger, whose bound falls to 28, and the preferences hold none.

41. **Preferences of different ranks that meet.** Raised 2026-11-11
   while building the reference's rule that compatible defaults fold.
   `a: *1 & *integer` is `*1` in the reference and in both ports, but
   the definition read it as `incomplete`: its meet made two arms of
   rank one, `1` and `integer`, and generation asks every picked arm to
   generate one value. The same held in one disjunction,
   `*1 | *integer` and `*{a: 1} | *{b: 2}`, which both ports read as
   `1` and `{"a": 1, "b": 2}`. Two defaults of one rank that admit
   nothing in common, `*1 & *7`, are a clash, `pref_rank_clash`, in all
   three. Of two ranks the lower one's default wins, `*1 & **7` is `1`,
   but both ports drop the higher-rank preference outright, constraint
   and all, so `a: *1 & **"s"` is `1` there and passes `a: 2`, where
   the definition's meet keeps both constraints and admits nothing.

   **Ruled 2026-11-11: keep both constraints.** The lower rank's
   default wins, and the higher rank's override space still
   constrains, so `&` stays a greatest lower bound and `admits_meet`
   holds unchanged: `*1 & **"s"` is an `error`, and `*1 & **integer`
   is `1`. The definition already met preferences so; both ports move
   (#714). Defaults of one rank fold into their meet, as the reference
   says.
   **Built 2026-11-11**: `mkOrF`, the disjunction the meet makes
   (`meetStep`), folds the arms the rank rule picks, two or more at a
   positive rank whose meet is live, into that meet as one arm of the
   rank, the arms it stands for kept at rank 0 preferring nothing
   (`foldArms`, `Val.unranked`), so the disjunction admits what it did
   (`admits_mkOrF`); where the meet is dead the arms stay, a clash.
   `pickRank` and `picked` move from `Output.lean` to `Meet.lean`.
   Rows g93 on of `test/spec/def-gen.tsv` and rk0 on of
   `test/spec/def-verdict.tsv`, both ports answering 33 of 42 as the
   definition does, the other 9 in the ledger under #714 and #482,
   whose `vet` reads a clash a meet makes as `invalid`.
   **Built in both ports 2026-11-20** with decisions 42 and 43 (#714):
   a map default of a higher rank keeps its constraint too, so
   `*{a: 1} & **{b: 2}` requires `b` (rk40).

42. **A weaker default under a stronger one.** Raised 2026-11-11 while
   building ruling 41. The meet nested the right side's ranks inside the
   left side's arms, so its default depended on the order written:
   `*integer & **1` generated `1`, the weaker `1` filling in under the
   stronger `integer`, but `**1 & *integer` generated nothing, and
   `*{a: 1} & **{b: 2}` generated `{"a": 1, "b": 2}` one way round and
   nothing the other. Both ports drop the weaker preference, generating
   nothing for the first and `{"a": 1}` for the second, either way
   round; ruling 41 already makes them keep its constraint.

   **Ruled 2026-11-11: the weaker default fills in.** Ranks are layers:
   the default is the stronger layer's, met with each weaker layer's
   where they agree, whichever side either is written on.
   `*integer & **1` is `1`, `*{a: 1} & **{b: 2}` is
   `{"a": 1, "b": 2}`, and `*1 & **7` stays `1`, since `1` and `7`
   disagree. Both ports move (#714).
   **Built 2026-11-11**: `meetNodes` meets a disjunction or a lone
   preference with its peer with the side that leads with the stronger
   rank outermost (`Val.leadRank`, `nodeLeft`, `nodeRight`), the left
   one where neither leads, so that the weaker
   side's ranks nest inside the stronger side's arms. Rows g99 of
   `test/spec/def-gen.tsv` and rk36 on of `test/spec/def-verdict.tsv`,
   and rk24 moved to `valid`; rk24, rk36 and rk40, which both ports
   answer otherwise, are in the ledger under #714. A meet whose two sides both lead
   with one rank still nests the right one inside the left one, where
   the fold of ruling 41 meets their defaults; decision 43 replaces
   that.
   **Built in both ports 2026-11-20** (#714): a preference meets a
   preference of another rank, or a disjunction, as `meetNodes` does
   (`meetRanked` in `ts/src/val/DisjunctVal.ts` and `go/disjunct.go`),
   the ranked arms built back into disjunctions, so `**1 & *integer` is
   `1` and `(*1 & **7) & neq(1)` is `7`. rk24 and rk36 leave the ledger.

43. **An arm that was not a default, under a meet.** Raised 2026-11-11
   while building decision 42. Where the two sides of a meet lead with
   one rank, or one of them prefers nothing, the meet nested the right
   side inside the left one, so the default depended on the order
   written. `(*1 | 2) & *integer` was a clash, since the arm `2` met
   `*integer` and became a default of its rank, and
   `*integer & (*1 | 2)` was `1`. `(1 | 2) & *integer` was a clash one
   way round and had no single default the other. And
   `(*{a: 1} | {c: 3}) & *{b: 2}` was `{"a": 1, "b": 2, "c": 3}` one way
   round and `{"a": 1, "b": 2}` the other. Both ports make every arm a
   preference meets a default of its rank, in either order.

   **Ruled 2026-11-11: an arm that was not a default stays one.** Ranks
   are layers, as decision 42 has it: the defaults of one layer fold
   into their meet, and an arm that was not a default stays one,
   whichever side of the meet holds it. `(*1 | 2) & *integer` is `1`,
   `(1 | 2) & *integer` has no single default, and
   `(*{a: 1} | {c: 3}) & *{b: 2}` is `{"a": 1, "b": 2}`, in either
   order. Both ports move (#714).
   **Built 2026-11-11**: `meetNodes` first meets each arm of a
   disjunction with `any` where one is a meet, a disjunction or a
   preference (`nodeNorm`, `Val.armPending`), so that the rank a side
   leads with is the one its arms make. `meetNodesN` then puts a side
   with a default outside one with none, and meets two sides that lead
   with one rank by `nodeTie`: each side's defaults met with the
   other's at that rank, ahead of the arms that keep one side's default
   alone (`tieArms`), which stand one rank weaker and so fold or clash
   with each other. Where no two defaults meet, those arms stand at the
   rank itself, so that a clash between them is the disjunction's.
   `Val.meetOrs` ranks the arms it reads as one in the same way
   (`orMeetF`, `tieMeet`), a lone preference beside the disjunctions
   taking part as a node whose parent arm stays the preference
   (`Val.prefArms`), where it had nested them in the order written, so
   that a path in an arm no longer changes the default. Rows rk42 on of
   `test/spec/def-verdict.tsv`, both orders of each meet, and dj168 on
   and djl168 on of `test/spec/def-path.tsv`, and rk30 to rk32 moved
   to `valid`, `incomplete` and `valid`. Both ports answer 33 of the 57
   new rows as the definition does. The ledger takes rk30 to rk32,
   rk42 to rk50, dj177 to dj182 and djl177 to djl182 under #714, where
   both ports clash, and rk60 to rk62 under #482. A clash that a later
   meet makes, by emptying the meet of two defaults of one rank while
   each still meets an arm of the other side, stands inside the arm the
   two defaults' meet held, as that arm's own, so the verdict drops the
   arm where ruling 41 makes the clash the disjunction's.
   **Built in both ports 2026-11-20** (#714): two sides that lead with
   one rank meet as `nodeTie` does, and a disjunction folds only the
   defaults the rank rule picks (`foldArms`), so the arms one rank
   weaker no longer clash. A path in a disjunction's arm reads the arm
   where the disjunction holds it while the disjunction meets that arm,
   which part of #700 asks. rk45 to rk50, dj177 to dj182, djl177 to
   djl182 and dir172 leave the ledger with 18 rows of #700.
   **Built further in both ports 2026-11-24** (#482): a disjunction a
   meet or a call leaves is ranked once it settles (`rankSettled`), as
   a written one is when it unifies, so `(*1 | 7) & (*7 | 1)`,
   `pref(1 | 2)` and `number | *1 | *2` are the schema's error under
   `vet` too, and rk60 to rk62 leave the ledger.

44. **`open()`, and the seals it lifts.** Raised 2026-11-11 while
   working through the definition's limits. `open()` reverses a seal,
   which the definition holds as a flag on each map and list, with no
   form that lifts one. Both ports agree on every case probed. `open(v)`
   lifts every seal in `v`, at every depth, and holds `v` open against
   a seal from above: the deep seal of a `close()` around it, or the
   seal a `type()` puts on its instances, so the instances of
   `type(open({...}))`, and `open($.T)`, take keys the definition does
   not declare. `close(open(m))` seals `m` itself and nothing beneath
   it, and `open(v)` beside a sealed term lifts nothing there. Written
   bare, `open()` lifts the seals of every term at its place, at every
   depth and in any order, across separate statements too, and a bare
   `close()` seals the place once its terms have met, and the levels
   beneath it but those held open, so that `close()` wins over
   `open()` at its own place. Neither bare form is a value: the meet is
   a lattice, and its theorems rest on that.

   **Ruled 2026-11-11: all of it.** `open(v)` is a mark, a rider the
   meet carries, read with every seal of `v` lifted, and every seal
   from above stops at it. A bare `open()` and a bare `close()` are
   directives on their place, applied as the document is read and
   before any meet: `open()` holds every term at its place open, and
   then `close()` seals the place's terms as met, as the seal on an
   instance does, its own level whatever holds it open. The meet stays
   a lattice.
   **Built 2026-11-11, `open(v)`**: the rider `Rider.opened`, which
   `expandF` reads with every seal of its body lifted, the body expanded
   first, so the seal on an instance is lifted with it (`Rider.reads`,
   `Val.unseal`, moved beside `Val.unmark` from the verdict, where
   `copy` used it), and which `Val.sealConjuncts` keeps whole, so that
   `restrictF` answers `any` at a level where a conjunct is held open.
   Its parent type keeps it, as a `move`'s does. A spread's template
   keeps a seal written in it, as `copy`'s argument always has, since
   both ports keep it on a member the data adds; both ports lift it on a
   member the sealed map declares, which the definition doesn't. Rows
   op0 on of `test/spec/def-alias.tsv`, 39 in all, and both ports answer
   every one as the definition does.
   **Built 2026-11-12, the bare forms**: the riders `Rider.lifts` and
   `Rider.seals` over `any`, which `Val.directed` reads at the end of
   `expand`, once a term's names have expanded: the terms at a member
   are what each map at its parent declares for its key, wherever the
   document writes it, an element's the same by index, and a
   disjunction's arm, a preference's value and a spread's template each
   a place of its own (`Val.dirIn`, `Val.placeTerms`). `open()` holds
   each term at its place open with every seal in it lifted, and
   `close()` meets the place with `closeSeal`, the restriction of its
   terms read through every term held open at its own level, so that
   `close()` wins there and stops beneath it at a term held open, a bare
   `open()` among them (`Val.atPlace`, `Val.closeConjuncts`,
   `Val.heldOpen`); the places beneath a place come first, so an
   `open()` lifts the seal a `close()` beneath it makes, as `open(v)`
   does, as both ports read it. Rows dir0 on of
   `test/spec/def-alias.tsv`, 114 in all, and dirp0 on of
   `test/spec/def-path.tsv`, 18 in all; both ports answer 105 of them as
   the definition does, and the other 27 alike, listed in the ledger
   under #726: a member's terms from more than one map, which both
   ports fold `close()` into one of and read as a conflict; a member
   held open by one term, which both ports keep open in one order of
   the terms only; a directive at a spread's template's own level, which
   both ports drop; a directive beside a path reference; and `close()`
   at the document's root. A directive beside one disjunction or lone
   preference reaches each of its arms the same day, each arm read with
   the terms beside the choice (`Val.choiceOthers`), as both ports meet
   it in, and the seal on an instance stops at a choice, where it had
   sealed only the maps beside a disjunction and so killed the arms'
   own keys (`Val.choosesArm`); rows dir114 on and o-rows for the type,
   both ports answering every one as the definition does. The
   definition leaves three cases to later work, listed in the README's
   limits: a directive beside two or more choices at one place, a
   declared member's own terms beside a directive in a spread's
   template, and a directive inside a call's argument, a trial, a
   selection's result or a link's template.
   **Built 2026-11-12, the templates**: a spread's template reaches
   every member, so a member's place holds each map's template beside
   what the maps declare for the member's key, the template read at that
   key (`memberTerms`, an element's the same, `elementTerms`), and the
   templates at a place stand together for the members no term declares
   (`Val.directedSpread`), their seal, or the disjunction a place that
   folds reads as, chosen by the member's key so that it stands aside
   for a declared key (`exceptKeys`, a `match` on `key()`). A directive
   in a template beneath a choice makes the place fold (`Val.holdsDir`
   reads templates now), so that the template's declared keys include
   the other terms'. The reading skips a term that writes no directive,
   which it would read as itself (`Val.directed`). Rows dir189 on of
   `test/spec/def-alias.tsv`, 27 in all; both ports answer 6 of them as
   the definition does, and the other 21 alike, listed in the ledger
   under #726: both ports fold `close()` into the template's term or the
   member's and read the other's keys as a conflict.
   **Built in both ports 2026-11-23, the root** (#726): `vet` settles a
   schema written as one meet with a bare directive among its terms
   before the data meets it, as the terms at a key settle, so
   `close() & {x: 1}` refuses `{"x": 1, "y": 2}`, where both ports had
   folded the data in among the terms the seal covers; rows dirp12 to
   dirp14 leave the ledger, its bound 186.
   **Built in both ports 2026-11-23, a template's own level** (#726):
   `vet` settles a schema whose template holds a bare directive beside a
   term before the data meets it, then reads each such template in its
   argument form, `close() & {x: 1}` as `close({x: 1})`, the form keeping
   the template's identity, so a member the data alone adds holds the
   template's terms and no others, and a member the schema declares,
   which met the template among its own terms, doesn't meet it again;
   rows dir93 to dir101 leave the ledger, its bound 177. A member the
   schema declares beside such a template still folds `close()` into one
   of its terms, as the rows dir189 on record. Review of the root's
   change found that settling the schema alone reads a path in it as the
   schema's own value rather than the data's, so that `close() & {x:
   $.y, y: integer}` admitted `{"x": 1, "y": 2}`; neither the root nor a
   template settles first now when the schema holds a path, and such a
   schema folds the data in among the terms a seal covers, as before:
   with `{"x": 2, "y": 2, "z": 1}` both ports answer `valid` where the
   definition refuses `z`. The directive is now found in a meet written
   as a chain, `close() & {x: 1} & {y?: 2}`, at the root as in a template.
   Review of the template's change found that TypeScript's reading of
   paths missed one held in a default, `x: *$.y`, which Go's walk
   reaches, and that a `type()` or `hide()` around a template's term
   stayed on the argument form as a mark; both ports now read the
   default's value, and the form holds each term unmarked, as a
   template does (ruling 39).
   **Built in both ports 2026-11-23, a member held open** (#726): a map
   or a list met with another is held open where either side was, where
   both ports had kept the first side's flag only, so `close()` stops at
   a member a term holds open whichever term comes first; rows dir111
   to dir113 leave the ledger, its bound 171.
   **Built in both ports 2026-11-23, every term at the place** (#726): a
   bag a bare `close()` seals carries that as a mark of its own
   (`dirSealed`), and such a seal takes the keys of every term that meets
   it at its place, so the terms a member gets from several maps, a
   later statement, a spread's template and a declared member, or a
   disjunction's arm are sealed together once they have met. It refuses
   the keys of `vet`'s data, whose bags `vet` marks (`isData`), at every
   level beneath, and a copy a path takes carries a plain seal where it
   lands (`fixSeals`), as the definition reads a sealed place's copy.
   Rows dir102 to dir107, dir177 to dir182, dir189 to dir203 and dir210
   to dir215 leave the ledger, its bound 138, which leaves #726 the six
   rows of a directive beside a path.
   **Built in both ports 2026-11-25, a directive beside a path** (#726):
   a meet that holds a directive's seal, pending or folded into a bag
   (`dirSealed`), beside a path keeps `vet`'s data apart until the copy
   has landed, so the place's own terms meet before the data does and
   the seal takes the copy's keys and refuses the data's. A meet of
   bags and a directive that never met alone, a template's clone at a
   member the data adds or the root's beside a reference, meets alone
   first for the same reason, so `close() & {x: $.y, y: integer}`
   refuses the data's `z`. Rows dirp6 to dirp11 leave the ledger, its
   bound 22, and #726 holds no row. Rows db0 on of
   `test/spec/def-path.tsv`, 183 in all, hold 61 more cases, and both
   ports answer every one as the definition does. The definition has a
   limit of its own here: a path keeps the term of the first round that
   reaches it (`Decls.pathIn`), where the copy beside the directive
   hasn't landed, so `c: $.a` beside `a: close() & $.b` copies `a`
   unsealed, where both ports copy the seal (#998). #726 closes; what
   is left of a bare directive has an issue each: `open()` lifting one
   term's seal only (#995), `close()` beside a default whose value is a
   path (#996), and `open()` in the argument of `pref` or `super`,
   which wants a ruling (#997).

45. **A directive beside two or more choices.** Raised 2026-11-12 by
   decision 44's third slice, which left it a limit: a bare `close()`
   or `open()` at a place that holds two or more disjunctions or lone
   preferences, as in `close() & ({x: 1} | {y: 2}) & ({x: 1} | {w:
   2})`. Each arm of a disjunction is a place of its own, which a
   directive outside it doesn't reach, and the meet of the disjunctions
   is the disjunction of every combination of their arms.
   **Ruled 2026-11-12 (the project's owner): every combination.** The
   directive reaches each combination of the choices' arms, and
   `close()` seals each with the keys that combination declares,
   whatever order the terms come in. Inside a member both ports answer
   so in every order; at the document's root, and where `close()` is
   written beside another term in one meet, both ports fold it into the
   term it meets first, the order-dependence #726 tracks.
   **Built 2026-11-12**: a place whose written terms hold a choice and
   a directive, at the place or beneath it (`Val.folds`,
   `Val.holdsDir`), reads as one disjunction, which the first term to
   hold a choice carries (`Val.leads`), the others reading as `any`:
   each combination of the choices' arms (`choicesMet`), met as
   written and ranked as the meet ranks them (`orMeet`, moved from the
   path reading into `Alias.lean`), each arm under the riders its
   choice stands under and a lone preference as `x | super(x)`
   (`Val.placeChoices`), met with every term at the place, its choices
   read as `any` (`Val.unchosen`), and read as a place of its own
   (`foldPlace`, `Val.directedAt`). The arms of a place that folds are
   read a turn later (`dirF`), a turn for each constructor the term
   holds. This replaces decision 44's reading of one choice with the
   terms beside it (`Val.choiceOthers`), which read those terms twice,
   in each arm and beside the choice, so that a directive in a term
   beside a choice, at a place beneath, sealed that place without the
   keys an arm adds there; every row decision 44 wrote keeps its
   answer. Rows dir153 on of `test/spec/def-alias.tsv`, 36 in all;
   both ports answer 29 of them as the definition does, and the other 7
   alike, listed in the ledger: 6 under #726, where `close()` stands
   beside a term in one meet and both ports fold it into that term,
   and 1 under #714, a preference met with a disjunction under
   `--no-fill`, which both ports read so with or without the
   directive.

46. **A directive inside a call's argument.** Raised 2026-11-12: a bare
   `close()` or `open()` inside a call's argument, as in
   `copy(close() & {x: 1})`. `copy` unseals its argument (ruling 27),
   yet both ports answer this copy as sealed and refuse `{x: 1, y: 2}`.
   **Ruled 2026-11-12 (the project's owner): where the value lands.** A
   directive inside a call's argument acts at the place the call's
   value stands, so `copy(close() & {x: 1})` stays sealed.
   **Built 2026-11-12**: a call whose value holds its argument, `copy`,
   `super` or `pref` (`Fn.landsArg`), over an argument that writes a
   directive, is met with the argument's shape before the directives
   are read (`Val.landed`, `landCall`): its maps and lists unsealed,
   with their keys, each member in its shape and every other term
   `any`, the directives and a term held open kept (`Val.shape`). The
   directive then stands at the call's place, beside the call, and a
   seal it makes lies outside the argument that `copy` unseals. Rows
   dirp18 on of `test/spec/def-path.tsv`, 30 in all; both ports answer
   27 of them as the definition does, and the other 3 alike, listed in
   the ledger under #726: the copy beside a map the place also writes,
   which both ports read as a conflict once they fold `close()` into
   the argument. A directive inside a trial, a selection's result or a
   link's template, or the argument of any other call, still reads as
   `any`, and so does a `close()` beside a call, whose seal stops at
   the call: both stay listed in the README's limits.
   **Built in both ports 2026-11-23** (#726): where a meet's terms are
   gathered (`norm`), a call to `copy`, `pref` or `super` whose argument
   holds a bare directive at its own level beside a term gives the
   directive up to the meet, beside the call over the rest of its
   argument, so `copy(close() & {x: 1}) & {y: 2}` seals the place with
   both keys; `vet` reads such a call the same way at the root and in a
   template. Rows dirp30 to dirp32 leave the ledger, its bound 174, and
   the same holds for `pref` and `super` beside a term, which no row of
   the definition covered and both ports read as a conflict. A directive
   beneath the call's own level, as in `copy({x: close() & {y: 1}}) &
   {x: {z: 2}}`, still seals inside the argument. Review then found the
   lift sealing the data in: `vet` meets a template with the data's
   member, so `{&: pref(close() & {x: $.s})}` admitted a key it doesn't
   declare. A directive now leaves the argument only in a meet of the
   schema's own terms (one with no peer) and not beside a path, and
   `open()` leaves only `copy`'s, as `pref` and `super` keep their
   argument's seals. The definition refuses `{&: pref(open() & close({x:
   1})) & {y: 2}}` with `{"x": 1, "y": 2}`, and reads `v: pref(open() &
   close({x: 1})) & {y: 2}` as an error, as it does with `super`: `open()`
   at the place doesn't reach into the call's value, which keeps the
   seal. Both ports admit both, as they did before; no row covers them.

47. **Modules.** Raised 2026-11-12 while planning P10: the module
   imports `@"corp.example/schemas/service"` and `@"alias:legacy"`, and
   a `#hash` pin on one. The registry and the network lie outside the
   definition by design.
   **Ruled 2026-11-12 (the project's owner): sources the host
   resolves.** A module import reads as a source load whose text the
   calling program supplies, as it supplies a variable's value; routing,
   validity, aliases and hash pins stay with the tools. Built
   2026-11-17: `moduleRef` and `loadPath`, rows lm0 on.

48. **How far completion goes.** Raised 2026-11-12 with the plan for
   completion: whether finishing the definition includes moving both
   ports to it, the 355 rows of `spec/ledger.tsv` among them.
   **Ruled 2026-11-12 (the project's owner): the ledger to zero.** Both
   ports move until the ledger is empty. The divergences between the
   ports in an error's site or wording, about 25, stay outside this
   effort.

49. **A selection over a scrutinee the schema leaves open.** Raised
   2026-11-12 by #403's last case (#743): `x: {kind: string, v:
   match(.kind, "a", 1, "b", 2)}`. With no default arm both ports
   refuse the `match` as `match_none` before any data, in the schema
   and in a body nothing uses, even where the data writes `kind: "a"`;
   with a default arm, or over a scrutinee the schema writes as a
   disjunction, both wait for the data. The definition reads every
   such selection with the data.
   **Ruled 2026-11-13 (the project's owner): with the data.** A `match`
   whose scrutinee, or a `filter` whose source, the schema leaves open
   waits for the data: the data's scrutinee picks the arm, one that no
   arm and no default takes is `invalid`, and where the data writes
   nothing the document is `incomplete`. The definition reads it so
   already; both ports move for a `match` with no default (#743).

   **Built 2026-11-13.** `vetA_iff_data` ties the verdict to `VetA`
   wherever the checker can read the document with the data, since the
   `error` class reads only the names, the alias-cycle rule and the
   schema's form (`vet_error_iff`), so the schema's own reading may keep
   the selection waiting. Rows os0 to os23 of `test/spec/def-path.tsv`
   hold it: a `match` with no default and one with a default, beside
   data that leaves the result to the fill, agrees, conflicts and takes
   no arm. Both ports agree where the `match` has a default. With none
   they refuse it as `match_none` before any data, and its twelve rows
   stand in the ledger. **Built in both ports 2026-11-23** (#743): a
   `match` whose scrutinee generates no value as the output reads it, a
   kind, a bound or a disjunction with no default among its arms,
   waits, read again on each pass until the data settles it, so os0 to
   os11 leave the ledger; a scrutinee that is `nil` or an absence goes
   on as before. Two shared rows of `test/spec/gen-match.tsv` that held
   the ports' earlier reading, `match(1|2, integer, a, b)` and a
   disjunction of three names, now answer `mapval_no_gen`, as the
   definition reads them. A literal now meets a term of the fragment that
   reads no name whatever the bodies hold (`litMeetD`), so a recursive
   body whose own place keeps such a selection waiting leaves no other
   literal meet undecided.

50. **The relative paths in a link's template.** Raised 2026-11-07 by
   P11 (#661): both ports read a relative path in a `refer`'s template
   where the link is written, inside the template, so that
   `x: {m: {k: 2}, n: refer({v: .k}) & path(.m)}` names nothing at
   `x.n.k` and stays `incomplete`, and a link inside the template, its
   address relative, can never resolve. The definition read a relative
   path value there so too, and a nested link's address where that link
   lands.
   **Ruled 2026-11-13 (the project's owner): where the template
   lands.** A link's template reads its relative paths at the link's
   target, as a spread's template reads its own at each member, a
   generator's at each instance and a copy's where the copy stands
   (ruling 26): the template above sends `v: 2` into `x.m`. Both ports
   move, and the definition moves for a relative path value in the
   template (#661).
   **Built 2026-11-13**: placing a document stands the template of a
   `refer` or a `rel` at its link's target, wherever the link stands,
   a step no written path takes (`Seg.lands`, `plArgs`): each relative
   path in it names the place it climbs to from the target, as many
   steps above the target as it climbs past the template (`climb`, and
   `bareTo` for a spread that is one). The reading keeps such a path as
   written (`landsPath`, in `Val.pathsToAliases` and `placePath`), and
   the link's flow reads each from the target it reaches
   (`Val.atTarget`, in `referFlow` and `bodyFlowsOf`), a climb past the
   top `nil`, a link the template carries keeping its own template for
   its own target. Rows ll0 on of `test/spec/def-path.tsv`, 21 in all,
   7 cases in each mode; both ports answer 12 of them as the definition
   does, and the other 9 alike, listed in the ledger under #661: they
   read the template's relative paths where the link is written, so a
   path to the target's member names nothing there and waits, and a
   link the template carries, its address relative, can't resolve. No
   other row moved.
   **Built in both ports 2026-11-25** (#661): a relative path that
   stays inside a `relate()`'s template is marked as it's written
   (`lands`), waits there, and is read at the target once the link's
   flow lands the template, its paths set from the target; the call
   resolves once its template waits for nothing but such paths, and a
   call over one waits with it. Rows ll0, ll9, ll15 and ll18 to ll20
   leave the ledger, its bound 16, and rows lr0 on, 42 in all, hold 14
   more cases that both ports answer as the definition does. A path
   that climbs past the template both ports still read where the link
   is written, where the definition counts the extra steps from the
   target (`climb`); the two agree for a sibling target, as in every
   row, and differ elsewhere, where row `routes-k20` of
   `test/spec/comprehension.tsv` relies on the ports' reading. #1001
   asks for the ruling. A template that is itself a relative path,
   `relate(.t)`, is an `error` here and a link in both ports, noted
   there too.

51. **A `filter`'s child that generates nothing.** Raised 2026-11-07 by
   #674: `filter({x: integer}, any)`. Both ports keep a child that
   already satisfies the condition, as the reference words it, so this
   filter keeps `x: integer` and data `{"x": 3}` meets it, while
   `filter({x: integer}, 1)` drops `x`. The definition tried each
   child's generated data, so a child that generates nothing left the
   filter unmade, and the data read as `invalid`.
   **Ruled 2026-11-13 (the project's owner): as the term it is.** A
   `filter` keeps a child each value of which its condition admits, a
   disjunction read arm by arm, and keeps the child's own term. The
   ports read it so already; the definition moves, deciding the
   question by the order of P5 and leaving the filter unmade only where
   that order leaves it undecided (#674).
   **Built 2026-11-13**: `resolveD` tries each child of a source whose
   normal form is a map or a list as the term it is (`filterTakes`):
   the child met with the condition, read for it where it lands,
   doesn't die and is alike the child (`Val.admitAlike`), so that the
   meet narrows nothing, which is the order, `a` below `b` exactly
   where `a & b` is `a`; a condition's optional member the child leaves
   out reads as none, and a disjunction the meet leaves, where the
   child is none, is read arm by arm, as both ports admit a child. A
   disjunction with no preference among its arms is kept where the meet
   doesn't die, as both ports keep one. The kept children are the
   normal form's own members (`filterFields`, `filterItems`,
   `keptTerms`). A source that generates nothing and holds a call, a
   selection or a `filter` no reading has made yet leaves the `filter`
   waiting (`Decls.filterWaits`, `Val.unmade`), and a source whose
   normal form is no map or list, a preference between two maps among
   them, is tried by the data it generates, as before. Rows ft0 on of
   `test/spec/def-path.tsv`, 45 in all, both ports answering every row
   as the definition does; no other row moved. **Built further
   2026-11-27** for #963: a disjunction that prefers an arm is taken arm
   by arm, each arm read preferring nothing (`filterTakesArm`,
   `Val.unranked`), so that a meet stacking a rank on the preferred arm
   no longer drops it, and `filter({a: *1 | 2, b: 2 | *1, c: 1}, *1 | 2)`
   keeps all three, as both ports do since #1083, while a lone `*1`
   there is dropped, since it admits integers the condition refuses, as
   both ports read it since #1086. Rows fq0 to fq17 of
   `test/spec/def-path.tsv` and fr0 to fr5 of `test/spec/def-gen.tsv`
   hold it.

52. **A `key(n)` in an `emit` body.** Raised 2026-10-23 by Codex on
   #521 (#524): the two ports read a different position. TypeScript
   reads `key(0)` as the piece's position in the whole output and
   `key()` as the key of the field the `emit` stands in. Go reads
   `key(0)` as the piece's position within its own body, restarting at
   each node, and `key()` as the node's index in the selection. So
   `x: emit([1, 2], {match: any, body: ["a", key(0)]})` gives
   `["a", "1", "a", "3"]` in TypeScript and `["a", "1", "a", "1"]` in
   Go. The definition leaves a body that holds a `key(n)` unread.
   **Ruled 2026-11-14 (the project's owner): where it lands.** A
   `key(n)` in a body reads the place its piece lands: `key(0)` the
   piece's position in the output list, and `key()` the key of the
   field holding the `emit`, as `each`'s and `pack`'s templates read
   theirs and as decision 46 reads a value. TypeScript reads it so
   already; Go moves (#524). **Built 2026-11-14**: `emitElemsD` reads
   each element of a body the table writes where its piece lands,
   every earlier node's pieces counted, a list in the body at its own
   indexes and a nested `emit` at its own output's, and a piece that
   reads as absence or carries a mark of its own takes no position, as
   rulings 18 and 24 have a list hold none. Go places each element of
   a body where its piece lands, as TypeScript does. Rows ek0 on of
   `test/spec/def-call.tsv`, 78 in all, both ports answering as the
   definition does but on six, ek72 to ek77, a marked piece, which both
   ports give a position, as #539 records for absence in a list; the
   ledger takes them, and its bound rises to 402. **Built 2026-11-24**
   in both ports: a piece that carries a mark or reads as absence takes
   no position, and the six rows leave the ledger. The same change
   answers #783, a bare `key(n)` in a named table's body. A `key()`
   after an absent element of a plain list still reads the written
   index, which #539 keeps.
53. **Two lone preferences met at one place.** Raised 2026-11-16 with
   the completion plan's third milestone: in
   `x: *{a: 1, b: .c} & *{c: 2}` the path `.c` in one preference's
   value names a member only the other supplies. Both ports leave the
   path waiting, `incomplete`, or `valid` under `--partial`, and the
   definition reads it as an `error`, a path into a place inside a
   preference, while it reads a lone preference beside a disjunction as
   one disjunction, each arm met with each arm. **Ruled 2026-11-16 (the
   project's owner): read as one.** Each lone preference reads as
   `v | super(v)`, as ruling 40 reads it, and two or more met at one
   place meet arm by arm, ranked as the meet ranks them, as a lone
   preference beside a disjunction already does, so `.c` reads `2` in
   the preferred combination, and where both take their parent arms
   each reads its paths where the other holds its value, so `.c` reads
   the parent type of `2`. The definition is built so, rows lq0 on;
   both ports move, the ledger taking twenty-three rows, twenty under
   #700 and three under #704, and the ledger's bound rises to 399.
   **The path that names nothing built in both ports 2026-11-25**
   (#700): each port reads a lone preference that still waits once the
   schema has settled, when nothing more can supply a member, and a
   path into its own place that names no member there is `no_path`, as
   it is outside a preference. A term met beside the preference still
   supplies the member, and as an arm the preference fails alone.
   `maybe` forgives only a path at its argument's top, so a preference
   that holds such a path is an error under it too. Rows lq27 to lq29
   leave the ledger, whose bound falls to 34, and rows sy0 to sy131
   hold both ports to the reading. A declaration's body is read so at
   its own place, as a plain body is, until rulings 59 to 61 are built.
   The same day the walk came to enter a check's pending arguments
   (#981), so a path under `when`, `nof`, `must`, `len`, `contains`,
   `rest` or a bound is read the same, at the check's own place. A
   path under `maybe` inside a lone preference still waits. An arm's
   path into its own place is read at that point too (#982): the arm
   fails where nothing supplied the member, two such arms leave the
   schema none, and rows sa0 to sa32 and sc0 to sc41 hold both ports
   to the arms and the checks. An arm inside a lone preference still
   waited. Both read there now as they do outside one: `maybe` answers
   absence, rows dr0 on, and the arm fails, rows ba507 on, of
   `def-path.tsv`.
54. **A written `nil`.** Raised 2026-11-16 with the completion plan's
   third milestone: both ports read `x?: nil` as a key that must be
   absent and a required `x: nil` as `invalid`, but refuse a written
   `nil` that meets a value in another map with `literal_nil`,
   `y: {x?: nil} & {x?: 1}`, while `x?: nil & 1` forbids `x`; the
   definition read every written `nil` as an ill-formed schema, an
   `error`. **Ruled 2026-11-16 (the project's owner): nil forbids.** A
   written `nil` is no value: met with anything it stays itself, a
   conflict among them; an optional member that holds it is absent, and
   a required one can't be met, `invalid`. A conflict the meet finds is
   still an error. The definition reads a written `nil` as `Val.void`,
   `nil` inside the rider `void`, which `Val.illFormed` passes and which
   the meet keeps against the `nil` a conflict makes and against an atom
   over an argument outside its domain, with any riders and links around
   it, as `type(nil)` is; both ports move on the meet across maps. The
   rows are nl0 to nl89 of the path fragment; the ledger takes nine of
   them and three of the trial fragment's, `must(nil & 1, "m")`, under
   #796, and its bound rises to 411. Both ports moved the same day
   (#796): the map meet keeps a written `nil` against a value, and a
   trial's argument that settles to one waits for the data as one
   written there does; the twelve rows left the ledger, its bound back
   at 399. Two late findings on that change followed: a bound over a
   written `nil` and a choice is still an error, and both ports look
   for a written `nil` in a constraint among an atom's arguments. Rows
   nl111 to nl131 hold both, beside `*nil`'s nl90 to nl110 (#799).
   A bound over a written `nil` alone admits nothing, as one over an
   argument outside its domain does (decision 28): `bndOf` read it as
   the conflict its rider wraps, and waited, where both ports answer
   `invalid` (#807); rows nl132 on. TypeScript reported a written
   `nil` among a built constraint's arguments as `literal_nil` where no
   data met the constraint, and walks them no longer, as Go doesn't
   (#809); rows nl186 on.
55. **A choice a bound's argument settles to one arm.** Raised
   2026-11-16 with #807: `min(nil | 1)`. The definition's normal form
   drops a written-`nil` arm as it drops a dead arm, leaving a
   disjunction of one arm, and `bndOf` refused every disjunction, that
   leftover too (`Val.isChoice`), so `min(nil | 1)` and
   `min(1 | (1 & 2))` read as errors, where a size reads the leftover
   as its arm (decision 16) and both ports read `min(1)`. The question
   first put described the definition as keeping `nil | 1` as a choice,
   and its answer, "it stays a choice", rested on that; put again with
   the reading as it is, **ruled 2026-11-17 (the project's owner): the
   leftover arm is the argument.** A bound reads a choice the meet or a
   dead arm settles to one arm as that arm, as a size does:
   `min(nil | 1)` and `min(1 | (1 & 2))` are `min(1)`, and `min(1 | 2)`
   is still an error. `bndOf` asks `Val.choiceLeft`, as `Val.sizeIll`
   does, and reads the leftover through `Val.soleArm`; both ports read
   so already. Rows nl159 to nl185 and bd174 to bd185.
   A call that reads a value reads the leftover so too since
   2026-11-26 (#1023), as both ports do: `Decls.argArm` for an
   argument of `+`, a function on numbers or a call on bags and text,
   `Decls.memberNF` for a member of a bag one of them folds, and
   `Val.armRead` for the source of `each` and `pack`. Rows oa0 on of
   `test/spec/def-path.tsv`. A preferred arm left alone is not this
   reading: ruling 99 reads it.
56. **An optional key an open map lacks.** Raised 2026-11-17 with
   #377: the order holds a general optional key that an open specific
   side lacks to the specific side's spread template, or to `any` with
   none, since that side admits any value there. Both ports compared
   such a key only where the specific side declares it, so a package's
   next minor release could add `owner?: string` at its open top level,
   though a document holding `owner: 5` was valid before and isn't
   after; fourteen ledger rows held the difference. **Ruled 2026-11-17
   (the project's owner): sound everywhere.** `subsume`, `breaking` and
   the publish gate read the addition as breaking, and an optional key
   is a compatible addition to a closed map only. Both ports move: the
   fourteen rows leave the ledger, its bound 385, four rows join
   `test/spec/subsume.tsv` (a spread, a wider spread, a closed side,
   and a template that reads a path, which is undecided), and the
   package tests that meant an additive change close their maps.

57. **A link with a relative address that a path reference copies.**
   Raised 2026-11-16 by review of #791: both ports kept a copied link's
   target where its original stands, so a copy whose own place holds
   no such node still linked, and canon, which writes the address as
   written, read back to a link that named nothing or another node.
   The definition read the copy where it stands (ruling 26, ruling 50).
   **Ruled 2026-11-16 (the project's owner): where the copy stands.**
   A copied link reads its address from its own place, as every other
   copy reads its relative paths, and a copy whose address names
   nothing there is refused, `rel_unresolved`.
   **Built 2026-11-16** in both ports: after each round, a link the
   output takes is made again from where it stands when its address
   names another node from there (`seatLinks`), a leaf of a relation
   from the relation's field, and a template that is the recursive name
   the link stands in is not sent on from the copy. Six ledger rows came
   to agree, j114 to j116 (#723) and ll6 to ll8, a link a template
   carries reading its address where the template lands. Rows from ld48
   on of `test/spec/def-path.tsv`, 24 in all, eight cases in each mode,
   each answered by both ports as the definition does.
58. **What a relation's range does to its target.** Raised 2026-11-17
   with #777: `relate(t)` meets `t` into each node a link names, so a
   range writes into its target, and a target `t` cannot meet refuses
   where it stands. **Ruled 2026-11-17 (the project's owner): the range
   checks.** It checks its target, judged once the target has settled,
   and writes nothing into it. **Not yet built**: the definition meets
   the range into its targets (`Decls.withRefers`), as both ports do,
   until #777 lands.
59. **A declaration's place.** Raised 2026-11-12 by #738: both ports
   store a declaration as a member of the root map, under a key made
   of its name and its file (`aliasScopedKey`), evaluate its body
   there, and build each use as an absolute reference to that key, and
   the definition models the place (`Decls.bodyRoots`,
   `Decls.placedNames`). So a body's relative path reads from one step
   below the root wherever the declaration is written, a call or a
   bound over a member that a use fills is refused at the declaration,
   a finding names `$.%T.gross`, a path no document can write, and a
   declaration written at a field is reported twice. **Ruled
   2026-11-19 (the project's owner): a declaration has no place, and
   its body is read at each use, as a spread's template is read at
   each member.** At the declaration nothing is evaluated: the check of
   decision 17 stays, in the form `Decls.bodyIll` has, the body read
   with each part that needs a use read as what any use could make of
   it (`Val.unplaced`). Five parts need a use: a hole, a `key(n)` and a
   relative path that climbs out of the body, which need a place, and
   a call and a bound over a member nothing has filled, which need
   data. Each use gets a copy of the body as written, placed there,
   which reads its `key(n)` and its relative paths from the copy's own
   path. A finding at a declaration names the declaration and the
   member, `%T` and `.gross`, with the frame where it is written, and
   carries no `path` and no `pointer`. **Not yet built**: both ports
   and the definition move, in the copies workstream of
   `admin/issue-plan.md`.
60. **A call or a bound over a member still its kind.** Raised
   2026-11-12 by #738: outside a template, a call or a bound over a
   member that is still its kind is refused wherever it stands, with
   data or without, so
   `a: { net: integer, tax: integer, gross: add(.net, .tax) }` vetted
   against `{"a": {"net": 100, "tax": 19}}` is an `error`, though the
   two written as one document generate `"gross": 119`. **Ruled
   2026-11-19 (the project's owner): a residual.** A call or a bound
   over a kind that fits its slot stays as written, as `string` does,
   until data fills it, and generation refuses it at a real path if
   nothing does; a schema alone that holds one is `incomplete`, not
   `error`, and a `type()` definition reads it so too. A kind that
   can't fit the slot, a path that names nothing and a wrong count of
   arguments stay refusals. **Not yet built**: both ports and the
   definition move.
61. **A broken template nothing reaches.** Raised 2026-11-12 by #738:
   decision 17 reads every declaration, used or not, while a template
   is read only at the members there are, so against
   `c: { &: { a: 1 & 2 } }` the data `{"c": {"m": {}}}` is `invalid`,
   `scalar_value` at `$.c.m.a`, with both sites in the schema, and
   `{"c": {}}` is `valid`. **Ruled 2026-11-19 (the project's owner): a
   template is held to the check a declaration is.** A template whose
   body fails the check of decision 17 is the schema's `error` whether
   or not a member reaches it, so both documents above are `error`s.
   **Not yet built**: both ports and the definition move, and a
   document that carries a broken template nothing reaches gains a
   refusal.
62. **A conflict below an eager argument's top.** Raised 2026-10-23 by
   #535: both ports read a conflict anywhere in a trial's eager
   argument as an `error`, so `must({b?: 1 & 2}, "m")`, a conflict at
   an optional member, and `must(len(1) & [1, 2], "m")`, a size
   refusing the count at the meet, are `error`s, where the definition
   calls an argument a conflict only where its normal form is dead,
   which neither is, and refuses the data instead, `invalid`. **Ruled
   2026-11-19 (the project's owner): an `error`, as both ports
   answer.** A conflict anywhere in an eager argument is the schema's
   error, as a conflict the meet finds is (ruling 54). **Built
   2026-11-21**: `Decls.clashes` reads the argument's normal form,
   staged, whole (`Val.illFormed`), so that a conflict at any member,
   one the meet finds, a preference clash, a size that holds a choice
   and a call the reading couldn't make make the trial `nil`, a size,
   the counts of `nof` and `contains`, a `match`'s scrutinee and a
   `filter`'s source alike, and a size's conflict read before its
   domain, so `len({b?: 1 & 2})` is one too. A conflict
   in a spread stays a refusal of the member it's tried on, and an arm
   that holds one drops. Rows td0 on of `test/spec/def-trial.tsv`,
   both ports answering each as the definition does but td93 to td95,
   a branch of `nof` holding a conflict below its top, which decision
   74 settled, built 2026-11-22. The questions of
   #535 about a written `nil` were settled by ruling 54 and #796.
63. **A `match` over the map it is met into.** Raised 2026-11-17 by
   #818: the rule
   `order: match($.order.status, "shipped", { trackingNo: string }, {})`
   reads the record it is met into. Neither port ever
   settles it, answering `incomplete` in the default mode and under
   `--no-fill`, and `valid` under `--partial`, which accepts a
   `trackingNo` of `7`; the definition answers `error` in every mode.
   **Ruled 2026-11-19 (the project's owner): it reads the field.** A
   `match` may read the map it is met into: it reads its scrutinee as
   the rest of the document settles it, without its own arms, picks
   that arm and meets it in, and an arm that would change the value
   its scrutinee read is an error. The four records of #818 then
   answer as the same rule written as a disjunction of the record's
   shapes does. **Built in the definition 2026-11-22**, with decision
   76: `Val.dropSelf` reads each selection whose scrutinee, and each
   `must` whose condition, holds a path into the place it stands at as
   `any`, in the trees the paths read from (`Decls.roundsS`,
   `Decls.roundsD`) and in the schema-only reading (`Decls.preparedS`),
   so the scrutinee reads what the rest of the document holds there,
   without the term, and only the data supplies it. The four records
   answer as the disjunction of the record's shapes does, in rows sr0
   to sr11 of `test/spec/def-path.tsv`. What such a term holds besides
   the path reads with the data, so a conflict in it, and an arm that
   would change the value its scrutinee read, is a refusal, `invalid`,
   not yet the schema's `error`. **Built in both ports 2026-11-22**
   (#818), with decision 76: each port's `match` drives its scrutinee
   with its peer held at its own place (`holdArm`), and a path that
   place answers reads the peer there rather than recursing, so rows
   sr0, sr1, sr6, sr7 and sr9 to sr11 leave the ledger. A scrutinee the
   rest of the document leaves open there, `number` in
   `v: {x: number} & match($.v.x, 1, {y: 1}, {y: 2})`, had both ports
   take the default at once; from the same day, after #916's review, it
   waits and is read again until the data settles it, so the data's
   `x` picks the arm, rows sr51 to sr56. A pattern that reads the
   match's own place is decision 85, and what a scrutinee holding a
   marked member selects by is decision 86.
64. **How a refusal draws its call.** Raised 2026-10-21 by #457: a
   refusal draws the call it refuses again under its frame, and where
   an argument is driven, TypeScript draws the value the engine saw,
   `sum(nil)` for `sum($.missing)` and `join(["a"],1)` for
   `join(["a"], $.k)`, and Go the call as written, while for `upper`
   and `lower` over an argument that failed the two swap. **Ruled
   2026-11-19 (the project's owner): as written.** A refusal draws a
   call as its author wrote it, an unresolved path named and not
   `nil`. **Not yet built**: TypeScript moves for the staged calls and
   Go for `upper` and `lower`, with full-message twins in
   `ts/test/error.test.ts` and `go/hints_test.go`. The definition holds
   no message (decision 3) and doesn't move.
65. **The site of a value inside a call.** Raised 2026-10-16 by #327:
   a reference that names nothing, in the first argument of a call of
   two or more arguments, is sited at the `.` inside it in TypeScript
   and at the call in Go, and the argument's shape moves both sites:
   `must($.t & string, "m")` is sited at the `$` and at the `(`.
   **Ruled 2026-11-19 (the project's owner): the value's own span.** A
   value inside a call is sited where it begins, the `$` of `$.t`, in
   every argument position. **Built 2026-11-24** in both parsers, in
   its general form: an operator's result is sited where it is written,
   a prefix's at the operator and an infix's at its first term, where
   both had sited it at the first token of the whole expression. So a
   later operand, `$.b` in `$.a & $.b`, and a signed number, `+7`, are
   sited where they stand too. The rows of `test/spec/site.tsv` hold
   it, the two rows that pinned a call-site answer are derived again
   from both engines, and the OPEN entry of `test/spec/divergent.tsv`
   is gone. #391 is settled with it. #331 and #685, a hoisted or placed
   value and a call's name, are other shapes and stay open. The
   definition holds no site and doesn't move.
66. **A relation's member under `subsume`.** Raised 2026-11-17 by #819:
   `relate() & { a: path($.x) }` against the same relation one member
   longer is `undecided` in both ports, `sub_unresolved` at the added
   member, since they read an unreduced function on either side as
   `undecided`, and the definition's `leDecD` decides no relation row,
   the identical pair included, so `breaking` passes no change to a
   relation without `--allow-undecided`. **Ruled 2026-11-19 (the
   project's owner): it subsumes where the range admits.** A
   relation's member template admits each address that resolves in the
   document, and every link the specific side makes resolves there, so
   the general relation subsumes the specific link wherever its range
   admits that link's target, and identical relations subsume. **Not
   yet built**: both ports and `leDecD` gain the rule, with shared rows
   for the four documents of #819 and a `breaking` row for a dropped
   transition.
67. **A definition that adds to its copy of a sibling.** Raised
   2026-11-14 by #770: the reference reads a `type()` block written
   whole and one declared empty and filled by statements as one
   definition, but where `C: $.type.A & { k:"y" n:integer }` adds `n`
   to its copy of `A`, both ports accept the whole form, and in the
   statement form TypeScript reads the copy as a sealed instance,
   `closed` at `$.type.C.n`, where Go accepts it. **Ruled 2026-11-19
   (the project's owner): as written whole.** A definition inside a
   `type()` block may add to its copy of a sibling, however the block
   is written, and the seal holds for an instance taken outside the
   block. **Not yet built**: TypeScript moves for the statement form.
   The other four cases of #770 need no ruling: each answers as the
   block written whole.
68. **A declaration in the coverage report.** Raised 2026-11-12 by
   #733: both ports list a declared name as `unused` though a use of
   it checked the data's only leaf, since data never meets a
   declaration's own place, and Go spells the name by its internal
   key, `$.%N@#1`, or by a file's absolute path for a name a
   destructure takes, and counts a taken name twice. **Ruled
   2026-11-19 (the project's owner): no row, and its uses are
   counted.** Coverage counts places, and a declaration has none
   (ruling 59), so it is no row of `declared` or of `unused`; its uses
   count where they land, both ports report the same numbers, and no
   internal key or file path reaches the report. **Not yet built**:
   both ports move. The definition holds no report and doesn't move.
69. **How `@` takes its operand.** Raised 2026-10-23 by #502: `@` took
   everything after it as its operand, so `y: @"./b.aontu" | 3` read as
   `@("./b.aontu" | 3)`, which TypeScript crashed on and Go refused as a
   source not found that it didn't name, while `@("./b.aontu")` loaded
   in TypeScript and failed in Go. **Ruled 2026-11-20 (the project's
   owner): `@` takes only the string right after it.** `@"./b.aontu" | 3`
   is `(@"./b.aontu") | 3`, as the definition writes a load, and
   anything else straight after `@`, a parenthesis, a number or a map,
   is refused where it stands. **Built 2026-11-20**: both parsers end
   the operand at its first token and refuse any other as
   `include_operand`, with rows in `test/spec/file.tsv`. The definition
   holds no parse and doesn't move.
70. **The exactness budget.** Raised 2026-11-21 by P1's last item,
   each read mode's reading of a number. Both ports refuse a
   `bigdecimal` past 4096 coefficient digits or an absolute scale of
   4096, written, computed, or read from data under `--exact-numbers`
   (`decimal_budget`, class `conflict`, which `test/spec/errcodes.tsv`
   calls a rule about the value and not an evaluation bound), while
   the definition's decimals are unbounded. **Ruled 2026-11-21 (the
   project's owner): the definition carries it.** A `bigdecimal` past
   the budget is no value: a literal or a computed result past it is a
   conflict, and data that `--exact-numbers` reads past it is refused,
   `invalid`, as both ports answer. **Built for the data 2026-11-21**:
   `NumText.readExact` in `spec/Aontu/Read.lean` refuses a number past
   the budget, `vetText` in `spec/Aontu/Verdict.lean` reads data that
   writes one as `invalid`, and rows from n0 on of
   `test/spec/def-verdict.tsv` hold both ports to it; `Fn.onDecimals`
   in `spec/Aontu/Arith.lean` already refused a computed result past
   it. **Built 2026-11-21**: the budget is part of the type, a field of
   `BigDecimal` in `spec/Aontu/Data.lean`, so no literal, computed
   answer or number the data writes is a big decimal past it, and
   `BigDecimal.normal` in `spec/Aontu/Arith.lean` answers none past it;
   the arithmetic reads its arguments whatever their size and holds
   its answer to the budget, as both ports do. A literal's check
   against its source as written stays its reader's. No generated row
   moved, and neither port moved.
71. **How the default mode reads a number.** Raised 2026-11-21 with
   decision 70. Without `--exact-numbers`, both ports read a number in
   the data as these cases show: `1e2`, `2^53` and `1e-5000`, whose
   nearest double is zero, are `integer`s, `1.0` and `2^64` are
   `float`s, and a fraction of 5,000 digits is the nearest double;
   `2^53 + 1`, which no double holds, is refused as
   `lossy_integer_literal`, and `1e400`, beyond the double's range, as
   `not_number`, each `invalid`. Under `--exact-numbers` each reads
   exactly, within decision 70's budget. **Ruled 2026-11-21 (the
   project's owner): as the ports read.** **Built 2026-11-21**:
   `NumText.read` in `spec/Aontu/Read.lean` states both readings, and
   `vetText` in `spec/Aontu/Verdict.lean` reads data as written by
   them, with rows from n0 on of `test/spec/def-verdict.tsv`, on which
   both ports answer as the definition does. Neither port moved.
72. **The edges a default brings.** Raised 2026-11-21 by P11's graph
   atoms. Both ports check `acyclic()` and `inverse(k)` on the value
   evaluation ends with, before generation takes a default, so
   `a: d: relate() & acyclic() & (*[path($.b)] | [path($.c)])` beside
   `b: d: relate() & [path($.a)]` generates the cycle a → b → a with
   no `relation_cycle`, and `aontu relations` passes it. **Ruled
   2026-11-21 (the project's owner): the generated edges.** The
   verdict lands at generation, so the atoms judge the edges
   generation writes, defaults taken, and that document is a
   `relation_cycle`. **Built in both ports on 2026-11-26** (#878):
   the relation checks read the value as generation writes it
   (`writtenOf`), through a lone preference and into the arms the
   rank rule picks, the preference of the lowest rank or, where none
   stands, every arm, which generation writes only alike. An arm it
   doesn't take brings no edge and no declaration, so a mirror a
   default writes is found, where it was refused as missing before.
   `aontu relations` on a document whose only atom stands in an arm
   of a disjunction that prefers none answers `error`, the document
   not generating, where it answered `pass`. `reaches`, `view` and
   the library's `graph` keep to the links no disjunction holds
   (#1029). **Built in the definition on 2026-11-26**:
   `spec/Aontu/Graph.lean` reads the edges (`Val.edges`) and the
   declarations (`Val.graphDecls`) from the normal form generation
   writes from, within the arms the rank rule picks, as `Val.links`
   reads a link's template (decision 33), so a default's edges are
   edges. `Holds` says what each atom asks, `vetG` is the verdict and
   `outputG` the output, rows gj0 on of `test/spec/def-path.tsv`.
73. **A broken graph in an incomplete document.** Raised 2026-11-21
   by P11's graph atoms. Beside an unfilled `n: integer`, the cycle
   a → b → a leaves `vet` `incomplete` and `vet --partial` `valid` in
   both ports, and a missing `inverse(k)` reads the same. **Ruled
   2026-11-21 (the project's owner): the atoms wait for generation.**
   An incomplete document's graph is not judged, so `--partial` passes
   it, and a document that generates is judged, `vet` reading a broken
   atom as a refusal at generation, `invalid` (decision 8). **Built in
   both ports on 2026-11-26** (#491): `vet` reads `relationErrors`
   where the document generates and no finding is an error, and never
   under `--at`, with 48 rows in `test/spec/relation.tsv`. A data
   document written in aontu that writes the edges itself is judged
   in every mode, `--no-fill` among them, since the fill has nothing
   to supply. **Built in the definition on 2026-11-26**: `Decls.genForm`
   in `spec/Aontu/Graph.lean` gives the judgement a graph only where
   the document generates, so `vetG` is `invalid` where `vetP` answers
   `valid`, the document generates and its graph breaks an atom, and
   `vetP`'s anywhere else, `--partial` passing what waits. Rows gj0 on
   of `test/spec/def-path.tsv` hold a broken graph beside a member the
   data must give, with and without it.
74. **A conflict below the top of an argument read against a value.**
   Raised 2026-11-21 by building decision 62 (#892): both ports read
   a conflict anywhere in a trial's argument they read against a
   value, a branch of `nof`, `when`'s condition and branches and the
   conditions of `contains` and `filter`, as an argument that admits
   nothing, so `nof(1, {b?: 1 & 2}, {x: 1})` admits `{"x": 1}`, one
   branch counting. The definition reads the conflict where it stands,
   a `b` that admits nothing, so the branch admits `{"x": 1}` as
   `{b?: nil}` does (ruling 54), two count, and the data is refused,
   `invalid`. Both ports tell the two apart: `nof(0, {b?: nil})`
   refuses `{"x": 1}` and `nof(0, {b?: 1 & 2})` admits it. Rows td93
   to td95 of `test/spec/def-trial.tsv`, in the ledger under #892, its
   bound rising to 201. **Ruled 2026-11-22 (the project's owner): the
   whole argument admits nothing.** A conflict anywhere in an argument
   read against a value makes that argument admit nothing, as one at
   its top does (#525), and stays apart from a written `nil` there, as
   decision 62 keeps the two apart in an argument read as the trial is
   built. **Built 2026-11-22**: `Decls.tried` reads each such argument
   as `nil` where its staged normal form doesn't stand, so a call the
   reading couldn't make, a list too long for its size and a
   preference clash count as a conflict does, a written `nil` stands,
   and an argument that computes with a key no position places yet is
   left to be read where it lands. Rows td93 to td95 leave the ledger,
   and rows tl0 on of `test/spec/def-trial.tsv` hold `when`'s branch
   and condition, the conditions of `contains` and `filter`, and those
   three clashes in a branch of `nof`, both ports answering each as
   the definition does.
75. **A written `nil` below the top of `must`'s condition.** Raised
   2026-11-21 by building decision 62 (#894): both ports refuse every
   value where `must`'s condition holds a written `nil` below its top,
   `invalid-arg`, from a check in `must`'s builder that came with
   #686, before ruling 54. The definition reads the `nil` where it
   stands, by ruling 54, so `must({b?: nil}, "m")` admits `{"x": 1}`
   and refuses `{"b": 1}`, and an arm that holds one refuses. Both
   ports read the same `nil` where it stands in a branch of `nof`.
   Rows tn0 to tn17 of `test/spec/def-trial.tsv`, twelve of them in
   the ledger under #894. **Ruled 2026-11-22 (the project's owner):
   `must` reads a written `nil` as ruling 54 does.** **Built
   2026-11-22** in both ports: the check in `must`'s builder refuses a
   condition only for a conflict's `nil`, so a written one stands where
   it is written, and rows tn0 to tn5 and tn12 to tn14 leave the
   ledger, its bound falling to 213. Rows tn9 to tn11, an arm that
   holds a written `nil`, stay, under #907: both ports keep such an arm
   once the data meets it, outside `must` too, so
   `v: {x: 1} | {x: nil}` refuses `{"v": {"x": 1}}`, which rows nl204
   to nl212 of `test/spec/def-path.tsv` hold, in the ledger under #907
   with them, its bound 219 once decision 74 was built. Both ports
   drop such an arm from 2026-11-22 (#907), so those twelve rows leave
   the ledger, its bound 214.
76. **A path in `must`'s condition into the value under trial.**
   Raised 2026-11-21 by building decision 62 (#895): both ports leave
   a path such as `$.v.name` in `v: must(…)` unread, and pass the
   check where it sits in a call or beside another member, so
   `must({x: 1, y: $.v.x}, "m")` admits a value with no `y`. The
   definition reads it in the schema alone, where it names nothing, so
   a call over it is one the reading can't make, an `error` by
   decision 62. Decision 63 ruled the same shape for `match`. Rows tq0
   to tq14, nine of them in the ledger under #895, its bound rising to
   222. **Ruled 2026-11-22 (the project's owner): it reads the field.**
   A path in `must`'s condition into the value under trial reads the
   field as the rest of the document settles it, as decision 63 reads
   one in `match`: `must({x: upper($.v.name)}, "m")` admits
   `{"x": "A", "name": "a"}` and refuses `{"x": "B", "name": "a"}`,
   `must({x: 1, y: $.v.x}, "m")` refuses a value with no `y`, and
   `must({x: $.v.x}, "m")` admits `{"x": 1}`, which the ports and the
   definition both refused. **Built in the definition 2026-11-22**,
   with decision 63 (`Val.dropSelf`): rows sr12 to sr26 of
   `test/spec/def-path.tsv`, which reads the document's paths, where
   the trial fragment had held them as tq0 to tq14 and read none.
   **Built in both ports 2026-11-22** (#895), with decision 63: each
   port's `must` holds back a condition that reads its own place until
   its peer is known, then reads a fresh copy of it with the peer held
   there (`readsPlace`), so rows sr15 to sr23 leave the ledger, its
   bound 201 with decision 77's three rows. A relative path into the
   value under trial, `.name` in `v: must({x: .name}, "m")`, read so
   in both ports the same day (#917): `readsPlace` takes the path the
   reference resolves to, where it had taken an absolute one's written
   steps alone; rows sr27 to sr50 hold it, with the scrutinee
   `.order.status`, which both ports already read.
77. **An unknown call inside a trial.** Raised 2026-11-20 by #870: a
   call to a name that is no built-in, or with the wrong count of
   arguments, is refused where it stands alone, `unknown_function` or
   `func_arity`, and is silent inside a trial in both ports.
   `filter($.xs, length(3))`, with the retired name of `len`, answers
   `[]`, `match(1, nosuch(1), yes, no)` answers `"no"` and
   `nosuch(1) | 2` answers `2`, each with exit 0, and `maybe` forgives
   the unknown name, `[1, maybe(nosuch(1)), 2]` answering `[1, 2]`.
   **Ruled 2026-11-22 (the project's owner): refused wherever it
   stands.** Both refusals are decided when the document is read, as
   an unbound `_` is, so a document that holds such a call is refused
   in a trial's argument, in a disjunction's arm and under `maybe`,
   which forgives a missing referent and never an unknown function.
   **Built 2026-11-22** in both ports: a check before evaluation, as
   for an unbound `_`, refuses the least such call by path, a
   declaration's body included and `maybe()` with no argument left to
   evaluation, with rows from call-unknown-in-filter on in
   `test/spec/func.tsv`. An unknown name has no form in the
   definition's syntax, where `Fn` lists the functions, so the
   definition doesn't move for the name. It moves for a wrong count:
   it reads `v: {&: add(1)}` against `{"v": {}}` as `valid`, an
   unreached template being nothing, so rows x2250 to x2252 of
   `test/spec/def-call.tsv` enter the ledger, its bound rising by three.
   **Built 2026-11-24** in the definition: a document does not stand
   where its schema or a declaration's body writes a call with a count
   its function doesn't take, at any depth (`Val.miscounts` in
   `Decls.illFormedR`), read of the text as both ports read it, so the
   three rows leave the ledger, its bound 61. `Fn.takes` gives each
   function the count both ports' signatures give it, checked against
   both for every function they share. Rows x2322 to x2336 hold five
   more places no reading reaches: the template of an `each` and of a
   `pack` over no member, a result of a `match` another arm takes, a
   list's spread and a member of a spread's template.
78. **A default inside a map, read by a trial.** Raised 2026-11-20 by
   #847: a `filter` condition and a `match` pattern read a member as
   it is written. With `t: &: { surface: *"sdk" | string }` and
   `t: { go: {}, ts: {} }`, `filter($.t, { surface: "sdk" })` answers
   `{}` in both ports, with no finding, though both members generate
   `surface: "sdk"`, and `match` over a map of defaults takes another
   arm than the generated value would. A default at the top of a
   scrutinee is read: `x: *"a" | string` with `match($.x, "a", 1, 2)`
   answers `1`. **Ruled 2026-11-22 (the project's owner): the value
   the member generates.** A trial reads a default inside a map as it
   reads one at the top, so `filter` keeps both members and `match`
   takes the arm that the generated value takes. **Not yet built**:
   both ports move, with shared rows for the issue's two documents,
   and the definition's reading of the shape is taken with them.
79. **A key that holds a dot, in an address.** Raised 2026-10-22 by
   #472 and #475, and 2026-11-16 by #810: an address joins its keys
   with `.`, so a key that holds a dot has no spelling in one. In
   both ports `$.q."."` climbs to the parent, where the definition
   reads the key `.` (`Seg.key`), `path($."a.b")` captures
   `path($.a.b)`, two steps, and a link under the key `"a.b"` is
   reported at the address of the node at `a` then `b`, so `reaches`
   can't name it and `acyclic()` can refuse a document that holds no
   cycle. **Ruled 2026-11-22 (the project's owner): a quoted
   segment.** An address spells such a key in quotes, `$.a."x.y"`,
   wherever an end is written, and a reference, `path()`, `relate()`
   and `reaches` read it back as one step. **Not yet built**: both
   ports move, with shared `graph`, `reach` and relation rows for a
   key that holds a dot beside a nested path of the same text. The
   definition already reads a quoted step as a key, and its printer
   already writes one in quotes.
80. **`*(` before a literal map or list.** Raised 2026-10-19 by #349:
   alone, `v: *([2])` and `v: *({y: 2})` are refused as
   `pref_implicit_bag`, and inside a disjunction the same text is
   accepted and the `*` lost, `(1) | *([2])` answering `1` where
   `(1) | *[2]` answers `[2]` and `(1) | *(3)` answers `3`, in both
   ports. **Ruled 2026-11-22 (the project's owner): a preference.**
   `*(` before a literal map or list is the preference of that value,
   as `*(3)` is of `3`, alone and in a disjunction. **Not yet built**:
   both parsers move, with the grammars under `grammar/` and shared
   rows for the issue's two tables. The definition holds no text and
   doesn't move.
81. **A generator over the bag that holds it.** Raised 2026-11-12 by
   #751: a generator or a fold inside a member, whose data is the bag
   that holds that member, is refused in both ports with a code that
   says the data is no bag, `filter_data`, `each_data` or
   `aggregate_data`. With
   `t: { &: { n: integer, tot: sum(pick($.t, n)) } }` each `tot`
   reads the members' `n` alone, which no `tot` feeds, and the answer
   is `aggregate_data` at `$.t.a.tot`. **Ruled 2026-11-22 (the
   project's owner): it reads the bag where no cycle is read.** A
   generator reads the members of its own bag where what it reads
   doesn't depend on its own result, so that `tot` is the sum of
   every `n`, and a true cycle is refused and named as one. **Not yet
   built**: both ports move, with shared rows for the issue's first
   four documents, and a code for the cycle, if a new one is needed,
   lands with its row of `test/spec/errcodes.tsv`. The definition's
   reading of the shape is taken with the rows.
82. **A file that is not valid UTF-8.** Raised 2026-11-21 by #889:
   both ports replace invalid bytes in a source or an included file
   with U+FFFD and carry on, and count differently where two invalid
   sequences stand side by side, TypeScript writing one for each
   maximal invalid subpart and Go one for the run, so the bytes
   `FF FE` in a string give one file two texts and two hashes.
   **Ruled 2026-11-22 (the project's owner): refused.** A file that
   is not valid UTF-8 is no document (ADR-003): both ports refuse it
   with one new code that names the file and the byte, and no hash is
   taken of text nobody wrote. **Not yet built**: both ports move,
   the code lands with its row of `test/spec/errcodes.tsv`, and
   `test/spec/files/invalid-utf8.aontu` and the rows over it change
   with it. The definition reads text, not bytes, and doesn't move.
83. **A relation's template in a copy.** Raised 2026-11-14 by #779: a
   relation whose template names a subtype of its own type is held
   two ways in both ports. With `D: $.t.N & { k:"d" }` and
   `N: { k:"d"|"f" up?:relate($.t.D) }`, canon prints
   `relate($.t.D)` in `D` and the template unfolded one level,
   `relate({"k":"d","up"?:relate($.t.D)})`, in `N` and in each copy
   of it, so `subsume` can't say that the type admits its own
   subtype and answers `undecided`, `sub_unresolved`. **Ruled
   2026-11-22 (the project's owner): one form wherever it is
   copied.** The template is held by its name in every copy, so canon
   prints one spelling and the two sides compare equal. Canon text
   and hashes change for a document that holds such a relation. **Not
   yet built**: both ports move, with a shared row for the first row
   of the issue's table, and the rows that pin canon and a hash for
   such a document are derived again from both engines. The
   definition's reading of the shape is taken with the rows.
84. **A set of names written without commas.** Raised 2026-10-23 by
   #517: the reference lets a set of names separate them with spaces
   or with commas, and in value position both ports read `{ %a %b }`
   as `{ %a, %b }`. In the two other places that take a set they
   don't: `export({ %a %b })` is accepted and publishes nothing, so a
   take of its names is `import_not_exported`, and as a destructure
   head the spaced form is `no_path` on its first name, at `$.a` in
   TypeScript and at `$.0.a` in Go. **Ruled 2026-11-22 (the
   project's owner): as the comma form.** `export` and a destructure
   head read a spaced set as a value does. **Not yet built**: both
   ports move, with rows in `test/spec/alias.tsv` for both forms. The
   definition's rows write the comma form alone (lx0 on in
   `test/spec/def-path.tsv`), and it holds no text, so it doesn't
   move.
85. **A `match` pattern that reads the match's own place.** Raised
   2026-11-22 by #919, from the review of #916: in
   `v: match(1, $.v.z, {y: 2}, {})` the pattern `$.v.z` reads the place
   the `match` stands at. Decision 63 rules a scrutinee that does, and
   says nothing of a pattern. The definition reads the pattern's path
   in the schema alone, where it names nothing, an `error`
   (`Val.dropSelf` drops a `match` only when its scrutinee reads its
   place), and both ports wait on the pattern for good, `incomplete`,
   `valid` under `--partial`. **Ruled 2026-11-22 (the project's
   owner): it reads the field.** A pattern that reads the match's own
   place reads what the rest of the document holds there, without the
   match's arms, as decision 63 reads the scrutinee and decision 76 a
   condition of `must`: against `{"v": {"z": 1, "y": 2}}` the pattern
   reads `1`, takes its arm, and the document is `valid`, and with
   `"y": 1` it is `invalid`. **Built in the definition 2026-11-23**:
   `Val.dropSelf` reads a selection whose pattern holds a path into
   its own place as it reads one whose scrutinee does, rows sr57 to
   sr62 of `test/spec/def-path.tsv`. **Built in both ports the same
   day**: each port's `match` drives a pattern that reads its own place
   with the peer held there, as it drives its scrutinee, so the five of
   those rows the ledger held under #919 leave it.
86. **What a `match` selects by.** Raised 2026-11-22 by #922, from
   the review of #920: a scrutinee that is a map holding a `type()` or
   `hide()` member, `w: {a: 1, z: type(number)}` beside
   `v: match($.w, {a: 1}, {y: 1}, {y: 2})`. Output leaves the member
   out, `{"a": 1}`; the definition reads the whole value, the member
   included, so an open one keeps the `match` waiting, `incomplete`,
   `valid` under `--partial`; and both ports, which match at once,
   answer `valid` where the scrutinee reads elsewhere, and wait as the
   definition does where it reads the match's own place (#920).
   **Ruled 2026-11-22 (the project's owner): what its scrutinee
   outputs.** A `match` selects by the value its scrutinee generates, as
   the rule of `selectArm` already says, so the `type()` and `hide()`
   members it carries are left out of it, and a pattern can't test a
   marked member of a map scrutinee. The question had said the example
   above takes the first arm; it doesn't, since a path copies its target
   without its marks (decision 27), so `$.w` is `{a: 1, z: number}`,
   its `z` open. Put again 2026-11-23 with that reading, **ruled the
   same day (the project's owner): no exception for a path.** A
   scrutinee read through a path drops the marks as any copy does, and
   waits while the member it then holds is open; the ruling applies to
   a scrutinee that carries its own marks, as
   `match({a: 1, z: type(number)}, {a: 1}, …)` written in place does,
   which selects by `{a: 1}` and takes the first arm. **Built in the
   definition 2026-11-23**: `resolveD` reads a selection's scrutinee
   as the output does (`outputD`), rows os24 to os32 of
   `test/spec/def-path.tsv`, which both ports answer alike, taking the
   first arm for a scrutinee written with its marks. No row reads a
   marked member through a path, which the checker can't read
   (`Decls.readsPD` is false there): the definition waits on it, and
   both ports, which took the first arm at once, wait there too since
   ruling 49 was built. **Built in both ports the same day**, with
   #743: each port's wait leaves out a marked member, an optional key
   and an alias key, as its output does.
87. **A `match` over a scrutinee that generates no value.** Raised
   2026-11-24 by #938. Since ruling 49 was built a `match` whose
   scrutinee generates no value waits for the data, and a kind
   generates none, so `match(integer, integer, "number", string,
   "string", "unknown")` waits, in the definition and both ports. A
   walk over a schema that names each field's kind then can't be
   written, and use case 10's two transforms stopped generating.
   **Ruled 2026-11-24 (the project's owner): select where no data could
   change the arm.** The arms are read in order. Where every value the
   scrutinee admits satisfies the pattern, the arm is taken. Where the
   scrutinee and the pattern admit nothing in common, the next arm is
   read. Otherwise the data decides, and the `match` waits. So
   `match(integer, integer, "number", …)` is `"number"` and
   `match(1 | 2, integer, "a", "b")` is `"a"`, while
   `match(integer, 1, "one", integer, "number", …)` waits, since data of
   `1` would take its first arm, and ruling 49's own case,
   `x: {kind: string, v: match(.kind, "a", 1, "b", 2)}`, waits as it
   did. The definition and both ports move. **Built 2026-11-24** in the
   definition and both ports. "Every value satisfies" is the order
   `subsume` asks: `certainArm` reads `leDecF`, which moved ahead of
   `Verdict.lean` with the order's rules (`Subsume.lean`), the profiles
   going to `Profiles.lean`, and each port reads `subsumeNode` under the
   `values` profile. An arm is passed over where the meet of scrutinee
   and pattern is dead. `leDecF` gained the rows the ports decide and it
   didn't: a whole number under `mulof`, and two patterns, formats or
   grammars written alike. Rows ca0 to ca44 of
   `test/spec/def-path.tsv` and 39 rows of `test/spec/gen-match.tsv`;
   no generated row changed its answer. Over the 3,364 pairs of the
   oracle's subsumption values the three agree but where a pattern
   holds a written `nil` (21 pairs: the ports wait, the definition
   passes the arm over) or a default against a default scrutinee (one
   pair), beside the differences `main` had already, which are filed as
   #962 to #965. Use case 10's transforms take a `number` arm for
   `integer | biginteger`. **#962 built 2026-11-26** in the definition:
   a `filter`'s condition and an `emit` template's `match` take a
   member whose bound sits inside their looser bound, the comparison
   asking the order where the two aren't written alike (`meetAlike`).
   Rows tb0 on of `test/spec/def-trial.tsv` and eo0 on of
   `test/spec/def-call.tsv`.
88. **A key that reads inside an unused declaration's body.** Raised
   2026-11-24 by #942, while building #528. `Decls.bodyIll` reads every
   `key(n)` in a body as any string (`Val.unplaced`), which is right
   for a key that climbs out of the body and too wide for one that
   reads a member inside it: `%T = {a: key(0) & "b"}`, unused, stands
   in the definition and is `scalar_value` in both ports. **Ruled
   2026-11-24 (the project's owner): the definition moves.** A key that
   reads a step inside the body is that step's text at every use, so
   `Decls.bodyIll` reads it so: the step's text where the step is
   inside the body, `""` where the level is negative, and any string
   only where the key reaches the body's own top or above. **Built in
   the definition 2026-11-24**: `Val.keysIn` walks a body with the
   steps from its top and reads each key by `keyUpIn`, and
   `Decls.bodyIll` checks the body so read. A list's element past one
   that could be absence or carry a mark as only a reading shows
   (`Val.evident`) reads its keys from the element down. Rows a378 to
   a419 of `test/spec/def-alias.tsv`, which both ports pass; no other
   generated row changed. Six of #942's seven cases move. The seventh,
   `%T = {a: key(0), b: .a & "q"}`, reads the key through a relative
   path: the path pipeline names the place and reads the bare key at
   the name's own top, so it is any string still. Placing the keys
   ahead of that pipeline needs `Val.keysIn` to keep a term checkable,
   and is left to its own step.
89. **A default that reaches a disjunction through `pref()`, a path or
   a name.** Raised 2026-11-24 by #954, while fixing #482. An arm `*x`
   written in a disjunction is the arm `x` of rank one, with no parent
   type. The definition read a default that arrives another way, from a
   `pref()` call, a path to a lone preference or a name whose body is
   one, as the lone preference it is, its parent type an arm too, so
   `pref(1) | "a"` admitted `3`. Both ports read it as the written arm
   where it settles at once and as the definition did where it settles
   late. **Ruled 2026-11-24 (the project's owner): an arm.** A
   preference that stands as an arm of a disjunction is that arm at its
   rank, with no parent type, however it got there, so a disjunction
   admits what its arms say and nothing wider:
   `level: $.defaults.level | "debug"` beside
   `defaults: level: *"info"` admits `"info"` and `"debug"`. The
   definition moves, and both ports hold the reading whenever the arm
   settles. **Built 2026-11-25** in the definition and both ports. The
   structural reading the first draft made, an arm that resolves to
   `.pref`, reached a `pref()` call and a name and nothing else: a
   path's copy is the place's normal form, where a lone `*1` and a
   written `*1 | number` are one term. So the meet now marks a lone
   preference's parent type with a rider (`Rider.parent`,
   `Val.parentOf`), which admits what the type admits and leaves every
   theorem of the meet standing. The mark stays on what a plain term
   narrows the type to and gives way to a disjunction or a preference
   (`rideLeft`, `rideRight`), as both ports' preference does, `mkOr`
   reads it through where no arm prefers any longer (`unparentArms`),
   and two lone preferences that lead with one rank meet in a parent
   type that keeps it (`tieRest`), so `*1 & *1` is still a default
   alone. `Decls.armStands` then reads each arm of a
   disjunction by its normal form (`Val.loneArms`) once the selections
   are made (`resolveArms`): the arms that prefer, each at the arm's
   written rank added to its own. A `move`'s value is a default, and
   its parent type carried the move where data took another value; the
   disjunction now carries the moves of such an arm on every arm
   (`Decls.armMoves`), as both ports make a `move` in whichever arm it
   is written, which row mv70 holds. Each port reads an arm that hasn't
   settled, a path, a call or a meet, before the disjunction meets a
   term that isn't `top`, with that term held where a path to the
   arm's own place reads it, and waits where the arm still can't be
   read. Rows da0 to da149 and as0 to as5 of
   `test/spec/def-path.tsv`, 165 rows of `test/spec/vet.tsv` and 40 of
   `test/spec/pref.tsv`; no other generated row changed. A star over a `pref()` call or a path,
   `*pref(1) | *2`, loses its arm in both ports, which differ from each
   other on `*pref(1) | **2` (#970), and a default written twice,
   `*1 | *1`, collapses to a lone preference in both (#971).
90. **Two clashing defaults in a spread's template.** Raised 2026-11-24
   by #957, while fixing #482. `x: *1 | *2` is the schema's error. As a
   template, `x: {&: *1 | *2}`, the definition read no error and let a
   member the data gives as `1` pick that arm, and both ports refused
   every member the data wrote, `pref_rank_clash` at the member, with
   the schema itself still standing. **Ruled 2026-11-24 (the project's
   owner): the schema's error.** A template that holds two defaults of
   the picked rank that disagree can give no member a default, so it is
   refused where it is written, whatever the data, as decision 77
   refuses a miscounted call wherever it stands. The definition and
   both ports move. **Built 2026-11-24** in the definition and both
   ports. `Val.illFormed` reads a map's and a list's spread for a
   clash (`Val.tmplClash`), at any depth of the template. A template
   that reads its member is read at each member, so a document with no
   member left it unread: `Decls.templatesClash` reads each template as
   written, and `Decls.unread` joins it to a load left unmade, the
   document's error in `VetP` and `OutputP`. Each port reads a bag's
   template in the pass that ranks a settled disjunction, with its
   calls made by a trial at its own place, unless it holds a key, a
   hole or a path, which a trial there would misread or move. Rows tc0
   to tc47 of `test/spec/def-path.tsv` and 42 rows of
   `test/spec/vet.tsv`; no other generated row changed. A default that
   reads its member's key is no clash where it is written, in all
   three. With data, both ports still leave such a default unresolved,
   which is #465.
91. **A call that waits, inside `contains`, `rest`, `len`, a starred
   branch or a spread's template.** Raised 2026-11-25 by #977, while
   building #432. A call that waits, such as `integer + 1`, neither
   admits nor refuses, and the four forms of #432 wait with it. Five
   more forms answered three ways: `v: contains(integer + 1)` against
   `[]` and `[5]`, and `rest(integer + 1)` against `[5]`, were `invalid`
   in the definition and `valid` in both ports; `len(integer + 1)`
   against `"ab"` was `invalid` in the definition and `incomplete` in
   both ports; `nof(0, *(integer + 1))` against `5` was `invalid` in the
   definition and `valid` in both ports; and `v: {&: integer + 1}`
   against `{a: 5}` was `incomplete` in the definition and `invalid` in
   both ports. **Ruled 2026-11-27 (the project's owner): all five
   wait**, as the four forms of #432 do, so the trial or the size that
   tries the call can't answer yet and `vet` says `incomplete`. The
   definition and both ports move for `contains`, `rest`, `len` and the
   starred branch, and both ports move for the spread's template.
   **Built 2026-11-27**: both ports in #1060, and the definition after
   it: `resolveD` reads `contains`, `rest`, over its template and its
   covers, and `len` through `waitOr`, and `Val.stalls` reads through a
   preference, so a starred branch waits. Rows wx0 to wx44 of
   `test/spec/def-path.tsv` hold the definition and both ports to the
   nine documents of #977 and to the same forms over a value that
   doesn't wait.
92. **A path that climbs past a link's template.** Raised 2026-11-25 by
   #1001, the case ruling 50 left. In `k: 7`,
   `x: {k: 3, n: relate({v: ..k}) & path($.out)}`, `out: {}`, the path
   `..k` leaves the template. The definition read it from the target,
   so the data `{"out": {"v": 7}}` was `valid` there, and both ports
   read it where the link is written, so they took `{"v": 3}`; row
   `routes-k20` of `test/spec/comprehension.tsv` relies on the ports'
   reading. **Ruled 2026-11-27 (the project's owner): where the link is
   written**, as both ports read it: a path that leaves the template has
   left what lands. The definition moves. **Built 2026-11-27**:
   `Val.atTarget` reads a path that climbs past the template from the
   link's own place, and one that stays inside from the target; rows
   lc0 to lc50 of `test/spec/def-path.tsv` hold the definition and both
   ports to it, past the template by one step and two, from deeper in
   it, under a call, past the top, and in a declaration's body. No other
   generated row changed.
93. **A call's data argument that is a path.** Raised 2026-11-26 by
   #1012. In `src: {w: 1, a: {v: ..w}}`, `c: {w: 2, d: each($.src.a, _)}`,
   both ports read `$.src.a` where `src.a` stands, so `d` is `[1]`, and
   the definition read it as a copy placed at the call (ruling 26), so
   `d` was `[2]`. `match`, `apply`, `pack`, `filter` and `sum` split the
   same way, and with `src: {&: {n: key()}}`,
   `match($.src.a, {n: "a"}, "yes", "no")` is `"yes"` in both ports and
   was `"no"` in the definition. **Ruled 2026-11-27 (the project's
   owner): the ports' reading.** A call's data argument is read where
   its target stands, and nothing is placed: `each($.src.a, _)` lists
   the members of what `src.a` generates. The definition moves, and the
   ports, which differ on such a path used as a pattern, come to agree.
   **Built in part 2026-11-27**: `Val.atUses` and `Val.usesAt` leave a
   call's data argument (`Fn.readsData`), a `filter`'s source and a
   `match`'s scrutinee out of the copies, so a relative path in the
   target reads where the target stands, and rows dx0 to dx89 of
   `test/spec/def-path.tsv` hold the definition and both ports to it. A
   `key()` in the target read where the call stands until 2026-11-30
   (#1064): a path at such a position is now read as a second name of
   its own (`dataName`, by `Val.dataRefs`), declared as the term at the
   path with its keys read where the path lands (`Decls.dataBody`, by
   `Val.keysIn` from the path's own steps), with
   `dataRefs_checkableA` and `keysIn_checkableA`; rows dk0 on, and no
   other generated row changing. A `match` pattern that is such a path
   reads so too (ruling 101), and a path in a generator's template
   reads as a copy at each instance (ruling 106).
94. **The edges a default writes, in `view`, `reaches` and the library's
   `graph`.** Raised 2026-11-26 by #1029. With
   `a: {dependsOn: relate() & *[path($.b)]}`, generation writes the edge
   from `a` to `b`, but `reaches '$.a' '$.b'` said `unreachable`,
   `view graph` left the edge out, and the loss report was empty.
   **Ruled 2026-11-27 (the project's owner): they read the edges
   generation writes**, so that the figure and the closure describe the
   document `aontu` writes, one rule for every verb, and a disjunction
   with a default reads as the arm generation takes. Both ports move;
   the definition states the edges already (`Val.edges`).
   **Built**: both ports read so, rows `edge-a-default-writes` on in
   `test/spec/graph.tsv`, `reaches-through-a-preferred-arm` and
   `unreachable-through-the-arm-not-taken` in `test/spec/reach.tsv`,
   and `graph-draws-a-default-edge` and
   `graph-draws-the-preferred-arm-only` in `test/spec/view.tsv`.
95. **Arms where none is preferred, and two points of the graph.**
   Raised 2026-11-26 when rulings 72 and 73 were built in the
   definition. Where no arm of a disjunction is preferred, the relation
   checks read every arm, so `x: {n: acyclic()} | 1` beside a cycle
   under `n` is an error, where the narrower reading, a default alone,
   would leave arms written alike unjudged. And two points follow the
   ports: a hidden edge counts as an edge, and a relation whose field
   has no name for a key, a list's element, takes its relation from the
   nearest field above its address, so `deps: [relate() & path($.b)]`
   writes an edge of `deps`. **Ruled 2026-11-27 (the project's owner):
   the fuller reading, and both points as the ports have them.**
   **Built**: the definition and both ports already answer so.
96. **A stray path in a declaration's body, before rulings 59 to 61.**
   Raised 2026-11-25 by #986. `%T = *{a: 1, b: .d}` is `no_path` whether
   it is used or not, as `%T = {a: 1, b: .d}` always was, so
   `x: %T & {d: 2}` no longer evaluates, where rulings 59 to 61, not yet
   built, read a body at each use. **Ruled 2026-11-27 (the project's
   owner): no exemption.** A declaration keeps the check until rulings
   59 to 61 are built. **Built**: the definition and both ports answer
   `no_path`.
97. **A bare `open()` met with `close()`.** Raised by #997: both ports
   lift the seal for a bare `open()` in the argument of `copy`, `pref`
   and `super` alike, where the definition lifts it for `copy` alone, as
   in `v: pref(open() & close({x: 1})) & {y: 2}`. **Ruled 2026-11-30 (the project's owner):
   `open()` and `close()` cannot unify.** A bare `open()` met with
   `close(..)`, or with a bare `close()`, in the same meet is an error,
   in the argument of any call and outside one, so
   `open() & close({x: 1})` is an error, where all three answered
   `valid`. `open()` still lifts a seal that reaches it another way:
   `b: open() & $.a` over `a: close({x: 1})` stays valid. **Ruled
   further 2026-12-03 (the project's owner)**, on three choices the
   building needs. The meet is a conflict where it stands, as `1 & 2`
   is: an error at a place of its own, and in an arm of a choice it
   fails that arm alone, so `v: (open() & close({x: 1})) | string` is
   left with `string`. Its code is `seal_clash`, class `conflict`. And
   only the operands of one written `&` chain clash, parentheses
   included, as in `open() & ({x: 1} & close())`. Two maps' members at
   one key, `v: {x: open()} & {x: close({y: 1})}`, and a template's
   `open()` over a member's `close()`,
   `v: {m: close({y: 1}), &: open()}`, stay valid, and so does a
   name's body met with a map, `%T & {x: open()}`. **Built 2026-12-03**
   in both ports and the definition. The rule reads what one meet
   writes, so the definition states it as the reader's, as it does the
   reading of `|` and `*`: `Val.readSeals` in `spec/Aontu/Clash.lean` is
   the term the reader carries, each meet that writes a bare `open()`
   beside a `close` among its operands (`Val.operands`,
   `Val.sealClash`) read as `nil`, and the oracle judges each case as
   read (`readCase` in `spec/Oracle/Base.lean`). It can't be a rule of
   the expansion: a name declared twice meets its bodies with a meet no
   one wrote, and so do two statements at one key. Each port's parser
   marks the `&` chain as it reads it, a parenthesised chain read
   through, and the meet answers the conflict `seal_clash` where it
   would unify. The reader that writes a document as terms
   (`ts/scripts/defterm.cjs`) carries the parser's mark, since a
   repeated key adds its terms to the first statement's chain only
   after the parse. A term an include loads is its own file's, so the
   meet that includes it writes neither call, and `open()` lifts a seal
   an included file brings as it did. Rows `sx0` to `sx104` of
   `test/spec/def-alias.tsv` and `sxp0` to `sxp23` of
   `test/spec/def-path.tsv` hold all three to 43 cases, and 24
   generated rows that wrote such a meet moved with it (`dir30` to
   `dir35`, `dir42` to `dir47`, `dir96` to `dir98`, `dirp27` to
   `dirp29`, `db18` to `db23`). Two spellings the ports and the
   definition read apart before, `(open() & {y: 2}) & close({x: 1})`
   and `open() & close({x: 1}) & close({y: 2})`, agree as the clash. The
   definition can't tell a list an arm reads as its own length from
   `close([..])`, which is the same term, so a reader of text decides
   the clash of the text. What is left of #997's question is a seal
   that reaches the `open()` another way through `pref` or `super`,
   #1156: `v: open() & pref(close({x: 1})) & {y: 2}` and
   `pref(open() & %T)` over a sealed `%T` are valid in both ports and an
   error in the definition, whose `Val.unseal` stops at a call, where
   decision 44 lifts every seal at the place; both ports keep the seal a
   path brings into `pref` beside the `open()`. The probes also found
   #1157, older than the ruling: a copy of a place that separate
   statements give a bare `close()` and a bare `open()` is sealed in
   both ports and open in the definition.
98. **A bare `close()` and the value its place ends up with.** Raised by
   #998: `a: close() & $.b` and `a: close() & copy($.b)` seal the value
   the place ends up with in both ports, and a copy of the place with
   it, where the definition's seal stops at a call and a path keeps the
   unsealed term of the round that first reaches it. **Ruled 2026-11-30 (the project's owner):
   it seals that value, whichever call made it.** **Built 2026-12-02**
   in the definition, for the two cases #998 raised. A seal reads a
   call whose value holds its argument, `copy`, `super` or `pref`, as
   that argument (`Val.argOf` in `spec/Aontu/Alias.lean`, read by
   `restrictF`), a choice inside it as `any`, so a bare `close()`
   beside such a call, and the seal on a definition's instance, take
   the keys the call's value declares at every level. Where a path no
   round has read yet stands at a place a bare `close()` seals,
   `Val.atPlace` leaves the directive on the term: the first round's
   term is what a path to the place copies, and it held no seal. Where
   that copy's name is expanded, `Val.settle` applies the directive as
   a seal on the value, so the copy is sealed with the keys its paths
   hold by then and writes no directive where it lands, and a bare
   `open()` beside it lifts the seal as any other. Rows sv0 to sv89 of
   `test/spec/def-path.tsv`; no other generated row changed. Neither
   port moves here. What is left of the ruling is #1128: both ports
   leave a member open that arrives by a path beneath the sealed place,
   and a `match` beside the directive; the definition leaves a call
   whose value is a choice unsealed, and a `copy` of a value held open;
   and all three leave a generator beside the directive open.
99. **A preference under `+`.** Raised by #1026. **Ruled 2026-11-30 (the project's owner):
   `&` distributes over `|`, and the standard rules read what is
   left.** So `(*1 | string) & integer` is left with its one preferred
   arm, `*1`, and `+` reads its value, and a written `*1 | integer` is
   still a choice, so `+` waits and `x: (*1 | integer) + 1` is
   incomplete. Both ports answer so. **Built 2026-11-30** in the
   definition. `Val.lonePref` reads a preference alone as its value: a
   lone `*x` by the mark the meet puts on its parent type
   (`Val.isParent`), whatever a meet has narrowed that type to, so
   `*1 & min(0)` and a default the data repeats read as the default
   too, which they didn't; and the one preferred arm a meet or a dead
   arm leaves of a choice, its own value read through a choice the
   meet settled (`Val.armLeft`). A written `*x | super(x)` no longer
   reads as a lone preference, since its second arm carries no mark.
   Every call that reads its operand so moves with `+`: `add`, the
   folds, `sort` and `join`. Rows po0 to po140 of
   `test/spec/def-path.tsv`, which both ports pass as they stand; no
   other generated row changed. Two things the probes found stay open.
   Both ports widen the arm left alone to its parent type, so
   `(*1 | string) & integer` takes `2`, which ruling 89 and the
   definition refuse (#1107). And where several defaults of one value
   are left, `*1 & *1` or `*1 & (1 | string)`, both ports compute and
   the definition waits (#1108).
100. **How two `meta()` records merge.** Rule 052 of the migration, which
   only the tools read and the definition left out with the syntax.
   **Ruled 2026-11-30 (the project's owner): the definition states it.** **Built
   2026-12-02** in the definition. `Record.union` in
   `spec/Aontu/Annotation.lean` is the union of some records: each key
   with every value any of them holds, each once by its text, the
   keys and each key's values in the code-point order of their text,
   as `unionRecords` in `ts/src/rider.ts` and `unionRiders` in
   `go/rider.go` make it. The text is the value's canon text, but for a
   `deprecate` record, which holds its `msg`, `use` and `since` where
   each is a string (`Record.deprecation`) and reads each as the string
   it is (`Rider.recordText`), as both ports do. `Record.unionTexts` is the
   union as canon writes it, `Record.unionTexts_comm` and
   `Record.unionTexts_idem` prove it the same in either order and
   unchanged when the records arrive twice, and `Record.union_texts`
   ties the values to the texts. `Val.riderRecords` reads the records
   a normal form carries under one kind of rider, which the meet
   leaves as layers, and `Record.layers` writes a union as canon does,
   a record to each layer. `Data.canon?` states the canon text of a
   record's value for an integer, a string, a boolean, `null`, and a
   list and a map of those. Rows rd0 to rd34 of `test/spec/def-gen.tsv`,
   the first generated `canon` rows, hold both ports to it: `meta`
   records and `deprecate` records, in either order, twice over, in
   three layers, through a path's copy, values of several kinds
   under one key, the two texts where they order two strings
   differently, what a `deprecate` record drops, and values that are
   no integer under their records. Neither port moves. Not stated yet: the canon text of
   a number that is no integer, and how a disjunction's arms pool their
   records where one arm drops as another's duplicate.
101. **A `match` pattern written as a path.** Raised by #1058 while
   ruling 93 was built: Go reads it where its target stands and
   TypeScript as a copy placed at the call. **Ruled 2026-11-30 (the project's owner): where
   its target stands, as the scrutinee is read under ruling 93.**
   **Built 2026-12-02** in TypeScript and the definition. TypeScript
   drove a pattern as any term and now drives it as it drives the
   scrutinee, reading a path there where its target stands
   (`MatchFuncVal.unify`), as Go's staged arguments always have. The
   definition read a pattern as a copy too: a pattern is now a data
   position wherever the scrutinee is one, at any depth of the pattern
   (`drPairs`, `auPairs` and `usPairs` in `spec/Aontu/Paths.lean`). A
   result stays a copy placed where the `match` stands (ruling 26).
   Rows pp0 to pp47 of `test/spec/def-path.tsv` and six rows of
   `test/spec/gen-match.tsv`; no other generated row changed.
102. **`view`, `reaches` and `graph` where no arm is preferred.** Raised
   by #1061 while ruling 94 was built: both ports leave such a
   disjunction's links undecided for these verbs, where `relations` and
   the definition read every arm (ruling 95). **Ruled 2026-11-30 (the project's owner): they
   read every arm.** **Built 2026-12-02** in both ports. The graph
   walk, `walk` in `ts/src/graph.ts` and `graphWalk` in `go/graph.go`,
   is one reading for every verb now: a disjunction as the arms
   generation picks, its default or every arm where none is preferred,
   which is what `Val.edges` and `Val.graphDecls` read. The list of
   undecided positions, `disjunct` in the library's graph, and the
   `edges_in_disjunct` loss of `view` have no source left and are
   gone. An edge that two arms write at one position is one edge,
   where the walk listed it once for each arm, so `relations` reports
   its finding once and `view` counts one position. `reaches` takes a
   node inside an arm the walk reads as an endpoint (`nodeAt` in
   `ts/src/reach.ts` and `go/reach.go`), where its lookup went through
   maps and lists alone and refused a node its own edges start from.
   Seven rows of `graph.tsv` and one of `view.tsv` change, and nine
   rows of `graph.tsv`, two of `view.tsv`, nine of `reach.tsv` and one
   of `relation.tsv` are new: 22 probe documents and the 16 graph rows
   agree in both ports and with the definition's edges. The definition
   doesn't move. Two differences found on the way are older than the
   ruling and stay: a link beside `unique()` or `len()`, which the
   meet leaves as written, is an edge in both ports and none in
   `Val.edges` (#1132), and the ports part on an endpoint that names a
   list's element oddly, `length` or `00` (#1133).
103. **A list literal as a `match` or `filter` pattern.** Raised by
   #1070: both ports read it as sealed to its own length, at any depth
   of the pattern, where the definition reads it open. **Ruled 2026-11-30 (the project's owner):
   sealed to its own length, as an arm of a disjunction is.**
   **Built 2026-11-30** in the definition, with no new rule. The
   convention in `spec/Aontu/Syntax.lean` now names a pattern of
   `match` and the condition of `filter` beside an arm, and the
   converter that reads the hand-written rows as terms follows it
   (`armTerm` in `ts/scripts/defterm.cjs`), so the six rows of
   `gen-filter.tsv` and `gen-match.tsv` that differed agree. The
   oracle's printer gives no text to a pattern that holds a list left
   open with no spread (`looseList`), since that text would read back
   sealed, and two cases write such a list sealed for it, rows td51 to
   td53 of `def-trial.tsv` and wt30 to wt32, their verdicts as they
   were. Rows pl0 to pl131 of `test/spec/def-path.tsv`, which both
   ports pass as they stand; no other generated row changed. The
   converter also stops dropping a `neq` argument the parser hasn't
   read as a value, so `filter-neq-relative-arg` agrees, and
   `neq-path-ignores-a-string-spelling`, which agreed only for want of
   its argument, differs as its neighbours do (#474). What the ruling doesn't reach stays
   open as #1112: a list that reaches an arm or a `match` pattern by a
   name, a path, `open()` or `copy()` is its own length in both ports
   and open here, and `filter` reads such a list open in all three.
104. **A call or an operation over a relative path, at the top of a
   place a path copies.** Raised on #1073 by `hide-computed-pack-copy`:
   the ports read `"|" + .se`, `.n + 1` and `upper(.se)` at the target
   and make a fold, `sum(.l)` or `join(.l, "-")`, again at the copy
   (#944), where the definition makes each again at the copy. **Ruled 2026-11-30 (the project's owner):
   each is read where the place stands, as a bare
   relative path there is.** **Built 2026-12-02** in the definition and
   both ports. The definition asked whether a place's terms hold a
   relative path at any depth, and copied the place where they did.
   `Decls.relTarget` in `spec/Aontu/Paths.lean` asks now what the terms
   hold beneath their top (`Val.underTop`): the members of a map, the
   elements of a list, a spread's template, the arms of a disjunction
   and the value of a default, `*x` or `pref(x)`. A place that reads
   its own place at its top alone, in a call, an operation, a meet, a
   rider or a generator's source, is no copy, and a path reads its
   value where it stands. A name used at the top is read by what its
   bodies hold beneath theirs (`Decls.deepName`), so `%T = {v: ..x}`
   still copies and `%T = .n + 1` doesn't. The ports read such a place
   at the target only where the target was made before the path was
   read: with the path written first each copied the call unmade and
   made it again at the copy, or failed to, and a fold was made again
   in either order (#944). A path now waits for a call or an operation
   still to be made at the top of its target (`pendingCall` in
   `ts/src/val/RefVal.ts` and `go/ref.go`), a default and a call that
   reads where it stands, `key()`, `path()`, `move()`, `super()` and
   `relate()`, aside, and looks through a call that only wraps a
   value, `close`, `open`, `copy` and the riders, to what it wraps. The
   data a call reads (`Fn.readsData`) stands at the top whole, a list
   written there too. A path that waits so, or on a `hide()` or a
   `type()` still to settle, is reported as the call it waits for is,
   incomplete, where the second was a reference error and so `invalid`
   (`waits` on the path, `bagGenable` in `ts/src/val/BagVal.ts`,
   `genable` in `go/mapval.go`). Rows tp0 and tq0 on of `test/spec/def-path.tsv`,
   64 cases in the three modes, hold all three to it, each against the
   value the place holds and the one a copy would make, with four rows of
   `ref.tsv` for a wrapped map whose member can never be made. Of 135
   probe documents the three agree on all but three, a place that holds
   a call at its top and reads its own place beneath as well (#1136). No other row moved, generated or
   hand-written. #1073 keeps its two other rows,
   `atom-relation-member-is-a-link-target` and `null-guard-generates`.
105. **`close()` and a spread's template.** Raised by #1103: the
   definition seals every level `close()` holds, and both ports leave a
   spread's template open. **Ruled 2026-11-30 (the project's owner): it seals the
   template.** **Built 2026-12-02** in both ports. The definition's
   reader seals the literal maps and lists `close()` holds, so each
   port seals a template written as one: `sealTree` in
   `ts/src/val/SealVal.ts` and in `go/seal.go` holds it as a sealed
   copy, a template of its own to the members that met the open one,
   and the sealed bag meets it again, so a member the value declares
   meets the seal as one the data adds does. `open()` around the value
   leaves the template's seal, as `Val.unseal` does, and `open()`
   around the template holds it open. The parent type of a bag keeps a
   template written as `close(t)`, sealed, where both ports read it as
   `any` (`superTemplate`). A template that is a name, a path, a meet
   or a call is left as written, as the reader leaves it, where a
   member that arrives so is sealed by both ports: #1124 asks for a
   ruling. Rows ct0 to ct146 of `test/spec/def-path.tsv`, with
   `close-seals-a-list-template` on of `test/spec/seal.tsv` and
   `vet-close-seals-a-template` on of `test/spec/vet.tsv` for the
   spelling with no inner `close`, which the oracle's printer never
   writes; the row `self-spread-residue-closed` of the subsume contract
   is no longer awaited, and no other row changed. One finding has no
   row: the definition seals a member the sealed value declares before
   its template reaches it (#1123).
106. **A path to a `key()` in a generator's template, and to a key a
   generator made.** Raised by #1105, with the first row of #1072: both
   ports read the target's text there, where a written member and a
   spread's template read the key where the copy stands. **Ruled 2026-11-30 (the project's owner):
   where the copy stands (ruling 26).** So
   `each([1], {v: $.src.a.n})` over `src: {a: {n: key()}}` is
   `[{"v": "0"}]`, and `e: $.d.a.k` over `d: pack($.n, {k: key()})` is
   `""`, as the definition answers. A relative path in a map such a
   template copies reads where the instance stands too, and is
   `no_path` where it names nothing there, as both ports answer.
   **Built 2026-12-02** in both ports and the definition. The ports
   read the target's key only where the target was made before the
   path was read: a path cleared the mark that has its target read
   again, the `key()`'s own among them, so the key was read again at
   the copy with the path written first and not otherwise. A path now
   keeps every mark of a place where one of them is a call reading
   where it stands (`placed` in `ts/src/val/RefVal.ts`, `placedCall`
   in `go/ref.go`), so a `key()` reads the key of the place its path
   stands in, in either order, with the terms it was met with,
   `key() & "a"`. The first commit kept the call's own mark alone, and
   the review found that a literal met with the key was then lost at
   the copy. A wider test, which also looked through what an operand
   had read, was tried and taken back: it hid a copy of `hide(key())`
   and made the keys of data a call had read again. The
   definition left a generator's template out of the copies
   (`Val.atUses`), so a path there read the target's value. No written
   position names an instance, so `Decls.placed` in
   `spec/Aontu/Paths.lean` now writes out in each template what a use
   there copies (`Val.inlined`, `Decls.tmplCopy`): what the document
   writes at the place a path names, or a name's bodies, as written,
   met with what the data writes there, each instance reading its
   relative paths where it stands. It does so in the template of an
   `each`, of a `pack` and of a spread and in a `filter`'s condition,
   for a path to one place (`fixedPath`), a relative one that climbs
   out of the template among them, and for a name whose body reads its
   own place; the data a call reads, a `filter`'s source and a
   `match`'s scrutinee and pattern stay as written, as outside a
   template, and so does a use of a definition, whose copy is an
   instance (#1137). What it writes out has its marks lifted and its
   declared identity dropped, as a reference copies a value
   (`Decls.env`): the review found a hidden place staying hidden in
   the instance. `inlined_checkableA` and `tmplCopy_checkableA`
   keep the result terms the checker reads. Rows ti0 and tk0 on of
   `test/spec/def-path.tsv`, 84 cases in the three modes, hold all
   three to it, each against the value the copy reads at the instance
   and the one the place holds; 42 of the key rows fail on the ports
   as they were. No generated row moved. Two hand-written rows did,
   both read three ways: `ref-reads-generated-key` of
   `test/spec/gen-key.tsv`, the first row of #1072, now `""`, and
   `filter-in-pack-member-index` of `test/spec/gen-filter.tsv`, whose
   condition read the member's `id: key()` by the path `...id` and so
   reads the key of its own place now, as a written member always did
   and as the definition always answered; the row names the member's
   key by `key(3)`, and the old spelling stays as
   `filter-in-pack-member-path-to-its-key`. Of 216 probe documents the
   three agree on all but those of four families, which #1137 holds: a
   path to a member a generator made, a definition used in a template,
   a path inside one instance to a sibling, and the two spread rows of
   #1072. Four more are older than this ruling: a spread's template
   that reads a sibling it supplies (#691), a default written with `*`
   over such a map in a template (#1138), a relative path as the key
   of a `pack` (ruling 7 of C2), and a `key()` inside an operation, a
   call or `hide()`, whose target's key a path in a template still
   keeps, with two orders where TypeScript and Go part (#1141).
107. **A path in a `match` result not taken.** Raised by #984 and the
   probe of #1095, whose check is narrower than the definition's. **Ruled 2026-11-30 (the project's owner):
   the definition's rule is the contract.** Every path in
   a result not taken names something in the schema's final tree: a
   sibling conjunct and the taken result count, and the untaken result's
   own members and the data do not. **Built 2026-12-02** in both ports.
   A `match` evaluated only the result it took, so a path in another
   was never read. When it selects, it now records the paths of the
   results it doesn't take, placed where it stands (`taking` in
   `ts/src/val/MatchFuncVal.ts`, `matchTaking` in `go/generate.go`),
   and once the passes are done each one that names nothing in the
   settled tree is `no_path` (`ts/src/unify.ts`, `go/unify.go`), as a
   link's target is checked there, one record to a path and the
   place it stands, so two matches met at one place are each held to
   their own. A trial records none, whatever a call inside it does to
   the trial's flag: a match made in a `filter`'s condition or in a
   disjunction's sandbox is no part of the document.
   `strictRefs` in `ts/src/val/PrefVal.ts` and `go/pref.go` walks a
   term nothing evaluates for the paths that must name something, as
   `Decls.strictPaths` does: none at the top of `maybe()`, none in a
   `filter`'s condition, none that is the data of an `at` at the top of
   `maybe()`, and no relative one in the template of an `each` or a
   `pack`, which each member reads. The review found the three points
   the first commit missed here: the record was kept by place alone,
   `maybe()` cleared the trial's flag, and `at`'s data wasn't let be. `when` and `nof`
   report a path in their argument that leads below their own place
   once the document has settled, where they waited: a check's
   argument supplies no member, whatever it holds itself
   (`strictStray`). That is the other half of #984, taken from #1095
   with the same walk. Probes of the second commit found three more
   points. Go set the record aside in a check's argument, where
   TypeScript kept it and the definition holds a `match` there to its
   results; a `maybe` in a check's argument lost its call once the
   trial read it, so its path was reported; and an argument's own
   members counted. A check's trial now carries a flag (`checkArg`,
   set by `trialArg` in both ports), under which a `maybe` whose path
   still waits stays a `maybe`. The second review found one more: a
   path under a rider beneath `maybe()`, as in `maybe(hide($.zz))`,
   was reported, where `Val.forgiveAt` keeps the forgiveness through
   a rider and drops it at a default, and the walk now does both.
   The third review found two. The spelling `path()` takes was read as
   a path that has to name something, where the definition holds it as
   an address (`Val.addr`) and reads nothing there: the walk lets a
   path handed straight to `path()` be, in both ports, and still reads
   an argument `path()` computes from. And TypeScript and Go parted on
   a check in a result not taken whose argument is a map, a list, a
   meet or an operation: TypeScript's instance of the result puts a
   check's arguments at their positions in its list of them, so a path
   in one climbed from a level too deep, where Go and the definition
   read it from the check's place. The TypeScript walk now reads a
   check's arguments where the check stands (`strictRefs`). A sweep of
   every built-in call in a result not taken found no other call that
   takes a spelling.
   The fourth review found three. A relative path in a link's template
   was reported, where the definition places the template at the
   link's target (`plArgs`) and keeps the path for it: the walk lets a
   relative path in the template of `relate` be, as it does a
   generator's, and an absolute one still has to name something. A
   path that climbs off the top was dropped with the paths that have
   no place yet, and is recorded and reported now, since it names
   nothing; one with a variable step is still left unread (#1149).
   And TypeScript read a position the settled list doesn't hold as
   naming something, where Go and the definition read it as they read
   a map's member (`namesNothing`). A generator of such documents then
   ran 900 of them through both ports and the definition: the ports
   print the same text on every one, and the definition reads 19
   otherwise, each a generator's template in a result not taken
   (#1147).
   Rows up0, uq0 and ur0
   on of `test/spec/def-path.tsv`, 181 cases in the three modes from
   `spec/Oracle/UntakenPaths.lean`, hold both ports to the definition,
   which didn't change; 297 of the 543 fail on the ports as they
   were. Row i35 of `test/spec/def-gen.tsv` holds a variable step in a
   result not taken that names something. No other row moved,
   generated or hand-written. Of 677 probe documents, 553 of which the
   definition reads, and the 900 generated, the three agree on
   all but six families: a `match` whose
   scrutinee the data settles, where the definition reads any path into
   the place as naming nothing and the ports check the results in the
   run with the data (#1142), a disjunction inside a result, with a
   `filter` inside a lone default (#1143), what a check's argument
   reads below its own place outside `when` and `nof`: in `contains`
   and `rest`, in a lone default, in an arm or a spread's template,
   and under `maybe` beside a value (#1146), a generator's template in
   a result not taken, which the definition reads at the members the
   result taken holds (#1147), a link written alone, whose template's
   paths the ports read where it stands (#1148), and a path with a
   variable step (#1149). #1095 is superseded, and
   #1096, stacked on it, still wants its own branch from `main`.

108. **`at` under `maybe` beyond its whole argument.** Raised 2026-11-27
   by the definition of `at` (C1 of the lang refinement plan). In
   `maybe(at($.m, b) & 2)` and `maybe(at($.m, b) | 3)`, both ports read
   a step that names nothing as absence, and the definition, which
   reads only the direct form `maybe(at(…))` and nested data, gave an
   error. **Ruled 2026-11-28 (the project's owner): the ports'
   reading.** `maybe` reads its whole top, meet sides, arms and riders
   included, and an `at` anywhere in it counts as a reference, as
   ruling 2 of that plan says. The definition moves. **Built
   2026-11-30**: `resolveD` reads an `at` at a side of a meet, in an arm
   or under a rider through `atMissTopD`, `fillAtD` and `maybeAtOf` in
   `spec/Aontu/Verdict.lean`, and `Val.forgiveAt` forgives the data of
   any `at` there; rows am0 to am71 of `test/spec/def-path.tsv` hold
   the definition and both engines to it, and no engine changed. Two
   arms that each name nothing, `maybe(at($.m, b) | at($.m, c))`, are
   absence in the definition and `empty` in both engines, as
   `maybe($.m.b | $.m.c)` already was, and have no row.
109. **A refused key under `maybe`.** Raised 2026-11-27 by the same
   definition. In `maybe(at(at($.m, true), b))` the inner key is of the
   wrong kind: both ports answered absence, the inner `func_arg`
   becoming a nil the outer `at` reports as `no_path`, and the
   definition gave `func_arg`. **Ruled 2026-11-28 (the project's
   owner): the definition's reading.** A refused key stays an error, as
   a missing key reference stays `no_path`; `maybe` forgives a step that
   names nothing and nothing else. Both ports move.
   **Built 2026-11-30**: the definition already answered so; rows rk0
   to rk26 of `test/spec/def-path.tsv` hold both engines to it, a key
   of another kind at each depth and under a meet, and data that is a
   call naming nothing, `maybe(at(upper($.gone), a))`, `no_path` in
   both. Before the engines moved both answered absence.
110. **A hidden or typed field that a template reads with `at`.** Raised
   2026-11-27 by the definition of `pack`'s key argument (C2 of the
   plan). With `m: {a: {n: hide(p), v: 1}}`, `pack($.m, _, at(_, n))`
   keys the child as `"p"` in both ports, and the definition, which
   since #1069 reads a generator's source as the output has it, had
   dropped `n` before `at` could step to it. **Ruled
   2026-11-28 (the project's owner): the ports' reading.** A generator
   hands each member to its template with the member's own marked
   fields kept, and drops only the marked members themselves, as ruling
   3 of the plan needs; the same holds for the two-argument `pack` and
   for `each`. The definition moves. **Built 2026-11-30**: data a call
   reads (`Decls.envData` in `spec/Aontu/Alias.lean`) is read through
   `Val.dataTop`, which leaves out a marked member and keeps each
   member's own marked fields, marks and all, where `Val.visible` and
   `Val.unmark` had cleared them at every depth; rows mk0 to mk74 of
   `test/spec/def-path.tsv` hold the definition and both engines to
   it, through `pack` with a key and without, `each`, `apply`, `emit`,
   `pick` and a `filter`'s source, and no engine changed.
111. **A `filter` in an `emit` body.** Raised 2026-11-27 by #754's fix,
   which made a filter in a member that `pack`, `each`, `apply` or
   `match` makes read that member, and left `emit` out because rows eh6
   to eh11 of `test/spec/def-path.tsv` held today's reading, in which
   such a filter reads nothing and answers `[]`. **Ruled 2026-11-29 (the
   project's owner): an emit body's filter reads its member too.** Both
   ports and the definition move, and those rows with them.
   **Not yet built in the definition** (2026-11-30). Both engines
   answer rows eh6 to eh11 as they stand once `emit` splices a filter
   that is a body element, so those rows don't move; a filter in a body
   member, `body: [{lim: 2, f: filter($.l, ..lim)}]`, reads its member
   in both, `f: [2]`. The definition leaves that filter undecided, so
   `vet` takes any `f`: `Val.landedRels` places only a term the checker
   can read, and it reads no `filter`. The nine cases that show it wait
   with no row. **Ruled 2026-12-02 (the project's owner): a focused
   follow-up now**: `Val.landedRels` places a filter outside the fragment
   the proofs cover, and the nine cases become generated rows.
   **Built 2026-12-03**: an `emit` table that holds such a filter stays
   as written (`plArgs`, `Val.memberFilters`), the reading keeps a
   filter whose condition holds a relative path (`Val.holdsUp`), and
   `Val.landedRels` places it where it lands when the `emit` is outside
   the fragment the proofs cover; rows ef0 to ef26 of
   `test/spec/def-path.tsv` hold the definition and both engines to the
   nine cases, and rows eh6 to eh11 don't move. **Built 2026-12-03 for a named
   table** (rulings 87 and 88): a table written as a map that holds such
   a filter stays as written in a body and in a use's copy
   (`Val.placedBody`, `Val.placedTBody`), is read as `any` in its own
   term and where its output lands (`Val.relTable`, `Val.perMembers`),
   as an `emit(_, t)` table already was; a table holding such a filter
   stays as written as a whole, so a node path, a filter element and a
   filter in another element beside it read where the output lands. Rows
   nf0 to nf71 of `test/spec/def-path.tsv` hold both engines to both
   kinds of named table and to the mixed tables, in place and named; two
   cases wait with no row: a map table whose hole a filter's condition
   climbs to, where both engines take any data, and a node path in a
   map table, which both engines refuse as `no_path` wherever it stands.
112. **A quoted path segment that starts with `%`.** Raised 2026-11-28
   by rename's name check (LS7 of the plan): TypeScript refused
   `$.p."%a"` as `alias_in_path`, and Go read it as the member named
   `%a`, refusing a `%` name only at the top level. **Ruled 2026-11-29
   (the project's owner): a quoted segment is a verbatim string**,
   whatever it starts with. TypeScript moves to Go's reading, with a
   shared row, and the definition reads it the same way.
   **Built 2026-11-30**: the definition already read a segment
   verbatim, and rows qs0 to qs29 of `test/spec/def-path.tsv` hold both
   engines to it below the root. At the root `$."%a"` the definition
   reads the key `%a`, where both engines keep `alias_in_path`, the
   alias slot; that reading has no row.
113. **Several defaults of one value under a call.** Raised by #1108
   while building ruling 99. A term can hold several arms that are all
   one value: `*1 & *1`, `*1 & (1 | string)`, `*1 | **1`. Both ports
   compute a call over those, by how many members their meet leaves,
   and wait on a written `*1 | 1`. The definition waits on all of
   them. **Ruled 2026-12-01 (the project's owner): by value.** Where
   every arm holds one value, a call reads that value, whatever the
   ranks and whoever wrote the arms; the parent type a lone preference
   stands for is no arm. `(*1 | integer) + 1` still waits, as ruling 99
   has it, since those arms differ. **Built 2026-12-02** in the
   definition and both ports. `Val.oneValue` in
   `spec/Aontu/Verdict.lean` reads a normal form whose arms all hold
   one value as that value, through the layers a meet nests
   (`Val.armValues`), with the parent type the meet marks left out, and
   `Val.operand` reads every operand through it, in place of
   `Val.lonePref`. Each port reads an operand so in one place,
   `operandOf` in `ts/src/val/operand.ts` and `unpref` in `go/op.go`,
   for `+`, the calls on numbers, the folds, `sort` and `join`. Two
   ranks of one value met, `*1 & **1`, read as `1` too, and a written
   `*1 | integer` still waits: to tell the two apart, each port's
   ranked meet marks the parent type it leaves beside the defaults
   (`parentType`), as the definition's meet does. A marked member is no
   arm of a disjunction the term reaches, as ruling 89 reads a lone
   default: over `p: *1 & **1`, `q: $.p | string` took `7` in both
   ports and refuses it now, as the definition did. Rows ov0 to ov209
   of `test/spec/def-path.tsv`; rows po51 and po66, which held the
   waiting on `(*1 | integer) & 1`, moved with the ruling, and no other
   generated row changed. Four findings have no row: the definition
   loses the mark by the order of a three-way meet (#1116), it marks a
   written alternative met with a weaker lone default (#1117), `upper`
   over a default a meet folds away needs a ruling (#1118), and both
   ports refuse a default as the count of `range`, which the
   definition reads (#1119).
114. **A list that reaches an arm, a pattern or a condition another
   way.** Raised by #1112 while building ruling 103. A list literal
   written as an arm of a disjunction, in a pattern of `match` or in
   the condition of `filter` is its own length. A list that arrives by
   a name, a path, `open()` or `copy()` is its own length in both ports
   in an arm and in a `match` pattern, and open in a `filter`
   condition, as a meet there is. The definition reads it open
   everywhere, since its reader seals only a literal written there.
   **Ruled 2026-12-01 (the project's owner): its own length, however it
   got there**, as ruling 89 reads a default that reaches a
   disjunction. **Built 2026-12-02** in the definition and both ports.
   By the time an arm, a pattern or a condition is read, a name and a
   path are their bodies and `copy()` is made, so a list that arrived
   another way stands there as an open list, where one written there
   is sealed by the reader. `Decls.ownLengths` in
   `spec/Aontu/Verdict.lean` meets such a term with the lengths its
   normal form holds (`Val.lengths`), through maps, lists, meets and
   `open()`, and `Decls.armStands`, `selectArm`, `certainArm` and
   `filterTakes` read through it. Each port reads a `filter` condition
   before it tests the length (`FilterFuncVal.resolve` in
   `ts/src/val/FilterFuncVal.ts` and `filterFunc` in `go/generate.go`),
   as `match` already read a pattern. Rows ol0 to ol59 and om0 to om101
   of `test/spec/def-path.tsv`; no other generated row changed, and no
   hand-written row held the open reading. One finding has no row: a
   list shorter than a list arm is refused by both ports and
   incomplete in the definition, the arm written as a literal too
   (#1121).
115. **A preferred arm left alone.** Raised by #1107 while building
   ruling 99. Where a meet or a dead arm leaves a disjunction its one
   preferred arm, both ports read what is left as the preference alone,
   with its parent type, so `(*1 | string) & integer` takes `2`, which
   one side of the meet refuses. The definition keeps the arm at its
   rank with no parent type, as ruling 89 reads an arm, and refuses the
   `2`. **Ruled 2026-12-01 (the project's owner): the ports move**, as
   they did for `*1 | *1` (#971). A call still reads the arm as its
   value (ruling 99). **Built 2026-12-02** in both ports. Where a
   disjunction's meet leaves one member and that member is a
   preference, each port hands it back with its own value as its
   parent type (`armAlone`), keeping its rank, its riders and its
   records, so data outside the arm is refused and a call still reads
   the default. The definition already answered so. Rows aa0 to aa86
   of `test/spec/def-path.tsv`; no other generated row changed, and no
   hand-written row held the wider reading.

116. **Both arms missing under `maybe`.** Raised 2026-11-30 by the
   definition's agent while building decision 108: `maybe($.m.b | $.m.c)`,
   and the same with `at`, is absence in the definition and `empty` in
   both engines, a disjunction with no arm left. **Ruled 2026-12-02 (the
   project's owner): the engines' reading, `empty`.** The definition
   moves: absence only where every reading is dead, and a choice whose
   arms all name nothing is the empty choice. Rows follow with the move.
   **Built 2026-12-03**: `fillTop` and `fillAtD` in
   `spec/Aontu/Verdict.lean` read a choice whose arms all name nothing
   (`missingAllArms`, `missAtAllArms`) as the empty choice in every
   reading, so `maybe` finds it dead whatever its references read as;
   rows me0 to me29 of `test/spec/def-path.tsv` hold the definition and
   both engines to it, through references, `at` and both, beside a meet
   and met with a value, and no engine changed.
117. **A relative path in a keyed `pack`'s key.** Raised 2026-11-30 by
   the same work: `pack($.xs, _, .n)` names nothing in the definition,
   which reads the key where the call stands, and is `incomplete` in
   both engines, where ruling 7 of C2 has the key settle for every
   member. **Ruled 2026-12-02 (the project's owner): the engines'
   reading.** The definition moves to wait on such a key. Rows follow.
   **Built 2026-12-03**: a keyed `pack`'s key is placed where each child
   lands (`plKey`, `plKeyRest` in `spec/Aontu/Paths.lean`), so `..n`
   reads where the call stands, as both engines read it, and a key whose
   relative path reads the child's own place (`Val.readsOwn`) stays as
   written, is no path that must name something (`Val.keyRels`,
   `Decls.strictPaths`), and makes the call the term that waits where
   the data has a member (`resolveD`); rows kw0 to kw29 of
   `test/spec/def-path.tsv` hold the definition and both engines to it,
   `incomplete` in the default mode and without the fill, and `valid`
   over an empty list or map, whose key is never read; no engine
   changed.
118. **`$."%a"` at the root.** Raised 2026-11-30 under decision 112: the
   definition reads the key `%a`, and both engines refuse
   `alias_in_path`, the alias slot. **Ruled 2026-12-02 (the project's
   owner): the key `%a` is read.** Both engines move: a quoted segment
   is verbatim at the root too, so only the bare `%a` names the alias;
   the definition already reads so, and the row lands when the engines
   agree. **Built 2026-12-03**: both engines read `$."%a"` as the key,
   `no_path` beside the alias alone, and `$.%a` stays `alias_in_path`;
   rows `alias-quoted-segment-at-root*` of `test/spec/alias.tsv` hold
   them. **Built 2026-12-03** in the definition, which needed no change:
   rows qr0 to qr23 of `test/spec/def-path.tsv` hold it and both
   engines to the key `%a` read at the root, beside a declared `%a`,
   which only the bare `%a` names, and to nothing named where no such
   key is.
119. **A spread's template that arrives by a name or a path, under
   `close()`.** Raised by #1124 while building ruling 105. `close()`
   seals a spread's template written as a map or a list, and both
   ports leave one open that arrives another way, by a name, a path, a
   meet of two maps or a call such as `copy`: with
   `%T = {a: integer}`, `v: close([&: %T])` takes
   `{"v": [{"a": 1, "b": 2}]}`, where a member that arrives so,
   `v: close({k: %T})`, is sealed. The definition has no reading for
   either position, since its reader seals literal containers only.
   **Ruled 2026-12-03 (the project's owner): sealed however it
   arrives**, as a member is. `close({items: [&: %Item]})` holds each
   element to the keys `%Item` declares, and `open(%Item)` as the
   template keeps them open. **Built 2026-12-04** in the definition and
   both engines: a template that is a name, a path, a variable, a meet
   or a call is sealed where the value is read, as a member is, and one
   that is a choice or a preference in no position. The definition
   holds the seal as the rider `sealed`, which `Rider.reads` meets with
   `Val.arrived` (`spec/Aontu/Alias.lean`); each engine puts a `close`
   marked as arriving around the template. The hash form writes that
   seal, so a template of one level by name and the same one written
   in place share a hash, and `subsume` compares it as the sealed value
   it is, a sealed meet with itself alone and one that names a
   recursive definition as the open one. The JSON Schema export
   writes the seal of a list's template, written in place or arriving,
   and of the template of a map held open over its seal, and reports
   it lost where no keyword says it (#1162). Both engines read a
   template's seals with its text, so a sealed template and the open
   one at one bag meet as the sealed one and are two arms of a choice,
   whichever is written first; a template written in place answered by
   that order before. Rows
   sw0 to sw251 of `test/spec/def-path.tsv` hold the three to 84 cases
   under each mode, with hand-written rows of `test/spec/seal.tsv`,
   `var.tsv`, `hcanon.tsv`, `subsume.tsv` and `jsonschema.tsv`. It
   changes what documents in use admit and the hash of such a
   document. The probes also found: two
   templates at one bag that share no value, which both ports refuse
   with no member and the definition admits empty (#1164, ruling
   129); the hash form, which doesn't read back as itself
   for a member held open under `close()` or a sealed template with a
   level beneath (#1163); a list's template that names no declaration,
   which `hash` pins and `subsume` compares (#1165); `closed` naming
   the element where the template is a `close()` call (#1166);
   TypeScript's `trim --check`, which throws on a document that
   declares a name (#1161); a list's template that reads its key
   inside a name's body, which the definition leaves open where the
   name arrives under `close()` and both ports seal (#1169); a
   recursive name whose use of itself sits eight levels down, which
   both ports take for a plain one and seal (#1170); a path to a
   key the data can give, which the export writes as that key's
   declared schema, sealed or not, with no loss (#1171, ruling 130);
   and two checks that differ only by a seal, `contains` and `when`
   among them, which both ports read as one (#1172).
120. **A call on text over a default a meet folds away.** Raised by
   #1118 while building ruling 113. `upper` refuses a default:
   `x: upper($.p)` over `p: *"a"` is an error in all three, and so it
   is over a written `*"a" | "a"` and over `*"a" & *"a"`. Where a meet
   folds the default away, `p: *"a" & ("a" | integer)`, both ports
   compute `"A"` and the definition still refuses. **Ruled 2026-12-03
   (the project's owner): by value**, ruling 113 carried to the calls
   on text. `upper`, `lower` and the other calls on text read a term
   whose arms all hold one value as that value, a lone default among
   them, so each of those computes. **Built 2026-12-04** in the
   definition and both ports. `Val.text?` in `spec/Aontu/Verdict.lean`
   is the string a term is under `Val.operand`, and a range, a
   separator, an acronym list and a grammar read through `Val.operand`
   too; each port reads the text of an argument in one place, `textOf`
   in `ts/src/val/operand.ts` and `callText` in `go/strfunc.go`. Every
   argument of `upper`, `lower`, `esc`, `usc`, `encode`, `decode`,
   `rep`, `split`, `translate`, `nom`, `abnf` and `parse` reads so,
   `parse(g)` alone among them. A choice whose arms differ is refused
   as it was, where `+` and `join` wait. The kind decides, not the
   digits: a default float is no index, and a path is no text. Rows
   tv0 to tv320 of `test/spec/def-path.tsv` hold the three to 107
   cases under each mode, with 70 hand-written rows of `test/spec/func.tsv`, `str.tsv`,
   `encode.tsv`, `cmp.tsv`, `abnf.tsv`, `gen-join.tsv` and `types.tsv`.
   Of the rows named above, po138 to po140 and ov114 to ov116 moved;
   po135 to po137 hold a written `*"a" | string`, a choice still, and
   stay. Twenty-seven rows of `test/spec/def-call.tsv`, nine cases that
   write the default in the call, moved too, and so did
   `case-range-pref-index` of `func.tsv`. Three faults came out with it:
   `join(["a", "b"], *1)` was `"a1b"` in both ports and is
   `invalid-arg`, as a default of a list or a map is, on which the
   ports parted, Go's copy of a path kept the `constraint` type
   inside a default (`unwrapConstraintKind` in `go/containerkind.go`),
   and TypeScript read a path value as text where the signature leaves
   an argument open, the pattern and the replacement of `rep`, the
   separator of `split` and the acronyms of `nom`.
   The probes also found: the arguments neither ruling names, a bound,
   `sort`'s key and direction, a `pack` key, a component's spec and
   `len`, which still part on a default as `upper` did (#1173, for a
   ruling); `parse(g)` alone, which waits for a grammar that is a
   choice, a kind or no string in both ports where the definition
   refuses it (#1174); a pattern met with a kind or a constraint as `split`'s
   separator and an acronym list met with `list`, which both ports
   read and the definition refuses (#1175); a grammar whose rule has
   no elements or ends in a `/`, which both ports compile and the
   definition refuses (#1176); a path under `join`, a member
   TypeScript reads as `+` does where Go and the definition wait, and
   a separator the definition waits for where both ports refuse it
   (#1178); and TypeScript's parser, which
   overflows on a call whose first argument and a later one before the
   last are written with `*`, as with `-` (#326).
121. **A generator beside a bare `close()`.** Raised by #1128, what is
   left of ruling 98. `a: close() & each([1], {x: 1})` takes
   `{"a": [{"x": 1, "y": 2}]}` in all three, and so does a `pack`
   beside the directive, where `close(each([1], {x: 1}))`, the
   generator as the argument, refuses the extra key in both ports.
   **Ruled 2026-12-03 (the project's owner): it seals them.** The
   value the place ends up with is the generated one, so a bare
   `close()` seals what a generator makes at its place, as ruling 98's
   words have it. **Built 2026-12-04** in the definition and both
   engines: a bare `close()` waits for what `each`, `pack`, `apply`,
   `maybe`, `filter`, `sort`, `pick`, `emit`, `match` and a `meta`
   around one make at its place, and seals it with the other terms
   there, on either side of the call or in a statement of its own.
   Both engines hold `at` to it too, which the definition's reader
   doesn't take. `open()` at the place and `open(v)` around the call
   or its template lift the seal from the members and leave the
   length. The definition keeps the directives on a term that still
   holds a call to make (`Val.makesHere`, over `Val.isMaker`, in
   `spec/Aontu/Alias.lean`): `restrictF` restricts nothing at such a
   level, `Val.atPlace` and `Val.directedSpread` leave the directives
   beside the term, `Val.settle` writes the directive beside the value
   a call made, and `Decls.readR` and `Decls.readU`
   (`spec/Aontu/Verdict.lean`) read the directives again once the
   calls are made. Each engine holds a seal that meets a term that is
   no map or list yet until the place has one (`pending` in the
   conjunct's fold), and seals the map or list already folded when the
   directive comes last. A `match` that reads its own place reads the
   data and a literal beside it there (`holdBeside`), and reads a
   scrutinee that took a default again until the place settles
   (`defaulted`). The engines alone moved for a `match` beside the
   directive (#1128's second item), for `pref` and `super` over a
   path, and for a path met with a validator or a kind, where the
   definition sealed already; the definition alone moved where the
   directive and the call are a spread's template. Five faults came
   out with it: a literal beside a generator at a sealed place, which
   refused its own value in both ports and was an error in the
   definition; a `match` reading its own place with the directive last
   or beside a second selection, which refused its own value; a
   `match` over a default the data overrides, which took the default's
   arm, sealed or not; a `match` over a map the data gives in part,
   which read the data's part alone; and `contains` beside the call,
   which refused an element more as `constraint` and now as `closed`.
   Rows sb0 to sb215 and se0 to se137 of `test/spec/def-path.tsv` hold
   the three to 118 cases under each mode, with 99 hand-written rows
   of `test/spec/vet.tsv` for the spellings the oracle doesn't print.
   It changes what documents in use admit. The probes also found: a
   generator beneath a sealed place, which all three leave open
   (#1182, ruling 128); a `match` that reads its own place inside
   `close(v)`, beside `len` or through a path's copy, which the
   definition and the ports read apart, and whose arm the definition
   doesn't write out (#1183); a default that is a generator call,
   which neither port resolves (#1184); a `pack` that reads its own
   place, an error in the definition and unresolved in both ports
   (#1185); and a map or a list under `pref` beside another arm, which
   TypeScript alone leaves unresolved for data both arms take (#1186).
   #1128's first, fourth and fifth items follow ruling 98 as it
   stands.
122. **A field of a node inside a disjunction, in `view`.** Raised by
   #1134, from the review of ruling 102's pull request. `aontu view`
   draws an edge whose end is a node inside a disjunction (rulings 94
   and 102), and reads no field of such a node: for
   `x: *{title: "Worker", d: relate() & path($.b)} | 1`,
   `--label title` labels the node `x` and reports the loss
   `unresolved_field`, in both ports. **Ruled 2026-12-03 (the
   project's owner): a field reads what generation writes.** Through
   a default it reads the default's value. Where no arm is preferred
   it reads the value every arm holds, and stays `unresolved_field`
   where the arms differ. It holds for every option that names a
   field. **Built 2026-12-04**, in both ports: one reading
   (`readings` and `fieldAt` in `ts/src/view.ts`, `viewReadings` and
   `viewFieldAt` in `go/view.go`) over the arms the graph walk picks,
   for `--label`, `--group-by`, `--count-by`, `--split-by`,
   `--columns` and `--size`. Two values are alike when their canons
   are. A lone default reads as its value too, which a label, a group
   and a part didn't read. Fifty-three rows of `test/spec/view.tsv`
   hold it, from `graph-label-in-a-default` on. An option that names
   a path (`--at`, `--steps`, `--sets`) is no field and still walks
   maps and lists alone: #1191 asks whether an anchor reads so too.
123. **A generator's template in a `match` result not taken.** Raised
   by #1147 while building ruling 107. Such a generator makes no
   member, so both ports read none of the relative paths its template
   writes. The definition reads every result of a selection at the
   members the tree holds where the selection stands, so the template
   is read at each member the result taken holds:
   `x: match(1, 2, each([1], {v: .b}), [{}])` is `valid` in both ports
   and an `error` in the definition, since `{}` has no `b`. **Ruled
   2026-12-03 (the project's owner): the definition moves.** A
   template nothing instantiates is left unread. **Built 2026-12-05**
   in the definition; neither port moves. The definition finds the
   result each selection takes by reading the selection with each
   result replaced by its place among the arms (`Decls.taken` in
   `spec/Aontu/Paths.lean`), under declarations that only a document
   with a selection and a template asks for (`Decls.takers`), and
   reads every other result as one that makes no member
   (`Val.untaken`): a relative path in the template of an `each` or a
   `pack` as `any`, a spread whose template reads its member's place
   as admitting any value, and every other path as written. So an
   absolute path in a generator's template, and a relative path
   outside one, still have to name something (ruling 107), and a
   selection inside a generator's template holds its result not taken
   to its paths at each instance: `x: each([1], {m: match(1, 2,
   {a: .d}, {a: 1})})` stays an `error` in all three.
   `Decls.armsRead` reads at the tree's members only the result
   taken, and a selection that takes no result yet reads every result
   as before. The data can settle the result: beside `k: integer`,
   `x: match($.k, 1, each([1], {v: .b}), [{}])` is valid over
   `{"k": 2}` and `invalid` over `{"k": 1}`. Rows us0 and ut0 on of
   `test/spec/def-path.tsv`, 129 cases in the three modes from
   `spec/Oracle/UntakenPaths.lean`, hold both ports and the definition
   to it; the definition answered 196 of the 387 otherwise, and no
   other generated row moved. Of 400 probe documents, 394 of which
   the definition reads, the three agree on 312, and the 82 others
   fall in six families, each older than this ruling: a selection that
   itself stands in a template, a spread's or a generator's, where the
   definition reads no relative path of a generator in its results,
   taken or not, so the ruling's cases there wait (#1194, 17); a
   spread that is a bare path or a name in a `match` result, which
   neither port holds to naming something (#1195, 37); a `match` over
   a relative path in a name's body used at a top-level member, which
   Go never makes (#1196, 14); a hidden member that holds a call
   waiting on a kind (#1197, 7); an `emit` over a relative path in a
   result not taken, with a generator under an operation (#1198, 4);
   and a default written over a call (#1184, 3).
124. **A path into a place whose `match` the schema leaves to the
   data.** Raised by #1142 while building ruling 107. Where the schema
   leaves a `match`'s scrutinee open, as `k: integer` does, the
   definition reads every path into the match's place as naming
   nothing, so the document is the schema's `error` whatever the data
   is, `y: $.x.d` beside `x: match($.k, 2, {a: 1}, {a: 1}) & {d: 1}`
   among them, which both ports accept. And a path nothing supplies,
   `x: match($.k, 2, {a: $.zz}, {a: 1})`, is `invalid` in both ports
   once the data gives `k`, where the definition says `error`.
   **Ruled 2026-12-03 (the project's owner): both sides move.** The
   definition reads a place that holds an undecided `match` as holding
   what its sibling terms and the match's results supply. A path
   nothing supplies whatever the data is stays the schema's `error`,
   as ruling 107 has it for a `match` the schema settles, and both
   ports move to say so. **Built 2026-12-05** in the definition and
   both engines. The definition reads a path that names nothing as
   written, into a place that holds a selection the schema leaves to
   the data, as naming what the place supplies (`Decls.waitAt` in
   `spec/Aontu/Paths.lean`): the selection, with each result read at
   the rest of the path (`Val.atU`) and the terms beside it met into
   each result (`Val.besideU`), so that the path's term is the
   result's once the selection is made. Whether the place supplies the
   path is `Val.suppliesU`: a map or a list by the member the step
   names, a place by any of its terms, a selection by any of its
   results, and a call or a `filter` still to be made, which may come
   to hold anything. A member under a spread's template supplies the
   rest of the path whatever it is (`Val.templatedU`), since the
   template reads at the member only once the selection is made, the
   conservative reading ruling 145 keeps (#1205). A path nothing there
   supplies stays the schema's error. A `match` whose scrutinee or a
   pattern reads its own place is still read as `any` there
   (`Val.dropSelf`), so no path reaches it this way (#1183). Both
   engines hold, once the passes end and the tree isn't done, each
   strict path that leads into the place of a waiting `match`, directly
   or through paths that wait, and each strict path inside such a
   `match`, read where it stands, to what the place supplies, by the
   same union of terms and results (`heldToMatch` in
   `ts/src/val/MatchFuncVal.ts` and `go/generate.go`, over
   `namesNothing` in `ts/src/val/PrefVal.ts` and `go/pref.go`). A
   `match` whose scrutinee or a pattern reads its own place leaves the
   paths inside it to the data, its results' with them, but a path
   from elsewhere into its place is held like any other, the schema's
   error where nothing there supplies it, in all three (rows uy63 to
   uy68). A `match` in a generator's template reads its relative paths
   where each instance lands, as the template does (two rows of
   `test/spec/vet.tsv`, which review caught). A declaration stands
   at no place, so no `match` in it waits there: a declared `emit`
   table is read only where an instance stands (row
   `emit-declared-table-match-in-a-sum` of `test/spec/gen-emit.tsv`,
   which the code-generation use case first caught). A path read as
   data, a scrutinee, a pattern or a generator's source, is held so
   too. A `maybe()` around a path that still waits keeps it
   (`ts/src/val/MaybeFuncVal.ts`, `go/func.go`), so
   `x: match($.k, 2, {a: maybe(.d)}, {a: 1})` over `{"k": 2}` is valid
   where both ports said `invalid`. A path doesn't read into a choice
   or a preference, there or anywhere, so a path into such a result is
   the schema's error too, where both ports waited. Rows uu0, uv0, ux0
   and uy0 on of `test/spec/def-path.tsv`, 188 cases in the three modes
   from `spec/Oracle/UntakenPaths.lean`, hold all three to it, and no
   other generated row moved. A path result is written as the default
   there, `match($.k, 2, {a: 1}, $.p)`, since TypeScript's parser
   overflows on a `$` path as the first argument and another before
   the last (#326). Of 564 probe cases, the three agree on 499, and the
   65 others are older than this ruling: Go's `match` in a name's body
   (#1196, 8); a path both engines judge `invalid` by its key's order
   or through a member map (#1202, 4); a call over a `match` the data
   decides, which the definition refuses (#1203, 16); a `+` of two maps
   (#1204, 2); a path cycle through such a place, which the definition
   doesn't answer (#1206, 3); a cycle one result closes (#1207, 3); a
   `match` that reads its own place (#1183, 25); and a variable the
   document never declares, which the definition's probe can't write
   (4).
125. **A disjunction inside a `match` result.** Raised by #1143 while
   building ruling 107. Written at a member, `x: {a: .d | "z"}`, an
   arm whose path names nothing drops out in all three, and the member
   is `"z"`. Inside a result of a `match`,
   `x: match(1, 1, {a: .d | "z"}, 3)`, both ports still let the arm
   drop out, and the definition makes the document an `error`, the
   result taken or not. **Ruled 2026-12-03 (the project's owner): the
   definition moves.** A result's choices read as a member's do: an
   arm whose path names nothing drops out. **Built** in the
   definition; neither port moves. `Val.orNodes` in
   `spec/Aontu/Paths.lean` lists the choices in each result of a
   selection, and in its default, with the member's, and `Val.chooseAt`
   reads each arm with the selection kept, so the selection takes the
   result it takes and an arm in a result not taken reads the tree
   where the selection stands, as a path there does (ruling 107). A
   lone preference in a result isn't listed, so its path still has to
   name something, as at a member. Rows uz0 on of
   `test/spec/def-path.tsv`, 40 cases in the three modes from
   `spec/Oracle/UntakenPaths.lean`, hold all three to it, 81 of the
   120 rows answered otherwise before, and no other generated row
   moved. The probes found two older differences: a preference that
   reads what a `match` places, which neither port resolves (#1213),
   and a lone preference over a path to another, `incomplete` in the
   definition alone (#1212). #1143's second half, a `filter` inside a
   lone default, is no part of this ruling.

126. **How a source's `$` reaches the place it landed.** Raised while
   building RP1 in the definition. Part 8 reads a `$` in an included
   file at the point of insertion: at the key it lands under, and at
   each member where the include stands in a spread's template; and,
   as settled with the engines' RP1, a copy of a value out of the
   landed file keeps that anchor, only a template's member being a
   fresh landing. The plan doesn't say how a `$` counts its steps back
   to that point inside the file's own templates, nor where a file
   loaded in a name's body lands. The definition reads a source's `$`
   as a marked relative path that climbs to the source's root
   (`Val.rootAt` in `spec/Aontu/Paths.lean`), counting a member, an
   element, a spread's template, a `filter`'s condition, and an
   `each`'s or a `pack`'s template and key each a step, and an `emit`'s
   table by its own members, as `Val.placed` counts a relative path's.
   Outside a template it is anchored where it stands before anything
   is copied (`Val.anchored`), so a copy keeps the landing; inside one
   it stays relative and each member is a landing. A file loaded in a
   name's body lands where the name is used. A body the file declares
   keeps `$` as the entry document's root, which is RP2's to read in
   the file. A copy of a template's member keeps the member's landing
   too. **Built** in the definition, with rows rp0 to rp137 of
   `test/spec/def-path.tsv`.

127. **A `key()` in an emit's `replace` value.** Raised 2026-11-30 by
   #786: Go read the replacement's own key twice, so `key(n)` climbed one
   level short of TypeScript, and inside another generator TypeScript
   counted the template's own key as a level. Both engines were brought
   to one reading on 2026-12-03 (#1154): the replace map stands at the
   emit's place, nested or not, so `key(0)` is the replacement's own key,
   `key(1)` the emit's own key or position and `key(2)` the enclosing
   key. The definition writes each replacement into the literal line
   before the body is read (`Val.replaced` in `spec/Aontu/Alias.lean`),
   so a `key(n)` there reads where that line stands, and pins neither
   reading. **Ruled 2026-12-03 (the project's owner): the emit's place.**
   The definition moves, with rows for `key(0)` to `key(2)`, alone and
   inside `each`. **Built 2026-12-03**: `Val.keysAt` reads each
   replacement's value where the replace map stands before
   `Val.replacedElem` writes it into a line, `key(0)` as the
   replacement's own key and `key(n)` `n` levels above the map, and
   `index(n)` at the same levels, so `index(0)` is an error; rows rq0
   to rq62 of `test/spec/def-path.tsv` hold both engines to `key(0)` to
   `key(2)` and to `index`, alone and inside `each`.

128. **A generator beneath a sealed place.** Raised while building
   ruling 121. A bare `close()` seals a literal at any depth beneath
   its place, and `close(v)` seals what a generator makes a level down
   in its argument, where the bare form leaves it open in all three:
   `a: close() & {m: each([1], {x: 1})}` takes
   `{"a": {"m": [{"x": 1, "y": 2}]}}` (#1182). **Ruled 2026-12-04
   (the project's owner): it seals them.** A bare `close()` seals its
   place at every depth, whatever made the value there. **Built
   2026-12-09**: in both ports, a sealed map or list that meets a
   member still to be made gives the member a seal of its own, which
   waits for its value and seals it as a member written out is sealed,
   so a member held open stays open. The definition reads the
   directive again once the call is made wherever the seal so far
   stops at a call beneath the place (`closeWaits` in
   `spec/Aontu/Alias.lean`). A `match` and a path beneath the place
   moved in both ports, where the definition sealed them already
   (#1128's first item). Rows sk0 on of `test/spec/def-path.tsv` hold
   all three to it. A `copy` of a path to a value held open beneath
   the place, which both ports now seal and the definition leaves
   open, joins #1128's fifth item.

129. **Two templates at one bag that share no value.** Raised by #1164
   while building ruling 119. `a: [&: integer] & [&: string]` is an
   error in both ports whatever the data is, since the templates meet
   where the bags do. The definition judges each member against the
   templates' meet, so it admits the bag with no member and calls data
   that brings one invalid. The same holds for
   `{&: integer} & {&: string}` and for the two templates in separate
   statements. **Ruled 2026-12-04 (the project's owner): the schema is
   an error wherever it stands**, as both ports read it. **Built
   2026-12-09** in the definition: the meet of two templates marks a
   conflict it finds with the rider `failed` (`meetSpread` in
   `spec/Aontu/Meet.lean`), which `Val.illFormed` reads in a spread's
   template as the schema's error (`Val.metClash`), and it leaves as
   written two templates neither port meets (`keepsTmpl`): two written
   alike but for the order of a map's members and a meet's terms, at
   any depth (`Val.sameCanon`), as the canon both ports know a template by
   writes them, and one beside the `any` of a bare `close()`. A
   template the meet's result holds counts only that mark
   (`Val.clashed`). So a template that is a conflict in itself is still
   read only against an element, a level down too, and so is one the
   reading leaves `nil` on
   its own, as `must(1 & 2, "m")` is, and one written `nil`, which
   takes in the template it meets (ruling 54). Rows tm0 on of
   `test/spec/def-path.tsv` hold the rule and these readings. A
   template written `any`, or one that reads its member's place, which
   both ports meet, is left unmet here too (#1218).

130. **The JSON Schema export of a path to a key the data can give.**
   Raised by #1171 while building ruling 119. For `t: {x: number}`,
   `a: $.t`, the export writes `a` as the schema `t` declares, with
   verdict `ok` and no loss, though the model reads the value the data
   gives at `t`: `{"a": {"x": 1}, "t": {"x": 2}}` is invalid in the
   model and valid against the exported schema. **Ruled 2026-12-04
   (the project's owner): the export reports a loss** wherever a
   path's target is a key the data can give. **Built** in both ports:
   a value carries the targets of the paths it was read through (the
   rider `through`), and the export reports a `reference` loss at each
   place that reads one (`loseRead` in `ts/src/jsonschema.ts` and
   `go/jsonschema.go`). A target, a key or an element, that holds a
   constant crosses exactly, since the data can give it no other value,
   and so does every path in an export anchored with `at`, since
   `vet --at` reads each path against what the document declares. A
   hidden key and a `type()` key are keys the data can give, though
   #1171 said otherwise of the first, and so is the key a path inside a
   name reads at each place that uses the name; a name's own key is
   not. Rows from `js-path-to-a-key-the-data-gives-is-lossy` on of
   `test/spec/jsonschema.tsv` hold it, and six older rows moved. An
   empty `--at` anchors `vet` at the root in TypeScript and nowhere in
   Go, which #1225 asks about.

131. **Where a file's names read `$` once the file is whole.** Raised
   while building RP2 in the definition. Ruling 36 reads a file's
   declarations and destructures in the file wherever it lands, and
   decision 126 left a body the file declares reading `$` as the entry
   document's root. The plan doesn't say where such a body reads `$`
   when the file lands at two places, in a template's members, or when
   the name is used outside the file. The definition reads a name a
   source declares or publishes whose bodies, through the names they
   use, write a `$` path or a captured `$` address, load nothing and
   don't reach the name again, as its bodies at each use
   (`Decls.readsRootAt`, `Decls.rootNamesIn` in
   `spec/Aontu/Paths.lean`), so that each use reads the root of the
   landing it stands in, a template's member its own, as a `$` path the
   file's term writes does. Such a name is declared nowhere else, so a
   body nothing uses isn't read, and its `$` path that names nothing is
   no error. A name a destructure takes reads the root of the file that
   takes it, the entry document's for the entry document, which is where
   its source lands only when the destructure stands at that file's top.
   A recursive name, and one whose body loads a source, keep `$` as the
   entry document's root. **Built** in the definition, with rows wf0 on
   of `test/spec/def-path.tsv`, which both engines answer, and rows lu0
   on moved with it. Two readings differed from the engines' RP2 and
   their rows were left out until a ruling: the engines refused a body
   reading `$` in a file that is a spread's template (`no_path` at the
   declaration, row `rn-body-template`), where the definition reads each
   member's own landing; and the engines refuse a body nothing uses
   whose `$` path names nothing, as they do in the entry document, where
   the definition didn't read it. **Ruled 2026-12-04 (the project's
   owner): each side takes the other's reading.** The engines move to
   the definition's reading at each member (ruling 107), and rows wf87
   to wf116 of `test/spec/def-path.tsv` hold them to it: a template
   file's body read at each of two members, at a member whose key comes
   after the spread, in a nested template, at a member that lacks the
   key, an `error`, and in a file that lands both under a key and as a
   template in one document; the engines answer the member that lacks
   the key now and the rest once their reading lands. The member that
   lacks the key, `no_path` at the member's own field in both engines,
   is confirmed (ruling 114). The definition
   moves to the engines' error, reading each body once where its file
   lands (ruling 108, decision 135). A name a destructure takes reads
   the root of the file that takes it, as chosen above, confirmed
   (ruling 109). A map that splices a file and declares a name beside
   it, `s: { %A = 5, @"./f.aontu" }`, is a later phase's (ruling 111).

132. **The address a captured `$` path generates in an included file.**
   Raised while building RP3 in the definition. Ruling 35 makes
   `path($.a)`, and a relation's address, written in a file included
   below the root generate the global address of its node where the
   file lands. The definition marks such an address before the file
   lands as a climb to the file's root (`rootAddr`, `Val.rootAt` in
   `spec/Aontu/Paths.lean`), places it where the file lands as it places
   a relative path, a template's member naming its own
   (`Addr.landedAt`, `Val.isRootAddr`), and reads a link's address so
   too (`Addr.from`). A relative address keeps its spelling, as both
   engines keep it. **Built** in the definition, with rows ad0 and cr0
   on of `test/spec/def-path.tsv`, which both engines answer. Not
   expressible yet: `$..a`, a climb after `$`, which the definition's
   address has no form for, and an address written with `$$` or as the
   text `"$.a"`, since an address has no global form. **Ruled
   2026-12-04 (the project's owner): a later phase** gives the
   definition's address a global flag and these three forms with it
   (ruling 111); nothing moves now. Canon keeps printing a filed
   reference as `$` (ruling 110), which the definition, holding no
   canon of a filed reference, doesn't read.

133. **The arguments rulings 113 and 120 don't name.** Raised by #1173
   while building ruling 120. A bound (`min($.p)`, `max($.p)`),
   `sort`'s key and direction, a `pack` key, a component's file name
   and `len` read a default as the meet leaves it. A lone default
   (`p: *2`) is refused in all three, and where a meet folds the
   default away (`p: *2 & (2 | string)`) both ports compute and the
   definition refuses. `len` parts the other way: the definition takes
   a lone default that both ports refuse. **Ruled 2026-12-04 (the
   project's owner): by value**, as rulings 113 and 120 read every
   other argument. Each of these arguments reads a term whose arms all
   hold one value as that value, a lone default among them. **Built**
   in the definition and both ports. Each port reads such an argument
   as it reads an operand of `+` (`operandOf` and `textOf` in
   `ts/src/val/operand.ts`, `unpref` in `go/op.go`, and `callText` in
   `go/strfunc.go`), and the definition by `Val.operand` and
   `Val.text?`, where a bound (`bndOf`), `sort`'s projector and
   direction (`sortProjector?`, `sortDesc?`), `pick`'s projector
   (`pickOf`), a key of `at` (`atOf`), `inverse`'s name, a `pack` key
   (`Val.keyedMembers`) and a component's spec, the props in it, and the
   text among its children (`cmpProps?`, `cmpPropsOk`, `cmpKids`) read
   it, and a component holds the string a text spec reads
   (`Val.textProp`), as both ports hold it. The definition read the count of `range` by value already, and
   both ports read it so now (#1119). A size and the count of `nof` and
   of `contains` read by value
   too (`Decls.byValue`), and one that still holds a choice is refused
   where `resolveD` reads it (`Decls.choiceArg`), since the meet takes a
   size into a literal beside it before `Val.illFormed` reads it. The
   schemas stay as written: the condition of `must`, `when`, `contains`,
   and `rest`, and the branches of `nof`. The level of `key` and of
   `index` is written in the call, in all three, and a default there is
   still refused. Rows av0 on of `test/spec/def-path.tsv` hold it, and
   27 generated rows move from `error` to what the value gives: `bd111`
   to `bd113` of `def-path.tsv`; `l69` to `l71`, `l87` to `l89`, and
   `l111` to `l113` of `def-verdict.tsv`; and `x630` to `x632`, `x768`
   to `x770`, `x1776` to `x1778`, `x2016` to `x2018`, and `x2115` to
   `x2117` of `def-call.tsv`. A pattern, a format, `unique`'s projector,
   and `must`'s message, which the definition doesn't write as terms,
   are held in both ports by rows of `constraint-re.tsv`, `format.tsv`,
   `constraint-length.tsv`, and `constraint-must.tsv`, among 37 new
   hand-written rows in twelve files.

134. **A generator whose source is a member of its own place.** Raised
   by #1185 while building ruling 121.
   `a: {t: {k: {}}} & pack($.a.t, {x: 1})` is an error in the
   definition and unresolved in both ports (`mapval_no_gen`), where a
   source that is the call's whole place,
   `a: {k: {}} & pack($.a, {x: 1})`, is `path_cycle` in all three.
   **Ruled 2026-12-04 (the project's owner): the schema's error.** A
   generator whose source lies beneath its own place is a cycle, and
   both ports report `path_cycle`. **Built 2026-12-10**: the alias-cycle
   rule each engine runs before evaluation (`sources` and `beneathFrom`
   in `ts/src/cycle.ts`, `cycleSources` and `cycleGraph.beneathFrom` in
   `go/cycle.go`) takes the source of each `pack`, `each`, `filter`,
   `apply`, and `emit` a place's terms stand for, through a meet, a
   disjunction, a preference, and a rider, follows each reference in it
   through the names it reaches, and gives the generator's place an edge
   to itself where one lands beneath it, which the rule reports as
   `path_cycle` at the source's reference. It reads a `match` in the
   source by its subject alone, since which result it takes is
   evaluation's to say, and finds the places that lead beneath a
   generator's place once, walking back from the places read beneath
   it. The definition already gave the error, and rows gb0 on of
   `test/spec/def-path.tsv` hold it, 28 cases in the three modes; the
   rows from
   `path-cycle-a-source-beneath-its-generator` on of
   `test/spec/budget.tsv` hold both ports, `filter` and a `match` subject
   among them. A generator in one arm of a choice is refused with the
   rest of the document, where the definition dropped that arm alone
   until decision 139 was built (#1228). A `match` in the source that
   takes a result beneath the place is the schema's error in the
   definition and waits in both engines, and the alias-cycle rule reads
   a result the `match` doesn't take: #1232. An `each` in a named `emit`
   table whose source reads the node beneath the rule's own element is
   refused, as the definition refuses it, where the same table written
   inline is valid in all three: #1233.

135. **A body nothing uses whose `$` path names nothing where its file
   lands.** Raised by decision 131, which read a name whose bodies read
   `$` only at each use, so that a body nothing uses in a landed file,
   `%U = $.zz` beside `k: 1` loaded as `v: @"./u.aontu"`, was never
   read, and its path to nothing was no error, where both engines refuse
   it `no_path`, as they and the definition refuse the same body in the
   entry document. **Ruled 2026-12-04 (the project's owner): an error,
   as the engines have it** (ruling 108). Each body is read once where
   its name lands: the root of each landing of its file, and the entry
   document's root for the entry document. **Built 2026-12-04**:
   `Decls.landingChecks` in `spec/Aontu/Paths.lean` reads each body of a
   name that reads its source's root once at each place of the tree its
   source lands at (`Val.loadsAt`), under a map's member, a list's
   element, a meet's side, a disjunction's arm, a preference or a rider,
   its `$` that landing's root, and declares it under a name nothing
   uses (`checkName`), so that `Decls.loaded` holds it as the entry
   document holds an unused body, and a path that names nothing there
   makes the document an `error` in every mode, a used body's paths read
   there as at each use. `Decls.landingChecks_checkableA` keeps
   `vetP_iff`. Rows wf66 to wf86 of `test/spec/def-path.tsv` hold the
   body unused in a file loaded under a key and at the top and in the
   entry document, each an `error` with valid data and with invalid,
   beside the file under a key whose landing holds `zz`, `valid` and
   `invalid` as the data is, which both engines answer. A source that
   lands only in a spread's template, or in a call's argument, lands at
   each member or where the call puts it, and such a body is read there
   too: ruled 2026-12-05 (ruling 116), built as decision 136.

136. **A body nothing uses whose `$` path names nothing, in a file that
   lands only in a template or a call's argument.** Raised by decision
   135, whose landings (`Val.loadsAt`) list no load in a spread's
   template or a call's argument, so that `%U = $.zz` beside `k: 1`,
   loaded as `t: {&: @"./u.aontu"}`, was read at no member and was no
   error in both engines and the definition. **Ruled 2026-12-05 (the
   project's owner): read at each member, as ruling 107 reads a used
   body** (ruling 116): a member that lacks the key is an error, a
   template with no members raises none, and a call's argument is read
   where the call puts it. **Built 2026-12-05**: `Val.unlanded` in
   `spec/Aontu/Paths.lean` meets each plain load that lands at no place
   of the tree with what its source carries there
   (`Decls.landedReads`): for each body of a name the source declares
   that reads its source's root, an optional member under a name
   nothing writes (`checkName`) holding `when(b, any, any)`, which
   admits every value and reads the body where the load lands, its `$`
   that landing's root. The load and its reading travel together, so a
   template reads the body at each member and `each` at each element of
   its output, through the machinery that reads a used body there; a
   member standing at the member's top could not read its own key
   without reading below its own place. `Decls.loaded` applies it to the
   schema, each body and each source's term (`Decls.unlandedIn`), and
   `Decls.unlandedTakes_checkableA` with `unlanded_checkableA` keeps
   `Decls.loaded_bodies_checkableA`, `Decls.loaded_checkableA` and so
   `vetP_iff`. As with a used body, the error class reads a template at
   the members the schema's own tree holds: a member the schema writes
   that lacks the key is an `error`, and one the data alone supplies is
   `invalid`. `each` binds its element to `_`, and the file lands at
   each instance of its template, so `each([1], @"./u.aontu" & {zz: _})`
   is valid and `{a: _}` in its place an `error`. Rows wf117 to wf152 of
   `test/spec/def-path.tsv`, generated by `spec/Oracle/WholeFiles.lean`.
   The engines carry a body that stands at no member by a structural
   signal, the place's first segment a name a landing hoisted, spelled
   with the landed separator, and keep it (ruling 115); `checkName` is
   the definition's own naming and nothing ties the two.

137. **A scalar type by the convention of `path()`, and `semver`.**
   Raised by ST1 and ST3 of the language refinement plan's part 10
   (`sketch/LANG-REFINEMENT-PLAN.0.md`), which both engines built first:
   a value made by a call from text a grammar reads, of a kind of its
   own, with `semver` the first such type. **Ruled 2026-11-21 (the
   project's owner): types made by a call, each its own kind**, bytes
   among them (ruling 30) and `semver` among the first (ruling 31). The
   kind is the bare word (ruling 32), which the baseline of 0.77 makes
   the kind in every file (ruling 122). No string becomes a value of
   one, so data spells a value as a string that `format` checks (ruling
   33). A name that is also a kind is written in quotes (ruling 51), so
   `format("semver")` names the type's grammar. **Built 2026-12-09**:
   `spec/Aontu/ScalarTypes.lean` holds the convention once. `ScalarSpec`
   is a type's name, its canonical text and its order on texts,
   reflexive, transitive and total, and `ScalarType` lists the types,
   with `semver` its one instance, so each type of ST2 to ST5 adds an
   instance. The grammar stays the host's, as `format`'s does:
   `Host.scalar` in `spec/Aontu/Admits.lean` says which texts a type
   reads, and `Host.format_scalar` makes the format of its name read the
   same texts, so each theorem holds whatever a grammar reads. The
   oracle's host reads `grammar/format/semver.abnf` (`semverReads`). The
   order of `semver` is the precedence of semver.org's §11 over the
   text, read as a key (`semverKey`): the three numbers by value at any
   size, a pre-release below its release, numeric identifiers below
   alphanumeric ones and those in ASCII order, a longer list above its
   prefix, and the build no part of it (`semverKey_build`). A value is
   `Data.typed`, which holds its text, written `Scalar.typed` and made
   by the call `Fn.typed`. The kind is `Val.typedKind`, with a `Kind`
   and a `Dom` of its own, so it meets every other kind, scalar or
   container in `nil`. A bound with a value of the type at its end,
   `Bound.typed`, orders the type's values (`Judge.minTyped` and its
   three kin). A bound of another domain refuses them, and `re`,
   `format`, `len`, the string bounds and `empty()` admit none. `neq`
   excludes a value by its whole text (`Judge.neqTyped`). The call reads
   its argument by value, as rulings 113 and 120 read every argument
   (`typedOf` in `spec/Aontu/Verdict.lean`): a string the grammar reads
   makes the value of its text, and a value of the type is itself. Any
   other value, or a text the grammar refuses, is `nil`, no argument is
   the kind, and a kind or a disjunction waits. `least` and `greatest`
   (`typedFold?`) and `sort` (`sortLt`, `sortable`) order a bag of one
   type by its order, a tie in the order written, and refuse a bag that
   mixes kinds. `+`, `join` and `emit`'s replacement read a value as its
   text (`Scalar.plusText?`, `Val.plusOperand`), and a value generates
   its text as a JSON string. The definition proves the order reflexive,
   transitive and total (`ScalarType.le_refl`, `ScalarType.le_trans`,
   `ScalarType.le_total`), and of each bound that its admission is
   monotone in the order (`admits_min_typed_mono`,
   `admits_above_typed_mono`, `admits_max_typed_anti` and
   `admits_beneath_typed_anti` in `spec/Aontu/Subsume.lean`). It proves
   no more, since precedence is no partial order: two texts that differ
   in their build alone are level. The subsumption theorems put the kind
   above each value and bound (`lit_typed_le_typedKind` and its kin),
   and a bound above the values and the bounds inside it
   (`lit_typed_le_min_iff`, `min_typed_le_min_iff` and their kin), and
   `leDecF` decides each. `vetP_iff`, `admits_meet`, `output_admits` and
   `output_unique` hold with the new kind. Two bounds level in
   precedence admit the same values, and the definition's meet keeps
   both, so it holds no text for their merge: the code-point-least text
   the engines keep is their canon's. The definition holds no version
   annotation, and reads the bare word as the kind, as ruling 122 has
   every file read it. A meet across kinds is an `error` in the rows,
   the class the definition gives; its code is the engines' alone, as
   decision 3 of this section has it. Rows sc0 to sc110 and st0 to st65
   of `test/spec/def-call.tsv`, sb0 to sb322 of
   `test/spec/def-bounds.tsv`, st0 to st110 of
   `test/spec/def-fragment.tsv`, sg0 to sg7 of `test/spec/def-gen.tsv`,
   sv0 to sv56 of `test/spec/def-verdict.tsv` and st0 to st189 of
   `test/spec/def-subsume.tsv`, 866 in all, generated by
   `spec/Oracle/ScalarTypes.lean`, which both engines answer as the
   definition does.

138. **The output options of a scalar type's value.** Raised by decision
   137. The engines give a scalar type a string's options, so
   `semver("1.0.0-rc.1") & gen({case: "upper"})` writes `1.0.0-RC.1`.
   The grammar reads that text, but it is another version, where ST1 has
   a value generate its canonical text. The engines' build left it a
   question, whether a scalar type takes output options at all, and
   recommends a family of its own that takes none of a string's, as
   `path` has. **Ruled 2026-12-10 (the project's owner): none**
   (ruling 128 of the lang refinement plan). The definition gives each
   scalar type a `Shape` of its own (`Shape.typed` in
   `spec/Aontu/Annotation.lean`) that takes `custom` alone. So a record
   that sets `case` admits no value of the type, and a value always
   writes its canonical text. Both engines refuse such a record, as
   ruling 128 has them do, an `error` in the rows; its code,
   `gen_option`, is the engines' alone, as decision 3 of this section
   has it. **Rows, 2026-12-16:** ant0 to ant197 of
   `test/spec/def-path.tsv`, generated by
   `spec/Oracle/PathsAnnotation.lean`, meet a value of each scalar type
   with `case` and `empty` at each value a string takes, an `error`, and
   with `custom`, which admits it, in the three modes, and both engines
   answer them as the definition does.

139. **A generator beneath its own place in one arm of a choice.**
   Raised by #1228 while building ruling 134.
   `a: {t: {k: {}}} & (pack($.a.t, {x: 1}) | {z: 1})` is `path_cycle` in
   both engines, whose rule reads every term a place holds, a choice's
   arms among them. The definition drops the failing arm and keeps
   `{z: 1}`, so the document is `valid`. **Ruled 2026-12-10 (the
   project's owner): the document is refused.** A cycle in any arm is
   the schema's error, as `a: $.a | 1` already is in all three. The
   definition moves, and both engines stand. **Built 2026-12-26** in all
   three, since both engines missed a cycle in an arm below the top
   (#1255). The definition asks for the cycles of the document as it's
   written, before its rounds (`Decls.cyclic`, in the section "A cycle,
   whichever arm holds it" of `spec/Aontu/Paths.lean`), and
   `Decls.unread` answers `error` where there is one. `Decls.places`
   lists the places the document writes with the terms at each, a
   template's at every member that uses it, each beside the arms and
   results taken to reach it. `Decls.needs` says what a place needs
   before it's known: what each term there reads, and what each term
   above it reads, since the place is known only once those are.
   `leadsBack` follows the needs with one arm taken of each choice, and
   one result of each choice a `match` makes. The engines' search
   (`ts/src/cycle.ts`, `go/cycle.go`) is the same reading, with limits.
   It can't ask which result a `match` takes before evaluation. So there
   a cycle that takes one is refused only where the document writes all
   it passes, in maps, lists, and meets, as both engines had it: what an
   arm, a default, a call, a member of a name, a path above, or a
   template gives counts as the other side of one more choice (`RESULT`
   and `GIVEN` in `ts/src/cycle.ts`). What a generator, a `filter`, or
   an `apply` reads of its source carries that mark only inside another
   call. No `match` counts as making a member there either. The search
   runs again over every path that's left once the tree settles, and a
   result the schema does take can still close a cycle that neither run
   sees (decision 143). Eight points were left to the build. A path to a
   place where nothing stands names nothing (decision 104 and the
   `own-place-*` rows of `test/spec/pref.tsv`), so a read counts only in
   the arms in which a term stands at the place it names
   (`Decls.standsAt`): `n: $.n.a | 3` is 3, and
   `n: {a: 1} & ($.n.a | {b: 1})` is a cycle. The source of a generator,
   and of a `filter`, counts whether anything stands there or not, as
   decision 134 has it. An `each` makes as many elements as members of
   its source stand there together, so its second element counts only in
   the arms that give the source two members (`Decls.keysF`). Each use
   of a name is a choice of its own, as if its body stood there, while
   one template or one path is one choice by however many ways it lands
   (`Standing.pos`). A member that only the data writes can close a
   cycle through a template that lands on it, which is the data's error
   (`Decls.cyclicD`, `Verdict.closing`); one in a result that waits
   stands on what the schema writes, and waits for the data beside it
   (decision 162). A `match` in a generator's template takes its result
   where the template lands, by the member it's handed, the keys there,
   and what stands at the places it reads in the arms that lead there
   (`Decls.readAt`, `Decls.landsAt`), so one member can close a cycle
   that another doesn't. The engines ask the settled tree instead
   (`opens` in `ts/src/cycle.ts`). Where it doesn't say what such a
   `match` chooses by, a member of a source that waits, or one beside it
   in a result still to be taken, they leave it to evaluation, and miss
   a cycle that the definition refuses until the data bring it out
   (decision 143). A generator's template stands only at the members its
   source gives, so at none that is marked, that is optional and gives
   nothing, or that a `filter` drops, and a spread's at each member
   there but an absent one or a `nil`. Where a term leaves that open,
   the terms at the place are read together in the arms that lead there
   (`Decls.given`). An element that leaves its list stands where no path
   leads, and the others close up (`Decls.elementsAt`). Before
   evaluation the engines count a member only where every term that
   writes it gives it for certain, and an element only where each before
   it surely stays or leaves (`stepsAt`, `stepsOf` and `written` in
   `ts/src/cycle.ts`). The search after evaluation reads the rest, and a
   member that a `match` still waiting could hide or leave absent is the
   data's to say (decision 143). And the condition of a `filter` that is
   a generator's source is read as any other `filter`'s, which is
   decision 141's for a condition; the members of a source wait for that
   decision's own build. The rows from `ac0` on of
   `test/spec/def-path.tsv` and of `test/spec/def-gen.tsv` hold all
   three. The search settles what the rounds lost the path of as well:
   the calls of a spread's template in both engines (#1322), a spread
   that is a path in a sealed or marked map there (#1272), and in the
   definition the cycles of #1269 and #1273, the second tables of #1203
   and #1206, and those of #1183. One reading of decision 158's moves: a
   selection is labelled by its subject and patterns with each path as
   its name, in an arm too, so two equal ones in one arm take one result
   (`choiceLabel`).

140. **A `match` or an `apply` over its own whole place.** Raised by
   #1229 while building ruling 134.
   `a: {t: 1} & match($.a, {t: 1}, {y: 2})` and
   `a: {t: 1} & apply($.a, {y: 1})` are `path_cycle` in both engines,
   which read a call's arguments where the call stands. The definition
   resolves them, though it refuses `pack($.a, {x: 1})` at `a`.
   **Ruled 2026-12-10 (the project's owner): a cycle.** A call whose
   argument names its own place is a cycle, as `pack` over its whole
   place is, and as `%T = match(%T, integer, 1, 2)` is in all three.
   The definition moves for `match` and `apply`. **Built 2026-12-25** in
   all three. The definition's own half: `Val.dropSelf` leaves out a
   `match` or a `must` that reads beneath its place, as decisions 63, 76
   and 85 have it, and no longer one that names the whole place, whose
   value waits for the term itself, so the alias-cycle rule finds it
   (`Val.readInto`), in a recursive name's body too (`Decls.callsMade`).
   A `filter`'s condition that names the `filter`'s place counts among
   them. The engines' half is the path from the call: the search before
   evaluation followed a path from the top into every argument, operand
   and condition, and a relative one nowhere, since it couldn't say where
   a call reads it from. It can now (`argPlace` in
   `ts/src/val/PrefVal.ts`, `argBelow` in `go/pref.go`): from the call's
   own place, or, in a `filter`'s condition, from the child it's tried
   on, a step beneath it. So `x: {n: maybe(.n) | 3}` is the cycle
   `x: {n: maybe($.x.n) | 3}` was, and two fields that bound each other
   by relative paths are one, which moves seventeen rows both engines had
   pinned: the definition calls each an `error`. The definition also
   waits for a path before it decides by it, as both engines do: a
   `filter` whose condition writes one (#1282), a `match` whose pattern
   does, and a trial that reads one keep their term as written until a
   round reads the path (`Val.unread`), so a cycle the result closes is
   the schema's. Rows `oc0` on of `test/spec/def-path.tsv` and of
   `test/spec/def-gen.tsv` hold it. What the walk still reads as before:
   a relative path in a `match`'s result before evaluation (decision
   143). Decision 139's build has since moved the rest: one in the
   condition of a generator's source (decision 141), the calls of a
   spread's template, which only evaluation followed (#1322), and, in the
   definition, a `filter` whose condition names its place in an arm of a
   choice through a member beside it, `a: filter([1], ..b | 1)` with
   `b: .a`.

141. **A generator's source that holds a member reading beneath its
   place.** Raised by #1230 while building ruling 134.
   `a: {t: {y: 1}} & pack({k: $.a.t}, {x: 1})`, and the same source
   behind a name, `b: {k: $.a.t}` with `pack($.b, {x: 1})`, resolve in
   the definition, since the source's keys are written out, and wait in
   both engines (`mapval_no_gen`). **Ruled 2026-12-10 (the project's
   owner): a cycle.** A source that reads beneath the generator's place
   anywhere, its members included, is a cycle, as ruling 134 has a
   source beneath the place. The definition and both engines move.

142. **A path cycle that one result of a `match` the data decides
   closes.** Raised by #1207 while building ruling 124. With
   `k: integer`, `x: match($.k, 2, {a: $.y}, {a: 1})` and `y: $.x.a`,
   the definition refuses the document whatever the data, and both
   engines wait for it: `invalid` (`path_cycle`) where `k` is 2, and
   `valid` where it's 1. **Ruled 2026-12-10 (the project's owner): the
   schema's error.** A cycle that any result the data can take closes
   is the schema's fault, as one in an arm of a choice is (ruling 139).
   Both engines move. **Built 2026-12-16** in both engines. Once the
   tree settles, `resultCycle` in `ts/src/cycle.ts` and `go/cycle.go`
   searches it for a path cycle as the static check does, with each
   `match` that still waits standing for its results, each placed where
   the `match` stands, so a cycle any of them closes is `path_cycle`
   whatever the data. A `match` the schema settles stands for the result
   it takes, one a result holds among them, wherever it stands there:
   `settledOn` drives a copy's scrutinee and patterns in a trial, as
   evaluation does, and gives the result the copy takes. A path that
   steps through a waiting `match` also reads what it chooses by, its
   subject and patterns, unless one of those reads beneath the `match`'s
   own place, which the data supplies (decisions 63 and 85). One in a
   result that names its own whole place is a cycle, as it is where the
   schema writes it on its own (decision 140). A path that steps through another path reads what
   that one names. A template in a result meets its members once the data
   takes the result (decision 124), so a cycle through one was the data's until
   decision 162.
   The walk starts at the document's root whatever it is, a list, a rider
   or a `match` as well as a map, and so does the check before
   evaluation. A generator's source opens a `match` the same way, and
   since decision 139 was built a generator that a result holds is held
   to its own place and read for the members it makes. The rows from
   `wc0` on of
   `test/spec/def-path.tsv` hold it. The definition moves for one
   reading: a `match` with a pattern that is a path not read yet waits
   for it, where it took its default (`selectRead`). Four kinds of cycle
   the engines refuse were still lost there until decision 139 was
   built, since the reading loses the path:
   one through a call over a `match` that waits, `{a: upper($.y)}` among
   the results (#1203); one through a result written as a path to a
   member (#1206); one through a pattern that is a path, where the
   subject is settled (#1269); and one through the results of a `match`
   that reads its own place, which the definition leaves out of the
   schema's own tree whole (#1183). A cycle has to close within one of
   the results since decision 158.

143. **How the cycle checks read a `match` the schema settles.** Raised
   by #1232 while answering the review of ruling 134. Both engines check
   a document for path cycles before evaluation, and read a `match`
   there by every result (the alias-cycle rule) or by its subject alone
   (a generator's source), where the definition reads the result the
   `match` takes. `a: match(0, 1, $.a, 2)` is `path_cycle` in both
   engines and `valid` in the definition, and
   `a: {t: {k: {}}} & pack(match(1, 1, $.a.t, {k: {}}), {x: 1})` waits
   in both engines and is an `error` in the definition. **Ruled
   2026-12-10 (the project's owner): by the result it takes.** Both
   engines move: the first is `valid`, and the second the schema's error
   once evaluation takes its result. A `keyed` in a generator's source
   stays as both engines read it, since the definition can't place
   `key()` there.

144. **A generator in a named `emit` table whose source reads the
   node.** Raised by #1233 while answering the review of ruling 134.
   `%R = {match: any, body: [each(.0.items, 1)]}` with
   `out: emit($.nodes, %R)` is an `error` in the definition and, since
   ruling 134, `path_cycle` in both engines, which read `.0.items` from
   the table's own place. Written inline in the `emit`, the same table
   is `valid` in all three. **Ruled 2026-12-10 (the project's owner):
   valid, as the inline table is.** A name spells its value. The
   definition moves, and both engines read a path into the node in a
   named table from the node, so `%R = {match: any, body: [.0]}` is
   `valid` too.

145. **A path below a spread's template at the place of a `match` the
   data decides.** Raised by #1205 while building ruling 124. With
   `k: integer`, `x: match($.k, 2, {&: {v: 1}, a: {}}, {b: 1})` and
   `y: $.x.a.zz`, no data can make the path name something, since the
   template gives `a` only `v`. All three answer `incomplete` with no
   data, and `invalid` (`no_path`) once the data takes a result.
   **Ruled 2026-12-10 (the project's owner): as it is.** The
   conservative reading stands in all three, and nothing moves.
   **Kept 2026-12-16**: rows `ux129` to `ux134` of
   `test/spec/def-path.tsv` add the template met with the `match` and the
   spread in the default beside a sibling, each with no data, so a row
   holds each shape #1205 lists.

146. **A spread that is a bare path or a name, in a `match` result not
   taken.** Raised by #1195 while building ruling 123.
   `x: match(1, 2, {&: $.zz}, 3)`, and the same with `{&: %Nope}`,
   `{&: .b}` or `[&: $.zz]` as the result not taken, is an `error` in
   the definition, which holds the spread to ruling 107, and `valid` in
   both engines, which don't read a spread there. Outside a selection,
   both engines also admit `x: [&: $.zz]`, where the map `x: {&: $.zz}`
   is `no_path` in all three, and an undeclared name in a template no
   member takes, `x: {&: {v: %Nope}}`, and they leave
   `x: {&: .b, b: 1}` waiting. **Ruled 2026-12-10 (the project's
   owner): the engines move.** Both engines hold a bare spread to ruling
   107 as they hold a generator's template, read a list's bare spread as
   a map's, and refuse an undeclared name wherever it's written. **The
   list's bare spread built 2026-12-16**, by ruling 148's change, and
   **the rest built 2026-12-16** in both engines. `strictRefs` in
   `ts/src/val/PrefVal.ts` and `go/pref.go` walks a spread that is a
   path or a name, as `Val.untakenAt` reads one, and `spreadWaits` reads
   such a spread again once the tree settles where its path waits. `vet`
   refuses an undeclared name in the schema, as generation does
   (`aliasErrors`), and the static cycle check meets such a spread with
   each member (`termsAt` in `ts/src/cycle.ts`, `cycleTermsAt` in
   `go/cycle.go`), so `x: {&: .b, b: 1}` is a cycle. A relative path an
   `emit`'s body writes as a spread is the node's, which the binding
   leaves unbound, as `Val.nodePaths` has it: `markUnbound` marks it,
   a result not taken holds nothing of it, and an `emit`'s table reads
   as a generator's template does. The rows from `bs0` and `bt0` on of
   `test/spec/def-path.tsv` hold it. Building it found #1251.

147. **`+` over two maps.** Raised by #1204 while building ruling 124.
   `x: {a: 1} + {d: 2}` waits in all three, as the reference has any
   pair of operands `+` can't add. A path into it, `y: $.x.d`, waits in
   both engines and is the schema's `error` in the definition. **Ruled
   2026-12-10 (the project's owner): no sum, and a path into it is the
   schema's error.** The `+` waits as before, and a path into it reads
   nothing, since nothing could ever supply it, as ruling 124 reads such
   a path. Both engines move for the path. **Built 2026-12-16** in both
   engines: `namesNothing` in `ts/src/val/PrefVal.ts` and `go/pref.go`
   reads a step into a `+` still to be made, alone, met or marked, as
   naming nothing, whatever its operands, as `Val.atW` reads no step into
   a call, and `heldToMatch` holds each strict path that leads there to
   it. A `match`'s result still supplies any step until the data takes
   it, as `Val.suppliesU` has it. A `+` the data makes is no exception,
   since a path's steps come from the schema. The rows from `ps0` and
   `pt0` on of `test/spec/def-path.tsv` hold it.

148. **A relative path as a list's template.** Raised by #1220 while
   building ruling 129. `a: {&: .x}` is the schema's `error`
   (`no_path`) in all three, since `.x` names nothing at any member.
   `a: [&: .x]` is too in the definition, where both engines admit an
   empty list and refuse each element with `no_path`. **Ruled 2026-12-10
   (the project's owner): the schema's error, as a map's is.** A
   template's path that names nothing at every member is the schema's
   error for a list as for a map. Both engines move. **Built
   2026-12-16** in both engines: `ListVal.unify` in
   `ts/src/val/ListVal.ts` and `ListVal.Unify` in `go/listval.go` look a
   template that is a path up where it's written, as `snapshotRefSpread`
   looks a map's up, so one that names nothing is `no_path` there, with
   no element or with any. A path inside the template is still read at
   each element only, in all three. The rows from `sp165` on of
   `test/spec/def-path.tsv` hold it, and they build the list clause of
   ruling 146 too.

149. **A hidden member holding a call still to be made.** Raised by
   #1197 while building ruling 123.
   `t: hide({k: integer, m: match(.k, 1, 2, 3)})` beside `x: 1` is
   `valid` in the definition and `incomplete` (`mapval_no_gen` at `$.t`)
   in both engines, where a kind under `hide()` holds nothing back in
   all three. **Ruled 2026-12-10 (the project's owner): valid.** A call
   under `hide()` still to be made is left out, as a kind is. Both
   engines move. **Built 2026-12-16**: `BagVal.gen` in
   `ts/src/val/BagVal.ts`, and `MapVal.Gen` and `ListVal.Gen` in `go/`,
   leave out a member that `pendingMarkWrapper` finds a `type()` or
   `hide()` still waiting on its argument, as they leave out a marked
   one, in a map and in a list alike. The rows from `pm0` on of
   `test/spec/def-path.tsv` hold it, from `pendingMarkCases` in
   `spec/Oracle/MarkedMembers.lean`, which carry no theorem, since the
   checker decides no `match` on a path.

150. **An empty anchor for `vet`.** Raised by #1225 while building
   ruling 130. `aontu vet --at ''` anchors at the root in TypeScript, as
   `--at '$'` does, and reads no anchor in Go, and
   `aontu jsonschema --at ''` exports the whole document in both.
   **Ruled 2026-12-10 (the project's owner): no anchor, as Go has it.**
   TypeScript's `vet` moves, and `--at '$'` stays the way to anchor at
   the root. **Built 2026-12-10**: TypeScript's `vet` reads an empty
   `at` as none where it starts, so every reader of the anchor, the
   command, the library and the MCP server's tool, takes it so. The rows
   from `vet-at-empty-is-no-anchor` on of `test/spec/vet.tsv` hold an
   empty anchor, the root and none, which both engines answer.

151. **An anchor inside a disjunction, in `view`.** Raised by #1191
   while building ruling 122. With
   `a: *{x: {title: "Worker", n: 3}} | 1`, `view doc --at '$.a.x'` is
   `no_path` in both engines, where `reaches` takes `$.a.x` as an
   endpoint and `view graph` draws that node, since an option that names
   a place walks maps and lists alone. **Ruled 2026-12-10 (the project's
   owner): the anchor reaches through a choice.** `--at`, `--steps` and
   `--sets` name a place through a default, and through the arms that
   hold it, as a node's field reads since ruling 122. `view doc` and
   `view treemap` keep drawing a choice as one leaf, the model's shape
   as written. Both engines move. **Built 2026-12-11** in both
   engines: `viewAnchor` in `ts/src/view.ts` and `go/view.go` walks a
   place an option names as `readings` reads a field, through a default
   and through the arms of a choice that prefers none, taking the place
   where every arm that holds it holds it alike, the arms of a choice
   inside an arm among them. `--at` and `--steps` read so in every kind
   that takes them, as `--sets` already did. The rows from
   `doc-at-through-a-default` on of `test/spec/view.tsv` hold it.

152. **The scalar types `date`, `time`, `datetime` and `duration`.**
   Raised by ST2 of the language refinement plan's part 10
   (`sketch/LANG-REFINEMENT-PLAN.0.md`), which both engines built first:
   four more types by the convention of decision 137, read by the
   grammars of RFC 3339's dates and times and of ISO 8601's durations,
   where the text a value is written in is not always its canonical
   text, and the order of durations places only some pairs. **Ruled
   2026-11-21 (the project's owner): types made by a call, each its own
   kind** (rulings 30 to 33). The kind is the bare word in every file
   (ruling 122), a name that is also a kind is written in quotes, so
   `format("date")` names the grammar (ruling 51), and a value takes no
   output options but `custom` (ruling 128, decision 138). On 2026-12-10
   the owner settled what the engines' build left open: a value of
   `time` or `datetime` is its instant in UTC, and an instant whose date
   in UTC leaves the years 0000 to 9999 is no value (ruling 131); a
   duration is XML Schema 1.1's months and seconds, so `P1M` and `P30D`
   are two values (ruling 132); and one duration is at most another
   where it is no longer from every start, as decision 153 records
   (ruling 133). **Built 2026-12-10**: `spec/Aontu/ScalarTypes.lean`
   adds `dateSpec`, `timeSpec`, `datetimeSpec` and `durationSpec` to the
   instances of `ScalarSpec`, which grows by what they need beyond
   `semver`. Its canonical text is a partial function, with a reason
   where it refuses, of the text and the fields the grammar reads in it
   (`Reading`): a date's year, month and day, a clock's hour, minute,
   second, fraction and offset, and a duration's units. The host reads
   them (`Host.reading` in `spec/Aontu/Admits.lean`), as it reads which
   texts a grammar admits, so each theorem holds whatever a grammar
   reads, and the arithmetic on them is the definition's (ADR-105). A
   date is its text. A time is its clock in UTC (`Clock.utc`): the
   offset applied, the minutes taken modulo a day, the second as
   written, a leap second kept, the fraction's trailing zeros dropped,
   its point with them where none is left, and `Z`. A `datetime` is its
   instant in UTC (`datetimeCanon`): its date carried by the day the
   offset moves the clock (`prevDay`, `nextDay`), each month's length
   the Gregorian rule's with year 0 a leap year (`Calendar.monthDays` in
   `spec/Aontu/Calendar.lean`), refused with the engines' reasons where
   the carry leaves 0000-01-01 to 9999-12-31. A duration is its months
   and seconds (`durationOf`), a year twelve months, a week seven days
   and a day 86,400 seconds, written by `durationText`: years and months
   from the months, days from the seconds, then `T` and hours, minutes
   and seconds from the rest, each part from its first unit that is not
   zero to its last, no weeks, and `PT0S` for none. Equality is equality
   of canonical text, so `PT60M` is `PT1H` and `P400Y` is not
   `P146097D`. The call makes the value of the canonical text
   (`Host.canonOf`, which `typedOf` in `spec/Aontu/Verdict.lean` reads),
   and is `nil` where the grammar or the canonical text refuses, the
   engines' `scalar_text`. A date is ordered by code point, and a value
   of `time` or `datetime` by the first 8 or 19 characters of its text,
   then the fraction's digits (`clockKey`), so `23:59:60Z` follows
   `23:59:59.9Z` and precedes the next day. Each type names the format
   of its grammar (`ScalarType.grammar`), so `format("date-time")` reads
   what `datetime` reads (`Host.format_scalar`,
   `ScalarType.ofGrammar?`), and the definition holds no format
   `datetime`. The oracle's host reads the four grammars (`readDate`,
   `readClock`, `readDateTime` and `readDuration`), a second of 60 only
   in the minute that is 23:59 in UTC. Each kind meets every other kind
   in `nil`, as `semver`'s does, and a value is no text for `re`,
   `format`, `len`, a string bound, `empty()` and a call on text.
   `vetP_iff`, `admits_meet`, `output_admits` and `output_unique` hold
   with the four types. `ScalarType.le_total` of decision 137 is now
   `ScalarType.order_total`, the order on texts, since the order on
   values of `duration` is not total. Rows tc0 to tc173 and tx0 to tx65
   of `test/spec/def-call.tsv`, tm0 to tm79 of
   `test/spec/def-bounds.tsv`, tk0 to tk119 of
   `test/spec/def-fragment.tsv` and tg0 to tg12 of
   `test/spec/def-gen.tsv` (no tg7, whose value generates nothing), 452
   in all, generated by `spec/Oracle/ScalarTypes.lean`, which both
   engines answer as the definition does.

153. **The order of durations.** Raised by decision 152: a duration that
   counts months lasts a different number of days from different starts,
   a month being 28 to 31 days long, so the order of durations places
   only some pairs. The engines hold which pairs it places (`ordered`)
   beside a total order that extends it but levels some pairs (`order`),
   the mean length. **Ruled 2026-12-10 (the project's owner): from every
   start** (ruling 133 of the lang refinement plan): one duration is at
   most another where it is no longer from the start of any month,
   counted exactly over the 400-year cycle, and a bound admits only what
   the order places inside it. **Built 2026-12-10**: `ScalarSpec` holds
   an order on texts, reflexive, transitive and total, two texts level
   where each is at or below the other (`TotalPre`), and which two texts
   it places, every two for `semver`, `date`, `time` and `datetime`
   (`ScalarSpec.total`). Placement is reflexive and symmetric, and holds
   of the ends of two placed steps up the order
   (`ScalarType.placed_refl`, `ScalarType.placed_symm`,
   `ScalarType.placed_trans`), theorems rather than fields of
   `ScalarSpec`, so that a theorem that reads the order rests on the
   axioms it did, which `spec/Aontu/Axioms.lean` pins. The order on
   values is placed and at or below (`ScalarType.le`), and strictly
   below where placed and not at or above (`ScalarType.lt`), which the
   strict bounds read (`Judge.aboveTyped`, `Judge.beneathTyped`).
   `spec/Aontu/Calendar.lean` holds the calendar: the fewest and most
   days a run of months spans from the first of a month of the cycle's
   4800 (`Calendar.monthSpan`, each further cycle 146,097 days), the
   engines' placement of two durations from them (`Calendar.placedV`),
   and the mean length, a month 2,629,746 seconds (`Calendar.meanLen`),
   by which `durationSpec` orders texts. It proves the lemma the order
   rests on: two durations are placed with the first no longer by mean
   length exactly where it is no longer from the first of each month of
   the cycle (`Calendar.placedV_mean_iff`), of every month
   (`Calendar.placedV_mean_iff_all`), and from any day of any month, its
   months added first, a day past a shorter month's end held to its
   last, then its seconds (`Calendar.placedV_mean_iff_every`, on texts
   `ScalarType.duration_le_iff`). So the order on values is the order
   from every start: reflexive and transitive (`ScalarType.le_refl`,
   `ScalarType.le_trans`, through `Calendar.placedV_trans`), extended by
   the order on texts (`ScalarType.order_of_le`,
   `ScalarType.order_total`), and placed and level exactly where as long
   as each other from the first of every month
   (`Calendar.placedV_level_iff`), as `P400Y` and `P146097D` are
   (`Calendar.durLen_400y`), two unequal values. Each bound's admission
   is monotone in that order (`admits_min_typed_mono` and its three kin
   in `spec/Aontu/Subsume.lean`), though not in the order on texts:
   `min(duration("P30D"))` admits `P31D` and refuses `P1M1D`, longer by
   mean length. A lower and an upper bound that the order leaves
   unplaced or crossed are empty (`emptyBetween` in
   `spec/Aontu/Meet.lean`). `sort` refuses a bag two of whose neighbours
   in the order on texts are unplaced (`sortPlaced`), and `least` and
   `greatest` one whose extreme is unplaced with a member (`typedFold?`,
   `typedExtreme`), the neighbours sufficing since placement holds of
   the ends of two placed steps. The meet keeps every bound, as decision
   137's does, so the bounds the engines keep of a residual, none
   tighter than another they place, are their canon's. Three things are
   stated rather than proved. A start's time of day changes no length, a
   day being 86,400 seconds and a leap second no part of a duration, so
   the definition counts a start by its day. The engines' table of spans
   is `Calendar.monthSpan`, which the rows check at `P1M`, `P1Y`,
   `P400Y` and `P400Y1M`, the engines being outside any proof. And no
   theorem decides the placement of two given durations whose months
   differ, since the kernel can't evaluate the cycle's 4800 starts: the
   compiled oracle answers each row that needs one. Rows tb0 to tb367 of
   `test/spec/def-bounds.tsv` and ts0 to ts99 of
   `test/spec/def-subsume.tsv`, 468 in all, beside the rows of decision
   139 that `sort`, `least` and `greatest` answer, generated by
   `spec/Oracle/ScalarTypes.lean`, which both engines answer as the
   definition does.

154. **The scalar types `uuid`, `uri`, `ipv4`, `ipv6` and `email`.**
   Raised by ST4 of the language refinement plan's part 10
   (`sketch/LANG-REFINEMENT-PLAN.0.md`), which both engines built first:
   five more types by the convention of decision 137, each read by the
   grammar of the format of its name, where the text a value is written
   in is not always its canonical text. **Ruled 2026-11-21 (the
   project's owner): types made by a call, each its own kind** (rulings
   30 to 33). The kind is the bare word in every file (ruling 122), a
   name that is also a kind is written in quotes, so `format("uri")`
   names the grammar (ruling 51), and a value takes no output options
   but `custom` (ruling 128, decision 138). On 2026-12-10 the owner
   settled what the engines' build left open: a URI and a mailbox are
   ordered by the code points of their canonical texts (ruling 135), and
   the canonical text of a URI is the normalisation RFC 3986 bases on
   syntax alone, its section 6.2.2, for every scheme (ruling 137).
   **Built 2026-12-16**: `spec/Aontu/ScalarTypes.lean` adds `uuidSpec`,
   `uriSpec`, `ipv4Spec`, `ipv6Spec` and `emailSpec` to the instances of
   `ScalarSpec`. The grammars stay the host's: `Host.scalar` says which
   texts each reads, and the oracle's host reads them as the grammars of
   the engines' formats do (`uuidReads`, `uriReads`, `ipv4Reads`,
   `ipv6Reads` and `emailReads` in `spec/Aontu/Admits.lean`). The
   canonical texts are the definition's (ADR-105), each a function of a
   text its grammar reads: the hex digits of a UUID in lower case; an
   IPv4 address's four numbers, which its grammar writes with no leading
   zero; an IPv6 address as RFC 5952 writes it, its groups in lower case
   with no leading zero, its longest run of two or more zero groups, the
   first of runs as long, as `::`, and its last two groups a dotted quad
   where it is IPv4-mapped and only there (`ipv6Groups?`, `zeroRun`,
   `ipv6Text`); a URI with its scheme and host in lower case, a
   percent-encoded unreserved character decoded and every other
   percent-encoding in upper case, an IPv6 host as `ipv6` writes it, the
   dot segments of a path that begins with `/` removed, a path with no
   authority that the removal would begin with `//` begun with `/.`, and
   no rule of a scheme's own, so a default port and an empty one stay
   (`uriCanon`); and a mailbox with its domain in lower case, a quoted
   local part written bare where it is a dot-string and else quoted with
   only the escapes it needs, and an address literal as `ipv4` and
   `ipv6` write it, its tag `IPv6` (`emailCanon`). The call makes the
   value of the canonical text and is `nil`, the engines' `scalar_text`,
   where the grammar refuses the text. A UUID is ordered by its 128
   bits, an IPv4 address by its four numbers and an IPv6 address by its
   eight, so `10.0.0.2` is below `10.0.0.10` though its text sorts
   above, and a URI and a mailbox by code point (`Strict.nat` and
   `Strict.lex`), each order total by its construction
   (`Strict.preorder`). Equality is equality of canonical text, so
   `ipv6("::ffff:192.0.2.1")` and `ipv4("192.0.2.1")` are two values of
   two kinds. Each kind meets every other kind in `nil`, as `semver`'s
   does, a bound of one type refuses the values of another, and a value
   is no text for `re`, `format`, `len`, a string bound, `empty()` and a
   call on text, while `+` and `join` read its canonical text. A range
   with no address inside it,
   `above(ipv4("10.0.0.1")) & below(ipv4("10.0.0.2"))`, stands, as the
   engines keep it, since the meet empties a range only where its ends
   cross. The format of each type's grammar is one the checker reads
   (`judge_formatTyped`), so an instance now refutes two rows of
   `test/spec/def-subsume-rows.tsv` that the oracle wrote no row for,
   def-format-over-a-number and def-format-refuses-a-string. `vetP_iff`,
   `admits_meet`, `output_admits` and `output_unique` hold with the five
   types. Rows ic0 to ic215 and ix0 to ix44 of `test/spec/def-call.tsv`,
   ib0 to ib233 of `test/spec/def-bounds.tsv`, ik0 to ik206 of
   `test/spec/def-fragment.tsv`, ig0 to ig49 of `test/spec/def-gen.tsv`
   (no ig8, whose value generates nothing) and is0 to is181 of
   `test/spec/def-subsume.tsv`, 933 in all, generated by
   `spec/Oracle/Identifiers.lean`, and the two rows of
   `test/spec/def-subsume-rows.tsv`, which both engines answer as the
   definition does. A call row meets a call with the value it makes, so
   it fixes the engines' canonical text only up to their own reading of
   that value; the rows ig13 on, each such value generating its own
   text, fix the rest.

155. **The scalar type `bytes`.** Raised by ST5 of the language
   refinement plan's part 10, which both engines built first: a type by
   the convention of decision 137 whose values are sequences of bytes,
   read from text in one of three encodings that a second argument of
   the call names, and sized by their bytes. **Ruled 2026-11-21 (the
   project's owner): bytes a type of its own** (ruling 30), made by a
   call (rulings 31 to 33), its kind the bare word (ruling 122), and a
   value taking no output options but `custom` (ruling 128, decision
   138). On 2026-12-10 the owner settled that `+` and `join` read a
   value's canonical text, base64 with its padding, as for every scalar
   type (ruling 136). **Built 2026-12-16**: `bytesSpec` in
   `spec/Aontu/ScalarTypes.lean`. `ScalarSpec` grows by the encodings a
   second argument may name beside the type's own grammar, none but for
   `bytes`, whose grammar is `base64` and which names `base64`,
   `base64url` and `hex` (`ScalarType.encodings`, `ScalarType.reads`),
   by the grammar its canonical text reads a text in, and by a value's
   size, none but for `bytes` (`ScalarType.size?`,
   `ScalarType.eq_bytes_of_size`). The canonical text decodes the text
   in the encoding named with `Encoding.read` of `spec/Aontu/Text.lean`,
   which `encode` and `decode` read already, and writes the bytes in
   base64 with its padding (`bytesCanon`), so
   `bytes("68656c6c6f", "hex")` is `bytes("aGVsbG8=")`. The decoding is
   the definition's, the host saying only which texts each encoding
   reads, by its name (`Host.scalar`), so that `format("hex")` reads
   exactly the texts `bytes(s, "hex")` reads (`Host.format_scalar`). The
   call reads its name first (`typedOf` in `spec/Aontu/Verdict.lean`): a
   name that is no encoding of the type is `nil`, the engines'
   `encode_name`, before the text is read and beside a value of the type
   too; then a value of the type is itself, and a string is read in the
   encoding named (`typedRead`). A second argument to any other type is
   a miscount (`Fn.takes`), the engines' `func_arity`. Bytes are ordered
   byte by byte, unsigned, a sequence below a longer one it begins
   (`Strict.lex` of `Strict.nat` over `bytesOf`), so `bytes("/w==")`,
   the byte 255, is above `bytes("AA==")` though its text sorts below.
   `len` reads a value's size, a value of `bytes` its count of bytes and
   no other scalar type's value any (`Data.size`), so `len(5)` admits
   `bytes("aGVsbG8=")` and refuses every UUID, and the domains `len`
   constrains take `bytes` (`Val.doms`, `Data.dom_of_size` in
   `spec/Aontu/Meet.lean`). `lit_le_len` in `spec/Aontu/Subsume.lean`
   puts a `len` above a literal whose size it admits, which `leDecF`
   decides, so the row def-count-over-scalar of
   `test/spec/def-subsume-rows.tsv`, `len(2)` above `"xy"`, which it
   left undecided, joins the file. `encode` writes a value's bytes in
   the encoding named, and `decode`, which reads text, refuses a value
   (`encodeOf`, `Val.bytes?`). `vetP_iff`, `admits_meet`,
   `output_admits` and `output_unique` hold with the type. Rows bc0 to
   bc128 and bx0 to bx62 of `test/spec/def-call.tsv`, bb0 to bb107 of
   `test/spec/def-bounds.tsv` and bk0 to bk65 of
   `test/spec/def-fragment.tsv`, 366 in all, beside the rows of decision
   154 that hold a value of `bytes`, generated by
   `spec/Oracle/Identifiers.lean`, and that row of
   `test/spec/def-subsume-rows.tsv`, which both engines answer as the
   definition does.

156. **A kind's word where a call takes a name.** Raised by ST6 of the
   language refinement plan's part 10, which both engines built with
   ST4: once `uri` and `email` are kinds, `esc(s, uri)` and
   `at(d, email)` read a kind where they read a name. **Ruled 2026-11-21
   (the project's owner): the bare word is the kind** (ruling 32), in
   every file (ruling 122), and a name that is also a kind is written in
   quotes (ruling 51), so a kind where a call takes a name is refused,
   the engines' `name_kind`, and `esc(s, "uri")` names the convention.
   **Built 2026-12-16**, with no rule of its own: each call that takes a
   name reads it as text, a string through its riders (`atOf`, `pickOf`,
   `sortProjector?`, `escOf` and `inverseOf` in
   `spec/Aontu/Verdict.lean`), and an `emit` template its `esc` member
   as written (`escWrite` in `spec/Aontu/Alias.lean`), and a kind, of
   the six types of decisions 154 and 155 as of every other, is no text,
   so the call is `nil`, an `error` in the rows, the class the
   definition gives; its code is the engines' alone, as decision 3 of
   this section has it. A call that makes a kind, `uri()`, is refused
   alike, the test being on the value. Rows at231 to at233 of
   `test/spec/def-path.tsv` and x627 to x629 and x1194 to x1196 of
   `test/spec/def-call.tsv` keep their verdict, `error`. `format` and
   `unique` hold their name in the term (`Val.format`, `Val.unique`), so
   no row holds a kind in those two slots, which stay the engines' until
   the definition reads them as calls. Rows nk0 to nk107 of
   `test/spec/def-call.tsv`, 108 in all, generated by
   `spec/Oracle/Identifiers.lean`, which both engines answer as the
   definition does.

157. **A relative path inside a list's marked element.** Raised by #1246
   while building ruling 149. A list holds no position for an element a
   mark of its own leaves out. The definition places a relative path by
   its position, so in `a: [hide({k: 1, m: .k})]` the `.k` names a
   position the list doesn't hold, an `error`, where both engines read
   it inside the element's own map and the document is `valid`. **Ruled
   2026-12-17 (the project's owner): it reads the element it's written
   in**, as a map's marked member does. The definition moves: it places
   the element's paths where the element stands. Both engines stand.

158. **A cycle across two results of a waiting `match`.** Raised by
   #1256 in the review of ruling 142. The definition reads the results a
   waiting `match` could take together, at its place, so
   `x: match($.k, 2, {a: $.x.b, b: 1}, {a: 1, b: $.x.a})` with
   `k: integer` is a cycle that neither result closes on its own, and
   both engines read it the same since ruling 142. A choice's arms are
   read apart. **Ruled 2026-12-17 (the project's owner): each result is
   read apart**, so a cycle has to close within one result, and a search
   that passes through one result of a `match` leaves its others out. An
   arm whose pattern no value of the subject can meet still counts, as a
   failing arm of a choice does (decision 139). The definition and both
   engines move. **Built 2026-12-23** in all three. What counts as one
   `match` was left to the build, which reads it by the choice made:
   `match`es with the same subject and patterns, each path spelled from
   the root, take the same result whatever the data, so they count as
   one. Where one of those reads otherwise from place to place (a name, a
   `key()`, a hole, an `outer()`, a relative path in a generator's
   template), the `match`'s own place is part of the choice. An address,
   `path(.a)`, counts as its text, the same wherever it stands and
   another than `path($.q.a)`. The definition labels each selection by
   its choice (`Decls.labelled`) and, where names reach each other with no key
   between through one, declares each again for each result, as it reads
   where the choice takes that result (`Decls.apart`), so what is left
   for the alias-cycle rule is a cycle one result closes. The engines
   search as before, and only where that finds a cycle do they search
   again with each result told apart (`closed` in `ts/src/cycle.ts`,
   `cycleClosed` in `go/cycle.go`): a cycle that takes a choice two ways
   is searched for again under each of its results alone. Both stop at
   1000 searches of one knot of places, past which the first cycle found
   stands; a limit of 1000 paths followed on the way to one place went
   with decision 139's build. What a generator makes is read as a place
   of its own there, so that a source that reads it in one result and is
   read in the other is no cycle; the definition can't say so until a
   call over a waiting `match` reads (#1203). The rows from `ra0` on of `test/spec/def-path.tsv` hold
   all three, and those of decision 158 in `test/spec/budget.tsv` the
   engines. One case of ruling 142's moved: in
   `match($.k, 2, {b: 1} & match(1, $.x.b, {c: 1}, {c: $.y}), {c: 3})` at
   `x`, beside `y: $.x.c`, the pattern reads the `b: 1` of its own result,
   so the definition finds no cycle, where both engines still let a
   `match` that reads its own place there stand for every result (#1183).
   The case is now the one with `{b: 2}`, whose default closes the cycle.
   Since decision 139 was built the first is a cycle in the definition
   too: a result counts there whether or not some data takes it.

159. **What a trial reads of a member left out of the output.** Raised
   by finding 182 of `admin/handover.md`. A `hide()` or a `type()`
   leaves a member out of the output, and the definition held a trial to
   that output: over `{a: 1, z: hide(2)}` it left `nof(1, {a: 1, z: 2})`
   `incomplete`, where both engines pass it and a `match` with that
   pattern takes the value. **Ruled 2026-12-25 (the project's owner,
   ruling 162 of the language refinement plan): the trial reads the
   member, as `match` does.** The definition moves, and both engines
   stand. Each trial beside a term that holds such a member is answered
   before the visible part is taken (`Val.told` in
   `spec/Aontu/Alias.lean`), on the value the term holds with its hidden
   members in it (`Decls.readings`), and so is a spread's template on
   such a member. A hidden member with no value, `hide(integer)`,
   stands, and a branch asks only that the two meet, so
   `nof(1, {a: 1, z: 2})` admits `{a: 1, z: hide(integer)}` too.
   `contains`, `rest`, `len` and `unique` try the members a container
   holds in the output, wherever they're written, and read what `hide()`
   marks inside each: `len(1)` admits `{a: 1, z: hide(2)}`, which the
   definition refused. Without the fill, the data as written isn't held
   to such a trial (`Val.untold`), since it shows no hidden member. Rows
   from `hm0` on of `test/spec/def-trial.tsv` and of
   `test/spec/def-gen.tsv`, generated by `spec/Oracle/Trials.lean`,
   which both engines answer as the definition does.

160. **What a default's parent type lifts.** Raised by #1291. In
   `x: *{a: number, b: .a} & {a: 5}` another term narrows a member that
   the default holds. The definition lifted the value `b` reads where
   the default stands in the schema, 5, so `b` took an `integer`. Both
   engines lift what the default reads by itself, `number`, so `b` takes
   anything, and over `{"x": {"b": 2.5}}` the definition answered
   `invalid` and both engines `valid`. **Ruled 2026-12-25 (the project's
   owner, ruling 167 of the language refinement plan): a member the
   default holds is lifted as the default alone holds it**, not as the
   rest of the schema narrows it, since a term beside a default says
   what the document may hold, and it still holds whatever replaces the
   default. Where the default lacks the member, the schema's other terms
   supply it, as before. The definition moves, and both engines and the
   row `pref-lone-path-parent-arm-of-a-kind` of `test/spec/pref.tsv`
   stand. The parent arm reads a path into the preference's own place in
   the document less the terms met beside it (`Val.aloneAt`,
   `Val.lessAt`), and in the whole document where that names nothing
   (`Decls.ofPathsHeld`), all in `spec/Aontu/Paths.lean`. Another lone
   preference met there stays, since the two read as one default (ruling
   53). Rows from `ba828` on of `test/spec/def-path.tsv` and row `ba81`
   of `test/spec/def-gen.tsv`, generated by
   `spec/Oracle/ArmsBeside.lean`, which both engines answer as the
   definition does.

<<<<<<< c015b31ec
=======
161. **A member beside a disjunction that reads a key of its arms.**
   Raised by #1289. In `x: ({k: 1} | {k: 2}) & {a: .k}` the `.k` names a
   key that only the arms hold. The definition refused the schema, an
   `error`, as `docs/reference-language.md` had a path from outside into
   an arm name nothing, and both engines read the member in each arm.
   **Ruled 2026-12-25 (the project's owner, ruling 166 of the language
   refinement plan): in each arm.** A member that is no arm is a
   disjunction of one, so it reads as `{a: .k} | string` does, which the
   definition took apart already (ruling 53). The definition moves, and
   the reference's sentence with it, and both engines stand. A meet of
   one disjunction, or one lone preference, and a conjunct that reads
   its place is read as the disjunction of the meets of the two
   (`Val.meetOrs`, `Val.prefAlone`). Where the two are written apart
   they are brought together first (`Val.besideMet`): a member two
   maps or lists declare (`Val.gather`), a template that lands on a
   member, the template or the member the disjunction
   (`Val.landChoices`), and a name for the disjunction
   (`Val.nodesBeside`), all in `spec/Aontu/Paths.lean`. A path from any
   other place into an arm still names nothing. A disjunction a path
   copies, `x: $.t & {a: .k}` with `t: {k: 1} | {k: 2}`, isn't one of
   these: `x` takes the one arm `t` holds, where a name leaves each use
   its own choice, and the definition still refuses it. Rows from
   `ba930` on of `test/spec/def-path.tsv`, generated by
   `spec/Oracle/ArmsBeside.lean`, which both engines answer as the
   definition does.

>>>>>>> 10aff2b67
162. **A cycle a spread closes in one result of a waiting `match`.**
   Raised by #1275 in the review of ruling 142, which left it to the
   data. With `k: integer` and `y: $.x.q.b`, the schema
   `x: match($.k, 2, {q: {}, &: {b: $.y}}, {q: {b: 1}})` was
   `incomplete` with no data, `valid` where `k` is 1 and `invalid` where
   it's 2, in the definition and in both engines, while the same result
   with the member written out, `{q: {b: $.y}}`, is an `error` whatever
   the data. **Ruled 2026-12-25 (ruling 165 of the language refinement
   plan, the project's owner): the schema's error**, in every mode of
   `vet`, as the written member's cycle is. All three move. The check of
   decision 139 reads it: before the data takes a result, a spread in it
   lands on each member the schema puts at that place, in the result,
   beside the `match` or in another `match`'s result, with the arms and
   results of both terms (`Decls.standsIn`). A spread that a path, a
   name or a copy leads to counts where it's read, as it lands there
   once the data has taken the result (`Decls.withLed`): beside
   `w: match($.k, 2, {&: {b: $.y}}, {})`, the schema `x: $.w & {q: {}}`
   is the same error. So a cycle still has to close within one result,
   and a result the schema leaves counts for nothing. Beside the data
   (`Under.late`), a spread in a result that waits lands on nothing, so
   a member the data alone supplies closes no cycle of the schema's. The
   engines' search after evaluation does the same: a spread evaluation
   has met already lands there only on what still waits beside it.

   Two readings were a choice of the build, and all three share them. A
   spread and a member in the results of two `match`es close a cycle, at
   any depth, as members written there do, unless the two are different
   results of one choice, as decision 158 counts choices. Two `match`es
   over one subject with patterns 2 and 3 are two choices, so theirs
   close one though no data takes both, as members written there do
   (rows `wc36` and `ra87`). And a member that a generator makes counts,
   in the result or beside the `match`, as it does with no `match`
   around the two, where the schema settles the generator's source (rows
   `wd165` to `wd167` and `we189` to `we224`). A source the data has to
   fill makes none before it does. A choice that a result holds is read
   by its arms, so a cycle that a spread in one of them closes is the
   schema's error too. The rows from `wd0` and from `we0` on of
   `test/spec/def-path.tsv` hold all three, those from `wc282` to
   `wc296`, from `wc306` to `wc308`, from `ac471` to `ac488`, from
   `ac1572` to `ac1574`, from `ac1581` to `ac1583` and from `ac1605` to
   `ac1607` there are now `error`, and the `path-cycle-spread-` and
   `path-recursion-spread-` rows of `test/spec/budget.tsv` hold the
   engines.

163. **A relative path that leads back to itself.** Raised by #1304. With
   `t: type({v: integer, k?: ..t})` and `x: $.t`, the definition made a
   copy at `x` as it does for any path that reads its own place (decision
   26), read the `..t` in it as `$.x.t`, which names nothing, and
   answered `error` for all data. **Ruled 2026-12-25 (ruling 168, the
   project's owner): such a path is a recursion**, which reads where each
   level stands, and only once something meets the level. **Built
   2026-12-26** in the definition, after both engines. A path is a
   recursion where it names a place around itself, or where following the
   place it names, through names and paths and past a key or an element
   at least, comes to a path written with the same steps that names the
   place too (`Decls.recurs`), whether it is relative or from the top.
   Where neither the data nor another term of the schema meets it
   (`Decls.meetsAt`), it reads as `any`, but one from the top whose place
   refers to itself through such paths alone as written. Where one does,
   it reads as the copy (`Decls.reads`, `Decls.placed`), whose own
   relative paths are read from there. So a level's missing path is a
   fault of the data that opens the level, `invalid`, and of the schema,
   `error`, where the schema opens it, as in `k?: ..t & {w: 1}`.
   Five readings moved with it, each to what both engines answered
   already. A template's spread that is a relative path is held to name
   something in a copy too, wherever the data writes the list or the map
   (`Decls.copyBares`). A copy of a type that refers to itself takes no
   seal, as a use of it takes none (`Decls.unsealed`, decision 10). A
   copy of a place that holds a marked path, `u: hide(.t)`, copies what
   the path names. A choice that a name's body holds in an arm drops
   its own arm where that arm's path names nothing, and not the arm
   around it (`Val.inArms`), so `x: null | %t` with
   `%t = {k?: null | $.zz}` takes a map. And the template of a list in a
   default is lifted where it is a copy, as a map's is
   (`Decls.armChosen`), decision 165's rule.
   Rows `ry0` on of `test/spec/def-path.tsv` hold the reading, and rows
   `rw0` on a default over a list whose template names a name or a path.
   One document parts from both engines, so no row holds it: with
   `x: *{v: 1, k?: ..x}`, data that write `x.k` meet a level whose own
   `..x` names a place that isn't there, and the definition says
   `invalid`, as both engines do for the same body without the `*`,
   where under it they say `incomplete`. A
   copy that leads back to itself and that nothing meets waits, however
   its path is written: `x: $.t` with `t: {v: 5, k?: ..x}` is
   `incomplete`, as with `k?: $.x`, and `x: $.t & {}` gives the value.

164. **A check over a field with no value yet.** Raised by ruling 163 of
   the language refinement plan, on what `vet` answers where the data is
   still to come. For `r: {lo: integer, hi: integer & min(.lo)}` the
   definition and both engines answered `error` whatever the data, since
   a kind orders nothing, while in a template or an arm the same check
   was judged with the data. **Ruled 2026-12-25 (ruling 163, the
   project's owner): the check waits for the data**, wherever the schema
   writes it. The definition moves here, after both engines. Where the
   paths of a document become names (`Decls.withPathsFrom`), and where an
   arm is read on its own (`Decls.armChosen`), `Decls.awaiting` reads each
   check whose argument is, or holds, a path to a field with no value yet
   (`Decls.noValue`) as a term that waits: a bound, a size, and the count
   of `nof` and `contains`. The argument may hold the path inside a check
   of its own, bare or in a meet or a choice (`Decls.waitsIn`), as in
   `below(integer & min(.a))`, and the outer check waits with the inner. A trial's condition waits by the check it
   holds. The term is a sum nothing settles, met with the kinds the check
   could still hold (`Val.checkWaits`), and it keeps the arguments, so
   that a cycle through them stays the schema's error. The tree the data
   reads in is read the same way, so data that gives the field a value
   leaves the check to its own rules, and data that doesn't is
   `incomplete`. A check over a check that waits waits with it: the bodies
   are read again until a round changes none, at most one round more than
   there are names (`Decls.awaitRounds`), so a chain of checks waits
   however long it is. A bound over a check is judged by those rules too: with
   `a` given, the argument is still a kind or a bound and names no end,
   so `below(integer & min(.a))` admits nothing and the data is `invalid`.

   A kind, a bound, `any`, a choice with no default, a `match` whose
   subject has none and another check that waits have no value yet. A
   default is a value, so a check over one is
   an `error` still (row `bd72`), and so is one over a field that no value
   could make a check of, beside anything the check could then hold. The
   readings the ruling doesn't state are the engines', each stated as a
   rule: a size and a count read a number's kind or a bound as they read
   `len(integer)`, so over an optional `n?: integer` the size is made and
   takes any list; one over `any`, a trial or a choice waits; and a path
   to a check that waits says nothing of its kind, so `neq(.a, .p)` waits
   where `a` is `min(.lo)` and `p` a string.

   A check waits whatever values the field could still take, so `b` in
   `{a: min(9), b: 9 | (1 & min(.a))}` is an open choice though every `a`
   it admits refuses the arm. Two checks that wait on each other give
   neither field a value: in the schema they close a cycle, an `error`.
   Where the data alone supplies the member that closes one, as in
   `r: {&: {b: min(.c), c: min(.b)}}` beside `{"r": {"k": {"b": 2}}}`,
   the definition says `invalid`, as of any cycle only the data's tree
   holds, and both engines say `incomplete`. Two that wait on each
   other from the arms of choices part the three, before the ruling as
   after it, and stand with #1255.

   Rows from `ck0` on of `test/spec/def-path.tsv` hold all three, those
   from `ck732` on a check inside a check's argument, rows from `cx0` on
   a chain of checks, rows from `cy0` on a check over a `match`, and
   `bd66` to `bd71`, `bd123` to `bd131`, `bd144` to `bd146` and `bd162` to
   `bd164` moved with the ruling. The `vet-check-` rows of
   `test/spec/vet.tsv` hold the engines on the forms the definition
   doesn't read, such as `re` and `format` over a path.
165. **The parent type of a recursive name under a default.** Raised by
   #1315. `*x` is `x | super(x)`, and `Val.super` lifts a name to
   itself, so with `%t = {k: 1, b?: %t}` and `x: *{a: %t}` the parent arm
   held `%t` as written and the definition refused `{a: {k: 2}}`, which
   both engines left `incomplete`. **Ruled 2026-12-25 (ruling 169, the
   project's owner): each level takes its own parent type**, so the
   parent type of `%t` is what `%s = {k: integer, b?: %s}` names.
   **Built 2026-12-26** in the definition, after both engines. The parent
   type of a recursive name is a name of its own (`liftName`), and its
   body is the name's body as it reads on its own, lifted, each recursive
   name in it read as that name's parent type (`Decls.lift`,
   `Decls.withLifts`, `Decls.callsMade`). It stays a residual where the
   recursion does and unfolds a level where a map or a list meets it. Four
   parent types above any value is above every kind, so the fourth is its
   own. `Val.super` still lifts a name to itself, which is what a
   `super()` a document writes answers, where both engines leave the call
   unmade. A default no disjunction's reading reaches, in a template, a
   result or a name's body, is written as its two arms
   (`Val.parented`), and the second carries the mark of a parent type
   (`Val.parentOf`), so that a default around it lifts the value it
   prefers and not the pair (`Val.unparented`, `Decls.nodeHeld`). That moved a reading
   without a recursion too: in `x: *{a: *%t}` with `%t = {k: 1}` the
   definition lifted `k` twice and took `{a: {k: 2.5}}`, which both
   engines refuse. Rows `dl0` on of `test/spec/def-path.tsv` hold all
   three. Two families have none, since the definition doesn't finish
   reading them, with a default or without: a recursion written beside a
   map, as in `%t = {k: 1, b?: %t & {z: 1}}`, and a default that reads
   its own place, `x: *{k: 1, b?: $.x}`, which both engines leave
   `incomplete`.
166. **A copy of a template that a `close()` around it closed.** Raised by
   finding 254. With `y: close({&: {a: 1}, b: {a: 1}})`, `x: copy($.y)`
   took a key more at `x.b` and none at a new `x.m`, whose template kept
   the seal, and with the seal written in the template,
   `y: close({&: close({a: 1}), b: {a: 1}})`, it took one at `x.b`, which
   the template closes. Both engines answered by the order of the two
   statements. **Ruled 2026-12-25 (ruling 164, the project's owner): the
   copy opens what the `close()` closed**, so `copy(close(v))` is
   `copy(v)` for any `v`, wherever the copy is written, and only a seal
   the template writes is the template's own. **Built 2026-12-26** in the
   definition, after both engines. A seal tells whose it is by a mark no
   document writes. What a `close()` around a container adds to a template,
   or to a member the template reaches, is lent (`lentMark`,
   `closeSeal`), and a seal such a template holds already is its own
   (`ownMark`, `Val.ownTemplates`). A copy takes off what was lent and
   every seal outside a template, and keeps a template's own
   (`Val.lifted`); `open()` leaves every template's seal, as before
   (decision 44). A member a sealed container
   declares meets the container's template with the keys of both, so that
   `close({&: {a: 1}, b: {}})` gives `b` its `a`, as `close($.T)` of the
   same value does and both engines do, where the definition had called
   the literal an `error`. The reader writes a sealed literal
   that holds a spread as the `close()` over the literal, where it had
   sealed each literal in it. `Val.super` keeps the two marks, so that a
   copy of a parent type opens as well.
   A copy or an `open()` of a recursion reaches each level the recursion
   unfolds. The name it reads is a name of its own (`openName`), whose
   body is the name's with its seals lifted, each recursive name in it
   read so in turn (`Decls.withOpens`, `Decls.openedIn`), as decision 165
   declares a parent type. A `close()` around such a copy keeps the
   definition's seals. Rows `co0` and `cu0` on of
   `test/spec/def-path.tsv` hold the two.

## 8. Risks

| Risk | Mitigation |
|---|---|
| Proofs need Lean skill the project does not yet have on every contributor | rules are readable without it; a rule may land with its proof marked `sorry` for one phase, and the phase does not land while any remains |
| The printer is wrong and the differential compares the wrong thing | the canon check of §5; the printer is under a hundred lines |
| The owned numbers make the data model heavy | P1 holds each leaf as the reference describes it, and takes a library only if the owned one proves slower to reason about |
| Positivity blocks trial schemas inside values | decision 2 of §7, settled at P3 before P4 is started |
| The exhaustive oracle grows past what CI can run | the exhaustive set is bounded per phase and the random set is seeded; the first 9,600 rows cost the TypeScript runner about two minutes and the Go runner three seconds, so the bound is set with that figure in view |
| The definition and the reference drift | each reference section cites its rule from P7 on, and the link check already reads every tracked page |
| A library dependency brings the network into the build | core Lean until a phase proves the need, and the release archive pinned by hash either way |
