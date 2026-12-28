import Conformance.Attr
import Lean.Elab.Tactic.Simproc

/-!
# Four words of the search

Words that keep the search from running ahead. Each is a plain connective or quantifier under another
name, for which the simplifier is told to settle the first part before it looks at the second. A claim
about a member is then not looked at until its key is known, so the search ends.
-/

namespace Aontu

/-- `p → q`, `p` first. -/
def When (p q : Prop) : Prop := p → q
/-- `p ∧ q`, `p` first. -/
def Also (p q : Prop) : Prop := p ∧ q
/-- Every member of the list has `P`, the list first. -/
def OnAll {α : Type} (xs : List α) (P : α → Prop) : Prop := ∀ x, x ∈ xs → P x
/-- Some member of the list has `P`, the list first. -/
def OnSome {α : Type} (xs : List α) (P : α → Prop) : Prop := ∃ x, x ∈ xs ∧ P x

theorem when_true {q} : When True q = q := propext ⟨fun h => h trivial, fun h _ => h⟩
theorem when_false {q} : When False q = True := eq_true False.elim
theorem also_true {q} : Also True q = q := propext ⟨(·.2), fun h => ⟨trivial, h⟩⟩
theorem also_false {q} : Also False q = False := eq_false (·.1)
theorem onAll_nil {α} {P : α → Prop} : OnAll [] P = True := eq_true nofun
theorem onAll_cons {α x} {xs : List α} {P : α → Prop} : OnAll (x :: xs) P = (P x ∧ OnAll xs P) := by
  simp [OnAll]
theorem onSome_nil {α} {P : α → Prop} : OnSome [] P = False := eq_false nofun
theorem onSome_cons {α x} {xs : List α} {P : α → Prop} :
    OnSome (x :: xs) P = (P x ∨ OnSome xs P) := by simp [OnSome]

section
open Lean Meta Simp

/-- Simplify the first part, `e`, of one of the four words, `rebuild` putting it back. `next`
says what is left once the first part is settled; while it is not, the rest is not looked at. -/
private def settle (e : Expr) (rebuild : Expr → Expr)
    (next : Expr → SimpM (Option Expr)) : SimpM Simp.Step := do
  let r ← simp e
  let here := rebuild r.expr
  let carried ← match r.proof? with
    | none => pure { expr := here }
    | some h =>
      let hole := .lam `x (← inferType e) (rebuild (.bvar 0)) .default
      pure { expr := here, proof? := some (← mkCongrArg hole h) }
  let some thm ← next r.expr.consumeMData | return .done carried
  let some (_, _, rest) := (← inferType thm).eq? | return .done carried
  return .visit (← carried.mkEqTrans { expr := rest.headBeta, proof? := some thm })

/-- `thm` at `q`. -/
private def also (thm : Name) (q : Expr) : SimpM (Option Expr) :=
  return some (mkApp (mkConst thm) q)

private def each (nil cons : Name) (P xs : Expr) : SimpM (Option Expr) := do
  match xs.getAppFnArgs with
  | (``List.nil, _) => some <$> mkAppOptM nil #[none, some P]
  | (``List.cons, #[_, x, ys]) => some <$> mkAppOptM cons #[none, some x, some ys, some P]
  | _ => return none

simproc ↓[aontu] whenFirst (When _ _) := fun e => do
  let_expr When p q := e | return .continue
  settle p (mkApp2 (mkConst ``When) · q) fun p => do
    if p.isTrue then also ``when_true q else if p.isFalse then also ``when_false q else return none

simproc ↓[aontu] alsoFirst (Also _ _) := fun e => do
  let_expr Also p q := e | return .continue
  settle p (mkApp2 (mkConst ``Also) · q) fun p => do
    if p.isTrue then also ``also_true q else if p.isFalse then also ``also_false q else return none

simproc ↓[aontu] onAllFirst (OnAll _ _) := fun e => do
  let_expr OnAll α xs P := e | return .continue
  settle xs (mkApp3 (mkConst ``OnAll) α · P) (each ``onAll_nil ``onAll_cons P)

simproc ↓[aontu] onSomeFirst (OnSome _ _) := fun e => do
  let_expr OnSome α xs P := e | return .continue
  settle xs (mkApp3 (mkConst ``OnSome) α · P) (each ``onSome_nil ``onSome_cons P)

end

@[aontu] theorem forall_when_eq {α} {a : α} {P : α → Prop} : (∀ x, When (x = a) (P x)) ↔ P a := by
  simp [When]
@[aontu] theorem forall_when_or {α} {p q P : α → Prop} : (∀ x, When (p x ∨ q x) (P x)) ↔
    (∀ x, When (p x) (P x)) ∧ ∀ x, When (q x) (P x) := by
  simp only [When]
  exact ⟨fun h => ⟨fun x a => h x (.inl a), fun x a => h x (.inr a)⟩, fun h x a => a.elim (h.1 x) (h.2 x)⟩
@[aontu] theorem exists_also_eq {α} {a : α} {P : α → Prop} : (∃ x, Also (x = a) (P x)) ↔ P a := by
  simp [Also]
@[aontu] theorem exists_also_or {α} {p q P : α → Prop} : (∃ x, Also (p x ∨ q x) (P x)) ↔
    (∃ x, Also (p x) (P x)) ∨ ∃ x, Also (q x) (P x) := by
  simp only [Also, or_and_right, exists_or]

/-- A part that takes one datum settles what the others are asked of. -/
@[aontu] theorem forall_ne_or {α} {a : α} {P : α → Prop} : (∀ x, ¬ x = a ∨ P x) ↔ P a := by
  constructor
  · intro h; simpa using h a
  · intro h x
    by_cases e : x = a
    · exact .inr (e ▸ h)
    · exact .inl e
@[aontu] theorem forall_or_ne {α} {a : α} {P : α → Prop} : (∀ x, P x ∨ ¬ x = a) ↔ P a := by
  simp only [or_comm (b := ¬ _), forall_ne_or]

end Aontu
