import Conformance.Generation

/-!
# Defaults and parent types, read backwards

The rules of `*x` and of `super`, for scalars and kinds. The parents of containers, of constraints and
of parts that wait are not here yet.
-/

namespace Aontu

variable {M : Setting} {E : Env} {f : String} {r : Place} {g : List (List Part)}

/-! ## The parent of a part -/

theorem lifts_scalar {w d q} (plain : (Part.term f r g (.lit d)).Plain) :
    Part.Lifts M (Means M) E w (.term f r g (.lit d)) q ↔ ∃ v, d.Parent v ∧ q = .term f r g v := by
  constructor
  · intro h
    cases h with
    | scalar h => exact ⟨_, h, rfl⟩
    | same h => rcases h with h | h <;> cases h
    | «seal» h => simp [Part.isBare] at h
    | waits h => exact (h plain).elim
  · rintro ⟨v, h, rfl⟩; exact .scalar h

@[aontu] theorem lifts_num {w x q} : Part.Lifts M (Means M) E w (.term f r g (.lit (.num x))) q ↔
    q = .term f r g (.kind (.leaf x.leaf)) := by
  simp [lifts_scalar (d := .num x) trivial, Data.Parent]
@[aontu] theorem lifts_str {w x q} : Part.Lifts M (Means M) E w (.term f r g (.lit (.str x))) q ↔
    q = .term f r g (.kind (if x = "" then .anyString else .string)) := by
  simp [lifts_scalar (d := .str x) trivial, Data.Parent]
@[aontu] theorem lifts_bool {w x q} : Part.Lifts M (Means M) E w (.term f r g (.lit (.bool x))) q ↔
    q = .term f r g (.kind .boolean) := by
  simp [lifts_scalar (d := .bool x) trivial, Data.Parent]
@[aontu] theorem lifts_null {w q} : Part.Lifts M (Means M) E w (.term f r g (.lit .null)) q ↔
    q = .term f r g (.lit .null) := by
  simp [lifts_scalar (d := .null) trivial, Data.Parent]
@[aontu] theorem lifts_addr {w x q} : Part.Lifts M (Means M) E w (.term f r g (.lit (.addr x))) q ↔
    q = .term f r g (.kind .path) := by
  simp [lifts_scalar (d := .addr x) trivial, Data.Parent]

@[aontu] theorem lifts_leaf {w l q} : Part.Lifts M (Means M) E w (.term f r g (.kind (.leaf l))) q ↔
    (¬ w.Constrained ∧ q = .term f r g (.kind .number)) ∨
      (w.Constrained ∧ q = .term f r g (.kind (.leaf l))) := by
  constructor
  · intro h
    cases h with
    | leaf h => exact .inl ⟨h, rfl⟩
    | constrained h => exact .inr ⟨h, rfl⟩
    | kind h => exact (h l rfl).elim
    | same h => rcases h with h | h <;> cases h
    | «seal» h => simp [Part.isBare] at h
    | waits h => exact (h trivial).elim
  · rintro (⟨h, rfl⟩ | ⟨h, rfl⟩)
    · exact .leaf h
    · exact .constrained h

theorem lifts_kind {w k q} (n : ∀ l, k ≠ .leaf l) :
    Part.Lifts M (Means M) E w (.term f r g (.kind k)) q ↔ q = .term f r g .any := by
  constructor
  · intro h
    cases h with
    | leaf => exact (n _ rfl).elim
    | constrained => exact (n _ rfl).elim
    | kind => rfl
    | same h => rcases h with h | h <;> cases h
    | «seal» h => simp [Part.isBare] at h
    | waits h => exact (h trivial).elim
  · rintro rfl; exact .kind n

@[aontu] theorem lifts_number {w q} : Part.Lifts M (Means M) E w (.term f r g (.kind .number)) q ↔
    q = .term f r g .any := lifts_kind nofun
@[aontu] theorem lifts_string {w q} : Part.Lifts M (Means M) E w (.term f r g (.kind .string)) q ↔
    q = .term f r g .any := lifts_kind nofun
@[aontu] theorem lifts_boolean {w q} : Part.Lifts M (Means M) E w (.term f r g (.kind .boolean)) q ↔
    q = .term f r g .any := lifts_kind nofun

@[aontu] theorem lifts_any {w q} : Part.Lifts M (Means M) E w (.term f r g .any) q ↔
    q = .term f r g .any := by
  constructor
  · intro h
    cases h with
    | same => rfl
    | «seal» h => simp [Part.isBare] at h
    | waits h => exact (h trivial).elim
  · rintro rfl; exact .same (.inl rfl)

/-! ## The parent of an alternative -/

/-- `qs` are the parents of the parts `ps` of `w`, one by one. -/
@[aontu] def LiftsParts (M : Setting) (E : Env) (w : Alt) : List Part → List Part → Prop
  | [], qs => qs = []
  | p :: ps, qs => ∃ q rest, Part.Lifts M (Means M) E w p q ∧ LiftsParts M E w ps rest ∧ qs = q :: rest

