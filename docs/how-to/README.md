# How-to guides

One task per guide. Each assumes you know the basics (the
[first tutorial](../tutorial-config.md) teaches those, and the
[index](../tutorial.md) lists the rest), solves one job, and links
the reference for depth. Every example is executed by
`ts/test/docs.test.ts`: what a guide shows is what the engine did.

<!-- Generated from the guides' own frontmatter; regenerate by
     re-running the snippet in the docs rewrite PR, or edit by hand
     and keep order consistent with each guide's `order` field. -->

## Coming from another language

Mapping what you already write elsewhere to aontu.

- [Move from CUE to aontu](aontu-for-cue-users.md). Map what you write in CUE to what aontu writes, know where the same text gives another answer, and find the aontu verb for each `cue` command.
- [Map CUE comprehensions to aontu](map-cue-comprehensions.md). Write each CUE comprehension in aontu, from a filtered list of new records to a map keyed by a field, with `each`, `pack`, `filter`, `emit`, `match`, `apply` and `at`.

## Run, embed and integrate

Getting aontu into your process or pipeline, and its answers out.

- [Run a file or start a REPL](run-cli-and-repl.md). Evaluate a file, read from stdin, or question a document interactively with the `aontu` command.
- [Call aontu from TypeScript](call-from-typescript.md). Embed the engine in Node with the `Aontu` class: parse, unify and generate from your own code.
- [Call aontu from Go](call-from-go.md). Embed the engine with the Go port: the same three calls, with errors returned instead of thrown.
- [See the canonical form](see-canonical-form.md). Print what a document means (defaults, disjunctions and all) instead of what it resolves to.
- [Inject values from the host program](inject-host-values.md). Fill `$name` variables from the calling program to parameterise a model from code.
- [Give an agent an entrypoint to a definition](give-an-agent-an-entrypoint.md). Generate a ground-truth stanza with `aontu agentsmd` and serve the verbs over MCP with `aontu mcp`.
- [Collect errors instead of throwing](collect-errors.md). Gather every problem in one pass with `collect: true` (TypeScript) or `Check` (Go) instead of stopping at the first.
- [Read a conflict error](read-a-conflict-error.md). What a conflict message names, in what order, and how to tell a conflict from an unresolved path.
- [Wire your editor](wire-your-editor.md). Connect `aontu lsp` to VS Code, Neovim, a JetBrains IDE, or any LSP client for diagnostics as you type.

## Templates, defaults and composition

Building one model out of reusable parts.

- [Provide defaults that callers can override](provide-defaults.md). Write a default in a disjunction with the type an override must satisfy, and layer defaults by rank.
- [Apply a template to many keys](apply-a-template-to-many-keys.md). Use a `&:` spread entry to unify one template into every key of a map or every element of a list.
- [Seal generated children](seal-generated-children.md). Close the set of `pack`-generated children and each child's shape in one seal, hold a level open, or seal from the side with a hidden guard.
- [Reference and reshape other parts of the document](reference-and-reshape.md). Pull other parts of the document in by reference, extend them, and relocate them with `move` and `copy`.
- [Keep schema and helper fields out of the output](keep-schema-out-of-output.md). Mark schema and helper fields with `type()` or `hide()` so they constrain and compute without being generated.

## Schemas and constraints

Saying what data must look like, from optional keys to recursive shapes.

