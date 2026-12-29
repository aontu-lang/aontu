import Conformance.Calls
import Conformance.Seals

/-!
# Generators, read backwards

`each`, `filter`, `pack`, `apply`, `emit`, `at` and `maybe`, over a source written as a list or a map
of literals. The members of such a source are read once, and a generator is then its template at each
of them, one after another.
-/

namespace Aontu

variable {M : Setting} {E : Env} {f : String} {r : Place} {g : List (List Part)} {ws : List Alt}
variable {p : Part} {d : Data} {w : Alt} {xs : List (String × Data)}

/-! ## The members of a source -/

/-- What stands for a member of a source in an instance. -/
@[aontu] def handed (xs : List (String × Data)) : List (String × List Part) :=
  xs.map fun x => (x.1, [.term "" [] [] (.lit x.2)])

theorem hands_scalar (s : d.Scalar) {ps qs} (one : ∃ f r g, ps = [Part.term f r g (.lit d)]) :
    Hands M (Means M) E ps qs ↔ qs = [.term "" [] [] (.lit d)] := by
  obtain ⟨f, r, g, rfl⟩ := one
  constructor
  · intro h
    cases h with
    | value _ _ a => cases (gives_scalar s).1 a; rfl
    | default a b c => cases (alts_scalar s).1 a; cases List.mem_singleton.1 b; simp [Alt.of] at c
    | valueless a => cases (gives_scalar s).1 a
  · rintro rfl
    exact .value ((alts_scalar s).2 rfl) (by simp [Alt.of]) ((gives_scalar s).2 rfl)

/-- Two lists in one strict order that have the same members are the same. -/
theorem sorted_unique {ks ls : List String} (a : ks.Pairwise (· < ·)) (b : ls.Pairwise (· < ·))
    (h : ∀ k, k ∈ ks ↔ k ∈ ls) : ks = ls := by
  induction ks generalizing ls with
  | nil =>
    cases ls with
    | nil => rfl
    | cons l ls => exact absurd ((h l).2 (.head _)) (by simp)
  | cons k ks ih =>
    cases ls with
    | nil => exact absurd ((h k).1 (.head _)) (by simp)
    | cons l ls =>
      simp only [List.pairwise_cons] at a b
      have e : k = l := by
        rcases List.mem_cons.1 ((h k).1 (.head _)) with e | m
        · exact e
        · rcases List.mem_cons.1 ((h l).2 (.head _)) with e | n
          · exact e.symm
          · exact (String.lt_irrefl _ (String.lt_trans (b.1 _ m) (a.1 _ n))).elim
      subst e
      refine congrArg _ (ih a.2 b.2 fun x => ?_)
      have := h x
      simp only [List.mem_cons] at this
      constructor
      · intro m
        rcases this.1 (.inr m) with rfl | m'
        · exact (String.lt_irrefl _ (a.1 _ m)).elim
        · exact m'
      · intro m
        rcases this.2 (.inr m) with rfl | m'
        · exact (String.lt_irrefl _ (b.1 _ m)).elim
        · exact m'

/-- The source reads as one alternative that can stand, and its members are the scalars `xs`. -/
structure Part.Source (M : Setting) (E : Env) (p : Part) (w : Alt) (xs : List (String × Data)) : Prop where
  one : ∀ ws, Means M (.alts E [p] ws) ↔ ws = [w]
  holding : w.Holding M E xs
  plain : ∀ q, q ∈ w.parts → q.Plain ∧ q ≠ .absent
  kind : w.HasMap ∨ w.HasList
  ordered : w.Ordered (xs.map (·.1))
  unique : ∀ ks, w.Ordered ks → (∀ k, k ∈ ks ↔ k ∈ xs.map (·.1)) → ks = xs.map (·.1)
  lives : ∃ j, j.WellFormed M.host ∧ ¬ Means M (.holds false E w j)

theorem Part.Source.only (s : p.Source M E w xs) {u} : Only M (Means M) E p u ↔ u = w := by
  constructor
  · rintro ⟨a, b, _⟩; cases (s.one _).1 a; exact List.mem_singleton.1 b
  · rintro rfl; exact .mk ((s.one _).2 rfl) (.head _) (by simp +contextual)

theorem Part.Source.ready (s : p.Source M E w xs) : ¬ w.Waits ∧ ¬ w.Absent := by
  refine ⟨fun ⟨q, a, b⟩ => b (s.plain q a).1, fun ⟨a, b⟩ => ?_⟩
  obtain ⟨q, hq⟩ := List.exists_mem_of_ne_nil _ a
  exact (s.plain q hq).2 (b q hq)

