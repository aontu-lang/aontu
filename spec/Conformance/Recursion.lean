import Conformance.Absence

/-!
# Recursive documents that stand

A recursive definition writes places without end, so that they stand is not shown one by one. `Kept`
is a family of terms that stand each for the next: `StandsTo I` reads down to such a family.
-/

namespace Aontu

variable {M : Setting} {E : Env} {I : Env → List Part → Prop}

/-- As `Stands`, but for the places of `I`, which are taken to stand. -/
inductive StandsTo (M : Setting) (I : Env → List Part → Prop) : Env → List Part → Prop
  | known {E ps} : I E ps → StandsTo M I E ps
  | mk {E ps} : (∃ ws, Means M (.alts E ps ws)) →
      (∀ ws, Means M (.alts E ps ws) → ∀ w, w ∈ ws → ∀ k, w.settled.Declares k →
        StandsTo M I (⟨w.settled, k⟩ :: E) (M.standing E w.settled k)) →
      (∀ ws, Means M (.alts E ps ws) → ∃ w, w ∈ ws ∧ Alive M E w.settled) →
      ¬ RankClash M E ps → StandsTo M I E ps

/-- Each place of the family stands where the places below it do. -/
def Kept (M : Setting) (I : Env → List Part → Prop) : Prop :=
  ∀ E ps, I E ps → (∃ ws, Means M (.alts E ps ws)) ∧
    (∀ ws, Means M (.alts E ps ws) → ∀ w, w ∈ ws → ∀ k, w.settled.Declares k →
      StandsTo M I (⟨w.settled, k⟩ :: E) (M.standing E w.settled k)) ∧
    (∀ ws, Means M (.alts E ps ws) → ∃ w, w ∈ ws ∧ Alive M E w.settled) ∧ ¬ RankClash M E ps

theorem StandsTo.parts {ps} (s : Kept M I) (h : StandsTo M I E ps) :
    (∃ ws, Means M (.alts E ps ws)) ∧
    (∀ ws, Means M (.alts E ps ws) → ∀ w, w ∈ ws → ∀ k, w.settled.Declares k →
      StandsTo M I (⟨w.settled, k⟩ :: E) (M.standing E w.settled k)) ∧
    (∀ ws, Means M (.alts E ps ws) → ∃ w, w ∈ ws ∧ Alive M E w.settled) ∧ ¬ RankClash M E ps := by
  cases h with
  | known h => exact s _ _ h
  | mk a b c d => exact ⟨a, b, c, d⟩

theorem StandsTo.whole {ps} (s : Kept M I) (b : Broken M E ps) : ¬ StandsTo M I E ps := by
  refine Broken.rec (M := M) (motive_1 := fun E ps _ => ¬ StandsTo M I E ps)
    (motive_2 := fun E w _ => Alive M E w → (∀ k, w.Declares k →
      StandsTo M I (⟨w, k⟩ :: E) (M.standing E w k)) → False) ?_ ?_ ?_ ?_ ?_ b
  · intro E ps ws a _ ih h
    obtain ⟨_, below, alive, _⟩ := h.parts s
    obtain ⟨w, hw, al⟩ := alive _ a
    exact ih w hw al (below _ a w hw)
  · intro E ps c h
    exact (h.parts s).2.2.2 c
  · intro E w n _ al _
    obtain ⟨j, wf, h⟩ := al.some
    exact h (n j wf)
  · intro E w k d _ _ ih _ below
    exact ih (below k d)
  · intro E w t _ b _ al _
    rcases al.template with h | ⟨k, h⟩
    · exact t h
    · exact h (b k)

variable {H : Host} {ds : List (String × Val)} {v : Val} {data : Option Data}

/-- As `StandsBy`, down to the family. -/
def StandsToBy (M : Setting) (I : Env → List Part → Prop) (E : Env) (ps : List Part) (_ : Data) :
    Prop := StandsTo M I E ps

