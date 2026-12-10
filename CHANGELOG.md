# Changelog

All notable changes to this project are documented here. The TypeScript
package (`ts/`, npm `aontu`) and the Go module (`go/`,
`github.com/aontu-lang/aontu/go`) share one version series from 0.70.0;
entries before it carry two numbers, and entries note which implementation
each change affects.

## Unreleased

### The definition holds a scalar type, and `semver`

ST1 and ST3 of the language refinement plan, in the definition.
`spec/Aontu/ScalarTypes.lean` states a scalar type once, its name, its
canonical text and its order, with `semver` its one instance, so each
later type adds an instance. The grammar stays the host's, so every
theorem holds whatever text a type reads. Semver's precedence is
defined in Lean, proved a total preorder that ignores the build, and a
bound's admission is proved monotone in it. The value, the kind, the
call, the bounds, `neq`, `sort`, `least`, `greatest`, `+`, `join` and
generation read the type as both engines do, and a scalar type takes
`custom` as its only output option (decision 138, ruling 128). Rows:
866 across `test/spec/def-call.tsv`, `def-bounds.tsv`, `def-fragment.tsv`,
`def-gen.tsv`, `def-verdict.tsv` and `def-subsume.tsv`, and three forms
in `spec/forms.tsv`, which both engines answer as the definition does.

### A scalar type, and the first one: `semver`

ST1 and ST3 of the language refinement plan, in both ports. A scalar
type is a kind of its own whose values are text read by a grammar, by
the convention `path()` set, and one entry of a registry
(`ts/src/scalartype.ts`, `go/scalartype.go`) gives a type everything
below. `semver` is the first: a version by Semantic Versioning 2.0.0,
read by the new committed grammar `grammar/format/semver.abnf`.
`semver("1.2.3")` makes a value, and canon writes the call back. Text
the grammar refuses is refused at the call, written or computed, with
the new code `scalar_text`, class `parse`, whose message names the first
character not read. The bare word `semver`, and `semver()`, is the kind,
in every file whatever version it states. No string becomes a `semver`
value: `semver & "1.2.3"` is `no_scalar_unify`, a string in data meeting
the kind is refused, and `format("semver")` checks a string by the same
grammar. A value generates as its text, a string in JSON, and a
template's `replace` writes the same text into a YAML or TOML body. Two
values are equal when their text is, so
`semver("1.2.3+a") & semver("1.2.3+b")` is `scalar_value`. The bounds,
`sort`, `least` and `greatest` order by precedence, so `1.10.0` is above
`1.9.0` and a pre-release below its release, and the build metadata
takes no part. The string constraints admit no `semver` value. `+` and
`join` read one as its text. `aontu jsonschema` writes the kind as
`"type": "string"` and records the loss, as it does for `path`. Hover
names a value's kind `semver`. The four published grammars, the editor
grammars, the grammar card and both language servers' function lists
name it, and `semver(s?: string|semver) : semver` joins
`test/spec/signature.tsv`. Rows: `test/spec/semver.tsv`.

### `main` names 0.77.0

Ruling 123 of the language refinement plan, in both ports. `VERSION`
moves to 0.77.0 on `main`, in `ts/src/aontu.ts`, `go/aontu.go` and
`ts/package.json`, with ST1, the first change that gives the language
0.77 a meaning, so a build of `main` reads a file naming 0.77 as its
own, and the release ships as 0.77.x. By ruling 122 the baseline is
0.77, not the 0.76 of the LV1 entry below: a file with no annotation,
or one naming an older version, reads as 0.77, and `version_form`'s hint
and the language reference say so. `make publish V=0.77.0 GOV=0.77.0`
still works with the version already in place: `npm version` runs with
`--allow-same-version`, and the target commits only when the bump
changed a file (`docs/release-and-tag.md`, "When `main` already names
the version").

### A generator's source beneath its own place is a cycle

**Breaking under `--partial`.** #1185, ruling 134. Both engines. A
generator, `pack`, `each`, `filter`, `apply`, or `emit`, merges what it
makes into the place where it stands, so a source beneath that place
reads what the generator makes. The definition reads such a value as
the schema's error. Both engines left it waiting instead:
`a: {t: {k: {}}} & pack($.a.t, {x: 1})` was `incomplete` under `vet`, as
`mapval_no_gen`, and `valid` under `--partial`. Now both refuse it
before evaluation, as `path_cycle`, sited at the source's reference, as
they refuse a source that is the whole place.

| Document | Both engines before | Now, as the definition |
|---|---|---|
| `a: {t: {k: {}}} & pack($.a.t, {x: 1})` | `incomplete`, `valid` under `--partial` | error |
| `a: [[1]] & each($.a.0, 1)` | the same | error |
| `b: $.a.t`, `a: {t: {k: {}}} & pack($.b, {x: 1})` | the same | error |
| `a: {t: {k: {}}} & pack(.a.t, {x: 1})` | the same | error |
| `a: {t: {k: {}}} & pack($.a.t \| {k: {}}, {x: 1})` | the same | error |
| `a: {t: {k: {}}} & pack(match(0, 1, $.a.t, {k: {}}), {x: 1})` | `valid` | the same |
| `a: {t: {k: {}}, out: pack($.a.t, {x: 1})}` | `valid` | the same |
| `s: {k: {}}`, `a: {t: {y: 1}} & pack($.s, $.a.t)` | `valid` | the same |

**A document `vet --partial` passed here is the schema's error now.**
The source may reach beneath the place through names, a relative path,
a meet, a seal, or a default, from under a key or in a list, and before
the place holds anything. A source beside the place, a template that
reads beneath it, and a `match` subject, since `match` makes no members,
are no cycle. A choice in the source is refused where any of its arms
lies beneath the place. A `match` in the source is read by its subject
alone, since which result it takes is evaluation's to say: where the
result it takes lies beneath the place, the definition refuses the
document and both engines still leave it waiting (#1232). A generator
in one arm of a choice is refused with the rest of the document, where
the definition drops that arm alone (#1228).

**A named `emit` table is refused here too.** An `each` in a named
table whose source reads the node beneath the rule's own element,
`%R = {match: any, body: [each(.0.items, 1)]}` beside
`out: emit($.nodes, %R)`, was `valid` in both engines and is the
schema's error now, as the definition reads it. Written inline in the
`emit`, the same table is `valid` in all three, and #1233 asks whether
the named one should be.

Rows gb0 on of `test/spec/def-path.tsv` hold the three to it, 28 cases
in the three modes, proved exact for the definition. Thirty-two new
rows in `test/spec/budget.tsv` hold both ports, among them `filter`, a
`match` subject, and the named `emit` table, which the generated rows
leave out.

### Every argument a call computes with reads a default as its value

#1173, ruling 133. Both ports and the definition. Rulings 113 and 120
have `+`, the folds, `sort`'s members, `join`, and the calls on numbers
and on text read a term whose arms all hold one value as that value.
The other arguments a call computes with or checks against still parted
on a default: a lone default was refused in all three, and where a meet
folds the default away, `p: *2 & (2 | string)`, both engines computed
and the definition refused. Now each reads such an argument as `+`
reads an operand, so a default is its value, and so is any term whose
arms all hold one value.

`x: 3 & min($.p)`, generated:

| `p` | Both engines before | The definition before | Now, all three |
|---|---|---|---|
| `*2`, `*2 \| 2`, `*2 \| *2` | error | error | `3` |
| `*2 & (2 \| string)` | `3` | error | `3` |
| `(2 \| string) & integer` | `3` | `3` | `3` |
| `*2 \| integer` | error | error | error |

**A document that was an error for a default under one of these
arguments generates now.** Every such argument reads so: the end of
`min`, `max`, `above`, `below`, `mulof`, and `neq`, and each member of
`neq`'s list; a size, and the count of `nof`, of `contains`, and of
`range`; the pattern of `re`, the name of `format`, the projector of
`unique`, and the message of `must`; `sort`'s projector and direction,
and `pick`'s projector; each key of `at`; a `pack` key, from the data or
from the key template; the name of `inverse`; and a component's spec,
the props in it, and each text among its children. The schemas stay as
written: the condition of `must`, `when`, `contains`, and `rest`, and
the branches of `nof`. The level of `key` and of `index` is written in
the call, and a default there is still `key_level`.

| `x` | `p` | Both engines before | Now |
|---|---|---|---|
| `sort([2, 1], "", $.p)` | `*"desc"` | `sort_dir` | `[2, 1]` |
| `sort([{n: 2}, {n: 1}], $.p)` | `*"n"` | `invalid-arg` | `[{"n": 1}, {"n": 2}]` |
| `pack([$.p], {v: 1})` | `*"k"` | `pack_key` | `{"k": {"v": 1}}` |
| `file($.p)` | `*"a.txt"` | `invalid-arg` | a `File` node |
| `file("a.txt", [$.p])` | `*"hi"` | `invalid-arg` | a `File` node with one `Line` |
| `at({k: 1}, $.p)` | `*"k"` | `func_arg` | `1` |
| `pick([{a: 1}], $.p)` | `*"a"` | `invalid-arg` | `[1]` |
| `{a: {k: b}, b: {k: a}} & inverse($.p)` | `*"k"` | `inverse_name` | the map |
| `range($.p)` | `*2` | `func_arg` | `[0, 1]` |
| `"ab" & re($.p)` | `*"^a"` | `invalid-arg` | `"ab"` |
| `"a@b.example" & format($.p)` | `*"email"` | `invalid-arg` | `"a@b.example"` |
| `[{n: 1}, {n: 2}] & unique($.p)` | `*"n"` | `invalid-arg` | `[{"n": 1}, {"n": 2}]` |
| `4 & mulof($.p)` | `*2` | `invalid-arg` | `4` |
| `1 & nof($.p, integer, string)` | `*1` | `invalid-arg` | `1` |
| `3 & must(min(1), $.p)` | `*"m"` | `invalid-arg` | `3` |
| `"ab" & len($.p)` | `*2` | `invalid-arg` | `"ab"` |

Of these, the definition writes all but `re`, `format`, `unique`, and
`must`'s message, and it refused each but `range` and `len`, which
parted the other way. It read the count of `range` by value already, so
`range(*2)` was `[0, 1]` there and an error in both engines (#1119). It
checked a length against a default as a term, which admits any integer,
so `"ab" & len($.p)` was valid there over `p: *2` and over
`p: *2 | integer`, and an error in both engines. Now `*2` is a size of
two in all three, and a choice whose arms differ is refused, as a call
on numbers refuses one, where `+` and `join` wait for the choice to be
made.

A component holds the string its spec reads, in all three, so a
default spec fixes the name: `x: file(*"a.txt") & {props: {name: "b.txt"}}`
is an error.

Rows av0 on of `test/spec/def-path.tsv` hold the three to it, 142
cases in the three modes, proved exact for the definition. Twenty-seven
generated rows move from `error` to what the value gives: `bd111` to
`bd113` of `def-path.tsv`, a bound; `l69` to `l71`, `l87` to `l89`, and
`l111` to `l113` of `def-verdict.tsv`, a size; and in `def-call.tsv`,
`pick`'s projector (`x630` to `x632`), `sort`'s direction (`x768` to
`x770` and `x2016` to `x2018`), a component's spec (`x1776` to `x1778`),
and a `pack` key (`x2115` to `x2117`). Thirty-seven new rows in twelve
hand-written files hold each argument in both ports, among them the four
the definition doesn't write, and `sort-projector-pref` and
`sort-dir-preference` of `sort.tsv` and `pick-key-preference` of
`agg.tsv` move from a refusal to the value.

### The JSON Schema export reports a path to a key the data can give

**Breaking under `--strict`.** Ruling 130 (#1171), in both engines. A
path reads the value the data gives at its target, so `vet` of
`t: {x: number}`, `a: $.t` refuses `{"a": {"x": 1}, "t": {"x": 2}}`.
The export wrote `a` as the schema `t` declares, a `$ref` or that schema
in place, with the verdict `ok`, and the schema admits that data. Such a
path is a `reference` loss now, reported at each place that reads it.
The schema itself is unchanged: only the loss report and the verdict
move.

| Document | `--at` | Before | Now |
|---|---|---|---|
| `t: {x: number}`, `a: $.t` | none | `ok` | `lossy`, at `$.a` |
| `t: {x: number}`, `a: [&: $.t]` | none | `ok` | `lossy`, at `$.a.&` |
| `t: hide({x: number})`, `a: $.t` | none | `lossy`, at `$.t` | `lossy`, at `$.a` and `$.t` |
| `T: {n?: $.T, v?: string}`, `t: $.T` | none | `ok` | `lossy`, at `$.T.n` and `$.t` |
| `%T = {t: number, a: .t}`, `x: %T` | none | `ok` | `lossy`, at `$.%T.a` |
| `t: 1`, `a: $.t` | none | `ok` | the same |
| `t: [1]`, `a: $.t.0` | none | `ok` | the same |
| `%T = {x: number}`, `a: %T` | none | `ok` | the same |
| `x: {t: {y: number}, a: $.x.t}` | `x` | `ok` | the same |

**An export with such a path exits 1 under `--strict` now.** A hidden
key and a `type()` key are keys the data can give, as `vet` reads them,
and so is the key a path inside a name reads at each place that uses the
name. A name crosses exactly, since the data can't give one, and so does
a path to a key or an element that holds a constant, which the data can
give no other value. `vet --at` reads every path against what the document declares,
so an export anchored with `--at` reports none of these. To keep an
export exact, write the target as a name or export it with `--at`.

### Two templates at one bag that share no value are the schema's error

#1164, ruling 129. The definition. Both engines meet two templates where
their bags meet, ahead of any member, and refuse two that share no value:
`a: [&: integer] & [&: string]` is `scalar-type` whatever the data. The
definition held each member to the templates' meet and judged nothing
where the bag had no member, so it admitted the empty bag and called a
member the data brought `invalid`. Now it reads the schema as both
engines do.

`a: [&: integer] & [&: string]`, under `vet`:

| Data | Both engines | The definition before | Now |
|---|---|---|---|
| `{}` | error | valid, `incomplete` under `--no-fill` | error |
| `{"a": []}` | error | valid | error |
| `{"a": [1]}` | error | invalid | error |

**A document that was valid here is the schema's error now.** A template
whose own terms conflict, `[&: integer & string]`, is still read only
against a member, as both engines read it: alone, met with one written
alike but for the order of a map's members and a meet's terms, beside a
bare `close()`, and a level down, `a: [&: [&: 1 & 2]] & [&: []]`. Beside
a template written `any`, which both engines meet, the definition reads
it so too (#1218).

### A document refused before it evaluates is one diagnostic, where it is refused

Finding 23, ruling 125. Both ports. Both language servers answer a
document the engine refuses before it evaluates with one diagnostic:
the refusal's code, the one character the refusal stands at, and the
first line of the error text the CLI prints as its message. The
refusals are a syntax error, an include not found or not readable, a
language version the engine can't read (`version_newer`,
`version_form`), an include the trust contract denies, and the other
refusals of the parse. TypeScript sent the coded one with the message
`Cannot resolve value: nil` and a hint, and a second with code `parse`
at the document's start for every refusal but the two the engine makes
before it parses, a merge conflict marker and nesting too deep to read.
Go sent the coded one alone, at the document's start, with the CLI's
whole text, frame and all.

A refusal inside an included file stands at the `@` of the include the
document writes, where TypeScript placed it at the included file's row
and column, which mean nothing in the document. One with no place in
any file, such as an include the trust contract denies, stands at the
document's start.

| Document | TypeScript before | Go before | Now, both |
|---|---|---|---|
| `a: 1`, `b: 6*2` | `parse` at 0:0, `syntax` at 1:4-1:7 | `syntax` at 0:0 | `syntax` at 1:4-1:5 |
| `%aontu = { version: "99.0" }` | `parse` at 0:0, `version_newer` at 0:20-0:23 | `version_newer` at 0:0 | `version_newer` at 0:20-0:21 |
| `a: 1`, `b: @"./nope.aontu"` | `parse` at 0:0, `multisource_not_found` at 0:0 | `multisource_not_found` at 0:0 | `multisource_not_found` at 1:3-1:4 |
| `a: 1`, `b: @"./bad.aontu"`, `bad.aontu` holding `x: 6*2` | `parse` at 0:0, `syntax` at 0:4-0:7 | `syntax` at 0:0 | `syntax` at 1:3-1:4 |

The first row's message is `[aontu/unexpected]: unexpected character(s): *`
in both now. In Go, `Check` and `CheckVars` report a refusal at its
place, with a `Len` of -1, since a refusal spans no value.

Three differences between the ports went with it. Go counted a syntax
error's column in runes, so `a: "é😀", b: 6*2` was framed at 1:14 in
Go and at 1:15 in TypeScript; both count UTF-16 units, as every other
frame does, and frame it at 1:15. A data file its reader refuses was
framed in Go at the document's `@`, as `unexpected character(s): @`,
and in TypeScript at the data file's line and column under the
document's name; both frame the data file now, so `x:@"./broken.toml"`
is framed at `broken.toml:2:1`, its line and its caret, and the
permanent divergence recorded for a malformed config file is closed.
Go's server named every attempt `resolve` or `unify` in the first line
of a diagnostic, so a dangling link was `Cannot resolve value`, where
TypeScript's server and both CLIs say `Cannot relate value`; Go's
server names the attempt as the others do. Rows
`errm-syntax-frame-astral` of `test/spec/error.tsv` and
`load-ext-broken-*` of `test/spec/file.tsv` hold both engines to the
frames, and twin tests in both servers' suites to the diagnostics.

### A held link is framed at the address it holds

Finding 22, ruling 125. Both ports. A link a spread's template declares,
`[&: relate() & path]`, holds the address each member writes, and an
error at it was framed at the template's `relate()` or at the member's
`path()`, by which of the two the engine met first. In a closed
disjunction the two ports met them in a different order, so the same
document was framed at a different place in each. A `relate()` met
with an address now answers where the address is written, so both
ports frame a held link at the `path()` the document writes, whichever
order the arms, the statements and the meets take, as they frame a
link written in place.

`R: type(close({p: true, g: [&: relate() & path]}) | close({p: false, g: [&: relate() & path & neq(path($.a))]}))`
with `a: {}` and `b: {}` is refused `listval_required` at `$.rs.m.g.1`:

| Rest of the document | TypeScript before | Go before | Now, both |
|---|---|---|---|
| `rs: close({&: $.R, m: {p: false, g: [path($.b)]}})` then `rs: m: g: [path($.b), path($.a)]` | 5:23 | 1:77 | 5:23 |
| the list written once, `g: [path($.b), path($.a)]` in the first line | 1:77 | 1:77 | 4:49 |
| the arms in the other order | 1:33 | 1:33 | 5:23 |
| the two `rs` lines in the other order | 4:23 | 1:77 | 4:23 |

`a: {}`, `x: [&: relate() & path]`, `x: [path($.nope)]` is
`rel_unresolved` framed at 3:5, the `path($.nope)`, where both ports
framed it at 2:8, the `relate()`. Rows `frame-held-link*` of
`test/spec/path.tsv` and `rel-*-dangling-framed-at-the-address*` of
`test/spec/rel.tsv` hold both engines to it.

### `+` keeps the grouping of its operands in canon

Finding 24, ruling 124. Both ports. The canon of a `+` that waits wrote
its two operands' canons side by side, so an operand holding `&` or `|`
lost its parentheses, and two documents that mean different things
shared one canon and one hash. A canon could reparse to another value:
beside `a: {}` and `b: {}`, `x: path($.b) + (path($.a) & len(3))` is
`mapval_no_gen`, where its old canon reparses to a `constraint` refusal.
Now an operand whose canon holds `&` or `|` outside its brackets and
strings is written in parentheses, and so is a sum on the right, since
`+` chains left to right and is not associative: `1 + (2 + $.z)` beside
`z: string` canons as `1+(2+$.z)`, where `(1 + 2) + $.z` stays
`1+2+$.z`.

| Document | Canon, both ports before | Now |
|---|---|---|
| `x: "a" + (string & len(3))` | `{"x":"a"+string&len(integer&min(3)&max(3))}` | `{"x":"a"+(string&len(integer&min(3)&max(3)))}` |
| `x: ("a" + string) & len(3)` | `{"x":"a"+string&len(integer&min(3)&max(3))}` | unchanged |
| `x: ("a" \| "b") + "z"` | `{"x":"a"\|"b"+"z"}` | `{"x":("a"\|"b")+"z"}` |

**The canon and the hash of such a document change**, and so does what
reads the canon: `aontu --canon`, `aontu hash`, `model why`, the hover of
both language servers, and the canon pin a lock holds for a package that
writes such a sum, which `aontu pkg refreeze` recomputes. A document
whose canon was not ambiguous keeps its canon and its hash. Rows
`plus-canon-*`, `plus-hash-*`, `plus-hcanon-*`, `plus-sum-*` and
`plus-held-path-*` of `test/spec/plus.tsv`, `why-plus-keeps-grouping` of
`test/spec/why.tsv` and `describe-plus-keeps-grouping` of
`test/spec/cursor.tsv` hold both engines to it, and three rows move with
the canon: `disjunct-operand-unresolved-canon` and
`pref-disjunct-operand-unresolved-canon` of
`test/spec/number-tower.tsv`, and `canon-spell-plus-waits` of
`test/spec/path.tsv`.

### The JSON Schema export writes what a path value holds

Both ports. A path value that holds a string constraint or a trial
exported as its address alone, so `x: path($.a) & len(5)` exported
`{"const": "$.a", "type": "string"}` with the verdict `ok`, though
`$.a` fails the `len(5)` it holds and the document doesn't generate.
The export now writes what the value holds beside the `const`, with the
keywords and the losses it has beside `string`: `len` as `minLength`
and `maxLength`, `re` as `pattern`, `format` as `format` with its loss,
and a bound on a string, which JSON Schema can't say, as a loss, so the
verdict is `lossy` and `--strict` exits 1. A path value that holds a
constraint is no longer a `const` of an `enum` or of a closed map or
list, which would drop what it holds, and a preferred one is the
`default` only where it generates. The rows `js-held-*` of
`test/spec/jsonschema.tsv` hold both engines to it.

| Document | Both ports before | Now |
|---|---|---|
| `x: path($.a) & len(3)` | `const` `"$.a"`, `ok` | the `const` with `minLength` and `maxLength` 3, `ok` |
| `x: path($.a) & len(5)` | `const` `"$.a"`, `ok` | the `const` with `minLength` and `maxLength` 5, `ok` |
| `x: above("$.a") & path($.a) & path($.a.b)` | `const` `"$.a.b"`, `ok` | the `const`, `lossy`, `above` reported |
| `x: (path($.a) & len(5)) \| "b"` | `enum` `["$.a", "b"]` | `anyOf` of each `const`, the first with its `len` |
| `x: *(path($.a) & len(5))` | `default` `"$.a"` | no `default` |

### TypeScript generates a held path value with no context

TypeScript. `gen()` with no context on a path value that holds a
constraint threw a `TypeError`, at the root and in a map:
`new Aontu().unify('path($.a) & len(3)').gen()` failed where it is
`"$.a"`. It now reads what the value holds as Go does with no context:
it generates the address where the constraint admits it, and where it
doesn't, `gen()` refuses `no_gen` at the root and leaves the field out
of a map. No shared row calls `gen()` with no context, so unit tests in
`ts/test/annotation.test.ts` and `go/genrec_test.go` hold both ports to
it.

### A file states the version of the language it is written in

LV1 of the language refinement plan, rulings 37 and 118 to 121, in both
ports. A file states its language version as
`%aontu = { version: "x.y" }`, a major and a minor release. The engine
reads that declaration as the file wrote it, before anything evaluates,
in the entry and in every file it includes, each file by its own
declaration. A file with no annotation, or one naming a version older
than 0.76, reads as 0.76, and nothing about a value changes. Two new
codes of class `parse` refuse what the engine can't read.
`version_newer` refuses a file newer than the engine, at its version
string, with a message naming both versions. `version_form` refuses a
`%aontu` not of the form `{ version: "x.y" }`, and for a full release
such as `"0.77.3"` its message names the minor release to write.
`%aontu` stays an ordinary declaration: a reference reads the map, the
engine ignores other fields, and the declaration stays outside canon
and the hash. `vet`, `fmt`, `model why` and both language servers read
it as evaluation does. `fmt` keeps it, in the layout it gives any
one-field map, and refuses a file the engine refuses. The shared rows
write `__LANG__` and `__LANG_NEXT__` for the engine's language version
and the minor after it.

### Go's `join` reads a path value as `+` does

#756, Go. Closes #756. Go's `join` read a path value in its bag as a
value not yet settled and waited on it, so with `a: {}`,
`x: join([path($.a), "n"], "/")` was refused `mapval_no_gen` at `$.x`,
and `x: join([path($.a)])` too, where TypeScript answered `"$.a/n"` and
`"$.a"`. A path value in the bag is now the text that spells it in both
ports, as `+` reads it beside a string. So is a path value in an
`emit` template's `replace` value, which Go refused `replace_value`,
and a path value beside an exact number under `+`, where Go waited:
`path($.a) + 0d2` is `"$.a2"`, as TypeScript and the definition answer.
The definition's `join` waits on an address in the bag, reading a
member's text only once it is a literal, so it reads both documents as
`incomplete`, where its `+` reads an address as its text. Rows
`join-path-*`, `join-number-beside-text` and `join-boolean-beside-text`
of `test/spec/gen-join.tsv`, `emit-replace-value-path` of
`test/spec/gen-emit.tsv`, and `plus-path-exact` and `plus-exact-path`
of `test/spec/plus.tsv` hold both engines to it.

### A string constraint holds of each address a path value admits

#474, decision 23 of the definition's design note and its two rulings
of 2026-10-24, in both ports. Closes #474. A string constraint (`min`,
`max`, `above` and `below` with a string end, `len`, `re`, `format`,
and `neq` with a path value as its end) or a trial (`must`, `nof`,
`when`) met with a path value holds of each address the value admits,
by that address's spelling, so every order of the meets answers alike.
Both ports hold it on the path value until the value generates, meet
two such residuals where two path values meet by the prefix rule, and
write it in canon before the call: `path & len(3) & path($.a)` is
`len(integer&min(3)&max(3))&path($.a)`. Generation reads the address
the value spells.

| Document | Both ports before | Now |
|---|---|---|
| `d: path($.a.b) & path($.a) & above("$.a")` | `"$.a.b"` | `"$.a.b"` |
| `d: above("$.a") & path($.a) & path($.a.b)` | `constraint` | `"$.a.b"` |
| `d: len(5) & path($.a) & path($.a.b)` | `"$.a.b"` | `"$.a.b"` |
| `d: {x: len(5) & path($.a)} & {x: path($.a.b)}` | `constraint` at `$.d.x` | `{"x": "$.a.b"}` |
| `d: neq(path($.a)) & path($.a.b)` | `"$.a.b"` | `"$.a.b"` |
| `d: path($.a) & path($.a.b) & neq(path($.a))` | `constraint` | `"$.a.b"` |

**A schema refused this way before now reads as `incomplete`.** Where
the constraint or the trial refuses the address the value spells, the
value generates nothing, whether or not a longer address could pass:
`mapval_no_gen` in a map, `listval_no_gen` in a list and `no_gen` at
the root, and a trial's message is never reported. So
`max("$.a") & path($.b)` and `re("^y$") & path($.a)`, an `error` in
both ports, and `path($.a) & must(len(5), "m")`, which both read as
`invalid`, are each `incomplete`, as the definition reads them. A
domain the path is not in still refuses at the meet:
`min(1) & path($.a)` is `constraint`. **A held value has no text until
it generates**, as the definition's meet has none: `+` and `join` wait
on it and an `emit` replacement refuses it `replace_value`, so
`(path($.a) & len(3)) + "/n"`, `"$.a/n"` in both ports before, is
`incomplete`. Subsumption leaves a held value undecided, except under
a prefix that holds nothing and against itself. The rows `spell-*`,
`canon-spell-*`, `vet-spell-*` and the subsumption rows over a held
value in `test/spec/path.tsv`, `join-held-*` in
`test/spec/gen-join.tsv` and `emit-replace-value-held-*` in
`test/spec/gen-emit.tsv`, and the definition's rows ks14 on of
`test/spec/def-gen.tsv` and ks9 on of `test/spec/def-verdict.tsv`,
hold both engines to it.

### A bare `close()` seals its place at every depth

#1182, ruling 128. Both ports and the definition. Ruling 121 has a bare
`close()` seal what a call makes at its place, and there the seal
stopped: a call a level beneath the place was left open. `a: close() &
{m: each([1], {x: 1})}` took a key more and an element more in the list
`m` holds, in all three, where `a: close() & {m: [{x: 1}]}`, the same
value written out, refused both. Now the directive seals its place at
every depth, whatever made the value there, and a call beneath the place
is sealed once its value arrives.

`a: close() & {m: each([1], {x: 1})}`, under `vet`:

| Data | All three before | Now, all three |
|---|---|---|
| `{"a": {"m": [{"x": 1}]}}` | valid | valid |
| `{"a": {"m": [{"x": 1, "y": 2}]}}` | valid | invalid, `closed` |
| `{"a": {"m": [{"x": 1}, {"x": 1}]}}` | valid | invalid, `closed` |

**A document that was valid for a key or an element more beneath one of
these calls is refused now.** The calls are those ruling 121 names:
`each`, `pack`, `apply`, `maybe`, `filter`, `sort`, `pick`, `at`, `emit`
and `match`, and `meta` around one of them. The seal reaches them two
levels beneath the place, at an element, with the directive in a
statement of its own, and in a spread's template, and a literal met with
the call keeps its own keys. A member held open stays open: `open(v)`
around the call, a bare `open()` beside it, and a path to a value
written `open(v)`.

Two kinds of member moved in the engines alone, where the definition
sealed them already: a path beneath the place, which is #1128's first
item, and a `match` there. Each was valid, or `incomplete` without the
fill, and is `closed` now:

| Schema | Data both engines admitted |
|---|---|
| `b: {x: 1}`, `a: close() & {m: $.b}`, and `copy($.b)` | `{"a": {"m": {"x": 1, "y": 2}}}` |
| `b: {x: 1}`, `a: close() & [$.b]` | `{"a": [{"x": 1, "y": 2}]}` |
| `k: string`, `a: close() & {body: match($.k, "p", {p: 1}, {q: 2})}` | `{"k": "p", "a": {"body": {"p": 1, "z": 3}}}` |
| `a: close() & {kind: string, body: match($.a.kind, "p", {p: 1}, {q: 2})}` | `{"a": {"kind": "p", "body": {"p": 1, "z": 3}}}` |

**One document the three agreed on parts them now.** With `b: open({x:
1})`, `a: close() & {m: copy($.b)}`, both engines refuse
`{"a": {"m": {"x": 1, "y": 2}}}` as `closed`, and the definition admits
it, as it admits the path alone. The three parted the same way already
at the place, `a: close() & copy($.b)`, and inside `close(v)`,
`a: close({m: copy($.b)})`: both engines seal a copy of a value held
open, and the definition's seal stops at the `open()` it reads through
the copy's argument. That is #1128's fifth item, which it joins. A
`copy(open(v))` beneath the place stays open in all three.

In both engines, a sealed map or list that meets a member still to be
made gives the member a seal of its own, which waits for the member's
value and seals it as a member written out is sealed. The definition
reads the directive again once the call is made wherever the seal so
far stops at a call beneath the place (`closeWaits` in
`spec/Aontu/Alias.lean`), as it does for a path beneath it.

Rows sk0 on of `def-path.tsv` hold all three to it: 141 rows from 47
cases in the three modes. No other generated row moved. In `vet.tsv`,
75 rows hold both engines to the spellings the definition's rows don't
write: `at`, `sort`, `pick`, `emit`, `meta`, `apply` and `maybe` beneath
the directive, the directive in a statement of its own, a validator
beside the call, two levels beneath, and a bare `open()` beside the
call. Each is the definition's answer too, but for `at`, which its
reader doesn't take. Still open: #1128's fourth and fifth items, a call
whose value is a choice and a `copy` of a value held open.

### The definition reads a choice in a `match` result as a member's

#1143, ruling 125. The definition. At a member, `x: {a: .d | "z"}`,
an arm whose relative path names nothing drops out, and the member is
`"z"`, in both ports and the definition. Both ports read a choice in a
`match` result the same way, in the result taken and in one not taken.
The definition held every path in a result to naming something, as
ruling 107 holds a path in a result not taken, so such a document was
an `error` in the definition alone. Now the definition reads a
result's choices as a member's: an arm whose path names nothing drops
out, and the others stand.

| Document | Both ports | The definition before | Now |
|---|---|---|---|
| `x: match(1, 1, {a: .d \| "z"}, 3)` | valid | error | valid |
| `x: match(1, 2, {a: .d \| "z"}, {a: 1})` | valid | error | valid |
| `x: match(1, 2, {a: 1}, {a: .d \| "z"})` | valid | error | valid |
| `x: match(1, 2, .d \| "z", 3)` | valid | error | valid |
| `x: match(1, 2, {a: *.d \| string}, {a: 1})` | valid | error | valid |
| `x: match(1, 2, {a: $.x.d \| "z", d: 2}, {a: 1})` | valid | error | valid |
| `x: match(1, 1, {a: .d \| "z"}, 3)` over `{"x": {"a": "q"}}` | invalid | error | invalid |
| `x: match(1, 1, {a: .d \| .e}, 3)` | error | error | error |
| `x: match(1, 2, {a: *.d}, {a: 1})` | error | error | error |

The last two stay. A choice none of whose arms names anything leaves
no value: at a member and in the result taken that is the schema's
`error`, and a result not taken needs none, so
`x: match(1, 2, {a: .d | .e}, {a: 1})` is valid in all three. A lone
preference's path still has to name something, in a result as at a
member. An arm in a
result not taken reads the tree where the selection stands, as a path
there does (ruling 107): in the sixth row, `x.d` names nothing, since
the result taken holds no `d`, so only `"z"` stands.

**Neither port moves, and no verdict a user sees changes.** The
definition now lists the choices in each result of a selection, and in
its default, with the member's (`Val.orNodes` in
`spec/Aontu/Paths.lean`). It reads each arm with the choice replaced
by it and the selection kept (`Val.chooseAt`), so the selection takes
the result it takes. A lone preference in a result isn't listed, so
its path is read as any other there.

Rows uz0 on of `def-path.tsv` hold both ports and the definition to
it: 120 rows from 40 cases in the three modes, each the answer both
ports give, 81 of which the definition answered otherwise. No other
generated row moved. Still open: a preference that reads what a
`match` places, in the result taken or from a member beside it, which
both ports judge `invalid` with `ref`, or `incomplete`, where the
definition reads it as at a member (#1213); and a lone preference over
a path to another, `x: {a: *.b, b: *"q"}`, `incomplete` in the
definition and valid in both ports, older than this change (#1212).
#1143's second half, a `filter` inside a lone default, is no part of
this ruling.

### A path into a `match` the data decides names what its place supplies

#1142, ruling 124. Both ports and the definition. Where the schema
leaves a `match`'s scrutinee to the data, as `k: integer` does, a path
into the match's place names what the terms beside the `match` and its
results supply there. A path that nothing there supplies, whatever the
data is, is now the schema's error in both ports, as it is where the
schema settles the `match` (ruling 107). Both ports waited for the data
and then judged the result it took. A path read as data, a `match`'s
scrutinee or pattern, or the source of a generator or an aggregate, is
held to the same, since a member only the data gives is no member such a
path can name, here or anywhere.

| Document | Data | Both ports before | Now |
|---|---|---|---|
| `k: integer`, `x: match($.k, 2, {a: 5}, {a: 1})`, `y: $.x.zz` | none | incomplete | error |
| the same | `{"k": 1}` | invalid | error |
| `k: integer`, `x: match($.k, 2, {a: $.zz}, {a: 1})` | `{"k": 2}` | invalid | error |
| `k: integer`, `x: match($.k, 2, {a: 5}, {a: 1})`, `y: $.x`, `z: $.y.zz` | none | incomplete | error |
| `k: integer`, `x: match($.k, 2, {a: 1}, {b: 1})`, `y: match($.x.s, 1, 5, 6)` | `{"k": 2, "x": {"s": 1}}` | valid | error |
| `k: integer`, `x: match($.k, 2, {a: 1}, {b: 1})`, `y: each($.x.items, {v: 1})` | none | incomplete | error |
| `k: integer`, `x: match($.k, 2, {d: 1} \| {e: 2}, {a: 1})`, `y: $.x.d` | none | incomplete | error |
| `k: integer`, `x: match($.k, 2, {a: maybe(.d)}, {a: 1})` | `{"k": 2}` | invalid | valid |
| `k: integer`, `x: match($.k, 2, {&: {v: 1}, a: {}}, {b: 1})`, `y: $.x.a.zz` | none | incomplete | incomplete |
| `k: integer`, `x: match($.k, 2, {a: 5}, {a: 1}) & {d: 1}`, `y: $.x.d` | `{"k": 1}` | valid | valid |

A path doesn't read into a choice or a preference, there or anywhere:
`x: {d: 1} | {e: 2}` with `y: $.x.d` is the schema's error in all
three, and so is the same path into such a result now. A `maybe()`
around a path that still waits now keeps it until the `match` takes a
result, and then forgives it, where both ports read it too early. Where
a spread's template stands at the place, a member under it supplies the
rest of the path whatever it is, so such a path still waits, the
conservative reading. A `match` whose scrutinee or a pattern reads its
own place leaves the paths inside it, and in its results, to the data,
as before; a path from elsewhere into its place is held like any other,
so `y: $.order.zz` beside
`order: match($.order.status, "shipped", {trackingNo: string}, {})` is
the schema's error in all three.

**Both ports and the definition move.** The definition read every path
into such a place as naming nothing, so the document was its `error`
whatever the data is, the last row among them. Now a path that names
nothing so, into a place that holds a selection the schema leaves to
the data, names what the place supplies (`Decls.waitAt` in
`spec/Aontu/Paths.lean`): the selection, with each result read at the
rest of the path and the terms beside it met into each result, so the
path's term is the result's once the selection is made. Both ports hold
such a path, and each strict path inside such a `match`, to what the
place supplies once the tree settles (`heldToMatch` in
`ts/src/val/MatchFuncVal.ts` and `go/generate.go`). Rows uu0 on of
`test/spec/def-path.tsv`, 188 cases in the three modes from
`spec/Oracle/UntakenPaths.lean`, hold all three to it.

### The coverage gate's gaps close in both engines, again

ADR-103 holds both engines at 100% coverage, and the daily run's gate
has failed each night since 2026-12-05: Go was short by seven blocks and
TypeScript by nine items. One behaviour changes, in TypeScript only: an
empty entry path.

- **Shared rows** reach what no row did, each answered alike by both
  engines:

  | Row | What it reads |
  |---|---|
  | `place.tsv` `place-unused-seal-plus-refuses`, `-meet-refuses`, `-choice-refuses` | an unused declaration whose seal holds a hole under `+`, a meet or a choice still refuses a key the seal doesn't name |
  | `vet.tsv` `vet-template-bare-open-beside-two-terms`, `-meets-them` | a template that meets a bare `open()` with two more terms, read against data that holds and that breaks it |
  | `root-paths.tsv` `rn-root-list-conjunct`, `-frame` | a root-list element that meets a file with names with another value is refused, framed at the include |

- **An empty entry path names no file** (TypeScript). With `path: ''`,
  a module was read from the working directory whatever the base, and a
  relative include failed with a raw `ENOENT`. An empty path now reads
  as no path, as an empty `File` does in Go.
  `an-entry-with-an-empty-path-reads-from-the-base` in
  `ts/test/mod.test.ts` holds it.
- **Code that cannot run is gone.** A rename's check that a name reads
  back no longer tries the root apart: since ruling 74 the root reads a
  quoted segment as any depth does, so the depth check answers for both
  (`readsBack`, both ports). In `ts/src/lang.ts`, a list element's rule
  always carries a path, so the fallback for a missing one is removed.
- **A Go unit test** resolves an `outer` call through `resolve`, which
  reaches the function dispatch's `outer` case.
- `ts/src/val/IndexFuncVal.ts` carries the directive on its trailing
  `export` block that every other file in `ts/src` carries.

### multisource moves to 0.7.0, and the Go entry heads the include chain

Both ports. `@tabnas/multisource` moves to 0.7.0, in `ts/package.json` and
as `github.com/tabnas/multisource/go` v0.7.0 in `go/go.mod`. Its own
requirements are the ones 0.6.4 had, so no other dependency moves.
multisource 0.7.0 limits includes: an include that would make a chain of
more than 64 files, the entry among them, is refused `multisource_depth`,
and a parse that would load more than 10,000 sources is refused
`multisource_includes`. The include bomb of tabnas/multisource#86, each
file including the next twice, is now refused in seconds in both ports.
Both codes reach the reader as a parse refusal under the syntax
explanation, as `multisource_cycle` already does, and the termination
clause of `docs/trust.md` lists both limits. The release's other
changes, an opt-in include root and no `.js` processor by default, change
nothing here: aontu confines includes itself and already refuses `.js`.

The Go port now hands multisource the entry file as the head of the
include chain, as TypeScript does. A cycle back to the entry named the
file that closed it in Go, where TypeScript names the entry, and under
0.7.0's limit Go would have allowed one level more than TypeScript. The
include base, site urls and alias scopes are unchanged. `entry-heads-the-include-chain` in
`ts/test/trust.test.ts` and `TestEntryHeadsTheIncludeChain` in
`go/trust_test.go` hold both ports to it.

### `model why` writes a captured address once

Ruling 117 of the plan, in both ports; the handover's finding 21. The
conjunct of a `path()` call that captures a written address printed the
capture twice in `model why`: with `a: 1` and `q: path($.a)`, the
conjunct at `$.q` read `path(path($.a))` where its value is
`path($.a)`, and a file included at `w` read `path(path($.w.a))`. The
call's canon is now the address it captured, `path($.a)` and
`path($.w.a)`, in both engines; the value, canon mode and the hash were
already right and are unchanged. Rows `why-filed-capture` and
`why-entry-capture` of `test/spec/why.tsv` hold both engines to it.

### A template file's declaration nothing uses is read at each member

Ruling 116 of the language refinement plan, in both ports. A
declaration's body that nothing uses, in a file used only as a spread's
template or a generator's template, is read at each member, as a used
body already was. With `u.aontu` holding `%U = $.zz` and `k: 1`, the
document `t: {&: @"./u.aontu"}`, `t: {m: {k: 1}}` was
`{"t": {"m": {"k": 1}}}` in both engines, and is refused `no_path` at
`$.t.m.%U` in both now, framed at the `$.zz` in the file.
**A document accepted this way before is now refused** where a member
lacks the key the body reads. A member that holds it gains no field,
a template with no members raises nothing, and `each(d, _ & @"./u.aontu")`
reads the body at each element. The entry document and a file under a
key read such a body once, as before. Rows `rn-body-unused*` of
`test/spec/root-paths.tsv` hold both engines to it.

### The definition leaves a template unread in a `match` result not taken

#1147, ruling 123. The definition. A generator in a `match` result
that isn't taken makes no member, so both ports read none of the
relative paths its template writes. The definition read every result
of a selection at the members the tree holds where the selection
stands. A template in the result not taken was so read at each member
the result taken holds, and a path in it had to name something from
that member. Now the definition finds the result each selection takes
and reads every other result as one that makes no member.

| Document | Both ports | The definition before | Now |
|---|---|---|---|
| `x: match(1, 2, each([1], {v: .b}), [{}])` | valid | error | valid |
| `x: match(1, 2, {l: each([1], {v: .w})}, {l: [{}]})` | valid | error | valid |
| `x: match(1, 2, pack(["k"], .b), {k: 1})` | valid | error | valid |
| `x: match(1, 1, [{}], each([1], {v: .b}))` | valid | error | valid |
| `x: match(1, 2, each([1], .b) + 1, 1)` | valid | error | valid |
| `x: match(1, 2, {&: {v: .b}}, {q: {}})` | valid | error | valid |
| `x: match(1, 1, each([1], {v: .b}), 3)` | error | error | error |
| `x: match(1, 2, each([1], {v: $.zz}), [{}])` | error | error | error |
| `x: each([1], {m: match(1, 2, {a: .d}, {a: 1})})` | error | error | error |

The last three stay. The result taken is read as before, so its
template's path has to name something at each instance. An absolute
path in a generator's template has to name something whether or not
the result is taken, and so does a relative path outside a generator's
template, which an enclosing instance reads (ruling 107). A spread
whose template is a map or a list is left unread whole there, as it is
anywhere no member takes it, and one that is a bare path still has to
name something, as it does outside a selection.

The result taken can be one the data settles. Beside `k: integer`,
`x: match($.k, 1, each([1], {v: .b}), [{}])` was `invalid` over
`{"k": 2}` and is valid now, and stays `invalid` over `{"k": 1}`,
where the template is the result taken. And a `match` in an arm of a
choice no longer drops its arm for a template it doesn't take:
`x: match(1, 2, each([1], {v: .b}), [{}]) | 3` was valid, as `3`, and
is `incomplete` now, as both ports have it, with two arms left.

**Neither port moves, and no verdict a user sees changes.** The
definition finds the result taken by reading the selection with each
result replaced by its place among the arms (`Decls.taken` in
`spec/Aontu/Paths.lean`), under declarations that only a document with
a selection and a template asks for (`Decls.takers`). Each other
result is read as `Val.untaken` leaves it: a relative path in the
template of an `each` or a `pack` as `any`, a spread whose template
reads its member's place as admitting any value, and every other path
as written. `Decls.armsRead` then reads at the tree's members only the
result taken. A selection that takes no result yet, its scrutinee
waiting on the data, reads every result as before.

Rows us0 and ut0 on of `def-path.tsv` hold both ports and the
definition to it: 387 rows from 129 cases in the three modes, each the
answer both ports give, 196 of which the definition answered
otherwise. No other generated row moved. Still open, each older than
this change and with its issue: a selection that itself stands in a
template, a spread's or a generator's, where the definition reads no
relative path of a generator in its results, so the ruling's cases
there wait (#1194); a spread that is a bare path or a name in a
`match` result, which neither port holds to naming something (#1195);
a `match` over a relative path in a name's body used at a top-level
member, which Go never makes and TypeScript does (#1196); a hidden
member that holds a call waiting on a kind, `incomplete` in both ports
and `valid` in the definition (#1197); and an `emit` over a relative
path in a result not taken, with a generator under an operation
(#1198).

### A `$` path in a template file's declaration is read at each member

Ruling 107 of the language refinement plan, in both ports. A `$` path in a declaration's body, in a
file used as a spread's template, is read at each member, the member
being the file's root, as a `$` path in the file's own text already
was. With `body.aontu` holding `%B = $.k` and `v: %B`, the document
`t: {&: @"./body.aontu"}`, `t: {m: {k: 1}, n: {k: 2}}` was refused
`no_path` at the declaration in both engines, and is
`{"t": {"m": {"k": 1, "v": 1}, "n": {"k": 2, "v": 2}}}` in both now.
**A document refused this way before now evaluates.** The declaration
itself, which stands at no member, is no longer refused; a member that
lacks `k` is `no_path` at its own `v`, framed at the `$.k` in the file.
A body that reads another such name, a nested template and one file
both under a key and as a template read the same way. That a body
stands at no member is read from its place, a name a landing hoisted,
not from a `%` prefix or an `&` segment, so a quoted `"%t"` key and a
literal `"&"` key stay keys: a file read at either, or as a template
under either, resolves where it lands. Rows `rn-body-template` to
`rn-body-template-refs`, `rn-body-literal-amp*` and
`rn-body-quoted-key*` of `test/spec/root-paths.tsv` hold both engines
to it.

### The web playground carries the current engine

Ruling 113 of the plan. `web/aontu-bundle.js` and `web/playground.html` are rebuilt
from the current TypeScript build, so the playground's hints, the
`alias_not_toplevel` hint among them, are the engine's. The smoke run
gives its sandbox `structuredClone`, as a browser does, since the
engine now calls it.

### `model why` rows can name a fixture

Ruling 113 of the plan, both test runners. A `why` row's golden could not name an
included fixture, since a conjunct's `file` is the machine's absolute
path. Both runners now write the fixtures directory as `__FIXTURES__`
in the report before comparing, as `vet` rows already did, so a golden
reads `__FIXTURES__/rootnames/one.aontu`. Rows `why-filed-*` of
`test/spec/why.tsv` read a `$` path in a file under a key, a captured
address, a spread's template member and a file's own name through
`model why`, each answer agreed by both engines.

### An included file's frame shows the file's lines through the API

Ruling 113 of the plan, TypeScript. An error at a site an included file owns was
framed at the right file, row and column, but when the caller gave no
file reader, as `new Aontu().generate(src)` gives none, the lines under
the frame were the entry document's. The CLI gives a reader, so it was
unaffected; Go was right. The frame now shows the lines the parse read,
for a conflict, a `no_path`, a `func_arg` in a call, a `path_address`
capture, a file two includes deep, a template member, a spliced file and
a declaration's body. Rows from `ff-conflict` on of
`test/spec/root-paths.tsv` hold both engines to it.

### A list element parses alike in both ports: a destructure, an include, a spread's include

Ruling 113 of the language refinement plan, in both ports. Closes #518. Two list-element forms parsed
in one port only. A pair in list position whose value is an include,
`a: [x: @"./f.aontu"]`, and so a destructure written as a list element,
`a: [{ %uint8 } = @"./types.aontu"]`, were `unexpected` in Go. A list
spread whose template is an include, `s: [&: @"./f.aontu"]`, was
`unexpected` in TypeScript. Both ports now parse all three. The pair
takes the file as its value, and each element of the spread reads the
file as a template member, its names with it. A destructure as a list
element stands below the root: TypeScript read its head as a plain key,
`{ %uint8 }`, and both ports now refuse it `alias_not_toplevel` at
`$.a.0.%uint8`, under the first name it takes, framed at the head; the
wildcard head, `a: [{ % } = @"./types.aontu"]`, which takes every name,
at `$.a.0.%`, under its own spelling, where TypeScript threw and Go
answered `internal`. Rows `alias-import-list-element*` and
`alias-import-root-list-element*` of
`test/spec/alias.tsv` and `spread-list-include*` and
`spread-list-pair-include*` of `test/spec/spread-list.tsv` hold both
engines to it.

### A root list that includes a file with names is refused at its element

Ruling 106 of the language refinement plan, in both ports, settled with #518. A root list has no root
for an included file's names to land at. `[@"./one.aontu"]`, with `one.aontu` holding
`%A = 1` and `v: %A`, was `alias_not_toplevel` in both engines, framed
in the file by TypeScript and at the entry document's first character
by Go. A file that takes a name by a destructure head,
`[@"./c.aontu"]`, was `no_path` in TypeScript and `alias_not_toplevel`
in Go. Both engines now refuse both `alias_not_toplevel` at
`$.0.%A`, framed at the list element that includes the file, and a
file under a map in the list, `[1, {a: @"./one.aontu"}]`, at `$.1.a.%A`
framed at that map. A file with no names in a root list, and any file in
a list under a key, evaluates as before. Go now orders a map's own
names before those a splice brings in, as TypeScript does, so a refusal
that names the first of them names the same one in both. Rows
`rn-root-list*` of `test/spec/root-paths.tsv` hold both engines to it.
### `view` reads a node's field through a choice

#1134, ruling 122. Both ports. `aontu view` draws an edge whose end is
a node inside a disjunction, and it read no field of such a node.
`--label`, `--group-by` and the other options that name a field looked
the field up through maps and lists alone, so the figure fell back to
the node's key and reported the loss `unresolved_field`. A field reads
what generation writes now. Through a default it reads the default's
value, whether the default is the node, stands above it or is the
field itself. Where no arm is preferred it reads the value every arm
holds, and it stays `unresolved_field` where the arms differ or one
lacks the field.

`aontu view graph --label title`, with `b: {title: "DB"}`:

| Document | Both engines before | Now |
|---|---|---|
| `a: {x: *{title: "Worker", d: relate() & path($.b)} \| 1}` | label `x`, loss `unresolved_field` | label `Worker`, no loss |
| `a: {x: {title: *"Worker" \| string, d: relate() & path($.b)}}` | label `x`, loss `unresolved_field` | label `Worker`, no loss |
| `a: {x: {title: "Worker", d: relate() & path($.b), k?: integer} \| {title: "Worker", d: relate() & path($.b), k?: string}}` | label `x`, loss `unresolved_field` | label `Worker`, no loss |
| the same with `title: "Other"` in the second arm | label `x`, loss `unresolved_field` | the same |

**A figure that reported `unresolved_field` for such a field draws the
field now.** Its verdict moves from `lossy` to `rendered`, `--strict`
no longer exits `1` on it, and a committed figure that `--check` gates
differs until someone writes it again.

It holds for every option that names a field of a node, in every kind
of figure: `--label`, `--group-by`, `--count-by`, `--split-by`,
`--columns` and `--size`. A sequence and a set panel read generated
values already. Two values are alike when their canons are, so the
integer `1` and the number `1.0` differ, as generation has them
differ. `--columns` reads the map of columns so and types each column
by the constraint its value writes, as before. An option that names a
path, `--at` among them, names no field and still walks maps and lists
alone, which #1191 asks about.

A lone default, `title: *"Worker"`, reads as its value for every
option. `--columns` and `--size` read it so already, and a label, a
group and a part didn't. `--size` over a node that is a lone default
map, `a: *{n: 3, t: "q"}`, weighed the node's members one by one and
reported each as unresolved. It weighs the node by its field now.

One reading serves every option (`readings` and `fieldAt` in
`ts/src/view.ts`, `viewReadings` and `viewFieldAt` in `go/view.go`),
over the arms the graph walk picks. The definition doesn't state
`view`, so it doesn't move.

Fifty-three rows of `test/spec/view.tsv` are new, from
`graph-label-in-a-default` on: 24 for the reading itself on a graph's
labels, and 29 for the other options and kinds of figure. No row
changes. Filed on the way and left open: #1191.

### A bare `close()` seals what a call makes at its place

#1128, ruling 121. Both ports and the definition. Ruling 98 has a bare
`close()` seal the value its place ends up with, whichever call made
it. That held for a value written beside the directive and for a path's
copy, and not for what a generator makes: `a: close() & each([1], {x:
1})` took a key more and an element more in all three, where
`close(each([1], {x: 1}))`, the generator as the argument, refused
both. Now the directive waits for what the call makes and seals it with
the other terms at the place.

`a: close() & each([1], {x: 1})`, under `vet`:

| Data | All three before | Now, all three |
|---|---|---|
| `{"a": [{"x": 1}]}` | valid | valid |
| `{"a": [{"x": 1, "y": 2}]}` | valid | invalid, `closed` |
| `{"a": [{"x": 1}, {"x": 1}]}` | valid | invalid, `closed` |

**A document that was valid for a key or an element more beside one of
these calls is refused now.** The calls are `each`, `pack`, `apply`,
`maybe`, `filter`, `sort`, `pick`, `at`, `emit` and `match`, and
`meta` around one of them. The directive seals on either side of the
call, in a statement of its own, over a source the data gives, and
through a path that copies the place. As a spread's template both
engines sealed the made value already, and the definition does now. A
validator beside the call changes nothing: `a: close() & each([1], {x:
1}) & len(max(3))` is sealed too. A bare `open()` at the place, and
`open(v)` around the call or its template, lift the seal from the
members and leave the length, as they do for a value written there.

Four places moved in the engines alone, where the definition already
had the answer. Each was valid, or `incomplete` without the fill, and
is `closed` now:

| Schema | Data both engines admitted |
|---|---|
| `k: 1`, `a: close() & match($.k, 1, {x: 1}, {y: 2})` | `{"a": {"x": 1, "z": 3}}` |
| `b: {x: 1}`, `a: close() & pref($.b)`, and `super($.b)` | `{"a": {"x": 1, "y": 2}}` |
| `b: hide([{x: 1}])`, `a: close() & $.b & len(max(3))`, and `& list` | `{"a": [{"x": 1, "y": 2}]}` |
| `a: close() & {kind: string} & match($.a.kind, "p", {p: 1}, {q: 2})` | `{"a": {"kind": "p", "p": 1, "z": 3}}` |

Five faults came out with it. **A literal beside a generator at a
sealed place was refused its own value**: `a: close() & each([1], {x:
1}) & [{z: 3}]` answered `closed` for `{"a": [{"x": 1, "z": 3}]}` in
both engines, and the definition called the document an error. All
three admit it now and refuse a key more, and `pack` beside a map
reads the same. **A `match` that reads its own place was sealed before
it chose** when the directive came last or two selections shared the
place: `a: match($.a.kind, "p", {p: 1}, {q: 2}) & {kind: string} &
close()` refused `{"a": {"kind": "p", "p": 1}}` in both engines, and
admits it now.

**A `match` over a default the data overrides took the default's
arm**, with the directive or without it. Over `a: {kind: *"p" |
string} & match($.a.kind, "p", {p: 1}, {q: 2})`, the data `{"a":
{"kind": "q", "q": 3}}` was valid in both engines and is invalid now,
since the second arm writes `q: 2`, and `{"a": {"kind": "q", "q": 2}}`
was `incomplete` without the fill and is valid. **A `match` over a map
the data gives in part read the data's part alone**: over `a: {kind:
{t: string, u: 1}} & match($.a.kind, {t: "p", u: 1}, {p: 1}, {q: 2})`,
the data `{"a": {"kind": {"t": "p"}, "p": 2}}` was valid in both
engines and is invalid now, since the first arm writes `p: 1`. And
`a: close() & each([1], {x: 1}) & contains({x: 1}, 1)` refused an
element more as `constraint`, where the seal refuses it first now, as
`closed`.

Rows sb0 and se0 on of `def-path.tsv` hold all three to it, 354 rows
from 118 cases, and 99 rows of `vet.tsv` hold both engines to the
spellings the definition's rows don't write: the directive in a
statement of its own, and beside `at`, `sort`, `pick`, `emit` and
`meta`. Still open, each with its issue: a generator beneath a sealed
place, `a: close() & {m: each([1], {x: 1})}`, which all three leave
open and the maintainer has since ruled sealed (#1182); a `match`
reading its own place inside `close(v)`, beside a validator, or
through a path's copy, where the definition and the engines part
(#1183); a default that is a generator call, which neither engine
resolves (#1184); a `pack` reading its own place (#1185); and
#1128's other items, a member that arrives by a path beneath the
sealed place, a call whose value is a choice, and `copy(open(v))`.

### A call on text reads arms that all hold one value as that value

#1118, ruling 120. Both ports and the definition. Ruling 113 has `+`,
the calls on numbers, the folds, `sort` and `join` read a term whose
arms all hold one value as that value. The calls on text still refused
a default: `x: upper($.p)` over `p: *"a"` was an error in all three,
and where a meet folds the default away, `p: *"a" & ("a" | integer)`,
both engines computed `"A"` and the definition refused. Now each reads
an argument as `+` reads an operand, so a default is its value, and so
is any term whose arms all hold one value.

`x: upper($.p)`, generated:

| `p` | Both engines before | The definition before | Now, all three |
|---|---|---|---|
| `*"a"`, `pref("a")`, `*"a" \| "a"`, `*"a" \| **"a"` | error | error | `"A"` |
| `*"a" & *"a"`, `*"a" & **"a"`, `*"a" & string` | error | error | `"A"` |
| `*"a" & ("a" \| integer)`, `(*"a" \| integer) & *"a"` | `"A"` | error | `"A"` |
| `*"a" \| string`, `*"a" \| "zz"`, `"a" \| "zz"`, `*"a" & **"zz"` | error | error | error |

**A document that was an error for a default under one of these calls
generates now.** Every argument reads so: the text and both ends of the
range of `upper` and `lower`; the text and the variant of `esc` and
`usc`; the text and the name of `encode` and `decode`; the text, the
pattern and the replacement of `rep`; the text and the separator of
`split`, a `re()` pattern among them; the source and both sets of
`translate`; the name, the style, the acronym list and each member of
it for `nom`; the source of `abnf`; and the grammar and the text of
`parse`. `parse(g)` alone, the constraint, reads its grammar the same
way: over `p: *"a = \"b\""`, `x: parse($.p) & "b"` waited in both
engines, was an error in the definition, and is `"b"`.

A choice whose arms differ is refused as it was, the fourth row, as a
call on numbers refuses one, where `+` and `join` wait for the choice
to be made. A default of the wrong kind is refused by the call, since
the signature has nothing to check in a default: `upper(*true)` is
`invalid-arg`, where `upper(true)` is `func_arg`. The kind decides
there, not the digits: `upper("foo", *1.0)` is refused as
`upper("foo", 1.0)` is, where `*1` and `*0d1` are an index.

Three faults came out with it. **`join(["a", "b"], *1)` was `"a1b"` in
both engines and is `invalid-arg` now**, as the definition had it: a
separator read by value is a string or nothing. The engines parted on
a default of a container there: `join(["a", "b"], *["-"])` was
`"a[object Object]b"` in TypeScript and `"ab"` in Go, and over
`*{x: 1}` TypeScript answered `internal` where Go wrote `"ab"`. Both
are `invalid-arg` in both now. And Go's copy of a path
kept the `constraint` type inside a default, where TypeScript lifts it
out: `t: *min(1) & constraint`, `v: $.t & 5` was an `empty` error in
Go, where TypeScript's `canon` writes `v` as `*5`, and under
`t: *(constraint & min(1))` Go's `canon` wrote `v` as `5`. Go writes
`*5` for both now (`unwrapConstraintKind` in `go/containerkind.go`).
And **TypeScript read a path value as text** wherever the signature
leaves an argument open: `rep("abc", "b", path("a.b"))` was `"a.a.bc"`
in TypeScript and `invalid-arg` in Go, and TypeScript took a path as
the pattern of `rep`, as the separator of `split` reached through
`$.p`, and among the acronyms of `nom`. A path is its own kind, so
TypeScript refuses it there now, as Go and the definition do, and a
default path is refused as the path is.

Each port reads the text of an argument in one place, `textOf` in
`ts/src/val/operand.ts` and `callText` in `go/strfunc.go`, over the
`operandOf` and `unpref` ruling 113 gave them. In the definition
`Val.text?` in `spec/Aontu/Verdict.lean` is the string a term is under
`Val.operand`, and a range, a separator, an acronym list and a grammar
read through `Val.operand` too.

Rows tv0 on of `test/spec/def-path.tsv` hold the three to it, 107 cases
in the three modes, proved exact for the definition. Rows po138 to
po140 and ov114 to ov116 of that file held the refusal of a lone
default and moved, and so did 27 rows of `test/spec/def-call.tsv`, nine
cases that write the default in the call. Rows po135 to po137 hold a
written `*"a" | string`, a choice still, and stay. Hand-written rows
hold the codes and what generation writes: 70 new ones in
`test/spec/func.tsv`, `str.tsv`, `encode.tsv`, `cmp.tsv`, `abnf.tsv`,
`gen-join.tsv` and `types.tsv`, and `case-range-pref-index` of
`func.tsv`, which held `upper("foo", *1)` as an error and holds `"fOO"`.

Six findings are filed with no row. The arguments neither ruling
names still part on a default as `upper` did: a bound, `sort`'s key and
direction, a `pack` key, a component's spec and `len` (#1173, for a
ruling). `parse(g)` alone waits for a grammar that is a choice, a kind
or no string at all in both engines, where the definition refuses it
(#1174). A
pattern met with a kind or a constraint as `split`'s separator, and an
acronym list met with `list`, are read by both engines and refused by
the definition (#1175). Both engines compile a grammar whose rule has
no elements or ends in a `/`, which the definition refuses (#1176).
TypeScript reads a path as a member of `join` as `+` reads one, where
Go and the definition wait, and the definition waits for a path as the
separator, which both engines refuse (#1178). And
TypeScript's parser overflows on a call whose first argument and a
later one before the last are both written with `*`, as it does with
`-`: `rep(*"abc", *"b", "x")` is `"axc"` in Go (#326, whose entry in
`test/spec/divergent.tsv` now names the default mark).

### `close()` seals a spread's template however it arrives

**Breaking.** Ruling 119 (#1124), in the definition and both engines.
`close(v)` seals every map and list beneath `v`, a spread's template
among them since ruling 105. That reached a template written in place
and stopped at one that is a name, a path, a variable, a meet or a
call, so `close([&: {x: number}])` and `close([&: %T])` under
`%T = {x: number}` were two documents, although a member that arrives
one of those ways was sealed already. A template that arrives is sealed
now as a member is, where the value is read: each member it reaches
holds the keys the template declares by then.

With `%T = {x: number}`, `%A = {x: number}` and `%B = {y: number}`:

| Document | Before | Now |
|---|---|---|
| `a: close([&: %T]) & [{x: 1, y: 2}]` | `{"a": [{"x": 1, "y": 2}]}` | `closed` |
| `t: hide({x: number})`, `a: close([&: $.t]) & [{x: 1, y: 2}]` | `{"a": [{"x": 1, "y": 2}]}` | `closed` |
| `a: close([&: %A & %B]) & [{x: 1, y: 2, z: 3}]` | `{"a": [{"x": 1, "y": 2, "z": 3}]}` | `closed` |
| `a: close([&: copy({x: number})]) & [{x: 1, y: 2}]` | `{"a": [{"x": 1, "y": 2}]}` | `closed` |
| `%L = {items: [&: %T]}`, `a: close(%L) & {items: [{x: 1, y: 2}]}` | `{"a": {"items": [{"x": 1, "y": 2}]}}` | `closed` |
| `a: close({k: open({x: 1}), &: %T}) & {k: {y: 2}}` | `{"a": {"k": {"x": 1, "y": 2}}}` | `closed` |
| `a: close([&: open(%T)]) & [{x: 1, y: 2}]` | `{"a": [{"x": 1, "y": 2}]}` | the same |
| `a: close([&: %T \| string]) & [{x: 1, y: 2}]` | `{"a": [{"x": 1, "y": 2}]}` | the same |

**A sealed list or map that takes its template by a name refuses a key
the name's body lacks now.** Write the template under `open()`, as the
seventh row does, or write `open()` in the name's own body, to keep its
members open. A template that is a choice or a preference is sealed in
no position, as a member that is one is not, and a scalar has nothing
to seal. `open()` around the whole value lifts the seal of a member that
arrives and leaves the template's, as it leaves a template written in
place. A template in a template is sealed in turn, and so is the
template of a name that `close` names itself, as in the fifth row.

Three verbs read the seal with it. The hash form writes `close()`
around a template that may bring a map or a list, so a template of one
level by name and the same one written in place share a hash: with
`%T = {x: integer}`, `v: close([&: %T])` hashed as
`{"v":close([&:{"x":integer}])}` and hashes now as
`{"v":close([&:close({"x":integer})])}`, as `v: close([&: {x: integer}])`
does. Where the template has a level beneath, the two still hash apart:
the form writes `close()` at each level of the one written in place and
at the top of the one that arrives, as it did for a template that is a
`close()` call (#1163). **A document's hash changes where
a sealed map or list takes, by a name, a path, a variable, a meet or a
call, a template that may bring a map or a list.** `subsume` compares
such a template as the sealed value it is: one by name and the one
written in place cover each other, where the written one didn't cover
the named one, and a sealed container whose template is open is no
longer covered by one whose template arrives, which is
`compat_narrowed` at the template. A sealed template that is a meet
names no one definition, so it is compared with itself alone: against
the same meet unsealed the answer is `undecided` (`sub_unresolved`),
unless every term is a scalar, which a seal leaves as it was. A sealed
template that names a recursive definition is compared as the open one,
since a seal leaves a recursive name open.

The JSON Schema export writes the seal of a list's template, which it
left out for one written in place too (#1162): `a: close([&: {x: number}])`
exports its `items` with `additionalProperties: false`. A template by a
name or a path is its definition's `$ref` beside the keywords the seal
adds, and a recursive name is its `$ref` alone, since a seal leaves it
open. Where no keyword says the seal, the export says so: a template
that is a meet of names, several templates where one makes a map or a
list, and a name met again inside its own seal are each a `close` entry
in `lossy`, and the verdict is `lossy`. A map's template is written the
same way where `open()` holds the map itself open, since a sealed map
writes `additionalProperties: false` and no template:
`a: open(close({&: %T}))` exports `additionalProperties` as the `$ref`
beside the seal, and a template chosen by the member's key carries it
in `patternProperties` and `properties`. The export left that seal out
for a template written in place, `a: open(close({&: {x: number}}))`,
before this change.

**A sealed template and the open one are two templates.** Both engines
told two templates at one map or list apart by the text `canon` writes,
which carries no seal, so the one written first stood for both. A
template's seals are read with its text now: the meet of the two is the
sealed one and a choice between them keeps both arms, whichever is
written first, as the definition has it. A template written in place
answered by that order before this change:

| Document | Before | Now |
|---|---|---|
| `a: [&: {x: number}] & open(close([&: {x: number}]))`, `a: [{x: 1, y: 2}]` | `{"a": [{"x": 1, "y": 2}]}` | `closed` |
| `a: open(close([&: {x: number}])) \| [&: {x: number}]`, `a: [{x: 1, y: 2}]` | `closed` | `{"a": [{"x": 1, "y": 2}]}` |
| `a: [&: [&: {x: number}]] & open(close([&: [&: {x: number}]]))`, `a: [[{x: 1, y: 2}]]` | `{"a": [[{"x": 1, "y": 2}]]}` | `closed` |

Each row's other order was right already. **The hash of such a document
changes too**: `v: [&: {x: integer}] & open(close([&: {x: integer}]))`
hashed as `{"v":[&:{"x":integer}]}` and hashes now as
`{"v":[&:close({"x":integer})]}`, as the sealed template alone does, and
the choice hashes with both its arms. A seal a level beneath counts the
same way: in a template's own template, on a list it holds, and in an
arm or a default of a template that a meet has read.

The definition holds the seal as a rider, `sealed` in
`spec/Aontu/Syntax.lean`, since what it seals is known only once the
term is read. The reader writes it for a `close(v)` over a term that is
no literal map or list, and around each member, element and template of
a sealed literal that is such a term. `Rider.reads` in
`spec/Aontu/Alias.lean` meets the term with the seal it takes there,
`Val.arrived`, which is the restriction of its terms once its names are
read, a list's template held too. Each engine puts a `close` marked as
arriving around such a template, which seals what the template turns
out to hold as a member is sealed: `sealTree` and `later` in
`ts/src/val/SealVal.ts` and `ts/src/val/CloseFuncVal.ts`, and
`sealedTemplate` in `go/seal.go`. `mayBag` in both says where a map or a
list may arrive.

Rows `sw0` to `sw251` of `test/spec/def-path.tsv` hold the definition
and both engines to 84 cases under each mode, proved exact for the
definition, the last thirteen a sealed template beside the open one in
each order. Hand-written rows hold the rest: 60 of
`test/spec/seal.tsv` from `close-seals-a-template-by-name` on, with the
code and what generation writes, four of `test/spec/var.tsv` for a
variable, 23 of `test/spec/hcanon.tsv` for the hash form,
21 of `test/spec/subsume.tsv`, and 39 of
`test/spec/jsonschema.tsv`. The
definition decides one of the subsume rows, a sealed map whose template
is written against the same one by name under the `values` profile, and
`def-sealed-map-template-by-name-is-the-written-seal-by-value` of
`test/spec/def-subsume-rows.tsv` holds both engines to its answer. It
is the first such row whose document declares a name, so the oracle
writes that document's map without its braces now, as the path rows
do, since neither CLI reads a braced map after a declaration. No other
generated row changed.

Four gaps this work met are filed, not closed. The definition leaves
open a list's template that reads its key inside a name's body, where
the name arrives under `close()` and both engines seal it (#1169). Both
engines take a recursive name for a plain one, and seal it, where its
use of itself sits eight levels down (#1170). The export writes a
path to a key the data can give as that key's declared schema, sealed
or not, and lists no loss (#1171). And two checks that differ only by a
seal are read as one where no template is involved, so
`contains(close({x: 1})) & contains({x: 1})` answers by the order
written (#1172).


### A named `emit` table written as a map reads as `emit(_, t)` does

Rulings 98 and 99. Both ports. A name an `emit` takes as its table,
written as a template or a list of them rather than as `emit(_, t)`,
was read at its own place first. A relative path in a body was
`no_path` there, so `%T = {match: any, body: [.k]}` with
`x: emit([{k: 1}], %T)` was an error wherever the emit stood. A hole in
a body was read there too, so with
`%T = {match: any, body: [{lim: _, f: filter($.l, min(..lim))}]}`,
`l: [1, 2, 3]` and `x: emit([2, 3], %T)` each `f` came out `[]` and
`vet` took any `f`, even `[1]`. Both engines now leave such a body as
written, as they leave the body of `emit(_, t)`: the first gives
`[1]`, and in the second the hole binds at each node, so `f` is
`[2, 3]` and then `[3]`, and `vet` refuses `[1]`. A name nothing takes
as a table still reads at its own place. Rows `emit-map-table-*` of
`test/spec/gen-emit.tsv` pin each case beside its `emit(_, t)` twin: in
`vet` with right and wrong data, with a node path beside a filter,
inside a generator's template, and nested and recursive. The
definition read both so already; rows nm0 to nm53 of
`test/spec/def-path.tsv` hold both engines to it, each map table beside
its `emit(_, t)` twin, and both answer every one as the definition does.

### A file is whole where it lands

**Breaking.** Ruling 36, in both ports. Closes #842. An included file's
declarations and destructure heads are read in the file wherever it
lands: under a key, under a nested key, as a list's element and in a
spread's template, where each member reads the file's names. With
`lib.aontu` holding `%A = integer`, `export({ %A })` and `k: 0`,
`c.aontu` holding `{ %A } = @"./lib.aontu"`, `x: %A` and `x: 5`, the
document `a: @"./c.aontu"` was `no_path` in TypeScript and
`alias_not_toplevel` in Go, and is `{"a": {"k": 0, "x": 5}}` in both
now. **A load under a key of a file that declares a name, refused as
`alias_not_toplevel` before, now evaluates.** A file's names stay its
own: one name in two files is two names, and neither the including
file's name nor the included file's reaches the other. A `$` path in a
declaration's body reads the root of its file where the file landed, so
one file at two keys holds two bodies; in a spread's template the body
is read at each member (ruling 107, its own entry above). A head under a key
whose file doesn't export the name is `import_not_exported`, framed at
the head in the file that writes it, where Go framed it at the include.
A name the including file declares beside a splice,
`s: {%A = 5, @"./f.aontu"}`, is the including file's and stands below
its root, so it is refused `alias_not_toplevel` as it was; only the
file's names land, from each file a map splices.
The `alias_not_toplevel` hint says so. Rows from `rn-842` on of
`test/spec/root-paths.tsv` hold both engines to it. The definition
still reads such a load below the root as a conflict, so rows lu0 to
lu15, lu24 to lu32 and lu42 to lu50 of `test/spec/def-path.tsv` answer
otherwise until its side of the change lands.

### `$` is the root of its file, and `$$` the global root

Rulings 34 to 36, issue #884, in both ports. A `$` path in an included
file now reads from where the file landed: the key it's included under,
or each member of a spread whose template is the include. `$$` names the
global root, the entry document's root, wherever it's written; in the
entry document `$` and `$$` are one. Every file changes at once (ruling
34): there is no older reading to select, so a file included under a key
whose `$` paths meant the entry document's root now reads its own, and
spells those paths `$$` to keep the old reading. `aontu vet` names each
such path, a `$` path of a file that the run includes below the top, at
severity `warning` with the new `compat` code `file_root_path`, in both
ports, so a file written for the old reading can be found. A file
included at the top reads as before, the bundled models among them. A
copy of a value out of the landed file keeps reading where the file
landed, a climb past the file's root (`$..a`) is refused as `no_path`,
and `$$` prints as written. Both language servers read a
file's `$` paths and `$$` paths the same way. A copy from one member of
a spread to another keeps the first member's reading. A file included
under a key equal to the first segment of one of its own `$` paths is no
longer taken for a recursion. An include in an `each` or `pack`
template, in an `emit` body's piece, in a field of any of them, or in a
template nested in another, reads at each member the generator makes.
`test/spec/root-paths.tsv` holds both engines to it.


The definition reads it so too. A source's `$` path is the relative
path that climbs to the source's root, marked as one (`Val.rootAt` and
`Seg.global` in `spec/`), anchored where it stands outside a template so
that a copy keeps the landing (`Val.anchored`), and read at each member
inside one; `$$` names the entry document's root. Rows rp0 to rp137 of
`test/spec/def-path.tsv` hold both engines to it: a file at the root,
under a key, in a list and in a spread's template, `$$` in a file and in
the entry document, a file that loads another, copies out of a landed
file and out of a template's member, a module's hidden defaults, and a
file's `$` in an `each` template. Rows lf51 to lf53, a file whose `$`
path reads its own member, included under a key, move from `error` to
`valid`, and to `incomplete` without the fill.

### An address from an included file names its node in the output

Ruling 35, issue #884, in both ports. A path that `path` captures with
`$` in an included file, and a relation's address written there,
generate the place the file landed joined to the written segments, so
every address in the output names its node there:
`q: relate() & path($.a)` in a file included under `v` generates
`"$.v.a"`, where it kept the spelling `$.a` and was refused
`rel_unresolved`. A relation map of paths, `acyclic()`, `inverse(k)`, a
path in a relation's template and a captured path in a `pack` template
read so too, and in a spread's template each member's address names
that member, a copy out of a member keeping it. A `$$` path is the
global address already, and a relative path keeps its spelling, which
names its node from where it stands. A string literal is the capture it
spells there too: `path("$.a")` in such a file generates `"$.v.a"`. A
landing key the address grammar cannot spell, `"a.b"`, refuses the
capture with `path_address`, where the joined address would name another
node; the hint says so.
Use case 01's scaffolded candidate, which an onboarding proposal
includes under `candidate`, now spells its dependency `$$.catalog...`.
`test/spec/root-addresses.tsv` holds both engines to it, and row
`rp-capture` of `test/spec/root-paths.tsv` moves from `"$.a"` to
`"$.v.a"`.

### The definition holds `index`, `outer`, a `key()` in a `replace` value and a named table's filter

Rulings 90 and 91. The definition. `index(up)`, a call of `Fn.index` in
`spec/Aontu/Arith.lean`, reads where it stands as `key(up)` does
(`indexAt` and `indexIn` in `spec/Aontu/Syntax.lean`): a position's
index as an integer, and `nil` for a map's key, a level past the top,
and one not written as an integer of no sign, a reference among them
(`Val.badIndex`). Rows ix0 to ix149 of `test/spec/def-path.tsv` hold
both engines to it, in a list, a generator's template, an emit body, a
`filter` condition, `apply`, a declaration's body and a spread's
template; both answer every one as the definition does. `outer(n)`, a
call of `Fn.outer`, reads the member a generator binds inside the
members of the generators around it (`Val.bindIn`), `_` the nearest and
`outer(n)` the one `n` levels out, each construct that binds `_` a
level; a count past them, in a spread's template or a name's body, one
not written as an integer of no sign, and a named table whose body holds
such an `outer`, where it is used, are the schema's error
(`Val.outerFree`). Rows ou0 to ou113 hold both engines to it, and both
answer every one as the definition does.

A `key(n)` in an `emit` template's `replace` value now reads where the
replace map stands, at the emit's place (decision 127), as both engines
read it since #1154: `Val.keysAt` reads `key(0)` as the replacement's
own key and `key(n)` `n` levels above the map before the value is
written into its line, and `index(n)` at the same levels, so
`index(0)` is the schema's error. The definition read such a `key(n)`
where the line stands, and pinned neither reading. Rows rq0 to rq62
hold both engines to it, alone and inside `each`.

A `filter` in a member of an `emit` body reads that member where the
table is named too (decision 111, rulings 87 and 88): a named table
written as a map, `%T = {match: any, body: [{lim: 2, f: filter($.l,
..lim)}]}`, read nothing in the definition and took any `f`; it now
stays as written and reads where the output lands, as an `emit(_, t)`
table did. Rows nf0 to nf71 hold both engines to both kinds of named
table and to tables that hold such a filter beside a node path or
another filter.


### A bare `open()` beside `close` in one meet is a conflict: `seal_clash`

**Breaking.** Ruling 97 (#997), in the definition and both engines. A
bare `open()` lifts every seal at its place and a `close` sets one, so a
meet that writes both says nothing either could mean. Which one won
depended on how the meet was written, and the engines and the definition
read two of the spellings differently. Such a meet is now a conflict
where it stands, as `1 & 2` is: an error at a place of its own, under
the new code `seal_clash` of class `conflict`, and in a disjunction only
the arm that holds it fails.

| Document | Before | Now |
|---|---|---|
| `a: open() & close({x: 1})` | `{"a": {"x": 1}}`, left open | `seal_clash` |
| `a: close() & open() & {}` | `{"a": {}}`, sealed | `seal_clash` |
| `a: open() & ({x: 1} & close())` | `{"a": {"x": 1}}`, sealed | `seal_clash` |
| `a: (open() & {y: 2}) & close({x: 1})` | `closed` in both engines, valid in the definition | `seal_clash` |
| `a: open() & close({x: 1}) & close({y: 2})` | `closed` in both engines, valid in the definition | `seal_clash` |
| `v: (open() & close({x: 1})) \| string` against `{"v": {"x": 1, "y": 2}}` | `valid` | `invalid` |

Only the operands of one written meet clash, a meet in parentheses among
them read through, and a `close()` with no argument clashes as
`close(v)` does. A seal that arrives another way is still lifted or
still wins, as before. `open()` lifts a seal a name, a path or an
included file brings, as in `%T & open()` and `open() & $.t`: a term an
include loads is its own file's, and the meet that includes it writes
neither call. `close()` wins over an `open()`
that another statement writes at the same key. A member that two maps
declare, one with each, stays open, as does a member a spread's `open()`
reaches. `open(v)` with an argument is a value and clashes with nothing.
A document that wrote `open() & close(v)` for an open copy of `v` writes
`v`, and one that wrote `close() & open()` for a seal writes `close()`.

The rule reads what one meet writes, so the definition states it as the
reader's, in a new module `spec/Aontu/Clash.lean`: `Val.operands`,
`Val.sealClash` and `Val.readSeals`, the term the reader carries, with
theorems that neither the order of a meet's sides nor its grouping
changes the clash. Each engine marks the meet as its parser reads it,
and the reader that writes a document as the definition's terms carries
that mark, so all three decide the clash from the text. Rows `sx0` to
`sx104` of `test/spec/def-alias.tsv` and `sxp0` to `sxp23` of
`test/spec/def-path.tsv` hold the definition and both engines to 43
cases under each mode: the clash at a member, at the root, in an arm, in
a template, in the argument of `copy`, `pref`, `super`, `hide`, `type`
and `len`, in a list, in a `match` result and in a name's body, and the
shapes that stay valid. Twenty-four generated rows that wrote such a
meet move with it, and hand-written rows of `test/spec/seal.tsv`,
`test/spec/types.tsv` and `test/spec/vet.tsv` hold the code and what
generation writes.

### Go holds the arm where defaults of two ranks both stand

#983, in Go. Where lone defaults of two ranks meet at one place, a path
in one reads what the other supplies, as TypeScript and the definition
read it: `x: (**{a: 1, b: .d}) & (*{d: 2})` generates
`{"x": {"a": 1, "b": 2, "d": 2}}`, where Go failed with
`mapval_spread_required` and `vet` answered `incomplete`. Go's ranked
meet copied an arm left alone to a place with no path, so a relative
path in it climbed from the wrong place. It now copies the arm where
it stands, as TypeScript does. Rows tr0 to tr32 of
`test/spec/def-path.tsv` hold the definition and both engines to it:
two ranks in either order, three ranks, a path in each default, a path
from a member's own map, the meet one level down, in a list and as an
arm of a disjunction, and two defaults of one rank beside one of
another. Four `gens` rows of `test/spec/defaults.tsv` hold what
generation writes. TypeScript doesn't move. What is left of #983 is
older and the same in both engines. Such a meet beside data that
repeats a default, or beside a third plain term, is `incomplete` where
the definition says `valid`. A default's map that the path copies is
`invalid`. And a path between two ranks that names nothing is `invalid`
where the definition says `error`.

### `outer`: the member of an enclosing generator

A new built-in, in both engines (rulings 12 and 13). Inside a
generator's template, `_` is the member the nearest generator is working
on; `outer()` is the member of the generator one level further out,
`outer(2)` the one beyond it, and `outer(0)` is `_` itself. Each
construct that binds `_` is a level: `each`, `pack`, an `emit` body, a
`filter` condition and `apply`. An inner loop reads the outer member
with no climb, as in `each($.as, each($.bs, outer() + "-" + _))`, and a
grouping counts no levels, as in `pack($.xs, pick(filter($.xs, {team:
at(outer(), team)}), name), at(_, team))`. An `outer(n)` outside that
many generators is `hole_unbound`, as an unbound `_` is, and the code's
hint names `outer()`; so is a named `emit` table whose `outer()` counts
past the generators the table holds. A count not written as an integer
of no sign, as in `outer(a)`, `outer(-1)` or `outer(outer())`, is
`func_arg` where it's written, before any generator fills the call. `test/spec/outer.tsv`
holds both engines to 49 rows, and `test/spec/comprehension.tsv` gains
the `outer` spelling beside k7, k8 and k12. The definition holds it
too, below.

### `index(up?)`: a position as an integer

Both ports (ruling 9). `index(up)` answers what `key(up)` answers, as
an integer, where the level it names is a position in a list, and `up`
counts as `key`'s does: `0` is the value's own level and the default is
`1`. In an `each` over a list it is each member's number, so
`each($.hosts, {host: _, port: add(8000, index())})` numbers the hosts
from 8000 with no written list of numbers, and with `at`,
`each($.xs, at($.xs, sub(-1, index(0))))` reverses a list. A level
that is a map's key, a key written in digits included, and a level
past the top of the path, are refused as the new code
`index_not_position`, class `conflict`; an `up` that is not an integer
is `func_arg`. In a `filter` condition it reads the position the member
would take in the result, as `key()` there does. Rows: `test/spec/index.tsv`,
the `emit-replace-index-*` rows of `test/spec/gen-emit.tsv`, and
`routes-k34-index` and `routes-c3-hosts-index` of
`test/spec/comprehension.tsv`.

### A `key()` in an `emit` template's `replace` value climbs as TypeScript's does

#786. Both ports. A `key(n)` in a `replace` value read the replacement's
own key twice in Go, so it climbed one level less than in TypeScript:
`a: { o: emit([{}], {match: {}, replace: {K: key(1)}, body: ["K"]}) }`
gave `["K"]` in Go and `["o"]` in TypeScript. Go now reads it as
TypeScript does, as a map member's `key(n)` reads anywhere else, with
the replace map standing at the emit's place: `key(0)` is `K`,
`key(1)` is `o` and `key(2)` is `a`, in rows `emit-replace-key-0` to
`emit-replace-key-2` of `test/spec/gen-emit.tsv`. An `emit` inside
another generator reads the same way, and here TypeScript moves: inside
an `each` it read the template's own `replace` key as a level, so
`key(1)` was `"replace"` and `key(2)` the `each`'s position; now
`key(1)` is the emit's position and `key(2)` the enclosing key, in both
ports (rows `emit-replace-key-in-each-0` to `-2`). A refused `key("x")`
in a `replace` value is reported at the replacement's place under the
emit, `$.a.o.K`, in both ports, where TypeScript reported the written
template's `$.a.o.0.replace.K` (ruling 89; rows
`emit-replace-key-refused-path` and `-in-each`).

### A quoted root segment reads the key

Both ports (ruling 74, the definition's decision 118). `$."%a"` reads
the key `%a` at the root, as `$.p."%a"` already did below it, where
both engines refused it as `alias_in_path`; `$."%a".b` reads on from
it. It never reads the alias of that name, so with only `%a = 5`
declared it is `no_path`. Only the bare `%a` names the alias, and
`$.%a` stays refused. Rename allows a new name starting with `%` at the
root too, written in quotes. A reference's printed form, in canon, an
error's frame, `model why` and the language servers' sites, now quotes
any segment a bare name cannot spell (ruling 94): `$."%a"`,
`$.p."%a"`, `$."a b"`, `$."a.b"`, `$.""`, `$.p."true"` and
`$.p."a-b"`, where it printed `$.%a`, `$.a b` or `$.a.b`, so the
printed form reads back as the same key. A bare segment is a name of
ASCII letters, digits and `_` that does not start with a digit, other
than `true`, `false`, `null`, `nil` and `_`, or a numeral of at most
15 digits; a list index stays bare. The four grammars admit a quoted
segment, so the printed form parses under them.


### A path in a `match` result not taken, and under `when` and `nof`, has to name something

#984, ruling 107. Both ports. Every path a document writes has to name
something in the schema's own tree, wherever it's written, and the
engines never read three places: a result a `match` doesn't take, and
an argument of `when` or `nof`. The definition always answered `error`
there.

| Document | Both engines before | Now, as the definition answers |
|---|---|---|
| `x: match(1, 2, {a: 1, b: .d}, 3)` | `valid` | `error`, `no_path` |
| `x: match(1, 2, {a: $.zz}, {a: 1})` | `valid` | `error` |
| `x: match(1, 2, {a: .d, d: 5}, {a: 1})`, the result's own member | `valid` | `error` |
| `x: match(1, 2, {a: .d}, {a: 1}) & {d: 2}`, a sibling supplies it | `valid` | `valid` |
| `x: match(1, 2, {a: .d}, {a: 1, d: 3})`, the result taken supplies it | `valid` | `valid` |
| `x: match(1, 2, {a: .d}, {a: 1})` over the data `{"x": {"d": 2}}` | `valid` | `error` |
| `x: when(true, {a: 1, b: .d}, 2)` | `incomplete` | `error` |
| `x: nof(1, {a: 1, b: .d})` | `incomplete` | `error` |
| `x: when(true, {a: .b, b: 1}, 2)`, the argument's own member | `incomplete` | `error` |
| `x: when(true, {a: maybe(.zz)}, 2)`, forgiven | `incomplete` | `incomplete` |
| `x: when(true, {a: match(1, 2, $.zz, 1)}, 2)` | `incomplete` | `error` |
| `x: match(1, 2, path($.zz), 1)`, a spelling, which reads nothing | `valid` | `valid` |
| `x: match(1, 2, {q: when(true, {a: ..d}, 2)}, {}) & {d: 1}`, a check's argument stands where the check does | `valid` | `valid` |
| `x: match(1, 2, relate({a: .b, b: 1}), 1)`, a link's template, read at its target | `valid` | `valid` |
| `x: match(1, 2, ...zz, 1)`, a path that climbs off the top | `valid` | `error` |
| `x: match(1, 2, [{a: .b}], [])`, an element the result taken doesn't hold | `valid` | `error` |

**A typo in a path inside a branch that isn't taken is now reported**,
at the place the path stands, as `no_path`. A sibling conjunct and the
result taken count as supplying a member, and the result's own members
and the data don't, since the result isn't there.

When a `match` selects, it records the paths of the results it doesn't
take, placed where it stands (`taking` in `ts/src/val/MatchFuncVal.ts`,
`matchTaking` in `go/generate.go`). Once the passes are done, each that
names nothing in the settled tree is an error (`ts/src/unify.ts`,
`go/unify.go`), each match held to its own results where two meet at
one place. A trial records none, so a `match` in a `filter`'s condition
counts for nothing, while one in a check's argument is part of the
document and is held to its results. `when` and `nof` report a path in
their argument that leads below their own place once the document has
settled: a check's argument supplies no member, whatever it holds
itself. Some paths are let be, as the definition lets them: one at the
top of `maybe()`, under a rider such as `hide` there and in a check's
argument too, the data of an `at` there, one in a `filter`'s condition,
and a relative one in the template of an `each` or a `pack`, which each
member reads (`strictRefs` in `ts/src/val/PrefVal.ts` and
`go/pref.go`). A default beneath `maybe()` isn't let be, as it isn't
where it is read. The spelling `path()` takes is no path to read, so
`path($.zz)` stands wherever it's written, while a path in an argument
`path()` computes from still has to name something. A check in a result
not taken has its argument where the check stands, as one that is read
has, so a path in a map, a list or an operation there climbs from the
check's place. A link's template lands at its target, so a relative
path in the template of `relate` is let be as a generator's is, while
an absolute one still has to name something. A path that climbs off the
top has no place and names nothing. A list's positions count as a map's
members do: a path through an element the settled list doesn't hold
names nothing.

Rows up0, uq0 and ur0 on of `test/spec/def-path.tsv` hold both engines
to it, 181 documents in the three modes, and no other row moved. Row
i35 of `test/spec/def-gen.tsv` holds a variable step in a result not
taken, which stands where it names something. The definition didn't
change.

Where the data settles the scrutinee, the results are checked in the
run with the data, so a path nothing supplies is `invalid` there and
not `error`, and the definition reads more as an error than it should
beside such a `match` (#1142). A disjunction inside a result still lets
its arm fail, as a member's does (#1143). `contains` and `rest` don't
make the check `when` and `nof` do, and neither does a check inside a
lone default (#1146). The definition reads a generator's template in a
result not taken at the members the result taken holds, where both
engines read none (#1147). A link written alone still reads its
template's paths where it stands (#1148). A path with a variable step
in a result not taken isn't checked yet (#1149). #1095, the first
attempt at this, is superseded.

### The @tabnas packages move to the set multisource 0.6.4 needs

Both ports. `@tabnas/multisource` moves to 0.6.4, in `ts/package.json` and
as `github.com/tabnas/multisource/go` v0.6.4 in `go/go.mod`, with the
versions its Go module requires: parser 0.12.11, jsonic 0.7.8, path 0.3.13,
json 0.5.16 and directive 0.5.13, pinned alike in both manifests. In
TypeScript, multisource 0.6.4's file resolver keeps win32 path rules for a
native path when a file system is injected, as `@voxgig/model` injects one
(voxgig/sdkgen#433). The Go port reads files through its own resolver and
does not take that path. No aontu code changes.

### A copy in a template reads where its instance stands, and a path to a `key()` where the path stands

#1105, ruling 106. Both ports and the definition. An instance of a
template is where its paths stand, so a path a template holds makes a
copy at each instance, as a path a member holds makes one there
(ruling 26). The three read it two ways before, and the engines'
answer for a `key()` turned on the order the document was written in.

| Document | Both engines before | The definition before | Now, in all three |
|---|---|---|---|
| `src: {a: {n: key()}}`, `xs: each([1], {v: $.src.a.n})` | `[{v: "a"}]` | `[{v: "0"}]` | `[{v: "0"}]` |
| the same with `xs` written first | `[{v: "0"}]` | `[{v: "0"}]` | `[{v: "0"}]` |
| `n: [a]`, `d: pack($.n, {k: key()})`, `e: $.d.a.k` | `"a"` | `""` | `""` |
| `src: {w: 1, a: {v: ..w}}`, `c: {d: each([1], {w: 5, x: $.src.a})}` | `x: {v: 5}` | `x: {v: 1}` | `x: {v: 5}` |
| `src: {w: 1, a: {v: ..w}}`, `c: {w: 2, d: each([1], {x: $.src.a})}` | `no_path` | `x: {v: 1}` | an error |
| `src: {w: 1, a: {v: ..w}}`, `c: {d: {&: {x: $.src.a}, m: {w: 5}}}` | `x: {v: 5}` | `x: {v: 1}` | `x: {v: 5}` |

**A path to a `key()` now reads the key of the place the path stands
in, in either order**, in a template as in a written member, which
always read so. A template that named its own `id: key()` by a path
read the member's key only by that order, and reads its own place's
key now: in `pack($.folders, {id: key(), kids: filter($.folders,
{parent: ...id})})` the condition keeps nothing. Name the key from
where it's needed instead, `{parent: key(3)}`, three levels up from the
condition's member.

In each engine a path cleared the marks that have its target read again
where the copy stands, the mark of a `key()` among them, so a key
already made was kept and one still to make was made at the copy. A
path now keeps every mark of a place where one of them is a call
reading where it stands (`placed` in `ts/src/val/RefVal.ts`,
`placedCall` in `go/ref.go`), so the copy makes the whole place again:
a term the key was met with meets the copy's key too, and
`src: {a: {n: key() & "a"}}` read by `each([1], {v: $.src.a.n})` is an
error, as it is in a written member.

The definition left a generator's template out of its copies, so a path
there read its target's value. No written position names an instance,
so `Decls.placed` in `spec/Aontu/Paths.lean` writes out in each
template what a use there copies (`Val.inlined`, `Decls.tmplCopy`):
the terms the document writes at the place, or a name's bodies, as
written, met with what the data writes there, with their marks lifted
as a reference lifts them, so a hidden place shows in the instance.
Each instance then reads their relative paths where it stands, as it
reads the template's own.
That holds for the template of an `each`, of a `pack` and of a spread,
and for a `filter`'s condition, where a copy that named nothing made
the document an error and now refuses the member, as a path written
there does. `inlined_checkableA` and `tmplCopy_checkableA` keep the
result terms the checker reads.

Rows ti0 and tk0 on of `test/spec/def-path.tsv` hold all three to it,
84 documents in the three modes, each against the value the copy reads
at the instance and the one the place holds; 42 of the rows fail on the
engines as they were, and no other generated row moved. Two
hand-written rows moved: `ref-reads-generated-key` of
`test/spec/gen-key.tsv`, the third document above, and
`filter-in-pack-member-index` of `test/spec/gen-filter.tsv`, which
names the key by `key(3)` now, its old spelling kept as
`filter-in-pack-member-path-to-its-key`.

Four families are left, where a copy in or into a template still reads
differently (#1137): a path to a member a generator made, a definition
used in a template, a path inside one instance to a sibling, and a
spread that is a bare path to a map that holds a `key()`. A default
written with `*` over such a map in a template fails in both engines,
whatever it copies (#1138). A `key()` inside an operation, a call or
`hide()` still reads as the target's key through a path in a template,
and TypeScript and Go part on two orders of it (#1141).

### A path reads a call or an operation at the top of a place where the place stands

#1073, ruling 104. The definition and both ports. A place that computes
its own value, by a call or an operation over a relative path, is read
where it stands by a path that names it, as a place that is itself a
relative path always was. With `n: 10`, `x: {n: 1, m: .n + 1}` and
`y: $.x.m`, `y` is 2, the value at `x.m`, and never 11, the sum made
again beside the root's `n`.

The three read it three ways before. The definition made each such call
again at the copy. Both engines read it at the target where the target
was made before the path was read, and otherwise copied the call unmade
and made it again at the copy, so the answer turned on the order the
document was written in. And both made a fold again in either order.

| Document, with `n: 10` or `l: [9, 4]` at the root | `y` in both engines before | `y` in the definition before | `y` now, in all three |
|---|---|---|---|
| `x: {n: 1, m: .n + 1}`, `y: $.x.m` | 2 | 11 | 2 |
| `y: $.x.m`, `x: {n: 1, m: .n + 1}` | 11 in Go, an error in TypeScript | 11 | 2 |
| `x: {l: [3, 1], t: sum(.l)}`, `y: $.x.t` | 13 | 13 | 4 |
| `x: {n: 1, m: *(.n + 1)}`, `y: $.x.m` | 11 | 11 | 11 |
| `x: {n: 1, m: {k: ..n + 1}}`, `y: $.x.m` | `{k: 11}` | `{k: 11}` | `{k: 11}` |

**A path to a place that computes its value now reads that value, in
either order**, for an operation, a call, `sum`, `least`, `greatest`,
`sort`, `pick` and `join`, a meet, a hidden value, a use of a name, and
`each`, `pack`, `filter` and `match` over a relative path. What the
place holds beneath its top is still read again where the copy stands:
a member of a map, an element of a list, and a default, `*x` or
`pref(x)`, as the last two rows show. To have a fold made again beside
the copy, write it in a member, `x: {t: {v: sum(..l)}}`, and name the
map.

In the definition `Decls.relTarget` in `spec/Aontu/Paths.lean` asks
what a place's terms hold beneath their top (`Val.underTop`) where it
asked whether they held a relative path at all, and a name used at the
top is read by what its bodies hold beneath theirs (`Decls.deepName`).
In each engine a path waits for a call or an operation still to be made
at the top of its target (`pendingCall` in `ts/src/val/RefVal.ts` and
`go/ref.go`), a default and a call that reads where it stands, `key()`,
`path()`, `move()`, `super()` and `relate()`, aside. A call that only
wraps a value, `close`, `open`, `copy`, `hide`, `type`, `meta`,
`deprecate` or `ident`, computes nothing of its own, so the path looks
through it: a sealed map is copied, its members read again where the
copy stands, and `copy(.n)` waits as `.n` does. The data a call reads,
the bag of a fold or the source of a generator, is its operand whole,
so `t: sum([..a, 2])` is read where `t` stands.

Where the data has yet to supply an operand, the call can't be made
and the path waits with it. `aontu vet` reports such a path as it
reports the call, `mapval_no_gen`, so the document is `incomplete`, as
the definition reads it. A path that waited on a hidden value,
`m: hide(.n + 1)`, was reported as a reference that names nothing, and
the document as `invalid`.

Rows tp0 and tq0 on of `test/spec/def-path.tsv` hold the three to it,
64 cases in the three modes, each against the value the place holds
and the one a copy would make, with the path written before its target
too, and four rows of `test/spec/ref.tsv` hold a wrapped map whose
member can never be made. No other row changed, generated or
hand-written. Of 135 probe documents the three agree on all but three,
a place that holds a call at its top and reads its own place beneath as
well, which is older than this change and filed as #1136.

#1073 keeps its two other rows, a link to a member of a relation and a
recursion guarded by a default.

### `view`, `reaches` and `graph` read every arm where none is preferred

#1061, ruling 102. Both ports. A link in an arm of a disjunction with
no preferred arm is an edge now, for `aontu view`, `aontu reaches` and
the library's `graph`, as it was for `aontu relations` and is in the
definition. Both engines left such a link undecided: `graph` listed
its position under `disjunct`, `view` reported it as the loss
`edges_in_disjunct`, and `reaches` didn't cross it. A graph atom in
such an arm declares for `view` too, as it did for `relations`.

With `b: {}`:

| Document | Asked | Both engines before | Now |
|---|---|---|---|
| `a: {x: [&: relate(), path($.b)] \| 1}` | `graph` | no edge, `disjunct: ["$.a.x.0"]` | one edge, `$.a` to `$.b` |
| the same | `reaches '$.a' '$.b'` | `unreachable` | `reaches` |
| the same | `view tree` | nothing drawn, loss `edges_in_disjunct` | `a` over `b`, no loss |
| `a: {x: *[&: relate(), path($.b)] \| 1}` | `graph` | one edge | one edge |

**The `disjunct` list of the library's graph and the `edges_in_disjunct`
loss of `view` are gone**, since nothing is left undecided. In Go the
field `Graph.Disjunct` is removed, and in TypeScript the optional
`disjunct` of `Graph`. A caller that read either reads `edges`.

One reading serves every verb now (`walk` in `ts/src/graph.ts`,
`graphWalk` in `go/graph.go`): a disjunction as the arms generation
picks, its default or every arm where none is preferred. That is what
`Val.edges` and `Val.graphDecls` read in `spec/Aontu/Graph.lean`, so
the definition doesn't move.

**`reaches` takes a node inside an arm as an endpoint.** Its lookup
went through maps and lists alone, so a node that an edge starts from
inside a disjunction named no node: `reaches '$.a.x.n' '$.b'` was
`refer_unresolved` over `a: {x: *{n: {d: relate() & [path($.b)]}} | 1}`,
with that node in its own list of the nodes with links. The lookup
reads the arms the walk reads now, a default's or every arm where none
is preferred, and still refuses a node in the arm a default leaves.

**An edge that two arms write at one position is one edge.** The walk
listed it once for each arm, so `aontu relations` reported its finding
twice. It reports it once now, and `view` counts one position, where
it would have reported `edges_deduped` for a single one. An edge hidden
in one arm and shown in another is still two entries.

Seven rows of `test/spec/graph.tsv` and one of `test/spec/view.tsv`
change, the ones that held such a link as undecided, and two of them
take a new name, `edge-in-an-arm-where-none-is-preferred` and
`links-in-two-arms-are-both-edges`. Nine rows of `graph.tsv`, two of
`view.tsv`, nine of `test/spec/reach.tsv` and one of
`test/spec/relation.tsv` are new. The 16 graph rows hold the edges the
definition gives for each document.

### The definition states how two records meet

Rule 052, ruling 100. The definition. Two `meta()` records that reach
one value meet as their union, and so do two `deprecate()` records:
each key holds every value either record holds, each once, the keys and
each key's values in code-point order. A `meta()` record's values are
told apart and ordered by their canon text. A `deprecate()` record
holds its `msg`, `use` and `since` where each is a string, and orders
them as the strings they are: `"q` comes before `Z` there, and after it
in a `meta()` record, whose canon text escapes the quote. Both engines
have read them so, and only their hand-written rows said it.

`Record.union` in `spec/Aontu/Annotation.lean` is that union, and
`Record.unionTexts` the union as canon writes it.
`Record.unionTexts_comm` proves it the same in either order,
`Record.unionTexts_idem` that a record arriving twice changes nothing,
and `Record.union_texts` that the values are the ones the texts spell.
The meet leaves each rider's record as a layer on the value, which
`Val.riderRecords` reads, and `Record.layers` writes a union back as
canon does, the first record holding each key's first value: `meta`
with a record to each layer, `deprecate` as a call to each.
`Data.canon?` is the canon text of a record's value where the
definition states it: an integer, a string as JSON writes it, a
boolean, `null`, and a list and a map of those. `Rider.recordText` is
the text each kind of record meets by, and `Record.deprecation` what a
`deprecate()` record holds.

Rows rd0 on of `test/spec/def-gen.tsv` hold both engines to it, 35
documents, each with the canon both must write. They are the first
`canon` rows the oracle generates. Neither engine moves.

Two things are not stated yet: the canon text of a number that is no
integer, and how the arms of a disjunction pool their records where one
drops as another's duplicate.

### The definition seals the value a bare `close()` ends up with

#998, ruling 98. The definition. A bare `close()` seals the value its
place ends up with, whichever call made it, and a path that copies the
place copies it sealed. Both engines already read the two cases #998
raised so, and the definition parted from them: its seal stopped at a
call, and a path took the term of the first round to reach its target,
which held no seal yet.

With `b: {x: 1}`:

| Document | Data | Both engines | The definition before | The definition now |
|---|---|---|---|---|
| `a: close() & $.b`, `c: $.a` | `{"c": {"x": 1, "y": 2}}` | `invalid` | `valid` | `invalid` |
| `a: close() & copy($.b)` | `{"a": {"x": 1, "y": 2}}` | `invalid` | `valid` | `invalid` |
| `a: close() & copy({x: 1}) & {y: 2}` | `{"a": {"x": 1, "y": 2}}` | `valid` | `error` | `valid` |
| `%T = type({m: copy({x: 1})})`, `v: %T` | `{"v": {"m": {"x": 1, "y": 2}}}` | `invalid` | `valid` | `invalid` |
| `a: close() & $.b`, `c: open() & $.a` | `{"c": {"x": 1, "y": 2}}` | `valid` | `valid` | `valid` |

A seal reads a `copy`, `super` or `pref` call as the call's argument
(`Val.argOf` in `spec/Aontu/Alias.lean`), so it takes the keys the
call's value declares, at every level and for a definition's instance
too. Where a path no round has read yet stands at a place a bare
`close()` seals, `Val.atPlace` leaves the directive on the term, and
`Val.settle` applies it where a path's copy of the place is read, as a
seal on the value, so a bare `open()` beside the copy still lifts it.

Rows sv0 on of `test/spec/def-path.tsv` hold the three to it, 30 cases
in the three modes, proved exact for the definition. No other generated
row changed, and neither engine moves.

What is left of the ruling is filed as #1128. Both engines leave a
member open that arrives by a path beneath the sealed place, and a
`match` beside the directive. The definition leaves a call whose value
is a choice unsealed. All three leave a generator beside the directive
open.

### `close()` seals a spread's template

#1103, ruling 105. Both ports. `close(v)` seals every map and list
beneath `v`, and the definition's reader takes a spread's template as
one of those levels. Both engines stopped at it, so a member a template
reached could hold keys the template never declared, and
`close({&: {port: integer}})` and `close({&: close({port: integer})})`
were two documents. A template written as a map or a list is sealed
with the rest now, and the two are one document, with one hash.

| Document | Data | Both engines before | Now, and the definition |
|---|---|---|---|
| `v: close([&: {a: integer}])` | `{"v": [{"a": 1, "b": 2}]}` | `valid` | `invalid` |
| `v: open(close({&: {a: integer}}))` | `{"v": {"k": {"a": 1, "b": 2}}}` | `valid` | `invalid` |
| `v: close({&: {a: integer}, k: {b: 2}})` | `{}` | `incomplete` | `error` |
| `v: *close([&: {a: integer}])` | `{"v": [{"a": 1, "b": 2}]}` | `valid` | `invalid` |
| `v: close([&: open({a: integer})])` | `{"v": [{"a": 1, "b": 2}]}` | `valid` | `valid` |

**A sealed list or map with a template written in place refuses a key
the template lacks now**, in a member the data adds and in one the
value declares. Write the template under `open()`, as the last row
does, to keep its members open. `open()` around the whole value lifts
the value's seal and leaves the template's, as it left a seal the
template wrote itself.

A template that is a name, a path, a meet or a call is left as it is
written, as the definition's reader leaves it. A member that arrives
one of those ways is sealed in both engines, so the two positions part
there, and #1124 asks which way it should go.

Each engine holds the sealed template as a sealed copy of the literal
(`sealTree` in `ts/src/val/SealVal.ts` and in `go/seal.go`), and the
sealed bag meets it again, so the members it already holds meet the
seal too. The parent type of a map or a list keeps a template written
as `close(t)` now, sealed, where both engines read it as `any`
(`superTemplate` in `ts/src/val/SuperFuncVal.ts` and in `go/func.go`):
`v: *[&: close({a: integer})]` took `[{"a": "s"}]`, and refuses it now,
as the definition does.

Rows ct0 on of `test/spec/def-path.tsv` hold the three to it, 49 cases
in the three modes, with `close-seals-a-list-template` on of
`test/spec/seal.tsv` and `vet-close-seals-a-template` on of
`test/spec/vet.tsv` for the spelling with no inner `close`. The row
`self-spread-residue-closed` of the subsume contract is no longer
awaited. No other row changed, generated or hand-written.

One finding is filed with no row: the definition seals a member the
sealed value declares before the template reaches it, so
`close({&: {a: integer}, k: {}})` is an error there and `k: {a:
integer}` in both engines (#1123).

### A list is its own length however it reaches an arm, a pattern or a condition

#1112, ruling 114. Both ports and the definition. A list literal
written as an arm of a disjunction, in a pattern of `match` or in the
condition of `filter` is its own length. A list that reached one of
those places by a name, a path, `open()` or `copy()` read differently
in the three: both engines held it to its own length in an arm and in
a `match` pattern and read it open in a `filter` condition, and the
definition read it open everywhere. It is its own length in all of
them now, as ruling 89 reads a default that reaches a disjunction.

With `%P = [integer]`:

| Document | Both engines before | The definition before | Now, all three |
|---|---|---|---|
| `x: %P \| string` against `{"x": [1, 2]}` | `invalid` | `valid` | `invalid` |
| `match([1, 2], %P, "hit", "miss")` | `"miss"` | `"hit"` | `"miss"` |
| `filter([[1], [1, 2]], %P)` | `[[1], [1, 2]]` | `[[1], [1, 2]]` | `[[1]]` |
| `filter([[1], [1, 2]], [integer] & list)` | `[[1], [1, 2]]` | `[[1]]` | `[[1]]` |

A path, `open([integer])` and `copy([integer])` read as the name does,
and so does a list in a member of a map or an element of a list that
stands there. A list with a spread is any length still, and outside
those places a name is the open list it was: `x: %P` takes `[1, 2]`.

**A `filter` whose condition names a list keeps fewer members now.**
Write the condition with a spread, `[integer, &: any]`, to take longer
lists.

Each engine reads a `filter` condition before it tests the length
(`FilterFuncVal.resolve` in `ts/src/val/FilterFuncVal.ts` and
`filterFunc` in `go/generate.go`), as `match` already read a pattern.
In the definition `Decls.ownLengths` in `spec/Aontu/Verdict.lean`
meets an arm, a pattern or a condition with the lengths its normal
form holds, where it holds a list no reader sealed, and
`Decls.ownLengths_checkableA` keeps the terms ones the checker reads.

Rows ol0 on and om0 on of `test/spec/def-path.tsv` hold the three to
it, 54 cases in the three modes. No other row changed, generated or
hand-written.

One finding is filed with no row: a list shorter than a list arm,
`x: [integer, integer] | string` against `[1]`, is `invalid` in both
engines and `incomplete` in the definition, whether the arm is written
or named (#1121).

### A call reads arms that all hold one value as that value

#1108, ruling 113. Both ports and the definition. Ruling 99 has a call
read a preference alone as its value. A term can also hold several arms
that are all one value, and the three parted on those. Both engines
computed where their meet happened to leave one member, as in
`*1 & *1` and `*1 & (1 | string)`, and waited on a written `*1 | 1`.
The definition waited on all of them. Now a term whose arms all hold
one value is that value for a call, whatever the arms' ranks and
whoever wrote them, and the parent type a lone preference stands for is
no arm.

`x: (…) + 1`, generated:

| Operand | Both engines before | The definition before | Now, all three |
|---|---|---|---|
| `*1 & *1`, `*1 & (1 \| string)`, `(*1 \| string) & *1`, `*1 \| **1` | `2` | waits | `2` |
| `*1 \| 1`, `1 \| *1`, `*1 \| *1` | waits | waits | `2` |
| `(*1 \| integer) & 1`, `(*1 \| 1 \| string) & integer` | waits | waits | `2` |
| `*1 & **1`, `**1 & *1` | waits | waits | `2` |
| `*1 \| integer`, `*1 \| 2`, `**2 & *1` | waits | waits | waits |

The calls on numbers, the folds, `sort` and `join` read the same way.
Those refuse a choice, so `add(*1 | 1, 1)` was an error and is `2`.
`upper` and the other calls on text still refuse a default. Data that
narrows a choice to one value settles it for a call too: with
`p: *1 | integer` and `x: $.p + 1`, `vet` against `{"p": 1}` was
`incomplete` and is `valid`.

Each engine reads an operand in one place, `operandOf` in
`ts/src/val/operand.ts` and `unpref` in `go/op.go`. To tell the parent
type of `*1 & **1` from the alternative a written `*1 | integer`
holds, the ranked meet marks the parent type it leaves beside the
defaults (`parentType`, set in `armsVal` in
`ts/src/val/DisjunctVal.ts` and `go/disjunct.go`), as the definition's
meet marks it. The mark also settles what such a term is as an arm.
Ruling 89 reads a lone default that reaches a disjunction as an arm
with no parent type, and two lone defaults met are the same: over
`p: *1 & **1`, `q: $.p | string` took `{"q": 7}` in both engines and
refuses it now, as the definition did.

In the definition `Val.oneValue` in `spec/Aontu/Verdict.lean` takes
the place of `Val.lonePref`: it reads the values a normal form's arms
hold, through the layers a meet nests (`Val.armValues`), and
`Val.oneValue_checkableA` keeps the terms ones the checker reads.

Rows ov0 on of `test/spec/def-path.tsv` hold the three to it, 70
cases in the three modes. Rows po51 and po66 held the old waiting on
`(*1 | integer) & 1` and moved with the ruling. No other row changed,
generated or hand-written.

Four findings are filed with no row. The definition loses the mark of
a parent type by the order a three-way meet is taken in (#1116), and
marks a written alternative met with a weaker lone default (#1117).
`upper` over a default a meet folds away computes in both engines,
where the definition refuses, and needs a ruling (#1118). `range`
refuses a default as its count in both engines, where the definition
reads it (#1119).

### A preferred arm left alone admits only its value

#1107, ruling 115. Both ports. An arm `*x` of a disjunction is the arm
`x` of rank one, with no parent type, so `*1 | string` refuses `2`.
Where a meet or a dead arm left that arm as the disjunction's only one,
both engines read what was left as a default alone, parent type and
all, so the meet took a value one of its own sides refuses. The
definition kept the arm as an arm, and both engines now do.

`vet` against `{"p": 2}`:

| Schema | Before | Now, as the definition |
|---|---|---|
| `p: (*1 \| string) & integer` | `valid` | `invalid` |
| `p: (*1 \| string) & min(0)` | `valid` | `invalid` |
| `p: *1 \| nil` | `valid` | `invalid` |
| `p: *1 \| **1` | `valid` | `invalid` |
| `p: (*{a: 1} \| string) & map` against `{"p": {"a": 2}}` | `valid` | `invalid` |

A document that relied on the wider reading is refused now, and
`aontu vet` says `empty`. A lone `*1` keeps its parent type, and a call
still reads the arm as its value: `((*1 | string) & integer) + 1` is
`2`.

Each engine hands the surviving preference back with its own value as
its parent type (`armAlone` in `ts/src/val/PrefVal.ts` and
`go/pref.go`), keeping its rank and the records it carries. Rows aa0 on
of `test/spec/def-path.tsv` hold both engines to it, 14 schemas
against 29 data in the three modes. No other row changed, generated or
hand-written.

### A `match` pattern written as a path reads its target where the target stands

#1058, ruling 101. TypeScript and the definition. Ruling 93 reads a
`match`'s scrutinee where its target stands. A pattern written as a
path read differently in the two engines: Go read it where its target
stands, and TypeScript as a copy placed at the `match`, so a `key()` or
a relative path in the target answered at the `match`'s own place. The
definition read it as TypeScript did.

Both now read a pattern as Go does, so a pattern and a scrutinee
written as one path read one value. TypeScript drives a pattern as it
drives the scrutinee (`MatchFuncVal.unify`). In the definition a
pattern is a data position wherever the scrutinee is one, at any depth
of the pattern (`drPairs`, `auPairs` and `usPairs` in
`spec/Aontu/Paths.lean`). A result is still a copy placed where the
`match` stands.

With `src: {w: 1, a: {v: ..w}}` beside `c: {w: 2, d: …}`:

| `d` | TypeScript and the definition before | Now, as Go |
|---|---|---|
| `match({v: 1}, $.src.a, "one", "other")` | `"other"` | `"one"` |
| `match($.src.a, $.src.a, "same", "other")` | `"other"` | `"same"` |
| `match({m: {v: 1}}, {m: $.src.a}, "one", "other")` | an error in TypeScript, no output in the definition | `"one"` |

Rows pp0 on of `test/spec/def-path.tsv` hold both engines to it, eight
documents in the three modes, each against the data both engines
generate and against the data the copy would give, with six rows of
`test/spec/gen-match.tsv`. No other generated row changed.

### The definition reads a list literal in a pattern as its own length

#1070, ruling 103. A list literal written in a pattern of `match`, or
in the condition of `filter`, is sealed to its own length, as one
written as an arm of a disjunction is: a pattern asks which value it
is. Both engines read it so. The definition read the literal open, so
`[]` took every list.

It needed no new rule. The reader carries the reading into the term,
and the convention in `spec/Aontu/Syntax.lean` now names a pattern and
a condition beside an arm. The converter that reads the hand-written
rows as the definition's terms follows it (`armTerm` in
`ts/scripts/defterm.cjs`).

| Document | Before | Now, as both engines |
|---|---|---|
| `x: match([1, 2], [], "hit", "miss")` | `"hit"` | `"miss"` |
| `x: filter([[1], [1, 2]], [])` | `[[1], [1, 2]]` | `[]` |
| `x: filter([[1], [1, 2]], [integer])` | `[[1], [1, 2]]` | `[[1]]` |
| `x: filter([{a: [1, 2]}, {a: [3]}], {a: [integer]})` | both members | `[{"a": [3]}]` |

Six rows of `gen-filter.tsv` and `gen-match.tsv` differed and agree
now. Rows pl0 on of `test/spec/def-path.tsv` hold both engines to it,
22 documents in the three modes, each against the data both engines
generate and against the data an open list would give. The oracle's
printer gives no text to a pattern that holds a list left open with no
spread, since that text would read back sealed. Two cases write such a
list sealed for it, so rows td51 to td53 of `def-trial.tsv` and wt30 to
wt32 of `def-path.tsv` spell it `close([..])`, their verdicts as they
were. No other generated row changed.

The converter also stops dropping a `neq` argument the parser hasn't
read as a value, a path among them. `filter(.l, neq(..lim))` in
`gen-filter.tsv` now agrees. `neq-path-ignores-a-string-spelling` in
`path.tsv` agreed only for want of its argument, and differs now as
its two neighbours do: the definition has no `neq` whose end is a path
value, in the area #474 tracks.

What the ruling doesn't reach is filed as #1112 and wants a ruling. A
list that reaches an arm or a `match` pattern by a name, a path,
`open()` or `copy()` is its own length in both engines and open in the
definition, and `filter` reads such a list open in all three.

### The definition reads a preference under a call as both engines do

#1026, ruling 99: `&` distributes over `|`, and a call reads what is
left. The definition recognised a lone preference by its shape,
`*x | super(x)`, so it read a written `*1 | integer` as one and missed
the preferred arm a meet leaves alone, each the other way round from
both engines. `Val.lonePref` now reads a preference alone as its value:

- a lone `*x`, by the mark the meet puts on the parent type it stands
  for (`Val.isParent`), whatever a meet has narrowed that type to;
- the one preferred arm a meet or a dead arm leaves of a choice.

A preferred arm beside an alternative the document writes is a choice
still, so `+` and `join` wait for the data, and a call on numbers
refuses it.

`vet` against `{}`, in the default mode:

| Document | Before | Now, as both engines |
|---|---|---|
| `x: (*1 \| integer) + 1` | `valid`, `x` is `2` | `incomplete` |
| `x: add(*1 \| integer, 1)` | `valid`, `x` is `2` | `error` |
| `x: ((*1 \| string) & integer) + 1` | `incomplete` | `valid`, `x` is `2` |
| `x: add((*1 \| string) & integer, 1)` | `error` | `valid`, `x` is `2` |
| `p: *1 & min(0)`, `x: $.p + 1` | `incomplete` | `valid`, `x` is `2` |

The third kind of row is one the issue didn't list: a lone preference
whose parent type a meet narrowed, or whose default the data repeats
(`p: *1`, `x: $.p + 1` against `{"p": 1}`), which the shape test also
missed.

Rows po0 on of `test/spec/def-path.tsv` hold both engines to it, 47
documents in the three modes, and no other generated row changed.
`Val.lonePref_checkableA` keeps the terms ones the checker reads.

Two things the probes found stay open. Both engines widen the arm left
alone to its parent type, so `(*1 | string) & integer` takes `2`, which
ruling 89 and the definition refuse (#1107). And where several defaults
of one value are left, `*1 & *1` or `*1 & (1 | string)`, both engines
compute and the definition waits (#1108).
### An error's frame shows a call's arguments as written

Both ports. A fold or a generator whose argument failed was framed
with its driven arguments in TypeScript, `sum(nil)` for
`x: sum(at([1], 5))`, and a generator's in Go too, `each(nil,_)`. Both
now show the arguments as written, `sum(at([1],5))`, as Go showed a
fold's; `err` rows of `test/spec/error.tsv` hold the frame.

### The definition reads `at` under `maybe`, a member's marked fields and `pack`'s template paths

In the definition, decisions 108 to 112. An `at` whose step or data
names nothing is absence under `maybe` anywhere at its top, a side of a
meet, an arm or under a rider, as both engines read
`maybe(at($.m, b) & 2)` (decision 108). A generator hands each member
to its template with the member's own `hide()` and `type()` fields, so
`pack($.m, _, at(_, n))` over `m: {a: {n: hide(p), v: 1}}` keys the
child as `"p"`, as both engines do (decision 110). A relative path in
the template of `pack(d, t, k)` reads where each child lands. A refused
key under `maybe` (decision 109) and a quoted segment such as
`$.p."%a"` (decision 112) needed no change in the definition. Rows am,
mk, kp, rk and qs of `test/spec/def-path.tsv` hold the definition and
both engines to these.

### The definition reads a `filter` in an `emit` body's member, an empty choice under `maybe` and a `pack` key that reads its own output

In the definition, decisions 111, 116 and 117. A `filter` in a member of an
`emit` body reads that member, as both engines read it, so
`body: [{lim: 2, f: filter($.l, ..lim)}]` gives `f: [2]`. A choice under
`maybe` whose arms all name nothing, `maybe($.m.b | $.m.c)` or the same
with `at`, is the empty choice, not absence, as both engines read it.
A relative path in a keyed `pack`'s key reads from the child's place,
so `pack($.xs, _, .n)` waits, `incomplete`, and `..n` reads beside the
call, as both engines read them. A quoted segment at the root,
`$."%a"`, needed no change in the definition (decision 118). Rows ef,
me, kw and qr of `test/spec/def-path.tsv` hold the definition and both
engines to these.

### `range`: a loop driven by a number

A new built-in, in both engines. `range(n)` is the list of the integers
from `0` up to, and not including, `n`, so `each(range($.n), "node-" +
_)` makes one member for each, and `range` with `at` reads a list by
position: a slice, or each member against the one before it. `range(0)`
is `[]`. A count below zero, and a count that is not an integer, are
`func_arg`. The members every `range` of one evaluation makes are
counted against a new budget, `trust.budget.range` (TypeScript) or
`TrustBudget.Range` (Go), 100000 unless a host raises it; past it the
call is refused as `range_budget`, a new code of class `budget`, and the
list is never cut short. Two places are counted apart however their
keys are spelled. Clause 2 of the trust contract gains the
budget. Go's `vet` now reads a trust profile's budgets, as TypeScript's
does. `test/spec/range.tsv` holds both engines to 49 rows,
`test/spec/budget.tsv` pins the budget from both sides, and
`test/spec/comprehension.tsv` gains the `range` spelling beside k30 to
k32, k35 and k36.

The definition holds `range` too (`rangeOf`), without the budget,
which it doesn't model: rows rg0 to rg83 of `test/spec/def-path.tsv`
hold it and both engines to the list, the refusals and the calls
around it.

### The refusal of a bad case range says `resolve`

Both ports (#313, ruling 50). `upper(1, 2)` and `lower(1, 2)`, a range
on a number, were headed "Cannot range values" in TypeScript and
"Cannot resolve value" in Go. TypeScript now says what Go does, and
names the argument alone, as Go does.

### A bound whose argument holds `_` reads the member in a trial

Both ports (ruling 56). `filter($.xs, {a: above(at(_, b))})` kept no
member, and a `match` whose pattern was such a bound never resolved:
the fill of the hole didn't reach the arguments a waiting bound reads.
It now keeps the members whose `a` is above their `b`, as
`above(sum(pick([_], b)))` does. A relative path in the pattern,
`{a: above(.b)}`, still names nothing, as the reference says.

### A list that `pick` or `sort` answers copies into a template

Both ports (ruling 56). `b: pick([$.a], y)` with `a: {x: 1, y: .x}`,
copied whole into a template, `each([1, 2], {v: $.b})`, was `no_path`:
each member read its relative path `.x` again where the copy put it.
A member a fold answers is now a value read, as a reference's copy is,
so the copy generates as the path's list `[$.a.y]` does.

### A `filter` in an `emit` body reads its member

Both ports (ruling 55, the definition's decision 111). A `filter` inside
a member an `emit` body makes now waits for that member, as one in a
member of `pack`, `each`, `apply` or `match` has since #754, so
`{lim: 2, f: filter($.l, ..lim)}` in a body reads the member's `lim`
where it answered `[]`. A `filter` that is itself a body element lands
in the list and splices as before, however it is wrapped: `copy(filter(…))`
or a meet over the filter splices as the filter alone does.

### A quoted path segment is verbatim, whatever it starts with

Both ports (ruling 57, the definition's decision 112). `$.p."%a"` reads
the key `%a`, at any depth and relatively, where TypeScript refused it
as `alias_in_path` and both engines refused it below a further segment,
`$.p.q."%a"` or `$.p."%a".b`. Only the bare `%a` is the alias, and an
alias refused inside a longer path is now `alias_in_path` where it was
`no_path`. `$."%a"` at the root stays refused in both, since that is how
the engines spell the alias itself. Rename allows a new name starting
with `%` below the root, written in quotes; `&` stays refused.

### A string position of `at` is verbatim

Ruling 58, as built: in a list, `at(xs, "-1")` names no position, since
a string is that text and only an integer counts from the end. A new
row holds it under `maybe` beside the integer.

### A refused key of `at` stays an error under `maybe`

Both ports (ruling 53, the definition's decision 109).
`maybe(at(at($.m, true), b))` answered absence: the inner `func_arg`
became a nil that the outer `at` reported as `no_path`, which `maybe`
forgave. Now `at` hands on an error in its data that isn't a missing
reference, so the answer is `func_arg` at any depth and under a meet.
`maybe` forgives a step that names nothing, and missing data, and
nothing else; `maybe(at($.m, $.gone))` stays `no_path`, and so does
`maybe(at(upper($.gone), a))`, whose data is a call, as
`maybe(upper($.gone))` is.

### `model why` lists the value a call answers in Go, as in TypeScript

Go (ruling 64). A path that reads a call's answer, through a
reference, `w: $.x` with `x: upper("q")`, or through another call's
argument, `w: lower($.x)`, listed in TypeScript the value the call
answered, sited at the call, and in Go only the reference or the
outer call. Go now stamps the answer of each call TypeScript stamps
with the call's site and provenance, so `model why`, hover provenance
and the cursor's sites list it in both. Rows of the `at` mode in
`test/spec/cursor.tsv` and a twinned CLI test on `model why` hold both
engines to it.

### The language servers read a relative include from the document's folder

Both servers (ruling 64). An include with a relative path in an open
document was resolved against the server's working directory, so a
client had to start the server where the documents' includes were
relative to. Both servers now resolve it from the document's folder,
which its `file://` URI names, as `aontu` does at the command line, in
every feature that evaluates the document. The include root stays the
workspace root, or the one the initialization options name. A
document under a virtual file set, or whose folder is not on disk,
resolves as before. The TypeScript engine gains the `base` option that
does it, which Go's `NewWithBase` already was, and the functions of
both libraries that take no `uri` take the folder as `base`.

### Go's language server applies a trust profile's budgets

Go (ruling 64). The diagnostics of Go's language server evaluated a
document under the default budgets whatever the trust profile set, so
a small `budget` of passes, depth or trials never tripped there. They
now apply it, as TypeScript's do, and a diagnostic's message fills in
the details of its hint, such as the budget spent, where Go printed
the placeholders. Twinned tests in `ts/test/lsp.test.ts` and
`go/lsp/lsp_test.go` hold both servers to the same diagnostics.

### An include written as a key is refused, not thrown, in TypeScript

TypeScript (ruling 64). An include written as a key, `@"./b.aontu" :
1`, hands `@` the pair's map, and the TypeScript parser threw a
`TypeError` on it, which the CLI printed as an unexpected error. It
is now refused as Go refuses it, `multisource_not_found` with the
message `source not found: ` and no frame, since the map names no
path. Rows of `test/spec/file.tsv` and a twinned full-message test
hold both engines to it, and the cursor rows that used this text as
a parser throw now name it, with a row for a text the parser still
throws on.

### `fmt` and `--canon` refuse a data operand

Both CLIs (ruling 70). `aontu fmt` and the bare command's `--canon`
write aontu source, so each now refuses a `.yaml`, `.yml`, `.toml`,
`.ini`, `.json5`, `.jsonc`, `.jsonic` or `.jsc` operand, which the
operand loader reads as data, with exit 2 and one message naming the
new code `operand_data`, class `parse`. Before, `aontu -c config.yaml`
printed the data's canonical form and `fmt` refused the file without a
code. The bare command still prints the value as JSON, and `fmt` still
formats a generator whose marker lines carry its aontu.

### The definition reads a `key()` in a call's data argument where the target stands

#1064, the rest of ruling 93. A path that is a call's data argument
reads its target where the target stands. The definition read a
relative path in the target so, and still read a `key()` there where
the call stands, since it declares each path once and reads a key where
the declaration is used. A path at such a position is now read as a
second name of its own (`dataName`, by `Val.dataRefs`): in the first
argument of a call that reads data (`Fn.readsData`), in a `filter`'s
source and in a `match`'s scrutinee, at any depth there. That name is
declared as the term at the path with its keys read where the path
lands (`Decls.dataBody`, by `Val.keysIn` from the path's own steps). A
plain path reference stays a copy, and reads the key where the copy
stands (ruling 26).

With `src: {a: {n: key()}}`:

| Document | Before | Now, as both engines |
|---|---|---|
| `xs: each($.src.a, _)` | `["xs"]` | `["a"]` |
| `y: apply($.src.a, _)` | `{"n": "y"}` | `{"n": "a"}` |
| `x: match($.src.a.n, "a", "yes", "no")` | `"no"` | `"yes"` |
| `x: pick([$.src.a], "n")` | `["0"]` | `["a"]` |

Rows dk0 on of `test/spec/def-path.tsv` hold both engines to it, 22
documents in the three modes, and no other generated row changed.
`dataRefs_checkableA` and `keysIn_checkableA` keep the new terms ones
the checker reads. A path in a generator's template is another
question, which both engines and the definition answer differently
(#1105).

### The coverage gate's gaps close in both engines

#939. ADR-103 holds both engines at 100% coverage, and the daily run's
gate has failed each night since 2026-11-22: TypeScript was short by 17
items and Go by 8 blocks. No behaviour changes.

- **Shared rows** reach what no row did, each answered alike by both
  engines:

  | Row | What it reads |
  |---|---|
  | `cursor.tsv` `key-quoted-hash-before-value` | a quoted key that holds `#`, on the line above its value: the `#` starts no comment |
  | `cursor.tsv` `rename-key-of-a-list-with-a-gap` | `a: [1,,2]`: the element left out is no second key under `a:`, so `a` is renamed |
  | `incomplete.tsv` `disjunct-trailing-default` | `a:*1\|`: a bar left dangling leaves the default alone |
  | `gen-filter.tsv` `filter-condition-optional-member-absent` | a member that lacks an optional member of the condition is kept |
  | `gen-filter.tsv` `filter-condition-default-arm-unsettled` | a condition that is a choice with a default, over a member not yet settled |
  | `gen-filter.tsv` `filter-list-pattern-length-inside-a-list`, `-inside-a-map` | a list pattern's length holds inside a list and inside a map |
  | `gen-match.tsv` `match-optional-member-filled`, `-unfilled` | an optional member the scrutinee fills is a member, and an unfilled one is none |
  | `alias.tsv` `alias-export-in-a-template-refused` | an `export` in a spread's template is refused, as a declaration there is |

  Three `verdict` rows in `vet.tsv` hold the two readings of a filter's
  condition against data, and the definition answers each as both
  engines do. It doesn't yet for the two list-length rows, which read
  as the existing rows of that rule do (#1070).
- **Code that cannot run is gone.** In `ts/src/cursor.ts` a value
  always has a site, a bag its alias keys and a site its text, so the
  fallbacks for a missing one are removed, and with them the test for a
  value that has a place and no text, which the parser never makes. In
  `ts/src/lang.ts` an operator always carries its token and a term its
  site, so an operator's result is sited without the fallbacks: four
  million generated sources reached none of them. Go's `sealedMiss`
  reads a map pattern against data that is no map as against an empty
  one.
- **Twin unit tests** hold a `filter` to its answer once the trial
  budget is spent.
- **One Go block carries a marker**: a list's pairing waits until each
  element has decided, so the wait inside it has nothing left to wait
  for.
- `ts/scripts/defterm.cjs` reads a bar left dangling as its one term,
  so the definition answers `a: *1 |` with data as both engines do.

### The definition reads a bag met with its own kind as the bag

#1088. In the definition, a call that reads a bag's members made
nothing of a bag met with its own kind, `list & [1]` or `map & {a: 1}`,
where both engines read the bag. That is the term a call meets where a
spread's template declares a field `list` and the data supplies the
list, so the definition answered `invalid` for data both engines
accept. `each`, `pack`, `emit`, `filter`, the folds, `join`, `pick`,
`sort` and `at` now read the bag, with the kind on either side or met
twice.

| Schema | Data | Before | Now |
|---|---|---|---|
| `items: {&: {tree: list, out: each(.tree, _)}}` | a member whose `out` is its `tree` | `invalid` | `valid` |

So `sum(list & [1, 2])` is `3` in the definition, as in both engines.
Rows kb0 on and sd0 on of `test/spec/def-path.tsv` hold both engines to
it, and no other generated row changed. A recursion through a named
table over a tree the data supplies has no row: the oracle takes a
minute for one mode of the smallest such document, and four for a tree
of three levels. Run by hand, the issue's document answers `valid` for
both trees in the three modes, as both engines do.

### The definition makes a `move` of a member a template keys

#1065. A member whose value a spread's template makes with `key()`
stayed in its source when a `move` took it, where both engines take it
out. The move waited in the reading that places no key, and so was
never counted as made.

| Document | Before | Now |
|---|---|---|
| `src: {&: {n: key()}}`, `src: {a: {}}`, `x: move($.src.a)` | `{"src":{"a":{"n":"a"}},"x":{"n":"x"}}` | `{"src":{},"x":{"n":"x"}}` |

Rows gm0 on of `test/spec/def-gaps.tsv` hold both engines to it. Rows
gr5 to gr8 hold a marked scalar, a type met with its kind and a hidden
choice at the root, each written as `null`.

### The subsume differential reads its rows as the bulk check does

The differential now reads `test/spec/subsume.tsv` through
`ts/scripts/defterm.cjs`, the converter the bulk check uses, and the
Python reader is gone: 199 of the 201 rows are read, where 156 were.
`test/spec/def-subsume-rows.tsv` holds the answers each profile's
contract allows for 127 of them, where it held 90, and both engines'
goldens are among them.

- **A row has an answer only where the order reads it.** The order on
  documents reads a document without its paths, so a row either of whose
  documents writes a path, or is ill-formed once its paths are read, has
  no answer. An instance tells two documents apart only where the
  checker reads both.
- **More rows are told apart.** A specific side that writes a kind
  generates no document, which left the oracle no instance to try. It
  now builds data along the side's structure, and 31 more rows are
  refuted, each by an instance the checker confirms.
- **One row waits on #1103.** `close()` leaves a spread's template
  unsealed in both engines, where the definition's reader seals every
  level, so `self-spread-residue-closed` reads otherwise.

`ts/test/subsume-contract.test.ts` also fails where the committed cases
are not the rows as they read now.
### Rename knows an open file by any spelling of its path

In both engines and both language servers. A rename is refused where
it would edit an included file the client has open with text the rename
has not read. The open document was found by the exact spelling of its
path, so where the client and the include spell one file differently
the rename went ahead, with edits placed by the text on disk. Windows
is such a case: an editor's `D:/m/base.aontu` is the include's
`D:\m\base.aontu`. The two are now compared as paths, and the refusal
names the file as the client spelled it. A file open under more than
one spelling is refused where any of them holds other text.

### A path nested in a relation's template reads where the template lands

Both ports (#1007). An absolute path below the root of a `relate()`
template now reads where the template lands, at the link's target, as
a relative path inside it already did (ruling 50). A template that
names a subtype of the type declaring the relation, such as
`up?: relate({via?: $.t.D})` inside `N` with `D: $.t.N & {k: "d"}`,
was read where it was declared, so it generated or was `unify_cycle`
by the order the document was written in. Every order now generates
the same value. A path that is the whole template is read as before.

### The definition's `filter` reads a preferred disjunction arm by arm

In the definition, a `filter` now takes a child that is a disjunction
preferring an arm when its condition takes each arm. Before, the meet
stacked a rank on the preferred arm, and the child was dropped as no
longer alike. So `filter({a: *1 | 2, b: 2 | *1, c: 1}, *1 | 2)` keeps
all three members, as both engines do since #1083 (#963), and a lone
`*1` under the same condition is dropped, since it admits integers the
condition refuses, as both engines read it since #1086. Rows fq0 to
fq17 of `test/spec/def-path.tsv` and fr0 to fr5 of
`test/spec/def-gen.tsv` hold the definition and both engines to it.

### `at`: the member at a key or a position

A new built-in, in both engines. `at(d, k)` reads what a path step
reads, the member of a map under a key or of a list at a position, and
more keys step further, so `at(d, a, b)` is `at(at(d, a), b)`. Each key
is read as its value, so a template can read a field of its member,
`pack($.svc, at(_, port))`, and look a record up by one,
`at($.teams, at(_, team), email)`. A negative position counts from the
end of a list, so `at(xs, -1)` is the last member. A step that names
nothing is `no_path`, and absence under `maybe`; a key that is neither
a string nor an integer is `func_arg`. A member marked with `hide()` or
`type()` is read as a path reads it. `test/spec/at.tsv` holds both
engines to 105 rows, and `test/spec/comprehension.tsv` gains the `at`
spelling beside each of the eight routes it replaces. The definition
states `at` as `atOf` (`spec/Aontu/Verdict.lean`), and rows at0 to
at287 of `test/spec/def-path.tsv` hold both engines to it.


### The definition leaves out an optional member that writes empty

#1075, in the definition. The definition leaves out an optional member
whose value writes an empty map or list, as where it generates one:
what a value writes decides whether it's empty, as the reference says.
So `m: {a?: [null &
gen({empty: "omit"})]}` writes `{"m": {}}`, where the definition wrote
`{"m": {"a": []}}`. Rows go0 on of `test/spec/def-gaps.tsv`. Both ports
answer every one as the definition does, and neither changes.

### A marked root generates nothing, whatever its kind

**Breaking.** #1078, in both engines. A root marked `hide()` or `type()`
generates nothing, and the command prints `null`, as the reference
states and the definition writes. A map or list root already did. A
scalar root wrote its value: `hide(1)` was `1`. In TypeScript a hidden
root that is a default wrote the default: `hide(*{a: 1} | {b: 2})` was
`{"a": 1}`. Each is now `null`.

### A guide to CUE comprehensions in aontu

Task C8 of the lang refinement plan. A new how-to,
`docs/how-to/map-cue-comprehensions.md`, gives the aontu spelling of
each comprehension idiom in the order a CUE user reaches for it: a list
from each member with `emit` and `filter`, a choice under a condition
with `match`, a local value with `apply`, the keys and values of a map,
a field of the member and a lookup with `at`, and a map keyed by a field
with `pack`'s third argument. Idioms that take helper fields today, an
inner loop that reads the outer member, a grouping, a reversal, a slice
and a loop over a number, are shown as they are written now. It says
where aontu's answer is in another order than CUE's. Every CUE example
quotes `test/cue/`, and every aontu example is the agreed form of a
shared row, run by both engines; `ts/test/cuecorpus.test.ts` holds the
page to that, and `test/spec/comprehension.tsv` gains four rows for it.
The guide for CUE users links the new page for comprehensions. Neither
engine changes.

### A guide for CUE users

Task CG4 of the lang refinement plan. A new how-to,
`docs/how-to/aontu-for-cue-users.md`, takes a CUE user through four
things: the aontu spelling of each CUE form, the text that answers
differently in the two languages, the five CUE forms aontu has none
of with the nearest spelling of each, and the aontu verb for each `cue`
command. Its row for a key pattern gives `keyed`. Every example pair is
a probe of the CUE corpus under `test/cue/`, or for `keyed` a new row of
`test/spec/keyed.tsv`, and `ts/test/cuecorpus.test.ts` holds each fence
and each table row of the page to the corpus. The how-to index gains a
group for readers coming from another language. Neither engine changes.

### The definition leaves a hidden member out of the data a call reads

#1069, in the definition. Data a call reads through a path, the source
of a generator, `filter` or a fold, reads as the output has it, each
member or element a mark of its own leaves out left out
(`Decls.envData` in `spec/Aontu/Alias.lean`). Before, it read the
unmarked copy a plain reference makes, so `join($.m, "-")` over
`m: {a: "keep", b: hide("SECRET")}` leaked `SECRET`. Rows gh0 on of
`test/spec/def-gaps.tsv`. Both ports answer every one as the definition
does, and neither changes.

### `subsume` reads a list literal in a disjunction's arm as its own length

#1071, in both engines. `subsume` reads a list literal in a
disjunction's arm, and the value of a default alone, as `vet` reads
it: sealed at its own length.

| General | Specific | Before | Now |
|---|---|---|---|
| `a: [1] \| [2]` | `a: [1, 5]` | `subsumes` | `does_not_subsume` |
| `a: close([1]) \| close([2])` | `a: [1] \| [2]` | `does_not_subsume` | `subsumes` |
| `a: *[1]` | `a: [1, 5]` | `subsumes` | `does_not_subsume` |

### The definition reads a failed default as a conflict

A lone default whose own value fails, `v: *(1 & 2)`, is a conflict
where it stands, as both ports report it: the meet reads it as its
parent type under the mark `failed` (`Val.failedOf`), which admits what
the preference admits, so the meet's theorem holds as it was, and the
verdict reads the mark as a conflict. An arm that holds one drops, and
a spread's template that holds one refuses each member (#1042). Rows
fd0 on in `test/spec/def-verdict.tsv`, both ports answering as the
definition does.

### The subsume differential

`test/spec/def-subsume-rows.tsv` holds, for each row of
`test/spec/subsume.tsv` whose documents the definition reads, the
answers its profile's contract allows: 97 rows, both ports answering as
the contract allows. `ts/test/subsume-contract.test.ts` and
`go/subsume_contract_test.go` fail where a golden verdict is not one of
them, and where a document reads otherwise than the definition read it.
They found #1071: both ports' `subsume` read a list literal in an arm as
open, where their `vet` reads it as its own length.

### The language servers offer a quick fix that removes a redundant entry

Task LS8, in both servers. `textDocument/codeAction` answers, for every
entry `aontu trim --check` reports that the requested range meets, a
quick fix that deletes every place the document writes the entry, with
its line where it stands alone, else the comma or the blanks beside it;
`codeActionProvider` is advertised with `codeActionKinds: ["quickfix"]`.
It is the one action offered, and it is offered by range alone, since
the servers publish no diagnostic for what trim finds. An entry written
where it cannot be found, or in an included file, or whose text the
document would unify differently without, is not offered. The library
answers are `actionsAt` and `ActionsAt`; a new shared-row mode,
`actions`, holds both ports to one answer in 26 rows of
`test/spec/cursor.tsv`.

### The language servers rename a key and every reference to it

Task LS7, in both servers. `textDocument/rename` renames the key at the
position, or the path up to the segment of a reference there, and the
segment that names it in every reference that reads the path or a path
inside it, as one `WorkspaceEdit` across the open document and the
files it includes under the workspace root. `textDocument/prepareRename`
answers the range and the name, and `renameProvider: { prepareProvider:
true }` is advertised. A key keeps its quotes and a name that is not a
plain name is quoted. The whole rename is refused, with a `-32803`
error that names the site, where no edit of text keeps the document
true: a key a generator makes, a pattern matches, `key()` reads or a
spread's template writes, a path a reference copies where the copy is
written or read, a site in a bundled model, a package or a file outside
the root or unread, an included file open in the client with other
text, a key or reference in a file included at two places, a key
`at()` may read by a key it computes, a key the cursor cannot find, and
a name that needs an escape, does not read back as itself in a
reference, or is taken. A literal key that `at()` steps by is renamed
with the key. The library answers are `renameAt` and `RenameAt`; a new
shared-row mode, `rename`, holds both ports to one answer in 99 rows of
`test/spec/cursor.tsv`.

### The language servers find references and highlight them

Task LS6, in both servers. `textDocument/references` answers, on a key
or a reference, every site that writes the path it names, as go to
definition answers them, where the client asks for the declaration,
then every reference that reads the path, across includes: a reference
in an included file is a location in that file.
`textDocument/documentHighlight` answers the same within the open
document, a site with the kind Write and a reference with the kind
Read. `referencesProvider` and `documentHighlightProvider` are
advertised. A relative reference is read from where it stands, as the
engine reads it, and a reference among a constraint's arguments or
alone in a group is found too. The library answers are `referencesAt`
and `ReferencesAt`; a new shared-row mode, `refs`, holds both ports to
one answer in 34 rows of `test/spec/cursor.tsv`.

### The language servers outline a document's keys

Task LS5, in both servers. `textDocument/documentSymbol` answers the
outline of what the document writes, and `documentSymbolProvider` is
advertised. Each key is a symbol where it is written, so a key written
twice is two, and `a: b: c: 1` nests three; a list's elements are named
by their position, and a spread's template is `&`. A symbol's range
runs from its key to the end of its value and its selection range is
the key, and its kind is the value's: `Object`, `Array`, `String`,
`Number`, `Boolean` or `Null`, and `Variable` for a reference, a call or
anything else.
A key that holds an include is a symbol, the included file's keys are
not, and a declaration is none. The library answers are `symbolsOf`
and `SymbolsOf`; a new shared-row mode, `symbols`, holds both ports to
one answer in 33 rows of `test/spec/cursor.tsv`.

### A `filter` reads a member that is a default alone as its parent type too

Decision 51, in both engines. A member that is a default alone, `*1`,
stands for its value and its parent type, as `vet` reads it, so a
`filter` keeps it only where the condition admits every integer:
`filter({g: *1}, *1 | 2)` is `{}`, where it was `{"g": 1}`, and
`filter({g: *1}, integer)` still keeps `g`.

### A star over a `pref()` call or a path ranks as what it reads as

#970, in both engines. A star written over a term that is itself a
default adds to that default's rank, so `*pref(1)` and `*$.d`, with
`d: *1`, rank as `**1`, as `*(*1)` already did. Before, each engine
ranked such an arm before reading it, so it counted one rank too low.

| Schema | Data | Before | Now |
|---|---|---|---|
| `x: *pref(1) \| *2` | `{"x": 3}` | `error` (`pref_rank_clash`) | `invalid` |
| `d: *1`, `x: *$.d \| *2` | `{"x": 3}` | `error` (`pref_rank_clash`) | `invalid` |
| `x: *pref(1) \| **2` | `{}` | Go read `**1\|**2`, TypeScript `error` | `error` in both |

The canon of the first two is `**1|*2`, and each generates `2`.

### The definition writes a left-out root as `null`

#1075, in the definition. A document whose root carries `hide()` or
`type()` writes `null`, as the reference says and both engines do for a
map or a list root. The definition wrote the root's value. Rows gr0 on
in the new `test/spec/def-gaps.tsv`, which `ts/scripts/defcheck.cjs`'s
gaps fill. Both ports answer every one as the definition does.

### A `match` reads the value its scrutinee generates, and a `filter` each value of a member

**Breaking.** #963, #964 and #965, in both engines.
- **`match`:** where the scrutinee generates a value, the arm is taken
  whose pattern admits that value, as the output writes it.
- **`filter`:** keeps a member each value of which its condition admits,
  reading a disjunction arm by arm (ruling 51).

Before, each engine met the pattern with the scrutinee's term and compared
canons. That read a default, an optional member or a marked member
another way:

| Document | Before | Now |
|---|---|---|
| `t: match(1, *1, "T", "D")` | `"D"` | `"T"` |
| `t: match({x?: string}, {x?: integer}, "T", "D")` | `"D"` | `"T"` |
| `t: match({a: 1, z: type(number)}, close({a: 1}), "T", "D")` | `"D"` | `"T"` |
| `t: match({a: 1, z: type(number)}, {a: 1, z: 5}, "T", "D")` | `"T"` | `"D"` |
| `x: filter({a: *1 \| 2, b: 2 \| *1, c: 1}, *1 \| 2)` | `{"a": 1}` | `{"a": 1, "b": 1, "c": 1}` |

A list literal in a pattern still reads as sealed to its own length,
so `match([1, 2], [], …)` takes no arm, pending #1070.

### The definition waits on a call inside `contains`, `rest`, `len` and a starred branch

Ruling 91 (#977), in the definition, after both engines moved in
#1060. A call still waiting for an operand, `integer + 1`, makes
`contains`, `rest`, `len` and a starred branch of `nof` wait with it,
so `vet` says `incomplete`, and `valid` under `--partial`, where the
definition said `invalid`. Rows wx0 to wx44 of `test/spec/def-path.tsv`
hold the definition and both engines to the nine documents of #977 and
to the same forms over a value that doesn't wait.

### A default written twice admits only its value

**Breaking.** #971, in both engines. Two defaults of one rank that agree
fold into the default and the value at rank 0, as `foldArms` in the
definition folds them, so the disjunction admits that value and nothing
wider. Before, the fold left the default alone, and a default alone
admits its parent type.

| Schema | Data | Before | Now |
|---|---|---|---|
| `x: *1 \| *1` | `{"x": 3}` | `valid` | `invalid` |
| `d: *1`, `x: $.d \| *1` | `{"x": 3}` | `valid` | `invalid` |

Defaults of one rank that meet fold the same way, keeping the arms as
written: `*{x:1} | *{y:2}` is `*{"x":1,"y":2}|{"x":1}|{"y":2}`.

The canon of such a disjunction follows the definition's normal form:
`x: *1 | *1` is `*1|1`, where it was `*1`, so its hash changes. What it
generates doesn't.

### `format()` reads base64, base64url and hex

Task BT2 of the lang refinement plan, in both engines. The three
encodings of `encode` are names `format()` reads, each a grammar of
RFC 4648 committed under `grammar/format/`, so `format(base64)` admits
the text `encode(s, base64)` writes.

```aontu
token: format(base64url) & encode("hello", base64url)
bytes: format(hex) & "FF"
```

They answer `"aGVsbG8"` and `"FF"`.

- `base64` is padded to a multiple of four characters, `base64url` has
  no padding, and `hex` is an even number of digits in either case.
  Each admits the empty string.
- Each refuses what `decode` refuses, a last character that holds bits
  beyond its bytes among it, but for one difference: a format reads no
  bytes, so it admits text whose bytes are not UTF-8.
- JSON Schema defines none of the three. The import asserts a `format`
  of those names only with `--format-grammar`, as before, and the
  export writes one as `x-aontu-format`, which the import reads back.
- The hint of `format_unknown` lists the three.

`test/spec/format.tsv` holds both engines to 60 more rows, each answer
agreed by both, `test/spec/jsonschema.tsv` to two and
`test/spec/jsonschema-import.tsv` to three.

### The language servers find references and highlight them

Task LS6, in both servers. `textDocument/references` answers, on a key
or a reference, every site that writes the path it names, as go to
definition answers them, where the client asks for the declaration,
then every reference that reads the path, across includes: a reference
in an included file is a location in that file, ranged by its span as
written there.
`textDocument/documentHighlight` answers the same within the open
document, a site with the kind Write and a reference with the kind
Read. `referencesProvider` and `documentHighlightProvider` are
advertised. A relative reference is read from where it stands, as the
engine reads it, and a reference among a constraint's arguments or
alone in a group is found too. The library answers are `referencesAt`
and `ReferencesAt`; a new shared-row mode, `refs`, holds both ports to
one answer in 37 rows of `test/spec/cursor.tsv`.

### The language servers outline a document's keys

Task LS5, in both servers. `textDocument/documentSymbol` answers the
outline of what the document writes, and `documentSymbolProvider` is
advertised. Each key is a symbol where it is written, so a key written
twice is two, and `a: b: c: 1` nests three; a list's elements are named
by their position, and a spread's template is `&`. A symbol's range
runs from its key to the end of its value and its selection range is
the key, and its kind is the value's: `Object`, `Array`, `String`,
`Number`, `Boolean` or `Null`, and `Variable` for a reference, a call or
anything else.
A key that holds an include is a symbol, the included file's keys are
not, and a declaration is none. The library answers are `symbolsOf`
and `SymbolsOf`; a new shared-row mode, `symbols`, holds both ports to
one answer in 33 rows of `test/spec/cursor.tsv`.

### A verb reads a data file operand by its extension

Option E of `sketch/IO-FORMATS.0.md`, in both CLIs. A document operand
is read by the table an include uses: `aontu config.yaml` prints the
YAML file's value, and `aontu vet schema.aontu data.toml` vets the
TOML as data, where both read the file as aontu source before. A
`.yaml`, `.yml`, `.toml`, `.ini`, `.jsonc`, `.json5`, `.jsonic` or
`.jsc` operand is data in that format; `.json`, `.jsonld`, `.aontu`,
`.txt` and every other extension stay aontu source, so a `.json`
operand keeps its exact numbers. A data file that doesn't parse is
refused at the operand, framed in that file. The bare command, `vet`,
`subsume`, `trim`, `relations`, `reaches`, `view`, `jsonschema`,
`hash`, `model get`, `model why`, `allow` and `agentsmd` read so, and
the other verbs as before. The engines gain the option that does it,
`readByExtension` in TypeScript and `ReadByExtension` in Go, with
`VetOptions` and `SubsumeOptions` carrying it in Go. Go's frame of a
syntax error past a file's last newline now puts the caret where
TypeScript puts it.

### `pack`: a key for each child

`pack(d, t, k)` takes an optional third argument, in both engines. Each
member's child stands under the key `k` answers for that member, in
place of the member's own key or text, so a list of records is keyed by
a field, `pack($.xs, _, at(_, name))`, or by two joined,
`pack($.xs, at(_, port), at(_, ns) + "/" + at(_, name))`. `k` is read
once for each member, with `_` the member and `key(0)` its own key or
position, and a relative path in it does not name a field of the
member. The template is read at the child's place, as before, and
children whose keys collide unify. A key that is not a string is
`pack_key`, whose hint now says so; the absence `maybe` makes of a
missing field is not a key either. With `k`, a list's members need not
be strings. A call of `pack` with three arguments was `func_arity`, and
is now this. `test/spec/gen-pack-key.tsv` holds both engines to 45
rows, and `test/spec/comprehension.tsv` gains the keyed spelling beside
each of the six routes it replaces. The definition
reads the third argument too (`resolveD` in `spec/Aontu/Verdict.lean`),
and rows pk0 to pk107 of `test/spec/def-path.tsv` hold both engines to
it.

### `at`: the member at a key or a position

A new built-in, in both engines. `at(d, k)` reads what a path step
reads, the member of a map under a key or of a list at a position, and
more keys step further, so `at(d, a, b)` is `at(at(d, a), b)`. Each key
is read as its value, so a template can read a field of its member,
`pack($.svc, at(_, port))`, and look a record up by one,
`at($.teams, at(_, team), email)`. A negative position counts from the
end of a list, so `at(xs, -1)` is the last member. A step that names
nothing is `no_path`, and absence under `maybe`; a key that is neither
a string nor an integer is `func_arg`. A member marked with `hide()` or
`type()` is read as a path reads it. `test/spec/at.tsv` holds both
engines to 115 rows, and `test/spec/comprehension.tsv` gains the `at`
spelling beside each of the eight routes it replaces.


### A how-to on carrying binary data

`docs/how-to/carry-binary-data.md` carries bytes through a JSON
document as base64, base64url or hex text with `encode` and `decode`,
keeps bytes that are not UTF-8 in their encoded form, and bounds the
numbers of a binary record with the sized names of `aontu:num`.

### The sized numbers, as the bundled model `aontu:num`

In both engines. `@"aontu:num"` names the integer types CUE builds in
and `Float32` under `$.aontu.Num`: `Int8`, `Int16`, `Int32`, `Int64`,
`Int128`, `Uint8`, `Uint16`, `Uint32`, `Uint64`, `Uint128` and
`Float32`, each a `type()`, so naming one neither generates it nor asks
the document to fill it. The 64-bit and 128-bit names admit a
`biginteger`, with exact bounds, and `Float32` bounds a number's
magnitude by the largest finite float32. There is no keyword: a bare
`int8` is still the string `"int8"`, and each name is an ordinary value
a project narrows. A name the scheme does not serve is refused naming
seven models. Rows in the new `test/spec/num.tsv`.

### A frame under a site in a built-in model shows the model's text

#658, in TypeScript. A refusal sited in a built-in model, such as
`aontu:system:11:29` when a document narrows
`$.aontu.System.Service`'s `kind`, frames the lines of that model, as
Go does. TypeScript framed the lines of the entry document at the same
row and column. The message is now byte-identical in both engines, and
a full-message twin test in each port holds it.

### A `filter` in a member a generator makes reads the member

#754, in both engines. A `filter` whose condition holds a path, and
which stands in a member that `pack`, `each`, `apply` or `match`
makes, now reads the member as the same `filter` in a written
member does. Before, it was tried before the member was in place, read
nothing, and kept nothing, with no error. Rows `filter-in-*` of
`test/spec/gen-filter.tsv` hold both engines to it.

| Document, with `l: [1, 2, 3]` | Was | Now |
|---|---|---|
| `p: pack(["x"], {lim: 2, f: filter($.l, ..lim)})` | `p.x.f` is `[]` | `[2]` |
| `p: each(["x"], {lim: 2, f: filter($.l, ..lim)})` | `p[0].f` is `[]` | `[2]` |
| `p: pack(["x"], {lim: 2, f: filter($.l, $.p.x.lim)})` | `p.x.f` is `[]` | `[2]` |
| `p: pack(["x"], {lim: 2, f: filter($.l, min(..lim))})` | `p.x.f` is `[]` | `[2, 3]` |

### A fold copied before it answers reads its data where the data stands

In TypeScript, a fold that a reference copied before it answered never
answered where its data held a relative read: with `a: {x: 1, y: .x}`,
`b: pick([$.a], y)` and `c: $.b`, `b` and `c` stayed residues where Go
answers `[1]`. `sum`, `least`, `greatest`, `pick`, `sort`, `join` and
`at` each now keep the arguments they were written with while they
wait, as Go's do. Rows in `test/spec/agg.tsv`, `gen-join.tsv` and
`sort.tsv` hold both engines to it.


### The definition reads a call's data argument where its target stands

Ruling 93 (#1012), in the definition. A path that is data a call
reads, the source of `each`, `pack`, `apply` or `filter`, the bag of a
fold or `sort`, the list `pick` and `join` read, or a `match`'s
scrutinee, now reads its target where the target stands, as both
engines already read it, and no longer as a copy placed at the call.
With `src: {w: 1, a: {v: ..w}}` and `c: {w: 2, d: each($.src.a, _)}`,
`c.d` is `[1]`. A `key()` in such a target still reads where the call
stands in the definition (#1064). Rows dx0 to dx89 of
`test/spec/def-path.tsv` hold the definition and both engines to it.
Neither engine changes.

### The definition writes the output option `custom`

`gen(spec)` writes every output option in the definition now, `custom`
among them. The reader holds the expression quoted in the record
(`spec/Aontu/Quote.lean`), so the record rides, unifies and is held to
its type as any other, and two records meet only where their
expressions are one. `spec/Aontu/Writing.lean` evaluates it after the
record's other options, as `apply()` evaluates one, in the document
`out: apply(d, e)`, its hole bound to what the value writes read as
data. Rows cw0 on in the new `test/spec/def-custom.tsv`, and rows anc0
on in `test/spec/def-path.tsv` for `vet`, which reads the expression as
any option; both ports answer every one as the definition does.

### An error under a spread's template names the member

#1018, in both engines. An error inside a member that a `&:` template
constrains names the member, where it named the list or map that holds
it: Go always, and TypeScript where two list spreads met.

| Document | Was | Now |
|---|---|---|
| `x: { h: [&: { s: "a" \| "b" }] } & { h: [ {} ] }` | `$.x.h.s` in Go | `$.x.h.0.s` |
| `x: { h: [&: { at: string }] } & { h: [&: { s: "a" \| "b" }] } & { h: [ { at: "z" } ] }` | `$.x.h.s` | `$.x.h.0.s` |
| `x: { h: { &: { s: "a" \| "b" } } } & { h: { k: {} } }` | `$.x.h.s` in Go | `$.x.h.k.s` |

### A declaration in a spread's template is refused

**Breaking.** #1032, in both engines. A declaration sits at the root of
the document, so one in a spread's template, `m: { &: { %n = 1, v: %n } }`,
or in a source loaded as one, `m: { &: @"./s.aontu" }`, is refused with
`alias_not_toplevel` at the map or list that holds the template, as
`x: { %n = 1 }` already was. Before, TypeScript's `vet` passed such a
document, Go's answered `error`, and generation failed with `no_path`
at a path each engine spelled differently.

### The definition reads a path that leaves a link's template where the link is written

A path in a link's template that climbs past the template, as `..k`
does in `relate({v: ..k})`, now reads in the definition where the
document writes the link, as both engines already read it, and no longer
from the link's target. With `k: 7`, `x: {k: 3, n: relate({v: ..k}) &
path($.out)}` and `out: {}`, the link sends `v: 3`. A path that stays
inside the template still reads at the target. Rows lc0 to lc50 of
`test/spec/def-path.tsv` hold the definition and both engines to it.
Neither engine changes.

### `subsume` compares a spread template that is a name

Both ports. A spread's template that is a name, `kids?: [&: %R]`, is
compared as the definition it names, so two recursions of one shape
under different names answer `subsumes` where a spread stands between
the recursion and its body, as they already did through a key (#1017).
A template whose definition, as written, holds `key()` or a path still
answers `undecided` with `sub_path_dependent_spread`.

### `view`, `reaches` and `graph` read a default's edges

Both ports, as ruled on 27 November (decision 94, #1029). The link
graph that `aontu view`, `aontu reaches` and the library's `graph` read
now holds the edges generation writes. A default's links are edges,
alone (`*[path($.b)]`, `pref(...)`) or as the preferred arm of a
disjunction, and the arms generation doesn't take are neither edges
nor in `view`'s loss report. Before, a link under a preference was read
by none of them and reported by nothing, though `aontu relations` and
generation counted it. A disjunction with no preferred arm is
unchanged: its links are undecided, and `view` reports them as
`edges_in_disjunct`.

### A call that waits, inside `contains`, `rest`, `len`, a starred branch or a spread's template, waits

**Breaking.** Ruling 91 (#977), in both engines. A call still waiting
for an operand, such as `integer + 1`, neither admits nor refuses, so a
trial or a size that tries one waits with it, as `nof`, `must`, `when`
and `match` already did (#432). Each of these was answered before:

| Schema | Data | Before | Now |
|---|---|---|---|
| `v: contains(integer + 1)` | `v: [5]` | `valid` | `incomplete` |
| `v: rest(integer + 1)` | `v: [5]` | `valid` | `incomplete` |
| `v: len(integer + 1)` | `v: [1, 2]` | `valid` | `incomplete` |
| `v: nof(0, *(integer + 1))` | `v: 5` | `valid` | `incomplete` |
| `v: {&: integer + 1}` | `v: {a: 5}` | `invalid` | `incomplete` |

Under `--partial` each is `valid`. A scalar met with an operation still
to decide now hands the meet to the operation, so a spread's template
that computes meets its members: `v: {&: 1 + 1} & {a: 2}` was a
`scalar_kind` error and is now `{"a": 2}`. Where the data refuses what
such a template computes, the finding names the computed value, which
has no site, as any computed value: `url: "https://" + .name` against
`"http://web.example"` is `scalar_value`, with `"https://web.example"`,
where it was `scalar_kind`, with `"https://"+.name` at the template.

### The oracle builds one module per area

`spec/Oracle.lean` keeps only `main`. Its cases moved to one module per
area under `spec/Oracle/`, with the helpers and printers they share in
`spec/Oracle/Base.lean`, so that a change to one area rebuilds that
module alone. Every generated file is unchanged.

### The language servers complete keys and the members of a path

Task LS3, in both servers.

- **At a key**, completion offers the keys the map there takes once the
  document has unified and that it has not written: the fields of a
  type it meets, and what a spread's template declares. Each comes
  with its value's canon, and an optional key says so.
- **After a dot in a reference**, it offers the members of the path the
  reference has reached, as the engine resolves it: a map's keys or a
  list's positions, across includes. One dot reads the map or list that
  holds the value being written, the maps a key chain such as `b: c:`
  writes included, each more dot one level up. A dot is now a trigger
  character, and one that begins no path offers nothing.

| `S: type({ port: integer, tier?: string })` then, the cursor at `¦` | completion offers |
|---|---|
| `api: $.S & { ¦ }` | `port`, *integer*; `tier`, *string (optional)* |
| `x: $.S.¦` | `port`, `tier` |

Both read the document with the word being typed taken out, the
reference being typed standing as `any`, and every bracket left open
closed, and read the reference itself with the parser. Elsewhere
completion offers the general list as before. A key that `aontu fmt`
would not write bare is inserted as the canon writes a string, and so
is a path's segment that would read as a value: `_`, `true`, `false`,
`null`, or `nil`. A new shared-row mode, `members`, holds both ports to
one answer, in 79 rows of `test/spec/cursor.tsv`.

A document the TypeScript parser throws on, rather than refusing,
such as an include written as a key (`@"./b.aontu" : 1`), no longer
takes the server down when the cursor reads it: hover, definition and
completion answer nothing there, as Go's do.

### The language servers answer hover and go to definition on a key and on a reference

Task LS2, in both servers.

- **Hover** on a key shows what unified at its path, a map or a list as
  much as a scalar, and on a reference what stands at the path it
  reads.
- **Go to definition** on a key answers every site that writes its
  path, and on a reference every site that writes the path it reads:
  the sites `aontu model why` prints, a site in an included file being
  a location in that file. An alias name still goes to where the file
  binds it.

| `base: { port: 8080 }` then `db: { port: $.base.port }` | hover | definition |
|---|---|---|
| on the key `base` | `{"port":8080}`, *map* | `{` on line 1 |
| on the reference `$.base.port` | `8080`, *integer* | `8080` on line 1 |

The kind under a hover is one word, the same in both servers. They
differed on seven shapes: `null` and a `path(...)` value, which
TypeScript called *scalar*; a recursive position, which Go called
*value* (#859); a disjunction with a default and one without, which Go
showed as its first member; and two errors whose span ran past the end
of their line, differently in each port. Each now stops at the end of
the line.

A value that an include loads is sited in its own file in both ports,
as ruling 50 of the plan reads the API reference (#845). TypeScript
sited it at the `@` in the including file, or at a `(` around the
include, and Go sited a map from an included file at the right row
and column of the wrong file. The key an include stands under is still
found, from where the include is written. A conflict between a value
an included file wrote and one the document wrote is now placed at the
document's operand in both servers, and an error in the value an
include loads, with no operand in the document, at the include's `@`.
Go had placed both at the included file's row and column, read in the
document, and TypeScript would have with the siting fixed.

Go's hovers now evaluate under the caller's budgets, as TypeScript's
do: under a trials budget, Go showed a value where TypeScript showed
the refusal. And a definition in a file on a Windows network share is
a `file://host/share/…` URI.

Two new shared-row modes, `describe` and `define`, hold both ports to
one answer, in 99 new rows of `test/spec/cursor.tsv`, 26 of them across
includes.

### Three readings of the output annotation the definition missed

The definition now reads three cases of `gen` as both engines do. An
annotation inside a call's argument that its value doesn't take, or two
that disagree, is the schema's error, as `upper("a" & gen({ keys:"camel" }))`
is, and so is one in `gen`'s own argument. A lone default whose own
value's records disagree is an error at its place. And `gen(nil)` is the
written `nil` it's given, so `note?: gen(nil)` leaves `note` out:

```aontu
note?: gen(nil)
name: "ada" & gen({ case:"upper" })
```

```json
{"name":"ADA"}
```

81 rows of `test/spec/def-path.tsv`, an570 on, hold both engines to it.
No engine changes.

### The definition writes what the output options say

What a document writes under its output annotations was stated for a
number alone. The definition now writes every option but `custom`, as
both engines do: a boolean as a number or its name, a string in a
case, an address in a form, a map's keys in a style, and a value
written empty left out under `empty: "omit"`.

```aontu
order: {
  orderId: 7 & gen({ as:"string" })
  note: "" & gen({ empty:"omit" })
  status: "open" & gen({ case:"upper" })
  self: path(.orderId) & gen("pointer")
} & gen({ keys:"snake" })
```

```json
{"order":{"order_id":"7","self":"/order/orderId","status":"OPEN"}}
```

`spec/Aontu/Writing.lean` states it, with the proof that a term with no
annotation writes what it generates, and 162 rows of
`test/spec/def-gen.tsv`, wa0 on, hold both engines to it. No engine
changes. `custom`, an expression, waits.

### The definition reads the output annotation

`gen(r)` was the one built-in function the definition held no rule for.
It now reads the annotation as `any` carrying its record, holds each
value to the standard options of its type, and unifies two records on
one value as maps, as both engines do. `vet` reads no option, only that
the value's type takes the record:

```aontu
price: gen({ places:2 })
```

| `aontu vet` | against `price: 9.5` | against `price: "free"` |
|---|---|---|
| Both engines | `valid` | `invalid` |
| The definition, now | `valid` | `invalid` |

`spec/Aontu/Annotation.lean` states it, and 570 rows of
`test/spec/def-path.tsv`, an0 on, hold both engines to it. `spec/forms.tsv`
gains `gen`, and `encode` and `decode`, which it lacked. No engine
changes. What an option writes stays stated for a number alone.

### Go: `vet --no-fill` reads a map's keys as the document writes them

Under `--no-fill`, `vet` compares the data with what the schema
generates. Go made that comparison with the output options applied, so
a key that `gen({keys: …})` writes in another style read as a member
the data lacked. TypeScript compared the value, as the suite says `vet`
does.

```aontu
o: map & gen({keys: "snake"})
```

| `aontu vet --no-fill` against `{"o": {"aB": 1}}` | |
|---|---|
| TypeScript | `valid` |
| Go, before | `incomplete`, `vet_filled` at `$.o.a_b` |
| Go, now | `valid` |

Seven rows of `test/spec/annotation-gen.tsv` hold both engines to it:
a styled key on a kind, on a typed map, in a map's spread and in a
list's, a member the schema still fills, and `as` and `empty` under the
same flag, which already agreed. Go only. Fixes #1035.

### The definition loads a source that declares a name only at the root

A declaration stands only at the root of a document, and both engines
read a source in place. So a source that declares a name, loaded under
a key, lands its declaration where none may stand, and both engines
refuse it there as `alias_not_toplevel`. The definition read such a
load as it reads one at the root.

```aontu
server: @"./unit.aontu"
```

With `%port = 8080` and `listen: %port` in `unit.aontu`:

| | `aontu vet` against `{}` |
|---|---|
| Both engines | `error` |
| The definition, before | `valid` |
| The definition, now | `error` |

`Decls.readLoad` in `spec/Aontu/Paths.lean` reads a plain load below
the root of a source that brings a declaration as `nil`, a conflict
where it stands. So it is the schema's error under a key, required or
optional, in a list and in a declaration's body, and in a disjunction
it fails its arm alone: `server: @"./unit.aontu" | "none"` generates
`{"server": "none"}`.

- **A source brings a declaration** (`Decls.brings`) where it declares
  a name, writes a destructure at its top, or plainly loads at its top
  a source that brings one.
- **A term stands at a root** where it is the schema, a source's term
  loaded plainly at a root, or one a destructure takes. A destructure
  takes the names where it stands, so `x: { %a } = @"./f.aontu"` loads
  under a key as before.
- **A source that declares nothing** loads anywhere, as before.

54 rows, lu0 to lu53 of `test/spec/def-path.tsv`, from 18 documents
proved in `spec/Oracle.lean`, with one new fixture,
`test/spec/files/alias_keys_u.aontu`. Both engines answer every one as
the definition does, and no earlier row moves. No engine changes.

Found on the way, in the engines: #1032, a declaration inside a
spread's template, where TypeScript's `vet` answers `valid` for a
document that doesn't generate and Go's answers `error`; and a load
after `*`, which loses its preference as a literal map does, added to
#349.

### The definition says what the graph atoms ask

`acyclic()` and `inverse(k)` were the last built-in constraints the
definition read and didn't judge: a document whose graph breaks one
read as it would without the atom. `spec/Aontu/Graph.lean` states the
rule, and the definition's verdict now refuses what both engines
refuse.

```aontu
a: dependsOn: relate() & acyclic() & [path($.b)]
b: dependsOn: relate() & [path($.a)]
```

| `aontu vet` against `{}` | default | `--no-fill` | `--partial` |
|---|---|---|---|
| Both engines | `invalid` | `incomplete` | `invalid` |
| The definition, before | `valid` | `incomplete` | `valid` |
| The definition, now | `invalid` | `incomplete` | `invalid` |

- **An edge** is an address a relation holds, from the node that holds
  the relation's field to the node the address names, each node by the
  text of its place (`Edge`, `edgeOf`, `Val.edges`).
- **A declaration** is an atom with the key it is met at, where that
  key is a name, and it holds for every edge of that key
  (`Val.graphDecls`).
- **Both are read from the normal form generation writes from**,
  within the arms of a disjunction the rank rule picks, as a link's
  template is. So a default's edges are edges, as ruling 72 asks.
- **`Holds`** says what each atom asks: no cycle in its relation
  (`Cyclic`, a node that reaches itself), or a mirror of each of its
  edges under `k`. `cyclicB_iff` proves the cycle check exact, with
  the closure the alias-cycle rule already proves.
- **`vetG`** is the verdict: `vetP`'s, and `invalid` where `vetP`
  answers `valid`, the document generates and its graph breaks an
  atom. A document that waits has no graph to judge, as ruling 73
  asks. `vetG_iff` makes it the definition's own. **`outputG`** is the
  output: nothing, where the graph breaks an atom.

153 rows, gj0 to gj152 of `test/spec/def-path.tsv`, from 51 documents
proved in `spec/Oracle.lean`. Both engines answer every one as the
definition does, no earlier row moves, and the ledger stays empty. No
engine changes.

The three theorems the pages name rest on `propext` and `Quot.sound`
alone, and the axiom gate holds them to it.

One shape has no row: a relation in a spread's template, with its
members, which the definition evaluates too slowly to prove here. Both
engines refuse such a document, `default-edge-from-a-spread` in
`test/spec/relation.tsv`, and what the definition answers for it is
unchecked.

### `encode` and `decode`: base64, base64url and hex

Task BT1 of the lang refinement plan, in both engines. Two built-ins
convert text: `encode(s, name)` writes a string's UTF-8 bytes in a
named encoding, and `decode(t, name)` reads the string back.

```aontu
text: encode("hello", base64)
back: decode("aGVsbG8=", base64)
code: encode("k", hex)
```

They answer `"aGVsbG8="`, `"hello"` and `"6b"`.

- `base64` is RFC 4648 with its padding, `base64url` is its URL-safe
  alphabet with no padding, and `hex` is lowercase.
- `decode` reads the text `encode` writes and no other spelling of the
  same bytes: no missing or misplaced padding, no line break, no last
  character that holds bits beyond its bytes. `hex` is read in either
  case. Each engine spells the encodings out itself, so no host
  library decides what a text decodes to.
- `decode` refuses text whose bytes are not UTF-8, since a string
  holds characters.
- Two codes are registered, both of class `parse`: `encode_name` for a
  name that is no encoding, and `decode_malformed` for text that does
  not decode.

`test/spec/encode.tsv` holds both engines to 98 rows, each answer
agreed by both. The definition states the encodings in
`spec/Aontu/Text.lean`, and rows ec0 on of `test/spec/def-call.tsv`
are generated from it.

### The graph atoms judge the edges generation writes

#878. Both engines read `acyclic()` and `inverse(k)` on the value
evaluation ends with, before generation takes a default. So a document
generated a graph that breaks its own atom:

```aontu
a: { dependsOn: relate() & acyclic() & (*[path($.b)] | []) }
b: { dependsOn: relate() & [path($.a)] }
```

| | `aontu` | `aontu relations` | `aontu vet` against `{}` |
|---|---|---|---|
| Both engines, before | the cycle a → b → a | `pass` | `valid` |
| Both engines, now | `relation_cycle` | `fail` | `invalid` |

**A verdict changes**, as ruling 72 asks: the atoms judge the edges
generation writes, defaults taken. The relation checks read the value
as generation writes it (`writtenOf` in `ts/src/graph.ts` and
`go/graph.go`):

- A default's edges are edges, and an atom in a default declares: a
  lone `*x`, `pref(x)`, the default among several arms, the lowest
  rank where more than one stands, one default inside another.
- An arm generation doesn't take brings no edge and no declaration.
- **A refusal goes away too.** A mirror that a default writes is found:
  `b: { usedBy: relate() & (*[path($.a)] | []) }` beside
  `inverse(usedBy)` was refused as `relation_inverse_missing` though
  the document generation would write held the mirror. It generates
  now.
- Arms that prefer nothing generate only where they write alike, and
  then each is read. `close([path($.b)]) | [path($.b)]` closed a cycle
  that nothing judged.

One answer of `aontu relations` moves with it. `x: {n: acyclic()} | 1`
beside a cycle under `n` answered `pass`, the atom read by nothing. The
atom is read now, so the verb asks generation first, and the answer is
`error` with `disjunct_no_gen`, as for any document that can't be
generated. Generation and `vet` answer as before.

`reaches`, `view` and the library's `graph` are unchanged and count no
link under a disjunction. Whether they should read the generated edges
too is #1029, which also holds a fault found on the way: they miss a
lone default's edge and `view` reports no loss for it.

TypeScript only: the value walker reads into a preference's value, as
Go's does, so a finding sited inside a default carries its file where
`vet` is called with no paths.

52 more rows in `test/spec/relation.tsv`, 53 new and one replaced: 26
for `aontu relations`, 6 for generation, 18 for `vet`'s verdict in its
three modes and 3 for its whole report. Among them is the row #1028
promised, a graph judged beside a deprecation.

### `vet` judges the graph atoms of a document that generates

#491. A document whose graph breaks `acyclic()` or `inverse(k)` was
`valid` under `vet` in both engines, while both refused to generate it:

```aontu
a: { dependsOn: relate() & acyclic() & [path($.b)] }
b: { dependsOn: relate() & [path($.a)] }
```

| `aontu vet` against `{}` | default | `--no-fill` | `--partial` |
|---|---|---|---|
| Both engines, before | `valid` | `incomplete` | `valid` |
| Both engines, now | `invalid` | `incomplete` | `invalid` |

**A verdict changes.** `vet` now reads the verdict generation gives, as
ruling 73 asks: the finding is generation's own, `relation_cycle` or
`relation_inverse_missing`, class `conflict`, at the offending edge,
and the exit code is 1. The library's `vet` answers the same, and so
does the MCP server's `vet` tool, which calls it. Both ports.

`vet` judges the graph only where the document generates:

- A document that waits isn't judged, so beside an unfilled
  `n: integer` the same cycle is `incomplete`, and `--partial` passes
  it. Once the data gives `n`, it's `invalid`.
- A document the data already refuses isn't judged either: the
  refusal is the report, and the graph adds nothing to it.
- Under `--no-fill`, JSON data carries none of the schema's edges, so
  the verdict stays `incomplete`. A data document written in aontu that
  writes the edges itself is judged in every mode.
- Under `--at` no graph is judged: the graph belongs to the whole
  document.

48 rows in `test/spec/relation.tsv` hold both engines to it, 45 for the
verdict in its three modes and 3 for the whole report.

The definition has no rule yet for what the atoms ask, and neither
engine judges an edge only a default brings (#878).

### A call reads a choice settled to one arm as that arm, in the definition

#1023. A disjunction that a meet narrows to one arm is that arm in both
engines, wherever it is read. The definition's normal form keeps it as a
disjunction of one arm, and a call didn't read through it:

```aontu
p: (integer|string) & 1
x: .p + 1
up: upper((integer|string) & "a")
```

| | `x` | `up` |
|---|---|---|
| Both engines | `2` | `"A"` |
| The definition, before | waits | an `error` |
| The definition, now | `2` | `"A"` |

A call that reads values now takes each argument through
`Decls.argArm`, which reads a choice with no arm still to pick as the
arm it is left with: the functions on numbers and the folds, `+`, and
the calls on bags and text. A bag's members read the same way
(`Decls.memberNF`), and so does the source of `each` and `pack`
(`Val.armRead`). Decisions 16 and 55 already read the leftover so for a
size and a bound.

A choice of two arms that differ still waits, until the data picks one:
`p: integer | string` with `x: $.p + 1` is incomplete against `{}` and
`valid` against `{"p": 1}`. And an address a relation holds now joins
under `+`, since the relation kind is a disjunction: `p: relate() &
path($.a)` with `x: $.p + "/n"` is `"$.a/n"`.

102 rows, oa0 to oa101 of `test/spec/def-path.tsv`, from 34 cases
proved in `spec/Oracle.lean`. Both engines answer every one as the
definition does.

A preferred arm isn't part of this. `(*1 | string) & integer` and a
written `*1 | integer` read under `+` the other way round in the
definition from both engines, which is #1026 and wants a ruling.

### The definition reads the graph atoms as terms

`acyclic()` and `inverse(k)` were the last two built-in functions with
no term in the definition, apart from `gen(spec)`. Each is now a call
that reads as absence carrying the atom, `Rider.acyclic` and
`Rider.inverse` in `spec/Aontu/Syntax.lean`, made by `callTerm` in
`spec/Aontu/Verdict.lean`:

- An atom rides the value it meets and changes nothing in it, as both
  engines read it: `relate() & acyclic() & [path($.b)]` is the relation
  it would be without the atom, and a template still flows through it.
- An atom alone is no member of the output, so `d: acyclic()` generates
  nothing at `d` and admits what the data gives there.
- An `inverse` whose argument is no name, `inverse(1)` or
  `inverse("a b")`, is the schema's error (`isRelName`, `inverseOf`).

99 rows, ga0 to ga98 of `test/spec/def-path.tsv`, from 33 cases proved
in `spec/Oracle.lean`. Both engines answer every one as the definition
does, and `spec/forms.tsv` gains the two calls.

What the atoms ask isn't stated yet. A document whose graph breaks one
reads in the definition as it would without the atom, where both
engines refuse to generate it, and rulings 72 and 73 say `vet` should
refuse it too (#491, #878). Every row here is a document whose graph
keeps what its atoms ask.

### The definition's `+` joins an address as text

#1024. `path($.a) + "/n"` waited in the definition, where both engines
answer `"$.a/n"`. An operand of `+` that is an address now reads as the
text that spells it (`Val.plusOperand`), so it joins as a string does:
with a string, a number, a boolean and another address, a relative
address as it's written, and it waits beside `null`, a container or a
kind.

60 rows, ap0 to ap59 of `test/spec/def-path.tsv`, from 20 cases. Both
engines answer every one as the definition does.

One shape is still open, #1023: an operand that a meet settles to one
arm of a disjunction. `p: (integer | string) & 1` with `x: $.p + 1` is
`2` in both engines and waits in the definition, and an address a
relation holds is the same case, since the relation kind is a
disjunction.

### The axiom gate judges every theorem of the definition

#1021. `spec/README.md` says no theorem of the definition rests on an
axiom beyond `propext` and `Quot.sound`. Five did, of 3,059:
`Decls.alias_self_admits_nothing`, `joinFields_distinct`,
`Data.term_filled`, `termMembers_filled` and `termElems_filled`. The
gate in `spec/Aontu/Axioms.lean` holds a list of theorems by name, and
none of the five was on it.

The cause was one step in two proofs. `simp` closes `(k == k) = true`
for a string with `beq_self_eq_true`, which rests on `Classical.choice`
there. `beq_iff_eq.mpr rfl` proves the same with no axiom, and the two
proofs now go by it, which clears all five.

`Axioms.lean` keeps its list and gains a check that judges every
theorem under `Aontu`, each constant it reaches once, and fails the
build at one that rests on more than the two. It takes a few seconds.
No definition changes its meaning, and no generated row moves.

### The definition orders two recursions

The order on two documents, `LeD`, was decided only where neither
reading reads a name. A recursion against its unrolling had a theorem
and no row, and two recursions of one shape under different names the
definition left undecided. It now decides them, with a proof.

```aontu
%T = { n:integer next?:%T }
v: %T
```

```aontu
%E = { n:integer next?:%O }
%O = { n:integer next?:%E }
v: %E
```

Each of these is below the other: the second is the first's list over
two names in turn.

`leCo` in `spec/Aontu/Profiles.lean` compares two terms that read
names, each under its own environment. Where it meets a name on each
side it assumes the pair and compares the two bodies, and a pair met
again below a key or an element answers by that assumption. A value is
a finite tree, so an assumption is only read on a lighter value than
the one it was made for, and `leCo_sound` proves the answer against
`LeD` by induction on a value's weight. `leCoD` runs it on two
documents and carries the proof.

It reads a disjunction, a meet, a map's members and a list's elements,
and a spread that holds no `key()`, so a recursion through a spread is
ordered as one through a key is.

346 rows in `test/spec/def-subsume-docs.tsv`, which had 310:

- uw0 to uw89, the pairs of the twenty documents that had no row: 31
  that `leCoD` decides, a recursion against its unrolling and against
  itself among them, and 59 that one of twelve more instances refutes.
  Every pair of the twenty now has a row.
- ur0 to ur255, sixteen recursions compared pairwise: a list of nodes
  under two names, over two names in turn, unrolled twice, wider and
  narrower; a tree through a list's spread; cells that end in a sealed
  empty map; and a map of maps through a map's spread. `leCoD` decides
  55 pairs and an instance refutes the other 201.

Both engines answer every row as the contract allows, and neither
changes. In 59 rows both answer `undecided` where the definition
decides: 52 it refutes, and seven it proves, two recursions of one
shape through a spread under two names, which is #1017.

### A call in a recursive body reads its own level in TypeScript

#1015, TypeScript only. A recursive name's body that holds a `match` or
an `each` over a relative path read the path from the level above, from
the second level down:

```aontu
%T = { kind:string v:match(.kind, "a", 1, "b", 2) o?:%T }
x: %T & { kind:"a" o:{ kind:"b" o:{ kind:"a" } } }
```

| | `x.v` | `x.o.v` | `x.o.o.v` |
|---|---|---|---|
| Go, and the definition | `1` | `2` | `1` |
| TypeScript, before | `1` | `1` | `2` |

`vet` followed: data that gave each level the value its own `kind`
selects was `invalid`, and data that gave the level above's was
`valid`. Each level's instance is now re-pathed where it lands, as a
reference's copy is, so a call's arguments read from the level they
stand in.

19 rows in `test/spec/recursion.tsv`, for a `match` at the second and
third levels and an `each` at the second, generated and under `vet` in
its three modes. Both engines answer each as the definition does. They
are the first rows to hold the last part of #403, a selection in a
recursive body over a scrutinee the body leaves open, which the
definition reads with the data and the checker still can't read.

### The definition's `filter` keeps a member whose bound sits inside the condition's looser bound

#962. A `filter` takes a member as the term it is where the condition
narrows nothing in it. The definition compared the member with its
meet letter for letter, and the meet of `integer & min(3)` with
`min(1)` writes both bounds, so the member was dropped. Both engines
keep it, since every value it admits is at least `1`.

```aontu
x: filter({ a:integer & min(3) b:integer c:5 }, min(1))
```

| | what `x` keeps |
|---|---|
| Both engines | `a` and `c` |
| The definition, before | `c` |
| The definition, now | `a` and `c` |

Where the member and the meet aren't written alike, and neither is a
disjunction, the comparison now asks the order, as `certainArm` has
since ruling 87 (`meetAlike` in `spec/Aontu/Verdict.lean`). An `emit`
template's `match` reads the same comparison, so `match: _ & min(1)`
takes the node `min(3)`. A condition
that narrows still drops the member: `filter({a: min(1)}, min(3))`, and
`filter({a: number}, integer)`.

No engine changes. 23 cases proved: 15 for a `filter`, rows tb0 to tb44
of `test/spec/def-trial.tsv`; 6 for an `emit`, rows eo0 to eo17 of
`test/spec/def-call.tsv`; and the two address shapes the last entry
left without a row, the `path` kind met with a string and a relation
over a list of strings, rows sn0 to sn5 of `test/spec/def-path.tsv`.
Both engines answer all 69 rows as the definition does.

### The definition's rows hold a `match` over a hole

Another language rule the old decision record held, which the
definition already answers and no generated row held. No engine
changes, and none to the definition.

- **In a generator's template the generator binds the hole**, so the
  match is made once for each member, on the member:
  `each([1 2 3], match(_, 1, "one", 2, "two", "many"))` is
  `["one", "two", "many"]`. 12 cases, rows th0 to th35 of
  `test/spec/def-trial.tsv`: by `each` and by `pack`, a pattern that is
  a map and one that is a kind, the match as a member of a map
  template, no default with a member that takes no arm, the hole as
  the default, and a `filter`'s condition.
- **Outside one nothing binds it**, and the match is the schema's
  error, `hole_unbound`, whatever the data gives. 11 cases, rows tf0
  to tf32: the hole as the scrutinee, as a pattern and as a result,
  met with a value, at an optional key, under a mark, in a spread's
  template, and in the body of a name a generator's template reads.

The old record had such a match wait, so that the run reported
`incomplete`. Ruling 34 has since made a hole nothing binds an error
wherever it stands, and these rows hold that for a `match`.

Both engines answer all 69 rows as the definition does. The definition
tutorial's step 27 gains the two readings, with an example the docs
test runs.

Three more of the ten rules, read against the rows that exist:

- **A string is never a path, and a relation refuses a string where an
  address is wanted.** The definition states both, and rows already
  hold a relation met with a string, `path()` over a string that is
  absolute, relative, empty and computed, two addresses met by prefix
  and two that don't compare. Two shapes have no row yet: the `path`
  kind met with a string, and a relation over a list of strings. Both
  engines and the definition agree on them.
- **A generator reads a settled source.** Here the definition differs
  from both engines, and the question is filed for a ruling as #1012. A
  path that is a call's data argument reads its target where the
  target stands in both engines, and as a copy placed at the call in
  the definition, so `match($.src.a, {n: "a"}, "yes", "no")` over a
  member a spread's `key()` names takes a different arm in each.
  `admin/issue-plan.md` gains it.

### A template doesn't apply to a member that is absence, however the absence is made

#1008 in the definition, and the same rule in both engines for an
absence that is computed. A spread's template is for a member, and a
member that is absence isn't there, so the container drops it as it
would with no template. The reference says so, and both engines held
it for a member written as `maybe(...)` alone:

```aontu
labels: { &: string app:"web" tier:maybe($.tier) note:"n:" + maybe($.note) }
```

Nothing names `tier` or `note`.

| | Before | Now |
|---|---|---|
| The definition | `incomplete`: `tier` and `note` each a required `string` | `{"labels":{"app":"web"}}` |
| Both engines | `mapval_no_gen` at `$.labels.note` | `{"labels":{"app":"web"}}` |

- **The definition** folded a map's spread into every member, and the
  unit rule turned an absent one into a required member of the
  template's type. `{&: *1 | integer} & {y: maybe($.gone)}` generated
  `{"y": 1}`, a member the template's default made up. The map's meet
  now leaves alone a member that is absence on its own (`underSpread`
  in `spec/Aontu/Meet.lean`). The key stays declared: a sealed map
  beside it still refuses it, and the map holds what the data gives
  there to the template, as it holds every member. What a map admits
  doesn't change (`admits_foldSpread`).
- **Both engines** held the template back from a `maybe` still to
  answer, and from nothing else. A sum, a call or a meet over one met
  the template first, and the unit rule then left the template standing
  where the absence was. The test for a member that hasn't decided
  (`undecided`) now reads through a call, a sum and a meet to the
  `maybe` inside. Twelve of the new shared rows were `mapval_no_gen` or
  `listval_no_gen` and now generate: a sum, a call, a call over a sum, a
  marked member, a meet of two absences and two declarations of one key
  in a map, and a sum, a call and a meet of two in a list.
- **TypeScript** read `maybe($.b)` as `any` where `b` is an absence
  written above it, and refused it as `mapval_no_gen` or
  `listval_no_gen`. Go read absence. Absence met with `any` stays
  absence in TypeScript too.

**An answer changes for an accepted document where the template
generates.** A default, a literal or a map of defaults in the template
filled the key of a computed absence, a member made up for input that
isn't there:

| Document | Before | Now |
|---|---|---|
| `x: {&: *"d" \| string}` and `x: {y: upper(maybe($.gone))}` | `{"x":{"y":"d"}}` | `{"x":{}}` |
| `x: {&: "v"}` and `x: {y: "h" + maybe($.gone)}` | `{"x":{"y":"v"}}` | `{"x":{}}` |
| `x: {&: {k: *1 \| integer}}` and `x: {y: [1] + maybe($.gone)}` | `{"x":{"y":{"k":1}}}` | `{"x":{}}` |
| `x: {&: *1 \| integer}` and `x: {y: "h" + maybe($.gone)}` | `{"x":{"y":1}}` in TypeScript, `empty` in Go | `{"x":{}}` |

The same documents with `y: maybe($.gone)` always generated `{"x":{}}`.
Go also refused a sum over a `maybe` that answers a value under such a
template, `x: {y: 1 + maybe($.v)}` with `v: 2`, as `empty`, where
TypeScript generated `3`. Both generate `3` now. Every other change
turns a refusal into a value.

The definition proves 36 cases (`absentSpreadCases` in
`spec/Oracle.lean`), rows ab0 to ab107 of `test/spec/def-path.tsv`, and
both engines answer every one as it does. `test/spec/maybe.tsv` gains
38 rows, each answered alike by both engines and the definition.

One difference is left, filed as #1010: a member that copies an absence
by path under a template. Generation leaves it out, and `vet` holds it
to the template, so it finds the document's own output incomplete.

The reference's passage on `maybe` under a spread gains an example of a
computed absence, and the definition tutorial's step 33 a section on a
template and a member that isn't there.

### The definition's rows hold a sum of an absence, and a recursive name met with a kind

Two language rules the old decision record held, which the definition
already answers and no generated row held. No engine changes.

- **A sum of an absence is absent.** `["tags:"] + maybe($.tags)` makes
  no value where nothing names `tags`, so the key that holds it is
  left out, the heading with the rows under it. The definition's
  reading makes any call over an absent argument absent, `+` among
  them. 13 cases, rows su0 to su38 of `test/spec/def-path.tsv`:
  absence on either side, beside a list, a string and a number, in a
  list, inside another sum, met with a kind and under an optional key.
- **A recursive name met with a kind, a disjunction or another
  recursive name.** A kind picks among the name's branches as
  structure does, a disjunction meets it arm by arm, and two names met
  hold both. 20 cases, rows rm0 to rm59.

Both engines answer all 99 rows as the definition does, and for the
sums they generate the value the definition does.

- The definition tutorial's step 21 said the sum rule waited on
  `maybe`. Step 33 now states it, with an example the docs test runs.
- A third rule turned out wrong in the definition, and is filed as
  #1008: it holds a map's absent member to the spread's template, as a
  required member, where both engines leave the member out.
- `admin/issue-plan.md` gains #1007 and #1008.

### Definitions that name each other by path read alike in every order

#778, #771, #1004 and #1005 in both engines. Two definitions that
refer to each other by path, one a meet over the other, generated,
stayed unresolved or were refused as a cycle by the order the document
was written in:

```aontu
s: hide({
  N: { k:"d"|"f" up?:$.s.D }
  D: $.s.N & { k:"d" }
})
doc: $.s.N & { k:"d" }
```

| Order | Before | Now |
|---|---|---|
| `D` then `N` | `{"doc":{"k":"d"}}` | the same |
| `N` then `D`, as above | `mapval_no_gen` at `$.doc` | `{"doc":{"k":"d"}}` |
| the use above the block | `unify_cycle` at `$.doc.up.up…` | `{"doc":{"k":"d"}}` |

Each engine found a name recursive by following the names in its body,
and a path only by its own spelling. So `$.s.D` inside `N` was no
recursion until `D` had been read, and what `N` held turned on which
was read first. The walk now follows a path to the place it names, as
it follows a name. A path that reaches itself through other paths
names a recursion: a residual that unfolds against data, whatever the
order.

What that changes:

- Two definitions that reach each other through optional members
  answer with the use written first, where they ran to the depth
  budget. A ring of three, two of them meets, answers too.
- A relation whose template is a subtype of the type that declares it,
  `up?: relate($.t.D)` beside `D: $.t.N & {k: "d"}`, is read at each
  link in every order. With the type written first it was
  `mapval_no_gen` at the link. The six documents of #771 all generate.
- A list's element named by path, `$.xs.0`, unfolds as a map's member
  does. Go never unfolded one, and TypeScript read the list for its
  element where the use was written first (#1004).
- Two such definitions each under a `hide()` or a `type()` of its own,
  `N: hide({k: "d" | "f", up?: $.D})` beside
  `D: hide($.N & {k: "d"})`, settle. Each waited for the other's mark,
  and the document was `mapval_no_gen` at `$.D` in every order (#1005).

Two answers change for a document that was accepted:

- **A required member that names such a definition refuses until the
  data reaches it.** With `A: {b: $.s.B}` and
  `B: {x: *1 | number, a?: $.s.A}`, `doc: $.s.A & {}` generated
  `{"doc":{"b":{"x":1}}}` where `A` was written first, was
  `recursion_unexpanded` where `B` was, and `unify_cycle` where the
  use was. It is `recursion_unexpanded` at `$.doc.b` in every order,
  as the same definitions by name always were. Write the member,
  `doc: $.s.A & {b: {}}`, and it generates as before.
- **An optional member that names such a definition is left out until
  the data gives it.** With `Person: hide({name: string, employer?:
  $.Company})` and `Company: hide({title: string, staff: {&:
  $.Person}})`, a person the data gave no employer generated
  `"employer": {"staff": {}}`, a value `vet` found `incomplete`
  against the same schema. The member is left out now. Where the data
  gives an employer in part, the finding for its missing `title`
  carries `mapval_no_gen` where it carried `mapval_spread_required`,
  both `incomplete`.

- `ts/src/val/RecurseVal.ts`, `ts/src/val/RefVal.ts`,
  `ts/src/val/RelateFuncVal.ts`; `go/recurse.go`, `go/ref.go`,
  `go/func.go`.
- Rows od9 to od26 leave `spec/ledger.tsv`, 15 rows, and its bound
  falls from 15 to 0: the ledger is empty, and both engines answer
  every generated row as the definition does.
- `test/spec/def-path.tsv` gains rows mp0 to mp104, 35 cases the
  definition proves, each in three modes.
- `test/spec/recursion.tsv` gains 82 rows, and row `mutual-pair` no
  longer expects the employer.

### A name whose body links back to it stays residual when used alone

#762 in both engines. A recursive name used alone generates nothing:
it is a residual that unfolds against data, or against a map it meets.
Each engine found a name recursive by looking for the name in its own
body, but not inside a link's template. So a body whose only use of
the name is a template, `relate(%T)`, wasn't recursive to them, and a
use of the name alone expanded:

- With `%T = {m: {}, n: relate(%T) & path(.m)}`, `x: %T` evaluated to
  `{"x": {"m": {}, "n": ".m"}}`. It is `recursion_unexpanded` at `$.x`
  now, as `%T = {m: {}, o?: %T}` always was, and `vet` against `{}`
  answers `incomplete` where it answered `valid`.
- `x: {} & %T` unfolds as before, and so does data that reaches `x`:
  `{"x": {}}` is `valid`.

The same holds for the name deeper in the template, `relate({k?: %T})`,
and for two names that reach each other through one. A template that
holds a name that isn't recursive still expands where it's used.

A document that used such a name alone and relied on the expansion
needs `{} & %T`, or data at that place.

- `ts/src/val/RecurseVal.ts`; `go/recurse.go`.
- Row j210 of `test/spec/def-path.tsv` leaves `spec/ledger.tsv`, whose
  bound falls from 16 to 15, and #762 closes.
- `test/spec/def-path.tsv` gains rows rx0 to rx47, 16 cases the
  definition proves, each in three modes. `test/spec/vet.tsv` gains 18
  rows for a name that is the template of a set of links in its own
  body, each answer the definition's too.

### A JetBrains client for the language server

Task LS9 of the lang refinement plan. `editors/jetbrains/` is a fourth
editor client, for IntelliJ IDEA and the other JetBrains IDEs. It is a
template for [LSP4IJ](https://plugins.jetbrains.com/plugin/23257-lsp4ij),
the plugin that connects a JetBrains IDE to any language server, and a
README: no plugin of aontu's own, and nothing to build.

- The template starts `aontu lsp`, as `cmd /C aontu lsp` on Windows,
  and maps the filename pattern `*.aontu` to the language `aontu`.
- Syntax colours come from the published TextMate grammar. A JetBrains
  IDE reads `editors/vscode` as a TextMate bundle, so the client
  carries no copy of the grammar.
- `ts/test/editors.test.ts` holds the template to the command and the
  extension the other clients use, and to the fields LSP4IJ reads.

It was built where no JetBrains IDE runs. LSP4IJ 0.30.1's own reader
accepts the template, IntelliJ's TextMate library reads the bundle and
colours a sample, and both servers answer a whole session through
LSP4J, the protocol library LSP4IJ uses. Opening a file in an IDE, and
the Windows command, are untried.

### A link's template reads its relative paths at the link's target

#661 in both engines, ruling 50. `relate(t)` sends its template `t`
into the node the link names. Each engine read a relative path in `t`
where the document writes the link, inside the template, where the path
names nothing. So the template never finished, the link was never
made, and the member stayed unresolved:

- `x: {m: {k: 2}, n: relate({v: .k}) & path(.m)}` failed with
  `mapval_no_gen` at `$.x.n`, and `vet` answered `incomplete`. It is
  now `{"x": {"m": {"k": 2, "v": 2}, "n": ".m"}}`.
- A template that reads its own member, `relate({a: 1, b: .a})`, failed
  the same way, and so did a link the template carries when its own
  template reads a path.

Each engine now leaves a relative path that stays inside the template
unread where the link is written, and reads it at the target once the
template has landed there. A call over such a path waits with it. A
path that names no member of the target's is the schema's error, as a
path to nothing is anywhere.

A path that climbs past the template, `..k` in `relate({v: ..k})`,
reads where the link is written, as before. The definition reads it
from the target, which differs only where the target isn't the link's
sibling, and #1001 asks which holds.

- `ts/src/val/RefVal.ts`, `ts/src/val/RelateFuncVal.ts`,
  `ts/src/val/FuncBaseVal.ts` and `ts/src/unify.ts`; `go/ref.go`,
  `go/func.go` and `go/unify.go`.
- Rows ll0, ll9, ll15 and ll18 to ll20 of `test/spec/def-path.tsv`
  leave `spec/ledger.tsv`, whose bound falls from 22 to 16, and #661
  closes.
- `test/spec/def-path.tsv` gains rows lr0 to lr41, 14 cases the
  definition proves, each in three modes.

### A bare `close()` or `open()` beside a path acts on the path's copy

#726 in both engines, the last of its ledger rows. A bare `close()`
seals the terms at its place once they have met, and a path beside it
supplies its copy as one of them. Under `vet`, each engine met the data
with the place before it had read the path, so the seal took the data's
keys as the place's own:

- `b: {x: 1}`, `a: close() & $.b` passed `{"a": {"x": 1, "y": 2}}`.
  The seal covers `x` alone, and the data is `invalid`.
- `b: close({x: 1})`, `a: open() & $.b` refused the same data, where
  `open()` lifts the seal the copy carries.
- `a: close() & $.b & {y: 2}` refused `{"a": {"x": 1, "y": 2}}`: the
  seal had folded into `{y: 2}` before the copy arrived.

Each engine now holds the data apart from a place whose seal still
waits for a path. The place's own terms meet first, and the data meets
what they make. This holds for a member, an element, an optional
member, a default's value, an arm, and a spread's template, beside a
member the map declares or alone.

The same order now holds where a schema with a path writes a directive
beside a map at the root or in a template. Those terms had met the data
one by one, so `close() & {x: $.y, y: integer}` passed `{"x": 2, "y":
2, "z": 1}` and `v: {&: copy(close() & {x: $.s})}` passed a member with
a key the template doesn't declare. Both are `invalid` now.

A schema that relied on the old answer can change verdict: data that
adds a key beside such a `close()` is refused now, as `aontu` alone
always refused a later term that added one.

- `ts/src/val/ConjunctVal.ts` and `ts/src/vet.ts`; `go/conjunct.go`,
  `go/clone.go` and `go/vet.go`.
- Rows dirp6 to dirp11 of `test/spec/def-path.tsv` leave
  `spec/ledger.tsv`, whose bound falls from 28 to 22.
- `test/spec/def-path.tsv` gains rows db0 to db182, 61 cases the
  definition proves, each in three modes. `test/spec/vet.tsv` gains 6
  rows for a directive beside a `pref()` call over a path, which meets
  the data as it stands.
- `close() & copy($.b)` seals the copy under `vet` too, as it did when
  evaluated alone. The definition's seal stops at a call, which #998
  tracks with its other limit here: a path that copies a place sealed
  this way reads the copy unsealed, where both engines copy the seal.
- Still open: a bare `open()` lifts the seal of one term at its place
  only (#995), `close()` beside a lone default whose value is a path
  seals nothing (#996), and `open()` in the argument of `pref` or
  `super` awaits a ruling (#997). #726 closes.
### `keyed` is documented: a reference section and a how-to

Task KP2 of the lang refinement plan. The language reference gains a
section, "Key patterns: `keyed`", after the one on spreads. It says
what the call holds, and its rules: `nil` as the last argument,
several patterns, a list, a call outside a spread and a seal. It also
says what canon, the hash, `subsume` and the JSON Schema export make
of the call.

A new how-to, `docs/how-to/hold-keys-to-a-pattern.md`, solves the task:
hold the keys a pattern matches, type or refuse the rest, join several
patterns, and keep a type open for patterned keys. The how-tos on
spreads and on sealing point to it. The row of the guide for CUE users
waits on that guide.

### A lone default's parent arm lifts a template's path as the term it names

#704, in both engines. A lone default `*x` is `x` or its parent arm,
the parent type of what `x` reads as on its own, which takes what
overrides the default. Each engine read `x` on its own before lifting
it, but a spread's template reads its paths at a member, and `x` alone
has none. So a path in a template stayed unread and lifted to `any`,
and the parent arm passed a value the template's own path refuses:

- `x: *{&: {name: "a", url: .name}}` passed
  `{"x": {"h": {"name": "b", "url": 1}}}`. The parent arm is
  `{&: {name: string, url: string}}`, since `url` reads `name`, and the
  data is `invalid`.
- The same holds for a template in a member of the default, a template
  inside a template, a path met with a kind, a template that is itself
  a path, and a path to a place outside the default.

Each engine now gives every template that holds a path a member to
meet, reads the value again with that member in it, and takes the
member's lift as the template's. A value the template's path admits
passes as before.

Rows lp51 to lp53 and lpl51 to lpl53 of `test/spec/def-path.tsv` leave
`spec/ledger.tsv`, whose bound falls to 28, and the preferences hold no
ledger row. `test/spec/vet.tsv` gains 36 rows, each answer the
definition's too. A template that is a path met with a kind,
`&: $.y & number`, still lifts to `any` in both engines, which #991
tracks.

### An arm's path into its own place that names nothing fails the arm

#982 in both engines, and #988 in TypeScript. A path written in a
disjunction's arm that names nothing drops the arm, where it leads
outside the arm. Where it leads into the arm's own place, a term the
arm meets may still supply the member, so both engines kept the arm
waiting and never dropped it: `x: {a: 1, b: .d} | "z"` failed with
`disjunct_no_gen`, and `vet` answered `incomplete` against no data.
Each engine now fails such an arm once the schema has settled, when
nothing more can supply the member:

- `x: {a: 1, b: .d} | "z"` is `"z"`, and `x: {a: {c: .q} | 1}` is
  `{"x": {"a": 1}}`.
- Data or a term that supplies the member still lets the arm read it:
  `x: ({a: 1, b: .d} | "z") & {d: 5}` is `{"a": 1, "b": 5, "d": 5}`,
  and `vet` passes `{"x": {"a": 1, "b": 5, "d": 5}}` as before.
- Two arms that each hold such a path leave the schema no arm:
  `x: {a: 1, b: .d} | {c: .q}` is `empty`, an `error` under `vet`
  whatever the data, where it was `incomplete`.

TypeScript compared a list position's number with its digits when it
asked whether a path leads into a default's own place, so
`x: [(*{a: 1, b: .c}) & {c: 2}]` failed with `listval_no_gen` where Go
evaluated it (#988). It compares each step as text now, for a default
and for an arm.

Rows sa0 to sa32 of `test/spec/def-path.tsv` hold both engines to the
arms' reading, 11 cases the definition proves, and rows sc0 to sc41 to
the checks of the entry below, 14 cases. `test/spec/disjunct.tsv`
gains 10 rows and `test/spec/pref.tsv` 5. Inside a lone default an arm
still waits, which #982 keeps. The export list of `ts/src/hostvars.ts`
is out of the coverage count again, where #972 had left it in.

### A path that names nothing under a check inside a lone default is the schema's error

#981, in both engines. The change for #700 reads a lone default's own
stray path once the schema has settled. It didn't reach a path a check
holds: `x: *{a: 1, b: when(.d, 1, 2)}` stayed `incomplete` under
`vet`, and `mapval_no_gen` when evaluated, where the same member
outside a default is `no_path`. The walk now enters a check's pending
arguments and reads each at the check's own place:

- `when`, `nof`, `must`, `len`, `contains` and `rest` over such a path
  are `no_path`, whichever argument holds it: the condition, a result,
  a branch or a count.
- A bound over one is too: `min(.d)` and `neq(1, .d)`.

`test/spec/pref.tsv` gains 14 rows and `test/spec/vet.tsv` 30, each
answer the definition's too. `maybe(.d)` inside a lone default still
waits, where the definition reads `b` as absent, which #981 keeps.

### A path that names nothing inside a lone default is the schema's error

#700, in both engines. **Breaking** for a document that relied on the
old reading. A path in a lone default's value to a member no term at
that place holds names nothing. Outside a default that is `no_path`,
the schema's own error. Inside one both engines left the path waiting
for good, since a term met beside the default might still supply the
member. So `aontu vet` read the document as `invalid` or `incomplete`,
and an optional member, a `hide`, a `type` or an unused declaration
that held the default passed. Ruling 53 reads the path as it reads
anywhere else. Each engine now reads a lone default that still waits
once the schema has settled, when nothing more can supply the member:

- `x: *{a: 1, b: .d}` is `error` under `vet` whatever the data, and so
  are `x: *{a: 1, b: .d} & *{c: 2}`, the default met with a map that
  has no `d`, one level down, and at rank two. Evaluation reports
  `no_path` at the member, where it reported `ref` or `mapval_no_gen`.
- A step into a member that has settled and lacks the next one is the
  same error: `.a.z` beside `a: 1`, `.a.d` beside `a: *{c: 1}`, an
  index past a list's end, and a nested default's path that climbs out
  into the outer one, `x: *{a: *{c: ..d}}`. So is a step into a nested
  default at all, since no path reads a member of a lone default:
  `x: *{a: *{c: 1}, b: .a.c}` is `no_path`, as `x: {a: *{c: 1}, b:
  .a.c}` always was.
- The path may stand in a meet term, a call's argument or an operand of
  `+`: `.d & number`, `upper(.d)` and `.d + 1` each report it.
- The default is an error wherever the document writes it. As an
  optional member, `x?: *{a: 1, b: .d}` evaluated to
  `{"x": {"a": 1}}`, and under `hide` or `type` it passed. As the
  template of `each`, a result of `when`, a branch of `nof` and the
  result a `match` takes, `vet` read it as `invalid` or `incomplete`.
- A declaration's body reads its paths at its own place, so
  `%T = *{a: 1, b: .d}` is `no_path` used or not, as
  `%T = {a: 1, b: .d}` always was. `x: %T & {d: 2}` no longer
  evaluates, since the body can't read `d` where it stands. A spread's
  template is still no error until a member reads it.
- `maybe` forgives only a path at the top of its argument, so
  `maybe(*{a: 1, b: .d})` is an error, as `maybe({a: 1, b: .d})` is.
  `vet` read it as `invalid`.
- A term met beside the default still supplies the member:
  `x: *{a: 1, b: .d} & {d: 5}` reads `b` as `5`. As an arm the default
  fails alone, so `x: *{a: 1, b: .d} | "z"` is `"z"`, where evaluation
  failed with `ref` and `vet` answered `invalid`.

Rows lq27 to lq29 of `test/spec/def-path.tsv` leave `spec/ledger.tsv`,
whose bound falls to 34, and #700 holds none. Rows sy0 to sy131 hold
both engines to the reading, 44 cases the definition proves,
`test/spec/pref.tsv` gains 42 rows and `test/spec/vet.tsv` 15. Four differences found on the way
are filed. Inside a lone default both engines still leave such a path
waiting where `maybe`, `when`, `nof`, `must`, `len` or `contains` reads
it (#981). An arm's path into its own place that names nothing keeps
the arm waiting (#982). Defaults of different ranks met at one place
read a path between them differently in the two engines (#983). Outside
a default, `when` and `nof` over an argument that holds such a path
wait, and a `match` result not taken passes (#984).

### A host value that reads a path is refused in both engines

Three slips against ADR-001, found when the owner asked that every
decision record be confirmed as followed, and corrected in both
engines.

- A binding given through the engines' own option, `hostVars` in
  TypeScript and `HostVars` in Go, whose source still read a path was
  let through, and the ports then read it differently: with
  `{ n: { value: ".k" } }` over `k: 1` and `b: { k: 2, a: $n }`,
  TypeScript answered `1` and Go `2`. The commands already refused
  such a binding. Both engines now refuse it where the document reads
  it, as `invalid_var_kind`: a variable is a value. Rows in
  `test/spec/var.tsv` hold it. A binding that its own source refused,
  an unknown function in it for one, keeps that refusal.
- An error in a binding's own source, and a binding with both a source
  option and `text`, were framed at different places in each port, and
  Go named the path the document read the binding at where TypeScript
  named the path inside the binding. Both now frame it at the option
  that bound it and name the path inside the binding.
- Go finds a prefix operator's place by reading back from its operand,
  where TypeScript reads the operator's token. The two answer alike,
  and the difference is now registered in `DIVERGENCE.md`.

The plan gains a section, "Where the plan meets the decision records",
that lists each proposal a record forbids or constrains as it stands.

### A lone default's path that the term beside it answers reads there again

#979, in both engines. The change for #702 made a lone default wait for
a path its value can't read on its own before a peer meets it. A path
into the default's own place that the default doesn't hold can only be
answered by the peer, so the default waited for good:

- `x: (*{a: 1, b: .c}) & {c: 2}` is `{"x":{"a":1,"b":2,"c":2}}` again.
  It was `mapval_no_gen`, in either order of the two terms and where
  they are two statements. `aontu vet` answered as before throughout.
- The default still waits for a path to a place outside it, so `y: 1`
  beside `x: (*{a: 1, b: $.y}) & {c: 2}` reads `b` as `1` first.

Each engine waits only where the default, read on its own, still holds
a path to a place outside it. `test/spec/pref.tsv` gains 10 rows and
`test/spec/vet.tsv` 24, each answer the definition's too.

### A trial over a call that waits, waits with it

#432, in the definition. A `+` or a `join` that takes no operand yet,
`integer + 1`, waits: it generates nothing, and `vet` reads the
document as `incomplete`. Inside a trial the definition read the same
call as refusing, since its checker refuses every value at a call. So
`match(1, integer + 1, "yes", "no")` passed over the pattern and took
its default, and `nof(0, integer + 1)` counted no branch, where both
engines stage each argument before they try it and wait. The
definition now reads a trial that tries such a call as the term that
waits:

- `match(1, integer + 1, "yes", "no")` is `incomplete` against `"no"`,
  against any other value and against nothing, and `valid` under
  `--partial`. It was `valid`, or `invalid` against a value the default
  refuses. One pattern that waits holds the whole `match`:
  `match(1, 1, "yes", integer + 1, "no")` waits though its first arm
  alone would answer.
- `nof(0, integer + 1)`, `must(integer + 1, "m")` and
  `when(integer + 1, "a", "b")` are `incomplete` against a value. Each
  was `valid` or `invalid` by what a refusing branch would give. A
  count of `nof` that waits holds it the same way, and so does a trial
  inside a trial.
- A `match` whose patterns hold no call is made, so a call in the
  result it takes reads where the `match` stood:
  `match(1, 1, integer + 1, "no")` is `incomplete`, where it was
  `invalid`.
- A call in a spread's template inside a pattern or a branch holds
  nothing, and a pattern or a branch that doesn't stand reads as
  before: `match(1, add(integer, 1), "yes", "no")` is an `error`.

`Val.stalls` finds the call, `Val.waiting` is the term, and `waitOr`
and `selectRead` read the trial as it, all in
`spec/Aontu/Verdict.lean`. No engine changes.

Rows x498 and x499 of `test/spec/def-call.tsv` take the new answer and
leave `spec/ledger.tsv`, whose bound falls to 37. Rows wt0 to wt95 of
`test/spec/def-path.tsv` hold both engines to the reading, and both
answer every one as the definition does. The rows of the entry below
on a default that reaches a disjunction are da0 to da149, where they
shared the tag `ar` with the rows of `apply`. `contains`, `rest` and
`len` over such a call, a branch under `*` and a spread's template read
another way in both engines and in the definition, which #977 tracks.

### A `string` met with `string & empty()` is `string`

#343, decision 3 of the definition's design note, in both engines.
**Breaking.** The meet is a greatest lower bound, so a `string` admits
no more for what it meets, and `string` refuses `""`. Both engines
carried the non-emptiness and an `empty()` as two flags that every meet
combined with OR, so one `empty()` anywhere in a conjunction lifted the
non-emptiness of every `string` in it. `string & empty()` is now a kind
of its own, as the definition reads it, and `empty()` lifts nothing it
doesn't stand beside:

- `(string) & (string & empty())` is `string`, in either order, under a
  key, in a list, in a spread's template and in an arm of a
  disjunction. It was `string & empty()`.
  `string & (string & empty()) & ""` is refused with `string_empty`. It
  was `""`.
- `(string & empty()) & (string & empty())` is `string & empty()`, as
  before.
- A conjunction that writes `string` and `empty()` among its terms, in
  any order, with no parenthesis between them, reads the two as the
  kind: `"" & empty() & string` and `string & re("^a*$") & empty() & ""`
  are `""`, as before.
- An `empty()` in another statement, outside a parenthesised group, or
  behind a name or a path lifts nothing. `a: {x: string}` beside
  `a: {x: ""}` and `a: {x: empty()}` is refused with `string_empty`,
  and `(string & re("^a*$")) & empty() & ""` is too. Each was `""`.
- A string constraint follows: `string & re("x") & empty()` met with
  `string` is `string & re("x")`.
- `empty()` standing apart from any `string` admits every string, as
  before: `empty() & ""` is `""`, and the JSON Schema importer's
  `empty()` for `type: "string"` reads as it did.

Each parser folds the `string` and the `empty()` one written `&` chain
holds into the kind (`ts/src/lang.ts`, `go/lang.go`). A plain `string`
kind stands against the wider one, and a string value or residual that
has met a plain `string` keeps that whatever else it meets. The hint of
`string_empty` says to write `string & empty()`.

Rows c2005, c2373, c6829, c6845, c7213, c7229, c7565, c7581, c7949 and
c7965 of `test/spec/def-fragment.tsv` leave `spec/ledger.tsv`, whose
bound falls to 39. `test/spec/types.tsv` gains 46 rows and
`test/spec/vet.tsv` 78, and four rows of `types.tsv` that held the old
answer take the new one. The reference's section on `empty()` and step
15 of the definition's tutorial follow.

### A lone default reads a path outside it before data meets it

#702, ruling 40, in both engines. `*x` alone is `x | super(x)`, and the
parent arm, which takes what overrides the default, is the parent type
of what `x` reads as on its own, before any data. Both engines read it
so when a document was evaluated. Under `aontu vet` the data met the
preference before a path to a place outside it was read, and the parent
arm lifted the path to `any`:

- `y: 1` beside `x: *{a: 1, b: $.y}` is `invalid` against
  `{"y": 1, "x": {"a": 2, "b": "s"}}`. It was `valid`. `b` reads `1`,
  so the parent arm asks an integer of it, and `{"a": 2, "b": 3}`
  stays `valid`.
- The answer is the same where `y` is written after `x`, and where `y`
  is itself a path.
- The parent arm reads the path in the schema's own tree, so data that
  gives `y` a value doesn't narrow it: `y: integer` beside the same `x`
  takes `{"y": 2, "x": {"a": 2, "b": 2.5}}`.
- A path to a member of the default itself, `x: *{a: integer, b: .a}`,
  reads as before: the data narrows what it reads.

Each engine makes a lone preference wait for a path its value can't
read on its own before a peer meets it, and under `vet` reads the
default on its own in the schema's own tree, which `vet` already
unifies first.

Rows lp63 to lp65 and lpl63 to lpl65 of `test/spec/def-path.tsv` leave
`spec/ledger.tsv`, whose bound falls to 49. `test/spec/vet.tsv` gains
54 rows.

### A default that reaches a disjunction as an arm stands as that arm

#954, ruling 89, in the definition and both engines. An arm `*x`
written in a disjunction is the arm `x` of rank one, with no parent
type, so `*1 | "a"` refuses `3`. A default that got there another way
read differently by the moment it settled: `pref(1) | "a"` refused `3`
in both engines, and `pref($.d) | "a"` beside `d: 1`, or `$.d | "a"`
beside `d: *1`, admitted it once data met the disjunction first. The
definition admitted `3` for a `pref()` call and a path alike. A
preference that stands as an arm is now that arm at its rank, however
it got there and whenever it settles:

- `level: $.defaults.level | "debug"` beside `defaults: level: *"info"`
  is `invalid` under `aontu vet` against `{"level": "other"}`. It was
  `valid`. It stays `valid` against `"debug"` and against nothing, where
  `level` is `"info"`.
- `d: 1` beside `x: pref($.d) | "a"`, and `d: *1` beside
  `x: copy($.d) | "a"`, `x: move($.d) | "a"`, `x: meta($.d, {}) | "a"`,
  `x: $.d & number | "a"` or `x: match(1, 1, $.d) | "a"`, are `invalid`
  against `{"x": 3}`. Each was `valid`.
- `x: ($.d | "a") & 3` beside `d: $.e` and `e: *1` is `empty`. It was
  `{"x": 3}`, and already `empty` where `d: *1` stood in one step.
- A star written on such an arm adds to the default's rank: `*(*1)` is
  `**1` in the definition too, which read it as a rank over the whole
  preference.
- What a document writes stays. `d: *1 | number` beside `x: $.d | "a"`
  admits `3`, `*1 & (1 | 2 | 3)` is `*1 | 2 | 3`, `super($.d)` is the
  parent type, and `*1 & min(2)`, whose default the bound refuses,
  leaves its parent type an arm like any other.

Each engine reads an arm that hasn't settled, a path, a call or a meet,
before the disjunction meets a term that isn't `top`, holding that term
where a path to the arm's own place reads it. The definition's meet
marks a lone preference's parent type (`Val.parentOf`, `rideLeft`),
which admits what it admitted, and `Decls.armStands` reads each arm of
a disjunction by its normal form (`Val.loneArms`).

`test/spec/def-path.tsv` gains rows da0 to da149 and as0 to as5,
`test/spec/vet.tsv` 165 rows and `test/spec/pref.tsv` 40. No other
generated row changes.


### `keyed(p, t, e?)`: a short form for a key pattern

Task KP1 of the lang refinement plan, on its ruling 18, in both
engines. `keyed(p, t, e)` holds each member whose key `p` admits to
`t`, and every other member to `e`, or to `any` where `e` is left
out:

```aontu
cfg: { &: keyed(re("^env_"), string), env_name: prod, other: 1 }
```

It means `match(key(0), p, t, e)`, and each engine carries it out by
that match. The match has no text of its own: canon and the hash form
write `keyed` under its own name, as ADR-080 asks of every builtin,
with `e` left out where it is `any`. So a `keyed` call and the `match`
it means are two canonical forms with two hashes. A refusal,
`model why` and a hover show `keyed`, and the JSON Schema exporter
writes `patternProperties` for it and reports a spread it drops under
`keyed`. The formatter keeps the spelling the author wrote. A seal is
unchanged, on ruling 19: a closed map and a type's instance still
refuse a key that only the pattern admits.

- The name is in the signature table, the four published grammars,
  the functions reference and both language servers' rosters.
- `Val.keyedCall` in `spec/Aontu/Syntax.lean` is its reading in the
  definition, and rows yk0 on of `test/spec/def-trial.tsv` are
  generated from it.
- The 54 rows of the new `test/spec/keyed.tsv` hold both engines to
  it.
- `subsume` compares a spread that reads its key by its text, so a
  `keyed` call against the `match` it means is `undecided`.
- A test in each port, `canon-writes-no-call-the-source-lacks` and
  `TestCanonWritesNoCallTheSourceLacks`, holds every `canon` and
  `hcanon` row of the shared suite to ADR-080: canon writes no builtin
  its source does not write, beside the range a count is read as, the
  value `super()` answers and the default a `move()` leaves.

The wording of a wrong count is corrected with it. The message
collapsed several intervals, so it would have said `keyed takes one to
three arguments`, as it said `rep takes exactly one argument` and
`match takes one or more arguments`. It now words each interval the
signature table declares, `rep takes exactly three arguments` among
them, and a test in each port refuses a declared interval that has no
wording.

### Many sibling statements at one map are not a cycle

TypeScript only: Go already answered these documents. A map written as
one-line statements, `a: w: k0: {}`, `a: w: k1: {}` and so on, whose
members stay unsettled through a pass (here a spread's `key()`, which
settles on a later pass) was refused with `unify_cycle`, "Circular
reference detected", from 502 member statements, at a member that holds no
reference. Each statement is one term of the meet at `a`, and folding a
term meets every member already there with `any` again. The pass memo
answers those meets without work, but the revisit bound of 999 counted
each one, so the first member reached it after about 500 terms. A meet
the memo answers is no longer counted. The same members written as one
nested map were never affected.

`test/spec/budget.tsv` gains `budget-wide-unsettled-siblings-legal`:
600 such statements, which both engines unify to the same output.

### A spread's template that holds a default clash is the schema's error

#957, ruling 90, in the definition and both engines. `x: *1 | *2` is
`pref_rank_clash`, two defaults of one rank that disagree. Written as a
spread's template, `x: {&: *1 | *2}`, the same disjunction stood as a
schema. Both engines then refused every member the data wrote, as
`pref_rank_clash` at the member, and the definition let a member the
data gave as `1` pick that arm. Such a template can give no member a
default, so it is refused where it is written, whatever the data:

- `x: {&: *1 | *2}` is `error` under `aontu vet`, against `{}`, against
  `{"x": {"k": 1}}` and against `{"x": {"k": 3}}`. It was `valid`,
  then `invalid` in both engines and `valid` in the definition, then
  `invalid`.
- So are `x: [&: *1 | *2]`, `x: {&: {a: *1 | *2}}`,
  `x: {&: {&: *1 | *2}}` and `x: {&: pref(1 | 2)}`, and a template
  under `type()` or `hide()`.
- `x: {&: *1 | 2}`, `x: {&: *1 | *1}` and `x: {&: **1 | *2}` stand as
  before, and so does `x: {&: *key(0) | *"a"}`: a default that reads
  its member is no clash where it is written.

Each engine reads a bag's template in the pass that ranks what a meet
or a call leaves once the document settles, with the template's calls
made unless it holds a key, a hole or a path. The definition reads a
spread by `Val.tmplClash` in `Val.illFormed`, and each template as
written by `Decls.templatesClash`, which `Decls.unread` joins to a load
left unmade as the document's error before anything else is asked.

`test/spec/def-path.tsv` gains rows tc0 to tc47 and `test/spec/vet.tsv`
42 rows. No other generated row changes.

### The definition reads a key inside a declaration's body as its step's text

#942, ruling 88, in the definition. A `key(n)` in a declaration's body
waits for the use that places it, so the definition read every one as
any string when it asked whether the body stands. A key that reads a
step inside the body waits for nothing, though: it is that step's text
at every use. So the definition let an unused body stand that no use
could fit, where both engines refuse it:

- `%T = {a: key(0) & "b"}`, `%T = {a: {b: key(1) & "z"}}` and
  `%T = [key(0) & "9"]` are `error` now, as they were in both engines.
- So are `%T = {a: upper(key(0)) & 1}`, `%T = key(-1) & "x"` and
  `%T = {s: "zz", &: key(0) & "zz"}`.
- `%T = key(0) & "x"` and `%T = {a: {b: key(2) & "z"}}` stand as
  before, each key reaching the body's own top, which only a use
  places.

`Val.keysIn` in `spec/Aontu/Verdict.lean` reads each such key by
`keyUpIn` in `spec/Aontu/Syntax.lean`, and `Decls.bodyIll` checks the
body so read. Rows a378 to a419 of `test/spec/def-alias.tsv` hold both
engines to it, and no other generated row changes.

One case of #942 is left: a key inside the body that a relative path
reads, `%T = {a: key(0), b: .a & "q"}`, is still any string where the
path lands.

### A `match` over a kind takes the arm no data could change

#938, ruling 87, in the definition and both engines. Since ruling 49 a
`match` whose scrutinee generates no value waited for the data, so
`match(integer, integer, "number", string, "string", "unknown")` was
incomplete, a walk over a schema couldn't name each field's kind, and
use case 10's two transforms stopped generating.

Such a `match` now reads its arms in order. It takes an arm whose
pattern every value of the scrutinee satisfies, passes over an arm that
shares no value with the scrutinee, and waits at any other:

- `match(integer, integer, "number", string, "string", "unknown")` is
  `"number"`, and `match(1 | 2, integer, a, b)` is `a`.
- `match(boolean, integer, "number", string, "string", "unknown")` is
  `"unknown"`, and with no default it is `match_none`.
- `match(integer, 1, "one", integer, "number", "unknown")` waits, since
  data of `1` would take its first arm, and
  `x: {kind: string, v: match(.kind, "a", 1, "b", 2)}` waits as it did.

"Every value satisfies" is the order `aontu subsume` asks under its
`values` profile, read by the same code in each engine. So a bound sits
under a looser one, `integer & min(1) | biginteger & min(1)` takes a
`number` arm and waits at an `integer` one, and an open map waits at a
sealed pattern, which data with one more key would fail. A scrutinee
that generates a value selects as before.

- `spec/Aontu/Verdict.lean`: `certainArm` finds the arm, by `leDecF`,
  and `resolveD` makes the selection with it.
- `spec/Aontu/Subsume.lean` now holds the order's rules and `leDecF`
  alone, ahead of `Verdict.lean`, and the profiles of `subsume` and the
  order on documents move to the new `spec/Aontu/Profiles.lean`.
- `leDecF` gains the rows both engines already decide: `integer` and
  `biginteger` below `mulof(d)` where one is a multiple of `d`
  (`integer_le_mulof`, `biginteger_le_mulof`), a number below a
  `mulof` it is a multiple of (`lit_num_le_mulof`), and two patterns,
  formats or grammars written alike.

`test/spec/def-path.tsv` gains rows ca0 to ca44, `test/spec/gen-match.tsv`
39 rows, and `test/spec/def-subsume.tsv` 21, for the pairs `leDecF` now
decides. No generated row changes its answer.

Use case 10's transforms name `ledgerId`'s `integer | biginteger` by a
`number` arm, and render byte for byte as before.

Found on the way and filed: a `filter` in the definition drops a member
whose bound sits inside the condition's (#962); a pattern that holds a
default refuses the default's own value in both engines (#963); a
pattern is tried against an optional or a marked member the generated
value lacks (#964, #965).

### A value is sited where it is written

Ruling 65 of the definition, built in both parsers: #327 and #391. An
operator's result was sited at the first token of the whole
expression, so a reference, a negative number or a default that
wasn't the first operand was reported at the wrong place, and a few
shapes were reported at a different column in each port. It is now
sited where it is written: a prefix's result at the operator, and an
infix's at its first term.

- `c: 1 & $.nope` frames `$.nope`, where it had framed the `1`.
- An unresolved reference inside a call, `must($.t, "m")` or
  `when(string, $.t)`, is reported at its own `$`, in every argument
  position, where it had been reported at the `.` inside it, at the
  call's name or at the `(`.
- `+7` is sited at its sign in both ports, where Go had sited the `7`.
- A refusal inside `meta()` or `deprecate()` over a disjunction is
  sited at the value's own first member in both ports.
- The language servers' cursor mapping now answers on a reference in a
  call's arguments and on a later operand.

28 rows in the new `test/spec/site.tsv` hold the rule, nine more rows
of `test/spec/cursor.tsv` hold the cursor's answers, and two rows that
pinned a call-site answer are derived again from both engines. The
entry for #327 leaves `test/spec/divergent.tsv`.

### A default arm over a path no longer admits what its parent type admits

#953, in both engines. An arm `*x` of a disjunction has no parent type,
so `(*1 | "a") & 3` is refused. Where the arm's value was a path the
engine hadn't read yet, the arm survived the peer as a lone default,
and a lone default gives way to what its parent type admits:

- `x: (*$.a | "a") & 3` beside `a: $.b` and `b: 1` evaluated to
  `{"x": 3}` with `x` written first, and was `empty` with `x` written
  last. It is `empty` in every order now.
- `aontu vet` admitted data that a schema refuses, since the data meets
  the schema before a path into it is read: `a: 1` beside
  `x: *$.a | "a"` was `valid` against `{"x": 3}`. It is `invalid` now.

A disjunction now waits for a default arm's own value before it meets a
term that isn't `top`: a path, or a map, a list, a call or a sum that
holds one, and in a spread's template too.
`test/spec/pref.tsv` gains 24 rows and `test/spec/vet.tsv` 16.

A `pref()` call in an arm is untouched: what it reads as is #954.

### A clash of defaults that a meet or a call makes is the schema's error

#482, in both engines. Two defaults of one rank that disagree are
`pref_rank_clash`, and `aontu vet` answers `error` for a schema that
writes them, as in `a: *1 | *7`. A clash the schema made another way
was found only when a value was generated, so `vet` blamed the data:

- `a: (*1 | 7) & (*7 | 1)`, whose meet leaves `*1 | *7`, was `invalid`
  against `{}`. It is `error` now, as are `a: (number | *1) & (number |
  *2)` and the same pair in two statements.
- `a: pref(1 | 2)`, `a: pref(1) | *2` and `a: move($.b) | *2` beside
  `b: 1` were `invalid` too, or `valid` against data that picked one
  arm. Each is `error` now, whatever the data.
- `a: number | *1 | *2` was `invalid` where `a: *1 | *2 | number` was
  `error`. Both are `error` now.

Each engine now ranks a disjunction that a meet or a call leaves once
the document settles, as it ranks a written one when it unifies. The
same holds in a list, in a nested map, under `hide()` and `type()`, at
an optional key and in a declaration's body. A clash only the data
makes stays the data's: `x: pref($.a) | *2` beside `a: number` is
`invalid` against `{"a": 1}`.

`aontu subsume` and `aontu breaking` answer `error` for a document that
holds such a clash, where they answered `undecided` with
`sub_default_indeterminate`. That finding is left for two map defaults
of one rank with another arm between them.

Rows rk60 to rk62 of `test/spec/def-verdict.tsv` leave
`spec/ledger.tsv`, whose bound falls to 55. `test/spec/vet.tsv` gains 32
rows and `test/spec/subsume.tsv` two, and two of its rows take a new
source.

### `subsume` compares a default at a list position

#424, in both engines. Under the `defaults` profile, the one `aontu
subsume` and `aontu breaking` use unless told otherwise, each engine
compared the effective default at a map member and skipped a list's
elements. So a default that changed inside a list went unreported:

- `[number]` over `[*1 | number]` answered `subsumes`. It is
  `does_not_subsume` now, with `compat_default_changed` at `$.0`.
- `[*2 | number]` over `[*1 | number]` answered `subsumes` too, and
  now answers the same way, as `{x: *2 | number}` over
  `{x: *1 | number}` always did.
- The walk goes on below a list: `[{b: number}]` over
  `[{b: *1 | number}]` reports `$.0.b`.

Each engine now walks a list by position as it walks a map by key, at
each position both sides have. A default the general side adds is still
no finding, a literal is still no default, and a spread's template is
no position. The `values` profile is untouched.

Row f269 of `test/spec/def-subsume.tsv` leaves `spec/ledger.tsv`, whose
bound falls to 58. `test/spec/subsume.tsv` gains 14 rows.

### A member of a sealed map may read a member beside it

#749 and #416, in both engines. A seal's value is its argument, and so
is a rider's, but a path couldn't read through either while it waited.
So a sealed map whose member reads a sibling never resolved:

- `a: close({x: .y, y: 1})` was `mapval_no_gen` in both engines. It is
  `{"a": {"x": 1, "y": 1}}` now, by a relative path or by `$.a.y`, at
  the root of a document too, and inside `open()`.
- Under `aontu vet`, the same schema, and `meta()` or `deprecate()`
  around such a map, was `incomplete` against data that fits it. It is
  `valid` now, and data that gives the sibling another value is
  `invalid`.

Two things changed in each engine. A path reads a member through a
`close()` or an `open()` that waits, as it already read through a rider.
And where a rider or a seal that waits meets the data, each term of the
meet answers for the member the path reads, since the meet can't fold
until that member is known. The seal still holds: an extra key is
`closed`, and another value for the member is a conflict.

- `ts/src/val/RefVal.ts` and `go/ref.go`.
- Rows q21 and q22 of `test/spec/def-path.tsv` leave `spec/ledger.tsv`,
  whose bound falls from 61 to 59.
- `test/spec/seal.tsv` gains 17 rows and `test/spec/vet.tsv` 20.
- No existing row changed: both whole suites passed before the new rows
  went in, but for the two rows above, which now agree.

### The definition refuses a miscounted call wherever it is written

Decision 77, in the definition. Both engines refuse a call written with
a count of arguments its function doesn't take as they read the
document, wherever it stands. The definition found one only where a
reading reached it, so `v: {&: add(1)}` against `{"v": {}}` was `valid`
in it and `func_arity` in both engines: the spread meets no member, and
its template was never read.

A document now doesn't stand where its schema or a declaration's body
writes such a call, at any depth (`Val.miscounts`, in
`Decls.illFormedR`). The count each function takes is `Fn.takes`, which
I checked against both engines for every function they share.

- `spec/Aontu/Verdict.lean`. No proof changes: each reads the check as
  one answer.
- Rows x2250 to x2252 of `test/spec/def-call.tsv` now read `error`, and
  leave `spec/ledger.tsv`, whose bound falls from 64 to 61.
- `spec/Oracle.lean` gains five cases and `def-call.tsv` 15 rows, x2322
  to x2336: the template of an `each` and of a `pack` over no member, a
  `match` result another arm takes, a list's spread, and a member of a
  spread's template. Both engines answer each as the definition does.
- No other generated row file changes.

### The definition's copy of a list leaves a marked element out

#943, in the definition. A list holds no position for an element that
carries a mark of its own, `hide()` or `type()`. The definition applied
that to a list written in place and to a path's copy of one, but a
name's copy kept the element and cleared its mark. So with
`%T = [hide("h"), "k"]`, `v: %T` was `["h", "k"]` in the definition and
`["k"]` in both engines, where `v: $.a` over the same list was `["k"]`
in all three.

`Val.unmark` now keeps only the elements whose written term carries no
mark. A map member is unchanged: a copy shows it, its mark cleared. A
named `emit` table with a marked piece follows, so the definition gives
`["0", "1"]` for the case #945 left out, as both engines do.

- `spec/Aontu/Names.lean` (`standingOf`, `Val.unmark`) and one proof in
  `spec/Aontu/Alias.lean`. Every other proof builds unchanged.
- `spec/Oracle.lean` gains seven cases, and
  `test/spec/def-alias.tsv` 21 rows, n57 to n77. Both engines answer
  each as the definition does, so the ledger keeps its 64 rows.
- No other generated row file changes. `test/spec/ref.tsv` gains 5
  hand-written rows and `test/spec/gen-emit.tsv` 2.

### A copied generator leaves its target's source alone, in Go

#946, in Go. A path's copy of an `each`, a `pack`, an `apply` or a
`filter` shares the call's arguments with its target until it takes its
own. Go set the copy's paths first, where the copy stands shallower
than its target, so the target's source path came to name the copy's
place and the target read the copy's data. With
`c: {s: [9, 4], d: $.a.x.b}` written before
`a: {x: {s: [3, 1], b: {v: each(..s, _)}}}`, `a.x.b.v` was `[9, 4]` in
Go. It is `[3, 1]` again, as in TypeScript, and the copy's `v` is
`[9, 4]` in both.

The copy now takes arguments of its own first, and its paths are set
whenever its depth differs from the target's, as TypeScript does. That
also ends a split where the copy is deeper: Go read the source at the
target there, and reads it at the copy now, as TypeScript and the
definition do.

- `go/ref.go`. TypeScript is unchanged.
- `test/spec/ref.tsv` gains 7 rows.

A generator's copy written after its target still reads the source at
the target in both engines, which #936 keeps.

### A copy makes a fold over a relative path again, in TypeScript

#944, in TypeScript. A copy reads each relative path where the copy
stands, and makes a call over such a path again there. TypeScript left
six calls out: `sum`, `least`, `greatest`, `sort`, `pick` and `join`. A
path's copy of one kept the value the call made at the target, where Go
and the definition make the call again.

With `a: {s: [3, 1], b: {v: sum(..s)}}` and `c: {s: [9, 4], d: $.a.b}`,
`c.d.v` is now `13` in TypeScript, as it is in Go. It was `4`. The same
holds whichever of the two is written first, and at any depth of the
copy.

- `ts/src/val/AggFuncVal.ts`, `ts/src/val/FuncBaseVal.ts` and
  `ts/src/val/RefVal.ts`. Go is unchanged.
- `test/spec/ref.tsv` gains 19 rows.

Filed while fixing it: #946, the generators' side of the same question,
fixed in the entry above.

### A key in a declaration's body waits for the use that places it

#528, #783 and the emit half of #539, in both engines, and the rest of
#520.

A `key(n)` in a declaration's body read the declaration's own place. A
key that climbs out of the body answered the declaration's internal
name there, a different one in each engine, so a body that fits every
use was an error. Such a key now waits at the declaration, as any
string, and a call over it waits with it:

- `%T = key(0) & "x"` with `x: %T` is `"x"`, where both engines
  answered `scalar_value`. `y: %T` is still a conflict, and
  `%T = key(0) & 1` is still an error with no use at all.
- A template that `pack`, `each`, `apply` or `emit` takes from a name
  reads its keys as one written in place does. With
  `%r = {match: number, body: [key(0)]}`, `emit([1, 2], %r)` is
  `["0", "1"]`, where both answered `["0", "0"]`.
- A key that reads a member inside the body is still that member's key.

A resolved key now keeps its call as written, as a relative path does,
so every copy reads it again where it stands. A path into a generator's
output read the keys the generator wrote: with
`x: pack(["a"], {n: key()})`, `y: $.x.a` is now `{n: "y"}`, where both
engines answered `{n: "a"}`.

An `emit` piece that carries a mark of its own, `hide()` or `type()`,
or that reads as absence, takes no position. So in
`emit([1, 2], {match: any, body: [hide("h"), key(0)]})` the keys read
`"0"` and `"1"`, where both engines answered `"1"` and `"3"`. A bare
`key(n)` in a named table's body reads where its piece lands at the top
of the document too, where TypeScript read the body's own index.

`aontu vet --at` names the key again in a `closed` finding where the
anchor is a relative path's copy. Since a copy began to read its
relative paths where it stands, such a finding named the map that holds
the key: with `t1: .t0` as the anchor it read `$.guard.t1.arguments`,
and it reads `$.arguments.b` again. A meet result that holds a conflict
is no longer copied for the mark a relative path or a key leaves, and a
seal, a mark or a rider over a value takes no such mark of its own.

Twelve rows leave the ledger, its bound 64. `test/spec/gen-key.tsv`
gains 30 rows, `test/spec/gen-emit.tsv` 18 and `test/spec/vet.tsv` 18.

Filed while building it, both in the definition: #942, which admits an
unused declaration whose key reads inside its own body and clashes
there, and #943, which keeps a marked element of a list in a
declaration's body when the name is read. And #944, in TypeScript: a
copy of `sum`, `least`, `greatest`, `sort`, `pick` or `join` over a
relative path keeps the target's value, where Go makes the call again.
A `key()` after an absent element of a plain list still reads the
written index, which #539 keeps.

### A sealed list keeps its length when it meets a spread

#346, in both engines. A list sealed with no spread has a fixed length.
Met with a spread, each position now takes the spread and the meet
keeps none, as the definition's `meetList` has it. So
`close([1, 2]) & [&: integer]` refuses `[1, 2, 3]`, where both engines
had carried the spread into the sealed list and admitted it.

Two more cases follow from the same rule. Two sealed lists of different
lengths don't meet: `close([1, 2, 3]) & close([1, 2])` is an error,
where both engines answered `[1, 2, 3]`. And
`close([1, 2]) & close([1, 2, 3, &: integer])` is an error in both,
where TypeScript had answered `[1, 2, 3]` and Go refused it.

`subsume` reads a seal the same way. A seal bounds a list's length only
where the list has no spread, so `close([integer, &: integer])` covers
`[integer, &: integer]`, and `close([integer])` no longer covers
`close([integer, &: integer])`. A sealed map still bounds its keys with
a spread or without.

- `ts/src/val/ListVal.ts` and `ts/src/subsume.ts`; `go/listval.go` and
  `go/subsume.go`.
- Rows e168 to e170 of `test/spec/def-verdict.tsv` and s1967, s2028,
  s2360, s2751 and s2813 of `test/spec/def-subsume.tsv` leave
  `spec/ledger.tsv`, whose bound falls from 84 to 76.
- `test/spec/seal.tsv` gains 16 rows, `test/spec/vet.tsv` 5 and
  `test/spec/subsume.tsv` 5.

### A map says what else is incomplete past a member that can't generate

Both engines. A map or a list raises one finding for the first member
that generates no value, and had stopped there. It now goes on, and
each member after it that can generate still reports what is incomplete
in it. Since a `match` waits for a scrutinee that generates no value
(#743), a waiting `match` that sorts before its scrutinee had hidden the
finding a reader acts on: with `plan: "free" | "pro"` and
`limits: match(.plan, …)`, `aontu vet` named only `$.t.limits`, and now
names `$.t.plan` as well. The verdict is unchanged, and so is every
existing row. What isn't incomplete past that member is still left
unjudged, which #937 tracks.

- `ts/src/val/BagVal.ts`; `go/mapval.go` and `go/listval.go`.
- Four rows of `test/spec/vet.tsv` and three of
  `test/spec/gen-match.tsv` hold it.

### The daily run of 2026-11-23

Three of its failures are fixed here, and one waits on a ruling.

- **Use case 05** expected the missing `plan` to be named, which the
  change above restores.
- **Use case 14** wrote `must((v) => 0 <= v, "…")`, which parses as six
  arguments. The engines had read that wrong count in silence, as a
  value that admits nothing, and the use case pinned the result as a
  loss reported under `nil`. Decision 77 refuses it, as it did the same
  call in the JSON Schema how-to. The model now writes
  `must(min(0), "…")`, which crosses as `allOf` of its trial, its
  message the loss.
- **TypeScript on Windows** failed `cuecorpus.test.ts`, since a checkout
  there gave the probes under `test/cue/` CRLF line ends, where each
  shared row holds LF. `.gitattributes` now keeps them LF.
- **The coverage gate** found real gaps, and ran out of time retrying.
  `--canon` checked for an unknown call that decision 77 now refuses
  before the check, in `ts/src/cli.ts` and `go/cmd/aontu/main.go`; the
  check is removed. Three arms of `go/constraint.go` and
  `go/generate.go` gain rows: a `must` condition whose path climbs past
  the root, and a `match` over a map or a list that holds an open
  member. Six source files ended with a coverage-ignore count that
  their export lists had outgrown, and `ts/test/covcheck.test.ts` now
  holds each count to the lists after it. Go is at 100% again.
  TypeScript is short by 14 items in `ts/src/cursor.ts` and
  `ts/src/lsp.ts`, which #939 tracks.
- **Use case 10** still fails. Its two transforms walk a schema with
  `match(_, integer, "number", …)`, and a `match` whose scrutinee is a
  kind has waited for the data since ruling 49 was built (#743). Whether
  such a `match` may select waits on a ruling.

### A copy reads its relative paths where it stands, in either order

#504, #692, #696, #463 and #330 in both engines, and #520 in part. A
path reference's copy and a name's use read each relative path again
where the copy stands (ruling 26), whichever the document writes first.
With `a: {x: 2, b: {v: ..x}}` and `c: {x: 3, d: $.a.b}`, `c.d.v` is 3
in either order, under `aontu` and `aontu vet` alike. Both engines had
answered 2 where `a` came first, since the copy took what the target
had already read, and `vet` refused the output `aontu` generated for a
name's body written before its use.

A call or an operation over a relative path is made again at the copy:
`{v: upper(..x)}` copied beside `x: "q"` reads `"Q"`. A term met beside
the path is met again too. A path reads through a place that is itself
a relative path, so `e: $.a.d` beside `a: {d: .x, x: 1}` is 1, while a
name's use reads its body's path where the use stands.

The copy stands at its reference's own place, whatever the target's
depth. A copy shallower or deeper than its target had kept part of the
target's path, so `key()` and each relative path in it read a place
that isn't there: `a: b: {x: key()}` with `c: $.a.b` gave `c.x` as
`"x"`, and it's now `"c"`. Go named a key missing under such a copy at
`$.quote.M.a`, a path in neither document, and now names `$.quote.a`
as TypeScript does. Under `vet` the engines had also split on a call in
a name's body, `%T = {v: add(..x, 1)}`.

- `ts/src/unify.ts`, `ts/src/val/Val.ts`, `ts/src/val/RefVal.ts`,
  `ts/src/val/FuncBaseVal.ts` and `ts/src/val/OpBaseVal.ts`;
  `go/unify.go`, `go/val.go`, `go/clone.go`, `go/ref.go`, `go/func.go`,
  `go/op.go`, `go/seal.go`, `go/mapval.go` and `go/listval.go`.
- 54 rows of `test/spec/def-path.tsv` leave `spec/ledger.tsv`, whose
  bound falls from 138 to 84.
- `test/spec/ref.tsv` gains 44 rows, `test/spec/vet.tsv` 14 and
  `test/spec/seal.tsv` 5. Five rows of `test/spec/func.tsv` that held
  the misplaced copy's key now hold the copy's own.
- The entry for #330 in `test/spec/divergent.tsv` is closed.
- Still open: a staged call over a relative path (`each`, `pack`,
  `pick`) reads at the target in both orders, and a path into a
  generator's output keeps the keys the generator wrote (#520).

### A bare `close()` seals every term at its place, from whichever map

#726, in part, in both engines. A bare `close()` seals the terms at
its place once they have met, as the definition reads it, wherever the
document writes them: in another map that meets this one, a later
statement, a spread's template beside a member a map declares, or the
arm of a disjunction. So `v: {x: close()} & {x: {y: 1}} & {x: {z: 2}}`
is `{"v": {"x": {"y": 1, "z": 2}}}`, where both engines had sealed `x`
with the first map's terms and refused `z`, and `{m: {y: 1}, &: close()
& {x: 1}}` seals `m` with both keys.

A map or a list a bare `close()` seals now carries that as a mark of its
own. It takes the keys of every other term that meets it at its place,
and still refuses what `vet`'s data adds there, at every level beneath.
A copy a path takes is sealed where it lands, as before.

- `ts/src/val/SealVal.ts`, `ts/src/val/BagVal.ts`, `ts/src/val/MapVal.ts`,
  `ts/src/val/ListVal.ts`, `ts/src/val/RefVal.ts` and `ts/src/vet.ts`;
  `go/seal.go`, `go/mapval.go`, `go/listval.go`, `go/clone.go`,
  `go/ref.go`, `go/func.go` and `go/vet.go`.
- Rows dir102 to dir107, dir177 to dir182, dir189 to dir203 and dir210
  to dir215 of `test/spec/def-alias.tsv`, 33 in all, leave
  `spec/ledger.tsv`, whose bound falls from 171 to 138. Rows of
  `test/spec/seal.tsv` hold the eval answers, and rows of
  `test/spec/vet.tsv` the data a seal still refuses.

### A member held open stays open whichever term comes first

#726, in part, in both engines. When two maps or lists meet, the result
is held open where either side was, not only where the first was. So
`close() & ({x: {y: 1}} & {x: open({y: 1})})` admits `{"x": {"y": 1,
"z": 2}}`, as it did with the terms the other way round and as the
definition does: `close()` stops beneath its place at a member a term
holds open.

- `ts/src/val/MapVal.ts`, `ts/src/val/ListVal.ts`, `go/mapval.go` and
  `go/listval.go`.
- Rows dir111 to dir113 of `test/spec/def-alias.tsv` leave
  `spec/ledger.tsv`, whose bound falls from 174 to 171, and two rows of
  `test/spec/vet.tsv` hold a list element held open and the place's
  own level, which `close()` still seals.

### A directive in a call's argument stays there beside a path or the data

Review of the change below found that lifting a directive out of a
call's argument could seal the data in with the schema. A template
`{&: pref(close() & {x: $.s})}` admitted a member with a key it doesn't
declare, as `vet` meets such a template with the data's member, and
the lifted `close()` sealed the member's own keys. A directive now
leaves the argument only where the meet holds the schema's own terms,
and not beside a path. `open()` leaves only the argument of `copy`,
since the value of `pref` or `super` keeps its argument's seals. And
the argument form a template takes in `vet` holds each term open,
where `open()` stands, before the terms meet, so `{&: open() &
close({x: 1}) & {y: 2}}` admits `{"x": 1, "y": 2, "z": 3}`, as the
definition does.

- `ts/src/val/ConjunctVal.ts`, `go/conjunct.go`, `ts/src/vet.ts` and
  `go/vet.go`.
- Three rows of `test/spec/vet.tsv` hold the path case, `open()` in a
  copy in a template, and `open()` beside two terms in a template.

### A bare `close()` in a call's argument seals the place where the call lands

#726, in part, in both engines. A bare `close()` or `open()` at the own
level of an argument to `copy`, `pref` or `super` now stands beside the
call, among the terms at the place where the call's value lands, as the
definition reads it. So `v: copy(close() & {x: 1}) & {y: 2}` seals `v`
with both keys: it admits `{"v": {"x": 1, "y": 2}}` and refuses a `z`
there, where both engines had sealed the copy with `x` alone and read
`y` as a conflict. `pref` and `super` read the same.

- `ts/src/val/ConjunctVal.ts` and `go/conjunct.go`, where a meet's terms
  are gathered, and `vet`'s root and template checks, which read the
  terms the same way.
- Rows dirp30 to dirp32 of `test/spec/def-path.tsv` leave
  `spec/ledger.tsv`, whose bound falls from 177 to 174, and rows of
  `test/spec/vet.tsv` hold `pref` and `super` beside a term, a copy of a
  copy, two terms in the argument, and a copy at the root and in a
  template.

### A bare `close()` in a spread's template seals what the data adds

#726, in part, in both engines. A bare `close()` or `open()` at a
template's own level acts, at a member only the data adds, on the
template's terms alone, as the definition reads it. So `{&: close() &
{x: 1}}` refuses the member `{"x": 1, "y": 2}`, where both engines had
met the template with the data and sealed `y` in with it, and `{&:
open() & close({x: 1})}` admits it. `vet` settles such a schema before
the data meets it, then reads each such template in its argument form,
`close({x: 1})`, keeping its identity, so a member the schema declares,
which met the template among its own terms, doesn't meet it again.

`vet` no longer settles a schema that holds a path, at its root or for a
template. A path reads the data, and the schema settled alone had read
it as the schema's own value, so since the change below `close() & {x:
$.y, y: integer}` admitted `{"x": 1, "y": 2}`. Such a schema meets the
data unsettled again, as it did before. A directive in a meet written as
a chain, `close() & {x: 1} & {y?: 2}`, is now found at the root as in a
template, where both engines had sealed `{x: 1}` before `{y?: 2}` met it
and refused `{"x": 1, "y": 2}`.

Review found two more cases, now fixed. TypeScript missed a path held
in a default, `x: *$.y`, so it settled such a schema and answered
`incomplete` where Go answered `valid`; both now read the default's
value. And a `type()` or `hide()` around a template's term stayed on the
argument form as a mark, so `{&: close() & type({x: integer})}` admitted
a member without `x`; the form now holds each term without the marks
written around it, as a template does, and both engines answer
`incomplete`, as the definition does.

- `ts/src/vet.ts` and `go/vet.go`.
- Rows dir93 to dir101 of `test/spec/def-alias.tsv` leave
  `spec/ledger.tsv`, whose bound falls from 186 to 177. Rows of
  `test/spec/vet.tsv` hold a member the data adds beside a declared one,
  an element the data adds, two terms beside a directive at the root and
  in a template, and a path read through the data at the root and in a
  template.

### A bare `close()` at a schema's root seals the schema, not the data

#726, in part, in both engines. `vet` reads a schema written as one
meet with a bare `close()` or `open()` among its terms by settling those
terms before the data meets them, as it already settles the terms at a
key. So `close() & {x: 1}` refuses `{"x": 1, "y": 2}`, as the definition
does, where both engines folded the data in among the terms the seal
covers and admitted `y`.

- `ts/src/vet.ts` and `go/vet.go`.
- Rows dirp12 to dirp14 of `test/spec/def-path.tsv` leave
  `spec/ledger.tsv`, whose bound falls from 189 to 186, and three rows
  of `test/spec/vet.tsv` hold a bare `close()`, a bare `open()` and a
  `close()` of a value at the root.

### The language servers map a cursor to a path

Task LS1, in both ports. The analysis layer answers what a cursor is
on, a key, a value or a reference, and the path that stands there,
with the absolute path a reference reads (`computePathAt` and
`computeSitesOf` in TypeScript, `PathAt` and `SitesOf` in Go). It also
answers every site that writes a path, as `aontu model why` lists
them. Nothing in the servers' protocol changes yet: definition on a
key, key completion and references build on it next. A new shared-row
mode, `at`, holds both ports to one answer, in 91 rows of
`test/spec/cursor.tsv`.

### The language servers report a conflict once

#858, in both servers. A conflict that a reference copied to another
path was sent once for each path, at the same range with the same
message. Two diagnostics alike in range, code and message are now sent
once.

### A `match` waits for a scrutinee that generates no value

#743, #919 and #922, in both engines, as the definition reads them.

- **Ruling 49.** A `match` whose scrutinee generates no value waits for
  the data, which picks the arm: a kind, a bound, or a disjunction with
  no default among its arms. So
  `x: {kind: string, v: match(.kind, "a", 1, "b", 2)}` takes its arm
  from the data's `kind`, where both engines refused it as `match_none`
  before any data. Where nothing settles the scrutinee, the `match`
  stays incomplete. That includes `match(1|2, integer, a, b)`, which
  took the first arm though its scrutinee is open. A scrutinee that is
  `nil` or an absence goes on as before.
- **A pattern that reads the match's own place** reads the rest of the
  document there, as a scrutinee does. `v: match(1, $.v.z, {y: 2}, {})`
  admits `{"v": {"z": 1, "y": 2}}`, where both engines waited for good.
- **Whether a scrutinee is still open** is read as the output reads it,
  so a `type()` or `hide()` member it carries holds no `match` back.

Changed files and rows:

- `ts/src/val/MatchFuncVal.ts`, `go/generate.go` and `go/func.go`: the
  changes above.
- Rows os0 to os11, sr57, sr58 and sr60 to sr62 of
  `test/spec/def-path.tsv` leave `spec/ledger.tsv`, whose bound falls
  from 206 to 189.
- Two rows of `test/spec/gen-match.tsv` that held the earlier reading
  answer `mapval_no_gen`.

### The definition reads a `match` pattern at its own place, and selects by the output

#919 and #922, in the definition only. A pattern that reads the place
the `match` stands at reads what the rest of the document holds there,
as a scrutinee does, so `v: match(1, $.v.z, {y: 2}, {})` admits
`{"v": {"z": 1, "y": 2}}` and refuses `{"v": {"z": 1, "y": 1}}`. Both
engines still wait on such a pattern. A `match` selects by what its
scrutinee outputs, so its arms never see a `type()` or `hide()` member
written in it: `match({a: 1, z: type(number)}, {a: 1}, {y: 1}, {y: 2})`
takes the first arm, as both engines do. A path still copies its target
without its marks, so `match($.w, …)` over `w: {a: 1, z: type(number)}`
waits for the data, where both engines take the first arm at once.

- Rows sr57 to sr68 and os24 to os32 of `test/spec/def-path.tsv`: the
  pattern, a bound over a path into the value under trial, and the
  marked members written in place.
- `spec/ledger.tsv` takes the five pattern rows both engines answer
  otherwise, under #919, and its bound rises from 201 to 206.

### `aontu fmt` keeps a comment on its own line before a `&:` entry

#747, in both formatters. A comment on a line of its own before a `&:`
entry that wasn't its map's first was written at the end of the line
above, where it read as a comment on the wrong entry. The formatter
read past the comment for an operator to carry the value above it on,
and took the `&` of `&:` for one. It now stops there, so the comment
keeps its line, and the blank line before it stays before it. Two rows
in `test/spec/fmt.tsv` hold the shapes. The language server formats as
`fmt` does, so it gains the fix too.

### The language server formats a document

Task LS4, in both servers. `textDocument/formatting` answers with the
text `aontu fmt` writes, as one edit over the whole document, no edit
where the document already is that text, and `null` where it doesn't
parse, which its diagnostics already report. The servers advertise
`documentFormattingProvider`, and the libraries export
`computeFormatting` and `Formatting`.

### A `match` that reads its own place waits while that place is open

The review of #916, in both engines. A `match` whose scrutinee reads its
own place, where the rest of the schema leaves that place open, waits
for the data instead of choosing at once, so
`v: {x: number} & match($.v.x, 1, {y: 1}, {y: 2})` takes the first arm
for `{"v": {"x": 1, "y": 1}}`, as the definition does, where both
engines took the default. Two differences #916 opened between the
engines close too: Go reads a path in a `must` condition through a
bound, `must({x: min($.v.y)}, "m")`, as TypeScript does, and Go's
`match` reads its patterns without its peer, as TypeScript's does.
#919 asks what such a pattern should read.

- `ts/src/val/MatchFuncVal.ts`, `go/generate.go` and `go/func.go`: a
  scrutinee that reads the match's own place and comes out open is read
  again on a later pass, and Go holds the peer for the scrutinee alone.
- `go/constraint.go`: `readsPlace` reads a pending bound's arguments.
- Rows sr51 to sr56 of `test/spec/def-path.tsv`, and two rows of
  `test/spec/constraint-must.tsv`.

### A relative path in `must`'s condition reads its own place too

#917, in both engines. A relative path in a `must`'s condition that
reaches the place the `must` stands at reads the field as an absolute
one does, so `v: must({x: .name}, "m")` refuses
`{"v": {"x": "B", "name": "a"}}`, and `must({x: 1, y: .x}, "m")`
refuses a value with no `y`, where both engines passed the check.

- `ts/src/val/ConstraintVal.ts` and `go/constraint.go`: `readsPlace`
  takes the path a relative reference resolves to.
- Rows sr27 to sr50 of `test/spec/def-path.tsv` hold the relative
  reads, with a `match` whose scrutinee is `.order.status`, which both
  engines already read.

### A `match` or a `must` reads its own place

#818 and #895, in both engines, as the definition reads them. A path in
a `match`'s scrutinee, or in a `must`'s condition, into the place the
term stands at reads what the rest of the document holds there, without
the term's own arms. So
`order: match($.order.status, "shipped", {trackingNo: string}, {})`
picks its arm by the record's own `status`, where both engines never
settled it: `{"order": {"status": "placed"}}` is valid, and a shipped
record with a `trackingNo` of `7` is invalid in every mode, where
`--partial` admitted it. `v: must({x: upper($.v.name)}, "m")` holds `x`
to the upper case of the record's `name`, `must({x: 1, y: $.v.x}, "m")`
refuses a value with no `y`, and `must({x: $.v.x}, "m")` admits
`{"x": 1}`, which both engines refused.

- `ts/src/val/MatchFuncVal.ts` and `go/func.go`: `match` drives its
  scrutinee with its peer held at its own place.
- `ts/src/val/ConstraintVal.ts` and `go/constraint.go`: `must` holds
  back a condition that reads its own place until its peer is known,
  then reads a fresh copy of it with the peer held there.
- `ts/src/val/RefVal.ts` and `go/ref.go`: a path a held value answers
  reads that value, not a recursion into its own place.
- Rows sr0, sr1, sr6, sr7, sr9 to sr11 and sr15 to sr23 of
  `test/spec/def-path.tsv` leave `spec/ledger.tsv`, whose bound falls
  from 217 to 201.

### Host values on the command line: `--var` and `--var-text`

#862, task HV1 of the language plan, in both commands. A document that
reads `$name` could be evaluated from a program and not from a shell.

```sh
$ aontu --var env=prod --var n=3 v.aontu
```

- **`--var name=value` reads the value as aontu source**, so `n=3` binds
  an integer and `env=prod` a string; **`--var-text name=value` binds
  the text as it stands**, for a short commit hash that may be all
  digits.
- **Every verb that evaluates a document takes them**: the bare command,
  `vet`, `subsume`, `breaking`, `trim`, `model get`, `why` and `set`,
  `hash`, `jsonschema`, `view`, `relations`, `reaches`, `trace`,
  `render`, `template`, `allow` and `agentsmd`. An include reads them as
  the document does; a package evaluates with none.
- **A binding is refused as a usage error, exit 2**, when no document
  named on the command line reads it, when it is malformed or bound
  twice, when its source doesn't evaluate on its own or loads a file,
  and when it still reads a path or a variable. A template, a folder or a
  document that doesn't parse can't say what it reads, so a run with one
  refuses no binding as unread.
- **`--vars <file>` binds each top-level key of a document of values**,
  task HV2, as its value's canon. A key that no document reads is
  accepted, by ruling 29, so one file serves several documents. The
  file is evaluated on its own and loads nothing, and a name it binds
  that a `--var` binds too is refused as bound twice.
- **`fmt`, `publish` and the package verbs refuse the options.**
- **The REPL takes them when it starts**, task HV3, and refuses none as
  unread, since no document is there yet to read it. **The MCP server's
  tools take `vars` and `varsText`**, objects of names to strings,
  refused as the options are, and `hash` and `breaking` name them in
  their reports as the command line's do; `jsonschema_import` evaluates
  no aontu document and refuses them.
- **`hash` and `breaking` name the bindings**: a `bindings` list in the
  JSON report, an `under:` line in `breaking`'s text, and a note on
  stderr beside `hash`'s text, which stays the hash alone.
- **A bound value is sited at the option that bound it**, so a conflict
  frames `--> --var n:1:1` over the value's own text.
- The engines take the bindings as an option: `hostVars` in TypeScript,
  `HostVars` on Go's `Aontu`, `VetOptions`, `SubsumeOptions` and
  `PatchOptions`. **Go's `PolicyCompatTrust` takes them as a fifth
  argument**, and Go's new `VarNames`, `HoldsReference` and
  `MemberCanons` are what its command reads documents and files with.

### A relative reference in a later argument reads from the call's place

#871 and the second case of #868, in TypeScript. The parser pathed every
argument of a call after the first as an element of the argument list,
so a relative reference in it read from the wrong place:
`x: { b: 2, d: sub(5, maybe(.b)) }` left `d` unresolved, with a climb
`..y.b` it was absent in silence, and `match(.a, above(.b), true, false)`
never settled. An argument that is no map or list now reads from the
call's place, as the first did and as the Go engine reads it; a map or
list argument keeps its path, which a template's `key()` reads. Six rows
in `test/spec/maybe.tsv` pin the shapes.

### An unknown call is refused wherever it stands

Decision 77 (#870), in both engines. A call to a name that is no
built-in, `unknown_function`, or with the wrong count, `func_arity`, was
refused where it stood alone and read in silence as a value that admits
nothing elsewhere: `filter($.xs, length(3))`, with the retired name of
`len`, answered `[]`, and `match`, `nof`, `when`, a disjunction's arm and
`maybe` did the same. Both are decided when the document is read, so the
document is now refused before evaluation, as an unbound `_` is.

- **A document that held one in those places changes answer**, from a
  value to a refusal. `vet` of such a schema answers `error`.
- **A declaration's body is checked too**, used or not, and its call is
  reported at the map that declares it. Of several calls, the one
  reported is the least by path.
- **`maybe()` with no argument is left to evaluation**, since it is how
  canon writes an absence.
- **The JSON Schema how-to's example of `must` was itself such a call**:
  `must((v) => 0 <= v, "…")` is six arguments, and exported as `{}`.
  It is now `must(min(0), "…")`, which crosses as `allOf` of its trial.
- Rows x2250 to x2252 of `test/spec/def-call.tsv`, a wrong count in a
  template nothing reaches, enter `spec/ledger.tsv`, whose bound rises
  from 219 to 222: the definition reads that template as nothing and
  moves.
- The JSON Schema export row for an uncollected nil uses `-"x"` in
  place of a call that the check now refuses.
### A disjunction drops an arm that holds a written `nil` the value must fill

#907, in both engines. An arm whose meet with the data leaves a written
`nil` at a member the value must have, a key that isn't optional or a
list's element, refuses, as ruling 54 reads it. So `v: {x: 1} | {x: nil}`
admits `{"v": {"x": 1}}` and generates it, where both engines refused it
as `literal_nil`, and `[1] | [nil]` admits `[1]`. `must` and `nof` over
such a disjunction follow, and Go's `nof(1, {x: 1} | {x: nil})`, which
refused `{"x": 1}`, now admits it as TypeScript did.

- Rows tn9 to tn11 of `test/spec/def-trial.tsv` and nl204 to nl212 of
  `test/spec/def-path.tsv` leave `spec/ledger.tsv`, whose bound falls
  from 226 to 214.

### The definition reads a `match` or a `must` that reads its own place

Decisions 63 (#818) and 76 (#895), in the definition only. A `match`
whose scrutinee, or a `must` whose condition, holds a path into the
place the term stands at reads what the rest of the document holds
there, without the term's own arms (`Val.dropSelf`). So
`order: match($.order.status, "shipped", {trackingNo: string}, {})`
picks its arm by the record's own `status`, and
`v: must({x: upper($.v.name)}, "m")` holds `x` to the upper case of the
record's `name`. No engine changes: both still wait on such a `match`
and leave such a path unread.

- Rows sr0 to sr26 of `test/spec/def-path.tsv` hold #818's four records
  and five `must` cases. The `must` cases move from the trial fragment,
  whose reader reads no path, where they were tq0 to tq14.
- `spec/ledger.tsv` drops tq0 to tq8 and takes the sixteen sr rows both
  engines answer otherwise. Its bound rises from 219 to 226.

### The definition reads a conflict anywhere in a tried argument as both engines do

Decision 74 (#892), in the definition only. An argument a trial tries
against a value, a branch of `nof`, `when`'s condition and branches and
the conditions of `contains` and `filter`, admits nothing where it holds
a conflict anywhere, as one at its top does, so `nof(1, {b?: 1 & 2},
{x: 1})` admits `{"x": 1}`, one branch counting. The definition read
such a conflict at the member it stood in, as a written `nil`. A call
the reading couldn't make, a list too long for its size and a
preference clash count too, and a written `nil` still stands. No engine
changes.

- Rows td93 to td95 of `test/spec/def-trial.tsv` leave `spec/ledger.tsv`.
- Rows tl0 to tl20 of the same fragment hold both engines to `when`'s
  branch and condition, the conditions of `contains` and `filter`, and
  the three clashes in a branch of `nof`.
- Rows nl204 to nl212 of `test/spec/def-path.tsv` hold an arm that
  holds a written `nil`, which both engines keep once the data meets it
  (#907), and join the ledger under that issue. Its bound rises from
  213 to 219.

### `must` reads a written `nil` in its condition where it stands

Decision 75 (#894), in both engines. `must`'s builder refused every
value, `invalid-arg`, when its condition held any `nil` below its top.
It now refuses only for a conflict's `nil`, so a written one stands as
ruling 54 reads it anywhere: `must({b?: nil}, "m")` admits a value
without `b` and refuses one that supplies it, and `must({b?: nil & 1},
"m")` reads the same. A condition that is itself `nil`, `must(nil,
"m")`, is unchanged.

- Rows tn0 to tn5 and tn12 to tn14 of `test/spec/def-trial.tsv` leave
  `spec/ledger.tsv`, whose bound falls from 222 to 213.
- Rows tn9 to tn11, an arm that holds a written `nil`, stay in it under
  #907: both engines keep such an arm once the data meets it, outside
  `must` too.

### The coverage gate passes again in both engines

ADR-002 holds both engines at 100% coverage, and the daily run's gate
had failed every night since 2026-11-09. No behaviour changes.

- **Two shared rows** cover what no row reached: `a:@""`, an empty
  include path, which both engines refuse as `multisource_not_found`,
  and a path written before the list element it reads, which holds a
  path of its own.
- **Code that can no longer run is gone.** A non-string spec in
  TypeScript's file resolver and a null one in its include guard cannot
  arrive since `@` takes only the string right after it, and a
  constraint's `musts` is never absent. Go's `boundArgStart` takes only
  the call it is always given.
- **TypeScript's two hole walks are one**, `holeIn`, as Go's are.
- **Unit tests** cover Go's `HasUnknownFunction`, a wrapper whose
  other arguments wait, and the recursion guard in TypeScript's
  `subsume`, handed a recursion that is its own definition, which no
  parsed document holds. Go's twin of that guard and its path-cycle
  checks carry justified ignore markers: the alias-cycle rule refuses
  what they catch before evaluation.
- Two TypeScript files hid the wrong lines from the report: a function
  added before the export list had taken the export list's ignore
  comment, and a longer list outgrew its count.

### Rows hold both engines to a written `nil` and a path in `must`'s condition

Findings of decision 62's build. No engine changes.

- **Rows tn0 to tn17 of `test/spec/def-trial.tsv`** put a written `nil`
  below the top of `must`'s condition. The definition reads it where it
  stands, by ruling 54, so `must({b?: nil}, "m")` admits `{"x": 1}`.
  Both engines refuse every such value with `invalid-arg`, and the
  twelve rows they answer otherwise enter the ledger under #894.
- **Rows tq0 to tq14** put a path in `must`'s condition into the value
  under trial. Both engines leave it unread and pass the check, where
  the definition reads `error` through a call and `invalid` beside a
  missing member. The nine rows that differ enter the ledger under #895,
  which awaits a ruling, and the ledger's bound rises to 222.

### The definition reads a conflict anywhere in a trial's eager argument

Decision 62 of `sketch/DEFINITION.0.md` (#535). No engine changes.

- **A conflict anywhere in an argument both engines read as they build
  a trial makes the document an error**, where the definition looked
  only at the argument's top. `must({b?: 1 & 2}, "m")`, with a conflict
  at an optional member, and `must(len(1) & [1, 2], "m")`, whose list
  is too long for its size, are errors, as both engines answer. The
  same reading covers a size, the count of `nof` and of `contains`, the
  source of `filter` and the scrutinee of `match`.
- **`Decls.clashes` reads the argument's staged normal form whole**
  (`Val.staged`, `Val.illFormed`). A conflict in a spread still refuses
  only a member it's tried on, an arm that holds one drops, and a
  written `nil` stands.
- **Rows td0 on of `test/spec/def-trial.tsv`** hold both engines to it,
  beside the arguments both read later, which a conflict below their top
  doesn't make an error.
- **Rows td93 to td95 enter the ledger under #892.** Both engines read
  a conflict below the top of a `nof` branch as a branch that admits
  nothing, where the definition reads it where it stands. Decision 74
  records the question, which awaits a ruling, and the ledger's bound
  rises to 201.

### Rows hold both engines to a destructure over a term that isn't a load

P10 of `sketch/DEFINITION.0.md`. No engine changes.

- **The oracle's printer writes a destructure over any term**, as
  `{ %a } = { "a": 1 }`, where it wrote only one over a load.
- **Rows ds0 to ds14 of `test/spec/def-alias.tsv`** destructure a map, a
  number, a name, a name taken under another, and two names. The
  definition reads each as a call the reading never makes, an `error`,
  and both engines refuse each with `import_not_exported`.

### Rows hold both engines to the alias shorthand

P10 of `sketch/DEFINITION.0.md`. No engine changes.

- **Rows sh0 to sh17 of `test/spec/def-alias.tsv`** write a schema with
  the shorthand `{ %a %b }`. The definition reads the set as the map
  that binds each name under its own key, and both engines answer every
  row as it does. The names are apart by spaces or by commas, one
  stands alone, and one set sits under a key, each in the three modes
  of `vet`.
- **P2's status in the design note is corrected**: `open()` and
  ADR-045, 046 and 053 were already built, so P2 waits only on the
  engines.

### A big decimal past the exactness budget is no value in the definition

The rest of decision 70 of `sketch/DEFINITION.0.md` §7. No engine
changes, and no generated row moves.

- **The budget is part of `BigDecimal`'s type** in
  `spec/Aontu/Data.lean`: at most 4096 coefficient digits and a scale
  of at most 4096 either way. A literal, a computed answer or a number
  the data writes can't be a big decimal past it.
- **`BigDecimal.normal` answers none past the budget.** A big decimal's
  arithmetic reads its arguments whatever their size and holds only its
  answer to the budget, as both engines do.
- **Three theorems of `spec/Aontu/Written.lean` now set big decimals
  aside alongside floats**: a big decimal's rounding can pass the
  budget, as `0d1e8192` would.
- **P1 of the definition has landed.**

### The definition reads a number the data writes, in each read mode

Decisions 70 and 71 of `sketch/DEFINITION.0.md` §7. No engine changes.

- **`NumText.read` in `spec/Aontu/Read.lean` reads a number as JSON
  writes it.** Without `--exact-numbers` it goes through the nearest
  double: `1e2` is an integer and `1.0` a float, while
  `9007199254740993` and `1e400` are no number. Under
  `--exact-numbers` it reads the exact value within the exactness
  budget: `1.0` is an integer and `1e400` a big integer, while
  `1e-4097` is past the budget and no number.
- **`vetText` reads data as written**: `error` where the schema doesn't
  stand, `invalid` where the mode reads a number as no number, and
  `vet` otherwise. `vetText_iff` proves it computes `VetText`.
- **Rows n0 to n203 of `test/spec/def-verdict.tsv`** read 20 numbers
  against each number kind, and a fraction of 4096 digits and one of
  4097 against `number`, in both modes. Both engines answer every row
  as the definition does.

### A preferred arm keeps its records through a ranked meet

Both ports, fixing what #863 broke.

- **A preferred arm keeps the records on its preference**, `meta`,
  `deprecate` and the rest, where a ranked meet rebuilds it:
  `x: (meta(*1, {title: "t"}) | 2) & (integer | **3)` canons as
  `{"x":meta(*1,{"title":"t"})|2}` again, where since #863 it was
  `{"x":*1|2}`. `vet` of its `deprecate` twin against `x: 1` warns
  `deprecated` again.
- **A lone surviving arm keeps them on its value**:
  `x: (meta(*1, {title: "t"}) | 2) & (1 | **3)` is
  `{"x":meta(1,{"title":"t"})}`.
- Four new rows in `pref.tsv` hold it in both ports.

### A path in an arm reads its member as the data narrows it

Both ports, fixing what #863 broke and part of #700.

- **A path in a disjunction's arm reads the member the arm meets.**
  `x: ({a: integer, b: .a} | null) & {a: 1}` is `{"x": {"a": 1, "b":
  1}}` again, and over `{a: 1, b: 2}` the arm refuses the data again.
  Since #863 both ports read `a` as the arm wrote it, `integer`, so
  `b` stayed `integer` and the second document passed.
- **A path in a lone preference's value reads the same**:
  `x: *{a: integer, b: .a} & {a: 5}` is `{"x": {"a": 5, "b": 5}}`,
  where `b` stayed `integer`.
- **lp21 and its twin leave the ledger**, and its bound drops from 200
  to 198. Five new rows in `pref.tsv` hold the reading in both ports.

### A path in a lone preference reads its value

Ruling 40 of `sketch/DEFINITION.0.md` §7, with ruling 53. Both ports,
part of #700, #702 and #704.

- **A path inside a preference's value reads the value.**
  `x: *{a: 1, b: .a}` is `{"x": {"a": 1, "b": 1}}`, where both ports
  refused it as `ref`. `vet` reads data that matches the default, or
  none, as `valid`, where both ports read it as `incomplete` or
  `invalid`.
- **The parent arm lifts the default as read on its own.** Over
  `x: *{a: 1, b: .a}`, `{a: 2, b: 3}` passes and `{a: 2, b: "s"}`
  doesn't, where both ports passed it. Under `vet`, data that
  overrides the default through its path, `{a: 1, b: 2}`, takes the
  parent arm, where both ports read it as `incomplete`.
- **Lone preferences of one rank met at one place read as their
  meet**: `x: *{a: 1, b: .c} & *{c: 2}` is
  `{"x": {"a": 1, "b": 2, "c": 2}}`, where both ports refused it as
  `ref`.
- **118 rows leave the ledger**, 67 under #700, 12 under #702 and 39
  under #704, and its bound drops from 318 to 200. 13 new rows in
  `pref.tsv` hold the rulings in both ports.

### Preferences of different ranks meet as layers

Rulings 41 and 42 and decision 43 of `sketch/DEFINITION.0.md` §7, closing
#714. Both ports.

- **A weaker default stays under a stronger one.** Where a preference
  meets one of another rank, or a disjunction, the side whose default
  ranks stronger goes outermost and the other meets each of its arms,
  as the definition's `meetNodes` does. Both ports kept the stronger
  preference alone.
  - `**1 & *integer` defaults to `1`, where both ports generated nothing.
  - `*{a: 1} & **{b: 2}` is `{"a": 1, "b": 2}`, and requires `b`.
  - `(*1 & **7) & neq(1)` is `7`: the weaker default comes back where
    a meet overrides the stronger one.
  - `*1 & **7` canons as `*1|**7|integer`, where it was `*1`.
- **An arm that wasn't a default stays one.** `(*1 | 2) & *integer`
  defaults to `1`, where both ports generated `2`, and
  `(1 | 2) & *integer` has no single default, where both ports refused
  it as `empty`.
  A disjunction folds only the defaults the rank rule picks.
- **A meet of two disjunctions lists their defaults first**, as the
  definition's normal form does: `(number | *1) & (number | *1)` canons
  as `*1|number`, where it was `number|*1`. Generation is unchanged.
- **A path in a disjunction's arm reads that arm** while the
  disjunction meets it, so `hosts: {a: {name: "x", url: .name}} |
  {a: {url: string}}` takes `{"a": {"name": "x", "url": "y"}}` through
  the second arm, where both ports left it `incomplete`, as part of #700
  asks.
- **40 rows leave the ledger**, all 22 under #714 and 18 under #700,
  and its bound drops from 358 to 318. Eleven hand-written rows of
  `pref.tsv`, `view.tsv`, `views.tsv` and `why.tsv` that pinned the
  single winner now pin the layers.

### A recursive position met in its own place unfolds as far as the data goes

The last part of the alias-cycle rule, decision 7 of
`sketch/DEFINITION.0.md` §7, closing #357. Both ports.

- **The data at a recursion's target no longer drives it without
  end.** In `a: {b: {c?: $.a.b}}`, the data at `a.b` is part of what
  `$.a.b` names, so each expansion copies it a level down. Both ports
  expanded against that copy until the budget ran out, as
  `unify_cycle`. A residual now drops a copy its own target's expansion
  made, so it unfolds only where the data reaches. Against
  `{"a": {"b": {"c": {}}}}` the answer is `incomplete`, as
  `recursion_unexpanded` at `$.a.b.c.c`, and `valid` under `--partial`.
  A copy that meets data it disagrees with is `invalid`.
- **Rows p144 to p146 leave the ledger**, and its bound drops from 361
  to 358. Twelve shared rows in `test/spec/recursion.tsv` pin the
  shapes, and the definition gives each of their verdicts too.

### A name or a path that reaches itself with nothing between is refused

Phase 2 of `admin/issue-plan.md` begins with the alias-cycle rule,
decisions 1, 2 and 7 of `sketch/DEFINITION.0.md` §7. Both ports.

- **The rule is checked before evaluation.** A name or a path that
  reaches itself with no key and no element between is refused as
  `path_cycle`, sited at the reference that starts the cycle. That
  covers `%U = %U` and `a: $.a`, which both ports answered by running
  out of steps (#354, #357), `%T = %T | 1` and `%T = nof(0, %T)`, which
  both ports ran (#361), two names that reach each other through trials,
  which the ports answered differently (#329), and a trial that reads
  only its own name met with a container, which crashed TypeScript
  (#360). A recursion through a map's member, a list's element or a
  spread's template is unchanged.
- **33 rows leave the ledger**, and its bound drops from 394 to 361.
  `subsume` answers `error` for a self-reading document; #774 tracks
  that the answer carries no finding.

### `@` takes only the string right after it

Ruling 69 settles #502. Both ports.

- **What follows the string meets or joins the loaded value.**
  `a: @"./b.aontu" | 3` is `(@"./b.aontu") | 3`, and
  `@"./base.aontu" & { port:8080 }` meets the file with the map. Before,
  `@` took everything after it as its operand: TypeScript crashed on such
  a document, and Go refused it as a source not found that it didn't
  name.
- **Anything else straight after `@` is refused where it stands**, as the
  new code `include_operand` (class `parse`): a parenthesis, a number, a
  map, or nothing. `@("./b.aontu")`, which TypeScript loaded and Go
  refused, is now refused by both.

### The definition reads every term as written alike itself

Phase 1 of `admin/issue-plan.md`, the definition's quick wins. No
engine changes.

- **`Val.beq` has a case for every constructor** (#826). It read `map`,
  `list` and `_` as unlike themselves. `Val.beq_refl` in
  `spec/Aontu/Meet.lean` now proves that every term is written alike
  itself, so a constructor added without its case fails the build. No
  generated row moves.
- **Rows dr27 to dr29 of `test/spec/def-call.tsv` hold `relate` over a
  map that holds a hole** (#828), where they repeated dr21 to dr23. Both
  engines answer `error`, as the definition does.

### Go keeps a loaded file's names to itself, and both ports answer two more shapes alike

Phase 1 of `admin/issue-plan.md`, the quick wins in Go and in both
ports. Each fix comes with the shared rows or twin tests that pin it,
each answered alike by both engines.

- **A file loaded at the root keeps its names to itself** in Go, as in
  TypeScript (#514, #730, #804). Go kept a map's declarations on the
  map, so loading a file merged them into the document's: the
  document's own declaration was left in the output or met the file's
  of the same name, the file's published names became the document's,
  and a document that loaded a file holding a destructure was `nil`.
  Nineteen rows in `test/spec/alias.tsv` hold these shapes.
- **`nom` refuses the empty style** in Go, as TypeScript and the
  definition do: `nom("a_b", "")` is `invalid_arg`, where Go read it as
  no style and answered every spelling (#451).
- **`--canon` refuses a call to an unknown function** as evaluation
  does, in both ports, where it printed `nil` and exited 0 (#833).
- **A made default's clash is sited at its member and the `pref()`
  call**, in both ports: `b: pref(1 | 2)` is `$.b` framed at `1:4`, where
  TypeScript gave no source position and Go sited it at `$` (#832).

### TypeScript answers seven shapes as Go and the definition do

Phase 1 of `admin/issue-plan.md`, TypeScript's quick wins. Each fix
comes with the shared rows that pin it, each answered alike by both
engines.

- **`split` of the empty text at a pattern** is one empty field, `[""]`,
  at every pattern but the empty one (#447).
- **A biginteger `upper` or `lower` index** is one wherever it fits
  int64, as the integer of the same value is (#439). Go: a length near
  the int64 limit no longer wraps the span's end below its start.
- **`pack` meets the instances a repeated key makes**, riders included,
  where it kept only the first (#466).
- **A path step is checked before it is read**: a variable bound to
  `null` names no step, and a list answers only to a canonical decimal
  index, so `$.q."length"` is `no_path`, not an internal error (#471).
- **A `match` result reads its relative paths where the selection
  stands**, the default's too, where it read below a `NaN` step (#698).
- **A member's climbing address under an in-place template link** reads
  from the member, so `..b` and `...b` link as they do for a template
  reached by a path (#752).
- **The language server's diagnostics are plain text**, the detail line
  and the hint, as Go's are, with no colour escapes or source frame
  (#834).

### The repository's checks catch what used to slip through

No engine changes. Four gaps in the repository's own checks are closed
(phase 1 of `admin/issue-plan.md`).

- **The Go sources stay in gofmt's layout** (#813). `gofmt -w` ran over
  `go/`, which changed whitespace and one import's order, and
  `TestGoSourcesAreGofmtClean` in `go/gofmt_test.go` now fails on any
  file gofmt would change. `make gofmt` lists those files, and
  `make quick` runs it.
- **A damaged prompt-log entry fails its branch** (#611).
  `ts/test/prompt-log.test.ts`, in the group every push runs, fails on
  an entry whose fence is left open or that holds other than one fenced
  prompt. It found one entry woven into the next by a union merge, and
  that entry is restored from the commit that added it.
- **The prose gate sees the whole reference** (#443). The `esc`
  example's output spelled a tag in entities, which Vale read as an
  element, hiding 52 alerts. The example now escapes `"x < y & z"`, the
  count is re-measured at 5,502, and a docs check fails on any gated
  fence that spells a tag in entities.
- **Seven closed fixes have their rows** (#836): ten in
  `test/spec/gen-key.tsv`, eight in `test/spec/rel.tsv` and one in
  `test/spec/rest.tsv`, each answered alike by both engines. The
  reference no longer cites #488 as open, and the retired
  `refer_address` hint says `refer()` is now `relate()`.

### The definition says each thing once

The definition and its oracle only. No row, engine or reading changes:
every row the oracle prints is byte for byte what it printed before.

- **Restated definitions and theorems are gone.** `Val.conj` was
  `Val.conjuncts`, `keptAt` was `keptTerms` over data, `visibleElems`
  was `visibleSpread`, and `Val.choosesArm` was `Val.isNode`; each pair
  is now one. So are the theorems proved twice: `Val.unride_checkableA`,
  `foldl_meet_unguardedRefs`, and the `lookup_mem` that Meet and Check
  each proved. `landing`, which `Decls.landingD` superseded, is
  removed, with `Fn.computes`, `Leaf.toKind`, `checkSpread` and
  thirteen lemmas nothing used, and `Decls.isEmpty_false_iff` gives way
  to core's `List.isEmpty_eq_false_iff`.
- **`dead_sound` is derived** from `dead_refuses` and `judge_unique`, a
  term refused everywhere admitting nothing, where it was a second
  induction over the same cases.
- **`Val.checkableB` is `Val.checkableAB` and no name read**,
  `v.checkableAB && v.refs.isEmpty`, where it was a second traversal
  of every term written out beside the first; `Val.Checkable.toA` is
  one line.
- **One traversal, `Val.holds`, asks whether a term holds a node of a
  kind.** `Val.unmade`, `Val.holdsKey`, `Val.idents` and `callPairs`
  each name the node they look for, where each was a traversal of its
  own.
- **The schema's own reading needs nothing of the checker.** It decides
  only the `error` class, which `vet` computes on any document
  (`vet_error_iff`), so `vetA_iff` asks only of the reading with the
  data, and `vetA_iff_of`, `vetA_iff_reads`, `vetP_iff_reads`,
  `Decls.readsAB` and `Decls.readsPB` are gone. The oracle's cases ask
  `Decls.readsPD`.
- **A helper that rewrites each value is read once.** Fifty-one
  membership lemmas, `mem_untriedFields` and its kin, were each an
  induction of their own over a helper that is `List.map` in effect;
  each is now one line from the helper's two equations, through
  `mem_mapFields`, `mem_mapItems`, `mem_mapArms`, `mem_mapPairs` and
  `mapSpread_eq` in `spec/Aontu/Syntax.lean`.
- **The oracle's cases share their helpers.** The 36 helpers its case
  lists each wrote for themselves, `int`, `str`, `m` and their kin, are
  written once in `Case`, and 604 copies are gone. One `verdictLines`
  prints a case's rows in the three modes, where four printers each
  wrote them out.
- **`judge_unique` reads each kind and bound once.** Its twenty kind
  rules and sixteen bound rules each had an alternative of their own,
  the same three lines over a different name; they share six now, and
  the proof is a hundred lines shorter.
- **One tactic, `judge_rebuild`, rebuilds a judgement rule by rule.**
  `judge_root` and `judge_of_follows` each wrote out the same 114
  alternatives.
- **Two case lists are certified.** `armCallCases` and `optCallCases`
  printed 51 `verdict` rows, x2271 on, with no theorem tying them to
  `Vet`; `arm_call_verdict_exact` now does, as their neighbours'
  theorems do.
- **`map_le` depends on no axiom**; it depended on `propext`. The
  lookup lemma it rests on is now the one proved without it, and
  `spec/Aontu/Axioms.lean` pins the smaller set.

### `gen(spec)` says how a value is written

Both engines, a bundled model and shared rows. An addition to the
language.

- **`gen(spec: string|map) : annotation` is a new builtin.** It is
  written as a term of a meet, `float & gen({ significant:2 })`, and its
  record rides the value it meets, through meets, reference copies and
  spreads. A string is the record's `form`, so `gen("key")` is
  `gen({ form:"key" })`, and canon writes the record.
- **Each type of value has a standard set of options**, each with a
  default that leaves the output as it is, published as the new bundled
  model `aontu:gen`. A record must unify with the set of its value's
  type, and one that does not refuses the meet with the new code
  `gen_option`. So an annotation admits the values of the types that
  take its options, and an arm of a disjunction that does not take
  them drops.

  | Type | Options |
  |------|---------|
  | `number`, `integer`, `float`, `biginteger`, `bigdecimal` | `significant`, `places`, `as` |
  | `string` | `case`, `empty` |
  | `boolean` | `as` |
  | `null` | `empty` |
  | `path` | `form` |
  | `map` | `keys`, `empty` |
  | `list` | `empty` |

- **`significant: n` and `places: n` round a number** to `n`
  significant digits, or to `n` digits after the point: the decimal the
  number shows, a tie to the even digit, in the number's own leaf.
  `3.14159 & gen({ significant:2 })` generates `3.1`, and `2.675` at
  two places generates `2.68`. A record that gives both rounds once.
  Each engine rounds the digits itself, since JavaScript and Go break a
  tie differently.
- **`as: "string"` writes a number as a JSON string**, and with
  `places: n` as plain decimal notation with exactly `n` digits after
  the point: `24 & gen({ places:2 as:"string" })` generates `"24.00"`,
  the fixed-scale form money crosses JSON in. A boolean takes
  `as: "number"`, which writes `1` and `0`, and `as: "string"`.
- **`case` writes a string** as `upper()` or `lower()` answers it.
- **`empty: "omit"` leaves an empty value out** of the map or list that
  holds it: `""`, `null`, a map that writes no member, and a list that
  writes no element. An optional key already did this for an empty map
  or list.
- **`form` chooses how an address is written**: `"absolute"` from the
  root, `"pointer"` as a JSON Pointer, and `"key"` as its last segment,
  so `path($.a.b) & gen("key")` generates `"b"`. The default of `form`,
  and of `case` and `keys`, is `"verbatim"`.
  A relative address is resolved from the place its value is generated
  at. One that climbs above the root is refused with the new code
  `gen_address`. A pointer writes a key that holds `~` or `/` as `~0`
  or `~1`, as RFC 6901 does.
- **`keys` writes a map's keys in a naming style**, each as `nom()`
  answers it: `{ orderId:7 } & gen({ keys:"snake" })` generates
  `{"order_id":7}`. Two keys that would be written as one key are
  refused with the new code `gen_key_clash`.
- **`custom` is an expression that writes the output**, in every
  type's set. The hole `_` in it stands for what the value writes
  without it, so the record's other options are applied first, and the
  output is what `apply()` makes of that:
  `path($.fs.etc) & gen({ form:"key" custom:"urn:node:" + _ })`
  generates `"urn:node:etc"`, and
  `["a" "b"] & gen({ custom:join(_, ",") })` generates `"a,b"`. The
  expression stands alone and reads nothing else of the document. One
  that gives no output is refused with the new code `gen_custom`, and
  its output is held to the checks a document's own generation runs,
  so a relation it declares `acyclic()` that loops gives none.
- **An option is read where the document is written and nowhere
  else.** A reference, a call, `+`, a constraint, a size, a fold, a
  containment, the test that every arm of a disjunction generates
  alike, `vet`, a view and the JSON Schema export all read the value.
  So `vet` does not report what only writing refuses. An option is read
  as a value too: `significant:$.precision` reads the number
  `precision` holds, whatever record that number is written with.
- **Two annotations on one value unify their records.** Records that
  disagree refuse the meet with the new code `gen_conflict`, where two
  `meta()` records are kept side by side.
- **Canon and the hash form write the annotation** after the value it
  rides, as the last term of its meet:
  `3.14159&gen({"significant":2})`. A document's hash moves when an
  annotation does.
- **`annotation` is a new result word** of the call surface, in
  `test/spec/signature.tsv`. It is not a kind a document can write.
- `aontu jsonschema` reports an annotation as a loss, `gen`.
- **The definition holds a number's options**, `Number.rounded` and
  `Number.written` in the new module `spec/Aontu/Written.lean`, with
  `Number.rounded_isSome`, that only a float has a rounding its leaf
  does not hold. The oracle writes 123 rows from it, `gs0` and `gw0`
  on of `test/spec/def-gen.tsv`, and both engines answer each as the
  definition does. The annotation itself, and the options of the other
  types, are not yet terms of the definition.
- Two guides use the options: [Carry exact money over
  JSON](docs/how-to/carry-exact-money-over-json.md) writes the wire
  string from the value, and [Model a file
  system](docs/how-to/model-a-file-system.md) writes each parent as a
  key.
- Pinned by `test/spec/annotation-gen.tsv`, 595 rows that both engines
  answer alike. The design note is `sketch/GEN.0.md`.

### A how-to guide models a microservices architecture

Documentation only.

- **[Model a microservices
  architecture](docs/how-to/model-a-microservices-architecture.md)** is
  a new guide: services and the stores they own as two tables, with the
  dependencies encoded as relations. `needs` is
  `relate($.type.Callable) & acyclic()`, so a dependency names a
  declared service on the core tier and calls never loop, and `owns`
  and `owner` are each other's `inverse()`, so a store has one owner.
  The guide asks what a service can reach with `aontu reaches`, draws
  the tree and the layers with `aontu view`, and writes the
  dependencies as names with `gen("key")`. Every transcript on the page
  is executed.

### A how-to guide models a file system

Documentation only.

- **[Model a file system](docs/how-to/model-a-file-system.md)** is a new
  guide: a base type `Node`, two subtypes `Folder` and `File`, and a
  `parent` relation whose target must be a `Folder`, written
  `relate($.type.Folder) & acyclic()`. Every transcript on the page is
  executed. The model reads only with the subtypes written above the
  base type, which the page reports with its issue (#778).

### A document reads alike in whatever order it is written

The definition, shared rows and the register. No engine changes.

- **Order independence is a recorded rule** (ADR-081). The members of a
  map, the statements at one path, the sides of `&`, the arms of `|` and
  a document's declarations may be written in any order, and an order
  dependence in a port is a defect.
- **The definition states it**, in `spec/Aontu/Reorder.lean`.
  `Val.Reordered.judge` proves that two terms which are one value in two
  orders admit and refuse the same data, `judge_env_of_perm` proves the
  same of declarations, and `OrderIndependent` is the contract a verdict
  is held to. The proof for the verdict itself is owed.
- **Twenty-seven rows hold the ports to it**, `od0` to `od26` of
  `test/spec/def-path.tsv`: one document in three orders, which the
  definition reads alike. Both ports answer three ways (#778), so
  fifteen of the rows are in `spec/ledger.tsv`, its bound raised by
  fifteen.

### A graph atom leaves the value as it is (#816, #750)

Both engines and shared rows. A fix, with changes a document can see in
its canon, its hash and its relation verdicts.

- **`acyclic()` and `inverse(k)` ride the value they meet**, as
  `meta()` and `deprecate()` do, where before they held it. A path into
  a relation an atom governs names what it names without the atom
  (#816): beside `r: relate() & acyclic() & {a: path($.p)}`,
  `relate() & path($.r.a)` is a link to `$.r.a`, where it was
  `rel_unresolved`, and `$.r.a` reads `path($.p)`, where it was
  `no_path`. `+` reads an address an atom governs (#750): beside
  `p: relate() & acyclic() & path($.a)`, `.p + "/n"` is `"$.a/n"`, where
  it generated nothing. JSON Schema export writes such a relation as
  the list or map it is, where it admitted anything.
- **Canon writes the atoms after the value in one order**: `acyclic()`
  first, then each `inverse()` in name order, and an atom written twice
  once. Canon had written them in the order they were met, so one
  relation could have several canons and hashes: `inverse(b) &
  inverse(a)` had one, `inverse(a) & inverse(b)` another, and
  `inverse(a) & inverse(b) & inverse(a)` a third, an order dependence
  ADR-081 rules out. Each relation now has one. A document written in
  that order keeps its canon and hash; one written in another order, or
  with an atom repeated, takes them, so a pin taken from it moves. A
  disjunction an atom rides is written in parentheses,
  `(1|2)&acyclic()`, where canon had written `1|2&acyclic()`, which
  reads back as an atom on one arm.
- **The declarations are read from the finished value**, by the key
  each atom is met at. An atom met with nothing, as in
  `rules: {next: acyclic()}`, declares as one met with a relation does;
  before, it declared only once something met it, so writing it twice
  declared and writing it once did not. One in an alternative the
  document refused declares nothing, where before it declared, and one
  below an unresolved disjunction declares nothing, as a link there is
  no edge.
- Pinned by seventeen rows from `atom-relation-member-is-a-link-target`
  to `undecided-alternative-declares-nothing` in
  `test/spec/relation.tsv`, and nine from
  `hcanon-graph-atoms-one-order` to
  `hcanon-graph-atom-beside-a-disjunction` in `test/spec/hcanon.tsv`.

### `relate` is the one link function: `refer` is removed and `rel` renamed

Both engines, the definition, and shared rows. A breaking change to the
language.

- **`refer(t?)` is removed and `rel(t?)` is `relate(t?)`.** `relate` is
  written on a field whose value is one path, a list of paths, or a map
  of paths nested to any depth. Each path is a checked link, and `t`
  flows into every target. A document that calls `refer` or `rel` is
  refused as `unknown_function`. To migrate, write `relate` wherever
  either was written: on one path the two made the same link.
- **Canon and the hash form write `relate()` where the document wrote
  it** (ADR-080): `relate()&path($.b)`, `relate({"k":1})&[path($.b)]`.
  They had written a `rel()` over a list as a list whose template was
  `&:refer()`, and a link over one path as the bare `path(...)`. So the
  hash now tells a link from a path value that is only data, and the
  hash form reads back to the same edges and the same `aontu relations`
  verdict (#758). The hash of every document that holds a link moves.
- **`aontu model get` writes a relation as canon does.** Its canon view
  is `aontu --canon` at the root again, and its types view gives a
  relation's shape, `[path]`, where it had printed `[&:refer(),path]`.
  Six rows from `query-relation-canon` on in `test/spec/query.tsv`.
- **`subsume` and `breaking` name a relation's template by its call.** A
  finding at a member that a relation's template governs writes the
  template as `relate()`, or `relate(t)`, with whatever the template
  holds beside it, in its expected value and at its general site. Two
  relations whose templates differ are never read as one value. Go's
  site for a link or a relation's template gives its source text and
  length, as TypeScript's does, where Go had given an empty text and
  `-1`. Six rows from `relation-member-template-writes-its-call` on in
  `test/spec/subsume.tsv`.
- **An edge's relation is the key of the field `relate()` is written
  on**, read from the marks canon writes. A link a reference copies to
  another field is a link there, named by that field's key. The engines
  had answered differently for a copy of a `rel()` link. A link copied
  out of a list or a map of links is a link where it lands.
- **A link a reference copies reads a relative address where the copy
  stands**, as the definition reads it, where both engines had kept the
  original's target. So each use of a type links within itself, a copy
  whose address names nothing where it stands is refused with
  `rel_unresolved`, and canon read back links what the copy linked. A
  link a template carries reads its address where the template lands.
  Six rows of `spec/ledger.tsv` came to agree with the definition and
  left it: `j114` to `j116` (#723) and `ll6` to `ll8`. New: 24 rows
  from `ld48` on in `test/spec/def-path.tsv`, which the oracle writes,
  five from `rel-copy-relative-names-nothing-beside-the-copy` on in
  `test/spec/rel.tsv`, and four in `test/spec/graph.tsv`, from
  `edge-relative-copy-of-a-type` and `edge-of-a-canon-relative-copy`
  on. `edge-relative-per-instance` moved: the copy's edge ends in the
  copy.
- **`relate()` works in a spread's template**, as `refer()` did and
  `rel()` did not (#745): `{ &: { parent: relate() } }` links each
  member's one address. It also meets a kind another template wrote
  before it.
- **A link refined by a longer path keeps its edge and its template**
  (#753): `relate({ r: 3 }) & path($.a)` beside `path($.a.x)` is a link
  to `$.a.x`, and `r: 3` lands there, whichever path is written first.
- **A link's refusals are `rel_address` and `rel_unresolved`**, worded
  `Cannot relate value`. `refer_address` is retired and stays
  registered. `refer_unresolved` stays the code `aontu reaches` and a
  tree view answer for a name that is no node of the document.
- In the definition `Fn.refer` is gone and `Fn.rel` is `Fn.relate`,
  read as the relation kind (`relKind`). `callTerm_checkableA` lost the
  two cases of the removed function, no theorem was given up, and the
  oracle writes the rows it wrote, with the call renamed.
- Rows that wrote either call write `relate`. Thirty-five expectations
  moved: the two codes, the wording, canon, and one column.
  Two rows of `test/spec/refer.tsv` are renamed for what they now pin:
  `address-not-a-map` is `address-not-a-map-member`, since a map is a
  bag of addresses, and `hcanon-link-is-a-path` is
  `hcanon-link-writes-its-call`. New: twelve rows from
  `hcanon-relate-one-path` on in `test/spec/hcanon.tsv`, five from
  `edge-of-a-canon-link` on in `test/spec/graph.tsv`, and fifteen from
  `rel-one-address-in-a-map-spread` on in `test/spec/rel.tsv`.
- `canon-calls-are-declared-builtins` in `ts/test/sig.test.ts`, and its
  Go twin, hold every call the shared rows' canon writes to
  `test/spec/signature.tsv`.

### The definition reads module imports

The definition only; neither engine changes.

- A load whose name is bare and whose first step holds a dot, or
  `alias:` and a name, imports a module, which the definition reads as
  the source the calling program supplies for the import as written, a
  pin with it. That source is named by the import and a `/`, so the
  module's own loads read from the module's path. Which source it is,
  and whether a pin or a lock agrees with it, the tools decide; a
  module they can't resolve is one the program supplies no source for,
  an error.
- Rows lm0 on of `test/spec/def-path.tsv` load the projects of
  `test/spec/files` that import a module, `moddefs` new among them, a
  module that declares names, publishes one and loads a file of its
  own; both engines answer every row as the definition does.

### `subsume` reads an open map's missing key against an optional key (#377)

Both engines and shared rows.

- Where the general side declares an optional key and the specific
  side doesn't, an open specific side admits a value there, its spread
  template's or any value, and the general key must admit it.
  `a: {x?: integer}` no longer subsumes `a: {}` or `a: {y: 1}`, which
  admit `{"x": "a"}`, so `breaking` and the publish gate report an
  optional key added to an open map as breaking. A closed specific
  side, and a spread the key admits, as in `a: {&: integer}`, still
  subsume: to add an optional key compatibly, close the map it lands
  in.
- The package tutorial and the publish how-to close their schemas, so
  each next version they publish adds its optional key compatibly.
- The `gen` profile's message for marks that differ reads
  `{"type":false,"hide":false}` for a side with no marks in
  TypeScript, as in Go, where it read `undefined`.
- Four shared rows move to `does_not_subsume`: `optional-added` in
  `test/spec/subsume.tsv` and three in `test/spec/recursion.tsv`.
  Fourteen rows leave the definition's ledger, and its bound is 385.

### A written `nil` among a constraint's arguments is no finding (#809)

TypeScript only, and shared rows.

- A constraint over a written `nil` that no data meets reads as Go and
  the definition read it: `v?: max(nil)` against `{}` is `valid`, an
  optional key left absent, and `v: len(nil)` is `incomplete`.
  TypeScript's walk for findings went into a built constraint's
  arguments and reported the written `nil` there as `literal_nil`, so
  `vet` read each as `invalid`. It now walks only what the constraint's
  `must` checks, as Go's does.
- Eighteen rows join the written-nil cases in
  `test/spec/def-path.tsv`, from `nl186` on.

### A bound over a choice stays an error beside a written `nil` (#798)

Both engines and shared rows.

- A bound whose arguments hold a choice beside a written `nil`, as
  `neq(nil, 1 | 2)` does, is an error, as any bound over a choice is.
  Both engines had read it as `invalid` since a trial over a written
  `nil` began to refuse what it meets, as the change let bounds through
  too.
- Both engines look for a written `nil` in the same places among an
  atom's arguments: in maps, lists and disjunctions, and in the
  arguments of a constraint among them. `contains(any, min(nil & 1))`
  and `unique(len(nil & 1))` refuse what they meet in both, where Go
  read them as an error.
- Twenty-one rows join the written-nil cases in
  `test/spec/def-path.tsv`, from `nl111` on, and one joins
  `test/spec/vet.tsv`.

### `*nil` is an error in both engines (#799)

Both engines and shared rows.

- A preference over a written `nil`, `*nil`, reads as `nil | super(nil)`,
  and neither arm holds a value, so it's the conflict `nil | nil` is:
  `[aontu/empty]`, and `vet` reads the document as an `error` in every
  mode, under a required key or an optional one. TypeScript read
  `x: *nil` as `invalid` and Go as `valid`, and both read `x?: *nil` as
  `valid`.
- `*nil | 1` still reads as `1`: the preferred arm holds no value and
  drops.
- Twenty-one rows join the written-nil cases in
  `test/spec/def-path.tsv`, from `nl90` on.

### A written `nil` met with a value forbids its key (#796)

Both engines and shared rows.

- A written `nil` holds no value, and meets a value in another map as
  itself, where both engines refused the pair with `literal_nil`.
  `a: {k?: 1}` beside `a: {k?: nil}` now evaluates to `{"a": {}}`, as
  `a: {k?: nil & 1}` already did. A key another declaration requires
  still can't be met, and evaluation still refuses it with
  `literal_nil`.
- A trial whose argument settles to a written `nil`, as
  `must(nil & 1, "m")` does, refuses what it meets, as
  `must(nil, "m")` does, where both engines made the document an
  error. A conflict among its arguments, as in `must(1 & 2, "m")`, is
  still an error.
- The `literal_nil` hint reads "A written nil holds no value, so a key
  that holds one takes none."
- Two rows of `test/spec/optional.tsv` move from `literal_nil` to
  `{"a":{}}`. Twelve rows leave the definition's ledger, and its bound
  is back at 399.

### A value a default has met outlives a stronger default (#431)

Both engines and shared rows.

- Two scalar defaults of different ranks met by rank alone: the
  stronger stood as it was, and a value or a bound the weaker had
  already met was dropped with it, so the answer hung on the order the
  statements were written in. `a: **true`, `a: true`, `a: *false` gave
  `false`, and `a: **1`, `a: min(1)`, `a: *0` gave `0`, a value the
  bound rules out. The two now meet as the disjunctions they stand
  for, as the definition's meet does: each stands only where the
  other's type admits it, whichever stands keeps both types, and a
  stronger default the weaker one's type rules out gives way to it.
  This is the fix 0.76.1 and 0.76.3 carry, ported to `main`, whose
  defaults had changed since.
- Defaults whose types share nothing refuse as `empty` at any rank.
  `a: **1` beside `a: *"a"` used to answer `"a"`, a value `**1` does
  not admit.
- Map and list defaults keep the rank order they had.
- `test/spec/defaults-order.tsv` writes eight families of default
  statements in every order, 100 rows, and `test/spec/defaults.tsv`
  gains 16 rows, both from 0.76.1. Before this change `main` failed 24
  of them, alike in each engine.
- Seven rows of `test/spec/pref.tsv` pin defaults whose value is a
  type, which still meet by rank: a spread's bound holds of
  `*integer`, and two such defaults of one rank keep both their
  bounds.

### An `enum` whose members overlap imports as a count

Both engines, and shared rows.

- `aontu jsonschema import` wrote every `enum` as a disjunction of its
  members. Where one member is another with keys left out, at any
  depth, as in `{"enum": [{"a": 1}, {"a": 1, "b": 2}]}`, an instance
  equal to the smaller met both branches, the larger by being filled
  out, so `vet --no-fill` answered `incomplete` (`disjunct_no_gen`)
  for an instance JSON Schema admits, and the import reported no loss.
  Such an `enum` is now `nof(min(1), …)` over its members, as the
  `anyOf` of the same members as `const`s already was, and both
  members are `valid`.
- Only an `enum` met in place was affected, at the root or under
  `properties` or `items`. One a count tries, under `not`, `anyOf`,
  `oneOf` or `if`, already answered as JSON Schema does.
- Any other `enum` imports as before, one whose members differ only in
  the order of their keys among them.
- Rows from `import-enum-a-member-another-fills-out-is-a-count` on,
  and the four `output-` rows on an `enum`, of
  `test/spec/jsonschema-import.tsv`.

### A hole nothing binds is an error (breaking)

Both engines, the definition, and shared rows.

- `&` is a meet everywhere and never fills a hole (ruling 34). A `_`
  binds only inside the template of `each`, `pack` or `emit`, an
  `apply`'s template, or a `filter`'s condition; anywhere else the
  document is an error before it is evaluated, with the new code
  `hole_unbound`, class `parse`. So `upper(_) & "a"`, `a: _`,
  `{&: upper(_)}`, `match(_, …)` and `v: upper(_) | "x"` are errors,
  and `vet` never fills a schema's hole from the data.
- Write the value the hole was to take with `apply`:
  `apply("a", upper(_))` is `"A"`, and `apply(["a"], pack(_, {x: 1}))`
  packs the list.
- A name whose body holds a hole is one nothing binds wherever it is
  used, an `apply`'s template included; a named `emit` table, as in
  `emit($.l, %t)`, is the one use that binds. A name nothing uses holds
  its hole harmlessly: its waiting parts read as any value, as the
  definition reads a declaration's body, so `%T = upper(_) & _` stands
  where it was `place_pair`, while a seal around a container holding a
  hole still refuses a key it doesn't name.
- `place_pair` and `place_container` are reserved: nothing raises them.
- A call the parser refuses for its arity or its name keeps its
  arguments as written, so a hole among them is still found.
- Rows from hv0 on of `test/spec/def-call.tsv` and from dp0 on of
  `test/spec/def-path.tsv` (1,224 in all) answer `error`; the fill
  rows of `test/spec/place.tsv` answer `hole_unbound`, and the data
  rows of `gen-each`, `gen-pack` and `gen-filter` use `apply`.

### `aontu render` on a fresh install

TypeScript.

- `jostraca`, the generator runtime, moves from an exact dependency,
  `0.39.0`, to a peer dependency, `>=0.41.0`, as in 0.76.3
  ([ADR-079](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-079--the-npm-package-takes-jostraca-as-a-peer-at-a-range)).
  A fresh install takes the newest jostraca, and jostraca 0.42.0 reads
  `shape` 12. jostraca 0.39.0 and 0.41.0 take `shape` as a peer at any
  version from 11, and `shape` 12.0.0, out on 2026-11-09, no longer
  exports `One`, so an install that resolved it beside either stopped
  in `aontu render` with `TypeError: (0 , shape_1.One) is not a
  function`.

### `apply(v, f)` hands a value to a template

Both engines, the definition, and shared rows.

- `apply(v, f)` makes the one instance `each([v], f)` would: `f` with
  each hole that no generator or `apply` inside it binds standing for
  `v`, in its maps and lists as anywhere else, where the call stands,
  so a relative path in `f` reads from there (ruling 34).
  `apply("hello", upper(_))` is `"HELLO"`, and an `f` with no such hole
  is `f`.
- Rows ap0 to ap44 of `test/spec/def-call.tsv`, rows ar0 to ar11 of
  `test/spec/def-path.tsv` for a relative path in `f`, and `apply` in
  `spec/forms.tsv`, `test/spec/signature.tsv` and both language
  servers' completions.

### A spread's template gives its members no marks

Both engines, the definition, and shared rows.

- A spread's template meets each member without the `hide()` and
  `type()` marks written around it, through a meet of templates and the
  riders `meta()`, `deprecate()` and `ident()` (ruling 39, #678), so
  `{&: hide(1)} & {a: 1}` and `{&: meta(hide(1), {})} & {a: 1}` are
  `{"a": 1}` in both engines, where both left `a` out. A `type()` template, which already left a map's members
  unmarked, now leaves a list's members unmarked too, and so does a
  marked template met with another spread or written beside one. A
  mark on a field of the template stays the field's, so
  `{&: {n: hide(1)}}` still leaves `n` out of each member, and so does
  a mark on one arm of a disjunction of two or more.
- The definition drops the marks where a template meets a member
  (`Val.dropMarks`) and where the reading fills a template, and the
  visible part no longer reads a map's marked spread as `any`.
  `hide_spread_not_genLe` now holds of a mark on a field of the
  template.
- Rows sm0 to sm59 of `test/spec/def-path.tsv`. Rows hm43, h63 and h64
  read the members as visible, and under `subsume`'s `gen` profile
  `{&: integer}` and `{&: hide(integer)}` now subsume each other (w223,
  w234 and w235 of `test/spec/def-subsume.tsv`).
  `hcanon-spread-hide-instance` and `hide-spread-scalar` in
  `test/spec/marks.tsv` read the member unmarked.

### A meet carries the marks of both its sides

Both engines, and shared rows. The definition doesn't change.

- A meet now carries the `hide()` and `type()` marks of both its
  sides, whichever side's value it answers, `any`'s included (ruling
  38). So `a: {x: 1, y: 2} & {x: hide(any)}` leaves `x` out of the
  output in both engines, and `vet --no-fill` no longer asks the data
  for it (#673). `1 & hide(1)`, which TypeScript answered unmarked
  (#419), and a key whose second declaration carries the mark, which
  both engines answered unmarked (#420), keep it the same way.
- Rows hm0 to hm53 of `test/spec/def-path.tsv`. The four rows of #420
  leave `spec/ledger.tsv`, whose bound falls to 105.

### vet and subsume keep their engine between calls

TypeScript. Go and the shared rows don't change.

- Building an engine costs about 11 ms, nearly all of it the parser's
  grammar, and `vet` and `subsume` built one on every call. They now
  take one from `ts/src/engine.ts`, which keeps one engine for each set
  of options they pass, the trust profile and the text extensions, as
  `format` and the JSON Schema exporter already keep theirs. A call on
  a small document costs about a quarter of what it did.
- The engine for a set of options is kept per working directory, since
  a relative include root resolves against it when the engine is
  built, and the engine holds its own copy of the options, so a caller
  who changes theirs after a call changes no later call's engine.
- The spec runner shares its rows' engine the same way, and its
  repeatability checks compare a fresh engine against the shared one.
  Every shared row runs in one process in 160 s on a four-core machine,
  where the definition's `def-path.tsv` alone took 33 s before (7 s now).

### The definition's made filter keeps each child itself

The definition, and shared rows. Neither engine changes.

- A `filter` the definition makes held the data its kept children
  generate, so a preference, a kind or a link in a child was lost
  there, where both engines keep the child itself. `resolveD` now keeps
  the member the source's normal form holds under each admitted key,
  and the element at each admitted position (`keptFields`,
  `keptElems`). So `b: filter({x: *1 | 2}, any) & {x: 2}` is valid
  against `{"b": {"x": 2}}`, where the definition read an error, and a
  link in a kept child sends its template (ruling 36). A child that
  generates nothing still leaves the `filter` unmade, which #674
  tracks.
- Rows fk0 to fk20 of `test/spec/def-path.tsv`. No other row changes.

### The definition hides a member inside a moved list element

The definition, and shared rows. Neither engine changes.

- `hideAt` in `spec/Aontu/Paths.lean` reads through a list by index as
  well as a map by key, so `b: move($.a.0.c)` hides the member `c` of
  the element at index 0, as both engines hide it, where the
  definition hid nothing below a list. A `move` of the element itself
  marks it where it stands, and `vet` still reads its position, in the
  definition as in both engines, which #668 tracks.
- Rows mv96 to mv113 of `test/spec/def-path.tsv`.

### The definition hides only the moves the reading makes

The definition, and shared rows. Neither engine changes.

- A `move` in an arm no selection takes, or in a template no member
  instantiates, hides nothing in the definition, as in both engines,
  so with `a: 1, b: match(2, 1, move($.a), 2)` the data must supply
  `a` under `--no-fill`. The value a `move` makes carries the name of
  its path as a rider (`Rider.move` in `spec/Aontu/Syntax.lean`), kept
  on a moved preference's parent type, and `Decls.withMoves` hides the
  source of each `move` whose name the normal form holds
  (`Decls.movesMade`, `Val.moves`). What a call, a selection, a
  `filter` or a generator makes of a moved value carries the move
  (`Val.rideMoves`), so `b: add(move($.a), 2)` still hides `a`.
- Rows mv51 to mv95 of `test/spec/def-path.tsv` hold a `move` in the
  arm a selection takes and in one it passes by, in a template with a
  member and with none, in an arm the data passes by, in a body, and
  under `add`, `sum`, `+`, a selection's scrutinee and a `filter`.

### The definition reads an address the data supplies

The definition, and shared rows. Neither engine changes.

- Beside data, the definition reads a document's links in the tree
  the data reads in (`Decls.linkReader` in `spec/Aontu/Paths.lean`),
  as both engines do and as ruling 37 asks. An address the data
  supplies is checked and its template meets its target: with
  `b: refer({r: 3})` and data `b: path($.a)`, data `a: {p: 1, r: 4}`
  is `invalid`, and `b: path($.nope)` is too. Data that picks an arm
  without a link drops that arm's link.
- The link pass, `referPass`, `referPasses`, `referCount`,
  `bodyFlows` and `withRefers`, takes the reader of the roots it
  reads in. `Decls.prepared` takes one for the links and one for the
  spreads.
- A document whose name refers to itself with nothing between is an
  `error` before any data, and keeps its links read in the schema's
  own tree, which its data reading would unfold without end.
- The oracle writes a data address as `path(…)`, so a row's data can
  hold one.
- 18 `verdict` rows from the definition, rf252 to rf269 in
  `test/spec/def-path.tsv`. Both engines answer all 18.

### The definition reads a body's own members at the body's place

The definition, and shared rows. Neither engine changes.

- A relative path in a declaration's body that names the body's own
  member now reads it at the body's place, `$.%T`, as both engines do:
  `%T = {x: 1, y: .x}` is valid, used or not, where the definition
  answered `error` (#660). `Decls.bodyAt` in `spec/Aontu/Paths.lean`
  reads the rest of such a path in the normal form of the name's
  bodies, met, and `Decls.pathIn` turns to it where no root names the
  path.
  Only a path a body writes reads a body's place, so the schema's
  `$."%T".x` still names nothing, as in both engines.
- A link at a body's own place that names a member of the body meets
  nothing the schema holds. The last pass meets every template the
  links send to a body's place with the body there, so one that
  conflicts with the body's member, or two that conflict with each
  other, make the document an `error`, as in both engines
  (`Decls.bodyClash`).
- 42 `verdict` rows from the definition, j60 to j86 and rf237 to rf251
  in `test/spec/def-path.tsv`. Both engines answer all 42.
- What a body's own place still lacks is #664: a path there through
  another path, and one to a template a link meets there. #663 is a
  recursive name in a `refer` or a `copy` that its own body holds.

### The definition reads a link another link's template carries

The definition, and shared rows. Neither engine changes.

- Each pass of the definition's link reading now reads the links of the
  tree the last pass made, as well as its targets (`Decls.referPass` in
  `spec/Aontu/Paths.lean`), so a link a template carries sends its own
  template once the template lands, as both engines do. The passes
  number as many as the links make flows and as the document writes
  links (`Val.linkCalls`), so nesting at any depth resolves.
- The definition answered `valid` for a link nested in a template whose
  target clashes with it, and for two templates alike but for the
  templates of the links they hold, where both engines find the
  conflict. It now answers as they do.
- A generator whose data another link's template makes now meets its
  own template's links into their targets, as both engines do, where
  the definition read that template's links where the schema's own tree
  put them, before any template flowed, and sent nothing.
- Each pass meets its templates into the tree the last pass made, so
  a flow once found stays. A flow that conflicts with its own link,
  `s: refer(1) & path($.s)`, leaves the link with no address to read
  again, and the conflict still stands.
- 36 `verdict` rows from the definition, rf201 to rf236 in
  `test/spec/def-path.tsv`: nested links at depths two and three, the
  twin templates both ways, a nested link to nothing, a generator whose
  data another link's template makes, and flows that conflict with
  their own links. Both engines answer all 36.
- Rulings 35 to 37 are recorded in `sketch/DEFINITION.0.md` §7: a link
  in an unused declaration keeps sending, a link a made call's value
  holds sends, and an address the data supplies counts. The last two
  wait on the definition, which still reads no link from a `filter`'s
  source and counts no address the data supplies.

### The engines carry a link's template in its path value

Both implementations, and shared rows.

- `refer()` and `rel()` settle to a path value carrying the link: the
  node it names and its template. Nothing writes into the target while
  the document evaluates. The engine collects the links of the
  result where the output reads them, within the arms the rank rule
  picks, and evaluates a document with links again, met with each
  template at its target, until no template is new. The recording, the
  live write into the target and its re-entry guard, and the flow
  staging in the disjunction, its admission gate and the preference are
  gone.
- A link in an arm the meet refuses, or in a value a preference stands
  without, sends nothing in `eval` either, where it sent its template
  (#647). A kept arm the rank rule passes over sends nothing (#648).
- A link to nothing in an arm the output takes is an `error`, where the
  engines refused the arm: `x: (refer() & path($.gone)) | 1` (#654).
- A reference to a link's target reads it with the template, whichever
  the document writes first, so `c: $.a` before `b: refer({k: 1}) &
  path($.a)` gives `c` the member `k: 1`, and `$.a.k` resolves (#655).
- The engines report a template that conflicts with its target at the
  target, `$.a.kind` in `a: {kind: 1}` beside
  `b: refer({kind: 2}) & path($.a)`, where they reported it at the link,
  `$.b.kind`. They report a link to nothing where it stands in the
  result, so the two name the same place for a relation reached through
  a `type()` model.
- Of twin defaults of different ranks, only the lower one's templates
  send, in TypeScript as in Go.
- A link that meets a reference before it resolves makes the link once
  it does, so `rel({k: 1}) & [$.later]` beside `later: path($.a)` flows
  `k: 1` into `a` in `vet` too (#656).
- A relation's error names the edge's own place, as both engines did
  before the change, for a link a model's spread copies.
- A map or list's clone has a spread of its own in TypeScript, where it
  shared the original's. A map's clone wrote its copy of the template
  into the shared record, so `a: b: { c:d:e:$.a.b.f f: { &: { n:key() }
  x: {} } }` gave `f.x.n` the value `"n"`, where Go gives `"x"`
  (use-cases/BUGS.md §76). `aontu fmt` now writes that document's
  merged spelling in both ports.
- Links nested in each other's templates take a round each, and the
  rounds have the pass budget: nine fit, and ten answer `budget_passes`,
  where the engines sent each template at any depth.
- 36 `verdict` rows from the definition, rf171 to rf200 and rl156 to
  rl161 in `test/spec/def-path.tsv`, and 29 rows in `refer.tsv`,
  `rel.tsv`, `gen-key.tsv` and `budget.tsv` that both engines agree on.

### The definition carries a link's template in the normal form

The definition, and shared rows.

- `refer(t)` now makes the path kind carrying `t`, and `rel(t)` the
  relation kind carrying it (`Val.link`), so the template rides the
  value the link meets, through each arm, copy and generator instance
  the value is in. The definition reads a document's links from its
  normal form within the arms the rank rule picks (`Val.links`,
  `Decls.nfLinks`), where before it walked the written schema beside
  the tree, with a clause for each form a link can sit in. The walk is
  gone. Every row regenerates byte for byte.
- The same reading sends from the arm a `match` takes, which the walk
  had no clause for, so `x: match("a", "a", {d: refer({z: 1}) & path($.y)})`
  beside `y: {z: integer}` reads `valid` where it read `incomplete`, as
  both engines answer. 9 `verdict` rows, rf150 to rf158 in
  `test/spec/def-path.tsv`.
- 12 more rows, rf159 to rf170, pin what the walk already read and the
  tutorial and the reference listed as gaps: a hole or a `key()` in a
  link's own template inside a generator reads the member, a generator
  in a body that nothing reads still sends, and a member another term
  writes beside a generator's instance holds none of the generator's
  links. Both engines answer every new row as the definition does.

### TypeScript sends the links of an arm its dedup drops

TypeScript, and shared rows.

- TypeScript dropped the links of an arm the meet made equal to another,
  so `({d?: refer({z: 1})} | {d?: refer({z: 2})}) & {d: path($.y)}`
  sent only `z: 1`. It now merges the arms' flows before it drops the
  duplicate, as Go does, and both templates reach `y`, where they
  clash. Fixes #649.
- 6 `verdict` rows from the definition, rf144 on in
  `test/spec/def-path.tsv`: the document above, and a fallback arm the
  meet picks after the conjunct met the disjunction with `any`, whose
  link still sends.

### The definition reads a link in an arm where the output takes the arm

The definition, and shared rows.

- A `refer()` or `rel()` written in an arm of a disjunction, or in a
  preference's value, now sends its template in the definition where
  the rank rule that picks the output takes the arm: the default among
  the arms the meet keeps, or every kept arm where none is ranked
  (ruling 33). Its link walk entered neither `*` nor `|` before, so
  `x: *{d: refer({z: 1}) & path($.y)}` beside `y: {z: integer}` read
  `incomplete` there, where both engines give `y` the member `z: 1`.
  Each link reads its address in the arm it stands in.
- 24 `verdict` rows from the definition, rf120 on in
  `test/spec/def-path.tsv`. Both engines answer every one as the
  definition does. They still send from a kept arm the rank rule passes
  over (#648), and `eval` in both sends from an arm a later meet refuses
  (#647).

### A reference inside a preference resolves when its map meets another map

Both engines, and shared rows.

- Both engines marked every preference done once it had met anything,
  and a map doesn't revisit a member that is done. So where the map
  holding a preference met another map, a reference in the
  preference's value that couldn't resolve on the first pass never
  did: `{x: *{k: $.y}, y: 1} & {}` failed with `ref` at `$.x.k`, and
  `vet` meets every schema with its data, so a default holding a
  reference failed there too. A preference whose value still waits now
  stays open for the next pass, until the settling pass freezes it as
  before, so a reference that never resolves reports as it did. Fixes
  #643.
- 9 `verdict` rows from the definition, p201 on in
  `test/spec/def-path.tsv`.

### A preference sends its own links only where its value stands

Both engines, and shared rows.

- A lone preference trials its own value against its peer, and stands
  as its parent type where the peer refuses that value. Both engines
  kept the flows the failed trial recorded, so a `refer()` in the
  refused value still sent its template to its target: in
  `*{k: 1, d?: refer({z: 1})} & {k: 2, d: path($.y)}`, `y` was
  `{"z": 1}`. The trial now records its flows apart, and they reach
  their targets only where the value stands, as the definition reads
  `*x` as `x | super(x)`. Fixes #641.
- 3 `verdict` rows from the definition, rf117 on in
  `test/spec/def-path.tsv`, and 2 `gens` rows in
  `test/spec/refer.tsv`, `pref-own-link-stands` and
  `pref-own-link-refused`.

### `filter` and `match` admit a value that leaves out an optional member

Both engines, and shared rows.

- `filter` keeps a member, and `match` takes a pattern, where the meet
  with the condition adds nothing. Both engines counted a condition's
  optional member whose value generates, such as `c?: 3`, as a member
  the meet added, so `filter([{}], {c?: 3})` kept nothing and
  `match({}, {c?: 3}, 1, 2)` was `2`. A member the condition makes
  optional, which the value leaves out, is now no member, as the
  definition reads a map's optional keys. `emit`'s dispatch, where the
  meet must narrow nothing, is as it was. Fixes #638.
- 24 `verdict` rows from the definition, x2298 on in
  `test/spec/def-call.tsv`.

### A trial, `filter` and `match` admit what one arm admits

Both engines, and shared rows.

- When a trial asked whether a value is admitted, both engines generated
  the meet and committed a disjunction to its default, or generated
  nothing where it had none, so `contains(*{b: 1} | {})` refused `[{}]`
  and `filter([{}], {b: 1} | {})` kept nothing. The trials (`contains`,
  `nof`, `must`, `when`, `rest`) and the library's `admits` now
  generate toward the value, as `--no-fill` does, and `filter` and
  `match` read a disjunction their meet leaves arm by arm. `emit`'s
  dispatch, where the meet must narrow nothing, is as it was. Fixes
  #635.
- 60 `verdict` rows from the definition, ta0 on in
  `test/spec/def-trial.tsv` and x2271 on in `test/spec/def-call.tsv`.

### A preference arm has no parent type

Both engines, and shared rows.

- Inside a disjunction, both engines let a preference arm over a map or
  a list fall back to its parent type where the value it met refused its
  own value, so `*{b: 1} | "z"` admitted `{b: 2}`, and
  `(*{b: 1} | {c: 1}) & {b: 2}` was two arms that generated nothing. An
  arm `*x` is now the arm `x` of rank one, as the definition and the
  reference read it: a value its own value refuses kills it, whatever
  its kind and whatever its siblings do. So the second document is
  `{"b": 2, "c": 1}`. A lone preference keeps its parent type:
  `*{b: 1}` still admits `{b: 2}`. Fixes #637 and #365.
- A `refer()` in an arm the peer kills no longer sends its template to
  the target. In `(*{k: 1, d?: refer({z: 1})} | {k: 2, d?: refer({w: 2})})
  & {k: 2, d: path($.y)}`, `y` is now `{"w": 2}`, where TypeScript gave
  `{"z": 1}` and Go `{"w": 2, "z": 1}`.
- 27 `verdict` rows from the definition, pa0 on in
  `test/spec/def-verdict.tsv`, and 9 more, rf108 on in
  `test/spec/def-path.tsv`. Rows t348 and t351 of
  `test/spec/def-trial.tsv` now agree with the definition and leave
  the ledger, whose bound falls to 109.

### `--no-fill` passes data that one arm admits as written

Both engines, and shared rows.

- Under `vet --no-fill`, a default's members were `vet_filled` findings
  even where another arm of the disjunction admits the data as written,
  so `a: *{b: 1} | {}` against `{"a": {}}` was `incomplete`. The data
  now passes where it's an instance of the schema, as the definition
  reads it, and a default adds nothing it must carry. A member the data
  lacks elsewhere is still a finding. Fixes #631, ruled as decision 32.
- 42 `verdict` rows from the definition, na0 on in
  `test/spec/def-verdict.tsv`, cover an arm beside the default, under a
  key, in a list, beside a member the data lacks, with an optional
  member or `null`, inside another arm, and where no arm admits the
  data.

### Two more of Go's coverage gaps close

Go only, and a shared row.

- A `trace` row of `test/spec/trace.tsv`: an `emit` whose selection
  member is a copy names the node by the address the copy was read
  from, `$.t`, in both engines. Before #627 a row reached Go's arm for
  that only through arguments a copy shared with the call it copied.
- Go's `bagMembers` keeps its skip of a marked element in an unmarked
  list, which no call reaches, since such a list drops the element as
  it unifies (ruling 18); a coverage marker says so.

### TypeScript's copy clears the marks under a preference

TypeScript only, and shared rows.

- A reference clears the marks of what it copies at every depth, and
  TypeScript's copy stopped at a preference, whose value its walk did
  not step into. Beside `x: {a: *{b: hide(1), c: 2} | {}}`, the path
  `v: $.x` generated `{"a": {"c": 2}}` where Go and the definition give
  `{"a": {"b": 1, "c": 2}}`. The copy now steps into a preference's
  value, and in a staged copy gives the preference its own value first,
  so `x` keeps `b` hidden. Fixes #630.
- Six `verdict` rows from the definition, p195 on and rn105 on in
  `test/spec/def-path.tsv`, hold a preference in a plain copy and in a
  staged one.

### A path's copy of a call drops a marked list element

Both engines, and shared rows.

- A path to a call not yet made copies the call and clears the copy's
  marks, and the engines cleared a `hide()` or `type()` on a list
  element by unwrapping it, so the copy held an element a marked one
  holds no position for. Beside `x: each([1, 2], [hide(_), _])`, the
  path `v: $.x` generated `[[1, 1], [2, 2]]` where `x` generates
  `[[1], [2]]`, and in Go `v: $.x` beside `x: sum([hide(1), 2])` was
  `3`. The copy now drops each list element its own mark leaves out,
  and keeps the mark around an `each`'s whole template, which leaves
  every instance out. Fixes #625.
- Go's copy also takes its own value for a preference, which a staged
  copy shared. So a path to
  `x: {a: *{b: hide(1), c: 2} | {}, k: sum([1, 2])}` no longer clears
  the mark on `x`'s own `b`, which Go then generated.
- Twenty-one `verdict` rows from the definition, rn84 on in
  `test/spec/def-path.tsv`, hold a list template, an instance, a fold,
  a mark around the whole template and a preference.

### The definition leaves out a generator's marked instance

The definition, and shared rows.

- A list holds no position for an element that carries a mark of its
  own (decision 18), and the definition read a written list so but
  kept such an instance in an `each`'s output. So
  `each([1, 2], hide(_))` generated `[1, 2]` in the definition and
  `[]` in both engines. The definition now leaves the instance out, and
  reads a marked instance that is a conflict as `nil`, as it reads
  `[hide(1 & 2)]`. Fixes #626.
- Eighteen `verdict` rows, x2253 on in `test/spec/def-call.tsv`, hold a
  mark around a list template and around the hole, `type()`, a map's
  members and a conflict. Both engines answer every one as the
  definition does.

### A path to a generator's value leaves the generator's marks alone

Both engines, and shared rows.

- A path copies what it names with its marks cleared, and a generator's
  value lost its own marks to the copy. Beside
  `x: each([1], {a: hide(_), b: _})`, the path `v: $.x` made `x`
  generate `[{"a": 1, "b": 1}]` where it generates `[{"b": 1}]`. The
  same held for a list template, and in Go for `pack`. Each call in
  the copy now holds its own arguments before the copy's marks are
  cleared, so `x` keeps its member hidden and `v` shows it. Fixes #624.
- Fifteen `verdict` rows from the definition, in
  `test/spec/def-path.tsv`, hold it for a list's, a map's and a
  `pack`'s template.
- Six `canon` rows of `test/spec/func.tsv` and `test/spec/spread.tsv`
  change: the source a `move` hides keeps its own value, where it took
  the destination's `key()` through the arguments the two shared.

### Ten more of Go's coverage gaps close

Go only, and shared rows.

- Two `relation` rows of `test/spec/relation.tsv`: a relation's spread
  that meets two aliases, and one whose alias names a path value. Both
  are read as address constraints, so `acyclic()` sees the cycle, and
  each reaches an arm of Go's `leafOnly` that no row reached.
- A `subsume` row: `string & empty()` subsumes `string & min("b")`,
  which reaches Go's reading of a residual that met `string`.
- A Go unit test: a call's parent type and a `+`'s are `any`. `super`
  stopped asking either once it read an unmade call as `any` (#595).
- Two rows of `test/spec/place.tsv`: a group whose own meet fails,
  `(_ & 1 & 2)`, is refused `scalar_value` on either side of the meet
  around it, which reaches Go's refusal of a group as it settles.
- Four more rows there: a spread whose template is `any` leaves a hole
  member unfilled, so `super`, `min` and `sum` over a container holding
  one are never made, in both engines. They reach Go's arms for a list
  and a map with a spread in `bagHoles` and `stuckIn`.
- Two more: only `super` and `pref` read a call that waits on its own
  hole as settled there, so `refer` and `min` over a map holding one
  are never made either, which reaches `bagHoles`' refusal of a member.

### Go's walk for a held hole is covered under a choice

Go only, and shared rows.

- Four rows of `test/spec/place.tsv` hold both engines to `sum` over a
  list whose member is a choice with a held hole in an arm: under a
  call, a `+`, a map, or a list met with one. Each is refused
  `place_container`, and each reaches an arm of Go's `heldIn` that no
  row reached before.
- `heldIn`'s meet arm is gone. A meet whose terms all wait only on
  holes reduces, or is refused as `place_pair`, before anything asks.

### Go's `super` names a lifted member where it stands

Go only, and shared rows.

- `super` over a list or a map lifts each member to its parent type,
  and Go's leaves came back without a place: a call, a bound, a kind
  and a `+` had neither path nor site, and a scalar had no path. So
  `v: super([upper(_)])` reported its unmade member at `$` and
  `<no-file>:-1:-1`, where TypeScript reports `$.v.0` at `1:10`. Each
  leaf now stands at the member's path and at the site of the value it
  lifts, as TypeScript's do. Fixes #620.
- Six `vet` rows of `test/spec/super.tsv` pin the finding's path and
  site for each kind of member.

### The coverage gaps of the daily's first full pass close

TypeScript and Go, tests and unreachable code only.

- Four TypeScript export blocks had outgrown the lines their coverage
  exclusion names, and `meetTemplate` in `ts/src/unify.ts` sat inside
  one, so its own lines went unmeasured. Each exclusion now names its
  block, and `meetTemplate` is measured.
- Code no input reaches is gone: `upper` and `lower`'s own parent type,
  which `super` stopped asking for once it read an unmade call as `any`
  (#595); the preference arm of `doneButHoles`, since a preference is
  settled before anything asks; and, in TypeScript, a guard on an
  atom's arguments, which are always values.
- Five rows of `test/spec/place.tsv` hold both engines to a `+` that
  joins a list whose member waits only on a hole: a choice holding one,
  a meet beside a value still being made, and a map with a spread once
  its path resolves.

### `pref` reads a call waiting on its own hole as that call preferred

TypeScript and Go, and rows of the definition.

- `pref` over a list or a map that holds a call waiting on its own
  hole waited in both engines, so `v: pref([upper(_)])` was
  `incomplete` against any data. It now reads the call as `pref` of
  itself, as the definition's `Val.prefer` does, so `pref([upper(_)])`
  is `[pref(upper(_))]`: data `[3]` passes it, and `3` and `[[3]]`
  don't. `super` already read such a call, as `any` (#595). Fixes #604.
- TypeScript also preferred such a call's other arguments, so
  `v: pref([upper(_, 0, 1)])` refused `v: ["abc"]` where Go passed it.
  It now leaves a call as written, as Go and the definition do.
- Rows from pf96 on of `test/spec/def-path.tsv`, generated from the
  definition, hold both engines to it in the three modes of `vet`,
  those from pf138 on a call with other arguments.

### A relation's spread keeps its elements' links

TypeScript and Go, and shared rows.

- Ruling 25 has a constraint met with `rel()` meet the relation's value
  as a whole, so a constraint on each address goes in the value's
  spread, `rel() & [&: re(...)]`. But an element met with such a spread
  lost its link where the spread came before `rel()`'s own, so
  `acyclic()` and `inverse()` saw no edge and `aontu relations`
  answered `pass` on a cycle. Of one address met twice, the side a link
  made now keeps it. Fixes #615.
- An alias in the spread, `[&: %Addr]`, is read as the value it names,
  through a chain of aliases, so its elements are links too.
- Use case 01-service-catalog moves its `%CatalogAddr` into the spread,
  as ruling 25 asks. Its eval had failed since Oct 24, and its planted
  cycle is reported again.
- Ten rows of `test/spec/relation.tsv`.

### The coverage gate reports while it runs

TypeScript tooling only. `ts/test/covrun.js` printed nothing while it
ran the suite under coverage, and printed the gaps only after its third
pass. The daily's coverage job stops at thirty minutes, and since
Oct 21 every run has reached that limit before the third pass ended,
so two weeks of runs named no TypeScript gap. The driver now prints a
status line every twenty seconds with the tests done, prints the gaps
after every pass that comes up short, and prints the failed tests when
the suite fails.

### A default a spread's template narrows keeps the template's bound

TypeScript and Go, and shared rows.

- A spread's template meets a member once (#573), so the bound it puts
  on a default has to hold through the member's later meets. A template
  written as a meet of terms, such as `integer & min(1)`, meets a
  default term by term, and when the two narrowed copies of the default
  met, both engines kept the one without the bound. So
  `r: {&: integer & min(1)} r: {a: *3} r: a: 0` passed where it is
  refused, and so did its list form. A preference met with another of
  its rank now meets their override spaces as well. Use case
  18-role-permissions failed on this, as `aontu model set` accepted a
  replica count of 0.
- TypeScript's copy of a value dropped the mark that says it came from
  a spread's template, so `aontu model why` and the meet ladder named
  such a contribution a `pref` once a reference carried it, where Go
  names it a `spread`. A copy keeps the mark now, as Go's does. Use
  case 08-feature-flags failed on this, as its ladder drifted.
- Four rows of `test/spec/pref.tsv` and one of `test/spec/why.tsv`,
  which both engines answer alike.

### `super` reads a call that waits on its own hole as any

TypeScript and Go, generated rows, shared rows, and documentation.

- `super` over a list or a map that holds a call waiting on its own
  hole reads that call's parent type as any, as the definition does,
  so it makes the container once the document settles:
  `v: super([upper(_)])` passes `v: [3]` and `v: ["x"]` and refuses
  `v: 3`, where both engines answered `incomplete` (#595). The same
  holds for `upper("a", _)`, whose string is settled, for a `+` over a
  hole, in a nested list and in a map, and a settled member or a hole
  beside such a call reads as before. A bound
  over such a list still waits, and so does `pref`, which the
  definition reads otherwise (#604).
- `rel(t)` against data that writes a list: read with the relation
  kind declared, as its rows are, the definition answers as both
  engines do, `invalid` for every template but against the empty list
  (#594).
- `spec/Oracle.lean`: rows dr57 on of `test/spec/def-call.tsv`, 16
  cases in each of the three modes, and rows rl84 on of
  `test/spec/def-path.tsv`, 24 cases, which both engines answer as the
  definition does. In `test/spec/place.tsv`, `a:super([_,$.b])` beside
  `b:upper(_)` now fails on its hole, `listval_no_gen`, and three rows
  show `super` making such a container.
- Docs: the reference's placeholder and declared-relations sections,
  and the definition tutorial's steps on holes and relations.


### Both engines measure a figure's text in characters

Both implementations' behaviour now agrees; the TypeScript one changed,
plus the shared rows and documentation.

- TypeScript measured a label's width in UTF-16 code units and the Go
  port in code points, so a character past the Basic Multilingual
  Plane (an emoji, a mathematical letter) counted twice in TypeScript
  and once in Go. Any figure that pads, aligns or sizes by a label then
  differed between the ports: the matrix, layer, lane, sets and
  treemap text figures, and the SVG of every kind that sizes a box or
  a width by its labels. A long canon in a `doc` figure or an ER column
  was cut after 29 UTF-16 units, which could split an emoji in two.
  TypeScript now counts and cuts by code point, as Go and its own
  sequence grid already did.
- `test/spec/view.tsv`: 24 `wide-*` rows, each making such a label the
  widest its figure measures, from both engines agreeing; 19 of them
  differed between the ports before this change.
- Docs: the view reference says what a cell holds.

### `aontu view` draws SVG for every kind

Both implementations, the shared rows, and documentation.

- `--as svg` is a profile of every figure kind now, not only the kinds
  whose text form is a grid of character cells. `graph`, `state` and
  `poset` draw one box per node on a row of its own and each edge as a
  bracket on a track of its own to the right, its label between rows.
  The shortest edges take the nearest tracks, so the drawing crosses
  exactly as often as the graph's `crossings` row counts. The state
  marks its initial and final states, the poset runs every cover up and
  dashes an undecided pair, the `ladder` is a column, and `lane`,
  `sequence` and `treemap` draw on the grid of their text form. Every
  coordinate is a whole number, no layout is searched for, and both
  ports write the same bytes (ADR-078).
- `test/spec/view.tsv`: 17 `*-svg-*` rows for the new profiles, and
  `graph-profile-must-be-declared` re-measured, its note now listing
  `svg`; `views-the-node-link-kinds-draw-svg` in `test/spec/views.tsv`.
  Every expectation is from both engines agreeing.
- Docs: the view reference's profile table and SVG section, the "Draw a
  model" how-to, which listed five of the seven kinds that already drew
  SVG, both CLIs' `--help`, and the MCP `view` tool's description.

### The view document refuses the options it would ignore

Both implementations.

- `aontu view --views` drew every figure from its declaration and
  dropped the other options the command line gave it: `--as svg`,
  `--at`, `--style none` and the rest exited 0 and changed nothing.
  Only `--out` was refused. Now an option that shapes one figure is
  refused as `--out` is, naming the first one given.
- `--style` is the set's, since a declaration cannot name one, and it
  reaches every figure: `--style none` drops the style block from each
  SVG figure, and a figure whose profile cannot carry the style is
  refused (`view_style_profile`) as one drawn alone would be.
- Rows `views-the-style-is-the-sets` and
  `views-a-style-a-figure-cannot-carry-is-refused` of
  `test/spec/views.tsv`, and the refusals in both CLIs' view tests.


### A grammar with a malformed numeric value is refused in both engines

TypeScript and Go, shared rows, and documentation.

- A numeric value whose digits its base lacks, such as `%d1A` or `%b12`,
  is malformed in RFC 5234. TypeScript's host grammar library read such
  a value as far as its digits went, so `abnf("v = %d1A\n")` compiled
  and matched U+0001, while Go's refused it (#597). Each engine now
  refuses such a grammar before its host sees it, as `abnf_grammar`,
  with the same message, `a numeric value is malformed: %d1A`: a single
  value, a dotted run, a range, and the constraint form of `parse`. A
  quoted string or a comment that spells one is no numeric value.
- Six rows of `test/spec/abnf.tsv`, which both engines answer alike, and
  two more rewrites in each engine's own table.
- Docs: the reference's rules for a grammar, and the definition
  tutorial's step on grammars.

### `parse` matches a numeric value exactly

TypeScript and Go, shared rows, and documentation.

- A numeric value in a grammar, `%x78`, `%d120`, `%b1111000` or a dotted
  run such as `%x78.79`, is exactly the code points it names, as
  RFC 5234 reads it, while a quoted string matches either case. Both
  engines' `parse(g, v)` and `parse(g)` matched a numeric value that
  names an ASCII letter in either case, so `parse("v = %x78\n", "X")`
  answered a tree where `format(g)` refused it (#586).
- Each engine now rewrites a grammar before its host library compiles
  it: each code point of a numeric value that is an ASCII letter goes
  to the host as RFC 7405's case-sensitive `%s"x"`, a dotted run as a
  group of such pieces, which a repeat takes whole, and a range whose
  bounds are one code point as that code point. A range of more than
  one code point, a value with no ASCII letter, a quoted string, a
  comment and a prose value go to the host as written.
- 23 rows of `test/spec/abnf.tsv`, which both engines answer alike, and
  the same table of rewrites in each engine's own tests.
- Docs: the reference's rules for a grammar, and the definition
  tutorial's step on grammars.

### Both engines read a hole in a call's list or map as the definition does

TypeScript and Go, generated rows, shared rows, and documentation.

- A hole written in a list or a map that a call takes, under lists,
  maps and calls alone, is one no meet reaches. So a call made from its
  arguments' values now fails as `place_container` once the document
  settles, whatever its other arguments still wait on:
  `v: sum([_, $.h])` beside `h: _` is an `error` against any data,
  where both engines answered `invalid` once the data filled `h` (#589).
- `super`, `pref`, `move`, `refer` and `rel` take their argument as a
  value, so each now reads a list or a map that holds a hole as that
  container, and the data fills it: `v: super([_])` passes `v: [1]` and
  refuses `v: "x"`, where both engines answered `incomplete`. A bound
  reads such a container as outside its domain, which admits nothing,
  so `v: min([_])` refuses `v: [1]`, which both engines passed. `neq`
  reads a list's members as the values it refuses, so a hole among them
  is one nothing fills, and `v: neq([1, _])` is an `error` (#584).
- `spec/Oracle.lean`: rows dr0 on of `test/spec/def-call.tsv`, 19 cases
  in each of the three modes, and rows dp33 on of
  `test/spec/def-path.tsv`, two cases, which both engines answer as the
  definition does, and ten rows of `test/spec/place.tsv`. No other row
  moves.
- Docs: the reference's placeholder section and the definition
  tutorial's step on holes.

### The definition reads a hole a path names as the data's to fill

The definition, generated rows, and documentation.

- A hole at a place the document writes is the data's to fill, as the
  data fills a hole the document leaves unfilled, and a path reaches
  that place. So `v: sum($.x)` beside `x: [_, 1]`, and
  `v: sum([$.h, 1])` beside `h: _`, wait for the data, as both engines
  read them: `valid` against data that fills the hole, `incomplete`
  against data that doesn't. The definition read the schema alone, found
  the call unmade over the hole it copied in, and answered `error`
  (#585). It now reads a call that computes from its arguments' values
  and waits only through such a path as waiting for the data
  (`Decls.dataS`), both where it asks whether the schema stands and where
  it asks whether the data leaves a call unmade. A hole the call's own
  argument holds is one no data reaches, so `v: sum([_, 1])` stays an
  error, and a path to a list that holds a `key(n)` is read as written.
- A `join` that waits on no hole of its own and whose separator is a
  list or a map that holds a hole doesn't stand, whether its list holds
  a hole or not, so `v: join(["a", _], [_])` is an `error` in the
  definition, as both engines answer (#587).
- `spec/Oracle.lean`: rows dp0 on of `test/spec/def-path.tsv`, 11 cases
  in each of the three modes, and two `join` cases more in rows dh0 on
  of `test/spec/def-call.tsv`, which both engines answer as the
  definition does. No other row moves.
- A call over a list that holds a written hole beside a path to one,
  `v: sum([_, $.h])`, is an error in the definition and `invalid` in
  both engines (#589).
- Docs: the reference's placeholder section and the definition
  tutorial's step on holes.

### `vet` reads a call over a container that holds a hole as an error

TypeScript and Go, generated rows, shared rows, and documentation.

- A call waits on no hole that a container argument holds, as that
  hole is the container's, so no peer of the call fills it. Both
  engines left such a call waiting, so `vet` answered `incomplete`, or
  `invalid` where the data conflicted with a peer, where the definition
  reads a schema that doesn't stand (#581). A call made from its
  arguments' values, the arithmetic, the folds, the string calls,
  `pick`, `sort`, `path`, `abnf`, `parse` and the components, now fails
  as `place_container` once its arguments settle: `v: sum([_, 1])`,
  `v: upper([_])` and `v: add(_, sum([_, 1])) & 2` are `error` against
  any data, under `type()`, `hide()`, an optional key and in a list too,
  and `a: sum([_, 1]) & 3` fails with `place_container` rather than
  `mapval_no_gen`.
- A disjunction drops such an arm, so `v: sum([_, 1]) | 4` passes
  `v: 4`, and the list's own meet still fills its hole, so
  `v: sum([_, 1] & [2, 1])` passes `v: 3`. A `join` over a list that
  holds a hole stands, as the definition reads it, so
  `v: join(["a", _], "-") & "b"` stays `incomplete`, while both engines
  hold a hole in its separator, so `v: join(["a"], [_])` is `error`. A
  generator still fills its template member by member, so
  `each([1, 2], sum([_, 1]))` is `[2, 3]`.
- A hole a path names stays the data's to fill, so `v: sum($.x)` beside
  `x: [_, 1]` passes `{v: 3, x: [2, 1]}`, where the definition reads an
  error (#585), and `super`, `pref`, `move`, `refer`, `rel` and `min`
  over such a container still wait (#584).
- New error code `place_container`, class `conflict`, in
  `test/spec/errcodes.tsv`. `spec/Oracle.lean`: rows dh0 on of
  `test/spec/def-call.tsv`, 55 cases in each of the three modes, which
  both engines answer as the definition does, and no other row moves.
  Rows `place-hole-in-list-arg`, `place-hole-in-list-arg-scalar`,
  `place-hole-in-map-arg`, `place-hole-in-list-arg-member` and
  `place-hole-binds-own-only` of `test/spec/place.tsv` move from
  `mapval_no_gen` to `place_container`.
- Docs: the reference's placeholder section and the definition
  tutorial's step on holes.

### TypeScript fills a hole in `abnf` and `parse`

TypeScript, and shared rows.

- TypeScript's `abnf` and `parse` calls couldn't be rebuilt while they
  waited, so a call over a hole met with its peer failed with
  `func:abnf` or `func:parse` before the peer could fill it (#583).
  `g: abnf(_) & "v = %x30-39\n"` is now the grammar, and
  `p: parse("v = %x30-39\n", _) & "7"` and
  `p: parse(_, "7") & "v = %x30-39\n"` are the tree, as Go reads
  them.
- Rows `place-abnf-hole`, `place-parse-hole-text`,
  `place-parse-hole-grammar` and `place-parse-hole-refuses` of
  `test/spec/place.tsv`.

### `vet` reads a call the schema can't build as an error wherever it stands

TypeScript and Go, shared rows, and documentation.

- Both engines' `vet` read the schema alone first and answer `error`
  where it doesn't stand, but they looked only at the errors the
  reading collects and at a root that is `nil`. A failure built as the
  schema is read, such as a call with the wrong number of arguments, a
  non-number negated or an unknown function, stands in the tree
  instead, so under a key the data took the blame and the verdict was
  `invalid` (#426). Both now read the first failure the schema holds,
  by key and by index, as the schema's own: `v: add(1)`,
  `v: -(integer)`, `v: nosuchfn(1)` and `%T = add(_)` are `error`
  against any data, under `type()`, `hide()`, an optional key and in a
  list too.
- A written `nil` is a value, not a failure, so `v: {x?: nil}` still
  passes `v: {}`, and a disjunction still drops an arm that fails, so
  `v: add(1) | 1` passes `v: 1`. A spread's template is read only at a
  member, as the definition reads it, so `v: {&: add(1)}` still passes
  `v: {}`. An atom over an argument outside its domain admits nothing,
  as ruling 28 of the design note's §7 has it, so `v: re(1)` stays
  `invalid`.
- `spec/ledger.tsv` drops its 81 rows under #426, whose cases both
  engines now answer as the definition does, and its bound falls from
  198 to 111. `spec/Oracle.lean`: rows x2238 to x2252 of
  `test/spec/def-call.tsv`, 5 cases in each of the three modes, the
  failure under a mark, as an optional member and in a list, and a
  spread's template no member meets. Both engines answer every row as
  the definition does, and no other row moves. Rows `vet-optional-parse-refusal` and
  `vet-optional-parse-refusal-nested` of `test/spec/vet.tsv`, a
  parser's refusal beneath an optional key, move from `invalid` to
  `error`.
- Docs: the reference's arithmetic section and the definition
  tutorial's steps on calls.

### Both engines read a group that fills its own hole first

TypeScript and Go, generated rows, and documentation.

- A group that holds a hole and fills it itself settles before the meet
  around it flattens it in, as the definition reads the meet beneath
  first (`Val.fillMeet`). So `upper(_) & (_ & "A")` is `"A"`, where both
  engines answered `place_pair`, having met `upper(_)` with the group's
  bare `_` before `_ & "A"` filled it (#568). The same holds for such a
  meet as a map's member or a list's element, and `add(_, 1) & (_ & 2)`
  is `3`.
- A group that holds no hole is still flattened, so
  `upper(_) & ("a" & "a")` still reads as the conjunction is written
  (#512).
- Go has read `"A" & (upper(_) & (_ & "A"))` as `"A"` since #549, where
  #568 found it `incomplete`; a row now holds it.
- `spec/Oracle.lean`: rows dg126 to dg143 of `test/spec/def-call.tsv`,
  6 cases in each of the three modes. Both engines answer every row as
  the definition does, and no other row moves. `test/spec/place.tsv`
  holds the evaluation shapes.
- Docs: the reference's placeholder section and the definition
  tutorial's step 27.

### The definition joins a `+` over two lists before it fills the meet around it

The definition, generated rows, and documentation.

- The definition's fill joins a `+` over two lists written as lists
  before it meets them (`joinedArgs` in `spec/Aontu/Verdict.lean`), so a
  call over a hole in an operand list is filled from its member (#576):
  `([upper(_)] + ["c"]) & ["a", "c"]` is `["A", "c"]`, as both engines
  answer, where the definition gave no output.
- The fill keeps a `+` whose right list holds a `key(n)` as written, as
  the definition reads `key(n)` by position after the fill, so its index
  reads where it's written. A call over a hole beside it stays open in
  the definition, where both engines fill it (#578).
- It keeps a `+` over a list with a spread as written too, as the
  spread meets the list's elements before the join, so
  `[&: string, 1] + []` is still an error, as both engines answer.
- `spec/Oracle.lean`: rows hv468 to hv494 of `test/spec/def-call.tsv`,
  9 cases in each of the three modes, a `key()` in the right list and a
  list with a spread among them. Both engines answer every row as the definition does, and no
  other row of any fragment moves. `test/spec/place.tsv` holds the
  evaluation shapes.
- Docs: the definition tutorial's step 27.

### `+` joins two lists whatever their elements hold

TypeScript and Go, generated rows, and documentation.

- `+` joins two lists as they stand, whatever their elements hold, so a
  hole that an operand list holds is the joined list's, which the meet
  fills member by member (#570): `(["a", _] + ["c"]) & ["a", "b", "c"]`
  is `["a", "b", "c"]`, where both engines took the peer into the hole
  and gave `["a", ["a", "b", "c"], "c"]`, and `["a", _] + ["c"]` fails
  on the hole at `$.v.1` with `listval_no_gen`, where both failed on
  the whole `+` with `mapval_no_gen`.
- A `+` waits only on a hole among its operands and binds its peer
  there alone, as a call does, so `([_] + _) & ["a"]` is `[_, "a"]`,
  whose hole stays open, where both engines gave `[["a"], "a"]`. In
  `vet` with `--no-fill`, Go passes `v: ["a", "b", "c"]` against
  `v: ["a", _] + ["c"]`, as TypeScript did, where Go answered
  `incomplete`.
- `spec/Oracle.lean`: rows hv450 to hv467 of `test/spec/def-call.tsv`,
  6 cases in each of the three modes. Both engines answer every row as
  the definition does, and no other row moves. `test/spec/place.tsv`
  holds the evaluation shapes.
- Docs: the reference's placeholder section and the definition
  tutorial's step 27.

### Both engines settle a size or a trial over a meet that fills a hole

TypeScript and Go, generated rows, and documentation.

- A meet whose terms fold into one value is done when that value is,
  where both engines had kept it waiting because one of its terms had
  waited before the fold (#549). So a size, a trial or a `match` over a
  meet that fills a hole settles as it would written filled:
  `["a"] & len(add(_, 1) & 2)` is refused as `len(3)` refuses it, where
  both engines passed `["a"]`; `"A" & must(upper(_) & "a", "m")` is
  `"A"`, and `match(upper(_) & "a", "A", 1, 2)` is `1`, where both
  failed with `mapval_no_gen`; and Go refuses `[2]` against
  `contains(add(_, 1) & 0)` and `{a: 2}` against `rest(add(_, 1) & 0)`,
  and reads `when` and `nof` over such a meet, as TypeScript did.
- `spec/Oracle.lean`: rows hv411 to hv449 of `test/spec/def-call.tsv`,
  13 cases in each of the three modes. Both engines answer every row as
  the definition does, and no other row moves. `test/spec/place.tsv`
  holds the evaluation shapes, a `match`'s scrutinee among them.
- Docs: the reference's placeholder section and the definition
  tutorial's step 27.
### Both engines name a spread's unmade member where it stands

TypeScript and Go, and shared rows.

- A value a spread's template leaves unmade is named at the member it
  stands in: `v: {&: {n: upper(_)}} & {a: {}}` fails at `$.v.a.n`, and
  `vet` of `v: {&: {n: upper(_)}}` against `v: {a: {}}` reports
  `$.v.a.n`, where both engines named the template's own position,
  `$.v.n` (#557). In a list, `v: [&: {n: upper(_)}] & [{}]` fails at
  `$.v.0.n`, where TypeScript named `$.v.&.n` and Go `$.v.n`. A
  generation error now takes the position the walk reached, so a value
  a template shares with its members reports the member's.
- `test/spec/place.tsv` and `test/spec/vet.tsv` hold the paths.

### Both engines fill a map spread's container template once

TypeScript and Go, generated rows, and documentation.

- A map spread's template meets each member once, as a list spread's
  already did, so a later meet adds to a member the template has filled
  and doesn't fill it again (#556).
  `({&: {n: add(_, 1)}} & {a: {n: 1}}) & {a: {}}` gives `n: 2`, where
  both engines gave `3`, and each further meet had added one more. The
  template still constrains what a later value adds to the member.
- So Go's `vet` no longer reads such a member as a conflict between the
  template and itself: `v: {&: {n: upper(_)}} & {a: {}}` against
  `v: {a: {}}` is `incomplete`, and `valid` with `--partial`, where Go
  answered `invalid` with `place_pair` (#557).
- A default a spread's template holds no longer comes back when a later
  meet reaches the member: `w: {&: {L: *warn | string}, a: {L: info}}`
  met with `w: {a: {L: ***info | string}}` generates `L: "info"` in
  either order, as the definition reads it, where both engines gave
  `"warn"` when the spread came first. Three rows of
  `test/spec/file.tsv` that held `"warn"` now hold what both engines
  answer; their canonical forms still show which side folded first.
- `spec/Oracle.lean`: rows hv384 to hv410 of `test/spec/def-call.tsv`,
  9 cases in each of the three modes. Both engines answer every row as
  the definition does, and no other row moves. `test/spec/place.tsv`
  holds the evaluation shapes.
- Docs: the reference's placeholder section and the definition
  tutorial's step 27.

### TypeScript's calls over a container take a peer into their hole

TypeScript, generated rows, and documentation.

- `sum`, `least`, `greatest`, `sort`, `pick` and `join` wait on a hole
  in their arguments that the peer fills, as Go's do and as
  TypeScript's own generators do, where TypeScript waited for every
  argument to settle and so never made the call (#511). So
  `[1, 2] & sum(_)` and `sum(_) & [1, 2]` are `3`,
  `["b", "a"] & sort(_)` is `["a", "b"]`, `join(["a", "b"], _) & "-"`
  is `"a-b"`, and `["a", "b"] & sum(_)` refuses the list, as Go
  answers. In `vet` the data fills such a hole: `v: sum(_)` passes
  `v: [1, 2]` and refuses `v: 3`, where TypeScript answered
  `incomplete`.
- `spec/Oracle.lean`: rows dv201 to dv236 and hv381 to hv383 of
  `test/spec/def-call.tsv`, 13 cases in each of the three modes. Both
  engines answer every row as the definition does, and no other row
  moves. `test/spec/place.tsv` holds the evaluation shapes.
- Docs: the reference's placeholder section and the definition
  tutorial's step 27.

### A call waits on no hole a container argument holds

TypeScript and Go, generated rows, and documentation.

- A call waits on a hole among its own arguments, and through a call or
  a rider among them, but not on one that a container argument holds,
  which that container's own meet fills (#553). So the call's peer
  leaves such a hole open and the call can't be made: `sum([_, 1]) & 3`
  is an error, where Go gave `4`, and `upper([_]) & "a"` is an error
  about the hole, where both engines filled the list and refused it as
  `upper`'s argument. A call that also waits on a hole of its own binds
  its peer there alone, so `add(_, sum([_, 1])) & 2` is an error, where
  both engines gave `5`, and `join([_, "b"], _) & "-"` leaves the list's
  hole open, where Go gave `"--b"`. A container met with a waiting call
  is that call's argument, so `upper(_) & [_]` fails on the hole, not
  with `place_pair`.
- A rider's record is a container argument too, so
  `meta({x: 1}, {d: _}) & 2` is an error, where both engines filled the
  record's hole and gave `{x: 1}`. The row that held that fill now holds
  the error.
- `spec/Oracle.lean`: rows hv366 to hv380 of `test/spec/def-call.tsv`,
  5 cases in each of the three modes. Both engines answer every row as
  the definition does, and no other row moves. `test/spec/place.tsv`
  holds the evaluation shapes.
- Docs: the reference's placeholder section and the definition
  tutorial's step 27.

### Both engines read a rider, a mark or a seal around a container through

TypeScript and Go, generated rows, and documentation.

- A rider, a mark or a seal around a container that holds a hole meets
  its peer member by member, as the container would bare, where both
  engines bound the whole peer to the first hole inside it (#552). So
  `meta({a: upper(_)}, {d: 1}) & {a: "x"}` is `meta({a: "X"}, {d: 1})`,
  `close([upper(_)]) & ["a"]` is the sealed `["A"]`, and
  `meta({a: sum(_)}, {d: 1}) & [1, 2]` is a conflict between a map and a
  list, where both engines gave `{a: 3}`. A seal still refuses a key
  the peer adds, a rider around a rider reads through both, and a
  spread's template side under one, `{&: _ & type({n: upper(_)})}`,
  passes `{a: {n: "X"}}`.
- `spec/Oracle.lean`: rows hv330 to hv365 and dt246 to dt257 of
  `test/spec/def-call.tsv`, 16 cases in each of the three modes. Both
  engines answer every row as the definition does, and no other row
  moves. `test/spec/place.tsv` holds a seal around a rider, which seals
  the container the rider wraps, and a hole in a rider's record, which
  the peer fills as it fills any call's.
- Docs: the reference's placeholder section and the definition
  tutorial's step 27.

### Both engines fill a hole on the right of a meet

TypeScript and Go, generated rows, and documentation.

- A hole on the right of a meet takes its peer, as one on the left
  does, so `1 & _` is `1`, `{a: 1} & {a: _}` is `{a: 1}`, `[1] & [_]` is
  `[1]`, and `v: {} & {a: _}` passes `v: {a: "x"}`, where both engines
  failed with `scalar_kind` or refused the data (#565). A peer that
  waits on a hole itself still leads, so `upper(_) & _` stays an error,
  and in the dispatch of `emit` a hole standing in a `match` still
  matches nothing.
- A group of two sides that both wait is refused before the meet around
  it is flattened, so `"x" & (upper(_) & _)` stays an error however the
  document groups it, and so does such a pair of two maps' or two lists'
  members, `{a: "x"} & ({a: upper(_)} & {a: _})`. Both engines had
  answered these `error` only because the hole on the right failed. A
  side waits where it's a hole, a call over one or a meet whose every
  side waits, so a meet that fills its own hole, `_ & "X"`, pairs
  nothing, and `{a: "X"} & ({a: upper(_)} & {a: _ & "X"})` passes
  `v: {a: "X"}`.
- TypeScript: `number & _` and `_ & number` are `number`, where
  TypeScript failed with `not-scalar-type` in either order: a later pass
  met the kind with `any`, which the kind refused.
- `spec/Oracle.lean`: rows hv300 to hv329, dv195 to dv200, dg72 to
  dg125 and dt240 to dt245 of `test/spec/def-call.tsv`, 32 cases in each
  of the three modes. Both engines answer every row as the definition
  does, and no other row moves.
- Docs: the reference's placeholder section and the definition
  tutorial's step 27.

### Both engines' vet passes the value eval gives a preference its peer fills, and a bare hole template takes each member

TypeScript and Go, generated rows, and documentation.

- A preference met with a peer narrows the space that may still replace
  it by trial (`PrefVal.unify`, `PrefVal.Unify`), and a peer that
  empties that space leaves the preference standing rather than
  reporting a conflict. So `v: *upper(_) & "a"` passes `v: "A"`, the
  value `eval` gives, as well as `v: "a"` through the parent arm, where
  both engines refused `v: "A"` with `scalar_value` (#560). The nil
  collector leaves a standing preference's override space alone.
- A bare `_` as a spread's template leads its meet with the member, so
  `{&: _} & {a: 1}` is `{a: 1}`, `[&: _] & [1]` is `[1]`, and
  `{&: type(_)}` reads the same, where both engines failed with
  `scalar_kind` (#564). The dispatch of `emit` keeps the old order while it
  tests a `match`, where a hole standing in the pattern matches nothing.
- `spec/Oracle.lean`: rows dv156 to dv194 and dt210 to dt239 of
  `test/spec/def-call.tsv`, 23 cases in each of the three modes. Both
  engines answer every row as the definition does, and no other row
  moves.
- Docs: the reference's placeholder section and the definition
  tutorial's step 27.

### The definition reads a spread's template that waits at its own position as both engines do

Definition, generated rows, and documentation. No engine changes.

- `spec/Aontu/Verdict.lean`: a spread's template that is a meet or a
  disjunction waits where one of its sides or arms does
  (`Val.waitsTop`), and the fill keeps its meets, arms and riders as
  written, filling each term beneath them (`Val.tmplNode`), rather than
  filling it from its own meet. The member meets each side and each arm, and one that
  waits takes the member as its argument (`Val.instAt`). So
  `{&: upper(_) & _}` admits the members already in upper case,
  `{&: upper(_) & "a"}` refuses every member, and
  `{&: add(_, 1) & number}` refuses `{a: 1}`, as both engines answer,
  where the definition filled `{&: upper(_) & "a"}` as `{&: "A"}` (#561).
  A side that doesn't wait meets the member as two terms at one position
  (`Val.fillMeet`), so a hole beneath a container side takes the
  member's own member there: `{&: _ & {n: upper(_)}}` passes
  `{a: {n: "X"}}` and refuses `{a: {n: "x"}}`. `Val.instAt` makes that
  meet inside the fill's own recursion; a peer's spread meets the map's
  own members through `Val.instWith` (`peerFill`), and a template that
  waits at its own position is no longer also read as one that holds a
  hole beneath it (`Val.heldSpread`).
- `spec/Oracle.lean`: rows dt0 to dt209 of `test/spec/def-call.tsv`, 70
  cases in each of the three modes. Both engines answer every row as
  the definition does, and no other row moves.
- The design note records decision 31: a hole in a spread's template is
  the member's, as both engines read it.
- Docs: the definition tutorial's step 27 and the reference's
  placeholder section.

### The definition reads a meet of two sides that both wait as an error, however the document groups it

Definition, generated rows, and documentation. No engine changes.

- `spec/Aontu/Verdict.lean`: two sides that both wait on a hole, one of
  them more than the hole, meet as `nil` wherever the fill meets them
  (`Val.fillMeet`), and so does a meet of two such sides. So
  `(upper(_) & _) & "x"` is an error, as both engines answer, where the
  definition read through the group and filled `upper(_)` from `"x"`,
  and a disjunction drops an arm that holds one, so
  `v: (upper(_) & _) | "x"` passes `v: "x"`. Two holes meet as one
  (`Val.meetFilled`), so `(_ & _) & upper(_)` is an error too (#559).
- `spec/Oracle.lean`: rows dg0 to dg71 of `test/spec/def-call.tsv`, 24
  cases in each of the three modes. Both engines answer every row as
  the definition does, and no other row moves.
- Both engines bind each hole of a spread's template to the member, so
  `{&: upper(_) & _}` passes `{a: "X"}`, where this change read the
  template as `nil` (#561); the entry above builds the engines' reading.
- The design note records decision 30: `vet` reads a lone preference
  over a call its peer fills as `eval` does, so both engines' `vet` is
  to pass `v: "A"` against `v: *upper(_) & "a"` (#560).
- Docs: the definition tutorial's step 27 and the reference's
  placeholder section.

### The definition fills a spread's container template from each member it meets

Definition, generated rows, and documentation. No engine changes.

- `spec/Aontu/Verdict.lean`: a spread whose template holds its hole
  inside a container, a map or a list, fills each member it meets,
  once, member by member: the template meets the member through
  `Val.fillMeet`, and the spread then reads the key as `any`. So
  `{&: {n: upper(_)}} & {a: {n: "x"}}` is `{a: {n: "X"}}`, as both
  engines answer. It reaches a peer's members (`heldOnto`), the map's
  own (`heldFields`) and the fields a peer's spread meets
  (`Val.heldAt`), and the same for a list. A member that is a
  disjunction is met arm by arm (`fillWith`), so
  `{&: {n: upper(_)}} & {a: ({n: "x"} | {n: "y"})}` passes
  `{a: {n: "X"}}`.
- `spec/Oracle.lean`: rows hv228 to hv299 of `test/spec/def-call.tsv`,
  24 cases in each of the three modes. Both engines answer every row as
  the definition does, and no other row moves.
- Both engines fill a map spread's container template again each time a
  later meet reaches the member, so
  `({&: {n: add(_, 1)}} & {a: {n: 1}}) & {a: {}}` gives `n: 3`, where
  the definition gives `2` (#556). Go's `vet` splits from TypeScript's
  on `{&: {n: upper(_)}} & {a: {}}`, and both name the template's path
  for the member it leaves unfilled (#557).
- Docs: the definition tutorial's step 27, the reference's placeholder
  section, the definition's README and the design note.

### The data fills a hole the document leaves unfilled

Definition, generated rows, and documentation. No engine changes.

- `spec/Aontu/Verdict.lean`: `vet` reads the schema against the data,
  the data met last through the fill (`Decls.readJ`), as decision 29
  rules (#548). The call takes the data as its argument rather than
  meeting it, so `v: upper(_)` passes `v: "a"`, and `v: add(_, 1)`
  passes `v: 2` and `v: 3` and refuses `v: "a"`: a call the data leaves
  the reading unable to make fails it (`Val.fails`). A hole the data
  leaves out is `incomplete`, `valid` under `--partial`.
- A hole waits (`Val.pending`), so a call or a generator over one stays
  unmade until the data fills it. A call that waits stands where it has
  as many arguments as its function takes, and a call met with a hole
  or with another call that waits is an error, though
  `_ & _` meets as one hole (`Val.illFormed`). A generator waits on its
  data alone, so its template is read only at each member it makes, and
  `v: each(_, upper({}))` passes `v: []`. A disjunction is filled arm by
  arm (`fillArms`, `leafArms`), so `v: upper(_) | "fallback"` passes
  `v: "a"`, and `(upper(_) | "x") & "a"` is `"A"`. Without the fill, the data is
  checked against the schema with each waiting part read as `any`
  (`Val.waitAny`), and `vet_strict_valid_instance` says so.
- An arm that does not stand drops, as a conflict's arm does
  (`Val.staged`), so `v: add(_, 1) | "x"` passes `v: "x"`, and
  `add("x", 1) | "x"` stands though `add("x", 1)` alone is an error, as
  both engines answer. A preference clash between the arms a
  disjunction is read with stays the disjunction's. A lone preference
  is filled as the two arms the meet reads it as, its preferred arm
  filled and its parent arm met, so `v: *upper(_)` passes `v: "a"`. A
  disjunction on the other side is met arm by arm too (`fillWith`), so
  `v: {a: upper(_)} & ({a: "a"} | {a: "b"})` passes `v: {a: "A"}`.
- `spec/Oracle.lean`: rows dv0 on of `test/spec/def-call.tsv`, 52 cases,
  and rows da0 on, 10 cases, each in the three modes. Both engines
  answer every row as the definition does, and no other row moves.
- Docs: the definition tutorial's steps 9, 14 and 27 and its staging
  passage, the reference's disjunction and placeholder sections, the
  definition's README and the design note.

### The definition fills a spread's template from each member it meets

Definition, generated rows, and documentation. No engine changes.

- `spec/Aontu/Verdict.lean`: a spread whose template waits on a hole
  fills each member it meets, once: its own map's or list's members
  (`spreadFields`, `spreadItems`), a peer's (`spreadOnto`,
  `spreadOntoAt`), and a peer's spread the map's own (`spreadFrom`,
  `spreadFromAt`). The member reads as the template with the hole bound
  to it, and the spread then reads the key as `any` (`spreadWith`). So
  `{&: upper(_)} & {a: "x"}` is `{a: "X"}`, and
  `({&: add(_, 1)} & {a: 1}) & {a: 2}` is `{a: 2}`, as both engines
  answer.
- `spec/Oracle.lean`: rows hv168 on of `test/spec/def-call.tsv`, 20
  cases in each of the three modes. Both engines answer every row as
  the definition does.
- Two spreads that both wait don't read as the engines read them, one
  where their templates are alike and `place_pair` where they differ.
- Docs: the definition tutorial's step 27, the reference's placeholder
  section, the definition's README and the design note.

### The definition fills a hole in a container's members

Definition, generated rows, and documentation. No engine changes.

- `spec/Aontu/Verdict.lean`: `Val.fillMeet` meets a map or a list with
  its peer member by member, by key or by position, so
  `[upper(_)] & ["a"]` is `["A"]`, as both engines answer. Each side
  reads through its own meets and riders, and finds the other's member
  through the other's (`Val.memberAt`, `Val.putMember`, `Val.elemAt`,
  `Val.putElem`), so `({a: upper(_)} & {b: 1}) & {a: "x"}` fills `a`.
  The peer a member's hole takes is spent, and each container is kept
  whole, so a seal and a spread stand. `fillMeet_checkableA` keeps both
  sides readable.
- A key's declarations in one map are merged into one, as the engines
  merge them: met in the order they're written, optional only where
  each is (`Val.meetFilled`, `joinFields`). So `v: upper(_)` beside
  `v: "a"` is `"A"`, and a map that declares a key twice generates,
  where it generated nothing before. A peer's member is the meet of all
  its declarations (`declsAt`, `putField`). A list's elements are
  paired among those that stand, so `[upper(_)] & [hide("a"), "b"]` is
  `["B"]` (`standingAt`, `setStanding`).
- `spec/Oracle.lean`: rows hv78 on of `test/spec/def-call.tsv`, 30
  cases in each of the three modes. Both engines answer every row as
  the definition does.
- Neither engine reads through a rider, a mark or a seal around a
  container: both bind the whole peer to the hole, so both answer
  `meta({a: upper(_)}, {d: 1}) & {a: "x"}` and
  `close([upper(_)]) & ["a"]` with an error, where the definition fills
  member by member (#552). Go fills a hole inside a call's list
  argument, where TypeScript and the definition don't (#553).
- An element that reads as absence only once a path is read isn't
  paired by the fill as both engines pair it.
- Decision 29 is ruled: the data fills a hole the document leaves
  unfilled, as both engines read it (#548). It isn't built yet.
- Docs: the definition tutorial's step 27, the reference's placeholder
  section, the definition's README and the design note.

### The published pages cite no decision of the design note

Documentation and tests. No engine changes.

- `ts/test/docs.test.ts`: the gate on internal references,
  `no-internal-design-references`, catches the design note by name and
  a numbered decision, as it already caught `sketch/` and the decision
  records.
- The definition tutorial and the reference state each rule a decision
  made rather than citing the decision. Three docstrings the tutorial
  quotes, in `spec/Aontu/Admits.lean`, `spec/Aontu/Data.lean` and
  `spec/Aontu/Verdict.lean`, drop their citation too.

### The definition reads a hole its call's peer fills

Definition, generated rows, and documentation. No engine changes. Part
of #512.

- Decision 21 of the design note's §7, built: the fill is a reading
  before the meets, so `&` stays a meet. `Val.filled` in
  `spec/Aontu/Verdict.lean` reads the meets beneath a meet first, then
  a meet with one side waiting on a hole and the other not as the
  waiting side with the hole bound to the other. `Decls.readR` and
  `Decls.readU` read it before `resolveD`.
- A side waits on a hole if it's the hole, or a call over one through
  its arguments or a rider (`Val.fillable`). A generator waits through
  its data alone, and a container waits on no hole of its members.
- The fill reads every form but where a hole is bound: a generator's
  template, an `emit`'s table and a `filter`'s condition. A meet in a
  `match`'s result, default, scrutinee or pattern, a `filter`'s source,
  a size or a trial is filled too. Neither engine fills a meet in a
  scrutinee, a pattern, `len` or `must`, and Go fills none in
  `contains`, `rest`, `when` or `nof` (#549).
- `spec/Oracle.lean`: `holeFillVetCases`, rows hv0 on of
  `test/spec/def-call.tsv`, 26 cases in each of the three modes, a
  `match`'s result and its default among them. Both engines answer
  every row as the definition does.
- Out of the rows: a hole a container's peer fills in a member or a
  spread, `[upper(_)] & ["a"]`, which both engines fill member by
  member; a call that meets more than one peer, which both engines
  read in the order it's written (#512); and a call over a hole the
  document leaves unfilled, which both engines' `vet` lets the data
  fill. Decision 29 raises the last.
- Docs: the reference's placeholder section, the definition tutorial's
  step 27, the definition's README and the design note.

### `subsume` reads `string & empty()` by the spellings a path can take

TypeScript and Go, generated rows, and documentation. Fixes #544.

- Both engines (`ts/src/subsume.ts`, `go/subsume.go`): `string & empty()`
  refuses every path, so it covers a string residual only where the
  residual refuses every path too: one that met `string`, or whose
  lower end starts after `.`, or whose upper end is below `$`
  (`refusesPaths`, `subRefusesPaths`). Before, it covered every string
  bound, pattern and format, so it answered `subsumes` over `min("")`,
  `above("")`, `max("b")`, `below("b")` and `re("x")`, each of which a
  path value passes. Each now finds a path value as its failing case
  and answers `does_not_subsume`, and a pattern no probe's path
  matches is `undecided`.
- `neq("a")` is no longer below `string & empty()` either, since both
  engines read a path value as passing it. The definition doesn't read
  `neq` over a path value yet, so no row holds it.
- `spec/Aontu/Subsume.lean`: `string` is above `min(t)` and `above(t)`
  where `"/" ≤ t` (`min_str_le_string`, `above_str_le_string`), as both
  engines answer, and `leDecF` decides them.
- `spec/Oracle.lean`: `spellSubPairs`, rows ks0 on of
  `test/spec/def-subsume.tsv`, nine string bounds under `string` and
  under `string & empty()`. Both engines answer every row as the
  definition does.
- Docs: the reference's subsumption table and the definition
  tutorial's step 31.

### The definition reads a string constraint on an address by its spelling

Definition, generated rows, and documentation. No engine changes.
Decision 23 of the design note's §7 (#474).

- `spec/Aontu/Admits.lean`: `min`, `max`, `above` and `below` with a
  string end, `re` and `format` admit an address by its spelling
  (`minAddr`, `maxAddr`, `aboveAddr`, `beneathAddr`, `reAddr`,
  `formatAddr`), and `len` counts an address's characters as it's
  spelled (`Data.size` in `spec/Aontu/Data.lean`). So a path value met
  with one admits each address it opens whose spelling passes, and
  generates its own address where that passes, in every order of the
  meets: `len(3) & path($.a)` and `path($.a) & path($.a.b) & len(5)`
  generate, where the definition read every such meet as `nil`.
- Where the address the value spells doesn't pass, the meet generates
  nothing and the verdict is `incomplete`, whether a longer address
  could pass or none could, as ruled 2026-10-24: so
  `max("$.a") & path($.b)` is `incomplete` too. A trial that refuses
  the address reads alike, as ruled the same day, so
  `path($.a) & must(len(5))` is `incomplete`. `Val.untried` in
  `spec/Aontu/Verdict.lean` leaves a size and a trial unread on a map
  or a list only (`Val.onLeaves`), so a refusal at generation never
  falls on an address. Both ports refuse such an address by the one
  the value spells, so their answer still depends on the order of the
  meets, which #474 tracks; they read a trial's refusal as `invalid`;
  and no row holds one.
- `spec/Aontu/Meet.lean`, `Check.lean`, `Order.lean`: the domains a
  string bound admits a value in hold addresses (`Bound.doms`), the
  checker reads a bound's string end against an address, and the
  proofs carry the new rules.
- `spec/Aontu/Subsume.lean`: `string & empty()` admits no address, so
  it's above a string bound only where no spelling reaches the bound.
  Every spelling sits at `"$"` or above and below `"/"`
  (`Addr.dollar_le_text`, `Addr.text_lt_slash`), so `min(t)` and
  `above(t)` are below it where `"/" ≤ t`, `max(t)` where `t < "$"` and
  `below(t)` where `t ≤ "$"`, and `leDecF` decides them under those
  conditions alone. A pattern or a format that matches an address's
  spelling isn't below it (`re_not_le_anyString`,
  `format_not_le_anyString`).
- `spec/Oracle.lean`: `spellVals`, rows ks0 to ks13 of
  `test/spec/def-gen.tsv`, and `spellVetCases`, rows ks0 to ks8 of
  `test/spec/def-verdict.tsv`. Both ports answer every row as the
  definition does.
- Docs: the reference's first-class paths; the definition tutorial's
  step 31, which also drops a stale line that the definition reads no
  link; decision 23 and the P11 row of the design note; and the
  definition's README.

### A constraint met with `rel()` meets the relation's value

TypeScript and Go, generated rows, and documentation. Ruling 25 of the
design note's §7 (#496).

- `ts/src/val/ReferFuncVal.ts`, `go/refer.go`: a constraint met with
  `rel()` before the relation's value meets that value, the list or map
  of addresses, as any meet does, where both ports held it and met it
  with each leaf. So `rel() & re("sa$") & [path($.sa)]` and
  `rel() & path & [path($.a)]` are errors in either grouping, as
  `path & [path($.a)]` is, and `rel() & len(min(2)) & [path($.a)]`
  refuses its one address. A constraint on each address goes in the
  value's spread, `rel() & [&: re("sa$")]`.
- Both ports: a spread the relation's value writes that holds
  addresses alone, a path value, `path`, a constraint on scalars or a
  meet of these, now holds each leaf's link beside it, so a leaf that a
  later list or map brings is a link. The template flows into its
  target, and a target that names nothing is `rel_unresolved`. Before,
  such a leaf was no link, so `rel({k: 1}) & [&: path]` met with
  `[path($.a)]` left `a` without `k`, where the definition flows it. A
  spread that can hold a container keeps its elements as before, which
  #542 tracks.
- `spec/Oracle.lean`: `relHeldCases`, rows rh0 to rh41 of
  `test/spec/def-path.tsv`. Both ports answer every row as the
  definition does, which reads them as it did before.
- `test/spec/rel.tsv`: `rel-held-flows-per-leaf` and
  `rel-held-refuses-a-leaf`, which read a held `re()` at each leaf, now
  write it in the spread, as `rel-spread-holds-each-leaf` and
  `rel-spread-refuses-a-leaf`. `rel-held-meets-the-list` holds the held
  reading, three rows hold a later leaf through a spread, and four a
  spread that can hold a container, each expectation from both
  engines.
- Docs: the reference's declared relations; the graph tutorial's
  `re()` step, which now writes the constraint in the spread; the
  definition tutorial's step 37; and decision 25 and the P11 row of the
  design note.

### A list holds no position for a marked element or one that is absence

Both engines, the definition, generated rows, and documentation.
Rulings 18 and 24 of the design note's §7 (#421, #479).

- TS (`ts/src/val/ListVal.ts`) and Go (`go/listval.go`, `standingOf`):
  a list holds a position only for an element that stands, so an
  element that is absence, or one a mark of its own, `hide()` or
  `type()`, leaves out, moves every element after it up, for the meet
  as for the output. `[1, hide(2), 3]` is `[1, 3]`, `[hide(1), 2]`
  admits `[2]` and refuses `[1, 2]`, and `[1, maybe($.gone), 2] &
  [1, 5, 2]` is a conflict, where before each element kept its
  position and only the output dropped it. A list compacts once its own
  elements are read, so a marked element still meets the list's
  spread, and two lists pair by position only once each knows which of
  its elements stand, which a `maybe` knows only once the tree settles.
- TS (`ts/src/jsonschema.ts`) and Go (`go/jsonschema.go`): the JSON
  Schema export holds no position for a marked element of a spread's
  template either, and reports nothing lost for a list's marked
  element, which is no element. The rows
  `js-hidden-list-element-holds-no-position` and
  `js-type-list-element-holds-no-position` replace the two that
  reported it, beside two rows for a template's.
- `spec/Aontu/Verdict.lean`: `resolveD` drops an element whose normal
  form carries a mark of its own, as it drops absence, and reads a list
  as `nil` where it stands when a marked element is a conflict, alone
  or met with the list's spread (`Decls.markClashes`, new), so
  `[hide(1 & 2), 3]` is an error, as both engines answer. Each element
  after a dropped one is read at the index it takes among those that
  hold a position (`resolveElems`), so a `key()` in it reads that index,
  as both engines read it after a marked element.
  `spec/Aontu/Paths.lean`: a link's landing finds a list's element
  among those that hold a position (`Decls.holdsPlace`), so a link
  after an absent or a marked element lands where its element stands,
  as both engines read it, where the definition found the element the
  document writes at that index and the template flowed nowhere.
  `spec/Aontu/Syntax.lean`: `Val.hasMark` reads a disjunction of one
  arm as the arm, so `a: hide(1) | 2 & 3` leaves `a` out of the
  output, as both engines do, where the definition generated `1`.
- `spec/Oracle.lean`: `markListCases`, rows hl0 to hl83 of
  `test/spec/def-verdict.tsv`; `absentListCases`, rows la0 to la41 of
  `test/spec/def-path.tsv`; `listGenVals`, rows gl0 to gl9 of
  `test/spec/def-gen.tsv`, each value read as a document reads it
  (`readGenRows`); and two `markCases`, rows h117 to h122, with a dead
  arm beside a marked one. The profile rows of `test/spec/def-subsume.tsv` judge each value
  as a document reads it, so `[hide(integer)]` over `[integer]` now
  subsumes under `gen`, and the pair of `[hide(integer)]` with itself
  gains a row, which renumbers the w rows after it. Both engines answer
  every row as the definition does.
- Shared rows: `hide-list-elem-canon` and
  `maybe-in-both-alternatives-canon` read the compacted list. Both
  engines' `allow` tests read a hidden entry as no entry, so
  `allow: [hide("$")]` covers nothing.
- Filed: #539, a `key()` after an absent element, which both engines
  read at the index the document writes; and #540, a marked `nil`,
  which both hold at its position.
- The reference's list rules and its `maybe` and marks sections, the
  tutorial's steps 13, 16 and 33, decisions 18 and 24 and the P9 and
  P10 rows of the design note, and the definition's README record the
  build.

### A link's template reads its member and its place, and a generator's lands only at its own instances

Definition, generated rows, and documentation. No engine changes.
Three of #497's findings.

- `spec/Aontu/Paths.lean`: a link's landing (`linkLanding`, `linkStep`,
  `linkItems`) carries, with each term it reaches, the member a
  generator's template is read for and the place the term lands at,
  which a reference's own path leaves where it was (`LinkItem`).
  `Decls.linksAt` reads each link's template for its member, at its
  place, its names expanded first, so a hole in a generator's template
  stands for the member, `key(n)` reads the link's own place and a
  generator over a name reads the name's body, as both ports read a
  template where its link stands. So `each($.l, refer(_) & path($.a))` flows
  each member of `l` into `a`, where the definition flowed `_`, and
  `x: {r: refer({n: key()}) & path($.a)}` makes `a.n` `"r"`, where it
  flowed nothing. `spec/Aontu/Verdict.lean`: `resolveD` makes a `refer`
  or a `rel` whose template holds a `key(n)` in the schema's own tree
  too, where keys read as written, since a link's value reads no
  argument, so that the link's address is there to read.
- A generator's template lands only at the instances the generator
  makes (`genSteps`), so `each([], refer({k: 1})) & [path($.a)]` flows
  nothing into `a`, as both ports answer, where the definition flowed
  `{k: 1}` through the element the list it meets supplies.
- `Decls.referPass` and `Decls.referCount` read the links that land in
  each body at the positions of the body's own tree (`Decls.bodyRoot`),
  through its generators, spreads and references, so a generator in a
  body no reference reads flows its links' templates, as both ports
  answer. `Val.refers`, which read a body's links through maps, lists,
  meets and riders alone, is gone.
- `spec/Oracle.lean`: `linkTemplateCases`, rows lt0 to lt77 of
  `test/spec/def-path.tsv`. Both ports answer every row as the
  definition does. A link that a path reference copies whole splits the
  ports from the definition (#536), and no row holds one. The fourth
  finding, a link in the template of a generator whose data another
  link's template makes, isn't read yet.
- The tutorial's step 36 quotes the landing and the reading of a
  template; the definition's README and the P11 row of the design note
  record the build.

### The definition reads a trial's eager argument as both ports do

Definition, generated rows, and documentation. No engine changes.
Closes #525.

- `spec/Aontu/Verdict.lean`: both ports read some of a trial's
  arguments as they build the trial, and a conflict there makes the
  trial a conflict where it stands: a size, the condition of `must`,
  the count of `nof` and of `contains`, the source of `filter` and the
  scrutinee of `match`. `resolveD` now makes such a trial `nil`, a
  conflict being an argument dead in normal form though not written as
  `nil` (`Decls.clashes`). So
  `must(1 & 2, "m")`, `len(1 & 2)` and `match(1 & 2, 1, 3)` are errors
  under a key, at an optional key, in a generator's instance and in a
  body nothing reads, as both ports answer, where the definition
  answered `invalid` under a key and `valid` at an optional key or in
  a body. In an arm one drops, so `match(1 & 2, 1, 3) | 4` admits `4`
  in every mode, where the definition answered `incomplete`, and in a
  spread one refuses only a member it's tried on.
  The arguments both read later, against a value, are read as before:
  `when(1 & 2, 1)` stands, and `nof(1, 1 & 2)`, `contains(1 & 2, 2)`
  and `filter([1], 1 & 2)` refuse `1`. A size, a condition of `must`
  and a count written `nil` stay values that admit nothing, so
  `must(nil, "m")` and `len(nil)` refuse `1`, as both ports answer,
  while `must(nil & 1, "m")`, `filter(nil, 1)` and `match(nil, 1, 3)`
  are errors.
- `spec/Oracle.lean`: `eagerCases`, rows te0 to te83 of
  `test/spec/def-trial.tsv`. Both ports answer every row as the
  definition does. Rows t183 to t185 and t189 to t191, `must` over a
  conflict, now read `error`, as both ports answer, and leave
  `spec/ledger.tsv`.
- The tutorial's step on the selections describes the reading.

### The definition finds the meet's conflicts where both ports do

Definition, generated rows, and documentation. No engine changes.
Closes #529.

- `spec/Aontu/Verdict.lean`: both ports decide a size, `unique` and
  `contains`'s upper count at the meet once they can read a container's
  members, and the definition now reads them there too, in place of
  `sizeClash`. `Val.meetMembers` reads the members of a container
  literal, each one it requires a container or a value that generates,
  a marked member counting for nothing, and waits where a member
  generates nothing yet, so `len(1) & [1, integer]` stands while
  `len(1) & [1, {a: integer}]` is an error. `Val.refusesAtMeet` and
  `meetClash` find a size's upper half refusing the count, two members
  alike under `unique()` or at `unique("k")`'s key, and more members
  than `contains` counts, so `unique() & [1, 1]` is an error. Each
  reads a member and a condition under the declarations (`genD`,
  `checkR`), so `contains(%A, neq(0))` over a recursive `%A` counts a
  member the name admits, as both ports do.
- `Val.staged` reads each such conflict as `nil` where it stands, and
  the verdict reads the normal form so staged: `Decls.illFormedR` and
  `Decls.bodyIll` for the error class, and for the meet with the data
  its dead check, its refusal, its output and the unfilled check. A
  clashing arm drops, so `(len(1) & [1, 2]) | 3` stands and generates
  `3` against `{}`, as both ports answer, and a container the data
  gives too long for its size is `invalid` at the meet whatever else is
  incomplete: `n: any, t: len(1)` against `{"t": [1, 2]}` is `invalid`
  in every mode, as both ports answer, where the definition answered
  `incomplete`. `vet_invalid_refuses` states the refusal of the staged
  form.
- `spec/Oracle.lean`: `lenCases` gains 40 cases, rows l129 to l248 of
  `test/spec/def-verdict.tsv`, and `meetNameCases` five, rows tc0 to
  tc14 of `test/spec/def-trial.tsv`. Both ports answer every row as the
  definition does, and no other row changes.
- The tutorial's step on the verdict, the reference's `len`, `unique`
  and `contains` notes, the definition's README and decision 9 of the
  design note's §7 describe the reading.

### `copy` clears the marks and the seal of any argument

Both engines, the definition, generated rows, and documentation.
Ruling 27 of the design note's §7 (#445).

- TS (`ts/src/val/CopyFuncVal.ts`) and Go (`go/func.go`, `stripMarks`):
  `copy` copies its argument as written, so that each reference in it
  reads where the copy lands, and drops each `hide()`, `type()` and
  `close()` the argument writes, at every depth, reading each reference
  in it as the copy's, which clears the marks and the seal of what it
  brings. A literal's marks and seal now clear as a reference's always
  did: `copy(hide(1))` is visible, and `copy(close({a: 1}))` admits
  `{a: 1, b: 2}` and meets `{b: 2}`, where before it was sealed. A
  member that refers to its sibling still reads, so `copy({a: .b, b: 1})`
  is `{"a": 1, "b": 1}`, and `copy(close({a: .b, b: 1}))`, which was an
  error, reads so too.
- `spec/Aontu/Arith.lean`: `Fn.copy`. `spec/Aontu/Verdict.lean`:
  `callTerm` makes a `copy` its argument's normal form, with its marks
  cleared (`Val.unmark`) and every map and list in it unsealed
  (`Val.unseal`, new, with `Val.CheckableA.unseal`).
- `spec/Oracle.lean`: `copyCases`, rows cp0 to cp80 of
  `test/spec/def-path.tsv`, a sealed map and list, a seal at depth and
  in a meet, a hidden and a typed value alone and under a key, a path
  to a sealed, a typed and a hidden value, a name for a sealed and a
  typed map, a copy met with a map, a literal whose member refers to
  its sibling, alone, met with a map and copied twice, and a hidden
  value met with absence and preferred in a disjunction. Both ports
  answer every row as the definition does. The forms list gains `copy`.
- The tutorial's step 25 holds `copy`; the reference's `copy` entry
  and its marks section state that it unseals any argument; decision
  27, the P8 row and the definition's README record the build.

### The definition dispatches `emit` through riders and meets, and binds a body as written

Definition, generated rows, and documentation. No engine changes. Six
findings on #521.

- `spec/Aontu/Verdict.lean`: `emitTakes` reads the node and its meet
  with the `match` through their riders, a member's too, so
  `meta(integer, {})` and `type(integer)` take the node `1`.
  `Val.alike` compares two terms that aren't containers by their
  conjuncts (`conjAlike`), so `min(1)` takes the node `min(1)` and
  `integer` takes `integer & min(1)`, while `min(2)` refuses `min(1)`.
- `Val.matchRead` reads a spread's hole as it reads a member's, so
  `{&: _}` refuses the node `{"k": 1}` and takes `{}`, while
  `{&: _ & integer}` takes `{"k": 1}`.
- `emitSpliceF` reads each piece in normal form, a rider around it read
  through, so `["a"] & ["a"]` and `meta(["a"], {})` in a body splice as
  `["a"]` does.
- `emitRawOk` refuses a template whose body isn't written as a list, so
  `body: each(["x"], _)` and `body: ["x"] & ["x"]` are errors even over
  an empty selection, as both ports answer.
- `emitBound` reads a body's references into the node as written
  (`Val.nodePaths`), so one in a part the reading drops still binds:
  `match(1, 1, "x", .missing)` in a body is an error, as both ports
  answer. A nested `emit`'s table, a generator's template and a
  `filter`'s condition read their own nodes and members, so their
  references are theirs, and both ports bind no spread, so
  `match(1, 1, "x", {&: .missing})` in a body emits `"x"`.
- `spec/Oracle.lean`: `emitCases` gains twenty cases, rows et210 to
  et269 of `test/spec/def-call.tsv`. Both ports answer every row as the
  definition does.
- The tutorial's step 40 describes the readings.

### The definition reads a waiting body through its names, its keys as text and its arity

Definition, generated rows, and documentation. No engine changes. A
follow-up to ruling 17, decision 17 of the design note's §7, from
three Codex findings on #523.

- `spec/Aontu/Verdict.lean`: `Decls.waitNames`, the names whose bodies
  wait for a place, a body that names one of them waiting too, read to
  a fixed point, and `Val.waits` reads a name through them. So
  `%T = add(%U, 1)` beside `%U = upper(_)` stands, as both ports
  answer, and `%T = add(%U, 1 & 2)` is an error. The name itself stays
  a name, so what its body fixes holds: `%T = %U & 2` beside
  `%U = _ & 1` is an error, as both ports answer.
- `Val.unplaced` reads a waiting `key(n)` as any string rather than
  `any`, since a key is text wherever it lands, so `%T = key(1) & 1` is
  an error, as both ports answer, while `%T = key(1) & ""` stands.
- A waiting call with another count of arguments than its function
  takes is `nil` (`Fn.takes`, each function's count as both ports'
  signatures give it). So the definition reads `%T = add(_)` as an
  error, as it reads `v: add(1)`, where both ports answer `invalid`,
  the split #426 tracks; no row holds it.
- `spec/Oracle.lean`: `aliasCases` gains twelve cases, rows a342 to a377
  of `test/spec/def-alias.tsv`. Both ports answer every row as the
  definition does.
- Both ports read a waiting `key(n)` at the declaration's own name,
  `%T@<file>`, so `%T = key(0) & "x"` used at `x` is an error in both;
  that's #528. Both skip a conflict met with a call that waits through
  a name, so `%T = add(%U, 1) & (1 & 2)` is `valid` in both; that's
  #530. No row holds either.
- The tutorial's step on declarations describes the reading.

### An atom over an argument outside its domain admits nothing, however the argument is written

Both engines, the definition, generated rows, and documentation.
Ruling 28 of the design note's §7 (#509).

- TS (`ts/src/val/ConstraintVal.ts`) and Go (`go/constraint.go`): a
  pending atom that settles with an argument outside its domain, such
  as `mulof($.d)` where `d` is `0` or `len($.s)` where `s` is a string,
  leaves a residual that admits nothing, as the same argument written
  as a literal does, rather than an error in the schema alone. So `vet`
  reads it as `invalid` against data that meets it, and evaluation
  answers `mapval_no_gen`, as for the literal. The same holds of an
  argument an expression computes, `min(min(1) & max(3))` among them. A
  choice still to make, a disjunction or a preference, stays an error
  whatever the atom meets, as ruling 16 has it of a size (#413). The
  check reads the arguments the atom reads, so a choice in a sole list
  under `neq`, `x: [1 | 3], t: neq($.x)`, is an error too.
- `spec/Aontu/Admits.lean`: `Val.unsized`, `any` and the trials, which
  admit numbers but name no count, so `len` over one admits no size
  (`Judge.lenOut`), as both engines refuse `len(any)` and
  `len(must(integer, "m"))` their argument. The checker reads it so
  too, and `len_le_len` in `spec/Aontu/Subsume.lean` needs the general
  count in `len`'s domain.
- `spec/Aontu/Syntax.lean`: `Val.nothing`, the atom that admits
  nothing. It stands, refuses every value (`Judge.nothing`), generates
  nothing, and is `nil` met with anything but `any` (`nothingOr`).
- `spec/Aontu/Verdict.lean`: `bndOf` makes `Val.nothing` of a bound over
  an argument outside its domain, `Val.noEnd` reading a kind, a bound, a
  pattern and a meet as one too, and refuses a bound over a choice
  (`Val.isChoice`). A `neq` over a sole list that isn't empty reads the
  list's elements as its arguments, as both engines read `neq([1, 3])`
  as `neq(1, 3)`. `resolveD` makes a size over a term outside `len`'s
  domain `Val.nothing` too, so that it refuses at the meet, as both
  engines do, even beside a field that generates nothing.
- `spec/Oracle.lean`: `boundArgCases` gains ten cases, rows bd102 to
  bd131 of `test/spec/def-path.tsv`. `mulof` over a path to `0` and to
  `-3`, `len` over a path to a string and `min` over a path to a meet
  of bounds are each `invalid`. A kind and `any` the data fills are
  `valid`. A preference, a disjunction, and a disjunction the data
  fills are each an `error`. Rows bd45 to bd71 and bd78 to bd80 read
  `invalid` where they read `error`, as both engines now answer, and
  both answer every row as the definition does. Fourteen more cases,
  rows bd132 to bd173, hold `min($.lo) & integer` over a path to `true`
  an error, as `min(true) & integer` is; `neq` over a sole list, written
  and through a path, a choice among its elements an error and a list
  among them or an empty list admitting nothing; and `len` over `any`,
  written and through a path, and over a trial, admitting no size, a
  rider and a meet with `any` read through.
- The tutorial and the reference describe the reading, and the
  reference no longer cites #509.

### The definition reads `emit`

Definition, generated rows, and documentation. No engine changes. A P9
slice.

- `spec/Aontu/Data.lean`: `Seg.node`, the step a relative reference in
  a body of `emit` starts with, since it names a field of the node
  rather than a place.
- `spec/Aontu/Verdict.lean`: `resolveD` checks an `emit`'s table, each
  template a map with its `match` and a list for its `body`
  (`emitRuleOk`), then reads it once for each node of its selection, in the order
  `Val.members` reads them, its `match`es for no node and its bodies for
  the node. `emitPieces` takes the body of the first template whose
  `match` takes the node, as both ports dispatch (`emitTakes`): the node
  met with the `match` doesn't die and is alike the node (`Val.alike`),
  its members counted as `Val.members` reads them (`memberField`), so
  that the meet narrows nothing, a disjunction with no preference, under
  any rider, taken where any arm meets. A hole in a `match` matches nothing where
  it stands and is the value it meets in a meet or an arm
  (`Val.matchRead`), and a template's `match` fields meet. The answer
  splices in each list in the body, at any depth (`emitSpliceF`). A
  body's hole and
  its references into the node read the node, by `nodeRef` and
  `Val.fieldAt`, a position of a list node and a map's key in digits
  among them. A selection other than a bag, a template without its
  `match` or its `body`, a body other than a list, a node no template
  takes and a reference the node doesn't answer leave the call unmade,
  an error, as both ports refuse each. The definition leaves a body
  that holds a `key(n)` unmade, since the ports read it at different
  positions, as #524 records.
- `spec/Aontu/Verdict.lean`, ruling 17's reading of a declaration:
  `Val.waits` reads an `emit`'s table as a template, its holes the
  node's, and `Val.unplaced` reads its selection as the argument both
  ports read as written, so `%T = emit(upper(_), t)` waits whatever
  `t` holds, and the check reads `%T = emit([1], t)` whole.
- `spec/Aontu/Paths.lean`: placing a document, reading its paths as
  names and the paths that must name something leave a reference into
  the node as written (`placePath`).
- `spec/Oracle.lean`: `aliasCases` gains four cases of an `emit` in a
  declaration, rows a330 to a341. `emitCases` writes rows et0 on of
  `test/spec/def-call.tsv`, and `emitPathCases` rows em0 on of
  `test/spec/def-path.tsv`, where a path names the selection. Both
  ports answer every row as the definition does. The forms list gains
  `emit`.
- `docs/tutorial-definition.md` gains step 40, "Rules over nodes"; the
  last step is now 41. The reference's `emit` section cites the
  definition.

### The definition reads every declaration

Definition, generated rows, and documentation. No engine changes.
Ruling 17 of the design note's §7.

- `spec/Aontu/Verdict.lean`: `Decls.bodyIll` reads each declaration's
  body where no place is yet (`Decls.readU`), as the name and as the
  body itself, so that a recursive body is read too, and
  `Decls.illFormedR` makes the document an error where one doesn't
  stand, whether or not anything reads it, as both ports answer:
  `%T = 1 & 2` beside `v: 1` is an `error`. A hole or a `key(n)` waits
  for the use that places it, so each body is read with the parts that
  hold one as `any` (`Val.unplaced`, over `Val.waits`, which leaves out
  the hole and the `key(n)` an `each` or a `pack` binds in its
  template): a conflict beside a hole is still an `error`, and a body
  that names a template stands. A call or a trial that waits is `nil`
  where an argument both ports read as written doesn't stand, a call's
  own, a size, a count, `must`'s condition, or the data, scrutinee or
  source of `each`, `match` and `filter`, so `%T = contains(upper(_),
  1 & 2)` is an `error`, and in a disjunction it's an arm that dies. A
  name a source publishes is read where a destructure takes it, so not
  alone.
- `spec/Oracle.lean`: `aliasCases` gains forty cases, a dead or
  ill-formed body alone, beside a name the schema uses, inside a
  recursive body and beside a hole or a `key(n)`, an error, and a body
  that stands, a literal short of its size, a template with a hole, a
  body that names one and a call over a `key(n)` beside them, not; and
  a waiting call or trial over a conflict its arguments read, an
  error, over one only a trial or a template holds, not, and an `each`
  or a `pack` over data written in place, read whole.
  Both ports answer every row as the definition does. A body that is
  an unbuilt call, `%T = add(1)`, or the literal `nil` holds no row:
  both ports answer it `invalid`, by the split #426 tracks, where the
  definition reads it as it reads the schema's own, an `error`.
- The tutorial quotes `Decls.illFormedR` as it now stands, and
  `Decls.bodyIll`; the definition's README no longer lists the gap
  (#417).

### The definition reads a disjunctive size as ill-formed

Definition, generated rows, and documentation. No engine changes.
Ruling 16 of the design note's §7.

- `spec/Aontu/Verdict.lean`: `Val.sizeIll` holds where a size, the
  argument of `len`, still holds a choice once in normal form
  (`Val.choiceLeft`), a disjunction or a preference, through `&` and
  the riders, and `Val.illFormed` reads such a size as ill-formed, so
  `len(1 | 3)`, `len(*1)` and `len(type(1 | 3))` are an `error` whatever
  they meet, as in both ports. `len` takes a conjunction of integers,
  bounds, exclusions and multiples. A choice the meet or a dead arm
  settles to one arm is that arm's size, and arms written alike
  (`Val.sameArm`) are one, so `len(1 & (1 | 3))` and `len(1 | 1)` are
  each `len(1)`, as both ports read them.
- `spec/Oracle.lean`: `lenCases` gains twenty-five cases, a disjunctive
  size alone, met with a literal, of bounds, with a preference among
  its arms and in a conjunction, a preference alone, a choice under
  `type()` and `meta()`, choices the meet, a dead arm or arms written
  alike settle, and a conjunction of bounds beside them, written as
  rows l57 to l128 of `test/spec/def-verdict.tsv` in the three modes
  of `vet`. Every other fragment regenerates unchanged, and both ports
  answer every row as the definition does.
- The tutorial quotes `Val.sizeIll` and `Val.illFormed` as they now
  stand; the definition's README no longer lists the disjunctive size
  as a gap (#413).

### The definition reads `export` and the destructure

Definition, generated rows, and documentation. No engine changes. A
P10 slice.

- `spec/Aontu/Paths.lean`: `Decls.ofSource` takes the names a source
  publishes, `export({ %a })`, and declares each under a name of the
  source's own (`exportName`); a name the source exports and doesn't
  declare it publishes as `nil`, which no destructure can take, so a
  wildcard over such a source is an error, as in both ports. A
  destructure, `{ %b: %a } = @"p"` or `{ % } = @"p"`, is the load with
  the names it takes after its path: `Decls.takeBinds` binds each name
  it takes in the document's scope, where it meets a declaration of
  the same name, wherever the destructure stands but in a list's
  element, where the ports differ (#518), and `Decls.takesLeft` makes a
  name its source doesn't publish an error, used or not; under a key
  the ports class it as `invalid` (#426).
- `spec/Oracle/Print.lean` writes a destructure as the ports read it,
  and the path rows write one at the top on a line of its own.
- `spec/Oracle.lean`: `takeCases`, over the fixtures the shared alias
  rows load, writes rows lx0 on of `test/spec/def-path.tsv`, in the
  three modes of `vet`. Both ports answer every row as the definition
  does.
- `docs/reference-language.md`: a file that exports a name it didn't
  declare publishes nothing, and both ports refuse a destructure that
  asks for the name with `import_not_exported`. The page said both
  ports refused the export itself.

### The definition reads a source's own names in its own scope

Definition, generated rows, and documentation. No engine changes. A
P10 slice.

- `spec/Aontu/Paths.lean`: `Decls.ofSource` gives the declarations a
  source adds to the document that loads it: its term, and each name it
  declares under a name of its own (`scopedName`), every name it
  declares or uses read in its own scope (`Val.scoped`). A source reads
  none of the document's names, the document none of the source's, and
  two sources that declare one name hold two, as both ports scope a
  name to the file that declares it. A variable stays the calling
  program's. `Decls.loaded` reads the loads in a name a source declares
  from the source's own directory, and adds the names of only the
  sources the document reads (`Decls.sourcesRead`), so that a source
  nothing loads declares nothing.
- `spec/Oracle.lean`: `scopeCases`, over the fixtures both ports' alias
  rows load, writes rows ls0 on of `test/spec/def-path.tsv`, in the
  three modes of `vet`, and no other row changes. Two new fixtures
  join them: `defload/alias_loads.aontu`, whose name loads a source
  from its own directory, and `alias_stray.aontu`, whose name names
  nothing. Both ports answer every row as the definition does.
- No row holds a source that declares a name loaded under a key, which
  both ports refuse and the definition reads as it reads one at the
  root, nor a document that declares a name and loads such a source at
  the root, where Go keeps the document's declaration in its output,
  which #514 tracks.
- The definition tutorial's step 39, the reference, the definition's
  README and the design note's P10 row say how a source's names read.

### The definition reads a bound written over terms

Definition, generated rows, and documentation. No engine changes. A
P8 slice.

- `spec/Aontu/Arith.lean`: `Bnd` names the six bounds a call can write
  over terms, `min`, `max`, `above`, `below`, `neq` and `mulof`, and
  `Fn.bnd` is the call. `spec/Oracle/Print.lean` writes it as the
  bound's name.
- `spec/Aontu/Verdict.lean`: `bndOf` makes the bound once each
  argument's normal form is a number or a string (`Val.boundEnd?`), so
  `lo: 2, t: min($.lo)` reads `t` as `min(2)`. An argument that names no
  end, a boolean, `null` or a container, refuses the bound
  (`Val.noEnd`), as a `neq` over both numbers and strings does, which
  makes the document an error but in a `filter`'s condition, where it
  refuses each member. An argument that never settles leaves the call
  waiting, which is an error too. `bndOf_checkableA` keeps what it makes readable by the
  checker.
- `test/spec/def-path.tsv` gains rows bd0 on, in the three modes of
  `vet`, and rows bg0 on, a bound over a relative path in a
  generator's template or a `filter`'s condition, read where its
  instance lands. No other row changes. Both ports answer every row as
  the definition does.
- `len` takes a term already, so `len($.n)` reads as the size of the
  count `n` names, and rows from bd81 on hold it.
- Both ports read `mulof` over a path to zero or a negative number, and
  `len` over a path to anything but a count, as an error, where the
  same argument written as a literal admits nothing, which #509 tracks,
  so no row holds one.
- The definition tutorial's step 20, the reference's cross-field
  bounds, the definition's README and the design note's P8 row say how
  a bound over terms reads.

### A bound's relative argument reads where a generator's instance lands

Both ports.

- `go/generate.go`: `each`, `pack` and `filter` place each instance of
  their template or condition with `setPaths` after `instanceClone`, as
  a spread's instance already did and as TypeScript's `repathInstance`
  does. A relative path in a bound's argument, `min(..lim)` in a
  `filter`'s condition or `{v: min(...lim)}` in an `each` template,
  read from where the document writes the template, so the bound named
  nothing or the wrong value. It now reads where the instance lands, as
  TypeScript reads it, and #506 has the cases.
- `ts/src/val/ConstraintVal.ts`: an instance's copy of a waiting bound
  holds copies of its arguments. Every instance shared one argument, so
  the last instance's re-pathing moved it for all of them, and
  `each([{lim: 1, v: 1}, {lim: 2, v: 2}], _ & {v: min(.lim)})` read the
  second member's `lim` at the first and refused it.
- `test/spec/gen-filter.tsv`, `gen-each.tsv` and `gen-pack.tsv` gain
  twelve rows, each expectation from both engines; four give each
  instance a target of its own.

### The definition reads a relative path in a filter's condition

Definition, generated rows, and documentation. No engine changes.
P9's seventh slice.

- `spec/Aontu/Paths.lean`: a `filter`'s condition stands where the
  member it tries lands, one step below the filter, a step no written
  path names (`Val.placed`). A relative path that climbs out of the
  member names the same place for every member, and one that stays
  inside it names nothing, as both ports read it.
- `spec/Aontu/Names.lean`: `Val.forgive` exempts a `filter`'s
  condition from the references that must name something, so a
  condition whose path, alias or variable names nothing refuses each
  member rather than making the document an error, as both ports
  answer.
- `vetA_iff_of`, `vetA_iff_reads` and `vetP_iff_reads` hold the
  verdict wherever the checker can read the two documents it hands
  `vet` (`Decls.readsAB`, `Decls.readsPB`), as it can a document whose
  `filter` reads its source, so the oracle's path rows can hold one.
  `vetA_iff` and `vetP_iff` hold as before.
- `test/spec/def-path.tsv` gains rows fc0 on, in the three modes of
  `vet`, and no other row changes. Both ports answer every row as the
  definition does.
- The definition tutorial's step 9 and the reference say how a
  condition reads its relative paths, and the gap lists no longer name
  it.

### Where a copy reads a relative path, raised as a decision

Generated rows and documentation. No definition or engine changes.

- Both ports read a relative path inside an alias's body, or inside a
  path reference's copy, either where it's written or where the copy
  stands, by the order the document writes the two, and `aontu vet`
  reads an alias's body at the use in either order, so it refuses the
  output `aontu` generates for the same file, which #504 tracks. A path
  in a call's argument splits the ports, and `test/spec/divergent.tsv`
  records it. The definition reads such a path where it's written, as
  before, and the definition's design note raises which reading is the
  language's.
- `test/spec/def-path.tsv` gains rows j39 on, in the three modes of
  `vet`: a body read at the alias's own place, used or not, an error
  where a path names nothing there or meets a conflict there, and a
  body that's itself a relative path, which both ports read alike in
  any order. Rows jl0 on hold the same documents with each declaration
  after the schema. No other row changes.
- The reference and the definition tutorial no longer say both engines
  read a body at each use: they say how the order decides.

### The definition reads a generator's template at each member

Definition, generated rows, and documentation. No engine changes.
P9's sixth slice.

- `spec/Aontu/Paths.lean`: a relative path in `each`'s or `pack`'s
  template reads at each member of the generator's output, as both
  ports read it. The generator's own instance reads each term of its
  template that holds a relative path as `any` (`Val.relBlank`), and
  the part of the template that holds one (`Val.relPart`) meets each
  member of the output, placed there (`Val.genTemplate`,
  `Val.genInst`), wherever the generator lands. A spread or a generator
  inside the template reads at its own members in turn, so a spread in
  a generator's template no longer resolves nowhere. `vetP_iff` holds
  as before.
- `test/spec/def-path.tsv` gains rows gt0 on, in the three modes of
  `vet`, and no other row changes. Both ports answer every row as the
  definition does.
- The definition tutorial's step 38 shows a generator's template read
  at each member, and the reference, the README and the gap lists say
  that a relative path in a `filter`'s condition is what's left.

### The definition reads a loaded source

Definition, generated rows, and documentation. No engine changes.
P10's fourth slice.

- `spec/Aontu/Paths.lean`: `@"p"`, the call `load`, reads in place the
  source it loads, before anything else reads the document
  (`Decls.loaded`). A document declares each source it can load as a
  term under `@` and the source's name, so the definition reads no
  file: aontu's own term, the term data makes, or a string for text. A
  load names its source from the directory of the source it's written
  in (`loadPath`), a `.` dropped and a `..` taking back a step
  (`normSteps`), `.aontu` supplied where the name has no extension, and
  none for an extension no source may have or for a module, a bare name
  whose first step holds a dot (`moduleRef`). A source's own loads read
  in from there, a source the chain already holds stopping it
  (`Decls.loadIn`). A source with no term, a refused extension, a module
  and a cycle each leave the load unmade, and a load left unmade makes
  the document an `error` wherever it stands, even in an arm a
  selection leaves out (`Decls.loadsLeft`, `Val.holdsLoad`), as both
  ports answer. The old verdict and output read the loaded document as
  `VetL` and `OutputL`, and `vetP_iff` holds as before.
- `test/spec/def-path.tsv` gains rows lf0 on, which load files of
  `test/spec/files` that each case declares as the file's term, and no
  other row changes. Both ports answer every row as the definition
  does.
- The definition tutorial gains step 39, which walks through loading.

### The definition reads a spread at each member

Definition, generated rows, and documentation. No engine changes.
P9's fifth slice.

- `spec/Aontu/Paths.lean`: a spread's template that holds a path or a
  `key(n)` reads at each member it's tried on, placed at the member,
  wherever the spread lands, a path reference's copy among them
  (`Val.membersRead`). The error class reads it at the members the
  schema's own tree holds and the other classes at those of the tree
  the data reads in, so a template whose path names nothing is an
  `error` at a member the schema writes and makes a member the data
  alone supplies `invalid`, as both ports answer. A spread that's a
  relative path reads at each member too, so a path reference's copy
  reads it where the copy stands, and where the schema writes it, which
  `Decls.placed` declares under a name no term refers to, so that one
  naming nothing there is an `error` (`Val.bares`). The definition
  reads the tree a spread reads its members in with the document's
  links read first, so a member a link's template makes reads the
  template too
  (`Decls.linked`), and it keeps what an absolute path in a template
  names (`Val.blank`). `VetA` takes the two schemas, and `vetP_iff`
  holds as before.
- `test/spec/def-path.tsv` gains rows sp0 on, in the three modes of
  `vet`, and no other row changes. Both ports answer every row as the
  definition does. Probing found two shapes where both ports report
  `no_path` for a template's relative path at a member it holds, filed
  as #500, and one where TypeScript alone does, filed as #501. No row
  holds either.
- The definition tutorial gains step 38, which walks through the
  reading, and the language reference says how a spread reads its
  paths and a `key(n)` deeper in its template.

### The definition reads a link in a generator's template

Definition, generated rows, and documentation. No engine changes.

- `spec/Aontu/Paths.lean`: `Val.stepItems` lands a generator's
  template, `each`'s or `pack`'s, at each member of the generator's
  output, so a `refer` or `rel` in the template reads at each member, as
  both ports read it, and a generator with no members reads none.
- `test/spec/def-path.tsv` gains rows lg0 on, in the three modes of
  `vet`, and no other row changes. Both ports answer every row as the
  definition does.
- The definition tutorial's last step now lists only a link in a
  disjunction or a selection among what the definition doesn't read.

### The definition reads a link where it lands

Definition, generated rows, and documentation. No engine changes.
P11's fifth slice.

- `spec/Aontu/Paths.lean`: `Decls.withRefers` read the schema's links
  only where the document writes them, so a link in a `type()` that a
  path reference copies, or in a spread's template, flowed nowhere and
  needed no target, where both ports read it at each place it lands.
  Now, at each position the schema's normal form holds
  (`Val.positions`), `landing` reads the terms the schema writes there:
  through meets, riders, a map's member and its spread, a list's
  element and its spread, and a path reference's target, within a
  budget that ends a cycle of references. Each `refer` and `rel` among
  them is a link at that position (`Val.landedLinks`), its relative
  address read from there. A body's links are still read at the body's
  own place.
- `test/spec/def-path.tsv` gains rows ld0 on, in the three modes of
  `vet`, and no other row changes. Both ports answer every row as the
  definition does.
- The definition tutorial's step 36 quotes `landStep` and the new
  `Decls.referPass`, and its last step no longer lists a link in a
  spread or copied by a path reference among what the definition
  doesn't read. The reference's section on checked links says where a
  link lands.

### The definition reads `rel`

Definition, generated rows, and documentation. No engine changes.
P11's fourth slice.

- `spec/Aontu/Arith.lean`: `Fn` gains `rel`. `spec/Aontu/Verdict.lean`
  reads it as the relation kind, `relKind`: an address, or a list or a
  map whose elements or members are each the relation kind, declared
  under `relName`, a name no document can write. A string, a number or
  `true` where an address must be is an `error`, and data that writes
  the addresses as strings is `invalid`.
- `spec/Aontu/Paths.lean`: `Decls.withRel` declares the relation kind
  for every document `Decls.prepared` reads. `Val.refers` reads a `rel`
  as it reads a `refer`, and each leaf of the relation's value
  (`Val.addrs`, `linkAddrs`) is a link that `Decls.withRefers` meets the
  template into, its address read from the relation's own position. The
  passes count one for each address the links hold
  (`Decls.referCount`), so a relation's leaf can make another leaf's
  target.
- `test/spec/def-path.tsv` gains rows rl0 on, in the three modes of
  `vet`. Both ports answer every row as the definition does. No row
  holds a relative address at a leaf of a list or a map: TypeScript and
  Go read one from different places once containers nest, which #492
  tracks, and `eval` and `vet` read it from different places even at
  one level, in both ports, which #493 tracks. #489 now also covers the
  `rel_unresolved` hint's examples.
- The definition tutorial gains step 37, relations, and the last step
  becomes 38, which now lists the links the definition doesn't read
  where they land: one in a spread's template, or copied by a path
  reference. The reference's section on declared relations cites
  `relKind` and `Decls.withRefers`.

### The definition reads `refer`

Definition, generated rows, and documentation. No engine changes.
P11's third slice.

- `spec/Aontu/Arith.lean`: `Fn` gains `refer`. `spec/Aontu/Verdict.lean`
  reads it as the path kind, the link's own value, so a string where an
  address must be is an `error`.
- `spec/Aontu/Paths.lean`: `Decls.withRefers` meets each link's template,
  its marks cleared as a reference's are, into the target its address
  names from where the link stands (`Addr.from`, `Val.putW`). It reads
  the targets in passes (`Decls.referPasses`), so that one link's
  template can make another link's target, whichever comes first. A
  target that names nothing in the schema's
  own tree, or an address that climbs past the top, makes the schema
  `nil`, an `error`. `Val.refers` reads the schema's links where
  they're written, and a body's at the body's own place, used or not.
  `Decls.prepared` meets the links' templates after the moves hide their
  sources; `vetP_iff` carries the checker's precondition through
  (`withRefers_checkableA`).
- `test/spec/def-path.tsv` gains rows rf0 on, in the three modes of
  `vet`. Both ports answer every row as the definition does. With data,
  both ports also read a body's relative link from each place that uses
  the body, which #488 tracks, and no row holds such a link. #489 tracks
  the `refer_unresolved` hint's examples, which write a string where an
  address must be.
- The definition tutorial gains step 36, checked links, and the last
  step becomes 37. The reference's section on checked links cites
  `Decls.withRefers`.

### The definition reads a document's roots in rounds

Definition, generated rows, and documentation. No engine changes.

- `spec/Aontu/Paths.lean`: the definition reads the roots a document's
  paths read in rounds (`Decls.rounds`). The first round reads the
  document with its paths unread, and each round after declares each
  path as the term at it in the first root before that reaches it
  (`Decls.pathIn`). The schema's own tree (`Decls.rootsS`) and the tree
  the data reads in (`Decls.rootsD`) each take as many rounds as the
  document writes paths. Before, the definition read one root, so a
  call over a path made nothing, and a path into what it makes, as
  `$.b.camel` beside `b: nom($.a)`, was an `error` where both ports
  read it.
- A path keeps the term the first round that reaches it holds there,
  so every row a path read before keeps its class. A call or a
  generator handed a reference that names nothing yet, a path not read
  or a name no round has declared, waits (`Val.pending`), so that term
  holds the call, which a later round makes. Before, the call refused
  the reference, and a path that reached it kept `nil`.
- `Decls.Resolves`, `Decls.withPathsS`, `Decls.withPaths` and
  `Decls.withMoves` read these roots; `vetA_iff` carries the checker's
  precondition through every round (`Decls.rounds_checkableA`).
- `test/spec/def-path.tsv` gains rows rn0 on, in the three modes of
  `vet`. Both ports answer every row as the definition does.
- The definition tutorial's step 9 explains the rounds.

### The definition reads `move`

Definition, generated rows, and documentation. No engine changes.
P10's fourth slice.

- `spec/Aontu/Arith.lean`: `Fn` gains `move`.
- `spec/Aontu/Verdict.lean`: `move(p)` reads as `pref` of the value
  the path names (`Val.prefer`).
- `spec/Aontu/Paths.lean`: `VetP` and `OutputP` read the placed schema
  met with `hide(any)` at each path a `move` reads that names something
  (`Decls.withMoves`, `hideAt`, `Decls.prepared`). So the document generates the value once, at its new
  place. The data needn't supply the source, but the source still
  refuses data that disagrees. A `move` in a body hides its source,
  whether a reference reads the body or not. `movedSrc` reads a rider
  around the path through, and `Val.stepsW` reads the path's steps in
  the root, each by the container it meets with its variables bound. A
  path into a list hides nothing.
- `test/spec/def-path.tsv` gains rows mv0 on, in the three modes of
  `vet`, and `test/spec/def-gen.tsv` row i34, a `move` whose path holds
  a variable. Both ports answer every row as the definition does. Data
  that sets the copy of a path under a rider splits the ports, which
  #486 tracks.
- The definition tutorial gains step 35, moving a value, and the last
  step becomes 36, which says the definition doesn't yet read which of
  a document's moves the reading makes. The reference's section on
  marks cites `Decls.withMoves`.

### The definition resolves a path into a call's output

Definition, generated rows, and documentation. No engine changes.

- `spec/Aontu/Paths.lean`: `Decls.Resolves` reads the schema with its
  calls made (`Decls.readU`), the root its paths read from. Before, it
  read the schema before making any call, so a path into a call's
  output, `$.b.x` beside `b: pref({x: 1})`, named nothing, an `error`,
  where both ports resolve it.
- `test/spec/def-path.tsv` gains rows pc0 on, in the three modes of
  `vet`: paths into a preference's map, a name's spellings, two lists
  added and a selection's result. Both ports answer every row as the
  definition does.

### The definition reads `pref`

Definition, generated rows, and documentation. No engine changes.
P8's fourteenth slice.

- `spec/Aontu/Arith.lean`: `Fn` gains `pref`.
- `spec/Aontu/Verdict.lean`: `Val.prefer` makes `pref(v)` of the
  argument read before its normal form, as both ports walk it. Each scalar literal
  and each address becomes a preference of rank one, and each
  preference and each preferred arm a rank weaker. `pref` prefers a
  leaf or a preference under a rider whole, rider and all, as both
  ports carry a rider on the value it rides. The same reading reaches a
  map's and a list's members, a meet's sides and the value under any
  other rider. A kind and a bound stay as written. A path not read yet and
  a call that waits read as `pref` of themselves, which waits, and a
  `pref` that waits stands where its argument does (`Val.illFormed`).
- `test/spec/def-path.tsv` gains rows pf0 on, in the three modes of
  `vet`. Both ports answer every row as the definition does. #482
  lists the cases where they don't: `pref(1 | 2)` is `*1 | *2`, a
  clash, which both ports answer `invalid` where `*1 | *2` written so
  is an `error`.
- The definition tutorial gains step 34, a preference as a call, and
  the last step becomes 35. The reference cites `Val.prefer`.

### The definition reads `maybe`

Definition, generated rows, and documentation. No engine changes.
P10's third slice.

- `spec/Aontu/Syntax.lean`: `Val` gains `absent`, absence, and `Fn`
  gains `maybe`.
- `spec/Aontu/Verdict.lean`: `maybeOf` makes `maybe(v)` absence where a
  reference at the top of `v` names nothing and nothing else is wrong
  with `v`, which is dead with each such reference read as `nil` and
  live with each read as `any`. Otherwise `maybe(v)` is `v` with each
  such reference read as `nil`, so an arm a missing path kills drops,
  and a conflict stays the document's. A call, a generator, a selection
  or a `filter` that takes absence makes it, a list holds no position
  for it, nor does an `each` for an instance that reads as absence, and
  a fold skips it.
- `spec/Aontu/Names.lean` and `spec/Aontu/Paths.lean`: a reference
  `maybe` forgives needn't name anything (`Val.forgive`), in `Declares`
  and in `Decls.Resolves`.
- `spec/Aontu/Admits.lean`, `spec/Aontu/Meet.lean` and
  `spec/Aontu/Output.lean`: absence admits every value, is the unit of
  the meet but met with `any` stays absence, generates nothing, and is
  left out of a map's output at a required key as at an optional one
  (`Val.leftOut`).
- `test/spec/def-path.tsv` gains rows mb0 on, in the three modes of
  `vet`. Both ports answer every row as the definition does. #479
  lists the cases where they don't, and decision 24 of the design note
  asks whether a list's absent element holds a position.
- The definition tutorial gains step 33, optional input, and the last
  step becomes 34. The quotes of earlier steps follow the code, and the
  reference's section on `maybe`, the design note's P10 row and the
  definition's README follow.

### The definition reads `abnf` and `parse`

Definition, generated rows, and documentation. No engine changes.
P12's first slice.

- `spec/Aontu/Admits.lean`: `Host` gains `compiles`, the grammars its
  compiler compiles, and `tree`, the tree its parser builds of a string
  a grammar reads whole, none where it doesn't. `parse(g)` alone admits
  the non-empty strings the grammar parses whole, by `Judge.grammar`,
  and none where it doesn't compile. The oracle's host reads grammars
  of one rule of one literal, matched without regard to case or, after
  `%s`, exactly.
- `spec/Aontu/Syntax.lean`: `Val` gains `grammar g`, the constraint
  `parse(g)` is, and `Fn` gains `abnf` and `parse`.
- `spec/Aontu/Verdict.lean`: `abnfOf` makes a grammar's source where
  it compiles and refuses it where it doesn't. `parseOf` with a string
  makes the tree as data, refused for the empty string and a string the
  grammar doesn't read. The checker reads `parse(g)`, since the host's
  tree is a function.
- `test/spec/def-call.tsv` gains rows g0 to g83: `abnf` of a grammar,
  of texts that compile in no engine and of a number; `parse` of a
  grammar and a string, met with the tree it must be, and its refusals;
  and `parse` alone, against data, as a default's alternative and met
  with a string. Both ports answer every row as the definition does.
- The definition tutorial gains step 32, grammars, and the last step
  becomes 33. The reference's section on grammars, the design note's
  P12 row and the definition's README follow.

### The definition converts a string to an address

Definition, generated rows, and documentation. No engine changes.
P11's second slice.

- `spec/Aontu/Data.lean`: `Addr.ofText?` reads address text as both
  ports read the string `path(s)` is handed: `$.` and its steps from
  the root, or dots and their steps from a relative start, each step
  one or more letters, digits, `_` or `-`. Text with no start reads from
  one dot, and `$` alone addresses nothing.
- `spec/Aontu/Arith.lean` and `spec/Aontu/Verdict.lean`: `Fn` gains
  `path`, and `pathOf` makes the call: the address a string spells,
  through its riders, refused where the text spells none, the path value
  it's handed as it is, refused for any other scalar and for a
  container, and waiting for anything else. A string a call computes
  converts once it's settled.
- `test/spec/def-call.tsv` gains rows k0 to k104: each conversion met
  with the capture it must equal, or with one it can't, the texts that
  spell no address, the arguments refused, a computed string, and a path
  value handed back. Both ports answer every row as the definition does.
- The definition tutorial's step 31 reads a string's conversion. The
  reference's section on first-class paths, the design note's P11 row
  and the definition's README follow.

### The definition holds path values

Definition, generated rows, and documentation. No engine changes.
P11's first slice.

- `spec/Aontu/Data.lean`: `Addr`, an address, where it starts and its
  steps as written, and `Data.addr`, an address as a datum. JSON writes
  an address as its text, and no JSON text reads as one, so `vet`
  refuses the string that data writes for a path value, as both ports
  do.
- `spec/Aontu/Syntax.lean`: `Val` gains `addr a`, the value `path(p)`
  holds, and `pathKind`, the word `path`.
- `spec/Aontu/Admits.lean`: a path value admits each address its own
  opens, itself and every address that adds steps to it, as
  `Addr.Opens` says, and `path` admits every address.
- `spec/Aontu/Meet.lean`: two path values meet by the prefix rule, in
  the longer where one opens the other and in `nil` where neither does,
  by `addrMeet`, and `path` shares no value with another kind.
- `spec/Aontu/Output.lean`: a path value generates its own address.
- `spec/Aontu/Subsume.lean`: a prefix subsumes its extensions, by
  `addr_le_addr`, and `path` subsumes every path value, by
  `addr_le_pathKind`.
- `test/spec/def-gen.tsv` gains rows k0 to k17,
  `test/spec/def-verdict.tsv` rows k0 to k47, and
  `test/spec/def-subsume.tsv` rows k0 to k80. Both ports answer every
  row as the definition does. No row meets a path value with a string
  constraint, which both ports read by the one address the value
  spells, so that their answer depends on the order of the meets, which
  #474 tracks.
- The definition tutorial gains step 31, path values, and the last step
  becomes 32. The reference's section on first-class paths, the design
  note's P11 row and the definition's README follow.

### The definition reads a relative path where it's written

Definition, generated rows and documentation. No engine changes. P9's
fourth slice.

- `spec/Aontu/Data.lean`: `Seg` gains `up n`, the climb a relative
  path starts with, a step up for each of its dots.
- `spec/Aontu/Paths.lean`: `Val.placed` makes each relative path a
  term writes absolute where it stands, a map's member one key down and
  a list's element one index down, as `resolveD` places a key. A climb
  past the top stays as written and resolves nowhere. `Decls.placed`
  places the schema from the top and each body at its name's own place:
  `%` and the name, as a key at the top, as both ports place a body. A
  spread, a template and a `filter`'s condition keep their relative
  paths as written, since each stands at a position no written step
  names. `VetP` and `OutputP` place a document before reading it, over
  `VetA` and `OutputA`, the reading of a document whose paths are
  absolute, and `placed_checkableA` carries `vetP_iff` through.
- `test/spec/def-path.tsv` gains rows j0 to j38: a sibling, climbs of
  two and three steps, one past the top, a key in quotes, an index, a
  list's element reading its sibling, a chain, a relative path in a
  call, and a body's, read at the body's own place. Both ports answer
  every row as the definition does.
- The definition tutorial's step 9 reads a relative path. The
  reference's path section, the design note's P9 row and the
  definition's README follow.

### The definition reads a path's steps as text, and a variable as a step

Definition, generated rows and documentation; no engine changes. P10's
second slice.

- `spec/Aontu/Data.lean`: `Seg` gains `var n`, a variable as a path's
  step, as in `$.q.$foo`.
- `spec/Aontu/Paths.lean`: `Val.atW` reads a written path step by step
  as text, by the container each step meets, as both ports read it. A
  map reads the key the text spells, and a list the index it spells in
  canonical decimal (`Seg.stepIn`, `indexOf?`). So `$.q.0` reads a map's
  key `"0"`, `$.q."1"` a list's index `1`, and `$.q."01"` nothing.
  `Decls.bindSeg` reads a variable's step as the text of the scalar the
  program binds: a string as itself, a number as `Number.text` writes
  it, and a boolean as its word. Any other binding, such as a kind,
  `null`, a map or a term that only generates text, names no step, as in
  both ports, so the path is an error. `OutputP`
  and `outputP_iff` say what a document with paths generates.
- `test/spec/def-gen.tsv` gains rows i22 to i33, variables as path
  steps under the runners' bindings, and `test/spec/def-path.tsv` rows
  p180 to p194, written steps read by the container they meet. Both
  ports answer every row as the definition does.
- The definition tutorial's step 9 reads a written step, and step 30 a
  variable as a step. The reference's path and variables sections, the
  design note's P10 row and the definition's README follow.

### The definition holds variables

Definition, generated rows and documentation; no engine changes. P10's
first slice.

- `spec/Aontu/Names.lean`: `Val.var n` is `$n`, a name the calling
  program declares where a document declares an alias, the alias
  `"$n"`, which no document can write. `Decls.withVars` sets the
  program's bindings beside the document's declarations, so a variable
  no program binds is a name declared nowhere, an error. A binding is
  any value the program builds, a kind as well as data.
- `test/spec/def-gen.tsv` gains rows i0 to i21, which read the variables
  both runners bind for every row. Both runners now bind the kind
  `integer` as `kint` too. Both ports answer every row as the
  definition does.
- The definition tutorial gains step 30, variables, and the last step
  becomes 31. The reference's variables section, the design note's P10
  row and the definition's README follow.

### The definition reads `key(n)` where it stands

Definition, generated rows and documentation; no engine changes. P9's
third slice.

- `spec/Aontu/Syntax.lean`: `Val` gains `keyUp n`, `key(n)` as written,
  which refuses every value until a reading places it. `keyUpAt` reads
  it at a position, the `Step`s from the top: the key or index `n`
  levels up, `""` past the top or the bottom, and at a spread's
  own position the term `key` that ruling 13 reads.
- `spec/Aontu/Verdict.lean`: `resolveD` carries the position each term
  stands at. A template stands where its instance lands, under the
  member's key or at its index, and a `filter`'s condition where the
  member it tries lands, under its key or at the index it takes among
  those kept, as `keptAt` counts. `Decls.readR` reads from the top, and
  `Decls.readU` places nothing: it keeps as written each selection whose
  arms hold a key, each call and each generator whose arguments hold
  one, and each `filter` whose condition does (`Val.holdsKey`), so that
  a path copies the computation, to be made where the path lands.
- `spec/Aontu/Paths.lean`: the roots paths read come from
  `Decls.readU`, so a key a path reaches reads where the path lands, as
  both ports read it. `Val.callAt` lets a literal meet an unplaced key
  as a pair.
- `test/spec/def-call.tsv` gains 39 cases in rows x2121 to x2237, and
  `test/spec/def-path.tsv` 21 in rows r0 to r62. Both ports answer
  every row as the definition does. No row holds a key deeper in a
  spread, a path shallower than its target, which #463 records, a
  preference on a key, which #465 records, a path to a call whose list
  argument holds a key, which changes the call's own value and which
  #468 records, a path to a `filter` whose condition holds a key, whose
  declaration the checker can't read, or a path into a generator's
  output, which decision 22 of the design note raises.
- The definition tutorial gains step 29, a key where it stands, and the
  last step becomes 30. The reference's spread and generator sections
  and `key()` entry, the design note's P9 row and §7, and the
  definition's README follow.

### The definition holds `pack`

Definition, generated rows and documentation; no engine changes. P9's
second slice.

- `spec/Aontu/Arith.lean`: `Fn` gains `pack`.
- `spec/Aontu/Verdict.lean`: `pack(d, t)` is the open map of `t` read
  for each member `Val.keyedMembers` reads, under the member's key: a
  map's keys, in key order, a member a fold skips left out, and a
  list's strings, each its own key, riders read through, a key the
  list repeats making one member, its instances met (`mergeKeys`), as
  colliding children unify. It's `nil` where a list holds anything but
  a string or the data is no bag. `Val.keyedMembers_checkableA` and
  `mergeKeys_checkableA` carry `resolveD_checkableA` through it.
- `test/spec/def-call.tsv` gains 19 cases in rows x2064 to x2120, and
  `spec/forms.tsv` gains `pack`. Both ports answer every row as the
  definition does. No row holds `key()` in a template, which waits on
  `key()` at any position.
- The definition tutorial gains step 28, a map from a template, and the
  last step becomes 29. The reference's generators section, the design
  note's P9 row and the definition's README follow.

### A component's string spec keeps its riders in Go

Go, shared rows, and documentation; no TypeScript change (#454).

- Go filled the prop a string spec fills with a new string, so a rider
  on the spec was lost, where TypeScript fills it with the spec itself.
  Go now does the same, so `folder(meta("src", {title: "x"}))` is
  `{"name": meta("src", {"title": "x"})}` in both ports' canonical
  form. The generated JSON was the same in both and doesn't change.
- `test/spec/cmp.tsv` gains three canonical rows, each answered alike
  by both ports.
- The definition tutorial's component step says the riders ride into
  the prop.

### `translate` writes U+FFFD for a surrogate in `to`

TypeScript, shared and generated rows, and documentation; no Go change
(#442).

- A range in `translate`'s `to` that crosses the surrogate block names
  each surrogate, and TypeScript wrote it as a lone surrogate, which no
  string can hold. It now writes U+FFFD, as Go does:
  `translate("b", "a-b", "\ud7ff-\ue000")` is `"\ufffd"` in both.
  A surrogate in `from` still matches no source character.
- `test/spec/cmp.tsv` gains three rows, and `test/spec/def-call.tsv`
  three cases in rows x2055 to x2063. Both ports answer every one
  alike, and as the definition does.
- The definition tutorial's step 23 and the reference's `translate`
  section follow.

### A string names a `pick` or `sort` index by its digits alone

TypeScript, shared and generated rows, and documentation; no Go change
(#437).

- TypeScript reads a string as a list member's index by its digits
  after one optional sign, as Go's `strconv.Atoi` reads it, where it
  read it as JavaScript's `Number()` does. `pick([[1, 2]], " 0")`,
  `pick([[1, 2]], "1e0")` and `sort([[2], [1]], " 0")` are `pick_key`
  and `sort_key` in both ports, and `"+1"` and `"01"` still name index 1.
- TypeScript refuses `""` as `pick`'s key, `invalid-arg`, as Go does:
  it is `sort`'s spelling of the member itself, and names no key.
- `test/spec/agg.tsv` and `test/spec/sort.tsv` gain 11 rows, and
  `test/spec/def-call.tsv` ten cases in rows x2025 to x2054. Both ports
  answer every one alike, and as the definition does.
- The definition tutorial's step 22 and the reference's `pick` section
  follow.

### `pick` and `sort` read their projector and direction as values

TypeScript, shared and generated rows, and documentation; no Go change
(#435).

- TypeScript drives `pick`'s key and `sort`'s projector and direction
  before it reads them, as it drives the bag and `join`'s separator, so
  a projector or a direction given through a rider, a mark, a name or a
  path reads as its value, as Go reads it. `pick([{a: 1}], meta("a", {}))`
  is `[1]` and `sort([1, 2], "", %D)` with `%D = "desc"` is `[2, 1]`,
  where TypeScript answered `invalid-arg` and `sort_dir`. A lone
  preference stays no projector and no direction in both ports.
- Only an absent projector or direction reads as none in TypeScript. A
  supplied `null`, written or reached through a rider or a path, is
  `invalid-arg`, as Go answers, where TypeScript read
  `sort([2, 1], null)` as `sort([2, 1])`.
- `test/spec/agg.tsv` and `test/spec/sort.tsv` gain 16 rows, and
  `test/spec/def-call.tsv` ten cases in rows x1995 to x2024 and three
  calls on a name in rows z30 to z38. Both ports answer every one alike,
  and as the definition does.
- A refusal renders a driven argument by its value in TypeScript and
  as written in Go, which #457 records; this widens it to the projector
  and the direction.
- The definition tutorial's step 22 and the reference's `pick` and
  `sort` sections follow.

### `rep` reads its replacement before it scans the text

Definition, both ports, shared and generated rows, and documentation.
Decision 20 of the design note, ruled 2026-10-21 (#449).

- Both ports: `rep` reads its replacement against the pattern's groups
  before it scans the text, so `rep("abc", "x", "$9")`,
  `rep("abc", "x", "x$")` and `rep("", "a", "$1")` are `rep_sub`, where
  they answered the text unchanged. A replacement that names only what
  the pattern has leaves a text with no match as it is.
- `spec/Aontu/Admits.lean`: `Host` gains `groups`, how many groups a
  pattern of the subset captures. `spec/Aontu/Text.lean`: `subReads`
  reads a replacement against that count, and `repOf` refuses one it
  doesn't read.
- `test/spec/str.tsv` gains four rows, and `test/spec/def-call.tsv` 12
  cases in rows x1959 to x1994. Both ports answer every one alike, and
  as the definition does.
- The definition tutorial's step 24 quotes `subReads`, and the
  reference's `rep` section follows.

### An optional member that generates an empty container is absent

Definition, TypeScript, generated rows and documentation; no Go change.
Decision 19 of the design note, ruled 2026-10-21 (#428).

- `spec/Aontu/Output.lean`: `genFields` and `genFieldsWith` leave out
  an optional member whose value generates an empty map or list
  (`Data.emptyBag`), as Go does, so `{a?: {}}`, `{a?: {b?: integer}}`
  and `{a?: *[] | [1]}` give `{}`.
- `spec/Aontu/Verdict.lean`: `Val.members` skips such a member, so
  `sum({a?: {}, b: 2})` is `2`, and `Val.genCount` doesn't count it, so
  `len(max(1)) & {x: 1, y?: {}}` admits `{x: 1}`.
- TypeScript drops an optional disjunction whose default is an empty
  map or list, as it drops any other optional member's (`BagVal.gen`),
  so `{a?: *[] | [1]}` gives `{}` as Go gives it.
- The generated rows gain 18 values for generation, rows g75 to g92,
  three sizes, rows l48 to l56, and eight calls on a bag with such a
  member, rows x1935 to x1958. Both ports answer every one as the
  definition does.
- The definition tutorial's steps 13 and 20, the definition's README
  and the language reference's aggregates section follow.

### The definition holds the hole and `each`

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes. P9's first slice.

- `spec/Aontu/Syntax.lean`: `Val` gains `hole`, the placeholder `_`.
  Where no generator fills it, it admits every value, refuses none and
  generates nothing (`Judge.hole`).
- `spec/Aontu/Verdict.lean`: `resolveD` reads a term for the member a
  generator's template is read for, and each hole reads as that member.
  A spread is read for none, and a `filter` reads its condition for each
  member it tries, so `filter(["A", "b"], upper(_))` is `["A"]`.
- `each(d, t)` is the open list of `t` read for each member of `d`, in
  the order `Val.members` reads them, and `nil` where `d` is no bag. A
  nested `each` binds its own hole, and its data is read for the outer
  member. The resolve functions recurse on their term with the member
  beside it (`termination_by structural`).
- `test/spec/def-call.tsv` gains 42 cases in rows x1809 to x1934, 11 of
  them a `filter` whose condition holds the hole. Both ports answer every
  row as the definition does but six, a wrong number of arguments
  (#426). `spec/ledger.tsv` lists them, and its bound rises from 192 to
  198. `spec/forms.tsv` gains `each` and the hole.
- No row holds a marked list element (decision 18), `key()` in a
  template, which both ports read as the member's key, or a hole
  outside a template, which both ports fill from the call's peer.
- The definition tutorial gains step 27, a list from a template, and
  the language reference's `each` section cites the rule.

### The definition holds the component functions

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Arith.lean`: `Fn` gains `cmp`, over the ten components
  of the component tree (`Cmp`).
- `spec/Aontu/Verdict.lean`: `cmpOf` builds each node, the sealed map
  of its component's name, its props and its children, from the table
  both ports keep:
  - the prop a string spec fills, written wherever it is required, and
    `""` only where it is a span of text;
  - `listitems`'s `item` a list, and the props each component admits;
  - the components each holds. Each nested list of children is spliced
    into its place, a bare string is a line where the component holds
    lines, and a node is any map whose `cmp` names a component.
- Both ports hold a node's props and children open against a
  `close()` from above, which the definition, holding no `open()`,
  leaves unsaid. No row closes a node.
- `test/spec/def-call.tsv` gains 44 cases in rows x1677 to x1808. Both
  ports answer every row as the definition does but nine, a wrong
  number of arguments (#426). `spec/ledger.tsv` lists them, and its
  bound rises from 183 to 192. `spec/forms.tsv` gains the ten
  components.
- The definition tutorial gains step 26, the component tree, and the
  language reference's Generation section cites the rule.

### The definition holds `nom`

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Text.lean` holds a name's words and the nine spellings
  `nom` writes them in, all of it in ASCII case, so none of it is the
  host's:
  - `nameWords` cuts a name at `_`, `-` and spaces, and again where
    `wordStarts`, so `HTTPServer` is `HTTP` and `Server`;
  - `capitalise` writes a word that matches an acronym as the acronym
    is written;
  - `NameStyle.write` spells the words, and `nomName` reads `.` and `/`
    as `_` first.
- `spec/Aontu/Verdict.lean`: `nomOf` answers the name in one spelling,
  or, with no style named, the sealed map of all nine. A style that
  names no spelling, a bad acronym list, and a name with no word are
  errors.
- `test/spec/def-call.tsv` gains 52 cases in rows x1521 to x1676. Both
  ports answer every row as the definition does but six, a wrong number
  of arguments (#426). `spec/ledger.tsv` lists them, and its bound rises
  from 177 to 183. `spec/forms.tsv` gains `nom`.
- No row writes the style as `""`, which Go reads as no style and TS
  refuses (#451).
- The definition tutorial's step 23 gains spelling a name, and the
  language reference's `nom` entry cites the rule.

### The definition holds `rep`, and `split` reads a pattern's matches

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Admits.lean`: `Host` no longer cuts a string at a
  pattern. It says which patterns lie in the subset that `rep` and
  `split` hand the host's pattern engine (`portable`), and where such a
  pattern's leftmost match at or after a code point falls, with what its
  groups captured (`find`).
- `spec/Aontu/Text.lean` holds what the calls make of the matches, read
  as Go's regexp reads them:
  - a scan from the left that resumes where the last match stopped, one
    code point on after an empty match, and skips an empty match that
    starts where the last one stopped (`scanMatches`);
  - the fields the matches cut (`cutFields`). A pattern other than `""`
    cuts the empty text into one empty field (`Host.cut`);
  - a replacement's `$1` to `$9`, `$&` and `$$`, any other `$` refused
    (`expandSub`).
- `spec/Aontu/Verdict.lean`: `repOf` makes `rep`, and `splitOf` refuses
  a pattern outside the subset. Neither call waits, so a call handed a
  pattern, which the checker can't read as a term, still reads to one it
  can (`resolveD_expandF_split`, `resolveD_expandF_rep`).
- The oracle's host reads fixed patterns alone, text with unnested
  groups, and `hostReads` refuses a row that hands the host another
  pattern but four outside the subset.
- `test/spec/def-call.tsv` gains `rep` in rows x1404 to x1520 and `split`
  at a pattern in rows v0 to v38. Both ports answer every row as the
  definition does but six, a wrong number of arguments (#426).
  `spec/ledger.tsv` lists them, and its bound rises from 171 to 177.
  `spec/forms.tsv` gains `rep`.
- No row splits the empty text at a pattern, where TS answers no field
  and Go one (#447). No row holds a replacement that names a missing
  group over a text with no match, which both ports answer and the
  reference may refuse (decision 20, #449).
- The definition tutorial's step 24 gains matches of a pattern, and the
  language reference's `rep` and `split` sections cite the rules.

### The definition holds `split`

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Verdict.lean`: `splitOf` makes the call, which never
  waits. The text and the separator read through their riders.
  - A string separator cuts the text at each occurrence from the left,
    the occurrences never overlapping, and keeps the empty fields
    (`splitText`). `""` cuts between every two code points.
  - A pattern separator, `re(p)`, cuts at the pattern's matches. Where
    they fall is the host's to say, so `Host` in
    `spec/Aontu/Admits.lean` gains `split`. The oracle's host splits at
    no pattern, and no row holds one.
  - Anything else is an error, a lone preference among them.
- `test/spec/def-call.tsv` gains 24 cases in rows x1332 to x1403. Both
  ports answer every row as the definition does but six, a wrong number
  of arguments (#426). `spec/ledger.tsv` lists them, and its bound rises
  from 165 to 171. `spec/forms.tsv` gains `split`.
- The definition tutorial's step 24, now escaping and splitting text,
  gains `split`, and the language reference's `split` section cites the
  rule. Step 4's quote of `Host` is refreshed.

### The definition holds `super` as a call

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Verdict.lean`: `callTerm` answers `super(x)` with
  `Val.super` of the argument as `resolveD` leaves it, before the normal
  form, so that a preference reads as its default at any depth, as both
  ports read it: `super(*1)` is `integer`, and `super({a: *1})` is
  `{a: integer}`.
- `test/spec/def-call.tsv` gains 37 cases in rows x1221 to x1331. Both
  ports answer every row as the definition does but six, a wrong number
  of arguments (#426). `spec/ledger.tsv` lists them, and its bound rises
  from 159 to 165. `spec/forms.tsv` gains `super`.
- `copy` waits on #445. The reference says it clears the marks, and
  both ports clear none on a literal argument, only through a reference.
- The definition tutorial gains step 25, the parent type, and the
  language reference's parent types section cites the rule.

### The definition holds `esc` and `usc`

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Text.lean`, a new module, holds the seven escaping
  conventions on a string's code points. With no variant, the
  convention is C and JSON in double quotes. The others are
  single-quoted C, standard SQL, POSIX shell quoting, XML's five
  entities, percent-encoding over UTF-8, and a pattern's
  metacharacters.
  - Each is a function from text to text and a partial inverse, which
    refuses text no text escapes to.
  - The C escape writes a control character below U+0020 that has no
    short form as `\u` and four lowercase hexadecimal digits, as JSON
    writes it. Its inverse reads a surrogate pair whole and refuses a
    lone surrogate.
  - Percent-encoding reads bytes back as strict UTF-8 (`utf8Decode`).
    It refuses an overlong form, a surrogate, a value past U+10FFFF and
    a sequence cut short.
- `spec/Aontu/Verdict.lean`: `escOf` makes both calls. The text and the
  variant are strings, read through their riders. An unknown variant is
  an error, and so is `usc`'s text where it has no original.
- The oracle doubles each backslash in a row's cells, which the runners
  expand, and every earlier fragment regenerates byte-identically.
- `test/spec/def-call.tsv` gains 51 cases in rows x1068 to x1220. Both
  ports answer every row as the definition does but six, a wrong number
  of arguments (#426). `spec/ledger.tsv` lists them, and its bound
  rises from 153 to 159. `spec/forms.tsv` gains `esc` and `usc`.
- The definition tutorial gains step 24, escaping text, and the
  language reference's `esc` and `usc` section cites the rules.

### The definition holds `translate`

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Verdict.lean`: `translateOf` makes the call, which never
  waits. Each argument is a string, read through its riders.
  - `expandSet` reads a set left to right. A character, a `-` and a
    character form a range, and a `-` with nothing on one side stands
    for itself. A range that descends is an error.
  - `translateChar` writes a code point the set names as the `to`
    character at the position of its last naming, or `to`'s last where
    `to` is shorter. Where `to` is empty or absent it writes nothing.
  - A range counts every code point it crosses, the surrogates too, as
    both ports do, and a surrogate written from `to` is U+FFFD, as Go
    writes it. TS writes a lone surrogate (#442).
- `test/spec/def-call.tsv` gains 34 cases in rows x966 to x1067 and one
  on a name. Both ports answer every row as the definition does but
  six, a wrong number of arguments (#426). `spec/ledger.tsv` lists
  them, and its bound rises from 147 to 153. `spec/forms.tsv` gains
  `translate`.
- The definition tutorial's step 23, now changing case and characters,
  gains `translate`, and the language reference's `translate` entry
  cites the rule.

### The definition holds `upper` and `lower`

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Verdict.lean`: `caseOf` makes both calls. Neither waits.
  - On a string, the run of code points a start and a length select,
    `caseSpan`, converts as a whole, and the rest stands. A start of
    zero or more reaches forward, and a negative one ends the run that
    far from the end. A negative length is the whole string, and both
    ends clamp.
  - A range argument is an integer, or a big integer that 64 bits hold,
    read through its riders.
  - On a number with no range, the call rounds up or down in the
    number's own leaf, exactly: `Number.round` in
    `spec/Aontu/Arith.lean`.
  - The argument reads through its riders but not through a lone
    preference, and anything but a string or a number is an error.
- `spec/Aontu/Admits.lean`: `Host` gains the case conversion, which the
  definition leaves to the engines as it leaves patterns. Both engines
  apply Unicode's default case conversion, at their own table version,
  which `DIVERGENCE.md` records. The oracle runs the host as
  `oracleHost`, through `implemented_by`, converting ASCII letters
  only, so the logical default stays free of axioms. `asciiCase`
  refuses a row that converts any other letter.
- `test/spec/def-call.tsv` gains 50 cases in rows x816 to x965 and two
  on names. Both ports answer every row as the definition does but six,
  a wrong number of arguments (#426). `spec/ledger.tsv` lists them, and
  its bound rises from 141 to 147. `spec/forms.tsv` gains `upper` and
  `lower`.
- No row holds a big integer index from 2^53 to 2^63, which TS refuses
  and Go reads (#439).
- The definition tutorial gains step 23, changing case, and the
  language reference's rounding section cites the rule. The tutorial's
  quote of `Host` is refreshed.

### The definition holds `pick` and `sort`

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Verdict.lean`: `pickOf` and `sortOf` read the members as
  the folds read them. Neither waits: each call is the list it makes,
  or an error.
  - A projector is a string or an integer, read through its riders. In
    a map member it names a key, an integer by its digits, so
    `pick([{"0": 5}], 0)` is `[5]`. In a list member it names an index,
    a string by its digits after one optional sign, so
    `pick([[1, 2]], "1")` is `[2]`. `""` names no key in `pick`, and in
    `sort` it orders the members themselves.
  - `sort` orders by exact value or by code point, and a bag whose keys
    mix the two, or hold anything else, is an error. Equal keys keep
    their order in both directions, and the direction is `asc` or
    `desc`, read through its riders.
- `Val.unride` moves from `spec/Aontu/Paths.lean` to
  `spec/Aontu/Verdict.lean`, beside the proofs that what both calls
  make is a term the checker reads.
- `test/spec/def-call.tsv` gains 72 cases in rows x597 to x812 and two
  on names. Both ports answer every row as the definition does but nine,
  a wrong number of arguments, which both read as `invalid` (#426).
  `spec/ledger.tsv` lists them, and its bound rises from 132 to 141.
  `spec/forms.tsv` gains `pick` and `sort`.
- No row holds a projector or a direction with a rider or given through
  a name, which TS reads before evaluating it and so refuses, where Go
  reads through it (#435). Nor does a row hold a string TS reads as an
  index as JavaScript's `Number()` does, such as `"1e0"`, or `""` as
  `pick`'s projector, which TS reads as a key (#437).
- The definition tutorial gains step 22, picking and sorting, and the
  language reference's `pick` and `sort` sections cite the rules. Step
  12's two references to the output now name step 13, which reads it,
  and step 21's `join` paragraph is its own paragraph again.

### The definition holds `join`

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Verdict.lean`: `joinOf` folds a bag into one string. It
  reads the members as the folds read them, each member's text the one
  `+` writes, joined by the separator, `""` where there is none.
  - Where the bag is one and its separator or a member is not settled,
    `join` waits, so the document is incomplete: `join([string], ",")`.
  - Otherwise a separator that is no string, a value that is no bag and
    a member with no text, `null`, a map or a list, are errors.
- `Made`, which was `Plus`, is the outcome of a call that can wait, and
  `Made.term` reads it as a term.
- `test/spec/def-call.tsv` gains 30 joins, rows x507 on. Both ports
  answer every row as the definition does but three, `join` with three
  arguments, which both read as `invalid` (#426). `spec/ledger.tsv`
  lists them, and its bound rises from 129 to 132. `spec/forms.tsv`
  gains `join`.
- The definition tutorial's step 21 and the language reference's
  `join` section cite the rule.

### The definition holds the `+` operator

Definition, generated rows, ADR-037's status and documentation; no
engine changes.

- `spec/Aontu/Verdict.lean`: `callTerm` makes every call, and `plusOf`
  makes a `+` from its operands' normal forms, each read through its
  riders and a lone preference first, so `*1 + 1` is `2`.
  - Two numbers add by `add`'s rules, and a sum no leaf holds is `nil`,
    an error.
  - A string beside a scalar with text joins the two texts. A number
    reads as `Number.text` in `spec/Aontu/Arith.lean` writes it: an
    integer's digits, a big decimal with its point, and a float as
    JavaScript writes a number, so `"x" + 1e21` is `"x1e+21"`.
  - Two lists concatenate and two booleans give either.
  - Anything else waits: a kind, `null`, a map, a list beside a scalar,
    a boolean beside a number. A `+` that waits generates nothing and
    refuses nothing, so `vet` reads the document as incomplete. A
    literal meets it as a pair, `Val.callAt` in
    `spec/Aontu/Syntax.lean`, rather than by the checker.
- `plusOf_lists`, `plusOf_nil_list` and `plusOf_list_lit` state
  ADR-037's rules for lists, and ADR-037 moves to the definition in
  part. Its sum of an absence waits on `maybe`.
- `test/spec/def-call.tsv` gains 60 sums, rows x300 on, which both
  ports answer as the definition does, and `spec/forms.tsv` gains `+`.
- Review on #430 adds three rules, each as both ports answer:
  - A bag that carries a mark lifts its members' marks, so
    `sum(type({a: hide(1), b: 2}))` is `3`.
  - A rider inside a lone preference reads through, so
    `add(*(meta(1, {})), 2)` is `3`.
  - A `match` whose pattern holds a call stays unmade, so an unmade
    call there is an error.
- A `+` that waits inside a `match` pattern still reads as refusing,
  where both ports wait (#432). Rows x480 on hold the three rules and
  this case, and `spec/ledger.tsv` lists the case with the definition
  moving, its bound rising from 127 to 129.
- The definition tutorial gains step 21, sums with `+`, and the
  language reference's `+` section cites the rules.

### The definition holds the folds `sum`, `least` and `greatest`

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Arith.lean`: `Number.fold` computes the three folds over
  a bag's members. `sum` adds them from the left, from the integer
  zero, each step an `add`, so a step no leaf holds leaves no value.
  `least` and `greatest` answer the first member no other is below or
  above, by exact value.
- `spec/Aontu/Verdict.lean`: `callValue` makes a fold from the members
  `Val.members` reads in its one bag's normal form. A list gives its
  elements, and a map its members in key order, but a marked member
  and an optional one whose value generates nothing. Each member must
  be a number in its normal form. `Number.least_mem`,
  `Number.least_lowest`, `Number.greatest_mem` and
  `Number.greatest_highest` hold that the two answer a member and that
  none lies beyond it.
- `Val.number?` reads a lone preference as its value, by its normal
  form `*n | super(n)`, so `add(*1, 2)` is `3` and `sum([1, *2])` is
  `3`, as both ports answer, and `Val.idents` reads a call's arguments,
  so `add(ident(1, {id: "x"}), 2)` is an `error`. `spec/forms.tsv` gains
  the calls' spellings, `Val.beq` compares two calls and the printer
  reads a call's arguments for an open container.
- `test/spec/def-call.tsv` gains 57 calls, rows x129 on, and two calls
  on a name. Both ports answer every row as the definition does but
  three, a fold with the wrong number of arguments, which both read as
  `invalid` (#426). `spec/ledger.tsv` lists them, and its bound rises
  from 124 to 127.
- Both ports leave out of the output, and out of a fold's members, an
  optional member whose value generates an empty map or list, which
  the definition generates, and they split on a disjunction (#428).
  The design note records it as decision 19, and no row holds the case.
- The definition tutorial's step 20 and the language reference's
  aggregates section cite the folds.

### The definition holds calls on numbers

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Arith.lean`: `Number.arith` computes `add`, `sub`,
  `mul`, `div`, `mod`, `rem` and unary `-` by the tower's rules. Two
  integers compute exactly and must stay in the integer leaf; anything
  with a float rounds to the nearest double, ties to even, and must
  not overflow; a float with a big integer or a big decimal computes
  nothing. Division truncates, `rem` follows the dividend's sign and
  `mod` the divisor's, and a zero divisor computes nothing in any leaf.
- `spec/Aontu/Syntax.lean` gains the form `call`, and `resolveD` in
  `spec/Aontu/Verdict.lean` makes a call once every argument reads as
  a number. A call no reading makes is ill-formed, so `vet` reads its
  schema as an error.
- `test/spec/def-call.tsv`, the eleventh generated fragment, holds 43
  calls and three calls on a name, each in three modes. Both ports
  answer every row as the definition does but nine, where a call has
  the wrong number of arguments or negates a kind and both ports
  answer `invalid` (#426). `spec/ledger.tsv` lists them, and its bound
  rises from 115 to 124.
- The definition tutorial gains step 20, calls on numbers, and the
  language reference's arithmetic section cites the rules.

### The defaults and gen profiles are decided

Definition, generated rows, the ledger and its bound in both runners,
and documentation; no engine changes.

- `spec/Aontu/Subsume.lean`: `defaultsAt` and `marksAt` decide what the
  `defaults` and `gen` profiles ask at one position, and
  `defaultsBelow` and `marksBelow` walk every position both normal
  forms have, a spread's among them under `gen`. `defaultsLe_of_walk`
  and `genLe_of_walk` prove each profile's order where `leDecF` proves
  the order and the walk fails nowhere, and
  `not_defaultsLe_of_refutes` and `not_genLe_of_refutes` refute it at
  one position.
- `test/spec/def-subsume.tsv` grows by rows f0 on, 288 pairs under
  `defaults`, and w0 on, 234 pairs under `gen`. Both ports answer
  every row as the contract allows but one: under `defaults` they
  compare a default at a map member and not at a list position (#424).
  `spec/ledger.tsv` lists it, and its bound rises from 114 to 115.
- The definition tutorial and the language reference state how the two
  profiles are decided.

### The definition holds the marks

Definition, generated rows, a generated file, two tests and
documentation; no engine changes. Ruling 10 of the design note
(`sketch/DEFINITION.0.md`, §7) is built.

- `spec/Aontu/Syntax.lean`: `type(v)` and `hide(v)` are riders with no
  record, so a marked value judges as its value does, and a mark rides
  every meet (`Val.hasMark`, `Val.marked`).
- `spec/Aontu/Output.lean`: a member of a map whose value carries a
  mark is left out of the output and still meets the data at its key.
  `Output` generates from the term's visible part, `Val.visible`, in
  which a marked member, and a map's marked spread, is optional and
  holds anything, and `output_admits` (ADR-007) holds of the visible
  part.
- `spec/Aontu/Verdict.lean`: without the fill, `vet` asks the data to be
  an instance of the schema's visible part, so
  `{a: hide({b: integer})}` against `{a: {}}` is `valid`, as both ports
  answer.
- `spec/Aontu/Subsume.lean`: `GenLe` reads the marks from the terms
  (`MarksAgree`) at every position both sides have, a container's
  spread among them, and `hide_not_genLe` shows that a mark changes
  the `gen` order and no other.
- `test/spec/def-verdict.tsv` grows by rows h0 on: a marked member
  absent, present and in conflict, with a default, nested, beside a
  seal, as a spread, under a rider and in a meet, and the value at `v`
  marked. Both ports answer every row as the definition does but four:
  a mark that a key's second declaration carries where the first
  declaration's value is the meet's answer, which both drop (#420).
  `spec/ledger.tsv` lists the four, and its bound rises from 110 to
  114. TypeScript alone drops a mark in a direct meet whose answer is
  the unmarked side (#419), which the rows leave out.
- `spec/Aontu/Names.lean`: a reference copies a body without its
  marks, at every depth and through every form that holds a term
  (`Val.unmark`), so what a body hides, the place that refers to it
  asks for. `test/spec/def-alias.tsv` grows by rows
  n0 on, which both ports answer as the definition does.
- `spec/Aontu/Alias.lean`: a reference to a name that is not recursive
  and whose body carries `type()` reads as the expansion met with a
  restriction (`Val.restrict`), a sealed map declaring the keys the
  body's maps declare, each optional and restricted in turn, and a
  sealed list the same by position, so the copy admits nothing the
  definition does not declare, down to a kind, a disjunction, a
  preference or a name, where the seal stops. The seal follows a
  selection to the result it makes, and a recursive name takes none,
  as both ports read it. `test/spec/def-alias.tsv` grows by rows
  o0 on, which both ports answer as the definition does.
- `spec/forms.tsv` holds `type` and `hide`.
- Decision 18 of the design note asks about a marked list element,
  which both ports leave out of the output (#421).
- The definition tutorial reads the marks at steps 10, 13 and 14, and
  the language reference cites the rules.

### The definition reads the key a spread is tried on

Definition, generated rows, two generated files, two tests and
documentation; no engine changes. Ruling 13 of the design note
(`sketch/DEFINITION.0.md`, §7) is built, and with it P6, the power to
represent JSON Schema, lands.

- `spec/Aontu/Syntax.lean`: the term `key`, printed `key(0)`, is the
  key of the member a spread is tried on. `Val.atKey` writes the key in
  at the spread's own position, through `&`, the riders and the
  scrutinee of a `match`, which is where the importer writes it.
- `spec/Aontu/Admits.lean`: the map rule tries its spread on each
  member under the member's key, and the list rule on each element
  under its position, written as a string, `"0"` first, as both ports
  read `key(0)` in a list. A `key` no spread has read refuses every
  value, and a `match` on a literal judges as its first arm whose
  pattern admits the literal, else as its default, and refuses with
  neither.
- `spec/Aontu/Check.lean`: the checker carries the key a spread is
  tried under (`checkWithKey_judge`).
- `spec/Aontu/Meet.lean`: a declared member meets the spread read under
  its key, with the selection made where the checker reads every
  pattern (`Val.selectNow`, `admits_selectNow`), so
  `{a: string, &: match(key(0), "a", integer, nil)}` is a conflict. Two
  spreads that read the key meet as written.
- `spec/Aontu/Subsume.lean`: `map_le_spread` and `list_le_spread` take
  spreads that read no key, and `leDecF` proves no pair whose spreads
  read one.
- `test/spec/def-trial.tsv` grows by rows y0 on: a spread that selects
  on the key, an arm that admits, one that refuses, the default, no
  arm, a pattern over the key's length, two such spreads met, one under
  a rider, one beside a declared member, and a list's positions. Both
  ports answer every row as the definition does.
- `spec/forms.tsv` holds `key`, so `spec/forms-outside.tsv` is empty,
  and the importer's forms check, `ts/test/jsonschema-forms.test.ts`
  and `go/jsonschema_forms_test.go`, is bounded at no form.
- The definition tutorial reads the key at step 19, and the language
  reference cites the rule in its section on spreads.

### The definition holds the riders

Definition, generated rows, a generated file, four tests and
documentation; no engine changes. Ruling 14 of the design note
(`sketch/DEFINITION.0.md`, §7) is built.

- `spec/Aontu/Syntax.lean`: `meta(v, r)`, `deprecate(v, r)` and
  `ident(v, r)` are one form, `ride`, with a `Rider` naming the call
  and the record as the members of a map of data, the one record both
  ports take. One rule of `Judge` makes it judge as its value
  (`judge_ride_iff`). Generation, the meet, the checker, the parent
  type, the expansion and the selections pass through it, and so do a
  path (`Val.at`), a declared default (`Val.declaresDefault`) and the
  kind that gives a meet its parent (`Val.isKind`). `ride_le_iff` and
  `le_ride_iff` in `spec/Aontu/Subsume.lean` put a rider and its value
  below each other, and `defaults_sees_through_riders` keeps the
  default a rider's value declares.
- `spec/Aontu/Names.lean`: a reference reads a declaration's body
  without the `ident()` at its top or on a term of its top meet, and
  keeps one inside it (`Val.unident`). `Decls.identMisplaced` in
  `spec/Aontu/Verdict.lean` holds of an `ident()` anywhere else, in the
  schema or in any body, a body no reference reads included, which
  `vet` answers as `error`, as both ports refuse it with `ident_place`.
- `spec/Aontu/Data.lean` holds the equality of data, which the
  structural equality of terms reads in a rider's record.
- `test/spec/def-alias.tsv` grows by rows r0 on: the riders alone,
  under a key, in a meet and on a declaration; an `ident()` out of
  place, inside another, inside a `meta()`, in a recursive body and in
  a body no reference reads; and a rider on a kind, which keeps the
  kind's parent. Both ports answer every row as the definition does.
- `test/spec/def-path.tsv` grows by rows q0 on, paths through the
  riders. Both ports answer every row as the definition does but q21
  and q22, a path inside a rider's value to a member beside it, which
  both leave `incomplete` (#416). `spec/ledger.tsv` lists the two, and
  its bound rises from 108 to 110.
- `spec/forms.tsv` holds the three calls, so `spec/forms-outside.tsv`
  keeps `key` alone, and the importer's forms check is bounded at one
  form.
- The definition tutorial reads the riders at steps 8 and 19, and the
  language reference cites the rules.

### A size its container literal breaks is an error in the definition

Definition, generated rows and documentation; no engine changes.
Ruling 9 of the design note (`sketch/DEFINITION.0.md`, §7) is built.

- `spec/Aontu/Verdict.lean`: `sizeClash` reads a meet's `len(c)`
  against its container literals, met. Where `c`'s upper half refuses
  the count of what the literals generate, `Val.illFormed` holds and
  `vet` answers `error`. The upper half drops the lower ends and reads
  an exact size as its upper end. A literal short of its size is tried
  at generation, after the fills, as before. `illFormed` reads a
  meet's sizes once, whole, through `illChain`.
- `test/spec/def-verdict.tsv` grows by rows l0 on, the sixteen cases
  of `lenCases` in three modes, which both ports answer as the
  definition does.
- Building it found that both ports refuse a disjunctive size as an
  argument (#413). The rows leave it out, and the design note opens
  decision 16 on it.
- The definition tutorial reads the size clash in step 14, and the
  language reference states the rule under the definition's name for
  it. `spec/README.md` and the design note say it is built.

### The definition's `defaults` profile counts only a declared default

Definition and documentation; no engine changes, and no row changes.
Ruling 11 of the design note (`sketch/DEFINITION.0.md`, §7) is built.

- `spec/Aontu/Subsume.lean`: `Val.declaresDefault` holds of a
  preference, and of a disjunction whose preferred arm the rank rule
  picks. `DefaultsLe` asks the general side for a default singling out
  the same value only where the specific side declares one. A literal's
  own value is no default, as the reference's effective default reads
  it and both ports answer.
- `DefaultsLe.of_lit`: a literal below a value in the order is below it
  under `defaults` too, so `integer` over `1` holds, as
  `kind-over-scalar` in `test/spec/subsume.tsv` answers.
  `defaults_sees_the_default` stands, and `normalise_lit` in
  `spec/Aontu/Meet.lean` states that a literal is its own normal form.
- The definition tutorial reads the narrowed contract. The language
  reference, `spec/README.md` and the design note say it is built, and
  that the `defaults` rows wait on a procedure that decides it.

### The definition holds `map` and `list` as kinds

Definition, generated rows, both implementations and documentation.
Ruling 15 of the design note (`sketch/DEFINITION.0.md`, §7) is built.

- `spec/Aontu/Syntax.lean`: the words `map` and `list` are the forms
  `mapKind` and `listKind`. Each admits every map, or every list, and
  refuses every other value (`spec/Aontu/Admits.lean`). Evaluation
  singles out no instance of either (`spec/Aontu/Output.lean`), where
  `{}` and `[]` are singled out as themselves.
- `spec/Aontu/Subsume.lean`: every map is below `map` and every list
  below `list` (`map_le_mapKind`, `list_le_listKind`), and the open `{}`
  and `[]` are above them (`mapKind_le_open_map`,
  `listKind_le_open_list`), so a kind and its empty container admit the
  same values. `leDecF` decides these pairs.
- `test/spec/def-fragment.tsv` grows by rows k0 on: each word alone,
  under a key and in a few meets, against all 24 instances.
  `test/spec/def-subsume.tsv` grows by rows m0 on: each word against
  the containers, the ends, `string` and `integer`.
- `spec/forms.tsv` holds the two words, so `spec/forms-outside.tsv`
  loses them, and the importer's check is bounded at four forms.
- Both implementations: where the specific side is `map` or `list`,
  `subsume` refuses a general map that requires a key or is sealed, and
  a general list that has a position or is sealed with no spread, each
  with a failing case the kind admits. Otherwise it holds each member
  and the spread to `any`. So `{}`, `[]` and `{x?: any}` subsume their
  kinds, where both ports answered `does_not_subsume` (#410), and a
  member with no failing case, as in `{x?: len(2)} ⊒ map`, is
  `undecided`. `test/spec/subsume.tsv` pins the cases.
- The definition tutorial reads the kinds at step 6 and the four forms
  still outside at steps 19 and 20, and the language reference cites
  the rules.

### `subsume` names a failing case for every no

Both implementations (#375, #384, #408).

- `does_not_subsume` now stands only on a failing case, a value the
  specific side admits and the general side refuses. Where no rule
  decides a pair, the walk looks for one among a few values of each
  kind, a sample of each named format, either side's ends, excluded
  values, divisors and patterns, and two lists. Where it finds none,
  the answer is `undecided` with the new reason code `sub_no_witness`,
  where it used to be `does_not_subsume`. `re("^a") ⊒ re("^ab")` and
  `string ⊒ format("email")` are two such pairs.
- `string` covers a residual that refuses `""` and whose lower end
  starts after `.`, as no path's spelling does: `string ⊒ min("a")`
  subsumes. A residual covers `string` where nothing in it refuses a
  non-empty string: `above("") ⊒ string` subsumes. `string ⊒ above("")`
  stays `does_not_subsume`, since `above("")` admits `path(.x)`.
- A length demand admits a string or a path of its length:
  `len(2) ⊒ "xy"` subsumes, as `len(2) & "xy"` already evaluated.
- A spread on the general side no longer fails a sealed specific side
  that has no spread of its own: `{&: integer} ⊒ close({x: integer})`
  subsumes. The nine rows of `spec/ledger.tsv` that held this retire,
  and the ledger's bound falls to 108.
- The Go port no longer panics on a `format()` residual over a number.

### The transparency-log client is in both implementations

Both implementations (G10 phase 2).

- `ts/src/tlog.ts` is the TypeScript half of the client, over
  `@aontu/mod`, which the npm package now depends on. It wraps the same
  verifying calls as `go/tlog.go`: record, node and tree hashing,
  inclusion and consistency proofs, tile addressing, and note and
  checkpoint verification.
- The shared suite has a `tlog` mode, and `test/spec/tlog.tsv` runs the
  golden vectors in `test/vectors/tlog.json` through both
  implementations.
- Go: `TlogParseTree` refuses a checkpoint whose size is above
  2^53−1, as TypeScript does.

### The definition builds on Lean 4.24.1

Definition and CI; no engine changes, and no row changes
([ADR-077](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-077--the-definition-is-pinned-to-lean-4241)).
On macOS 26 the oracle Lean 4.15.0 linked aborted at load, since its
linker leaves `SG_READ_ONLY` off `__DATA_CONST`; 4.24.1 links with
LLVM 19. Releases from 4.25.0 hold a string as bytes, which puts
`Classical.choice` under every theorem about the order on strings, so
4.24.1 is the newest the definition can take.

- `spec/lean-toolchain` and `spec.yml`'s pinned download name 4.24.1.
- The proofs follow the core library's renames and implicit
  arguments; no statement changed, the axioms are as they were, and
  `make spec` regenerates every row byte for byte.

### A rider's record is no export loss

Both implementations
([ADR-074](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-074--what-a-riders-record-holds-is-no-export-loss)).

- `aontu jsonschema` reports no loss for what a `meta()` or `ident()`
  record holds. A convention holding another kind of data, a key naming
  a JSON Schema keyword, a key the schema writes already or the
  declarations gave several values, the record of a definition whose
  uses are written as another, an `$id` a `$ref` inside would resolve
  against, an anchor its resource already holds, and a dynamic reference
  written as its `$ref` are left out of the schema without a report,
  where the entries below report them.
- An export whose only losses were in records is `ok`, and `--strict`
  passes it. Each schema is the one it was.

### An `ident()` record takes any key

Both implementations
([ADR-073](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-073--an-ident-record-is-open-declaration-metadata)).

- `ident(v, r)` takes a record of concrete data under any keys:
  `%a = ident(1, {owner: "core"})` is accepted where it refused with
  `func_arg`. Only a record that is not a map of concrete data refuses.
  The rest is unchanged: only a declaration carries the record, a copy
  drops it, and it is in no canon and no hash.
- The JSON Schema exporter reads the identity from `id`, `anchor`,
  `dynamicAnchor` and `defs` where each holds text, and reports one
  holding anything else as a loss. Any other key becomes a keyword of
  its own name on the definition; a JSON Schema keyword, a keyword the
  definition writes already, and a key the declarations gave several
  values are reported losses, as is every key of a definition left
  unwritten because another that says the same is written for its uses.

### A `meta()` record takes any key

Breaking, both implementations
([ADR-072](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-072--a-meta-record-is-open-metadata)).

- `meta(v, ...r)` takes a record of concrete data under any keys:
  `meta(1, {colour: "red"})` is `meta(1,{"colour":"red"})`, where it
  refused with `func_arg`. Only a record that is not a map of concrete
  data refuses, and `x` is a key like any other.
- The JSON Schema exporter reads its conventions itself, each with the
  kind its keyword takes, and reports one holding another kind as a
  loss: `meta(number, {title: 1})` exports no `title`. Any other key
  becomes a keyword of its own name, and one named as a JSON Schema
  keyword is dropped with a loss, as a member of `x` was.
- The importer writes a keyword JSON Schema does not name under its own
  name rather than under `x`, which changes the canon and hash of an
  imported schema that has one. An unknown keyword named `comment` or
  `dynamicRef` is a reported loss, since the export writes those keys
  as `$comment` and `$dynamicRef`.
- The hover in both language servers shows only the text a `title` or
  `description` holds.
- TypeScript: a schema keyword named `toString`, `constructor` or
  `__proto__` imports as an annotation, as it does in Go, where the
  importer refused it with `jsonschema_schema`
  ([#392](https://github.com/aontu-lang/aontu/issues/392)). A record
  key of one of those names works in both ports.

### `multiple(n)` is renamed `mulof(n)`

Breaking, both implementations. The divisibility atom is spelled
`mulof(n)`: the engines, the grammars (`mulof` listed before `mul`, as
`multiple` was), the language servers' completions and hover, the
JSON Schema importer (`multipleOf` and `type: "integer"` import as
`mulof`), the definition (`Val.mulof`, `Judge.mulof`,
`mulof_le_mulof`) and the shared rows (`test/spec/constraint-mulof.tsv`,
every `def-*.tsv` row that carries one). A document that still spells
`multiple(n)` fails with `unknown_function`, as any unknown name does.
The exporter is unchanged: `mulof(n)` crosses to `multipleOf`, and
`number & mulof(1)` to `type: integer`.

### A push is checked in two minutes, a pull request in five

Process; no engine changes
([ADR-071](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-071--a-push-is-checked-in-two-minutes-and-a-pull-request-in-five)).

- `make quick` is the check before a push: the comment gate, both
  builds, the gate group and the Go suite, 89 seconds with a cold Go
  test cache.
- Every `build.yml` job carries `timeout-minutes: 5`.
- `spec.yml` runs from the daily run and by hand only, no longer on a
  push or pull request that touches `spec/`.

### CI runs a happy path and a sample; the full run is daily; releases come from `release`

Process and test layout; no engine changes
([ADR-070](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-070--the-standard-ci-run-samples-the-daily-run-decides-and-releases-come-from-release)).
The run on `main` took twenty-three minutes wall clock over sixteen
jobs, its critical path the coverage gate at twenty, and every pull
request push ran it twice.

- `.github/workflows/build.yml` is the standard run, on every push and
  pull request, Linux only, about three minutes: `happy` (both ports
  build, the tree does not change under `make build-ts`, the comment
  gate, Go's build and vet, the gate group of the TypeScript suite),
  `go` (the Go suite whole) and `sample` (one group of the TypeScript
  suite, chosen by the run number; `workflow_dispatch` takes a group or
  `all`). A push supersedes the running build of its branch.
- `.github/workflows/daily.yml` is the full run, nightly on `main` and
  on every push to `release`: the TypeScript and Go matrices over three
  operating systems, the coverage gate, the use cases, the system, the
  definition and the prose gate, as `build.yml` ran them before.
- `.github/workflows/spec.yml` holds the definition's job, run in the
  standard CI when `spec/` or its rows change and in the daily run
  always, with `spec/.lake` cached between runs; `docs.yml` keeps the
  prose gate and runs only from the daily run and by hand.
- `ts/test/groups.tsv` names the groups, `ts/scripts/test-group.cjs`
  runs them (`make test-group G=n`), and `ts/test/groups.test.ts` holds
  every test file to exactly one group. Three files were split to fit a
  group: the shared-spec rows run in six shares (`SHARES`), the
  executed documentation pages in three shards (`docs-shard-2.test.ts`,
  `docs-shard-3.test.ts`, by `AONTU_DOCS_SHARD`), and the JSON Schema
  corpora by dialect (`jsonschema-suite-2019.test.ts`,
  `jsonschema-suite-earlier.test.ts`, sharing `suite-corpus.ts`).
- Releases come from the `release` branch, a fast-forward of `main`:
  `make publish` bumps on `main`, moves `release` and dispatches
  `publish.yml` there, and the workflow refuses a dispatch from any
  other ref or a `release` that carries a commit `main` does not.
  `docs/release-and-tag.md`, "Two branches".

### The definition holds `match` and `filter` inside a value

Definition, generated rows, and documentation; no engine changes. This
lands P4 of the definition's plan: every trial schema and selection of
the language is in the definition.

- `spec/Aontu/Syntax.lean`: the forms `match(s, p₁, r₁, …, d?)`, as
  `select` since Lean keeps `match`, and `filter(s, c)`;
  `spec/Aontu/Verdict.lean`: `selectArm`, the first result whose
  pattern admits the value, the default, or `nil` with none; `resolveD`,
  a term with its selections made, each `match` whose scrutinee
  generates a value its selected result and each `filter` whose source
  generates a container the members its condition admits, a scalar
  source `nil`, and one whose scrutinee or source generates nothing left
  standing; `Decls.readR`, how a document reads, its expansion with its
  selections made, which `Vet`, `vet` and the path readings now use.
  Neither form is tried on a value, so neither is checkable, and the
  walkers over names (every argument unguarded), paths, expansions,
  domains and equality take both.
- `vet_iff` and `vet_sound` now assume the schema as read, not as
  written, is one the checker can read, which `readR_checkableA` gives
  for a schema without selections, and `decide` settles for one with.
- Theorems: `selectArm_first`, `selectArm_next`, `selectArm_default`,
  `resolveD_filter_list` and `resolveD_filter_scalar`, the language's
  rules for the two forms.
- `test/spec/def-trial.tsv` gains 108 rows, 36 documents with `match`
  and `filter` inside values in the three modes, scrutinees and sources
  literal; both ports answer every row as the definition does, and the
  ledger is unchanged. A selection inside a recursive name's body is
  read by the checker unmade, so such documents stay out of the rows.
- The tutorial's steps 14 and 16 read the forms, the pass and the
  theorems; the design note's P4 row records the landing. Three words
  of the tutorial's trial steps that the prose gate refused are
  reworded, and the gate passes again.

### The definition holds the profiles of `subsume`

Definition and documentation; no engine changes. The first half of
P5's remaining work (`sketch/DEFINITION.0.md`, §6).

- `spec/Aontu/Subsume.lean`: `Profile`, the three profiles `aontu
  subsume` answers under, and one contract per profile,
  `ProfileCorrect`: `values` asks `Le`, so its contract is
  `SubsumeCorrect`; `defaults` asks `DefaultsLe`, `Le` and that at
  every position where the specific side's normal form singles out a
  value, the general side's singles out the same, so a default survives
  into the general side unchanged, and one the general side adds is no
  obligation; `gen` asks `GenLe`, `DefaultsLe` and that the marks
  agree, which are not yet terms of the definition and enter as a
  predicate (decision 10 of §7). `defaults_sees_the_default` proves
  the reference's `compat_default_changed` case: `*2 | number` is
  below `*1 | number` in the order and not under `defaults`.
- The reference's table of rules, "Rules, by value former", as theorems
  of `Le`: the ends (`le_nil_iff`, `any_le_iff`), the kinds
  (`leaf_le_number`, `leaf_le_leaf_iff`, `number_not_le_leaf`,
  `string_le_anyString`, `anyString_not_le_string`), the literals
  (`lit_le_lit_iff`, `lit_num_le_leaf`, `lit_str_le_string`), the
  bounds, `multiple`, patterns and formats under the kinds that cover
  their domains, disjunction (`arm_le_or`, `or_le_iff`,
  `le_or_of_mem`), preference (`le_pref`, `pref_le_or`, `or_le_pref`)
  and the meet (`le_meet_iff`). One row the table overstates:
  `string` refuses `""`, so it is not above a pattern that matches it
  (`re_not_le_string`) nor above `max("b")` (`max_str_not_le_string`);
  `string & empty()` is.
- The tutorial's step 10, `spec/README.md` and the design note follow.

### The definition's order has rows

Definition, generated rows, both runners and documentation; no engine
changes. The second half of P5's work on the order.

- `spec/Aontu/Subsume.lean`: `leDecF`, the order decided with its proof
  where the scalars and the connectives decide it (it returns
  `Option (PLift (a ⊑ b))`, so `leDecF_sound` holds by construction),
  and `not_le_of_witness`, that an instance one value admits and the
  other refuses puts the first outside the order.
- `test/spec/def-subsume.tsv`, the ninth fragment: 2,326 `subsumption`
  rows, every pair of 50 values (the first fragment's level and the
  third's bases) under the key `v`, the general first, under the
  `values` profile, each allowing the answers the contract allows,
  `undecided` always among them; `subsume_rows_exact` makes them the
  definition's. Both runners read the mode (`ts/test/spec.test.ts`,
  `go/spec_test.go`), and `make spec` writes the file.
- Both ports answer every row as the contract allows but three, in the
  ledger under #346: a sealed list with a spread,
  `close([integer, &: integer])`, admits a longer list in the definition
  and keeps its length in both ports, which put it below
  `close([integer])`. The ledger's bound rises to 92.
- The reference's row for a kind over a residual is corrected: `string`
  covers no string residual, since each may admit `""`, and
  `string & empty()` covers every one. The design note records decisions
  11, the effective default under `defaults`, and 12, a
  `does_not_subsume` with no witness (#375), both open.

### The definition holds the order on maps and lists

Definition, generated rows and documentation; no engine changes.

- `spec/Aontu/Admits.lean`: `judge_root`, that no rule reads the root,
  so a judgement under one root is a judgement under any; the members
  of a container are judged under the root of the whole document, and
  `Le` speaks of instances, each its own root, so the order on
  containers rests on it (`admits_of_le`).
- `spec/Aontu/Subsume.lean`: the table's rows for maps and lists as
  theorems. `map_le`: a map on the general side with no spread is above
  a map on the specific side when each key it declares, the specific
  side declares too, with a value below it and required where the
  general side requires it, and a sealed general side has a sealed
  specific side declaring no key it does not; `not_le_map_required`, the
  reference's `compat_required_added`; `list_le`, the same by position,
  a sealed general side asking a sealed specific side of its length with
  no spread. The reference's rule for an optional key the specific side
  lacks is not among them: an open specific side admits any value at
  it, which both ports overlook (#377).
- `leDecF` decides two maps and two lists whose general side has no
  spread (`fieldsDec`, `keysDec`, `itemsDec`), so `test/spec/def-subsume.tsv`
  grows to 2,400 rows, 74 more pairs proven below; both ports answer
  every row as the contract allows but the three #346 rows, renumbered
  in the ledger.

### The definition holds the constraint algebra's order

Definition, generated rows and documentation; no engine changes.

- `spec/Aontu/Subsume.lean`: the reference's second subsumption table,
  the one under the constraints, as theorems: an interval below one that
  contains it (`min_le_min_iff`, `max_le_max_iff`,
  `above_le_above_of_le`, `beneath_le_beneath_of_le`, `min_le_above_iff`,
  `max_le_beneath_iff`, `above_le_min_of_le`, `beneath_le_max_of_le`,
  and `min_str_le_min_iff` and `max_str_le_max_iff` for strings), a
  concrete number below exactly the bounds that admit it
  (`lit_le_min_iff`, `lit_le_max_iff`, `lit_le_above_iff`,
  `lit_le_beneath_iff`), `neq` of fewer values above `neq` of more
  (`neq_le_neq`) and `len` following its count (`len_le_len`), with
  `String.le_trans` beside them.
- `leDecF` decides these rows, so `test/spec/def-subsume.tsv` grows to
  2,430 rows, 30 more pairs proven below, and both ports answer every
  row as the contract allows but the three #346 rows, renumbered again
  in the ledger.

### The tenth fragment compares recursions through each other

Generated rows, the ledger and documentation; no engine changes. A P5
step (`sketch/DEFINITION.0.md`, §6).

- `spec/Oracle.lean`: eight more documents, two names recursive through
  each other and their unfolding, a name recursive through itself, and a
  list of cells with a sealed empty map as its end beside a cell with
  `any` tail, so `test/spec/def-subsume-docs.tsv` grows to 310 rows over
  20 documents.
- `spec/ledger.tsv`: four more rows under #377, the optional key now
  inside a recursion, which both ports skip where the specific side is
  open; the bound rises to 117. A recursion through a list against `any`
  at its position, which both ports put below the recursion, is #387;
  the oracle cannot write it while its printer declines a sealed list
  holding a reference.

### The definition holds the order on documents

Definition, generated rows, the ledger and documentation; no engine
changes. A P5 step (`sketch/DEFINITION.0.md`, §6), for the
reference's row on recursive positions.

- `spec/Aontu/Subsume.lean`: `InstanceD` and `LeD`, the order on two
  documents each read under its own declarations as `vet` reads it, with
  `SubsumeCorrectD` its contract; `instance_of_checkable` and
  `leD_of_le`, that two readings that read no name are ordered as under
  the empty environment; `alias_le_unroll` and `unroll_le_alias`, that a
  recursion and its unrolling are below each other; `not_leD_of_witness`,
  refuting by `checkR`; and `leDecD`, the order decided where both
  readings read no name.
- `spec/Oracle.lean`: the tenth fragment, `oracle subsumedocs`, 12
  documents with declarations compared pairwise, 122 `subsumption` rows
  in `test/spec/def-subsume-docs.tsv`; `make spec` regenerates it.
- `spec/ledger.tsv`: five rows under #377, a recursive general side with
  an optional key against an open specific side, which both ports put
  below it; the bound rises to 111.
- `ADR.md`: ADR-067 reads as moved to the definition in part, the
  recursion as the definition it names held by `LeD` and the unrolling
  theorems, the renaming of a recursion still open.
- Two review findings on the previous step: `list_le_spread` asks
  nothing of the general list's seal, which fixes no length beside a
  spread, so `leDecF` decides eleven more pairs and the ninth fragment
  has 3,265 rows, two of them #346 rows (an open list with the spread of
  a sealed one, which the ports put outside it) and the ledger at 113;
  and the printer counts a reference or a path as an open container
  beneath `close()`, since either may stand for one.

### The definition holds a spread on the general side and `multiple` under the order

Definition, generated rows, the ledger and documentation; no engine
changes. A P5 step (`sketch/DEFINITION.0.md`, §6).

- `spec/Aontu/Subsume.lean`: `map_le_spread` and `list_le_spread`, the
  table's rule for a spread on the general side, which holds every
  member of the specific side: each value it declares is below the
  spread, and its other members are refused by a seal or held by its
  own spread, itself below; `Number.multipleOf_trans` and
  `multiple_le_multiple`, `multiple(a)` below `multiple(b)` where `a` is
  a multiple of `b`. `leDecF` decides the three.
- `spec/Oracle.lean`: eight more values, maps and lists with a spread or
  a seal and two divisors, so `test/spec/def-subsume.tsv` grows to 3,254
  rows over 58 values; the printer spells a sealed map as `close({…})`
  where no open container sits beneath it.
- `spec/ledger.tsv`: the three #346 rows under their new numbers, five
  rows under #377 (an optional key of the general side against a spread
  on the specific side, which both ports put below it) and nine under
  #384, a false negative the rows found: a spread on the general side
  against a sealed specific side, which both ports answer
  `does_not_subsume` where the order holds. The bound rises to 106.

### Thirteen language decisions read as moved to the definition

Documentation only; the first step of P7 (`sketch/DEFINITION.0.md`,
§4 and §6).

- `ADR.md`: ADR-004, 007, 011, 045, 046, 048, 049, 050, 051, 053, 055
  and 058, and ADR-034 in part, carry the status "Moved to the
  definition", each naming the module and the theorems that hold its
  rule, in the index and in the record; the text of each stays as its
  history. An ADR whose construct the definition does not yet hold keeps
  its status, and the design note's P7 row says which and why.
- `docs/reference-language.md`: each section that explains a rule the
  definition holds ends by citing it, the module and the theorems, 32
  citations from the value lattice to the trial schemas; a section whose
  construct waits on a decision cites the decision instead (`map` and
  `list` as kinds, the `defaults` and `gen` profiles, a size at the
  meet).

### The importer's forms are checked against the definition

Definition, a generated file, two tests and documentation; no engine
changes. The first step of P6 (`sketch/DEFINITION.0.md`, §6).

- `spec/Oracle.lean`: `oracle forms` writes `spec/forms.tsv`, every form
  of `Aontu/Syntax.lean` with its spelling as the oracle's printer
  writes it, a word, the name of a call, or a mark of the grammar, each
  call's spelling held to the printer first; `make spec` regenerates it.
- `ts/test/jsonschema-forms.test.ts` and `go/jsonschema_forms_test.go`:
  the importer's output over every schema of the suite in its five
  dialects, of Ajv's extras and of the SchemaStore subset, with and
  without defaults, 3,504 imports, strings removed, is read for its
  calls and words, 21 and 9, each a row of `spec/forms.tsv` or of
  `spec/forms-outside.tsv`, the six forms the definition lacks, each on
  a decision of the design note's §7: `key` (decision 13), `meta`,
  `deprecate` and `ident` (14), and the words `map` and `list` (15). A
  row of the outside file the importer stops writing fails the check,
  so a form that enters the definition leaves the file.
- The tutorial's step 19 reads the two files and an import that writes
  all six; the design note's P6 row is partial with the three decisions
  open, and `spec/README.md` and the testing page list the files and the
  check.

### The definition holds `rest` inside a value

Definition, generated rows, and documentation; no engine changes.

- `spec/Aontu/Syntax.lean`: the form `rest(t, c₁, …)`, a cover the
  record `Cover` of its `if`, `keys` and `members`, each written or not;
  `spec/Aontu/Admits.lean`: its rules of `Judge`, `rest` and `restNone`,
  each cover's trials answered by functions of the cover as `nof`'s
  branches are, a member evaluated where an applying cover's `keys`
  admits its key or its `members` admits it, the rest held to `t`, and a
  scalar admitted; the checker (`restEvaluatedWith`, aligned with the
  relation by `restEvaluatedWith_eq`), the walkers over names (a cover's
  `if` unguarded, tried on the whole; its `keys`, `members` and the term
  `t` guarded), paths and expansions, the normal form's domains and
  equality, generation (none), the parent type (`any`) and `Val.untried`
  (`any`) each take the form.
- `spec/Aontu/Trial.lean`: ADR-058 as theorems, `rest_admits_scalar`
  and `rest_nil_closes`, `rest(nil)` with no cover admits a container
  only where it has no members.
- `test/spec/def-trial.tsv` gains 177 rows, 59 documents with `rest`
  inside values in the three modes; both ports answer every row as the
  definition does, and the ledger is unchanged. A `nil` cover, which
  TypeScript refuses where Go drops it (#368), and a cover's `if` that
  is the name it is declared under, which TypeScript cannot answer
  (#360), stay out of the rows until the ports agree.
- The tutorial's step 16 reads the rules, the theorems, the checker's
  case and a tour example; the design note's P4 row records the step.

### The definition holds `contains` inside a value

Definition, generated rows, and documentation; no engine changes.

- `spec/Aontu/Syntax.lean`: the form `contains(c, n)`, `contains(c)`
  read as `contains(c, min(1))`, as the canon writes it;
  `spec/Aontu/Admits.lean`: its rules of `Judge`, `contains`,
  `containsNone` and `containsBig`, each member tried alone by `c` and
  the number admitted judged by `n`, a scalar refused; the checker, the
  walkers over names (the term `c` guarded, as a spread is, the count
  not), paths and expansions, the normal form's domains and equality,
  generation (none), the parent type (`any`) and `Val.untried` (`any`)
  each take the form.
- `spec/Aontu/Trial.lean`: ADR-051 as theorems, `judge_contains_empty`,
  a count over an empty list judges as `n` judges `0`, and
  `contains_refuses_scalar`.
- `test/spec/def-trial.tsv` gains 159 rows, 53 documents with
  `contains` inside values in the three modes; both ports answer every
  row as the definition does, and the ledger is unchanged.
- The tutorial's step 16 reads the rules, the theorems, the checker's
  case and a tour example; the design note's P4 row records the step.

### The definition holds `when` inside a value

Definition, generated rows, and documentation; no engine changes.

- `spec/Aontu/Syntax.lean`: the form `when(c, t)` and `when(c, t, e)`,
  its `else` an `Option Val`; `spec/Aontu/Admits.lean`: its three rules
  of `Judge`, `whenThen`, `whenElse` and `whenPass`, the condition's
  answer picking the branch and an `else` not written admitting; the
  checker, the walkers over names, paths and expansions, the normal
  form's domains and equality, generation (none), the parent type
  (`any`) and `Val.untried` (`any`) each take the form.
- `spec/Aontu/Trial.lean`: ADR-050 as theorems, `judge_when_iff`, a
  conditional holds the value to the branch its condition picks, an
  `else` not written reading as `any`, and `when_nil_refuses`,
  `when(c, nil)` refuses every value `c` admits.
- `test/spec/def-trial.tsv` gains 159 rows, 53 documents in the three
  modes: `when` inside values, and a trial beside a disjunction whose
  preferred arm it refuses. Both ports answer every row as the
  definition does but eleven: the nine of a name recursive through a
  conditional alone, which join `spec/ledger.tsv` under the alias-cycle
  rule (#361), and the two of the refused default, where the definition
  lets the disjunction fall to its live arm and the ports leave it
  generating nothing (#365); the bound rises from 78 to 89.
- The tutorial's step 16 reads the rules, the theorems, the checker's
  case and a tour example; the design note's P4 row records the step.

### A container a trial refuses is invalid

Definition, generated rows, and documentation; no engine changes.

- `spec/Aontu/Verdict.lean`: `invalid` also where the meet of the
  schema with the data, read whole, refuses the value it gives with its
  trials and sizes unread, each `nof`, `must`, `len` and `unique` as
  `any` (`Val.untried`, `RefusedAt`, computed as `refusedAt` beside
  `refusedAt_iff`). Both ports try a container once its members have
  all arrived, so a default inside a container is tried with it, where
  a scalar default a trial refuses yields at the meet; the definition
  now reads both as the ports do. `vet_invalid_not_instance` gives way
  to `vet_invalid_refuses`: `invalid` refuses the data as written or as
  filled, since a fill a trial refuses is `invalid` in both ports though
  the data as written may be an instance. `dead_refuses` proves a dead
  term refuses every value.
- Twenty-one rows of `test/spec/def-trial.tsv` move from `incomplete`,
  or `valid` under `--partial`, to `invalid`, as both ports answer, and
  leave the ledger, whose bound falls from 99 to 78; no other fragment
  changes.
- The tutorial's step 14 reads the new clause and the restated theorem;
  the design note rules decision 8.

### The definition holds `nof` and `must` inside a value

Definition, generated rows, and documentation; no engine changes.

- `spec/Aontu/Syntax.lean`, `spec/Aontu/Admits.lean`: `nof(n, c₁, …)`
  and `must(c, m)` are forms of the value syntax with their rules in
  `Judge`. A trial tries each branch on the value, reads each branch's
  own answer and counts the branches that admit it, and judges as `n`
  judges the count, an integer; `must(c, m)` judges as `c` does. A
  branch that neither admits nor refuses the value, a name declared as
  itself alone, leaves the trial unjudged, and a count no integer leaf
  holds is refused. The count and the branches are unguarded positions
  of the alias-cycle rule, so `%T = nof(0, %T)` is an `error`, where
  `%T = {a?: nof(0, %T)}` recurses through its key.
- `spec/Aontu/Trial.lean` holds the decisions as theorems in place of
  the former layer above `Admits`: `judge_must_iff_nof`, that
  `must(c, m)` asks what `nof(1, c)` asks (ADR-055), and
  `judge_nof_zero`, that `nof(0, c)` is the complement of `c`, which is
  how JSON Schema's `not` reads (ADR-049). The checker counts the
  branches it answers `true` (`countWith`), and every closure lemma,
  the expansion, the names, the paths, the meet and the generator carry
  the two forms; a trial generates nothing and its parent type is `any`.
- The eighth generated fragment, `test/spec/def-trial.tsv`: 65
  documents with trials inside values in the three modes, 195 rows.
  Both ports agree with the definition on 156 of them. Of the rest, a
  name that refers to itself through a trial alone, `%T = nof(0, %T)`,
  is an `error` where the ports decide the trial by exhausting the
  budget, and `must(1 & 2, "m")` refuses as `nof(1, 1 & 2)` does where
  the ports answer `error`, eighteen rows the ledger carries with the
  ports as the side that moves (#361); and a container a trial refuses
  is `invalid` in both ports, which try a container at generation, and
  `incomplete` in the definition, which has no refusal at generation
  yet, twenty-one rows the ledger carries with the definition as the
  side that moves, under decision 8 of the design note. The ledger's
  bound rises from 60 to 99.
- The oracle's printer writes `nof(n, c₁, …)` and `must(c, "m")`; the
  tutorial's step 16 reads the trials as rules of `Judge`, and step 15
  the three causes.

### The definition says what a value refuses

Definition and documentation; no engine changes and no row changes.

- `spec/Aontu/Admits.lean`: the admission relation is one relation with
  two answers, `Judge env root b v j`, the trial of the value `v` on the
  data `j` coming out `b`: `Admits` is the answer `true` and `Refuses`
  the answer `false`, and every form has a rule for each, refusal the
  complement of admission rule for rule. The two answers are one
  relation so that a rule can read a refusal where it needs one, which
  the trial schemas of P4 do, counting the branches that refuse a value
  as well as those that admit it. `judge_unique` proves no value both
  admits and refuses a datum, and `alias_self_judges_nothing` that a
  name declared as itself alone does neither. A name with no
  declaration and a path left unread refuse every value, the answer for
  a reading the definition was not given; no verdict reaches either,
  since `Vet` refuses an undeclared name as an `error` and `VetP` reads
  every path before it judges.
- The checker's answer is the judgement: `checkWith_judge`,
  `checkSuperWith_judge`, `checkR_judge` and `check_judge` prove that
  the `Bool` each computes is what the definition says, so `checkWith_iff`,
  `checkR_iff`, `check_iff` and `checkSuper_iff` now read `= b ↔ Judge …
  b …` for either answer, and the hook contract `HookOk` asks the hook
  for a judgement where it is asked. Every proof stays constructive, and
  the axiom gate holds the new theorems.
- The tutorial's step 2 introduces the two answers and `judge_unique`,
  and each rule it quotes carries its refusal; step 17 reads the
  checker's `false` as refusal.

### The definition reads a path by declaration

Definition, generated rows, and documentation; no engine changes.

- `spec/Aontu/Paths.lean`: a path, `$.a.b`, reads as the term at its
  position in the document, data and all. Each path a document writes
  becomes a name, declared as the term at the path in the root, the
  normal form of the schema met with the data (`Decls.ofPaths`,
  `Decls.withPaths`), and the document refers to the name in its place
  (`Val.pathsToAliases`), so the expansion, the residuals, the checker
  and the alias-cycle rule carry paths as they carry names. `Val.at`
  finds the term at a path through maps by key and lists by index and
  through nothing else, as both ports do; a path resolves in the
  schema's own tree before any data (`Decls.Resolves`), and a path to
  nothing is an `error`. `VetP` is the verdict of a document with paths
  and `vetP` computes it, by `vetP_iff`.
- `Admits` has no path rule any more, and no rule reads its `root`: the
  `Instance` examples of the tutorial's step 9 are `vetP` examples. The
  checker's predicates admit a path, which admits nothing until it is
  read.
- The seventh generated fragment, `test/spec/def-path.tsv`: 60
  documents with paths in the three modes, 180 rows, a path into a
  list, through an alias, against a default, a spread of a path, a
  recursive position and its cycles among them. Both ports agree with
  the definition on every row but nine: a position that reads only by
  itself, `a: $.a` and `a: {x: $.a.x}`, an `error` by the alias-cycle
  rule where the ports answer `unify_cycle`, class invalid, and a
  recursive position met with data in its own place,
  `a: {b: {c?: $.a.b}}` under `{"a": {"b": {"c": {}}}}`, which the
  definition expands as it does a copy and the ports call a cycle; the
  ledger carries them with the ports as the side that moves (#357), its
  bound raised from 51 to 60.
- The oracle's printer writes a path as the grammar spells it.
- The measure decision 2 of the design note asks of P3: the alias-cycle
  rule refuses no bundled model and no use case, and in the suite three
  documents, `%a = %a` and `%a = %b, %b = %a`, which both ports refuse
  already in other classes, and `%A = %A | 1`, a `subsume` row.

### The definition's checker reads the names

Definition, generated rows, and documentation; no engine changes.

- `check` is now `checkWith` with a hook for names, in
  `spec/Aontu/Check.lean`: where the checker meets a name it asks the
  hook, and `checkWith_iff` makes its answers the definition's on every
  value that reads no path, no pattern and no format (`CheckableA`),
  given a hook that is right where it is asked, `HookOk`: at a datum no
  heavier than the one in hand, and at one as heavy only where the name
  stands with no key and no element between. `check_iff` is the case of
  the hook that admits no name.
- `checkD` and `checkR` in `spec/Aontu/Alias.lean`: the hook under the
  declarations unfolds a name to its expanded body, against a lighter
  datum afresh and against one as heavy only while the name is not
  already being unfolded there, which a stack records; the alias-cycle
  rule is what bounds the stack, and `Decls.budget` counts the turns a
  datum needs. `checkR_iff` holds the checker to `Admits` wherever the
  names keep the rule.
- The generator takes the checker, `genWith`, and `gen_iff` is derived;
  the meet keeps a term the checker can read, `normaliseD_checkableA`,
  so `vet_iff` asks only that the bodies and the schema read no path,
  no pattern and no format, which `decide` settles from their text.
- The meet's second splitting rule, `a & (b₁ & b₂)`, is `meetRight`:
  `a` meets `b₁`, and where the two had nothing to say to each other,
  `a` meets `b₂` instead, so each atom is tried against each other once
  and the two splitting rules never take a pair up in another
  association, which they did until the budget ran out. Two references
  to one name meet in that name, `aliasMeet`, so a spread of a name
  into itself no longer doubles at each level of the data.
- The meet takes the meet of a literal with a term as a parameter,
  `lm`; under the declarations it is `litMeetD`, which decides the
  literal by the checker that reads the names wherever the alias-cycle
  rule holds, so a recursive map met with a scalar is `nil`, and
  `invalid`, as both ports answer, where the pair left as written was
  `incomplete`.
- The alias fragment, `test/spec/def-alias.tsv`, gains 34 documents
  with recursive names, a linked list, a tree, a spread of itself, a
  pair declared as each other, 210 rows in all; both ports agree with
  the definition on every row but `%U = %U` and `%T = %T | 1`, which
  the ledger carries (#354), its bound raised from 48 to 51.

### The definition reads a document under its declarations

Definition, generated rows, and documentation; no engine changes.

- `spec/Aontu/Alias.lean`: a document reads as its expansion, `expand`,
  each reference to a name that is not recursive replaced by the meet
  of its bodies, read the same way, and a reference to a recursive name
  left as written, a residual. `meetD` is the meet in which a residual
  expands by one level against concrete structure, a scalar, a kind, a
  bound, a literal, a map or a list, and never against `any`, a
  reference or a connective, so a recursion unfolds as far as the data
  goes; `admits_meetD` holds it to what both sides admit under
  `Decls.envE`, the environment of expanded bodies. `normaliseD` and
  `OutputD` follow, with `outputD_admits` and `outputD_iff`.
- `Vet` and `vet` in `spec/Aontu/Verdict.lean` take the declarations: a
  document that refers to a name it does not declare, or whose names
  break the alias-cycle rule, is an `error` before anything else is
  asked, and the schema reads as its expansion. The three theorems on
  the verdicts hold of the schema as read.
- The sixth generated fragment, `test/spec/def-alias.tsv`: 36 documents
  with declarations in the three modes, 108 rows. Both ports agree with
  the definition on every row but `%U = %U`, rows `a105` to `a107`,
  where the definition answers `error`, as ruled, and both ports
  `invalid` by `unify_cycle`; the ledger carries them, its bound raised
  from 45 to 48, and #354 asks the ports to move.
- No name in the fragment is recursive: a recursive name met with data
  waits on a checker that reads a residual.

### The definition reads the graph of names

Definition and documentation; no engine changes, no new rows.

- `spec/Aontu/Names.lean`: `Decls`, a document's alias declarations in
  the order written, and `Decls.env`, the environment they make, a name
  declared twice the meet of its bodies; `Val.refs`, the names a value
  refers to, and `Val.unguardedRefs`, those it reaches through `&`,
  `|`, `*` and `len` alone, with no key and no element between.
- `Recursive`, a name that refers to itself through any number of
  declarations, and `Guarded`, the alias-cycle rule: no name refers to
  itself with nothing between, so that every recursion consumes data.
  `%N = {n: integer, next?: %N}` keeps the rule; `%U = %U`, `%T = %T &
  integer` and `%T = %T | 1` break it, the last of which the engines
  run.
- `close` computes the closure by rounds and stops when a round adds
  nothing; `recursiveB_iff` and `guardedB_iff` admit it, by the
  pigeonhole `length_le_of_nodup`, constructively.
- `alias_self_admits_nothing`: a name declared as itself admits
  nothing, since a derivation would have to begin with another.
- `vet` does not yet read declarations: the names reach the meet and
  the verdicts in a later change. The tutorial's step 8 gains the graph
  of names, and the tour its examples.

### The definition states the verdicts of vet

Definition, generated rows, and documentation; no engine changes.

- `Vet m env S j v` in `spec/Aontu/Verdict.lean`: `error` where the
  schema's normal form holds a `nil` anywhere but in a spread or a
  preference clash, two preferred arms of one rank that single out
  different values; `invalid` where the meet of the schema with the
  data as a term is dead; `valid` where that meet singles out a value,
  and without the fill where the data as written is an instance too,
  or where `--partial` lets the unresolved pass; `incomplete`
  otherwise. The mode is two switches, the fill and `--partial`. `vet`
  computes the verdict beside `vet_iff`.
- Three theorems hold the words to the relations: without the fill,
  `valid` is `Instance`; with it, the filled value is an instance of
  the schema; `invalid` is never an instance.
- The fifth generated fragment, `test/spec/def-verdict.tsv`: the cases
  of `vetCases` in the default mode, without the fill and under
  `--partial`, each with the one class `vet` gives. Both ports agree
  with the definition on every row but the three of the sealed list
  met with a spread (#346), rows `e168` to `e170`, which the ledger
  carries: the definition answers `invalid` in every mode and both
  ports `valid`. The ledger's bound rises from 42 to 45 for them.
- The tutorial gains step 14, the verdicts, and step 15 records the
  two corners the rows keep away from: a `nil` written, which the
  engines answer `invalid`, and a contradiction under an optional key,
  which they answer `error`.

### The definition states what evaluation singles out

Definition, generated rows, and documentation; no engine changes.

- `Gen env root v j` in `spec/Aontu/Output.lean`, a relation by
  recursion on the term: a literal generates its value; a map its
  declared keys that generate a value the spread admits, an optional
  key left out where its value does not and a required one leaving no
  output; a list each position; a disjunction what the arms the rank
  rule picks all generate, those of the lowest positive rank among the
  live arms or every live arm; a preference what its value generates; a
  meet left as written what one side generates and the other admits.
  `Output` reads `Gen` off the normal form. `output_admits` is ADR-007,
  what evaluation singles out is an instance, and `output_unique` that
  it is one value. `gen` computes it beside `gen_iff`.
- The meet opens an arm of rank `0` that is itself a disjunction into
  its arms, as `(*1 | 2) | 3` singles out `1` in both engines, and
  meets every declared value and position with the spread, as both
  engines apply a spread to the members it covers.
- The fourth generated fragment, `test/spec/def-gen.tsv`: `gens` rows
  for the values of `genVals`, each with the JSON `output` gives. Both
  ports agree with the definition on every row.
- Found on the way: #348, `[*1] | [1]` singles out `[1]` in Go and
  `disjunct_no_gen` in TypeScript, where the definition sides with Go;
  #349, `*(` before a literal container is `pref_implicit_bag` alone
  and a preference dropped without a word inside a disjunction, in
  both ports, so the oracle writes a preferred container arm as `*{…}`
  or `*[…]`.
- The tutorial gains step 13, what evaluation singles out, with the
  fill of a default run through `vet` with and without `--no-fill`.

### The definition computes the meet

Definition and documentation; no engine changes.

- `meet a b` in `spec/Aontu/Meet.lean` computes `a & b` as the engines
  do, one step at a time: `nil` is the zero and `any` the unit, a meet
  with a disjunction meets every arm and drops the arms that are dead,
  a preference alone is `x | super(x)`, two maps merge key by key, two
  lists position by position, a literal meets what admits it, and two
  atoms that share no value, by domain or by an empty interval, meet in
  `nil`. `admits_meet` admits the function into the definition: the
  term it computes admits a value exactly when both sides do, whatever
  the budget of steps.
- The definition's proofs are constructive again: `Data.same_iff`, and
  with it `check_iff`, had come to rest on `Classical.choice` through
  `simp` closing `¬ 0 = n + 1`, which `spec/README.md` said no theorem
  did. `spec/Aontu/Axioms.lean` now fails the build if a named theorem
  rests on an axiom beyond `propext` and `Quot.sound`.
- Found on the way, in both engines (#346): `close([1, 2]) & [&:
  integer]` admits `[1, 2, 3]`, which `close([1, 2])` refuses, so the
  meet admits what one of its sides does not. The definition's
  `meetList` keeps the seal's length and takes the spread into each
  position.
- The tutorial's step 10 gains the computed meet, and step 13 the
  sealed list met with a spread.

### The definition holds `|` and `*`, and the reader carries their positional reading

Definition, generated rows, and documentation; no engine changes.

- `a | b` is `or`, a list of arms each with its rank, `0` for an arm
  written plainly and `1` or `2` for `*a` or `**a`; it admits what any
  arm admits, and the rank, which picks the output, is no part of
  admission. `*x` alone is `pref`, which admits what `x` admits and
  what `super(x)`, the parent type of `x`, admits: `*1` admits `2` and
  refuses `1.5`, and `*8080 & min(1024)` admits `2048` and refuses
  `80`.
- `super` is a function on terms in `spec/Aontu/Syntax.lean`: a
  scalar's kind, a kind's parent, a container of its members' parents,
  a constraint's domain, and for a meet that holds a kind, that kind,
  as both engines answer `super(integer & min(3))` as `integer`.
- A list has a seal, as a map has, and a sealed list without a spread
  has its positions' length: `close([integer])` refuses `[1, 2]`, and
  `close([&: integer])` admits any length.
- The language reads `|` and `*` by position, and the reader, not a
  rule, carries the reading into the terms: an arm, or the value of a
  `*` alone, reads every list literal beneath it as sealed, and `*x` as
  an arm is the arm `x` of rank one.
- `checkSuper` decides admission by the parent type beside
  `checkSuper_iff`, and `check` covers the disjunctions and
  preferences, so `check_iff` holds for every checkable value.
- A third generated fragment, `lake exe oracle choice`, writes
  `test/spec/def-choice.tsv`: 52 terms against 22 instances, 1,144
  rows, with no map in an arm and no preference under a required key,
  where the engines answer the evaluator's question, `Output`'s, which
  a later phase states. Both engines answer every row as the definition
  does. The oracle prints an arm in parentheses behind its stars and a
  sealed list as `close([…])`.
- `docs/tutorial-definition.md` gains step 12, disjunction and
  preference, with the reading, the parent type, and the question the
  engines ask that admission alone does not; the later steps move up
  one.

### The definition holds `re` and `format` as the predicates of an opaque host

Definition and documentation; no engine changes, and no row moves.

- `re(p)` admits the strings the pattern matches and `format(g)` the
  strings the format reads, by two predicates of a `Host` structure
  the definition declares as the opaque constant `host` and never
  defines: a theorem about either holds whatever matching is, each
  admits strings alone, and `""` exactly where its predicate holds.
  Which strings a pattern or a format admits stays the engines', held
  to the reference by the shared suite.
- `Val.RefFree` is `Val.Checkable`: the values `check` decides, which
  read no alias, no path, no pattern and no format. `check` answers
  `false` on `re` and `format`, which `check_iff` does not cover, so the
  oracle enumerates neither.
- `docs/tutorial-definition.md` step 4 ends with the patterns and
  formats, and step 14 names the checkable values.

### The definition holds the remaining bounds: `above`, `below`, `neq`, `len`, `unique`, and bounds on strings

Definition, generated rows, and documentation; no engine changes.

- A bound's end is a `Bound`, a number or a string, and each of
  `min`, `max`, `above`, and `below` has one rule for each: a number
  at the end bounds numbers by exact value, a string bounds strings
  in code-point order, and the domain is the end's, so `max("b")`
  admits `""` and no number. `below` is the constructor `beneath`,
  since Lean keeps `below` for every inductive type's own use.
  `above_le_min` and `beneath_le_max` put each strict bound under its
  closed one, for both kinds of end.
- `neq` excludes its ends by identity, leaf and value, so `neq(1)`
  admits the float `1.0`; a list of numbers admits no string, and a
  list of both admits nothing. `len(c)` admits a string, list, or map
  whose size, an integer, `c` admits, so `len(0)` admits `""`.
  `unique()` and `unique("k")` hold a container's members, or their
  values at `k`, pairwise apart as values; a member without the key
  fails.
- `check` computes every new atom, and `Data.same` decides `Data.Same`
  beside `Data.same_iff`, which `unique` needs. `check_iff` covers them
  all, so the oracle's verdicts stay the definition's.
- A second generated fragment, `lake exe oracle bounds`, writes
  `test/spec/def-bounds.tsv`: the new atoms each alone, under a key,
  and eight of them met pairwise, 115 terms against 30 instances, 3,450
  rows. Both engines answer every row as the definition does, so the
  ledger gains nothing. The oracle now prints floats, as their shortest
  decimal with a point. `make spec` regenerates and diffs both files.
- `docs/tutorial-definition.md` step 4 takes the bounds in six parts,
  numbers, strict bounds, strings, exclusions, sizes, and distinct
  members, each with its proofs and a transcript.

### The definition's tutorial shows the language working

Documentation; no engine changes.

- `docs/tutorial-definition.md` shows each rule working. Each step
  meets its terms with values they admit, and `aontu -c` prints the
  values back, each number in its leaf: `{"big":0d9007199254740993,…}`.
  Of the page's 33 commands, 30 had printed only findings, since `vet`
  says nothing of a key it admits.
- Six refusals remain, each the point of its step, through `aontu vet`:
  - `string` refuses `""`;
  - `0d3` refuses `3`;
  - `max(0d0.1)` refuses the float `0.1`;
  - a seal refuses a key it doesn't declare;
  - the engines refuse a contradiction the definition admits;
  - a list in a disjunction refuses another length.
- The JSON reading shows through `aontu -c` and `--exact-numbers`, with
  no finding.

### The definition's number types are named as aontu names them

Definition; no engine changes, and no row moves.

- Each of the four leaves has its own Lean type, named after its kind:
  `Integer`, `Float` (was `Float64`), `BigInteger`, and `BigDecimal`
  (was `Decimal`), and `Number`'s constructors are `integer`, `float`,
  `biginteger`, and `bigdecimal`. An integer and a big integer were
  each a bare Lean `Int`.
- An `Integer` carries the proof that the `integer` leaf holds it, as
  `Float` and `BigDecimal` carry their invariants, so no Lean term holds
  an integer the language has not. `Data.WellFormed` keeps only its map
  clause, no key twice, and the checker stops testing the range.
- The definition writes Lean's `Int` and `Nat` as `ℤ` and `ℕ`, so that
  neither reads as an aontu type.

### The definition's rows and tutorial run plain `vet`, with data written in aontu

Generated rows and documentation; no engine changes, and no verdict moves.

- The 14,400 rows of `test/spec/def-fragment.tsv` drop the vet options
  `noFill` and `exactNumbers` and run plain `aontu vet`. Their data is
  written in aontu, whose literals name their leaf: the oracle's big
  decimals are `0d1.5` and `0d3.5`, and its big integer
  `0d9007199254740993`. No term of the fragment holds a literal or a
  default, so the schema supplies no member. Both engines answer every
  row alike, and as the definition does on all but the ledger's 42.
- `docs/tutorial-definition.md` runs every transcript as plain
  `aontu vet` on two aontu files, the data writing each number in its
  leaf. A plain `9007199254740993`, which no double holds, is refused
  as a lossy literal, and `0d9007199254740993` is the big integer. One
  JSON data file shows what `--exact-numbers` changes: it reads each
  number of the data by its value.

### The definition's numbers are the language's four leaves, and its data is aontu's

Definition and documentation; no engine changes, and no row moves.

- A number in the definition is in one of the language's four leaves,
  held as what it is: an `integer` and a `biginteger` each a Lean
  `Int`, a `float` an IEEE-754 binary64 double by its sign, exponent,
  and fraction fields, and a `bigdecimal` a coefficient and a scale
  with no trailing zero. The leaves are disjoint: `1`, `1.0`, `0d1`,
  and `0d1.0` are four values. Lean's own `Float` is opaque to its
  kernel, so no proof could compare two of them.
- The data is aontu's own: numbers, strings, booleans, null, maps, and
  lists. The definition no longer has a JSON type.
- The kinds `float`, `biginteger`, and `bigdecimal`, and number literals
  of every leaf, join the terms. `min` and `max` compare exact values
  across leaves, and `multiple` reads the value a number shows, which
  for a float is its shortest decimal: `max(0d0.1)` refuses the float
  `0.1`, and `multiple(0.1)` admits the float `0.3`, as both engines
  do. The definition computes that decimal exactly, and it matches the
  shortest rendering of JavaScript and of Go on 6,381 doubles.
- The scalars come first throughout, the oracle's instances are what
  the exact reader makes of its text, and the 14,400 rows regenerate
  byte-identical.
- `docs/tutorial-definition.md` follows: step 2 takes the numbers in
  their four leaves, with transcripts both with and without
  `--exact-numbers` where the leaf matters, then strings and booleans,
  and step 6 takes maps and lists.

### The formal definition holds semantics only, and its tutorial starts from the scalars

Definition, documentation, and generated rows; no engine changes.

- The definition says what values mean and nothing about text. A
  number no longer carries whether its text had a point, which no rule
  read and only the printer needed: a number is its value in lowest
  terms, so two numbers are equal exactly when their values are. How a
  text becomes a value is outside the definition: the grammar and each
  port's reader. The vet modes stay parameters of the definition, as
  the design note rules, and the data it holds so far is the exact
  mode's.
- The printer is no part of the definition. It moved from
  `spec/Aontu/Print.lean` to `spec/Oracle/Print.lean`, a library of
  the oracle's that no module of the definition imports.
- The oracle's instance `1.0`, the number `1` written with a point,
  gives way to `3.5`: the 1,200 rows that tried it, one in four from
  `c9601`, now try a second fraction. Both engines answer every one as
  the definition does, and the ledger holds the same rows.
- `docs/tutorial-definition.md` starts from the scalar data: the JSON
  values, then booleans, numbers and the integer leaf, strings,
  literals, bounds, and the two ends, and only then arrays, objects,
  and the rest. Every transcript shows each command's whole output,
  every finding with its code, message, and sites, where the page had
  elided the messages. A new scenario has a path reference compare
  two objects as values, whatever the order of their members.
- `spec/Aontu/Tour.lean` follows the page's order, and drops the
  examples that differed only in text, such as `1.0` against `1`.

### The TypeScript suite runs its rows in three files, a file per core

Test infrastructure; no engine changes.

- The shared rows ran in one test file, which outlasted every other:
  on macOS, whose runner has three cores, the Node 24 job reached its
  twelve-minute limit and GitHub cancelled it. `ts/test/spec.test.ts`
  now runs every third row, and `spec-share-2.test.ts` and
  `spec-share-3.test.ts` run the others; a test fails if a share has
  no file. Locally the one file took 417 s before the 4,800 new rows,
  and each share takes about 170 s with them.
- `npm test` is `ts/scripts/test.cjs`, which runs a test file per core.
  The runner's own default leaves a core idle, which on three cores
  ran two files at a time. Locally the suite took 567 s at the default
  and takes 419 s.
- The coverage driver runs a test file per core too, where it ran one
  at a time: a pass in CI took 25 of the job's 30 minutes, which left
  no time for the retry the driver exists to make. It keeps the rows in
  one file, by `AONTU_SPEC_SHARES=1`: split, rows written together to
  cover one function's arms run in separate processes, and the runner's
  merge of their coverage reported an arm as never taken, which the
  gate can't clear.

### The formal definition is one definition, and its JSON is defined in full

Definition and documentation; no engine changes.

- The definition under `spec/` is one: every module reads one model of
  JSON (`spec/Aontu/Data.lean`), one syntax of values (`Syntax.lean`)
  and one admission relation (`Admits.lean`), in the layout the design
  note lays out, and no module declares a copy of its own. The
  prototype's `Core.lean`, `WhatNotHow.lean` and `Structures.lean` each
  declared their own values, admission, and partial JSON, with integer
  ranges, literals, and aliases that disagreed; they are folded in and
  removed, and the order, the trial layer, the checker, and the
  printer each have a module of their own.
- JSON Schema is not a concept of the language, and the definition no
  longer mentions it: the prototype's JSON Schema validator and the
  import's two modes as contracts are gone. What the language owes JSON
  Schema is the power to represent it, so a value the importer writes,
  such as `number & multiple(1)`, is a form the definition defines on
  its own terms, and a law states that it admits exactly the whole
  numbers.
- A number is an exact decimal with a flag for a decimal point in its
  text, the one part of its spelling the language reads: by default
  `1.0` is a float, and under `--exact-numbers` the integer `1`. A
  well-formed document has every number in lowest terms and names each
  member of an object once; both engines read a repeated name by
  unifying the repeats, so `{"a": 1, "a": 2}` is refused.
- Every rule was probed against both CLIs, and three of the
  prototype's are corrected. `integer` is the integer leaf the number
  model states, a double of magnitude below `2^63`, so it admits
  `2^53 + 2` and `10^18` and refuses `2^63`, where the sketch's
  `|n| ≤ 2^53` refused the first two. A literal is a scalar, and a
  number literal an integer of that leaf. An undeclared alias admits
  nothing, as both engines refuse it.
- Numbers are read by value, as `--exact-numbers` reads them: `integer`
  admits `1.0`, `min(3)` admits `3.5`, `multiple(0.5)` admits `1.5`
  and refuses `1.25`, and a path reference compares by value.
- Left for later, because the language reads them otherwise than the
  prototype's rules said: `|` and `*`, which the language reads by
  where they stand (`*1` alone admits `2`, and an arm `[integer]` of a
  disjunction refuses `[1, 2]`), and with them evaluation output. A
  `len(min(n))` form, a second spelling of `null`, the merge rule
  before the current one and a meaning for `%U = %U`, which is ruled
  ill-formed, are gone.
- An instance is a document: `Instance`, and so the order, holds only
  of well-formed JSON, so a Lean term that names a member twice is never
  a witness. Without it, `close({x: integer})` was not below
  `close({x: integer}) & {&: integer}`, though it is on every document.
  `Json.wf` decides that a document is data, beside `Json.wf_iff`.
- `nof(n, …)` passes where `n` admits the count of its trials that
  pass, as the reference states, and the trial layer needs no
  classical logic: no named theorem rests on `Classical.choice`.
- `check` decides every value that reads no reference, and
  `verdict_exact` proves each generated row's verdict the
  definition's. The 9,600 rows keep every name and verdict; their text
  now quotes every key, as the published grammar does, and writes
  `number & multiple(1)` as a meet. The ledger's text column follows.
- 4,800 more rows, numbered after the first so that none is renamed,
  try every value against a fraction, a whole number written with a
  point, a whole number no double holds, and an array, each also under
  a key: 14,400 in all. Both engines answer every new row as the
  definition does, and the whole number outside the integer leaf is the
  first instance to tell `integer` from `number & multiple(1)`.
- `docs/tutorial-definition.md` walks the new modules in order: the
  data and the integer leaf, the values, every admission rule with a
  document it admits and one it refuses (literals, `max`, `multiple`,
  spreads, list spreads, an undeclared alias and a path compared by
  value are new), the order, the merge, the cases where the engines
  differ, `nof` and `when`, the checker and the oracle, the `subsume`
  contract, and why `|` and `*` wait.

### A tutorial reads the formal definition

Documentation, both ports' transcripts.

- `docs/tutorial-definition.md`, the fifth tutorial, reads the Lean
  definition under `spec/` one rule at a time, in the order the entry
  above lists. Each rule comes with a document it admits and one it
  refuses, as a Lean example the build proves (the new
  `spec/Aontu/Tour.lean` holds them) and as a transcript the
  documentation test runs. Two steps show the cases where both engines
  answer otherwise than the definition, as `spec/ledger.tsv` lists
  them.
- A new snippet directive, `<!-- test: quote <path> -->`: the next
  fence must be a run of lines of that repository file, unchanged, so a
  quoted rule cannot drift from the definition it quotes.
- `spec/README.md` said no axiom beyond `propext`; the named theorems
  rest on `propext` and `Quot.sound` (`check_iff` among them), and none
  on `Classical.choice`.

### The language is defined in Lean, and the ports implement it (ADR-069)

Both ports.

- A new shared mode, `verdict`: five columns, `vet(schema, data)` must
  produce the verdict the expectation names, or one of the names it
  may be, and nothing else in the report is compared. The rows of
  `test/spec/def-fragment.tsv` are generated from the formal definition
  under `spec/` by `make spec`, never written by hand, and both spec
  runners read `spec/ledger.tsv`, the 42 cases the engines do not yet
  answer as the definition does, each with its cause and which side
  moves: a listed case that comes to agree fails the run. The design is
  `sketch/DEFINITION.0.md`.
- `spec/`: a Lake project on Lean 4.15.0, core only, holding the
  definition's first fragment, with every proof checked by `lake
  build`. CI runs `make spec` in `build.yml`'s `spec` job, which
  fetches that Lean release by hash.

### The MCP server imports JSON Schema

TypeScript, whose build alone serves MCP.

- A `jsonschema_import` tool answers what `aontu jsonschema import
  --format json` answers: the aontu `text`, the `lossy` list, the `vet`
  flags that check data against the result, and the source `map`. Its
  options are the verb's: `uri`, `documents` (the schemas a reference
  may reach, by URI), `dialect`, `formatAssert`, `formats`, `defaults`
  and `noMetaCheck`, and a `formats` entry naming one of the nineteen
  defined formats is refused as the verb refuses it.
- The `vet` tool takes `noFill` and `exactNumbers`, the verb's
  `--no-fill` and `--exact-numbers`, so data is checked against an
  imported schema as JSON Schema checks it.

### A parse refusal beneath an optional key is raised

Both ports.

- An optional key still drops a value that does not resolve, and no
  longer drops one the parser refused (#312). `x?: *b: 1` evaluated to
  `{}` while `vet` called the same document invalid; evaluation now
  refuses it with `pref_implicit_bag`, as `vet` does. The same holds
  for every parse-class refusal at any depth beneath the key, so
  `x?: {y: 1, z: *b: 1}`, which evaluated to `{"x":{"y":1}}`, is
  refused at `$.x.z`. Where several sit beneath one key, the one with
  the least path is raised, in whatever order they were written.

### the round trip through JSON Schema (G12 phase 18)

Both ports.

- **Canon writes a conjunction's terms in one order whatever order they
  were met in**: by the rank the engine already sorts terms by, and
  terms of one rank in code-point order. `number & match(…)` and
  `match(…) & number`, one value, had two canons and two hashes, and
  `subsume` could not tell them apart from two different values; they
  now have one of each.
  The hash form orders them alike. A document whose conjunctions held
  terms of one rank out of that order hashes differently: the bundled
  `aontu:profile` model's three pinned hashes move.
- `aontu subsume` and `aontu breaking` read `nil` as the value that
  admits nothing: every value subsumes it, and it subsumes only another
  `nil`. A forbidden key (`a?: nil`) or a closed spread (`&: nil`) on
  the general side was `undecided`, and is now `compat_narrowed` where
  the specific side allows what it forbids; a key the specific side
  forbids was refused, and is now admitted.
- Two identical values subsume each other wherever no other rule
  decides them, as with two `rest(nil)` atoms or two disjunctions of
  `contains` atoms, which were `undecided`. A value holding a recursion
  is still compared through the definitions it names.
- TypeScript's `aontu jsonschema` export read every object in the
  schema it wrote as a schema, so a map with keys `$ref` and
  `$dynamicRef` was taken for a reference and crashed the export. Both
  ports now walk only the keywords that hold a schema.
- The export writes `re()`'s `\d`, `\w`, `\D` and `\W` as written, since
  ECMA-262 reads each as aontu does, where it wrote out their sets, so
  a pattern imports back as it was.
- `aontu jsonschema import` writes the names and patterns a guarded
  spread excludes, and the pattern spreads, in code-point order, so an
  import no longer depends on the order a schema lists its members in.
  A member whose schema is written as `additionalProperties`'s is held
  to it all the same and no longer excluded from it, and a schema whose
  keywords narrow no kind, as `{"items": true}`, imports as `any`.
- The export writes a bag closed at every level whose members are
  values, as the import of a `const` is, as `const`, and a disjunction
  of them as `enum`. A key test other than a bare `re()`, or a lone
  name the map does not declare, is `propertyNames`, and a plain
  spread beside no pattern is `additionalProperties`, as the import
  reads each.
- TypeScript's export dropped a property named `__proto__`, and wrote
  a `const` or an unknown keyword holding one without it, since
  assignment reads that key as the prototype; Go kept it. It is set as
  data.
- The import keeps a `$dynamicRef`'s text in a `meta` record only on a
  use the export can write back, a definition the reference names by an
  anchor. A use copied in place, or one naming a JSON Pointer, was
  carried on a record the export could only drop, and reported lost.
- The export writes the atoms a disjunction was met with once, beside
  the fold of its members, where every member holds them but those they
  settled on, which they admit. The import of `not`, `anyOf`, `oneOf`,
  `if` or `dependentSchemas` beside `type` keywords is such a
  disjunction, and the export wrote an `anyOf` with the atoms repeated
  in each member, which imported back as `nof(min(1), …)`.
- The names `unevaluatedProperties` lets through are written in
  code-point order, as `additionalProperties`'s are, and `nof`'s canon
  sorts its branches as it renders them, so a branch that settles late,
  or a count still waiting on its branches, renders in one order.
- The import reads a `oneOf` of one branch as `anyOf` reads it, the
  `not` of a schema that admits everything as `nil`, and a `const`
  beside a `type` of its own kind as the literal alone, where each was a
  count or a meet that the export wrote back as another keyword. The
  export writes a `nil` written at the root as `not: {}` under the
  dialect's `$schema`, where it refused it. A `oneOf` of one branch
  applies in place, so its annotations are kept: the suite's annotation
  tests pass 58 of 84, and their ledger shrinks from 28 rows to 26.
- Go's engine shared one `empty()`, `open()`, `close()`, `acyclic()`,
  `inverse()` or `rel()` value among every use of an alias that held
  it, where TypeScript copies it to each, so the export wrote such a
  definition as a `$ref` to itself, an `ident()` record on one was
  lost, and an error under the alias named its last use, not its first.
- `aontu jsonschema import` names a `definitions` member as it names a
  `$defs` member, `%d_` and its key, unless `$defs` holds the same key,
  where it used the member's pointer, so a draft-07 definition keeps its
  name through the export's `$defs`. An `anyOf` of distinct literals
  beside branches of other kinds is a disjunction, where it was a
  count, and a disjunction of kinds is written in the order `type`
  writes kinds, a branch that is itself one flattened in. No `type` is
  written beside an `enum` of its own kind, nor a `propertyNames` that
  every string passes.
- The export writes a disjunction of values as `enum` only where no
  member carries a `meta()` or `deprecate()` record, and an `anyOf`
  where one does, so a member's annotations are kept. A use of an alias
  the meet narrowed is its `$ref` beside the keywords that differ and
  the keywords they read, as `properties` beside
  `additionalProperties`, with its `type` where a keyword of one kind
  differs, so the copy means what it did. A value still waiting that
  reaches nothing outside itself is settled on its own and written as
  what it settles to, a meet still waiting is an `allOf` of its terms,
  and a count still waiting in a template is written from its
  branches, where each was a loss.
- A written `nil` under an optional key refuses a value supplied, and
  only that: a kind, another `nil`, or a disjunction with no preferred
  member supplies none, so `{k?: nil} & {k?: "x" | "y"}` forbids `k`
  where it was refused with `literal_nil`. A preferred member is still
  refused.
- Riders are kept where they were lost: on a meet flattened into a
  wider one, on an argument a TypeScript function drives, and on a
  count's branch settled over several passes. A disjunction met with an
  annotated peer carries the peer's records once, on the whole, so an
  annotated disjunction met with itself is itself, and a key only the
  peer declares keeps its records in canon and hash form.
- A copy of a count still waiting settles where it is used: TypeScript's
  copy stopped waiting, and Go's shared its arguments with the
  declaration it was copied from. Go keeps one store of reference
  snapshots for the run, as TypeScript does, so an alias in a trial
  renders as TypeScript renders it.
- TypeScript's export settles every value it reads apart on one engine,
  where it built one for each, and building one builds a parser: the
  import of SchemaStore's 115 KB `stylelintrc` schema exports in 6
  seconds, where it took nearly two minutes.
- `aontu jsonschema import` writes a schema object whose assertions
  come to a written `nil`, as `{"not": {}, "title": "never"}` does, as
  `nil` without its annotations, which JSON Schema never collects from
  a schema that admits nothing. It wrote a `meta()` over the `nil`,
  which does not stand.
- `aontu jsonschema --at '$'` exports a written `nil` as `not: {}`, as
  it does without `--at`, where it refused it.
- The round trip runs in both harnesses: a schema of the official
  suite, in any dialect, imports, exports and imports back as the value
  it first imported, canon for canon with the root's annotations, and
  subsuming both ways, for 1,648 of the 1,709 groups; each of the other
  61 is a row of the ledger `test/vectors/jsonschema/roundtrip.tsv`,
  naming the construct that does not come back and why. Thirty
  draft-07 schemas from SchemaStore, pinned under
  `test/vectors/jsonschema/schemastore/`, run the same round trip: 24
  come back, and the other 6 are rows of that directory's own ledger.

### subsume compares recursive schemas (ADR-067)

Both ports, the recursion design's P3.

- `aontu subsume` and `aontu breaking` read a recursive position as the
  definition it names, unfolded against the document it was written
  in, and assume a pair of maps or lists already under comparison
  subsumes, so the walk ends where a pair comes round again. Two
  recursive schemas of one shape now subsume each other whatever their
  definitions are called, where any pair but two identical ones was
  `undecided`, and a recursion and its unrolling subsume each other in
  both directions, with the defaults inside them compared under the
  `defaults` profile.
- Each pair of definitions is compared once, so a definition that
  disagrees is refused once, where the walk first meets it, and a
  cluster of definitions that refer to one another compares in time
  that grows with the pairs rather than the paths through them.
- Under the `gen` profile an unfolded definition carries the marks of
  the place it stands in, so a hidden definition compared with its own
  hidden unrolling agrees.

### vet answers JSON Schema's output units (ADR-066)

Both ports, G12 phase 17.

- Every `vet` finding carries `pointer`, its path as an RFC 6901 JSON
  Pointer, which tells the key `a.b` from the key `b` inside `a` where
  `path` reads `$.a.b` for both. The SARIF report carries it in each
  result's properties.
- `aontu jsonschema import --source-map <file>` writes a map of where
  each keyword landed in the imported document, tied to the document by
  its SHA-256; `--format json` carries it as `map`, and the library's
  `sourceMap` option (`SourceMap` in Go) adds it to the report.
- `aontu vet --output flag|basic` answers in JSON Schema's own output
  format for one data file: `flag` is the verdict alone, and `basic`,
  given the map with `--source-map <file>`, locates each error at the
  JSON Schema keyword, through each `$ref` it crossed, and at its
  absolute URI. A map that is not one, or no longer matches the
  schema's text, is refused with exit 2. `vetOutput` and
  `readSourceMap` (`VetOutput` and `ReadSourceMap` in Go) are the
  library form.
- A refusal by a constraint met from several atoms is sited at the atom
  that refused: `integer & min(1) & max(65535)` refuses `70000` at
  `max`, where it named `min`.
- `meta()` and `deprecate()` keep their value's own site, so a refusal
  inside an annotated or deprecated schema is sited at the atom that
  refused, and the deprecation warning, the language servers'
  Deprecated tag and their hover sit on the value rather than on the
  word `meta` or `deprecate`.
- Go refused only the first element past a closed list's end; it
  refuses each, as TypeScript does.
- The suite's `output-tests/` run in both harnesses: four of their
  eight tests pass, and four wait on a disjunction of the kinds being
  located inside a branch and on annotations, under a ledger of four.

### A schema is checked against its meta-schema (ADR-065)

Both ports, G12 phase 16.

- A schema that imports is checked against its meta-schema, the one its
  `$schema` names or its dialect's, so `{"required": ["a", "a"]}`, a
  draft-04 `"required": []` or a title longer than a custom
  meta-schema allows is refused with `jsonschema_schema`, once at each
  place, at the schema object where it was written. Nothing inside an
  embedded resource of another dialect is refused, and a meta-schema
  aontu cannot read as a model is a loss at `$schema`.
- `aontu jsonschema import --no-meta-check`, and the `noMetaCheck`
  option (`NoMetaCheck` in Go), skips the check for a schema already
  known to be valid.
- The suite's counts are unchanged: its meta-schemas refuse none of its
  schemas.

### A list's spread meets each element once

Both ports, found while checking a schema against the 2020-12
meta-schema (G12 phase 16). Closes use-cases/BUGS.md §57.

- A recursive spread conjoined with a map, `kids?: [&: %T & {}]`, never
  finished at depth two in either port. It answers at once, and
  `& {tag: 1}` reaches every recursive node.
- A recursive alias meeting several `boolean|{...}` alternatives beside
  a count, as the meta-schema writes `allOf`, `anyOf` and `oneOf`, took
  time exponential in its depth, and from three alternatives at depth
  two TypeScript refused it `empty` once its revisit budget fired.
  `allOf` nested twenty deep now checks against the meta-schema in a
  fifth of a second in Go and under a second in TypeScript.
- Two lists whose spreads print alike keep one spread, as two maps
  already did; an element a list takes from its peer is marked once it
  meets the spread, and keeps the mark when it meets an element that
  carried it; and in TypeScript an element both lists hold no longer
  meets the spread again, as in Go.
- A value only one side of a map declares, held until data gives it,
  meets another such value as one value, where it nested inside it and
  cost twice as much at each later meet.

### The published meta-schemas ship with the importer (ADR-064)

Both ports, G12 phase 16.

- The meta-schemas of draft-04, draft-06, draft-07, 2019-09 and
  2020-12, with the 2019-09 and 2020-12 vocabulary meta-schemas, are in
  every import's document set at their own URIs, so a `$ref` to
  `https://json-schema.org/draft/2020-12/schema` or into
  `http://json-schema.org/draft-07/schema#` resolves without `--doc`.
  A document the caller gives at one of those URIs is read instead.
  They are vendored, as json-schema.org serves them, in
  `test/vectors/json-schema-spec/` under their BSD 3-Clause licence,
  and `make metaschemas` stages them into both ports.
- Another document is read only where a reference reaches it: both
  ports crashed on a pointer into a document that referred to itself
  elsewhere, as the draft-07 meta-schema does, while checking its
  unreached subschemas.
- The suite's `ref.json` "remote ref, containing refs itself" passes in
  every directory, as does the valid case of "validate definition
  against metaschema"; its invalid case joins the ledger, since a root
  that is only a `$ref` to the meta-schema is not a map and its
  recursion is cut. The ledgers hold 13, 21, 14, 4 and 4 rows.

### JSON Schema vocabularies (ADR-063)

Both ports, G12 phase 16.

- A custom meta-schema whose `$vocabulary` lists vocabularies narrows
  the schemas that name it: they read the keywords of the listed
  vocabularies and of the core vocabulary, and each other keyword of
  their dialect is carried as an annotation under `x`. A vocabulary
  listed with any value but `false` that aontu does not read refuses
  the import with the new `jsonschema_vocabulary`. The table of the
  2019-09 and 2020-12 vocabularies is
  `grammar/jsonschema/vocabularies.tsv`, staged into both ports by
  `make vocabularies`.
- 2019-09's format vocabulary, listed as required, asserts formats, as
  2020-12's format-assertion vocabulary does.
- `$vocabulary` in a schema is an annotation under `x`, where it was
  reported as a loss.
- Under the format-assertion vocabulary an unknown format refuses the
  import whatever else the schema says: `{"format": "zip"}` imported as
  `any` because nothing else in it scoped the string kind.
- The suite's `vocabulary.json` passes in the 2020-12 and 2019-09
  directories; their ledgers hold 14 and 22 rows.

### Recursive residuals meet kinds and disjunctions (ADR-062)

Both ports, found while reading the 2020-12 meta-schema (G12 phase 16).

- A recursive residual met with a kind, `map`, `list`, `boolean` or
  another scalar kind, now expands one level against it, as against
  data; a disjunction meets it branch by branch; and beside another
  residual or a settled constraint it settles, waiting for data. It
  waited for ever beside any of them, so a `meta()` or `ident()` over
  it never resolved and the meta-schema stopped at `incomplete
  conjunct@$`. `%V = %A & %B & (boolean|map)`, with `%A` and `%B`
  recursive, no longer hangs Go or is refused `empty` by TypeScript.
- A residual of one alias inside another's declaration reaches what
  that declaration reaches, as a reference to it does.
- A rider such as `meta()` that resolves against the root's
  declarations keeps the root's place: TypeScript refused `%V & {%V =
  meta({a?: 1} & {b?: number}, {...})}` with `alias_not_toplevel`.
- Go placed a value copied from a spread inside an alias declaration
  one level too deep, reporting a failure under `{&: meta(%V, {...})}`
  at `$.p.a.&` where TypeScript reports `$.p.a`; copied a recursion's
  level shallowly; dropped a waiting call's file and excerpt from the
  value it later resolved to; and sited a grouped disjunction at its
  first member rather than at its parenthesis.
- A reference to an alias whose declaration reaches it again keeps
  the alias's name wherever it stands, and so does a residual of the
  alias, which printed `$.%V`, a spelling the language refuses. A
  recursive alias expanded once at each reference before, naming only
  the reference that closed the cycle, so `payload: %json` now canons
  as `{&:%json,...}` rather than the template, and `%a = %a` is refused
  as `Cannot recurse value: %a`. Any other alias renders as its
  declaration, which Go did not do inside `nof`, `when`, `must`,
  `contains` or a bound such as `min(%A)`. The rendering no longer
  depends on how a port shares values or on whether a reference has
  resolved yet, and TypeScript no longer overflows its stack rendering
  a deprecation inside a recursive alias, `%S = {d?: deprecate({&:
  %S})}`.
- A `vet` finding's path spells an alias without the file it was read
  from, `$.%S.d`, as its message does: the CLI spelled it after the
  file in TypeScript and after a source number in Go. Go names a
  deprecation by the path the walk reached it by, as TypeScript does,
  where it read the value's own and could report `$.d.d`.

### Earlier JSON Schema dialects

Both ports, G12 phase 15 (ADR-061).

- `aontu jsonschema import` reads draft-04, draft-06, draft-07 and
  2019-09 schemas in their own dialect, which `$schema` names by its
  meta-schema's URI in any of the spellings schemas use, or which a
  custom meta-schema in the document set names in its own `$schema`.
  A schema that names none is read as 2020-12, or in the dialect
  `--dialect <name>` gives; the library option is `dialect`
  (`Dialect` in Go). An embedded resource may name its own dialect.
- Before it is read, a schema of an earlier dialect is rewritten into
  the 2020-12 schema that means the same: `id` and a fragment `$id` as
  `$id` and `$anchor`, draft-04's boolean `exclusiveMinimum` and
  `exclusiveMaximum`, array `items` and `additionalItems`,
  `dependencies`, and 2019-09's `$recursiveRef` and `$recursiveAnchor`.
  Under draft-07 and earlier a keyword beside `$ref` asserts nothing
  and is a loss, and a keyword the dialect does not define is an
  annotation. A loss or a refusal names the key as it was written.
- A `$schema` naming a dialect aontu does not read now refuses the
  import with the new code `jsonschema_dialect`, class `reference`,
  where it was a loss and the schema was read as 2020-12.
- 2019-09 and 2020-12 schemas read `dependencies` as
  `dependentSchemas` and `dependentRequired`, where it was a loss,
  unless the schema also has one of those.
- `upgradeJsonSchema` in TypeScript and `UpgradeJSONSchema` in Go run
  the rewrite alone and report the 2020-12 schema and every key it
  moved.
- The suite's draft-04, draft-06, draft-07 and 2019-09 directories run
  in both ports: 1,004 of 1,009, 1,351 of 1,356, 1,803 of 1,840 and
  2,248 of 2,293 tests pass. 2,300 of the 2020-12 directory's 2,337
  pass, where 2,285 did, and its ledger holds 15 rows.
- Fixed, both found by the new directories: Go refused a root alias
  reference to a disjunction that met the map declaring it with
  `alias_not_toplevel`, which TypeScript admitted; and TypeScript's
  `vet` reported such a reference's failure as `empty` at the alias,
  where Go and evaluation report the failing member.

### The owned pattern matcher

Both ports, G12 phase 14 (ADR-060).

- `re()` reads ECMA-262's pattern syntax under the `u` flag, as
  ECMA-262 2025 writes it, and matches with aontu's own engine: a Pike
  VM over code points, the same in both ports, whose cost is linear in
  the length of the string for every pattern. No host regex engine
  sees the pattern. The abbreviations keep aontu's ASCII meanings, and
  `\A` and `\z` stay `re()`'s own.
- `re()` now admits `\p{…}` and `\P{…}` over the Unicode Character
  Database 18.0.0 (General_Category, Script, Script_Extensions and
  ECMA-262's binary properties, by every alias), named groups, `[]` and
  `[^]`, `\u` and `\c` escapes, counts above 1000, and a quantified
  group that holds a quantifier or an alternation, such as `(a+)+$`.
  It refuses, with `constraint_pattern`, a syntax error, a lookaround,
  a backreference, a modifier group such as `(?i:a)`, a pattern that
  compiles past 100,000 instructions and groups nested deeper than
  256; the reason the message gives changed with the rules.
- `format("regex")` is ECMA-262's verdict: a lookaround, a
  backreference and a modifier group are valid patterns.
- `aontu jsonschema import` carries a pattern `re()` reads, rewriting
  only `.`, `\s` and `\S` to what ECMA-262 means by them, so `\p{…}`
  and named groups cross; a lookaround, a backreference or a modifier
  group is a loss naming it. `aontu jsonschema` writes `re()`'s
  abbreviations as the sets aontu defines.
- `rep()` and `split()` run on each port's host engine over the
  portable subset as before. `split()` with an `re()` separator outside
  it now refuses with `rep_pattern` in both ports, and the hint says
  which patterns the subset holds.
- 2,285 of the vendored suite's 2,337 tests pass in both ports, where
  2,274 did, and its ledger holds 30 rows. test262's generated property
  escapes and RE2's search tests are vendored under `test/vectors/`,
  and `test/spec/files/match-corpus.tsv` holds the matcher to one
  answer in both ports.

### Format assertion

Both ports, G12 phase 13 (ADR-059).

- `format(g)` is a new Band A atom in the string domain that
  accumulates like `re`: a string meets it when the grammar `g`
  accepts it. `g` is an ABNF grammar, RFC 5234 with RFC 7405's `%s`
  and `%i`, or the name of a JSON Schema format: eighteen are
  committed under `grammar/format/`, and `regex` admits a pattern
  `re()` admits. aontu reads and runs the grammar itself, one
  character at a time and never going back, under a bound of 1,000,000
  steps. A grammar one character of lookahead cannot decide refuses
  with the new `format_grammar`, class `parse`, an unknown name with
  the new `format_unknown`, class `conflict`, and a string the grammar
  refuses with `parse_failed`, naming the format and the character.
- A committed format may be several grammars a string meets together,
  and `ts/scripts/formatgen.cjs` (`make formatgen`) writes the large
  ones from the RFCs' ABNF and the Unicode Character Database 18.0.0.
  `hostname` holds an A-label to its ASCII syntax and never decodes
  it, `idn-hostname` reads UTS #46's mappings of one code point to one
  and no normalisation, the email formats do not count RFC 5321's size
  limits, and a `uri-template` literal admits `'`.
- `aontu jsonschema import` asserts a format under `--format-assert`,
  or where the schema's meta-schema in the document set lists the
  format-assertion vocabulary, as `format(g)` beside the `meta()`
  record it already wrote. `--format-grammar <name> <file>` gives a
  format JSON Schema does not define its grammar, and refuses a name
  it does define. An unknown format is ignored under the flag and
  refuses the import with `format_unknown` under the vocabulary.
  `x-aontu-format` asserts its grammar or name in any mode. The API
  options are `formatAssertion` and `formats` (`FormatAssertion` and
  `Formats` in Go).
- `aontu jsonschema` writes a defined format as `format` and a grammar
  as `x-aontu-format`, each with a loss, since JSON Schema asserts
  `format` only where a validator is asked to and only aontu reads the
  extension.
- The vendored suite runs `optional/format/` under format assertion:
  2,274 of its 2,337 tests pass in both ports, where 1,841 did, and its
  ledger holds 41 rows, where it held 50. The uritemplate-test, isemail
  and `IdnaTestV2.txt` corpora are vendored under `test/vectors/`, and
  both ports hold the count of each kind of difference from them.
- `IsDefinedFormat` is new in the Go API, `isDefinedFormat` in
  TypeScript's `formatgrammar` module.

### Evaluated coverage

Both ports, G12 phase 12 (ADR-058).

- `rest(t, ...c?)` is a new Band B atom: each member of a list or map
  that no applying cover evaluates must be admitted by the trial schema
  `t`, `nil` admitting none. A cover is a record of trial schemas, `if`
  over the value, `keys` over a member's key and `members` over the
  member, and every trial sits at the atom's path. It is checked at
  generation and refused with the new `rest`, class `conflict`.
- `aontu jsonschema import` carries `unevaluatedProperties` and
  `unevaluatedItems`: as the spread `additionalProperties` would be
  where no branch decides what is evaluated, and otherwise as `rest`,
  with a cover for each `anyOf` or `oneOf` branch, `then`, `else` and
  `dependentSchemas` member under its condition. `aontu jsonschema`
  writes `rest` back as an `allOf` member whose own keywords evaluate
  what its covers do, and reports a cover none can.
- An optional rest argument, `...c?`, counts zero toward a signature's
  arity.
- The vendored suite's ledger shrinks from 123 rows to 50, and 1,841 of
  its 2,337 tests pass in both ports, where 1,768 did; the annotation
  tests pass 56 of 84, where 43 did.
- Fixed in both ports: a settled atom that met one still waiting on its
  arguments dropped the waiting one's checks, so
  `nof(1, {a: any}) & nof(1, {x: key()}) & {a: 1}` was admitted in
  TypeScript.
- Fixed in both ports: a trial beside a kind it does not narrow,
  `nof(0, len(min(1)) & list) & [1]`, was never tried, and two atoms
  waiting on one trial cycled until `unify_cycle`.
- Fixed in both ports: `vet` reported `literal_nil` for a guarded
  spread's `nil` arm under an optional key the data leaves out.
- Fixed in both ports: a repeated waiting `match` doubled at every meet
  of a list carrying its spread, and TypeScript refused such a value
  with `unify_cycle`; a repeat is now written once.

### Dynamic references

Both ports, G12 phase 11 (ADR-057).

- `aontu jsonschema import` specialises each `$dynamicRef` to the
  dynamic scope it is read in: where its initial target carries the
  matching `$dynamicAnchor`, it reaches the schema the outermost
  resource on the path anchors by that name, and otherwise it is a
  `$ref`. A schema read in scopes that bind its names differently is
  declared once for each, the later declarations named `_e2` on, and
  past 1024 of them the import refuses with the new
  `jsonschema_budget`, where it would have walked without end.
- The use keeps the reference's text in a new `meta()` key,
  `dynamicRef`, and a declaration keeps its `$dynamicAnchor` in a new
  `ident()` key, `dynamicAnchor`.
- `aontu jsonschema` writes `$dynamicAnchor` on a definition, and a use
  carrying the record as `$dynamicRef` to its anchor where that anchor,
  in the export, names the definition the use reached; otherwise it
  writes the `$ref` and reports the dynamic reference. Declarations of
  one schema whose readings agree are written once.
- The vendored suite's ledger shrinks from 141 rows to 123, and 1,768 of
  its 2,337 tests pass in both ports, where 1,750 did; the annotation
  tests pass 43 of 84, where 42 did.
- Fixed in both ports: a root that meets the map declaring a mutual
  recursion of aliases, `%e & { %b = { baz?: %e }, %e = { bar?: %b } }`,
  expanded without end and refused with `unify_cycle`.
- Fixed in both ports: an alias that `aontu jsonschema` writes as the
  `$ref` of another alias saying the same left its own `$id` or anchor
  out of the export without a loss; the loss is reported now.

### Resources, the document set and identity

Both ports, G12 phase 10, from #309's handover and the review's
identity decision.

- An `$id` names a resource. The importer resolves every `$id` and
  `$ref` against the base in effect, by RFC 3986, with a resolver
  written once in meaning for both ports and pinned by a shared corpus,
  and a reference reaches a schema by URI, pointer or anchor in any
  resource the import holds.
- `aontu jsonschema import --uri <uri>` gives the schema's retrieval
  URI, and `--doc <uri> <file>` adds a document a reference may reach;
  nothing is fetched. A reference outside the set, or a pointer or
  anchor that names nothing, refuses the import with the new
  `jsonschema_ref`, where it was a loss and its position admitted
  anything. Two schemas declaring one `$id`, two documents given one
  URI with different texts, and an anchor and a dynamic anchor of one
  name in one resource refuse with `jsonschema_duplicate`.
- `ident(v, {id, anchor, defs})` records the identity a schema was
  declared with (ADR-056). Only an alias declaration carries it, so
  `ident()` anywhere else refuses with the new `ident_place`, and a
  reference copies the value without it. The importer writes it on each
  declaration whose schema has an `$id` or `$anchor`, and reports one on
  a schema nothing declares; `aontu jsonschema` writes `$id` and
  `$anchor` back on the definition and names it by its `$defs` key.
- The vendored suite's ledger shrinks from 178 rows to 141, and 1,750 of
  its 2,337 tests pass in both ports, where 1,713 did.
- Fixed in Go: a document root that meets the map declaring it beside
  another term, `%a & { %b = 2, %a = { y: %b } } & {}`, refused with
  `alias_not_toplevel`.

### Aliases and recursion export as `$defs` and `$ref`

Both ports, G12 phase 9, its second part, which lands the phase and the
recursion design's P2. A copy an alias reference makes now remembers the
alias, through every meet; the record is not part of the value, its
canon or its hash. `aontu jsonschema` reads it.

- A use of an alias that still says what the alias says is
  `{"$ref": "#/$defs/<name>"}`, and a use the meet narrowed is that
  `$ref` beside the keywords that differ, as JSON Schema reads `$ref`
  with siblings. The alias is written once under `$defs`, by its own
  name or by the `$defs` key `aontu jsonschema import` read it from.
- A recursive position is the `$ref` of its definition, where it was
  `{}` with an `unresolved` loss, and so is an absolute reference held
  in a spread template.
- A definition that says what the whole schema says is `#`: a
  recursion at the `--at` anchor, and the importer's `%root`. So
  `{"type": "object", "properties": {"next": {"$ref": "#"}}}` and a
  linked list under `$defs` cross into aontu and back unchanged.
- A loss reached through a definition and again in place is reported
  once.

### The exporter folds the kind split and reads templates and guarded spreads

Both ports, G12 phase 9, its first part. `aontu jsonschema` wrote a
spread's constrained template, a spread guarded by `match(key(0), …)`
and a kind beside a constraint that waits for an instance as `{}` with
an `unresolved` loss, so a schema `aontu jsonschema import` wrote
exported as little more than its property names. Of the official
suite's 378 schemas that export, 64 came back with a loss; 2 do now,
and both are reported.

- A disjunction whose members are of distinct JSON types, each holding
  only its own type's keywords, is one schema object with a `type`
  array, where it was an `anyOf`: `number & min(3) | empty()` exports
  `{type: ["number", "string"], minimum: 3}`.
- A template that reaches no key or path outside itself is read as the
  value it is: `{&: number & min(3)}` exports
  `additionalProperties: {type: number, minimum: 3}`. One that does,
  as `{&: key(0)}` does, stays a reported residue.
- `&: match(key(0), re(p), S, any)` exports `patternProperties`; a guard
  whose arms let the map's own names and patterns through exports
  `additionalProperties`; `&: match(key(0), c, any, nil)` exports
  `propertyNames`. Any other guard whose arms name keys, or test one
  pattern, is an `allOf` member, and one whose arms test a key any
  other way, or can overlap, is reported.
- `[&: match(key(0), "0", P0, …, T)]` exports `prefixItems` and `items`.
- `boolean & nof(…)`, `map & len(min(1))`, `list & contains(c)` and
  `map & when(…)` export as one schema object, and a `meta()` or
  `deprecate()` over one keeps its record.
- A constraint whose arguments never settled, as `min(key(0))` in a
  template, exported `{}` with no loss; it is reported.

### The suite's annotation tests run, and the suite comes from upstream

Both ports, G12 phases 3 and 8. The official JSON-Schema-Test-Suite is
re-vendored from its repository at commit `5b0ee16`, where it came from
the copy inside a PyPI package, and its `annotations/` directory runs in
a harness of its own: each schema is imported, met with its instance,
and the riders at each asserted location are read. Of the 84 assertions
42 pass, and the ledger lists the other 42, which ask for a passing
`anyOf` or `if` branch's annotations, dynamic references or evaluated
coverage. The re-vendored suite runs 2,337 tests, 1,713 of them passing,
and its ledger holds 178 rows, each naming the phase it waits on.

The importer writes `contentEncoding`, `contentMediaType` and
`contentSchema` on the string branch of the kind split, as JSON Schema
annotates only a string with them, and drops a `contentSchema` written
without `contentMediaType`, which says nothing alone.

### A titled or deprecated `any` keeps its record in every meet

Both ports, G12 phase 8 (ADR-052).

- Go dropped the record of a top that met another top, so
  `any & meta(any, {title: "t"})` lost the title, and two records on
  `any` kept one.
- TypeScript shared one instance between a top and every copy of it, so
  `meta`, `deprecate` and `hide` on a copy wrote into the source: after
  `y: hide($.x)` with `x: any`, `x` was hidden too. A copy of `any` is
  now its own value, as it is in Go.
- TypeScript's map and list meets skipped a top member's record when the
  peer's member had settled, so `{b: meta(any, {title: "t"})} & {b: 1}`
  lost the title.

### A disjunction keeps the drive against `empty()`, a container kind or a seal

Both ports. `empty()`, `map`, `list` and a seal answer a meet from either
side, but they cannot distribute over a disjunction or a preference, and
now they let one drive. A spread's terms meet its peer one at a time, so
a spread holding a disjunction refused an `empty()` member, and a schema
with a string property beside two pattern properties, or beside one and
`additionalProperties`, imported as `nil`.

### `must` asks the admission trial

Both ports, G12 phase 5, ADR-055. **Breaking for a document that relies
on `must` admitting a value that only unifies with its argument.**
`must(c, msg)` now holds the settled value to the admission trial of
`c`, as `nof(1, c)` does: their meet must add nothing the value lacks,
but an optional member, and generate the value itself. So
`must({a: 1}, "m") & {}` is refused where it passed, and
`must({a?: number}, "m") & {}` still passes. A conflict still refuses
at the meet. The JSON Schema export writes `must`'s trial schema into
`allOf`, and reports only its message as a loss.

### Exact count endpoints, code-point key order, and two checks that were missing

Both ports unless noted, G12. From the automated review of the G12
branch:

- A count keyword takes the whole number its bound reads exactly, and
  writes its digits where a double would round them. Go overflowed
  `int64` and dropped the keyword, and TypeScript rounded through a
  double, so a count one past 10^30 was written as 10^30.
- TypeScript writes an object's members, its `required` list and a
  `dependentRequired` list in code-point order, as Go does. A key past
  U+FFFF beside one from U+E000 to U+FFFF came out in another order.
- The importer checks a subschema nothing references, so an invalid
  `$defs` entry fails the import where it passed unread.
- `vet --no-fill` reports data the schema must complete at its root,
  such as `integer` against `1`, as `vet_filled` at `$`.

### `--exact-numbers` on evaluation

Both ports, G12 phase 3. The bare command takes `--exact-numbers`, as
`vet` does, and reads every number the document writes by its value,
in the file, stdin and REPL forms alike: `0.1` keeps its digits and
`1.0 & integer` evaluates. It reaches an included `.aontu` file and a
package; a data include keeps its own format's reader. The TypeScript
option `exactNumbers` now holds when it is given to the constructor,
as Go's `Aontu.ExactNumbers` does, where only a per-call option was
read, and `get` and `why` take it too.

### Ajv's extra tests and JSONTestSuite run beside the official suite

Both ports, G12 phase 3. Two more public corpora are vendored under
`test/vectors/`, each with its upstream LICENSE, the commit it is
pinned to and its own skip ledger: four files of Ajv's `spec/extras`,
40 tests that all pass, and JSONTestSuite's 318 parsing cases, each
read as an instance of the schema `true`. One runner path in each port
reads all three corpora. JSONTestSuite's 87 ledger rows are inputs
aontu's reader accepts because aontu source is a superset of JSON, and
its 35 implementation-defined cases take the answers pinned in
`decisions.tsv`, which both ports must give.

`vet` reports every failure that generation raises, whatever its class.
It kept only `incomplete` and `conflict`, so data holding a reference
that names nothing, such as `[0.1.2]`, vetted `valid` where evaluation
refused it.

### A document nested past twice the depth budget is refused before parsing

Both ports. An entry source whose brackets nest deeper than twice the
`depth` budget, 2000 by default, is refused with `max_depth` before it
is parsed: the parser's path tracking grows with the square of the
depth, and JSONTestSuite's 100000 unclosed openers ran both ports out
of memory. A bracket in a string or a comment does not count. A
document that holds only a Unicode space or a byte-order mark is now
refused with `bare_punct` in TypeScript as in Go, where TypeScript read
it as `{}`, and a relative reference with a signed segment, `[.-1]`, is
`no_path` in Go as in TypeScript, where Go answered `path_cycle`.

### The admission trial answers once, and is counted

Both ports, G12 phases 3 and 5, ADR-054. A trial of `nof`, `when` or
`contains` is asked once for each position, trial schema and value in
an evaluation, and a later ask reads the first verdict, so a fixpoint
pass and a second atom over one branch trial nothing twice. The trials
an evaluation runs are counted against a new budget, `trials`, 100000
by default and set by the trust profile as `trust.budget.trials`
(`TrustBudget.Trials` in Go); past it the atom that asked is refused
with the new code `trial_budget`, class `budget`, and
`test/spec/budget.tsv` pins the boundary from both sides. `nof` tries a
branch only while the branches left can change its verdict:
`nof(min(1), …)` stops at the first that admits and `nof(0, …)` refuses
at it, and its refusal reads `untried` for a branch it stopped before.

### The import names the `vet` that checks data against it

Both ports, G12 phase 3. `aontu jsonschema import` prints `vet with:
aontu vet --no-fill --exact-numbers <document> <data>` on stderr after
its losses, and the report carries those flags as `vet`, in the library
and under `--format json`. The document is not stamped with them: the
flags stay explicit, and the spec runners assert the pairing on every
import row.

### A root that rides or meets a map keeps its aliases

Both ports. A document whose whole value is `meta({…}, {…})`,
`deprecate({…})` or a map met with a count or a logic atom declares its
aliases inside that map, and an alias reference reads through the
rider, or into the map term of the meet, to find them; the recursion
residual's walk reads the same way. `aontu jsonschema import` relies on
it: an object root with `"$ref": "#"` keeps its `%root` alias when it
also carries a `title`, `deprecated` or `minProperties`, where the
reference was cut to `any` and the import reported a loss. A
declaration is not a member, so a count beside the map no longer counts
the declaration's slot.

A root meet whose map declares an alias, such as
`{ %a = number, x?: %a } & len(min(1))`, overflowed the stack in both
ports; it now evaluates. A count that never settled is read as it stands
at generation instead of holding forever, one level of a recursion
expanded into the count's held residue is progress for the meet that
holds it, and a required member that fails is a member, so the count
leaves the finding to it: `%r = { next?: %r } & len(min(1))` refuses
`next: {}` at `$.next`, where it answered `incomplete`.

### The boolean kind meets `nof`, `when` and `must`

Both ports. A residual that holds only Band B atoms stays beside the
`boolean` kind, `boolean & nof(0, integer)`, where the meet was refused.
JSON Schema's `{"type": "boolean", "not": {...}}` and
`dependentRequired` beside `type: "boolean"` imported as `nil`, which
refused both booleans; they now import as the atom beside `boolean`.

### A number-domain residual writes `number` in canon

Both ports. `number & must(1, "m")` canonicalised as `must(1,"m")`, the
canon of a residual that admits a string, so two documents with
different meanings shared a canon and an `aon1-` hash. A residual in the
number domain that no bound, exclusion or divisor implies now writes
`number`, as a string-domain one writes `string`, and the canon and hash
of such a document move once.

### TypeScript `admits` settles the value it is asked about

TypeScript. `admits(aontu, trial, value)` generated the value before
evaluating it, so a value holding a reference or a call (`a: 1, b: $.a`)
was refused where its evaluated data is admitted; it is evaluated first,
as Go's `Admits` already did.

### `vet --no-fill` refuses data that does not stand on its own

Both ports. `--no-fill` compares the data's own value with what the
schema generates, and data that does not evaluate alone, such as
`a: $.b` against a schema that supplies `b`, has no value of its own:
it was answered `valid`, and now the failure that stops it is the
finding, sited in the data.

### A closed map drops an optional key it does not declare

Both ports. A closed map met with an optional key it does not declare
now drops the key, where it used to refuse the meet as `closed`: no
instance of the closed map can hold the key, so it adds nothing
(ADR-053). A required key it does not declare is refused as before, and
two closed maps each hold the other to its own keys, so
`close({ a?:1 }) & close({ b?:2 })` is the empty closed map while
`close({ a:1 }) & close({ b?:2 })` is still refused. An imported JSON
Schema `const` or `enum` object now meets the same schema's
`properties`, where the position answered `nil`, and a `nof` branch
that is a closed literal admits it beside an optional key. A role model
for `aontu allow` that `close()`s its role vocabulary no longer has to
declare `deny?`: a role that declares no `deny` denies nothing. In Go, a
met map or list keeps the source text of its site, so a finding on one
is framed at its brace or bracket, as it is in TypeScript.

### `meta(v, ...r)`, and JSON Schema's annotations

Both ports, G12 phase 8. `meta(v, ...r)` is a new value-transparent
rider: the value unifies exactly as `v`, and each record, a map of
annotation keys such as `title`, `description`, `default` and
`examples`, with `x` for keywords JSON Schema does not name, rides the
result through meets, reference copies and spread applications
(ADR-052). Two records on one value meet as their key-wise union, in
either order, and `deprecate()` records now meet the same way, where the
first used to win; a deprecation message joins a field's values with
`; `. A disjunction member dropped as another's duplicate, or as a
preference of a higher rank than its twin, leaves its records on the
one that stays. Canon now renders a `meta()` or
`deprecate()` record wherever its value is held, where it used to drop
one on a disjunction member, a preference, a spread template, a trial
argument or the document's root, so the canon of such a document
changes, and its canon-hash where the record sat in a trial argument. The importer carries the annotation keywords as
`meta()` records rather than reporting them, `deprecated` as
`deprecate()`, and a `default` as a preference only under the new
`--defaults` option; a keyword of an earlier dialect, such as
`dependencies`, is now a reported loss. The exporter writes the records
back as annotation keywords, and a deprecation's message, replacement
and version under `x-aontu-deprecate`, where they used to be a loss. The
language servers' hover shows a value's titles and descriptions.

### `contains(c, n?)`, and JSON Schema's array counts

Both ports, G12 phase 7. `contains(c, n?)` is a new Band B atom: the
number of a list's or map's members that the trial schema `c` admits
must be one the count `n` admits, at least one where `n` is not
written. Each member is tried alone by the admission trial `nof` uses;
an exceeded upper bound refuses once the members have settled, a lower
bound is decided at generation, and a scalar is refused. A refusal is
the registered `constraint` code, as a sizing atom's is. The importer
carries `contains`, `minContains` and `maxContains` as `contains(c, n)`
on the list, and `uniqueItems` as `unique()`, which `vet
--exact-numbers` makes JSON Schema's equality. The exporter writes
`contains` back with its count, and reports a count over a map. The
vendored JSON Schema suite passes 46 more tests, 1,552 of 1,906.

### `when(c, t, e?)`, and JSON Schema's conditionals

Both ports, G12 phase 6. `when(c, t, e?)` is a new Band B atom: where
the trial schema `c` admits the settled value, `t` must admit it, and
where it does not, `e` must; an `e` not written passes. Each argument
is tried by the admission trial `nof` uses, so `nil` is the false
schema in every position, and a value the taken branch refuses is the
new code `when`, class `conflict`. Like `nof`, it is opaque to emptiness
and subsumption. The importer carries `if`, `then` and `else` as
`when(c, t, e)`, pairing them only within one schema object, and
`dependentSchemas` and `dependentRequired` as a `when` on the key being
present, `when({k: any}, …)`. The exporter writes `if`, `then` and
`else` back, and the presence shape as the dependent keywords. The
vendored JSON Schema suite passes 24 more tests, 1,506 of 1,906.

### `nof(n, ...c)`, and JSON Schema's logic keywords

Both ports, G12 phase 5. `nof(n, ...c)` is a new Band B atom: the
number of trial schemas `c` that admit the settled value must be one
the count `n` admits, an integer or a count constraint as `len` takes
(ADR-049). A branch admits a value when their meet adds nothing and
generates the value itself, every branch is tried, a branch that
conflicts on its own admits nothing, and a value it refuses is the new
code `nof`, class `conflict`. The importer carries `anyOf`, as a
disjunction where at most one branch can hold and `nof(min(1), …)`
otherwise, `oneOf` as `nof(1, …)` and `not` as `nof(0, …)`, or as a
`neq` beside a single `string` or `integer` type; a position whose
keywords contradict each other imports as `nil`, where it was an error
in the imported document. The exporter writes `nof` back as `anyOf`,
`oneOf`, `not` or `allOf`, and reports any other count. A residual of
`must` and `nof` atoms alone now admits booleans and null, so
`must(true, "m") & true` is `true` where it was refused, and the
TypeScript engine no longer throws on a `must` whose argument holds a
preference. A reference cycle through `nof` branches that never reaches
a value is answered differently by the two ports, which is recorded as
an open divergence.

### `multiple(n)`, and the integer JSON Schema means

Both ports, G12 phase 4. `multiple(n)` is a new constraint atom: a
number that is a whole multiple of `n`, a positive number, read by the
value it shows, so a float divides as it is written (`multiple(0.1) &
0.3` is `0.3`) and `multiple(1) & 1.0` is `1.0` (ADR-048). Divisors
accumulate, a whole divisor makes the integral gap apply, a count takes
one (`len(multiple(2))` admits even lengths), and `multiple(2)`
subsumes `multiple(4)`. JSON Schema's `multipleOf` imports as
`multiple`, and `type: "integer"` as `number & multiple(1)`, which
admits `1.0` as the schema does. On export, `multiple` is `multipleOf`,
`number & multiple(1)` is `type: integer`, and the `integer` and
`float` kinds now report a loss, since a JSON Schema validator reads a
number by its value: a model whose export must stay loss-free spells a
whole number `number & multiple(1)`. Use case 14 does so. A residual
compared with a numeric kind by `subsume` is now compared as the
residual that kind is, where it answered `does_not_subsume` for every
pair.

### Import JSON Schema, and vet as JSON Schema asks

Both ports, G12 phase 3. `aontu jsonschema import <file>` rewrites a
JSON Schema 2020-12 document as an aontu document, in the agreed form,
with every keyword it cannot carry yet named on stderr; `--strict`
turns a loss into exit 1, and a text that is not a schema is refused
with `jsonschema_schema` (class `parse`) and exit 4 (ADR-047). The
library form is `importJsonSchema` in TypeScript and `ImportJSONSchema`
in Go. The importer reads the schema with its own JSON reader, so a
number keeps its digits and a key written twice is refused, and writes
each number by value in the leaf that holds it exactly. It carries
`type` as one branch per kind, so a string keyword constrains only
strings and a string is `empty()`; `enum` and `const`; the bounds and
counts; `pattern`, rewritten from ECMA-262 into the portable subset;
`properties` and `required`; `patternProperties`,
`additionalProperties` and `propertyNames` as spreads guarded by
`match(key(0), ...)`; `prefixItems` and `items` as one list spread
guarded by index; `allOf` as the meet; boolean schemas; and local
`$ref`, `$defs` and `$anchor`, as aliases when the root is an object
schema and as copies otherwise. Two anchors of one name in one resource
are refused with `jsonschema_duplicate` (class `reference`), and a schema
nested deeper than 256 levels with `max_depth`.

`vet --no-fill` asks whether the data is an instance as written: a
member the schema fills from a default or a literal is a `vet_filled`
finding (class `incomplete`), and an optional member is not.
`vet --exact-numbers` reads every data number by value, so `1.0` is the
integer `1` and `0.1` keeps its digits. Together they ask JSON Schema's
question. The official JSON-Schema-Test-Suite for 2020-12 is vendored
under `test/vectors/jsonschema/` and run in both ports through the
importer and `vet`, with a skip ledger for what later phases carry.

The suite found five engine faults. In both ports, an alias
declaration is no longer reached by a spread of the map that declares
it, so `lines: [&: %d_line]` beside `&: match(key(0), "lines", any,
nil)` no longer meets the spread's `nil` through the alias. A kind
meets a count: `map & len(min(1))` waits for the literal, where it was
refused. A disjunction decided to one branch that carries a container
count keeps that branch, where the meet refused it. An optional key may
be a value keyword, so `list?: any` parses and the formatter no longer
quotes it. In TypeScript, a key spelt like a member every JavaScript
object inherits is a key like any other: `__proto__` was dropped,
`toString` failed with `internal`, and an evaluation wrote a marker
property onto the host's object prototype.

### Required wins in the meet, and three more engine rules (#298, #299, #301, #302)

Both ports, G12 phase 2. A key is optional in a meet only where every
side that declares it says so (ADR-045): `{x?: integer} & {x: integer}`
is `{x: integer}`, where it was `{x?: integer}` and admitted a map
without `x`; a side that does not declare the key does not vote, and
two statements, two pairs of one map, or an included module and the map
around it merge by the same rule. A value supplied for an optional
key now makes it required in the result, so the canon, and the `aon1-`
hash, of such documents moves once; the bundled `aontu:lang/markdown`
model is one. A written `nil` under an optional key forbids the key
(ADR-046): `{k?: nil}` refuses a supplied `k` with `literal_nil` in
evaluation and under `vet`, where evaluation dropped the value and
`vet` refused an absent key. An alias declaration is not a key: `%T =
{...}` and a quoted `"%T": 5` in one file keep both, where they met and
refused each other. A `$` followed by anything but a name or a path is
refused where it is written with the new code `var_name` in both
ports, where TypeScript answered `var[object]` and Go `var`; the ledger
entry is removed.

### The JSON Schema export is truthful (#295, #296, #297, #300)

Both ports, G12 phase 1. `aontu jsonschema` no longer answers `ok` for
a projection that admits more or less than the model. A written list
stays open, as the meet does, so `items: false` appears only under
`close()`; a spread beside positions keeps its `prefixItems`; a count
honours an open bound (`len(above(2))` is `minLength: 3`), rounds a
fractional one inward (`len(min(1.5))` is `minLength: 2`, where it was
an invalid `1.5`) and carries its exclusions (`len(neq(3))` is
`not: {minLength: 3, maxLength: 3}`); a bare `*1` is `type: integer`
with `default: 1` rather than `const: 1`, since it admits every
integer; and `1 | 1.0` is one `enum` member. A count beside a map is
`minProperties`/`maxProperties` and beside a list `minItems`/`maxItems`,
neither a loss (#296). A bound on a string is a reported loss rather
than an invalid `minimum` (#295). A `neq` whose arguments span two
domains is invalid at construction in both ports and refuses every
peer, so it exports as `false` in both, where TypeScript wrote `{}` and
Go `{"type":"number"}`, and its canon agrees (#297). An exact `0d`
endpoint, divisor or literal in `const`, `default` and `enum` is
written as its own digits, which Go could not serialise before: the
report holds a `JSON.rawJSON` value in TypeScript and a `json.Number`
in Go, and `exactJSON` writes a raw value's text. An `enum` drops a
member only when another has the same value, so `0d0.1 | 0.1` is one
member. A written `nil` is
the schema `false`; `map` and `list` are `object` and `array`; a
disjunction of bare kinds is a `type` array; and a member a second map
literal expects reads through instead of exporting `{}`. Forty-two rows in
`test/spec/jsonschema.tsv`, nine re-pinned, every expectation from both
engines; the #297 ledger entry is removed.

### `aontu view`: lifecycles, sequences, swim lanes and treemaps; figures by group; every large figure divides into parts

Both ports. Four figure kinds: `state` draws a lifecycle from the links
(each link's key is its event, `--root` names the initial states),
`lane` a flow in swim lanes by `--group-by`, `sequence` a list of steps
named by `--steps`, `--from` and `--to`, and `treemap` the model's bulk,
nested. `graph --as er --columns <field>` draws each entity with its
typed columns, a link marked `FK`; with `--columns` a link written as a
column is the entity's own relationship in every kind. `--of <path>`
(with `--member`, `--ghosts`) draws the members of a node, or of every
node under it, so a group whose tables are top-level entities has a
figure of its own. `--split-by`, `--split-roots` and `--budget` divide a
figure into parts, each a whole figure: a figure of links by node, the
far end of an edge leaving a part drawn as a ghost naming the part it
lives in; a `doc` or `treemap` by the keys under its anchor; a
`sequence` by step; a set panel by column. `--out` takes `{part}`, and
the report carries `parts`. `--counts` and `--count-by` title groups
with their counts, and `--collapse` draws the surface map. New codes
`view_members_none`, `view_steps_required`, `view_steps_shape`,
`view_split_kind` and `view_part_names`; `aontu:view` types every new
option. A view document now generates only its declarations, so a model
whose schema half is not concrete still has figures; the row
`views-a-document-that-does-not-generate` becomes three rows saying so.

### The finding under a template's preferred member names the maybe() (#292)

Both ports. The conjunction the meet mints for `x: [&: {k: *{n: string}}]`
with `x: [{k: maybe($.gone)}]` now carries the site of the `maybe()`
that could not resolve, and keeps it through every re-wrap of the
fixpoint, so the finding points at line 2 of the element under a list
template and a map template alike, where TypeScript named no site and
Go named one for the map case only. Rows in `test/spec/maybe.tsv`; the
ledger entry is removed.

### `aontu allow` in the Go CLI (#294)

Go. The role gate is in both ports: `Aontu.Allow` beside `Vet` and
`Patch`, the `allow` verb with the same usage, options, text and JSON
reports and exit codes, and `OneValue` for the assignment spelling's
one-value rule. Use case 18 diffs the two ports' reports byte for byte
when a Go toolchain is present. Only the MCP server remains
TypeScript-only.

### Every element under a template's preferred member reports (#291)

Go. An unresolved conjunction, reference, operator or recursion residue
that generation reaches now records its finding and lets the container
walk on to its later members, as TypeScript's has, so
`x: [&: {k: *{n: string}}]` with `x: [{k: maybe($.gone)}, {k: maybe($.gone)}]`
reports `conjunct` at `$.x.0.k` and at `$.x.1.k` in both ports, where Go
stopped at the first. Rows in `test/spec/maybe.tsv`; the ledger entry
is removed.

### `reachCheck` and `jsonSchema` are exported

TypeScript. The library forms of `aontu reaches` and `aontu jsonschema`,
which `docs/reference-api.md` already named, are now exported from the
package beside `relationCheck`, `subsume` and the other verbs' engines.

### The documentation says what the code does

A sweep that ran both CLIs against the prose corrected the statements
that had drifted: counts (verbs, built-ins, spec rows, coverage
markers, use cases), paths and symbols that were renamed, the
language-server launch path in the editor guides, `close()` being
recursive in the explanation, `model get`/`why`/`set` spelled as the
verbs they are, one version series in the contributor guide, and the
register and ADR pins that named rows, codes or files that no longer
exist. No behaviour changed for it.

### A template's key is refused where it is missing (#287)

Both ports. A key a container template declares, and an element does
not supply, is now reported at that element: `x: [&: {k: string}]` with
`x: [{k: "a"}, {k: maybe($.gone)}]` is `mapval_no_gen` at `$.x.1.k`,
where TypeScript said `$.x.&.k` and Go `$.x.k`. The same holds for a
map template, for a key missing outright (`mapval_spread_required`,
which named `$`), and for a template's shared sub-map or sub-list.
Rows in `test/spec/maybe.tsv`.

### A maybe() inside a disjunction settles (#289)

TypeScript. A `maybe(...)` inside one alternative of a disjunction now
settles to absence as it does anywhere else, so the alternatives are
compared as they generate, as Go already did:
`[maybe($.gone), 1] | [1.0]` is `disjunct_no_gen`, and two identical
alternatives collapse instead of reporting `empty`. Two absences are
one member of a disjunction in both ports.

### The flake builds again (#207)

`flake.lock` is committed, pinning nixpkgs, and the package sets
`env.CGO_ENABLED`, which current nixpkgs requires. `nix build` produces
both binaries at the version `go/aontu.go` declares, with the vendor
hash already on `main`.

### Parse errors render like every other error (#50)

Both ports. A syntax error, a missing include and an include the trust
profile, the extension table or the module rules refuse are now written
by aontu's own renderer, the one every unification error already uses,
so the two ports print them byte for byte alike. A syntax error keeps
the parser's code in its marker (`[aontu/unexpected]`,
`[aontu/unprintable]`) and takes its hint from aontu's `syntax` entry;
a missing include takes the `multisource_not_found` hint. Three things
change on the way:

- Go's missing include was a bare `source not found:` line; it now has
  the marker, the hint and a frame at the `@`, as TypeScript's had.
- A frame names the file as a unification frame does, relative to the
  working directory, where TypeScript's parse frame printed the resolved
  absolute path. A conflict-marker frame now names the file in
  TypeScript too.
- A fault inside an included file is framed in that file in both ports.
  Go framed it at the `@` that included it.

The search-path list jsonic printed under a missing include is gone.
Full-message twins pin the shapes in `ts/test/error.test.ts` and
`go/hints_test.go`.

### An absent member drops under a container template (#200)

Both ports, by ADR-043. A `[&: T]` or `{&: T}` template now waits while
a member is a pending `maybe(...)`: when the member answers absence it
is dropped exactly as it is from a plain list, and when it answers a
value the template applies to it as to any member. `x: [&: string]`
with `x: ["a", maybe($.gone)]` generates `{"x":["a"]}` where it was
`listval_no_gen`, and the `[&: string|number]` form no longer refuses
with a different code in each port. A key a schema declares is still
`mapval_no_gen`. Rows in `test/spec/maybe.tsv`.

### A failed child stops at its cause (#233)

Both ports. A component function (`file`, `folder`, ...) handed a child
that already failed returns that failure instead of adding an
`invalid-arg` for it, so an `emit` that matches nothing inside `file()`
is one `emit_none` at the field, in both ports, exactly as it is without
the wrapper. The `divergent.tsv` entry is gone; rows in `gen-emit.tsv`.

### JSON Schema export drops what never generates (#279)

Both ports. A `type()`-marked map child and a `hide()`- or
`type()`-marked list element are dropped from the exported schema and
reported as a loss, as a hidden map child already was, so the schema no
longer requires entries the document never produces. An export anchored
inside a marked block (`--at` into a `type()`) still reads through it.
`jsonschema` spec rows can now carry `opts` (`at`) in the golden.

### A copy does not re-stamp a nested mark (#280)

Both ports. A reference or a reference spread that copies a map holding
an unresolved `hide(x)` or `type(x)` (one whose argument is
path-dependent, such as `key()`) now copies `x`, so the argument
re-resolves at the destination and the mark stays where it was written:
`t: { n: key(), h: hide(key()) }` with `c: $.t` gives `c` as
`{"h":"c","n":"c"}`. Pinned in `test/spec/marks.tsv`.

### Go reads YAML as TypeScript does (#304)

Go. The YAML reader moves to `tabnas/yaml/go` v0.5.9, the release
TypeScript has read with since 0.76.0, so a flow collection on the line
after its key loads in both ports, where Go refused it. Every `@tabnas`
package pinned in both ports now carries one version, and a Go test
fails when the two pins part.

### Four parity fixes (#281, #282, #283, #286)

Both ports now answer these identically:

- An unresolved `1|1.0` (and `1|0d1`, `{x:1}|{x:1.0}`, the list form) is
  refused with `disjunct_no_gen`: TypeScript's collapse of alternatives
  that generate the same digits now compares their kinds too.
- An ungenerated `any` field is reported at the field's path (`$.a`) in
  TypeScript, as it already was in Go.
- A key a type instance is missing is reported as `mapval_required` at
  the instance's path in Go, as it already was in TypeScript.
- Go's `compat_marks_changed` message names both mark records, as
  TypeScript's does, and subsume goldens now include each finding's
  message.

### An unfilled root is refused (#284)

Both ports. A document that is only `any` or `_` no longer generates
`null`: it is refused as `no_gen`, exit 1, exactly as an unfilled field
is refused as `mapval_no_gen`. Pinned by `test/spec/types.tsv`. The
same change corrects the reference on upper-case radix prefixes
(`0X1F` is 31), the grammar note on `a:6-2` (a string, not a parse
error), the stale "known limit" on `min(1024) & *8080`, and the rank
wording for `**`.

### The `.aon` extension is withdrawn (#251)

Both ports. **Breaking.** Only `.aontu` names a source file. An include
of a `.aon` file is refused by its extension (`include_extension`),
even under `--text-ext aon`. Every verb and the REPL's `:load` refuse a
`.aon` file argument before reading it, with exit 2.

### Closing is recursive, and a type is closed for its instances

Both ports. **Breaking.** `close(x)` now seals every map and list
beneath `x`, not only `x`: `close({x:{y:1}}) & {x:{z:2}}` is refused
(`closed`), and a child that resolves later inside a closed value (a
reference, a pending call) is closed when it does. `open(x)` lifts
the seal at every depth and holds the subtree open against a later
close from above, so `close({ x: open({...}) })` seals `x`'s parent
and not `x`. The bare seals `close()` and `open()` reach as deep.

A closed map with a spread stays an exhaustive set of keys sharing a
shape (`close({ &: T, a:{}, b:{} })` refuses every other key); a
closed list with a spread admits elements, since the spread declares
every element (`close([&: integer])` is a list of integers of any
length). JSON Schema export of a closed map with a spread is now
exact (`additionalProperties: false`, the shape already in every
named property) rather than a recorded loss.

A copy of a `type()`-marked value taken by reference is an instance,
and adds nothing at any depth (`T: type({x:1})` then `a: $.T & {y:2}`
is `closed`); the type's own statements still extend it. A type meant
to be extended by its instances says `type(open({...}))`, and
`open($.T)` lifts the seal on one instance; `copy()` clears any seal
along with the marks. The built-in
`aontu:system` shapes (`Port`, `Component`, `Service`) are open for
that reason. Pinned by `test/spec/seal.tsv`; the migration of the
use-case corpus is in this change.

### The type keywords: `any`, `map`, `list`, `path`, `constraint`

Both ports. **Breaking.** The types of the language are now all
spelled as keywords, and the lattice runs from `any` at the top to
`nil` at the bottom:

- `top` is renamed `any`. A bare `top` is now the string `"top"`.
- `map()` and `list()` are the keywords `map` and `list`; the calls
  are refused (`unknown_function`). As keys (`map: 1`) they are keys,
  and a reference can name such a key (`$.a.map`, `.path`).
- `path` is a keyword and its own kind, directly under `any` rather
  than under `string`: `string & path($.a)` is refused, and a schema
  that holds addresses says `path`. `path()` with no argument is the
  same kind. The string constraints (`re`, `len`, `neq`) still read a
  path's spelling, and a constraint remembers which kind it met.
- `constraint` is the type of constraints. It holds the constraints it
  meets (`constraint & integer & min(0)`) and refuses a concrete value
  whichever order the terms fold in (`constraint & min(3) & 5` is
  `constraint_kind`). A reference copies the held constraint without
  the type, so `types: type({ uint8: constraint & integer & min(0) &
  max(255) })` with `port: $.types.uint8 & 80` still applies.
- `length()` is renamed `len()`.

`aontu view lattice` draws the new lattice, with `map`, `list`, `path`
and `constraint` beside the scalar kinds. Pinned by
`test/spec/types.tsv`; the migration of the spec, use-case and model
corpus is in this change.

### `string` means a non-empty string; `empty()` admits `""`

Both ports. **Breaking.** `string & ""` is refused (`string_empty`),
and the new constraint `empty()` waives that: `string & empty() & ""`
is `""`. `empty()` only unifies with strings (`empty_domain`
otherwise). The requirement and the waiver are carried as flags that
every meet combines with OR and generation decides, so the answer does not
depend on which of them meets `""` first, across statements or through
references; a refused `""` is not pruned from a disjunction. JSON
Schema export says `minLength: 1` for `string` and not for
`string & empty()`.

### `close()` and `open()` with no argument

Both ports. `close() & {x:1} & {y:2}` closes the whole meet
(`close()` folds last in a conjunct), and `open() & close({x:1}) &
{y:2}` lifts the seal first. On a list, closing fixes the length: the
elements can still be narrowed, none can be added. A seal that meets
no map or list leaves the value as it is; unmet, it does not generate.

## 0.76.3 — 2026-11-09

A patch on 0.76.1 that changes one dependency. The work merged into
`main` since 0.76.0 is not in it.

### jostraca is a peer dependency

TypeScript. `jostraca`, the generator runtime `aontu render` hands its
component tree to, moves from an exact dependency, `0.39.0`, to a peer
dependency, `>=0.41.0`. A project that installs aontu beside the voxgig
toolchain (`sdkgen`, `apidef`, `docgen`), which all ask for `jostraca >=0.41.0`,
now gets one copy of jostraca where it got two, with aontu's own `0.39.0`
nested below it. npm 7 and later install a peer dependency that nothing
else provides, so a project with aontu alone still gets jostraca.

`aontu render --format json` names its file lists, as the Go port does,
so its report is the same as 0.76.1's. jostraca 0.41 returns a list of
its own, `unmerged`, which a render, never merging, leaves empty.

The Go module is unchanged: it requires `jostraca/go` v0.39.0 as a
minimum, and a build that requires a later version already gets that
one. Its version moves to 0.76.3 to keep the series together.

## 0.76.1 — 2026-10-21

A patch on 0.76.0 that carries one fix. The work merged into `main`
since 0.76.0 is not in it.

### A value a default has met outlives a stronger default

Both ports (#431). Two scalar defaults now meet as the two
disjunctions they stand for (ADR-011, `*x` is `x | super(x)`): each
stands only where the other's override space admits it, and whichever
stands keeps both gates. A value or a bound one default had already
met was dropped when a default of a lower rank arrived, so the answer
hung on the order the statements were written in, and a concrete value
could lose to a default.

- `**true | boolean` from a spread, then `true`, then `*false |
  boolean` generated `false`. It generates `true`, as the other orders
  already did, and so do numbers, strings, a reference, and defaults
  written with no alternative.
- A bound the losing default had met was dropped too: `a: x: *1`,
  `a: x: min(1)`, `a: x: *1`, `a: x: 0` generated `0`, and refuses as
  `empty` now. Where a bound rules the stronger default out, the
  weaker stands in its place: `a: x: **1`, `a: x: min(1)`, `a: x: *0`
  generates `1`.
- A bound a spread puts on a default stays in its gate, so a value
  outside the bound refuses as `empty`, as the default met with the
  bound directly always did, where it reported `constraint`. Use case
  18's `dev-zero` check expects `[aontu/empty]` accordingly.
- Two defaults of one rank no longer clash where a value already met
  rules one of them out: `*true`, `true`, `*false` generates `true`.
- Two defaults whose types share nothing refuse as `empty` at any
  rank, as a default and a value of another kind already did
  (ADR-011): `**1` beside `*"a"` answered `"a"`, which `**1` does not
  admit. Two such defaults of one rank report `empty` where they
  reported `pref_rank_clash`; the class, `conflict`, is unchanged.
- Map and list defaults meet as before.
- `test/spec/defaults.tsv` gains sixteen rows, for the rule and for
  map and list defaults keeping their arbitration, and the new
  `test/spec/defaults-order.tsv` writes eight families of statements
  in every order, 100 rows, of which the unfixed engines failed 32.
  The `include-in-place` rows of `test/spec/file.tsv` read the include
  order from the canon, since what generates no longer depends on it.
- Still open, on #431: a bound met only after two defaults of
  different ranks have met cannot promote the weaker one, which the
  stronger has already displaced, so `a: **1`, `a: *0`, `a: min(1)` is
  incomplete where the meet of the two disjunctions generates `1`; and
  two defaults of one rank that meet before the value clash, where
  the value would have decided between them.

## 0.76.0 — 2026-09-24

### `@tabnas/yaml` moves to 0.5.9

TypeScript. The YAML reader moves from 0.5.8 to 0.5.9, which reads a
flow collection written on the line after its key, as in `required:`
followed by `[a, b, c]`: valid YAML 1.2 that 0.5.8 refused.

### A nameless `file` is refused wherever it sits in the tree

Both ports. `render` refused a `File` with no `name` only at the root
of the tree, so a hand-written one nested inside a project reached the
runtime, where the two ports parted: TypeScript wrote a file called
`undefined`, and Go failed the run on an I/O error at exit 2. The guard
now walks the whole tree, for `render` and `--check` alike, and refuses
the first nameless `File` as a document error at exit 4, naming its
path: `the file at $.out.children.0 has no name`.

That closes the last gap in #241, whose entry leaves
`test/spec/divergent.tsv`. The render matrix case
`a-nameless-file-anywhere-in-the-tree-is-a-document-error` holds both
ports to it.

## 0.75.0 — 2026-09-24

### jostraca moves to 0.39.0, and the ports agree on `exclude`

`jostraca`, the generator runtime `aontu render` writes through, moves
from 0.38.0 to 0.39.0 in both ports, pinned in `ts/package.json` and
`go/go.mod` as before. Nothing else moves with it.

**`render --check` honours `exclude` by path in Go too.** jostraca
0.39.0 teaches its Go runtime the path forms of `file`'s `exclude`, a
string or a list naming the file's component path, which only the
TypeScript runtime had honoured. The Go CLI's `--check` still skipped
the boolean form alone, so on the new runtime it reported drift at a
file its own `render` leaves alone. It now reads `exclude` as the
TypeScript CLI does, and the two ports answer alike for every form.
That closes the first gap in #241, whose entry leaves
`test/spec/divergent.tsv`, and the render matrix gains
`an-exclude-names-the-component-path` to hold both ports to it.

A `file` node with no props is still divergent: TypeScript writes a
file named `undefined` and Go refuses the run. It stays in the ledger
under #241.

### `render --check` holds a file inside an excluded one on its own terms

Two defects in how `--check` finds what `render` skips, in both ports,
found in review. An excluded `File` was renamed and not walked, so a
`File` inside it was held to the generator's bytes even where its own
`exclude` kept it, and `--check` reported drift that `render` would not
make. And the rename's name was fixed, so a tree with a file of that
name beside an excluded one claimed one path twice, and `--check`
exited 2 where `render` succeeded. The check now walks an excluded
file's children under the name it really has, and lengthens the
rename's name until no `name` in the tree contains it. Two render
matrix cases hold both ports to it.

## 0.74.0 — 2026-09-24

### The `@tabnas` stack moves to its latest release, in both ports

The packages both ports use move to their latest published versions,
pinned exactly and identically in `ts/package.json` and `go/go.mod`:
`parser` 0.12.2, `jsonic` 0.7.1, `abnf` 0.4.15, `bnf` 0.1.19, `expr`
0.5.10, `path` 0.3.8, `multisource` 0.5.8, `directive` 0.5.8, `json`
0.5.10, `json5` 0.5.8, `jsonc` 0.5.7, `ini` 0.5.9, `toml` 0.5.8 and
`yaml` 0.5.8. TypeScript's own `debug` moves to 0.3.8 and `railroad`,
which draws the figures, to 0.3.7; Go's `hoover`, which arrives through
`ini`, to 0.3.9. `jsonic` had drifted apart in the two ports, 0.6.2 in
TypeScript against 0.6.6 in Go, and is one version again.

The shared spec passes unchanged in both ports. Two lines of Go follow
the parser's breaking changes, and neither reaches the language: a
comment definition's `Line` is a `*bool` from 0.12.0, and a token's
position sits in the `Site` it embeds from 0.10.0. The playground
bundle is rebuilt against the new stack, and `go/vendorhash.txt` moves
with `go.sum`.

## 0.73.0 — 2026-09-22

### An aontu source file is named `.aontu`, and nothing else

**BREAKING: a project whose documents end `.aon` stops resolving.** The
fix is a rename, and it is the whole migration: a bare `@"foo"` no
longer completes to `foo.aon`, an explicit `@"./foo.aon"` refuses as
`include_extension`, and `aontu fmt` declines the file as not being
aontu source.

**Two spellings for one thing was a decision nobody took.** `.aon` and
`.aontu` both resolved to the `source` kind in both ports, both were
tried when completing a bare reference, both were admitted into a
published archive, both were bound by the editor plugins, and `aon` was
an alias of the `aontu` grammar. The reference pages used one as the
fence tag and the teaching pages the other. [ADR-042](ADR.md) chooses:
`.aontu`, everywhere. The extension tables hold one entry, the internal
kind tag matches the extension rather than abbreviating it, 492 files
were renamed, and the `aon` grammar alias is withdrawn.

**A stranded project is named rather than guessed at.** `packageSelf`
answers with an *empty* record when it finds no package file, so a
project still on `pkg.aon` reaches every verb looking like a package
with no declarations and no lock — `pkg verify` would report `ok` over
it, and `sync` would write a lockfile with every pin dropped. The
migration notice that already named the pre-`pkg` layout now names this
generation too, as a separate finding: that one renames a block inside
the file, this one renames the file.

**First-seen records are read under both spellings, and this is the one
place the old one is admitted.** `seen/<package>/<version>` is the
evidence `list_rollback` is computed from. Reading only the new suffix
would discard every version a previous release observed, and a
repository could then shorten a version list undetected until the
history rebuilt itself. Both are read and neither is overwritten — a
second write would re-date an old version to today — while new records
carry the one extension. It is admitted as a fact recorded, never as a
document to evaluate.

**An archive re-pins; its meaning does not.** An archive digest covers
file names, so renaming a package's entry moves `archive` while `canon`
stays. That is the pair of pins in ADR-039 behaving as designed.

### `aontu fmt` gives a trailing comment two spaces

A comment that ends a line of code now sits **two spaces** behind it,
normalised from whatever the author left, because one space lets the
`#` read as part of the value. The rule is a property of the writer
rather than a decision repeated at each site, so it reaches every
position: the block opener, a comment after a colon, one after an
operator whose value continues on the next line, and one among a call's
arguments. A comment alone on its line keeps its indent. Trailing
comments are still never aligned into a column.

`README.md` now covers the formatter — what it does, the rules it
applies, a worked example, and the programmatic API in both ports —
where it had named `fmt` in a list of verbs and said nothing else.
`docs/reference-api.md` gains the `template` option both ports accept
and the reference had omitted.


## 0.72.0 — 2026-09-21

### The error reference counts the registry, and a test keeps it counting

**The published reference disagreed with itself.**
`docs/reference-errors.md` said the registry holds 168 codes.
`test/spec/errcodes.tsv` holds 172, and the class table beside the
sentence summed to 169 — agreeing with neither. Four codes landed for
0.69.0, `alias_budget`, `export_arg`, `reserved_key` and
`import_not_exported`, and only the `budget` row moved with them:
`parse` stayed at 51 where it is 53, `reference` at 26 where it is 27,
and both totals written out in prose at 168.

**The hint-text sentence was re-checked rather than renumbered.**
`aontu explain --list` prints 172 codes and marks none `(no text)`, so
"All 172 codes have hint text" is true at the corrected figure rather
than merely consistent with it.

**Nothing was re-measuring the summary numbers, and now something is.**
The catalogue check proves the page lists every registered code and only
those, which is why the rows themselves were right; it says nothing
about the class table or the totals, so those were written by hand with
no gate under them. A new check counts `errcodes.tsv` by class, compares
the table row by row, and compares both prose totals to the registry
size. It covers the class count too — that one is spelled as a word, so
it compares the written word to the word for what the registry holds,
rather than reusing the digit parser beside it.

Both halves were proved to fail before they were kept: the pre-fix
numbers fail on `the class table must count the registry`, and `eight`
in place of `seven` on `the stated class count must count the registry`.

Nothing about the engine changed in this release. The correction reaches
[aontu.dev](https://aontu.dev) through the site's documentation sync.


## 0.71.0 — 2026-09-21

### An alias key names a value and keeps the field

**`%name: value` declares the alias and emits the key without its
sigil.** It is shorthand for `name: %name = value`. The colon form was
refused outright until now, with the code `alias_colon`, on the
argument that `=` declares and a colon was a mistake worth pointing at.
It now serves the case the `=` form cannot: a value that is both data
in the document and a name to reuse, which until now had to be declared
at the root and then written again under the key that wanted it.

```aon
%limits: { cpu: 1 }

web: %limits
api: %limits
```

```json
{"api":{"cpu":1},"limits":{"cpu":1},"web":{"cpu":1}}
```

**It works wherever a map key sits** — at the root, inside a nested
map, and in a list element — because the name binds to the file rather
than to the place it was written, which 0.69.0 settled. Two
declarations of one name in two different maps unify, as two at the
root always did.

**The name holds what was written, not what the field becomes.** The
declaration captures its own value, and later unification against the
key grows the field and leaves the name alone:

```aon
%a: { x: 1 }
a: { y: 2 }
b: %a
```

```json
{"a":{"x":1,"y":2},"b":{"x":1}}
```

**A quoted key is untouched.** `"%a": 1` generates `{"%a":1}`, an
ordinary key that has a sigil in its name.

**Declarations still need a map at the root.** A root list holding one
is refused with `alias_not_toplevel`, in either spelling; wrap the list
in a field. That code's wording widened to cover the new case, and
`alias_colon` stays reserved rather than reused or renamed, because
error codes are append-only. Its hint now points at both spellings.

The rule is pinned by `test/spec/alias.tsv`, at 164 rows, and by five
formatter rows in `test/spec/fmt.tsv`, every expectation taken from
both engines agreeing.

### The alias reference documents the value prefix and the budget

**`x: %a = 1` was undocumented while the engine pointed at it.** The
`alias_not_toplevel` hint told a refused reader to write the
declaration as a value prefix, a form the reference never described, so
the reader was turned away and sent nowhere. It is documented now, with
the reason both forms exist: a key leaves a field behind, a prefix
leaves the document as it was.

**`alias_budget` had no conceptual home.** `reference-errors.md` linked
the code back to a section that described no bound at all. That section
now carries it: expansion is counted before evaluation and refused over
`trust.budget.alias`, and it terminates whatever the budget, because an
alias takes no parameters, a cycle is refused, and a file declares
finitely many names. The bound is about size alone.

### The playground carries an alias example

Six examples shipped with no alias among them, for the feature 0.68.0,
0.69.0 and this release have all been about. The seventh is one: two names
declared, reused across two services, the `{ %host %port }` shorthand,
and the erasure. `web/build/smoke.mjs` holds every example verbatim and
drives it, so the one that drifts is the one missing from that list;
the new example's checks prove what it claims rather than restating it
— no alias key survives the output, and the document hashes identically
to its longhand twin.


## 0.70.0 — 2026-09-19

### The npm package and the Go module share one version number

Policy, recorded as [ADR-041](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-041--the-npm-package-and-the-go-module-share-one-version-series). They were versioned
independently until now — npm had reached 0.69.0 while
the module was on 0.1.27 — and the two numbers were a standing tax on every
bug report, which had to say which of them it meant. From this release
there is one number: `aontu@0.70.0` on npm, `go/v0.70.0` on the module, and
`aontu.version` the same string whichever port answers.

The merge is at major 0 on purpose, because that is where it is free. Go
requires the major version in the module path from v2 on, so
`module github.com/aontu-lang/aontu/go` is still the correct path and no
import changes. What the shared series does is bring that constraint
forward: npm's number is now the module's number, so **the release that
takes this project to 2.0.0 is the release that rewrites every consumer's
Go import path.** `make check-go-major` refuses the combination rather than
letting it reach a tag, and `make publish` now refuses a `V` and `GOV` that
disagree, so the series cannot drift apart again unnoticed.

Nothing about the engine changed in this release. The Go module skips from
0.1.27 to 0.70.0, which is a forward jump `proxy.golang.org` treats as any
other; the 0.1.x series is closed.


## Go 0.1.27 — 2026-09-18 · TypeScript 0.69.0

### An alias belongs to the file that declares it

**An include carries a file's values across the boundary and never its
names.** Until now an alias was document-global: `%t` declared in the
including file was visible inside the file it included, an alias
declared in an included file was visible to the includer, and two files
that happened to use one name for two things merged silently wherever
their bodies unified. All three are closed. A reference resolves where
it was **written** rather than where it lands, so a spread template
written in one file still names its own file's declaration when it is
instantiated against another file's data.

**A name crosses where both files say so.** The declaring file
publishes with `export`, and the using file asks by name with a
destructure on the left of an include:

```
# types.aon
%uint8 = integer & min(0) & max(255)

export({ %uint8 })

defaults: retries: 3
```

```
# main.aon
{ %uint8 } = @"./types.aon"

level: %uint8
level: 200
```

```json
{"defaults":{"retries":3},"level":200}
```

`export` is self-erasing: a file generates the same document with it as
without it. The destructure is additive: `f.aon`'s values land exactly
as `@"./f.aon"` places them, and the names asked for bind beside them.
`{%}` takes every name the other file exports, and only those.

**Rename what you take with `%local: %remote`.** Both sides carry the
sigil, because both are names. Two files publishing one name is the case
it answers, and nothing else does:

```
{ %port: %uint8 } = @"./types.aon"

listen: %port
listen: 200
```

`export` does not rename: the publishing file names what it has, the
taking file renames what it takes.

**A destructure may sit under a key.** The values land where the head
stands and the name still binds in the file, so a document can mount a
file at a path and take from it in the same line:

```
svc: { %uint8 } = @"./types.aon"

level: %uint8
level: 200
```

```json
{"level":200,"svc":{"defaults":{"retries":3}}}
```

The other file's own declarations come up to the document root with its
values, so a file that uses the name it publishes can be mounted too. A
plain value include of a file that declares aliases stays refused: the
destructure is where a file says it is taking names.

A wrapped root publishes too: `open(...)` and `copy(...)` hold the
document as their one argument, so such a file publishes what its map
declares. The one limit is that the wrapper's argument may not itself
use the name the file publishes.

### A set of names is the map that binds them

`{ %a %b }` in value position stands for `{ a: %a, b: %b }`: key
without the sigil, value with it. The sigil keeps the sugar
unambiguous, so `{ a, b }` stays the parse error it has always been,
and the set may separate its names with a comma or with space.

```
%kind = "user"
%limit = 10

defaults: { %kind %limit }
```

```json
{"defaults":{"kind":"user","limit":10}}
```

Canon expands it, so a document written short and the same document
written long are one `aon1-` digest. A rename needs no shorthand:
`a: %b` already spells one.

### The engine's key namespace is reserved

A document's key order, its spreads, its optional keys and its alias
declarations are held under keys beginning `\u0000aontu_`. A source key
written there is refused as `reserved_key` (class `parse`), in both
implementations. The prefix begins with a NUL, so only an escape can
spell it and no ordinary key needs it.

This closes a difference between the two: `"\u0000aontu_x": 1`
generated in TypeScript and raised `internal` in Go, an engine-bug code
shown for a key the reader had written. It also makes `"___merge"` an
ordinary key again — it had crashed the TypeScript engine.

Two codes are new. `export_arg` (class `parse`) refuses an argument
that is not a set of alias names — a key, a bare alias, or the `{%}`
wildcard, which belongs on the taking side. `import_not_exported`
(class `reference`) refuses a name the other file does not publish, and
names it.

**This is a breaking change for a document that read a name across an
include.** The built-in `aontu:profile` vocabulary is the case in the
repository: it now publishes `%profile` and `%comment`, and a document
that wants them writes `{ %profile } = @"aontu:profile"`. The hash of
such a document is unchanged, because the destructure places what the
include placed.

### A finding names where a value entered, not only where it is written

A value that arrives through an alias has two places: where the source
writes it, and where the document asks for it. A finding named only the
first, leaving the reader to find the reference by hand, and the
reference is the line they have to change as often as not. A third
frame now names it:

```
 Cannot unify value: 1 with value: 2
  --> conflict.aon:1:6
  1 | %p = 1
           ^ value was: 1

 Value arrived through %p
  --> conflict.aon:2:4
  2 | a: %p
         ^ used %p here
```

The frame appears only where a name carried the value. A value that
arrives by an ordinary path reference has no name to blame, so a
finding adds none. The use travels on the resolved clone, so the frame
points at the file the reference was written in even when that is not
the file the declaration is in.

### Alias expansion is charged before it runs

Expansion terminates — an alias takes no parameters, a cycle is
refused, and a file declares finitely many names — but a name that
names names expands to the product of what they hold. Twenty shallow
declarations reach a million nodes, so `%a20 = [%a19, %a19]` is a
document that fits on a screen and does not fit in memory.

The expanded size is now counted before evaluation and refused over
`trust.budget.alias`, default a million nodes, with the new code
`alias_budget` (class `budget`). The budget is about SIZE: raising it
is the repair where the document is trusted and the machine can hold
the result.

It is charged at the one seam every entry reaches, so a language server
refuses such a document as the CLI does rather than re-expanding it on
each keystroke.

### Four alias refusals said different things in the two ports

A spec row asserts an error code, or one line of a message. The text
either side of that line had never been compared between the ports, and
four refusals differed there.

Three were the Go port trailing the canonical one. `alias_not_toplevel`
carried the hint from before the value prefix landed, so the port that
refused a nested declaration did not name the form that works in that
position. `alias_budget` named `nil` as the value it had charged, rather
than the document. And the frame that names where a value entered
omitted the `<no-file>` fallback every other frame carries, so a
document read from standard input pointed at `--> :2:4`.

The fourth was in both ports. An alias key carries the scope of the file
that declared it, so that two files may use one name for two things;
that scope is bookkeeping, and a reader is never shown it. A recursion
residual spelled its target raw, and so showed it:

```
%a = %a
x: %a
```

The refusal read `Cannot recurse value: $.%a@#1` in Go, and in
TypeScript named the absolute path of the file on the machine that ran
it. Both now read `Cannot recurse value: $.%a`, which is what the
source says.

Every verdict, every code and every generated document already agreed,
and still do; what changed is what the two ports print.


## Go 0.1.26 — 2026-09-18 · TypeScript 0.68.0

### An alias may be declared as a value prefix, and its name may take a hyphen

**`%name = ` in front of any value is now a declaration.** To the right
of a colon, or as a list element, the prefix leaves the value alone and
declares the name at the document root, as if it had been written there:

```
main: kit: type: field: args: %field-args = { kind: string }
other: &: %field-args
```

The rule for a declaration written as a **key** is unchanged. `x: {%a =
1}` is still `alias_not_toplevel`, and for the reason it always was: a
key declaration nested under `x` names nothing a reference can reach,
because `%a` resolves from the root. A value prefix names the thing it
is written on and binds at the root, so neither half of that argument
applies to it. What it buys is that a shape can be named where it is
used, instead of being lifted away from its use to satisfy the position
rule.

Two declarations of one name unify, whichever form each was written in
and wherever each sat — the redeclaration rule, with nothing added. The
root entry is a copy pathed at its name, because the value is also still
in the tree at its own path and a reference instantiates its target by
reading that path.

**A name may take a hyphen between segments**, as every other name aontu
has does: map keys bare and quoted, string values, path references, keys
inside a `&` rule and inside `type()`. Not at either end, where `-` is
the negation prefix, so `%a-` reads as `%a` minus nothing.

Both ports. Rows: `alias-value-position`, `alias-value-position-deep`,
`alias-value-position-in-list`, `alias-value-position-redeclare`,
`alias-name-hyphen`. The design note is
`sketch/ALIASES.0.md`, section *A declaration may also prefix a
value*.

### Every registered error code explains itself, and `explain` takes the code as it is printed

**The repair loop `aontu help tasks` prescribes — "read the code in the
brackets, then look it up" — did not work as written.** An error report
carries two bracketed spans, `[conflict]` and `[aontu/constraint]`, and
the one that is actually a code was the one `aontu explain` refused. It
now takes either spelling and answers under the registered one, so the
span a reader copies out of a report resolves. An unknown code still
exits 2, naming the registered form rather than echoing the prefix.

**Every code in the registry now carries explanation text.** Twenty-nine
of the 168 had none, and they were not spread evenly: the whole `compat`
class was empty, which is the class a blocked release surfaces, so
`aontu explain compat_required_added` answered nothing at the moment a
reader most needed it. The `parse`, `reference` and `internal` gaps went
with it. The text is byte-identical in both ports, and a gate in each
suite fails when a code is registered without any, so the registry
cannot regrow a bare code silently.

Two consequences beyond the verb. A finding reporting one of these codes
now carries the text inline as its `hint`, so the machine-readable path
gained it too. And `aontu help codes` — the topic named for error codes
— now points at `aontu explain` and says which bracketed span is the
code, which it never did.

The listing still marks a code carrying no text `(no text)` and flags it
`explained: false` in JSON: the registry is append-only, so the arms are
kept even though the gate holds them off every real listing.

## Go 0.1.25 — 2026-09-17 · TypeScript 0.67.0

### The trust cases cover every verb, and derive which those are

**"Every verb honours the capability" was a hand-written list of
thirteen, against a CLI of twenty-eight.** Three cases in
`ts/test/trust.test.ts` and their Go twins named their verbs inline, so
the claim in each name was an aspiration and nothing could tell when a
verb was added without one. The verbs they missed were not obscure:
`trace`, `render`, `fmt`, `template` and `allow` all change their
answer under `--trust none`, and so do `sync` and `pkg`.

All three now read the CLI's own `KNOWN_VERBS` and assert a
**partition** of it: a verb refuses the flags (`help`, `explain`,
`init`, `lsp` and `mcp`, the set the help's own clause is held to), or
has nothing for them to confine, or is exercised — and the exercised
set is collected from the invocations as they run, so it cannot drift
from what was actually asserted. A verb added without a case fails.

Two findings came out of building it, both measured against the built
binaries rather than read off the plumbing. **`fmt` and `template`
confine the `--profile` document**, not the file they rewrite, which is
the only document either evaluates. And **an include in `pkg.aon` is
not resolved at all** — a nonexistent one raises nothing — so what the
package verbs confine is a *module's* own document: the case now
vendors a dependency whose main document carries the escape, and `sync`
and `pkg tidy` answer `verdict: ok` with a pin under the default and
`does not evaluate on its own` under `--trust none`.

Five verbs stay out, with the reason in the test rather than left to
inference: `why` and `remove` answer from the manifest and evaluate no
document, and `add`, `get` and `publish` refuse before any module is
read, so confining one needs the served registry `pkgnet.test.ts`
builds.

`every-verb-refuses-a-bad-spelling` needs no list at all: the flags are
stripped before a verb parses its tail, so every verb answers the usage
error with no arguments, and the case now sweeps the whole set.

The names stay as they are, because they are now true of what the tests
prove. Both partitions were confirmed to fail with a single verb's
assertion removed, naming that verb.

### An empty include root denies, and the MCP server refuses one

**`aontu mcp --root ""` served the working directory.** The server's
`--root` took an empty argument where the two trust flags now refuse
one, so a wrapper interpolating an unset variable started a server that
read `<name>Path` arguments and resolved `@"..."` includes below the
process directory, where a server started with no `--root` refuses path
arguments outright. An empty argument is now the same usage error.

**The TypeScript library's `{ include: { root: '' } }` confined to the
process directory.** `path.resolve('')` answers the working directory,
so a host that passed an empty root got a confinement nothing named
instead of a refusal. An empty root now denies every include, which is
how both language servers already read one, and the denial names the
capability `none` rather than a directory. Go needs no change here: its
`TrustOptions.IncludeRoot` is a flat string whose zero value is an
absent root, so there is no way to spell "a root, and it is empty";
`docs/trust.md` and the API reference now say that.

Pinned by `an-empty-root-denies-every-include` and a row in
`server-startup-arguments`, both confirmed to fail with the fixes
reverted.

### Two defects the help-text sweep turned up, in both ports

**`--include-root ""` was accepted, and the two ports confined
differently.** The long form refuses an empty directory (`--trust
root:` is a usage error, exit 2) while the shorthand took one and
confined silently: to the WORKING directory in TypeScript, and to the
DOCUMENT's own directory in Go. So a script interpolating an unset
variable was rooted somewhere it never named, at a different place in
each port. An empty argument is now the same usage error as the long
form, on the bare road and on every verb road, in both ports.

**`aontu model --trust none get $.a doc.aon` exited 2.** Every other
verb takes the global flags anywhere in its argument tail, which is
what the trust contract says; `model` dispatched on its first argument
before anything stripped them, so a flag ahead of the subcommand was
answered with "model needs get, why or set". `runModel` now finds the
subcommand past any global flag and past that flag's VALUE (in
`--text-ext get` the `get` is the extension list), and hands the rest
to the subcommand's own runner, which parses the flags as it always
did. `model get --trust none` and `model --trust none get` now answer
identically, and so do the two ports, checked byte for byte on six
edge cases including two flags before the subcommand.

Pinned by `include-root-refuses-an-empty-directory` and
`model-takes-the-capability-before-its-subcommand`, with Go twins; all
four were confirmed to fail with the fix reverted.

### `aontu --help` says which verbs take the global options

`--trust`, `--include-root` and `--text-ext` were advertised as taken by
"every verb", and five verbs do not take them. Measured by running
every verb of both built binaries with a bad value, so that a verb
which TAKES the flag answers about the value rather than the flag:

- Every other verb takes all three, and so does the bare entry
  point: 23 of the 28 verbs the npm build knows, and 22 of the 27
  the Go build knows, which has no `allow`.
- `help`, `explain` and `init` read no document and refuse them by
  name, exit 2.
- `lsp` takes no arguments at all and refuses everything, including
  these, exit 2. It is the one a name-keyed probe misses, because its
  refusal names no option.
- `mcp` refuses them in the npm build and confines with `--root`
  instead; the Go build ships no server.
- `fmt` takes all three, and they govern the document it EVALUATES,
  which is the one `--profile` names rather than the one it formats:
  `--trust none` beside a profile that includes a file refuses with
  `include_denied`. The API reference said the verb takes no `--trust`.
- `sync`, `add`, `get` and `remove` take them and then refuse a `root`
  capability, because a confined run cannot reach the package cache
  they write.

Three neighbours in the same Options block were wrong for the same
reason and are measured now too. `system` is not the default: unset,
both ports behave as `system` AND the bare command warns for an
include that leaves the entry root, which passing `system` silences.
`--format` is taken by every verb that answers a report, and
`template`, `agentsmd`, `fmt`, `init` and `lsp` answer none. `-c` is
the bare command's and `model get`'s, and every other verb refuses it.
`--text-ext` accepts a leading dot, which the text said to omit.

The same overstatement stood in four published pages and a decision
record: the trust contract, the API reference, the language reference,
the agent reference and ADR-012's text amendment. Each names the
exceptions now, and the API reference links each one to its section.

**The claim is gated in both ports, as a partition rather than a
list.** `the-help-names-every-verb-that-refuses-the-capability` walks
each CLI's own verb list, runs every verb, reads which bucket its
refusal puts it in, and requires the help's exception clause to name
exactly the refusers. A verb added without classifying it fails, and
so does an exception list that goes stale, in either direction. The Go
twin is `TestTrustHelpNamesEveryVerbThatRefusesTheCapability`. Both
were confirmed to fail with `lsp` removed from the clause.

### `aontu render --check` answers what `render` answers

`--check` reported drift for a file the write path skips, so a project
that marks a file `exclude` so a person can own it got a red build the
first time that person edited it. It now reports no difference for a
file `render` leaves alone, for its bytes and for its permission bits
alike. A file that is not there yet is still `missing`, because
`exclude` is consulted only when the target exists and `render` writes
an absent one.

Both implementations. Each honours what its own runtime honours, which
is `exclude: true` in both and a path or a list of paths in the
TypeScript runtime only: `test/spec/divergent.tsv` carries that pair,
and the tree's own surface is checked twice and differenced rather than
walked to disk by aontu. Fixes #238.

### A finding's class is its code's class

`invalid-arg` is registered `conflict` and `aontu explain` says so, but
a report minted for a document that does not stand up said
`"class": "reference"`, because the builder that carried the engine's
code hardcoded the class of the query's own failures. Five surfaces
carried that defect: `model get`, `model why`, `allow`, `view --views`
and `view` sets, plus `hash` and `agentsmd` in text form and the
library's `diff`. Each now takes the class from the registry row, as
`aontu explain` and the bare entry point already did.

Three defects in the same builders went with it. The message was the
whole rendered error, with source frames, where every other path and
`docs/reference-errors.md` say it is the one-line headline. It was
EMPTY on three of those surfaces, because a nil minted while
generating carries no message until it is materialised. And it carried
terminal colour escapes inside a JSON string, which no consumer of a
machine-readable report asked for.

Both implementations, pinned by rows in `test/spec/query.tsv`,
`test/spec/why.tsv`, `test/spec/view.tsv` and `test/spec/views.tsv`
that both suites run. Fixes #239.

### The coverage gate keyed functions by a name that moves

**An uncovered function could pass the ADR-002 gate** (TypeScript).
`ts/test/covcheck.js` unions the runs `covrun.js` makes, and it unioned
their function records by name. `anonymous_N` is not a name: it numbers
the anonymous functions of the run's own list for a file, so a function
that run never reported renumbers every later one, and the same file came
back with 118 function records in one run and 71 in another. A function
nothing covered was cleared whenever a covered function carried its
number in one of the three runs, and failed the gate when none did, which
is the intermittent failure `src/pkg-net.ts` produced twice. Functions now
pair with their counts inside one report, where the name does identify
them, and union per line under the rule the branch arms already use: a
run vouches for a line only when it reports at least as many entries
there as any other run and every one of them is covered.

**The gap it hid was a parity gap** (TypeScript). The comparator that
orders a package's retractions runs only when two of them accumulate for
one package. `TestPkgOutdatedListsMovesAndRetractions` publishes that in
Go and asserts the advisory ends with three entries; the TypeScript twin
stopped short of it, and now carries the same case.

### A file the runtime declines to touch is named as skipped

**A protected file read as if nothing had happened** (both ports). A copy
on disk carrying the generator runtime's `JOSTRACA_PROTECT` marker is
left as it is, so a hand edit survives the next run. The runtime's groups
say what was DONE to a file, and nothing was done to this one, so it
appeared in none of them and the report was silent about a file it had
deliberately skipped. The runtime records it either way, under
`.jostraca/`, so `aontu render` now reads its own run's record and
reports `skipped: <path>` in text, or a `skipped` group in JSON. Entries
earlier runs left behind are not counted. `--check` still calls it
`content` drift: the bytes differ from what the generator answers.

### `aontu render` is held to one set of expectations in both ports

**The verb had twin test files and no contract between them.** A shared
spec row carries what an engine answers, so a verb that writes files had
nowhere to record what both ports must print; the two suites agreed only
because they were written side by side.
[`test/render/cases.json`](test/render/cases.json) is that contract now,
read by `ts/test/render-matrix.test.ts` and
`go/cmd/aontu/render_matrix_test.go`. Each case writes its files into a
fresh directory, walks its steps, and holds the exit code, both streams
and the resulting bytes. Changing one port's message or exit code fails
the other port's suite. Two behaviours stay with the twins: an I/O
refusal, whose prose each generator runtime writes for itself, and the
drift of a file mode, which no runner sets portably.

**Two behaviours nothing exercised** (both ports). A second run over a
generator's own output reports every file unchanged and writes nothing,
which is the regenerate loop and was asserted nowhere. An edit the
generator runtime protects survives the next run, which is the promise
the code-generation how-to makes and no test made it keep. Both are
matrix cases, so both ports answer them identically.

### The tutorials are a set, and the language reference defines its own nodes

**`docs/tutorial.md` was one 758-line walkthrough.** It is now the index
of four, and the walkthrough moved to `docs/tutorial-config.md`
unchanged. The index kept the old filename because the site serves it at
`/docs/tutorial`, which is where a reader arrives. Two of the four are
new, and each teaches something the set could not reach before:
`docs/tutorial-package.md` publishes a schema into a directory, acquires
it from a second project and shows the pin refusing a change to what the
package means, all offline; `docs/tutorial-generate.md` computes a file
tree from a model of a client's routes and stops at the tree, which is
where the engine's job ends. Every transcript in both is executed by the
documentation gate, so the output beside a command is what the engine
printed.

**Ten built-ins were defined as "A Jostraca `<X>` component",** which
asks a reader who has aontu and not that runtime to decode a definition
through a third party's class names. Each now says what the node is in
the component tree and what it means for the output, and links the tree
once; the one sentence that names a runtime sits in the generation
section, in the pattern the code-generation how-to already used.

### Six supplemental reference sections

The language reference stays one file and keeps every section it has.
Six pages sit beside it, each a surface that cuts across it rather
than a chapter taken out of it, and none of them reproduces its prose.

`docs/reference-generation.md` is the component tree: the ten
components as one table of node name, shorthand prop, admitted children
and props; a section each for what they refuse and what a runtime
writes; the rules that decide where files land; the trace report's
columns; and the ordering rules. `docs/reference-functions.md` is the
call surface of all 64 built-ins: arity, argument modes, accepted kinds
and result words, as one alphabetical table and as slices by result
word, by rest slot and by mode. `docs/reference-errors.md` is the error
registry: every registered code by class, each with the version it was
registered at and a line saying what raises it, plus the report shape
and the exit codes.

`docs/reference-packages.md` is the package system's artefacts: every
file it keeps with who writes it and whether it is committed, every
field `pkg.aon` declares with its default, the path and version rules
with the reserved names spelled out, the caps as numbers, the archive
allowlist enumerated, and all thirty refusal codes with the step each
is raised at. `docs/reference-grammar.md` is the published grammar as a
set of rules: the four files and what each is for, all thirty-three
rules in file order, the two notation choices, every ordering the
grammar depends on, the spellings the parser accepts beyond it with
what each means, the lexical sets, and the seven checks that hold the
files to the engine. `docs/reference-agents.md` is the surface a
machine reads a model through: the eleven doors with what each answers,
the block every JSON answer opens with and the three shapes that follow
it, the six things none of them does, the include posture each takes by
default, the teaching topics, and which implementation carries which
door.

Each is gated against the registry it tabulates. The call surface must
list every declared built-in once and in order; the catalogue must hold
every registered code with the registry's own class and version; the
component table's node names and admitted children are checked against
the engine, a hundred parent-child pairs of them. The refusal table
must be every code the package source raises, the caps and the
allowlist must be the engine's own constants, the rule index must be
the grammar file in its own order, every ordering claim is checked
against that file, each tolerated spelling is canonicalised and
compared, the gbnf and lark grammars must name the same rules as each
other with the page naming the ABNF's extras, the topic table must be
what the binary carries, and every verb that answers JSON is run so
that the page names it under the shape its live keys put it in. The signature gate no
longer reads one page by name: every gated page that prints a signature
is held to the engine's registry, and every declared built-in must have
its signature printed somewhere a reader can reach.

## Go 0.1.24 — 2026-09-16 · TypeScript 0.66.0

### `aontu render` writes the files a generator answers

`aontu render <file> <path>` hands the component tree at `$.out` to
jostraca, the generator runtime, which writes it: a one-file tree to
`<path>` itself (unless `<path>` is a directory), any other tree below
`<path>`. `--check` writes nothing and exits 1 on drift, naming each
file; `--format json` reports the files written, or the drift; `--at`
names another anchor; a template entry is read directly. Both
implementations: jostraca is a dependency of the npm package and of
the Go module, pinned at 0.38.0. `tools/cmptree-check.js` is gone, and
the use cases and the system test hold their goldens with
`aontu render --check`. A folder as the generator is a set: every file
directly in it, written below `<path>` as one run.

## Go 0.1.23 — 2026-09-16 · TypeScript 0.65.0

### BREAKING: the package files and verbs are renamed

`mod.aon` is `pkg.aon`; `mod-lock.aon` is `aontu_meta/pkg-lock.aon`;
`aon_vendor/<path>@<major>/` is `aontu_meta/vendor/<path>/`, with no
major in the path. The document queries `aontu get`, `aontu why` and
`aontu set` are `aontu model get|why|set`, `aontu mod <op>` is
`aontu pkg <op>`, and the bare `get` and `why` now name the package
verbs. A verb that finds the old files names the current layout, with
the command that rebuilds it, and reads nothing from them. The details
are in the entry below; the rename is total, by
[ADR-039](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-039--the-package-system-has-one-vocabulary-one-set-of-files-and-three-pins).

*Both implementations.*

### The package system lands whole: `pkg.aon`, `aontu sync`, `aontu publish`

**Hardened before it ships.** A key proof is refused under a key of
small order or a signature with more than one base64url spelling.
`publish` applies the consumer's archive caps before minting, refuses a
signing key that is not Ed25519 (`key_invalid`), and refuses
coordinates that are not a package path at a version. Every version a
list offers is recorded as seen, so a repository that drops one this
client never took is a rollback, and a tombstone in its place is not.
`sync --frozen` prunes nothing when it refuses; `add`, `get` and
`remove` take back the lock and the vendor tree with the package file.
An alias retargeted at the same version fetches its target. `pkg
verify` reports a pinned manifest the tree lost; `pkg vendor` replaces a
destination and finds a store under the canon the repository pinned as
well as the consumer's; `pkg outdated` walks the closure that moves.
Entry paths refuse reserved device names and more than 32 elements; a
package path whose last element carries a known extension names a
file, not a package; versions compare by exact digits; the transport
reads a body no further than the archive cap; `pkg serve --listen`
takes a bracketed IPv6 host. Go: a lock that cannot be written is an
error, and the compatibility walk holds on a prior list longer than
the next.

A module is imported; a package is published. Both ports now carry the
system [ADR-039](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-039--the-package-system-has-one-vocabulary-one-set-of-files-and-three-pins)
ratified: one vocabulary, one set of files, three pins, and the verbs
that read from and write to a repository.

**Files.** The package file is `pkg.aon` at the project root
(`pkg: { path, main, version? }`, `dep`, `publish: *private|public`,
`retract?`, `moved?`, and `repo?`, the project's trust configuration).
The lockfile is `aontu_meta/pkg-lock.aon`, one canonical line whose
entries pin `v`, `canon`, `archive` and, for a package acquired from a
repository, `manifest`; `oci` is retired, never having been computed.
The vendor tree is `aontu_meta/vendor/<package-path>/` with no
`@<major>` suffix, and a vendored package acquired from a repository
keeps its manifest and proof beside its tree. A verb that finds
`mod.aon`, `mod-lock.aon` or `aon_vendor/` names the current layout
once, with the commands that rebuild it, and reads nothing from the old
one. Every fixture, use case, how-to and reference page moved in the
same change.

**Verb tiers.** `aontu get`, `aontu why` and `aontu set`, the document
queries, are `aontu model get|why|set`. `aontu mod <op>` is
`aontu pkg tidy|verify|vendor|manifest|refreeze|tree|outdated|serve|keygen`.
The top level gains the package verbs: `sync [--frozen]`, `add <pkg>`,
`get <pkg>[@<version>]`, `remove <pkg>`, `why <pkg>` and
`publish [--yes] [--key <file>] [--token <t>] [--to <dir>]`. `add`
refuses a package already declared and names `get`; `get` adds or
raises the minimum; both end in a `sync`. `publish` is a dry run
without `--yes`.

**Acquisition checks the proof, the bytes and the meaning, in that
order.** `sync` resolves the closure by minimum version selection,
reading every package the project already holds before it requests
anything, and for each package it lacks: the version list, the client's
own first-seen records (a version that was seen and is now absent is a
rollback and refuses), the advisory, selection under a seventy-two hour
cooldown timed from the repository's first-seen time (a version named
explicitly is taken whatever its age; a private name skips it), the
manifest, the proof (an Ed25519 key proof verified under the `repo.trust`
entry that names its signer; the Sigstore provider is refused by name
until it is built), the archive digest, the canonical unzip under its
allowlist and caps, the file manifest, the package's own dependencies,
then evaluation with the transitive lock and the canon-hash comparison.
Nothing is stored until all of it holds. Bases are `https`, or `http` on
a loopback host. The user cache moves to `aontu/pkg` under the platform
rule and holds `download/`, `store/` (keyed by canon-hash **and** package
path, which closes the cache-identity hole G10 named) and `seen/`.

**Publishing.** `aontu pkg keygen <file>` writes a PKCS#8 Ed25519 key
once and prints the signer id a consumer names. `publish` mints the
manifest, signs it, fetches the highest version the repository holds
and gates the candidate on it (a breaking candidate is refused and
nothing is sent), refuses a version that exists, a path that has `moved`, and a private package bound for a
public path, then posts to the write base or, with `--to <dir>`,
writes the read-path layout into a directory. `aontu pkg serve [--listen
<addr>] [--upstream <url>]` serves such a directory byte for byte on a
loopback address and proxies a miss to an upstream; `aontu pkg
outdated` reports what could move, cooldown included; `aontu why <pkg>`
answers with the dependency chain from the project.

**The gate has three components** (ADR-022), and `aontu pkg manifest
--against` runs all of them: acceptance, the G3 subsumption check;
determination, every position the prior version resolved to a value
with nothing supplied the next still resolves; and agreement, where
both resolve a position they resolve it the same. `port: 8080`
loosening to `port: integer` passes subsumption and turns a working
consumer build into an error, and is now refused as
`compat_undetermined`; a value that moves while still admitting the old
one is `compat_outcome_changed`. Both codes join the registry (class
`compat`).

**Codes.** `module_local` and `module_moved` join the registry (class
`parse`): a bare reference whose final segment carries a known extension
needs a `./` prefix, and a package whose file declares `moved` refuses
every import with the destination. The reports of the package verbs
carry the specification's refusal codes (`archive_digest_mismatch`,
`archive_not_canonical`, `manifest_invalid`, `proof_signer_untrusted`,
`list_rollback`, `path_moved`, `version_exists`, `response_mismatch` and
the rest) plus `fetch_failed`, `config_invalid` and `key_invalid`, each
naming the package it refuses.

**Seams and tests.** The network sits behind one injectable transport
per port (`PkgHttp` in TypeScript, `PkgHTTP` in Go) with a directory
transport for tests and `publish --to`, so every decision above it is
covered without a socket; the CLIs' server, transport and output
streams are injected the same way. The two CLIs print byte-identical
text for every package verb, verified against a local `pkg serve`
registry and a `publish --to` directory. Coverage stays at the ADR-002
floor in both ports, every exclusion recorded in
[docs/test-coverage.md](docs/test-coverage.md).

**Docs.** [`aontu sync`](docs/reference-api.md#aontu-sync),
[`aontu publish`](docs/reference-api.md#aontu-publish) and
[`aontu pkg`](docs/reference-api.md#aontu-pkg) in the reference; the
"Modules" section of the language reference rewritten; three how-tos,
[vendor a dependency closure](docs/how-to/vendor-a-dependency-closure.md),
[vendor a module by hand](docs/how-to/vendor-by-hand.md) and
[publish a package](docs/how-to/publish-a-package.md), every transcript
executed by the docs gate; and use case 11 rewritten around a local
repository: keygen, publish, the gate, serve, sync, cooldown, a move.

**The public repository is not serving yet.** The default bases,
`https://pkg.aontu.dev` and `https://publish.aontu.dev`, have no
address at this release, so a `sync` that reaches them ends in
`fetch_failed`, and a `publish --yes` of a public package without
`--to` fails at the write path.
Until they exist, a project names its `repo.base`, and a publisher
writes with `publish --to <dir>` and serves with `pkg serve`.

*Both implementations.*

## Go 0.1.22 — 2026-09-15 · TypeScript 0.64.0

### BREAKING: `aontu render` and `aontu:code` are removed

A generator answers a **component tree** — `file(name, [lines])`,
`folder`, `project` and the rest — and a generator runtime writes it.
aontu holds no language knowledge at all: no acronym sets, no
reserved-word tables, no case rules, no type expressions.

Gone: the `aontu render` verb from both CLIs, the `render` MCP tool, the
`render`, `renderValue` and `renderProfile` library calls (`Render`,
`RenderValue`, `RenderProfile` in Go), the `aontu:code` vocabulary, the
declaration lowering with `lowerdecls()` and `lowerloss()`, and the
`aontu:render/lang/typescript` and `aontu:render/lang/go` profiles.

Staying: the five `render_*` error codes, with their classes and their
hints. Codes are append-only, so one a released engine raised keeps its
meaning; none is raisable now.

What a generator writes instead:

```
%record = emit(_, {
  match: name: string
  body: ["type " + .name + " struct {" emit(.fields, %field) "}"]
})

out: file("types.go", ["package acme" emit($.records, %record)])
```

`aontu get $.out gen.aon` answers the tree; piping it to a runtime
writes the files and compares them with what is committed. The guide is
[Generate code from a model](docs/how-to/generate-code.md).

*Both implementations.* See
[ADR-038](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-038--the-component-tree-is-the-only-output-road-and-aontu-knows-no-languages).

### The published pages catch up with the removal

The removal moved the code and the corpus and left the prose behind, in
five pages the website publishes. `README.md`'s verb list named
`render`; `docs/reference-api.md` documented `render`, `renderValue`,
`renderProfile`, `Render` and `RenderProfile`, none of which exist
(`loadProfile`/`LoadProfile` and a `Trace` row replace them);
`docs/use-cases.md` described the lowering and `render --check`; and the
`test/system/` and `rb-solar` READMEs were written around `aontu render
--check app` and an `@"aontu:code"` instance.

Two worked examples contradicted the prose above them: the Go generator
in `use-cases/15-code-generation/` still built `{k:"line", at:1, …}`
records, and `use-cases/11-shared-modules/` showed the `mod tidy`
lockfile as a formatted map under a sentence promising one
JSON-parseable line. Both now carry what the tools produce, verbatim.

*Documentation only; no engine change.*

### BREAKING: the profile vocabulary is `aontu:profile`, and a profile lands at `$.aontu.Lang`

`aontu:render` named a verb that no longer exists. The half that
survives is a language declared as data, which `aontu template
--profile` and `aontu fmt --profile` read:

| was | is |
|---|---|
| `aontu:render` | `aontu:profile` |
| `aontu:render/lang/text` | `aontu:lang/text` |
| `aontu:render/lang/markdown` | `aontu:lang/markdown` |
| `$.aontu.render.Profile` / `$.aontu.render.Lang` | `$.aontu.Profile` / `$.aontu.Lang` |

A profile document now writes:

```
@"aontu:profile"

aontu: Lang: lang: "ocaml"
aontu: Lang: template: { marker:"(*-" close:"*)" ext: ["ml" "mli"] }
```

`%profile` is `lang`, `indent`, `comment` and `template` and nothing
else: `lowering`, `str`, `ident`, `types` and `banner` were the
renderer's and are refused as unknown keys. The
`aontu:render/lang/typescript` and `aontu:render/lang/go` profiles are
deleted with the lowering they spelled.

*Both implementations.*

### `aontu trace` answers what wrote a line

```
$ aontu trace gen.aon
types.go	$.children.1	$.records.0	$.%record#0
types.go	$.children.3	$.records.0.fields.0	$.%field#0
```

One entry per piece a rule stamped: the file it reached, where it sits
in the tree, the model node the dispatch matched, and the rule set that
wrote it. A rule read through a name is addressed by it; a table written
inline at the call is `#<index>`. `--at <path>` anchors somewhere other
than `$.out`, `--format json` answers the whole report, and `--marker`
and `--profile` read a generator written in the target's own syntax, as
`template` and `fmt` do.

**What is missing from the list is as useful as what is in it**: a line
the document wrote by hand carries no mark, so it has no entry.

*Both implementations.*

### A partial type form no longer spells `undefined` into a type

TypeScript only, and a defect a supplied profile could reach before
this release. A profile whose type form set some keys and not others —
`union: {prec:1 childPrec:2}`, no `open` or `close` — read `undefined`
for the missing ones and concatenated it:

```
export type Kind = undefinedstring | numberundefined;
```

A form that is present but partial now takes the same defaults as one
that is absent, which is what the Go port already did.

### A refer residual keeps the conjunct it was declared with

A list element type declared once as `refer() & path()`, met by a second
spread behind another constraint atom, rendered three ways at the
instantiated element: `refer()&refer()` in TypeScript,
`refer()&refer()&path()` in Go, and the declared `refer()&path()` in
neither. Two defects composed.

`unite`'s identical-shape short-circuit discarded a settled `ReferVal`
whole. A refer keeps its state in `tval`, `addr`, `addrsrc` and `held`
and none of it in `peg`, so any two settled refers matched vacuously and
`ReferVal.unify` never ran; `!a.isRefer` now joins `!a.isRel` in the
guard, which carried the twin class for the same reason. And a `refer()`
call meeting a residual matched no arm of `ReferVal.unify`, fell to the
catch-all and was frozen into `held` as written, where `canon` printed it
a second time. A residual never holds an unresolved call: the call
drives, and the residual meets what it becomes.

Acceptance never moved — both ports refused a non-address and a dangling
address with the same codes throughout — but the canon-hash is the module
system's second pin and ADR-019 makes checking it mandatory, so a
lockfile written by one port failed the other's `mod verify` over an
untouched store. **An `aon1-` hash recorded from `aontu@0.63.0` or
`go/v0.1.21` changes under the next release** wherever a document carries
this shape: `aontu-lang/system`'s `spec/registry.aon` answered
`aon1-wyMpq…` in TypeScript and `aon1-yVCc…` in Go, and answers
`aon1-utCnJAwb…` in both. Five rows in `test/spec/hcanon.tsv`;
[BUGS.md §95](use-cases/BUGS.md).

*Both implementations.*

### `mod manifest` asks the evaluation whether it succeeded

`modManifest` took the eval's `hash` and never asked its `ok`, so a
module whose entry file contradicts itself was published as `verdict:
ok`, exit 0, with a canon-hash annotation on the artifact:

```
mod.aon    mod: {path: "corp.example/broken", version: "1.0.0"}
main.aon   a: 1
           a: 2
```

The hash varied with the broken content, so it looked like a meaning.
`aontu main.aon` refuses that module with `scalar_value` and `mod tidy`
already refused to pin a dependency that does not evaluate; the verb that
mints the pin was the one that did not check. It now returns the report's
existing `error` shape with an empty canon, the way `tidy` refuses.
[BUGS.md §96](use-cases/BUGS.md).

*Both implementations.*

### The `mod` verbs take `--trust`, `--include-root` and `--text-ext`

`runMod` parsed `--format` and `--against` and rejected everything else
dashed, so `aontu mod tidy --trust none` answered `unknown mod option
--trust` while the CLI help and [`docs/trust.md`](docs/trust.md) both said
the flags are accepted by the bare command and by every verb. The verbs
evaluate third-party source out of the vendor tree, so vendored code was
evaluated at the default `system` capability and the one place
confinement is most wanted was the one place it could not be asked for.

The flags are now taken as every other verb takes them, and the
capability reaches the evaluator each verb builds instead of being
accepted and ignored. Go gains `ModOptions` to carry it, mirroring
TypeScript's `ModToolOptions`; all four exported `Mod*` functions take
it, in place of the bare cache string three of them carried and the
manifest never had. Under a root the user cache is left out, as the
evaluator's own module leg already does. [BUGS.md §97](use-cases/BUGS.md).

*Both implementations.*

## Go 0.1.21 — 2026-09-12 · TypeScript 0.63.0

### A component's text span may be empty, and a bare string is `content`

Two fixes found by writing a real generator with the components.

`line("")` was refused, so the natural spelling of a blank line failed
while the declaration vocabulary has `%blank` for exactly that. A prop
that holds a SPAN of target text (`content`, `line`) now admits an
empty one; a prop that holds a NAME still never does.

```
line("")                      # a blank line
folder("")                    # still refused
```

And wherever `content` is admitted, a bare string stands for it:

```
file("a.ts", ["export {}\n"])
```

That is what a template body line desugars to, so a generator written
in the target's own syntax now reaches the component road as well as
the declaration one.

*Both implementations.*
### A grammar can say what it builds

Both implementations. `parse(g, v)` used to answer the tabnas parse tree
and nothing else. A **value annotation** — a trailing RFC 5234 comment
on a production — now says what that rule builds instead:

```
ver = maj "." min "." pat   ; @object maj min pat
list = "[" item *( "," item ) "]"   ; @array
```

`; @object` names one member per part that produces a value; `; @array`
names nothing and takes every such part as an element, in order. Parts
nest, so an annotated rule used as a member is assigned whole. The
declared signature is now `parse(g: string, v?: string) :
map|list|constraint`.

It is opt-in and it is not in the language: a comment carries no meaning
of its own in RFC 5234, so deleting every annotation leaves the same
inputs parsing and gives the tree back. The unannotated `shape-*` rows
are unchanged, which is what pins that.

Two limits move with it. A production's leading element still folds into
the parent, but naming a member keeps it — so a grammar no longer needs
a leading terminal to make its first field addressable — and where the
fold would erase an annotated value the compile is refused, naming the
rule. Every leaf is still the **text** the rule matched: the annotation
chooses the container, there is no scalar form, and `"30"` stays a
string.

Requires `@tabnas/abnf` 0.4.13, `@tabnas/parser` 0.9.7 and
`@tabnas/bnf` 0.1.15, pinned exactly and identically in both ports.

Either builder nests inside the other: an `@array` as a member of an
`@object`, as an element of another `@array`, or as an object's only
member. Those three shapes were out of TypeScript/Go parity when this
work started — Go dropped the member, added a spurious leading element,
or answered a list where a map was asked for — which the parity probe
caught before any row was written down. The fault was upstream, in
`@tabnas/parser`'s Go `@push$` re-publishing a grown slice header to its
parent unconditionally; filed as
[tabnas/abnf#63](https://github.com/tabnas/abnf/issues/63), fixed in
[tabnas/parser#169](https://github.com/tabnas/parser/pull/169), and the
reason for the pins above. All three carry rows now.

### The Jostraca component primitives are aontu functions

Twelve builtins, in both implementations. Ten build a component node —
`project`, `folder`, `file`, `content`, `line`, `fragment`, `slot`,
`inject` and `copyfiles`, plus `listitems` over a bag — and two spell
text: `nom` and `translate`.

```
folder("src", [file("index.ts", [line("export {}")])])
```

The function is lower case, like every other builtin; the node it
builds carries the component name, which is what a consumer looks up:

```
{ cmp:"Folder" props: { name:"src" } children: [...] }
```

A bare string fills the component's one text prop and a map is the
props verbatim. Each component admits a fixed set of children, so a
`content` under a `folder` is refused at the call; a nested list of
children splices flat, which is what `each` over a model produces.

`nom(name, style?, acronyms?)` spells one name in one of nine styles —
`camel`, `dot`, `kebab`, `pascal`, `path`, `snake`, `text`, `title`,
`upper` — or, with no style, answers every spelling as a map. An
acronym list keeps `id` as `ID`. `translate(s, from, to?)` maps
characters: `a-z` ranges expand, a short `to` pads with its last
character, and an omitted `to` deletes.

```
nom("planet_body", pascal)        # "PlanetBody"
translate("a-b-c", "-", "_")      # "a_b_c"
```

*Both implementations.* No dependency is taken in either direction: the
functions build a plan as data, and the hand-off to a tool that writes
files is a pipeline step. `aontu:code` and the `render` verb are
unchanged — a component tree is a file layout plus text, and the
declaration vocabulary is a program.

### BREAKING: `aontu:code`'s `of` key is now `n`

Every compound node in the output vocabulary carried its operand under
`of` — the element type of a `list`, the value type of a `map`, a
`union`'s alternatives, a `line`'s inline pieces, a `frag`'s pieces.
The word read as a preposition rather than a name.

It is now `n`, for the chunks it holds:

```
{ k:"list" n:%leaf }          { k:"union" n: [&: %leaf] }
{ k:"map" key:%leaf n:%leaf } { k:"frag" n: [&: %piece] }
```

`k` (kind) and `c` (check) were not available — both are discriminator
tags, and a duplicate key in aontu unifies rather than erroring, so
either would have silently collapsed the operand into its own tag.

*Both implementations.* A transform that writes `aontu:code` must be
updated; the render report's piece paths move with it
(`…decls.0.of.0` is `…decls.0.n.0`).

### `aontu fmt`: a colon before an opener keeps its space, and `|` is tight

Two rules that pull in opposite directions for the same reason — a
marker should bind to what it marks:

```
# was                                           # is
direction:*in | out | inout                     direction: *in|out|inout
{ a:{ x:1 y:2 } b:[1 2] c:(1|2) & 3 }           { a: { x:1 y:2 } b: [1 2] c: (1|2) & 3 }
```

A **preference, brace, bracket or parenthesis** after a colon takes the
space back even inside an inline container, where the colon is
otherwise tight: a marker touching the colon reads as part of it. A
call is not a marker, so `h:type({ x:1 })` stays tight.

**`|` is tight within a line.** A disjunction of alternatives is one
value — a type, usually — and spacing it apart reads as a sequence of
them. Where the author broke the line the operator keeps its space:
leading a line it is the bullet of the list the break makes, not an
infix between two operands.

```
k: 1
  | 2
```

*Both implementations.* Every `.aon` in the repository and every
documented snippet is reformatted. See
[FMT.0.md](sketch/FMT.0.md), amended 2026-09-11.

### The bundled models live under `aontu:render`, and profiles land at `$.aontu.render.Lang`

`aontu:lang/go` was named for a language but landed at
`$.aontu.Profile`, and the vocabulary that describes it was a separate
`aontu:profile`. Both now sit under the verb that reads them:

| was | is |
|---|---|
| `aontu:profile` | `aontu:render` |
| `aontu:lang/go` | `aontu:render/lang/go` |
| `$.aontu.Profile` (schema and instance) | `$.aontu.render.Profile` (schema), `$.aontu.render.Lang` (instance) |

A profile file — bundled or passed as `--profile` — now writes
`aontu: render: Lang: { … }`. `$.aontu.render.Profile` names the schema
with `type()`, so naming it neither generates it nor asks a document to
fill it.

*Both implementations.* A breaking change to a vocabulary still marked
EXPERIMENTAL.

### The bundled models are held to ADR-032, and read like it

The eight models carried their design notes inline — `aontu:view` ran
33 comment lines over 26 of schema. `ts/scripts/comment-gate.cjs` now
reads `aontu/**/*.aon` alongside the `.ts`, `.go` and `.rs` sources, so
the same rule applies: the models lost about a third of their bytes and
keep only what is surprising about the code beside it. The prose
belongs in `docs/`.

`aontu:system`'s two ABNF grammars are backtick strings rather than
concatenated escapes, which is what the extraction to files made
possible — the grammar now reads as a grammar. Their values are
byte-identical, so the canon and hash pins are unmoved.
### An operator drives the meet while an operand has not decided

`{k:"frag", of:["head"] + emit(...)}` written under `aontu:code`'s
schema was refused as `[aontu/list]`, though the same sum at the top
level stood up and one whose operands were both literals stood up
anywhere. The string spelling failed the same way and long predated
list concatenation.

**An op now DRIVES the meet wherever it is met**, which is the rule a
staged CALL already had: only the op knows to wait for an operand that
has not computed, and the kind it meets would refuse it outright. It
drove only when it held a placeholder. A map's per-key meet goes
through the same route now, so a written head concatenated onto a
generated tail can be written where it is wanted. Three rows in
`test/spec/edge.tsv`; [BUGS.md §92](use-cases/BUGS.md).

### A root include of a data file that is not a map is refused

`@"./arr.json"` over `[1,2,3]`, on its own line, was an `[aontu/map]`
refusal in TypeScript and was silently ignored in Go. A non-map value
now rides back as a node carrying it under one reserved key: a keyed
include reads the value off it, and a root merge carries that key into
the map node holding the directive, which cannot be a list and says
so. Both ports answer `map` at `$`. One row in `test/spec/file.tsv`;
[BUGS.md §93](use-cases/BUGS.md).

### Go: a root-level data include no longer vanishes

`@"./conf.json"` on its own line contributed **nothing** in the Go
port -- no keys, no error -- while TypeScript merged the file's keys
into the map that held it. A keyed include (`x: @"./conf.json"`) and a
root `.aon` include were both correct in both ports, and the shared
suite's data-include rows were all keyed, so nothing caught it.

The Go data processor handed the include machinery a finished aontu
value, and a root-level directive merges into its holding map only
when what it loaded is map-shaped. It now hands back a parse node
carrying the same values, which merges; a keyed include rebuilds the
map from that node and is unchanged. Pinned by seven new rows in
`test/spec/file.tsv`, every expectation from both engines.
[BUGS.md §93](use-cases/BUGS.md) records the case and the narrower one
still open (a root include of a data file that is not a map).

### Two lists concatenate under `+`

A generated section has two halves: the literal scaffolding that heads
it, and the rows a call produces. `aontu:code` takes them as separate
fragments -- a fragment's `of` is a list and `emit` answers a list --
and there was no way to write one list made of both. `+` on two lists
residuated and failed at generation.

**`["a"] + ["b"]` is now `["a","b"]`,** with `[]` the identity, so a
written head and a computed tail go in one place:

```aon
of: ["tags:"] + emit(sort($.tags), %tag)
```

A list mixed with a scalar still residuates, exactly as a boolean
mixed with a number does.

**A sum of an absence is absent.** Either operand being `maybe()`
makes the whole `+` absence, so a heading can vanish with the rows it
heads. This is absorption, not the identity that absence is under
`&`: `&` narrows and `+` computes, and a computation over nothing has
no answer. It reaches as far as absence itself does -- a list a
schema constrains still refuses an absent member in both ports, so
the vanishing section is not yet reachable inside `aontu:code`'s own
`decls` ([BUGS.md §94](use-cases/BUGS.md)).

**An op now sorts before the kinds in a conjunct** (`cjo` 48000). Its
operands may be staged calls and only the op knows to wait for them,
so `list() & (["x"] + each(["y"], _))` stands up where a kind met
first refused the unresolved op outright.

**BREAKING (unreleased): a pinned row changed meaning.**
`edge-plus-lists` pinned `mapval_no_gen` for `[1]+[2]`; it now pins
the concatenation. The row recorded what `+` did not do, not a
decision that it should not.

Two defects found while landing this are filed rather than fixed
here: a `+` whose operand is a staged call is refused where it meets
a kind at a key inside a map ([BUGS.md §92](use-cases/BUGS.md),
which predates this change), and the absent-member refusal above
([§94](use-cases/BUGS.md)).
[ADR-037](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-037--two-lists-concatenate-under--and-a-sum-of-an-absence-is-absent).

### A fragment is lossy only against a language with a lowering

`aontu render` noted every `frag` declaration as tier 2 lossy, so
rendering markdown or plain text printed `a fragment says nothing
about markdown syntax` once per fragment -- for languages where a
fragment is the only thing to write. **The note is now raised only
where the profile declares a `lowering`** (`typescript` and `go`),
which is where a declaration could have been lowered instead. Text,
markdown, and every other configured language render `ok`. Forty rows
in `test/spec/render.tsv` are re-pinned from both engines.

### The built-in `aontu:` models are files, not strings in each port

The eight models the `aontu:` scheme serves were written twice — once
as `String.raw` constants in `ts/src/std.ts`, once as raw strings in
`go/std.go` — and nothing but a reviewer's eye held the two copies to
the same bytes. Editing a vocabulary meant the same edit in two
languages, in a form no formatter, linter or editor could see as aontu
source.

**Each model is now a file under `aontu/`, one subfolder per module.**
A module is a directory holding a file named after it, so the path
after the scheme is the path in the tree:

```
aontu/system/system.aon       # aontu:system
aontu/lang/go/go.aon          # aontu:lang/go
```

`make aontu` inlines the tree into both ports at build time
(`ts/src/aontumodel.ts`; `go/aontumodel/` plus the `//go:embed` table
`go/aontumodel.go`, because `//go:embed` cannot read above its own
package directory), and `make build-ts` runs it. Each port asserts its
inlined copy is byte-identical with the tree **and** that the tree
serves exactly the models the table lists, so neither a changed model
nor an added one can ship stale. See
[ADR-036](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-036--a-bundled-model-is-a-file-in-aontu-not-a-string-in-each-port).

Nothing changes for a document: the same eight names resolve to the
same bytes, from the engine's own table and nowhere else.

*Both implementations.* One user-visible change: an include manifest
records a bundled model under the capability **`aontu`** where it
recorded `std` — a label on a dependency record, never an input, and
the `aontu:` leg still resolves under every include capability but
`none`. `ts/src/std.ts` and `go/std.go` are gone, with `STD_SOURCES`
now `AONTU_SOURCES` and `stdSources` now `aontuSources`.

### Markdown is a known language, and a profile configures an unknown one

A generator written in the target's own syntax carries a **marker**,
and the marker was decided by a table keyed on the file's extension,
with `--marker` for a language the table had never seen. The escape
hatch did not reach a block comment: the closer was the constant `*/`,
so `--marker '<!--'` recognised the opener and left the `-->` sitting
in the aontu source. Every language whose only comment is a block form
was out of reach, markdown among them.

**A marker may now carry its own closer after a space.** A comment
opener holds no space, so the space separates the two. The closer is
implied for `/*` and `<!--` and named otherwise:

```sh
aontu template --marker '(*- *)' unit.ml
```

**Markdown is a known language.** `.md` and `.markdown` mark with
`<!--- … -->` -- the HTML comment plus the dash every marker in the
table carries -- and `aontu:lang/markdown` joins the bundled profiles,
which are now four.

```md
<!--- code: units: [ -->
# Title
<!--- ] -->
```

**A profile is where a language is configured.** `aontu:profile` gains
a `template` block naming the marker, an optional closer, and the
extensions the marker belongs to; `aontu template` and `aontu fmt` gain
the `--profile` that `aontu render` already had. One file declares a
language once and all three verbs read it, in place of a flag repeated
at every call site:

```aon
@"aontu:profile"

aontu: Profile: lang: "ocaml"
aontu: Profile: indent: { unit:" " width:2 }
aontu: Profile: template: { marker:"(*-" close:"*)" ext:["ml" "mli"] }
```

`--marker` still wins where it is given. `aontu render` now loads its
profiles before it desugars, so a declared marker reaches the entry
file too.

**BREAKING (unreleased): the profile hashes move.** `template?` is a
new optional key in `%profile`, and a canon hash covers the whole
document, so the hash of the vocabulary and of all four bundled
profiles changes. The rows in `test/spec/aontu-profile.tsv` are
re-pinned from both engines.
[ADR-035](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-035--a-language-is-configured-in-its-profile-and-a-marker-may-name-its-closer).


### Optional input: `maybe()`

A path that names nothing is `no_path`, and that is right -- a
misspelled path should be loud. It left a document that reads OPTIONAL
input with nothing to say, though, because the miss refuses the whole
enclosing call: `each($.tags, t)` could not be written against a record
that may carry no tags, and there was no falsy value to test for
either.

```aon
a: 1
b: maybe($.gone)                 # the key is not generated
c: each(maybe($.tags), {t:_})    # ... nor is this one
d: each(maybe($.tags), {t:_})    # ... and this is an ordinary each
                                 #     when $.tags is there
```

**`maybe(v)` answers `v` when it resolves, and ABSENCE when the only
thing wrong is that it is not there.** Absence is a value, and it is
`top` with one difference: it is generable, and it generates nothing.
A bag therefore drops it at a REQUIRED key as readily as at an optional
one, and a list drops it without leaving a hole.

**A call on an absent argument is no call**, in every argument position
and for every built-in, so a transform written against optional input
needs no guard around it. **Absence is the unit of `&`**, on either
side. **Only a missing referent is forgiven** -- a conflict inside the
argument is the document's own bug and is reported where it happened.
**It waits for the model**, the staging `pack`, `each` and `pick`
already use, so a forward reference answers the value and not absence.

It does not reach out of a containing map: absence travels through a
call and out of a list element, and a map with other keys is still a
map. The element is what must be optional, not one of its fields.

[ADR-034](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-034--absence-is-a-value-and-maybe-is-where-it-is-made).
Both ports; `test/spec/maybe.tsv` (37 rows).

### Ordering: `sort()`

Generation supplies two orders and neither is the one a report or a
rendered file wants: a map generates in sorted-key order, a list in
source order.

```aon
a: sort([3, 1, 2])                   # [1,2,3]
b: sort($.cast, Role)                # by a projected field
c: sort($.movies, year, desc)        # ... descending
d: sort($.tags, "", desc)            # the members themselves
```

`sort(d, k?, dir?)` answers a **list** from a map or a list alike, a
map having no order of its own to be put in. The second argument
projects, exactly as `pick`'s does; the third is `asc` or `desc`, and
omitting it is `asc`, so a keyless descending sort writes the empty
projector.

**Equal keys keep source order, in both directions.** The source
position breaks every tie, which makes the order total, so the two
implementations answer the same list whatever their own sort does with
equals.

**There are two orders and no third**: numbers through the exact
comparator and never binary64, text by code point. A bag that mixes
them, or that holds a boolean, a null or a container, is refused
(`sort_domain`). A member with no key to order by is `sort_key`, for
the reason `pick` refuses one. A direction naming no direction is
`sort_dir`.

Both ports; `test/spec/sort.tsv` (39 rows).

### The documentation gate checks links

`ts/test/docs.test.ts` gained `every-internal-link-resolves`, which
reads every markdown file the repository tracks -- wider than the
style-gated set, because working documents carry links too -- and
resolves each `](path#anchor)` against the target file's own headings
under GitHub's slug rules. It found seventeen dead links, including two
in the capability-review register left behind by the `form` to `each`
rename, and all seventeen are fixed.

A second check, `a-working-document-naming-a-retired-builtin-says-so`,
requires a design document that still calls the list generator `form`
to carry a note saying so. `sketch/TEMPLATE.0.md`,
`sketch/RENDER.0.md` and
`sketch/capability-review/g9-transformation.md` now carry it: those
documents are frozen records and are not rewritten as the language
moves, and a reader arriving at one has no other way to learn that
`form` is `each` today and that the `each` they describe was retired
first.


### Grammars: `abnf()` and `parse()`

`re()` is deliberately small -- the portable pattern subset both
engines agree on -- and real formats are published as **grammars**
rather than as regexes. Transcribing one into that subset is at best
lossy. Two new builtins take the grammar as written:

```aon
G: abnf("v = n \".\" n\nn = 1*d\nd = %x30-39\n")
a: parse($.G, "1.2")   # { rule:"v" src:"1.2" kids:[...] }
```

**`abnf(g)` compiles an RFC 5234 grammar and answers its source**, so a
parser is an ordinary string that canons, hashes and unifies like any
other value -- no new kind in the lattice. The compile is what the call
is for: a grammar that does not compile is refused where it is
DECLARED, once, rather than at every site that parses with it.

**`parse(g, v)` answers the syntax tree** as ordinary maps and lists --
`rule`, `src` and `kids`, with `kids` always present and always a list.
**A failure to parse is a failure to unify**, so a grammar acts as a
check: the field is refused (`parse_failed`) rather than set to a value
meaning "no".

**`parse(g)` with no value is the grammar as a CONSTRAINT**, which is
what a schema position wants: there is no value there yet to hand the
call.

```aon
G: abnf("v = 1*d\nd = %x30-39\n")
tag: *"" | parse($.G)          # ""   -- nothing met it
ver: (*"" | parse($.G)) & "12" # "12" -- the grammar takes it
```

It is value-preserving, like every other constraint atom: it admits a
string the grammar accepts and answers **that string**, so it stays
idempotent and order-independent under a meet, and a default can sit
beside it. The tree is what the two-argument form is for.

Three limits, each deliberate:

- **Whitespace is not skipped.** These grammars describe strings with
  no spaces in them, so `1 . 2` does not parse as `1.2`.
- **The empty string parses under no grammar.** The host engine answers
  an empty tree for empty input, which would make `parse(g, "")`
  succeed under every grammar.
- **The parse is bounded** at 100 000 steps, for the reason `re()`
  refuses a pattern that backtracks exponentially: a regex match, and
  now a parse, is counted by no evaluator budget otherwise.

A fourth rule is the author's, not the engine's: **a character class
must not contain a literal used elsewhere.** Write
`digit = "0" / positive-digit`, never `digit = %x30-39`, when `"0"` also
appears on its own -- where a class overlaps a literal the class wins,
and the literal's alternative silently becomes unreachable.

The answer is the RAW tree. Choosing a different shape means naming the
host engine's own value builders from the grammar, which its compiler
cannot yet express as data.

**TypeScript's `@tabnas/parser` moves to 0.9.0**, which Go already
pinned; TypeScript had been a minor behind at 0.8.7. All three grammar
packages are now pinned EXACTLY and identically in the two ports:
`parser` 0.9.0, `abnf` 0.4.7, `bnf` 0.1.10. Exactly rather than by
range, because `bnf` 0.1.11 peer-asks for `parser` 0.9.1, and 0.9.1
regresses `path($.z.x.a)` in TypeScript alone.

**A grammar reads better in backticks.** A backtick string spans lines,
so a grammar can be written as a grammar rather than as a run of
escapes:

```aon
G: abnf(
  `
media = "@" type "/" sub
type = 1*ALPHA
sub = 1*ALPHA
ALPHA = %x61-7A
`
)

ok: "@text/plain" & parse($.G)
```

(The bundled models still spell their grammars with `\n` escapes: each
port holds that text in a raw string literal, and a raw string cannot
contain a backtick.)

**Shaping the tree** is the language's own job, and three verbs do it:
`pick` projects one field of every child, `filter` selects children by
rule, `join` folds a one-element selection back to a scalar. Worked
through five small grammars in the reference and pinned by the
`shape-*` rows.

One shape rule a grammar author has to know, and it is now written
down: **a production's leading element folds into the parent**, so
`ver = maj "." min "." pat` answers a first child named `DIGIT` rather
than `maj`. Give the production a leading terminal and every field
keeps its name. Both engines do this identically. The parser answering
natural structure directly needs the ABNF front-end to reach the
engine's own value builders, which it does not yet do; the request is
written up in
[GRAMMAR-SHAPE.0.md](sketch/GRAMMAR-SHAPE.0.md).

New codes: `abnf_grammar`, `parse_arg`, `parse_failed`. Rationale in
[ADR-033](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-033--a-grammar-is-a-string-and-parsing-is-a-function).

### BREAKING: `Semver` carries build metadata and checks by grammar

`$.aontu.System.Semver` is a **five**-element tuple, where 0.62.0
shipped four, and the two string parts are checked by an ABNF grammar
rather than by a pattern:

```
[major minor patch pre-release build]

[1]                      ->  [1 0 0 "" ""]
[1 2 3 "alpha.1"]        ->  [1 2 3 "alpha.1" ""]
[1 0 0 "" "exp.sha.5114f85"]
```

**To migrate:** a version written out to four elements gains a fifth,
`""`. A version written short -- `[1]`, `[1 2]`, `[1 2 3]` -- needs no
change, the tail still defaulting. A sixth element is refused
(`[aontu/constraint]`), where a fifth was in 0.62.0. A consumer reading
the generated JSON sees a five-element array.

**The pre-release is now checked for its SHAPE, not just its
alphabet.** `"alpha..1"` and `"01"` were admitted in 0.62.0 and are
refused here (`[aontu/empty]`); `"beta_1"` was refused then and still
is. This is the shape `re()` cannot express at all -- dot-separated
identifiers is a quantified group holding a quantifier, refused as
`constraint_pattern` for backtracking exponentially -- which is what
makes it the worked test of `abnf()` and `parse()`.

**Build metadata is carried**, where 0.62.0 dropped it, and its grammar
is deliberately not the pre-release one: a build identifier may have a
leading zero (`[1 0 0 "" "001"]` stands), because build metadata is
never compared. It sits LAST for the same reason: [semver.org
2.0.0](https://semver.org) says it MUST be ignored when determining
precedence, and last is the one position a left-to-right comparison can
stop before without leaving a hole.

The vocabulary's canon-hash moves with it, as it does for any change to
a bundled model.

## Go 0.1.20 — 2026-09-10 · TypeScript 0.62.0

> **UPGRADING FROM 0.61.0: `each` changed meaning, and `form` is gone.**
> In 0.61.0 `each(d, t)` MET each member of `d` with `t`. Here it
> REPLACES that member with `t`, and the meet is spelled
> `each(d, _ & t)`. The call site does not change shape, so a record
> template is the one case that does not error:
> `each($.ports, {protocol: *TCP|string})` now drops every port's own
> fields instead of adding to them. **Add `_ &` to every two-argument
> `each` whose template is a record, before upgrading.** A kind
> template and the one-argument `each($.m)` fail loudly instead
> (no-gen, arity). `form`, which carried the replacement in 0.60.0 and
> 0.61.0, is gone: it is refused with `unknown_function` in both ports,
> and it is spelled `each` now.
>
> The two are one decision taken in two steps, and the steps were meant
> to reach you in two releases, the first with `each` simply absent so
> that an old call could not be silent. Both had landed before either
> shipped, so they arrive together and this warning stands in place of
> the sequencing. The record is
> [#189](https://github.com/aontu-lang/aontu/issues/189).
>
> No other entry below carries the hazard: each of the rest fails
> loudly on an old document.

### `aontu allow`: the role gate

**An agent that edits a model under a role had nowhere to ask whether
it may, so the rule lived in its prompt, where nothing checks it.**
`aontu allow --role <role> [--at <path>] <roles-file> <path>...` asks a
role model whether the role may modify every one of the given
subtrees, and answers before the change is made, as an exit code an
agent branches on: 0 allowed (every path), 1 refused (at least one
path, or a role the model does not declare), 2 usage, 4 the role model
does not stand up on its own. The role model is an aontu document, one
entry per role carrying `allow` and optionally `deny` as path strings,
so spreads, references, includes and `close()` compose it the way they
compose everything else; `--at` says where the roles map lives when it
is not `$.roles`, and `--format json` is the same report as an object.

**The rule is small, and it errs towards refusal.** A path is allowed
when an `allow` entry is at or above it, and never by an entry below
it, because a change at the asked node reaches every sibling of the
entry. A path is refused when a `deny` entry is at, above or below it,
whatever the order the entries were written in: denied
`$.services.*.tier` refuses `$.services.auth.tier`, and refuses
`$.services.auth` too, since a change at the service could rewrite the
tier. `*` matches exactly one key and is the only pattern character.
Every answer names the deciding entry as a path into the role model
(`$.roles.dev.deny.0`), so `aontu why` locates the line that wrote it,
and a path may arrive in `set`'s `<path>=<value>` spelling, so a skill
hands the gate the arguments the write will get; the value must be one
value, because `set` appends it as source and a second pair inside it
would write a subtree the gate was not asked about. An undeclared role is a refusal with a `no_path` finding beside
it, not an error: the question has an answer, and the answer is no.

**The shape of a role is aontu as well.** The model meets it at
evaluation, as data meets a schema under `vet`: a spread template over
the roles map whose entries are `string & re("^[$]") & re("[^.]$")`, so
a malformed role, or an entry that is empty or does not start at `$`,
is refused with the engine's own code and site and the verb invents no
finding shape of its own. The lists are read from the written tree, so
a `hide()`d deny still denies. Two consequences: a role model that
`close()`s its role vocabulary must declare `deny?` in it, or the
template's optional key is `[aontu/closed]` for every role; and a key
containing a dot is unreachable, as it is for `get`, while a role is
one key, looked up as written. The gate answers
about the path and says nothing about where the value is written: a
path reached through a reference is `set`'s business, which appends
there and refuses `--in-place`.

**TypeScript only, as a spike.** `ts/src/allow.ts` and the verb in
`ts/src/cli.ts`, held by `ts/test/allow.test.ts` and the `cli-allow`
block of `ts/test/cli.test.ts`; `docs/reference-api.md` has the verb
with tested transcripts, `docs/how-to/gate-changes-by-role.md` the
recipe, the skill its verb line, and use case 18
(`use-cases/18-role-permissions`) a closed role vocabulary over a
service model with an agent skill that asks before it writes. The Go
port does not have the verb and no shared spec mode pins it, so it is
not landed under ADR-001: `go/allow.go` with its CLI verb, and a
five-column `allow` mode in `test/spec/allow.tsv` probed in both
ports, are what would land it. `sketch/ALLOW.0.md` is the note.

### BREAKING: a bundled key that names a type is CamelCase

Every bundled model's landing key is capitalised, so the case of a path
part tells a reader what it names:

```
@"aontu:system"   ->  $.aontu.System.Port, .Component, .Service, .Semver
@"aontu:view"     ->  $.aontu.View.Figure
@"aontu:code"     ->  $.aontu.Code.units
@"aontu:profile"  ->  $.aontu.Profile
```

**The scheme name is unchanged.** `@"aontu:system"` still loads the
model; only the key its content lands under moved. A source name and a
path are different things.

**To migrate:** capitalise the landing key — `$.aontu.System.Service`
where you wrote `$.aontu.system.Service`, and `aontu: Code: units: [...]`
where you wrote `aontu: code: units: [...]`. Both fail loudly.

It is a **convention and only a convention**: a user's own schemas are
neither checked nor warned about, and `aontu vet` gains no finding for a
lowercase `type()`. Rationale in
[#190](https://github.com/aontu-lang/aontu/issues/190).

### FIX: the path of a conflict is the field to edit

A conflict reported through an **included** schema named the wrong path,
and a different wrong path in each port:

```
@"aontu:system"
p: $.aontu.System.Port & { direction: 1 }

TypeScript was:  $.p.system.Port.direction
Go was:          $.p.direction.Port.direction
both now:        $.p.direction
```

A value reaching the meet by reference carries a path re-based onto the
referring field. Both ports already agreed that a meet belongs at the
slot it was driven at, but applied that only when the operand's path was
a strict PREFIX of it — and the corrupt path is not shorter than the
right answer, so the guard never fired. A meet of two operands now takes
the slot; a single-operand nil (a residue, a closed key, an `--at`
finding) keeps its own path, as before.

**A conflict inside a spread template now names the instance.**
`services:&:{port:integer}` against `services:{auth:{port:"80"}}`
reported `$.services.port` — the template's position, which is not a
path in the document — and now reports `$.services.auth.port`, the field
a repair loop edits.

Five `err`-mode rows in `test/spec/error.tsv` pin the path itself, which
no row did before: `errc` rows compare the error code, and the codes
always agreed. Rationale in
[ADR-030](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-030--the-path-of-a-meet-is-the-slot-it-was-driven-at).

### BREAKING: a bundled model lands under `$.aontu`

**Including a vocabulary used to take a root key you probably wanted.**
`aontu:system` defined `system:`, `aontu:code` defined `code:`,
`aontu:profile` defined `profile:` — all ordinary names a document has
its own use for, and the collision was silent, since the two would
simply unify.

Everything an `aontu:` model defines now lands under one key:

```
@"aontu:system"   ->  $.aontu.System.Port, .Component, .Service, .Semver
@"aontu:view"     ->  $.aontu.View.Figure
@"aontu:code"     ->  $.aontu.Code.units
@"aontu:profile"  ->  $.aontu.Profile
```

One reserved key instead of seven, named for the language rather than
for a domain, and `$.aontu` anywhere tells a reader at once that it is
not the document's own.

**To migrate:** write `aontu: Code: units: [...]` where you wrote
`code: units: [...]`, and `$.aontu.System.Service` where you wrote
`$.system.Service`. Both fail loudly — a reference that no longer
resolves, and a renderer that finds no units.

**Coverage got a better rule with it.** The dead-path walk excluded
exactly the `code` node, so a document including a *vocabulary* had its
`$.system` or `$.profile` reported as dead model. The exclusion is now
the whole `aontu` namespace: nothing under it is the user's model.

Rationale in
[ADR-029](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-029--a-bundled-model-lands-under-aontu-not-at-the-document-root).

### `aontu:system` gains `Semver`

A version (semver.org 2.0.0) as an **ordered tuple** — major, minor,
patch, pre-release — **with the tail defaulted**:

```
v: $.aontu.System.Semver & [1]   ->  [1, 0, 0, ""]
v: $.aontu.System.Semver & [1 2 3 "alpha.1"]
```

A list, not a dotted string and not a map. A version is compared
rather than read, and the comparison runs component by component from
the left: `"1.10.0"` sorts below `"1.9.0"` as text, and a map has no
order of its own to compare along.

**Leading zeroes need no rule**: the numeric parts are integers, and
`01` is not a distinct integer literal, so the spec's "MUST NOT contain
leading zeroes" is impossible to write rather than merely forbidden.

**The pre-release check is the alphabet, not the structure**, and the
vocabulary says so. The spec's grammar is dot-separated identifiers,
which as a regex is a quantified group containing a quantifier — a
shape `re()` refuses outright (`constraint_pattern`) for backtracking
exponentially. So `"beta_1"` is refused and `"alpha..1"` is not.
Carrying the pre-release as a list of identifiers would check it in
full, and is the change to make if that matters more than `[1]` does.

**Build metadata is not carried.** The spec has it, and also says it
MUST be ignored when determining precedence — so a type whose purpose
is comparison is the wrong place for it.

Additive: the vocabulary's canon-hash moves, as it does for any change
to a bundled model.

### BREAKING: `std/system` and `std/view` are `aontu:system` and `aontu:view`

**The engine bundled seven schemas under two naming schemes; now there
is one.** Every language-supplied schema is named under `aontu:`, and
`std` is retired:

```
std/system, std/system.aon  ->  aontu:system
std/view,   std/view.aon    ->  aontu:view
```

The prefix is not decoration: it is a spelling no relative path,
package name or module path can produce, which is what makes such a
name unshadowable. `std/system` was an ordinary relative path, and the
engine carried a second resolution leg to match it. That leg is gone.

**`std` retires as a root key too.** Retiring the prefix but keeping
the key would leave the word in every document that used the
vocabulary. The key every bundled model lands under is `aontu`, per the
entry above, so `$.std.Port` is now `$.aontu.System.Port`.

The `.aon` spellings go with it: the scheme is not a directory, as was
already true of the other five models.

**To migrate:** rewrite `@"std/system"` as `@"aontu:system"`,
`@"std/view"` as `@"aontu:view"`, and `$.std.*` as `$.aontu.System.*`
(or `$.aontu.View.*`). Both are loud — an unknown source, then an
unresolvable path.

Both vocabularies are now held to the formatter, having joined the set
that check iterates, and are reformatted; their canon-hash pins move
with the root key. Rationale in
[ADR-028](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-028--every-language-supplied-schema-is-named-under-aontu).

### BREAKING: the list generator is named `each` again, and `_ & t` is its bound

**`form` was a coinage for a function whose natural name had just been
freed.** With the meet-only `each` retired (below), the one list
generator is now called `each`, and the template says which job it is
doing:

```
each(d, t)      the element IS t                     construction
each(d, _ & t)  the element is the child MET with t  bound
each(d, _)      the element is the child             members as a list
```

`_` was already the language's word for "the value here"; mentioning
it keeps the source child, leaving it out replaces it. The idiom is
documented under "The `_ & …` idiom" in
[`docs/reference-language.md`](docs/reference-language.md).

Both ports refuse `form` with `unknown_function`.

**To migrate:** rewrite `form(...)` as `each(...)`. Nothing else
changes: the semantics, the order rule, the member rule, staging and
the hole's owner are all the function's own and are untouched.

`each_data` returns to service and `form_data` retires; its released
meaning is unchanged, and the registry keeps both rows, being
append-only. Rationale in
[#189](https://github.com/aontu-lang/aontu/issues/189).

### BREAKING: `each` is removed, `form` carries the bound

**`form`'s hole already spelled the meet, so the language had two list
generators for one operation.** `form(data, tmpl)` binds `_` to the
source member and replaces it; putting that member back into the
template recovers exactly what `each` did:

```
each(d)     ->  form(d, _)
each(d, t)  ->  form(d, _ & t)
```

Both ports now refuse `each` with `unknown_function`. The count of
built-ins falls from forty-three to forty-two.

This was probed before it was decided, not after: `each`'s whole
surface — both arities, kind, map, preference and constraint
templates, empty bags, generation over a generator, the
spread-augmented snapshot, a hole as the data argument, the member
rule, code-point key order, staged canon, composition under `sum` and
`join`, and every refusal — was run in both spellings, through both
engines, in both modes, and the derived graph with it. Every value
agreed. `test/spec/gen-each.tsv` is gone; its rows are now
`test/spec/gen-form.tsv`'s "THE BOUND SPELLING" section, with their
expectations unchanged, which is what makes this a spelling change
rather than a behaviour change.

**To migrate:** rewrite `each(d, t)` as `form(d, _ & t)` and `each(d)`
as `form(d, _)`. The refusal is loud — an unknown function, at the
call — which is why the removal was taken on its own rather than
alongside any renaming of `form`: moving the name `each` onto `form`
would leave existing calls parsing and silently changing from a meet
to a replacement.

`each_data` is retired but stays registered in
`test/spec/errcodes.tsv`, which is append-only; a non-bag argument now
answers `form_data`. Rationale in
[#189](https://github.com/aontu-lang/aontu/issues/189).

### `aontu fmt`: the repeat stops at a record

**A four-key prefix in front of a one-word fact says nothing, and the
formatter was writing seven of them in a row.** `field` in
`test/system/rb-solar/model.aon` became a map keyed by column name, and
`fmt`'s repeat-the-prefix rule descended into it without end:

```
entity: planet: field: id: name: "id"
entity: planet: field: id: json: "id"
entity: planet: field: id: kind: "string"
entity: planet: field: id: required: true
entity: planet: field: id: pk: true
…
```

**The descent now ends at a record** (FMT.0.md §3.4, amended). A record
is a braced map of several entries, every one of them a value rather
than another map — a field, an error, a row. The prefix still reaches
through a map that HOLDS maps, because those keys are a path and a line
carrying all of them says where in the tree it is; where the descent
reaches a record instead, the record is written as a braced block under
the prefix:

```
entity: planet: field: id: {
  name: "id"
  json: "id"
  kind: "string"
  required: true
  pk: true
}
```

Three things bound the change:

- **A one-entry map is a chain at every width** (D1) and is not a
  record; nor is a map holding a spread, which D1's exception already
  spells its own way.
- **The block replaces a descent and never rescues one.** The deeper
  repeat is asked for first, and the block is written only where that
  repeat would have worked — so a record holding a list too wide for the
  longer prefix, or a value that spans lines, fails as it always did and
  its statement is a braced block by the existing rule. The rule can
  shorten a spelling and never lengthen one.
- **The statement's own map is not reached by a descent.** A flat
  `server: host:` / `server: port:` is the rewrite the repeat exists
  for, however many facts it states, and a chain head does not change
  that: `a: b: { c:1 d:2 }` too wide is still `a: b: c: 1` and
  `a: b: d: 2`.

Both ports, one behaviour: `test/spec/fmt.tsv` gains seven rows, and the
bundled `aontu:lang/go` and `aontu:lang/typescript` profiles are
reformatted — their escape and primitive tables are records, and read as
tables now rather than as nine repetitions of `str: escape:`. **Four
committed documents and four doc fences move with it**; anything else
held to `fmt --check` will report drift until `aontu fmt -w` has run
over it. X-2 in FMT.0.md §11 records the evidence, and is still decided
the same way: no cap on the NUMBER of entries a statement repeats over.

## Go 0.1.19 — 2026-09-07 · TypeScript 0.61.0

### `aontu fmt` formats a generator

**A generator was the one place aontu was hardest to read and the one
place the formatter would not go.** `fmt` refused any file that was not
`.aon` or `.aontu`, by name — the right call when the alternative was
reading a `#-` template as a document and discarding every output line
as a comment — and the cost was a template surface whose marker lines
carried a tree nobody could see the shape of. `rb-solar`'s nine
generators were nine hundred lines of aontu at column zero.

A file whose extension is not `.aon` is now a GENERATOR, as it already
is for `render`: `fmt` desugars it, formats the document its marker
lines carry, and resugars, so what comes back is a generator. It cannot
discard an output line, because the resugaring writes every one of them
back. `--marker` names the marker for a language the table does not
know, exactly as it does for `render` and `template`.

Two rules are this surface's own (FMT.0.md §3.14):

- **The marker stands at the left margin, and the aontu is indented
  after it.** The round trip used to write the indentation before the
  marker, so a marker line sat where its output would
  (TEMPLATE.0.md D2, amended). Reading is unchanged and stays generous —
  a marker after leading whitespace is still a marker — so a template
  written the old way desugars to the same document; what moves is the
  spelling the round trip answers, and `template --check` names the
  difference. **Every committed generator is reformatted in this
  release**, and a generator held to `template --check` elsewhere will
  report drift until `aontu fmt -w` has run over it.
- **Every line of output is held on a line of its own.** In the document
  a line of the target's file is a quoted string like any other, and the
  packing budget would fold three of them into one `[...]` — three lines
  of output written as one.

**A file with no marker line in it is still refused by name** (FMT.0.md
§9's boundary, unmoved): a `.json`, `.yaml` or `.toml` include is
another language's file, and the marker is the evidence that a file was
written to carry aontu at all.

### A new tree at the top level stands apart

`fmt` now puts one blank line above a top-level statement that takes
more than one line to write, and one below it. A document states several
things — a service, then its entities, then its errors — and where one
of them is a tree rather than a line, the eye finds it by the space
around it.

What counts as a tree is measured rather than guessed: the statement did
not fit on one line. So `a: 1` beside `b: 2` is left where it is. The
gap opens above the statement's own comments, so a note travels with
what it describes, and the rule is the root's alone — below it a blank
line is the author's and nothing else.

**Documents already in the agreed form may change on this release**: the
formatter's own corpus of 442 documents moved by this rule alone, and
`fmt --check` in CI will report them until `fmt -w` has run.

### Both ports, and the shared suite

`ts/src/format.ts` and `go/format.go` function for function, as
`ts/src/template.ts` and `go/template.go` already were. Two new modes in
`test/spec/fmt.tsv` — `fmt-template` and `fmt-template-lint` — and rows
for the gap rule, every expectation obtained from both engines. The
bundled `aontu:code` model is reformatted by the gap rule and stays
`fmt`-clean and lint-clean in both ports.


## Go 0.1.18 — 2026-09-07 · TypeScript 0.60.0

**A pin that could miss a change of meaning is the headline.** `aontu
hash` reported NO CHANGE for two documents that refuse and admit the
same input, wherever a schema used an alias as a spread template — the
idiom the alias feature exists for. The hash form is not canon, and it
was rendering an expanded alias through canon, which drops exactly the
`close()` and the marks the hash form exists to add. Anyone pinning such
a schema has a pin that moves on this release, and should re-pin: the
new hash is the one that discriminates.

The other three are a schema that could not mention a checked link, a
termination bound that had never once fired, and a Go-only deadlock
between a mark wrapper and a list inside it. Every fix is in both ports
with rows in the shared suite.

### The canon-hash was blind to `close()` and the marks at an alias template

**`aontu hash` could report no change for a change of meaning**, which
is the one direction a pin must not fail in. An alias reference left
standing in a spread template canons as the value it names — that
landed on 2026-09-06 — but the HASH FORM was rendering that expansion
through the reference's plain canon, and plain canon drops exactly the
two things the hash form exists to add: `close()`, and the `type` and
`hide` marks. The declaration that carried them is erased by the alias
filter, so what the wrappers said was lost outright.

`%A = close({n: string})` and `%A = {n: string}`, both used as
`box: [&: %A]`, hashed to one string while refusing and admitting
`{n: "x", z: 1}` respectively; and neither matched its own longhand
twin, which `sketch/ALIASES.0.md` §4 requires. Both renderers now
recurse into the expansion carrying the inherited marks, so a wrapper
is emitted where the alias body starts, exactly as for a value written
longhand. A reference with no expansion is untouched: a plain `$.A`
still spells its path, and the key it names is in the hash form in
full.

What it was hiding, measured: the engine's own bundled `aontu:code`
vocabulary is built from `close()`-marked aliases used as spread
templates, and its hash form carried **139** `close()` wrappers before
the fix and **592** after. The row that exists to stop that vocabulary
drifting was pinning it with 453 closednesses erased; it is re-derived
here, and any document whose schema uses this idiom gets a new pin.

Both ports. `use-cases/BUGS.md` §60, pinned by fourteen new rows in
`test/spec/alias.tsv` — each longhand twin the pin must now match, the
closed/open pair that must now differ, and the two evaluations that
show the difference is real.

### A schema may now mention a link

`type({from: refer($.std.Port)})` — a vocabulary that says a field is a
checked reference — did not evaluate. It raised `mapval_no_gen` naming
the DEFINITION, a path mentioning neither the link nor the field, and
the same shape written with `integer`, `path()` or `min(1)` in place of
the link worked. G4 phase 4 recorded the cost; this pays it.

An ADDRESS-LESS `refer()` is now DONE, as `string` and `min(1)` are,
and as `rel()` has been since it was written. It has nothing to check
yet and nothing to refuse, and the meet re-activates it the moment a
value arrives, because map merges build the conjunct regardless.
Leaving it not-done read as "keep offering it the chance", but that is
the job of the OTHER pending state — an address whose target has not
appeared — which is unchanged and still what reaches the pass where
existence is decided. Not-done here bought nothing and cost the schema
idiom: the definition never settled, so its `type()` mark never
transferred, so generation could not skip the marked subtree.

The type still flows into the target, and an unmet link is still an
unfulfilled requirement its enclosing map cannot generate.

Both ports. The Go port needed a second line with it: its pending
branch called `notdone()`, which is a no-op on a value already DONE, so
an address whose target was missing inherited DONE through `reshape()`
and never reached the deciding pass — it now assigns, as TypeScript
always has. aontu-lang/aontu#172, pinned by seven new rows in
`test/spec/refer.tsv`.

### The recursion design's second termination bound is live

`RecurseVal.xc` — the per-expansion count `RECURSION.0.md`'s
termination argument rests on — read **0 at every expansion**, in
healthy documents as much as pathological ones, so `recursion_budget`
could never fire. `bumpRecurse` stamps the count onto every residual
inside a freshly cloned level, and a freshly cloned level holds the
definition's references *unresolved*: there was nothing to stamp.
`containsRecurseOf`, two functions away, already takes the right
reading in its own words — "a raw reference to the target IS the
recursion, minted or not". `bumpRecurse` now takes it too, seeding the
reference; the mint sites read the seed and the clone carries it. A
healthy recursive document now charges 0, 1, 2 — one per data level,
which is the invariant.

This does not close `use-cases/BUGS.md` §57. The bound is live and
still inoperative, for a reason now measured rather than guessed: it
gates on `ctx.budget.depth`, the same constant `unify_cycle` uses for
the unify call stack, and the stack necessarily goes deeper — so
`unify_cycle` fires first at every budget tried. Giving bound 2 a
constant of its own is a change to a spec-visible trust number, not a
defect fix, and would make the runaway *refuse* rather than converge.
Both ports, pinned by a direct assertion in each.

### Go: a mark wrapper is transparent to the reference walk — for a list too

A pending `hide()` or `type()` is walked *through* when a reference
path passes its position: the wrapper only marks, and its argument is
the structure the path names. The Go arm implementing that admitted a
**map** argument only.

```aon
rows: hide([{n: "a", o: .n}])
```

TypeScript answers `{"rows":[{"n":"a","o":"a"}]}`. Go answered
`{"rows":hide([{"n":"a","o":.n}])}` and refused to generate — opposite
exit codes on a document neither port reports as wrong. `.n` walks
`[rows, 0, n]`; the walk reached the wrapper at `rows` and could not
take the `0` through it, so the reference never resolved, so the list
never settled, so the wrapper never settled: the deadlock this arm
exists to break. TypeScript's twin has always tested
`peg[0].isMap || peg[0].isList`, and `markedChild` beside it has taken
both since it was written.

This closes `use-cases/BUGS.md` §63, whose account named `hide`, the
spread and a staged producer — none of which is involved: the minimal
repro has no spread and no staging in it, and every entry in that
entry's boundary table follows from the one gap. A staged transform can
keep its scaffolding in a hidden key again, which is the spelling use
case 15 had to drop.

## Go 0.1.17 — 2026-09-07 · TypeScript 0.59.0

The use-case corpus had never been run under the Go port. Running it
under both is the whole of this release: ten cross-port divergences,
fixed rather than recorded, and in three of them the canonical
TypeScript port was the one that was wrong. CI now runs the corpus
under both engines, so the class cannot accumulate again.

**One behaviour change to be aware of.** A `match(_)` written outside a
generator's template — the discriminated-union idiom — no longer fires.
It never validated anything (see below); the Go port answered
`verdict: valid` for every document put to it, and the answer is now
`incomplete` in both ports.

### A `match(_)` used as a schema accepted anything

The placeholder rule puts the peer INTO a call holding a hole and does
not keep it as a constraint on the way out: `upper(_) & hello` is
`"HELLO"`, not `"HELLO" & "hello"`. That is right for a transformation.
Applied to a schema —

```
Placed: close({ type: "order.placed" total_cents: integer & min(0) })
Event:  match(_, { type: "order.placed" }, $.Placed)
```

— the document is consumed selecting the arm and then never checked
against it, so `vet --at '$.Event'` answered `verdict: valid`, exit 0,
for `{"type":"order.placed","total_cents":-5}`. And for every other
document, including one matching no arm at all.

A match now fires on no unfilled hole, in either port: the call
residuates and the run says `verdict: incomplete` with
`[aontu/conjunct]`. A hole inside a generator's template is untouched —
the generator fills it at each destination, so the scrutinee is a value
by the time the match runs, and `match(_, small, {...}, large, {...})`
inside a `pack` works exactly as before.

TypeScript never reached the rule here, because `MatchFuncVal.unify`
gates on its driven arguments alone. That accident was the safe answer,
and it is now the decided one.

### A reference's copy owns what the source has settled (ADR-025)

`items: [&: $.entities.User]` over a `close({...})` target reported the
second element's bad email at `$.items.0.email` in TypeScript and at
`$.items.1.email` in Go. The Go answer had been recorded as the correct
one and the difference as a TypeScript-only defect. It was neither:
with two bad elements and a good one between them, TypeScript reported
both findings at the FIRST element's path and Go both at the LAST. With
the bad element last, the wrong index and the right one are the same
number.

ADR-005's rule — nothing path-dependent may be shared between two
destinations, or the first destination's resolution answers for them
all — had been applied to spreads, generators and filter conditions and
deliberately withheld from reference resolution. A reference is a
destination: all three elements held the one `close()` argument map,
each rebased its path as it resolved, and the constraint inside carried
whichever element had touched it.

A reference's copy is now the per-destination instantiation clone,
**except of a target with a staged call standing anywhere in it**. A
staged call has not decided: its arguments are still being driven at
its own site, and a copy that owned them would drive its own set at the
referring position instead — a relative `.side_effect` inside a
`match()` would read the referring field's siblings, and an alias
naming an `emit` rule table would read its recursive `%w` as a
self-reference. The copy shares what the source is still settling, and
owns the rest. That exception is also what keeps the `move()`/`copy()`
ghost rows pinned: every one of them copies a target holding a pending
`key()`.

### A disjunct trial's sandbox does not outlive the trial

`vet` called an incomplete document invalid, and the extra findings it
reported were the conflicts of arms the language says drop out.

`DisjunctVal.unify` tries each member with `err` and `_trialMode`
swapped on the context it was handed, and restores them in a `finally`.
Contexts are made with `Object.create(parent)` and cached per
(parent, key), so both are normally INHERITED — and assigning them, the
restore included, creates own properties that shadow the ancestor for
every later pass. A child context that had run a trial of its own could
no longer see the trial its PARENT was running: the refusal landed on
the meet's real error list, and the losing member was kept as though it
had survived. The restore now DELETES what it found inherited.
`FuncBaseVal.trialUnify` carried the same shape and gets the same
treatment. Go was right here all along.

### A bag records its refusal and walks on

Go's `MapVal.Gen` and `ListVal.Gen` RETURNED at the first child that
could not generate unless the run was collecting, where TypeScript
files the refusal and breaks its own key loop so sibling subtrees each
contribute a finding. The whole walk aborted at the first refusal, so
the two ports could report different first failures for one document.
The bags now record and walk on in both modes, and the raise is the
caller's, out of what the context collected.

### The site-attribution family

- **A frame names the file it excerpts, in both ports.** Go resolved a
  frame's offsets against the entry document's text whatever file its
  header named, so a value written in an included file was quoted from
  the wrong document — a caret under an unrelated line.
- **A parenthesised group is sited at its paren**, not at its first
  term, so a refusal in `(a | b) & c` points at the group a reader
  sees.
- **The frame's reader is not the resolver's.** Handing the CLI's
  engine an `fs` gave the error renderer the file it needed and gave
  the include resolver one too, which changed which resolution leg won
  for a path that used to miss the file leg. The renderer takes a
  separate `errfs`; the resolver's answer is unchanged.
- **A pack hole is a position, not a copy.** `pack(src, {k: _})` fills
  the hole with the source child, and the filled value's path must be
  the HOLE's: TypeScript grafted the source's own path on, so `vet`
  reported findings at a path its own `get` verb answers `no_path` for.
- **A finding raised on an anchored meet stands at the anchor's own
  path** in Go, as it already did in TypeScript: `vet --at '$.E'`
  reports `$.E`, not the lifted root `$`.
- **A rank clash surfaces at generation**, rather than a disjunction
  quietly generating one of two equal-rank defaults.

### The corpus should run under both engines in CI

`use-cases/run-all.sh` runs once, against the committed TypeScript
build. It is the only check that exercises the engines the way a user
does — through files, includes, data merges and exit codes — and
running one of them over it is what let this release's whole list
accumulate unseen. The checks take `AONTU`, so a second run against a
`go build` of the same tree is the whole difference; the change to the
`Use cases` job is proposed separately, since it edits a workflow file.

### Also

- `use-cases/BUGS.md` gains §90 and §91, with minimal repros under
  `use-cases/repros/`; use case 03 drops its gap-8 workaround and use
  case 07's `match(_)` probe now reports the same gap in both ports.
- Terminal detection in the Go CLI asks the terminal attributes ioctl
  rather than guessing from the file kind, with build tags covering
  every supported GOOS/GOARCH.
- The Go report's JSON tags are in lexicographic order, asserted by a
  test rather than by hand.

## Go 0.1.16 — 2026-09-06 · TypeScript 0.58.0

**Two source-level changes are breaking**, and both are below rather
than here so that they read with their reasoning: an alias is declared
with `=` and a `%name:` declaration is now refused with a hint, and a
bare string is letters, digits, `-` and `_` — any other punctuation
outside its own syntax is an error rather than text. Documents that
0.57.0 accepted may not evaluate; the refusals name the fix.

The release also carries `aontu render` in full — the code vocabulary,
the fold, the verb, the declaration lowering with the TypeScript and Go
profiles, `replace`/`esc`, provenance and coverage, and a generator
written in the target's own syntax — and the first complete system
generated with it.

### `test/system/rb-solar`: a Rails application, generated

The first full system in `test/system/`: a Ruby on Rails 8
implementation of the
[voxgig-solardemo-sdk](https://github.com/voxgig-sdk/voxgig-solardemo-sdk)
Solar System API, and a human UI over the same data, generated from one
`model.aon` by nine generators. `check.sh` runs eleven checks, and the
two that matter most are other people's code: the reference
repository's own `validate.ts`, unmodified, all twenty of its tests
against the booted app, and its Ruby SDK driving the app through its
real client.

The routes, the migrations, the Active Record classes, both sets of
controllers, the ERB pages, the seeds and the entity-relationship
diagram are all consequences of the model, and `aontu render --check`
holds the committed tree to it. What is hand-written is only what the
model does not decide: the `Gemfile`, `config/`, `bin/`, the three
Rails base classes and the layout.

Eight of the nine generators are **files in the language they
generate** — `ruby -c` parses the seven Ruby ones, and the eighth is a
Mermaid diagram drawing the ER diagram of the same model. The ninth is
canonical aontu, because no marker an ERB file can carry is one ERB
itself ignores.

### A reference walks through a conjunct that still carries a mark wrapper

Both ports. Duplicate keys meet, so `T: type({...})` written twice is a
CONJUNCT of two pending wrappers, and one written beside a plain
`T: {...}` is a conjunct too. The reference walk was transparent to a
`type()` or `hide()` only when the wrapper was the whole node, so a
reference into such a key stopped at the conjunct: the wrapper waited
for its argument, the argument waited for the reference, and neither
moved. Generation then reported `mapval_no_gen` at the FIRST referring
child of every consumer — a path naming none of this, while later
children resolved — which is what made it unreadable (#164).

The walk now descends such a conjunct, taking the MEET of what each term
supplies for the segment. `A: integer` in the marked statement beside
`A: 5` in the plain one resolves to 5, not to `integer`, which a
first-term-wins walk would have got wrong. `hide()` has the shape and had
the defect, which the issue had left open.

Found by `aontu-lang/system`'s package-repository specification, whose
schema map is contributed by five documents.

### A residual operator keeps the document it was written in

Go. The fixpoint rebuilds an operator whose operands are not all done,
and the rebuild kept the position while dropping the url — so the value
came out belonging to no file, and the validation verb, whose site ROLE
is exactly "which of the two documents is this in", called a data value
part of the schema at row and column -1. Not the source text: the
operands have been driven, so the value no longer occupies the span that
was written.

This closes #76 (Go naming a document for a value NOBODY wrote), which no
longer reproduced in any shape probed — arithmetic and concatenation
literals, a call result, `set --entry --overlay --in-place`, `why`, and
`vet` over real files. Its ledger entry is removed and the behaviour is
held by rows instead: `vet-minted-arith-operand-unsited` and
`vet-minted-concat-operand-unsited` say a minted value names no file, and
`vet-residual-op-keeps-its-document` says a value that WAS written keeps
its document across the rebuild. The pair reads as one rule — attribution
follows authorship.

### Three parity defects in the Go port, and a coverage gate that could pass a gap

**A residual call at the document root refuses** (#61). `upper($.zz)`
generated `null` in Go and refused with `no_gen` in TypeScript. Under a
map the residue is reported by the bag, naming the key, and a call never
reaches its own generation; at the root there is no bag, and the silent
`nil` became a document indistinguishable from one whose value genuinely
is null. TypeScript refuses through `FeatureVal.gen`, which every
`FuncBaseVal` inherits — the Go arm had copied `KeyFuncVal`'s override,
the one function that is deliberately silent, and applied its exception
to all of them.

**A spread-applied constraint names its two frames in the same order in
both ports** (#63). `a:&:min(3) a:{x:2}` put the constraint first in Go
and the value first in TypeScript, so the caret pointed at a different
site in each. The rule both ports state — the term later in the source is
the primary — was not reached in Go, because its operand comparison
bucketed a CLONE apart from a parsed value, and an applied spread
template is always a clone. TypeScript compares the site url alone, which
a clone inherits. Held byte for byte by a new full-message twin in each
port.

**A signed path segment misses instead of addressing the wrong place**
(#67). `$.a.-0` resolved to element 0 in Go, and `-00` and `- 0` reached
it the same way. A segment is its SPELLING — which is why `$.a.0x0`
addresses the key `0x0` and not `0` — and the negation rule consumes the
spelling, leaving a value Go rendered back into `"0"`. TypeScript pushes
the recorded source text with no fallback, so an unspelled segment is
empty and matches nothing. The key is still addressable, quoted:
`$.a."-0"`.

Also pinned, with no code change: `a.b.c d:1` misses at `$.0` and canons
as `.a.b.c` in both ports (#62), and a call juxtaposed on a call
(#59) and `path()` over a list (#60) refuse in both.

**The ADR-002 coverage gate could report 100 % over a real gap** (#166,
TypeScript). `test/covcheck.js` unions the passes `test/covrun.js` makes
by the key `line:block:branch`, on the stated assumption that those three
identify a branch arm. They do not: Node's lcov reporter writes the arm's
position in that run's list for the file, and the position moves between
runs of an unchanged suite — measured at 42 % of keys over two passes,
with the arms on every one of 8,173 lines identical. An arm untaken in
one pass was cleared whenever its key landed on a different, taken arm in
another, which is how `src/lower.ts:240` passed the gate from the commit
that introduced it until the run that happened not to collide. The union
is now taken per line: a run vouches for a line when every arm it reports
there was taken and it reports at least as many arms as any other run.
The gate reaches 100 % on the first pass with the sound union, and names
the gap without it.

### `aontu template`: a generator written in the target's own syntax

The template surface (sketch/TEMPLATE.0.md; RENDER.0.md P8), in
both ports. One rule: **a marked line is aontu source, and every other
line is a line of output.** The marker is the target's comment token
plus a dash — `//-`, `#-`, `---`, or the block form `/*- … */` where
the language has no line comment — chosen by the file's extension, or
named with `--marker`. A generator is therefore a file in the language
it generates: its compiler parses it, an editor highlights it, and the
output lines sit at the indentation they land on with no delimiter to
collide with the target's own syntax, since a value still reaches them
through `replace`.

`aontu render` reads such a file directly when the entry's extension is
not `.aon`, mirroring the rule that an include's extension decides what
the include is. The new `aontu template` verb prints the canonical aontu
a template means, `--resugar` goes the other way, and `--check` holds
the file to the spelling the two transforms answer — a marker written
without its space, or aontu indented after the marker rather than
before it, is named with its line number. The round trip is a fixpoint
rather than a table of escapes: a canonical
line becomes an output line only when desugaring the rebuilt line
answers the canonical line back, so a line that cannot survive — one
beginning with the marker itself — stays aontu with no new syntax.
Each output line is one string, quoted with a backtick unless the line
holds one, in which case the double quote is used; a backslash is
escaped under either.

**`aontu fmt` now formats aontu source only** (`.aon`, `.aontu`) and
refuses any other file by name, exit 2. A `#-` template parses as
aontu, because `#` opens a comment, so `fmt` previously read one,
discarded every output line as a comment and rewrote the file with exit
0.

### `render --coverage`, and the dispatch trace

What a transform read, and what it did not (sketch/RENDER.0.md
P7), in both ports. Every dispatch now stamps each piece it emits with
the model node it matched and the rule it took, and
`render --format json` carries one trace entry per piece: the piece's
path in the instance, its unit, the node, and the rule — its table's
address, then `#`, then its index there, so a rule set reached by name
reads `$.%wire#0` and one written inline at the call reads `#0`. The
innermost dispatch owns a piece, so a nested rule set that splices
into an outer body still names the rule that wrote the line.
`render --coverage` reports what that leaves over: model paths no
output consumed — the shallowest ones, measured against every path a
reference resolved to — and rendered declarations no rule produced.
`--coverage-at <path>` measures a narrower model than the document
root. The record is off unless it is asked for, and the render's own
`code` is output rather than model, so it is never named. Both
implementations.

### `replace` and `esc` on an `emit` template, and `form`

The rule layer's last two pieces before the renderer's surface
(sketch/RENDER.0.md P6), in both ports. A template may carry a
`replace` map — each key an exact string the body already holds as
target text, its value evaluated against the matched node — and an
`esc` naming the convention every value is escaped by (C/JSON when
absent, `none` the opt-out): one left-to-right scan taking the
longest key, a substituted value never re-scanned, a spliced result
never touched; a key inside another key (`replace_overlap`) and a key
the body does not hold (`replace_unused`) are refused on the template
before any node, and a value that is not text is `replace_value`.
`form(data, tmpl)` is the order-preserving map: one list element per
child, the template instantiated with `_` the source child, replacing
where `each` meets, in the data's order — which `pick(pack(...))`
loses — and skipping what generation skips; it closes the
name-derivation chain, `join(form(split(…), …), "")`. `ts/src/lower.ts`'s
neighbours `ts/src/val/EmitFuncVal.ts` and the new
`ts/src/val/FormFuncVal.ts`, and `go/generate.go`; `gen-emit.tsv` +32,
`gen-form.tsv` (25 rows), `signature.tsv` +1, four codes. The
acceptance is `use-cases/17-lambda-handlers/`: twelve handlers and
their index rendered from one model by the canonical form of
TEMPLATE.0.md's generator, held by `render --check` in both ports.
Both implementations.

### The declaration lowering, and the TypeScript and Go profiles

The renderer lowers declarations (sketch/RENDER.0.md P5), in
both ports: a unit whose profile names a `lowering` — the bundled
`aontu:lang/typescript` and `aontu:lang/go`, or a supplied profile
that says so — renders a `record` as an exported interface or a
struct with JSON tags, an `enum` as an enum or a string type with
typed constants, an `alias` as a type alias, a `const` as an exported
constant and a `func` as a function whose body is its fragment one
level deeper; the unit's `pkg` is Go's package clause, its `imports`
and the references that name another unit are the import lines, and
`code.source` is the DO NOT EDIT banner. Names take the profile's case
style per role over an ASCII word split (a code point at or above
U+0080 rides verbatim), Go's acronym set spells `ledgerId` as
`LedgerID` where TypeScript keeps it, a converted declaration or
parameter name that is a reserved word is renamed with a trailing
underscore and reported, a string literal is escaped by the profile's
table keyed by decimal code point, a reference inline takes the same
identifier rules, and a type form parenthesises by `prec` and
`childPrec` (`(string | null)[]`). Tier 1 in the report is what the
target's type system leaves on the table: every `check`, a Go union or
literal set (`any`, or the shared primitive), an open record, a
default parameter and an abstract function in Go. `ts/src/lower.ts`
and `go/lower.go`, function for function; the two profiles pinned by
hash and generated form in `aontu-profile.tsv`; `render.tsv` +50; the
model set is five. The acceptance transforms are
`use-cases/10-data-model/xf-domain.aon` and `xf-order.aon`, held by
`render --check` in both ports; the walk they take surfaced BUGS §86,
an optional schema key no transform can see, and §87, a refusal
site in the vocabulary whose alias references the two ports spell
differently. Both implementations.

### `aontu render`, the verb and the tool

The renderer's verb (sketch/RENDER.0.md P4), in both CLIs:
`aontu render [--at <path>] [--profile <file>]... [--unit <path>]
[--stdout | --out <dir> | --check <dir>] [--strict] [--format
text|json] <file>` evaluates a document, vets the value at `--at`
against `aontu:code` and folds its units into bytes — one unit on
stdout, every unit below `--out` (all or nothing, realpath-confined,
never deleting), or compared against `--check` (drift listed by path,
exit 1) — with the loss report on stderr, and `--format json` the
whole report. Exit codes mirror `jsonschema`: 0; 1 lossy under
`--strict` or drift; 2 usage or I/O, a refused unit path included; 4
the document or the instance. `--profile <file>` is a profile
document, evaluated under the verb's trust and vetted against
`aontu:profile` as a settled value — `renderProfile(src, opts)` and
`RenderProfile(src)`, new in both libraries — and two files claiming
one language is a usage error. The renderer's own vocabulary is not an
include the document wrote, so `--trust none` still renders. The MCP
tool `render` returns the report and never writes; each port has a
test that its renderer source reaches neither the filesystem nor a
process. `docs/trust.md` records the write confinement;
`docs/reference-api.md` has the verb with tested transcripts;
`docs/how-to/generate-code.md` is rewritten onto `emit` and `render`;
use case 15 is one three-unit instance held by `render --check` in
both ports, and surfaced use-cases/BUGS.md §84 (a named table under
a call) and §85 (a value include that declares an alias).
`render.tsv` +2. Both implementations.

### `render`, the fold: fragments render, under the text profile

The renderer's core (sketch/RENDER.0.md P3), in both ports:
`render(src, opts)` evaluates a document, takes the value at `at` (the
root by default), vets it against `aontu:code` as `aontu vet` would,
and folds `code.units` into bytes; `renderValue(instance, opts)` is
the fold alone, over `generate()` output. Both are exported from the
barrel (Go: `Render` and `RenderValue`). The fold is the fragment
algebra of G9 §3 as the second amendment made it flat: a line is its
depth's pad, its inline pieces joined, and a terminator, with no pad
for an empty text; a bare string is a line at depth 0; a blank is its
terminators alone; a raw block is re-indented line by line unless it
says `reindent: false`; a reference inline is its name, verbatim; and
nothing is trimmed. A `text` escape is verbatim. The vet and the meet
read the SETTLED value, re-sourced through its hash form, so the lines
a transform computed — an `emit`, a `join` — are what the vocabulary
checks and what the fold renders.

Profiles are data that knows its language (D5): a caller-supplied
profile whose `lang` is the unit's, else the bundled profile of that
`lang`, else **`aontu:lang/text`** — the one profile bundled so far,
two spaces of indent and nothing else — if and only if every
declaration in the unit is a fragment or a text escape; the unit's
inline `profile` merges over whichever was found. A declaration in a
language with no lowering is `render_profile`; the TypeScript and Go
lowerings and their profiles are P5. The report carries the three loss
tiers (D7): every fragment is tier 2, a `text` escape and a `raw` piece
tier 3, and `strict` refuses tier 3 (`render_strict`). A unit path
that is absolute, climbs with `..` or repeats another's is
`render_path`; a `text` escape of another language is `render_lang`;
a `unit` filter that names nothing is `render_unit`. The verb, the MCP
tool and the use case are P4. `test/spec/render.tsv`, a new `render`
mode (35 rows); `aontu-profile.tsv` pins the text profile by hash and
generated form; `errcodes.tsv` +5. Both implementations. In Go, a
bundled model's text is now recorded as an included file's is, so a
finding sited in `aontu:code` carries the row and column TypeScript
reports rather than -1:-1.

### A fold sees the members generation emits

`each`, `emit`, `filter`, `pack`, `pick`, `join` and the aggregates
read a bag through one enumeration, and it is generation's: a
`hide()`- or `type()`-marked child is not a member, an alias
declaration is not a member, and an optional key whose value generates
nothing is not one — a filled optional is. Before this each verb had
its own enumeration and none of them asked the mark, so `join($.m,
"\n")` over `m: {a: "keep", b: hide("SECRET")}` wrote the hidden value
into the string the document hands out (use-cases/BUGS.md §79), and an
unfilled optional made `join` refuse rather than fold without it. The
snapshot a verb takes of its data keeps a member's own mark: a
reference still lifts a hidden target — `each($.schema.entities, _)`
under `schema: hide({…})` sees every entity, as before — but a member
marked inside an unmarked bag stays marked in the snapshot, which is
how the fold knows; the Go fold verbs now take that snapshot as the
staged verbs do. Both implementations; RENDER.0.md P2 and G9 phase 0
item 4. `gen-join.tsv` +9, `gen-each.tsv` +4, `gen-filter.tsv` +2,
`gen-pack.tsv` +2, `gen-emit.tsv` +1, `agg.tsv` +2.

### An alias inside a spread template canons as the value it names

A reference inside a spread template is not resolved in place — the
template applies to children that have not arrived — so it stood in
canon as the reference, spelled `$.%u`, which is not syntax (the
grammar refuses `%` in a path segment and the language refuses it as
`alias_in_path`): the canon of `t: {&: %u}` did not reparse, and its
hash differed from the hash of `t: {&: integer}`, which is the same
document. Canon now spells such a reference as the declared value, at
every depth — a nested template, a child of a template, an alternative,
a conjunct — so the two spellings are one canon and one hash: the
erasure the alias design promised, reaching the one place it did not.
A path-dependent template (`%row = {name: key()}`) expands to the
template its children saw, not to the declaration's settled value. The
one reference that keeps its name is a recursive alias's reference to
itself inside its own template, which no finite text can write out;
such a canon does not reparse on its own (use-cases/BUGS.md §82). The
tree is unchanged — the reference still stands and still resolves at
each destination; the expansion is attached after the last pass and
read by canon alone. Both implementations; `alias.tsv` gains the rows,
and the `aontu:code` and `aontu:profile` hash pins moved with it. Found
by the bundled `aontu:code` vocabulary, whose `units: [&: %unit]` is
exactly that shape. The same probe found that the published grammars
have no alias syntax at all (use-cases/BUGS.md §81).

### The `aontu:` models, and the output vocabulary

A name that begins `aontu:` is a language-supplied model, served from
the engine's own table and nowhere else: the memory, module, file and
package legs are never asked, so no file can shadow one, and
`@"aontu:nope"` is refused naming the set — `the language-supplied
models are aontu:code, aontu:lang/text, aontu:profile` — rather than looked for on
disk. Denied under `none`, like every include; recorded in the include
manifest under `std`. This is the resolver leg of MODELS.0.md M0, landed
alone; the rename of `std/system` and `std/view` to `aontu:` names
follows on its own.

Two models shipped under it first, joined by `aontu:lang/text` with the
renderer (below). **`aontu:code`** is the output vocabulary of
declarative transformation (G9 §1 with the fragment algebra of its
second amendment): `code: { source?, units }`, each unit a path, a
language and its declarations — `record`, `enum`, `alias`, `const`,
`func`, a verbatim `text` escape, or a `frag`, a flat list of pieces
each carrying its own depth, where a bare string is a line at depth 0
and no inline piece may hold a line terminator. **`aontu:profile`** is
the schema of a render profile. Both are experimental, `fmt`-clean and
lint-clean, and pinned by canon and hash rows in both ports
(`test/spec/aontu-code.tsv`, `test/spec/aontu-profile.tsv`,
`test/spec/aontu-scheme.tsv`). Both implementations.

### A bare string is letters, digits, `-` and `_`, and nothing else

Every other punctuation character is either syntax, where the grammar
gives it a meaning, or an error where it does not — never silently
part of a string. `a: x=y`, `a: 6/2`, `b: 50%`, `a: >10`, `a: x"y`,
`foo = 1` and the rest were all bare strings, each a well-formed wrong
document; each is now refused with the new code `bare_punct`, which
names the character and points at it, and whose hint says to quote
the value or, for a `<` or `>` that was meant as a bound, to write
`min`, `max`, `above` or `below`. Keys are held to the same rule. The
`>`/`<` parse-error hint stays for the case that is still a syntax
error, a `>` between two values (`a: number > 0`).

`-` and `_` are text. `owner: team-payments`, `on: 2026-09-05` and an
`a-b:` key were errors — the `-` was carved off as the negation
prefix — and are bare strings now; `-` at the start of a run is still
the sign of a number, `1e-2` is still a number, and `+` is still the
sum. Two rows the old rule pinned move with it: `a:6-2` is the string
`"6-2"` rather than an error, and the three rows that pinned a quote
character inside a bare string pin its refusal instead.
`test/spec/op-chars.tsv` is rewritten around the rule, one row per
character, and the rows elsewhere that pinned punctuation in bare text
move with it: a stray `%` (alias.tsv), a marker look-alike such as
`<<<<<<` (merge-conflict.tsv, refused as punctuation rather than read
as a document), `x//y` (edge.tsv), a bare backslash (scalar.tsv) and
`0d-5` (number-tower.tsv, the string `"0d-5"` now). A pair in list
position is held to the same key rules as a pair in a map: `[x=y: 1]`
and `[%a: 1]` are refused rather than generated, and `[%a = 1]` is a
declaration that is not at the top level. Both implementations.

### An alias is declared with `=`

`%name = value` declares an alias; `%name: value` no longer does. The
proposal behind aliases spelled the declaration with `=`, and P1 landed
the colon form instead, on the argument that `%name` was already a
legal key and a colon cost no new operator (sketch/ALIASES.0.md
X-1 and §10). That argument was measured and it was sound, and it lost
anyway, to the reason a declaration should not look like a field: an
alias is a note to the reader of the source, not a key of the document,
and a reader — human or agent — should be able to tell the two apart
without knowing the sigil's rules. So the operator is `=`, and it is an
operator only there: `foo = 1` and `a: x=y` are not declarations (nor
values—a `=` outside a declaration is refused by the bare-string rule
above), and `%name == 1` is not a declaration either.

The colon form is **refused**, with the new code `alias_colon` and a
hint that says what to write. Not read as an ordinary key named
`%name` — which is what the text would otherwise become, and which
would generate a `"%name"` field and leave every `%name` use resolving
to nothing, neither of them saying why. The refusal points at the name.

`aontu fmt` writes `%name = value`, and keeps a colon where it read
one, since a colon after an alias name is now a refused document and
the formatter never changes what a document means. The language
reference, the tutorial, the skill card, the three use cases that name
a repeated shape (01, 08, 12) and the design notes move with it; the
published grammar is untouched, since a declaration is erased from
canon and the grammar covers canon. `test/spec/alias.tsv` gains the
rows that pin the operator, its narrowness, and the refusal. Both
implementations.

### The name is `aontu`: lowercase, no fada

The project was written three ways at once — `aontu` in the command,
`Aontu` through the prose, `Aontú` wherever the Irish word it came from
surfaced — and a project whose claim is that one definition is spelled
one way should manage it for its own name. It is now `aontu`
everywhere it is used as the name: the documentation set, the how-to
guides, the use cases, both READMEs, and the strings the engine itself
prints. The REPL banner, `--help`, the `agentsmd` stanza, the MCP
server's tool descriptions and nine error-code hints all say `aontu`,
and the transcripts quoting them in the docs moved with them.

Two things keep a capital, because both are identifiers rather than the
name: the exported API (`Aontu`, `AontuOptions`, `AontuContext`,
`AontuError`, Go's `aontu.Aontu`) and the Vale style directory. The
rule is in [STYLE-GUIDE.md](STYLE-GUIDE.md) and held by
`ts/test/docs.test.ts` (`the-name-is-spelled-aontu`), which reads the
gated set through the same fence stripper the other prose rules use —
so the API survives and the prose cannot drift back. Both
implementations.


## Go 0.1.15 — 2026-09-05 · TypeScript 0.57.0

### The Go error frame's gutter matches the canonical port's

An error's excerpt numbers its lines in a gutter two spaces wide plus
the number, right-aligned to the widest line number the frame shows.
The Go port used a fixed three-wide field instead, which agreed with
TypeScript only while every shown number had one digit: from row eight
upward the two engines printed the same error with differently indented
excerpts, and the caret — whose indent is the gutter's own width —
moved with it. Every document longer than nine lines framed differently
in Go than in TypeScript.

The rule is now the canonical port's in both. `test/spec/error.tsv`
carries a row per width, and `TestFrameGutterWidth` / `frame-gutter-width`
pin the whole message byte-for-byte in each port against the same
literals. Go only.


### Text: `esc`, `usc`, `rep` and `split`

Four string builtins, and the ones a generator needs: it interpolates
values into literals and derives names from data.

`esc(s, variant?)` makes a string safe inside a literal and
`usc(s, variant?)` reads it back out. A variant names a **convention,
not a language** — several languages share one, and one language has
several. With no variant it is the C escape, JSON canonical, which
covers TypeScript, JavaScript, Java, C, C++, C#, Go, Rust, Swift,
Kotlin, Scala and JSON itself; the named conventions are `sq`, `sql`,
`shell`, `xml`, `uri` and `regex`. Escaping a value that was already
safe changes nothing, and an unknown variant is refused at the call
rather than passed through. `usc` is the left inverse and it is
partial: `usc(esc(s))` is `s` for every `s`, while text with no
original is refused rather than answered with a different string.

`rep(s, pattern, sub)` replaces **every** match; the pattern is the
same portable subset `re` takes, and the substitution is `$1`–`$9`,
`$&` and `$$`. A `$` naming nothing is refused rather than expanded to
the empty string. `split(s, sep)` cuts a string into fields: a plain
string separator is a literal and an `re(…)` argument is a pattern,
empty fields are preserved so `join` is the inverse, and an empty
separator yields the code points.

Both ports spell every convention and both matching loops out by hand
rather than borrowing a host library, because the hosts disagree about
every part of the job: `JSON.stringify` escapes what Go's
`encoding/json` does not, `encodeURIComponent` is not RFC 3986,
JavaScript's split inserts a pattern's capture groups where Go's does
not, and the two read a substitution template differently. 99 shared
rows in `test/spec/str.tsv`, five codes — `esc_variant`,
`usc_malformed`, `rep_pattern`, `rep_sub`, `split_sep` — the four
published grammars, the LSP, and a
[Text](docs/reference-language.md#text-esc-usc-rep-split) section in the
language reference. Both implementations.


### `emit`: apply-templates as an engine builtin

`emit(select, table)` applies a rule table to a selection of nodes. For
every node, in order, the first template whose `match` the node unifies
with is taken and its `body` instantiated against that node; the answer
is one flat list of pieces, and a body element that is itself a list
splices rather than nesting. Inside a body `_` is the matched node and a
relative reference is a field of it, while an absolute reference still
reads the document root. A table is a list of `{match, body}` maps, or
the map itself for a table of one. An empty selection emits nothing,
which is the whole conditional mechanism; no match is an error naming
the patterns tried, rather than a silent copy of the node.

A named table is written as an `emit` whose selection is a hole —
`%wire: emit(_, {match: …, body: […]})` — because a call's template
argument is the one position the language never drives, and a table
written as an ordinary field is evaluated where it sits. Passing the
nodes by call (`emit($.listen, %wire)`) or by meet (`$.listen & %wire`)
is the same dispatch, and a named table may name itself: a rule set that
walks a nested model into nested output. Recursion is bounded by the
selection, which is finite and already in the model.

Six codes: `emit_data`, `emit_table`, `emit_template`, `emit_body`,
`emit_none`, `emit_ref`. `test/spec/gen-emit.tsv`, the reference's
[Transforming](docs/reference-language.md#transforming-emit) section, and
the four published grammars. Both implementations.

### A generator whose data is a hole is filled by its peer

`["a"] & pack(_, {x:1})` could not be written: it answered `*_no_gen` in
both ports, while the unstaged `"hello" & upper(_)` filled as
documented. A hole is never `done` — it is filled — so gating a staged
generator on its data argument being done held the call residual for
ever and the fill was never reached. `pack`, `each`, `filter` and `emit`
now pass a placeheld call through to the fill once a peer has arrived;
against `top` they wait exactly as the hole itself does. Both
implementations.


### `make install`: the clone on `PATH`

`make install` at the repository root puts both builds on `PATH` from
the clone, each by its own toolchain: `make install-ts` links the
checkout as the global npm package (`npm link`, so `make build-ts`
updates the command in place) and `make install-go` runs `go install`
for `aontu` and `aontu-lsp`. Both builds provide `aontu`, so `PATH`
order decides which one answers and `aontu --version` says which did.
The README, the CLI how-to, the API reference and AGENTS.md name the
targets. The from-a-clone command in the README and the API reference
is now `node ts/bin/aontu.js`, the executable entry; the `dist/cli.js`
they named has no entry guard and printed nothing. Both
implementations.

### Generated project state lives under `aontu_meta/`

Everything the tools write into a project now lives in one folder:
the lockfile is `aontu_meta/mod-lock.aon` and the vendored closure is
`aontu_meta/vendor/<module-path>@<major>/`, in both ports; `mod.aon`
and the documents stay at the root, since they are authored. The
resolver reads the project's `aontu_meta/vendor/` and the user cache
as before, `mod tidy` creates the folder, `mod manifest` excludes it
from the published layer, and the `mod` verbs name the old layout (a
root `mod-lock.aon` or `aon_vendor/`) once when they find it, with
the two commands that rebuild the new one; nothing there is read. The
spec fixtures, the shared-modules use case and its repros, the vendor
how-tos, the API and language references, the ontology and
distribution design notes and the progress register moved with the
code, and the `aontu env` design places its pin at
`aontu_meta/version`. Both implementations.

### `aontu lsp` and `aontu mcp`: the servers are verbs

The language server is a verb of the CLI in both builds, `aontu lsp`,
and the MCP server is one of the npm build, `aontu mcp [--root <dir>]`:
the one command on `PATH` is the editor's and the agent's server too,
and a version manager has one thing to resolve. The Go server loop
moved from `cmd/aontu-lsp` into the `go/lsp` package as `Serve`, so
the verb and the binary run one function; the TypeScript verb runs
the same `main` the bin does. The standalone `aontu-lsp` and
`aontu-mcp` binaries still ship and run the same servers, for the
configurations that name them; the Go build's `aontu mcp` says the
server is the npm build's and exits 2. Help text stays identical
across the builds. The editor plugins (VS Code, Emacs, Vim/Neovim)
default to `aontu lsp`; the editor how-to, the LSP page, the agent
how-to and the API reference name the verbs. Both implementations.

### Built binaries and install channels with every Go release

A Go release now carries the CLI as a download, in every shape an
install expects. The publish workflow cross-compiles `aontu` and
`aontu-lsp` for Linux, macOS and Windows on `amd64` and `arm64` (pure
Go, `CGO_ENABLED=0`, `-trimpath`, reproducible archives), one archive
per target with the licence, plus `SHA256SUMS`; builds `.deb`, `.rpm`
and `.apk` packages for both architectures; writes the installer and
the package-manager manifests from the sums (a Homebrew formula, a
Scoop manifest, the winget manifests, an AUR `PKGBUILD` with its
`.SRCINFO`); puts all of it on a GitHub Release at the `go/v<version>`
tag; and pushes the Linux binaries as `ghcr.io/aontu-lang/aontu`. The
build runs with a read-only token and hands the files to a release job
that runs `gh` and nothing else, the split the tag job already makes;
the image job holds the one `packages: write`. New beside the workflow:
`go/scripts/install.sh`, the `curl | sh` installer that checks the
archive against `SHA256SUMS` before placing anything and that the site
serves at `https://aontu.dev/install.sh`; `setup-action/`, a GitHub
Action that puts the binaries on a runner's `PATH` on Linux, macOS and
Windows with no toolchain; and `flake.nix`, the Nix build from source.
`go/scripts/binaries.sh` and `go/scripts/manifests.sh` build the same
set by hand. The README and the CLI how-to list the channels;
docs/release-and-tag.md carries the runbook and what the Homebrew,
Scoop, winget and AUR channels still need. Go module.

### `aontu fmt --lint` -- the style findings (FMT.0.md P4)

`--lint` reports what the formatter points at and never touches, on
standard error, one line per finding as `file:line:col: rule:
message`, and prints nothing else; `--strict` is `--lint` with exit 1
when there is a finding. Two rules, both advice: `style/key-case`, a
bare key holding an underscore or beginning with two capitals, with
the spelling that would follow the form (`credit_cents` ->
`creditCents`, `HTTP_PORT` -> `httpPort`); and `style/repeat`, a map
or list whose shape is written two or more times in the file and is
40 columns or wider, reported once at its first site with the other
sites -- a chain and the braces it stands for are one shape, the order
of a map's entries is not part of it, and a repeat inside a repeat is
the outer one's. The threshold was measured over the use cases. In
the libraries, `format(src, {lint: true})` carries `findings` in its
report (TypeScript) and `FormatWith(src, FormatOptions{Lint: true})`
does in Go; the findings are shared behaviour, a `fmt-lint` mode in
`test/spec/fmt.tsv` with 28 rows.

### The documentation is in the agreed form (FMT.0.md P3)

Every Aontu fence on a published page is what `aontu fmt` writes, and
`ts/test/docs.test.ts` holds it there: 249 of the 264 fences, with the
15 whose spelling is the lesson -- two statements meeting, a split or
reordered document, two writers in a conflict, a lock file, the input
a transcript formats, a template `trim` reads only beside its entries
(use-cases/BUGS.md §78) -- marked `<!-- fmt: keep <reason> -->`, a
directive the style guide now carries beside the test directives. A
kept fence must still be a fixed point of the formatter, and the gate
caps how many there are. Two new pages: "The formatted form" in the
language reference, the form itself in the reference voice, and the
how-to "Format a document", the verb over one file. One tutorial
transcript's quoted positions moved with its fence.

### `aontu fmt` -- the lawful tier (FMT.0.md P2)

The lawful tier (phase P2), which rests on the meet: a map that does
not fit on one line is written as one statement per entry, each
carrying its key again -- `server: host: "0.0.0.0"` / `server: port:
8080` -- and adjacent statements naming one key are merged back into
one map when that fits, because a key written twice is a meet and the
two spellings are one document. Only a plain map in statement
position; an argument, an operand or a list element keeps its braces.
Every such rewrite is checked with the engine -- the two spellings
evaluated in isolation must come to the same canon, the same kinds of
failure and the same outcome of generation -- and a rewrite the engine
evaluates differently is not made: the statement keeps its braces.
That check found two engine defects (use-cases/BUGS.md §76, §77). The
use-case tree is formatted in place (174 files), and the source
positions its checks and READMEs quote moved with the text. Two P1
rules changed on the evidence of the corpus: a call's arguments stay
on one line however wide only when none holds a container, else the
last argument hugs the parentheses (`type(close({` ... `}))`) or the
call is a block, one argument per line; and the author's separators
in a call are kept, a comma or a space, because the parser reads
`must((v) => 0 <= v, "...")` as a run of arguments.

## Go 0.1.14 — 2026-09-03 · TypeScript 0.56.0

### Every verb honours `--text-ext`, and a per-verb test says so

`--text-ext` is the include option that rides WITH the capability:
both answer what an include may read, and a verb that threads one and
not the other refuses under a flag the bare command honours. Three
verbs threaded only the capability, and the ports disagreed in
opposite directions:

| command | was, TypeScript | was, Go |
|---|---|---|
| `view doc --text-ext md` | refused the include | drew the figure |
| `set --text-ext md` | refused, and wrote nothing | wrote the overlay |
| `breaking --text-ext md` | compared the documents | refused, exit 4 |

Fixed by routing every one of them through the shared include-options
helper (`includeOpts` in TypeScript, `aontuForPathTrust` in Go):
`view`'s loader and its three forwards into `why`, `subsume` and the
per-figure options; `patch`'s vet; `breaking`'s `Subsume` call and the
`PolicyCompat` read that finds the document's own mode. `agentsmd` had
the same hole one level down — it listed a document's keys and then
reported an EMPTY shape, because the second evaluation the shape comes
from refused the include the first had honoured.

The test that let this through was a REPRESENTATIVE one: `--text-ext`
was asserted on `get` alone, which proves the road the flag travels
and not the engine at the end of it, and every verb has its own
engine. It is now one case per verb in both ports
(`every-verb-honours-the-text-extensions`), each asserted twice — the
verb refuses the include with no flag, and does not refuse it with the
flag — because an assertion that the flag works, on a verb that never
reads the include at all, passes for the wrong reason. (One case per
verb THEN LISTED: the scope was hand-written until 2026-09-17, when it
became a derived partition of the CLI's own verb list.) The capability's
own per-verb test gained the four verbs it had never named: `reaches`,
`jsonschema`, `view tree` and `view doc`.

`--text-ext` now appears in the reference's list of the options that
apply everywhere, where it was missing.

### `aontu hash` says WHY a document does not stand up (Go)

The Go port printed only `nothing to hash`; the canonical port printed
the engine's own diagnosis under it (the review's finding F), and that
half was never ported. Both ports now print the finding, byte for
byte, for every failure — a conflict, a denied include, an unreadable
extension. Exported as `aontu.EvalFailure`, the Go twin of
TypeScript's `evalFailure`.

### `aontu fmt` refuses a multi-document source, and the refusal is pinned

Two bags at the top level — `{a:1}` then `{b:2}` — evaluate to a LIST
of two documents and format to a single map. The formatter's
self-check catches the difference and writes nothing, identically in
both ports, so no file is corrupted. A new spec mode, `fmt-refuse`,
pins the refusal (`test/spec/fmt.tsv`), and
[FMT.0.md](sketch/FMT.0.md) §9 records what is still open: the
refusal is the right failure and its message is not, since it names a
formatter defect when what it has found is a document class the form
does not cover.

### Release plumbing, and the records that had gone stale

`make publish` staged `ts/package.json` alone after `npm version` had
also rewritten `ts/src/aontu.ts` and `make all` had rebuilt `ts/dist`
from it, so the release commit could claim a version its own source
and build did not. It fails closed — `ts/test/version.test.ts` catches
it in the publish job, before `npm publish` — but it fails after the
tag push, which is the irreversible half. All three paths are staged
now.

Corrected with it: the reference's REPL banners (one still read
v0.53.0) and `vet-action`'s default version; the verb count in
`docs/index.md`; the `view` kinds in `README.md`, `llms.txt` and the
MCP tool table, none of which named `doc` or `lattice`; `llms.txt` and
the grammar card on the grammar files, which have been four since the
ABNF landed; `MODELS.0.md`, which said twice that the formatter does
not exist; the claim in the changelog and in `FMT.0.md` that the
documentation fence gate runs in both ports, when it runs in the
canonical port; and the shared suite's counts in the
capability-review register, which rule 5 of that register says live
there and nowhere else — 103 files, 4,245 rows, twenty-four modes.

### Recorded, not fixed

[BUGS.md](use-cases/BUGS.md) §75: the value an `@"file"` expression
produces DIRECTLY gets a different site in each port — the canonical
port names the `@` where it was written, the Go port names the
included file with no coordinates and an absolute path. Every value
below it agrees. Which port is right is a design question rather than
a typo, and it is open.

### `aontu fmt` -- the source formatter, in the tradition of gofmt

`aontu fmt [-w|-l|--check|-d] <file>...`, in both ports: one agreed
form for Aontu source, so that layout is never argued about and a diff
shows only what changed (sketch/FMT.0.md, phase P1 -- the
syntactic tier). The form: two-space indentation, `key: value` with the
colon tight to the key, no commas between entries (they stay in a
call's argument list), braces only where the language needs them -- a
one-pair map is a chain, `a: b: c: 1`, and a one-key map in a list is a
pair element, `[a:1 b:2]` -- containers on one line when they fit an
80-column budget and padded inside braces, `{ a:1 b:2 }`, and as a block
when they do not. Every comment and every blank-line break the author
put between groups is kept; keys are bare where they can be; a
single-quoted string becomes double-quoted unless it holds a double
quote; numbers are never rewritten; the formatter never breaks a line,
and keeps the author's breaks inside an expression at their operators.

The formatter reads the token stream the parser reads, so it sees what
the value tree throws away, and it resolves no include: `@"..."` is a
token like any other, and the verb takes no `--trust`. Before it
returns a byte it re-parses what it wrote and compares the two parse
trees; a disagreement is refused as its own defect (`format_check`,
class internal) with both spellings in the finding, and nothing is
written. `--write` rewrites in place, `--list` names the files whose
form would change, `--check` is the CI gate (exit 1), `--diff` prints a
unified diff -- a patience diff, byte-identical across the ports. With
no file the verb reads standard input; with several files it needs one
of those options. Exit 4 for a document that does not parse.

Library: `format(src, {path?}, hooks?)` and `unifiedDiff(name, before,
after)` in TypeScript; `Aontu.Format(src)` and `aontu.UnifiedDiff` in
Go. A new spec mode, `fmt` (`test/spec/fmt.tsv`, 147 rows): both
runners assert the formatted text byte for byte, that it is a fixed
point, and -- where the source evaluates -- that the canon-hash is
unchanged. Gates: every `.aon` under `use-cases/` and
`test/spec/files/` formats to a fixed point in BOTH ports, and every
Aontu fence in the documentation does so in the canonical port, which
is where the documentation gate lives. The lawful tier (repeating the prefix,
`server: host: ...` / `server: port: ...`, which rests on the meet) is
P2 and has not landed; nothing is merged or split yet.

### The grammar, in the notation a person reads, with railroad diagrams

`grammar/aontu.abnf`. The same rules as the GBNF and Lark files, in
RFC 5234 notation with RFC 7405's case-sensitive `%s"..."` literals --
a third consumer of one grammar, and the first written for a READER
rather than a decoder. The language reference publishes it, and draws
two railroad diagrams from it: how a value COMPOSES, and how one is
SPELLED. Whitespace is elided from the figures, as railroad diagrams
conventionally elide it, and the caption says so.

The file is EXECUTED, not merely published. `ts/scripts/abnf.cjs`
reads it into the same expression tree `ts/test/grammar.test.ts`
already builds from the GBNF, so the corpus test, the reachability
walk and the builtin-name check apply to it unchanged rather than
through a second interpreter -- which is also why the reader lives in
`scripts/` rather than in the test: `ts/scripts/figures.cjs` needs it
too. Every canonical-form output in the shared suite parses under it,
and the same ten excluded forms are refused, `@"..."` includes first
among them.

One notation decision is load-bearing: a bare `"..."` literal is
case-INSENSITIVE in RFC 5234, and Aontu is not -- `TRUE` is a bare
word where `true` is a boolean. The reader refuses one rather than
guess which was meant, so the file is `%s"..."` throughout.

The renderer states its palette in hex, which no host page can follow;
the figure generator rewrites each colour to a `--rr-*` CSS variable
with that hex as its default, and fails the build if a rewrite stops
matching -- the arrangement the engine's own SVG figures have with
`--av-ink` and its kin.

### `aontu view lattice`: the value lattice, with a document on it

Both ports, a tenth kind. What it draws is the LANGUAGE, not the
model: `top` at the join, `string`, `number`, `boolean` and `null`
under it, `path()` under `string`, the four numeric leaves under
`number`, and `nil` at the meet -- the same shape for every document,
including the nodes a given one never reaches. That is the point.
Two figures of two models are comparable because they are the same
figure with different annotations; a picture assembled out of whatever
the document happened to contain would teach a reader the shape of
their own file rather than the shape of the language.

What the document adds is a count at each node it reaches. A concrete
scalar counts at its kind, because `superior()` is the lattice's own
answer to which; a kind marker counts AT that node, because `integer`
written as a schema is the node and not a value under it; `top` and
`nil`, both of them values a document can write, count at the
endpoints. A container is walked and not placed -- a map is not a
scalar lattice citizen, and counting one at `top` would put every
document's root there.

A value at no single point is `lattice_unplaced`, and it is a loss of
PLACE rather than of detail: `integer & min(1024)` is a region of the
lattice and `*8080 | integer` is two places at once, so the report
NAMES the paths rather than the figure drawing a node it cannot stand
behind. Profiles `text` and `svg`, `--at` and `--style` as every other
kind, declarable in a view document, and `--max-rows` still refuses at
ten rows even though nothing narrows a figure whose size is fixed.

`test/spec/super.tsv`'s new `super-kind-ladder-canon` is where the
figure's copy of the kind table is held to the engine's: it walks the
whole ladder through `super()`, so changing `kindParent` fails a
shared row rather than leaving a figure quietly out of date.

### The documentation's figures are drawn by the engine

`docs/reference-language.md` drew the value lattice in box characters,
and it was wrong: no `path()`, no `null`, and the four numeric leaves
collapsed into a row of example values. A hand-drawn picture of the
one thing the language is built on is a second source of truth that
nothing checks.

`ts/scripts/figures.cjs` now draws `docs/figures/value-lattice.svg`
with the new kind, `make build-ts` runs it, and `ts/test/docs.test.ts`
refuses a stale commit -- the same relationship the use cases already
have with their own figures through `--check`. The language reference
and `docs/unification.md` show it; `STYLE-GUIDE.md` gains the
rule, which also requires alt text that says what a figure shows.

### `@"notes.txt"` loads a file as a string

Both ports. An include's extension already decided what the file IS --
`.aon` source, or one of the named data formats -- and every other
extension was a refusal. TEXT is the third thing it can mean: `.txt`
needs no flag and unifies as an ordinary string, so
`notes: @"notes.txt"` is the whole of it.

`--text-ext <e>` widens that to a comma-separated list of extensions
without dots (`md,sql`), on every verb, so a document can pull in a
template or a query the same way. A named format keeps its meaning --
`--text-ext json` does not turn a JSON file into a string -- and `.js`
stays refused whatever the flag says, because the extension that means
"executable" is not one a document may reinterpret.

`ADR.md` records the amendment: an extension now names one of three
things rather than two.

### A prose gate, and the copy it found

Documentation. [Vale](https://vale.sh) now runs over the reader-facing
pages in CI (`.github/workflows/docs.yml`, `make prose`), with the
binary and the Google package both pinned by version so that somebody
else's release cannot turn a one-word pull request red. Google's
conventions are the base for everything `STYLE-GUIDE.md` does not
rule on, and every rule set below error level carries the count it
produced on a clean run -- "it reported 30 serial commas, of which 14
were two-item lists after a comma clause" is a reason; "it was noisy" is
not.

The banned-phrase list moved out of `ts/test/docs.test.ts` and into
`.vale/styles/config/vocabularies/Aontu/reject.txt`, which both gates now
read, and the gated page set moved into `ts/scripts/gated-docs.cjs`,
which both gates now run. Two gates over different files, or over
different lists, disagree in silence.

The local gate grew the rules a linter cannot carry: it matches over
joined paragraphs rather than physical lines (these pages wrap at 72
columns, so where a line breaks was a way through it), and it now
enforces em-dash spacing and the aside ration, first person by page kind,
the exclamation ration, and no emoji. Em-dash spacing is enforced here
rather than by Vale for a measured reason: Vale stops skipping fenced
blocks part-way through several of these pages, and reads a dash written
tight against an inline code span as spaced. Eleven findings, eleven
false.

What the gate found, all of it now fixed: 1,180 spaced em dashes
converted to Google's unspaced form; 53 link-list glosses separated from
their link by a full stop rather than a dash; 16 serial commas; 28 uses
of banned phrases, `honest` and `quietly` between them; eight Latin
abbreviations; a stray repeated word in the API reference; two how-to
pages whose frontmatter was not valid YAML, which is what stopped Vale
running at all until it was fixed.


## Go 0.1.13 — 2026-09-03 · TypeScript 0.55.0

### Every use case opens with its model tree

`use-cases/`. Sixteen worked examples had five figures between them,
all of them of the five models that happen to have an edge set or a
version history; the other eleven met a reader with prose and a file
table. Every case now opens with its model tree, drawn by `view doc`
and pinned by its own `check.sh` as text and SVG, and its second
section explains the arrangement -- so the reader meets the shape
before the argument. The five cases with a subject figure keep it,
where the prose that explains it is.

Three findings came out of writing them, all recorded in
`use-cases/BUGS.md`: 72 (an alias through a root-spliced include
strands a `must()`, in TypeScript only), 73 (an alias inside a spread
template leaks into canon as `$.%Name` and moves the hash, both ports)
and 74 (an alias declaration is a key of the root map, so `get --keys`
lists it).

### `%` aliases, put to work

`use-cases/`. Three cases name a repeated shape instead of repeating
it: `%CatalogAddr`, `%Owner`, `%Lifecycle` and `%Description` in
01-service-catalog, `%JobEdge` in 12-relations, and `%Key`, `%Owner`,
`%Description`, `%Date` in 08-feature-flags' `flag-schema.aon`. Every
entry document hashes exactly as it did before, which is the claim the
construct rests on: an alias does not generate and does not appear in
canon, so naming a value changes nothing but the reading. Where an
alias could NOT be used the reason is now written down beside the
duplication rather than left to be rediscovered -- a spread template
(73), a file boundary, and 10-data-model's `must()`s (72).

### `aontu view doc`: the shape of the model itself

Both ports, a ninth kind. Every other figure the verb draws reads a
REPORT -- the edge set, the provenance record, the subsumption order --
so it can only draw a document that HAS links, contributions or peers,
and draws nothing from one that does not. A reader meeting a model
wants the plainer thing first: what is in it, and how it is arranged.

`aontu view doc` draws the document's own key tree. `--at` names the
subtree (default `$`) and `--depth <n>` how many levels below it
(default 3). It reads the anchor walk, which is the walk `get --keys
--types` reads: map keys in code-point order, list indices in order, a
sizing residue and a preference stepped through because neither is a
level of the shape. A leaf carries its canon cut at 32 characters --
the kind of thing it is, not its value -- and a container the depth
bound stops at carries the number of keys not drawn, counted into the
loss report as `depth_elided`. A tree that stopped without saying so
would be the one thing a structural drawing must not be.

Profiles `text` and `svg`, `--style` as every other kind, declarable in
a view document (`kind: doc`, `depth`), and in the MCP `view` tool.
`std/view`'s `Figure` gains `depth` and `doc`, so its canon and hash
rows in `test/spec/std-view.tsv` move.

### `aontu view --style`: a figure's marks say what they mean

Both ports. Every mark a figure makes already has a reason the
extractor established -- a cell is `direct` because the edge is
declared, `closure` because the pair is only reachable, `unmirrored`
because the declared inverse is not written back; an arrow is `upward`
because it runs against the bands; a tree row is `repeat` because the
subtree was drawn earlier. The SVG profile has published those reasons
as CSS classes since it landed, because an SVG cannot be drawn without
saying what each shape is. The `text` profile computed the same
reasons, spent them on choosing a glyph, and threw them away.

`--style` declares the vocabulary in both and turns it on at the call.
One mechanism per profile: SGR escapes for `text`, classes and the
embedded stylesheet for `svg`, nothing for `mermaid`, `dot` and `er`,
whose renderers lay the figure out. `auto` (the default) picks the
mechanism where the destination can carry it -- escapes only when
stdout is a terminal and `NO_COLOR` is unset, and an SVG keeps the
stylesheet that makes it standalone. `none` drops both; on `svg` the
classes stay, since they are structure, and only the stylesheet goes,
which is what a host page wants once it has bound `--av-ink` and its
kin and is embedding several figures. `ansi` and `css` name a
mechanism outright, and asking for one on a profile that cannot carry
it is `view_style_profile` rather than a silent no-op.

Escapes are never written to a file: `--out --style ansi` is refused,
and `auto` resolves to none there. `auto` is resolved by the CLI and
is not a value the library takes -- a library cannot see whether its
output is a terminal, and keeping the decision out of `viewOf` is what
keeps every `test/spec/view.tsv` row deterministic.

THE FIGURE'S TERMINAL IS STDOUT'S, not stderr's. `SetColor` settles
the ERROR FRAMES, which go to stderr, and reusing its answer for the
figure would have got both common cases wrong: no escapes for
`aontu view tree m.aon 2>/dev/null` at a terminal, and escapes into
the pipe for `aontu view tree m.aon | less`. `auto` therefore reads
`process.stdout.isTTY` (the `*os.File` character-device test in Go)
and `NO_COLOR` directly, by the rule no-color.org states and `err.ts`
implements.

THE COLOUR BOUNDARY IS AMENDED, NARROWLY
(`sketch/VIEWS.0.md`, "7. Styling"). Neither mechanism states a
colour: SGR 31 means the colour the reader's terminal calls red, which
the reader chose, and a CSS class states nothing at all -- the
stylesheet reads `var(--av-closure, ...)` so a host page's palette
wins. A hex triple is the thing that cannot follow a theme, and it
stays refused: no truecolour escape, no 256-colour escape, no
`classDef`. A view document still may not carry `style`; a declaration
says which projection, never how it looks, and one that carries it is
refused with `view_document_shape` as any other non-option is.

New codes: `view_style_profile`, `view_style_unknown`.


### `view.ts` imported a bare `path`, which no bundler resolves

TypeScript. `src/view.ts` was the only file in the tree importing a
Node builtin without the `node:` prefix. Node resolves both spellings,
so every test and every CLI run passed; a bundler does not, and the
first thing to build the engine for a browser after the view verb
landed -- aontu-lang/web's playground, which aliases `node:path`,
`node:fs`, `node:crypto` and `node:util` to shims -- failed with
`Could not resolve "path"`. `ts/test/imports.test.ts` now asserts the
tree has one spelling, since a downstream build failure is a poor
detector for a one-word typo.

### Documentation: the source fences carry their language

Fences holding Aontu source across `docs/` and the use-case READMEs
carried no language tag, so aontu.dev rendered them as plaintext beside
identical source that coloured. Every one that is source now says so
(`aon`), which brings it under `ts/test/docs.test.ts` -- parse-checked,
or carrying a stated skip. Two of use case 16's model fragments moved
from indented blocks to fences for the same reason, and its declared-
figure snippet no longer elides with `...`, which is not source.

## Go 0.1.12 — 2026-09-02 · TypeScript 0.54.0

### Subsumption: reflexivity holds for a shared template, a relation and a recursion

Both ports. **Correction** (use-cases/BUGS.md 64, and 28 before it).
Three of the seven use-case entry documents did not subsume
THEMSELVES: a spread template written as a reference (`{&: $.defs.F}`)
or an alias (`{&: %F}`) folded to `sub_path_dependent_spread`, and a
recursion, a relation declaration or a `refer()` target constraint
fell past the subsumption ladder to `sub_unresolved` -- with
byte-identical operands in the finding. Since `breaking` fails on
`undecided`, gating a contract against its own earlier version needed
`--allow-undecided`, which masks the genuine undecideds it exists to
surface.

REFLEXIVITY IS A LAW and identity is the HASH FORM, which
`test/spec/subsume.tsv` already stated: both folds now answer
`subsumes` when the two operands have the same hash form. A nil is the
exception -- it is not a value, so it admits nothing, itself included
-- and two DIFFERENT templates, relations or recursions still fold, so
nothing decidable is swept up. The law runs only where the answer would
otherwise be `undecided`, so the common path is untouched. All fifteen
use-case entry documents now subsume themselves in both ports, and
`use-cases/03-api-contract` gates its contract against itself without
the escape hatch.

### `aontu view layer --edges`: the depends relation over the bands

Both ports. **New option.** The layer figure drew the upward edges
alone -- the violations the bands cannot show on their own -- and now
`--edges upward|all|none` chooses. `all` draws the relation itself,
which is what a reader tracing one module's dependencies wants: in SVG
a downward edge runs from the bottom of its box to the top of the one
it names, a sideways edge dips below the boxes of its band, and an
upward one stays dashed and alert-coloured. `none` leaves the bands
alone. The default is what each profile drew before: `upward` for the
fixed grids (`text`, `svg`) and `all` for `mermaid`, which lays edges
out itself, so no committed figure moves. The text footer names every
edge the option shows, labelled by its direction. A view document
takes `edges` like any other option, and its enumerated values -- like
`order`'s -- are checked there rather than silently falling back.
`use-cases/16-module-deps` commits the drawn-edges figure as
`expected/diagram-layer-edges.svg`.

### The figures report a link the document has not decided

Both ports. **New loss code.** `graphOf` gains `disjunct`, the
positions of links written under an UNRESOLVED DISJUNCTION. Such a link
is not an edge (ADR-007: an unresolved disjunction is not a value, so a
link under one of its arms is not a fact), and the walk was right to
leave it out -- but it left it out in SILENCE, which is the failure the
views exist to avoid. Every figure now reports it as
`edges_in_disjunct` with the positions, so `--strict` refuses a figure
of a document that has not decided. The field is absent when there are
none, so a graph of a decided document is the shape it always was.

### `std/view`: the bundled schema for a figure declaration

Both ports. **New bundled source.** `@"std/view"` serves
`$.view.Figure`, the schema for one view-document declaration: every
option typed, `kind` and the profiles as closed disjunctions, the
counts non-negative. Spread it over the declarations
(`views: {&: $.view.Figure} & {...}`) and a misspelled option or a kind
that is not a kind is refused when the document is evaluated, naming
`std/view` as the other operand, rather than by the verb that reads it
afterwards. It is optional; a view document without it is read the same
way. Like `std/system` the source is served from the engine -- no
filesystem, no package resolution -- and `test/spec/std-view.tsv` pins
its canon and canon-hash in both engines, so the two copies cannot
drift. `use-cases/16-module-deps/views.aon` uses it.

### `aontu view --views`: the figures a document declares

Both ports. **New surface.** A projection that runs in CI belongs in a
file: `aontu view --views <path> <file>` reads a map of figure
declarations out of an ordinary document that includes the model, and
draws every one of them from ONE evaluation. A declaration's keys are
the view options -- the flags without the dashes -- and each names its
own `kind` and the `out` file it draws into, resolved against the view
document's own directory so the gate passes from any working
directory. `views` is the author's key and nothing in the engine knows
the name (ADR-010). Nothing is written unless every figure rendered;
`--check` compares the whole set and names every difference, `--strict`
turns any figure's loss into exit 1, and the exit code is the worst of
the figures'. A declaration that names an option that is not one, gives
a value of the wrong shape, or leaves out `kind` or `out` is the new
`view_document_shape`, reported for every faulty declaration at once
and before anything is drawn; the `poset` is refused there, because it
compares several documents. Library: `viewSet(src, options)`
(TypeScript), `Aontu.ViewSet(src, options)` (Go), returning
`{verdict, views, errors?}` -- the caller writes the files.
`test/spec/views.tsv` (the new `views` mode) pins both ports on the
declarations, every refusal and every figure's bytes.
`use-cases/16-module-deps/views.aon` declares all seven of that case's
figures and its `check.sh` gates them in one run.

### `aontu view --as svg`: the cell-based figures as SVG

Both ports. **New profile.** `tree`, `matrix`, `layer`, `sets` and
`layers` render as a standalone SVG under the design's integer rule:
8 units per character, 20 per line, every coordinate a whole number
from the counts that lay the text figure out, so no font is measured
and both ports emit the same bytes. Each figure carries its own style
block and takes its colours from CSS variables (`--av-ink`, `--av-bg`,
`--av-rule`, `--av-closure`, `--av-warn`, `--av-alert`, `--av-bar`,
...), with defaults where a host page sets none, and a description in
`aria-label`. The matrix fills direct cells, tints the closure, marks
an unmirrored edge and rules the diagonal; the layers draw an upward
edge as a dashed arrow between its boxes; the panels draw their bars
and dots. The node-link kinds stay Mermaid and DOT. **Correction**,
both ports: the `layer` figure of a document with no edges named its
relation as `undefined` (TypeScript) or as nothing (Go); the footer
now reads `# -: 0 downward, 0 sideways, 0 upward` in both. A set name
or element holding a line terminator is refused (`view_line_break`),
as a layer name already was. `test/spec/view.tsv` pins every figure.
Use cases 01 and 16 pin their SVG figures beside the text goldens and
embed them in their READMEs.

### `aontu view`: every figure of the design, drawn by the engine

Both ports. **New kinds, new flags, one verb.** `aontu view <kind>`
now draws the figures of `sketch/VIEWS.0.md` and
`VIEWS-ORDER.0.md` from a finished model, as deterministic text: the
`tree` (as before), the `matrix` (dependency-structure matrix over one
relation, `--order canon|partition`, `--closure`, the `!` unmirrored
mark, a stacked index header at ten rows), the `graph` (node-link, as
`mermaid`, `dot` or `er`, with `--group-by` and `--label` read off each
node, a declared inverse's mirror suppressed, injective `n_`/`nq_`
identifiers and per-code-point escape tables), the `layer`
(architecture bands from a `--group-by` field, in the derived order or
`--layers`, upward edges named), the `sets` panel (UpSet over a set
family: `--sets`, `--member`, `--universe`, `--min-degree`,
`--max-cols`), the `layers` panel (which document wrote which path,
from the provenance record, `--min-size`), the `ladder` (the `why`
record at `--at`, one rung per contribution in rank order) and the
`poset` (the subsumption order over several files, quotiented by
mutual subsumption, covers over the closure, undecided pairs dashed).
Every run carries a LOSS REPORT on stderr (`hidden_contribution`,
`unresolved_field`, `cycle_block`, `cols_elided`, `order_*`; and the
informational `edges_deduped`, `inverse_suppressed`, `crossings`),
which makes the verdict `lossy` and, under `--strict`, exit 1.
`--out <file>` writes the figure and `--check` gates a committed one;
`--max-rows` refuses rather than truncates (exit 2); `--as` picks the
profile; `--at` restricts. Refusals are findings with new codes
(`view_kind_unknown`, `view_profile_unknown`, `view_rows_exceeded`,
`view_line_break`, `view_relation_ambiguous`, `view_sets_shape`,
`view_sets_required`, `view_at_required`, `view_group_required`).
Library: `view(src, options)` (TypeScript), `Aontu.View(src,
options)` (Go); the MCP tool `view` takes every kind but the poset.
`test/spec/view.tsv` pins every kind in both ports. Use cases 01, 04,
08, 12 and 16 draw their figures with the verb, and 16 gains the
architecture layers; `use-cases/tools/diagram.js` is retired.

### The graph walk descends a residual conjunction, and flags hidden edges

Both ports. **Correction.** `graphOf` stopped at a residual
conjunction, so a link inside `unique() & [&: refer(), x]` -- the
shape every checked member list has -- was not an edge, and a
`relations` or `reaches` verdict over such a model could say
`unreachable` for a link the document plainly writes (VIEWS.0.md,
Phase 0). The walk now descends a `ConjunctVal`'s terms at the same
position; an unresolved disjunction stays opaque (ADR-007). Edges sort
on the total key `(at, from, key, to)`, and an edge written inside a
`hide()`-marked subtree carries `hidden: true`, which the figures
decline to draw and report instead. This can flip a `reaches` verdict
from `unreachable` to `reaches`, and the flip is the correction. Two
engine divergences the figures exposed are recorded as
use-cases/BUGS.md 70 and 71.

### `WhyConjunct.rank`

Both ports. **Addition.** A `why` contribution that is a preference
now carries its 0-based `rank` (`*x` is 0, `**x` is 1), the engine's
own number rather than a count of stars in a canon string; absent for
anything else.

### `aontu view tree`: the dependency tree of a relation, drawn by the engine

Both ports. **New verb.** `aontu view tree [--relation <name>]
[--root <path>]... <file>` draws the link graph of a finished model as
the dependency tree a reader of `cargo tree` expects: roots derived as
the nodes nothing depends on, a shared subtree expanded once and
marked `(*)` after, an edge that closes a loop marked `(cycle)` rather
than walked, and labels shortened to the least path suffix unique in
the drawing. A declared inverse pair draws as one edge; a mutual
relation stays two. A relation with no edges (`view_relation_unknown`,
new, class `reference`) and a root that is not a node of the drawn
graph (`refer_unresolved`) are refusals, exit 4, because an empty
tree and a typo are the same file on disk. Library: `viewTree`
(TypeScript), `Aontu.ViewTree` (Go); MCP tool `view`; shared rows in
`test/spec/view.tsv`. It is the `tree` kind of
`use-cases/tools/diagram.js`, ported: use-case 16's three tree goldens
are the acceptance test and now come from the verb.

### A type flow nested inside another one is deferred, not dropped

Both ports. **Soundness.** `refer(t)`/`rel(t)` skip their meet where it
would re-enter a target another flow is already inside — the guard that
stops the evaluator running its own stack out — and the skip took the
flow's RECORD with it. That is sound only when both flows carry the
same type: a nested flow carrying a different one was lost for good,
and which of two flows was the nested one depended on which link the
evaluator reached first. A rule declared on one field and reached
through another node's link therefore held in one declaration order
and not in the other. The record is now written whether or not the
meet is skipped, so the flow lands through `applyFlows` instead of
being destroyed; the guard is untouched. (use-cases/BUGS.md 69.)

### A discarded alternative no longer asserts its types on the model

Both ports. **Soundness.** `refer(t)` and `rel(t)` assert `t` on
another node, and a disjunct member trial was transactional over the
error list but not over the two channels that flow commits through, so
EVERY alternative's assertion landed on the target and the records were
met together — leaving the target more constrained than any single
alternative licenses:

    x: ({k:1, d?: refer({z:1})} | {k:2, d?: refer({w:2})}) & {k:1, d: path($.y)}
    y: {}

answered `y: {"w":2,"z":1}`, the type of the alternative it discarded,
and answered with the engine's internal trial sentinel as an error code
when the two types clashed. A member's flow is part of that member: the
record is staged per trial and only survivors' records are merged, and
the write into the live tree waits for the trial to end.
(use-cases/BUGS.md 66.)

### A conjunct member sits at the junction's own position

TypeScript, restoring parity with Go. `JunctionVal.clone` left its
members' paths to the context cut, so a member reached through a
reference took the map's path instead of the field's — which stamped a
`rel()`-minted link with the ENTITY's key as its predicate, and
`inverse(n)` then looked for a mirror under a relation nobody declared
and called a written one missing. (use-cases/BUGS.md 67.)

### A document that cannot be generated is not blamed on its relations

Both ports. The relation verdict is decided after generation and only
when generation succeeded, and `aontu relations` asks generation first
and reports what it says. An unsettled disjunction used to surface as a
false `relation_inverse_missing` that buried the `disjunct_no_gen` that
actually stopped the document. (use-cases/BUGS.md 68.)

### A sixteenth use case: a layered module graph, drawn as a tree

`use-cases/16-module-deps/` models a codebase's own module graph —
twelve modules across four layers — and enforces "never depend on a
layer above you" with nothing but unification: `rel(t)` flows a
per-layer target shape into every module an edge names, so an upward
edge is a failed meet at the far end rather than a separate checking
pass. Thirteen assertions, including the layering refusal, a cycle
between same-layer modules, and both drawn views.

`use-cases/tools/diagram.js` grows a `tree` kind for it: an indented
dependency tree with derived roots and repeated subtrees elided
`(*)`, in the manner of `cargo tree`. Writing the case found a defect
in the tool's edge collapse — a MUTUAL dependency (`a dependsOn b`
with `b dependsOn a`) folded into one undirected edge, hiding the
shortest cycle a model can have. The collapse is now per key pair;
every existing golden is unchanged.

### The pipe operator is removed (ADR-018)

Both ports. **Breaking**: `|>` no longer parses. It was parse-time
sugar — `x |> f(a)` WAS `f(x, a)`, never in canon — and every
spelling it covered has the ordinary call form. Removed with it: the
operator in both published grammars (`grammar/aontu.gbnf`,
`grammar/aontu.lark`), so a constrained decoder cannot be told `|>` is
legal by the same release that stops parsing it; the
`pipe_target` error code, `test/spec/pipe.tsv`, and the one spelling
that could synthesise an unsited value (patch's span-verification
refusal is now unreachable through `patch` and kept as an exported
seam, `verifiedSite`, unit-tested in both ports).

### Fixed

- The arity message for a zero-argument builtin, in both ports:
  `map(1)` now says "map takes no arguments, but was given 1" — the
  renderer predated the zero-arity builtins (ADR-015's `map()`,
  `list()`, `acyclic()`) and claimed "exactly one argument".

### The builtin call surface is declared, and checked (ADR-017)

Both ports. The signatures of the built-in functions are now DECLARED
in the signature syntax itself (`test/spec/signature.tsv`, one line
per builtin — `pack(d: map|list, template t: any) : map`) and parsed
by a custom tabnas grammar in each port; the arity and positional
tables are derived from the parse, and a runtime signature gate
checks value-mode scalar arguments against the declaration.

- New error code `func_arg` (class `conflict`): a driven argument
  that does not fit the declared signature. Its hint renders the
  signature line and names the offending argument. **Breaking**:
  fifteen refusals that were bare `invalid-arg` now report
  `func_arg` — `upper`/`lower` operands, the arithmetic operands,
  `join`'s separator. Every bespoke code (`pack_data`, `pick_key`,
  `key_level`, the constraint atoms' refusals) is unchanged.
- The LSP now serves `signatureHelp` (the declared signature of the
  enclosing call, active parameter tracked) and renders each
  completion's detail as its signature, in both servers.
- The reference's functions and constraint-atom tables carry the
  exact rendered signatures, drift-gated against the registry.
- The declaration round-trips through both parsers over every line
  (`render(parse(line))` is the line), pinning the two ports to the
  one source. `make sig` regenerates the inlined copies.

### A string is never a path; paths meet by prefix (ADR-016)

Both ports. **Breaking**, tightening ADR-015 below: the string
bridges are gone. The `path(...)` call's own argument is the one
conversion — a string literal converts at capture, and a computed
argument (an expression, a reference to a string) evaluates first and
converts by the same grammar. Text with no anchor converts as
**relative** (`path("a.b")` is `path(.a.b)`, the address the raw
spelling captures; text that spells nothing once anchored still
refuses), so addresses stay buildable:

```aon
accountFor: refer() & path("$.customers." + key())
```

Everywhere else a string stays a string: `path() & "$.a"` refuses as
`integer & "x"` does (the kind no longer promotes), `refer()` refuses
a string address (`refer_address`), and `rel()` refuses string leaves
(`rel_address`). Data documents that carry addresses are Aontu
documents now — a JSON file cannot spell a path — and the corpus's
agent-emitted records moved from `.json` to `.aon` accordingly.

Two path values unify when one spells a **prefix** of the other, and
the result is the longer: `path($.a) & path($.a.b)` is
`path($.a.b)`; incomparable spellings refuse (`scalar_value`);
subsumption follows (a prefix subsumes its extensions). The refer
residual folds after plain values so sibling paths merge before it
settles, a second path peer refines a pending address by the same
rule, and the resolved link is itself a path value — canon renders
every address as the call (`refer(t)&path($.a)`). The string-domain
constraints treat a path as a string with more structure: `re()` and
`length()` check the spelling, and `neq(path($.x))` excludes by path
identity.

### First-class paths and the container kinds: `path(p?)`, `map()`, `list()`

Both ports. **Breaking**: `path(p)` no longer resolves its argument —
it **captures** it. The old meaning (resolve a path expression, the
function form of a reference) was fully redundant: every spelling it
covered has a bare-reference form (`path(x.a)` is `x.a`,
`path("team-pay")` is `$."team-pay"`), and the repository held no use
of it. The new meaning gives addresses a value of their own
(ADR-015):

```aon
a: {b: 1}
emb: $.a.b        # a reference: the value at the path
cap: path($.a.b)  # a capture: the path itself -> ".a.b" stays a name
```

A path value is a scalar under `string` in the kind lattice; meets
are syntactic (by spelling); generation emits the address string;
canon renders the call back. `path()` with no argument is the path
**kind**, which promotes a string that spells an address
(`path() & "$.a"` is `path($.a)`) and settles inside `type()` bodies
— so a vocabulary can declare a path-valued field and plain string
data meets it. `refer()` and `rel()` accept path values as
addresses: `path($.a) & refer()` is the checked link. New error code
`path_address` (class `parse`).

`map()` and `list()` are the container **kinds**: they admit exactly
what `{}` and `[]` admit and default to nothing, where the unit
literals default to empty — the spelling of "a map must be supplied
here", which no earlier form could say. Mismatches reuse the units'
own codes (`map`, `list`); neither function takes arguments (element
constraints belong to the spreads).

Pinned by `test/spec/path.tsv` and `test/spec/containerkind.tsv`;
design in `sketch/PATHS.0.md`.

### The use-case corpus is a CI gate

No engine change; one job added to `.github/workflows/build.yml`.

`use-cases/run-all.sh` drives the real CLI end to end over fifteen
worked models — through files, includes, data merges and exit codes —
which makes it the only check here that can notice a removed language
feature still being used by a model. It ran on contributors' machines
and nowhere else.

The cost arrived with [ADR-014](ADR.md), which removed `id()`: four use
cases — 01-service-catalog, 05-rbac-policy, 10-data-model and
12-relations — were left broken on main while every suite stayed green
and every gate passed, and stayed broken across four merges until #107
and #109 repaired them. The engine was right; the corpus was never
asked. This is the job that asks it.

### `join(coll, sep?)` — the fold to a string

Both ports. The one primitive between a model and a generated file. A
spread can put a separator AFTER each element; putting one BETWEEN N
elements is a reduction over strings, and the language had none — `sum`
is numeric, `+` does not reduce a list, and indexed concatenation needs
the arity known in advance. So a generated SQL column list carried a
trailing comma and did not parse.

```aon
ports: [8080, 443]
addr:  join($.ports, "-")     # "8080-443"
lines: join($.rows, "\n")      # a file
name:  join($.parts)          # concatenation: the separator defaults to ""
```

**It folds with `+` seeded with `""`**, exactly as `sum` folds with
`add` seeded with `0`, and not as a figure of speech: the member
renderer is the function `+`'s own string branch calls, so the language
keeps exactly one answer to "how does a number become text" and the two
cannot drift. No `0d` marker, no `.0` float suffix, a big integer's
exact digits.

`join([])` is `""` — concatenation's identity, the parallel of
`sum([]) == 0` and the opposite of `least([])`, which refuses because
comparison has none. Order is source order for a list and code-point
key order for a map, which is `each`'s rule and `pick`'s.

**Members are validated before the fold**, and the split matters. A
settled non-text member — a map, a list, a null — is `join_member`
(class `conflict`), refused at the member: `+` with a string on the
left *residuates* on those rather than refusing, so folding blindly
would report the failure at generation, naming the whole call instead
of the member. A member that is merely UNRESOLVED is not a join failure
at all; the call stays residual and generation reports ordinary
incompleteness, so `join` can be written in a schema over data that has
not arrived.

The separator must be a string (`invalid-arg` otherwise). A number
would render perfectly well through `+`, and is still refused: the
separator is not a member of the fold but the parameter naming the text
between members, and `pick`'s key argument draws the same line.

One new error code, `join_member`. No grammar change beyond the name
itself. `test/spec/gen-join.tsv`, 47 rows run by both runners.

Downstream, `use-cases/15-code-generation` changed shape: its
transforms now compute the whole FILE rather than its lines, the
host-side fold is gone, and the check that proved the gap — the SQL
golden REFUSED by a real parser — is inverted. The SQL parses, and
`check.sh` opens it in SQLite and asserts the tables and columns the
model describes really exist.

`aontu.lark` also gained `acyclic`, `inverse` and `rel`, which it had
been missing since those builtins landed: its test compared rule NAMES
only, so the alternation could drift. It now gets the literal check the
gbnf grammar has.

### `id()` is removed; `refer()` addresses tree paths

**Breaking, both implementations.** The identity mark gave any node a
second, global name, and every node in one evaluation carrying that
name was unified with every other. It is removed
([ADR-014](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-014--the-tree-is-the-namespace-there-is-no-identity-mark)).

The collision hazard a global namespace implies is not what decided
it. The deciding cost is that **a model carrying an `id()` could not be
instantiated twice**: two mounts of one file were one entity, so a
per-instance override was a contradiction, and the bare `id()` escape
hatch did not help — it names itself by its enclosing key, which is the
same key in both instances. Only the full path disambiguates, which is
the argument.

**What replaces it.** Bringing two descriptions into contact is a
reference, written at one of the two sites:

```aon
catalog: pay: { tier: 1 }
deploy: pay: $.catalog.pay & { replicas: 3 }
```

A contradiction between the views is the same located error the shared
id produced, at the same path, with the same code. The reference is
directional, which is what stops two unrelated models merging because
they chose the same word.

**`refer(t?)` keeps everything that made it worth having** — a link
rather than an embedding, checked existence, constraint flow into the
target — and now takes a tree address:

```
$.services.auth   from the document root
.auth             beside the link itself
..auth            one level up from there
```

Relative addressing is new capability, not a consolation: a link
written `..auth` resolves inside whichever instance holds it, so one
file mounted at two paths gives two self-contained instances.

**The derived graph is path-native.** There is no entity index, because
a node's address is its path. A link's source node is derived from
where the link sits rather than declared by a mark, and `Edge.to` is
the RESOLVED path — a relative address means a different node from each
position it is written at, and an edge set whose far ends were
spellings could not be traversed. The link's own value is still what
the author wrote. `relations` and `reaches` take and report `$.dotted`
node paths.

**Removed:** the `id` builtin (the roster goes 41 → 40); the codes
`id_name`, `id_conflict`, `id_ancestor` and `id_spread`; the identity merge, its
registry and its rider in `unite`; identity's canon and canon-hash
wrappers (two documents that differed only in their ids no longer
differ at all); and the three clearing rules, which existed only to
stop a global name leaking through a reference clone, a `copy()`, or a
spread template. Relation predicates are unaffected —
`inverse(dependedOnBy)` is a vocabulary term, not an address.

`id_ancestor` and its refusal go with the mark. It was added in this
same unreleased cycle, for a document that named a node and its own
descendant one entity and made both engines build a value containing
itself — a host stack overflow with no `[aontu/…]` code, unrecoverable
in Go. Nothing can ask for that shape now: two positions are one node
only if they are the same path, and a path does not contain itself.

**Two long-standing TS/Go divergences close with it**
(`test/spec/divergent.tsv`): Go's derived graph losing most of its
edges on a two-view model, and the id-spread refusal pathed differently
by each port. `AONTU=<go binary> use-cases/01-service-catalog/check.sh`
now passes all 20 assertions.
### `why` says `spread` however the statements are spaced

TypeScript only. `why` annotates a contribution that came from a `&:`
template rather than from the key itself — but only when the template
and the keys were written in ONE statement. Written as two duplicate
statements the template arrives from the other side, and that arm
never marked it, so the same document reported the role or dropped it
on nothing but the author's spacing. The Go port, and this port's own
list twin, already marked both sides.

The two-spread half of that entry is untouched and still open: spreads
written in separate statements are combined before `why` sees them, so
one contribution is shown carrying the merged value at the first
template's position. Separating them means changing when spreads
combine, not what the report walks. Was `use-cases/BUGS.md` §55, now
partly fixed.

### A spread template is applied once, however deep the reference

TypeScript only. A bag with `&: {n: key()}`, read through a reference
four or more levels down, refused with `scalar_value` at a **doubled**
path (`$.a.b.f.x.n.n`) where Go answered — while two and three levels
agreed in both ports. A threshold at four is a fixpoint artefact
rather than a rule anyone wrote, and Go's four-level answer turns out
to be the agreed three-level answer with one more level of nesting,
character for character. Go was right.

The bag loops already keep a template from being applied twice, by
recording which template has been merged into a value. But that mark
is by template IDENTITY, and every value takes a fresh id when it is
constructed — so a reference resolving to a templated bag, which
clones the bag *and* its template, produced a template the mark could
not match. The template was applied a second time over the value the
first application had produced: `n: key()` had answered `"x"`, the
template met that string as though it were a map, and the inner
`key()` answered `"n"`.

A spread template now takes a stable identity that its clones carry.
Was `use-cases/BUGS.md` §50.

### `jsonschema` no longer drops `deprecate()` in silence

Both implementations. `deprecate(x, meta)` exported as `x` alone: no
`deprecated` keyword although 2020-12 has one, and no loss line even
under `--strict` — against this verb's own rule that nothing is
dropped in silence. It was the only silent drop in the export surface.

The flag now crosses, because it is exactly the annotation JSON Schema
has for this. What the deprecation SAYS — the record's `msg`, `use`
and `since` — has no field in the draft, so it is reported as a loss
rather than invented into `description`: the exporter emits no
`description` anywhere, and quietly redefining it as a deprecation
note is a mapping a consumer cannot undo. A record that says nothing
(`deprecate(x, {})`) loses nothing and reports nothing.

`aontu jsonschema --strict` consequently exits 1 on a deprecation
carrying text where it used to pass. Was `use-cases/BUGS.md` §56.

### `match` and `filter` answered differently in the two ports

Go only. A list is a POSITIONAL structure, so a peer of another length
cannot narrow it, and both ports carry the same length gate for a
TRIAL meet. TypeScript's `trialUnify` set the flag that gate reads;
Go's never did, setting it only on the disjunct-member path — so the
gate could not fire from a combinator or from the preference
distribution:

| source | was, in Go | now, both ports |
|---|---|---|
| `match([1,2], [], "hit", "miss")` | `"hit"` | `"miss"` |
| `filter([[1],[1,2]], [])` | every element | none |
| `a: *[]` / `a: [1]` | `{"a":*[1]}`, exit 0 | refused, `empty` |

`match` selected the other arm and `filter` made the **opposite**
selection, both silently and at exit 0 — the silent-wrong-output class,
in the two combinators a transform layer dispatches on, and in the
operator ADR-004 and ADR-011 are built on.

The fix is one flag, saved and restored so a nested trial cannot clear
the outer one. Its reach was the real question, since the same call
drives every `*x & peer` distribution in Go: the preference rows for a
trial peer of a different length were written from the canonical
port's answers and run against Go **before** the change, where they
failed exactly as predicted while the boundary rows passed. After it,
all pass and the rest of `pref.tsv` is unmoved. Was
`use-cases/BUGS.md` §61.

### `pick` and `each` agree on one key order again

TypeScript only. `bagChildren` sorted a map's keys with a bare
`.sort()`, which is JavaScript's UTF-16 **code unit** order: an astral
key is a surrogate pair beginning `D800`-`DBFF`, so it sorted below
everything in U+E000-U+FFFF. `pick` therefore answered in a different
order from `each`, from the map's own canon, and from Go — which sorts
UTF-8 bytes, i.e. code points.

`pick` is the order-preserving projection a generator turns a bag of
records into ordered lines with, so this was one model producing two
different files. It now sorts with `cmpCodePoint`, the order
`ts/src/keyorder.ts` exists to state and the one every other emitting
site in the port already used. `sum`, `least` and `greatest` share
`bagChildren` but fold order-insensitively, so `pick` was the only
observable divergence. Was `use-cases/BUGS.md` §62.

### `vet --at` sees a `%alias` again in the Go port

Both implementations. An anchor is a subtree LIFTED out of the schema,
and an absolute reference inside it — a `%alias` target (`[&: %U]` is
`$.%U`), or a recursive residual's `$.spec.Step` — names a sibling of
the document root the lifted subtree no longer has. Go's reference
walk saw only the meet's root, so an alias-heavy schema under `--at`
was **invalid in Go and valid in TypeScript**: the Go CLI failing
builds the canonical implementation passes, in the verb whose whole
purpose is to be that gate.

Go already had the tree — `Ctx.fixroot`, the settled schema root vet
sets under `--at` — and `RecurseVal.body` already read it. The
reference walk now reads it too, as TypeScript's `RefVal.find` does.

**A site fix rides with it, in both ports.** Each stamped the schema
url onto the lifted anchor alone, so a value reached through the root
fallback carried no url: Go reported `-1:-1` naming no file, and
TypeScript gave the right coordinates while naming no file — against
the rule that every site names the file whose text it excerpts. Both
now stamp the settled schema root, and stamping fills only an EMPTY
url, so nothing read through an include is renamed. Was
`use-cases/BUGS.md` §59.


### An include's extension decides what the file is

Both implementations. `@"file"` read a file, and what the engine did
with the bytes depended on the extension — differently in each port, so
the same document and the same file evaluated to different values.
TypeScript handed every non-`.aon` file back as raw TEXT; Go parsed
everything as Aontu source; `.json` crashed TypeScript with an
unhandled internal error carrying no code, path or site.

[ADR-012](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-012--an-includes-extension-decides-what-the-file-is-aontu-source-config-data-or-refused) settles it with one table, and the table says
which of two things a file is. `.aon` and `.aontu` are **Aontu source**
— the language, with everything in it. `.json`, `.jsonld`, `.jsonc`,
`.json5`, `.jsonic`, `.jsc`, `.toml`, `.yaml`, `.yml` and `.ini` are
**configuration data**, read by that format's own parser:

    port: integer
    hosts: [string]

    @"server.toml"

Every one of those formats maps onto JSON, which is why one word covers
them — a `.toml` file is a map of scalars, lists and maps, and so is
the `.aon` file that unifies with it. What a data format does not get
is the language: a `&` in a YAML file is a YAML anchor, not a spread
key, because the YAML parser reads it. **Both ports run the same
parsers** (@tabnas, one per format), which is what lets the shared spec
rows hold them to one answer.

A format's own semantics apply: `.ini` has no types, so `port=8080`
from a `.ini` is the string `"8080"`. `.csv` is deliberately absent —
the two ports' CSV parsers disagree about what a CSV file is, and
ADR-001 does not admit that.

Every other extension, and a name with no extension, is refused by
name:

    include not readable: notes.txt (extension: .txt)

The refusal is `include_extension` (class `parse`), raised in the
resolver rather than injected as a value, so a bare-member include
cannot vanish in the merge and leave a plausible, partial document.

**`.js` is no longer includable.** multisource's `js` processor
`require()`d the file in the evaluating process, so `@"x.js"` was
arbitrary code execution — the hazard `docs/trust.md`, the MCP server
and three verbs each warned about. It is now refused by the same rule
that refuses `.txt`. The TypeScript package leg narrows with it: a
`@"some-pkg"` resolving to a `.js` entry point refuses. The module
system (`aon_vendor/`) is unaffected.

This was `use-cases/BUGS.md` §49, and it unblocks
`sketch/ONTOLOGY.0.md` phase P1, whose vocabularies all ship as
`.json` or `.jsonld`.

### Security: a module path could escape its store

Both implementations. `aontu mod vendor`, given a lockfile naming a
module whose path contained `..`, copied that module's source tree
**outside the project directory** and reported `verdict: ok` with exit
0. The module-path pattern's element class admits `..`, and `pathJoin`
/ `filepath.Join` *clean* a `..` element rather than refusing it, so a
store path built from one resolved above the store:

    corp.example/../../etc/passwd@1   ->   <store>/../etc/passwd@1

Exploitation needs a `mod-lock.aon` supplied by an attacker — a
hostile repository that is cloned and vendored — and the read path was
already contained under a `root` trust capability. The write path was
not contained at all. Affects `aontu@0.53.0` and `go/v0.1.11`.

A module path is now **validated before anything is built from it**, by
Go's module-path rules: no element may be empty, begin or end with `.`
(which is what forbids `..`), or be a reserved device name, and the
path is bounded in length and element count. The refusal is a new code
`module_path`, and it names the rule that was broken. The same gate
applies to lockfile and `dep` keys, so a lockfile written before the
gate existed cannot bypass it.

The routing predicate is unchanged: a path it rejects still falls
through to the file resolver, so no document that resolves today is
re-routed.

**Uppercase in a module path is now escaped on disk** as
`!`+lowercase, Go's proxy rule. `corp.example/Widgets` and
`corp.example/widgets` were two lockfile identities and one directory
on macOS and Windows, so whichever was written second silently served
both. The written path remains the identity.

One parity hole surfaced with the fix and is closed: TypeScript's parse
layer recognised module refusals from a longhand list of codes, so a
newly added one surfaced as `unexpected error` where Go printed it
correctly.

### The star is sugar; the disjunction is the structure

Both implementations. `a: *x` and `a: *x | super(x)` were two
mechanisms that agreed on the common case and disagreed in six places.
[ADR-011](https://github.com/aontu-lang/aontu/blob/ae76d1f5/ADR.md#adr-011--the-star-is-sugar-the-disjunction-is-the-structure) makes the long form the structure and the
short form sugar for it, and the meet now distributes over the
disjunction the star stands for:

    *x & peer   ==   (x & peer)  |  (super(x) & peer)

The preferred value answers first, so a peer that merely narrows the
default leaves it **standing**: `*8080 & min(1024)` is still `*8080`,
where it used to drop the default and answer the bare constraint. Only
when that arm is empty does the type answer, and that is the override.
When both are empty the refusal is `empty` — one code for a rejected
override, whatever the shapes, in place of `no_scalar_unify`,
`scalar-type` and `not-scalar-type`, which named the gate's own inner
meet rather than anything the author wrote.

**The gate is `super()`**, so the kinds of default that never had one
now do: `*integer` admits `7` and refuses `"s"`, `*min(3)` gates on
`number`, and a map or list default is gated leafwise — `*{p:1}` meeting
`{q:2}` **merges** and keeps the `p` default (it used to be replaced
outright), while `*{p:1}` meeting `"s"` refuses (it used to take the
string). The replace-anything reading stays spellable as `*{p:1} | top`.

**Two defaults of the same rank that disagree** refuse as
`pref_rank_clash`, whose hint names the fix, in every spelling — `*1`
beside `*7`, and `*1|*7`.

**Rank orders the surviving arms** instead of collapsing them at parse:
`*1 | **2` generates `1`, and generates `2` once something rules `1`
out. The ladder used to be discarded before the member trials ran, so
eliminating its lowest rung lost the whole default.

Canon and the `aon1-` hash keep the written spelling: the desugaring is
semantic, never a parse-time rewrite.

**Breaking.** `|:empty` and `|:empty-dist` are renamed `empty` and
`empty-dist` — the registry's one sanctioned rename, recorded in
ADR-011, because the `|:` prefix named a spelling a bare `*x` default
never had. A default the peer satisfies now survives in canon (`*1 & 1`
is `*1`; the generated value is unchanged). Eighteen pinned rows moved,
listed in `sketch/DEFAULTS.0.md`; `test/spec/defaults.tsv` adds 29.

### `super()` answers the immediate parent type

Both implementations. `super(x)` answered `top` for everything the
lattice primitive could not name — maps, lists, preferences,
disjunctions, constraints — which is sound and useless. It now answers
the immediate parent type structurally: maps and lists lift child by
child, preferences unwrap, disjunctions distribute, and a constraint
answers the kind it constrains. `top` remains only where `top` is the
immediate parent. A recursion residual's lift stays symbolic, finite in
canon. See `sketch/SUPER.0.md`.

The TypeScript CLI's error frames stripped the working-directory prefix
with a hardcoded `/`, so a Windows run named an absolute path where
POSIX — and the Go CLI — named the file as typed.

`go/aontu`, a binary committed once and never rebuilt, is removed from
the repository.

## Go 0.1.11 — 2026-08-28 · TypeScript 0.53.0

### The gate agrees with the evaluator about size

Both implementations. The 2026-08 review's finding C, second half:
"for every schema S and data D, `vet(S, D)` and `eval(S ∪ D)` must
agree on accept/reject". Two of the five defects it named
(`use-cases/BUGS.md` 16 and 17) were still open, and both were
`vet` answering **valid** for data the evaluator refuses.

**"Sizing atoms fold last" was only half the rule.** Sorting `length`
and `unique` to the end of their conjunct does not help when the
container settles in ONE document and still gains members from
another: the data half of a `vet` meet, an `@` include, a later
`pack`. The atom counted whatever the container held when its own
layer settled — for the ubiquitous template-plus-bound spelling,
nothing at all — discharged itself as satisfied, and vanished. Three
entries then vetted clean against `length(max(2))`, duplicate labels
passed `unique()`, and `length(min(1))` refused the schema it was
written for.

A sizing verdict is now taken only when **more members cannot change
it** — members accumulate under unification and are never removed. An
upper bound violated, a lower bound satisfied and a duplicate found are
permanent and decided at once; everything else **residuates** and is
decided at **generation**, where nothing more can arrive. A residuated
atom is visible in canon, which is honest: the value really does still
carry the constraint.

**A `must` over a container residuates with them**, for the same reason
and fixing the same class: `must({t: max(60)}, …)` beside a
`{t: integer}` schema was answered against the schema layer alone, so
the cross-field form — the form cross-field rules need — vetoed
same-file and vanished under `vet`.

**And `vet`'s generation probe now counts conflicts**, not only the
`incomplete` class — the *other* engine cause the review named. A
contradiction raised at generation is a contradiction; dropping it left
the verdict `valid`. The `vet-equals-eval` harness caught this the
moment the first fix landed, which is exactly what it is for.

**A container that cannot generate cannot be counted**, and a schema is
exactly that: the members of `{a: integer}` are types, so nothing is
emitted. Discharging the atom there was the same defect wearing its
other face — `length(min(2)) & {a: integer}` dropped its bound while
still alone, so the data half of the meet was never measured. It
residuates now, and is decided at generation like every other
provisional reading.

**The verdict is read by class, not by stage.** Whatever the meet found
counted as contradiction and whatever generation added counted as
incompleteness — positional, and no longer true once a sizing atom
could hold its reading until generation. An error-severity finding that
is not incompleteness now makes the document `invalid` wherever it was
found; warnings still never touch the verdict.

**`--at` keeps the atom it anchors on.** The anchor walk handed back the
container inside a residue, dropping a constraint the author wrote at
that node, so `vet --at $.x` passed data the evaluator refuses.
Stepping THROUGH a residue is still right — `$.x.a` names a key
whatever its container must satisfy — but arriving at one no longer
discards what it must satisfy.

Four use-case gap pins flipped from pinning the defect to pinning the
fix (05's cross-layer folding pair and its `must` pin, 09's duplicate
labels, 06's `length(min(1))`-beside-a-generator probe, which moved
from the expected-failure list to the goldens).

### Relations that enforce, and a graph you can ask questions of

Both implementations. The 2026-08 review's finding J: aontu is "a sound
entity-and-edge substrate whose query and constraint layers over that
substrate are one more capability review away". The review named a
concrete slice — "make `relations` enforce `target`, add
`unique()`-by-projection, and ship a transitive `reaches(a, b)` check
verb". `unique(k)` landed with the arithmetic family; here are the
other two, and the defect that made the first of them worth nothing.

**`refer(t)` in both directions no longer eats itself** (`use-cases/BUGS.md`
19). The flow unifies `t` into the target, and uniting a target drives
the target's own subtree — so a pair that links back at each other, the
shape *every* inverse relation has, flowed into each other until the
depth budget or the host stack ended it. Two lines were enough:
`a` typed-refers `b`, `b` typed-refers `a`, both `{kind: service}`, and
the evaluator reported `unify_cycle` on a meet that is a fixpoint on
sight. A flow that would re-enter an entity is now skipped — the flow
it is nested in is already uniting that entity — and nothing is lost,
as the differs-each-way and cycle-of-three rows pin. Use case 01 now
carries the documented idiom `refer($.std.Service)` on **both**
directions of a real model, and its gap 8 workaround is gone.

**`relations` enforces `target`.** The field looked like a typed
endpoint declaration and was read by nothing, on the reasoning that
`refer(t)` already flows the type in at the site. It does — which is
exactly why the declaration was worth nothing, because the site then
has to repeat it, and the idiom that avoids repeating it was the one
that ate itself. Satisfaction is the meet **and not merely the absence
of a conflict**: a target key the far end does not have unifies happily
and leaves a hole, so the check asks what `refer(t)` answers at the site
— can the far end still generate once the target is met? — and compares
it with the far end alone, so a node already incomplete for its own
reasons is not blamed on the relation pointing at it. New code
`relation_target_unmet`; the check never writes, because flowing the
type in here would be generation.

**`aontu reaches <from> <to>`**, a verb in both ports plus a library
call and an MCP tool. `relations` asks about the edge set; this asks
the question that needs the *closure* — does anything `from` links to,
at any remove, end up at `to`? — which is the shape of every
blast-radius question an operator asks and every containment question a
policy asks, and which cannot be put one edge at a time. The path is
the answer, not decoration: a shortest one, and among shortest ones the
first in code-point order, so it is the same path in both ports.
Transitive and **not** reflexive-transitive: an entity reaches itself
only through a cycle. `--relation` follows one relation, which is the
difference between "can this reach that at all" and "can it reach it
*this way*" — and on a model that writes both a relation and its
inverse, the second question is the only interesting one. An endpoint
naming no entity is a refusal, not a `no`.

**A critical defect found on the way, and NOT fixed** (`use-cases/BUGS.md`
42, `test/spec/divergent.tsv`): on a two-view id-merged model, Go's
derived graph has 6 edges where TypeScript's has 40, so `aontu
relations` reports **no cycle** in Go where TypeScript reports a real
one. It is not new — the pre-change Go binary loses the same edges —
and it went unseen because `use-cases/run-all.sh` drives the TypeScript
CLI and nothing had run a use case through the Go one. Use case 01's
`check.sh` asserts the cycle, so the Go CLI fails that check today
rather than passing it quietly.

### Arithmetic, aggregation and projection

Both implementations. The 2026-08 review's finding I, the
expressiveness walls that "fall on the wrong side of what total
combinators can do". Ten new built-ins, 24 → 38, and one defect they
uncovered on the way.

**Arithmetic arrives as functions: `add` `sub` `mul` `div` `mod`
`rem`.** The tokens `-` `*` `/` `%` stay reserved, as the design's
boundary requires, so there is no infix arithmetic to learn beyond `+`.
The semantics are the ones
[G8 pre-registered](sketch/capability-review/g8-generation.md#arithmetic-semantics-pre-registered):
the exact ladder and R5 kind contagion the number tower already had,
integer division truncating **toward zero** (`div(-7,2)` is `-3`, not
`-4` — stated by the language rather than inherited from whichever host
`/` each port calls, since Go's `Quo` truncates and its `Div` floors),
and `rem`/`mod` differing only in whose sign the answer follows, the
dividend's and the divisor's, which is the whole reason both exist.

The family is **numeric where the operator is polymorphic**, and that
is what makes `add` more than a second spelling of `+`. A Kubernetes
quantity written `"500m" + "500m"` is the string `"500m500m"` and
nothing complains; `add("500m","500m")` is a located error, because a
function named for a numeric operation has no business inventing a
string.

Three refusals, each because the answer would be a value Aontu cannot
carry: a zero divisor in any leaf including floats (`divide_by_zero`),
a non-finite binary64 result (`float_overflow`), and `div`/`mod`/`rem`
over a bigdecimal (`inexact_divide`) — one third has no finite decimal
form, so exact decimal division either rounds, which is the one thing
that leaf exists to prevent, or refuses.

**`float_overflow` fixes a defect `+` already had** (`use-cases/BUGS.md`
39): `1.0e308+1.0e308` used to escape as `[aontu/internal]` in
TypeScript and as Go's raw `json: unsupported value: +Inf` — no code,
no site, invisible to any harness grepping `[aontu/`. A Go CLI test
pinned the marshaller error as expected; it now asserts the located
refusal instead.

**Aggregation: `sum` `least` `greatest`** fold a finite, settled bag —
a list, or a map in sorted-key order. `sum` folds with `add`, so the
number tower's whole law comes with it. They are named `least` and
`greatest` rather than `min` and `max` because those two are already
the constraint atoms for a lower and an upper *bound*, and an aggregate
over a set is a different thing from a bound on a value. `sum([])` is
`0` and `least([])` is an error: addition has an identity, comparison
has none, and answering with a zero or an infinity would invent a value
the data does not contain. Comparison is exact — `0d9007199254740993`
and `9007199254740992` share a float image and are still ordered
correctly.

**Projection: `pick(d, k)`**, one element per child of `d`, being that
child's `k`. Without it the aggregates cannot reach the case that
motivated them, because `sum` needs a bag of numbers and a model holds
a bag of records: `total: sum(pick($.lines, amountCents))`. It is not
`each` with a clever template — `each` *meets* each child, and a meet
cannot select. A child missing the key is an error, not a silently
shorter list.

**`unique(k)` spends the reserved arity.** `unique()` compared whole
members, so "no two services share a port" and "event ids are unique"
were inexpressible and two records differing anywhere else slipped
through. The atom's single argument is now the projector the reference
had reserved it for. A member without the key fails rather than being
skipped; `unique(a) & unique(b)` demands both; canon sorts the keys.

Use case 10's gap 3 (no aggregate computation) and gap 8 (no uniqueness
by projection) are closed, and its checks now assert a derived invoice
total and a caught duplicate ledger id where they used to assert the
absence of both.

**JSON Schema export: `aontu jsonschema`.** The other half of finding
I's interop wall. The constraint algebra maps onto JSON Schema's core,
so the mapping is now specified and executable rather than left to
whoever needs it first: `re` becomes `pattern`, `min`/`max` become
`minimum`/`maximum`, `length` becomes the string/array/object length
keywords per type, a disjunction becomes `anyOf` (or `enum` where every
member is a literal), a preference becomes `default`, `close()` becomes
`additionalProperties: false`, an optional key is simply absent from
`required`, and a list with a spread template becomes `items` where a
written list literal becomes `prefixItems` plus `items: false`. Draft
2020-12, on stdout, so `aontu jsonschema x.aon > x.schema.json` writes
a usable file. Also an MCP tool and a library call in both ports.

**A loss is never silent.** What JSON Schema cannot say — `must()`, an
exact numeric leaf, an unresolved residue — is reported on *stderr*
beside the schema rather than instead of it, because a weaker schema is
still a usable one and the reader needs to know which. `--strict` turns
the report into a refusal for the CI job that would rather fail than
ship a schema weaker than its model; `--format json` puts both halves
in one envelope.

**A documented wire convention for money**, which finding I asked for
ahead of any new machinery. Money crosses the wire as a *decimal
string* validated by `re()` at a fixed scale, with an optional-but-
constant **conversion mark** (`dec?: "bigdecimal:2"`) naming the leaf
and the scale — optional so a producer is never asked to send it,
constant so one that does cannot contradict it, and exported as a
`const` outside `required` so a consumer holding only the JSON Schema
still learns both. `docs/how-to.md` carries the convention and the
three details that decide whether an implementation of it is correct:
the sign goes *outside* the `0d` prefix, scale is not part of the value
(`0d10.50` and `0d10.5` are the same number), and at scale 0 the point
must still be written or the value lands on the `biginteger` leaf.
`use-cases/10-data-model/money-wire.aon` and `money-convert.aon` are
the executable form, and gap 1 — "exact money is unreachable from plain
JSON" — is answered.

**A finding that named the record instead of the field**
(`use-cases/BUGS.md` 41), found by the money probe running both engines
and diffing. A `NilVal` took its path from the operand it blames, which
decides the *site* correctly and the path only by accident: every
conflict inside a referenced record reported the record's path — the
same path for every one of its fields — and a conflict against a
*minted* operand, a preference's yardstick or an arithmetic result,
reported `$`, the whole document, in both ports. The path now comes
from the location the meet is being driven at, where that extends the
operand's own. One case remains open and is recorded in
`test/spec/divergent.tsv`: a reference to a target *deeper* than the
referring field still leaves one stale segment in TypeScript.

### A module closure that travels, and a verb that verifies it

Both implementations. The 2026-08 review's finding H: a ground truth
that cannot move between repositories tamper-evidently is a
convention, not a truth. Three defects stood between the module layer
and that claim, on either side of `mod-lock.aon`.

**The store belongs to the project, not to the file that names it.**
A vendored module carries its own `mod.aon`, so it is a project inside
a project — and resolution walked up to the *nearest* one and stopped.
An import made from inside `aon_vendor/corp.example/schemas/service@1/`
therefore looked for a store beneath `service@1/`, found none, and
refused with `module not fetched` while the module it wanted sat flat
beside it, which is the only layout `aontu mod vendor` writes. The
tooling produced a tree the resolver could not read: one dependency
deep worked, a dependency *graph* did not. Resolution now collects
every enclosing `mod.aon` root (`projectRoots`, both ports) and tries
each one's `aon_vendor/` and lockfile in turn, nearest first — so a
module shipping its own vendor tree still wins for its own tree, and
one that does not falls through to the consumer that vendored it. The
old workaround, a second `aon_vendor/` nested inside the dependency,
is now a no-op that does not move the pin; it could never have
travelled anyway, because `mod manifest` excludes `aon_vendor/` from
the published layer.

**A pin that cannot be computed is not written.** `tidy` pinned
modules it could not evaluate, and the hash it locked for them was
`canonHash(nil)` — the string *every* unevaluable module hashes to. Two
entirely different broken modules locked the identical pin, so the
lockfile's promise to break on any semantic change in the transitive
closure was silently vacuous, and `aontu hash` refused the very file
`tidy` had just pinned. Tidy now refuses it too, in the same words —
`does not evaluate on its own; nothing to pin` — with `verdict: error`,
exit 4, and no lockfile written. That is the verb's existing rule (a
partial lock claims a resolve that never happened) applied to a pin
that is present but means nothing, which is the harder case to see.

**Verifying is not editing: `aontu mod verify [dir]`.** Nothing
checked the store against the committed lock. `tidy` recomputes and
rewrites by design, so a CI job that tidied before evaluating made the
lockfile agree with whatever the store held — tampering included — and
then passed: the integrity pin defeated by the order of two commands.
The new verb recomputes every pin, compares it against the lockfile,
**writes nothing**, and refuses on any disagreement with both hashes
named (`pinned <want> but the store means <got>`); a module that no
longer stands up says so rather than reporting the hash of `nil` as
though it were a meaning.

Nothing to check is not a pass, either — the obvious way to get this
verb wrong. The gate walks what is *locked*, so a project whose
lockfile was never committed, or whose lockfile predates a dependency
someone added, would verify clean over an empty set: absence reading as
agreement, which is the same shape as the defect above. Every
dependency the project declares must be in the lockfile before the pins
mean anything, and the repair is a `tidy` rather than a fetch:
`verdict: unlocked`, and the line says so. Transitive dependencies need
no separate check — a locked module's own imports are resolved when its
pin is recomputed, so one that is unreachable makes its *dependant*
fail to evaluate and is reported as a mismatch.

Verdicts `ok`, `mismatch`, `unlocked` and `missing`; exit 0 and 1 for
each of the three refusals, 2 for usage — a mismatch is a refused gate,
the class `breaking` already uses. `--format json` carries `verified`,
`mismatched` and `unlocked`. Run it beside your tests; run `tidy` only
when you mean to move a pin.

Documented in [`docs/reference-api.md`](docs/reference-api.md#aontu-pkg)
and the hand-vendoring how-to, which gained the flat transitive layout
and the CI section. Use case 11 (`use-cases/11-shared-modules`) asserts
all three behaviours where it previously pinned the defects.

### Provenance is part of the clone contract

Both implementations. The 2026-08 review's finding E: `why` is the
agent-facing differentiator, and it went dark exactly where an
enterprise model puts its values.

**The authored mark lives on the value, not in a set beside it.** The
recorder decided "did the author write this" by looking the operand's
id up in a set stamped over the parsed tree — which is true of the
parsed tree and of nothing derived from it. So a default flowing into
a `pack()`-generated child, a shape carried by a `$ref`, one side of an
`id()`-merge were all invisible, and `why` answered "(no contributions:
nothing met at this path)" over a value it had just printed, with exit
0 (`use-cases/BUGS.md` §22–24). `Val.clone`, `Val.place` and the
disjunct fold now carry the mark exactly as they carry the site: a
clone of a written value IS that written value somewhere else, and it
holds the author's site, so it can be pointed at. Values the engine
MINTS are constructed rather than cloned and stay unmarked.

**A member is not a value beside its container.** `*1|integer` is one
thing the author wrote; `*1` is not a second thing next to it. The
recorder knew that only where the container itself met something,
which the fixpoint decides — so the first key under a spread template
reported one contribution and the second reported two, for identical
statements. The containment is now a fact about the document, recorded
at stamping time, and an operand is reported as the outermost written
value it is part of.

**A spread's mark walked into an already-marked container and stopped.**
Its guard was written as a "done" flag where a cycle guard was meant.
A template is applied once per destination and the fixpoint advances
values in place between applications, so every child replaced between
the first key and the second stayed unmarked.

**The value that stands at a path is a contribution when nothing met
there.** A meet is where information vanishes, so a meet is what the
recorder watches — but a generator PLACES a value without meeting
anything, and "nothing met at this path" is not an answer to "where did
this come from".

**`set --in-place` refuses a path reached through a reference.** With
provenance travelling, `n: $.base` against `base: 7` reports the
literal `7` — correctly, and at `base`'s line rather than `n`'s. A
splice there would rewrite the referent for every reader of it while
leaving the named path unmoved, so the reference is refused as not
editable and the assignment is appended as it always would have been.

### Every site names the file whose text it excerpts

Both implementations. The 2026-08 review's finding F, in four parts:
the diagnostics an agent repairs from.

**One invariant: a site names the file whose text it excerpts.** The
provenance walk used to OVERWRITE every value's url with the entry
document's name and leave the coordinates alone, so a finding cited
`entry.aon:3:7` for text that lives three files away, at a line the
entry may not even have — *a repair agent that follows the site edits
the wrong file* (`use-cases/BUGS.md` §25). Only values that carry no
name of their own are stamped now — those the engine minted rather than
read — and the urls actually seen are collected, so a value loaded
through `@"lib/types.aon"` keeps that path with that file's row and
column, and the report still knows which DOCUMENT a site belongs to:
roles come from membership of the url set, never from a name
comparison. Error frames follow the same rule, and where the run holds
no text for a named file the site reports `-1:-1` rather than resolving
an offset against the wrong document.

**And it is named as the entry's own name reaches it.** The resolved
absolute path is the right IDENTITY — two documents loading one library
by different relative spellings must be one file — and the wrong NAME:
a report whose entry reads `contract.aon` and whose included site reads
`/home/someone/checkout/types.aon` cannot be uploaded as SARIF, diffed
between machines, or read beside the command that produced it. A site
is therefore printed relative to the entry's directory and re-anchored
on however the caller spelled the entry: `vet contract.aon` names
`types.aon`, `vet a/b/contract.aon` names `a/b/types.aon`, and an
absolute entry keeps absolute includes.

**A junction reached through a reference keeps its site.** Go's clone
rebuilt a disjunction as a fresh value carrying the url and the source
text but not the POSITION, so the commonest schema shape there is — an
enum declared once and named by `$.Role` from wherever it applies —
reported its `|:empty` finding at row -1 while the canonical port
reported it at the enum. The site now travels whole through every
clone, which closes divergence #66's neighbour in the same sweep. Pinned
by `vet-refd-disjunct-site`.

**Parity ledger: #66 is closed.** Go's include resolver stamps the
resolved path onto every value a loaded document parses into, and keeps
that document's text so an offset can be resolved in the file it
belongs to. The fixture recorded in `test/spec/divergent.tsv` now
reports `part.aon:1:7` from both ports, byte-identical.

**Findings carry the repair.** `message` is the headline and stays one
line — that is what makes it comparable — so everything the engine
knows about how to FIX a failure reached a terminal reader in the
frames and a machine reader not at all. A finding now carries `hint`:
the whole shared hint text with its placeholders filled in, for every
code that has one. The clearest case is a lossy integer literal, where
the hint names the `0d` exact-decimal escape that fixes it. Excluded
from the shared spec's goldens exactly as `message` is, because prose
is per-port; carried into SARIF through the embedded finding, and
redacted in the SARIF golden the same way.

**`relations` and `trim` say WHY.** Both answered a document that does
not stand up with `verdict: error` and an empty list — something is
wrong, and nothing about what, which is the one answer a repair loop
cannot act on. Both reports now carry `errors`, in the vet finding
shape and present only on that verdict: the engine's own first error,
with its site, its hint and the file it belongs to. The `findings` list
of `relations` still means what it meant — facts about the GRAPH — and
a document with no graph has none of those to report.

**Colour is a decision about the destination, not about the message.**
Error frames hardcoded their ANSI escapes, so a piped report carried
terminal control codes into logs, CI annotations and agents' parsers.
The library honours `NO_COLOR` (set, to anything, means no colour) for
every caller; the command additionally turns colour off when its own
stderr is not a terminal, since a library cannot see the destination
and a caller who can is the only one who may say. `--jsonl` turns it
off unconditionally: a JSONL answer is machine-read by definition, even
in a session attached to a terminal.

### The evolution gate stops failing its own idioms

Both implementations. Three fixes to `subsume`/`breaking`, all from the
2026-08 review's finding D.

**Reflexivity is a law of the walk.** Every value admits itself,
residue included: the set admitted by `integer & min(0)` is exactly the
set admitted by `integer & min(0)`. Without that, a constraint inside a
SPREAD TEMPLATE made a contract non-self-subsumable — expected and
actual byte-identical, verdict `undecided` — so `breaking` on the
documented close-per-entry idiom hard-failed reflexivity and had to run
`--allow-undecided`, which then masks the genuine undecideds the gate
exists to surface (`use-cases/BUGS.md` §28). The check sits on the
`sub_unresolved` branch, where the answer would otherwise be undecided,
and identity is the HASH FORM: canon drops closedness and the marks, so
`close({a:1})` and `{a:1}` share a canon while admitting different sets.

**A preferred branch contributes exactly its own value** — ADR-004's
rule, which the subsumption walk had never adopted. It still compared a
pref MEMBER of a disjunction by its kind superior, so every member of
`*backward|forward|full|none` widened to `string`, which no general
member admits, and a disjunction with a default did not subsume itself
(§29). Two existing rows sharpen from `undecided` to
`does_not_subsume` as a result: with a pref member admitting its own
value the counterexample is CONCRETE, so the walk names it instead of
shrugging.

**The `gen` profile's mark rule is a correspondence question**, and it
was firing inside DISTRIBUTION TRIALS — comparing a whole marked
disjunction against a member extracted out of one, which are not the
same node of the two documents. `aontu_policy: hide({compat:
*backward|forward|full|none})`, the verbatim idiom from
`reference-api.md`, failed self-subsumption under `--profile gen`
because of it. The enclosing node's marks are still compared where they
correspond, and a mark that really did change is still refused.

**`breaking --at <path>`** joins `subsume`'s anchor: a module's top
level carries the version string and the policy block, which are
*supposed* to change between releases, so the whole-document comparison
answered about those rather than about the contract and a release that
bumped only its version self-broke the gate. Findings are reported from
the anchor.

Pinned by `subsume.tsv` self-spread-residue, self-spread-residue-closed,
self-hide-pref-disjunct, self-policy-idiom and hide-added-still-refused,
plus `breaking-at-gates-a-subtree` and its Go twin.

### `breaking --against git#<rev>` on macOS and Windows

Both implementations. The repo-relative path of the entry file was
computed by relativising `git rev-parse --show-toplevel` against the
caller's resolved path — two DIFFERENT COORDINATE SYSTEMS on either
side of the subtraction. git prints the real path, while the caller's
is whatever they typed: on macOS a temp file under `/var` is
`/private/var` to git, and on Windows a `TMP` short name (`RUNNER~1`)
is the long form. The subtraction then produced a `../..` climb, the
entry was reported "not in that revision", and the documented CI
spelling exited 2 on both platforms while passing on Linux.

The path now comes from git itself (`rev-parse --show-prefix`), which
is the same question asked in git's coordinates. Pinned on every
platform by a leg that reaches the entry through a symlink —
`breaking-git-compares-the-old-tree` and its Go twin — so the case runs
on Linux too rather than waiting for a macOS runner to notice.

Two Windows-only test defects went with it, both in the MCP suite: an
absolute path interpolated raw into an `@"..."` include (where a
backslash is an escape), and a raw path substring-matched against its
own JSON encoding.

### Vet asks the same question the evaluator does (ADR-007)

**Breaking, both implementations.** `1|2`, `null|top` and
`({x:1}|{y:2}) & {z:3}` no longer generate a value.

Generation used to FOLD an unresolved disjunction's surviving members
together with unify and emit the result — a value in no branch of the
disjunction. `({x:1}|{y:2}) & {z:3}` generated `{x:1,y:2,z:3}`, a map
the model never admits, and `role: 'a'|'b'` with no data died as a
scalar_value CONFLICT: the conflict of the fold, not of anything the
author wrote. Vet's incompleteness pass keeps incomplete-class
findings, so it filtered that out and a **missing required enum field —
the commonest schema idiom there is — vetted valid with zero
findings** (the 2026-08 review's finding C; `use-cases/BUGS.md` §13).

An unresolved disjunction is now incomplete residue: generation answers
the preferred alternative when there is one (that is what `*` is for)
or the single surviving one, and more than one still admitted raises
`disjunct_no_gen`, class `incomplete` — the same class a bare `string`
residue answers. The spelling that decides a disjunction is a
preference (`*null|top`) or a value that selects an alternative.

**Vet met the settled schema, not the schema.** The standalone pass
that decides whether a schema stands up on its own was also serving as
the left side of the meet, so every reference in the schema had already
resolved against the schema's own values and been replaced by them:
`a:integer b:$.a` settled to `a:integer b:integer`, and `{a:3,b:4}`
vetted valid while the same four lines as one document refuse with
`scalar_value` (§15). The meet is now built from a fresh parse, so the
fixpoint runs once over both documents; the standalone pass remains as
the diagnosis it always was. A `--at` path that exists only in the
settled tree falls back to it, so no such path stops working.

**A mark above the anchor is not a reason to check nothing.** Vet finds
residue by generating the anchored meet, and generation honours
`type()` and `hide()`. Under `--at` the probe now descends through them
(§14): a mark is a decision about output, and `--at` names the truth to
validate against explicitly.

**A preference conjoined with a disjunction now names an alternative.**
`(A|B) & *A` is `*A|B`, the same value the direct spelling denotes.
Distribution carried the peer to each member and the kind gate then
replaced a scalar preference *by* the concrete member it met, so the
preference simply vanished: `specversion: ("1.0"|"1.1") & *"1.0"` —
the enum-with-default written this way round — held no default at all,
canon dropped the `*`, and two contracts differing only in their
default hashed identically. The fold hid all three.

Two more consequences fell out and shipped with it. The disjunct dedup
compared object identity, so `x:*{a:1}|{a:number}` met by `x:{a:2}`
left `{"a":2}|{"a":2}` — one value spelled twice, which the old fold
hid; two bags are now the same value when they have the same shape.
And a narrowed disjunction keeps the site of the one it came from:
findings naming a disjunction that had met anything used to point at
row −1 with no file, and now carry real coordinates in both ports (part
of the review's finding F).

**The invariant is now asserted as standing infrastructure**, beside
the parity probe: `ts/test/veteval.test.ts` and `go/veteval_test.go`
read the shared spec's own `vet` rows, compute `vet(S, D)` and
`eval(S ∪ D)` for each, and require them to agree on accept/reject. The
corpus is the spec, so it grows with every row anyone adds. Every one
of the defects above would have failed it.

`disjunct_no_gen` is registered in `test/spec/errcodes.tsv` (class
`incomplete`, since 0.53.0). Pinned by `disjunct.tsv`, `vet.tsv`
(vet-enum-missing-is-incomplete, vet-at-marked-anchor-*,
vet-junction-site), `pref.tsv` and the re-probed site columns across
`subsume.tsv`, `edge.tsv`, `number-tower.tsv` and `place.tsv`.

The sharpest practical consequence is on the write path: `aontu set`
takes vet's verdict, so it used to accept writes its own `must()`
audits refuse — the entry's audits had been discharged before the
overlay existed — and only the assembled runtime view caught them,
post-hoc. A refused write is now refused at the point of writing, and
never reaches the overlay.

Still open, recorded in ADR-007: a sizing atom sharing a conjunct with
a spread template is discharged against that layer alone (§16), and a
map-argument `must()` is consumed by the schema layer (§17).

### The include capability reaches every surface

Both implementations. `--trust` / `--include-root` were wired to
`aontu <file>` alone. Every VERB — `vet`, `subsume`, `breaking`, `get`,
`why`, `set`, `relations`, `trim`, `hash`, `agentsmd` — parsed its own
argument tail and ran the full system resolver with no way to confine
it, which is the surface an agent actually scripts. The REPL *accepted*
`--trust` and dropped it, so the `--jsonl` session mode built to be
driven by a harness evaluated unconfined however it was invoked. And
the language server confined the diagnostics it published while leaving
HOVER on the system resolver, so a workspace-confined editor session
resolved an escaping include the moment a cursor rested on it — one
document under two postures is not a confinement. (The 2026-08 review's
finding G; `use-cases/BUGS.md` §37.)

Every verb now takes `--trust <system|none|root[:dir]>` and
`--include-root <dir>` anywhere in its argument tail, a bare `root`
meaning the primary document's own directory. The REPL carries a
session capability through `:load`, `:get`, `:why` and bare snippets.
Hover and hover-provenance run under the same capability as
diagnostics; the Go API gains `lsp.HoverTrust` beside `Hover`,
following the existing `DiagnosticsTrust` precedent.

Two parity holes closed with it. Go's `PatchOptions.Trust` was declared
but never reached the `Vet` call underneath `set`. And `breaking` read
its own `$.aontu_policy.compat` declaration through an unconfined
evaluation in *both* ports, confining the comparison but not the
question that chooses its mode.

Pinned by `every-verb-honours-the-capability`,
`verbs-take-include-root`, `repl-honours-the-capability` and
`workspace-root-confines-hover` in `ts/test/trust.test.ts`, with Go
twins in `go/cmd/aontu/trust_test.go` and `go/lsp/lsp_test.go`. Each of
the ten verbs is asserted twice — the escape resolves under today's
default and is denied under `--trust none` — so a verb that quietly
dropped the flag again would fail. The hover tests probe every column
of the line (a hover span is measured in the *included* document's
coordinates) and carry an unconfined control, so they assert the
capability rather than hover failing everywhere.

No default changed: `system` with the phase-6 warning window remains
the posture until the staged flip.

### The evolution gate compares the old TREE

Both implementations. `breaking --against git#<rev>` took only the ENTRY
file's text from git and then evaluated it with the WORKING file as its
path, so every `@"..."` include in the old document resolved against the
working tree: the "old" side was old entry text meeting NEW includes,
and a breaking change made inside an included file compared against
itself and answered `compatible`. The documented CI spelling therefore
un-gated every non-entry file of the multi-file layout real models use
(the 2026-08 review's finding D; `use-cases/BUGS.md` §26).

A `git#<rev>` spelling now materialises the revision's includable
sources (`.aon`, `.aontu`, `.jsonic`, `.json` — the only files an
include can name) into a temporary directory and evaluates the old
document from there; the tree is removed when the run ends. Sources
outside the revision (package includes, the bundled `std/system`)
resolve as before. A file the revision does not carry is a usage
failure naming it rather than a comparison against nothing.

Pinned by `ts/test/cli.test.ts` `breaking-git-compares-the-old-tree`
and `go/cmd/aontu/subsume_test.go` `TestBreakingGitComparesTheOldTree`,
both of which also assert that an UNCHANGED tree still answers
`compatible` — a fix that merely reported breaking would fail them.

### The spread application rework (ADR-006)

Both implementations. The remaining defects of the 2026-08 language
review's finding B (`use-cases/BUGS.md` §6, §7, §36 and the
pack-over-spread-augmented-data failure), which ADR-005 named openly as
different roots. Two rules, mirrored TS/Go:

- **Template application is stateless.** The combination of two
  unequal `&:` spread templates (MapVal/ListVal's spread meet) bakes a
  key present in only one side into the combined map as an
  `ExpectVal`, and a path-independent combined template is SHARED
  across every destination — so the expectation's in-place peer
  accumulation unified each sibling's own data with the next
  sibling's (`$.w.y.r: Cannot unify value: 6 with value: 5`, both
  values sibling data; the id-merged and one-view by-reference forms
  identically). `ExpectVal.unify` is now pure — a non-escaping peer
  rides a NEW node, the met expectation is never mutated — and a
  carried expectation is re-wrapped fresh at its destination
  (`handleExpectedVal` / the Go peer loop), which also unstacks the
  double-wrap. Each child now meets each template independently;
  children never meet each other's data (§6, §7, the `TODO: handle
  existing spread!` retired). An operator arriving as a peer-only key
  is CARRIED, never wrapped: a wrapped op froze (an expectation only
  advances when a peer arrives) and the residue blamed a spread that
  existed nowhere — `deploy: web: {surge: $.deploy.web.replicas + 1}`
  merged onto a pack child now answers `surge: 3`, `a:{x:1}
  a:{y:.x+1}` answers `y: 2`, and an op that can never resolve is an
  honest error naming the real path (§36).
- **A generator snapshots a settled source.** A staged function's data
  argument (`pack`, `each`, `filter`, `match`) resolves references
  under an `argsnap` flag (TS `driveStagedArgs` → `RefVal.find`; Go
  `stagedDrive` → `ref.go`): the copy is taken only once the target
  has finished resolving IN THE TREE. Copied earlier, a
  spread-injected relative reference in the snapshot dangled at the
  argument's location (rebased where no root traversal reaches) and
  the generator never fired — `ports: &: {port: .containerPort}` +
  `out: pack($.ports, {})` died as `mapval_no_gen`; it now generates,
  and `each()` over the same source likewise. One deliberate canon
  flip rides this rule: an unfired generator over a permanently stuck
  source canons with the data reference still standing
  (`pack($.n,{"x":1})`, which reparses to the same document) instead
  of with a baked-in copy of the stuck value — `gen-each.tsv`
  each-unfired-canon / each-unfired-template-canon and `gen-pack.tsv`
  pack-unfired-canon flipped, parity-probed.

Pinned by parity-probed shared rows: the `spread-interleave.tsv`
spread-unequal-* composition matrix (unequal spreads × literal /
ref-arriving / key()-bearing templates × 2,3 children × map,list, plus
requiredness, defaults and id-merge through the combine), `vet.tsv`
vet-unequal-spread-depths, `gen-pack.tsv`
pack-over-spread-augmented / pack-merge-expr-onto-child,
`gen-each.tsv` each-over-spread-augmented, and `plus.tsv`
peer-key-expr / peer-key-expr-unresolvable. `make cov` stays at 100%
in both ports. Downstream effects recorded with dated notes in the
use-case suite: 01 (shared-PortSpec discipline now style, not
workaround), 02 (stacked-spread guardrails vet correctly), 05 (the
`owner` role was silently missing from the generated registry — the
filter's mid-resolution snapshot re-stamped entity ids inside the
hidden witness and the id-merge pulled the hide mark onto the real
role; the eval-path hallucinated-permission diagnostic that rode the
same artifact is gone, the vet path unchanged), 06 (the DRY
port-column derivation works).

### Template-clone isolation (ADR-005)

Both implementations. The language review's finding B
(`use-cases/REVIEW.md`; `use-cases/BUGS.md` §8–12, §33–35), taken as
one engineering campaign with the review's minimal repros as its
acceptance suite. One mechanical root — template clones sharing inner
nodes — and its surfaces, every one of them silent wrong output with
exit 0:

- **Instantiation is per destination, to the leaves.** A pack/each
  template, a filter condition, and an applied spread constraint are
  now FULL instances: function arguments, a preference's inner value
  and operator operands are cloned per destination (the `dup` clone in
  TS, `instanceClone` in Go) with every inner path normalised to the
  destination (`repathInstance` / the Go `setPaths` shape). Fixes:
  `pack($.names, close({name: key()}))` stamping the FIRST child's key
  on every child (§8, and its garbled `$.deploy.NaN.p` override
  paths); a rank-2 `**key(1)|string` default shared by all children
  (§9); relative references and `key()` inside template *expressions*
  resolving at the template's own location — the `NaN`-path family
  (§33, §35a).
- **A hole belongs to its nearest enclosing generator.** `hasPlace`/
  `fillPlace` no longer cross into a generator's template or condition
  argument, so `close(pack(d, _ & t))` + overlay merges with the
  generated child instead of absorbing the overlay into the template
  (§10), and a nested pack's `_` binds the INNER source child instead
  of the outer one (§34). A hole in a generator's *data* argument is
  still the outer generator's to fill.
- **A mark belongs to the field its wrapper was written at.** A
  reference that lands on a still-pending `type()`/`hide()` call now
  DEFERS until the wrapper resolves at its own field, instead of
  cloning the call and having the clone stamp marks at the referring
  site after the mark-clearing walk had run. Fixes: `hide(pack(...))`
  leaking its mark onto generated children so downstream packs emitted
  them empty (§11); type-marked alias references silently suppressing
  the referring field — inline and across `@` includes — plus the
  bogus `id_name` on `id(key(0))` and the phantom
  `mapval_spread_required` naming a spread in neither file (§12); and
  `hide()` around a computed field of a pack child swallowing the
  value into a silent `[]` (§35b — it now yields the computed value).
  A marked peer-only child in a map meet is carried, never wrapped as
  an expectation.

One deliberate canon flip: a path-dependent spread template no longer
canons with the last destination's resolution baked into it
(`spread.tsv` spread-close-template-canon rewritten, with the move()
combination pinned as `spread-close-template-move-gens`). The move()/
copy() ghost-innard sharing (`func.tsv` ghost-*) is untouched.

Pinned by parity-probed shared rows: `gen-close.tsv`
(close-template-keys-per-child, close-template-key-pref-override,
close-template-key-refuses-extra, close-pack-hole-overlay-merges),
`gen-pack.tsv` (pack-rankpref-key-per-child, pack-rankpref-key-override,
pack-rel-ref-in-expr, pack-key-in-expr-and-call), `place.tsv`
(place-nested-pack-inner-binding, place-nested-pack-inner-meet,
place-hole-as-inner-data, place-hole-as-inner-data-tmpl), `marks.tsv`
(hide-pack-field-hidden, hide-pack-downstream-pack,
type-alias-conjunct-ref, type-conjunct-arg-ref,
type-conjunct-target-ref, type-alias-ref-first,
hide-computed-pack-copy), `spread.tsv` (spread-expr-sibling-ref), and
`file.tsv` (load-alias-spread, load-alias-idspread,
load-alias-top-conjunct, over the new `alias_schema.aon` /
`alias_top.aon` fixtures). Rationale: `ADR.md` ADR-005; author-facing
rules: `docs/reference-language.md` ("Generating children", "The
placeholder `_`", "Marks"). Still open, honestly: the unequal-spread
sibling crosswire (BUGS.md §6–7) and the self-referential merge
expression (§36).

### The preference admission gate (ADR-004, BREAKING)

Both implementations. The top-priority recommendation of the 2026-08
language review (`use-cases/REVIEW.md` finding A; `use-cases/BUGS.md`
§1–5), taken as a deliberate breaking change:

- **A preference override must be admitted by its disjunction.** A peer
  meeting a scalar `*`-default inside a disjunction must unify with at
  least one alternative — the preferred value's own admitted set counts
  — or the meet is the empty disjunction (`|:empty`). `k: *'auto' |
  'literal' | 'data'` + `k:'autoo'` is now REFUSED (it used to answer
  `"autoo"`, exit 0); `port: *8080 | (integer & neq(80))` + `port: 80`
  is refused instead of bypassing the exclusion. `*8080 | integer` +
  `9090` still answers 9090, and an unset field still generates its
  default. A deliberately open default is spelled `*x | top` (the
  apidef machine-emitted idiom keeps its meaning).
- **The rank-uniform meet.** A rank≥2 preference now defends the
  innermost preferred value's kind exactly as rank 1 does:
  `a: **1.5 & float` is `1.5` (was `mapval_no_gen`), `**2|integer` met
  by a bare `integer` keeps the default 2 (was silently dropped), and
  `**hello & false` is the same kind conflict `*hello & false` is
  (the flipped `pref.tsv:pref-nested-concrete-wins` row).
- **`match()` on a defaulted scrutinee** tests patterns against the
  generation-effective value, so a pattern can no longer select an arm
  by overriding the default and contradicting the value generated
  beside it.
- **`pref_not_instance` is advisory and honest.** The ranked-default
  false positive is fixed (the effective default unwraps every pref
  layer), the message now reads "…not an instance of any remaining
  alternative of…", and the lint's post-gate meaning (a typo-shaped
  default, no longer a soundness hole) is documented in `ts/src/vet.ts`.
- **`std/system` tightens.** `direction: *in | out | inout` is a true
  enum-with-default; `sideways` is refused.

Pinned by parity-probed shared rows: `pref.tsv` (`pref-admit-*`,
`pref-rank2-*`, flipped `pref-nested-concrete-wins`), `std-system.tsv`
(flipped `port-direction-refuses-nonmember`), `vet.tsv`
(`vet-enum-default-*`), `gen-match.tsv` (`match-defaulted-scrutinee-*`,
`match-bare-pref-scrutinee`), `subsume.tsv` (`pref-lint-ranked-clean`,
flipped `default-rank-min`). Rationale and the escape hatch: `ADR.md`
ADR-004; author-facing rules: `docs/reference-language.md`
("Preference / default `*`").

### Documentation — the four quadrants brought back level

A pass over `docs/` after the last four changes landed, against the
split `docs/index.md` declares: a tutorial teaches, a how-to gives the
recipe, a reference is exhaustive, and only the explanation argues.

- **The reference documented ten of the eleven verbs.**
  `aontu relations` had a line in the synopsis and a paragraph under the
  library API, but no section of its own — so the one page that promises
  to be exhaustive was the one place the verb could not be looked up. It
  now has one, with the finding fields, the `--format json` shape, and
  its three verdicts (`pass`/`fail`/`error` — not `vet`'s five, because
  there is no schema on the other side of the question). The library
  paragraph points at it instead of restating half of it.
- **`--in-place` had reached two quadrants of four.** It is now in the
  tutorial's closing (as the command that does by hand what §13 just
  did), the index's verb map, and the agent skill's repair loop, which
  stopped at diagnosis and now ends with the fix.
- **The explanation gained the argument.** Why appending is the default,
  why the deferred CST turned out to be for a different job, why a site
  names a *token* and what that does to `min(1)`, why the candidate text
  is parsed alone rather than checked against a list of safe shapes, and
  why a load in the overlay is refused rather than detected — all of it
  previously lived only in commit messages and design notes.
- **The how-to gave up arguing and gained a recipe.** The eight lines
  reasoning about the include collision moved to the explanation; in
  their place is the thing a reader actually needs — how to edit a value
  that lives in an include, and the trap of naming an entry that pulls
  the same file in (the value meets itself, verdict `invalid`, nothing
  written). Both ports were measured; they agree.
- **Two claims had outlived their premise.** `trim --check`'s
  justification was that rewriting needs a format-preserving editor —
  which `set --in-place` disproved; the real reason is that deleting an
  entry is a different edit from replacing one, and a span does not say
  which blank line went with it. `AGENTS.md` described a CI tree under
  `ci/` that does not exist; the workflow is live in
  `.github/workflows/build.yml`.
- **Two overstatements corrected, both found in review.** A relation
  declaration does **not** have to unify with the bundled
  `$.std.Relation`: both checkers read every map under the root
  `relations` key and take its `acyclic` and `inverse` fields directly,
  so a bare `{ inverse: usedBy, acyclic: true }` declares the same
  relation — which is what keeps `relations` usable under the `'none'`
  include capability, where `@"std/system"` does not resolve. And
  `--in-place` is not an alternative to `--overlay`: `set` requires an
  overlay either way, `--in-place` only decides whether the assignment
  is appended to that file or rewritten inside it, and the entry
  document is never written.
- **Smaller repairs.** Two internal links pointed at nothing
  (`reference-api.md#options`, now `#aontuoptions`), the how-to's
  contents list was missing its newest section, a REPL transcript still
  showed `v0.50.1`, and the trust contract was still stamped `v0.51`.

### Added — `set --in-place`, so the repair loop closes

`aontu set` could not repair the commonest failure it exists for.
Unification only narrows, so where the data **pins the wrong value** —
`replicas: 42` against `integer & above(0) & below(10)` — appending
`replicas: 5` produced a document contradicting itself: `verdict:
invalid`, `written: false`, exit 1. It succeeded only where the document
had left a hole. That is the first bullet of §5 of the 2026-08-21 status
report, and the whole of what remained of the repair-half finding.

`--in-place` rewrites the pinned literal **where the author wrote it**:

```
$ aontu set '$.replicas=5' --entry schema.aon --overlay deploy.aon --in-place
verdict: valid
replaced: deploy.aon:2:11 42 -> 5
wrote: deploy.aon
```

The G7 design deferred this behind two prerequisites. The first now
exists — `why` is the evaluated-path → contributing-span map, and sites
carry `len` and `src` since a site was given an extent. **The second, a
comment-preserving CST, turns out not to be needed**, and the reason is
worth stating: a CST is what you need to RE-SERIALISE a document, and a
targeted span splice serialises nothing. It replaces `len` code units at
one offset and leaves every other byte — every comment, every blank
line, every alignment space — exactly as the author left it, because it
never reads them. A comment on the edited line survives.

**The edit is verified, not assumed.** The site carries the text it
claims to cover, so the span is checked against `src` before a byte is
written. The corrupting arithmetic this repository already shipped once
— `port: 0x1F` reporting canon `"31"` at column 7, so `(col,
canon.length)` writes `port: 5x1F` — is unreachable: `0x1F` is four code
units and says so, and a span that does not match is refused rather than
guessed.

**`role === 'literal'` is not the test, and that matters.** A site names
the TOKEN it points at, so a compound value reports its OPENING token
while its canon is the whole thing: `min(1)` is a literal-role
contribution whose `src` is `min`, `1+2` reports `1`, `{b:1}` reports
`{`. Splicing any of those writes the new value *into* the expression
(`a: 5(1)`, `a: 5+2`) — the same corruption class by another route.
Rather than enumerate the shapes, the `src` is parsed ALONE and required
to mean the contribution's own canon. That is decided by the same
unifier that produced the contribution, so it cannot drift from it, and
it gets the interesting case right without naming it: `0x1F` canons to
`31`, which is not its own spelling but IS the contribution's canon.

**Never worse than appending.** Where the value is not a single editable
literal in this overlay — a spread template governing other keys, a
reference whose site is the `$`, two statements pinning one path, a
literal in an included file, a constraint rather than a pin — the
assignment is appended exactly as it would have been without the flag,
plus one **warning** naming the case: `patch_not_editable`,
`patch_ambiguous` or `patch_span_mismatch` (registered in
`errcodes.tsv`). Warnings never move a verdict. Both runners assert this
for every in-place row by re-running it without the flag and requiring a
verdict at least as good. A default (`a: *1`) earns no warning at all —
appending already overrides a default correctly.

**An overlay that loads another document is refused outright**, and the
case that forces it is worth stating: an include holding `a: 42` at row
1 column 4, and the overlay holding `x: 42` at row 1 column 4. The site
is real, the text at the span really is `42`, so the verification
PASSES — and a splice that trusted it rewrites `x` while reporting a
replacement of `$.a`, with a valid verdict and no findings. The site's
`file` cannot save it: a library caller need not pass `overlayPath`, and
the Go port names the entry document for an included value anyway (issue
#66). So the evaluation that decides what to edit **denies loads**, and
what resolves is what the overlay says by itself. That removes the
ambiguity at its source rather than detecting it, costs nothing in the
shape `set` is for — an overlay it owns and appends to — and makes both
ports agree without waiting on #66.

The span verification and the no-extent guard **merged into one
condition** on the way: they read as two guards and were one question
asked twice, with the second half unreachable once loads were denied.
Merged — and ordered before the round-trip — the question is reachable
through the case that has no extent at all (`x: hello |> upper`
synthesises a call the parser never sited), so the check is exercised
rather than argued for. `spanHolds` is exported and tested directly
against sites the engine would never produce, which is the only way to
reach the half that stays theoretical; it also checks the site's `len`
against the text's own length, since a site that disagrees with itself
is exactly the state it exists to catch.

Two reporting defects went with it. The text form printed `replaced:` in
the **past tense** for edits a refused run never applied — one
assignment can be replaceable while another makes the whole run invalid,
and unlike `--dry-run` there was nothing on the line to say so; it now
says `would replace:` wherever the file was not written. And a
**successful** run carrying only a warning sent its whole report to
stderr, leaving stdout empty and `$(aontu set ...)` with nothing:
routing on the finding count was right while every finding this verb
could raise was an error, and `--in-place` made a warning possible. The
verdict decides the stream now; warnings are diagnostics beside it.

The report gains `replaced`, carrying `from`/`to` as **source text**:
replacing `0x1F` with `31` is a different edit from replacing it with
`0x1F`, and only the spelling says which. 19 rows in
`test/spec/patch.tsv`, executed by both runners; `ts/test/patch.test.ts`
and `go/patch_test.go` cover what a row cannot reach, the file paths.

### Fixed — a value nobody wrote is nowhere in particular (Go)

Found by the parity probe for the above, and fixed rather than recorded:

- **A minted value claimed row 1, column 1.** Go's `sp` zero value IS a
  position — the first byte — so a value unification produced was
  indistinguishable from one written at the very start of the document.
  `a: 1+2` met against `a: 5` reported its arithmetic RESULT at 1:1 in
  Go and at -1:-1 in TypeScript. Every constructor now starts at an
  `unsited` sentinel and the parser moves it; conjuncts, disjuncts, tops
  and nils each already did this for their own reason, and this makes it
  the invariant TypeScript has structurally. `siteOf` already guarded on
  `0 <= v.pos()` and needed no change — it was being handed a position
  that looked real. Pinned by `vet-minted-arith-operand-unsited` and
  `vet-minted-concat-operand-unsited`.
- **A piped call was sited at its left operand.** `x |> upper`
  synthesises `upper(x)`, and Go's `buildCall` took its position from
  the rule's opening token — which for a pipe is the pipe's LEFT
  OPERAND. So the synthesised call reported at `x` with src `"hello"`
  where TypeScript reported it unsited. The canonical port never had the
  choice: its `buildCall` does not site the success value at all, and
  the written path sites it afterwards. Pinned by
  `why-piped-call-is-unsited` and `why-written-call-sites-its-name`.

Two more in the same machinery are **recorded, not fixed**
(`test/spec/divergent.tsv`), and they are two rather than one because
**they fail in opposite directions**:

- **#66** — a literal in an `@"included"` file. TypeScript names the
  INCLUDED document, correctly; Go names the ENTRY document. The value
  has a home and is attributed to the wrong one, so the fix is to
  PROPAGATE the loaded document's url — Go's loader stamps none for a
  guard to preserve. Recorded a week before this work and rediscovered
  by its parity probe, which is the ledger's own failure mode and is
  left visible in the entry rather than tidied away.
- **#76** — a value minted during unification. TypeScript names NO
  document, correctly; Go names the entry document. The value has no
  home and is attributed to one anyway, so the fix is the opposite:
  withhold attribution. Go does not track whether a value was parsed or
  minted, and guarding `stampURL` on the `unsited` sentinel was tried
  and breaks `vet-unsited-junction`, which is the correct row.

Stating them as one defect — "Go names a file TypeScript does not" — is
true only of the second, and would point a fixer at clearing
attribution where #66 needs it carried further. Knowing WHICH file a
value came from is not the same as knowing whether it came from a file
at all.

Safety in `set --in-place` is unaffected by either: the overlay-alone
evaluation refuses to edit a document that loads anything, so no
attribution question arises before a write.

### Breaking — a preference is gated by kind, not by family

`port: *8080 | integer` — the default idiom this project's own
documentation and agent skill card teach — accepted `port: 1.5`, in both
implementations, and generated `{"port":1.5}`. The preference widened
its branch to the base kind `number`, so the `integer` the author wrote
was not the constraint that survived: every key written that way was
quietly a `number` key.

The gate a concrete peer had to pass to override a default was the
preferred value's **family**. That let `*2.2 & 3` through, which reads
as a kindness, and `*8080 & 3.5` through, which is the same rule seen
from the other end. No kind-based gate can keep the first and refuse the
second. The gate is now the preferred value's own **kind**
(`superpeg`), and both are refused.

What changes:

```
*8080 | integer   with  1.5      was {"port":1.5}    now [aontu/|:empty]
*2.2 & 3                         was 3               now a conflict
*2 & 3.0                         was 3.0             now a conflict
*1.5 & integer                   was integer         now a conflict
```

What does not change: the same-kind override that is the point of a
preference (`*1 & 2` is `2`, `*1.5 & 2.5` is `2.5`), a kind peer the
default already satisfies (`*1.5 & float` and `*1.5 & number` are both
`1.5`), the cross-kind refusal (`*1 & {}`), and every non-numeric
default — only the numeric leaves ever had a family to widen into.

An author who wants the whole numeric family now writes it, in the
branch, where a reader can see it: `*8080 | number` still admits `1.5`.
The `kind & (*value | kind)` shape the documentation used to prescribe
as a workaround keeps working and now says nothing the inner branch does
not; `docs/tutorial.md`, `docs/how-to.md`, `docs/explanation.md`,
`docs/reference-language.md` and the skill card teach the direct form.

**The gate is a SCALAR gate**, and the reference now says so instead of
letting a general phrasing stand for it. A preferred map or list has no
kind yardstick — `superior()` is `top` for both — so any peer overrides
one, of any kind, and replaces rather than merges it: `*{x:1}` meeting
`"s"` is the string. That long predates this change and both ports agree
on it; it is now pinned (`pref-struct-*` in `test/spec/pref.tsv`) rather
than merely true, so it cannot move in one port or by accident. Write
`{x:*1}` rather than `*{x:1}` when you mean a map whose `x` defaults.

Pinned by `test/spec/number-tower.tsv` (the `pref-*-leaf-*` and
`pref-idiom-*` rows) and `test/spec/pref.tsv` (the cross-kind gate rows,
renamed `pref-family-gate-*` → `pref-kind-gate-*`). The newly-failing
rows are `errc`, not `err`: message text is not in cross-port parity but
codes are, and these codes (`no_scalar_unify`, `scalar-type`,
`|:empty`) are now promised to a reader by name in the teaching
documents, which makes them public surface. Closes §6 of the 2026-08-21
status report, and supersedes the phase-1 implementation note in
`sketch/number-tower.md` that argued for the family gate — the note
is kept, with its reasoning and the reason that reasoning was
incomplete. TypeScript and Go move together.

### Added — a site has an extent

A finding's site was a point: `row` and `col` and nothing else. The only
length a consumer could reach for was the **canon**, and canon is not
source text — vetting `port: 0x1F` reports `value: "31"` at column 7, so
replacing `(col, value.length)` writes `port: 90001F` and corrupts the
document. The same arithmetic already shipped in the language server,
where hovering `0x1F` highlighted `0x` and hovering `1F` answered
nothing at all.

Sites now carry **`len`**, the span in UTF-16 code units — the units
`col` is already counted in — and **`src`**, the source text that span
covers, in both implementations:

- `aontu vet` findings: every site gains both.
- `aontu why`: each conjunct's site gains `len`, and the conjunct gains
  `src` beside its `canon`, so the value and its spelling are both on
  the page.
- The language server sizes hovers and diagnostic ranges by the real
  span, falling back to canon only where a value carries none.

Both are `-1` and `""` when unknown, and a report **never guesses**: a
consumer must not edit a site that says so. The parser had the extent
all along — the token that supplies `row` and `col` also carries its
text — so this reads what was already there rather than computing
anything new.

`src` is what makes a span **verifiable**, and that turned out to
matter. A site names the TOKEN it points at, exactly as `row` and `col`
always have, so a scalar reports its whole literal while a compound
reports its opening token: `min(1)` reports `src: "min"`, a map reports
`src: "{"`. Read the document at `(row, col, len)`, compare it to
`src`, and refuse when they differ — which turns "replace the name and
orphan the arguments" from an undetectable mistake into a caught one.

**Compatibility, precisely.** The JSON is additive: anything READING a
report — `row`, `col`, `value`, `canon` — is unaffected and simply sees
two more keys. TypeScript code that CONSTRUCTS a `VetSite` is not:
`len` is required on the type, so a synthetic report must now state a
span (`-1` where there is none). That is deliberate — the guarantee
worth having is that every site a report carries has the field — and it
costs nothing here, because `vet` itself ships first in this same
unreleased 0.53.0 line: the newest published version is 0.52.1, which
has no `vet` verb at all, so no released consumer constructs one. An
earlier draft of this entry said "existing consumers are unaffected"
without that distinction, which was true of readers and not of
constructors.

### Fixed — what happened when the gates that never ran, ran

Making the Go CI matrix real and adding a coverage job turned two
long-dormant gates on. Both failed immediately, and neither failure was
a flake.

An earlier draft of this entry recorded the Windows absolute include as
a shared gap that could not be fixed without a Windows machine. Both
halves of that were wrong, and it is fixed below.

- **An absolute include was resolved against the base on Windows.**
  The resolver stack tests absoluteness with a leading `/` or `\`
  (`multisource.ResolvePathSpec`), which no drive-letter path passes,
  so `@"C:/other/schema.aon"` was joined onto the entry's directory and
  never found — and because the confinement check sits inside the
  successful-read branch, a rooted profile answered "source not found"
  where it should have answered "include denied". This was a **Go-only
  divergence**, not the shared gap first recorded: the TypeScript
  package survives the same library rule by accident, its file resolver
  appending `resolve(base, 'node_modules', path)` as a fallback that
  win32 `path.resolve` collapses to the absolute path. Fixed with
  `filepath.IsAbs`, which is the platform's own rule — false for `C:/x`
  on Linux, where `C:` is a legal directory name and the include must
  keep resolving against the base, and true on Windows. No hand-written
  platform branch, and the POSIX arm is covered by the suite that runs
  there.
- **`aontu agentsmd --write` cut one byte after its end marker**,
  assuming the LF of that line. On a CRLF document it took the CR and
  left the LF, so every regeneration of an `AGENTS.md` gained a blank
  line. Where the marker is the document's last content it indexed past
  the end: **Go panicked while TypeScript returned cleanly** — a crash
  on one port and a result on the other. Both now skip an optional CR
  then an optional LF, bounded by the length.
- **Windows had no user module cache.** The location rule read
  `XDG_CACHE_HOME` then `HOME`, neither of which Windows sets by
  default, so `aontu mod get` had nowhere to write and a module fetched
  a moment earlier came back `module not fetched`. Both implementations
  now take `LOCALAPPDATA` on Windows, beneath `XDG_CACHE_HOME` and
  `HOME`, both of which remain honoured everywhere: the order is
  explicit before implicit, because a platform default that overrides
  what the environment was told is not a default. The rule takes the
  platform as an argument so the Windows arm is tested from Linux.
- **The VS Code extension never started its server on Windows.** npm
  installs the entry point as the shim `aontu-lsp.cmd`, and
  `CreateProcess` will not execute a `.cmd` without a shell — so the
  extension's own default command failed on the path the docs describe.
  Spawned through a shell on win32 only.
- **The Go port had never been tested on Windows.** `build-go` declared
  three operating systems while hardcoding `runs-on: ubuntu-latest`, so
  the Windows job had never once run on Windows — and fifteen tests
  failed there the moment it did. Every one interpolated a native path
  into Aontu SOURCE, where a backslash is a string escape: the resolver
  received `C:UsersRUNNER~1...oot` for `C:\Users\RUNNER~1\...\root`,
  `\r` arriving as a literal carriage return. The canonical port has
  guarded this since it was written; the Go twin never got the guard.
  It has it now, spelled as an unconditional replace rather than
  `filepath.ToSlash`, so the behaviour is testable off Windows — and it
  is tested there, on a path carrying real backslashes.
- **The coverage gate broke on a newer toolchain than contributors
  run.** `go tool cover` moved where an if-body's coverage block
  begins — go1.24 opened it at the `{`, on the `if` line; a later
  release opens it at the body's first line — and `covmerge` matched a
  `//coverage:ignore` against that one line. Forty-two justified
  exclusions stopped applying at once, reporting as ADR-002 failures.
  A line marker now reaches its statement's **body**, brace to brace,
  compared by position rather than by line: widening to the whole
  statement instead would reach past the body into the `else` chain —
  a sibling arm the author never marked — and excuse genuinely
  untested code, silently, with the gate green. Both directions are
  pinned by tests. And a marker that matches **no** block is now
  reported by source position, because the original incident announced
  itself only as forty-two unrelated coverage failures when what had
  happened was that every marker stopped working.
- **The coverage job measured a build it never made.** It ran the
  committed `dist-test/**` from a fresh checkout without building, so
  a change to `ts/src` that forgot to rebuild would have been graded
  against the old code and kept its old 100 %. It now builds first,
  and fails if the committed `ts/dist` differs from what the build
  produces — a stale artifact means every other CI job just tested
  code the branch does not ship.
- **`vet-action` expanded globs in its inputs.** The unquoted
  expansion that splits whitespace also performs pathname expansion,
  so a data path of `[ab].json` became `a.json b.json`: the action
  validated two files nobody asked for and went green over the one
  they did. Split with `set -f`.
- **`vet`'s schema-side findings repeated once per data file.** A
  broken schema is one fault however many candidates are named, and
  `error` means exactly that — the run could not be set up from the
  truth's side. Concatenating the per-file reports emitted the
  identical finding N times and, past the cap, called the report
  `truncated` over a single underlying problem. Invisible until the
  `error` verdict started carrying findings at all.
- **`--jsonl` ended its stream with a record that was not JSON.** The
  REPL's closing newline is for a human leaving a prompt line; in a
  protocol whose whole contract is one JSON object per line it added a
  bare empty line, and a harness parsing every line failed after every
  command had succeeded. Both ports' tests had trimmed it away; they
  now assert every line.
- **The LSP mishandled a real Windows workspace root**, in both
  implementations. `file:///C:/Users/me/project` — three slashes, the
  shape every editor sends — became `/C:/Users/me/project`, so the
  workspace-root confinement compared real paths against nonsense and
  an editor on Windows got no confinement it could rely on. Neither
  port's tests caught it because both built `'file://' + path`, two
  slashes, which no client sends. The leading slash is now dropped
  before a drive letter and nowhere else, so a POSIX path keeps its
  root; the tests send what a client sends. Three more divergences in
  the same function fell out of fixing it, all now closed: a malformed
  percent-escape **threw** in TypeScript where Go swallowed it; a
  well-formed escape naming a raw byte (`%FF`, a legal Linux filename)
  decoded in Go and could not in JavaScript, so the two derived
  different workspace roots for a uri neovim really sends; and `file://`
  alone yielded `''`, which is not nullish and therefore survived
  TypeScript's `??` chain to become a confinement root of `''`. All
  nineteen uri shapes now agree between the ports, byte for byte.
- **One malformed field discarded the whole LSP trust configuration**
  in the Go port. The `initialize` params were decoded into typed
  fields on one struct, so `"rootUri": 42` failed the unmarshal and the
  session opened **unconfined** — failing open on the one surface that
  must not. Each field is read on its own now, as the canonical port
  already did.

### Fixed — a sixth verdict flip, and two costs on the refusal path

Raised by the automated review on #72 and confirmed by measurement.

- **A quantifier on `\b` or `\B` flipped the verdict.** The rule that
  refuses `^{1}` and `${1}` — nothing to repeat, a syntax error under
  JavaScript's `u` flag and an accepted assertion under RE2 — shipped
  covering the two anchors only, on a comment asserting that the word
  boundaries "quantify identically in both". They do not:
  `re("\\b{1}x")` was `constraint_pattern` in TypeScript and an
  accepted schema in Go. All four assertions now take the same rule,
  refused in the normaliser before either engine compiles
  ([ADR-003](ADR.md)). The shared row that claimed to pin this tested
  a quantified **backspace** — one backslash where the regex needs two
  — so it passed while the real case diverged; it is renamed for what
  it tests, and the boundary rows it was standing in for are added.
- **Rejecting a long repeat bound was quadratic in Go.** The scan
  built the digit run into a string one character at a time, rebuilding
  the whole immutable string per digit, so `x{111…1}` with 200 000
  digits took **8.0 s** and gigabytes of transient copying before the
  overflow was ever detected — on a path that runs over a
  caller-supplied pattern and is counted by no evaluator budget. The
  digits are folded as they are read: the same input now takes 8 ms.
  Every verdict, and the order the two failures are detected in, is
  unchanged.
- **The packaged skill shipped two broken links.** `prepack` copies
  `docs/skill/` to the package root, two levels closer to it, so
  `../../grammar/aontu.gbnf` resolved outside the tarball and
  `../../test/spec/errcodes.tsv` named a tree the tarball does not ship
  at all. Staging now rewrites both and refuses to pack if a rewrite
  stops matching; a test fails in CI if a new escaping link is added.

### Fixed — the report says WHAT, not only whose fault it is

Four defects the 2026-08-21 status report's repair-loop walkthrough
turned up, all of them in the part an agent loop reads. Fixed in both
implementations.

- **`vet`'s `error` verdict now carries its finding.** A schema that
  does not stand up — a contradiction inside it, a document that will
  not parse, a merge marker — used to answer `findings: []` with exit
  4, so a caller was told the truth was unusable and never what or
  where, while `aontu <schema>` rendered the same fault in full. The
  finding now travels with the verdict, every site in the schema. Two
  causes, and the second is the general one: the provenance walk
  stopped AT a nil, so a failure's OPERANDS — which are what a
  finding's sites are — went unstamped and named no file. Both walks
  now descend into them. `aontu set` inherits the finding: an entry
  that will not parse names the parser's code.
- **A parse failure keeps its position.** The machine-readable path
  reported `row: -1, col: -1` for a fault the human renderer draws a
  caret under; the parser knew all along and the rendered message held
  the only copy. Sites now carry the real 1-based row and column.
- **`vet --at` naming nothing reports too**, with the same `no_path`
  finding `get` and `why` give — "did you mean" included — instead of
  exit 4 and an empty list.
- **A mistyped verb is a usage error, not a silent success.** Verb
  dispatch reads the first argument only, and anything matching no
  verb fell through to the bare form as a file name, last one winning
  — so `aontu vet2 schema.aon good.json` printed `good.json` and
  **exited 0**, which in a tool loop reads as a passing validation.
  The bare form has always been documented as `aontu [options]
  [file]`, singular; a second file name is now exit 2, naming the
  likely cause. A file genuinely named like a verb is still reachable
  as `./vet`.

### Added — the loop, and the documentation, are executed

- **An end-to-end repair-loop test**, in both implementations:
  emit → vet → why → set → re-vet through the whole command, with the
  exit code asserted at every step. The shared suite pins each verb in
  isolation, so every verb could be right and the loop still not
  close. Three arms — the loop that closes, the pinned value that
  refuses the repair and leaves both files untouched, and the schema
  that does not stand up.
- **The teaching documents are held to the engine.** Every
  `aontu`/`aon` example in `index.md`, `tutorial.md`, `how-to.md` and
  `reference-language.md` must parse, and every one that states its
  result must generate exactly that. The skill sources were already
  executed this way; the prose documentation was not.

### Fixed — the two release blockers (security, and cross-port parity)

Both were found by driving the delivered surface end to end
(`sketch/capability-review/status-2026-08-21.md`) and had to be closed
before this line could be published.

- **A served evaluation no longer executes caller-supplied code.**
  `vet`, `get`, `why` and `diff` took no trust profile at all, so a
  document containing `@"x.js"` was `require()`d in the evaluating
  process — and four of the MCP server's six tools ran that way while
  the module and the API reference both claimed confinement. The
  library entry points now take a `trust` option, and the MCP server
  INJECTS the confined profile into every tool from one place, so a
  tool cannot run unconfined without visibly discarding it. Covered
  per tool from the live tool list, and against the spawned
  `bin/aontu-mcp.js`.
- **The two ports no longer disagree about `vet`'s verdict.** Five
  constructs flipped, in both directions:
  a call whose target is not a name (`f(1)(2)`, `(1)(2)`,
  `upper("x")(2)`) — Go returned the last term and answered `valid`
  where TypeScript refused; `path()` given something that is not a
  path (`path([1,2])`, and every spelling of a `-0` segment) — Go
  handed the argument back; and two regex cases where RE2's own
  compile failure reached the user, contrary to ADR-003 — a repeat
  count above 1000, and a brace that opens no counted quantifier
  (`x{y}`), which JavaScript's `u` flag calls a syntax error and RE2
  reads as a literal. The repeat bound is now Aontu's, checked in the
  normaliser before either engine compiles. Two more of the same
  family, found by sweeping around it: a quantifier applied to `^` or
  `$`, and a `}` that closes no counted quantifier — JavaScript's `u`
  flag calls each a syntax error where RE2 accepts it. Shared rows pin
  all of it, in both runners (counts live in the register). The sweep
  stopped one construct short: `\b` and `\B` are assertions too, and
  the entry above closes them.
- **A refused call keeps its position and its code.** The non-name
  refusal is sited where TypeScript sites it, rather than rendering
  `<no-file>:-1:-1`, and survives a pipe (`0 |> f(1)(2)`) as
  `unknown_function` instead of being reclassified `pipe_target`.

One related divergence is recorded rather than fixed: under an
`@"…"` include the Go port names the entry file on a schema-role
site where TypeScript names the included file (row and column agree)
— OPEN #66 in `test/spec/divergent.tsv`.

### Added — the rest of the capability review (G1 completion, G3–G8)

Everything after `re()` below landed in this line too; this heading
summarises rather than itemises, and the
[progress register](sketch/capability-review/progress.md) is the
per-phase record with pins. In both implementations unless noted:

- **Constraint algebra completed** (G1 phases 3–6): `length` and
  `unique`, cross-field arguments with residuation, the `must`
  evaluate-only check, and the `lossy_integer_literal` exactness
  rule.
- **`aontu vet` completed** (G2 phases 3–6): the CLI verb, the Go
  port, SARIF and `--watch`, the in-repo `vet-action/`, and
  multi-error collection.
- **Subsumption and evolution** (G3): the `subsume` and `breaking`
  verbs, `$.aontu_policy.compat`, `deprecate()`, the
  default-validity lint, and `trim --check`.
- **Identity and relations** (G4): `id()`, `refer()`, the derived
  entity/edge graph, the bundled `std/system` vocabulary, and
  `aontu relations`.
- **The trust profile** (G5): include capability, deterministic
  `passes`/`depth` budgets, and the include manifest — the
  capability default flip is still staged for the next major.
- **Distribution, local half** (G6): the hash form and
  `aontu hash`, module identity and resolution,
  `mod tidy`/`mod vendor`/`mod manifest`,
  and the publish boundary; the two network verbs are not built.
- **Machine access** (G7): `aontu get`, `why` with the provenance
  recorder, the overlay `set`, the path-addressed `diff` (API and
  MCP), the MCP server
  (TypeScript), the published grammars, `agentsmd`, the skill, and
  the REPL inspection mode (`--jsonl` still unreachable in the Go
  CLI — the register's G7.7 records it).
- **Generation** (G8): `pack`, `each`, `filter`, `match`, the
  placeholder `_`, and the `|>` pipe.

## Go 0.1.10 — 2026-08-17 · TypeScript 0.52.1

### Added — `re()`, pattern membership in the constraint algebra

The constraint algebra gains its sixth atom (capability G1 phase 2).
`re(p)` admits a string matching `p`, in both implementations:

```
name: string & re("^[a-z][a-z0-9-]{0,62}$")
```

- **Matching is unanchored**, as it is in both host engines, so
  `re("el")` admits `"hello"`. Anchor with `^` and `$` to constrain the
  whole string.
- **The string kind is implied**, so `string & re("x")` canonicalises to
  `re("x")` — the same rule that already makes `number & min(0)`
  canonicalise to `min(0)`.
- **Patterns accumulate and are never simplified.** `re("x") & re("a")`
  keeps both, sorted by pattern text, and a value must match every one.
  Two patterns are never declared empty at composition time: that would
  be regex containment, which this algebra deliberately does not do, so
  a contradiction between patterns surfaces against data instead.

**Aontu defines the pattern language; the host engines are rewritten to
it** (new **ADR-003**). TypeScript compiles with JavaScript's
backtracking `RegExp` and Go with RE2 — different languages, in
different complexity classes, over different alphabets. Rather than
enumerate the differences and refuse them (which leaked three times:
`\A` is an anchor in RE2 and a literal `A` in JavaScript, `\s` matched
U+00A0 in one engine only, and `.` counted UTF-16 units in one and code
points in the other), `re()` **normalises** the pattern before either
engine compiles it:

    \d  [0-9]              \D  [^0-9]
    \w  [0-9A-Za-z_]       \W  [^0-9A-Za-z_]
    \s  [ \t\n\r\f\v]      \S  [^ \t\n\r\f\v]
    .   [^\n]              \A  ^        \z  $

These are Aontu's definitions, not either host's. Note that **`\s` is
those six ASCII characters only** — it does not match U+00A0, though
JavaScript's does. Matching counts code points in both.

Refusal is reserved for what rewriting cannot reach: constructs one
engine lacks (backreferences, lookaround), spellings that change meaning
wholesale (any `(?…)` but `(?:`), and a quantifier applied to a group
containing a quantifier or an alternation — that last about *cost*, not
meaning, since `(a+)+$` against twenty-nine characters takes 45 seconds
in JavaScript and 0.065s under RE2, and a regex match is counted by no
evaluator budget. Refusals raise the registered `constraint_pattern`
code, and the message restates the whole accepted subset so an author
need not consult the reference.

Canon renders the pattern **as written**, never the rewritten form.

Pinned by the new `test/spec/constraint-re.tsv` (89 shared rows,
promoted from `test/spec/draft/` with every expectation re-probed
through both engines). The builtin registry goes from 17 to 18 names,
in both ports and both LSP completion lists. `test/spec/files/regex-corpus.tsv`
is a differential corpus of 400 generated patterns: both ports run their
own normaliser over it and must reproduce the pinned verdict byte for
byte, so a drift fails in whichever port drifted.

## Go 0.1.4 — 2026-06-22 · TypeScript 0.47.0 (unreleased)

### Breaking — the number tower (TypeScript and Go)

`number` is no longer a leaf of the lattice. It is now the pure
supertype of four **disjoint** numeric leaves — `integer`, the new
`float`, and two new exact leaves, `biginteger` and `bigdecimal`,
reached only through the new `0d` literal prefix:

```
number                the set of all numeric values
├── integer           int64-window exact
├── float             IEEE-754 binary64        (what number used to name)
├── biginteger        unbounded exact integer  (0d123)
└── bigdecimal        exact base-10 decimal    (0d0.1)
```

Alongside it, every numeric operation the language has is now **exact
or an error**: nothing rounds silently any more, in either port. The
rationale is in `sketch/number-tower.md`; the contract is pinned
by the shared `test/spec/number-tower.tsv` and is identical in both
implementations.

**Migration in two lines.** A schema that said `number` and *meant*
binary64 must now say `float`. A value that binary64 cannot hold
exactly must now be written `0d` — where such a value was previously
rounded in silence, it is now refused.

- **`number` widens to a supertype; `float` names the binary64 leaf.**
  `number` now admits a value of *any* numeric leaf and no concrete
  value ever carries it; `float` is a new kind keyword for the
  IEEE-754 binary64 leaf. Kind meets follow from disjointness:
  `number & float` → `float`, `number & 1.5` → `1.5`, and
  `float & integer` is an error (two leaves describe disjoint value
  sets, so they have no common lower bound). The `super()` ladder
  gains its real rung: `super(1.5)` → `float` (was `number`),
  `super(float)` → `number`, `super(number)` → `top` — one landed row
  (`number-model.tsv:super-float-canon`) flips. What breaks: a schema
  written `a: number` still admits everything it admitted, and now
  *also* admits `0d` values — the new schema subsumes the old, so
  existing data is unaffected, but a schema that meant "binary64 only"
  silently became more permissive. *Write `float` where you meant the
  binary64 leaf, and keep `number` where you meant "any number".*

- **`0d` literals, and the two exact leaves.** `0d` opts a literal into
  an exact leaf, and the leaf follows the source exactly as R1's `.`
  rule already did: digits only is a **biginteger** (`0d5`, `-0d5`,
  `0d123456789012345678901234567890`), while a `.` or an exponent
  anywhere makes it a **bigdecimal** (`0d0.1`, `0d1.5e2`, `0d1e3`).
  The exact leaves are reached *only* this way — never by promotion,
  coercion or inference — so a document that writes neither `0d` nor
  `float` means exactly what it meant before. Details that are
  contract, not incidental:
  - **One value, one rendering.** Scale is presentation, not identity,
    so a literal normalises at parse: `0d0.10`, `0d0.1` and `0d1e-1`
    are the same value and canon as `0d0.1`. An integral bigdecimal
    keeps one decimal place (`0d1e3` canons as `0d1000.0`), because
    `0d1000` would reparse as a *biginteger*. Negative zero never
    survives: `-0d0` is `0d0`, `-0d0.0` is `0d0.0`.
  - **The leaves are disjoint.** `5 & 0d5`, `1.5 & 0d1.5` and
    `0d5 & 0d5.0` are all errors, for the same reason `1 & 1.0` is:
    a cross-leaf meet would have to pick a kind, which makes `&`
    asymmetric in kind.
  - **The sign goes before the prefix** (`-0d5`). `0d-5`, `0d.5` and a
    bare `0d` are not literals.
  - **An exactness budget, not a rounding mode.** At most 4096
    coefficient digits and an absolute scale of at most 4096, checked
    at parse and at every operation; beyond it the value is refused
    (`decimal_budget`), never approximated. `0d1e1000000000` is
    rejected on sight rather than materialising a gigabyte of zeros.
  - **Programmatic construction obeys the same contract**, including
    the budget: Go gains `NewBigInteger(*big.Int)` and
    `NewBigDecimal(string)`, TypeScript `BigIntegerVal` (a `bigint`)
    and `BigDecimalVal` (a string). A float argument is deliberately
    not accepted — it has already rounded before the library can see
    it.

  What breaks: `0d12` used to be the bare string `"0d12"`, `0d1.5`
  used to be a path-reference error, and `-0d5` used to be a
  `negative` error. *Quote it (`"0d12"`) to keep the string.*

- **Arithmetic is exact, and `integer + integer` now refuses an inexact
  sum.** The exact ladder is `integer < biginteger < bigdecimal`: a
  mixed exact operation promotes to the widest operand, is computed
  exactly, and never demotes (`1 + 0d0.5` → `0d1.5`, `0d7 + -0d2` →
  `0d5`). `0d0.1 + 0d0.2` is `0d0.3`, which is the reason the exact
  leaves exist — binary64 gives `0.30000000000000004`. `float` stays
  off that ladder with its existing contagion against `integer`
  (`1 + 2.0` → `3.0`, unchanged), and mixing it with either exact leaf
  is a hard error in **both** operand orders (`1.0 + 0d2` and
  `0d0.5 + 1.0` are both `exact_float_mix`): an exact value never
  silently becomes a binary float. `upper()`/`lower()` are exact
  ceiling/floor keeping the argument's kind, unary minus negates
  exactly, and string concatenation renders marker-free digits
  (`"q" + 0d0.1` is `"q0.1"`, never `"q0d0.1"`).

  The breaking part is plain `integer + integer`. It is now computed
  exactly — `bigint` in TypeScript, checked `int64` in Go — and the
  exact answer must then satisfy the same storage contract R1 applies
  to a literal: integral, inside int64, **and** exactly representable
  in binary64. Binary64 addition silently rounded sums of exact
  operands, so `4503599627370496 + 4503599627370497` produced
  `9007199254740992` instead of `…993`; it is now an
  `inexact_integer_sum` error. The exactly-representable half of the
  test is what keeps the ports together: Go's `int64` can hold sums
  TypeScript's double cannot, so both refuse rather than diverge.
  *Write the operands as `0d` literals for a sum that leaves the exact
  binary64 window.*

- **Lossy integer literals are refused, with a `0d` escape.** An
  integer-source literal — plain decimal, or `0x`/`0o`/`0b`, with or
  without a non-negative exponent — whose value binary64 cannot hold
  exactly is now a located parse error (`lossy_integer_literal`) whose
  hint names the fix. **The rule is exactness, not magnitude.**
  `9007199254740992` (2^53), `100000000000000000000` (10^20), `1e21`
  and `0x10000000000000000000000000000000` (2^124, a power of two) are
  all exact and remain values; `9007199254740993` (2^53+1),
  `0x7fffffffffffffff` (2^63−1, which rounds *up* to 2^63) and
  `0xffffffffffffffff` (2^64−1) are refused. Literals and computed
  sums ask one shared exactness predicate, so they cannot disagree
  about what exact means. Six landed rows flip
  (`scalar.tsv:hex-big`/`hex-big-canon` and the `number-model.tsv`
  lossy rows).

  This reaches beyond `0d`-using documents: a plain JSON document
  containing `{"x":9007199254740993}` writes no `0d` at all, yet flips
  from silently generating a rounded number to an error. That is the
  deliberate point — refusal over corruption — but it means the
  JSON-superset guarantee is "every JSON document parses", not "every
  JSON document behaves identically". *Write `0d9007199254740993` to
  keep the exact value.*

- **Exact generation, and a new public `exactJSON` export
  (TypeScript).** An exact value now reaches JSON as exact digits. Go
  `Generate` returns `*big.Int` for a biginteger and `*Decimal` for a
  bigdecimal; `encoding/json` already emits exact digits for the
  former and the latter has a `MarshalJSON`, so the Go CLI is
  unchanged. TypeScript `generate()` returns a native `bigint` and a
  `Decimal` — and `JSON.stringify` **throws** on a `bigint`, with no
  replacer able to emit an unquoted number. TypeScript therefore gains
  its own emitter, `exactJSON(value, indent?)`, exported publicly
  alongside the `Decimal` class; the CLI (indented) and the shared
  suite's byte-exact `gens` mode (compact) both go through it, so
  neither can drift from the other or from Go. JSON itself was never
  the obstacle — a JSON number is arbitrary-precision text.

  What breaks: a TypeScript consumer of `generate()` on a document
  that uses `0d` receives `bigint`/`Decimal` where it expected
  `number`, and `JSON.stringify` on that output throws. *Use
  `exactJSON`.* A `0d`-free document generates exactly what it
  generated before.

- **An integer past 2^53 now generates as a `bigint` (TypeScript).**
  Aontu's `integer` leaf is an int64 window, but TypeScript stores it in
  a double, and above `Number.MAX_SAFE_INTEGER` a double no longer
  renders its own digits: `x:1152921504606846976` (2^60) generated and
  canoned as `1152921504606847000` — a *different* integer that merely
  rounds to the same double — while Go printed the true value from its
  int64. That was the parity ledger's last entry (issue #21), and it is
  now closed: TypeScript renders an integer-kind value by its exact
  digits in canon, and `generate()` hands back a `bigint` past the
  safe-integer line so `exactJSON` can write those digits. `Number.
  isSafeInteger` is the threshold because it is exactly "this double is
  an integer that renders its own digits".

  This is not a rendering choice made to force agreement: the tower's
  refusal of lossy literals means both ports now hold *exactly* the
  value the source asked for, so there is a right answer, and Go was
  already printing it.

  What breaks: a TypeScript consumer reading an integer above 2^53 out
  of `generate()` receives a `bigint` where it expected a `number`, so
  `out.x + 1` throws a `TypeError`. Those are precisely the values that
  were already silently wrong — a loud failure replaces a quiet one.
  *Nothing below 2^53 changes, in type or in bytes.* Go is unaffected:
  its leaf is an int64, exact at every magnitude, so it returns an
  `int64` throughout. The serialised JSON now agrees in both ports.

- **`NewInteger` refuses an inexact `int64` (Go).** Programmatic
  construction now obeys the same storage contract as a literal:
  `NewInteger(9007199254740993)` was exact in Go and unreachable in the
  canonical TypeScript port, a divergence no parse-time rule could see
  because no literal can express it. An `int64` that binary64 cannot
  carry exactly now yields a nil value carrying the same "not exactly
  representable" hint — and the same `0d` escape — that a lossy literal
  gets, so it surfaces at `Generate` rather than corrupting the
  document. The signature is unchanged. *Use `NewBigInteger` for an
  exact integer of any size.* The rule is exactness, not magnitude:
  `math.MinInt64` is a power of two and still constructs.

- **Three new reserved words, plus the `0d` prefix.** `float`,
  `biginteger` and `bigdecimal` are kind keywords; all three were
  ordinary bare strings, as was any `0d…` run. Nothing in the
  repository, the shared suite, the docs or the editor files used any
  of them meaningfully, but a real document might. The concrete shape
  this takes for a *reference* is worth naming: `a:$.float` against a
  `float:` key now fails exactly as `a:$.number` already did — the
  pre-existing keyword-versus-path behaviour, reached by one more
  word. *Quote them (`"float"`) to keep the string.*

- **A preference is now overridden by a peer of a sibling numeric
  leaf.** `a:*2 & 3.0` was an error and now yields `3.0`. This is a
  loosening, and it removes an asymmetry that existed only because
  `number` was simultaneously the binary64 leaf and `integer`'s parent
  — the mirror case `a:*2.2 & 3` already worked. `PrefVal` uses
  `superior()` as its override gate, so moving a float value's
  superior from `number` to `float` would otherwise have *tightened*
  four behaviours both ports agreed on before the tower (`*2.2 & 3`,
  `*lower(2.2) & 3`, `*upper(1.1) & 3`, `*1.5 & integer`); the gate
  therefore tests the numeric **family**, not the leaf. *Nothing to do
  unless you relied on the error.*

- The shared spec gains `test/spec/number-tower.tsv`, and the runners
  gain a fourth mode, `gens`, which compares the **byte-exact** JSON
  serialisation of a generated value. The existing `gen` mode decodes
  through float64 on both sides, so two distinct exact integers above
  2^53 compare equal there — exactness is unassertable without `gens`.

### Fixed — spreads & `type()` (TypeScript and Go)

- **`key()` through spreads (TypeScript and Go)**: `key()` (and other
  path-dependent functions) no longer leak the *source* key when a spread
  is applied through a `$ref` (`&:$.ref`) or through nested maps — they
  resolve to the destination key at each level. The TypeScript behaviour
  was brought to full Go parity.
- **`type()` spreads now apply (TypeScript and Go)**: a `type()` used as a
  spread emits its constrained values at the destination rather than
  marking the destination as a type, so `&:type({k:key(),x:number})`
  behaves like the non-type spread `&:{k:key(),x:number}` (`key()`
  resolves to the destination key, kinds constrain, fields are emitted).
  This holds for both inline and `$ref` spreads and for nested types;
  previously an inline `type()` spread dropped the child in TypeScript and
  a `type()`+`key()` spread errored in Go. Type/hide marks on applied
  spreads are cleared recursively.
- Salvaged the `perf0` spread spec corpus into the shared
  `test/spec/spread-*.tsv` suite, run by both implementations.

### Fixed — fragility audit

- **Deep-structure marks (TypeScript)**: `walk()` defaulted to a depth
  limit of 32 and silently returned partial, so `$ref`/function
  mark-clearing missed marks on structures nested deeper than 32 levels
  (wrong gen output). The default is now high enough that real configs
  are never truncated while still bounding accidentally-cyclic walks.
- **Deep-input safety (Go)**: `asVal` now bounds its recursion
  (`maxNodeDepth`), so pathologically deep input yields a clean
  `max_depth` error instead of an unrecoverable stack overflow; this
  also transitively bounds `setPaths`/`clonePath`. (Extremely deep input
  can still exhaust the underlying `@tabnas` parser, which has no depth
  option — a dependency limit.)
- **Trial-mode exception safety (TypeScript)**: `DisjunctVal.unify`
  restores the swapped `ctx.err`/`ctx._trialMode` in a `finally`, so a
  throw inside a member trial can no longer leak `_trialMode=true` (which
  would collapse later real errors to the shared `TRIAL_NIL` sentinel).
- **Disjunct defaults (TypeScript and Go)**: when generating a disjunction
  with preference (`*`) members, the fold over the preferred members
  indexed the unfiltered member list, so prefs that were not the leading
  alternatives were skipped (`1 | *{x:1} | *{y:2}` produced `{x:1}`
  instead of `{x:1,y:2}`). Both implementations now fold over the filtered
  list. Regression rows added to `test/spec/disjunct.tsv`.
- **`unknown_var` diagnostic (TypeScript)**: an undefined `$var` reported
  `invalid_var_kind` because the `unknown_var` branch fell through the
  `typeof` ladder; it now reports `unknown_var`. (Go already reported it
  correctly.)
- **`NumberVal` validation (TypeScript)**: the constructor used the
  coercing global `isNaN`, which accepts `null`/`''` as numbers; it now
  uses `Number.isFinite`, matching `IntegerVal`.
- **Robustness (TypeScript)**: `isExpect` is now declared/defaulted on the
  `Val` prototype like every other type discriminator (previously it
  worked only because `undefined` is falsy); the unify catch-all now
  preserves the original error message (and flags stack-overflow
  `RangeError`s) on the `internal` Nil instead of discarding it.

### Changed — hardening & docs (fragility audit)

- **Go**: the per-base parser cache (`langForBase`) is now bounded
  (`maxLangCache`) so long-running hosts (e.g. the LSP) cannot grow it
  without limit.
- **Go**: a source map key in the reserved sentinel namespace (prefix
  `\x00aontu_`, used internally for key order / spreads / optional keys)
  is now rejected with a clean parse error instead of silently colliding
  with that internal state. (The TS implementation stores the state under
  a `Symbol` and is already immune.)
- Documented that a `parse()`/`Parse()` result is **single-use**:
  `unify`/`generate` refine the tree in place (the MapVal/ListVal TOP
  fast-path returns `this`), so the same Val must not be re-unified,
  re-generated, or shared across threads. The public entry points
  re-parse per call, so this only affects callers that hold a parsed Val.
- Documented the security model of the `@"file"`/`@"pkg"` resolvers
  (they read any reachable file/module; supply a confined resolver in
  less-trusted contexts), the process-global Val id counter's growth, and
  the requirement to pin `@tabnas` versions exactly because the spread /
  optional rules depend on parser internals.

### Changed — parser packages (TypeScript and Go)

- **Go**: migrated the parser from the `github.com/jsonicjs/*` Go modules
  to the `github.com/tabnas/*` modules (`tabnas/jsonic`, `tabnas/expr`,
  `tabnas/multisource`, `tabnas/path`, `tabnas/directive`). Behaviour
  unchanged; the full suite passes. Adaptations: the `RuleSpec` API moved
  from exported slice fields to methods (`PrependOpen`/`AddClose`/`AddAC`);
  and the map `Merge` now returns the value as-is for a new key
  (`prev == nil`) — `tabnas/multisource` calls `Merge` for every key of a
  top-level `@"file"` load, and `asVal(nil)` is an empty map, so the old
  code wrongly produced `{} & val` and dropped the loaded keys.

- **TypeScript**: migrated the parser from the `@jsonic`/`jsonic` packages
  to the `@tabnas` packages (`@tabnas/jsonic`, `@tabnas/expr`,
  `@tabnas/multisource`, `@tabnas/path`, `@tabnas/directive`,
  `@tabnas/debug`). Behaviour is unchanged — the full suite (393 tests)
  passes. Three integration points needed adapting to `@tabnas`'s parser:
  - the parser core is split into `@tabnas/parser` + `@tabnas/jsonic`, so
    plugin `Plugin` types are reconciled via a small `asPlugin` cast and
    the model resolver is typed against `Tabnas`;
  - literal scalars are wrapped into Vals in the `val` rule's *after-close*
    (`.ac`) hook rather than before-close, because `@tabnas` re-resolves
    the scalar token during before-close;
  - `MultiSource` is applied before the grammar customisation so the `@`
    directive's `val` alt survives, and the spread/optional `val→map`
    dives reset to a fresh node (`@tabnas` parent-seeds a descended node,
    which otherwise made nested `&:`/`?:` maps share — and self-reference —
    their parent's node).
- Requires Node.js >= 24 (the `@tabnas` packages require it; CI already
  runs node 24.x).

### Changed — source file extensions

- `.aon` is now the **preferred** Aontu source extension; `.aontu` also
  works. Both are tried (in that order) for extension-less `@"path"`
  loads.
- **`.jsonic` is retired**: it is no longer in the implicit-extension
  search or the resolver's processor configuration in either
  implementation. (An explicitly named file still parses via the default
  processor, but `.jsonic` is no longer a recognised Aontu extension.)
- All shared-spec and test fixtures renamed from `.jsonic` to `.aon`;
  docs updated accordingly.

### Added — Language Server (LSP)

- New `aontu-lsp` Language Server in both implementations, reporting
  unification diagnostics over stdio (TypeScript `bin` `aontu-lsp` →
  `dist/lsp-server.js`; Go `go/cmd/aontu-lsp`). The two servers are kept
  in parity: same capabilities and identical diagnostic text.
- The LSP logic is exposed as a reusable library, separate from serving:
  - analysis — `computeDiagnostics(src)` (`ts/src/lsp.ts`) and
    `lsp.Diagnostics(src)` (`go/lsp`, built on the new
    `aontu.Check(src) []Problem` in `package aontu`);
  - a transport-agnostic protocol handler — `LspHandler` (TS) /
    `lsp.Handler` (Go);
  - a thin stdio JSON-RPC server on top.
- Diagnostics report genuine errors only (conflicts, unresolved
  references, unknown functions, syntax errors); valid non-concrete
  schemas such as `a:string` produce none. Full documentation in
  `docs/lsp.md`.
- **Hover** (`textDocument/hover`): resolves the value under the cursor
  from the unified tree and shows its canon and kind. Library:
  `computeHover` (TS) / `lsp.Hover` (Go), built on the new
  `(*aontu.Aontu).Spans` core API.
- **Completion** (`textDocument/completion`): the built-in functions,
  scalar-kind keywords and literals. Library: `computeCompletions` (TS) /
  `lsp.Completions` (Go); function names sourced from the engine
  (`aontu.BuiltinFuncNames`).
- (Go) Reference, dot, and unknown-function NilVals now carry source byte
  offsets, so `no_path` and `unknown_function` diagnostics are positioned
  precisely (matching TS).

### Added — editor plugins

- `editors/` now contains thin LSP-client plugins that launch `aontu-lsp`:
  **VS Code** (`editors/vscode`), **Emacs** (`editors/emacs`, Eglot and
  lsp-mode, with a major mode + syntax), and **Vim/Neovim**
  (`editors/vim`, filetype/syntax + Neovim built-in LSP autostart). All
  associate `.aon` and `.aontu`.
- The LSP **library is server-independent** in both languages (Go `lsp`
  package does not import `cmd/aontu-lsp`; TS `lsp.ts` does not import
  `lsp-server.ts`), so third parties can reuse the analysis + handler with
  their own transport. Documented under "Bring your own server" in
  `docs/lsp.md`.

### Breaking (TypeScript)

- **Number model is now CUE-faithful and matches the Go port.** `integer`
  and `number` are distinct kinds, so two concrete literals of different
  kind no longer unify: `1 & 1.0` now errors (`scalar_kind`) instead of
  resolving to `1`. Previously the canonical TS treated `1` and `1.0` as
  equal because JavaScript has a single number type. Kind-constraint
  cases are unchanged (`number & 1` → `1`, `integer & 1` → `1`).
- **Negative zero normalises to `0`** in generated output and the AST,
  matching the Go port (JSON has no `-0`). Previously TS preserved `-0`.

### Breaking — number model (TypeScript and Go)

The kind of a numeric literal, the canonical rendering of a number, and
the result kind of `+`, `upper()`, `lower()` and `super()` are now a
single contract, identical in both implementations and pinned by the
101 rows of the new `test/spec/number-model.tsv`. Everywhere the two
ports previously disagreed about a number, they now agree. Full
rationale in `sketch/number-model.md`; the rules are stated in
`docs/reference-language.md`.

- **A numeric literal has `integer` kind only if it fits int64.** The
  rule is now: the source text contains no `.`, **and** the value is
  integral, **and** the value lies in
  `-9223372036854775808 ≤ n < 9223372036854775808`. The upper bound is
  exclusive because 2^63−1 is not representable as an IEEE-754 double
  — it rounds up to 2^63. So `1e21`, `100000000000000000000`,
  `0x7fffffffffffffff` and `0xffffffffffffffff` are `number` kind and
  **no longer unify with `integer`**; `1e3` and `9007199254740992` are
  still `integer`, and `1.0` is still `number`. TypeScript previously
  called all of those `integer` (it tested only for an integral value),
  while Go called them `number` — so `1e21 & integer` succeeded in one
  port and errored in the other. Go reached its answer via
  `n == float64(int64(n))`, and converting an out-of-range float64 to
  an int64 is *implementation-dependent* per the Go spec, so it was not
  guaranteed either; the bound is now compared against the float64
  limits explicitly, before any conversion. *If you constrain a value
  of that magnitude, write `& number` instead of `& integer`.* The rule
  now lives in one helper per port (`ts/src/val/numkind.ts`,
  `isIntegerKind` in `go/lang.go`) and is applied at **every**
  construction site — parsed literal, `$var` binding, raw value from
  the API — so the same number can no longer acquire different kinds by
  different routes.

- **Canon renders a number-kind value with a fraction or an exponent.**
  Canon must reparse to a value of the same kind, so a number-kind
  value whose shortest rendering carries neither a `.` nor an exponent
  now gains a `.0` suffix: `1.0` canons as `1.0` (was `1`), `0.0` as
  `0.0`, and `1e20` as `100000000000000000000.0`. Already-unambiguous
  renderings are untouched (`1e21` → `1e+21`, `0.000001` →
  `0.000001`), and integer-kind canon is unchanged (`1000`). *Anything
  that compares canon text will see new output* — two rows in
  `test/spec/scalar.tsv` flipped accordingly. **Generation is
  unaffected** (`generate` still yields `1` for `1.0`), and so is
  string coercion inside `+`: `a+1.0` is still `"a1"`, never `"a1.0"`.

- **`+` no longer narrows the kind of its operands.** A numeric sum has
  `integer` kind only when **both** operands are of `integer` kind and
  the sum itself satisfies the literal rule; otherwise the result is
  `number` kind. Both ports previously re-derived the kind from the
  result value alone, so `1.5+1.5` produced an `integer` `3` and
  `(1.5+1.5) & integer` succeeded — **it now errors**. `1+1.0` is
  likewise `number`. `1+2` is still `integer`, and a `*`-preferred
  operand contributes its preferred value's kind. *Replace
  `& integer` with `& number` on any sum that can take a fractional
  operand.*

- **`super(x)` is no longer inert.** It returned the `super()`
  function's own superior — `top` — so it unified with anything. It now
  returns the lattice-superior of its **argument**: `super(1)` →
  `integer`, `super(1.5)` → `number`, `super(a)` → `string`,
  `super(true)` → `boolean`. Where the argument has no meaningful
  superior (a map, a list, a bare kind, `top`) the result is still
  `top`. *A `super()` that was previously a no-op will now constrain* —
  `super(1) & 2.5` is a conflict where it used to succeed. (The
  language reference's `super(1)` → `number` example was wrong under
  the documented lattice — `number ⊐ integer ⊐ 1` — and has been
  corrected to `integer`.)

- **Malformed digit separators are rejected instead of silently
  accepted.** A `_` is legal only as a *single* separator *between*
  digits. A run that breaks the rule is no longer a number at all: it
  falls through to text, so `1__0` is the string `"1__0"` (was `10`)
  and `0x_ff` / `0xff_` are strings (were `255`). A typo now surfaces
  as a string rather than becoming a different number. `1_000_000`,
  `0xf_f`, `1_0.5_1` and `1e1_0` are unaffected.

### Fixed — number model (TypeScript and Go)

- **Unary `-` bound looser than every infix operator (TypeScript and
  Go).** Every aontu operator is re-based far above the `@tabnas/expr`
  defaults, but the unary prefixes were not, so `-1 & integer` parsed
  as `-(1 & integer)` — whose operand is an unresolved conjunction,
  which negation rejects. `-1 & integer`, `-2+3` and `-1|2` therefore
  all collapsed to `nil` in **both** ports; they now yield `-1`, `1`
  and `-1|2`. Unary `-`/`+` now bind tighter than `+`, `&` and `|`, and
  looser than `.`.
- **`upper()` / `lower()` narrowed an integer argument (TypeScript and
  Go).** Both returned a plain number-kind value, so `upper(2) &
  integer` errored. The ceiling/floor now keeps the **argument's**
  kind: `upper(2)` is an `integer` `2`, `upper(1.1)` a `number` `2`.
  This also makes the actual result kind agree with the `superior()`
  these functions already advertised.
- **`1|1.0` collapsed to a single alternative (TypeScript).**
  `ScalarVal.same` compared only the value — a leftover from before
  `integer` and `number` became distinct kinds — so disjunct
  deduplication merged the two branches and `(1|1.0) & 1.0` then
  errored. It now compares kind as well, so `1|1.0` keeps both
  alternatives and `(1|1.0) & 1.0` resolves to the float. (Go's
  `valSame` already compared kind; its canon for `1|1.0` was the
  ambiguous `1|1`, which the canon rule above resolves to `1|1.0`.)
- **Negative zero survived in Go.** `-0.0` generated `-0` and canoned
  as `-0`. Unary minus now yields positive zero for both kinds, the
  generate path normalises `-0` to `0`, and the number formatter
  renders both zeros as `0` — the three things TypeScript already did.
  `-0` generates `0` and canons as `0`; `-0.0` generates `0` and canons
  as `0.0`.
- **Negating the int64 minimum wrapped in Go.** `negate` applied
  two's-complement wrap-around to `math.MinInt64` (reachable only
  through the `NewInteger` API — no literal can express it). It now
  widens to a `number` instead.

### Fixed (Go)

- Unknown function calls now error with `unknown_function` instead of
  silently degrading to parenthesised grouping (`x:foo(1)` previously
  returned `{"x":1}`; it now errors, matching the canonical TS).
- Unifying two `close`d maps now selects a deterministic driver (fewer
  keys, then lexicographic key order), so the result is independent of
  operand order, matching `ts/src/val/MapVal.ts`.
- `jsonString` canon escaping now covers `\b`, `\f` and other control
  characters (`\u00XX`), matching JavaScript's `JSON.stringify`.

### Changed

- (Go CLI) The REPL no longer silently truncates lines over 64 KB,
  reports scanner errors, and no longer ignores stdin read errors.
- (TypeScript) Internal type-discriminator flags corrected for
  consistency (`LowerFuncVal` → `isLowerFunc`, `OpBaseVal` → `isOp`,
  `NullVal`'s `isNull` now has a prototype default). No behaviour change;
  these flags were previously never read.

### Documentation / tests

- Expanded the shared spec (`test/spec/*.tsv`) with order-independence
  and commutativity cases (refs, chained refs, disjunction, spread+pref),
  scalar edges (`1.0`, `-0`), the `1 & 1.0` conflict, and an
  unknown-function error row — each verified to pass identically in both
  implementations.
- `AGENTS.md` documents the in-place mutation caveat (parsed `Val`s are
  single-use), and the remaining known TS/Go divergences: numeric canon
  formatting is guaranteed only for a documented decimal subset
  (`0` and roughly `1e-6 ≤ |x| < 1e20`), error message text, and
  parse-level canon.
- New shared spec file `test/spec/number-model.tsv` (101 rows) pins the
  number model end to end: kind classification and the int64 bound,
  negative zero, kind-aware scalar identity, kind-preserving canon,
  kind contagion through `+` / `upper()` / `lower()`, `super()`, and
  the lexical edges (base prefixes, digit separators, exponents,
  leading zeros, numeric map keys, unary minus).
- New `test/spec/divergent.tsv` — a parity ledger recording behaviours
  where the two ports are known to disagree, so a divergence is tracked
  rather than rediscovered or accidentally baselined as the contract.
  Every entry is commentary (a row here could not pass in both ports by
  definition, so the file contributes none), and it currently records
  two: upper-case base prefixes (`0X1F`), and integer-kind values above
  2^53 that need more than 17 significant digits to write exactly.
- `docs/reference-language.md` states the number model: the three-part
  integer-kind rule and what falls outside int64, the kind-preserving
  results of `+`, `upper()`, `lower()` and `super()`, and the canonical
  rendering of number-kind values. New design note
  `sketch/number-model.md` carries the rationale.