- [Constrain every element of a list](constrain-list-elements.md). Type every element of a list with a `&:` spread, and know why a bare `[string]` does not.
- [Forbid unexpected keys](forbid-unexpected-keys.md). Seal a map with `close` so a typo'd or invented key is refused instead of absorbed.
- [Hold keys to a pattern](hold-keys-to-a-pattern.md). Hold every key a pattern matches to one schema with `keyed`, and type or refuse the keys it does not match.
- [Make a field optional](make-a-field-optional.md). Suffix a key with `?` so a field that never receives a value is dropped instead of erroring.
- [Name a reusable constraint](name-a-reusable-constraint.md). Build a `uint8`/`port` vocabulary as a `type()`-marked block of ordinary fields.
- [Define a recursive schema](define-a-recursive-schema.md). Reference a definition inside itself to get a schema that applies at every depth of the data.
- [Model a file system](model-a-file-system.md). Model folders and files as one table of nodes, with a base type, two subtypes of it, and a parent relation whose target must be a folder.
- [Model a microservices architecture](model-a-microservices-architecture.md). Model services and the stores they own as two tables, with a dependency relation that must name a service that can be called and may not loop, and one owner for each store.
- [Use dates, times, and durations](use-dates-times-and-durations.md). Make date, time, instant, and duration values from text, read how an offset and a month count, bound and sort them, write them back as text, and export them to JSON Schema.
- [Carry exact money over JSON](carry-exact-money-over-json.md). Keep money exact inside aontu and cross JSON as a fixed-scale decimal string with a conversion mark.
- [Carry binary data](carry-binary-data.md). Carry bytes through a JSON document as base64, base64url or hex text with `encode`, `decode` and the `bytes` type, include a file's bytes with `--bytes-ext`, and bound the numbers of a binary record with the sized names of `aontu:num`.
- [Export JSON Schema](export-json-schema.md). Export a model as JSON Schema 2020-12 with `aontu jsonschema`, and read the loss report it owes you.
- [Import JSON Schema](import-json-schema.md). Import a JSON Schema 2020-12 document as aontu with `aontu jsonschema import`, and check data against it the way JSON Schema does.
- [Generate code from a model](generate-code.md). Generate target-language source from a model: a rule set over the records, a component tree of files and lines, and `aontu render` to write the bytes and hold them against their goldens.

## Query, explain and change

The model get, model why, model set and trim loop over a live document.

- [Query a path](query-a-path.md). Print one node of the evaluated document by path, or a keys, types, or depth-limited view of it.
- [Explain a value](explain-a-value.md). List every contribution that met at a path (which file, which line, which layer) with aontu model why.
- [Change a value with an overlay](change-a-value-with-an-overlay.md). Append a change to an overlay file with aontu model set, so the original document keeps its bytes and a bad change is refused before it lands.
- [Gate an agent's changes by role](gate-changes-by-role.md). Ask aontu allow whether a role may change a subtree before aontu model set writes it, with the answer read from a role model that is itself an aontu document.
- [Change a pinned value](change-a-pinned-value.md). Rewrite a pinned literal where the author wrote it with aontu model set --in-place, and know the cases where the verb appends instead.
- [Find dead entries](find-dead-entries.md). Report map entries whose removal changes nothing, so layered files do not silt up with lines a template already implies.
- [Draw a model](draw-a-model.md). Draw a model as a dependency tree, matrix or architecture layers with `aontu view`, and gate the committed figures in CI.
- [Draw one figure per group](draw-one-figure-per-group.md). Draw each group of a model as its own ER figure, the groups themselves as a surface map, and commit one file per group with `aontu view`.

## Validate and evolve

The gate verbs: vet, breaking, relations, reaches, and hash.

- [Validate data in CI](validate-in-ci.md). Run aontu vet in a pipeline so a document that does not hold fails the build, with the reason attached.
- [Gate schema changes](gate-schema-changes.md). Gate schema edits with aontu breaking, so a change that would refuse previously valid documents fails the review.
- [Check that components agree about their relations](check-relations.md). Declare a relation once at the field with relate(), acyclic() and inverse(), and have the whole model's edge set checked.
- [Query reachability between entities](query-reachability.md). Ask whether one entity reaches another over the declared edges with aontu reaches, and get the path as the answer.
- [Pin what a document means](pin-a-document-hash.md). Pin a document's meaning to one string with aontu hash, and detect when the meaning moves.
- [Format a document](format-a-document.md). Put a document in the agreed form with `aontu fmt`, gate a repository on it in CI, and read what the formatter will and will not change.
- [Upgrade a file's language version](upgrade-a-file.md). State the engine's language version in each file with `aontu upgrade`, gate a repository on it in CI, and read what a refusal of a newer or malformed declaration means.

## Modules and multi-file

Splitting a model across files, vendoring a dependency closure, and publishing a package.

- [Split a model across files](split-a-model-across-files.md). Load other source files with @"path" so a base model and its overrides unify into one document.
- [Vendor a dependency closure for an offline build](vendor-a-dependency-closure.md). Lock a dependency closure with aontu sync and commit aontu_meta/vendor/ so a build resolves every import with no network at all.
- [Vendor a module by hand](vendor-by-hand.md). Bootstrap a module dependency with no repository to fetch from by copying its source tree into aontu_meta/vendor/ and letting aontu sync pin what it means.
- [Publish a package](publish-a-package.md). Publish a package with aontu publish, gated on compatibility with the version before it, into a local repository that aontu pkg serve serves and aontu sync reads.
