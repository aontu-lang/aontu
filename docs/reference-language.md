# Language reference

Complete, exhaustive description of the aontu language: lexical
structure, every value form and operator, evaluation order, the
canonical form, and generation rules. Behaviour stated here is verified
by the shared [`test/spec/*.tsv`](../test/spec/) suite and holds in both
the TypeScript and Go implementations unless a difference is called out.

For the public programming interface see the
[API reference](reference-api.md). For the reasoning behind the model see
the [Explanation](explanation.md).

## Contents

- [Lexical structure](#lexical-structure)
- [The value lattice](#the-value-lattice)
- [Scalars](#scalars)
- [Scalar kinds (types)](#scalar-kinds-types)
- [Maps](#maps)
- [Lists](#lists)
- [Container kinds: `map` and `list`](#container-kinds-map-and-list)
- [Conjunction `&`](#conjunction-)
- [Disjunction `|`](#disjunction-)
- [Preference / default `*`](#preference--default-)
- [Optional keys `?`](#optional-keys-)
- [Spreads `&:`](#spreads-)
- [Key patterns: `keyed`](#key-patterns-keyed)
- [Generating children: `pack` and `each`](#generating-children-pack-and-each)
  - [A key for each child](#a-key-for-each-child)
  - [Making elements: `each`](#each-the-order-preserving-map)
  - [One instance: `apply`](#apply-one-instance)
  - [The `_ & …` idiom](#the-_---idiom-construction-and-bound)
- [Selecting: `filter` and `match`](#selecting-filter-and-match)
- [The placeholder `_`](#the-placeholder-_)
- [Transforming: `emit`](#transforming-emit)
- [References and paths](#references-and-paths)
  - [The root of a file: `$` and `$$`](#the-root-of-a-file--and-)
  - [Recursive references (fixpoints)](#recursive-references-fixpoints)
- [Variables `$name`](#variables-name)
- [Aliases `%`](#aliases-)
- [The language version: `%aontu`](#the-language-version-aontu)
- [The `+` operator and grouping](#the--operator-and-grouping)
- [Functions](#functions)
- [Arithmetic: `add` `sub` `mul` `div` `mod` `rem`](#arithmetic-add-sub-mul-div-mod-rem)
- [Projecting fields: `pick`](#projecting-fields-pick)
- [The member at a key: `at`](#the-member-at-a-key-at)
- [A position as an integer: `index`](#a-position-as-an-integer-index)
- [A loop driven by a number: `range`](#a-loop-driven-by-a-number-range)
- [Optional input: `maybe`](#optional-input-maybe)
- [Ordering: `sort`](#ordering-sort)
- [Aggregating: `sum` `least` `greatest`](#aggregating-sum-least-greatest)
- [Folding to a string: `join`](#folding-to-a-string-join)
- [Text: `esc` `usc` `rep` `split`](#text-esc-usc-rep-split)
- [Encodings: `encode` and `decode`](#encodings-encode-and-decode)
- [Linking: the tree is the namespace](#linking-the-tree-is-the-namespace)
- [First-class paths: `path(p?)`](#first-class-paths-pathp)
- [Checked links: `relate(t?)`](#checked-links-relatet)
  - [Declared relations](#declared-relations)
- [Scalar types: `semver` `date` `time` `datetime` `duration` `uuid` `uri` `ipv4` `ipv6` `email` `bytes`](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes)
  - [Versions: `semver`](#versions-semver)
  - [Calendar dates: `date`](#calendar-dates-date)
  - [Times of day: `time`](#times-of-day-time)
  - [Instants: `datetime`](#instants-datetime)
  - [Lengths of time: `duration`](#lengths-of-time-duration)
  - [UUIDs: `uuid`](#uuids-uuid)
  - [URIs: `uri`](#uris-uri)
  - [IPv4 addresses: `ipv4`](#ipv4-addresses-ipv4)
  - [IPv6 addresses: `ipv6`](#ipv6-addresses-ipv6)
  - [Mailboxes: `email`](#mailboxes-email)
  - [Bytes: `bytes`](#bytes-bytes)
- [Marks: `type` and `hide`](#marks-type-and-hide)
- [Annotations: `meta`](#annotations-meta)
- [Closed values: `close` / `open`](#closed-values-close--open)
- [Source loading `@"…"`](#source-loading-)
  - [Text: `.txt` and `--text-ext`](#text-txt-and---text-ext)
  - [Bytes: `--bytes-ext`](#bytes---bytes-ext)
- [Operator precedence](#operator-precedence)
- [Canonical form](#canonical-form)
- [The formatted form](#the-formatted-form)
- [The published grammar](#the-published-grammar)
- [Generation](#generation)
- [Subsumption](#subsumption)
- [Errors](#errors)
- [Grammars: `abnf()` and `parse()`](#grammars-abnf-and-parse)
  - [A grammar reads better in backticks](#a-grammar-reads-better-in-backticks)
  - [A grammar can say what it builds](#a-grammar-can-say-what-it-builds)
  - [Shaping an unannotated tree](#shaping-an-unannotated-tree)
- [The constraint algebra](#the-constraint-algebra)
  - [Named constraint aliases](#named-constraint-aliases)

---

## Lexical structure

aontu source is parsed by
[`@tabnas/jsonic`](https://github.com/tabnas/jsonic) with aontu-specific
plugins, so the surface syntax is "relaxed JSON".

- **Whitespace** separates tokens; newlines and commas are
  interchangeable separators. `a:1 b:2`, `a:1, b:2`, and `a:1\nb:2` are
  equivalent.
- **Comments** begin with `#` and run to end of line. A file of only
  comments unifies to `{}`.
- **Bare strings** need no quotes (`name: Mercury`), and may hold
  letters, digits, `-` and `_`, and nothing else. So `owner:
  team-payments`, `on: 2026-09-05` and `id: user_42` are bare strings.
  Every other punctuation character is either syntax, where the
  grammar gives it a meaning, or an error where it does not: `x=y`,
  `6/2`, `50%` and `>10` are refused with `[aontu/bare_punct]`, which
  names the character, rather than read as strings. Quote with `"…"`,
  `'…'` or `` `…` `` to include spaces or any other character
  (`name: "hi there"`, `ratio: "6/2"`). All three are the same kind of
  value; only what they may contain differs.
- **Keys** follow the same rule: bare when they hold only letters,
  digits, `-` and `_` (`host`, `a-b`), quoted otherwise.
- **Backtick strings may span lines.** `"…"` and `'…'` refuse a
  literal newline; `` `…` `` accepts one, so a backtick string carries
  several lines of text as one scalar. This is what lets a document hold a
  block of another language: a shell script, a template, a fragment
  of generated source. Escapes are processed in all three forms, so
  `\t` is a tab and `` \` `` is a literal backtick. A **literal**
  control character in the source is refused
  (`[aontu/unprintable]`), including a literal tab: write `\t`.
- **Numbers** come in two families. A plain JSON number (`1`, `1.5`,
  `1e3`) is stored as an IEEE-754 double and takes `integer` or
  `float` kind; a `0d`-prefixed literal (`0d5`, `0d0.1`) is stored
  *exactly*, with no binary rounding anywhere, and takes `biginteger`
  or `bigdecimal` kind. Which of the four a literal takes is decided
  by its source text, never by its magnitude; the rule is stated in
  full under [Scalar kinds](#scalar-kinds-types).
- **Exact literals** are written `0d` (or `0D`) followed by digits.
  Digits alone give a biginteger (`0d123`); adding a `.` or an
  exponent gives a bigdecimal (`0d0.1`, `0d1e3`). The grammar is
  `0[dD] digits [ "." digits ] [ (e|E) [+-] digits ]`. The sign goes
  *before* the prefix (`-0d5`, never `0d-5`) and a marker with no
  digit after it is not a literal at all: `0d` is the bare string
  `"0d"`, and `0d.5` reads as member access on that string.
- **Other numeric forms.** Hexadecimal (`0x1f`), octal (`0o17`) and
  binary (`0b1010`) literals belong to the plain family, not the exact
  one, and their prefix letter reads in either case: `0X1F` is 31, as
  `0D12` is an exact literal. `_` may separate digits (`1_000_000`,
  `0d1_000`), but only singly and only *between* digits: a run that
  breaks the rule is not a number at all, so `1__0` is the string
  `"1__0"`, not `10`.
- **A number that cannot be stored exactly is refused.** An integer
  literal the double format would silently round is a located error
  naming the `0d` escape, not an approximation: see
  [Exact or refused](#exact-or-refused-lossy-literals).
- **Booleans** are `true` / `false`; **null** is `null`.

A backtick string is how a document holds a block of another
language. Here `greet.aontu` carries a shell script as one value:

<!-- test: scenario backtick-multiline -->
<!-- test: file greet.aontu -->
```aontu
greet: `#!/bin/sh
echo "hi"
`
tab: `x\ty`
```

<!-- test: run -->
```sh
$ aontu -c greet.aontu
{"greet":"#!/bin/sh\necho \"hi\"\n","tab":"x\ty"}
$ echo $?
0
```

The relaxed forms combine in one document:

```aontu
a: 1
b: 2
c: Mercury
d: "hi there"
```

```json
{"a":1,"b":2,"c":"Mercury","d":"hi there"}
```

## The value lattice

Every aontu value is a point in a lattice ordered from most general to
most specific:

![The value lattice: any at the join; string, path, number, boolean, null, map, list and constraint under it; integer, float, biginteger and bigdecimal under number; nil at the meet, below every kind.](figures/value-lattice.svg)

The engine draws this figure itself: it is
[`aontu view lattice`](reference-api.md#aontu-view) over a document
with no values in it. Run the same verb over your own document and
each node carries a count of the values that landed there.

- **`any`** is the unit: unifying anything with `any` yields the other
  value. It is what an unconstrained field is.
- **`nil`** (bottom) is the result of a failed unification. It carries an
  error message and cannot be generated.
- **Unification** of two values is their *greatest lower bound*: the
  most general value at least as specific as both. If none exists, the
  result is `nil`.

This ordering is why unification is order-independent and idempotent:
`a & b` equals `b & a`, and `a & a` equals `a`.

Order independence is a rule of the whole document, and not of `&`
alone. The members of a map, the statements at one path and the
declarations of a document read alike in whatever order they are
written. The definition states it in
[`spec/Aontu/Reorder.lean`](../spec/Aontu/Reorder.lean): `Val.Reordered`
relates two terms that are one value in two orders,
`Val.Reordered.judge` proves that they admit and refuse the same data,
and `OrderIndependent` is the contract every other reading of a document
is held to.

The definition states the order as `⊑` and the meet as its greatest lower bound in [`spec/Aontu/Order.lean`](../spec/Aontu/Order.lean), and `admits_meet` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean) is the guarantee on the computed meet: the term it computes admits a value exactly when both sides do.

## Scalars

| Form        | Example source | Generates |
|-------------|----------------|-----------|
| integer     | `a:1`          | `1`       |
| negative    | `a:-5`         | `-5`      |
| float       | `a:1.5`        | `1.5`     |
| biginteger  | `a:0d5`        | `5`       |
| bigdecimal  | `a:0d0.1`      | `0.1`     |
| bare string | `a:hello`      | `"hello"` |
| quoted str  | `a:"hi there"` | `"hi there"` |
| boolean     | `a:true`       | `true`    |
| null        | `a:null`       | `null`    |

Two scalars unify only if they are of the same kind *and* equal
(`1 & 1` → `1`, `foo & foo` → `"foo"`); otherwise the result is a
conflict (`1 & 2` → error, and so is `1 & 1.0`).

In the definition a scalar literal admits exactly its own value, `admits_lit_iff` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean), and two literals of different values meet in `nil`.

## Scalar kinds (types)

A bare kind name is a *type*: the set of all scalars of that kind.

| Kind         | Matches                                        |
|--------------|------------------------------------------------|
| `string`     | any **non-empty** string: see [The empty string](#the-empty-string-empty) |
| `number`     | any numeric value: the supertype over the four leaves below |
| `integer`    | any value of *integer kind* (below)            |
| `float`      | any value of *float kind* (below)              |
| `biginteger` | any value of *biginteger kind* (below)         |
| `bigdecimal` | any value of *bigdecimal kind* (below)         |
| `boolean`    | `true` or `false`                              |
| `path`       | a path value, which is its own kind and not a string: see [First-class paths](#first-class-paths-pathp) |
| `semver`     | a version by Semantic Versioning, which is its own kind and not a string: see [Versions](#versions-semver) |
| `date`       | a calendar date, which is its own kind and not a string: see [Calendar dates](#calendar-dates-date) |
| `time`       | a time of day in UTC, which is its own kind and not a string: see [Times of day](#times-of-day-time) |
| `datetime`   | an instant, which is its own kind and not a string: see [Instants](#instants-datetime) |
| `duration`   | a length of time, which is its own kind and not a string: see [Lengths of time](#lengths-of-time-duration) |
| `uuid`       | a UUID, which is its own kind and not a string: see [UUIDs](#uuids-uuid) |
| `uri`        | an absolute URI, which is its own kind and not a string: see [URIs](#uris-uri) |
| `ipv4`       | an IPv4 address, which is its own kind and not a string: see [IPv4 addresses](#ipv4-addresses-ipv4) |
| `ipv6`       | an IPv6 address, which is its own kind and not a string: see [IPv6 addresses](#ipv6-addresses-ipv6) |
| `email`      | a mailbox, which is its own kind and not a string: see [Mailboxes](#mailboxes-email) |
| `bytes`      | a sequence of bytes, which is its own kind and not a string: see [Bytes](#bytes-bytes) |
| `map`        | any map: see [Container kinds](#container-kinds-map-and-list) |
| `list`       | any list: see [Container kinds](#container-kinds-map-and-list) |
| `constraint` | a constraint rather than a value: see [The type of constraints](#the-type-of-constraints-constraint) |
| `any`        | any value at all                               |

The null kind has no keyword: the literal `null` is both the value and
its type. Every keyword is a type only where a value is written. As a
key (`map: 1`) it is a key, and a reference can name that key
(`$.a.map`, `.path`). Quote a keyword to write it as a string
(`kind: "map"`).

A name that a call takes is written where a value is written, so a
keyword there is the kind, not the name. Where the keyword spells a
name the call would take, the call refuses it as `name_kind`, and the
name is written in quotes: `esc(s, "uri")` escapes for a URI,
`pick(rows, "date")` reads each row's key `date`, and
`format("email")` checks a string by the `email` grammar. The names are
the variant of `esc` and `usc` and the `esc` of an `emit` template, the
format of `format`, the key of `pick`, `sort` and `unique`, the relation
`inverse` mirrors, and each key after the first argument of `at`. A
word that is no keyword is still a name where it is written bare, so
`esc(s, xml)` and `format(base64)` keep their meaning. Both language
servers offer the quotes as a quick fix: see
[The language server](lsp.md#what-it-does).

### The empty string: `empty()`

`string` means a non-empty string. `string & empty()` admits `""` as
well, and `empty()` only unifies with strings:

```aontu
a: string & x
c: string & empty() & ""
```

```json
{"a":"x","c":""}
```

`b: string & ""` is refused with `string_empty`, and `empty() & 1` with
`empty_domain`. `empty()` also meets a string constraint
(`string & re("^a*$") & empty()` admits `""`).

`string & empty()` is a kind of its own and no meet, since a meet admits
nothing one of its terms refuses. A conjunction that writes `string` and
`empty()` among its terms, in any order, with no parenthesis between
them, reads the two as that kind. A `string` that meets anything else
keeps its non-emptiness: `string` met with `string & empty()` is
`string`, and an `empty()` in another statement, outside a parenthesised
group, or behind a name or a path lifts nothing:

```aontu
a: string & empty()
a: string & ""
```

`a` is refused with `string_empty`. The engine carries the
non-emptiness as a flag on the string that every unification keeps, and
decides at generation, so the answer is the same whichever order the
terms meet in. One consequence is that a refused `""` is not pruned from
a disjunction: `string & "" | "z"` does not generate, where `"z"` alone
would.

The definition reads `string & empty()` as a term of its own, `anyString` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean), which admits every string where `string` refuses `""`: `no_meet_with_string_admits_empty` in [`spec/Aontu/Order.lean`](../spec/Aontu/Order.lean), and `re_not_le_string` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean), where the subsumption table overstates `string`.

### The type of constraints: `constraint`

`constraint` is the type of constraints (`min`, `max`, `above`,
`below`, `neq`, `re`, `len`, `unique`, `must`, `empty`, `relate`).
It holds the constraints it meets and refuses a concrete value,
whichever order the terms meet in:

```
constraint & min(3)        → constraint&min(3)   (does not generate)
constraint & min(3) & 5    → error: constraint_kind
```

A field typed `constraint` is a claim about that field only. A
reference copies the constraint it holds without the type, so a named
constraint still applies where it is used:

```aontu
types: type({ uint8:constraint & integer & min(0) & max(255) })
port: $.types.uint8 & 80
```

```json
{"port":80}
```

### The four numeric leaves

Every numeric value carries a **kind**, fixed when the value is built,
and it is the kind (not the magnitude) that decides what the value
unifies with. There are four numeric kinds, and `number` is not one of
them: `number` names the whole family and nothing else, so no value
ever has `number` kind.

```
number                   (a pure supertype — no value has this kind)
├── integer      a double, whole, in the int64 window   1     1e3
├── float        any other double                       1.5   1e21
├── biginteger   exact, whole, unbounded                0d5   0d1_000
└── bigdecimal   exact, with a point or an exponent     0d0.1 0d1e3
```

The two upper leaves hold IEEE-754 doubles (every value a plain JSON
number can hold exactly) and the source rule below decides which of
them a literal joins. The two lower leaves are reached only by writing
`0d`, and hold their digits *exactly*: no binary rounding, and no
precision limit but the [exactness budget](#the-exactness-budget).

The four leaves are **disjoint**. No value belongs to two of them, and
values of different leaves never unify however equal they look: `1 &
1.0`, `5 & 0d5` and `0d5 & 0d5.0` are all conflicts. A cross-leaf result
would have to pick a kind, and either choice would make `&` asymmetric
in kind.

**Leaf by source.** Which leaf a literal lands in is decided by how it
is written, never by how large it is. A literal *without* the `0d`
prefix has **integer** kind if, and only if, all three of these hold:

1. its source text contains no `.`;
2. its value is integral (no fractional part);
3. its value lies within the int64 range, that is
   `-9223372036854775808 ≤ n < 9223372036854775808`.

Anything else has **float** kind. The upper bound is *exclusive*
because these values are doubles and 2^63−1 cannot be represented in
one: it rounds up to 2^63, and so falls outside the range.

A literal *with* the `0d` prefix has **bigdecimal** kind if its source
contains a `.` or an exponent, and **biginteger** kind otherwise.

```
1                      → integer     (no '.', integral, in range)
1e3                    → integer     (1000 — an exponent is not a '.')
9007199254740992       → integer
1.0                    → float       (rule 1: the source has a '.')
1.5                    → float       (rules 1 and 2)
1e21                   → float       (rule 3: beyond int64)
100000000000000000000  → float       (rule 3)
0d5                    → biginteger  (0d, digits only)
0d1_000                → biginteger
0d0.1                  → bigdecimal  (0d with a '.')
0d1e3                  → bigdecimal  (0d with an exponent)
```

The two families nearly mirror each other, with one asymmetry: a `.`
splits the leaf in both, but an exponent splits it only in the `0d`
family: `1e3` is an integer, `0d1e3` a bigdecimal.

**Canon rendering.** Canon renders a number so that reparsing it
yields the same kind again, which takes three markers:

- an integer-kind value renders plainly: `1000`;
- a float-kind value always carries a fraction or an exponent, so
  a `.0` suffix is appended when the shortest rendering has neither:
  `1.0`, `100000000000000000000.0`;
- an exact value carries the `0d` marker, with any sign in front of
  it: `0d5`, `-0d5`, `0d0.1`.

Because `0d` names the *family* and not the leaf, one more marker is
needed to tell the two exact leaves apart, and it is the same `.0`
device: **an integral bigdecimal always renders with one decimal
place.** So `0d1e3` canons as `0d1000.0` while the biginteger `0d1000`
canons as `0d1000`. Without that, `canon(0d1e3)` would reparse as a
biginteger: a different lattice point, since the leaves are disjoint.

Exact values render in plain form at every magnitude, never in
scientific notation, and **one value has exactly one rendering**:
scale is presentation, not identity, so `0d0.10`, `0d0.1` and `0d1e-1`
all parse to the same value and all canon as `0d0.1`.

Edge cases:

- The same rules apply wherever a numeric value is built (a parsed
  literal, a `$var` binding, a raw value handed to the API) so a given
  number never has two different kinds depending on where it came from.
  Where there is no source text, condition 1 is vacuous and conditions
  2 and 3 decide.
- A literal that overflows the double range entirely (`1e999`) is not a
  number at all; it is an error. One that *underflows* to exactly zero
  (`1e-400`) is integer-kind `0`.
- Negative zero never survives, in any leaf: `-0.0` normalises to
  `0.0`, `-0d0` to `0d0`, and `-0d0.0` to `0d0.0`, in canon and in
  generated output alike.
- aontu has no negative literals: `-` is a prefix operator applied to a
  positive literal. The int64 *minimum* therefore cannot be written as
  an integer-kind literal: `-9223372036854775808` negates the
  float-kind literal `9223372036854775808` and stays float kind. Write
  it `-0d9223372036854775808` to hold it exactly, as a biginteger.

The definition holds the four leaves as types in [`spec/Aontu/Data.lean`](../spec/Aontu/Data.lean): `Integer` with the proof that the leaf holds it, `Float` as its binary64 fields with the decimal it shows, `BigInteger` and `BigDecimal`, and `Number` as the four together.

### Exact or refused: lossy literals

An integer literal is stored only if the double format holds it
*exactly*. One that would be silently rounded is a located error
instead, and the message names the fix: write it with `0d`.

The input that triggers this rule is ordinary JSON: for example, a
64-bit record ID in a dump from an API. `id: 9007199254740993` is
2^53+1, the first whole number a double cannot hold. Storing it anyway
would yield 9007199254740992, a different ID, with nothing said about
it. aontu refuses:

<!-- test: scenario lossy-literal -->
<!-- test: run -->
```sh
$ echo 'id: 9007199254740993' | aontu
[aontu/lossy_integer_literal]: Cannot resolve value at path $.id

This integer literal, 9007199254740993, is not exactly representable in
binary64, so storing it would silently round it to a DIFFERENT
number. aontu refuses rather than corrupts: write it as a `0d`
literal to get the exact integer.
...
$ echo $?
1
```

Take the escape and the document works again, exactly: in generated
output and in canonical form:

<!-- test: run -->
```sh
$ echo 'id: 0d9007199254740993' | aontu
{
  "id": 9007199254740993
}
$ echo 'id: 0d9007199254740993' | aontu -c
{"id":0d9007199254740993}
```

One consequence to plan for: the rescued value has **biginteger**
kind, not `integer`, so a schema constraining it must say `biginteger`
(or the family, `number`). `id: integer` would now conflict.

```
id:0d9007199254740993 & biginteger   → {"id":0d9007199254740993}
id:0d9007199254740993 & number       → {"id":0d9007199254740993}
id:0d9007199254740993 & integer      → error
```

**The rule is exactness, not magnitude.** A shorter literal can be
refused while a much longer one is fine, because what matters is
whether the exact value happens to be a double:

```
9007199254740992       → integer  (2^53, exactly representable)
9007199254740993       → error    (2^53+1 is not)
100000000000000000000  → float    (10^20 — far larger, still exact)
0x7fffffffffffffff     → error    (2^63−1 rounds up to 2^63)
0x8000000000000000     → float    (2^63 itself is a power of two)
```

The refusal covers every integer-literal form, decimal and
base-prefixed alike, and it happens at parse time, so a lossy literal
never reaches unification.

### The exactness budget

The exact leaves have no precision limit in the ordinary sense (a
biginteger is as wide as its digits) but a bigdecimal is bounded, so
that a short source cannot demand unbounded work. The bound is one a
document can rely on:

> A bigdecimal may carry **at most 4096 coefficient digits** and an
> **absolute scale of at most 4096**.

The *coefficient* is the significant digits with the point removed;
the *scale* is where the point sits among them, which for a literal is
its fraction digits minus its exponent. So `0d1.5e-4095` has
coefficient 2 and scale 4096, and is the last value of its shape that
fits.

Both halves are checked independently, on literals (against the source
as written, before normalisation) and on every computed result.
Exceeding either is a located error: *"This exact decimal exceeds the
exactness budget"*. aontu has no rounding mode and no precision
context, so a value beyond the budget is refused rather than
approximated.

```
0d1e-4096            → 0d0.000…0001   (scale 4096 — inside)
0d1e-4097            → error          (scale 4097 — outside)
0d1e4097             → error          (the bound is two-sided)
0d1e1000000000       → error          (refused before rendering it)
0d1e-4000 + 0d1e4000 → error          (the exact sum needs 8001 digits)
```

`biginteger` has no scale and no coefficient bound: a whole number of
ten thousand digits is an ordinary value.

In the definition the budget is part of the type: `BigDecimal` in
[`spec/Aontu/Data.lean`](../spec/Aontu/Data.lean) holds only the big
decimals within it, so a big decimal past the budget is no value. A
computed answer past the budget is none (`BigDecimal.normal` in
[`spec/Aontu/Arith.lean`](../spec/Aontu/Arith.lean)), and so is a
number the data writes that `--exact-numbers` reads past it
(`NumText.readExact` in [`spec/Aontu/Read.lean`](../spec/Aontu/Read.lean)).
A literal's check against its source as written, before normalisation,
is its reader's, as the rest of the text is.

### Unification rules

- **kind & matching scalar → the scalar.** `number & 2` → `2`;
  `string & hello` → `"hello"`; `1 & integer` → `1`;
  `0d1.5 & bigdecimal` → `0d1.5`.
- **kind & non-matching scalar → conflict.** `1 & string` → error;
  `1.0 & integer` → error (`1.0` is float kind whatever its value),
  and so are `1e21 & integer`, `0d5 & integer` and `1 & biginteger`.
- **kind & kind:** equal kinds unify to themselves; `number & <leaf>` →
  that leaf (`number & integer` → `integer`, `number & bigdecimal` →
  `bigdecimal`); two distinct leaves conflict, as do unrelated kinds.
- **scalar & scalar:** two concrete numbers are the same only when kind
  *and* value match. So `1 & 1.0` is a conflict, and `1|1.0` is a real
  two-branch disjunction: `(1|1.0) & 1.0` selects the float. Value
  comparison for the exact leaves is over the number, not its
  spelling: `0d1.5 & 0d1.50` is `0d1.5`.

No operator or function narrows a kind: see
[`+`](#the--operator-and-grouping) and
[`upper()`/`lower()`](#functions). The int64 window, the `.0` canon
suffix and the `0d` marker are stated in
[the four numeric leaves](#the-four-numeric-leaves) and
[Canonical form](#canonical-form).

The definition holds the kinds as rules of `Judge` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean), one per kind over the leaves of [`spec/Aontu/Data.lean`](../spec/Aontu/Data.lean), and two kinds meet by `Kind.meet` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean); the order between them is `leaf_le_leaf_iff` and `number_not_le_leaf` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean).

## Maps

A map is an unordered set of key/value pairs. Braces are optional at the
top level.

- **Literal:** `a:{b:1,c:2}` → `{"a":{"b":1,"c":2}}`.
-  **Implicit nesting:** a chain of colons builds nested maps: `a:b:c:1`
  → `{"a":{"b":{"c":1}}}`.
- **Duplicate-key merge:** stating a key twice unifies the two values.
  `a:{b:1}, a:{c:2}` → `{"a":{"b":1,"c":2}}`.

The merge recurses through nesting:

<!-- fmt: keep the statements the merge law reads as one map -->
```aontu
a: b: c: 1
a: b: d: 2
a: e: 3
```

```json
{"a":{"b":{"c":1,"d":2},"e":3}}
```

Maps are **open** by default (extra keys may be unified in) until sealed
with [`close`](#closed-values-close--open).

The definition's rule for a map is `admits_map_iff` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean): each declared key holds its value, a key the data leaves out is optional, every member is held to the spread where there is one, and under a seal every member is a declared key.

## Lists

A list is an ordered sequence.

- **Literal:** `a:[1,2,3]` → `{"a":[1,2,3]}`. Elements may be
  whitespace-separated: `[1 2 3]`.
- **Mixed / nested / of maps:** `[1,two,true]`, `[[1,2],[3,4]]`,
  `[{x:1},{y:2}]` all work.
- **A pair is a single-key map element:** `[a:1, b:2]` is
  `[{a:1}, {b:2}]`: the braces are optional for a one-key map in list
  position, and the two spellings are the same document. An optional
  pair carries its `?` into the element (`[a?:1]` is `[{a?:1}]`), a
  numeric key is a key of the element map and never an index into the
  list (`[0:1]` is `[{"0":1}]`), and a chain nests (`[a:b:1]` is
  `[{a:{b:1}}]`).
- Lists unify element-by-element by position (and support `&:` spreads,
  below). A list holds a position only for an element that stands: one
  that `hide()` or `type()` marks, or one that is absence, holds none,
  so `[1, hide(2), 3]` is `[1, 3]` for the meet as for the output.
- **Without brackets:** at the top of a document, inside parentheses,
  and in a file that an include reads, `1, 2, &: number` is the list
  `[1, 2, &: number]`. Its spread holds every element, and an elided
  element is refused, as in the written list. A spread written with no
  value refuses the list too, whatever its first element:
  `a: (1, &:, 2)` and `1 & number, &:` answer as `[1, &:]` does, with
  `elided_value` at the list's path, framed where the spread's value was
  due. Each element stands at
  its own index, so the relative path in `1, {a: 1, b: .a}` reads the
  element's own `a`.

The pair form reads naturally for ordered records:

```aontu
routes: [get:"/health" post:"/orders"]
```

```json
{ "routes": [ { "get": "/health" }, { "post": "/orders" } ] }
```

The definition's rule for a list is `admits_list_iff` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean): each position holds its item, every member is held to the spread where there is one, and a sealed list with no spread has exactly its positions. `resolveD` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) drops a marked element and one that is absence as it reads the list.

## Container kinds: `map` and `list`

`{}` and `[]` are the container *units*: each admits any value of its
shape, and generates empty when nothing else arrives. `map` and
`list` are the container *kinds*: each admits exactly the same
values and defaults to nothing, as `string` does. The kind is the
spelling of "a map must be supplied here": an unmet unit silently
manufactures its empty value, an unmet kind refuses to generate.

```aontu
required: map & { a:1 }
```

```json
{ "required": {"a": 1} }
```

The contrast, unmet:

<!-- test: scenario container-kinds -->
<!-- test: run -->
```sh
$ echo 'y: {}' | aontu -c
{"y":{}}
$ echo 'y: map' | aontu
[aontu/mapval_no_gen]: Cannot resolve value at path $.y
...
$ echo $?
1
```

A kind mismatch refuses with the unit's own codes (`[aontu/map]`,
`[aontu/list]`): `map & [1]` is the same fact `{} & [1]` reports.
Neither is a function (`map()` is refused): element constraints belong to the
spreads (`{&: V}`, `[&: V]`). The kinds settle inside `type()` bodies,
[meet](unification.md) the unit literals (`map & {}` is `{}`: an
explicitly supplied empty map satisfies the kind), and subsume their
containers (`map` subsumes `{a:1}`). Pinned by
[`test/spec/containerkind.tsv`](../test/spec/containerkind.tsv).

In the definition the words `map` and `list` are kinds, `mapKind` and `listKind` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean), each admitting by kind and never singled out. They admit what the open `{}` and `[]` admit, which are singled out as themselves: `map_le_mapKind` and `mapKind_le_open_map` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean), and the same for lists.

## Conjunction `&`

`a & b` is the explicit unification of `a` and `b`: the same operation
that merges duplicate map keys.

```aontu
a: 1 & integer
b: { x:1 } & { y:2 }
c: { x:p:1 } & { x:q:2 }
```

```json
{"a":1,"b":{"x":1,"y":2},"c":{"x":{"p":1,"q":2}}}
```

Two kinds meet to the narrower kind and stay a kind: `number & integer`
canons as `integer` and does not generate on its own.

Conjunction is commutative, associative, and idempotent. It **distributes
over disjunction**: `x & (a|b)` tries `x` against each alternative.

In the definition `a & b` admits what both admit, the `meet` rule of `Judge` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean), and the computed meet keeps that, `admits_meet` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean); with `admits_or_iff` the distribution follows, since `x & (a|b)` admits a value exactly when `x` does and one arm does.

## Disjunction `|`

`a | b` is a choice of alternatives. It is kept open until something
selects a branch.

```
a:1|2                → canon {"a":1|2}
a:string|number      → canon {"a":string|number}
a:1|2|3              → canon {"a":1|2|3}
```

Unifying a concrete value selects the matching branch (others become nil
and drop out):

```aontu
a: 2
a: 1|2
b: 2
b: string|number
```

```json
{"a":2,"b":2}
```

An alternative that does not stand drops out the same way, as a call
that can't be made or a size that holds a choice does. A disjunction
is an error only where no alternative stands, as both engines answer,
so `a: add("x", 1)` alone is an error and this isn't:

```aontu
a: add("x", 1)|"x"
b: len(1|3)|[1]
```

```json
{"a":"x","b":[1]}
```

`&` binds tighter than `|`, so `c & b | a` parses as `(c & b) | a`.

**An unresolved disjunction has no value**. More than one alternative
still admitted means the truth is not yet settled, so generation refuses
with `disjunct_no_gen`, class `incomplete`: the same class a bare
`string` residue answers:

```
a:1|2                → [aontu/disjunct_no_gen] at $.a
a:{x:1}|{y:2}        → [aontu/disjunct_no_gen] at $.a
```

Two things resolve it: a value that selects an alternative, or a
preference saying which one holds when nothing else does (below).
Alternatives that are the *same value* collapse first, so `1|1` and
`{a:1}|{a:1}` each generate that one value: sameness is structural
for maps and lists (container kind, closedness, marks, optional keys,
then the children).

An optional key whose value is an unresolved disjunction is dropped
rather than reported, as every other unresolved optional is.

The definition's rule is `admits_or_iff` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean): a disjunction admits what any arm admits, whatever the arms' ranks. What it generates is the rank rule of `Gen` in [`spec/Aontu/Output.lean`](../spec/Aontu/Output.lean), and a disjunction left unresolved generates nothing, which `output_admits` and `Vet` read alike. `Val.staged` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) drops each arm that does not stand (`Val.illFormed`), read with the arms it stands for flattened in, so that a preference clash between them stays the disjunction's. Rows from da0 on of [`test/spec/def-call.tsv`](../test/spec/def-call.tsv) hold both engines to it.

## Preference / default `*`

`*x` marks `x` as **preferred** (a default). In a disjunction the
preferred branch is chosen unless unification forces another.

```aontu
a: *1|number
b: *5
c: *green|string
d: *1|number
d: 2
```

```json
{"a":1,"b":5,"c":"green","d":2}
```

The preference survives in canonical form (`a` above canons as
`{"a":*1|number}`) because a default is constraint information, not a
resolved value.

Defaults propagate through nesting and spreads. `pref(x)` is the
function form of `*x` (canon `*x`) on a scalar, and reads a container
member by member. Preferences can be ranked: `**`
has a higher rank number than `*`, and the lowest rank wins when two
preferred values meet (`*1|**2` is `1`). The higher rank's constraint
still holds, since `&` is a meet: `*1 & **7` is `1`, but `*1 & **"s"`
admits nothing, as nothing is both an integer and a string.
The higher rank's default fills in under the lower rank's where the two
agree, in either order: `*integer & **1` is `1`, and
`*{a: 1} & **{b: 2}` is `{"a": 1, "b": 2}`. It comes back where a
meet overrides the lower rank's default: `(*1 & **7) & neq(1)` is `7`. The
ranks are layers, and the meet keeps every one (`meetNodes` in
[`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean)), so `*1 & **7` canons
as `*1|**7|integer`.
A ranked preference meets its peers exactly as rank 1
does: the **rank-uniform meet**: `a:**1.5 & float` is `1.5` just as
`a:*1.5 & float` is, and `**2|integer` met by a bare `integer` keeps its
default.

Overriding a default is judged in two steps, and they are the two arms
of the disjunction `*x` stands for: `*x & peer` is `(x & peer) |
(super(x) & peer)`.

**The preferred value answers first.** A peer it still admits leaves
the preference standing, narrowed to what survived: `a:*1.5 & float`
and `a:*1.5 & number` are both `1.5`, `a:*8080 & min(1024)` is still
`*8080`, and `a:*integer & 7` is `*7`.

**Otherwise its type answers, and that is the override.** `a:*8080 &
9090` is `9090`: `8080` cannot admit it, `integer` can. When neither
arm admits the peer, nothing is left of the disjunction and the
refusal is `empty`: `a:*2 & 3.0`, `a:*2.2 & 3` and `a:*1.5 & integer`
are all errors, because the numeric leaves are disjoint.

The type is `super(x)`, so the rule reaches every kind of
default: `super(integer)` is `number`, so `a:*integer & 7` narrows and
`a:*integer & "s"` refuses.

**A default that holds a recursive name takes each level's own parent
type.** The name unfolds one level where it meets a value, and that level
is lifted, its paths read on their own as the default's are. The recursion
inside it is lifted in turn where the data reach it, so data of the parent
type are taken to any depth:

```aontu
%t = { k:1 b?:%t }
x: *{ a:%t }
x: a: { k:2 b:k:3 }
```

```json
{"x":{"a":{"b":{"k":3},"k":2}}}
```

The parent type of `%t` here is what `%s = {k: integer, b?: %s}` names. So
`{a: {b: {k: 2}}}` is `incomplete` under `aontu vet`, since no level gives
its own `k`, and `{a: {b: 1}}` is `invalid`. This holds wherever a default
holds the recursion: as its whole value, in a list or a template, in an arm
of a choice, through a second name, and through a path to a recursive
`type()`. A list's template is read at an element and lifted, as a map's is
at a member, whether it names a recursion or not: with `%u = {k: 1}` and
`x: *{a: [&: %u]}`, an element `{k: 3}` is `valid` and `{k: "s"}` is
`invalid`. The one exception is a path into the place it stands in, as in
`x: *{k: 1, b?: $.x}` or `x: *{k: 1, b?: ..x}`. That place holds the data
as well as the default, so its lift stays unmade and data at `x.b` are
`incomplete`. Ruling 169 set
this, and the `pref-lone-recursive-*` rows in
[`test/spec/pref.tsv`](../test/spec/pref.tsv) hold both engines to it. The
definition gives the parent type of a recursive name a name of its own,
whose body refers to that name in turn (`Decls.lift` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean)), and rows `dl0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) are what it answers.

**Two defaults of the same rank must agree.** `a:*1` beside `a:*7` is
`pref_rank_clash`, in that spelling and in `a:*1|*7`: the disagreement
is between the DEFAULTS, and the fix is to rank one of them (`**`).
Compatible defaults fold into their meet: `a:*1` beside `a:*integer` is
`*1`, and so is `a: *1 | *integer`, while `*{a: 1} | *{b: 2}` is
`{"a": 1, "b": 2}`. The definition folds them where the meet makes a
disjunction (`foldArms` in
[`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean)).

The clash is the schema's error however the disjunction came about.
`a: (*1 | 7) & (*7 | 1)` leaves `*1 | *7`, `a: pref(1 | 2)` makes
`*1 | *2`, and `a: number | *1 | *2` holds two defaults with another arm
between them: each is `pref_rank_clash`, and `aontu vet` answers `error`
for each whatever the data. A clash only the data makes is the data's.
In `a: number` beside `x: pref($.a) | *2`, data that gives `a` as `1`
leaves `x` nothing to admit, so `vet` answers `invalid`.

A spread's template follows the same rule where the document writes it.
`x: {&: *1 | *2}` can give no member a default, so `vet` answers `error`
with `pref_rank_clash`: with no member, with one the data gives as `1`,
and with one it gives as `3`. `x: [&: *1 | *2]`, `x: {&: {a: *1 | *2}}`
and `x: {&: pref(1 | 2)}` answer the same. A default that reads its
member makes no clash in the template alone, so
`x: {&: *key(0) | *"a"}` stands. Ruling 90 set this, and the definition
reads it by `Val.tmplClash` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) and
`Decls.unread` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean).

**An arm that wasn't a default stays one**, whichever side of the meet
holds it. In `(*1 | 2) & *integer` the defaults `1` and `integer` fold
into `1`, and `2` stays an alternative, so the default is `1`. In
`(1 | 2) & *integer` neither arm was a default, so `integer` meets both
and the value has no single default. And `(*{a: 1} | {c: 3}) & *{b: 2}`
is `{"a": 1, "b": 2}`.

**Two defaults of different ranks meet as their disjunctions.** Each
stands only where the other's type admits it, and whichever stands
keeps both types, narrowed by whatever either has already met. So a
value the weaker default has met outlives the stronger one:
`a:**true`, `a:true` and `a:*false` give `true` in every order, and
`a:**1`, `a:min(1)` and `a:*0` give `1`, never the `0` the bound rules
out. Defaults whose types share nothing refuse as `empty` at any rank:
`a:**1` beside `a:*"a"`. Map and list defaults layer the same way:
`*{a: 1} & **{a: 2}` is `{"a": 1}`.

**A default over a call is what the call makes**:
`a: *sum([1, 2]) | number` is `3`. One that is absent supplies no
value: `*maybe($.gone) | 2` is `no_gen`, and `*maybe($.gone) | *1` is
`1`.

**A preference conjoined with a disjunction names an alternative**:
`(A|B) & *A` is `*A|B`, the same value the direct spelling denotes, so
the two ways of writing an enum-with-default agree.

```aontu
a: ("1.0"|"1.1") & *"1.0"
```

```json
{"a":"1.0"}
```

The canon is `{"a":*"1.0"|"1.1"}`. A preference that names no
alternative is dropped (it has nothing to prefer) so
`("1.0"|"1.1") & *"2.0"` canons as `"1.0"|"1.1"`. The default-validity
lint below is what reports that shape.

**A preference inside a disjunction is gated by admission**: an override
must be admitted by the disjunction itself: by at least one
alternative, or by the preferred value. A preferred branch contributes
exactly its own value to the admitted set, so `*'auto' | 'literal' |
'data'` is a true **enum with a default**: unset generates `"auto"`,
`'literal'` and `'data'` override, and anything else is the empty
disjunction (`[aontu/empty]`). A wider alternative admits a wider
override (`*8080 | integer` accepts any integer), and a constraint
alternative is consulted rather than bypassed (`*8080 | (integer &
min(1024) & max(65535))` refuses `80` and accepts `2048`; `*8080 |
(integer & neq(80))` refuses `80`). A deliberately open default states
its openness: `*x | any` admits every override. The gate covers scalar
preferred values: the same boundary as the kind gate above.

```aontu
a: *8080|integer
a: 9090
b: *8080|number
b: 1.5
c: *8080|string
c: 8080
```

```json
{"a":9090,"b":1.5,"c":8080}
```

An alternative admits `a`'s override (same leaf); the `number` branch
admits `b`'s float; the preferred value admits itself at `c`. An
override nothing admits is the empty disjunction:

<!-- test: scenario enum-gate -->
<!-- test: run -->
```sh
$ echo 'k: *auto | literal | data  k: autoo' | aontu
[aontu/empty]: Cannot unify values at path $.k
...
$ echo $?
1
```

The refusals follow the same rule at every width: `*8080 | integer`
met by `1.5` is `[aontu/empty]` (the other numeric leaf), and
`*8080 | (integer & neq(80))` met by `80` is refused because the
exclusion is consulted, not bypassed.

A document that wants an open override says so by writing the open
branch explicitly, `*x | any`.

**A structural default is gated too**, by the same rule as every
other: the peer must pass `super(x)`, and `super({x:1})` is
`{x:integer}`. A map default therefore MERGES with a map that adds a
key (the preferred value itself admits it) and refuses a value of
another kind outright:

```aontu
a: *{ x:1 }
a: y: 2
b: *{ x:1 }
b: x: 2
```

```json
{"a":{"x":1,"y":2},"b":{"x":2}}
```

`a` keeps its `x` default and gains `y`; `b`'s `x` is overridden,
because `{x:1}` cannot admit `{x:2}` but its type can. A peer of
another kind (`a: "s"`) refuses, as the scalar case always did.

A document that wants a structural default any peer may replace says so
by writing the open branch explicitly, `*{x:1} | any`.

Writing `a:{x:*1}` rather than `a:*{x:1}` is still the clearer
spelling when you mean "a map whose `x` defaults to 1", and it is what
`pref({x:1})` produces. Pinned by the `pref-struct-*` rows in
[`test/spec/pref.tsv`](../test/spec/pref.tsv).

In the definition `*x` alone is `x | super(x)`: `Val.pref` and `Val.super` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean), `admits_pref_iff` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean), and `pref_le_or` and `or_le_pref` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean). An arm `*x` of a disjunction is the arm `x` of rank one, read by position, with no parent type: `*{b: 1}` alone admits `{b: 2}`, and `*{b: 1} | "z"` refuses it, since neither arm does. The arm keeps no parent type where a meet or a dead arm leaves it the disjunction's only one, so `(*1 | string) & integer` refuses `2` as `*1 | string` does, and a meet admits nothing one of its sides refuses. A call still reads such an arm as its value, `((*1 | string) & integer) + 1` being `2`. That holds where the arm's value is a path: both engines refuse `(*$.a | "a") & 3` beside `a: 1` wherever `a` stands, since the disjunction waits for the arm's value before it meets another term. A link in the value `x` sends its template only where `x` stands, so in `*{k: 1, d?: relate({z: 1})} & {k: 2, d: path($.y)}` the preference stands as its parent type and `y` gains nothing, and with `k: 1` on both sides it stands as `x` and `y` gains `z: 1`. A link in an arm of a disjunction sends where the output takes the arm, which [Checked links](#checked-links-relatet) describes. The rank picks what `Gen` generates in [`spec/Aontu/Output.lean`](../spec/Aontu/Output.lean). The third generated fragment, [`test/spec/def-choice.tsv`](../test/spec/def-choice.tsv), holds both engines to it.

A default that reaches a disjunction as an arm another way stands as that arm too, at its rank and with no parent type, as ruling 89 reads it. A `pref()` call, a name whose body is a default, a path to one, `copy`, `move`, a rider around one, a `match`'s result, and a meet that leaves the default standing all read so. `level: $.defaults.level | "debug"` beside `defaults: level: *"info"` admits `"info"` and `"debug"` and refuses any other string. A star written on such an arm adds to the default's rank, so `*(*1)` is `**1`. What a document writes stays: a path to `*1 | number` brings both arms, `*1 & (1 | 2 | 3)` is `*1 | 2 | 3`, and `*1 & min(2)`, whose default the bound refuses, leaves its parent type an arm like any other. Both engines read an arm that hasn't settled before the disjunction meets another term, so the answer never turns on when the arm settles. In the definition the meet marks a lone preference's parent type, `Val.parentOf` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean) and `rideLeft` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean). `Val.loneArms` reads the arms that prefer where every other arm carries the mark, and `Decls.armStands` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) reads each arm of a disjunction so once the document's selections stand. Rows da0 on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv), the `vet-arm-*` rows of [`test/spec/vet.tsv`](../test/spec/vet.tsv) and the `arm-*` rows of [`test/spec/pref.tsv`](../test/spec/pref.tsv) hold both engines to it.

`pref(v)` is `Val.prefer` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), read on the argument before its normal form, so a preference stays one. Each scalar literal becomes a preference of rank one, and each preference a rank weaker, so `pref(*1 | 2)` is `**1 | *2`, which generates `2`. A kind and a bound stay as written. Rows from pf0 on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines to it. Both engines answer `pref(1 | 2)` an `error`, as they answer `*1 | *2`.

## Optional keys `?`

A key suffixed with `?` is optional. If it never receives a concrete
value, it is **dropped from the generated output** instead of erroring.

<!-- fmt: keep a schema and its data as separate statements -->
```aontu
x?: number
y: Y
a: {y?:number, z:2}
a: {}
b: {y?:number, z:2}
b: {y:11}
c: {y?:number, z:*3}
c: {y:11}
```

```json
{"a":{"z":2},"b":{"y":11,"z":2},"c":{"y":11,"z":3},"y":"Y"}
```

The unresolved `x?` is dropped, `b`'s filled `y` is kept, and `c`'s
default still applies beside the filled key.

**An empty container supplies nothing.** An optional key whose value
generates an empty map or list leaves no member either, so
`{a?: {b?: integer}}` and `{a?: *[] | [1]}` each give `{}`: an optional
structure of optional members that nothing supplies writes no empty
container into the output. A required key keeps its empty container,
and `{a: {}}` gives `{"a":{}}`.

Optionality survives references: a referenced map drops its unresolved
optional keys too.

**Required wins.** A key is optional in a meet only where every side
that declares it says so: `{x?: integer} & {x: integer}` is
`{x: integer}`, and a value supplied for an optional key makes the key
required in the result, so `{x?: number} & {x: 11}` is `{x: 11}`. A
side that does not declare the key does not vote, so
`{x?: integer} & {y: integer}` keeps `x` optional. Two statements merge
by the same rule: `a: {x?: integer}` beside `a: {x: integer}` requires
`x`, and so does `x?: integer` beside `x: integer` in one map. A module
brought in with `@"..."` votes with the keys it declares: an included
`x?: integer` beside a written `x: integer` requires `x`, and an
included `y?: integer` that nothing else declares stays optional.

**A written `nil` under an optional key forbids it.** `{k?: nil}`
admits a map without `k` and refuses one that supplies it, in
evaluation and under `vet` alike:

```aontu
a: { k?:nil z:1 }
```

```json
{"a":{"z":1}}
```

A written `nil` holds no value, and meets anything as itself: a value,
a kind, another `nil`, a disjunction, a preference, and a conflict alike.
So `{k?: nil} & {k?: 1}` forbids `k` as `{k?: nil}` does, and so does
`{k?: nil} & {k?: *"x" | "y"}`. No value meets a required key that
holds one: with `a: { k: 1 }` beside it the meet requires `k`,
evaluation refuses the document with `[aontu/literal_nil]`, and `vet`
reads it as `invalid`. A conflict is no written `nil`: `{k?: 1 & 2}`
still makes the document an error. A preference over a written `nil`,
`*nil`, reads as `nil | super(nil)`: neither arm holds a value, so, like
`nil | nil`, it makes the document an error, and an optional key doesn't
spare it. An arm of a disjunction that holds one where the value must
have a member refuses, so `{x: 1} | {x: nil}` admits `{"x": 1}` and
generates it. The definition reads a written `nil` as `Val.void`.

**An optional key never drops a refusal the parser made.** It drops a
value that fails to resolve, and raises a parse refusal from anywhere
beneath it, the same one `vet` reports:

```
x?: *b: 1                → [aontu/pref_implicit_bag] at $.x
x?: {y: 1, z: *b: 1}     → [aontu/pref_implicit_bag] at $.x.z
```

The definition reads an optional key in `admits_map_iff` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean): a key the data leaves out is admitted only where every declaration of it is optional, and two declarations of one key meet as `merge_exact` in [`spec/Aontu/Order.lean`](../spec/Aontu/Order.lean) says, optional only where both are. `genFields` in [`spec/Aontu/Output.lean`](../spec/Aontu/Output.lean) generates an optional key's member only where its value generates something other than an empty map or list.

## Spreads `&:`

A `&:` entry is a **template** unified into every other entry of its map
or list. The template itself is not emitted:

```aontu
c: { &: { x:2 } y:k:3 z:k:4 }
```

```json
{"c":{"y":{"k":3,"x":2},"z":{"k":4,"x":2}}}
```

A template may be a kind (`&: string`), a constraint map
(`&: {x:number}`), a referenced value (`&: $.tmpl`), or carry a
per-child overridable default (`&: x: *1|number`). A template that
names each child uses `key()`:

```aontu
a: b: { &: { name:key() } c: {} d: {} }
```

```json
{"a":{"b":{"c":{"name":"c"},"d":{"name":"d"}}}}
```

Other forms:

- **Implicit / cross-statement:** `a:b:{} a:&:{x:1}` →
  `{"a":{"b":{"x":1}}}`.
- **Top-level:** `a:{} &:{x:1}` → `{"a":{"x":1}}` (applied to every root
  key).
- **Lists:** the spread applies to every element, and canon keeps the
  spread entry (`[&:{"x":1},{"y":1,"x":1},…]`):

```aontu
l: [&: { x:1 } y:1 y:2]
```

```json
{"l":[{"y":1,"x":1},{"y":2,"x":1}]}
```

**A path or a name as a template reads at one place.** A spread
written as `&: $.t`, `&: .t` or `&: %T` reads its target once, beside
the bag's members, so it has to name something wherever it's written,
in a list as in a map, and a `match` result not taken holds it too (see
[Selecting](#selecting-filter-and-match)). A name no declaration makes
is an error wherever it's written, in a template no member takes too,
as in `x: {&: {v: %Nope}}`. A template that reads a member of its own
bag is a cycle, `path_cycle`: `x: {&: .b, b: 1}`.

**A spread stands in a map or a list, and never among a call's
arguments.** The engine refuses a call such as `upper(a, &: string)`
with `invalid-arg` at the call. It refuses before it counts the
arguments, so every built-in answers the same, wherever the call
stands. `upper(&: "a")` is a call on one argument, the map `{&: "a"}`.

**Several templates apply independently, per child.** When one bag
accumulates more than one `&:` template (consecutive spreads, spreads
from different statements, templates arriving by reference through a
conjunction or an id-merge) every child meets the combined constraint
of all of them, and only that: children never meet each other's data
through the templates, whatever mix of literal values, kinds,
references, defaults or `key()` the templates carry. A key one
template requires is required at every child; a default one template
carries defaults (and stays overridable) per child.

<!-- fmt: keep two spreads written as separate statements -->
```aontu
w: &: {p: integer}
w: &: {r: integer}
w: x: {p:1, r:5}
w: y: {p:2, r:6}
```

```json
{"w":{"x":{"p":1,"r":5},"y":{"p":2,"r":6}}}
```

**Two templates at one bag share a value.** Where two templates that
meet at one bag share none, the schema is an error whatever the data
holds: `a: [&: integer] & [&: string]` is an error even for a document
whose `a` has no element. A template whose own terms conflict,
`[&: integer & string]`, meets only an element, so a bag with none
stands. The same holds for one met with a template written alike but
for the order of a map's members and a meet's terms, for one beside a
bare `close()`, and for one a level down, as in
`a: [&: [&: 1 & 2]] & [&: []]`. In the definition, `meetSpread` in
[`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean) marks the conflict
the meet of two templates finds with the rider `failed`, `Val.metClash`
in the same file reads the mark, `Val.illFormed` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) takes it as
the schema's error, and `keepsTmpl` leaves as written the two
templates neither port meets.

A spread is the `spread` of a map or list term in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean), and `admits_map_iff` and `admits_list_iff` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean) hold every member to it, the declared keys and positions included; the computed meet folds it into them by `foldSpread`.

In the definition, `key(0)` in a spread is the term `key`, which the
spread reads as the key of each member it holds, or as an element's
position written as a string, `"0"` first: `Val.atKey` in
[`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean) writes the key in
at the spread's own position, through `&`, the riders and the scrutinee
of a `match`. So `&: match(key(0), p, any, nil)` admits the members
whose keys `p` admits. Anywhere else, `key(n)` is the term `keyUp n`,
which `resolveD` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean)
reads at the position it stands at, by `keyUpAt` in
[`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean): a template at the
position its instance lands at, and a `filter`'s condition where the
member it tries lands. At a spread's own position `key(1)` reads the
container's key. Deeper in a spread's template, `key(n)` reads at each
member the spread holds, as a relative path there does:
`Decls.membersRead` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean)
places the template at each member before `resolveD` reads it.

## Key patterns: `keyed`

`keyed(p, t, e?)`, written as a spread's template, holds each member
whose key `p` admits to `t`, and every other member to `e`. Where `e`
is left out it is `any`, so the other members are left as they are:

```aontu
cfg: { &: keyed(re("^env_"), string) env_name:prod other:1 }
```

```json
{"cfg":{"env_name":"prod","other":1}}
```

`p` is tried against the member's key, which is a string. A literal
names one key, `re(…)` names every key the pattern matches anywhere in
it, and any other constraint on a string, such as `len(max(3))`, is
tried the same way. `t` and `e` are what the member's value is unified
with: a kind, a constraint, a map, a default or a reference.

A member the pattern admits whose value `t` refuses is the document's
error, at that member:

<!-- test: scenario keyed-pattern -->
<!-- test: run -->
```sh
$ echo 'cfg: { &: keyed(re("^env_"), string) env_name:8080 }' | aontu
[aontu/no_scalar_unify]: Cannot unify values at path $.cfg.env_name
...
$ echo $?
1
```

The rules:

- **`nil` as `e` refuses every other key**, as `literal_nil` at the
  key: `{ &: keyed(re("^env_"), string, nil) other:1 }` is refused at
  `other`.
- **Several patterns are conjoined.** `&: keyed(p1, t1) & keyed(p2, t2)`
  holds a key both patterns admit to both schemas, and a key neither
  admits to neither.
- **In a list the key is the position**, written as a string, `"0"`
  first: `[&: keyed("0", string, integer)]` holds the first element to
  `string` and the rest to `integer`.
- **Outside a spread** the key is that of the field the call is the
  value of: `env_a: keyed(re("^env_"), string, integer)` is `string`.
- **A seal is unchanged.** A spread declares no key, so `close()` and
  an instance of a `type()` refuse a key that only the pattern admits,
  as `closed`. A type that takes patterned keys is held open, and
  closed again by `nil`:

```aontu
Env: type(open({ &: keyed(re("^env_"), string, nil) }))
cfg: $.Env & { env_name:prod }
```

```json
{"cfg":{"env_name":"prod"}}
```

`keyed(p, t, e)` means `match(key(0), p, t, e)`: in a spread `key(0)`
is each member's key, and [`match`](#selecting-filter-and-match) takes
`t` where `p` admits the key and `e` otherwise. Both engines carry the
call out that way. The canonical form and the hash write it as `keyed`,
with `e` left out where it is `any`:

<!-- test: run -->
```sh
$ echo 'cfg: { &: keyed(re("^env_"), string, any) }' | aontu -c
{"cfg":{&:keyed(re("^env_"),string)}}
```

So a `keyed` call and the `match` it means are two canonical forms
with two hashes, and `subsume` answers `undecided` for one against the
other, since it compares a spread that reads its key by its text.

The JSON Schema export writes a `re(…)` pattern as `patternProperties`
and `nil` beside it as `additionalProperties: false`, and reports a
spread it cannot write under `keyed`
([`aontu jsonschema`](reference-api.md#aontu-jsonschema)).

The rows are `test/spec/keyed.tsv`. The definition gives the meaning by
`Val.keyedCall` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean),
and rows `yk0` on of `test/spec/def-trial.tsv` are generated from it.

## Generating children: `pack` and `each`

A spread constrains children that already exist. `pack` and `each`
**make** them, from data that is already in the model, so the list of
names and the children built from it cannot drift apart:

```aontu
names: [web auth billing]

deploy: close(pack($.names, {
  image: "acme/" + key() + ":1.4.2"
  replicas: *2|integer
  port: *8080|integer
}))

deploy: billing: replicas: 4  # an override composes as usual
```

```json
{"names": ["web", "auth", "billing"],
 "deploy": {
   "web":     {"image": "acme/web:1.4.2",     "replicas": 2, "port": 8080},
   "auth":    {"image": "acme/auth:1.4.2",    "replicas": 2, "port": 8080},
   "billing": {"image": "acme/billing:1.4.2", "replicas": 4, "port": 8080}}}
```

`pack(data, tmpl)` makes one **keyed child** per child of `data`. The
keys are **data, never position**: for a list, the strings themselves
(a non-string element is an error, `pack_key`); for a map, its keys.
A third argument makes each key instead, as
[A key for each child](#a-key-for-each-child) shows.
Each generated child is `tmpl` cloned at that destination, so `key()`
and relative references inside the template answer for the child
rather than for the call. Duplicate keys are not an error: the
colliding children unify, exactly as duplicate source keys merge.

**Instantiation is per destination, to the leaves**. The clone a
destination receives is a *full instance*: nothing in it (not a call's
arguments, not a preference's inner value, not an operator's operands) is
shared with the template or with any sibling destination, and every path
inside it is the destination's. So `close({name: key()})`, `**key(1) |
string` and `.a + 1` inside a template all answer per child, in
expressions and call arguments as much as in bare positions; the first
child's resolution can never answer for the others. The same rule
instantiates a `filter` condition per trial and a spread constraint
(`&:`) per application.

`each(data, tmpl)` makes one **list element** per child of `data`. It
is documented in full [below](#each-the-order-preserving-map); what
matters here is that the same `_` that binds the source child also
lets it be kept, so `each(d, _ & t)` is every member of `d` met with
`t`, and `each(d, _)` is a map's children as a list. The order is
fixed: source order for a list, sorted-key order for a map.

```aontu
ports: { http:80 https:443 }
open: each($.ports, _ & integer)
names: each({ b:2 a:1 }, _)
```

```json
{"ports":{"http":80,"https":443},"open":[80,443],"names":[1,2]}
```

Once fired, generated children are **ordinary children**: a
destination `&:` spread applies to them, `close()` seals the generated
shape, references reach into them, and a template may itself contain a
generator.

Both **wait for the model to settle** before they fire, and fire exactly
once. A generator's data can still be merged into by a sibling
statement, an include or a spread after it first looks complete, and
children generated from a half-merged bag would be missing. The data
argument's **snapshot waits for the source too**: a reference like
`pack($.ports, …)` copies its target only once the target has finished
resolving in the tree, so a source augmented by a spread (even one
injecting relative references (`ports: &: {port:
.containerPort}`)) reaches the generator with those references already
answered at the source. Until it fires, a generator canons as its own
call (`pack($.n,…)` with the data reference still standing) which reparses
to the same value.

Neither can recurse. Both iterate a finite bag that already exists, so
the number of children either can produce is fixed by the data:
evaluation still terminates by construction.

The definition reads `pack` in `resolveD`, in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean): the template read once for each member `Val.keyedMembers` reads, under the member's key, into an open map, the instances of a list's repeated key met, as colliding children unify. A `key(n)` in the template reads the instance's position, as anywhere else. A third argument puts each instance under the string it reads by value for that member, read at the place the instance would take under the member's own key or index, which `Val.segMembers` gives.

### A key for each child

`pack(data, tmpl, key)` puts each member's child under the key that
`key` answers for that member, in place of the member's own key or
text. `key` is read once for each member: `_` is the member, and
`key(0)` is its own key in a map or its position in a list. A field of
the member is read with [`at`](#the-member-at-a-key-at), so a list of
records can be keyed by a field, or by two joined:

```aontu
xs: [{ ns:a name:web port:80 } { ns:b name:db port:5432 }]
byname: pack($.xs, _, at(_, name))
ports: pack($.xs, at(_, port), at(_, ns) + "/" + at(_, name))
```

```json
{"byname":{"db":{"name":"db","ns":"b","port":5432},"web":{"name":"web","ns":"a","port":80}},"ports":{"a/web":80,"b/db":5432},"xs":[{"name":"web","ns":"a","port":80},{"name":"db","ns":"b","port":5432}]}
```

The members of a list need not be strings here, since `key` makes the
key. `key(0)` gives every key a prefix, and over a list it is the
position. Children whose keys collide unify, as they do without the
third argument:

```aontu
m: { a:1 b:2 }
svc: pack($.m, _, "svc-" + key(0))
xs: [p q]
pos: pack($.xs, _, "n" + key(0))
same: pack([{ n:a v:1 } { n:a w:2 }], _, at(_, n))
```

```json
{"m":{"a":1,"b":2},"pos":{"n0":"p","n1":"q"},"same":{"a":{"n":"a","v":1,"w":2}},"svc":{"svc-a":1,"svc-b":2},"xs":["p","q"]}
```

The template is read at the child's place, as it is without a key, so
its `key(0)` is the key the third argument answered, not the member's
own. A map is inverted once each member carries its own key:

```aontu
m: { a:x b:y }
st: hide(pack($.m, { k:key() v:_ }))
inv: pack($.st, at(_, k), at(_, v))
own: pack($.m, key(0), _)
```

```json
{"inv":{"x":"a","y":"b"},"m":{"a":"x","b":"y"},"own":{"x":"x","y":"y"}}
```

The key must settle to a string, or the call is refused as `pack_key`:
a number, a kind such as `string`, a choice, a map, and the absence
`maybe` makes of a field that isn't there are not keys. A default is its
value, so a key `*"k"` keys as `"k"`, where `*"k" | string` is a
choice. A field that
isn't there is `no_path`, refused at the call:

<!-- test: run -->
```sh
$ echo 'xs: [{n: 1}]  x: pack($.xs, _, at(_, n))' | aontu
[aontu/pack_key]: Cannot resolve value at path $.x
...
$ echo $?
1
$ echo 'xs: [{n: a}]  x: pack($.xs, _, at(_, id))' | aontu
[aontu/no_path]: Cannot resolve value at path $.x
...
$ echo $?
1
```

The key reads the member through `_` and its key through `key(0)`, and
a relative path in it doesn't name a field of the member. It reads from
the place the member's child would take under its own key, as one in
the template does, so `pack($.xs, _, .n)` reads the output being made,
which waits on the call and never settles. An absolute path reads the
document as anywhere. The definition places the key where each child
lands (`plKey` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean)),
and rows kw0 on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv)
hold both engines to it.

### `each`, the order-preserving map

`each(data, tmpl)` makes one **list element** per child of `data`,
being `tmpl` instantiated at that position with `_` bound to the
source child. Written plainly it **replaces** rather than meets: the
element is the template and nothing else, which is what makes it a
construction. Mentioning the hole keeps the child; that is the
[`_ & …` idiom](#the-_---idiom-construction-and-bound) below.

```aontu
names: [web auth billing]
files: each($.names, { path:_ + ".ts" })
consts: each($.names, upper(_))
tag: join(each(split("index-build", "-"), upper(_)), "_")
```

```json
{"names": ["web", "auth", "billing"],
 "files": [{"path": "web.ts"}, {"path": "auth.ts"}, {"path": "billing.ts"}],
 "consts": ["WEB", "AUTH", "BILLING"],
 "tag": "INDEX_BUILD"}
```

The order is the data's (source order for a list, sorted-key order for
a map) through the one rule every bag reader uses, and a hidden
child or an unfilled optional is skipped as generation would skip it.
That order is why the list generator is a built-in at all:
`pick(pack(d, {f: t}), f)` maps too, but through a map, so it re-sorts
to code-point order, and the fields of a struct, the imports of a file
or an index in the model's order would come out alphabetised. With
`split` and `join` it closes the name-derivation chain, as `tag`
shows. Like `pack`, it waits for the model to settle and fires once; a
`_` inside its template is its own to bind, never an enclosing
generator's.

The definition reads `each` in `resolveD`, in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean): the template read once for each member of the data, in the order `Val.members` reads them, each hole in it standing for that member.

### `apply`, one instance

`apply(v, f)` makes the one instance `each([v], f)` would: `f` with
each hole that no generator or `apply` inside it binds standing for
`v`, wherever it stands in `f`. The instance stands where the call
stands, so a relative path or `key()` in `f` reads there, and an `f`
with no such hole is `f`.

```aontu
greeting: apply("hello", upper(_))
point: apply(3, { x:_ y:_ })
next: apply($.point.x, _ + 1)
```

```json
{"greeting": "HELLO", "next": 4, "point": {"x": 3, "y": 3}}
```

The definition reads `apply` in `resolveD` as it reads `each`, with
`f` read once, where the call stands.

### The `_ & …` idiom: construction and bound

`_` inside a generator's template binds the **source child**. Whether
that child survives into the element is decided by one thing: whether
the template mentions the hole.

```aontu
ports: [containerPort:80 containerPort:443]
plain: each($.ports, { protocol:TCP })
bound: each($.ports, _ & { protocol:TCP })
```

```json
{"ports": [{"containerPort": 80}, {"containerPort": 443}],
 "plain": [{"protocol": "TCP"}, {"protocol": "TCP"}],
 "bound": [{"containerPort": 80, "protocol": "TCP"},
           {"containerPort": 443, "protocol": "TCP"}]}
```

`plain` **replaces**: the element is the template, and the port
numbers are gone. `bound` **meets**: `_ & {protocol:TCP}` is the child
unified with the template, so each entry keeps its `containerPort` and
gains a `protocol`. One generator, two jobs, and the `_` says which.

Three shapes cover most uses:

| written | the element is | use it for |
|---|---|---|
| `each(d, t)` | `t`, instantiated | building new records from data |
| `each(d, _ & t)` | the child, met with `t` | constraining or extending members |
| `each(d, _)` | the child itself | a map's values as a list |

**`each(d, _ & t)` is a bound**, so everything a meet does applies: a
kind checks the members, a constraint atom bounds them, and a
preference supplies a default the member may override.

```aontu
ports: [8080 443]
checked: each($.ports, _ & integer)

m: { b:2 a:1 }
vals: each($.m, _)
```

```json
{"ports": [8080, 443], "checked": [8080, 443],
 "m": {"a": 1, "b": 2}, "vals": [1, 2]}
```

**`each(d, _)` is the map-to-list conversion**: the template is the
hole and nothing else, so every member arrives unchanged, in
sorted-key order for a map and source order for a list.

The same `_` binds in a `pack` template, a `filter` condition and an
`emit` body, and it always names the value that construct is working
on. Two rules govern it:

- **The hole belongs to the nearest enclosing generator.** In
  `pack($.m, {inner: each(_, _)})` the first `_` is the *pack's*
  source child, because a generator's data argument is not a binding
  position, and the second is the `each`'s own.
- **A spread has no hole.** `&: {n: _}` is a hole nothing binds, an
  error; inside a spread, name the child's fields with a relative
  reference (`.k`) and its key with `key()`.

A meet cannot select, so `_` does not reach into the child: asking for
one of its fields with `each($.lines, _ & _.amount)` asks for
something that is both the whole record and one of its fields. Use
[`pick`](#projecting-fields-pick) to project a field.

The definition reads the idiom as it reads any template, each hole the
member (`resolveD`), so `_ & t` is the member met with `t`, and rows
from ib0 on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv)
hold both engines to it.

## Selecting: `filter` and `match`

`filter(data, cond)` keeps the children of `data` that **already
satisfy** `cond` (keys preserved for a map, order for a list) and
drops the rest silently:

```aontu
services: { web: { debug:true port:80 } auth:port:81 }
debugged: filter($.services, { debug:true })
sidecars: pack($.debugged, { image:"acme/debug:1.0" })
```

```json
{"services": {"web": {"debug": true, "port": 80}, "auth": {"port": 81}},
 "debugged": {"web": {"debug": true, "port": 80}},
 "sidecars": {"web": {"image": "acme/debug:1.0"}}}
```

"Already satisfies" means the meet **changes nothing**: `cond` adds no
information the child did not have. Mere unifiability would not do: a map
is open, so `{port:81}` unifies with `{debug:true}` by *gaining* the
key, and a filter that kept everything that could be made to match would
keep everything. The condition is an ordinary value, so the constraint
atoms compose with it: `filter($.deploy, {replicas:min(3)})`. A
condition that's a disjunction keeps a child where one of its arms
changes nothing, whatever the arm's rank, so
`filter([{}, {b: 1}], *{b: 1} | {})` keeps both children: the arm `{}`
changes neither. A child that leaves out the condition's optional member
gains nothing from it, so `filter([{}], {c?: 3})` keeps `{}`.

`filter` tries each child as written, so it tries one that generates
no value too, and keeps it as written for the data to meet:
`filter({x: integer}, any)` keeps `x: integer`, and
`filter({x: integer}, 1)` drops it, since the meet narrows `integer`
to `1`. A disjunction with no default stands for any one of its arms,
so it's kept where the meet leaves one: `filter({x: 1 | 2}, 1)` keeps
`x: 1 | 2`. A preference is one value with a default, so
`filter({x: *1 | 2}, 1)` drops `x`, whose arm `2` the meet removes.

`match(v, p1, r1, …, d?)` is a **bounded conditional**. The first
pattern in argument order that `v` **already satisfies** selects its
result, which is the answer; a trailing argument (the one that makes the
argument count even) is the default:

```aontu
tier: large
size: match($.tier, small, { cpu:1 }, large, { cpu:8 }, { cpu:2 })
```

```json
{"tier":"large","size":{"cpu":8}}
```

A pattern is held to the same "already satisfies" rule as `filter`'s
condition above, so kinds and atoms work as patterns (`match(x,
integer, …, string, …)`, `match(n, min(0), …)`) while a pattern naming
a key the value lacks does not match by gaining it. There are no
guards, no comparisons beyond the atoms, and no
fallthrough. **No match and no default is an error** naming the
patterns that were tried, not an empty answer: a default is how a
document says the rest was meant to be allowed. An unselected result
is never evaluated, so a broken arm nobody takes is not an error the
document has to carry.

**A defaulted scrutinee matches as the value it generates**. A settled
scrutinee that carries an effective default (a preference, or a
disjunction holding one) is tested as the innermost preferred value,
not as the still-open preference. So with `side_effect: *readonly |
write | destructive`, the derivation `match(.side_effect, destructive,
true, false)` answers `false` when `side_effect` is unset (the effective
value is `"readonly"`), and `true` only when it is genuinely
`destructive`. Before this rule a pattern could *select* an arm by
overriding the default, deriving a value that contradicted the one
generated beside it.

**A scrutinee that generates no value takes the arm no data could
change**: a kind, a bound or a disjunction with no default among its
arms. Ruling 87 has the `match` read its arms in order. It takes an arm
whose pattern every value of the scrutinee satisfies, passes over an arm
that shares no value with the scrutinee, and waits for the data at any
other arm. So `match(1 | 2, integer, a, b)` is `a`, and a walk over a
schema can name each field's kind:

```aontu
schema: type({ id:integer name:string on:boolean })

names: pack(type($.schema), {
  t: match(_, integer, "number", string, "string", "unknown")
})
```

```json
{"names":{"id":{"t":"number"},"name":{"t":"string"},"on":{"t":"unknown"}}}
```

`match(integer, 1, "one", integer, "number", "unknown")` waits, since
data of `1` would take its first arm, and
`x: {kind: string, v: match(.kind, "a", 1, "b", 2)}` takes its arm from
the data's `kind`. Where nothing settles such a scrutinee the `match`
stays incomplete.

"Every value satisfies" is the order [`aontu subsume`](#subsumption)
asks under its `values` profile: a kind sits under itself and under
`number`, and a bound under a looser one. A map sits under a pattern
member by member, with its seal, as a list does, and a disjunction arm
by arm. So
`integer & min(1) | biginteger & min(1)` takes a `number` arm and waits
at an `integer` one, which only half of it satisfies, and an open map
waits at a sealed pattern, which data with one more key would fail. The
`match` reads its scrutinee as the output reads it, so its arms never
see a `type()` or `hide()` member the scrutinee carries. A mark around
the whole scrutinee hides nothing from them.

**A mark in a pattern hides nothing from it**, since a pattern asks what
the value holds. `match({a: 1}, {a: 1, b: type(integer)}, "hit",
"miss")` is `"miss"`, and `[1, hide(2)]`, whose marked element is no
element, takes `[1]`. The schemas of `must`, `when`, `nof`, `contains`
and `rest` read the same way. In a `filter`, a mark around the condition
hides nothing. A mark on one of its members is one the meet would add to
the child, so `filter({p: {a: 1}}, {a: type(1)})` keeps nothing.

**A list literal in a pattern is its own length.** A pattern names one
shape of value, as an arm of a disjunction does, so `[]` takes the
empty list alone and `[integer]` a list of one:
`match([1, 2], [], "hit", "miss")` is `"miss"`, and
`filter([[1], [1, 2]], [integer])` is `[[1]]`. A spread makes the
pattern any length, as `[&: integer]` is, and a map in a pattern stays
open unless `close()` seals it. In the definition the reader carries
this into the term, as it does for an arm, which is ruling 103:
[`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean) states the
convention, and rows `pl0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to it.

**A list is its own length however it reaches the pattern.** A name, a
path, `open()` and `copy()` bring the list they stand for, and it reads
there as one written there does. So does a list that reaches an arm of
a disjunction or the condition of `filter`:

```aontu
%P = [integer]
y: match([1 2], %P, "hit", "miss")
z: filter([[1] [1 2]], %P)
```

`y` is `"miss"` and `z` is `[[1]]`, and an arm `%P | string` refuses
`[1, 2]`. Outside those places the name is the open list it was, so
`w: %P` takes `[1, 2]`.
This is ruling 114. The definition holds such a term to the lengths its
normal form has, `Decls.ownLengths` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), and rows `ol0`
and `om0` on hold both engines to it.

**A pattern written as a path reads its target where the target
stands**, as the scrutinee does. A relative path and a `key()` in the
target answer there, not at the `match`, so a pattern and a scrutinee
written as one path read one value and `match($.a, $.a, "same", "no")`
is always `"same"`. A path nested in a pattern reads the same way. A
result is still a copy placed where the `match` stands:

```aontu
src: { w:1 a:v:..w }
c: { w:2 d:match({ v:1 }, $.src.a, "one", "other") e:match(1, 1, $.src.a) }
```

```json
{"src": {"w": 1, "a": {"v": 1}}, "c": {"w": 2, "d": "one", "e": {"v": 2}}}
```

The definition reads a pattern as a data position wherever the
scrutinee is one, `drPairs` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean), which is ruling
101, and rows `pp0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to it.

Both wait for the model to settle before they answer, for the reason
`pack` and `each` do: a bag that is still being merged into is the
wrong bag to take a subset of, and a scrutinee that is still being
narrowed can match an earlier arm than the one it will end up matching.

**A pattern that waits holds the whole `match`.** A `+` or a `join`
that takes no operand yet, as `integer + 1` does, settles nothing, and
a `match` stages every pattern before it selects. So
`match(1, 1, "yes", integer + 1, "no")` stays incomplete, though its
first arm alone would answer. A waiting call in a result holds only the
arm that takes it, and one in a spread's template inside a pattern
holds nothing.

**A path in a result not taken still has to name something.** A `match`
evaluates only the result it takes, and every path the document writes
has to name something all the same, so a typo in a branch that isn't
taken is an error. A sibling term and the result taken count as
supplying a member, and the result's own members and the data don't:
`x: match(1, 2, {a: .d}, {a: 1})` is `no_path`, the same document with
`& {d: 2}` beside the `match` stands, and `{a: .d, d: 5}` as the result
not taken is `no_path` again. A choice in a result reads as one at a
member does, so an arm whose path names nothing drops out:
`x: match(1, 2, {a: .d | "z"}, {a: 1})` stands, and so does the same
choice in the result taken, as `"z"`. Rows `uz0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
and the definition to it. Five kinds of path read as they do
anywhere: one at the top of `maybe()`, one in a `filter`'s condition,
a relative one in a generator's template, which each member reads, a
relative one in the template of `relate`, which the link's target
reads, and a relative one in an `emit`'s table, which each node reads.
A spread written as a path or a name reads at one place, beside the
members, so it counts as a path there: `x: match(1, 2, {&: .b}, 3)` is
`no_path`, and so is `[&: $.zz]` as the result not taken. Rows `bs0`
on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both
engines and the definition to it.
A result not taken makes no member, so nothing reads a relative path in
a template there, a generator's or a spread's:
`x: match(1, 2, each([1], {v: .b}), [{}])` stands, though `x.0` holds no
`b`, and the same `each` as the result taken is `no_path`. Rows `us0`
on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both
engines and the definition to it.
A path into the place of a `match` whose scrutinee the schema leaves to
the data names what the terms beside the `match` and its results supply
there, and the data then holds it to what the result taken holds. One
that nothing there supplies is an error before any data, the same as
where the schema settles the scrutinee: beside `k: integer`,
`x: match($.k, 2, {a: 5}, {a: 1})` with `y: $.x.zz` is `no_path`, and
`y: $.x.a` waits for `k`. The same goes for a path that a `match` or a
call reads as data: a scrutinee, a pattern or a generator's source.
Under a spread's template at that place a member supplies the rest of a
path, whatever its steps, so `y: $.x.a.zz` waits beside
`x: match($.k, 2, {&: {v: 1}, a: {}}, {b: 1})`. Rows `uu0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
and the definition to it.
`path(p)` captures the spelling of `p` and reads nothing there, so
`x: match(1, 2, path($.zz), 1)` stands.
`when` and `nof` read their arguments the same way, and an argument
supplies no member: `x: when(true, {a: 1, b: .d}, 2)` is `no_path`, and
so is `x: when(true, {a: .b, b: 1}, 2)`. Rows `up0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to it.

**A `match` binds no hole.** `match(_, …)` outside a generator's
template is a hole nothing binds (see
[The placeholder `_`](#the-placeholder-_)), so the document is an error
before the match is read, and a `match` written as a schema never
accepts a document the arm it selects refuses. Inside a generator's
template the hole is the source child, the scrutinee is a value by the
time the match runs, and the form works as documented above.

The definition makes the selections once a document is read: `selectArm` and `resolveD` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), with `selectArm_first`, `selectArm_next` and `selectArm_default` for `match`, and `resolveD_filter_list` and `resolveD_filter_scalar` for `filter`. A `match` whose scrutinee reads the place it stands at, as `order: match($.order.status, "shipped", {trackingNo: string}, {})` does, reads in the definition what the rest of the document holds there, without its own arms, by `Val.dropSelf` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean), so the record's own `status` picks the arm. Where the rest of the document leaves the scrutinee open, `number` beside the `match`, the `match` waits for the data. Both engines read it the same way, as #818 asked, and rows `sr0` on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold it. A pattern that reads the match's own place reads the field the same way, in both engines too, #919. The definition selects by what the scrutinee outputs, as `outputD` reads it, #922. A selection whose pattern holds a call that waits reads as the term that waits, `Val.waiting`, by `selectRead` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), #432, rows `wt0` on. A scrutinee that generates nothing takes the arm `certainArm` finds, the first whose pattern it sits below as `leDecF` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean) decides the order, every arm before it sharing nothing with the scrutinee, and waits where there is no such arm, #938, rows `os0` and `ca0` on. A path copies its target without its marks, so a scrutinee read through one holds such a member unmarked, and waits while that member is open.

## The placeholder `_`

A bare `_` is a **hole**: the value a generator, an `apply` or a
`filter` hands the template it binds. Inside the template of `each`,
`pack` or `emit`, an `apply`'s template, or a `filter`'s condition, `_`
is the value that instance is made from. In the `custom` of a
[`gen`](#a-custom-expression) record it is what the value writes.
Anywhere else nothing binds it, and the document is an error,
`hole_unbound`, before anything is evaluated: `&` is a meet, and a
meet never fills a hole.

```aontu
greeting: apply(hello, upper(_))
sizes: each([1 2], _ + 2)
```

```json
{"greeting":"HELLO","sizes":[3,4]}
```

`apply(v, f)` binds each hole of `f` that no generator inside it binds,
and a template's own holes stay its generator's, so
`apply(["a"], each(_, upper(_)))` is `["A"]`: the first hole is the
list, the second each member. Every other hole is one nothing binds:
`upper(_) & "a"`, a field that is only `_`, a hole in a spread's
template as in `{&: upper(_)}`, and one in a size, a trial or a
`match`, as in `len(add(_, 1) & 2)` and `match(_, "A", 1, 2)`. The
check reads the document as it's written, before any meet, so a
disjunction doesn't drop an arm that holds one: `v: upper(_) | "x"` is
an error too, and so it is against any data `vet` is given.

A name doesn't carry its body's binding: a name whose body holds a
hole is one nothing binds wherever it's used, even as an `apply`'s
template, so `%F = upper(_)` with `x: apply("a", %F)` is an error,
and the template is written where it's applied. The one use that
binds is a named `emit` table, as in `emit($.l, %t)` with
`%t = emit(_, …)` or with a template written as a map (see
[A named table](#a-named-table)). A name
nothing uses holds its hole harmlessly.

The definition reads the same rule (`Val.freeHole` and
`Decls.holeNames` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean)),
and rows from hv0 on of [`test/spec/def-call.tsv`](../test/spec/def-call.tsv)
and from dp0 on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv)
hold both engines to it.

Inside a generator's template, `_` is the **source child** the
generated one is being made from:

```aontu
ports: { http:80 https:443 }
open: pack($.ports, { port:_ name:key() })
```

```json
{"ports": {"http": 80, "https": 443},
 "open":  {"http":  {"name": "http",  "port": 80},
           "https": {"name": "https", "port": 443}}}
```

A hole belongs to its **nearest enclosing generator**: an outer
generator's fill pass never reaches into a nested generator's template
(or a `filter`'s condition), so in `pack($.envs, {services:
pack($.fleet, {v: _})})` the inner `_` is the fleet entry, not the env.
A hole in a generator's *data* argument is not a binding position, so it
is still the outer generator's: `pack($.m, {inner: each(_, _)})`
iterates the outer source child. A generator whose data is a hole is
bound by an `apply`, so `apply(["a"], pack(_, {x: 1}))` packs the
list, and by nothing else: `["a"] & pack(_, {x: 1})` is
`hole_unbound`. And wrapping a generator in a call
(`close(pack(d, _ & t))`) does not expose the template's hole to the
wrapper's peers: an overlay statement merges with the generated
children, never with the template.

The member of an enclosing generator is `outer()`. Inside a nested
template, `_` is the member the nearest generator is working on,
`outer()` the member of the generator one level further out, and
`outer(n)` the one `n` levels out, so `outer(0)` is `_` itself. Each
construct that binds `_` is a level: `each`, `pack` (its template and
its key), an `emit` body, a `filter` condition and `apply`. An inner
loop reads the outer member with no climb:

```aontu
as: [a b]
bs: [x y]
pairs: each($.as, each($.bs, outer() + "-" + _))
```

```json
{"as":["a","b"],"bs":["x","y"],"pairs":[["a-x","a-y"],["b-x","b-y"]]}
```

A grouping counts no levels: in `pack($.xs, pick(filter($.xs, {team:
at(outer(), team)}), name), at(_, team))` the condition's `outer()` is
the member the `pack` is making a group for. An `outer(n)` is bound
where `_` would be bound `n` generators further out, so outside that
many it is `hole_unbound`, as an unbound `_` is: `outer()` in a
template with no generator around it, in a spread's template, in a
name's body, or in a named `emit` table past the generators the table
holds, wherever the table is used. The count is read as written, an
integer of no sign, before any generator fills the call, and any other
count, as in `outer(a)`, `outer(-1)` or `outer(outer())`, is `func_arg`.

For a `pack` over a list of names, `_` and `key()` are the same
thing: the name is the key. Over a map they differ: `key()` is the key,
`_` is the value. In a `filter` condition, `_` is the child being
tested.

A hole is not a function parameter: it cannot be named or passed, and
nothing but the constructs above binds it. A document that is only `_`
is `hole_unbound` too, where one that is only `any` is `no_gen`.

A bare `_` is a hole, pinned by `test/spec/place.tsv`. Quoted `"_"`
is that string, any longer bare word containing it (`_b`) is ordinary
text, and `_` as a **key** is a key.

## Transforming: `emit`

`emit(select, table)` applies a **rule table** to a selection of nodes.
For every node, in order, the first template whose `match` the node
already satisfies is taken, and its `body` is instantiated against that
node. The answer is one flat list of pieces:

```aontu
services: [{ kind:sqs pin:"srv:a" } { kind:http path:"/a" }]

lines: emit($.services, [
  { match:kind:sqs body: ["listen(" + .pin + ")"] }
  { match:kind:http body: ["serve(" + .path + ")"] }
])
```

```json
{"services": [{"kind": "sqs", "pin": "srv:a"}, {"kind": "http", "path": "/a"}],
 "lines": ["listen(srv:a)", "serve(/a)"]}
```

A **table is a list of templates**, tried in order, and each template
is a map naming both a `match` and a `body`. A table of one may be
written as the template map itself. Both keys are required: a template
with no pattern would claim every node by accident, and one with no
body would claim a node and emit nothing.

**The body is a list, and the result is flat.** A body element that is
itself a list splices into the answer rather than nesting, which is
what lets one dispatch compose into another.

**Two things inside a body name the matched node**: `_` is the node,
and a *relative* reference is a field of it: `.pin` is that node's
`pin`. An absolute reference (`$.x`) is untouched and still reads the
document root. A relative reference the node cannot answer is an error
(`emit_ref`) reported against the node, not a miss somewhere else:
inside a body, only a chain of plain names is a field, so a parent step
has no answer at a node that is an origin rather than a position.
A spread in a body is no field: a relative path a body writes as a
spread stays as written and names no place, so `{x: 1, &: .a}` as a
body element is an error whatever the node holds, and a `match` result
in a body that isn't taken holds nothing of it.

**An empty selection emits nothing**, and that is the whole conditional
mechanism: there is no `when` directive because there is nothing for one
to do. A dispatch over a `filter` that selects nothing contributes
nothing:

```aontu
services: [{ name:web logs: [] }]

lines: emit($.services, {
  match: name: string
  body: [
    "start " + .name
    emit(filter(.logs, { level:debug }), {
      match: level: debug
      body: ["debug on"]
    })
  ]
})
```

```json
{"services": [{"name": "web", "logs": []}], "lines": ["start web"]}
```

**No match is an error** (`emit_none`), naming the patterns that were
tried, rather than an empty answer or a copy of the node. A template
whose `match` is `any`, written last, is how a document says the rest
of the selection was meant to be allowed.

**A `key(n)` in a body reads where its piece lands.** Each element of a
body stands at the index its piece takes in the answer, counted across
every node and after the pieces the elements before it splice, so
`key(0)` is that index and `key()` is the key of the member that holds
the `emit`. A list in a body reads its own elements' indexes inside it,
before it splices, and a nested `emit` reads the positions in its own
answer. A piece that carries a mark of its own, `hide()` or `type()`,
or that reads as absence, takes no position, as a list holds none for
it, so a `key(0)` after it reads the index its own piece takes:

```aontu
lines: emit([1 2], { match:number body: ["n" key(0)] })
marks: emit([1 2], { match:number body: [hide("n") key(0)] })
```

```json
{"lines": ["n", "1", "n", "3"], "marks": ["0", "1"]}
```

**A generator in a body reads its template where each instance
lands.** An `each`, a `pack`, an `apply` or a `filter` in a body takes a
field of the node as its data, `.items`, as any element of the body
does. The generator reads its template for each member it's given, so
a relative reference in the template is the instance's own, not a field
of the node: `.v` below is the instance's `v`. Each instance reads where it
lands in the answer, after the lists of the body splice, so a reference
that climbs out of the instance reads the answer around it, and one that
climbs further reads the document. A `filter` reads its condition where
the member it tries lands, so a reference that stays inside the member
names nothing and refuses each member:

```aontu
nodes: [items: [1 2]]

pairs: emit($.nodes, { match:any body: [each(.items, { v:_ w:.v })] })
```

```json
{"nodes": [{"items": [1, 2]}], "pairs": [{"v": 1, "w": 1}, {"v": 2, "w": 2}]}
```

A `filter` inside a member of the body waits for that member, as one in
a member a `pack` or an `each` makes does, so in the body
`[{lim: 2, f: filter($.l, ..lim)}]` the condition reads the member's
`lim`. A `filter` written as an element of the body, or of a list in
it, lands in the answer's list and in no member, so it reads what it
reads alone, and its answer splices.

The definition reads `emit` by `resolveD` and `emitPlan` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), each body
read for its node and each element where its piece lands
(`emitElemsD`), and rows from et0 on and ek0 on of
[`test/spec/def-call.tsv`](../test/spec/def-call.tsv) and from em0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to it. A template's `match` takes a node where the meet of the two
narrows nothing of the node (`emitTakes`), as both engines dispatch, so
`{k: 1}` takes `{"k": 1}` and `{k: 1, j?: 2}` doesn't. A table written
as an `emit` call reads as the table it holds (`Fn.tableArgs`), so a
named table serves each `emit` that takes it. Rows from ew0 on and from
en0 on hold both engines to it. A named table that names itself unfolds
a level for each turn the expansion has left (`Decls.tableUnfold`), rows
from er0 on. The expansion writes a template's `replace` map and `esc`
convention into its body before any reading (`Val.replaced`), each key
in a literal line read as its value's text, escaped, and rows from ep0
on and from eq0 on hold both engines to it. A generator in a body reads the
relative paths its template keeps where each instance lands in the
answer (`Val.landedRels` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean)), and rows from eg0
on and from eh0 on of `def-path.tsv` hold both engines to it. A `filter`
in a member of a body reads that member, so
`body: [{lim: 2, f: filter($.l, ..lim)}]` gives `f: [2]`, and rows from
ef0 on hold both engines to it.

### A named table

A table written as an ordinary field is evaluated where it sits, so the
relative references in its bodies resolve there and miss. The position
that holds a table unevaluated is the one position the language never
drives: a call's template argument. Write the table as an `emit` whose
**selection is a hole**, and it is a rule set waiting for its nodes:

```aontu
%wire = emit(_, { match:pin:string body: ["client(" + .pin + ")"] })

listen: [pin:"srv:a"]
client: [pin:"srv:b"]

a: emit($.listen, %wire)
b: emit($.client, %wire)
```

```json
{"listen": [{"pin": "srv:a"}], "client": [{"pin": "srv:b"}],
 "a": ["client(srv:a)"], "b": ["client(srv:b)"]}
```

The nodes are passed by call, the one use that binds a name's hole: a
meet never fills one, so `$.client & %wire` is `hole_unbound`. A named
table is also how one rule set serves two outputs: naming a value is
something the language already does, so no keyword is needed for it.

A name may hold a template, or a list of them, as it holds any value:
with `%rule = { match:number body: [key(0)] }`, `emit([1 2], %rule)` is
`["0", "1"]`. A `key(n)` in such a body reads where its piece lands, as
in a table written in place.

A name an `emit` takes as its table reads as the `emit(_, t)` form
does, however its body is written. Its body isn't read at its own
place, so a hole in it binds at each node and a relative path reads the
node. With `%rule = {match: any, body: [.k]}`,
`emit([{k: 1}], %rule)` is `[1]`.

### Recursion, and what bounds it

A named table may name **itself**, which is how a rule set walks a
nested structure into nested output:

```aontu
tree: [{ name:a kids: [{ name:b kids: [] }] }]

%walk = emit(_, {
  match: name: string
  body: ["<" + .name + ">" emit(.kids, %walk) "</" + .name + ">"]
})

out: emit($.tree, %walk)
```

```json
{"tree": [{"name": "a", "kids": [{"name": "b", "kids": []}]}],
 "out": ["<a>", "<b>", "</b>", "</a>"]}
```

`emit` is the one form here that recurses, and what bounds it is the
**selection**: each dispatch descends into a finite bag that already
exists in the model, and a selection that empties emits nothing. A rule
set that walks into itself without descending is refused as a spent
depth budget, like any other runaway descent.

Like the other combinators, `emit` waits for the model to settle before
it fires: a selection that is still being merged into is the wrong set
of nodes to dispatch over. Until it fires it canons as its own call.

### Replacing text in a body: `replace` and `esc`

A body line is target text, and a value reaches it through a
**`replace`** map rather than a hole: each key is an exact string the
body already holds as ordinary text, and its value is evaluated
against the matched node. Every value is **escaped** by the template's
`esc` convention: the C/JSON escape when the key is absent; `sq` for a
single-quoted literal; `sql`, `shell`, `xml`, `uri` or `regex` by
name; and `none` for a value that is not going into a literal at all:

```aontu
services: [{ name:"o'brien" pin:"srv:a" }]

lines: emit($.services, {
  match: name: string
  esc: sq
  replace: { NAME:.name PIN:.pin }
  body: ["seneca.client({type:'sqs',pin:'PIN'})" "await getSeneca('NAME')"]
})
```

```json
{"services": [{"name": "o'brien", "pin": "srv:a"}],
 "lines": ["seneca.client({type:'sqs',pin:'srv:a'})", "await getSeneca('o\\'brien')"]}
```

There is no delimiter to collide with the target's own syntax, so a
deployment template's `${self:provider.stage}` and a backtick string
survive untouched. Three rules bound the substitution: a line is
scanned once, left to right, taking the longest key at each position;
a substituted value is never scanned again, so no value can introduce
a key; and a template's replacements touch its own literal lines
only: a piece spliced in from a nested dispatch carries that template's
replacements and is finished. A number or a boolean value spells
itself, as it does after `+`; a map, a list or a null is refused
(`replace_value`).

Two checks run on the template before any node is visited: a key
inside another key is ambiguous whatever the order
(`replace_overlap`), and a key the body's literal lines do not hold
means the template has drifted from its map (`replace_unused`).

## References and paths

A reference resolves to the value at another location, then unifies in
place.

| Syntax    | Meaning                                              | Example |
|-----------|------------------------------------------------------|---------|
| `$.a.b`   | path from the root of the file it's written in       | `a:1 b:$.a` → `b:1` |
| `$$.a.b`  | path from the global root, the entry document's root | `a:1 b:$$.a` → `b:1` |
| `.a.b`    | path relative to the current map                     | `z:x:{a:62} z:y:.x.a` → `y:62` |
| `$.a.1`   | list index: a segment is numeric **only** as a plain decimal integer | `a:[10,20,30] b:$.a.1` → `b:20` |

A file that the document includes has a root of its own, where the
file landed. [The root of a file](#the-root-of-a-file--and-) says what
`$` and `$$` name there, and what address a path captured there
generates.

**Numeric segments are plain decimal integers, and nothing else is.**
`$.a.1` indexes a list and reaches the key `1`. Every other numeric
spelling (hex, `0d`, `_` separators, an exponent) addresses the key
spelled **exactly that way**, because that is what the spelling already
produces on the key side: `a:{0x0:1}` generates `{"0x0":1}`, not
`{"0":1}`, so `$.a.0x0` finds it and `$.a.0` does not.

In a path the dot is always the **separator**, never a decimal point.
That is why `$.a.1.0` is the two segments `1` and `0` (how a nested list
index is written (`a:[[1,2],[3,4]] b:$.a.1.0` → `b:3`)) rather than a
key spelled `1.0`.

The definition reads each segment as text, by the container it meets:
`Val.atW` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean). A map
reads the key the text spells, and a list the index it spells in
canonical decimal, `0` or digits that don't begin with `0`. So
`$.a."1"` indexes a list as `$.a.1` does, and `$.a.01` reaches a map's
key `01` and no list index.

References compose with unification and each other: cross-references,
chains, and a referenced map met with extra keys:

```aontu
a: { x:1 y:$.b.x }
b: { x:2 y:$.a.x }
c: v: $.d.v
d: v: 99
q: a: x: 1
w: b: $.q.a & { y:2 z:3 }
```

```json
{"a": {"x": 1, "y": 2},
 "b": {"x": 2, "y": 1},
 "c": {"v": 99},
 "d": {"v": 99},
 "q": {"a": {"x": 1}},
 "w": {"b": {"x": 1, "y": 2, "z": 3}}}
```

An unresolvable path is an error: `a:$.nope` →
`Cannot resolve value: $.nope`.

### The root of a file: `$` and `$$`

`$` names the root of the file that holds the path, and `$$` names
the global root, the root of the entry document. In the entry document
the two are one. In a file an include places below the top, `$` is where
the file landed: the key it's included under, or each member of a
spread whose template is the include.

Write `part.aontu`:

<!-- test: scenario root-paths -->
<!-- test: file part.aontu -->
```aontu
a: 1
b: $.a
c: $$.a
```

and include it under a key in `main.aontu`:

<!-- test: file main.aontu -->
```aontu
a: 9
v: @"./part.aontu"
```

<!-- test: run -->
```sh
$ aontu main.aontu
{
  "a": 9,
  "v": {
    "a": 1,
    "b": 1,
    "c": 9
  }
}
```

`v.b` reads the file's own `a`, and `v.c` reads the entry document's.

- **A file at the top reads as the entry document does.** `@"./part.aontu"`
  alone lands at the root, so its `$` and `$$` both name the root.
- **Each file's `$` is its own.** A file that includes another under a
  key gives the other file's `$` that key.
- **A template's members are each a landing.** In
  `s: {&: @"./part.aontu"}` the path `$.a` reads each member's own `a`.
- **A copy isn't a landing.** A value copied out of the file, as
  `x: $.v.b` copies it, keeps reading where the file landed, as a `$$`
  path keeps reading the global root wherever it's copied. A copy out of
  a template's member keeps reading that member.
- **A climb past the file's root names nothing.** Both engines refuse
  `$..a` in an included file as `no_path`, sited where it's written.
- **An address names its node in the output.** A `$` path that
  `path` captures in an included file, or a relation's address written
  there, generates the place the file landed joined to the written
  segments, so every address in the output names its node there.
- **A landing the grammar can't spell refuses the capture.** Under a
  key such as `"a.b"` the joined address would name another node, so
  both engines refuse the capture as `path_address`.

Write `link.aontu`:

<!-- test: scenario root-addresses -->
<!-- test: file link.aontu -->
```aontu
a: {}
q: relate() & path($.a)
```

and include it under a key in `main.aontu`:

<!-- test: file main.aontu -->
```aontu
v: @"./link.aontu"
```

<!-- test: run -->
```sh
$ aontu main.aontu
{
  "v": {
    "a": {},
    "q": "$.v.a"
  }
}
```

`q` names `$.v.a`, the node the file's `a` is in the output. In
`s: {&: @"./link.aontu"}` each member's `q` names that member's `a`.
A `$$` path is the global address already. A relative path names its
node from where it stands, so it keeps its spelling. A string literal
is the capture it spells there too: `path("$.a")` generates `$.v.a`.

Every file reads `$` this way: there is no older reading to select.
`aontu vet` names each `$` path of a file that the run includes below
the top, at severity `warning`, with the code
[`file_root_path`](reference-errors.md#class-compat), so a file written
for the old reading can be found and its paths moved to `$$` where the
entry document's root is meant.

A relative path names a place relative to where it's written. Its
first dot names the map or list that holds it, and each further dot
climbs a step, so `z:x:1 z:y:w:..x` gives `w:1`, `a:[1, .0]` gives
`a:[1, 1]`, and a climb past the top resolves nowhere. An alias's body
reads its relative paths at the alias's own place, `%` and its name as
a key at the top, whether or not anything uses it, where the body's own
members stand: in `%T = {x: 1, y: .x}` the path `.x` names the body's
own `x`, in `%T = {y: .x}` it names `$.%T.x`, a member the body
doesn't hold, so the document is an error, and `..x` there names the
document's own `x`. A body an `emit` takes as its table is the
exception: it reads only at the nodes it's given (see
[A named table](#a-named-table)).

A copy is a destination: a use of the alias, and a path reference's
copy, reads each relative path the body or the target writes again where
the copy stands. With `x: 1`, `a: {x: 2, b: %T}` and `%T = {v: ..x}`,
`a.b.v` is 2, read at `a`, in any order the document writes them, and
`%T = .x` reads at each use too. With `a: {x: 2, b: {v: ..x}}` and
`c: {x: 3, d: $.a.b}`, `c.d.v` is 3, and `d: %T` with `%T = $.a.b`
reads 3 too. A use inside a body reads where it stands at the body's
own place too: with `%T = {u: %U}` and `%U = {w: ..x}`, the use at
`$.%T.u` reads `$.%T.x`, so `%T` must hold an `x`. What the data
writes at the target is part of what the document writes there, so it
meets the copy too: data that sets `a.b.v` to 2 meets the copy's 3, and
`aontu vet` refuses it, the output `aontu` generates among it. Both
engines read a copy's relative paths where the copy stands, in
whichever order the document writes the two, under `aontu` and
`aontu vet` alike. A copy makes a call or an operation over such a path
again there: with `a: {x: "p", b: {v: upper(..x)}}` and
`c: {x: "q", d: $.a.b}`, `c.d.v` is `"Q"`. So a member that a type or a
name computes from another is computed for each use, and for each member
a generator makes from it. A check reads its argument again there too:
with `t: type({lo: integer, hi: min(.lo)})`, `$.t & {lo: 3, hi: 2}` is
refused, since the copy's own `lo` is 3. Where the field is still a kind
in the body, a check beside a kind, a call or a generator over it waits
there, and [each use makes it](#cross-field-bounds-and-residuation).

A path reads through a place
that's itself a relative path, so with `a: {c: 1, d: .c}`, `e: $.a.d`
is 1. It reads a place that computes its value the same way: a path
reads a call or an operation over a relative path, at the top of the
place, where the place stands, in whichever order the document writes
the two. With `n: 10`, `x: {n: 1, m: .n + 1}` and `y: $.x.m`, `y` is 2,
and with `t: sum(.l)` in `x`, `$.x.t` is the sum of `x`'s own `l`. A
meet, a hidden value, a use of a name and a generator at the top read
so too. The copy reads again, where it stands, what the place holds
beneath its top: a map's member, a list's element, and a default,
`*(.n + 1)` or `pref(.n + 1)`. A copy stands at its reference's own place whatever the target's
depth, and `key()` in it reads the copy's own key. A path into a
generator's output reads the same way: with
`x: pack(["a"], {n: key()})`, `y: $.x.a` is `{n: "y"}`. A path to the
key itself reads the key of the place the path stands in, so
`e: $.x.a.n` is `""`, in whichever order the document writes the two.

A path a call reads as data is no copy: it reads its target where the
target stands, and the call places nothing. That holds for the source of
`each`, `pack`, `apply` and `filter`, the bag `sum`, `least`,
`greatest` and `sort` read, the list `pick` and `join` read, and a
`match`'s scrutinee, a path nested in such an argument among them. So
with `src: {w: 1, a: {v: ..w}}` and `c: {w: 2, d: each($.src.a, _)}`,
`c.d` is `[1]`, the members of what `src.a` generates, where the copy
`d: $.src.a` is `{v: 2}`, and a `key()` there reads the target's key.
A `match`'s result is a copy, as any path reference is.

The definition reads a use of a name, and a path reference's copy, where
it stands, in the schema and in a body at its own place alike, from a
copy of the body or of what the document writes at the target, placed
there, by `Decls.copies` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean). It copies a place
that reads its own place beneath its top (`Val.underTop`,
`Decls.relTarget`), and reads the value of one that reads it at its top
alone, where that place stands. Rows tp0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both
engines to it. A call's data
argument it leaves out of the copies (`Fn.readsData`), so a relative
path in its target reads there, and so does a `key()`. It reads a body's
own place in the normal form of the name's bodies, round by round as it
reads the schema's own tree, by `Decls.bodyRoots`, so a path there that
reads through another path reads what both engines read. The place holds
the templates its own links meet there (`Decls.ownLinked`), so `z: .m.k`
beside `n: relate({k: 1}) & path(.m)` reads `1`, as in both engines,
at the name's own place and at a use of it. A
link whose target another link's template makes there is an `error` in
the definition, which
[#664](https://github.com/aontu-lang/aontu/issues/664) tracks. Only a
path a body writes reads that place, so the schema's `$."%T".x` names
nothing, beside a body's own `.x` or not, as in both engines.

A spread's template reads its paths at each member the spread holds, the
member's own place: in `hosts: {&: {url: .name}}`, each member's `url`
is that member's `name`. A default in a template reads its member too,
so `{&: {lo: integer, hi: *(.lo + 10) | integer}}` gives each member a
`hi` of its own. A path to a member reads what the member holds once its
map's templates have met it: beside `x: {&: {n: 1}, p: {}}`, the value
of `$.x.p` is `{n: 1}`, in whichever order the document writes the two.
Both engines try a template only on the members there are, so a path in
a template that names nothing is no error until a member reads it: an
`error` where the schema writes the member, even where the data supplies
what the path names, and `invalid` where only the data supplies the
member. A spread that's itself a relative path, `&: ..x`, reads at each
member too, so a path reference's copy reads it from where the copy
stands, and it reads where it's written as well, so one that names
nothing there is an `error` with no member at all, a list's as a map's.
The definition reads a spread so by `Decls.membersRead` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean), at each member
wherever the spread lands, at each place a path reference copies it to,
at each use of a name whose body holds it and at the body's own place,
and at each member a link's template makes among them. A generator's
template reads its relative paths at each member of the generator's
output in the same way: in
`each($.names, {name: _, url: "https://" + .name})` each instance's
`url` reads that instance's own `name`. An instance of a template is
where its paths stand, so a path in a template to a place that reads its
own place makes a copy at each instance, and so does a use of a name
whose body reads its own place. With `src: {w: 1, a: {v: ..w}}`,
`d: each([1], {w: 5, x: $.src.a})` gives `[{w: 5, x: {v: 5}}]`, each
instance reading its own `w`, and a template that holds no `w` makes the
document an error, as the plain copy `d: {x: $.src.a}` does where
nothing beside it holds one. The template of a `pack` and of a spread
reads the same way, and a path in a template to a `key()` reads the
instance's key: over `src: {a: {n: key()}}`, `each([1], {v: $.src.a.n})`
gives `[{v: "0"}]`. The definition writes out in each template what such
a use copies, by `Val.inlined` and `Decls.tmplCopy` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean), so each instance
reads it where it stands, and rows ti0 and tk0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to it. A `filter`'s condition stands where the member it tries lands, a
step no written path names, so a relative path that climbs out of the
member names the same place for every member: in
`a: {lim: 2, l: [1, 2, 3], f: filter(.l, ..lim)}` the condition reads
`a`'s `lim`, and `f` is `[2]`. A path that stays inside the member names
nothing. A condition that copies a place reads as the place's terms
written there, so a relative path in the copy reads the same two ways.
Both engines try the condition on each member, so a condition that names
nothing, a path, an alias or a variable, refuses each member rather than
making the document an error. The definition places a condition so in
`Val.placed`, and `Val.forgive` exempts it from the references that must
name something. A template in a selection's result reads its member's
place where the selection stands, since the result the selection takes
stands there: in
`hosts: match($.kind, "web", {&: {url: .name}}, "db", null)` each host's
`url` reads its own `name` when `kind` is `"web"`. So does a template in
the body of a name a result uses, and in a name whose body is a
selection, where the document uses the name. The definition reads a
result so by `Decls.armsRead`. A path written in a disjunction's arm, a
template's among them, reads in the document where the disjunction holds
that arm: in `hosts: {a: {name: "x", url: .name}} | null`, `url` reads
the arm's own `name`. A path in the body of a name an arm uses reads the
same, and so does one in a name whose body is the disjunction, where the
document uses the name and at its own place. An arm whose path names
nothing there drops out, as a dead arm does, and so does one whose path
names a member the data kills, so that over `name: "y"` an arm
`{a: {name: string, url: string}}` beside that one takes the data. A
member beside a disjunction reads a key of its arms in each arm, as it
would as an arm itself: in `x: ({k: 1} | {k: 2}) & {a: .k}`, `a` is `1`
in one arm and `2` in the other, so `{k: 2, a: 2}` passes and
`{k: 2, a: 1}` doesn't. So does a member beside a lone preference or
beside a name for the disjunction, and one a spread's template lands
there. A path from any other place into an arm names nothing, unless the
meet leaves the disjunction one arm: beside `x: {k: 1} | {k: 2}`, the
path `$.x.k` is `no_path`, and beside `x: ({k: 1} | {k: 2}) & {k: 2}` it
reads `2`. Both engines read a path in an arm where
the disjunction holds it, so over `hosts: {a: {name: "x", url: "y"}}`
the first arm refuses the data through `url` and the second takes it. A
path that names a member the arm doesn't write waits for the terms the
arm meets, and fails the arm once the schema has settled with no term
supplying it, so `x: {a: 1, b: .d} | "z"` is `"z"`. A path into a
disjunction or a lone preference the arm holds waits for that choice. A
path reads its member as the terms the arm meets narrow it, so
`x: ({a: integer, b: .a} | null) & {a: 1}` is `{"x": {"a": 1, "b": 1}}`,
and over `{a: 1, b: 2}` the arm refuses the data. The definition reads
each arm so by `Decls.armChosen`. A path inside a lone preference `*x`
reads the same, where the preference holds its value, and the parent
arm, which takes what overrides the default, is the parent type of what
the value reads as on its own: in `x: *{a: 1, b: .a}` the default is
`{a: 1, b: 1}` and the parent arm is `{a: integer, b: integer}`, so
`{a: 2, b: 3}` passes and `{a: 2, b: "s"}` doesn't. A term beside the
preference narrows what the default reads, and not the parent arm: in
`x: *{a: number, b: .a} & {a: 5}` the preference alone reads `b` as
`number`, so `{a: 5, b: "s"}` passes. A member the preference lacks is
read from the terms beside it, in the parent arm too. Both engines read a
lone preference so, and a template inside it the same: in
`x: *{&: {name: "a", url: .name}}` the parent arm holds each member's
`url` to `string`, the parent type of the `name` it reads. A preference
waits for a path to a place outside its value before a peer meets it, so
`y: 1` beside `x: *{a: 1, b: $.y}` refuses `{a: 2, b: "s"}` under `vet`
as it does when evaluated. A path into its own place that only a term
beside it answers reads there, so `x: (*{a: 1, b: .c}) & {c: 2}` is
`{a: 1, b: 2, c: 2}`. The definition reads a lone preference so by
`Decls.nodeChosen`. A disjunction met with another at one place reads as
one disjunction of the meets of their arms, as the meet makes them: in
`x: ({b: .a} | null) & ({a: 1} | {a: 2})`, `b` reads `1` in one arm and
`2` in another, so `{a: 2, b: 2}` passes and `{a: 2, b: 1}` doesn't. The
definition reads a disjunction or a lone preference inside an arm first,
and the arm that holds it holds what it reads as: in
`x: {a: 1, b: {c: 1, d: .c} | null} | null`, `b`'s first arm reads `d`
as its own `c`, so over `x: {a: 1, b: null}` the outer arm takes the
data, and a path in the outer arm reads into the inner disjunction as a
path from outside reads any disjunction. The parent arm of a lone
preference lifts its value as read before any data, a disjunction inside
it read so too: in `x: *({a: 1, b: .a} | null)`, the parent arm is
`{a: integer, b: integer} | null`. Lone preferences met at one place
read as one disjunction as well, each as its value or its parent arm, so
a path in one's value reads what another prefers, or its parent type
where the other's parent arm holds: in `x: *{a: 1, b: .c} & *{c: 2}`,
`{a: 1, b: 2, c: 2}` and `{a: 5, b: 7, c: 7}` pass and
`{a: 5, b: "s", c: 7}` doesn't. Both engines read such a meet so. A path
in a lone preference's value that names nothing there is the schema's
error whatever the data, as outside a preference: `x: *{a: 1, b: .d}` is
`no_path`, and so is `x: *{a: 1, b: .d} & *{c: 2}`, where no value at
`x` holds a `d`. A step into a nested preference names nothing too,
`x: *{a: *{c: 1}, b: .a.c}`, since no path reads a member of a lone
preference. A term met beside the preference can still supply
the member, so `x: *{a: 1, b: .d} & {d: 5}` reads `b` as `5`, and as an
arm the preference fails alone: `x: *{a: 1, b: .d} | "z"` is `"z"`.
Both engines read the path once the schema has settled, when nothing
more can supply the member, and read a path a check holds the same
way: `x: *{a: 1, b: when(.d, 1, 2)}` is `no_path`. Under `maybe` such a
path reads as absence, inside a lone preference as outside one, and an
arm the preference holds fails on it: `x: *{a: 1, b: *.d | 5}` is
`{a: 1, b: 5}`. The definition reads the meet so by `Val.meetOrs`.

### Recursive references (fixpoints)

A reference to a value **inside that value** is the fixpoint, not an
error. `$.schema.Step` written inside `Step` means "a `Step`, by this
very definition", and the schema applies at every depth of the data:

```aontu
schema: hide({ Step: { label:string then?:$.schema.Step } })
doc: $.schema.Step & { label:"start" then:label:"finish" }
```

```json
{"doc": {"label": "start", "then": {"label": "finish"}}}
```

The recursive position expands **one level per meet with concrete
data**, so the checks descend exactly as far as the data does and no
further. A kind such as `map` or `boolean` met at the same position
expands it one level too, since the kind picks among the definition's
branches, and a disjunction meets it branch by branch. Data is finite,
so evaluation terminates; the depth budget is the backstop
(`recursion_budget`).

**Through a key, guardedness is emergent: the data decides.** Under
an optional key (`then?:`) the chain ends where the data ends. A ranked default works the same way:

```aontu
schema: hide({ Node: { v:integer next: *null|$.schema.Node } })
doc: $.schema.Node & { v:1 next:v:2 }
```

```json
{"doc": {"v": 1, "next": {"v": 2, "next": null}}}
```

A **required** recursive position that never meets data refuses at
generation, at the exact place no finite document can fill:

```
schema: hide({Step: {label: string, then: $.schema.Step}})
doc: $.schema.Step & {label: "start"}
→ [aontu/recursion_unexpanded]: Cannot recurse value at path $.doc.then
```

In [canonical form](#canonical-form) and the `aon1-` hash the
recursion stays **symbolic**: the instance unrolls to its data and
then says `$.schema.Step`; the definition stays one reference deep.
A recursive schema's canon is finite, reparses to itself, and its
hash pins the mu-form: one string for an infinitely deep type:

```
{"doc":{"label":"start","then"?:{"label":"finish","then"?:$.schema.Step}},
 "schema":{"Step":{"label":string,"then"?:$.schema.Step}}}
```

Mutual recursion works the same way. A definition that reaches itself
through other definitions is recursive too, by path or by
[alias](#aliases-), in whatever order they're written. Here a node's
`up` is a folder, and a folder is a node of kind `"d"`:

```aontu
Node: hide({ kind:"d"|"f" up?:$.Folder })
Folder: hide($.Node & { kind:"d" })
doc: $.Node & { kind:"f" up:kind:"d" }
```

```json
{"doc": {"kind": "f", "up": {"kind": "d"}}}
```

The data decides how far such definitions unfold, as it does for one.
An optional member that names one stays out where the data gives none,
and a required member that never meets data is `recursion_unexpanded`.

A recursive alias is enough to write the JSON value space in one line:

```aontu
%json = null|boolean|number|string|[&: %json]|{ &: %json }
x: %json & { a: [1 "two" b:true] }
```

```json
{"x": {"a": [1, "two", {"b": true}]}}
```

A relative path in a recursive name's body reads where each level
stands, as any copy's does. With `%T = {x: integer, y: .x, b?: %T}` and
`a: %T`, `vet` reads `a.b.y` as `a.b.x`, so data that writes
`"b": {"x": 2, "y": 2}` under `a` passes and `"b": {"x": 2, "y": 1}`
doesn't. Below the last level the data or the schema writes, the body
reads at its own place. Both engines' evaluation still reads every
level below the first at the body's own place, which #765 tracks.

**A relative path back to its own template reads where each level
stands too.** The same holds in a `type()`, a `hide()`, a plain member
used through a path, and a spread's template. Take this template, whose
optional `k` names the template one map up:

```aontu
t: type({ v:integer k?:..t })
x: $.t
```

At `x.k` the path `..t` names `$.t`. At `x.k.k` it names `$.x.t`, and
`x` holds no `t`, so the second level is `no_path`:

| Data | `vet` |
|---|---|
| `{"x": {"v": 1}}` | `valid` |
| `{"x": {"v": 1, "k": {"v": 2}}}` | `invalid`, `no_path` at `$.x.k.k` |
| `{"x": {"v": 1, "k": {"v": 2, "k": {"v": 3}}}}` | `invalid`, `no_path` at `$.x.k.k` |
| `{}` | `incomplete`, since `x` needs its `v` |

The answers are the same under `--no-fill`, and under `--partial`
except for the last, which is `valid`. Evaluation refuses the second
and the third documents with the same code. A level opens only where the
data writes it, and its paths are read as it opens, so the first
document passes and the second doesn't. For a template that repeats at
any depth, name it from the top, `k?: $.t`, or declare it,
`%T = {v: integer, k?: %T}`.

A default changes none of this. With `t: type({v: 1, k?: ..t})` and
`x: *$.t`, the data `{v: 2}` are of the parent type and `valid`. The data
`{v: 2, k: {v: 3}}` reach a level whose `..t` names nothing, so they are
`no_path` at `$.x.k.k`. So are the data `{v: 1, k: {v: 1}}` of
`x: *{v: 1, k?: ..x} | null`. A path may lead back through a default too, as
through the name or the path the default holds. With
`t: type({v: integer, t: ..x})`, `%T = {v: integer, n?: ..t}` and
`x: *%T`, the `..t` in `%T` leads through `t` and `x` to itself, so it's
read only where the data write `n`. The rows
`pref-lone-relative-recursion-*` in
[`test/spec/pref.tsv`](../test/spec/pref.tsv) hold both engines to it.

A path from the top may lead back through a relative one, and it's then
the same recursion. With `t: type({v: integer, t: ..x})`, the member
`n?` of `x: {v: integer, n?: $.t}` answers as `n?: ..t` does. The data
`{v: 1}` for `x` are `valid`. The data `{v: 1, n: {v: 2}}` open the
level, whose `..x` names nothing, so they are `no_path` at `$.x.n.t`. A
member written `n: $.t`, without the `?`, needs the data to write it,
and is `incomplete` until they do.

A place that is itself a relative path is read where the place stands,
as in any path's copy. With `x: {n: {v: integer, k?: $.x.z}, z: .n, a: .z}`,
the `$.x.z` at `x.a.k` names `$.x.n`, so each level under `a` is a copy of
`n`, and the data `{"x": {"n": {"v": 3}, "a": {"v": 1}}}` are `invalid`
at `$.x.a.v` alone. Written `k?: ..z`, the path stands in the level's own
body, so at `x.a.k.k` it names `$.x.a.z`, which is nothing.

[Subsumption](#recursive-positions) and the JSON Schema export find no
one definition in the relative form, since its levels differ, and answer
`undecided` and `lossy` there.

**A recursive position read in its own place copies the data there.**
In `a: {b: {c?: $.a.b}}`, the data at `a.b` is part of what `$.a.b`
names, so every level of `c` holds a copy of it. The recursion unfolds
only where the data reaches. Against `{"a": {"b": {"c": {}}}}` the copy
at `a.b.c` holds a `c` of its own with no data under it, so `vet`
answers `incomplete` there, as `recursion_unexpanded`, and `valid`
under `--partial`. A conflict in a copy shows where the data writes
it: with `y?: integer` beside `c`, the data `{"y": 1, "c": {"y": 2}}`
at `a.b` is `invalid`, since the copy brings `y: 1` to `a.b.c`.

[Subsumption](#recursive-positions) reads a recursive position as the
definition it names, so two recursive schemas compare with no data on
either side.

**A recursion passes through a key or an element.** A reference that
reaches itself with nothing between names no definition at all, so the
engine refuses it before evaluation, as `path_cycle`, sited at the
reference that starts the cycle: the self-reference `a: $.a`, a member that reads
its own place, `s: {x: 1 & .x}`, the pair `a: $.b` and `b: $.a`, a name
declared as itself, `%U = %U`, and a name reached through its own
disjunction, trial or selection, `%T = %T | 1`, `%T = nof(0, %T)` or
`%T = match(%T, integer, 1, 2)`. A disjunction, a meet, a trial, a call
and a rider all leave the value where it stands. A map's member, a
list's element and a spread's template are the steps that consume
data.

So a call whose argument names the call's own whole place is a cycle,
whichever way the path is written: `x: {n: maybe($.x.n) | 3}` and
`x: {n: maybe(.n) | 3}` are both `path_cycle`. So is an operation or a
check, and so are two fields that
[bound each other](#cross-field-bounds-and-residuation). A `filter`'s
condition reads a relative path from the child it tries, a step further
down, so the condition of `a: filter([1, 2], ..a)` names the `filter`'s
own place, and `..b` there names the field beside it.

**A cycle in one arm of a choice is the schema's error**, whichever arm
the data takes, since the arm that closes it has no definition. The
engine refuses `x: {a: $.x.a} | {a: 1}`, and `x: {a: $.y} | {z: 1}`
beside `y: $.x.a`, as `path_cycle`. A default counts as an arm does, and
so does a cycle that takes one arm of each of two choices. No data takes
two arms of one choice, so `x: {a: $.x.b, b: 1} | {a: 1, b: $.x.a}`
closes none. Each use of a name is a choice of its own, as if its body
stood there, so a cycle can take one arm at one use and another arm at
the next.

**A path to a place where nothing stands closes no cycle**, since it
names nothing. `n: $.n.a | 3` is 3: nothing gives `n` a member `a`, so
the arm drops out. Where something does, as in
`n: ({a: {k: 1}} & $.n.a) | 3`, the arm reads what it makes, and the
engine refuses the document. What a generator or a spread's template
gives a member stands there too, so both
`x: {a: pack({k: 1}, $.x.b), b: .a.k}` and `x: {k: {}, &: {a: .a}}` are
cycles. A generator makes nothing for a hidden member of its source, or
for an optional one that generates nothing, so
`x: pack({k: hide(1)}, {a: .a})` closes none. A `match` in a template
takes its result where the template lands:
`x: pack({q: 1, r: 2}, {b: match(_, 1, $.y, 1)})` is a cycle beside
`y: $.x.q.b`, and none beside `y: $.x.r.b`. A cycle that only a member
in the data closes, `{"x": {"k": {}}}` for `x: {&: {a: .a}}`, is the
data's error, `invalid`.

**A `match` the data decides stands for every result it could take.**
A cycle that any of its results closes is the schema's error, whatever
the data takes, as a cycle in an arm of a choice is. The engine refuses
`k: integer`, `x: match($.k, 2, {a: $.y}, {a: 1})` and `y: $.x.a` as
`path_cycle`, sited at the result's reference `$.y`, whether the data
gives `k` as 2, as 1, or not at all. What the `match` chooses by counts
too: `x: match($.y, 2, {a: 1}, {a: 2})` beside `y: $.x.a` is a cycle,
since each waits for the other. A `match` the schema settles stands
for the result it takes, so where the schema writes `k: 1` the same
members are `valid`, and a key between the path and the member,
`y: {w: $.x.a}`, closes no cycle. The rule holds for a whole document
written as a list, or in a mark, as it does for a map.

A spread closes such a cycle as a written member does. In
`x: match($.k, 2, {q: {}, &: {b: $.y}}, {q: {b: 1}})` beside
`y: $.x.q.b`, the first result's spread gives `q` the member `b: $.y`,
so the engine refuses the schema as it refuses the result
`{q: {b: $.y}}`. It reads the spread over each member the schema puts at
that place, in the result or beside the `match`, one that a generator
makes from a source the schema settles among them. A path, a name, or a
`copy()` that leads to the spread brings it along: with
`w: match($.k, 2, {&: {b: $.y}}, {})`, the member `x: $.w & {q: {}}`
holds the same cycle. A result that holds the spread alone,
`{&: {b: $.y}}`, has no member for the cycle to pass through, so the
schema stands, and data that supplies `q` and takes that result is
`invalid`.

**Such a cycle has to close within one result**, since no data takes
two. With `k: integer`, the schema
`x: match($.k, 2, {a: $.x.b, b: 1}, {a: 1, b: $.x.a})` is `valid`
whatever integer the data gives `k`: `a` reads `b` in one result, `b`
reads `a` in the other, and both settle on 1. Two `match`es with the
same subject and patterns take the same result, however each spells its
paths, so `q: {a: match($.k, 2, $.q.b, 1), b: match($.k, 2, 1, $.q.a)}`
closes no cycle either. Where the second one chooses by another member
or by other patterns, the data can take both results at once, so the
engine refuses the pair. `path(.a)` and `path($.q.a)` are two patterns,
since `path()` holds its path as written. A name, a `key()`, or a
relative path in a generator's template, such as `each($.list, ..v)`,
can read otherwise from place to place, so a `match` that chooses by one
counts as a choice of its own. The engine reads the results apart
[up to a limit](trust.md#clause-2-termination) and refuses the cycle
past it.

**A generator reads no source at or beneath its own place.** `pack`,
`each`, `filter`, `apply`, and `emit` merge what they make into the
place where they stand, so a source at or beneath that place would read
what the generator makes. The engine refuses it before evaluation, as
`path_cycle`, sited at the source's reference:
`a: {t: {k: {}}} & pack($.a.t, {x: 1})`, and the same through a name,
`b: $.a.t` beside `pack($.b, {x: 1})`, or by a relative path,
`pack(.a.t, {x: 1})`. A path, a `copy()` and a `move()` merge what they
read in the same way, so `a: {t: {k: 1}} & copy($.a.t)` is a cycle too.
The engine refuses a choice in the source where any of its arms lies
beneath the place, and reads a `match` in the source by its subject
alone, since which result the `match` takes is evaluation's to say. A
source beside the place is no cycle,
`a: {t: {k: {}}, out: pack($.a.t, {x: 1})}`, and nor is a `match`
subject, since `match` makes no members, or a template that reads
another place, `a: pack({k: 1}, {v: $.a.k.w, w: 1})`. A template that
reads its own member, `n: pack({a: 1}, $.n.a)`, is one.

For the recipe form see
[Define a recursive schema](how-to/define-a-recursive-schema.md); the
live version, with its checks, is
[use-cases/13-recursive-schema](../use-cases/13-recursive-schema/).

The definition reads a recursive name as the least fixpoint, a residual that expands against the data as far as the data goes: `expand` and `meetD` in [`spec/Aontu/Alias.lean`](../spec/Aontu/Alias.lean), under the alias-cycle rule `Guarded` in [`spec/Aontu/Names.lean`](../spec/Aontu/Names.lean), which refuses a name that reaches itself with no key and no element between. `Decls.cyclic` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean) refuses a cycle that any arm holds, through what stands at each place. A use of a recursive name whose body reads its own place is a copy placed where it stands, at each level the data or the document reaches, as `Decls.reachesAt` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean) reads it.

## Variables `$name`

`$name` (a bare name with no leading dot) is never resolved from the
document. The calling program supplies it (see
[API reference](reference-api.md#variables)). The shared test set binds
`foo=11`, `bar="hello"`, `flag=true`, `obj={x:1}`:

```
a:$foo               → {"a":11}
a:$bar               → {"a":"hello"}
a:$obj               → {"a":{"x":1}}
a:$foo & number      → {"a":11}            (variables unify like values)
```

An unknown variable is a `Cannot resolve` error. A `$` followed by
anything but a name or a path (`${b: 1}`, `$1`) is refused where it is
written, with `[aontu/var_name]`; a `$` that ends a line takes the
next line as its operand, which is the usual way this arises.

The definition reads a variable as a name that the calling program
declares. `Val.var` in [`spec/Aontu/Names.lean`](../spec/Aontu/Names.lean)
is the alias `$name`, which no document can write, and `Decls.withVars`,
in the same module, sets the program's bindings beside the document's
declarations. A binding is any value the program builds, a kind as
well as data. A variable as a path's segment names the text of the
scalar it's bound to, by `Decls.bindSeg` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean),
and any other binding, such as a kind, `null`, a map or a disjunction,
names none.

## Aliases `%`

An **alias** is a name for a value, written with a leading `%`.
`%name = value` at the top level of a file declares one; `%name` in
value position uses it. The `=` is the declaration operator, and it is
an operator nowhere else: `foo = 1` without the sigil is not a
declaration, and neither it nor `a: x=y` is a value: a `=` outside a
declaration is punctuation outside its syntax, refused with
`[aontu/bare_punct]` (see [Lexical structure](#lexical-structure)).
Unlike a
[reference](#references-and-paths), which spells a path into the tree,
an alias names the value directly and belongs to no path:

```aontu
%port = integer & min(1) & max(65535)

listen: %port
listen: 8080
admin: %port
admin: 443
```

```json
{ "listen": 8080, "admin": 443 }
```

**The declaration is not part of the document.** It does not generate,
it is not a key `close()` counts, and it does not appear in canon, so the file above and the file with
`integer & min(1) & max(65535)` written out at both keys are the same
document and produce the same [`aon1-` hash](#canonical-form). That is
the whole of what an alias is: a name for a value, and nothing else.

**A declaration nothing uses is still read.** An elided value written
in a declaration is refused there, whether or not anything uses the
name. The refusal stands at the declaration's path, or below it where a
map or list holds the elided value: `%t =` is refused at `$.%t`, and
`%t = {a:}` at `$.%t.a`. Each refusal is framed where the value was
due, in the loaded file for a declaration a loaded file writes. A
declaration that names another one is not refused for the other one's
elided value. Every other refusal that the parse makes in a
declaration nothing uses stands too. Evaluation reports each as
[`aontu vet`](reference-api.md#aontu-vet) does, with the same code at
the same path, framed where the refusal stands. `%t = {a: 50%}` answers
`bare_punct` at `$.%t.a`, and `%t = {%u = 1}` answers
`alias_not_toplevel` at `$.%t.%u`. A declaration that something uses
fails where that use generates it, as any other value does.

**An alias key declares a value and creates a field.** `%name: value` is
shorthand for `name: %name = value`. The field keeps the value at its
written position, and the alias belongs to the file. This form works
at the root, inside nested maps, and in list elements. Alias declarations
require a map-root document; a root list with declarations is refused
with `alias_not_toplevel`, and so is a root list that includes a file
declaring a name or taking one by a destructure head, at the element
that includes it. Wrap that list in a field. Quoting the key,
`"%name": value`, creates an ordinary key with the sigil in its name,
beside a declaration of that name too: `%T = {x?: integer}` and
`"%T": 5` in one file keep both, since a declaration is not a key.

```aontu
schema: type({ %row:name:string })
item: %row & { name:example }
```

```json
{ "item": { "name": "example" } }
```

**Inside a spread template.** `{&: {a: %D}}` does not resolve the
reference when it is written (a template applies to children that have
not arrived) so the reference stands in the evaluated document. Canon
spells it as the value it names, at any depth: `%u = integer` with
`t: {&: %u}` canons as `{"t":{&:integer}}`, and the file produces the
same [`aon1-` hash](#canonical-form) as the file with `integer`
written in the template. A template that reads its own position, such
as `%row = {name: key()}`, canons as the template (`{"name":key()}`),
not as what `key()` answered at the declaration. A recursive alias
keeps its name: a reference to an alias whose declaration reaches it
again, such as `%json = null | boolean | number | string | [&: %json]
| {&: %json}`, canons as `%json` wherever it stands, since no finite
text can write the alias out. With `payload: %json` and
`payload: {user: {id: 1}}` the canon is
`{"payload":{&:%json,"user":{&:%json,"id":1}}}`. Such a document
generates and hashes, and its canon is the same in both
implementations, but the canon does not reparse on its own.

**A `key(n)` in a body reads at each use of the name.** A key that reads
a member inside the body is that member's key at every use. One that
climbs out of the body has no place until a use gives it one, so at the
declaration it waits, as any string, and a call over it waits with it.
So `%T = key(0) & "x"` is the body that fits a member named `x`:
`x: %T` is `"x"`, `y: %T` is a conflict, and a document that never
uses `%T` stands. A body no use could fit is still an error, as
`%T = key(0) & 1` is. A template a generator takes from a name reads
its keys as one written in place does:

```aontu
%row = { name:key() tag:"svc-" + key() }

services: pack([web api], %row)
```

```json
{"services": {"api": {"name": "api", "tag": "svc-api"},
              "web": {"name": "web", "tag": "svc-web"}}}
```

The definition reads a body with each key that reaches the body's own
top, or climbs past it, as any string (`Val.unplaced` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean)), and a use
with each key placed. Rows from `key-in-a-body-fits-its-use` on of
[`test/spec/gen-key.tsv`](../test/spec/gen-key.tsv) hold both engines to
it. A key that reads a step inside the body is that step's text at
every use, so the definition reads it as that text whether or not
anything uses the body (`Val.keysIn`, ruling 88): an unused
`%T = {a: key(0) & "b"}` is an error in the definition, as in both
engines. A key inside the body that a relative path reads, as in
`%T = {a: key(0), b: .a & "q"}`, the definition still reads as any
string where the path lands, and both engines refuse that body, which
[#942](https://github.com/aontu-lang/aontu/issues/942) tracks.

**An alias is not a path segment.** `$.%foo` is refused, at any depth:
the alias namespace and the path namespace are disjoint, and an alias
is reached by writing `%foo` and only that. A quoted segment is a
verbatim string whatever it starts with, so `$.p."%a"` and `.p."%a"`
read the key `%a` that `p: {"%a": 1}` writes, and at the root `$."%a"`
and `."%a"` read the key `%a` that `"%a": 1` writes. A quoted segment
never reads an alias: beside `%a = 5` alone, `$."%a"` is `no_path`. A
path value, `path($.p."%a")`, is still `path_address`, since the
address grammar spells its segments bare.

**A declaration sits at the root of the document.** A nested
`x: { %a = 1 }` is refused: `%a` resolves from the root, so a nested
declaration would be erased from the output (it *is* a declaration) and
still unreachable by any reference (it is *not* at the root): a name
that exists nowhere.

**A root that rides or meets a map is that map's root.** A document
whose whole value is `meta({…}, {…})`, `deprecate({…})` or
`{…} & len(min(1))` declares its aliases inside that map, and a
reference reads through the rider, or into the map term of the meet,
to find them. A declaration is not a member, so a count beside the map
does not count it.

```aontu
meta({ %port = integer & min(1) listen:%port & 8080 }, { title:"server" })
```

```json
{ "listen": 8080 }
```

**A file is whole where it lands.** An included file's declarations
are at the root of its own text, and they're read in that file wherever
the file lands:

- `@"./f.aontu"` spliced at the root declares its names in the one
  document.
- `a: @"./f.aontu"` declares them for the file where it landed, at `a`.
  A `%b` that `f.aontu` writes reads `f.aontu`'s own `%b`, and a `%b`
  in the including file is another name. The same holds under a nested
  key, as a list's element and in a spread's template, where each
  member reads the file's names.

A name the including file declares beside a splice,
`s: { %A = 5, @"./f.aontu" }`, is the including file's and stands below
its root: it is refused as any nested declaration is. Only the file's
names land, from each file a map splices.

A `$` path in a declaration's body reads the root of its file where the
file landed, so a file included at two keys holds two bodies. In a
spread's template the body is read at each member, as a `$` path in the
file's own text is: the member is the file's root there. Write a
declaration whose body reads `$.k` in `body.aontu`:

<!-- test: scenario template-body -->
<!-- test: file body.aontu -->
```aontu
%B = $.k
v: %B
```

and include it as a spread's template in `main.aontu`, with two members:

<!-- test: file main.aontu -->
<!-- fmt: keep the template and its members as separate statements -->
```aontu
t: { &: @"./body.aontu" }
t: { m: { k: 1 }, n: { k: 2 } }
```

<!-- test: run -->
```sh
$ aontu main.aontu
{
  "t": {
    "m": {
      "k": 1,
      "v": 1
    },
    "n": {
      "k": 2,
      "v": 2
    }
  }
}
```

A member that lacks `k` is refused with `no_path` at that member's
`v`, framed at the `$.k` in `body.aontu`.

A declaration nothing uses is read at each member too, as a use would
read it, and adds no field. With `%U = $.zz` and `k: 1` in the
template's file, a member that lacks `zz` is refused with `no_path` at
`%U` below that member, such as `$.t.n.%U`, and a template with no
members raises nothing. A generator's template, as in
`each(d, _ & @"./u.aontu")`, reads it at each element. Under a key, or
in the entry document, such a body is read once, where the file lands.

**A declaration may also prefix a value**, and written that way it is
accepted wherever it sits. `%name = ` in front of any value, to the
right of a colon or as a list element, declares the name for the
document and leaves the value alone:

```aontu
x: %a = 1
y: %a
```

```json
{ "x": 1, "y": 1 }
```

This is what a key declaration cannot do, and the reason both forms
exist. A key leaves a field behind: `%a: 1` names the value and emits
`a` beside it. A prefix leaves the document as it was, so a shape can
be named exactly where it is used without a key appearing to say so.
The value stays where it was written and at its own path, so `x` above
is still `1`, and nothing else is added. Its path is the key's after a
colon, and the element's in a list. An elided value is refused at that
path, framed where the value was due: `a: %t =` at `$.a`, and
`a: [%t =]` at `$.a.0`. A refusal inside the value is framed at the
value, not at the name, so `a: %t = $.zz` is refused with `no_path`
framed at the `$.zz`. Either form binds the name for
the file rather than for the place it sits, so either resolves from
anywhere, and two declarations of one name unify whichever form each
was written in and wherever each sat.


**A name belongs to the file that declares it.** An include carries a
file's *values* across the boundary and never its names, in either
direction: an included file cannot see a name the including file
declared, the including file cannot see a name the included file
declared, and two files that declare one name hold two names that never
meet. A reference resolves where it
was written rather than where it lands, so a spread template written in
one file still names its own file's declaration when it is instantiated
against another file's data.

The definition reads each name a file declares, and each name the file
uses, under a name of that file's own, by `Decls.ofSource` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean), and rows from ls0
on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both
engines to it. A name a file declares reads its loads from that file's
directory, and a file the document never loads adds no names.

A name crosses where both files say so, and nowhere else: the declaring
file publishes it with [`export`](#publishing-a-name-export), and the
using file asks for it by name with [the
destructure](#taking-a-name-the-destructure).

**The `%` is part of the name.** A quoted `"%a"` is an ordinary key or
string, and a `%` anywhere but on an alias name is refused like any
other stray punctuation (`b: 50%` is `[aontu/bare_punct]`; write
`"50%"`):

```aontu
a: "%foo"
b: "50%"
```

```json
{ "a": "%foo", "b": "50%" }
```

An alias resolves exactly the way a path reference does, which is where
its properties come from rather than from rules of its own:

- **Order is irrelevant**: a use may precede its declaration.
- **An alias may name another alias**, and a cycle is refused. So is a
  cycle that runs through the document (`%a = $.x` with `x: %a`), because
  there is one reference graph, not two.
- **Two declarations of one name unify**, exactly as two statements for
  one key do: `%n = 1` with `%n = integer` is `1`, and `%n = 1` with
  `%n = 2` is a conflict.
- **A use of an undeclared name is refused**, naming the name.

**Expansion is bounded by size.** A name built from other aliases
expands to the product of what they hold, so a file that fits on a
screen can describe a document that does not fit in memory: twenty
declarations of the shape
`%a20 = [%a19, %a19]` reach a million nodes. The expanded size is
counted before evaluation and refused over `trust.budget.alias` with the
code `alias_budget`. Expansion always terminates, whatever the budget,
because an alias takes no parameters, a cycle is refused, and a file
declares finitely many names: the bound is about size alone, so raising
it is the repair where the document is meant and the machine can hold
the result.

Aliases are not passed to generated children: a spread template sees the
*expansion*, so children are constrained by the value and acquire no
name.

```aontu
%row = { kind:string id:integer }

table: { &: %row a: { kind:user id:1 } b: { kind:user id:2 } }
```

```json
{ "table": { "a": { "kind": "user", "id": 1 },
             "b": { "kind": "user", "id": 2 } } }
```

An alias is a declaration of `Decls` in [`spec/Aontu/Names.lean`](../spec/Aontu/Names.lean), and a document reads under its declarations by `Decls.readR` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean); a name with no declaration refuses every value, which `Vet` reports as an `error`.

### What a finding says about a name

A value that arrives through a name has two places: where the source
writes it, and where the document asks for it. A finding names both. The
frames give the value, what it met, and the reference that carried it:

<!-- test: skip an abridged finding; its two frames are pinned by alias.tsv's alias-finding-names-the-use and alias-finding-marks-the-use -->
```sh
$ aontu conflict.aontu
[aontu/scalar_value]: Cannot unify values at path $.a
...
 Cannot unify value: 1 with value: 2
  --> conflict.aontu:1:6
  1 | %p = 1
           ^ value was: 1

 Value arrived through %p
  --> conflict.aontu:2:4
  2 | a: %p
         ^ used %p here
```

A value that arrives by an ordinary path reference has no name to blame,
so a finding adds no such frame.

### The shorthand: `{ %a %b }`

In value position a set of names stands for the map that binds each one
under its own name: `{ %a %b }` is `{ a: %a, b: %b }`, key without the
sigil and value with it.

<!-- test: scenario alias-shorthand -->
```aontu
%kind = "user"
%limit = 10

defaults: { %kind %limit }
```

```json
{"defaults":{"kind":"user","limit":10}}
```

The sigil is what makes the sugar unambiguous, so `{ a, b }` stays the
parse error it has always been, and a set may still separate its names
with commas. The definition reads the set as the map it stands for, and
rows from sh0 on of [`test/spec/def-alias.tsv`](../test/spec/def-alias.tsv)
hold both engines to reading it so. Canon expands the shorthand, so a document written short and the
same document written long are one `aon1-` digest, which is what makes
this sugar rather than a second way to say something else.

A rename needs no shorthand, because `a: %b` already spells it.

### Publishing a name: `export`

`export({ %a, %b })` declares which of a file's names another file may
take. It is a declaration and not a value, so a file generates the same
document with it as without it:

```aontu
%port = integer & min(1) & max(65535)

export({ %port })

listen: %port
listen: 8080
```

```json
{ "listen": 8080 }
```

It takes a set of alias names and nothing else. Every other argument is
refused with `export_arg`: `export({ port })` names a key, which already
crosses the boundary as a value; `export(%port)` names an alias but not
a set; and `export({%})` is the wildcard, which belongs on the taking
side. A name a file declares and does not export stays that file's own.

### Taking a name: the destructure

`{ %a } = @"./f.aontu"` places `f.aontu`'s values exactly as `@"./f.aontu"`
places them, and also binds `%a` in the taking file's scope. There is no
`import` verb: the include already crosses the boundary for values, and
the pattern on its left crosses it for names. Write the publishing file
as `types.aontu`:

<!-- test: scenario alias-destructure -->
<!-- test: file types.aontu -->
```aontu
%uint8 = integer & min(0) & max(255)

export({ %uint8 })

defaults: retries: 3
```

and take its name from `main.aontu`:

<!-- test: file main.aontu -->
```aontu
{ %uint8 } = @"./types.aontu"

level: %uint8
level: 200
```

<!-- test: run -->
```sh
$ aontu -c main.aontu
{"defaults":{"retries":3},"level":200}
```

The file's values arrive whether or not a name is asked for, which is
what makes the pattern additive rather than a filter.

`{%}` takes every name the other file exports, and only those: the
publishing file chose the set. Asking for a name that file does not
export is refused with `import_not_exported`, which names the name; the
destructure asked, so the refusal stands whether or not anything goes on
to use the name. A name that arrives this way meets a local declaration
of the same name rather than replacing it, exactly as two declarations
in one file meet.

**A file publishes what it declares.** A name that merely arrived in a
file through an include belongs to the file that wrote it, so exporting
it publishes nothing, and a destructure that asks for it is refused with
`import_not_exported`: publishing someone else's private name isn't a
file's to do.

**Rename what you take with `%local: %remote`.** Both sides carry the
sigil, because both are names; the left is what this file calls it and
the right is what the other file publishes. Two files publishing one
name is the case it answers, and nothing else does.

**A destructure takes only from a load.** Over anything else, a map
written in place, a number or a name, it has no file behind it to
publish a name, so both engines refuse it with `import_not_exported`
too. The definition reads it as a call the reading can't make, which no
verdict lets stand (`Val.illFormed` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean)), and rows from
ds0 on of [`test/spec/def-alias.tsv`](../test/spec/def-alias.tsv) hold
both engines to it.

**A destructure can't stand as a list element.** Written as one,
`a: [{ %uint8 } = @"./types.aontu"]`, it stands below the root, and
both engines refuse it with `alias_not_toplevel` at its head. Put it
under a key instead.

**A destructure may also sit under a key.** The values land where the
head stands and the names it binds are the file's, so a file can be
mounted at a path and still be taken from. Both forms read the same
`types.aontu`:

<!-- test: scenario alias-destructure-more -->
<!-- test: file types.aontu -->
```aontu
%uint8 = integer & min(0) & max(255)

export({ %uint8 })

defaults: retries: 3
```

`rename.aontu` takes `%uint8` under a name of its own:

<!-- test: file rename.aontu -->
```aontu
{ %port: %uint8 } = @"./types.aontu"

listen: %port
listen: 200
```

<!-- test: run -->
```sh
$ aontu -c rename.aontu
{"defaults":{"retries":3},"listen":200}
```

and `mount.aontu` puts the same file's values under `svc`:

<!-- test: file mount.aontu -->
```aontu
svc: { %uint8 } = @"./types.aontu"

level: %uint8
level: 200
```

<!-- test: run -->
```sh
$ aontu -c mount.aontu
{"level":200,"svc":{"defaults":{"retries":3}}}
```

**A body may hold one too.** A destructure in a declaration's body,
`%B = { inner: { %uint8 } = @"./types.aontu" }`, binds its names for
the document whether or not anything uses `%B`, and lands the file's
values wherever the body lands.

The other file's own declarations come up to the taking file's root
with its values, so a file that uses the name it publishes can be
mounted under a key.

**A file that holds a head may itself land under a key.** With
`lib.aontu` declaring and exporting `%A = integer` beside `k: 0`, and
`c.aontu` writing `{ %A } = @"./lib.aontu"`, `x: %A` and `x: 5`, the
document `a: @"./c.aontu"` is `{"a": {"k": 0, "x": 5}}`: the head binds
`%A` in `c.aontu` where that file landed, as it does at the top. Both
engines refuse a head that asks for a name its file doesn't export with
`import_not_exported`, framed at the head in the file that writes it.

**A wrapped root still publishes.** `open(...)` and `copy(...)` hold the
document as their one argument, so such a file publishes what its map
declares. One limit: the wrapper's argument may not use the name the file
publishes, because the declaration rises to the taking file's root,
out of the argument's reach. That include fails with `conjunct`.

`export` does not rename: a file publishes what it has, and the taking
file renames what it takes, so `export({ %a: %b })` is refused with
`export_arg`.

The definition reads each name a file publishes, by `Decls.ofSource`,
and each name a destructure takes, by `Decls.takeBinds`, both in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean). A name that a
destructure asks for and its file doesn't publish makes the document an
error there too (`Decls.takesLeft`), as does one that a body asks for,
even where nothing uses the body. Rows from lx0 on, and from lb0 on for
a destructure in a body, of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to these readings.

## The language version: `%aontu`

A file states which version of the language it uses by declaring
`%aontu`, a map whose `version` names a major and a minor release, as
`%aontu = { version: "0.77" }` does. The example writes that map in
the layout `aontu fmt` gives a map of one field:

```aontu
%aontu = version: "0.77"
port: 8080
```

```json
{ "port": 8080 }
```

### What a file states

The engine reads each file's `%aontu` as the file wrote it, before
anything evaluates. It reads the entry and every file the entry
includes, each by its own declaration, wherever the file lands. A
version names the language of its own file, and says nothing about a
file it includes or a file that includes it.

Otherwise `%aontu` is an ordinary declaration. It isn't part of the
document or its hash, and a reference `%aontu` reads the map. The
engine ignores fields other than `version`, so
`%aontu = { version: "0.77", owner: "infra" }` states 0.77.

### The baseline

0.77 is the first release that reads `%aontu`, and its language is the
baseline: a file that states no version, or a version older than 0.77,
reads as 0.77. No form has changed its meaning since 0.77, so the
engine reads a file of any version up to its own as its own language.

### A newer file is refused

The engine refuses a file whose version is newer than its own with
`version_newer`, at the version string, and the message names both
versions. Nothing in the file evaluates, and an included file that
states a newer version refuses the document that includes it.

### The codes

The three codes are of class `parse`. The engine raises the first two
as it reads a file, so nothing in the file evaluates, and
`aontu upgrade` raises the third:

| code | the file |
|---|---|
| `version_newer` | states a version newer than the engine's |
| `version_form` | declares a `%aontu` that doesn't take the form `{ version: "x.y" }`: a body that isn't a map written in the file, a map with no `version`, or a version that isn't a string naming a major and a minor release. A full release such as `"0.77.3"` takes it too, with a hint to write `"0.77"` |
| `version_place` | reaches `aontu upgrade` with a top level that isn't a map, which can hold no declaration |

### Upgrading a file: `aontu upgrade`

`aontu upgrade` brings a file to the engine's language. It gives each
`%aontu` the file declares the engine's version, and keeps the map's
other fields. A file that declares none gets
`%aontu = version: "0.77"`, on a line of its own after the comments
that open the file, or as the first entry of a file that's one map in
braces. Nothing else in the file changes, so a file in the agreed form
stays in it, unless a longer version carries a map written on one line
past 80 columns. Write `service.aontu`:

<!-- test: scenario upgrade -->
<!-- test: file service.aontu -->
```aontu
# The web service, as deployed.

port: 8080
```

<!-- test: run -->
```sh
$ aontu upgrade service.aontu
# The web service, as deployed.
%aontu = version: "0.77"

port: 8080
```

A comment that runs into an entry, with no blank line after it, is the
entry's comment, and the declaration goes before it. The command leaves
a file that states the engine's version unchanged. It reads the file
it's given and no other: it follows no include, since each file states
its own version.

It refuses a file the engine refuses: a newer one, a malformed
declaration, and one that doesn't parse. It also refuses a file whose
top level isn't a map, as `version_place`, since a declaration would
change what the file holds. It writes nothing on a refusal. Write
`list.aontu`:

<!-- test: file list.aontu -->
```aontu
[1 2]
```

<!-- test: run -->
```sh
$ aontu upgrade list.aontu
aontu: list.aontu was not upgraded
$: version_place [parse]
  the top level of this file is not a map, so %aontu cannot be declared in it
$ echo $?
4
```

The options, `--write`, `--list`, `--check` and `--diff`, and the
exit codes are in [`aontu upgrade`](reference-api.md#aontu-upgrade).

## The `+` operator and grouping

`+` adds numbers and concatenates strings; it chains left-to-right.
Parentheses group sub-expressions and a leading unary `+` is allowed.

```aontu
a: 1 + 2
b: 1 + 2 + 3
c: 1.5 + 2
d: p + q
e: p + q + r
f: (1 + 2)
g: ( + 3 + 4)
h: i: j: 10 + 5
```

```json
{"a":3,"b":6,"c":3.5,"d":"pq","e":"pqr","f":3,"g":7,"h":{"i":{"j":15}}}
```

**Result kind: the exact ladder.** `+` never introduces a kind
narrower than its operands, and it never demotes. The three exact
leaves form a ladder,

```
integer  <  biginteger  <  bigdecimal
```

and a sum of exact operands takes the **widest** leaf present and is
computed exactly. `float` is not on that ladder: it keeps its classic
contagion with `integer` alone.

```
x:1+2                 → integer 3      canon {"x":3}
x:1+2.0               → float 3        canon {"x":3.0}
x:1.5+1.5             → float 3        canon {"x":3.0}
x:1+0d2               → biginteger 3   canon {"x":0d3}
x:0d2+0d3             → biginteger 5   canon {"x":0d5}
x:1+0d0.5             → bigdecimal 1.5 canon {"x":0d1.5}
x:0d2+0d0.5           → bigdecimal 2.5 canon {"x":0d2.5}
x:(1+2) & integer     → {"x":3}
x:(1.5+1.5) & integer → error          (the sum is float kind)
x:(1+0d2) & integer   → error          (the sum is a biginteger)
```

The widest operand anywhere in a chain decides, whichever end it
arrives at: `x:1+2+0d3` → `0d6`. A `*`-preferred operand contributes
its preferred value's kind, and so does a choice whose arms all hold
one value: `x:(*1|1)+1` is `2`. Results never demote, so a biginteger sum
that would fit an `integer` stays a biginteger, and an integral
bigdecimal sum stays a bigdecimal: `x:(0d0.5+0d0.5)&0d1.0` is
`0d1.0`, while `& 0d1` is a conflict.

**Exact arithmetic is exact.** Adding bigdecimals aligns the scales
and adds; nothing is rounded and no precision context is consulted, so
the answers are the ones decimal arithmetic gives on paper:

```
x:0d0.1+0d0.2          → {"x":0d0.3}    (binary64: 0.30000000000000004)
x:0d0.1+0d0.2+0d0.3    → {"x":0d0.6}    (binary64: 0.6000000000000001)
x:0d1.23+0d4.567       → {"x":0d5.797}
```

The same sums, run through the CLI:

<!-- test: scenario exact-sums -->
<!-- test: run -->
```sh
$ echo 'x: 0d0.1 + 0d0.2' | aontu
{
  "x": 0.3
}
$ echo 'x: 0d0.1 + 0d0.2 + 0d0.3' | aontu
{
  "x": 0.6
}
```

A sum too wide to hold is refused, never approximated: see
[the exactness budget](#the-exactness-budget).

**Float and exact never mix.** An exact value never silently becomes a
binary float, in either operand order. There is no promotion for this
pair; it is a hard error.

```
x:1.0+0d2   → error   (a float and a biginteger cannot mix)
x:0d0.5+1.0 → error   (the same refusal, operands the other way round)
```

Parentheses only decide *where* the refusal happens: `x:(1+0d2)+1.0`
and `x:(1+2.0)+0d3` both fail.

**Integer sums are exact too.** `integer + integer` is computed
exactly, and the answer must then satisfy the same storage contract
its operands did: integral, inside the int64 window, *and* exactly
representable as a double. A sum that fails any of the three is a
located error naming the `0d` escape, rather than a rounded value:

```
x:4503599627370496+4503599627370496 → {"x":9007199254740992}   (2^53)
x:9007199254740992+2                → {"x":9007199254740994}
x:9007199254740992+1                → error: … not exactly representable
x:9007199254740992+0d1              → {"x":0d9007199254740993}  (the escape)
x:4611686018427387904+4611686018427387904 → error (2^63, past int64)
```

**String concatenation renders digits, not kinds.** A `+` with a
string operand concatenates, and the numeric side contributes its
plain digits with **no `0d` marker**: the marker is canon decoration,
and it never leaks into a string.

```aontu
a: q + 0d5
b: q + 0d0.1
c: 0d5 + q
d: q + 0d1e3
e: q + 0d1000
```

```json
{"a":"q5","b":"q0.1","c":"5q","d":"q1000.0","e":"q1000"}
```

The digits are the value's own rendering minus the marker, so the
integral bigdecimal at `d` keeps its one decimal place while the
biginteger at `e` does not. The plain family is unchanged and still
coerces with JavaScript rules, which drop a trailing `.0`:
`x:a+1.0` → `"a1"`, not `"a1.0"`.

**Two lists concatenate.** A `+` whose operands are both lists answers
one list: the left's elements, then the right's, each cloned into its
new index. An empty operand contributes nothing. This is how a
document assembles a list from a written head and a computed tail:

```aontu
a: [1] + [2]
b: [] + [2]
c: ["x"] + each(["y"], _)
```

```json
{"a":[1,2],"b":[2],"c":["x","y"]}
```

A list with a scalar is not a sum: in either order it stays an
unresolved `+` and does not generate (`mapval_no_gen` at the field).

**A `+` over a refused operand is that refusal.** The document reports
it once, with the code and the place of the operand, so
`x: 1 + $nosuch` answers `unknown_var` and `x: 1 + 50%` answers
`bare_punct`. A written `nil` is no refusal, and `1 + nil` does not
generate (`mapval_no_gen`).

**A path into a `+` that waits names nothing.** A `+` that waits
supplies no member and no element, whatever its operands are, so a path
that reads a step into one is the schema's error (`no_path`), even where
the data would make the sum, since a path's steps come from the schema.
A path to the `+`'s own place waits with it:

```
x:{a:1}+{d:2}  y:$.x.d       → error       (no sum supplies d)
x:{a:1}+{d:2}  y:$.x         → incomplete  (y waits with x)
k:any  x:$.k+[1]  y:$.x.0    → error       (whatever list the data gives k)
```

Inside a `match` whose result the data decides, that result may supply
any step until the data takes it, and once the data takes such a `+`,
the path is the data's error.

**A sum of an absence is absent.** `maybe()` travels through `+` the
way it travels through a call, on either side and whatever the other
operand is, so an optional tail needs no guard:

<!-- test: run -->
```sh
$ echo 'a: 1  b: [1] + maybe($.gone)  c: "x" + maybe($.gone)' | aontu
{
  "a": 1
}
```

See [Optional input: `maybe`](#optional-input-maybe).

Unary `-` negates a numeric operand exactly. It binds tighter than
`+`, `&` and `|` (`-1 & integer` is `(-1) & integer`) and, like `+`,
never narrows the kind and never yields `-0`.

The definition holds `+` as the call `plus`, which `callTerm` and `plusOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) make from the operands' normal forms. Each operand reads through its riders first, then by value, `Val.oneValue`: a term whose arms all hold one value is that value, whatever their ranks and whoever wrote them, and the parent type a lone preference stands for is no arm. Rulings 99 and 113 say so. A lone `*x` then reads as `x`, whatever a meet has narrowed its parent type to, and so does the one preferred arm a meet leaves of a choice: `((*1 | string) & integer) + 1` is `2`. Several defaults of one value read the same way, met or written: `(*1 & *1) + 1`, `(*1 & **1) + 1` and `(*1 | 1) + 1` are each `2`. Arms that differ are a choice still, so `(*1 | integer) + 1` waits, and so does `(**2 & *1) + 1`. A choice the meet or a dead arm settles to one arm reads as that arm, `Decls.argArm`, as it does for every call that reads a value. Two numbers add by `add`'s rules, `Number.binary` in [`spec/Aontu/Arith.lean`](../spec/Aontu/Arith.lean), and a sum no leaf holds is `nil`, an error. A string beside a scalar joins the two texts, a number written as `Number.text` writes it, and an address is the text that spells it, `Val.plusOperand`, so `path($.a) + "/n"` is `"$.a/n"`, where an address met with a string constraint is a meet, which has none, so `(path($.a) & len(3)) + "/n"` waits, as in both engines. Two lists concatenate, `plusOf_lists` and `plusOf_nil_list`, and a list beside a scalar is no sum, `plusOf_list_lit`. Any other pair of operands leaves the `+` waiting: it generates nothing and refuses nothing, so `vet` reads the document as incomplete, and a literal meets it as a pair, `Val.callAt` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean). A path reads no step into a `+` that waits, `Val.atW` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean), so one that tries names nothing, but past a `match` that waits, where a call may supply any step, `Val.suppliesU`. A sum of an absence waits on `maybe`, which the definition lacks.

## Functions

aontu provides a fixed set of built-in functions. There are no
user-defined functions. This alphabetical index lists every built-in;
the links lead to its detailed behaviour and examples.

The argument modes describe how a call uses its arguments: `template`
is instantiated for a selected value, `trial` supplies a condition,
`projector` names a field or index, `capture` preserves a path's spelling,
and `text` supplies literal text. An unmarked argument supplies a value.

A call reads an argument it computes with or checks against by value: a
number, a text, a bound, a size, a count, a key, a pattern, a format, a
projector, a direction, a message, a relation's name, and a component's
spec and the text among its children. A default is its value, and so is
any term whose arms all hold one value, whether a document writes it or
a meet leaves it, so over `p: *2`, `min($.p)` is `min(2)` and
`range($.p)` is `[0, 1]`, and over `k: *"n"`,
`sort($.xs, $.k)` sorts by `n`. A choice whose arms differ holds no one
value, and the call refuses it: `len(*2 | integer)` is an error. Only
`+` and `join` wait instead, for data to make the choice. A `trial` and
a `capture` stay as written, and a call reads a `template` by value once
it's instantiated, so `pack` reads each instance of its key by value.
A component holds the string its spec reads: `file(*"a.txt")` names its
file `a.txt`, and met with `{props: {name: "b.txt"}}` it's an error. A
default in a map spec, `file({name: *"a.txt"})`, gives way to another
name as any default does.

For collection operations, compare [pack and each](#generating-children-pack-and-each),
[the `_ & …` idiom](#the-_---idiom-construction-and-bound), [filter and
match](#selecting-filter-and-match), [pick](#projecting-fields-pick),
[at](#the-member-at-a-key-at), [index](#a-position-as-an-integer-index),
[range](#a-loop-driven-by-a-number-range), and [emit](#transforming-emit).
`pack` and `each` construct collections; `filter` selects members;
`pick` projects a field; `at` reads one member; `index` reads a member's
position; `range` makes a list of positions; `emit` applies a rule table
and flattens its output.

### `abnf(g: string) : string`

Compile an RFC 5234 ABNF grammar and answer its source, so a parser is an ordinary string. A grammar that does not compile is refused here, once, rather than at every site that parses with it. See [grammars](#grammars-abnf-and-parse).

Example: `G: abnf("v = 1*DIGIT")`

### `above(n: number|string|semver|date|time|datetime|duration|uuid|uri|ipv4|ipv6|email|bytes) : constraint`

Constrain a numeric or string value, or a value of a [scalar type](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes), to be strictly greater than a bound. See [bounds](#the-constraint-algebra).

Example: `integer & above(0)`

### `acyclic() : constraint`

Require the edges of a declared relation to contain no cycle. See [declared relations](#declared-relations).

Example: `relate() & acyclic()`

### `add(a: number, b: number) : number`

Add two numbers under the [number-tower rules](#arithmetic-add-sub-mul-div-mod-rem).

Example: `add(2, 3)` → `5`

### `apply(v: any, template f: any) : any`

The one instance `each([v], f)` would make, standing where the call stands: `f` with each hole that no generator or `apply` inside it binds standing for `v`. See [form](#apply-one-instance).

Example: `apply("hello", upper(_))` → `"HELLO"`

### `at(d: map|list, ...k: string|integer) : any`

Read the member of a map at a key, or of a list at a position, as a path step reads it; more keys step further, and a negative position counts from the end of a list. See [the member at a key](#the-member-at-a-key-at).

Example: `at([a, b, c], -1)` → `"c"`

### `below(n: number|string|semver|date|time|datetime|duration|uuid|uri|ipv4|ipv6|email|bytes) : constraint`

Constrain a numeric or string value, or a value of a [scalar type](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes), to be strictly less than a bound. See [bounds](#the-constraint-algebra).

Example: `integer & below(10)`

### `bytes(s?: string|bytes, name?: string) : bytes`

Read the text `s` as a `bytes` value, in base64 or in the encoding `name` gives: `"base64"`, `"base64url"` or `"hex"`. With no argument, the `bytes` **kind**. See [Bytes](#bytes-bytes).

Example: `v: bytes("68656c6c6f", "hex")` generates `"aGVsbG8="`, and `v: bytes` is the kind

### `close(m?: any) : any`

Seal a map/list against extra keys, at every depth beneath it. With
no argument, seal whatever map or list it meets: `close() & {}` is a
closed empty map. In a name's body it seals what the name meets where
it's used: with `%Y = close() & {b:1}`, `%Y & {c:1}` is `{b:1,c:1}`,
closed to a third key.

Example: see [closed values](#closed-values-close--open)

### `contains(trial c: any, n?: number|constraint) : constraint`

Admit a list or map whose members the trial schema `c` admits a number
of times the count `n` admits, at least one where `n` is not written.
See [`contains`](#band-b-contains).

Example: `contains(number, 2) & [1, "x", 2]` → `[1, "x", 2]`

### `content(spec: string|map) : map`

A text node of the [component tree](#generation): a span of target
text, added with no newline of its own, which is the whole difference
from `line`. A bare string fills `src`, and an empty span is a value
rather than a mistake.

Example: `content("export const N = 1\n")`

### `copy(v: any) : any`

Deep copy of a value or referenced node. It clears the `type` and
`hide` marks and any seal, at every depth, in a choice and a default
too, of any argument, a literal's as a reference's, so the copy is
visible and open. So `copy(close(v))` is `copy(v)` for any `v`, a map or
a list with a template too, wherever the copy is written: the seal that
[`close()`](#closed-values-close--open) puts on a template is lifted with
the rest. What `open()` holds stays held in the copy, and a seal written
in a spread's template still closes each member that the template
reaches. A call in
the argument reads its own arguments as it does outside a copy, and what
it makes is copied. The definition holds it (`callTerm` in
`spec/Aontu/Verdict.lean`), rows cp0 on of `test/spec/def-path.tsv`, and
rows `copy-opens-*` and `copy-keeps-*` of `test/spec/seal.tsv` hold both
engines to what a copy does with a template.

Example: `copy({a:1,b:2})`→`{a:1,b:2}`; `copy($.x)`

### `copyfiles(spec: string|map) : map`

A copy node of the [component tree](#generation): files copied
verbatim from `from` into the output. Named `copyfiles` because `copy`
already copies a VALUE.

Example: `copyfiles("assets")`

### `date(s?: string|date) : date`

Read the text `s` as a `date` value, an RFC 3339 `full-date`. With no argument, the `date` **kind**. See [Calendar dates](#calendar-dates-date).

Example: `v: date("2024-02-29")` generates `"2024-02-29"`, and `v: date` is the kind

### `datetime(s?: string|datetime) : datetime`

Read the text `s` as a `datetime` value, an RFC 3339 `date-time`, which is the instant it names, written in UTC. With no argument, the `datetime` **kind**. See [Instants](#instants-datetime).

Example: `v: datetime("2026-03-01T09:00:00+01:00")` generates `"2026-03-01T08:00:00Z"`

### `decode(t: string, name: string) : string`

Read a string back out of a named encoding: the bytes the text spells, read as UTF-8. Text the encoding does not write is refused. See [encodings](#encodings-encode-and-decode).

Example: `decode("aGVsbG8=", base64)` → `"hello"`

### `deprecate(v: any, r?: map) : any`

Mark `x` deprecated; unifies exactly as `x`, and the record `m` (`{msg?, use?, since?}`, all strings; `use` is a path spelled as a string) rides the result through meets, reference clones and spread applications. Two records on one value meet as their union, as [`meta()`](#annotations-meta)'s do, and a field holding several values reads as them joined with `; `. Canon renders the call back; generation is unchanged. The point-of-use surfaces: a vet `deprecated` warning, the LSP Deprecated tag, and `aontu breaking --allow-deprecated-removal`.

Example: `port: deprecate(*8080|integer, {msg:"renamed", use:"$.listen", since:"2.0.0"})`

### `div(a: number, b: number) : number`

Divide two numbers; integer division truncates towards zero. See [arithmetic and refusals](#arithmetic-add-sub-mul-div-mod-rem).

Example: `div(7, 2)` → `3`

### `duration(s?: string|duration) : duration`

Read the text `s` as a `duration` value, an RFC 3339 `duration`, which is a number of months and a number of seconds. With no argument, the `duration` **kind**. See [Lengths of time](#lengths-of-time-duration).

Example: `v: duration("PT36H")` generates `"P1DT12H"`

### `each(d: map|list, template t: any) : list`

Construct one list element per source child by instantiating a template with `_` bound to that child. See [form](#each-the-order-preserving-map).

Example: `each([a, b], upper(_))` → `["A", "B"]`

### `email(s?: string|email) : email`

Read the text `s` as an `email` value, a mailbox by RFC 5321, whose domain is written in lower case. With no argument, the `email` **kind**. See [Mailboxes](#mailboxes-email).

Example: `v: email("Joe@EXAMPLE.com")` generates `"Joe@example.com"`

### `emit(s: map|list, template t: map|list) : list`

One flat list of pieces from a selection and a rule table: for each node, the first template whose `match` it already satisfies, its `body` instantiated at that node. See [Transforming](#transforming-emit).

Example: `lines: emit($.services, {match:{pin:string}, body:[.pin]})`

### `empty() : constraint`

Admit the empty string. `string` means a **non-empty** string, and
`string & empty()` every string; it only unifies with strings. See [The
empty string](#the-empty-string-empty).

Example: `string & empty() & ""`→`""`; `string & ""`→ error

### `encode(s: string|bytes, name: string) : string`

Write a string as text in a named encoding, from its UTF-8 bytes, or a `bytes` value from its bytes: `base64`, `base64url` or `hex`. See [encodings](#encodings-encode-and-decode).

Example: `encode("hello", base64)` → `"aGVsbG8="`

### `esc(s: string, variant?: string) : string`

Escape a string using a named convention; the default is JSON-style double-quoted text. See [escaping](#escs-variant-and-uscs-variant).

Example: `esc("<a>", xml)`

### `file(spec: string|map, children?: list) : map`

A file node of the [component tree](#generation), named by `name` and
holding content, lines, fragments, injections, and copies: one file of
the output. Wherever `line` is admitted a bare string stands for it,
which is what a template body line becomes.

Example: `file("index.ts", ["export {}\n"])`

### `filter(d: map|list, trial c: any) : map|list`

The children of `d` that ALREADY satisfy `c`: the meet with `c` changes nothing. Keys kept for a map, order for a list; the rest are dropped, not refused. See [Selecting](#selecting-filter-and-match).

Example: `debugged: filter($.services, {debug:true})`

### `folder(spec: string|map, children?: list) : map`

A folder node of the [component tree](#generation), named by `name`
and holding folders, files, and copies: one directory of the output.

Example: `folder("src", [file("index.ts")])`

### `format(text g: string) : constraint`

Constrain a string to an ABNF grammar, or to a JSON Schema format by
name. See [formats](#formats-format).

Example: `format("date") & "2024-02-29"`

### `fragment(spec: string|map, children?: list) : map`

A fragment node of the [component tree](#generation): a file read from
`from`, reaching the output with its `<[SLOT]>` markers filled by the
slots beneath it.

Example: `fragment("head.ts", [slot("body")])`

### `gen(spec: string|map) : annotation`

Say how the value this meets is written where the document is generated. The record `spec` rides the value, and only generation reads it. A string is the record's `form`, and `custom` is an expression that writes the output. See [Output options](#output-options-gen).

Example: `price: 3.14159 & gen({ significant:2 })` generates `3.1`; `link: path($.a.b) & gen("key")` generates `"b"`; `name: "ada" & gen({ custom:upper(_) })` generates `"ADA"`

### `greatest(d: map|list) : number|semver|date|time|datetime|duration|uuid|uri|ipv4|ipv6|email|bytes`

Return the greatest numeric member, preserving its kind, or the greatest of a collection of values of one [scalar type](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes). An empty collection is refused. See [aggregates](#aggregating-sum-least-greatest).

Example: `greatest([2, 7, 4])` → `7`

### `hide(v: any) : any`

Mark `x` as hidden.

Example: `hide(world) & string`→`"world"`

### `ident(v: any, r: map) : any`

Declare an alias's value `v` with the identity `r`: the identifier, anchor, dynamic anchor and `$defs` key a JSON Schema gave it. Only an alias declaration carries it, and a reference copies the value without it. See [Identity](#identity-ident).

Example: `%item = ident(integer, {id: "https://example.com/item.json"})`

### `index(up?: integer|biginteger) : integer`

What `key(up)` answers, as an integer, where the level it names is a position in a list. `up` counts as `key`'s does. `index` refuses a map's key, or a level past the top of the path, as `index_not_position`. See [a position as an integer](#a-position-as-an-integer-index).

Example: at `a:[x [y z]]`, for `z`: `index(0)`→`1`, `index()`→`1`, `index(2)`→error

### `inject(spec: string|map, children?: list) : map`

An injection node of the [component tree](#generation): a body written
between markers in an output file that already exists.

Example: `inject("routes", [line("app.use(r)")])`

### `inverse(projector k: string) : constraint`

Require every edge of a declared relation to have a corresponding edge under the named inverse. See [declared relations](#declared-relations).

Example: `relate() & inverse(usedBy)`

### `ipv4(s?: string|ipv4) : ipv4`

Read the text `s` as an `ipv4` value, an IPv4 address in dotted-quad form. With no argument, the `ipv4` **kind**. See [IPv4 addresses](#ipv4-addresses-ipv4).

Example: `v: ipv4("192.0.2.1")` generates `"192.0.2.1"`

### `ipv6(s?: string|ipv6) : ipv6`

Read the text `s` as an `ipv6` value, an IPv6 address, written as RFC 5952 recommends. With no argument, the `ipv6` **kind**. See [IPv6 addresses](#ipv6-addresses-ipv6).

Example: `v: ipv6("2001:DB8:0:0:0:0:0:1")` generates `"2001:db8::1"`

### `join(d: map|list, sep?: string) : string`

Join collection members as text, with an optional separator. See [join](#folding-to-a-string-join).

Example: `join([a, b], ", ")` → `"a, b"`

### `key(up?: integer|biginteger) : string`

The ancestor key `n` levels up (`0` = own key, default `1` = parent). `n` must be an **integer** (`integer` or `biginteger`); anything else is an error. A level beyond the top of the path yields `""`.

Example: at `a:b:c`: `key()`→`"b"`, `key(0)`→`"c"`, `key(2)`→`"a"`, `key(2.0)`→error

A position in a list is a key written in digits, so `key(0)` is `"1"` for `y` in `[x y]`, and [`index`](#a-position-as-an-integer-index) reads it as an integer.

The definition reads `key(n)` by `keyUpAt` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean), at the position `resolveD` carries.

### `keyed(trial p: any, t: any, e?: any) : any`

A short form of the guarded spread: `keyed(p, t, e)` means `match(key(0), p, t, e)`, and `e` is `any` where it is left out. As a spread it holds each member whose key `p` admits to `t`, and every other member to `e`. The canonical form and the hash write the call as `keyed`, with `e` left out where it is `any`, so `keyed(p, t)` and the `match` it means are two canonical forms with two hashes, and `subsume` answers `undecided` for one against the other, since it compares a spread that reads its key by its text. A seal is unchanged: a closed map still refuses a key that only the pattern admits. See [key patterns](#key-patterns-keyed).

Example: `{ &: keyed(re("^env_"), string), env_name: prod }` holds `env_name` to `string`; with `nil` as `e` the map takes no other key

The definition gives its meaning by `Val.keyedCall` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean).

### `least(d: map|list) : number|semver|date|time|datetime|duration|uuid|uri|ipv4|ipv6|email|bytes`

Return the least numeric member, preserving its kind, or the least of a collection of values of one [scalar type](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes). An empty collection is refused. See [aggregates](#aggregating-sum-least-greatest).

Example: `least([2, 7, 4])` → `2`

### `len(n: number|constraint) : constraint`

Constrain a string length, the length of a `bytes` value in bytes, or a collection size. See [`len` semantics](#len-semantics).

Example: `list & len(min(1))`

### `line(spec: string|map) : map`

A text node of the [component tree](#generation): a span of target
text with a newline added, which is the whole difference from
`content`. An empty span is a blank line.

Example: `line("import fs from 'fs'")`; `line("")` is a blank line

### `listitems(spec: map, children?: list) : map`

A repetition node of the [component tree](#generation), over the list
at `item`: its children are written once for each member. The bag is
required and must be a list: a missing one would render nothing,
silently.

Example: `listitems({item: $.rows}, [line("x")])`

### `lower(s: string|number, start?: integer|biginteger, len?: integer|biginteger) : string`

Lowercase a string, or a run of it; **floor** of a number, keeping the argument's kind. The range is `upper`'s; see [`upper`](#uppers-stringnumber-start-integerbiginteger-len-integerbiginteger--string).

Example: `lower(ABC)`→`"abc"`, `lower("FOO",1,-1)`→`"Foo"`, `lower("FOOBAR",-3,-1)`→`"fooBAR"`, `lower(1.9)`→ float `1`

### `match(s: any, ...pr: (trial any, any), dflt?: any) : any`

The result of the first pattern `v` already satisfies; a trailing argument is the default. No match and no default is an error naming the patterns tried.

Example: `size: match($.tier, small, {cpu:1}, {cpu:2})`

### `max(n: number|string|semver|date|time|datetime|duration|uuid|uri|ipv4|ipv6|email|bytes) : constraint`

Constrain a numeric or string value, or a value of a [scalar type](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes), to be at most the bound. See [bounds](#the-constraint-algebra).

Example: `integer & max(10)`

### `maybe(v: any) : any`

The value when it resolves, and **absence** when the only thing wrong is that it is not there. See [Optional input](#optional-input-maybe).

Example: `maybe($.gone)` generates nothing; `maybe($.here)` is `$.here`

### `meta(v: any, ...r: map) : any`

Annotate `v` with the records `r`, each a map of concrete data under any keys; it unifies exactly as `v`, and each record rides the result as `deprecate()`'s does, two records on one value meeting as their union. See [Annotations](#annotations-meta).

Example: `port: meta(*8080|integer, {title: "Port"})`

### `min(n: number|string|semver|date|time|datetime|duration|uuid|uri|ipv4|ipv6|email|bytes) : constraint`

Constrain a numeric or string value, or a value of a [scalar type](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes), to be at least the bound. See [bounds](#the-constraint-algebra).

Example: `integer & min(0)`

### `mod(a: number, b: number) : number`

Compute a modulo whose nonzero result follows the divisor's sign. See [arithmetic](#arithmetic-add-sub-mul-div-mod-rem).

Example: `mod(-7, 3)` → `2`

### `move(v: any) : any`

Resolve reference `p`, dropping unresolved optional keys.

Example: `m:{x?:number,y:Y} n:move($.m)`→`n:{y:"Y"}`

### `mul(a: number, b: number) : number`

Multiply two numbers under the [number-tower rules](#arithmetic-add-sub-mul-div-mod-rem).

Example: `mul(2, 3)` → `6`

### `mulof(n: number) : constraint`

Admit a number that is a whole multiple of `n`, which must be a
positive number. A float is read by the value it shows. See
[constraint atoms](#the-constraint-algebra).

Example: `mulof(0.01) & 19.99` → `19.99`

### `must(trial c: any, text msg: string) : constraint`

Hold the settled value to the admission trial of `c`, with an author-supplied failure message. See [must](#band-b-must).

Example: `must(min(1), "must be positive")`

### `neq(...vals: number|string|semver|date|time|datetime|duration|uuid|uri|ipv4|ipv6|email|bytes) : constraint`

Exclude the listed numeric or string values, or values of a [scalar type](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes). See [constraint atoms](#the-constraint-algebra).

Example: `string & neq("reserved")`

### `nof(n: number|constraint, ...c: (trial any)) : constraint`

Admit a value that a number of the trial schemas `c` admit, a number
the count `n` admits. See [`nof`](#band-b-nof).

Example: `nof(1, string, number) & "x"` → `"x"`

### `nom(name: string, style?: string|list, acronyms?: list) : string|map`

One name in one spelling, or every spelling as a map when no style
is named: `camel`, `dot`, `kebab`, `pascal`, `path`, `snake`,
`text`, `title` and `upper`. An acronym list keeps `id` as `ID`.

Example: `nom("planet_body", pascal)` → `"PlanetBody"`

The definition computes `nom` as `nomOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), and the words of a name and their spellings as `nameWords` and `NameStyle.write` in [`spec/Aontu/Text.lean`](../spec/Aontu/Text.lean). Their case changes the letters `a` to `z` and `A` to `Z` alone.

### `open(m?: any) : any`

Reverse a `close`, at every depth beneath it, in a choice and a default
too, and hold the subtree open against a later `close` from above. With
no argument, unseal whatever map or list it meets: with
`t: close({x:1})`, `open() & $.t & {y:2}` admits `y`. A bare `open()`
written in one meet with a `close` is the error `seal_clash`.

Example: `open(close({x:1})) & {y:2}`→`{x:1,y:2}`

### `outer(up?: integer|biginteger) : any`

Inside a nested generator's template, the member of the generator `up` levels further out than the one `_` is bound by, one when `up` is left out; `outer(0)` is `_`. `up` is a count written as an integer of no sign; anything else is `func_arg`, and a count past the generators around the call is `hole_unbound`. See [the placeholder `_`](#the-placeholder-_).

Example: `each([a], each([x], outer() + _))` → `[["ax"]]`

### `pack(d: map|list, template t: any, template k?: string) : map`

One keyed child per child of `d`, each of them `t` cloned at that destination. Keys are the strings of a list, or the keys of a map, or with `k` the string `k` answers for each member, `_` being the member and `key(0)` its own key. See [Generating children](#generating-children-pack-and-each) and [A key for each child](#a-key-for-each-child).

Example: `deploy: pack($.names, {replicas:*2|integer})`; `byname: pack($.xs, _, at(_, name))`

### `parse(g: string, v?: string) : map|list|constraint`

Parse a string under a grammar and answer what the grammar says it builds: the syntax tree, or the map or list a **value annotation** asks for. With no value, the grammar as a **constraint** on whatever meets it, answering that value unchanged. A failure to parse is a failure to unify. See [grammars](#grammars-abnf-and-parse).

Example: `parse($.G, "12")` → `{rule:"v" src:"12" kids:[...]}`; `*"" | parse($.G)`

### `path(capture p?: path) : path`

**capture** `p` as a path value: the spelling, never the resolution; with no argument, the path **kind**. See [First-class paths](#first-class-paths-pathp).

Example: `dep: path(.auth)` generates `".auth"`; `host: path`

### `pick(d: map|list, projector k: string|integer) : any`

Project one field or index from every collection member into a list. See [pick](#projecting-fields-pick).

Example: `pick([{n:a}, {n:b}], n)` → `["a", "b"]`

### `pref(v: any) : any`

Mark `x` as preferred (same as `*x`).

Example: `pref(1)` canon `*1`; `pref(2),x:3`→`3`

### `project(spec?: string|map, children?: list) : map`

The root node of the [component tree](#generation); its `folder` is
the output directory and is the one prop that is not required.

Example: `project("./build", [folder("src")])`

### `range(n: integer|biginteger) : list`

The list of the integers from `0` up to, and not including, `n`, under the budget `trust.budget.range`. See [a loop driven by a number](#a-loop-driven-by-a-number-range).

Example: `range(3)` → `[0, 1, 2]`

### `re(text p: string) : constraint`

Constrain a string to match a pattern, written in ECMA-262's syntax under the `u` flag and matched by aontu's own engine. See [patterns](#re-and-the-pattern-language).

Example: `string & re("^[a-z]+$")`

### `relate(template t?: any) : constraint`

Declare a field as a relation: its value is a path, or a list or a map of paths, and each is a **link whose address resolves**. `t`, if given, is unified into every target. The field keeps its addresses. See [Checked links](#checked-links-relatet) and [declared relations](#declared-relations).

Example: `dependsOn: relate($.aontu.System.Service) & [path($.services.auth)]`

### `rem(a: number, b: number) : number`

Compute the remainder of truncating division. See [arithmetic](#arithmetic-add-sub-mul-div-mod-rem).

Example: `rem(-7, 3)` → `-1`

### `rep(s: string, text p: string, text sub: string) : string`

Replace every pattern match in a string. See [replacement syntax](#reps-pattern-sub).

Example: `rep("a1b2", "[0-9]", "_")`

### `rest(trial t: any, ...c?: (trial map)) : constraint`

Hold each member that no applying cover evaluates to the trial schema
`t`. A cover is a record of trial schemas `if`, `keys` and `members`.
See [`rest`](#band-b-rest).

Example: `rest(number, {keys: "a"}) & {a: "x", b: 2}` → `{a:"x",b:2}`

### `semver(s?: string|semver) : semver`

Read the text `s` as a `semver` value, by the committed grammar. With no argument, the `semver` **kind**. See [Versions](#versions-semver).

Example: `v: semver("1.2.3")` generates `"1.2.3"`, and `v: semver` is the kind

### `slot(spec: string|map, children?: list) : map`

A slot node of the [component tree](#generation), beneath a fragment:
the body that fills the marker of that name.

Example: `slot("body", [line("return 1")])`

### `sort(d: map|list, projector k?: string|integer, dir?: string) : list`

Order a collection's members into a list, by a projected field or by the members themselves. See [Ordering](#ordering-sort).

Example: `sort([3, 1, 2])` → `[1, 2, 3]`

### `split(s: string, sep: string|constraint) : list`

Split a string using a literal separator or a pattern constraint. See [split](#splits-sep).

Example: `split("a,b", ",")` → `["a", "b"]`

### `sub(a: number, b: number) : number`

Subtract the second number from the first. See [arithmetic](#arithmetic-add-sub-mul-div-mod-rem).

Example: `sub(7, 2)` → `5`

### `sum(d: map|list) : number`

Add the numeric members of a collection; an empty collection sums to zero. See [aggregates](#aggregating-sum-least-greatest).

Example: `sum([2, 3])` → `5`

### `super(t: any) : any`

The immediate parent type of `x`, structurally: a scalar's kind, a kind's parent, a container of its children's parents.

Example: `super(1)` → `integer`, `super(integer)` → `number`, `super({a:1})` → `{a:integer}`

### `time(s?: string|time) : time`

Read the text `s` as a `time` value, an RFC 3339 `full-time`, which is the time of day it names, written in UTC. With no argument, the `time` **kind**. See [Times of day](#times-of-day-time).

Example: `v: time("09:30:00+01:00")` generates `"08:30:00Z"`

### `translate(s: string, from: string, to?: string) : string`

Map the characters of `s` from one set to another. A range expands
(`a-z`), a short `to` pads with its last character, and an omitted
`to` deletes every character named in `from`.

Example: `translate("a-b-c", "-", "_")` → `"a_b_c"`

The definition computes `translate` as `translateOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean). `expandSet` reads each set, where a range that descends is an error, and `translateChar` writes each code point by its last naming in `from`. A range counts every code point it crosses, the surrogates too, and a surrogate in `to` writes `U+FFFD` in both engines, since no string holds one.

### `type(t: any) : any`

Mark `x` as a type/schema value: a definition, whose instances (a copy
taken by reference) are closed at every depth unless the definition
holds a subtree `open()`. See [Marks: `type` and `hide`](#marks-type-and-hide).

Example: `type(1) & number`→`1`

### `unique(projector k?: string) : constraint`

Require distinct members, optionally comparing a named field. See [unique semantics](#unique-semantics).

Example: `list & unique(id)`

### `upper(s: string|number, start?: integer|biginteger, len?: integer|biginteger) : string`

Uppercase a string, or a run of it; **ceiling** of a number, keeping the argument's kind.

`start` is a boundary. Zero or positive, the run begins there and reaches forward; negative, it counts from the end and the run stops there, the character it lands on being the first one left alone. `len` is how many characters; `-1`, which is also the default, is the whole source. Both ends clamp, so a run past either end does as much as exists. Indices are code points. A range on a number is refused.

Example: `upper(abc)`→`"ABC"`, `upper("foo",0,1)`→`"Foo"`, `upper("foo",1)`→`"fOO"`, `upper("foo",-1,2)`→`"FOo"`, `upper(1.1)`→ float `2`

### `uri(s?: string|uri) : uri`

Read the text `s` as a `uri` value, an absolute URI by RFC 3986, written as its section 6.2.2 normalises it. With no argument, the `uri` **kind**. See [URIs](#uris-uri).

Example: `v: uri("HTTPS://Example.COM/a/../b")` generates `"https://example.com/b"`

### `usc(s: string, variant?: string) : string`

Decode text escaped with the named convention, refusing malformed input. See [escaping](#escs-variant-and-uscs-variant).

Example: `usc(esc("<a>", xml), xml)` → `"<a>"`

### `uuid(s?: string|uuid) : uuid`

Read the text `s` as a `uuid` value, a UUID in RFC 9562's string form, written in lower case. With no argument, the `uuid` **kind**. See [UUIDs](#uuids-uuid).

Example: `v: uuid("F47AC10B-58CC-4372-A567-0E02B2C3D479")` generates `"f47ac10b-58cc-4372-a567-0e02b2c3d479"`

### `when(trial c: any, trial t: any, trial e?: any) : constraint`

Hold a value to `t` where the trial schema `c` admits it, and to `e`
where it does not; an `e` not written passes. See [`when`](#band-b-when).

Example: `when(string, "a", min(0)) & 5` → `5`


### Parent types

`super(x)` answers the immediate parent type of its **argument**. For
a concrete scalar that is the scalar's kind, and for a kind it is the
kind's own parent: `number` sits above the four numeric leaves, so
the numeric ladder has a real middle rung. For structured arguments,
`super` descends: a map lifts to the map of its values' parents (key
optionality, closedness and any `&:` spread carried over, the spread
template lifted), a list lifts element by element, a preference lifts
to its value's parent, a disjunction lifts arm by arm, and a
constraint lifts to the kind it constrains: its absorbed leaf kind
when it has one, otherwise the domain its atoms compare in.

<!-- test: scenario super-parent-type -->
<!-- test: run -->
```sh
$ echo 'a: super(1)  b: super(1.5)  c: super(integer)  d: super(number)' | aontu -c
{"a":integer,"b":float,"c":number,"d":any}
$ echo 'e: super({port: 8080, name?: web})  f: super([1, on])' | aontu -c
{"e":{"name"?:string,"port":integer},"f":[integer,string]}
$ echo 'g: super(*8080)  h: super(1|2)  i: super(min(3))  j: super(integer & min(3))' | aontu -c
{"g":integer,"h":integer,"i":number,"j":integer}
$ echo $?
0
```

The result is a type, so it constrains: lifting an example produces
a schema the example itself satisfies:

<!-- test: scenario super-as-schema -->
<!-- test: run -->
```sh
$ echo 'x: super({a:1}) & {a: 7}' | aontu
{
  "x": {
    "a": 7
  }
}
$ echo 'x: super({a:1}) & {a: 7.5}' | aontu
[aontu/no_scalar_unify]: Cannot unify values at path $.x.a
...
$ echo $?
1
```

The answer is `top` only where `top` is the immediate parent: the
root kinds (`number`, `string`, `boolean`), `top` itself, a
disjunction with an arm that lifts to `top`, and a constraint that
admits several container kinds (`len(n)` constrains strings, lists
and maps alike). Two edges are pinned in `test/spec/super.tsv`: a
recursion residual met by `super` stays a symbolic call (the finite
spelling of a lift that is itself recursive) which generation
refuses like any unresolved call, where a default's own parent type
[unfolds with the data](#preference--default-), and `super(null)` answers the null
kind, which canon prints as `null`, the same spelling as the value.

The definition answers `super` with `Val.super` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean), which `callTerm` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) applies to the argument before its normal form. A preference therefore lifts to its value's parent at any depth, so `super({a: *1})` is `{a: integer}`.

### Rounding numbers

`upper()` and `lower()` round a number without narrowing it: the result
carries the *argument's* kind, so `upper(2)` is an integer `2` (and
unifies with `integer`) while `upper(1.1)` is a float `2` (and does
not). On the exact leaves they are exact ceiling and floor: no
binary arithmetic is involved, and the kind still survives:

```
x:upper(0d1.1)   → {"x":0d2.0}     x:upper(-0d1.5)  → {"x":-0d1.0}
x:lower(0d1.9)   → {"x":0d1.0}     x:lower(-0d1.5)  → {"x":-0d2.0}
x:upper(0d5)     → {"x":0d5}       (a biginteger is already integral)
x:upper(0d1.1) & bigdecimal → {"x":0d2.0}
x:upper(0d1.1) & biginteger → error   (rounding does not change the leaf)
```

A bigdecimal result is still a bigdecimal, so it keeps the one decimal
place its leaf always renders, even when the value is whole.

The definition computes `upper` and `lower` as `caseOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean). A number with no range rounds up or down in its own leaf, exactly, by `Number.round` in [`spec/Aontu/Arith.lean`](../spec/Aontu/Arith.lean). A string converts the run of code points `caseSpan` selects as a whole and keeps the rest as it stands. The case conversion itself belongs to `Host` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean), which the definition leaves to the engines as it leaves patterns and formats. Both engines apply Unicode's default case conversion, and the version of their tables can differ. Each argument reads through its riders first, then by value, as an operand of `+` does, `Val.operand`: a default is its value, and so is any term whose arms all hold one value. A range argument is an `integer`, or a `biginteger` that 64 bits hold. The TypeScript engine refuses a `biginteger` index from 2^53 on, which [#439](https://github.com/aontu-lang/aontu/issues/439) tracks.

### Composing calls

Functions compose with operators, references, list elements, and the
preference mark:

```aontu
a: upper(abc) + def
b: lower(1.1) + 2
c: foo
d: upper($.c)
e: [lower(A) lower(B)]
f: *upper(foo)
```

```json
{"a":"ABCdef","b":3,"c":"foo","d":"FOO","e":["a","b"],"f":"FOO"}
```

A call reads a default as its value. Over `c: *"foo"`, `upper($.c)` is
`"FOO"`. The same holds over any term whose arms all hold one value,
such as `*"foo" | "foo"` or `*"foo" & **"foo"`, whether a document
writes it or a meet leaves it. Every argument of a call on text reads
so: the text, a range, a variant, a name, a pattern, a replacement, a
separator, a style, and an acronym list. A choice whose arms differ is
no one value. A call on text refuses `*"foo" | string`, as a call on
numbers does, where `+` and `join` wait for data to make the choice.
A default of another kind fails as that kind does: a float is no
index, and a path is no text.
Rows tv0 on of `test/spec/def-path.tsv` hold each argument of each call
on text.

## Arithmetic: `add` `sub` `mul` `div` `mod` `rem`

Maths beyond `+` is spelled with **functions**. The tokens `-` `*` `/`
`%` stay reserved for the language's own use, so there is no infix
arithmetic to learn beyond `+` and unary `-`:

```aontu
replicas: mul($.base.replicas, 2)
spare: sub($.quota.cpu, $.used.cpu)
shards: div($.total, $.per_shard)
```

Each takes exactly **two operands**, and both must be numbers. That is
what distinguishes `add` from `+`: the operator is polymorphic and will
happily concatenate, so a Kubernetes quantity written `"500m" + "500m"`
is the string `"500m500m"` and nothing complains. `add("500m","500m")`
is an error, because a function named for a numeric operation has no
business inventing a string.

```aontu
a: add(1, 2)
b: sub(10, 3)
c: mul(6, 7)
```

```json
{"a":3,"b":7,"c":42}
```

A non-number operand is an `invalid-arg` error whatever its shape:
`add("a","b")`, `add(true,1)` and `sub(integer,1)` are all refused.

**Kind follows the operands** (R5, and the same
[exact ladder](#the-four-numeric-leaves) `+` uses): integer with
integer is an integer, anything with a float is a float, and a mixed
exact operation promotes to the widest leaf and never demotes.

```
x:mul(2,3)         → {"x":6}      integer
x:mul(2,1.5)       → {"x":3.0}    float — never narrowed to integer 3
x:add(1,0d2)       → {"x":0d3}    biginteger, the wider operand
x:mul(2,0d1.5)     → {"x":0d3.0}  bigdecimal
x:add(1.0,0d2)     → error, exact_float_mix — as with `+`
```

**Integer division truncates toward zero**, and `rem` and `mod` differ
only in whose sign the answer follows: `rem`'s the dividend's, `mod`'s
the divisor's. That is the whole reason both exist:

```aontu
a: div(7, 2)
b: div(-7, 2)
c: rem(-7, 2)
d: mod(-7, 2)
e: rem(7, -2)
f: mod(7, -2)
```

```json
{"a":3,"b":-3,"c":-1,"d":1,"e":1,"f":-1}
```

`b` is `-3`, not `-4`: truncation, not flooring.

Three things are refused rather than answered, each because the answer
would be a value aontu cannot carry:

- **A zero divisor**, in every leaf including floats. A JSON superset
  has no notation for an infinity, so there is nothing `div(7,0)` could
  return (`divide_by_zero`).
- **A non-finite float result**: `mul(1.0e200,1.0e200)` overflows
  binary64 (`float_overflow`). The same check governs `+`.
- **`div`, `mod` or `rem` over a bigdecimal.** One third has no finite
  decimal form, so exact decimal division either rounds (the one thing
  that leaf exists to prevent) or refuses (`inexact_divide`). Scale to
  integers first, which is how money should be carried anyway (minor
  units as an integer), or use floats if an approximation is acceptable.
  Note `0d10` is a *biginteger*, not a decimal, so `div(0d10,0d4)` is
  `0d2`; it is `0d10.0` that is refused.

An exact result that will not store is refused too, exactly as a sum is
(`inexact_integer_sum`): `mul(4503599627370496,4503599627370496)` is an
error rather than a rounded answer, and `0d` operands compute it
exactly.

The definition holds a call as the term `call` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean) and computes it by `Number.arith` in [`spec/Aontu/Arith.lean`](../spec/Aontu/Arith.lean). Two integers compute exactly, with no answer where the result leaves the integer leaf. Anything with a float computes the nearest double, ties to even, with no answer where it overflows, and a float with a big integer or a big decimal has no answer. Anything else computes exactly, in the wider leaf, a big decimal never divided and held to a budget of 4096 digits, and a zero divisor has no answer in any leaf. `resolveD` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) makes a call once every argument reads as a number, and a call no reading makes leaves the schema ill-formed, an `error` for `vet`. Both engines answer `error` for such a call wherever it stands in the schema, one with the wrong number of arguments or one that negates something other than a number among them.

## Projecting fields: `pick`

`pick(data, key)` returns a list containing the named field from each
member of a map or list. Use it to turn records into the values that
an aggregate or a string join needs:

```aontu
lines: [amountCents:1200 amountCents:450]
amounts: pick($.lines, amountCents)
total: sum($.amounts)
```

```json
{"amounts":[1200,450],"lines":[{"amountCents":1200},{"amountCents":450}],"total":1650}
```

`amountCents` is a field name supplied to the projector argument.
The bare word and the quoted string `"amountCents"` name the same key.
The result preserves each selected value's kind and structure; picking
a map-valued field returns that map as one element, without flattening it.

### Order and list indexes

A list is visited in source order. A map is visited in sorted-key order,
and its keys do not appear in the resulting list. For members that are
lists, supply a zero-based integer index:

```aontu
records: { z:name:last a:name:first }
names: pick($.records, name)
first: pick([[9 8] [7 6]], 0)
empty: pick([], name)
```

```json
{"empty":[],"first":[9,7],"names":["first","last"],"records":{"a":{"name":"first"},"z":{"name":"last"}}}
```

The empty collection returns an empty list. As with `each`, hidden or
type-marked collection members and unfilled optional members are skipped.
This selection happens before `pick` reads the requested field.

### Missing fields and invalid arguments

Every selected member must contain the requested field or index.
A missing key, an out-of-range index, or a scalar member is `pick_key`.
The call refuses the projection instead of returning a shorter list:

<!-- test: scenario pick-missing-field -->
<!-- test: run -->
```sh
$ echo 'x: pick([{a:1}, {b:2}], a)' | aontu
[aontu/pick_key]: Cannot pick value at path $.x
...
$ echo $?
1
```

A non-collection input is `aggregate_data`. The key must be a string
name or an `integer` index; a float such as `0.0`, a kind, a path, or a
list is `invalid-arg`. A missing argument is `func_arity`.

The definition computes `pick` as `pickOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), over the members `Val.members` reads. A projector reads as a call reads its argument, through its riders, and a default projector is its value. In a map member it names a key, an integer by its digits, so `pick([{"0": 5}], 0)` is `[5]`. In a list member it names an index, a string by its digits after one optional sign, so `pick([[1, 2]], "1")` is `[2]`. `Val.project?` reads both, and `""` names no key. Both engines read a projector as its value, through a rider, a name or a path, as they read the bag. A string names an index by its digits alone, so `" 0"` and `"1e0"` name none, and `""` names no key: `pick([{"": 1}], "")` is `invalid-arg`.

A projector names one key, not a dotted path expression. Project twice
to select through two levels:

```aontu
records: [address:city:Dublin address:city:Cork]
cities: pick(pick($.records, address), city)
```

```json
{"cities":["Dublin","Cork"],"records":[{"address":{"city":"Dublin"}},{"address":{"city":"Cork"}}]}
```

### Choose projection or construction

Use `pick(records, name)` to extract a field. Use
[`each`](#each-the-order-preserving-map) when each output element needs
an expression or a new structure. The bound spelling `each(records, _ &
t)` unifies each source member with a template; it preserves that
member's information rather than extracting one field from it.

Compose the resulting list with [sum](#aggregating-sum-least-greatest)
for a total or [join](#folding-to-a-string-join) for a line of text.

## The member at a key: `at`

`at(d, k)` reads what a path step reads: in a map, the member under the
key `k` spells, and in a list, the member at the index it spells. More
keys step further, so `at(d, a, b)` is `at(at(d, a), b)`. Each key is
read as its value, so it can be computed, and that is what a written
path can't do: `at(_, port)` is a field of the member a template is
made for, and `at($.teams, at(_, team), "email")` looks a record up by a
field of that member. The key `email` is written in quotes, since the
bare word is the kind (see [Scalar kinds](#scalar-kinds-types)).

```aontu
svc: { a: { port:1 team:core } b: { port:2 team:web } }
teams: { core:email:"core@x" web:email:"web@x" }
ports: pack($.svc, at(_, port))
owners: pack($.svc, at($.teams, at(_, team), "email"))
```

```json
{"owners":{"a":"core@x","b":"web@x"},"ports":{"a":1,"b":2},"svc":{"a":{"port":1,"team":"core"},"b":{"port":2,"team":"web"}},"teams":{"core":{"email":"core@x"},"web":{"email":"web@x"}}}
```

A key is a string or an integer. In a map, an integer names the key
its digits write, so `at({"1": z}, 1)` is `"z"`. In a list, a string
names the index its digits write in canonical decimal, as a path
segment does, so `at(xs, "1")` and `$.xs.1` agree, and `"01"` names
nothing. A string is verbatim, so `"-1"` names nothing too: only an
integer counts from the end. A key given by a reference, a sum, `key()` or another `at` is
read once it settles:

```aontu
m: { a:b:1 k:a }
x: at($.m, $.m.k, b)
y: at($.m, "a" + "", b)
```

```json
{"m":{"a":{"b":1},"k":"a"},"x":1,"y":1}
```

### Positions from the end

A negative integer counts from the end of a list, which a path step
doesn't: `at(xs, -1)` is the last member and `at(xs, -2)` the one
before it. A position before the first member or past the last names
nothing. A negative integer in a map names the key its digits write,
and a string that starts with `-` names no position in a list. Paired
with `key()`, a position reads the member of another list:

```aontu
xs: [a b c]
last: at($.xs, -1)
first: at($.xs, -3)
pairs: each([x y], { k:_ v:at($.xs, key()) })
```

```json
{"first":"a","last":"c","pairs":[{"k":"x","v":"a"},{"k":"y","v":"b"}],"xs":["a","b","c"]}
```

### The answer is a copy

The answer is a copy of the member, as a reference's is: it meets what
it's met with, and the member it was read from is unchanged. A member
marked with `hide()` or `type()` is read as a path reads it. The copy is
unmarked, so it is generated where it lands, and a type's copy is
sealed, so a meet that adds a key is refused as `closed`:

```aontu
m: { a:hide({ b:1 }) t:type({ n:integer }) }
x: at($.m, a, b)
y: at($.m, t) & { n:2 }
```

```json
{"m":{},"x":1,"y":{"n":2}}
```

### What `at` refuses

A step that names nothing is refused as a path's is, `no_path`: a key
the map doesn't hold, a position the list doesn't reach, and any step
into a scalar. `maybe` counts `at` as a reference, so `maybe(at(…))` is
[absence](#optional-input-maybe) where a step names nothing, or where
the data is a reference that names nothing:

<!-- test: run -->
```sh
$ echo 'xs: [a, b, c]  x: at($.xs, 3)' | aontu
[aontu/no_path]: Cannot resolve value at path $.x
...
$ echo $?
1
$ echo 'm: {a: 1}  x: maybe(at($.m, b))  y: [1, maybe(at($.m, b))]' | aontu -c
{"m":{"a":1},"x":maybe(),"y":[1]}
```

`maybe` forgives the step and nothing else, as it forgives a reference
at the top of its argument and no call: a key that is itself a
reference naming nothing is still `no_path`, and so is
`maybe(upper(at($.m, b)))`. A key that is neither a string nor an
integer, such as `true`, `1.5`, a kind or a list, is `func_arg`, as is
a choice whose arms differ, and a call with no key is `func_arity`. A
default key is its value, so `at($.m, $.k)` over `k: *"a"` reads
`a`. A refused key stays `func_arg` under
`maybe` wherever it stands, so `maybe(at(at($.m, true), b))` is
`func_arg` and not absence: the data of the outer `at` is an error,
not a step that names nothing.

## A position as an integer: `index`

`index(up)` answers what `key(up)` answers, as an integer, where the
level it names is a position in a list. `up` counts as `key`'s does:
`0` is the value's own level, and the default `1` is the level of the
member that holds it. In a generator's template it reads the position
the child lands at, so each member of an `each` over a list has its
number:

```aontu
hosts: [a b c]
nodes: each($.hosts, { host:_ port:add(8000, index()) })
```

```json
{"hosts":["a","b","c"],"nodes":[{"host":"a","port":8000},{"host":"b","port":8001},{"host":"c","port":8002}]}
```

Each level up is the position one list further out, and in a template
inside another, the outer member's position is one level higher:

```aontu
x: [a [b c [index(0) index(1) index(2)]]]
grid: each([[p q] [r]], each(_, { i:index(2) j:index() }))
```

```json
{"grid":[[{"i":0,"j":0},{"i":0,"j":1}],[{"i":1,"j":0}]],"x":["a",["b","c",[0,2,1]]]}
```

With [`at`](#the-member-at-a-key-at), which counts from the end with a
negative integer, `index` reverses a list:

```aontu
xs: [p q r]
back: each($.xs, at($.xs, sub(-1, index(0))))
```

```json
{"back":["r","q","p"],"xs":["p","q","r"]}
```

`index` reads the position a value stands at, so in a `filter`
condition it's the position the member would take in the result, as
`key()` there is: a member counts only the members kept before it.

```aontu
kept: filter([5 1 1 7], above(index(0)))
```

```json
{"kept":[5,7]}
```

A copy reads its level where it stands, as a `key()` does, and a body
written under an [alias](#aliases-) waits for the place a use gives it.

### What `index` refuses

`index` refuses a map's key as `index_not_position`, class
`conflict`, and a key written in digits, `{"0": index(0)}`, in a map
written or one a generator makes, and a level past the top of the path, which `key` answers as `""`. The level of a
member in a `pack` is the key of the map `pack` makes, so `index` refuses
`index()` there too. An `up` that isn't an integer, such as `1.5`, `"a"`
or `true`, is `func_arg`, and one given by a reference is `key_level`,
as for `key`.

<!-- test: run -->
```sh
$ echo 'x: { a:index(0) }' | aontu
[aontu/index_not_position]: Cannot resolve value at path $.x.a
...
$ echo $?
1
$ echo 'x: [index(1.5)]' | aontu
[aontu/func_arg]: Cannot unify values at path $.x.0
...
$ echo $?
1
```

## A loop driven by a number: `range`

`range(n)` is the list of the integers from `0` up to, and not
including, `n`. `range(0)` is the empty list. `range` reads the count
once it settles, so it can be a reference or a sum, and a generator
reads the list as it reads any other. With `each`, a number drives a loop:

```aontu
n: 3
nodes: each(range($.n), "node-" + _)
none: range(0)
```

```json
{"n":3,"nodes":["node-0","node-1","node-2"],"none":[]}
```

### Positions of a list

The members of `range` are the positions of a list as long as the
count, so `range` with [`at`](#the-member-at-a-key-at) reads a list by
position. A slice reads the positions it names, and a step between
neighbours reads each position and the one after it, up to one short of
the list's length:

```aontu
xs: [3 5 9]
steps: each(range(sub(sum(each($.xs, 1)), 1)), sub(at($.xs, add(_, 1)), at($.xs, _)))
slice: each(range(2), at($.xs, add(_, 1)))
```

```json
{"slice":[5,9],"steps":[2,4],"xs":[3,5,9]}
```

`filter` keeps the positions a condition admits, and an `each` inside
another makes a grid. The `_` in the inner template is the inner
member:

```aontu
evens: filter(range(10), mulof(2))
grid: each(range(2), each(range(3), _))
```

```json
{"evens":[0,2,4,6,8],"grid":[[0,1,2],[0,1,2]]}
```

### The budget

One evaluation counts the members every `range` makes against the
budget `trust.budget.range`, which is 100000 unless a host raises it
through the [trust profile](trust.md). It counts a call once for each
place that reads it, so a `range` in a template counts once for each
member the template makes. The engine refuses a call that would take
the count past the budget, as `range_budget`, class `budget`. It never
cuts the list short:

<!-- test: run -->
```sh
$ echo 'x: range(100001)' | aontu
[aontu/range_budget]: Cannot resolve value at path $.x
...
$ echo $?
1
```

### What `range` refuses

A count below zero names no list, and `range` refuses it as
`func_arg`, the code the signature gate answers for a count that isn't
an integer, such as `1.5`, `"3"` or a kind. A default count is its
value, so `range(*2)` is `[0, 1]`, and a choice whose arms differ, such
as `*2 | integer`, is `func_arg` too. A call with no count, or with two, is
`func_arity`. `range` takes no start and no step: a list from `a` is
`each(range(n), add(_, a))`.

<!-- test: run -->
```sh
$ echo 'x: range(-1)' | aontu
[aontu/func_arg]: Cannot unify values at path $.x
...
$ echo $?
1
$ echo 'x: range(1.5)' | aontu
[aontu/func_arg]: Cannot unify values at path $.x
...
$ echo $?
1
```

## Optional input: `maybe`

A path that names nothing is `no_path`, and that is right: a typo
should be loud. It leaves a document that reads **optional** input with
nothing to say, though, because the miss refuses the whole call.
`maybe(v)` is the value when it resolves, and **absence** when the only
thing wrong is that it is not there.

**Absence generates nothing**, at a required key as readily as at an
optional one, and from a list without leaving a hole. That is the whole
difference from `top`, which is not generable and refuses with
`mapval_no_gen`.

<!-- test: run -->
```sh
$ echo 'a: 1  b: maybe($.gone)  c: [1, maybe($.gone), 2]' | aontu
{
  "a": 1,
  "c": [
    1,
    2
  ]
}
```

**A call on an absent argument is no call.** Absence travels through
every built-in, in any argument position, and through
[`+`](#the--operator-and-grouping), so a transform written against
optional input needs no guard around it.

<!-- test: run -->
```sh
$ echo 'a: 1  b: each(maybe($.tags), {t:_})  c: join(maybe($.tags), "-")' | aontu -c
{"a":1,"b":maybe(),"c":maybe()}
```

**Absence is the unit of `&`**, on either side, so meeting it with a
constraint leaves the constraint:

<!-- test: run -->
```sh
$ echo 'a: 1 & maybe($.gone)  b: maybe($.gone) & 2' | aontu -c
{"a":1,"b":2}
```

**Only a missing referent is forgiven.** A path that leads back to the
call itself, as in `a: maybe(.a)`, is a
[cycle](#recursive-references-fixpoints), `path_cycle`. A conflict
inside the argument is the document's own bug and is reported where it
happened, not swallowed:

<!-- test: scenario maybe-keeps-conflict -->
<!-- test: run -->
```sh
$ echo 'b: maybe(1 & 2)' | aontu
[aontu/scalar_value]: Cannot unify values at path $.b
...
$ echo $?
1
```

**It waits for the model.** A reference that has not resolved yet is
not a reference to nothing, so `maybe` fires only once the document has
settled, the way [`each`](#each-the-order-preserving-map) and
[`pack`](#generating-children-pack-and-each) do. A forward reference
therefore answers the value:

<!-- test: run -->
```sh
$ echo 'b: maybe($.x)  x: 1' | aontu -c
{"b":1,"x":1}
```

**It cannot make a containing map vanish.** Absence travels through a
call and out of a list element, not out of a map that still has other
keys: `{k:"frag", n: emit(maybe($.tags), t)}` drops `n` and keeps a
`{k:"frag"}` behind. Write the whole element as the optional thing, not
one of its fields.

**A constrained list drops it too.** A list or map carrying a spread
applies the template to a member only once the member has decided
whether it is there. An absent member never meets the template, so it drops exactly as it
does from a plain list:

<!-- test: scenario maybe-under-a-spread -->
<!-- test: run -->
```sh
$ echo 'x: ["a", maybe($.gone)]' | aontu -c
{"x":["a"]}
$ echo 'x: [&: string]  x: ["a", maybe($.gone)]' | aontu
{
  "x": [
    "a"
  ]
}
```

A computed absence drops the same way. A sum or a call over an absence
is absent, and so is a meet of two, and the template waits for each as
it waits for the `maybe` inside:

<!-- test: scenario maybe-computed-under-a-spread -->
<!-- test: run -->
```sh
$ echo 'x: {&: string}  x: {a: "p", b: "h" + maybe($.gone)}' | aontu
{
  "x": {
    "a": "p"
  }
}
```

A member that answers a value meets the template like any other, so
`maybe($.v)` with `v: 1` under `[&: string]` is still a conflict. A key
a schema DECLARES is a different case: `{a:string, b:string}` against
`{a:"p", b:maybe($.gone)}` is `mapval_no_gen`, because the document
declines to supply a key the schema requires.

The definition reads `maybe` in `maybeOf`, in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean): absence where
a reference at the top of the argument names nothing, and nothing else
is wrong with the argument. The top is the argument itself, a side of a
meet, an arm of a disjunction, or the value under a rider. A disjunction
whose arms all name nothing is the empty choice, not absence, so
`maybe($.m.b | $.m.c)` is `empty` where `m` holds neither, and rows me0
on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both
engines to it.
`Judge.absent` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean)
admits every value, and `Val.leftOut` in
[`spec/Aontu/Output.lean`](../spec/Aontu/Output.lean) leaves an absent
member out of the output. An absent element of a list holds no
position, for the meet as for the output, so `[maybe($.gone), "a", 2]`
admits `["a", 2]` and refuses `[7, "a", 2]`. A `key()` in a later
element still reads the index the document writes in both engines,
which [#539](https://github.com/aontu-lang/aontu/issues/539)
tracks. The definition drops the absent element as `resolveD` reads the
list, and rows la0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to it. A map keeps the key, so the definition leaves an absent member
alone where the map's meet folds the spread into each member
(`underSpread` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean)).
The map still holds what the data gives at that key to the template, as
it holds every member, and rows ab0 on hold both engines to that.

## Ordering: `sort`

Generation supplies two orders, and neither is the one a report or a
rendered file wants: a map generates in **sorted-key** order and a list
in **source** order. `sort(data)` is the third.

**It answers a list, from either container.** A map has no order of its
own to be put in, which is the reason `Semver` is a list as well.

<!-- test: run -->
```sh
$ echo 'a: sort([3, 1, 2])  b: sort({x:"c", y:"a"})' | aontu -c
{"a":[1,2,3],"b":["a","c"]}
```

**The second argument projects**, exactly as `pick`'s does: a key name
for a map member, an index for a list member.

<!-- test: run -->
```sh
$ echo 'a: sort([{n:"b"}, {n:"a"}], n)' | aontu -c
{"a":[{"n":"a"},{"n":"b"}]}
```

**The third is `asc` or `desc`**, and omitting it is `asc`. The
projector comes first, so a keyless descending sort writes the empty
projector, which means the member itself.

<!-- test: run -->
```sh
$ echo 'a: sort([{n:1}, {n:3}], n, desc)  b: sort([1, 3, 2], "", desc)' | aontu -c
{"a":[{"n":3},{"n":1}],"b":[3,2,1]}
```

**Equal keys keep source order**, in both directions. The source
position breaks every tie, which makes the order a total one, so the
two implementations answer the same list whatever their own sort does
with equals.

<!-- test: run -->
```sh
$ echo 'a: sort([{k:1,v:"a"}, {k:1,v:"b"}, {k:0,v:"c"}], k, desc)' | aontu -c
{"a":[{"k":1,"v":"a"},{"k":1,"v":"b"},{"k":0,"v":"c"}]}
```

**Numbers and text have one order each.** Numbers compare through the
exact comparator, never through binary64, so a bigdecimal and an
integer in one bag order by their values. Text compares by code point.
A [scalar type](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes) has an order of its own, so a bag
of `semver` values sorts by precedence, and a bag of `datetime` values
by instant. A bag that mixes these, or that holds a boolean, a null, a
path or a container, has no order to be put in and is refused
(`sort_domain`). So is a bag of durations two of which neither is the
longer, as a month and 30 days are. A member with no key to order by is
`sort_key`, for the reason
[`pick`](#projecting-fields-pick) refuses one: a shorter list is a
different answer. A direction naming no direction is `sort_dir`.

<!-- test: run -->
```sh
$ echo 'a: sort([0d9007199254740993, 9007199254740992])' | aontu -c
{"a":[9007199254740992,0d9007199254740993]}
```

**A sort sees the members generation emits**, the rule every bag reader
follows: a `hide()`- or `type()`-marked child is not one, and neither
is an optional key that generates nothing.

Composed with [`pick`](#projecting-fields-pick) it turns a bag of
records into an ordered line of source, and with
[`join`](#folding-to-a-string-join) into the text of one:

<!-- test: run -->
```sh
$ echo 'cols: [{n:"id"}, {n:"age"}]  sql: join(pick(sort($.cols, n), n), ", ")' | aontu -c
{"cols":[{"n":"id"},{"n":"age"}],"sql":"age, id"}
```

The definition computes `sort` as `sortOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), over the members `Val.members` reads. It orders them by the key the projector names in each, read as `pick` reads it, or by the member itself where the projector is absent or `""`. Keys compare by exact value or by code point, `sortLt`, and a bag whose keys mix the two, or hold anything else, has no order. The sort is a stable merge sort under `sortLe`, which lets two equal keys stand either way round, so equal keys keep their order in both directions. Both engines read the projector and the direction as their values, through a rider, a mark, a name or a path, so `sort([1, 2], "", type("desc"))` is `[2, 1]`.

## Aggregating: `sum` `least` `greatest`

`len()` counts a bag; these three fold one. Each takes a **single
bag** (a list or a map) and walks the children the model already
holds:

```aontu
lines: [1200 450 3000]
total: sum($.lines)
lowest: least($.lines)
peak: greatest($.lines)

hourly: { p50:12 p95:40 p99:91 }
spike: greatest($.hourly)
```

```json
{"lines": [1200, 450, 3000],
 "total": 4650, "lowest": 450, "peak": 3000,
 "hourly": {"p50": 12, "p95": 40, "p99": 91},
 "spike": 91}
```

A map is folded in **sorted-key order** and a list in source order,
which is `each`'s rule; for these three it changes nothing, since every
operation is commutative, but it is stated so that it cannot drift.

They are named `least` and `greatest` rather than `min` and `max`
because those two are already the constraint atoms for a lower and an
upper *bound*: `min(3)` means "at least 3", which is a statement about
a value, while `least($.xs)` picks an element out of a set. Two
different things do not share a spelling.

**`sum` folds with `add`**, so the whole [number tower](#arithmetic-add-sub-mul-div-mod-rem)
comes with it: a bag of integers sums to an integer, one float among
them makes the total a float, `0d` members keep it exact, and a total
that will not store is refused rather than rounded.

```
x:sum([1,2,3])         → {"x":6}       integer
x:sum([1,2.5])         → {"x":3.5}     float, by contagion
x:sum([0d1.5,0d2.5])   → {"x":0d4.0}   exact
x:sum([])              → {"x":0}
```

**`sum([])` is `0`, and `least([])` is an error.** Addition has an
identity, so the empty sum has an answer; comparison has none, and
answering with a zero or an infinity would be inventing a value the
data does not contain (`aggregate_empty`).

`least` and `greatest` return **one of the elements**, so the answer
keeps that element's own kind, and they compare with the tower's exact
comparator rather than through binary64: `0d9007199254740993` and
`9007199254740992` share a float image but are correctly ordered here.

A value that is not a bag is `aggregate_data`; a member that is not a
number is `invalid-arg`, reported against the aggregate the author
wrote rather than against the `add` inside it. `least` and `greatest`
also take a bag of values of one scalar type, which they compare by that
type's order. A bag that mixes such values with numbers, or with values
of another type, is `invalid-arg`. So is a bag of durations with no
member at or below every other, for `least`, or at or above every
other, for `greatest`.

There is no `fold` combinator and will not be one: a fold takes a
function, and this language has no user functions to give it. These
three are total because the bag is finite, the operation is fixed, and
each child is visited once: the same argument that makes `each` safe.

The definition computes the three as `Number.fold` in [`spec/Aontu/Arith.lean`](../spec/Aontu/Arith.lean), over the members `Val.members` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) reads, each a number in its normal form. `sum` adds them from the left, from the integer zero, each step an `add`, so a step no leaf holds leaves the sum without an answer. `least` answers the first member no other is below, and `greatest` the first no other exceeds, and `Number.least_mem` and `Number.least_lowest` hold that `least` answers a member and that no member is below it. A bag met with a size or another constraint is no bag in its normal form, as both engines answer. An optional member whose value generates an empty map or list is no member either, so `sum({a?: {}, b: 2})` is `2`.

## Folding to a string: `join`

`join(coll, sep?)` folds a bag into one string: every member rendered
as text, with `sep` between them. It is the counterpart of `sum`: one
takes a bag to a number, the other to a string.

<!-- test: scenario join-fold -->
<!-- test: run -->
```sh
$ echo 'ports: [8080, 443]  addr: join($.ports, "-")' | aontu -c
{"addr":"8080-443","ports":[8080,443]}
```

**The separator defaults to the empty string**, so `join(coll)` is
concatenation. That is why there is no `concat` and no `lines`: with a
separator argument, one function covers both.

<!-- test: run -->
```sh
$ echo 'a: join([x, y, z])  b: join([x, y, z], ", ")' | aontu -c
{"a":"xyz","b":"x, y, z"}
```

**A fold sees the members generation emits.** `join`, and with it
`each`, `emit`, `filter`, `pack`, `pick` and the aggregates, read a
bag's *members*: a `hide()`- or `type()`-marked child is not one, and
an optional key whose value generates nothing, or an empty map or list,
is not one, so a value
the document withholds from its output never reaches a string or a
total the document computes. Canon still shows the whole document; the
fold does not.

<!-- test: run -->
```sh
$ echo 'm: {a: "keep", b: hide("SECRET")}  s: join($.m, "-")' | aontu -c
{"m":{"a":"keep","b":"SECRET"},"s":"keep"}
```

A reference still lifts a hidden bag: `each($.schema.entities, _)`
under `schema: hide({…})` sees every entity, because there the mark
belongs to the schema, not to any one entity.

**`join` folds with `+`**, exactly as `sum` folds with `add`. The
number-to-text rule is therefore `+`'s own and not a second one: no
`0d` marker, no `.0` float suffix, and the exact digits of a big
integer.

<!-- test: run -->
```sh
$ echo 'a: join([1, 2.0, 0d0.5, true], "|")' | aontu -c
{"a":"1|2|0.5|true"}
```

A path value is the text that spells it, as `+` reads it beside a
string. One that holds a string constraint has no text until it
generates (rule 4 of [First-class paths](#first-class-paths-pathp)),
and the call waits on it.

<!-- test: run -->
```sh
$ echo 'a: {}  x: join([path($.a), "n"], "/")' | aontu -c
{"a":{},"x":"$.a/n"}
```

**`join([])` is `""`**, concatenation's identity: the parallel of
`sum([]) == 0`, and the opposite of `least([])`, which refuses because
comparison has no identity to answer with.

A map folds in **sorted-key order** and a list in source order, which
is `each`'s rule and `pick`'s. For a generated file this matters: list
order is *source* order, so a list is what a transform should build
its lines in.

<!-- test: run -->
```sh
$ echo 'm: {b: B, a: A}  x: join($.m, ",")' | aontu -c
{"m":{"a":"A","b":"B"},"x":"A,B"}
```

Composed with `pick`, it is the step that turns a bag of records into
a line of source. The name `email` takes quotes, since a bare `email`
is the kind:

<!-- test: run -->
```sh
$ echo 'cols: [{n: id}, {n: "email"}]  sql: join(pick($.cols, n), ", ")' | aontu -c
{"cols":[{"n":"id"},{"n":"email"}],"sql":"id, email"}
```

**A member that is settled but not text is an error** (`join_member`),
raised at the member rather than at generation. `+` with a string on
the left *residuates* on a map or a null rather than refusing, so
folding blindly would report the failure late and name the whole call
instead of the member that caused it.

<!-- test: run -->
```sh
$ echo 'a: join([{x: 1}], ",")' | aontu
[aontu/join_member]: Cannot join value at path $.a
...
$ echo $?
1
```

**A member that is merely unresolved is not an error at all.** The call
stays residual and generation reports ordinary incompleteness, so
`join` can be written in a schema over data that has not arrived:

<!-- test: run -->
```sh
$ echo 'names: [string]  line: join($.names, ",")' | aontu -c
{"line":join([string],","),"names":[string]}
```

The separator must be a **string**. A number would render perfectly
well through `+` and is still refused: the separator is not a member of
the fold but the parameter naming the text between members, and
`join(x, 5)` is far likelier a mistake than an intent (`invalid-arg`).

A value that is not a bag is `aggregate_data`, as it is for the
aggregates.

The definition computes `join` as `joinOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), over the members `Val.members` reads, each member's text the one `+` writes, `Scalar.plusText?`. Where the bag is one and its separator or a member has no settled value yet, the call waits, so the document is incomplete. An address is no settled value there, so the definition's `join` waits on a path value in the bag, where both engines read its text as `+` does. Otherwise the call refuses a separator other than a string and a value other than a bag, and a member with no text too, each an error.

## Text: `esc` `usc` `rep` `split`

Four ordinary string functions. They return values and compose with
`+`, and they know nothing about generation, but they are what a
generator needs, because a generator interpolates values into literals
and derives names from data.

### `esc(s, variant?)` and `usc(s, variant?)`

`esc` makes a string safe to place inside a literal; `usc` reads it
back out. **A variant names a convention, not a language**: several
languages share one convention, and one language has several: a C-family
literal escapes differently in each quote, and SQL spells a literal one
way and an identifier another.

| variant | convention |
|---------|------------|
| *(none)* | C / JSON, double-quoted: TypeScript, JavaScript, Java, C, C++, C#, Go, Rust, Swift, Kotlin, Scala and JSON itself |
| `sq` | single-quoted C-family |
| `sql` | standard SQL, which doubles the quote |
| `shell` | POSIX single-quote |
| `xml` | the five entities; covers HTML |
| `uri` | percent-encoding, RFC 3986 |
| `regex` | the metacharacters of a pattern, so `re` and `rep` read each literally |

```aontu
plain: esc("plain text")
inner: esc("it\'s", sq)
table: esc("o\'brien", sql)
markup: esc("x < y & z", xml)
address: esc("a b/c", "uri")
pattern: esc("a.b", regex)
```

```json
{"plain": "plain text", "inner": "it\\'s", "table": "o''brien",
 "markup": "x &lt; y &amp; z", "address": "a%20b%2Fc", "pattern": "a\\.b"}
```

**Escaping a value that was already safe changes nothing**, which is
what makes it cheap enough to do by default. An unknown variant is
refused at the call (`esc_variant`) rather than passed through, so a new
convention arrives by name rather than by a silent change in what an
existing one does. The variant `uri` is written in quotes, since the
bare word `uri` is the kind: `esc(s, uri)` refuses as `name_kind`.

**`usc` is the left inverse, and it is partial.** `usc(esc(s))` is `s`
for every `s` and every convention. The other direction does not hold:
several spellings escape to one value, so `esc(usc(t))` is `t` only for
canonically escaped `t`. Text with no original (a truncated code-point
escape, an escape the convention does not define, a lone quote where the
convention doubles it) is refused (`usc_malformed`) rather than answered
with a different string.

The definition holds the conventions in [`spec/Aontu/Text.lean`](../spec/Aontu/Text.lean), each a function on a string's code points and a partial inverse, `Escape.esc` and `Escape.usc`, and computes both calls as `escOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean). Percent-encoding writes a character's UTF-8 bytes, and `utf8Decode` reads bytes back strictly, refusing an overlong form, a surrogate, a value past U+10FFFF and a sequence cut short.

### `rep(s, pattern, sub)`

Every match of `pattern` in `s` replaced by `sub`. The pattern is a
**portable subset of the language [`re`](#re-and-the-pattern-language)
reads**. Each implementation's host regex engine runs `rep`, since
aontu's own engine says whether a pattern matches and not where, so the
pattern must be one both hosts read alike: no Unicode property, named
group, backreference or lookaround, no count above 1000, and no
quantifier on a group that holds a quantifier or an alternation, which
a backtracking host runs in exponential time. Anything else is
`rep_pattern`. The abbreviations mean what they mean in `re`. The
substitution is `$1` to `$9` for the numbered groups, `$&` for the whole
match and `$$` for a literal `$`.

```aontu
day: rep("2026-09-04", "([0-9]+)-([0-9]+)-([0-9]+)", "$3/$2/$1")
words: rep("aim:ingest,process:episode", "[,:]", " ")
```

```json
{"day": "04/09/2026", "words": "aim ingest process episode"}
```

**It replaces every match**: a replace-the-first default silently does
the wrong thing in a generator that normalises separators, and anchoring
the pattern is how a document asks for one. A `$` naming nothing, or a group the pattern
has not got, is refused (`rep_sub`) rather than expanded to the empty
string: a file written with a hole in it and no complaint is the failure
that refusal exists to close. `rep` reads the substitution against the
pattern before it scans the text, and refuses `rep("abc", "x", "$9")`
though nothing matches: a generator that runs clean on today's data and
fails on tomorrow's is the same failure.

The definition computes `rep` as `repOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean). Where a match falls is the host's to say, as which strings a pattern admits is, so `Host` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean) holds the leftmost match at or after a position and which patterns lie in the subset. Which matches `rep` replaces is the definition's: `scanMatches` in [`spec/Aontu/Text.lean`](../spec/Aontu/Text.lean) scans from the left, resumes where the last match stopped, and skips an empty match that starts there, so `rep("aa", "a*", "-")` is `"-"`. `subReads` reads the replacement against the number of groups `Host` counts in the pattern before any match, and `expandSub` writes it for each match.

### `split(s, sep)`

The fields of `s`. **A plain string separator is a literal and an
`re(…)` argument is a pattern**: the asymmetry with `rep` is deliberate,
since splitting is usually on a literal, and it removes the trap where
`split(v, ".")` silently cuts between every character.

```aontu
fields: split("a,,b", ",")
chars: split("abc", "")
runs: split("a1b22c", re("[0-9]+"))
whole: split("abc", ",")
```

```json
{"fields": ["a", "", "b"], "chars": ["a", "b", "c"],
 "runs": ["a", "b", "c"], "whole": ["abc"]}
```

Empty fields are **preserved**, so `join` is the inverse:
`join(split(s, sep), sep)` is `s`. An empty separator yields the code
points, and a separator that does not occur yields the whole string as
one field.

The definition computes `split` as `splitOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), a string separator by `splitText`, which cuts at each occurrence from the left. A pattern cuts at its matches, which `cutFields` in [`spec/Aontu/Text.lean`](../spec/Aontu/Text.lean) reads as `rep` does.

## Encodings: `encode` and `decode`

`encode(s, name)` writes a string as text in a named encoding, from the
string's UTF-8 bytes, and `decode(t, name)` reads the string back. Both
arguments are required. `encode` also writes the bytes of a
[`bytes`](#bytes-bytes) value, and `bytes(t, name)` reads text in an
encoding as one.

| name | encoding |
|------|----------|
| `base64` | RFC 4648 section 4, padded with `=` to a multiple of four characters |
| `base64url` | RFC 4648 section 5: `-` and `_` in place of `+` and `/`, and no padding |
| `hex` | two lowercase hexadecimal digits for each byte |

```aontu
text: encode("hello", base64)
token: encode("hello", base64url)
code: encode("k", hex)
back: decode("aGVsbG8=", base64)
```

```json
{"text": "aGVsbG8=", "token": "aGVsbG8", "code": "6b", "back": "hello"}
```

A name that is not one of the three is refused at the call
(`encode_name`). A name is matched as it is written, so `Base64` is
refused too.

**`decode` reads what `encode` writes.** `decode(encode(s, n), n)` is
`s` for every string and each name. `decode` refuses every other
spelling of the same bytes (`decode_malformed`):

- `base64` without its padding, with more padding than it needs, or
  with a `=` anywhere but the end.
- `base64url` with padding.
- A character outside the alphabet of the encoding. A space and a
  line break are outside it, and so are the two characters that belong
  to the other base64 alphabet.
- A last character that holds bits beyond its bytes: `aA==` spells the
  one byte of `h`, and `aG==` is refused.
- `hex` with an odd number of digits.

So `encode(decode(t, n), n)` is `t` wherever `decode` answers. The one
exception is `hex`, which `decode` reads in either case and `encode`
writes in lowercase.

**A string holds characters.** `decode` also refuses text whose bytes
are not UTF-8: `decode("ff", hex)` has no string to answer with. Binary
data is a [`bytes`](#bytes-bytes) value instead: `bytes("ff", "hex")`
is the one byte, and it generates as `"/w=="`.

**Each encoding is also a format.** `format(base64)`, `format(base64url)`
and `format(hex)` admit the text `encode` writes, and hold data that
carries bytes as text: see [Formats](#formats-format).

<!-- test: scenario encode-refusal -->
<!-- test: run -->
```sh
$ echo 'key: decode("aGVsbG8", base64)' | aontu
[aontu/decode_malformed]: Cannot resolve value at path $.key
...
$ echo $?
1
```

Both engines compute each encoding themselves, so no host library
decides what a text decodes to.

The rows are `test/spec/encode.tsv`. The definition holds the encodings in [`spec/Aontu/Text.lean`](../spec/Aontu/Text.lean), each a function from bytes to text and a partial inverse, `Encoding.encode` and `Encoding.decode`, and computes both calls as `encodeOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean). Rows `ec0` on of `test/spec/def-call.tsv` are generated from it.

## Linking: the tree is the namespace

A document is a tree, and its only names are tree paths. That is
deliberate, and it is the whole of the addressing story: there is no
second namespace, no registry of declared names, and nothing a document
can say that makes two positions one node.

Two consequences follow, and both are what the design is for.

**A model can be instantiated more than once.** Mount the same file at
two paths and you get two independent nodes, each with its own values.
Write the model as `model.aontu`:

<!-- test: scenario reuse -->
<!-- test: file model.aontu -->
```aontu
auth: { port:80 region: *"eu"|string }
billing: dep: relate() & path(..auth)
```

and mount it twice from `main.aontu`:

<!-- test: file main.aontu -->
```aontu
tenantA: m: @"./model.aontu"
tenantB: { m:@"./model.aontu" m:auth:region:"us" }
```

Each instance resolves its own internal link inside itself, and the
per-tenant override is an ordinary narrowing rather than a
contradiction. A global name on `auth` would have made the two
instances one entity and the second override an error, which is why
there are no global names.

**Bringing two descriptions into contact is something you write.**
Unification is path-aligned, so a catalog file and a deploy file that
describe the same real-world thing at different paths do not meet on
their own. Point one at the other and they do:

```aontu
catalog: payments: { owner:"team-pay" tier:1 }
deploy: eu1: payments: $.catalog.payments & { replicas:3 tier:2 }
```

The two `tier` values now meet, and disagree, so the run fails at the
site that says so. A reference is directional (`deploy` is narrowed,
`catalog` is not) and that directionality is what keeps two unrelated
models from silently merging because they happened to choose the same
word.

## First-class paths: `path(p?)`

`path(p)` **captures** the path expression `p` as a value: the
spelling, never the resolution. A plain reference resolves; a capture
is the address itself, as data.
In a file included below the top, a `$` spelling is captured as the
address of its node in the output (see
[The root of a file](#the-root-of-a-file--and-)).

```aontu
a: b: 1
emb: $.a.b  # a reference: the value at the path
cap: path($.a.b)  # a capture: the path itself
```

```json
{ "a": {"b": 1}, "cap": "$.a.b", "emb": 1 }
```

This is the one non-strict argument position in the language: every
other call reads its argument's value, `path(p)` reads its spelling. The
captured spelling is the address grammar `relate` reads (`$.a.b` from the
document root, `.b` from the sibling scope, one more leading dot per
parent step) and a bare dotted argument is relative (`path(q.r)` captures
`.q.r`).

A bare string is **never** a path: the call's own argument is the one
conversion the language has. A string *literal* argument is address text
(`path("$.a")` is the capture `path($.a)`), and text with no anchor is
**relative**: `path("auth")` is `path(.auth)`, the address the raw
spelling captures. A *computed* argument (an expression, a reference to
a string) evaluates first, and the result converts by the same grammar,
which is what makes an address buildable:

```aontu
names: { web: {} db: {} }
accounts: pack($.names, { for:relate() & path("$.names." + key()) })
```

```json
{ "accounts": { "db": {"for": "$.names.db"}, "web": {"for": "$.names.web"} },
  "names": { "db": {}, "web": {} } }
```

Text that spells no address even once anchored (an empty string, an
empty segment (`"a..b"`), a broken `$` spelling) refuses at the call
(`path_address`); a number or a container argument is refused as
`invalid-arg`.

`path` with no argument is the path **kind**: the set of all path
values. It is its own kind directly under `any`, not a kind of
`string`: `string & path($.a)` refuses (`no_scalar_unify`), though the
string constraints (`re`, `len`) still read the spelling of each address
a path value admits (rule 4 below). The kind
does **not** promote either: `path & "$.a"` refuses (`no_scalar_unify`)
exactly as `integer & "x"` does, because outside the `path(...)` call a
string never becomes a path.

Everything else about a path value is what scalars already do, made
precise by four rules:

1. **Meets are syntactic, by the prefix rule.** Two path values meet
   when one spells a *prefix* of the other (the same anchor, the
   shorter path's segments starting the longer path) and the result is the
   **longer**: a path can always be told more precisely.
   `path($.a) & path($.a.b)` is `path($.a.b)`; incomparable
   spellings (`path($.a) & path($.b)`, or different anchors) refuse
   (`scalar_value`); and a path value refuses a plain string
   *literal* (`path($.a) & "$.a"` is `scalar_kind`) exactly as the
   number tower's leaves refuse each other. Subsumption follows the
   meet: a prefix subsumes its extensions.
2. **A path value is data.** `path($.nope)` generates `"$.nope"`:
   existence is `relate`'s contract, not the value's, so a document may
   address things outside this evaluation. `path(p) & relate()` is the
   checked link: see [Checked links](#checked-links-relatet).
3. **Generation and canon.** A path value generates as its address
   string; its canonical form is the call (`path($.a.b)`), which
   reparses to the same value: the call form is the literal syntax
   for this kind.
4. **A string constraint holds of each address.** A string constraint
   (`min`, `max`, `above` and `below` with a string end, `len`, `re`,
   `format`, and `neq` with a path value as its end) or a trial
   (`must`, `nof`, `when`) met with a path value holds of each address
   the value admits, by its spelling, so every order of the meets
   answers alike: `above("$.a") & path($.a) & path($.a.b)` is
   `"$.a.b"`, as `path($.a.b) & path($.a) & above("$.a")` is. The
   value holds it until it generates, and canon writes it before the
   call: `path($.a) & len(3)` is
   `len(integer&min(3)&max(3))&path($.a)`. Until then the value has no
   text, so `+` and `join` wait on it and an `emit` replacement refuses
   it (`replace_value`): `(path($.a) & len(3)) + "/n"` is
   `incomplete`. Generation reads the address the value spells. Where
   the constraint or the trial refuses it, the value generates nothing
   and the verdict is `incomplete`, whether a longer address could pass
   or none could, as `max("$.a") & path($.b)` can't, and a trial's
   message is never reported. A domain the path is not in still
   refuses at the meet: `min(1) & path($.a)` is `constraint`.

The kind settles inside `type()` bodies, which a `relate` cannot
(see [Checked links](#checked-links-relatet)), so a vocabulary can
declare a path-valued field for the data to meet:

```aontu
Service: type({ host:path })
db: $.Service & { host:path($.hosts.h1) }
hosts: h1: {}
```

```json
{ "db": {"host": "$.hosts.h1"}, "hosts": {"h1": {}} }
```

A path value generates its address as a JSON string, and no JSON text
reads back as an address, so `aontu vet` refuses the string that data
writes for a path value: data that holds addresses is an aontu
document, which writes each as `path(...)`.

The definition holds an address as a datum of its own, `Data.addr` in
[`spec/Aontu/Data.lean`](../spec/Aontu/Data.lean), and a path value as
a term that admits each address its own opens (`Addr.Opens`), so the
prefix rule is the meet of what two path values admit, `addrMeet` in
[`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean). It reads the text a
string converts from by `Addr.ofText?`, in the same module as
`Data.addr`. A string constraint, `min`, `max`, `above` and `below`
with a string end, `len`, `re` and `format`, admits an address by its
spelling (`Judge` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean)),
so met with a path value it admits each address the value opens whose
spelling passes. The meet generates the value's own address where that
passes, in every order of the meets, so `len(3) & path($.a)` is
`"$.a"`. Where it doesn't, the meet generates nothing and the verdict is
`incomplete`, whether a longer address could pass or none could, as
`max("$.a") & path($.b)` can't. A trial that refuses the address reads
alike, so `path($.a) & must(len(5), "m")` is `incomplete` too, as in
both engines. The definition's `neq` takes numbers and strings as its
ends, never a path value.

Pinned by [`test/spec/path.tsv`](../test/spec/path.tsv).

## Checked links: `relate(t?)`

A reference (`$.a.b`) resolves by *cloning* its target into place, so
`dependsOn: [$.services.auth]` generates a full copy of the auth node
where the author meant a name. A bare string generates the name and
checks nothing. `relate` is the third option: the field keeps its
addresses, and the language checks them.

```aontu
services: auth: { kind:service port:8080 }
services: billing: dependsOn: relate({ kind:service }) & [path($.services.auth)]
```

```json
{"services": {
   "auth":    {"kind": "service", "port": 8080},
   "billing": {"dependsOn": ["$.services.auth"]}}}
```

`relate` is written on a field, and the field's value is one path
value, a list of them, or a map of them nested to any depth. Each path
is a **link**, so `dependsOn` generates a list of **addresses**,
checked.

`relate(t)` says three things about each path it covers:

1. It must be a **tree address**.
2. The address must **resolve** in this evaluation.
3. If `t` is given, `t` is unified **into** the target.

The field's key names the relation its links belong to. A link in a
list, or under any key of a map, is an edge from the node holding the
field, labelled with the field's key, which is what
[declared relations](#declared-relations) check and what
[`aontu reaches`](reference-api.md#aontu-reaches) and
[`aontu view`](reference-api.md#aontu-view) read:

```aontu
a: {}
c: {}
b: uses: relate() & { primary:path($.a) backup:eu:path($.c) }
```

Both links are edges from `b` under `uses`. Written on a member in
place of the field, `relate()` makes that member's own key the
relation.

Canon writes the call where the document wrote it,
`relate()&path($.a)` for one address and `relate()&[path($.a)]` for a
list, so a canonical text read back has the same links, and
[`aontu hash`](reference-api.md#aontu-hash) tells a link from a path
value that is only data. A link a reference copies to another field is
a link there, written `relate()` in that field's canon and named by
that field's key. A relative address in it names a node from that
field, so canon read back links what the copy linked.

### Addresses

An address is a path, in the two spellings a reference already uses:

```
$.services.auth   from the document root
.auth             beside the link itself
..auth            one level up from there
```

`$.a.b` is absolute. A leading `.` reads the link's own sibling scope,
and every further dot is one step up: the same reduction a relative
reference performs. `$` alone is not an address: the whole document has
no enclosing position, so nothing could be written back into it.

Relative addressing is what makes a model reusable. A link written
`..auth` means a different node from each position the model is mounted
at, so the same file instantiated twice gives two self-contained
instances.

Only a [path value](#first-class-paths-pathp) can be an address: a bare
string never is (`relate() & "$.a"` refuses (`rel_address`)) and
`path("...")` is the one conversion. A second path peer refines the
address by the prefix rule (`relate() & path($.a) & path($.a.b)` links to
`$.a.b`), and a relative address that climbs off the top of the tree is
refused outright: no later pass can grow a tree upwards.

### Existence is decided, not deferred

A later conjunct, include or spread, or another link's template, may
bring a target, so the engine checks an address once it has evaluated
the document, with every template in place. Within one evaluation the
document-set is fixed, so existence *is* decidable: an address that
names nothing in the evaluated document is a located error
(`rel_unresolved`), not something to check later.

The links checked are the ones the output takes, so a link to nothing
in an arm the output takes is an error, not a refusal of the arm.
`x: (relate() & path($.gone)) | 1` is an `error`, since neither arm
outranks the other and the output takes both, and
`x: (relate() & path($.gone)) | *1` is `{"x": 1}`.

### Constraints flow through links

`relate(t)` does not merely *test* the target against `t`; it unifies
`t` into it, at the position the address names:

```aontu
a: p: 1
b: relate({ r:3 }) & path($.a)
```

```json
{"a": {"p":1, "r":3}, "b": "$.a"}
```

Referring to something as a `Service` makes it one, and if it cannot
be, the conflict is an ordinary error, located at the target. Check-only
semantics would be non-monotone (true, then false as the target grows),
and the lattice guarantee is that more information never falsifies what
has already been observed.

The template is part of the document, so a reference reads the target
with it, whichever the document writes first:

```aontu
c: $.a
a: {}
b: relate({ k:1 }) & path($.a)
```

```json
{"a": {"k": 1}, "b": "$.a", "c": {"k": 1}}
```

Constraints written *alongside* a `relate` constrain the **link**, not the
target: `relate() & string & re("auth$") & path($.services.auth)` checks the
address itself. They are held until the address arrives, and then meet
it.

The template reads its relative paths where it lands, at the target,
as a spread's template reads its own at each member and a copy reads
its own where the copy stands. So
`x: {m: {k: 2}, n: relate({v: .k}) & path(.m)}` gives `x.m` the member
`v: 2`, and a link the template carries reads its relative address
from where that template lands. A path that names no member of the
target's is an error, as any path to nothing is. A path that climbs
past the template, as `..k` does in `relate({v: ..k})`, has left what
lands, so it reads where the document writes the link: with `k: 7`,
`x: {k: 3, n: relate({v: ..k}) & path($.out)}` and `out: {}`, the link
sends `v: 3` into `out`.

In the definition, `relate(t)` reads as the relation kind carrying its
template, and `Decls.withRefers` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean)
meets each link's template, its marks cleared, at the target its
address names from where the link stands, each relative path that
stays inside the template read from that target, and one that climbs
past it from where the link stands (`Val.atTarget`). It reads the targets in
passes, so one link's template can make another link's target,
whichever the document writes first. Since the template rides the value
the link meets, the definition reads each link where it lands: where
the document writes it, at each member a spread's template holds, at
each member a generator makes, and wherever a path reference copies
it, each place reading the relative address from where it stands, as
both engines do. A
link whose own template holds `_` or a `key()` reads the member a
generator makes it for, and a link in a generator inside a
declaration's body sends too, as both engines read each. Where a target names nothing in
the schema's own tree, the document is an `error`. The definition reads a link in a
declaration's body at the body's own place, whether a reference reads
the body or not. Rows from rf0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to it.

A link written in an arm of a disjunction, or in a preference's value,
sends its template only where the output takes that arm. Among the
arms the meet keeps, the rank rule takes the default where there is
one, and every kept arm where there isn't. So
`x: *{d: relate({z: 1}) & path($.y)} | {e: 1}` gives `y` the member
`z: 1`, and `x: ({d: relate({z: 1}) & path($.y), k: 1} | {k: 2}) & {k: 2}`
gives it nothing, since `k: 2` refuses the arm. In the definition a
link's template rides the value the link meets (`Val.link`), so it
stands in an arm exactly where that value does, and the definition
reads a document's links from its normal form, within the arms the rank
rule picks (`Val.links` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean)),
each link reading its address in its own arm. Rows from rf120 on hold
both engines to it. Both engines also read a body's relative link at
each place that uses the body, under `vet` as under evaluation, so a
use whose place the address names nothing from is `rel_unresolved`
(`rel-body-link-used-elsewhere` in
[`test/spec/rel.tsv`](../test/spec/rel.tsv)).

### The argument is a template, not an address

`relate(t)` takes the value the **target** must satisfy. The address
comes from the `path` beside it, never from the argument, so
`relate(key())` does not mean "link to the node this key names". It means
"the target must unify with whatever `key()` answers here", and `key()`
answers with a *string*, so the link is constrained to a target that is
that string. At the root of a document `key()` is `""`, which leaves
`relate("")`: a link with no address, which cannot generate.

```
link: relate(key())     → [aontu/mapval_no_gen] at $.link
                         value was: relate("")
```

**A key does not survive a reference.** `key()` is path-dependent (it
answers for the destination it lands at) and a reference is a new
destination, so referring to a field whose value came from `key()`
re-fires it at the referring site rather than carrying the target's
key across. There is no built-in that takes a `path` value and
yields its last segment.

Generate the link and the name together instead, from the one place
the key is already in hand. Inside a `pack` template `key()` is the
child's own key, so it can build the address and stand as a value at
the same time:

```aontu
services: { auth:port:8080 billing:port:9090 }
names: [auth billing]
links: pack($.names, { to:relate() & path("$.services." + key()) name:key() })
```

```json
{"services": {"auth": {"port": 8080}, "billing": {"port": 9090}},
 "names": ["auth", "billing"],
 "links": {"auth":    {"to": "$.services.auth",    "name": "auth"},
           "billing": {"to": "$.services.billing", "name": "billing"}}}
```

`to` is checked (a name with no service refuses) and `name` is the
same key as an ordinary string.

### The bundled vocabularies

**Seven vocabularies ship with the engine**, served from it rather than
from disk, and **every one of them is named under `aontu:`**. That is
the whole rule: a language-supplied schema has one spelling, and the
scheme is what stops a file on disk from standing in front of it.

| name | what it is |
|---|---|
| `aontu:system` | ports, components and services: [below](#the-aontusystem-vocabulary) |
| `aontu:view` | the schema for one declaration of a [view document](reference-api.md#aontu-view), `$.aontu.View.Figure`, which types every option the verb reads so a typo is refused at evaluation |
| `aontu:profile` | a language declared as data, which `template` and `fmt` read through `--profile` |
| `aontu:lang/text` | the text profile |
| `aontu:lang/markdown` | the markdown profile |
| `aontu:gen` | the standard options of each type of value, which a [`gen()`](#output-options-gen) record is held to |
| `aontu:num` | the sized numbers, `Int8` to `Uint128` and `Float32`: [below](#the-aontunum-sized-numbers) |

The three profile models are described [after the system vocabulary](#the-aontu-models).

### The `aontu:` models

A name that begins `aontu:` is a **language-supplied model**, and it
resolves from the engine's own table and nowhere else: the memory,
module and file legs are never asked, so no file can shadow
one, and a name the engine does not serve is refused naming the set
rather than looked for on disk.

**Everything an `aontu:` model defines lands under the single root key
`aontu`**, so including one never takes a name a document wants:

| include | defines |
|---|---|
| `@"aontu:system"` | `$.aontu.System.Port`, `.Component`, `.Service`, `.Semver` |
| `@"aontu:view"` | `$.aontu.View.Figure` |
| `@"aontu:profile"` | `$.aontu.Profile`, `$.aontu.Lang` |
| `@"aontu:num"` | `$.aontu.Num.Int8` to `.Int128`, `.Uint8` to `.Uint128`, `.Float32` |

One key is reserved instead of seven, it is named for the language
rather than for a domain, and `$.aontu` anywhere tells a reader at once
that the subtree is not the document's own.

**A path part that names a type is CamelCase.** That is why every
bundled key above is capitalised, and why the members under them
(`Port`, `Service`, `Figure`) always were: the case of a segment says
what kind of thing it names. It is a **convention and only a
convention**: the engine does not check it, `aontu vet` says nothing
about a lowercase `type()`, and a document is free to ignore it. The
bundled models follow it so there is one worked example to copy.

The SCHEME name is unaffected and stays lowercase: `@"aontu:system"`
loads the model, `$.aontu.System` is where its content lands, and a
source name is not a path. Write this as `models.aontu`:

<!-- test: scenario aontu-models -->
<!-- test: file models.aontu -->
```aontu
@"aontu:profile"

aontu: Lang: { lang:"ocaml" template: { marker:"(*-" close:"*)" ext: [ml] } }
```

<!-- test: run -->
```sh
$ aontu models.aontu
{
  "aontu": {
    "Lang": {
      "indent": {
        "unit": " ",
        "width": 2
      },
      "lang": "ocaml",
      "template": {
        "close": "*)",
        "ext": [
          "ml"
        ],
        "marker": "(*-"
      }
    }
  }
}
```

A name the engine does not serve is refused, and the refusal names
the set. Write this as `nope.aontu`:

<!-- test: file nope.aontu -->
```aontu
@"aontu:nope"
```

<!-- test: run -->
```sh
$ aontu nope.aontu
[aontu/multisource_not_found]: source not found: aontu:nope (the language-supplied models are aontu:gen, aontu:lang/markdown, aontu:lang/text, aontu:num, aontu:profile, aontu:system, aontu:view)
...
$ echo $?
1
```

**`aontu:profile`** is the schema of a language profile: a language
declared as data, which `aontu template` and `aontu fmt` read through
`--profile`. It carries the language's `lang`, an `indent`, optionally
the comment forms, and the `template` block below. A profile is data
and only data. Its root is not `type()`-marked, because a profile is
read through generation; `$.aontu.Profile` names the schema with
`type()`, so naming it neither generates it nor asks a document to fill
it, and `$.aontu.Lang` is where one lands.

**A profile is where a language is configured.** Its `template` block
names the marker a generator written in that language carries and the
extensions that marker belongs to, so `aontu template` and `aontu fmt`
read one file rather than repeating a `--marker` flag. A marker carries
its own closer after a space where the opener does not imply one, which
is what reaches a block comment the engine has never seen:

<!-- test: skip the file it configures is the reader's own language -->
```aontu
aontu: Lang: template: { marker:"(*-" close:"*)" ext: ["ml" "mli"] }
```

**`aontu:lang/text`** and **`aontu:lang/markdown`** are the two bundled
profiles. `text` is `lang: "text"` and an indent of two spaces, and
nothing else; `markdown` is that plus what markdown has of its own, the
HTML comment form and the template marker its files write,
`<!--- … -->`. A language the bundled pair does not cover writes its own
profile and passes it with `--profile`.

Every bundled model is **experimental** until the vocabulary can be
versioned by canon-hash.

### The `aontu:system` vocabulary

Ports, components and relations need no syntax: they are schemas, and
one set of them ships with the engine. Write this as `system.aontu`:

<!-- test: scenario std-system -->
<!-- test: file system.aontu -->
```aontu
@"aontu:system"

services: {
  auth: $.aontu.System.Service & {
    ports: http: protocol: http
    dependedOnBy: relate() & [path($.services.billing)]
  }
  billing: $.aontu.System.Service & {
    dependsOn: relate($.aontu.System.Service) & inverse(dependedOnBy) & acyclic() & [
      path($.services.auth)
    ]
  }
}
```

<!-- test: run -->
```sh
$ aontu system.aontu
{
  "aontu": {
    "System": {}
  },
  "services": {
    "auth": {
      "dependedOnBy": [
        "$.services.billing"
      ],
      "kind": "service",
...
```

| Schema | Says |
|--------|------|
| `$.aontu.System.Port` | one end of a connection: `direction` (default `in`) and an optional `protocol` |
| `$.aontu.System.Component` | a node with `ports`, each of which is a `Port` |
| `$.aontu.System.Service` | a Component whose `kind` is `service` |
| `$.aontu.System.Semver` | a version as an ordered tuple, `[major minor patch pre-release build]`, with the tail defaulted: `[1]` is `[1 0 0 "" ""]` |

**`Semver` is a list, not a string and not a map.** A version is
compared rather than read, and comparison runs component by component
from the left, an order a list has and the other two do not: `"1.10.0"`
sorts below `"1.9.0"` as text, and a map has no order of its own to
compare along.

**The tail is defaulted**, so a version may be written as short as it
is meant: `[1]` is `[1 0 0 "" ""]`, and `[1 2]` is `[1 2 0 "" ""]`. The
arity is five, so a sixth element is refused (`[aontu/constraint]`).
Write this as `version.aontu`:

<!-- test: scenario aontu-system-semver -->
<!-- test: file version.aontu -->
```aontu
@"aontu:system"
v: $.aontu.System.Semver & [1]
pre: $.aontu.System.Semver & [1 2 3 "alpha.1"]
```

<!-- test: run -->
```sh
$ aontu version.aontu
{
  "aontu": {
    "System": {}
  },
  "pre": [
    1,
    2,
    3,
    "alpha.1",
    ""
  ],
  "v": [
    1,
    0,
    0,
    "",
    ""
  ]
}
```

The two string parts differ in three ways:

- **Both are checked by grammar, not by pattern.**
  [semver.org 2.0.0](https://semver.org) spells each as dot-separated
  identifiers, which as a pattern is a quantified group holding a
  quantifier, the one shape `re()` refuses outright
  (`constraint_pattern`, for backtracking exponentially; see
  [The constraint algebra](#the-constraint-algebra)). The vocabulary
  carries an ABNF grammar for each instead and applies it with
  `parse()`, so `"beta_1"`, `"alpha..1"` and `"01"` are all refused
  (`[aontu/empty]`) where an alphabet pattern admitted the last two.
  The two grammars are members of the model in their own right,
  `semverPreRelease` and `semverBuild`, hidden so a schema's grammar
  does not generate into the document it checks, and lower-case because
  the case of a bundled key says whether it names a type. See
  [grammars](#grammars-abnf-and-parse).
- **The two grammars differ where the spec does.** A wholly numeric
  pre-release identifier may not carry a leading zero, because
  pre-releases are compared numerically; a build identifier may,
  because build metadata is never compared. So `[1 0 0 "01"]` is
  refused, `[1 0 0 "0alpha"]` stands, and so does
  `[1 0 0 "" "001"]`.
- **Build metadata comes last.** The spec says it MUST be ignored when
  determining precedence, and last is the one position where a
  comparison that walks the tuple from the left can stop before it
  without leaving a hole.

Leading zeroes need no rule in the numeric parts: they are integers, and
`01` is not a distinct integer literal, so the spec's "MUST NOT contain
leading zeroes" is impossible to write there rather than merely
forbidden.

`@"aontu:system"` is **bundled with the engine** (no filesystem, no
package store) so it resolves under every include capability
except `'none'`, which denies every include by definition. It is
**experimental** until the vocabulary can be versioned by canon-hash.

Two of its behaviours are the language rather than the vocabulary:

- **A preferred member is one enum member, with the default role.**
  `direction: *in | out | inout` is a true enum-with-default under the
  admission gate: unset generates `in`, `out` and `inout`
  override, and any other value is refused (`[aontu/empty]`). A
  vocabulary that wants an open field says so with a `| any` (or
  `| string`) branch.
- **`Service` is written out rather than as `$.aontu.System.Component & {kind:
  service}`.** A reference from one member of an included file to
  another does not survive the include, so each schema states itself;
  `$.aontu.System.Component & $.aontu.System.Service` still meets exactly as you would
  expect.

Everything here is ordinary unification, so an author who wants a
different vocabulary writes one the same way, and nothing in the
language knows these names.

### The `aontu:num` sized numbers

The sized numbers are names, not keywords: `@"aontu:num"` defines the
integer types CUE builds in and `Float32` under `$.aontu.Num`, each
one `type()`-marked, so naming one neither generates it nor asks the
document to fill it. A bare `int8` is still the string `"int8"`.

| Name | Admits | From | To |
|------|--------|------|----|
| `Int8` | `integer` | -128 | 127 |
| `Int16` | `integer` | -32768 | 32767 |
| `Int32` | `integer` | -2147483648 | 2147483647 |
| `Int64` | `integer \| biginteger` | -9223372036854775808 | 9223372036854775807 |
| `Int128` | `integer \| biginteger` | -2^127 | 2^127 - 1 |
| `Uint8` | `integer` | 0 | 255 |
| `Uint16` | `integer` | 0 | 65535 |
| `Uint32` | `integer` | 0 | 4294967295 |
| `Uint64` | `integer \| biginteger` | 0 | 18446744073709551615 |
| `Uint128` | `integer \| biginteger` | 0 | 2^128 - 1 |
| `Float32` | `number` | -3.4028234663852886e38 | 3.4028234663852886e38 |

The 64-bit and 128-bit bounds are past 2^53, so the model writes them
as exact `0d` literals, the lower one `-0d…`, and admits a
`biginteger` beside an `integer`. `Float32` bounds the magnitude only: a
constraint cannot say a precision, so `16777217`, which a float32
rounds, is admitted.

Each name is an ordinary value, so a project narrows one in a name of
its own. Write this as `sizes.aontu`:

<!-- test: scenario aontu-num -->
<!-- test: file sizes.aontu -->
```aontu
@"aontu:num"

Port: type($.aontu.Num.Uint16 & min(1))

listen: $.Port & 8080
retries: $.aontu.Num.Uint8 & 3
offset: $.aontu.Num.Int64 & -0d9223372036854775808
ratio: $.aontu.Num.Float32 & 0.25
kind: int8
```

<!-- test: run -->
```sh
$ aontu sizes.aontu
{
  "aontu": {
    "Num": {}
  },
  "kind": "int8",
  "listen": 8080,
  "offset": -9223372036854775808,
  "ratio": 0.25,
  "retries": 3
}
```

A value past a name's bound is refused, and the frame shows the
bound in the model. Write this as `wide.aontu`:

<!-- test: file wide.aontu -->
```aontu
@"aontu:num"

level: $.aontu.Num.Int8 & 200
```

<!-- test: run -->
```sh
$ aontu wide.aontu
[aontu/constraint]: Cannot unify values at path $.level
...
 Cannot unify value: integer&min(-128)&max(127) with value: 200
  --> aontu:num:6:36
...
$ echo $?
1
```

### Declared relations

A relation is declared AT ITS FIELD: `relate(t)` says the field's values
are tree addresses and flows `t` into every target, and the two
GRAPH ATOMS declare the properties that hold over the whole edge set:

```aontu
a: dependsOn: relate() & inverse(usedBy) & acyclic() & [path($.b)]
b: usedBy: relate() & [path($.a)]
```

```json
{"a": {"dependsOn": ["$.b"]}, "b": {"usedBy": ["$.a"]}}
```

- **`acyclic()`**: the edges under this relation must have no cycle.
  The error names the nodes the cycle runs through, closing back on
  the first.
- **`inverse(<name>)`**: for each `a --dependsOn--> b`, `b` must carry
  `a` under `<name>`, as an edge of that relation. The error names the
  exact missing entry. Writing the inverse **for** you is generation,
  not validation, and is not done here.
- The `target` half of the old declaration is `relate(t)` itself: the
  type flows into each far end at the site, so a conflict or a hole is
  an ordinary located evaluation error.

A constraint met with `relate()` meets the relation's value as any meet
does, whichever is written first. So `relate() & path & [path($.a)]` is
an `error`, as `path & [path($.a)]` is, and
`relate() & len(min(2)) & [path($.a)]` refuses its one address. A
constraint on each address goes in the value's spread,
`relate() & [&: re("sa$")]`, which holds each element, one another list
brings as well as one it writes, and each such element is a link, so
`t` flows into its target and `acyclic()` and `inverse()` read it as an
edge. An alias in the spread stands for the value it names, so
`[&: %Addr]` beside `%Addr = re("sa$")` holds its elements as links
too.

The atoms are **lattice-inert, deliberately.** Both properties are
global and non-monotone: an acyclic graph becomes cyclic when one more
edge unifies in, and an inverse that is present becomes absent when the
far side is narrowed. The lattice guarantee is that more information
never falsifies what has already been observed, so a constraint that
could be true and then false is not one the lattice may hold. During
unification the atoms only ride the field's value, as `meta()` does,
and leave it unchanged: a path into the value, or a `+` over an
address, reads what it would read without them. Canon writes them
after the value, `acyclic()` first and then each `inverse()` in name
order, and writes an atom given twice once. The relation checks read
the declarations and the edges from the value generation writes,
taking the predicate from the key where each atom meets the value, so
an atom met with nothing declares as one met with a relation does.
Generation takes a default, so a default's edges are edges and an atom
in it declares, and an arm generation doesn't take brings neither, as
an alternative the document refused doesn't. A disjunction that
prefers no arm generates only where its arms write alike, and then the
checks read each arm. The verdict lands at
GENERATION (where no more information can arrive) as a located
`relation_cycle` or `relation_inverse_missing` at the offending edge,
exactly as an unmet sizing atom refuses. `aontu vet` reads the same
verdict where the document generates, so a broken atom there is
`invalid` with that finding, and it judges no graph of a document that
waits or already refuses. `aontu relations <file>`
reports the same findings without generating, and the library exposes
`relationCheck(src)`. The closure question (does `a` reach `b` at any
remove?) is a separate verb, [`aontu reaches`](reference-api.md#aontu-reaches).

In the definition, `relate(t)` reads as the relation kind, `relKind` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean): an address, or
a list or a map of addresses nested to any depth, so a string, a number
or `true` where an address must be is an `error`. Each leaf of the
value is a link, which `Decls.withRefers` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean) reads, the leaf's
address read from the relation's own position. The
definition reads `acyclic()` and `inverse(k)` as absence carrying the
atom, `callTerm` and `inverseOf` in `spec/Aontu/Verdict.lean`, so each
rides the value it meets and changes nothing in it, and an
`inverse` whose argument, read by value, is no name is an `error`. What the atoms ask
is `Holds` in [`spec/Aontu/Graph.lean`](../spec/Aontu/Graph.lean), over
the edges the document writes (`Val.edges`) and the atoms it declares
(`Val.graphDecls`), and `vetG` is the verdict that judges them:
`invalid` where the document generates and its graph breaks an atom.
Rows from gj0 on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv)
hold both engines to the verdict, rows from rl0 on to the relation
kind, and rows from rh0 on to a constraint met with `relate()` and to a
spread over the value's addresses. Data writes no address, so whatever
the template, a relation refuses data that writes a list of anything,
the spelling `"$.a"` among them, and passes an empty list, in the rows
from rl84 on. No row holds a relative address at a leaf of a list or a map,
which the engines read from different places
([#492](https://github.com/aontu-lang/aontu/issues/492),
[#493](https://github.com/aontu-lang/aontu/issues/493)).

There is no reserved `relations:` key: a document that writes one has
written ordinary data. The tree is user space at every level.

For the working recipes see
[Check relations](how-to/check-relations.md) and
[Query reachability](how-to/query-reachability.md); the live version,
with its checks, is [use-cases/12-relations](../use-cases/12-relations/).


## Scalar types: `semver` `date` `time` `datetime` `duration` `uuid` `uri` `ipv4` `ipv6` `email` `bytes`

A scalar type is a kind of its own whose values a grammar reads from
text. There are eleven:

| Type | A value is | Its grammar |
|------|------------|-------------|
| `semver` | a version by Semantic Versioning 2.0.0 | `grammar/format/semver.abnf` |
| `date` | a calendar date, RFC 3339's `full-date` | `grammar/format/date.abnf` |
| `time` | a time of day, RFC 3339's `full-time` | `grammar/format/time/` |
| `datetime` | an instant, RFC 3339's `date-time` | `grammar/format/date-time/` |
| `duration` | a length of time, RFC 3339's `duration` | `grammar/format/duration.abnf` |
| `uuid` | a UUID, RFC 9562's string form | `grammar/format/uuid.abnf` |
| `uri` | an absolute URI, RFC 3986's `URI` | `grammar/format/uri.abnf` |
| `ipv4` | an IPv4 address, RFC 2673's dotted quad | `grammar/format/ipv4.abnf` |
| `ipv6` | an IPv6 address, RFC 4291's text form | `grammar/format/ipv6.abnf` |
| `email` | a mailbox, RFC 5321's `Mailbox` | `grammar/format/email.abnf` |
| `bytes` | a sequence of bytes, written in an encoding of RFC 4648 | `grammar/format/base64.abnf`, `base64url.abnf` or `hex.abnf` |

Each type has a call of its own name, which makes a value from text.
The call is the literal form of the kind, so canon writes a value as
the call around its canonical text:
`datetime("2026-02-28T09:30:00+01:00")` canons as
`datetime("2026-02-28T08:30:00Z")`. A value generates as its canonical
text, a JSON string:

```aontu
due: date("2026-02-28")
at: datetime("2026-02-28T09:30:00+01:00")
v: semver("1.10.0-rc.1")
```

```json
{ "at": "2026-02-28T08:30:00Z", "due": "2026-02-28", "v": "1.10.0-rc.1" }
```

The call refuses text outside the grammar, written or computed, as
`scalar_text`. An argument that isn't text is `func_arg`, and so is a
kind such as `string`. A constraint such as `min(1)`, or a choice whose
arms hold different texts, is `invalid-arg`, and a default is read as
its text, so `date(*"2026-01-01")` is a date. The call on a value of its
own type answers that value.

The call with no argument, or the bare word, is the **kind**: the set
of all the type's values. The word is the kind in every file, whatever
version the file states, and only where a value is written, as every
[keyword](#scalar-kinds-types) is: `date: 1` is a key named `date`.
Each kind sits directly under `any`, not under `string`, and no two of
them meet: `date & datetime` and `string & date` each refuse as
`scalar-type`. A string never becomes a value of a scalar type.
`date & "2026-02-28"` refuses as `no_scalar_unify`, and
`date("2026-02-28") & "2026-02-28"` refuses as `scalar_kind`. A string
in data is checked by `format`, which reads the same grammar under the
format's name: `format("date-time")` for a `datetime`, the name of
its encoding for `bytes`, `format("base64")`, `format("base64url")` or
`format("hex")`, and the type's own name for each of the others, such
as `format("uuid")`. The name is written in quotes, since the bare word
is the kind: `format(uuid)` refuses as `name_kind`.

Two values of a type are equal when their canonical texts are equal,
and two that differ refuse as `scalar_value`. `neq` and `unique` read
that equality. Each type orders its values, and the bounds, `sort`,
`least` and `greatest` read that order:

```aontu
v: semver("1.10.0") & min(semver("1.9.0"))
top: greatest([semver("1.9.0") semver("1.10.0-rc.1") semver("1.10.0")])
```

```json
{ "top": "1.10.0", "v": "1.10.0" }
```

Two values can share a place in the order and still differ, as
`semver("1.2.3+a")` and `semver("1.2.3+b")` do. `sort` keeps them in
the order the bag holds them, and `least` and `greatest` answer the
first of them. A bag that mixes the kinds, or mixes one with text or
numbers, has no order: `sort` refuses it as `sort_domain`, and `least`
and `greatest` refuse it as `invalid-arg`.

A bound of a type, and `neq` of a value of it, implies the type and
refuses a value of any other kind. Two bounds at one place in the order
keep the text that sorts first, so a residual has one canonical form. A
range is found empty when its ends cross, not when no value lies
between them: `above(date("2026-01-01")) & below(date("2026-01-02"))`
holds no date, and it waits for one rather than refusing. The string
constraints (`re`, `format`, a string bound, and `empty()`) admit no
value of a scalar type, and `len` admits a `bytes` value alone, whose
length is its count of bytes. A call on text, such as `upper` or
`split`, refuses a value as `func_arg`. `+`, `join` and the `replace`
of an `emit` body read a value as its text, as they read a path, so
`"" + date("2026-02-28")` is the string `"2026-02-28"`, which a call on
text takes.

A scalar type takes no [output option](#the-standard-options) but
`custom`. Its value always generates its canonical text, so
`semver("1.0.0-rc.1") & gen({ case:"upper" })` refuses as `gen_option`.
A `custom` expression still writes the output:
`semver("1.0.0-rc.1") & gen({ custom:upper(_) })` generates
`"1.0.0-RC.1"`.

`aontu jsonschema` writes a value as its text in `const`, with no loss.
It writes the kind as `"type": "string"` and records a loss, because
JSON Schema has no such type. For every type but `semver` and `bytes`
the schema also names the format, which a validator checks only when
it is asked to. For `bytes` it names the content encoding `base64`,
which JSON Schema only annotates. A bound is dropped, with a recorded
loss, and so is a `len` on `bytes`, because `minLength` and
`maxLength` count the characters of the text. `neq` writes the texts
it excludes under `not`.

### Versions: `semver`

`semver(s)` reads a version by
[Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html).
`semver("01.2.3")` has a leading zero, and `semver("1.2")` has no patch
number, so each is `scalar_text`. The canonical text is the text as
written.

Two versions are equal when their text is equal, so
`semver("1.2.3+a") & semver("1.2.3+b")` refuses as `scalar_value`.
Their order is precedence, by section 11 of the specification. The
numeric parts compare as numbers, a pre-release sits below its release,
and the build metadata takes no part. So two versions can share a place
in the order and still differ.

### Calendar dates: `date`

`date(s)` reads RFC 3339's `full-date`: a year from `0000` to `9999`, a
month, and a day that the month has in that year. `date("2024-02-29")`
is a date, and `date("2025-02-29")` is `scalar_text`. The canonical text
is the text as written, and two dates order by the calendar.

### Times of day: `time`

`time(s)` reads RFC 3339's `full-time`: hours, minutes and seconds, an
optional fraction of a second, and an offset from UTC, which is `Z`,
`+hh:mm` or `-hh:mm`. A `time` value is the time of day in UTC that the
text names. The canonical text applies the offset, wrapping at
midnight, and writes `Z`. A fraction loses its trailing zeros, and a
fraction of zeros is dropped with its point:

```aontu
a: time("09:30:00.500+01:00")
b: time("00:30:00+01:00")
```

```json
{ "a": "08:30:00.5Z", "b": "23:30:00Z" }
```

So `time("09:30:00+01:00") & time("08:30:00Z")` is one value. Two times
order by their time of day in UTC, from `00:00:00Z` to `23:59:60Z`. The
grammar reads a leap second, second `60`, only in the last minute of a
day in UTC, as RFC 3339 section 5.7 has it. A leap second sorts after
every other second of its minute.

### Instants: `datetime`

`datetime(s)` reads RFC 3339's `date-time`: a `full-date` and a
`full-time`, joined by `T`. A `datetime` value is an instant, and its
canonical text is that instant in UTC. The offset is applied, carrying
into the date, and `Z` is written. A fraction is written as a `time`
writes it, and a `t` or a `z` in lower case is written upper case:

```aontu
a: datetime("2026-01-01T00:30:00+01:00")
b: datetime("2026-12-31t23:59:60z")
```

```json
{ "a": "2025-12-31T23:30:00Z", "b": "2026-12-31T23:59:60Z" }
```

Two `datetime` values order by instant. An instant whose date in UTC
falls outside `0000-01-01` to `9999-12-31` has no canonical text. So
`datetime("0000-01-01T00:30:00+01:00")` is `scalar_text`, though
`format("date-time")` admits the string.

### Lengths of time: `duration`

`duration(s)` reads RFC 3339's `duration`, from its Appendix A: `P`,
then years, months, and days, then `T` with hours, minutes, and
seconds. A count of weeks stands alone. The grammar writes the units
largest first, and skips no unit between the first and the last. So
`duration("P1Y0M2D")` is a duration, and `duration("P1Y2D")` is
`scalar_text`. A duration has no fraction and no sign, and the
duration letters are read in either case and written upper case.

A duration is a number of months and a number of seconds, as XML
Schema 1.1 counts it. A year is 12 months, and a week is seven days. A
day is 24 hours, an hour is 60 minutes, and a minute is 60 seconds. A
month is no number of days, since months differ in length. So
`duration("PT60M")` and `duration("PT1H")` are one value, and
`duration("P1M") & duration("P30D")` refuses as `scalar_value`. The
canonical text writes years and months from the months, and days,
hours, minutes, and seconds from the seconds. It leaves out each unit
that is zero where the grammar lets it, and writes no length at all as
`PT0S`:

```aontu
a: duration("P1W")
b: duration("PT36H")
c: duration("P14M")
d: duration("PT0H0M")
```

```json
{ "a": "P7D", "b": "P1DT12H", "c": "P1Y2M", "d": "PT0S" }
```

One duration is at most another when it is not longer from the start
of any month. The days that a run of months spans are counted over the
Gregorian calendar's 400-year cycle, and a start later in a month gives
the same answer. One duration is below another when it is at most the
other, and shorter from the start of some month. A month spans 28 to 31
days, so a month is above `P28D` and below `P31D`, and it is neither at
most nor at least `P29D` or `P30D`. The order is partial, and each
reader of the order treats a pair that it does not place in its own
way:

- A bound admits a value only when the order places the value inside
  it, so `duration("P1M") & min(duration("P30D"))` refuses as
  `constraint`.
- Two lower bounds, or two upper bounds, that the order does not place
  against each other are both kept. `min(duration("P1M")) &
  min(duration("P30D"))` admits a duration at least as long as each.
- A lower bound and an upper bound that the order does not place admit
  nothing, and refuse as `constraint`.
- `sort` refuses a bag that holds two values the order does not place,
  as `sort_domain`.
- `least` refuses a bag with no member at or below every other, and
  `greatest` a bag with no member at or above every other, as
  `invalid-arg`.

```aontu
a: duration("P1M") & min(duration("P28D")) & max(duration("P31D"))
b: sort([duration("P1M") duration("PT36H") duration("P1W")])
```

```json
{ "a": "P1M", "b": ["P1DT12H", "P7D", "P1M"] }
```

Two durations can be as long as each other from every start, and still
differ: 400 years and 146097 days. Each is at most and at least the
other, neither is below the other, and the two are not equal.

### UUIDs: `uuid`

`uuid(s)` reads a UUID in the string form of RFC 9562, section 4: 32
hex digits in groups of 8, 4, 4, 4 and 12, joined by hyphens. Every
version and variant is read, and so are the nil and the max UUID.
Braces, a `urn:uuid:` prefix and the digits without their hyphens are
`scalar_text`. A UUID is its 128 bits, and its canonical text writes the
hex digits in lower case, as the RFC asks of output:

```aontu
a: uuid("F47AC10B-58CC-4372-A567-0E02B2C3D479")
```

```json
{ "a": "f47ac10b-58cc-4372-a567-0e02b2c3d479" }
```

Two UUIDs order by their canonical text, which is their order as
128-bit numbers.

### URIs: `uri`

`uri(s)` reads an absolute URI, RFC 3986's `URI` (section 3): a scheme,
a colon, a hierarchical part, and an optional query and fragment, in
ASCII. A relative reference, such as `/a/b`, is `scalar_text`, and
`format("uri-reference")` checks a string that may be one. An IPv6 host
is read without a zone.

The canonical text is the URI normalised by RFC 3986 section 6.2.2,
which holds for every scheme:

- The scheme and the host are written in lower case, and an IPv6 host as
  the `ipv6` type writes it.
- A percent-encoded unreserved character is decoded, and every other
  percent-encoding is written with upper case hex digits.
- The dot segments of a path that begins with `/` are removed, as
  section 5.2.4 removes them. A path with no authority that would then
  begin with `//` is written with `/.` before it, so the text is still
  a URI.

```aontu
a: uri("HTTPS://Example.COM/%7Euser/./a/../b")
b: uri("http://[2001:DB8:0:0:0:0:0:1]:8080/")
```

```json
{ "a": "https://example.com/~user/b", "b": "http://[2001:db8::1]:8080/" }
```

Nothing that depends on the scheme is applied, since the language keeps
no table of schemes. An empty path, an empty port and a default port
are kept, and so are the dot segments of a path that does not begin
with `/`, such as the `a/../b` of `urn:a/../b`. So
`uri("https://example.com")` and `uri("https://example.com/")` are two
values. Two URIs order by the code points of their canonical text, as
two strings do.

### IPv4 addresses: `ipv4`

`ipv4(s)` reads an IPv4 address in the dotted quad of RFC 2673, section
3.2: four decimal octets from `0` to `255`, joined by dots. An octet
with a leading zero is `scalar_text`, since some readers take `010` as
octal and others as decimal, and so are a prefix length and a hex
octet. Each octet has one spelling, so the canonical text is the text
as written. Two addresses order as 32-bit numbers, so `10.0.0.1` is
above `9.255.255.255`:

```aontu
v: sort([ipv4("192.0.2.10") ipv4("10.0.0.1") ipv4("9.255.255.255")])
```

```json
{ "v": ["9.255.255.255", "10.0.0.1", "192.0.2.10"] }
```

### IPv6 addresses: `ipv6`

`ipv6(s)` reads an IPv6 address in the text form of RFC 4291, section
2.2: eight groups of hex digits, `::` for a run of zero groups, and an
IPv4 address in place of the last two. A zone, such as `%eth0`, and
brackets are `scalar_text`. An address is its 128 bits, and its
canonical text is the one RFC 5952 recommends:

- Hex digits are written in lower case, with no leading zero in a group.
- The longest run of two or more zero groups is written `::`, the first
  of two runs as long, and a single zero group is written `0`.
- An IPv4-mapped address, in `::ffff:0:0/96`, writes its last two groups
  as a dotted quad, and any other address writes them in hex.

```aontu
a: ipv6("2001:0DB8:0000:0000:0000:0000:0000:0001")
b: ipv6("::FFFF:C000:0201")
c: ipv6("::192.0.2.1")
```

```json
{ "a": "2001:db8::1", "b": "::ffff:192.0.2.1", "c": "::c000:201" }
```

Two addresses order as 128-bit numbers. An IPv4-mapped address is a
value of the kind `ipv6`, and not the `ipv4` value it maps:
`ipv6("::ffff:192.0.2.1") & ipv4("192.0.2.1")` refuses as
`scalar_kind`.

### Mailboxes: `email`

`email(s)` reads a mailbox, RFC 5321's `Mailbox` (section 4.1.2), in
ASCII: a local part, `@`, and a domain or an address literal, in
brackets, of an IPv4 address or an IPv6 address tagged `IPv6:`. A
general address literal, a domain that ends in a dot and text beyond
ASCII are `scalar_text`; `format("idn-email")` checks a string that
holds an internationalised mailbox.

The canonical text writes the domain in lower case and the local part
as written, since only the host the domain names may read the local
part, and it may tell its cases apart. A quoted local part is written
as the text it quotes: bare where that text is a dot-string, and else
in quotes, with a backslash only before `"` and `\`. An address literal
is written as the `ipv4` or `ipv6` type writes the address, with the
tag `IPv6:`:

```aontu
a: email("Joe@EXAMPLE.COM")
b: email("\"joe.q\"@example.com")
c: email("joe@[ipv6:2001:DB8:0:0:0:0:0:1]")
```

```json
{ "a": "Joe@example.com", "b": "joe.q@example.com", "c": "joe@[IPv6:2001:db8::1]" }
```

So `email("Joe@example.com")` and `email("joe@example.com")` are two
values. Two mailboxes order by the code points of their canonical
text, as two strings do.

### Bytes: `bytes`

`bytes(s)` reads a sequence of bytes from text in base64, RFC 4648
section 4, with its padding. A second argument names the encoding of
the text, one of the three that [`encode` and
`decode`](#encodings-encode-and-decode) take: `"base64"`,
`"base64url"` or `"hex"`. The call reads each as `decode` reads it,
but the bytes need not be UTF-8. It admits exactly the texts that the
grammar of that name under `grammar/format/` admits, and it decodes a
text itself, with no step bound. A name outside the three refuses as
`encode_name`, before the text is read.

A `bytes` value is its bytes, whatever encoding spelled them. Its
canonical text is base64 with its padding, so canon writes the call
with one argument, and a value generates as that text:

```aontu
a: bytes("aGVsbG8=")
b: bytes("68656c6c6f", "hex")
c: bytes("_w", "base64url")
```

```json
{ "a": "aGVsbG8=", "b": "aGVsbG8=", "c": "/w==" }
```

So `bytes("aGVsbG8=") & bytes("68656c6c6f", "hex")` is one value. Two
values order byte by byte, each byte unsigned, and a value sorts before
a longer value that it begins. This is not the order of the base64
text: `bytes("/w==")`, the one byte `ff`, sorts after `bytes("aGk=")`.

`len` counts the bytes. It is the one string constraint that meets a
`bytes` value, and `bytes & len(5)` is the kind of five bytes:

```aontu
a: bytes("aGVsbG8=") & len(5)
b: sort([bytes("/w==") bytes("aGk=") bytes("")])
```

```json
{ "a": "aGVsbG8=", "b": ["", "aGk=", "/w=="] }
```

`encode(b, name)` writes the bytes of a value in an encoding, and
`decode` refuses a value as `func_arg`, as a call on text does. `+` and
`join` read a value as its text, so `bytes("aGk=") + bytes("aGk=")` is
the string `"aGk=aGk="`. `bytes("")` is the empty sequence, and the
kind admits it, where `string` admits no empty text. A text of any
length reads, in time linear in its length, so the canonical text of
every value reads back as that value.

## Marks: `type` and `hide`

Marks are boolean flags carried on a value (set by `type()` / `hide()`,
or propagated by conjunction):

- A **type**-marked value is schema/metadata.
- A **hide**-marked value is intentionally excluded from output.

In both cases, **a map field whose value is type- or hide-marked is
omitted when the enclosing map is generated**, while still participating
in unification. A bare marked value at the top level still generates
(`type(1) & number`→`1`). `copy()` clears both marks and any seal of
what it copies, a referenced node or a literal, making the result
emittable and open again:

```aontu
x: type({})
x: y: 1
a: copy($.x)
```

```json
{"a":{"y":1}}
```

Generation leaves out a marked member even while its value still waits
on a call that nothing settles, such as a `match` on a field the data
never gives, as it would once the call resolves, and it leaves out a
list's marked element the same way:

```aontu
t: hide({ k:integer m:match(.k, 1, 2, 3) })
x: 1
```

```json
{"x":1}
```

A member no mark holds still waits, and so does a copy of the marked
member that the output holds, so `x: $.t` in place of `x: 1` is
`incomplete`.

A check or a call [over a field that's still a
kind](#cross-field-bounds-and-residuation) waits in a marked member too:
`t: type({ lo:integer hi:integer & min(.lo) })` generates `{}`.

A mark hides no error. A conflict in a marked value, or a path in it
that names nothing, is refused with the meet written inside the mark or
beside it: `type({ s:integer u:.t }) & { s:"a" }` is `no_scalar_unify`,
as `type({ s:integer u:.t } & { s:"a" })` is.

A meet carries the marks of both its sides, whichever side's value it
answers, so a mark met with `any` marks the value it meets:

```aontu
a: { x:1 y:2 } & { x:hide(any) }
b: integer & hide(integer)
```

```json
{"a":{"y":2}}
```

A spread copies its template to each member without the marks written
around it, which belong to the template and not to its members. A mark
on a field of the template belongs to that field, so each member's
field takes it. A copy lifts it with the other marks, for the members it
copies and for those the use adds:

```aontu
a: { &: hide({ n:1 }) } & { x: {} }
b: { &: { n:hide(1) m:2 } } & { y: {} }
c: $.b & { z: {} }
```

```json
{"a":{"x":{"n":1}},"b":{"y":{"m":2}},"c":{"y":{"m":2,"n":1},"z":{"m":2,"n":1}}}
```

**A type is a definition, and its instances are closed.** The
statements at the type's own path extend it (`T: type({ a:1 })` and
`T: { b:2 }` is one definition with both keys), but a copy taken by
reference is an instance, and it admits nothing the definition does
not declare, at any depth:

```aontu
T: type({ x:integer n:y:integer })
T: z: string
a: $.T & { x:1 n:y:2 z:"s" }
```

```json
{"a":{"n":{"y":2},"x":1,"z":"s"}}
```

whereas `a: $.T & { w:1 }` is refused as `closed`. A definition meant
to be extended by its instances says so with `open()`: `type(open({
... }))`, or an `open()` on the one subtree that may grow. `open($.T)`
lifts the seal on a single instance.

A member may compute from one that only an instance supplies, and each
instance computes its own:

```aontu
T: type({ gross:.net + 2 net:integer })
a: $.T & { net:10 }
b: $.T & { net:20 }
```

```json
{"a":{"gross":12,"net":10},"b":{"gross":22,"net":20}}
```

**A mark belongs to the field its wrapper was written at**. A reference
to a `type()`/`hide()`-marked value copies the value with the marks
cleared, and that holds however the wrapper resolves: a reference that
lands on a still-unresolved `type()`/`hide()` call waits for it to
resolve at its *own* field rather than copying the call, so the marks
can never be re-stamped at the referring site. In particular `m:
hide(pack(...))` hides the field `m` exactly as `hide({literal map})`
does (the generated children stay usable downstream (`out: pack($.m,
{got:_})` emits their values)) and a `type()`-marked alias referenced
inside another `type()` body constrains the referring field without
suppressing its emission.

In the definition, `type()` and `hide()` are riders, `ride` in
[`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean) with the call and
no record, so a marked value admits what its value admits, as
`judge_ride_iff` states, and a mark rides every meet, as both engines
read it. `Output` in
[`spec/Aontu/Output.lean`](../spec/Aontu/Output.lean) generates from a
term's visible part, `Val.visible`, in which a marked member of a map is
optional and holds anything: the output leaves the member out, and the
member still meets the data at its key. Without the fill, `vet` asks
the data to be an instance of the schema's visible part. A trial beside
a marked member reads it, as a `match` does: `nof(1, {a: 1, z: 2})`
admits `{a: 1, z: hide(2)}` in the definition (`Val.told`) and in both
engines, while `contains`, `rest`, `len` and `unique` try the members the
output holds. A reference
reads a body with its marks cleared at every depth, `Val.unmark` in
[`spec/Aontu/Names.lean`](../spec/Aontu/Names.lean), and a reference to
a name whose body carries `type()` meets the copy with `Val.restrict`
in [`spec/Aontu/Alias.lean`](../spec/Aontu/Alias.lean): a sealed map
declaring the keys the body's maps declare, each optional and
restricted in turn, and a sealed list the same by position. The seal
follows a selection to the result it makes and stops at a disjunction
or a preference, as it does at a kind and at a name. A recursive name
takes none, as both engines read it.

A list holds no position for an element a mark of its own leaves out,
so `[hide(1), 2]` admits `[2]` and refuses `[1, 2]`, and a `key()` in a
later element reads the index that element takes. The element is
still read: one that's a conflict, alone or met with the list's
spread, makes the list a conflict where it stands, so `[hide(1 & 2),
3]` is an error and an arm holding it drops. A disjunction of marked
arms carries no mark and holds its position, while one whose other
arms are dead carries its live arm's. A copy of the list, through a
path or a name, leaves the element out too: with
`%T = [hide("h"), "k"]`, `v: %T` is `["k"]`. The definition drops the element
as `resolveD` reads the list and as `Val.unmark` copies it,
`Decls.markClashes` finds the conflict, and rows hl0 on of
[`test/spec/def-verdict.tsv`](../test/spec/def-verdict.tsv), gl0 on
of [`test/spec/def-gen.tsv`](../test/spec/def-gen.tsv) and n57 on of
[`test/spec/def-alias.tsv`](../test/spec/def-alias.tsv) hold both
engines to it.

`move(p)` hides its source with the same mark. In the definition,
`Decls.withMoves` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean)
meets the schema with `hide(any)` at each path a `move` the reading
makes reads, and the call reads as `pref` of the value the path names,
`Val.prefer`, so the document generates the value once, at its new
place. A `move` in an arm no selection takes, or in a template no
member instantiates, is never made and hides nothing, as in both
engines: the value a `move` makes carries the name of its path
(`Rider.move`), and `Decls.movesMade` reads the names the normal form
holds, carried through what a call, a selection, a `filter` or a
generator makes of a moved value (`Val.rideMoves`), so
`b: add(move($.a), 2)` hides `a` too. What a call or a container inside
the argument reads isn't moved: `move(upper($.y))` and
`move(close({b: $.y}))` leave `y`. A `move` in a declaration's body
hides its source too, whether a reference reads the body or not. The definition reads a rider around the path through, and
a variable in the path names the member its value spells. A path into
a list's element hides a member inside the element, as both engines
hide it. A `move` of the element itself drops it from the output in
both engines, as a marked element holds no position there, though
`vet` still reads the element's position, in the definition as in both
engines, so the output fails `vet` against its own document, which
[#668](https://github.com/aontu-lang/aontu/issues/668) tracks. Rows
mv0 on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold
both engines to it. Data that sets the copy of a path under a
rider splits the engines, which
[#486](https://github.com/aontu-lang/aontu/issues/486) tracks.

## Annotations: `meta`

`meta(v, ...r)` annotates a value without changing it. The value
unifies exactly as `v` does, generation is unchanged, and each record
`r` rides the result through meets, reference copies and spread
applications, as a `deprecate()` record does:

```aontu
port: meta(*8080|integer, { title:"Port" description:"The listen port" })
```

```json
{"port":8080}
```

A record is a map of concrete data under any keys, so any metadata
can ride a value:

```aontu
port: meta(*8080|integer, {
  title: "Port"
  owner: { team:"platform" channel:"#platform" }
})
```

```json
{"port":8080}
```

A record that is not a map, or that holds anything but concrete data,
such as a kind, a spread, an optional key or a preference, refuses the
call with `func_arg`. A call needs at least one record. What a key
means is for the reader of the record to say: the language server
reads `title` and `description`, and the JSON Schema export reads the
keys of the table below.

**Records meet as their union.** Where two records reach one value,
each key holds every value either record holds, in canon order. The
meet never refuses, gives one answer in either order, and changes
nothing when the same record arrives twice: `meta(number, {title:
"b"}) & meta(1, {title: "a"})` has the canon
`meta(1,{"title":"a"},{"title":"b"})`. `deprecate()` records meet the
same way, their values in the order of the strings themselves.

The definition states the union as `Record.union` in
[`spec/Aontu/Annotation.lean`](../spec/Aontu/Annotation.lean):
`Record.unionTexts_comm` proves it the same in either order, and
`Record.unionTexts_idem` that a record arriving twice changes nothing.
Rows rd0 on of [`test/spec/def-gen.tsv`](../test/spec/def-gen.tsv)
hold both engines to the canon it gives.

**A disjunction keeps each member's record.** A member that fails
takes its record with it, and a member dropped as a duplicate of
another leaves its record on the one that stays, at every depth, so `1 |
meta(1, {title: "a"})` and `meta(1, {title: "a"}) | 1` both have the
canon `meta(1,{"title":"a"})`. A preference dropped for a twin of a
lower rank does the same: `*meta(1, {title: "a"}) | **meta(1, {title:
"b"})` keeps both titles on `*1`.

**A trial schema keeps its record.** The arguments of `nof`, `when`,
`contains` and `must` are tried against a value and add nothing to it,
so a record inside one stays with the atom: `nof(1, meta(number,
{title: "n"})) & 1` is `1`.

**Canon writes the call back**, outermost and after `deprecate()`, one
record per layer, the first holding each key's first value, so that a
reparse unions them back. It renders a record wherever its value sits:
a field, an item, a disjunction member, a preference, a spread, a trial
schema, and the document's root. The hash form includes every record,
so changing one changes the canon-hash.

`vet`, `subsume` and `breaking` read through a record. The language
server's hover shows the text a value's `title` keys hold, in bold,
then the text its `description` keys hold. `aontu jsonschema` writes
these keys as the JSON Schema keywords of the same meaning, which
`aontu jsonschema import` reads back as the same keys
([JSON Schema](reference-api.md#aontu-jsonschema)):

| key | written as | when it holds |
|---|---|---|
| `title`, `description`, `format`, `contentEncoding`, `contentMediaType` | the keyword of its name | a string |
| `comment` | `$comment` | a string |
| `readOnly`, `writeOnly` | the keyword of its name | a boolean |
| `examples` | `examples` | a list |
| `default`, `contentSchema` | the keyword of its name | any concrete data |
| `dynamicRef` | `$dynamicRef` | a string |

A key of the table that holds another kind of data is not written. Any
other key is written as a keyword of its own name, unless JSON Schema
gives that name a keyword of its own, and then it is not written either.
Neither is a loss, since a record changes nothing its value admits.
The importer writes a keyword JSON Schema does not name as a key of
its own name.
`dynamicRef` annotates nothing: the importer writes it on a reference
it read from a `$dynamicRef`, and the exporter writes that reference
back as one where the export reads it the same.

In the definition `meta()`, `deprecate()` and `ident()` are one form,
`ride` in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean), which
carries its record, the members of a map of data, and judges every
datum as its value does, `judge_ride_iff` in
[`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean). A path, a
declared default and the kind that gives a meet its parent read through
a rider as well. A rider and its value are below each other in the
order, `ride_le_iff` and `le_ride_iff` in
[`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean).

## Identity: `ident`

`ident(v, r)` declares an alias's value with a record that only the
declaration carries. The importer writes there the identity a JSON
Schema gave the schema, and the exporter reads it back:

```aontu
%item = ident(integer, { id:"https://example.com/item.json" anchor:"item" })
count: %item & 3
```

```json
{"count":3}
```

The record `r` is a map of concrete data under any keys, and a record
that is not one refuses the call with `func_arg`. The JSON Schema
export reads the identity from four of them, each holding a string:
`id`, the schema's identifier, `anchor`, its anchor, `dynamicAnchor`,
its dynamic anchor, and `defs`, the `$defs` key it was declared under.

**Only an alias declaration carries it.** `ident()` is the value of a
declaration, or one term of the meet that is that value, which is how
two declarations of one name meet their identities, as a union.
Anywhere else, a field, an item or the value a value-prefix declaration
is written on, it refuses with `ident_place`.

**A copy carries no identity.** A reference to the alias copies the
value without the record, as it copies without `type()` and `hide()`
marks, so no value in the tree has an identity and two uses never meet
one. The identity is in no canon and no hash.

`aontu jsonschema` writes the identity on the alias's definition: `$id`,
`$anchor` and `$dynamicAnchor`, and the `defs` key as the definition's
name, or on the schema itself where the definition is the whole schema
([JSON Schema](reference-api.md#aontu-jsonschema)), and every other key
as a keyword of its own name on the definition. What JSON Schema cannot
hold is not written, and is no loss: an
identifier a `$ref` inside the definition would resolve against, an
anchor its resource already holds, one of the four holding anything but
a string, a JSON Schema keyword, a
keyword the definition writes already, and a key the declarations gave
several values.

In the definition a reference reads a declaration's value without its
identity, `Val.unident` in [`spec/Aontu/Names.lean`](../spec/Aontu/Names.lean),
which takes off the `ident()` at the value's top or on a term of its
top meet and keeps one inside it. An `ident()` anywhere else, in a
schema, inside another `ident()` or deeper in a body, is out of its
place, and `Decls.identMisplaced` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) makes it an
`error`, as both engines answer. It reads the text, so it holds a
declaration that no reference reads to that place too.

## Output options: `gen`

`gen(spec)` says how the value it meets is written where the document
is generated. It is written as a term of a meet, beside the value or
beside its type:

```aontu
price: float & gen({ significant:2 })
price: 3.14159
```

```json
{"price":3.1}
```

`spec` is one map of concrete data, the record. A string is the
record's `form`, so `gen("key")` is `gen({ form:"key" })`. A record
that is neither, or that holds anything but concrete data, refuses the
call with `func_arg`. The call answers an `annotation`: `any` carrying
the record. So the meet leaves the value as it is, and the record goes
to the result of every meet, as a `meta()` record does. `gen(spec)`
alone generates nothing, as a constraint alone generates nothing.

### The record rides the value

A reference copies the record, a spread applies it to each member, and
a preference keeps it for the value that overrides it. A value computed
from an annotated one is a new value and carries none:

```aontu
style: type({ money:gen({ significant:2 }) })
price: $.style.money & 3.14159
same: $.price
more: add($.price, 1)
text: "about " + $.price
```

```json
{"more":4.14159,"price":3.1,"same":3.1,"text":"about 3.14159"}
```

Only generation reads the options. A reference, a call, `+`, a
constraint, `vet`, and `subsume` all read the value.

### Two annotations unify their records

Two annotations on one value unify their records as maps, so the
result is the same in whatever order they are written. Records that
disagree refuse the meet with `gen_conflict`:

<!-- test: scenario gen-records -->
<!-- test: run -->
```sh
$ echo 'x: 1.5 & gen({ significant:2 }) & gen({ significant:3 })' | aontu
[aontu/gen_conflict]: Cannot unify values at path $.x
...
$ echo $?
1
```

This is where an output record differs from a `meta()` record, which
meets as a union and never refuses. A record that says nothing is no
record, so `gen({})` is `any`. A default written out is a statement:
`gen({ significant:"all" })` and `gen({ significant:2 })` disagree.

### The standard options

Each type of value has a standard set of options. The sets are the
bundled model [`aontu:gen`](#the-bundled-vocabularies):

<!-- test: quote aontu/gen/gen.aontu -->
```aontu
aontu: Gen: type({
  Number: close({
    significant: *"all"|integer & min(1)
    places: *"all"|integer & min(0) & max(4096)
    as: *"number"|"string"
    custom?: any
  })
  String: close({
    case: *"verbatim"|"upper"|"lower"
    empty: *"keep"|"omit"
    custom?: any
  })
  Boolean: close({ as: *"boolean"|"number"|"string" custom?:any })
  Null: close({ empty: *"keep"|"omit" custom?:any })
  Path: close({ form: *"verbatim"|"absolute"|"pointer"|"key" custom?:any })
  Typed: close({ custom?:any })
  Map: close({
    keys: *"verbatim"|"camel"|"dot"|"kebab"|"pascal"|"path"|"snake"|"text"|"title"|"upper"
    empty: *"keep"|"omit"
    custom?: any
  })
  List: close({ empty: *"keep"|"omit" custom?:any })
})
```

| Type | Set | Options |
|------|-----|---------|
| `number`, `integer`, `float`, `biginteger`, `bigdecimal` | `Number` | [`significant`](#numbers-significant-and-places), [`places`](#numbers-significant-and-places), [`as`](#a-number-as-a-string) |
| `string` | `String` | [`case`](#strings-case), [`empty`](#empty-values) |
| `boolean` | `Boolean` | [`as`](#booleans-as) |
| `null` | `Null` | [`empty`](#empty-values) |
| `path` | `Path` | [`form`](#addresses-form) |
| a [scalar type](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes), such as `semver` | `Typed` | none |
| `map` | `Map` | [`keys`](#map-keys), [`empty`](#empty-values) |
| `list` | `List` | [`empty`](#empty-values) |

Every set also has [`custom`](#a-custom-expression), an expression
that writes the output.

Every other option has a default, and the default leaves the output as
it is without the option. Leaving `custom` out is its default. A set is
closed. A record must unify with the set
of its value's type, and one that does not refuses the meet with
`gen_option`, naming the type, its options, the record, and the option
refused:

<!-- test: run -->
```sh
$ echo 'name: "ada" & gen({ significant:2 })' | aontu
[aontu/gen_option]: Cannot unify values at path $.name
...
  type:     string
  options:  {"case":*"verbatim"|"upper"|"lower","custom"?:any,"empty":*"keep"|"omit"}
  record:   {"significant":2}
  refused:  significant
...
$ echo $?
1
```

The type is known for a scalar, a scalar kind, a map, a list, and the
kinds `map` and `list`. An annotation on anything else waits. The
numeric kinds share `Number`, so a field typed `number` writes an
integer and a float by one record. An annotation meets each arm of a
disjunction, and an arm of a type that refuses the record drops, as it
does under a constraint:

```aontu
x: (1.5|"a") & gen({ significant:1 })
```

```json
{"x":2}
```

So an annotation admits the values of the types that take its options
and no others. `vet` reads it so: against `x: gen({ significant:2 })`,
the data `x: "ada"` is `invalid`.

Only a path has an option named `form`, so the string given to `gen`
writes a path. On a value of another type it is refused as any option
the type does not have: `"ada" & gen("upper")` is the record
`{ form:"upper" }` on a string, and a string's case is `case`.

### Numbers: `significant` and `places`

`significant: n` writes a number at no more than `n` significant
digits, and `places: n` at no more than `n` digits after the point.
The default of each, `"all"`, writes every digit. `places` takes a
count from 0 to 4096, the most places a number in the language shows.

The number rounded is the decimal the number shows: an integer's own
digits, a bigdecimal's coefficient and scale, and for a float the
shortest decimal that reads back as it, which is what generation
prints. A tie goes to the even digit. The result stays in the number's
own leaf: a float is the double nearest the rounded decimal, the exact
leaves round exactly, and an integer is written digit for digit. Write
the numbers as `round.aontu`:

<!-- test: scenario gen-significant -->
<!-- test: file round.aontu -->
```aontu
a: 3.14159 & gen({ significant:2 })
b: 1234.5 & gen({ significant:2 })
c: 0.25 & gen({ significant:1 })
d: 0.35 & gen({ significant:1 })
e: 0d1234.5 & gen({ significant:2 })
f: 999999999999999104 & gen({ significant:15 })
```

<!-- test: run -->
```sh
$ aontu round.aontu
{
  "a": 3.1,
  "b": 1200,
  "c": 0.2,
  "d": 0.4,
  "e": 1200.0,
  "f": 999999999999999000
}
```

`c` and `d` are ties: `0.25` goes down to the even `2` and `0.35` up to
the even `4`. `e` keeps the one place a bigdecimal always renders. `f`
rounds to a number no double holds, and its digits are written as they
are.

A float whose rounded decimal is beyond the largest double is refused
where it is generated, with `float_overflow`. Rounding to places
cannot overflow.

`places` rounds by the same rule. Write the numbers as `places.aontu`:

<!-- test: file places.aontu -->
```aontu
a: 3.14159 & gen({ places:2 })
b: 2.675 & gen({ places:2 })
c: 24 & gen({ places:2 })
d: -0.004 & gen({ places:2 })
e: 0d24.456 & gen({ places:0 })
f: 1.2451 & gen({ significant:4 places:2 })
```

<!-- test: run -->
```sh
$ aontu places.aontu
{
  "a": 3.14,
  "b": 2.68,
  "c": 24,
  "d": 0,
  "e": 24.0,
  "f": 1.25
}
```

`b` shows the digits `2.675`, a tie, and goes up to the even `8`. `c`
is an integer, which shows no digit after the point and is unchanged.
`d` rounds to zero, which is written with no sign. `e` keeps a
bigdecimal's one place.

`f` gives both options. A record that gives both rounds once, at
whichever of the two positions keeps fewer digits. Rounding twice
would write `1.24`: `1.2451` to four digits is `1.245`, a tie that the
number itself never met.

### A number as a string

`as: "string"` writes a number as a JSON string that holds the
characters the number would have been written with. With `places: n`
the string is the rounded number in plain decimal notation with
exactly `n` digits after the point, zeros added to make them. Write
the numbers as `wire.aontu`:

<!-- test: scenario gen-as-string -->
<!-- test: file wire.aontu -->
```aontu
price: number & gen({ places:2 as:"string" })
price: 24
tax: 0.30000000000000004 & gen({ places:2 as:"string" })
id: 0d123456789012345678901 & gen({ as:"string" })
far: 1e21 & gen({ as:"string" })
plain: 1e21 & gen({ places:0 as:"string" })
```

<!-- test: run -->
```sh
$ aontu wire.aontu
{
  "far": "1e+21",
  "id": "123456789012345678901",
  "plain": "1000000000000000000000",
  "price": "24.00",
  "tax": "0.30"
}
```

`price` and `tax` are the fixed form that [money is carried
in](how-to/carry-exact-money-over-json.md): no exponent, one spelling
for each amount, and never `-0.00`. The digits are those of the rounded
decimal, so `tax` shows no binary remainder. `id` reaches a reader that
parses every JSON number as a double with all its digits.

Only the string keeps a trailing zero. A number that either engine
writes has none: `price` without `as` is written `24`.

### Booleans: `as`

`as: "number"` writes `true` as `1` and `false` as `0`, and
`as: "string"` writes `"true"` and `"false"`.

### Strings: `case`

`case: "upper"` writes a string as [`upper`](#uppers-stringnumber-start-integerbiginteger-len-integerbiginteger--string)
answers it, and `case: "lower"` as `lower` does. The document keeps the
string as it was written, for every reference, pattern, and comparison.

### Empty values

`empty: "omit"` leaves an empty value out of the map or list that holds
it. The empty values are `""`, `null`, a map that writes no member, and
a list that writes no element. Write the record as `user.aontu`:

<!-- test: scenario gen-empty -->
<!-- test: file user.aontu -->
```aontu
user: name: "ada" & gen({ case:"upper" })
user: active: true & gen({ as:"number" })
user: nick: "" & gen({ empty:"omit" })
user: tags: [] & gen({ empty:"omit" })
user: note: null & gen({ empty:"omit" })
user: prefs: { theme:null & gen({ empty:"omit" }) } & gen({ empty:"omit" })
```

<!-- test: run -->
```sh
$ aontu user.aontu
{
  "user": {
    "active": 1,
    "name": "ADA"
  }
}
```

Emptiness is judged on what is written. `prefs` holds one member, which
is left out, so `prefs` writes no member and is left out too. A value
that is not empty is written whatever the option says, and a list
closes up over an element that is left out.

An [optional key](#optional-keys-) already leaves out a value that
generates an empty map or list. `empty: "omit"` says the same of a
required key, and of `""` and `null`, which an optional key keeps.
Nothing holds the root of a document, so a root that is left out
generates nothing, as a hidden root does, and the command prints
`null`.

### Addresses: `form`

A [`path`](#first-class-paths-pathp) is written as its text. `form` chooses the
notation. A string given to `gen` is the form, so `gen("key")` is short
for `gen({ form:"key" })`. Write the addresses as `links.aontu`:

<!-- test: scenario gen-form -->
<!-- test: file links.aontu -->
```aontu
fs: etc: {}
fs: hosts: {
  a: path(..etc)
  b: path(..etc) & gen("absolute")
  c: path(..etc) & gen("pointer")
  d: path(..etc) & gen("key")
  e: path(..etc) & gen({ form:"key" })
}
```

<!-- test: run -->
```sh
$ aontu links.aontu
{
  "fs": {
    "etc": {},
    "hosts": {
      "a": "..etc",
      "b": "$.fs.etc",
      "c": "/fs/etc",
      "d": "etc",
      "e": "etc"
    }
  }
}
```

`"absolute"` writes the address from the root, `"pointer"` writes that
address as a JSON Pointer (RFC 6901), and `"key"` writes its last
segment, the form a foreign key takes. A pointer writes a key that
holds `~` or `/` as `~0` or `~1`, as the standard does. The default, `"verbatim"`,
writes the text the document wrote. A relative address is resolved
from the place its value is generated at, by the rule
[`relate()`](#checked-links-relatet) resolves one by, and a link's
address is the one `relate()` resolved. So a reference that copies a
relative address writes the absolute form of the copy's own place.

A relative address that climbs past the root has no absolute form.
`"absolute"` and `"pointer"` refuse it where it is generated:

<!-- test: run -->
```sh
$ echo 'x: path(..b) & gen("absolute")' | aontu
[aontu/gen_address]: Cannot resolve value at path $.x
...
  address:  ..b
...
$ echo $?
1
```

### Map keys

`keys: s` writes each key of a map as
[`nom(key, s)`](#nomname-string-style-stringlist-acronyms-list--stringmap)
answers it. The styles are `nom`'s: `camel`, `dot`, `kebab`, `pascal`,
`path`, `snake`, `text`, `title`, and `upper`. Write the order as
`order.aontu`:

<!-- test: scenario gen-keys -->
<!-- test: file order.aontu -->
```aontu
order: { orderId:7 shipTo:"Cork" lines: [unitPrice:2] } & gen({ keys:"snake" })
```

<!-- test: run -->
```sh
$ aontu order.aontu
{
  "order": {
    "lines": [
      {
        "unitPrice": 2
      }
    ],
    "order_id": 7,
    "ship_to": "Cork"
  }
}
```

The style applies to the map's own keys. A map inside it, as in
`lines`, is written by a record of its own. A key that holds no word,
such as `_`, is written as it is. The members are written in the order
of the keys that are written.

Two keys that would be written as one key are refused where the map is
generated:

<!-- test: run -->
```sh
$ echo 'o: { a_b:1 aB:2 } & gen({ keys:"snake" })' | aontu
[aontu/gen_key_clash]: Cannot resolve value at path $.o
...
  written as:  a_b
  one:         aB
  other:       a_b
...
$ echo $?
1
```

### A custom expression

`custom` holds an expression that writes the output. The hole
[`_`](#the-placeholder-_) in it stands for what the value writes
without it, and the output is what
[`apply`](#applyv-any-template-f-any--any) makes of that. Write the
values as `custom.aontu`:

<!-- test: scenario gen-custom -->
<!-- test: file custom.aontu -->
```aontu
fs: etc: {}
fs: hosts: up: path(..etc) & gen({ form:"key" custom:"urn:node:" + _ })

price: 24 & gen({ places:2 as:"string" custom:"EUR " + _ })
tags: ["a" "b"] & gen({ custom:join(_, ",") })
note: null & gen({ custom:"none" })
link: path($.fs.etc) & gen({ form:"pointer" custom: { href:"#" + _ rel:"up" } })
```

<!-- test: run -->
```sh
$ aontu custom.aontu
{
  "fs": {
    "etc": {},
    "hosts": {
      "up": "urn:node:etc"
    }
  },
  "link": {
    "href": "#/fs/etc",
    "rel": "up"
  },
  "note": "none",
  "price": "EUR 24.00",
  "tags": "a,b"
}
```

The record's other options are applied first, so the expression has
what they write: `up` is given the address as its key, and `price` the
number as its fixed string. A map or a list is given as what it
writes, its members by their own records and its keys in their style,
which is how `tags` joins its members. What the expression gives is
generated, and that is the output: a string, a number, a map, or
anything else a document generates. An expression that generates
nothing writes nothing, and `empty` is judged last, on the output.

What the expression is given is data, read as a document reads JSON.
So a number arrives by the rule a literal is read by: a whole number
is an integer where the integer leaf holds it and a biginteger where
it does not, a bigdecimal stays exact, and any other number is a
float. A float that writes no fraction, such as `2.0`, is the integer
`2` to the expression.

A value in the expression that the engine refuses where it is written,
such as an elided value or the bare `50%`, is refused with its own code
and framed there. Its path is the field's, then `custom`, then its
place in the expression, so `v: 1 & gen({custom: {b: 50%}})` fails at
`$.v.custom.b`, wherever the call stands.

The expression stands alone. It reads the hole and nothing else of the
document, so a reference in it names nothing, and `key()` is not the
member's key. It is written in the `gen` call's own map: a hole in a
map elsewhere is one nothing binds, so a record reached by reference
can give only a `custom` with no hole. An expression that gives no
output is refused where the value is written, and the report names the
expression, what it was given, and what stopped it:

<!-- test: run -->
```sh
$ echo 'x: "ada" & gen({ custom:$.prefix + _ })' | aontu
[aontu/gen_custom]: Cannot resolve value at path $.x
...
  custom:      $.prefix+_
  given:       "ada"
  stopped by:  no_path
...
$ echo $?
1
```

A document's own generation checks the output as it checks the
document, so a relation the expression declares `acyclic()` that loops
gives no output, stopped by `relation_cycle`.

The expression is part of the record as it is written. Two records
whose expressions differ are refused with `gen_conflict`, and canon
writes it: `"ada"&gen({"custom":upper(_)})`.

### What reads an option

An option is read where the document is written, and nowhere else.
Every reading that is not the output reads the value: a reference, a
call, `+`, a constraint, a size, a fold, a containment, the test that
every arm of a disjunction generates alike, `vet`, `subsume`, a view,
and the JSON Schema export.

```aontu
m: { a:"" & gen({ empty:"omit" }) b:1 } & len(2)
l: [1.26 & gen({ significant:2 }) 2.5] & contains(1.26)
```

```json
{"l":[1.3,2.5],"m":{"b":1}}
```

`m` has two members for `len`, though one is left out of the output,
and `l` contains `1.26`, though it is written `1.3`. Two values that
differ are two values, though an option would write them alike, so
`(1.26|1.27) & gen({ significant:2 })` is an unresolved disjunction.

An option reads as its value too. A record that gives
`significant:$.precision` reads the number `precision` holds, whatever
record that number carries.

`vet` reads the value too. So it does not report what only writing
refuses: a key clash, an address with no absolute form, a rounding
that overflows, or a custom expression that gives no output.

### Canon, defaults and export

Canon writes the record after the value it rides, as the last term of
its meet whatever order the terms were written in:

```
3.14159&gen({"significant":2})
float&min(0)&gen({"significant":2})
gen({"significant":2})                               (on any)
meta(3.14159&gen({"significant":2}),{"title":"t"})    (inside the other riders)
*1.5&gen({"significant":1})|float&gen({"significant":1})
{"a":1}&gen({"empty":"omit","keys":"snake"})
path(.b)&gen({"form":"key"})                          (written gen("key"))
```

A disjunction holds no record of its own, so canon writes the record
on each arm, as the fifth line shows. A string given to `gen` renders
as its record, so the two spellings of one annotation have one canon. The hash form includes the
record, so two documents that generate differently never hash alike.

Two defaults of one rank that differ in their records are two
defaults, and clash as `pref_rank_clash` whichever is written first.

`aontu jsonschema` has no keyword for an output option and reports the
annotation as a loss. `subsume` and `breaking` read an annotation as
the value it rides. That is exact between two values of one type, and
it overstates an annotation alone: `subsume` answers `subsumes` for
`gen({ significant:2 })` over a string, which the meet refuses.

The definition holds a number's options in
[`spec/Aontu/Written.lean`](../spec/Aontu/Written.lean). `Number.rounded`
is the rounding: the decimal a number shows, `Number.digits`, rounded
once by `roundHalfEven` in
[`spec/Aontu/Arith.lean`](../spec/Aontu/Arith.lean) at the position
`Number.dropOf` gives, in the number's own leaf. `Number.rounded_isSome`
holds that only a float has a rounding its leaf does not hold, and
`Number.rounded_places_of_whole` that `places` leaves a whole number as
it is. `Number.written` is the string, and `fixedText` its plain form.
Rows gs0 and gw0 on of
[`test/spec/def-gen.tsv`](../test/spec/def-gen.tsv) hold both engines to
them.

The annotation itself is a term of the definition, in
[`spec/Aontu/Annotation.lean`](../spec/Aontu/Annotation.lean):
`Val.annotation` is `any` carrying the record, `Shape.takes` holds the
standard options of each type, and `Record.unify` unifies two records
as maps. `Val.heldTo` holds a value to its record, and
`admits_heldTo` proves that the result admits what the value admits,
of the types that take the record. `Val.staged` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) meets the
records each value carries, then holds each value to its own. A call
whose argument holds an annotation that conflicts is the schema's error
(`Decls.argClashes`), since both engines read each argument whole, and
`genOf` hands a written `nil` on unchanged. Rows an0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to it.

What a document writes is `outputW` in
[`spec/Aontu/Writing.lean`](../spec/Aontu/Writing.lean): `writeWith`
generates the staged form as `genWith` does, and `Data.writeBy` writes
each value by the record it carries, every option in this section but
`custom`. `Addr.resolveAt` resolves an address from the place the
document writes it at, and `writeWith_plain` proves that a term with no
annotation writes what it generates. Rows wa0 on of
[`test/spec/def-gen.tsv`](../test/spec/def-gen.tsv) hold both engines to
it. `custom` waits, and
[`test/spec/annotation-gen.tsv`](../test/spec/annotation-gen.tsv) holds
both engines to each other on it.

## Closed values: `close` / `open`

A **closed** map or list refuses any key/element not already present,
and so does every map and list beneath it: closing is recursive.
Narrowing an existing key is fine, and `open` lifts the seal, at every
depth too:

```aontu
a: close({ x:1 }) & { x:number }
b: open(close({ x:1 })) & { y:2 }
c: close(42)
```

```json
{"a":{"x":1},"b":{"x":1,"y":2},"c":42}
```

`close` on a scalar is a no-op (`c` above), and `close($.x)` closes a
copy of the referenced node, leaving the node itself as it was. Adding
a key or extending a list is refused, at any depth:

```
close({x:1}) & {y:2}            → error: closed
close([1,2]) & [1,2,3]          → error: closed
close({x:{y:1}}) & {x:{z:2}}    → error: closed
close({x:1}) & close({y?:2})    → error: closed
```

**A bare `close()` seals the place it stands at.** With no argument, the
call seals what every term at its place makes together, so `close() &
{b:1} & {c:1}` holds `b` and `c` and refuses a third key. A
[name](#aliases-) stands for what it's written as, so a bare `close()`
in its body is read where the name is used, and each use seals its own
value:

```aontu
%Y = close() & { b:1 }
x: %Y & { c:1 }
y: %Y
```

```json
{"x":{"b":1,"c":1},"y":{"b":1}}
```

`close(v)` seals `v` before the name meets anything, and a path copies a
value its place has sealed already. With `%C = close({b:1})` and
`z: close() & {b:1}` declared, and the `%Y` above:

```
%Y & {c:1} & close({b:1})       → error: closed
%C & {c:1}                      → error: closed
$.z & {c:1}                     → error: closed
```

Rows `bare-close-in-a-name` on of
[`test/spec/alias.tsv`](../test/spec/alias.tsv) and
`vet-bare-close-in-a-name-seals-the-meet` on of
[`test/spec/vet.tsv`](../test/spec/vet.tsv) hold both engines to it.

**A member of a closed map may read a member beside it.** A seal
changes which keys a map takes and nothing about the values it holds,
so a path inside it reads its sibling as it would with no seal, by a
relative path or by the whole one:

```aontu
a: close({ total:.price price:5 })
a: price: number
```

```json
{"a":{"price":5,"total":5}}
```

A member computed from one that only the data supplies waits for it: the
closed map meets the data first, and the seal reaches what the member
comes to.

```aontu
b: close({ size:string cost:match(.size, small, 5, 9) })
b: size: small
```

```json
{"b":{"cost":5,"size":"small"}}
```

The same holds inside `open()` and inside a rider, `meta()` or
`deprecate()`, and for `aontu vet`, where the data that settles the
sibling settles the member that reads it. The definition reads a path
through a seal and a rider as if neither were there (`Val.at` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean)), and rows q0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) and
`seal-member-reads-a-sibling` and `sealed-schema-over-its-data` on of
[`test/spec/seal.tsv`](../test/spec/seal.tsv) hold both engines to it.

An **optional** key the closed map does not declare is dropped rather
than refused: no instance of the closed map can hold it, so it adds
nothing. A required key is still refused, as the last line above shows,
and where both sides are closed each holds the other to its own keys,
so two closed maps keep only the optional keys both declare:

```aontu
a: close({ b:1 }) & { a?:number }
b: close({ a?:1 }) & close({ b?:2 })
```

```json
{"a":{"b":1},"b":{}}
```

An `open()` written inside a closed value holds its subtree open: the
close from above stops there, and only there.

```aontu
a: close({ x:open({ y:1 }) }) & { x:z:2 }
```

```json
{"a":{"x":{"y":1,"z":2}}}
```

The two spreads read differently under a seal. A closed **map** with a
spread is an exhaustive set of keys sharing a shape: `close({ &: T,
a:{}, b:{} })` admits `a` and `b`, each satisfying `T`, and refuses
every other key. A closed **list** with a spread admits elements, since
the spread declares every element: `close([&: integer])` is a list of
integers of any length, while `close([1,2])` has exactly two.

A spread's template is a level the seal reaches too. `close()` seals a
template written as a map or a list with the rest, so each member holds
the keys the template declares and no other, and
`close({ &: { x:number } })` is `close({ &: close({ x:number }) })`. A
member the closed value declares meets the sealed template as one a
later term adds does, so one that writes a key the template lacks is an
error. `open()` around the template holds it open, as it holds a
member, and `open()` around the whole value lifts the value's seal and
leaves the template's:

```aontu
a: close([&: { x:number }]) & [x:1]
b: open(close({ &: { x:number } })) & { k:x:1 }
c: close([&: open({ x:number })]) & [{ x:1 y:2 }]
```

```json
{"a":[{"x":1}],"b":{"k":{"x":1}},"c":[{"x":1,"y":2}]}
```

```
close([&: {x:number}]) & [{x:1, y:2}]             → error: closed
open(close({&: {x:number}})) & {k: {x:1, y:2}}    → error: closed
close({&: {x:number}, k: {y:2}})                  → error: closed
```

`close()` seals a template that arrives as it seals one written there.
One that's a name, a path or a variable, and one a meet or a call makes,
takes the seal where evaluation reads the value, with the keys it
declares by then, as a member that arrives one of those ways does.
`open()` holds such a template open, around the template or in the name's
own body, and a template that's a choice or a preference takes no seal
in any position, as a member that's one takes none:

```aontu
%Item = x: number
a: close([&: %Item]) & [x:1]
b: close([&: open(%Item)]) & [{ x:1 y:2 }]
c: close([&: %Item|string]) & [{ x:1 y:2 }]
```

```json
{"a":[{"x":1}],"b":[{"x":1,"y":2}],"c":[{"x":1,"y":2}]}
```

With `%Item = {x:number}` declared:

```
close([&: %Item]) & [{x:1, y:2}]                    → error: closed
close({items: [&: %Item]}) & {items: [{x:1, y:2}]}  → error: closed
```

`close(v)` written over such a term seals its own level whatever holds
it open, and stops beneath where `open()` holds: with
`%Deep = {x: {y:number}}`, `close(open(%Deep))` refuses a key beside `x`
and admits one beside `y`. A path's copy of a sealed value takes the
seal where the copy stands, its templates with it.

`copy()` lifts the seal from the templates too, and the copy takes a new
member and a new key in any member. The template still gives each member
its keys, and a seal written in the template stays:

```aontu
y: close({ &: { a:1 } b:a:1 })
x: copy($.y) & { b:c:2 m:d:3 }
```

```json
{"x":{"b":{"a":1,"c":2},"m":{"a":1,"d":3}},"y":{"b":{"a":1}}}
```

```
copy(close({&: {a:1}})) & {m: {a:2}}          → error
copy(close({&: close({a:1})})) & {m: {c:2}}   → error: closed
```

The definition's reader seals every literal map and list `close()`
holds, a template among them, and marks the seal on a term that arrives
(`sealed`, a rider of
[`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean)), which
`Val.arrived` in [`spec/Aontu/Alias.lean`](../spec/Aontu/Alias.lean)
applies once the expansion reads the term. A sealed literal that holds a
spread carries the seal the same way, which leaves the seals its
templates write apart from the one a copy lifts. Rows ct0 on, sw0 on and
co0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv), and
`close-seals-a-list-template` on of
[`test/spec/seal.tsv`](../test/spec/seal.tsv), hold both engines to it.

On a list, closing fixes the LENGTH: the elements it has can still be
narrowed (`close([1,number]) & [1,2]` is `[1,2]`), but no element can be
added past the end. A list is open by default, so `[1,2] & [1,2,3]` is
`[1,2,3]`, and `open(close([1,2])) & [1,2,3]` is too. A closed list
keeps its length when it meets a spread: each position takes the spread
and the result has none, so `close([1,2]) & [&: integer]` still refuses
`[1,2,3]`. Two closed lists of different lengths don't meet, so
`close([1,2,3]) & close([1,2])` is an error.

With no argument, `close()` and `open()` seal or unseal whatever map or
list they meet, and leave any other value as it is:

```aontu
a: close() & {}
b: close() & { x:1 } & { y:2 }
t: close({ x:1 })
c: open() & $.t & { y:2 }
```

```json
{"a":{},"b":{"x":1,"y":2},"c":{"x":1,"y":2},"t":{"x":1}}
```

`close()` folds last in a conjunct, so it closes the whole meet (`b`),
including terms written in other statements at the same key. `open()`
folds first, so it lifts a seal before anything is added (`c`). A
closed value reached later, through a reference or a separate map
merge, is closed exactly as `close({...})` is, and a child that
resolves later inside a closed value (a reference, a pending call) is
closed when it does. Unmet, `close()` does not generate.

A bare `open()` and a `close` written in one meet contradict each
other, since one lifts the seal the other sets. Such a meet is a
conflict where it stands, the error `seal_clash`, as `1 & 2` is one:

```aontu
a: open() & close({ x:1 })
```

At a place of its own the meet is an error, and in a disjunction only
the arm that holds it fails, so `(open() & close({x:1})) | string`
admits a string and nothing else. A `close()` with no argument clashes
the same way. Only the operands of one written meet clash, a meet in
parentheses among them, so `open() & ({x:1} & close())` is the same
error. A seal that arrives another way is still lifted: one a name or a
path brings (`open() & $.t`), as an included file does, one at a member
that two maps declare (`{x: open()} & {x: close({y:1})}`), and one a
spread's template reaches (`{m: close({y:1}), &: open()}`). Rows sx0 on of
[`test/spec/def-alias.tsv`](../test/spec/def-alias.tsv) hold both
engines and the definition to it.

A path beside a bare `close()` supplies its copy as one of the terms at
the place. With `b: {x: 1}`, `a: close() & $.b` seals `a` with the keys
`b` holds, and `vet` refuses data that adds another key to `a`. A bare
`open()` beside a path lifts a seal the copy carries.

A bare `close()` seals the value its place ends up with, whichever call
made it. Beside a `copy`, `super` or `pref` call it takes the keys the
call's argument declares, so `a: close() & copy($.b)` seals `a` as
`a: close() & $.b` does. A path that copies a place sealed either way
copies it sealed: with `c: $.a`, `vet` refuses data that adds a key to
`c`, and `c: open() & $.a` lifts the seal. This is ruling 98, and rows
sv0 on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold
both engines and the definition to it.

A bare `close()` seals what a call makes at the place the same way.
Beside `each`, `pack`, `apply`, `maybe`, `filter`, `sort`, `pick`, `at`,
`emit` or `match`, it waits for what the call makes and seals it with
the other terms at the place:

```aontu
a: close() & each([1], { x:1 })
```

`vet` admits `{"a": [{"x": 1}]}` here and refuses a key more in the
element and an element more. The directive can stand on either side of
the call or in a statement of its own. A literal beside the call adds
its keys before the seal sets, so `a: close() & each([1], {x: 1}) &
[{z: 3}]` admits `[{"x": 1, "z": 3}]`. The directive seals a `match`
that reads its own place with the arm it takes: `a: close() & {kind:
string} & match($.a.kind, "p", {p: 1}, {q: 2})` admits `{"kind": "p",
"p": 1}` and refuses the other arm's key. A bare `open()` at the place, or
`open(v)` around the call or its template, lifts the seal from the
members and leaves the length. Rows sb0 and se0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
and the definition to it.

A bare `close()` seals its place at every depth, whatever made the
value there. The seal reaches a call or a path beneath the sealed place
once its value arrives, so with `a: close() & {m: each([1], {x: 1})}`,
`vet` refuses a key more in the element `m` holds and an element more,
as it does for `a: close() & {m: [{x: 1}]}`. The same holds for `pack`,
`filter`, `sort`, `pick`, `at`, `emit`, `apply`, `maybe`, `match`,
`meta` and `copy`, and for a path, two levels beneath, at an element,
and in a spread's template. A member held open stays open: `open(v)`
around the call, a bare `open()` beside it, a path to a value written
`open(v)`, and a `copy` of either. This is ruling 128, and rows sk0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
and the definition to it.

**A type is closed for its instances.** A copy of a `type()`-marked
value taken by reference is an instance, and adds nothing at any depth,
while the type's own statements still extend it. See [Marks: `type` and
`hide`](#marks-type-and-hide).

A seal is the `closed` flag of a map or list term in [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean): `admits_map_iff` and `admits_list_iff` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean) refuse a member no key or position declares, `meetKey` drops an optional key a seal does not declare and holds a required one to `nil`, and `map_le` and `list_le` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean) carry the seal into the order.

The definition holds `open(v)` as the rider `Rider.opened` beside it:
`expandF` in [`spec/Aontu/Alias.lean`](../spec/Aontu/Alias.lean) reads
`v`, expanded, with every seal in it lifted (`Rider.reads`,
`Val.unseal`), and the seal on a `type()` value's copy stops at a term
held open (`restrictF`), at the copy's top and below it. A spread's
template keeps a seal written in it, as both engines keep it on a member
the data adds, and both engines lift it on a member the sealed map
declares, which the definition doesn't.

The definition holds a bare `open()` and a bare `close()` as directives
on their place, the riders `Rider.lifts` and `Rider.seals` over `any`,
which `Val.directed` in [`spec/Aontu/Alias.lean`](../spec/Aontu/Alias.lean)
reads once the expansion has read a term's names, before any meet. The
terms at a member are what each map at its parent declares for its key,
wherever the document writes it. `open()` holds each of them open, every
seal in it lifted, and then `close()` meets the place with the seal an
instance takes (`closeSeal`), read through every term held open at its
own level, so `close()` wins there and stops at a term held open beneath
it. The places beneath a place come first, so an `open()` lifts the seal
a `close()` beneath it makes, as `open(v)` does. A meet that writes a
bare `open()` beside a `close` never reaches that reading: it is `nil`
as the reader carries it, which `Val.readSeals` in
[`spec/Aontu/Clash.lean`](../spec/Aontu/Clash.lean) states, with the
operands it reads as `Val.operands`. A spread's template
reaches every member, so a member's place holds the template beside the
member's own terms, and the templates at a place stand together for the
members no term declares. A disjunction's arm is a place of its own. A
place whose terms
hold a disjunction or a lone preference and a directive, at the place or
beneath it, reads as one disjunction: each combination of the choices'
arms, met with every other term at the place, is a place of its own.
So a directive reaches every combination, and `close()` seals each
with the keys that combination declares, while the seal on an instance
still stops at a choice. A directive inside the argument of `copy`,
`super` or `pref` acts where the call's value lands: the call's place
reads the argument's shape, its maps and lists with their keys, so
`copy(close() & {x: 1})` stays sealed although `copy` lifts every seal
its argument writes.

A seal reads a `copy`, `super` or `pref` call beside it as the call's
argument (`Val.argOf`), and so does the seal on a definition's instance.
Where a path no round has read yet stands at a place a bare `close()`
seals, `Val.atPlace` leaves the directive on the term, since the keys
aren't known yet. A path that copies the place carries it, and
`Val.settle` applies it where the copy stands, as a seal on the value
and no directive, so a bare `open()` beside the copy lifts it as it
lifts any seal.

## Source loading `@"…"`

`@"path"` loads and parses another source file, then unifies the result
in place, so external files merge like any other value.
A `$` path in the loaded file reads from where the file lands, and an
address the file captures names its node in the output, as
[The root of a file](#the-root-of-a-file--and-) describes.

**`@` takes the string right after it, and nothing else.** What follows
the string meets or joins the loaded value as it would any other value,
so `@"./b.aontu" | 3` is `(@"./b.aontu") | 3`. Write the path as the
string itself: the engine refuses anything else straight after `@`, a
parenthesis, a number or a map, where it stands, as `include_operand`.
Write `base.aontu`:

<!-- test: scenario include-operand -->
<!-- test: file base.aontu -->
```aontu
host: "localhost"
port: integer
```

and meet it with a port in `main.aontu`:

<!-- test: file main.aontu -->
```aontu
server: @"./base.aontu" & { port:8080 }
```

<!-- test: run -->
```sh
$ aontu main.aontu
{
  "server": {
    "host": "localhost",
    "port": 8080
  }
}
```

Source files use the `.aontu` extension. A path whose last segment has
an extension names that one file. A path without one, `@"foo"`, names
three, and the first that is there is read:

1. `foo`, which is then refused, since a file with no extension has no
   reader;
2. `foo.aontu`;
3. `foo/index.aontu`.

No other file is looked for: not in a `node_modules` folder, nor in the
folders above, nor under another name. Where none of them is there, the
include is refused as `multisource_not_found`. A file an npm package
ships is included by its path, `@"./node_modules/dep/d.aontu"`, or
imported as [a package](#modules).

**The extension decides what the file is**, and it says which of four
things:

| extension | what it is |
|---|---|
| `.aontu` | **aontu source**: the language, with everything in it |
| `.json`, `.jsonld`, `.jsonc`, `.json5`, `.jsonic`, `.jsc`, `.toml`, `.yaml`, `.yml`, `.ini` | **configuration data**, read by that format's own parser |
| `.txt`, and whatever `--text-ext` or a package's `text_ext` names | **text**: the file's bytes, as one string |
| whatever `--bytes-ext` or a package's `bytes_ext` names | **bytes**: the file's bytes, as one `bytes` value |
| anything else | refused, by name |

The `.aon` spelling the language once accepted beside `.aontu` is
withdrawn: an include naming one is refused by its extension, and the
command line refuses an entry file spelled that way before reading it.

Every one of those formats maps onto JSON, which is why one word covers
them: a `.toml` file is a map of scalars, lists and maps, and so is the
`.aontu` file that unifies with it. What a data format does not get is
the language: a `&` in a YAML file is a YAML anchor, not a spread key,
because the YAML parser reads it, not this one.

Write `vocab.jsonld`:

<!-- test: scenario include-extension -->
<!-- test: file vocab.jsonld -->
```json
{"name": "aontu", "tags": ["config", "types"]}
```

and load it from `main.aontu`:

<!-- test: file main.aontu -->
```aontu
schema: @"./vocab.jsonld"
```

<!-- test: run -->
```sh
$ aontu main.aontu
{
  "schema": {
    "name": "aontu",
    "tags": [
      "config",
      "types"
    ]
  }
}
```

### Text: `.txt` and `--text-ext`

A `.txt` file is read as **one string**. Nothing parses it, so nothing
in it can mean anything, which is what makes it the safe third
category. Write `notes.txt`:

<!-- test: file notes.txt -->
```
Deploy freezes over the holiday period.
```

and load it as a value in `main.aontu`:

<!-- test: file main.aontu -->
```aontu
notes: @"./notes.txt"
```

<!-- test: run -->
```sh
$ aontu -c main.aontu
{"notes":"Deploy freezes over the holiday period.\n"}
```

The result is an ordinary string, so the language's string operations
reach it and a schema can constrain it: `notes: string & len(1)`
holds, and `upper(@"./notes.txt")` uppercases the file.

**Other extensions need an allowance.** `--text-ext md,sql` reads those
as text too, for a project that keeps its prose in `.md` or its queries
in `.sql`. Every verb but `help`, `explain`, `init`, `lsp` and `mcp`
takes it. An extension is ASCII letters and digits, and its dot is
optional (`--text-ext .md`). Two limits: an extension the table
already names keeps its meaning, so `--text-ext toml` does not re-read
TOML as a string; and `.js` stays refused however the flag is spelled.
A package names the extensions its own includes read as text in its
`pkg.aontu` instead, as [Bytes: `--bytes-ext`](#bytes---bytes-ext)
shows.

A config file in any of those formats reads the same way. Write
`server.toml`:

<!-- test: file server.toml -->
```toml
port = 8080
hosts = ["a", "b"]
```

and hold it to a schema in `main.aontu`:

<!-- test: file main.aontu -->
```aontu
port: integer
hosts: [string]

@"./server.toml"
```

<!-- test: run -->
```sh
$ aontu main.aontu
{
  "hosts": [
    "a",
    "b"
  ],
  "port": 8080
}
```

**A format's own semantics are the ones that apply.** INI has no types,
so `port=8080` read from a `.ini` is the string `"8080"`, and a schema
wanting a number has to say so. A malformed config file refuses the
whole document rather than becoming an empty value under the key that
included it.

Every other extension (and a name with no extension at all) is
refused by name rather than guessed at. Put rows in `rows.csv`:

<!-- test: file rows.csv -->
```
port,host
8080,local
```

and ask for it in `main.aontu`:

<!-- test: file main.aontu -->
```aontu
rows: @"./rows.csv"
```

<!-- test: run -->
```sh
$ aontu main.aontu
[aontu/include_extension]: include not readable: ./rows.csv (extension: .csv)
...
$ echo $?
1
```

A guess would be worse than the refusal, and it was: read as text, a
vocabulary became a string that a schema then validated nothing
against; read as aontu, prose became a parse error at a line nobody
wrote. Both exited 0. Reading a file as text is a category the table
now *names* (that is what `.txt` is) and the difference is that it is
stated rather than a fallback for whatever the table failed to
recognise.

```
@"./foo.aontu"                       → {"f":11}            (top level)
a:@"./foo.aontu"                     → {"a":{"f":11}}      (nested)
car:@"./car.aontu" car:{wheels:4}    → merges loaded + local
@"foo"                           → {"f":11}            (implicit .aontu)
```

To see the merge, write `foo.aontu`:

<!-- test: scenario include -->
<!-- test: file foo.aontu -->
```aontu
f: 11
```

a second file, `car.aontu`:

<!-- test: file car.aontu -->
```aontu
doors: 2
```

and an entry file, `main.aontu`, loading both:

<!-- test: file main.aontu -->
```aontu
@"./foo.aontu"
car: @"./car.aontu"
car: wheels: 4
```

<!-- test: run -->
```sh
$ aontu main.aontu
{
  "car": {
    "doors": 2,
    "wheels": 4
  },
  "f": 11
}
```

A **relative** path resolves against a configurable base directory: the
`aontu` CLI sets it to the entry file's directory, and the Go API exposes
it via `NewWithBase` (the TypeScript API via the `path` option). A
relative load *inside* a loaded file resolves against **that file's own
directory**, so a chain of files (a → b → c) each resolves relative to
itself. Absolute paths ignore the base. A path is read from the
filesystem, or under a `{mem}` [trust profile](trust.md) from the
virtual files it holds, by the same three names. A conflict between a loaded
value and a local one is a normal unification
error.

**An include without a key meets the map that holds it**, so what it
loads there must be a map. A file whose value is a scalar or a list is
refused as [`map`](reference-errors.md#class-conflict), as `{b: 1} & 1`
is. A text include and a bytes include are refused there the same way.

In the definition, a document declares each source it can load as a
term, under `@` and the source's name, which no document can write:
aontu's own term for a source in the language, the term `Data.term`
makes of data, or a string for text, so that the definition reads no
file.
`Decls.loaded` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean)
reads each load in place before anything else reads the document. It
reads the name with `loadPath`, from the directory of the source that
writes the load, and reads the source's own loads in from there. A
module import names the source the calling program supplies for the
import as written, a pin with it, and a `/`, so that the module's own
loads read from the module's path; which source the import names, and
whether a pin or a lock agrees with it, the tools decide, as the next
section describes. A source the document declares no term for, a module the
tools can't resolve among them, an extension the table refuses, and a
source the chain of loads already holds, a cycle, each leave the load
unmade, which makes the document an `error` wherever the load stands,
even in an arm a selection leaves out. The definition reads a source
that declares a name whole wherever it lands (`Decls.readLoad`), as
[Aliases](#aliases-) says: its names are its own under a key, in a list
or in an arm as at the root, and a name whose body reads `$` reads the
root of the landing each use stands in (`Decls.landedAt`). Such a body
is also read once where its source lands, so a path in it that names
nothing there is an error even when nothing uses the name
(`Decls.landingChecks`). A destructure takes the names where it stands, so it loads anywhere. Rows
from lf0 on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv)
hold both engines to these, rows from lu0 and wf0 on to a load below
the root, and rows from lm0 on to module imports. The definition doesn't
yet read an extension `--text-ext` or a package's `text_ext` adds to
those read as text, or one `--bytes-ext` or a package's `bytes_ext`
names to be read as bytes.

### Bytes: `--bytes-ext`

A file whose contents are no text, such as a key or an image, is read
as **one `bytes` value**: `--bytes-ext png,der` reads those extensions
so. The file's bytes are read directly, with no grammar. Write
`seal.bin`:

<!-- test: scenario include-bytes -->
<!-- test: file seal.bin -->
```
hello
```

and load it in `main.aontu`:

<!-- test: file main.aontu -->
```aontu
seal: @"./seal.bin"
hex: encode($.seal, "hex")
```

<!-- test: run -->
```sh
$ aontu --bytes-ext bin -c main.aontu
{"hex":"68656c6c6f0a","seal":bytes("aGVsbG8K")}
```

The value is the one `bytes("aGVsbG8K")` makes, so the type reads it
as it reads any other ([Bytes: `bytes`](#bytes-bytes)): `len` counts
its six bytes, the bounds order it, and an empty file is `bytes("")`.
No bound limits the file, as none limits a text include. Its canonical
text, a `bytes()` call, reads back whatever the file's size.
Every verb that takes `--text-ext` takes `--bytes-ext`, with the same
limits: an extension is ASCII letters and digits, its dot is optional,
an extension the table names keeps its meaning, and `.js` stays
refused. An include reads a file one way, so an extension named by
both flags is a usage error.

**A package names its own.** A package lists the extensions its own
includes read as text, `text_ext`, and as bytes, `bytes_ext`, with the
limits of the flags, in its `pkg.aontu`:

<!-- test: file pkg.aontu -->
```aontu
pkg: { path:"corp.example/seal" bytes_ext: ["bin"] }
```

<!-- test: run -->
```sh
$ aontu -c main.aontu
{"hex":"68656c6c6f0a","seal":bytes("aGVsbG8K")}
```

An include written in one of the package's files, of a file inside the
package, reads by those lists with no flag, and the package's archive
admits files of those extensions. The lists reach nothing outside the
package, and a consumer's `--text-ext` and `--bytes-ext` reach no
package it imports, so a package reads its files the same way
wherever it's used. A list that holds something other than an
extension, or an extension in both lists, is `package_ext` at the
include that needs them. [What pkg.aontu
declares](reference-packages.md#what-pkgaontu-declares) has the fields.

### Modules

An import whose path is **domain-shaped** is a module import rather than
a file path. A local file says so with a `./`, `../` or `/` prefix:

```
service: @"corp.example/schemas/service"
frozen:  @"corp.example/schemas/service#aon1-4vJemVYtWFR2mQeN…"
legacy:  @"alias:legacy"
local:   @"./fragment.aontu"
```

**Every reference says what it is.** The first segment of a package
path contains a dot and the path carries no version: compatibility is
computed at publish, so the major left the name. `alias:<name>` names
an alias the project's package file declares, and resolves by lookup,
never by shape. A bare reference whose last segment carries an
extension the include table knows is refused with `module_local` and
the message `local files need a ./ prefix`, because `config.json`
routes here now and was a file before.

**Shape routes; validity refuses.** A path that routes here becomes a
directory on every platform the toolchain runs on, so it is checked
before anything is built from it: no element may be empty, begin or
end with `.`, or be a reserved device name (`nul`, `con`, `com1`…), and
the path is bounded in length and element count.

```
module path: corp.example/../schemas (an element begins or ends with ".")
```

**Uppercase is escaped on disk.** `corp.example/Widgets` and
`corp.example/widgets` are two identities and, on a case-insensitive
filesystem, one directory, so an uppercase letter is written
`!`+lowercase in every store. The written path stays the identity.

**Evaluation never touches the network.** A module resolves from local
stores only: `aontu_meta/vendor/` in the project that declares
`pkg.aontu`, and in every project enclosing it, then the user cache under
`aontu/pkg`, which is consulted only when the expected canon-hash is
known, because that hash is its key. A module in neither store names
the step that fixes it:

```
module not fetched: corp.example/schemas/service (run: aontu sync)
```

**A package that moved refuses.** A package's own file may declare
`moved: <new path>`; an import of the old path is refused with
`module_moved`, naming the destination, and nothing follows it. A name
that came to mean something else without saying so would be the failure
the naming convention exists to prevent.

**The package file and the lockfile are ordinary aontu.** `pkg.aontu`
declares the package's own path, entry and version, what it depends on,
and whether it may be published:

```aontu
pkg: path: "corp.example/schemas/service"
pkg: version: "1.4.2"
pkg: main: "service.aontu"

dep: "corp.example/schemas/common": v: "1.0.0"
publish: public
```

A `pkg.aontu` that does not evaluate refuses the import that reads it,
as [`package_invalid`](reference-packages.md#what-pkgaontu-declares),
and is never read as declaring nothing.

`aontu_meta/pkg-lock.aontu` is machine-written in **canonical form**: a
line for each entry, sorted by key, so a diff names the packages that
moved, and (its leaves being scalars) the whole is valid JSON.
Each entry carries three pins with distinct roles: `archive` certifies
*these are the bytes*, `manifest` certifies *this is what the publisher
signed*, and `canon` certifies *this is the meaning that was reviewed*:

<!-- fmt: keep a lock file, shown as the tool writes it -->
```aontu
{"lock":{
"corp.example/schemas/service":{"archive":"sha256:9127…","canon":"aon1-4vJe…","manifest":"sha256:f72c…","v":"1.4.2"}
}}
```

Only the canon pin can be checked by evaluation alone, and it is the
one an import checks: by unifying the module **standalone** and
comparing its [canon-hash](#canonical-form):

```
module integrity: corp.example/schemas/service expected aon1-4vJe… got aon1-9kQz…
```

The pin survives comments, whitespace, formatting and refactoring; it
breaks on any semantic change in the module's transitive closure. An
inline `#aon1-…` fragment is the same check without a lockfile: the
degenerate mode for single-file and agent-sandbox use. The other two
pins belong to the tooling: `aontu sync` and `aontu pkg verify` check the
bytes before the meaning.

An import that neither the lockfile nor an inline fragment pins has
nothing to check, so it's refused:

```
module not pinned: corp.example/schemas/service (run: aontu sync)
```

`aontu sync` pins it. Local mode, the global flag `--unpinned`, loads it
unchecked while you develop its package.

Under a **root** trust capability (`docs/trust.md`) the user cache is
not consulted at all: a confined evaluation sees the
`aontu_meta/vendor/` of the projects inside the root and nothing else,
which is what confinement means.

**The importing project answers for the whole closure.** A package's
imports resolve by the lockfile and the vendor tree of the project that
imported it, never by a lockfile of the package's own. The vendor tree
is flat: a dependency of a dependency sits beside its dependant, never
inside it, and each package is there once. A package's own `pkg.aontu`
still says what its aliases name and what its includes read.

**The lockfile is maintained by tooling, not by hand.** `aontu sync`
walks the closure and resolves it by **minimum version selection**:
every package is taken at the highest of the minima anyone asked for,
and never higher, so the answer is reproducible and adding one
dependency cannot move another. It fetches what no store holds,
verifying the proof, the bytes and the meaning in that order, writes
the lockfile, materialises the vendor tree and verifies every pin. The
verbs, their flags and the repository they read from are in the
[API reference](reference-api.md#aontu-sync).

## Operator precedence

From tightest to loosest binding (higher binding power binds first):

| Operator            | Form        | Notes |
|---------------------|-------------|-------|
| `$` (variable/abs)  | prefix      | tightest |
| `.` (path)          | prefix/infix |       |
| `*` (preference)    | prefix      |       |
| `-` / `+` (unary)   | prefix      | `-1 & integer` ≡ `(-1) & integer` |
| `+` (add/concat)    | infix       |       |
| `&` (conjunction)   | infix       | binds tighter than `\|` |
| `\|` (disjunction)  | infix       | loosest |

So `c & b | a` ≡ `(c & b) | a` and `*1 | number` ≡ `(*1) | number`.
Parentheses override precedence and also serve as function-call syntax.

## Canonical form

`unify(src).canon` (TS) / `Unify(src).Canon()` (Go) renders a unified
value as **reparseable source text**. Unlike generation it preserves
constraints, defaults, and open disjunctions. Rules:

- Maps render as `{"k":v,…}` with **quoted keys**, no spaces:
  `{"a":{"b":1,"c":2}}`. Lists as `[v,…]`.
- Strings are quoted (`"hello"`); numbers, booleans and `null` render
  literally; the top value renders as `any`.
- **Numbers render so that canon reparses to the same kind.** An
  integer-kind value renders plainly (`1000`). A float-kind value
  always carries a fraction or an exponent, so a `.0` suffix is
  appended when the shortest rendering has neither:

  ```
  1.0    → 1.0        1e21     → 1e+21        (already exponential)
  0.0    → 0.0        0.000001 → 0.000001     (already fractional)
  1e20   → 100000000000000000000.0
  ```

  This applies to **canon only**. String concatenation is unaffected:
  `a+1.0` is still `"a1"`.
- **Exact values carry the `0d` marker**, with any sign in front of
  it, in plain form at every magnitude: never scientific. An integral
  bigdecimal keeps one decimal place, which is what distinguishes it
  from the biginteger of the same value:

  ```
  0d5    → 0d5          0d1000  → 0d1000       (biginteger)
  -0d5   → -0d5         0d1e3   → 0d1000.0     (bigdecimal)
  0d0.10 → 0d0.1        0d1e-1  → 0d0.1        (one value, one rendering)
  ```

  Here too the marker is canon decoration only: `q+0d5` is `"q5"`.
- Negative zero never appears: it normalises to `0` (integer), `0.0`
  (float), `0d0` (biginteger) or `0d0.0` (bigdecimal), in canon and in
  generated output alike.
- Kinds render lowercase: `number`, `integer`, `float`, `biginteger`,
  `bigdecimal`, `string`, `boolean`.
- Conjunction: `a&b` (for example `number&"A"`). Disjunction: `a|b`
  (for example `1|2`, `string|number`). Preference: `*x` (for example `*1|number`).
- **A sum that waits keeps its grouping.** `+` renders as `a+b`, and an
  operand whose own rendering holds `&` or `|` outside its brackets and
  strings takes parentheses, since `+` binds tighter than both:
  `x: "a" + (string & len(3))` canons as
  `{"x":"a"+(string&len(integer&min(3)&max(3)))}`, and
  `x: ("a" + string) & len(3)` as
  `{"x":"a"+string&len(integer&min(3)&max(3))}`. A sum on the right takes
  parentheses too, because `+` chains left to right and `1+(2+"a")` is
  `"12a"` where `1+2+"a"` is `"3a"`. So the canon reparses to the value
  it came from, and two such documents have two hashes.
- **A default keeps the grouping of its operand.** `*` binds tighter than
  every infix operator, so an operand whose rendering holds `&`, `|` or
  `+` outside its brackets and strings takes parentheses: `x: *(1|2)`
  canons as `{"x":*(1|2)}`, and `x: *1|2` as `{"x":*1|2}`. A default
  that a meet has narrowed renders that meet without them, since the
  text reads back as the same meet: `x: (*string) & len(3)` canons as
  `{"x":*string&len(integer&min(3)&max(3))}`, and
  `x: *(string & len(3))` as `{"x":*(string&len(integer&min(3)&max(3)))}`.
- **A conjunction's terms render in one order whatever order they were
  met in**: by the rank the engine gives each kind of term, and terms of
  one rank in code-point order of their rendering. `number & match(…)`
  and `match(…) & number` are one value, with one canon and one hash.
  A disjunction keeps its members' order, which preference reads.
- Spreads keep the `&:` entry: `{&:{"x":2},"y":{…}}`.
- A `deprecate()` or `meta()` record renders as the call that carries
  it, wherever its value is held: a field, an item, a disjunction
  member, a preference, a spread, and a trial argument. A value's own
  `canon` leaves out its own records, which its holder renders;
  `canonRiders(v)` (TS) / `CanonRiders(v)` (Go) renders them, as
  `aontu --canon` does for the document's root.
- A `gen()` record renders after the value it rides, as the last term
  of its meet, and inside the other riders:
  `meta(1.5&gen({"significant":1}),{"title":"t"})`. See
  [Output options](#output-options-gen).

## The formatted form

`aontu fmt` writes a document in one agreed form, in the tradition of
`gofmt`, so that layout is never argued about and a diff shows only
what changed. The form is a spelling of the document and not a change
to it: what the formatter writes evaluates to the same value, has the
same canon-hash, and is a fixed point of the formatter. The verb is in
the [API reference](reference-api.md#aontu-fmt); how to run it on a
file or gate a repository is a
[how-to](how-to/format-a-document.md). This section is the form.

**Lines.** Two spaces per level of indentation, never a tab. Line
endings are `LF`, no line ends in whitespace, and the file ends in one
newline. A packing budget of 80 columns decides between two legal
spellings of a value, one line or several, and nothing else: the
formatter never breaks a line. A string 200 columns wide stays 200
columns wide, and an expression the author wrote on one line stays on
it however wide it is.

**Pairs.** A pair is `key: value`, no space before the colon and one
after, and the key, the colon and the value are never on different
lines. At statement level every pair has its own line, so `a: 1 b: 2`
on one line becomes two. Inside an inline container the colon is
tight, `{ a:1 b:2 }`, and the space between pairs is what separates
them. An optional key keeps its marker tight, `port?: integer`; a
spread is `&: value`; an alias declaration is `%Name = value`.

**Braces are for shape, not for nesting.** A pair whose value is a map
holding exactly one entry is written as a chain: `a: {b: 1}` is
`a: b: 1`, recursively, and the root map has no braces at all. A
one-key map in list position is a pair element, `[a:1 b:2]` for
`[{a:1}, {b:2}]`. A map whose only entry is a spread keeps its braces,
`a: { &: integer }`, because the braces are what say "a map shape": a
spread alone reads as a constraint on `a` rather than on its members.
A map that is an operand or an argument keeps its braces too,
`a: { b:1 } & T`, `s: close({ a:1 })`: those are expressions, and
inside them the rules apply again to each entry.

A map whose only entry is an alias declaration keeps its braces,
`z: { %m = 1 }`. Without them the document changes: `z: %m = 1` makes
`z` the number `1` and declares `%m` for the whole document. A one-key
map in a list keeps its braces when the next element opens with `(` or
`.`. The parser reads `[{ a: f } (2)]` as a call of the map, and only
the braces keep that reading. At the root, a map is an element of the
list that the root is, so it keeps its braces: `{ a:1 }` above
`{ b:2 }`. As pairs, the two would make the root one map.

**Repeat the prefix.** A pair in statement position whose value is a
plain map is laid out in this order: on one line, `key: { a:v b:v }`,
when that fits the budget and the map holds no comment and no value
that spans lines; else as one statement per entry, each carrying the
key again, when every entry is a one-liner that way:

```aontu
server: host: "0.0.0.0"
server: port: 8080
server: tls: { enabled:true cert:"/etc/tls/edge/cert.pem" }
```

and otherwise as a braced block, `key: {` on the pair's line, each
entry a statement one level in, and `}` alone on its line. The repeat
is legal because a key written twice is a meet, and the meet of two
maps with disjoint keys is their union: the three statements above and
`server: { host: "0.0.0.0", port: 8080, tls: { ... } }` are one document,
with one canon-hash. It applies recursively, so a nested map that fits
stays on its line and one that does not is descended into under the
longer prefix, `a: b: c: 1` / `a: b: d: 2`; there is no cap on how many
statements a map becomes.

**The descent stops at a record.** A record is a map of several
entries, every one of them a value rather than another map: a field, an
error, a row. The prefix reaches through a map that holds maps, because
those keys are a path and a line carrying all of them says where it is;
where the descent reaches a record instead, that map is written as a
braced block under the prefix rather than dissolved into it, because
its keys are what the thing IS and repeating the prefix in front of
each of them says nothing:

```aontu
entity: planet: table: "planets"
entity: planet: field: id: {
  name: "id"
  json: "id"
  kind: "string"
  required: true
  pk: true
  write: true
  fk: false
}
```

A one-entry map is a chain at every width and is not a record; nor is
a map holding a spread. The block replaces a descent and never rescues
one: where the deeper repeat could not have been written anyway (a list
too wide under the longer prefix, a value spanning lines) the statement
is a braced block by the rule above, exactly as it was before this. And
the statement's own map is not reached by a descent, so a flat
`server: host:` / `server: port:` is written as the repeat it has
always been, and so is a record a chain leads to and nothing else does.

Merging goes the other way too: adjacent
statements naming one key are one map to the formatter, which then
lays that map out by the same procedure, so `s: a: 1` / `s: b: 2` is
written `s: { a:1 b:2 }`. Only adjacent statements merge; a `server:`
line, something else, then another `server:` line stays as it is,
because the formatter never reorders. A statement's trailing comment
travels onto the entry it stood beside; comments and blank lines
between merged statements stay between the entries.

The rule touches nothing but a plain map in statement position. A map
wrapped in a call is an expression, and splitting it changes the
document: `s: close({a: 1})` / `s: close({b: 2})` does not evaluate
where `s: close({a: 1, b: 2})` does. The same holds for an operand of
`&` or `|`, a list element, a map with a comment on its opening line or
as its last entry, and a map holding two spreads, which the engine
keeps as a conjunction. Nor does the formatter repeat a map holding an
alias declaration, a shorthand name or an export, because each of those
means what it does only inside its braces. Every repeat and every merge
is checked with the engine before it is written, the two spellings evaluated in
isolation and compared, and a rewrite the engine evaluates differently
is not made: the statement keeps its braces.

**Containers.** A map whose one-line spelling fits is written on one
line, padded inside the braces and with the colons tight; a list is
not padded: `limits: { rps:100 burst:200 }`, `ports: [80 443 8080]`,
`routes: [get:"/health" post:"/orders"]`. A container goes to several
lines when it does not fit, when it holds a comment, or when an
element is itself several lines. A list then puts each element on its
own line one level in, with the closing bracket alone on a line; a map
in statement position repeats or blocks as above; a map in expression
position is a braced block, `{` at the end of the line that opens it
and `}` alone, which is the ordinary spelling of a constrained map:

```aontu
CatalogEntry: $.aontu.System.Service & {
  owner: %Owner
  tier: 1|2|3
  dependsOn?: relate($.aontu.System.Service) & %CatalogAddr & acyclic() & inverse(dependedOnBy)
}
```

That third line is 83 columns where it sits, and stays so.

Empty containers are `{}` and `[]`, always inline.

**Separators.** No commas between pairs or between elements: a newline
or a space separates, and commas on input are dropped, trailing ones
included. Inside a call's argument list the author's separators are
kept, a comma or a space, with one space after a comma, because the
parser reads a run of arguments such as `must((v) => 0 <= v, "…")`
exactly as it reads `match(.t, "string", "x")`. A parenthesis keeps
its separators the same way. Inside one, `&:` after an element is the
spread of the list the parenthesis makes, as in `(1, 2, &: number)`.

One comma on input survives elsewhere. A value that ends wanting an
operand keeps a comma on its line when an entry follows it. Such values
are of two kinds: an elided value, `a:` or `%t =`, and a value that ends
in an operator or a prefix, `1 &` or `*`. Without the comma, the parser
reads the next entry as the missing operand. So `a:,` above `d: 4` is
two entries, while `a:` above `d: 4` is the chain `a: d: 4`. A comment
between the value and its comma keeps its place, and the comma then
stands alone on the next line. At the root, a spread after the first
element of a list keeps the comma before it: `1,` above `&: string`.
Without that comma the text does not parse.

**Comments.** Every `#` comment is kept, its text untouched. A comment
on its own line attaches to the statement that follows it and is
indented to that statement's level; a blank line between the two
stays. A comment that ends a line of code stays on that line, **two
spaces after the last token**, whatever the author left there, because
a single space reads as part of the value. Trailing comments are not
aligned into a column beyond that: the gap is measured from the token
and never from the widest line. Where a map loses its braces, the
comment behind its closer joins the one on its last entry, two spaces
between them: `b: 1  # inner  # outer`. A comment
inside a container puts the container on several lines, which is the
only way the comment keeps its place; a comment on the line that opens
a block stays there under the same rule, `server: {  # what the edge
sees`, as does one after a colon or an operator whose value follows on
the next line.

**Blank lines.** A blank line is a paragraph break the author chose,
and the formatter keeps it: any run of blank lines becomes one. None at
the start or end of a block, none at the start of the file, and one at
the end, which is the final newline.

**Keys and strings.** A key is bare when it can be: a quoted key whose
text is a legal bare key, `[A-Za-z_][A-Za-z0-9_]*`, is written bare, so
`"host": 1` becomes `host: 1`. Quoting that means something is never
touched: `"a?": 1` is a key named `a?`, where `a?: 1` is an optional
`a`. A single-quoted string becomes double-quoted, `'plain'` to
`"plain"`, unless it holds a double quote; a backtick string is
verbatim, newlines and indentation included; a string's content is
never changed; and a bare string stays bare, a quoted one quoted.

**Numbers.** A number's source text is copied exactly. `1`, `1.0`,
`0d1` and `0d1.0` are four kinds, and `1_000`, `0x1f` and `1e3` are
spellings the author chose.

**Operators and calls.** Binary operators are spaced, `a & b`, `a | b`,
`a + b`; a preference is tight, `*8080 | 9090`; a call is
`name(arg, arg)` with no space before the parenthesis and none inside
it, and an empty argument list is `name()`. References and paths are
copied as written. Parentheses are the author's: the formatter neither
adds nor removes a grouping parenthesis. A line break the author put
inside an expression is kept, at its operator, which then leads its
continuation line one level in:

```aontu
out: `a` + .b
  + match(.t, "string", `TEXT`)
```

A call that does not fit on its line hugs its last argument to the
parentheses when that argument is a container, an unbroken expression
that ends in one, or a call whose own last argument hugs, which is the
schema idiom `type(close({` … `}))`; otherwise the arguments go one per
line, one level in, with the closing parenthesis alone. Arguments that
hold no container stay on one line however wide it is: a scalar is no
narrower on a line of its own.

**The root, and what never changes.** The root map has no braces.
Includes and alias declarations are statements like any other, kept
where the author put them and in that order. The formatter never
reorders a key, an element, an include or a declaration; never renames
a key; never introduces an alias; never resolves an include or reads a
file it was not given; never changes a number, a string's content or a
parenthesis; and never breaks a line.

## The published grammar

Canon is the shape a grammar can be written for (every key quoted,
one spelling per construct) and
[`grammar/aontu.abnf`](../grammar/aontu.abnf) is that grammar, in
RFC 5234 notation with RFC 7405's case-sensitive `%s"…"` literals.
The same rules are published for two machine consumers as
[`aontu.gbnf`](../grammar/aontu.gbnf) and
[`aontu.lark`](../grammar/aontu.lark); this is the form to read.

It is the **emission surface**: what a document should be allowed to
write, a superset of JSON plus the operators, constraints and marks
canon emits. It is **conservative by construction** (it may accept
less than the parser does, never more) and it makes two deliberate
exclusions. `@"…"` includes are absent, because a generated document
should describe values rather than reach for files. So are unquoted
keys and the other spellings the parser tolerates, because canon does
not emit them.

The grammar is executed, not merely published: `ts/test/grammar.test.ts`
reads the file, interprets it, and requires it to accept **every
canonical-form output in the shared spec suite** (several hundred of
them) and to refuse the excluded forms. A rule the engine has
outgrown fails the suite.

### How a value composes

Whitespace is permitted between every element and is not drawn; the
`ws` rule in the grammar text carries it. Each track is one rule, and a
box in one is a link to its own track.

![Railroad diagram of the aontu grammar's structural rules: a value is a disjunction of conjunctions of prefixed sums, and an atom is a map, list, function call, reference, kind, placeholder, scalar or parenthesised value.](figures/aontu-syntax.svg)

### How one is spelled

The scalar forms, the character rules behind a string, the four numeric
spellings, and whitespace itself.

![Railroad diagram of the aontu grammar's lexical rules: the kind names, the scalar forms, a string as a quoted run of escaped or unescaped characters, the exact 0d literal, the plain number with its optional fraction and exponent, and whitespace.](figures/aontu-lexical.svg)

The function-name rule is drawn as one node rather than as a fan of
alternatives; the names are in the grammar text and in
[Functions](#functions), with what each one means.

## Generation

This section is about producing a **value** from a model. Producing
target-language **source** from one is a different thing with the same
name: see [Generate code from a model](how-to/generate-code.md).

The ten component functions (`project`, `folder`, `file`, `content`,
`line`, `fragment`, `slot`, `inject`, `copyfiles`, and `listitems`)
answer a **component tree**, which generates as any other value does.
Each node's `cmp` key is the component name a generator runtime looks
up: `Project`, `CopyFiles`, `ListItems`, and the rest.
[jostraca](https://github.com/jostraca/jostraca) is one such runtime,
and reads the tree directly.

The definition builds each node as `cmpOf` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), from one table of the props each component admits and the components each holds, `Cmp.props` and `Cmp.kids`.

`generate` / `Generate` produces a native value (JSON-compatible) and
requires the model to be **fully concrete**:

- Disjunctions must be resolved to a single branch; a `*`-preferred
  branch is generated as that value.
- Unresolved **optional** keys are dropped.
- **type/hide**-marked map fields are omitted.
- An unresolved **type**, an unresolved **conjunction**, a **nil**, or
  `top` cannot be generated and raises an error.

**Exact values generate exactly.** The `0d` marker is source syntax
and does not survive into output; the digits do, all of them. A JSON
number is arbitrary-precision text, so nothing is lost on the way out:

```
x:0d9007199254740993   → {"x": 9007199254740993}
x:0d0.1+0d0.2          → {"x": 0.3}
a:0d1000 b:0d1e3       → {"a": 1000, "b": 1000.0}
```

The last line, run through the CLI's exact emitter:

<!-- test: scenario exact-gen -->
<!-- test: run -->
```sh
$ echo 'a: 0d1000 b: 0d1e3' | aontu
{
  "a": 1000,
  "b": 1000.0
}
```

That is the leaf distinction reaching the output: a
biginteger emits `1000`, and the integral bigdecimal beside it emits
`1000.0`, because that trailing place is part of a bigdecimal's own
digits. The plain family behaves the other way: an integral float
loses its point, so `b:2.0` generates `2`.

The native values follow: `bigint` and `Decimal` in TypeScript,
`*big.Int` and `*aontu.Decimal` in Go, each carrying the exact value.
TypeScript's `JSON.stringify` cannot serialise a `bigint`, so the
library exports its own exact emitter (`exactJSON`): the one the
`aontu` command uses.

Object key order is not significant in generated output, and within
the plain family neither is numeric kind. Between the exact leaves it
*is* significant, as the `1000` / `1000.0` pair shows, which is why the
shared suite pins those cases byte for byte rather than structurally.

What evaluation singles out is `Output` in [`spec/Aontu/Output.lean`](../spec/Aontu/Output.lean), `Gen` of the normal form, with `output_admits`, that the output is an instance, and `output_unique`. The fourth generated fragment, [`test/spec/def-gen.tsv`](../test/spec/def-gen.tsv), holds both engines to it.

## Subsumption

`A ⊒ B` ("A subsumes B") holds when **every instance the specific
value B admits, the general value A admits too**. It is the lattice's
own order, asked as a first-class query: `subsume(general, specific)`
in both engines, running after evaluation on finished trees, never
mutating them. The
verdict is three-valued plus `error`: `subsumes`, `does_not_subsume`
(with the failing path and both sides' canons as the witness),
`undecided` (always with a `sub_*` reason code, never silently), and
`error` for a source that does not stand up on its own. Findings reuse
the validation verb's report object with class `compat`; every code is
registered in `test/spec/errcodes.tsv`, and the whole behaviour is
pinned by `test/spec/subsume.tsv` in both engines.

**A no names a failing case.** `does_not_subsume` stands only on a
value the specific side admits and the general side refuses, and
`subsumes` only where a rule proves the order. Where no rule decides a
pair, the walk looks for that value among the ones it tries:

- a few of each kind, and a sample of each named format;
- the ends, the excluded values and the divisors of either side, with
  the numbers beside each;
- a string each pattern matches;
- the empty list, and two members that a uniqueness refuses.

Where it finds none, the answer is `undecided`, with reason
`sub_no_witness`.
Neither guess is safe: a gate that wrongly reports "compatible" ships
the break, and one that wrongly reports "breaking" sends its reader
after a failure that isn't there.

The contract any `subsume` must meet is `SubsumeCorrect` in [`spec/Aontu/Order.lean`](../spec/Aontu/Order.lean): `subsumes` only where the order `⊑` holds, `does_not_subsume` only where it fails, and `undecided` anywhere. One contract per profile is `ProfileCorrect` in [`spec/Aontu/Profiles.lean`](../spec/Aontu/Profiles.lean), `DefaultsLe` for `defaults` and `GenLe` for `gen`. `DefaultsLe` counts only a default a term declares, as this page's effective default does, so a literal's own value is none, and `integer` over `1` holds under it, as `DefaultsLe.of_lit` proves. `GenLe` adds `MarksAgree`: the marks agree at every position both sides have, a container's spread among them, so `hide(integer)` and `integer` are below each other in the order and not under `gen`, as `hide_not_genLe` proves. The definition decides both profiles position by position: `defaultsLe_of_walk` and `genLe_of_walk` prove the profile's order where `leDecF` proves the order and the walk of `defaultsAt` or `marksAt` fails nowhere, and `not_defaultsLe_of_refutes` and `not_genLe_of_refutes` refute it at one position. The rows from f0 on and w0 on of [`test/spec/def-subsume.tsv`](../test/spec/def-subsume.tsv) hold both engines to them.

### Profiles

| Profile | Compares |
|---------|----------|
| `values` | admitted value sets only |
| `defaults` (the default) | value sets, plus every effective default the specific side declares must survive into the general side unchanged |
| `gen` | `defaults`, plus the `type`/`hide` marks on corresponding nodes (they change the output shape) |

An **effective default** is a preference's own value, or, in a
disjunction holding several preferences, the value of the
lowest-ranked one (generation picks the lowest rank: `a:**1|*2`
generates `2`). Equal-rank preferences that disagree are the
schema's error (`pref_rank_clash`), so `subsume` answers `error` for a
document that holds them. Two map defaults of one rank fold into one
where they generate; where another arm stands between them,
`subsume` reads the effective default as indeterminate
(`sub_default_indeterminate`, undecided). Adding a default where none
existed is compatible;
changing or removing one is `compat_default_changed`: previously
generable documents materialise differently or become incomplete.
`subsume` compares the defaults at each position both sides have, a
map's member by its key and a list's element by its position, so
`[number]` doesn't subsume `[*1 | number]`. A spread's template is no
position.

### Rules, by value former

| A (general) | B (specific) | A ⊒ B |
|-------------|--------------|-------|
| `top` | anything | yes |
| anything | `nil` | yes: a `nil` admits nothing |
| `nil` | anything else | `compat_narrowed`: the general value admits nothing |
| preference `*x` |: | compares as what it admits (its superior type); its default value is the profiles' business, not the value set's |
| recursive position on either side |: | the definition it names, unfolded against its own document ([Recursive positions](#recursive-positions)) |
| unresolved residue (reference, variable, unreduced conjunct or function) on either side |: | `undecided` (`sub_unresolved`): there is no admitted set to compare, unless the two are identical |
| anything | disjunction | yes where the two are identical; otherwise every specific alternative must be admitted by A, a concrete failing alternative is a witness (`compat_narrowed`), and a non-concrete one is `undecided` (`sub_disjunct_distribution`) |
| disjunction | non-disjunction | some general alternative must admit B member-wise; failure with concrete B is a witness, otherwise `undecided` (`sub_disjunct_distribution`): member-wise failure is not proof, the distribution case |
| scalar kind | scalar kind or scalar | the general kind admits the specific kind (`number ⊒ integer`) or the scalar's kind; distinct leaves are disjoint |
| scalar kind | constraint residual | the kind covers the residual's domain: `number` admits any numeric residual, and a numeric leaf kind admits a residual pinned to that leaf. `string & empty()` and `string` refuse every path, and a string bound reads a path's spelling, which starts with `$` or `.`. So `string & empty()` covers a string residual that refuses every path: one that met `string`, or whose lower end starts after `.`, as `min("a")` does, or whose upper end is below `$`, as `max("#")` is. `string` refuses `""` too, so it covers a residual that refuses `""` and whose lower end starts after `.`. Anywhere else a failing case decides, `""` for `re(".*")` and `path(.x)` for `above("")` and `min("")`, or the pair is `undecided` |
| constraint residual | scalar kind | a numeric kind compares as the residual it names. The residual covers `string` where nothing in it refuses a non-empty string: no end but a lower one at `""`, no excluded string but `""`, and no pattern, format, size or leaf, as in `above("") ⊒ string`. Anywhere else a failing case decides, or the pair is `undecided` |
| constraint residual | constraint residual | per the constraint algebra's own [subsumption table](#subsumption-1); a `must` on the general side is `undecided` (`sub_evaluate_only`) unless the two are identical |
| constraint residual | scalar | membership, with `must` again `undecided`; `unique()` admits no scalar, and a length demand admits a string or a path whose length in code points it admits, and a `bytes` value whose length in bytes it admits |
| constraint residual | map or list | `compat_narrowed` where the residual has a domain, which holds no container; a size or a uniqueness alone is `undecided`, with reason `sub_no_witness`, since the walk counts no members |
| concrete scalar | concrete scalar | identity: a concrete value subsumes only itself (kind included) |
| map | map | see below; a specific value that is neither a map nor `map` is `compat_narrowed` |
| list | list | element-wise by position, with the same required/optional shape as maps. A seal bounds a list's length only where the list has no spread, so `close([integer, &: integer])` covers `[integer, &: integer]`, and `close([integer])` doesn't cover it |
| `map` or `list` | a container of its kind, or the kind | yes: `map` admits every map and `list` every list; anything else is `compat_narrowed` |
| map or list | `map` or `list` | `compat_narrowed` where A requires a key or a position, is a sealed map, or is a sealed list with no spread, since each refuses a value the kind admits. Otherwise each member and the spread is held to `any`: `{}`, `[]` and `{x?: any}` subsume their kinds, and a member with no failing case, as in `{x?: len(2)} ⊒ map`, is `undecided` (`sub_no_witness`) |

**A `nil` admits nothing.** An error-free evaluated document holds a
`nil` only where it forbids: an optional key holding `nil` forbids the
key, and a spread of `nil` closes its bag. Every value subsumes a `nil`,
and a `nil` subsumes only another, so a key the general side forbids
and the specific side allows narrows it. A source that does not stand alone
answers `error` before the walk begins.

**Identical values are one value.** Two values with the same hash form
admit the same instances, so where no rule above decides them, as with
two `nof` atoms or two disjunctions of them, identity does. A value
holding a recursion is the exception: its recursion names a definition
in its own document, which the other document may define differently,
so the walk compares the definitions instead
([Recursive positions](#recursive-positions)).

These rows are theorems of `⊑` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean): the ends (`le_nil_iff`, `any_le_iff`), the kinds (`leaf_le_leaf_iff`, `number_not_le_leaf`), the literals (`lit_le_lit_iff`), disjunction (`or_le_iff`), preference (`pref_le_or`, `or_le_pref`) and the meet (`le_meet_iff`). `re_not_le_string` and `max_str_not_le_string` say that `string` covers no pattern that admits `""` and no upper bound, since each admits `""`, which `string` refuses.

### Maps, lists, closedness, optionality, spreads

- Every **required** key of the general side must be present and
  required in the specific side, and subsume; a missing or
  optional-ised key is `compat_required_added` (instances without it
  are admitted by the specific side but refused by the general).
- An **optional** key (`k?:`) of the general side compares with the
  specific side's key where the specific side declares it. Where it
  doesn't, a closed specific side admits no such key and nothing is
  compared, but an open one admits a value there, its spread
  template's or any value, so the walk compares the general key
  against that: `{x?: integer}` subsumes `{&: integer}` and
  `close({})`, but not an open `{}` or `{y: 1}`, which admit
  `{x: "a"}`. So close a map that may gain optional keys later:
  `breaking` and the publish gate read an optional key added to an
  open map as breaking. The specific side making a
  general optional key required merely narrows, which is compatible.
- A **closed** general bag (`close(…)`) requires the specific side to
  be closed and inside its declared key set; an open specific side, or
  a surplus key, is `compat_narrowed`.
- A **spread** template (`&:`) on the general side governs the
  specific side's surplus keys and its template (a missing specific
  template compares as `top`, so a general-only template does not
  subsume an open specific bag). A sealed specific bag with no
  template has no member beyond the ones it declares, each of which
  the template already holds, so the walk compares nothing more. A specific-only template narrows the
  specific side and refuses nothing. A **path-dependent** template
  (one whose meaning depends on where it lands: `key()`, a path)
  cannot be compared structurally:
  `sub_path_dependent_spread`, undecided. A name's meaning doesn't
  depend on where it lands, so a name as a template compares as
  the definition it names, a recursion as at a key, unless that
  definition as written holds `key()` or a path.
- Under the `gen` profile, `type`/`hide` marks must agree on
  corresponding nodes (`compat_marks_changed`).

The `at` option anchors both documents at one path before comparing
(the validation verb's `--at`); a path missing from either side is an
`error` verdict.

The rows for containers are `map_le`, `list_le` and `not_le_map_required` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean), the members' order carried to the root they are judged under by `admits_of_le`, and `map_le_spread` and `list_le_spread` for a spread on the general side, which holds every member of the specific side: its declared values, and the rest through a seal or its own spread.

### Recursive positions

A [recursive position](#recursive-references-fixpoints) is the
definition it names, unfolded against its own document, so two
documents compare with no data on either side. The walk assumes that a
pair of bags it is already comparing subsumes while that comparison
runs, the standard rule for comparing recursive types, so it ends
where a pair comes round again. Two recursions of one shape subsume
each other whatever names their definitions carry, a recursion and its
unrolling subsume each other in both directions, and the walk
compares each pair of bags once, so where two definitions disagree it
reports the finding once, where it first meets the pair. Under the
`gen` profile an unfolded definition carries the marks of the place it
stands in, as an expansion clears the definition's own: a hidden
definition compared with a hidden unrolling agrees, and a member the
specific side hides inside the recursion is `compat_marks_changed`.
Under `defaults` the walk compares the defaults inside an unfolding as
it does anywhere else. It compares a recursion with no structure to
unfold, as `a: $.a` has none, as residue: identical ones subsume, and
any other pair is `undecided`.

The definition states the order on documents as `LeD` in [`spec/Aontu/Profiles.lean`](../spec/Aontu/Profiles.lean), each side read under its own declarations as `vet` reads it, with `SubsumeCorrectD` the contract on an answer; a recursion and its unrolling are below each other, `alias_le_unroll` and `unroll_le_alias`, and two readings that read no name are ordered as under the empty environment, `leD_of_le`. Two recursions it compares through their names: `leCoD` assumes a pair of names while it compares their bodies, and `leCo_sound` proves its answer by induction on a value's weight, so it orders two recursions of one shape whatever their names are, through a spread as through a key.

### Default validity

The relation also powers an advisory lint: the validation verb reports a
`pref_not_instance` finding (severity `warning`, class `compat`) when a
disjunction's effective default is not an instance of any **remaining**
alternative. Under the admission gate this is no longer a soundness
hole (the preferred branch contributes its own value to the admitted set,
so `level: *wran | info | warn | debug` is a well-defined enum `{wran,
info, warn, debug}` defaulting to `wran`) but that spelling is also
exactly the shape of a *typo'd* default (`*warn` was probably meant),
which nothing at meet time can distinguish. The warning flags the
boundary: a default drawn from the written alternatives (`*8080 |
integer`) is silent; a default that widens them is what the warning reports.
Repeating the branch (`*warn | warn | error`) states "the default is a
first-class member", silences the lint, and enforces the same admitted
set.

## Errors

Failures surface as messages (thrown as `AontuError` in TS, returned as
`error` in Go):

| Situation              | Message (contains) |
|------------------------|--------------------|
| scalar conflict        | `Cannot unify value: 2 with value: 1` |
| kind conflict          | `Cannot unify value: string with value: 1` |
| cross-leaf conflict    | `different kinds cannot unify` (`1 & 1.0`, `5 & 0d5`) |
| nested conflict        | reports the clashing leaf values |
| unresolved reference   | `Cannot resolve value: $.nope` |
| unknown variable       | `Cannot resolve …` |
| extra key on closed    | `closed` |
| lossy integer literal  | `not exactly representable`, plus the `0d` hint |
| inexact integer sum    | `exactly representable`, plus `0d<digits>` |
| float mixed with exact | `cannot mix` (naming both leaves) |
| over the exact budget  | `exceeds the exactness budget`, `at most 4096` |
| conflict marker left in | `conflict marker was found` (code `merge_conflict`) |
| wrong argument count   | `takes exactly one argument, but was given 2` (code `func_arity`) |
| key or element with no value | `written with no value after the colon` (code `elided_value`) |

**Every built-in has a fixed arity, checked at parse.** The arity of
each, with its optional slots, is the call-surface table of the
[functions reference](reference-functions.md). A wrong count is a
mistake in the source and is refused before anything is evaluated.

**An elided value is refused.** A key, element or spread written with
nothing after its colon (`a:`, `a?:`, `[,]`, `[1,,2]`, `x:$obj&:`,
`[1, &:]`) is a mistake in the source
rather than a null: writing it as a null made the mistake
indistinguishable from a deliberate `a:null`. The error names the key or
index, not the container, except for a spread, which has no key of its
own and so refuses the map or list it belongs to. Another statement for
the same key doesn't supply the value: `a: 1` and `a:` in one map are
refused at `a` in either order, and so through an include, whichever
document leaves the value out. An elided value in an alias
declaration is refused too, even where nothing uses the name, as
[Aliases](#aliases-) describes.

**A value the parse refuses is refused wherever it is written.** The
engine refuses it even in a value nothing generates. The rule covers an
elided value and every other value the parse gives an error code, such
as `50%` (`bare_punct`) or `1e999` (`not_number`). It holds in a value
`type()` or `hide()` marks, a template no member takes, a branch a
disjunction does not take, a result a `match` does not take, and the
template of a generator. Generation refuses such a value where it
reaches one. The engine refuses one it does not reach once the rest of
the document generates, with its own code at its own path, framed where
it stands, or where its value was due when it is elided. A template's
members stand under `&` in that path, and a call's arguments stand
where the call does. Of several, the engine reports the least by path.
So `t: {&: {x:}}` fails at `$.t.&.x`, and `a: *1 | {x: 50%}` at
`$.a.x`. `aontu vet` refuses them the same way in the schema and in the
data. A written `nil` is a value and not a refusal of the parse, so
`a: *1 | nil` gives `1`. The canonical form, `aontu hash` and
`aontu fmt` generate nothing, and refuse none of these.

**A refused value in a check's argument refuses the check.** A
constraint call such as `nof`, `when`, `rest`, `contains`, `must` or
`neq` answers `invalid-arg` where the call stands when an argument holds
a value the parse refuses, at any depth. The document reports that once,
and not the value's own code. So `a: 1 & nof(0, {x: 50%})` fails at
`$.a`, as it does in a template no member takes.

Three things that look similar are not elisions and keep working: an
explicit `a:null`, a colon chain (`a: b:1`, whose value is the nested
pair), and a trailing comma (`[1,]`, `{a:1,}`).

A comma group and a written list are different counts:
`upper("a","b")` is two arguments and is refused, while
`upper(["a","b"])` is one: a list, which `upper` then refuses for its
kind rather than its count.

A **version-control conflict marker** is refused before the parse, with
a code of its own, `merge_conflict`. A marker line would otherwise fall
to the bare-string rule (`<` and `=` are punctuation outside any
syntax) and be refused as a stray character, which says nothing about
the merge that left it there. The match is git's exact shape: seven
`<`, `=` or `>` at the start of a line, followed by the end of the line
or a space before the branch label. A document may still write those
characters anywhere else in a quoted string (`a:"<<<<<<<"`); a bare
`a:<<<<<<` is refused, but as `bare_punct`, never as a conflict.

In conflict messages the operand later in the source is named first
("…value: `<later>` with value: `<earlier>`") so the two sites are
distinguishable.

## Grammars: `abnf()` and `parse()`

Real formats are published as **grammars** rather than as regexes, and
transcribing one into a pattern for `re()` is at best lossy. `abnf()`
takes the grammar as written.

**`abnf(g)` compiles an RFC 5234 grammar and answers its source**, so a
parser is an ordinary string that canons, hashes and unifies like any
other. The compile is what the call is for: a grammar that does not
compile is refused where it is DECLARED, once, rather than at every site
that parses with it. Write this as `grammar.aontu`:

<!-- test: scenario abnf-parse -->
<!-- test: file grammar.aontu -->
```aontu
G: abnf("v = n \".\" n\nn = 1*d\nd = %x30-39\n")
a: parse($.G, "1.2")
```

<!-- test: run -->
```sh
$ aontu grammar.aontu
{
  "G": "v = n \".\" n\nn = 1*d\nd = %x30-39\n",
  "a": {
    "kids": [
      {
        "kids": [],
        "rule": "d",
        "src": "1"
      },
      {
        "kids": [
          {
            "kids": [],
            "rule": "d",
            "src": "2"
          }
        ],
        "rule": "n",
        "src": "2"
      }
    ],
    "rule": "v",
    "src": "1.2"
  }
}
```

**`parse(g, v)` answers the syntax tree** as ordinary maps and lists:
`rule` names the production that matched, `src` the text it matched, and
`kids` its children. `kids` is always present and always a list, so a
schema written against the tree need not ask whether a leaf has the key.

**A failure to parse is a failure to unify.** The call answers a refusal
(`parse_failed`), so a field is refused rather than set to a value
meaning "no". That is what lets a grammar act as a check:

```aontu
G: abnf("v = 1*d\nd = %x30-39\n")
ok: parse($.G, "12")  # the tree
no: parse($.G, "x")  # [aontu/parse_failed]
```

**`parse(g)` with no value is the grammar as a constraint**, which is
what a schema position wants: there is no value there yet to hand the
call. It is value-preserving, like every other atom in
[the constraint algebra](#the-constraint-algebra): it admits a string
the grammar accepts and answers that string, so it stays idempotent and
order-independent under a meet, and a default can sit beside it. Write
this as `check.aontu`:

<!-- test: scenario abnf-constraint -->
<!-- test: file check.aontu -->
```aontu
G: abnf("v = 1*d\nd = %x30-39\n")
tag: *""|parse($.G)
ver: (*""|parse($.G)) & "12"
```

<!-- test: run -->
```sh
$ aontu check.aontu
{
  "G": "v = 1*d\nd = %x30-39\n",
  "tag": "",
  "ver": "12"
}
```

`tag` takes its default because nothing met it; `ver` was written with
`"12"`, the grammar accepts it, and the field keeps the string it was
given. Written with `"xy"` instead, both branches fail and the
disjunction is empty (`[aontu/empty]`). The tree is what the
two-argument form is for: a constraint that also rewrote its value would
have to carry the grammar that produced it for a second meet to mean
anything, and nothing needs that yet. `aontu:system`'s `Semver` is the
worked use: see [The `aontu:system` vocabulary](#the-aontusystem-vocabulary).

These rules govern a grammar:

- **Whitespace is not skipped.** The grammars run here describe strings
  with no spaces in them, so `1 . 2` does not parse as `1.2`.
- **The empty string parses under no grammar.** The host engine answers
  an empty tree for empty input, which would make `parse(g, "")` succeed
  everywhere; it is refused instead.
- **The parse is bounded** at 100 000 steps. A grammar needing more is
  refused rather than run, so no input can stall the evaluator.
- **`src` is the text the rule matched**, assembled from what the
  grammar consumed rather than sliced out of the input.
- **A numeric value is exactly the code points it names.** `%x78`
  matches `x` and not `X`, and so does `%x78-78`, while a quoted string
  matches either case, so `"x"` matches `X` too. Both host engines
  match a numeric value that names a letter from `A` to `Z` in either
  case, so each port hands the host such a letter as the case-sensitive
  string `%s"x"`. A numeric value with a digit its base lacks, such as
  `%d1A`, names no code point, so `abnf` and `parse` refuse its grammar.
- **A character class must not contain a literal used elsewhere.**
  Write `digit = "0" / positive-digit`, never `digit = %x30-39`, when
  `"0"` also appears on its own. Where a class overlaps a literal the
  class wins, and the literal's alternative silently becomes
  unreachable, so a grammar that looks right refuses input it names.

The overlap rule is worth a moment, because a grammar that breaks it
looks correct and fails on ordinary input. The no-leading-zero rule of a
semantic version needs `"0"` as an alternative of its own:

<!-- test: skip an ABNF fragment, not an aontu document; the overlap rule it shows is pinned by the grammars in `aontu:system` and their rows in test/spec/aontu-system.tsv -->
```abnf
numeric-identifier = "0" / positive-digit *digit
positive-digit     = %x31-39
digit              = "0" / positive-digit
```

`digit` is spelled `"0" / positive-digit` rather than `%x30-39` so that
a `0` is always the same token wherever it appears. Spell it as the
class and `numeric-identifier`'s `"0"` branch is never reached, so
`1.0.0` stops parsing while `1.2.3` still does.

The definition leaves compiling a grammar and parsing a string to the
host, as it leaves a pattern's matches. `abnfOf` and `parseOf` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) make the two
calls, and `Judge.grammar` in
[`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean) says what
`parse(g)` admits: a string the grammar parses whole, and not the empty
string.

### A grammar reads better in backticks

A backtick string spans lines, so a grammar can be written as a grammar
rather than as a run of escapes. Write this as `media.aontu`:

<!-- test: scenario abnf-backtick -->
<!-- test: file media.aontu -->
```aontu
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

<!-- test: run -->
```sh
$ aontu media.aontu
{
  "G": "\nmedia = \"@\" type \"/\" sub\ntype = 1*ALPHA\nsub = 1*ALPHA\nALPHA = %x61-7A\n",
  "ok": "@text/plain"
}
```

The leading newline is part of the string and costs nothing: a grammar
is a list of rules, and ABNF ignores a blank line. The bundled
[`aontu:system`](#the-aontusystem-vocabulary) model still spells its two
grammars with `\n` escapes, because its text is held in a raw string
literal in each port and a raw string cannot contain a backtick.

### A grammar can say what it builds

The tree is the default, not the only answer. A **value annotation**, a
trailing comment on a production, says what that rule should build
instead. Write this as `build.aontu`:

<!-- test: scenario abnf-build -->
<!-- test: file build.aontu -->
```aontu
G: hide(
  abnf(
    `
ver = maj "." min "." pat   ; @object maj min pat
maj = 1*DIGIT
min = 1*DIGIT
pat = 1*DIGIT
DIGIT = %x30-39
`
  )
)

v: parse($.G, "1.2.30")
```

<!-- test: run -->
```sh
$ aontu build.aontu
{
  "v": {
    "maj": "1",
    "min": "2",
    "pat": "30"
  }
}
```

Nothing in `1.2.30` spells `maj`. The keys come from the comment, and
`; @object` names one member per part of the rule that produces a value:
a rule reference, a group or a repetition. A literal produces nothing
and is never named, which is why `"."` is not a member and three
references take three names.

**`; @array` names nothing** and takes every part that produces a value
as an element, in order. Shapes compose, because a part whose own rule
is annotated is assigned whole. Write this as `list.aontu`:

<!-- test: scenario abnf-list -->
<!-- test: file list.aontu -->
```aontu
G: hide(
  abnf(
    `
list = "[" entry *( "," entry ) "]"   ; @array
entry = key "=" val   ; @object key val
key = 1*ALPHA
val = 1*DIGIT
ALPHA = %x61-7A
DIGIT = %x30-39
`
  )
)

entries: parse($.G, "[width=10,height=20]")
```

<!-- test: run -->
```sh
$ aontu list.aontu
{
  "entries": [
    {
      "key": "width",
      "val": "10"
    },
    {
      "key": "height",
      "val": "20"
    }
  ]
}
```

A repetition contributes one element per item, so a list comes out a
list rather than the run's matched text.

Five things to know before writing one:

- **It is about the output, never the language.** A comment is the one
  place in RFC 5234 that carries no meaning of its own, so delete every
  annotation and the same inputs parse. You get the tree back.
- **Every leaf is still text.** The annotation chooses the container,
  and there is no scalar form, so `"30"` is a string and stays one.
- **The leading fold is answered, not removed.** Naming a member keeps
  it, so the `"v"` the next section needs is unnecessary here. Where the
  fold would erase a member's own built value the compile is REFUSED,
  with a diagnostic naming the rule and what to write instead.
- **A rule that builds a value contributes no text** to whatever
  contains it. Mixing the two is supported; just do not read `src` on a
  node that contains an annotated rule.
- **The refusals are deliberate.** More than one alternative, a member
  count that does not match the parts, a duplicate member name, and a
  leading member whose own rule builds a value are all refused where the
  grammar is declared rather than built into a differently shaped value.

**Either builder nests inside the other.** An `@array` is a member of
an `@object`, an element of another `@array`, or an object's only
member, and answers the same value in both engines.

### Shaping an unannotated tree

The answer is the RAW tree, so a document that wants natural structure
builds it with the language's own verbs. Three do the work:
[`pick`](#projecting-fields-pick) projects one field of every child,
[`filter`](#selecting-filter-and-match) selects children by rule, and
[`join`](#folding-to-a-string-join) folds a one-element selection back
to a scalar. `hide()` keeps the grammar and the tree out of the
generated document. Write this as `shape.aontu`:

<!-- test: scenario abnf-shape -->
<!-- test: file shape.aontu -->
```aontu
G: hide(
  abnf(
    `
ver = "v" maj "." min "." pat
maj = 1*DIGIT
min = 1*DIGIT
pat = 1*DIGIT
DIGIT = %x30-39
`
  )
)

t: hide(parse($.G, "v1.2.30"))

parts: pick($.t.kids, src)
names: pick($.t.kids, rule)
minor: join(pick(filter($.t.kids, { rule:"min" }), src))
whole: $.t.src
```

<!-- test: run -->
```sh
$ aontu shape.aontu
{
  "minor": "2",
  "names": [
    "maj",
    "min",
    "pat"
  ],
  "parts": [
    "1",
    "2",
    "30"
  ],
  "whole": "v1.2.30"
}
```

**A leading field loses its name**, and that is the one shape rule a
grammar author has to know. The compiler folds a production's first
element into the parent's node, so `ver = maj "." min "." pat` answers a
first child named `DIGIT` where the version above answers `maj`. The fix
is the `"v"` above: give the production a leading terminal and every
field keeps its name. Both engines do this identically, so it is a
property of the grammar compiler rather than a difference between the
ports.

Both limits belong to the tree, and the annotation above answers the
first: name the members and the leading field keeps its name with no
terminal in front of it. The second it does not answer. Every leaf is
the **text** the rule matched, so `"30"` is a string under either
spelling, and nothing turns it into `30`.

## The constraint algebra

> All thirteen atoms (the bounds `min`/`max`/`above`/`below`, the
> exclusion `neq`, the divisor `mulof`, the pattern `re`, the sizing
> atoms `length` and `unique`, and the evaluate-only `must`, `nof`,
> `when` and `contains`)
> are implemented in both
> engines over the four-leaf number tower, pinned by the
> [`test/spec/constraint-*.tsv`](../test/spec/) suites. Violations
> raise the registered `constraint` code, and a pattern `re` refuses
> raises `constraint_pattern`. A preference meeting a
> constraint in a conjunct (`min(1024) & *8080`) resolves to the
> default, and the disjunct form (`*8080 | (integer & min(1024))`)
> also ENFORCES on override under the admission gate: an out-of-bound
> peer is refused rather than silently bypassing the constraint
> branch, so that spelling both defaults and validates.

### Vocabulary

Fourteen builtins join the function registry. Nine are **Band A**: full
lattice citizens with defined meet, emptiness, subsumption, and
canonical form. Five are **Band B**: evaluate-only, and reported
as such. There is no new grammar: atoms are ordinary functions.

| Atom | Band | Meaning |
|------|------|---------|
| `min(n: number\|string\|semver\|date\|time\|datetime\|duration\|uuid\|uri\|ipv4\|ipv6\|email\|bytes) : constraint` | A | value ≥ x (numeric, string with lexical order, or a scalar type by its own order) |
| `max(n: number\|string\|semver\|date\|time\|datetime\|duration\|uuid\|uri\|ipv4\|ipv6\|email\|bytes) : constraint` | A | value ≤ x |
| `above(n: number\|string\|semver\|date\|time\|datetime\|duration\|uuid\|uri\|ipv4\|ipv6\|email\|bytes) : constraint` | A | value > x |
| `below(n: number\|string\|semver\|date\|time\|datetime\|duration\|uuid\|uri\|ipv4\|ipv6\|email\|bytes) : constraint` | A | value < x |
| `neq(...vals: number\|string\|semver\|date\|time\|datetime\|duration\|uuid\|uri\|ipv4\|ipv6\|email\|bytes) : constraint` | A | value is none of the listed scalars (leaf-aware) |
| `mulof(n: number) : constraint` | A | value is a whole multiple of n, a positive number (by the value each shows) |
| `re(text p: string) : constraint` | A | string matches pattern p (unanchored, ECMA-262 syntax under `u`) |
| `len(n: number\|constraint) : constraint` | A | length/count satisfies integer constraint c, a `bytes` value counting its bytes |
| `unique(projector k?: string) : constraint` | A | members pairwise distinct (list elements, map values) |
| `must(trial c: any, text msg: string) : constraint` | B | evaluate-only check with an author message |
| `nof(n: number\|constraint, ...c: (trial any)) : constraint` | B | the number of trial schemas c that admit the value is one n admits |
| `when(trial c: any, trial t: any, trial e?: any) : constraint` | B | t admits the value where c does, and e where c does not |
| `contains(trial c: any, n?: number\|constraint) : constraint` | B | the number of members c admits is one n admits, at least one unless written |
| `rest(trial t: any, ...c?: (trial map)) : constraint` | B | t admits each member no applying cover evaluates |

### Bounds and the number tower

Three rulings, each forced by the tower's disjoint leaves
(`integer`, `float`, `biginteger`, `bigdecimal` under the pure
supertype `number`):

1. **Order is a property of the number line, not the leaf.** A
   numeric bound constrains the value's mathematical position and is
   satisfied by ANY numeric leaf at an admissible position:
   `min(0) & 0d5` is `0d5`, `above(1) & 1.5` is `1.5`. Comparison is
   exact across leaves: every binary64 is exactly a rational, so a
   `float` compares with an exact decimal without rounding, in both
   implementations. A numeric bound implies the kind `number` (the
   supertype); it never narrows the peer's leaf.
2. **Endpoints keep their written leaf.** Canon round-trips kind
   (rule R4), so `min(1)`, `min(1.0)` and `min(0d1)` are distinct
   canonical texts denoting the same bound point. When two endpoints
   at the SAME point meet (`min(1) & min(1.0)`), the survivor is the
   one whose leaf sits lowest in the tower order
   `integer < float < biginteger < bigdecimal`: a deterministic
   choice both implementations make identically.
3. **`neq` excludes by scalar identity (leaf and value**) because
   that is what scalar identity means in the lattice (`1 & 1.0` is a
   conflict; `1|1.0` keeps both alternatives). `neq(1)` excludes the
   integer `1` and admits the float `1.0`. To exclude a point on the
   whole number line, list its leaves: `neq(1, 1.0)` (the exact
   leaves are opt-in, so `0d`-free documents need only these two).
4. **`mulof` reads the value a number shows.** Divisibility does
   not survive binary rounding: the double nearest 0.3 is no multiple
   of the double nearest 0.1, though `0.3` is written as a multiple
   of `0.1` in every JSON document that carries it. So a `float`,
   divisor or value alike, is read through its shortest round-trip
   rendering, the text both implementations write for it, and the
   exact leaves as they are: `mulof(0.1) & 0.3` is `0.3`, and
   `mulof(1) & 1.0` is `1.0`. Like a bound, `mulof` implies
   `number` and never narrows the leaf.

String bounds (`min("a")`) use lexical code-point order and imply
`string`. A scalar type's bounds (`min(semver("1.0.0"))`) use that
type's own order and imply the type: see
[Scalar types](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes). Mixing domains in one meet
(`min(0) & min("a")`) is empty and yields nil.

The definition's rules for the bounds are those of `Judge` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean), over the order of `Number` in [`spec/Aontu/Data.lean`](../spec/Aontu/Data.lean) and code-point order on strings; `mulof` reads the decimal a float shows; and the strict bounds sit under their closed ones, `above_le_min` and `beneath_le_max` in [`spec/Aontu/Order.lean`](../spec/Aontu/Order.lean).

### The meet

`atom & atom` (same domain) is symbolic: decided at
schema-composition time, before any data arrives:

| Meet | Result |
|------|--------|
| interval & interval | intersection: `min(0) & min(5)` → `min(5)`; `min(2) & max(10) & max(7)` → `min(2)&max(7)` |
| `neq` & `neq` | exclusion-set union, arguments sorted |
| `re` & `re` | regex-set accumulation (patterns sorted; never simplified) |
| `mulof` & `mulof` | divisor accumulation, sorted by value, one value kept once; no least common multiple is synthesised |
| `len(c1)` & `len(c2)` | `len(c1 & c2)`: the count atom reuses the numeric algebra recursively |
| bound & kind | domain narrowing: `integer & min(0)` keeps both (interval gains the integral-domain flag); `number & min(0)` keeps `min(0)` (already implied); `string & min(0)` → nil |
| bound & concrete scalar | membership by exact comparison → the scalar, or a two-site nil |
| bound & `must` | both kept; `must` stays opaque |
| `nof` & `nof` | both kept, sorted by canon, with one canon once; their branches are never deduplicated |

Meets are commutative and idempotent by construction (normalisation,
not term order, defines the result) so the lattice guarantee is
preserved.

The computed meet is `meet` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean), two atoms that share no value meeting in `nil` (`admits_residual`), and `admits_meet` is the guarantee: the term it computes admits a value exactly when both sides do, whatever the term order.

### Emptiness

Decided **eagerly at unification time** where it is exact, and never
guessed where it is not:

- Empty interval: `min(5) & max(3)` → nil, both sites reported.
- Integral gap: an integral-domain interval containing no integral
  value: `integer & above(1) & below(2)` → nil. (Applies when the
  domain is narrowed by `integer` or `biginteger`, or by a whole
  divisor, whose multiples are all whole: `mulof(1) & above(1) &
  below(2)` → nil.)
- Point deletion **requires a narrowed leaf**: `min(3) & max(3)`
  admits the point 3 in any numeric leaf, so `neq(3)` (which excludes
  only the integer `3`) does NOT empty it, but
  `integer & min(3) & max(3) & neq(3)` → nil. This is the tower
  re-derivation of the pre-tower example, and the spec rows pin both
  directions.
- `len(c)` is empty iff `c & integer & min(0)` is.
- Regex emptiness is deliberately approximate: distinct `re` atoms
  accumulate and are never declared empty: sound (no false
  conflicts), incomplete (some contradictions surface only against
  data).
- A Band B atom is never declared empty: `must`, `nof`, `when` and
  `contains` are decided against data, where `nof(3, string, number)`
  refuses every value.

In the definition a bound interval with nothing in it is `nil` at the meet, `emptyBounds` in [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean), and a trial schema is never empty there: `nof`, `must`, `when` and `contains` are rules of `Judge` decided against a datum, and `Vet` tries a container with its trials once it has its members.

### Subsumption

*The `subsume` query implements this table in both engines (its
per-former rules are in [Subsumption](#subsumption) above). One
mapping to note: the
query answers the `must` row's "never" as `undecided` with reason
`sub_evaluate_only`, and a `nof`, a `when` or a `contains` on the
general side the same way: the admitted set is opaque, which is
undecided rather than refused. A row that does not hold is not yet a
no: the query answers `does_not_subsume` only with a failing case it
finds, and `undecided`, with reason `sub_no_witness`, where it finds
none.*

`A ⊒ B` ("A subsumes B", B is an instance of A) holds when **every
value B admits, A admits too**. It is the lattice's own order, and for
this algebra it is decided per atom family rather than by search. Three
properties make it useful: it is reflexive (`A ⊒ A`), transitive, and
`A ⊒ B` exactly when `A & B` is `B`, so an implementation has a free
cross-check against the meet table.

**Sound, and approximate where marked.** A row that holds proves the
order. A row that fails proves nothing on its own, so where a rule
below cannot decide, the table **does not say** that A subsumes B, and
never guesses. The `subsume` query built on it then looks for a failing case
before it answers `does_not_subsume`. Two rules are approximate in
this sense and are marked; the rest are exact.

| A (general) | B (specific) | A ⊒ B when |
|-------------|--------------|------------|
| no kind     | any          | always: an unnarrowed residual admits every leaf its domain has |
| `number`    | any numeric leaf, or a numeric residual | always: the supertype admits every leaf |
| leaf `k`    | leaf `k'`    | `k == k'`; distinct leaves are disjoint, so neither subsumes the other |
| interval    | interval     | A's interval contains B's: A's lower endpoint is at or below B's, A's upper at or above, and where endpoints coincide A's may not be the open one |
| interval    | concrete scalar | the scalar is admitted by A (the membership rule of the meet) |
| no bound on a side | any    | an absent endpoint is ±∞ and contains everything |
| `neq(S)`    | `neq(T)`     | `S ⊆ T`: excluding *fewer* values is more general. `neq(1) ⊒ neq(1,2)` |
| `neq(S)`    | concrete scalar | the scalar is in neither S nor excluded by A's other atoms |
| `mulof(a)` | `mulof(b)` | **approximate**: some divisor of B is a multiple of a, or B is integral and 1 is a multiple of a. `mulof(2) ⊒ mulof(4)`, `mulof(0.5) ⊒ integer` |
| `re(P)`     | `re(Q)`      | **approximate**: `P ⊆ Q` as a *set of pattern strings*. Adding a pattern narrows, so `re("a") ⊒ re("a")&re("b")` |
| `len(c)`    | `len(d)`     | `c ⊒ d`, recursively: the count atom reuses this same table over the integer domain |
| absent `length`/`unique` | present | always: an unsized residual admits every size |
| `unique(k)` | `unique()`   | always (reflexive); nothing else subsumes or is subsumed by it |
| `must(f)`   | anything     | **never**: a Band B predicate is opaque, so A's admitted set is unknown |
| anything    | `must(…)`    | decided by A's other atoms alone; an extra `must` on B can only narrow B |
| anything    | nil (empty)  | always: the empty set is an instance of everything |

A whole residual subsumes another when **every** row above holds for the
corresponding atom families, and the domains agree (a numeric residual
never subsumes a string one, or a container one).

**Why the two approximations are where they are.** `re` compares
patterns as *text* because deciding that `^a` admits everything `^ab`
admits is regex containment, which this algebra deliberately does not
do: the same ruling that stops two `re` atoms being declared empty at
composition time. `must` is opaque by construction: that is what Band B
*means*. In both cases the table answers "not shown", and the query
reports a difference only where it finds a value that shows one:
`re("^a") ⊒ re("^ab")` is `undecided`.

**Normalisation makes the spelling irrelevant.** Subsumption is decided
over the *normalised* residual, so two spellings of one constraint
subsume each other in both directions. `min(0)&max(10)` and `max(10)&min(0)`
normalise identically, and the canonical atom order below is what makes
that true by construction rather than by a special case.

The algebra's own table is theorems of `⊑` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean): an interval below one that contains it (`min_le_min_iff`, `max_le_max_iff`, `min_le_above_iff`, `max_le_beneath_iff`, `above_le_min_of_le`, `beneath_le_max_of_le`, and `min_str_le_min_iff` and `max_str_le_max_iff` for strings), a concrete number below the bounds that admit it (`lit_le_min_iff` and the rest), `neq_le_neq` and `len_le_len`, `mulof_le_mulof` for a divisor below one that divides it, and `integer_le_mulof`, `biginteger_le_mulof`, and `lit_num_le_mulof` for an integral side or a whole multiple below a divisor of one. `leDecF` decides them with its proof, and `not_le_of_witness` refutes with one instance.

### Endpoint tightening: lazy endpoints, eager emptiness

The pre-tower draft left open whether `integer & above(0.5)` should
rewrite to `integer&min(1)`. **Decided: no endpoint rewriting.**
Under the tower, a synthesised endpoint must be given a leaf the
author never wrote (`1`? `0d1`?), and that invented spelling leaks
into canonical text and, later, canon hashes. Emptiness needs no
synthesis, so the algebra keeps *eager emptiness* (the
composition-time contradiction detection that is the point of Band A)
with *lazy endpoints* (canon stays what was written, normalised only
by the meet rules above).

### Canonical form

A residual constraint renders as its normalised atoms joined by `&`
in a fixed order (**kind, lower bound (`min`/`above`), upper bound
(`max`/`below`), `neq` (arguments sorted), `re` (patterns sorted),
`length`, `unique`, `must`**) no spaces, reparseable, endpoint leaves
preserved:

```aontu
a: integer & max(10) & min(0) & min(2)
# canon: {"a":integer&min(2)&max(10)}
```

`parse(canon(v)) == v` holds for every atom and every normalisation
rule: the reparse produces a conjunct of atoms that normalises back
to the identical residual. Spec rows pin a round-trip and an
order-independence case (`min(0)&max(10)` vs `max(10)&min(0)` →
identical canon) for each rule.

Two renderings follow from that round trip rather than from taste:

-  **`length`'s argument renders unabridged**, implied parts and all:
  `len(3)` canonicalises to `len(integer&min(3)&max(3))`, because
  that *is* the residual the count must satisfy (`len(c)` always
  meets `integer & min(0)`; see [`length`
  semantics](#len-semantics)). Abbreviating it would mean a second
  set of rules for when the implied parts may be dropped, and canon is a
  normal form ([`aontu hash`](reference-api.md#aontu-hash) digests it) not
  a pretty-printer.
- **A bare domain is spelled out when nothing implies it.** An order
  atom's argument names its own domain, so `min(2)` need not say
  `number`. A sizing residual carries no order, so `string & len(3)`
  renders as `string&len(...)`: drop the `string` and the reparse would
  admit lists and maps of three members too.

### `re` and the pattern language

`re(p)` admits a string matching `p`. Matching is **unanchored**, so
`re("el")` admits `"hello"`; anchor with `^` and `$` to constrain the
whole string. The string kind is implied, so `string & re("x")`
canonicalises to `re("x")`: the same rule that makes `number & min(0)`
canonicalise to `min(0)`.

**The pattern is ECMA-262's**, as JavaScript writes one under the `u`
flag in ECMA-262 2025, and aontu reads and matches it itself, the same
in both implementations. No host regex engine sees it, so a pattern means one thing everywhere,
and a match costs time in proportion to the length of the string for
every pattern: the engine steps through the string once and never goes
back.

**What `re` accepts**

| | |
|---|---|
| literals | `a`; `\` before any of `^ $ \ . * + ? ( ) [ ] { } \| /` to mean it literally; `\xHH`, `\uHHHH` (a surrogate pair of them is one code point), `\u{H…}`, `\cX`, `\0`, `\t \n \r \f \v` |
| classes | `[abc]`, `[^abc]`, `[a-z]`, `[]` for no character and `[^]` for any; `\-` and `\b`, a backspace, inside a class |
| properties | `\p{…}` and `\P{…}`: a `General_Category` value or group (`\p{L}`, `\p{Lu}`, `\p{gc=Lu}`, `\p{General_Category=Letter}`), a script (`\p{sc=Greek}`, `\p{Script=Grek}`), `Script_Extensions` (`\p{scx=Hira}`), or a binary property (`\p{Alphabetic}`, `\p{ASCII}`, `\p{Any}`, `\p{Assigned}`), each name spelled exactly as ECMA-262 lists it |
| abbreviations | `\d \D \w \W \s \S` and `.` |
| repetition | `*` `+` `?` `{n}` `{n,}` `{n,m}`, and the lazy forms `*?` `+?` `??` `{n,m}?` |
| grouping | `(…)`, `(?:…)`, `(?<name>…)`, alternation `a\|b` |
| anchors | `^` `$` `\A` `\z` `\b` `\B` |

**aontu defines the abbreviations**, and they are not ECMA-262's:

| written | means |
|---|---|
| `\d` / `\D` | `[0-9]` / `[^0-9]` |
| `\w` / `\W` | `[0-9A-Za-z_]` / `[^0-9A-Za-z_]` |
| `\s` / `\S` | `[ \t\n\r\f\v]` / `[^ \t\n\r\f\v]` |
| `.` | `[^\n]` |
| `\A` / `\z` | `^` / `$` |

These are the small ASCII sets deliberately. **`\s` is those six
characters only**: it does *not* match U+00A0 or the other Unicode
spaces, though ECMA-262's `\s` does, because a non-breaking space in a
config value is a mistake worth catching rather than a space worth
accepting in silence. `.` excludes only the newline, where ECMA-262's
also excludes the carriage return, U+2028 and U+2029. `\A` and `\z` are
`re`'s own, and ECMA-262 has neither. `\b` and `\B` divide the ASCII
word characters from the rest, as ECMA-262 does. Matching counts **code
points**, not UTF-16 code units.

The Unicode properties are those of the Unicode Character Database
18.0.0, generated into both implementations from one pinned source.

**What `re` refuses**, with `constraint_pattern` and the reason:

| Construct | Why |
|-----------|-----|
| a syntax error, as ECMA-262 defines one under `u`: an escape it does not read (`\q`, `\Z`, `\x{41}`, `\-` outside a class), a lone `{`, `}`, `]` or `)`, a quantifier with nothing to repeat (`*a`, `^{1}`, `\b*`), bounds out of order (`a{2,1}`, `[z-a]`), a class escape ending a range (`[\d-z]`), a property ECMA-262 does not name (`\p{lu}`), one group name twice outside separate alternatives | the pattern means nothing |
| backreferences `\1`, `\k<name>` | not a regular language: an engine that never goes back cannot match one |
| lookaround `(?=…)` `(?!…)` `(?<=…)` `(?<!…)` | the same |
| a modifier group, `(?i:…)` or `(?-i:…)` | its flags change what a character matches, and aontu applies none |
| a pattern that compiles past **100,000 instructions** | counted repetition copies what it repeats, so `(?:a{1000}){1000}` is a million copies; the bound fixes the most a match can cost before any string arrives |
| groups nested deeper than **256** | the depth the parser reads to |

A quantified group that holds a quantifier or an alternation, which a
backtracking engine runs in exponential time (`(a+)+$` against
twenty-nine `a`s and a `!` takes 45 seconds in JavaScript), costs aontu
the same linear time as any other pattern, and is accepted.

The refusal message names the reason *and* restates what `re` accepts,
so an author never has to find this page to recover.

Patterns **accumulate** and are never simplified: `re("x") & re("a")`
keeps both (sorted by pattern text in canon), and a value must match
every one. Two `re` atoms are never declared empty at composition time,
because deciding that one pattern excludes another is regex
containment, which this algebra deliberately does not do. A contradiction
between patterns therefore surfaces against data, not against the
schema.

Canon renders the pattern **as written**: canon round-trips source,
and the semantic hash ([`aontu hash`](reference-api.md#aontu-hash)) is
taken over canon. The JSON Schema exporter writes it as ECMA-262 text
that means the same, with `\s` as its six characters and `.` as
`[^\n]`.

### `len` semantics

`len` applies to strings, `bytes` values, lists, and maps, with the
domain fixed by the peer:

- **strings**: length in **Unicode code points**: not UTF-16 code
  units (TS's native count) and not bytes (Go's): `len(1) & "𝄞"`
  holds, in both implementations. Astral-plane rows are part of the
  spec suite, not an implementation accident.
- **`bytes`**: length in **bytes**: `len(5) & bytes("aGVsbG8=")` holds,
  though its text has eight characters. A value of another scalar type
  has no length.
- **lists**: element count. **maps**: entry count.

Its argument is any integer-domain constraint: `len(3)` means exactly
3; `len(min(2) & max(5))` means between 2 and 5. Every argument meets
`integer & min(0)` (a count is a non-negative whole number) which is
what makes `len(max(-1))` and `len(1.5)` empty on their own, and what
canon renders.

Like every other atom's argument, it **residuates** until it settles:
`len($.n)` waits for `$.n`, then checks the count. Only
a *settled* argument of the wrong shape (a string, a boolean, a
contradictory kind) is refused.

A sizing residual has **no domain of its own** (a count says nothing
about what is counted) so meeting a kind *sets* one rather than merely
agreeing with it. `string & len(3)` is a three-character string,
`bytes & len(3)` is three bytes, and `number & len(3)` is empty,
because a number has neither a length nor members. `min(2) & unique()`
and `re("^a") & unique()` are empty for the same reason, and so is
`min("a") & unique(k)`: a projector leaves what `unique` asks of its
value the same.

**`length` counts what generates.** An optional key that never resolves
is dropped at generation, so it does not count, and neither does one
whose value generates an empty map or list. The constraint is a
claim about the data, and the data is what comes out:

```aontu
a: string & len(3)
a: abc
b: len(1) & { x:1 y?:number }
```

```json
{"a":"abc","b":{"x":1}}
```

`b` holds because the generated value is `{"x":1}`: one member.

**When the count is decided.** An optional key **survives unification
carrying its unresolved value** (`{x:1, y?:number}` canonicalises as
`{"x":1,"y"?:number}`) and is dropped only in generation
(`BagVal.gen`). It is tempting to conclude that the count is therefore
unknowable until generation, and that `length` must wait for a drop. It
must not: nothing in the fixpoint performs that drop, so an atom waiting
for it waits forever.

The count is knowable earlier, because *whether a member will generate*
is decided before generation runs. A member is skipped by generation
when it carries a `type` or `hide` mark, or when it is an optional key
whose value cannot generate. So:

- **Every optional child settled**: this includes `{x:1, y?:number}`,
  where the map converges immediately and `y` holds an
  unresolved kind. The count is known, and `length` decides at composition
  time like every other atom, `len(1) & {x:1, y?:number}` included.
- **Some optional child still converging**: `{x:1, y?:$.z}` before `z`
  resolves, where the child's fate genuinely is not yet decided. `length`
  **residuates**: it stays in place and is retried, exactly as an
  arithmetic operator with a non-concrete operand does.

So `length` is eager in the ordinary case and defers only where the answer
is not yet determined, which is the same discipline every other
deferring value in the language follows. What is never deferred is the
atom's own arithmetic: `len(min(5) & max(3))` is empty at composition
time whatever map it meets, because the inner interval is empty on its
own.

`len(c)` is a rule of `Judge` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean), judging a string, a list or a map as `c` judges its size, an integer, and refusing a scalar, which has no size; `len_le_len` in [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean) carries the order of `c` to it where the general `c` is in `len`'s domain, so `len(1)` is below `len(number)` but not below `len(any)`, which admits no size, and a container literal longer than its size allows is a conflict of the schema, an `error`, as both engines answer. `meetClash` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) reads the size with its lower ends dropped against the count of the members a container holds where the meet reads it, each one it requires a container or a value that generates, so an exclusion or a multiple the count breaks is a conflict too, as in `len(neq(2)) & {x: 1, y: 2}`, while `len(1) & [1, integer]` waits for its second member. `Val.staged` reads each such conflict as `nil` where it stands, so a clashing arm drops, and a container the data gives too long for its size is `invalid` at the meet whatever else is incomplete. Generation tries a literal shorter than its size, after the fills, and refuses it unless the data brings the members it lacks.

### Sizing atoms fold last

There is one more rule the sizing atoms need, and it is not shared with
the order atoms: **`length` and `unique` are the last terms of a conjunct
to fold.**

An order atom may decide the moment it meets a scalar, because meeting
further scalars can only narrow: `min(2) & 1 & 2` is a conflict however
it is grouped. A sizing atom cannot, because meeting further containers
*grows* the member set:

```aontu
a: len(2)
a: { x:1 y:2 }
```

```json
{"a":{"x":1,"y":2}}
```

Layering fragments like this is the point of the language, and an atom
that folded early would count `{x:1}` alone and refuse it. So the two
kinds of atom take different slots in the conjunct sort order (`cjo`):
the order atoms fold before containers, the sizing atoms after every
value that could contribute a member. The size is then read once, from
the merged container.

Written order does not matter (`a: {x:1} a: {y:2} a: len(2)` is the
same value) which is the property the sort order exists to guarantee.

**`must` folds last for the same reason**, and the slot is named for
what the three atoms share rather than for sizing alone: `length`,
`unique` and `must` all need the *whole* value. An evaluate-only check
run against the first fragment would refuse `a: must(len(2),m)` /
`a: {x:1}` / `a: {y:2}` on a count of one, exactly as an early-folding
`length` would.

**And "last" reaches past the document.** Sorting the atom to the end of
its conjunct is only half the rule, because a container can settle in
one document and still gain members from another: the data half of a
[`vet`](reference-api.md#aontu-vet) meet, an
[`@` include](#source-loading-), a later [`pack`](#generating-children-pack-and-each).
An atom that decided when its own conjunct settled decided too early
there, and `vet` then reported `valid` for data the evaluator refuses.

So a sizing verdict is taken only when **more members cannot change
it**: members accumulate under unification, they are never removed:

| reading | permanent? | what happens |
|---|---|---|
| an upper bound **violated** | yes: more members only add | refuse now |
| an upper bound **satisfied** | no | the atom stays on the value |
| a lower bound **satisfied** | yes | that reading is spent |
| a lower bound **violated** | no | the atom stays on the value |
| a **duplicate** found | yes | refuse now |
| distinctness **so far** | no | the atom stays on the value |

Anything provisional **residuates**, exactly as an atom over a container
that has not settled does, and is decided at **generation**, which is
where nothing more can arrive. So `len(min(1)) & {&: {r: integer}}`
no longer refuses the schema it was written for, and
`len(max(2)) & {&: {r: integer}}` no longer passes three records.
A residuated atom is visible in [canon](#canonical-form), which is the
correct rendering: the value really does still carry the constraint.

### `unique` semantics

`unique()` holds when the members of a container are **pairwise
distinct**, compared by **canonical form**: two members are the same
member exactly when their canons are equal.

Canon is the right yardstick because it is already this language's
normal form for "the same value": `ConstraintVal.same` compares canons,
and `DisjunctVal` deduplicates members that way. It is deterministic,
byte-identical across the two implementations (every `canon` spec row
pins that), and it is defined for *every* value, which scalar identity
is not.

For scalar members it reduces exactly to scalar identity (leaf *and*
value) because canon round-trips kind: `1` and `1.0` canon differently,
so `[1, 1.0]` is distinct under the number tower, exactly as `1 & 1.0`
is a conflict. For **container** members it gives structural equality
without a separate rule: `[{x:1},{x:1}]` is not unique, because both
elements canon as `{"x":1}`, and `[{x:1},{x:2}]` is.

It applies to two shapes:

- **lists**: the elements are pairwise distinct.
- **maps**: the entry *values* are pairwise distinct. (Keys are
  distinct by construction, so there is nothing to check there.)

Any other peer (a string, a number, a boolean, `null`) is a domain
conflict: no scalar has members. The members it does compare are the
members that *generate*, the same set `length` counts, so a `hide`n entry
and a dropped optional are not members here either.

**`unique(k)` is uniqueness by projection.** "No two services share a
port" compares one field of each member rather than the whole member,
and the atom's single argument is that projector: the arity was
reserved for it, and is now spent:

```aontu
services: unique(port) & {
  api: { port:8080 name:"api" }
  auth: { port:8443 name:"auth" }
}
```

```json
{"services": {
   "api":  {"port": 8080, "name": "api"},
   "auth": {"port": 8443, "name": "auth"}}}
```

A member with no such key **fails** rather than being skipped:
distinctness that cannot be shown is distinctness the collection does
not have, and skipping would let one keyless record hide a duplicate.
A member that is not a map fails for the same reason: it has no key
to project.

`unique(a) & unique(b)` demands **both**; the keys accumulate rather
than the later one replacing the earlier, since each names a different
axis of distinctness and dropping either would silently weaken the
constraint. Canon renders them sorted after the bare atom
(`unique()&unique("a")&unique("b")`), so two documents saying the same
thing render the same string. In subsumption, a general `unique(k)`
needs the same key on the specific side (distinctness on `port` says
nothing about distinctness on `name`) while a specific that adds a
key still subsumes, because more distinctness is narrower.

`unique()` and `unique(k)` are rules of `Judge` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean), comparing members, or the values under `k`, as values by `Data.Same` in [`spec/Aontu/Data.lean`](../spec/Aontu/Data.lean), and refusing a scalar, which has no members. Where the meet reads a container's members, two written alike are a conflict there (`Val.refusesAtMeet`), so `unique() & [1, 1]` is an `error` and `unique()` against the data `[1, 1]` is `invalid` whatever else is incomplete.

### Cross-field bounds and residuation

An atom whose argument contains an unresolved reference, or whose
peer is not yet concrete, **residuates**: no error, stays in place,
re-evaluated on later fixpoint passes. Atoms only ever suspend or
intersect (never force evaluation) so evaluation order cannot
change results.

```aontu
scaling: floor: 2
scaling: ceiling: 10
scaling: target: integer & min($.scaling.floor) & max($.scaling.ceiling)

# target normalises to integer&min(2)&max(10) once floor/ceiling resolve
```

A residual that survives to generation is an error, exactly like an
unresolved kind today; exhaustion of the pass budget while residuals
are still refining is `budget_passes` ([the trust
contract](trust.md), clause 2).

Two fields can't bound each other. In
`x: {lo: integer & max(.hi), hi: integer & min(.lo)}` each waits for the
other, a [cycle](#recursive-references-fixpoints), so the engine answers
`path_cycle`, with a default on both fields too. A
[`must`](#band-b-must) beside the map holds such a rule, since it reads
both fields.

A field that's still a kind is no argument. In the output, where
nothing can fill it any more, a check beside a kind is refused:
`a: integer` with `b: integer & min(.a)` is `invalid-arg`. In the body of
a `type()`, a `hide()` or a declared name, in a template and in an arm of
a choice, the check waits, and each use makes it over its own field:

```aontu
%Range = { lo:integer hi:integer & min(.lo) }
night: %Range & { lo:22 hi:30 }
```

```json
{"night":{"hi":30,"lo":22}}
```

With `hi: 20` there, `night` is refused, as `constraint`. A call and a
generator over such a field wait the same way, such as `upper(.c)` where
`c` is `string`, and `each(.l, _)` where `l` is `list`.

What two values or two kinds refuse doesn't wait. A document that holds
`%T = {a: 1, b: .a & 2}` is an error, whether or not anything uses `%T`.

`aontu vet` has data still to come, so there each check over a field with
no value waits for the data, wherever the schema writes it: beside a
kind, in a type, a hidden map or a name, in a template or in an arm. For
`r: {lo: integer, hi: integer & min(.lo)}`:

| Data | `vet` | `--no-fill` | `--partial` |
|---|---|---|---|
| `{"r": {"lo": 3, "hi": 4}}` | `valid` | `valid` | `valid` |
| `{"r": {"lo": 3, "hi": 2}}` | `invalid` | `invalid` | `invalid` |
| `{"r": {"hi": 4}}` | `incomplete` | `incomplete` | `valid` |

A choice with no default, an `any`, a bound, an optional field and a
`match` whose subject has no value hold no value yet either.
A field with a default holds one, so `vet` refuses a
check over it whatever the data, as the output does.

The schema is still an `error`, whatever the data, where no data can mend
it. `hi: integer & min(.name)` with `name: string` is one, since a string
bounds no integer, and so is a cycle. A call over such a field,
`upper(.c)`, isn't a check, and `vet` refuses it where the output does.

The definition reads a bound over a term as the bound itself once each
argument reads as a number or a string, by `bndOf` in
[`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean). An argument
outside the bound's domain, a written `nil`, a boolean, `null`, a
container, a kind, a bound, a pattern, a trial or a meet, or a number and
a string together under `neq`, makes a bound that admits nothing, whatever
form the argument takes, so data that meets it is `invalid`, and in a `filter`'s
condition it refuses each member the condition tries. An argument that is
or holds a path to a field with no value yet makes no bound:
`Decls.checksWait` in
[`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean) reads the check as a
term that waits, so `lo: number, t: min($.lo)` admits
`{"lo": 2, "t": 3}`, and `{"t": 3}` alone is `incomplete`. A field that
no value could make a bound of, such as a boolean's kind, still makes one
that admits nothing. Each argument
reads by value, as an operand of `+` does: a default is its value, and
so is any term whose arms all hold one value, so over `lo: *2`,
`min($.lo)` is `min(2)`. A choice still to make that is written in the
bound, or that holds a default, is no argument at all, an error whatever
the bound meets, as a size that holds one is, and so is an argument that
never settles. One with no default, read through a path, waits as a kind
does. A choice the meet or a dead arm
settles to one arm is that arm, as in a size, so `min(1 | (1 & 2))` is
`min(1)`, and so is `min(nil | 1)`, whose written `nil` holds no value. A `neq` over a sole list that isn't
empty reads its elements as its arguments, `neq([1, 3])` as
`neq(1, 3)`, and an element that has no value yet waits as an argument
does. The atom that
admits nothing meets `any` as itself and anything else as a
contradiction, so `min(true) & integer` is an error. Rows from bd0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to it. A bound in a generator's template or in a `filter`'s condition
reads a relative path where its instance lands, and rows from bg0 on
hold both engines to that. A size over a path, `len($.n)`, reads as
the size of the count it names, since `len` takes a term. A kind or a
bound over numbers is a size already, so `len($.n)` over `n?: integer`
reads as `len(integer)`. A size reads
by value as a bound does, so `len(*2)` is `len(2)`, and
`len(*2 | integer)` is an error, as are the counts of `nof` and
`contains` that hold such a choice. One over a path to a choice with no
default, to `any` or to a trial waits. One over a path to a string admits
nothing, as `mulof` over a path to zero or a
negative number does. `len(any)` and `len` over a written trial admit no
size either: `any` and a trial name no count, though each admits numbers (`Val.unsized` in
[`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean)).

### Formats: `format`

`format(g)` admits a string the grammar `g` reads to its end. Like `re`,
it is in the string domain, and two of them both hold. `g` is RFC 5234
ABNF with RFC 7405's `%s` and `%i` strings, the form `abnf()` takes, or
the name of a format. A string that is one rule name is a name, and
any other string is a grammar, which holds a rule and so an `=`.

The names are the nineteen JSON Schema formats: `date-time`, `date`,
`time`, `duration`, `email`, `idn-email`, `hostname`, `idn-hostname`,
`ipv4`, `ipv6`, `uri`, `uri-reference`, `iri`, `iri-reference`, `uuid`,
`uri-template`, `json-pointer`, `relative-json-pointer` and `regex`.
Every name but `regex` is committed under `grammar/format/`, and
`regex` admits a pattern `re()` admits.

Three more names are the [encodings](#encodings-encode-and-decode)
that `encode` writes. Each is a grammar of RFC 4648, committed beside
the others:

| name | admits |
|------|--------|
| `base64` | the alphabet of section 4, padded with one or two `=` to a multiple of four characters |
| `base64url` | the alphabet of section 5, with no padding and a length that is never one more than a multiple of four |
| `hex` | an even number of hexadecimal digits, in either case |

One more name is `semver`, a version by Semantic Versioning 2.0.0, and
its grammar is the one the [`semver` call](#versions-semver) reads.
`format("semver")` checks a string, which stays a string. So do
`format("date")`, `format("time")`, `format("date-time")`,
`format("duration")`, `format("uuid")`, `format("uri")`,
`format("ipv4")`, `format("ipv6")` and `format("email")`, whose
grammars the calls of the same names read, `datetime` reading
`date-time`: see [Scalar types](#scalar-types-semver-date-time-datetime-duration-uuid-uri-ipv4-ipv6-email-bytes).
Each of those names is a kind as well, so it is written in quotes:
`format(uuid)` is `name_kind`. The three encodings are the grammars
that the [`bytes`](#bytes-bytes) call reads, so `format("hex")`
checks a string that spells bytes, and `bytes(t, "hex")` reads the
same text as a `bytes` value. Both read the text directly, with no step
bound.

Any other name refuses with `format_unknown`.

```aontu
token: format(base64url) & encode("hello", base64url)
bytes: format(hex) & "FF"
```

```json
{"token": "aGVsbG8", "bytes": "FF"}
```

Each encoding admits the empty string, which `encode` writes for `""`.
Each holds the bits that pad the last character to zero, as `decode`
does, so `format(base64) & "aG=="` refuses with `parse_failed`. A format
reads characters and never the bytes they spell. So `format(base64)`
admits `"/w=="`, whose one byte is not UTF-8, and `decode("/w==",
base64)` refuses it. Every other text that `decode` refuses, its format
refuses too.

A committed format is one grammar or several, and a string meets every
one: `date-time` holds a leap second to the last minute of a UTC day
(RFC 3339 section 5.7) in grammars of its own, and `idn-hostname` holds
IDNA2008's Bidi rule (RFC 5893) and each contextual rule of RFC 5892 in
one each. Each reads what the grammar in its RFC reads, with these
limits:

- `hostname` and `idn-hostname` hold an A-label to its ASCII syntax and
  never decode it, so Punycode that decodes to nothing valid is
  admitted, and a U-label's A-label form is not measured;
- `idn-hostname` reads UTS #46's mapping of one code point to one and
  its ignored code points, from the Unicode Character Database 18.0.0,
  and refuses a code point mapped to several, one that only
  normalisation reaches, and a trailing dot;
- `email` and `idn-email` do not count RFC 5321's size limits;
- a `uri-template` literal admits `'`, which RFC 6570 excludes and the
  JSON Schema Test Suite takes as valid.

```aontu
when: format("date") & "2024-02-29"  # "2024-02-29"
code: format("v = 2DIGIT") & "1"  # parse_failed: the text ends too soon
```

aontu reads and runs a format's grammar itself, one character at a time
and never going back, so it admits only a grammar the next character
always decides. No two alternatives of a rule may begin with the same
character. An option or repetition may not begin with a character
that can follow it. No rule may reach itself before reading a
character, and no rule may hold a prose value. A grammar that breaks
one of these refuses with `format_grammar`, naming the rule and the
character; one that does not compile refuses with `abnf_grammar`. RFC
3986's `dec-octet` as published begins two alternatives with `1`, and
reads the same language once the next character decides it:

```aontu
a: format("v = DIGIT / %x31-39 DIGIT / \"1\" 2DIGIT")  # format_grammar
b: format("v = \"0\" / %x31-39 [DIGIT [DIGIT]]") & "199"  # "199"
```

A string the grammar refuses is `parse_failed`, naming the format, or
the grammar's first rule, and the first character it could not read;
so is one the recognizer has not read to its end in 1,000,000 steps,
but for an encoding, which has no step bound. The empty string is
admitted exactly where the grammar's first rule matches it. Canon
sorts formats by their argument, writes each once, and puts them after
`re`. Subsumption compares two formats as text, as it compares two
patterns. `aontu jsonschema import --format-assert`
writes a JSON Schema `format` as this atom, and `aontu jsonschema`
writes it back as `format`. It writes a grammar, or an encoding, which
JSON Schema doesn't define, as `x-aontu-format`: see
[Import JSON Schema](how-to/import-json-schema.md#assert-formats).

### Band B: `must`

`must(c, msg)` wraps any aontu value as an evaluate-only check: it
residuates until its peer is settled, then holds the peer to the
admission trial of `c`, as [`nof`](#band-b-nof) holds each branch, so
`must(c, msg)` asks what `nof(1, c)` asks. Their meet must add nothing
the peer lacks, but an optional member, and generate the peer itself:
`must({a: 1}, "m") & {}` is refused, where `must({a?: number}, "m") &
{}` passes. A conflict still refuses at the meet, since no later member
can retract it. On failure the author's message is attached to the nil
(`NilVal.details`). `must` never participates in emptiness or
subsumption, and any report including one states that the check was
evaluate-only: the channel for domain rules beyond the algebra.

A path in `c` reads the fields of the value under trial, so one `must`
beside a map holds a rule over two of them:

```aontu
%Range = { start:integer end:integer } & must({ end:min(.start) }, "ends early")
night: %Range & { start:22 end:30 }
```

```json
{"night":{"end":30,"start":22}}
```

With `end: 20` there, `night` is refused, as `must`. The check waits
until the data gives both fields, wherever the rule is written, and so
does `aontu vet`.

A conflict anywhere in `c` makes the document an error, as one
anywhere in a schema does, since both engines read `c` as they build
the check: `must({b?: 1 & 2}, "m")`, with a conflict at an optional
member, and `must(len(1) & [1, 2], "m")`, whose list is too long for
its size. A conflict in a spread of `c` refuses only a member it's
tried on, and an arm that holds one drops. A size, the count of `nof`
and of `contains`, the source of `filter` and the scrutinee of `match`
read the same way.

A written `nil` in `c` is no conflict, and reads as it does anywhere:
`must({b?: nil}, "m")` admits a value without `b` and refuses one that
supplies it.

`must(c, m)` asks what `nof(1, c)` asks: `judge_must_iff_nof` in [`spec/Aontu/Trial.lean`](../spec/Aontu/Trial.lean). A path in `c` into the value under trial, `$.v.name` in `v: must(…)`, reads in the definition the field the rest of the document holds there, by `Val.dropSelf` in [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean), and so does a relative path that reaches it, `.name` in the condition's `x`. Both engines read it the same way, as #895 and #917 asked. The reading makes a trial `nil` where an argument both engines read as they build it holds a conflict anywhere, its staged normal form not standing: `Decls.clashes` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), held to both engines by rows `td0` on of [`test/spec/def-trial.tsv`](../test/spec/def-trial.tsv).

### Band B: `nof`

`nof(n, ...c)` counts the trial schemas `c` that admit the settled
value, and requires the count to be one `n` admits: an integer, or a
count constraint over the integers, as `len` takes. A branch admits the
value when their meet adds nothing and generates the value itself, so a
branch with a member the value lacks, required or filled by a default,
does not: `nof(1, {x?: number}, {y?: string}) & {x: 1}` counts both
branches and is refused, where `nof(1, {x: number}, {y: string})` counts
one. A scalar is tried at the meet and a container at generation, when
no member can still arrive. A branch is tried while the branches left
can still change the verdict, in canon order: `nof(min(1), …)` stops at
the first that admits, `nof(0, …)` refuses at the first that admits,
and `nof(1, …)` refuses at the second. A branch that holds a conflict
anywhere, at its top or at a member as `{b?: 1 & 2}` does, admits
nothing, as `nil` does, and a reference that names nothing is the
document's error. A written `nil` in a branch is no conflict.

Each trial is asked once for each position, trial schema and value in
an evaluation, and every later ask reads that first verdict. The trials
an evaluation runs are counted, and past the budget of 100000 the atom
that asked is refused with `trial_budget`, class `budget`; the trust
profile sets the budget as `trust.budget.trials` (see
[the trust contract](trust.md#clause-2-termination)).

The branches are sorted by canon and never deduplicated, since a count
counts duplicates: `nof(1, string, string)` admits no string. The canon
sorts them as it renders them, so a branch that settles after the atom
was made, or a count still waiting on its branches, renders in that
order too. Two equal
`nof` atoms on one value are one check, so `&` stays commutative and
idempotent by canon. Like `must`, `nof` is opaque to emptiness and
subsumption, and a value it refuses is reported as `nof`, class
`conflict`, with the count, the number of branches that admitted it and
each branch's verdict, `untried` for a branch the count stopped
before.

It is how the applicators of JSON Schema cross into aontu: `anyOf` is
`nof(min(1), …)`, `oneOf` is `nof(1, …)` and `not` is `nof(0, …)`, and
the exporter writes those counts back as those keywords, with `allOf`
for a count of every branch.

`nof(n, c₁, …)` counts the branches that admit the datum and judges the count as `n` judges it, a rule of `Judge` in [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean) that reads refusal as the second answer of the one relation, so `nof(0, c)` is the complement of `c`: `judge_nof_zero` in [`spec/Aontu/Trial.lean`](../spec/Aontu/Trial.lean). The eighth generated fragment, [`test/spec/def-trial.tsv`](../test/spec/def-trial.tsv), holds both engines to the trial schemas. A branch, an argument of `when`, and the condition of `contains` and of `filter` read as `nil` where they hold a conflict anywhere: `Decls.tried` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), held to both engines by rows `tl0` on of the same fragment.

### Band B: `when`

`when(c, t, e?)` holds the settled value to the branch its condition
picks: where the trial schema `c` admits the value, `t` must admit it,
and where `c` does not, `e` must. An `e` not written passes, so
`when(c, t)` says nothing about a value `c` refuses. Each argument is
tried as a `nof` branch is, a scalar at the meet and a container at
generation, and `nil` in any position admits nothing: `when(string,
nil)` refuses every string, and `when(nil, t, e)` holds every value to
`e`. A conflict anywhere in an argument makes the whole argument admit
nothing too, so `when({b?: 1 & 2}, {x: 1})` never applies `{x: 1}`.

A condition on a key being present reads as the key held as `any`:
`when({k: any}, {n: any}) & {k: 1}` is refused, since the value holds
`k` and not `n`, and `& {x: 1}` passes, since `{k: any}` does not
admit a value without `k`. Two equal `when` atoms on one value are one
check. Like `must` and `nof`, `when` is opaque to emptiness and
subsumption, and a value it refuses is reported as `when`, class
`conflict`, naming the branch taken.

It is how the conditionals of JSON Schema cross into aontu: `if`, `then` and
`else` are `when(c, t, e)`, `dependentSchemas: {k: S}` is
`when({k: any}, S)` and `dependentRequired: {k: [a, b]}` is
`when({k: any}, {a: any, b: any})`, and the exporter writes each shape
back.

`when(c, t, e)` holds the datum to the branch its condition picks, an `else` not written reading as `any`: `judge_when_iff` and `when_nil_refuses` in [`spec/Aontu/Trial.lean`](../spec/Aontu/Trial.lean).

An argument that holds a call still waiting for an operand, `integer + 1`, makes `must`, `nof` or `when` wait with it. The atom neither admits nor refuses, so `nof(0, integer + 1) & 5` stays incomplete, where a branch that refused `5` would admit it, and `--partial` lets it pass. The count of `nof` holds it the same way. A call in a spread's template inside the argument holds nothing, and an argument that doesn't stand admits nothing, as before. The definition reads such an atom as the term that waits, `Val.waiting` and `waitOr` in [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean), where `Val.stalls` finds the call, and rows `wt0` on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines to it. `contains`, `rest` and `len` over such a call wait the same way in both engines, as do a starred branch, `nof(0, *(integer + 1))`, and a spread's template written as the call, `{&: integer + 1}`: ruling 91, #977. The definition reads them so too, by `waitOr`, with `Val.stalls` reading through a preference, and rows `wx0` on hold the definition and both engines to it.

### Band B: `contains`

`contains(c, n?)` counts the members of a list or map that the trial
schema `c` admits, and requires the count to be one `n` admits: an
integer or a count constraint, as `len` takes, and at least one where
`n` is not written. Each member is tried alone, as a `nof` branch is,
so `contains({k: number}) & [{k: 1}, {j: 2}]` counts one member. A
scalar has no members and is refused.

It folds late with `len` and `unique`. An exceeded upper bound refuses
as soon as the members have settled, `contains(number, max(1)) & [1,
2]`, and a lower bound is decided at generation, when no member can
still arrive. A refusal is reported as `constraint`, as a sizing atom's
is. Two equal `contains` atoms on one value are one check, and the canon
leaves out a count of at least one. Like the other Band B atoms, it is
opaque to emptiness and subsumption.

It is how `contains`, `minContains` and `maxContains` cross into aontu,
on the list the array branch imports as, and the exporter writes the
count back as those keywords. `uniqueItems` is `unique()`, which
compares members as aontu values: read through `vet --exact-numbers`,
`1.0` in the data is `1`, so a list of both is refused as JSON Schema
refuses it.

`contains(c, n)` counts the members `c` admits and judges the count as `n` judges it: `judge_contains_empty` and `contains_refuses_scalar` in [`spec/Aontu/Trial.lean`](../spec/Aontu/Trial.lean). Where the meet reads a container's members, a count above `n`'s upper end is a conflict there (`Val.refusesAtMeet`), as `contains(number, max(1)) & [1, 2]` is.

### Band B: `rest`

`rest(t, ...c?)` holds each member of a list or map that no applying
cover evaluates to the trial schema `t`, and `nil` admits none, so
`rest(nil)` is a container with no member. A cover is a record of trial
schemas, each one written or left out and no key besides: `if` over
the whole value, `keys` over a member's key and `members` over the
member. A cover applies where its `if` admits the value, or always
where it has none, and evaluates each member its `keys` or its
`members` admits, so this is refused at `k`, a member no cover
evaluates:

```aontu
a: rest(nil, { keys:"x" }, { if:k:1 keys:"y" })
a: { x:1 k:1 y:2 }
```

A list member's key is its index as a string, so `rest(nil, {keys: "0"
| "1"}) & [1, 2, 3]` is refused at its third member. Each trial is
tried as a `nof` branch is, at the atom's path, so `key()` in a cover
reads the key of the value `rest` holds. The check runs at generation,
when no member can still arrive: an optional member never written, or
a hidden one, is not checked, and a scalar has no members.

Covers are sorted by canon and written once, and a cover whose trial
conflicts on its own carries `nil` there, so one whose `if` conflicts
never applies. Two `rest` atoms on one value both hold. Like the other
Band B atoms, `rest` is opaque to emptiness and subsumption, and a
value it refuses is reported as `rest`, class `conflict`, naming the
first member no cover evaluates and `t` refuses.

It is how `unevaluatedProperties` and `unevaluatedItems` cross into
aontu where a branch decides what is evaluated: the importer gives each
`anyOf` or `oneOf` branch, `then`, `else` and `dependentSchemas` member
a cover under its condition, and where no cover depends on the value
writes the keyword as the guarded spread `additionalProperties` would
be. The exporter writes `rest` back as an `allOf` member whose own
keywords evaluate what its covers do.

`rest(t, c₁, …)` holds each member no cover evaluates to `t`: `rest_admits_scalar` and `rest_nil_closes` in [`spec/Aontu/Trial.lean`](../spec/Aontu/Trial.lean).

### Errors

A constraint violation is an ordinary two-site nil in the existing
message family (`Cannot unify value: 99999 with value: max(65535)`),
with machine-readable `details`: the failing atom, the normalised
admissible interval/sets, and any `must` message. Codes ride the
[error-code registry](../test/spec/errcodes.tsv); rendering into
reports belongs to [`aontu vet`](reference-api.md#aontu-vet).

### Named constraint aliases

The algebra has no `int8`, `uint16` or `port` keyword, and does not
need one. A constraint is an ordinary value, so a name for one is an
ordinary field, and a `type()`-marked block gives you a library of
them that unifies like everything else and emits nothing.

This section names constraints by their **path** (`$.type.port`). For
the name-only spelling, `%port`, see [Aliases `%`](#aliases-); the two
are the same idea reached two ways, and a `%` alias may hold a
constraint just as a `type()` field can:

```aontu
type: type({})

type: {
  uint8: integer & min(0) & max(255)
  int8: integer & min(-128) & max(127)
  port: integer & min(1) & max(65535)
}

listen: $.type.port
listen: 8080
```

```json
{ "listen": 8080 }
```

Three properties make this work, and all three are rules stated
elsewhere in this document rather than anything special to constraints:

- **The block is schema, so it does not generate.** `type()` marks its
  value as metadata, and a map field whose value is type-marked is
  omitted from the enclosing map ([Marks](#marks-type-and-hide)). The
  aliases are present for unification and absent from output.
- **A reference copies with the marks cleared.** `$.type.port` lands on
  a type-marked value and yields an unmarked one, so `listen` emits
  normally.
- **The alias is a constraint, not a value**, so it meets the concrete
  value at the referring field exactly as if it had been written there.

The key name is not reserved: `type` above is a field called `type`
that happens to be `type()`-marked. `defs`, `schema` or anything else
reads the same to the engine.

An out-of-range value is refused at the field that holds it. Write
this as `uint8.aontu`:

<!-- test: scenario alias-range -->
<!-- test: file uint8.aontu -->
```aontu
type: type({})
type: uint8: integer & min(0) & max(255)
a: $.type.uint8
a: 300
```

<!-- test: run -->
```sh
$ aontu uint8.aontu
[aontu/constraint]: Cannot unify values at path $.a
...
$ echo $?
1
```

`300` does not satisfy `max(255)`.

**Name the kind as well as the bounds.** `min(0) & max(255)` alone is a
bound on *numbers*, so `1.5` satisfies it; a sized integer is
`integer & min(0) & max(255)`. This is the one mistake the idiom
invites, and the reason the aliases above all lead with `integer`:

```aontu
loose: type({})
loose: byteish: min(0) & max(255)
a: $.loose.byteish
a: 1.5
```

```json
{ "a": 1.5 }
```

Because an alias is a value, the aliases compose: one can be
written in terms of another, and a reference to an alias may be met
with further constraints at the point of use.

```aontu
type: type({})
type: { n:integer & min(0) u8:$.type.n & max(255) }

small: $.type.u8 & max(15)
small: 12
```

```json
{ "small": 12 }
```

`u8` is written in terms of `n`, and `small` narrows `u8` again where
it is used. Nothing here is special to constraints: it is the meet,
applied to values that happen to be constraints.

A value that violates the composition is refused against the whole
residual, not against whichever atom noticed first:

```
Cannot unify value: 20 with value: integer&min(0)&max(15)
```

`max(255)` is absent because `max(15)` subsumes it, and `integer` and
`min(0)` are present because `20` still has to satisfy them. That
normalised form is what `vet --format json` reports as `expected`, and
what the value's [canon](#canonical-form) states.
