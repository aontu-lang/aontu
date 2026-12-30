# Functions reference

aontu has 79 built-in functions and no user-defined ones. The name set
is closed: `test/spec/signature.tsv` declares one line per built-in, both
implementations carry a copy of that file inlined at build time, and a
name the engine does not hold is refused while the document is parsed.

This page is normative for the call surface. It states how many
arguments each name takes, which mode each argument slot is read in,
which kinds a slot admits, the result word the declaration gives, and
what a call is refused for. It tabulates that surface, then slices it
by argument mode, by result word, by rest slot, and by optional slot.
It says nothing
about what any function means.

What each function means, with an example, is the language reference's
[Functions](reference-language.md#functions) index: one entry per
built-in, keyed by its whole signature. Nothing here repeats it. Each
refusal code named below, with its class and the version it was
registered at, is the [errors reference](reference-errors.md#the-codes),
which is normative for the registry and for the shape of a report.

## Contents

- [How a call is checked](#how-a-call-is-checked)
- [Argument modes](#argument-modes)
- [The call surface](#the-call-surface)
- [Slices](#slices)
- [Related](#related)

---

## How a call is checked

The arity is decided at parse, the kinds at evaluation, and the two
answer different codes.

The permitted count comes from the declaration: a required slot raises
the minimum, an optional slot raises the maximum only, and a rest slot
leaves the maximum open while counting its group's length toward the
minimum. The value builder compares that interval against the number of
comma-separated terms the author wrote and, on a miss, puts a nil
carrying `func_arity` where the call was. Its class is `parse`. No
argument has been evaluated at that point, so the same broken reference
is invisible while the count is wrong and reported once the count is
right:

<!-- test: run -->
```sh
$ echo 'a: add($.nope)' | aontu
[aontu/func_arity]: Cannot resolve value at path $.a
...
add takes exactly two arguments, but was given 1.
...
$ echo $?
1
$ echo 'a: add(1, $.nope)' | aontu
[aontu/no_path]: Cannot resolve value at path $.a
...
$ echo $?
1
```

The message words the interval: `rep takes exactly three arguments`,
`project takes at most two arguments`, `keyed takes two or three
arguments`, and `match takes three or more arguments`. The bound is the
arity column of [the call surface](#the-call-surface). The count is of
written terms, so a list literal counts as one: `add([1 2])` misses
`add`'s interval of two, while `neq([1 2])` meets `neq`'s minimum of one
([Errors](reference-language.md#errors)).

A spread is no argument. The value builder refuses a call that holds
`&:` among its arguments, with a value or without one, with
`invalid-arg` at the call. It refuses before it counts the terms, so
`upper(a, &: string)` and `len(1, &: number)` answer alike. A name that
is no built-in still answers `unknown_function`. `upper(&: "a")` holds
no spread among its arguments. Its one argument is the map `{&: "a"}`,
which `upper` refuses for its kind
([Spreads](reference-language.md#spreads-)). Pairs that open the
arguments make one map in the same way, and a spread among them is that
map's template.

A wrong count, a name that is no built-in (`unknown_function`) and a
spread among the arguments are each refused wherever the call stands,
since each is decided when the document is read. That includes the
places that would otherwise read a call that can't be made as a value
that admits nothing: a `filter` condition, a `match` pattern or result,
a branch of `nof` or `when`, an arm of a disjunction, and the argument
of `maybe`, which forgives a missing referent and never an unknown
function. A retired name such as `length`, inside a condition, is
refused and not read as one that admits nothing:

<!-- test: run -->
```sh
$ echo 'xs: ["abc", "ab"], old: filter($.xs, length(3))' | aontu
[aontu/unknown_function]: Cannot resolve value at path $.old
...
$ echo $?
1
```

A call written in a declaration's body is checked whether or not the
name is used, and is reported at the map that declares it. Where a
document holds several, the one reported is the least by path. `maybe()`
with no argument is left to evaluation, since it is how canon writes an
absence, and a canon text must read back.

A place that no reading reaches is no exception: `v: {&: add(1)}` is
`func_arity` though the spread meets no member, and so is a miscounted
call in the template of an `each` over an empty list, or in a `match`
result another arm takes. Rows x2238 on of
[`test/spec/def-call.tsv`](../test/spec/def-call.tsv) hold both engines
to it.

Arguments are checked at evaluation, once every argument has settled.
Each slot declares a value, written as a document writes one, and an
argument has to be a value that [unifies](unification.md) with it.
`string` is a non-empty string in a declaration as anywhere else, so a
slot that also takes `""` declares `string & empty()`. The check walks
the declared slots, stops at a rest slot, and reads only a slot whose
mode is `value`. It skips a slot that declares `any`, and an argument
that is absent, nil, or unsettled. When it asks depends on what the slot
declares.

A slot whose declared value only a scalar can meet is asked before the
function resolves, by the signature gate. Such a value is a scalar kind,
a choice of scalar kinds, or one narrowed by a constraint. What the gate
admits is a concrete scalar that unifies with the declared value, so
`number` admits every numeric leaf (a `path` value, and a value of a
scalar type such as `semver` or `uri`, is its own kind and does not
unify with `string`), while a scalar kind written in place of a value is
refused. A miss is `func_arg`, class `conflict`, and the message prints
the whole declaration and names the slot by number and by name:

<!-- test: run -->
```sh
$ echo 'a: upper(true)' | aontu
[aontu/func_arg]: Cannot unify values at path $.a
...
  argument 1 (`s`) was `true`.
...
$ echo $?
1
```

`at` reads its rest slot of keys against the declared value in the same
way, once every key has settled, and answers the same code for a key
that is neither text nor an `integer`:

<!-- test: run -->
```sh
$ echo 'm: {a: 1}  x: at($.m, true)' | aontu
[aontu/func_arg]: Cannot unify values at path $.x
...
  argument 2 (`k`) was `true`.
...
$ echo $?
1
```

`range` declares its count as `(integer|biginteger) & min(0)`, so a
count below zero does not unify with it either:

<!-- test: run -->
```sh
$ echo 'x: range(-1)' | aontu
[aontu/func_arg]: Cannot unify values at path $.x
...
  argument 1 (`n`) was `-1`.
...
$ echo $?
1
```

A numeric leaf of any kind unifies with `number`:

```aontu
n: add(1.5, 2)
```

```json
{
  "n": 3.5
}
```

A path does not unify with `string`, because `path` is its own kind:
`upper(path($.n))` is `func_arg`, as `upper(true)` is.

A keyword written where a call takes a name is the kind too, and where
the keyword spells a name the call would take, the code is `name_kind`,
class `parse`, which asks for the name in quotes. `esc(s, "uri")`
escapes for a URI, and `esc(s, uri)` is refused:

<!-- test: run -->
```sh
$ echo 'a: esc("a b", uri)' | aontu
[aontu/name_kind]: Cannot unify values at path $.a
...
$ echo $?
1
```

The slots that take a name are listed under
[Scalar kinds (types)](reference-language.md#scalar-kinds-types).

Every other `value` slot, one whose declared value a map or a list can
meet, is asked after the function has read its arguments, and only of a
call that answered. The function's own reading comes first and keeps its
own code: `sum("a")` is `aggregate_data` and not `func_arg`. Each
function already refuses what its slots do not declare, so as the
declarations stand this second check refuses nothing. It holds a
function to its declaration: were a slot declared more narrowly than the
function reads it, the declaration would decide.

A constraint function never reaches the gate. It reads its arguments
where it is built, asks the same question of each, and holds a miss
until the constraint meets a value: `mulof` declares
`number & above(0)`, so `mulof(0) & 4` is `invalid-arg`. A count is read
differently, since `len`, `nof` and `contains` take a constraint as well
as a number. The count is the meet of the value the slot declares,
`integer & min(0)`, with what it is given, so `len(min(2))` is a length
of at least two and `len(-1)` admits nothing
([`len` semantics](reference-language.md#len-semantics)).

Thirty-four names have a slot the gate reads. The declarations alone
would give 43: `key` is exempt by name and answers `key_level` for a bad
argument, and `min`, `max`, `above`, `below`, `mulof`, `len`, `nof` and
`contains` are constraint functions. One
further boundary sits inside `parse`, whose one-argument form is the
constraint form and [meets](unification.md) its peer instead of
resolving: so `parse(1)` is `mapval_no_gen` and `parse(1, "x")` is
`func_arg`.

Absence is decided before the signature gate: the first absent argument
drops the whole call, and `maybe` is the only built-in that forgives it
([Optional input: `maybe`](reference-language.md#optional-input-maybe)).

The order a call is refused in, first to last:

1. `func_arity`, from the written count, at parse.
2. Whatever refuses while the value-mode arguments are driven. A broken
   reference is `no_path`.
3. Absence, which drops the call.
4. `func_arg`, from the signature gate.
5. The function's own reading of its slots, which is `invalid-arg` or a
   code of that verb's own.

There is no declaration form for a function anywhere in the grammar:
the `name` rule enumerates the built-in names and the `func` rule admits
no other
([The published grammar](reference-language.md#the-published-grammar)).
A name the engine does not hold answers `unknown_function`, class
`reference`, also at parse, and a call cannot be applied to a further
argument list:

<!-- test: run -->
```sh
$ echo 'a: nonesuch(1)' | aontu
[aontu/unknown_function]: Cannot resolve value at path $.a
...
$ echo $?
1
$ echo 'a: add(1)("x")' | aontu
[aontu/unknown_function]: Cannot resolve value at path $.a
...
$ echo $?
1
```

A name in a value position is an ordinary string, because only `name(`
builds a call
([Lexical structure](reference-language.md#lexical-structure)):

```aontu
a: upper
```

```json
{
  "a": "upper"
}
```

An alias ([Aliases `%`](reference-language.md#aliases-)) may hold a
call, which is how a named constraint and a named `emit` table are
written ([Named constraint
aliases](reference-language.md#named-constraint-aliases)), and it still
cannot be a function name: `%Up = upper` followed by `%Up("x")` is
`unknown_function`.

```aontu
%U = upper("x")
n: %U
```

```json
{
  "n": "X"
}
```

There is no partial application: an under-supplied call is `func_arity`
at parse ([Limitations and
trade-offs](explanation.md#limitations-and-trade-offs)), and it is
refused in an arm of a disjunction that would otherwise lose:

<!-- test: run -->
```sh
$ echo 'a: *1|add(1)' | aontu
[aontu/func_arity]: Cannot resolve value at path $.a
...
$ echo $?
1
```

## Argument modes

A declaration marks each slot with the mode it is read in and leaves
`value` unmarked. The mode decides what the evaluator does with the slot
before the function resolves, and which refusal a bad argument gets: the
signature gate reads value-mode slots only, so in every other mode the
refusal comes from the function's own reading of the settled argument.
What each mode word means is the language reference's
[Functions](reference-language.md#functions) index intro. The grammar of
the declaration line is the header of `test/spec/signature.tsv`.

An unmarked slot is driven: it is unified against
[top](unification.md) before the call resolves, and the call resolves
only once every value slot has settled. At least one value slot appears
in 68 of the 79 names, and 56 of those carry no other mode. Two names
have no slots at all (`acyclic` and `empty`), so 58 of the 79 use no
mode but `value`, and 21 carry at least one slot in another mode.

The five other modes, the slots that carry them, what the evaluator does
with the slot, and where the semantics are specified:

- `template`, six slots: `apply`'s, `each`'s, `emit`'s, and `pack`'s
  second argument, `pack`'s third, and `relate`'s only argument.
  `pack`, `each`, and `emit` instantiate the template per destination
  rather than driving it, and `apply` instantiates it once, for its
  value; `pack` reads its third once for each member, for the key of
  that member's child, and `relate` drives it at the call site.
  [Generating children: `pack` and
  `each`](reference-language.md#generating-children-pack-and-each),
  [Transforming: `emit`](reference-language.md#transforming-emit),
  [The placeholder `_`](reference-language.md#the-placeholder-_),
  [Checked links: `relate(t?)`](reference-language.md#checked-links-relatet),
  and [The argument is a template, not an
  address](reference-language.md#the-argument-is-a-template-not-an-address).
- `projector`, four slots: `pick`'s and `sort`'s second argument, and
  `inverse`'s and `unique`'s only argument. `pick` and `sort` never
  drive the slot (`test/spec/agg.tsv:115-122`,
  `test/spec/sort.tsv:70-72`); `inverse` and `unique` do, and then
  require the settled value to be a name
  (`test/spec/relation.tsv:112-113,170-174`,
  `test/spec/constraint-length.tsv:79-90`).
  [Projecting fields: `pick`](reference-language.md#projecting-fields-pick),
  [Ordering: `sort`](reference-language.md#ordering-sort),
  [`unique` semantics](reference-language.md#unique-semantics), and
  [Declared relations](reference-language.md#declared-relations).
- `trial`, eleven slots: `must`'s check, `filter`'s condition, `keyed`'s
  pattern, the odd members of `match`'s rest group, `nof`'s rest group of trial
  schemas, all three of `when`'s, `contains`'s first, and both of
  `rest`'s, its schema and its rest group of covers. The argument
  is unified against a
  candidate in a sandbox with an error sink of its own, and the sandbox
  is discarded afterwards, so a failed trial is a false answer rather
  than an error in the document.
  [Selecting: `filter` and
  `match`](reference-language.md#selecting-filter-and-match),
  [Band B: `must`](reference-language.md#band-b-must),
  [Band B: `nof`](reference-language.md#band-b-nof),
  [Band B: `when`](reference-language.md#band-b-when),
  [Band B: `contains`](reference-language.md#band-b-contains),
  [Band B: `rest`](reference-language.md#band-b-rest), and
  [Sizing atoms fold last](reference-language.md#sizing-atoms-fold-last).
- `text`, five slots in four names: `re`'s pattern, `format`'s grammar,
  `must`'s message, and `rep`'s pattern and substitution. The slot
  settles to a string like any other, and the settled string is then
  read as text in another notation rather than compared as a value.
  [`re` and the pattern
  language](reference-language.md#re-and-the-pattern-language),
  [Formats: `format`](reference-language.md#formats-format), and
  [`rep(s, pattern, sub)`](reference-language.md#reps-pattern-sub).
- `capture`, one slot, `path`'s. The slot is read for its spelling and
  its value is never asked for, which is the one argument position the
  evaluator does not drive.
  [First-class paths: `path(p?)`](reference-language.md#first-class-paths-pathp).

Seven non-value slots answer a code of their own rather than
`invalid-arg`:

| name | slot | mode | code |
|---|---|---|---|
| `format` | `g` | `text` | `format_unknown`, `format_grammar`, `abnf_grammar` |
| `inverse` | `k` | `projector` | `inverse_name` |
| `pack` | `k` | `template` | `pack_key` |
| `path` | `p` | `capture` | `path_address` |
| `re` | `p` | `text` | `constraint_pattern` |
| `rep` | `p` | `text` | `rep_pattern` |
| `rep` | `sub` | `text` | `rep_sub` |

Every other non-value slot answers `invalid-arg`, `path`'s included
where the argument is neither address text nor a reference. One call
carries a code from each side of the gate: `test/spec/str.tsv:132-134`
pins `rep(1, "a", "b")` as `func_arg` from slot 1, which is value mode,
and `rep("a", 1, "b")` and `rep("a", "a", 1)` as `invalid-arg` from
slots 2 and 3, which are text mode.

## The call surface

One row per declared name, in alphabetical order. The signature cell is
the declaration line from `test/spec/signature.tsv`, with the type
alternation's `|` escaped for the cell. The arity is the interval the
engine derives from that line, written as a count, a range, or a floor
with `n` for a rest slot. The modes are those the name's slots use, and
`none` where the name has no slots. The result is the declaration's
result word.

The table is generated from the engine's registry and gated against it:
`ts/test/docs.test.ts` re-renders every signature printed on a
documentation page and fails on a difference of one space.

| signature | arity | modes | result |
|---|---|---|---|
| `abnf(g: string & empty()) : string` | `1` | `value` | `string` |
| `above(n: number \| string & empty() \| path \| semver \| date \| time \| datetime \| duration \| uuid \| uri \| ipv4 \| ipv6 \| email \| bytes) : constraint` | `1` | `value` | `constraint` |
| `acyclic() : constraint` | `0` | none | `constraint` |
| `add(a: number, b: number) : number` | `2` | `value` | `number` |
| `apply(v: any, template f: any) : any` | `2` | `value`, `template` | `any` |
| `at(d: map\|list, ...k: string & empty() \| integer) : any` | `2..n` | `value` | `any` |
| `below(n: number \| string & empty() \| path \| semver \| date \| time \| datetime \| duration \| uuid \| uri \| ipv4 \| ipv6 \| email \| bytes) : constraint` | `1` | `value` | `constraint` |
| `bytes(s?: string & empty() \| bytes, name?: string & empty()) : bytes` | `0..2` | `value` | `bytes` |
| `close(m?: any) : any` | `0..1` | `value` | `any` |
| `contains(trial c: any, n?: integer & min(0)) : constraint` | `1..2` | `trial`, `value` | `constraint` |
| `content(spec: string & empty() \| map) : map` | `1` | `value` | `map` |
| `copy(v: any) : any` | `1` | `value` | `any` |
| `copyfiles(spec: string & empty() \| map) : map` | `1` | `value` | `map` |
| `date(s?: string & empty() \| date) : date` | `0..1` | `value` | `date` |
| `datetime(s?: string & empty() \| datetime) : datetime` | `0..1` | `value` | `datetime` |
| `decode(t: string & empty(), name: string & empty()) : string` | `2` | `value` | `string` |
| `deprecate(v: any, r?: any) : any` | `1..2` | `value` | `any` |
| `div(a: number, b: number) : number` | `2` | `value` | `number` |
| `duration(s?: string & empty() \| duration) : duration` | `0..1` | `value` | `duration` |
| `each(d: map\|list, template t: any) : list` | `2` | `value`, `template` | `list` |
| `email(s?: string & empty() \| email) : email` | `0..1` | `value` | `email` |
| `emit(s: map\|list, template t: map\|list) : list` | `2` | `value`, `template` | `list` |
| `empty() : constraint` | `0` | none | `constraint` |
| `encode(s: string & empty() \| bytes, name: string & empty()) : string` | `2` | `value` | `string` |
| `esc(s: string & empty(), variant?: string & empty()) : string` | `1..2` | `value` | `string` |
| `file(spec: string & empty() \| map, children?: list) : map` | `1..2` | `value` | `map` |
| `filter(d: map\|list, trial c: any) : map\|list` | `2` | `value`, `trial` | `map\|list` |
| `folder(spec: string & empty() \| map, children?: list) : map` | `1..2` | `value` | `map` |
| `format(text g: string & empty()) : constraint` | `1` | `text` | `constraint` |
| `fragment(spec: string & empty() \| map, children?: list) : map` | `1..2` | `value` | `map` |
| `gen(spec: string & empty() \| map) : annotation` | `1` | `value` | `annotation` |
| `greatest(d: map\|list) : number\|semver\|date\|time\|datetime\|duration\|uuid\|uri\|ipv4\|ipv6\|email\|bytes` | `1` | `value` | `number\|semver\|date\|time\|datetime\|duration\|uuid\|uri\|ipv4\|ipv6\|email\|bytes` |
| `hide(v: any) : any` | `1` | `value` | `any` |
| `ident(v: any, r: map) : any` | `2` | `value` | `any` |
| `index(up?: integer\|biginteger) : integer` | `0..1` | `value` | `integer` |
| `inject(spec: string & empty() \| map, children?: list) : map` | `1..2` | `value` | `map` |
| `inverse(projector k: string & empty()) : constraint` | `1` | `projector` | `constraint` |
| `ipv4(s?: string & empty() \| ipv4) : ipv4` | `0..1` | `value` | `ipv4` |
| `ipv6(s?: string & empty() \| ipv6) : ipv6` | `0..1` | `value` | `ipv6` |
| `join(d: map\|list, sep?: string & empty()) : string` | `1..2` | `value` | `string` |
| `key(up?: integer\|biginteger) : string` | `0..1` | `value` | `string` |
| `keyed(trial p: any, t: any, e?: any) : any` | `2..3` | `value`, `trial` | `any` |
| `least(d: map\|list) : number\|semver\|date\|time\|datetime\|duration\|uuid\|uri\|ipv4\|ipv6\|email\|bytes` | `1` | `value` | `number\|semver\|date\|time\|datetime\|duration\|uuid\|uri\|ipv4\|ipv6\|email\|bytes` |
| `len(n: integer & min(0)) : constraint` | `1` | `value` | `constraint` |
| `line(spec: string & empty() \| map) : map` | `1` | `value` | `map` |
| `listitems(spec: map, children?: list) : map` | `1..2` | `value` | `map` |
| `lower(s: string & empty() \| number, start?: integer\|biginteger, len?: integer\|biginteger) : string` | `1..3` | `value` | `string` |
| `match(s: any, ...pr: (trial any, any), dflt?: any) : any` | `3..n` | `value`, `trial` | `any` |
| `max(n: number \| string & empty() \| path \| semver \| date \| time \| datetime \| duration \| uuid \| uri \| ipv4 \| ipv6 \| email \| bytes) : constraint` | `1` | `value` | `constraint` |
| `maybe(v: any) : any` | `1` | `value` | `any` |
| `meta(v: any, ...r: map) : any` | `2..n` | `value` | `any` |
| `min(n: number \| string & empty() \| path \| semver \| date \| time \| datetime \| duration \| uuid \| uri \| ipv4 \| ipv6 \| email \| bytes) : constraint` | `1` | `value` | `constraint` |
| `mod(a: number, b: number) : number` | `2` | `value` | `number` |
| `move(v: any) : any` | `1` | `value` | `any` |
| `mul(a: number, b: number) : number` | `2` | `value` | `number` |
| `mulof(n: number & above(0)) : constraint` | `1` | `value` | `constraint` |
| `must(trial c: any, text msg: string & empty()) : constraint` | `2` | `trial`, `text` | `constraint` |
| `neq(...vals: number \| string & empty() \| path \| semver \| date \| time \| datetime \| duration \| uuid \| uri \| ipv4 \| ipv6 \| email \| bytes) : constraint` | `1..n` | `value` | `constraint` |
| `nof(n: integer & min(0), ...c: (trial any)) : constraint` | `2..n` | `value`, `trial` | `constraint` |
| `nom(name: string & empty(), style?: string & empty() \| list, acronyms?: list) : string\|map` | `1..3` | `value` | `string\|map` |
| `open(m?: any) : any` | `0..1` | `value` | `any` |
| `outer(up?: integer\|biginteger) : any` | `0..1` | `value` | `any` |
| `pack(d: map\|list, template t: any, template k?: string & empty()) : map` | `2..3` | `value`, `template` | `map` |
| `parse(g: string & empty(), v?: string & empty()) : map\|list\|constraint` | `1..2` | `value` | `map\|list\|constraint` |
| `path(capture p?: path | string & empty()) : path` | `0..1` | `capture` | `path` |
| `pick(d: map\|list, projector k: string & empty() \| integer) : any` | `2` | `value`, `projector` | `any` |
| `pref(v: any) : any` | `1` | `value` | `any` |
| `project(spec?: string & empty() \| map, children?: list) : map` | `0..2` | `value` | `map` |
| `range(n: (integer\|biginteger) & min(0)) : list` | `1` | `value` | `list` |
| `re(text p: string & empty()) : constraint` | `1` | `text` | `constraint` |
| `relate(template t?: any) : constraint` | `0..1` | `template` | `constraint` |
| `rem(a: number, b: number) : number` | `2` | `value` | `number` |
| `rep(s: string & empty(), text p: string & empty(), text sub: string & empty()) : string` | `3` | `value`, `text` | `string` |
| `rest(trial t: any, ...c?: (trial map)) : constraint` | `1..n` | `trial` | `constraint` |
| `semver(s?: string & empty() \| semver) : semver` | `0..1` | `value` | `semver` |
| `slot(spec: string & empty() \| map, children?: list) : map` | `1..2` | `value` | `map` |
| `sort(d: map\|list, projector k?: string & empty() \| integer, dir?: string & empty()) : list` | `1..3` | `value`, `projector` | `list` |
| `split(s: string & empty(), sep: string & empty() \| constraint) : list` | `2` | `value` | `list` |
| `sub(a: number, b: number) : number` | `2` | `value` | `number` |
| `sum(d: map\|list) : number` | `1` | `value` | `number` |
| `super(t: any) : any` | `1` | `value` | `any` |
| `time(s?: string & empty() \| time) : time` | `0..1` | `value` | `time` |
| `translate(s: string & empty(), from: string & empty(), to?: string & empty()) : string` | `2..3` | `value` | `string` |
| `type(t: any) : any` | `1` | `value` | `any` |
| `unique(projector k?: string & empty()) : constraint` | `0..1` | `projector` | `constraint` |
| `upper(s: string & empty() \| number, start?: integer\|biginteger, len?: integer\|biginteger) : string` | `1..3` | `value` | `string` |
| `uri(s?: string & empty() \| uri) : uri` | `0..1` | `value` | `uri` |
| `usc(s: string & empty(), variant?: string & empty()) : string` | `1..2` | `value` | `string` |
| `uuid(s?: string & empty() \| uuid) : uuid` | `0..1` | `value` | `uuid` |
| `when(trial c: any, trial t: any, trial e?: any) : constraint` | `2..3` | `trial` | `constraint` |

A result word of `constraint` marks a residual whose meet depends on the
peer it lands beside. `any` is the result word where the declaration
cannot name the result: twelve wrappers that answer whatever they were
given, plus `pick`, which answers a projection out of every child, `at`,
which answers the member its keys name, `apply`, which answers what its
template makes of a value, `match`, which answers one of its pattern
results, `outer`, which answers the member of an enclosing generator,
and `keyed`, which answers its schema or its default.

## Slices

The same 79 names, cut by result word, by rest slot, and by optional
slot. Every count below is over the whole surface. The mode slice is
[Argument modes](#argument-modes).

The twelve result words, and the names under each:

| result | count | names |
|---|---|---|
| `annotation` | 1 | `gen` |
| `any` | 18 | `apply`, `at`, `close`, `copy`, `deprecate`, `hide`, `ident`, `keyed`, `match`, `maybe`, `meta`, `move`, `open`, `outer`, `pick`, `pref`, `super`, `type` |
| `constraint` | 19 | `above`, `acyclic`, `below`, `contains`, `empty`, `format`, `inverse`, `len`, `max`, `min`, `mulof`, `must`, `neq`, `nof`, `re`, `relate`, `rest`, `unique`, `when` |
| `integer` | 1 | `index` |
| `list` | 5 | `each`, `emit`, `range`, `sort`, `split` |
| `map` | 11 | `content`, `copyfiles`, `file`, `folder`, `fragment`, `inject`, `line`, `listitems`, `pack`, `project`, `slot` |
| `map\|list` | 1 | `filter` |
| `map\|list\|constraint` | 1 | `parse` |
| `number` | 9 | `add`, `div`, `greatest`, `least`, `mod`, `mul`, `rem`, `sub`, `sum` |
| `path` | 1 | `path` |
| `string` | 11 | `abnf`, `decode`, `encode`, `esc`, `join`, `key`, `lower`, `rep`, `translate`, `upper`, `usc` |
| `string\|map` | 1 | `nom` |

The one name that answers `annotation` is `gen`, whose record rides
the value it meets and is read where that value is generated:
[Output options: `gen`](reference-language.md#output-options-gen). Its
slot is declared `string & empty() | map`, which the signature gate
asks only once the function has read it, so `gen` reads the slot itself
and answers `func_arg` for an argument that is neither text nor a map of
concrete data.

The algebra of the nineteen that answer `constraint`, including which
pairs have a meet and what each one is refused for, is
[The constraint algebra](reference-language.md#the-constraint-algebra).
Ten of the eleven that answer `map` are the component functions, written
as a tree that a generator walks: the tree's shape and each component's
props are the [generation reference](reference-generation.md), and what
the tree is turned into is
[Generation](reference-language.md#generation). The other one is
`pack`. Three of the eleven that
answer `string` are the text verbs, `esc`, `usc`, and `rep`, together
with `split`, which answers `list`:
[Text: `esc` `usc` `rep`
`split`](reference-language.md#text-esc-usc-rep-split). Two more are
the encodings, `encode` and `decode`:
[Encodings: `encode` and
`decode`](reference-language.md#encodings-encode-and-decode). `index`
answers a list element's position:
[A position as an integer:
`index`](reference-language.md#a-position-as-an-integer-index). `range`
answers the list of the integers below its count:
[A loop driven by a number:
`range`](reference-language.md#a-loop-driven-by-a-number-range). The one name
that answers `path` is `path` itself:
[First-class paths: `path(p?)`](reference-language.md#first-class-paths-pathp).

Six names take a rest slot, spelled `...` in the declaration. `neq`
takes one or more single values and has a floor of one. `at` takes its
bag and then one or more keys, so its floor is two. `nof` takes its
count and then one or more trial schemas, so its floor is two, and
`meta` takes its value and then one or more records, so its floor is
two as well. `rest` takes its trial schema and then any number of cover
records, the slot marked `?`, so its floor is one. `match` takes a
repeating pair whose first member is the pattern and whose second is the
answer, and the pair's length counts toward the floor, which is why the
floor is three: a scrutinee, a pattern, and an answer. `match` is
specified at [Selecting: `filter` and
`match`](reference-language.md#selecting-filter-and-match), `neq` at
[The constraint algebra](reference-language.md#the-constraint-algebra),
`at` at [The member at a key: `at`](reference-language.md#the-member-at-a-key-at),
`nof` at [Band B: `nof`](reference-language.md#band-b-nof), `rest` at
[Band B: `rest`](reference-language.md#band-b-rest), and `meta` at
[Annotations: `meta`](reference-language.md#annotations-meta).

Forty-two names have at least one optional slot. `must` is the one
name that carries two non-value modes, its check `trial` and its message
`text`. `match` is the one name whose rest group pairs a `trial` member
with a `value` one.

## Related

- [Language reference: Functions](reference-language.md#functions). One
  entry per built-in, keyed by its signature: what the function means,
  and an example.
- [Composing calls](reference-language.md#composing-calls). Where a call
  may be written, and what it may stand in for.
- [Errors reference](reference-errors.md#the-codes). Every registered
  code, its class, the version it was registered at, and the shape of
  the report a refusal is carried in.
- [Generation reference](reference-generation.md). The component tree
  the ten component functions build, and what each verb writes when
  handed one.
- [Unification](unification.md). Meet, top, bottom, and residual, which
  the modes and result words above are stated in terms of.
- [API reference](reference-api.md). Calling the engine, and reading the
  refusals it answers with, from TypeScript or Go.
