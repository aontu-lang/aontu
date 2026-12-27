# Tutorial: read the formal definition

The [language reference](reference-language.md) describes aontu in
prose. Part of the language is also defined in
[Lean 4](https://lean-lang.org/), in the repository's
[`spec/`](../spec/) directory, as statements a proof checker verifies,
and the test suites hold both engines to that definition.

The definition says what aontu values mean: which data each one admits.
It says nothing about text: how to parse an aontu file is the grammar's
business, and how to read a JSON file is each engine's. This page reads
the definition one part at a time, starting from the scalars. Each rule
comes with Lean examples of values it admits and refuses, which the
definition's build proves, and with a transcript of the engine giving
the admitted values back. You need no Lean beforehand, because each
step says what its notation means where it first appears. The page
assumes the [first tutorial](tutorial-config.md).

## 1. Set up

The definition is the Lean modules of [`spec/Aontu`](../spec/Aontu),
which make one definition: every module reads the same data, the same
terms, and the same rule for what a term admits, and none declares its
own.

| File | Holds |
|---|---|
| [`spec/Aontu/Data.lean`](../spec/Aontu/Data.lean) | the data, scalars first: numbers in the four leaves, integers, floats, big integers, and big decimals, then strings, then maps and lists, and paths into a value |
| [`spec/Aontu/Arith.lean`](../spec/Aontu/Arith.lean) | the functions a call names, and the arithmetic of the four leaves |
| [`spec/Aontu/Text.lean`](../spec/Aontu/Text.lean) | the functions on text: escaping, the spellings of a name, and what a pattern's matches make |
| [`spec/Aontu/Syntax.lean`](../spec/Aontu/Syntax.lean) | the terms of the language, one constructor for each construct, and `super`, the parent type of a term |
| [`spec/Aontu/Admits.lean`](../spec/Aontu/Admits.lean) | what each term admits, one rule for each form |
| [`spec/Aontu/Names.lean`](../spec/Aontu/Names.lean) | a document's alias declarations, the environment they make, and the alias-cycle rule |
| [`spec/Aontu/Alias.lean`](../spec/Aontu/Alias.lean) | how a document reads under its declarations, a recursive name left to unfold against the data, and a checker that reads the names |
| [`spec/Aontu/Paths.lean`](../spec/Aontu/Paths.lean) | how a path reads: the term at a position, each path a document writes read as a name |
| [`spec/Aontu/Graph.lean`](../spec/Aontu/Graph.lean) | what the graph atoms ask of the edges a document writes, and the verdict that judges them |
| [`spec/Aontu/Order.lean`](../spec/Aontu/Order.lean) | the order between terms, the meet, the strict bounds under their closed ones, two declarations of one key, and the contract any `subsume` must meet |
| [`spec/Aontu/Reorder.lean`](../spec/Aontu/Reorder.lean) | order independence: one value written in two orders admits the same data |
| [`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean) | the reference's table of subsumption rules as theorems, and the procedure that decides the order |
| [`spec/Aontu/Profiles.lean`](../spec/Aontu/Profiles.lean) | the profiles of `subsume`, one contract each, and the order on documents, two recursions among them |
| [`spec/Aontu/Meet.lean`](../spec/Aontu/Meet.lean) | the meet computed as the engines compute it, and the theorem that it admits what both sides admit |
| [`spec/Aontu/Output.lean`](../spec/Aontu/Output.lean) | what a term generates, which is what evaluation outputs |
| [`spec/Aontu/Read.lean`](../spec/Aontu/Read.lean) | how `vet` reads a number the data writes, in each read mode |
| [`spec/Aontu/Written.lean`](../spec/Aontu/Written.lean) | how an output option writes a generated number |
| [`spec/Aontu/Annotation.lean`](../spec/Aontu/Annotation.lean) | the output annotation: each type's options, and how two records unify |
| [`spec/Aontu/Writing.lean`](../spec/Aontu/Writing.lean) | what a document writes, each value by the record it carries |
| [`spec/Aontu/Verdict.lean`](../spec/Aontu/Verdict.lean) | the verdicts of `vet`, and how the calls, the generators and the component tree read |
| [`spec/Aontu/Trial.lean`](../spec/Aontu/Trial.lean) | the trial schemas `nof` and `when` |
| [`spec/Aontu/Check.lean`](../spec/Aontu/Check.lean) | a checker, and the theorem that makes its answers the definition's |
| [`spec/Aontu/Tour.lean`](../spec/Aontu/Tour.lean) | the examples this page walks through |
| [`spec/Aontu/Axioms.lean`](../spec/Aontu/Axioms.lean) | the gate on what the proofs rest on |

Two more files test the engines against the definition and are no part
of it: [`spec/Oracle.lean`](../spec/Oracle.lean), the program that
writes the engines' test rows, and
[`spec/Oracle/Print.lean`](../spec/Oracle/Print.lean), which writes the
values of each row as text.

You can follow the page without installing Lean. Every Lean fence on it
quotes one of these files, and the documentation test checks that each
quote is still that file's text. To check the proofs as well,
install the Lean release that
[`spec/lean-toolchain`](../spec/lean-toolchain) names, and from the
repository root run:

<!-- test: skip needs the Lean toolchain, which no transcript runs -->
```sh
make spec
```

That builds every module, which checks every proof, then regenerates
the test rows and fails if they differ from the committed copy.

The build also checks what each proof rests on. Lean lets a proof take
a case by excluded middle, which rests on the axiom `Classical.choice`,
and such a proof says a thing holds without building it.
[`spec/Aontu/Axioms.lean`](../spec/Aontu/Axioms.lean) judges every
theorem of the definition and stops the build at one that rests on more
than `propext` and `Quot.sound`, the two axioms that only say when two
things are equal:

<!-- test: quote spec/Aontu/Axioms.lean -->
```lean
  unless more.isEmpty do
    throwError "theorems that rest on an axiom beyond propext and Quot.sound: {more}"
```

So no proof behind this page takes a case it can't compute.

The transcripts run `aontu` on a small aontu file. aontu evaluates a
document by unifying it and prints the result, and `-c` prints it in
aontu's own form, which keeps each number's leaf, `0d1.5` apart from
`1.5`, and shows what's still open. Without `-c` the output is JSON. A
term admits a value exactly when the term met with the value gives the
value back, so each step meets its terms with values they admit, and
the output shows the values. Where a refusal is the point of a step,
the step runs [`aontu vet`](reference-api.md#aontu-vet), which checks
data against a schema and names each key it refuses, why, and where.
Its exit code says which kind of refusal it was: `1` for `invalid`, `3`
for `incomplete`, `4` for `error`.

## 2. Scalars

The data an aontu value admits is a scalar, a map, or a list, and the
scalars come first, here as in the definition. `spec/Aontu/Data.lean`
lists them first among the ways to build the data:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
inductive Data where
  | num (x : Number)
  | str (s : String)
  | bool (b : Bool)
  | null
```

`inductive` lists every way to build a value of a new type, one
constructor per line. A number holds a `Number`, a string a `String`,
and a boolean a `Bool`, and `null` holds nothing. The same type goes
on to maps and lists, which step 6 takes up.

The terms that admit the scalars come first in
`spec/Aontu/Syntax.lean` too, one constructor for each construct,
beside the name the reference gives it:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
inductive Val where
  | integer                                 -- `integer`
  | float                                   -- `float`
  | biginteger                              -- `biginteger`
  | bigdecimal                              -- `bigdecimal`
  | number                                  -- `number`, every number of the four leaves
  | string                                  -- `string`, every string but `""`
  | anyString                               -- `string & empty()`, every string
  | boolean                                 -- `boolean`
```

These eight are the kinds of the scalars. Literals, bounds, and the
rest of the terms come with their rules in later steps.

What a term admits, and what it refuses, is one relation, in
`spec/Aontu/Admits.lean`, with one rule for each form and each answer.
Its first line:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
inductive Judge (env : Env) (root : Data) : Bool → Val → Data → Prop
```

`Judge env root b v j` says the trial of the term `v` on the data `j`
comes out `b`, with the aliases `env` declares: `true` where `j` is an
instance of `v`, `false` where `v` rules it out. `root` is the whole
value `j` is found inside, which no rule reads, since a path reads by
declaration, as step 9 shows. The result type `Prop` is a statement,
true or false, that Lean establishes by proof and never by running
anything. Each constructor is a rule of inference: when its premises
hold, its conclusion, after the last `→`, holds. A term admits a value
when a finite tree of these rules proves the trial comes out `true`,
and refuses it when one proves it comes out `false`. The two answers
have their own names:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
/-- `j` is an instance of `v`: the trial comes out `true`. -/
abbrev Admits (env : Env) (root : Data) : Val → Data → Prop := Judge env root true

/-- `v` rules `j` out: the trial comes out `false`. -/
abbrev Refuses (env : Env) (root : Data) : Val → Data → Prop := Judge env root false
```

The two answers are one relation so that a rule can read a refusal
where it needs one: a trial schema, in step 16, counts the branches
that refuse a value as well as those that admit it, which a rule of
admission alone could not say, since Lean refuses a rule that mentions
its own negation. Refusal is the complement of admission, rule for
rule, and one theorem says a term never gives both answers to one
value:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
/-- A value judges a datum one way at most: no value both admits and
refuses it. A judgement that holds is therefore the judgement. -/
theorem judge_unique {env : Env} {root : Data} {b : Bool} {v : Val} {j : Data}
    (h : Judge env root b v j) : ∀ {b' : Bool}, Judge env root b' v j → b = b' := by
```

The examples ask about a whole value, which is its own root:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
/-- `j` is an instance of `v` under the declarations `env`: `j` is a
value, taken whole, so that it is its own root. This is the question
`aontu vet` answers. A Lean `Data` that is no value, a map that gives
one key twice, is no instance of anything, so it is never a witness. -/
abbrev Instance (env : Env) (v : Val) (j : Data) : Prop := j.WellFormed ∧ Admits env j v j
```

Read `∧` as "and": an instance is a pair, `j` being a value and `v`
admitting it. A Lean `Data` that gives one map key twice is no value,
which step 6 covers.

### Numbers, in four leaves

A number is in one of the four leaves the language has, and each leaf
holds a number as the language has it:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- A number, in one of the language's four leaves. The leaves are
disjoint: two numbers of two leaves are two values, however equal they
look, so `1`, `1.0`, `0d1`, and `0d1.0` are four. -/
inductive Number where
  | integer (x : Integer)
  | float (x : Float)
  | biginteger (x : BigInteger)
  | bigdecimal (x : BigDecimal)
```

Each leaf has its own type, named as aontu names it, and each type
holds exactly the numbers of its leaf: an `Integer` is a whole number
of one range, a `Float` a double, a `BigInteger` any whole number, and
a `BigDecimal` an exact decimal. Under them, `ℤ` is the integers of
mathematics and `ℕ` the natural numbers, Lean's `Int` and `Nat` under
the names mathematics gives them. The leaves are disjoint, so the
integer `1` and the big integer `0d1` are two values, which no rule
makes one: each kind admits its own leaf, and each literal its own
number.

### Integers

The `integer` leaf holds the integers of one range:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The whole numbers the `integer` leaf holds: the values a double holds
exactly, `m · 2 ^ e` with `m < 2 ^ 53`, whose magnitude is below
`2 ^ 63`. So `2 ^ 53 + 2` and `10 ^ 18` are in it, and `2 ^ 53 + 1`
(no double), `2 ^ 63` and `-2 ^ 63` (outside the window) are not. -/
def IntegerLeaf (n : ℤ) : Prop :=
  (∃ m e : ℕ, n.natAbs = m * 2 ^ e ∧ m < 2 ^ 53) ∧ n.natAbs < 2 ^ 63
```

`∃ m e : ℕ` reads "there are natural numbers `m` and `e` such that",
and `n.natAbs` is the size of `n`, its sign dropped. A double holds an
integer exactly when the integer is a 53-bit integer times a power of
two, and the window keeps every one of them below `2^63` in size:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- A double holds `2 ^ 53 + 2`, inside the window. -/
example : IntegerLeaf 9007199254740994 := by decide

/-- No double holds `2 ^ 53 + 1`. -/
example : ¬ IntegerLeaf 9007199254740993 := by decide

/-- A double holds `2 ^ 63`, outside the window. -/
example : ¬ IntegerLeaf 9223372036854775808 := by decide
```

`example` states a claim, and what follows `:=` is its proof, which the
build checks. `by decide` proves a statement by computing its yes or no
answer, and `¬` reads *not*. The rules for `integer` admit every number
of the leaf, and refuse every other value:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | integer {x : Integer} : Judge env root true .integer (.num (.integer x))
  | integerNot {j : Data} : (∀ x : Integer, j ≠ .num (.integer x)) → Judge env root false .integer j
```

An argument in braces, such as `{x : Integer}`, is one Lean works out
for itself. The range is the type's to keep: an `Integer` is a whole
number with the proof that the leaf holds it, so no `Integer` lies
outside the leaf. `Integer.of n` builds one, and `decide` finds the
proof:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- An `integer`: a whole number the `integer` leaf holds, which a
double holds exactly and whose magnitude is below `2 ^ 63`. -/
structure Integer where
  value : ℤ
  leaf : IntegerLeaf value
  deriving DecidableEq

/-- The integer `n`, for an `n` the leaf holds: `Integer.of 3` is three. -/
def Integer.of (n : ℤ) (h : IntegerLeaf n := by decide) : Integer := ⟨n, h⟩
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `integer` admits `3`. -/
example : Instance .empty .integer (.integer 3) := ⟨by decide, .integer⟩

/-- `integer` admits `9007199254740994`, which a double holds. -/
example : Instance .empty .integer (.integer 9007199254740994) := ⟨by decide, .integer⟩

/-- No `Integer` is `9007199254740993`: the leaf does not hold it, so
the type has no such value. -/
example : ¬ ∃ x : Integer, x.value = 9007199254740993 := fun ⟨⟨_, h⟩, rfl⟩ => absurd h (by decide)

/-- `integer` refuses the string `"3"`. -/
example : ¬ Instance .empty .integer (.str "3") := fun ⟨_, h⟩ => nomatch h
```

`Instance .empty .integer (.integer 3)` claims that `integer` admits
`3` under no alias declaration, where `.integer 3` builds the data
three through `Data.integer`. Its proof is a pair: `by decide` shows
that `3` is a value, and `.integer` names the rule. A refusal takes
the supposed proof apart: `fun ⟨_, h⟩ => nomatch h` finds no rule that
could have given its second half. Taking an `Integer` apart gives its
proof, which is how the third example shows that none is `2 ^ 53 + 1`.

Meet `integer` with two integers of the leaf, and `float` with a whole
number outside it. Write `integers.aontu`:

<!-- test: scenario integers -->
<!-- test: file integers.aontu -->
```aontu
three: integer & 3
double: integer & 9007199254740994
window: float & 9223372036854775808
```

and run it:

<!-- test: run -->
```sh
$ aontu -c integers.aontu
{"double":9007199254740994,"three":3,"window":9223372036854776000.0}
```

Each meet gives its value back. `9223372036854775808` is `2 ^ 63`, just
outside the window, so aontu reads it as a float, which `-c` writes
with a point. A whole number no double holds, such as
`9007199254740993`, is no float either, and aontu won't round it:
written plainly it's refused, and the big integers below write it
exactly.

### Floats

A float is a double, held as the three fields of its binary64 format.
The type is aontu's `Float`, not Lean's own, whose operations no proof
can compute with:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- A float: a binary64 double, held as its three fields: the sign, the
11-bit biased exponent, and the 52 bits of the fraction. The exponent
`2047` would make an infinity or a NaN, and the sign alone a negative
zero, which aontu takes as zero. -/
structure Float where
  neg : Bool
  exp : ℕ
  frac : ℕ
  exp_lt : exp < 2047
  frac_lt : frac < 2 ^ 52
  no_neg_zero : neg = true → exp ≠ 0 ∨ frac ≠ 0
```

`structure` declares a record with named fields. `neg`, `exp`, and
`frac` are the double's sign bit, its 11-bit exponent, and its 52-bit
fraction, and the last three fields are proofs that keep out what
aontu holds no value for. A float's value is a whole number, `man`,
times a power of two, `2 ^ pow`:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The significand: the fraction with its leading one, which a
subnormal, of exponent `0`, lacks. -/
def Float.man (x : Float) : ℕ := if x.exp = 0 then x.frac else 2 ^ 52 + x.frac

/-- The power of two the significand is scaled by: a float is
`± man * 2 ^ pow`. -/
def Float.pow (x : Float) : ℤ := if x.exp = 0 then -1074 else (x.exp : ℤ) - 1075
```

`Float.dyadic m e` builds the double `m * 2 ^ e`:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The float `m * 2 ^ e`, for a positive `m` the double holds exactly:
`Float.dyadic 3 (-1)` is one and a half, the double `1.5`. -/
def Float.dyadic (m : ℕ) (e : ℤ)
    (h₁ : (Float.fieldsOf m e).1 < 2047 := by decide)
    (h₂ : (Float.fieldsOf m e).2 < 2 ^ 52 := by decide) : Float :=
```

`float` admits every float, and refuses the rest:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | float {x : Float} : Judge env root true .float (.num (.float x))
  | floatNot {j : Data} : (∀ x : Float, j ≠ .num (.float x)) → Judge env root false .float j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- The double `1.5` is `3 * 2 ^ -1`: the sign clear, the exponent
`1023`, and the top bit of the fraction set. -/
example : Float.dyadic 3 (-1) = ⟨false, 1023, 2 ^ 51, by decide, by decide, fun h => nomatch h⟩ :=
  rfl

/-- `float` admits the float `1.5`. -/
example : Instance .empty .float (.num (.float (.dyadic 3 (-1)))) := ⟨by decide, .float⟩

/-- `integer` refuses the float `1.0`: the leaves are disjoint. -/
example : ¬ Instance .empty .integer (.num (.float (.dyadic 1 0))) := fun ⟨_, h⟩ => nomatch h

/-- The float `0.1` shows one tenth, its shortest decimal… -/
example : (Number.float (.dyadic 3602879701896397 (-55))).shown = (1, 10) := by decide

/-- …though its exact value is a little above one tenth. -/
example : ¬ (Number.float (.dyadic 3602879701896397 (-55))).le (.bigdecimal (.of 1 1)) := by decide
```

`rfl` proves that a computation gives what it claims, here the three
fields of `1.5`. The last two claims are about the float nearest one
tenth, which shows `0.1` though its exact value is a little more.
What a float shows is its shortest decimal, which step 4 needs:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The decimal a float shows, as `c * 10 ^ k`: the shortest decimal
that rounds to the float, the closest to it of those, and of two that
close the one with the even last digit. It is the text both ports write
for a float, and what `mulof` reads one as. -/
def Float.shortest (x : Float) : ℤ × ℤ :=
```

Write `floats.aontu`:

<!-- test: scenario floats -->
<!-- test: file floats.aontu -->
```aontu
fraction: float & 1.5
point: float & 1.0
```

and run it:

<!-- test: run -->
```sh
$ aontu -c floats.aontu
{"fraction":1.5,"point":1.0}
```

A number written with a point is a float, whole or not, so `float`
admits both, and `-c` keeps the point of `1.0`, which is no integer.

A data file can be JSON too, and JSON has no `0d`: its numbers name no
leaf. Write the same numbers as `floats.json`:

<!-- test: file floats.json -->
```json
{"fraction": 1.5, "point": 1.0}
```

and run it plainly, then with `--exact-numbers`:

<!-- test: run -->
```sh
$ aontu -c floats.json
{"fraction":1.5,"point":1.0}
$ aontu -c --exact-numbers floats.json
{"fraction":0d1.5,"point":1}
```

Plainly, aontu reads a JSON number as it reads the same literal in an
aontu file, so both are floats. `--exact-numbers` reads each number by
its value instead: a whole number the `integer` leaf holds as an
integer, any other whole number as a big integer, and a fraction as a
big decimal, so `1.5` is `0d1.5` and `1.0` the integer `1`. The
definition says what each kind admits, and, for the data `vet` reads,
which leaf each number lands in under either reading:

<!-- test: quote spec/Aontu/Read.lean -->
```lean
/-- A number the data writes, read exactly under `--exact-numbers` and
otherwise through the nearest double; none where the mode reads it as
no number. -/
def NumText.read (exact : Bool) (t : NumText) : Option Number :=
  if exact then t.readExact else t.readDouble
```

Through the nearest double, a whole number written with no point that
no double holds is no number, and `vet` reads data that writes one as
`invalid`, where `--exact-numbers` reads it as a big integer. The exact
reading refuses a number past the exactness budget instead. No other
transcript on this page reads JSON.

### Big integers and big decimals

A big integer is any whole number, and a big decimal an exact decimal:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- A `biginteger`: a whole number, exact and unbounded. -/
structure BigInteger where
  value : ℤ
  deriving DecidableEq

/-! ### Big decimals -/

/-- A `bigdecimal`: the exact value `coef * 10 ^ (-scale)`, the
coefficient with no zero trailing it, within the exactness budget of at
most 4096 coefficient digits and a scale of at most 4096 either way: a
big decimal past it is no value. Scale is presentation,
not identity, so each value has one `BigDecimal`: `0d0.10` and `0d0.1`
are both `⟨1, 1, _, _⟩`. -/
structure BigDecimal where
  coef : ℤ
  scale : ℤ
  canon : coef % 10 ≠ 0 ∨ (coef = 0 ∧ scale = 0)
  budget : ndigits coef.natAbs ≤ 4096 ∧ scale.natAbs ≤ 4096
```

The coefficient carries no trailing zero, so `0d0.10` and `0d0.1` are
one value: scale is presentation, not identity. The budget is part of
the type, so a literal can't be a big decimal past it, and neither can
a computed answer or a number the data writes: `0d1e-4097` is no value,
and both engines refuse it. Each leaf has its kind:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | biginteger {x : BigInteger} : Judge env root true .biginteger (.num (.biginteger x))
  | bigintegerNot {j : Data} :
      (∀ x : BigInteger, j ≠ .num (.biginteger x)) → Judge env root false .biginteger j
  | bigdecimal {x : BigDecimal} : Judge env root true .bigdecimal (.num (.bigdecimal x))
  | bigdecimalNot {j : Data} :
      (∀ x : BigDecimal, j ≠ .num (.bigdecimal x)) → Judge env root false .bigdecimal j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `biginteger` admits `9007199254740993`, exactly. -/
example : Instance .empty .biginteger (.num (.biginteger ⟨9007199254740993⟩)) := ⟨by decide, .biginteger⟩

/-- `bigdecimal` admits one and a half. -/
example : Instance .empty .bigdecimal (.num (.bigdecimal (.of 15 1))) := ⟨by decide, .bigdecimal⟩

/-- `integer` refuses the biginteger `5`, however equal they look. -/
example : ¬ Instance .empty .integer (.num (.biginteger ⟨5⟩)) := fun ⟨_, h⟩ => nomatch h
```

Write `bigs.aontu`:

<!-- test: scenario bigs -->
<!-- test: file bigs.aontu -->
```aontu
big: biginteger & 0d9007199254740993
half: bigdecimal & 0d1.5
whole: bigdecimal & 0d3.0
```

and run it:

<!-- test: run -->
```sh
$ aontu -c bigs.aontu
{"big":0d9007199254740993,"half":0d1.5,"whole":0d3.0}
```

`0d` marks an exact number. `0d9007199254740993` is the big integer no
double holds, kept to its last digit, and `0d3.0` is a big decimal,
though whole, where `0d3` would be a big integer.

### The `number` kind

`number` admits a number of every leaf, and refuses what is no number:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | number {x : Number} : Judge env root true .number (.num x)
  | numberNot {j : Data} : (∀ x : Number, j ≠ .num x) → Judge env root false .number j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `number` admits a number of every leaf. -/
example : Instance .empty .number (.integer 3) ∧
    Instance .empty .number (.num (.float (.dyadic 3 (-1)))) ∧
    Instance .empty .number (.num (.biginteger ⟨9007199254740993⟩)) ∧
    Instance .empty .number (.num (.bigdecimal (.of 15 1))) :=
  ⟨⟨by decide, .number⟩, ⟨by decide, .number⟩, ⟨by decide, .number⟩, ⟨by decide, .number⟩⟩

/-- `number` refuses the string `"1"`. -/
example : ¬ Instance .empty .number (.str "1") := fun ⟨_, h⟩ => nomatch h
```

Write `numbers.aontu`, a number of each leaf:

<!-- test: scenario numbers -->
<!-- test: file numbers.aontu -->
```aontu
integer: number & 3
float: number & 1.5
biginteger: number & 0d9007199254740993
bigdecimal: number & 0d1.5
```

and run it:

<!-- test: run -->
```sh
$ aontu -c numbers.aontu
{"bigdecimal":0d1.5,"biginteger":0d9007199254740993,"float":1.5,"integer":3}
```

`number` admits each, and each keeps its leaf.

The numbers that show a whole number, of every leaf, are
`number & mulof(1)`, and that's a law of the definition, not only an
example. The tour proves it for every value:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `number & mulof(1)` admits the biginteger `9007199254740993`. -/
example : Instance .empty (.meet .number (.mulof (.integer (.of 1)))) (.num (.biginteger ⟨9007199254740993⟩)) :=
  ⟨by decide, .meet .number (.mulof (by decide) (by decide))⟩

/-- `number & mulof(1)` admits exactly the numbers that show a whole
number, of every leaf. -/
example (env : Env) (root j : Data) :
    Admits env root (.meet .number (.mulof (.integer (.of 1)))) j ↔ ∃ x, j = .num x ∧ x.Whole := by
```

The proof reads `mulof(1)` through a fact about the numbers:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The multiples of one are the numbers that show a whole number. -/
theorem Number.multipleOf_one (x : Number) : x.multipleOf (.integer (.of 1)) ↔ x.Whole := by
```

`↔` reads as *exactly when*. Meet `number & mulof(1)` with a whole
number of each leaf. Write `whole.aontu`:

<!-- test: scenario whole -->
<!-- test: file whole.aontu -->
```aontu
integer: number & mulof(1) & 3
float: number & mulof(1) & 1.0
biginteger: number & mulof(1) & 0d9007199254740993
bigdecimal: number & mulof(1) & 0d3.0
```

and run it:

<!-- test: run -->
```sh
$ aontu -c whole.aontu
{"bigdecimal":0d3.0,"biginteger":0d9007199254740993,"float":1.0,"integer":3}
```

`number & mulof(1)` admits all four, the float `1.0` and the big
decimal `0d3.0` among them, which `integer` refuses: the law reads the
value a number shows, not its leaf. Step 4 covers `mulof`.

### Strings

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-! ## Strings

A string is a Lean `String`: its sequence of characters, the Unicode
scalar values. So a string that holds a lone surrogate, as `"\ud800"`
escapes one, is no value here: both engines accept it, and they differ
on what it is (`test/spec/divergent.tsv`). Two strings are ordered as
Lean orders them, character by character by code point, and a string
is below any longer string it begins: `"b" < "ba"`. -/
```

`string` admits every string but the empty one, and `string & empty()`
admits that one too:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | string {s : String} : s ≠ "" → Judge env root true .string (.str s)
  | stringNot {j : Data} : (∀ s, j = .str s → s = "") → Judge env root false .string j
  | anyString {s : String} : Judge env root true .anyString (.str s)
  | anyStringNot {j : Data} : (∀ s, j ≠ .str s) → Judge env root false .anyString j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `string` admits `"a"`. -/
example : Instance .empty .string (.str "a") := ⟨by decide, .string (by decide)⟩

/-- `string` refuses `""`. -/
example : ¬ Instance .empty .string (.str "") := by
  rintro ⟨-, h⟩
  cases h with
  | string h => exact h rfl

/-- `string & empty()` admits `""`. -/
example : Instance .empty .anyString (.str "") := ⟨by decide, .anyString⟩

/-- `string` refuses `3`. -/
example : ¬ Instance .empty .string (.integer 3) := fun ⟨_, h⟩ => nomatch h
```

Write `strings.aontu`:

<!-- test: scenario strings -->
<!-- test: file strings.aontu -->
```aontu
text: string & "a"
empty: string & empty() & ""
```

and run it:

<!-- test: run -->
```sh
$ aontu -c strings.aontu
{"empty":"","text":"a"}
```

`string` alone refuses the empty string, and that refusal is worth
seeing. `aontu vet` checks data against a schema, and names each key it
refuses. Write `nonempty.aontu`, the schema:

<!-- test: file nonempty.aontu -->
```aontu
text: string
```

and `nonempty-data.aontu`:

<!-- test: file nonempty-data.aontu -->
```aontu
text: ""
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet nonempty.aontu nonempty-data.aontu
verdict: invalid

$.text: string_empty [conflict]
  [aontu/string_empty]: Cannot resolve value at path $.text
  data: nonempty-data.aontu:1:7 (string&"")
$ echo $?
1
```

The finding names the key, `$.text`, and the reason, `string_empty`.
Its `data:` line shows the meet that formed, `string&""`, which admits
nothing, and its class, `conflict`, says no more data could change
that.

### Booleans

`boolean` admits both booleans, and nothing else:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | boolean {b : Bool} : Judge env root true .boolean (.bool b)
  | booleanNot {j : Data} : (∀ b, j ≠ .bool b) → Judge env root false .boolean j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `boolean` admits `true`. -/
example : Instance .empty .boolean (.bool true) := ⟨by decide, .boolean⟩

/-- `boolean` refuses `1`. -/
example : ¬ Instance .empty .boolean (.integer 1) := fun ⟨_, h⟩ => nomatch h
```

Write `booleans.aontu`:

<!-- test: scenario booleans -->
<!-- test: file booleans.aontu -->
```aontu
yes: boolean & true
no: boolean & false
```

and run it:

<!-- test: run -->
```sh
$ aontu -c booleans.aontu
{"no":false,"yes":true}
```

## 3. Literals

A literal is one scalar, and admits that scalar alone:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
/-- A scalar literal: one number, of any of the four leaves, or one
string, boolean, or null; or a value of a scalar type, which the call
`semver("1.2.3")` makes and which holds its canonical text. -/
inductive Scalar where
  | num (x : Number)
  | str (s : String)
  | bool (b : Bool)
  | null
  | typed (t : ScalarType) (s : String)
```

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A literal admits its own value alone, of its own leaf, and refuses
  every other. -/
  | num {x : Number} : Judge env root true (.lit (.num x)) (.num x)
  | str {s : String} : Judge env root true (.lit (.str s)) (.str s)
  | bool {b : Bool} : Judge env root true (.lit (.bool b)) (.bool b)
  | null : Judge env root true (.lit .null) .null
  | typed {t : ScalarType} {s : String} : Judge env root true (.lit (.typed t s)) (.typed t s)
  | litNot {s : Scalar} {j : Data} : j ≠ s.data → Judge env root false (.lit s) j
```

A number literal admits its own number in its own leaf: `3` the integer
three, and `0d3` the big integer. `null` has no kind of its own: the
literal `null` admits it.

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `3` admits `3`. -/
example : Instance .empty (.lit (.num (.integer (.of 3)))) (.integer 3) := ⟨by decide, .num⟩

/-- `3` refuses `4`. -/
example : ¬ Instance .empty (.lit (.num (.integer (.of 3)))) (.integer 4) := fun ⟨_, h⟩ => absurd ((check_iff .lit _).mpr h) (by decide)

/-- `3` refuses `0d3`, the biginteger three. -/
example : ¬ Instance .empty (.lit (.num (.integer (.of 3)))) (.num (.biginteger ⟨3⟩)) := fun ⟨_, h⟩ => absurd ((check_iff .lit _).mpr h) (by decide)

/-- `"a"` refuses `"b"`. -/
example : ¬ Instance .empty (.lit (.str "a")) (.str "b") := fun ⟨_, h⟩ => absurd ((check_iff .lit _).mpr h) (by decide)

/-- `true` refuses `false`. -/
example : ¬ Instance .empty (.lit (.bool true)) (.bool false) := fun ⟨_, h⟩ => absurd ((check_iff .lit _).mpr h) (by decide)

/-- `null` admits `null`. -/
example : Instance .empty (.lit .null) .null := ⟨by decide, .null⟩

/-- `null` refuses `false`. -/
example : ¬ Instance .empty (.lit .null) (.bool false) := fun ⟨_, h⟩ => nomatch h
```

The four refusals after the first example borrow the checker of step 17 to compute the answer. Write `literals.aontu`:

<!-- test: scenario literals -->
<!-- test: file literals.aontu -->
```aontu
three: 3 & 3
exact: 0d3 & 0d3
same: "a" & "a"
yes: true & true
nothing: null & null
```

and run it:

<!-- test: run -->
```sh
$ aontu -c literals.aontu
{"exact":0d3,"nothing":null,"same":"a","three":3,"yes":true}
```

A literal meets its own value and gives it back, leaf and all: `0d3`
and `3` look alike, but one is a big integer and the other an integer.
Write `exact.aontu`, the schema:

<!-- test: file exact.aontu -->
```aontu
v: 0d3
```

and `exact-data.aontu`:

<!-- test: file exact-data.aontu -->
```aontu
v: 3
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet exact.aontu exact-data.aontu
verdict: invalid

$.v: scalar_kind [conflict]
  [aontu/scalar_kind]: Cannot unify values at path $.v
  data: exact-data.aontu:1:4 (3)
  schema: exact.aontu:1:4 (0d3)
$ echo $?
1
```

The engine calls a value of another leaf than the literal's a
`scalar_kind` refusal.

## 4. Bounds

A bound holds a value to one side of an end, and the end decides the
domain: a number at the end bounds numbers, and a string bounds
strings, and addresses by their spelling, which step 31 comes to. A
value of a scalar type at the end bounds that type's values in the
type's own order.

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
/-- The end of a bound: a number, which bounds numbers by exact value,
a string, which bounds strings in code-point order, or a value of a
scalar type, which bounds that type's values in its order
(`ScalarType.le`). -/
inductive Bound where
  | num (n : Number)
  | str (s : String)
  | typed (t : ScalarType) (s : String)
```

Each of the four bounds has one rule for a number at its end, one for a
string, one for an address a string end reads by its spelling, one for
a scalar type's value, and one refusal for all four. `min` and `max`
first:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A bound with a number at its end admits a number, by exact value,
  one with a string at its end a string, in code-point order, and an
  address by its spelling, and one with a scalar type's value at its end
  a value of that type the type's order places with the end and inside
  it (`ScalarType.le`, and `ScalarType.lt` for a strict bound); the
  bound's domain is its end's, so `min(0)` admits no string and
  `max("b")` no number or version. It refuses a value of its domain that
  falls outside it, and every value outside its domain. -/
  | min {n x : Number} : n.le x → Judge env root true (.min (.num n)) (.num x)
  | minStr {b s : String} : b ≤ s → Judge env root true (.min (.str b)) (.str s)
  | minAddr {b : String} {a : Addr} : b ≤ a.text → Judge env root true (.min (.str b)) (.addr a)
  | minTyped {t : ScalarType} {b s : String} :
      t.le b s = true → Judge env root true (.min (.typed t b)) (.typed t s)
  | minNot {b : Bound} {j : Data} :
      (∀ n x, b = .num n → j = .num x → ¬ n.le x) → (∀ t s, b = .str t → j = .str s → ¬ t ≤ s) →
      (∀ t a, b = .str t → j = .addr a → ¬ t ≤ a.text) →
      (∀ t c s, b = .typed t c → j = .typed t s → t.le c s = false) →
      Judge env root false (.min b) j
  | max {n x : Number} : x.le n → Judge env root true (.max (.num n)) (.num x)
  | maxStr {b s : String} : s ≤ b → Judge env root true (.max (.str b)) (.str s)
  | maxAddr {b : String} {a : Addr} : a.text ≤ b → Judge env root true (.max (.str b)) (.addr a)
  | maxTyped {t : ScalarType} {b s : String} :
      t.le s b = true → Judge env root true (.max (.typed t b)) (.typed t s)
  | maxNot {b : Bound} {j : Data} :
      (∀ n x, b = .num n → j = .num x → ¬ x.le n) → (∀ t s, b = .str t → j = .str s → ¬ s ≤ t) →
      (∀ t a, b = .str t → j = .addr a → ¬ a.text ≤ t) →
      (∀ t c s, b = .typed t c → j = .typed t s → t.le s c = false) →
      Judge env root false (.max b) j
```

### Numbers

A bound compares numbers of any leaf by their exact values:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- A number's exact value, as an integer over a positive natural. -/
def Number.value : Number → ℤ × ℕ
  | .integer x => (x.value, 1)
  | .float x =>
    let m : ℤ := if x.neg then -(x.man : ℤ) else x.man
    if 0 ≤ x.pow then (m * 2 ^ x.pow.toNat, 1) else (m, 2 ^ (-x.pow).toNat)
  | .biginteger x => (x.value, 1)
  | .bigdecimal x =>
    if 0 ≤ x.scale then (x.coef, 10 ^ x.scale.toNat) else (x.coef * 10 ^ (-x.scale).toNat, 1)
```

and `mulof` reads the value a number shows, which differs from its
exact value only for a float:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The value a number shows: its exact value, but for a float the
decimal it shows, so that `0.3` shows three tenths where its exact
value is a little below. -/
def Number.shown : Number → ℤ × ℕ
  | .float x =>
    let (c, k) := x.shortest
    if 0 ≤ k then (c * 10 ^ k.toNat, 1) else (c, 10 ^ (-k).toNat)
  | x => x.value

/-- `x` is at most `y`, by exact value. -/
def Number.le (x y : Number) : Prop := x.value.1 * y.value.2 ≤ y.value.1 * x.value.2

/-- `x` is below `y`, by exact value. -/
def Number.lt (x y : Number) : Prop := x.value.1 * y.value.2 < y.value.1 * x.value.2

/-- `d` shows a positive number. -/
def Number.Positive (d : Number) : Prop := 0 < d.shown.1

/-- What `x` shows is a whole multiple of what `d` shows, for a `d`
that shows a positive number. -/
def Number.multipleOf (x d : Number) : Prop :=
  (x.shown.1 * d.shown.2) % (d.shown.1 * x.shown.2) = 0
```

Each comparison multiplies each side by the other's denominator, which
puts the two over one denominator: one and a half is three times a
half, and `1.25` is no whole multiple of it. The rule for `mulof`
asks for a positive divisor, so `mulof(0)` admits nothing:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- `mulof` reads the value a number shows, which for a float is
  its shortest decimal; `mulof(0)` and a negative divisor admit
  nothing. -/
  | mulof {d x : Number} :
      d.Positive → x.multipleOf d → Judge env root true (.mulof d) (.num x)
  | mulofNot {d : Number} {j : Data} :
      (∀ x, j = .num x → d.Positive → ¬ x.multipleOf d) → Judge env root false (.mulof d) j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `min(3)` admits `3`. -/
example : Instance .empty (.min (.num (.integer (.of 3)))) (.integer 3) := ⟨by decide, .min (by decide)⟩

/-- `min(3)` refuses `2`. -/
example : ¬ Instance .empty (.min (.num (.integer (.of 3)))) (.integer 2) := by
  rintro ⟨-, h⟩
  cases h with
  | min h => exact absurd h (by decide)

/-- `min(3)` admits the bigdecimal three and a half. -/
example : Instance .empty (.min (.num (.integer (.of 3)))) (.num (.bigdecimal (.of 35 1))) := ⟨by decide, .min (by decide)⟩

/-- `max(2.5)`, whose bound is a float, admits the bigdecimal `2.5`: a
bound compares exact values, whatever their leaves. -/
example : Instance .empty (.max (.num (.float (.dyadic 5 (-1))))) (.num (.bigdecimal (.of 25 1))) :=
  ⟨by decide, .max (by decide)⟩

/-- `max(2.5)` refuses `2.6`. -/
example : ¬ Instance .empty (.max (.num (.float (.dyadic 5 (-1))))) (.num (.bigdecimal (.of 26 1))) := by
  rintro ⟨-, h⟩
  cases h with
  | max h => exact absurd h (by decide)

/-- `max(0d0.1)` refuses the float `0.1`, whose exact value is above
one tenth. -/
example : ¬ Instance .empty (.max (.num (.bigdecimal (.of 1 1))))
    (.num (.float (.dyadic 3602879701896397 (-55)))) := by
  rintro ⟨-, h⟩
  cases h with
  | max h => exact absurd h (by decide)

/-- `mulof(0.5)` admits one and a half. -/
example : Instance .empty (.mulof (.float (.dyadic 1 (-1)))) (.num (.bigdecimal (.of 15 1))) :=
  ⟨by decide, .mulof (by decide) (by decide)⟩

/-- `mulof(0.5)` refuses `1.25`. -/
example : ¬ Instance .empty (.mulof (.float (.dyadic 1 (-1)))) (.num (.bigdecimal (.of 125 2))) := by
  rintro ⟨-, h⟩
  cases h with
  | mulof _ h => exact absurd h (by decide)

/-- `mulof(0.1)` admits the float `0.3`: it reads the decimal each
float shows, where their exact values are no multiple. -/
example : Instance .empty (.mulof (.float (.dyadic 3602879701896397 (-55))))
    (.num (.float (.dyadic 5404319552844595 (-54)))) :=
  ⟨by decide, .mulof (by decide) (by decide)⟩

/-- `mulof(0)` refuses `0`, and everything else. -/
example : ¬ Instance .empty (.mulof (.integer (.of 0))) (.integer 0) := by
```

Write `bounds.aontu`:

<!-- test: scenario bounds -->
<!-- test: file bounds.aontu -->
```aontu
three: min(3) & 3
fraction: min(3) & 3.5
ceiling: max(2.5) & 0d2.5
half: mulof(0.5) & 1.5
```

and run it:

<!-- test: run -->
```sh
$ aontu -c bounds.aontu
{"ceiling":0d2.5,"fraction":3.5,"half":1.5,"three":3}
```

`min(3)` admits `3` itself and the float three and a half. The bound of
`max(2.5)` is a float and `0d2.5` a big decimal, and the bound admits
it, as their exact values are equal. `1.5` is three halves, so
`mulof(0.5)` admits it.

A float's exact value is a binary fraction, and the value it shows its
shortest decimal, so on a float the two part. Write `tenths.aontu`:

<!-- test: scenario tenths -->
<!-- test: file tenths.aontu -->
```aontu
tenth: max(0d0.1) & 0d0.1
thirds: mulof(0.1) & 0.3
```

and run it:

<!-- test: run -->
```sh
$ aontu -c tenths.aontu
{"tenth":0d0.1,"thirds":0.3}
```

`mulof(0.1)` admits the float `0.3`, which shows three tenths,
though no exact multiple of the double nearest one tenth is the double
nearest three tenths. A bound reads the exact value instead, and the
float `0.1` is a little more than one tenth. Write `tenth.aontu`:

<!-- test: file tenth.aontu -->
```aontu
v: max(0d0.1)
```

and `tenth-data.aontu`:

<!-- test: file tenth-data.aontu -->
```aontu
v: 0.1
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet tenth.aontu tenth-data.aontu
verdict: invalid

$.v: constraint [conflict]
  [aontu/constraint]: Cannot unify values at path $.v
  expected: max(0d0.1)
  actual:   0.1
  data: tenth-data.aontu:1:4 (0.1)
  schema: tenth.aontu:1:4 (max(0d0.1))
$ echo $?
1
```

`max(0d0.1)` admits the big decimal `0d0.1`, and refuses the float
`0.1`, whose exact value exceeds it.

### Strict bounds

`above(n)` and `below(n)` leave the end out:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | above {n x : Number} : n.lt x → Judge env root true (.above (.num n)) (.num x)
  | aboveStr {b s : String} : b < s → Judge env root true (.above (.str b)) (.str s)
  | aboveAddr {b : String} {a : Addr} : b < a.text → Judge env root true (.above (.str b)) (.addr a)
  | aboveTyped {t : ScalarType} {b s : String} :
      t.lt b s = true → Judge env root true (.above (.typed t b)) (.typed t s)
  | aboveNot {b : Bound} {j : Data} :
      (∀ n x, b = .num n → j = .num x → ¬ n.lt x) → (∀ t s, b = .str t → j = .str s → ¬ t < s) →
      (∀ t a, b = .str t → j = .addr a → ¬ t < a.text) →
      (∀ t c s, b = .typed t c → j = .typed t s → t.lt c s = false) →
      Judge env root false (.above b) j
  | beneath {n x : Number} : x.lt n → Judge env root true (.beneath (.num n)) (.num x)
  | beneathStr {b s : String} : s < b → Judge env root true (.beneath (.str b)) (.str s)
  | beneathAddr {b : String} {a : Addr} : a.text < b → Judge env root true (.beneath (.str b)) (.addr a)
  | beneathTyped {t : ScalarType} {b s : String} :
      t.lt s b = true → Judge env root true (.beneath (.typed t b)) (.typed t s)
  | beneathNot {b : Bound} {j : Data} :
      (∀ n x, b = .num n → j = .num x → ¬ x.lt n) → (∀ t s, b = .str t → j = .str s → ¬ s < t) →
      (∀ t a, b = .str t → j = .addr a → ¬ a.text < t) →
      (∀ t c s, b = .typed t c → j = .typed t s → t.lt s c = false) →
      Judge env root false (.beneath b) j
```

`below(n)` is the constructor `beneath`, since Lean keeps the name
`below` for every inductive type's own use. The term means what the
function means:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `above(1)` refuses `1`… -/
example : ¬ Instance .empty (.above (.num (.integer (.of 1)))) (.integer 1) := by
  rintro ⟨-, h⟩
  cases h with
  | above h => exact absurd h (by decide)

/-- …and admits the bigdecimal `1.5`. -/
example : Instance .empty (.above (.num (.integer (.of 1)))) (.num (.bigdecimal (.of 15 1))) :=
  ⟨by decide, .above (by decide)⟩

/-- `below(1)` admits `0`. -/
example : Instance .empty (.beneath (.num (.integer (.of 1)))) (.integer 0) :=
  ⟨by decide, .beneath (by decide)⟩
```

Whatever is above an end is at least that end, for a number, a string
and an address's spelling alike. `spec/Aontu/Order.lean` proves it as a law of the order
step 10 defines:

<!-- test: quote spec/Aontu/Order.lean -->
```lean
/-- Whatever is above `b` is at least `b`: a strict bound is below its
closed one, for numbers, for strings, for addresses by spelling and for
a scalar type's values in its order. -/
theorem above_le_min (env : Env) (b : Bound) : .above b ⊑[env] .min b := by
```

Write `strict.aontu`:

<!-- test: scenario strict -->
<!-- test: file strict.aontu -->
```aontu
above: above(1) & 0d1.5
below: below(1) & 0
```

and run it:

<!-- test: run -->
```sh
$ aontu -c strict.aontu
{"above":0d1.5,"below":0}
```

`above(1)` admits the big decimal `0d1.5`, and `below(1)` admits `0`.
Neither admits its own end. Write `strict-schema.aontu`:

<!-- test: file strict-schema.aontu -->
```aontu
v: above(1)
```

and `strict-data.aontu`:

<!-- test: file strict-data.aontu -->
```aontu
v: 1
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet strict-schema.aontu strict-data.aontu
verdict: invalid

$.v: constraint [conflict]
  [aontu/constraint]: Cannot unify values at path $.v
  expected: above(1)
  actual:   1
  data: strict-data.aontu:1:4 (1)
  schema: strict-schema.aontu:1:4 (above(1))
$ echo $?
1
```

The engine reports a bound's refusal as `constraint`, whichever bound
it is.

### Strings

A bound with a string at its end orders strings character by
character, by code point, and a string comes before every longer
string it begins:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `min("b")` admits `"ba"`: a string comes before every longer string
it begins. -/
example : Instance .empty (.min (.str "b")) (.str "ba") := ⟨by decide, .minStr (by decide)⟩

/-- `min("b")` refuses `""`, which comes before every other string. -/
example : ¬ Instance .empty (.min (.str "b")) (.str "") := by
  rintro ⟨-, h⟩
  cases h with
  | minStr h => exact absurd h (by decide)

/-- `max("b")` admits `""`: a string bound says nothing about emptiness. -/
example : Instance .empty (.max (.str "b")) (.str "") := ⟨by decide, .maxStr (by decide)⟩

/-- `max("b")` refuses `1`: a bound's domain is its end's. -/
example : ¬ Instance .empty (.max (.str "b")) (.integer 1) := fun ⟨_, h⟩ => nomatch h
```

Write `strbounds.aontu`:

<!-- test: scenario strbounds -->
<!-- test: file strbounds.aontu -->
```aontu
longer: min("b") & "ba"
empty: max("b") & ""
```

and run it:

<!-- test: run -->
```sh
$ aontu -c strbounds.aontu
{"empty":"","longer":"ba"}
```

`max("b")` admits the empty string, which `string` alone refuses: a
bound is a claim about order, and says nothing about emptiness.

### Exclusions

`neq` lists the values it refuses:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- `neq` excludes each of its ends by identity, a number by leaf and
  value, so `neq(1)` admits the float `1.0`, and a scalar type's value
  by its whole canonical text, so `neq(semver("1.0.0+a"))` admits
  `semver("1.0.0+b")`; its domain is its ends', so a list of numbers
  admits no string, a list of strings no number, and a list of both
  nothing. It refuses a value that is one of its ends, or outside its
  domain. -/
  | neq {vs : List Bound} {x : Number} :
      (∀ v, v ∈ vs → ∃ n, v = .num n ∧ n ≠ x) → Judge env root true (.neq vs) (.num x)
  | neqStr {vs : List Bound} {s : String} :
      (∀ v, v ∈ vs → ∃ t, v = .str t ∧ t ≠ s) → Judge env root true (.neq vs) (.str s)
  | neqTyped {vs : List Bound} {t : ScalarType} {s : String} :
      (∀ v, v ∈ vs → ∃ c, v = .typed t c ∧ c ≠ s) → Judge env root true (.neq vs) (.typed t s)
  | neqNot {vs : List Bound} {j : Data} :
      (∀ x, j = .num x → ∃ v, v ∈ vs ∧ ∀ n, v = .num n → n = x) →
      (∀ s, j = .str s → ∃ v, v ∈ vs ∧ ∀ t, v = .str t → t = s) →
      (∀ t s, j = .typed t s → ∃ v, v ∈ vs ∧ ∀ c, v = .typed t c → c = s) →
      Judge env root false (.neq vs) j
```

The first rule admits a number when every listed end is a number other
than it, and the second admits a string the same way. The third admits
a value of a scalar type whose whole text differs from every end's. A
list that mixes two domains satisfies no rule, so it admits nothing:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `neq(1)` refuses the integer `1`… -/
example : ¬ Instance .empty (.neq [.num (.integer (.of 1))]) (.integer 1) := by
  rintro ⟨-, h⟩
  cases h with
  | neq h =>
    obtain ⟨_, he, hne⟩ := h _ (List.mem_singleton.mpr rfl)
    cases he
    exact hne rfl

/-- …and admits the float `1.0`, a value of another leaf. -/
example : Instance .empty (.neq [.num (.integer (.of 1))]) (.num (.float (.dyadic 1 0))) :=
  ⟨by decide, .neq fun _ hv => by cases List.mem_singleton.mp hv; exact ⟨_, rfl, by decide⟩⟩

/-- `neq(1)` refuses `"a"`: its domain is the numbers. -/
example : ¬ Instance .empty (.neq [.num (.integer (.of 1))]) (.str "a") := by
  rintro ⟨-, h⟩
  cases h with
  | neqStr h =>
    obtain ⟨_, he, -⟩ := h _ (List.mem_singleton.mpr rfl)
    cases he

/-- `neq(1, "a")` admits nothing: no value is in both domains. -/
example (j : Data) : ¬ Instance .empty (.neq [.num (.integer (.of 1)), .str "a"]) j := by
```

Write `neq.aontu`:

<!-- test: scenario neq -->
<!-- test: file neq.aontu -->
```aontu
float: neq(1) & 1.0
other: neq(1) & 2
```

and run it:

<!-- test: run -->
```sh
$ aontu -c neq.aontu
{"float":1.0,"other":2}
```

`neq(1)` excludes the integer `1` and nothing else, so the float `1.0`
passes: the leaves are disjoint, and the two are two values. A string
is outside its domain. Write `neq-schema.aontu`:

<!-- test: file neq-schema.aontu -->
```aontu
v: neq(1)
```

and `neq-data.aontu`:

<!-- test: file neq-data.aontu -->
```aontu
v: "a"
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet neq-schema.aontu neq-data.aontu
verdict: invalid

$.v: constraint [conflict]
  [aontu/constraint]: Cannot unify values at path $.v
  expected: neq(1)
  actual:   "a"
  data: neq-data.aontu:1:4 ("a")
  schema: neq-schema.aontu:1:4 (neq(1))
$ echo $?
1
```

### Sizes

`len(c)` holds a size to the term `c`:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- `len(c)` judges a string, a list, a map, or a value of `bytes` as
  `c` judges its size, an integer; `len(0)` admits `""`, and any other
  scalar has no size, so `len` refuses it, as it refuses a size no
  integer leaf holds. A `c` outside `len`'s domain, `any` or a trial
  (`Val.unsized`), admits no size. -/
  | len {b : Bool} {c : Val} {j : Data} {n : ℕ} (h : IntegerLeaf n) :
      c.unsized = false → j.size = some n → Judge env root b c (.num (.integer ⟨n, h⟩)) →
        Judge env root b (.len c) j
  | lenNone {c : Val} {j : Data} : j.size = none → Judge env root false (.len c) j
  | lenBig {c : Val} {j : Data} {n : ℕ} :
      j.size = some n → ¬ IntegerLeaf n → Judge env root false (.len c) j
  | lenOut {c : Val} {j : Data} : c.unsized = true → Judge env root false (.len c) j
```

The size is the value's own:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The size `len` counts: a string's characters, a list's elements,
a map's members, an address's characters as it's spelled, and a value
of a scalar type that has a size that size, a value of `bytes` its
bytes. Any other scalar has no size. -/
def Data.size : Data → Option ℕ
  | .str s => some s.length
  | .list xs => some xs.length
  | .map fs => some fs.length
  | .addr a => some a.text.length
  | .typed t s => t.size? s
  | _ => none
```

A string's size is its characters, not its bytes, so `len(1)` admits
`"𝄞"`, one character in four bytes. A value of `bytes` counts the other
way: its size is its bytes, not the characters of its text, so `len(5)`
admits `bytes("aGVsbG8=")`. The rule hands the size to `c` as
an integer, so `c` is any term over the integers: a literal, a bound,
or a kind such as `number`. `any` and a trial admit numbers but name no
count, so both engines refuse `len(any)` and `len(must(integer, "m"))`
their argument, and `len` over one admits no size at all. A rider and
a meet are read through, so `len(meta(1, {}))` and `len(any & 1)` are
each `len(1)`:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
def Val.unsized : Val → Bool
  | .any | .nof _ _ | .must _ _ | .when _ _ _ | .contains _ _ | .rest _ _ => true
  | .ride _ v _ => v.unsized
  | .link v _ => v.unsized
  | .meet a b => a.unsized && b.unsized
  | _ => false
```

Lean's `rfl` proves `c.unsized = false` of each `c` below, and the
examples read:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `len(1)` admits `"𝄞"`, one character in four bytes. -/
example : Instance .empty (.len (.lit (.num (.integer (.of 1))))) (.str "𝄞") :=
  ⟨by decide, .len (n := 1) (by decide) rfl (by decide) .num⟩

/-- `len(0)` admits `""`, which `string` refuses. -/
example : Instance .empty (.len (.lit (.num (.integer (.of 0))))) (.str "") :=
  ⟨by decide, .len (n := 0) (by decide) rfl (by decide) .num⟩

/-- `len(min(2))` admits `{"x": 1, "y": 2}`… -/
example : Instance .empty (.len (.min (.num (.integer (.of 2)))))
    (.map [("x", .integer 1), ("y", .integer 2)]) :=
  ⟨by decide, .len (n := 2) (by decide) rfl (by decide) (.min (by decide))⟩

/-- …and refuses `[1]`. -/
example : ¬ Instance .empty (.len (.min (.num (.integer (.of 2))))) (.list [.integer 1]) :=
  fun ⟨_, h⟩ => absurd ((check_iff (.len .min) _).mpr h) (by decide)

/-- `len(1)` refuses `5`: a number has no size. -/
example : ¬ Instance .empty (.len (.lit (.num (.integer (.of 1))))) (.integer 5) := by
  rintro ⟨-, h⟩
  cases h with
  | len _ _ hs _ => cases hs
```

`(n := 1)` names the size for Lean, which the rule otherwise reads off
the data. Write `len.aontu`:

<!-- test: scenario len -->
<!-- test: file len.aontu -->
```aontu
clef: len(1) & "𝄞"
empty: len(0) & ""
pair: len(min(2)) & { x:1 y:2 }
```

and run it:

<!-- test: run -->
```sh
$ aontu -c len.aontu
{"clef":"𝄞","empty":"","pair":{"x":1,"y":2}}
```

Each size passes, the one character of `"𝄞"` among them. Write
`len-schema.aontu`:

<!-- test: file len-schema.aontu -->
```aontu
v: len(min(2))
```

and `len-data.aontu`:

<!-- test: file len-data.aontu -->
```aontu
v: [1]
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet len-schema.aontu len-data.aontu
verdict: invalid

$.v: constraint [conflict]
  [aontu/constraint]: Cannot unify values at path $.v
  expected: len(integer&min(2))
  actual:   [1]
  data: len-data.aontu:1:4 ([1])
  schema: len-schema.aontu:1:4 (len(integer&min(2)))
$ echo $?
1
```

The engine writes the count's term in full, `integer&min(2)`: a size is
an integer, which the rule's `IntegerLeaf n` says too.

### Distinct members

`unique()` holds the members of a list or a map apart:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- `unique()` admits a list or a map whose members are pairwise
  distinct as values, and `unique("k")` one whose members each give
  `k` a value and whose values at `k` are; a member that is no map, or
  lacks the key, is a distinctness the container cannot show, so
  `unique` refuses it, as it refuses a scalar and two members alike. -/
  | unique {k : Option String} {j : Data} {ms : List Data} :
      j.members = some ms →
      (∀ x, x ∈ ms → (x.project k).isSome) →
      ms.Pairwise (fun x y => ∀ x' y', x.project k = some x' → y.project k = some y' →
        ¬ x'.Same y') →
      Judge env root true (.unique k) j
  | uniqueNone {k : Option String} {j : Data} : j.members = none → Judge env root false (.unique k) j
  | uniqueBare {k : Option String} {j : Data} {ms : List Data} {x : Data} :
      j.members = some ms → x ∈ ms → x.project k = none → Judge env root false (.unique k) j
  | uniqueDup {k : Option String} {j : Data} {ms : List Data} :
      j.members = some ms →
      ¬ ms.Pairwise (fun x y => ∀ x' y', x.project k = some x' → y.project k = some y' →
        ¬ x'.Same y') →
      Judge env root false (.unique k) j
```

`Pairwise` says the relation holds between every two members, and the
relation is that they aren't one value, compared as step 9 compares
two values, after a projection:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The members `unique` compares: a list's elements, or a map's
values. A scalar has no members. -/
def Data.members : Data → Option (List Data)
  | .list xs => some xs
  | .map fs => some (fs.map Prod.snd)
  | _ => none

/-- What `unique` compares of a member: the member itself, or under a
key, the value the member gives that key, which a member that is no
map, or lacks the key, has not. -/
def Data.project (k : Option String) (x : Data) : Option Data :=
  match k with
  | none => some x
  | some k => match x with
    | .map fs => lookup k fs
    | _ => none
```

With no key, each member is compared whole. With one, the value each
member gives the key is compared, and a member that gives it none
fails the second premise:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `unique()` admits `[1, 1.0]`: two values, of two leaves. -/
example : Instance .empty (.unique none) (.list [.integer 1, .num (.float (.dyadic 1 0))]) :=
  ⟨by decide, (check_iff .unique _).mp (by decide)⟩

/-- `unique()` refuses `[{"x": 1, "y": 2}, {"y": 2, "x": 1}]`: two maps
with the same members are one value. -/
example : ¬ Instance .empty (.unique none)
    (.list [.map [("x", .integer 1), ("y", .integer 2)], .map [("y", .integer 2), ("x", .integer 1)]]) :=
  fun ⟨_, h⟩ => absurd ((check_iff .unique _).mpr h) (by decide)
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `unique("p")` admits `[{"p": 1}, {"p": 2}]`… -/
example : Instance .empty (.unique (some "p"))
    (.list [.map [("p", .integer 1)], .map [("p", .integer 2)]]) :=
  ⟨by decide, (check_iff .unique _).mp (by decide)⟩

/-- …and refuses `[{"p": 1}, {"q": 1}]`: a member without the key is a
distinctness the list cannot show. -/
example : ¬ Instance .empty (.unique (some "p"))
    (.list [.map [("p", .integer 1)], .map [("q", .integer 1)]]) :=
  fun ⟨_, h⟩ => absurd ((check_iff .unique _).mpr h) (by decide)
```

These examples borrow the checker of step 17, which computes whether
two values are one. Write `unique.aontu`:

<!-- test: scenario unique -->
<!-- test: file unique.aontu -->
```aontu
leaves: unique() & [1 1.0]
keyed: unique("p") & [p:1 p:2]
```

and run it:

<!-- test: run -->
```sh
$ aontu -c unique.aontu
{"keyed":[{"p":1},{"p":2}]&unique("p"),"leaves":[1,1.0]&unique()}
```

Both lists pass, and `-c` shows each atom still on its list: a member
could arrive later, so the engine keeps the claim until nothing more
can. `[1 1.0]` is two values, as the first example proves. Two maps
with the same members are one value, in whatever order they list them.
Write `unique-schema.aontu`:

<!-- test: file unique-schema.aontu -->
```aontu
v: unique()
```

and `unique-data.aontu`:

<!-- test: file unique-data.aontu -->
```aontu
v: [{ x:1 y:2 } { y:2 x:1 }]
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet unique-schema.aontu unique-data.aontu
verdict: invalid

$.v: constraint [conflict]
  [aontu/constraint]: Cannot unify values at path $.v
  expected: unique()
  actual:   [{"x":1,"y":2},{"x":1,"y":2}]
  data: unique-data.aontu:1:4 ([{"x":1,"y":2},{"x":1,"y":2}])
  schema: unique-schema.aontu:1:4 (unique())
$ echo $?
1
```

The engine prints both members with their keys in one order, which is
what makes them one value.

### Patterns and formats

`re(p)` admits the strings the pattern `p` matches, and `format(g)`
the strings the format `g` reads. Which strings those are, the
definition leaves to the engines: each is a predicate it names and
never defines. One law ties two of them: `format_scalar` makes the
format named for a grammar a scalar type reads admit the texts that
grammar reads, `format("date-time")` those `datetime` reads and
`format("hex")` those `bytes(s, "hex")` reads.

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
/-- What the definition leaves to the engines: which strings a pattern
matches, and which strings a format, a name or a grammar, reads to its
end, each a predicate on two strings; which patterns lie in the subset
that `rep` and `split` hand to the host's own regex engine, a subset
the reference states on a pattern's syntax, which the definition does
not hold, how many groups such a pattern captures, which the engines
count on its text before any match is read, and where its leftmost
match at or after a code point of a text falls; how a string
changes case, Unicode's default case conversion at the version of each
engine's tables; and which grammars an RFC 5234 compiler compiles, as
`abnf` asks, and the tree its parser builds of a string a grammar reads
whole, as `parse` asks, none where it doesn't; and, of each grammar a
scalar type reads, its own or an encoding a second argument names, the
texts it reads, which the format of the same name reads too, so that
`format("semver")` holds of a string exactly where `semver(s)` makes a
value of it, `format("date-time")` exactly where `datetime(s)` reads it
and `format("hex")` exactly where `bytes(s, "hex")` reads it, and the
fields the grammar reads in such a text, from which the definition
computes its canonical text. Nothing here says what any of
them holds of, so a theorem about `re`, `format`, `rep`, `split`,
`upper`, `lower`, `abnf`, `parse` or a scalar type's call holds whatever
they are. -/
structure Host where
  pattern : String → String → Prop
  format : String → String → Prop
  portable : String → Bool
  groups : String → ℕ
  find : String → String → ℕ → Option Match
  upper : String → String
  lower : String → String
  compiles : String → Bool
  tree : String → String → Option Data
  scalar : String → String → Bool
  reading : String → String → Reading
  format_scalar : ∀ g s, (ScalarType.ofGrammar? g).isSome = true → (format g s ↔ scalar g s = true)

instance : Inhabited Host :=
  ⟨⟨fun _ _ => True, fun _ _ => True, fun _ => false, fun _ => 0, fun _ _ _ => none, id, id,
    fun _ => false, fun _ _ => none, fun _ _ => true, fun _ _ => .text,
    fun _ _ _ => ⟨fun _ => rfl, fun _ => trivial⟩⟩⟩
```

The oracle computes with a host of its own. It converts the case of the
letters `a` to `z` and `A` to `Z` alone, and it reads fixed patterns
alone: text, with groups that capture runs of it, which every engine
reads and counts as the oracle does. Its grammars are each one rule of
one literal, which step 32 reads. It reads a version by the grammar of
`grammar/format/semver.abnf`, a value of each other type by the
grammar beside it that the type names, with the fields it reads there,
and bytes by the encoding a second argument names, as every engine
does.

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
def oracleHost : Host :=
  ⟨fun _ _ => True, fun g s => (ScalarType.ofGrammar? g).isSome = true → oracleScalar g s = true,
    fun p => (fixedPieces p).isSome,
    fun p => ((fixedPieces p).map fun ps => (ps.filter (·.1)).length).getD 0, fixedFind,
    String.map Char.toUpper, String.map Char.toLower,
    fun g => (oneLiteral g).isSome, oneLiteralTree, oracleScalar, oracleReading,
    fun _ _ h => ⟨fun f => f h, fun e _ => e⟩⟩

/-- The predicates behind `re` and `format`, the subset, the groups and
the matches behind `rep` and `split` at a pattern, the case conversion
behind `upper` and `lower`, and the compiler and parser behind `abnf`
and `parse`: a constant no proof can unfold, so no theorem rests on what
they are, and which the oracle runs as `oracleHost`. -/
@[implemented_by oracleHost]
opaque host : Host
```

`opaque` declares a constant Lean knows the type of and nothing else,
and `@[implemented_by]` gives the compiler `oracleHost` to run in its
place, so the oracle computes with it and no proof can unfold `host`.
The host holds the case conversion `upper` and `lower` use too, which
step 23 reads, and where a pattern matches a text, which step 24's
`split` and `rep` read. The rules of `re` and `format` read it, for a
string and for an address's spelling:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- `re(p)` admits the strings the pattern matches, and `format(g)`
  the strings the format reads, by the host's predicates, and each the
  addresses whose spelling its predicate holds of; each admits `""`
  exactly where its predicate holds of it, admits no other kind of
  value, and refuses whatever it does not admit. -/
  | re {p s : String} : host.pattern p s → Judge env root true (.re p) (.str s)
  | reAddr {p : String} {a : Addr} : host.pattern p a.text → Judge env root true (.re p) (.addr a)
  | reNot {p : String} {j : Data} :
      (∀ s, j = .str s → ¬ host.pattern p s) → (∀ a, j = .addr a → ¬ host.pattern p a.text) →
      Judge env root false (.re p) j
  | format {g s : String} : host.format g s → Judge env root true (.format g) (.str s)
  | formatAddr {g : String} {a : Addr} : host.format g a.text → Judge env root true (.format g) (.addr a)
  | formatNot {g : String} {j : Data} :
      (∀ s, j = .str s → ¬ host.format g s) → (∀ a, j = .addr a → ¬ host.format g a.text) →
      Judge env root false (.format g) j
```

So the definition says what the rules say and no more: a pattern
admits strings, and addresses by their spelling, alone, two patterns
met admit the strings both match, and nothing about any one pattern.

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `re(p)` admits no number, whatever the pattern. -/
example (p : String) : ¬ Instance .empty (.re p) (.integer 1) := fun ⟨_, h⟩ => nomatch h

/-- `re(p) & re(q)` admits a string exactly when each pattern matches
it, whatever matching is. -/
example (env : Env) (root : Data) (p q s : String) :
    Admits env root (.meet (.re p) (.re q)) (.str s) ↔ host.pattern p s ∧ host.pattern q s := by
```

The [language reference](reference-language.md#re-and-the-pattern-language)
states which strings a pattern matches and
[which a format reads](reference-language.md#formats-format), and the
shared test suite holds both engines to them. Write `patterns.aontu`:

<!-- test: scenario patterns -->
<!-- test: file patterns.aontu -->
```aontu
letters: re("^a+$") & "aaa"
anywhere: re("a") & "ba"
date: format("date") & "2024-02-29"
digits: format("v = *DIGIT") & ""
```

and run it:

<!-- test: run -->
```sh
$ aontu -c patterns.aontu
{"anywhere":"ba","date":"2024-02-29","digits":"","letters":"aaa"}
```

A pattern matches anywhere in the string unless anchored, so `re("a")`
admits `"ba"`. A format is a name, such as `date`, or a grammar, and
`format("v = *DIGIT")` admits `""`, which its grammar reads: the rule
says nothing about emptiness, and the predicate decides. Write
`patterns-schema.aontu`:

<!-- test: file patterns-schema.aontu -->
```aontu
v: re("^a+$")
```

and `patterns-data.aontu`:

<!-- test: file patterns-data.aontu -->
```aontu
v: "b"
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet patterns-schema.aontu patterns-data.aontu
verdict: invalid

$.v: constraint [conflict]
  [aontu/constraint]: Cannot unify values at path $.v
  expected: re("^a+$")
  actual:   "b"
  data: patterns-data.aontu:1:4 ("b")
  schema: patterns-schema.aontu:1:4 (re("^a+$"))
$ echo $?
1
```

## 5. The two ends: `any` and `nil`

`any` admits every value and refuses none, and `nil` refuses every
value and admits none, each by its one rule. They're the [top](unification.md) and the
[bottom](unification.md) of the [lattice](unification.md). Absence,
which step 33 reads, admits every value too, and so does the hole `_`,
which step 27 reads, though a hole that nothing binds makes its schema
an error before anything is judged:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | any {j : Data} : Judge env root true .any j
  /-- Absence admits every value, as `any` does: it differs from `any`
  in what it generates, and nothing else. -/
  | absent {j : Data} : Judge env root true .absent j
  /-- `_`, a hole no generator filled, admits every value, as `any`
  does: the value is the one that fills it. -/
  | hole {j : Data} : Judge env root true .hole j
  | nil {j : Data} : Judge env root false .nil j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `any` admits `null`. -/
example : Instance .empty .any .null := ⟨by decide, .any⟩

/-- `any` admits `[1, "a"]`. -/
example : Instance .empty .any (.list [.integer 1, .str "a"]) := ⟨by decide, .any⟩

/-- `nil` refuses `null`, and everything else. -/
example : ¬ Instance .empty .nil .null := fun ⟨_, h⟩ => nomatch h
```

Write `ends.aontu`:

<!-- test: scenario ends -->
<!-- test: file ends.aontu -->
```aontu
nothing: any & null
list: any & [1 "a"]
map: any & { x:1 }
```

and run it:

<!-- test: run -->
```sh
$ aontu -c ends.aontu
{"list":[1,"a"],"map":{"x":1},"nothing":null}
```

`any` gives each value back, whatever its shape. `nil` gives back
nothing, which is what makes it the bottom.

## 6. Maps and lists

The data goes on past the scalars to the two containers:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The data: a number, a string, a boolean, null, a map, a list, an
address, or a value of a scalar type, which holds its canonical text. A
map is the set of its members: Lean lists them, the order of the list
is no part of the value, and a map gives each key once
(`Data.WellFormed`). JSON writes an address and a scalar type's value
as their text, and no JSON text reads as either. -/
inductive Data where
  | num (x : Number)
  | str (s : String)
  | bool (b : Bool)
  | null
  | map (fs : List (String × Data))
  | list (xs : List Data)
  | addr (a : Addr)
  | typed (t : ScalarType) (s : String)
```

An address is what a path value holds, and step 31 reads it. A value
of a scalar type holds its canonical text: `semver("1.2.3")` holds
`1.2.3`, and `time("00:30:00+01:00")` holds `23:30:00Z`. A map is
the set of its members, and a member is a key with the value
the map gives it: `List (String × Data)` reads as a list of pairs of a
string and a value. A Lean list can give one key twice, which no map
does, so the definition says which Lean `Data` is a value:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- A Lean `Data` is a value when each of its maps gives each key once.
Every number is one already: each leaf's type holds only its own. -/
inductive Data.WellFormed : Data → Prop
  | num {x : Number} : WellFormed (.num x)
  | str {s : String} : WellFormed (.str s)
  | bool {b : Bool} : WellFormed (.bool b)
  | null : WellFormed .null
  | map {fs : List (String × Data)} :
      (fs.map Prod.fst).Nodup → (∀ k x, (k, x) ∈ fs → WellFormed x) → WellFormed (.map fs)
  | list {xs : List Data} : (∀ x, x ∈ xs → WellFormed x) → WellFormed (.list xs)
```

`Nodup` says no key appears twice, `∀ x, x ∈ xs → …` reads "every `x`
in `xs` is …", and `decide` checks the whole by computing:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{"a": 1}` is a value. -/
example : Data.WellFormed (.map [("a", .integer 1)]) := by decide

/-- A Lean `Data` that gives `a` twice is no value. -/
example : ¬ Data.WellFormed (.map [("a", .integer 1), ("a", .integer 2)]) := by decide

/-- …so it is no instance of anything, `any` included. -/
example : ¬ Instance .empty .any (.map [("a", .integer 1), ("a", .integer 2)]) :=
  fun ⟨hw, _⟩ => absurd hw (by decide)
```

A refusal can take apart the first half of an instance too:
`fun ⟨hw, _⟩ => absurd hw (by decide)` shows that the map giving `a`
twice is no value, so it's an instance of nothing, `any` included.

The order of a map's list is no part of the value. Step 9 compares two
maps that list one set of members in two orders.

### Keys, required and optional

A map's rule has four premises:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A map: every declared key that is present holds its value, and
  holds every declaration of it; a key that is absent is optional in
  every declaration; the spread holds every member, declared or not,
  read under the member's key (`Val.atKey`); a sealed map holds no key
  it does not declare. It refuses a value that is no map, and a map
  that breaks any one of those. -/
  | map {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} :
      (∀ k o v x, (k, o, v) ∈ fs → lookup k jfs = some x → Judge env root true v x) →
      (∀ k o v, (k, o, v) ∈ fs → lookup k jfs = none → o = true) →
      (∀ s, spread = some s → ∀ k x, (k, x) ∈ jfs → Judge env root true (s.atKey k) x) →
      (closed = true → ∀ k x, (k, x) ∈ jfs → ∃ o v, (k, o, v) ∈ fs) →
      Judge env root true (.map fs spread closed) (.map jfs)
```

Read `∀ k o v x` as "for all `k`, `o`, `v`, and `x`" and `∈` as "is a
member of" in the premises, and `lookup` as the value a map gives the
key `k`:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- The value a map gives the key `k`. -/
def lookup (k : String) : List (String × Data) → Option Data
  | [] => none
  | (k', v) :: fs => if k = k' then some v else lookup k fs
```

A map holds its keys as triples: the name, whether the key is optional,
and its term. The first premise holds a present key to its term, and the
second lets a key be absent only where every declaration makes it
optional. The last two are the spread and the seal, which follow below.
A map refuses a value that is no map, and a map that breaks any one of
the four:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | mapNot {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool} {j : Data} :
      (∀ jfs, j ≠ .map jfs) → Judge env root false (.map fs spread closed) j
  | mapField {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} {k : String} {o : Bool} {v : Val} {x : Data} :
      (k, o, v) ∈ fs → lookup k jfs = some x → Judge env root false v x →
      Judge env root false (.map fs spread closed) (.map jfs)
  | mapMissing {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} {k : String} {o : Bool} {v : Val} :
      (k, o, v) ∈ fs → lookup k jfs = none → o = false →
      Judge env root false (.map fs spread closed) (.map jfs)
  | mapSpread {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} {s : Val} {k : String} {x : Data} :
      spread = some s → (k, x) ∈ jfs → Judge env root false (s.atKey k) x →
      Judge env root false (.map fs spread closed) (.map jfs)
  | mapClosed {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} {k : String} {x : Data} :
      closed = true → (k, x) ∈ jfs → (∀ o v, (k, o, v) ∉ fs) →
      Judge env root false (.map fs spread closed) (.map jfs)
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x: integer}` admits `{"x": 1}`. -/
example : Instance .empty (.map [("x", false, .integer)] none false) (.map [("x", .integer 1)]) := by
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x: integer}` refuses `{}`: the key is required. -/
example : ¬ Instance .empty (.map [("x", false, .integer)] none false) (.map []) := by
  rintro ⟨-, h⟩
  cases h with
  | map _ ha _ _ => exact absurd (ha "x" false .integer (List.mem_singleton.mpr rfl) rfl) (by decide)
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x?: integer}` admits `{}`. -/
example : Instance .empty (.map [("x", true, .integer)] none false) (.map []) :=
  ⟨by decide, .map (fun _ _ _ _ _ hx => nomatch hx)
    (fun _ _ _ hm _ => by cases List.mem_singleton.mp hm; rfl)
    (fun _ h => nomatch h) (fun h => nomatch h)⟩

/-- `{x?: integer}` refuses `{"x": "a"}`. -/
example : ¬ Instance .empty (.map [("x", true, .integer)] none false) (.map [("x", .str "a")]) := by
  rintro ⟨-, h⟩
  cases h with
  | map hp _ _ _ => nomatch hp "x" true .integer (.str "a") (List.mem_singleton.mpr rfl) rfl

/-- `{x?: integer}` refuses `[]`: a list is not a map. -/
example : ¬ Instance .empty (.map [("x", true, .integer)] none false) (.list []) :=
  fun ⟨_, h⟩ => nomatch h
```

Write `keys.aontu`:

<!-- test: scenario keys -->
<!-- test: file keys.aontu -->
```aontu
given: { x:integer } & { x:1 }
optional: { x?:integer } & {}
```

and run it:

<!-- test: run -->
```sh
$ aontu -c keys.aontu
{"given":{"x":1},"optional":{"x"?:integer}}
```

The given key holds its integer. The optional key may stay absent, and
`-c` shows it still declared, with no value: the map is `{}`, and more
data could still give `x` an integer. A required key can't be absent.
Write `missing.aontu`:

<!-- test: file missing.aontu -->
```aontu
v: { x:integer } & {}
```

and run it:

<!-- test: run -->
```sh
$ aontu -c missing.aontu
{"v":{"x":integer}}
```

The key stays, waiting for an integer, so the result isn't a value yet:
`aontu vet` calls such data `incomplete`, the class of a refusal that
more data could still meet.

### Spreads and seals

The third premise is the spread, which holds every member, declared or
not:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{&: integer}` admits `{"a": 1, "b": 2}`: the spread holds every member. -/
example : Instance .empty (.map [] (some .integer) false) (.map [("a", .integer 1), ("b", .integer 2)]) := by
  refine ⟨by decide, ?_⟩
  refine .map (fun _ _ _ _ h => nomatch h) (fun _ _ _ h => nomatch h) ?_ (fun h => nomatch h)
  intro s hs k x hm
  cases hs
  simp only [List.mem_cons, List.mem_nil_iff, or_false, Prod.mk.injEq] at hm
  rcases hm with ⟨-, rfl⟩ | ⟨-, rfl⟩ <;> exact .integer

/-- `{a: integer, &: string}` refuses `{"a": 1}`: the spread holds the
declared key as well. -/
example : ¬ Instance .empty (.map [("a", false, .integer)] (some .string) false)
    (.map [("a", .integer 1)]) := by
```

Write `spreads.aontu`:

<!-- test: scenario spreads -->
<!-- test: file spreads.aontu -->
```aontu
every: { &: integer } & { a:1 b:2 }
declared: { a:number &: integer }
```

and run it:

<!-- test: run -->
```sh
$ aontu -c spreads.aontu
{"declared":{&:integer,"a":integer},"every":{&:integer,"a":1,"b":2}}
```

The spread holds every member, `a` and `b` alike, and stays, so a
member that comes later must be an integer too. It holds a declared key
as well: at `declared`, `a` is `number & integer`, which is `integer`.

The fourth premise is the seal. A sealed map holds no key it doesn't
declare, and leaves an absent optional key alone:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `close({a: integer})` refuses `{"a": 1, "b": 2}`: `b` is not declared. -/
example : ¬ Instance .empty (.map [("a", false, .integer)] none true)
    (.map [("a", .integer 1), ("b", .integer 2)]) := by
  rintro ⟨-, h⟩
  cases h with
  | map _ _ _ hc =>
    obtain ⟨o, v, hm⟩ := hc rfl "b" (.integer 2) (by simp)
    simp at hm

/-- `close({a?: integer})` admits `{}`. -/
example : Instance .empty (.map [("a", true, .integer)] none true) (.map []) :=
  ⟨by decide, .map (fun _ _ _ _ _ hx => nomatch hx)
    (fun _ _ _ hm _ => by cases List.mem_singleton.mp hm; rfl)
    (fun _ h => nomatch h) (fun _ _ _ h => nomatch h)⟩
```

Write `closed.aontu`:

<!-- test: scenario closed -->
<!-- test: file closed.aontu -->
```aontu
given: close({ a?:integer }) & { a:1 }
absent: close({ a?:integer }) & {}
```

and run it:

<!-- test: run -->
```sh
$ aontu -c closed.aontu
{"absent":{"a"?:integer},"given":{"a":1}}
```

A sealed map admits the keys it declares whether the data gives them
or not. What it refuses is a key it doesn't declare, which is the
point of a seal. Write `sealed.aontu`:

<!-- test: file sealed.aontu -->
```aontu
v: close({ a:integer })
```

and `sealed-data.aontu`:

<!-- test: file sealed-data.aontu -->
```aontu
v: { a:1 b:2 }
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet sealed.aontu sealed-data.aontu
verdict: invalid

$.v.b: closed [conflict]
  [aontu/closed]: Cannot resolve value at path $.v.b
  data: sealed-data.aontu:1:12 (2)
$ echo $?
1
```

The finding is at `$.v.b`, the key the seal doesn't declare. `close()`
seals the map it wraps and every map beneath it, and the definition
holds each map's seal in its own `closed` flag.

### Lists

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A list: each of its positions is present and holds its value;
  later elements are allowed, but in a sealed list without a spread,
  whose length is its positions'; the spread holds every element, read
  under the element's position as a string (`namedItems`). It refuses a
  value that is no list, and a list that breaks any one of those. -/
  | list {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data} :
      items.length ≤ xs.length →
      (closed = true → spread = none → xs.length = items.length) →
      (∀ (i : ℕ) (v : Val) (x : Data), items[i]? = some v → xs[i]? = some x →
        Judge env root true v x) →
      (∀ s, spread = some s → ∀ k x, (k, x) ∈ namedItems 0 xs → Judge env root true (s.atKey k) x) →
      Judge env root true (.list items spread closed) (.list xs)
```

`items[i]?` is the item at position `i`, or `none` past the end, and
`closed` is the list's seal, which step 12 takes up. A list refuses a
value that is no list, and a list that breaks any one of the four:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | listNot {items : List Val} {spread : Option Val} {closed : Bool} {j : Data} :
      (∀ xs, j ≠ .list xs) → Judge env root false (.list items spread closed) j
  | listShort {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data} :
      xs.length < items.length → Judge env root false (.list items spread closed) (.list xs)
  | listLong {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data} :
      closed = true → spread = none → xs.length ≠ items.length →
      Judge env root false (.list items spread closed) (.list xs)
  | listItem {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data}
      {i : ℕ} {v : Val} {x : Data} :
      items[i]? = some v → xs[i]? = some x → Judge env root false v x →
      Judge env root false (.list items spread closed) (.list xs)
  | listSpread {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data}
      {s : Val} {k : String} {x : Data} :
      spread = some s → (k, x) ∈ namedItems 0 xs → Judge env root false (s.atKey k) x →
      Judge env root false (.list items spread closed) (.list xs)
```

So `[integer, string]`, unsealed, needs two elements and allows more:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `[integer, string]` admits `[1, "a", true]`: the list stays open. -/
example : Instance .empty (.list [.integer, .string] none false) (.list [.integer 1, .str "a", .bool true]) := by
  refine ⟨by decide, ?_⟩
  refine .list (by decide) (fun h => nomatch h) ?_ (fun _ h => nomatch h)
  intro i v x hv hx
  rcases i with _ | _ | i
  · cases hv; cases hx; exact .integer
  · cases hv; cases hx; exact .string (by decide)
  · simp at hv

/-- `[integer, string]` refuses `[1]`: its second position is missing. -/
example : ¬ Instance .empty (.list [.integer, .string] none false) (.list [.integer 1]) := by
  rintro ⟨-, h⟩
  cases h with
  | list hlen _ _ _ => exact absurd hlen (by decide)

/-- `[&: integer]` refuses `[1, "a"]`: the spread holds every element. -/
example : ¬ Instance .empty (.list [] (some .integer) false) (.list [.integer 1, .str "a"]) := by
```

The formatter separates list elements with spaces. Write
`lists.aontu`:

<!-- test: scenario lists -->
<!-- test: file lists.aontu -->
```aontu
open: [integer string] & [1 "a" true]
every: [&: integer] & [1 2 3]
```

and run it:

<!-- test: run -->
```sh
$ aontu -c lists.aontu
{"every":[&:integer,1,2,3],"open":[1,"a",true]}
```

The list stays open, so it admits `true`, past its two positions. The
spread holds every element, and stays, as a map's does.

The words `map` and `list` are the kinds of the containers, as `string`
is the kind of the strings: `map` admits every map, and `list` every
list. Each has a rule for what it admits and one for what it refuses:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | mapKind {fs : List (String × Data)} : Judge env root true .mapKind (.map fs)
  | mapKindNot {j : Data} : (∀ fs, j ≠ .map fs) → Judge env root false .mapKind j
  | listKind {xs : List Data} : Judge env root true .listKind (.list xs)
  | listKindNot {j : Data} : (∀ xs, j ≠ .list xs) → Judge env root false .listKind j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `map` admits every map, `{"x": 1}` among them. -/
example : Instance .empty .mapKind (.map [("x", .integer 1)]) := ⟨by decide, .mapKind⟩

/-- `list` refuses `{}`: it admits lists alone. -/
example : ¬ Instance .empty .listKind (.map []) := fun ⟨_, h⟩ => nomatch h
```

A kind admits what the open `{}` or `[]` admits, and the order of step
10 says so in both directions. What sets the two apart is what
evaluation singles out, in step 13: `{}` is `{}`, and `map` is nothing,
as `boolean` is nothing. Met with a value of its kind, a kind is that
value. Write `kinds.aontu`:

<!-- test: scenario kinds -->
<!-- test: file kinds.aontu -->
```aontu
map: map & { a:1 }
list: list & [1 2]
```

and run it:

<!-- test: run -->
```sh
$ aontu -c kinds.aontu
{"list":[1,2],"map":{"a":1}}
```

## 7. Conjunction

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A meet admits what both sides admit, and refuses what either
  refuses. -/
  | meet {a b : Val} {j : Data} :
      Judge env root true a j → Judge env root true b j → Judge env root true (.meet a b) j
  | meetLeft {a b : Val} {j : Data} : Judge env root false a j → Judge env root false (.meet a b) j
  | meetRight {a b : Val} {j : Data} : Judge env root false b j → Judge env root false (.meet a b) j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `integer & min(3)` admits `7`. -/
example : Instance .empty (.meet .integer (.min (.num (.integer (.of 3))))) (.integer 7) :=
  ⟨by decide, .meet (.integer) (.min (by decide))⟩

/-- `integer & min(3)` refuses `2`. -/
example : ¬ Instance .empty (.meet .integer (.min (.num (.integer (.of 3))))) (.integer 2) := by
  rintro ⟨-, h⟩
  cases h with
  | meet _ h => cases h with | min h => exact absurd h (by decide)
```

Write `meet.aontu`:

<!-- test: scenario meet -->
<!-- test: file meet.aontu -->
```aontu
seven: integer & min(3) & 7
bounds: min(3) & min(5)
```

and run it:

<!-- test: run -->
```sh
$ aontu -c meet.aontu
{"bounds":min(5),"seven":7}
```

`7` meets both sides, and comes back. Two bounds meet in the tighter:
whatever is at least five is at least three, so `min(3) & min(5)` is
`min(5)`.

## 8. Aliases, and recursion

An alias names a term the document declares:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
/-- The alias declarations of a document: `%T = v` is `env "T" = some v`. -/
abbrev Env := String → Option Val

/-- The declarations of a document that declares no alias. -/
def Env.empty : Env := fun _ => none
```

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- An alias judges as its declaration judges. A name with no
  declaration, and a path left unread, refuse every value: the answer
  for a reading the definition was not given, which no verdict reaches,
  since `Vet` refuses a document with an undeclared name as an `error`
  and `VetP` reads every path, in `spec/Aontu/Paths.lean`, before it
  judges. -/
  | alias {b : Bool} {n : String} {v : Val} {j : Data} :
      env n = some v → Judge env root b v j → Judge env root b (.alias n) j
  | aliasNone {n : String} {j : Data} : env n = none → Judge env root false (.alias n) j
  | path {p : List Seg} {j : Data} : Judge env root false (.path p) j
```

An alias admits what its term admits, and that's the whole of
recursion. For `%T = {n?: %T, v?: integer}`:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `%T = {n?: %T, v?: integer}`. -/
abbrev T : Val := .map [("n", true, .alias "T"), ("v", true, .integer)] none false

def envT : Env := fun n => if n = "T" then some T else none
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{"n": {"v": 1}}` is a `%T`. The proof is the derivation itself,
and it follows the data down. -/
example : Instance envT T (.map [("n", .map [("v", .integer 1)])]) := by
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{"v": "x"}` is not: no derivation exists. -/
example : ¬ Instance envT T (.map [("v", .str "x")]) := by
```

The proof that `{"n": {"v": 1}}` is a `%T` holds a proof that
`{"v": 1}` is one, whose `n` is absent and whose `v` is an integer. A
value is finite, so the derivation stops where the data stops. Write
`tree.aontu`:

<!-- test: scenario tree -->
<!-- test: file tree.aontu -->
```aontu
%T = { n?:%T v?:integer }
tree: %T & { n:v:1 }
```

and run it:

<!-- test: run -->
```sh
$ aontu -c tree.aontu
{"tree":{"n":{"n"?:%T,"v":1},"v"?:integer}}
```

The meet gives the tree back, `v` holding its `1` inside `n`, and `-c`
shows the optional keys still declared at each level: the alias reaches
only as far as the data goes.

An alias the document doesn't declare has no term, so no rule
applies:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x: %U}` refuses `{"x": 1}`: `%U` is declared nowhere. -/
example : ¬ Instance .empty (.map [("x", false, .alias "U")] none false) (.map [("x", .integer 1)]) := by
```

The engine can't resolve such an alias at all, and refuses the whole
document as a schema it can't use.

### The graph of names

A document declares its aliases in the order written, and
`spec/Aontu/Names.lean` reads the declarations as a list whose
environment is the `env` the rules take:

<!-- test: quote spec/Aontu/Names.lean -->
```lean
/-- The declarations of a document: `%T = v` is the pair `("T", v)`, in
the order written. A name declared twice is declared as the meet of its
declarations. -/
abbrev Decls := List (String × Val)
```

<!-- test: quote spec/Aontu/Names.lean -->
```lean
/-- The environment the declarations make: a name's value is the meet
of its bodies, and an undeclared name has none. A reference copies the
value without the identity a body declares (`Val.unident`) and without
its marks (`Val.unmark`). -/
def env (ds : Decls) : Env := fun n =>
  match ds.bodies n with
  | [] => none
  | v :: vs => some (vs.foldl .meet v).unident.unmark
```

The identity is the one rider with a place. An `ident()` stands on an
alias's value, at its top or on a term of its top meet, and a reference
reads the value without it. `unident` takes off that one layer and keeps
whatever is inside it, so an `ident()` inside another stays behind, and
so does one in a schema or deeper in a body. None of those stand, and
step 14 comes to what doesn't stand.

A reference copies the value without its marks too, the `type()` and
`hide()` of step 13, at every depth: `unmark` clears them through every
form that holds a term, a selection's results among them. So what a
body hides, the place that refers to it asks for, and a mark written at
that place stays. A list is the exception: an element that carries a
mark of its own holds no position in its list, so the copy leaves the
element out and doesn't show it. A name whose body carries `type()` is
a definition,
and its copy an instance, which admits nothing the definition doesn't
declare, at any depth: the expansion meets the copy with a restriction,
`Val.restrict`, a sealed map declaring the keys the body's maps declare,
each optional and restricted in turn, and a sealed list the same by
position. The seal follows a selection to the result it makes, stops at
a kind, a disjunction, a preference and a name, and a recursive name
takes none, as both engines read it. The identity's one layer comes first:

<!-- test: quote spec/Aontu/Names.lean -->
```lean
def Val.unident : Val → Val
  | .ride .ident v _ => v
  | .meet a b => .meet a.unident b.unident
  | v => v
```

`open(v)` is a rider of its own: the expansion reads `v`,
expanded, with every seal in it lifted by `Val.unseal`, and the seal on
an instance stops at a term held open, at the instance's top and below
it. So the instances of `type(open({x: 1}))` take a key `x` doesn't
name, and so does `open(%T)` where `T` is a definition, at any depth.
The rider stays on the value it reads, and a meet carries it, so a seal
an enclosing value puts on it stops there, but `open(v)` beside a sealed
term lifts nothing of that term's. A spread's template stays as written, since both
engines keep a seal written in a template on each member it reaches.
A term that arrives under `close()`, by a name, a path, a meet or a call,
carries the rider `sealed`. The expansion reads the term and meets it
with the seal `Val.arrived` gives it there, so `close()` holds a member,
an element or a template that arrives to the keys it declares, as it
holds one written in place:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
def Rider.reads : Rider → Val → Val
  | .opened, v => v.unseal
  | .sealed own, v => .meet v (v.arrived own)
  | _, v => v
```

A bare `open()` or `close()` is no value at all. Each is a directive on
the place it stands at, which the reading applies once the expansion
has read a term's names, before any meet. The terms at a member are
what each map at its parent declares for its key, wherever the document
writes it. A spread's template reaches every member, so a member's place
holds the template too, read at the member's key, and the templates at a
place stand together for the members no term declares. Each arm of a
disjunction and a lone preference's value is a place of its own. `open()` holds each term at its place
open, as `open(v)` does. Then `close()` meets the place with the seal
an instance takes, read through every term held open at its own level,
so `close()` wins there, and stops at a term held open beneath it:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- A term standing at a place whose terms are `all`, the places beneath
it read already (`w`): held open, every seal in it lifted, where a bare
`open()` stands among the terms, and met with the place's seal
(`closeSeal`) where a bare `close()` does, read from the terms as held
open there. A bare `close()` seals the value its place ends up with
(ruling 98), so where a path no round has read yet stands at the place's
own level the seal waits whole, the directive left on the term, and
where one stands beneath it the directive is left beside the seal the
terms take so far: a copy a path takes of the place carries it, and
`Val.settle` applies it where the copy stands. It seals what a call
makes at its place too (ruling 121), so where a call still to be made
stands at the place's own level (`Val.makesHere`) the place's directives
are left on the term, a bare `open()` among them, and are read again
once the call is made (`Val.directed`, read again by `Decls.readR`).
Where the seal stops at such a call beneath the place (`closeWaits`,
ruling 128) the directive is left beside the seal so far, as for a path
beneath it, and read again once the call is made. -/
def Val.atPlace (all : List Val) (w : Val) : Val :=
  let lift := all.any (Val.directs .lifts)
  let w' := if lift then Val.ride .opened w.unseal [] else w
  if all.any (Val.directs .seals) then
    if all.any Val.makesHere then
      .meet (if lift then .meet w (.ride .lifts .any []) else w) (.ride .seals .any [])
    else if !lift && all.any Val.unreadHere then .meet w' (.ride .seals .any [])
    else if !lift && (all.any Val.holdsUnread || closeWaits all) then
      .meet (.meet w' (closeSeal (if lift then all.map fun t => .ride .opened t [] else all)))
        (.ride .seals .any [])
    else .meet w' (closeSeal (if lift then all.map fun t => .ride .opened t [] else all))
  else w'
```

Ruling 128 has a bare `close()` seal its place at every depth, whatever
made the value there. The seal can't know the keys of a call it hasn't
made yet, so where it stops at one beneath the place, as in `a: close()
& {m: each([1], {x: 1})}`, the directive waits beside the seal so far,
and the reader takes it up again once the call has made its value:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- Whether the seal a bare `close()` meets into its place, whose terms
are `vs`, stops at a call still to be made beneath the place
(`stopsAtMaker`): it seals what the call makes too (ruling 128), so it
reads the place again once the call is made. -/
def closeWaits (vs : List Val) : Bool :=
  stopsAtMaker (vs.foldl (fun n v => n + v.size) 0 + 1) (vs.flatMap Val.closeConjuncts)
```

`vet` then refuses `{"a": {"m": [{"x": 1, "y": 2}]}}`, as it refuses
the same data against `a: close() & {m: [{x: 1}]}`. A member held open
beneath the place stays open, since the seal stops there before it
reaches the call.

The places beneath a place come first, so `open() & {x: close() & {y:
1}}` admits a member under `x` that `y` doesn't name: the `close()` at
`x` seals it, and the outer `open()` lifts that seal again.

A bare `open()` and a `close` written in one meet contradict each
other, since one lifts the seal the other sets. The definition holds
terms and no text, so the rule is the reader's, as the reading of `|`
and `*` is, and the reader carries such a meet into the terms as `nil`,
the conflict `1 & 2` makes. At a place of its own the meet is an error,
the code `seal_clash`, and in a disjunction only the arm that holds it
fails:

<!-- test: quote spec/Aontu/Clash.lean -->
```lean
def Val.sealClash (v : Val) : Bool :=
  v.operands.any Val.bareOpen && v.operands.any Val.closeWritten
```

The operands are the terms one written meet joins, a meet in
parentheses among them read through, so `open() & ({x: 1} & close())`
clashes as `open() & close({x: 1})` does. A seal that arrives another
way is still lifted, or still wins: `a: close() & {x: 1}` beside
`a: open()` in another statement is one key written twice, which no one
meet writes, so `close()` wins there, and `open() & $.t` lifts the seal
a path brings. Rows `sx0` on of `test/spec/def-alias.tsv` and
`sxp0` on of `test/spec/def-path.tsv` hold both engines to each.

A bare `close()` seals the value its place ends up with, which is
ruling 98. Beside a `copy`, `super` or `pref` call the seal reads the
call as its argument, so `close() & copy({x: 1})` refuses a second key.
Beside a path it has no keys to take until a round has read the path,
so `Val.atPlace` leaves the directive on the term, and a path that
copies the place carries it. `Val.settle` applies it where the
expansion reads that copy's name, as a seal on the value and no
directive. So
`c: $.a` over `a: close() & $.b` holds the keys `b` holds, and
`c: open() & $.a` lifts that seal as it lifts any other:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
def Val.settle : Val → Val
  | .ride k v r =>
    if k == .seals && !v.bare then
      if v.settle.makesHere then .meet v.settle (.ride .seals .any []) else .meet v.settle (closeSeal [v.settle])
    else .ride k v.settle r
  | .meet a b => .meet a.settle b.settle
  | .link v t => .link v.settle t
  | .map fs s c => .map (settleFields fs) (settleSpread s) c
  | .list items s c => .list (settleItems items) (settleSpread s) c
  | .or arms => .or (settleArms arms)
  | .pref r x => .pref r x.settle
  | .call f args => if f.landsArg then .call f (settleItems args) else .call f args
  | v => v
```

The definition reads a call that makes the value at its place the same
way. Beside `each`, `pack`, `filter` or a `match`, a bare `close()` has
no value to seal until the reading makes the call. So where such a call
stands at the place's own level, which is `Val.makesHere`,
`Val.atPlace` leaves the place's directives on the term, and
`Val.settle` writes the directive beside a copy that still holds the
call. Step 16's `Decls.readR` reads the directives again after it makes
the document's calls, so `a: close() & each([1], {x: 1})` refuses a
second key in the element and a second element. Rows `sb0` and `se0` on
of `test/spec/def-path.tsv` hold both engines to it.

An arm of a disjunction is a place of its own, which a directive outside
it would never reach, so a place that holds a choice and a directive, at
the place or beneath it, reads as one disjunction. Each combination of
the choices' arms, ranked as the meet ranks them, meets every other term
at the place and reads as a place of its own. So `close() & ({x: 1} |
{y: 2}) & ({x: 1} | {w: 2})` admits `{x: 1, w: 2}`, which the
combination `{x: 1} & {w: 2}` declares, and refuses `{x: 1, q: 0}`, which
no combination declares, whatever order the terms come in:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- The disjunction a place that folds reads as, its written terms `all`:
each combination of its choices' arms (`choicesMet`), met with every
term written there, its choices read as `any` (`Val.unchosen`), and read
by `rd` as a place of its own, so that a directive among the terms
reaches each combination and seals it with the keys it declares. -/
def foldPlace (rd : Val → Val) (all : List Val) : Val :=
  .or ((choicesMet (all.flatMap Val.placeChoices)).map
    fun p => (p.1, rd (.meet p.2 ((all.map Val.unchosen).foldl Val.meet .any))))
```

A call's argument is no place of its own, but `copy`, `super` and
`pref` hold their argument in the value they make, so a directive in the
argument acts where that value lands. The reading meets such a call with
its argument's shape first: its maps and lists with their keys, its
members' shapes beneath, and every other term `any`. The directive then
stands at the call's place, beside the call, and `copy(close() & {x:
1})` stays sealed, though `copy` lifts every seal its argument writes:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- A call whose value holds its argument, met with the shape of an
argument that writes a directive (`Val.shape`), where its value lands. -/
def landCall (f : Fn) : List Val → Val
  | [x] => if x.holdsDir then .meet (.call f [x]) x.shape else .call f [x]
  | args => .call f args
```

A template's seal can't speak for a member a term declares, whose place
holds terms the template lacks: `{m: {y: 1}, &: close() & {x: 1}}` seals
`m` with both keys, from its own place, and a member the data adds with
`x` alone. So the template's own seal stands aside for each declared
key, chosen by the member's key, as `key()` reads it:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- A term `x` a spread's template reads as for the members of no key in
`ks`: `any` for a member a key there names, chosen by the member's own
key (`key()`), so that the template's own place speaks for the members
no term declares, a declared member's place reading the template among
its own terms (`memberTerms`). -/
def exceptKeys (ks : List String) (x : Val) : Val :=
  if ks.isEmpty then x else .select .key (ks.map fun k => (.lit (.str k), .any)) (some x)
```

The declarations make a graph, where a name refers to every name in
its bodies, and a recursive name is one that refers to itself through
any number of declarations:

<!-- test: quote spec/Aontu/Names.lean -->
```lean
/-- `a` refers to `b`: `b` stands somewhere in a body declared for `a`. -/
def Refers (ds : Decls) (a b : String) : Prop := ∃ v, v ∈ ds.bodies a ∧ b ∈ v.refs
```

<!-- test: quote spec/Aontu/Names.lean -->
```lean
/-- A recursive name refers to itself, through any number of
declarations: `%N = {n: integer, next?: %N}` declares one, and so do
`%A = {b?: %B}` and `%B = {a?: %A}` each other. -/
def Recursive (ds : Decls) (n : String) : Prop := Relation.TransGen ds.Refers n n
```

`%T` above is recursive through the key `n`, so every turn of the
recursion consumes a level of the data, which is why its derivations
stop where the data stops. A name can also refer to itself with
nothing between: `%U = %U` does, and so do `%T = %T & integer` through
`&` and `%T = %T | 1` through `|`. The alias-cycle rule refuses these.
It reads the names a value reaches without passing through a key or an
element:

<!-- test: quote spec/Aontu/Names.lean -->
```lean
/-- The names a value refers to with no key and no element between:
through `&`, `|`, `*` and `len`, and through the count and the
branches of a trial, which hold the whole of a value, and never through
a container's members or spread, nor through the term `contains` tries
on each member, nor through a cover's `keys` or `members` or the term
`rest` holds the rest to, though through a cover's `if`, tried on the
whole, and through every argument of `match` and `filter`, which select
by a value. -/
def Val.unguardedRefs : Val → List String
```

and asks that no name reach itself that way:

<!-- test: quote spec/Aontu/Names.lean -->
```lean
/-- The alias-cycle rule: no name refers to itself with no key and no
element between, so that every recursion consumes data. `%U = %U`,
`%T = %T & integer` and `%T = %T | 1` break it; `%N = {n: integer,
next?: %N}` keeps it. -/
def Guarded (ds : Decls) : Prop := ∀ n, ¬ Relation.TransGen ds.RefersUnguarded n n
```

Both relations are transitive closures, and `close` computes them by
rounds, each round adding every name reached from a name it holds,
until a round adds nothing:

<!-- test: quote spec/Aontu/Names.lean -->
```lean
/-- The closure of `seen` under `succ`, in at most `k` rounds. -/
def close (succ : String → List String) : ℕ → List String → List String
  | 0, seen => seen
  | k + 1, seen =>
    if closeStep succ seen = seen then seen else close succ k (closeStep succ seen)
```

With more rounds than there are names, a round that adds nothing must
come, since a list of distinct names is no longer than the list of all
names, which is the pigeonhole `length_le_of_nodup` proves. So the
computed answers are the relations' own:

<!-- test: quote spec/Aontu/Names.lean -->
```lean
theorem recursiveB_iff {ds : Decls} {n : String} : ds.recursiveB n = true ↔ ds.Recursive n := by
```

<!-- test: quote spec/Aontu/Names.lean -->
```lean
theorem guardedB_iff {ds : Decls} : ds.guardedB = true ↔ ds.Guarded := by
```

The tour decides the examples with them. `%N = {n: integer, next?:
%N}` is recursive and keeps the rule:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `%N = {n: integer, next?: %N}`, as a document declares it. -/
abbrev declsN : Decls := [("N", .map [("n", false, .integer), ("next", true, .alias "N")] none false)]

/-- `N` refers to itself, so it is recursive… -/
example : declsN.Recursive "N" := Decls.recursiveB_iff.mp (by decide)

/-- …through the key `next`, so the declarations keep the alias-cycle
rule: every cycle of names passes through a key or an element. -/
example : declsN.Guarded := Decls.guardedB_iff.mp (by decide)
```

`%U = %U` breaks it, and admits nothing:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `%U = %U` refers to itself with nothing between, which the rule
refuses… -/
example : ¬ Decls.Guarded [("U", .alias "U")] := fun h =>
  nomatch (by decide : Decls.guardedB [("U", .alias "U")] = false).symm.trans (Decls.guardedB_iff.mpr h)

/-- …and it admits nothing: a derivation would have to begin with
another. -/
example : ¬ Admits (Decls.env [("U", .alias "U")]) .null (.alias "U") (.integer 1) :=
  Decls.alias_self_admits_nothing
```

The second is a theorem about any environment, not a computation: a
derivation of what `%U` admits, or of what it refuses, would have to
begin with a derivation of the same, so none is finite.

<!-- test: quote spec/Aontu/Names.lean -->
```lean
/-- A name declared as itself alone judges nothing, so it admits nothing
and refuses nothing: a derivation of either would have to begin with
another, so none is finite. -/
theorem alias_self_judges_nothing {env : Env} {root : Data} {b : Bool} {n : String} {j : Data}
    (h : env n = some (.alias n)) : ¬ Judge env root b (.alias n) j := by
```

`%T = %T | 1` breaks the rule too, though its second arm admits `1`:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `%T = %T | 1` breaks the rule too, through `|`… -/
abbrev declsT : Decls := [("T", .or [(0, .alias "T"), (0, .lit (.num (.integer (.of 1))))])]

example : ¬ declsT.Guarded := fun h =>
  nomatch (by decide : declsT.guardedB = false).symm.trans (Decls.guardedB_iff.mpr h)

/-- …though it admits `1`, by its second arm: the engines run it, and
the rule refuses it. -/
example : Admits declsT.env .null (.alias "T") (.integer 1) :=
  .alias rfl (.or (List.mem_cons_of_mem _ (List.mem_singleton.mpr rfl)) .num)
```

Now the engines. Write `list-schema.aontu`:

<!-- test: scenario names -->
<!-- test: file list-schema.aontu -->
```aontu
%N = { n:integer next?:%N }
v: %N
```

with `list-data.aontu`, three levels deep:

<!-- test: file list-data.aontu -->
```aontu
v: { n:1 next: { n:2 next:n:3 } }
```

and `list-bad.aontu`, wrong at the second:

<!-- test: file list-bad.aontu -->
```aontu
v: { n:1 next:n:"x" }
```

Then one document for each way of breaking the rule, `self-schema.aontu`:

<!-- test: file self-schema.aontu -->
```aontu
%U = %U
v: %U
```

`pair-schema.aontu`:

<!-- test: file pair-schema.aontu -->
```aontu
%A = %B
%B = %A
v: %A
```

and `arm-schema.aontu`:

<!-- test: file arm-schema.aontu -->
```aontu
%T = %T|1
v: %T
```

with `one.aontu` to vet them against:

<!-- test: file one.aontu -->
```aontu
v: 1
```

Run them:

<!-- test: run -->
```sh
$ aontu vet list-schema.aontu list-data.aontu
verdict: valid
$ aontu vet list-schema.aontu list-bad.aontu
verdict: invalid

$.v.next.n: no_scalar_unify [conflict]
  [aontu/no_scalar_unify]: Cannot unify values at path $.v.next.n
  data: list-bad.aontu:1:17 ("x")
  schema: list-schema.aontu:1:10 (integer)
$ echo $?
1
$ aontu vet self-schema.aontu one.aontu
verdict: error

$.%U: path_cycle [reference]
  [aontu/path_cycle]: Cannot resolve value at path $.%U
  schema: self-schema.aontu:1:6 (%U)
$ echo $?
4
$ aontu vet pair-schema.aontu one.aontu
verdict: error

$.%A: path_cycle [reference]
  [aontu/path_cycle]: Cannot resolve value at path $.%A
  schema: pair-schema.aontu:1:6 (%B)
$ echo $?
4
$ aontu vet arm-schema.aontu one.aontu
verdict: error

$.%T: path_cycle [reference]
  [aontu/path_cycle]: Cannot resolve value at path $.%T
  schema: arm-schema.aontu:1:6 (%T)
$ echo $?
4
```

Both engines check the recursive list at every level, and refuse all
three documents before evaluation, as the rule does: each name reaches
itself with no key and no element between, so each is `path_cycle`,
sited at the reference that starts the cycle. Step 14's `vet` answers
`error` for all three, as both engines do.

### How a document reads

A document reads as its expansion, in `spec/Aontu/Alias.lean`: a
reference to a name that is not recursive is replaced by the meet of
the name's bodies, read the same way and sealed where the name is a
definition, and a reference to a recursive name stays as written, a
residual.

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- The expansion of a term, within `k` turns: a reference to a name
that is not recursive is replaced by the meet of its bodies, expanded in
turn, each seal that waited for a path applied where the body now
stands (`Val.settle`, ruling 98), and sealed where the name is a
definition; a reference to a recursive name, or to no name, stays. A rider's body reads as the rider
has it read (`Rider.reads`), so `open(v)` reads `v`, expanded, with
every seal lifted, the seal of a definition's instance among them. An
`emit`'s table that is an `emit` call, written in place or named, reads
as the table it holds, each template's replacements written into its
body (`Fn.tableArgs`), and one that names a recursive
name as that name's bodies, a level for each turn left
(`Decls.tableUnfold`), so the turns bound how deep a rule set that names
itself walks. The data of an `at` that is a reference reads as
`Decls.atRef` has it. -/
def expandF (ds : Decls) : ℕ → Val → Val
```

A residual is where the data decides. The meet of step 10 gains one
rule: a residual met with concrete structure, a scalar, a kind, a
bound, a literal, a map or a list, expands by one level, and met with
`any`, another reference or a connective it stays. So a recursion
unfolds as far as the data goes and no further, and a residual no data
reaches generates nothing, as step 13 says of an alias. Rows rm0 on of
`test/spec/def-path.tsv` hold a recursive name met with a kind, with a
disjunction, with itself and with another recursive name, and both
engines answer each as the definition does.

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- Whether a term is concrete structure, which a residual expands
against: everything but `any`, `nil`, a reference and a connective. -/
def Val.concrete : Val → Bool
```

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- A step of the meet with the declarations: a residual against
concrete structure expands by one level, and every other pair takes a
step of the meet. -/
def meetStepA (ds : Decls) (rec : Val → Val → Val) (a b : Val) : Val :=
```

A literal meets a term the meet can't take apart, a kind or a bound,
by checking the literal against it (`litMeetD`): by the checker of the
fragment where the term reads no name, whatever the bodies hold, and
else by the checker that reads the names, where it can read every body.
So a body it can't read, a recursive body whose `match` waits for the
data, leaves no other literal meet undecided.

The meet so built admits what both of its sides admit, under the
environment of expanded bodies, which is what admits it:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
theorem admits_meetD {ds : Decls} {root : Data} (a b : Val) (j : Data) :
    Admits ds.envE root (meetD ds a b) j ↔ Admits ds.envE root a j ∧ Admits ds.envE root b j :=
  admits_meetA _ a b j
```

The body a residual unfolds to holds its calls made. Both engines make a
call in a recursive name's body wherever the body stands, so
`%T = {m: {}, n: upper("x"), o?: %T}` gives `x: {} & %T` the member
`n: "X"`, and `copy(%T)` and `relate(%T)` in `%T`'s own body wait on the
recursion, as `pref(%T)` does. A link there whose template is the name,
`relate(%T) & path(.m)`, sends it into the body's own member, and the
link passes read that place with the body's calls made too
(`Decls.bodyClash`). Used alone, `x: %T` stays residual where no data
reaches it, as a name with no link does, so the schema generates
nothing at `x`. Both engines read it so too, as #762 asked: the name
inside a link's template makes the body recursive, as a name in a
member does. Rows `rx0` on of `test/spec/def-path.tsv` hold it. The
meet unfolds a name after the reading
has made the schema's calls, so the definition makes the calls and the
selections in each recursive name's body first. Step 9 reads each body
so once its paths are names, so the definition makes a `match` or a call
over a path to the body's own member too, `v: match(.kind, ...)` beside
`kind: "b"`, and reads each copy of such a body that step 9 places where
a use stands the same way. A body that reaches its own name with no key
and no element between, as `%T = match(%T, integer, 1, 2)` does, stays
as written, so that the alias-cycle rule finds the cycle:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.callsMade (ds : Decls) : Decls :=
  ds.map fun d =>
    if !ds.unguardedB d.1 &&
        (ds.recursiveB d.1 || ds.any (fun e => isCopyOf e.1 d.1 && ds.recursiveB e.1)) then (d.1, ds.readU d.2)
    else d
```

Step 14's `vet` reads a document this way, and the sixth generated
fragment, [`test/spec/def-alias.tsv`](../test/spec/def-alias.tsv),
runs documents with declarations in the three modes, recursive names
among them. Both engines agree with the definition on every row,
`%U = %U` and `%T = %T | 1` among them. A recursive
name met with data has its rows because the checker of step 17 reads a
residual.

## 9. Path references

A path names a part of a value, step by step:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- A step of a path: a member's key, a position in a list, a variable
the calling program binds, whose value names the step, the climb a
relative path starts with, a step up for each of its dots, or the step
into the node a body of `emit` is read for, which a relative reference
in a body starts with, since it names a field of the node rather than a
place, or a declared name's own place, which a relative path a body
writes starts with once it's placed there (`Decls.placed`), so that no
path the schema writes, `$."%T".x` among them, is a path a body writes,
or the place `n` steps above the target of the link whose template holds
the path, which a relative path in a link's template starts with once
it's placed there, read where the template lands (ruling 50), or the
global root, the root of the entry document, `$$`, which only a path's
first step is, and which the document's sources read where `$` reads
the root of the source it's written in (`Val.rootAt`). -/
inductive Seg where
  | key (k : String)
  | idx (i : ℕ)
  | var (n : String)
  | up (n : ℕ)
  | node
  | own (n : String)
  | lands (n : ℕ)
  | global
```

Step 30 comes to the variable, the end of this step to the climb and to
a name's own place, and step 40 to the step into a node; the list ends
with the place a link's template lands (ruling 50) and the global root,
`$$`, which a source reads where its own `$` reads the root of the
source.
A path in a document reads as what the
document holds at that position, the data unified in: `x: $.y` with
`y: integer & 1` makes `x` the value `1`. `spec/Aontu/Paths.lean` reads
it by declaration. Each path a document writes becomes a name, declared
as the term at the path in the root, the normal form of the schema met
with the data, and the document refers to the name in its place, so
that the expansion, the residuals, the checker and the alias-cycle rule
of step 8 carry paths as they carry names. The term at a path is found
through maps by key and lists by index, and through nothing else: not a
disjunction, and not a reference left as a residual. A rider around a
map or a list, which step 19 comes to, changes nothing a path reads, so
`unride` takes it off first:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The term at a path in a term: through maps by key and lists by
index, the riders around either read through, a name's own place as the
member `%` and the name of the one-member document a body is read in
(`ownDoc`), and through nothing else. -/
def Val.at : Val → List Seg → Option Val
  | v, [] => some v
  | v, .key k :: p =>
    match v.unride with
    | .map fs _ _ =>
      match fs.find? (fun f => f.1 == k) with
      | some f => f.2.2.at p
      | none => none
    | _ => none
  | v, .own n :: p =>
    match v.unride with
    | .map fs _ _ =>
      match fs.find? (fun f => f.1 == "%" ++ n) with
      | some f => f.2.2.at p
      | none => none
    | _ => none
  | v, .idx i :: p =>
    match v.unride with
    | .list items _ _ =>
      match items[i]? with
      | some w => w.at p
      | none => none
    | _ => none
  | _, .var _ :: _ => none
```

A document writes a path as text, though, and both engines read each
step by the container it meets. A map reads the key the text spells, and a list
the index it spells in canonical decimal, `0` or digits that don't
begin with `0`. So `$.q.0` reads a map's key `"0"`, `$.q."1"` reads a
list's index `1`, and `$.q."01"` reads nothing:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The step a written step takes in the container it meets, the riders
around it read through: in a map, the key its text spells, and in a
list, the index its text spells in canonical decimal. A variable names
no step until it's bound. -/
def Seg.stepIn (s : Seg) (v : Val) : Option Seg :=
  match s, v.unride with
  | .var _, _ | .up _, _ | .node, _ => none
  | s, .map _ _ _ => some (.key s.text)
  | .idx i, .list _ _ _ => some (.idx i)
  | .key k, .list _ _ _ => (indexOf? k).map .idx
  | _, _ => none
```

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The term at a written path in a term: each step read as text, by
the container it meets (`Seg.stepIn`), through a disjunction left with
one arm (`Val.oneArm`). -/
def Val.atW : Val → List Seg → Option Val
  | v, [] => some v
  | v, s :: p =>
    match s.stepIn v.oneArm with
    | some t =>
      match v.oneArm.at [t] with
      | some w => w.atW p
      | none => none
    | none => none
termination_by structural _ p => p
```

A path's term is then `Val.atW` of the path in a root, its variables
bound first:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The term a written path names in a root: the path with each
variable bound (`Decls.bindSeg`), read by `Val.atW`. -/
def Decls.pathAt (ds : Decls) (root : Val) (p : List Seg) : Option Val :=
  (p.mapM ds.bindSeg).bind root.atW
```

A path resolves in the schema's own tree, read before any data with
its calls made, so a path into a call's output resolves: `$.b.camel` beside
`b: nom("ab_cd")` reads `"abCd"`. A key the data alone supplies is no
position, and a path to nothing is an `error`, but where `maybe`
forgives it, as step 33 shows:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- Every path of the document that must name something resolves in
the schema's own tree. -/
def Decls.Resolves (ds : Decls) (S : Val) : Prop :=
  ∀ p, p ∈ ds.strictPaths S → (ds.pathIn (ds.roundsS S).1 p (ds.roundsS S).2).isSome = true
```

The term a path reads is then taken from the document's roots, data
and all. A call over a path makes its value only once the path reads,
so the definition reads the document in rounds. The first round reads
it with its paths unread. Each round after declares each path as the
term at it in the first root before that reaches it, and reads the
document again. A call or a generator waits while a term it's handed
waits on a reference that names nothing yet: a path not read, a name no
round has declared, a hole a template has yet to bind (step 27), or a
call that waits on one:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.pending (ds : Decls) : Val → Bool
  | .path _ => true
  | .alias n => (ds.bodies n).isEmpty
  | .meet a b => a.pending ds || b.pending ds
  | .or arms => pendingArms ds arms
  | .ride _ v _ => v.pending ds
  | .link v _ => v.pending ds
  | .call _ args => pendingItems ds args
  | .select s _ _ => s.pending ds
  | .filter s _ => s.pending ds
  | .hole => true
  | _ => false
```

In `a: "ab_cd", b: nom($.a), c: $.b.camel` the first round holds `b`
as the call itself, which waits on `$.a`. The second reads `$.a` as
`"ab_cd"`, so `b` is the map of spellings, and the third reads
`$.b.camel` as `"abCd"`:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The term a written path names in the first of the roots it names
something in, or, for a path from a name's own place (`ownPath`), at a
body's own place, which no root holds and no path the schema writes
reaches: in the first of the places `bs` it names something in
(`Decls.bodyRoots`), and else in the normal form of the name's bodies
(`Decls.bodyAt`). A path that names nothing so, into a place that
holds a selection the schema leaves to the data, names what the place
supplies (`Decls.waitAt`, ruling 124). -/
def Decls.pathIn (ds : Decls) (roots : List Val) (p : List Seg) (bs : List Val := []) : Option Val :=
  ((roots.findSome? fun root => ds.pathAt root p).or
    (if ownPath p then (bs.findSome? fun root => ds.pathAt root p).or (ds.bodyAt p) else none)).or
    (ds.waitAt (if ownPath p then bs else roots) p)
```

The last clause matters only where a `match` whose scrutinee the data
gives stands on the path's way. There `Decls.waitAt` names what the
place supplies, as a term that waits on the selection, and a path the
place doesn't supply still names nothing. Rows `uu0` on of
`test/spec/def-path.tsv` hold it.

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The declarations a document's paths make: each path's name, declared
as the term at the path in the first of the roots it names something
in, or of the places `bs` for a path a body writes, with that term's
own paths read as names too. A path to nothing declares nothing. A path
that the terms `us`, a body or one of these terms reads as data
(`Val.dataRefs`) is declared under its name as data too (`dataName`),
as the term with its keys read where the path lands
(`Decls.dataBody`), where a copy reads them where the copy stands. So is
one to a term that holds a key, for a check that asks whether the place
has a value (`Decls.atPlaces`). -/
def Decls.ofPaths (ds : Decls) (roots : List Val) (ps : List (List Seg)) (bs : List Val := [])
    (us : List Val := []) : Decls :=
  let plain : Decls := ps.filterMap fun p => (ds.pathIn roots p bs).map fun w => (pathName p, w.named)
  let used : List String :=
    (us.flatMap fun u => u.named.refs) ++ (ds.flatMap fun d => d.2.named.refs) ++ plain.flatMap fun d => d.2.refs
  plain ++ ps.filterMap fun p =>
    if used.contains (dataName p) || (plain.any fun d => d.1 == pathName p && d.2.holdsKey) then
      (ds.pathIn roots p bs).map fun w => (dataName p, (ds.dataBody p w).named)
    else none
```

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The document with its paths read as names from roots: each path is
declared as the term at it in the first root it names something in, or
of the places `bs` for a path a body writes, and the bodies and the
schema refer to the names, the results of each choice the document makes
read apart (`Decls.apart`), and each check over a field with no value yet
waiting for the data (`Decls.awaiting`). -/
def Decls.withPathsFrom (ds : Decls) (S : Val) (roots : List Val) (bs : List Val := []) : Decls × Val :=
  Decls.awaiting (Decls.apart (ds.choices S)
    (ds.map (fun d => (d.1, d.2.named)) ++ ds.ofPaths roots (ds.docPaths S) bs [S], S.named))
```

The last step reads the results of a selection apart. No data takes two
of them, so a cycle that needs two is no cycle: in
`x: match($.k, 2, {a: $.x.b, b: 1}, {a: 1, b: $.x.a})` beside
`k: integer`, `a` reads `b` only where the data takes the first result,
and `b` reads `a` only where it doesn't. Each selection carries a label
for the choice it makes, what it chooses by, so that two selections with
one label take the same result. Each path counts as its name, so that
one spelled from where it stands and one spelled from the root agree:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The label of the choice a selection at `pos` makes: its scrutinee
and its patterns, held as data (`Val.quote`), each path as its name
(`Val.named`), in an arm too (`unarmed`), beside `pos` where one of them
reads otherwise elsewhere (`Val.placeless`). Selections one label names
take the same result, whatever the data. -/
def choiceLabel (pos : List Seg) (s : Val) (arms : List (Val × Val)) : Data :=
  let c := (Val.select s (arms.map fun a => (a.1, .any)) none).named.mapNames fun n => some (.alias (unarmed n))
  .list (c.quote :: if c.placeless then [] else pos.map Seg.quote)
```

Where names reach each other through a choice with no key between, the
definition declares each once more for each result, as it reads where
the choice takes that result:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- A document with the results of one choice read apart, `c` its label
and the number of its results, `k` telling it from the choices read so
before it: beside each name on a cycle the choice could be on
(`Decls.apartNames`), one name for each result, its bodies the name's as
they read where the choice takes that result, which the names written in
that result become (`Val.apartF`). -/
def Decls.apartAt (d : Decls × Val) (k : ℕ) (c : Data × ℕ) : Decls × Val :=
  let on := d.1.apartNames c.1
  let nm (i : ℕ) (n : String) : String := if on.contains n then s!"{n}\u0000{k}:{i}" else n
  let rd (o : Option ℕ) (v : Val) : Val := v.apartF c.1 nm v.size o
  (d.1.map (fun b => (b.1, rd none b.2)) ++ (List.range c.2).flatMap fun i =>
    (d.1.filter (on.contains ·.1)).map fun b => (nm i b.1, rd (some i) b.2), rd none d.2)
```

A cycle the alias-cycle rule still finds is then one that a single
result closes. Rows `ra0` on of `test/spec/def-path.tsv` hold the
definition and both engines to it.

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.rounds (ds : Decls) (S : Val) (r : Decls → Val → Val) : ℕ → List Val × List Val
  | 0 => ([r ds S], ds.bodyRoots ds.placedNames)
  | n + 1 =>
    let rs := ds.rounds S r n
    let d := ds.withPathsFrom S rs.1 rs.2
    (rs.1 ++ [r d.1 d.2], rs.2 ++ d.1.bodyRoots ds.placedNames)
```

Beside each round's root, a round reads the place where the definition
puts a name's bodies, the name's own place, which this section comes
back to below, for each name a body's path starts at: the name's bodies met
there, with the templates their own links meet there, which step 36
comes to, in a pass for each link the bodies write and one more, read
as the schema's tree reads, under that round's declarations:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.ownPlace (ds : Decls) (n : String) : Val :=
  normaliseD ds (ds.readU (ds.ownLinkedN
    (.map [("%" ++ n, false, (ds.filter (·.1 == n)).foldl (fun acc d => .meet acc d.2) .any)] none false)
    ((ds.filter (·.1 == n)).foldl (fun k d => k + d.2.linkCalls) 1)))
```

Only a path a body writes reads these places, so a chain of paths at a
body's own place reads round by round as one in the schema does. In
`%T = {x: $.a, y: .x.k}` beside `a: {k: 1}`, the first round's place
holds `x` as the path `$.a`, the second's holds it as `{k: 1}`, and the
third reads `.x.k` as `1`, as both engines do.

A path keeps the term the first round that reaches it holds there,
since a later round has read that term's own paths: a path whose term
holds the path itself, as `"c"?: $.a.b` under `a.b` does, would
otherwise unfold once more each round the data meets it. A round that
reaches no new path then changes nothing after it, and each round
reaches one more step of a chain of paths, so as many rounds as the
document writes paths reach the end of every chain. Two sets of roots serve: the schema alone, for
the error class, and the schema met with the data, for the rest. A
contradiction the data brings, `a: 1` met with `"a": 2` where `b: $.a`
reads it, is the data's fault, invalid, and not an ill-formed schema.
Each round reads a recursive name's body with its calls made
(`Decls.callsMade`), so a path into what a call in the body makes reads
it wherever the name unfolds: with `%T = {n: copy({k: 1}), o?: %T}`,
`y: $.x.n.k` beside `x: {} & %T` reads `1`, as both engines do:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.roundsS (ds : Decls) (S : Val) : List Val × List Val :=
  ds.rounds (S.dropSelf []) (fun d T => normaliseD d.callsMade (d.callsMade.readU T)) (ds.docPaths S).length
```

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.roundsD (ds : Decls) (S : Val) (j : Data) : List Val × List Val :=
  ds.rounds (S.dropSelf []) (fun d T => normaliseD d.callsMade (meetD d.callsMade (d.callsMade.readU T) j.term))
    (ds.docPaths S).length
```

A directive beside a path needs no rule of its own. The expansion
reads a path's name before it reads the directives of step 8, so the
place holds the target's term beside the directive. With `b: {x: 1}`,
`a: close() & $.b` seals `a` with `x` alone, and
`{"a": {"x": 1, "y": 2}}` is invalid. The path reads the tree the data
has met, so a key the data adds to `b` is one the seal covers:
`{"a": {"x": 1, "y": 2}, "b": {"x": 1, "y": 2}}` is valid. A bare
`open()` beside a path lifts a seal the copy carries. Rows `db0` on of
`test/spec/def-path.tsv` hold 61 such cases: at a member, an element, a
default's value, an arm and a spread's template, and with the path
inside the terms a directive seals. Both engines answer each as the
definition does, as #726 asked: each holds the data apart from such a
place until the copy has landed, so the place's own terms meet first.
The copy of such a place is where the definition falls short. A path
keeps the term of the first round that reaches it, and in that round
the copy beside the directive hasn't landed. So `c: $.a` copies `a`
unsealed, where both engines copy the seal, which #998 tracks.

Both trees leave out a `match` whose scrutinee or a pattern, and a
`must` whose condition, holds a path beneath the place the term itself
stands at, by `Val.dropSelf`. Such a path reads what the rest of the document holds
there, without the term's own arms, so the rule
`order: match($.order.status, "shipped", {trackingNo: string}, {})`
reads the record's `status` and meets in the arm it picks:
`{"order": {"status": "shipped", "trackingNo": 7}}` is invalid, and a
record the default takes is valid. In the same way
`v: must({x: upper($.v.name)}, "m")` holds `x` to the upper case of the
record's own `name`. The schema alone reads such a term as `any`, since
only the data supplies what its path reads, so it can't make the
document an error. Rows `sr0` on of `test/spec/def-path.tsv` hold
these. Both engines answer each as the definition does, as #818 and
#895 asked: a `match` reads its scrutinee with the rest of the document
held at its own place, and a `must` waits for that rest before it reads
such a condition. Where that rest leaves the scrutinee open, as
`v: {x: number} & match($.v.x, 1, {y: 1}, {y: 2})` does, the `match`
waits for the data, so the data's `x` picks the arm. A pattern that
reads the match's own place reads the field too, so with
`v: match(1, $.v.z, {y: 2}, {})` the data `{"v": {"z": 1, "y": 2}}` is
valid and `{"v": {"z": 1, "y": 1}}` invalid. Both engines read such a
pattern the same way, as #919 asked, and rows `sr57` to `sr62` hold
it. A scrutinee, a pattern or a condition that names the whole place is
no such path. It waits for the value the term itself is part of, so the
term stays, and the alias-cycle rule refuses the document:
`a: {t: 1} & match($.a, {t: 1}, {y: 2})` is an error, as each call is
whose argument names the call's own place. Rows `oc0` on of
`test/spec/def-path.tsv` hold both engines to it.

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The document with its paths read as names from the schema alone,
from its own tree, which is what the error class is judged on, each
recursive name's body with its calls made (`Decls.callsMade`). -/
def Decls.withPathsS (ds : Decls) (S : Val) : Decls × Val :=
  let rs := ds.roundsS S
  ((ds.withPathsFrom S rs.1 rs.2).1.callsMade, (ds.withPathsFrom S rs.1 rs.2).2)
```

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The document with its paths read as names from the data too, from
the tree the data reads in, which is what the other classes are judged
on, each recursive name's body with its calls made. -/
def Decls.withPaths (ds : Decls) (S : Val) (j : Data) : Decls × Val :=
  let rs := ds.roundsD S j
  ((ds.withPathsFrom S rs.1 rs.2).1.callsMade, (ds.withPathsFrom S rs.1 rs.2).2)
```

The verdict of a document whose paths are absolute is then the verdict
of step 14 on the document with its paths read as names:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The verdict of a document whose paths are absolute, its declarations
`ds` and schema `S` as the schema alone reads them and `ds'` and `S'` as
the data does. It is an `error` where a path of `S` does not resolve in
the schema's own tree, or where the document is an error with its paths
read from the schema alone: a name declared nowhere, a cycle, a `nil` in
the schema. Otherwise the paths of `S'` read from the data too, and the
document is `invalid` where that reading is dead or an error, since the
data made it so, and `valid` or `incomplete` as that reading is. -/
def VetA (m : Mode) (ds : Decls) (S : Val) (ds' : Decls) (S' : Val) (j : Data) : Verdict → Prop
  | .error => ¬ ds.Resolves S ∨ Vet m (ds.withPathsS S).1 (ds.withPathsS S).2 j .error
  | .invalid =>
    ds.Resolves S ∧ ¬ Vet m (ds.withPathsS S).1 (ds.withPathsS S).2 j .error ∧
      (Vet m (ds'.withPaths S' j).1 (ds'.withPaths S' j).2 j .invalid ∨
        Vet m (ds'.withPaths S' j).1 (ds'.withPaths S' j).2 j .error)
  | v =>
    ds.Resolves S ∧ ¬ Vet m (ds.withPathsS S).1 (ds.withPathsS S).2 j .error ∧
      Vet m (ds'.withPaths S' j).1 (ds'.withPaths S' j).2 j v
```

A path that starts with dots is relative. Its first dot names the map
or list that holds it, and each further dot climbs one step, so in
`z: {x: 1, y: {w: ..x}}` the path `..x` reads `z`'s `x`, and in
`a: [1, .0]` the path `.0` reads `a`'s first element. Both
engines read such a path where it's written, so the definition makes
each absolute where it stands before anything else reads the document.
A map's member stands one key down and a list's element one index down,
as step 29 places a key:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The term standing at `pos`, each relative path it writes made
absolute where it stands, its dots climbing as many steps: a map's
member stands one key below the map and a list's element one index
below, as `resolveD` places a key. A path that climbs past the top stays
as written, and resolves nowhere. A spread that is a path stands where
its members do (`plBare`). A `filter`'s condition stands where the
member it tries lands, one step below the filter, a step no written
path names (`.up 0`): a path that climbs out of the member names the
same place for every member, and one that stays inside it keeps the
step and names nothing, as both ports read it. A link's template
stands where it lands, at the link's target (`Seg.lands`, ruling 50).
Any other spread and a template keep theirs as written, since each
stands at a position the written document doesn't name. -/
def Val.placed (pos : List Seg) : Val → Val
  | .path (.up n :: p) =>
    match climb pos n (unmarkSteps p) with
    | some q => .path q
    | none => .path (.up n :: p)
  | .addr a => .addr (a.landedAt pos)
  | .len c => .len (c.placed pos)
  | .map fs spread closed => .map (plFields pos fs) (plBare pos spread) closed
  | .list items spread closed => .list (plElems pos 0 items) (plBare pos spread) closed
```

An address a source's `$` path captures, `path($.a)` or a relation's,
is placed the same way: it becomes the global address of its node where
the source lands, a template's member naming its own
(`Addr.landedAt`, ruling 35), and a relative address keeps its spelling.

The definition places a body at its name's own place, a first step of
its own (`Seg.own`) that no path the schema writes takes, as both
engines hold a body apart from the document. A copy is a destination
too (ruling 26): each use of a name whose body writes a relative path
reads a copy of the body placed where the use stands, and so does each
path reference to a place whose terms read their own place, in the
schema and in a body at its own place alike. Each copy is declared
under a name of its own (`useName`, `Decls.copies`), and each meets what
the data writes at the place it copies (`dataLit`). A use of a
recursive name reads as a copy only where something reaches it
(`Decls.reachesAt`), as the next paragraphs show. Data a call reads is
no copy, by ruling 93: a generator's, a fold's or a `filter`'s source,
the list `sort`, `pick` and `join` read, and a `match`'s scrutinee read
their target where it stands, and ruling 101 reads a `match`'s pattern
so too. `Val.atUses` and `Val.usesAt` leave them out of the copies,
for the calls `Fn.readsData` names:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
def Fn.readsData : Fn → Bool
  | .each | .pack | .apply | .emit | .sum | .least | .greatest | .sort | .pick | .join | .at => true
  | _ => false
```

So with `src: {w: 1, a: {v: ..w}}` and `c: {w: 2, d: each($.src.a, _)}`,
`c.d` is `[1]`, as both engines read it, where the copy `d: $.src.a` is
`{v: 2}`. Rows dx0 to dx89 hold the definition and both engines to it.
A `key()` in such a target reads there too. The definition reads a
path at one of these positions as a second name of its own (`dataName`,
by `Val.dataRefs`), and `Decls.ofPaths` declares that name as the term
with its keys read where the path lands (`Decls.dataBody`). So with
`src: {a: {n: key()}}`, `each($.src.a, _)` is `["a"]`, where the copy
`c: $.src.a` is `{n: "c"}`. Rows dk0 on hold both engines to it.

Such data reads as the output has it. A path to a name reads as the
name's value with its marks cleared (`Decls.env`), so `l: $.m` copies a
member `m` hides, as both engines do. Data a call reads leaves that
member out instead, as the output does (`Val.dataTop`) and as both
engines do, so with `m: {a: "keep", b: hide("SECRET")}`,
`join($.m, "-")` is `"keep"`. Each member kept keeps its own marked
fields, so with `m: {a: {n: hide("p"), v: 1}}`,
`pack($.m, _, at(_, n))` keys the child as `"p"`, and the child, a copy
of the member, still leaves `n` out:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
def Decls.envData (ds : Decls) (n : String) : Option Val :=
  match ds.bodies n with
  | [] => none
  | v :: vs => some (vs.foldl .meet v).unident.dataTop
```

Rows gh0 on of [`test/spec/def-gaps.tsv`](../test/spec/def-gaps.tsv)
hold the definition and both engines to it, for `each`, `filter`,
`join`, `pack`, `sum` and `pick`, and rows mk0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) to the marked
fields a member keeps.

The placing itself, the schema's and each body's:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.placed (ds : Decls) (S : Val) (oj : Option Data := none) : Decls × Val :=
  let rn := ds.relNames S
  let rt := ds.copyTargets S (ds.copyNames S)
  let cp : List Seg → String → Bool := fun p n => rn.contains n && (!ds.recursiveB n || ds.reachesAt S oj p)
  let dl : List Seg → Option Val := fun p => oj.bind fun j => dataLit j (ds.writtenAt S p)
  let own (n : String) : List Seg := [.own n]
  let sub := ds.tmplCopy S (fun n => rn.contains n && !ds.recursiveB n) rt dl (ds.length + S.size + ds.bodiesSize + 1)
  let T := if ds.writesRel S then S.inlined sub false none [] else S
  let dt : Decls := if ds.writesRel S then ds.map (fun d => (d.1, d.2.inlined sub false none (own d.1))) else ds
  (dt.map (fun d => (d.1, (d.2.atUses cp rt dl (own d.1)).placedBody (own d.1))) ++
      dt.copies T cp rt dl (ds.length + S.size + ds.bodiesSize + (oj.map fun j => j.term.size).getD 0 + 1)
        (T.usesAt cp rt [] ++ dt.flatMap fun d => d.2.usesAt cp rt (own d.1)) ++
      (S.bares []).map fun p => (bareName, .path p),
    (T.atUses cp rt dl []).placedT [])
```

So with `%T = {v: ..x}`, `x: 1` and `a: {x: 2, b: %T}`, `a.b.v` reads
`a.x`, 2, whichever order the document writes them in, while the body
at its own place reads `$.x`, where it must stand too. Both engines
read a use so, in evaluation and in `vet`, and a body that's itself a
relative path, `%T = .x`, at each use too.

A path reference's copy holds what the document writes at its place,
as `Decls.written` reads it: through meets, maps and lists, a name's
bodies and each path reference on the way. A place is one a reference
copies where the schema holds it through its members, not only through
a template (`Decls.writes`), and one of those terms holds, beneath its
top, a relative path, a use of such a name, or a path reference to
such a place, or uses at its top a name whose bodies do:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.relTarget (ds : Decls) (S : Val) (rs : List String) (ck : Bool) : ℕ → List Seg → Bool
  | 0, _ => false
  | k + 1, p =>
    match ds.written S p with
    | [] => false
    | ws => ds.writes S p && ws.any fun w =>
        ((if ck then w.membersTop else w.underTop).any fun b => b.holdsRel || b.refs.any rs.contains ||
          b.paths.any fun q => !relPath q && ds.relTarget S rs false k q) ||
        w.topRefs.any fun n => ds.deepName S rs ck k n

/-- Whether a name's bodies read their own place beneath their top, as
`Decls.relTarget` asks of a place, a name used at a body's top read the
same way, within `k` turns. -/
def Decls.deepName (ds : Decls) (S : Val) (rs : List String) (ck : Bool) : ℕ → String → Bool
  | 0, _ => false
  | k + 1, n =>
    (ds.filter (·.1 == n)).any fun d =>
      ((if ck then d.2.membersTop else d.2.underTop).any fun b => b.holdsRel || b.refs.any rs.contains ||
        b.paths.any fun q => !relPath q && ds.relTarget S rs false k q) ||
      d.2.topRefs.any fun m => ds.deepName S rs ck k m
end
```

The top of a term is what a place computes its own value by: a call or
an operation, alone or met with others, with its operands. `Val.tops`
gives the terms that stand there, and what they hold beneath is what a
copy reads again:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.underTop (v : Val) : List Val :=
  v.tops.flatMap fun
    | .map fs spread _ => fs.map (·.2.2) ++ spread.toList
    | .list items spread _ => items ++ spread.toList
    | .or arms => arms.map (·.2)
    | .pref _ x => [x]
    | .call .pref args => args
    | .call .super args => args
    | _ => []
```

So with `n: 10`, `x: {n: 1, m: .n + 1}` and `y: $.x.m`, the place `x.m`
reads its own place at its top alone, and it's no copy: `y` reads its
value, 2, where `x.m` stands, as it reads a place that's itself a
relative path. A fold reads so too, `t: sum(.l)`, and a generator over
a sibling. `m: {k: ..n + 1}` holds its operation in a member, so
`y: $.x.m` is a copy and `y.k` is 11, and a path copies a default,
`m: *(.n + 1)`, as well. Both engines answer the same in whichever
order the document writes the path and its target: each waits while
the top of the target holds a call it has still to make.

A check places nothing, so a path in the argument of a bound or of a
size, or in the count of a `nof` or a `contains`, asks less. It makes a
copy only where a member of a map or an element of a list reads its own
place, since the check takes those with the value. `ck` marks such a
path:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.membersTop (v : Val) : List Val :=
  v.tops.flatMap fun
    | .map fs _ _ => fs.map (·.2.2)
    | .list items _ _ => items
    | _ => []
```

So over `r: {e: 8 | neq(.b), b: integer}`, `s: {c: integer & min($.r.e)}`
reads `r.e` where it stands and waits for its value. With the data
`{r: {b: 3, e: 5}, s: {c: 5}}` the document is `valid`. Rows from `wg0`
on of [`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold all
three to it.

The names whose bodies read their own place come with the places, since
each leads to the other: a name whose body writes a relative path, uses
such a name, or holds a path reference to such a place:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.relNames (ds : Decls) (S : Val) : List String :=
  if ds.writesRel S then
    (List.range ds.length).foldl
      (fun rs _ => (ds.filter fun d => d.2.holdsRel || d.2.refs.any rs.contains ||
          d.2.paths.any fun q => !relPath q && ds.relTarget S rs false (S.size + 1) q).map (·.1)) []
  else []
```

So `%T = $.a.b` used at `c: {x: 3, d: %T}` reads `c.d.v` as 3 too, and
the body's own copy, at `$.%T`, reads `..x` as `$.x`, which must name
something. A use inside a body reads where it stands at the body's own
place as well. With `%T = {u: %U}` and `%U = {w: ..x}`, the use at
`$.%T.u` reads `$.%T.x`, which `%T` doesn't hold, so the document is an
`error`, as both engines read it in either order.

A template stands at no written position: each instance stands at a
member the template doesn't name. So a use a template holds can't read
a copy placed ahead of time. The template holds what the use copies
instead, as written, and each instance reads its relative paths where
it stands, as it reads the template's own:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.tmplCopy (ds : Decls) (S : Val) (rn : String → Bool) (rt : Bool → List Seg → Bool)
    (dl : List Seg → Option Val) : ℕ → Bool → List Seg → Use → Option Val
  | 0 => fun _ _ _ => none
  | k + 1 => fun ck pos u =>
    let copied : Bool :=
      match u with
      | .name n => rn n
      | .place p => fixedPath p && rt ck p && !p.isPrefixOf pos
    let data : Option Val :=
      match u with
      | .name _ => none
      | .place p => dl p
    if copied && !(ds.useBodies S u).any (·.hasMark .type) then
      (meetAll ((ds.useBodies S u).map (fun b => b.inlined (ds.tmplCopy S rn rt dl k) true (some false) pos) ++
        data.toList)).map fun v => v.unident.unmark
    else none
```

So with `src: {w: 1, a: {v: ..w}}`, the template of
`d: each([1], {w: 5, x: $.src.a})` reads as `{w: 5, x: {v: ..w}}`, and
each instance's `x.v` reads its own `w`, 5. With no `w` in the template
the path names nothing at the instance and the document is an `error`,
as the plain copy `d: {x: $.src.a}` is. `Val.inlined` writes the copies
out in the template of an `each`, of a `pack` and of a spread, and in a
`filter`'s condition, and it leaves a use of a definition as written,
since a definition's copy is an instance. The copy comes without the
marks of what it copies, as any reference's does, so a hidden place
shows in the instance. Both engines read a `key()`
the same way: over `src: {a: {n: key()}}`, `each([1], {v: $.src.a.n})`
gives `[{v: "0"}]`, the instance's key. Rows ti0 and tk0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold the
definition and both engines to it.

A use of such a name that isn't recursive reads as a copy wherever it
stands (`Decls.copyNames`). A recursive name's copies would never end,
so a use of one reads as a copy only where the data writes at its
place, or the document writes something there besides the use itself,
through its members and the names that aren't recursive:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.reachesAt (ds : Decls) (S : Val) (oj : Option Data) (p : List Seg) : Bool :=
  (oj.bind fun j => j.at p).isSome ||
    (Decls.landingAt (ds.filter fun (d : String × Val) => !ds.recursiveB d.1) S false (ds.landBudget S p)
      [(S, [], p)]).any fun t => !(t.unride.alias?.any ds.recursiveB)
```

With `%T = {x: integer, y: .x, b?: %T}` and `a: %T`, data that writes
`a.b` makes the use there a copy, so `a.b.y` reads `a.b.x`: `"b": {"x":
2, "y": 2}` under `a` is valid and `"b": {"x": 2, "y": 1}` is invalid,
as both engines' `vet` reads them. Below the last level the data or the
schema writes, the use reads the body at its own place, where no member
stands. The schema reaches a level too, so
`a: {x: 1, b: {x: 2}} & %T` generates `a.b.y` as 2. Both engines'
evaluation reads every level below the first at the body's own place,
which #765 tracks.

A reference that stands inside its own place, `b?: $.a` within `a`, is
a recursion, and reads as it's written. A copy meets the data at each
place the reading is for: the place the reference names, and
each place a path reference on the way names, with what's left of the
path, so with `a: $.f` the copy of `$.a.b` meets the data at `a.b` and
at `f.b`. A copy inside a copy meets the data at the place it names
too: with `a: {b: {e: $.f.g}}` and `c: {d: $.a.b}`, the copy at `c.d.e`
meets what the data writes at `f.g`. The classes of the verdict other
than `error` read the declarations with the data met in, the copies
among them, and the `error` class reads those of the schema alone.

So with `a: {x: 2, b: {v: ..x}}` and `c: {x: 3, d: $.a.b}`, `c.d.v`
reads `c.x`, 3, in either order. What the data writes at `a.b` is part
of what the document writes there, since `vet` against data asks what
evaluating the two together asks, so data that sets `a.b.v` to 2 meets
the copy's 3, and `vet` refuses it. The output evaluation generates,
whose `a.b.v` is 2, fails `vet` against its own document for that
reason. Both engines read so in either order. A place that holds a
spread whose template reads its member's place is such a place too, and
its copy holds the template as written, read at the copy's own members:
with `a: {x: 2, b: {k: {}, &: {v: ...x}}}` and `c: {x: 3, d: $.a.b}`,
`c.d.k.v` reads `c.x`, 3, in both engines.

A copy makes a call or an operation over a relative path again where
it stands, so with `a: {x: "p", b: {v: upper(..x)}}` and
`c: {x: "q", d: $.a.b}`, `c.d.v` is `"Q"`. A path reads through a place
that's itself a relative path: with `a: {c: 1, d: .c}`, `e: $.a.d` is
1, the value `a.d` reads, where a name whose body is such a path reads
it again at each use. A copy stands at its reference's own place
whatever the target's depth, so `c: $.a.b.k` beside
`a: {b: {k: {v: ..x}, x: 5}}` reads `..x` as `$.x`.

At its own place, `%T = {y: .x}` reads `$.%T.x`. No root holds a body's own place, so
a path there reads in the normal form of the name's bodies, met, as
both engines read a body there:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.bodyAt (ds : Decls) : List Seg → Option Val
  | .own n :: p =>
    match ds.filter (fun d => d.1 == n) with
    | [] => none
    | bs => ds.pathAt (normaliseD ds (ds.readU (bs.foldl (fun acc d => .meet acc d.2) .any))) p
  | _ => none
```

So `%T = {x: 1, y: .x}` reads the body's own `x`, used or not, while
`%T = {y: .x}` reads a member the body lacks, and the path is an error,
and `..x` in the same body climbs to the document's own `x`. A path
there that reads through another path, `.x.k` with `x: $.a`, reads the
place a later round holds (`Decls.bodyRoots`), so it reads `$.a`'s `k`
as both engines do. Only a path from a name's own place reads the
body's place:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def ownPath : List Seg → Bool
  | .own _ :: _ => true
  | _ => false
```

A quoted `"%T"` is a key, which a map reads as text, so no path the
schema writes starts at a body's own place. The schema's `$."%T".y`
names nothing, as in both engines, and so does `$."%T".x` beside a
body's own `.x`, which reads the body's `x` all the same. The schema's spreads
stay as written (`Val.placedT`), since a
spread reads its relative paths at each member it holds, and a spread
that's itself a relative path also reads where it's written, at the
place `Val.bares` collects: step 38 comes to both, and to a generator's
template, which reads its relative paths at each member of its output.
A `filter`'s condition stands where the member it tries lands, as step
29 says of `key()`, and no written path names that step. So a relative
path that climbs out of the member names the same place for every
member: in `a: {lim: 2, l: [1, 2, 3], f: filter(.l, ..lim)}` the
condition reads `a`'s `lim`, and `f` is `[2]`. A path that stays inside
the member names nothing. Both engines try a condition on each member
and keep the members it admits, so a condition that names nothing
refuses each member rather than making the document an error, and the
definition forgives every reference in a condition as it forgives the
one at the top of `maybe`. Rows from j60 on of
`test/spec/def-path.tsv` hold a body's paths to its own members and a
path the schema writes to one, and rows from fc0 on these readings,
each in the three modes of `vet`, and both engines answer every one as
the definition does. Once it
reads in the sources a document
loads, which step 39 comes to, the verdict of a document with paths
prepares it: it
declares the relation kind, which step 37 comes to, places the
document, hides the sources its moves read, which step 35 comes to,
meets its links' templates into their targets, which step 36 comes to,
and reads its spreads at each member, which step 38 comes to:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- The verdict of a document with paths whose sources are read in: the
document prepared (`Decls.prepared`), the relation kind declared, its
relative paths placed, the sources its moves read hidden, its links'
templates met into their targets and its spreads read at each member,
the verdict of the document whose paths are absolute. The error class
reads a spread at the members the schema's own tree holds, and the
others at those of the tree the data reads in, so that a member the
data alone supplies makes the document `invalid`, never an `error`. -/
def VetL (m : Mode) (ds : Decls) (S : Val) (j : Data) (v : Verdict) : Prop :=
  VetA m (ds.preparedS S).1 (ds.preparedS S).2 (ds.preparedD S j).1 (ds.preparedD S j).2 j v
```

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- `vetL` computes `VetL` on every document whose bodies and schema
read no pattern and no format. -/
theorem vetL_iff {m : Mode} {ds : Decls} {S : Val} {j : Data} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) (v : Verdict) : vetL m ds S j = v ↔ VetL m ds S j v :=
  have h : Decls.ReadableDoc (ds.preparedD S j) := Decls.labelled_checkableA
    ⟨Decls.prepared_bodies_checkableA Decls.linkReader_readable (rootsD_readable j) hb hS,
      Decls.prepared_checkableA Decls.linkReader_readable (rootsD_readable j) hb hS⟩
  vetA_iff (ds := (ds.preparedS S).1) (S := (ds.preparedS S).2) (ds' := (ds.preparedD S j).1)
    (S' := (ds.preparedD S j).2) h.1 h.2 v
```

Ruling 49 has a selection whose scrutinee the schema leaves open wait
for the data. In `x: {kind: string, v: match(.kind, "a", 1, "b", 2)}`
the data's `kind` picks the arm, `"c"` is `invalid`, and with no
`kind` the document is `incomplete`. The schema's own reading keeps the
selection waiting, a term the checker can't read. The `error` class
reads only the names, the alias-cycle rule and the schema's form,
though, so the verdict needs only the reading with the data to be one
the checker reads (`vetA_iff_data`, `vetP_iff_readsD`):

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
theorem vet_error_iff {m : Mode} {ds : Decls} {S : Val} {j : Data} :
    vet m ds S j = .error ↔ Vet m ds S j .error := by
```

A recursive position, `then?: $.schema.Step` inside `Step`, is a name
that refers to itself through a key, a residual that expands against
the data as far as the data goes, exactly as a recursive alias does. A
document that refers only to itself through its paths, `{a: $.b, b: $.a}`,
breaks the alias-cycle rule and is an `error`.

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x: $.y, y: integer}`. -/
abbrev refDoc (y : Val) : Val := .map [("x", false, .path [.key "y"]), ("y", false, y)] none false
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `$.y` is declared as what the document holds at `y`: under
`{"x": 1, "y": 1}` that is `integer & 1`, and the document is valid. -/
example : vetP {} [] (refDoc .integer) (.map [("x", .integer 1), ("y", .integer 1)]) = .valid := by decide +kernel
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- Under `{"x": 1, "y": 2}` it is `2`, which `x: 1` refuses. -/
example : vetP {} [] (refDoc .integer) (.map [("x", .integer 1), ("y", .integer 2)]) = .invalid := by decide +kernel
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x: $.y, y: any}` admits `{"x": {"a": 1, "b": 2}, "y": {"b": 2, "a": 1}}`:
the two maps have the same members. -/
example : vetP {} [] (refDoc .any)
    (.map [("x", .map [("a", .integer 1), ("b", .integer 2)]), ("y", .map [("b", .integer 2), ("a", .integer 1)])]) =
      .valid := by decide +kernel
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- A path to nothing is an error: `{x: $.z, y: integer}`. -/
example : vetP {} [] (.map [("x", false, .path [.key "z"]), ("y", false, .integer)] none false)
    (.map [("x", .integer 1), ("y", .integer 1)]) = .error := by decide +kernel
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- A document that reads only by its own paths is an error: `{a: $.b, b: $.a}`. -/
example : vetP {} [] (.map [("a", false, .path [.key "b"]), ("b", false, .path [.key "a"])] none false)
    (.map [("a", .integer 1), ("b", .integer 1)]) = .error := by decide +kernel
```

The alias-cycle rule reads names, and what a root holds declares each
name, so a cycle in one arm of a choice can pass it unseen. In
`x: {t: {k: {}}} & (pack($.x.t, {v: 1}) | {z: 1})` the `pack` reads what
it makes, and the roots drop that arm and keep the other. No data
completes the arm, though, so ruling 139 has the document an `error`,
whichever arm the data takes. The definition asks for such a cycle of the
document as it's written, before any data. It lists the places the
document writes, with what stands at each and the arms that lead to it
(`Decls.places`), and asks what each place needs before it's known:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- What a place needs before it's known, each need beside the arms it
stands in: what it needs of each term on the way to it
(`Decls.readsAbove`), and what each term at the place itself reads, in
the arms where something stands at the place read (`Decls.standsAt`). A
generator reads its source in any arm. -/
def Decls.needs (ds : Decls) (W : Under) (S : Val) (T : Places) (p : List Seg) : List (Arms × List Seg) :=
  let n := ds.depth S
  ((ds.way W S T p).flatMap fun (here, rest, t) =>
    let on (q : List Seg) : List Arms := if t.made then [[]] else (ds.standsAt W S T n [] [([], q)]).eraseDups
    t.took.taking (if rest.isEmpty then ds.readsF W t.took n on here t.via t.v
      else ds.readsAbove W on n here rest t)).eraseDups
```

A path needs the place it names, and a call what it reads. The terms at
the places around a place count too, since `x.a` waits for those at `x`.
A path to a place where nothing stands names nothing, so it needs
nothing: `n: $.n.a | 3` is 3. A `match` needs the result it takes where
it stands, so one in a generator's template can close a cycle at one
member and none at the next (`Decls.readAt`). The document holds a cycle
where a place needs itself, by a way that takes one arm of each choice:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- Whether one of the readings `rs` leads back to `a` within `n` places,
one arm taken of each choice, `t` what each place needs. -/
def leadsBack (t : List (List Seg × List (Arms × List Seg))) (a : List Seg) : ℕ → List (Arms × List Seg) → Bool
  | 0, _ => false
  | n + 1, rs => rs.any (·.2 == a) ||
      leadsBack t a n (Arms.fewest (rs ++ rs.flatMap fun r => r.1.taking ((t.lookup r.2).getD [])))
```

`Arms.taking` keeps the needs whose arms agree with those already taken,
and `Arms.fewest` drops one that takes more arms than another does on the
way to the same place, since the other leads wherever it does.

Write `arm.aontu`:

<!-- test: scenario arm -->
<!-- test: file arm.aontu -->
```aontu
x: { a:$.y }|{ z:1 }
y: $.x.a
```

and `arm-data.aontu`, which takes the other arm:

<!-- test: file arm-data.aontu -->
```aontu
x: z: 1
```

and vet it:

<!-- test: run -->
```sh
$ aontu vet arm.aontu arm-data.aontu
verdict: error

$.x.a: path_cycle [reference]
  [aontu/path_cycle]: Cannot resolve value at path $.x.a
  schema: arm.aontu:1:8 ($.y)
$ echo $?
4
```

No data takes two arms of one choice, so
`x: {a: $.x.b, b: 1} | {a: 1, b: $.x.a}` holds no cycle and is `valid`.

A spread lands on the members the schema writes at its place, and one in
a result of a `match` lands there too. In
`x: match($.k, 2, {q: {}, &: {b: $.y}}, {q: {b: 1}})` beside
`y: $.x.q.b`, the first result's spread gives `q` the member `b: $.y`,
as if the result wrote it, so ruling 165 has the schema an `error`
whatever the data takes. The roots read that spread only once the data
takes the result, so the places have to say what it puts there:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.standsIn (ds : Decls) (W : Under) (T : Places) (n : ℕ) (here : List Seg) (ts : List Standing)
    (s : Seg) : List Standing :=
  let on (t : Standing) : List (Arms × Seg × Bool) := (ds.keysF W T n [] none here t).filter (·.2.1 == s)
  let ws := ((ds.given W here none ts ((ts.filter fun t => !t.waits).flatMap on)).map (·.1)).eraseDups
  ts.flatMap fun t =>
    let put (as : Arms) (i : ℕ) (v : Val) : Standing :=
      { t with took := as, made := false, led := false, pos := i :: t.pos, v, whole := none }
    let sp (v : Option Val) : List Standing :=
      if t.waits then []
      else v.toList.flatMap fun v => (ws.filter t.took.agree).map fun as => put (t.took ++ as).eraseDups 0 v
    match t.v with
    | .map fs v _ => (((fs.filter fun f => Seg.key f.1 == s).zipIdx 1).map fun f => put t.took f.2 f.1.2.2) ++ sp v
    | .list items v _ => ((ds.elementsAt W here t.took items).filter (·.1.contains s)).map (fun e => put t.took 1 e.2) ++ sp v
    | .call f [c, v] =>
      if f == .each || f == .pack then ((on t).map (·.1)).eraseDups.map fun as => put as 0 (ds.landsAt W here as f c v s n) else []
    | _ => []
```

Each member comes with the arms of the term that writes it, `keysF` for
a generator's, so the spread and the member can stand in results of two
`match`es, where some data takes both. `Decls.given` keeps those that
are there: no absent one for a spread, nor a hidden one for a generator.

A path to such a `match` brings its spread along. With
`x: $.w & {q: {}}` and `w: match($.k, 2, {&: {b: $.y}}, {})`, the spread
lands on `q` where `x` reads it, so `Decls.withLed` puts what a path
leads to beside what else stands at its place. Rows `we0` on hold the
ways a path, a name, or a copy can lead there.

A member that only the data writes can close a cycle too, through a
template that lands on it: `x: {&: {a: .a}}` stands until the data gives
`x` a member. That's the data's fault, so the definition asks the
document and the data together (`Decls.cyclicD`), and the verdict is
`invalid`. A spread in a result the data hasn't taken waits there
(`Standing.waits`), and so does one that would meet only such a result's
member. Rows `ac0` and `wd0` on of `test/spec/def-path.tsv` hold the
definition and both engines to each of these.

The seventh generated fragment,
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv), runs documents
with paths in the three modes, a path into a list, through an alias,
against a default, a spread of a path, a recursive position and its
cycles among them.

Write `refs.aontu`:

<!-- test: scenario refs -->
<!-- test: file refs.aontu -->
```aontu
x: $.y
y: integer & 1
```

and run it:

<!-- test: run -->
```sh
$ aontu -c refs.aontu
{"x":1,"y":1}
```

`x` holds what the whole value holds at `y`. Two maps are one value
whatever order their members come in. Write `members.aontu`:

<!-- test: scenario members -->
<!-- test: file members.aontu -->
```aontu
x: $.y & { a:1 b:2 }
y: { b:2 a:1 }
```

and run it:

<!-- test: run -->
```sh
$ aontu -c members.aontu
{"x":{"a":1,"b":2},"y":{"a":1,"b":2}}
```

`x` meets the map at `y` with a map listing the same members in the
other order, and the meet gives one value back.

A path can name a place that holds it, and then it reads through a
key, as `then?` does: `c?: $.a.b` inside `a.b`. The data written at
`a.b` is part of what `$.a.b` names, so each level of `c` holds a copy
of it, and the recursion unfolds only where the data reaches. Write
`inplace.aontu`:

<!-- test: scenario inplace -->
<!-- test: file inplace.aontu -->
```aontu
a: b: c?: $.a.b
```

and `inplace-data.aontu`:

<!-- test: file inplace-data.aontu -->
```aontu
a: b: c: {}
```

and vet the data against it:

<!-- test: run -->
```sh
$ aontu vet inplace.aontu inplace-data.aontu
verdict: incomplete

$.a.b.c.c: recursion_unexpanded [incomplete]
  [aontu/recursion_unexpanded]: Cannot recurse value at path $.a.b.c.c
  schema: inplace.aontu:1:11 ($.a.b)
$ echo $?
3
```

The data writes `c` at `a.b`, so the copy at `a.b.c` holds a `c` too,
and no data stands at `a.b.c.c` to unfold it against. Under
`--partial` the same data is `valid`. These are rows p144 to p146 of
the fragment.

### Definitions that name each other

Two places can name each other. Here a node's `up` is a `D`, and a `D`
is an `N` whose `k` is `"d"`. Write `order.aontu`:

<!-- test: scenario order -->
<!-- test: file order.aontu -->
```aontu
s: hide({ N: { k:"d"|"f" up?:$.s.D } D:$.s.N & { k:"d" } })
doc: $.s.N
```

`$.s.D` reaches `$.s.N`, which reaches `$.s.D`, so each is a name that
refers to itself through the other. Both are recursive
(`Decls.recursiveB`), and a use of either is a residual that unfolds
where the data reaches, as `then?` does. Write `order-data.aontu`:

<!-- test: file order-data.aontu -->
```aontu
doc: { k:"f" up:k:"d" }
```

and `order-breach.aontu`, whose `up` isn't a `D`:

<!-- test: file order-breach.aontu -->
```aontu
doc: { k:"f" up:k:"f" }
```

Now vet each:

<!-- test: run -->
```sh
$ aontu vet order.aontu order-data.aontu
verdict: valid
$ echo $?
0
$ aontu vet order.aontu order-breach.aontu
verdict: invalid

$.doc.up.k: scalar_value [conflict]
  [aontu/scalar_value]: Cannot unify values at path $.doc.up.k
  data: order-breach.aontu:1:19 ("f")
  schema: order.aontu:1:18 ("d")
$ echo $?
1
```

The block writes `N` before `D`, and the use comes after both. None of
that belongs to what the document means.
[`spec/Aontu/Reorder.lean`](../spec/Aontu/Reorder.lean) says what one
value written in two orders is, `Val.Reordered`: a map's members, a
meet's two sides and a disjunction's arms in any order, at any depth.
Two such terms judge every datum alike:

<!-- test: quote spec/Aontu/Reorder.lean -->
```lean
theorem Val.Reordered.judge {v w : Val} (h : v.Reordered w) :
    ∀ (env : Env) (root : Data) (b : Bool) (j : Data),
      Judge env root b v j ↔ Judge env root b w j := by
```

That's about what a document admits. A verdict is a reading of a
document too, and the same demand holds it:

<!-- test: quote spec/Aontu/Reorder.lean -->
```lean
def OrderIndependent {α : Type} (read : Decls → Val → Data → α) : Prop :=
  ∀ (ds ds' : Decls) (S S' : Val) (j : Data),
    ds.Perm ds' → S.Reordered S' → read ds S j = read ds' S' j
```

Write `use-first.aontu`, the same document with the use first:

<!-- test: file use-first.aontu -->
```aontu
doc: $.s.N
s: hide({ N: { k:"d"|"f" up?:$.s.D } D:$.s.N & { k:"d" } })
```

and vet the same data:

<!-- test: run -->
```sh
$ aontu vet use-first.aontu order-data.aontu
verdict: valid
$ echo $?
0
```

The breach is `invalid` at `$.doc.up.k` here too. For this document in
three orders, `D` first, `N` first and the use first, the definition
proves the verdicts alike:

<!-- test: quote spec/Oracle/PathsRefs.lean -->
```lean
theorem order_verdicts_agree : ∀ i, i < 3 → ∀ k, k < 3 → orderVerdict i k = orderVerdict 0 k
```

Rows od0 to od26 of the path fragment hold the three orders in the
three modes. Rows mp0 on hold more definitions that reach each other by
path: a required member with an optional way back, which is
`incomplete` until the data reaches it, a ring of three, a list's
elements, and a relation whose template is a subtype of the type that
declares it. Both engines answer every one as the definition does.

## 10. The order, and the meet

`spec/Aontu/Order.lean` orders terms by what they admit:

<!-- test: quote spec/Aontu/Order.lean -->
```lean
/-- Every value `a` admits, `b` admits, each taken whole. -/
def Le (env : Env) (a b : Val) : Prop := ∀ j, Instance env a j → Instance env b j

notation:50 a:51 " ⊑[" env "] " b:51 => Le env a b
```

`∀ j` reads as *for every value `j`* and `→` as *implies*, so
`a ⊑[env] b` says every instance of `a` is an instance of `b`. Three
theorems make `&` the [meet](unification.md) of that order, its
greatest lower bound:

<!-- test: quote spec/Aontu/Order.lean -->
```lean
theorem meet_le_left (env : Env) (a b : Val) : .meet a b ⊑[env] a := by
  intro _ ⟨hw, h⟩; cases h with | meet h _ => exact ⟨hw, h⟩

theorem meet_le_right (env : Env) (a b : Val) : .meet a b ⊑[env] b := by
  intro _ ⟨hw, h⟩; cases h with | meet _ h => exact ⟨hw, h⟩

theorem le_meet {env : Env} {a b c : Val} (ha : c ⊑[env] a) (hb : c ⊑[env] b) :
    c ⊑[env] .meet a b :=
  fun j h => ⟨h.1, .meet (ha j h).2 (hb j h).2⟩
```

The first two put `a & b` below each side, and `le_meet` puts anything
below both sides below `a & b`. The first proof is the whole argument:
only the `meet` rule admits an instance of `a & b`, and its first
premise is that `a` admits it.

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `integer` is above `integer & min(3)`. -/
example : .meet .integer (.min (.num (.integer (.of 3)))) ⊑[.empty] .integer := meet_le_left _ _ _

/-- `integer & min(3)` is not above `integer`: `2` is the instance that
shows it. -/
example : ¬ (.integer ⊑[.empty] .meet .integer (.min (.num (.integer (.of 3))))) := by
  intro h
  cases (h (.integer 2) ⟨by decide, .integer⟩).2 with
  | meet _ h => cases h with | min h => exact absurd h (by decide)
```

`aontu subsume` answers this question, the general document first.
Write `wide.aontu`:

<!-- test: scenario order -->
<!-- test: file wide.aontu -->
```aontu
v: integer
```

and `narrow.aontu`:

<!-- test: file narrow.aontu -->
```aontu
v: integer & min(3)
```

Now ask both ways:

<!-- test: run -->
```sh
$ aontu subsume wide.aontu narrow.aontu
verdict: subsumes
$ aontu subsume narrow.aontu wide.aontu
verdict: does_not_subsume

$.v: compat_narrowed [compat]
  the general residual constrains a domain the specific value is not in
  expected: integer&min(3)
  actual:   integer
  general: narrow.aontu:1:14 (integer&min(3))
  specific: wide.aontu:1:4 (integer)
$ echo $?
1
```

`compat_narrowed` is the engine's way of saying what the second example
proves: `integer` admits a value, such as `2`, that `integer & min(3)`
refuses.

### The meet, computed

The three theorems say what `a & b` admits and nothing about its
shape, and the engines give a shape back: `{x: 1} & {y: 2}` comes back
as `{x: 1, y: 2}`, and `(min(5) & max(3)) | 1` as `1`.
`spec/Aontu/Meet.lean` computes that shape too, one step at a time,
with `rec` the meet of the smaller terms and `lm` the meet of a literal
with a term:

<!-- test: quote spec/Aontu/Meet.lean -->
```lean
def meetStep (lm : Scalar → Val → Val) (rec : Val → Val → Val) (a b : Val) : Val :=
  match a, b with
  | .nil, b => if b.isVoid then b else .nil
  | a, .nil => if a.isVoid then a else .nil
  | .absent, b => absentOr (rec .any b)
  | a, .absent => absentOr (rec a .any)
  | .nothing, b => nothingOr b
  | a, .nothing => nothingOr a
  | .meet a₁ a₂, b => rec a₁ (rec a₂ b)
  | a, .meet b₁ b₂ => meetRight rec a b₁ b₂
  | .ride k v r, b => rideLeft rec k v r b
  | a, .ride k v r => rideRight rec a k v r
  | .link v t, b => .link (rec v b) t
  | a, .link v t => .link (rec a v) t
  | .or arms, b => meetNodes rec (.or arms) b
  | a, .or arms => meetNodes rec a (.or arms)
  | .pref r x, b => if (rec .any x).dead then rec x.super.failedOf b else meetNodes rec (.pref r x) b
  | a, .pref r y => if (rec .any y).dead then rec a y.super.failedOf else meetNodes rec a (.pref r y)
  | .map fs₁ s₁ c₁, .map fs₂ s₂ c₂ => meetMap rec fs₁ s₁ c₁ fs₂ s₂ c₂
  | .any, .map fs s c => meetMap rec [] none false fs s c
  | .map fs s c, .any => meetMap rec fs s c [] none false
  | .list is₁ s₁ c₁, .list is₂ s₂ c₂ => meetList rec is₁ s₁ c₁ is₂ s₂ c₂
  | .any, .list items s c => meetList rec [] none false items s c
  | .list items s c, .any => meetList rec items s c [] none false
  | a, b => meetBase lm a b
```

Read each row as *these two shapes meet in this one*. `nil` is the
zero: it admits nothing, so nor does any meet with it. A `nil` the
document writes is `Val.void`, `nil` inside the rider `void`, and the
`nil` a conflict makes yields to it, so a written `nil` takes in even a
conflict, as ruling 54 reads it. Absence, step
33's, is the unit, but met with `any` it stays absence. `nothing`,
step 20's atom over an argument outside its domain, stays itself met
with `any` and is `nil` met with anything else. A meet on either
side is met one side at a time, and on the right `meetRight` tries each
atom against each other once: `a` meets `b₁`, and where the two had
nothing to say to each other, such as `min(1)` and `max(9)`, `a` meets
`b₂` instead, and the pair is never taken up in another association,
which the two rows would otherwise do without end. It checks whether a
pair stayed as written with `Val.beq`, under which every term reads
alike itself (`Val.beq_refl`), `map`, `list` and `_` among them. A
rider of step 19 carries the meet of its value, so its record rides the
result, by `rideLeft` and `rideRight`. A
disjunction meets a peer arm by arm,
the side whose preference ranks stronger outermost (`meetNodes`), so
that `*integer & **1` and `**1 & *integer` both default to `1`, the
weaker default filling in under the stronger one. Where the two sides
lead with one rank, `nodeTie` meets each side's defaults with the
other's, ahead of the arms that keep one side's default alone, so an arm
that wasn't a default stays one: `(*1 | 2) & *integer` defaults to `1`
either way round. `mkOr` keeps the
arms that are live: an arm that admits nothing on
its face, such as `min(5) & max(3)` once computed to `nil`, drops, and
a disjunction with no live arm is `nil`. `mkOrF` then folds the
defaults: where the rank rule picks two or more arms of one rank, it
meets them into one arm of that rank, so `*1 & *integer` has the one
default `1`, and keeps the arms it stands for at rank 0, so that the
disjunction admits what it did. Where the meet admits nothing, as for
`*1 & *7`, the arms stay, and two defaults of one rank that disagree
are a clash, an error.

Both engines meet ranks this way. Write `layers.aontu`:

<!-- test: scenario layers -->
<!-- test: file layers.aontu -->
```aontu
x: *1 & **7
y: *1 & **7 & neq(1)
```

and run it:

<!-- test: run -->
```sh
$ aontu -c layers.aontu
{"x":*1|**7|integer,"y":**7|integer&neq(1)}
$ aontu layers.aontu
{
  "x": 1,
  "y": 7
}
```

`*1 & **7` keeps both layers, and where `neq(1)` overrides the stronger
default the weaker one comes back.

A path inside a preference's value reads where the preference holds the
value, as a path in an arm does, and the parent arm lifts the value as
read on its own. Write `lone.aontu`:

<!-- test: scenario lone -->
<!-- test: file lone.aontu -->
```aontu
x: *{ a:1 b:.a }
```

then `lone-over.aontu`, which overrides the default:

<!-- test: file lone-over.aontu -->
```aontu
x: { a:2 b:3 }
```

and `lone-bad.aontu`, which the parent arm refuses:

<!-- test: file lone-bad.aontu -->
```aontu
x: { a:2 b:"s" }
```

and run them:

<!-- test: run -->
```sh
$ aontu lone.aontu
{
  "x": {
    "a": 1,
    "b": 1
  }
}
$ aontu vet lone.aontu lone-over.aontu
verdict: valid
$ aontu vet lone.aontu lone-bad.aontu
verdict: invalid

$.x: empty [conflict]
  [aontu/empty]: Cannot unify values at path $.x
  data: lone-bad.aontu:1:4 ({"a":2,"b":"s"})
  schema: lone.aontu:1:4 (*{"a":1,"b":1})
$ echo $?
1
```

`b` reads the default's own `a`, so the default is `{a: 1, b: 1}`, and
the parent arm is `{a: integer, b: integer}`: it takes `{a: 2, b: 3}`
and refuses `"s"`.

A default that reaches a disjunction as an arm stands as the arm,
at its rank and with no parent type, whichever way it got there, as
ruling 89 reads it. Write `arm.aontu`:

<!-- test: scenario arm -->
<!-- test: file arm.aontu -->
```aontu
defaults: level: *"info"
level: $.defaults.level|"debug"
```

then `arm-other.aontu`, a level neither arm names:

<!-- test: file arm-other.aontu -->
```aontu
level: "other"
```

and run them:

<!-- test: run -->
```sh
$ aontu arm.aontu
{
  "defaults": {
    "level": "info"
  },
  "level": "info"
}
$ aontu vet arm.aontu arm-other.aontu
verdict: invalid

$.level: empty [conflict]
  [aontu/empty]: Cannot unify values at path $.level
  data: arm-other.aontu:1:8 ("other")
  schema: arm.aontu:2:8 (*"info"|"debug")
$.level: pref_not_instance [compat]
  the default "info" is not an instance of any remaining alternative of *"info"|"debug"
  schema: arm.aontu:1:19 ("info")
$ echo $?
1
```

`defaults.level` alone takes any string, since `*"info"` alone is
`"info" | string`. Read into `level` it brings the one arm `*"info"`,
so `level` admits `"info"` and `"debug"` and nothing wider. A `pref()`
call, a name, `copy`, `move`, a rider, a `match`'s result and a meet
that leaves the default standing all reach an arm the same way, and a
star written on such an arm adds to the default's rank, so `*(*1)` is
`**1`. Both engines read an arm that hasn't settled before the
disjunction meets another term, so the answer never turns on when the
arm settles.

The meet marks the parent type, so that a later reader can tell it from
an arm the document wrote:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
/-- A lone preference's parent type, marked. `*x` alone is
`x | super(x)`, and the mark tells that second arm from one a document
writes: it admits what it admitted, and a disjunction that takes the
preference as an arm leaves it out (ruling 89). -/
abbrev Val.parentOf (t : Val) : Val := .ride .parent t []
```

The mark is a rider, so the arm admits what the type admits and every
theorem of this step stands. Met with a plain term it stays on what the
type narrows to, and it gives way to a disjunction or a preference:

<!-- test: quote spec/Aontu/Meet.lean -->
```lean
/-- A rider's value met with a term on its right: the rider carries the
meet of its own value, as an annotation rides what its value becomes.
The mark of a parent type (`Val.parentOf`) stays on what the type
narrows to, but gives way to a disjunction or a preference, whose arms
the document wrote: `*1 & (1 | 2)` is `*1 | 2`, where `*1 & integer`
is still `*1` alone. -/
def rideLeft (rec : Val → Val → Val) (k : Rider) (v : Val) (r : Record) (b : Val) : Val :=
  if k == .parent && b.holdsNode then rec v b else .ride k (rec v b) r
```

`mkOr` reads the mark through where no arm prefers any longer, by
`unparentArms`: in `*1 & min(2)` the default dies, and the parent
type `integer & min(2)` stands as any arm does. A disjunction then
reads each of its arms once the document's selections stand:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- The arms a lone preference in normal form stands as where it is an
arm of a disjunction: its own arms that prefer, the riders and links
around it carried onto each, where every other arm it has is the parent
type the meet marked (`Val.parentOf`); none for any other term. A
disjunction a document writes has arms with no such mark, and a
preference whose default a meet refused has no arm that prefers, so
neither reads this way. -/
def Val.loneArms : Val → Option (List (ℕ × Val))
  | .or arms =>
    if arms.any (fun p => p.1 != 0) && arms.all (fun p => p.1 != 0 || p.2.isParent) then
      some (arms.filter fun p => p.1 != 0)
    else none
  | .ride k v r => v.loneArms.map fun arms => arms.map fun p => (p.1, .ride k p.2 r)
  | .link v t => v.loneArms.map fun arms => arms.map fun p => (p.1, .link p.2 t)
  | _ => none
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- An arm as a disjunction holds it once read (ruling 89). An arm that
reads as a lone preference, whichever way it got there, a `pref()`, a
name, a path's copy, a call's result or a meet that leaves the
preference standing, is the arm of its rank with no parent type, as a
written `*x` arm is: the disjunction admits what its arms say and no
more. What it reads as is its normal form (`Val.loneArms`), and a rank
the arm is written with adds to the preference's own, as stars count.
Any other arm stands as written, a list it reads as held to its own
length (`Decls.ownLengths`, ruling 114). -/
def Decls.armStands (ds : Decls) (r : ℕ) (a : Val) : List (ℕ × Val) :=
  if a.mayPrefer then
    match (normaliseD ds a).loneArms with
    | some arms => arms.map fun p => (r + p.1, p.2)
    | none => [(r, ds.ownLengths a)]
  else [(r, ds.ownLengths a)]
```

An arm that reads as a list keeps to its own length too, which is
ruling 114. The reader seals a list literal written in an arm. A list
that reaches the arm by a name, a path, `open()` or `copy()` isn't
sealed, so `Decls.ownLengths` meets the arm with the lengths its
normal form holds:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.ownLengths (ds : Decls) (a : Val) : Val :=
  if a.unfixed then
    match (normaliseD ds a).lengths with
    | .any => a
    | w => .meet a w
  else a
```

With `%P = [integer]`, `x: %P | string` refuses `[1, 2]`, as
`x: [integer] | string` does, and `x: %P` alone still takes it. A
pattern of `match` and the condition of `filter` read through
`Decls.ownLengths` as well. Rows ol0 and om0 on of
`test/spec/def-path.tsv` hold these, and both engines answer every one
as the definition does.

What a document writes stays. A path to `*1 | number` brings both
arms, `*1 & (1 | 2 | 3)` is `*1 | 2 | 3`, and `super()` of a default is
its parent type. A `move`'s value is a default too, and both engines
make the move whichever arm holds it, so the disjunction carries the
moves of such an arm on every arm, which `Decls.armMoves` reads: in
`a: 1` beside `b: move($.a) | 2`, data that gives `b` as `2` still
moves `a` away. Rows ar0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to the definition, beside the `vet-arm-*` rows of
[`test/spec/vet.tsv`](../test/spec/vet.tsv).

A preference alone is
`x | super(x)`, as step 12 reads it, so `*8080 & min(1024)` is
`*8080 | (integer & min(1024))`. Two maps merge key by key in
`meetMap`: a key both declare holds the meet of the two values and is
optional only where both say so; a key one side declares alone is met
with the other side's spread; and where the other side is sealed the
key cannot appear, so an optional one drops and a required one holds
`nil`. Two lists merge position by position in `meetList`, and a side
sealed without a spread fixes the length. `any` is the unit of each
container, and what remains, two scalars or constraints, is
`meetBase`: a literal met with a term that admits it is the literal,
and with one that refuses it `nil`, which is `lm`'s to decide, so that
under the declarations of step 8 the checker of step 17 decides it,
names and all; two kinds meet in the lower; two references to one name
are that name; two atoms that can share no value, by their domains or
because their bounds enclose nothing, meet in `nil`; and anything else
stays as written.

A theorem admits the function into the definition:

<!-- test: quote spec/Aontu/Meet.lean -->
```lean
/-- The meet admits what both of its sides admit, which is what admits
`meet` into the definition. -/
theorem admits_meet {env : Env} {root : Data} (a b : Val) (j : Data) :
    Admits env root (meet a b) j ↔ Admits env root a j ∧ Admits env root b j :=
  admits_meetF _ a b j
```

So whatever shape `meet` computes, it admits exactly what the three
theorems settle. The shape is for generation to read, which a later
step states, and admission never depends on it. The proof is by
induction on the budget of steps, one case for each row of `meetStep`,
and the two containers' rows are the long ones.

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x: 1} & {y: 2}` is `{x: 1, y: 2}`. -/
example : meet (.map [("x", false, .lit (.num (.integer (.of 1))))] none false)
    (.map [("y", false, .lit (.num (.integer (.of 2))))] none false) =
    .map [("x", false, .lit (.num (.integer (.of 1)))), ("y", false, .lit (.num (.integer (.of 2))))]
      none false := rfl

/-- `(min(5) & max(3)) | 1` is `1`: the first arm admits nothing, so it
drops. -/
example : meet (.or [(0, .meet (.min (.num (.integer (.of 5)))) (.max (.num (.integer (.of 3))))),
    (0, .lit (.num (.integer (.of 1))))]) .any = .or [(0, .lit (.num (.integer (.of 1))))] := rfl

/-- `*8080 & min(1024)` is `*8080 | (integer & min(1024))`: the preference
widens to its parent type, and each arm meets the bound. The second arm
carries the mark of a parent type (`Val.parentOf`), which admits what
the arm admits and tells it from an arm the document writes. -/
example : meet (.pref 1 (.lit (.num (.integer (.of 8080))))) (.min (.num (.integer (.of 1024)))) =
    .or [(1, .lit (.num (.integer (.of 8080)))),
      (0, (Val.meet .integer (.min (.num (.integer (.of 1024))))).parentOf)] := rfl

/-- `close([1, 2]) & [&: integer]` is `close([1, 2])`: the seal fixes the
length, and each position takes the spread. -/
example : meet (.list [.lit (.num (.integer (.of 1))), .lit (.num (.integer (.of 2)))] none true)
    (.list [] (some .integer) false) =
    .list [.lit (.num (.integer (.of 1))), .lit (.num (.integer (.of 2)))] none true := rfl

/-- `min(5) & max(3)` is `nil`, and so is `min("b") & max("a")`: no value
lies in either interval. -/
example : meet (.min (.num (.integer (.of 5)))) (.max (.num (.integer (.of 3)))) = .nil ∧
    meet (.min (.str "b")) (.max (.str "a")) = .nil := ⟨rfl, rfl⟩

/-- `string & (string & empty())` is `string`: the lower of the two kinds. -/
example : meet .string .anyString = .string := rfl

/-- The computed meet admits what the written one admits, `admits_meet`:
`*8080 & min(1024)`, computed, still admits `2048` and refuses `80`. -/
example : Instance .empty (meet (.pref 1 (.lit (.num (.integer (.of 8080)))))
      (.min (.num (.integer (.of 1024))))) (.integer 2048) ∧
    ¬ Instance .empty (meet (.pref 1 (.lit (.num (.integer (.of 8080)))))
      (.min (.num (.integer (.of 1024))))) (.integer 80) :=
  ⟨⟨by decide, (admits_meet _ _ _).mpr ⟨.prefSuper .integer, .min (by decide)⟩⟩,
    fun ⟨_, h⟩ => by
      cases ((admits_meet _ _ _).mp h).2 with
      | min h => exact absurd h (by decide)⟩
```

Write `meets.aontu`:

<!-- test: scenario meet -->
<!-- test: file meets.aontu -->
```aontu
a: { x:1 } & { y:2 }
b: (min(5) & max(3))|1
c: *8080 & min(1024)
e: { &: { x: *1 } } & { k:y:2 }
```

and run it:

<!-- test: run -->
```sh
$ aontu -c meets.aontu
{"a":{"x":1,"y":2},"b":1,"c":*8080,"e":{&:{"x":*1},"k":{"x":*1,"y":2}}}
```

Each key comes back as the meet computes it: `b` as `1`, its dead arm
dropped, and `e` with the spread's default `{x: *1}` met into `k`. The
engines keep `c` as written, `*8080`, where the definition writes its
two arms out; both single out `8080`, as step 12's `port` says. A meet
that is `nil` outright, such as `min(5) & max(3)` alone, comes back as
an error, a schema with no value, of the kind step 15 shows.

### The table, and the profiles

The reference's table of subsumption rules, "Rules, by value former",
is a set of theorems in `spec/Aontu/Subsume.lean`, each a fact of the
order. Two kinds are below each other only when they are one kind:

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem leaf_le_leaf_iff (l m : Leaf) : l.kind ⊑[env] m.kind ↔ l = m := by
```

A disjunction on the specific side is below a value exactly when every
arm is, which is the table's "every specific alternative must be
admitted":

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem or_le_iff {arms : List (ℕ × Val)} {b : Val} :
    .or arms ⊑[env] b ↔ ∀ r a, (r, a) ∈ arms → a ⊑[env] b := by
```

And one row the table overstates. `string` does not cover every
pattern, since a pattern may match `""`, which `string` refuses:

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem re_not_le_string {p : String} (h : host.pattern p "") : ¬ (.re p ⊑[env] .string) := by
```

`aontu subsume` answers under one of three profiles, and each is a
contract on the order. `values` is `Le`. `defaults` asks more: at every
position where the specific side declares a default, the general side
must declare one that singles out the same value. A preference declares
a default, and so does a disjunction with a preferred arm. A rider,
which step 19 comes to, declares what its value declares:

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
def Val.declaresDefault : Val → Bool
  | .pref _ _ => true
  | .or arms => (pickRank arms).isSome
  | .ride _ v _ => v.declaresDefault
  | .link v _ => v.declaresDefault
  | _ => false
```

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
def DefaultsLe (env : Env) (a b : Val) : Prop :=
  a ⊑[env] b ∧
    ∀ (p : List Seg) (wa wb : Val), (normalise a).at p = some wa → wa.declaresDefault = true →
      (normalise b).at p = some wb →
      ∀ (root j : Data), Output env root wa j → wb.declaresDefault = true ∧ Output env root wb j
```

`*2 | number` and `*1 | number` admit the same numbers, so the first
is below the second in the order, and `defaults` tells them apart,
since the first singles out `2` where the second singles out `1`:

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
theorem defaults_sees_the_default :
```

Wrapping the first in a rider changes nothing: `meta(*2 | number, {})`
isn't below `*1 | number` under `defaults` either.

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
theorem defaults_sees_through_riders :
```

A literal singles out its own value, and declares no default, so
`defaults` asks nothing more of the general side. `integer` over `1`
holds under `defaults` as it does under `values`, which is how the
reference defines an effective default and how both ports answer:

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
theorem DefaultsLe.of_lit {s : Scalar} {b : Val} (h : .lit s ⊑[env] b) :
    DefaultsLe env (.lit s) b := by
```

`gen` asks that, and that the marks agree at every position both sides
have, a container's spread among them, since a mark, `type()` or
`hide()`, decides what the output holds, as step 13 shows:

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
def MarksAgree (a b : Val) : Prop :=
  ∀ (p : List MarkSeg) (wa wb : Val), (normalise a).atM p = some wa → (normalise b).atM p = some wb →
    wa.hasMark .type = wb.hasMark .type ∧ wa.hasMark .hide = wb.hasMark .hide
```

So `hide(integer)` and `integer` are below each other in the order and
not under `gen`, which `hide_not_genLe` proves, and
`hide_spread_not_genLe` proves the same of a field of two maps' spread
templates. A mark around a whole template the reading drops, as step 13
shows, so `{&: hide(integer)}` and `{&: integer}` read alike under `gen`.

The order has rows of its own, `test/spec/def-subsume.tsv`: every pair
of fifty-eight values, the general first, with the answers the `values`
contract allows. `leDecF` decides the order with its proof where the
scalars and the connectives decide it, so its answer is the
definition's own, and an instance that one value admits and the other
refuses refutes it:

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem not_le_of_witness {s g : Val} {j : Data} (hs : s.Checkable) (hg : g.Checkable)
    (hj : j.WellFormed) (h1 : check s j = true) (h2 : check g j = false) : ¬ s ⊑[env] g := by
```

A pair neither decides has no row, and since an engine may answer
`undecided` anywhere, a row allows it beside the answer the definition
gives.

The definition decides the other two profiles position by position.
`defaultsAt` decides what `defaults` asks at one position, reading each
side's output through `output_iff`:

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
def defaultsAt (a b : Val) : Bool :=
  !a.declaresDefault ||
    (decide (normalise a).Checkable &&
      match output a with
      | some j => b.declaresDefault && decide (normalise b).Checkable && decide (output b = some j)
      | none => true)
```

`defaultsBelow` asks it at every position both sides have, the keys and
the indexes `Val.at` reads. Where `leDecF` proves the order and the
walk fails nowhere, `defaultsLe_of_walk` proves `DefaultsLe`, and one
position where it fails refutes it. `marksAt` and `marksBelow` do the
same for the marks, a spread included, for `gen`. Their rows are f0 on
under `defaults` and w0 on under `gen`, and both engines answer them as
the contracts allow. Under `defaults` each engine walks a list by
position as it walks a map by key, so `[number]` over `[*1 | number]`
doesn't subsume: position 0 of the specific side declares a default
and the general side's declares none.

The containers follow the members. A map on the general side is above
a map on the specific side when each key it declares, the specific side
declares too, with a value below it and required where the general
side requires it; a sealed general side asks the specific side to be
sealed and to declare no key it does not:

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem map_le {fsg fss : List (String × Bool × Val)} {sps : Option Val} {cs cg : Bool}
    (hk : ∀ k og vg, (k, og, vg) ∈ fsg →
      ∃ os vs, (k, os, vs) ∈ fss ∧ vs ⊑[env] vg ∧ (og = false → os = false))
    (hc : cg = true → cs = true ∧ ∀ k os vs, (k, os, vs) ∈ fss → ∃ og vg, (k, og, vg) ∈ fsg) :
    .map fss sps cs ⊑[env] .map fsg none cg := by
```

The members are judged under the root of the whole document, and
`Le` speaks of instances, each its own root, so the proof rests on
`judge_root` in `spec/Aontu/Admits.lean`: no rule reads the root, and
a judgement under one root is a judgement under any. `list_le` does the
same for lists, position by position, and `leDecF` decides both.

A spread on the general side holds every member the specific side can
have. So the specific side's declared values must each be below it,
and its other members must be covered: refused by a seal, or held by
its own spread, which must itself be below the general one. A specific
side that is open with no spread admits any member, so it is below only
a spread that admits any. Neither spread may read the key, step 19's
`key(0)`, since a spread that does is another term under each key, and
`leDecF` proves no such pair:

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem map_le_spread {fsg fss : List (String × Bool × Val)} {sps : Option Val} {sg : Val}
    {cs cg : Bool}
    (hk : ∀ k og vg, (k, og, vg) ∈ fsg →
      ∃ os vs, (k, os, vs) ∈ fss ∧ vs ⊑[env] vg ∧ (og = false → os = false))
    (hc : cg = true → cs = true ∧ ∀ k os vs, (k, os, vs) ∈ fss → ∃ og vg, (k, og, vg) ∈ fsg)
    (hv : ∀ k os vs, (k, os, vs) ∈ fss → vs ⊑[env] sg)
    (ho : cs = true ∨ ∃ ss, sps = some ss ∧ ss ⊑[env] sg)
    (hkg : sg.keyed = false) (hks : ∀ ss, sps = some ss → ss.keyed = false) :
    .map fss sps cs ⊑[env] .map fsg (some sg) cg := by
```

Its rows found a false negative in both engines: `{&: integer}` is
above `close({"x": integer})`, whose only instances are maps holding
one integer under `x`, and both engines answered `does_not_subsume`,
comparing the sealed side's missing spread as `any`, until #384 moved
them.

The constraints have a table of their own in the reference, and its
rows are theorems too: an interval is below another that contains it,
`neq` of fewer values is above `neq` of more, `len` follows its count,
and a concrete number is below exactly the bounds that admit it:

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem min_le_min_iff (n m : Number) : .min (.num n) ⊑[env] .min (.num m) ↔ m.le n := by
```

`mulof(a)` is below `mulof(b)` where `a` is itself a multiple of
`b`, since every multiple of `a` is then one of `b`:

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem mulof_le_mulof {a b : Number} (hb : b.Positive) (hab : a.multipleOf b) :
    .mulof a ⊑[env] .mulof b := by
```

A whole number is a multiple of one, so `integer` is below `mulof(d)`
wherever one is a multiple of `d`, `mulof(1)` and `mulof(0.5)` among
them, and `biginteger` with it:

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem integer_le_mulof {d : Number} (hd : d.Positive) (h : (d.shown.2 : ℤ) % d.shown.1 = 0) :
    .integer ⊑[env] .mulof d := by
```

`leDecF` reads these rows, and a pattern below one written alike, as a
format and a grammar are. A `match` reads the order by it too,
as step 16 shows, so a row added here is an arm a `match` can take
before the data comes.

## 11. Two declarations of one key

When a document declares one key twice, the engine merges the two
declarations into one. A theorem states that the merge loses nothing
and adds nothing:

<!-- test: quote spec/Aontu/Order.lean -->
```lean
theorem merge_exact (env : Env) (root : Data) (k : String) (o₁ o₂ : Bool) (v₁ v₂ : Val)
    (j : Data) :
    Admits env root (.map [(k, o₁ && o₂, .meet v₁ v₂)] none false) j ↔
      Admits env root (.meet (.map [(k, o₁, v₁)] none false) (.map [(k, o₂, v₂)] none false))
        j := by
```

The merged key is optional only where both declarations say so
(`o₁ && o₂`), and its term is the meet of the two.

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x?: integer} & {x: integer}` refuses `{}`: the key is required. -/
example : ¬ Instance .empty
    (.meet (.map [("x", true, .integer)] none false) (.map [("x", false, .integer)] none false))
    (.map []) := by
```

Write `merge.aontu`:

<!-- test: scenario merge -->
<!-- test: file merge.aontu -->
```aontu
v: { x?:integer } & { x:integer }
```

and run it:

<!-- test: run -->
```sh
$ aontu -c merge.aontu
{"v":{"x":integer}}
```

One side makes `x` optional and the other required, and the required
one wins: `-c` writes the merged key with no `?`.

## 12. Disjunction and preference

`a | b` admits what either arm admits, and `*x` marks a default:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
  | or (arms : List (ℕ × Val))              -- `a | *b | **c`: each arm with its rank, `0` for none
  | pref (r : ℕ) (x : Val)                  -- `*x` alone, which is `x | super(x)`; `**x` has rank 2
```

An arm carries a rank: `0` for an arm written plainly, `1` for one
written `*a`, `2` for `**a`. The rank picks the output, which step 13
reads, and admission ignores it:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A disjunction admits what any arm admits, whatever the arm's
  rank: a rank picks the output, which is no part of admission. It
  refuses what every arm refuses. -/
  | or {arms : List (ℕ × Val)} {r : ℕ} {a : Val} {j : Data} :
      (r, a) ∈ arms → Judge env root true a j → Judge env root true (.or arms) j
  | orNone {arms : List (ℕ × Val)} {j : Data} :
      (∀ r a, (r, a) ∈ arms → Judge env root false a j) → Judge env root false (.or arms) j
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `1 | 2`, as a term: two arms, neither preferred. -/
abbrev oneOrTwo : Val := .or [(0, .lit (.num (.integer (.of 1)))), (0, .lit (.num (.integer (.of 2))))]

/-- `1 | 2` admits `2`, by its second arm. -/
example : Instance .empty oneOrTwo (.integer 2) := ⟨by decide, .or (r := 0) (by simp [Integer.of]) .num⟩

/-- `1 | 2` refuses `3`. -/
example : ¬ Instance .empty oneOrTwo (.integer 3) :=
  fun ⟨_, h⟩ => absurd ((check_iff (checkable_or₂ .lit .lit) _).mpr h) (by decide)

/-- `*1 | 2`: the first arm preferred, which admission ignores. -/
abbrev prefOneOrTwo : Val := .or [(1, .lit (.num (.integer (.of 1)))), (0, .lit (.num (.integer (.of 2))))]

/-- `*1 | 2` admits `2`, and refuses `3`: a preferred arm admits its own
value, as any arm does. -/
example : Instance .empty prefOneOrTwo (.integer 2) ∧ ¬ Instance .empty prefOneOrTwo (.integer 3) :=
  ⟨⟨by decide, .or (r := 0) (by simp [Integer.of]) .num⟩,
    fun ⟨_, h⟩ => absurd ((check_iff (checkable_or₂ .lit .lit) _).mpr h) (by decide)⟩
```

`abbrev` names a term for the examples that follow. Write
`choice.aontu`:

<!-- test: scenario choice -->
<!-- test: file choice.aontu -->
```aontu
enum: ("a"|"b"|"c") & "b"
kind: (integer|string) & "a"
override: (*1|integer) & 3
```

and run it:

<!-- test: run -->
```sh
$ aontu -c choice.aontu
{"enum":"b","kind":"a","override":3}
```

Each meet selects the arm that admits the value. At `override`, `3` is
no `1`, and the `integer` arm admits it. A value no arm admits is
refused. Write `choice-schema.aontu`:

<!-- test: file choice-schema.aontu -->
```aontu
v: *1|2
```

and `choice-data.aontu`:

<!-- test: file choice-data.aontu -->
```aontu
v: 3
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet choice-schema.aontu choice-data.aontu
verdict: invalid

$.v: empty [conflict]
  [aontu/empty]: Cannot unify values at path $.v
  data: choice-data.aontu:1:4 (3)
  schema: choice-schema.aontu:1:4 (*1|2)
$.v: pref_not_instance [compat]
  the default 1 is not an instance of any remaining alternative of *1|2
  schema: choice-schema.aontu:1:5 (1)
$ echo $?
1
```

The first finding is the refusal: no arm is left. The second is a note
on the default, which admission doesn't read.

### How a disjunction reads its arms

The language reads `|` and `*` by position, and the reader carries the
reading into the terms:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
/-! The language reads `|` and `*` by position, and the reader, not a
rule, carries the reading into the terms: an arm of a disjunction, and
the value of a `*` alone, which is a disjunction too, reads every list
literal beneath it as its own length, a sealed list, and `*x` as an arm
reads as the arm `x` of rank one. So `*1 | 2` is
`or [(1, lit 1), (0, lit 2)]`, and `*[1]` is `pref 1 (list [lit 1] none true)`.
A pattern of `match` and the condition of `filter` read a list literal
so too (ruling 103), since each asks which value it is, as an arm does:
`match(v, [], a, b)` is `select v [(list [] none true, a)] (some b)`. -/
```

A list is sealed by its third field, which `close()` sets too, and a
sealed list without a spread has its positions' length:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A list: each of its positions is present and holds its value;
  later elements are allowed, but in a sealed list without a spread,
  whose length is its positions'; the spread holds every element, read
  under the element's position as a string (`namedItems`). It refuses a
  value that is no list, and a list that breaks any one of those. -/
  | list {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data} :
      items.length ≤ xs.length →
      (closed = true → spread = none → xs.length = items.length) →
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `[integer] | [string]`: the arms sealed, as a disjunction reads a list. -/
abbrev listArms : Val := .or [(0, .list [.integer] none true), (0, .list [.string] none true)]
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `[integer] | [string]` admits `[1]`… -/
example : Instance .empty listArms (.list [.integer 1]) :=
  ⟨by decide, (check_iff listArms_checkable _).mp (by decide)⟩

/-- …and refuses `[1, 2]`: neither arm has a second position. -/
example : ¬ Instance .empty listArms (.list [.integer 1, .integer 2]) :=
  fun ⟨_, h⟩ => absurd ((check_iff listArms_checkable _).mpr h) (by decide)

/-- A sealed list without a spread has its positions' length:
`close([integer])` refuses `[1, 2]`. -/
example : ¬ Instance .empty (.list [.integer] none true) (.list [.integer 1, .integer 2]) := by
  rintro ⟨-, h⟩
  cases h with
  | list _ hseal _ _ => exact absurd (hseal rfl rfl) (by decide)
```

So `[integer]` alone admits `[1 2]`, open past its one position, as
step 6 showed, and the same list as an arm admits one element and no
more. Write `arm-schema.aontu`:

<!-- test: file arm-schema.aontu -->
```aontu
v: [integer]|[string]
```

and `arm-data.aontu`:

<!-- test: file arm-data.aontu -->
```aontu
v: [1 2]
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet arm-schema.aontu arm-data.aontu
verdict: invalid

$.v: empty [conflict]
  [aontu/empty]: Cannot unify values at path $.v
  data: arm-data.aontu:1:4 ([1,2])
  schema: arm-schema.aontu:1:4 ([integer]|[string])
$ echo $?
1
```

The same reading makes an arm `*x` the value `x` and nothing wider.
Alone, `*x` also admits what the parent type of `x` admits, as the
next section shows. As an arm it doesn't, so `*{b: 1} | "z"` refuses
`{b: 2}`: neither arm admits it. Write `pref-arm-schema.aontu`:

<!-- test: file pref-arm-schema.aontu -->
```aontu
v: *{ b:1 }|"z"
```

and `pref-arm-data.aontu`:

<!-- test: file pref-arm-data.aontu -->
```aontu
v: b: 2
```

Both engines refuse the data, and say that the default is no instance
of an arm that remains:

<!-- test: run -->
```sh
$ aontu vet pref-arm-schema.aontu pref-arm-data.aontu
verdict: invalid

$.v: empty [conflict]
  [aontu/empty]: Cannot unify values at path $.v
  data: pref-arm-data.aontu:1:4 ({"b":2})
  schema: pref-arm-schema.aontu:1:4 (*{"b":1}|"z")
$.v: pref_not_instance [compat]
  the default {"b":1} is not an instance of any remaining alternative of *{"b":1}|"z"
  schema: pref-arm-schema.aontu:1:5 ({"b":1})
$ echo $?
1
```

An arm whose value is a path reads the same way. In
`x: (*$.a | "a") & 3` beside `a: 1` the arm is `1`, and neither arm
admits `3`, wherever `a` stands in the document. Both engines hold a
disjunction back from a peer until they have read each default arm's
own value, so the answer doesn't turn on the order of the statements,
and `vet` refuses `{"x": 3}` against `a: 1` beside `x: *$.a | "a"`. Rows
from `pref-arm-late-path-refuses-what-no-arm-admits` on of
`test/spec/pref.tsv` hold them to it.

### A preference alone

`*x` outside a disjunction is a default its type can override: it
admits what `x` admits, and what the parent type of `x` admits:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A preference alone admits its value, and what its value's parent
  type admits: `*1` admits `2`, and refuses `1.5` and `"a"`, which
  both refuse. -/
  | pref {r : ℕ} {x : Val} {j : Data} : Judge env root true x j → Judge env root true (.pref r x) j
  | prefSuper {r : ℕ} {x : Val} {j : Data} :
      Judge env root true x.super j → Judge env root true (.pref r x) j
  | prefNone {r : ℕ} {x : Val} {j : Data} :
      Judge env root false x j → Judge env root false x.super j → Judge env root false (.pref r x) j
```

`super` is a function on terms, in `spec/Aontu/Syntax.lean`: a
scalar's kind, a kind's parent, a container of its members' parents,
and a constraint's domain. Its first cases:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
/-- The immediate parent type. A meet that holds a kind has that kind
for its parent, as `integer & min(3)` is a constraint on integers; a
meet of two kinds has the lower kind's parent; any other meet lifts
each side. A reference lifts as itself, a residual the engines keep
symbolic too. A rider is left behind, but the one around a written
`nil` (`Val.void`), whose parent is no value either, the one a `move` makes
(`Rider.move`), so that each arm a moved preference reads as carries
it, and `open(v)`'s, so that the parent stays open where `v` is. -/
def Val.super : Val → Val
  | .integer | .float | .biginteger | .bigdecimal => .number
  | .number | .string | .anyString | .boolean | .mapKind | .listKind | .pathKind | .typedKind _
  | .any | .absent | .nothing => .any
  | .nil => .nil
  | .lit (.num x) => x.leaf.kind
  | .lit (.str s) => if s = "" then .anyString else .string
  | .lit (.bool _) => .boolean
  | .lit .null => .lit .null
  | .lit (.typed t _) => .typedKind t
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- The parent type of `1` is `integer`, of `integer` is `number`, and of
`{x: 1}` is `{x: integer}`. -/
example : Val.super (.lit (.num (.integer (.of 1)))) = .integer ∧ Val.super .integer = .number ∧
    Val.super (.map [("x", false, .lit (.num (.integer (.of 1))))] none false) =
      .map [("x", false, .integer)] none false :=
  ⟨rfl, rfl, rfl⟩

/-- The parent type of `integer & min(3)` is `integer`, the kind the
constraint holds. -/
example : Val.super (.meet .integer (.min (.num (.integer (.of 3))))) = .integer := rfl

/-- `*1` admits `1`, and `2`, which its parent type `integer` admits… -/
example : Instance .empty (.pref 1 (.lit (.num (.integer (.of 1))))) (.integer 1) ∧
    Instance .empty (.pref 1 (.lit (.num (.integer (.of 1))))) (.integer 2) :=
  ⟨⟨by decide, .pref .num⟩, ⟨by decide, .prefSuper .integer⟩⟩

/-- …and refuses the float `1.5`, which `integer` refuses. -/
example : ¬ Instance .empty (.pref 1 (.lit (.num (.integer (.of 1))))) (.num (.float (.dyadic 3 (-1)))) :=
  fun ⟨_, h⟩ => absurd ((check_iff (.pref .lit) _).mpr h) (by decide)
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `*8080 & min(1024)` admits `2048`, and refuses `80`: the preference
widens to `integer`, and the bound still holds. -/
example : Instance .empty port (.integer 2048) ∧ ¬ Instance .empty port (.integer 80) :=
  ⟨⟨by decide, .meet (.prefSuper .integer) (.min (by decide))⟩,
    fun ⟨_, h⟩ => absurd ((check_iff (.meet (.pref .lit) .min) _).mpr h) (by decide)⟩
```

Write `pref.aontu`:

<!-- test: scenario pref -->
<!-- test: file pref.aontu -->
```aontu
default: *1
override: *1 & 2
list: *[1] & [2]
port: *8080 & min(1024) & 2048
```

and run it:

<!-- test: run -->
```sh
$ aontu -c pref.aontu
{"default":*1,"list":[2],"override":2,"port":2048}
```

`-c` keeps the default at `default`, a claim about the value when
nothing else arrives, and the three overrides stand: `2` is an integer,
`[2]` a one-element list of integers, and `2048` an integer of at least
`1024`. A float is no integer. Write `pref-schema.aontu`:

<!-- test: file pref-schema.aontu -->
```aontu
v: *1
```

and `pref-data.aontu`:

<!-- test: file pref-data.aontu -->
```aontu
v: 1.5
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet pref-schema.aontu pref-data.aontu
verdict: invalid

$.v: empty [conflict]
  [aontu/empty]: Cannot unify values at path $.v
  data: pref-data.aontu:1:4 (1.5)
  schema: pref-schema.aontu:1:4 (*1)
$ echo $?
1
```

A default whose own value fails is no default its type stands in for.
`*(1 & 2)` would admit what `integer` admits if `super` alone answered,
but both engines report the conflict where the default stands, as they
report any conflict. The meet reads such a preference as its parent
type, under a mark of its own:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
abbrev Val.failedOf (t : Val) : Val := .ride .failed t []
```

The mark admits what the preference admits, so the meet's theorem holds
as it did, and the verdict reads it as a conflict: an arm that holds
one drops, and a document that keeps one is an `error`. Write
`failed-schema.aontu`:

<!-- test: file failed-schema.aontu -->
```aontu
v: *(1 & 2)
```

and `failed-data.aontu`:

<!-- test: file failed-data.aontu -->
```aontu
v: 1
```

<!-- test: run -->
```sh
$ aontu vet failed-schema.aontu failed-data.aontu
verdict: error

$.v: scalar_value [conflict]
  [aontu/scalar_value]: Cannot unify values at path $.v
  schema: failed-schema.aontu:1:10 (2)
  schema: failed-schema.aontu:1:6 (1)
$ echo $?
4
```

### The question the engines ask

Two maps in two arms admit a map that one of them admits, by the rule
above, and the engines answer `incomplete`. Write `open-schema.aontu`:

<!-- test: file open-schema.aontu -->
```aontu
v: { x:1 }|{ y:2 }
```

and `open-data.aontu`:

<!-- test: file open-data.aontu -->
```aontu
v: x: 1
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet open-schema.aontu open-data.aontu
verdict: incomplete

$.v: disjunct_no_gen [incomplete]
  [aontu/disjunct_no_gen]: Cannot resolve value at path $.v
  schema: open-schema.aontu:1:4 ({"x":1}|{"x":1,"y":2})
$ echo $?
3
```

The engine asks the evaluator's question: met with the data, each arm
is still consistent with it, since a map is open and `{y: 2}` could
gain `x`, so two alternatives remain and no value is settled. The same
question fills a default the data lacks: `{x: *1}` met with `{}` is
valid, by the default `1`. Admission asks whether the data, as it
stands, is an instance, and `{x: 1}` is one. Both questions are the
definition's to state. The second is `Output`, what evaluation singles
out, which the next step reads, and the test rows of step 15 stay where
the two agree.

## 13. What evaluation singles out

Admission says which values a term admits. Evaluation picks one of
them, or none, and that one is what the engines write out and what
`vet` fills a default from. Write `singles.aontu`:

<!-- test: scenario output -->
<!-- test: file singles.aontu -->
```aontu
a: *1|2
b: (*1|2)|3
c: { x?: *1 y?:integer }
d: { x: *1 } & {}
e: [&: integer *1]
f: { x?: {} y:1 }
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu singles.aontu
{
  "a": 1,
  "b": 1,
  "c": {
    "x": 1
  },
  "d": {
    "x": 1
  },
  "e": [
    1
  ],
  "f": {
    "y": 1
  }
}
```

`a` singles out its preferred arm. `b` singles out `1` too: an arm
that is itself a disjunction of rank `0` brings its own arms, so the
preference inside it counts. `c` writes the optional key whose value
singles out something and leaves out the one whose value does not. `d`
is the fill of the data `{}` by the schema `{x: *1}`, which is how
`vet` reads a default, as the end of step 12 says. `e` meets its
position with the spread. `f` leaves out `x`, an optional key whose
value is an empty map.

`spec/Aontu/Output.lean` states this as `Gen`, a relation by recursion
on the term:

<!-- test: quote spec/Aontu/Output.lean -->
```lean
/-- `v` generates `j`. -/
def Gen (env : Env) (root : Data) : Val → Data → Prop
  | .lit s, j => j = s.data
  | .addr a, j => j = .addr a
  | .map fs spread _, j =>
    keysDistinct fs = true ∧ ∃ ms, genFields env root spread fs ms ∧ j = .map (sortMembers ms)
  | .list items spread _, j => ∃ xs, genItems env root spread 0 items xs ∧ j = .list xs
  | .or arms, j => arms.any (picked arms) = true ∧ genArms env root arms arms j
  | .pref _ x, j => Gen env root x j
  | .ride _ v _, j => Gen env root v j
  | .link v _, j => Gen env root v j
  | .meet a b, j =>
    (Gen env root a j ∧ Admits env root b j) ∨
      ((∀ j', ¬ Gen env root a j') ∧ Gen env root b j ∧ Admits env root a j)
  | .integer, _ | .float, _ | .biginteger, _ | .bigdecimal, _ | .number, _ | .string, _
  | .anyString, _ | .boolean, _ | .mapKind, _ | .listKind, _ | .pathKind, _ | .typedKind _, _
  | .min _, _ | .max _, _
  | .above _, _ | .beneath _, _ | .neq _, _ | .mulof _, _ | .len _, _ | .unique _, _
  | .re _, _ | .format _, _ | .grammar _, _
  | .any, _ | .absent, _ | .nil, _ | .nothing, _ | .alias _, _ | .path _, _ | .nof _ _, _ | .must _ _, _
  | .when _ _ _, _ | .contains _ _, _ | .rest _ _, _ | .select _ _ _, _ | .filter _ _, _
  | .key, _ | .keyUp _, _ | .call _ _, _ | .hole, _ => False
```

Read `Gen env root v j` as *`v` generates `j`*. A literal generates
its value. A map generates a map whose members `genFields` lists, in
declaration order and then in key order: a key whose value generates a
value the spread admits under the key is written with it, an optional key whose value
generates none such is left out, and a required key whose value
generates none such leaves the map with no output at all. An optional
key whose value generates an empty map or list leaves no member either,
so `{a?: {}}` generates `{}`. A list
generates each position, `genItems`. A disjunction generates what the
arms the rank rule picks all generate, `genArms` over `picked`: of the
live arms, those of the lowest positive rank, or every live arm where
none has one. So `*1 | 2` generates `1`, `1 | 1` generates `1`, and
`1 | 2` and `*1 | *2` generate nothing. A preference generates what its
value generates. A meet left as written, two atoms or a container with
a constraint, generates what its left side generates and its right
admits, or the other way about where the left generates nothing. A
kind, a bound, `any`, absence, `nil`, `nothing`, an alias and a path
generate nothing.

`Output` reads `Gen` off the visible part of the normal form of step
10, where every meet is computed and every dead arm dropped. The visible
part, the end of this step's, is the normal form itself for a term with
no mark:

<!-- test: quote spec/Aontu/Output.lean -->
```lean
/-- What evaluation singles out for `v`: what the visible part of the
normal form of `v`, every meet computed and every dead arm dropped,
generates. -/
def Output (env : Env) (root : Data) (v : Val) (j : Data) : Prop :=
  Gen env root (normalise v).visible j
```

Two theorems say what that output is:

<!-- test: quote spec/Aontu/Output.lean -->
```lean
/-- What evaluation singles out is an instance. -/
theorem output_admits (v : Val) (j : Data) (h : Output env root v j) :
    Admits env root (normalise v).visible j :=
  gen_admits _ j h
```

<!-- test: quote spec/Aontu/Output.lean -->
```lean
/-- Evaluation singles out one value. -/
theorem output_unique (v : Val) (j j' : Data) (h : Output env root v j) (h' : Output env root v j') :
    j = j' :=
  gen_unique _ j j' h h'
```

`output_admits` says what evaluation singles out is an instance of
the term's visible part, which for a term with no mark is the term, so
a filled default never writes a value the schema refuses. `output_unique` says there is at most one. A
function `gen` computes it, and `gen_iff` admits the function on every
checkable value, as `check_iff` admits `check` in step 17:

<!-- test: quote spec/Aontu/Output.lean -->
```lean
/-- `gen` computes `Gen` on every checkable value. -/
theorem gen_iff {v : Val} (h : v.Checkable) : ∀ j, gen v = some j ↔ Gen env root v j :=
```

Each example of `singles.aontu` is a theorem of the tour, by `rfl`,
which runs `output` inside the proof:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `*1 | 2` singles out `1`: the arm of the lowest positive rank. -/
example : output (.or [(1, .lit (.num (.integer (.of 1)))), (0, .lit (.num (.integer (.of 2))))]) =
    some (.integer 1) := rfl

/-- `1 | 2` singles out nothing: two arms, neither preferred, that
generate differently. `1 | 1` singles out `1`. -/
example : output (.or [(0, .lit (.num (.integer (.of 1)))), (0, .lit (.num (.integer (.of 2))))]) = none ∧
    output (.or [(0, .lit (.num (.integer (.of 1)))), (0, .lit (.num (.integer (.of 1))))]) =
      some (.integer 1) := ⟨rfl, rfl⟩

/-- `(*1 | 2) | 3` singles out `1`: an arm that is itself a disjunction
of rank `0` brings its arms, so the preference counts. -/
example : output (.or [(0, .or [(1, .lit (.num (.integer (.of 1)))), (0, .lit (.num (.integer (.of 2))))]),
    (0, .lit (.num (.integer (.of 3))))]) = some (.integer 1) := rfl

/-- `*8080 & min(1024)` singles out `8080`. -/
example : output port = some (.integer 8080) := rfl

/-- `{x?: *1}` singles out `{x: 1}`, and `{x?: integer}` singles out `{}`:
an optional key is written where its value generates. -/
example : output (.map [("x", true, .pref 1 (.lit (.num (.integer (.of 1)))))] none false) =
      some (.map [("x", .integer 1)]) ∧
    output (.map [("x", true, .integer)] none false) = some (.map []) := ⟨rfl, rfl⟩

/-- `{x: integer}` singles out nothing: a required key whose value
generates nothing. -/
example : output (.map [("x", false, .integer)] none false) = none := rfl

/-- `{x: *1} & {}` singles out `{x: 1}`: the fill of the data `{}` by the
schema `{x: *1}`, which is how `vet` reads a default. -/
example : output (.meet (.map [("x", false, .pref 1 (.lit (.num (.integer (.of 1)))))] none false)
    (.map [] none false)) = some (.map [("x", .integer 1)]) := rfl

/-- `({x: 1} | {y: 2}) & {x: 1}` singles out nothing, where `{x: 1}` is
an instance of it: each arm, met with the data, is still consistent
with it, so two alternatives remain, which is the engines' `incomplete`
at the end of step 12. -/
example : output (.meet (.or [(0, .map [("x", false, .lit (.num (.integer (.of 1))))] none false),
      (0, .map [("y", false, .lit (.num (.integer (.of 2))))] none false)])
    (.map [("x", false, .lit (.num (.integer (.of 1))))] none false)) = none := rfl

/-- What is singled out is an instance of the visible part of the normal
form, `output_admits`, which for `*8080 & min(1024)`, holding no mark, is
the normal form itself: the term admits `8080`. -/
example : Instance .empty port (.integer 8080) :=
  ⟨by decide, (admits_normalise port _).mp
    ((show (normalise port).visible = normalise port from rfl) ▸
      output_admits port _ ((output_iff (by decide) _).mp rfl))⟩
```

The last example is `output_admits` at work: `8080` is what
`*8080 & min(1024)` singles out, so it is an instance, since a term
with no mark is its own visible part.

The fourth generated fragment, `test/spec/def-gen.tsv`, holds `gens`
rows for the values of `genVals` in `spec/Oracle/Gen.lean`: each value
under the key `v` that singles out something, with the JSON both
engines must write for it, which `output` gives and `gen_iff` makes
the definition's own. A value that singles out nothing has no row
until the verdict classes name what the engines report for it.

That question is the one `vet` asks in its default mode. Write
`fill-schema.aontu`:

<!-- test: file fill-schema.aontu -->
```aontu
v: x: *1
```

and `fill-data.aontu`:

<!-- test: file fill-data.aontu -->
```aontu
v: {}
```

Now vet the data, with and without the fill:

<!-- test: run -->
```sh
$ aontu vet fill-schema.aontu fill-data.aontu
verdict: valid
$ aontu vet --no-fill fill-schema.aontu fill-data.aontu
verdict: incomplete

$.v.x: vet_filled [incomplete]
  The schema supplies this member, and the data does not carry it.
  schema: fill-schema.aontu:1:7 (*1)
$ echo $?
3
```

`{}` is no instance of `{x: *1}`, since `x` is required, and
`--no-fill` says so. The default mode asks what `{x: *1} & {}`
singles out, which the tour shows is `{x: 1}`, and answers `valid`.
The classes `valid`, `invalid`, `incomplete` and `error`, defined from
`Admits` and `Output` together, are the next phase's.

### The marks

`type()` and `hide()` mark a value. Neither changes what the value
admits, and both change what evaluation writes: evaluation leaves a
member of a map whose value carries a mark out of the output, though
the member still meets what the data holds at its key. A mark belongs
to the place it's written at, so a reference, which step 8 reads, copies
a body without its marks. Write `marks.aontu`:

<!-- test: scenario marks -->
<!-- test: file marks.aontu -->
```aontu
v: { a:hide(1) b:2 c:type({ d:integer }) }
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu marks.aontu
{
  "v": {
    "b": 2
  }
}
```

A mark is a rider, `ride` with the call `type` or `hide` and no record,
so it judges every datum as its value does, as the riders of step 19
do, and it rides every meet: `{a: integer} & {a: hide(1)}` leaves `a`
out too, and so does `{a: 1} & {a: hide(any)}`, a mark met with `any`
marking the value it meets, as both engines read it. Evaluation generates what it singles out from the term's
visible part, in which a member left out of the output, `leftOut`, is
optional and holds anything: a marked member, and an absent member,
step 33's:

<!-- test: quote spec/Aontu/Output.lean -->
```lean
def visibleFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (if v.leftOut then (k, true, .any) else (k, o, v.visible)) :: visibleFields fs
```

A list holds no position for an element a mark of its own leaves out:
the reading of step 16 drops it, so `[1, hide(2), 3]` is `[1, 3]` for
the meet as for the output, and step 33 shows the rule at work. A
disjunction of one arm, its others dead, carries the arm's mark, so
`a: hide(1) | 2 & 3` leaves `a` out of the output, as both engines do:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
def Val.hasMark (m : Rider) : Val → Bool
  | .ride k v _ => decide (k = m) || v.hasMark m
  | .link v _ => v.hasMark m
  | .meet a b => a.hasMark m || b.hasMark m
  | .or [(_, a)] => a.hasMark m
  | _ => false
```

A mark a key's second declaration carries rides the meet the same way,
so `{a: integer} & {a: hide(integer)}` against `{}` is `valid`: the
output leaves `a` out, and the data needn't give it.

Nothing holds the root of a document, so a root a mark leaves out
writes `null`: `hide({a: 1})` and `type([1])` write `null`, as both
engines do for a map or a list, in rows gr0 on of
[`test/spec/def-gaps.tsv`](../test/spec/def-gaps.tsv). Both engines
still write a marked scalar root, `hide(1)` as `1`, which #1078 tracks.

A spread's template meets each member without the marks written around
it, which the reading drops before the template meets anything, since
a mark belongs to the place it's written at: `{&: hide({n: 1})} & {a: {}}`
is `{"a": {"n": 1}}` in both engines. A mark on a field of the template
is that field's own, so `{&: {n: hide(1)}} & {a: {}}` leaves `n` out of
`a`, and so is a mark on an arm of a disjunction of two or more:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
def Val.dropMarks : Val → Val
  | .ride .type v _ => v.dropMarks
  | .ride .hide v _ => v.dropMarks
  | .ride k v r => .ride k v.dropMarks r
  | .link v t => .link v.dropMarks t
  | .meet a b => .meet a.dropMarks b.dropMarks
  | .or [(r, a)] => .or [(r, a.dropMarks)]
  | v => v
```

## 14. The verdicts

`aontu vet` answers one of four words, and each is now defined from
`Admits` and `Output`. Write `required-schema.aontu`:

<!-- test: scenario verdicts -->
<!-- test: file required-schema.aontu -->
```aontu
v: x: integer
```

and `required-data.aontu`:

<!-- test: file required-data.aontu -->
```aontu
v: {}
```

and `dead-schema.aontu`:

<!-- test: file dead-schema.aontu -->
```aontu
v: min(5) & max(3)
```

Now vet, three ways:

<!-- test: run -->
```sh
$ aontu vet required-schema.aontu required-data.aontu
verdict: incomplete

$.v.x: mapval_no_gen [incomplete]
  [aontu/mapval_no_gen]: Cannot resolve value at path $.v.x
  schema: required-schema.aontu:1:7 (integer)
$ echo $?
3
$ aontu vet --partial required-schema.aontu required-data.aontu
verdict: valid

$.v.x: mapval_no_gen [incomplete]
  [aontu/mapval_no_gen]: Cannot resolve value at path $.v.x
  schema: required-schema.aontu:1:7 (integer)
$ aontu vet dead-schema.aontu required-data.aontu
verdict: error

$.v: constraint [conflict]
  [aontu/constraint]: Cannot unify values at path $.v
  expected: min(5)
  actual:   max(3)
  schema: dead-schema.aontu:1:13 (max(3))
  schema: dead-schema.aontu:1:4 (min(5))
$ echo $?
4
```

The first run is `incomplete`: `{}` meets `{x: integer}` in a map
that is alive, `x` could still be any integer, and singles out
nothing. `--partial` lets that pass. The third is `error`: the schema
does not stand on its own, so the data is never blamed for it.
`spec/Aontu/Verdict.lean` reads the modes as three switches, the third
the reading of the data's numbers that `--exact-numbers` changes:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- The modes of `vet`: whether the schema fills the data, the default;
whether what is left unresolved passes, which is `--partial`, `lax`
here since Lean keeps the word; and whether the data's numbers are read
exactly, which is `--exact-numbers` (`NumText.read`). -/
structure Mode where
  fill : Bool := true
  lax : Bool := false
  exact : Bool := false
```

and the verdict as a relation on the four answers, under the
declarations of step 8, where the schema reads as its expansion:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- The verdict `vet` gives the data `j` against the schema `S` under
the declarations `ds` and the mode `m`, the schema read as its
expansion with its selections made: `error` where the document refers to a name it does not
declare, where its names break the alias-cycle rule, where an
`ident()` stands out of its place, or where the schema's normal form,
staged, does not stand, a hole that nothing binds among what doesn't
(ruling 34); `invalid` where the schema read against the data
(`Decls.readJ`), staged (`Val.staged`) so that a conflict the meet finds
is `nil` and an arm holding one drops, with each trial beside a member
left out answered (`Decls.formJ`), fails, dead or holding a call the
data leaves it unable to make (`Val.fails`), or refuses, read whole, the
value it gives
with its trials and sizes unread; `valid` where it singles out a
value, and without the fill where the data as written is an instance of
the visible part of the schema's normal form too (`Decls.formS`), or where
`--partial` lets the unresolved pass; and `incomplete` otherwise. -/
def Vet (m : Mode) (ds : Decls) (S : Val) (j : Data) : Verdict → Prop
  | .error => ¬ ds.Declares S ∨ ¬ ds.Guarded ∨ ds.illFormedR S = true
  | .invalid =>
    ds.Declares S ∧ ds.Guarded ∧ ds.illFormedR S = false ∧
      ((ds.formJ S j).fails = true ∨
        RefusedAt ds j (ds.formJ S j))
  | .valid =>
    ds.Declares S ∧ ds.Guarded ∧ ds.illFormedR S = false ∧
      (ds.formJ S j).fails = false ∧
      ¬ RefusedAt ds j (ds.formJ S j) ∧
      (m.lax = true ∨
        ∃ j', Gen ds.envE j (ds.formJ S j).visible j' ∧
          (m.fill = true ∨ Admits ds.envE j (ds.formS S).visible j))
  | .incomplete =>
    ds.Declares S ∧ ds.Guarded ∧ ds.illFormedR S = false ∧
      (ds.formJ S j).fails = false ∧
      ¬ RefusedAt ds j (ds.formJ S j) ∧
      m.lax = false ∧
      ¬ ∃ j', Gen ds.envE j (ds.formJ S j).visible j' ∧
        (m.fill = true ∨ Admits ds.envE j (ds.formS S).visible j)
```

A trial reads the members that `hide()` and `type()` leave out of the
output, as a `match` does: `nof(1, {a: 1, z: 2})` admits
`{a: 1, z: hide(2)}`. So the schema read against the data has each
trial beside such a member answered before its visible part is taken,
and without the fill the data as written isn't held to those trials,
since it doesn't show the member:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.formJ (ds : Decls) (S : Val) (j : Data) : Val := ((normaliseD ds (ds.readJ S j)).staged ds).told ds
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.formS (ds : Decls) (S : Val) : Val := ((normaliseD ds (ds.readR S)).staged ds).untold
```

Read the four in order. `error` is a document that refers to a name it
doesn't declare, one whose names break the alias-cycle rule, one with
an `ident()` out of the place step 8 gives it, one with a hole that
nothing binds (step 27), one that writes a call with a count of
arguments its function doesn't take, one with an `index` whose level
isn't written as an integer or an `outer` that names no generator, or a
schema or a declaration's body whose normal form doesn't stand. The
clauses that aren't about names are one check:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.illFormedR (ds : Decls) (S : Val) : Bool :=
  ds.identMisplaced S || ds.bodyIll || S.miscounts || ds.any (·.2.miscounts) ||
    S.badIndex || ds.any (·.2.badIndex) ||
    S.freeHole (fun n => ds.holeNames.contains n) ||
    S.outerFree (fun n => ds.outerNames.contains n) false 0 ||
    ((normaliseD ds (ds.readR S)).staged ds).illFormed
```

An `ident()`'s place belongs to the text, so the check reads the
document as written: the schema, and every declaration's body with the
layer `unident` takes off. It holds a body no reference reads to the
place too, as both ports answer, so `%T = {x: ident(integer, {})}`
beside `v: 1` is an `error`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.identMisplaced (ds : Decls) (S : Val) : Bool :=
  S.idents || ds.any fun d => d.2.unident.idents
```

A call's count belongs to the text too, so `Val.miscounts` reads the
schema and every body as written, a spread's template that meets no
member among them: `v: {&: add(1)}` is an `error` against `{"v": {}}`,
as both engines refuse it with `func_arity`.

Every declaration's body is read too, whether or not a reference
reaches it, so `%T = 1 & 2` beside `v: 1` is an `error`, as both
engines answer. The body is read
where no place is yet, as the roots that paths read are
(`Decls.readU`, which step 29 comes to), as the name and as the body
itself, so that a recursive body is read too. A hole or a `key(n)`
waits for the use that places it, so the check reads each part that
holds one as what any place could make of it (`Val.unplaced`), in every
body at once: a hole as `any`, and a `key(n)` as any string, since a
key is text wherever it lands. So `%T = upper(_) & (1 & 2)` is still an
`error` for the conflict beside the hole, and so is `%T = key(1) & 1`,
while `%T = key(1) & ""` stands, as both engines answer. A body that
names a waiting body waits too, through a call or another name, so
`%T = %U` and `%T = add(%U, 1)` beside `%U = upper(_)` stand, while
`%T = add(%U, 1 & 2)` is an `error`, as both engines answer.
`Decls.waitNames` finds those names to a fixed point. The name itself
stays a name, though, so it reads its own body read the same way, and
what that body fixes holds: `%T = %U & 2` beside `%U = _ & 1` is an
`error`, as both engines answer. Both engines read a `key(n)` that
climbs out of the body as waiting too. And both skip a
conflict met with a call that waits through a name, so they answer
`valid` for `%T = add(%U, 1) & (1 & 2)`, which the definition reads as
an `error` and #530 tracks.

A `key(n)` that reads a step inside the body waits for nothing, since
every use gives that step the same text. Ruling 88 has the check read
the key as that text first, by `Val.keysIn`, which walks the body with
the steps from its top and reads each key by `keyUpIn`:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
/-- `key(n)` read in a declaration's body at `pos`, the steps from the
body's own top down, outermost first: the text of a step inside the
body and `""` below none, as `keyUpAt` reads them, and `key(n)` as
written, which only a use places, where it reaches the body's top or
above (ruling 88). -/
def keyUpIn (pos : List Step) (n : ℤ) : Val :=
  if n < 0 then .lit (.str "") else
  match pos.reverse[n.toNat]? with
  | some (.seg s) => .lit (.str s.text)
  | some .spread => if n = 0 then .key else .keyUp n
  | none => .keyUp n
```

So `%T = {a: key(0) & "b"}` is an `error` unused, `"a"` met with `"b"`,
and so are `%T = [key(0) & "9"]` and `%T = {a: upper(key(0)) & 1}`,
whose call the reading makes once its key is text. `%T = {a: {b: key(2) & "z"}}`
stands, its key reaching the body's own top, which only a use places.
Rows `a378` on of `test/spec/def-alias.tsv` hold both engines to each.
A list's element past one that could be absence or carry a mark stands
at an index only a reading shows, so the walk reads its keys from the
element down (`Val.evident`). One case remains: a key inside the body
that a relative path reads, `%T = {a: key(0), b: .a & "q"}`, is any
string still where the path lands, and both engines refuse that body,
which #942 tracks.

A call or a trial that waits for its hole still reads the arguments
both engines read as written: a call's own, a size, the count of `nof`
and `contains`, the condition of `must`, and the data, selection,
scrutinee or source of `each`, `emit`, `match` and `filter`. Where one
of them doesn't stand, read against the bodies with each waiting part
read so, the call is `nil`, and so is a call with another count of
arguments than its function takes (`Fn.takes`). So the definition
reads `%T = add(_)` as an `error`, as it reads `v: add(1)`, and both
engines answer `error` too. So `%T = contains(upper(_), 1 & 2)` is an `error`, and
`add(upper(_), 1 & 2) | 3` holds an arm that dies. A trial's branches
and a template wait with the call, since the engines read them later,
so `%T = when(upper(_), 1 & 2)` stands. A template's hole and `key(n)`
are its member's (`Val.waits`), so the check reads
`%T = each(["a"], upper(_) & (1 & 2))` whole, an `error`, and an
`emit`'s table is its node's, so the check reads an `emit` over a
selection written in place whole too. A name a
source publishes is read where a destructure takes it, so not here:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.bodyIll (ds : Decls) : Bool :=
  let ks : Decls := ds.map fun d => (d.1, d.2.keysIn [])
  let ws := ks.waitNames
  let w : String → Bool := fun n => ws.contains n
  let d0 : Decls := ks.map fun d => (d.1, d.2.unplaced w fun _ => false)
  let ill : Val → Bool := fun t => ((normaliseD d0 (d0.readU t)).staged d0).illFormed
  let du : Decls := ks.map fun d => (d.1, d.2.unplaced w ill)
  du.any fun d => d.1.toList.head? != some '!' &&
    (((normaliseD du (du.readU (.alias d.1))).staged du).illFormed || ((normaliseD du (du.readU d.2)).staged du).illFormed)
```

A normal form doesn't stand, `illFormed`, where it holds a `nil`
anywhere but in a spread, which the engines read only against a member,
or a preference clash. A preference clash is two picked arms that
single out different values:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- Whether the arms the rank rule picks single out two different
values: a preference clash, where a positive rank is picked. -/
def clash (arms : List (ℕ × Val)) : Bool :=
  match pickRank arms with
  | none => false
  | some _ =>
    match (arms.filter (picked arms)).filterMap fun p => gen p.2 with
    | [] => false
    | x :: rest => rest.any fun y => decide (y ≠ x)
```

The clash belongs to the disjunction however it came about. A meet
makes one in `(*1 | 7) & (*7 | 1)`, whose arms leave `*1 | *7`, and a
call makes one in `pref(1 | 2)`. Both engines rank a disjunction a meet
or a call leaves once it settles, as they rank a written one, so each
is the schema's `error` whatever the data. A clash only the data makes
is the data's: in `a: number` beside `x: pref($.a) | *2`, data that
gives `a` as `1` leaves `x` nothing to admit, and the answer is
`invalid`. Rows from `vet-rank-clash-a-meet-makes` on of
`test/spec/vet.tsv` hold both engines to these.

Some conflicts are in how both engines read a meet rather than in what
it admits. A size, `unique` and `contains` decide a container at the
meet once its members can be read, and refuse it there. Members only
accumulate, so a literal longer than its size allows can never meet it,
and both engines refuse the schema at the meet: `len(max(1)) & {x: 1,
y: 2}` is an `error`. A literal short of its size may still grow, by the
data or by another literal, so the size's lower end waits for
generation: `len(2) & [1]` is `invalid` against `[1]` and `valid`
against `[1, 2]`. The upper half reads an exact size as its upper end:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.upperHalf : Val → Val
  | .min _ | .above _ => .any
  | .lit (.num x) => .max (.num x)
  | .meet a b => .meet a.upperHalf b.upperHalf
  | .or arms => .or (upperArms arms)
  | v => v
```

The meet reads a container's members where each one it requires is a
container or generates a value, a marked member counting for nothing
and an optional one only where it generates something but an empty map
or list, so `{x: 1, y?: integer}` counts one. A member that generates
nothing yet makes the reading wait, as it does in both engines, so
`len(1) & [1, integer]` stands, while `len(1) & [1, {a: integer}]`,
whose second member is a map, is an `error`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.meetMembers (ds : Decls) : Val → Option (List Val)
  | .list items _ _ =>
    (items.filter fun v => !v.marked).mapM fun v => if v.bagLike || (genD ds v).isSome then some v else none
  | .map fs _ _ =>
    ((fs.filter fun f => !f.2.2.marked && (!f.2.1 || (genD ds f.2.2).any fun x => !x.emptyBag)).map
      (·.2.2)).mapM fun v => if v.bagLike || (genD ds v).isSome then some v else none
  | _ => none
```

Then a size whose upper half refuses the count, two members written
alike under `unique()` or at `unique("k")`'s key, and more members than
`contains` counts are each a conflict, so `unique() & [1, 1]` is an
`error`. The meet reads each member and condition under the
declarations, so `contains(%A, neq(0))` over a recursive `%A` counts a
member the name admits, as both engines do, and
`contains(%A, max(0)) & [{}]` is an `error`. The meet's literals are
counted after meeting them, so `len(neq(2)) & {x: 1, y: 2} & {z: 3}`
counts three:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.refusesAtMeet (ds : Decls) (ms : List Val) : Val → Bool
  | .len c => if h : IntegerLeaf ms.length then !checkR ds c.upperHalf (.num (.integer ⟨ms.length, h⟩)) else false
  | .unique none => dupAlike ms
  | .unique (some k) => ms.any (fun m => (m.keyVal k).isNone) || dupAlike (ms.filterMap (·.keyVal k))
  | .contains c n =>
    if h : IntegerLeaf (ms.countP fun m => (genD ds m).any (checkR ds c)) then
      !checkR ds n.upperHalf (.num (.integer ⟨ms.countP fun m => (genD ds m).any (checkR ds c), h⟩))
    else false
  | _ => false
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def meetClash (ds : Decls) (cs : List Val) : Bool :=
  match ((cs.filter fun v => v.genCount.isSome).foldl meet .any).meetMembers ds with
  | none => false
  | some ms => cs.any (·.refusesAtMeet ds ms)
```

Only the lower end waits. The meet decides an exclusion or a multiple
with the upper end, so `len(neq(2)) & {x: 1, y: 2}` is an `error`
though the data `{"x": 1, "y": 2, "z": 3}` would meet it, as both
engines answer.

The conflict is the meet's, so `Val.staged` reads it as a `nil` where
it stands, and the verdict reads the term so staged throughout: for
the dead check, for the refusal of the value it gives, and for the
output. A clashing arm drops, so `(len(1) & [1, 2]) | 3` stands and
generates `3`, and a clashing member is its container's conflict. The data's container is read the same way, so a
container the data gives too long for its size is `invalid` at the
meet whatever else is incomplete: `n: any, t: len(1)` against
`{"t": [1, 2]}` is `invalid` in every mode, as both engines answer
(#529):

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.stagedMeets (ds : Decls) : Val → Val
  | .meet a b =>
    if meetClash ds (a.conjuncts ++ b.conjuncts) then .nil else .meet (a.stagedMeets ds) (b.stagedMeets ds)
  | .map fs spread closed => .map (stagedFields ds fs) spread closed
  | .list items spread closed => .list (stagedItems ds items) spread closed
  | .or arms =>
    if loneFails (stagedArms ds arms) then .nil
    else mkOr (((stagedArms ds arms).flatMap flattenArm).filter fun p => !p.2.illFormed)
  | .pref r x => .pref r (x.stagedMeets ds)
  | .ride .gen v r => (v.stagedMeets ds).withRecord r
  | .ride k v r => .ride k (v.stagedMeets ds) r
  | .link v lt => .link (v.stagedMeets ds) lt
  | v => v
```

`Val.staged` is this pass and then `Val.held`, which the last part of
this step comes to, with the records an output annotation carries.

An arm that does not stand (`Val.illFormed`) drops the same way, as
both engines drop it, read with the arms it stands for flattened in
(`flattenArm`). So `add("x", 1) | "x"` stands and generates `"x"`,
though `add("x", 1)` alone is an `error`, and a preference clash
between the arms, as in `(*1 | *2) | 3`, stays the disjunction's.

A size is a conjunction of integers, bounds, exclusions and multiples,
so one that still holds a choice once in normal form and read by value,
`len(1 | 3)` or `len(type(1 | 3))`, is ill-formed whatever it meets, as
both engines answer too. A choice the meet or a dead arm settles to one
arm is that arm, two arms written alike are one, and a default is its
value, by ruling 133, so `len(1 & (1 | 3))`, `len(1 | 1)`, and
`len(*1)` are each `len(1)`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.choiceLeft : Val → Bool
  | .or ((0, a) :: arms) => arms.any fun p => p.1 != 0 || !a.sameArm p.2
  | .or _ => true
  | .pref _ _ => true
  | .meet a b => a.choiceLeft || b.choiceLeft
  | .ride _ v _ => v.choiceLeft
  | .link v _ => v.choiceLeft
  | _ => false
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.sizeIll (c : Val) : Bool := (normalise c).operand.choiceLeft
```

`illFormed` reads each size, and each of a meet's conjuncts as it reads
a term. A `nil` the document writes stands, where the `nil` a conflict
makes doesn't, so the verdict reads a required member that holds one as
`invalid`, and an optional one as forbidden, as ruling 54 reads it:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.illFormed : Val → Bool
  | .nil => true
  | .len c => c.sizeIll
  | .map fs spread _ => illFields fs || tmplClashSpread spread || (spread.map Val.metClash).getD false
  | .list items spread _ => illItems items || tmplClashSpread spread || (spread.map Val.metClash).getD false
  | .or arms => clash arms || illArms arms
  | .pref _ x => x.illFormed
  | .meet a b => a.illFormed || b.illFormed
  | .ride .void _ _ => false
  | .ride .failed _ _ => true
  | .ride _ v _ => v.illFormed
  | .link v _ => v.illFormed
  | .call .plus args => args.length != 2 || illItems args
  | .call .join args => (args.length != 1 && args.length != 2) || illItems args
  | .call .pref args => args.length != 1 || illItems args
  | .call _ _ => true
  | .select _ arms _ => illPats arms
  | _ => false
```

The check reads a spread's template for two things. The first is a
preference clash.
`x: *1 | *2` is the schema's error, and ruling 90 reads the same
disjunction as a template, `x: {&: *1 | *2}`, the same way: two
defaults of the picked rank that disagree can give no member a default,
so the template doesn't stand where the document writes it, whatever
the data. A `nil` in a template still stands, since both engines read
one only against a member:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- Whether a spread's template holds a preference clash (`clash`), in
the template itself or in a member, an element, an arm or a template it
holds. Two defaults of the picked rank that disagree can give no member
a default, so such a template doesn't stand where it is written,
whatever lands on it (ruling 90). -/
def Val.tmplClash : Val → Bool
  | .or arms => clash arms || tmplClashArms arms
  | .map fs spread _ => tmplClashFields fs || tmplClashSpread spread
  | .list items spread _ => tmplClashItems items || tmplClashSpread spread
  | .pref _ x => x.tmplClash
  | .meet a b => a.tmplClash || b.tmplClash
  | .ride _ v _ => v.tmplClash
  | .link v _ => v.tmplClash
  | _ => false
```

So `x: {&: {a: *1 | *2}}` and `x: {&: pref(1 | 2)}` are an `error` too,
against data that picks one default as against none, where the
definition once answered `valid` and both engines `invalid`. A default
that reads its member's key makes no clash in the template alone, since
`clash` counts the values the picked arms generate, and a key
generates none: `x: {&: *key(0) | *"a"}` stands. The reading takes a
template that reads its member, by a key or a relative path, to each
member, and a document that holds no member would leave it unread. So
the verdict reads each template as the document writes it first, by
`Decls.templatesClash`, and answers `error` before anything else:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- Whether a document can't be read: it still holds a load
(`Decls.loadsLeft`); a spread's template that, as the document writes
it, holds a preference clash (`Decls.templatesClash`, ruling 90), which
can give no member a default whatever lands on it; or a cycle
(`Decls.cyclic`, ruling 139), which no data completes. Each is an
`error` before anything else is asked. -/
def Decls.unread (ds : Decls) (S : Val) : Bool :=
  ds.loadsLeft S || (ds.loaded S).1.templatesClash (ds.loaded S).2 || (ds.loaded S).1.cyclic (ds.loaded S).2
```

Rows `tc0` on of `test/spec/def-path.tsv` hold both engines to each of
these, and the rows of `test/spec/vet.tsv` under ruling 90 hold the
shapes beside them.

The second is a conflict two templates found as they met. Two
templates at one bag that share no value, `a: [&: integer] & [&: string]`,
make the schema's error whatever the data holds, as ruling 129 reads
them with both engines. `meetSpread` marks the conflict with the rider
`failed`, and `Val.metClash` reads the mark at the template's top:

<!-- test: quote spec/Aontu/Meet.lean -->
```lean
/-- Whether a template carries a conflict the meet of two templates
found (`meetSpread`): `failed` at its top, through meets, riders and
links. -/
def Val.metClash : Val → Bool
  | .ride .failed _ _ => true
  | .meet a b => a.metClash || b.metClash
  | .ride _ v _ => v.metClash
  | .link v _ => v.metClash
  | _ => false
```

The mark stands only where two templates met. A template whose own
terms conflict, `a: [&: 1 & 2]`, meets only an element, as in both
engines, so a bag with none stands, and so does one a level down,
`a: [&: [&: 1 & 2]] & [&: []]`, since a template inside counts only
the mark. `meetSpread` leaves as written the two templates neither
engine meets (`keepsTmpl`): one beside the `any` of a bare `close()`,
and two written alike but for the order of a map's members and a
meet's terms, which the canon both engines know a template by writes
in order (`Val.sameCanon`). Rows `tm0` on of `test/spec/def-path.tsv` hold
both engines to these.

The schema is read, `Decls.readR`, as its expansion with its
selections made, which step 16 comes to. `invalid` is a schema that
stands met with the data as a term,
`Data.term`, in a meet that is dead once staged, so that nothing could
be the data, or in a meet alive that refuses, read whole, the value it
gives with its trials and sizes unread. Both engines try a container once its
members have all arrived, after the fills, where a scalar they try at
the meet, and the definition reads that moment as the value the meet
would single out with each trial and size unread on a map or a list. A
trial or a size still reads a leaf:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- What reads a leaf and leaves a map or a list unread: any map, any
list, or what `v` admits. -/
def Val.onLeaves (v : Val) : Val := .or [(0, .mapKind), (0, .listKind), (0, v)]
```

So a path value whose address one refuses singles out nothing, which
reads `incomplete`, as step 31 comes to:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- A term with its trials and sizes unread on a map or a list: each
`contains`, `rest` and `unique`, a selection and a `filter` as `any`,
and each `len`, `nof`, `must` and `when` read on a leaf alone. -/
def Val.untried : Val → Val
  | .contains _ _ | .rest _ _ | .select _ _ _ | .filter _ _ | .unique _ => .any
  | .len c => (Val.len c).onLeaves
  | .nof n cs => (Val.nof n cs).onLeaves
  | .must c m => (Val.must c m).onLeaves
  | .when c y n => (Val.when c y n).onLeaves
  | .map fs spread closed => .map (untriedFields fs) (untriedSpread spread) closed
  | .list items spread closed => .list (untriedItems items) (untriedSpread spread) closed
  | .or arms => .or (untriedArms arms)
  | .pref r x => .pref r x.untried
  | .meet a b => .meet a.untried b.untried
  | .ride k v r => .ride k v.untried r
  | .link v lt => .link v.untried lt
  | v => v
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- A refusal at generation: with its trials and sizes unread, the term
singles out a value that it, read whole, refuses, a member left out of
the output that gives no value read as absent (`Val.seen`). -/
def RefusedAt (ds : Decls) (root : Data) (v : Val) : Prop :=
  ∃ c, Gen ds.envE root (v.untried.seen ds false) c ∧ Refuses ds.envE root (v.seen ds false) c
```

`valid` is a meet alive that singles out a value, step 13's `Output`,
and without the fill only where the data as written is an instance of
the schema's visible part too, so a marked member asks nothing of the
data but that it meet the member; `--partial` makes any live meet
`valid`. `incomplete`
is what remains: a live meet that singles out nothing. `vet` computes the verdict, and `vet_iff` admits it on
checkable terms, as `check_iff` and `gen_iff` do for theirs.

Three theorems say what the words mean:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- Without the fill, `valid` is `Instance`: the data as written is an
instance of the visible part of the schema as read, less the trials
beside a member left out (`Decls.formS`), which that data doesn't show. -/
theorem vet_strict_valid_instance {m : Mode} {ds : Decls} {S : Val} {j : Data} (hf : m.fill = false)
    (hp : m.lax = false) (hj : j.WellFormed) (h : Vet m ds S j .valid) :
    Instance ds.envE (ds.formS S).visible j := by
  obtain ⟨-, -, -, -, -, hp' | ⟨_, -, hf' | hA⟩⟩ := h
  · rw [hp] at hp'
    exact nomatch hp'
  · rw [hf] at hf'
    exact nomatch hf'
  · exact ⟨hj, hA⟩
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- With the fill, `valid` singles out a value, the data filled, which
is an instance of the visible part of the schema met with the data. -/
theorem vet_valid_filled {m : Mode} {ds : Decls} {S : Val} {j : Data} (hp : m.lax = false)
    (h : Vet m ds S j .valid) :
    ∃ j', Gen ds.envE j (ds.formJ S j).visible j' ∧ Admits ds.envE j (ds.formJ S j).visible j' := by
  obtain ⟨-, -, -, -, -, hp' | ⟨j', hout, -⟩⟩ := h
  · rw [hp] at hp'
    exact nomatch hp'
  · exact ⟨j', hout, gen_admits _ _ hout⟩
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- `invalid` refuses: the normal form of the schema read against the
data, the conflicts the meet finds read (`Val.staged`), refuses the data
as written, or, its trials and sizes unread, the value it would single
out, or holds a call the data leaves the reading unable to make. -/
theorem vet_invalid_refuses {m : Mode} {ds : Decls} {S : Val} {j : Data} (h : Vet m ds S j .invalid) :
    Refuses ds.envE j (ds.formJ S j) j ∨
      RefusedAt ds j (ds.formJ S j) ∨
      (ds.formJ S j).illFormed = true := by
```

So `vet --no-fill` answers `valid` exactly for an instance of the
schema's visible part, step 2's question where the schema holds no
mark;
`vet` answers it for a filled value that is an instance of the visible
part of the schema read against the data; and `invalid` refuses the
data as written, the meet's conflicts read, or as filled, where a fill
a trial refuses is `invalid` though the data as written may be an
instance, as `{a?: 1} & nof(0, {a: 1})` against `{}` shows.
The tour runs the
verdicts of this step and the last by `decide`, under no declaration,
where a document reads as itself:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x: *1}` against `{}`: `valid` with the fill, the default `1`
supplied, and `incomplete` without it, since `{}` is no instance as
written. -/
example : vet {} [] (.map [("x", false, .pref 1 (.lit (.num (.integer (.of 1)))))] none false) (.map []) =
      .valid ∧
    vet { fill := false } [] (.map [("x", false, .pref 1 (.lit (.num (.integer (.of 1)))))] none false)
      (.map []) = .incomplete := by decide

/-- `{x?: *1}` against `{}` is `valid` either way: `{}` is an instance
as written. -/
example : vet { fill := false } [] (.map [("x", true, .pref 1 (.lit (.num (.integer (.of 1)))))] none false)
    (.map []) = .valid := by decide

/-- `{x: 1} | {y: 2}` against `{x: 1}` is `incomplete`: the meet is
alive and singles out nothing, step 12's question. -/
example : vet {} [] (.or [(0, .map [("x", false, .lit (.num (.integer (.of 1))))] none false),
      (0, .map [("y", false, .lit (.num (.integer (.of 2))))] none false)])
    (.map [("x", .integer 1)]) = .incomplete := by decide

/-- `integer` against `"a"` is `invalid`: the meet is dead. -/
example : vet {} [] .integer (.str "a") = .invalid := by decide

/-- `min(5) & max(3)` is `error` against anything: the schema does not
stand. So is `*1 | *2`, two preferred arms of one rank that single out
different values, where `*1 | *integer` stands. -/
example : vet {} [] (.meet (.min (.num (.integer (.of 5)))) (.max (.num (.integer (.of 3))))) (.integer 1) =
      .error ∧
    vet {} [] (.or [(1, .lit (.num (.integer (.of 1)))), (1, .lit (.num (.integer (.of 2))))]) (.integer 1) =
      .error ∧
    vet {} [] (.or [(1, .lit (.num (.integer (.of 1)))), (1, .integer)]) (.integer 1) = .valid := by decide

/-- `{x: integer}` against `{}` is `incomplete`, and `valid` under
`--partial`. -/
example : vet {} [] (.map [("x", false, .integer)] none false) (.map []) = .incomplete ∧
    vet { lax := true } [] (.map [("x", false, .integer)] none false) (.map []) = .valid := by decide

/-- Without the fill, `valid` is `Instance`: `[*1]` against `[2]`, under
no declaration, where a document reads as itself, and what it's held to
(`Decls.formS`) is the normal form of `[*1]`, staged. -/
example : Instance (Decls.envE [])
    (Decls.formS [] (Decls.readR [] (.list [.pref 1 (.lit (.num (.integer (.of 1))))] none false))).visible
    (.list [.integer 2]) :=
  vet_strict_valid_instance (m := { fill := false }) (ds := []) rfl rfl (by decide)
    ((vet_iff (m := { fill := false }) (ds := []) (by decide) (by decide) .valid).mp (by decide))
```

The fifth generated fragment, `test/spec/def-verdict.tsv`, runs the
cases of `vetCases` in `spec/Oracle/Base.lean` in all three modes, each
with the one class `vet` gives, which `vet_iff` makes the definition's
own. Both engines agree with the definition on every row but three,
which the ledger names. The rows keep away from two corners. The next
step records the three rows and the two corners: a seal met with a
spread, a `nil` written in a schema, and a contradiction under an
optional key. The sizes met with container literals follow in rows
`l0` on, the cases of `lenCases`, and both engines answer every one as
the definition does.

Without the fill, a disjunction still admits what any arm admits,
whatever the arm's rank, as step 12 showed. So an arm beside the
default that admits the data as written is enough. Write
`arm-schema.aontu`:

<!-- test: file arm-schema.aontu -->
```aontu
v: x: *{ b:1 }|{}
```

and `arm-data.aontu`:

<!-- test: file arm-data.aontu -->
```aontu
v: x: {}
```

Now vet the data without the fill:

<!-- test: run -->
```sh
$ aontu vet --no-fill arm-schema.aontu arm-data.aontu
verdict: valid
```

Evaluation writes the default `{b: 1}` for `x`. The data doesn't carry
`b`, and it doesn't need to, since the arm `{}` admits `{}` as written.
The cases of `armCases` follow in rows `na0` on, and both engines
answer every one as the definition does.

### An output annotation

`gen(r)` says how generation writes a value, as the reference's
[output options](reference-language.md#output-options-gen) describe.
[`spec/Aontu/Annotation.lean`](../spec/Aontu/Annotation.lean) reads it
as `any` carrying its record, so the meet leaves the value as it is and
the record rides whatever the value becomes, as a mark rides it:

<!-- test: quote spec/Aontu/Annotation.lean -->
```lean
def Val.annotation : Record → Val
  | [] => .any
  | r => .ride .gen .any r
```

`vet` reads no option. It reads only that each value's type takes the
record the value carries. Each type has its standard options, the ones
the bundled model `aontu:gen` lists, and `Shape.takes` states them.
The staging this step reads does two things with records. It meets the
records one value carries as maps, `Record.unify`, so two that
disagree make a conflict, the schema's error. Then it holds each value
to its record:

<!-- test: quote spec/Aontu/Annotation.lean -->
```lean
def Val.heldTo (t : Record) (v : Val) : Val :=
  match v.shape? with
  | some s => if s.takesAll t then .ride .gen v t else .nil
  | none => .ride .gen (if v.isAny then takers t else .meet v (takers t)) t
```

A literal, a kind alone, a map, a list, and an address each make
their type known, and where that type doesn't take the record the value is
`nil`. A bound, or a kind beside one, leaves the type open, and then
the value meets `takers t`, the term that admits the values of each
type that takes the record. `admits_heldTo` proves that either way the
result admits what the value admits, of those types. So an annotation
alone admits only those values. Write `annotated.aontu`:

<!-- test: scenario annotation -->
<!-- test: file annotated.aontu -->
```aontu
price: gen({ places:2 })
```

and `annotated-text.aontu`:

<!-- test: file annotated-text.aontu -->
```aontu
price: "free"
```

Only a number takes `places`, so `vet` refuses the string:

<!-- test: run -->
```sh
$ aontu vet annotated.aontu annotated-text.aontu
verdict: invalid

$.price: gen_option [conflict]
  [aontu/gen_option]: Cannot unify values at path $.price
  data: annotated-text.aontu:1:8 ("free")
  schema: annotated.aontu:1:12 ({"places":2})
$ echo $?
1
```

Two records that disagree make the document an error, whatever the
data gives. Write `annotated-twice.aontu`:

<!-- test: file annotated-twice.aontu -->
```aontu
price: gen({ places:2 }) & gen({ places:3 })
```

and vet the same data against it:

<!-- test: run -->
```sh
$ aontu vet annotated-twice.aontu annotated-text.aontu
verdict: error

$.price: gen_conflict [conflict]
  [aontu/gen_conflict]: Cannot unify values at path $.price
  schema: annotated-twice.aontu:1:32 ({"places":3})
  schema: annotated-twice.aontu:1:12 ({"places":2})
$ echo $?
4
```

An arm of a disjunction that holds such a conflict drops, as an arm
that holds any conflict does. But a lone default whose own value no
longer stands, each arm it prefers holding one, makes the place an
error, as both engines answer:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def loneFails (arms : List (ℕ × Val)) : Bool :=
  match (Val.or (arms.flatMap flattenArm)).loneArms with
  | some prefs => prefs.all fun p => p.2.illFormed
  | none => false
```

So `*(7 & gen({ places:1 }) & gen({ places:2 }))` is an error, and
`*((7 & gen({ places:1 }) & gen({ places:2 })) | 8)` prefers `8`.

A call reads its argument's value through the riders around it, so an
annotation in an argument would go unread. Both engines read each
argument whole, and so does the definition (`Decls.argClashes`):
`upper("a" & gen({ keys:"camel" }))` is an error, and so is
`gen({ places:2 & gen({ keys:"camel" }) })`, whose annotation sits in
`gen`'s own argument. A written `nil` passes through `gen` unchanged, so
`note?: gen(nil)` leaves `note` out.

Rows from an0 on hold both engines to it, 651 rows from 217
documents, and both answer every one as the definition does.

### What an annotation writes

What a document writes is the last step, and
[`spec/Aontu/Writing.lean`](../spec/Aontu/Writing.lean) takes it.
`writeWith` generates a term as `genWith` does, and where a value
carries a record, it writes the value by the record:

<!-- test: quote spec/Aontu/Writing.lean -->
```lean
def rideWrites (cw : Val → Data → Option (Option Data)) (r : Record) (place : List String) :
    Option (Option Data) → Option (Option Data)
  | some (some d) => (d.writeBy r place).bind fun d' =>
    (customWrites cw r d').map fun w => w.bind fun d'' => if r.omits && d''.emptyWritten then none else some d''
  | w => w
```

`Data.writeBy` writes a number rounded or as text, a boolean as a
number or as its name, a string in a case, an address in a form, and a
map's keys in a style. Under `empty: "omit"` a value written empty
drops out of the map or list that holds it, and an optional member
whose value then writes an empty map or list drops out too, since what
a value writes decides whether it's empty: `m: {a?: [null & gen({empty:
"omit"})]}` writes `{"m": {}}`, as both engines do, in rows go0 on of
[`test/spec/def-gaps.tsv`](../test/spec/def-gaps.tsv). An address resolves from
the place the document writes it at, with the keys the document
writes, before any style. Write `written.aontu`:

<!-- test: scenario written -->
<!-- test: file written.aontu -->
```aontu
order: {
  orderId: 7 & gen({ as:"string" })
  note: "" & gen({ empty:"omit" })
  status: "open" & gen({ case:"upper" })
  self: path(.orderId) & gen("pointer")
} & gen({ keys:"snake" })
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu written.aontu
{
  "order": {
    "order_id": "7",
    "self": "/order/orderId",
    "status": "OPEN"
  }
}
```

`writeWith_plain` proves that a term with no annotation writes exactly
what it generates, so writing changes nothing where no record asks it
to. Rows from wa0 on of
[`test/spec/def-gen.tsv`](../test/spec/def-gen.tsv) hold both engines to
it, 162 rows, and both answer every one as the definition does.

`custom` holds an expression, and a record holds data, so the reader
holds the expression quoted: `Val.quote` in
[`spec/Aontu/Quote.lean`](../spec/Aontu/Quote.lean) writes data as
itself and every other term as a node that names its constructor. The
record rides and unifies as any other, its value's type takes it, and
two records meet only where their expressions are one. Writing reads the
term back, `Data.unquote`, and evaluates it after the record's other
options, on its own, as `apply` evaluates one:

<!-- test: quote spec/Aontu/Writing.lean -->
```lean
def customDoc (e : Val) (d : Data) : Val := .map [("out", false, .call .apply [d.term, e])] none false
```

The hole stands for what the value writes, read as data: an address
as its text, and a float written as a whole number as an integer. The
expression reads nothing else of the document, and what `out` writes,
its own annotations written in turn, is the value's writing. Write
`custom.aontu`:

<!-- test: scenario custom -->
<!-- test: file custom.aontu -->
```aontu
fs: etc: {}
up: path($.fs.etc) & gen({ form:"key" custom:"urn:node:" + _ })
price: 24 & gen({ places:2 as:"string" custom:"EUR " + _ })
tags: ["a" "b"] & gen({ custom:join(_, ",") })
note: "" & gen({ empty:"omit" custom:upper(_) })
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu custom.aontu
{
  "fs": {
    "etc": {}
  },
  "price": "EUR 24.00",
  "tags": "a,b",
  "up": "urn:node:etc"
}
```

`note` writes `""`, and `empty:"omit"` reads what the expression
writes, so it's left out. Rows cw0 on of
[`test/spec/def-custom.tsv`](../test/spec/def-custom.tsv) hold both
engines to the definition on what `custom` writes, and rows anc0 on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) on how `vet`
reads it: as any option, without evaluating it.

## 15. Where the definition and the engines differ

Both engines' test suites run the rows the definition generates, as
step 17 shows. [`spec/ledger.tsv`](../spec/ledger.tsv) lists each row
the engines don't answer as the definition does, with the answer each
side gives, which side changes, and why. It holds none: the last
fifteen were step 9's document in three orders, and they left it when
both engines came to read a path that reaches itself through other
paths as a recursion, as they read a name. This step keeps the
differences that were there, and the corners no generated row holds to
one answer.

In some, the engines admitted what the definition refuses, and have
since closed the difference. No meet with `string` admits `""`:

<!-- test: quote spec/Aontu/Order.lean -->
```lean
/-- `string & empty()` admits `""`, which `string` refuses, so it is no
meet with `string`: no meet with `string` admits `""`. It is a form of
its own. -/
theorem no_meet_with_string_admits_empty (env : Env) (root : Data) (b : Val) :
    ¬ Admits env root (.meet .string b) (.str "") := by
  intro h
  cases h with
  | meet hs _ => cases hs with | string hne => exact hne rfl
```

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `string & (string & empty())` refuses `""`: a `string` keeps its
non-emptiness whatever it meets. -/
example : ¬ Instance .empty (.meet .string .anyString) (.str "") :=
  fun ⟨_, h⟩ => no_meet_with_string_admits_empty _ _ _ h
```

Write `waiver.aontu`:

<!-- test: scenario differ -->
<!-- test: file waiver.aontu -->
```aontu
v: string & (string & empty()) & ""
```

and run it:

<!-- test: run -->
```sh
$ aontu -c waiver.aontu
{"v":string&""}
```

The `""` comes back refused, `string&""`, and evaluation fails on it
with `string_empty`. Both engines once gave `""` back: they let the
`empty()` beside one `string` lift the other's non-emptiness, which a
greatest lower bound can't do. They now read `string & empty()` as the
definition does, a kind of its own, and meet it with `string` as
`string`. An `empty()` reads as part of that kind only where a
conjunction writes it beside a `string`. In another statement, outside
a parenthesised group, or behind a name or a path, it lifts nothing.
The ten rows of
[`test/spec/def-fragment.tsv`](../test/spec/def-fragment.tsv) that hold
the case have left the ledger.

Where the two engines differ from each other, the definition decides
which changes. `[*1] | [1]` has two arms that single out `[1]`, and
neither is preferred, so the disjunction singles out `[1]`:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `[*1] | [1]` singles out `[1]`, as Go answers and TypeScript does not:
both arms generate `[1]`, and neither is preferred. -/
example : output (.or [(0, .list [.pref 1 (.lit (.num (.integer (.of 1))))] none true),
    (0, .list [.lit (.num (.integer (.of 1)))] none true)]) = some (.list [.integer 1]) := rfl
```

Go answers so, and TypeScript answers `disjunct_no_gen`, collapsing
arms alike as written and not arms alike in what they single out.
`genVals` keeps such a value out of the rows until the ports agree.

The definition once couldn't tell a `nil` written from a `nil`
computed, where the engines answer them apart. A schema `{x: nil}` is
`invalid` in both engines and a schema `{x: 1 & 2}` is `error`. Under
an optional key, `{x?: nil}` against `{}` is `valid` in both, the key
forbidden, and `{x?: 1 & 2}` is `error`, a contradiction. Ruling 54
settled it the engines' way, and step 14's `illFormed` reads it so: the
`nil` a document writes stands, and the `nil` a conflict makes doesn't.

A seal survives a meet. `close([1, 2])` refuses `[1, 2, 3]`, so no meet
with it admits `[1, 2, 3]`:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `close([1, 2]) & [&: integer]` refuses `[1, 2, 3]`: a seal fixes the
length, and no meet admits what a side refuses. -/
example : ¬ Instance .empty
    (.meet (.list [.lit (.num (.integer (.of 1))), .lit (.num (.integer (.of 2)))] none true)
      (.list [] (some .integer) false))
    (.list [.integer 1, .integer 2, .integer 3]) := by
  rintro ⟨-, h⟩
  cases h with
  | meet h _ => cases h with | list _ hseal _ _ => exact absurd (hseal rfl rfl) (by decide)
```

Write `sealed.aontu`:

<!-- test: file sealed.aontu -->
```aontu
v: close([1 2]) & [&: integer]
```

and `three.aontu`:

<!-- test: file three.aontu -->
```aontu
v: [1 2 3]
```

Now vet it:

<!-- test: run -->
```sh
$ aontu vet sealed.aontu three.aontu
verdict: invalid

$.v.2: closed [conflict]
  [aontu/closed]: Cannot resolve value at path $.v.2
  data: three.aontu:1:9 (3)
$ echo $?
1
```

Both engines once admitted it: the open side's spread joined the sealed
list, and a sealed list with a spread has no fixed length, so the meet
admitted what one of its sides refuses, which no meet can. They now do
as step 10's `meetList` does, keeping the length and taking the spread
into each position. The last three rows of
[`test/spec/def-verdict.tsv`](../test/spec/def-verdict.tsv) carry the
case, `invalid` in every mode, and they have left the ledger.

A name declared as itself alone, `%U = %U`, is an `error` in the
definition, a schema that admits nothing, as step 8 proves, and
`%T = %T | 1` breaks the alias-cycle rule through `|` and is an `error`
too. Both engines once answered them by running out of steps or by
running the second arm. They now refuse both before evaluation, and the
six rows of [`test/spec/def-alias.tsv`](../test/spec/def-alias.tsv)
that hold them have left the ledger.

Two optional declarations of one key can't both hold:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{x?: string} & {x?: integer}` admits `{}`, where both engines answer
`error`. -/
example : Instance .empty
    (.meet (.map [("x", true, .string)] none false) (.map [("x", true, .integer)] none false))
    (.map []) :=
```

Write `contradiction.aontu`:

<!-- test: file contradiction.aontu -->
```aontu
v: { x?:string } & { x?:integer }
```

and `contradiction-data.aontu`:

<!-- test: file contradiction-data.aontu -->
```aontu
v: {}
```

Now vet it:

<!-- test: run -->
```sh
$ aontu vet contradiction.aontu contradiction-data.aontu
verdict: error

$.v.x: scalar-type [conflict]
  [aontu/scalar-type]: Cannot unify values at path $.v.x
  schema: contradiction.aontu:1:25 (integer)
  schema: contradiction.aontu:1:9 (string)
$ echo $?
4
```

What a meet admits is one question, and the verdict is another.
`Instance` reads a key that nothing can satisfy as a key that must be
absent, and so admits `{}`. Both engines answer `error`, a schema they
can't use, and the definition's verdict now answers `error` too: the
conflict the meet finds at `x` is a `nil` no document wrote, which
step 14's `illFormed` refuses.

A name that refers to itself through a trial alone, `%T = nof(0, %T)`,
breaks the alias-cycle rule and is an `error`, as `%T = %T` is: nothing
between the name and itself consumes data. Both engines once decided
the trial by running out of steps, answering `valid` or `invalid` as the
count fell. They now refuse it before evaluation, and the twenty-one
rows of [`test/spec/def-trial.tsv`](../test/spec/def-trial.tsv) that
hold seven such documents, `%T = when(%T, 1)` and
`%T = when(string, %T)` among them, have left the ledger.
In the same file, `must(1 & 2, "m")` is an `error` on both sides: a
conflict in a trial's own argument is the schema's error, as both
engines always answered and the definition came to. And a default a
trial refuses, `nof(1, 1, 2) & (*3 | 2)`, is a dead arm, so the
disjunction falls to `2` and the document is `valid`. Both engines once
left the disjunction generating nothing, `incomplete`, and now let it
fall as the definition does.

## 16. Trial schemas

A trial schema tries a term on a value and reads the answer either
way. `nof(n, c₁, …)` counts the branches that admit the value and holds
the count to `n`; `must(c, m)` holds the value to `c`; and
`when(c, t, e)` holds it to `t` where `c` admits it and to `e` where `c`
refuses it, an `e` not written passing; `contains(c, n)` counts the
members of a container `c` admits and holds the count to `n`,
`contains(c)` asking for at least one; and `rest(t, c₁, …)` holds each
member no cover evaluates to `t`. Each is a form of the syntax:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
  | nof (n : Val) (cs : List Val)           -- `nof(n, c₁, …, cₖ)`, the branches that admit counted by `n`
  | must (c : Val) (msg : String)           -- `must(c, "msg")`, which asks what `nof(1, c)` asks
  | when (c t : Val) (e : Option Val)       -- `when(c, t)` or `when(c, t, e)`: `t` where `c` admits, else `e`, or nothing
  | contains (c n : Val)                    -- `contains(c, n)`, the members `c` admits counted by `n`; `contains(c)` is `n = min(1)`
  | rest (t : Val) (cs : List (Option Val × Option Val × Option Val))  -- `rest(t, c₁, …)`: each member no cover evaluates held to `t`
```

A cover is a record of three trials, each written or not:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
/-- A cover of `rest`: its `if`, tried on the whole value, its `keys`,
tried on a member's key, and its `members`, tried on a member, each
written or not. -/
abbrev Cover := Option Val × Option Val × Option Val
```

and each has its rules in `Judge`:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A trial schema tries each branch on the value, as a term is tried,
  and counts those that admit it: `nof(n, c₁, …)` judges as `n` judges
  the count, an integer, and `must(c, m)` as `c` judges the value, which
  is what `nof(1, c)` asks. Each branch judges the value one way or the
  other, so a branch that judges it neither way, a name declared as
  itself alone, leaves the trial unjudged; a count no integer leaf holds
  is refused. -/
  | nof {b : Bool} {n : Val} {cs : List Val} {j : Data} {f : Val → Bool} {k : ℕ} (h : IntegerLeaf k) :
      (∀ c, c ∈ cs → Judge env root (f c) c j) → cs.countP f = k →
      Judge env root b n (.num (.integer ⟨k, h⟩)) → Judge env root b (.nof n cs) j
  | nofBig {n : Val} {cs : List Val} {j : Data} {f : Val → Bool} {k : ℕ} :
      (∀ c, c ∈ cs → Judge env root (f c) c j) → cs.countP f = k → ¬ IntegerLeaf k →
      Judge env root false (.nof n cs) j
  | must {b : Bool} {c : Val} {m : String} {j : Data} :
      Judge env root b c j → Judge env root b (.must c m) j
```

The rule reads each branch's own answer, `f c`, and counts the branches
whose answer is `true`. This is what step 2's second answer is for: a
rule of admission alone could not say that a branch refuses the value,
and Lean refuses a rule that mentions its own negation. A branch that
neither admits nor refuses the value, a name declared as itself alone,
leaves the trial without an answer, and a count no integer leaf holds is
refused. A conditional reads its condition's answer the same way, and
holds the value to the branch that answer picks:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A conditional holds the value to the branch its condition picks:
  where `c` admits the value, `when(c, t, e)` judges it as `t` does;
  where `c` refuses it, as `e` does; and an `e` not written admits it. -/
  | whenThen {b : Bool} {c t : Val} {e : Option Val} {j : Data} :
      Judge env root true c j → Judge env root b t j → Judge env root b (.when c t e) j
  | whenElse {b : Bool} {c t e : Val} {j : Data} :
      Judge env root false c j → Judge env root b e j → Judge env root b (.when c t (some e)) j
  | whenPass {c t : Val} {j : Data} :
      Judge env root false c j → Judge env root true (.when c t none) j
```

`contains(c, n)` counts as `nof` does, over the members of the value
rather than over branches: each member is tried alone by `c`, and `n`
judges the number admitted, an integer. A scalar has no members and is
refused:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- `contains(c, n)` judges a list or a map as `n` judges the number of
  its members `c` admits, an integer, each member tried alone. A scalar
  has no members, so `contains` refuses it, as it refuses a count no
  integer leaf holds. -/
  | contains {b : Bool} {c n : Val} {j : Data} {ms : List Data} {f : Data → Bool} {k : ℕ} (h : IntegerLeaf k) :
      j.members = some ms → (∀ x, x ∈ ms → Judge env root (f x) c x) → ms.countP f = k →
      Judge env root b n (.num (.integer ⟨k, h⟩)) → Judge env root b (.contains c n) j
  | containsNone {c n : Val} {j : Data} : j.members = none → Judge env root false (.contains c n) j
```

`rest(t, c₁, …)` reads the members no cover evaluates and holds each to
`t`. A cover applies where its `if`, tried on the whole value, admits
it, or where it has none; an applying cover evaluates a member its
`keys` admits by key, or its `members` admits. The rule takes each
trial's answer as a function of the cover, as `nof` takes a branch's,
and reads the covers through them:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
/-- Whether some cover evaluates the member `x` under the key `k`, the
covers' trials answered by `gc`, `gk` and `gm`. -/
def evaluatedBy (cs : List Cover) (gc : Cover → Bool) (gk : Cover → String → Bool) (gm : Cover → Data → Bool)
    (k : String) (x : Data) : Bool :=
  cs.any fun c => coverApplies c (gc c) && (coverHolds c.2.1 (gk c k) || coverHolds c.2.2 (gm c x))
```

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- `rest(t, c₁, …)` holds each member no cover evaluates to `t`. A
  cover applies where its `if`, tried on the whole value, admits it, or
  where it has none, and evaluates a member its `keys` admits by key or
  its `members` admits; each trial answers one way or the other. A
  scalar has no members, so `rest` admits it. -/
  | rest {b : Bool} {t : Val} {cs : List Cover} {j : Data} {ns : List (String × Data)}
      {gc : Cover → Bool} {gk : Cover → String → Bool} {gm : Cover → Data → Bool} {ft : Data → Bool} :
      j.named = some ns →
      (∀ c, c ∈ cs → ∀ v, c.1 = some v → Judge env root (gc c) v j) →
      (∀ c, c ∈ cs → ∀ v, c.2.1 = some v → ∀ k x, (k, x) ∈ ns → Judge env root (gk c k) v (.str k)) →
      (∀ c, c ∈ cs → ∀ v, c.2.2 = some v → ∀ k x, (k, x) ∈ ns → Judge env root (gm c x) v x) →
      (∀ k x, (k, x) ∈ ns → Judge env root (ft x) t x) →
      ns.all (fun m => evaluatedBy cs gc gk gm m.1 m.2 || ft m.2) = b →
      Judge env root b (.rest t cs) j
  | restNone {t : Val} {cs : List Cover} {j : Data} : j.named = none → Judge env root true (.rest t cs) j
```

A scalar has no members, and `rest` admits it where `contains` refuses
it: nothing is left over, where nothing is counted.

Eight theorems of `spec/Aontu/Trial.lean` say what the language's
decisions say of the trials. `must(c, m)` asks what `nof(1, c)` asks:

<!-- test: quote spec/Aontu/Trial.lean -->
```lean
/-- `must(c, m)` asks what `nof(1, c)` asks, whichever way the trial
comes out. -/
theorem judge_must_iff_nof {b : Bool} {c : Val} {m : String} {j : Data} :
    Judge env root b (.must c m) j ↔ Judge env root b (.nof (.lit (.num (.integer (.of 1)))) [c]) j := by
```

and `nof(0, c)` is the complement of `c`, which is how the `not` of JSON
Schema reads:

<!-- test: quote spec/Aontu/Trial.lean -->
```lean
/-- `nof(0, c)` is the complement of `c`, which is how JSON Schema's
`not` reads: it admits what `c` refuses and refuses what `c` admits. -/
theorem judge_nof_zero {b : Bool} {c : Val} {j : Data} :
    Judge env root b (.nof (.lit (.num (.integer (.of 0)))) [c]) j ↔ Judge env root (!b) c j := by
```

A conditional holds the value to the branch its condition picks, an
`else` not written reading as `any`:

<!-- test: quote spec/Aontu/Trial.lean -->
```lean
/-- A conditional holds the value to the branch its condition picks:
where `c` admits it, `when(c, t, e)` judges it as `t` does; where `c`
refuses it, as `e` does, an `e` not written reading as `any`. -/
theorem judge_when_iff {b : Bool} {c t : Val} {e : Option Val} {j : Data} :
    Judge env root b (.when c t e) j ↔
      (Admits env root c j ∧ Judge env root b t j) ∨
        (Refuses env root c j ∧ Judge env root b (e.getD .any) j) := by
```

and `when(c, nil)` refuses every value `c` admits, `nil` being the
false schema in a branch:

<!-- test: quote spec/Aontu/Trial.lean -->
```lean
/-- `when(c, nil)` refuses every value `c` admits: `nil` is the false
schema in a branch. -/
theorem when_nil_refuses {c : Val} {e : Option Val} {j : Data} (h : Admits env root c j) :
    Refuses env root (.when c .nil e) j :=
  .whenThen h .nil
```

A count over a container with no members is a count of none, and a
scalar, which has no members, is refused:

<!-- test: quote spec/Aontu/Trial.lean -->
```lean
/-- `contains(c, n)` over a list with no members judges as `n` judges
`0`: nothing is admitted where nothing is tried. -/
theorem judge_contains_empty {b : Bool} {c n : Val} :
    Judge env root b (.contains c n) (.list []) ↔ Judge env root b n (.num (.integer (.of 0))) := by
```

<!-- test: quote spec/Aontu/Trial.lean -->
```lean
/-- A scalar has no members, so `contains` refuses it. -/
theorem contains_refuses_scalar {c n : Val} (s : Scalar) : Refuses env root (.contains c n) s.data :=
  .containsNone (by cases s <;> rfl)
```

And `rest` admits a scalar, where with `nil` and no cover it admits a
container only where it has no members:

<!-- test: quote spec/Aontu/Trial.lean -->
```lean
/-- A scalar has no members, so `rest` admits it: nothing is left over. -/
theorem rest_admits_scalar {t : Val} {cs : List Cover} (s : Scalar) : Admits env root (.rest t cs) s.data :=
  .restNone (by cases s <;> rfl)
```

<!-- test: quote spec/Aontu/Trial.lean -->
```lean
/-- `rest(nil)` with no cover admits a container exactly where it has no
members: nothing evaluates any, and `nil` holds none. -/
theorem rest_nil_closes {j : Data} {ns : List (String × Data)} (hm : j.named = some ns) :
    Admits env root (.rest .nil []) j ↔ ns = [] := by
```

The checker counts the branches it answers `true`, and holds the count
to `n` as it holds a size to `len`'s term; a conditional it decides by
its condition's answer, an `else` not written answering `true` as a
spread not written does; `contains` it decides by counting the members
its term admits, as `nof` counts branches; and `rest` by asking of each
member whether some cover evaluates it, else whether `t` admits it:

<!-- test: quote spec/Aontu/Check.lean -->
```lean
  | .nof n cs, j =>
    if h : IntegerLeaf (countWith u cs j) then checkWith u none n (.num (.integer ⟨countWith u cs j, h⟩))
    else false
  | .must c _, j => checkWith u none c j
  | .when c t e, j => if checkWith u none c j then checkWith u none t j else checkSpreadWith u e j
  | .contains c n, j => match j.members with
    | some ms =>
      if h : IntegerLeaf (ms.countP fun x => checkWith u none c x) then
        checkWith u none n (.num (.integer ⟨ms.countP fun x => checkWith u none c x, h⟩))
      else false
    | none => false
  | .rest t cs, j => match j.named with
    | some ns => ns.all fun m => restEvaluatedWith u cs j m.1 m.2 || checkWith u none t m.2
    | none => true

/-- The branches of a trial that admit the datum, counted. -/
def countWith (u : String → Data → Bool) : List Val → Data → ℕ
  | [], _ => 0
  | c :: cs, j => (if checkWith u none c j then 1 else 0) + countWith u cs j
```

So `vet` decides a document with a trial inside a value:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{a: nof(1, integer, min(0))}`: a trial inside a value. -/
abbrev oneOf : Val :=
  .map [("a", false, .nof (.lit (.num (.integer (.of 1)))) [.integer, .min (.num (.integer (.of 0)))])] none false

set_option maxRecDepth 8192 in
/-- `-1` is an integer and not at least `0`: one branch admits it, and the
document is valid. -/
example : vet {} [] oneOf (.map [("a", .integer (-1))]) = .valid := by decide

set_option maxRecDepth 8192 in
/-- `3` is both, so two branches admit it, and the document is invalid. -/
example : vet {} [] oneOf (.map [("a", .integer 3)]) = .invalid := by decide
```

Write `nof.aontu`:

<!-- test: scenario nof -->
<!-- test: file nof.aontu -->
```aontu
negative: nof(1, integer, min(0)) & -1
half: nof(1, integer, min(0)) & 0.5
```

and run it:

<!-- test: run -->
```sh
$ aontu -c nof.aontu
{"half":0.5,"negative":-1}
```

`-1` is an integer below zero, and `0.5` at least zero but no integer,
so one branch admits each. `3` would be admitted by both, and `nof`
refuses it, as the second example proves.

A trial tries the value as admission does anywhere, so a disjunction
in a trial admits what any arm admits, whatever the arm's rank. Write
`arm-trial.aontu`:

<!-- test: file arm-trial.aontu -->
```aontu
some: contains(*{ b:1 }|{})
```

and `arm-trial-data.aontu`:

<!-- test: file arm-trial-data.aontu -->
```aontu
some: [{}]
```

and vet the data:

<!-- test: run -->
```sh
$ aontu vet arm-trial.aontu arm-trial-data.aontu
verdict: valid
```

The member `{}` doesn't carry `b`, and the arm `{}` admits it as
written, so `contains` counts it. The default `{b: 1}` picks what
evaluation writes, and takes no part in what the trial counts. The
rows `ta0` on of `test/spec/def-trial.tsv` hold both engines to this,
for `nof`, `must`, `when` and `rest` too.

A conditional `vet` decides the same way:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{a: when(string, "a")}`: a conditional inside a value. -/
abbrev ifThen : Val := .map [("a", false, .when .string (.lit (.str "a")) none)] none false

set_option maxRecDepth 8192 in
/-- `5` is no string, so the conditional, with no `else`, passes it. -/
example : vet {} [] ifThen (.map [("a", .integer 5)]) = .valid := by decide

set_option maxRecDepth 8192 in
/-- `"b"` is a string, and the `then` branch refuses it. -/
example : vet {} [] ifThen (.map [("a", .str "b")]) = .invalid := by decide

/-- The condition refuses `5`, and an `else` not written reads as `any`. -/
example : Admits .empty .null (.when .string (.lit (.str "a")) none) (.integer 5) :=
  judge_when_iff.mpr (.inr ⟨.stringNot (fun _ h => nomatch h), .any⟩)
```

and a count over members:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{a: contains(number)}`: a count over the members of a value. -/
abbrev someNumber : Val :=
  .map [("a", false, .contains .number (.min (.num (.integer (.of 1)))))] none false

set_option maxRecDepth 8192 in
/-- One member is a number, and the document is valid. -/
example : vet {} [] someNumber (.map [("a", .list [.integer 1, .str "x"])]) = .valid := by decide

set_option maxRecDepth 8192 in
/-- No member is, and the document is invalid. -/
example : vet {} [] someNumber (.map [("a", .list [.str "x"])]) = .invalid := by decide
```

and the members no cover evaluates:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{a: rest(nil, {keys: "a"})}`: the members no cover evaluates, held
to `nil`. -/
abbrev onlyA : Val :=
  .map [("a", false, .rest .nil [(none, some (.lit (.str "a")), none)])] none false

set_option maxRecDepth 8192 in
/-- The one member is under the key the cover evaluates, and the document
is valid. -/
example : vet {} [] onlyA (.map [("a", .map [("a", .integer 1)])]) = .valid := by decide

set_option maxRecDepth 8192 in
/-- A second member is evaluated by nothing, and `nil` refuses it. -/
example : vet {} [] onlyA (.map [("a", .map [("a", .integer 1), ("b", .integer 2)])]) = .invalid := by decide
```

Write `when.aontu`:

<!-- test: scenario when -->
<!-- test: file when.aontu -->
```aontu
text: when(string, "a", min(0)) & "a"
number: when(string, "a", min(0)) & 5
```

and run it:

<!-- test: run -->
```sh
$ aontu -c when.aontu
{"number":5,"text":"a"}
```

`"a"` is a string, so it must be `"a"`, and `5` isn't, so it must be at
least zero.

Two forms select by a value rather than try one. `match(s, p₁, r₁, …,
d?)` is the first result whose pattern admits the value the scrutinee
`s` generates, the default `d` where none does, and an error where
there is no default; `filter(s, c)` is the members of `s` that `c`
takes, each tried as written. Each is a form of the syntax,
`match` under the name `select`, since Lean keeps `match`:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
  | select (s : Val) (arms : List (Val × Val)) (d : Option Val)  -- `match(s, p₁, r₁, …, d?)`, the first `rᵢ` whose `pᵢ` admits the value of `s`, else `d`; Lean keeps `match`
  | filter (s c : Val)                      -- `filter(s, c)`, the members of the value of `s` that `c` admits
```

Neither is tried on a value: each is made once the document is read,
before the meet, by the value its scrutinee or source has settled. The
arms select as the language says, the first pattern the value
satisfies, the default, and `nil`, which no value satisfies, where there
is no default, so that no match and no default is an error of the
document:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- The result the arms select for the value `x`: the first whose
pattern admits it, the default where none does, and `nil`, which no
value satisfies, where there is no default: no match and no default is
an error of the document, not an empty answer. -/
def selectArm (ds : Decls) (x : Data) : List (Val × Val) → Option Val → Val
  | [], d => d.getD .nil
  | (p, r) :: arms, d => if checkR ds (ds.ownLengths p) x then r else selectArm ds x arms d
```

A scrutinee that generates nothing has no value to select by: a kind, a
bound, or a disjunction with no default among its arms. Ruling 87 has
the `match` take the arm no data could change. It reads the arms in
order, passes over one that shares nothing with the scrutinee, takes
one whose pattern every value of the scrutinee satisfies, and leaves
any other to the data. "Every value satisfies" is step 10's order, the
scrutinee below the pattern, and `leDecF` decides it, so each arm taken
comes with the proof that it holds, `leDecF_sound`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- The arm no data could change, for a scrutinee `s` that generates no
value (ruling 87). The arms are read in order: one that shares nothing
with the scrutinee, their meet dead, is passed over; one whose pattern
every value of the scrutinee satisfies, the scrutinee below the pattern
in the order as `leDecF` decides it, the riders around either read
through, since the order reads none (`ride_le_iff`), is taken; and any
other leaves the selection to the data, `none`. Past the last arm the
default stands, or `nil`. -/
def certainArm (ds : Decls) (s : Val) : List (Val × Val) → Option Val → Option Val
  | [], d => some (d.getD .nil)
  | (p, r) :: arms, d =>
    if (normaliseD ds (.meet s (ds.ownLengths p))).dead then certainArm ds s arms d
    else if (leDecF .empty 64 (normaliseD ds s).unride (normaliseD ds (ds.ownLengths p)).unride).isSome then some r
    else none
```

So `match(integer, integer, "number", string, "string", "unknown")` is
`"number"`, and a walk over a schema can name each field's kind, which
#938 asked for. `match(integer, 1, "one", integer, "number", "unknown")`
waits, since data of `1` would take its first arm, and so does an open
map at a sealed pattern, which data with one more key would fail.
`integer & min(1) | biginteger & min(1)` takes a `number` arm, each of
its arms below it, and waits at an `integer` one, which half of it
satisfies. Rows `ca0` on of `test/spec/def-path.tsv` hold the arms taken
and passed over. The rows of `test/spec/gen-match.tsv` under ruling 87
hold the ones that wait too, and both engines and the definition read
each of them alike.

A term reads with its selections made, where a `match` that waits
stays, and generates nothing. The reading carries `b`, the member a hole in a
template reads as, which step 27 covers, and `here`, the position a
term stands at, which step 29 covers:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- A term with its selections made, `b` the member a generator's
template is read for, which each hole in the template stands for, and
`here` the position the term stands at, where one is placed: each
`match` whose scrutinee generates a value is the result its arms select
for it. A `filter` whose source's normal form is a map or a list is the
members its condition takes as the terms they are (`filterTakes`, ruling
51), tried in the order `Val.members` reads them; one whose source is
otherwise a value that generates a container is the members whose data
its condition admits, as a term; and one whose source generates a
scalar, which has no members, is `nil`. A selection whose scrutinee
generates nothing is the result of the arm no data could change
(`certainArm`, ruling 87), and stays, and generates nothing, where the
data decides or a hole or a key nothing has bound stands in it; and so
does a `filter`
whose source generates nothing and is no map or list, or holds a form
no reading has made yet (`Val.unmade`). An `each` is the list of
its template read for each member of its data, in the order `Val.members`
reads them, less each reading that is absence or carries a mark of its
own, as a list holds no position for either, and `nil` where the data
is no bag or a marked reading is a conflict. A `pack` is the open map
of its template read for each member `Val.keyedMembers` reads, under the
member's key, the instances of a repeated key met, and `nil` where the
data is no bag or a list holds anything but a string. A `pack` with a key,
`pack(d, t, k)`, puts each member's instance under the string `k` is,
read by value (`Val.text?`), at the place the instance would
take under the member's own key or index (`Val.segMembers`), the
template read under that string, the instances of a repeated string met,
waits while any member's key waits, and for good where the data has a
member and the key reads the output it makes through a relative path,
which only such a key keeps, and is `nil` where a key is no string (task
C2, rulings 5 to 8). An `emit` is the
list of the pieces its table makes of each member of its selection, in
the order `Val.members` reads them, its `match`es read for no member and
its bodies for the member, each hole and each reference into the node
bound to it (`nodeRef`), each element of a body the table writes read
where its piece lands in the list (`emitTableD`, `emitElemsD`), and
stays as written, a call no reading makes, where a template lacks its
`match` or a list for its `body`, the selection is no bag, or a member
makes no pieces (`emitPlan`), and where no position places a `key(n)`
the table holds. A `maybe` is
what `maybeOf` makes of its argument, but one whose argument is an `at`,
which reads as a reference there (ruling 2 of C1): absence where the
`at`'s data is a reference that names nothing, or an `at` that names
nothing so, or a step names nothing (`atMissD`), and one that holds
such an `at` at a side of a meet, in an arm or under a rider is what
`maybeAtOf` makes of it; a call, a generator, a
selection or a `filter` that takes absence is absence, as a list holds
no position for an element that is absence, nor for one a mark of its
own, `hide()` or `type()`, leaves out, each element after
it read at the index it takes, though a list whose marked element is a
conflict, alone or met with the list's spread, is `nil` where it stands
(`Decls.markClashes`). A call or a generator
handed a reference that names nothing yet (`Val.pending`) waits, as a
later round of the paths may declare it. Any other call, its
arguments resolved, is the term `callTerm` makes of it. What a call, a selection,
a `filter` and a generator make carries the moves the values they read
hold (`Val.rideMoves`), so that a `move` another form reads still hides
its source, as both ports make it, but a call whose value holds its
argument already (`Fn.holdsArg`). A spread binds no hole and no
generator binds one in a spread's template, so a hole there is one
nothing binds (ruling 34), and a `filter`'s condition and a template
are read for their own members, so none of them is read for `b`. Each `key(n)` reads `here`, by
`keyUpAt`: a template stands at the position its instance lands at, the
member's index or key below the call, and a `filter`'s condition where
the member it tries lands, under its key or at the index it takes among
those kept. A term read with no position keeps its keys as written, and
a selection whose arms hold a key, a call or a generator whose arguments
hold one, and a `filter` whose condition does, or holds a relative path
an `emit`'s table keeps (`Val.holdsUp`), stay as written
too, so that a path copies them to be read where it lands, but a
`relate`, whose value no argument decides. A size over a term
outside `len`'s domain (`Val.unsized`) is the atom that admits nothing,
as a bound over one is (`bndOf`), so that both refuse at the meet. A
size and the count of `nof` and of `contains` read by value
(`Decls.byValue`), and are `nil` where they still hold a choice
(`Decls.choiceArg`), as both ports refuse one. A
trial both ports build as they read it is `nil` where an argument they
read then holds a conflict anywhere (`Decls.clashes`): a size, `must`'s
condition and the count of `nof` and of `contains`; and so are a
`filter` whose source and a selection whose scrutinee holds one, or is
dead, written `nil` or not. So such a trial is an error where it stands, an arm holding it drops,
and a spread holding it refuses each member it's tried on. So is a call
whose argument holds an output annotation and a conflict
(`Decls.argClashes`), as `upper("a" & gen({keys: "camel"}))` is. An argument a
trial tries against a value instead, a branch of `nof`, `when`'s three
and the conditions of `contains` and `filter`, admits nothing where it
holds a conflict anywhere (`Decls.tried`), as one at its top does. A
`match` whose scrutinee generates a value reads as `selectRead` reads
it, and a `nof`, a `must` and a `when` as `waitOr` does: one that tries
a call that waits is the term that waits (`Val.waiting`), so that it
neither admits nor refuses (#432). -/
def resolveD (ds : Decls) (b : Option Val) (here : Option (List Step)) : Val → Val
  | .select s arms d =>
    let s' := resolveD ds b here s
    let arms' := resolvePairs ds b here arms
    let d' := resolveSpread ds b here d
    if ds.clashes s' then .nil else
    match outputD ds s' with
    | some x => selectRead ds here x s' arms' d'
    | none =>
      if (normaliseD ds s').isAbsent then .absent else if (normaliseD ds s').dead then .nil
      else if s'.unbound || unboundPats arms' || callPairs arms' || here.isNone && keyPairs arms'
      then .select s' arms' d'
      else match certainArm ds s' arms' d' with
        | some r => r.rideMoves s'.moves
        | none => .select s' arms' d'
  | .filter s c =>
    let s' := resolveD ds b here s
    if ds.clashes s' then .nil else
    if here.isNone && (c.holdsKey || c.holdsUp) then .filter s' c else
    if ds.filterWaits s' c then
      if (normaliseD ds s').isAbsent then .absent else if (normaliseD ds s').dead then .nil
      else .filter s' (resolveD ds none none c)
    else
    match (normaliseD ds s').unride with
    | .map fs _ _ => (Val.map ((filterFields ds fs).filterMap fun m =>
        if filterTakes ds (ds.tried (stepped here (.seg (.key m.1)))
            (resolveD ds (some (Val.bindIn b m.2)) (stepped here (.seg (.key m.1))) c)) m.2
        then some (m.1, false, m.2) else none) none false).rideMoves s'.moves
    | .list items _ _ => (Val.list (keptTerms (fun i v =>
        filterTakes ds (ds.tried (stepped here (.seg (.idx i)))
          (resolveD ds (some (Val.bindIn b v)) (stepped here (.seg (.idx i))) c)) v) 0 (filterItems items))
        none false).rideMoves s'.moves
    | _ =>
    match genD ds s' with
    | some (.map fs) => (keptFields (normaliseD ds s').unride (fs.filter fun m =>
        checkR ds (ds.ownLengths (ds.tried (stepped here (.seg (.key m.1)))
          (resolveD ds (some (Val.bindIn b m.2.term)) (stepped here (.seg (.key m.1))) c))) m.2)).rideMoves s'.moves
    | some (.list xs) => (keptElems (normaliseD ds s').unride (fun i x =>
        checkR ds (ds.ownLengths (ds.tried (stepped here (.seg (.idx i)))
          (resolveD ds (some (Val.bindIn b x.term)) (stepped here (.seg (.idx i))) c))) x) xs).rideMoves s'.moves
    | some _ => .nil
    | none => .filter s' (resolveD ds none none c)
```

A `match` selects by what its scrutinee outputs, as `outputD` reads
it, so its arms never see a `type()` or `hide()` member the scrutinee
carries: `match({a: 1, z: type(number)}, {a: 1}, {y: 1}, {y: 2})`
takes the first arm though `z` is open, as both engines take it. Rows
`os24` to `os32` of `test/spec/def-path.tsv` hold the scrutinee written
in place. Both engines still try a pattern that seals the map, or that
names the marked member, against that member, where the definition
reads the output alone, #965. A path copies its target without its
marks, so `match($.w, …)` over `w: {a: 1, z: type(number)}` reads `z` as
an open `number`, a scrutinee that generates nothing. It takes the arm
`{a: 1}`, which every value it admits satisfies, and waits at
`{a: 1, z: 5}`, which narrows `z`. The checker can't read a marked
member through a path, so no row holds that case.

A made `filter` tries each child as written, as ruling 51 asks, and
holds each child its condition takes as the child itself: the member
the source's normal form holds under its key, or the element at its
position. The condition takes a child where their meet narrows
nothing, so that every value the child admits is one the condition
admits, and a disjunction with no preference among its arms where the
meet leaves an arm, as both engines try a child:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def filterTakesArm (ds : Decls) (c v : Val) : Bool :=
  let met := normaliseD ds (meetD ds c v)
  !met.dead &&
    match (normaliseD ds v).unride.kindless, met.unride.one.kindless with
    | .or _, w => (normaliseD ds v).unride.kindless.admitAlike ds w
    | _, .or arms => arms.any fun a => (normaliseD ds v).unride.kindless.admitAlike ds a.2.unride.one.kindless
    | _, w => (normaliseD ds v).unride.kindless.admitAlike ds w
```

The condition takes a disjunction that prefers an arm one arm at a time,
each read through `Val.unranked` as preferring nothing, since the meet
stacks a rank on the preferred arm and so is no longer alike the child:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def filterTakes (ds : Decls) (c v : Val) : Bool :=
  !(normaliseD ds (meetD ds (ds.ownLengths c) v)).dead && ((normaliseD ds v).freeChoice ||
    match (normaliseD ds (normaliseD ds v).unranked).unride.kindless with
    | .or arms => arms.all fun a => filterTakesArm ds (ds.ownLengths c) a.2
    | _ => filterTakesArm ds (ds.ownLengths c) v)
```

So `filter({a: *1 | 2, b: 2 | *1, c: 1}, *1 | 2)` keeps all three
members, as both engines do, which #963 asked for. Rows `fq0` on and
`fr0` on hold the definition and both engines to it.

So `filter({x: integer}, any)` keeps `x: integer` for the data to
meet, and `filter({x: integer}, 1)` drops it, since `integer` admits
values `1` doesn't. A bound inside the condition's looser bound stays:
`filter({a: integer & min(3), c: 5}, min(1))` keeps `a`, since every
value `a` admits is at least `1`, though their meet writes both bounds.
Where the child and the meet aren't written alike, and neither is a
disjunction, the comparison asks the order of step 18:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def meetAlike (a b : Val) : Bool :=
  conjAlike a b ||
    match a, b with
    | .or _, _ | _, .or _ => false
    | _, _ => (leDecF .empty 64 a b).isSome
```

A tighter condition narrows, so `filter({a: min(1)}, min(3))` drops
`a`, and so does `filter({a: number}, integer)`. `filterTakes`
compares a disjunction arm by arm. `b: filter({x: *1 | 2}, any) & {x: 2}` is
`{"b": {"x": 2}}`, while `filter({x: *1 | 2}, 1)` drops `x`, whose
preference admits `2`. A link in a child the condition keeps sends its
template, while one in a child it drops sends none, as in both engines.
A child that holds a call or a selection no reading has made yet, and
so generates nothing, leaves the `filter` waiting (`Decls.filterWaits`),
as both engines wait for their source to settle. So does a condition that
writes a path no round has read yet (`Val.unread`): beside `k: 2`,
`filter([1, 2], $.k)` would keep no element in the first round, and a
`match` over it would take its default. Where a source's
normal form is no map or list, as a preference between two maps is,
the data the source generates decides what the `filter` keeps
(`keptFields`, `keptElems`). Rows fk0 to fk20
and ft0 to ft44 hold both engines to it, and rows tb0 on of
`test/spec/def-trial.tsv` a bound inside a looser one.

Both engines read some of a trial's arguments as they build the trial,
and a conflict there makes the trial a conflict where it stands: a
size, the condition of `must`, the count of `nof` and of `contains`,
the source of `filter` and the scrutinee of `match`. So the reading
makes such a trial `nil`. Under a key, at an optional key, in a
generator's instance and in a body nothing reads, `must(1 & 2, "m")` is
an `error`, as both engines answer. In an arm it drops, so
`must(1 & 2, "m") | 4` admits `4`, and in a spread it refuses only a
member it's tried on. The arguments both read later, against a value,
are read as before: `when(1 & 2, 1)` stands, and `nof(1, 1 & 2)`
refuses `1` (#525). An argument that writes a path no round has read yet
holds no conflict until a round reads it.

A conflict anywhere in such an argument makes the trial one too, not
only at its top. So `must({b?: 1 & 2}, "m")`, with a
conflict at an optional member, is an `error`, and so is
`must(len(1) & [1, 2], "m")`, whose list is too long for its size: a
conflict the meet finds, which the staged normal form reads as `nil`
(`Val.staged`). A preference clash, a size that holds a choice and a
call the reading couldn't make count too, as anywhere in a schema:
the argument's staged normal form doesn't stand (`Val.illFormed`).
The conflict in a spread still refuses only a member it's tried on, so
`must({&: 1 & 2}, "m")` refuses `{"x": 1}` and admits `{}`, and an arm
that holds one drops, so `must({x: 1} | {x: 1, b?: 1 & 2}, "m")`
admits `{"x": 1}`. Both engines still read the other arguments later,
so `when({b?: 1 & 2}, {x: 1})` stands. Rows `td0` on of
`test/spec/def-trial.tsv` hold both engines to it.

An argument a trial tries against a value, a branch of `nof`, `when`'s
condition and branches and the conditions of `contains` and `filter`,
reads a conflict anywhere in it as one at its top: the whole argument
admits nothing (`Decls.tried`). So `nof(1, {b?: 1 & 2}, {x: 1})`
admits `{"x": 1}`, one branch counting, `when({b?: 1 & 2}, {x: 1})`
never applies its branch, and `contains({b?: 1 & 2}, 1)` counts no
member. A call the reading couldn't make, a list too long for its size
and a preference clash count too, as they do in an argument the engines
read as they build the trial, and a written `nil` still stands, so
`nof(0, {b?: nil})` refuses `{"x": 1}`. An argument that computes with
a key no position places yet stays as written until it lands. Both engines
answer each as the definition does, in rows `td93` to `td95` and `tl0`
on of `test/spec/def-trial.tsv`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.tried (ds : Decls) (here : Option (List Step)) (v : Val) : Val :=
  if here.isNone && v.holdsKey then v else if ds.clashes v then .nil else v
```

A written `nil` stands there. Both engines read a size, a condition of
`must` or a count written as `nil` as a value that admits nothing, so `must(nil, "m")`
and `len(nil)` refuse `1`. So does `must(nil & 1, "m")`: a written
`nil` met with a value is still one, by ruling 54. A bound or a size
around it in the argument changes nothing, so
`contains(any, min(nil & 1))` refuses `[1]`. A choice beside a written
`nil` is still no argument for a bound, so `neq(nil, 1 | 2)` is an
error, as `neq(1, 1 | 2)` is. Both engines answer these as the
definition does, in rows `nl111` on of `test/spec/def-path.tsv`. A
`filter` over `nil` and a `match` on it are errors, as any dead source
or scrutinee is:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.clashes (ds : Decls) (v : Val) : Bool :=
  !v.unread && ((normaliseD ds v).staged ds).illFormed
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .nof n cs =>
    if ds.clashes (resolveD ds b here n) then .nil
    else waitOr here (resolveD ds b here n :: (resolveItems ds b here cs).map (ds.tried here))
      (if ds.choiceArg (resolveD ds b here n) then .nil
       else .nof (ds.byValue (resolveD ds b here n)) ((resolveItems ds b here cs).map (ds.tried here)))
  | .must c m =>
    if ds.clashes (resolveD ds b here c) then .nil
    else waitOr here [resolveD ds b here c] (.must (resolveD ds b here c) m)
  | .when c t e =>
    waitOr here (ds.tried here (resolveD ds b here c) :: ds.tried here (resolveD ds b here t) ::
        ((resolveSpread ds b here e).map (ds.tried here)).toList)
      (.when (ds.tried here (resolveD ds b here c)) (ds.tried here (resolveD ds b here t))
        ((resolveSpread ds b here e).map (ds.tried here)))
  | .contains c n =>
    if ds.clashes (resolveD ds b here n) then .nil
    else waitOr here [ds.tried here (resolveD ds b here c), resolveD ds b here n]
      (if ds.choiceArg (resolveD ds b here n) then .nil
       else .contains (ds.tried here (resolveD ds b here c)) (ds.byValue (resolveD ds b here n)))
```

`waitOr` holds a `nof`, a `must`, a `when` or a `contains` whose argument
still waits for an operand, and a `rest` and a `len` the same way, which
the section on `+` below covers.

A size and the count of `nof` and of `contains` read by value, by ruling
133, as an operand of `+` does, so `len(*2)` admits a length of two and
no other, and so does `len($.n)` over `n: *2`. One that still holds a
choice read so is `nil`, as both engines refuse `len(*2 | integer)`.
The meet takes a size into a literal beside it, so
`"ab" & len(*2 | integer)` leaves no size in normal form for
`Val.illFormed` to read, and the refusal falls here instead. A term that
holds no choice stays as it stands, so a count such as `min(1)` is the
constraint it was:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.choiceArg (ds : Decls) (c : Val) : Bool := (normaliseD ds c).operand.choiceLeft
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.byValue (ds : Decls) (c : Val) : Val :=
  if (normaliseD ds c).choiceLeft then (normaliseD ds c).operand else c
```

Below the top of `must`'s condition a written `nil` stands as it does
anywhere, so `must({b?: nil}, "m")` admits `{"x": 1}` and refuses
`{"b": 1}`, as both engines answer. Rows `tn0` on hold it. An arm that
holds a written `nil` refuses, so `must({x: 1} | {x: nil}, "m")` admits
`{"x": 1}`, and outside `must` too, as rows `nl204` on of
`test/spec/def-path.tsv` show. Both engines drop such an arm once the
data meets it, as #907 asked. A path in the condition
into the value under trial, `$.v.name` under `v`, reads the field as
the rest of the document settles it, as the section on paths below
says, so `must({x: upper($.v.name)}, "m")` admits
`{"x": "A", "name": "a"}` and refuses `{"x": "B", "name": "a"}`. A
relative path reads where it stands, so `.name` in the condition's `x`
reads the same field, and `must({x: .name}, "m")` refuses
`{"x": "B", "name": "a"}`. Both engines read such a path the same way,
absolute or relative, as #895 and #917 asked, and rows `sr0` on of
`test/spec/def-path.tsv` hold it.

Read with no position, as the schema's own tree is, a call whose
arguments hold a `key(n)` stays as written, so that a path copies it to
be read where it lands. A `relate` is made all the same,
since no argument decides a link's value, so that the link's address is
there for its flow to read:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def callRest (ds : Decls) (here : Option (List Step)) (f : Fn) (rs : List Val) : Val :=
  if here.isNone && keyItems rs && f != .relate then .call f rs
  else if rs.any (fun a => (normaliseD ds a).isAbsent) then .absent
  else if rs.any (·.pending ds) then .call f rs
  else if rs.any ds.argClashes then .nil
  else if f.holdsArg then callTerm ds f (ds.argArms f rs)
  else (callTerm ds f (ds.argArms f rs)).rideMoves (rs.flatMap Val.moves)
```

A call whose argument holds an output annotation and a conflict is
`nil` (`Decls.argClashes`), as step 14 explains. `argArms` is step 21's
reading of a choice settled to one arm, for a call that reads values.

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- How a document reads: its term expanded and filled, with its
selections made and each key placed, the document standing at the top,
and the directives on its places read again (`Val.directed`), so that a
bare `close()` seals what a call makes at its place (ruling 121), and
one a call's template writes seals where the template lands. -/
def Decls.readR (ds : Decls) (S : Val) : Val := (resolveD ds none (some []) (ds.read S).filled).directed
```

Step 14's `Vet` reads the schema so, and three theorems say what the
language says of the selection:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- The first pattern the scrutinee's value satisfies selects its result. -/
theorem selectArm_first {ds : Decls} {x : Data} {p r : Val} {arms : List (Val × Val)} {d : Option Val}
    (h : checkR ds (ds.ownLengths p) x = true) : selectArm ds x ((p, r) :: arms) d = r := by
  simp [selectArm, h]
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- The default answers where no pattern is satisfied, and where there is
none the selection is `nil`: an error, not an empty answer. -/
theorem selectArm_default {ds : Decls} {x : Data} {d : Option Val} : selectArm ds x [] d = d.getD .nil := rfl
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- A `filter` read at a position over a list that holds no conflict
keeps the elements its condition takes as the terms they are, in their
order, but a marked one and absence, the condition read for each
element it tries, at the index the element takes among those kept,
carrying the moves its source holds. -/
theorem resolveD_filter_list {ds : Decls} {b : Option Val} {pos : List Step} {s c : Val}
    {items : List Val} {sp : Option Val} {cl : Bool}
    (hc : ds.clashes (resolveD ds b (some pos) s) = false)
    (hw : ds.filterWaits (resolveD ds b (some pos) s) c = false)
    (hl : (normaliseD ds (resolveD ds b (some pos) s)).unride = .list items sp cl) :
    resolveD ds b (some pos) (.filter s c) =
      (Val.list (keptTerms (fun i v =>
        filterTakes ds (ds.tried (stepped (some pos) (.seg (.idx i)))
          (resolveD ds (some (Val.bindIn b v)) (stepped (some pos) (.seg (.idx i))) c)) v) 0 (filterItems items))
        none false).rideMoves (resolveD ds b (some pos) s).moves := by
  rw [resolveD.eq_2]
  simp only [Option.isNone_some, Bool.false_and, Bool.false_eq_true, ite_false, hc, hw, hl]
```

So `vet` decides a document that selects:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `{z: match(1, integer, "small", string, "big")}`: a selection by the
value its scrutinee generates, made as the document is read. -/
abbrev sized : Val :=
  .map [("z", false, .select (.lit (.num (.integer (.of 1))))
    [(.integer, .lit (.str "small")), (.string, .lit (.str "big"))] none)] none false

set_option maxRecDepth 8192 in
/-- `1` is an integer, so the first arm is selected, and `"small"` is
what `z` must be. -/
example : vet {} [] sized (.map [("z", .str "small")]) = .valid := by decide
```

An eighth generated fragment, `lake exe oracle trials`, runs 266
documents with trials and selections inside values in the three modes: `nof` with each
kind of count, over kinds, literals, maps, lists and names, beside
literals, defaults and disjunctions, nested, through a recursive name;
`must`; and `when`, with and without an `else`, over scalars, maps and
lists, nested, beside the other forms, and through a name; and
`contains`, with each kind of count, over lists, maps and scalars,
nested, beside the other forms, and through a name; and `rest`, with
no cover and with covers of each field, over maps, lists and scalars,
beside the other forms, and through a name; and `match` and `filter`
over a literal scrutinee or source, each arm, the default, no default,
results that generate nothing or a map, beside the other forms, and
nested. Its 798 rows are
[`test/spec/def-trial.tsv`](../test/spec/def-trial.tsv), and two of
them:

<!-- test: quote test/spec/def-trial.tsv -->
```tsv
t0	verdict	"a": nof(1, string, number)	{"a": "x"}	{"verdict":"valid"}
```

<!-- test: quote test/spec/def-trial.tsv -->
```tsv
t6	verdict	"a": nof(1, string, number)	{"a": true}	{"verdict":"invalid"}
```

Both engines answer every row as the definition does, but for the
cases step 15 lists.

## 17. A checker, admitted by a proof

`Admits` is a statement, so Lean can't run it. Running needs an
algorithm, and `spec/Aontu/Check.lean` holds one, for every term that
reads no alias, no path, no pattern and no format but a scalar type's:

<!-- test: quote spec/Aontu/Check.lean -->
```lean
/-- The values `check` decides: those that read no alias, no path, no
pattern and no format but a scalar type's, so that what they admit
depends on no declaration, no root, and no predicate of the host's but
a grammar's. -/
inductive Val.Checkable : Val → Prop
  | integer : Checkable .integer
  | float : Checkable .float
  | biginteger : Checkable .biginteger
  | bigdecimal : Checkable .bigdecimal
  | number : Checkable .number
  | string : Checkable .string
  | anyString : Checkable .anyString
  | boolean : Checkable .boolean
  | mapKind : Checkable .mapKind
  | listKind : Checkable .listKind
  | pathKind : Checkable .pathKind
  | typedKind {t : ScalarType} : Checkable (.typedKind t)
  | lit {s : Scalar} : Checkable (.lit s)
  | addr {a : Addr} : Checkable (.addr a)
  | min {b : Bound} : Checkable (.min b)
  | max {b : Bound} : Checkable (.max b)
  | above {b : Bound} : Checkable (.above b)
  | beneath {b : Bound} : Checkable (.beneath b)
  | neq {vs : List Bound} : Checkable (.neq vs)
  | mulof {d : Number} : Checkable (.mulof d)
  | len {c : Val} : Checkable c → Checkable (.len c)
  | unique {k : Option String} : Checkable (.unique k)
  | formatTyped {g : String} {t : ScalarType} : ScalarType.ofGrammar? g = some t → Checkable (.format g)
  | grammar {g : String} : Checkable (.grammar g)
  | any : Checkable .any
  | absent : Checkable .absent
  | hole : Checkable .hole
  | nil : Checkable .nil
  | nothing : Checkable .nothing
  | map {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool} :
      (∀ k o v, (k, o, v) ∈ fs → Checkable v) → (∀ s, spread = some s → Checkable s) →
      Checkable (.map fs spread closed)
  | list {items : List Val} {spread : Option Val} {closed : Bool} :
      (∀ v, v ∈ items → Checkable v) → (∀ s, spread = some s → Checkable s) →
      Checkable (.list items spread closed)
  | or {arms : List (ℕ × Val)} : (∀ r a, (r, a) ∈ arms → Checkable a) → Checkable (.or arms)
  | pref {r : ℕ} {x : Val} : Checkable x → Checkable (.pref r x)
  | meet {a b : Val} : Checkable a → Checkable b → Checkable (.meet a b)
```

A pattern's predicate is opaque, so no algorithm can run it, and `re`
and `format` are outside the checker's reach as an alias is. The
format that names a scalar type's grammar is the exception: it reads
the type's grammar, `Host.scalar`, which answers `true` or `false`.

`check` returns `true` or `false`, where `Judge` is a statement. It
is `checkWith` with a hook that answers `false` for every name, and no
key, whose first cases are:

<!-- test: quote spec/Aontu/Check.lean -->
```lean
/-- Whether `v` admits `j`, computed: `v.atKeyO k` judged, with `k` the key a
spread is tried under, which the forms `atKey` reads through carry. -/
def checkWith (u : String → Data → Bool) (k : Option String) : Val → Data → Bool
  | .integer, j => match j with
    | .num (.integer _) => true
    | _ => false
  | .float, j => match j with
    | .num (.float _) => true
    | _ => false
  | .biginteger, j => match j with
    | .num (.biginteger _) => true
    | _ => false
  | .bigdecimal, j => match j with
    | .num (.bigdecimal _) => true
    | _ => false
  | .number, j => match j with
```

The rest of it takes one case for each form in the same way, and a
name goes to the hook. The key is the one a spread is tried under, which
step 19 reads; a spread passes it down, and `key`, `&`, a rider and a
`match` on `key` read it. Nothing in the code says that `check` and
`Judge` agree. One theorem does: the `Bool` the checker computes is the
judgement, so its `true` is admission and its `false` refusal, for
either `b`:

<!-- test: quote spec/Aontu/Check.lean -->
```lean
/-- `check` decides admission, and refusal, for every checkable value. -/
theorem check_iff {v : Val} (h : v.Checkable) (j : Data) {b : Bool} :
    check v j = b ↔ Judge env root b v j :=
```

`unique` asks whether two members are one value, which `Same` states
and `check` has to compute. `Data.same` computes it, beside its own
theorem:

<!-- test: quote spec/Aontu/Check.lean -->
```lean
theorem Data.same_iff : ∀ j j' : Data, j.same j' = true ↔ j.Same j'
```

With `check_iff` proved, an answer `check` computes is the definition's
answer:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `check` computes: `integer & min(3)` admits `7`. -/
example : check (.meet .integer (.min (.num (.integer (.of 3))))) (.integer 7) = true := by decide

/-- …and `{x: integer}` refuses `{}`. -/
example : check (.map [("x", false, .integer)] none false) (.map []) = false := by decide
```

`spec/Oracle.lean` uses `check` to write the engines' test rows. It
builds every term of the fragment up to one `&`, and two sets of values
to try each against:

<!-- test: quote spec/Oracle/Base.lean -->
```lean
def bases : List Val :=
  [.any, Val.void, .integer, .meet .number (.mulof (.integer (.of 1))), .string, .anyString,
    .min (.num (.integer (.of 0))), .min (.num (.integer (.of 3)))]

/-- `{"x": v}`, or `{"x"?: v}`. -/
def field (opt : Bool) (v : Val) : Val := .map [("x", opt, v)] none false

def level1 : List Val := bases ++ bases.flatMap fun v => [field true v, field false v]

def vals : List Val := level1 ++ level1.flatMap fun a => level1.map (.meet a)

def scalars : List Data :=
  [.null, .bool true, .integer 0, .integer 3, .integer (-1), .str "", .str "a"]

/-- The instances of the first 9,600 rows. -/
def first : List Data :=
  scalars ++ [.map []] ++ scalars.map (fun j => .map [("x", j)]) ++ [.map [("y", .integer 1)]]

/-- The instances of the rows after them, numbered on so that no earlier
row is renamed: two big decimals, one either side of three, a big
integer no double holds, and a list, each also under a key, written
`0d1.5`, `0d3.5`, `0d9007199254740993`, and `[1]`. -/
def more : List Data :=
  let xs : List Data :=
    [.num (.bigdecimal (.of 15 1)), .num (.bigdecimal (.of 35 1)),
      .num (.biginteger ⟨9007199254740993⟩), .list [.integer 1]]
  xs ++ xs.map (fun j => .map [("x", j)])

def instances : List Data := first ++ more
```

The oracle numbers the second set's rows after the first's, so adding
it renamed no row. The file proves that every term it builds is
checkable, and every instance is a value, so each answer is the
definition's:

<!-- test: quote spec/Oracle/Base.lean -->
```lean
/-- Every row's verdict is the definition's: `v` admits `j`, taken
whole, under no alias declaration. -/
theorem verdict_exact {v : Val} (hv : v ∈ vals) {j : Data} (hj : j ∈ instances) :
    check v j = true ↔ Instance Env.empty v j :=
  ⟨fun h => ⟨instances_wellFormed j hj, (check_iff (vals_checkable v hv) j).mp h⟩,
    fun h => (check_iff (vals_checkable v hv) j).mpr h.2⟩
```

It writes one row for each term and value, 14,400 in all, and both
engines' test suites run every row. Two of them, from
[`test/spec/def-fragment.tsv`](../test/spec/def-fragment.tsv):

<!-- test: quote test/spec/def-fragment.tsv -->
```tsv
c69	verdict	v: string	v: ""	{"verdict":["invalid","incomplete","error"]}
c70	verdict	v: string	v: "a"	{"verdict":"valid"}
```

A row holds a schema, a value, and the verdict `check` gives, and each
engine answers it with a plain `aontu vet`. The oracle writes a refusal
as the three verdicts it may be, since the definition answers admit or
refuse and no more. The second set's big integer is the first value to
tell `integer` from `number & mulof(1)`:

<!-- test: quote test/spec/def-fragment.tsv -->
```tsv
c9618	verdict	v: integer	v: 0d9007199254740993	{"verdict":["invalid","incomplete","error"]}
```

<!-- test: quote test/spec/def-fragment.tsv -->
```tsv
c9626	verdict	v: (number) & (mulof(1))	v: 0d9007199254740993	{"verdict":"valid"}
```

A second fragment, written by `lake exe oracle bounds`, takes the
bounds of step 4: each alone, each under a key, and eight of them met
pairwise, 115 terms against 30 values, as the first 3,450 rows of
[`test/spec/def-bounds.tsv`](../test/spec/def-bounds.tsv):

<!-- test: quote spec/Oracle/Bounds.lean -->
```lean
def boundBases : List Val :=
  [.above (.num one), .beneath (.num (.integer (.of 3))),
    .min (.str "b"), .max (.str "b"), .above (.str "b"), .beneath (.str "b"),
    .neq [.num one], .neq [.num one, .num (.integer (.of 3))], .neq [.num (.float (.dyadic 1 0))],
    .neq [.str "a"],
    .len (.lit (.num one)), .len (.min (.num one)), .len (.max (.num one)), .len .number,
    .len .float,
    .unique none, .unique (some "p")]
```

Two of its rows tell `neq(1.0)`, which excludes a float, from `neq(1)`:

<!-- test: quote test/spec/def-bounds.tsv -->
```tsv
b243	verdict	v: neq(1.0)	v: 1	{"verdict":"valid"}
```

<!-- test: quote test/spec/def-bounds.tsv -->
```tsv
b246	verdict	v: neq(1.0)	v: 1.0	{"verdict":["invalid","incomplete","error"]}
```

A third, `lake exe oracle choice`, takes the disjunctions and
preferences of step 12 over scalars, kinds, bounds, and sealed lists,
each alone and under an optional key: 52 terms against 22 values, the
1,144 rows of [`test/spec/def-choice.tsv`](../test/spec/def-choice.tsv).
Two of them:

<!-- test: quote test/spec/def-choice.tsv -->
```tsv
d48	verdict	v: *(1) | (2)	v: 2	{"verdict":"valid"}
d49	verdict	v: *(1) | (2)	v: 3	{"verdict":["invalid","incomplete","error"]}
```

The oracle writes each arm in parentheses, behind its stars, and a
sealed list as `close([…])`, which both engines read as the term.

Both engines answer every row of the three files as the definition
does, but for the cases step 15 lists.

The schema and the value are text, which `spec/Oracle/Print.lean`
writes. The printer is the oracle's and no part of the definition, and
no proof checks it: that an engine reads `v: 0d9007199254740993` as that
big integer is a claim about the engine's reader, which these rows
test.

### Names in the checker

The hook is answerable for a name at a datum no heavier than the one in
hand, and at one as heavy only where the name stands with no key and
no element between, which is where the checker asks:

<!-- test: quote spec/Aontu/Check.lean -->
```lean
/-- What the hook answers rightly, at a term and a datum: for a name it
is asked about, its answer is the judgement. -/
def HookOk (unfold : String → Data → Bool) (env : Env) (root : Data) (v : Val) (j : Data) : Prop :=
  ∀ k j', ((j'.weight < j.weight ∧ k ∈ v.refs) ∨ (j'.weight = j.weight ∧ k ∈ v.unguardedRefs)) →
    Judge env root (unfold k j') (.alias k) j'
```

With such a hook the checker judges every value that reads no path,
no pattern and no format but a scalar type's, names included, as the
definition does, and `check_iff` is the case of the hook that answers
`false` for every name:

<!-- test: quote spec/Aontu/Check.lean -->
```lean
/-- The values the checker decides, given a hook for the names: those
that read no path, no pattern and no format but a scalar type's. -/
inductive Val.CheckableA : Val → Prop
```

<!-- test: quote spec/Aontu/Check.lean -->
```lean
/-- The checker judges every value it can check as the definition does,
given a hook that is right where it is asked: its `true` is admission
and its `false` refusal. -/
theorem checkWith_judge {v : Val} (h : v.CheckableA) :
    ∀ j, HookOk u env root v j → Judge env root (checkWith u none v j) v j :=
```

<!-- test: quote spec/Aontu/Check.lean -->
```lean
/-- The checker decides admission, and refusal, for every value it can
check, given a hook that is right where it is asked. -/
theorem checkWith_iff {v : Val} (h : v.CheckableA) (j : Data) (hu : HookOk u env root v j) {b : Bool} :
    checkWith u none v j = b ↔ Judge env root b v j :=
  (checkWith_judge h j hu).toIff
```

Under the declarations of step 8 the hook unfolds a name to its
expanded body: against a lighter datum afresh, and against one as
heavy only while the name is not already being unfolded at that datum,
which a stack records.

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- The checker under the declarations, within `n` turns of unfolding. -/
def checkD (ds : Decls) : ℕ → List String → Val → Data → Bool
  | 0, _, _, _ => false
  | n + 1, stack, v, j =>
    checkWith (fun k j' =>
      match ds.env k with
      | some b =>
        if j'.weight < j.weight then checkD ds n [] (expand ds b) j'
        else if stack.contains k then false
        else checkD ds n (k :: stack) (expand ds b) j'
      | none => false) none v j
```

A name met again at the same datum with no key and no element between
would be a cycle the alias-cycle rule refuses, so under the rule the
stack holds each declared name at most once, and the turns a datum
needs can be counted:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- The turns a datum needs under a stack: one for each name a chain
with no key and no element between can hold, at each level of the
datum, and the names the stack has not yet taken. -/
def Decls.budget (ds : Decls) (j : Data) (stack : List String) : ℕ :=
  (j.weight + 1) * (ds.length + 1) + (ds.length - stack.length)
```

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- The checker under the declarations decides admission, and refusal,
for every value it can check, wherever the names keep the alias-cycle
rule. -/
theorem checkR_iff {ds : Decls} {root : Data} (hg : ds.Guarded) (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    {v : Val} (hv : v.CheckableA) (j : Data) {b : Bool} : checkR ds v j = b ↔ Judge ds.envE root b v j :=
```

The meet keeps a term the checker can read, since it builds its answer
from the pieces of its sides and the bodies it unfolds:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
/-- The normal form of a term the checker can read is one it can read. -/
theorem normaliseD_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) {v : Val}
    (hv : v.CheckableA) : (normaliseD ds v).CheckableA :=
```

So `vet_iff`, the theorem behind every verdict row, asks only that the
bodies and the schema read no path, no pattern and no format, which
`decide` settles from their text:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- `vet` computes `Vet`. -/
theorem vet_iff {m : Mode} {ds : Decls} {S : Val} {j : Data} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : (ds.readR S).CheckableA) (v : Verdict) : vet m ds S j = v ↔ Vet m ds S j v :=
```

## 18. What any `subsume` must answer

`⊑` quantifies over every value, of which there are infinitely many,
so no program computes it in general. The definition states instead
what an answer from `subsume` must respect:

<!-- test: quote spec/Aontu/Order.lean -->
```lean
/-- The answers `aontu subsume` gives about two documents that stand. -/
inductive Subsumption where
  | subsumes
  | doesNotSubsume
  | undecided

/-- The contract on an implementation: `subsumes` only where the order
holds, `doesNotSubsume` only where it fails, and `undecided` anywhere.
`Le` quantifies over every value, infinitely many, so the contract
says what a correct answer is and leaves how to reach one open. -/
def SubsumeCorrect (env : Env) (subsume : Val → Val → Subsumption) : Prop :=
  ∀ general specific,
    (subsume general specific = .subsumes → specific ⊑[env] general) ∧
    (subsume general specific = .doesNotSubsume → ¬ specific ⊑[env] general)
```

A `subsumes` must be true and a `doesNotSubsume` must be true, while
`undecided` is always allowed. The contract names no algorithm, and the
tour proves that a `subsume` that never commits meets it:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- One implementation: never commit. Correct, and useless. -/
def subsumeNever : Val → Val → Subsumption := fun _ _ => .undecided

example (env : Env) : SubsumeCorrect env subsumeNever := by
  intro _ _; simp [subsumeNever]
```

A wrong one fails it, and refuting it needs no engine run:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- A wrong one: it says `{x: any}` subsumes `{x?: any}`. -/
def subsumeWrong : Val → Val → Subsumption
  | .map [(_, false, _)] none false, .map [(_, true, _)] none false => .subsumes
  | _, _ => .undecided

/-- The definition refutes it, with `{}` as the witness, and no engine
run. -/
example : ¬ SubsumeCorrect .empty subsumeWrong := by
```

The witness is `{}`. `{x?: any}` admits it and `{x: any}` refuses it,
so `{x?: any}` isn't below `{x: any}`. Write `required.aontu`:

<!-- test: scenario contract -->
<!-- test: file required.aontu -->
```aontu
v: x: any
```

and `optional.aontu`:

<!-- test: file optional.aontu -->
```aontu
v: x?: any
```

Now ask both ways:

<!-- test: run -->
```sh
$ aontu subsume required.aontu optional.aontu
verdict: does_not_subsume

$.v.x: compat_required_added [compat]
  the general value requires this key; the specific value makes it optional, so instances without it are admitted
  expected: any
  actual:   any
  general: required.aontu:1:7 (any)
  specific: optional.aontu:1:8 (any)
$ echo $?
1
$ aontu subsume optional.aontu required.aontu
verdict: subsumes
```

The engine answers `does_not_subsume` where `subsumeWrong` answered
`subsumes`, and its finding gives the same reason: `{x?: any}` admits
instances without the key.

`aontu subsume` compares two documents, each with its own declarations,
so the order on documents reads each side as `vet` does, its term
expanded under the environment of its expanded bodies:

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
def InstanceD (ds : Decls) (S : Val) (j : Data) : Prop := Instance ds.envE (ds.readR S) j

/-- The order on documents: every instance of the specific document is
one of the general document, each read under its own declarations. -/
def LeD (dg : Decls) (g : Val) (ds : Decls) (s : Val) : Prop :=
  ∀ j, InstanceD ds s j → InstanceD dg g j
```

A recursion and its unrolling are below each other, which is the
reference's row for recursive positions. A reference to a name admits
what the expansion of its body admits, so each is below the other:

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
theorem alias_le_unroll {ds : Decls} {n : String} {body : Val} (h : ds.env n = some body) :
    .alias n ⊑[ds.envE] expand ds body :=
```

Two documents whose readings read no name are ordered as their readings
are under the empty environment, so `leDecD` decides them with
`leDecF`, and the checker that reads the names, `checkR` of step 17,
refutes a pair with one instance. The tenth fragment,
`test/spec/def-subsume-docs.tsv`, compares twenty documents pairwise,
a recursive list of nodes, its unrolling, the plain nodes and two names
recursive through each other among them, and both engines answer as the
contract allows. Nine rows held them apart until 2026-11-17: a
recursive general side with an optional key against an open specific
side, where both answered `subsumes`, though `{"n": 1, "next": 5}`, or
`{"b": 5}` for the mutual recursion, is an instance of the specific
side alone. An open side admits any value at a key it doesn't declare,
so since #377 both engines hold the general key to the open side's
spread template, or to `any` where it has none.

### Two recursions

`leDecD` stops where either reading reads a name, and a name that
refers to itself has no end to read to. So the comparison of two
recursions assumes the pair of names it's asked about while it compares
their bodies. `leStep` in `spec/Aontu/Profiles.lean` is one turn of it,
with `r` the turns after, and this is the arm for a name on each side:

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
        | .alias ks =>
          cold.contains (kg, ks) ||
            (match es ks with
              | some bs => r ((kg, ks) :: hot) cold bg bs
              | none => false)
```

A pair in `cold` answers at once. A new pair goes into `hot`, where it
can't answer yet, and the turn goes on to the bodies `bg` and `bs`. The
pairs in `hot` move to `cold` only when the comparison goes below a key
or an element, which is how it reaches a map's members:
`leMembers (r [] (hot ++ cold))`.

The assumption costs nothing because a value is a finite tree. A pair
answers by assumption only below a key or an element, on a member of
the value in hand when the pair went into `hot`, and a member is lighter
than the map that holds it. So the proof goes by induction on the
value's weight, with `HoldsTo eg es w g s` the order on values no
heavier than `w`:

<!-- test: quote spec/Aontu/Profiles.lean -->
```lean
theorem leCo_sound (eg es : Env) : ∀ (n : ℕ) (hot cold : List (String × String)) (g s : Val),
    leCo eg es n hot cold g s = true → ∀ w,
    (∀ p ∈ cold, HoldsTo eg es w (.alias p.1) (.alias p.2)) →
    (∀ p ∈ hot, ∀ w' < w, HoldsTo eg es w' (.alias p.1) (.alias p.2)) →
    HoldsTo eg es w g s
```

`leCoD` runs it on two documents and carries the proof of `LeD`. Two
recursions of one shape are then ordered whatever their names are.
Write `list.aontu`, a list of nodes:

<!-- test: scenario two-recursions -->
<!-- test: file list.aontu -->
```aontu
%T = { n:integer next?:%T }
v: %T
```

and `chain.aontu`, the same list over two names in turn:

<!-- test: file chain.aontu -->
```aontu
%E = { n:integer next?:%O }
%O = { n:integer next?:%E }
v: %E
```

Each is below the other, and both engines say so:

<!-- test: run -->
```sh
$ aontu subsume list.aontu chain.aontu
verdict: subsumes
$ aontu subsume chain.aontu list.aontu
verdict: subsumes
```

`test/spec/def-subsume-docs.tsv` holds the pairs `leCoD` decides beside
the ones an instance refutes: the rest of the twenty documents' pairs,
and sixteen recursions compared pairwise, under other names, unrolled,
wider and narrower, and through a spread. Where a recursion runs
through a spread, as a tree's `kids?: [&: %R]` does, both engines
answer `undecided` unless the two names are the same, which is #1017.
The contract allows that, and the row holds the definition's `subsumes`
beside it.

## 19. The forms the importer writes

The definition names no JSON Schema keyword. What `aontu jsonschema
import` writes is an aontu document, so the question is whether every
form it writes is one the definition reads. The oracle answers the
first half: `lake exe oracle forms` lists every constructor of `Val`
with the spelling the printer gives it, into `spec/forms.tsv`:

<!-- test: quote spec/forms.tsv -->
```tsv
min	call	min
max	call	max
above	call	above
beneath	call	below
neq	call	neq
```

A row is the constructor, whether it is spelled as a word, as a call
or as a mark of the grammar, and the spelling; `beneath` prints as
`below`, since Lean keeps `below` for its own use. Before it prints the
rows, the oracle holds each call's spelling to the printer, so the file
cannot drift from the text the engines read.

A test in each port, `ts/test/jsonschema-forms.test.ts` and
`go/jsonschema_forms_test.go`, answers the second half. Each imports
every schema of the JSON Schema test suite in its five dialects, of
the Ajv extra tests and of the SchemaStore subset, with and without
defaults, removes the strings from the output, and reads every call and
every word left. Each must be a row of `spec/forms.tsv`, or of a second
file, `spec/forms-outside.tsv`, which holds a form the importer writes
that the definition lacks. The test
requires each such form still written, so a form that enters the
definition leaves the file. Six began there: `map` and `list` left it
when they became the kinds of step 6, `meta`, `deprecate` and `ident`
when they became the riders, and `key` when it became the term below.
The file is empty now, and its bound is zero. One schema writes all
six. Write `shape.json`:

<!-- test: scenario forms -->
<!-- test: file shape.json -->
```json
{
  "$id": "https://example.com/shape.json",
  "title": "Shape",
  "type": "object",
  "properties": {
    "kind": {"type": "string", "deprecated": true},
    "sides": {"type": "array"},
    "style": {"$ref": "#/$defs/style"}
  },
  "propertyNames": {"pattern": "^[a-z]+$"},
  "$defs": {
    "style": {"$anchor": "style", "type": "object"}
  }
}
```

and import it:

<!-- test: run -->
```sh
$ aontu jsonschema import shape.json
meta(
  {
    %a_style = ident(map, { anchor:"style" defs:"style" })
    kind?: deprecate(empty())
    sides?: list
    style?: %a_style
    &: match(key(0), empty() & re("^[a-z]+$"), any, nil)
  },
  { title:"Shape" }
)
```

`meta`, `deprecate` and `ident` ride a value and change nothing it
admits. They're one form, `ride`, which carries its record, the members
of a map of data, as both ports take no other, and judges every datum
as its value does:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | ride {b : Bool} {k : Rider} {v : Val} {r : Record} {j : Data} :
      Judge env root b v j → Judge env root b (.ride k v r) j
```

so a rider and its value are below each other in the order:

<!-- test: quote spec/Aontu/Subsume.lean -->
```lean
theorem ride_le_iff {k : Rider} {v : Val} {r : Record} {b : Val} :
    .ride k v r ⊑[env] b ↔ v ⊑[env] b :=
```

What reads a term reads through a rider too: a path, step 9's, a
default, step 10's, and the kind that gives a meet its parent, so
`meta(integer, {}) & min(3)` has the parent `integer`, as
`integer & min(3)` has.

The identity alone has a place, the alias's value, as step 8 reads it,
and the import writes it there.

`key(0)` is the key of the member the spread applies to. It's the term
`key`, and a spread is what reads it: the map rule tries the spread on
each member with the key written in,

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
      (∀ s, spread = some s → ∀ k x, (k, x) ∈ jfs → Judge env root true (s.atKey k) x) →
```

and the list rule tries it on each element with the element's position,
`"0"` first. The key goes in at the spread's own position, and through
`&`, the riders and the scrutinee of a `match` to theirs, which is
where the importer writes it:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
def Val.atKey (k : String) : Val → Val
  | .key => .lit (.str k)
  | .meet a b => .meet (a.atKey k) (b.atKey k)
  | .select s arms d => .select (s.atKey k) arms d
  | .ride t v r => .ride t (v.atKey k) r
  | .link v t => .link (v.atKey k) t
  | v => v
```

Read so, `match(key(0), p, any, nil)` admits a member whose key `p`
admits and refuses the rest, which is what `propertyNames` asks. A
member the schema declares meets the spread read under its key, with
the selection made, so `{a: string, &: match(key(0), "a", integer,
nil)}` is a conflict. Two spreads that read the key meet as written,
since no one term stands for both until a member gives the key. A `key` no
spread has read refuses every value, as a path left unread does. Step
29 reads `key()` at any other position, with its levels. Both engines answer the rows `y0` on of
`test/spec/def-trial.tsv` as the definition does.

Everything else the import wrote, the kinds `map` and `list`,
`empty()`, `re`, `match`, `any`, `nil`, the optional keys, and the
spread, is a row of `spec/forms.tsv`, and so is everything the importer
writes over the three corpora.

## 20. Calls on numbers

The language spells arithmetic with functions, `add`, `sub`, `mul`,
`div`, `mod` and `rem`, and a unary `-`, and each is a term of the
definition, `call` in `spec/Aontu/Syntax.lean`. Write `calls.aontu`:

<!-- test: scenario calls -->
<!-- test: file calls.aontu -->
```aontu
a: add(1, 2)
b: div(-7, 2)
c: mod(-7, 2)
d: add(0.1, 0.2)
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu calls.aontu
{
  "a": 3,
  "b": -3,
  "c": 1,
  "d": 0.30000000000000004
}
```

Division truncates toward zero, so `b` is `-3`, and `mod` takes the
divisor's sign, so `c` is `1` where `rem` gives `-1`. What a call
computes is in `spec/Aontu/Arith.lean`, by the tower's rules. An integer
with an integer is an integer, exact. Anything with a float is the
double nearest the exact answer, which is why `d` isn't `0.3`, and a
float with an exact big number is no value. Anything else takes the
widest exact leaf:

<!-- test: quote spec/Aontu/Arith.lean -->
```lean
def Number.binary (f : Fn) (x y : Number) : Option Number :=
  match x, y with
  | .integer a, .integer b => (f.onInts a.value b.value).bind Number.ofIntegerLeaf
  | .float _, .biginteger _ | .float _, .bigdecimal _
  | .biginteger _, .float _ | .bigdecimal _, .float _ => none
  | .float _, _ | _, .float _ =>
    (f.onFracs x.value y.value).bind fun r => (Float.nearest r.1 r.2).map .float
  | .bigdecimal _, _ | _, .bigdecimal _ =>
    (f.onDecimals x.toDecimal y.toDecimal).map .bigdecimal
  | _, _ => (f.onInts x.value.1 y.value.1).map fun n => .biginteger ⟨n⟩
```

An integer answer the leaf doesn't hold, such as `2^53 + 1`, is no value
either, nor is a zero divisor in any leaf, nor a big decimal divided.
The definition makes a call once it reads the document, as it makes a
selection in step 16: `resolveD` puts the term `callTerm` makes in the
call's place, which for arithmetic is the number `callValue` computes,
where it computes one. That's where the normal form of every argument,
the riders read through, is a number:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def callValue (ds : Decls) (f : Fn) (args : List Val) : Option Number :=
  if f.folds then
    match args with
    | [b] => ((normaliseD ds b).members ds).bind fun ms =>
        (ms.mapM fun m => (ds.memberNF m).number?).bind (Number.fold f)
    | _ => none
  else (args.mapM fun a => (normaliseD ds a).number?).bind (Number.arith f)
```

So `add(1 & integer, 1)`, `add(meta(3, {}), 1)`, `add(*3, 1)` and a
name that holds a number all make their calls: `Val.number?` reads a
lone preference by its normal form, `*3 | integer`. A kind, a string or
any other disjunction, even one with a default, leaves the call unmade,
and so does the wrong number of arguments. A call left unmade is
ill-formed, so `vet` reads its document as an error.

The folds `sum`, `least` and `greatest` take one bag, a list or a map,
and read its members, the first branch of `callValue`. Write
`folds.aontu`:

<!-- test: scenario folds -->
<!-- test: file folds.aontu -->
```aontu
a: sum([1 2 3])
b: sum([0.3 0.2 0.1])
c: sum([0.1 0.2 0.3])
d: least({ y:2 x:1.5 })
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu folds.aontu
{
  "a": 6,
  "b": 0.6,
  "c": 0.6000000000000001,
  "d": 1.5
}
```

`sum` adds the members from the left, from the integer zero, one `add`
at a time, so the order of the floats shows in `b` and `c`. A step no
leaf holds leaves the whole sum without a value, which is why
`sum([9007199254740992, 1, -1])` is an error and
`sum([1, -1, 9007199254740992])` isn't. `least` answers the first
member no other is below, and `greatest` the first no other exceeds,
by exact value, so `least([1, 1.0])` is the integer and
`least([1.0, 1])` the float:

<!-- test: quote spec/Aontu/Arith.lean -->
```lean
def Number.sum (xs : List Number) : Option Number :=
  xs.foldlM (fun acc x => Number.binary .add acc x) (.integer ⟨0, by decide⟩)

/-- `least`: the first member no other is below; an empty bag has none. -/
def Number.least : List Number → Option Number
  | [] => none
  | x :: xs => some (xs.foldl (fun acc y => if y.lt acc then y else acc) x)
```

An empty bag sums to the integer zero and has no least member, so
`least([])` is an error. `Number.least_mem` and `Number.least_lowest`,
in `spec/Aontu/Verdict.lean`, prove that `least` answers a member and
that no member is below it.

The members are the ones the output would hold: a list's elements in
order, and a map's members in key order, but neither an optional member
whose value generates nothing, nor an absent one, step 33's, nor
a marked one, unless the bag carries
a mark itself, which lifts its members' marks, so
`sum(type({a: hide(1), b: 2}))` is `3`. An optional member whose value
generates an empty map or list counts as one that generates nothing, as
the output reads it, so `sum({a?: {}, b: 2})` is `2`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.members (ds : Decls) (lifted : Bool := false) : Val → Option (List Val)
  | .ride k v _ => v.members ds (lifted || decide (k = .type) || decide (k = .hide))
  | .link v _ => v.members ds lifted
  | .list items _ _ => some items
  | .map fs _ _ => some ((fs.mergeSort fun a b => decide (a.1 ≤ b.1)).filterMap fun m =>
      if (!lifted && m.2.2.marked) || m.2.2.isAbsent || (m.2.1 && (genD ds m.2.2).all Data.emptyBag) then none
      else some m.2.2)
  | .meet a b =>
    if a.kindOfBag b then b.members ds lifted else if b.kindOfBag a then a.members ds lifted else none
  | _ => none
```

The last case reads a bag met with its own kind as the bag, so
`sum(list & [1, 2])` is `3`. A list reaches a call in that form where a
spread's template declares a field `list` and the data supplies the
list. Each member has to be a number in its normal form, as each
argument of `add` does, so `sum([*1 | number, 2])` is an error, though
the default would give a number. A bag met with a size,
`[1, 2] & len(2)`, isn't a bag in normal form, and the engines refuse it
too.

The calls have rows of their own, `test/spec/def-call.tsv`, and both
engines answer them as the definition does. A call the
schema can't build, `add(1)`, `add(1, 2, 3)`, `sum([1], [2])` or
`-(integer)`, is one both engines read as an error of the schema,
wherever it stands, as the definition does.

### A bound over a path

A bound's end can be a path or a call where step 4 wrote a number or
a string, as in `lo: 2, t: min($.lo)`. The definition reads such a
bound as a call, `Fn.bnd`, that makes the bound itself once each
argument's normal form is a number or a string, so that `min($.lo)`
there is `min(2)`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def bndOf (ds : Decls) (b : Bnd) (args : List Val) : Made :=
  let ws := match b, args.map fun a => (normaliseD ds a).unride with
    | .neq, [.list (x :: xs) _ _] => (x :: xs).map (normaliseD ds)
    | _, _ => args.map (normaliseD ds)
  let ns := ws.map fun w => w.operand.soleArm
  if ws.any (fun w => w.operand.choiceLeft) then .refused else
  if ws.any Val.isVoid || ns.any Val.noEnd then .made .nothing else
  match ns.mapM Val.boundEnd?, b with
  | none, _ => .waits
```

A `neq` over a sole list that isn't empty reads the list's elements as
its arguments, as both engines read `neq([1, 3])` as `neq(1, 3)`, so
`x: [1, 3], t: neq($.x)` refuses `1` and `3`. A choice written among the
elements is no argument either, so `neq([1 | 3])` is an error. A list
among them, and an empty list, name no end.

A boolean, `null`, a container, a kind, a bound, a pattern, a trial or a
meet names no end, and neither do a number and a string together under
`neq`, so a bound over one is outside its domain and admits nothing,
however its argument is written, as both engines answer. Nor does a
written `nil`, so `min(nil)` and `neq(nil, 2)` refuse `1`, as
`len(nil)` does (rows `nl132` on of `test/spec/def-path.tsv`). `bndOf`
reads that before the riders come off, since without its rider a
written `nil` is the `nil` a conflict makes, which names nothing yet:
a bound over `1 & 2` waits, and is an error. `bndOf` reads each argument by value (`Val.operand`), as a size does,
by ruling 133, so a default is its value: over `lo: *2`, `min($.lo)` is
`min(2)`. A choice still to make, whose arms hold more than one value,
is no argument at all where it's written in the bound or holds a
default: the bound is refused, and the document is an
error whatever the bound meets, as a size that holds one is. A choice
the meet or a dead arm settles to one arm is that arm (`Val.soleArm`):
`min(1 | (1 & 2))` is `min(1)`, and so is `min(nil | 1)`, since a
written `nil` holds no value, as ruling 55 reads it. Rows `nl159` and
`bd174` on hold both. The atom that admits nothing is `Val.nothing`. It
stands, so a schema that holds one is no error, but it refuses every
value and generates nothing, and the meet makes it `nil` against
anything but `any` and a `nil` the document writes, which takes it in
as it takes in any term, by ruling 54:

<!-- test: quote spec/Aontu/Meet.lean -->
```lean
def nothingOr (v : Val) : Val := if v.isAny then .nothing else if v.isVoid then v else .nil
```

So `x?: nil & min(true)` forbids `x`, as `x?: nil` does, where
`x?: integer & min(true)` makes the document an error, and both
engines answer so.

So `lo: true, t: min($.lo)` refuses whatever data meets it, an
`invalid`, though `min($.lo) & integer` there is an error, as
`min(true) & integer` is, and in a `filter`'s condition such a bound refuses each
member the condition tries. An argument that never settles leaves the
call waiting, and a call no reading makes is an error, as a bound over a
path that only the data supplies is, since the schema's own tree names
nothing there. A size
needs no call: `len` takes a term already, so `n: 2, t: len($.n)`
reads as `len(2)`, and one over a path to a string admits nothing, as
`mulof` over a path to zero or a negative number does. `len(any)` admits
no size either, since `Val.unsized` reads `any` as naming no count, and
`resolveD` makes such a size `Val.nothing`, as `bndOf` makes a bound.
Rows from bd0
on of `test/spec/def-path.tsv` hold these readings in the three modes
of `vet`, and both engines answer every one as the definition does.

A path can name a field that has no value yet, as in
`r: {lo: integer, hi: integer & min(.lo)}`. The schema can't judge
`min(.lo)` there, and the data may give `lo`, so by ruling 163 the check
waits for it. Where the document's paths become names, `Decls.awaiting`
puts a term that waits in the place of each such check, and leaves every
other check to `bndOf` and `resolveD`:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.checksWait (ds : Decls) : ℕ → Val → Val
  | 0, v => v
  | n + 1, v =>
    match v with
    | .call (.bnd b) args =>
      match ds.boundWaits b (args.map (ds.checksWait n)) with
      | some l => .checkWaits (args.map (ds.checksWait n)) l
      | none => v
    | .len c =>
      match ds.countWaits (ds.checksWait n c) with
      | some true => .checkWaits [ds.checksWait n c] (Val.len .any).doms
      | some false => .nothing
      | none => v
    | .nof c cs =>
      match ds.countWaits (ds.checksWait n c) with
      | some true => .checkWaits [ds.checksWait n c] Val.any.doms
      | some false => .nil
      | none => .nof c (cs.map (ds.checksWait n))
    | .contains t c =>
      match ds.countWaits (ds.checksWait n c) with
      | some true => .checkWaits [ds.checksWait n c] (Val.contains .any .any).doms
      | some false => .nil
      | none => .contains (ds.checksWait n t) c
    | _ => v.overKids (fun _ => ds.checksWait n) []
```

A kind, a bound, `any` and a choice with no default have no value yet
(`Decls.noValue`), and nor does another check that waits, a `match` whose
subject has none, or an optional field left out. A key does have one, the
step the path to the field takes, so in
`x: {a: {v: match(key(1), "a", 1, 2), w: min(.v)}}` the schema settles
`v` and `w` waits for nothing. Rows from `wh0` on hold all three to
it.
A check over one that waits is known to wait only once
that one does, so `Decls.awaitRounds` reads the bodies again until a
round changes none, and a chain of any length waits. A default is a value, so `min(.lo)` over
`lo: *1 | integer` stays the error the last paragraphs make it. The term
that waits is `any + [.lo]`, a sum nothing settles, met with the kinds
the check could still hold:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.checkWaits (args : List Val) (l : List Dom) : Val :=
  let w := Val.call .plus [.any, .list args none true]
  let ks := l.filterMap fun
    | .num => some Val.number
    | .str => some .anyString
    | .addr => some .pathKind
    | .map => some .mapKind
    | .list => some .listKind
    | .typed t => some (.typedKind t)
    | _ => none
  if l = Val.any.doms then w else
  match ks with
  | [] => w
  | [k] => .meet w k
  | ks => .meet w (.or (ks.map (0, ·)))
```

So `string & min(.lo)` over `lo: integer` is an error with no data at
all, since no value `lo` takes could order strings, and the arguments
the sum keeps leave a cycle through the check a cycle. The tree the data
reads in is read the same way, with what the data gave: `hi: 4` alone is
`incomplete`, and `valid` under `--partial`, since the check still waits,
where `lo: 3` beside it makes `min(3)`. Rows `ck0` on hold these
readings, rows `cx0` on a chain of checks, and rows `cy0` on a check over a `match`.

A bound in a generator's template or in a `filter`'s condition reads
a relative path where its instance lands, as step 27 reads a template
and step 9 a condition, so
`each([{lim: 1, v: 1}, {lim: 2, v: 2}], _ & {v: min(.lim)})` reads
each member's own `lim`. Rows from bg0 on hold these, and both engines
answer them as the definition does.

## 21. Sums with `+`

`+` adds numbers and joins text, and two lists it concatenates. The
definition holds it as one more call, `plus`. Write `plus.aontu`:

<!-- test: scenario plus -->
<!-- test: file plus.aontu -->
```aontu
a: 1 + 2
b: "port " + 8080
c: [1] + [2 3]
d: "x" + 1e21
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu plus.aontu
{
  "a": 3,
  "b": "port 8080",
  "c": [
    1,
    2,
    3
  ],
  "d": "x1e+21"
}
```

`plusOf`, in `spec/Aontu/Verdict.lean`, reads the two operands' normal
forms, each through its riders and a lone preference first, so
`*1 + 1` is `2`, where `(*1 | number) + 1` waits, as both engines
answer:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def plusOf (a b : Val) : Made :=
  match a.plusOperand, b.plusOperand with
  | .list xs _ _, .list ys _ _ => .made (.list (xs ++ ys) none false)
  | .lit (.bool p), .lit (.bool q) => .made (.lit (.bool (p || q)))
  | .lit (.str s), .lit y => (y.plusText?.map fun t => .made (.lit (.str (s ++ t)))).getD .waits
  | .lit x, .lit (.str t) => (x.plusText?.map fun s => .made (.lit (.str (s ++ t)))).getD .waits
  | .lit (.num x), .lit (.num y) => ((Number.binary .add x y).map fun n => .made (.lit (.num n))).getD .refused
  | _, _ => .waits
```

Two numbers add as `add` does, so `1 + 2.0` is a float and `1.0 + 0d2`
is an error. A string beside a number joins the two texts, the number
written as `Number.text` in `spec/Aontu/Arith.lean` writes it: an
integer's digits, a big decimal with its point, and a float as
JavaScript writes a number, which is why `d` reads `x1e+21`. Two lists
concatenate, the left's elements then the right's: `plusOf_lists` and
`plusOf_nil_list` say so, the empty list adding nothing, and
`plusOf_list_lit` says that a list beside a scalar is no sum.

A choice the meet settles to one arm is that arm. `(integer | string)`
met with `1` has one arm left, and a call reads it as `1`. Write
`settled.aontu`:

<!-- test: scenario plus-settled -->
<!-- test: file settled.aontu -->
```aontu
p: (integer|string) & 1
x: .p + 1
up: upper((integer|string) & "a")
```

<!-- test: run -->
```sh
$ aontu settled.aontu
{
  "p": 1,
  "up": "A",
  "x": 2
}
```

The definition's normal form keeps the leftover as a disjunction of one
arm, so a call that reads values takes each argument through
`Decls.argArm` first:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.argArm (ds : Decls) (a : Val) : Val :=
  if !(normaliseD ds a).choiceLeft && (normaliseD ds a).unride.isArms then (normaliseD ds a).settledArm
  else a
```

`Val.choiceLeft` holds while two arms that differ are still live, so
`(1 | 2) + 1` waits until the data picks one. A bag's members read the
same way, and so does the source of `each` and `pack`. Rows from oa0 on
of `test/spec/def-path.tsv` hold these, and both engines answer every
one as the definition does.

A preference alone reads as its value too, which is ruling 99, and so
does any term whose arms all hold one value, which is ruling 113. A lone
`*x` is one, whatever a meet has narrowed its parent type to. So is the
one preferred arm a meet leaves of a choice, and so are several defaults
of one value. A meet can make those, and a document can write them.
Write `alone.aontu`:

<!-- test: scenario plus-preference -->
<!-- test: file alone.aontu -->
```aontu
p: (*1|string) & integer
x: .p + 1
q: *2 & min(0)
y: .q + 1
r: *3|3
z: .r + 1
```

<!-- test: run -->
```sh
$ aontu alone.aontu
{
  "p": 1,
  "q": 2,
  "r": 3,
  "x": 2,
  "y": 3,
  "z": 4
}
```

`&` distributes over `|`, so the meet leaves `p` its preferred arm and
kills the other, `q` keeps its default beside a narrower parent type,
and both arms of `r` hold `3`. `Val.oneValue` reads all three:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.oneValue : Val → Val
  | .or arms =>
    match armsValues arms with
    | a :: others => if others.all (fun b => a.unwrap.beq b.unwrap) then a else .or arms
    | [] => .or arms
  | v => v
```

`armsValues` lists the values the arms hold, through the layers a meet
nests, whatever their ranks. It leaves out the parent type a lone
preference stands for, which the meet marks and `Val.isParent` reads:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def armsValues : List (ℕ × Val) → List Val
  | [] => []
  | (_, a) :: arms => (if a.isParent then [] else a.armValues) ++ armsValues arms
```

So a lone `*1` holds one value, and a written `*1 | integer` holds two.
The written one is a choice still, since the document names its second
arm: `(*1 | integer) + 1` waits for the data, and a call on numbers
refuses it. Two defaults of two ranks met, `*1 & **1`, hold `1` twice
beside the parent type of the two, so a call reads `1`. Rows from po0
and from ov0 on of `test/spec/def-path.tsv` hold these, and both
engines answer every one as the definition does.

The calls on text read an argument the same way. `Val.text?` is the
string a term is under `Val.operand`, so `upper($.p)` over `p: *"a"` is
`"A"`. Over a written `*"a" | string` it's an error, as for a call on
numbers: both refuse a choice, where `+` waits for one. Rows from tv0
on of the same file hold each argument of each such call.

An address under `+` is the text that spells it, so it joins as a
string does. Write `join.aontu`:

<!-- test: scenario plus-address -->
<!-- test: file join.aontu -->
```aontu
a: {}
link: path($.a)
url: .link + "/edit"
```

<!-- test: run -->
```sh
$ aontu join.aontu
{
  "a": {},
  "link": "$.a",
  "url": "$.a/edit"
}
```

`plusOf` reads each operand through `Val.plusOperand`, which is where
an address, or a value of a scalar type, turns to text:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.plusOperand (v : Val) : Val :=
  match v.operand with
  | .addr a => .lit (.str a.text)
  | .lit (.typed _ s) => .lit (.str s)
  | w => w
```

A relative address joins as it's written, `path(.a) + "/n"` being
`".a/n"`. Rows from ap0 on of `test/spec/def-path.tsv` hold these, and
both engines answer every one as the definition does.

Anything else waits: a kind, `null`, a map, a list beside a scalar, a
boolean beside a number. A `+` that waits isn't an error. It generates
nothing and refuses nothing, so `vet` reads `integer + 1` as
incomplete, whatever the data, and `--partial` lets it pass. For that
a literal has to meet it as a pair, since the checker would refuse
every value at a call:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
def Val.callAt : Val → Bool
  | .call _ _ | .keyUp _ => true
  | .meet a b => a.callAt || b.callAt
  | .ride _ v _ => v.callAt
  | .link v _ => v.callAt
  | _ => false
```

A sum no leaf holds, `9007199254740992 + 1`, is `nil`, so `vet` reads
it as an error, as it reads `add(9007199254740992, 1)`.

A trial that tries a call that waits has to wait with it. `Judge`
refuses every value at a call, so a `match` would pass over a waiting
`+` in a pattern and take a later arm, and a `nof` would count the
branch as one that refuses. Both engines stage each argument before
they try it, and answer `incomplete`. So the reading makes such a trial
the term that waits, a `+` that takes neither operand:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.waiting : Val := .call .plus [.any, .any]
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def waitOr (here : Option (List Step)) (args : List Val) (t : Val) : Val :=
  if here.isNone && keyItems args then t else if stallsItems args then .waiting else t
```

`resolveD` hands `waitOr` the arguments a `nof`, a `must` or a `when`
tries. `Val.stalls` finds a `+`, a `join` or a `pref` the reading left
as written in any of them: in a member, an element, an arm or a meet,
though not in a spread's template, which nothing has read against a
member yet. A `match` whose scrutinee has a value reads the same way,
and waits as well while a pattern writes a path no round has read yet:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def selectRead (ds : Decls) (here : Option (List Step)) (x : Data) (s : Val)
    (arms : List (Val × Val)) (d : Option Val) : Val :=
  if here.isNone && keyPairs arms || pendingItems ds (arms.map (·.1)) || arms.any (·.1.unread) then
    .select s arms d
  else if callPats arms then
    if illPats arms || !stallsItems (arms.map (·.1)) then .select s arms d
    else Val.waiting.rideMoves s.moves
  else (selectArm ds x arms d).rideMoves s.moves
```

One pattern that waits holds the whole `match`, whichever arm the value
would take. Write `wait.aontu`:

<!-- test: scenario wait -->
<!-- test: file wait.aontu -->
```aontu
v: match(1, 1, "yes", integer + 1, "no")
```

and `wait-data.aontu`:

<!-- test: file wait-data.aontu -->
```aontu
v: "yes"
```

Now vet it:

<!-- test: run -->
```sh
$ aontu vet wait.aontu wait-data.aontu
verdict: incomplete

$.v: mapval_no_gen [incomplete]
  [aontu/mapval_no_gen]: Cannot resolve value at path $.v
  schema: wait.aontu:1:4 ("yes"&match(1,1,"yes",integer+1,"no"))
$ echo $?
3
```

The first arm alone would answer `"yes"`. The second pattern still
waits, so neither engine selects. A pattern that holds a call the
reading couldn't make keeps the `match` as written, so
`match(1, add(integer, 1), "yes", "no")` is an error, as both engines
answer. A path in a pattern keeps it as written too, until a later round
has read that path (`pendingItems`), so beside `q: 1`,
`match(1, $.q, 4, 1)` takes 4 and not its default. Rows `wt0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold both engines
to these readings, and the two rows that held the old one have left the
ledger. `contains`, `rest` and `len` over such a call wait the same
way, through `waitOr`, and so does a starred branch, since `Val.stalls`
reads through a preference:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .or arms => stallsArms arms
  | .pref _ x => x.stalls
```

Rows `wx0` on hold the definition and both engines to these, beside
the same forms over a value that doesn't wait, which still answer.

`join` folds a bag into one string with the texts `+` writes, the
separator between them, `""` where there's none, so
`join([1, 2.0, true], "|")` is `"1|2|true"`. Its members are the ones
the folds read, and like `+` it waits rather than refuse: where the bag
is one and its separator or a member isn't settled yet,
`join([string], ",")` leaves the document incomplete. A settled member
with no text, `null`, a map or a list, is an error, and so is a
separator that's no string:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def joinOf (ds : Decls) (b : Val) (sep : Option Val) : Made :=
  let sep' := sep.map (normaliseD ds)
  match (normaliseD ds b).members ds with
  | none => .refused
  | some ms =>
    let ms' := ms.map ds.memberNF
    if sep'.any (fun s => !s.settled) || ms'.any (fun m => !m.settled) then .waits
    else
      let t? : Option String := match sep' with
        | none => some ""
        | some s => match s.operand with
          | .lit (.str t) => some t
          | _ => none
      match t?, ms'.mapM Val.joinText? with
      | some t, some ps => .made (.lit (.str (t.intercalate ps)))
      | _, _ => .refused
```

The sums have rows of their own, x300 on in `test/spec/def-call.tsv`,
and the joins x507 on. Both engines answer every one as the definition
does, a `join` with three arguments among them. The
language's other rule for `+`, that a sum of an absence is absent, is
step 33's.

## 22. Picking and sorting

`pick` takes one field or index from every member of a bag, into a list,
and `sort` puts a bag's members in order. Both read the members the
folds read, and neither waits: each call is the list it makes or an
error. Write `pick.aontu`:

<!-- test: scenario pick -->
<!-- test: file pick.aontu -->
```aontu
a: pick([{ n:"b" k:2 } { n:"a" k:1 }], n)
b: pick([[9 8] [7 6]], "1")
c: sort(["b" "a" "B"])
d: sort([{ n:"x" k:1 } { n:"y" k:0 } { n:"z" k:1 }], k, desc)
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu pick.aontu
{
  "a": [
    "b",
    "a"
  ],
  "b": [
    8,
    6
  ],
  "c": [
    "B",
    "a",
    "b"
  ],
  "d": [
    {
      "k": 1,
      "n": "x"
    },
    {
      "k": 1,
      "n": "z"
    },
    {
      "k": 0,
      "n": "y"
    }
  ]
}
```

A projector is a string or an integer, read as a call reads its
argument, so a default projector is its value. It names a key in a map
member, an integer by its digits, so
`pick([{"0": 5}], 0)` is `[5]`. It names an index in a list member, a
string by its digits after one optional sign, which is why `b` reads
index 1:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.project? (m : Val) (p : String ⊕ ℤ) : Option Val :=
  match m.unride with
  | .map fs _ _ => (fs.find? fun f => f.1 = projKey p).map fun f => f.2.2
  | .list items _ _ => match projIndex? p with
    | some i => if 0 ≤ i then items[i.toNat]? else none
    | none => none
  | _ => none
```

`pickOf` refuses a member that lacks what the projector names, rather
than skip it, since a shorter list would be a different answer. It
refuses a value that's no bag, a projector that's no string and no
integer, and `""`, which names no key.

`sort` orders the members by the key the projector names in each, or by
the member itself where there's no projector or it's `""`, which is how
you write a descending sort with no key: `sort([1, 3, 2], "", desc)`.
A key is a number or a string, read as a call reads its argument. A
bag's keys are all numbers, compared by exact value, or all strings,
compared by code point, so `c` puts `"B"` first, and any other bag has
no order: `sort([1, "a"])` is an error. Equal keys keep their order in
both directions, as `d` shows, since `List.mergeSort` is stable and
`sortLe` lets two equal keys stand either way round:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def sortLe (desc : Bool) (x y : Scalar × Val) : Bool :=
  if desc then !(sortLt x.1 y.1) else !(sortLt y.1 x.1)
```

The picks and sorts have rows of their own, x597 on in
`test/spec/def-call.tsv`. A projector or a direction through a rider
or a mark reads as its value, rows from x1995 on, as one through a name does
in rows from z30 on. A string names an index by its digits alone, so
`" 0"` and `"1e0"` name none, and `""` names no key in `pick`, rows
x2025 on. Both engines answer every row as the definition does, three
calls with the wrong number of arguments among them.

## 23. Changing case and characters

`upper` and `lower` change the case of a string, or of a run of it, and
round a number up or down. Write `case.aontu`:

<!-- test: scenario case -->
<!-- test: file case.aontu -->
```aontu
a: upper("foo")
b: upper("foo", 1)
c: lower("FOOBAR", -3)
d: upper(1.1)
e: lower(0d1.9)
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu case.aontu
{
  "a": "FOO",
  "b": "fOO",
  "c": "fooBAR",
  "d": 2,
  "e": 1.0
}
```

The run is of code points. A start of zero or more reaches forward, and
a negative one ends the run that far from the end, so `c` lowers the
first three. A length counts code points, and a negative one, the
default, is the whole string. Both ends clamp, so `upper("foo", 5)` is
`"foo"`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def caseSpan (n : ℕ) (start len : ℤ) : ℕ × ℕ :=
  let span := if len < 0 then n else len.toNat
  if 0 ≤ start then (min start.toNat n, min (min start.toNat n + span) n)
  else (((n : ℤ) + start).toNat - span, ((n : ℤ) + start).toNat)
```

`caseRun` converts the run whole and keeps the rest, and the conversion
itself is the host's, `host.upper` and `host.lower`, as patterns are.
Both engines apply Unicode's default case conversion, `ß` to `SS`
among its rules, and the version of their tables can differ, so the
rows convert the letters `a` to `z` and `A` to `Z` alone.

A number takes no range. `upper(1.1)` is the float `2`, and
`lower(0d1.9)` is the big decimal `1.0`, each rounded exactly in its own
leaf:

<!-- test: quote spec/Aontu/Arith.lean -->
```lean
def Number.round (up : Bool) (x : Number) : Option Number :=
  let k : ℤ :=
    if up then -((-x.value.1).fdiv x.value.2) else x.value.1.fdiv x.value.2
  match x with
  | .integer _ | .biginteger _ => some x
  | .float _ => (Float.nearest k 1).map .float
  | .bigdecimal _ => (BigDecimal.normal k 0).map .bigdecimal
```

A range argument is an integer, or a big integer that 64 bits hold,
read through its riders, and anything else is an error, as is any
argument but a string or a number: a boolean, a kind, or a lone
preference such as `*"a"`, which `upper` doesn't read through as
arithmetic does.

The rows are x816 on in `test/spec/def-call.tsv`. Both engines answer
every one as the definition does, two calls with the wrong number of
arguments among them. TypeScript refuses a big integer
index from 2^53 on, where Go reads it, so no row holds one, which #439
tracks.

`translate` maps a string's code points from one set to another, so
`translate("a-b-c", "-", "_")` is `"a_b_c"`. A set reads left to right,
and a character, a `-` and a character form a range, so `"a-y"` names
twenty-five letters and `translate("hello", "a-y", "b-z")` is
`"ifmmp"`. A `-` with nothing on one side stands for itself, and a range
that runs down, `"z-a"`, is an error. Each code point takes the mapping
of its last naming:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def translateChar (fr to : List ℕ) (c : Char) : List Char :=
  match fr.zipIdx.reverse.find? (·.1 == c.toNat) with
  | none => [c]
  | some (_, i) => match to.getLast? with
    | none => []
    | some last => [scalar (to.getD i last)]
```

A `to` shorter than the set pads with its last character, so
`translate("hello", "elo", "x")` is `"hxxxx"`, and an empty `to`, or
none, deletes, so `translate("hello", "lo")` is `"he"`. A range counts
every code point it crosses, the surrogates too, which is why the set
holds code point numbers, and `scalar` writes `U+FFFD` for a surrogate,
which is no character. Its rows are x966 on, and x2055 on for a
surrogate written from `to`. Both engines answer every one as the
definition does, two calls with the wrong number of arguments among
them.

### Spelling a name

`nom` spells a name in one of nine spellings, or, where its call names
no style, in all nine as a map. Write `nom.aontu`:

<!-- test: scenario nom -->
<!-- test: file nom.aontu -->
```aontu
a: nom("planet_body", pascal)
b: nom("HTTPServer", snake)
c: nom("user_id", camel, ["ID"])
d: nom("user_id")
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu nom.aontu
{
  "a": "PlanetBody",
  "b": "http_server",
  "c": "userID",
  "d": {
    "camel": "userId",
    "dot": "user.id",
    "kebab": "user-id",
    "pascal": "UserId",
    "path": "user/id",
    "snake": "user_id",
    "text": "User id",
    "title": "User Id",
    "upper": "USER_ID"
  }
}
```

A name's words are the runs between `_`, `-` and spaces, each cut
again where a new word starts:

<!-- test: quote spec/Aontu/Text.lean -->
```lean
def wordStarts (prev c : Char) (next : Option Char) : Bool :=
  c.toNat < 128 && prev.toNat < 128 &&
    ((c.isUpper && (prev.isLower || prev.isDigit)) || c.isDigit != prev.isDigit ||
      (c.isUpper && prev.isUpper && (next.map Char.isLower).getD false))
```

So `HTTPServer` is the words `HTTP` and `Server`, and `v2Api` is `v`,
`2` and `Api`. A spelling writes the words, and `capitalise` writes a
word that matches an acronym in the acronym's own letters, so `["ID"]`
turns the `id` of `user_id` into `ID` wherever a spelling capitalises
a word. `camel` never capitalises the first word. `Char.toUpper` and
`Char.toLower` change the letters `a` to `z` and `A` to `Z` alone, so
any other letter keeps its case and starts no word, and nothing here
is the host's.

The rows are x1521 on. Both engines answer every one as the definition
does, two calls with the wrong number of arguments among them.
Go reads a style written as `""` as no style and answers the
map, where TypeScript refuses it, so no row holds one, which #451
tracks.

## 24. Escaping and splitting text

`esc` writes a string so that it can stand inside a literal of some
convention, and `usc` reads it back out. Write `esc.aontu`:

<!-- test: scenario esc -->
<!-- test: file esc.aontu -->
```aontu
a: esc("it's", sq)
b: esc("o'brien", sql)
c: esc("x < y & z", xml)
d: esc("a b/é", "uri")
e: usc("%C3%A9", "uri")
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu esc.aontu
{
  "a": "it\\'s",
  "b": "o''brien",
  "c": "x &lt; y &amp; z",
  "d": "a%20b%2F%C3%A9",
  "e": "é"
}
```

The seven conventions are in `spec/Aontu/Text.lean`, each a function
on a string's code points. With no variant, `esc` writes C and JSON in
double quotes:

<!-- test: quote spec/Aontu/Text.lean -->
```lean
def Escape.esc : Escape → List Char → List Char
  | .dq => escC '"'
  | .sq => escC '\''
  | .sql => escSql
  | .shell => escShell
  | .xml => escXml
  | .uri => escUri
  | .regex => escRegex
```

`usc` reads text back out of a convention, and refuses text that no
text escapes to, where `Escape.usc` answers none. That covers a lone
quote where `sql` doubles it, an `&` that opens none of the five
entities, and a `\u` escape that names half a surrogate pair. It also
covers percent-encoded bytes that aren't strict UTF-8, such as the
overlong `%E0%80%80`:

<!-- test: quote spec/Aontu/Text.lean -->
```lean
def uscSql : List Char → Option (List Char)
  | [] => some []
  | '\'' :: '\'' :: rest => ('\'' :: ·) <$> uscSql rest
  | '\'' :: _ => none
  | c :: rest => (c :: ·) <$> uscSql rest
```

An unknown variant is an error, and so is any argument but a string,
read through its riders. The rows are x1068 on, and both engines answer
every one as the definition does, two calls with the wrong number of
arguments among them.

`encode` and `decode` convert a string to and from text that spells
its UTF-8 bytes. Write `encode.aontu`:

<!-- test: scenario encode -->
<!-- test: file encode.aontu -->
```aontu
a: encode("hello", base64)
b: encode("hello", base64url)
c: encode("é", hex)
d: decode("aGVsbG8=", base64)
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu encode.aontu
{
  "a": "aGVsbG8=",
  "b": "aGVsbG8",
  "c": "c3a9",
  "d": "hello"
}
```

The three encodings are in `spec/Aontu/Text.lean` too, each a function
from bytes to text. base64 pads its last group with `=`, base64url
doesn't pad, and hex writes lowercase digits:

<!-- test: quote spec/Aontu/Text.lean -->
```lean
def Encoding.write : Encoding → List ℕ → List Char
  | .base64 => b64Encode '+' '/' true
  | .base64url => b64Encode '-' '_' false
  | .hex => hexEncode
```

`decode` reads the text that `encode` writes, and no other spelling of
the same bytes. A last group of two characters spells one byte, and
its second character must hold no bits beyond that byte, so `aA==`
decodes and `aG==` doesn't:

<!-- test: quote spec/Aontu/Text.lean -->
```lean
def b64Group2 (x y c0 c1 : Char) : Option (List ℕ) := do
  let v0 ← b64Value? x y c0
  let v1 ← b64Value? x y c1
  if v1 % 16 = 0 then some [v0 * 4 + v1 / 16] else none
```

`utf8Decode` then reads the bytes as UTF-8, strictly, so
`decode("ff", hex)` is an error: a string holds characters. A name that
is no encoding is an error too, and so is any argument but a string.
The rows are ec0 on, and both engines answer every one as the
definition does.

`split` cuts a string into fields at a separator and keeps the empty
ones, so `split("a,,b", ",")` is `["a", "", "b"]` and
`join(split(s, sep), sep)` is `s`. A string separator is a literal,
cut at each occurrence from the left, and `""` cuts between every two
code points:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def splitText (s sep : String) : List String :=
  if sep = "" then s.toList.map Char.toString else s.splitOn sep
```

The rows are x1332 on, and both engines answer every one as the
definition does, two calls with the wrong number of arguments among
them.

### Matches of a pattern

Where its separator is `re(p)`, `split` cuts at the pattern's matches.
`rep(s, p, sub)` replaces every match of the pattern `p` in `s`. Write
`rep.aontu`:

<!-- test: scenario rep -->
<!-- test: file rep.aontu -->
```aontu
day: rep("2026-09-04", "([0-9]+)-([0-9]+)-([0-9]+)", "$3/$2/$1")
dashes: rep("aa", "a*", "-")
runs: split("a1b22c", re("[0-9]+"))
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu rep.aontu
{
  "dashes": "-",
  "day": "04/09/2026",
  "runs": [
    "a",
    "b",
    "c"
  ]
}
```

Where a match falls is the host's pattern engine's to say, as which
strings a pattern admits is, so `Host` holds `find`, the leftmost match
at or after a code point. Which matches a call reads is the
definition's. A scan resumes where the last match stopped, and an
empty match that starts there counts for nothing, so `rep("aa", "a*",
"-")` replaces `aa` and leaves the empty match after it alone:

<!-- test: quote spec/Aontu/Text.lean -->
```lean
def scanMatches (find : ℕ → Option Match) (len : ℕ) : ℕ → ℕ → Option ℕ → List Match
  | 0, _, _ => []
  | fuel + 1, pos, last =>
    if len < pos then [] else
    match find pos with
    | none => []
    | some m =>
      let empty := m.stop == pos
      let rest := scanMatches find len fuel (if empty then pos + 1 else m.stop) (some m.stop)
      if empty && last == some m.start then rest else m :: rest
```

A replacement writes `$1` to `$9` as the groups captured them, `$&` as
the whole match and `$$` as one `$`. Any other `$`, or a group the
pattern hasn't got, makes the call an error, and `subReads` reads the
replacement for that before the call scans the text, so
`rep("abc", "x", "$9")` is an error though nothing matches:

<!-- test: quote spec/Aontu/Text.lean -->
```lean
def subReads (n : ℕ) : List Char → Bool
  | [] => true
  | '$' :: '$' :: rest | '$' :: '&' :: rest => subReads n rest
  | '$' :: d :: rest => decide ('1' ≤ d ∧ d ≤ '9' ∧ d.toNat - 48 ≤ n) && subReads n rest
  | ['$'] => false
  | _ :: rest => subReads n rest
```

So is a pattern outside the subset that both engines' pattern engines
read alike. The reference states that subset on a pattern's syntax,
which the definition doesn't hold, so `Host` holds `portable` as well,
and `groups`, how many groups such a pattern captures.

The oracle's host reads fixed patterns alone, so the rows hold no
other pattern but four that the subset excludes. The rows are x1404 on
for `rep` and v0 on for `split` at a pattern, and x1959 on for a
replacement over a text with no match. Both engines answer every one as
the definition does, two calls with the wrong number of arguments among
them.

## 25. The parent type

`super` answers the immediate parent type of its argument: a scalar's
kind, a kind's parent, and a container of its members' parents. Write
`parent.aontu`:

<!-- test: scenario parent -->
<!-- test: file parent.aontu -->
```aontu
a: super(1)
b: super("")
c: super({ n: *1 })
d: super(integer & min(3))
```

and `parent-data.aontu`:

<!-- test: file parent-data.aontu -->
```aontu
a: 7
b: "x"
c: n: 2
d: 4
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet parent.aontu parent-data.aontu
verdict: valid
```

`super("")` is every string, where `super("a")` is the non-empty ones,
and a meet that holds a kind has that kind for its parent, so `d` is
an integer. The call is `Val.super` in `spec/Aontu/Syntax.lean`, the
same parent a lone preference's normal form, `*x | super(x)`, already
reads. The definition applies it to the argument before its normal
form, so a preference reads as its default at any depth:
`super({ n: *1 })` is `{ n: integer }`, and `n: 1.5` is invalid.

The rows are x1221 on, and both engines answer every one as the
definition does, two calls with the wrong number of arguments among
them.

`copy` makes a value that carries nothing of where it came from: it
clears the marks, `type()` and `hide()`, and the seal, at every depth,
of any argument, a literal's as a reference's. Write `copy.aontu`:

<!-- test: scenario copy -->
<!-- test: file copy.aontu -->
```aontu
a: copy(close({ x:1 }))
b: copy(hide(2))
```

and `copy-data.aontu`:

<!-- test: file copy-data.aontu -->
```aontu
a: { x:1 y:2 }
b: 2
```

<!-- test: run -->
```sh
$ aontu vet copy.aontu copy-data.aontu
verdict: valid
```

Without the copies, `close({ x:1 })` refuses the key `y`, and the
document is `invalid`. The copy is open, and `b` is a visible member,
which the output holds. The definition reads the argument's normal
form, so that a name or a path has expanded into its value, a type's
seal among it, and then clears its marks with `Val.unmark`, the reading
a reference copies with, and opens every map and list in it:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .copy =>
    match args with
    | [x] => (normaliseD ds x).unmark.unseal
```

The rows are cp0 on, in `test/spec/def-path.tsv`, and both engines
answer every one as the definition does.

## 26. The component tree

The ten component functions build the nodes of a component tree, each
the sealed map of its component's name, its `props` and its `children`.
Write `tree.aontu`:

<!-- test: scenario tree -->
<!-- test: file tree.aontu -->
```aontu
page: file("index.ts", ["export {}"])
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu tree.aontu
{
  "page": {
    "children": [
      {
        "children": [],
        "cmp": "Line",
        "props": {
          "src": "export {}"
        }
      }
    ],
    "cmp": "File",
    "props": {
      "name": "index.ts"
    }
  }
}
```

A string spec fills the component's main prop, a `file`'s `name` here,
riders and all, so `folder(meta("src", {title: "x"}))` keeps its
`meta` on the `name` it fills, in both engines. A bare string child
stands for a line, so `"export {}"` is a `Line` node. One table says
which components each holds:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Cmp.kids : Cmp → List Cmp
  | .project => [.project, .folder, .file, .copyfiles]
  | .folder => [.folder, .file, .copyfiles]
  | .file => [.content, .line, .fragment, .inject, .listitems, .copyfiles]
  | .content | .line | .copyfiles => []
  | .fragment => [.slot, .content, .line, .listitems]
  | .slot => [.content, .line, .fragment, .listitems]
  | .inject => [.content, .line, .listitems]
  | .listitems => [.content, .line, .fragment]
```

A prop the component doesn't admit is an error, and so is a child it
doesn't hold, a `line` under a `folder` among them. A name that the
component requires can't be `""`, but a span of text can, so `line("")` is a
blank line, and `listitems` must hold a list at `item`. A node is any
map whose `cmp` names a component, so a node written out by hand is a
child too.

The node's seal makes data with another key beside `cmp`, `props` and
`children` invalid, and its props and children are open. Both engines
also hold them open against an enclosing `close()`, as `open()` holds a
value, which step 8 comes to, and the definition's nodes don't carry
that mark yet, so no row closes a node. The rows are x1677 on, and both engines answer every one
as the definition does, three calls with the wrong number of arguments
among them.

## 27. A list from a template

`each(d, t)` makes one list element for each member of `d`, the
template `t` read for that member, with the hole `_` standing for it.
Write `each.aontu`:

<!-- test: scenario each -->
<!-- test: file each.aontu -->
```aontu
names: each(["web" "auth"], upper(_))
files: each(["web" "auth"], { path:_ + ".ts" })
ports: each([port:80], _ & { tcp:true })
values: each({ b:2 a:1 }, _)
loud: filter(["WEB" "auth"], upper(_))
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu each.aontu
{
  "files": [
    {
      "path": "web.ts"
    },
    {
      "path": "auth.ts"
    }
  ],
  "loud": [
    "WEB"
  ],
  "names": [
    "WEB",
    "AUTH"
  ],
  "ports": [
    {
      "port": 80,
      "tcp": true
    }
  ],
  "values": [
    1,
    2
  ]
}
```

`resolveD` reads every term for a member, `b`, which a hole reads as,
and reads a call by `resolveCall`, where an `each` reads its template
once for each member of its data, the member bound inside the members
of the generators around it (`Val.bindIn`), so that `outer(n)` reads
the one `n` levels out:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .each =>
    match args with
    | [d, t] =>
      if here.isNone && (resolveD ds b here d).holdsKey then .call .each [resolveD ds b here d, t] else
      match (normaliseD ds (resolveD ds b here d)).armRead.members ds with
      | some ms =>
        if (ms.zipIdx.map fun m => resolveD ds (some (Val.bindIn b m.1)) (stepped here (.seg (.idx m.2))) t).any
            (fun e => (normaliseD ds e).marked && ds.markClashes none e) then .nil else
        (Val.list ((ms.zipIdx.map fun m => resolveD ds (some (Val.bindIn b m.1)) (stepped here (.seg (.idx m.2))) t).filter
          fun e => !(normaliseD ds e).isAbsent && !(normaliseD ds e).marked) none false).rideMoves
          (resolveD ds b here d).moves
      | none =>
        if (normaliseD ds (resolveD ds b here d)).isAbsent then .absent
        else if (resolveD ds b here d).pending ds then .call .each [resolveD ds b here d, t]
        else .nil
    | _ => callRest ds here f (rs ())
```

So the template replaces the member, unless the template names the
hole: `files` builds new maps, and `ports` meets each member with
`{ tcp:true }`. A map's members come in key order, as `values`
shows. A nested `each` binds its own hole, and an `each` over a string
or a number is an error. A spread has no hole. A `filter` binds its
own: it reads its condition once for each member it tries, so `loud`
keeps `"WEB"`, which `upper(_)` doesn't change.

`apply(v, f)` makes the one instance `each([v], f)` would, standing
where the call stands rather than at an index: `apply("hello",
upper(_))` is `"HELLO"`, `apply(1, {n: _})` is `{"n": 1}`, and an `f`
with no hole is `f`. A generator or an `apply` inside `f` binds its
own hole, as inside a template:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .apply =>
    match args with
    | [v, f] =>
      if here.isNone && (resolveD ds b here v).holdsKey then .call .apply [resolveD ds b here v, f] else
      if (normaliseD ds (resolveD ds b here v)).isAbsent then .absent
      else if (resolveD ds b here v).pending ds then .call .apply [resolveD ds b here v, f]
      else resolveD ds (some (Val.bindIn b (normaliseD ds (resolveD ds b here v)))) here f
    | _ => callRest ds here f (rs ())
```

Rows ap0 on of `test/spec/def-call.tsv` hold it, and both engines
answer every one as the definition does.

An instance that carries a mark of its own holds no position in the
list, as a written list's marked element holds none, so
`each([1, 2], hide(_))` is `[]`, and a marked instance that clashes
makes the list `nil`, as `[hide(1 & 2)]` is. Rows from
x2253 on of `test/spec/def-call.tsv` hold these, and both engines
answer every one as the definition does.

The rows are x1809 on, and both engines answer every one as the
definition does, two calls with the wrong number of arguments among
them. Step 29 reads `key()` in a template.

A path to an `each` copies its value as a reference does, with its
marks cleared, and the generator's own value keeps them: beside
`x: each([1], {a: hide(_), b: _})`, the path `v: $.x` generates
`[{"a": 1, "b": 1}]`, and `x` still generates `[{"b": 1}]`. A marked
element holds no position in a list, so the copy has none to show:
beside `x: each([1, 2], [hide(_), _])`, both `x` and `v: $.x` generate
`[[1], [2]]`, and beside `x: sum([hide(1), 2])`, `v: $.x` is `2`, the
sum of the list the call reads. Rows from rn69 on of
`test/spec/def-path.tsv` hold a list's, a map's and a `pack`'s
template, a fold, a mark around the whole template and a preference,
and both engines answer every one as the definition does.

Outside a template, nothing binds a hole: `&` is a meet, and a meet
never fills one. A hole nothing binds is an error of the schema
wherever it stands, before any data is read. Write `unbound.aontu`:

<!-- test: file unbound.aontu -->
```aontu
v: upper(_) & "a"
```

and `unbound-data.aontu`:

<!-- test: file unbound-data.aontu -->
```aontu
v: "A"
```

and vet the data against it:

<!-- test: run -->
```sh
$ aontu vet unbound.aontu unbound-data.aontu
verdict: error

$.v: hole_unbound [parse]
  [aontu/hole_unbound]: Cannot parse value at path $.v
  schema: unbound.aontu:1:10 (_)
$ echo $?
4
```

The definition asks whether a term holds such a hole as it's written
(`Val.freeHole`): the hole, at any depth, but in the template of a
generator or an `apply` and in a `filter`'s condition, whose holes
those bind:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Val.freeHole (h : String → Bool) : Val → Bool
  | .hole => true
  | .call .outer args => levelOf args == some 0
  | .alias n => h n
  | .call .each (d :: ts) | .call .pack (d :: ts) | .call .apply (d :: ts) => d.freeHole h || tmplItems h ts
  | .call .emit [d, .alias _] => d.freeHole h
  | .call .emit (d :: ts) => d.freeHole h || tmplItems h ts
  | .call _ args => freeItems h args
  | .filter s c => s.freeHole h || c.tmplFree h
  | .map fs spread _ => freeFields h fs || freeOpt h spread
```

A template counts only what its binder doesn't bind (`Val.tmplFree`):
a hole in a spread's template, which binds none, and a name whose body
holds a hole, since a hole binds only where it's written. A name is
such a name when its body holds one, read to a fixed point, so a name
that uses such a name is one too:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.holeNames (ds : Decls) : List String :=
  (List.range ds.length).foldl
    (fun hs _ => (ds.filter fun d => d.2.freeHole fun n => hs.contains n).map (·.1)) []
```

and the schema doesn't stand where the document holds either:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.illFormedR (ds : Decls) (S : Val) : Bool :=
  ds.identMisplaced S || ds.bodyIll || S.miscounts || ds.any (·.2.miscounts) ||
    S.badIndex || ds.any (·.2.badIndex) ||
    S.freeHole (fun n => ds.holeNames.contains n) ||
    S.outerFree (fun n => ds.outerNames.contains n) false 0 ||
    ((normaliseD ds (ds.readR S)).staged ds).illFormed
```

So `v: upper(_) | "x"` is an error too, its arm read as written, and so
is `x: apply("a", %F)` beside `%F = upper(_)`, as a name doesn't carry
its body's binding. A name nothing uses holds its hole harmlessly, and
an `emit` reads a table that is a name as its rules (step 40). With
nothing to fill a hole, a meet is only a meet, and `vet` meets the data
with the schema as it meets any two values:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.readJ (ds : Decls) (S : Val) (j : Data) : Val :=
  resolveD ds none (some []) (.meet (expandF ds j.term.size (ds.readR S)) j.term)
```

The reading expands the schema's names once more before the meet, for
as many turns as the data holds terms, so that a table that names
itself, step 40's, can walk a tree the data supplies as deep as the
data goes.

The rows are hv0 on of `test/spec/def-call.tsv` and dp0 on of
`test/spec/def-path.tsv`, and both engines answer every one as the
definition does, with the code `hole_unbound`.

A `match` reads the hole as any term does. In a template the generator
binds it, and makes the match once for each member, on the member.
Write `sizes.aontu`:

<!-- test: file sizes.aontu -->
```aontu
sizes: each([1 2 3], match(_, 1, "one", 2, "two", "many"))
```

<!-- test: run -->
```sh
$ aontu sizes.aontu
{
  "sizes": [
    "one",
    "two",
    "many"
  ]
}
```

Outside a template nothing binds the scrutinee, and
`label: match(_, 1, "one", "other")` is `hole_unbound` whatever the
data gives at `label`. The match doesn't wait for the data: a `match`
selects by its scrutinee, and what the data gives meets the arm the
match takes, so nothing ever fills the hole. Rows th0 on of
`test/spec/def-trial.tsv` hold a match in a template, by `each`, by
`pack` and in a `filter`'s condition, and rows tf0 on a match over a
hole nothing binds. Both engines answer every one as the definition
does.

## 28. A map from a template

`pack(d, t)` makes one map member for each member of `d`, under the
member's key: a map's own keys, or each string of a list, which is its
own key. Write `pack.aontu`:

<!-- test: scenario pack -->
<!-- test: file pack.aontu -->
```aontu
deploy: pack(["web" "auth"], { image:"acme/" + _ })
totals: pack({ b: [1 2] a: [3] }, sum(_))
loud: pack(["web"], upper(_))
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu pack.aontu
{
  "deploy": {
    "auth": {
      "image": "acme/auth"
    },
    "web": {
      "image": "acme/web"
    }
  },
  "loud": {
    "web": "WEB"
  },
  "totals": {
    "a": 3,
    "b": 3
  }
}
```

`resolveCall` reads a `pack` as it reads an `each`, its template once for
each member, but into an open map:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .pack =>
    match args with
    | [d, t] =>
      if here.isNone && (resolveD ds b here d).holdsKey then .call .pack [resolveD ds b here d, t] else
      match (normaliseD ds (resolveD ds b here d)).armRead.keyedMembers ds with
      | some ms =>
        (Val.map ((mergeKeys [] (ms.map fun m => (m.1, resolveD ds (some (Val.bindIn b m.2)) (stepped here (.seg (.key m.1))) t))).map
          fun m => (m.1, false, m.2)) none false).rideMoves (resolveD ds b here d).moves
      | none =>
        if (normaliseD ds (resolveD ds b here d)).isAbsent then .absent
        else if (resolveD ds b here d).pending ds then .call .pack [resolveD ds b here d, t]
        else .nil
```

`Val.keyedMembers` pairs each member with its key. It reads a map's
members in key order and leaves out a marked member or an optional one
that generates nothing, as a fold does. A list's members are its
strings, each its own key. A key the list names twice makes one
member, its instances met by `mergeKeys`, as a map's repeated key is. A list holding anything
but a string is an error, `pack([1], {})`, and so is data that isn't a
bag. The map is open, so `pack(["a"], {x: 1}) & {b: 2}` holds `b` too.

The templates here don't use `key()`, which step 29 reads. The rows
are x2064 on, and both engines answer every one as the definition does.

## 29. A key where it stands

`key(n)` reads the key `n` levels up from the place it stands: `key(0)`
its own key, `key()` its parent's, and `""` past the top. A list's
index reads as its digits. Write `key.aontu`:

<!-- test: scenario key -->
<!-- test: file key.aontu -->
```aontu
a: b: { c:key() d:key(0) e:key(2) }
l: [key(0) x:key(1)]
deploy: pack(["web" "auth"], { image:"acme/" + key() })
order: each(["p" "q"], { slot:key() })
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu key.aontu
{
  "a": {
    "b": {
      "c": "b",
      "d": "d",
      "e": "a"
    }
  },
  "deploy": {
    "auth": {
      "image": "acme/auth"
    },
    "web": {
      "image": "acme/web"
    }
  },
  "l": [
    "0",
    {
      "x": "1"
    }
  ],
  "order": [
    {
      "slot": "0"
    },
    {
      "slot": "1"
    }
  ]
}
```

The term `keyUp n` is `key(n)` as written. `keyUpAt` reads it at a
position, the steps from the top:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
/-- `key(n)` read at the position `pos`, outermost step first: the text of
the step `n` levels up, `""` where there is none, and, where that step is
the member a spread holds, the `key` the spread reads at its own position,
or `key(n)` still beneath it. -/
def keyUpAt (pos : List Step) (n : ℤ) : Val :=
  if n < 0 then .lit (.str "") else
  match pos.reverse[n.toNat]? with
  | some (.seg s) => .lit (.str s.text)
  | some .spread => if n = 0 then .key else .keyUp n
  | none => .lit (.str "")
```

`resolveD` carries the position each term stands at. A map's member
stands one key below the map, and a list's element one index below, at
the index it takes among the elements that hold a position:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .map fs spread closed =>
    .map (resolveFields ds b here fs) (resolveSpread ds none (stepped here .spread) spread) closed
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def resolveElems (ds : Decls) (b : Option Val) (here : Option (List Step)) : ℕ → List Val → List Val
  | _, [] => []
  | i, v :: vs =>
    resolveD ds b (stepped here (.seg (.idx i))) v :: resolveElems ds b here
      (if (normaliseD ds (resolveD ds b (stepped here (.seg (.idx i))) v)).isAbsent ||
        (normaliseD ds (resolveD ds b (stepped here (.seg (.idx i))) v)).marked then i else i + 1) vs
```

and a key reads the position it stands at:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .keyUp n =>
    match here with
    | some pos => keyUpAt pos n
    | none => .keyUp n
```

A template stands where its instance lands, under the member's key in
a `pack` and at its index in an `each`, so `deploy` names each image
and `order` numbers each slot. A `filter`'s condition stands where the
member it tries lands, under its key, or at the index a list's member
takes among those kept. So `filter(["x", "0", "1"], key(0))` keeps
`"0"` and `"1"`, each tried at index `0` and then `1`. At a spread's own
position, `key(0)` is the term `key` that step 18 reads under each
member's key, and `key(1)` the key of the spread's container.

A path copies its target's term with the keys in it unread, and they
read where the path lands. Write `ref.aontu`:

<!-- test: scenario ref -->
<!-- test: file ref.aontu -->
```aontu
a: x: key()
b: $.a
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu ref.aontu
{
  "a": {
    "x": "a"
  },
  "b": {
    "x": "b"
  }
}
```

The root a path reads is the document read with its keys as written,
and the verdict reads the document with each key placed:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- How a document reads: its term expanded and filled, with its
selections made and each key placed, the document standing at the top,
and the directives on its places read again (`Val.directed`), so that a
bare `close()` seals what a call makes at its place (ruling 121), and
one a call's template writes seals where the template lands. -/
def Decls.readR (ds : Decls) (S : Val) : Val := (resolveD ds none (some []) (ds.read S).filled).directed

/-- How a document reads with its keys as written: the root its paths
read, so that a key a path reaches reads where the path lands. -/
def Decls.readU (ds : Decls) (S : Val) : Val := (resolveD ds none none (ds.read S).filled).directed
```

A literal meets an unplaced key as a pair, as it meets a call the
reading hasn't made, so the data a path's target holds stays beside
the key. Against `{"a": {"x": "a"}, "b": {"x": "b"}}`, then, `ref.aontu`
is invalid in both engines, since `b` copies `x: key() & "a"` and its
key reads `"b"`.

In the root a path reads, a computation over a key waits for the key's
place too: each `match` whose arms hold a key stays as written, and so
does each call and each generator whose arguments hold one, and each
`filter` whose condition does. A path copies the computation, and it's
made where the path lands.
Write `calc.aontu`:

<!-- test: scenario calc -->
<!-- test: file calc.aontu -->
```aontu
a: "q" + key()
b: c: $.a
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu calc.aontu
{
  "a": "q",
  "b": {
    "c": "qb"
  }
}
```

At `a`, `key()` reads past the top, so `a` is `"q"`, and the copy at
`b.c` reads `"b"`. Had the root made the sum where it stands, at `a`,
the copy would hold `"q"`, which refuses the data `{"b": {"c": "qb"}}`.

The rows are x2121 on and r0 on, and both engines answer every one as
the definition does. A path into a generator's output rereads its keys
where it lands, as a path to the generator itself does, and so does a
path shallower than its target: rows from `key-reread-into-pack-output`
on of `test/spec/gen-key.tsv` hold both engines to the first. Three
shapes have no row:

- A key deeper in a spread than its own position, `&: {name: key()}`,
  which both engines read as the member's key, has no rule yet.
- A path to a generator whose list argument holds a key,
  `each([key()], _)`, changes the generator's own value at its target
  in both engines, and a path to `upper(key())` does in the Go engine,
  which #468 records.
- A path to a `filter` whose condition holds a key leaves the `filter`
  in the path's declaration, which the checker can't read. The
  definition generates the copy both engines do, but a literal that
  meets a term under that declaration stays undecided.

## 30. Variables

A variable, `$foo`, takes its value from the program that runs the
document rather than from the document. The API binds it, as
[the API reference](reference-api.md#variables) shows, and `aontu`
itself binds none. The definition reads a variable as a name that the program
declares, beside the aliases the document declares:

<!-- test: quote spec/Aontu/Names.lean -->
```lean
/-! ## Variables

A variable, `$name`, is a name the calling program declares where the
document declares an alias: the reading is the document's with the
program's declarations beside its own, each under `$` and the name,
which no alias can be written as, since an alias begins with a letter.
A variable no program declares is a name declared nowhere, an error. -/

/-- The variable `$n`: the name the calling program declares it under. -/
def Val.var (n : String) : Val := .alias ("$" ++ n)

/-- The declarations a document reads under the bindings `vs` the
calling program makes: its own, and each variable's value under its
name, as `Val.var` reads it. A binding is any value the program builds,
a kind as well as data. -/
def Decls.withVars (ds : Decls) (vs : List (String × Val)) : Decls :=
  ds ++ vs.map fun v => ("$" ++ v.1, v.2)
```

So a variable reads as an alias does. It meets like any value, so
`$foo & integer` is `11` where the program binds `foo` to `11`. A
binding can be a kind as well, so `$kint & $foo` is `11` too where the
program binds `kint` to `integer`. A variable stands anywhere a value
can: in a list, in a call's argument, as a default, and as the data a
generator reads. A variable the program doesn't bind is a name
declared nowhere, which is an error.

A variable can stand as a path's step too, as in `$.q.$foo`. The step
is the text of the scalar the program binds, which then reads a map or
a list as any written step does in step 9:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- A variable's step: the text of the scalar the calling program binds
it to, a string as itself, a number as `Number.text` writes it and a
boolean as `true` or `false`, as both ports take a step only from a
scalar. A variable bound to nothing, to `null`, to a container or to
any other term, one that generates text among them, names no step. -/
def Decls.bindSeg (ds : Decls) : Seg → Option Seg
  | .var n =>
    match ds.filter (·.1 == "$" ++ n) with
    | [(_, .lit (.str s))] => some (.key s)
    | [(_, .lit (.num x))] => some (.key x.text)
    | [(_, .lit (.bool b))] => some (.key (if b then "true" else "false"))
    | _ => none
  | s => some s
```

So where the program binds `foo` to `11`, `$.q.$foo` reads the key
`"11"` of a map and the index `11` of a list. A variable bound to a
kind, to `null`, to a map, or to a term that only generates text, such
as `*"a" | string`, names no step, as in both engines, so its path is an
error.
What a document with paths generates is the output of its reading with
the paths read as names from the schema alone, once `OutputP` has made
its relative paths absolute, as `VetP` does in step 9:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
/-- What a document whose paths are absolute generates, where every
path resolves: the output of the document with its paths read as names
from the schema alone. -/
def OutputA (ds : Decls) (root : Data) (S : Val) (j : Data) : Prop :=
  ds.Resolves S ∧ OutputD (ds.withPathsS S).1 root ((ds.withPathsS S).1.readR (ds.withPathsS S).2) j
```

The shared test suite binds one set of variables for every row, and
the rows i0 to i33 of `test/spec/def-gen.tsv` read them, the oracle
binding the same set. Rows from i22 on stand a variable as a path's step,
each kind of scalar the runners bind among them, as the first step and
twice in one path. Both engines answer every one as the definition
does. A float, a big integer and a big decimal bind too and have no
row of their own, since the rows write no number but an integer as
JSON, though each names a step.

## 31. Path values

`path(p)` holds the address `p` spells, as data: where it points, not
what's there. So `cap: path($.a.b)` generates `"$.a.b"`, whatever
`$.a.b` holds, if anything. The definition holds an address as data of
its own:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- An address, what a path value is (`path(p)`): where it starts, `0`
for the document's root `$` and `n` for the `n` dots a relative path
starts with, and its steps, each the text it's written with. -/
structure Addr where
  up : ℕ
  steps : List String
  deriving DecidableEq

/-- An address as text: `$` with each step after a dot from the root,
and from a relative start its dots, then its steps between dots, so
`.b` from the map or list that holds the path and `..b` a step up. -/
def Addr.text (a : Addr) : String :=
  match a.up with
  | 0 => "$" ++ String.join (a.steps.map ("." ++ ·))
  | n => String.mk (List.replicate n '.') ++ ".".intercalate a.steps
```

An address is a datum, `Data.addr` among the data of step 6. JSON
writes it as its text, and no JSON text reads as one, so `vet` refuses
the string that data writes for a path value, as both engines do: the
data `{"v": "$.a"}` against the schema `v: path($.a)` is `invalid`.
Data that holds addresses has to be an aontu document.

A path value isn't a literal, since two of them meet without being
equal: `path($.a) & path($.a.b)` is `path($.a.b)` in both engines. An
address that opens another names the same place, less precisely. So a
path value admits each address its own opens:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- `a` opens `b`: they start alike, and `a`'s steps begin `b`'s, so
`b` is `a` told as precisely or more. -/
def Addr.Opens (a b : Addr) : Prop := a.up = b.up ∧ a.steps <+: b.steps
```

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- A path value admits each address its own opens: itself, and every
  address that adds steps to it, so that two paths meet by the prefix
  rule. It refuses every other value. -/
  | addr {a b : Addr} : a.Opens b → Judge env root true (.addr a) (.addr b)
  | addrNot {a : Addr} {j : Data} :
      (∀ b, j = .addr b → ¬ a.Opens b) → Judge env root false (.addr a) j
```

The prefix rule then needs no rule of its own. What two path values
both admit is what the longer admits, where one opens the other, and
nothing where neither does, since of two addresses that both open a
third, one opens the other. The meet of step 10 computes it:

<!-- test: quote spec/Aontu/Meet.lean -->
```lean
/-- The meet of two path values, by the prefix rule: the one the other
opens, so the longer, and `nil` where neither opens the other. -/
def addrMeet (a b : Addr) : Val :=
  if a.Opens b then .addr b else if b.Opens a then .addr a else .nil
```

The order follows as well: a prefix subsumes its extensions, so
`path($.a)` subsumes `path($.a.b)` and not the other way round. Two
addresses that start apart open nothing of each other, so `path(.a)`
and `path($.a)` meet in `nil`. A path value generates its own address,
as a literal generates its value, by the clause of `Gen` that step 13
lists:

<!-- test: quote spec/Aontu/Tour.lean -->
```lean
/-- `path($.a)` and `path($.a.b)`, the second's address one step past
the first's. -/
abbrev pathA : Val := .addr ⟨0, ["a"]⟩
abbrev pathAB : Val := .addr ⟨0, ["a", "b"]⟩

/-- `path($.a)` admits `$.a.b`, an address its own opens… -/
example : Instance .empty pathA (.addr ⟨0, ["a", "b"]⟩) := ⟨by decide, .addr ⟨rfl, by decide⟩⟩

/-- …and refuses the string `"$.a"`, which no address is. -/
example : ¬ Instance .empty pathA (.str "$.a") := fun ⟨_, h⟩ => nomatch h

/-- The two meet in the longer, which generates its own address. -/
example : output (.meet pathA pathAB) = some (.addr ⟨0, ["a", "b"]⟩) := by decide

/-- A prefix subsumes its extensions. -/
example : pathAB ⊑[.empty] pathA := addr_le_addr ⟨rfl, by decide⟩
```

`path` alone admits every address and generates none. No other kind
shares a value with it, `string` among them, so `string & path($.a)`
is `nil`, as in both engines.

`path` handed a string converts the string's text to an address, as
both engines do, so `path("$.a")` is `path($.a)`. Text with no start
reads from one dot, so `path("a.b")` is `path(.a.b)`:

<!-- test: quote spec/Aontu/Data.lean -->
```lean
/-- Address text read as an address. -/
def Addr.ofText? (t : String) : Option Addr :=
  match t.toList with
  | '$' :: '.' :: cs => (addrSteps [] cs).map (Addr.mk 0)
  | '$' :: _ => none
  | '.' :: cs => (addrSteps [] (leadDots cs).2).map (Addr.mk ((leadDots cs).1 + 1))
  | cs => (addrSteps [] cs).map (Addr.mk 1)
```

Each step is one or more letters, digits, `_` or `-`, which
`addrSteps` reads. Text that spells no address, such as `""`, `"$"`,
`"a..b"` or `"a b"`, is an error, as is any other scalar and a
container. A string a call computes converts once it's settled, so
`path("$." + "a")` is `path($.a)`, and a path value comes back as it
is. Rows k0 to k104 of `test/spec/def-call.tsv` hold each, and both
engines answer every one as the definition does.

Rows from k0 on of three files hold this: `test/spec/def-gen.tsv` what path
values generate, `test/spec/def-verdict.tsv` how `vet` judges data
against them, and `test/spec/def-subsume.tsv` which one subsumes
which. Both engines answer every row as the definition does.

A string constraint reads an address by its spelling: `min`, `max`,
`above` and `below` with a
string end, `len`, `re` and `format` each admit an address whose text
they'd admit as a string:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  | minStr {b s : String} : b ≤ s → Judge env root true (.min (.str b)) (.str s)
  | minAddr {b : String} {a : Addr} : b ≤ a.text → Judge env root true (.min (.str b)) (.addr a)
```

A path value admits each address it opens, so the meet admits those
whose spelling passes, and generates the path value's own address where
it passes, in every order of the meets: `len(3) & path($.a)` is
`"$.a"`, and so is `path($.a) & len(3)`, and
`path($.a) & path($.a.b) & len(5)` is `"$.a.b"`. Where the address the
value spells doesn't pass, the meet generates nothing, which `vet`
reads as `incomplete`, whether a longer address could pass or none
could, so `len(5) & path($.a)` and `max("$.a") & path($.b)` are both
incomplete. A trial reads it alike, so
`path($.a) & must(len(5))` is incomplete, where step 14 reads a trial's
refusal of a map or a list at generation as `invalid`: the schema
writes the address, so no data can be at fault. Rows from ks0 on of
`test/spec/def-gen.tsv` and `test/spec/def-verdict.tsv` hold
addresses that pass and addresses a constraint or a trial refuses, in
every order of the meets, and both engines answer every one as the
definition does.

The order follows the spellings. Every address spells with `$` or `.`
first, so its text sits at `"$"` or above and below `"/"`.
`string & empty()` admits no address, so it's above `min(t)` only where
`"/" ≤ t`, which is `min_str_le_anyString` in
[`spec/Aontu/Subsume.lean`](../spec/Aontu/Subsume.lean), and above no
pattern that matches an address's spelling, which is
`re_not_le_anyString`. `string` refuses `""` too, and it's above
`min(t)` where `"/" ≤ t`, which is `min_str_le_string`. Rows from ks0 on
of `test/spec/def-subsume.tsv` hold nine string bounds under each, and
both engines answer every one as the definition does.

Both engines hold such a constraint on the path value until it
generates, so `above("$.a") & path($.a) & path($.a.b)` is `"$.a.b"`, as
`path($.a.b) & path($.a) & above("$.a")` is. Until then the value has
no text in either engine, as the meet has none here: `+` and `join`
wait on it, so `(path($.a) & len(3)) + "/n"` is incomplete.
`neq` takes path values as its ends, rather than reading a spelling,
which the definition doesn't hold yet. It holds `path($."a.b")` as one
step, a key with a dot in it, where both engines split it into two,
which #475 tracks.

## 32. Grammars

`abnf(g)` compiles a grammar in Augmented Backus–Naur Form (ABNF) and
answers its source, and `parse` runs one: handed a string it answers
the syntax tree as maps and lists, and alone it's the constraint of
the strings the grammar parses whole. The definition leaves compiling and parsing to the host,
as it leaves patterns: step 4's `Host` says which grammars compile,
`compiles`, and the tree a grammar's parse of a string builds, `tree`,
none where it fails. The two calls read them:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- What `abnf` makes of a string, read as a call reads its argument:
the string itself, a grammar's source, where the host's compiler
compiles it, and refused where it doesn't, as for any other scalar and
a container; waiting for anything else. -/
def abnfOf (ds : Decls) (g : Val) : Made :=
  match (normaliseD ds g).operand with
  | .lit (.str t) => if host.compiles t then .made (.lit (.str t)) else .refused
  | .lit _ | .map _ _ _ | .list _ _ _ => .refused
  | _ => .waits

/-- What `parse` makes of a grammar's text: alone, the constraint of the
strings it parses whole, which admits none where it doesn't compile;
with a string, the tree the host's parser builds, as data, and refused
where the string is empty or the grammar doesn't read it. A scalar that
isn't a string and a container are refused, and anything else waits. -/
def parseOf (ds : Decls) (g : Val) (v : Option Val) : Made :=
  match (normaliseD ds g).operand with
  | .lit (.str t) =>
    match v.map fun v => (normaliseD ds v).operand with
    | none => .made (.grammar t)
    | some (.lit (.str s)) =>
      if s = "" then .refused else
        match host.tree t s with
        | some d => .made d.term
        | none => .refused
    | some (.lit _) | some (.map _ _ _) | some (.list _ _ _) => .refused
    | some _ => .waits
  | .lit _ | .map _ _ _ | .list _ _ _ => .refused
  | _ => .waits
```

A failure to parse is a refusal, so `parse(g, "x")` is an error where
the grammar doesn't read `"x"`, and the empty string parses under no
grammar. Alone, `parse(g)` is a constraint as `re` is, `Val.grammar`,
which admits a string the grammar parses whole:

<!-- test: quote spec/Aontu/Admits.lean -->
```lean
  /-- `parse(g)` admits the strings the host's parser reads whole under
  the grammar `g`, the empty string under none, and refuses every other
  value: a grammar that doesn't compile reads no string, so it admits
  nothing. -/
  | grammar {g s : String} :
      s ≠ "" → (host.tree g s).isSome = true → Judge env root true (.grammar g) (.str s)
  | grammarNot {g : String} {j : Data} :
      (∀ s, j = .str s → s ≠ "" → (host.tree g s).isSome = false) →
      Judge env root false (.grammar g) j
```

So `parse(g)` of a grammar that doesn't compile admits nothing, and
generates nothing either, where `abnf` and `parse(g, v)` of it are
errors, as in both engines. Unlike `re`, whose predicate on two strings
no checker can run, the host's `tree` is a function, so step 17's
checker reads `parse(g)`.

The oracle's host reads a grammar of one rule whose body is one quoted
literal, which ABNF matches without regard to case, or exactly after
`%s`, and builds its tree: the rule, the text it matched, and no
children. Rows g0 to g83 of `test/spec/def-call.tsv` hold `abnf`,
`parse` with a string, and `parse` alone over such grammars, and over
two texts that compile in no engine. Both engines answer every row as
the definition does. A numeric value, such as `%x78`, is the host's to
read too. Both engines rewrite a grammar before their host compiles it,
so a numeric value that names a letter matches that one code point, as
the standard reads it, where the host library would match either case,
and a grammar whose numeric value has a digit its base lacks compiles in
neither engine.
The rows of `test/spec/abnf.tsv` hold both engines to that, and no
oracle row does.

## 33. Optional input

A path that names nothing is an error, as it should be: a typo should
be loud. `maybe(v)` is how a document reads input that may not be
there. Write `optional.aontu`:

<!-- test: file optional.aontu -->
```aontu
name: "web"
port: maybe($.config.port)
tags: ["a" maybe($.config.tag)]
```

<!-- test: run -->
```sh
$ aontu optional.aontu
{
  "name": "web",
  "tags": [
    "a"
  ]
}
```

Nothing names `config`, so `port` and the second tag are **absence**,
`Val.absent`, which the definition reads this way:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-! ## Absence

`maybe(v)` is `v` where it names something, and absence where all that
is wrong with it is that it doesn't: a reference at the top of `v`, `v`
itself, a side of a meet, an arm of a disjunction or the value under a
rider, names nothing in the document read, or an `at` that is the
argument names nothing at a step or in its data (`atMissD`). Absence admits every value,
generates nothing, and is the unit of the meet, but met with `any` it
stays absence; a map leaves it out of its output at a required key as
at an optional one, a list holds no position for it, and a call that
takes it makes it. -/
```

`maybeOf` says what's wrong with the argument by reading it twice,
with each reference at its top that names nothing read as `nil` and
then as `any`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- What `maybe` makes of its argument, read: absence where a reference
at its top names nothing and that is all that is wrong with it, so that
the argument is dead with each such reference read as `nil` and live
with each read as `any`; otherwise the argument with each such
reference read as `nil`, which drops an arm that holds one and leaves a
conflict for the document to answer. Where a path at its top is not
read yet, the call waits. -/
def maybeOf (ds : Decls) (v : Val) : Val :=
  if v.pathTop then .call .maybe [v]
  else if v.missingTop ds then
    if (normaliseD ds (fillTop ds .nil v)).dead && !(normaliseD ds (fillTop ds .any v)).dead then .absent
    else fillTop ds .nil v
  else v
```

So `maybe($.gone & 1)` is absence too, since `1` alone is live, and
`maybe($.gone | 1)` is `1`, the arm the missing path kills dropped.
`maybe(1 & 2)` is the conflict, an error, as `1 & 2` is anywhere, and a
path under a call isn't at the top, so `maybe(upper($.gone))` is an
error as `upper($.gone)` is. `vet` reads paths from the data as well,
so against `{"gone": 5}`, `b: maybe($.gone)` asks for `5` at `b`.

Absence is the unit of the meet, so `1 & maybe($.gone)` is `1`:

<!-- test: quote spec/Aontu/Meet.lean -->
```lean
/-- A meet with absence: what the other side's normal form is, but
absence where that is `any`, which absence is below, an output
annotation or more around it or not, so that `maybe(v) & gen(r)` is
absence where `v` names nothing. -/
def absentOr (v : Val) : Val := if v.isAnyNote then .absent else v
```

Absence admits every value, as `any` does, so where the two differ is
generation. An absent member of a map is optional in the visible part
of step 13, `leftOut`, so `vet` reads `port` as a key the data may
leave out and the output leaves it out. A list holds no position for
an absent element, nor for one a mark of its own leaves out, step 13's:
`resolveD` drops each as it reads the list, in normal form, so the
second tag never meets anything. A marked element is still read, and
one that's a conflict, alone or met with the list's spread, makes the
list `nil` where it stands, since both engines read the element and
meet it with the spread before they drop it:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def Decls.markClashes (ds : Decls) (s : Option Val) : Val → Bool
  | .ride _ v _ => ds.markClashes s v
  | .link v _ => ds.markClashes s v
  | v => ds.clashes (match s with | some t => .meet v t | none => v)
```

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .list items spread closed =>
    if (resolveElems ds b here 0 items).any (fun e => (normaliseD ds e).marked &&
        ds.markClashes (resolveSpread ds none (stepped here .spread) spread) e) then .nil else
    .list ((resolveElems ds b here 0 items).filter fun e =>
        !(normaliseD ds e).isAbsent && !(normaliseD ds e).marked)
      (resolveSpread ds none (stepped here .spread) spread) closed
```

So `[hide(1), 2]` admits `[2]` and refuses `[1, 2]`, and
`[hide(1 & 2), 3]` is an error. `[hide(1) | hide(2), 3]` refuses
`[3]`, since a disjunction of marked arms carries no mark and holds its
position. A call that takes
absence makes it, so `upper(maybe($.gone))` is absence too, and so do
`each`, `pack`, `match` and `filter`. Where a template reads as
absence for a member, that instance holds no position either, so
`each([1], maybe($.gone))` is `[]`, and `pack` leaves the member out of
its map.

A sum is a call too, so a sum of an absence is absent. That's how a
heading goes when the rows under it do. Write `heading.aontu`:

<!-- test: file heading.aontu -->
```aontu
name: "web"
of: ["tags:"] + maybe($.tags)
```

<!-- test: run -->
```sh
$ aontu heading.aontu
{
  "name": "web"
}
```

Nothing names `tags`, so the sum is absence and the map leaves `of`
out, the literal `"tags:"` with it. Absence on the left does the same, and so
does one beside a string or a number.

### A template and a member that isn't there

A spread's template is for a member, and absence is none. Write
`labels.aontu`:

<!-- test: file labels.aontu -->
```aontu
labels: { &: string app:"web" tier:maybe($.tier) note:"n:" + maybe($.note) }
```

<!-- test: run -->
```sh
$ aontu labels.aontu
{
  "labels": {
    "app": "web"
  }
}
```

Nothing names `tier` or `note`, so both members are absence, and the
template never reaches them. Were it to, the unit rule would leave
`string` standing at each key, a member the document can't generate.
The map's meet folds its spread into each member through `underSpread`,
which leaves an absence alone:

<!-- test: quote spec/Aontu/Meet.lean -->
```lean
/-- A declared value under the term a spread holds for its key: their
meet, but a value that is absence on its own stays absence. A template
applies to a member, and absence is none, so the map leaves the member
out as it would with no template. `any` stands where the map has no
spread. -/
def underSpread (m : Val → Val → Val) (v t : Val) : Val :=
  if !t.isAny && (m v .any).isAbsent then m v .any else m v t
```

The test is on the member's own normal form, `m v .any`, so it holds
for an absence a sum or a call computes, as `note` is here, for a meet
of two absences and for one under a mark. The key stays declared: a
sealed map beside this one still refuses it. The map also holds what
the data gives at the key to the template, as it holds every member,
so `vet` answers `invalid` against `{"labels": {"tier": 5}}`. That's
why the fold changes nothing a map admits:

<!-- test: quote spec/Aontu/Meet.lean -->
```lean
theorem admits_foldSpread {m : Val → Val → Val}
    (hm : ∀ a b j, Admits env root (m a b) j ↔ Admits env root a j ∧ Admits env root b j)
    {sp : Option Val} {fs : List (String × Bool × Val)} {c : Bool} {jfs : List (String × Data)} :
    Admits env root (.map (foldSpread m sp fs) sp c) (.map jfs) ↔
      Admits env root (.map fs sp c) (.map jfs) := by
```

A key the schema declares is another matter. `{ a:string b:string }`
met with `{ a:"p" b:maybe($.gone) }` holds `string` at `b`, by the unit
rule, and generates nothing there.

Rows from mb0 on of `test/spec/def-path.tsv` hold these readings in the
three modes of `vet`, rows la0 on a list's absent element, which holds
no position, rows su0 on a sum of an absence, rows ab0 on an absent
member under a template, and rows hl0 on
of `test/spec/def-verdict.tsv` a list's marked element. Both engines
answer every row as the definition does. Where the engines read
absence otherwise, no row holds the case, which #479 tracks: they
forgive a conflict beside a missing path.

## 34. A preference as a call

`pref(v)` is the function form of `*v`, read member by member. Write
`pref.aontu`:

<!-- test: scenario pref -->
<!-- test: file pref.aontu -->
```aontu
port: pref(8080)
limits: pref({ cpu:2 mem:512 })
mode: pref(*"fast"|"safe")
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu pref.aontu
{
  "limits": {
    "cpu": 2,
    "mem": 512
  },
  "mode": "safe",
  "port": 8080
}
```

`pref` makes each scalar literal of its argument a preference, and each
preference a rank weaker:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
/-- What `pref` makes of its argument, read before the normal form, as
both ports walk it: each scalar literal and each address a preference
of rank one, and each preference and each preferred arm of a
disjunction a rank weaker, a plain arm that is a leaf preferred, and a
leaf or a preference under a rider preferred whole, rider and all, as
both ports carry a rider on the value it rides; each member of a map
and of a list, each side of a meet and the value under any other rider
read so too, a spread left as written; a path not read yet and a call
that waits read as `pref` of themselves, which waits; and a kind, a
bound and any other constraint left as they are. -/
def Val.prefer : Val → Val
  | .lit s => .pref 1 (.lit s)
  | .addr a => .pref 1 (.addr a)
  | .pref r x => .pref (r + 1) x
  | .map fs spread closed => .map (preferFields fs) spread closed
  | .list items spread closed => .list (preferItems items) spread closed
  | .or arms => .or (preferArms arms)
  | .meet a b => .meet a.prefer b.prefer
  | .ride k v r =>
    if v.unride.prefLeaf then .pref 1 (.ride k v r)
    else match v.prefOf? with
      | some (s, x) => .pref (s + 1) (.ride k x r)
      | none => .ride k v.prefer r
  | .link v t =>
    if v.unride.prefLeaf then .pref 1 (.link v t)
    else match v.prefOf? with
      | some (s, x) => .pref (s + 1) (.link x t)
      | none => .link v.prefer t
  | .path p => .call .pref [.path p]
  | .call f args => .call .pref [.call f args]
  | v => v
```

So `limits` is `{ cpu: *2, mem: *512 }`, not `*{ cpu: 2, mem: 512 }`,
and data may override each member on its own. In `mode`, `*"fast"`
becomes `**"fast"` and `"safe"` becomes `*"safe"`, and the rank rule of
step 13 picks the lowest rank, `"safe"`. Write `pref-data.aontu`:

<!-- test: file pref-data.aontu -->
```aontu
port: 9090
limits: cpu: 4
```

and vet it:

<!-- test: run -->
```sh
$ aontu vet pref.aontu pref-data.aontu
verdict: valid
```

The data overrides `port` and `cpu`, and `mem` fills from its default.
A rider rides the value it's written on, so `pref(meta(1, r))` is
`*meta(1, r)`, the scalar preferred whole. A mark under a preference
marks no member, so `pref(hide(1))` is visible, as `*hide(1)` is, where
`pref(hide({ x:1 }))` keeps its map hidden.
A kind and a bound stay as written, so `pref(integer)` is `integer`.
A call that waits on its own hole is `pref` of itself, so
`pref([upper(_)])` is `[pref(upper(_))]`, which `[3]` passes and `3`
and `[[3]]` don't. The call's other arguments stay as written, so
`pref([upper(_, 0, 1)])` passes `["abc"]`.
`pref` reads a path first, so `pref($.a)` is the preference of what
`$.a` names, and a `pref` that waits on one stands where its argument does.
A path into its output reads the preference, so `$.b.x` beside
`b: pref({ x:1 })` is `*1`.
`pref(1 | 2)` is `*1 | *2`, two defaults of one rank that disagree, a
clash as step 14 reads it: an `error`, as `*1 | *2` written so is.

Rows from pf0 on of `test/spec/def-path.tsv` hold these readings in the
three modes of `vet`, those from pf96 on a list and a map that hold a call
waiting on its own hole, those from pf138 on such a call with other
arguments, rows from pc0 on hold paths into a call's output,
and both engines answer every one as the definition does. They answer
`pref(1 | 2)` an `error` too, as they answer `*1 | *2`.

## 35. Moving a value

`move(p)` reads the value at the path `p` as a preference where the
call stands, and hides the source, so the document generates the value
once, at its new place. Write `move.aontu`:

<!-- test: scenario move -->
<!-- test: file move.aontu -->
```aontu
draft: { title:"Notes" year:2026 }
title: move($.draft.title)
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu move.aontu
{
  "draft": {
    "year": 2026
  },
  "title": "Notes"
}
```

The call reads as `pref` does, `Val.prefer` of the value the path
reads, so `title` is `*"Notes"`, which data may override. The hiding
belongs to the document: before the definition reads it, the schema
meets an open map that holds the source's key as optional, or an open
list that holds `any` at each position before the source's index, down
to `hide(any)`, where the source names something:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def hideAt : List Seg → Val
  | [] => .ride .hide .any []
  | .key k :: p => .map [(k, true, hideAt p)] none false
  | .idx i :: p => .list (List.replicate i .any ++ [hideAt p]) none false
  | _ :: _ => .any
```

So `move($.a.0.c)` hides the member `c` of the element at index 0, as
both engines hide it. A `move` of the element itself, `move($.a.0)`,
marks it where it stands, but what a meet admits is what both its
sides admit (`admits_meet_iff`), so the list the document writes still
holds the element's position, and `vet` reads the data's list against
it as both engines do. Rows mv96 to mv113 hold a `move` of an element
and of a member inside one.

Only a `move` the reading makes hides its source, as in both engines,
so one in an arm no selection takes, or in a template no member
instantiates, hides nothing. Where the definition reads a path as a
name, a `move` keeps the name as a rider around the reference, and the
value the call makes carries it into the normal form, as it carries
any rider:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def ptaCall : Fn → List Val → List Val
  | .move, [v] =>
    match v.unride with
    | .path p => [.ride (.move (pathName p)) v.pathsToAliases []]
    | _ => [v.pathsToAliases]
  | _, [] => []
  | _, v :: vs => v.pathsToAliases :: ptaItems vs
```

The parent type of a moved preference keeps the rider too, so data
that overrides the copy keeps the move. What a call, a selection, a
`filter` or a generator makes of a moved value carries the move as well
(`Val.rideMoves`), so `b: add(move($.a), 2)` still hides `a`, as in
both engines. `Val.moves` collects the names
the normal form holds, under each member and element, through riders,
links and meets, and in every arm of a disjunction, since both engines
make a `move` in each, though not from a spread's template, which
makes a `move` only in the members it instantiates. `Decls.movesMade`
reads them in the last root, and in each body that writes a `move`,
read with the paths the roots declare, whether a reference reads the
body or not, since both engines read a body where it's declared. The
definition hides the source of each `move` the document writes whose
name is among them, and reads the steps of its path in the first of
the schema's roots that names it, each by the container it meets and
each variable bound first, as it reads the term a path names, so
`move($.q.$name)` hides the member the variable's value spells:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.withMoves (ds : Decls) (r : Decls → Val → List Val) (S : Val) : Val :=
  (((S.moved ++ ds.foldl (fun acc (d : String × Val) => acc ++ d.2.moved) []).filter fun p =>
      pathName p ∈ ds.movesMade r S).filterMap fun p =>
      (p.mapM ds.bindSeg).bind fun q => (ds.rootsS S).findSome? fun root => root.stepsW q).foldl
    (fun acc p => .meet acc (hideAt p)) S
```

A hidden member is optional in the visible part of step 13, so the
output leaves `draft.title` out and `--no-fill` doesn't ask the data
for it. The source still holds its value, and a reference clears the
mark, so `move` reads `"Notes"`. Data that refuses the source is still
refused. Write `move-data.aontu`:

<!-- test: file move-data.aontu -->
```aontu
draft: title: "Other"
```

and vet it:

<!-- test: run -->
```sh
$ aontu vet move.aontu move-data.aontu
verdict: invalid

$.draft.title: scalar_value [conflict]
  [aontu/scalar_value]: Cannot unify values at path $.draft.title
  data: move-data.aontu:1:15 ("Other")
  schema: move.aontu:1:16 ("Notes")
$ echo $?
1
```

A `move` of a value written in place, `move({ x:1 })`, hides nothing
and reads as `pref`, and a path that names nothing is an `error`, as
any path is. The definition reads a rider around the path through, so
`move(meta($.x, r))` hides `x` and reads as `*meta(1, r)`. Rows from mv0 on
of `test/spec/def-path.tsv` hold these readings in the three modes of
`vet`, those from mv51 on a `move` in the arm a selection takes and in
one it passes by, in a template with a member and with none, in an arm
the data passes by and in a body, those from mv81 on a moved value that
`add`, `sum`, `+`, a selection's scrutinee and a `filter` read, and both
engines answer every one as the definition does. Data
that sets the copy of a path under a rider splits the engines, and
no row holds it, which #486 tracks.

## 36. Checked links

`relate(t)` constrains a link: a path value that keeps its address in the
output, whose target must exist, and into whose target `t` flows. Write
`link.aontu`:

<!-- test: scenario link -->
<!-- test: file link.aontu -->
```aontu
services: auth: port: 8080
billing: dep: relate({ kind:"service" }) & path($.services.auth)
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu link.aontu
{
  "billing": {
    "dep": "$.services.auth"
  },
  "services": {
    "auth": {
      "kind": "service",
      "port": 8080
    }
  }
}
```

The call reads as the path kind, `path`, so the link's own value is the
address `path($.services.auth)` gives it. A string where an address
must be, `relate() & "$.a"`, is an `error`, as `path & "$.a"` is. The
rest belongs to the document, as a `move`'s hiding does: before the
definition reads it, the schema meets each link's template at the
link's target, from where the link stands, as a relative path climbs:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Addr.from (a : Addr) (pos : List Seg) : Option (List Seg) :=
  match a.up, a.steps with
  | n + 1, "$" :: ks => climb pos n (ks.map .key)
  | _, _ =>
    if a.up = 0 then some (a.steps.map .key)
    else if a.up ≤ pos.length then some (pos.take (pos.length - a.up) ++ a.steps.map .key)
    else none
```

So `..auth` written at `s.billing.dep` names `s.auth`, and `...a`
written at `b` climbs past the top, an `error`. A `$` address written
in a source included below the root, which reads before it lands as a
climb to the source's root (`rootAddr`), names from that root. The template meets the
target with its marks cleared, as a reference copies a value, so
`relate(type({ k:1 }))` makes the target `{ k:1 }`, not a type.

The template reads its relative paths where it lands as well, at the
target, as a spread's template reads its own at each member and a
copy's where the copy stands, by ruling 50. Placing the document stands
a link's template at its link's target, wherever the link is, through
the step `Seg.lands`, which the written document never takes, so that
each relative path in the template names the place it climbs to from
there:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def climb (pos : List Seg) (n : ℕ) (p : List Seg) : Option (List Seg) :=
  match pos with
  | .lands c :: rest =>
    if n ≤ rest.length then some (.lands c :: rest.take (rest.length - n) ++ p)
    else some (.lands (c + (n - rest.length)) :: p)
  | _ => if n ≤ pos.length then some (pos.take (pos.length - n) ++ p) else none
```

The link's flow then reads each such path from the target it reaches,
by `Val.atTarget`. So `x: {m: {k: 2}, n: relate({v: .k}) & path(.m)}`
sends `v: 2` into `x.m`, and a link the template carries reads its own
address and template where that template lands, as it does in both
engines. Rows ll0 to ll20 and lr0 to lr41 hold the definition to the
ruling, and both engines answer each as the definition does, as #661
asked: a path that stays inside the template waits where the document
writes the link, and each engine reads it at the target once the
template has landed there. A path that climbs past the template, as
`..k` does in `relate({v: ..k})`, has left what lands, so it reads
where the document writes the link. `climb` counts the steps it takes
past the template, and `Val.atTarget` takes them from the link's own
place, where a path that stays inside reads from the target:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
  | .path (.lands 0 :: p) => .path (T ++ p)
  | .path (.lands c :: p) => if c ≤ L.length then .path (L.take (L.length - c) ++ p) else .nil
```

So with `k: 7`, `x: {k: 3, n: relate({v: ..k}) & path($.out)}` and
`out: {}`, the link sends `v: 3` into `out`, as both engines read it,
where the target alone would give `v: 7`. Rows lc0 to lc50 hold the
definition to this, one step past the template and two, from deeper in
it, under a call, past the top, and in a declaration's body, and both
engines answer each as the definition does.

A link reads where it lands, not where it's written: a `type()` that
holds a link reaches each place that uses it through a path reference,
a spread's template reaches each member, and a generator's template
each member of its output. The definition gets this from the meet.
Making `relate(t)` gives the path kind carrying `t`, a value form of its
own:

<!-- test: quote spec/Aontu/Syntax.lean -->
```lean
  | link (v t : Val)                        -- `relate(t)` met with `v`: `v` carrying a link whose target meets `t`
```

The meet carries a link as it carries a rider, onto the meet of its
value, so the template is wherever the value is: in each copy, member
and instance, and in an arm exactly where the value is. The definition
reads a document's links from its normal form, under each member's key
and each element's index, through riders and meets, and within each
arm of a disjunction that the rank rule picks. The rank rule that picks
what evaluation generates picks among the arms the meet keeps: the
default where there is one, and each kept arm where there isn't. So a
link in an arm of a disjunction, or in a preference's value, sends only
where the output takes the arm:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.links (pos : List Seg) : Val → List (List Seg × Val × Val)
  | .map fs _ _ => linksFields pos fs
  | .list items _ _ => linksItems pos 0 items
  | .ride _ v _ => v.links pos
  | .link v t => (v.pickedLeaves.map fun w => (pos, t, w)) ++ v.links pos
  | .meet a b => a.links pos ++ b.links pos
  | .or arms => linksArms pos arms arms
  | _ => []
```

A default that holds a link sends its template while it stands. Write
`link-arm.aontu`:

<!-- test: file link-arm.aontu -->
```aontu
x: *{ d:relate({ z:1 }) & path($.y) }|{ e:1 }
y: z: integer
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu link-arm.aontu
{
  "x": {
    "d": "$.y"
  },
  "y": {
    "z": 1
  }
}
```

An arm the meet refuses sends nothing, as the first arm of
`({ d:relate({ z:1 }) & path($.y), k:1 } | { k:2 }) & { k:2 }` doesn't,
and neither does an arm the rule passes over, such as
`{ d:relate({ w:2 }) & path($.y) }` written beside the default in
`link-arm.aontu`.

A generator's template sends only from the instances the generator
makes, since only those stand in the normal form: `each`'s at an index
among those that aren't absence, and `pack`'s under a key. So
`each([], relate({ k:1 })) & [path($.a)]` flows nothing into `a`,
though the list the generator meets has an element.

Each link reads its relative address from its own position, so that
each place a spread or a reference puts it reads its own. Its template
is read at that position too, as both engines read a template where
its link stands. A hole in a generator's template stands for the
member, so `each($.l, relate(_) & path($.a))` flows each member of `l`
into `a`, and `key()` reads the link's own place, so
`x: r: relate({ n:key() }) & path($.a)` makes `a.n` the string `"r"`.
The template's names are expanded first, so a generator over a name
reads the name's body: with `%L = [1]`, `relate(each(%L, _)) & path($.a)`
flows `[1]` into `a`. Each link comes with each value it stands in that
the rank rule picks (`Val.pickedLeaves`), and reads its address there,
so a link in an arm reads its own arm's address:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.nfLinks (ds : Decls) (root : Val) (home : List Seg) : List (List Seg × Val × Val) :=
  (root.links []).map fun e => (e.1, resolveD ds none (some ((home ++ e.1).map .seg)) e.2.1, e.2.2)
```

The definition reads the links in a body too, from the body's own
tree, and at the body's own place, whether a reference reads the body
or not. So a
generator in a body no reference reads still flows its links'
templates. A pass reads the links and their targets in the roots `r`
reads of one tree, `L`, and meets the templates into the schema `S`:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.referPass (ds : Decls) (r : Decls → Val → List Val) (S L : Val) (miss : Val) : Val :=
  let own := r ds L
  let dp := (ds.withPathsFrom L own).1
  let R := own.getLast?.getD .any
  ds.foldl (fun acc d => (ds.nfLinks (dp.bodyRoot d) [.own d.1]).foldl
      (referStep ds own miss [.own d.1]) acc)
    ((ds.nfLinks R []).foldl (referStep ds own miss []) S)
```

A link at a body's own place can name a member of the body, as
`%T = {m: {}, n: relate({k: 1}) & path(.m)}` names `$.%T.m`. The output
holds no such place, so the template meets nothing the schema holds:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.atOwnBody (ds : Decls) (pos p : List Seg) : Bool :=
  p.head? == pos.head? && (match p with
    | .own n :: _ => (ds.pathAt (ds.ownPlace n) p).isSome
    | _ => false)
```

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def referFlow (ds : Decls) (roots : List Val) (miss : Val) (pos : List Seg) (t : Val) (acc : Val)
    (a : Addr) : Val :=
  match (a.from pos).bind fun p => roots.findSome? fun root => root.putW p (t.atTarget pos p) with
  | some u => .meet acc u
  | none => if (a.from pos).any (ds.atOwnBody pos) then acc else .meet acc miss
```

The last pass meets every template the links send to a body's place
with the body there instead, so one that conflicts with the body's
member, or two that conflict with each other, make the document an
`error`, as both engines read them:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.bodyClash (ds : Decls) (fs : List (List Seg × Val)) : Bool :=
  ds.any fun d =>
    match fs.filter (fun f => f.1.head? == some (.own d.1)) with
    | [] => false
    | gs =>
      let b := ((ds.callsMade.ownPlace d.1).at [.own d.1]).getD .any
      ((normaliseD ds.callsMade (ds.callsMade.readU
        (gs.foldl (fun acc f => ((b.putW f.1.tail f.2).map acc.meet).getD acc) b))).staged ds.callsMade).illFormed
```

A path in the body reads the template the link meets there: `z: .m.k`
reads `1`, as in both engines, since each place a round reads holds the
templates its own links meet in it:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.ownLinked (ds : Decls) (B : Val) : Val :=
  let R := normaliseD ds (ds.readU B)
  (ds.nfLinks R []).foldl (ownStep R) B
```

A target the place doesn't hold meets nothing there, since the link
passes judge it, and the place reads its links' templates in passes,
each reading the place the last one made (`Decls.ownLinkedN`). So a
second link whose target the first link's template makes,
`o: relate({k: 1}) & path(.m.q)` beside `n: relate({q: {}}) & path(.m)`,
finds its target in the second pass. The link passes ask the same
place whether a link's own body holds its target (`Decls.atOwnBody`),
so they read the document as `valid`, as both engines do, and two
templates that conflict once the chain lands make it an `error`. At a
use of the name, `a: %T`, the
use's own link sends the template into `a.m`, where `a.z` reads it, as
in the same document written in place, and as both engines read it.

One link's template can make another link's target:
`y: relate({ z:{} }) & path($.h)` makes `h.z` for
`x: relate({ p:1 }) & path($.h.z)`, whichever the document writes
first. A template can carry a link of its own, too:
`s: relate({ n:relate({ k:1 }) & path($.t2) }) & path($.t1)` sends
`{ k:1 }` into `t2` once its template lands in `t1`. So the definition
reads the links and their targets in passes, each reading the tree the
last pass made and meeting its templates into that tree, so that a
flow once found stays. A flow that conflicts with its own link,
`s: relate(1) & path($.s)`, leaves the link `nil`, with no address to
read again, and the conflict stands all the same:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.referPasses (ds : Decls) (r : Decls → Val → List Val) (S : Val) : ℕ → Val
  | 0 => S
  | n + 1 => ds.referPass r (ds.referPasses r S n) (ds.referPasses r S n) .any
```

A last pass reads each link and its target in the tree those passes
make, as many as the links make flows and as the document writes links
(`Val.linkCalls`), and a target that names nothing there is an `error`,
even where the data supplies it, as a path to nothing is, and so is a
clash at a body's own place (`Decls.bodyFlows`, `Decls.bodyClash`):

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.withRefers (ds : Decls) (r : Decls → Val → List Val) (S : Val) : Val :=
  let L := ds.referPasses r S (ds.referCount r S + S.linkCalls + ds.foldl (fun n d => n + d.2.linkCalls) 0)
  if ds.bodyClash (ds.bodyFlows r L) then .meet (ds.referPass r L L .nil) .nil else ds.referPass r L L .nil
```

The template meets the target, so the target refuses the data the
template refuses. Write `link-data.aontu`:

<!-- test: file link-data.aontu -->
```aontu
services: auth: kind: "client"
```

and vet it:

<!-- test: run -->
```sh
$ aontu vet link.aontu link-data.aontu
verdict: invalid

$.services.auth.kind: scalar_value [conflict]
  [aontu/scalar_value]: Cannot unify values at path $.services.auth.kind
  data: link-data.aontu:1:23 ("client")
  schema: link.aontu:2:29 ("service")
$ echo $?
1
```

Rows from rf0 on of `test/spec/def-path.tsv` hold these readings in the
three modes of `vet`, rows from ld0 on hold links that land through a
spread or a path reference, rows from lg0 on links in a generator's
template, rows from lt0 on templates that read the member or the place
where their link lands, and rows from rf120 on links in an arm of a
disjunction or a preference, rows from rf171 on a kept arm the rank
rule passes over and a link to nothing in an arm the output takes,
rows from rf186 on a path reference to a link's target, and rows from
rf201 on a link a template carries and a generator whose data another
link's template makes, rows from rf228 on a flow that conflicts with
its own link, rows from rf237 on a body's link to the body's own
member, and rows from rf252 on an address the data supplies and data
that picks a link's arm. Both engines answer every one as the
definition does. Each row writes the body before its use. Both engines flow
a link that a path
reference copies whole once, its template read at one copy's place,
which the order of the document picks, where the definition reads each
copy as a link of its own, which #536 tracks.

## 37. Relations

`relate(t)` declares a relation at its field: the field's value is an
address, or a list or a map of addresses nested as deep as it goes,
and `t` flows into the target of each. Write `relation.aontu`:

<!-- test: scenario relation -->
<!-- test: file relation.aontu -->
```aontu
services: { auth: {} billing: {} }

gateway: routes: relate({ kind:"service" }) & [
  path($.services.auth)
  path($.services.billing)
]
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu relation.aontu
{
  "gateway": {
    "routes": [
      "$.services.auth",
      "$.services.billing"
    ]
  },
  "services": {
    "auth": {
      "kind": "service"
    },
    "billing": {
      "kind": "service"
    }
  }
}
```

The call reads as the relation kind, which the definition declares for
every document under a name no document can write, since a name a
document writes holds no parenthesis:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def relKind : Val :=
  .or [(0, .pathKind), (0, .list [] (some (.alias relName)) false),
    (0, .map [] (some (.alias relName)) false)]
```

So a string, a number or `true` where an address must be is an
`error`, as `relate() & "x"` is, and data that writes the addresses as
strings is `invalid`, as data that writes a path value as a string
is. Each leaf of the relation's value is a link, as the one path of
step 36 is, read from the relation's own position, at the leaves of the value the link
stands in:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def linkAddrs (e : List Seg × Val × Val) : List Addr := e.2.2.addrs
```

So each leaf's target must exist, and the template meets each target,
in the passes step 36 walked through. Rows from rl0 on of
`test/spec/def-path.tsv` hold these readings in the three modes of
`vet`, and both engines answer every one as the definition does.
Against data that writes a list, the template makes no difference:
`relate()`, `relate([])`, `relate([1])` and `relate([_])` each refuse `v: [1]` and
`v: ["a"]` and pass `v: []`, in the rows from rl84 on. The
engines read a relative address at a leaf from different places: the
two disagree once one container nests in another, which #492 tracks,
and `eval` and `vet` disagree even with one, which #493 tracks, so no
row holds a relative leaf.

The links are read from the relation's value, the meet of all its
terms, so a constraint met with `relate()` meets that value as any meet
does, wherever it's written: `relate() & path & [path($.a)]` is an
`error`, as `path & [path($.a)]` is. A constraint on each address is
the value's spread, which holds every element the value comes to hold,
and each of those is a link, so `relate({ k:1 }) & [&: path]` met with
`[path($.a)]` flows `k` into `a`. Rows from rh0 on hold both, and both
engines answer every one as the definition does.

### The graph atoms

Two atoms declare what a relation's edges must keep. `acyclic()` asks
that the relation its field names holds no cycle, and `inverse(k)` that
each of its edges has its mirror under `k`. Write `graph.aontu`:

<!-- test: scenario graph-atoms -->
<!-- test: file graph.aontu -->
```aontu
a: dependsOn: relate() & inverse(usedBy) & acyclic() & [path($.b)]
b: usedBy: relate() & [path($.a)]
```

Its one edge has its mirror and makes no cycle, so it generates, and
the atoms leave no trace in the output:

<!-- test: run -->
```sh
$ aontu graph.aontu
{
  "a": {
    "dependsOn": [
      "$.b"
    ]
  },
  "b": {
    "usedBy": [
      "$.a"
    ]
  }
}
```

The definition reads each atom as a call that makes absence carrying
the atom:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .acyclic =>
    match args with
    | [] => .ride .acyclic .absent []
    | _ => restTerm ds f args
  | .inverse =>
    match args with
    | [k] => inverseOf (normaliseD ds k).operand
```

Absence is the unit of the meet, as step 33 showed, so the atom rides
whatever it meets and changes nothing in it: the relation's value
here, an integer in `acyclic() & 1`, a map a path reads through. An
atom alone is absence still, so `d: acyclic()` generates no member at
`d` and admits whatever the data gives there. An `inverse` takes a name,
read as a call reads its argument, so a default name is its value, and
anything else is `nil`, the schema's error:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def inverseOf : Val → Val
  | .lit (.str k) => if isRelName k then .ride (.inverse k) .absent [] else .nil
  | _ => .nil
```

So much for how the atoms read. Rows from ga0 on of
`test/spec/def-path.tsv` hold documents whose graphs keep what their
atoms ask, and both engines answer every one as the definition does.

### What the atoms ask

What an atom asks is of the whole document: of the edges its relations
write. No meet could hold that, since one more edge makes an acyclic
graph cyclic. So
[`spec/Aontu/Graph.lean`](../spec/Aontu/Graph.lean) judges the document
generation writes. An edge is an address a relation holds:

<!-- test: quote spec/Aontu/Graph.lean -->
```lean
structure Edge where
  src : String
  key : String
  dst : String
  deriving DecidableEq
```

It starts from the node that holds the relation's field, it's of the
relation that field's key names, and it ends at the node the address
names. A node goes by the text of its place, as an address spells it.
So `graph.aontu` writes two edges: `dependsOn` from `$.a` to `$.b`, and
`usedBy` from `$.b` to `$.a`.

An atom declares for the key it's met at. So `inverse(usedBy)` and
`acyclic()` there declare for `dependsOn`, and a declaration holds for
every edge of its key, wherever the document writes one. `Holds` says
what each asks:

<!-- test: quote spec/Aontu/Graph.lean -->
```lean
def Holds (es : List Edge) : String × Rider → Prop
  | (n, .acyclic) => ¬ Cyclic (pairsOf es n)
  | (n, .inverse k) => ∀ e, e ∈ es → e.key = n → (⟨e.dst, k, e.src⟩ : Edge) ∈ es
  | _ => True
```

A cycle is a node that reaches itself, by one edge or more:

<!-- test: quote spec/Aontu/Graph.lean -->
```lean
def Cyclic (es : List (String × String)) : Prop :=
  ∃ a, Relation.TransGen (fun a b => (a, b) ∈ es) a a
```

`cyclicB_iff` proves that the check `vet` runs finds one exactly where
one exists. Now break the graph, so that `b` depends on `a` in turn.
Write `cycle.aontu`:

<!-- test: scenario graph-judged -->
<!-- test: file cycle.aontu -->
```aontu
a: dependsOn: relate() & acyclic() & [path($.b)]
b: dependsOn: relate() & [path($.a)]
```

and `cycle-data.aontu`, which gives no edge of its own:

<!-- test: file cycle-data.aontu -->
```aontu
b: {}
```

Now vet the data against the schema:

<!-- test: run -->
```sh
$ aontu vet cycle.aontu cycle-data.aontu
verdict: invalid

$.a.dependsOn.0: relation_cycle [conflict]
  [aontu/relation_cycle]: Cannot relate value at path $.a.dependsOn.0
  schema: cycle.aontu:1:39 (path($.b))
$ echo $?
1
```

Nothing in the meet refuses this document: `vetP` answers `valid`. The
verdict with the atoms is `vetP`'s, and `invalid` where `vetP` answers
`valid`, the document generates, and its graph breaks an atom:

<!-- test: quote spec/Aontu/Graph.lean -->
```lean
def vetG (m : Mode) (ds : Decls) (S : Val) (j : Data) : Verdict :=
  if vetP m ds S j = .valid ∧ ds.graphBroken S j = true then .invalid else vetP m ds S j
```

So a document that waits has no graph to judge. Beside an unfilled
`n: integer` the same cycle is `incomplete`, and `--partial` passes
it. And `outputG` says what `cycle.aontu` generates, which is nothing:
the output `outputP` gives, where the graph keeps what its atoms ask.

The definition reads the edges and the declarations from the normal
form generation writes from, within the arms of a disjunction the rank
rule picks, as it reads a link's template. So a default's edge is an
edge. With
`*[path($.b)] | []` in place of `[path($.b)]` the document is `invalid`
still, and with the default on the other arm, `[path($.b)] | *[]`, it's
`valid`, since generation writes no edge from `a`.

Rows from gj0 on hold both engines to it, 153 rows from 51 documents,
and both answer every one as the definition does.

## 38. A spread read at each member

A spread's template holds every member of its map or list, and a path
or a `key()` in it reads the member it's tried on. Write
`spread.aontu`:

<!-- test: scenario spread -->
<!-- test: file spread.aontu -->
```aontu
hosts: { &: { name:string url:"https://" + .name } api:name:"api.example" }
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu spread.aontu
{
  "hosts": {
    "api": {
      "name": "api.example",
      "url": "https://api.example"
    }
  }
}
```

The path `.name` reads `api`'s own `name`: the template stands where
its member does, not where it's written. Both engines try a template
only on the members there are, so the definition reads one at each
member there is, wherever it lands, where it reads its member's place:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.perMember : Val → Bool
  | .path (.up _ :: _) => true
  | .path _ => false
  | s => !s.paths.isEmpty || s.holdsKey || s.holds Val.isRootAddr
```

At each position of the tree, each such spread that lands there, as
step 36 reads a link, whether written there, in a template that holds
the position, in the body of a name used there or where a path
reference copies it from, meets its template at each member the tree
holds there, placed at the member, and the spread itself admits any
member:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.spreadInst (root s : Val) (base p : List Seg) (t : Seg) : Option Val :=
  root.putW (p ++ [t]) ((s.atKey t.text).placed (base ++ p ++ [t])).neutral
```

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.membersRead (ds : Decls) (P root : Val) (base : List Seg) : Val :=
  if P.perMembers || ds.any (·.2.perMembers) then
    (root.positions.flatMap (ds.instancesAt P root base)).foldl .meet P.neutral
  else P
```

The definition reads a name's body at its own place too, `%` and its
name, at each member the normal form of the name's bodies holds there, so `%H = {k: {}, &: {url: .name}}`
reads `$.%H.k.name`, which names nothing, and the document is an error
whether or not anything uses `%H`, as both engines read it, while
`%H = {&: {url: .name}}` holds no member there and reads nothing:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.ownRead (ds : Decls) (W : Option Decls) (d : String × Val) : Val :=
  ds.membersRead (ds.armsRead W (ds.ownRoot d) [.own d.1] [] d.2) (ds.ownRoot d) [.own d.1]
```

The tree is the schema's own for the error class, and the one the data
reads in for the others, as step 9's `VetP` reads them. The definition
reads each with the document's links read first, so that it holds the
members a link's template makes, and with each template blanked, its
relative paths and `key()`s read as `any`, so that it holds what an
absolute path in a template names, the same at every member.
`Decls.preparedFrom` reads the document from there: `L` is the document
with its links read, `root` is that tree, and `W` holds the
declarations the definition reads the document's selections under,
which this step comes to below:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.preparedFrom (ds : Decls) (r : Decls → Val → List Val) (root : Val) (W : Option Decls)
    (L : Decls × Val) : Decls × Val :=
  let isBody (n : String) : Bool := ds.withRel.any (·.1 == n)
  let places := L.1.usePlaces L.2
  let nb := L.1.nodeBodies
  let read (v : Val) : Val := (v.besideMet nb).distributed
  let orNames := (L.1.filter fun d => !isBody d.1 &&
    (!((read d.2).armNodes []).isEmpty || (d.2.readsPlace && d.2.holdsBody nb))).map (·.1)
  let T := ((L.2.unfoldAt orNames.contains fun n => expandF L.1 1 (.alias n)).landChoices (·.holdsBody nb) []).besideMet nb
  let P := read (L.1.membersRead (L.1.armsRead W root [] [] T) root [])
  let ns := P.armNodes []
  let armRoot (n : List ℕ × List Seg × Val) (a : Val) : Val := L.1.treeAt r (P.chooseAt n.1 a) n.2.1
  let reached := L.1.reached T root ++ L.1.armsReached root [] T ++
    (L.1.filter (isBody ·.1)).flatMap (fun b =>
      L.1.reached b.2 (L.1.ownRoot b) ++ L.1.armsReached (L.1.ownRoot b) [] b.2) ++
    (L.1.filter (!isBody ·.1)).flatMap (fun c =>
      ((places.lookup c.1).map fun q => L.1.armsReached root q c.2).getD []) ++
    ns.flatMap fun n => n.2.2.nodeArms.flatMap fun a =>
      L.1.reached a.2 (armRoot n a.2) ++ L.1.armsReached (armRoot n a.2) [] a.2
  let ds' : Decls := L.1.map fun d =>
    (d.1, if isBody d.1 then read (L.1.ownRead W (d.1, d.2.landChoices (·.holdsBody nb) []))
      else if reached.contains d.1 then (L.1.copyArms W root places d).neutral
      else if d.2.relTable then d.2.neutral else d.2)
  let armUses := (List.range L.1.length).foldl
    (fun acc _ => acc ++ (L.1.filter fun d => acc.contains d.1).flatMap (·.2.refs))
    (ns.flatMap fun n => n.2.2.nodeArms.flatMap (·.2.refs))
  L.1.readArms W ds' r P ns armRoot isBody (armUses ++ orNames)
```

A declaration's own such templates admit any member wherever the
reading takes each where it lands: a body at its own place, and a copy
where its use stands and the reading reaches it (`Decls.reached`). A copy whose use
stands where the reading doesn't go, in a disjunction's arm, keeps its
template as written, as a template written there does. So `%H = {&: {url: .name}}` used at `hosts`, beside
`hosts: {a: {name: "x"}}`, reads `hosts.a.url` as `"x"`, as both
engines do.

A selection's result stands where the selection does, so a template in
it reads its member's place at each member the tree holds there, and
the tree, read with its selections made, holds the members of the
result the selection takes. With `kind: "web"`, `hosts:
match($.kind, "web", {&: {url: .name}}, "db", null)` reads each host's
`url` as its own `name`, as both engines do. A body at its own place
reads its selections there, and a copy reads them where the document
uses it, so `%H = match(...)` used at `hosts` reads the same.

A result the selection doesn't take makes no member and no instance, so
nothing reads a template in it. `x: match(1, 2, each([1], {v: .b}),
[{}])` is `valid` in both engines, though `x.0` holds no `b`: nothing
makes the `each`, so nothing reads its `.b`. The definition finds the
result a selection takes by reading the selection with each result
replaced by its place among the arms (`markArms`), so that the reading
that makes the selection names the result:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.taken (W : Decls) (s : Val) (arms : List (Val × Val)) (d : Option Val) : Option ℕ :=
  match (W.readU
    (Val.select s (markArms 0 arms) (d.map fun _ => .lit (.str (toString arms.length)))).named).unwrap with
  | .lit (.str m) => m.toNat?
  | _ => none
```

The selection reads under declarations that hold each path of the
document as a name, read from the document's roots with each template
blanked, as the tree is:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.takers (ds : Decls) (S : Val) (rl : Decls → Val → List Val) (L : Decls × Val) : Option Decls :=
  if ds.selects S && L.1.holdsTemplate L.2 then
    some (Decls.withPathsFrom (L.1.map fun d => (d.1, d.2.opened)) L.2.opened
      (rl (L.1.map fun d => (d.1, d.2.opened)) L.2.opened)).1.callsMade
  else none
```

So a scrutinee written as a path reads what the schema holds there, or
the data. Where that reading takes no result yet, since the scrutinee waits
on the data, the definition leaves no result unread. A document that
writes no selection, or holds no template for a result to leave unread,
needs none of this, and reads as it's linked:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.prepared (ds : Decls) (S : Val) (rl r : Decls → Val → List Val) (oj : Option Data := none) :
    Decls × Val :=
  let L := ds.linked S rl oj
  match ds.takers S rl L with
  | none => ds.preparedFrom r (ds.spreadRoot S rl r oj) none L
  | some W => ds.preparedFrom r (ds.spreadRoot S rl r oj) (some W) (L.1.readTaken L.2 W)
```

A result not taken reads with each generator's template unread
(`Val.untakenAt`): in the template of an `each` or a `pack`, a relative
path reads as `any` at any depth, since only a template keeps a
relative path as written and nothing makes an instance to read it. In
`utArgs`, `tmpl` says whether the term already stands in such a
template, and `gen` whether the call is an `each` or a `pack`, whose
second argument is its template:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def utArgs (tmpl gen : Bool) : List Val → List Val
  | [] => []
  | [d] => [d.untakenAt tmpl]
  | d :: t :: ks => d.untakenAt tmpl :: t.untakenAt (tmpl || gen) :: utItems tmpl ks
```

The definition leaves a spread whose template reads its member's place
to admit any value, in a generator's template or out of one:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def utMember (tmpl : Bool) : Option Val → Option Val
  | none => none
  | some s => some (if s.perMember then .any else s.untakenAt tmpl)
```

Every other path in the result stays as written, and still has to name
something. So `x: each([1], match(1, 2, {a: .d}, {a: 1}))` is an
`error`, as it was: the selection stands in a template, each instance
holds the result not taken to its paths, and `.d` names nothing at
`x.0`.

The reading of a selection's results at the tree's members takes the
result taken alone, and every result where the selection takes none
yet:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.arPairs (ds : Decls) (W : Option Decls) (root : Val) (base pos : List Seg) (t : Option ℕ) :
    ℕ → List (Val × Val) → List (Val × Val)
  | _, [] => []
  | i, (p, r) :: ps =>
    (p, if t.all (· == i) then
        ds.membersRead (ds.armsRead W root base pos r) ((root.at pos).getD .any) (base ++ pos)
      else r.untaken) :: ds.arPairs W root base pos t (i + 1) ps
```

So `x: match(1, 2, {&: {v: .b}}, {q: {}})` is `valid` too, where `x.q`
holds no `b`, and `x: match(1, 1, each([1], {v: .b}), 3)` is an
`error`, since the result taken makes its instance, whose `.b` names
nothing. An absolute path in a generator's template still has to name
something in a result not taken, as it does anywhere:
`x: match(1, 2, each([1], {v: $.zz}), [{}])` is an `error`. Beside
`k: integer`, `x: match($.k, 1, each([1], {v: .b}), [{}])` waits for
the data: over `k: 2` it's `valid`, and over `k: 1` the data takes the
first result, whose `.b` names nothing, so the data is `invalid`. Both
engines answer the same, and rows `us0` on and `ut0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold all three.

Ruling 125 reads a disjunction in a result as one at a member.
`Val.orNodes` lists the disjunctions in each result of a selection, and
in its default, with the member's, so an arm whose path names nothing
drops out there too:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def onResults (pos : List Seg) (addr : List ℕ) : ℕ → List (Val × Val) → List (List ℕ × List Seg × Val)
  | _, [] => []
  | j, (_, r) :: ps => r.orNodes pos (addr ++ [j]) false ++ onResults pos addr (j + 1) ps
```

Its `false` leaves out each lone preference in a result, whose path
still has to name something, as ruling 107 holds a path in a result.
Putting an arm in its disjunction's place keeps the selection
(`Val.chooseAt`), so the selection takes the result it takes, and an
arm in a result not taken reads the tree where the selection stands,
as a path there does. So `x: match(1, 2, {a: .d | "z"}, {a: 1})` is
`valid`, and so is `x: match(1, 2, {a: $.x.d | "z", d: 2}, {a: 1})`,
since `x.d` names nothing in the result taken, and
`x: match(1, 2, {a: *.d}, {a: 1})` stays an `error`. Both engines
answer the same, and rows `uz0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold all three.

A disjunction's arm holds the disjunction's place only where the data
takes it, so a path written in an arm reads in the document with that
arm in the disjunction's place. Over `hosts: {a: {name: "x", url:
"y"}}`, `hosts: {a: {name: "x", url: .name}} | {a: {url: string}}`
reads the first arm's `url` as `"x"`, which refuses the data, and the
second arm takes it, so the document is `valid`. The definition reads
each name the arm uses as its bodies first, so a path in a name's body
reads the same, and reads the arm's paths as names of the arm's own,
declared from that document's roots. An arm whose path names nothing
there is `nil`, as both engines drop it, and so is one whose path names
a dead term, since the data kills the arm there: over `name: "y"`, the
first arm's `name` is dead, and an arm `{a: {name: string, url:
string}}` beside it takes the data:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.armChosen (L1 : Decls) (W : Option Decls) (r : Decls → Val → List Val) (doc : Val → Decls × Val)
    (pre : String) (pos : List Seg) (root a : Val) (alone : Option (Val → Decls × Val)) : Val × Decls :=
  let a' := L1.membersRead (L1.armsRead W root pos [] (expandF L1 (a.size + L1.bodiesSize + 1) a)) root pos
  let roots := r (doc a').1 (doc a').2
  let ps := (List.range ((doc a').1.docPaths (doc a').2).length).foldl
    (fun acc _ => (acc ++ acc.flatMap fun p =>
      ((doc a').1.pathIn roots p).toList.flatMap fun w => w.paths.filter placePath).eraseDups)
    (a'.paths.filter placePath).eraseDups
  if ((a'.forgive.paths.filter placePath).all fun p => ((doc a').1.pathIn roots p).isSome) &&
      !(((doc a').1.ofPaths roots ps [] [a']).any fun d => d.2.dead) then
    match alone with
    | some own =>
      let held := (doc a').1.ofPathsHeld (r (own a').1 (own a').2) pos roots ps [a']
      let w := Decls.awaiting (held, a'.named)
      ((expand w.1 w.2).super.armed pre,
        w.1.map fun d => ("$" ++ pre ++ d.1, d.2.super.armed pre))
    | none =>
      let w := Decls.awaiting ((doc a').1.ofPaths roots ps [] [a'], a'.named)
      (w.2.armed pre, w.1.map fun d => ("$" ++ pre ++ d.1, d.2.armed pre))
  else (.nil, [])
```

Both engines read each arm so too, and answer `valid` over that data.
A check in an arm over a field with no value yet waits there, as one
elsewhere in the document does (`Decls.awaiting`), and so does a check
in the body of a name the arm's paths take. So over
`{b: integer & min(.a), a: integer, e: 8 | neq(.b)}`, `neq(.b)` reads
the `b` the data give. Rows from `wb0` on of
[`test/spec/def-path.tsv`](../test/spec/def-path.tsv) hold all three to
it.

A lone preference `*x` reads as `x | super(x)`, and its parent arm
takes what overrides the default. Its value `x` reads its paths where
it stands, as an arm does. The parent arm is the parent type of what
`x` reads as on its own: the definition reads the paths of `x` in the
schema's own tree, before any data, puts the term each path names in the
path's place, and lifts the arm. So a path met with a bound lifts as the
term it names does: in `*{a: integer, b: .a & min(3)}` the parent of `b`
is `integer`, since `integer & min(3)` constrains integers. In `x: *{a: 1, b: .a}` the parent arm is `{a: integer,
b: integer}`, so over `x: {a: 2, b: 3}` the document is `valid`, and
over `x: {a: 2, b: "s"}` it's `invalid`. A term beside the preference
narrows what `x` reads, and not what may replace it: in
`x: *{a: number, b: .a} & {a: 5}` the default's `b` is `5`, but `.a` is
`number` in the preference alone, so the parent arm takes any `b`
(ruling 167). The definition reads a path into the preference's own
place in the document less the terms beside it (`Val.aloneAt`), and in
the whole document where that names nothing, since a member the value
lacks is one the other terms supply:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.nodeChosen (L1 : Decls) (W : Option Decls) (r : Decls → Val → List Val)
    (doc alone : List ℕ → Val → Decls × Val)
    (tag : String) (n : List ℕ × List Seg × Val) (root : List ℕ × List Seg × Val → Val → Val) (xS : Val) :
    Val × Decls :=
  match n.2.2 with
  | .pref rk x =>
    (.or [(rk, (L1.armChosen W r (doc n.1) (armPre tag 0) n.2.1 (root n x) x none).1),
        (0, (L1.armChosen W Decls.rootsS (doc n.1) (armPre tag 1) n.2.1 (root n xS) xS (some (alone n.1))).1)],
      (L1.armChosen W r (doc n.1) (armPre tag 0) n.2.1 (root n x) x none).2 ++
        (L1.armChosen W Decls.rootsS (doc n.1) (armPre tag 1) n.2.1 (root n xS) xS (some (alone n.1))).2)
  | v => ((.or (L1.armsAt W r doc tag n root 0 v.nodeArms).1), (L1.armsAt W r doc tag n root 0 v.nodeArms).2)
```

Both engines read a lone preference so. A template inside the value
lifts the same way: each engine reads it at a member first, so in
`x: *{&: {name: "a", url: .name}}` the parent arm holds every member's
`url` to `string`.

A disjunction or a lone preference can stand inside an arm, as in
`x: {a: 1, b: {c: 1, d: .c} | null} | null`. The definition reads the
inner one first. `Val.orNodes` lists each node an arm holds before the
node that holds it, and `Decls.armsChosen` reads the nodes in that
order, each as the term holds it when its turn comes (`nodeIn`), so the
outer arm holds what the inner disjunction reads as. That reading goes
into the term with each name it declares read as its term (`expand`),
so the document the definition reads an outer arm in holds no name it
doesn't declare. Over `x: {a: 1, b: null}` the outer arm takes the
data, since its `b` is the inner disjunction, whose `null` arm takes
`null`. Both engines agree.

A lone preference's parent arm lifts what its value reads as before any
data, so the definition reads a disjunction inside the value before
any data too. `Decls.armsChosen` carries a second term, `QS`, with each node
inside a lone preference read so (`underPref`), and the preference's
parent arm lifts its value as `QS` holds it (`prefValue`):

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.armsChosen (L1 : Decls) (W : Option Decls) (r : Decls → Val → List Val)
    (doc alone : List ℕ → Val → Decls × Val)
    (tag : ℕ → String) (root : List ℕ × List Seg × Val → Val → Val) :
    ℕ → List (List ℕ × List Seg × Val) → Val → Val → Val × Decls
  | _, [], Q, _ => (Q, [])
  | k, n :: ns, Q, QS =>
    let c := L1.nodeChosen W r doc alone (tag k) (nodeIn Q n) root (prefValue QS n)
    let s := if underPref ns n then L1.nodeChosen W Decls.rootsS doc alone (tag k) (nodeIn QS n) root (prefValue QS n)
      else c
    ((L1.armsChosen W r doc alone tag root (k + 1) ns (Q.replaceAt n.1 (expand c.2 c.1))
        (QS.replaceAt n.1 (expand s.2 s.1))).1,
      c.2 ++ (L1.armsChosen W r doc alone tag root (k + 1) ns (Q.replaceAt n.1 (expand c.2 c.1))
        (QS.replaceAt n.1 (expand s.2 s.1))).2)
```

In `x: *({a: 1, b: .a} | null)` the parent arm is `{a: integer, b:
integer} | null`: the inner arm reads as `{a: 1, b: 1}`, which lifts.
Where the data narrows a kind a path names, the two readings differ. In
`x: *({a: number, b: .a} | null)` over `x: {a: 5, b: 2.5}`, the
default's `b` reads the data's `5` and refuses `2.5`, while the parent
arm reads `b` as `number` and lifts it to `any`, so the document is
`valid`, as `x: *{a: number, b: .a}` is. Both engines answer the same.

Two disjunctions can meet at one place, as in `x: ({b: .a} | null) &
({a: 1} | {a: 2})`. Read one arm at a time, the path `.a` in `{b: .a}`
would name a place where the other disjunction still holds two arms, a
place inside a disjunction, which names nothing. The meet itself takes
the two apart: it meets a term with a disjunction arm by arm
(`meetStep`). So before it reads any arm, the definition reads such a
meet as the disjunction the meet makes, each arm of the one met with
each arm of the other, ranked as the meet ranks them (`orMeet`), and
each met with the meet's other conjuncts. A lone preference takes part
as a node too, beside a disjunction or beside another lone preference.
Its value stands at its rank. Its parent arm stays the preference, one
rank weaker, so that the reading still lifts what the value reads as
(`Val.prefArms`):

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.meetOrs (v : Val) : Val :=
  if v.conjunctAny Val.isNodeB then
    let prefs := v.splitOrs.2.filter Val.isPrefB
    let others := v.splitOrs.2.filter fun c => !c.isPrefB
    let reads := others.any Val.readsPlace
    match v.splitOrs.1 ++ prefs.map (if reads then Val.prefAlone else Val.prefArms) with
    | as :: more =>
      if reads || (!more.isEmpty && (v.splitOrs.1.any (·.any (·.2.armReads)) ||
          prefs.any (·.nodeArms.any (·.2.armReads)))) then
        .or ((more.foldl orMeet as).map fun p => (p.1, others.foldl .meet p.2))
      else v
    | [] => v
  else v
```

A conjunct that is no arm is a disjunction of one, so a member that
reads its place beside one disjunction is met with each of its arms too:
in `x: ({k: 1} | {k: 2}) & {a: .k}`, `a` reads `1` in one arm and `2` in
the other, as `{a: .k} | string` would (ruling 166). Where the two are
written apart, as a template and the member it lands on, two statements,
or a name for the disjunction and the member beside it, the definition
brings them together first (`Val.besideMet`).

`orMeet` ranks the arms it makes as the meet ranks them, the stronger
side outermost and two sides of one rank as `nodeTie` meets them, so a
path in an arm doesn't change the default: `(**{a: 1, c: .a} | {}) &
(*{b: 2} | {})` defaults to `{"a": 1, "b": 2, "c": 1}`, as it does with
`c: 1` written in place of the path.

Each arm then reads its paths within itself: `{b: .a} & {a: 1}` reads
`b` as `1`, and `{b: .a} & {a: 2}` as `2`. Over `x: {a: 2, b: 2}` the
document is `valid`, and over `x: {a: 2, b: 1}` it's `invalid`, as in
both engines. `Val.distributed` reads every such meet in the schema,
the inner ones first, and only then does the definition read the arms.

Two lone preferences with no disjunction beside them read the same way,
as ruling 53 settled. In `x: *{a: 1, b: .c} & *{c: 2}` the path `.c`
names a member only the second preference supplies. Read alone, the
path would name a place inside a preference, which names nothing. Read
as one disjunction, the meet has four arms. In the default both values
hold, and `b` reads `2`. In two more, each value meets the other's
parent arm, and in the fourth both parent arms meet. There the first
preference's parent arm reads its paths in the document an arm reads
in, where a lone preference met beside it at its own place stands as
its value (`Val.chooseAt`):

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.prefsOpened : Val → Val
  | .pref _ v => v
  | .meet a b => .meet a.prefsOpened b.prefsOpened
  | v => v
```

So `b` reads `2` there and lifts to `integer`. Over `x: {a: 5, b: 7,
c: 7}` the document is `valid`, and over `x: {a: 5, b: "s", c: 7}` it's
`invalid`. Both engines read the meet so. Rows from lq0 on hold these
cases.

A path that names nothing in any of the values is another matter. In
`x: *{a: 1, b: .d} & *{c: 2}` no value at `x` holds a `d`, and in
`x: *{a: 1, b: .d}` alone the preference's own value doesn't. A lone
preference has two arms, its value and the parent arm lifted from it,
and the path stands in both. Neither arm reads it, so none holds and
the document is an `error` whatever the data, as `x: {a: 1, b: .d}` is
with no preference at all. A step into a nested preference names
nothing either, `x: *{a: *{c: 1}, b: .a.c}`, since no path reads a
member of a lone preference. A term met beside the preference can still
supply the member: `x: *{a: 1, b: .d} & {d: 5}` reads `b` as `5`. As an
arm of a written disjunction the preference fails alone, so
`x: *{a: 1, b: .d} | "z"` is `"z"`. A plain arm does the same:
`x: {a: 1, b: .d} | "z"` is `"z"`, and two arms that each hold such a
path leave the schema none, an `error`. Both engines answer each of
these as the definition does, once the schema has settled and nothing
more can supply the member. Rows from sy0 on hold the preferences, and
rows from sa0 on the arms.

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.preparedD (ds : Decls) (S : Val) (j : Data) : Decls × Val :=
  ds.labelled S (ds.prepared S (ds.linkReader S j) (fun d T => d.rootsD T j) (some j))
```

Beside data, the definition reads the links in the tree the data reads
in as well, so an address the data supplies counts, as in both
engines, and it labels each selection last, by the choice it makes. With `b: relate({r: 3})` and `a: {}`, the data `b: path($.a)`
sends `{r: 3}` into `a`, and data `a: {p: 1, r: 4}` is `invalid`. Data that
picks an arm without a link drops that arm's link: with
`b: (relate({r: 3}) & path($.a)) | 2`, the data `b: 2` sends nothing. A
document whose name refers to itself with nothing between is an
`error` before any data, and the definition reads its links in the
schema's own tree:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.linkReader (ds : Decls) (S : Val) (j : Data) : Decls → Val → List Val :=
  if ((ds.preparedS S).1.withPathsS (ds.preparedS S).2).1.guardedB then fun d T => d.rootsD T j
  else Decls.rootsS
```

So a template whose path names nothing is no error until a member reads
it: an `error` where the schema writes the member, even where the data
supplies what the path names, and `invalid` where the data alone
supplies the member. A spread that's itself a relative path, `&: ..x`,
reads at each member too, so a path reference's copy reads it from
where the copy stands. Both engines read it where it's written as well,
so one that names nothing there is an `error` with no member at all:
step 9's `Decls.placed` declares each such place under a name no term
refers to, so that the path must name something. A member the data
supplies reads the template too.
Write `spread-data.aontu`:

<!-- test: file spread-data.aontu -->
```aontu
hosts: web: { name:"web.example" url:"http://web.example" }
```

and vet it:

<!-- test: run -->
```sh
$ aontu vet spread.aontu spread-data.aontu
verdict: invalid

$.hosts.web.url: scalar_value [conflict]
  [aontu/scalar_value]: Cannot unify values at path $.hosts.web.url
  data: spread-data.aontu:1:38 ("http://web.example")
  schema: spread.aontu:1:31 ("https://web.example")
$ echo $?
1
```

A generator's template reads its relative paths at each member of its
output the same way. Write `each.aontu`:

<!-- test: file each.aontu -->
```aontu
names: ["api.example" "web.example"]
hosts: each($.names, { name:_ url:"https://" + .name })
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu each.aontu
{
  "hosts": [
    {
      "name": "api.example",
      "url": "https://api.example"
    },
    {
      "name": "web.example",
      "url": "https://web.example"
    }
  ],
  "names": [
    "api.example",
    "web.example"
  ]
}
```

The generator's own instance reads each term of its template that holds
a relative path as `any` (`Val.relBlank`). The part of the template
that holds one (`Val.relPart`) meets each member of the output, placed
at the member, as a spread's template does:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.genInst (root u : Val) (base p : List Seg) (t : Seg) : Option Val :=
  root.putW (p ++ [t]) (u.placed (base ++ p ++ [t])).neutral
```

So `.name` reads each instance's own `name`, a path that climbs out of
the instance reads from where the instance stands, and a spread or a
generator inside the template reads at its own members in turn, a member
the data adds among them.

A generator in an `emit`'s body is different: its instances land where
the body's pieces do, after the lists of the body splice, which nothing
in the template says. So the definition reads the tree the document
makes, and at each position of the `emit`'s output whose term still
holds a relative path, it places that term where it landed and meets it
there:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Val.landedRels (root : Val) (wide : Bool) (base p : List Seg) : List Val :=
  ((root.at p).getD .any).positions.filterMap fun q =>
    match root.at (p ++ q) with
    | some u =>
      if u.relLeaf && (wide || ((u.placed (base ++ p ++ q)).neutral).checkableAB) then
        root.putW (p ++ q) (u.placed (base ++ p ++ q)).neutral
      else none
    | none => none
```

The tree keeps such a path as written until then, since reading paths
as names leaves a relative one alone (`Val.pathsToAliases`). A `filter`
in a member of the body, `{lim: 2, f: filter($.l, ..lim)}`, lands the
same way: the table that holds one stays as written, the reading keeps
the filter whose condition holds a relative path, and `wide` places it
though the checker can't read it, since the `emit` holds it already.

A named table, `%T = emit(_, t)`, keeps its generators in the body its
name declares, so the definition reads that body through the name
before it looks for such a path:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.emitsRel (ds : Decls) : Val → Bool
  | .call .emit [_, .alias n] => (ds.bodies n).any Val.holdsRel
  | .call .emit [_, t] => t.holdsRel
  | _ => false
```

The declaration itself reads each such path as `any` (`Val.relTable`),
since only an `emit` takes the table, and the path reads where each
instance lands.

Rows from sp0 on, from gt0 on, from sg0 on, from eg0 on, from eh0 on,
from ng0 on and from kr0 on of `test/spec/def-path.tsv` hold these
readings in the three modes of `vet`, and both engines answer every one
as the definition does.

## 39. Loading a source

`@"p"` loads another source and reads it in place: an aontu source's
value, a data file's, or a text file's text, at the place the document
writes the load. Write `parts.aontu`:

<!-- test: scenario load -->
<!-- test: file parts.aontu -->
```aontu
port: integer & 8080
```

and `main.aontu`, which loads it:

<!-- test: file main.aontu -->
```aontu
server: @"./parts.aontu"
server: host: "example.com"
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu main.aontu
{
  "server": {
    "host": "example.com",
    "port": 8080
  }
}
```

The definition reads no file. A document declares each source it can
load as a term, under `@` and the source's name, which no document can
write, since a name a document writes begins with a letter. A load
names its source from the source it's written in: read from that
source's directory, each `.` dropped and each `..` taking back a step,
and `.aontu` supplied where the name has no extension. A module names
the source the calling program supplies for it, as
[Modules](#modules) reads it:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def loadPath (src p : String) : Option String :=
  if moduleRef p then some (p ++ "/") else
  let q := "/".intercalate
    (normSteps [] ((if p.startsWith "/" then [] else (src.splitOn "/").dropLast) ++ p.splitOn "/"))
  match ((q.splitOn "/").getLast?.getD "").splitOn "." with
  | [_] => some (q ++ ".aontu")
  | parts => if parts.getLast?.getD "" ∈ loadExts then some q else none
```

Before anything else reads the document, each load reads in its
source's term, whose own loads read in from there, `seen` holding the
chain of sources the load stands in, and `glob` whether the term's root
is the entry document's, where `$` and `$$` are one:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.loadIn (ds : Decls) : ℕ → List String → String → Bool → Val → Val
  | 0, _, _, _, v => v
  | n + 1, seen, src, glob, v =>
    v.mapLoadsTop (fun p _ => ds.readLoad (fun q => ds.loadIn n (q :: seen) q glob) glob seen src p)
      (fun p _ => ds.readLoad (fun q => ds.loadIn n (q :: seen) q false) false seen src p)
```

`Decls.readLoad` reads one load, the source's term read whole from its
own root where it lands (`Decls.landedAt`):

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.readLoad (ds : Decls) (rd : String → Val → Val) (glob : Bool) (seen : List String)
    (src : String) (p : String) : Option Val :=
  (loadPath src p).bind fun q =>
    if q ∈ seen then none else (ds.source? q).map fun t => rd q (ds.landedAt glob t)
```

A source the document declares no term for, one whose extension no
source may have, and one the chain already holds, a cycle, each leave
the load as written, a load the reading can't make. The verdict reads
the document with its sources read in, and is an `error` wherever a
load remains, even in an arm a selection leaves out, since both engines
read every load before anything else. `Decls.unread` holds that test,
beside the cycle that step 9 covers and the template clash of step 14:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def VetP (m : Mode) (ds : Decls) (S : Val) (j : Data) (v : Verdict) : Prop :=
  if ds.unread S then v = .error
  else ∃ w, VetL m (ds.loaded S).1 (ds.loaded S).2 j w ∧
    v = w.closing ((ds.loaded S).1.cyclicD (ds.loaded S).2 j)
```

`Verdict.closing` makes the verdict `invalid` where the data closes a
cycle, as step 9 has it.

A source refuses data as anything the document writes does. Write
`main-data.aontu`:

<!-- test: file main-data.aontu -->
```aontu
server: port: 80
```

and vet it:

<!-- test: run -->
```sh
$ aontu vet main.aontu main-data.aontu
verdict: invalid

$.server.port: scalar_value [conflict]
  [aontu/scalar_value]: Cannot unify values at path $.server.port
  data: main-data.aontu:1:15 (80)
  schema: parts.aontu:1:17 (8080)
$ echo $?
1
```

Rows from lf0 on of `test/spec/def-path.tsv` load the files of
`test/spec/files`, which each case declares as the term the file holds,
in the three modes of `vet`, and both engines answer every one as the
definition does.

### A source's own names

A source may declare names of its own, and a name belongs to the
source that declares it: the source reads its own declarations and
none of the document's, the document reads none of the source's, and
two sources that declare one name hold two names. The definition reads
each name a source declares, and each name the source uses, under a
name of the source's own, `%`, the source's name, `%` and the name,
which no document can write and no other source shares:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.ofSource (q : String) (own : Decls) (t : Val) (exports : List String := []) : Decls :=
  ("@" ++ q, t.scoped q) :: own.map (fun d => (scopedName q d.1, d.2.scoped q)) ++
    exports.map fun n => (exportName q n, if own.any (·.1 == n) then .alias (scopedName q n) else .nil)
```

So a source that declares `%u` and writes `y: 1` gives `{"y": 1}`
wherever it's loaded, and a document that loads it and writes `z: %u`
names a `%u` it never declared, an error. A variable belongs to the
calling program and reads the same in every source.

A name a source declares reads its loads from the source's own
directory, as the source's term does, and a load of the source itself
is a cycle. A source the document never loads, not even through
another source, adds none of its names, so a name it declares over
nothing makes an error only of a document that loads it. A document
that loads a source at the root and declares a name the source declares
too holds two names, as two sources do: its own stays its own and never
meets the source's. Rows from ls0 on hold these readings, and both
engines answer every one as the definition does.

A load reads its source in place, and the definition reads a source
that declares a name whole wherever it lands: its declarations and
destructure heads are read in its own scope under a key, in a list or
in an arm, as at the root. A name whose body reads `$` reads the root of the
landing its use stands in, so each use reads the body there
(`Decls.landedAt`, `Decls.rootNamesIn`), and one source at two keys
holds two readings. Such a body is also read once where its source
lands, as the entry document's bodies are read at its root, so a path
in it that names nothing there is an error even when nothing uses the
name (`Decls.landingChecks`). A destructure takes the names where it stands, so
it loads anywhere, as the next passage shows, and so does a source that
declares nothing. Write a source that declares a name, `unit.aontu`:

<!-- test: scenario load-below-root -->
<!-- test: file unit.aontu -->
```aontu
%port = 8080

listen: %port
```

and `nested.aontu`, which loads it under a key:

<!-- test: file nested.aontu -->
```aontu
server: @"./unit.aontu"
```

<!-- test: run -->
```sh
$ aontu nested.aontu
{
  "server": {
    "listen": 8080
  }
}
```

The definition reads the same document so. Rows from lu0 and wf0 on
hold this reading, and both engines answer every one as the definition
does.

The last argument of `Decls.ofSource` holds the names a source
publishes, `export({ %a })`. The definition declares each under a third
name of the source's own, `!`, the source's name, `%` and the name,
naming the source's declaration. A name the source exports and doesn't
declare, such as one that arrived through a load, it publishes as
`nil`, which no destructure can take. A
document takes a published name with a destructure,
`{ %a } = @"./f.aontu"`, which loads the source as `@"./f.aontu"` does
and binds each name it takes in the scope of the source that writes it,
the document's own where the document writes it:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def Decls.takeBindsIn (ds : Decls) (src : String) (v : Val) : Decls :=
  v.takes.flatMap fun t => match loadPath src t.1 with
    | none => []
    | some q => ((ds.takeNames q t.2).getD []).map fun n =>
        (if src.isEmpty then n.1 else scopedName src n.1, .alias (exportName q n.2))
```

The definition reads a destructure wherever it's written
(`Decls.takeSites`): in the schema, in each body, and in the term of
each source the document reads, so that a destructure in a body binds
its names whether or not anything uses the body, as both engines bind
them.

`{ %b: %a }` takes `a` as `b`, and `{ % }` takes every name the source
publishes. A name taken this way meets a declaration the document makes
of the same name, and a destructure under a key, a rider or a
preference, or in a spread, lands the source's values there while the
names stay the document's. A destructure that asks for a name its
source doesn't publish, or publishes as `nil`, makes the document an
error, whether or not anything reads the name (`Decls.takesLeft`), one
in a body whether or not anything uses the body, as the definition reads
every declaration, and `{ % }` asks for every name the source publishes. Rows from
lx0 on hold these readings, rows from lb0 on the ones a body or a
source writes, and both engines' `vet` answers every one as the
definition does. A destructure in a list's element binds no name in the
definition, since the engines read it differently, which #518 tracks.
Under a key, both engines class a take of a name the source doesn't
publish as an `error`, as they class a call the schema can't build,
and the rows take such a name only at the top.

The definition doesn't yet read an extension the calling program adds
to those read as text, as `--text-ext` does, or one it names to be read
as bytes, as `--bytes-ext` does, nor the extensions a package's
`pkg.aontu` names for its own loads, and no term of the definition
spells a destructure over a term that isn't a load, which both engines
refuse.

### Modules

A load whose name is bare, with no `./`, `../` or `/` before it, and
whose first step holds a dot, a domain, imports a module, and so does
`alias:` and a name, an alias the project declares:

<!-- test: quote spec/Aontu/Paths.lean -->
```lean
def moduleRef (p : String) : Bool :=
  p.startsWith "alias:" ||
    (!(p.startsWith "./" || p.startsWith "../" || p.startsWith "/") && ((p.splitOn "/").headD "").contains '.')
```

Which source a module is, whether a pin written after `#` or the
project's lock agrees with what that source means, and what an alias
stands for, the tools decide: the definition reads an import as the
source the calling program supplies for the import as written, as the
program supplies a variable's value, which ruling 47 settled.
`loadPath` names that source by the import, a pin with it, and a `/`,
the directory the module stands for, so that the module's own loads
read from there, as a file's read from the file's directory.

A project vendors its modules beside its own package file. Write one,
`pkg.aontu`, that depends on a module:

<!-- test: scenario module -->
<!-- test: file pkg.aontu -->
```aontu
pkg: { path:"corp.example/app" main:"main.aontu" }
dep: "corp.example/rates": v: "1.0.0"
```

the module's own package file,
`aontu_meta/vendor/corp.example/rates/pkg.aontu`:

<!-- test: file aontu_meta/vendor/corp.example/rates/pkg.aontu -->
```aontu
pkg: path: "corp.example/rates"
```

its entry, `aontu_meta/vendor/corp.example/rates/main.aontu`:

<!-- test: file aontu_meta/vendor/corp.example/rates/main.aontu -->
```aontu
currency: string & re("^[A-Z]{3}$")
```

and `main.aontu`, which imports it. Pin the module before the import
reads it, as a project's lockfile does:

<!-- test: file main.aontu -->
```aontu
price: @"corp.example/rates"
price: currency: "EUR"
```

<!-- test: run -->
```sh
$ aontu sync
verdict: ok
corp.example/rates 1.0.0 aon1-ybVHuJEH7XaZ1lAY7hV8wHmQUq9PGb_PuSy0Z8VF2AA
```

<!-- test: run -->
```sh
$ aontu main.aontu
{
  "price": {
    "currency": "EUR"
  }
}
```

The tools found the module in the vendored copy and checked it against
the pin `sync` wrote, and the rest is a load. A module the tools can't
resolve is one the program supplies no source for: one never fetched,
one no lock or `#` pin names, one whose package moved, and one whose
pin disagrees with what its source means, as a lock can. Each leaves
the load unmade, so the document is an `error`, and so is one whose
module imports itself. Rows from lm0 on of `test/spec/def-path.tsv` load the
projects of `test/spec/files` whose `main.aontu` imports a module, each
case supplying the source the tools resolve for it. A module's own
names are its own, as any source's are, so a project that imports one
reads none of them. Both engines refuse a module that declares names
when a project loads it under a key, as they refuse such a source, and
the rows load one only at the root.

## 40. Rules over nodes

`emit(s, t)` applies a table of rules to the nodes of a selection. For
each node, in order, it takes the first template whose `match` takes
the node and reads that template's `body` for the node, and the answer
is one flat list. Write `emit.aontu`:

<!-- test: scenario emit -->
<!-- test: file emit.aontu -->
```aontu
lines: emit([{ kind:"sqs" pin:"srv:a" } { kind:"http" path:"/a" }], [
  { match:kind:"sqs" body: ["listen(" + .pin + ")"] }
  { match:kind:"http" body: ["serve(" + .path + ")"] }
])

start: emit([{ name:"web" logs: [level:"debug"] }], {
  match: name: string
  body: ["start " + .name emit(.logs, { match:level:string body: [.level] })]
})
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu emit.aontu
{
  "lines": [
    "listen(srv:a)",
    "serve(/a)"
  ],
  "start": [
    "start web",
    "debug"
  ]
}
```

`resolveCall` checks the table first, each template a map with its `match`
and a list for its `body` (`emitRuleOk`), the body written as a list
rather than a path or a call that makes one (`emitRawOk`), so that a bad
table is an error even over an empty selection. It then reads the table once for
each node of the selection, in order, as it reads an `each`'s template
once for each member: its `match`es for no node, and its bodies for the
node, each node's pieces after the pieces of the nodes before it:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
  | .emit =>
    match args with
    | [s, t] =>
      if here.isNone && (resolveD ds b here s).holdsKey then .call .emit [resolveD ds b here s, t] else
      if (emitTable t).any (fun r => !emitRawOk r) ||
        (emitTable (resolveD ds none none t)).any (fun r => !emitRuleOk r) then
        .call .emit [resolveD ds b here s, t] else
      match (normaliseD ds (resolveD ds b here s)).members ds with
      | some ms =>
        match ms.foldl (fun (acc : Option (List Val)) m => acc.bind fun ps =>
            match emitPlan ds m t (resolveD ds none none t) (resolveD ds (some (Val.bindIn b m)) none t) with
            | some (.inl k) => (emitTableD ds (Val.bindIn b m) here ps.length k t).map (ps ++ ·)
            | some (.inr qs) => some (ps ++ qs)
            | none => none) (some []) with
        | some ps => (Val.list ps none false).rideMoves (resolveD ds b here s).moves
        | none => .call .emit [resolveD ds b here s, t]
      | none =>
        if (normaliseD ds (resolveD ds b here s)).isAbsent then .absent
        else .call .emit [resolveD ds b here s, t]
```

Where no place is yet, as in the roots the paths read (`Decls.readU`),
the call stays as written only while its selection holds a `key(n)`,
since its nodes wait on the place. A `key(n)` in the table stays as
written in each piece, and reads where the piece lands, or where a path
to it lands. So a path into the output names what the call makes, and a
relative path beside such a key reads where each instance lands.

`emitPlan` takes the first template whose `match` takes the node, and
a `match` takes a node the way both engines dispatch. The node, met with
the `match`, must not die, and must be alike the node: the meet narrows
nothing. So `{k: 1}` takes the node `{"k": 1}`, and so do `{}`, `map`
and `close({k: 1})`. `{k: 1, j: 2}` doesn't take it, and neither does
`{k: 1, j?: 2}`, whose meet holds a key the node lacks. But
`{k: 1, j?: integer}` takes it: an optional key whose value generates
nothing, or an empty map or list, is no member, as `Val.members` reads
it (`memberField`). Where the node is a kind, `integer`, the `match`
`integer` takes it and `1` refuses it. Each side is read through its
riders, a member's too, so `meta(integer, {})` and `type(integer)` take
the node `1`. A meet narrows nothing where it meets the same conjuncts,
or where the node is below it in the order (`meetAlike`), so `min(1)`
takes the node `min(1)` and the node `min(3)`, and `integer` takes
`integer & min(1)`, while `min(2)` refuses `min(1)`. A disjunction with no preference
among its arms takes the node where any arm meets it, under a rider
too, as in `meta(1 | 2, {})`:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def emitTakes (ds : Decls) (pat m : Val) : Bool :=
  let met := normaliseD ds (meetD ds pat.matchRead m)
  !met.dead && ((normaliseD ds m).freeChoice ||
    (normaliseD ds m).unride.kindless.alike ds met.unride.one.kindless)
```

No node binds a hole in a `match`, so `Val.matchRead` reads one as
both engines do. A hole that stands at a position, the whole `match`,
a member, an element or a spread, waits for a value that never comes and
matches nothing, so `{&: _}` refuses the node `{"k": 1}` and takes `{}`,
which gives the spread no member to try. One in a meet or a
disjunction's arm is the value it meets, so `_ & integer` takes `1`
where `_` alone doesn't. A template that writes
`match` twice meets the two, and one that writes `body` twice makes no
list.

The answer splices in each list in the body, at any depth, so a
nested `emit` adds its pieces where it stands. Each piece is read in
normal form first, a rider around it read through, so `["a"] & ["a"]`
and `meta(["a"], {})` splice as `["a"]` does. A table of one template
may be the template itself. In a body, `_` is the node, and a relative
reference such as `.pin` names a field of the node rather than a place,
at any depth of the body. `.0` names a list node's first element, or a
map's member under the key `"0"`. The definition writes such a
reference with the step `Seg.node`, which no other path holds, so that
placing a document leaves it as written, and `resolveD` reads it for
the node:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def nodeRef (b : Option Val) : List Seg → Val
  | .node :: p =>
    match b with
    | some m => (m.fieldAt p).getD (.path (.node :: p))
    | none => .path (.node :: p)
  | p => .path p
```

Where the table writes the template as a map, as a table nearly always
does, `emitTableD` reads its body as written, each element where its
piece lands in the answer: at the index the pieces before it leave,
every earlier node's pieces counted and each earlier element's spliced
in. So a `key(n)` in a body reads that position. `key(0)` is the
index, `key()` is the key of the member that holds the `emit`, and a
level past the top is `""`. A list in the body reads its own elements'
indexes, before it splices, and a nested `emit` reads the positions in
its own answer. An element that reads as absence, or carries a mark of
its own, makes no piece and takes no position, as a list holds none for
it:

<!-- test: quote spec/Aontu/Verdict.lean -->
```lean
def emitElemsD (ds : Decls) (m : Val) (here : Option (List Step)) : ℕ → List Val → Option (List Val)
  | _, [] => some []
  | c, e :: es =>
    if (normaliseD ds (resolveD ds (some m) (stepped here (.seg (.idx c))) e)).isAbsent ||
        (normaliseD ds (resolveD ds (some m) (stepped here (.seg (.idx c))) e)).marked then
      emitElemsD ds m here c es
    else if (resolveD ds (some m) (stepped here (.seg (.idx c))) e).paths.any
        (fun p => p.head? == some .node) then none
    else
      (emitElemsD ds m here (c + (emitSpliceF ds (resolveD ds (some m) (stepped here (.seg (.idx c))) e).size
          (resolveD ds (some m) (stepped here (.seg (.idx c))) e)).length) es).map
        (emitSpliceF ds (resolveD ds (some m) (stepped here (.seg (.idx c))) e).size
          (resolveD ds (some m) (stepped here (.seg (.idx c))) e) ++ ·)
```

Write `emit-keys.aontu`:

<!-- test: scenario emitkeys -->
<!-- test: file emit-keys.aontu -->
```aontu
lines: emit([1 2], { match:number body: ["n" key(0)] })
pairs: emit([1 2], { match:number body: [["p" key(0)] key(0)] })
```

and evaluate it:

<!-- test: run -->
```sh
$ aontu emit-keys.aontu
{
  "lines": [
    "n",
    "1",
    "n",
    "3"
  ],
  "pairs": [
    "p",
    "1",
    "2",
    "p",
    "1",
    "5"
  ]
}
```

Each node makes two pieces in `lines`, so the second node's `key(0)`
reads 3. In `pairs` the list `["p", key(0)]` reads its own index, 1,
before it splices, and the `key(0)` after it reads 2, the index the
pieces of the list leave. `emitBody` reads a template a call makes,
rather than one the table writes, for its node at no position, so a
body there that holds a `key(n)` stays unmade. The rows are ek0 on, and
both engines answer every one as the definition does: a piece a mark
leaves out takes no position in either.

A nested `emit` reads its selection, `.logs`, for the outer node, and
its own table for each of its own nodes. An empty selection emits
nothing, but both engines check its table all the same. Both refuse a
selection that isn't a bag, a template without its `match` or its
`body`, a body not written as a list, a node no template takes, and a
reference the node doesn't answer. A step up is such a reference, and
so is a position past the end. So is one in a part the reading drops,
as in `match(1, 1, "x", .missing)`, since both engines bind a body to
the node before they read it (`emitBound`). They bind no spread, so
`{&: .missing}` in the part dropped is no reference the node must
answer. Each refusal leaves the call unmade, which is an error. The
rows are et0 on, over selections written in place, em0 on, where a
path names the selection, and eo0 on, a node whose bound sits inside
the `match`'s looser bound. Both engines answer every one as the
definition does.

A document may write a table as an `emit` call itself. `emit(_, t)` is
a rule set waiting for its nodes, and an `emit` that takes it as its
table reads the table it holds, at any depth, as `Fn.tableArgs` has the
expansion read it. So a declaration `%w = emit(_, t)` names a rule set
that serves each `emit` that takes it:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
def innerTable : Val → Val
  | .call .emit [_, t] => innerTable t
  | t => t
```

Only a table's place binds that hole: `%w` used anywhere else holds a
hole nothing binds, an error, as both engines answer `hole_unbound`.
Rows ew0 on hold tables written in place and en0 on named ones, and
both engines answer every one as the definition does. A name for a
template, `%r = {match: number, body: [key(0)]}`, reads its `key(0)`
where each piece lands. A marked piece in a named table's body takes no
position either, since the copy of a list leaves a marked element out.

A named table may name itself, which is how a rule set walks a nested
selection into nested output. The name is recursive, so the expansion
leaves it a residual everywhere but at a table's place, where it reads
the name's bodies, a level for each turn it has left
(`Decls.tableUnfold`):

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
def Decls.tableUnfold (ds : Decls) (e : Val → Val) : Fn → List Val → List Val
  | .emit, [s, .alias n] => [s, if ds.recursiveB n then ((ds.env n).map e).getD (.alias n) else .alias n]
  | _, as => as
```

The selection bounds the walk: each level descends into a finite bag
the document holds, and the turns, which grow with the document, reach
deeper than any bag it writes. A rule set that walks into itself
without descending spends them, and the `emit` the last level leaves
unmade is an error, as both engines answer. A selection the data alone
supplies through a path may run deeper than the document's own turns
reach, which the definition doesn't yet bound by the data. Rows er0 on
hold a tree of one child and one of two, with and without a `key(n)` in
the body. They hold two tables that name each other too, and a walk
over an empty selection beside one that never descends.

A template may write a `replace` map and an `esc` convention, and the
expansion writes them into its body before any reading
(`Val.replaced`), so the reading needs no rule of its own for them.
Each key in each literal line of the body becomes the key's value, read
for the node as its text, `"" + v`, the way `+` spells a number or a
boolean. The template's `esc` member names the convention that escapes
that text. Where the template has none, `esc`'s own default applies,
and `none` leaves the text unchanged:

<!-- test: quote spec/Aontu/Alias.lean -->
```lean
def escWrite (fs : List (String × Bool × Val)) : Option (Val → Val) :=
  match fieldsMeet fs "esc" with
  | none => some fun v => .call .esc [.call .plus [.lit (.str ""), v]]
  | some (.lit (.str n)) =>
    if n == "none" then some fun v => .call .translate [.call .plus [.lit (.str ""), v], .lit (.str "")]
    else if (Escape.ofName? n).isSome then
      some fun v => .call .esc [.call .plus [.lit (.str ""), v], .lit (.str n)]
    else none
  | some _ => none
```

A literal line is a string the body writes as an element, or one that
an element written as a map holds in its `n` list or its `text`. Each
line becomes a `+` of its own text and the values, cut once from the
left at the longest key (`scanKeys`), so the scan never reads a value
again, and a piece a nested `emit` splices keeps its own table's
replacements. A value with no text, a map, a list, `null` or a kind,
leaves `+` waiting, and `esc` and `translate` refuse anything but a
string, so the reading refuses the line and the document is an error,
as both engines answer. The reading refuses the template itself before
it reads any node, an error too, where a key lies inside another, is
empty or stands in no literal line, where `replace` is no map, and
where `esc` names no convention. Rows
ep0 on hold templates written in place, and eq0 on named ones, a walk
among them, and both engines answer every one as the definition does.
A `key(n)` in a replacement's value reads where the `replace` map
stands, at the `emit`'s place, before the line is written
(`Val.keysAt`): `key(0)` is the replacement's own key, `key(1)` the
`emit`'s own key or position and `key(2)` the key above it, inside
another generator too. An `index(n)` there reads the same levels, so
`index(0)`, a map's key, is an error. Rows rq0 on hold both, and both
engines answer every one as the definition does.

The definition doesn't yet read a reference into the node inside an
`each`, a `pack` or a `filter`'s condition in a body. It leaves a body whose spread holds a
reference into the node unmade too. Both engines leave such a spread
unbound, so the reference reads nowhere and refuses a member the spread
meets, but they pass a spread that meets no member, which the definition
doesn't yet.

## 41. What the definition doesn't say yet

The definition covers what this page walked through, and has no rule
for the rest of the language, so it says nothing about it. The
[language reference](reference-language.md) states the rest:
which strings a pattern, a format or a grammar admits, the tree a
grammar's parse builds, the built-in functions
steps 20 to 26 and 33 to 37 don't walk through, the named tables and
recursion of step 40, and a string
constraint met with a path value. [`aontu vet`](reference-api.md#aontu-vet) states which
refusal is `invalid`, `incomplete` or `error`, and the shared test
suite in [`test/spec/`](../test/spec/) holds both engines to them.

Nor does the definition say anything about text. The
[grammar](../grammar/aontu.abnf) says how to parse an aontu file, and
each engine how it reads a JSON file into aontu's values: the leaf of
each number a document writes, its escapes, and a key it repeats. The
one exception is a number the data `vet` reads, whose leaf `NumText.read`
states. The shared test suite holds both readers to one answer.

Nor does it name JSON Schema, which isn't a concept of the language.
The language needs only the power to represent a JSON Schema: what
`aontu jsonschema import` writes is aontu terms, such as
`number & mulof(1)`, and the definition says what those mean. Step
19 checks that it does.

Nor does it read a selection inside a recursive name's body at the
body's own place, which the checker of step 17 reads unmade. No theorem
ties that verdict to the definition yet.

Nor does it read a spread everywhere one can land. Inside a
disjunction or a selection, a spread whose template reads its member's
place keeps its template as written, so a relative path in it resolves
nowhere, and so does a generator's template there, whether the
document writes it there or in a name it uses there.

Nor does it seal a path's copy of a place that a bare `close()` beside
a path seals. The directive seals the place itself, as step 9 shows,
and both engines seal the copy too, which #998 tracks.

Nor does it read a path reference's copy of a recursion where the copy
stands. A path reference inside its own place, `b?: $.a` within `a`,
reads as it's written, where ruling 26 would read each copy where it
stands, at every depth the data goes to, as it reads a use of a
recursive name.

Nor does it prove that a verdict is the same whatever order a
document comes in. Step 9's `Val.Reordered.judge` proves it of what a
document admits, and `OrderIndependent` states it of any reading. Rows
hold the verdict to it, od0 on and mp0 on, and no theorem does yet.

Next, read [unification](unification.md), which explains in prose the
operation these rules define.
