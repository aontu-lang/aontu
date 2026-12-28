import Conformance.Nothing

/-!
# Verdicts: what is not complete, and defaults that clash

What is enough for a choice between two literals to come to nothing, for two defaults of one rank to
clash or to agree, for a place whose member stands for nothing to have no value, and for the verdict
`incomplete`.
-/

namespace Aontu

variable {M : Setting} {E : Env}

@[aontu] theorem exists_also_eq' {α} {a : α} {P : α → Prop} : (∃ x, Also (a = x) (P x)) ↔ P a := by
  simp [Also]
@[aontu] theorem forall_ne_or' {α} {a : α} {P : α → Prop} : (∀ x, ¬ a = x ∨ P x) ↔ P a := by
  simp only [eq_comm (a := a), forall_ne_or]

/-! ## A choice between two literals -/

/-- The alternative builds no value but `d`, and no absence. -/
@[aontu] def Alt.Only (w : Alt) (d : Data) : Prop :=
  ¬ w.HasMap ∧ ¬ w.HasList ∧ ¬ w.Absent ∧ ∀ x, ¬ w.HasLit x ∨ x = d

theorem Alt.Only.value {w : Alt} {d j} (h : w.Only d) (b : Means M (.builds E w (.value j))) :
    j = d := by
  obtain ⟨m, l, _, only⟩ := h
  cases b.last with
  | generation r => cases r with
    | lit h => exact (only _).resolve_left (· h)
    | map h => exact (m h).elim
    | list h => exact (l h).elim
  | _ r => cases r

theorem Alt.Only.absent {w : Alt} {d} (h : w.Only d) : ¬ Means M (.builds E w .absent) := by
  intro b
  cases b.last with
  | generation r => cases r with | absence a => exact h.2.2.1 a
  | _ r => cases r

/-- What is enough for a choice to come to nothing: two literals can stand, and they differ. -/
theorem void_two {ps} (h : ∀ ws, When (Means M (.alts E ps ws))
    ((OnAll ws fun v => OnAll ws fun w => v.defaults = w.defaults) ∧
      OnSome ws fun u => ∃ d, Also (u.settled.HasLit d) ((u.settled.Only d ∧ d.WellFormed M.host ∧
        ¬ Means M (.holds false E u.settled d)) ∧
      OnSome ws fun v => ∃ e, Also (v.settled.HasLit e) ((v.settled.Only e ∧ e.WellFormed M.host ∧
        ¬ Means M (.holds false E v.settled e)) ∧ d ≠ e)))) : Void M E ps :=
  void_split fun ws a => by
    obtain ⟨same, u, hu, d, _, ⟨ud, wd, ld⟩, v, hv, e, _, ⟨ve, we, le⟩, ne⟩ := h ws a
    exact ⟨same, u, hu, v, hv, ⟨d, wd, ld⟩, ⟨e, we, le⟩, ud.absent, fun j ⟨x, y⟩ =>
      ne ((ud.value x).symm.trans (ve.value y))⟩

macro_rules
  | `(tactic| search) => `(tactic| (refine void_two ?_ <;> aontu <;> search))

/-! ## Two defaults that clash -/

theorem settlement_two {u v l : Alt} (h : Settlement [u, v] l) (ne : u.defaults ≠ v.defaults) :
    l = u.meet v ∨ l = v.meet u := by
  obtain ⟨cs, sub, apart, all, rfl⟩ := h
  have mem : ∀ c, c ∈ cs → c = u ∨ c = v := fun c hc => by simpa using sub c hc
  obtain ⟨a, ha, ea⟩ := all u (by simp)
  obtain ⟨b, hb, eb⟩ := all v (by simp)
  have hu : u ∈ cs := by
    rcases mem a ha with rfl | rfl
    · exact ha
    · exact (ne ea.symm).elim
  have hv : v ∈ cs := by
    rcases mem b hb with rfl | rfl
    · exact (ne eb).elim
    · exact hb
  match cs, mem, apart, hu, hv with
  | [], _, _, hu, _ => cases hu
  | [c], _, _, hu, hv =>
    cases List.mem_singleton.1 hu; cases List.mem_singleton.1 hv; exact (ne rfl).elim
  | [c, d], mem, apart, _, _ =>
    have cd : c.defaults ≠ d.defaults := by simpa using apart
    rcases mem c (by simp) with rfl | rfl <;> rcases mem d (by simp) with rfl | rfl
    · exact (cd rfl).elim
    · exact .inl (by simp [Alt.join, Alt.meet, Alt.unit])
    · exact .inr (by simp [Alt.join, Alt.meet, Alt.unit])
    · exact (cd rfl).elim
  | c :: d :: e :: _, mem, apart, _, _ =>
    simp only [List.pairwise_cons, List.mem_cons, forall_eq_or_imp] at apart
    obtain ⟨⟨cd, ce, _⟩, ⟨de, _⟩, _⟩ := apart
    rcases mem c (by simp) with rfl | rfl <;> rcases mem d (by simp) with rfl | rfl <;>
      rcases mem e (by simp) with rfl | rfl <;> first | exact (cd rfl).elim | exact (ce rfl).elim |
        exact (de rfl).elim

