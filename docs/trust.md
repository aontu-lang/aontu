# The aontu trust contract

*Status: normative. This document states the guarantees an agent
harness (or any host) may rely on when evaluating an aontu document,
and where each guarantee is conditional. It is the written half of the
contract; the tested half lives in the shared spec suite
([test/spec/](../test/spec/)), and anything stated here without a spec
pin says so plainly.*

For a document that agents evaluate unattended, safety guarantees are
not hardening applied afterwards: they are constitutive. The contract
is four clauses: **hermeticity**, **termination**, **determinism**, and
**sandboxing**.

## Clause 1: hermeticity

The output of an evaluation is a pure function of exactly four inputs:

1. the entry source text,
2. the resolved `@"…"` include closure,
3. the host-injected `$name` bindings, and
4. the evaluator: implementation (TypeScript or Go), version, and
   options.

Nothing else. The language has **no clock, no randomness, no
environment access, and no network**: the builtin functions are pure
value transformers, the `+` operator works over concrete scalars, and
external input enters only through includes and `$` bindings. No
construct that observes time or entropy will ever be added (see
[Refusals](#refusals) below); parameterise through `$` bindings
instead.

**Where this is conditional.** Input 2 (the include closure) is only
a well-defined *input* when the resolver is confined, and confinement
is the **trust profile**, an option in **both** implementations:
`trust: { include: 'none' | {mem} | {root} | 'system' }` on
`AontuOptions` in TypeScript, `Aontu.Trust` (`TrustOptions`) in Go.
Under `none`, `{mem}` or `{root}` the closure is explicit and
hermeticity is TOTAL: `none` denies every `@"…"`, `{mem}` resolves
only the declared virtual file set, and `{root}` reads real files
realpath-confined below the root (a symlink inside the root pointing
outside it is an escape and is denied). A module resolves from inside the root alone, never from
the user cache.
The package file whose lists decide what an include reads is confined
the same way: the walk for one looks no further than the root, so a
`pkg.aontu` above the root is as if absent. A `pkg.aontu` inside the
root whose real path is outside it is denied, as such a symlink is.
The walk for the projects a module resolves from stops at the root
too, so a lockfile, an alias's declaration, or a vendored package above
the root is as if absent. A document with no package file between it
and the root is a project of its own, and its imports resolve from the
`aontu_meta/vendor/` beside it. A lockfile, a package file, or a
module's entry inside the root whose real path is outside the root is
denied before anything reads it. A package file is evaluated under the
same profile, so one that includes a file outside the root does not
evaluate, and an import that reads it is refused as `package_invalid`.
A few names are served under every capability but `none`, because they
are BUNDLED with the engine: `@"aontu:system"` and `@"aontu:view"`, the
[system and view vocabularies](reference-language.md#the-bundled-vocabularies),
and every `@"aontu:…"` name: the
[language-supplied models](reference-language.md#the-aontu-models),
`aontu:profile`, `aontu:lang/text`, `aontu:lang/markdown`,
`aontu:gen` and `aontu:num`. An
`aontu:` name resolves from the
engine's own table and nowhere else: the memory, module and
file legs are never asked, so nothing on disk can shadow one, and a
name the engine does not serve is refused naming the set rather than
searched for. None of them touches the filesystem or a package
store, so they widen nothing a hermetic evaluation cares about (a
source that never leaves the process is as reproducible as a builtin
function) and each appears in the manifest under capability `aontu`, so
the closure still says it was read. Under `none` they are denied with
everything else: `none` means no includes at all.

A denied resolution is the located, deterministic parse-stage
`include_denied` error, pinned by `test/spec/include-trust.tsv` in
both runners. The resolved closure itself is observable as the
**include manifest** (sorted, deduplicated `{path, capability}`
entries on the parse result (`val.deps` in TypeScript,
`Aontu.IncludeDeps` in Go)) which is this clause's "file set" as
data.

**The language a file states.** Input 4 includes the version of the
language the evaluator reads. A file states its language version as
`%aontu = { version: "x.y" }`
([the language version](reference-language.md#the-language-version-aontu)),
and the evaluator reads each file of the closure by its own
declaration. An evaluator refuses a file newer than its language with
the located parse-stage `version_newer` error, rather than reading it
as a file of its own version, pinned by `test/spec/version.tsv` in both
runners.

Under the DEFAULT `'system'` capability an include reads anything
the process can, the closure is machine-dependent, and the code's
posture is the operative warning:

> **Treat opening an untrusted source as reading your disk.**

Reading, never running. An include's extension decides what the file is:
twelve extensions are read at all (`.aontu` as aontu source; `.json`,
`.jsonld`, `.jsonc`, `.json5`, `.jsonic`, `.jsc`, `.toml`, `.yaml`,
`.yml` and `.ini` as configuration data, each read by its own parser;
and `.txt` as text, which chooses no parser at all) and everything
else is refused by name, so no include is ever executed in the
evaluating process. `--text-ext` widens only the text set, and
`--bytes-ext` names extensions read as bytes, which chooses no parser
either; a package's `pkg.aontu` names the same two sets for its own
includes. Every extension they name is ASCII letters and digits, and
none of them can reach `.js`. Neither a text include nor a bytes
include is bounded in size: each reads the whole file. A `bytes()` call
is not bounded either: it decodes its text directly, in time linear in
the text's length, so the canonical text of a bytes include reads back.

An include reads only the files its path names, `foo`, `foo.aontu` and
`foo/index.aontu` for `@"foo"`, and the one file named where the path
has an extension
([Source loading](reference-language.md#source-loading-)). No
`node_modules` folder is searched, in either implementation.

`options.fs` still does not confine: it feeds source text for parsing
and error context, while the file and module legs read through their
own channels.

**The JSON-superset guarantee, stated precisely.** Every JSON document
*parses* as aontu. That is the whole claim. It does not say "behaves
identically to a JSON parser": the number tower refuses what JSON
silently corrupts, so `{"x":9007199254740993}` (a literal binary64
cannot carry exactly) is a loud `lossy_integer_literal` error in
aontu where `JSON.parse` would round it. Refusal-over-corruption is a
feature of the contract, not an exception to it.

## Clause 2: termination

Every evaluation halts within deterministic budgets counted in
**engine events, never wall-clock**:

| budget     | counts                                   | current state |
|------------|------------------------------------------|-----------------|
| `passes`   | fixpoint passes over the whole model that change something, so the default of 9 runs at most 30 passes; and the rounds that evaluate a document with links | 9 (`ctx.budget.passes`, `ts/src/ctx.ts`, read as `maxcc` in `ts/src/unify.ts`; `go/unify.go`) |
| `revisits` | same-pair re-unifications within a pass, apart from a repeat the pass answers without work | 999 (`ctx.budget.revisits`, `ts/src/ctx.ts`) |
| `depth`    | structural recursion depth               | 1000 (`ctx.budget.depth`, `ts/src/ctx.ts`; `maxUniteDepth`, `go/unify.go`). Shared, and `test/spec/budget.tsv` pins the boundary from both sides. A parsed document, its includes loaded, that holds a value nested more than this many levels below its root is refused with `max_depth` in both engines before anything recurses into it, framed at the first such value in key order (`pastDepth`). A chain of keys nests as braces do, and a chain of one operator, such as `a & b & c`, is one level. An evaluation that recurses past the budget reports `unify_cycle`. The arm of a choice that does so is dropped, and the document is refused once 100 meets have been refused so. Before parsing, an entry source whose brackets and chained keys nest past twice this budget is refused with `max_depth` too (`findDeepNesting`), because the parser's path tracking grows with the square of the depth; a string or a comment does not count, and nor does a chain of keys in a data file, and an included source is not scanned. |
| `trials`   | admission trials, once for each position, trial schema and value | 100000 (`ctx.budget.trials`, `ts/src/ctx.ts`; `trialBudget`, `go/admit.go`). A repeated trial reads its first verdict and is not counted again. Shared: both engines report `trial_budget` past it, and `test/spec/budget.tsv` pins the boundary from both sides. |
| `range`    | members that `range()` makes, once for each place and count | 100000 (`ctx.budget.range`, `ts/src/ctx.ts`; `budgetRange`, `go/ctx.go`, defaulting to `trialBudget`, `go/admit.go`). A call read again at its place counts once. Shared: both engines report `range_budget` past it, and `test/spec/budget.tsv` pins the boundary from both sides. |
| `alias`    | nodes a document's aliases expand to, counted before evaluation | 1000000 (`ctx.budget.alias`, `ts/src/ctx.ts`, read in `aliasBudget`, `ts/src/alias.ts`; `maxAliasNodes`, `go/alias.go`). Shared: both engines refuse a document whose aliases expand past it with `alias_budget`, before anything evaluates, and `test/spec/budget.tsv` holds a document either side of it. |
| `format`   | steps the format reader takes over one string, for `format()` and for a scalar type's call such as `semver()`, which reads its text the same way | 1000000 (`FORMAT_STEP_MAX`, `ts/src/formatgrammar.ts`; `formatStepMax`, `go/formatgrammar.go`), which no trust option raises. Both engines refuse a string the reader hasn't read to its end within it rather than admit it: `parse_failed` from `format()` and `scalar_text` from the call. `ts/test/formatgrammar.test.ts` and `go/formatgrammar_test.go` hold the boundary. `bytes()` takes no steps of the reader, and nor does `format()` of `base64`, `base64url` or `hex`: each reads its text directly, so the text's own length bounds the work, and both engines read a text of any length. |

(The shared 1000 sits above every real document and below both hosts'
stack limits, so the budget, not the host, decides the verdict.)

**A known limit of the `depth` budget.** Evaluation counts the depth at
which it reaches a value, so a reference can carry a value past the
budget that nothing in the document nests past. `y: {z: $.x}`, written
before an `x` nested 997 levels deep, evaluates the nesting of `x` as
it copies it under `y.z`, one level below where `x` was written, and
both engines answer `unify_cycle` at a path down the copy,
`$.y.z.a.b.b…`, with the message `Circular reference detected during
unification.`: its first frame is in the file that holds the nesting
and its second names no file, `<no-file>:-1:-1`. Written after `x`, the
same reference copies `x` once `x` is evaluated, and the document
generates, `y.z` holding the copy. The `budget-depth-evaluation-*` rows
of `test/spec/budget.tsv` hold the first order in both engines.

Includes have limits of their own, which the `@tabnas/multisource`
plugin counts and no aontu option raises. The plugin refuses an include
that would make a chain of more than 64 files, the entry among them,
with `multisource_depth`, and a parse that would load more than 10,000
sources with `multisource_includes`. It refuses a file that includes
itself, directly or through others, with `multisource_cycle`. Both
engines report all three as parse refusals, so files that each include
the next one twice end in a refusal, not in a parse whose loads double
at every level. `entry-heads-the-include-chain` (`ts/test/trust.test.ts`)
and `TestEntryHeadsTheIncludeChain` (`go/trust_test.go`) check that both
engines refuse a chain of 65 files.

The contract pins *verdicts at default budgets* (every shared spec
row must produce the same verdict in both implementations) not
internal step counts, which remain implementation detail.

**Exhaustion is a semantic error, never silent truncation.** The
different answers ("your model is cyclic", "your model is
incomplete", "the budget ran out") are distinct codes with distinct
classes (the registry: [test/spec/errcodes.tsv](../test/spec/errcodes.tsv);
the taxonomy rows: [test/spec/budget.tsv](../test/spec/budget.tsv)):

| code            | class       | meaning                                | valid agent response |
|-----------------|-------------|----------------------------------------|----------------------|
| `path_cycle`    | `reference` | a **proven** structural cycle: a self/ancestor reference, or a chain of plain references revisiting a node (`a:$.b b:$.a`) | fix the model: no budget helps |
| `no_path`       | `reference` | a reference target that does not exist | supply what is missing |
| `budget_passes` | `budget`    | the pass budget was spent while the final pass was **still making progress**: the evaluator gave up mid-convergence | retry with a larger budget, or restructure |
| `unify_cycle`   | `budget`    | the revisit bound tripped: **suspected** non-convergence | inspect; may be a cycle or a very large model |
| `recursion_unexpanded` | `incomplete` | a required recursive-schema position that no data ever expanded: refused at generation, at the instance | supply the data, or guard the field (`next?:` drops, a `*null` preference generates) |
| `recursion_budget` | `budget` | a recursive schema expanded past the depth budget without meeting concrete data: two definitions feeding each other, or data deeper than the budget | restructure the definitions, or raise `trust.budget.depth` for genuinely deep data |
| `trial_budget` | `budget` | the `nof`, `when` and `contains` atoms of one evaluation asked for more admission trials than the budget allows | restructure the trial schemas, or raise `trust.budget.trials` for a large instance |
| `range_budget` | `budget` | the `range()` calls of one evaluation asked for more members than the budget allows, and the engine refuses the list rather than cut it short | make the counts smaller, or raise `trust.budget.range` |
| `max_depth` | `budget` | a value nested past the `depth` budget in a parsed document, or an entry source whose brackets nest past twice it; the formatter refuses a document nested past its own 1000 levels, a parenthesis counting as one, and the JSON Schema import a schema nested past 256, with the same code | flatten the nesting, or raise `trust.budget.depth` for genuinely deep data; the formatter's and the import's bounds do not move |
| `alias_budget` | `budget` | the document's aliases expand past the `alias` budget, 1000000 nodes unless `trust.budget.alias` sets another, counted before evaluation | raise `trust.budget.alias` where the document is meant and the machine can hold the result |
| `module_depth` | `budget` | verifying a module nests past 16 modules, or a package's dependency closure nests past 16 levels, usually a vendor tree that leads back to itself | rebuild the vendor tree: no option raises the bound |
| `view_rows_exceeded` | `budget` | a view's figure has more rows than its row cap, 60 unless `--max-rows` sets another, and the figure is refused rather than trimmed | narrow the view, or raise `--max-rows` |
| `jsonschema_budget` | `budget` | a JSON Schema import declares its schemas once for each dynamic scope they are read in, and the scopes need more than 1024 further declarations | restructure the schema's dynamic scopes: no option raises the bound |

A *stable* residue (a stuck `1+true`, an unresolved kind) is none of
these: it is ordinary incompleteness, silent at unify time and a
generate-time error (`mapval_no_gen` family, class `incomplete`).
Only genuine cut-off earns `budget_passes`.

**A pass that changes nothing spends no budget.** A value that waits for
the document to settle is read in the passes after one that changed
nothing, and what it reads may set the rest moving again. Once `n` passes
have run on a budget of `n`, the third in a row that changes nothing ends
the evaluation. So a budget of `n` runs at most `4n - 6` passes, 30 for the
default of nine, and at most `3n - 2` where `n` is four or less.

**Pattern matching is bounded by construction, not by a budget.** The
`re()` atom matches with aontu's own engine, the same in both ports: a
[pattern](reference-language.md#re-and-the-pattern-language)
compiles to a program of at most 100,000 instructions, and a match
steps every live thread over each code point of the string once, never
going back. Its cost is at most the string's length times the
program's, for every pattern, so a nested quantifier that takes a
backtracking engine exponential time (`(a+)+$` against twenty-nine
characters takes 45 seconds in JavaScript) costs it the same linear
time as any other. The program's bound is fixed when the pattern is
read, before any string arrives. `rep()` and `split()` are the
exception: they need where a match falls, so each port's host engine
runs them, and their [portable subset](reference-language.md#reps-pattern-sub)
**refuses the shapes that make a backtracking host exponential**: a
quantifier may not be applied to a group containing a quantifier or an
alternation. Residual risk, stated plainly: that rule is syntactic, so
a `rep()` or `split()` pattern with a large but polynomial backtracking
cost is still admitted in the TypeScript port, and pattern matching
remains outside the event-counted budgets above.

Four notes on how the budgets behave, and one caveat:

- A chain of plain references resolves one link per pass from the tail
  in **both** engines, so the pass budget is part of the shared
  language surface: nine links fit, ten exhaust it as `budget_passes`,
  pinned by the shared `budget-chain-*` rows in
  [test/spec/budget.tsv](../test/spec/budget.tsv). A link through a call,
  an operation or a check, or one that stands beside a kind, takes a pass
  as a plain one does. One that waits for the document to settle spends
  nothing on the wait, and the chain spends one pass more at its end: eight
  links through `sum` or `at` fit, and nine exhaust the budget. A link
  through `each` takes two passes, one for the list and one for its
  elements, so four fit and five exhaust it. The limit counts links written
  before the value they read: written after it, one pass reads them all.
- The engines evaluate a document with links again, in rounds, until
  no link's template is new. Each round has the pass budget to itself, and
  the rounds are counted against the same number. A link a template carries
  sends its own template the round after the template lands, so links nested
  in each other's templates take a round each: nine fit, and ten exhaust the budget as
  `budget_passes`, pinned by the shared `budget-nested-links-*` rows.
-  A cycle wearing a function call is the same cycle: `a:$.b
  b:upper($.a)` is `path_cycle` in both ports, which follow function
  arguments when detecting the cycle. The shape is pinned by the shared
  `path-cycle-func-routed`, `-msg` and `path-cycle-func-chain`
  rows: together with `path-cycle-func-no-cycle`, which pins that an
  ordinary function chain is still not a cycle.
- A cycle that needs two results of one `match`, or two arms of one
  choice, is no cycle, and telling them apart has a bound of its own, the
  same in both ports: 1000 searches of the places that lead to each other,
  100 ways to what stands at one place or to one member, 100 sets of arms
  for an `each` to count its elements in, and 100000 steps down the paths
  and names that lead there. A chain of 1000 places that take their
  members from each other uses up the steps. Past any of these, the
  engine answers `path_cycle` for the first cycle it found, as if one
  result closed it, and no option raises the bound. The shared
  `path-cycle-past-*` rows pin the first. Each use of a name is a choice
  of its own for the first half of those steps. Past that, the uses left
  count as one, and evaluation answers for a cycle that needs two arms of
  that one.
- The search for cycles before evaluation takes 100000 such steps too,
  and leaves a cycle further on to evaluation, which the pass budget
  bounds. It follows 32 links to a value that could be absent, and leaves
  what stands past them to evaluation too.
- The search after evaluation takes 100000 steps more to follow the
  paths that lead to a spread a waiting `match` holds, down chains of
  fewer than 1000 of them. A step to a place further down than the last
  costs 100, since a path that leads into its own place leads further
  down each time. Past these, the data has to take the result before the
  spread closes a cycle.
- `unify_cycle` remains *suspicion*, not proof, which is why it is class
  `budget` and not `reference`: the revisit bound cannot distinguish a
  genuine cycle from a model too large to settle within it. A legal
  model with more sibling conjunct terms at one path than the bound
  allows does not trip it, whether or not its members settle within
  the pass: a fixture of 1200 sibling terms, and one of 600 sibling
  statements whose members settle only on a later pass, driven through
  both engines, pin that.

## Clause 3: determinism

Identical inputs (clause 1's four) produce **byte-identical canonical
output and byte-identical generated JSON**, across runs and across the
TypeScript and Go implementations. This is pinned, not promised:

- `canon` spec rows are strict string equality in both runners, and
  canon round-trips kind (a number-kind scalar always renders with a
  fraction or an exponent), so a canon row pins the value the engine
  *holds*, not only the JSON it emits.
- `gens` spec rows compare the serialised generate output **byte for
  byte** (compact, sorted keys, no HTML escaping, JS number
  formatting) using each port's real emitter.
- Error **codes** are stable and cross-implementation per the
  registry ([test/spec/errcodes.tsv](../test/spec/errcodes.tsv), `errc`
  rows); thrown-error message text is in cross-port parity (marker,
  headline, verbatim hints with injected details, and located
  ANSI source frames render identically, byte-guarded by the
  full-message twin tests), while spec rows continue to bind only
  their asserted substrings and codes.
- Expected values are **parity-probed**: obtained from both engines
  before a row is written, never copied from one.
-  Known disagreements live in exactly one place (the parity ledger) and
  its normal state is empty of open entries.

## Clause 4: sandboxing

What an evaluation may read is declared by the **host**, not by the
document: a `.aontu` file cannot request more capability, includes take a
literal string (never a computed expression), and canonical form is
unaffected by any trust setting.

That declaration is the **trust profile** (clause 1), in both
implementations, at every surface:

- **Library**: `trust.include` on the evaluator options (TypeScript)
  / `Aontu.Trust` (Go). The default remains `'system'`.
- **LSP**: confined to the **workspace root** by default, from the
  `initialize` params (workspaceFolders, rootUri, rootPath, in that
  order). The capability governs the **whole** server: hover, hover
  provenance, and go to definition as well as the diagnostics it
  publishes. An explicit
  `initializationOptions.aontu.trust.include` of
  `'system'`, `'none'`, `{root}` or `{mem}` widens or narrows it, and
  an unrecognised value confines to nothing rather than silently
  widening. A session with no workspace root and no explicit option
  stays unconfined, which single-file sessions rely on. A `file://`
  uri's path is everything after the literal `file://`, and the leading
  slash of a **drive-letter** path is uri syntax rather than path, so
  `file:///C:/Users/me/project` is the root `C:/Users/me/project`, not
  `/C:/Users/me/project`. Both ports read it that way. **A non-empty
  authority is not handled**: `file://server/share/x` yields
  `server/share/x`, a relative string, so a UNC root or a VS Code
  `wsl.localhost` remote root confines to nothing usable. Both ports
  behave the same way, and neither has a spelling for the UNC form
  (`\\server\share`).
- **CLI**: `--trust <system|none|root[:dir]>` and
  `--include-root <dir>`, accepted by the bare command **and by every
  verb that reads a document**, and by the REPL, whose `--jsonl`
  session honours the capability for `:load`, `:get`, `:why` and bare
  snippets alike. `help`, `explain` and `init` read no document and
  refuse the flags, as does `lsp`, which takes no arguments at all; the
  MCP server confines with `--root <dir>` instead. `sync`, `add`, `get`
  and `remove` take the flags and then refuse a `root` capability,
  which puts the package cache they write out of reach. A verb takes the flags anywhere in its argument tail; a
  bare `root` means the primary document's own directory, matching the
  bare command's entry root. The default is `'system'` **with a warning**:
  every resolution that escapes the entry file's directory prints a
  one-line stderr warning naming
  the flags. The warning is a deprecation notice: a later major
  version denies those resolutions by default, and `--trust system`
  keeps the unconfined chain.

**An empty root is not a root.** Both CLIs refuse `--include-root ""`
and `--trust root:`, and the MCP server refuses `--root ""`. The
TypeScript library denies every include under `{root: ''}`, which is
how both language servers already read an empty explicit root. None of
those roads resolves the empty string, because resolving it yields the
process directory, a root nothing named. Go's
`TrustOptions.IncludeRoot` has no spelling for the case at all: its
zero value is an absent root, and an absent root is `'system'`.

Denied resolution is a located, deterministic parse-stage error
(`include_denied`) like any other (never a silent skip) and is
raised, not injected as a value, so a bare-member include
(`@"./denied.aontu"` at the top of a file) cannot vanish in the merge.

Budgets are part of the same profile: `trust.budget.passes`,
`trust.budget.depth`, `trust.budget.alias`, `trust.budget.trials` and
`trust.budget.range` (TypeScript) /
`TrustOptions.Budget` (Go), integer counts of engine events defaulting
to the spec constants of clause 2.
The per-pair revisit bound is NOT profile surface: the Go dispatcher
has no revisit counter to configure, and a knob one port cannot honour
would break the parity contract by construction.
A module's own files are read under the whole profile: the root, the
budgets, and [local mode](reference-packages.md#where-a-module-resolves-from).
A budget too small for a module means that its check never reaches the
meaning its pin holds, and its import is `module_integrity`.

**NOTHING IN THE ENGINE WRITES A FILE.** The trust profile governs what
an evaluation may *read*. A generator answers a **component tree** as
an ordinary value, and the one verb that writes, `aontu render`, hands
that tree to jostraca, the generator runtime, which writes it below the
path the command names; no library call and no MCP tool writes. What
the runtime may write, and where, is its own contract rather than this
one: it refuses a `folder` that is absolute or climbs with `..`, so a
tree cannot choose the output root. The engine's refusals still stand
on the tree it answers. A filename is checked at the call, and two
files resolving to one path are refused, so a malformed tree never
reaches anything downstream.

## Evaluation consumes the tree

A parsed `Val` tree is **single-use**: `unify`/`generate` refine it in
place, and reusing a consumed tree (or any node reachable from it) in
a second evaluation is a *correctness* bug that surfaces as
nondeterminism: the exact failure mode this contract exists to
exclude. Parse again (or clone first) for every independent
evaluation. This is a rule of the API contract (see
[the API reference](reference-api.md#evaluation-consumes-the-tree)).

## Refusals

Guarantees are as much about what will never be added:

- **No wall-clock or memory budgets**: a limit that varies with
  machine load makes identical inputs fail differently.
- **No `now()`, `random()`, or `env()`**: each would falsify
  clause 1 by construction.
- **No Turing-completeness, no SMT solvers**: termination stays
  structural plus fuel; every trust question is answered by counting,
  never by solving.
- **No executable hooks in evaluation**: no callbacks or shell-outs;
  the resolver is the language's only effect, which is why confining
  the resolver confines the language.

## Where each piece is pinned

| claim | pin |
|-------|-----|
| cycle/no-path taxonomy codes | [test/spec/budget.tsv](../test/spec/budget.tsv) (`errc` + substring rows, both engines) |
| `budget_passes` code, class and "evaluation budget" substring | shared rows: [test/spec/budget.tsv](../test/spec/budget.tsv) `budget-chain-*` and `budget-nested-links-*` (verdicts, code and message substring, both engines); `ts/test/unify.test.ts` and `go/hints_test.go` keep the per-port err-shape guards |
| code → class registry | [test/spec/errcodes.tsv](../test/spec/errcodes.tsv) + set-equality tests in both runners |
| canon byte-stability | every `canon` row (strict equality, both runners) |
| generated-JSON byte-stability | `gens` rows (both runners) |
| graph and relation-verdict byte-stability | [test/spec/graph.tsv](../test/spec/graph.tsv) (`graph` rows: both runners re-derive the entity index and edge set on a fresh engine and require the same bytes) + [test/spec/relation.tsv](../test/spec/relation.tsv) (`relation` verdict rows, both engines) |
| known open divergences | [test/spec/divergent.tsv](../test/spec/divergent.tsv): each entry carries its tracking issue; read the ledger for the live list, and the repository's divergence record for the few decided permanent, rather than a count copied here |
| resolver posture | this document; enforced by `makeModelResolver` (`ts/src/lang.ts`) and the include capability in `go/source.go` |
| the evaluator refuses a file newer than its language | [test/spec/version.tsv](../test/spec/version.tsv): its `errc` and frame rows, in both engines |
| single-use trees | reference-api.md rule; `Aontu.parse` / Go `Parse` doc comments |
