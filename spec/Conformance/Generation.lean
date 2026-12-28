import Conformance.Inversion

/-!
# Generation, read backwards

What a place comes to, what an alternative builds and what becomes of a member, each as an equivalence
with the premises of the rules. A place whose terms read one way has one way to settle, and `one` says
what it comes to; a place with a choice needs `chosen`, which names the alternative by hand.
-/

namespace Aontu

variable {M : Setting} {E : Env}

/-! ## A recursion that nothing has met -/

section
variable {q : Place} {f : String} {r : Place} {g : List (List Part)}

@[aontu] theorem unmet_lit {d} : ¬ (Part.term f r g (.lit d)).Unmet M q := by
  rintro (h | _); cases h
@[aontu] theorem unmet_kind {k} : ¬ (Part.term f r g (.kind k)).Unmet M q := by
  rintro (h | _); cases h
@[aontu] theorem unmet_any : ¬ (Part.term f r g .any).Unmet M q := by rintro (h | _); cases h
@[aontu] theorem unmet_nil : ¬ (Part.term f r g .nil).Unmet M q := by rintro (h | _); cases h
@[aontu] theorem unmet_map {fs sp} : ¬ (Part.term f r g (.map fs sp)).Unmet M q := by
  rintro (h | _); cases h
@[aontu] theorem unmet_list {xs sp w} : ¬ (Part.term f r g (.list xs sp w)).Unmet M q := by
  rintro (h | _); cases h
@[aontu] theorem unmet_or {as} : ¬ (Part.term f r g (.or as)).Unmet M q := by
  rintro (h | _); cases h
@[aontu] theorem unmet_meet {a b} : (Part.term f r g (.meet a b)).Unmet M q ↔
    (Part.term f r g a).Unmet M q ∧ (Part.term f r g b).Unmet M q := by
  constructor
  · rintro (h | ⟨a, b⟩)
    · cases h
    · exact ⟨a, b⟩
  · rintro ⟨a, b⟩; exact .meet a b
@[aontu] theorem unmet_pref {n v} : (Part.term f r g (.pref n v)).Unmet M q ↔
    (Part.term f r g v).Unmet M q := by
  constructor
  · intro h
    cases h with
    | ref h => cases h
    | pref h => exact h
  · exact .pref
@[aontu] theorem unmet_call {h as} : (Part.term f r g (.call h as)).Unmet M q ↔
    h ∈ [.copy, .move, .type, .hide, .open_, .close, .pref, .super, .meta_, .deprecate, .ident] ∧
      ∃ v bs, as = v :: bs ∧ (Part.term f r g v).Unmet M q := by
  constructor
  · intro h
    cases h with
    | ref h => cases h
    | call a b => exact ⟨a, _, _, rfl, b⟩
  · rintro ⟨a, v, bs, rfl, b⟩; exact .call a b
@[aontu] theorem unmet_clear {c p} : (Part.clear c p).Unmet M q ↔ p.Unmet M q :=
  ⟨fun | .clear h => h, .clear⟩
@[aontu] theorem unmet_super {p} : (Part.super p).Unmet M q ↔ p.Unmet M q :=
  ⟨fun | .super h => h, .super⟩
@[aontu] theorem unmet_within {ps} : (Part.within ps).Unmet M q := .seal
@[aontu] theorem unmet_partMap {fs sp} : ¬ (Part.map fs sp).Unmet M q := nofun
@[aontu] theorem unmet_partList {xs sp w} : ¬ (Part.list xs sp w).Unmet M q := nofun

end

/-! ## What a place comes to -/

/-- With one alternative chosen there is one way to settle: that one. -/
theorem settlement_one {w l : Alt} : Settlement [w] l ↔ l = w := by
  constructor
  · rintro ⟨cs, sub, apart, all, rfl⟩
    match cs with
    | [] => simpa using all w
    | [c] => simp [List.mem_singleton.1 (sub c (.head _)), Alt.join, Alt.meet, Alt.unit]
    | c :: d :: _ =>
      simp [List.mem_singleton.1 (sub c (by simp)), List.mem_singleton.1 (sub d (by simp))] at apart
  · rintro rfl
    exact ⟨[l], by simp, by simp, by simp, by simp [Alt.join, Alt.meet, Alt.unit]⟩