/-- What is enough for terms to be broken by their defaults: two alternatives take one each, both of
a rank, each literal can stand, and the two together cannot. -/
theorem clash_by {ps} (h : ∃ ws, Also (Means M (.alts E ps ws)) (OnSome ws fun u => OnSome ws fun v =>
    Also (u.defaults ≠ [] ∧ v.defaults ≠ [] ∧ u.defaults ≠ v.defaults ∧ ¬ u.Stronger v ∧ ¬ v.Stronger u)
      ((OnAll ws fun w => w = u ∨ w = v ∨ u.Stronger w ∨ w.settled.Empty M E) ∧
        (∃ d, Also (u.settled.HasLit d) (Means M (.holds true E u.settled d))) ∧
        (∃ d, Also (v.settled.HasLit d) (Means M (.holds true E v.settled d))) ∧
        (u.meet v).settled.Empty M E ∧ (v.meet u).settled.Empty M E))) : Broken M E ps := by
  obtain ⟨ws, a, u, hu, v, hv, ⟨ud, vd, ne, uv, vu⟩, rest, ⟨d, _, hd⟩, ⟨e, _, he⟩, em, me⟩ := h
  have self : ∀ w : Alt, ¬ w.Stronger w := fun w ⟨_, h, _⟩ => Nat.lt_irrefl _ h
  refine .clash ⟨[u, v], .strongest a ⟨nofun, by simp [hu, hv], ?_⟩ ?_, ?_, ?_⟩
  · simp [uv, vu, self]
  · intro w hw out weak j _
    simp only [List.mem_cons, List.not_mem_nil, or_false, not_or] at out
    exact (((rest w hw).resolve_left out.1).resolve_left out.2).resolve_left (weak u (.head _))
      |>.refuses j
  · intro b hb
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hb
    rcases hb with rfl | rfl
    · exact ⟨ud, d, hd⟩
    · exact ⟨vd, e, he⟩
  · intro l hl j _
    rcases settlement_two hl ne with rfl | rfl
    · exact em.refuses j
    · exact me.refuses j

macro_rules
  | `(tactic| search) => `(tactic| (refine clash_by ?_ <;> aontu <;> search))

/-! ## Two defaults that agree -/

theorem settlement_alike {u v l : Alt} (h : Settlement [u, v] l) (e : u.defaults = v.defaults) :
    l = u ∨ l = v := by
  obtain ⟨cs, sub, apart, all, rfl⟩ := h
  have mem : ∀ c, c ∈ cs → c = u ∨ c = v := fun c hc => by simpa using sub c hc
  have same : ∀ c, c ∈ cs → c.defaults = u.defaults := fun c hc => by
    rcases mem c hc with rfl | rfl
    · rfl
    · exact e.symm
  match cs, mem, apart, same with
  | [], _, _, _ => simpa using all u
  | [c], mem, _, _ => simpa [Alt.join, Alt.meet, Alt.unit] using mem c (by simp)
  | c :: d :: _, _, apart, same =>
    exact ((List.pairwise_cons.1 apart).1 d (by simp)
      ((same c (by simp)).trans (same d (by simp)).symm)).elim

/-- `P` holds of what a place settles on, where it settles among `u` and `v`. -/
@[aontu] def Joined (u v : Alt) (P : Alt → Prop) : Prop :=
  When (u.defaults ≠ v.defaults) (P (u.meet v) ∧ P (v.meet u)) ∧
    When (u.defaults = v.defaults) (P u ∧ P v)

theorem Joined.settles {u v l : Alt} {P} (h : Joined u v P) (s : Settlement [u, v] l) : P l := by
  by_cases e : u.defaults = v.defaults
  · rcases settlement_alike s e with rfl | rfl
    · exact (h.2 e).1
    · exact (h.2 e).2
  · rcases settlement_two s e with rfl | rfl
    · exact (h.1 e).1
    · exact (h.1 e).2

