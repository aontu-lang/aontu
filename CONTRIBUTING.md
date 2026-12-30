# Contributing to Aontu

The actual contributor guide is [AGENTS.md](AGENTS.md) — repository
layout, build and test commands, the shared spec format, the parity
rules, and the conventions both human and agent contributors follow.
This file is the short version and the pointers.

## The three fundamentals

Recorded in [ADR.md](ADR.md); do not reverse them without a new ADR
entry:

- **ADR-102** — the TypeScript (`ts/`, canonical) and Go (`go/`)
  implementations stay at full parity, proved by the shared spec suite.
- **ADR-103** — test coverage stays at 100 % in both implementations,
  with every exclusion justified in the source.
- **ADR-105** — where a host subsystem supplies semantics, Aontu
  defines the meaning and rewrites the input rather than trusting the
  host.

A decision about the language's design is recorded in [LDR.md](LDR.md)
instead, under the same rules.

How work is done is [DEV-PROCESS.md](DEV-PROCESS.md), and it holds code
comments to a gate: a comment is only for surprising code, and as short
as it can be; intent goes in identifier names,
business logic and requirements go in documents. `make comments` runs
the gate, and it checks accuracy as well as form.

## The shared-spec-first workflow

Cross-language behaviour lives in `test/spec/*.tsv`, run by both
`ts/test/spec.test.ts` and `go/spec_test.go`. A behaviour change starts
with a spec row, then lands in the canonical TypeScript implementation,
then in the Go port — it is only "shared" once both pass. `ts/dist` and
`ts/dist-test` are committed, so rebuild after editing `ts/src` or
`ts/test`.

```sh
make build   # build both implementations (rebuilds ts/dist)
make test    # run both suites against the shared spec
make cov     # check the ADR-103 coverage floor
make comments # check the comment gate (also run by pre-push)
```

## The parity probe

A spec row's expected value must be obtained by running **both**
implementations and requiring them to agree — never copied out of one:
`echo 'x:1.0' | node ts/bin/aontu.js -c` and
`(cd go && echo 'x:1.0' | go run ./cmd/aontu -c)`. Writing the
expectation from one engine's output is how a divergence gets baselined
as the contract ([docs/contributing/testing.md](docs/contributing/testing.md#the-parity-probe),
"The parity probe").

## Releasing

Two artifacts, one version series (ADR-104), one workflow file — and
half of it is irreversible, so the process has guards rather than steps
to remember.
[`docs/release-and-tag.md`](docs/release-and-tag.md) is the whole story;
the short version is:

```sh
make publish V=x.y.z GOV=x.y.z   # one number, for npm and the Go module
```

That bumps, runs both suites, pushes `main`, and dispatches the publish
workflow, which publishes to npm over OIDC and then writes both tags.
Never run `npm run repo-publish` locally: it publishes over a token and
bypasses trusted publishing entirely.

## Where use-cases/ fits

[use-cases/](use-cases/) is eighteen enterprise-shaped systems built as
real Aontu documents, each with a `check.sh` that drives the CLI and
asserts every outcome. Defects found while building them are recorded
in [use-cases/BUGS.md](use-cases/BUGS.md), with minimal reproductions
under [use-cases/repros/](use-cases/repros/). Those repros are **candidates
for `test/spec/` rows** — each documents a behaviour that, once fixed
(or confirmed as designed), should be pinned by a probed shared row.
They exercise the TypeScript implementation only, so ADR-102 applies:
a repro becomes a spec row via the parity probe, not by copying.

Security reports go through [SECURITY.md](SECURITY.md), not the issue
tracker.
