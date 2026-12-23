# Capability review — progress register

This is the single record of **where the [capability review](index.md)
stands**: every numbered phase of G1–G12, its status, and the artifact
that proves it.

An entry belongs here when it is a *numbered phase of a gap document's
implementation plan*. The design itself — what a capability should do,
what was rejected, what the risks are — stays in the gap document. This
file answers one question only: **has it landed, and what proves it?**

## Why this file exists

Before it, that question had no answer in one place. The complete
statement of what had landed existed in exactly one artifact — the body
of commit `87f4d37`, which names "G1 0/1/6, G2 1, G5 1/2/5" in passing
while doing something else — and a reader who did not know to run
`git log` had eleven partial, mutually inconsistent sources to
reconcile: eight gap documents all headed *"Status: design proposal"*
including three that are partly implemented, an index whose "Verified
codebase facts" list carries four strikethrough corrections, a
CHANGELOG whose newest heading predates the review, and eight "nothing
may regress" baselines quoting four different spec-suite sizes between
them, none of them current.

This repository has already diagnosed that failure mode in writing, in
[`docs/contributing/conventions.md`](../../docs/contributing/conventions.md#known-tsgo-divergences),
recording why the divergence record moved to
[`DIVERGENCE.md`](../../DIVERGENCE.md):

> Kept in one place deliberately: the same divergence had been
> described in an AGENTS.md section, a ledger comment and an upstream
> doc, and they drifted apart — the ledger claimed a behaviour was
> still divergent for some time after it had been aligned.

The remedy applied there — one register, one protocol, siblings that
state what they are *not* — is what this file applies to capability
progress. Its siblings: [`ADR.md`](../../ADR.md) for decisions that
must not be quietly reversed,
[`DIVERGENCE.md`](../../DIVERGENCE.md) for permanent TS/Go non-parity,
[`test/spec/divergent.tsv`](../../test/spec/divergent.tsv) for parity
debt, and [`docs/test-coverage.md`](../../docs/test-coverage.md) for coverage
exclusions.

## What "landed" means

ADR-001 sets the bar, and it is higher than "the code exists":

> **LANDED** — every named deliverable of the phase exists; where the
> phase touches language behaviour it exists in **both** ports; and
> shared rows in `test/spec/*.tsv` pin it. A phase whose behaviour is
> implemented in TypeScript alone is not landed, it is partial.
>
> **PARTIAL** — some named deliverables exist and others demonstrably
> do not. The entry says which, so the remainder is a work item rather
> than a rediscovery.
>
> **NOT STARTED** — no deliverable of the phase exists. Drafted spec
> rows under [`test/spec/draft/`](../../test/spec/draft) do not change
> this: a draft is a design artifact, not an implementation, and by the
> [parity-probe rule](../../docs/contributing/testing.md#the-parity-probe) it cannot
> become an executable row until the behaviour it describes runs in
> both engines.

The status words are the ones the repo already uses (`OPEN`/`CLOSED` in
the divergence ledger, `Accepted`/`Superseded` in the ADR register).

## The update protocol

1. **A phase's status changes in the same commit that changes its
   status.** This is the rule that already keeps
   [`test/spec/errcodes.tsv`](../../test/spec/errcodes.tsv) accurate —
   "new engine codes must land with a registry row in the same change"
   — and errcodes.tsv is the one landing record in this repository that
   has never gone stale. **The STRUCTURE of this file is machine-checked
   since 2026-09-09** — `ts/test/capability-review.test.ts` derives the
   summary table from the rows below it, requires every gap document to
   have a section here and a row in the index, requires every LANDED row
   to cite a path, a symbol or a link, and resolves every link. What it
   cannot check is whether a pin is TRUE, so for that the discipline is
   still the whole mechanism, and this rule is still the rule.
2. **An entry cites artifacts, never intentions.** A pin is a path, a
   spec file, a symbol, or a commit hash that a reviewer can re-check
   in under a minute. "Designed", "planned" and "in progress" are not
   statuses.
3. **A phase that lands differently from its design says so here**, and
   the gap document is corrected in the same commit. G1.6 is the worked
   example: it landed broader than written, and both the register and
   the design text have to carry that or the next reader plans against
   a rule that is not the one in the engine.
4. **Entries are updated in place, not appended.** Unlike the ADR
   register, phase status has no history worth preserving — the git log
   holds it. What is preserved is the *departure* note, because that is
   design information.
5. **Counts of the shared suite kept by hand live here and nowhere
   else**; `docs/test-coverage.md` writes its own from the tree. All eight
   gap documents had frozen a row count into a "nothing may regress"
   clause, and all eight had gone wrong by a thousand rows or more.
   **Applied:** all twelve gap documents now link this line or name no
   count, and the one that still shows figures marks them as
   at-drafting. As of this register's last update the suite is
   **136 `.tsv` files, 134 row-bearing, 31,701 rows**, in thirty-five
   modes — `verdict` 20,353, `subsumption` 3,574, `errc` 1,409, `gens`
   1,407, `canon` 1,204, `gen` 663, `jsonschema-import` 499, `err` 422,
   `jsonschema` 397, `view` 319, `vet` 218, `errcode` 195, `fmt` 194,
   `subsume` 184, `query` 98, `jsonschema-upgrade` 75, `why` 53,
   `views` 47, `hcanon` 46, `hash` 43, `patch` 41, `jsonschema-output`
   39, `graph` 38, `template` 34, `diff` 28, `fmt-lint` 28, `relation`
   25, `reaches` 19, `tlog` 11, `trim` 11, `trace` 9, `agentsmd` 7,
   `fmt-template` 7, `fmt-template-lint` 3, `fmt-refuse` 1.
   (Re-derived 2026-10-20 with the two commands below, when G10 phase
   2 added `test/spec/tlog.tsv` with eleven rows in the new `tlog`
   mode. The count takes in the definition's ten `def-*.tsv` files,
   with their `verdict` and `subsumption` rows, and the rows other
   files gained after 2026-10-16, all of which landed without this
   line being re-derived.
   Re-derived 2026-10-16 with the two commands below, when two
   `divergent.tsv` entries closed with three `file.tsv` rows and two
   `vet.tsv` rows. The count takes in the ten `optional.tsv` rows and
   three `vet.tsv` rows of the fix for #312, which landed without this
   line being re-derived.
   Re-derived 2026-10-11 with the two commands below, when the review
   of G12 phase 18 added a `jsonschema.tsv` row and two
   `jsonschema-import.tsv` rows.
   Re-derived 2026-10-11 with the two commands below, when G12 phase
   18's SchemaStore subset added fourteen `jsonschema.tsv` rows and
   re-pinned ten, added twelve `jsonschema-import.tsv` rows and
   re-pinned ten, and added eleven `meta.tsv` rows, four
   `optional.tsv` rows, three `alias.tsv` rows and three
   `constraint-nof.tsv` rows.
   Re-derived 2026-10-10 with the two commands below, when G12 phase
   18's spellings added twenty-six `jsonschema.tsv` rows, seventeen
   `jsonschema-import.tsv` rows, three `alias.tsv` rows and a row each
   to `constraint-contains.tsv` and `constraint-nof.tsv`, and the
   canonical meet order re-pinned rows of `aontu-profile.tsv`,
   `hcanon.tsv`, `marks.tsv`, `jsonschema.tsv` and
   `jsonschema-import.tsv`.
   Re-derived 2026-10-10 with the two commands below, when G12 phase
   18's probe added seven `subsume.tsv` rows and a `jsonschema.tsv` row,
   and re-pinned four `subsume` rows of `constraint-contains.tsv`,
   `constraint-nof.tsv`, `constraint-when.tsv` and `rest.tsv`.
   Re-derived 2026-10-10 with the two commands below, when the
   recursion design's P3 replaced the two `subsume` rows of
   `recursion.tsv` with twenty-eight.
   Re-derived 2026-10-10 with the two commands below, when `main`,
   carrying #315's 144 `view` rows, ten `views` rows and five
   `errcodes.tsv` rows, was merged into the G12 branch.
   Re-derived 2026-10-10 with the two commands below, when G12 phase
   17 added the `jsonschema-output` mode with thirty-nine rows and
   seven `jsonschema-import` rows to `jsonschema-import.tsv`, and two
   `vet.tsv` rows, and re-pinned the 138 `vet` rows with findings for
   each finding's `pointer`. The count takes in the seventy rows of
   G12 phase 16, which landed without this line being re-derived.
   Re-derived 2026-10-09 with the two commands below, when G12 phase
   15 added `test/spec/jsonschema-upgrade.tsv` and the
   `jsonschema-upgrade` mode with seventy-five rows, added twenty-three
   `jsonschema-import.tsv` rows and re-pinned eleven, added three
   `alias.tsv` rows and two `ident.tsv` rows, and added the
   `jsonschema_dialect` row of `errcodes.tsv`.
   Re-derived 2026-10-09 with the two commands below, when G12 phase
   14 re-pinned the twenty `constraint-re.tsv` rows the owned matcher
   moves and added eighty, re-pinned two `format.tsv` rows and added
   twelve, re-pinned twenty-two `jsonschema-import.tsv` rows and added
   eight, and added six `jsonschema.tsv` rows and twenty-nine
   `str.tsv` rows.
   Re-derived 2026-10-09 with the two commands below, when G12 phase
   13 added `test/spec/format.tsv` with 185 rows, twenty-six
   `jsonschema-import.tsv` rows, twelve `jsonschema.tsv` rows and the
   `format_unknown` and `format_grammar` rows of `errcodes.tsv`.
   Re-derived 2026-10-09 with the two commands below, when G12 phase
   12 added `test/spec/rest.tsv` with fifty-six rows, twenty
   `jsonschema-import.tsv` rows and re-pinned one, twenty-one
   `jsonschema.tsv` rows and re-pinned one, five `constraint-nof.tsv`,
   three `constraint-when.tsv`, three `budget.tsv`, two
   `constraint-must.tsv`, two `gen-match.tsv` and one `vet.tsv` row, and
   the `rest` row of `errcodes.tsv`.
   Re-derived 2026-10-09 with the two commands below, when G12 phase
   11 added fifteen `jsonschema-import.tsv` rows and re-pinned three,
   eighteen `jsonschema.tsv` rows, six `alias.tsv` rows, four
   `meta.tsv` rows, two `ident.tsv` rows and the `jsonschema_budget`
   row of `errcodes.tsv`.
   Re-derived 2026-10-08 with the two commands below, when G12 phase
   10 added `test/spec/ident.tsv` with sixteen rows, fifty-eight
   `jsonschema-import.tsv` rows, ten `jsonschema.tsv` rows and three
   `alias.tsv` rows, re-pinned nine `jsonschema-import.tsv` rows, and
   added the `ident_place` and `jsonschema_ref` rows of
   `errcodes.tsv`.
   Re-derived 2026-10-08 with the two commands below, when G12 phase
   9's second part, the `$defs` and `$ref` export, added twenty-five
   `jsonschema.tsv` rows and re-pinned three.
   Re-derived 2026-10-08 with the two commands below, when G12 phase
   9 added sixty-five `jsonschema.tsv` rows, nine for the kind split's
   fold and fifty-six for the template and guarded-spread readers,
   and re-pinned two the fold changed.
   Re-derived 2026-10-08 with the two commands below, when the riders
   on a top and the drive of a meet were fixed and the content
   keywords moved to the string branch, adding thirty rows: eleven in
   `meta.tsv`, four in `deprecate.tsv`, two in `marks.tsv`, seven in
   `types.tsv` and six in `jsonschema-import.tsv`, which re-pinned
   `import-annotations-all` too.
   Re-derived 2026-10-08 with the two commands below, when `must` on
   the admission trial (ADR-055) added nine `constraint-must.tsv` rows
   and a `budget.tsv` row at a `must` past the trial budget, and
   re-pinned the `js-must` row of `jsonschema.tsv`.
   Re-derived 2026-10-08 with the two commands below, when the fixes
   for the automated review of #314 added twelve rows across three
   files: seven `jsonschema.tsv` rows for exact count endpoints and
   code-point key order, four `jsonschema-import.tsv` rows for a count
   past int64 and subschemas nothing references, and one `vet.tsv` row
   for data the schema completes at its root; three
   `jsonschema-import.tsv` rows moved the arrays they point into from
   `$defs` to `prefixItems`, since `$defs` holds schemas.
   Re-derived 2026-10-08 with the two commands below, when the four
   defects JSONTestSuite found added twelve rows, five in `budget.tsv`
   for the parse-depth guard, four in `edge.tsv`, two in `ref.tsv` and
   one in `vet.tsv`, and the coverage gates added three: a
   `jsonschema.tsv` row for an exact count bound, a `jsonschema.tsv`
   row with a loss at the root, and a `budget.tsv` row at a `when`
   condition past the trial budget.
   Re-derived 2026-10-08 with the two commands below, when G12 phase
   3's trial budget added two `budget.tsv` rows and the `trial_budget`
   row of `errcodes.tsv`; the exact-number rule re-pinned fifteen rows
   and added none.
   Re-derived 2026-10-08 with the two commands below, when the fixes
   for the automated review of #309 added forty-three rows across six
   files and re-pinned one `subsume` row the number-domain canon
   moved.
   Re-derived 2026-10-08 with the two commands below, when `main`,
   carrying the fix for #304 and its one `gen` row, was merged into the
   G12 branch. The branch's own line read 6,309 and was stale by
   twenty: the closed-map fix (ADR-053) added fourteen `close.tsv`
   rows, three `constraint-nof.tsv` rows and three `jsonschema-import`
   rows after phase 8 counted.
   Re-derived 2026-10-01 with the same commands when G12 phase 8
   added `test/spec/meta.tsv` with 89 rows, 27 `jsonschema-import` rows,
   and 20 rows across four other files. Earlier the same day phase 7
   added `test/spec/constraint-contains.tsv` with 62 rows and 19
   `jsonschema-import` rows, and phase 6 added
   `test/spec/constraint-when.tsv` with 63 rows, 24 `jsonschema-import`
   rows and the `when` row of `errcodes.tsv`, and phase 5 added `test/spec/constraint-nof.tsv`
   with 62 rows, 41 `jsonschema-import` rows and the `nof` row of
   `errcodes.tsv`, and phase 4 added `test/spec/constraint-mulof.tsv` with
   54 rows and seven `jsonschema-import` rows, and phase 3
   added `test/spec/jsonschema-import.tsv` and the `jsonschema-import`
   mode with 134 rows, and 52 rows across seven other files. Earlier
   the same day phase 2 had added thirty-five rows across six files,
   after phase 1 had added forty-two `jsonschema` rows. Before that re-derived 2026-09-30, when the review
   of G12 added six rows; `main` already read 5,570 against the 5,567
   written here, three `err` rows having landed without this line.
   Before that re-derived 2026-09-29, from 113 files,
   111 row-bearing and 5,166 rows; the mode list is unchanged. Before
   that 2026-09-18, twice: the first derivation that day read
   5,153 and was overtaken within hours by `cf75be16`, which added
   thirteen `alias.tsv` rows — which is the argument for keeping the
   reproduction commands here rather than the number anywhere else.
   **A MODE LEFT THE LIST, which a count alone would have hidden**:
   the `render` mode and its 106 rows are gone,
   `test/spec/render.tsv` having been deleted in `43c145c0`, and
   `trace` is what stands in the tally where a reader would look for
   it. Before that 2026-09-13; before that 2026-09-06, when RENDER P8
   added `template.tsv` and the `template` mode; earlier the same day
   RENDER P3 added `render.tsv` and the
   `render` mode, P4 added two rows to it and P5 fifty, with four
   profile rows beside them, P6 added `gen-form.tsv` and the
   `replace` rows of `gen-emit.tsv`, and P7 nineteen more `render` rows
   for the trace and the coverage report; earlier that day RENDER P2 added the membership rows
   to six files, and the `aontu:` scheme and its two models
   landed with `aontu-scheme.tsv`, `aontu-code.tsv` and
   `aontu-profile.tsv`; before that 2026-09-04, when `gen-emit.tsv` landed the rule layer's
   dispatch and `str.tsv` its string builtins; before that, 2026-09-03 for the 0.56.0 release, where
   `aontu fmt` added `fmt.tsv` and `aontu view` added `view.tsv` and
   `views.tsv`, and the line had gone stale in exactly the way it
   predicts below.
   `divergent.tsv` and `signature.tsv` are the two files that carry no
   rows. This line has now been wrong seven times, six of them within a
   day or two of being corrected, and each time it was falsifiable in
   the two commands below — which is the point of carrying them. The
   lesson is not that the number is hard to get right: it is that
   nobody runs a command a document merely offers. A count is only as
   current as the last commit that touched `test/spec/` and remembered
   this line.)
   Reproduce with
   `ls test/spec/*.tsv | wc -l` and
   `cat test/spec/*.tsv | grep -P '\t' | grep -vc '^#'`.

## Summary

Ninety-two of the ninety-three phases in the table below have moved;
eighty-four of those are complete, one is partial, and seven were
retired, superseded or removed by an ADR. **These four numbers are the
total row of the table below**, which
[`ts/test/capability-review.test.ts`](../../ts/test/capability-review.test.ts)
derives from the phase rows and holds the table to — so quoting them
here rather than counting again is what keeps this paragraph from
drifting away from the rows, which is how it went wrong before: it
read seventy-two and sixty-three, and split the retired seven into two
groups of three, and it read seventy-nine and three for two phases
after the table had moved on. The seven are named in their own
sections; the phase that has not moved is G10 phase 6. G12 was
opened on 2026-09-30, landed its first eight phases on 2026-10-01, was
widened by a review on 2026-10-06 that returned four of them to
partial, landed its ninth and tenth on 2026-10-08, its eleventh to
sixteenth on 2026-10-09, its seventeenth on 2026-10-10, and its
eighteenth and last on 2026-10-11.
G5 phase 6 is
deliberately held for the next major release, a release act rather
than an engineering one. **G9 phase 0 became partial on 2026-08-30
without this register saying so**: #99 fixed two of its four named
deliverables while closing `use-cases/BUGS.md` §58 and §62, and the
row was still reading NOT STARTED a day later. That is protocol rule
1 failing in the direction it is least able to catch — the register
does not go stale by misrecording what it recorded, it goes stale
when work lands under a heading that does not name the phase it
discharges. G7 phase 7 was found partial on 2026-08-21 — its
`--jsonl` flag was unreachable in the Go port and TTY-gated in the
TypeScript one — and was closed on 2026-08-24; its row records what
the fix was and why the earlier tests could not see the defect.

A second defect in the same surface was found on 2026-09-17 while the
report's own fields were being written down: a finding reporting an
engine code carried the class of the query's own failures rather than
the code's registry class, and on three surfaces carried an empty
message, the whole rendered error, or terminal colour escapes. No
phase row moves for it — the surface was there and answered — and the
reason the goldens could not see it is worth the line: they pinned
`code` and `note` and deliberately excluded `message` as per-port
prose, and `class` rode along as neither. It is in the goldens now,
for `query`, `why`, `view` and `views` alike.

| Gap | Capability | Review phase | Landed | Partial | Not started | Retired |
|-----|-----------|--------------|--------|---------|-------------|---------|
| [G1](g1-constraint-algebra.md) | Constraint algebra | A | 7 | 0 | 0 | 0 |
| [G2](g2-validation-verb.md) | The validation verb | A | 6 | 0 | 0 | 0 |
| [G3](g3-subsumption-evolution.md) | Subsumption, evolution | B | 7 | 0 | 0 | 0 |
| [G4](g4-identity-relations.md) | Identity, relations | C | 5 | 0 | 0 | 2 |
| [G5](g5-trust-contract.md) | Trust contract | A | 5 | 1 | 0 | 0 |
| [G6](g6-distribution.md) | Distribution | B/C | 5 | 0 | 0 | 0 |
| [G7](g7-machine-access.md) | Machine access | B | 7 | 0 | 0 | 0 |
| [G8](g8-generation.md) | Generation | C | 6 | 0 | 0 | 1 |
| [G9](g9-transformation.md) | Declarative transformation | D | 7 | 0 | 0 | 3 |
| [G10](g10-transparency.md) | Transparency log | D | 4 | 0 | 1 | 1 |
| [G11](g11-agent-onramp.md) | Offline agent on-ramp | A | 7 | 0 | 0 | 0 |
| [G12](g12-jsonschema-fidelity.md) | JSON Schema fidelity | C | 18 | 0 | 0 | 0 |
| | | **total** | **84** | **1** | **1** | **7** |

*Retired* counts the rows whose status is SUPERSEDED, RETIRED or
REMOVED, and they fall on two sides. Four landed first — G4.0 and
G4.1 (ADR-014), G8.4 (ADR-018), G9.4 (ADR-038, the renderer and its
lowering). Three were retired before any of them was built — G10.5 (ADR-019, whose log service "will not be built"),
and G9.5 and G9.8 (ADR-023, each recorded as "Nothing was built";
G9.7 was retired with them and LANDED on 2026-09-11, so it counts on
the other side and ADR-023 is itself retired). A
phase that landed and was then taken out by an ADR is neither landed
nor not started — nor is one an ADR closed before any of it was built
— and until 2026-09-05 this table
counted such rows on whichever side kept its total at sixty-five
while the sections below held sixty-seven rows (G8 alone was listed
as five where it has seven). The row count is
`grep -cE '^\| \*\*[0-9]' sketch/capability-review/progress.md`.

Against the review's own [sequencing](index.md#sequencing):

- **Phase A — make the claim true.** Nearly done. The trust contract
  (G5.1–2) and the error-code registry (G2.1) are in, **G1 is
  complete** — all seven phases, both ports, shared rows, and the
  ADR-002 gate back at 100% in both — and so is **`aontu vet`**:
  engine (G2.2), command (G2.3), Go port (G2.4) and the delivery skin
  (G2.5: SARIF in both ports, the `vet-action/` composite Action, and
  `--watch`), with verdict exit classes an agent loop can branch on and
  the `vet` rows both runners execute — counted by rule 5 above, not
  here, because the figure this sentence carried (46, at G2.6's
  landing) had nearly trebled by the time anybody re-read it. G1 landed
  more than the sequencing table's "constraint algebra core (bounds,
  regex, length/count)" asked for: cross-field residuation and the `must`
  escape hatch are in too. **G2 is complete**: multi-error collection
  (G2.6) landed, so a report lists every contradiction the fixpoint can
  reach, deduplicated to one finding per cause. **G5 is complete but
  for one release act**: the trust profile (include capability plus
  deterministic budgets) is in both ports at every surface, the shared
  suite is hermetic under it, and the include manifest makes the
  hermeticity file set observable — what remains of A is only G5.6's
  default FLIP, staged for the next major version with its warning
  window already shipping.
- **Phase B — differentiate.** Underway, and **G3 is complete** —
  subsumption is a query and a gate: the recursion in both ports
  (G3.1–2), its rules and the `subsume` rows of
  `test/spec/subsume.tsv` (G3.0, 97 at landing), the `subsume` and
  `breaking` CLI verbs with `git#rev` resolution and the
  `aontu_policy.compat` declaration (G3.3), the `deprecate()` mark
  with its three point-of-use surfaces (G3.4), the default-validity
  lint (G3.5) and the `trim --check` redundancy reporter (G3.6). The
  **canon-hash pins meaning rather than text** (G6.0–1): the hash form
  in both ports, `aontu hash` on both command lines, and full
  `aon1-…` strings pinned cross-implementation by the shared suite —
  the review's Phase B "canon-hash pinning" item, useful with no
  registry behind it. And the **query surface has opened** (G7.1–2):
  `aontu model get` selects one node by path and renders it plainly or
  as a lattice abstraction, in both ports, with the "view subsumes
  truth" property mechanically asserted by every projection row rather
  than promised. **Provenance is a verb** (G7.3–4): `aontu model why`
  names every contribution to a value with the site it was written at,
  from a recorder that hooks the one place every meet passes through
  and is off by default. And **patch is a verb** (G7.5):
  `aontu model set` appends
  a path-flattened conjunct to an overlay, refuses to write a change
  that contradicts a pinned value, and rests on an order-independence
  the suite asserts row by row. **The delivery skin is on** (G7.6):
  an MCP server over the same contracts the CLI prints, a path-
  addressed `diff`, a published grammar the suite's own canon corpus
  is run against, a generated AGENTS.md stanza, and a skill whose
  examples are executed. **G7 is complete** (G7.7):
  the REPL loads a document and answers `:get`, `:keys` and `:why`
  about it in both ports, and LSP hover can carry the provenance record
  behind a config gate. The `--jsonl` session mode that makes it
  machine-drivable was the reason this phase read PARTIAL on 2026-08-21
  — unreachable in the Go CLI, TTY-gated in the TypeScript one — and
  was closed on 2026-08-24. Re-checked 2026-08-28: piping
  `:load <file>` and `:get $.b.c` into `aontu --jsonl` answers one JSON
  object per line, byte-identical in both ports.
- **Phase C — scale.** G4 is complete, and so are G6 and G8. **G8**
  is the generation combinators: **G8.0**, the staging rule they all
  share, which replaced the pass-count hack the review named as the
  strain; **G8.1**, `pack` and `each` — children made from data that
  is already in the model, so the list and the children built from it
  cannot drift; **G8.2**, `filter` and `match`, which select by
  unification rather than by a predicate language of their own;
  **G8.3**, the placeholder `_`, the language's first reserved literal
  since it gained `top` and its first deliberate breaking change; and
  **G8.4**, the pipe (since removed, ADR-018). **G6 is the
  distribution layer**: module
  identity and local resolution (G6.2), the `tidy`/`vendor` tooling
  (G6.3), and the publish boundary (G6.4) — so a module has a name, a
  local closure, a lockfile written in canonical form, and an artifact
  description gated on the breaking check. The network verbs landed on
  2026-09-16 as G10 phase 3, with trusted publishing as phase 4 the
  same day, under ADR-039. The sequencing table's "JSON Schema
  interop" is export only; G12, opened on 2026-09-30, is its plan, and
  its phases 1 and 2, the truthful exporter and the engine
  prerequisites, landed on 2026-10-01.

**Every phase of G1–G8 has now landed but one**; G9 and G10, opened
after this paragraph was written, carry their own partials and
unstarted phases in their sections below. G5.6 — the
include-capability default flip — is deliberately held: it is a
release act rather than an engineering one, and its warning window is
already shipping. G7.7 was partial for a different reason, and is now
closed: it had been graded LANDED on the strength of artifacts that
exist, and running the two CLIs side by side found one of them
unreachable. Existence is not reachability, and a pin sweep cannot tell
the difference — which is why its closing tests drive the real entry
points rather than a hand-built state.

A separate readiness caveat, which this register carried until the
release, is now **closed: the work below is released.**
npm `aontu@0.53.0` and Go `go/v0.1.11` were published on 2026-08-28
from commit `2cec558`, over the OIDC trusted-publisher path in
`.github/workflows/publish.yml` — so every CLI verb (`vet` included),
the MCP server, and all of G3, G4, G6, G7 and G8 are installable for
the first time. `npm view aontu version` answered `0.53.0` that day, the proxy
resolves `github.com/aontu-lang/aontu/go@v0.1.11`, and both tags point
at that one commit. **Twenty-two releases have followed** (counted
from [CHANGELOG.md](../../CHANGELOG.md) on 2026-09-29): 0.54.0 / go 0.1.12
on 2026-09-02 (tags at `3dbb5ef`), 0.55.0 / go 0.1.13 on 2026-09-03
(`69b80b7`), 0.56.0 / go 0.1.14 on 2026-09-03 (`22a5d31`), 0.57.0 /
go 0.1.15 on 2026-09-05 (`05a8760`, the merge of #148), 0.58.0 /
go 0.1.16 on 2026-09-06 (`47d36b8`, the merge of #169), 0.59.0 /
go 0.1.17 on 2026-09-07 (`64b8f84`, #173 squashed onto `main`), 0.60.0
/ go 0.1.18 on 2026-09-07 (`0db9752`, the merge of #175), 0.61.0 /
go 0.1.19 on 2026-09-07 (`d98665a`, the merge of #180), 0.62.0 /
go 0.1.20 on 2026-09-10 (`0296379`, carried to `main` by the merge of
#192), 0.63.0 / go 0.1.21 on 2026-09-12 (`215b5b1`, the merge of
#206), then — through 0.64.0, 0.65.0 and 0.66.0 — 0.67.0 / go
0.1.25 on 2026-09-17 (`0436c12b`, the merge of #244), 0.68.0 /
go 0.1.26 and 0.69.0 / go 0.1.27 on 2026-09-18, and, once
[ADR-041](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-041--the-npm-package-and-the-go-module-share-one-version-series)
merged the two version series, 0.70.0 (2026-09-19), 0.71.0 and
0.72.0 (2026-09-21), 0.73.0 (2026-09-22), 0.74.0 and **0.75.0 on
2026-09-24**, the newest release CHANGELOG.md records; the tree
reads 0.76.0 (`ts/package.json`, `go/aontu.go`). What the npm
registry and the Go proxy answer today is not re-checked here;
CHANGELOG.md is the record this paragraph cites.

**The canon-hash parity fix `dc652ba` is now in a release**, and this
paragraph said the opposite until 2026-09-18. `git merge-base
--is-ancestor dc652ba v0.67.0` succeeds, so the cross-port agreement
G6 phases 0 and 1 record is no longer a claim about HEAD alone: it
holds for `aontu@0.67.0` and `go/v0.1.25`. It did NOT hold for
`aontu@0.63.0` or `go/v0.1.21`, which render a refer residual's
element type differently (`use-cases/BUGS.md` §95), so one document
hashed to two `aon1-` pins under that pair — which is why a pin
recorded against a release names the release it was taken from.

**0.58.0 is the release G9 was held for.** RENDER.0.md §6 recorded the
owner's decision of 2026-09-05 — cut nothing until the validation
system renders and passes, rather than ship a verb that had generated
nothing real — and `test/system/rb-solar` passed on 2026-09-06. So
`aontu render` in full (P0 through P8), the alias operator, the
bare-text rule and the first complete system built with them are
installable together, which is the first time any of `render` has been.

What the caveat said before, which was accurate then: **most of the
work below was not in a released artifact — but not none of it.** The
npm `aontu@0.52.1` and Go `go/v0.1.10` release commits sit MID-review:
their trees carry the G1 constraint algebra's whole atom vocabulary
(`min` through `must`, with phases 4–5's completing fixes still ahead
of it), the errcodes registry and the written G5 trust contract, while
everything after commit `8ee985c` — every CLI verb (`vet` included:
the 0.52.1 `ts/src/cli.ts` has no occurrence of it), the MCP server,
and all of G3, G4, G6, G7 and G8 — was unreleased. (That paragraph
originally claimed both tags predate the first review commit; git
ancestry disproves that, and
[`status-2026-08-21.md`](status-2026-08-21.md#2-none-of-it-is-released)
carries the same correction.)

The two defects `status-2026-08-21.md` named as blocking the 0.53.0
release were closed on 2026-08-24 — the served-evaluation confinement
hole, and the five cross-port `vet` verdict flips, four of them named
in that report and the rest found by sweeping around them
(`re("x{y}")`, a quantified `^`/`$`, and a `}` closing no quantifier)
— with 37 shared rows pinning the agreement and both coverage gates
back at 100%. The Go half shipped as **0.1.11**, a patch on the 0.1.x
series, rather than the 0.2.0 that report anticipated.

One structural note the sequencing table itself makes: G7's query/MCP
surface depended on nothing, and shipped in 0.53.0 with the rest.

## G1 — a real constraint algebra

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **0** — algebra on paper | S | **LANDED** | `docs/reference-language.md` "The constraint algebra (specified)": all three tables the phase names — meet, emptiness, and **subsumption** — plus the canonical atom order, tower rulings, the lazy-endpoint/eager-emptiness decision, and `length` as Unicode code points. `test/spec/constraint-bound.tsv`, `constraint-re.tsv`, `constraint-length.tsv` and `constraint-cross.tsv` all promoted (the draft directory is now empty). Fold-defect guard rows in `disjunct.tsv`. Commit `98fc1bf`, completed by the subsumption table. |
| **1** — numeric and lexical bounds, `neq` | M | **LANDED** | `ts/src/val/ConstraintVal.ts` (`cjo = 50000`) + `go/constraint.go`; `min`/`max`/`above`/`below`/`neq` in both registries (12 → 17 builtins); `test/spec/constraint-bound.tsv`, `constraint-product.tsv` (all 256 ordered pairs), `errcodes.tsv:constraint`; law tests `ts/test/constraint-laws.test.ts` + `go/constraint_laws_test.go` over `test/spec/files/constraint-atoms.txt`. Commit `ae82828`. |
| **2** — `re` | M | **LANDED** | `ReConstraintVal` (`ts/src/val/ConstraintVal.ts`) + the `re` arm of `newConstraint` (`go/constraint.go`); `re` in both registries (17 → 18 builtins) and both LSP completion lists; the portable-subset scanner (`nonPortableRe` at landing, mirrored statement for statement in both ports — since replaced outright by `normaliseRe` under ADR-003, as recorded below); `test/spec/constraint-re.tsv` (118 rows at 2026-09-05; 89 at landing, promoted from the draft with every expectation re-probed) and the differential corpus `test/spec/files/regex-corpus.tsv` (400 patterns, both normalisers pinned); `errcodes.tsv:constraint_pattern`. |
| **3** — `length` and `unique` | M | **LANDED** | `LenConstraintVal`/`UniqueConstraintVal` (`ts/src/val/ConstraintVal.ts`) + the `length`/`unique` arms of `newConstraint` (`go/constraint.go`); both in both registries (18 → 20 builtins) and both LSP completion lists; `unique` is the first zero-arity built-in, so `arityText` gained a "no arguments" case. `test/spec/constraint-length.tsv` (102 rows at 2026-09-05; 92 at landing, promoted from the draft with every expectation obtained by running BOTH engines and diffing). **Departure from the design:** implementing it added one rule the design did not have — sizing atoms fold LAST in a conjunct (`LATE_CJO` in `ts/src/val/ConstraintVal.ts`, `sizingCjo` in `go/constraint.go`), or `a:length(2) a:{x:1} a:{y:2}` would count the first fragment alone and refuse the layering the language exists for; `docs/reference-language.md` "Sizing atoms fold last" carries it, and `MapVal`/`ListVal` hand a constraint peer back to the constraint because the order reverses who drives the meet.  **2026-08-27, the reserved arity is spent (use-cases/REVIEW.md finding I).** `unique()` compared WHOLE members by canon, so "no two services share a port" and "unique event ids" were inexpressible and two records differing anywhere else slipped through -- the reference acknowledged this and reserved the atom's one argument for a PROJECTOR. `unique(k)` is that spelling: no two members may share the named key. A member without the key FAILS rather than being skipped (distinctness that cannot be shown is distinctness the collection does not have, and skipping would let one keyless record hide a duplicate), and so does a member that is not a map. `unique(a) & unique(b)` demands BOTH -- the keys accumulate, since each names a different axis and dropping either would silently weaken the constraint -- with canon sorting them after the bare atom so two documents saying the same thing render the same string, and subsumption requiring the general side's every key on the specific side. It also RETIRED the "no arguments" arity phrasing: `unique` was the only built-in taking none, and a phrasing for a count no entry carries is untested prose pretending to be tested, which is the rule `arityText`'s own header states. Nine rows in `constraint-length.tsv` (unique-by-key-*, unique-arity-message) plus two in `subsume.tsv`. |
| **4** — cross-field arguments, residuation | M | **LANDED** | `settle` in `ts/src/val/ConstraintVal.ts` + `go/constraint.go`: an atom whose arguments have not settled becomes `pending` and resolves through `unify`, mirroring `FuncBaseVal`'s discipline. `test/spec/constraint-cross.tsv` (30 rows, promoted from the draft with every expectation obtained by running BOTH engines and diffing) covers reference and expression arguments, forward and chained references, the sizing/pattern atoms' own arguments, spread templates carrying a bound onto children, constraint-bearing disjuncts, and the `budget_passes` boundary. **Unblocked, by three parser fixes.** The phase unmasked a family of func-paren comma-group defects: TS handed the handler the UNREDUCED operator tree, Go's `addition-infix` handler read the rule's open token unguarded and PANICKED when a `+` was the last member, and TS dropped every argument after a single-segment `$.z`. The Go panic was fixed in this repository and the other two upstream in `@tabnas/expr` 0.5.4 (tabnas/expr#42, #43, raised from this work) — all squash-merged in PR #56, commit `853963e`; the branch-local hashes this pin once named no longer resolve. Those three are pinned by the `neq-comma-*`, `min-expr-arg-*` and `neq-ref-*` rows in `constraint-bound.tsv`. **Departure from the design:** writing the rows found two Go-only defects the probe corpus had missed — `setPaths` had no `ConstraintVal` arm, so a pending atom's arguments carried no path and an unresolvable `min($.zz)` located its `no_path` at the ROOT, and the fold's re-wrap was pathless, so `budget_passes` named `$` where TypeScript names the node. Both are fixed and pinned by the `-sited` rows. |
| **5** — `must` | S | **LANDED** | Band B in both ports as a kept, never-simplified field on the residual, folded LAST (`LATE_CJO`/`sizingCjo`, generalised from the sizing rule) so it checks the finished value, against a CLONE so the check reports without contributing; error code `must` in `errcodes.tsv` with the author message carried into the hint. `test/spec/constraint-must.tsv` (28 rows at landing): evaluate-only reporting, the late fold over layered fragments, checks kept in written order without dedup, reference and expression arguments, container arguments, and the argument discipline (parse-time arity, string message, a check holding a nil refused as an argument). **Two departures from the design:** `must` joining the late-fold slot is what generalised it, so `docs/reference-language.md` "Sizing atoms fold last" now names all three late atoms — Go's `cjo()` was missing the `must` arm entirely, which fired the check against the first fragment, and the `must-folds-last` rows pin it. And an **effectful** argument is refused at construction: `move()` hides its resolution target in place, and settling a pending argument runs that against the LIVE root before the trial clone is taken, so `b:1 a:must(move($.b),m) a:1` dropped `b` in Go and raised `internal` in TypeScript. The sibling atoms already refused it for a different reason (an effectful value is not an orderable scalar), so this is `must` joining a policy the family had; `must-move-arg*` pins it. |
| **6** — number exactness | S | **LANDED** | `isLossyIntegerLiteral` → `lossy_integer_literal` in `ts/src/lang.ts` and `go/lang.go`; `test/spec/number-tower.tsv`, `number-model.tsv`, `scalar.tsv`. Landed inside the number tower, commit `51e8149`. |

**N3, key patterns, landed on 2026-11-24 as the call `keyed(p, t, e?)`**,
and adds no phase to the table. G1 held N3 as deferred; ruling 18 of
[the lang refinement plan](../LANG-REFINEMENT-PLAN.0.md#the-rulings-on-parts-2-to-7)
took it up as a call in place of the key form, and its task KP1 built
it. `buildCall` in `ts/src/lang.ts` and `go/lang.go` builds the
`match(key(0), p, t, e)` that carries it out, with `any` where `e` is
left out, so it evaluates as G8 phase 2's `match` does, and canon
writes it as `keyed` (`KeyedFuncVal`, and `callName` in `go/func.go`),
as ADR-080 asks. It is declared in
`test/spec/signature.tsv` (72 -> 73 builtins), named in the four
grammars and both LSP completion lists, read in the definition as
`Val.keyedCall` (`spec/Aontu/Syntax.lean`), and held by
`test/spec/keyed.tsv` and rows yk0 on of `test/spec/def-trial.tsv`.

**Phase 0's subsumption table** was the last of its three tables to be
written, and for a while the reason this phase read PARTIAL: the phase
text names "the pairwise meet / emptiness / subsumption tables", and
only the first two existed. It is now in
`docs/reference-language.md`, "Subsumption" — the per-atom rules for
`A ⊒ B`, with the two approximations (`re` compares patterns as text;
`must` is opaque) marked as such and both failing toward "not
subsumed", which is the safe direction for the compatibility check G3
puts on top. G3 phase 0 is its consumer, and it is no longer blocked.

**Phase 2 departed from its drafted rows in one place, and the probe is
why we know.** The draft predicted `string & re("^[a-z]$")` would canon
as `string&re("^[a-z]$")`. Both engines agree it canons as
`re("^[a-z]$")`: a pattern implies the string kind exactly as a numeric
bound implies `number`, and the phase-1 row `bound-number-passthrough`
already pinned the implied kind being dropped. The promoted row records
the probed behaviour and says so inline.

Phase 2's subset had to be tightened twice, and the second time was
review finding a real defect rather than a style point. The first draft
whitelisted `(?...)` groups but left ESCAPES as a blacklist, and two
escapes it had never heard of silently diverged: `\A` and `\z` are
anchors in RE2 and identity escapes matching a literal letter in
JavaScript, so `re("\A") & "x"` held in Go and failed in TypeScript —
precisely the divergence the subset exists to prevent. `\s` was the
same story on a different axis (Unicode whitespace in JavaScript,
ASCII-only in RE2). Escapes are now a whitelist too. The lesson is
general enough to state: **in a two-engine subset, every axis must be a
whitelist, because a blacklist admits the next divergence by
construction.**

**The enforcement mechanism was then replaced outright, and that is now
[ADR-003](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-003--host-provided-semantics-are-normalised-not-trusted).**
Three leaks in one day — two from review, one from writing documentation,
none from a test — established that a blacklist of known-bad constructs
cannot work: its correctness is a claim about the author's knowledge of
two large external systems, and nothing in the suite can falsify it.
`re` now **normalises** instead: aontu defines what `\d`, `\s`, `.`,
`\A` and `\z` mean and rewrites the pattern before either host engine
compiles it, so the hosts only ever see constructs they cannot read two
ways. Refusal is reserved for what has no rewriting (backreferences,
lookaround) and for the one axis rewriting cannot reach (complexity).
The result is a LARGER accepted subset than the blacklist allowed, with
a stronger guarantee. `test/spec/files/regex-corpus.tsv` pins both
normalisers over a generated corpus so drift fails in whichever port
drifted.

The third leak, which prompted it, was the subset's own blind spot
rather than review's: **JavaScript matches UTF-16 code units by default and RE2
matches code points**, so `re("^.$")` accepted U+1D11E in Go and refused
it in TypeScript — and `re("^..$")` did the exact reverse. The
TypeScript port now compiles with the `u` flag, which makes `.` and
every quantifier count code points in both engines. That flag also makes
JavaScript refuse `\-` outside a character class where RE2 accepts it,
so the scanner now allows `\-` only inside a class; adding the flag
without that rule would have traded one divergence for another.

The same review found that `re` also breaks the *termination* clause in
one port. `(a+)+$` against twenty-nine characters takes 45 seconds under
JavaScript's backtracking engine and 0.065s under RE2, and a regex match
is counted by no evaluator budget, so an untrusted schema could stall
the TypeScript evaluator indefinitely — the unattended-agent case the
language is for. The subset now refuses a quantifier applied to a group
containing a quantifier or an alternation, which keeps `docs/trust.md`
clause 2 true in the port that has the problem. Recorded there as
bounded-by-construction rather than bounded-by-budget, with the residual
risk (polynomial backtracking is still admitted) stated. **The
principled fix is a linear-time regex engine in TypeScript** so the two
ports share a complexity class as well as a semantics; that is a
dependency decision, not a phase-2 one.

Phase 2 also added the `constraint_pattern` code (class `conflict`) for
a pattern outside the portable subset — the design text does not name a
code, and the phase-1 precedent of one `constraint` code for the whole
family would have given the most likely authoring mistake in the atom a
generic message. The refusal reason is a fixed string rather than the
host engine's message, so the whole error frame stays byte-identical
across ports even when it is the host compiler that objected.

**Phase 6 landed broader than its design.** The design scoped the
refusal to the `(2^53, 2^63)` magnitude band and stated that
"`test/spec/scalar.tsv` extreme-magnitude rows are untouched"; the
landed rule is **exactness, not magnitude**, so `scalar.tsv:hex-big`
did flip to `hex-big-err`, and more than the one sanctioned row
changed. `test/spec/number-tower.tsv` records the reason inline:
"contrary to what the design and G1 both said before this phase checked
the arithmetic". The G1 text carries the correction now — both its
phase-6 paragraph and its risks table say the landed rule is exactness
and that more rows changed than the design sanctioned.

**A former known limit of phase 1 is gone.** Until 2026-09-05 this
paragraph said that a preference meeting a constraint inside a conjunct
(`min(1024) & *8080`) did not resolve to the default, and only the
disjunct form did. Since ADR-011 re-founded preferences it does: both
CLIs generate `8080` and canon `*8080` (re-probed 2026-09-05). The old
sentence survives in `docs/reference-language.md`'s constraint section
and in the comment above `constraint-bound.tsv:bound-pref-disjunct`,
and no `gens` row pins the conjunct form; both are work items.

**A second constraint design landed on `main` and is now reconciled,
2026-08-28.** [`sketch/AONTUCONSTRAINTS.0.md`](../AONTUCONSTRAINTS.0.md)
was uploaded in commit `8d892a4` as that commit's only content, written
downstream from a boru survey of **Go port v0.1.6** and cross-checked
against real `cue export`. Nothing in this repository referenced it. It
is not a competing design — it surveyed a tree predating most of G1's
landing — but read as current it misleads in both directions, so its
disposition is recorded item by item in
[g1-constraint-algebra.md](g1-constraint-algebra.md#reconciliation-with-the-2026-08-27-constraint-design-note)
and its own header now says which parts are stale. In summary, with all
twelve of its §2 rows re-run against `aontu@0.53.0` and `go/v0.1.11`:
its **D1** and **D2** were fixed one day before it landed (ADR-004,
ADR-007), and its `D1-a` recommendation is what the engine does; its
**N1**/**N2** landed as capabilities under function syntax
(`min`/`max`/`above`/`below`/`neq`/`re`) rather than the CUE operators
it proposed, which is why the lexing break its §10 budgeted for never
happened; its `D6-a` string bounds are in. **The operator spellings are
now declined outright** —
[ADR-008](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-008--constraints-are-named-not-spelled-with-operators),
2026-08-28: constraints are named, not spelled with operators, and
adopting them later needs a new ADR. That settles a question this
register had left open. It also removes the premise behind §45 (below),
which is now retracted.
**N3** key-pattern constraints
(`&"^env_"` is a parse error in both ports) are **DEFERRED as of
2026-08-28 by maintainer decision** — a choice, not a blockage: `re`
supplies the pattern machinery and `&:` spreads the scoping point, so
nothing is missing but the decision to build it. The sized-integer sugar
(`int8` is the bare string `"int8"`) is **not being built, because the
language already expresses it**: a `type()`-marked block of named
constraint aliases gives `uint8`, `port` and anything else without a
keyword, emits nothing, and unlike a closed list of built-in names it
composes — an alias may be defined in terms of another, or narrowed
where it is used. Verified in both ports and pinned by
`test/spec/constraint-alias.tsv` (21 rows at 2026-09-05; 8 at landing — BUGS.md §48's composition fix added the rest on 2026-08-28); documented normatively in
`docs/reference-language.md` "Named constraint aliases" and as a task in
`docs/how-to/name-a-reusable-constraint.md`, both executed by
`ts/test/docs.test.ts`. This phase set never scoped either item.

**BEYOND THE PHASES: the sized numbers, landed on 2026-11-27 as the
bundled model `@"aontu:num"`**, which adds no phase to the table and
keeps the decision above: there is no keyword, and `a: int8` is still
the bare string `"int8"`. Ruling 27 of
[the lang refinement plan](../LANG-REFINEMENT-PLAN.0.md#the-rulings-on-parts-2-to-7)
took the names up as a model, and its task BT4 built it, in
[`aontu/num/num.aontu`](../../aontu/num/num.aontu), copied by
`make aontu` into `ts/src/aontumodel.ts` and `go/aontumodel/num/`.
`$.aontu.Num` holds the integer names CUE predeclares, `Int8` to
`Int128` and `Uint8` to `Uint128`, and `Float32`, each `type()`-marked
and each an ordinary value a project narrows. The 64-bit and 128-bit
names are `(integer | biginteger)` with exact `0d` bounds, the lower
one `-0d…`, and `Float32` is a `number` within the largest finite
float32 magnitude written exactly, with no precision constraint, since
a constraint cannot say one. The members are PascalCase as
`aontu:system`'s are, which is the maintainer's to change. Held by
`test/spec/num.tsv`, every expectation from both engines; documented in
`docs/reference-language.md` "The `aontu:num` sized numbers", with a
pointer from `docs/how-to/name-a-reusable-constraint.md`. No code is
registered.

**RECURSION P3 LANDED 2026-10-10** (sketch/RECURSION.0.md,
[ADR-067](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-067--subsumption-reads-a-recursion-as-the-definition-it-names)),
in both ports: subsumption reads a recursive position as the
definition it names, unfolded against the document it was written in,
and assumes a pair of bags already under comparison subsumes while its
own comparison runs, comparing each pair once (`subsumeRecursion`,
`assume` and `settle` in `ts/src/subsume.ts`, `subsumeRecursion`,
`subAssume` and `subSettle` in `go/subsume.go`). Two recursions of one
shape subsume each other whatever their definitions are called, a
recursion and its unrolling subsume each other in both directions, and
a definition that disagrees is refused once, where the walk first meets
it. Under the `gen` profile an unfolded definition reads the marks of
the place it stands in, since an expansion clears the definition's
own; the `defaults` profile unfolds as well; and a recursion with no
structure to unfold, `a: $.a`, is residue as before. Pinned by the subsume section of `test/spec/recursion.tsv`:
`subsume-different-recursions-are-undecided` re-pinned as
`subsume-recursions-of-one-shape-subsume`, and twenty-six rows added,
every expectation from both engines; a recursion whose definition its
document does not hold, which no evaluated pair produces, is
`sub_unresolved` in a unit test in each port. Documented in
`docs/reference-language.md` ("Recursive positions") and in the
executed `aontu subsume` scenario of `docs/reference-api.md`. G12
phase 18, which needed it, can start. **Departures:** two. The
identity rule that decided two recursions with the same hash form
(use-cases/BUGS.md 64) no longer decides them; both unfold, and
identity still decides other residue. And the seen-pair memo settles
each pair once, where the plain reading of it, an assumption dropped
when its comparison returns, walks every path through a cluster of
definitions that refer to one another: ten that each refer to every
other took 42 seconds. A yes that assumed a pair still running waits
on that pair, and sixteen take under a second.

**RECURSION P0+P1 LANDED 2026-08-29** (sketch/RECURSION.0.md,
plus its P2 vet flows, pulled forward because the anchored meet needed
the schema root), in both ports: where `RefVal`'s prefix test answered
`path_cycle` for a self-reference, it now mints a RECURSIVE RESIDUAL
— `$.spec.Step` inside `Step` means the fixpoint. The residual
expands ONE LEVEL PER MEET with concrete structure (per-destination
clone, marks and identity walk-cleared at every depth, rebased to the
drive path unless lifted out of its tree), stays SYMBOLIC in canon
and the `aon1-` hash (the mu-form; a recursive schema's canon is
finite and reparses to itself), and refuses at generation only where
a REQUIRED recursive position never met data (`recursion_unexpanded`;
the depth budget answers `recursion_budget`) — guardedness is
EMERGENT, never statically analysed. The FIXPOINT-REFERENCE RULE
makes canon converge: a reference resolving to a definition that
contains the recursion of its own target (a minted residual OR a raw
reference to it — the answer is order-independent) itself answers the
residual. Mutual pairs, `*null |` guards, tree spreads and recursive
`%aliases` all work (`%json =
null|boolean|number|string|[&: %json]|{&: %json}` is the JSON value
space in one line); subsume over an unexpanded residual answered
`undecided` until P3 (above). P0 is the §52 regime-4 fix: `same()`/`valSame` compare
spreads and X-C3 landed as the `list_length` trial gate, so
`[] | [&: T]` selects by shape. Two engine rules fell out: reference
walks descend through a PENDING `hide()`/`type()` wrapper onto a bag
(closes BUGS §53 as well as the one-bag schema shape), and vet's
anchored meet keeps the settled schema root for the residual's walk
(`_fixroot`/`fixroot` — before it, bad data at depth vetted VALID
unchecked under `--at`). Pinned by `test/spec/recursion.tsv` (28 rows
at 2026-09-05; 25 at landing), the re-adjudicated rows in budget/alias/disjunct/errcodes
TSVs, and paired anchored-vet unit tests; documented in
`docs/reference-language.md` ("Recursive references (fixpoints)") and
`docs/how-to/define-a-recursive-schema.md`, both executed;
exercised end to end by `use-cases/13-recursive-schema` (and BUGS §52
is FIXED per regime). `jsonschema` `$defs`/`$ref` export remains (the
rest of P2, now owned by G12 phase 4), and P3,
subsumption through expansion, landed on 2026-10-10 (above).

**THE GRAPH ATOMS RIDE THE VALUE 2026-11-17** (sketch/RELATIONS.0.md),
in both ports, fixing #816 and #750: `acyclic()` and `inverse(k)` met
with a value hand it back, the declaration riding it as a record that
every meet unions, and the relation checks read the declarations from
the finished value by the key each atom is met at. The held value, its
self-drive and the context registry are gone. Pinned by seventeen rows
in `test/spec/relation.tsv` and nine in `test/spec/hcanon.tsv`.

**RELATIONS P2 LANDED 2026-08-29** (sketch/RELATIONS.0.md), in
both ports: the graph atoms — `acyclic()` and `inverse(name)`,
conjoined at the field whose key is the predicate — REGISTER during
unification (lattice-inert: both properties are global and
non-monotone) and the verdict lands at GENERATION as a located
`relation_cycle`/`relation_inverse_missing` at the offending edge, the
sizing atoms' model; the `relations` verb reports the same findings
from the same declarations (`relationFindings`, shared by both
surfaces). The atom CARRIES the field's value (`held`, the
sizing-constraint shape), self-drives in place, and the rel rewrite
keeps doneness when nothing is pending and installs its leaf
constraint as the flat container's element spread — the three
convergence rules the service catalog forced (see the note's P2
boundary list; the catalog's own schema read
`dependsOn?: rel($.std.Service) & re("^svc_") & acyclic() &
inverse(dependedOnBy)` that day, with plain-list data and patch
positions converting — `use-cases/01-service-catalog/spec.aontu:74`
spells the same declaration `rel($.aontu.System.Service) &
%CatalogAddr & acyclic() & inverse(dependedOnBy)` today, the bundled
vocabulary having been renamed by ADR-028 and the pattern lifted into
an alias). The `relations:` magic key is GONE — ADR-010's
grandfather clause discharged, `relations:` is ordinary user data —
along with `meets()`, `declaredRelations()`, the std `Relation`
schema, and `relation_target_unmet` (the target half is `rel(t)`'s
flow, refusing at evaluation); `inverse_name` is new, hints for the
two verdict codes are new (they render as thrown errors now), and
relation.tsv is re-pinned end to end on the atoms. `refer()` remains
beside `rel()` until P3.

**RELATIONS P0+P1 LANDED 2026-08-29** (sketch/RELATIONS.0.md), in
both ports: D-1 (entity names are flat identifiers,
/[_a-zA-Z][-_a-zA-Z0-9]*/, no slash -- the corpus's 17 slashed names
underscore-joined, `svc/payments` -> `svc_payments`, because a bare
hyphenated name belongs to the minus operator); bare `id()` named by
the enclosing key, late-bound with a one-pass defer so the pass-zero
spread snapshot finds it open and each child resolves at its own key
(the id(key(0)) include gap made primitive); and `rel(t?)`, the
relation constraint sited on the FIELD -- one address, a list, or a
labelled map, every leaf through the refer machinery, the PREDICATE
declared as the key the rel() sits on (the map-valued edge now reports
under `uses`, where the old inference named the inner label), type
flow, and rel_address/rel_unresolved. An unmet rel() is DONE, the
settled-residual property refer() lacks, so type() bodies carrying one
settle and the data side stays plain JSON-shaped strings. Pinned by
test/spec/rel.tsv (42 rows at 2026-09-05; 37 at landing -- the rel-two block also pins the unite
equal-scalar shortcut fix: two settled rels share an absent peg and
were matched as "the same value", order-dependently dropping one
side's type and held), the `id.tsv`/`graph.tsv` bare-id blocks (both gone: `id.tsv` was deleted, and the bare-id rows with it, when ADR-014 retired `id()` on 2026-08-30 — that half of P1 is RETIRED and the `rel()` half stands), and the
D-1 refusal rows; every expectation probed through both engines. The
D-1 migration also rewrote the id_name hint (it taught the slash) and
the refer_* hint examples.
refer(), the `relations:` key and the verb are UNCHANGED until P2/P3;
a self-typed rel($.T) inside T waits on RECURSION.0.md P1 (the prefix
test refuses it today), recorded in the note's phase table.

**ALIASES (P1) LANDED 2026-08-28**, in both ports, and they are the
general form the sized-integer question was a special case of: `%port = …`
declares a file-local name and `%port` uses it, with no path to spell
and no `type()` block to hang it on.

The implementation is smaller than the design note expected, and the
reason is worth recording: **an alias reference IS a path reference.**
`%uint8` is `$.%uint8` — root-absolute, one segment, spelled with the
sigil the declaration is spelled with. Order independence,
alias-of-alias, redeclaration unifying and cycle refusal are then the
reference machinery already in the language rather than a second
resolver beside it, which is also why the MIXED cycle (`%a = $.x` with
`x: %a`) is refused: there is one reference graph, not two. What had to
be built was the LEXEME — `%name` is one token, a binding in key
position and a use in value position — and the ERASURE, which is a
`MapVal.aliasKeys` list filtered in generation, canon **and hcanon**.
That third surface is the one that matters: `aon1-` pins meaning, so a
document written with aliases and its longhand twin must hash to one
string, and `hcanon` is a separate renderer that does not inherit
canon's filter.

One rule is not the reference machinery and had to be decided:
**a declaration sits at the root of the DOCUMENT, not of the file.**
The parse cannot see the difference — an included file's declarations
are at the root of its own text, and only once the loaded map is
*placed* does it become apparent that root is not the document's — so
both ports collect `%name` keys as they walk and refuse on the value,
in `MapVal.unify`. That single rule then decides all three shapes:
`x: {%a = 1}` refused, `a: @"f.aontu"` refused (left writable, the
includer's `%b` is what `f.aontu`'s own `%b` would reach), and `@"f.aontu"`
spliced at the root accepted, because one root map is one document with
no second scope to leak out of. The Go port originally carried a
syntactic twin of this check at the parse as well; it decided the
nested case one column off from TS and left the value-level rule
unexercised, and removing it made the two ports agree byte for byte.

Pinned by `test/spec/alias.tsv` (164 rows, every expectation probed
through both engines), including the hash pair that states the erasure
as an equality rather than an absence. Documented in
`docs/reference-language.md` "Aliases", executed by `docs.test.ts`.
**P2 — file scope, `export` and the `{…} = @"…"` destructure — LANDED
2026-09-18**, in both ports, and it is recorded below the P1 entry it
completes. **X-1 reversed 2026-09-05:** the
declaration operator is `=`, the proposal's own spelling — `%foo = 1`
declares, `=` is lexed as the separator only immediately after an
alias name (so `foo = 1` and `a: x=y` were unchanged at the time), and
the colon form was refused as `alias_colon` rather than read as a key.
**Alias keys now create fields:** `%name: value` expands to
`name: %name = value` in both ports, including nested maps, list
pairs, and exported definitions. The parser and formatter coverage is
in `test/spec/alias.tsv` and `test/spec/fmt.tsv`. The error code stays
reserved.
Both ports, the formatter, the spec, the docs and the three use cases
moved with it; the register's examples above are in the settled form.
**Both of those examples are refused now**, not by the alias rule but
by `bare_punct` (class parse, since 0.58.0): a bare string holds
letters, digits, `-` and `_` and nothing else, so `foo = 1` and
`a: x=y` are `alias-eq-needs-an-alias-name` and `alias-eq-inside-text`
in `test/spec/alias.tsv`, both `errc`. The
alias lexing claim still holds — `=` is the separator only after an
alias name — but the parenthetical that made it concrete no longer
describes either port.

**ALIASES (P2) LANDED 2026-09-18** (sketch/ALIAS-FILE-SCOPE.0.md),
in both ports. A name now belongs to the FILE that declares it, and
crosses only where both files say so.

The route was the one the note proposed and it wanted no resolver of
its own: `site.url` already identifies the writing file for every
value, across include boundaries, so the alias KEY carries the url of
the file that declared the name and a reference carries the url of the
file it was written in. Lexical scope is then the reference machinery
again, as P1's order independence was — a reference in an included file
cannot see its includer's key, an includer cannot see the included
file's, two files declaring one name hold two keys, and a `&:` rule
that travels to another file still resolves, because it was bound to
its own file's key when it was written rather than when it landed. That
last case is what makes the scope lexical rather than positional, and
it is what apidef's model depends on. The scoped key shows nowhere a
reader looks: `aliasName` answers the bare name, so canon, a refusal's
path and a rule's trace address all spell what the source spells.

`export` and the destructure are new SYNTAX in both ports and needed no
new grammar. `export({ %a, %b })` is lexed as a pair — the word is the
key, the `(` the separator and the argument the value, under a key no
source can write — and `{ %a } = @"f.aontu"` is lexed as one head token
with the `=` the alias declaration already carries, so both reach the
map rule as pairs it already knows how to hold. The set is read off the
source rather than parsed as a map, which is why a set may stand in
those two places and nowhere else. `export` is self-erasing, the
destructure is additive (the values land exactly as a plain include
places them, and the names bind beside them), and the two refusals are
`export_arg` (class parse) and `import_not_exported` (class reference),
both with `errcodes.tsv` rows.

One consequence outside the engine: `aontu:profile` publishes `%profile`
and `%comment`, since a document that wants the vocabulary's shapes now
asks for them by name. `profile-shape-hash` is unchanged, which is the
evidence that the destructure places what the include placed.

**Two of `ALIASES.0.md` §6's features went in with it**, neither in the
nine rows. RENAMING, `{ %local: %remote }`, is the only answer to two
files publishing one name — with file scope the collision moves into the
taking file's one scope, and the left-hand name is the only place it can
be settled — so the set grammar grew an item with an optional second
name. `export` did not take the form: publishing renames nothing. And a
destructure MAY SIT UNDER A KEY, placing the subtree where the head
stands while the name still binds at the document root; for that the
other file's own declarations are lifted to the root with its values,
without which a file that uses the name it publishes could not be
mounted at all. A plain value include of such a file stays refused, and
that is the line: the destructure is where a file says it is taking
names, and so where the engine knows to lift them.

Pinned by the nine `test/spec/alias.tsv` rows written failing ahead of
it and the twenty-two the work added, plus six in `fmt.tsv`; documented
in `docs/reference-language.md` under "Publishing a name" and "Taking a
name", executed by `docs.test.ts`.

**Review of the landed destructure found six more ways a name crossed a
boundary it should not have, or failed to cross one it should, and all
six are closed.** A scope tag is the DOCUMENT'S, not the file's, so two
roots parsed from text no longer collide under `vet`. `export` publishes
only names scoped to the exporting file, so a name that merely arrived
through an include cannot be re-exported. The closed check passes over a
peer's alias keys, so a closed document no longer refuses every
destructure of it. The refusal for an unexported name stands in the
document whether or not a later reference reaches it, since the
destructure is what asked. A ROOT MAY BE WRAPPED, so both ports look
through a single-argument `open(...)` or `copy(...)` before reading what
a file publishes — the name such a file publishes still may not be used
inside the wrapper, identically in both ports. And `subsume` compared
alias declarations as though they were fields, so a schema that declared
a name could not subsume data that did not.

**THE SHORTHAND (`ALIASES.0.md` section 6) LANDED 2026-09-19**, in both
ports. `{ %a %b }` in value position stands for `{ a: %a, b: %b }`, key
without the sigil and value with it, and the sigil is what keeps the
sugar unambiguous: `{ a, b }` stays the parse error it has always been.
It is READ OFF THE SOURCE, as a set already is in the two other places
one may stand, and each name lexes as the pair it stands for, so the
grammar needed nothing new. Canon expands it because there is nothing
left to expand: `{ %a %b }`, `{ a: %a, b: %b }` and `{ a: 1, b: 2 }` are
one `aon1-` digest, which is the rule that makes this sugar rather than
a second thing to say. The set separates its names with a comma OR with
space, because the formatter drops commas inside a map and comma-only
output did not parse back. A rename is left out: in value position
`a: %b` already spells one. Pinned by nine `alias.tsv` rows, three of
them the hash trio, and two in `fmt.tsv`; documented in
`docs/reference-language.md` under "The shorthand".

**THE ENGINE'S KEY NAMESPACE IS RESERVED, 2026-09-19**, in both ports.
Go held its marks behind `\u0000aontu_` and TypeScript did not, so the
same document answered differently: `"\u0000aontu_x": 1` generated in
TypeScript and raised `internal` in Go — an engine-bug code, with a hint
telling the reader the fault was not in their input, for a key they had
written. The sibling sentinels were worse than unreserved: `"___merge":
42` crashed the TypeScript engine. Both ports now hold every mark behind
the prefix and refuse a SOURCE key written there as `reserved_key`
(class parse); `___merge` is an ordinary key again in both. A REFUSED
KEY TAKES NO KEY and is not OPTIONAL, since its own name is where a mark
lives and an optional field generates where what it holds is dropped.
Review found four key positions the refusal had not reached — an
optional key, its mark, an optional list element, and a colon chain —
and the first three are closed. The fourth stands: a colon chain whose
key is reserved and whose outer key repeats reports `reserved_key` in
TypeScript and `map` in Go, the cause in one port and a consequence of
it in the other. Both refuse the document. Pinned by eight `edge.tsv`
rows and twinned unit tests for the spellings a TSV cannot carry, since
its unescaper reads `\n` and `\t` and nothing else.

**A FINDING NAMES WHERE A VALUE ENTERED, 2026-09-19** — A-1, the first
of the note's three open questions, answered rather than carried. A
value reached through a name has two places, and a finding named only
the one the source writes, leaving the reader to find the reference by
hand when the reference is as often the line to change. `find()` already
answers a CLONE, so the use travels with the value it resolved and
nothing is shared: the site carries the use in both ports, and each
renderer adds one frame, naming the file the reference was written in
even where that is not the declaration's. A path reference adds no
frame, having no name to blame. Pinned by `alias-finding-names-the-use`
and `alias-finding-marks-the-use`, and by the abridged finding in
`docs/reference-language.md`.

**EXPANSION IS CHARGED BEFORE IT RUNS, 2026-09-19** — T-1, the second.
Expansion terminates, so the question was never termination: a name
that names names expands to the PRODUCT of what they hold, and twenty
shallow declarations reach a million nodes. The expanded size is
counted ahead of evaluation and refused over `trust.budget.alias` as
`alias_budget` (class `budget`, taking that class from six codes to
seven). A first draft charged it at `generate` alone, which the
coverage gate exposed as a defect rather than a gap: neither language
server calls `generate`, so an over-budget document took THIRTY SECONDS
per keystroke in the Go server. Both ports now charge it at their one
evaluation seam — TypeScript at `unify`, Go at `unifyRoot`, which its
twelve entries reach — and Go's diagnostics path proved the point, a
second walk for deprecations being an entry too. Two `budget.tsv` rows
and twinned LSP tests bounding the elapsed time.

**THE REFUSALS WERE AUDITED FOR PARITY, 2026-09-19**, and four
divergences closed. Every `alias.tsv` row was run through both CLIs
and the WHOLE message diffed, rather than the substring the row
asserts: an `errc` row sees a code and an `err` row sees one line, so
the text either side of it had never been compared. Go's
`alias_not_toplevel` hint was the text from before the value-prefix
form landed, so the port that refused a nested declaration did not name
the form that works there; `alias_budget` named `nil` as the value it
charged instead of the document; and the alias-use frame A-1 added
omitted the `<no-file>` fallback every other frame carries, so a
fileless document rendered `--> :2:4`. The fourth was in BOTH ports and
is the one worth recording: the register's claim that the scoped alias
key SHOWS NOWHERE A READER LOOKS was false at one surface. A
recursion residual spelled its target raw, so `%a = %a` reported
`$.%a@#1` in Go and `$.%a@/abs/path/to/the/file.aontu` in TypeScript --
an absolute filesystem path in a refusal. Both now spell the segment
through `aliasPathSegment`, as a finding's path already did. Pinned by
four new rows written from both engines agreeing. **Six remain and are
recorded in [`test/spec/divergent.tsv`](../../test/spec/divergent.tsv)**,
in three entries: the site a refusal points at for a hoisted or placed
value, the path of an alias reference inside a nested uninstantiated
template, and a `bare_punct` path that is not an alias divergence at
all. None is alias machinery -- each is a parser or path question that
wants answering for every value rather than for aliases -- and both
ports agree on every verdict, code and document.

**The pair that carries `export` to the parser waits under a key that
changes with each declaration.** It waited under one fixed key, and a
document that also wrote a field of that name lost it silently: the
parser erased a field it had not put there. The remaining namespace
question is wider than this phase and is recorded as an open one — a
sentinel in the ordinary key namespace is a repo-level matter, not the
destructure's.

**One defect the note named turned out not to be one, and this register
should not imply otherwise.** Its row 7 — `a: >10` lexing as the string `">10"`,
which it called "worse than unsupported, since it produces a
well-formed wrong config" — was unchanged: `port: >=1024` evaluated to
`{"port":">=1024"}` and exited 0, in both ports. Choosing function
syntax removed the *need* to reuse `>` without changing what `>`
did, so the capability landed while the defect that motivated
it went unaddressed — **and on 2026-08-28 that framing was retracted as
wrong.** `>`, `<`, `=` and `!` are not reserved, so a bare value
containing them is ordinary text, exactly as `port: high` is `"high"`;
calling the result a wrong config assumes an intent the document never
states. The grading was inherited from a note written when bounds
existed in no spelling at all, and ADR-008 removes its premise.
[`use-cases/BUGS.md`](../../use-cases/BUGS.md) §45 is retracted and the
refusal it proposed withdrawn; what remains is discoverability, which
the reference and how-to carry.

**Reversed again by `bare_punct`, 0.58.0, and this is where the story
ends.** The refusal §45 proposed did land, on a narrower and better
argument than §45's: not that `>10` is a wrong config, but that a bare
string holds letters, digits, `-` and `_` and every other punctuation
character is syntax or an error, never silently part of a string. So
`port: >=1024` now exits 1 in both ports with `[aontu/bare_punct]`,
and the error's own hint carries `a: >10 -> nil  # Not an operator:
write above(10)`. The 2026-08-28 retraction was right about §45's
reasoning and wrong about the outcome, and a reader who stopped at the
paragraph above would have run the old behaviour expecting it to hold.

**And one this review found while reconciling — now FIXED, 2026-08-28.**
A `&:` element spread occupied an index slot in the TypeScript port's
error paths and not in Go's, so `l: [&: integer, 10, 20, "bad"]`
reported `$.l.3` in TypeScript and `$.l.2` in Go — an ADR-001
divergence, with the canonical port on the wrong side of it. It was the
§41 defect (right site, wrong path) in the container §41's fix did not
reach, and it was broader than first reported: a plain `k:v` pair in
list position stole an index too.

The cause was in neither evaluator. `@tabnas/path`'s `@elem-ao`
increments its element index for **every** `elem` rule, and three of
aontu's four `elem` alternatives contribute no element; the array slot
they occupy was already given back by `restorePairSlot`, the path index
was not. The `elem` rule now rewinds it and re-paths the child — the
twin of the correction the `pair` rule already carried for map spreads.
Pinned by nine rows in `test/spec/spread-list.tsv`, every expectation
probed through both engines; reverting the fix fails exactly four of
them. [`use-cases/BUGS.md`](../../use-cases/BUGS.md) §44.

**Fixing it surfaced two more cross-port divergences, both predating it**
(TypeScript byte-identical to the published 0.53.0 on each): a `k:v`
pair written BEFORE a `&:` spread made TypeScript drop the spread
entirely and generate where Go refused (§46 — silent wrong output on the
canonical side, and order-dependent, which should not be true of a
commutative language), and a conjunct of unequal-length lists pathed its
finding at the list in TypeScript and at the element in Go (§47).
**Both are now FIXED (2026-08-28)**, along with an unreported `MapVal`
instance of §47 found by looking for the twin once the list cause was
understood. §46 is pinned by six more rows in `spread-list.tsv`; §47 and
its map twin by `test/spec/container-path.tsv`.

The structural reason both gates missed it is worth recording against
protocol rule 5, and **it is still open**: the shared suite pins error
codes and message substrings, but almost never the path. Both ports
emitted `no_scalar_unify` here, so every gate agreed while the paths
differed. The §44 rows demonstrate it from the inside — reverting the
fix leaves `spread-list-elem-path-code` passing while the four path rows
fail. The path is the field G7's machine surface hands to agents, and it
is the least-asserted thing in the report.

**The count this paragraph carried was wrong** — "of 7,679 `err` rows,
15 include a `$.` path" — and neither figure reproduces. Measured
directly, at the commit before this one there were **252 `err` rows, 20
of which assert a path**, against 615 `errc` rows asserting a code
alone, in 3,495 shared rows total:

```
grep -hP '\terr\t'  test/spec/*.tsv | wc -l                 # 252
grep -hP '\terr\t'  test/spec/*.tsv | grep -c 'at path \$'  # 20
```

§46, §47 and §48 all lived in that gap. Fixing them takes it to **261
`err` rows, 24 of which assert a path**, plus **three new `vet` rows**
that assert one exactly (see below for why those could not be `err`
rows). The ratio is still the exposure: 27 rows in the whole suite check
where a finding points.

**And the `err` mode has a second blind spot, found writing §47's
rows.** `err` matches its expectation as a SUBSTRING, and a container's
path is a PREFIX of every member path beneath it — `at path $.a` is
contained in `at path $.a.2`. An `err` row asserting a container's own
path therefore passes against the exact answer it forbids, and the rest
of the message is byte-identical between the two, so nothing else in it
discriminates. §47's rows are `vet` rows for that reason: a `vet` row
compares the finding object field by field, where `path` is matched
exactly. **Any future path row whose wrong answer EXTENDS the right one
has to be a `vet` row** — protocol rule 5's counting is necessary but
not sufficient, because a row can assert a path and still be vacuous.

## G2 — the validation verb

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **1** — error taxonomy groundwork | M | **LANDED** | `test/spec/errcodes.tsv` (64 registered codes with class and since-version at this phase's own landing; the registry has grown with every phase since — 148 as of 2026-09-05 — with its set-equality against both engines asserted by both runners); new spec modes `errc` and `errcode`; `class` on `NilVal` (`ts/src/val/NilVal.ts`, `go/val.go`); registry set-equality asserted by both runners (`ts/test/spec.test.ts` `spec-errcodes-registry`, `go/spec_test.go` `TestErrCodesRegistry`). Commit `98fc1bf`. |
| **2** — vet engine API | M | **LANDED** | `ts/src/vet.ts` and its Go twin `go/vet.go`, exported from `ts/src/aontu.ts` and as `aontu.Vet`: anchor selection (`at`, `closed`), data parsed with the full grammar, unify-with-collect, the residue walk, finding construction with roles by provenance, vet-side sorting, `maxErrors`/`truncated`, and the four verdicts. `test/spec/vet.tsv` — 42 rows at landing, executed by BOTH runners; `ts/test/vet.test.ts` (51 cases at 2026-09-05; 36 at landing) and `go/vet_test.go` (45; 35 at landing) hold the per-port API around them. **The PARTIAL that stood here had one cause and phase 4 removed it:** both runners execute every row of every `test/spec/*.tsv` with no skip list, so a `vet` row could not execute until both ports had the verb. The rows were promoted from `test/spec/draft/vet.tsv` with every golden regenerated from the canonical engine and then run against the port. **Departures from the design:** (1) the encoding is FIVE columns — name, mode, schema, data, expect — because vet takes two documents and no separator inside one cell is safe; both runners already tolerated extra columns, so the arm is additive. (2) `message` is excluded from the goldens and asserted per port, because prose is deliberately not in cross-port parity. (3) Options (`at`, `closed`, `partial`, `maxErrors`) have no column: they ride an `opts` key in the expect object. Flagged in the draft as the one unprobed piece of the encoding, it survived the probe unchanged. (4) findings that never reach the tree are collected from the context too — a parent that collapses to a nil takes its subtree with it, so `close({…})` meeting a typo AND a kind conflict left one nil standing and reported the other only on `ctx.err`. The verb's own motivating example was reporting half of what it found. (5) A conflict inside a `&:` template reported the TEMPLATE's path, not the instance's — **discharged**: both ports name the INSTANCE path now, pinned by `test/spec/vet.tsv:100` (`vet-spread-template`), which holds `"path":"$.services.auth.port"` for a `services: &: {port:integer}` schema against `services:{auth:{port:"80"}}` data. The improvement this departure said nobody had taken was taken. (6) The finding object ships `expected`, `actual` and `note` but NOT the design's `alternatives`, `allowed` and `nearest`. Each needs something the engine does not hand over yet — the member canons of a failed disjunction without going through the fold defect, the closed bag's key set at the point of refusal, and an edit-distance suggestion over it — and none of the three changes the report's SHAPE when it lands, which is why the omission is a gap rather than a departure from the contract. **2026-08-27, ADR-007 (use-cases/REVIEW.md finding C):** vet and one-document evaluation used to return OPPOSITE verdicts for identical compositions, which for the verb whose identity is "the gate agents are validated against" is the difference between a guardrail and a decoration. Three causes, all closed. (a) Generation FOLDED an unresolved disjunction's members together with unify, so a missing required enum field -- the commonest schema idiom there is -- arrived as a scalar CONFLICT between the enum's own branches and was filtered out by the incomplete-class pass: `verdict: valid`, zero findings. It is now `disjunct_no_gen`, class incomplete. (b) The step-1 standalone pass, which decides whether the schema stands up before the data is blamed for it, was ALSO serving as the left side of the meet -- so every reference in the schema had already resolved against the schema's own values and been replaced by them. The meet is now built from a FRESH PARSE (except under `--at`, where the anchor is a subtree whose absolute references have no root once lifted; pinned by vet-at-absolute-ref-*). The sharpest consequence is on the WRITE path: `aontu model set` takes vet's verdict (spelled `aontu set` until the verb tiers of ADR-039 gave the bare name to the package fetcher), so it used to accept writes its own `must()` audits refuse and catch them only post-hoc in the assembled view. (c) The residue check GENERATES the anchored meet, and generation honours the output marks, so a `--at` anchor under a `type()` checked nothing; the probe now descends through them (`Ctx.probe` / `AontuContext.probe`). Two adjacent defects went with it: the disjunct dedup compared object IDENTITY, leaving `{"a":2}|{"a":2}` past it, and a narrowed disjunction arrived UNSITED, so a finding naming one pointed at row -1 with no file (finding F, in part). Departure (6) above is partly answered: the member canons of a failed disjunction are now reachable without going through the fold. New rows: vet-enum-missing-is-incomplete (+2 controls), vet-at-marked-anchor-* (3), vet-at-absolute-ref-* (2), vet-closed-list-* (2), vet-junction-site. **2026-08-27, the diagnostics an agent repairs from (use-cases/REVIEW.md finding F).** One invariant and three companions. (a) EVERY SITE NAMES THE FILE WHOSE TEXT IT EXCERPTS: the provenance walk OVERWROTE every value's url with the entry document's name and left the coordinates alone, so a finding cited `entry.aontu:3:7` for text living three files away, at a line the entry may not even have -- *a repair agent that follows the site edits the wrong file* (BUGS.md §25). Only values carrying no name of their own are stamped now (the ones the engine minted rather than read), the urls actually seen are collected so roles stay a SET-MEMBERSHIP question rather than a name comparison, and a site whose file the run holds no text for reports -1:-1 instead of resolving its offset against the wrong document. Go's loader gained the per-document text map that makes the second half possible (`Aontu.IncludeText`, `aonProcessor`/`stampResolved` in go/source.go), which CLOSES divergent.tsv #66 -- the ledger entry is marked so, and its own fixture is now byte-identical from both ports. The resolved absolute path is the right IDENTITY and the wrong NAME, so a site prints the file as the entry's own spelling reaches it (`displayFile`, both ports): `vet contract.aontu` names `types.aontu`, `vet a/b/contract.aontu` names `a/b/types.aontu`, an absolute entry keeps absolute includes -- which is what keeps a SARIF upload repo-relative rather than naming the build machine's home directory. One more site defect went with it, the "junction values at -1:-1" half of the same finding: Go's clone rebuilt a disjunction as a fresh value carrying the url and the source text but not the POSITION, so an enum declared once and named by `$.Role` -- the commonest schema shape there is -- reported its `|:empty` at row -1 where TypeScript reported it at the enum (`clonePathRec` now carries the whole site; row vet-refd-disjunct-site). (b) A finding carries `hint`: the whole shared hint text with its placeholders filled in, for every code that has one -- the `0d` escape that repairs a lossy integer literal reached a terminal reader in the frames and a machine reader nowhere. A parity carve-out like `message`, for the same reason and pinned the same way. (c) `relations` and `trim` answered an unusable document with `verdict: error` and an EMPTY list; both now carry `errors` in this finding shape, present only on that verdict (rows trim-broken-error, trim-unparseable-error, broken-document-is-not-blamed-on-relations). (d) COLOUR IS A DECISION ABOUT THE DESTINATION: `NO_COLOR` in the library, the stderr terminal test in the command, and an unconditional off under `--jsonl`. New per-port cases: a-site-names-the-file-its-text-lives-in, an-included-data-file-is-still-data, a-finding-carries-the-repair-hint, a-code-with-no-hint-text-carries-no-hint, color-is-gated-by-no-color-and-the-caller, with Go twins plus TestColorForDestination and TestRunGatesColor. **2026-08-27, the last two of finding C's five (use-cases/BUGS.md 16 and 17).** "Sizing atoms fold last" turned out to be only half the rule: sorting `length`/`unique`/`must` to the end of their conjunct does not help when the container settles in ONE document and still gains members from another -- the data half of a vet meet, an `@` include, a later `pack`. For the ubiquitous template-plus-bound spelling the atom counted the template's EMPTY container, discharged itself as satisfied and VANISHED, so three entries vetted clean against `length(max(2))`, duplicate labels passed `unique()`, and `length(min(1))` refused the schema it was written for. A verdict is now taken only when MORE MEMBERS CANNOT CHANGE IT -- members accumulate under unification and are never removed -- so an upper bound violated, a lower bound satisfied and a duplicate found are decided at once and everything else RESIDUATES, decided at generation where nothing more can arrive. A `must` over a container residuates with them, which is what makes the cross-field map-argument form (the form cross-field rules need) work across the meet. **Departures, three.** (1) A residuated atom is VISIBLE IN CANON -- the value really does still carry the constraint, and 3 canon rows plus 1 jsonschema row were re-derived to say so. (2) The residue is DONE, not pending: it is a settled container plus a note, and a residue reporting itself unresolved left every enclosing value unresolved with it (a `type()` waiting on its argument for ever). (3) Three surfaces had to learn the shape -- `BagVal.gen` and `emittedMembers` count it as a member, `ConjunctVal.gen` settles it finally, `anchorAt` steps through it to its container -- because a residue IS its container everywhere except in what it still demands. **And the other engine cause the review named:** vet's generation probe kept the `incomplete` class alone, so a conflict raised at generation was dropped and the verdict stayed `valid`. The vet-equals-eval harness caught that the moment the first fix landed, which is what it is for. New rows: vet-sizing-* (4) and vet-must-over-a-container-* (2) in vet.tsv; four use-case gap pins flipped from pinning the defect to pinning the fix. |
| **3** — CLI verb and JSON format | M | **LANDED** | `aontu vet <schema> <data> [more-data...]` in `ts/src/cli.ts` and `go/cmd/aontu/vet.go`: subcommand dispatch (first argument only, so a file argument is never shadowed), `--at`, `--closed`, `--partial`, `--max-errors`, `--format text|json`, and verdict exit classes 0/1/2/3/4. Each data file is vetted separately and the worst verdict wins. 23 cases in `ts/test/cli.test.ts` at 2026-09-05 (16 at landing), 21 in `go/cmd/aontu/vet_test.go` (15 at landing); `docs/reference-api.md` "`aontu vet`" and `docs/how-to/validate-in-ci.md` carry the verb. The two CLIs were diffed on ~90 schema/data pairs and produce BYTE-IDENTICAL reports, text and JSON, exit codes included — everything but the `version` field, whose two series are independent by design, and the host's own wording for an unreadable file. **Departures from the design:** (1) the text renderer does NOT reuse `descErr`. `descErr` renders NilVals with ANSI colour through the TypeScript-only error path, while the report is a plain projection the Go port has to match byte for byte. (2) JSON field order is `exactJSON`'s lexicographic order, not the design's illustrative order, because that is the emitter already held to byte parity with Go — which is why the Go structs declare their fields in sorted order. (3) `--surplus` and `--watch` are not here: the first has no engine support yet and the second is phase 5. |
| **4** — Go port | L | **LANDED** | `go/vet.go` (the engine), `go/walk.go` (one traversal for Check and vet, the twin of `ts/src/walk.ts`, with provenance stamping), `go/cmd/aontu/vet.go` (the verb). No `go/report.go`: the renderers live beside the command, as they do in `ts/src/cli.ts`, and the report types are the engine's exported API. The port is what made `test/spec/vet.tsv` executable. **What the port cost the ENGINE, and why that is the interesting part.** Byte parity was the acceptance test, and it exposed nine pre-existing divergences no shared row had reached — every one fixed rather than recorded: (1) `rowCol` counted BYTES where the canonical port counts UTF-16 code units, so every column after a multi-byte character was late, in messages and in the LSP-adjacent surface alike; (2) an error frame printed the two lines AFTER the mistake and none of the two before, so every message about row 2 or later differed from TypeScript's; (3) a closed bag RETURNED at its first surplus key instead of recording it and unifying the rest, which is exactly the motivating example above — half the report, from the engine rather than from vet; (4) the disjunct fold dropped the path, so a junction that survived one evaluation and met its peer in a later one (what vet does) reported at the root; (5) junctions were sited at their first member where TypeScript sites them nowhere, so an unsited operand claimed row 1 column 1; (6) a preference's synthesised type yardstick was unplaced, pointing at the start of the document; (7) the operand flip compared positions across the two documents, which are offsets into different texts — fixed by giving every value a source identity (`base.surl`, `srcid`), the same thing TypeScript spells as a site url; (8) a constraint residual dropped that identity, so a data value the schema refined was reported as belonging to neither document; (9) generation under COLLECT recorded nothing — not the bag's first non-generable child, not a root residue — where TypeScript records the reason and carries on, which is the whole point of the mode and the half of the report the incomplete verdict is built from. The first two are now pinned by a twin pair over a multi-row, non-ASCII source (`TestFullMessageTwinFramed`, `full-message-twin-framed`); the one-line twin that stood before could not see either. Two more were fixed in the canonical port: `vet` THREW on a failure with no operands (a lossy integer literal in the data crashed the verb), and half of every report carried an empty `message` because the text is materialised only on the throwing path. **Not fixed here, and now understood:** issue #63's frame ordering is the same operand-flip family — Go marks clone-minted values where TypeScript marks values the parser did NOT site, which is a different set. Dropping the clone mark alone would fix #63 with both suites green; doing it properly means marking parse-sited values instead, and that is its own change. **Done properly, and #63 is closed (2026-09-06).** Both ports name the VALUE first, as the direct `a:min(3) a:2` conflict always did, so `test/spec/constraint-cross.tsv` carries `spread-cross-reject-frame`, `-second` and `-direct-frame` as `err` rows asserting the frame text rather than the `errc` row the issue said was all that could be held; the full message is pinned by the twins `ts/test/error.test.ts` `full-message-spread-twin` and `go/hints_test.go` `TestFullMessageSpreadTwin`. |
| **5** — SARIF, Action, watch | S | **LANDED** | SARIF: `ts/src/report-sarif.ts` + `go/report_sarif.go` — LIBRARY API in both ports (`sarifReport`/`aontu.SarifReport`), a minimal 2.1.0 profile (one run, one result per finding, data site primary, schema sites related, the native finding embedded in `properties`), byte-identical across ports over the shared golden `test/spec/files/vet-sarif/` with `message` text and `tool.driver.version` redacted — the same carve-outs `vet.tsv` and the JSON report already make. `--format sarif` in both CLIs. Watch: `--watch` in both CLIs, polling mtime+size (`watchChange`/`watchWait`), one full re-run per change, an unreadable mid-save file reports and keeps watching; the waiter is injectable, which is what makes the loop testable to the ADR-002 floor. **Departure:** the Action ships IN THIS REPOSITORY as the composite `vet-action/` (usable as `aontu-lang/aontu/vet-action@<ref>` (the repository has moved; the old `rjrodger/aontu` path only redirects)), not as the separate `aontu-vet-action` repo the design named — it versions in lock-step with the CLI it runs, and G2's doc now says so. `docs/how-to/validate-in-ci.md` carries the CI recipe and the pre-commit hook. |
| **6** — multi-error collection | L | **LANDED** | The single-error exit is GONE from both pass loops (`ts/src/unify.ts`, `go/unify.go`): the fixpoint continues past an erroring pass, so failures only a later pass can reach are collected in the same run. `test/spec/vet.tsv` `multi-*` rows (42 → 46), executed by both runners: a second-pass conflict now reports as a real two-site conflict where it used to surface as a vague unsited incompleteness; independent conflicts each report; fan-in and cycles collapse to ONE finding. **Two departures from the design.** (1) No nil-localisation surgery was needed: the design scoped this L and sketched "localise `nil` to its subtree" as new engine machinery, but the existing absorption discipline (unite's isNil arms return the existing nil, raising nothing) already IS the localisation — one failure stays one NilVal through every later meet, which the adversarial probe corpus (fan-in refs, spread templates, disjunct trials, nested conjuncts, prefs, `must`) confirmed against both engines before the rows were written. (2) The report dedup key is **(code, sites)**, not the design's (code, path): a reference resolves by CLONING its target, so one failed target can fail once per referrer with a DIFFERENT path each time — the paths are exactly what differ, so keying on them cannot collapse the family; keying on the meet's source positions does, and also fixed a pre-existing double report (a pure cycle reported at two of its three members even under the single-pass loop; `multi-cycle-one-finding` pins the collapse). One behaviour change outside vet: a cycle's members now absorb the one cycle nil instead of surviving as references, so the LSP hover for such a member is gone (the diagnostics still carry the cycle) — `hover-kind-labels` now pins the `reference` label with a budget-stalled chain instead. `truncated` now means only the `--max-errors` cap. |

**What the phase-4 review round changed, and why it is recorded here.**
An automated review of the port's pull request raised six findings; all
six reproduced, and fixing them moved contracts, so the register carries
them rather than the pull request alone. (1) `vet` resolved a relative
`@"file"` load against the process working directory, so a modular
schema vetted from anywhere else came back `error` — and, worse,
silently read a same-named file that happened to sit in the working
directory. The engine still reads no file itself; the CALLER now passes
each document's path (`schemaPath`/`dataPath`), and the two documents
get their own bases because they need not share a directory. (2) A data
document that would not parse was reported as a broken SCHEMA (exit 4),
which the engine already contradicted one character away — a refused
construct reaches the tree as an ordinary nil and is reported as
invalid data. It is now `invalid` with a `parse`-class finding, and
exit 4 means only "the run cannot be set up from the schema side". (3)
`--max-errors` capped each data file separately and the CLI then
concatenated the lists, so the cap scaled with the number of files and
`truncated` could stay false while the report exceeded it; the cap is
now applied to the aggregate. (4) The two CLIs accepted different
spellings of `--max-errors` (`1.0`, `1e2`, `0x10` and ` 3` in
TypeScript; a saturating twenty-digit value in Go); both now take one
to nine decimal digits and nothing else. (5) `--at` read the anchor off
whatever a value's `peg` held, so it walked into a junction's branches
(narrowing the truth to one alternative and failing a conforming
document), into a constraint's own arguments, and into an array's
`length` — that last handing back a JavaScript number as the anchor,
after which EVERY document validated. The anchor is now a structural
path in both ports, and a list index must be canonical decimal, which
is what a reference already required — the same tightening applied to
`RefVal` in Go, where `$.a.01` had resolved while TypeScript refused
it. (6) Both spec runners silently skipped a row with too few columns;
they now fail loudly, naming the file and line, and so does the
registry loader. Two divergences the review's own line of questioning
exposed are NOT fixed here and carry issues instead: the `file` of a
site whose value came from an included schema file (#66), and the
`-0` path segment (#67). #66 has since been closed — 2026-08-27, by the
site-attribution invariant that G2.2's own note records,
the `test/spec/divergent.tsv` entry "CLOSED 2026-08-27 -- a finding's
site names the WRONG FILE" — and #67 was closed on 2026-09-06. The round's
own fixes then left three arms
nothing executed — the aggregate cap of (3), and, in Go, the
per-document base of (1) and the fallback for a value belonging to
neither document — and ADR-002 caught all three. Each is now closed by
a test rather than an exclusion, and the third by a shared row
(`vet-unstamped-operand`): an unknown var meets `top`, which no parser
sited, and BOTH ports leave its site's `file` empty rather than
borrowing a document name, so the emptiness is now contractual.

**A later round closed the report's two blind spots**, both raised by
the 2026-08-21 status report's repair-loop walkthrough
([status-2026-08-21.md](status-2026-08-21.md) §5) and both fixed in
both ports. (1) The `error` verdict carried NO finding: a schema that
did not stand up answered `findings: []` with exit 4, so a caller was
told the truth was unusable and never what or where — while
`aontu <schema>` rendered the same fault in full. Two causes, and the
second is the interesting one: vet threw the collected failure away,
and the provenance walk stopped AT a nil, so even once the failure
travelled, its operands named no file. Both walks now descend into a
nil's `primary`/`secondary` (`ts/src/walk.ts`, `go/walk.go`) — safe
because every nil COLLECTOR prunes at the nil and never reaches the
new arm, and the stamping visitor is the only one that does not prune.
Go was two verdicts short besides: an unparseable schema and a merge
marker in a schema both returned bare, where the canonical port
reported. Four rows pin it (`vet-schema-error`, `-error-nested`,
`-unparseable`, `-merge-conflict`), plus unit tests in both ports; the
overlay verb inherits the finding through vet
(`patch-entry-unparseable`). (2) A parse failure lost its POSITION on
the machine-readable path — `row: -1, col: -1` for a fault the human
renderer drew a caret under. The parser knew all along; the rendered
message held the only copy. Both ports now put it on the site
(`ts/src/lang.ts`, `go/lang.go`), and `go/val.go`'s `AontuError`
carries `Row`/`Col` for the syntax failure as it already did for the
merge marker.

**A sixth verdict flip, and where the row that should have caught it
went wrong.** The rule refusing a quantifier on `^` or `$` — nothing
to repeat, a syntax error under JavaScript's `u` flag and an accepted
assertion under RE2 — shipped covering the two ANCHORS only, on a
comment asserting that `\b` and `\B` "quantify identically in both".
Measured, they do not: `re("\\b{1}x")` was `constraint_pattern` in
TypeScript and an accepted schema in Go. All four assertions now take
the same rule (ADR-003: the refusal is aontu's, in the normaliser,
before either engine compiles). Raised by the automated review on
PR #72.

The row named `re-quantified-boundary-ok` was supposed to pin exactly
this, and it passed the whole time — because its source cell has ONE
backslash, which in a string is the escape for a BACKSPACE, where a
regex needs two to mean a word boundary. So it tested a quantified
backspace under a name that claimed otherwise. It is renamed for what
it tests, the boundary rows it was standing in for are added, and the
trap is now written into `constraint-re.tsv`'s own comment: a row
about an escape must say which layer it is escaping at, because the
mistake is invisible in a green suite.

**And the gates that had never run.** Making the Go CI matrix real
(`runs-on` was hardcoded to ubuntu while the matrix named three
platforms) and adding a coverage job turned two dormant gates on; both
failed on their first real run, and each failure was a defect that had
been sitting behind the gate rather than a flake.

The Go port had never been tested on Windows, and fifteen tests failed
there at once: every one interpolated a native path into aontu SOURCE,
where a backslash is a string ESCAPE, so `C:\Users\RUNNER~1\…\root`
reached the resolver as `C:UsersRUNNER~1…oot` — `\r` arriving as a
literal carriage return. **The canonical port has guarded this since it
was written** (`sp` in `ts/test/trust.test.ts`, with a comment naming
the exact failure) and the twin `go/trust_test.go` never got it. That
is the ADR-001 parity discipline failing in the one place it is not
mechanised: the shared spec pins BEHAVIOUR, and a guard that lives in a
test harness is not behaviour. The Go helper is deliberately an
unconditional replace rather than `filepath.ToSlash`, because ToSlash
is a no-op wherever the separator is already `/` — a fix only
exercisable on the platform nobody can run is a fix shipped blind.

The coverage gate failed for an unrelated reason and a more interesting
one: `go tool cover` moved where an if-body's block begins between
releases, and `covmerge` matched a `//coverage:ignore` against its own
line alone, so forty-two justified exclusions stopped applying on a
toolchain newer than any contributor's. The marker now covers the whole
statement it sits on — what `ignore-block` always did — and
`go/scripts/covmerge/main_test.go` asserts both block spellings, so the
gate cannot pass merely because of which Go is installed.

A third defect fell out of fixing them, caught by neither job:
`uriToPath` mishandled the standards-shaped Windows file uri
(`file:///C:/…` → `/C:/…`), so the LSP's workspace-root confinement
compared real paths against nonsense. **Both ports carried it
identically** and both ports' tests hid it the same way, by building
`'file://' + path` — two slashes, which no editor sends. Fixed in both,
with the tests rewritten to send what a client actually sends.

Pulling on that one found three more divergences in the same eight
lines, each of which decided a confinement: a malformed percent-escape
THREW in TypeScript where Go swallowed it; a well-formed escape naming
a raw byte (`%FF` — a legal Linux filename, and something a JavaScript
string cannot hold) decoded in Go and not in TypeScript, so the two
derived DIFFERENT workspace roots for a uri neovim really sends; and
`file://` alone yielded `''`, which is not nullish and so survived
TypeScript's `??` chain to become a confinement root of `''` resolved
against the process working directory. All nineteen uri shapes now
agree between the ports. Next to them, one more: the Go port decoded
the whole `initialize` params into typed fields, so a single
wrong-typed value (`"rootUri": 42`) failed the unmarshal and left the
session UNCONFINED — failing open, where the canonical port's per-field
`typeof` guards cost it only that field.

**None of these were reachable from the shared spec**, which is the
observation worth keeping: `test/spec/*.tsv` pins what the ENGINE
computes, and every defect in this round lived in a harness, a build
tool, a CLI aggregation or a transport adapter. ADR-001 parity is
mechanised exactly where the spec reaches and nowhere else, and the
places it does not reach are where the two ports drifted.

**And a dead branch the two-port discipline caught.** Removing the
empty-finding return left a guard whose condition the branch above
makes impossible. TypeScript's line coverage called it COVERED — the
`const`, the `if`, the `return` and the closing brace all read the
same hit count in the lcov — and appending to a file from inside the
branch proved the `return` never executed in the whole suite. The Go
gate, which counts coverage BLOCKS, refused the twin as three
uncovered blocks. Both guards are gone. It is the second-order
argument for ADR-001 that no design document makes: the ports are held
to each other for BEHAVIOUR, and the by-product is that each one's
instruments check the other's. Recorded in
[`docs/test-coverage.md`](../../docs/test-coverage.md).

**Phase 1 landed without touching `ts/src/err.ts`**, which its
deliverable list names. Nothing was needed: the `[aontu/<code>]`
message marker predates the review and is pinned by
`error.tsv:errm-marker-headline`.

**An open question the landed code answered.** The doc lists "registry
source of truth" (whether `hints.ts` generates `errcodes.tsv` or the
reverse) as undecided. Neither generator was built:
`test/spec/errcodes.tsv` declares itself the source of truth, both
engines keep hand-maintained `codeClasses` tables, and the runners
assert set equality in both directions. That is the decision, and the
doc records it, struck through in its open-questions list.

## G3 — subsumption as a query; schema evolution

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **0** — rules on paper | M | **LANDED** | `docs/reference-language.md` "Subsumption": the per-former table (all three profiles, with the `*` × `close()` × `&:` × `?` interaction cells), sitting above the constraint algebra's own subsumption table, whose "not yet implemented" note is gone. `test/spec/subsume.tsv` — 97 rows at landing, executed by BOTH runners, covering every probe in the design's Problem section (the v1/v2 `service` break included) and every `undecided` reason. **Departure:** the design named six columns (name, profile, general, specific, verdict, detail); the encoding is instead vet.tsv's exactly — FIVE columns with the report as an expect object, `message` excluded, options (`profile`, `at`) riding the `opts` key — because the two-document shape and its probed carve-outs are the same, and a second five-column precedent beats a third encoding. |
| **1** — the recursion, TypeScript | L | **LANDED** | `ts/src/subsume.ts`: a dedicated structural walk over evaluated trees (design option B) — never mutates, no fixpoint, three-valued verdict plus `error`; findings reuse G2's object with class `compat`; the nine codes (`compat_narrowed`, `compat_required_added`, `compat_default_changed`, `compat_marks_changed`, five `sub_*` undecided reasons) registered in `test/spec/errcodes.tsv` under the new `compat` class. Constraint rules live beside the compare machinery they reuse (`ts/src/val/ConstraintVal.ts` `constraintSubsumesConstraint`, `constraintAdmitsScalar`). Exported from `ts/src/aontu.ts`. **Departures:** (1) no `rankPrefs` helper existed to reuse — effective-default extraction is the walk's own, and the first draft picked the HIGHEST rank where generation picks the LOWEST (`a:**1|*2` generates `2`, `edge.tsv`); the parity corpus caught it before landing and `default-rank-mixed` pins the direction. (2) The constraint table's `must` row says "never"; the query answers `undecided` (`sub_evaluate_only`) — honest indecision, recorded in the reference. (3) No nil rule: an error-free evaluated tree carries no nil, so the walk's no-rule fold answers a hypothetical one `undecided`, pinned by direct tests in both ports rather than rows no source can produce. |
| **2** — Go port | L | **LANDED** | `go/subsume.go`, mirroring the dispatch; `go/constraint.go` `constraintStateSubsumes`/`constraintAdmitsScalarQ`; both runners execute every `subsume.tsv` row with no skip list, expectations parity-probed (byte-identical reports, message text excluded) before any row was written. **What the probe cost the engine** (the G2 phase-4 pattern, two more pre-existing divergences fixed rather than recorded): (1) a preference was sited at its inner value where TypeScript sites it at the `*` itself (`go/lang.go` star-prefix); (2) `hasPathFunc` did not see through a `ConstraintVal` — a pending atom endpoint holding `min($.floor)`, a `must` value, the recursive count — so a path-dependent spread template compared structurally instead of refusing (`go/mapval.go`). |
| **3** — CLI verbs (`subsume`, `breaking`) | M | **LANDED** | `aontu subsume [--profile] [--at] [--format text\|json]` and `aontu breaking --against <file\|git#rev> [--mode backward\|forward\|full] [--allow-undecided]` in `ts/src/cli.ts` and `go/cmd/aontu/subsume.go`: exit classes 0/1/3/4/2 mirroring vet's convention (undecided FAILS by default), `git#rev` by shelling out to `git show <rev>:./<basename>` from the file's own directory, the `$.aontu_policy.compat` declaration read from the new document with `--mode` overriding (reader: `policyCompat` beside the TS verb, exported `aontu.PolicyCompat` in Go — the verb package cannot reach the tree's fields), findings through G2's renderer. `SubsumeOptions` gained `generalPath`/`specificPath` (vet's per-document base precedent) so relative `@"file"` loads resolve from each document's own directory. 11 cases in `ts/test/cli.test.ts`, 12 in `go/cmd/aontu/subsume_test.go`; the two CLIs diffed byte-identical (text and JSON, exit codes included) over a 24-case corpus — the version field and the host's unreadable-file wording excepted, G2 phase 3's same carve-outs. `docs/reference-api.md`, `docs/how-to/gate-schema-changes.md` and `docs/how-to/find-dead-entries.md` carry the verbs. **Departures:** (1) no `--allow-deprecated-removal`: it gates on `deprecate()`, which is phase 4 — the flag lands there rather than parsing as a no-op lie here. (2) No SARIF format: the SARIF profile is vet's report shape (`truncated`, data/schema roles); mapping compat findings is real design work nothing needs yet. (3) A `git#rev` source's relative includes resolve from the working file's directory (the revision has no directory of its own). **2026-08-27, the evolution gate stops failing its own idioms (use-cases/REVIEW.md finding D).** Four changes. (a) REFLEXIVITY IS A LAW of the walk: every value admits itself, residue included, so a constraint inside a spread template no longer makes a contract non-SELF-subsumable -- which had forced `--allow-undecided` on the documented close-per-entry idiom, masking the genuine undecideds the gate exists to surface (BUGS.md §28). Identity is the HASH FORM, on the sub_unresolved branch only — and, since 2026-09-02 (122b0ff, BUGS.md §64, four `reflexive-*` rows), on the `sub_path_dependent_spread` fold and the walk's tail as well; that change was recorded in the CHANGELOG and BUGS.md but not here until 2026-09-05. (b) A PREFERRED BRANCH CONTRIBUTES EXACTLY ITS OWN VALUE: the walk still compared a pref MEMBER by its kind superior, the pre-ADR-004 reading, so a disjunction with a default did not subsume itself (§29); two rows sharpen from undecided to does_not_subsume, because a pref member admitting its own value makes the counterexample CONCRETE. (c) The gen profile's mark rule fired inside DISTRIBUTION TRIALS, comparing a whole marked disjunction against a member extracted out of one -- not corresponding nodes; it is now scoped to the correspondence walk, with hide-added-still-refused as the control. (d) Departure (3) above is retired and `breaking` gains `--at`: a `git#rev` spelling now materialises the old TREE (BUGS.md §26, with the repo-relative path taken from `git rev-parse --show-prefix` so macOS's /private/var and Windows' short names cannot skew it), and `--at` compares a SUBTREE of both versions, because a module's top level carries the version string and policy block that are supposed to change between releases. New rows: self-spread-residue(-closed), self-hide-pref-disjunct, self-policy-idiom, hide-added-still-refused. |
| **4** — `deprecate()` | M | **LANDED** | The twenty-second builtin: `deprecate(x, m)` in both ports (`ts/src/val/DeprecateFuncVal.ts`; the resolve arm in `go/func.go`), unification-transparent — the record (keys msg/use/since, all optional strings; other keys DROPPED) rides the Val (`Val.deprecation`, `base.deprec`) through every meet via a rider at the tail of `unite` (the one place all meets pass), through clones, reference resolution and spread application; canon renders the call back reparseably (`canonDeprecation`, wrapped at the bag renderers — since renamed `canonRiders` by G4.1, which the G4 section records). `test/spec/deprecate.tsv` — 21 rows (this note said 22 at landing; every recorded snapshot holds 21) (canon round-trip and convergence, transparency, refs, spreads, the record vocabulary, arity, three vet rows), parity-probed. Point of use, three surfaces: a vet finding code `deprecated`, class `compat`, severity `warning` — registered in errcodes.tsv, and warnings never move the verdict; the LSP Deprecated tag (2) at Hint severity in both servers; and `breaking --allow-deprecated-removal`, which downgrades findings about values the `--against` version already deprecated (readers: `deprecatedAt` beside the TS verb, exported `aontu.DeprecatedAt`). **Departures:** (1) the design's "alongside the existing mark propagation" landed as a rider in `unite` instead: the boolean-mark sweeps are order-sensitive by construction, and a record lost in one meet shape is a use the tooling never warns about — the rider also makes a deprecated spread template deprecate every key it governs. (2) A first canon draft computed each child's canon twice (guard + render), which is 2^depth on a nested document — the budget suite's 1200-deep fixture caught it. (3) No `since` checking: free text until G6 defines module versions, as designed. |
| **5** — default-validity lint | S | **LANDED** | `pref_not_instance` (class compat, severity `warning`, registered in errcodes.tsv): vet walks the SCHEMA anchor for disjunctions carrying a preference and asks the subsumption recursion's own two questions — the effective default (`effectiveDefault` / `subEffectiveDefault`, exported for the lint) and whether some remaining alternative admits it (`subsumeNode`). Four parity-probed vet rows in `test/spec/subsume.tsv` (the design's own `*wran` example included); the shared `walkBagVals` walker now backs this, the deprecation walk and nothing else. The warning-to-error flip is documented as NOT taken (docs/reference-language.md, "Default validity"): today's engine generates the bad default, and promoting the warning is itself a breaking change, sequenced through the `breaking` gate. **2026-08-26, re-examined under ADR-004 (the preference admission gate):** the lint is now ADVISORY — a preferred branch contributes exactly its own value to the admitted set, so a default can no longer be invalid against its own disjunct; the finding marks a typo-shaped default instead, the message says "any *remaining* alternative", the effective default unwraps every pref layer (the ranked false positive is gone, `pref-lint-ranked-clean`), and the warning-to-error flip is off the table entirely (there is no error to promote to). Decision note: `ts/src/vet.ts`. |
| **6** — trim reporter | M | **LANDED** | `ts/src/trim.ts` (`trimCheck`, exported from `ts/src/aontu.ts`) and `go/trim.go` (`TrimCheck`): report REDUNDANT map entries — entries whose removal leaves the evaluated result unchanged, the spread-implied case included — as paths, with verdicts `clean`/`redundant`/`error`. The CLI verb `aontu trim --check [--format text\|json]` in both ports (`ts/src/cli.ts`, `go/cmd/aontu/trim.go`), exit classes 0/1/4/2; `--check` is REQUIRED — `aontu trim f.aontu` reads as "trim this file", and doing something else silently is worse than refusing. `test/spec/trim.tsv` — 11 rows, parity-probed (the two engines diffed byte-identical over the corpus before any row was written), executed by BOTH runners as the ninth mode. `docs/reference-api.md` carries the verb and the export. **Departures:** (1) the test is EVALUATE-AND-COMPARE — re-parse, delete the entry from the parsed tree, evaluate, compare canons — which *subsumes* the design's "unifies against the spread template to top" test and is honest about everything the fixpoint sees (references, duplicate-key merges), where a structural test would guess; a removal that ERRORS is not redundant (load-bearing). (2) Candidates are map entries at every depth; list ELEMENTS are excluded — removing one shifts every later index, a different document rather than the same one minus a redundancy. A child of a redundant parent is skipped: the parent's removal already covers it. (3) Report-only, and rewriting is DEFERRED to G7 by design: canon discards comments and layout, so an editing trim needs G7's format-preserving patch surface — trim ships as a reporter here and becomes an editor there. |

**Two facts the doc asserts are no longer true.** `super()` is no
longer "degenerate and unpinned" — `ts/src/val/SuperFuncVal.ts` and
`go/func.go` resolve the *argument's* superior, pinned by rows in
`number-model.tsv`, `number-tower.tsv` and `edge.tsv`. That also
settles G3's fifth open question ("re-founding `super()`") in favour of
the kind-lift, though it was the number-tower work that settled it.
The kind-lift was then widened to the full immediate-parent-type rule
(2026-08-29, sketch/SUPER.0.md, owner ruling): `super()` descends
into maps and lists, unwraps preferences, distributes over
disjunctions and reads a constraint's kind or domain — `top` only
where `top` is the immediate parent — pinned by `super.tsv` in both
ports, with recursion residuals held symbolic as the recorded phase
boundary.
And `PrefVal`'s single yardstick — `superpeg`, computed by
`resuper()` — is both the type it reports and the gate an overriding
peer must pass. It briefly carried a second, `familypeg`, added when
the tower made `integer` and `float` disjoint and removed on
2026-08-25 when §6 of the 2026-08-21 status report settled: the family
gate let `*8080 | integer` admit `3.5`, silently widening the
documented default idiom, and the two directions of that one rule
could not be separated. A `defaults`-profile subsumption rule must be
written against `superpeg` alone — and must account for the gate being
a SCALAR gate: a preferred map or list has `top` for a superior, so it
admits any peer at all (`pref-struct-*` in `test/spec/pref.tsv` pins
this; it predated the kind gate and was not changed by it — **and was then changed by ADR-011 on 2026-08-29**: the gate is `super()` now, a map peer merges and another kind refuses, as the next paragraph and `pref-struct-map-default-refuses-string` record). Since
2026-08-26 (ADR-004) two more facts sit beside that: `superpeg` is
computed from the INNERMOST peg, whatever the rank (the rank-uniform
meet), and inside a disjunction the kind gate is no longer the whole
story — the admission gate in `DisjunctVal` requires an override to be
admitted by an alternative or by the preferred value itself, so a
pref member's admitted contribution to a disjunction is exactly its
own value, not its kind.

**And the preference machinery was re-founded on it (2026-08-29,
[ADR-011](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-011--the-star-is-sugar-the-disjunction-is-the-structure), sketch/DEFAULTS.0.md).** `*x` is
sugar for `*x | super(x)`, so the meet distributes over that
disjunction — `(x & peer) | (super(x) & peer)` — instead of testing
whether the peer resolves to exactly the gate. The preferred value
answers first, so a default the peer merely narrows now STANDS
(`*8080 & min(1024)` kept answering the bare constraint before);
`super()` is the gate, so a kind or constraint peg has one at last and
a structural default is gated leafwise (a map peer merges, another
kind refuses); equal-rank defaults that disagree refuse as
`pref_rank_clash`; rank orders the SURVIVING arms, so eliminating one
promotes the next rather than losing the ladder; and a rejected
override refuses as `empty` — the code renamed from `|:empty` by the
same ADR, the registry's one sanctioned rename. `test/spec/defaults.tsv`
(33 rows at 2026-09-05; the 29 this note carried matches no recorded snapshot) pins it in both ports; eighteen rows across seven files moved
and are listed in the design note.

## G4 — identity and typed relations

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **0** — semantics on paper | S | **SUPERSEDED by ADR-014** | The identity section of [`docs/reference-language.md`](../../docs/reference-language.md) is now "Linking: the tree is the namespace" — no second namespace, no merge semantics, no name grammar. What it argues instead is why the tree IS the namespace: a global name made a model non-instantiable twice, and a reference catches the cross-file contradiction the merge was for, at the same site. |
| **1** — `id()` | M | **RETIRED 2026-08-30 (ADR-014)** | `ts/src/val/IdFuncVal.ts`, `go/identity.go` and the `"id"` arm of `go/func.go` are deleted; the `entity` slot leaves both carriers, the rider leaves `unite`, the merge leaves the pass loop, and the canon/canon-hash wrappers leave `utility.ts`/`marks.go`/`hcanon`. `id_name`, `id_conflict` and `id_spread` leave the registry, and with `id_spread` go the three clearing rules and the construction-time spread refusal in both bag constructors. `test/spec/id.tsv` is deleted (84 rows). **Why:** the flat global namespace was not merely collision-prone — a model carrying an `id()` could not be INSTANTIATED TWICE, because two mounts of one file were one entity and the second one's overrides were contradictions; bare `id()` did not save it, naming itself by an enclosing key that is the same key in both instances. ADR-014 has the argument and the accounting. |
| **2** — `refer()` | M | **LANDED** | `ts/src/val/ReferFuncVal.ts` (the `ReferFuncVal` call and the `ReferVal` residual it resolves to) and `go/refer.go`; the address grammar (a TREE PATH since ADR-014) — the address grammar; the registry lookup, the constraint FLOW into the target and every position of its entity, and the last-pass existence decision; the residual added to `unite`'s driver list in both ports, and to the arity tables, both LSP completion lists and both published grammars (where `refer` must be listed BEFORE `re`, the name set being an ordered choice). **Correction:** the TypeScript completion list was in fact missed by both phases and repaired before G8 phase 1 — Go derives its list from the engine's own name set (`BuiltinFuncNames`), so only the hand-written TypeScript one could drift, and it did, for two builtins. Codes `refer_address` and `refer_unresolved` in `errcodes.tsv`. Spec: `test/spec/refer.tsv` (52 rows at landing). Docs: "Entity references" in [`docs/reference-language.md`](../../docs/reference-language.md#checked-links-relatet). **Departures:** see below. |
| **3** — derived structures | S | **LANDED, RESHAPED by ADR-014** | `ts/src/graph.ts` and `go/graph.go`: the EDGE SET (one entry per checked link: the source node, the relation, the resolved address, the position). The ENTITY INDEX is gone with the mark — a node's address is its path, so there is nothing left to index. The source node is now DERIVED from where the link sits (strip the list indices; the first real key above is the relation, its parent the source), and a `rel()`-minted link is cut at its DECLARED predicate wherever that sits, which is what keeps a map-valued relation reporting the relation rather than the inner label. `to` is the RESOLVED path, not the written spelling: a relative address means a different node from each position it is written at. Deterministic by construction, re-derived on a fresh engine and byte-compared (`test/spec/graph.tsv`, 35 rows at 2026-09-05; 23 at landing). |
| **4** — `aontu:system` vocabulary | M | **LANDED** | `Port`, `Component` and `Service` as ordinary schemas (`Relation` too at landing, retired by RELATIONS P2 on 2026-08-29 and pinned by `relation-schema-retired`), BUNDLED with the engine (`ts/src/std.ts`, `go/std.go` — the same bytes, pinned by `vocabulary-canon` and `vocabulary-hash` so the copies cannot drift) and served for `@"std/system"` from a leg ahead of the memory resolver in both ports, under every include capability but `none`. Manifest capability `std`; documented in [`docs/reference-language.md`](../../docs/reference-language.md#the-aontusystem-vocabulary), [`docs/reference-api.md`](../../docs/reference-api.md) and [`docs/trust.md`](../../docs/trust.md) (why a bundled source widens nothing). Spec: `test/spec/aontu-system.tsv` (20 rows at 2026-09-05; 23 at landing, the `Relation` rows gone with the schema), including the design's worked example and its graph. **Departures:** see below. **2026-09-09: RENAMED `std/system` -> `aontu:system` ([ADR-028](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-028--every-language-supplied-schema-is-named-under-aontu)).** Every language-supplied schema is now under the `aontu:` scheme, `std` retiring as a name AND as the root key (`$.std.Port` is `$.system.Port`), and the `.aontu` spellings going with it. The bare-name resolution leg this phase added is DELETED, being unreachable once every bundled name carries the prefix. The vocabulary is now held to the formatter, having joined the set that check iterates, and its canon/hash pins moved with the root key; both re-probed in both ports. `std-system.tsv` is `aontu-system.tsv`, `std-view.tsv` is `aontu-view.tsv`. **2026-09-09: `Semver` added** — a version (semver.org 2.0.0) as an ordered TUPLE of major, minor, patch and pre-release, WITH THE TAIL DEFAULTED so `[1]` is `[1 0 0 ""]` and the arity is fixed at four. A list, not a dotted string and not a map, because a version is compared rather than read and the comparison runs component by component from the left, which `"1.10.0"` sorting below `"1.9.0"` as text and an unordered map both lack. Leading zeroes are IMPOSSIBLE rather than forbidden — the numeric parts are integers, and `01` is not a distinct integer literal. The pre-release check is the ALPHABET only, and the vocabulary says so: the spec's dot-separated-identifier grammar is a quantified group containing a quantifier, a shape `re()` refuses outright (`constraint_pattern`) for backtracking exponentially, so `beta_1` is caught and `alpha..1` is not. Carrying the pre-release as a list of identifiers would check it in full, and is the change to make if that matters more than `[1]` does. Build metadata is NOT carried, the spec saying it MUST be ignored when determining precedence. Ten rows in `aontu-system.tsv`; canon/hash pins re-probed. **2026-09-09: the vocabulary lands under `$.aontu.System` ([ADR-029](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-029--a-bundled-model-lands-under-aontu-not-at-the-document-root)),** with every other bundled model, so including one no longer takes a root key a document wants. The render coverage walk now excludes the whole `aontu` namespace rather than the `code` node alone. **2026-09-09: the landing key is CamelCase ([ADR-031](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-031--a-path-part-that-names-a-type-is-camelcase))** — `$.aontu.System.Port`, and `.View`/`.Code`/`.Profile` with it — so the case of a path part says whether it names a type. The SCHEME name is unchanged (`@"aontu:system"`): a source name is not a path. It binds the bundled models only; a user's own schemas are neither checked nor warned. **2026-09-10: `Semver` becomes a FIVE-element tuple and its string parts are checked BY GRAMMAR ([ADR-033](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-033--a-grammar-is-a-string-and-parsing-is-a-function)).** `[major minor patch pre-release build]`, the tail still defaulted, so `[1]` is `[1 0 0 "" ""]` and a SIXTH element is refused. The two string parts each carry an ABNF grammar applied through the one-argument `parse(g)`, which is this vocabulary standing as the worked test of the grammar pair: the pre-release shape is exactly what `re()` cannot express, so the alphabet-only check above admitted `alpha..1` and `01` and now refuses both, while `beta_1` is refused as it always was. The grammars are MEMBERS, `semverPreRelease` and `semverBuild`, `hide()`n so a schema's grammar does not generate into the document it checks, and lower-case where every other member is CamelCase because the case of a bundled key says whether it names a TYPE. That corrects a rule this row had stated too broadly: a reference between members survives an include when the target carries no `type()` mark, and what `Service` works around is a reference to a MARKED member. The two grammars differ where the spec does -- a wholly numeric pre-release identifier may not carry a leading zero, a build identifier may (`[1 0 0 "" "001"]` stands) -- and build metadata comes LAST because the spec says it MUST be ignored when determining precedence, which is the one position a left-to-right comparison can stop before without leaving a hole. Seventeen rows in `aontu-system.tsv`; canon/hash pins re-probed in both ports. **2026-09-11: the vocabulary MOVED OUT of the ports ([ADR-036](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-036--a-bundled-model-is-a-file-in-aontu-not-a-string-in-each-port)).** `ts/src/std.ts` and `go/std.go` are deleted. Every bundled model is now a FILE under `aontu/`, every `.aontu` there a module (ADR-036's Decision text as corrected on 2026-09-18, not one subfolder per module) — this one is `aontu/system/system.aontu` — inlined at build time by `make aontu` into `ts/src/aontumodel.ts` and, for Go, the mirror `go/aontumodel/` plus the `//go:embed` table `go/aontumodel.go`. The two copies can no longer drift by hand: each port asserts its inlined copy is byte-identical with the tree AND that the tree serves exactly the models the table lists. The manifest capability is `aontu` where this row records `std`. |
| **5** — relation graph checks | L | **LANDED** | `ts/src/relation.ts` and `go/relation.go`: `relationCheck(src)` / `Aontu.RelationCheck(src)` run ACYCLICITY and INVERSE CONSISTENCY over the derived edge set, after unification and never by it. `aontu relations <file>` in both CLIs (`--format json`), exit classes 0/1/4 as `trim` has, text and JSON byte-identical between the ports. Codes `relation_cycle` and `relation_inverse_missing` in `errcodes.tsv`, class `conflict`, report-layer at landing — no NilVal carried either until RELATIONS P2 (2026-08-29), since when the graph atoms register during unification and the verdict lands at generation as a located nil in both ports; the verb reports the same findings. An eighteenth spec mode, `relation`, carries the goldens (`test/spec/relation.tsv`, 25 `relation`-mode rows among 56 at 2026-09-05; 21 at landing). Documented in [`docs/reference-language.md`](../../docs/reference-language.md#declared-relations) and [`docs/reference-api.md`](../../docs/reference-api.md). **Departures:** see below. |
| **6** — target enforcement, the refer fixpoint, and reachability | M | **LANDED 2026-08-27** | The review's finding J (use-cases/REVIEW.md): aontu is "a sound entity-and-edge substrate whose query and constraint layers over that substrate are one more capability review away", and the review named the slice -- "make `relations` enforce `target`, add `unique()`-by-projection, and ship a transitive `reaches(a, b)` check verb". `unique(k)` landed with G8 phase 5; here are the other two, plus the defect that made the first worth nothing. **THE REFER FIXPOINT** (use-cases/BUGS.md 19): `refer(t)` unifies `t` into the target, and uniting a target DRIVES the target's own subtree -- so a pair that links back at each other, the shape EVERY inverse relation has, flowed into each other until the depth budget or the host stack ended it, reporting `unify_cycle` on a meet that is a fixpoint on sight. Two lines were enough. A flow that would re-enter an entity is now skipped (the flow it is nested in is already uniting that entity), and the differs-each-way and cycle-of-three rows in `test/spec/refer.tsv` pin that nothing is lost. **TARGET** was read by nothing, on the reasoning phase 5 recorded -- `refer(t)` already flows the type in at the site -- which is exactly why the declaration was worth nothing: the site has to REPEAT it, and the idiom that avoids repeating it was the one that ate itself. Satisfaction is the meet AND NOT MERELY THE ABSENCE OF A CONFLICT: a target key the far end lacks unifies happily and leaves a hole, so the check asks what `refer(t)` answers at the site (can the far end still generate once the target is met?) and compares it with the far end ALONE, so a node already incomplete for its own reasons is not blamed on the relation pointing at it. New code `relation_target_unmet` (retired by RELATIONS P2 on 2026-08-29, and absent from `test/spec/errcodes.tsv` at 2026-09-29: `rel(t)`'s flow refuses at evaluation instead, and the `target-*` rows in `relation.tsv` pin that flow); the check never wrote, because flowing the type in here would be generation -- the same rule that keeps the verb from writing an author's `inverse`. **REACHABILITY** -- `aontu reaches <from> <to> [--relation <name>]`, a verb, a library call (`reachCheck` / `Aontu.Reach`) and an MCP tool (in the TypeScript server only — Go serves no MCP, per G7.6; this phrase read "in both ports" until 2026-09-05) (`ts/src/reach.ts`, `go/reach.go`). The closure question the edge-at-a-time checks cannot ask, and a verb for the reason acyclicity is one: reachability is global and non-monotone. The PATH is the answer -- a shortest one, and among shortest ones the first in code-point order, so it is the same path in both ports. TRANSITIVE, not reflexive-transitive: an entity reaches itself only through a cycle. **Departures, two.** (1) An endpoint that names no entity is a REFUSAL (`refer_unresolved`, with the known entities listed) rather than an `unreachable`: answering `no` would report a typo as a fact about the model. (2) The check verb's exit codes are the three every check verb here uses (0 held, 1 failed, 4 uncheckable), so an unreachable pair is a FAILED CHECK and not an error. **A CRITICAL DEFECT FOUND ON THE WAY, NOT FIXED THEN, AND CLOSED ON 2026-08-30 BY ADR-014** (use-cases/BUGS.md 42; the `test/spec/divergent.tsv` entry "CLOSED 2026-08-30 by ADR-014 -- Go's DERIVED GRAPH loses most of its edges" — the id-merged two-view model no longer exists, and use case 01's `check.sh` passes 22/22 under the Go CLI, re-run 2026-09-05; the paragraph that follows is the record as it stood): on a two-view id-merged model Go's derived graph has 6 edges where TypeScript's has 40, so `relations` reports NO CYCLE in Go where TypeScript reports a real one. Not new -- the pre-change binary loses the same edges -- and unseen because `use-cases/run-all.sh` drives the TypeScript CLI. It did not minimise: every synthetic reduction agrees in both ports, so the reproduction is use case 01 itself, whose `check.sh` asserts the cycle and therefore FAILS under the Go CLI today rather than passing quietly. Spec: `test/spec/reach.tsv` (19 rows at 2026-09-05; 13 at landing, a new shared mode), ten `target-*` rows in `relation.tsv` at 2026-09-05 (12 claimed at landing; all `gens`/`errc`, pinning `rel(t)`'s flow since P2) and 5 in `refer.tsv`, every expectation obtained by running BOTH engines and diffing. |

**Departures recorded by G4.1.** *(Historical: phase 1 is retired by
ADR-014. Kept because two of these departures were paid for by later
phases and their reasoning still applies — the substitute-before-guard
rule in a two-half walk, and the pass-zero deferral a pre-resolution
snapshot needs — and because a register that erased a retired phase's
findings would erase why the phase looked sound.)*

1. **The merge is COLLECT-then-APPLY — the same walk twice per pass,
   not one walk.**
   The design's "a position carrying an id unifies with the
   representative and updates it" reads as a single walk, and a single
   walk is wrong: it leaves every position it already passed holding
   the pre-merge value, so `a: id(x) & {k:1}` kept `{k:1}` while
   `b: id(x) & {j:2}` became `{j:2,k:1}` and the two sites disagreed
   about what the one entity is. The representative is settled over
   the whole tree before any position is written. One function with a
   `write` flag rather than two: the halves differ in three lines and
   agree in the walk, and a walk written twice is a walk that drifts.
2. **`id(key(0))`, not `id(key())`, is the per-child spread name.**
   The design sketched `&: id(svc- + key())`; there is no string `+`,
   and more importantly `key()` reads one level UP (`func.tsv`,
   `key-one`), so in a template applied at the child position it names
   the BAG and every child collides on that one name. `key(0)` is the
   child's own key. The collision case is a defined result rather than
   a refusal — rule 3 is a syntactic guard on CONSTANTS, and no
   parse-time check can know what a computed name resolves to — and is
   pinned as such (`spread-key-id-collides`).
3. **Rule 3's refusal makes the BAG the error, not only its children.**
   Placing the nil as the template alone would leave an empty bag with
   a bad template silently fine. The bag returns it, narrowed to this
   one code so a nil template from any other cause keeps its existing
   per-key behaviour.
4. **Marks reach every position of an entity.** `a: hide(id(x) & {k:1})`
   hides the entity, not just that declaration of it, because every
   position holds the one merged value. A consequence of the design's
   own "every declared position holds the merged value", surprising
   enough to pin (`merge-hide-covers-every-position`).
5. **Identity is a slot, not a mark, and canon renders it** — as the
   design says — which required `canonDeprecation` to become
   `canonRiders` in both ports, rendering identity inside the
   deprecation wrapper. The order only has to be FIXED (both wrappers
   are reparseable calls); this one matches the canon the G3 rows
   already pinned.
6. **The merge is PROVENANCE-VISIBLE, and aligning that moved the
   canonical implementation twice.** `why $.b.k`, where `b` picked `k`
   up from another declaration of the same entity, has to name the
   site that wrote it. Two long-standing structural differences
   between the ports surfaced the moment a merge brought a peer whose
   children the recorder counts as WRITTEN (a reference's clone's do
   not, which is why nothing had caught them): TypeScript CARRIED a
   peer-only key where Go unites it with TOP, and TypeScript's
   equal-pair fast path in `unite` returned before the recorder at the
   tail of the slow path where Go's recorder wraps the whole
   dispatcher. Both are now conditional on `ctx.prov` — instrumented
   runs take the meet, uninstrumented ones are untouched — and the
   four `why` rows in `id.tsv` pinned the result (the file went with ADR-014; the recorder rules live on under `why.tsv`).

**Departures recorded by G4.2.**

1. **Constraints written alongside a refer are HELD on the residual,
   not parked in a conjunct.** The design does not say where they go,
   and a conjunct is the obvious answer — but a conjunct rebuilt every
   pass grows a level every pass. The residual carries them and applies
   them to the LINK when the address arrives, which is what makes
   `refer() & string & "x"` the string and `refer() & "x" & "y"` a
   conflict; both are pinned.
2. **A value that can never BE a string is refused at once; a kind or
   constraint is not.** The design says only that the field is
   string-valued. A number, boolean, map or list conjoined with a refer
   cannot become an address in any later pass, so that arm refuses
   (`refer_address`) rather than deferring; `string`, `re(...)` and the
   like are perfectly good constraints on an address and are held.
3. **Existence is decided at the LAST pass, not at generation.** The
   design says "an error at generation, mirroring an unresolved
   reference". A generation-time refusal would arrive as the bag's
   generic `*_no_gen`, which names the map rather than the link. A
   pending refer keeps the tree not-done, so the pass loop always
   reaches the final pass; the refusal is made there, as a located nil
   naming the address. A `refer()` that never met an address at all is
   NOT that error: it is an ordinary unresolved constraint, like a bare
   `min(1)`. **2026-09-07: and it now SETTLES like one**, in both
   ports. It was left not-done, which read as "keep offering it the
   chance" but bought nothing — an address-less refer has no address
   to resolve — and cost the SCHEMA idiom outright: a `type()` body
   holding a link never settled, so its mark never transferred, so
   generation could not skip the marked subtree and raised
   `mapval_no_gen` naming the DEFINITION, a path mentioning neither
   the link nor the field. `type({p: integer})`, `type({p: path()})`
   and `type({p: min(1)})` all settled; only a link did not, and
   `rel()` had already been given the settling treatment for exactly
   this reason (see `RelVal`'s constructor, which names refer as the
   one lacking it). So `type({from: refer($.std.Port)})` — the shape
   phase 4 recorded as not expressible — is expressible, and the type
   still flows into the target. Go needed a second line with it: its
   pending branch called `notdone()`, which is a NO-OP on a value
   already DONE, so an address whose target was missing inherited DONE
   through `reshape()` and never reached the deciding pass; it now
   assigns, as TypeScript always has. aontu-lang/aontu#172, pinned by
   seven `schema-*` and `unmet-link-*` rows in `test/spec/refer.tsv`.
4. **The residual has a clone hook but no path-dependence hook.**
   (Corrected by phase 3 — see its departure 3. The clone hook was
   briefly removed as dead and is not: a REFERENCE to a value holding
   a resolved link clones it.) The path-dependence hook is genuinely
   unnecessary: a spread template holds the FUNCTION, so `&: refer(t)`
   is cloned per destination as a `refer(...)` call and each clone
   mints its own residual there. A consequence worth knowing: a
   path-dependent flow TYPE in a spread (`&: refer({k:key()})`)
   resolves its `key()` per clone but the flows all land in the
   entities the addresses name, so two entities can receive the same
   computed type. Both ports agree byte-for-byte; the shape is pinned
   at `spread-path-dependent-template` and no more is claimed for it.
5. **A defect in G4.1's merge, found by G4.2.** The writing half
   substituted the representative AFTER its cycle guard.
   Two positions of one entity hold the SAME object once a pass has
   merged them, so the walk replaced the first and then skipped the
   second as already-seen — invisible until a `refer(t)` flow wrote a
   new representative mid-pass and only one position took it. The
   substitution now happens first and the guard bounds the descent
   only; ~~`flow-reaches-every-position` is the regression row~~ no
   row of that name exists in `test/spec/` at 2026-09-29
   (`test/spec/id.tsv`, which carried the id-merge rows, went with
   [ADR-014](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-014--the-tree-is-the-namespace-there-is-no-identity-mark);
   see the G4.1 row).

**Departures recorded by G4.3.**

1. **A link is STAMPED, not inferred.** The design says the edge set is
   "(source entity, relation key, target address) triples for every
   field whose key matches a declared relation" — but declared
   relations are phase 5's vocabulary, and a resolved `refer` answers
   a plain string that no walk could tell from a literal. The
   resolution stamps the address on the value it answers (`Val.link`,
   `base.link`), so the edge set is exactly the set of checked links
   and nothing has to guess. Phase 5 filters this set by declared
   relation; it does not have to rebuild it.
2. **A clone KEEPS the link, unlike the identity.** An identity says
   what a value IS, so a copy must not be that entity (clearing rules
   1 and 2). A link says what a value POINTS AT, and a copy of a link
   points at the same thing. It is also the only answer the two ports
   can agree on: a clone taken before the refer resolves carries a
   pending residual that resolves — and stamps — on its own.
3. **A defect in G4.2's residual, found by G4.3.** `ReferVal` had been
   left without a clone hook (a phase-2 departure said both ports had
   proved one dead). They had not: a REFERENCE to a value containing a
   resolved link (`s: $.z`) clones the residual, and without the hook
   TypeScript rebuilt it from the spec and lost the address — the
   clone came back a bare `refer()` — while Go fell through to sharing
   ONE residual between the reference and its target, so two positions
   that later constrained it differently would interfere. Both ports
   now clone it as an independent copy carrying its state; the
   phase-2 departure is corrected above.
4. **`from` and `key` are relative to the nearest identified
   ancestor**, which makes the entity/component distinction observable:
   a node without an id is a component of the entity above it, and a
   link inside a list is an edge under its relation rather than under
   its index. A link outside every entity has an empty `from`; a link
   that IS an entity has an empty `key`. Both are pinned.

**Departures recorded by G4.4.**

1. **No `Connection`.** The design's sketch has
   `Connection: type({from: refer($.std.Port), …})`, and it is not
   expressible today: `type(x)` resolves only once `x` is done, and a
   `refer()` with no address is deliberately NOT done — it exists to
   check an address and the pass loop must keep offering it the
   chance. Making it done as a constraint (like `string` or `min(1)`)
   does make the schema resolve, and was tried: it then lets the whole
   tree go done before an ADDRESSED refer has settled, so the pass loop
   exits and the link fails at generation with the bag's generic code
   instead of `refer_unresolved` — in Go but not TypeScript. A
   `Connection` needs the pass loop to know the difference between
   "this constraint is complete" and "this value is settled"; that is
   real engine work and it is not in this phase.
2. **`Service` is written out, not `$.std.Component & {kind:
   service}`.** A reference from one member of an INCLUDED file to
   another does not survive the include in TypeScript: the referring
   member comes back marked and silently stops generating. Inline, the
   same text works in both ports. Each schema therefore states itself,
   and `service-is-a-component-shape` pins that the two still meet.
   The underlying include/marks interaction is pre-existing and not
   G4's.
3. **`std` generates as an empty map.** The sketch wraps the block in
   `hide()`. Under `hide`, a func whose arguments are references
   FREEZES unresolved (the documented marked-func freeze), so every
   schema mentioning `$.std.Port` stops resolving. The members carry
   their own `type()` marks and so generate nothing; only the empty
   container remains.
4. **`target` is optional and a preferred member does not close a
   disjunction.** `target: top` as a required field can never generate
   — `top` is not concrete — so it is `target?: top`. And
   `direction: *in | out | inout` supplies a default while still
   admitting any string: closing the set costs the default. Both are
   the language rather than the vocabulary, both are pinned, and the
   reference documentation says so where an author will meet them.
5. **A defect in G4.2's flow, found here.** `refer(t)` unified `t` into
   its target WITH its marks, so `refer($.std.Service)` made the target
   a type() — and the target silently stopped generating. The flow is
   now cleared of type/hide marks, on a COPY (a `t` is shared by every
   position that refers to the same thing) and only when there are
   marks to clear, because cloning an unmarked type moved the site an
   error names.

**Departures recorded by G4.5.**

1. **A verb of its own, not a leg of `vet`.** The design says "the vet
   pass, delivered with G2's verb". `vet` answers "does this DOCUMENT
   satisfy that SCHEMA" and takes two documents; these are facts about
   ONE finished model, with no schema on the other side of the
   question. `aontu relations` is the shape `trim` already
   established for exactly that kind of check.
2. **Relations were read from the `relations` key of the document
   root.** The design shows them there and never says how the pass
   finds them, so that became the rule, as the VOCABULARY's convention
   rather than the engine's. **Discharged by RELATIONS P2
   (2026-08-29).** The magic key is gone: `relations:` is ordinary
   user data, `declaredRelations()` and `meets()` are defined nowhere
   in either port, and the atoms register during unification at the
   field whose key is the predicate. `test/spec/relation.tsv:93`
   (`relations-key-is-user-space`) and `:94`
   (`relations-key-generates-as-data`) pin it from both sides.
3. **`target` is not checked here.** The design lists it beside
   `inverse` and `acyclic`, but a relation's target constraint is what
   `refer(t)` already flows into the addressed entity — checked by
   unification, at the site, with a located error. Re-checking it after
   the fact would answer the same question later and worse.
4. **An edge into a node INSIDE an entity is an edge to that entity.**
   `dependsOn: [&: refer(), "b.ports.p"]` is a dependency on `b`: a
   relation holds between entities, and the path inside one says which
   part of it the link reaches. Pinned, because it decides whether a
   cycle through ports is a cycle.
5. **One cycle per relation, not all of them.** A report that listed
   every cycle would list the same edges many times over; the walk
   visits its roots and successors in sorted order and stops at the
   first, so the cycle a report names is the same one in both ports and
   the next one appears when that one is fixed.

**The funcMap note, now answered.** The doc said the two new builtins
"join `funcMap`"; G1's atoms did not, routing through
`constraintAtoms` instead. `id()` takes the funcMap road — it is an
ordinary function that resolves to a value, not a residual constraint
— and, as the note required, added its entry to the arity tables in
both ports. The builtin roster was twenty-four then (48 at 2026-09-05, per `test/spec/signature.tsv`; `id()` itself is gone under ADR-014) (`refer` took the same road in phase 2).

## G5 — a specified trust contract

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **1** — write the contract | S | **LANDED** | [`docs/trust.md`](../../docs/trust.md), four clauses (hermeticity, termination, determinism, sandboxing) with profiles and budget names; `docs/reference-api.md` single-use-tree rule; `AGENTS.md` points at it. Commit `98fc1bf`. |
| **2** — budget and cycle taxonomy | M | **LANDED** | `test/spec/budget.tsv` (25 rows at 2026-09-05; 24 at landing, `path-cycle-self-canon` added 2026-08-29) pinning `path_cycle`, `no_path`, `budget_passes`, `unify_cycle` as distinct; the `maxcc` false positive fixed by the per-pass memo with a 1200-sibling fixture as guard. Commits `98fc1bf`, `90f3146`. |
| **3** — trust profile and confinement, TypeScript | L | **LANDED** | `trust` on `AontuOptions` (`ts/src/type.ts`): include capability `'none' \| {mem} \| {root} \| 'system'` plus `budget.{passes,depth}`. `makeModelResolver` (`ts/src/lang.ts`) enforces it — `none` denies outright, `mem` is the whole world (a miss is not-found, denial is reserved for a refused MECHANISM), `root` is realpath-then-prefix-check on the RESOLVED file so a symlink escape is denied, `system` keeps today's chain; a denial is RAISED (never injected as a value, or a bare-member include would vanish in the merge) and lands as the parse-stage `include_denied` nil (`errcodes.tsv`, class parse). Budgets ride `ctx.budget` (`ts/src/ctx.ts`), read by the pass loop and depth guards (`ts/src/unify.ts`); fixing `passes: 1` exposed and fixed a real defect — the still-refining snapshot was taken after pass `maxcc-2`, which never exists when the budget is 1, so exhaustion was SILENT; it is now taken at the final pass's entry, in both ports. CLI: `--trust <system\|none\|root[:dir]>`, `--include-root`, and the phase-6 warning window. LSP: workspace-root confinement from the `initialize` params, `initializationOptions.aontu.trust.include` override, an unrecognised explicit value confining to NOTHING. Spec: `test/spec/include-trust.tsv` (4 rows, both runners, fixtures-root profile — the var.tsv runner-convention precedent) and `file.tsv` re-scoped under the same profile, making the shared suite itself hermetic. **Departures:** (1) `budget.revisits` is NOT profile surface — the Go dispatcher has no revisit counter, and a knob one port cannot honour breaks ADR-001 by construction; the TS revisit bound stays an internal constant. (2) The LSP falls back to UNCONFINED when there is no workspace root and no explicit option (single-file sessions rely on it); the design's per-surface table implied always-confined. (3) `deny-pkg` from the design's sketch rows is unpinnable as a shared row (a package hit depends on the installed environment); package denial under `root` shows as not-found after the file leg misses, and the pkg-leg skip is pinned per port. **2026-08-26, the surface sweep (use-cases/REVIEW.md finding G):** the capability reached the bare command and the library, and stopped there. Every CLI VERB parsed its own argument tail and ran the unconfined system resolver with no flag at all — the surface an agent scripts; the REPL accepted `--trust` and dropped it, so the harness-driven `--jsonl` mode evaluated unconfined however it was invoked; and the LSP confined the diagnostics it published while leaving HOVER on the system resolver, so a workspace-confined session resolved an escaping include the moment a cursor rested on it. All three are closed in both ports: `takeTrust`/`verbTrust`/`entryRootOf` strip the flags ahead of each verb's own parse and turn them into the engine's capability (a bare `root` meaning the primary document's directory), `replState.trust` carries a session capability through `:load`, `:get`, `:why` and bare snippets, and hover plus hover-provenance run under the server's capability (`HoverTrust` in Go, the `trust` argument to `computeHover` in TypeScript). Two parity holes surfaced with it and were closed: Go's `PatchOptions.Trust` was declared but never reached the `Vet` call underneath `set`, and `breaking` read its own `$.aontu_policy.compat` declaration through an unconfined evaluation in BOTH ports — confining the comparison but not the question. Pinned by `every-verb-honours-the-capability` (each verb asserted twice: the escape resolves under the default and is denied under `--trust none`), `verbs-take-include-root`, `repl-honours-the-capability` and `workspace-root-confines-hover`, with Go twins. **2026-09-17, the coverage the name claimed:** ten verbs at landing and thirteen at 2026-09-05, against a CLI of twenty-eight, so "every verb" was a hand-written list. The three trust cases now DERIVE their scope from the CLI's own `KNOWN_VERBS` and assert a partition of it — a verb refuses the flags (`help`, `explain`, `init`, `lsp`, `mcp`), or has nothing for them to confine, or is exercised — so a verb added without a case fails rather than being missed. `trace`, `render`, `allow`, `fmt` and `template` joined, `fmt` and `template` through the `--profile` document they evaluate; and `sync` and `pkg` through a VENDORED dependency, because an include in `pkg.aontu` is not resolved at all and what these verbs confine is a module's own document. Five stay out with their reason recorded in the test: `why` and `remove` evaluate no document, and `add`, `get` and `publish` refuse before a module is read, so confining one needs the served registry `pkgnet.test.ts` builds. `every-verb-refuses-a-bad-spelling` needs no list at all and now sweeps the whole set, since the flags are stripped before a verb parses its tail. |
| **4** — Go port of profile and budgets | L | **LANDED** | The trust profile in Go: `Aontu.Trust` (`TrustOptions{IncludeNone, IncludeMem, IncludeRoot, Budget}`, `go/aontu.go`); enforcement in `go/source.go` (capability + realpath containment + `deniedKind` processor, the twin of the not-found flow) with the capability riding the parse meta bag (`trustSink`, the `notFoundSink` pattern) because the parser is CACHED per base; `parseWithTrust` (`go/lang.go`) returns the denial as `include_denied` BEFORE the not-found check; budgets on `Ctx` (zero = the spec constants, so a bare `&Ctx{}` behaves exactly as before). CLI flags and warning window in `go/cmd/aontu/main.go`; LSP workspace confinement in `go/lsp` (`trustFromInitialize`, `DiagnosticsTrust`). One canonical-side alignment landed with it: `CheckVars` reports a parse failure under its SPECIFIC code (`syntax`, `include_denied`) instead of a generic `parse`, matching the first-code contract errc rows pin. `include-trust.tsv` runs in `go/spec_test.go` under the same fixtures-root profile; per-port twins in `go/trust_test.go`, `go/cmd/aontu/trust_test.go`, `go/lsp/lsp_test.go`. **2026-08-26, the surface sweep (use-cases/REVIEW.md finding G):** the capability reached the bare command and the library, and stopped there. Every CLI VERB parsed its own argument tail and ran the unconfined system resolver with no flag at all — the surface an agent scripts; the REPL accepted `--trust` and dropped it, so the harness-driven `--jsonl` mode evaluated unconfined however it was invoked; and the LSP confined the diagnostics it published while leaving HOVER on the system resolver, so a workspace-confined session resolved an escaping include the moment a cursor rested on it. All three are closed in both ports: `takeTrust`/`verbTrust`/`entryRootOf` strip the flags ahead of each verb's own parse and turn them into the engine's capability (a bare `root` meaning the primary document's directory), `replState.trust` carries a session capability through `:load`, `:get`, `:why` and bare snippets, and hover plus hover-provenance run under the server's capability (`HoverTrust` in Go, the `trust` argument to `computeHover` in TypeScript). Two parity holes surfaced with it and were closed: Go's `PatchOptions.Trust` was declared but never reached the `Vet` call underneath `set`, and `breaking` read its own `$.aontu_policy.compat` declaration through an unconfined evaluation in BOTH ports — confining the comparison but not the question. Pinned by `every-verb-honours-the-capability` (each verb asserted twice: the escape resolves under the default and is denied under `--trust none`), `verbs-take-include-root`, `repl-honours-the-capability` and `workspace-root-confines-hover`, with Go twins. **2026-09-17, the coverage the name claimed:** ten verbs at landing and thirteen at 2026-09-05, against a CLI of twenty-eight, so "every verb" was a hand-written list. The three trust cases now DERIVE their scope from the CLI's own `KNOWN_VERBS` and assert a partition of it — a verb refuses the flags (`help`, `explain`, `init`, `lsp`, `mcp`), or has nothing for them to confine, or is exercised — so a verb added without a case fails rather than being missed. `trace`, `render`, `allow`, `fmt` and `template` joined, `fmt` and `template` through the `--profile` document they evaluate; and `sync` and `pkg` through a VENDORED dependency, because an include in `pkg.aontu` is not resolved at all and what these verbs confine is a module's own document. Five stay out with their reason recorded in the test: `why` and `remove` evaluate no document, and `add`, `get` and `publish` refuse before a module is read, so confining one needs the served registry `pkgnet.test.ts` builds. `every-verb-refuses-a-bad-spelling` needs no list at all and now sweeps the whole set, since the flags are stripped before a verb parses its tail. |
| **5** — determinism byte-pinning | M | **LANDED** | `gens` documented in `docs/shared-spec.md`; the byte-exact rows live beside the behaviour they pin; repeatability enforced as a *runner property* — both runners re-run every `gens` row on a fresh engine. The **`deps` manifest** completed the phase: the resolved include closure as sorted, deduplicated `{path, capability}` entries — `result.deps` in TypeScript (`manifestOf`, `ts/src/aontu.ts`), `Aontu.IncludeDeps` in Go — hermeticity clause 1's "file set" made observable, deterministic by construction (no timestamps; the plugin's raw `wen`-stamped DependencyMap stays internal). Documented in `docs/reference-api.md` and `docs/trust.md`; pinned per port (`ts/test/trust.test.ts`, `go/trust_test.go`). |
| **6** — default flip | S | **PARTIAL** | The **warning window** is shipped, in both CLIs: under the default `'system'` posture, every resolution escaping the entry root (or resolving through a package) prints one stderr line naming `--trust system` / `--include-root` — once per resolution, pinned per port. `docs/trust.md` states the schedule. **What remains is the flip itself** — CLI entry-root confinement by default and the library's explicit-capability requirement — which the design stages at the NEXT MAJOR VERSION with a migration note; that is a release decision for the repository owner, not more code: the machinery, flags and denial semantics it needs are all landed. |

**Two departures the doc already records**: no `gens.tsv` bucket (rows
live beside their behaviour), and repeatability as a runner property
rather than dedicated rows. **One it does not**: a third budget,
`depth` (`MAXDEPTH`/`maxUniteDepth` = 1000, not the sketched 512),
landed in commit `90f3146` as a shared spec-visible constant.

**Phase 5 spent time graded PARTIAL after commit `87f4d37`
self-certified it landed** — the `deps` manifest was one of five
named deliverables, `go/lang.go` had never been touched for it, and
no test covered it. The grade above flipped to LANDED only when the
Go manifest and its tests existed. The lesson stands: under ADR-001,
a deliverable absent from one port's source cannot count.

**One designed guard was not built, and this register records the
gap deliberately rather than letting it pass as landed:** the
`reused_tree` debug-mode consumed-tree guard named by the G5 doc's
"Determinism, pinned" section exists in neither port and has no
`errcodes.tsv` row. Single-use trees remain a documented caveat
(docs/reference-api.md), enforced by nothing; the G5 doc now says so
in place.

## G6 — a distribution layer

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **0** — the hash form (`hcanon`) | S/M | **LANDED** | `ts/src/hcanon.ts` (`hcanon`, exported from `ts/src/aontu.ts`) and `go/hcanon.go` (`aontu.Hcanon`): exactly the unify-level canon with the two additions that close its semantic gaps — a closed map or list wrapped as `close({…})` / `close([…])`, and the type/hide marks rendered as `type(x)` / `hide(x)`. Both reuse parseable syntax, so the hash form is valid aontu source, and every row asserts the property the hash rests on: `hcanon(unify(parse(hcanon(v)))) == hcanon(v)`, in both runners. `test/spec/hcanon.tsv` — 40 `hcanon` rows in the new mode (closedness at depth and under marks, spreads, optional keys, prefs, refs, escape-heavy strings, extreme and exact magnitudes, code-point key order, the deprecation vocabulary), beside 7 `canon` rows over the same sources so the "user-facing canon is UNCHANGED" claim is a pin rather than a promise. `docs/shared-spec.md` carries the new modes (and the `subsume`/`trim` modes it had not caught up with). **Departures:** (1) the marks PROPAGATE to every descendant at unification, so a wrapper is emitted only where a mark STARTS — the walk carries inherited marks down and a child whose mark its parent already carries renders bare; rendering every marked leaf would be correct but never minimal, and not what the source said. (2) The design's "`ts/src/val/Val.ts` (default `hcanon` delegating to `canon`)" landed as a standalone WALK instead of a per-Val method: the rendering has to carry inherited-mark state down the tree, which a no-argument getter on each Val cannot do without adding that state to every Val in the engine. Everything the walk does not need to descend — scalars, kinds, funcs, refs, constraints — still delegates to its own `canon`, which is where the cross-port parity already lives. (3) The junction parenthesisation rule is kept exactly, but post-unification junctions are flattened by `norm`, so no SOURCE reaches its wrapping arm; it is pinned by direct tests over constructed Vals in both ports, because a hash form that could render `(1\|2)&3` as the differently-parsing `1\|2&3` would be a pin that silently agrees with a document it should not. |
| **1** — the hash itself (`canonHash`) | S | **LANDED** | `canonHash` / `aontu.CanonHash`: `"aon1-" + base64url(SHA-256(UTF-8(hcanon(unify(v)))))`, unpadded (RFC 4648 §5), the scheme id there so a semantically stronger normal form is later an upgrade rather than a breakage. CLI verb `aontu hash [--form] [--format text\|json] <file>` in both ports (`ts/src/cli.ts`, `go/cmd/aontu/hash.go`), the document evaluated STANDALONE at its own root — which is what makes the pin transitive — with exit classes 0 hashed, 2 usage, 4 the document does not stand up on its own (a hash of a wreck would agree with every other wreck). 11 `hash` rows pinning full `aon1-…` strings, executed by BOTH runners; 3 cases in `ts/test/cli.test.ts` and 3 in `go/cmd/aontu/hash_test.go` holding each port's argument handling and the invariances (reformat, recomment, reorder keys → same pin; close a map → different pin); the two CLIs diffed byte-identical over a 10-case corpus (text, `--form` and JSON, exit codes included) — the version field and the host's unreadable-file wording excepted, G2 phase 3's same carve-outs. `docs/reference-api.md` carries the verb, the hash form's definition and the two exports. **Departure:** `--form` is not in the design. It prints the hashed TEXT instead of the digest, which is the first thing anyone needs the moment a pin moves and the only way to see what the engine actually hashed; without it a flapping pin is undiagnosable from the command line. |
| **2** — module identity and local resolution | M | **LANDED** | `ts/src/mod.ts` and `go/mod.go` (new): module-path routing (domain-shaped first segment, `@<major>` suffix, optional `#aon1-…` fragment), the project root found by walking up to a `mod.aon`, `aontu_meta/vendor/` then the content-addressed user cache, `aontu_meta/mod-lock.aon` read as the JSON its canonical form IS, the `mod.main` entry read by EVALUATING the module file, and local integrity verification by recomputing the module's standalone canon-hash. The leg sits where the design put it — memory → MODULE → filesystem → package (`ts/src/lang.ts`, `go/source.go`) — with memory still first, so a sandbox and the spec suite can stub a module path without touching disk. Codes `module_path`, `module_missing`, `module_integrity` and `module_depth` in `errcodes.tsv`. Spec: `test/spec/mod.tsv` (32 rows) over real fixture trees under `test/spec/files/mod*/`, run under the FIXTURES trust root exactly as `file.tsv`'s are; per-port cache, host-filesystem and depth behaviour in `ts/test/mod.test.ts` and `go/mod_test.go`. Docs: "Modules" in [`docs/reference-language.md`](../../docs/reference-language.md#modules). **Departures:** two, recorded below.  **2026-08-27, the store belongs to the project, not to the file that names it (use-cases/REVIEW.md finding H, BUGS.md §31a).** Resolution walked up to the NEAREST `mod.aon` and stopped. A vendored module carries its own `mod.aon` — it is a project inside a project — so an import made from inside `aontu_meta/vendor/…/service@1/` looked for a store under `service@1/`, found none, and refused `module not fetched` while the module it wanted sat FLAT beside it, which is the only layout `mod vendor` writes. The tooling produced a tree the resolver could not read, and the workaround (a second `aontu_meta/vendor/` nested inside the dependency) could never have travelled anyway, because `manifest` excludes `aontu_meta/vendor/` from the published layer. `projectRoots` (`ts/src/mod.ts`, `go/mod.go`) now collects EVERY enclosing root and `resolveModule` tries each one's store and lockfile in turn, nearest first — so a module that ships its own vendor tree still wins for its own tree, and one that does not falls through to the consumer that vendored it. One-module-deep sharing became a dependency GRAPH. `mod-nested-has-its-own-root` records the nested root as resolving; twin tests `TestModTransitiveVendorResolves` and its TypeScript pair; use case 11's transitive probe asserts the closure evaluating and its pin agreeing with `aontu hash`, where it used to assert the two disagreeing. **2026-08-30, shape is not validity: a module path escaped its store, and `mod vendor` wrote outside the project.** `MODULE_RE`'s element class admits `..`, and `pathJoin`/`filepath.Join` CLEAN a `..` element rather than refusing it — so `moduleDir('/store/aon_vendor', 'corp.example/../../etc/passwd@1')` answered `/store/etc/passwd@1`, two levels above the store. Read-side this was contained under a `root` capability and merely wrong elsewhere; WRITE-side it was not contained at all, and `aontu mod vendor` on a lockfile carrying such a key copied a module tree outside the project entirely, printing `verdict: ok` and exiting 0 — in BOTH ports, byte-identically, in released `aontu@0.53.0` and `go/v0.1.11`. New `validateModulePath` (`ts/src/mod.ts`, `go/mod.go`) states Go's module-path rules — no empty element, none beginning or ending with `.` (which is what forbids `..`), no reserved device name, bounded length and element count — and `resolveModule` refuses under a new code `module_path` BEFORE building a path from the ref. The routing predicate is deliberately unchanged: what it rejects falls through to the file leg, so tightening it would silently re-route documents that resolve today. `usableRef` (`ts/src/mod-tool.ts`, `go/modtool.go`) applies the same gate to lockfile and `dep` keys, because `tidy`, `verify` and `vendor` read a lockfile straight off disk — one that may predate the gate — and an unusable key lands in the `missing` bucket a non-module key already used, so no report shape moved. NO write-site containment check was added: after the gate a store path cannot escape (no element is `.` or `..`; the element class admits no `/`, `\\` or leading slash), so a second lexical check would be unreachable code, which [ADR-002](../../ADR.md) asks to be deleted rather than excluded — the invariant is pinned by a test that drives the escape through the verb instead (`vendor-refuses-an-escaping-path`, `TestModVendorRefusesAnEscapingPath`). **And uppercase is now escaped on disk** (`!`+lowercase, Go's proxy rule): `corp.example/Widgets` and `corp.example/widgets` were two lockfile identities and ONE directory on macOS and Windows, so the second written served both. **One parity hole surfaced with it**: TypeScript's parse layer recognised module refusals from a longhand list of three codes (`ts/src/lang.ts`), so the fourth arrived as `unexpected error` while Go — whose `recordModErr` takes any code — printed it correctly; the list is now `MODULE_REFUSAL_CODES`, exported from `ts/src/mod.ts` beside the refusals it names. Eleven new `mod.tsv` rows (traversal, dot elements, reserved names, both bounds, the valid-path guard, and a fixture at an escaped directory proving the case rule), the empty-element arm pinned per port under ADR-002 rule 2b as no routed path can carry one, and the two CLIs re-diffed byte-for-byte over five worlds × `vendor`/`tidy`/`verify` × text/JSON plus the resulting file tree — identical, the version series excepted. **Marked 2026-09-13, [ADR-022](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-022--compatibility-is-computed-so-the-major-leaves-the-name):** the `@<major>` suffix this row records as landed behaviour is what part 1 of that entry retires — a package path will carry no major. The row is not regraded, because it states what both ports do today; what it stops being is a statement of where the design is going. **2026-09-16, [ADR-039](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-039--the-package-system-has-one-vocabulary-one-set-of-files-and-three-pins):** the package file is `pkg.aontu`, the lockfile `aontu_meta/pkg-lock.aontu`, and a package path carries no `@<major>` (ADR-022 part 1, now built): `@"corp.example/x"` routes by its domain-shaped first segment, `@"alias:legacy"` by lookup in the project's declared aliases, `./`, `../` and `/` prefixes to files, and a bare name with a known extension refuses with the new `module_local`; a package whose file declares `moved` refuses every import with `module_moved` and the destination. The user cache is `aontu/pkg` with `download/`, `store/<canon>/<pkg>/` (keyed by canon-hash AND package path, which closes the cache-identity hole G10 named) and `seen/`; a store tree keeps its own closure lock so a package with dependencies verifies from the cache alone, and a vendored copy drops it so the consumer's lock governs. Both ports, `test/spec/mod.tsv` re-pinned; the old layout is named once by the `pkg` verbs and read by nothing. |
| **3** — module tooling (`tidy`, `vendor`) | L | **LANDED** | `ts/src/mod-tool.ts` and `go/modtool.go` (new): the dependency closure walked breadth-first from the project's own `mod.aon`, resolved by **minimum version selection** — each module taken at the highest of the minima anyone asked for and never higher, which is what makes a resolve reproducible and keeps one added dependency from moving another. It terminates without a cycle check because a module's selected version only ever rises. `tidy` recomputes every `canon` pin by evaluating the module in the store standalone (never carrying the old one forward — that would pin what the module USED to mean) and carries the `oci` digest over (the registry's word about bytes, which nothing local can hear), then writes `aontu_meta/mod-lock.aon` in canonical form under a generated-file header; a closure with anything missing writes NOTHING, because a partial lock claims a resolve that never happened. `vendor` copies each locked module into `aontu_meta/vendor/` as a whole source tree — a module is more than its entry file — and leaves a module already resolving from there alone. CLI verb `aontu mod tidy|vendor [--format text|json] [dir]` in both ports (`runMod` in `ts/src/cli.ts`, new `go/cmd/aontu/mod.go`), exit classes 0 resolved, 1 missing, 2 usage. The lockfile header forced a comment-stripping reader in every consumer (`lockJson` in `ts/src/mod.ts`, `lockJSON` in `go/mod.go`), and the two G6.2 fixtures that carry a lockfile grew the header so the strip is pinned by the shared suite rather than only by the new tests. "Where the user cache is" was written twice the moment the tooling needed to write into the cache the resolver reads from, so the rule is now one function in each port (`modCacheDir` in `ts/src/mod.ts`, `aontu.ModCacheDir` in `go/aontu.go`), called by both the resolver and the command. **No spec rows**: nothing here is language behaviour — it is what a command does to a directory — so the parity discipline is the one G2.3 set for CLI verbs: 17 cases in `describe('mod-tool')` (`ts/test/mod.test.ts`) against 20 in Go — 11 at the package API in new `go/modtool_test.go`, 9 at the command in `go/cmd/aontu/mod_test.go`, the split the Go port's coverage attribution forces — plus the two CLIs diffed byte-for-byte over 22 invocations across twelve worlds (resolve, MVS at depth, a diamond where two modules bid for one dependency in the same round, a previous lockfile whose pins must be half kept and half recomputed, a module whose entry file is absent, a dependency key that is not a module path, missing, locked-in-cache, a store holding a subtree, an unreadable lockfile, a lockfile naming what no store has, and a bare directory for every argument error), comparing exit code, stdout, stderr, the written lockfile and the whole vendor tree — identical, the version series excepted. Docs: [`aontu mod`](../../docs/reference-api.md#aontu-pkg) and the tooling paragraph in ["Modules"](../../docs/reference-language.md#modules). **Departures:** three, recorded below.  **2026-08-27, a pin that cannot be computed is not written, and verifying is not editing (use-cases/REVIEW.md finding H, BUGS.md §31b and §32).** Two holes on either side of the lockfile. (a) `tidy` pinned a module it could not evaluate: the hash it locked was `canonHash(nil)`, which EVERY unevaluable module hashes to, so two entirely different broken modules locked the identical pin and the "breaks on any semantic change in the transitive closure" contract was silently vacuous — while `aontu hash` refused the same file. Tidy now refuses it too, with the same wording (`does not evaluate on its own; nothing to pin`), reporting `verdict: error`, exit 4, and writing no lockfile: the phase's own rule that a partial lock is worse than none, applied to a pin that is present but means nothing. (b) Nothing CHECKED the store against the committed lock. `tidy` recomputes and rewrites by design, so a CI job that tidied before evaluating made the lockfile agree with a tampered store and then passed — the integrity pin defeated by the order of two commands. **New verb `aontu mod verify [--format text\|json] [dir]`** (`modVerify` in `ts/src/mod-tool.ts`, `ModVerify` in `go/modtool.go`; the verb in `ts/src/cli.ts` and `go/cmd/aontu/mod.go`) recomputes every pin, compares it to the lock, WRITES NOTHING, and refuses on any disagreement naming both hashes (`pinned <want> but the store means <got>`); a module that no longer stands up says so rather than reporting the hash of `nil` as a meaning. **And NOTHING TO CHECK IS NOT A PASS**, which is the obvious way to get this verb wrong: the gate walks what is LOCKED, so a project whose lockfile was never committed — or whose lockfile predates a dependency someone added — would verify clean over an empty set, absence reading as agreement, the same shape as the defect it exists to close. Every dependency the project itself declares must be in the lockfile before the pins mean anything (`verdict: unlocked`, naming `mod tidy` rather than a fetch, because what is absent is the PIN and not the module). Transitive dependencies need no separate check and get none — duplicating tidy's MVS walk would be a second definition of the closure that could disagree with the first — because a locked module's own imports are resolved when its pin is recomputed, so one that is unreachable makes its DEPENDANT fail to evaluate and lands in `mismatched`. Verdicts `ok`/`mismatch`/`unlocked`/`missing`, exit classes 0/1/1/1/2 — a mismatch is a refused gate, the class `breaking` uses. Parity by this phase's own discipline: `TestModVerify`, `TestModVerifyRefusesAnUncoveredProject`, `TestModVerifyReportsWhatNoStoreHolds` and `TestModVerifyCommand` against their TypeScript twins, plus the two CLIs diffed byte-identical over 17 tidy, verify, eval and usage invocations across four worlds. Use case 11 asserts the cold refusal and the tampered store reported with the lockfile byte-identical afterwards. **2026-09-03, the generated state moved under `aontu_meta/`:** the lockfile is `aontu_meta/mod-lock.aon` and the vendored closure `aontu_meta/vendor/`, `mod.aon` stays at the root, `manifest` excludes `aontu_meta/`, and the `mod` verbs name the old layout once when they find it (g6-distribution.md, the amendment). **2026-09-16, ADR-039:** the verbs are `aontu pkg tidy\|verify\|vendor` (plus `manifest`, `refreeze`, `tree`, `outdated`, `serve`, `keygen`), and `aontu sync [--frozen]` is the verb that makes a project correct: resolve by MVS reading every held package before requesting anything, fetch what is missing, vendor, lock, verify. A lock entry pins `v`, `canon`, `archive` (the canonical zip's digest, computable from any tree) and, for a package acquired from a repository, `manifest`; `oci` is retired. `verify` and every acquisition check bytes before meaning: the archive digest and each file against the kept manifest first, then the canon-hash. `sync --frozen` refuses before the first request when the lockfile would change (`unlocked`, `repinned`, `dropped`). Sources: `ts/src/pkg.ts`, `go/pkg.go`, `ts/src/pkg-zip.ts`, `go/pkgzip.go`. |
| **4** — registry hooks: the publish boundary | M | **LANDED** | `aontu mod manifest [--against <dir>] [--format text|json] [dir]` in both ports (`modManifest` in `ts/src/mod-tool.ts`, `ModManifest` in `go/modtool.go`, the verb in `ts/src/cli.ts` and `go/cmd/aontu/mod.go`): the OCI artifact a publish would push, and the gate that decides whether it may be. **Everything a publish ASSERTS is local**, which is why the phase lands whole without the registry the push needs — config media type `application/vnd.aontu.module.v1+json`, one layer holding the module source tree (relative and forward-slashed so two implementations on two platforms describe the same layer; `aontu_meta/vendor/` excluded, because a published module carries its own sources and not a copy of everyone else's), and four annotations: the two OCI already has keys for (`org.opencontainers.image.title`/`.version`) and the two it does not (`com.github.rjrodger.aontu.canon`/`.major`). A module that publishes itself declares `mod.version`, and the **major an import spells lives inside it** — `1.4.2` publishes as `@1` — so the version scheme and the import path cannot disagree. **The publish-time breaking gate** invokes [G3](g3-subsumption-evolution.md) rather than restating it: `--against <prior tree>` runs `subsume(new, old)`, which is exactly `aontu breaking`'s backward check, and the verdict, the findings and the exit classes are that check's unchanged (`0` publishable, `1` breaking, `3` undecided, `4` nothing to mint, `2` usage) — three-valued plus error, so a question the checker cannot decide is not a pass. A prior version at a DIFFERENT major skips the gate: the major is in the path, a consumer of `@1` never sees `@2` unless it asks, and checking across majors would forbid the one change the version scheme exists to express. **"Has the truth changed?" needs no download**: the annotation carries the same canon-hash `tidy` locks and `aontu hash` prints, so a consumer compares one string, and the hash-keyed cache G6.2 already built is the same key. Parity by G2.3's CLI discipline, not spec rows (nothing here is language behaviour): 10 manifest cases in `ts/test/mod.test.ts` against 10 in Go — 9 `TestModManifest*` at the package API in `go/modtool_test.go` and `TestModManifestCommand` at the command in `go/cmd/aontu/mod_test.go` (re-derived 2026-09-13; the row said 9 against 9 and credited Go with a declares-nothing twin it has never had — `a-module-file-that-declares-nothing-mints-nothing` is TypeScript's alone, and `TestModManifestUnderAConfinement` pairs instead with the verb-wide `the-mod-verbs-take-the-trust-options`) — plus the `mod` probe grown to 36 invocations across fifteen worlds, every exit class included, diffed byte-for-byte on exit code, stdout, stderr, the written lockfile and the whole vendor tree (identical, the version series excepted). Docs: [`aontu mod`](../../docs/reference-api.md#aontu-pkg) and ["Modules"](../../docs/reference-language.md#modules). **Departures:** three, recorded below. **2026-09-16, ADR-039 and ADR-022:** the artifact is no longer OCI, and every path and symbol this row's first sentence pins has been replaced — `ts/src/mod-tool.ts`, `go/modtool.go`, `go/cmd/aontu/mod.go`, `go/modtool_test.go` and `go/cmd/aontu/mod_test.go` are all deleted, and neither `modManifest` nor `ModManifest` is defined anywhere. Read `pkgManifest` (`ts/src/pkg.ts`, dispatched from `ts/src/cli.ts`) and `PkgManifestOf` (`go/pkg.go`, the verb in `go/cmd/aontu/pkg.go`), with the tests as `TestPkgManifest*` in `go/pkg_test.go` and `TestPkgManifestCommand` in `go/cmd/aontu/pkg_test.go`. `aontu pkg manifest` prints the specification's signed manifest (schema, package, version, `publish`, the canonical archive's digest, size and file list, the module's entry and canon-hash, `deps`, `retract`, `moved`), and `aontu publish` signs and sends it (G10 phases 3 and 4). **The gate now has the three components ADR-022 names**: acceptance is the subsumption check as before; determination and agreement are a structural walk over what each version generates with nothing supplied (`ts/src/compat.ts`, `go/compat.go`), refusing `compat_undetermined` where a position the prior version resolved no longer resolves (`port: 8080` loosening to `port: integer`, which subsumption alone passes) and `compat_outcome_changed` where both resolve it to different values. A vanished determined value is refused; an appearing one at a required key is already `compat_required_added`, and at an optional key is provably outcome-neutral for every document the prior version admitted, so it passes. Both codes registered, class `compat`; twin tests `the-gate-checks-outcome-as-well-as-acceptance` / `TestPkgManifestGateChecksOutcomeAsWellAsAcceptance`. |

**Departures recorded by G6.2.**

1. **Verification is DEPTH-BOUNDED, and the bound is a stated
   refusal.** The design says verification recomputes the module's
   canon-hash locally, which means EVALUATING the module — and that
   evaluation resolves the module's own imports. A vendor tree that
   leads back to itself (a symlink is enough) would recurse until the
   host's stack gave out, and a verdict that depends on the host's
   stack size is precisely what [G5](g5-trust-contract.md)'s
   determinism clause forbids. `module_depth` (class `budget`, for the
   reason `unify_cycle` is) bounds it at sixteen, far above any real
   vendor nesting.
2. **The evaluator is INJECTED into the resolver, not imported by
   it.** Resolution needs two answers only evaluation can give — what
   a module file SAYS (`mod.main`) and what a module MEANS (its
   canon-hash) — and the resolver runs inside a parse that the
   evaluator started. In TypeScript the import would close a cycle
   around the whole language, so `Aontu`'s constructor hands the
   resolver a closure over itself; the Go port has no cycle to fear
   (one package) but takes the same shape, and had to make its default
   parser lazily initialised, because a package-level one was a static
   initialisation cycle through the very resolver it installs.

**Departures recorded by G6.3.**

1. **The NETWORK HALF was not in this build, and the CLI said so.**
   *(Discharged 2026-09-16: both verbs are built, as `aontu get` and
   `aontu publish` behind a total transport, `PkgHttp` in
   `ts/src/pkg-net.ts` and `PkgHTTP` in `go/pkgnet.go` (`ModuleFetch`
   was the design's name for it, and is a symbol in neither port) — G10 phases
   3 and 4 under ADR-039. Nothing in either port names a missing half
   any more, so the rest of this item is the record of what G6.3
   shipped, not of what a reader will meet.)*
   The design's phase 3 is `get`/`tidy`/`vendor`/`publish` over OCI.
   Fetching and publishing need a registry client and integration
   tests against a live registry — neither of which this build can
   have, and untestable network code would breach
   [ADR-002](../../ADR.md)'s floor rather than sit under a waiver. So
   the two local commands landed whole and the two network ones are
   NAMED rather than left to fall out as an unknown subcommand: a
   reader of the design will type `aontu mod get`, and is told which
   half is missing and where it is specified. The one place the
   absent half already shows is `tidy`'s missing report, which prints
   the step that would fix it.
2. **`vendor` cannot search the cache from a cold start.** The user
   cache is content-addressed — keyed by canon-hash, which is what
   makes a shared cache safe between projects — so a lookup needs the
   hash it is looking for. Without a lockfile there is nothing to
   search BY, and `vendor` on an unlocked project reports nothing
   rather than scanning the cache for a path it might match. `tidy`
   first, then `vendor`; the same ordering `tidy`'s own lookup
   already assumes when it reads the previous lock for a hash.
3. **No shared spec rows.** Every other landed phase added rows to
   `test/spec/*.tsv`; this one adds none, because nothing it does is
   language behaviour — the observable is what a command leaves in a
   directory. The parity discipline is the one G2 phase 3 set for CLI
   verbs instead: twin per-port tests plus a byte-for-byte diff of the
   two CLIs over a fixture corpus, extended here to compare the
   written lockfile and the whole vendor tree, not just the streams.
4. **`verify` is a verb the design did not name** (added 2026-08-27).
   The design's local half is `tidy` and `vendor`; the review found
   that neither can be a CI integrity gate, because `tidy`'s job is to
   rewrite the lockfile and `vendor`'s is to copy into it. Asking
   whether the store still means what is pinned is a different act
   from making it so, and a verb that answers by editing cannot be
   trusted to answer at all. `--check` on `tidy` was the smaller
   change and is what `trim` uses, but a flag that inverts a verb's
   effect reads as a mode of the same act; `verify` names the act,
   and leaves `tidy` exactly as specified.

**Departures recorded by G6.4.**

1. **The verb is `manifest`, not `publish`.** The design's phase 4 is
   hooks ON `aontu mod publish`, which needs the registry client phase
   3 could not ship. So the boundary landed as its own verb: it
   computes and gates exactly what a publish would send, and stops
   before sending it. That is not a smaller phase — the annotations and
   the gate ARE the phase, and the push is the one part that carries no
   semantics. It also turns out to be the more useful shape: a CI job
   wants to ask "would this publish be refused?" without publishing.
2. **The custom annotation keys are under `com.github.rjrodger.aontu`.**
   OCI asks a custom annotation key to be the reverse DNS of a domain
   its author controls, and the project's own home is the only domain
   it has. Inventing an `aontu.dev` would be a claim the project cannot
   back, and squatting a key nobody owns is worse than an ugly one. The
   two facts OCI already has predefined keys for use those, so only
   `canon` and `major` carry the prefix.
3. **The gate is BACKWARD, always.** `aontu breaking` honours `--mode`
   and the document's own `aontu_policy.compat`, including `none`. The
   gate does not: publishing under an unchanged major IS the promise
   that old documents keep working, and letting a module opt out of the
   check at the boundary where that promise is minted would make the
   gate advisory. A module that means to break bumps its major, which
   the gate already lets through; a module that wants the other modes
   still has the `breaking` verb.

**Departures 2 and 3 are marked, 2026-09-13, by
[ADR-022](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-022--compatibility-is-computed-so-the-major-leaves-the-name).**
Both are argued from the major sitting in the name, and that entry
takes it out. The `.major` annotation key records the major an import
spells, and an import will spell none; departure 3's escape, that a
module which means to break bumps its major, is the route the entry
replaces with a computed three-part check and a new name the publisher
chooses. Neither departure is withdrawn: they record what shipped.
What is superseded is the reasoning they rest on, and because the
annotation keys are a published wire format, retiring `.major` is a
compatibility decision rather than an edit. **That decision was made
three days later, by removing its subject**: ADR-039 replaced the OCI
artifact with the specification's signed manifest, so there are no
annotation keys to retire — `com.github.rjrodger.aontu.canon` and
`.major` are written nowhere in either port.

Both remaining design items beyond this were network: `mod get` and
`mod publish` themselves (see the G6.3 departures). **Neither remains.**
They landed on 2026-09-16 as `aontu get` and `aontu publish`, and the
`mod` verb tier they were to be spelled under is gone: ADR-039's tiers
put the package operations under `aontu pkg <op>` with the six
common ones at the top level.

G6's own risk row — "G1's new constraint syntax changes canon,
invalidating all pins" — materialised before the hash existed: G1.1
added five atoms to canon while G6 was still on paper, which is
exactly why the hash landed AFTER G1 completed rather than beside it,
and why the scheme id is in the string.

**One current-state claim went false and has been rewritten in the
doc**: it said parse-level canon is not in TS/Go parity, citing an
AGENTS.md entry. That divergence (#30) is fixed and the entry
deleted; parity is pinned by twin tests in both ports. The design
conclusion (scope the hash to post-unification canon) survives on
the corrected footing the doc now states — no shared spec mode
*observes* parse-level canon.

## G7 — a machine-facing access surface

**Renamed 2026-09-16 by
[ADR-039](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-039--the-package-system-has-one-vocabulary-one-set-of-files-and-three-pins)'s
verb tiers, and the rows below are spelled the new way.** G7's three
verbs are `aontu model get`, `aontu model why` and `aontu model set`.
The bare `get` and `why` are PACKAGE verbs now — `aontu get
<pkg>[@<version>]` fetches and `aontu why <pkg>` explains a
requirement — so the old spellings are not merely stale: typed today
they reach the package fetcher with a query path as its argument. The
`--format`, exit-class and option surfaces are otherwise unchanged.

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **1** — `get` and projections, TypeScript | M | **LANDED** | `ts/src/query.ts` (`get`, exported from `ts/src/aontu.ts`): evaluate the document, select the node at a path, render it as generated JSON (the default), canonical form, a `types` shape view, a `depth`-elided view, or a `keys` listing. Path parsing REUSES `anchorAt` — vet's `--at` walk, already type-directed and already in parity — so a path means exactly what a reference means by `$.a.b`, down to the canonical-decimal index rule. A refusal is a G2 finding (`no_path`, class `reference`) carrying a nearest-key suggestion, so `get` invents no error format. CLI verb `aontu model get <path> [-c\|--canon] [--keys] [--types] [--depth n] [--format text\|json] <file>` in `ts/src/cli.ts`, exit classes 0 rendered / 1 the path names nothing / 2 usage / 4 the document does not stand up. `test/spec/query.tsv` — 92 rows in the new fifth-column mode; `ts/test/query.test.ts` (5 cases) and 3 cli cases hold the API and the command line. `docs/reference-api.md` and `docs/shared-spec.md` carry the verb and the mode. **Departures:** (1) THE PROJECTION PROPERTY IS ASSERTED, not claimed: every canon-shaped row additionally runs `subsume(view, truth)` in both runners and requires `subsumes` — G3 landed first, so what the design could only promise is now mechanically checked. It runs under the **values** profile, because a shape view ERASES defaults (`*8080\|integer` → `*integer\|integer`) and the `defaults` profile rightly calls that a break; the claim a projection makes is about admitted values, not about which one is generated. (2) `--types` lifts through the lattice's own `superior()` rather than a kind table, and leaves a value that is ALREADY an abstraction (a kind marker, a constraint, an unresolved reference) alone — lifting `integer` to `number` would generalise a shape view that was already a shape. (3) Junctions and prefs are TRANSPARENT to `--depth`: not a structural tier, so `*8080\|integer` projects its members rather than collapsing to `top` and discarding the alternatives. (4) `--depth` with the JSON view is a USAGE ERROR: eliding renders `top`, which JSON cannot say, and switching the view silently is the choice `trim --check` already refused. (5) The design's `[file]` optionality (stdin) is not taken: every other verb names its file, and an included document's base directory has to come from somewhere. |
| **2** — `get`, Go port | M | **LANDED** | `go/query.go` (`(*Aontu).Get`, `QueryOptions`, `QueryReport`) and `go/cmd/aontu/get.go`, mirroring the walk, the views, the exit classes and the JSON report; both runners execute every `query.tsv` row with no skip list, expectations parity-probed (87 cases diffed byte-for-byte, then 5 more for the list-spread arm) before any row was written. `go/query_test.go` (9 cases at 2026-09-05; 7 at landing) holds the API and the arms no source reaches. The two CLIs diffed byte-identical over a 17-case corpus — the version series and the host's unreadable-file wording excepted, G2 phase 3's same carve-outs. **What the probe cost the engine** (the G2 phase-4 pattern): the canonical side was WRONG about a non-concrete value — `get $.k` on `k: integer` returned the string `null` under `collect`, where the Go port correctly refused; generation failures now read back off the context in TypeScript, and `query-k-json` pins the refusal. Two smaller fixes: the finding's path is now the normalised QUERIED path in both ports (it was the engine error's, which is empty for a parse failure), and the Go CLI's `get`, `hash` and `trim` verbs now build their engine through `aontuForFile`, so an error frame names the file rather than `<no-file>`. **Observed, not fixed:** for an unparseable document the TS error FRAME prints one more trailing source line than Go's. It is pre-existing (identical under the plain `aontu <file>` verb), it is frame prose rather than behaviour, and no row pins it. |
| **3** — provenance recorder and `why`, TypeScript | L | **LANDED** | `ts/src/provenance.ts` (the `Provenance` recorder and the record shape) and `why` in `ts/src/query.ts`, exported from `ts/src/aontu.ts`: what CONTRIBUTED to the value at a path, in order, each with the site it was written at. CLI verb `aontu model why <path> [--format text\|json] <file>`, exit classes mirroring `model get`'s. `test/spec/why.tsv` — 52 rows at 2026-09-05 (39 at landing) in a new five-column mode. **Departures, all of them about what a contribution IS** — the design named five instrumentation points (the `update()` site-drop, the conjunct fold, spread application, pref resolution, ref resolution); one is enough and the rest fall out: (1) the recorder hooks `unite` ALONE, the one place every meet passes through — G3's deprecation rider proved that point exists — plus a mark at the spread clone, which is the only role no operand can tell you about itself. A ref is still a `RefVal` when it meets its peer and a pref is still a `PrefVal`, so those two roles need no hook. (2) A contribution must be a value the author WROTE: the parsed tree is stamped before the fixpoint runs, and anything minted during unification (a kind lifted while a disjunct trials its members, a fold's intermediate) is the engine's own work and is dropped — without that rule the record for the design's own example carried a `number` nobody wrote. (3) Values structurally INSIDE a recorded contribution are dropped for the same reason, but a CONJUNCT expands into its terms: `a & b`, or two duplicate keys merged at parse, is several separately-written values, and the conjunct's own site is nowhere. (4) Contributions are ordered by SITE, not by meet order: the fold order is the fixpoint's business and would not survive the port. (5) Deduplication is by (path, val id) as designed, keyed on the path STRING rather than `ctx._pathidx` — the same rule, and the string is what the report prints. (6) Two evaluations are not needed: the recorder rides the one run the call already makes. **The cost is where the design put it:** off by default, one property load per meet on the uninstrumented path; an instrumented run additionally takes the no-op meets a bag normally skips, so a value written once and never met is still reported.  **2026-08-27, provenance through clones (use-cases/REVIEW.md finding E).** The recorder decided "did the author write this" by looking the operand's id up in a SET stamped over the parsed tree -- true of the parsed tree and of nothing derived from it -- so every value that reached a path through a clone was dark: a default flowing into a pack()-generated child, a shape carried by a $ref, one side of an id()-merge. `why` answered "(no contributions: nothing met at this path)" over a value it had just printed, with exit 0, which is the one statement an audit surface may not make (BUGS.md §22-24). The mark now lives ON the value (WRITTEN / base.fwrt) and Val.clone, Val.place and the disjunct fold carry it exactly as they carry the site -- the review's own recommendation, that provenance be part of the clone contract rather than a recorder bolted beside it. Values the engine MINTS are constructed rather than cloned and stay unmarked, which is what keeps the record to what the author can edit. Three pieces landed with it. (a) A MEMBER IS NOT A VALUE BESIDE ITS CONTAINER: which of the two the recorder saw was decided by evaluation order, so identical siblings under one spread template answered differently (one contribution at the first key, two at the second); containment is now a fact about the document, recorded at stamping time (INNER_OF / base.finner), and an operand is reported as the outermost written value it is part of. (b) markSpread's guard was a "done" flag where a CYCLE guard was meant, so the second key's application walked into an already-marked container and stopped, leaving every child the fixpoint had advanced in place unmarked. (c) THE VALUE THAT STANDS at a path is a contribution when nothing met there, because a generator places a value without meeting anything. One safety rule came with the extra reach: `set --in-place` REFUSES a path reached through a reference, because the literal it correctly reports belongs to the referent's line and splicing there would rewrite it for every reader while leaving the named path unmoved. Seven new rows -- why-spread-first-sibling and why-spread-later-sibling (the pair the review asked for), why-spread-untouched-later-sibling, why-pack-generated-default/-overridden, why-id-merge-first-position/-later-position -- and five existing goldens that recorded the defect now record the file and line the value came from. |
| **4** — `why`, Go port | L | **LANDED** | `go/provenance.go` and `(*Aontu).Why` in `go/query.go`, plus `go/cmd/aontu/why.go`; the recorder hangs off `Ctx.prov` and hooks the `unite` wrapper that already carries G3's deprecation rider. Both runners execute every `why.tsv` row with no skip list, expectations parity-probed (39 cases diffed field by field, records and refusals) before any row was written. `go/provenance_test.go` holds the ordering's last tiebreaks and the entry-file/trust wiring; the two CLIs diffed byte-identical over an 11-case corpus — the version series and the host's file-error wording excepted. **What the probe cost the engine:** three shapes where a value was never met at all (a lone leaf, a nested leaf, a ref target) recorded nothing in TypeScript and one contribution in Go, because the TS bags SKIP the identity meet as an optimisation; the skip now yields while recording, so both ports see the same meets. Go additionally stamps the entry document's file name (`stampURL`, vet's precedent) — the TypeScript side gets it from the parse `path` option — so a site names its file in both. **Carve-out (2026-08-24):** "its file" is the ENTRY document's, and under an `@"…"` include that is the wrong one — Go names the entry where TypeScript names the included file the value was written in, with the row and column right in both. Recorded as #66 in [`test/spec/divergent.tsv`](../../test/spec/divergent.tsv) and **CLOSED there on 2026-08-27** by the site-attribution invariant (G2.2): both ports now name the included file (re-probed 2026-09-05); verdicts, codes and positions were never affected. **Observed, not fixed:** Go has no per-Val id, so the recorder keys on pointer identity, which says the same thing. |
| **5** — overlay `set` | M | **LANDED** | `ts/src/patch.ts` (`patch`, exported from `ts/src/aontu.ts`) and `go/patch.go` (`aontu.Patch`), with `aontu model set <path>=<value>... --entry <file> --overlay <file> [--dry-run] [--format text\|json]` in both CLIs: an assignment becomes a path-flattened conjunct (`$.a.b=1` → `"a": "b": 1`, keys quoted so a segment may be a keyword, a number, or hold a space) appended to the overlay, and the verdict is G2's, unchanged — `vet(entry, overlay)` already asks exactly the right question, so the verb adds a writer, not a report. Exit codes are vet's verdict classes. `test/spec/patch.tsv` — 23 rows, parity-probed; `patch_assignment` registered in errcodes.tsv (class `parse`: what is malformed is source text). **The order-independence the whole verb rests on is ASSERTED, not claimed**: every row that stands up additionally runs the vet the other way round in both runners and requires the same verdict. **Departures:** (1) the engine returns the overlay TEXT and the CLI writes it — an engine that touched the filesystem could not be used by a server, and the CLI is the one place that knows about files. (2) The overlay is written ONLY when the change holds: an `invalid` or `error` verdict leaves the file exactly as it was, because a change the author still has to think about should not sit in their configuration while they do (the design said "appends, then re-evaluates"; on a refusal that would leave a broken overlay behind and the exit code is the only thing saying so). `--dry-run` writes nothing either way. (3) A missing overlay file is the empty overlay and is created, so "append to the overlay" does not require having made one first. (4) The entry and overlay file names ride as vet URLs as well as base paths, so a finding names the two files rather than the generic `schema`/`data` labels. **Stage 2 — the format-preserving in-place edit — LANDED 2026-08-25 as `--in-place`**, and one of its two stated prerequisites was wrong. The first was met as described (`why` IS the evaluated-path → contributing-span map, and sites carry `len`/`src` since G7's site-extent work). The comment-preserving CST was not needed AT ALL: a CST is what you need to RE-SERIALISE a document, and a targeted span splice serialises nothing — it replaces `len` code units at one offset and every other byte, comments and layout included, survives by never being read. **What the estimate missed in the other direction** is that `role === 'literal'` does NOT identify an editable span: a site names the TOKEN it points at, so a compound reports its OPENING token (`min(1)` reports `min`, `1+2` reports `1`, `{b:1}` reports `{`) while its canon is the whole thing, and splicing there edits the expression rather than the value — the same corruption class as the canon-length arithmetic, by another route. The shipped check parses the `src` ALONE and requires it to mean the contribution's own canon, which is the unifier deciding rather than a list of shapes to be incomplete about, and gets `0x1F` (canon `31`, not its own spelling) right without naming it. **The authority is the overlay text ALONE, with includes denied**, and that is not tidiness: a literal reached through `@"..."` cannot be told apart from the overlay's own by position -- an include holding `a: 42` at 1:4 and an overlay holding `x: 42` at 1:4 give the same site and the same text, so the span verification PASSES and a splice that trusted it rewrites `x` while reporting a replacement of `$.a`. The site's file cannot save it (a library caller need not pass a path, and this port names the entry document for an included value anyway, issue #76), so the ambiguity is removed at its source instead of detected. An overlay that loads anything is therefore refused outright, which subsumed a separate foreign-file check and left the span verification unreachable-but-kept in both ports, marked with its reason. Three codes registered (`patch_not_editable`, `patch_ambiguous`, `patch_span_mismatch`), all **warnings**: where the splice is refused the assignment is APPENDED exactly as it would have been without the flag, so the mode cannot turn a run that would have held into one that does not — asserted per row by both runners, which re-run every in-place row without the flag and require a verdict at least as good. 19 rows at landing, 18 at 2026-09-05 (one removed with the pipe, ADR-018); `ts/test/patch.test.ts` (new) and `go/patch_test.go` cover what a row cannot reach, the file paths. **What the parity probe cost the ENGINE, the G2 phase-4 pattern again:** two pre-existing Go site divergences fixed rather than recorded — a value MINTED by unification claimed row 1 column 1, because Go's `sp` zero value is a real position (every constructor now starts at an `unsited` sentinel, which conjuncts, disjuncts, tops and nils each already did for their own reason); and a PIPED call was sited at its left operand, because `buildCall` took the position from the pipe's rule. Pinned by `vet-minted-*` and `why-piped-call-is-unsited` (the latter removed with the pipe, ADR-018). A third, recorded not fixed in `test/spec/divergent.tsv` — and it is TWO entries rather than one: a literal in an included file is **#66**, recorded a week earlier and REDISCOVERED by this parity probe (the ledger's own failure mode, left visible), and a value minted during unification is **#76**, which fixing #66 does not settle. #66 was closed on 2026-08-27; #76 followed on 2026-09-06. Neither was a one-line fix (Go's loader stamped no per-document url, and Go does not track parsed-versus-minted), and `set --in-place` safety is unaffected — the span verification catches what the file check cannot. |
| **6** — delivery: MCP server, grammar, skill, `agentsmd` | M | **LANDED** | Four deliverables. **The MCP server**: `ts/src/mcp.ts` (tools and protocol, transport-free) and `ts/src/mcp-server.ts` (NDJSON stdio), published as the `aontu-mcp` bin — the LSP's three-layer split. Six tools at landing — `vet`, `get`, `why`, `diff`, `canon`, `summary` — and fifteen at 2026-09-05 (`subsume`, `breaking`, `set`, `relations`, `reaches`, `view`, `hash`, `trim` and `jsonschema` since; `docs/reference-api.md` carries the live table), each returning the SAME JSON contract the CLI prints; a tool that REFUSES answers with its own report and `isError: false`, which is reserved for a call that could not be made. Served evaluation is confined to no includes at all (G5) by default; since 2026-09-04 (#141) the server is also the `aontu mcp` verb, and `--root <dir>` opens confined includes below a root and file arguments by path. **`diff`**: `ts/src/diff.ts` and `go/diff.go`, path-addressed, with `test/spec/diff.tsv` (28 rows) asserting SYMMETRY in both runners. **The published grammar**: `grammar/aontu.gbnf` and `grammar/aontu.lark`, and `ts/test/grammar.test.ts`, which READS the gbnf file, interprets it as an ordered-choice PEG, and requires it to accept every canonical-form output in the shared suite (673 canon rows at landing; the corpus is the suite's live canon rows, so it grows with rule 5) while refusing the include directive and the over-approximations. **2026-09-03: a third notation, `grammar/aontu.abnf`** (a fourth file, `grammar/aontu.tmLanguage.json` — the TextMate grammar the editors ship — landed on 2026-09-02 in #123, with two guards in the same test) — the same rules in RFC 5234 notation with RFC 7405's case-sensitive literals, for a READER rather than a decoder, and the source the language reference's railroad diagrams are drawn from (`ts/scripts/figures.cjs`, `@tabnas/railroad`). `ts/scripts/abnf.cjs` reads it into the same expression tree the gbnf parser produces, so the corpus test, the reachability walk and the builtin-name check apply to it unchanged rather than through a second interpreter — the reason the reader sits in `scripts/` and not in the test. The one notation decision worth recording: a bare `"..."` literal is CASE-INSENSITIVE in RFC 5234 and aontu is not, so the reader refuses one rather than guess, and every literal in the file is spelled `%s"..."`. **`aontu agentsmd`** in both CLIs, over `agentsMd`/`(*Aontu).AgentsMd`, with `test/spec/agentsmd.tsv` pinning the stanza BYTE FOR BYTE across ports; `--write` splices between markers and leaves the rest of the file alone. **The skill**: `docs/skill/` — trigger stub, grammar card, JSON-first example ladder, error-code index — with `ts/test/skill.test.ts` evaluating every example document, so a skill that teaches what the engine no longer does fails the build. **Departures:** (1) `diff` compares the HASH FORM, not the plain canon: canon drops closedness and the marks, so a canon diff would call `close({a:1})` and `{a:1}` identical, and a bag's own attributes diff at the `&`, `&closed`, `&type` and `&hide` pseudo-keys. G6 landing first is what made that available. (2) MCP RESOURCES are not implemented; the progressive disclosure the design wanted from them is the `summary` TOOL plus `get`, which is the same disclosure without a second protocol surface to keep in parity. (3) `diff` and `agentsMd` are in BOTH ports with shared rows, though only TypeScript serves MCP — behaviour belongs to the spec suite (ADR-001), and the Go API is what a gateway embeds. (4) The grammar's parity test interprets the gbnf file rather than shelling out to lark or llama.cpp: the discipline the design asked for, without a toolchain the CI does not have. |
| **7** — REPL inspection mode and hover-provenance | S | **LANDED** | The REPL gains `:load`, `:get`, `:keys` and `:why` in BOTH ports, over the query and provenance surfaces, plus a `--jsonl` session mode with no banner, no prompt and one JSON line per answer. **Closed 2026-08-24.** Both halves were fixed and are now driven by tests that go through the REAL entry points — `run()` in Go (`TestReplJSONLIsReachableOverAPipe`) and the SPAWNED binary in TypeScript (`repl-jsonl-is-reachable-over-a-pipe`), with `tty` false in both, since the whole reason the defect survived a green suite is that the old tests built the REPL state by hand. The Go switch gained its `--jsonl` case; and in BOTH ports the flag now overrides the TTY gate, which had read piped stdin as aontu SOURCE — so the mode a harness drives was reachable only through a pty. The two CLIs were diffed byte-identical over a four-command scripted session. **What was missing:** the `--jsonl` FLAG does not exist in the Go CLI — `jsonl := false` at `go/cmd/aontu/main.go:399` is never reassigned because the argument switch has no case for it, so `aontu --jsonl` answers `unknown option --jsonl` and exits 2 while `helpText` at `:52` advertises it and `go/cmd/aontu/repl.go` carries the whole machinery behind it. `repl_test.go`'s `TestReplJSONLAnswersInOneLine` passes because it constructs `replState{JSONL: true}` directly, bypassing the parser, so the suite is green over unreachable code. By ADR-001 that makes the phase partial, not landed. In TypeScript the flag exists but the REPL is gated on `process.stdin.isTTY` (`ts/src/cli.ts:2285`), so piped commands are parsed as aontu source and the mode is reachable only through a pty. The phase's other deliverables hold in both ports: `:load`, `:keys`, `:get` and `:why` all answer correctly in the Go REPL. Recorded 2026-08-21; see [`status-2026-08-21.md`](status-2026-08-21.md#9-the-register-is-accurate-its-siblings-are-not). The command handler is a PURE FUNCTION of (state, line) in both ports (`replCommand`, `ts/src/cli.ts` and `go/cmd/aontu/repl.go`) with file reading injected: a read loop is untestable, and every answer this REPL gives has to be as checkable as the CLI's. The two handlers were diffed line by line over a 24-line scripted session, in both output modes, before either was tested. **Hover provenance** in both language servers (`ts/src/lsp.ts`, `go/lsp/lsp.go`), config-gated by `initializationOptions.aontu.provenance` and off by default; `ValueSpan` gained the path the record is keyed by, and the markdown was diffed byte for byte. Diagnostics are unchanged. **Departures:** (1) the session flag is `--jsonl`, not the design's `--json`, which would read as the `:json` output mode the REPL already has. (2) `:load` holds the SOURCE, not the rendered document: every later question re-evaluates, which is what single-use trees require, and holding both texts would have made `:get`'s view flags answer from the wrong one. (3) Hover provenance costs a SECOND evaluation rather than instrumenting the hover's own: the recorder needs the parsed tree stamped before the fixpoint, which hover's evaluation has already passed by the time a candidate is chosen. It is gated for exactly that reason. |

G7.5's STAGE 2, the format-preserving in-place edit — what
[G2](g2-validation-verb.md) and [G3](g3-subsumption-evolution.md) defer
"applying a fix" to — **LANDED 2026-08-25**, in two steps on the same
day. First a site gained `len` (the span in UTF-16 code units) and
`src` (the text that span covers), in `vet`'s findings and `why`'s
record in both ports, so a single-value replacement became exact and
verifiable where it used to be sized by the canon and corrupt the
document. Then `aontu model set --in-place` used them.

**The CST it was deferred behind was never needed**, and the reason
generalises: a CST is what you need to RE-SERIALISE a document, and a
targeted span splice serialises nothing — it replaces `len` code units
at one offset and every other byte, comments and layout included,
survives by never being read. A whole-document rewrite would still need
one; nothing here does. The phase's own text is superseded in place
(g7-machine-access.md), with what the estimate missed in the other
direction: the `literal` role does not identify an editable span, and
the check that does is a round trip through the unifier. The design's load-bearing premises for them were
re-verified and all still hold — `maxcc = 9`, the `DisjunctVal.gen`
fold defect, and per-request re-unification in hover, which is what
would make LSP hover-provenance a config-gated increment rather than a
new cost class. Two premises the recorder settled instead of using:
the `update()` site-drop needed no surgery (a meet is recorded where
it happens, so nothing has to survive the drop), and `ctx._pathidx`
was not the key (the path string is, and it is what the report
prints).

Two smaller corrections stand: the `no_path` code G7.1 proposed
already existed (`errcodes.tsv`, landed by G2.1) and is what `get`
reports, and `ctx.find`/`explain` — which design option A proposes
documenting — are already documented in `docs/reference-api.md`.

**One CLI-wide hazard the verb surface created, closed later.** Every
verb dispatches on the FIRST argument only, and anything that matched
no verb fell through to the bare form as a file name — where the last
name won. So a mistyped or nonexistent verb was a SILENT SUCCESS:
`aontu vet2 schema.aontu good.json` printed `good.json` and exited 0,
which in a tool loop reads as a passing validation of the data. `diff`
is library API in both ports and not a CLI verb, so it failed exactly
this way. The bare form now takes exactly one document — it was always
documented as `aontu [options] [file]`, singular — and a second file
name is a usage error, exit 2, naming the likely cause. A file
genuinely named like a verb is still reachable as `./vet`. Raised by
the 2026-08-21 status report ([status-2026-08-21.md](status-2026-08-21.md) §5);
pinned in both ports by `cli-mistyped-verb-is-a-usage-error` /
`TestRunMistypedVerbIsAUsageError` and their two-file twins.

**The loop the verbs exist for is now executed end to end**, which
until 2026-08-25 nothing did: the shared suite pins each verb in
ISOLATION, so every verb could be right and the loop still not close —
and walking it by hand is what found both defects §5 of the status
report opens with. `cli-repair-loop` (`ts/test/cli.test.ts`) and
`go/cmd/aontu/repairloop_test.go` drive emit → vet → why → set →
re-vet through the whole command in both ports, asserting the EXIT
CODE at every step, because a harness reads nothing else between them.
Three arms: the loop that closes (3 → 0 → 0 → 0, ending `valid`), the
pinned value that refuses the repair and leaves both files untouched
(1), and the schema that does not stand up (4, now with the finding
that says why). The second arm is the one G7.5 stage 2 exists to
change; it is pinned here so that change is visible when it comes.

**And the teaching documents are executed too** (`ts/test/docs.test.ts`,
the same date): every `aontu`/`aon` example in the page list the test
carries must parse, and every one that states its result — an `aontu`
fence immediately followed by a `json` fence — must generate exactly
that. The list at landing was `index.md`, `tutorial.md`, `how-to.md`
and `reference-language.md`; it has since grown the tutorial set,
the reference supplements and every guide under `docs/how-to/`, and
`how-to.md` no longer exists — the test keeps it only behind an
`existsSync` guard, which is why the split did not have to touch the
gate. The page list lives in the test, not here. The skill
sources have been held this way since G7.6; the prose documentation
was not, and a Diátaxis review found two idioms it taught that did not
do what the prose said.

One open question the phases just landed did NOT settle, deliberately:
the escape spelling for a key containing a dot. `get` splits paths
exactly as a REFERENCE does, so `$.esc.a.b` names nothing when the key
is `a.b` — pinned by a row rather than papered over. Inventing a
spelling for the query surface alone would leave the language's own
references behind; it is G4's to settle for both at once.

## G8 — generation, on the total side of the fork

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **0** — staging rule | S | **LANDED** | Both deliverables. The `DisjunctVal.gen` distribution defect was **fenced** by probed guard rows in `test/spec/disjunct.tsv` with G1.0. The `KeyFuncVal` `cc < 3` delay is now the settled-position rule: `AontuContext.settle` / `Ctx.settle`, set by the pass loop (`ts/src/unify.ts`, `go/unify.go`) on the first pass whose input model is identical to the previous pass's, and read by `key()` in `ts/src/val/KeyFuncVal.ts` and `go/func.go`. Zero behaviour change across the existing suite in both ports. **Departure from the design**, in two respects. (a) The rule reads MODEL stability, not "the data argument is DONE": `move()` hides its source one pass *after* it copies it, so a value whose own path and arguments have settled can still be moved, and only stability of the whole model rules that out. (b) It is stated in the pass loop rather than in `FuncBaseVal`, because that is where the two consecutive models exist to compare; `FuncBaseVal` reads the flag. Landing it also exposed a real defect: `ListVal` had no apply-once-per-element spread guard (the `_spr` stamp `MapVal` has always had), so a list template that RESIDUATES was met into each element again every pass and its canon doubled — invisible under a three-pass delay, fatal under a rule that waits for stability. Fixed in `ts/src/val/ListVal.ts` and `go/listval.go`; pinned by the four `spread-nested-list-key*` rows in `test/spec/spread.tsv`, which the old rule failed with a spurious `scalar_value` error. |
| **1** — `pack` and `each` | M | **LANDED** | `ts/src/val/PackFuncVal.ts` and `ts/src/val/EachFuncVal.ts` (new), the `"pack"`/`"each"` arms of `go/func.go` with `go/generate.go` (new); both in both registries (24 → 26 builtins), both arity tables, both LSP completion lists and both published grammars. Codes `pack_data`, `pack_key`, `each_data` in `errcodes.tsv`. Spec: `test/spec/gen-pack.tsv` (32), `gen-each.tsv` (22), `gen-spread.tsv` (9), `gen-close.tsv` (11), `gen-key.tsv` (14) — 88 rows at 2026-09-05 (71 at landing), every expectation from a parity probe run through both engines. Docs: "Generating children" in [`docs/reference-language.md`](../../docs/reference-language.md#generating-children-pack-and-each). **Departures and discoveries:** four, all recorded below. **2026-09-08: `each` is RETIRED ([ADR-026](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-026--each-is-retired-form-carries-the-bound)).** The phase landed as designed; the removal came later, when `form` (G9 §4) turned out to spell the bound too: `each(d)` is `form(d, _)` and `each(d, t)` is `form(d, _ & t)`, `form`'s hole binding the source member. Probed over `each`'s whole surface in both spellings, both engines and both modes, the derived graph included, before the removal. `gen-each.tsv` is gone and its rows are `gen-form.tsv`'s "THE BOUND SPELLING" section, expectations unchanged. `each_data` stays registered and unraisable, the registry being append-only. This phase is now `pack` alone (26 → 25 builtins by the registry's count). **2026-09-09: the G9 §4 list generator is RENAMED `form` → `each` ([ADR-027](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-027--the-list-generator-is-named-each-and-_--t-is-its-bound)),** the name having been freed by the retirement above. Semantics unchanged; `each(d, t)` constructs, `each(d, _ & t)` bounds, `each(d, _)` lists the members. `each_data` returns to service, `form_data` retires. The G9 design documents still say `form` and are not rewritten: they record what was decided then, and this register is the status. **The rename must not be released together with the retirement above** — between them `each` changes meaning, and a record template changes silently. |
| **2** — `filter` and `match` | M | **LANDED** | `ts/src/val/FilterFuncVal.ts` and `ts/src/val/MatchFuncVal.ts` (new), the `"filter"`/`"match"` arms of `go/func.go` with `filterFunc`/`matchFunc` in `go/generate.go`; the trial-meet helper is shared (`trialUnify` in `ts/src/val/FuncBaseVal.ts` and `go/generate.go`), and is the mechanism disjunction already uses. Both in both registries (26 → 28 builtins), arity tables, LSP completion lists and published grammars. Codes `filter_data` and `match_none` in `errcodes.tsv`. Spec: `test/spec/gen-filter.tsv` (20) and `gen-match.tsv` (25) — 45 rows at 2026-09-05 (32 at landing), every expectation from a parity probe run through both engines. Docs: "Selecting" in [`docs/reference-language.md`](../../docs/reference-language.md#selecting-filter-and-match). **Departures:** three, recorded below — two of them semantic, and both because the design's own examples cannot be evaluated under the rules it stated. |
| **3** — placeholder `_` (the parser phase) | M/L | **LANDED** | `ts/src/val/PlaceVal.ts` and `go/place.go` (new): the hole, plus the `hasPlace`/`fillPlace` walk both ports share. A bare `_` is a value keyword in both parsers (`ts/src/lang.ts`, `go/lang.go`), in both published grammars and in both LSP literal lists; a call holding a hole waits for a peer and is rebuilt with the peer in it (`FuncBaseVal.unify`/`OpBaseVal.unify`, `go/func.go`/`go/op.go`), and a placeheld operator DRIVES in `unite` because its peer is its filling rather than its constraint. Inside a generator's template `_` binds the source child (`pack`, `each`, `filter` in both ports). Code `place_pair` in `errcodes.tsv`. Spec: `test/spec/place.tsv` (41 rows at 2026-09-05; 37 at landing), including the four that pin the BREAKING CHANGE — quoted `"_"`, a longer bare word, and `_` as a key all stay text. Docs: "The placeholder `_`" in [`docs/reference-language.md`](../../docs/reference-language.md#the-placeholder-_). **Departure:** one, recorded below. **Narrowed 2026-11-10 (ruling 34):** `&` no longer fills a hole. A hole binds only inside the template of `each`, `pack` or `emit`, an `apply`'s template or a `filter`'s condition; anywhere else both engines refuse the document before evaluation as `hole_unbound` (`unboundHole` in `ts/src/val/PlaceVal.ts` and `go/place.go`), with `test/spec/place.tsv`'s fill rows re-measured to that code. |
| **4** — `\|>` sugar | S | **REMOVED** (ADR-018, 2026-08-31) | Landed as below, then removed on review: a second spelling of an ordinary call, whose loosest-binding precedence and constraint-atom carve-out cost more grammar than the reading bought. The record of the landing stands. Parse-time only, as designed: `ts/src/lang.ts` and `go/lang.go` gained one infix operator (`\|>`, LOOSEST of them all, so `a & b \|> f` pipes the whole meet) and one shared call builder each — `buildCall`, which both the `f(...)` handler and the pipe go through, so the arity check, the comma-group rule and the raw-value conversion are stated once. Code `pipe_target` in `errcodes.tsv` and the token in both published grammars, as landed; **neither survives the removal**: at 2026-09-29 `errcodes.tsv` carries no `pipe_target` and `test/spec/pipe.tsv` does not exist ([#188](https://github.com/aontu-lang/aontu/issues/188) is the record). Spec as landed: `test/spec/pipe.tsv` (24 rows), whose canon rows all showed CALLS — no Val ever holds a pipe, which is what keeps canon and the two ports' agreement about it untouched. The plan allowed dropping this phase if call nesting proved acceptable; there was no adoption evidence either way, so it landed rather than being dropped on a guess. **Departure:** one, recorded below. |
| **5** — arithmetic, aggregation and projection | L | **LANDED 2026-08-27** | The review's finding I (use-cases/REVIEW.md), and the phase G8 deliberately did not build: it PRE-REGISTERED the semantics ("Arithmetic semantics, pre-registered") and left the building to whoever came next, so that they would inherit one decision instead of making six under deadline. Ten built-ins, 28 → 38. **ARITHMETIC AS FUNCTIONS** — `add` `sub` `mul` `div` `mod` `rem` (`ts/src/val/arith.ts` + `ArithFuncVal.ts`, `go/arith.go`): `-` `*` `/` `%` stay reserved as the boundary requires, the exact ladder and R5 contagion are the tower's existing law applied to five more operations, integer division TRUNCATES TOWARD ZERO (stated once here rather than left to whichever host `/` each port calls — Go's Quo truncates and its Div FLOORS, so picking the wrong one is a silent one-off in every negative case), and `rem` and `mod` differ only in whose sign the answer follows, which is the whole reason both exist. Three refusals, each because the answer would be a value aontu cannot carry: `divide_by_zero` in every leaf including floats, `float_overflow` for a non-finite binary64 result, and `inexact_divide` for div/mod/rem over the DECIMAL leaf (one third has no finite decimal form, so the operation either rounds — the one thing that leaf exists to prevent — or refuses). **AGGREGATION** — `sum` `least` `greatest` (`AggFuncVal.ts`, `go/agg.go`) fold a finite, settled bag, `sum` through `add` so the tower's law arrives with it; named for the LATTICE's extremes rather than `min`/`max`, which are already the atoms for a BOUND. `sum([])` is 0 and `least([])` is an error: addition has an identity, comparison has none. **PROJECTION** — `pick(d, k)`, without which the aggregates cannot reach the case that motivated them, because `sum` needs a bag of NUMBERS and a model holds a bag of RECORDS. **Departures, four.** (1) THE FAMILY IS NUMERIC where `+` is polymorphic, which is what makes `add` more than a second spelling: `"500m" + "500m"` is the string "500m500m" — how a Kubernetes quantity silently becomes nonsense — and `add("500m","500m")` is a located error. Two spellings, two meanings, both kept. (2) `div`/`mod`/`rem` refuse a bigdecimal rather than implementing exact decimal division; `add`/`sub`/`mul` work the full ladder. Scaling to integers is the way out and is the money wire convention anyway. (3) NO `superior()` ARM for either family: an unresolved call could only advertise a kind once both operands were concrete scalars, and at that point it has RESOLVED, so `super()` sees the result and the arm is unreachable — written, then removed. (4) ONE new code short of the design's expectation: the integer-range refusal REUSES `inexact_integer_sum` rather than minting an `integer_overflow` beside it. The registry is a public contract and one code for one condition beats two that describe it. **A DEFECT FOUND ON THE WAY** (use-cases/BUGS.md 39): `float_overflow` is reachable through `+`, where a non-finite sum used to escape as `[aontu/internal]` in TypeScript and as Go's raw `json: unsupported value: +Inf` — no code, no site, invisible to a harness grepping `[aontu/` — with a Go CLI test PINNING the marshaller error as expected behaviour. Both ports refuse it at the operation now. Spec: `test/spec/arith.tsv` (57 rows at 2026-09-05; 59 at landing, two removed with the pipe) and `agg.tsv` (48; 44 at landing), every expectation obtained by running BOTH engines and diffing; `canon` rather than `gen` throughout, because half of what these promise is the KIND of the answer and a gen row cannot see one. Docs: "Arithmetic" and "Aggregating" in [`docs/reference-language.md`](../../docs/reference-language.md#arithmetic-add-sub-mul-div-mod-rem). |
| **6** — JSON Schema export and the money wire convention | M | **LANDED 2026-08-27** | The other half of the review's finding I (use-cases/REVIEW.md): the interop wall, which the review calls "also a language question -- the constraint algebra maps cleanly onto JSON Schema's core, and the mapping should be specified while both sides are small". **THE EXPORT** — `aontu jsonschema` (`ts/src/jsonschema.ts`, `go/jsonschema.go`), a library call, a CLI verb and an MCP tool (in the TypeScript server only — Go serves no MCP, per G7.6; this phrase read "in both ports" until 2026-09-05), emitting draft 2020-12. The mapping: `re`→`pattern`, `min`/`max`→`minimum`/`maximum`, `length`→the length keywords for the value's own type, `neq`→`not`/`enum`, a disjunction→`anyOf` (or `enum` where every member is a literal), a preference→`default`, `close()`→`additionalProperties:false`, an optional key→absent from `required`, a spread-templated list→`items` and a written list→`prefixItems`+`items:false`. Walks the UNIFIED value, not the parse tree, so what is exported is what the model MEANS. **A LOSS IS NEVER SILENT, and never replaces the schema.** `must()`, an exact numeric leaf and an unresolved residue cannot be said in JSON Schema; each is reported as a `SchemaLoss` on stderr BESIDE the schema on stdout, because a weaker schema is still a usable one and a redirect must keep the two apart. `--strict` turns the report into a refusal; `--format json` puts both in one envelope. **THE MONEY WIRE CONVENTION** — the part of finding I that asked for a convention "more than it needs new machinery", and it took none. Money crosses as a decimal STRING at a fixed scale with an optional-but-CONSTANT conversion mark (`dec?: "bigdecimal:2"`) naming the leaf and the scale: optional so a producer is never asked for it, constant so one that sends it cannot contradict it (a preference could not make that check — it is a default, so `dec:"float"` would vet clean), and exported as a `const` outside `required` so a consumer holding only the JSON Schema learns both. [`docs/how-to/carry-exact-money-over-json.md`](../../docs/how-to/carry-exact-money-over-json.md) carries it with the three details that decide a correct implementation: the sign goes OUTSIDE the `0d` prefix (`0d-12.05` is not a literal), scale is not part of the value (`0d10.50` and `0d10.5` are the same number and canon prints the shorter), and at scale 0 the point must still be written or the value lands on the `biginteger` leaf. `use-cases/10-data-model/money-wire.aontu` and `money-convert.aontu` are the executable form; gap 1 ("exact money is unreachable from plain JSON") is answered. **A DEFECT FOUND ON THE WAY** (use-cases/BUGS.md 41), by the parity probe the convention needed anyway: a `NilVal` took its PATH from the operand it blames, which decides the site correctly and the path only by accident — every conflict inside a referenced record named the RECORD, identically for every one of its fields, and a conflict against a minted operand named `$`. Fixed in both ports by taking the driving location where it EXTENDS the operand's path; the unconditional form was tried and reverted (it moves every closed-key, spread-template and `--at` finding). One case stays open in `test/spec/divergent.tsv`: a reference to a target DEEPER than the referring field leaves one stale segment in TypeScript, whose real fix is a TS twin of Go's `cloneAt`/`overlayPath`. Spec: `test/spec/jsonschema.tsv` (57 rows at 2026-09-05; 54 at landing) plus two in `vet.tsv`, every expectation obtained by running BOTH engines and diffing. |

**BEYOND THE PHASES: the member at a key, landed on 2026-11-27 as the
call `at(d, ...k)`**, which adds no phase to the table. Ruling 1 of
[the lang refinement plan](../LANG-REFINEMENT-PLAN.0.md#the-rulings)
named it, and its task C1 built it: the lookup a comprehension writes as
`teams[s.team]`, as a call G8's boundary allows. `AtFuncVal`
(`ts/src/val/AtFuncVal.ts`) and `atFunc` (`go/at.go`) step as a path
steps, a negative integer counting from the end of a list, and copy the
member as a reference does, through `liftCopy`, which `RefVal` and
`go/ref.go` now share. A miss is `no_path`, which `maybe` forgives, and
a key that is no string and no integer is `func_arg`, which
`restRefuse` (`ts/src/siggate.ts`, `go/siggate.go`) reads off the rest
slot the gate stops at. It is declared in `test/spec/signature.tsv`
(75 -> 76 builtins), named in the four grammars and both LSP completion
lists, and held by `test/spec/at.tsv` and the `-at` rows of
`test/spec/comprehension.tsv`. No code is registered. The definition is
owed: no Lean toolchain was installed where it was built. Paid the same
day: `atOf` in `spec/Aontu/Verdict.lean`, with `Decls.atRef` in
`spec/Aontu/Alias.lean` and `maybe`'s reading of it (`atMissD`), and
rows at0 to at287 of `test/spec/def-path.tsv` hold both engines to it.

**BEYOND THE PHASES: a key for each child, landed on 2026-11-27 as
`pack`'s optional third argument**, which adds no phase to the table
either. Ruling 5 of
[the lang refinement plan](../LANG-REFINEMENT-PLAN.0.md#the-rulings)
reopened the question phase 1 settled, that a generated key is the
data's and never computed, and its task C2 built the answer:
`pack(d, t, k)` puts each member's child under the string `k` answers
for it. `packMembers` and `readKey` (`ts/src/val/PackFuncVal.ts`,
`go/generate.go`) read `k` once for each member at the place its child
would take under its own key, `_` the member and `key(0)` its key, run
to a fixpoint as the admission trial runs its meet; the call waits
while any key waits, and fires once every key is a string. Anything
else is `pack_key`, whose hint gains a sentence, identical in both
ports; a refusal `k` answers, such as `at`'s `no_path`, is the call's.
The signature line in `test/spec/signature.tsv` gains `template k?:
string`, and both LSP signature helps show it. Rows:
`test/spec/gen-pack-key.tsv` (45) and the six `-pack` rows of
`test/spec/comprehension.tsv`, beside k9, k10, k11 and k14 to k16; the
`gen-pack.tsv` row that held three arguments to `func_arity` now holds
four. No code is registered. The definition is owed. Paid the same
day: `resolveD` in `spec/Aontu/Verdict.lean` reads the third argument
(`Val.segMembers`), and rows pk0 to pk107 of `test/spec/def-path.tsv`
hold both engines to it.

**BEYOND THE PHASES: a loop driven by a number, landed on 2026-11-30 as
the call `range(n)`**, which adds no phase to the table either. Rulings
10 and 11 of
[the lang refinement plan](../LANG-REFINEMENT-PLAN.0.md#the-rulings)
named it and its budget, and its task C4 built it: the
`list.Range(0, n, 1)` a comprehension loops over, as a call G8's
boundary allows. `RangeFuncVal` (`ts/src/val/RangeFuncVal.ts`) and
`rangeFunc` (`go/range.go`) answer the list of the integers from `0` up
to, and not including, `n`. A count below zero, or one the signature
gate refuses, is `func_arg`. The members every call of one evaluation
makes are counted, once for each place and count, in the state the
admission trials keep, against `trust.budget.range`, 100000 unless a
host raises it; past it the call is `range_budget`, class `budget`,
registered in `test/spec/errcodes.tsv` with its hint identical in both
ports, and the list is never cut short. Clause 2 of
[the trust contract](../../docs/trust.md#clause-2-termination) gains
the budget and the code. Go's `vet` now reads a trust profile's budgets,
as TypeScript's did, so a raised budget holds in both. It is declared
in `test/spec/signature.tsv` (76 -> 77 builtins), named in the four
grammars and both LSP completion lists, and held by `test/spec/range.tsv`
(49 rows), three `budget-range-*` rows of `test/spec/budget.tsv` and the
`-range` rows of `test/spec/comprehension.tsv` beside k30 to k32, k35
and k36. The definition is owed.

**BEYOND THE PHASES: the member of an enclosing generator, landed on
2026-12-03 as the call `outer(up?)`**, which adds no phase to the table
either. Rulings 12 and 13 of
[the lang refinement plan](../LANG-REFINEMENT-PLAN.0.md#the-rulings)
answered G8's open question with it, and its task C5 built it: the
outer loop variable of a nested comprehension. `fillPlace`
(`ts/src/val/PlaceVal.ts`, `go/place.go`) now walks a nested
generator's template one level further in, filling `_` at its own level
and an `outer(n)` written n levels in, so each level is filled by the
generator whose member it names; `looseIn` counts the same levels, so an
`outer(n)` outside n + 1 binding constructs is `hole_unbound`, as an
unbound `_` is, as is a named `emit` table whose `outer()` counts past
the table's own generators. A count not written as an integer of no
sign is refused as `func_arg` where it is written, before any fill, and
a call that resolves unfilled is refused, never a panic (`OuterFuncVal`,
`ts/src/val/OuterFuncVal.ts`; `outerFunc`, `go/place.go`). It is
declared in `test/spec/signature.tsv` (77 -> 78 builtins), named in the
four grammars and both LSP completion lists, and held by
`test/spec/outer.tsv` (49 rows) and the `-outer` rows of
`test/spec/comprehension.tsv` beside k7, k8 and k12. The definition is
owed.

**BEYOND THE PHASES: a position as an integer, landed on 2026-12-03 as
the call `index(up?)`**, which adds no phase to the table either.
Ruling 9 of
[the lang refinement plan](../LANG-REFINEMENT-PLAN.0.md#the-rulings)
named it, and its task C3 built it: the `i` of a comprehension's
`for i, x in xs`, read as G8's keying allows, since it keys nothing.
`IndexFuncVal` (`ts/src/val/IndexFuncVal.ts`, a `KeyFuncVal` reading
the level as `key` does) and `indexFunc` (`go/index.go`, beside
`keyFunc` and the `keyLevel` both now share) answer what `key(up)`
answers, as an integer, where that level is a list's position. A level
that is a map's key, a key written in digits of a map written or
generated included, and a level past the top of the path, are
`index_not_position`, class `conflict`, registered in
`test/spec/errcodes.tsv` with its hint identical in both ports; an `up`
the signature gate refuses is `func_arg`. It is declared in
`test/spec/signature.tsv` (77 -> 78 builtins), named in the four
grammars and both LSP completion lists, and held by
`test/spec/index.tsv` (61 rows), five rows of `test/spec/gen-emit.tsv`
and `routes-k34-index`, `routes-c3-hosts` and `routes-c3-hosts-index`
of `test/spec/comprehension.tsv`. The definition is owed.

**Departures and discoveries recorded by G8.1.**

1. **The template is CLONED per destination, never shared.** A spread
   may share a template that holds nothing path-dependent
   (`MapVal.spreadClone`), because a spread CONSTRAINS a child that
   already exists; a generator's template IS the child, and a child is
   a position. Sharing left every generated child pointing at the
   template's own parse-time location — visible as the site an error
   inside a generated child reports (`$.o.NaN` rather than `$.o.0`).
2. **`key()` under a call needed a rule, and the two ports needed
   DIFFERENT tests for it.** A `key()` the bag walk reaches directly is
   re-pathed by its own residuation clone every pass; one nested inside
   a function or operator ARGUMENT is never reached that way, so it
   answered for the position the template was WRITTEN at — which is the
   one position a template is never used at, and which made
   `"acme/" + key() + ":1.4.2"` (the design's own flagship line) answer
   the same wrong name for every generated child. Both ports now prefer
   the DRIVING position, and neither could use the other's test for
   when to: TypeScript's parse-time path for a function argument
   carries a segment that is not a key at all, so it asks whether the
   stored path IS a position; Go's carries the call's own path, so it
   asks whether the driver is DEEPER than anything the value has been
   placed at. Same answers, pinned by `gen-key.tsv`; recorded in
   DIVERGENCE.md.
3. **The Go port's path-dependence walk was missing operators.**
   `computePathFunc` (`go/mapval.go`) had no `*PlusOpVal` arm, while
   the TypeScript getter walks any array peg and therefore sees
   through one. A template holding `"x" + key()` was classified
   path-INdependent and shared, so every destination got the FIRST
   one's key. A generator's template is the first place that
   difference reaches the OUTPUT rather than a canon, which is how it
   surfaced.
4. **The comma group is expanded for a NAMED SET of functions.** Both
   parsers expanded a multi-argument call's comma group back into
   separate arguments for `deprecate` alone, by name. `pack` and
   `each` need the same, and the constraint atoms must NOT have it
   (`neq(1,2)` is one argument list, not two positions), so the test
   is now a set — `positionalArgFuncs` / `POSITIONAL_ARG_FUNCS` — in
   both ports rather than a name comparison.

**No longer reproduces** (re-probed 2026-09-05; the mechanism is ADR-006's, which BUGS.md §36 records as fixed on 2026-08-26, though no record names this spelling): both CLIs generate
`{"b":{"n":"xb"},"c":{"n":"xc"}}` for `a:{&:{n:"x"+key()},b:{},c:{}}`
(re-probed 2026-09-05), though no shared row pins it yet. One thing this
phase did NOT fix at the time, found while landing it and left
recorded rather than silently carried: **`"x" + key()` inside a `&:`
spread template does not resolve** (`mapval_spread_required`). It
predates the staging rule — verified against the tree as it stood
before G8 phase 0 (a pre-#68 branch commit whose hash was squashed
away) — and is a separate defect in how a bag decides it is
done while an operator inside a spread-applied child still holds a
residuating argument. `pack` and `each` are unaffected, which is why
this phase does not carry the fix.

**Departures recorded by G8.2.**

1. **`filter` selects by ALREADY SATISFIES, not by unifiability.** The
   design says "children of `data` that unify with `cond` are kept",
   and under that rule its own example — `filter($.services,
   {debug:true})` — keeps every service: a map is OPEN, so a service
   with no `debug` key unifies with `{debug:true}` perfectly well by
   gaining it. A filter that keeps everything that could be made to
   match keeps everything. What landed keeps a child when the meet
   CHANGES NOTHING (it succeeds and its answer is the child), which is
   the same question `subsume` asks, answered locally by canon
   equality. `gen-filter.tsv`'s first row is the case that settles it.
2. **`match` answers with the RESULT, not with `v & p & r`.** Under
   the design's rule every arm whose result is not itself a `v` is a
   contradiction — including the design's own example, whose scrutinee
   is a string and whose results are maps, and which therefore cannot
   be evaluated at all. A match MAPS a value to another value; a
   document that wants the scrutinee kept can say so, the scrutinee
   being a value it can name.
3. **Go's staged arguments are COPY-ON-WRITE.** A clone shares its
   arguments with the value it was cloned from — deliberately, for the
   sharing the `move()` ghost cases depend on — so driving an argument
   in place wrote it into every sibling clone as well. A generator's
   template, cloned once per destination, is exactly a set of siblings
   that must answer differently: `pack($.n, {t: match(key(), …)})`
   gave every child the FIRST child's answer. Each staged func now
   takes ownership of its argument list the first time it advances
   one. TypeScript needed no equivalent (its clone hands out a fresh
   arg array), which is the sort of asymmetry the shared rows exist to
   catch — `gen-match.tsv:match-inside-pack` is the row that caught it.

**Departure recorded by G8.3.**

1. **`filter`'s CONDITION is a template, not a driven argument.** The
   phase-2 implementation drove both of filter's arguments to done
   before firing, which is right for the data and wrong for the
   condition: a condition is tested against each child AT THAT CHILD'S
   POSITION, so it may hold a `_` (the child it is being tested
   against) or a relative reference, and neither has an answer at the
   call site. Driving it there froze both — `filter($.l, _)` could not
   resolve at all. The condition is now left standing and cloned per
   child, exactly as `pack`'s and `each`'s templates are. Found by the
   placeholder: the `_`-in-a-condition binding phase 2 wrote was
   unreachable until this changed, which is what the coverage floor is
   for.

**Departure recorded by G8.4.**

1. **A constraint atom that BUILT cannot be piped into.** The design
   said only that the piped value becomes the first argument. Rebuilding
   the call from the value the parser produced works for a function and
   for a call the arity check refused (which carries what it was written
   as), but not for a constraint atom that succeeded: an atom folds into
   a RESIDUAL at construction, and the Go port's residual keeps no atom
   name to rebuild from. Rather than let one port support `1 |>
   neq(2,3)` and the other not, both refuse it — and the refusal is
   defensible on its own terms, because an atom with a complete argument
   list is a residual rather than a call waiting for a subject, and
   `1 & neq(2,3)` is what that document meant. Pinned as
   `pipe.tsv:pipe-into-built-atom` while the operator existed; the
   file went with the removal, and no row pins it at 2026-09-29.



## G9 — declarative transformation

Opened 2026-08-30, after G1–G8 landed. Design is
[g9-transformation.md](g9-transformation.md); forms (a) and (b) — the
host program and the Jostraca path — are
[sketch/GENERATION-FORMS.0.md](../GENERATION-FORMS.0.md).
**Phases 0, 1, 2, 3, 6, 7 and 9 have landed; phases 4, 5 and 8 are
retired.** Phases 5 and 8 went under
[ADR-023](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-023--g9-completes-at-the-renderer-the-reflection-sidecar-the-jostraca-bridge-and-string-interpolation-are-retired)
on 2026-09-05, an entry itself retired on 2026-09-11 — phase 7 was
retired with them and has since landed — and phase 4 went under
[ADR-038](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-038--the-component-tree-is-the-only-output-road-and-aontu-knows-no-languages)
on 2026-09-14. The rest of the
document is a design proposal, not a commitment. The corpus the design asks
for before its later phases are committed to now exists —
[use-cases/15-code-generation](../../use-cases/15-code-generation)
(#100) — but a corpus is evidence, not a phase, and no row below
cites it as a deliverable.

Baseline at drafting, for protocol rule 5: `ls test/spec/*.tsv | wc -l`
= **97**, `awk -F'\t' 'NF>2 && $0 !~ /^#/' test/spec/*.tsv | wc -l` =
**3755** (both re-derived 2026-08-30). At **2026-09-04** the same two
commands give **105** and **4485** (the second figure read 4482 for a
day; re-derived 2026-09-05).

**The plan was re-based on 2026-09-04** and the design carries the
re-basing as its own dated amendment, which is authoritative for the
plan where it contradicts the eight phases: phase 0 splits (its two
open items share nothing but a number), phase 1 was re-verified
implementable with no edits, and four places where the design text no
longer matches the tree are named. Two facts moved underneath it.
**ADR-014 voids phase 0 item 3** — it refused an `id()` naming its own
ancestor, and the mark is gone, which also removes the only true
`peg` cycle the `walk` totality argument had to close, so that
argument now holds by construction. And **phase 2's landing changed
phase 0 item 4 from a deferred tidy-up into the plan's most urgent
item**: `join` folds a `hide`-marked child into the text it returns,
in both ports, and `join` is the documented way to assemble a
generated file, so the mark whose purpose is keeping a value out of
output no longer does ([BUGS.md §79](../../use-cases/BUGS.md), with a
repro).

**A second amendment the same day** takes two owner corrections. The
vocabulary is renamed `@"aontu:code"` per
[MODELS.0.md](../MODELS.0.md), which makes **phase 1 depend on
that note's M0** — the `aontu:` resolver leg — and brings the model
conventions with it (lower-case alias names, a `fmt`-clean and
lint-clean source, the no-shared-alias-name gate). And the fragment
algebra that [§3](g9-transformation.md) specifies for the renderer —
`line`, `blank`, `raw`, depth — is **absent from the vocabulary**, so
a transform cannot reach it and any language the declaration shapes do
not fit is reachable only as an opaque blob. The amendment adds a
flat, depth-tagged fragment node (flat because the nesting spelling
hits the recursion hazard the container types were capped for —
VERIFIED, even a valid instance refuses), which makes the declaration
vocabulary a lowering onto it rather than the only path.

**A third amendment, 2026-09-04**, moves the rule layer out of the gap
document and into two design notes, on the pattern
[GENERATION-FORMS.0.md](../GENERATION-FORMS.0.md) already set:
[EMIT.0.md](../EMIT.0.md) (`emit(select, table)` — the table as
data, the flat result, no `mode`, selector resolution, and the four
engine facts that make the dispatch a builtin) and
[TEMPLATE.0.md](../TEMPLATE.0.md) (the target-syntax surface —
the `//-` marker, `replace` in place of an inline hole, the two static
checks, `esc`/`usc` and escape-by-default, the per-line quote,
whitespace control). What prompted them: four prototypes of a generator
for a production backend's twelve Lambda handlers were built and **none
contained an apply-templates**. The fifth does, and reproduces all
twelve byte-identically. **Phase 6 is re-scoped** to ship `emit` rather
than `walk(data, tmpl)`, and gains a second acceptance case — a
recursive rule set, the one case no amount of user-space work reaches.
The surface follows it as a new phase. Go refuses the expansion the
notes were verified through, on
[BUGS.md §63](../../use-cases/BUGS.md).

**A fourth amendment, 2026-09-05**, is the plan for what remains:
[RENDER.0.md](../RENDER.0.md), with `aontu render` as the
spine. It re-cuts phases 1, 4 and 6 into eight steps around the verb
(the `aontu:` resolver leg split from MODELS M0's rename; the
vocabulary with the fragment nodes and a bare-string piece; the `join`
mark fix, BUGS §79; the fragment fold with a two-field `text` profile;
the verb, its MCP tool and the migrated use case 15; the declaration
lowering with the TypeScript and Go profiles; `replace`/`esc` in `emit`
and `form`; provenance and coverage), numbers the template surface as
**phase 9**, and recommended that phases 5, 7 and 8 leave the critical
path. **The owner decided on 2026-09-05**: all three are retired
([ADR-023](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-023--g9-completes-at-the-renderer-the-reflection-sidecar-the-jostraca-bridge-and-string-interpolation-are-retired);
phase 7 came back on 2026-09-11 and that entry is now retired),
and the release is cut only after the plan's validation system —
`test/system/rb-solar`, a Rails implementation of the solardemo API
rendered by `aontu render` (RENDER.0.md §10) — passes. G9 therefore
completes at RENDER P8, **which landed on 2026-09-06**: every phase
below is LANDED or RETIRED, phase 0 last, on 2026-10-09, when the one
defect left against it was fixed. (Three remained when this line was
written; §60 and §63 were fixed on 2026-09-07, and §57, a recursive
spread conjoined with a map, on 2026-10-09.)

**THE VALIDATION SYSTEM PASSES, 2026-09-06.** `test/system/rb-solar/`
is a Ruby on Rails 8 implementation of the reference Solar System API
and a human UI over the same data, generated from one `model.aontu` by
nine generators, and `check.sh` is eleven checks green — including the
reference repository's OWN `validate.ts`, unmodified, all twenty of its
tests, against the booted app. What is hand-written is only what the
model does not decide. Every render phase is exercised by it: P3 and P4
render the fragment units a Rails file is made of, P6's `replace`/`esc`
and `form` are what a controller and a migration need, P7's coverage
names what the model states and nothing reads, and P8 is how eight of
the nine generators are written — seven Ruby files that `ruby -c`
parses, and a Mermaid diagram.

It found four things, which is what it exists for:
[BUGS.md §88](../../use-cases/BUGS.md) (an `emit` rule's `match` admits
a node the key is ABSENT from, where `filter` refuses it — twice, as a
migration with no columns and a diagram marking every column a foreign
key, neither reported), [§89](../../use-cases/BUGS.md) (a relative
reference does not resolve inside a call's argument in a body,
silently), that a placeholder inherits the target's lexical rules
(`def METHOD(ARGS)` is a Ruby syntax error, so the generator stopped
being a valid Ruby file), and that **`--coverage` measures one
document's reads** — a model read by nine generators has no single
coverage report, and the measure that means anything is the
intersection. It also retired one of its own planned legs: the Ruby
SDK's live tests pass with the server turned off, so the SDK leg is the
SDK's real client with assertions that fail.

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **0** — the gating defects | S | **LANDED 2026-10-09** (re-probed 2026-09-04; see the design's amendment — item 3 is VOID under ADR-014; item 4 LANDED 2026-09-06 as RENDER P2) | Six defects found while surveying for this capability and recorded in [use-cases/BUGS.md](../../use-cases/BUGS.md) §57–§62, each with a minimal repro under `use-cases/repros/`. **Five are fixed**, in both ports and pinned by shared rows: §58 `id()` naming its own descendant, which crashed both engines on the host stack (that fix and its `test/spec/id.tsv` pin are since SUPERSEDED by ADR-014: `id()` is removed, and no document can ask for the shape); and the three ADR-001 parity breaks — §59 `vet --at` losing `%alias` references in Go, §61 Go's `trialUnify` never setting `ctx.trial` so `match`/`filter` answered differently, §62 `pick` ordering an astral-keyed map by UTF-16 code units in TypeScript. The last two are in the primitives this design depends on for selection and for line order. **Item 4 is FIXED 2026-09-06, as RENDER.0.md P2**: [BUGS.md §79](../../use-cases/BUGS.md) (`join` folds a hidden value into its text) is closed in both ports by one member enumeration shared by every verb that reads a bag — `each`, `emit`, `filter`, `pack`, `pick`, `join` and the aggregates — pinned by `gen-join.tsv` and a row in each verb's file. **§60 is FIXED 2026-09-07, in both ports**: the hash form rendered an expanded alias reference through `RefVal.canon`, which is PLAIN canon, so `close()` and the `type`/`hide` marks were dropped at every alias spread template — while the alias filter had already erased the declaration that carried them. `%A = close({n:string})` and `%A = {n:string}` used as `box: [&: %A]` were ONE hash while refusing and admitting the same document. Both renderers now recurse into the expansion with the inherited marks (`ts/src/hcanon.ts`, `go/hcanon.go`); pinned by 14 rows in `test/spec/alias.tsv`, including each longhand twin the pin must match and the two meanings behind the closed/open pair. The engine's own `aontu:code` vocabulary carried **139** `close()` wrappers in its hash form before the fix and **592** after, so `aontu-code.tsv:shapes-hash` — the row that exists to stop that vocabulary drifting — was pinning it with its closedness erased; the row is re-derived from both engines. **§63 is FIXED 2026-09-07** — the amendment's item 2, and it was not what the entry said it was. Not `hide`, not the spread, not a staged producer: **a pending mark wrapper is transparent to the reference walk, and the Go arm implementing that admitted a MAP argument only.** The two-line repro has no spread and no staging in it — `rows: hide([{n: "a", o: .n}])` answered `[{"n":"a","o":"a"}]` in TypeScript and stayed `hide([{"n":"a","o":.n}])` in Go, because `.n` walks `[rows, 0, n]`, the walk reached the wrapper at `rows` and could not take the `0` through it. The list then never settled, so the wrapper never settled, so the reference never resolved: the deadlock the arm exists to break. TypeScript's twin has always tested `peg[0].isMap || peg[0].isList`, and `markedChild` beside it (added for #164) has taken both since it was written; the Go arm now does too. The `each`/`pick` half of the entry closed on its own with RENDER P2 and now agrees. Eight rows in `test/spec/marks.tsv`, including the staged-then-picked pipeline the defect was found by. **One remained** — §57, a recursive spread conjoined with a map, non-terminating in both ports — diagnosed to the mechanism, with one fix attempt reverted for holding in TypeScript only. **2026-09-07: the design's SECOND termination bound is live in both ports for the first time.** `RecurseVal.xc` read 0 at every expansion because `bumpRecurse` looked for residuals and a freshly cloned level holds the definition's references UNRESOLVED — the reading `containsRecurseOf` two functions away already takes ("a raw reference to the target IS the recursion, minted or not"). The seed now rides on `RefVal.rxc`, the two mint sites read it and the clone carries it; the healthy document charges 0, 1, 2, one per data level, which is the invariant. Pinned per port, `xc` having no CLI-observable behaviour to write a shared row against. **The bound is still inoperative**, and that is the newly precise part: it gates on `ctx.budget.depth`, the same constant `unify_cycle` uses for the unify call stack, which necessarily goes deeper — so `unify_cycle` always fires first, measured at 3, 6, 20 and the 1000 default. Giving bound 2 a constant of its own is a change to a spec-visible trust number (`budget.tsv`, `docs/trust.md`), not a defect fix, and would only make the runaway REFUSE rather than converge. Convergence still needs the rule the entry states: structure the residual's own template contributed is not a data level and must not license an expansion. **§57 is FIXED 2026-10-09, in both ports, and the phase lands with it** ([BUGS.md §57](../../use-cases/BUGS.md)). The convergence came from a narrower rule than that one: a list's spread meets each element once. Two lists whose spreads print alike met the spreads themselves, and `%T & {}` met as a spread is the residual meeting the `{}` beside it, the expansion at a path no data reaches; an element a list took from its peer was not marked once it met the spread, so each later meet of the list met it again. Every spelling in the entry answers at once, `& {tag: X}` reaches every recursive node, and nine rows in `test/spec/recursion.tsv` pin it beside the meta-schema's shape that found it (G12 phase 16). Bound 2 stays inoperative, as recorded above; the fix does not lean on it. |
| **1** — the vocabulary as a bundled schema | S | **LANDED 2026-09-06; AMENDED 2026-09-14** | `@"aontu:code"` and `@"aontu:profile"`, bundled in `ts/src/std.ts` and `go/std.go` (the same bytes, held in `String.raw` and a raw string so the regexes' backslashes reach the parser), served by the `aontu:` resolver leg that landed with them — MODELS.0.md M0's leg, SPLIT from its rename (RENDER.0.md P0): an `aontu:` name resolves from the engine's table and nowhere else, a name it does not serve is refused naming the set (`source not found: aontu:nope (the language-supplied models are aontu:code, aontu:profile)`), denied under `none`, recorded under `std`. `test/spec/aontu-scheme.tsv` (4 rows), `test/spec/aontu-code.tsv` (21 rows: the served root, a hash over a document referencing every alias so the bodies are pinned — a hash and not a canon, because canon spells an alias template as the value it names (alias.tsv `alias-in-spread-*`, landed with this phase) and the vocabulary's canon is the whole schema written out, a unit, the fragment rows the second amendment named — a valid fragment, a line whose piece carries a terminator refused at the node, `at` below and above its bound, a raw at `reindent: false`, a `ref` inline — the declaration kinds, and the five spelling rules), `test/spec/aontu-profile.tsv` (8 rows); every expectation from both engines. **Three departures from the design text, each recorded in RENDER.0.md §9:** the `code` root is NOT `type()`-marked, because `render` reads the instance through `generate()` and a `type()`-marked subtree does not generate (VERIFIED, both ports — `get $.code` answered `null`), so an includer that writes no units generates `code: {units: []}`; a bare string is a piece, a line at depth 0 (RENDER D2); and the profile vocabulary spells `childPrec` and `str` where the design wrote `child_prec` and `string`, the first for `--lint`'s key-case rule and the second because `string` is a kind and cannot be a bare key. Both models are `fmt`-clean and lint-clean, asserted by a test in each port (MODELS.0.md D4, ahead of M1). One divergence found and filed rather than hidden: a refusal two disjunctions deep reports `|:trial-nil` in TypeScript and `empty` in Go ([BUGS.md §80](../../use-cases/BUGS.md)); the row pins the path. **2026-09-11: both models MOVED OUT of the ports ([ADR-036](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-036--a-bundled-model-is-a-file-in-aontu-not-a-string-in-each-port)).** `ts/src/std.ts` and `go/std.go` are deleted, and with them the `String.raw`/raw-string device this row records: `aontu/code/code.aontu` and `aontu/profile/profile.aontu` are ordinary files, so a regex's backslashes are just bytes on disk. `make aontu` inlines them into `ts/src/aontumodel.ts` and into `go/aontumodel/` + `go/aontumodel.go` (`//go:embed`), and each port asserts the copy is byte-identical with the tree. Recorded under the capability `aontu`, not `std`. **2026-09-11: the vocabulary moved under `aontu:render` and profiles land at `$.aontu.render.Lang`.** `aontu:profile` is `aontu:render` and `aontu:lang/<l>` is `aontu:render/lang/<l>`: a module named for a language landed at `$.aontu.Profile`, and the schema that describes it sat in a module of its own -- both now sit under the verb that reads them. `$.aontu.render.Profile` names the schema with `type()`, so naming it neither generates it nor asks a document to fill it, and `$.aontu.render.Lang` is where an instance lands, bundled or passed as `--profile`. Breaking, and cheap while the vocabulary is EXPERIMENTAL; the hash and generates rows in `aontu-profile.tsv` are re-pinned from both engines. The models are also held to [ADR-032](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-032--code-comments-are-sparse-and-terse-intent-lives-in-names-requirements-live-in-documents) now -- the comment gate reads `aontu/**/*.aontu` -- and `aontu:system`'s two ABNF grammars are backtick strings, byte-identical so the canon and hash pins are unmoved. **AMENDED 2026-09-14 by [ADR-038](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-038--the-component-tree-is-the-only-output-road-and-aontu-knows-no-languages), and the amendment is a REMOVAL.** `aontu:code` is gone entirely, both copies, with the units and the declaration schema it held. The profile half survives, renamed out of the verb that read it: `aontu:profile`, with the two profiles that never had a lowering at `aontu:lang/text` and `aontu:lang/markdown`, and an instance at `$.aontu.Lang`. It is a language declared as data and nothing more — `lang`, `indent`, `comment`, `template` — and `lowering`, `str`, `ident`, `types` and `banner` are refused as unknown keys, which five of the fourteen rows in `test/spec/aontu-profile.tsv` pin. The readers are `template --profile` and `fmt --profile`, which this change does not otherwise touch; `aontu:render` and its four profiles are deleted. |
| **2** — `join` | S | **LANDED** | `JoinFuncVal` (ts/src/val/AggFuncVal.ts) and `joinBag` (go/agg.go), registered in both tables, both grammars' `name` rule and both LSP lists; `test/spec/gen-join.tsv`, **47 rows executed by both runners**; `errcodes.tsv` +1 (`join_member`, conflict). The design's acceptance case holds: `join([8080,443],"-")` is `"8080-443"` in both ports, an unfired call canons as its call and reparses, and the lark literal check is green after the three missing names were added. **Landed as designed, with three things worth recording.** (1) The `+` fold is not a figure of speech: `plusText` was extracted from `PlusOpVal` and `primStr` was already exported in Go, so the fold and the operator SHARE a renderer and cannot drift into two answers to "how does a number become text". (2) **`join` is the first builtin that is both STAGED and DEFERS its resolution**, and that combination needed a `make` override its `AggFuncVal` siblings do not have — without it TypeScript raised `func:join` where Go residuated, on `join($.m,",")` with `m: [string]`. Found by running both engines, not by either test suite. (3) **The ADR-002 gate found dead code that probing then confirmed**: a nil-member guard, written by analogy with `sum`, is unreachable in `join` and was removed in both ports rather than excused. `sum` folds with `arith`, which MINTS a nil part-way through; `join` folds already-unified values, and a nil among a list's elements collapses the list before the call resolves — `join([least([])],",")` reports `aggregate_empty` at the member's own path and never reaches the fold. (4) The separator is a STRING, refused as `invalid-arg` otherwise, though `+` would render a number perfectly well: it is the parameter naming the text between members rather than a member, `pick`'s key draws the same line, and loosening later breaks no document while tightening would. **Item 4 of phase 0 is NOT a prerequisite and did not land here**: `join` reuses `bagChildren`, so it treats `hide`-marked and unfilled optional children exactly as `each` and `pick` do today, and phase 0 will change all four together rather than leaving `join` alone in a new behaviour. **Downstream:** [use-cases/15-code-generation](../../use-cases/15-code-generation) changed shape — its transforms now compute the whole FILE rather than its lines, the six-line Python fold in `check.sh` is gone, and the check that proved the gap (the SQL golden REFUSED by a real parser for a trailing comma) is inverted: the SQL now parses and `check.sh` opens it in SQLite and asserts the tables and columns exist. |
| **3** — `form`, the order-preserving map | S/M | **LANDED 2026-09-06** | **Landed as RENDER.0.md P6, in both ports**: `ts/src/val/FormFuncVal.ts` and `formFunc` in `go/generate.go`. `form(data, tmpl)` makes one list element per child of its data, being the template instantiated at that position with `_` bound to the source child — it REPLACES where `each` meets, the construction where `each` is the bound (G9 §4) — in the data's order through the one member helper `each` reads by (source order for a list, sorted-key order for a map; a hidden child and an unfilled optional skipped), which is the order `pick(pack(…))` loses. It joins `boundArgStart` and the staged set in both ports, so a `_` inside its template is its own and an enclosing generator's is not — the nesting rows in `test/spec/gen-form.tsv` (25 rows: the element is the template, order kept where `pack` re-sorts, the skips, `key()` at the element, form in each, in pack, in an emit body, of form, of each, of filter, the unfired canon, `form_data`). Declared in `signature.tsv` as `form(d: map\|list, template t: any) : list`; one code, since the arity gate refuses a call without a template. The name-derivation chain closes: `join(form(split("a-b-c", "-"), upper(_)), "")` is `"ABC"`, and use case 17's `index.ts` spells `INDEX_BUILD` with it. **RENAMED `each`, 2026-09-09, by [ADR-027](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-027--the-list-generator-is-named-each-and-_--t-is-its-bound)** — so every pin in this row is spelled its landing name and none of them resolves: read `ts/src/val/EachFuncVal.ts` for `FormFuncVal.ts`, `eachFunc` in `go/generate.go` for `formFunc`, `test/spec/gen-each.tsv` for `gen-form.tsv`, `each(d: map\|list, template t: any) : list` in `signature.tsv` for the `form` declaration, and `each_data` for `form_data` (both codes stay registered; errcodes.tsv is append-only). Nothing about the function changed but its name: [ADR-026](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-026--each-is-retired-form-carries-the-bound) had retired the meet-only `each` three days earlier, freeing the natural name, and the template now says which job the call does — `each(d, t)` replaces, `each(d, _ & t)` meets. Reference: [`each`, the order-preserving map](../../docs/reference-language.md#each-the-order-preserving-map). |
| **4** — the renderer core and the first two profiles | M | **RETIRED 2026-09-14 ([ADR-038](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-038--the-component-tree-is-the-only-output-road-and-aontu-knows-no-languages))** | **The declaration lowering and the TypeScript and Go profiles landed on 2026-09-06 as RENDER.0.md P5, in both ports, and the row is complete**: `ts/src/lower.ts` and `go/lower.go`, function for function — the ASCII word splitter and the case styles (as-is, camel, pascal, snake, screaming, kebab) per role, the per-profile acronym set (`ledgerId` is `LedgerID` in Go and `ledgerId` in TypeScript), the reserved-word rename with its tier-1 loss, the per-code-point string escaper (P3's, deferred to here), the `prec`/`childPrec` type expression, the header (the banner from `code.source`, `package`, the imports — TypeScript's derived from the `ref`s into other units) and the six declaration kinds in each family, selected by the profile's `lowering`. **`aontu:lang/typescript`** and **`aontu:lang/go`** are bundled beside `aontu:lang/text` (the model set is five, and `aontu-scheme.tsv`'s refusal names all five), each pinned by hash and generated form in `aontu-profile.tsv`; `render.tsv` +50 (87 rows: every case style, the acronym override, the reserved words, string escaping by tab, quote, backslash, control and astral code point, every declaration kind in each profile, the header forms and the Go losses), every expectation from both engines. Acceptance met: G9's worked examples 1 and 2 render byte-for-byte from both ports — `use-cases/10-data-model/xf-domain.aontu` (the schema as one TypeScript unit) and `xf-order.aontu` (the same walk as TypeScript and as Go), held by `render --check` in the case's `check.sh` for both ports — and every `range` in the Go renderer is over a slice, a sorted key list or a map being copied. Departures in RENDER.0.md §9 items 20–26, the first of which rests on a defect: a schema walk cannot see an optional key ([BUGS.md §86](../../use-cases/BUGS.md)), so the acceptance transform states optionality as data. Found and filed beside it: [BUGS.md §87](../../use-cases/BUGS.md), a refusal site in the vocabulary whose alias references TypeScript spells out and Go names, which is why the lowering's rows reach it through admitted instances only. **The renderer core landed on 2026-09-06 as RENDER.0.md P3, in both ports**: `render(src, opts)` and `renderValue(instance, opts)` in `ts/src/render.ts` (exported from the barrel) and `Render`/`RenderValue` in `go/render.go` — evaluate, anchor, vet the settled value against `aontu:code`, generate the keyed meet, fold. The fold is the second amendment's flat fragment algebra: line, blank, raw (re-indented or verbatim), the bare string piece, the reference inline; the `text` escape verbatim; D3's no-trim; D7's three tiers with `strict` refusing tier 3. Profile selection per D5 with the one bundled profile, **`aontu:lang/text`** (`test/spec/aontu-profile.tsv`, hash and generated form), and a caller-supplied or inline profile merged over it. `test/spec/render.tsv` (35 rows, a new `render` mode in both runners); five codes (`render_path`, `render_lang`, `render_profile`, `render_strict`, `render_unit`), each with a row. Acceptance met: the amendment's Python class renders byte-identically from both ports. Departures in RENDER.0.md §9 items 14–16 (the vet reads the settled value; the escaper waits for P5; two codes beyond the three planned). The verb followed the same day as P4 (row 6), and the profiles with the lowering as P5, above. **The four string builtins landed on 2026-09-04, with phase 6 (#148), in both ports** — `ts/src/val/StrFuncVal.ts` and `ts/src/escape.ts`; the `esc`/`usc`/`rep`/`split` arms of `go/func.go` — declared in `test/spec/signature.tsv` and pinned by `test/spec/str.tsv` (99 rows, executed by both runners; `esc("o'brien")`, `split("x,y",",")` and `rep("abc","b","B")` answer identically from both CLIs). This row still read NOT STARTED a day after they landed: protocol rule 1 failing in the direction the G9.0 note describes, work landing under a heading that does not name the phase it discharges. As designed and now landed (P3): a fragment entry point plus the `aontu:lang/text` profile, which is the executable form of "a new language is data"; the fold reads a piece's `at` where the design counted recursion depth. The `render` verb landed on 2026-09-06 as RENDER P4 (row 6), and the Go and TypeScript profiles as RENDER P5, above. Plus the three string builtins of [TEMPLATE.0.md](../TEMPLATE.0.md) — `esc(src, variant?)` (escaping is ON for a `replace` value, with `esc:` an optional key naming the variant), its left inverse `usc`, `rep(src, re, sub)` over `re()`'s own portable subset, and `split(src, sep)` — which have no renderer coupling and may land earlier; without them a hand-spelled literal generates broken code, VERIFIED (`tsc` rejects an unescaped `o'brien` with nine errors, and accepts the escaped form). **2026-09-11: the bundled profiles are `aontu:render/lang/<l>` and land at `$.aontu.render.Lang`** (see G9 phase 1 for the move and its reason). **REMOVED 2026-09-14 by [ADR-038](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-038--the-component-tree-is-the-only-output-road-and-aontu-knows-no-languages).** `ts/src/render.ts`, `go/render.go`, `ts/src/lower.ts`, `go/lower.go`, `ts/src/val/LowerDeclsFuncVal.ts`, `go/lowerdecls.go`, the two lowering profiles, `test/spec/render.tsv`, `aontu-code.tsv` and `lowerdecls.tsv`, and both ports' render tests. A generator writes target text; aontu holds no acronym set, no reserved-word table, no case rule and no type expression. What survives of the lowering is the CASING, because `nom` uses it: `ts/src/casing.ts` and `go/casing.go` are `splitWords`, `lowerASCII`, `upperASCII`, `capitalise` and `caseName`, and nothing else. The five `render_*` codes stay registered with their classes and hints, codes being append-only. |
| **5** — the reflection sidecar | M | **RETIRED 2026-09-05 ([ADR-023](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-023--g9-completes-at-the-renderer-the-reflection-sidecar-the-jostraca-bridge-and-string-interpolation-are-retired), itself RETIRED 2026-09-11; this retirement stands on the evidence below and not on that entry)** | Nothing was built. The view forms (a), (b) and (c) were to share is not needed by `render`, which consumes `generate()` output by design; a transform states its schema facts as data and the vocabulary vets them; ADR-001's parity covers the language and the verbs, not an embedding surface, so forms (a) and (b) stay what [GENERATION-FORMS.0.md §2](../GENERATION-FORMS.0.md) found them to be and `DIVERGENCE.md` says so (entry lands with RENDER P4). |
| **6** — `emit`, the manifest, and the verb | M | **LANDED 2026-09-06; AMENDED 2026-09-14** | **`emit(select, table)` landed in both ports on 2026-09-04; the manifest — the unit list of `aontu:code`, [RENDER.0.md](../RENDER.0.md) D4 — with RENDER P1 and P3; and the `aontu render` verb on 2026-09-06 as RENDER P4**, in both CLIs (`ts/src/cli.ts` `runRender`, `go/cmd/aontu/render.go`) with the `render` MCP tool (TypeScript, which is where the server is): `--stdout` one unit, `--out` every unit below a realpath-confined directory or nothing, `--check` the CI form, `--profile <file>` through `renderProfile`/`RenderProfile`, exit codes as `jsonschema`'s; `docs/trust.md` records the write confinement and each port has a test that the renderer source reaches neither the filesystem nor a process. **Acceptance case 1 is met**: use case 15's SQL unit — a target the declaration vocabulary does not fit — renders from `emit` output by one `aontu render --check expected all.aontu` in both ports, beside the Go and TypeScript units of the same instance; a refused unit writes nothing and an edited golden is red (`check.sh` 8 and 9). The migration surfaced two engine defects, [BUGS.md](../../use-cases/BUGS.md) §84 (a named table under a call) and §85 (a value include that declares an alias), both with repros. `ts/src/val/EmitFuncVal.ts` and `go/generate.go`, registered as a staged generator in both (`ts/src/lang.ts`, `go/func.go`), declared in `test/spec/signature.tsv` as `emit(s: map|list, template t: map|list) : list`. `test/spec/gen-emit.tsv` (45 rows) plus six codes in `errcodes.tsv` — `emit_data`, `emit_table`, `emit_template`, `emit_body`, `emit_none`, `emit_ref` — every expectation obtained by running BOTH engines and diffing, error text included. Reference: [Transforming: `emit`](../../docs/reference-language.md#transforming-emit); the outcome is recorded in [EMIT.0.md](../EMIT.0.md#what-phase-6-established). **Four things the design could not settle from outside the engine.** (1) **A named table is a PLACEHELD `emit`.** The note's decisive fact — a table reached by reference does not re-root its bodies' relative references — is not repaired by binding at the use site, because the DEFINITION site drives the table first and the references have already missed. Nothing in the language holds a value unevaluated at a document position; what does is a call's template argument, so `%wire = emit(_, T)` is that position with the selection left open. `emit($.listen, %wire)` and `$.listen & %wire` are the same dispatch, and D4's "a mode is a named table" survives exactly as written. (2) **A placeheld generator was never filled** — `["a"] & pack(_, {x:1})` answered `*_no_gen` in both ports while the unstaged `"hello" & upper(_)` filled as documented, because `_` is never `done` and the staged readiness gate held the call residual for ever. Fixed for `pack`, `each`, `filter` and `emit` together (`stagedReady` / `stagedDrive`); rows in each combinator's spec file. (3) **A body's relative reference is BOUND to the node, and a miss is `emit_ref`** reported against the node: binding rather than re-pathing is what makes a computed selection work, since the nodes of `filter(…)` live nowhere and there is no position for a dot count to be taken from. The walk stops at a nested generator's binding argument, which is D5's nesting rule. (4) **A nested dispatch is driven where it is met**, or it resolves a pass later and arrives as a list INSIDE the list; driven through `unite`, so a rule set that walks into itself without descending is refused as a spent depth budget. **Fact 4 did not reproduce**: the pass exhaustion was the INLINED expansion's, and the recursive rule set settles inside the default budget, so no flag is needed. **Acceptance case 2 is met** — `emit-recursive` walks a nested model into nested output, the case fact 3 says no amount of user-space work reaches. **The string builtins landed next**, in the same phase: `esc`, `usc`, `rep` and `split` (`ts/src/escape.ts`, `ts/src/val/StrFuncVal.ts`, `go/escape.go`, `go/strfunc.go`), 99 rows in `test/spec/str.tsv` and five more codes — `esc_variant`, `usc_malformed`, `rep_pattern`, `rep_sub`, `split_sep`. Both ports spell every escape convention and both matching loops out BY HAND rather than borrowing a host library, because the hosts disagree about every part of the job: `JSON.stringify` escapes what Go's `encoding/json` does not, `encodeURIComponent` is not RFC 3986, JavaScript's split INSERTS a pattern's capture groups where Go's does not, and the two read a substitution template differently. Two corrections to [TEMPLATE.0.md](../TEMPLATE.0.md) fell out of building it: there is no `$<name>` substitution, because the pattern subset refuses named groups and a spelling for one names something that cannot exist; and the note's own `[:,]` is outside the subset, since a class opening `[:` reads as a POSIX class — `re()` refuses it identically, which is the point. `replace`/`esc` INSIDE `emit` landed on 2026-09-06 as RENDER P6, in both ports: a template's `replace` map and `esc` convention, the three substitution rules, the two static checks and `replace_value`, pinned by `gen-emit.tsv` +32 and by use case 17, the twelve handlers of TEMPLATE.0.md D7 in the canonical form (row 3 carries `form`, which landed with it). **PROVENANCE AND COVERAGE landed on 2026-09-06 as RENDER P7, in both ports**, and it is what turns this capability's most durable criticism — action at a distance — into an output: every dispatch stamps each piece it emits with the model node it matched and the rule it took, the stamp rides the value through clone and meet as the deprecation record does, and `render --format json` carries one trace entry per piece (`RenderReport.trace`, the shape D9 declared). The innermost dispatch owns a piece, so a nested rule set that splices into an outer body still names the rule that WROTE the line. Coverage (`render --coverage`, with `--coverage-at` for a narrower model) answers both halves of G9 §6: dead model — the shallowest paths no read reached — and the silent holes, the rendered declarations no stamp touches. It is measured against a READ SET, one entry per tree path a reference resolved to, because the acceptance case uses no rule at all (RENDER.0.md §9 item 31); an address is published only when a reference read it, so a computed selection reports an empty node rather than a position inside a template instance, which the two ports number differently (item 32). `render.tsv` +19, and no new code: a `--coverage-at` that names nothing is `no_path`, as `--at` already is. Acceptance met: worked example 2 names `$.customers`, `$.invoices` and `$.orders` as consumed by no output, and `use-cases/10-data-model/check.sh` diffs the two ports' reports; use case 17 asserts a trace entry per piece, the `%handler` set addressed by name, twelve services each at their own model path, and the two ports' traces equal entry for entry. Reference: the `aontu render` verb, removed in P5 (below). **AMENDED 2026-09-14 by [ADR-038](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-038--the-component-tree-is-the-only-output-road-and-aontu-knows-no-languages).** `emit` survives unchanged and is the heart of every generator in the corpus. The MANIFEST and the VERB do not: the unit list went with `aontu:code`, and `aontu render` with it, from both CLIs and from the MCP surface. What replaces the verb is nothing in aontu — a generator answers a component tree and a generator runtime writes it — and what replaces `render --format json`'s trace is `aontu trace`, which landed first for exactly that reason. **AMENDED 2026-09-16 by [ADR-040](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-040--aontu-render-writes-the-component-tree-through-jostraca-in-both-ports): the verb is back, and it writes through jostraca.** `aontu render <file> <path>` in both CLIs (`ts/src/cli.ts` `runRender`, `go/cmd/aontu/render.go`): the tree at `$.out` (or `--at`) is handed to jostraca, the npm package in TypeScript and `github.com/jostraca/jostraca/go` in Go, both pinned at 0.38.0 as ordinary dependencies. A one-file tree is written to `<path>` itself unless `<path>` is a directory, any other tree below it; `--check` writes nothing and exits 1 on drift, one `kind: file` line each, and **skips what the write path skips** (2026-09-17, ADR-040's amendment): the `File` nodes the write path leaves alone are renamed and the paths a second `check` of the renamed tree no longer claims are taken out of the drift where the target is already there — a skipped path with nothing at it keeps its `missing` drift, because `render` writes an absent file whatever `exclude` says — so the skipped set is the runtime's own composition and each port answers for the `exclude` forms its own runtime honours, which differed until jostraca 0.39.0 and are one set since (2026-09-24); `--format json` is the report; a template entry is read directly, as `trace` reads one. Nothing in aontu walks the tree: `cmpTree`, `generate` and `check` are jostraca's, in each language. `tools/cmptree-check.js` and the CI steps that installed the runtime outside the checkout are deleted, and every byte gate in the corpus is `aontu render --check`. Each port's tests cover every branch of the verb, and the two CLIs answer the same output for the same command, diffed case by case over the whole matrix (the version field and the hosts' own I/O prose aside). One defect found in the Go runtime and stepped around in the Go CLI: jostraca-go's `Check` reads nothing under the folder `.`, so that one spelling is passed absolute; the outputs are unchanged. The MCP surface gains no tool. **A folder as the generator is a set**: every regular file directly in it, in name order, its tree taken as `trace` would, and the trees written below `<path>` as one run, so one `--check` holds a project written in several languages and a path two generators claim is refused by the runtime; a file with no marker line is refused by name. rb-solar is the acceptance case: its eight application generators are one `aontu render --check gen app`, and the diagram generator, which writes to `doc/`, moved to `gen/doc/`, the subfolder named for its output root, since a set reads only the files directly in the folder. |
| **7** — the Jostraca bridge | M | **LANDED 2026-09-11 — the component primitives, not the bridge** | **RETIRED 2026-09-05 by an ADR that is itself now retired; at this landing the bridge was not built and no dependency was taken in either direction.** *(Both halves of that are now false. [ADR-040](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-040--aontu-render-writes-the-component-tree-through-jostraca-in-both-ports) (2026-09-16) makes `aontu render <file> <path>` a verb of both CLIs that hands the tree to jostraca, which is an ORDINARY dependency at one version in both ports — `"jostraca"` in `ts/package.json` and `github.com/jostraca/jostraca/go` in `go/go.mod`. The bridge that stayed refused is the file-merge lifecycle, not the dependency.)* The write story is `render --out` (all units or nothing, confined below one directory) and `render --check` (the CI form), RENDER.0.md D8; a merge over hand-edited files is a different lifecycle and a downstream tool's, and the two asks on the Jostraca repository (lazy `memfs`, `raw: true`) stay withdrawn. What landed on 2026-09-11 is the other half of the ask, **the component primitives as aontu functions, in both ports**: `project`, `folder`, `file`, `content`, `line`, `fragment`, `slot`, `inject`, `copyfiles` and `listitems`, with `nom` (one name in one of nine spellings — `camel`, `dot`, `kebab`, `pascal`, `path`, `snake`, `text`, `title`, `upper` — or every spelling as a map, with an acronym set that keeps `id` as `ID`) and `translate` (a character map with `a-z` ranges, a short `to` padding with its last character and an omitted `to` deleting). `ts/src/val/CmpFuncVal.ts`, `NomFuncVal.ts` and `TranslateFuncVal.ts` against `go/cmp.go`, `go/nom.go` and `go/translate.go`, function for function. **The FUNCTION is lower case and the NODE it builds carries the Jostraca component name** — `folder("src")` is `{cmp: "Folder", props: {name: "src"}, children: []}`, closed — which is the whole coupling: the plan is data, and whatever consumes it looks the name up. One table in each port states the set (the prop a bare string fills and whether it is required, the bag prop, and the children the component admits), so a child a component does not take is refused at the call rather than at the tree, and a nested list of children splices flat. Declared in `test/spec/signature.tsv` (52 → 64 builtins) and pinned by `test/spec/cmp.tsv` (64 rows, both runners), every expectation taken from the canonical port. Docs: twelve signature sections in [`docs/reference-language.md`](../../docs/reference-language.md); both LSP completion lists, both arity tables and the published grammars regenerated. Design: [JOSTRACA.0.md](../JOSTRACA.0.md), elevated from SPIKE the same day. **[ADR-023](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-023--g9-completes-at-the-renderer-the-reflection-sidecar-the-jostraca-bridge-and-string-interpolation-are-retired) is RETIRED by this row**, its own enforcement clause reached — *"a future phase that adds a reflection surface, a file-merge dependency or an interpolation syntax supersedes this entry rather than amending a row"* — though what reached the clause is a component set that adds no dependency, and not the bridge that entry refused. **Three discoveries.** (1) **The signature declaration was a prerequisite, not a follow-up.** Go's `derivePositional()` reads `funcSig`, so an undeclared function receives its arguments wrapped in a single list: `nom("planet_body", kebab)` arrived as `nom(["planet_body", "kebab"])` and every component saw one argument. (2) **Two codes refuse the same shape of mistake**, because the signature gate enforces a declared type only where every union word is a scalar kind: `translate(1, "a", "b")` is `func_arg` from the gate, while `folder(1)` — declared `spec: string|map` — reaches the function and is `invalid-arg`. Both are pinned, which is why the file carries two spellings of one mistake. (3) **Arity never reaches a function body.** Every bad count is `func_arity` at parse from the declared signature, so the three functions' own arity guards are unreachable and carry `//coverage:ignore` saying so; what reaches their KIND guards is a top value at an argument (`y: {a: *}` then `folder($.y.a)`), top being no scalar kind and passed through by the gate. **AMENDED 2026-09-12, and the amendment is a REMOVAL.** `render` was taught to lower a component tree to `aontu:code` units, and the work was reverted before it landed. The question that killed it: **the tree is already the representation a component engine consumes** (JOSTRACA.0.md §9 records the pipe as VERIFIED end to end), so no lowering is needed for the components to be a generation road. What the lowering added was measured and found to be a re-spelling, not a capability: the five components it could serve (`project`, `folder`, `file`, `line`, `content`) express nothing `aontu:code` units and `frag` did not already — folder nesting is a path string, `line`/`content` are frag pieces — while `aontu:code` is strictly MORE capable there, a unit carrying declarations and a language lowering where a lowered file is always `text`. The five it refused (`fragment`, `slot`, `inject`, `copyfiles`, `listitems`) are exactly the reason to reach for a component engine, and they cannot be served: each reads or edits a file, and `render-source-has-no-filesystem-access` is a guarded property in both ports ([`docs/trust.md`](../../docs/trust.md)), so completing that road needs an ADR and not a patch. The review then found EIGHT defects in the surface, three verified here by hand: a document holding ordinary user data at a `cmp` key was intercepted and its real units discarded; a leaf at the anchor (`copyfiles("assets")`) rendered zero units with verdict `ok`, so `--check` passed vacuously; and the provenance trace produced NO entries while the coverage report named the output tree itself as dead model. Two of those contradicted claims already written into the docs and the CHANGELOG, which is the lesson worth keeping: **the claims were made from a report that ran, not from a report that was read.** What survives is the pair of defects the exercise found. **`line("")` was REFUSED**, so the natural spelling of a blank line errored while `aontu:code` has `%blank` for it: the def now separates "must be present" from "must be non-empty", and a SPAN (`content`, `line`) may be empty where a NAME never may. **The template surface did not compose**: a body line desugars to a bare backtick string, which `%piece` admits and a children list refused, so the writing experience the rb-solar system is built on stopped at the component road; a concrete string child is now `content` sugar, admitted exactly where `content` is. `test/spec/cmp.tsv` +10, and `use-cases/15-code-generation/gen-ts-cmp.aontu` was that case's TypeScript generator as a component tree, held by `check.sh` to the bytes the `aontu:code` spelling renders and to the same tree in both ports. *(Neither side of that comparison exists now: [ADR-038](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-038--the-component-tree-is-the-only-output-road-and-aontu-knows-no-languages) took `aontu:code` and the unit road out, so the file it was compared against went and `gen-ts-cmp.aontu` went with it — the case's generator is `gen-ts.aontu`, a component tree with nothing left to differ from.)* The question that exercise left standing — **why `aontu:code` still has a `units` list now that the components exist** — is worked out in [UNITS-AND-TREES.0.md](../UNITS-AND-TREES.0.md): a unit's path is module identity that the TypeScript lowering reads and the Go one ignores, a unit's decls are language-neutral where a `content` is bytes for one target, and the four file-touching components sit on the far side of `render-source-has-no-filesystem-access`. That note proposes nothing and opens no phase. |
| **8** — string interpolation | M/L | **RETIRED 2026-09-05 ([ADR-023](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-023--g9-completes-at-the-renderer-the-reflection-sidecar-the-jostraca-bridge-and-string-interpolation-are-retired), itself RETIRED 2026-09-11; this retirement stands on the evidence below and not on that entry)** | Nothing was built. It was deferred behind evidence that `join` did not suffice, and the evidence went the other way: [TEMPLATE.0.md](../TEMPLATE.0.md) D3 measured `${expr}` breaking on the project's own material and chose `replace`, whose canonical form has zero concatenations across twelve real handlers. `replace` on a template and `+`/`join` in a body are the two ways a value reaches generated text. |
| **9** — the template surface | M/L | **LANDED 2026-09-06** | **Landed as RENDER.0.md P8, in both ports**, and it closes G9: `ts/src/template.ts` and `go/template.go`, the two transforms, function for function. [TEMPLATE.0.md](../TEMPLATE.0.md)'s D1 is the whole rule — **a marked line is aontu source, and every other line is a line of output** — so nothing parses aontu to find it and the transform is line-oriented. The marker is the target's comment token plus a dash (`//-`, `#-`, `---`, and the block `/*- … */` where the language has no line comment), chosen by the file's extension and overridable with `--marker`; it is recognised after leading whitespace and keeps its own indentation, so a template written where its output goes (D7) survives the round trip. Reachable two ways: **`aontu render` reads a template entry directly**, deciding by the ENTRY'S EXTENSION exactly as an include's extension decides what the include is ([ADR-012](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-012--an-includes-extension-decides-what-the-file-is-aontu-source-config-data-or-refused)) — a generator is a file in the target's own language, so it carries the target's extension and never `.aontu` — and **`aontu template`** prints the canonical form, resugars one with `--resugar`, and holds the round trip with `--check`, reporting the first line that differs rather than a diff of the whole generator. `test/spec/template.tsv` (30 rows, a new `template` mode in both runners: the one rule, each marker and the block that never closes, an ordinary comment, a marker without its space, the per-line quote, the residual escape, the three canonical lines the fixpoint refuses to sugar, and every shape of whitespace a line can be), every expectation from both engines; no new error codes, because a template is a spelling and not a value. **Departures in RENDER.0.md §9 items 35–38; three are worth reading here.** (1) **`fmt`'s reach into marker lines is NIL, not partial** — the open question expected a rule about lines and the answer is a rule about files: `fmt` formats `.aontu` and refuses anything else by name, because a `#-` template PARSES as aontu (the `#` opens a comment), so `fmt` read one, discarded every body line as a comment and rewrote the file with **exit 0**. Found by trying it. This is why the planned `fmt.tsv` +4 is instead a CLI-level check in each port: the shared suite holds values, and this is a fact about a file name. (2) **A backtick string is not raw in this engine** — `` `C:\path` `` evaluates to `C:path` — so D6's per-line choice stands (a backtick unless the line holds one, then the double quote with `"` escaped) but a BACKSLASH is escaped under either, and the sugar is the fixpoint of the two transforms rather than a table of escapes: a canonical line becomes an output line only when desugaring the rebuilt line answers the canonical line back. (3) **`template --check` holds the file's SPELLING, not its bytes' meaning** — a marker without its space, or aontu indented after the marker rather than before it, since the marker keeps its own indentation. TEMPLATE.0.md D8 expected it to catch the whitespace hazard, a body line an editor trimmed; it cannot, because a trimmed line is still a valid template, and the check that names that damage is `render --check` against the committed output. Recorded because the reverse is the obvious thing to assume, and the reference, the how-to and both ports' comments now say which check catches which. **Acceptance met**: `use-cases/17-lambda-handlers/handler.ts` is `gen.aontu` written as a Lambda handler, and `aontu render --check expected handler.ts` is green in both ports against the same thirteen goldens; `aontu template --check handler.ts` is a fixpoint in both; and `tsc` parses the generator itself with no syntax diagnostic, reproducing TEMPLATE.0.md's own VERIFIED claim inside this repository. All three of that note's open questions are closed in its landing section. Docs: [`aontu template`](../../docs/reference-api.md#aontu-template) and ["Write the generator in the target's own syntax"](../../docs/how-to/generate-code.md#write-the-generator-in-the-targets-own-syntax). **AMENDED 2026-09-07, and departures (1) and (3) above are the ones that moved.** `fmt`'s reach into a generator is no longer nil: a file whose extension is not `.aontu` is a GENERATOR, as it already is for `render`, and `fmt` desugars it, formats the document its marker lines carry and resugars ([FMT.0.md §3.14](../FMT.0.md)). What made that safe is the thing the original refusal was protecting against — reading a template AS aontu discards every output line — and the round trip cannot: the resugaring writes each one back, and the layout is told which offsets begin an output line so no container packs two of them onto one. The boundary of FMT.0.md §9 is unmoved and now rests on evidence rather than on a name: a file that is not `.aontu` and carries **no marker line** has no aontu in it to format, and is refused by name, exit 2, so `.json`, `.yaml` and `.toml` data are refused exactly as before. With it, **TEMPLATE.0.md D2's indentation is amended**: the marker stands at the LEFT MARGIN and the aontu is indented after it, because a marker line sitting where its output would serves a reader of the target and costs the reader of the DOCUMENT the shape of the tree. Reading is unchanged and still generous, so a template written the other way desugars to the same document; what moves is the spelling `template --check` holds a file to, which is departure (3) restated rather than withdrawn. `test/spec/fmt.tsv` gains a `fmt-template` mode (7 rows) and a `fmt-template-lint` mode (3 rows, the finding's column being the TEMPLATE's), so this is shared-suite behaviour after all — the 2026-09-06 note that it could only be a CLI-level check was true of a REFUSAL and not of a transform. All nine `test/system/rb-solar/` generators and `use-cases/17-lambda-handlers/handler.ts` are reformatted and their checks are green in both ports. |

**BEYOND THE PHASES: the encodings, landed on 2026-11-26 as the calls
`encode(s, name)` and `decode(t, name)`**, which add no phase to the
table. Ruling 26 of
[the lang refinement plan](../LANG-REFINEMENT-PLAN.0.md#the-rulings-on-parts-2-to-7)
took them up as built-ins of their own, beside phase 6's `esc` and
`usc`, and its task BT1 built them. Each port spells base64, base64url
and hex out by hand, in `ts/src/encode.ts` and `go/encode.go`, over the
UTF-8 bytes the `uri` convention already reads, so no host library says
what a text decodes to: `decode` reads the text `encode` writes and no
other spelling of its bytes, and refuses bytes that are no string. They
are declared in `test/spec/signature.tsv` (73 -> 75 builtins), named in
the four grammars and both LSP completion lists, read in the definition
as `Encoding.encode` and `Encoding.decode` (`spec/Aontu/Text.lean`) and
computed as `encodeOf` (`spec/Aontu/Verdict.lean`), and held by
`test/spec/encode.tsv` and rows ec0 on of `test/spec/def-call.tsv`. Two
codes are registered, `encode_name` and `decode_malformed`.
Their task BT2 landed on 2026-11-27: the three names are formats too,
`grammar/format/base64.abnf`, `base64url.abnf` and `hex.abnf`, each a
grammar of RFC 4648 that admits the text `encode` writes and refuses
what `decode` refuses, but for bytes that are not UTF-8. JSON Schema
defines none of them, so the import doesn't assert them by name and the
export writes them as `x-aontu-format`.

**BEYOND THE PHASES: the grammar pair, 2026-09-10
([ADR-033](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-033--a-grammar-is-a-string-and-parsing-is-a-function)).**
Not a phase of the design above, which did not foresee it: `abnf(g)`
compiles an RFC 5234 grammar and answers its SOURCE, so a parser is an
ordinary string with no new kind in the lattice, and `parse(g, v)`
applies one and answers the tabnas AST as ordinary maps and lists.
`parse(g)` with no value is the same grammar as a CONSTRAINT on
whatever meets it, value-preserving as every atom in the algebra is. A
failure to parse is a failure to unify. `ts/src/val/AbnfFuncVal.ts` +
`ts/src/grammar.ts` and `go/abnf.go` + `go/grammar.go`, in both
registries (48 -> 50 builtins), both arity tables, both LSP completion
lists and all four published grammars. Three codes: `abnf_grammar`,
`parse_arg`, `parse_failed`. Spec: `test/spec/abnf.tsv` (32 rows),
every expectation from a parity probe run through both engines. The
last five are the SHAPING rows: the answer is the raw tree, so a
document that wants natural structure builds it with `pick`, `filter`
and `join`, worked through five small grammars in the reference. They
also pin the one shape rule a grammar author must know -- a
production's leading element folds into the parent, so its field loses
its name unless the production starts with a terminal -- which is
identical in both engines and therefore the compiler's property, not a
parity break. **2026-09-12: A GRAMMAR NOW SAYS WHAT IT BUILDS, in both
ports** ([ADR-033](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-033--a-grammar-is-a-string-and-parsing-is-a-function),
amended). The upstream request
[GRAMMAR-SHAPE.0.md](../GRAMMAR-SHAPE.0.md) was answered by
`@tabnas/abnf` 0.4.11 as a VALUE ANNOTATION carried in an RFC 5234
comment — `; @object maj min pat` names one member per part that
produces a value, `; @array` takes every such part as an element — with
0.4.12 completing it for repetitions. All three pins moved, exactly and
identically in both ports (`abnf` 0.4.13, `parser` 0.9.7, `bnf`
0.1.15); the `path($.z.x.a)` regression that forced the exact 0.9.0 pin
is gone at 0.9.6. `astVal` is now a value converter in both
(`ts/src/val/AbnfFuncVal.ts`, `go/abnf.go`) — a tree node is just the
map `{rule, src, kids}`, so string, list and map are the whole function
and the tree needs no case of its own, with keys sorted because Go
ranges a map in no order. `parse` is declared `map|list|constraint`.
Nineteen rows in `test/spec/abnf.tsv`, every expectation from the parity
probe; the `shape-*` rows are unannotated and UNCHANGED, which is what
pins the opt-in. Reference:
[A grammar can say what it builds](../../docs/reference-language.md#a-grammar-can-say-what-it-builds).
**Three departures worth reading.** (1) The Go host answers a built map
as its own `*tabnas.OrderedMap` while a tree node is a plain map, so
`go/grammar.go` flattens at the seam (`plain`) rather than teaching
`astVal` a host type — ADR-003 applied literally, and what keeps the two
`astVal`s twins. (2) The leading fold is ANSWERED, not removed: naming a
member keeps it, and where the fold would erase an annotated value the
compile REFUSES with a diagnostic naming the rule. (3) **The probe caught a
real upstream defect before a row was written.** A nested `; @array` —
an `@array` as a member of an `@object`, an element of another
`@array`, or an object's only member — was dropped, duplicated, or
answered the wrong KIND in Go, so two candidate rows were REJECTED
rather than baselined. The fault was `@tabnas/parser`'s Go `@push$`
re-publishing a grown slice header to its parent unconditionally, which
overwrote the enclosing map or list; filed as
[tabnas/abnf#63](https://github.com/tabnas/abnf/issues/63), fixed in
[tabnas/parser#169](https://github.com/tabnas/parser/pull/169), and
released as `parser` 0.9.7 / `abnf` 0.4.13 — which is what the pins
above require. All three shapes carry rows now, and the ledger entry is
gone. **Still
wanted:** the scalar annotation, so a leaf can be a number rather than
its text — `@value$` is reachable from `@tabnas/bnf` and named by no
ABNF grammar, so `"30"` is still a string. The whole landing, with the
measurements, is
[GRAMMAR-SHAPE.1.md](../GRAMMAR-SHAPE.1.md). The
parse is BOUNDED at 100 000 steps through the host engine's
cancellation hook, for the reason `re()` carries the ReDoS guard: a
grammar is strictly more expressive than the pattern subset that guard
admits, and neither a regex match nor a parse is counted by any
evaluator budget. All three grammar packages are pinned exactly and
identically across the ports — `parser` 0.9.0, `abnf` 0.4.7 and `bnf`
0.1.10 at this landing, TypeScript having been a minor behind Go at
0.8.7, and the two `package.json`/`go.mod` pairs have moved together
since; read them rather than this line for today's versions. Exactly
rather than by range, and that rule is the durable part: `bnf` 0.1.11
peer-asked for `parser` 0.9.1, and 0.9.1 regressed `path($.z.x.a)` in
TypeScript alone, so a range would have taken a one-port regression
without a commit. Docs:
[Grammars: `abnf()` and `parse()`](../../docs/reference-language.md#grammars-abnf-and-parse).
The worked use is `aontu:system`'s `Semver`, recorded in the G4 phase 4
row above.

**BEYOND THE PHASES: the declaration lowering as a call, 2026-09-13.**
Not a phase of the design above either, and the first step of
[UNITS-AND-TREES.1.md](../UNITS-AND-TREES.1.md), which is the
plan for retiring `aontu:code`'s unit list and making the component
tree the only output road. Its P1: **`lowerdecls(decls, profile)`**
takes a declaration list — `record`, `enum`, `alias`, `const`, `func` —
and a language profile, and answers `Line` component nodes;
**`lowerloss(decls, profile)`** answers what the target could not carry
for the same pair. Both ports (64 -> 66 builtins), declared in
`test/spec/signature.tsv` and pinned by `test/spec/lowerdecls.tsv`
(26 rows, every expectation from the canonical port). **The claim the
phase rests on is that what `aontu:code` carries is a LOWERING, and a
lowering is a function rather than an output vocabulary** — so
`ts/src/lower.ts` and `go/lower.go` are re-fronted rather than
rewritten: the whole lowering already emitted through one helper,
`ln(at, text)`, and retargeting it to a `Line` node was the change.
The four bundled profiles are untouched. VERIFIED byte-identical
against the unit road on a record-plus-alias document, the blank line
between declarations included. **Two findings.** (1) **The note's own
first proposal for loss was wrong and reading the loss sites is what
showed it:** it said `lower` should refuse tier 1 as `invalid-arg`, but
tier 1 covers a reserved-word rename, a Go union falling back to `any`,
a Go literal type and a Go open struct — every one a degradation that
still produces valid code, so refusing them would turn four working
features into errors. `lowerloss` is what landed instead. (2) **The
shared spec found a latent TypeScript defect and the Go port was
right**, which is the case AGENTS.md names: a type form PRESENT BUT
PARTIAL (`union: {prec:1 childPrec:2}`, no `open`/`close`) read
`undefined` in TypeScript and spelled it into the type
(`export type Kind = undefinedstring | numberundefined;`) where Go's
map lookup answered `""`. Reachable through `render --profile` before
this change, so pre-existing; fixed in the type-form lookup,
TypeScript only.
**What P1 does NOT do:** a profile is a MAP, not a language name,
because resolving a name means evaluating a bundled module and `val/`
importing the engine is a CommonJS cycle — so two bundled languages in
one document still needs one profile written out. The note's P1a is
that gap, and `render` is untouched: nothing is deleted until P0's
jostraca-side `--check` exists.
**2026-09-13, the same day: P1 IS NOW A WAYPOINT, not a destination.**
The note's three open questions were put to the owner and answered
([UNITS-AND-TREES.1.md §12a](../UNITS-AND-TREES.1.md#12a-the-three-decisions-answered-2026-09-13)):
the declaration schema does NOT survive, so `lowerdecls`, `lowerloss`,
both lowerings and the two LOWERING profiles are themselves deleted at
the end of the plan and a generator writes target text (`text` and
`markdown` carry no lowering and stay, with the `template` half of the
profile vocabulary that `fmt` and `template` read —
[ADR-038](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-038--the-component-tree-is-the-only-output-road-and-aontu-knows-no-languages)); the provenance
trace gets its own verb, `aontu trace`, the plan's only new VERB
though not its only new surface; and every component prop is checked. P1's value is unchanged
and is what it was built for — it lets the unit road be removed before
the declaration road is, so the corpus migrates once rather than twice
— but P1a is now optional and `resolve()` is cancelled. The ADR the
note required is written: ADR-038, which decides the destination and
leaves the staging to the note.
**2026-09-13, also the same day: P0 IS DONE and nothing blocks.**
`jostraca` v0.38.0 answered all three of the note's §5 asks — `raw` on
`Content` and `Line` with a whole-tree `cmpTree` option, `cmpTree` as a
supported surface, and the drift check — and two of them beyond the
ask. The drift check is NOT the `cmptree-gen --check <dir>` flag the
note asked for: it is a generation mode in the published package,
`Jostraca().check(opts, root)` and `(*J).Check(Options, root)`,
answering a `CheckResult` as data, and proved against
`test/system/rb-solar` here at sixteen files across nine generators
with a hand edit and a deletion as controls. Beyond the ask: a props
type per component with all ten exported, which gives P3's schema a
source to derive from, and the duplicate output path refused, which
closes the gap the note's §6 recorded. The order to work is now P3,
P4, P6, P5.

**BEYOND THE PHASES: the component props are checked, 2026-09-14.**
The note's P3, and the first substantive phase now that P2 is cancelled
and P0 is done. **Every prop each Jostraca component declares, and
nothing else**: a call carrying an unknown prop is refused
`invalid-arg` at the call, where it used to pass through and become a
silently dropped `indent`, `mode` or `exclude` in the engine that
writes the files. Both ports (`CMP_DEF` in
`ts/src/val/CmpFuncVal.ts`, `cmpDefs` in `go/cmp.go`), pinned by
seventeen rows in `test/spec/cmp.tsv`: the full declared set for each
of the ten components, six refusals, and one that holds the message.
**The schema is per COMPONENT, not one union**, which four of the
refusals are chosen to prove — `mode` on a folder, `raw` on a file,
`item` on a project and `src` on listitems are all real props on some
other component and refused here.
**The prop NAMED is the first one WRITTEN.** Go ranges a map in no
order, so `go/cmp.go` walks `MapVal.keys` rather than the map, and
`cmp-props-names-first-written` is the guard: it writes `zzz` before
`aaa` and pins `zzz`, so a port that sorted or ranged freely would
fail it rather than differ silently.
**What it does NOT do, against what this register said yesterday.**
jostraca v0.38.0 exports a props type per component, and the entry
above called that a source to derive the schema from. It is not:
deriving or drift-testing means importing jostraca, and aontu takes no
dependency in either direction. `sigdecl.ts` and `aontumodel.ts` are
not the precedent they resemble — both derive from aontu's own sources.
So the two tables are HAND-KEPT, with the version they were read from
recorded in each, and a prop jostraca adds is one aontu does not learn
until someone looks. Whether a `ts/`-only dev dependency is worth
buying that check back is left open in the note's §9.

**AND A BARE STRING CHILD IS NOW A LINE, not a span, 2026-09-14.**
Found while preparing P4 and fixed before a generator moved, because
the migration's first output would otherwise have been one long line.
[PR #204](https://github.com/aontu-lang/aontu/pull/204) made a concrete
string child sugar for `content`, for exactly this surface — a template
body line desugars to a bare backtick string. But jostraca's `Content`
sets `node.content = src` where `Line` does `src += "\n"` first, so a
file of bare strings writes `alphabeta` and not `alpha\nbeta`. **#204
was not careless.** At the time, `aontu render --at` lowered a
component tree and made "its `line` and `content` children ... one line
piece each", so the choice was verified against a lowering that
`eb3230a9` has since deleted; nothing has held it to BYTES since. The
sugar answers `Line` in both ports now, and the four
`cmp-bare-string-*` rows carry the change — `cmp-bare-string-mixed` is
the one that states the rule, holding `line("a")`, a bare `"b"` and
`content("c")` in one call so the explicit span is visibly still a
span. A `%piece` was never this: aontu's `line` is a leaf, so pieces
concatenate into one `src` and are never children.

**BEYOND THE PHASES: rb-solar is on the component road, 2026-09-14.**
The note's P4, its acceptance case and the half that had to go first.
**All nine generators migrated and all sixteen files byte-identical**,
through jostraca itself rather than through a walker written here — a
tree checked against anything else proves nothing about what a user
gets, which is exactly how the `content` sugar above went wrong. A hand
edit and a restore were run as controls, and the check reports the
drift by path and exits non-zero. `check.sh` is 8 of 8: the bytes, the
seven Ruby generators still parsing as Ruby, the nine round-tripping as
template fixpoints, the pinned diagrams, `fmt`, and the CI patch.
**The seam stayed a pipe.** `tools/cmptree-check.js` reads the tree on
stdin and requires jostraca at RUN time, exiting 3 when it is absent so
`check.sh` skips with a note the way it already skips without Ruby.
Nothing in `ts/src` or `go/` gained a dependency. It passes
`cmpTree(tree, {raw: true})`, which is §5's first ask and not optional:
aontu hands over final bytes, and a `$$` in a generated file is not a
substitution.
**One capability went and is not coming back.** `render --coverage`'s
dead-model report named the shallowest model paths no generator read,
and `check.sh` asserted none was dead to all nine. `reaches` answers a
relation between two paths, not what nothing reads, so the assertion is
removed rather than moved — the note's §6 sanctioned the loss, and this
is where it is paid.
**`15-code-generation` followed**, all three generators byte-identical
and its checks green: eleven with jostraca, ten without, the five that
need bytes skipping. Two capabilities are paid for there and recorded
rather than dropped — the LOSS REPORT, which graded every fragment as
an unparsed claim and which a component tree cannot have because
neither engine parses the target, and the ALL-OR-NOTHING write, since
`render --out` rendered the whole set before writing any of it while
jostraca writes as it walks. The climbing-path refusal itself survives
and is still checked.
**P4 IS COMPLETE, 2026-09-14.** `17-lambda-handlers` (thirteen files
from both its canonical and its template form) and `10-data-model`
followed, and the whole corpus is green: eighteen use-cases and
rb-solar.
**`10-data-model` is where ADR-038's cost is actually paid.**
`xf-order.aontu` rendered ONE declaration list as both TypeScript and Go,
with each language's casing, acronyms and optionality coming from the
bundled profile. It now writes both texts, and the Go casing is
`nom(.n, pascal, $.acronyms)` spelled in the transform — the acronym
set that made `id` into `ID` and `ledgerId` into `LedgerID` is a list
in the document now. Byte-identical in both languages. The facts are
still shared; only the spelling is written twice, which is exactly what
§12a said it would cost. `xf-domain-cmp.aontu` is removed: it was P1's
`lowerdecls` receipt, and P5 deletes `lowerdecls`.
**`17-lambda-handlers` is what SPECIFIES P6.** Its trace check held the
strongest claim in the corpus — every line came from a rule, named by
the rule set, the model node, and `#0` for a table written inline at
the call. Those three keys are what a trace entry owes, and the check
is skipped with them written into it rather than deleted. The note's §6
says "a `RenderTrace` entry is keyed by unit and piece, and a tree has
neither"; half of that is wrong, because a tree has FILES and `unit`
was a file path all along. It is `piece` that has no successor.

**BEYOND THE PHASES: `aontu trace`, 2026-09-14.** The note's P6, landed
before P5's deletions as the ordering rule requires. `ts/src/trace.ts`
and `go/trace.go`, six rows in `test/spec/trace.tsv`, a verb in both
CLIs. An entry carries the FILE it reached, the document address, the
model NODE the dispatch matched and the RULE set that wrote it — a rule
read through a name is addressed by it, and a table written inline at
the call is `#<index>`.
**Its consumer specified it, and then verified it.**
`17-lambda-handlers`' check went from skipped to live: over two hundred
and fifty entries, twelve services each at their own model path,
`$.%handler` addressed by name, and the two ports agreeing entry for
entry.
**One defect had to be fixed for the trace to be true at all.** The
bare-string sugar builds a NEW value from the text, so a rule's stamp
died there: the trace saw thirteen marks, one per file, where the
consumer asserts over two hundred and fifty. The mark rides across now,
in both ports. Without it `emit`'s provenance would not have survived
the component road, and nothing else would have noticed.
**And the open question this leaves:** the byte gate needs jostraca or
it skips, and this DOES reach CI — `use-cases/run-all.sh` runs rb-solar
as well as the numbered cases, and the build job runs `run-all.sh`.
**CLOSED 2026-09-15, and it was worse than the question implied.** The
`use-cases` job installed the `ts/` package only, so the seam exited 3
and every byte check recorded a skip: measured on
`15-code-generation`, ten checks with FIVE skipped where the runtime
gives eleven with none. Five assertions, the byte gate among them, had
never run in CI. The job now installs `jostraca@0.38.0` under
`$RUNNER_TEMP` and exports the seam's own `JOSTRACA_PATH`, so nothing
in the checkout gains a dependency in either direction, and a second
step fails the job when the runtime does not resolve — because an
install that half-succeeds would restore the silent pass this closes.
Pinned for the reason the prose gate pins Vale. The whole suite is
green with it: eighteen use-cases and rb-solar, 309 seconds against a
fifteen-minute budget.

**BEYOND THE PHASES: P5, the deletion, 2026-09-14.** The note's last
phase and the bulk of the work, in two commits so the split can be read
apart from what it protects.

**The split first, because `loadProfiles` is shared by three verbs.**
`aontu:render`'s `template` block is what `template --profile` and `fmt
--profile` vet against, and a P5 that began by deleting `render.ts`
would have taken two published verbs with it. `aontu:profile`,
`aontu:lang/text` and `aontu:lang/markdown` landed first, with
`ts/src/profile.ts`, `go/profile.go`, `go/cmd/aontu/profile.go` and
fourteen rows; `render` kept its own loader and its own vocabulary
until the commit that deleted both, taking the reader's loader as an
argument that went with it. **The name is the record's, not an
invention**: `aontu:profile` and `aontu:lang/<name>` are what these
carried before they were renamed under the verb that read them, and
ADR-035's own prose still spells them that way. The rename's reason,
that both should sit under that verb, is exactly what stopped being
true.

**Then the deletion.** Both renderers, both lowerings, the declaration
function, the two lowering profiles, `aontu:code` in both copies, four
spec files, the `render` verb in both CLIs and the `render` MCP tool.
The corpus needed nothing: P4 had already moved every generator, so the
deletion touched no `.aontu` that generates anything.

**Three things the deletion found.** (1) **`aontu trace` could not read
a template entry.** `render` read a generator written in the target's
own syntax directly; the new verb did not, so `aontu trace handler.ts`
was a parse error where `render --trace` had worked. `trace` now takes
`--marker` and `--profile` and desugars by extension, as `template` and
`fmt` do. (2) **`TraceEntry`'s JSON tags were not lexicographic**, which
`TestReportJSONTagsAreLexicographic` exists to catch and did not,
because the test names its types by hand and P6 never added the new one.
Both ports reordered, both still byte-identical. (3) **The emit mark's
inheritance through a meet was DEAD CODE in both ports.** `unite` and
`riders` each copied a mark from either operand when the result had
none; instrumenting every spec row shows the assignment never fires,
because unification answers a value that already carries it. Removed
from both, and the corpus's trace checks — two hundred and fifty
entries across twelve services, entry for entry in both ports — are
unchanged.

**What survives of the lowering, and why.** `nom` reads the casing, so
`splitWords`, `lowerASCII`, `upperASCII`, `capitalise` and `caseName`
move to `ts/src/casing.ts` and `go/casing.go` rather than dying with
`lower.ts`. Two arms went with the move: `caseName`'s `as-is` style and
its empty-word guard were the lowering's, and `nom` reaches neither.
The relative-specifier helper did NOT survive: §3a left it open until
P4 showed whether a migrated generator wanted one, and none does.

**The generated corpus said `aontu render` in its own banners.** Nine
generators and sixteen committed files carried `Generated by \`aontu
render\` from model.aontu`, which named a verb that no longer exists.
Changed in the generators and the goldens together, and verified
byte-for-byte.

**AND FIVE PAGES OF PROSE DID TOO, 2026-09-14.** The deletion moved
the code and the corpus and left the surrounding prose describing a
verb that no longer exists: `README.md`'s verb list, the `Render`,
`RenderValue` and `RenderProfile` entries in both API listings of
`docs/reference-api.md`, sections 10, 15 and 17 of `docs/use-cases.md`,
the `aontu/code/code.aontu` layout in `AGENTS.md`, and the whole of
`test/system/README.md`, which was written around `aontu render --check
app` and an `@"aontu:code"` instance. **Nothing caught them**, and the
reason is worth keeping: the gates check what a page DOES, not what it
CLAIMS. `ts/test/docs.test.ts` runs every tagged snippet and resolves
every internal link, and both passed throughout — the stale text was
untagged prose and the links it carried were all live. `vale` reads
voice, not truth. A verb name in a sentence is held by nothing, and
the corpus is what the register reads as proof.
**The prose gate was already red before this, on counts nothing had
re-measured**: `.vale.ini` claimed 3870 alerts where Vale reported
3803, so P5's own page edits had moved eight rule counts and the
number in `STYLE-GUIDE.md`. Re-measured at 3802, with the two
breakdowns that had stopped adding up written out again (`Google.Colons`
10 hits not 11, `Google.Anthropomorphism` 16 on `sees` and 6 on
`tells`). CI never saw it: `.github/workflows/docs.yml` runs `vale`
alone, and `vale-counts.cjs` is in `make prose` only.

**THE VERB RETURNED, 2026-09-16 ([ADR-040](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-040--aontu-render-writes-the-component-tree-through-jostraca-in-both-ports)).** P5 left the writer to a pipe and a script, and jostraca ships no command of its own, so a model of one value could not become one text file without a Node script beside it, and a runtime installed by hand for the script to find. `aontu render` is back in both CLIs, writing through jostraca rather than through anything of aontu's: the row above records what landed.

**Read before starting phase 1.** Every one of the seven parallel
specifications behind this design was returned SERIOUS or FATAL by an
adversarial review, and the rule layer — the heart of the XSLT
analogue — was FATAL for a reason that is a property of the language
rather than of the design: **aontu evaluates data where it sits**, so
a rule set holding a template with a relative reference fails
`no_path` before any dispatch happens (VERIFIED). The design's answer
is the `&:` spread and the hidden-capture idiom, both of which work
today and neither of which needs new grammar.

**That answer has now been re-tested against a real transform corpus,
and it does not stretch to the rule layer.** The design's third
amendment (2026-09-04) builds four successive template surfaces against
the twelve handlers of a production backend and reports that the
spread carries a template's references correctly but cannot dispatch
one: `_` does not bind inside a spread template, a staged `match`
scrutinee written against the element does not resolve there, and
`pack` — which does bind `_`, and does dispatch — refuses a list, so
every list-shaped node-set is out of reach. A rule table can therefore
be inlined at each use site but not reached by reference, which means
a recursive rule set has no finite expansion at all. Phases 6–8 are
committed to on that basis: the dispatch is a builtin, and the surface
that desugars to it comes after.

## Corrections to the gap documents

Recorded here rather than fixed silently, because each is a change to a
design document and belongs in a commit with its reasoning.

**Both entries are now answered.** They were entered 2026-09-13 and
discharged 2026-09-18; they stay here, with what was done, because the
reasoning is the point and a correction that vanishes when it lands
teaches nothing. **Nothing in this section is outstanding.** Neither is a
table row, deliberately: a line beginning with a pipe and a bold cell
is read as a G9 phase row by `ts/test/capability-review.test.ts`, which
tags every such line with the last `## G<n>` heading above it, and this
heading is not one.

- **`g6-distribution.md` put the major version in the module
  path**, which [ADR-022](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-022--compatibility-is-computed-so-the-major-leaves-the-name)
  takes out of the name. **Answered 2026-09-18 in that document's
  status block**, where a reader starts: it now says the shapes below
  carry `@<major>` and a built path does not, and enumerates the
  eleven so none is met unannounced. The shapes themselves are left as
  designed — the document is the record of what was designed, and the
  register is authoritative for what was built. The same edit
  corrected that block's claim that the two network verbs were the one
  thing absent; they landed on 2026-09-16. It was the largest of the
  two while it stood. Eleven sites carry it: two under "Problem",
  four under "Module identity and import syntax", two under "Module
  file and lockfile", two under "Resolution, offline, and vendoring",
  and the vendor directory in the 2026-09-03 amendment. One of the
  four is the correction's own subject — the ADR-020 annotation
  saying the shape "needs no amendment", which is the claim corrected
  in the G10 narrative below. The `@v0` in the CUE entry under "Prior
  art" describes CUE and is not one of the eleven.
- **`g10-transparency.md` phase 6 planned witnesses for a log the
  project will not run. Answered 2026-09-18**: that phase now says the
  cosignatures, gossip and witnesses are Sigstore's to operate and
  phase 2's client to verify, that the git mirror is of the read-path
  layout rather than of a log this project does not keep, and that
  this register's row is the current list. G10 row 6 below was already
  rewritten for the federated design on 2026-09-16; it was the gap
  document that had not been re-read.** Cosignatures, gossip, mutation
  alerting and a git mirror are the operator's side of a sequencer
  that [ADR-019](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-019--the-project-stores-module-bytes-and-federates-the-log)
  federated to Sigstore; G10 phase 5 is RETIRED on exactly that
  ground, and phase 6 was not re-read when it was. What survives is
  the constraint on the client: a checkpoint aontu verifies has to be
  cosignable from the first leaf, which the phase already says and
  which is not retrofittable. What does not survive is the project
  recruiting witnesses, gossiping checkpoints or mirroring its own
  log.

**The three P0 items get their owners here.** The 2026-09-05 status
document found the first only as a departure note, the second only
inside a NOT STARTED row, and the third nowhere at all. Publishing the
transparency client was a named missing deliverable of G10 phase 2,
which was PARTIAL on that ground rather than carrying it as a departure
note inside a LANDED row, until the package was published and the
shared rows landed on 2026-10-20. Closing the cache-identity hole stays inside
G10 phase 3, where it is a stated precondition of anything writing the
cache, and that is the right place for it. The file manifest has no
row in this register and gets none here: it is a change to the lock
entry rather than a phase, and its row follows the ADR that ratifies
the entry's shape.

Before those, the list this section carried was empty. All ten of the
earlier entries had been applied — four (the "design proposal"
headers, `docs/trust.md`'s depth-budget self-contradiction,
`AGENTS.md` on the divergence ledger, and `docs/test-coverage.md`'s
per-file table) in commit `94b63f9`, which is also the commit that
wrote the list; the remaining six with the G1 phase 4–5 landing.
What changed, for a reader tracing the history:

- G1's problem statement, Phase 6 text and Risks table, and its
  open-questions list now match what landed — the current builtin
  roster with the
  atoms routed through `constraintAtoms`, exactness rather than the
  `(2^53, 2^63)` magnitude band, and the two questions phase 0 decided
  (lazy endpoints with eager emptiness; `length` in Unicode code
  points) struck through with their rulings.
- All eight plan preambles that restated a row count now link protocol
  rule 5 above instead; none of the eight had a current one. The other
  three gap documents name no count, and G10's preamble gained the
  link on 2026-09-18, so all eleven now point at one place.
- `parse(canon(v)) == v` is gone from the gap documents' guarantees,
  replaced by canon convergence — the property both runners actually
  assert. It survives only where G1, G2 and G5 quote the retracted
  phrasing in order to retract it.
- The drifted `makeModelResolver` "~line 750" citations now name the
  file without a line number, which is the form that cannot drift
  again. This entry said G6 and G7 and was itself wrong twice over:
  G7's citation was clean, G6's still carried "~757–816", and G5
  carried "~line 757" unmentioned. Those two were dropped on
  2026-09-18, and the symbol is at `ts/src/lang.ts:1574` today, which
  is the demonstration.

Keep this section, and add to it, when the next phase lands
differently from its design: the standing hazard is a gap document
that reads as current while describing a rule the engine no longer
has.

## Where this is pinned

**The shape of this file is machine-checked; its claims are not.**
`ts/test/capability-review.test.ts` (added with G11 phase 1) holds the
half that can be mechanised:

- the summary table's four counts per gap are DERIVED from the phase
  rows beneath it, and the **total** row from the columns — the
  arithmetic that had already gone wrong once, when the table kept its
  total at sixty-five while the sections below held sixty-seven rows;
- every `g<n>-*.md` on disk has a section here and a row in
  [`index.md`](index.md), and every summary row has a document;
- every phase row carries a status word from the register's own
  vocabulary, so a typo cannot fall out of the counts;
- every LANDED row's pin cites a path, a symbol or a link, which is
  protocol rule 2's checkable half;
- the `G1–Gn` range is current wherever it is quoted in
  [`AGENTS.md`](../../AGENTS.md), [`CLAUDE.md`](../../CLAUDE.md),
  `index.md` and this file, and no range names a gap that does not
  exist;
- every relative link in this directory resolves.

What no test can check is whether a pin is TRUE — whether the symbol it
names does what the row says. That half is protocol rule 1 alone, and
the suite counts in rule 5 carry their reproduction commands so a reader
can falsify them in two shell lines. If this register and a gap document
disagree, **this file is wrong until re-verified against the tree**: the
gap documents are older and were written before any of it landed, so
they cannot be evidence of status, but neither can a register nobody
re-checked. Re-derive from `test/spec/`, `ts/src/`, `go/` and
`git log`.

## G10 — a transparency log

Opened 2026-08-30, the same day as G9 and for an unrelated reason:
[G6](g6-distribution.md) made a module's meaning pinnable, and a
lockfile is a private memory. Design is
[g10-transparency.md](g10-transparency.md). It is the only gap that
admits a service the project must operate, which
[ADR-013](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-013--the-project-operates-one-transparency-log-and-nothing-else)
permits **once** and bounds with five constraints — no artifacts, no
log on the path of a locked build, public replicability in a standard
format, the client half in both ports under ADR-001, and a stated exit.

**Phases 1 to 4 have landed, phase 2 last, on 2026-10-20; phase 6 is NOT STARTED; phase 5 was retired on 2026-09-04.** Phases 3 and 4 landed on 2026-09-16 under ADR-039, both ports; their rows below record what landed and the three departures. The format
is the commitment rather than the contents, which is why phase 2 is
useful with no log running: the client verifies checkpoints and proofs a
lockfile already carries.

**2026-09-03: phase 3's channel is superseded, and the phase is not
renamed until the successor is accepted.** A constraint set after this
gap was drafted rules out running an OCI registry or storing module
bytes, and puts bytes on the forge, so "`mod get` and `mod publish` over
OCI" names a channel that will not exist. The reasoning is in
[g10-transparency.md](g10-transparency.md#the-artifact-channel-is-superseded-2026-09-03)
and the successor design is
[`aontu-lang/system`'s `DISTRIBUTION.0.md`](https://github.com/aontu-lang/system/blob/main/sketch/design/DISTRIBUTION.0.md),
which turns on three decisions nobody has taken yet. The rows below are
left as they are on purpose: a status changes in the commit that changes
it, and no status has changed. What has changed is that phase 3's pin
describes a plan its own constraints have overtaken, and a reader should
know that before costing it.

**2026-09-04: the channel is settled, and phase 5 is retired.** The
successor design was not accepted as written. What was accepted reverses
its founding constraint:
[ADR-019](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-019--the-project-stores-module-bytes-and-federates-the-log)
**stores module bytes in a project-operated repository and federates the
log to Sigstore**, replacing rather than supplementing the service
[ADR-013](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-013--the-project-operates-one-transparency-log-and-nothing-else)
admitted. ADR-013 is superseded in part — its constraint 1 is reversed,
constraints 2 to 5 are inherited by the repository — and the
[G6 boundary bullet](g6-distribution.md#boundary-what-we-will-not-do)
and the [G10 boundary](g10-transparency.md#boundary-what-we-will-not-do)
are amended in this same commit. The design, with the cost model that
settled it and the registry-management policy it creates, is
[`REPOSITORY.0.md`](https://github.com/aontu-lang/system/blob/main/sketch/design/REPOSITORY.0.md).
One row changes status below (phase 5, retired) and one is renamed (phase 3); phases 1, 2, 4 and 6 do not change.

**The naming convention is settled in the same commit**, as
[ADR-020](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-020--a-module-path-is-domainpath-and-the-domain-is-a-proved-namespace):
a module path is `<domain>/<path>`, the domain is a namespace the
publisher proves rather than a location anything resolves, and admission
is tiered — forge namespaces now, verified domains later. **It retires
the last of the three grounds on which design C's substrate was
rejected**, ground 1, which held that a domain-shaped path could not
address a forge without putting arbitrary DNS holders in the trust base;
see [g10-transparency.md](g10-transparency.md#the-channel-is-settled-bytes-are-stored-2026-09-04).
The naming rule moves no row and needs no code: `MODULE_RE` matches
`github.com/alice/widgets@1` today, `validateModulePath` already applies
Go's rules, and it is repository admission policy rather than language
behaviour — so no shared spec row is added or altered, and the
[G6 identity section](g6-distribution.md#module-identity-and-import-syntax)
is annotated rather than amended.

**Corrected 2026-09-13.** The paragraph above is true of ADR-020 and
false of [ADR-022](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-022--compatibility-is-computed-so-the-major-leaves-the-name),
accepted the same day, which takes the major out of the name
altogether. That is language work in both ports and it moves rows.
`MODULE_RE` (`ts/src/mod.ts`) and `moduleRe` (`go/mod.go`) were what
admitted the suffix in a path; `majorOf` (`ts/src/mod-tool.ts`,
`go/modtool.go`) was what derived it from `mod.version` for the
manifest annotation and for the gate that skips the breaking check
when the prior version sits at another major, which is the behaviour
the computed check replaces. In the shared suite of that day, 17 of
`test/spec/mod.tsv`'s 32 rows carried `@1` (25 occurrences, and two
more in the file's comments), and twelve fixture directories under
`test/spec/files/` were named for it. The rename story below was still
phase 3 work then; what is wrong above is the claim that the naming
settlement costs no code.

**And it was done, so this paragraph is history too.** ADR-022 part 1
is built: the two regexes exclude `@` from a path element, so
`MODULE_RE` no longer matches `github.com/alice/widgets@1` and
`mod.tsv` carries one `@1` where it carried twenty-five —
`mod-major-is-not-a-module` at line 44, whose whole job is that the
suffix names nothing. No fixture directory under `test/spec/files/`
has an `@` in its name. `majorOf` and `MajorOf` are defined nowhere,
and their two source files were deleted by `cc240ec0` when ADR-039
replaced the OCI artifact that wanted the annotation; the gate's
major-skip went with the computed three-component check the entry
above proposed.

**Its rename story is the one part that is language work**, and it lands
in phase 3 with the verbs. A module leaves a namespace by publishing
`moved` in a new, higher version of its own `mod.aon` — Go's `retract`
shape — and resolution of a moved module **refuses**, naming the
destination, rather than redirecting; a name that quietly means
something else is the failure the convention exists to prevent. That
adds a `mod.aon` field and the `module_moved` refusal code to both
ports, and because the check is local it is expressible as shared spec
rows, unlike the network behaviour phase 3 must cover by CLI parity.
The register records it here rather than moving a status, because
nothing had landed. **It has since: 2026-09-16, both ports.** `moved`
is a `pkg.aontu` field, read and refused in `ts/src/mod.ts` and
`go/mod.go` on the local path and in `ts/src/pkg-net.ts` and
`go/pkgnet.go` on the fetch path; `module_moved` is registered class
parse with its own hint in both ports; and `mod-moved-refuses` and
`mod-moved-message` in `test/spec/mod.tsv` are the shared rows this
paragraph predicted,
against the `modmoved` fixture. It landed with G10 phase 3's verbs, as
this paragraph said it would.

Two consequences are recorded now so they are not found later. The
canon-hash contains no module path, so a module republished at a new
path keeps the same pin and locked builds never notice a rename. And a
per-publish namespace check cannot tell a legitimate transfer from
**repojacking** — the attack documented as hitting Go hardest, for
exactly the reason it applies here — so the signing subject is recorded
at first publish and a change of subject is cooldown-gated rather than
routine.

**A second service is admitted in the same commit**, as
[ADR-021](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-021--the-project-hosts-private-packages-with-authenticated-reads):
the project **hosts private packages behind authenticated reads**. This
goes through ADR-019's "each would need its own entry" clause rather
than around it, and the boundary bullets that forbade it — G6's
"no private-registry auth design in v1" and this gap's "no private-module
or auth design in v1" — are amended and reversed respectively in the
same commit. No row moves: nothing was built then, and phase 3's
verbs were still NOT STARTED. (They landed on 2026-09-16; this
paragraph records the state at the ADR's own commit.)

The shape is what keeps it admissible. **The public read path is
unchanged** — static objects, no code, still mirrorable — and the
private tier is additive: a Worker authenticates and redirects to a
presigned URL, never serving bytes itself. Membership is delegated to
the forge exactly as ownership already is, so the project runs no
accounts, teams or invitations. And **ADR-019's constraint 1 survives
verbatim**, which is the load-bearing part: a locked build contacts
neither service, so even a paid, authenticated tier cannot stop anybody
building. What is genuinely new is custody of confidential
configuration, an availability commitment, and metering — recorded in
the entry as costs rather than left to be discovered.

**2026-09-06: the provider is separated from the contract**, as
[ADR-024](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-024--the-forges-token-authorises-a-publish-and-sigstore-is-one-provider-of-the-proof-not-its-definition):
a publish is authorised from the forge's own token, verified directly by
the write path, and what a client verifies on first acquisition is
stated in the project's own terms — a signed manifest, a signer the
trust configuration accepts for the package's name, and inclusion in a
`tlog-tiles` log where the configuration requires it — with a Sigstore
bundle as one encoding and the default for public tier-A packages. The
phase-2 client is the log half of that contract unchanged. No row moved:
phase 3 was still NOT STARTED then, and it lands behind a provider seam
that a second, minimal provider — a named key, no log — must prove
before the first third-party publish; the contract's specification lands
in `aontu-lang/mod` under the split rule, ahead of phase 3. The G10
boundary and the G6 signing bullet are amended in this same commit; the
design's amendments are `REPOSITORY.0.md` §3a, §6, §7.6 and §8.4, with
its README recording the change.

Baseline at drafting, for protocol rule 5: `ls test/spec/*.tsv | wc -l`
= **97**, `awk -F'\t' 'NF>2 && $0 !~ /^#/' test/spec/*.tsv | wc -l`
= **3767** (both re-derived 2026-08-30, after G6.2's path-gate rows).

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **1** — decide and document | S | **LANDED** | [ADR-013](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-013--the-project-operates-one-transparency-log-and-nothing-else) (the project operates one transparency log and nothing else, with the five constraints that bound it), [g10-transparency.md](g10-transparency.md) (the design, its six phases and its five open questions), the [G6 boundary bullet](g6-distribution.md#boundary-what-we-will-not-do) amended **in this same commit** to say what it now means — it still forbids a hosted place that keeps module bytes, and it never applied to a log, because the "OCI already provides storage, auth, replication" half of its reasoning has no purchase on a primitive OCI does not provide. Gap table and [index](index.md) rows. The ADR index at the top of `ADR.md` had drifted — it stopped at ADR-008 while 009–012 existed as sections — and is completed here rather than left one row further wrong. **This entry is ADR-013, not 012**: [ADR-012](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-012--an-includes-extension-decides-what-the-file-is-aontu-source-config-data-or-refused) (include extensions) landed on `main` while this branch was open and took the number, which is the second numbering collision this work has hit — [G9](g9-transformation.md) took the gap number the same way. **No code, and that is the phase**: the leaf schema, the checkpoint format and the `aon1-` scheme id's role in surviving a canon change all become compatibility commitments the moment anything is signed, so they are settled before there is a log to migrate. |
| **2** — the transparency client, both ports | L | **LANDED 2026-10-20** | **The TypeScript half is a PORT; the Go half is not.** TypeScript has no transparency-log library, so [aontu-lang/mod](https://github.com/aontu-lang/mod) translates the client subset of `golang.org/x/mod/sumdb/tlog` and `sumdb/note`. Go HAS the real library, written by the people who run Go's own checksum database, so `go/tlog.go` IMPORTS it behind base64-string boundary conversion — about fifty lines of glue and no second implementation. The consequence is the point: the differential suite compares aontu's TypeScript against GENUINE UPSTREAM GO, not against a second reading of one document by one author. `goref/` in the mod repo links the pinned upstream and emits `vectors/tlog.json` — 468 proof cases (268 inclusion, 200 consistency; 720 vector cases in all — this figure read 689 until 2026-09-05 and matched nothing in the file) plus the dense stored-hash array — copied verbatim to `test/vectors/tlog.json` here so both ports are held to the same bytes; mod's CI re-derives it from the pin and fails on any diff. **The rejections are the contract**: 214 of 268 inclusion cases and 160 of 200 consistency cases expect refusal, and the balance is asserted as a property of the suite in both ports so it cannot drift toward all-acceptances. **Pinned at x/mod v0.32.0**, a constraint rather than a preference: upstream raised its own Go floor to 1.25.0 at v0.34.0 while `go/go.mod` declares `go 1.24.7` and CI runs a `1.24` job, so v0.32.0 was taken for the newest release still declaring `go 1.24.0` (it is not: v0.33.0, released 2026-02-09, declares `go 1.24.0` too, so the pin is one release behind — found 2026-09-05) — verified by adding it and confirming the directive did not move. Only the VERIFYING half exists on either side: no `ProveRecord`, no `ProveTree`, no signing. A client checks; a log proves. **Two divergences the work found and closed.** (1) Upstream's `tlog.ParseTree` hardcodes the prefix `go.sum database tree` and refuses every other origin (probed), so it cannot parse a checkpoint for any log but Go's — `TlogParseTree` is therefore the one function implemented rather than wrapped, written to match the TypeScript side exactly on which spellings of a tree size are legal, because a checkpoint is compared as TEXT by witnesses and one size must have one spelling. (2) The TypeScript port opened a note NOBODY KNOWN SIGNED with an empty verified list, where upstream returns `UnverifiedNoteError`; the Go tests caught it and upstream's line won — an error forces handling where a doc comment does not, it keeps the Go side a thin wrapper, and it costs the witness story nothing, because a checkpoint always carries the log's own signature so a usable note always has at least one verified signer. Unknown signers ALONGSIDE a known one are still skipped, which is what makes cosignatures additive. **The shared rows, 2026-10-20.** `ts/src/tlog.ts` is the TypeScript half, over `@aontu/mod@0.0.3` — the port above, published that day over trusted publishing — behind the same base64-string boundary as `go/tlog.go`. The `tlog` mode runs in both runners (`ts/test/spec.test.ts` through `tlogRunGroup` in `ts/test/tlog-vectors.ts`, `go/spec_test.go` through its twin in `go/tlog_test.go`), and `test/spec/tlog.tsv` carries eleven rows, one per vector group: each runs every case of its group through the port's wrappers, fails on the first case whose answer is not the vector's, and pins the group's counts — 594 of the 720 cases, every expectation from both engines agreeing. Twin tests (`ts/test/tlog.test.ts`, `go/tlog_test.go`) hold what a row cannot: malformed hashes, a reader that fails, tile heights, a tile too short for its width, the bounds of a checkpoint. **Departures, two.** (1) **The `tilePath` group is Go's alone**: its 126 cases need upstream's sumdb tile-path encoding, which `go/tlog.go` wraps and `@aontu/mod` keeps off its surface, so `ts/src/tlog.ts` has no twin of `TlogTilePath` — registered in [DIVERGENCE.md](../../DIVERGENCE.md) as "Go sumdb tile paths", with the group run by `go/tlog_test.go` and by mod's own suite. (2) **The probe found a divergence, and Go moved**: Go accepted a checkpoint size up to 2^63−1 where TypeScript refuses one past 2^53−1, the largest integer a number holds exactly. TypeScript is canonical, so `TlogParseTree` now refuses a size past `tlogMaxTreeSize`, and the twin tests pin both sides of the bound. Coverage: 100% in both ports with no new exclusions — lines, branches and functions of `ts/src/tlog.ts`, every function of `go/tlog.go` (two arms closed by tests a first draft missed: a reader that fails, a checkpoint whose root is malformed) — and 100% lines, branches and functions in the mod repo. **Regraded PARTIAL 2026-09-13**, from LANDED, because the phase's shared spec mode did not exist and its TypeScript half was not in `ts/`: by the definition at the top of this file, a phase whose behaviour is in one port, with no shared rows, is partial whatever its coverage. **LANDED again 2026-10-20**, in the commit that added the rows, as the regrade said it would: by rows, not by a publish. |
| **3** — `sync`, `get` and `publish` against the repository | L | **LANDED 2026-09-16** | **Renamed 2026-09-04, channel settled.** The OCI channel this row named was foreclosed by the no-bytes constraint, and the no-bytes design was then itself superseded by [ADR-019](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-019--the-project-stores-module-bytes-and-federates-the-log): the verbs now read and write a project-operated repository of static, GOPROXY-shaped objects, with `publish` signing through `cosign sign-blob` over a Fulcio identity and storing the Sigstore bundle beside the archive. **Two pins are now checked, in a specified order** — the archive digest before parsing, the canon-hash after evaluating — which is the pre-parse gate the meaning-hash design otherwise lacks, and which makes a client that checks only the cheap pin a defect rather than an optimisation. Everything below this line is unchanged by the renaming. The two verbs G6.3 could not land. The [ADR-002](../../ADR.md) problem is solved by a seam — a total transport (`PkgHttp` in `ts/src/pkg-net.ts`, `PkgHTTP` in `go/pkgnet.go`; the design called it `ModuleFetch`, a symbol in neither port) injected as `ModuleFs` and `ModuleEval` already are, every decision above it, a thin adapter below carrying an argued exclusion. A `(module, version)`-keyed download tree feeding the canon-keyed store, because the canon-hash cannot address a module that has not been fetched yet. **Closes the cache-identity hole** — the user cache is keyed by canon-hash alone, which carries no module path or version — before anything writes the cache. **Amended 2026-09-06 (ADR-024):** the bundle is verified as one encoding of the project's own proof contract, behind the fetch seam, with a second minimal provider proving the seam before the first third-party publish; and the write path decides admission from the forge's token, not from the certificate. **Landed 2026-09-16 under [ADR-039](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-039--the-package-system-has-one-vocabulary-one-set-of-files-and-three-pins), both ports.** `ts/src/pkg-net.ts` and `go/pkgnet.go`: the network sits behind one injectable transport (`PkgHttp` / `PkgHTTP`, `get` and `post`), with a directory transport for tests and `publish --to <dir>`, and `defaultHttp` / `DefaultHTTP` the thin adapter below it (status 0 on a transport failure), so every decision is covered without a socket. The acquire order is the specification's: version list, the client's own `seen` records (a version seen before and absent now is `list_rollback`), advisory, selection under the seventy-two hour cooldown timed from the repository's first-seen time (explicit versions bypass; private names skip), manifest (`response_mismatch` when it names another package or version), proof (the Ed25519 key provider verifying `aontu-signature/v1\n<digest>\n` under the `repo.trust` entry naming the signer; the Sigstore provider refused by name until built; `inclusion: required` refused as unverifiable), archive digest before parsing, canonical unzip under the allowlist and caps, file manifest, the package's own dependencies first, evaluation in a scratch tree with the transitive lock, canon check, then store, download and `seen`. Verbs: `sync [--frozen]`, `add`, `get <pkg>[@v]`, `remove`, `why`, `publish [--yes] [--key] [--token] [--to] [--write] [--against]`, `pkg outdated`, `pkg serve [--listen] [--upstream]` (serves the read-path layout byte for byte on a loopback address, proxies a miss, `x-aontu-stale`), `pkg keygen <file>`. New codes on the reports beyond the specification's: `fetch_failed`, `archive_not_canonical`, `config_invalid`, `key_invalid`. The CLIs print byte-identical text for every verb, verified against a local `pkg serve` registry; use case 11 section G is the live version. **Departures:** (1) the cooldown is timed from the repository's `seen`, not the client's first observation (ADR-039 part 9). (2) A store tree keeps its own closure lock, so a package with dependencies verifies from the cache alone; the vendored copy drops it. (3) `sync` reads every held package before it requests anything, so a held dependant's bid raises a version before that version is fetched, and `--frozen` refuses only when no pending package is at its locked version. |
| **4** — trusted publishing, and the gate that already exists | M | **LANDED 2026-09-16** | OIDC from CI binding a release to a workflow identity; `mod manifest --against`'s [G3](g3-subsumption-evolution.md) breaking check wired into publish; a cooldown before a new version is selectable by default. Sequenced ahead of the service deliberately: it addresses first-observation capture and account compromise, which dominate real incident reports and which a log does not address at all. **Amended 2026-09-06 (ADR-024):** the binding is verified from the forge's token directly by the write path, with any certificate required to agree. **Landed 2026-09-16, the client half in both ports.** `publish --token <file>` carries the forge's OIDC token to the write path and copies its claims into the manifest's `publisher` block, so the binding is verified from the token by the write path, with any certificate required to agree (ADR-024); the write path itself is `aontu-lang/system`'s Worker, recorded there. The gate is wired at the one place versions are minted: `publish` fetches the highest version the repository holds, acquires it as any consumer would, and runs `pkg manifest --against` it, all three components (G6.4's 2026-09-16 note); a breaking candidate is `verdict: breaking`, exit 1, and nothing is sent. The cooldown is landed as phase 3 records it, and `pkg outdated` and `get` report `cooldown_pending` rather than silently applying it. Predecessor gates the local repository too: `publish --to <dir>` reads the directory it writes. |
| **5** — ~~the log service~~ → the repository service | L | **RETIRED as designed, 2026-09-04** | **The project will not run a log.** [ADR-019](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-019--the-project-stores-module-bytes-and-federates-the-log) federates it to Sigstore's Rekor v2, which is GA and served as C2SP `tlog-tiles` static objects with `sumdb/note` checkpoints — **the exact format phase 2 already verifies**, so the client half is unaffected and gains value: it becomes the verifier for a log somebody else runs, signs and staffs. This retires the sequencer, the append path, the checkpoint signing, the witness recruitment, key custody (ADR-013's own "most likely to be deferred and least survivable if it is") and the unanswered objection that a Worker's secrets are readable by whatever is deployed to it. What replaces this row is a repository whose read path is static objects with no code on it, and whose write path authenticates a publisher and stores what they upload. **The service still fetches nothing, parses nothing and evaluates nothing** — that boundary, not the no-artifacts one, is what holds the ingestion threat model shut. The split rule is unchanged: rate limits, quotas and runbooks in `aontu-lang/system`, and **nothing a client relies on to verify may live there.** The new obligation this row acquires is not infrastructure but moderation — malware, takedowns, retraction and an abuse contact with a named responder, specified in [`REPOSITORY.0.md`](https://github.com/aontu-lang/system/blob/main/sketch/design/REPOSITORY.0.md) §7 and shipping **with** publish, not after it. |
| **6** — witnesses and hardening | M | NOT STARTED | **Rewritten 2026-09-16 for the federated design.** The log is Sigstore's, so its cosignatures, checkpoint gossip and witnesses are theirs to run and phase 2's client to verify; nothing here builds a witness. What remains this project's: mutation alerting on the repository (the client's `seen` records already refuse a version that disappears from the list, `list_rollback`, landed with phase 3; an auditor that replays the version lists and the transparency log against each other is not built), the git mirror of the read-path layout for availability and public replicability, and the hardening a first third-party publisher forces: rate and size limits on the write path, `subject_changed` and `runner_changed` surfaced to consumers, the escape hatch for an intended outcome change ADR-022 left open. Last deliberately: at zero third-party publishers every item here is cost with no incident to answer. |

**One design was reviewed and not adopted.** A "Forge Tag Transparency
Registry" proposal — identity from Git tags, the service fetching and
hashing source trees — was reviewed on 2026-08-30 and rejected on the
substrate while its transparency layer was kept. Three independent
grounds, each sufficient: aontu module paths are domain-based and
cannot address a forge repository without Go's `?go-get=1` vanity
protocol, which puts arbitrary DNS holders inside the trust base; its
security-critical field was a byte-level tree digest, and both ports
enforce exactly one pin, the canon-hash, with no byte-digest
verification path anywhere; and every hard problem it carried —
archive-versus-tree divergence, `.gitattributes`, symlinks, submodules,
Git LFS, SSRF, decompression bombs, forge quotas, size budgets over a
Worker isolate — was a consequence of the service downloading source,
and disappears when it does not. The review's own reasoning is in
[g10-transparency.md](g10-transparency.md#design-space).

## G11 — the offline agent on-ramp

Opened 2026-09-09, and it is the question [G7](g7-machine-access.md)
did not ask. G7 settled whether an agent can CONSUME a definition —
`get`, `why`, `set`, `hash`, the MCP server — and all seven phases
landed. G11 asks whether an agent can ARRIVE at one: what it can learn
about aontu from aontu alone, offline, holding the binary and nothing
else. Design is [g11-agent-onramp.md](g11-agent-onramp.md).

The measurement that opened it, driven cold against the Go binary at
`f661a87`: `&` — the map template, the one construct an ontology
cannot be written without — occurs **zero** times in `--help`, while
`template` occurs fourteen times and names a different feature every
time. `aontu help` answers `cannot read help: open help: no such file
or directory`. All 157 registered error codes carry a hint text and
none can be looked up. And the defect the gap exists for: a schema
written with the wildcard every neighbouring tool uses (`"*"`, a
literal key in aontu) constrains nothing, and `aontu vet --partial`
answers `verdict: valid`, exit 0, over data that violates it — **a
check that examined nothing is byte-identical to a check that
passed**.

The principle is not new here, only ungeneralised. G8 phase 6 already
ruled it for one verb: "`--check` is REQUIRED — `aontu trim f.aontu`
reads as 'trim this file', and doing something else silently is worse
than refusing."

**All seven phases landed 2026-09-09**, in both ports, in the commits
that changed these rows. An offline agent can now learn the language
from the binary (`aontu help language` carries `&:`), is told when it
has mistyped a verb instead of being told a file is missing, can look
up any code a report hands it, is told when `view` or `relations` did
nothing rather than being answered silently (`render` was told too
until ADR-038 deleted the verb, and ADR-040's rebuilt one has no
vacuity signal — see the phase 4 row), can start from a working
document instead of inventing one (`aontu init`), reads
the default entry point as an object like every other verb
(`--format json`), and — **phase 5, the one the gap was opened for** —
can ask what a check actually examined and gate on the answer.

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **1** — `aontu help [topic]`, the teaching pack embedded | M | **LANDED 2026-09-09** | `aontu help [topic] [--format text\|json]` in both ports (`ts/src/cli.ts` `runHelp`, `go/cmd/aontu/help.go`), serving five topics from an EMBEDDED corpus: `tasks`, `language`, `examples`, `codes`, `grammar`. The corpus is generated by `ts/scripts/helpdoc.cjs` (`make helpdoc`, which `make build-ts` runs) from `docs/skill/*.md` and `grammar/aontu.abnf` into `ts/src/helpdoc.ts` and `go/cmd/aontu/helpdoc/`, and BOTH suites assert the embedded copy is byte-identical with its source (`ts/test/helpdoc.test.ts` corpus-is-identical-with-its-sources, `go/cmd/aontu/help_test.go` TestHelpdocCorpusIsIdenticalWithItsSources); a third case asserts the two ports stage the same topics in the same order. **`docs/skill/tasks.md` is new content**, the vocabulary bridge: the caller's words (ontology, schema, validate, model) on the left, the verb on the right. **Departures, three.** (1) The Go copy is COMMITTED under the package rather than read from `docs/skill/`: `//go:embed` cannot read above its own package directory, so this is the only mechanism, and given one copy is forced the choice was one generated copy asserted byte-identical over two hand-maintained ones — the `sigdecl` precedent (`test/spec/signature.tsv` → `go/sigdecl.txt` + `ts/src/sigdecl.ts`) applied to prose. (2) Each staged file KEEPS ITS SOURCE BASENAME, with the topic→file mapping in a generated `helpdoc/index.tsv`, so a reader can see which repository file each came from and `aontu.abnf` does not arrive wearing a `.md` extension. (3) The tool help gained a NEW TO THE LANGUAGE? block naming `&:` directly, because the topic list only helps a caller who already ran `aontu help` — and the whole finding is that they run `--help`. 17,840 bytes of corpus against a 9.4 MB binary. **A parity gate that did not exist before**: `helpText` and `HELP` were already byte-identical and nothing asserted it, so a verb documented in one port and not the other would have shipped silently; `ts/test/helpdoc.test.ts` the-tool-help-is-identical-in-both-ports now pins it. **And the internal documentation gained a gate**, because serving the skill sources from the binary makes them shipped artifacts: `ts/test/capability-review.test.ts` machine-checks the STRUCTURE of this register — the summary table derived from the rows it summarises, every gap document required to have a section here and a row in index.md, every LANDED row required to cite a path or a symbol, the `G1–Gn` range current in the four files that quote it, and every link resolved. It found a stale range on its first run. Whether a pin is TRUE stays protocol rule 1. |
| **2** — the one-argument mistyped-verb hint | S | **LANDED 2026-09-09** | `looksLikeVerb` + `nearestVerb` in both ports (`ts/src/cli.ts`, `go/cmd/aontu/help.go`), reached from the bare command's file-read failure (`runFile`, `run`). A single unreadable argument shaped like a bare word (no separator, no extension, no leading dash) is reported as a verb at exit 2 with the nearest verb named, where it previously answered `cannot read help: open help: no such file or directory` at exit 1. The nearest-verb metric is restricted Damerau-Levenshtein, mirrored function for function between the ports, over a sorted verb list so a TIE resolves identically in both. **Departures, three.** (1) The cap grows with the word and stops at three (`1 + len/4`, capped): open question 4 asked for the metric and this is the answer — an uncapped nearest match on a three-letter typo names something unrelated with confidence, and `aontu ontology` correctly suggests NOTHING. (2) The test is SHAPE, not existence, so `./help`, `help.aontu`, `/tmp/help` and `sub/help` keep the file diagnosis and its exit 1 — the escape hatch the subcommand dispatch already documents. (3) `KNOWN_VERBS`/`knownVerbs` is a SEPARATE list from the dispatch, because the dispatch arms have three different signatures and cannot be a table; both live beside the dispatch (`ts/src/cli.ts`, `go/cmd/aontu/main.go`), while the `go/cmd/aontu/help.go` cited above holds Go's `nearestVerb` and not its `looksLikeVerb`; `TestKnownVerbsAllDispatch` and `known-verbs-all-dispatch` run every listed name and require it not to fall through, which is what stops the two drifting. |
| **3** — `aontu explain <code>` | S | **LANDED 2026-09-09** | `aontu explain <code>` and `aontu explain --list [--format text\|json]` in both ports (`ts/src/cli.ts` `runExplain`, `go/cmd/aontu/explain.go`) over new engine exports `ExplainCode`/`Codes` (`go/hints.go`) and the already-exported `hints`/`codeClasses` (`ts/src/hints.ts`). Both suites assert EVERY code in `test/spec/errcodes.tsv` resolves, reading the registry from the shared TSV rather than the engine table so the test can fail when the two disagree instead of agreeing with itself. **The design said the hint table was complete and it is not**, which the phase found by running the code rather than reading it: the registry has 157 rows, `ts/src/hints.ts` has 130 texts and `go/hints.go` 131. So **the REGISTRY is the list, not the hint table** — `codeClasses` is set-equal with the TSV in both ports, the hint tables are not in parity with each other, and listing from them would make the verb differ between ports over something that is not about what either can report. The 27 registered codes with no text were made VISIBLE, marked `(no text)` in the listing, flagged `explained: false` in the JSON, and answering `(no explanation text is registered for this code)` rather than an empty block; writing those texts was a work item this phase created rather than discharged. **That work item is now discharged.** Every code in the registry carries explanation text, in both ports and byte-identical between them, and a gate in each suite (`explain-text-is-complete-for-every-registered-code`, `TestExplainTextIsCompleteForEveryRegisteredCode`) fails when a code is registered without one — so the hint tables no longer differ from each other, and the registry cannot regrow a bare code silently. The two display arms that answer a bare code are kept, because the registry is append-only, and are covered directly rather than through a registry that no longer reaches them. **The verb also takes the prefixed spelling**: a report prints `[aontu/constraint]` in its brackets and the repair loop says to look up what is in the brackets, so `aontu explain aontu/constraint` answers as `aontu explain constraint` does, under the registered spelling. **Departures, two.** (1) A dynamic code (`func:upper`, `op[+]`) is registered THROUGH the prefix it extends and carries that prefix's text: the suffix names the operator, the explanation is the prefix's. (2) `decimal_syntax`'s hint was added to `ts/src/hints.ts` — a code this port never raises — because since this phase the table is a LOOKUP surface as well as a message source, and a code in the shared registry must answer the same in both ports or an agent that met it under one binary learns nothing from the other. The entry is never read on an error path. Recording it in `test/spec/divergent.tsv` was rejected: the ledger's own rule is that a divergence is a bug and the default response is to fix the engine. |
| **4** — vacuity signals on `view`, `render`, `relations` | M | **LANDED 2026-09-09** | One helper per port (`vacuous` in `ts/src/cli.ts` and `go/cmd/aontu/main.go`) and three call sites each at landing: `relations` over a document declaring none, `render` that produced no unit, `view` whose figure is what the same kind draws for `{}`. **Two call sites each today**, and the loss is recorded rather than quietly absorbed: `render`'s went with the verb in `43c145c0` (ADR-038), and the `render` [ADR-040](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-040--aontu-render-writes-the-component-tree-through-jostraca-in-both-ports) rebuilt writes a component tree through jostraca and signals nothing when the tree is empty. Re-adding it is a port-native case's worth of work in both ports — a vacuity signal is stderr text, which is why this phase has no shared rows — and nobody has asked. Everything goes to **stderr**, so no `--format json` stdout contract changes, and no exit code and no verdict word moves — what changes is that the caller is TOLD. Port-native cases in both command suites (`vacuity-signals-on-view-render-relations`, `TestVacuitySignals`), each with the NEGATIVE: a document that does declare says nothing. **Departures, two.** (1) `relations` counts its declarations in the ENGINE rather than the command: `RelationOptions.count` asks for it during the run the verb already makes (`RelationReport.declared`, a pointer in Go so `omitempty` cannot drop a zero), because `ctx.reldecls` knows the answer exactly and deriving it in the CLI would be a second evaluation and a second definition of "declared". The field is absent unless asked for, so the JSON report is unchanged for every existing caller. (2) `view` does not carry a per-profile notion of "empty" — text draws nothing, mermaid still draws `flowchart LR`, the matrix still prints its count line — so it **asks the same kind to draw `{}` and compares the texts**. Equal texts mean this document contributed nothing, whatever the profile, and the cost is one drawing of the cheapest document there is, only on a run that drew a figure at all. |
| **5** — `vet --coverage` and `--strict-coverage` | L | **LANDED 2026-09-09** | The phase the gap was opened for. `VetCoverage` on the report and `Coverage`/`CoverageAt` on the options in both engines (`ts/src/vet.ts` `vetCoverage`, `go/vetcover.go` `vetCoverageOf`), with `--coverage`, `--strict-coverage` and `--coverage-at` in both CLIs. Eight shared rows in `test/spec/vet.tsv`, written through the existing five-column `vet` mode by putting the run's knobs in the golden's `opts` — no new mode was needed — and parity-probed: the goldens were generated from the canonical engine and the Go runner passed them unmodified on the first run. Port-native CLI cases in `ts/test/cli.test.ts` and `go/cmd/aontu/vet_test.go`; the executed transcript is `docs/how-to/validate-in-ci.md`. **The report is ABSENT unless asked for**, so every one of the 100+ vet rows written before this phase compares exactly as it did, and the accounting costs nothing by default. **Departures, four.** (1) **`vacuous` is about LEAVES, and the design was wrong.** The design said "no schema path constrained any data path"; measured that way the headline failure answers `false`, because the `"*"` schema does declare `entity` and that container path matches. A leaf is where a value lives and a container match constrains no value, so `checked` counts data leaves and `vacuous` is true when none was constrained over a document that HAS leaves — a document with none was not vacuously checked, there was nothing to examine. (2) The field names are `checked`/`leaves`/`declared`/`unchecked`/`unused`/`vacuous` rather than the design's `schema_paths_*`, to sit in the same register as `render --coverage`'s `read`/`dead`/`unruled` — a surface since deleted with the render road (ADR-038; `unruled` appears nowhere in either port now, and `render`'s usage line carries no `--coverage`), so the names outlived the vocabulary they were chosen to match — and the two lists are the SHALLOWEST paths for the same reason its `dead` was: a subtree nothing constrained is named once, not once per leaf. (3) The accounting is STRUCTURAL — what the schema declares about the data — and not a reading of the meet, which would count a value the data supplied to itself as covered, the opposite of the question. It is measured BEFORE the meet, because the meet consumes its operands and under `--at` the anchor is the left operand; the data side is its own evaluation so a document reaching its values through `@"..."` is measured on the paths it actually has. (4) `--strict-coverage` and `--coverage-at` IMPLY `--coverage`: a gate cannot fire on what was never measured, and requiring both flags is a usage trap with one correct answer. The verdict WORD never changes — only the exit code, and only under the flag — so nothing that passes today starts failing. **What the ADR-002 gate cost, and what it settled:** the two walks were written with the identity guard `walkVals` carries, and neither port could reach it. `walkVals` needs one because it walks values unification MINTED — findings, conjunct operands, disjunct trials; these walks descend a SETTLED bag through `peg` and `spread` alone, and an alias, a repeated spread, a list of references and a recursive residual were each probed and share nothing. `canon` already walks the same edges with no guard, on every one of these values, so the acyclicity is relied on repository-wide. Both guards were REMOVED rather than marked: TypeScript's covcheck can suppress a line and not a branch arm, which is the gate saying the same thing. Two more dead arms went with them — a nil check on a value only ever reassigned to a non-nil child, and an empty-path return the data walk cannot produce — and a leftover `-1 !== cut \|\| true` that was always true. |
| **6** — `aontu init` | S/M | **LANDED 2026-09-09** | `aontu init [dir]` in both ports (`ts/src/cli.ts` `runInit`, `go/cmd/aontu/init.go`), writing the trio `model.aontu` (an entity map constrained with `&:`), `data.aontu` (an instance that holds) and `check.sh` (the four checks, `vet --strict-coverage` first). The trio lives in `docs/skill/init/` as real files and is staged into both ports by the generator that stages the teaching pack (`ts/scripts/helpdoc.cjs`, `make helpdoc`), so the two write the SAME BYTES; both suites assert the staged copy is byte-identical with its source, that the ports stage the same files in the same order and mode, and that the emitted documents pass their own `check.sh` (`init-writes-a-trio-that-checks-itself`, `TestInitWritesATrioThatChecksItself` — the Go case reads the four commands OUT OF the emitted script rather than copying them). **Departures, three.** (1) The MODE rides in the generated index (`helpdoc/init/index.tsv`, `name\tmode\tfile`): a scaffold whose script has to be `chmod`'ed before it runs is a scaffold with a step missing, and the mode is asserted on both the staged record and the written file. (2) It checks EVERY member for existence before writing ANY of them, so a refusal cannot leave a half-scaffolded directory — a state neither the caller nor a re-run can reason about. (3) The starting model is asserted to use `&:` and NOT to carry a quoted `"*"` outside its comments, because a starting document that reached for the wildcard would teach the exact failure the gap was opened for. `--help` gained a NOTHING TO EDIT YET? block, in both ports, so the door is visible from the page an agent actually runs. |
| **7** — `--format json` on the bare command, `agentsmd --depth` | S | **LANDED 2026-09-09** | `--format text\|json` on the bare command in both ports (`emitEval` in `ts/src/cli.ts`, `emit` in `go/cmd/aontu/main.go`), answering `{aontu, findings, ok, out}` on stdout in either verdict — the same envelope `get` uses, for the same reason. `--depth <n>` on `agentsmd` in both ports and engines (`AgentsMdOptions.depth`/`Depth`), default 2 and unchanged, and the stanza gained a line pointing at `aontu help language`; the five golden stanzas in `test/spec/agentsmd.tsv` moved with it, which is what proves the two ports gained the same line. **Departures, three.** (1) The finding carries **the headline only and no `hint`**, and both are parity decisions: the frames under the headline are drawn for a person reading a terminal and only the first line is held to byte parity, and the hint TABLES are deliberately not in parity while the code registry is (phase 3) — a hint here would make the ports answer differently for a code only one of them explains. `aontu explain <code>` is where the hint lives. (2) The `class` comes from the REGISTRY (`codeClass`, `ExplainCode`) rather than from the nil, because the registry is what both ports hold set-equal to `test/spec/errcodes.tsv`; the existing `evalFailure` path hardcodes `reference` and reports the whole frame text, which is why this is not routed through it. (3) An error the engine did not collect — `exactJSON`'s circular refusal, a foreign object claiming to be an `AontuError` — carries NO finding rather than an invented code, and answers with the text alone. `out` is exactly what the text form prints (empty on failure), so `--canon` still chooses what the answer IS while `--format` chooses how it is wrapped. |

## G12: JSON Schema fidelity

Opened 2026-09-30, and it is the review's null hypothesis taken up
directly: JSON Schema 2020-12 plus prose is the strongest competitor
for "ground truth for agents", and what aontu adds (unification,
subsumption, located conflicts, hashing) reaches a schema that already
exists only if that schema can cross into aontu and back without
changing meaning. Design is [g12-jsonschema-fidelity.md](g12-jsonschema-fidelity.md).

The measurement that opened it, driven against both CLIs at `7619130`:
there is no importer; the exporter differs from the model in seven
places while reporting `ok` (#300), and an alias exported as a
required property that each port spelled differently (#301); a required
key met with an optional one answers optional (#298); an optional key
holding `nil` drops a supplied value under evaluation and refuses an
absent one under `vet` (#299); and `must`, aontu's only general
predicate, asks whether a value can unify with its argument, where JSON
Schema asks whether it already is an instance. Of 105 keywords and
aspects inventoried, five cross exactly today. Two of those defects
split the ports and were fixed with the document rather than listed in
the divergence ledger: the exporter skips alias slots
(`js-alias-is-not-a-property` in `test/spec/jsonschema.tsv`), and `vet`
no longer reads spread templates (`vet-nil-in-*-template-*` in
`test/spec/vet.tsv`). Neither closed its issue, and no phase row moved
for them; phase 1 closed three of the four exporter issues the day
after.

A review on 2026-10-06 (#311) probed the design's premises against
both CLIs and recorded eight decisions in the design document (its
"Resolved" list and the sections it names). It was written against
`main`, which did not yet carry phases 1 to 8, so it planned the
exporter's carriers as phase 4 and renumbered the rest. Reconciled on
2026-10-08: the landed phases keep the numbers their commits, ADRs and
changelog entries carry, the carriers are phase 9, which also takes over
the `$defs`/`$ref` export the recursion design's P2 left open, and
phases 10 to 18 are the review's. Its decisions widened the pins of
four landed phases, 1, 3, 5 and 8, which read PARTIAL until the work
they add lands, and #310 joined phase 1, which had already fixed it.

The automated review of #309 found four defects in the landed phases,
fixed on 2026-10-08 in both ports with rows from both engines. An object
root carrying annotations, a deprecation or a count lost its `%root`
alias and cut its recursion to `any` (phase 3): the declarations now sit
in the map the root rides or meets, which also fixed a stack overflow
in both ports on any root meet that declares an alias, and a recursive
alias with a count that answered `incomplete` at an empty level
(`alias-root-*` in `test/spec/alias.tsv`, `recursion-count-*` in
`test/spec/recursion.tsv`, `jsi-ref-root-*` in
`test/spec/jsonschema-import.tsv`). A Band B atom refused the `boolean`
kind (phase 5), and the same probe found a residual in the number
domain canonicalising as one that admits a string, a shared `aon1-`
hash for two meanings (the `*-boolean-kind*` and `*-number-domain-*`
rows of `test/spec/constraint-nof.tsv` and
`test/spec/constraint-when.tsv`). A logic atom beside an untyped
schema's counted object branch answered `incomplete`, fixed by the same
progress rule (the `vet-no-fill-untyped-*` rows of
`test/spec/vet.tsv`), and the TypeScript admission trial generated its
value before evaluating it, where Go's evaluated first
(`vet-no-fill-data-holding-*`). Covering that fix found `vet --no-fill`
answering `valid` for data that does not evaluate on its own, which the
admission trial refuses, in both ports; the data's own failure is now
the finding (`vet-no-fill-data-that-needs-the-schema`).

| Phase | Size | Status | Pin |
|-------|------|--------|-----|
| **1**: a truthful exporter | S | **LANDED** | `ts/src/jsonschema.ts` and `go/jsonschema.go`, rewritten arm for arm, and the `neq` arm of the Go constructor (`go/constraint.go`), which left the first argument's domain behind on an invalid call where TypeScript left none. Forty-two rows added to `test/spec/jsonschema.tsv` and nine re-pinned, every expectation re-derived from both CLIs by one script and diffed, so no row was written from one engine; the #297 entry is out of `test/spec/divergent.tsv`; `use-cases/14-jsonschema-export`, `docs/how-to/export-json-schema.md` and `docs/reference-api.md` moved with the output. #295 (a string bound is a loss, never an invalid `minimum`), #296 (a count beside a map is `minProperties`/`maxProperties`, beside a list `minItems`/`maxItems`, neither a loss) and #297 are closed; #300's five non-number rows are: an open written list (`items: false` only under `close()`), `prefixItems` beside `items`, count bounds that honour `above`/`below` and exclusions that export as `not` both bounds, a bare `*1` as `type: integer` with `default: 1`, and `enum` deduplicated by JSON value. The phase's own list landed too: the exact-endpoint rule, `nil` as `false`, `map` and `list` as `object` and `array`, the read-through of an `ExpectVal` (the member a second map literal expects, which exported `{}` as `unresolved`), and the `type` fold for bare kinds. **Departures, four.** (1) **#300's two number rows move to phase 4.** The design says the `integer` and `float` kinds report a loss, since `type: integer` admits `1.0`; the mismatch is the number model's and sits in every numeric position (`const: 1` admits `1.0` too), and the design resolves it systemically with `vet --exact-numbers` (phase 3) rather than a loss on every number, which would make `lossy` the verdict of every schema with an integer in it and drown the losses a reader can act on. #300 stays open for those two rows until phase 4 decides them. (2) **A mixed-domain `neq` exports `false`, not `not: {enum}`.** The issue guessed `not: {enum: [1, "a"]}` with no `type`, which would need the call to MEAN something; both ports mark it invalid at construction and refuse every peer, so the model admits nothing there and `false` is the exact schema. Whether `neq` should span domains is a G1 question, not an exporter one. (3) **The exact-value rule reached literals.** `0d1e400` as a `const`, a `default` or an `enum` member is omitted with a loss: Go refused to serialise `+Inf` and answered no JSON at all, TypeScript wrote `null`. (4) **Count bounds round inward to whole numbers** and a zero lower bound is omitted: `len(min(1.5))` exported `minLength: 1.5`, which 2020-12 does not allow, and now exports `2`; `[&: integer] & len(max(3))` no longer carries a vacuous `minItems: 0`. #310, filed against `main` on 2026-10-06 while the review was reading the plan, is departure (4)'s own case, `len(min(1.5))` exported as `minLength: 1.5`, so it closes with this phase. **Widened on 2026-10-06, and met on 2026-10-08.** The review (#311) replaced the exact-endpoint rule with the exact-number rule of the design's section 4, and both ports now follow it, which retires departure (3): an exact literal, `enum` member, endpoint or divisor exports as its own digits with no loss and no double between, `0d1e400` as its 401 digits, and an `enum` keeps one member per JSON value. The report holds a `JSON.rawJSON` value in TypeScript and a `json.Number` in Go, `exactJSON` writes a raw value's text, and both spec runners read a golden's numbers exactly. Only a `biginteger` or `bigdecimal` kind stays a loss, whose reason now says that no JSON Schema type admits one leaf of a number. Fifteen rows in `test/spec/jsonschema.tsv` and `test/spec/constraint-mulof.tsv` re-pinned from both engines, nine of them renamed for what they now pin. |
| **2**: the engine prerequisites | M | **LANDED 2026-10-01** | Required wins in the meet, [ADR-045](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-045--required-wins-in-the-meet): the key merge in `ts/src/val/MapVal.ts` and `go/mapval.go`, and the parse-time statement merge in `ts/src/lang.ts` (`REQUIRED_MARK_KEY`), where Go reaches the meet through `mergeVals`. A written `nil` under an optional key forbids the key, [ADR-046](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-046--a-written-nil-under-an-optional-key-forbids-the-key): `literalNilRefuses` in both map meets, and `collectNils` in `ts/src/walk.ts` and `go/walk.go` skipping the nil nobody supplied. An alias declaration is not a key (#301): the duplicate-key merge hook in both parsers sets a declaration aside when a data key spells its name (`aontu_alias_vals`, `aliasValsKey`) and the map's close lands it under its scoped key, so a second declaration still meets the first. A `$` followed by anything but a name or a path refuses where it is written with the new code `var_name` (#302), raised by the `dollar-prefix` arm in both parsers, with its `errcodes.tsv` row and hint text in both ports; TypeScript's dead `var[` arm is gone. Twenty-four rows re-derived from both ports by one script and diffed: the `required-wins-*` and `optional-nil-*` rows of `test/spec/optional.tsv`, `test/spec/vet.tsv` and `test/spec/subsume.tsv`, the `alias-slot-*` rows of `test/spec/alias.tsv`, the `var-name-*` rows of `test/spec/edge.tsv`, and six rows the meet moved (`optional-merge-canon`, `canon-symbolic`, the `refer-conjunct-behind-a-spread` trio and `lang-markdown-hash`). The #302 ledger entry is removed. **Departures, three.** (1) **Alias slots did not move to a side table.** The issue proposed one; the collision was in the parser, where a declaration and a data key of one name shared a slot in the map node before the rename to the scoped key, so the fix is in the merge hook that joins duplicate keys, and the slot keeps its scoped key in `peg`, which no source key can spell. (2) **A hash moved.** A value supplied for an optional key now makes the key required in the result, as the lattice requires, so the canon of every such document changes once, and `aontu:lang/markdown` is one; the ADR records it. (3) **`var_name` is a new code rather than one meaning for `var`.** The design asked for one code in both ports; `var` means an unbound variable at generation, which this is not, and a parse-class code with its own text says what to fix. |
| **3**: the importer core, the admission trial and the harness | L | **LANDED** | The importer, [ADR-047](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-047--the-json-schema-importer-owns-the-meaning): `importJsonSchema` in `ts/src/jsonschema-import.ts` and `ImportJSONSchema` in `go/jsonschema_import.go`, each with its own JSON reader (`parseJson`, `parseSchemaJSON`) that keeps every number's text and refuses a duplicate key, and `aontu jsonschema import` in both CLIs (`runJsonSchemaImport`). It carries the kind split, `type`, `enum`, `const`, the bounds and counts written by value, `minLength`, `maxLength`, `pattern` stages one and two, `properties`, `required`, the three key spreads guarded by `match(key(0), ...)`, `prefixItems` and `items` as one index-guarded list spread, `allOf`, boolean schemas, and local `$ref`, `$defs` and `$anchor`, with `jsonschema_duplicate` for a repeated anchor. The admission trial is `admits` in `ts/src/admit.ts` and `Admits` in `go/admit.go`; `vet --no-fill` raises `vet_filled` (`filledFindings` in `go/vet.go`), and `vet --exact-numbers` reads data numbers through `readExactNumber` (`ts/src/val/numkind.ts`, `go/exactnum.go`). Three codes with their `errcodes.tsv` rows: `jsonschema_schema`, `jsonschema_duplicate`, `vet_filled`. The `jsonschema-import` mode in both runners and `docs/shared-spec.md`, with 134 rows in `test/spec/jsonschema-import.tsv`; 52 more rows across `alias.tsv`, `containerkind.tsv`, `disjunct.tsv`, `errcodes.tsv`, `fmt.tsv`, `map.tsv` and `vet.tsv`, every expectation from both engines agreeing, and 464 import reports, every suite schema and a set of hostile inputs, byte-identical between the two CLIs. The 2020-12 suite is vendored in `test/vectors/jsonschema/` and run by `ts/test/jsonschema-suite.test.ts` and `go/jsonschema_suite_test.go`: 1,906 tests, 1,407 passing and 499 covered by the 315 rows of `skips.tsv`, whose bound both runners hold at 400. `docs/how-to/import-json-schema.md` and the `aontu jsonschema import` section of `docs/reference-api.md`. **Departures, six.** (1) **A reference through a root that is not a map is cut.** An alias is declared in a map, so such a root copies each target in place and a reference that reaches itself through it is cut with a loss; two suite groups are listed skips, and the design's section 10 and open question 8 say so. (2) **The suite came from PyPI.** The design names the upstream repository; this environment reached PyPI and not GitHub, so the copy is the `json/` tree of the `jsonschema` 4.26.0 source distribution, pinned by its digest, which pins one upstream commit. (3) **`jsonschema_schema` landed here, not in phase 15.** The import needs a refusal for text that is not JSON, a root that is neither an object nor a boolean, and a keyword holding the wrong JSON type; phase 15 widens the same code to validation against the meta-schema. (4) **`type: "integer"` is the `integer` kind until phase 4.** Section 2 writes `mulof(1)`, which is phase 4's builtin; under `--exact-numbers` the kind already admits `1.0`, and section 2 now says so. (5) **The suite found five engine faults**, fixed in both ports where either was affected and listed in ADR-047: a map's spread reached its alias declarations, a container kind refused a count, a disjunction decided to a count's residue was refused, a key spelt like an inherited JavaScript member broke the TypeScript meet while the parser wrote onto the host's object prototype, and an optional key could not be a value keyword. (6) **The import is printed in the agreed form, with long chains grouped and nesting bounded.** A disjunction of 2,000 members overflows the TypeScript parser inside the pinned `@tabnas/expr`, where Go evaluates it, so a chain of more than 32 members is nested in groups of at most 32; the divergence itself is an OPEN entry in `test/spec/divergent.tsv`. A schema nested deeper than 256 levels is refused with `max_depth`: past about 600 the TypeScript importer exhausted its stack, and Go's printer, which copied each subtree once per enclosing level, took seven seconds at the bound until it wrote into one builder (`iwrite`). **Widened on 2026-10-06, and met on 2026-10-08.** The review recorded in the design (#311) added four items to this phase's pin, and all four landed. The trial memo and budget, [ADR-054](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-054--the-admission-trial-is-asked-once-counted-and-stopped-when-its-count-is-decided): `admitsSettled` in both ports answers once for each position, trial schema and value in an evaluation and counts what it runs, 100000 by default and `trust.budget.trials` in the profile, and `trial_budget` has its `errcodes.tsv` row, its hint in both ports, three `budget.tsv` rows, two at the boundary and one at a `when` condition past it, and its line in `docs/trust.md`. `--exact-numbers` on the bare command in both CLIs, for a file, stdin and the REPL, with the TypeScript option now honoured on the instance as Go's `ExactNumbers` is and passed through `get` and `why`. The import's `vet with:` line on stderr, the report's `vet` flags, and both runners asserting them on every `jsonschema-import` row. And the corpora: four files of Ajv's `spec/extras` in `test/vectors/ajv-extras/`, 40 tests that all pass under an empty ledger, and JSONTestSuite's 318 parsing cases in `test/vectors/jsontestsuite/`, each read as an instance of `true`, 231 passing with 87 ledger rows under a bound of 87 and the 35 implementation-defined answers pinned in `decisions.tsv`; each corpus carries its upstream LICENSE and the commit it is pinned to, and one runner path reads all three in both ports. **JSONTestSuite found four defects**, fixed in both ports where either was affected: an entry nested past twice the depth budget ran both ports out of memory in the parser's path tracking, and is now refused with `max_depth` before it is parsed, with a parsed tree held to the same bound (`findDeepNesting`, `treeDepth`, `valTreeDepth`); a document of only a Unicode space or a byte-order mark read as `{}` in TypeScript where Go refused it; `[.-1]` was `path_cycle` in Go where TypeScript answered `no_path`; and `vet` dropped a failure of any class but `incomplete` and `conflict` raised at generation, so `[0.1.2]` vetted `valid` where evaluation refused it. Two divergences it showed live in pinned @tabnas code and are OPEN entries in `test/spec/divergent.tsv`: a frame around a line longer than 333 characters, and a dotted path of 5,000 segments. Departure (2) is resolved on 2026-10-08: the suite is re-vendored from upstream at `5b0ee16`, with its `annotations/`; nine more upstream tests are listed and one is delisted, so `skips.tsv` holds 178 rows under a bound of 178, each reason naming the phase it waits on by the reconciled numbers, and 1,713 of 2,337 tests pass. |
| **4**: numbers | M | **LANDED 2026-10-01** | `mulof(n)`, [ADR-048](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-048--divisibility-reads-the-number-a-value-shows): `MultipleConstraintVal` in `ts/src/val/ConstraintVal.ts` and the `mulof` arm of `go/constraint.go`, declared in `test/spec/signature.tsv` and both grammars, `mulof` before `mul`. Divisibility reads the value a number shows (`scaledOfShown`, `scaledIsMultiple` in `ts/src/val/numcmp.ts` and `go/numcmp.go`); divisors accumulate without a least common multiple (`dedupMults`); a whole divisor makes a residual integral (`integralState`), so the integral gap applies to it; `mulof(a) ⊒ mulof(b)` where b is a multiple of a, and a residual meets a numeric kind in the subsumption query as the residual that kind is (`constraintSubsumesKind`). The importer writes `multipleOf` as `mulof`, refusing a divisor that is not positive with `jsonschema_schema`, and `type: "integer"` as `number & mulof(1)`; the exporter writes `multipleOf`, two divisors as an `allOf`, folds `number & mulof(1)` to `type: integer`, and reports the `integer` and `float` kinds, a divisor binary64 cannot hold, and a count's divisor. 54 rows in the new `test/spec/constraint-mulof.tsv` and 30 rows of `test/spec/jsonschema.tsv` re-pinned for the kind losses, every expectation from both engines agreeing; the import rows that wrote `integer` moved with it. The suite passes 12 more tests, and `test/vectors/jsonschema/skips.tsv` holds 303 rows under a bound of 320. #300's two rows are decided. **Departures, four.** (1) **The gap rule is integrality, not every divisor.** A divisor's multiples in an interval are not counted, because a float is read by the value it shows while a bound compares by its binary value, and the two readings could declare a residual empty that admits a value; a whole divisor triggers the integral gap, which both readings agree on. (2) **A count takes a divisor.** The count atom reuses the algebra, so `len(mulof(2))` admits even lengths; the design did not mention it, and the exporter reports it. (3) **Literals export without a loss.** The design's "lone numeric leaf" is read as a kind narrowed to one leaf; a literal crosses as `const`, and `vet --exact-numbers` reads the data the schema's way. (4) **Use case 14 spells its integers `number & mulof(1)`,** so its registry still exports without loss, and its residue model's list template is `mulof(1)`, which a conjunction in a template would leave as residue. |
| **5**: the logic atom | L | **LANDED** | `nof(n, ...c)`, [ADR-049](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-049--logic-counts-the-trial-schemas-that-admit-a-value): the `nofs` of `ConstraintVal` in `ts/src/val/ConstraintVal.ts` and `go/constraint.go`, declared in `test/spec/signature.tsv` and both grammars, with the code `nof` (class `conflict`) in `test/spec/errcodes.tsv`. Each branch is tried by the admission trial inside the engine (`admitsSettled` in `ts/src/val/admission.ts` and `go/admit.go`), a meet run to a fixpoint with settle-gated calls free to resolve, whose generated JSON must be the value's own; `admits` and `Admits` share its comparison. A scalar is tried at the meet and a container at generation; branches are canon-sorted and never deduplicated, and two canon-equal atoms on one value are one check. The importer writes `anyOf` as `|` where at most one branch can survive (`importAnyOf`, `kindsOf`, `blocker`) and `nof(min(1), …)` otherwise, `oneOf` as `nof(1, …)` or `|` over distinct scalar literals, `not` as `nof(0, …)` or a typed `neq` (`typedExclusion`, `wholeLeaves`), and a position whose meet conflicts as `nil` (`bottom`, `importBottom`); the exporter writes `anyOf`, `oneOf`, `not` and `allOf` back and reports any other count. 62 rows in the new `test/spec/constraint-nof.tsv` and 41 `jsonschema-import` rows, every expectation from both engines agreeing. The suite passes 63 more tests (1,482 of 1,906), and `test/vectors/jsonschema/skips.tsv` holds 240 rows under a bound of 260. **Departures, seven.** (1) **A branch settles apart from the document.** The design did not say what a branch that fails on its own is: one that conflicts admits nothing, as `nil` does, and any other failure, such as a reference that names nothing, is the document's error. (2) **A Band B residual reads any scalar.** A residual of `must` and `nof` atoms alone refused booleans and null for want of a domain, which `oneOf: [{type: boolean}, {type: null}]` cannot afford; it now admits them for its atoms to rule on, so `must(true, "m") & true` is `true`. (3) **Bottom is decided by evaluating the position**, for every schema object rather than for `allOf` alone, since `{const: 1, minimum: 5}` under an optional key was the same failure; a position that names an alias is left as written, because its declaration may still be being written. (4) **The trial runs to a fixpoint.** One meet left a guarded spread's `match(key(0), …)` waiting for a settled tree, so a branch never admitted a value through one. (5) **The canon writes a point count bare and a count constraint without its kind**, `nof(1, …)` and `nof(min(1), …)`, where `len` writes `len(integer&min(1))`. (6) **Two TypeScript defects, found by the probe.** `holdsMove` and `holdsNil` walked a preference's inner value field by field and threw on a `must` whose argument held one, now fixed as Go reads it; and the pinned `@tabnas/expr` overflows on a call whose first argument and a later one are negative, which the importer avoids by parenthesising the first, an OPEN entry in `test/spec/divergent.tsv`. (7) **A cycle through trial schemas is cut where each engine meets it.** Mutually recursive aliases whose `nof` branches never reach a value, such as `%A = nof(1, null, %B)` beside `%B = nof(1, number, %A)`, are a `unify_cycle` in Go and admit the value in TypeScript, whose admission trial discards the failure as a refusal; which is right is an open design question, recorded as an OPEN entry in `test/spec/divergent.tsv` and pinned by no row. **Widened on 2026-10-06, and met on 2026-10-08:** `must` on the admission trial, [ADR-055](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-055--must-asks-the-admission-trial), which supersedes ADR-049's decision 3 in part. `checkMusts` and `checkMustsFinal` still refuse a conflict at the meet, and hold the settled value to `admitsSettled`, counted as ADR-054 counts every trial, so `must(c)` and `nof(1, c)` ask one question (the design's section 15); the exporter writes `must`'s trial schema into `allOf` and reports only its message as a loss, and the `must` hint says what the check asks in both ports. Before it landed, every shared row, every use case and the three vendored corpora were run with the new `must` in both ports, and no answer moved but the `js-must` export row, re-pinned from both engines; nine `constraint-must.tsv` rows pin the trial, among them `must` and `nof(1, …)` refusing and admitting alike. Section 8's short-circuit landed on 2026-10-08 with phase 3's trial memo: a branch is tried only while the branches left can change the count's verdict, and a refusal names a branch it stopped before as `untried`. |
| **6**: conditionals and dependencies | M | **LANDED 2026-10-01** | `when(c, t, e?)`, [ADR-050](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-050--a-conditional-holds-a-value-to-the-branch-its-condition-picks): the `whens` of `ConstraintVal` in `ts/src/val/ConstraintVal.ts` and `go/constraint.go`, declared in `test/spec/signature.tsv` and both grammars, with the code `when` (class `conflict`) in `test/spec/errcodes.tsv`. The condition and the branch it picks are tried by the admission trial `nof` uses (`admitsSettled`), and every argument is a trial schema, so `nil` is the false schema in each position. The importer pairs an `if` with the `then` and `else` of its own schema object (`conditional`) and writes `dependentSchemas` and `dependentRequired` as a `when` on the key being present (`dependents`, `present`); the exporter writes `if`, `then` and `else` back, and the presence shape as the dependent keywords (`whenOut` and `presentKeys` in `ts/src/jsonschema.ts`, `schemaWhen` and `presentKeys` in `go/jsonschema.go`). 63 rows in the new `test/spec/constraint-when.tsv` and 24 `jsonschema-import` rows, every expectation from both engines agreeing. The suite passes 24 more tests (1,506 of 1,906), and `test/vectors/jsonschema/skips.tsv` holds 216 rows under a bound tightened from 260 to 230. **Departures, two.** (1) **A lone `if`, and a `then` or `else` without one, import as nothing.** The design named only the paired form; each of the others asserts nothing in JSON Schema, so dropping it loses nothing and is not reported. (2) **A reference in the first argument of a call is sited differently by the two ports**, which `must` has always shown and `nof` and `when` inherit: TypeScript points at the `.` inside the reference and Go at the call. It is an OPEN entry in `test/spec/divergent.tsv`, and the rows put a pending reference in a later argument. |
| **7**: `contains` | M | **LANDED 2026-10-01** | `contains(c, n?)`, [ADR-051](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-051--a-container-counts-the-members-a-trial-schema-admits): the `contains` atoms of `ConstraintVal` in `ts/src/val/ConstraintVal.ts` and `go/constraint.go`, declared in `test/spec/signature.tsv` and both grammars. Each member of a list or map is tried alone by the admission trial (`containsMatches`, over `admitsSettled`), and the count folds late with `len` and `unique`: an exceeded upper bound refuses once the members have settled and a lower bound at generation, as the registered `constraint` code. The atom is Band B, opaque to emptiness and subsumption, and its trial schema is read by position (`POSITIONAL_ARG_FUNCS` in `ts/src/lang.ts`, `derivePositional` in `go/func.go`). The importer writes `contains`, `minContains` and `maxContains` as `contains(c, n)` on the list (`containsOf`) and `uniqueItems` as `unique()` (`uniqueOf`), which `vet --exact-numbers` makes JSON Schema's equality; the exporter writes `contains` back with its count (`containsOut` in `ts/src/jsonschema.ts`, `schemaContains` in `go/jsonschema.go`). 62 rows in the new `test/spec/constraint-contains.tsv` and 19 `jsonschema-import` rows, every expectation from both engines agreeing. The suite passes 46 more tests (1,552 of 1,906), and `test/vectors/jsonschema/skips.tsv` holds 170 rows under a bound tightened from 230 to 180. **Departures, three.** (1) **`contains` counts a map's members too**, where the design called it the one array atom: `len` and `unique` read both containers, and the exporter reports a count over a map, which JSON Schema has no keyword for. (2) **The matched members are computed, not kept.** `containsMatches` answers them on demand for the check and for the coverage channel of phase 11, so the residual stores no index record. (3) **The trial schema is read by position**, which the design did not anticipate: a constraint atom receives several arguments as one list, so a list written as the one argument would otherwise read as an argument list. |
| **8**: annotations | M | **LANDED** | `meta(v, ...r)`, [ADR-052](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-052--annotations-ride-a-value-and-meet-as-a-union): `MetaFuncVal` in `ts/src/val/MetaFuncVal.ts` and the `meta` arm of `go/func.go`, declared in `test/spec/signature.tsv` and both grammars. Records meet as a key-wise union of canon-sorted value sets (`unionRecords` in `ts/src/rider.ts`, `unionRiders` in `go/rider.go`), which `ride` applies at every meet; `deprecate()`'s record moved to the same meet, and its message joins a field's values (`deprecationMessage`). A disjunction member dropped as another's duplicate leaves its records on the survivor at every depth (`keepRiders`), and canon renders a record wherever its value is held: junction members, preferences, spread templates, trial arguments, and the root through `canonRiders` and `CanonRiders` in both CLIs, the query projector and both spec runners. The importer writes each schema object's annotations as one `meta()` record (`annotate`), keywords JSON Schema does not name under `x`, `deprecated` with `x-aontu-deprecate` as `deprecate()` (`deprecation`), and a `default` as a preference only under `--defaults` (`preferDefault`); the exporter writes the records back (`annotate` in `ts/src/jsonschema.ts`, `schemaAnnotate` in `go/jsonschema.go`), several as an `allOf`, and a deprecation as `deprecated: true` with `x-aontu-deprecate`. Both language servers' hover shows a value's titles and descriptions. 89 rows in the new `test/spec/meta.tsv`, 27 `jsonschema-import` rows, and 20 rows across `deprecate.tsv`, `hcanon.tsv`, `query.tsv` and `jsonschema.tsv`, two of them re-pinned, every expectation from both engines agreeing. No 2020-12 suite test reads an annotation, so the suite's count stands at 1,552 of 1,906 and `test/vectors/jsonschema/skips.tsv` at 170 rows. **Departures, four.** (1) **A trial schema keeps its records.** JSON Schema collects a passing branch's annotations; a trial adds nothing to the value (ADR-049), so a record inside a `nof`, `when`, `contains` or `must` argument stays with the atom, and whether a passing branch's annotations should reach the value, so that `vet` warns on a deprecated `anyOf` branch the data matches, is G12's open question 9. (2) **Canon renders riders in more places.** It rendered them only on map fields and list items, so a record on a junction member, a preference, a spread template, a trial argument or the root was missing from the canon; the canon of such a document changes, and its hash only where the record sat in a trial argument, the one place the hash form dropped it too. (3) **The join is order-free as well.** Dedup kept whichever duplicate came first, and its record with it, and a preference dropped for its lower-rank twin lost its record too; both now keep the union, at every depth, so `1 \| meta(1, {title: "a"})` keeps the title in either order. (4) **An earlier dialect's keywords are losses.** With unknown keywords riding `x`, `dependencies`, `additionalItems`, `$recursiveRef` and `$recursiveAnchor` would have ridden silently, though each asserts in its own dialect; they are reported until phase 15 upgrades them. **Widened on 2026-10-06, and met on 2026-10-08:** the suite's `annotations/` directory, vendored from upstream at `5b0ee16` with the rest of the suite, runs in a harness of its own in both ports (`ts/test/jsonschema-annotations.test.ts`, `go/jsonschema_annotations_test.go`), which meets each schema with its instance and reads the riders at each asserted location, through a conjunct still pending, as a set of values. 42 of its 84 assertions pass, and `annotations/skips.tsv` lists the other 42 under a bound of 42: eight ask for a passing trial branch's annotations (open question 9), three for dynamic references (phase 11) and 31 for evaluated coverage (phase 12). The content keywords now ride the string branch, since JSON Schema annotates only a string with them, and `contentSchema` rides only beside `contentMediaType` (`content` in both importers). **The harness found three defects, fixed in both ports.** Go dropped the record of a top met with another top; TypeScript shared one instance between a top and its copies, so a record or a `hide` written on a copy reached the source, and its map and list meets skipped a top member's record (`rideOn` in both ports, a fresh top for each clone in TypeScript as in Go, and the guarded shortcuts in `MapVal` and `ListVal`). And `empty()`, a container kind or a seal answered a meet against a disjunction or a preference that should have driven it, so a string property beside two spreads imported as `nil` (`drives` in both `unify` modules). 30 rows across `meta.tsv`, `deprecate.tsv`, `marks.tsv`, `types.tsv` and `jsonschema-import.tsv`, and one re-pinned, every expectation from both engines agreeing. **Amended 2026-10-20** by [ADR-072](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-072--a-meta-record-is-open-metadata): a record takes any key holding concrete data, the exporter reads its conventions with each keyword's kind, and the importer writes an unknown keyword under its own name rather than under `x`. **Amended 2026-10-20** by [ADR-074](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-074--what-a-riders-record-holds-is-no-export-loss): a convention of another kind, or a key naming a keyword, is not written and is no loss. |
| **9**: the exporter's carriers | M | **LANDED 2026-10-08** | **The kind split's fold, the templates, the guarded spreads and the waiting constraints**, in `ts/src/jsonschema.ts` and `go/jsonschema.go`. A disjunction whose members are of distinct JSON types, each holding only its own type's keywords, is one schema object (`typeFold`, `schemaTypeFold`, over the keyword scopes `KIND_SCOPE` and `schemaKindScope`), its `type` the members' types, omitted when all six are there and none is `integer`. A template that reaches no key or path outside itself (`isolable`, `schemaIsolable`: a `key(n)` counts only when it sits deeper than `n` containers in the template, and a function only when it is one whose meaning does not depend on its position) is read as the value it is, by meeting it alone (`armOut`, `schemaArmOut`); one that does keeps its residue and its loss, and a constraint whose arguments never settled, which exported `{}` with no loss, is reported. The guarded spreads (`spreadKeywords`, `schemaSpreadKeywords`): a pattern guard is `patternProperties`, a guard whose arms are the map's own exported names and patterns is `additionalProperties`, a single-arm guard answering `any` with a `nil` default is `propertyNames` of any key test, `false` included; any other guard whose arms are names, or one pattern, or all answer `any`, is an `allOf` member, the first arm taking a key arms repeat; an arm testing a key any other way, or arms whose keys can overlap, are reported. A second guard of a shape that took the keyword already goes to `allOf`. A list spread guarded by its positions in order is `prefixItems` and `items` (`listKeywords`, `schemaListKeywords`), several spread terms each an `allOf` member. A kind beside a constraint that waits for an instance (`kindResidue`, `schemaKindResidue`) is one schema object, and a `meta()` or `deprecate()` held over one carries the record its own `resolve` computes over a stand-in `any`. 65 `jsonschema.tsv` rows and two re-pinned, `js-anyof-shapes` and `js-type-array-carries-a-members-own-keywords`, every expectation from both engines agreeing, and `how-to/export-json-schema.md`'s spread example rewritten. Of the official suite's 378 schemas that export, 64 crossed back with a loss and 2 do now: a guard that met a disjunction, whose alternative depends on the index, and a member whose guard has not settled inside a disjunction member. `js-spread-template-residue` stands, since `add(.n, 1)` reaches outside its template. **The origin mark and `$defs`/`$ref`, closing the recursion design's P2.** A copy an alias reference makes carries the alias (`via` on the value in `ts/src/val/Val.ts`, `vias` on `base` in `go/val.go`), set in `RefVal.find` and `find` in `go/ref.go` except for `copy()`, which unseals, copied with the value and unioned at every meet in `ride` (`unionVia` in `ts/src/rider.ts` and `go/rider.go`); it is in no canon or hash. The exporter (`fromVal`, `schemaFromVal`) writes a copy whose scratch schema is its alias's as the alias's `$ref`, and a copy the meet narrowed as that `$ref` beside the keywords that differ (`beside`, `schemaBeside`), the alias it differs from least. A recursive position and an absolute reference held in a template are the `$ref` of the definition they name (`refTo`, `schemaRefTo`), found as a recursion's walk finds it (`walkTarget`, through `throughRider` and `declaration`). A definition is written once under `$defs` (`withDefs`, `schemaWithDefs`), an alias by its name and the importer's `%d_k` by its `$defs` key `k`, the pointer escaped and written as a URI fragment; one whose schema is the whole exported schema is `#`, which is how the importer's `%root` and a recursion at the `--at` anchor cross, and its losses are the schema's. A loss reached through a definition and again in place is one loss, and a value's scratch schema is written once, since nested copies otherwise cost exponential time (`plainOf`, `schemaPlainOf`). 25 `jsonschema.tsv` rows, and `js-alias-is-not-a-property`, `js-recursive-alias-is-not-a-property` and `js-type-schema-beside-its-instances` re-pinned, every expectation from both engines agreeing; `reference-api.md`'s recursion section now shows `then` as `{"$ref": "#"}` at exit 0. **Departures, three.** (1) A template is read by meeting it alone where the design read it by its structure, because the meet already knows every construct the exporter does, and the isolation rule says when the two agree. (2) A path reference that recurses, or is held in a template, is a `$defs` entry named by its path as an alias is, where the design spoke of aliases alone, so `T: {next?: $.T}` crosses exactly too. (3) A narrowed use is `$ref` beside its differing keywords, where the design wrote each use as `$ref`: the inverse of how the importer reads `$ref` with siblings. |
| **10**: resources and identity | M | **LANDED 2026-10-08** | **The resolver and the document set**, from #309's handover. An RFC 3986 resolver written once in meaning for both ports, `ts/src/uri.ts` and `go/uri.go` (the parse of appendix B, the resolution of section 5.2, the normalisation of section 6.2.2), pinned by the shared corpus `test/spec/files/uri-corpus.tsv` through `ts/test/uri-corpus.test.ts` and `go/uri_corpus_test.go`. The importer (`ts/src/jsonschema-import.ts`, `go/jsonschema_import.go`) indexes every document with the base each `$id` sets (`index`), keeps one schema per canonical URI (`register`, `jsonschema_duplicate` across the set, and for an anchor and a dynamic anchor of one name in one resource), reads a document of the set the first time a reference reaches it (`reach`, `ImportOptions.uri` and `documents`, `aontu jsonschema import --uri` and `--doc`), resolves each reference against its referrer's base (`resolveRef`), and retries a miss until a round indexes nothing new (`settleRefs`), so what resolves does not depend on the walk's order. A reference nothing reaches refuses the import with the new `jsonschema_ref`, class `reference`, where it was a loss whose position admitted anything. **The identity builtin**, [ADR-056](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-056--identity-rides-the-alias-declaration): `ident(v, r)`, `IdentFuncVal` in `ts/src/val/IdentFuncVal.ts` and the `ident` arm of `go/func.go`, declared in `test/spec/signature.tsv` and the grammars, with the code `ident_place` (class `parse`) for a call anywhere but an alias declaration's value, or a term of the meet that is its value, which the parser marks (`declareIdent` in `ts/src/lang.ts` and `go/lang.go`). The record rides the value (`identity` in `ts/src/val/Val.ts`, `ident` on `base` in `go/val.go`), unioned at a meet in `ride` and dropped by every copy (`undeclared`, in the reference's copy and in a recursion's expansion); it is in no canon or hash. The importer writes it on each declaration (`identity`): the entry's own `$id` as written, any other resource's URI, absolute or under the entry's directory, the anchor, and a `$defs` key an anchor-named alias does not say; an identity on a schema nothing declares is reported. The exporter names a definition by its `defs` key and writes `$id` and `$anchor` on it, or on the schema where the definition folds to `#` (`identify`, `schemaIdentify`); an `$id` a `$ref` inside the definition would resolve against, an anchor its resource already holds and a key with two values are losses. Rows: `test/spec/ident.tsv` (16), ten `js-ident-*` rows in `test/spec/jsonschema.tsv`, and 58 `jsonschema-import` rows added and nine re-pinned, seven renamed from losses to refusals, every expectation from both engines agreeing. The suite's ledger shrinks from 178 rows to 141 under a bound of 141, 1,750 of 2,337 tests passing, the remaining rows reattributed to phases 11, 12, 15 and 16. Go answered `alias_not_toplevel` for a root that meets its declaring map beside another term, `%a & { %b = 2, %a = { y: %b } } & {}`, because a root reference's copy kept its declaration's path; it is pathed at the reference now (`alias-root-reference-*` in `test/spec/alias.tsv`). **Departures, three.** (1) The builtin is `ident`, and a declaration's meet may hold it as one term, so two declarations of one name meet their identities. (2) The document's own identity is carried only where a reference names the document, since only a declaration may carry it, and an `$id` nothing declares is a reported loss. (3) The exporter writes a definition's `$id` only where no `$ref` inside it would resolve against it, and keeps writing every `$ref` as a pointer from the root. **Amended 2026-10-20** by [ADR-073](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-073--an-ident-record-is-open-declaration-metadata): the declaration's record takes any key holding concrete data, the exporter reads the identity from its four conventions where each holds text, and writes every other key on the definition. **Amended 2026-10-20** by [ADR-074](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-074--what-a-riders-record-holds-is-no-export-loss): what the export cannot write of a declaration's record, an identifier a `$ref` inside would resolve against or an anchor its resource holds included, is no loss. |
| **11**: dynamic references | M | **LANDED 2026-10-09** | **The specialisation walk**, [ADR-057](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-057--a-dynamic-reference-is-specialised-at-import), in `ts/src/jsonschema-import.ts` and `go/jsonschema_import.go`. The importer collects the names a bookended `$dynamicRef` asks the dynamic scope for and makes every schema a resource anchors by one a target (`bookend`, `bindDynamic`), then converts with an environment from each name to the schema the outermost resource on the path anchors by it (`enter`, saved and restored by `convert`). A schema is declared once for each binding of the names its dynamic references can reach (`usesOf`, `declare`), the later declarations named `_e2` on, each clone's `ident()` naming the `$defs` key they share; past 1024 such declarations the import refuses with the new `jsonschema_budget`, class `budget`. A bookended `$dynamicRef` is a reference to the environment's binding and any other a `$ref`; the use keeps its text in the `meta` record's new `dynamicRef` key (`META_KEYS` in `ts/src/val/MetaFuncVal.ts`, `metaKeys` in `go/rider.go`), and a declaration keeps its `$dynamicAnchor` in `ident()`'s new `dynamicAnchor` key (`IDENT_KEYS`, `identKeys`). **The export**, in `ts/src/jsonschema.ts` and `go/jsonschema.go`: a definition's `$dynamicAnchor` is written in the one anchor namespace beside its `$anchor` (`identify`, `schemaIdentify`); clones whose schemas agree, their `$ref`s included, are one definition (`unclone`, `schemaUnclone`); and once the anchors are written a use carrying the record is `$dynamicRef` to its anchor where that anchor names the definition its `$ref` reached, and otherwise that `$ref` with a loss (`dynamicRefs`, `schemaDynamicRefs`). A value that meets two dynamic references writes the first and reports the others. **Found on the way, fixed in both ports.** A root meet over a mutual recursion of aliases, which the importer writes for a root a dynamic reference reaches, expanded without end and refused with `unify_cycle`; a recursion is now found through every alias the walk follows and through an `ident()` or `meta()` rider (`containsRecurseOf` in `ts/src/val/RecurseVal.ts`, `reachesRecurse` in `go/recurse.go`; `alias-root-reference-mutual-recursion*` in `test/spec/alias.tsv`). An alias the export writes as another that says the same left the identity it was declared with unwritten, silently; it was reported from then until [ADR-074](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-074--what-a-riders-record-holds-is-no-export-loss) made a record no loss (`js-ident-of-an-alias-written-as-another-is-not-written`). Rows: fifteen `jsonschema-import` rows added and three re-pinned, eighteen `jsonschema` rows, six `alias.tsv`, four `meta.tsv` and two `ident.tsv` rows, and the `jsonschema_budget` row of `errcodes.tsv`, every expectation from both engines agreeing. The suite's ledger shrinks from 141 rows to 123 under a bound of 123, 1,768 of 2,337 tests passing, its one `dynamicRef.json` row left waiting on `unevaluatedProperties` (phase 12); the annotation harness passes 43 of its 84 assertions under a ledger of 41. **Departures, three.** (1) The export is one resource, so an anchor name holds one schema in it: clones fold only where their schemas agree with their `$ref`s, and where two bindings differ the use the resource cannot bind stays its `$ref` and is reported. The design folded clones that differ only in their rewritten targets and wrote each use as `$dynamicRef`, which a one-resource export would read with one binding. (2) The provenance record holds the reference's text, and a clone's identity the `$defs` key it shares; neither keeps the initial target or the environment, which the export does not read. (3) A schema is declared once per binding of the names its dynamic references can reach rather than once per environment, so a schema no binding reaches is declared once. **Amended 2026-10-20** by [ADR-074](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-074--what-a-riders-record-holds-is-no-export-loss): a use written as its `$ref` is no loss, since it admits what the import did. |
| **12**: evaluated coverage | L | **LANDED 2026-10-09** | **The atom**, [ADR-058](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-058--unevaluated-members-are-checked-by-rest): `rest(t, ...c?)`, the `rests` of `ConstraintVal` in `ts/src/val/ConstraintVal.ts` and `go/constraint.go`, declared in `test/spec/signature.tsv` and both grammars, with the code `rest` (class `conflict`) in `test/spec/errcodes.tsv`. Each member no applying cover evaluates is held to `t` at generation (`checkRests`); a cover is a record of the trial schemas `if`, `keys` and `members` (`COVER_KEYS`, `coverKeys`), each settled at the atom's path (`coverArg`), and an optional rest argument counts zero toward a signature's arity (`sigArity` in `ts/src/lang.ts`, `deriveArity` in `go/func.go`). **The import**, in `ts/src/jsonschema-import.ts` and `go/jsonschema_import.go`: the covers are collected through `allOf`, `$ref` and `$dynamicRef` under one condition, and through `anyOf` and `oneOf` branches, `if`, `then`, `else` and `dependentSchemas` members under theirs (`coversOf`); where none depends on the value the keyword is the guarded spread `additionalProperties` would be, and otherwise `rest` (`unevaluated`). **The export**, in `ts/src/jsonschema.ts` and `go/jsonschema.go`: an `allOf` member whose own keywords evaluate what the covers do, each condition riding `not: {not: …}` in an `anyOf` with `true`, and whose `unevaluated*` keyword is `t` (`restCheckOut`, `schemaRest`); a cover no keyword evaluates exactly drops the check with a loss. **Found on the way, fixed in both ports.** A settled atom meeting one still waiting on its arguments dropped the waiting one's checks, so TypeScript admitted `nof(1, {a: any}) & nof(1, {x: key()}) & {a: 1}`; a trial beside a kind it does not narrow, `len(min(1)) & list`, was never tried (`beside`); two atoms waiting on one trial cycled until `unify_cycle`; `vet` reported a guarded spread's `nil` arm under an optional key the data leaves out (`collectNils`); and a repeated waiting `match` doubled at every list meet until TypeScript refused the value with `unify_cycle` (`norm` in `ts/src/val/ConjunctVal.ts` and `go/conjunct.go`). Rows: `test/spec/rest.tsv` with fifty-six, twenty `jsonschema-import` and twenty-one `jsonschema` rows with one of each re-pinned, and rows in `constraint-nof.tsv`, `constraint-must.tsv`, `constraint-when.tsv`, `gen-match.tsv`, `vet.tsv` and `budget.tsv`, every expectation from both engines agreeing. The suite's ledger shrinks from 123 rows to 50 under a bound of 50, 1,841 of 2,337 tests passing, and the one row left naming this phase is reattributed to the cycle through a root that is not a map; the annotation harness passes 56 of its 84 assertions under a ledger of 28, each row left waiting on open question 9. **Departures, five.** (1) A cover is a record of trial schemas, and `keys` a trial over the key string, where the design gave a record of names, patterns, a prefix length and a `contains` schema; the trial reads every shape those name. (2) Where no cover depends on the value the import is the guarded spread, so `unevaluatedProperties` beside `properties` alone imports as `additionalProperties` would. (3) The export always writes the `allOf` member, where the design wrote `unevaluated*: t` in place when the covers equal what the object's own keywords evaluate. (4) Under a conditional cover `t` is a trial, so its annotations stay with the atom (open question 9). (5) No branch is hoisted: a cover's condition repeats the branch's conversion in place, where the design shared one alias between the cover and the `nof` or `when` that tests it, so the import is larger and means the same. **Seen, not fixed:** a branch still waiting at export is written `{}` with a loss saying the schema admits anything, which inside `oneOf` or `not` narrows the schema instead; the suite's `dynamic evalation inside nested refs` group shows it on a round trip. |
| **13**: format assertion | L | **LANDED 2026-10-09** | **The atom**, [ADR-059](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-059--a-format-is-a-grammar-aontu-reads-and-runs-itself): `format(g)`, the `fmts` of `ConstraintVal` (`FormatConstraintVal` in `ts/src/val/ConstraintVal.ts`, `constraintFormat` in `go/constraint.go`), declared in `test/spec/signature.tsv` and both grammars, with `format_unknown` (class `conflict`) and `format_grammar` (class `parse`) in `test/spec/errcodes.tsv`. **The reader and the recognizer**, `ts/src/formatgrammar.ts` and `go/formatgrammar.go`: RFC 5234 with RFC 7405's strings (`readGrammar`, `readFormatGrammar`), the check that one character of lookahead decides a grammar, and a stack recognizer that never goes back, under a bound of 1,000,000 steps (`recognise`, `recogniseFormat`); a refusal is `parse_failed` naming the format and the character (`formatWhy`). **The committed grammars**: eighteen formats as thirty-nine grammars under `grammar/format/`, a format being a grammar or a directory of grammars a string meets together, with the rules of `grammar/format/lib/` shared among them; staged into both ports by `ts/scripts/formats.cjs` (`make formats`), the large ones written by `ts/scripts/formatgen.cjs` (`make formatgen`) from the RFCs' ABNF and the Unicode Character Database 18.0.0, and `regex` read by `re()`'s dialect until phase 14. **The import**, in `ts/src/jsonschema-import.ts` and `go/jsonschema_import.go`: under the `formatAssertion` option, or a meta-schema whose `$vocabulary` lists format-assertion, a format is also `format(g)` (`grammarOf`, `vocabularyAsserts`), with the grammar of a defined name or the one the format set gives it, and `x-aontu-format` asserts in any mode; `--format-assert` and `--format-grammar <name> <file>` on `aontu jsonschema import` in both CLIs, which refuse a defined name (`isDefinedFormat`, `IsDefinedFormat`). **The export**, in `ts/src/jsonschema.ts` and `go/jsonschema.go`: `format` for a defined name and `x-aontu-format` for a grammar, each with a loss, the `meta` rider's same name written once (`schemaWritesFormat`). Rows: `test/spec/format.tsv` with 185, twenty-six `jsonschema-import` and twelve `jsonschema` rows, and the two `errcodes.tsv` rows, every expectation from both engines agreeing. The suite runs `optional/format/` under format assertion: 2,274 of 2,337 tests pass, where 1,841 did, and the ledger holds 41 rows under its bound of 50, thirteen of them this phase's: six `regex` tests waiting on phase 14, the A-label group of `hostname.json`, and six `idn-hostname.json` tests that need Punycode. The isemail, uritemplate-test and `IdnaTestV2.txt` corpora are vendored under `test/vectors/` and read by `ts/test/format-corpus.test.ts` and `go/format_corpus_test.go`, which require each count of agreement and of difference: 148 of 153 templates, 157 of 164 addresses, and 3,840 of the 4,010 names compared. **Departures, six**, each recorded in ADR-059: (1) aontu reads and runs the grammars itself, under its own bound, and the check has no rule for a class overlapping a literal; (2) a format may be several grammars and name a shared library; (3) under the option an unknown format is ignored, and only the vocabulary refuses it; (4) a defined name in the format set is a usage error at the CLI, and the API keeps the committed grammar; (5) under the vocabulary aontu asserts with grammars that leave A-labels undecoded, U-labels unmeasured and email sizes uncounted, rather than refusing the schema; (6) a `uri-template` literal admits `'`, and `idn-hostname` reads mappings of one code point to one, no normalisation and no trailing dot. **Seen, not fixed:** the engine `parse(g)` uses refuses `"a"` under `a = "a" ("b" / "")`, never taking an empty alternative at the end of the input, which is why the recognizer is aontu's own; `parse` is not this phase's. |
| **14**: the owned regex matcher | L | **LANDED 2026-10-09** | **The parser and the engine**, [ADR-060](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-060--aontu-matches-a-pattern-with-its-own-engine), in `ts/src/regex.ts` and `go/regex.go`: ECMA-262 2025's pattern syntax in `u` mode with its early errors, in two dialects, JSON Schema's and `re()`'s, which adds `\A` and `\z` and gives `.`, `\s` and `\S` ADR-003's ASCII meanings (`parsePattern`); a compiler to a Pike VM program under a bound of 100,000 instructions, with groups nested at most 256 deep (`compileNode`); and the VM, an unanchored search that steps every live thread over each code point once (`patternMatches`). `re()` compiles with it (the `re` arm of `ConstraintVal` in `ts/src/val/ConstraintVal.ts` and of `go/constraint.go`), and refuses with `constraint_pattern` a syntax error, a lookaround, a backreference, a modifier group and a pattern past either bound, the reason the same in both ports; the refusal of a quantified group holding a quantifier or an alternation is lifted. `format("regex")` is the parser's verdict on ECMA-262 (`ecmaWhy`). **The Unicode tables**: General_Category, Script, Script_Extensions and ECMA-262's binary properties from the Unicode Character Database 18.0.0, written once by `ts/scripts/unicodegen.cjs` (`make unicodegen`) from files `ts/scripts/ucd.cjs` pins by hash, and staged byte for byte as `ts/src/unicodeprops.ts` and `go/unicodeprops.txt`: 387 tables in 50,705 bytes, decoded when first read by `ts/src/uniprop.ts` and `go/uniprop.go`. **Import and export**: the importer reads a `pattern` or `patternProperties` key as ECMA-262 and rewrites only `.`, `\s` and `\S` where the parser found them (`importForm`), a refused pattern a loss naming why; the exporter writes `re()`'s abbreviations as aontu's sets (`exportForm`). **The string builtins** stay on the host engines over ADR-003's subset (`normaliseRe`): `split()` compiles its separator as `rep()` does, refused with `rep_pattern`, whose hint now names the subset. Rows: twenty `constraint-re.tsv` rows re-pinned and eighty added, two `format.tsv` rows re-pinned and twelve added, twenty-two `jsonschema-import.tsv` rows re-pinned and eight added, six `jsonschema.tsv` and twenty-nine `str.tsv` rows added, every expectation from both engines agreeing. **The corpora**: `test/spec/files/match-corpus.tsv`, 700 seeded patterns with three texts each, written by `ts/scripts/matchcorpus.cjs` and reproduced column for column by `ts/test/match-corpus.test.ts` and `go/match_corpus_test.go`, the export read back as `re()` source agreeing on every text; test262's 441 generated property-escape files, Unicode 17.0.0's, held to 18.0.0 by `test/vectors/test262/unicode-17-to-18.tsv` from both releases' files, all 3,492 escapes agreeing code point for code point; and RE2's search tests as Go 1.24.7 ships them, 1,568 verdicts agreeing and 320 passed over for RE2's own syntax, both read by `ts/test/regex-vectors.test.ts` and `go/regex_vectors_test.go`. The suite: 2,285 of 2,337 tests pass, where 2,274 did, and the ledger holds 30 rows under its bound of 50. Use cases 03, 04, 06 and 07 no longer name the old refusal, and 07's probe pins the acceptance. **Departures, seven**, each recorded in ADR-060: (1) `rep()` and `split()` stay on the host engines; (2) `re()` refuses a modifier group; (3) the edition is ECMA-262 2025; (4) groups nest at most 256 deep, so `format("regex")` refuses a deeper pattern ECMA-262 admits; (5) the test262 files are Unicode 17.0.0's, held to 18.0.0 by a committed delta; (6) the regex test data is RE2's, not rust-lang/regex's; (7) ADR-003's regex corpus stays the subset's, beside the matcher's own. **Found on the way:** a pattern nested a few thousand groups deep exhausted the TypeScript parser's stack, which the nesting bound now refuses, and two branches of the parser no input could reach were removed. |
| **15**: legacy dialects | M | **LANDED 2026-10-09** | **The dialect table**, [ADR-061](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-061--an-earlier-dialect-is-upgraded-before-it-is-read): draft-04, draft-06, draft-07, 2019-09 and 2020-12 by their meta-schemas' URIs in every spelling (`DIALECT_URIS` in `ts/src/jsonschema-import.ts`, `importDialectURIs` in `go/jsonschema_import.go`), a custom meta-schema in the document set read by its own `$schema` (`dialectNamed`), and the `dialect` option, `--dialect` on `aontu jsonschema import` in both CLIs, for a resource that names none (`dialectDefault`); a dialect aontu does not read refuses with `jsonschema_dialect`, class `reference`, in `test/spec/errcodes.tsv`. **The upgrade stage**, `upgrade` in both importers: each resource of an earlier dialect rewritten in place into the 2020-12 resource that means the same before it is indexed, `id` and a fragment `$id` as `$id` and `$anchor`, draft-04's boolean exclusive bounds folded into their numbers, array `items` and `additionalItems` as `prefixItems` and `items`, `dependencies` split by member, 2019-09's recursive pair as the dynamic pair under the anchor `aontu.recursive`, draft-07's `$ref` siblings dropped and reported, and a keyword the dialect does not define read as an annotation; 2019-09 and 2020-12 read `dependencies` as a compatibility keyword. A pointer reads the schema as written (`was` on each rewritten node), and a loss, a refusal and an alias name spell each key where it was written (`originOf`). **The mode**: `upgradeJsonSchema` and `UpgradeJSONSchema` report the rewrite on its own, and `test/spec/jsonschema-upgrade.tsv` pins it in the new `jsonschema-upgrade` mode with 75 rows; 23 `jsonschema-import` rows are added and 11 re-pinned, every expectation from both engines agreeing. **The suite**: `tests/draft2019-09/`, `tests/draft7/`, `tests/draft6/` and `tests/draft4/`, vendored from upstream at `5b0ee16`, run in both runners, each with its dialect as the default and its own ledger: 2,248 of 2,293, 1,803 of 1,840, 1,351 of 1,356 and 1,004 of 1,009 tests pass, under ledgers of 23, 15, 5 and 5 rows, each at its bound. The 2020-12 directory passes 2,300 of 2,337, where 2,285 did: the fifteen cross-draft and dependencies-compatibility rows left its ledger, which holds 15 under a bound tightened from 50 to 15. **Departures, six**, each recorded in ADR-061: (1) `jsonschema_dialect` lands here rather than in phase 16; (2) 2019-09 and 2020-12 read `dependencies` as a compatibility keyword; (3) the rewrite keeps each reference's text, so the schema it reports can need the original to resolve a pointer through a moved key; (4) a meta-schema is read only from the document set; (5) draft-04's integer by spelling, draft-07's content assertion and draft-04's and draft-06's RFC 1034 `hostname` are not carried, each a ledger row; (6) `definitions` keeps the pointer names, `p_definitions_2f_…`, until phase 18 names a `definitions` member as a `$defs` member unless `$defs` holds its key ([ADR-068](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-068--an-import-comes-back-from-its-own-export)). **Found on the way, two engine divergences, fixed.** Go placed the map a declaring root met at the other operand's path, so a root reference to a disjunction that met its declaring map was refused with `alias_not_toplevel` in Go and admitted in TypeScript; the map now lands at the root (`MapVal.Unify` in `go/mapval.go`). And TypeScript's fixpoint gave a caller's context no root in its first pass, so `vet` resolved a root alias reference a pass late and reported `empty` at the alias, where Go and plain evaluation report the leaf; the first pass now reads from the root (`Unify` in `ts/src/unify.ts`). Three `alias.tsv` rows pin both, and two `ident.tsv` rows pin an identity whose value waits a pass, which only that late root had reached. |
| **16**: vocabularies and the meta-schema | M | **LANDED 2026-10-09** | **The meta-schema reads**, [ADR-062](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-062--a-recursive-residual-meets-a-kind-a-disjunction-and-another-residual): a recursive residual expands one level against a kind as against data, a disjunction distributes over it, and beside another residual or a settled peer it settles until data arrives (`RecurseVal` in `ts/src/val/RecurseVal.ts` and `go/recurse.go`), so the 2020-12 meta-schema, whose vocabularies are each a titled `boolean|{...}` recursive through its root, checks a schema at every depth in both ports where both stopped at `incomplete conjunct@$`. A reference to a recursive alias keeps its name, as does a residual of one, whatever order a port resolved references in (`expandAliases`). Found on the way and fixed: a rider resolved against the root's declarations kept its declaration's path in TypeScript; Go placed a spread's copy one level deep, shallow-copied a recursion level, dropped a waiting call's file, sited a grouped disjunction at its first member and named a deprecation by the value's path; TypeScript overflowed its stack rendering a deprecation inside a recursive alias. 23 rows across `recursion.tsv`, `alias.tsv`, `deprecate.tsv` and `disjunct.tsv`, and four `alias.tsv` rows re-pinned to the name, every expectation from both engines agreeing; one divergence ledgered, the site of an operand the vocabularies met to make. **The vocabularies**, [ADR-063](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-063--the-vocabularies-a-meta-schema-lists-decide-what-its-schemas-read): the table of the 2019-09 and 2020-12 vocabularies, `grammar/jsonschema/vocabularies.tsv`, staged into `ts/src/vocabularies.ts` and `go/vocabularies.tsv` by `make vocabularies` and held to it by both suites; a custom meta-schema whose `$vocabulary` lists vocabularies narrows the schemas that name it to those vocabularies' keywords and the core vocabulary's, each other keyword of the dialect an annotation under `x` (`listedKeys`, in the upgrade stage, on the keywords as written); a vocabulary listed with any value but `false` that aontu does not read refuses with `jsonschema_vocabulary`, class `reference`, in `test/spec/errcodes.tsv`; the table decides format assertion, so 2019-09's format vocabulary asserts where required; `$vocabulary` in a schema is an annotation. Found on the way and fixed in both ports: an unknown format under the format-assertion vocabulary refused only where another keyword scoped the string kind. 15 `jsonschema-import` rows and four re-pinned, every expectation from both engines. The suite: `vocabulary.json` passes in the 2020-12 and 2019-09 directories, 2,301 of 2,337 and 2,249 of 2,293 tests, under ledgers of 14 and 22 rows with bounds tightened from 15 and 23. **The published meta-schemas**, [ADR-064](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-064--the-published-meta-schemas-ship-with-the-importer): the meta-schemas of the five dialects and the 2019-09 and 2020-12 vocabulary meta-schemas, as json-schema.org serves them, vendored in `test/vectors/json-schema-spec/` under json-schema-spec's BSD 3-Clause licence at `4f56a99`, staged into `ts/src/metaschemas.ts` and `go/metaschemas/` by `make metaschemas` and held to them by both suites, and in every import's document set at their own URIs where the caller gives no document there. Found on the way and fixed in both ports: the pass that checks a subschema nothing reached also walked every document a reference opened, and crashed on a pointer into one that referred to itself elsewhere; it checks the input's own now. 8 `jsonschema-import` rows, every expectation from both engines. The suite: `ref.json`'s "remote ref, containing refs itself" and the valid case of "validate definition against metaschema" pass in all five directories, whose invalid case joins each ledger, a root that is only a `$ref` to the meta-schema not being a map; the ledgers hold 13, 21, 14, 4 and 4 rows under bounds tightened by one each, and the directories pass 2,302, 2,250, 1,804, 1,352 and 1,005 tests. **The meta-schema check**, [ADR-065](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-065--an-input-that-imports-is-checked-against-its-meta-schema): an input that imports is read against its meta-schema, the one its root `$schema` names as written or its dialect's, through a wrapper whose map root declares the meta-schema's recursion, and vetted under `--no-fill --exact-numbers`; what it breaks or lacks refuses with `jsonschema_schema` once at each place, at the innermost subschema as written, nothing inside an embedded resource of another dialect is refused, and a meta-schema whose model does not stand checks nothing and is a loss at `$schema` (`metaCheck` in `ts/src/jsonschema-import.ts` and `go/jsonschema_import.go`). `noMetaCheck`, `--no-meta-check` in both CLIs, turns it off; a model is kept by its URI and document set and a check's findings by the model and the text. Found on the way and fixed first, in both ports: a list's spread met an element again at every meet of the list, so the check of a schema nesting `allOf`, `anyOf` or `oneOf` took time exponential in its depth and TypeScript refused one five deep `empty` ([BUGS.md §57](../../use-cases/BUGS.md), which closed G9 phase 0). 14 `jsonschema-import` rows and one re-pinned, and three rows that test something else set `noMetaCheck`, every expectation from both engines; the suite's counts are unchanged in all five directories, since its meta-schemas refuse none of its schemas. **Departures, three.** (1) The check runs once the import stands, not before mapping, so a schema the importer refuses keeps the refusal that names its keyword. (2) The models are made at run time from the bundled documents and kept within a run rather than committed, since a custom meta-schema needs that road anyway. (3) A refusal names the subschema as written, not the meta-schema's keyword: each position the meta-schema governs is a `boolean|{...}` that fails as a whole, and the keyword location is phase 17's source map. |
| **17**: output units | M | **LANDED 2026-10-10** | **`vet --output flag\|basic` through the importer's source map**, [ADR-066](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-066--a-vet-report-answers-json-schemas-output-units-through-the-importers-source-map). Every `vet` finding carries `pointer`, its path as an RFC 6901 pointer (`pointed` in `ts/src/vet.ts` and `go/vet.go`), and so does the SARIF golden. The importer marks each expression it writes with the keyword it was written for, a reference's copy and each alias declaration a frame of their own, records where each landed as it prints, and carries the spans into the agreed form by the tokens the two share, passing over the head the formatter repeats when it lays a map out one member to a line (`sourceMapOf` in `ts/src/jsonschema-import.ts` and `go/jsonschema_import.go`; `carry` in `ts/src/sourcemap.ts`, `carrySpans` in `go/sourcemap.go`). `jsonschema import --source-map <file>` writes the map, `{sha256, spans}`, as the `sourceMap` option adds it to the report; `vet --source-map <file>` reads it back, refused with exit 2 where it is not one or the text no longer hashes to it, and `--output basic` answers one unit per error, its keyword location through each `$ref` crossed (`vetOutput` and `locate` in `ts/src/sourcemap.ts`, `VetOutput` and `smLocate` in `go/sourcemap.go`). The suite's `output-tests/`, at the commit the rest of the suite is vendored from, run in both harnesses (`ts/test/jsonschema-output.test.ts`, `go/jsonschema_output_test.go`): four of their eight tests pass, and `output-tests/skips.tsv` lists the other four under a bound of four. **Found on the way and fixed, in both ports:** a constraint met from several atoms sited a refusal at the meet, so at its schema object; each part now keeps the site of the call it came from (`sites` on `ConstraintVal` in both). A rider re-sited its value at the call, so a refusal inside an annotated schema was located at the schema object; it keeps its value's own site (`rides` in `ts/src/val/FuncBaseVal.ts`, `riderFuncs` in `go/func.go`), and the deprecation warning, the Deprecated tag and the hover sit on the value. Go refused only the first element past a closed list's end. 39 `jsonschema-output` rows in a new mode, 7 `jsonschema-import` rows under `sourceMap` and two `vet.tsv` rows; the 138 `vet` rows with findings re-pinned for `pointer`, six of them for their site as well; every expectation from both engines agreeing. The ports agree on the text, map and output of 4,358 suite imports and on the text and map of 340 wider ones, the bundled meta-schemas, the remotes, the documentation's schemas and every use case's export, of whose 37,556 spans none is lost. **Departures, three, and the design's section 14 now says so.** (1) `basic` lists one unit per error, where the design said one per finding: a warning is no failure. (2) A unit is as precise as its finding's site: a value a `match()` selects is located at the keyword that wrote it, `prefixItems`, `patternProperties`, `additionalProperties` or a legacy tuple, and a value its own kind's branch refuses, in a schema with no `type`, at the schema object, which the `escape` output tests wait on. (3) Annotations ride the value and are not units, so the `readOnly` output tests wait too. |
| **18**: the round-trip gate | S | **LANDED 2026-10-11** | `import(export(import(S)))` canon-equal to `import(S)` and `subsume` both ways, for every schema the harness imports, the suite and a pinned SchemaStore subset, with each port's timing recorded; after the recursion design's P3. **Fixed in both ports, from a probe of the round trip over the suite's schemas**, of whose 1,709 groups 990 came back canon-equal and subsuming both ways: `subsume` read `nil` as residue, so a forbidden key or a closed spread on the general side was `undecided` and a key the specific side forbade was refused, where `nil` admits nothing ([the rules](../../docs/reference-language.md#subsumption)); two identical atoms, as `rest(nil)` against itself, were `undecided`, where values of one hash form are one value unless a recursion inside names a definition (`identical` in `ts/src/subsume.ts`, `subIdentical` in `go/subsume.go`); and TypeScript's export took a map with keys `$ref` and `$dynamicRef` for a reference and crashed, where both ports now walk only the keywords that hold a schema (`eachSchema`, `schemaEach`). Rows in `test/spec/subsume.tsv` and `jsonschema.tsv`, and the residual rows of `constraint-contains.tsv`, `constraint-nof.tsv`, `constraint-when.tsv` and `rest.tsv` re-pinned, every expectation from both engines; 1,381 groups now round-trip. **The gate**, [ADR-068](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-068--an-import-comes-back-from-its-own-export), in both harnesses (`ts/test/jsonschema-roundtrip.test.ts`, `go/jsonschema_roundtrip_test.go`, over the suite's groups as `ts/test/suite.ts` reads them): each group of the suite's five dialect directories is imported, exported and imported again, and must come back with the same hash form, or the same canon, its root's riders included, with `subsume` both ways; a group that does not is a row of `test/vectors/jsonschema/roundtrip.tsv`, bounded at 61, and a listed group that comes back fails the run. 1,648 of the 1,709 groups come back in both ports, and the ledger's 61 rows are ADR-068's boundary: 36 for `rest()` (phase 12's departures 3 and 5), 14 for keywords their dialect does not name, 6 for vocabularies, 2 for the format vocabulary, and one each for a distributed positional guard, a cut recursion and an `unevaluatedProperties` guard over undeclared names. A `oneOf` of one branch applies in place, so the annotation harness passes 58 of its 84 assertions and its ledger, with both ports' bounds, shrinks from 28 rows to 26. **Then the spellings, in both ports:** a conjunction's canon and hash form write its terms by rank, then in code-point order, and `nof` sorts its branches as it renders them (`meetOrder` in `go/conjunct.go`, the canon of `ts/src/val/JunctionVal.ts`, `nofCanon`); the import writes guarded names and patterns and the pattern spreads in code-point order, reads a kind split no keyword narrows as `any`, holds a member written as `additionalProperties`'s schema to it, keeps a `$dynamicRef` record only where the export can write it back, reads a `oneOf` of one branch as `anyOf`, the `not` of a schema admitting everything as `nil`, and a `const` beside its own kind's `type` as the literal; the export writes closed literal bags as `const` and `enum`, chooses `propertyNames` or `patternProperties` by the key test's spelling, writes a plain spread beside no pattern as `additionalProperties`, sets a `__proto__` key as data, writes a disjunction's shared atoms once (`unshare`, `schemaUnshare`), a written `nil` root as `not: {}`, and `\d`, `\w`, `\D` and `\W` as written, amending ADR-060 decision 6. Go's `clonePathKind` shared one `empty()`, `open()`, `close()`, `acyclic()`, `inverse()` or `rel()` value among an alias's uses, so the export wrote such a definition as a `$ref` to itself (`js-alias-of-*` rows). Rows in `jsonschema.tsv`, `jsonschema-import.tsv`, `alias.tsv`, `constraint-contains.tsv` and `constraint-nof.tsv`, and the canon rows of `aontu-profile.tsv`, `hcanon.tsv` and `marks.tsv` re-pinned, every expectation from both engines; three use cases' pinned canon and model tree re-derived. **The SchemaStore subset**: thirty draft-07 schemas under `test/vectors/jsonschema/schemastore/`, copied byte for byte from SchemaStore's `src/schemas/json/` at `3ccab69` with its Apache-2.0 `LICENSE` and `NOTICE`, run the same round trip (`ts/test/jsonschema-schemastore.test.ts`, `go/jsonschema_schemastore_test.go`, through the suite's routine, `roundTrip` in `ts/test/suite.ts` and `schemaRoundTrip` in `go/jsonschema_roundtrip_test.go`). 24 come back in both ports, and `schemastore/roundtrip.tsv` holds the other 6 under a bound of 6: draft-07's `deprecated`, kept under `x` and dropped by the export, alone in `codecov`, `jest`, `ruff` and `uv`, and in `stylelintrc` beside a disjunction distributed over a waiting count and a waiting `when`; and in `claude-code-settings` draft-07's `$defs`, which that dialect does not name either. **What the subset found, fixed in both ports** with rows in `meta.tsv`, `alias.tsv`, `optional.tsv`, `constraint-nof.tsv`, `jsonschema.tsv` and `jsonschema-import.tsv`, every expectation from both engines: the import names a `definitions` member `d_` and its key unless `$defs` holds the key, amending phase 15's departure 6, which took the suite's three `$id` rows out of its ledger; an `anyOf` of distinct literals beside other kinds is `\|`, its kinds in `type`'s order; and no `type` is written beside an `enum` of its kind, nor a `propertyNames` every string passes. The export folds a disjunction into `enum` only where no member carries a rider; writes a narrowed copy as its `$ref` beside the keywords that differ and those they read (`TOGETHER` in `ts/src/jsonschema.ts`, `schemaTogether` in `go/jsonschema.go`), with its `type` beside a keyword of one kind; and settles a waiting value that reaches nothing outside itself alone (`settledAlone`), writing a waiting meet as `allOf` and a waiting count in a template from its branches. A written `nil` under an optional key refuses only a value supplied, amending [ADR-046](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-046--a-written-nil-under-an-optional-key-forbids-the-key) (`literalNilRefuses` in `ts/src/val/MapVal.ts` and `go/mapval.go`). Riders survive a flattened meet (`norm` in `ts/src/val/ConjunctVal.ts` and `go/conjunct.go`), a TypeScript function's argument (`ts/src/val/FuncBaseVal.ts`), a count's branch settled over passes, and a disjunction's meet with an annotated or aliased peer, which they ride once (`ts/src/val/DisjunctVal.ts`, `go/disjunct.go`); a copy of a waiting count settles where it is used (`ts/src/val/ConstraintVal.ts`, and `go/clone.go` copying its arguments); and Go keeps one snapshot store per run (`unifyRoot` in `go/unify.go`). **Found by the pull request's review, in both ports:** the fallback compared canon without the root's riders, so a round trip that lost only a root annotation passed, and now compares them, which put fourteen suite groups and `claude-code-settings` in the ledgers, each a keyword its dialect does not name; a refused first import failed nothing, and fails the round trip now; `{"not": {}, "title": …}` imported as a `meta()` over a written `nil`, which does not stand, where a schema object admitting nothing now keeps no annotations (`bottom` in `ts/src/jsonschema-import.ts`, `importBottom` in `go/jsonschema_import.go`); and the export refused a written `nil` under `--at '$'`, which names the root. Rows in `jsonschema.tsv` and `jsonschema-import.tsv`. **Time and peak memory**, one run each on a four-core session container: the SchemaStore round trip takes 28.1 s and 265 MB in Go and 69.6 s and 744 MB in TypeScript; the suite's round trip 13.7 s and 73 MB in Go and 77.9 s and 447 MB in TypeScript; and an import of the 2020-12 meta-schema through the CLI 0.15 s and 24 MB in Go and 0.85 s and 113 MB in TypeScript. They are the first figures for each, so none is a regression. On the way, TypeScript's export of `stylelintrc` fell from 113 s to 6 s once the exporter settled every value apart on one engine (`scratch` in `ts/src/jsonschema.ts`), and the TypeScript suite round trip from 131 s to 78 s once the harness did the same and decided a differing canon before asking `subsume`. Two fifths of what remains is one ledgered group, `unevaluatedProperties.json`'s "dynamic evalation inside nested refs" in the 2020-12 and 2019-09 directories, whose export takes 16 s to import in each: the importer evaluates each schema object's meet alone to find one that admits nothing, and a nested export repeats that evaluation at every level. **Departures:** two. (1) The round trip keeps ledgers of its own, `roundtrip.tsv` beside the suite and beside the subset, where the design named the skip ledger: a group can pass every instance and still not come back, and one ledger would hide which. (2) The gate compares values, so an identity riding a definition the value names and does not hold is outside it; the export reports the `$id` it drops there as a loss (ADR-068). |