/-- What is enough for a place with two defaults of one rank to come to a value: they agree on it. -/
theorem gives_two {ps j} (met : ¬ Unmet M E ps) (h : ∃ ws, Also (Means M (.alts E ps ws))
    (OnSome ws fun u => OnSome ws fun v => Also (¬ u.Stronger v ∧ ¬ v.Stronger u)
      ((OnAll ws fun w => w = u ∨ w = v ∨ u.Stronger w ∨ w.settled.Empty M E) ∧
        Joined u v fun l => Means M (.builds E l.settled (.value j)) ∧
          OnAll l.settled.parts fun p => Means M (.tries true E p j)))) :
    Means M (.gives E ps (.value j)) := by
  obtain ⟨ws, a, u, hu, v, hv, ⟨uv, vu⟩, rest, all⟩ := h
  have self : ∀ w : Alt, ¬ w.Stronger w := fun w ⟨_, h, _⟩ => Nat.lt_irrefl _ h
  refine .generation (.value (bs := [u, v]) met (.strongest a ⟨nofun, by simp [hu, hv], ?_⟩ ?_)
    (fun l s => (all.settles s).1) fun l s => (all.settles s).2)
  · simp [uv, vu, self]
  · intro w hw out weak i _
    simp only [List.mem_cons, List.not_mem_nil, or_false, not_or] at out
    exact (((rest w hw).resolve_left out.1).resolve_left out.2).resolve_left (weak u (.head _))
      |>.refuses i

/-- `StandsBy`, where two alternatives take defaults of one rank, and the datum fits both. -/
theorem stand_two {M E ps} (x : Data) (wf : x.WellFormed M.host) (alts : ∃ ws, Means M (.alts E ps ws))
    (all : ∀ ws, When (Means M (.alts E ps ws)) (OnAll ws fun w => OnAll w.settled.keys fun k =>
      When (w.settled.Declares k)
        (StandsBy M (⟨w.settled, k⟩ :: E) (M.standing E w.settled k) (x.under k))))
    (alive : ∀ ws, When (Means M (.alts E ps ws)) (OnSome ws fun w =>
      ¬ Means M (.holds false E w.settled x) ∧ w.settled.templates = []))
    (agree : ∀ ws, When (Means M (.alts E ps ws)) (OnSome ws fun u => OnSome ws fun v =>
      Also (u.defaults ≠ [] ∧ v.defaults ≠ [])
        ((OnAll ws fun w => w.defaults = [] ∨ w = u ∨ w = v ∨ w.settled.Barren M E) ∧
          ¬ Means M (.holds false E u.settled x) ∧ ¬ Means M (.holds false E v.settled x) ∧
          ¬ Means M (.holds false E (u.meet v).settled x) ∧
          ¬ Means M (.holds false E (v.meet u).settled x)))) : StandsBy M E ps x :=
  .mk alts (fun ws a w hw k h => all ws a w hw k (mem_keys h) h)
    (fun ws a => by
      obtain ⟨w, hw, h, t⟩ := alive ws a
      exact ⟨w, hw, ⟨x, wf, h⟩, .inl t⟩)
    (by
      rintro ⟨bs, ⟨a, s, _⟩, c, n⟩
      obtain ⟨u, _, v, _, _, rest, hu, hv, huv, hvu⟩ := agree _ a
      have two : ∀ b, b ∈ bs → b = u ∨ b = v := fun b hb => by
        rcases rest b (s.2.1 b hb) with h | h | h | h
        · exact ((c b hb).1 h).elim
        · exact .inl h
        · exact .inr h
        · obtain ⟨j, hj⟩ := (c b hb).2
          exact (h j ((holds_true).1 hj).1).elim
      obtain ⟨b, hb⟩ := List.exists_mem_of_ne_nil _ s.1
      have join : ∀ w, Alt.join [w] = w := fun w => by simp [Alt.join, Alt.meet, Alt.unit]
      by_cases e : ∀ c, c ∈ bs → c.defaults = b.defaults
      · have := n b ⟨[b], by simpa using hb, by simp, fun c hc => ⟨b, .head _, (e c hc).symm⟩,
          (join b).symm⟩ x wf
        rcases two b hb with rfl | rfl
        · exact hu this
        · exact hv this
      · simp only [Classical.not_forall] at e
        obtain ⟨c, hc, e⟩ := e
        have := n (b.meet c) ⟨[b, c], by simp [hb, hc], by simpa using fun h => e h.symm, fun d hd => by
          rcases two b hb with rfl | rfl <;> rcases two c hc with rfl | rfl <;>
            rcases two d hd with rfl | rfl <;> simp_all, by simp [Alt.join, Alt.meet, Alt.unit]⟩ x wf
        rcases two b hb with rfl | rfl <;> rcases two c hc with rfl | rfl
        · exact e rfl
        · exact huv this
        · exact hvu this
        · exact e rfl)

