import Conformance.Simp
import Aontu.Atom

/-!
# Facts about data

Which data are well formed, which are one value, and which have a member at a key, in the form the
search rewrites by. Nothing here speaks of terms.
-/

namespace Aontu

variable {H : Host}

/-! ## Members -/

@[aontu] theorem member_map {fs k x} : (Data.map fs).Member k x ↔ (k, x) ∈ fs :=
  ⟨fun | .map h => h, .map⟩
@[aontu] theorem member_list {xs k x} : (Data.list xs).Member k x ↔
    ∃ i : Nat, k = toString i ∧ xs[i]? = some x :=
  ⟨fun | .list h => ⟨_, rfl, h⟩, fun ⟨_, e, h⟩ => e ▸ .list h⟩
@[aontu] theorem member_num {n k x} : ¬ (Data.num n).Member k x := nofun
@[aontu] theorem member_str {n k x} : ¬ (Data.str n).Member k x := nofun
@[aontu] theorem member_bool {n k x} : ¬ (Data.bool n).Member k x := nofun
@[aontu] theorem member_null {k x} : ¬ Data.null.Member k x := nofun
@[aontu] theorem member_addr {n k x} : ¬ (Data.addr n).Member k x := nofun
@[aontu] theorem member_typed {t n k x} : ¬ (Data.typed t n).Member k x := nofun

/-! ## One value -/

@[aontu] theorem same_num {x j} : (Data.num x).Same j ↔ j = .num x :=
  ⟨fun | .num => rfl, fun e => e ▸ .num⟩
@[aontu] theorem same_str {x j} : (Data.str x).Same j ↔ j = .str x :=
  ⟨fun | .str => rfl, fun e => e ▸ .str⟩
@[aontu] theorem same_bool {x j} : (Data.bool x).Same j ↔ j = .bool x :=
  ⟨fun | .bool => rfl, fun e => e ▸ .bool⟩
@[aontu] theorem same_null {j} : Data.null.Same j ↔ j = .null :=
  ⟨fun | .null => rfl, fun e => e ▸ .null⟩
@[aontu] theorem same_typed {t x j} : (Data.typed t x).Same j ↔ j = .typed t x :=
  ⟨fun | .typed => rfl, fun e => e ▸ .typed⟩

/-- What a literal scalar holds of. An address holds of more, so it is not here. -/
@[aontu] theorem is_num {x j} : (Atom.is (.num x)).Holds H j ↔ j = .num x := same_num
@[aontu] theorem is_str {x j} : (Atom.is (.str x)).Holds H j ↔ j = .str x := same_str
@[aontu] theorem is_bool {x j} : (Atom.is (.bool x)).Holds H j ↔ j = .bool x := same_bool
@[aontu] theorem is_null {j} : (Atom.is .null).Holds H j ↔ j = .null := same_null
@[aontu] theorem is_typed {t x j} : (Atom.is (.typed t x)).Holds H j ↔ j = .typed t x := same_typed

/-! ## Order -/

@[aontu] theorem atMost_num {x y} : AtMost H (.num x) (.num y) ↔ x.val ≤ y.val := by
  constructor
  · intro h
    cases h with
    | num h => exact h
    | text a => cases a
  · exact .num

/-! ## Well-formed data -/

@[aontu] theorem wf_num {x} : (Data.num x).WellFormed H ↔ x.leaf.Holds x.val :=
  ⟨fun | .num h => h, .num⟩
@[aontu] theorem wf_str {x} : (Data.str x).WellFormed H := .str
@[aontu] theorem wf_bool {x} : (Data.bool x).WellFormed H := .bool
@[aontu] theorem wf_null : Data.null.WellFormed H := .null
@[aontu] theorem wf_addr {x} : (Data.addr x).WellFormed H := .addr
@[aontu] theorem wf_map {fs} : (Data.map fs).WellFormed H ↔
    (fs.map (·.1)).Nodup ∧ OnAll fs (fun f => f.2.WellFormed H) :=
  ⟨fun | .map a b => ⟨a, fun _ h => b _ _ h⟩, fun ⟨a, b⟩ => .map a fun _ _ h => b _ h⟩
@[aontu] theorem wf_list {xs} : (Data.list xs).WellFormed H ↔
    OnAll xs (fun x => x.WellFormed H) :=
  ⟨fun | .list a => a, .list⟩

@[aontu] theorem forall_shape {β} {f : β → Data} {Q : β → Prop} {P : Data → Prop} :
    (∀ j, (∀ b, j = f b → ¬ Q b) ∨ P j) ↔ ∀ b, ¬ Q b ∨ P (f b) := by
  constructor
  · intro h b
    rcases h (f b) with h | h
    · exact .inl (h b rfl)
    · exact .inr h
  · intro h j
    by_cases e : ∃ b, j = f b ∧ Q b
    · obtain ⟨b, rfl, q⟩ := e; exact .inr ((h b).resolve_left (· q))
    · exact .inl fun b a q => e ⟨b, a, q⟩
@[aontu] theorem forall_shape' {β} {f : β → Data} {Q : β → Prop} {P : Data → Prop} :
    (∀ j, P j ∨ ∀ b, j = f b → ¬ Q b) ↔ ∀ b, P (f b) ∨ ¬ Q b := by
  simp only [or_comm (a := P _), forall_shape]
@[aontu] theorem forall_shape_all {β} {f : β → Data} {P : Data → Prop} :
    (∀ j, (∀ b, ¬ j = f b) ∨ P j) ↔ ∀ b, P (f b) := by
  simpa using forall_shape (f := f) (Q := fun _ => True) (P := P)
@[aontu] theorem forall_shape_all' {β} {f : β → Data} {P : Data → Prop} :
    (∀ j, P j ∨ ∀ b, ¬ j = f b) ↔ ∀ b, P (f b) := by
  simpa using forall_shape' (f := f) (Q := fun _ => True) (P := P)

theorem whole_eq {q : Rat} (h : q.den = 1) : q = (q.num : Rat) := by
  apply Rat.ext <;> simp [h]

theorem double_whole {q : Rat} (h : q.den = 1) (a : -2^53 < q.num) (b : q.num < 2^53) : IsDouble q :=
  ⟨q.num, 0, a, b, by decide, by decide, by simpa using whole_eq h⟩

/-- A whole number of at most 53 bits is an integer. -/
@[aontu] theorem holds_integer {q : Rat} (h : q.den = 1 ∧ -2^53 < q.num ∧ q.num < 2^53) :
    Leaf.integer.Holds q :=
  ⟨double_whole h.1 h.2.1 h.2.2, q.num, whole_eq h.1, by omega, by omega⟩

/-- A fraction of small terms, whose denominator is a power of two, is a float. -/
theorem holds_float {q : Rat} (m : Int) (e : Nat) (h : q * 2 ^ e = m) (a : -2^53 < m) (b : m < 2^53)
    (c : e ≤ 1074) : Leaf.float.Holds q := by
  refine ⟨m, -(e : Int), a, b, by omega, by omega, ?_⟩
  rw [← h, Rat.mul_assoc, Rat.zpow_neg, Rat.zpow_natCast, Rat.mul_inv_cancel, Rat.mul_one]
  exact Rat.ne_of_gt (Rat.pow_pos (by decide))

@[aontu] theorem holds_biginteger {q : Rat} (h : q.den = 1) : Leaf.biginteger.Holds q :=
  ⟨q.num, whole_eq h⟩

end Aontu
