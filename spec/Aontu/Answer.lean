import Aontu.Atom

/-!
# Functions on values

What a function answers when each argument it reads is a datum. A call no rule answers is refused,
but a `+` or a `join` can wait. The chapter on calls says how a call comes by its values.

Reference: docs/reference-language.md, "The `+` operator and grouping", "Rounding numbers",
"Arithmetic", "Projecting fields: `pick`", "A loop driven by a number: `range`", "Ordering: `sort`",
"Aggregating", "Folding to a string: `join`", "Scalar types", and `upper`, `lower` and `parse` under
"Functions". Examples of theirs, read by `Fn.Answers`:

- `div(-7, 2)` is `-3`, `rem(-7, 2)` is `-1` and `mod(-7, 2)` is `1`: the exact quotient is `-3.5`,
  which is `-3` toward zero and `-4` rounded down.
- `sum([1, 2.5])` is `3.5`: `0 + 1` is the integer `1`, and `1 + 2.5` a float.
- `upper("foo", -1, 2)` is `"FOo"`: the run ends before position 2 and holds two characters.
-/

namespace Aontu

/-! ## Arithmetic -/

/-- `n` is the greatest whole number at most `q`. -/
def RoundsDown (q : Rat) (n : Int) : Prop := n ≤ q ∧ q < n + 1

/-- `n` is `q` with its fraction dropped, which rounds toward zero. -/
def Truncates (q : Rat) (n : Int) : Prop :=
  (0 ≤ q ∧ RoundsDown q n) ∨ (q ≤ 0 ∧ RoundsDown (-q) (-n))

/-- `Exact l f x y q`: `f` of `x` and `y` is `q` exactly, where the answer is in the leaf `l`.
Nothing divides by zero, and no quotient or remainder is a big decimal. -/
inductive Exact : Leaf → Fn → Rat → Rat → Rat → Prop
  /-- `add`, `sub` and `mul` are the sum, the difference and the product. -/
  | ring {l f x y q} : (f, q) ∈ [(.add, x + y), (.sub, x - y), (.mul, x * y)] → Exact l f x y q
  /-- `div(x, y)` of floats is the quotient. -/
  | div {x y} : y ≠ 0 → Exact .float .div x y (x / y)
  /-- `div(x, y)` of whole numbers truncates toward zero. -/
  | divWhole {l x y n} : l = .integer ∨ l = .biginteger → y ≠ 0 → Truncates (x / y) n →
      Exact l .div x y n
  /-- `rem(x, y)` is what the truncated quotient leaves, so it has the sign of `x`. -/
  | rem {l x y n} : l ≠ .bigdecimal → y ≠ 0 → Truncates (x / y) n → Exact l .rem x y (x - y * n)
  /-- `mod(x, y)` is what the quotient rounded down leaves, so it has the sign of `y`. -/
  | mod {l x y n} : l ≠ .bigdecimal → y ≠ 0 → RoundsDown (x / y) n → Exact l .mod x y (x - y * n)

/-- The leaf two numbers are computed in. A float and a big number have none. -/
inductive Leaf.Mixes : Leaf → Leaf → Leaf → Prop
  /-- Two numbers of one leaf stay in it. -/
  | same {l} : Mixes l l l
  /-- An integer beside another number takes the leaf of that one. -/
  | integer {l} : Mixes .integer l l
  /-- A big integer beside a big decimal is computed as a big decimal. -/
  | big : Mixes .biginteger .bigdecimal .bigdecimal
  /-- The order of the two decides nothing. -/
  | swap {a b l} : Mixes a b l → Mixes b a l

/-- `f` of the numbers `x` and `y` is `z`. A float is the double nearest the exact answer, and any
other number is the exact answer. An answer its leaf does not hold is refused, not rounded. -/
def Computes (f : Fn) (x y z : Number) : Prop :=
  Leaf.Mixes x.leaf y.leaf z.leaf ∧ z.leaf.Holds z.val ∧
    ∃ q, Exact z.leaf f x.val y.val q ∧ if z.leaf = .float then Nearest q z.val else z.val = q

/-- `Sums x ds z`: adding the numbers `ds` to `x`, one after another from the left, comes to `z`.
Each step is an `add`, so floats are rounded at each. -/
inductive Sums : Number → List Data → Number → Prop
  /-- There is nothing more to add. -/
  | nil {x} : Sums x [] x
  /-- The first is added, and then the rest. -/
  | cons {x y z w ds} : Computes .add x y z → Sums z ds w → Sums x (.num y :: ds) w

/-! ## Members -/

/-- `d` is a bag of the members `xs`. A scalar is no bag. -/
inductive Data.Bag : Data → List Data → Prop
  /-- A list's members are its items. -/
  | list {xs} : Bag (.list xs) xs
  /-- A map's members are its values, in the order of their keys by code point. -/
  | map {fs ms : List (String × Data)} : ms.Perm fs → ms.Pairwise (·.1 < ·.1) →
      Bag (.map fs) (ms.map (·.2))