/-- A place settles on the alternative `w` where each other is weaker, or refuses every datum. -/
theorem chosen {ps ws w} (alts : Means M (.alts E ps ws)) (here : w ∈ ws)
    (rest : ∀ v, v ∈ ws → v = w ∨ w.Stronger v ∨
      ∀ j, j.WellFormed M.host → Means M (.holds false E v.settled j)) :
    Chosen M (Means M) E ps [w] :=
  .strongest alts ⟨nofun, by simpa, by simp [Alt.Stronger]⟩ fun v hv out weak j wf =>
    ((rest v hv).resolve_left (by simpa using out)).resolve_left (weak w (.head _)) j wf

/-- A place comes to what the alternative it settles on builds, where every part admits that. -/
theorem gives {ps ws w j} (met : ¬ Unmet M E ps) (alts : Means M (.alts E ps ws)) (here : w ∈ ws)
    (rest : ∀ v, v ∈ ws → v = w ∨ w.Stronger v ∨
      ∀ j, j.WellFormed M.host → Means M (.holds false E v.settled j))
    (builds : Means M (.builds E w.settled (.value j)))
    (tries : ∀ p, p ∈ w.settled.parts → Means M (.tries true E p j)) :
    Means M (.gives E ps (.value j)) :=
  .generation (.value met (chosen alts here rest)
    (fun l hl => by rw [settlement_one.1 hl]; exact builds)
    fun l hl => by rw [settlement_one.1 hl]; exact tries)

/-- It comes to nothing where that alternative builds nothing. -/
theorem gives_nothing {ps ws w} (met : ¬ Unmet M E ps) (alts : Means M (.alts E ps ws))
    (here : w ∈ ws) (rest : ∀ v, v ∈ ws → v = w ∨ w.Stronger v ∨
      ∀ j, j.WellFormed M.host → Means M (.holds false E v.settled j))
    (builds : Means M (.builds E w.settled .nothing)) : Means M (.gives E ps .nothing) :=
  .generation (.stuck met (chosen alts here rest) (settlement_one.2 rfl) builds)

