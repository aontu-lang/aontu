import Conformance.Claim
import Conformance.Preference
import Conformance.Data

/-!
# The search

`aontu` rewrites a claim by the simp set of that name: the rules read backwards (`Inversion.lean`,
`Generation.lean`), the facts about data (`Data.lean`), and the definitions below, which say what
stands where. It works a derivation out from the claim and knows nothing of what a document means:
where it fails the row is proved by hand or left out.
-/

namespace Aontu

attribute [aontu]
  -- What stands where.
  Setting.root Setting.written Setting.standing Env.place Alt.declared Part.declared Alt.templates
  Part.template Part.sealAt Alt.Declares Alt.Requires LeftOut Alt.Marked Alt.Absent
  Unmet
  -- What alternatives come to.
  Alt.meets Alt.meet Alt.of Alt.unit Alt.settled Alt.ranked Alt.lift Alt.cleared Part.isBare Part.isSeal
  Part.inside Clear.spread ReadsArms Alt.keys Part.keys
  -- What a kind holds of.
  Kind.Holds Atom.Holds

@[aontu] theorem operand_meet {a b u} : (Val.meet a b).Operand u ↔
    u = .meet a b ∨ a.Operand u ∨ b.Operand u := by
  constructor
  · intro h
    cases h with
    | here => exact .inl rfl
    | left h => exact .inr (.inl h)
    | right h => exact .inr (.inr h)
  · rintro (rfl | h | h)
    · exact .here
    · exact .left h
    · exact .right h
@[aontu] theorem operand_lit {d u} : Val.Operand (.lit d) u ↔ u = (.lit d) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_kind {k u} : Val.Operand (.kind k) u ↔ u = (.kind k) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_any {u} : Val.Operand .any u ↔ u = .any :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_nil {u} : Val.Operand .nil u ↔ u = .nil :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_map {fs sp u} : Val.Operand (.map fs sp) u ↔ u = (.map fs sp) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_list {xs sp w u} : Val.Operand (.list xs sp w) u ↔ u = (.list xs sp w) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_or {as u} : Val.Operand (.or as) u ↔ u = (.or as) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_pref {n v u} : Val.Operand (.pref n v) u ↔ u = (.pref n v) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_name {n u} : Val.Operand (.name n) u ↔ u = (.name n) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_var {n u} : Val.Operand (.var n) u ↔ u = (.var n) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_path {p u} : Val.Operand (.path p) u ↔ u = (.path p) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_load {t u} : Val.Operand (.load t) u ↔ u = (.load t) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩
@[aontu] theorem operand_call {f as u} : Val.Operand (.call f as) u ↔ u = (.call f as) :=
  ⟨fun | .here => rfl, fun h => h ▸ .here⟩

attribute [aontu] Val.SealClash

@[aontu] theorem nils_iff {M E w} : Setting.Nils M E w ↔
    (∃ f r g, .term f r g .nil ∈ w.parts) ∨ OnSome w.keys fun k => Also (w.Requires k)
      (∃ u, Means M (.alts (⟨w, k⟩ :: E) (M.standing E w k) [u]) ∧ M.Nils (⟨w, k⟩ :: E) u.settled) := by
  constructor
  · intro h
    cases h with
    | here h => exact .inl ⟨_, _, _, h⟩
    | member a b c => exact .inr ⟨_, mem_keys a.declares, a, _, b, c⟩
  · rintro (⟨_, _, _, h⟩ | ⟨k, _, a, u, b, c⟩)
    · exact .here h
    · exact .member a b c

/-- The part is a map, or is a list, or is the literal `d`. -/
@[aontu] def Part.IsMap : Part → Prop
  | .map _ _ => True
  | _ => False
@[aontu] def Part.IsList : Part → Prop
  | .list _ _ _ => True
  | _ => False
@[aontu] def Part.IsLit (d : Data) : Part → Prop
  | .term _ _ _ (.lit x) => x = d
  | _ => False

@[aontu] theorem hasMap_iff {w : Alt} : w.HasMap ↔ OnSome w.parts Part.IsMap := by
  constructor
  · rintro ⟨_, _, h⟩; exact ⟨_, h, trivial⟩
  · rintro ⟨p, h, k⟩; cases p <;> first | exact k.elim | exact ⟨_, _, h⟩
@[aontu] theorem hasList_iff {w : Alt} : w.HasList ↔ OnSome w.parts Part.IsList := by
  constructor
  · rintro ⟨_, _, _, h⟩; exact ⟨_, h, trivial⟩
  · rintro ⟨p, h, k⟩; cases p <;> first | exact k.elim | exact ⟨_, _, _, h⟩
/-- The declaration is a `nil`. -/
@[aontu] def ForbidsIt : Bool × Part → Prop
  | (_, .term _ _ _ .nil) => True
  | _ => False
