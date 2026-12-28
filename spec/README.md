# The specification of aontu

A formal statement, in Lean 4, of what an aontu document means: which
data it admits, what it generates, when it is an error, and what `vet`
and `subsume` may answer about it. It is written to be read, as the
standards for ECMAScript, HTML and CSS are.

It is not an implementation, or part of one. Each rule says what holds
and never how to find it out, so nothing here runs on a document. The
implementations are [`ts/`](../ts/) and [`go/`](../go/).

The [language reference](../docs/reference-language.md) states the same
rules in prose, with examples. The specification is normative wherever it
has a rule ([ADR-101](../ADR.md)), and the reference speaks where it has
none.

## How to read a rule

A rule reads from its premises, before each arrow, to its conclusion,
after the last one. This is the rule for `&`, from
[`Conjunction.lean`](Aontu/Conjunction.lean):

```lean
/-- `a & b` is `a` and `b` at one place, unless it holds a bare `open()` beside a `close`. -/
| meet {E f r g a b ws} : ¬ (Val.meet a b).SealClash →
    S (.alts E [.term f r g a, .term f r g b] ws) →
    ConjunctionRule M S (.alts E [.term f r g (.meet a b)] ws)
```

Where the two terms standing together at a place `E` read as the
alternatives `ws`, the one term `a & b` standing there reads as `ws` too.
The names in braces stand for anything. `f`, `r` and `g` are what a term
takes from where it is written: its file, the place that file landed, and
what `_` stands for there.

These words recur, and [`Judgement.lean`](Aontu/Judgement.lean) defines
them:

- A *place* is a position in the document, known by the keys that lead to
  it. Every term that reaches a place, by whatever way, stands there.
- An *alternative* is one way the choices among the terms at a place can
  go. It is a list of *parts* that all hold, with the defaults and marks
  taken on the way.
- A *claim* is one statement about the terms at a place: `alts` says which
  alternatives they read as, `judges` that they admit a datum or refuse
  it, and `gives` what they come to in the output.
- `M`, a `Setting`, is what everything is read against: the document, the
  data beside it if there is any, and what its links and moves send. `S`
  stands for the claims already known.

Each chapter gives rules for claims, and [`Meaning.lean`](Aontu/Meaning.lean)
joins them into one judgement, `Means`: a claim holds where the rules
derive it, and only there. A term that has to be read before it can be, as
`a: $.a` has, gets no reading, which is how a cycle is an error. A claim
that a place refuses a datum has rules of its own, so a call that waits for
data is undecided rather than false.

Read `Judgement.lean` first, and then any chapter with it open beside you.
Each module opens with the sections of the reference it covers and a few
examples traced through its rules.

## The modules

In reading order, as [`Aontu.lean`](Aontu.lean) lists them:

| Module | What it states |
|---|---|
| [`Data`](Aontu/Data.lean) | numbers and their four leaves, scalar-type names, addresses, and the data |
| [`Host`](Aontu/Host.lean) | the names of the functions, and what is cited from other standards |
| [`Syntax`](Aontu/Syntax.lean) | terms, files and documents, argument counts, and what reading a text settles |
| [`Atom`](Aontu/Atom.lean) | the constraints on one datum, and what each holds of |
| [`Answer`](Aontu/Answer.lean) | what the functions on values answer |
| [`Judgement`](Aontu/Judgement.lean) | places, alternatives and claims |
| [`Conjunction`](Aontu/Conjunction.lean) | `&` and `\|`, and what a place admits |
| [`Container`](Aontu/Container.lean) | maps, lists, optional keys and spreads |
| [`Call`](Aontu/Call.lean) | how a call comes by the values of its arguments |
| [`Preference`](Aontu/Preference.lean) | defaults, parent types, and what a place settles on |
| [`Reference`](Aontu/Reference.lean) | names, paths, variables, loads, and the calls that read a place |
| [`Seal`](Aontu/Seal.lean) | `close` and `open` |
| [`Mark`](Aontu/Mark.lean) | `type`, `hide`, `copy`, `move` and the annotations |
| [`Trial`](Aontu/Trial.lean) | `len`, `must`, `nof`, `when`, `contains` and `rest` |
| [`Generator`](Aontu/Generator.lean) | `match`, `filter`, `each`, `pack`, `apply`, `emit`, `at` and `maybe` |
| [`Generation`](Aontu/Generation.lean) | what a place comes to: a value, nothing, or no member |
| [`Meaning`](Aontu/Meaning.lean) | the one judgement, and a table of what each form can read as |
| [`Document`](Aontu/Document.lean) | when a document can be used, its links and declared relations, and its output |
| [`Order`](Aontu/Order.lean) | when one document is an instance of another, and what `subsume` may answer |
| [`Vet`](Aontu/Vet.lean) | the verdict on data, and what an implementation may answer |
| [`Examples`](Aontu/Examples.lean) | eight documents, each with a proof of what the rules derive |

