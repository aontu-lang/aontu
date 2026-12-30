# aontu — agent & contributor guide

aontu is a JSON structure unifier (a purpose-specific dialect inspired by
[CUE](https://cuelang.org/)). This repository ships **two implementations
kept in parity**: **TypeScript** in `ts/` (**canonical**) and
**Go** in `go/`, a port that mirrors its semantics.

Three decisions govern everything below and are recorded in
[`ADR.md`](ADR.md): **ADR-102** (the two implementations stay at full
parity, proved by the shared spec), **ADR-103** (coverage stays at 100 %
in both, with every exclusion justified in the source), and **ADR-105**
(where a host subsystem supplies semantics, aontu defines the meaning and
rewrites the input rather than trusting the host). Read those before
proposing a change that touches one implementation only, that adds code
no test reaches, or that hands a value to a host library to interpret.

**`ADR.md` is for architecture and implementation decisions, never
language design: a language design decision goes in
[`LDR.md`](LDR.md)**, under the same rules.

**This file is an index, capped at 1200 words before
[Client work](#client-work) and gated by
[`ts/test/agents-guide.test.ts`](ts/test/agents-guide.test.ts).** Add
detail to the pages below, not here.

## Where the detail lives

| Page | What it carries |
|------|-----------------|
| [DEV-PROCESS.md](DEV-PROCESS.md) | how work is done: testing, docs, comments, the decision record, `sketch/`, `admin/` — read first |
| [contributing/testing.md](docs/contributing/testing.md) | the shared `test/spec/*.tsv` suite and its modes, the generated-copy generators (`sig`, `helpdoc`, `aontu`), adding a behaviour, the parity probe, the vet ≡ eval differential, the JSON Schema suite, the divergence ledger |
| [contributing/parity.md](docs/contributing/parity.md) | what the Go port covers, why the `@tabnas` pins are exact, the numeric tower |
| [contributing/conventions.md](docs/contributing/conventions.md) | comments, what a document is for, module vs package, site attribution, provenance, colour, the mutation caveat |
| [contributing/capability-review.md](docs/contributing/capability-review.md) | the progress register and its same-commit rule |
| [contributing/language-changes.md](docs/contributing/language-changes.md) | semantic changes |
| [STYLE-GUIDE.md](STYLE-GUIDE.md) | how documentation is written — normative, read before editing any page |
| [docs/shared-spec.md](docs/shared-spec.md) | the shared TSV format |
| [docs/release-and-tag.md](docs/release-and-tag.md) | releasing and tagging, including without `gh` |
| [DIVERGENCE.md](DIVERGENCE.md) | permanent TS/Go non-parity |
| [docs/trust.md](docs/trust.md) · [docs/lsp.md](docs/lsp.md) · [docs/index.md](docs/index.md) | the trust contract · the language server · the documentation set |

## Repository layout

```
.
├── ADR.md               # architecture and implementation decisions
├── AGENTS.md            # this file
├── CLAUDE.md            # symlink to AGENTS.md
├── DEV-PROCESS.md       # how work is done
├── DIVERGENCE.md        # permanent TS/Go non-parity
├── LDR.md               # language design decisions
├── STYLE-GUIDE.md       # how documentation is written
├── Makefile             # fans out to ts/ and go/
├── aontu/               # the built-in aontu: models, named by their path
├── admin/               # notes, trackers, scripts
├── docs/                # only valid, up-to-date documentation
├── sketch/              # working files, to be ignored
├── editors/             # editor clients (VS Code, Emacs, Vim, JetBrains) → aontu-lsp
├── test/spec/           # shared *.tsv test cases (language-agnostic)
├── ts/                  # canonical TypeScript implementation
│   ├── src/  test/      # source and tests
│   └── dist/ dist-test/ # COMMITTED compiled output
└── go/                  # Go port (package aontu, cmd/aontu, cmd/aontu-lsp)
```

Both implementations ship an `aontu` CLI and an `aontu-lsp` language
server, kept in parity down to their output text; the MCP server is
TypeScript-only.

## Build & test

```sh
make build      # build-ts + build-go      make install  # this clone on PATH
make test       # test-ts  + test-go       make prose    # the Vale gate
make comments   # the code-comment gate    make hooks    # install .githooks
```

`make comments` is `node admin/scripts/comment-gate.cjs`; `make prose`
is `vale --minAlertLevel=error $(node ts/scripts/gated-docs.cjs)` and
`node ts/scripts/vale-counts.cjs`.

Per language: `cd ts && npm install && npm run build && npm test`;
`cd go && go build ./... && go vet ./... && go test ./...`.

`ts/dist` and `ts/dist-test` are **committed**, so rebuild after changing
`ts/src` or `ts/test`. A static analyser therefore reports every
`ts/src` finding twice; DeepScan excludes `/ts/dist` and `/ts/dist-test`
in its dashboard settings, which no pull request can set.

`ts/src/tsconfig.json` carries `noUnusedLocals`, `noUnusedParameters`,
`noImplicitReturns` and `noFallthroughCasesInSwitch`, so an unused import
or a routine that answers on only some paths fails the build rather than
reaching an analyser. The test project is not gated the same way.

### Before you push

`make quick`, then the tests of what changed. **Local testing takes a
few minutes at most**: `make test`, `make cov` and the use cases belong
to the daily CI, never run locally ([DEV-PROCESS.md](DEV-PROCESS.md#testing)).

`make hooks` points git at [`.githooks/`](.githooks), whose `pre-push`
runs the comment gate. CI's gate group enforces it and the style rules
through `ts/test/comments.test.ts` and `ts/test/docs-style.test.ts`.

Two failures are found in CI rather than locally: a generated copy or
`ts/dist` not rebuilt (the happy path refuses a tree `make build-ts`
changes), and a use case broken by a language change.

CI is two workflows.
[`build.yml`](.github/workflows/build.yml), on every push and pull
request, Linux only, five minutes at most: the happy path and **one
sampled group** of the TypeScript suite from
[`ts/test/groups.tsv`](ts/test/groups.tsv).
[`daily.yml`](.github/workflows/daily.yml), nightly on `main` and on
every push to `release`, runs the rest: three operating systems, both
suites whole, coverage, use cases, the system, the specification, prose,
CUE, packages.
Pushing an edit to `.github/workflows/` needs an account with the GitHub
`workflow` OAuth scope.

## Releasing

Pull requests merge into `main`; releases come from `release`, a
fast-forward of `main`. A release publishes over OIDC, by dispatching
`publish.yml` on `release`, never a local token publish, which
bypasses the OIDC exchange. `make publish V=x.y.z GOV=x.y.z`
bumps on `main`, moves `release` and dispatches; without the `gh` CLI,
see [docs/release-and-tag.md](docs/release-and-tag.md), "Releasing
without `gh`".

## The rules that are easy to get wrong

- **An expected value in a shared spec row is obtained by running both
  engines and requiring them to agree**, never copied out of one.
  Writing it from one engine baselines a divergence as the contract, and
  nothing in the suite can warn you. See
  [the parity probe](docs/contributing/testing.md#the-parity-probe).
- **A behaviour is shared only once it passes in both ports** (ADR-102).
  TypeScript alone is *partial*.
- **A structural divergence registers like any other** (ADR-102): two
  shapes that answer the same bytes pass every shared row, so nothing
  but [`ts/test/parity.test.ts`](ts/test/parity.test.ts) and
  [`DIVERGENCE.md`](DIVERGENCE.md) can catch them. Recording one in a
  contributor page is absorbing it.
- **Error codes are append-only and never renamed**; a class change is
  breaking, and a new engine code lands with its
  [`test/spec/errcodes.tsv`](test/spec/errcodes.tsv) row in the same
  change.
- **A phase's row in
  [`sketch/capability-review/progress.md`](sketch/capability-review/progress.md)
  changes in the same commit that changes its status.** Forward-looking
  design is the gap documents G1–G12; the register is the only record of
  what has been built.
- **A comment is only for surprising code, and as short as it can be**
  ([DEV-PROCESS.md](DEV-PROCESS.md#code-comments)),
  and a comment naming a path, symbol or decision that does not resolve
  fails the build.
- **A `Val` tree is single-use.** Do not cache, reuse or re-unify a
  parsed `Val`; clone first. Both ports.
- **A transient task reports while it runs.** Every build, test run,
  script, background command, wait on CI and subagent prints a status
  line at least every 30 seconds, however minimal, with a percentage
  complete when one can be estimated (`checks 12/32, 37%`), and an agent
  relays progress to its person at the same cadence. A silent task cannot
  be told from a hung one.
- **This repository keeps no prompt log**, anywhere.

## Client work

Never mention or identify a private work-tracking repository, even indirectly,
in this repository or in anything the client can see. This includes code,
comments, documentation, configuration, branch names, commits, issues, pull
requests, chat messages, and visible tool calls or output.

Only plain delivery and task identifiers may be shared from internal tracking.
For example, “Delivery `rounds`, task `restart`.” Keep repository names,
URLs, paths, skill names, project and session identifiers, and transcript
references private. Describe the product work and test results normally.

## Set up the client checkout

Create a relative symlink named `CLAUDE.md` at the repository root pointing to
`AGENTS.md` and commit the symlink. On first setup, run `ln -s AGENTS.md CLAUDE.md`
from the root. On repeat setup, verify `readlink CLAUDE.md` prints `AGENTS.md`.
If a regular file already exists there, preserve its instructions in `AGENTS.md`
before replacing it. The target belongs to this client checkout.

## Track the current session

When you start a delivery, rename the active chat to its plain delivery ID if
the chat host supports renaming. Update the title when you switch deliveries.
Keep the private session key stable. If renaming is unavailable, continue
recording the worked tasks in the same session.

In the deliverable description README, link to the session that worked on it.
Use the host's existing client-accessible conversation URL for a client README.
Keep private tracking links inside the private delivery report. Record the
real chat URL privately when available and link every worked task so the
report can link the session record even when the host supplies no URL.
Keep links to earlier sessions when another session takes over.

Record a timestamped session history entry of `working` when work starts or
resumes. Once the final response has been delivered and work is waiting on the
user, record `awaiting_input`. Keep `working` through progress updates. If
the host exposes delivery only after the turn ends, use its completion hook
or record the observed event on resume. Use `unknown` if activity cannot be
confirmed. Refresh the reports after a transition.

Capture each turn once in the session's private `turns.csv`. Use the capture
helper to maintain `requests.idx`, which lists only the physical CSV line
numbers of user requests. Preserve the exact message, role and turn number.

## Describe the goal

For every private node you create or update, keep both fields short and to the
point. Use as many sentences as needed to make the goal or its state clear.

- **`desc`** states the intended outcome. For a project or delivery, name the
  capability it will provide. For a task, name the result that would finish it.
- **`statusDetail`** states where that goal stands. Say what is possible now
  and, if it affects the plan, name the remaining gap, blocker or decision.

Apply the same rule to the overall collection, sessions and messages. A
session summarizes its goal and where the work stood at handoff. A message
annotation captures the request or decision and its disposition. Preserve
the original message verbatim.

For example, a rounds delivery could have `desc` “Let players play a series
of rounds” and `statusDetail` “Players can start another round. The score still
resets between rounds.”

Keep PR and issue details, links, branch names, commit IDs, implementation
steps and test logs out of both fields. Put supporting references and
verification evidence in private history notes. When updating an older
summary that reads like a work log, condense it to the current goal and outcome.
At handoff, keep the task state and its history in sync. Update a parent
summary when the goal it describes has moved forward or its outlook has changed.

## Before and after a product pull request

1. **Before opening the product PR**, set each task whose implementation is
   ready to submit to `awaiting_merge` in its private record. In its history,
   record what was tested, the readiness time, and the branch or commit. Refresh
   the affected delivery and project summaries and reports. Open a private
   tracking PR, merge it, and confirm the update is on the tracking default
   branch. Only then submit the product PR.
2. **During review**, keep those tasks in `awaiting_merge` while the change
   is ready and waiting. If changes are requested that require more work,
   return the affected tasks to `in_progress` and record the reason. If the
   PR closes unmerged, record whether the work has resumed or returned to
   the queue.
3. **After the product PR merges**, verify the merge on the intended target
   branch. Set each task fully delivered by that merge to `done`. Append the
   actual merge time, product PR reference and merge commit to its private
   history. Refresh the summaries and reports, then open and merge a second
   private tracking PR. Confirm the completed tasks are on the tracking
   default branch.

Keep all tracking operations and references private under the sharing rules
above. The product PR describes the product change and its tests.
