import Conformance.Names

/-!
# Members that come to nothing

What is enough for a place to come to nothing, and for a member to be left out of the output for it or
to leave its container without a value.
-/

namespace Aontu

variable {M : Setting} {E : Env}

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

macro_rules
  | `(tactic| search) => `(tactic| first
    | (refine leaves_nothing ?_ ?_ ?_ <;> aontu <;> search)
    | (refine builds_lacking ?_; aontu <;> search; done)
    | (refine nothing_unmet ?_; aontu; done)
    | (refine nothing_two ?_ ?_ <;> aontu <;> search; done)
    | (refine nothing_by ?_ ?_ <;> aontu <;> search; done)
    | (refine leaves_forbidden ?_ ?_ <;> aontu; done)
    | (refine leaves_unfilled ?_ ?_ ?_ <;> aontu <;> search; done)
    | (refine leaves_empty ?_ ?_ ?_ <;> aontu <;> search; done))

/-- An alternative with no value of its own builds nothing: it is a kind or a constraint, or waits. -/
@[aontu] theorem builds_nothing_untold {w : Alt} (h : w.Untold) :
    Means M (.builds E w .nothing) ↔ True := iff_true_intro (builds_untold h)

end Aontu