## What it cites

[`Host.lean`](Aontu/Host.lean) names what the language takes from
elsewhere and the text that fixes it: regular expressions, formats and
grammars, letter case, the text of a number, the texts and orders of the
scalar types, and the file a load names. The rules take these as given.

Two groups of functions are cited to the reference rather than stated:

- The functions that rewrite text: [`esc`, `usc`, `rep` and
  `split`](../docs/reference-language.md#text-esc-usc-rep-split),
  [`encode` and `decode`](../docs/reference-language.md#encodings-encode-and-decode),
  `nom`, `translate` and `abnf`.
- [The components](../docs/reference-generation.md#the-components), from
  `project` to `listitems`.

## What it does not cover

These belong to the pages named, and no rule here speaks of them:

| Subject | Where it is stated |
|---|---|
| How a text is read as terms: spelling, precedence, layout | [Lexical structure](../docs/reference-language.md#lexical-structure), [Operator precedence](../docs/reference-language.md#operator-precedence), [Grammar reference](../docs/reference-grammar.md) |
| Canonical and formatted text | [Canonical form](../docs/reference-language.md#canonical-form), [The formatted form](../docs/reference-language.md#the-formatted-form) |
| How a value is written out, with the options of `gen` | [Output options](../docs/reference-language.md#output-options-gen) |
| Error codes and messages: a document is an error here, or it is not | [Errors reference](../docs/reference-errors.md) |
| Budgets, and what an evaluation costs | [Trust](../docs/trust.md) |
| Where a load looks for its file, and packages | [Source loading](../docs/reference-language.md#source-loading-), [Packages reference](../docs/reference-packages.md) |
| The language version, and how an older file is translated | [The language version](../docs/reference-language.md#the-language-version-aontu) |
| The commands, except the verdicts of `vet` (with `--partial`, `--no-fill` and `--exact-numbers`) and of `subsume` | [API reference](../docs/reference-api.md) |

Some corner cases of what it does cover have no rule either. The openings
of `Reference`, `Mark`, `Trial`, `Generator` and `Document` name many of
them, and those of `Reference`, `Generator` and `Document` name documents
that the rules answer otherwise than the reference does. Those are gaps in
the specification, and there the reference holds.

These are intended and not proved: that a claim has one answer, and that
`a & b` is the greatest term below both of its sides
([`Order.lean`](Aontu/Order.lean) says where it is not). The examples
prove no `Output` and no `Vet`.

## What holds it to the engines

Nothing mechanical does. No test reads the specification, no shared row is
written from it, and an engine that answers otherwise fails no build. The
two engines are held to each other by the rows in
[`test/spec/`](../test/spec/), whose answers come from running both, and a
reviewer holds a row to the specification by reading. Where both engines
and a rule disagree, a person has to say which has the defect.

There are disagreements already. One is
`x: each({web: {p: *80 | integer}}, _ & {p: 1})`, where both engines give
`{"x": [{"p": 1}]}` and the rules hand the template a `p` that is fixed at
`80`, and refuse it.

## Build and run

`make spec`, or `cd spec && lake build --wfail`, checks that every
statement is well formed and every proof is complete, with the Lean
release that [`lean-toolchain`](lean-toolchain) names. Nothing runs.
