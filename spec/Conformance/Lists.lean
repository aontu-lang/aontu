import Conformance.Search
import Conformance.Nothing

/-!
# Lists, and places where three stand

How a list reads, what it admits and what it builds, item by item, each as an equivalence. A list is
read from its first item on, `n` being the position the rest starts at.
-/

namespace Aontu

variable {M : Setting} {E : Env} {f : String} {r : Place} {g : List (List Part)}

/-! ## How a list reads -/

/-- `ps` are the items of `xs`, which start at the position `n`, that hold one. -/
@[aontu] def ReadsItems (M : Setting) (E : Env) (f : String) (r : Place) (g : List (List Part))
    (w : Alt) : Nat → List Val → List Part → Prop
  | _, [], ps => ps = []
  | n, x :: xs, ps => ∃ vs, Also (Means M (.alts (⟨w, toString n⟩ :: E) [.term f r g x] vs))
      (∃ qs, Also (ReadsItems M E f r g w (n + 1) xs qs)
        ((¬ LeftOut vs ∧ ps = .term f r g x :: qs) ∨ (LeftOut vs ∧ ps = qs)))

theorem reads_items {w n xs ps} : ReadsItems M E f r g w n xs ps ↔
    ∃ (keep : Nat → Bool) (vss : Nat → List Alt),
      (∀ (i : Nat) x, xs[i]? = some x →
        Means M (.alts (⟨w, toString (n + i)⟩ :: E) [.term f r g x] (vss (n + i)))) ∧
      (∀ i, i < xs.length → (keep (n + i) = true ↔ ¬ LeftOut (vss (n + i)))) ∧
      ps = ((xs.zipIdx n).filter (keep ·.2)).map (.term f r g ·.1) := by
  classical
  induction xs generalizing n ps with
  | nil => simp [ReadsItems]
  | cons x xs ih =>
    simp only [ReadsItems, Also, ih]
    constructor
    · rintro ⟨vs, a, qs, ⟨keep, vss, b, c, rfl⟩, d⟩
      have other (i : Nat) : n + 1 + i ≠ n := by omega
      refine ⟨fun i => if i = n then decide (¬ LeftOut vs) else keep i,
        fun i => if i = n then vs else vss i, ?_, ?_, ?_⟩
      · rintro (_ | i) y h
        · cases h; simpa using a
        · have := b i y h
          simpa [other i, show n + (i + 1) = n + 1 + i by omega] using this
      · rintro (_ | i) h
        · simp
        · have := c i (by simpa using h)
          simpa [other i, show n + (i + 1) = n + 1 + i by omega] using this
      · have rest : (xs.zipIdx (n + 1)).filter (fun p => if p.2 = n then decide (¬ LeftOut vs) else keep p.2)
            = (xs.zipIdx (n + 1)).filter (keep ·.2) := by
          refine List.filter_congr fun p hp => ?_
          have := List.le_snd_of_mem_zipIdx hp
          simp [show p.2 ≠ n by omega]
        rcases d with ⟨e, rfl⟩ | ⟨e, rfl⟩ <;>
          simp only [e, not_true, not_false_eq_true, decide_true, decide_false] at rest <;>
          simp only [List.zipIdx_cons, List.filter_cons, e, not_true, not_false_eq_true, decide_true,
            decide_false, ite_true, Bool.false_eq_true, ite_false, List.map_cons] <;> rw [rest]
    · rintro ⟨keep, vss, a, b, rfl⟩
      refine ⟨vss n, by simpa using a 0 x rfl, _, ⟨keep, vss, fun i y h => ?_, fun i h => ?_, rfl⟩, ?_⟩
      · have := a (i + 1) y h
        rwa [show n + (i + 1) = n + 1 + i by omega] at this
      · have := b (i + 1) (by simpa using h)
        rwa [show n + (i + 1) = n + 1 + i by omega] at this
      · have := b 0 (by simp)
        simp only [Nat.add_zero] at this
        simp only [List.zipIdx_cons, List.filter_cons]
        by_cases e : LeftOut (vss n)
        · exact .inr ⟨e, by simp [show keep n = false by simpa [e] using this]⟩
        · exact .inl ⟨e, by simp [show keep n = true by simpa [e] using this]⟩