/-- What `StandsTo.mk` asks, in the words the search reads. -/
theorem parts_by {ps} (x : Data) (wf : x.WellFormed M.host) (alts : ∃ ws, Means M (.alts E ps ws))
    (all : ∀ ws, When (Means M (.alts E ps ws)) (OnAll ws fun w => OnAll w.settled.keys fun k =>
      When (w.settled.Declares k)
        (StandsToBy M I (⟨w.settled, k⟩ :: E) (M.standing E w.settled k) (x.under k))))
    (alive : ∀ ws, When (Means M (.alts E ps ws)) (OnSome ws fun w =>
      ¬ Means M (.holds false E w.settled x) ∧ w.settled.templates = []))
    (agree : Agree M E ps x) : (∃ ws, Means M (.alts E ps ws)) ∧
      (∀ ws, Means M (.alts E ps ws) → ∀ w, w ∈ ws → ∀ k, w.settled.Declares k →
        StandsTo M I (⟨w.settled, k⟩ :: E) (M.standing E w.settled k)) ∧
      (∀ ws, Means M (.alts E ps ws) → ∃ w, w ∈ ws ∧ Alive M E w.settled) ∧ ¬ RankClash M E ps :=
  ⟨alts, fun ws a w hw k h => all ws a w hw k (mem_keys h) h,
    fun ws a => by
      obtain ⟨w, hw, h, t⟩ := alive ws a
      exact ⟨w, hw, ⟨x, wf, h⟩, .inl t⟩,
    agree.noClash wf⟩

theorem stand_to {ps} (x : Data) (wf : x.WellFormed M.host) (alts : ∃ ws, Means M (.alts E ps ws))
    (all : ∀ ws, When (Means M (.alts E ps ws)) (OnAll ws fun w => OnAll w.settled.keys fun k =>
      When (w.settled.Declares k)
        (StandsToBy M I (⟨w.settled, k⟩ :: E) (M.standing E w.settled k) (x.under k))))
    (alive : ∀ ws, When (Means M (.alts E ps ws)) (OnSome ws fun w =>
      ¬ Means M (.holds false E w.settled x) ∧ w.settled.templates = []))
    (agree : Agree M E ps x) : StandsToBy M I E ps x :=
  have ⟨a, b, c, d⟩ := parts_by x wf alts all alive agree
  .mk a b c d

macro_rules
  | `(tactic| seek_step) => `(tactic| (refine stand_to _ ?_ ?_ ?_ ?_ ?_))
macro_rules
  | `(tactic| seek) => `(tactic| (
      refine StandsTo.known ?_
      first | exact ⟨0, rfl⟩ | exact ⟨1, rfl⟩ | exact ⟨2, rfl⟩ | exact ⟨3, rfl⟩))

/-- As `usable_named`, for a document whose places reach a family that is kept. -/
theorem usable_kept (h : Plainly ds v) (s : Kept (one H ds v data) I) (x : Data)
    (root : StandsToBy (one H ds v data) I [] (one H ds v data).root x)
    (t : ∀ ws, When (Means (one H ds v data) (.alts [] (one H ds v data).root ws)) (OnAll ws fun w =>
      OnAll ds fun d => StandsToBy (one H ds v data) I [⟨w.settled, "%" ++ d.1⟩] [.term "" [] [] d.2]
        (x.under ("%" ++ d.1)))) : (one H ds v data).Usable := by
  have start : ∀ E ps, (one H ds v data).Starts E ps → StandsTo (one H ds v data) I E ps := by
    intro E ps a
    cases a with
    | root => exact root
    | body l a b _ c d =>
      cases a
      obtain ⟨rfl, rfl⟩ := lands_one h l
      exact t _ c _ d _ b
  exact {
    entry := ⟨_, rfl⟩
    formed := fun f F u => by
      refine h.formed rfl ?_
      cases u with
      | entry e => exact e
      | load _ _ _ _ e => exact e
    reads := fun M' d E ps w => by
      rw [(decides_iff h.quiet).1 d] at w ⊢
      suffices StandsTo (one H ds v data) I E ps from (this.parts s).1
      induction w with
      | start a => exact start _ _ a
      | member _ a b c ih => exact (ih.parts s).2.1 _ a _ b _ c
    whole := fun E ps a b => StandsTo.whole s b (start E ps a)
    leads := fun _ _ _ l => (no_link h.quiet l).elim
    names := fun _ _ d => (no_declares h.quiet d).elim }

/-! ## One family: the uses of a recursive name -/

/-- `q`, with the marks that `n` uses of a name clear, one in another. -/
def Part.used (q : Part) : Nat → Part
  | 0 => q
  | n + 1 => .clear .marks (q.used n)

/-- The places that hold only the name `n`, used in the text of names. -/
def UsesOf (n : String) (_ : Env) (ps : List Part) : Prop :=
  ∃ i, ps = [(Part.term "" [] [] (.name n)).used i]

/-- A name whose text refers to it is recursive. -/
theorem recursive_name {n b ks} (d : (n, b) ∈ ds) (u : b.Under ks (.name n)) :
    Target.Recursive (one H ds v data) (.name "" n) :=
  .single ⟨"", [], b, ks, _, .name .entry rfl d, u, .name⟩

end Aontu
