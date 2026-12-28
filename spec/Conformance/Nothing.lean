import Conformance.Search

/-!
# What comes to nothing

A document that is not complete outputs nothing, though nothing in it is broken. `Void` says that a
place comes to no value and to no absence, and `void_by` what is enough for it: whichever alternative
the place settles on, it is `Blank`, a kind or a constraint alone, or a container with a required
member that is void.
-/

namespace Aontu

variable {M : Setting} {E : Env}

/-- The place comes to neither a value nor an absence. -/
def Void (M : Setting) (E : Env) (ps : List Part) : Prop :=
  (∀ j, ¬ Means M (.gives E ps (.value j))) ∧ ¬ Means M (.gives E ps .absent)

/-- The alternative builds neither. -/
@[aontu] def Blank (M : Setting) (E : Env) (w : Alt) : Prop :=
  (∀ d, ¬ w.HasLit d) ∧ ¬ w.Absent ∧ ((¬ w.HasMap ∧ ¬ w.HasList) ∨
    OnSome w.keys fun k => Also (w.Requires k)
      ((∀ vs, When (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs)) ∧
        Void M (⟨w, k⟩ :: E) (M.standing E w k)))

/-- Take the last rule of a claim of generation or of seals. -/
local macro "last_rule" h:ident : tactic => `(tactic| (
  cases ($h).last <;> rename_i r <;> cases r))

theorem Blank.member {w : Alt} {k} (r : w.Requires k)
    (o : ∀ vs, When (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs))
    (v : Void M (⟨w, k⟩ :: E) (M.standing E w k)) :
    (∀ x, ¬ Means M (.leaves E w k (.value x))) ∧ ¬ Means M (.leaves E w k .absent) := by
  constructor
  · intro x h
    last_rule h
    exact v.1 _ ‹_›
  · intro h
    last_rule h
    · contradiction
    · exact o _ ‹_› ‹_›
    · contradiction
    · exact v.2 ‹_›
    · contradiction

theorem Blank.builds {w : Alt} (h : Blank M E w) :
    (∀ j, ¬ Means M (.builds E w (.value j))) ∧ ¬ Means M (.builds E w .absent) := by
  obtain ⟨lit, abs, h⟩ := h
  constructor
  · intro j b
    last_rule b
    · exact lit _ ‹_›
    · rename_i fs _ _ _ _
      have m := ‹w.HasMap›
      have v := ‹∀ k x, (k, x) ∈ fs → Means M (.leaves E w k (.value x))›
      have d := ‹∀ k, w.Declares k → (∀ x, (k, x) ∉ fs) → Means M (.leaves E w k .absent)›
      rcases h with h | ⟨k, _, r, o, n⟩
      · exact h.1 m
      · have := Blank.member r o n
        by_cases e : ∃ x, (k, x) ∈ fs
        · obtain ⟨x, hx⟩ := e; exact this.1 x (v k x hx)
        · exact this.2 (d k r.declares fun x hx => e ⟨x, hx⟩)
    · have l := ‹w.HasList›
      have d := ‹∀ k, w.Declares k → ∃ i : Nat, _ ∧ k = toString i›
      have v := ‹∀ (i : Nat) x, _ → Means M (.leaves E w (toString i) (.value x))›
      rcases h with h | ⟨k, _, r, o, n⟩
      · exact h.2 l
      · obtain ⟨i, hi, rfl⟩ := d k r.declares
        exact (Blank.member r o n).1 _ (v i _ (List.getElem?_eq_getElem hi))
  · intro b
    last_rule b
    exact abs ‹_›

/-- Of two alternatives a place cannot settle on both, unless their defaults are the same. -/
@[aontu] def Alt.Apart (u v : Alt) : Prop := u.defaults = v.defaults ∨ u.Stronger v ∨ v.Stronger u

/-- One of the alternatives a place settles among is a way to settle. -/
theorem settles_on {bs ws : List Alt} (s : Strongest bs ws)
    (h : ∀ u, u ∈ ws → ∀ v, v ∈ ws → u.Apart v) :
    ∃ b, b ∈ bs ∧ Settlement bs b := by
  obtain ⟨b, hb⟩ := List.exists_mem_of_ne_nil _ s.1
  refine ⟨b, hb, [b], by simpa using hb, by simp, fun c hc => ⟨b, .head _, ?_⟩, ?_⟩
  · rcases h b (s.2.1 b hb) c (s.2.1 c hc) with h | h | h
    · exact h
    · exact (s.2.2 b hb c hc h).elim
    · exact (s.2.2 c hc b hb h).elim
  · simp [Alt.join, Alt.meet, Alt.unit]

/-- What is enough for a place to come to nothing, in the words the search reads. -/
theorem void_by {ps} (h : ∀ ws, When (Means M (.alts E ps ws)) (OnAll ws fun u =>
    (OnAll ws fun v => u.Apart v) ∧ Blank M E u.settled)) : Void M E ps := by
  constructor
  · intro j g
    last_rule g
    have b := ‹∀ l, Settlement _ l → Means M (.builds _ _ _)›
    cases ‹Chosen M _ E ps _› with | strongest a s _ =>
    obtain ⟨u, hu, l⟩ := settles_on s fun u hu => (h _ a u hu).1
    exact (h _ a u (s.2.1 u hu)).2.builds.1 j (b u l)
  · intro g
    last_rule g
    have b := ‹∀ l, Settlement _ l → Means M (.builds _ _ _)›
    cases ‹Chosen M _ E ps _› with | strongest a s _ =>
    obtain ⟨u, hu, l⟩ := settles_on s fun u hu => (h _ a u hu).1
    exact (h _ a u (s.2.1 u hu)).2.builds.2 (b u l)

/-- A recursion that nothing has met is void. -/
theorem void_unmet {ps} (h : Unmet M E ps) : Void M E ps := by
  constructor
  · intro j g; last_rule g; exact ‹¬ _› h
  · intro g; last_rule g; exact ‹¬ _› h

/-- A choice between two alternatives that can both stand, and that no value fits both of, is void. -/
theorem void_split {ps} (h : ∀ ws, When (Means M (.alts E ps ws))
    ((OnAll ws fun u => OnAll ws fun v => u.defaults = v.defaults) ∧
      OnSome ws fun u => OnSome ws fun v =>
        (∃ i, i.WellFormed M.host ∧ ¬ Means M (.holds false E u.settled i)) ∧
        (∃ i, i.WellFormed M.host ∧ ¬ Means M (.holds false E v.settled i)) ∧
        ¬ Means M (.builds E u.settled .absent) ∧
        ∀ j, ¬ (Means M (.builds E u.settled (.value j)) ∧ Means M (.builds E v.settled (.value j))))) :
    Void M E ps := by
  have key : ∀ ws bs, Means M (.alts E ps ws) → Strongest bs ws →
      (∀ w, w ∈ ws → w ∉ bs → (∀ b, b ∈ bs → ¬ b.Stronger w) →
        ∀ j, j.WellFormed M.host → Means M (.holds false E w.settled j)) →
      ∃ u v, Settlement bs u ∧ Settlement bs v ∧ ¬ Means M (.builds E u.settled .absent) ∧
        ∀ j, ¬ (Means M (.builds E u.settled (.value j)) ∧ Means M (.builds E v.settled (.value j))) := by
    intro ws bs a s out
    obtain ⟨flat, u, hu, v, hv, ⟨i, wi, ni⟩, ⟨j, wj, nj⟩, n, d⟩ := h ws a
    have weak : ∀ b, b ∈ bs → ∀ w, w ∈ ws → ¬ b.Stronger w := by
      rintro b hb w hw ⟨r, lt, _⟩
      have e := flat b (s.2.1 b hb) w hw
      simp only [Alt.count, e] at lt
      omega
    have sett : ∀ w, w ∈ bs → Settlement bs w := fun w hw =>
      ⟨[w], by simpa using hw, by simp, fun c hc => ⟨w, .head _, flat w (s.2.1 w hw) c (s.2.1 c hc)⟩,
        by simp [Alt.join, Alt.meet, Alt.unit]⟩
    have mem : ∀ w, w ∈ ws → ∀ j, j.WellFormed M.host → ¬ Means M (.holds false E w.settled j) →
        w ∈ bs := fun w hw j wf no => Classical.byContradiction fun c =>
      no (out w hw c (fun b hb => weak b hb w hw) j wf)
    exact ⟨u, v, sett u (mem u hu i wi ni), sett v (mem v hv j wj nj), n, d⟩
  constructor
  · intro j g
    last_rule g
    have b := ‹∀ l, Settlement _ l → Means M (.builds _ _ _)›
    cases ‹Chosen M _ E ps _› with | strongest a s out =>
    obtain ⟨u, v, su, sv, _, d⟩ := key _ _ a s out
    exact d j ⟨b u su, b v sv⟩
  · intro g
    last_rule g
    have b := ‹∀ l, Settlement _ l → Means M (.builds _ _ _)›
    cases ‹Chosen M _ E ps _› with | strongest a s out =>
    obtain ⟨u, v, su, _, n, _⟩ := key _ _ a s out
    exact n (b u su)

macro_rules
  | `(tactic| search) => `(tactic| (refine void_by ?_ <;> aontu <;> search))

/-- Prove that a document outputs nothing: it is not complete. -/
macro "row_nothing" : tactic => `(tactic| (
  refine fails ?_ (.inr (And.left (?_ : Void _ _ _)))
  · plain
  · search))

end Aontu
