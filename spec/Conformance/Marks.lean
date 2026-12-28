import Conformance.Seals

/-!
# Marks, read backwards

The rules of `hide`, `type`, `copy`, and of the records `meta` and `deprecate` set beside a value.
-/

namespace Aontu

variable {M : Setting} {E : Env} {f : String} {r : Place} {g : List (List Part)} {ws : List Alt}

@[aontu] theorem alts_hide {v} : Means M (.alts E [.term f r g (.call .hide [v])] ws) ↔
    ∃ us, Also (Means M (.alts E [.term f r g v] us)) (ws = us.map (Alt.mark .hide)) := by
  constructor
  · intro h; read_back h; exact ⟨_, ‹_›, rfl⟩
  · rintro ⟨us, a, rfl⟩; exact .mark (.hide a)

/-- One alternative is marked as a type, and a choice as hidden. -/
@[aontu] def Alt.typed : List Alt → List Alt
  | [w] => [w.mark .type]
  | ws => ws.map (Alt.mark .hide)

@[aontu] theorem alts_type {v} : Means M (.alts E [.term f r g (.call .type [v])] ws) ↔
    ∃ us, Also (Means M (.alts E [.term f r g v] us)) (ws = Alt.typed us) := by
  constructor
  · intro h
    read_back h
    · rename_i a; exact ⟨_, a, rfl⟩
    · rename_i us n a
      refine ⟨_, a, ?_⟩
      match us, n with
      | [], _ => rfl
      | _ :: _ :: _, _ => rfl
  · rintro ⟨us, a, rfl⟩
    match us, a with
    | [], a => exact .mark (.typeChoice a (by simp))
    | [w], a => exact .mark (.type a)
    | _ :: _ :: _, a => exact .mark (.typeChoice a (by simp))

@[aontu] theorem alts_copy {v} : Means M (.alts E [.term f r g (.call .copy [v])] ws) ↔
    Means M (.alts E [.clear .all (.term f r g v)] ws) := by
  constructor
  · intro h; read_back h
  · intro h; exact .mark (.copy h)

/-- With no record beside it, a deprecated value is that value. -/
@[aontu] theorem alts_deprecate {v} : Means M (.alts E [.term f r g (.call .deprecate [v])] ws) ↔
    Means M (.alts E [.term f r g v] ws) := by
  constructor
  · intro h; read_back h
  · intro h; exact .mark (.record (ds := []) (by simp) h rfl (by simp))

attribute [aontu] Alt.mark

end Aontu