@[aontu] theorem alts_list {xs sp whole ws} :
    Means M (.alts E [.term f r g (.list xs sp whole)] ws) ↔
      ∃ ps, Also (ReadsItems M E f r g (.of (.list (xs.map (.term f r g)) (sp.map (.term f r g)) whole))
        0 xs ps) (ws = [.of (.list ps (sp.map (.term f r g)) whole)]) := by
  simp only [Also, reads_items, Nat.zero_add]
  constructor
  · intro h
    cases together h with
    | container q => cases q with
      | list a b => exact ⟨_, ⟨_, _, a, b, rfl⟩, rfl⟩
    | plain p => exact p.elim
    | meet e => cases e
    | or e => cases e
    | clear e => cases e
    | preference q | reference q | «seal» q | mark q | call q | generator q => cases q
  · rintro ⟨_, ⟨keep, vss, a, b, rfl⟩, rfl⟩
    exact .container (.list a b)

/-! ## What a list admits -/

/-- `P` holds of each item, with its key. -/
@[aontu] def EachItem (P : String → Data → Prop) : Nat → List Data → Prop
  | _, [] => True
  | n, x :: xs => P (toString n) x ∧ EachItem P (n + 1) xs

/-- `P` holds of some item, with its key. -/
@[aontu] def SomeItem (P : String → Data → Prop) : Nat → List Data → Prop
  | _, [] => False
  | n, x :: xs => P (toString n) x ∨ SomeItem P (n + 1) xs

theorem each_item {P n xs} : EachItem P n xs ↔ ∀ (i : Nat) x, xs[i]? = some x → P (toString (n + i)) x := by
  induction xs generalizing n with
  | nil => simp [EachItem]
  | cons x xs ih =>
    simp only [EachItem, ih]
    constructor
    · rintro ⟨a, b⟩ (_ | i) y h
      · cases h; exact a
      · have := b i y h; rwa [show n + 1 + i = n + (i + 1) by omega] at this
    · intro h
      refine ⟨h 0 x rfl, fun i y a => ?_⟩
      have := h (i + 1) y a
      rwa [show n + (i + 1) = n + 1 + i by omega] at this

theorem some_item {P n xs} : SomeItem P n xs ↔ ∃ (i : Nat) (x : _), xs[i]? = some x ∧ P (toString (n + i)) x := by
  have := each_item (P := fun k x => ¬ P k x) (n := n) (xs := xs)
  have not : EachItem (fun k x => ¬ P k x) n xs ↔ ¬ SomeItem P n xs := by
    clear this
    induction xs generalizing n with
    | nil => simp [EachItem, SomeItem]
    | cons x xs ih => simp [EachItem, SomeItem, ih]
  rw [not] at this
  have := not_congr this
  simpa using this

/-- The keys of a list of this length. -/
@[aontu] def positions (n : Nat) : List String := (List.range n).map toString

/-! The keys of short lists, written out. -/

@[aontu] theorem range_0 : List.range 0 = [] := rfl
@[aontu] theorem range_1 : List.range 1 = [0] := rfl
@[aontu] theorem range_2 : List.range 2 = [0, 1] := rfl
@[aontu] theorem range_3 : List.range 3 = [0, 1, 2] := rfl
@[aontu] theorem range_4 : List.range 4 = [0, 1, 2, 3] := rfl
@[aontu] theorem key_0 : toString (0 : Nat) = "0" := rfl
@[aontu] theorem key_1 : toString (1 : Nat) = "1" := rfl
@[aontu] theorem key_2 : toString (2 : Nat) = "2" := rfl
@[aontu] theorem key_3 : toString (3 : Nat) = "3" := rfl

theorem no_member {xs : List Data} {k} : (∀ x, ¬ (Data.list xs).Member k x) ↔ k ∉ positions xs.length := by
  simp only [member_list, positions, List.mem_map, List.mem_range, not_exists, not_and]
  constructor
  · rintro h i a rfl
    exact h _ i rfl (List.getElem?_eq_getElem a)
  · rintro h x i rfl a
    exact h i (List.getElem?_eq_some_iff.1 a).1 rfl

