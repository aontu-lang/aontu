import Conformance.Search

/-!
# Calls whose arguments are written as scalars

`min(3)`, `neq("a", "b")`, `add(1, 2)`: what a call has for an argument written as a scalar is that
scalar, whatever stands around it. So a check of scalars is an atom, and a call on them stands for its
answer. Each theorem is an equivalence, as in `Inversion.lean`.
-/

namespace Aontu

variable {M : Setting} {E : Env} {f : String} {r : Place} {g : List (List Part)} {H : Host}

/-! ## An argument that is a scalar -/

theorem Atom.is_self {d : Data} (s : d.Scalar) : (Atom.is d).Holds H d := by
  cases d with
  | num => exact .num
  | str => exact .str
  | bool => exact .bool
  | null => exact .null
  | map => exact s.elim
  | list => exact s.elim
  | addr a => exact ⟨a, rfl, rfl, List.prefix_rfl⟩
  | typed => exact .typed

theorem Data.Same.scalar {d : Data} (s : d.Scalar) : d.Same d := by
  cases d <;> first | exact s.elim | constructor

theorem alts_scalar {d : Data} (s : d.Scalar) {ws} :
    Means M (.alts E [.term f r g (.lit d)] ws) ↔ ws = [.of (.term f r g (.lit d))] := by
  cases d with
  | map => exact s.elim
  | list => exact s.elim
  | num => exact alts_num
  | str => exact alts_str
  | bool => exact alts_bool
  | null => exact alts_null
  | addr => exact alts_addr
  | typed => exact alts_typed

theorem settled_lit {d : Data} : (Alt.of (.term f r g (.lit d))).settled =
    .of (.term f r g (.lit d)) := by simp [Alt.of, Alt.settled, Part.isBare]

theorem mem_settled_lit {d : Data} {p} : p ∈ (Alt.of (.term f r g (.lit d))).settled.parts ↔
    p = .term f r g (.lit d) := by rw [settled_lit]; simp [Alt.of]

theorem scalar_plain {d : Data} (s : d.Scalar) : (Part.term f r g (.lit d)).Plain := by
  cases d <;> first | exact s.elim | trivial

/-- What the alternative of one scalar builds is that scalar. -/
theorem builds_scalar {d : Data} (s : d.Scalar) {o} :
    Means M (.builds E (.of (.term f r g (.lit d))) o) ↔ o = .value d := by
  have lit : Alt.HasLit (.of (.term f r g (.lit d))) d := ⟨f, r, g, by simp [Alt.of]⟩
  constructor
  · intro m
    cases m.last with
    | generation q => cases q with
      | lit h => obtain ⟨_, _, _, h⟩ := h; simp [Alt.of] at h; rw [h.2.2.2]
      | map h => obtain ⟨_, _, h⟩ := h; simp [Alt.of] at h
      | list h => obtain ⟨_, _, _, h⟩ := h; simp [Alt.of] at h
      | absence h => simpa [Alt.of] using h.2 _ (.head _)
      | defaulted h => simpa [Alt.of] using h.2 _ (.head _)
      | untold h => exact (h _ lit).elim
      | lacks h => exact (h _ lit).elim
      | waits h =>
        obtain ⟨p, h, k⟩ := h; simp [Alt.of] at h; exact (k (h ▸ scalar_plain s)).elim
      | unread h => simp [Alt.of] at h
    | _ q => cases q
  · rintro rfl; exact builds_lit lit

theorem settlement_same {w l : Alt} {bs} (h : ∀ b, b ∈ bs → b = w) (n : bs ≠ []) :
    Settlement bs l ↔ l = w := by
  obtain ⟨b, hb⟩ := List.exists_mem_of_ne_nil _ n
  have wb : w ∈ bs := h b hb ▸ hb
  constructor
  · rintro ⟨cs, sub, apart, all, rfl⟩
    match cs with
    | [] => obtain ⟨_, h, _⟩ := all w wb; cases h
    | [c] => simp [h c (sub c (.head _)), Alt.join, Alt.meet, Alt.unit]
    | c :: d :: _ => simp [h c (sub c (by simp)), h d (sub d (by simp))] at apart
  · rintro rfl
    exact ⟨[l], by simpa, by simp, fun b hb => ⟨l, by simp, by rw [h b hb]⟩,
      by simp [Alt.join, Alt.meet, Alt.unit]⟩

