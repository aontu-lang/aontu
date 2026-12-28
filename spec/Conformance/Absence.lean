import Conformance.Lists
import Conformance.Names

/-!
# Members that come to nothing

What is enough for a place to come to nothing, and for a member to be left out of the output for it or
to leave its container without a value.
-/

namespace Aontu

variable {M : Setting} {E : Env}

attribute [aontu] Data.IsEmpty

/-- The place settles on an alternative that `P` holds of. -/
@[aontu] def SettlesOn (M : Setting) (E : Env) (ps : List Part) (P : Alt → Prop) : Prop :=
  ∃ ws, Also (Means M (.alts E ps ws)) (OnSome ws fun u =>
    (OnAll ws fun v => v = u ∨ u.Stronger v ∨ v.settled.Empty M E) ∧ P u.settled)

theorem nothing_by {ps} (met : ¬ Unmet M E ps)
    (h : SettlesOn M E ps fun u => Means M (.builds E u .nothing)) : Means M (.gives E ps .nothing) := by
  obtain ⟨ws, a, u, hu, b, c⟩ := h
  exact gives_nothing met a hu (fun v hv =>
    (b v hv).imp_right (·.imp_right fun e j _ => e.refuses j)) c

/-- A recursion that nothing has met comes to nothing. -/
theorem nothing_unmet {ps} (h : Unmet M E ps) : Means M (.gives E ps .nothing) :=
  .generation (.unmet h)

theorem builds_untold {w : Alt} (h : w.Untold) : Means M (.builds E w .nothing) :=
  .generation (.untold h.1 h.2.1 h.2.2.1 h.2.2.2)
theorem builds_waiting {w : Alt} (h : w.Waits) : Means M (.builds E w .nothing) :=
  .generation (.waits h)
theorem builds_lacking {w : Alt} (h : (∀ d, ¬ w.HasLit d) ∧ OnSome w.keys fun k =>
    Also (w.Requires k) (Means M (.leaves E w k .nothing))) : Means M (.builds E w .nothing) := by
  obtain ⟨n, k, _, _, h⟩ := h
  exact .generation (.lacks n h)

theorem leaves_nothing {w : Alt} {k} (r : w.Requires k)
    (o : ∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs))
    (h : Means M (.gives (⟨w, k⟩ :: E) (M.standing E w k) .nothing)) :
    Means M (.leaves E w k .nothing) := by
  obtain ⟨vs, a, b⟩ := o
  exact .generation (.lacking a b r h)

theorem leaves_unfilled {w : Alt} {k} (d : w.Declares k) (r : ¬ w.Requires k)
    (h : Means M (.gives (⟨w, k⟩ :: E) (M.standing E w k) .nothing)) :
    Means M (.leaves E w k .absent) :=
  .generation (.unfilled d r (.inl rfl) h)
theorem leaves_empty {w : Alt} {k} (d : w.Declares k) (r : ¬ w.Requires k)
    (h : Means M (.gives (⟨w, k⟩ :: E) (M.standing E w k) (.value (.map []))) ∨
      Means M (.gives (⟨w, k⟩ :: E) (M.standing E w k) (.value (.list [])))) :
    Means M (.leaves E w k .absent) := by
  rcases h with h | h
  · exact .generation (.unfilled d r (.inr ⟨_, rfl, .inl rfl⟩) h)
  · exact .generation (.unfilled d r (.inr ⟨_, rfl, .inr rfl⟩) h)
theorem leaves_forbidden {w : Alt} {k} (d : w.Forbids k) (r : ¬ w.Requires k) :
    Means M (.leaves E w k .absent) :=
  .generation (.forbidden d r)

/-- Two ways to settle, each on a literal, that build two values. -/
theorem nothing_two {ps} (met : ¬ Unmet M E ps) (h : ∃ ws, Also (Means M (.alts E ps ws))
    (OnSome ws fun u => OnSome ws fun v =>
      ((OnAll ws fun w => w = u ∨ w = v ∨ u.Stronger w ∨ w.settled.Empty M E) ∧
        u.defaults = v.defaults) ∧
      ∃ i, Also (u.settled.HasLit i) (∃ j, Also (v.settled.HasLit j) (¬ i.Same j ∧
        (OnAll u.settled.parts fun p => Means M (.tries true E p i)) ∧
        OnAll v.settled.parts fun p => Means M (.tries true E p j))))) :
    Means M (.gives E ps .nothing) := by
  obtain ⟨ws, a, u, hu, v, hv, ⟨rest, same⟩, i, bi, j, bj, ne, ti, tj⟩ := h
  have eq : ∀ {x y : Alt}, x.defaults = y.defaults → ¬ x.Stronger y := by
    rintro x y e ⟨r, lt, _⟩
    simp only [Alt.count, e] at lt
    omega
  have settle : ∀ x, x = u ∨ x = v → Settlement [u, v] x := by
    rintro x hx
    refine ⟨[x], by simpa using hx, by simp, fun c hc => ⟨x, .head _, ?_⟩, by
      simp [Alt.join, Alt.meet, Alt.unit]⟩
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hc
    rcases hx with rfl | rfl <;> rcases hc with rfl | rfl <;> first | rfl | exact same | exact same.symm
  refine .generation (.differ met (bs := [u, v]) (.strongest a ⟨nofun, by simp [hu, hv], ?_⟩ ?_)
    (settle u (.inl rfl)) (settle v (.inr rfl)) (builds_lit bi) (builds_lit bj) ti tj ne)
  · simp [eq rfl, eq same, eq same.symm]
  · intro w hw out weak j _
    simp only [List.mem_cons, List.not_mem_nil, or_false, not_or] at out
    exact (((rest w hw).resolve_left out.1).resolve_left out.2).resolve_left (weak u (.head _))
      |>.refuses j