/-- A default is stronger than none, and than one of a later rank. -/
@[aontu] theorem stronger_none {ps qs ms ns l l' n p} :
    Alt.Stronger ⟨ps, [(n, p)], ms, l⟩ ⟨qs, [], ns, l'⟩ :=
  ⟨n, by simp [Alt.count], fun r h => by simp [Alt.count]; omega⟩
@[aontu] theorem stronger_rank {ps qs ms ns l l' n p m q} :
    Alt.Stronger ⟨ps, [(n, p)], ms, l⟩ ⟨qs, [(m, q)], ns, l'⟩ ↔ n < m := by
  constructor
  · rintro ⟨r, h, k⟩
    simp only [Alt.count, List.countP_singleton, decide_eq_true_eq] at h k
    have a : n = r := by by_cases e : n = r; exact e; simp [e] at h
    have b : m ≠ r := by rintro rfl; simp [a] at h
    subst a
    refine Nat.lt_of_not_le fun c => ?_
    have := k m (by omega)
    simp only [ite_true] at this
    split at this <;> omega
  · intro h
    exact ⟨n, by simp [Alt.count]; omega, fun r h' => by
      simp [Alt.count, show n ≠ r by omega, show m ≠ r by omega]⟩

/-- No datum passes every part of the alternative, each part saying which it refuses. -/
@[aontu] def Alt.Empty (M : Setting) (E : Env) (w : Alt) : Prop :=
  ∀ j, OnSome w.parts fun p => Means M (.tries false E p j)

theorem Alt.Empty.refuses {w : Alt} (h : w.Empty M E) (j) : Means M (.holds false E w j) :=
  (holds_false).2 (.inl (h j))

/-- What is enough for a place to come to a value, in the words the search reads. -/
theorem gives_by {ps j} (met : ¬ Unmet M E ps) (h : ∃ ws, Also (Means M (.alts E ps ws))
    (OnSome ws fun w => (OnAll ws fun v => v = w ∨ w.Stronger v ∨ v.settled.Empty M E) ∧
      Means M (.builds E w.settled (.value j)) ∧
      OnAll w.settled.parts fun p => Means M (.tries true E p j))) :
    Means M (.gives E ps (.value j)) := by
  obtain ⟨ws, a, w, hw, b, c, d⟩ := h
  exact gives met a hw (fun v hv => (b v hv).imp_right (·.imp_right fun e j _ => e.refuses j)) c d

/-! ## What an alternative builds -/

/-- Take the last rule of a claim of generation or of seals. -/
local macro "last_rule" h:ident : tactic => `(tactic| (
  cases ($h).last <;> rename_i r <;> cases r))

theorem builds_lit {w d} (h : w.HasLit d) : Means M (.builds E w (.value d)) :=
  .generation (.lit h)

/-- What an alternative builds, where it builds a value: a literal's own, or -/
@[aontu] theorem builds_num {w x} : Means M (.builds E w (.value (.num x))) ↔ w.HasLit (.num x) :=
  ⟨fun h => by last_rule h; assumption, builds_lit⟩
@[aontu] theorem builds_str {w x} : Means M (.builds E w (.value (.str x))) ↔ w.HasLit (.str x) :=
  ⟨fun h => by last_rule h; assumption, builds_lit⟩
@[aontu] theorem builds_bool {w x} : Means M (.builds E w (.value (.bool x))) ↔ w.HasLit (.bool x) :=
  ⟨fun h => by last_rule h; assumption, builds_lit⟩
@[aontu] theorem builds_null {w} : Means M (.builds E w (.value .null)) ↔ w.HasLit .null :=
  ⟨fun h => by last_rule h; assumption, builds_lit⟩
@[aontu] theorem builds_addr {w x} : Means M (.builds E w (.value (.addr x))) ↔ w.HasLit (.addr x) :=
  ⟨fun h => by last_rule h; assumption, builds_lit⟩
@[aontu] theorem builds_typed {w t x} : Means M (.builds E w (.value (.typed t x))) ↔
    w.HasLit (.typed t x) :=
  ⟨fun h => by last_rule h; assumption, builds_lit⟩

/-- a map of members. -/
@[aontu] theorem builds_map {w fs} : Means M (.builds E w (.value (.map fs))) ↔
    w.HasLit (.map fs) ∨ w.HasMap ∧ (fs.map Prod.fst).Nodup ∧
      OnAll fs (fun f => Means M (.leaves E w f.1 (.value f.2))) ∧
      OnAll w.keys fun k => When (w.Declares k) (When (k ∉ fs.map (·.1))
        (Means M (.leaves E w k .absent))) := by
  constructor
  · intro h
    last_rule h
    · exact .inl ‹_›
    · rename_i a b c d
      refine .inr ⟨a, b, fun f hf => c _ _ hf, fun k _ h n => d k h fun x hx => ?_⟩
      exact n (List.mem_map.2 ⟨_, hx, rfl⟩)
  · rintro (h | ⟨a, b, c, d⟩)
    · exact .generation (.lit h)
    · refine .generation (.map a b (fun k x hx => c _ hx) fun k h n => d k (mem_keys h) h fun hk => ?_)
      obtain ⟨⟨_, x⟩, hx, rfl⟩ := List.mem_map.1 hk
      exact n x hx

/-! ## What becomes of a member -/

@[aontu] theorem leaves_value {w k x} : Means M (.leaves E w k (.value x)) ↔
    (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs)) ∧
      w.Declares k ∧ (w.Requires k ∨ ¬ x.IsEmpty) ∧
      Means M (.gives (⟨w, k⟩ :: E) (M.standing E w k) (.value x)) := by
  constructor
  · intro h
    last_rule h
    exact ⟨⟨_, ‹_›, ‹_›⟩, ‹_›, ‹_›, ‹_›⟩
  · rintro ⟨⟨vs, a, b⟩, c, d, e⟩; exact .generation (.written a b c d e)

/-- The alternative holds no literal, no container and no absence. -/
@[aontu] def Alt.Untold (w : Alt) : Prop :=
  (∀ d, ¬ w.HasLit d) ∧ ¬ w.HasMap ∧ ¬ w.HasList ∧ ¬ w.Absent

/-- What is enough for a member to be left out, in the words the search reads: a kind or a constraint
alone, under an optional key. -/
theorem unfilled_by {w k} (d : w.Declares k) (r : ¬ w.Requires k)
    (met : ¬ Unmet M (⟨w, k⟩ :: E) (M.standing E w k))
    (h : ∃ ws, Also (Means M (.alts (⟨w, k⟩ :: E) (M.standing E w k) ws)) (OnSome ws fun u =>
      (OnAll ws fun v => v = u ∨ u.Stronger v ∨ v.settled.Empty M (⟨w, k⟩ :: E)) ∧
        u.settled.Untold)) : Means M (.leaves E w k .absent) := by
  obtain ⟨ws, a, u, hu, b, c⟩ := h
  refine .generation (.unfilled d r (.inl rfl) (gives_nothing met a hu (fun v hv =>
    (b v hv).imp_right (·.imp_right fun e j _ => e.refuses j)) ?_))
  exact .generation (.untold c.1 c.2.1 c.2.2.1 c.2.2.2)

end Aontu