/-- A place written as one scalar comes to that scalar. -/
theorem gives_scalar {d : Data} (s : d.Scalar) {o} :
    Means M (.gives E [.term f r g (.lit d)] o) ↔ o = .value d := by
  have one {bs l} (c : Chosen M (Means M) E [.term f r g (.lit d)] bs) (t : Settlement bs l) :
      l = .of (.term f r g (.lit d)) := by
    cases c with | strongest a b _ =>
    cases (alts_scalar s).1 a
    exact (settlement_same (by simpa using b.2.1) b.1).1 t
  have whole {bs} (c : Chosen M (Means M) E [.term f r g (.lit d)] bs) :
      Settlement bs (.of (.term f r g (.lit d))) := by
    cases c with | strongest a b _ =>
    cases (alts_scalar s).1 a
    exact (settlement_same (by simpa using b.2.1) b.1).2 rfl
  constructor
  · intro m
    cases m.last with
    | generation q => cases q with
      | value _ c b => have := b _ (whole c); rwa [settled_lit, builds_scalar s] at this
      | absent _ c b => have := b _ (whole c); rwa [settled_lit, builds_scalar s] at this
      | unmet h => exact (unmet_lit (h.2 _ (.head _))).elim
      | stuck _ c t b _ => rwa [one c t, settled_lit, builds_scalar s] at b
      | lone _ a h _ b =>
        cases (alts_scalar s).1 a
        rwa [List.mem_singleton.1 h, settled_lit, builds_scalar s] at b
      | differ _ c t u a b _ _ n =>
        simp only [one c t, one c u, settled_lit, builds_scalar s, Outcome.value.injEq] at a b
        subst a; subst b; exact (n (.scalar s)).elim
      | mixed _ c t _ a _ => rw [one c t, settled_lit, builds_scalar s] at a; cases a
      | address _ c t a _ _ m' n =>
        simp only [one c t, settled_lit, builds_scalar s, Outcome.value.injEq] at a
        rw [one c t, mem_settled_lit] at m'
        subst m'; subst a; exact ((tries_lit_not.1 n) (Atom.is_self s)).elim
      | short _ c t a _ m' n =>
        simp only [one c t, settled_lit, builds_scalar s, Outcome.value.injEq] at a
        rw [one c t, mem_settled_lit] at m'
        subst m'; subst a; exact ((tries_lit_not.1 n) (Atom.is_self s)).elim
    | _ q => cases q
  · rintro rfl
    refine gives (by rintro ⟨_, h⟩; exact unmet_lit (h _ (.head _))) ((alts_scalar s).2 rfl)
      (.head _) (by simp) ?_ ?_
    · rw [settled_lit]; exact (builds_scalar s).2 rfl
    · intro p m
      rw [mem_settled_lit] at m; subst m; exact tries_lit.2 (Atom.is_self s)

/-- A scalar has itself for a call. -/
theorem comes_scalar {d : Data} (s : d.Scalar) (wf : d.WellFormed M.host) {x} :
    Comes M (Means M) E (.term f r g (.lit d)) x ↔ x = .value d := by
  constructor
  · intro m
    cases m with
    | value a => cases (gives_scalar s).1 a; rfl
    | choice a b c n =>
      cases (alts_scalar s).1 a
      exact (n (by rw [List.mem_singleton.1 b, List.mem_singleton.1 c])).elim
    | constraint c => exact (c.2 _ _ _ _ rfl).elim
    | waits _ a => cases (gives_scalar s).1 a
    | absent a => cases (gives_scalar s).1 a
    | broken _ a b =>
      cases (alts_scalar s).1 a
      have := b _ (.head _) d wf
      rw [settled_lit] at this
      rcases holds_false.1 this with ⟨p, a, b⟩ | ⟨k, a, _⟩ | ⟨k, _, a, _⟩
      · simp only [Alt.of, List.mem_singleton] at a
        subst a; exact (tries_lit_not.1 b (Atom.is_self s)).elim
      · simp [Alt.keys, Alt.of, Part.keys] at a
      · exact (s.member a).elim
  · rintro rfl
    refine .value (bs := [.of (.term f r g (.lit d))]) ((gives_scalar s).2 rfl)
      ((alts_scalar s).2 rfl) ?_ (fun w a _ n => (n a).elim)
    simp only [List.mem_singleton]
    rintro _ rfl; rw [settled_lit]; exact (builds_scalar s).2 rfl

/-- The data are scalars a document can write. -/
@[aontu] def Data.Ready (H : Host) (ds : List Data) : Prop :=
  OnAll ds fun d => d.Scalar ∧ d.WellFormed H