/-- An alternative with no value of its own builds nothing: it is a kind or a constraint, or waits. -/
@[aontu] theorem builds_nothing_untold {w : Alt} (h : w.Untold) :
    Means M (.builds E w .nothing) ↔ True := iff_true_intro (builds_untold h)

/-! ## The steps of the search -/

macro_rules
  | `(tactic| seek_step) => `(tactic| first
    | (refine leaves_nothing ?_ ?_ ?_)
    | (refine nothing_unmet ?_; aontu; done)
    | (refine nothing_two ?_ ?_ <;> aontu <;> seek; done)
    | (refine nothing_by ?_ ?_)
    | (refine builds_lacking ?_)
    | (refine leaves_forbidden ?_ ?_ <;> aontu; done)
    | (refine unfilled_by ?_ ?_ ?_ ?_ <;> aontu; done)
    | (refine leaves_empty ?_ ?_ ?_ <;> aontu <;> seek; done)
    | (refine leaves_unfilled ?_ ?_ ?_))

/-- `row_valid`, by `seek`. -/
macro "row_passes" z:term:max "standing " x:term:max y:term:max : tactic => `(tactic| (
  refine vet_valid_root ?_ $x $y ?_ ?_ ?_ ?_ ?_ (z := $z)
  · plain
  · seek
  · seek
  · aontu
  · first
    | exact .inl rfl
    | (refine .inr ?_; seek)
  · first
    | exact .inl rfl
    | exact .inr (.inl rfl)
    | (refine .inr (.inr ?_); aontu)))

/-- `row_invalid`, by `seek`. -/
macro "row_refuses" "standing " x:term:max : tactic => `(tactic| (
  refine vet_invalid ?_ (usable_root ?_ $x ?_) (refuses ?_)
  · plain
  · plain
  · seek
  · seek))

/-- `row_rejected`, by `seek`. -/
macro "row_bars" : tactic => `(tactic| (
  refine rejects ?_ (.inl (refuses ?_))
  · plain
  · seek))

/-- `row_error`, by `seek`. -/
macro "row_unusable" : tactic => `(tactic| (
  refine vet_error ?_ (unusable ?_)
  · plain
  · seek))

/-! ## The rows that refer -/

/-- Have in hand that the document is `Plainly` written, by which the search shows that its references
end. Goes before the tactic of a row that refers. -/
macro "referring" : tactic => `(tactic| (
  first
  | refine outputs_plain ?_ fun written => ?_
  | refine fails_plain ?_ fun written => ?_
  | refine vet_plain ?_ fun written => ?_
  | refine rejects_plain ?_ fun written => ?_
  · plain))

/-- As `row_outputs`, for a document that declares names: `x` has a member `%n` for the name `n`. -/
macro "named_outputs" d:term:max "standing " x:term:max : tactic => `(tactic| (
  referring
  refine outputs ‹_› (usable_named ‹_› $x ?_ ?_) $d ?_ ?_
  · seek
  · aontu <;> seek
  · seek
  · repeat (first | exact rfl | constructor)))

/-- As `row_valid`, for a document that declares names. -/
macro "named_valid" z:term:max "standing " x:term:max y:term:max : tactic => `(tactic| (
  referring
  refine vet_valid ‹_› (usable_named ‹_› $x ?_ ?_) (usable_named ‹_› $y ?_ ?_) ?_ ?_
  · seek
  · aontu <;> seek
  · seek
  · aontu <;> seek
  · aontu
  · first
    | exact .inl rfl
    | (refine .inr ⟨⟨$z, ?_⟩, .inl rfl⟩; seek)
    | (refine .inr ⟨⟨$z, ?_⟩, .inr ?_⟩; seek; aontu)))

/-- As `row_invalid`, for a document that declares names. -/
macro "named_invalid" "standing " x:term:max : tactic => `(tactic| (
  referring
  refine vet_invalid ‹_› (usable_named ‹_› $x ?_ ?_) (refuses ?_)
  · seek
  · aontu <;> seek
  · seek))

end Aontu