theorem Part.Source.members (s : p.Source M E w xs) {ms} :
    Means M (.members E p ms) ↔ ms = handed xs := by
  have hold := s.holding
  have declares {k} : w.Declares k ↔ k ∈ xs.map (·.1) := by
    constructor
    · intro d; obtain ⟨x, m⟩ := hold.only k d; exact List.mem_map.2 ⟨_, m, rfl⟩
    · intro m; obtain ⟨⟨_, x⟩, m', rfl⟩ := List.mem_map.1 m; exact (hold.requires m').declares
  have hand {k x} (m : (k, x) ∈ xs) {qs} :
      Hands M (Means M) (⟨w, k⟩ :: E) (M.standing E w k) qs ↔ qs = [.term "" [] [] (.lit x)] := by
    obtain ⟨f, r, g, _, e⟩ := hold.stand m
    exact hands_scalar (hold.ready _ _ m).1 ⟨f, r, g, e⟩
  constructor
  · intro h
    cases h.last with
    | generator q => cases q with
      | members a _ c d e h =>
        rename_i o
        cases s.only.1 a
        rw [hold.settled] at d h
        have keys : ms.map Prod.fst = xs.map (·.1) := by
          refine s.unique _ c fun k => ?_
          rw [e, declares]
          refine ⟨(·.1), fun m => ⟨m, ?_⟩⟩
          obtain ⟨⟨_, x⟩, m', rfl⟩ := List.mem_map.1 m
          rw [(hold.leaves m').1 (d _ (declares.2 m))]; simp
        refine List.ext_getElem (by simpa [handed] using congrArg List.length keys) fun i a b => ?_
        have l : i < xs.length := by simpa [handed] using b
        have k : ms[i].1 = xs[i].1 := by
          have := congrArg (·[i]?) keys; simpa [a, l] using this
        have m : Hands M (Means M) (⟨w, ms[i].1⟩ :: E) (M.standing E w ms[i].1) ms[i].2 :=
          h _ _ (List.getElem_mem a)
        have mem : (ms[i].1, xs[i].2) ∈ xs := by rw [k]; exact List.getElem_mem l
        rw [hand mem] at m
        simp only [handed, List.getElem_map]
        exact Prod.ext k m
    | _ q => cases q
  · rintro rfl
    classical
    have fst : (handed xs).map Prod.fst = xs.map (·.1) := by simp [handed, Function.comp_def]
    refine .generator (.members (o := fun k => if h : ∃ x, (k, x) ∈ xs then .value h.choose else .absent)
      (s.only.2 rfl) s.ready.1 (by rw [fst]; exact s.ordered) (fun k d => ?_) (fun k => ?_) ?_)
    · rw [hold.settled]
      have h := hold.only k d
      simp only [h, dite_true]
      exact (hold.leaves h.choose_spec).2 rfl
    · rw [fst, declares]
      refine ⟨fun m => ⟨m, ?_⟩, (·.1)⟩
      obtain ⟨⟨_, x⟩, m', rfl⟩ := List.mem_map.1 m
      simp only [show ∃ y, (_, y) ∈ xs from ⟨x, m'⟩, dite_true]; simp
    · intro k qs m
      rw [hold.settled]
      simp only [handed, List.mem_map, Prod.mk.injEq] at m
      obtain ⟨⟨_, x⟩, m, rfl, rfl⟩ := m
      exact (hand m).2 rfl

/-- The source is a list of literals, or a map of literals in the order of its keys. -/
@[aontu] def Val.IsSource (H : Host) : Val → Prop
  | .list vs none _ => OnAll vs (Val.IsReady H)
  | .map fs none => (OnAll fs fun x => x.2.1 = false ∧ x.2.2.IsReady H) ∧
      (fs.map (·.1)).Pairwise (· < ·)
  | _ => False

/-- It is a map. -/
@[aontu] def Val.IsMap : Val → Prop
  | .map _ _ => True
  | _ => False

/-- The members it writes. -/
@[aontu] def Val.holds : Val → List (String × Data)
  | .list vs _ _ => (vs.zipIdx.map fun x => (toString x.2, x.1.datum))
  | .map fs _ => fs.map fun x => (x.1, x.2.2.datum)
  | _ => []

theorem range_unique {ks ls : List String} (a : ks = (List.range ks.length).map toString)
    (b : ls = (List.range ls.length).map toString) (h : ∀ k, k ∈ ks ↔ k ∈ ls) : ks = ls := by
  have less {ks ls : List String} (a : ks = (List.range ks.length).map toString)
      (b : ls = (List.range ls.length).map toString) (h : ∀ k, k ∈ ks → k ∈ ls) :
      ks.length ≤ ls.length := by
    rcases Nat.lt_or_ge ls.length ks.length with l | l
    · have m : toString ls.length ∈ ks := by
        rw [a]; exact List.mem_map.2 ⟨_, List.mem_range.2 l, rfl⟩
      have m := h _ m
      rw [b] at m
      obtain ⟨i, hi, e⟩ := List.mem_map.1 m
      have := position_injective e
      simp only [List.length_map, List.length_range, List.mem_range] at hi this; omega
    · exact l
  rw [a, b, Nat.le_antisymm (less a b fun k => (h k).1) (less b a fun k => (h k).2)]

/-- What it reads as. -/
@[aontu] def Val.heldAs (f : String) (r : Place) (g : List (List Part)) : Val → Alt
  | .list vs _ whole => Alt.listing f r g (vs.map Val.datum) whole
  | .map fs _ => Alt.record f r g (fs.map fun x => (x.1, x.2.2.datum))
  | _ => .unit

theorem source {v : Val} (sent : M.sent = []) (h : v.IsSource M.host) :
    ∃ w, (Part.term f r g v).Source M E w v.holds ∧ (w.HasMap ↔ v.IsMap) ∧
      (w.HasList ↔ ¬ v.IsMap) ∧ w = v.heldAs f r g := by
  match v, h with
  | .list vs none whole, h =>
    have ready : ∀ d, d ∈ vs.map Val.datum → d.Scalar ∧ d.WellFormed M.host := by
      simp only [List.mem_map]; rintro _ ⟨v, hv, rfl⟩; exact (h v hv).scalar
    have e : (Val.list vs none whole).holds = numbered (vs.map Val.datum) := by
      simp [Val.holds, numbered, List.zipIdx_map, Function.comp_def]
    have keys : (numbered (vs.map Val.datum)).map (·.1) =
        (List.range (numbered (vs.map Val.datum)).length).map toString := by
      simp only [numbered, List.map_map, Function.comp_def, List.length_map, List.length_zipIdx]
      refine List.ext_getElem (by simp) fun i a b => by simp
    have hold := holding_list (E := E) (f := f) (r := r) (g := g) (whole := whole) sent ready
    refine ⟨Alt.listing f r g (vs.map Val.datum) whole, ⟨fun _ => alts_flat h, e ▸ hold, ?_,
      .inr ⟨_, _, _, .head _⟩, ?_, ?_, ⟨.list (vs.map Val.datum), .list fun x hx => (ready x hx).2, ?_⟩⟩,
      by simp [Alt.HasMap, Alt.listing, Alt.of, Val.IsMap],
      by simp [Alt.HasList, Alt.listing, Alt.of, Val.IsMap], rfl⟩
    · simp only [Alt.listing, Alt.of, List.mem_singleton]; rintro _ rfl; exact ⟨trivial, nofun⟩
    · rw [e]; exact .inr ⟨⟨_, _, _, .head _⟩, by simpa using keys⟩
    · rw [e]
      rintro ks (⟨m, _⟩ | ⟨_, a⟩) k
      · obtain ⟨_, _, m⟩ := m; simp [Alt.listing, Alt.of] at m
      · exact range_unique a (by simpa using keys) k
    · exact hold.lives_list ⟨_, rfl, by simp, by simp⟩
  | .map fs none, ⟨h, o⟩ =>
    have e : fs.map (fun x => (x.1, x.2.1, Part.term f r g x.2.2)) =
        (fs.map fun x => (x.1, x.2.2.datum)).map fun x => (x.1, false, .term f r g (.lit x.2)) := by
      rw [List.map_map]
      refine List.map_congr_left fun x hx => ?_
      obtain ⟨a, b⟩ := h x hx
      simp only [Function.comp, a, ← b.eq]
    have ready : ∀ k d, (k, d) ∈ (fs.map fun x => (x.1, x.2.2.datum)) →
        d.Scalar ∧ d.WellFormed M.host := by
      simp only [List.mem_map, Prod.mk.injEq]
      rintro _ _ ⟨x, hx, rfl, rfl⟩; exact (h x hx).2.scalar
    have keys : (fs.map fun x => (x.1, x.2.2.datum)).map (·.1) = fs.map (·.1) := by
      simp [Function.comp_def]
    have nodup : ((fs.map fun x => (x.1, x.2.2.datum)).map (·.1)).Nodup := by
      rw [keys]; exact o.imp (by rintro a _ l rfl; exact String.lt_irrefl _ l)
    have hold := holding_map (E := E) (f := f) (r := r) (g := g) sent nodup ready
    refine ⟨Alt.record f r g (fs.map fun x => (x.1, x.2.2.datum)), ⟨fun ws => ?_, hold, ?_,
      .inl ⟨_, _, .head _⟩, .inl ⟨⟨_, _, .head _⟩, keys ▸ o⟩, ?_,
      ⟨.map (fs.map fun x => (x.1, x.2.2.datum)), .map nodup fun k x m => (ready k x m).2, ?_⟩⟩,
      by simp [Alt.HasMap, Alt.record, Alt.of, Val.IsMap],
      by simp [Alt.HasList, Alt.record, Alt.of, Val.IsMap], rfl⟩
    · rw [alts_map, e]; rfl
    · simp only [Alt.record, Alt.of, List.mem_singleton]; rintro _ rfl; exact ⟨trivial, nofun⟩
    · rintro ks (⟨_, a⟩ | ⟨m, _⟩) k
      · exact sorted_unique a (keys ▸ o) k
      · obtain ⟨_, _, _, m⟩ := m; simp [Alt.record, Alt.of] at m
    · refine hold.lives (fun p m => ?_) fun k x => member_map
      simp only [Alt.record, Alt.of, List.mem_singleton] at m
      subst m; exact fun n => tries_map_not.1 n ⟨_, rfl⟩

/-! ## The rules of a call on a source -/

/-- What is left of the rules for a call of `h` on a source: no rule that refuses the source holds. -/
theorem Part.Source.needed (s : p.Source M E w xs) :
    ¬ Comes M (Means M) E p .broken ∧
    (∀ us, Means M (.alts E [p] us) → (¬ ∃ u, us = [u] ∧ u.Absent) ∧ ¬ ∃ u, u ∈ us ∧ u.Waits) := by
  constructor
  · intro c
    cases c with
    | broken _ a b =>
      cases (s.one _).1 a
      obtain ⟨j, wf, n⟩ := s.lives
      have := b _ (.head _) j wf
      rw [s.holding.settled] at this; exact n this
  · intro us a
    cases (s.one _).1 a
    exact ⟨by rintro ⟨u, e, h⟩; cases e; exact s.ready.2 h,
      by rintro ⟨u, e, h⟩; cases List.mem_singleton.1 e; exact s.ready.1 h⟩

/-- Only a rule of generators says how a call of one reads. -/
def Fn.makers : List Fn := [.each, .pack, .filter, .emit, .apply, .at_, .maybe]

theorem alts_maker {h as} (m : h ∈ Fn.makers) (k : Means M (.alts E [.term f r g (.call h as)] ws)) :
    GeneratorRule M (Means M) (.alts E [.term f r g (.call h as)] ws) := by
  simp only [Fn.makers, List.mem_cons, List.not_mem_nil, or_false] at m
  rcases m with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  · cases together k with
    | generator q => exact q
    | plain p => simp [Part.Plain, Fn.checks] at p
    | meet e | or e | clear e => cases e
    | container q | preference q | reference q | «seal» q | mark q | call q =>
      cases q <;> simp_all [Fn.OnValues, Fn.isCited, Fn.isComponent]

/-- Take the last rule of a call on a source, and close the cases of the rules that refuse one. -/
local macro "last_call" s:ident k:ident : tactic => `(tactic| (
  have q := alts_maker (by decide) $k
  clear $k
  cases q
  case broken =>
    have a := ‹Fn.Needs _ _ _›
    simp [Fn.Needs] at a; subst a
    exact ((Part.Source.needed $s).1 ‹_›).elim
  case unread =>
    have a := ‹Fn.Needs _ _ _›
    simp [Fn.Needs] at a; subst a
    have b := (Part.Source.needed $s).2 _ ‹_›
    rcases ‹(_ ∧ _) ∨ (_ ∧ _)› with ⟨c, _⟩ | ⟨c, _⟩
    · exact (b.1 c).elim
    · exact (b.2 c).elim
  case noSource =>
    cases (Part.Source.only $s).1 ‹_›
    rcases (Part.Source.kind $s) with k | k <;> contradiction
  case choice =>
    have a := ‹_ ≠ _›
    have b := (Part.Source.one $s _).1 ‹_›
    simp_all))

/-! ## Lists made -/

/-- What an instance `e`, whose reading is `vs`, makes. -/
@[aontu] def Alt.made (flat : Prop) (e : Part) : List Alt → List Part → Prop
  | [v], qs => ((¬ flat ∨ ¬ v.HasList) ∧ qs = [e]) ∨
      (flat ∧ ∃ xs, Also (∃ sp whole, v.parts = [.list xs sp whole]) (qs = xs))
  | _, qs => qs = [e]

/-- Make the items of each instance in turn, and `P` holds of them all. -/
@[aontu] def Listing (M : Setting) (E : Env) (c : Part) (flat : Prop) :
    Nat → List Part → (List Part → Prop) → Prop
  | _, [], P => P []
  | n, e :: es, P => ∃ qs, Also (∃ vs, Also (Means M (.alts (.item c n :: E) [e] vs))
      (Also (LeftOut vs) (qs = []) ∨ Also (¬ LeftOut vs) (Alt.made flat e vs qs)))
      (Listing M E c flat (n + qs.length) es fun rest => P (qs ++ rest))

theorem makes {c flat n e qs} : Makes M (Means M) E c flat n e qs ↔
    ∃ vs, Also (Means M (.alts (.item c n :: E) [e] vs))
      (Also (LeftOut vs) (qs = []) ∨ Also (¬ LeftOut vs) (Alt.made flat e vs qs)) := by
  constructor
  · intro h
    cases h with
    | spared a b => exact ⟨_, a, .inl ⟨b, rfl⟩⟩
    | @item _ _ _ _ _ vs a b c =>
      refine ⟨_, a, .inr ⟨b, ?_⟩⟩
      match vs, c with
      | [], _ => rfl
      | [v], c =>
        by_cases l : flat
        · exact .inl ⟨.inr (c l v rfl), rfl⟩
        · exact .inl ⟨.inl l, rfl⟩
      | _ :: _ :: _, _ => rfl
    | splice a b c d => exact ⟨_, b, .inr ⟨c, .inr ⟨a, _, ⟨_, _, d⟩, rfl⟩⟩⟩
  · rintro ⟨vs, a, ⟨b, rfl⟩ | ⟨b, c⟩⟩
    · exact .spared a b
    · match vs, a, b, c with
      | [], a, b, c => cases c; exact .item a b (by simp)
      | [v], a, b, .inl ⟨h, d⟩ =>
        cases d; exact .item a b (by rintro l _ e; cases e; exact h.resolve_left (fun n => n l))
      | [v], a, b, .inr ⟨l, _, ⟨_, _, h⟩, d⟩ => cases d; exact .splice l a b h
      | _ :: _ :: _, a, b, c => cases c; exact .item a b (by simp)

/-- `Lists`, whose first item is at the position `n`. -/
def ListsAt (M : Setting) (E : Env) (c : Part) (flat : Prop) (n : Nat) (es : List Part)
    (qss : List (List Part)) : Prop :=
  qss.length = es.length ∧ ∀ (i : Nat) e qs, es[i]? = some e → qss[i]? = some qs →
    Makes M (Means M) E c flat (n + (qss.take i).flatten.length) e qs

theorem listing {c flat n es P} : Listing M E c flat n es P ↔
    ∃ qss, ListsAt M E c flat n es qss ∧ P qss.flatten := by
  induction es generalizing n P with
  | nil =>
    constructor
    · intro h; exact ⟨[], ⟨rfl, by simp⟩, h⟩
    · rintro ⟨qss, ⟨l, _⟩, p⟩; cases qss <;> simp_all [Listing]
  | cons e es ih =>
    simp only [Listing, ← makes]
    simp only [Also, ih]
    constructor
    · rintro ⟨qs, a, qss, ⟨l, b⟩, p⟩
      refine ⟨qs :: qss, ⟨by simp [l], ?_⟩, by simpa using p⟩
      rintro (_ | i) x y hx hy
      · cases hx; cases hy; simpa using a
      · have := b i x y hx hy; simpa [Nat.add_assoc] using this
    · rintro ⟨qss, ⟨l, a⟩, p⟩
      cases qss with
      | nil => simp at l
      | cons qs qss =>
        refine ⟨qs, by simpa using a 0 e qs rfl rfl, qss, ⟨by simpa using l, ?_⟩, by simpa using p⟩
        intro i x y hx hy
        have := a (i + 1) x y hx hy; simpa [Nat.add_assoc] using this

theorem lists {c flat es P} : (∃ qs, Lists M (Means M) E c flat es qs ∧ P qs) ↔
    Listing M E c flat 0 es P := by
  rw [listing]
  constructor
  · rintro ⟨_, ⟨l, a⟩, p⟩; exact ⟨_, ⟨l, by simpa using a⟩, p⟩
  · rintro ⟨qss, ⟨l, a⟩, p⟩; exact ⟨_, .mk l (by simpa using a), p⟩

/-! ## The calls -/

section
variable {v t k c : Val} (sent : M.sent = []) (h : v.IsSource M.host)
include sent h

/-- `each` is the template at each member. -/
@[aontu] theorem alts_each : Means M (.alts E [.term f r g (.call .each [v, t])] ws) ↔
    Listing M E (.term f r g (.call .each [v, t])) False 0
      ((handed v.holds).map fun m => .term f r (m.2 :: g) t) fun qs => ws = [.of (.list qs none false)] := by
  obtain ⟨w, s, mp, ls, -⟩ := source (E := E) (f := f) (r := r) (g := g) sent h
  rw [← lists]
  constructor
  · intro k
    last_call s k
    case each => cases s.members.1 ‹_›; exact ⟨_, ‹_›, rfl⟩
  · rintro ⟨qs, a, rfl⟩; exact .generator (.each (s.members.2 rfl) a)

/-- `pack` of two arguments keys by the keys of a map, or by the items of a list. -/
@[aontu] theorem alts_pack : Means M (.alts E [.term f r g (.call .pack [v, t])] ws) ↔
    (v.IsMap ∧ Means M (.alts E [.term f r g
        (.call .pack [v, t, .call .key [.lit (.num ⟨.integer, 0⟩)]])] ws)) ∨
      (¬ v.IsMap ∧ Means M (.alts E [.term f r g (.call .pack [v, t, .hole])] ws)) := by
  obtain ⟨w, s, mp, ls, -⟩ := source (E := E) (f := f) (r := r) (g := g) sent h
  constructor
  · intro k
    last_call s k
    case pack =>
      have a := ‹Only _ _ _ _ _›
      have b := ‹(_ ∧ _) ∨ (_ ∧ _)›
      have c := ‹Means M _›
      cases s.only.1 a
      rcases b with ⟨b, rfl⟩ | ⟨b, rfl⟩
      · exact .inl ⟨mp.1 b, c⟩
      · exact .inr ⟨ls.1 b, c⟩
  · rintro (⟨a, b⟩ | ⟨a, b⟩)
    · exact .generator (.pack (s.only.2 rfl) (.inl ⟨mp.2 a, rfl⟩) b)
    · exact .generator (.pack (s.only.2 rfl) (.inr ⟨ls.2 a, rfl⟩) b)
end

/-! ## Keys -/

/-- What the key `k` of a `pack` comes to at the member `m`. -/
@[aontu] def Keyed (M : Setting) (E : Env) (f : String) (r : Place) (g : List (List Part)) (c : Part)
    (k : Val) (m : String × List Part) (x : Given) : Prop :=
  Comes M (Means M) (⟨.of c, m.1⟩ :: E) (.term f r (m.2 :: g) k) x

/-- Read the key of each member, and `P` holds of them all. -/
@[aontu] def Keying (S : String × List Part → Given → Prop) :
    List (String × List Part) → (List String → Prop) → Prop
  | [], P => P []
  | m :: ms, P => ∃ s, Also (S m (.value (.str s))) (Keying S ms fun ss => P (s :: ss))

theorem keying {S ms P} : Keying S ms P ↔ ∃ ss : List String, ss.length = ms.length ∧
    (∀ (i : Nat) m s, ms[i]? = some m → ss[i]? = some s → S m (.value (.str s))) ∧ P ss := by
  induction ms generalizing P with
  | nil => simp [Keying]
  | cons m ms ih =>
    simp only [Keying, Also, ih]
    constructor
    · rintro ⟨s, a, ss, l, b, p⟩
      refine ⟨s :: ss, by simp [l], ?_, p⟩
      rintro (_ | i) x y hx hy
      · cases hx; cases hy; exact a
      · exact b i x y hx hy
    · rintro ⟨_ | ⟨s, ss⟩, l, a, p⟩
      · simp at l
      · exact ⟨s, a 0 _ _ rfl rfl, ss, by simpa using l, fun i x y hx hy => a (i + 1) x y hx hy, p⟩

/-- `outer(n)` reads as what the generator `n` levels out hands on, and `_` as the nearest. -/
@[aontu] theorem alts_outer {as} : Means M (.alts E [.term f r g (.call .outer as)] ws) ↔
    Levelled as fun n => ∃ ps, Also (g[n]? = some ps) (Means M (.alts E ps ws)) := by
  constructor
  · intro k
    cases together k with
    | reference q => cases q <;> first | exact ⟨_, ‹_›, _, ‹_›, ‹_›⟩ | simp_all
    | plain p => simp [Part.Plain, Fn.checks] at p
    | meet e | or e | clear e => cases e
    | container q | preference q | generator q | «seal» q | mark q | call q =>
      cases q <;> simp_all [Fn.OnValues, Fn.isCited, Fn.isComponent, Fn.Needs]
  · rintro ⟨n, a, ps, b, c⟩; exact .reference (.outer a b c)
attribute [aontu] Val.hole

/-- `_` in an instance made from a scalar is that scalar. -/
@[aontu] theorem comes_hole (s : d.Scalar ∧ d.WellFormed M.host) {x f' r' g'} :
    Comes M (Means M) E (.term f r ([.term f' r' g' (.lit d)] :: g)
      (.call .outer [.lit (.num ⟨.integer, 0⟩)])) x ↔ x = .value d := by
  refine (reads_scalar (f := f') (r := r') (g := g') s.1 s.2 ?_ fun ws => ?_).comes ?_
  · intro h; cases h with | ref h => cases h | call m => simp at m
  · simp [alts_outer, levelled_num, alts_scalar s.1, Also]
  · rintro ⟨h, _⟩; simp [Part.Plain, Fn.checks] at h

/-- `key(0)` is the key of the place. -/
@[aontu] theorem comes_key {F x} :
    Comes M (Means M) (F :: E) (.term f r g (.call .key [.lit (.num ⟨.integer, 0⟩)])) x ↔
      x = .value (.str F.key) := by
  refine (reads_scalar (d := .str F.key) (f := f) (r := r) (g := g) trivial .str ?_ fun ws => ?_).comes ?_
  · intro h; cases h with | ref h => cases h | call m => simp at m
  · simp [alts_key, levelled_num, below_num, Also]
  · rintro ⟨h, _⟩; simp [Part.Plain, Fn.checks] at h

section
variable {v t k c : Val} (sent : M.sent = []) (h : v.IsSource M.host)
include sent h

/-- `pack` with a key is a map of the instances, each under its key, or is refused. -/
@[aontu] theorem alts_packKey : Means M (.alts E [.term f r g (.call .pack [v, t, k])] ws) ↔
    Keying (Keyed M E f r g (.term f r g (.call .pack [v, t, k])) k) (handed v.holds) (fun ss =>
      ws = [.of (.map (List.zipWith (fun s m => (s, false, .term f r (m.2 :: g) t)) ss
        (handed v.holds)) none)]) ∨
      Also (OnSome (handed v.holds) fun m => ∃ x, Also (Keyed M E f r g
        (.term f r g (.call .pack [v, t, k])) k m x) (∀ s, x ≠ .value (.str s))) (ws = []) := by
  obtain ⟨w, s, -, -, -⟩ := source (E := E) (f := f) (r := r) (g := g) sent h
  rw [keying]
  constructor
  · intro k
    last_call s k
    case packKey => cases s.members.1 ‹_›; exact .inl ⟨_, ‹_›, ‹_›, rfl⟩
    case packKeyNot => cases s.members.1 ‹_›; exact .inr ⟨⟨_, ‹_›, _, ‹_›, ‹_›⟩, rfl⟩
  · rintro (⟨ss, a, b, rfl⟩ | ⟨⟨m, a, x, b, c⟩, rfl⟩)
    · exact .generator (.packKey (s.members.2 rfl) a b)
    · exact .generator (.packKeyNot (s.members.2 rfl) a b c)
end

/-! ## What one value satisfies -/

/-- A value already satisfies a condition that admits it. -/
@[aontu] theorem takes_lit (s : d.Scalar) {b c f' r' g'} :
    Means M (.takes b E [.term f' r' g' (.lit d)] c) ↔ Means M (.judges b E [c] d) := by
  constructor
  · intro k
    cases k.last with
    | generator q => cases q with
      | @takes _ _ _ us _ x a all e =>
        cases (alts_scalar s).1 a
        have arm : (Alt.of (.term f' r' g' (.lit d))).IsArm := by simp [Alt.IsArm, Alt.of]
        have one : b = true ↔ x (.of (.term f' r' g' (.lit d))) = some true := by
          rw [e]; simp [Unchanged, arm]; exact fun h _ => h
        have sh := all _ (.head _) arm
        generalize x _ = o at sh one
        have eq {h} (r : Ranges M (Means M) E (Alt.of (.term f' r' g' (.lit d))).parts h) :
            ∀ j, h j = true ↔ j = d := by
          cases r with
          | value a b => cases (gives_scalar s).1 a; exact b
          | every a => cases (gives_scalar s).1 a
        cases sh with
        | whole r all => 
          have := all d ((eq r d).2 rfl)
          rename_i b'
          have e : b = b' := Bool.eq_iff_iff.2 (one.trans (by simp))
          rw [e]; exact this
        | part r hi hj _ n =>
          cases (eq r _).1 hj
          have e : b = false := by simpa using one
          rw [e]; exact n
    | _ q => cases q
  · intro k
    classical
    refine .generator (.takes (us := [_]) (x := fun _ => some b) ((alts_scalar s).2 rfl) (fun u hu _ => ?_) ?_)
    · cases List.mem_singleton.1 hu
      refine .whole (h := fun j => decide (j = d)) (.value ((gives_scalar s).2 rfl) (by simp)) ?_
      intro j hj; cases of_decide_eq_true hj; exact k
    · simp [Unchanged, Alt.IsArm, Alt.of]

/-! ## `apply` and `maybe` -/

/-- `apply` of a scalar is the template made from it. -/
@[aontu] theorem alts_apply (o : d.Scalar ∧ d.WellFormed M.host) {t} :
    Means M (.alts E [.term f r g (.call .apply [.lit d, t])] ws) ↔
      Means M (.alts E [.term f r ([.term "" [] [] (.lit d)] :: g) t] ws) := by
  have s := o.1
  have only {us} (a : Means M (.alts E [.term f r g (.lit d)] us)) := (alts_scalar s).1 a
  constructor
  · intro k
    have q := alts_maker (by decide) k
    clear k
    cases q
    case broken =>
      have a := ‹Fn.Needs _ _ _›
      simp [Fn.Needs] at a; subst a; cases (comes_scalar s o.2).1 ‹_›
    case unread =>
      have a := ‹Fn.Needs _ _ _›
      have c := ‹(_ ∧ _) ∨ (_ ∧ _)›
      simp [Fn.Needs] at a; subst a
      cases only ‹_›
      have p : (Part.term f r g (.lit d)).Plain := by cases d <;> first | trivial | exact s.elim
      simp [Alt.Absent, Alt.Waits, Alt.of, p] at c
    case apply => cases (hands_scalar s ⟨f, r, g, rfl⟩).1 ‹_›; assumption
    all_goals simp_all
  · intro k
    refine .generator (.apply (.mk ((alts_scalar s).2 rfl) ?_) ((hands_scalar s ⟨f, r, g, rfl⟩).2 rfl) k)
    have p : (Part.term f r g (.lit d)).Plain := by cases d <;> first | trivial | exact s.elim
    simp [Alt.Absent, Alt.Waits, Alt.of, p]

/-- `maybe` is its argument, or what the fault of it asks for. -/
@[aontu] theorem alts_maybe {v} : Means M (.alts E [.term f r g (.call .maybe [v])] ws) ↔
    Also (Means M (.alts E [.term f r g v] ws)) (ws ≠ []) ∨
      ∃ b, Also (Fault M (Means M) E (.term f r g) v (some b))
        (ws = if b then [.of .absent] else []) := by
  constructor
  · intro k
    have q := alts_maker (by decide) k
    clear k
    cases q
    case maybe => exact .inl ⟨‹_›, ‹_›⟩
    case maybeNot => exact .inr ⟨_, ‹_›, rfl⟩
    all_goals simp_all [Fn.Needs]
  · rintro (⟨a, b⟩ | ⟨b, a, rfl⟩)
    · exact .generator (.maybe a b)
    · exact .generator (.maybeNot a)

/-- A path that names nothing is what `maybe` forgives. -/
@[aontu] theorem fault_path {q b} : Fault M (Means M) E (.term f r g) (.path q) (some b) ↔
    Also (b = true) (Means M (.alts E [.term f r g (.path q)] [])) := by
  constructor
  · intro k
    cases k with
    | path a => exact ⟨rfl, a⟩
    | refused n => simp [Val.Forgivable] at n
  · rintro ⟨rfl, a⟩; exact .path a
/-- It forgives no other. -/
@[aontu] theorem fault_other {v b} (n : ¬ v.Forgivable) : Fault M (Means M) E (.term f r g) v (some b) ↔
    Also (b = false) (Means M (.alts E [.term f r g v] [])) := by
  constructor
  · intro k
    cases k with
    | refused _ a => exact ⟨rfl, a⟩
    | mark e => rcases e with rfl | rfl <;> simp [Val.Forgivable] at n
    | _ => simp [Val.Forgivable] at n
  · rintro ⟨rfl, a⟩; exact .refused n a
attribute [aontu] Val.Forgivable

/-! ## `filter` -/

/-- The place where a list or a map being made has its item `n`, the member `k` of the source. -/
def Frame.kept : Prop → Nat → String → Frame → Prop
  | m, n, k, F => (m ∧ F = ⟨.unit, k⟩) ∨ (¬ m ∧ F = ⟨.of (.list [] none false), toString n⟩)

/-- Try the condition on each member in turn, and `P` holds of those it admits. -/
@[aontu] def Sifting (M : Setting) (E : Env) (F : Nat → String → Frame) (c : Data → Part) :
    Nat → List (String × Data) → (List (String × Data) → Prop) → Prop
  | _, [], P => P []
  | n, x :: xs, P =>
      Also (Means M (.judges true (F n x.1 :: E) [c x.2] x.2)) (Sifting M E F c (n + 1) xs fun ys =>
        P (x :: ys)) ∨
      Also (Means M (.judges false (F n x.1 :: E) [c x.2] x.2)) (Sifting M E F c n xs P)

theorem sifting {F c n P} (nodup : (xs.map (·.1)).Nodup) : Sifting M E F c n xs P ↔
    ∃ keep : String → Bool, (∀ (i : Nat) x, xs[i]? = some x → Means M (.judges (keep x.1)
      (F (n + (xs.take i).countP (keep ·.1)) x.1 :: E) [c x.2] x.2)) ∧ P (xs.filter (keep ·.1)) := by
  induction xs generalizing n P with
  | nil => simp [Sifting]
  | cons y xs ih =>
    simp only [List.map_cons, List.nodup_cons, List.mem_map, not_exists, not_and] at nodup
    simp only [Sifting, Also, ih nodup.2]
    have step {b : Bool} {m} (keep : String → Bool)
        (a : Means M (.judges b (F n y.1 :: E) [c y.2] y.2))
        (e : m = n + if b then 1 else 0)
        (all : ∀ (i : Nat) x, xs[i]? = some x → Means M (.judges (keep x.1)
          (F (m + (xs.take i).countP (keep ·.1)) x.1 :: E) [c x.2] x.2)) :
        ∃ keep' : String → Bool, keep' y.1 = b ∧ xs.filter (keep' ·.1) = xs.filter (keep ·.1) ∧
          ∀ (i : Nat) x, (y :: xs)[i]? = some x → Means M (.judges (keep' x.1)
            (F (n + ((y :: xs).take i).countP (keep' ·.1)) x.1 :: E) [c x.2] x.2) := by
      let k' := fun s => if s = y.1 then b else keep s
      have same x (hx : x ∈ xs) : k' x.1 = keep x.1 := by simp [k', nodup.1 x hx]
      have here : k' y.1 = b := by simp [k']
      refine ⟨k', here, List.filter_congr fun x hx => same x hx, ?_⟩
      rintro (_ | i) x hx
      · cases hx; simpa [here] using a
      · have hx : xs[i]? = some x := hx
        have := all i x hx
        rw [same x (List.mem_of_getElem? hx)]
        have count : (xs.take i).countP (k' ·.1) = (xs.take i).countP (keep ·.1) :=
          List.countP_congr fun x hx => by rw [same x (List.mem_of_mem_take hx)]
        rw [List.take_succ_cons, List.countP_cons, here, count]
        rw [e] at this
        cases b <;> simpa [Nat.add_assoc, Nat.add_comm, Nat.add_left_comm] using this
    constructor
    · rintro (⟨a, keep, all, p⟩ | ⟨a, keep, all, p⟩)
      · obtain ⟨k', h, e, all'⟩ := step (b := true) keep a (by simp) all
        exact ⟨k', all', by simpa [h, e] using p⟩
      · obtain ⟨k', h, e, all'⟩ := step (b := false) keep a (by simp) all
        exact ⟨k', all', by simpa [h, e] using p⟩
    · rintro ⟨keep, all, p⟩
      have first := all 0 y rfl
      cases k : keep y.1
      · refine .inr ⟨by simpa [k] using first, keep, fun i x hx => ?_, by simpa [k] using p⟩
        simpa [k] using all (i + 1) x hx
      · refine .inl ⟨by simpa [k] using first, keep, fun i x hx => ?_, by simpa [k] using p⟩
        simpa [k, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm] using all (i + 1) x hx

/-- What `filter` makes of the members it keeps. -/
@[aontu] def Sifted (f : String) (r : Place) (g : List (List Part)) : Val → List (String × Data) → Part
  | .map _ _, xs => .map ((handed xs).map fun m => (m.1, false, .term f r (m.2 :: g) .hole)) none
  | _, xs => .list ((handed xs).map fun m => .term f r (m.2 :: g) .hole) none false

/-- The place where `filter` tries a member. -/
@[aontu] def Val.sifts : Val → Nat → String → Frame
  | .map _ _, _, k => ⟨.unit, k⟩
  | _, n, _ => ⟨.of (.list [] none false), toString n⟩

theorem table_one {D p ys whole ts} : Table D (.term f r g (.map [("match", false, p),
    ("body", false, .list ys none whole)] none)) ts ↔ ts = [(fun ps => .clear .whole (.term f r (ps :: g) p),
      fun ps => ys.map (.term f r (ps :: g)))] := by
  constructor
  · intro k
    cases k with
    | one a b => simp at a b; obtain ⟨rfl, _⟩ := b; subst a; rfl
  · rintro rfl; exact .one (.head _) (.tail _ (.head _))

theorem fills_one {t : (List Part → Part) × (List Part → List Part)} {ps es} :
    Fills M (Means M) E [t] ps es ↔ Means M (.takes true E ps (t.1 ps)) ∧ es = t.2 ps := by
  constructor
  · intro k
    generalize e : [t] = ts at k
    cases k with
    | @mk _ _ us =>
      cases us with
      | nil => cases e; exact ⟨‹_›, rfl⟩
      | cons _ us => simp at e
  · rintro ⟨a, rfl⟩; exact .mk (us := []) (by simp) a

theorem node_bodies {t : (List Part → Part) × (List Part → List Part)} {ms : List (String × List Part)}
    {ess : List (List Part)} (len : ess.length = ms.length)
    (all : ∀ (i : Nat) m es, ms[i]? = some m → ess[i]? = some es → Fills M (Means M) E [t] m.2 es) :
    ess = (ms.map fun m => t.2 m.2) ∧ ∀ m, m ∈ ms → Means M (.takes true E m.2 (t.1 m.2)) := by
  have each (i : Nat) (l : i < ms.length) (l' : i < ess.length) := fills_one.1
    (all i _ _ (List.getElem?_eq_getElem l) (List.getElem?_eq_getElem l'))
  refine ⟨List.ext_getElem (by simp [len]) fun i a b => ?_, fun m hm => ?_⟩
  · have l : i < ms.length := by omega
    simpa using (each i l a).2
  · obtain ⟨i, hi, rfl⟩ := List.getElem_of_mem hm
    exact (each i hi (by omega)).1

section
variable {v t k c : Val} (sent : M.sent = []) (h : v.IsSource M.host)
include sent h

/-- `filter` is the members that the condition admits. -/
@[aontu] theorem alts_filter : Means M (.alts E [.term f r g (.call .filter [v, c])] ws) ↔
    Sifting M E v.sifts (fun d => .clear .whole (.term f r ([.term "" [] [] (.lit d)] :: g) c)) 0
      v.holds fun ys => ws = [.of (Sifted f r g v ys)] := by
  obtain ⟨w, s, mp, ls, -⟩ := source (E := E) (f := f) (r := r) (g := g) sent h
  have nodup : (v.holds.map (·.1)).Nodup := by
    rcases s.ordered with ⟨_, o⟩ | ⟨_, o⟩
    · exact o.imp (by rintro a _ l rfl; exact String.lt_irrefl _ l)
    · rw [o]
      refine List.pairwise_map.2 (List.pairwise_lt_range.imp fun l e => ?_)
      have := position_injective e; omega
  have scalar {i : Nat} {x : String × Data} (hx : v.holds[i]? = some x) : x.2.Scalar :=
    (s.holding.ready x.1 x.2 (List.mem_of_getElem? hx)).1
  have place {n q F} : (w.HasMap ∧ F = ⟨.unit, q⟩) ∨ (w.HasList ∧
      F = ⟨.of (.list [] none false), toString n⟩) ↔ F = v.sifts n q := by
    rw [mp, ls]; cases v <;> simp [Val.IsMap, Val.sifts]
  have made {ys p} : (w.HasMap ∧ p = .map ((handed ys).map
        fun m => (m.1, false, .term f r (m.2 :: g) .hole)) none) ∨
      (w.HasList ∧ p = .list ((handed ys).map fun m => .term f r (m.2 :: g) .hole) none false) ↔
      p = Sifted f r g v ys := by
    rw [mp, ls]; cases v <;> simp [Val.IsMap, Sifted]
  have kept (keep : String → Bool) :
      (handed v.holds).filter (keep ·.1) = handed (v.holds.filter (keep ·.1)) := by
    simp [handed, List.filter_map, Function.comp_def]
  have count (keep : String → Bool) i :
      ((handed v.holds).take i).countP (keep ·.1) = (v.holds.take i).countP (keep ·.1) := by
    simp [handed, ← List.map_take, List.countP_map, Function.comp_def]
  rw [sifting nodup]
  constructor
  · intro k
    last_call s k
    case filter =>
      have c := ‹∀ (_ : Nat) _ _ _, _ → _ → Means M _›
      have d := ‹(_ ∧ _) ∨ (_ ∧ _)›
      cases s.only.1 ‹_›; cases s.members.1 ‹_›
      rw [kept, made] at d; subst d
      refine ⟨_, fun i x hx => ?_, rfl⟩
      have := c i x.1 [.term "" [] [] (.lit x.2)] _ (by simp [handed, hx]) (place.2 rfl)
      rw [count, takes_lit (scalar hx)] at this
      simpa using this
  · rintro ⟨keep, all, rfl⟩
    refine .generator (.filter (keep := keep) (s.only.2 rfl) (s.members.2 rfl) ?_ (by rw [kept, made]))
    intro i q ps F hx hF
    simp only [handed, List.getElem?_map, Option.map_eq_some_iff, Prod.mk.injEq] at hx
    obtain ⟨x, hx, rfl, rfl⟩ := hx
    rw [count, place] at hF; subst hF
    rw [takes_lit (scalar hx)]
    simpa using all i x hx

/-! ## `emit` -/

/-- `emit` by a table of one is the bodies of the nodes, or is refused where a node does not match. -/
@[aontu] theorem alts_emit {p ys whole} :
    Means M (.alts E [.term f r g (.call .emit [v, .map [("match", false, p),
      ("body", false, .list ys none whole)] none])] ws) ↔
    Also (OnAll (handed v.holds) fun m => Means M (.takes true E m.2 (.clear .whole (.term f r (m.2 :: g) p))))
      (Listing M E (.term f r g (.call .emit [v, .map [("match", false, p),
        ("body", false, .list ys none whole)] none])) True 0
        ((handed v.holds).map fun m => ys.map (.term f r (m.2 :: g))).flatten
        fun qs => ws = [.of (.list qs none false)]) ∨
    Also (OnSome (handed v.holds) fun m =>
      Means M (.takes false E m.2 (.clear .whole (.term f r (m.2 :: g) p)))) (ws = []) := by
  obtain ⟨w, s, -, -, -⟩ := source (E := E) (f := f) (r := r) (g := g) sent h
  rw [← lists]
  constructor
  · intro k
    last_call s k
    case emit =>
      have b := ‹Table _ _ _›
      have c := ‹_ = _›
      have d := ‹∀ (_ : Nat) _ _, _ → _ → Fills _ _ _ _ _ _›
      have e := ‹Lists _ _ _ _ _ _ _›
      cases s.members.1 ‹_›; cases table_one.1 b
      obtain ⟨rfl, q⟩ := node_bodies c d
      exact .inl ⟨q, _, e, rfl⟩
    case emitNone =>
      have b := ‹Table _ _ _›
      have d := ‹∀ _, _ → Means M (.takes false _ _ _)›
      cases s.members.1 ‹_›; cases table_one.1 b
      exact .inr ⟨⟨_, ‹_›, d _ (.head _)⟩, rfl⟩
    case emitNot => exact (‹∀ ts, ¬ Table M.doc (.term f r g (.map _ none)) ts› _ (table_one.2 rfl)).elim
  · rintro (⟨a, qs, b, rfl⟩ | ⟨⟨m, a, b⟩, rfl⟩)
    · refine .generator (.emit (s.members.2 rfl) (table_one.2 rfl) (by simp) (fun i m es hm he => ?_) b)
      rw [List.getElem?_map, hm] at he; cases he
      exact fills_one.2 ⟨a m (List.mem_of_getElem? hm), rfl⟩
    · exact .generator (.emitNone (s.members.2 rfl) (table_one.2 rfl) a
        (by simp only [List.mem_singleton]; rintro _ rfl; exact b))
end

/-! ## `at` -/

/-- What `at` reads as, by what it finds. -/
def Picked (M : Setting) (E : Env) (ws : List Alt) (x : Found) : Prop :=
  (∃ vs, x = .stands vs ∧ Copies M E vs ws) ∨ x = .nothing ∧ ws = []
@[aontu] theorem picked_stands {vs} : Picked M E ws (.stands vs) ↔ Copies M E vs ws := by simp [Picked]
@[aontu] theorem picked_nothing : Picked M E ws .nothing ↔ ws = [] := by simp [Picked]
@[aontu] theorem picked_waits : ¬ Picked M E ws .waits := by simp [Picked]

section
variable {v t k c : Val} (sent : M.sent = []) (h : v.IsSource M.host)
include sent h

/-- `at` is a copy of the member its key names. -/
theorem alts_at {s} (o : d.Scalar ∧ d.WellFormed M.host) (n : ∀ q, (v.heldAs f r g).Names d q ↔ q = s)
    (spells : ∃ q, d.SpellsKey q) : Means M (.alts E [.term f r g (.call .at_ [v, .lit d])] ws) ↔
      Finds M E (v.heldAs f r g) [s] (Picked M E ws) := by
  constructor
  · intro k
    obtain ⟨w, src, -, -, rfl⟩ := source (E := E) (f := f) (r := r) (g := g) sent h
    have set := src.holding.settled
    have p : (Part.term f r g (.lit d)).Plain := by
      have := o.1; cases d <;> first | trivial | exact this.elim
    have key {x} (a : Comes M (Means M) E (.term f r g (.lit d)) x) := (comes_scalar o.1 o.2).1 a
    have q := alts_maker (by decide) k
    clear k
    cases q
    case broken =>
      have a := ‹Fn.Needs _ _ _›
      simp [Fn.Needs] at a
      rcases a with rfl | rfl
      · exact (src.needed.1 ‹_›).elim
      · cases key ‹_›
    case unread =>
      have a := ‹Fn.Needs _ _ _›
      have c := ‹(_ ∧ _) ∨ (_ ∧ _)›
      simp [Fn.Needs] at a
      rcases a with rfl | rfl
      · have b := src.needed.2 _ ‹_›
        rcases c with ⟨c, _⟩ | ⟨c, _⟩
        · exact (b.1 c).elim
        · exact (b.2 c).elim
      · cases (alts_scalar o.1).1 ‹_›
        simp [Alt.Absent, Alt.Waits, Alt.of, p] at c
    case choice =>
      have a := ‹_ ≠ _›
      have b := (src.one _).1 ‹_›
      simp_all
    case at_ =>
      cases src.only.1 ‹_›; cases key ‹_›
      cases (n _).1 ‹_›
      have b := ‹Means M (.finds _ _ _ _)›
      rw [set] at b
      exact ⟨_, b, picked_stands.2 (copies.2 ⟨_, ‹_›, ‹_›, rfl⟩)⟩
    case atNone =>
      cases src.only.1 ‹_›; cases key ‹_›
      cases (n _).1 ‹_›
      have b := ‹Means M (.finds _ _ _ _)›
      rw [set] at b
      exact ⟨_, b, picked_nothing.2 rfl⟩
    case atKeyNot =>
      cases key ‹_›
      obtain ⟨q, spells⟩ := spells
      exact (‹∀ (y : Data) (s : String), Given.value d = .value y → ¬ y.SpellsKey s› _ q rfl spells).elim
    all_goals simp_all
  · rintro ⟨x, b, c⟩
    obtain ⟨w, src, -, -, rfl⟩ := source (E := E) (f := f) (r := r) (g := g) sent h
    have set := src.holding.settled
    have only := src.only.2 rfl
    have come := (comes_scalar (E := E) (f := f) (r := r) (g := g) o.1 o.2).2 rfl
    rw [← set] at b
    match x, c with
    | .stands vs, c =>
      obtain ⟨uss, len, all, rfl⟩ := copies.1 (picked_stands.1 c)
      exact .generator (.at_ only src.ready.1 come ((n _).2 rfl) b len all)
    | .waits, c => exact (picked_waits c).elim
    | .nothing, c =>
      cases picked_nothing.1 c
      exact .generator (.atNone only src.ready.2 come ((n _).2 rfl) b)

/-- A string names a member of a map. -/
@[aontu] theorem alts_at_str {s} (m : v.IsMap) :
    Means M (.alts E [.term f r g (.call .at_ [v, .lit (.str s)])] ws) ↔
      Finds M E (v.heldAs f r g) [s] (Picked M E ws) := by
  refine alts_at sent h ⟨trivial, .str⟩ (fun q => ?_) ⟨_, .str⟩
  have : ¬ (v.heldAs f r g).HasList := by
    cases v <;> simp [Val.IsMap] at m
    simp [Alt.HasList, Val.heldAs, Alt.record, Alt.of]
  constructor
  · rintro (⟨_, a, _⟩ | ⟨_, a⟩)
    · exact (this a.1).elim
    · cases a; rfl
  · rintro rfl; exact .inr ⟨fun _ a => this a.1, .str⟩

/-- A position names an item of a list. -/
@[aontu] theorem alts_at_num {q : Rat} (m : q.den = 1 ∧ 0 ≤ q.num)
    (wf : (Data.num ⟨.integer, q⟩).WellFormed M.host) :
    Means M (.alts E [.term f r g (.call .at_ [v, .lit (.num ⟨.integer, q⟩)])] ws) ↔
      Finds M E (v.heldAs f r g) [toString q.num] (Picked M E ws) := by
  have e := whole_eq m.1
  have spells : (Data.num ⟨.integer, q⟩).SpellsKey (toString q.num) := by
    conv => arg 1; rw [e]
    exact .integer
  have off i : ¬ (v.heldAs f r g).FromEnd (.num ⟨.integer, q⟩) i := by
    rintro ⟨_, k, a, b, _⟩
    simp only [Data.num.injEq, Number.mk.injEq, true_and] at b
    rw [b] at m; simp at m; omega
  refine alts_at sent h ⟨trivial, wf⟩ (fun x => ?_) ⟨_, spells⟩
  constructor
  · rintro (⟨_, a, _⟩ | ⟨_, a⟩)
    · exact (off _ a).elim
    · generalize k : (Data.num ⟨.integer, q⟩) = d at a
      cases a with
      | str => cases k
      | integer =>
        simp only [Data.num.injEq, Number.mk.injEq, true_and] at k
        rw [k]; simp
  · rintro rfl; exact .inr ⟨off, spells⟩
end

/-! ## What is refused -/

theorem only_one (a : Means M (.alts E [p] [w])) : Only M (Means M) E p w :=
  .mk a (.head _) (by simp +contextual)

/-- A scalar or a kind. -/
@[aontu] def Val.IsAtom : Val → Prop
  | .lit d => d.Scalar
  | .kind _ => True
  | _ => False

theorem atom_reads {v : Val} (a : v.IsAtom) : (Part.term f r g v).Plain ∧
    Means M (.alts E [.term f r g v] [.of (.term f r g v)]) := by
  match v, a with
  | .lit d, a =>
    refine ⟨?_, (alts_scalar a).2 rfl⟩
    cases d <;> first | trivial | exact a.elim
  | .kind k, _ => exact ⟨trivial, .conjunction (.plain trivial)⟩

theorem settled_atom {v : Val} (a : v.IsAtom) :
    (Alt.of (.term f r g v)).settled = .of (.term f r g v) := by
  match v, a with
  | .lit _, _ | .kind _, _ => simp [Alt.of, Alt.settled, Part.isBare]

/-- A term that is no map or list has no members. -/
theorem no_source {h v as} (m : h ∈ [Fn.each, .pack, .filter, .emit]) (a : v.IsAtom) :
    Means M (.alts E [.term f r g (.call h (v :: as))] []) := by
  obtain ⟨p, a⟩ := atom_reads (M := M) (E := E) (f := f) (r := r) (g := g) a
  refine .generator (.noSource m (only_one a) ?_ ?_ ?_ ?_) <;>
    simp [Alt.Waits, Alt.HasMap, Alt.HasList, Alt.Absent, Alt.of, p]

/-- What is written as no table is none. -/
theorem emit_not {v t} (b : ∀ ts, ¬ Table M.doc (.term f r g t) ts)
    (a : ∃ ws, Also (Means M (.alts E [.term f r g v] ws)) (OnAll ws fun w => ¬ w.Waits ∧ ¬ w.Absent)) :
    Means M (.alts E [.term f r g (.call .emit [v, t])] []) := by
  obtain ⟨_, a, n⟩ := a; exact .generator (.emitNot (.mk a n) b)
@[aontu] theorem table_lit {D ts} : ¬ Table D (.term f r g (.lit d)) ts := nofun
@[aontu] theorem table_kind {D k ts} : ¬ Table D (.term f r g (.kind k)) ts := nofun
@[aontu] theorem table_map {D fs ts} (n : ¬ (OnSome fs fun x => x.1 = "match") ∨
    ¬ (OnSome fs fun x => x.1 = "body")) : ¬ Table D (.term f r g (.map fs none)) ts := by
  intro k
  cases k with | one a b => exact n.elim (· ⟨_, a, rfl⟩) (· ⟨_, b, rfl⟩)
@[aontu] theorem table_list {D vs whole ts} (n : OnSome vs fun v => ∀ ts, ¬ Table D (.term f r g v) ts) :
    ¬ Table D (.term f r g (.list vs none whole)) ts := by
  obtain ⟨v, m, n⟩ := n
  intro k
  cases k with | list l all =>
  rename_i tss
  obtain ⟨i, hi, e⟩ := List.getElem_of_mem m
  have hi' : i < tss.length := by omega
  exact n _ (all i v tss[i] (by simp [hi, e]) (by simp [hi']))

/-- Nothing has a member under a key of a scalar. -/
theorem at_atom {v s} (k : v.IsAtom) :
    Means M (.alts E [.term f r g (.call .at_ [v, .lit (.str s)])] []) := by
  obtain ⟨p, a⟩ := atom_reads (M := M) (E := E) (f := f) (r := r) (g := g) k
  refine .generator (.atNone (only_one a) (by simp [Alt.Absent, Alt.of])
    ((comes_scalar (d := .str s) trivial .str).2 rfl)
    (.inr ⟨fun _ h => ?_, .str⟩) (.reference (.nothing ?_ ?_)))
  · obtain ⟨⟨_, _, _, h⟩, _⟩ := h; simp [Alt.of] at h
  · intro d
    apply d
    simp only [Alt.declared, List.flatMap_eq_nil_iff]
    intro q hq
    rw [settled_atom k] at hq
    simp only [Alt.of, List.mem_singleton] at hq; subst hq; rfl
  · rw [settled_atom k]; simp [Alt.Waits, Alt.of, p]

/-- Terms that read as nothing are broken. -/
theorem broken_none {ps} (h : Means M (.alts E ps [])) : Broken M E ps := .dead h nofun

/-- A generator of a path that names nothing is refused. -/
theorem of_nothing {h p as} (m : h ∈ [Fn.each, .pack, .apply, .filter, .emit, .at_])
    (n : Means M (.alts E [.term f r g (.path p)] [])) :
    Means M (.alts E [.term f r g (.call h (.path p :: as))] []) := by
  refine .generator (.broken (a := .path p) ?_ (.broken (fun c => c.1) n nofun))
  simp only [List.mem_cons, List.not_mem_nil, or_false] at m
  rcases m with rfl | rfl | rfl | rfl | rfl | rfl <;> simp [Fn.Needs]

/-- A scalar that is no string or integer names no member. -/
theorem at_key_not {v d} (k : d.Scalar ∧ d.WellFormed M.host) (n : ∀ s, ¬ d.SpellsKey s)
    (a : ∃ ws, Also (Means M (.alts E [.term f r g v] ws)) (OnAll ws fun w => ¬ w.Waits ∧ ¬ w.Absent)) :
    Means M (.alts E [.term f r g (.call .at_ [v, .lit d])] []) := by
  obtain ⟨_, a, r⟩ := a
  obtain ⟨p, b⟩ := atom_reads (v := .lit d) k.1
  refine .generator (.atKeyNot (.mk a r) (.mk b fun w h => ?_) ((comes_scalar k.1 k.2).2 rfl)
    fun y s e => by cases e; exact n s)
  rw [List.mem_singleton.1 h]; simp [Alt.Waits, Alt.Absent, Alt.of, p]
@[aontu] theorem spells_bool {b s} : ¬ (Data.bool b).SpellsKey s := nofun
@[aontu] theorem spells_null {s} : ¬ Data.null.SpellsKey s := nofun
@[aontu] theorem spells_float {q s} : ¬ (Data.num ⟨.float, q⟩).SpellsKey s := nofun

macro_rules | `(tactic| seek_step) => `(tactic| first
  | exact broken_none (no_source (by decide) trivial)
  | exact broken_none (at_atom trivial)
  | (refine broken_none (of_nothing (by decide) ?_) <;> aontu <;> done)
  | (refine broken_none (at_key_not ?_ ?_ ?_) <;> aontu <;> done)
  | (refine broken_none (emit_not ?_ ?_) <;> aontu <;> done))

theorem settles_absent {a} : ¬ Means M (.settles E .absent a) := by
  intro k
  cases k.last with
  | trial r | «seal» r | generator r | preference r | reference r | container r | conjunction r
  | mark r | call r | generation r => cases r

/-- An absence refuses nothing. -/
@[aontu] theorem tries_absent {j} : ¬ Means M (.tries false E .absent j) := by
  intro k
  cases k.last with
  | conjunction r =>
    cases r
    exact settles_absent ‹_›
  | container r => cases r; exact ‹Part.absent.IsContainer›.elim
  | trial r | «seal» r | generator r | preference r | reference r | mark r | call r
  | generation r => cases r

/-- A marked member or an absent one is left out. -/
theorem left_by {w : Alt} {k} (d : w.Declares k)
    (h : ∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (LeftOut vs)) :
    Means M (.leaves E w k .absent) := by
  obtain ⟨_, a, b⟩ := h; exact .generation (.leftOut a b d)

macro_rules | `(tactic| seek_step) => `(tactic| (refine left_by ?_ ?_ <;> aontu <;> done))

section
variable {α : Type} {a : α} {p q r P : α → Prop}
@[aontu] theorem exists_also_also_eq : (∃ x, Also (Also (x = a) (r x)) (P x)) ↔ Also (r a) (P a) :=
  ⟨fun ⟨_, ⟨rfl, k⟩, h⟩ => ⟨k, h⟩, fun h => ⟨_, ⟨rfl, h.1⟩, h.2⟩⟩
@[aontu] theorem exists_also_also_or : (∃ x, Also (Also (p x ∨ q x) (r x)) (P x)) ↔
    (∃ x, Also (Also (p x) (r x)) (P x)) ∨ ∃ x, Also (Also (q x) (r x)) (P x) := by
  simp [Also, or_and_right, exists_or]
@[aontu] theorem forall_when_also_eq : (∀ x, When (Also (x = a) (r x)) (P x)) ↔ When (r a) (P a) :=
  ⟨fun h k => h a ⟨rfl, k⟩, fun h _ ⟨e, k⟩ => e ▸ h (e ▸ k)⟩
@[aontu] theorem forall_when_also_or : (∀ x, When (Also (p x ∨ q x) (r x)) (P x)) ↔
    (∀ x, When (Also (p x) (r x)) (P x)) ∧ ∀ x, When (Also (q x) (r x)) (P x) := by
  simp only [Also, When]
  exact ⟨fun h => ⟨fun x k => h x ⟨.inl k.1, k.2⟩, fun x k => h x ⟨.inr k.1, k.2⟩⟩,
    fun h x k => k.1.elim (fun l => h.1 x ⟨l, k.2⟩) fun l => h.2 x ⟨l, k.2⟩⟩
@[aontu] theorem forall_not_also_also_eq :
    (∀ x, ¬ Also (Also (x = a) (r x)) (P x)) ↔ ¬ Also (r a) (P a) :=
  ⟨fun h k => h a ⟨⟨rfl, k.1⟩, k.2⟩, fun h _ ⟨⟨e, k⟩, l⟩ => h ⟨e ▸ k, e ▸ l⟩⟩
end

@[aontu] theorem place_0 : toString (0 : Int) = "0" := rfl
@[aontu] theorem place_1 : toString (1 : Int) = "1" := rfl
@[aontu] theorem place_2 : toString (2 : Int) = "2" := rfl

end Aontu
