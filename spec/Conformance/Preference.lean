import Conformance.Generation

/-!
# Defaults and parent types, read backwards

The rules of `*x`, of `super` and of `pref(x)`. The parents of the constraints that read their argument
are not here yet.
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

/-- Take apart how a part lifts. -/
local macro "lifted" : tactic => `(tactic| (
  constructor
  · intro h
    cases h with
    | waits h => exact (h trivial).elim
    | «seal» h => simp [Part.isBare] at h
    | _ => rfl
  · intro h; subst h; constructor))

@[aontu] theorem lifts_map {w fs sp q} : Part.Lifts M (Means M) E w (.map fs sp) q ↔
    q = .map (fs.map fun x => (x.1, x.2.1, .super x.2.2)) (sp.map .super) := by lifted
@[aontu] theorem lifts_list {w xs sp b q} : Part.Lifts M (Means M) E w (.list xs sp b) q ↔
    q = .list (xs.map .super) (sp.map .super) b := by lifted

@[aontu] theorem lifts_seal {w ps q} : Part.Lifts M (Means M) E w (.within ps) q ↔ q = .within ps := by
  constructor
  · intro h
    cases h with
    | «seal» => rfl
    | waits h => exact (h trivial).elim
  · rintro rfl; exact .seal (.inl ⟨_, rfl⟩)

theorem plain_check {h as} (c : h ∈ Fn.checks) : (Part.term f r g (.call h as)).Plain := by
  unfold Part.Plain
  split <;> first
    | trivial
    | (rename_i e; cases e; done)
    | (rename_i e; cases e; exact c)
    | (rename_i n e; cases e; exact (n _ _ rfl).elim)

/-- A constraint that is no bound and no exclusion lifts by what it is on. -/
@[aontu] theorem lifts_check {w h as q} (c : h ∈ Fn.checks)
    (n : h ∉ [.min, .max, .above, .beneath, .neq]) (b : h ≠ .close ∧ h ≠ .open_) :
    Part.Lifts M (Means M) E w (.term f r g (.call h as)) q ↔
      ∃ v, h.Constrains v ∧ q = .term f r g v := by
  constructor
  · intro k
    cases k with
    | check k => exact ⟨_, k, rfl⟩
    | bound a | unbound a => exact (n a).elim
    | same k => rcases k with k | k <;> cases k
    | «seal» k =>
      rcases k with ⟨_, k⟩ | k | k | k | k <;>
        first | cases k | (simp only [Part.isBare] at k; split at k <;> simp_all)
    | waits k => exact (k (plain_check c)).elim
  · rintro ⟨v, k, rfl⟩; exact .check k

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
  constructor
  · intro h
    cases together h with
    | preference r => cases r with | pref a b => exact ⟨_, a, _, b, rfl⟩
    | plain e => cases e
    | or e | meet e | clear e => cases e
    | container r | reference r | «seal» r | mark r | call r | generator r => cases r
  · rintro ⟨us, a, vs, b, rfl⟩; exact .preference (.pref a b)

/-! ## `pref(x)` -/

/-- The part is a literal. -/
@[aontu] def Part.Literal : Part → Prop
  | .term _ _ _ (.lit _) => True
  | _ => False

theorem writes {u : Alt} {p} : u.Writes p ↔ p ∈ u.parts ∧ p.Literal := by
  refine and_congr_right fun _ => ⟨by rintro ⟨_, _, _, _, rfl⟩; trivial, fun h => ?_⟩
  cases p with
  | term f r g v => cases v with
    | lit d => exact ⟨_, _, _, _, rfl⟩
    | _ => cases h
  | _ => cases h

/-- `pref` takes the alternative `u` as `v`. -/
@[aontu] def Prefs (u v : Alt) : Prop :=
  When (u.defaults = []) ((OnSome u.parts fun p => Also p.Literal (v = { u with defaults := [(1, p)] })) ∨
    Also (OnAll u.parts fun p => ¬ p.Literal) (v = { u with parts := u.parts.map Part.prefers })) ∧
  When (¬ u.defaults = []) (v = { u with defaults := u.defaults.map fun d => (d.1 + 1, d.2) })

theorem prefs {u v} : Alt.Prefers u v ↔ Prefs u v := by
  constructor
  · intro h
    cases h with
    | scalar a b =>
      exact ⟨fun _ => .inl ⟨_, (writes.1 b).1, (writes.1 b).2, rfl⟩, fun h => (h a).elim⟩
    | weaker a => exact ⟨fun h => (a h).elim, fun _ => rfl⟩
    | inside a b =>
      exact ⟨fun _ => .inr ⟨fun p hp l => b p (writes.2 ⟨hp, l⟩), rfl⟩, fun h => (h a).elim⟩
  · rintro ⟨a, b⟩
    by_cases e : u.defaults = []
    · rcases a e with ⟨p, hp, l, rfl⟩ | ⟨n, rfl⟩
      · exact .scalar e (writes.2 ⟨hp, l⟩)
      · exact .inside e fun p h => n p (writes.1 h).1 (writes.1 h).2
    · rw [b e]; exact .weaker e

/-- `pref` takes the alternatives `us` as `vs`, one by one. -/
@[aontu] def PrefsAll : List Alt → List Alt → Prop
  | [], vs => vs = []
  | u :: us, vs => ∃ v, Also (Prefs u v) (∃ rest, Also (PrefsAll us rest) (vs = v :: rest))

theorem prefs_all {us vs} : PrefsAll us vs ↔ Matched Alt.Prefers us vs := by
  induction us generalizing vs with
  | nil => cases vs <;> simp [PrefsAll, Matched]
  | cons u us ih =>
    constructor
    · rintro ⟨v, h, rest, k, rfl⟩
      obtain ⟨len, all⟩ := ih.1 k
      refine ⟨by simp [len], ?_⟩
      rintro (_ | i) a b ha hb
      · cases ha; cases hb; exact prefs.2 h
      · exact all i a b ha hb
    · rintro ⟨len, all⟩
      cases vs with
      | nil => simp at len
      | cons v rest => exact ⟨v, prefs.1 (all 0 _ _ rfl rfl), rest,
          ih.2 ⟨by simpa using len, fun i a b ha hb => all (i + 1) a b ha hb⟩, rfl⟩

/-- The alternatives `us` are one scalar that is no default. -/
@[aontu] def Lone : List Alt → Prop
  | [u] => u.defaults = [] ∧ OnSome u.parts Part.Literal
  | _ => False

theorem lone {us} : Lone us ↔ ∃ u, us = [u] ∧ u.defaults = [] ∧ ∃ p, u.Writes p := by
  constructor
  · intro h
    match us, h with
    | [u], ⟨a, p, hp, l⟩ => exact ⟨u, rfl, a, p, writes.2 ⟨hp, l⟩⟩
  · rintro ⟨u, rfl, a, p, h⟩; exact ⟨a, p, (writes.1 h).1, (writes.1 h).2⟩

@[aontu] theorem alts_prefer {x ws} : Means M (.alts E [.term f r g (.call .pref [x])] ws) ↔
    ∃ us, Also (Means M (.alts E [.term f r g x] us)) (∃ us', Also (PrefsAll us us')
      (Also (¬ Lone us) (ws = us') ∨ Also (Lone us)
        (∃ vs, Also (Means M (.alts E [.super (.term f r g x)] vs)) (ws = us' ++ vs.map Alt.lift)))) := by
  constructor
  · intro h
    cases together h with
    | preference r => cases r with
      | lone a b c d e =>
        exact ⟨_, a, _, ⟨_, prefs.1 d, [], rfl, rfl⟩, .inr ⟨lone.2 ⟨_, rfl, c, _, b⟩, _, e, rfl⟩⟩
      | each a b c =>
        refine ⟨_, a, _, prefs_all.2 c, .inl ⟨fun l => ?_, rfl⟩⟩
        obtain ⟨u, rfl, e, p, w⟩ := lone.1 l
        exact b u rfl e p w
    | plain e => simp [Part.Plain, Fn.checks] at e
    | or e | meet e | clear e => cases e
    | container r | reference r | «seal» r | mark r | call r | generator r =>
      cases r <;> simp_all [Fn.OnValues, Fn.isComponent, Fn.isCited, Fn.Needs]
  · rintro ⟨us, a, us', b, ⟨n, rfl⟩ | ⟨l, vs, c, rfl⟩⟩
    · exact .preference (.each a (fun u e d p w => n (lone.2 ⟨u, e, d, p, w⟩)) (prefs_all.1 b))
    · obtain ⟨u, rfl, d, p, w⟩ := lone.1 l
      obtain ⟨v, b, _, rfl, rfl⟩ := b
      exact .preference (.lone a w d (prefs.2 b) c)

attribute [aontu] Alt.Constrained Fn.Constrains Part.prefers Part.preferred

end Aontu