macro_rules
  | `(tactic| search) => `(tactic| first
    | (refine stand _ ?_ ?_ ?_ ?_ ?_ <;> aontu <;> search; done)
    | (refine gives_by ?_ ?_ <;> aontu <;> search; done)
    | (refine stand_two _ ?_ ?_ ?_ ?_ ?_ <;> aontu <;> search)
    | (refine gives_two ?_ ?_ <;> aontu <;> search))

/-! ## A required member that nothing fits -/

/-- The terms refuse every datum. -/
def Hollow (M : Setting) (E : Env) (ps : List Part) : Prop := ∀ j, Means M (.judges false E ps j)

/-- The alternative refuses every datum: its parts do, or a member it requires takes none. -/
@[aontu] def Alt.Unfit (M : Setting) (E : Env) (w : Alt) : Prop :=
  w.Empty M E ∨ OnSome w.keys fun k => Also (w.Requires k)
    ((∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs)) ∧
      Hollow M (⟨w, k⟩ :: E) (M.standing E w k))

theorem Alt.Unfit.refuses {w : Alt} (h : w.Unfit M E) (j) : Means M (.holds false E w j) := by
  rcases h with h | ⟨k, _, r, ⟨vs, a, b⟩, h⟩
  · exact h.refuses j
  · by_cases e : ∃ x, j.Member k x
    · obtain ⟨x, m⟩ := e; exact .container (.member m (h x))
    · exact .container (.missing r (fun x m => e ⟨x, m⟩) a b)

theorem hollow_by {ps} (h : ∃ ws, Also (Means M (.alts E ps ws)) (OnAll ws fun w =>
    w.settled.Unfit M E)) : Hollow M E ps := fun j => by
  obtain ⟨ws, a, b⟩ := h
  exact .conjunction (.refuses a fun w hw => (b w hw).refuses j)

/-- What is enough for terms to be broken, where no member is, for a `nil` is written in an arm. -/
theorem broken_hollow {ps} (h : ∃ ws, Also (Means M (.alts E ps ws)) (OnAll ws fun w =>
    ¬ M.Nils E w.settled ∧ w.settled.Unfit M E)) : Broken M E ps := by
  obtain ⟨ws, a, b⟩ := h
  exact .dead a fun w hw => .empty (fun j _ => (b w hw).2.refuses j) (b w hw).1

macro_rules
  | `(tactic| search) => `(tactic| first
    | (refine broken_by ?_ <;> aontu <;> search; done)
    | (refine broken_hollow ?_ <;> aontu <;> search)
    | (refine hollow_by ?_ <;> aontu <;> search))

/-! ## The verdict -/

theorem vet_incomplete_root {H : Host} {v : Val} {m : Mode} {j : Data} (p : Plainly [] v) (x y : Data)
    (s : StandsBy (one H [] v) [] (one H [] v).root x)
    (t : StandsBy (one H [] v j) [] (one H [] v j).root y)
    (n : ∀ w, When (Means (one H [] v j) (.alts [] (one H [] v j).root [w]))
      (¬ (one H [] v j).Nils [] w.settled)) (l : m.lenient = false)
    (c : Void (one H [] v j) [] (one H [] v j).root ∨
      m.fill = false ∧ ¬ Means (one H [] v) (.judges true [] (one H [] v).root j)) :
    Vet H m (doc [] v) j .incomplete :=
  .incomplete ((linked_iff p.quiet).2 rfl) ((linked_iff p.quiet).2 rfl) (usable_root p x s)
    (by rintro (h | ⟨w, a, b⟩ | ⟨_, h⟩)
        · exact h (usable_root p y t)
        · exact n w a b
        · exact h (graphHolds p.quiet))
    (by rintro (h | ⟨⟨d, g⟩, f⟩)
        · rw [l] at h; cases h
        · rcases c with c | ⟨f', a⟩
          · exact c.1 _ g
          · rcases f with f | f
            · rw [f'] at f; cases f
            · exact a f)

/-- Prove that the verdict is `incomplete`: the schema stands, alone and beside the data, and the two
come to nothing, or the schema does not admit the data as it is. `x` and `y` are as for `row_valid`. -/
macro "row_incomplete" "standing " x:term:max y:term:max : tactic => `(tactic| (
  refine vet_incomplete_root ?_ $x $y ?_ ?_ ?_ rfl ?_
  · plain
  · search
  · search
  · aontu
  · first
    | (refine .inr ⟨rfl, ?_⟩; aontu; done)
    | (refine .inl ?_; search)))

end Aontu
