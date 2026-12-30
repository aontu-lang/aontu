import Conformance.Bounds

/-!
# Numbers

That a written number is one its leaf holds, what `add`, `sub` and the rest come to on two written
numbers, and which of two is the greater. What is said of one number is settled by Lean's own
decision of a closed statement about whole numbers and fractions.
-/

namespace Aontu
open Lean Meta Simp

/-! ## Closed statements -/

/-- Settle a closed statement by its `Decidable` instance, which the kernel evaluates. -/
def settleClosed (e : Expr) : SimpM Simp.Step := do
  if e.hasFVar || e.hasMVar then return .continue
  let some inst ← synthInstance? (mkApp (mkConst ``Decidable) e) | return .continue
  let d := mkApp2 (mkConst ``Decidable.decide) e inst
  let v ← ofExceptKernelException (Kernel.whnf (← getEnv) (← getLCtx) d)
  if v.isConstOf ``true then
    return .visit { expr := mkConst ``True, proof? := some (← mkEqTrue
      (mkApp3 (mkConst ``of_decide_eq_true) e inst (mkApp2 (mkConst ``Eq.refl [1]) (mkConst ``Bool) (mkConst ``true)))) }
  if v.isConstOf ``false then
    return .visit { expr := mkConst ``False, proof? := some (← mkEqFalse
      (mkApp3 (mkConst ``of_decide_eq_false) e inst (mkApp2 (mkConst ``Eq.refl [1]) (mkConst ``Bool) (mkConst ``false)))) }
  return .continue

simproc [aontu] rat_le ((_ : Rat) ≤ _) := settleClosed
simproc [aontu] rat_lt ((_ : Rat) < _) := settleClosed
simproc [aontu] rat_eq ((_ : Rat) = _) := settleClosed

/-! ## What a leaf holds -/

/-- A fraction whose terms are small and whose denominator is a power of two, which a double is. -/
def Small (q : Rat) : Prop := q = (q.num : Rat) * (2 ^ q.den.log2)⁻¹ ∧ -2^53 < q.num ∧ q.num < 2^53 ∧
  q.den.log2 ≤ 1074
instance {q} : Decidable (Small q) := by unfold Small; infer_instance

/-- A whole number that is a small one times a power of two. -/
def Round (q : Rat) : Prop := ∃ k, k < 200 ∧ q = ((q.num / 2 ^ k : Int) : Rat) * 2 ^ k ∧
  -2^53 < q.num / 2 ^ k ∧ q.num / 2 ^ k < 2^53
instance {q} : Decidable (Round q) := by unfold Round; infer_instance

/-- A whole number of at most 53 bits. -/
def Modest (q : Rat) : Prop := q.den = 1 ∧ -2^53 < q.num ∧ q.num < 2^53
instance {q} : Decidable (Modest q) := by unfold Modest; infer_instance

/-- A whole number past the 64 bits of an integer. -/
def Wide (q : Rat) : Prop := q.num ≤ -2^63 ∨ 2^63 ≤ q.num
instance {q} : Decidable (Wide q) := by unfold Wide; infer_instance

/-- A decimal of few digits: `c` with the point moved `s` places. -/
def Tidy (q : Rat) : Prop := q = 0 ∨ ∃ s : Nat, s < 40 ∧
  let c : Int := (q * 10 ^ s).num
  let d : Int := (q / 10 ^ s).num
  ((q = (c : Rat) * (10 ^ s)⁻¹ ∧ c % 10 ≠ 0 ∧ -10^40 < c ∧ c < 10^40) ∨
    (q = (d : Rat) * 10 ^ s ∧ d % 10 ≠ 0 ∧ -10^40 < d ∧ d < 10^40))
instance {q} : Decidable (Tidy q) := by unfold Tidy; infer_instance

simproc [aontu] settle_small (Small _) := settleClosed
simproc [aontu] settle_round (Round _) := settleClosed
simproc [aontu] settle_modest (Modest _) := settleClosed
simproc [aontu] settle_wide (Wide _) := settleClosed
simproc [aontu] settle_whole (Rat.den _ = _) := settleClosed
simproc [aontu] settle_tidy (Tidy _) := settleClosed