@[aontu] theorem holds_true_list {w xs} : Means M (.holds true E w (.list xs)) ↔
    OnAll w.parts (fun p => Means M (.tries true E p (.list xs))) ∧
    OnAll w.keys (fun k => When (w.Requires k) (When (k ∉ positions xs.length)
      (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (LeftOut vs)))) ∧
    EachItem (fun k x => Means M (.judges true (⟨w, k⟩ :: E) (M.standing E w k) x)) 0 xs := by
  rw [holds_true, each_item]
  simp only [no_member, Nat.zero_add]
  refine and_congr .rfl (and_congr .rfl ?_)
  constructor
  · exact fun h i x a => h _ _ (.list a)
  · rintro h k x m
    obtain ⟨i, rfl, a⟩ := member_list.1 m
    exact h i x a

@[aontu] theorem holds_false_list {w xs} : Means M (.holds false E w (.list xs)) ↔
    OnSome w.parts (fun p => Means M (.tries false E p (.list xs))) ∨
    OnSome w.keys (fun k => Also (w.Requires k) (Also (k ∉ positions xs.length)
      (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs)))) ∨
    SomeItem (fun k x => Means M (.judges false (⟨w, k⟩ :: E) (M.standing E w k) x)) 0 xs := by
  rw [holds_false, some_item]
  simp only [no_member, Nat.zero_add]
  refine or_congr .rfl (or_congr .rfl ?_)
  constructor
  · rintro ⟨k, x, m, h⟩
    obtain ⟨i, rfl, a⟩ := member_list.1 m
    exact ⟨i, x, a, h⟩
  · rintro ⟨i, x, a, h⟩; exact ⟨_, _, .list a, h⟩

attribute [aontu] Part.Shape

/-! ## What a list builds -/

@[aontu] theorem builds_list {w xs} : Means M (.builds E w (.value (.list xs))) ↔
    w.HasLit (.list xs) ∨ w.HasList ∧
      OnAll w.keys (fun k => When (w.Declares k) (k ∈ positions xs.length)) ∧
      EachItem (fun k x => Means M (.leaves E w k (.value x))) 0 xs := by
  rw [each_item]
  simp only [Nat.zero_add]
  constructor
  · intro m
    cases m.last with
    | generation q => cases q with
      | lit h => exact .inl h
      | list a b c =>
        refine .inr ⟨a, fun k _ h => ?_, c⟩
        obtain ⟨i, lt, rfl⟩ := b k h
        exact List.mem_map.2 ⟨i, List.mem_range.2 lt, rfl⟩
    | _ q => cases q
  · rintro (h | ⟨a, b, c⟩)
    · exact .generation (.lit h)
    · refine .generation (.list a (fun k h => ?_) c)
      obtain ⟨i, lt, rfl⟩ := List.mem_map.1 (b k (mem_keys h) h)
      exact ⟨i, List.mem_range.1 lt, rfl⟩

@[aontu] theorem empty_map {fs} : (Data.map fs).IsEmpty ↔ fs = [] := by simp [Data.IsEmpty]
@[aontu] theorem empty_list {xs} : (Data.list xs).IsEmpty ↔ xs = [] := by simp [Data.IsEmpty]
@[aontu] theorem empty_num {x} : ¬ (Data.num x).IsEmpty := by simp [Data.IsEmpty]
@[aontu] theorem empty_str {x} : ¬ (Data.str x).IsEmpty := by simp [Data.IsEmpty]
@[aontu] theorem empty_bool {x} : ¬ (Data.bool x).IsEmpty := by simp [Data.IsEmpty]
@[aontu] theorem empty_null : ¬ Data.null.IsEmpty := by simp [Data.IsEmpty]

/-! ## Three terms at one place -/

