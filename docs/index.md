# aontu documentation

aontu is a JSON structure **unifier**: a small language (a
purpose-specific dialect inspired by [CUE](https://cuelang.org/)) and an
engine that merges partial structures into one consistent result, or
reports exactly where they conflict. The same source can describe data,
the schema that constrains it, and the defaults that fill it in: all in
one notation, all combined by a single operation: *unification*.

This repository ships **two implementations kept in parity**:

- **TypeScript** in [`../ts/`](../ts/): the canonical implementation,
  published to npm as [`aontu`](https://npmjs.com/package/aontu).
- **Go** in [`../go/`](../go/): a port
  (`github.com/aontu-lang/aontu/go`) that mirrors the core semantics.

Both are checked against one language-agnostic test suite in
[`../test/spec/`](../test/spec/), and every example in these pages is
executed by that machinery too: the outputs come from the engine, not
from the author's memory.

## How this documentation is organised

The documentation is split by **what you are trying to do** when you
open it. Reach for the part that matches your need:

| If you want to…                                               | Read |
|---------------------------------------------------------------|------|
| **Learn** aontu from zero by building something, step by step | [Tutorials](tutorial.md) |
| **Accomplish a specific task** you already have in mind       | [How-to guides](how-to/) |
| **Look up** exact syntax, semantics, options, or API surface  | [Language reference](reference-language.md) · [API reference](reference-api.md), with three supplements below |
| **Understand unification itself**: meet, top, bottom, the lattice | [Unification](unification.md) |
| **Understand** how and why the engine works the way it does   | [Explanation](explanation.md) |
| **See whole systems defined**, each with its checks runnable  | [Use cases](use-cases.md) |

There are five tutorials, each showing the output of every step: a
config that is schema, defaults, and data at once; the graph layer of
identity, relations, and reachability; sharing a model as a versioned
package; computing source files from a model; and reading the
language's formal definition, one rule at a time. The
[index](tutorial.md) says what each one assumes.

The how-to guides are one page per task, grouped seven ways: coming
from another language; run, embed and integrate; templates, defaults
and composition; schemas and constraints; query, explain and change;
validate and evolve; modules and multi-file. If you already know CUE,
start with [Move from CUE to aontu](how-to/aontu-for-cue-users.md), and
turn CUE comprehensions into aontu with
[Map CUE comprehensions to aontu](how-to/map-cue-comprehensions.md).
To compare dates, times, and durations as the calendar and the clock
do, rather than as text, see
[Use dates, times, and durations](how-to/use-dates-times-and-durations.md).

Three capabilities have doorways of their own:

- **Declare and check relations.** Entities carry identity, the edges
  between them are declared in the model, and the engine checks both.
  The recipe is [check relations](how-to/check-relations.md); the live
  version is [`use-cases/12-relations`](../use-cases/12-relations/);
  the normative rules are under
  [Declared relations](reference-language.md#declared-relations).
- **Write a recursive schema.** A schema can name itself, so trees and
  nested structures validate to any depth. The recipe is
  [define a recursive schema](how-to/define-a-recursive-schema.md);
  the live version is
  [`use-cases/13-recursive-schema`](../use-cases/13-recursive-schema/);
  the semantics are under
  [Recursive references](reference-language.md#recursive-references-fixpoints).
- **Generate code from a model.** The field names, types and
  optionality a Go struct or a TypeScript interface needs are already
  in the model, and the unifier computes the file: a rule set over the
  records, `match` for the type mapping, a backtick string to carry the
  target text, and a component tree of files and lines that a generator
  runtime writes to disk and holds against its golden. The recipe is
  [generate code from a model](how-to/generate-code.md); the live
  version, with three targets in one document and a check that both
  ports build identical trees, is
  [`use-cases/15-code-generation`](../use-cases/15-code-generation/). The
  rules for the tree itself are the
  [Generation reference](reference-generation.md).

Six reference sections sit beside the two above. Each is a surface
that cuts across the language reference rather than a part of it, which
is what the language reference, organised by topic, cannot show at
once:

- [Generation reference](reference-generation.md). The component tree:
  every component node, the props it carries, the children it admits,
  and what `aontu render` and `aontu trace` do with a tree.
- [Functions reference](reference-functions.md). The call surface of
  every built-in: arity, argument modes, accepted kinds and result
  words, as one table and as slices through it.
- [Error reference](reference-errors.md). Every registered error code,
  by class, with what raises it and what a report carries.
- [Packages reference](reference-packages.md). The files the package
  system keeps, every field `pkg.aontu` declares, the name rules, the
  caps, what an archive may hold, and every refusal code.
- [Grammar reference](reference-grammar.md). The published grammar rule
  by rule, the spellings the parser accepts beyond it, and what holds
  the four grammar files to the engine.
- [Agent and editor reference](reference-agents.md). Every door a
  machine comes in by, the one answer shape they share, what none of
  them does, and the posture each takes towards includes.

Tooling:

- [The `aontu` command](reference-api.md#command-line-interface). One
  binary, one verb per task, both implementations (the MCP server is
  TypeScript-only). Each verb has its own reference section:
  - validate: [`vet`](reference-api.md#aontu-vet), wrapped for CI as a
    [GitHub Action](../vet-action/README.md)
  - evolve a schema: [`subsume`](reference-api.md#aontu-subsume),
    [`breaking`](reference-api.md#aontu-breaking)
  - ask and change: [`get`](reference-api.md#aontu-model-get),
    [`why`](reference-api.md#aontu-model-why),
    [`set`](reference-api.md#aontu-model-set),
    [`trim`](reference-api.md#aontu-trim)
  - identity and relations:
    [`relations`](reference-api.md#aontu-relations),
    [`reaches`](reference-api.md#aontu-reaches),
    [`view`](reference-api.md#aontu-view)
  - export and pin: [`jsonschema`](reference-api.md#aontu-jsonschema),
    [`hash`](reference-api.md#aontu-hash)
  - generate: [`template`](reference-api.md#aontu-template),
    [`trace`](reference-api.md#aontu-trace) (the guide:
    [Generate code from a model](how-to/generate-code.md))
  - depend and publish: [`sync`](reference-api.md#aontu-sync),
    [`add`, `get`, `remove`](reference-api.md#aontu-add-aontu-get-aontu-remove),
    [`why`](reference-api.md#aontu-why),
    [`publish`](reference-api.md#aontu-publish),
    [`pkg`](reference-api.md#aontu-pkg)
  - hand over: [`agentsmd`](reference-api.md#aontu-agentsmd)
  - keep in the agreed form: [`fmt`](reference-api.md#aontu-fmt) (the form: [The formatted form](reference-language.md#the-formatted-form); the guide: [Format a document](how-to/format-a-document.md))
  - state the language version: [`upgrade`](reference-api.md#aontu-upgrade) (the version: [The language version](reference-language.md#the-language-version-aontu); the guide: [Upgrade a file's language version](how-to/upgrade-a-file.md))

  With no file at all, `aontu` starts a REPL.
- [Language Server (LSP)](lsp.md). The `aontu-lsp` diagnostics server
  (TypeScript and Go), how to wire it into an editor, and the reusable
  LSP library API.
- [The MCP server](reference-api.md#the-mcp-server). `aontu mcp`, a
  Model Context Protocol server over stdio, answering with the
  identical reports the CLI prints.

For agents:

- [The aontu skill](skill/SKILL.md). An agent-facing teaching pack:
  the [grammar card](skill/grammar-card.md), a
  [worked example ladder](skill/examples.md) whose documents the test
  suite executes, and the [error-code index](skill/error-codes.md).
-  [The published
  grammar](reference-language.md#the-published-grammar): [`grammar/aontu.abnf`](../grammar/aontu.abnf)
  to read, with railroad diagrams; [`aontu.gbnf`](../grammar/aontu.gbnf)
  and [`aontu.lark`](../grammar/aontu.lark) for constrained decoding.

Contract:

- [The trust contract](trust.md). Hermeticity, termination,
  determinism, and sandboxing: what a host may rely on when evaluating
  an aontu document, and where each guarantee is conditional.

For contributors:

- [The style guide](../STYLE-GUIDE.md). How these pages are written:
  Diátaxis placement, the voice, the banned-phrase list, and the
  snippet directives under which every example runs.

### Why the split?

The four kinds of document answer four different questions and are kept
separate on purpose. A tutorial holds your hand and is allowed to omit
detail; a how-to assumes you know the basics and just need the recipe; a
reference is exhaustive and dry so you can trust it as the source of
truth; an explanation is discursive and is the only place that argues
about trade-offs. Mixing them (a reference that teaches, a tutorial
that digresses into design rationale) serves none of those needs well,
so each lives in its own file.

The rule applies to the toolkit as much as to the language, which is
why a verb can appear in all four kinds without any of them repeating
another: met once, in passing, while a tutorial builds something; given
as a recipe for one goal in a how-to guide; specified exhaustively
(every flag, every exit code) in the API reference; and argued for,
never merely listed, in the explanation. The use cases stand alongside
as whole worked systems, each holding a `check.sh` that CI runs.

## A 30-second taste

```aontu
# A schema, a default, and data — unified into one result.
port: *8080|integer
host: string
host: "localhost"
```

Unifying the three lines above yields:

```json
{ "host": "localhost", "port": 8080 }
```

The `port` is constrained to be an `integer`, defaults to `8080`, and,
because nothing overrode the default, `8080` is what comes out. `host`
is constrained to a `string` and pinned to `"localhost"`. Conflicting
facts (a second `port: "high"`, say, or a `port: 1.5`) are refused
with a precise error rather than silently resolved: the preferred
branch keeps the kind it names, which is
[argued in the explanation](explanation.md#a-preference-is-gated-by-kind-not-by-family).

Try it without writing a file: both implementations ship an `aontu`
command that evaluates a file, reads stdin, or starts a REPL:

<!-- test: run -->
```sh
$ echo 'port: *8080 | integer' | aontu
{
  "port": 8080
}
```

Start with [build a config that checks itself](tutorial-config.md),
the first of five [tutorials](tutorial.md).
