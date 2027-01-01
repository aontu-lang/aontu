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
none. A principle of design that several rules follow is recorded in
[`LDR.md`](../LDR.md), which states no rule itself.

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
prove no `Output` and no `Vet`, and the rows below do.

## How the engines are held to it

Both engines have to pass every row of [`test/spec/`](../test/spec/), about
73,000 of them. Two things link those rows to the specification. Neither
runs it.

### What a checked row proves

A *checked row* is also a theorem of the conformance library,
[`Conformance/`](Conformance/), which says of the specification what the row
says of an engine:

```lean
theorem «pref.tsv:default-str» :
    Outputs H (doc [] (.map [("a", false, .or [(1, .lit (.str "green")), (0, .kind .string)])] none))
      (.map [("a", .str "green")]) := by ...
```

Lean's kernel checks its proof, so the rules give this document the answer
that both engines give it, whatever host `H` is. The proof is found by a
search that reads the rules backwards, or is written by hand. The search
computes no answer: one it cannot find leaves the row unchecked. The
specification does not import the library.

281 rows are checked, from 53 files:

| Statement | Rows | What it says |
|---|---|---|
| `Outputs` | 143 | the document outputs this value |
| `Fails` | 71 | it outputs nothing |
| `Vet` | 55 | `vet` gives this verdict on the data |
| `Rejects` | 12 | `vet` doesn't answer `valid` |

[`conformance.cjs`](../ts/scripts/conformance.cjs) writes the statement
from the row, and `ts/test/conformance.test.ts` refuses a theorem that no
longer says what its row does. That script and the parser it calls are
trusted: if one of them misreads a row, the theorem is of another document.
[`Claim.lean`](Conformance/Claim.lean) defines the statements.

### What a tag asserts

A tag names the rules that a row, or a block of rows, exercises
([rule tags](../docs/shared-spec.md#rule-tags)). [`rules.tsv`](rules.tsv)
lists the 506 rules, 451 of them tagged, and [`untagged.tsv`](untagged.tsv)
lists the other 55. That list may only shrink. Both suites refuse a tag that
names no rule, and an untagged rule that is not listed.

A checked row is tagged with the rules its proof uses, where the proof
tells which those are. Every other tag is a person's reading of the rows,
and proves nothing. Proofs give the tags of 66 rules, and only a reading
backs those of the other 385. No test stops an edit that takes out a
tag given by reading, or a theorem with its tags, and lists the rules as
untagged: review has to.

### What neither shows

- **That the rules give no second answer.** An `Outputs` or `Vet` theorem
  proves that the row's answer is one the rules give. That it is the only
  one is not proved. `Fails` and `Rejects` do rule the other answers out.
- **That an engine conforms.** An engine is held to the rows it runs, and
  the rows that are not checked bind the engines alone.
- **That every premise of a rule is tried.** A tagged rule has a row about
  it, and may still be wrong in a case no row has.
- **Which error a document is.** A checked `err` row says that nothing is
  output, and an engine's code and message are outside the specification.

### Where they disagree

Where both engines and a rule disagree, a person has to say which has the
defect. The row stays unchecked until then. These are known:

| Document | Both engines | The specification |
|---|---|---|
| `x: each({web: {p: *80 \| integer}}, _ & {p: 1})` | `{"x": [{"p": 1}]}` | an error: the template gets a `p` fixed at `80` |
| `a?: {x: 1, y: any}` | `{"a": {"x": 1}}` | `{}`: an optional map with a member that has no value is left out whole |
| `type(1) & number`, and six like it, as a whole document | `null` | `1`, as the language reference says |
| `dep: relate() & path(..a)` | an error, as the language reference says | `{"dep": "..a"}` |
| `x: maybe(1 + $.zz)` | `{}` | an error: `maybe` forgives no `+` |
| `y: $.x.a` beside `x: $.k + 1` and `k: integer`, under `vet` | an error, as the language reference says | incomplete: `y` waits with `x` |
| `x: match(3, len(-1), 1, 2)`, and likewise any pattern that is a check whose argument does not fit its slot, as `min(true)` | an error: the check is refused, and the `match` with it | `{"x": 2}`: a pattern that nothing satisfies is not met |
| `x?: must(min(1), 5)`, and likewise `x?: rest(integer, 5)` | an error: the message is no text, and the cover is no map | `{}`: the message decides nothing and a cover that declares nothing is not read, so the key is left out |
| `%T = index(0)` beside `x: ["a", %T]` | `{"x": ["a", 1]}`, as the language reference says | an error: the body is also read at the name's own place, which is no position |
| `%T = outer(0)` beside `x: 1` | an error, though `%T = _` stands | `{"x": 1}` |
| `x: $.xs.$n` beside `xs: [10, 20]`, with `$n` bound to `1` | `x` is `20`, as the language reference says | an error: only a text spells a step |
| `x: $.xs.1` beside `xs: [1, maybe($.zz), 3]` | `x` is left out: an absent element keeps its position, as the rows of `ref.tsv` say | `x` is `3`: an absent element holds no position, as the language reference says |
| `x: pick([[9, 8]], "01")` | `{"x": [8]}` | an error: a list's keys are its positions in plain decimal |
| `y: pick([[1, 2]], $.i)` beside `i: integer`, under `vet` | an error, whatever the data | the call waits for `i`, so `{"i": 1}` is `valid` |

No proof backs the `maybe` row, the `y: $.x.a` row, the `match` row or the
`must` row yet: they come from reading the rules. In the last four rows a proof covers the step that
decides the answer, and the document's answer is read from there: the path
reads as nothing, the path reads as `3`, no list has a member at `"01"`, and
a like call, `pick([2, 1], $.i)`, waits.

## Build and run

`make spec`, or `cd spec && lake build --wfail`, checks that every
statement is well formed and every proof is complete, with the Lean
release that [`lean-toolchain`](lean-toolchain) names. `make spec` then
writes the list of the rules and the lists of checked rows from what Lean
has read, and fails where one that is committed was out of date.