theorem lifts_parts {w : Alt} {ps qs} : LiftsParts M E w ps qs ↔ qs.length = ps.length ∧
    ∀ (i : Nat) p q, ps[i]? = some p → qs[i]? = some q → Part.Lifts M (Means M) E w p q := by
  induction ps generalizing qs with
  | nil => simp [LiftsParts, List.length_eq_zero_iff]
  | cons p ps ih =>
    constructor
    · rintro ⟨q, rest, h, k, rfl⟩
      obtain ⟨len, all⟩ := ih.1 k
      refine ⟨by simp [len], ?_⟩
      rintro (_ | i) a b ha hb
      · cases ha; cases hb; exact h
      · exact all i a b ha hb
    · rintro ⟨len, all⟩
      cases qs with
      | nil => simp at len
      | cons q rest => exact ⟨q, rest, all 0 _ _ rfl rfl,
          ih.2 ⟨by simpa using len, fun i a b ha hb => all (i + 1) a b ha hb⟩, rfl⟩

@[aontu] theorem alt_lifts {w v : Alt} : Alt.Lifts M (Means M) E w v ↔
    ∃ qs, LiftsParts M E w w.parts qs ∧ v = { parts := qs } := by
  simp only [lifts_parts]
  constructor
  · rintro ⟨a, b⟩; exact ⟨_, ⟨a, b⟩, rfl⟩
  · rintro ⟨_, ⟨a, b⟩, rfl⟩; exact .parts a b

/-- `vs` are the parents of the alternatives `us`, one by one. -/
@[aontu] def LiftsAlts (M : Setting) (E : Env) : List Alt → List Alt → Prop
  | [], vs => vs = []
  | u :: us, vs => ∃ v rest, Alt.Lifts M (Means M) E u v ∧ LiftsAlts M E us rest ∧ vs = v :: rest

theorem lifts_alts {us vs} : LiftsAlts M E us vs ↔ vs.length = us.length ∧
    ∀ (i : Nat) u v, us[i]? = some u → vs[i]? = some v → Alt.Lifts M (Means M) E u v := by
  induction us generalizing vs with
  | nil => simp [LiftsAlts, List.length_eq_zero_iff]
  | cons u us ih =>
    constructor
    · rintro ⟨v, rest, h, k, rfl⟩
      obtain ⟨len, all⟩ := ih.1 k
      refine ⟨by simp [len], ?_⟩
      rintro (_ | i) a b ha hb
      · cases ha; cases hb; exact h
      · exact all i a b ha hb
    · rintro ⟨len, all⟩
      cases vs with
      | nil => simp at len
      | cons v rest => exact ⟨v, rest, all 0 _ _ rfl rfl,
          ih.2 ⟨by simpa using len, fun i a b ha hb => all (i + 1) a b ha hb⟩, rfl⟩

/-! ## The terms -/

@[aontu] theorem alts_parent {p ws} : Means M (.alts E [.super p] ws) ↔
    ∃ us, Also (Means M (.alts E [p] us)) (LiftsAlts M E (us.filter (!·.lifted)) ws) := by
  simp only [lifts_alts, Also]
  constructor
  · intro h
    cases together h with
    | preference r => cases r with | parent a b c => exact ⟨_, a, b, c⟩
    | plain e => cases e
    | or e | meet e | clear e => cases e
    | container r | reference r | «seal» r | mark r | call r | generator r => cases r
  · rintro ⟨us, a, b, c⟩; exact .preference (.parent a b c)

@[aontu] theorem alts_super {x ws} : Means M (.alts E [.term f r g (.call .super [x])] ws) ↔
    Means M (.alts E [.super (.term f r g x)] ws) := by
  constructor
  · intro h
    cases together h with
    | preference r => cases r with | super a => exact a
    | plain e => simp [Part.Plain, Fn.checks] at e
    | or e | meet e | clear e => cases e
    | container r | reference r | «seal» r | mark r | call r | generator r =>
      cases r <;> simp_all [Fn.OnValues, Fn.isComponent, Fn.isCited, Fn.Needs]
  · intro h; exact .preference (.super h)

@[aontu] theorem alts_pref {n x ws} : Means M (.alts E [.term f r g (.pref n x)] ws) ↔
    ∃ us, Also (Means M (.alts E [.clear .whole (.term f r g x)] us))
      (∃ vs, Also (Means M (.alts E [.super (.clear .whole (.term f r g x))] vs))
        (ws = (us.filter (!·.lifted)).map (Alt.ranked n (.term f r g x)) ++ vs.map Alt.lift)) := by
  simp only [Also]
  constructor
  · intro h
    cases together h with
    | preference r => cases r with | pref a b => exact ⟨_, a, _, b, rfl⟩
    | plain e => cases e
    | or e | meet e | clear e => cases e
    | container r | reference r | «seal» r | mark r | call r | generator r => cases r
  · rintro ⟨us, a, vs, b, rfl⟩; exact .preference (.pref a b)

attribute [aontu] Alt.Constrained

end Aontu