/-- `xs` and `ys` are as long as each other, and `R` holds of the two at each position. -/
def Matched {α β : Type} (R : α → β → Prop) (xs : List α) (ys : List β) : Prop :=
  xs.length = ys.length ∧ ∀ (i : Nat) x y, xs[i]? = some x → ys[i]? = some y → R x y

/-- `k` spells the key `s`. In a list, the key is a position. -/
inductive Data.SpellsKey : Data → String → Prop
  /-- A string is the key itself. -/
  | str {s} : SpellsKey (.str s) s
  /-- An integer is the key its digits write. -/
  | integer {n : Int} : SpellsKey (.num ⟨.integer, n⟩) (toString n)

/-- `k` is a projector, and `P` holds of a member and what `k` reads in it. `""` names no key. -/
def Data.Projects (k : Data) (P : Data → Data → Prop) : Prop :=
  ∃ s, k.SpellsKey s ∧ s ≠ "" ∧ P = fun x y => x.Member s y

/-! ## Order -/

/-- The data are all numbers, or all of one scalar type. -/
def OneMeasure (ds : List Data) : Prop :=
  (∀ d, d ∈ ds → Kind.number.Holds d) ∨ ∃ t, ∀ d, d ∈ ds → (Kind.typed t).Holds d

/-- `x` is the first of `xs` that `R` holds of beside every one. An empty `xs` has none. -/
def FirstOf (R : Data → Data → Prop) (xs : List Data) (x : Data) : Prop :=
  ∃ ys zs, xs = ys ++ x :: zs ∧ (∀ y, y ∈ xs → R x y) ∧ ∀ y, y ∈ ys → ¬ ∀ z, z ∈ xs → R y z

/-- `is` lists the positions of `ks` in the order `R` puts the keys there in. Of two keys that each
come before the other, the one that stands first in `ks` stays first. -/
def Ordered (R : Data → Data → Prop) (ks : List Data) (is : List Nat) : Prop :=
  is.Perm (List.range ks.length) ∧ is.Pairwise fun i j =>
    ∀ a b, ks[i]? = some a → ks[j]? = some b → R a b ∧ (R b a → i < j)

/-! ## Text -/

/-- The text `+` and `join` read of a datum. Null, a map and a list have none. -/
inductive Data.Text (H : Host) : Data → String → Prop
  /-- A string is its own text, and an address is its spelling. -/
  | spelled {d s} : d.Spells s → Text H d s
  /-- A number is its plain digits. -/
  | num {x s} : H.shows x s → Text H (.num x) s
  /-- A boolean is the word that writes it. -/
  | bool {b} : Text H (.bool b) (toString b)
  /-- A value of a scalar type is its canonical text. -/
  | typed {t s} : Text H (.typed t s) s

/-- A datum that `+` joins as text to any datum that has one: a string, or what reads as one. -/
def Data.Textual (d : Data) : Prop := (∃ s, d.Spells s) ∨ ∃ t s, d = .typed t s

/-- `d` is the whole number `n`: an integer, or a big integer that 64 bits hold. -/
def Data.Whole (d : Data) (n : Int) : Prop :=
  d = .num ⟨.integer, n⟩ ∨ (d = .num ⟨.biginteger, n⟩ ∧ -2^63 ≤ n ∧ n < 2^63)

/-- Position `p`, in a string of `size` code points, is in the run that `start` and `len` select.
From a `start` of zero or more the run reaches forward. A negative one counts from the end, and the
run stops just before it. A negative `len`, as `-1` is, sets no limit. -/
def InRun (start len : Int) (size p : Nat) : Prop :=
  if 0 ≤ start then start ≤ p ∧ (len < 0 ∨ p < start + len)
  else p < size + start ∧ (len < 0 ∨ size + start - len ≤ p)

/-- `s` is `a`, `b` and `c`, and `b` is the run that `start` and `len` select. -/
def Splits (start len : Int) (s a b c : String) : Prop :=
  s = a ++ b ++ c ∧ ∀ p, p < s.length →
    (InRun start len s.length p ↔ a.length ≤ p ∧ p < (a ++ b).length)

/-! ## The answers -/

/-- The functions whose answer the reference's section on each states in full, and no rule here:
those that rewrite text, and the components. -/
def Fn.isCited (f : Fn) : Prop :=
  f ∈ [.esc, .usc, .encode, .decode, .rep, .split, .nom, .translate, .abnf, .project, .folder,
    .file, .content, .line, .fragment, .slot, .inject, .copyfiles, .listitems]

/-- `Default f ds d`: a call of `f` on `ds` alone is the call with `d` after them. -/
inductive Fn.Default : Fn → List Data → Data → Prop
  /-- `join` puts nothing between the texts. -/
  | join {d} : Default .join [d] (.str "")
  /-- `sort` orders the members by themselves. -/
  | sortKey {d} : Default .sort [d] (.str "")
  /-- `sort` puts the least first. -/
  | sortDirection {d k} : Default .sort [d, k] (.str "asc")
  /-- The run of `upper` and `lower` starts where the string does. -/
  | start {f s} : f ∈ [.upper, .lower] → Default f [.str s] (.num ⟨.integer, 0⟩)
  /-- The run has no limit. -/
  | len {f s i} : f ∈ [.upper, .lower] → Default f [.str s, i] (.num ⟨.integer, -1⟩)