/-- Three terms are met, one after the other two, whichever is the one. -/
@[aontu] theorem alts_three {p q s ws} : Means M (.alts E [p, q, s] ws) ↔
    ∃ us, Also (Means M (.alts E [p] us)) (∃ vs, Also (Means M (.alts E [q] vs))
      (∃ xs, Also (Means M (.alts E [s] xs)) (ws ∈ [
        Alt.meets us (Alt.meets vs xs), Alt.meets us (Alt.meets xs vs),
        Alt.meets vs (Alt.meets us xs), Alt.meets vs (Alt.meets xs us),
        Alt.meets xs (Alt.meets us vs), Alt.meets xs (Alt.meets vs us)]))) := by
  simp only [Also, List.mem_cons, List.not_mem_nil, or_false]
  constructor
  · intro h
    obtain ⟨a, b, cs, us, vs, perm, hu, hv, rfl⟩ := together h
    have len := perm.length_eq
    obtain ⟨c, rfl⟩ : ∃ c, cs = [c] := by
      match cs, len with | [c], _ => exact ⟨c, rfl⟩
    obtain ⟨xs, ys, hx, hy, e⟩ := alts_two.1 hv
    have ha : a ∈ [p, q, s] := perm.subset (.head _)
    simp only [List.mem_cons, List.not_mem_nil, or_false] at ha
    have pair {x y z : Part} (h : [y, z].Perm [x, s]) : (y = x ∧ z = s) ∨ (y = s ∧ z = x) := by
      have hy : y ∈ [x, s] := h.subset (.head _)
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hy
      rcases hy with rfl | rfl
      · exact .inl ⟨rfl, by simpa using h⟩
      · exact .inr ⟨rfl, by simpa using h.trans (List.Perm.swap _ _ _)⟩
    rcases ha with rfl | rfl | rfl
    · rcases pair (by simpa using perm) with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;> rcases e with rfl | rfl
      · exact ⟨_, hu, _, hx, _, hy, by simp⟩
      · exact ⟨_, hu, _, hx, _, hy, by simp⟩
      · exact ⟨_, hu, _, hy, _, hx, by simp⟩
      · exact ⟨_, hu, _, hy, _, hx, by simp⟩
    · rcases pair (by simpa using perm.trans (List.Perm.swap _ _ _)) with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;>
        rcases e with rfl | rfl
      · exact ⟨_, hx, _, hu, _, hy, by simp⟩
      · exact ⟨_, hx, _, hu, _, hy, by simp⟩
      · exact ⟨_, hy, _, hu, _, hx, by simp⟩
      · exact ⟨_, hy, _, hu, _, hx, by simp⟩
    · have m : [a, b, c].Perm [a, p, q] := perm.trans
        (((List.Perm.swap a q []).cons p).trans (List.Perm.swap a p [q]))
      have m : [b, c].Perm [p, q] := by simpa using m
      have hb : b ∈ [p, q] := m.subset (.head _)
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hb
      rcases hb with rfl | rfl
      · obtain rfl : c = q := by simpa using m
        rcases e with rfl | rfl
        · exact ⟨_, hx, _, hy, _, hu, by simp⟩
        · exact ⟨_, hx, _, hy, _, hu, by simp⟩
      · obtain rfl : c = p := by simpa using m.trans (List.Perm.swap _ _ _)
        rcases e with rfl | rfl
        · exact ⟨_, hy, _, hx, _, hu, by simp⟩
        · exact ⟨_, hy, _, hx, _, hu, by simp⟩
  · rintro ⟨us, hu, vs, hv, xs, hx, h⟩
    have three {a b c as bs cs} (ha : Means M (.alts E [a] as)) (hb : Means M (.alts E [b] bs))
        (hc : Means M (.alts E [c] cs)) (perm : [a, b, c].Perm [p, q, s]) :
        Means M (.alts E [p, q, s] (Alt.meets as (Alt.meets bs cs))) :=
      .conjunction (.order perm (.conjunction (.more ha (.conjunction (.more hb hc)))))
    have s1 {a b c : Part} : [a, b, c].Perm [b, a, c] := .swap _ _ _
    have s2 {a b c : Part} : [a, b, c].Perm [a, c, b] := .cons _ (.swap _ _ _)
    rcases h with rfl | rfl | rfl | rfl | rfl | rfl
    · exact three hu hv hx (.refl _)
    · exact three hu hx hv s2
    · exact three hv hu hx s1
    · exact three hv hx hu (s2.trans s1)
    · exact three hx hu hv (s1.trans s2)
    · exact three hx hv hu (s1.trans (s2.trans s1))

