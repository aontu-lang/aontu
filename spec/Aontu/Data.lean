/-!
# The data

The values of the language with nothing left open: numbers, strings, booleans, null, maps, lists,
addresses, and the values of the scalar types. The rest of the specification says which of them a
document admits, and which one it generates.

A string is its sequence of Unicode scalar values.

Reference: docs/reference-language.md, "Scalars", "Scalar kinds (types)" with "The four numeric
leaves" to "The exactness budget", "First-class paths", "Addresses" and "Bounds and the number
tower"; docs/reference-api.md on `--exact-numbers`. Examples of theirs, read by the rules below:

- `1` and `1e3` are integers, `1.0` and `1e21` floats, `0d5` a big integer, `0d1e3` a big decimal.
- `9007199254740993` is no number: it is whole, has no point, and no double is equal to it.
- `path($.a)` opens `path($.a.b)`, and neither of `path($.a)` and `path($.b)` opens the other.
-/

namespace Aontu

/-! ## Numbers -/

/-- The four numeric leaves. No number belongs to two of them. -/
inductive Leaf
  | integer | float | biginteger | bigdecimal
  deriving DecidableEq

/-- A number is a leaf and an exact value: `1` and `1.0` differ by their leaves alone. -/
structure Number where
  leaf : Leaf
  val  : Rat

/-- `q` is the value of a finite IEEE 754 binary64 number. There is no negative zero. -/
def IsDouble (q : Rat) : Prop :=
  ∃ m e : Int, -2^53 < m ∧ m < 2^53 ∧ -1074 ≤ e ∧ e ≤ 971 ∧ q = (m : Rat) * (2 : Rat) ^ e

/-- The values each leaf holds. An integer is a whole double within 63 bits, and a big integer any
whole number. A big decimal is within the exactness budget: a coefficient, with no zero at its end,
of at most 4096 digits, and a scale of at most 4096 either way. -/
def Leaf.Holds : Leaf → Rat → Prop
  | .integer, q    => IsDouble q ∧ ∃ n : Int, q = n ∧ -2^63 < n ∧ n < 2^63
  | .float, q      => IsDouble q
  | .biginteger, q => ∃ n : Int, q = n
  | .bigdecimal, q => q = 0 ∨ ∃ c s : Int, q = (c : Rat) * (10 : Rat) ^ (-s) ∧ c % 10 ≠ 0 ∧
                        -10^4096 < c ∧ c < 10^4096 ∧ -4096 ≤ s ∧ s ≤ 4096

/-- `x` is as near `q` as `y` is. -/
def AsNear (q x y : Rat) : Prop := (q - x) * (q - x) ≤ (q - y) * (q - y)

/-- `x` is the double nearest `q`; of two as near, the one whose significand is even. A `q` that
rounds past the largest double has none (IEEE 754, roundTiesToEven). -/
def Nearest (q x : Rat) : Prop :=
  IsDouble x ∧ -((2^54 - 1) * 2^970) < q ∧ q < (2^54 - 1) * 2^970 ∧
  ∀ y, IsDouble y → AsNear q x y ∧ (y ≠ x → AsNear q y x →
    ∃ m e : Int, x = ((2 * m : Int) : Rat) * (2 : Rat) ^ e ∧
      (y = ((2 * m + 1 : Int) : Rat) * (2 : Rat) ^ e ∨
       y = ((2 * m - 1 : Int) : Rat) * (2 : Rat) ^ e))

/-- `q` is a decimal of at most `n` digits that reads back as the double `x`. -/
def ReadsBack (x : Rat) (n : Nat) (q : Rat) : Prop :=
  Nearest q x ∧ ∃ c k : Int, q = (c : Rat) * (10 : Rat) ^ k ∧ -10^n < c ∧ c < 10^n

/-- The decimal a number shows, which `mulof` reads. A float shows the shortest decimal that reads
back as it, the closest to it of those (ECMA-262, Number::toString, which also settles a tie). Any
other number shows its value. -/
def Number.Shows : Number → Rat → Prop
  | ⟨.float, x⟩, q => ∃ n, ReadsBack x n q ∧ (∀ m p, m < n → ¬ ReadsBack x m p) ∧
                       ∀ p, ReadsBack x n p → AsNear x q p
  | ⟨_, x⟩, q      => q = x

/-! ## Written numbers -/

/-- A written number: whether `-` stands before it, whether `0d` opens it, its digits read as one
whole number, how many of them follow the point (none without a point), and its exponent if it
writes one. `-1.50e3` is `⟨true, false, 150, 2, some 3⟩`. -/
structure NumText where
  neg    : Bool
  big    : Bool
  digits : Nat
  places : Nat
  exp    : Option Int

/-- The exact value a written number denotes. -/
def NumText.val (t : NumText) : Rat :=
  (if t.neg then -1 else 1) * (t.digits : Rat) * (10 : Rat) ^ (t.exp.getD 0 - (t.places : Int))

/-- `x` is the double a number written without `0d` is read through: the nearest. A whole number
written with no point has to be that double, for it is refused rather than rounded. -/
def NumText.Through (t : NumText) (x : Rat) : Prop :=
  t.big = false ∧ Nearest t.val x ∧ (t.places = 0 → Leaf.biginteger.Holds t.val → x = t.val)