/-- `Answers H f ds d`: the function `f` on the values `ds` answers `d`. -/
inductive Fn.Answers (H : Host) : Fn → List Data → Data → Prop
  /-- An argument left out has its default. -/
  | default {f ds d z} : Fn.Default f ds d → Answers H f (ds ++ [d]) z → Answers H f ds z
  /-- `add`, `sub`, `mul`, `div`, `mod` and `rem` compute with two numbers. -/
  | arith {f x y z} : Computes f x y z → Answers H f [.num x, .num y] (.num z)
  /-- `-x` is the opposite number, in the leaf of `x`. -/
  | neg {x} : Answers H .neg [.num x] (.num ⟨x.leaf, -x.val⟩)
  /-- `+` adds two numbers. -/
  | plus {x y z} : Computes .add x y z → Answers H .plus [.num x, .num y] (.num z)
  /-- `+` joins two texts, where either operand is a string or reads as one. -/
  | plusText {a b s t} : a.Textual ∨ b.Textual → a.Text H s → b.Text H t →
      Answers H .plus [a, b] (.str (s ++ t))
  /-- `+` joins two lists. -/
  | plusList {xs ys} : Answers H .plus [.list xs, .list ys] (.list (xs ++ ys))
  /-- `sum` adds the members to the integer `0`, so it is `0` of an empty bag. -/
  | sum {d xs z} : d.Bag xs → Sums ⟨.integer, 0⟩ xs z → Answers H .sum [d] (.num z)
  /-- `least` is the first member at most every member, and `greatest` the first at least each. -/
  | extreme {f R d xs x} : (f, R) ∈ [(.least, AtMost H), (.greatest, fun a b => AtMost H b a)] →
      d.Bag xs → OneMeasure xs → FirstOf R xs x → Answers H f [d] x
  /-- `pick(d, k)` lists what each member holds at `k`. Every member has to hold something there. -/
  | pick {d k P xs ys} : d.Bag xs → k.Projects P → Matched P xs ys →
      Answers H .pick [d, k] (.list ys)
  /-- `sort(d, k, r)` lists the members in the direction `r` by the keys `k` reads in them, or where
  `k` is `""` by the members themselves. The keys are all numbers, all strings, or all of one scalar
  type, and any two have an order. -/
  | sort {d k r P R xs ks is ys} : d.Bag xs → k.Projects P ∨ (k = .str "" ∧ P = Eq) →
      Matched P xs ks → OneMeasure ks ∨ (∀ a, a ∈ ks → Kind.anyString.Holds a) →
      (r, R) ∈ [("asc", AtMost H), ("desc", fun a b => AtMost H b a)] →
      Ordered R ks is → Matched (fun i y => xs[i]? = some y) is ys →
      Answers H .sort [d, k, .str r] (.list ys)
  /-- `range(n)` lists the integers from `0` up to `n`, which it leaves out. -/
  | range {d} {n : Nat} : d.Whole n →
      Answers H .range [d] (.list ((List.range n).map fun i : Nat => .num ⟨.integer, (i : Int)⟩))
  /-- `join(d, sep)` is the texts of the members with `sep` between them. -/
  | join {d sep xs ss} : d.Bag xs → Matched (Data.Text H) xs ss →
      Answers H .join [d, .str sep] (.str (sep.intercalate ss))
  /-- `upper` and `lower` write a run of a string in that case, and keep the rest. -/
  | case {f g s a b c i n start len} : (f, g) ∈ [(.upper, H.upper), (.lower, H.lower)] →
      i.Whole start → n.Whole len → Splits start len s a b c →
      Answers H f [.str s, i, n] (.str (a ++ g b ++ c))
  /-- `upper` of a number is the least whole number not below it, in the number's own leaf. -/
  | ceiling {x n} : RoundsDown (-x.val) n → Answers H .upper [.num x] (.num ⟨x.leaf, -(n : Rat)⟩)
  /-- `lower` of a number is the greatest whole number not above it, in the same leaf. -/
  | floor {x n} : RoundsDown x.val n → Answers H .lower [.num x] (.num ⟨x.leaf, n⟩)
  /-- A scalar type's call reads a text as its value, `bytes(s, e)` in the encoding `e`. -/
  | typed {t s c} {e : Option String} : H.makes t s e c →
      Answers H (.ofType t) (.str s :: e.toList.map .str) (.typed t c)
  /-- A scalar type's call on a value of the type answers that value. -/
  | same {t s} : Answers H (.ofType t) [.typed t s] (.typed t s)
  /-- `parse(g, s)` is what the grammar `g` builds of the text `s`. -/
  | parse {g s t} : H.parses g s t → Answers H .parse [.str g, .str s] t
  /-- A cited function answers what the reference says. -/
  | cited {f ds d} : f.isCited → H.cited f ds d → Answers H f ds d

end Aontu