theorem Small.double {q} (h : Small q) : IsDouble q := by
  obtain ⟨d, a, b, c⟩ := h
  exact ⟨q.num, -(q.den.log2 : Int), a, b, by omega, by omega, by
    rw [Rat.zpow_neg, Rat.zpow_natCast]; exact d⟩

theorem Round.double {q} (h : Round q) : IsDouble q := by
  obtain ⟨k, a, b, c, d⟩ := h
  exact ⟨q.num / 2 ^ k, k, c, d, by omega, by omega, by rw [Rat.zpow_natCast]; exact b⟩

@[aontu] theorem holds_modest {q} (h : Modest q) : Leaf.integer.Holds q := holds_integer h
@[aontu] theorem holds_wide {q} (h : Wide q) : ¬ Leaf.integer.Holds q := by
  rintro ⟨_, n, rfl, a, b⟩
  simp only [Wide, Rat.num_intCast] at h
  omega
/-- A fraction of a power of two is a float. -/
@[aontu] theorem holds_small {q} (h : Small q) : Leaf.float.Holds q := h.double
@[aontu] theorem holds_round {q} (h : Round q) : Leaf.float.Holds q := h.double

theorem few_digits {c : Int} (a : -10^40 < c) (b : c < 10^40) : -10^4096 < c ∧ c < 10^4096 := by
  have : (10^40 : Int) ≤ 10^4096 := by decide +kernel
  omega

@[aontu] theorem holds_tidy {q} (h : Tidy q) : Leaf.bigdecimal.Holds q := by
  rcases h with h | ⟨s, hs, ⟨a, b, c, d⟩ | ⟨a, b, c, d⟩⟩
  · exact .inl h
  · exact .inr ⟨_, s, by rw [Rat.zpow_neg, Rat.zpow_natCast]; exact a, b, (few_digits c d).1,
      (few_digits c d).2, by omega, by omega⟩
  · exact .inr ⟨_, -s, by rw [Int.neg_neg, Rat.zpow_natCast]; exact a, b, (few_digits c d).1,
      (few_digits c d).2, by omega, by omega⟩

/-! ## Two numbers -/

/-- Nothing but a number is as near it as itself. -/
theorem asNear_self {q x} (h : AsNear q x q) : x = q := by
  unfold AsNear at h
  have zero : (q - q) * (q - q) = 0 := by grind
  rw [zero] at h
  by_cases a : x < q
  · have p : 0 < q - x := by grind
    have := Rat.mul_pos p p; grind
  by_cases b : q < x
  · have p : 0 < x - q := by grind
    have := Rat.mul_pos p p; grind
  · grind

theorem square_nonneg (a : Rat) : 0 ≤ a * a := by
  by_cases h : 0 ≤ a
  · exact Rat.mul_nonneg h h
  · have := Rat.mul_nonneg (a := -a) (b := -a) (by grind) (by grind); grind

/-- The double nearest a small double is that one. -/
theorem nearest_self {q x} (h : Small q) : Nearest q x ↔ x = q := by
  constructor
  · rintro ⟨_, _, _, all⟩; exact asNear_self (all q h.double).1
  · rintro rfl
    have dbl := h.double
    obtain ⟨_, a, b, _⟩ := h
    have big : (2 ^ 53 : Rat) < (2 ^ 54 - 1) * 2 ^ 970 := by decide +kernel
    have pos : (1 : Int) ≤ x.den := by have := x.den_pos; omega
    have hi : x < (2 ^ 53 : Rat) := by
      rw [Rat.lt_iff]
      show x.num * 1 < 2 ^ 53 * x.den
      omega
    have lo : -(2 ^ 53 : Rat) < x := by
      rw [Rat.lt_iff]
      show -2 ^ 53 * (x.den : Int) < x.num * 1
      omega
    refine ⟨dbl, by grind, by grind, fun y _ => ⟨?_, fun n c => (n ?_).elim⟩⟩
    · unfold AsNear
      have := square_nonneg (x - y)
      have zero : (x - x) * (x - x) = 0 := by grind
      rw [zero]; exact this
    · exact asNear_self c