@[aontu] theorem forbids_iff {w : Alt} {k} : w.Forbids k ↔ OnSome (w.declared k) ForbidsIt := by
  constructor
  · rintro ⟨_, _, _, _, h⟩; exact ⟨_, h, trivial⟩
  · rintro ⟨p, h, k⟩
    unfold ForbidsIt at k
    split at k
    · exact ⟨_, _, _, _, h⟩
    · exact k.elim
@[aontu] theorem hasLit_iff {w : Alt} {d} : w.HasLit d ↔ OnSome w.parts (Part.IsLit d) := by
  constructor
  · rintro ⟨_, _, _, h⟩; exact ⟨_, h, rfl⟩
  · rintro ⟨p, h, k⟩
    unfold Part.IsLit at k
    split at k
    · subst k; exact ⟨_, _, _, h⟩
    · exact k.elim

/-- Rewrite a claim, and what it comes to, by the simp set `aontu` and what is assumed of the host. -/
macro "aontu" : tactic => `(tactic| simp [aontu, *])

/-- Search for a derivation: take a claim apart, use the rule that says what is enough for a place to
stand or to come to a value, and rewrite what that asks. Of two ways, the first that ends is taken. -/
syntax "search" : tactic

macro_rules
  | `(tactic| search) => `(tactic| first
    | exact trivial
    | (refine And.intro ?_ ?_ <;> search)
    | (refine Or.inl ?_; search; done)
    | (refine Or.inr ?_; search; done)
    | (refine stand _ ?_ ?_ ?_ ?_ ?_ <;> aontu <;> search)
    | (refine broken_by ?_ <;> aontu <;> search)
    | (refine unfilled_by ?_ ?_ ?_ ?_ <;> aontu <;> search)
    | (refine gives_by ?_ ?_ <;> aontu <;> search))

theorem all_nil {α} {P : α → Prop} : ∀ x, x ∈ ([] : List α) → P x := nofun
theorem all_cons {α a} {as : List α} {P : α → Prop} (h : P a) (k : ∀ x, x ∈ as → P x) :
    ∀ x, x ∈ a :: as → P x := by simpa using ⟨h, k⟩
theorem all_some {α a} {P : α → Prop} (h : P a) : ∀ x, some a = some x → P x := by simpa using h

theorem all_none {α} {P : α → Prop} : ∀ x, none = some x → P x := nofun

/-- The document is written plainly. -/
macro "plain" : tactic => `(tactic| (
  refine And.intro ?_ ?_
  repeat' first
    | exact all_nil
    | exact all_none
    | refine all_cons ?_ ?_
    | refine all_some ?_
    | exact ⟨by decide, by decide, by decide, by
        first
          | exact rfl
          | exact Nat.le_of_ble_eq_true rfl
          | exact ⟨Nat.le_of_ble_eq_true rfl, Nat.le_of_ble_eq_true rfl⟩⟩
    | exact .hole (by decide) (Nat.le_of_ble_eq_true rfl)
    | constructor))

/-- Prove that data passes a schema with no name declared. `standing x, y` gives data that the schema
alone, and the two together, do not refuse, with a member for each key that is declared; the search
does not look for it. -/
macro "row_valid" z:term:max "standing " x:term:max y:term:max : tactic => `(tactic| (
  refine vet_valid_root ?_ $x $y ?_ ?_ ?_ ?_ ?_ (z := $z)
  · plain
  · search
  · search
  · aontu
  · first
    | exact .inl rfl
    | (refine .inr ?_; search)
  · first
    | exact .inl rfl
    | exact .inr (.inl rfl)
    | (refine .inr (.inr ?_); aontu)))

/-- Prove that data does not pass: beside it the schema is broken. -/
macro "row_rejected" : tactic => `(tactic| (
  refine rejects ?_ (.inl (refuses ?_))
  · plain
  · search))

/-- Prove that the verdict is `invalid`: the schema stands, and beside the data it is broken. -/
macro "row_invalid" "standing " x:term:max : tactic => `(tactic| (
  refine vet_invalid ?_ (usable_root ?_ $x ?_) (refuses ?_)
  · plain
  · plain
  · search
  · search))

/-- Prove that the verdict is `error`: the schema is broken, whatever the data. -/
macro "row_error" : tactic => `(tactic| (
  refine vet_error ?_ (unusable ?_)
  · plain
  · search))

/-- Prove that a document with no name declared outputs `d`, which is written out as the row says.
`x` is as for `row_valid`. -/
macro "row_outputs" d:term:max "standing " x:term:max : tactic => `(tactic| (
  refine outputs ?_ (usable_root ?_ $x ?_) $d ?_ ?_
  · plain
  · plain
  · search
  · search
  · repeat (first | exact rfl | constructor)))

/-- Prove that a document outputs nothing: it is broken. -/
macro "row_fails" : tactic => `(tactic| (
  refine fails ?_ (.inl (unusable ?_))
  · plain
  · search))

end Aontu