/-- Scalars as arguments. -/
theorem args_scalars {ds : List Data} (h : Data.Ready M.host ds) {gs} :
    Args M (Means M) E f r g (ds.map .lit) gs ↔ gs = ds.map .value := by
  constructor
  · rintro ⟨len, all⟩
    refine List.ext_getElem? fun i => ?_
    rw [List.getElem?_map]
    match e : ds[i]?, e' : gs[i]? with
    | none, none => rfl
    | none, some _ =>
      have := (List.getElem?_eq_some_iff.1 e').1
      simp at e len; omega
    | some _, none =>
      have := (List.getElem?_eq_some_iff.1 e).1
      simp at e' len; omega
    | some d, some x =>
      have k := h d (List.mem_of_getElem? e)
      rw [(comes_scalar k.1 k.2).1 (all i _ _ (by rw [List.getElem?_map, e]; rfl) e')]; rfl
  · rintro rfl
    refine ⟨by simp, fun i a x ha hx => ?_⟩
    rw [List.getElem?_map] at ha hx
    match e : ds[i]? with
    | none => simp [e] at ha
    | some d =>
      have k := h d (List.mem_of_getElem? e)
      simp only [e, Option.map_some, Option.some.injEq] at ha hx
      subst ha; subst hx; exact (comes_scalar k.1 k.2).2 rfl

/-! ## Checks -/

theorem value_injective {ds es : List Data} (h : ds.map Given.value = es.map .value) : ds = es :=
  (List.map_inj_right (fun _ _ e => by cases e; rfl)).1 h

/-- A check that some values write reads scalars as the atom they write. -/
theorem settles_check {h ds a} (k : Data.Ready M.host ds) :
    Means M (.settles E (.term f r g (.call h (ds.map .lit))) a) ↔ Atom.Written h ds a := by
  constructor
  · intro m
    cases m.last with
    | call q => cases q with
      | check b c => cases value_injective ((args_scalars k).1 b); exact c
    | _ q => cases q
  · intro w; exact .call (.check ((args_scalars k).2 rfl) w)

/-- The checks this module speaks of, which are atoms of the scalars they are written with. -/
def Fn.atoms : List Fn := [.min, .max, .above, .beneath, .neq]

theorem tries_check {h ds a j} (k : Data.Ready M.host ds) (m : h ∈ Fn.atoms)
    (w : ∀ b, Atom.Written h ds b ↔ b = a) :
    Means M (.tries true E (.term f r g (.call h (ds.map .lit))) j) ↔ a.Holds M.host j := by
  constructor
  · intro t
    generalize e : ds.map Val.lit = as at t
    cases t.last with
    | conjunction q => cases q with | atom b c => subst e; cases (w _).1 ((settles_check k).1 b); exact c
    | container q => cases q with | shape h => exact h.elim
    | _ q => cases q <;> simp only [Fn.atoms, List.mem_cons, List.not_mem_nil, or_false] at m <;>
      rcases m with m | m | m | m | m <;> simp_all
  · intro t; exact .conjunction (.atom ((settles_check k).2 ((w _).2 rfl)) t)

theorem tries_check_not {h ds a j} (k : Data.Ready M.host ds) (m : h ∈ Fn.atoms)
    (w : ∀ b, Atom.Written h ds b ↔ b = a) :
    Means M (.tries false E (.term f r g (.call h (ds.map .lit))) j) ↔ ¬ a.Holds M.host j := by
  constructor
  · intro t
    generalize e : ds.map Val.lit = as at t
    cases t.last with
    | conjunction q => cases q with
      | atomNot b c => subst e; cases (w _).1 ((settles_check k).1 b); exact c
    | container q => cases q with | shapeNot h => exact h.elim
    | call q => cases q with | unwritten _ b _ _ n =>
      subst e; cases (args_scalars k).1 b
      exact (n _ _ rfl ((w _).2 rfl)).elim
    | _ q => cases q <;> simp only [Fn.atoms, List.mem_cons, List.not_mem_nil, or_false] at m <;>
      rcases m with m | m | m | m | m <;> simp_all
  · intro t; exact .conjunction (.atomNot ((settles_check k).2 ((w _).2 rfl)) t)

section
variable {j a b c : Data}

theorem written_bound {h a b} {at_ : Data → Atom} (m : (h, at_ a) ∈
    [(Fn.min, Atom.min a), (.max, .max a), (.above, .above a), (.beneath, .beneath a)]) :
    Atom.Written h [a] b ↔ b = at_ a := by
  constructor
  · intro w
    simp only [List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at m
    rcases m with ⟨rfl, e⟩ | ⟨rfl, e⟩ | ⟨rfl, e⟩ | ⟨rfl, e⟩ <;> rw [e] <;>
      cases w with | bound k => simpa using k
  · rintro rfl; exact .bound m

theorem written_neq {ds b} (n : ds ≠ []) (k : ∀ d, d ∈ ds → d.Scalar) :
    Atom.Written .neq ds b ↔ b = .neq ds := by
  constructor
  · intro w
    cases w with
    | bound k => simp at k
    | neq => rfl
    | neqList => exact (k _ (.head _)).elim
  · rintro rfl
    exact .neq n (by rintro xs rfl; exact k _ (.head _))

@[aontu] theorem tries_min (k : Data.Ready M.host [a]) :
    Means M (.tries true E (.term f r g (.call .min [.lit a])) j) ↔ AtMost M.host a j :=
  tries_check k (by decide) fun _ => written_bound (at_ := .min) (by simp)
@[aontu] theorem tries_min_not (k : Data.Ready M.host [a]) :
    Means M (.tries false E (.term f r g (.call .min [.lit a])) j) ↔ ¬ AtMost M.host a j :=
  tries_check_not k (by decide) fun _ => written_bound (at_ := .min) (by simp)
@[aontu] theorem tries_max (k : Data.Ready M.host [a]) :
    Means M (.tries true E (.term f r g (.call .max [.lit a])) j) ↔ AtMost M.host j a :=
  tries_check k (by decide) fun _ => written_bound (at_ := .max) (by simp)
@[aontu] theorem tries_max_not (k : Data.Ready M.host [a]) :
    Means M (.tries false E (.term f r g (.call .max [.lit a])) j) ↔ ¬ AtMost M.host j a :=
  tries_check_not k (by decide) fun _ => written_bound (at_ := .max) (by simp)
@[aontu] theorem tries_above (k : Data.Ready M.host [a]) :
    Means M (.tries true E (.term f r g (.call .above [.lit a])) j) ↔
      AtMost M.host a j ∧ ¬ AtMost M.host j a :=
  tries_check k (by decide) fun _ => written_bound (at_ := .above) (by simp)
@[aontu] theorem tries_above_not (k : Data.Ready M.host [a]) :
    Means M (.tries false E (.term f r g (.call .above [.lit a])) j) ↔
      ¬ (AtMost M.host a j ∧ ¬ AtMost M.host j a) :=
  tries_check_not k (by decide) fun _ => written_bound (at_ := .above) (by simp)
@[aontu] theorem tries_beneath (k : Data.Ready M.host [a]) :
    Means M (.tries true E (.term f r g (.call .beneath [.lit a])) j) ↔
      AtMost M.host j a ∧ ¬ AtMost M.host a j :=
  tries_check k (by decide) fun _ => written_bound (at_ := .beneath) (by simp)
@[aontu] theorem tries_beneath_not (k : Data.Ready M.host [a]) :
    Means M (.tries false E (.term f r g (.call .beneath [.lit a])) j) ↔
      ¬ (AtMost M.host j a ∧ ¬ AtMost M.host a j) :=
  tries_check_not k (by decide) fun _ => written_bound (at_ := .beneath) (by simp)

/-- What `neq` asks of a datum. -/
def Apart (ds : List Data) (j : Data) : Prop := OnAll ds fun d => d.Comparable j ∧ ¬ d.Same j

theorem tries_neq {ds} (n : ds ≠ []) (k : Data.Ready M.host ds) :
    Means M (.tries true E (.term f r g (.call .neq (ds.map .lit))) j) ↔ Apart ds j :=
  tries_check k (by decide) fun _ => written_neq n fun d hd => (k d hd).1
theorem tries_neq_not {ds} (n : ds ≠ []) (k : Data.Ready M.host ds) :
    Means M (.tries false E (.term f r g (.call .neq (ds.map .lit))) j) ↔ ¬ Apart ds j :=
  tries_check_not k (by decide) fun _ => written_neq n fun d hd => (k d hd).1

@[aontu] theorem tries_neq_one (k : Data.Ready M.host [a]) :
    Means M (.tries true E (.term f r g (.call .neq [.lit a])) j) ↔ Apart [a] j :=
  tries_neq (List.cons_ne_nil _ _) k
@[aontu] theorem tries_neq_one_not (k : Data.Ready M.host [a]) :
    Means M (.tries false E (.term f r g (.call .neq [.lit a])) j) ↔ ¬ Apart [a] j :=
  tries_neq_not (List.cons_ne_nil _ _) k
@[aontu] theorem tries_neq_two (k : Data.Ready M.host [a, b]) :
    Means M (.tries true E (.term f r g (.call .neq [.lit a, .lit b])) j) ↔ Apart [a, b] j :=
  tries_neq (List.cons_ne_nil _ _) k
@[aontu] theorem tries_neq_two_not (k : Data.Ready M.host [a, b]) :
    Means M (.tries false E (.term f r g (.call .neq [.lit a, .lit b])) j) ↔ ¬ Apart [a, b] j :=
  tries_neq_not (List.cons_ne_nil _ _) k
end

/-! ## The domains bounds compare in -/

attribute [aontu] Data.Scalar

@[aontu] theorem atMost_num_left {x j} : AtMost H (.num x) j ↔ ∃ y, j = .num y ∧ x.val ≤ y.val := by
  constructor
  · intro h; cases h with
    | num h => exact ⟨_, rfl, h⟩
    | text h => cases h
  · rintro ⟨_, rfl, h⟩; exact .num h
@[aontu] theorem atMost_num_right {x j} : AtMost H j (.num x) ↔ ∃ y, j = .num y ∧ y.val ≤ x.val := by
  constructor
  · intro h; cases h with
    | num h => exact ⟨_, rfl, h⟩
    | text _ h => cases h
  · rintro ⟨_, rfl, h⟩; exact .num h

/-- The datum is a text that has `P`. -/
@[aontu] def Data.Reads (P : String → Prop) (j : Data) : Prop :=
  (∃ t, j = .str t ∧ P t) ∨ ∃ b, j = .addr b ∧ P b.text

@[aontu] theorem atMost_str_left {s j} : AtMost H (.str s) j ↔ j.Reads (s ≤ ·) := by
  constructor
  · intro h; cases h with | text a b c =>
    cases a; cases b
    · exact .inl ⟨_, rfl, c⟩
    · exact .inr ⟨_, rfl, c⟩
  · rintro (⟨_, rfl, h⟩ | ⟨_, rfl, h⟩)
    · exact .text .str .str h
    · exact .text .str .addr h
@[aontu] theorem atMost_str_right {s j} : AtMost H j (.str s) ↔ j.Reads (· ≤ s) := by
  constructor
  · intro h; cases h with | text a b c =>
    cases b; cases a
    · exact .inl ⟨_, rfl, c⟩
    · exact .inr ⟨_, rfl, c⟩
  · rintro (⟨_, rfl, h⟩ | ⟨_, rfl, h⟩)
    · exact .text .str .str h
    · exact .text .addr .str h
@[aontu] theorem atMost_bool {b j} : ¬ AtMost H (.bool b) j := by
  intro h; cases h with | text a => cases a
@[aontu] theorem atMost_null {j} : ¬ AtMost H .null j := by intro h; cases h with | text a => cases a

@[aontu] theorem comparable_num {x j} : (Data.num x).Comparable j ↔ ∃ y, j = .num y := by
  constructor
  · intro h; cases h with
    | num => exact ⟨_, rfl⟩
    | text h => cases h
  · rintro ⟨_, rfl⟩; exact .num
@[aontu] theorem comparable_str {x j} : (Data.str x).Comparable j ↔ j.Reads fun _ => True := by
  constructor
  · intro h; cases h with | text _ b =>
    cases b
    · exact .inl ⟨_, rfl, trivial⟩
    · exact .inr ⟨_, rfl, trivial⟩
  · rintro (⟨_, rfl, h⟩ | ⟨_, rfl, h⟩)
    · exact .text .str .str
    · exact .text .str .addr
@[aontu] theorem comparable_bool {x j} : ¬ (Data.bool x).Comparable j := by
  intro h; cases h with | text a => cases a
@[aontu] theorem comparable_null {j} : ¬ Data.null.Comparable j := by
  intro h; cases h with | text a => cases a
attribute [aontu] Apart

/-- A lower bound above an upper one leaves no number. -/
@[aontu] theorem no_window {p q : Rat} :
    (∀ x : Number, x.val < p ∨ q < x.val) ↔ q < p := by
  constructor
  · intro h
    rcases h ⟨.integer, p⟩ with h | h
    · exact (Rat.lt_irrefl h).elim
    · exact h
  · intro h x
    by_cases k : x.val < p
    · exact .inl k
    · exact .inr (by grind)

end Aontu