theorem rounds_down {q n} : RoundsDown q n ↔ n = q.floor := by
  constructor
  · rintro ⟨a, b⟩
    have := Rat.le_floor_iff.2 a
    have : q.floor < n + 1 := Rat.floor_lt_iff.2 (by simpa using b)
    omega
  · rintro rfl
    exact ⟨Rat.floor_le q, by simpa using Rat.lt_floor_add_one q⟩

/-- `q` with its fraction dropped. -/
def dropped (q : Rat) : Int := if 0 ≤ q then q.floor else -(-q).floor

theorem truncates {q n} : Truncates q n ↔ n = dropped q := by
  unfold Truncates dropped
  simp only [rounds_down]
  split
  · constructor
    · rintro (h | ⟨a, b⟩)
      · exact h.2
      · have : q = 0 := Rat.le_antisymm a ‹_›
        subst this; simp [Rat.floor] at b ⊢; omega
    · exact fun h => .inl ⟨‹_›, h⟩
  · constructor
    · rintro (h | ⟨a, b⟩)
      · exact absurd h.1 ‹_›
      · omega
    · intro h; exact .inr ⟨by grind, by omega⟩

/-! ## Arithmetic -/

@[aontu] theorem mixes {a b l : Leaf} : Leaf.Mixes a b l ↔
    (a = b ∧ l = a) ∨ (a = .integer ∧ l = b) ∨ (b = .integer ∧ l = a) ∨
      (a = .biginteger ∧ b = .bigdecimal ∧ l = .bigdecimal) ∨
      (a = .bigdecimal ∧ b = .biginteger ∧ l = .bigdecimal) := by
  constructor
  · intro h
    induction h with
    | same => simp
    | integer => simp
    | big => simp
    | swap _ ih =>
      rcases ih with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ <;> simp
  · rintro (⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩ | ⟨rfl, rfl, rfl⟩)
    · exact .same
    · exact .integer
    · exact .swap .integer
    · exact .big
    · exact .swap .big

/-- `v` is `q` as the leaf `l` holds it. -/
def Settled (l : Leaf) (q v : Rat) : Prop := if l = .float then Nearest q v else v = q

@[aontu] theorem settled_float {q v} (h : Small q) : Settled .float q v ↔ v = q := by
  simp [Settled, nearest_self h]
@[aontu] theorem settled_integer {q v} : Settled .integer q v ↔ v = q := by simp [Settled]
@[aontu] theorem settled_biginteger {q v} : Settled .biginteger q v ↔ v = q := by simp [Settled]
@[aontu] theorem settled_bigdecimal {q v} : Settled .bigdecimal q v ↔ v = q := by simp [Settled]

/-- The exact answers of the six functions. -/
@[aontu] def ExactOf (l : Leaf) : Fn → Rat → Rat → Rat → Prop
  | .add, x, y, q => q = x + y
  | .sub, x, y, q => q = x - y
  | .mul, x, y, q => q = x * y
  | .div, x, y, q => ¬ y = 0 ∧ ((l = .float ∧ q = x / y) ∨
      ((l = .integer ∨ l = .biginteger) ∧ q = (dropped (x / y) : Int)))
  | .rem, x, y, q => ¬ y = 0 ∧ ¬ l = .bigdecimal ∧ q = x - y * (dropped (x / y) : Int)
  | .mod, x, y, q => ¬ y = 0 ∧ ¬ l = .bigdecimal ∧ q = x - y * ((x / y).floor : Int)
  | _, _, _, _ => False