/-- The number a written number reads as. `exact` is `vet`'s `--exact-numbers`, which reads the
numbers of the data by value. A written number no rule reads is refused. -/
inductive NumText.Reads : (exact : Bool) → NumText → Number → Prop
  /-- Written with no point, a value the integer leaf holds is an integer. -/
  | integer {t x} : t.Through x → t.places = 0 → Leaf.integer.Holds x →
      Reads false t ⟨.integer, x⟩
  /-- Written with a point, or with a value the integer leaf does not hold, it is a float. -/
  | float {t x} : t.Through x → ¬ (t.places = 0 ∧ Leaf.integer.Holds x) →
      Reads false t ⟨.float, x⟩
  /-- `0d` and digits alone write a big integer. -/
  | biginteger {b t} : t.big = true → t.places = 0 → t.exp = none →
      Reads b t ⟨.biginteger, t.val⟩
  /-- `0d` with a point or an exponent writes a big decimal. The reference also holds the digits as
  written, zeros at the end among them, to the exactness budget. -/
  | bigdecimal {b t} : t.big = true → ¬ (t.places = 0 ∧ t.exp = none) →
      Leaf.bigdecimal.Holds t.val → Reads b t ⟨.bigdecimal, t.val⟩
  /-- By value, a number the integer leaf holds is an integer, however it is written. -/
  | exactInteger {t} : t.big = false → Leaf.integer.Holds t.val →
      Reads true t ⟨.integer, t.val⟩
  /-- By value, any other whole number is a big integer. -/
  | exactWhole {t} : t.big = false → ¬ Leaf.integer.Holds t.val → Leaf.biginteger.Holds t.val →
      Reads true t ⟨.biginteger, t.val⟩
  /-- By value, a number that is not whole is a big decimal. -/
  | exactFraction {t} : t.big = false → ¬ Leaf.biginteger.Holds t.val →
      Leaf.bigdecimal.Holds t.val → Reads true t ⟨.bigdecimal, t.val⟩

/-! ## Scalar types -/

/-- The scalar types. Each is a kind of its own, and none is a kind of string. -/
inductive ScalarType
  | semver | date | time | datetime | duration | uuid | uri | ipv4 | ipv6 | email | bytes
  deriving DecidableEq

/-! ## Addresses -/

/-- An address, the value `path(p)` captures: where it starts, `0` for the root `$` and `n` for `n`
leading dots, and the keys it steps by. -/
structure Addr where
  up    : Nat
  steps : List String

/-- The text of an address: `$.a.b` from the root, `.b` beside the link, `..b` one level up. -/
def Addr.text (a : Addr) : String :=
  match a.up with
  | 0 => "$" ++ String.join (a.steps.map ("." ++ ·))
  | n => String.mk (List.replicate n '.') ++ ".".intercalate a.steps

/-- `a` opens `b`: they start alike and the steps of `a` begin those of `b`, so `b` is `a` told as
precisely or more. -/
def Addr.Opens (a b : Addr) : Prop := a.up = b.up ∧ a.steps <+: b.steps

/-- An address opens itself. -/
theorem Addr.Opens.refl (a : Addr) : a.Opens a := ⟨rfl, List.prefix_refl _⟩

/-- What opens an address opens all that address opens. -/
theorem Addr.Opens.trans {a b c : Addr} (h₁ : a.Opens b) (h₂ : b.Opens c) : a.Opens c :=
  ⟨h₁.1.trans h₂.1, h₁.2.trans h₂.2⟩

/-- Of two addresses that open one address, one opens the other. -/
theorem Addr.Opens.total {a b c : Addr} (ha : a.Opens c) (hb : b.Opens c) :
    a.Opens b ∨ b.Opens a :=
  (List.prefix_or_prefix_of_prefix ha.2 hb.2).imp
    (⟨ha.1.trans hb.1.symm, ·⟩) (⟨hb.1.trans ha.1.symm, ·⟩)

/-! ## Data -/

/-- The data. A map is the set of its members, each key given once; the order they are listed in is
no part of it. A value of a scalar type is held by its canonical text. -/
inductive Data where
  | num   (x : Number)
  | str   (s : String)
  | bool  (b : Bool)
  | null
  | map   (fs : List (String × Data))
  | list  (xs : List Data)
  | addr  (a : Addr)
  | typed (t : ScalarType) (s : String)

/-- `x` is the member of `j` at the key `k`. A scalar has no members. -/
inductive Data.Member : Data → String → Data → Prop
  /-- A map's members are those it lists. -/
  | map {fs k x} : (k, x) ∈ fs → Member (.map fs) k x
  /-- A list's keys are its positions, from zero, in decimal. -/
  | list {xs : List Data} {i : Nat} {x} : xs[i]? = some x → Member (.list xs) (toString i) x

/-- Two data are one value. -/
inductive Data.Same : Data → Data → Prop
  /-- Numbers are the same when leaf and value are. -/
  | num {x} : Same (.num x) (.num x)
  /-- Strings are the same when their characters are. -/
  | str {s} : Same (.str s) (.str s)
  /-- A boolean is the same as itself. -/
  | bool {b} : Same (.bool b) (.bool b)
  /-- Null is the same as itself. -/
  | null : Same .null .null
  /-- Maps are the same when they have the same keys and the same value at each. -/
  | map {fs gs} : (∀ k, (∃ x, (k, x) ∈ fs) ↔ ∃ y, (k, y) ∈ gs) →
      (∀ k x y, (k, x) ∈ fs → (k, y) ∈ gs → Same x y) → Same (.map fs) (.map gs)
  /-- Lists are the same when they are as long and have the same value at each position. -/
  | list {xs ys : List Data} : xs.length = ys.length →
      (∀ (i : Nat) x y, xs[i]? = some x → ys[i]? = some y → Same x y) →
      Same (.list xs) (.list ys)
  /-- Addresses are the same when they start alike and step by the same keys. -/
  | addr {a} : Same (.addr a) (.addr a)
  /-- Values of one scalar type are the same when their canonical texts are. -/
  | typed {t s} : Same (.typed t s) (.typed t s)

end Aontu