/-! ## Where a template stands -/

/-- The first key of a datum, and what it holds there. -/
@[aontu] def Data.first : Data → String × Data
  | .map ((k, x) :: _) => (k, x)
  | .list (x :: _) => ("0", x)
  | _ => ("0", .null)

/-- `stand`, for terms that may write a template: at the first key of the datum it stands by itself. -/
theorem stand_first {M E ps} (x : Data) (wf : x.WellFormed M.host) (alts : ∃ ws, Means M (.alts E ps ws))
    (all : ∀ ws, When (Means M (.alts E ps ws)) (OnAll ws fun w => OnAll w.settled.keys fun k =>
      When (w.settled.Declares k)
        (StandsBy M (⟨w.settled, k⟩ :: E) (M.standing E w.settled k) (x.under k))))
    (alive : ∀ ws, When (Means M (.alts E ps ws)) (OnSome ws fun w =>
      ¬ Means M (.holds false E w.settled x) ∧ (w.settled.templates = [] ∨
        StandsBy M (⟨w.settled, x.first.1⟩ :: E) w.settled.templates x.first.2)))
    (agree : Agree M E ps x) : StandsBy M E ps x :=
  .mk alts (fun ws a w hw k h => all ws a w hw k (mem_keys h) h)
    (fun ws a => by
      obtain ⟨w, hw, h, t⟩ := alive ws a
      exact ⟨w, hw, ⟨x, wf, h⟩, t.imp_right fun t => ⟨_, t.whole⟩⟩)
    (agree.noClash wf)

/-! ## A search that does not go back

`search` tries every rule at every step, so a claim it cannot prove costs it more at each level. This
one takes the rule that fits the claim and keeps to it, but for the two sides of an `∨`. -/

/-- Take the one step that fits the claim. -/
syntax "seek_step" : tactic
macro_rules
  | `(tactic| seek_step) => `(tactic| first
    | (refine stand_first _ ?_ ?_ ?_ ?_ ?_)
    | (refine broken_by ?_)
    | (refine unfilled_by ?_ ?_ ?_ ?_)
    | (refine void_by ?_)
    | (refine gives_by ?_ ?_))

/-- Pass where the goal names no term, so that it is about numbers and data alone. -/
elab "about_data" : tactic => do
  let goal ← Lean.instantiateMVars (← Lean.Elab.Tactic.getMainTarget)
  if goal.hasExprMVar || (goal.find? fun e => e.isConstOf ``Part || e.isConstOf ``Val ||
      e.isConstOf ``Setting || e.isConstOf ``False).isSome then
    throwError "the goal names a term"

/-- `search`, keeping to each step it takes. -/
syntax "seek" : tactic
macro_rules
  | `(tactic| seek) => `(tactic| first
    | exact trivial
    | exact rfl
    | (about_data; intros; grind)
    | (refine And.intro ?_ ?_ <;> seek)
    | (refine Or.inl ?_; seek; done)
    | (refine Or.inr ?_; seek; done)
    | (apply Exists.intro; seek; done)
    | (seek_step <;> aontu <;> seek))

/-- `row_outputs`, by `seek`. -/
macro "row_builds" d:term:max "standing " x:term:max : tactic => `(tactic| (
  refine outputs ?_ (usable_root ?_ $x ?_) $d ?_ ?_
  · plain
  · plain
  · seek
  · seek
  · repeat (first | exact rfl | constructor)))

/-- `row_fails`, by `seek`. -/
macro "row_breaks" : tactic => `(tactic| (
  refine fails ?_ (.inl (unusable ?_))
  · plain
  · seek))

/-- `row_nothing`, by `seek`. -/
macro "row_withholds" : tactic => `(tactic| (
  refine fails ?_ (.inr (And.left (?_ : Void _ _ _)))
  · plain
  · seek))

end Aontu