theorem exact {l h x y q} : Exact l h x y q ↔ ExactOf l h x y q := by
  constructor
  · intro e
    cases e with
    | ring m =>
      simp only [List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at m
      rcases m with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;> rfl
    | div n => exact ⟨n, .inl ⟨rfl, rfl⟩⟩
    | divWhole a n t => exact ⟨n, .inr ⟨a, by rw [truncates.1 t]⟩⟩
    | rem a n t => exact ⟨n, a, by rw [truncates.1 t]⟩
    | mod a n t => exact ⟨n, a, by rw [rounds_down.1 t]⟩
  · intro e
    unfold ExactOf at e
    split at e
    · subst e; exact .ring (by simp)
    · subst e; exact .ring (by simp)
    · subst e; exact .ring (by simp)
    · obtain ⟨n, ⟨rfl, rfl⟩ | ⟨a, rfl⟩⟩ := e
      · exact .div n
      · exact .divWhole a n (truncates.2 rfl)
    · obtain ⟨n, a, rfl⟩ := e; exact .rem a n (truncates.2 rfl)
    · obtain ⟨n, a, rfl⟩ := e; exact .mod a n (rounds_down.2 rfl)
    · exact e.elim

section
variable {M : Setting} {E : Env} {f : String} {r : Place} {g : List (List Part)} {H : Host} {ws : List Alt}

/-- What two numbers compute to, one step after another: the leaf, the exact answer, and that answer
as the leaf holds it. -/
theorem computes {h x y z} : Computes h x y z ↔ ∃ l, Also (Leaf.Mixes x.leaf y.leaf l)
    (∃ q, Also (ExactOf l h x.val y.val q) (∃ v, Also (Settled l q v)
      (Also (l.Holds v) (z = ⟨l, v⟩)))) := by
  constructor
  · rintro ⟨a, b, q, c, d⟩; exact ⟨_, a, q, exact.1 c, z.val, d, b, rfl⟩
  · rintro ⟨l, a, q, c, v, d, b, rfl⟩; exact ⟨a, b, q, exact.2 c, d⟩

/-- The functions this module speaks of. -/
def Fn.numeric : List Fn := [.add, .sub, .mul, .div, .rem, .mod, .plus, .upper, .lower]

/-- A call on scalars stands for its answer, and reads as nothing where it has none. -/
theorem alts_call {h ds} (k : Data.Ready M.host ds) (m : h ∈ Fn.numeric)
    (n : h = .plus → ∀ d, d ∈ ds → Kind.number.Holds d) :
    Means M (.alts E [.term f r g (.call h (ds.map .lit))] ws) ↔
      (∃ d, h.Answers M.host ds d ∧ Means M (.alts E [.term f r g (.lit d)] ws)) ∨
      ((∀ d, ¬ h.Answers M.host ds d) ∧ ws = []) := by
  have back {a} (e : Args M (Means M) E f r g (ds.map .lit) a) := (args_scalars k).1 e
  constructor
  · intro t
    generalize e : ds.map Val.lit = as at t
    cases together t with
    | meet e => cases e
    | or e => cases e
    | clear e => cases e
    | plain p =>
      simp only [Fn.numeric, List.mem_cons, List.not_mem_nil, or_false] at m
      rcases m with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
        simp [Part.Plain, Fn.checks] at p
    | call q => cases q with
      | value _ _ a b c =>
        subst e; cases back a
        generalize e : ds.map Given.value = gs at b
        cases b with | answers b => cases value_injective e; exact .inl ⟨_, b, c⟩
      | valueless _ a b c =>
        subst e; cases back a
        generalize e : ds.map Given.value = gs at b
        cases b with
        | answers => simp at c
        | refused b => cases value_injective e; exact .inr ⟨b, by simpa using c⟩
        | noSum p _ a b => cases value_injective e; exact (b (n p _ a)).elim
        | broken a => subst e; simp at a
        | absent _ a => subst e; simp at a
        | valueless _ _ a => subst e; simp at a
        | waits _ _ a b => subst e; obtain ⟨d, _, rfl⟩ := List.mem_map.1 a; exact (b d rfl).elim
      | component c =>
        simp only [Fn.numeric, List.mem_cons, List.not_mem_nil, or_false] at m
        rcases m with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
          simp [Fn.isComponent] at c
      | kind => simp [Fn.numeric] at m
    | container q | preference q | reference q | «seal» q | mark q | generator q =>
      cases q <;> first
        | (simp [Fn.numeric] at m; done)
        | (simp only [Fn.numeric, List.mem_cons, List.not_mem_nil, or_false] at m
           rcases m with m | m | m | m | m | m | m | m | m <;> subst m <;> simp_all [Fn.Needs]; done)
  · have on : h.OnValues (ds.map .lit) := by
      simp only [Fn.numeric, List.mem_cons, List.not_mem_nil, or_false] at m
      rcases m with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
        exact .inr (by simp)
    rintro (⟨d, a, b⟩ | ⟨a, rfl⟩)
    · refine .call (.value on ?_ ((args_scalars k).2 rfl) (.answers a) b)
      simp only [Fn.numeric, List.mem_cons, List.not_mem_nil, or_false] at m
      rcases m with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> simp [Fn.isComponent]
    · exact .call (.valueless on ((args_scalars k).2 rfl) (.refused a n) (by simp))

/-- What a call that computes with two numbers reads as, in the words the search reads. -/
@[aontu] def Reckons (f : String) (r : Place) (g : List (List Part)) (h : Fn) (x y : Number)
    (ws : List Alt) : Prop :=
  (∃ l, Also (Leaf.Mixes x.leaf y.leaf l) (∃ q, Also (ExactOf l h x.val y.val q)
    (∃ v, Also (Settled l q v) (Also (l.Holds v) (ws = [.of (.term f r g (.lit (.num ⟨l, v⟩)))]))))) ∨
  (∀ l, When (Leaf.Mixes x.leaf y.leaf l) (∀ q, When (ExactOf l h x.val y.val q)
    (∀ v, When (Settled l q v) (¬ l.Holds v)))) ∧ ws = []

/-- The call `h` answers what the function `h'` computes of two numbers. -/
theorem reckons {h h' x y} (k : Data.Ready M.host [.num x, .num y]) (m : h ∈ Fn.numeric)
    (a : ∀ d, h.Answers M.host [.num x, .num y] d ↔ ∃ z, Computes h' x y z ∧ d = .num z) :
    Means M (.alts E [.term f r g (.call h [.lit (.num x), .lit (.num y)])] ws) ↔
      Reckons f r g h' x y ws := by
  refine (alts_call (ds := [.num x, .num y]) k m (by simp [Kind.Holds])).trans ?_
  simp only [a, computes, Reckons, Also, When]
  constructor
  · rintro (⟨_, ⟨_, ⟨l, b, q, c, v, d, e, rfl⟩, rfl⟩, w⟩ | ⟨n, rfl⟩)
    · exact .inl ⟨l, b, q, c, v, d, e, alts_num.1 w⟩
    · exact .inr ⟨fun l b q c v d e => n _ ⟨_, ⟨l, b, q, c, v, d, e, rfl⟩, rfl⟩, rfl⟩
  · rintro (⟨l, b, q, c, v, d, e, rfl⟩ | ⟨n, rfl⟩)
    · exact .inl ⟨_, ⟨_, ⟨l, b, q, c, v, d, e, rfl⟩, rfl⟩, alts_num.2 rfl⟩
    · exact .inr ⟨by rintro _ ⟨_, ⟨l, b, q, c, v, d, e, rfl⟩, rfl⟩; exact n l b q c v d e, rfl⟩

/-- Of two numbers, a function that computes answers what it computes. -/
theorem answers_two {h x y d} (m : h ∈ [Fn.add, .sub, .mul, .div, .rem, .mod]) :
    h.Answers H [.num x, .num y] d ↔ ∃ z, Computes h x y z ∧ d = .num z := by
  simp only [List.mem_cons, List.not_mem_nil, or_false] at m
  constructor
  · intro a
    rcases m with rfl | rfl | rfl | rfl | rfl | rfl <;> cases a with
      | default a => cases a <;> simp_all
      | arith a => exact ⟨_, a, rfl⟩
      | cited a => simp [Fn.isCited] at a
  · rintro ⟨_, a, rfl⟩; exact .arith a

theorem answers_plus {x y d} :
    Fn.plus.Answers H [.num x, .num y] d ↔ ∃ z, Computes .add x y z ∧ d = .num z := by
  constructor
  · intro a
    cases a with
    | default a => cases a <;> simp_all
    | arith a => obtain ⟨_, _, _, a, _⟩ := a; exact (exact.1 a).elim
    | plus a => exact ⟨_, a, rfl⟩
    | plusText a =>
      rcases a with (⟨_, a⟩ | ⟨_, _, a⟩) | (⟨_, a⟩ | ⟨_, _, a⟩) <;> cases a
    | cited a => simp [Fn.isCited] at a
  · rintro ⟨_, a, rfl⟩; exact .plus a

variable {x y : Number} (k : Data.Ready M.host [.num x, .num y])
include k
@[aontu] theorem alts_add : Means M (.alts E [.term f r g (.call .add [.lit (.num x), .lit (.num y)])] ws) ↔
    Reckons f r g .add x y ws := reckons k (by decide) fun _ => answers_two (by decide)
@[aontu] theorem alts_sub : Means M (.alts E [.term f r g (.call .sub [.lit (.num x), .lit (.num y)])] ws) ↔
    Reckons f r g .sub x y ws := reckons k (by decide) fun _ => answers_two (by decide)
@[aontu] theorem alts_mul : Means M (.alts E [.term f r g (.call .mul [.lit (.num x), .lit (.num y)])] ws) ↔
    Reckons f r g .mul x y ws := reckons k (by decide) fun _ => answers_two (by decide)
@[aontu] theorem alts_div : Means M (.alts E [.term f r g (.call .div [.lit (.num x), .lit (.num y)])] ws) ↔
    Reckons f r g .div x y ws := reckons k (by decide) fun _ => answers_two (by decide)
@[aontu] theorem alts_rem : Means M (.alts E [.term f r g (.call .rem [.lit (.num x), .lit (.num y)])] ws) ↔
    Reckons f r g .rem x y ws := reckons k (by decide) fun _ => answers_two (by decide)
@[aontu] theorem alts_mod : Means M (.alts E [.term f r g (.call .mod [.lit (.num x), .lit (.num y)])] ws) ↔
    Reckons f r g .mod x y ws := reckons k (by decide) fun _ => answers_two (by decide)
@[aontu] theorem alts_plus : Means M (.alts E [.term f r g (.call .plus [.lit (.num x), .lit (.num y)])] ws) ↔
    Reckons f r g .add x y ws := reckons k (by decide) fun _ => answers_plus
omit k

/-- `upper` of a number rounds it up. -/
@[aontu] theorem alts_upper (k : Data.Ready M.host [.num x]) :
    Means M (.alts E [.term f r g (.call .upper [.lit (.num x)])] ws) ↔
      ws = [.of (.term f r g (.lit (.num ⟨x.leaf, ((-(-x.val).floor : Int) : Rat)⟩)))] := by
  have a {d} : Fn.upper.Answers M.host [.num x] d ↔
      d = .num ⟨x.leaf, ((-(-x.val).floor : Int) : Rat)⟩ := by
    constructor
    · intro a
      cases a with
      | default a => cases a
      | extreme a => simp at a
      | ceiling a => rw [rounds_down.1 a, Rat.intCast_neg]
      | cited a => simp [Fn.isCited] at a
    · rintro rfl; rw [Rat.intCast_neg]; exact .ceiling (rounds_down.2 rfl)
  refine (alts_call (ds := [.num x]) k (by decide) (by simp)).trans ?_
  simp [a, alts_num]

/-- `lower` of a number rounds it down. -/
@[aontu] theorem alts_lower (k : Data.Ready M.host [.num x]) :
    Means M (.alts E [.term f r g (.call .lower [.lit (.num x)])] ws) ↔
      ws = [.of (.term f r g (.lit (.num ⟨x.leaf, (x.val.floor : Rat)⟩)))] := by
  have a {d} : Fn.lower.Answers M.host [.num x] d ↔ d = .num ⟨x.leaf, (x.val.floor : Rat)⟩ := by
    constructor
    · intro a
      cases a with
      | default a => cases a
      | extreme a => simp at a
      | floor a => rw [rounds_down.1 a]
      | cited a => simp [Fn.isCited] at a
    · rintro rfl; exact .floor (rounds_down.2 rfl)
  refine (alts_call (ds := [.num x]) k (by decide) (by simp)).trans ?_
  simp [a, alts_num]

end

end Aontu
