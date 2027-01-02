import Conformance.Seals
import Conformance.Bounds

/-!
# Trials, read backwards

The rules of `must`, `nof`, `when`, `contains`, `rest` and `len`, and of the counts they are held to
where the count is written as a scalar, a kind or a constraint.
-/

namespace Aontu

variable {M : Setting} {E : Env} {f : String} {r : Place} {g : List (List Part)} {j : Data} {b : Bool}

attribute [aontu] Tried

/-- The trials, and `len`. -/
def Fn.trials : List Fn := [.len, .must, .nof, .when, .contains, .rest]

/-- Only the rules of trials say how a call of one is tried. -/
theorem tries_trial {h as} (n : h ∈ Fn.trials) (k : Means M (.tries b E (.term f r g (.call h as)) j)) :
    TrialRule M (Means M) (.tries b E (.term f r g (.call h as)) j) := by
  have none : h ∉ ([.min, .max, .above, .beneath, .neq, .mulof, .re, .format, .parse, .empty, .unique] :
      List Fn) := by
    simp only [Fn.trials, List.mem_cons, List.not_mem_nil, or_false] at n
    rcases n with rfl | rfl | rfl | rfl | rfl | rfl <;> decide
  cases k.last with
  | trial r => exact r
  | conjunction r => cases r <;> rename_i a _ <;> exact absurd a (settles_none none)
  | call r => cases r; exact (none (Atom.Written.fn ‹_›)).elim
  | container r => cases r <;> contradiction
  | mark r | «seal» r =>
    cases r <;> simp only [Fn.trials, List.mem_cons, List.not_mem_nil, or_false] at n <;>
      rcases n with h | h | h | h | h | h <;> simp_all
  | _ r => cases r

/-- A constraint reads as itself. -/
theorem alts_check {h as ws} (n : h ∈ Fn.trials) : Means M (.alts E [.term f r g (.call h as)] ws) ↔
    ws = [.of (.term f r g (.call h as))] := by
  simp only [Fn.trials, List.mem_cons, List.not_mem_nil, or_false] at n
  constructor
  · intro k
    rcases n with rfl | rfl | rfl | rfl | rfl | rfl <;> read_back k
  · rintro rfl
    rcases n with rfl | rfl | rfl | rfl | rfl | rfl <;> exact .conjunction (.plain (by simp [Part.Plain, Fn.checks]))

@[aontu] theorem alts_len {as ws} : Means M (.alts E [.term f r g (.call .len as)] ws) ↔
    ws = [.of (.term f r g (.call .len as))] := alts_check (by decide)
@[aontu] theorem alts_must {as ws} : Means M (.alts E [.term f r g (.call .must as)] ws) ↔
    ws = [.of (.term f r g (.call .must as))] := alts_check (by decide)
@[aontu] theorem alts_nof {as ws} : Means M (.alts E [.term f r g (.call .nof as)] ws) ↔
    ws = [.of (.term f r g (.call .nof as))] := alts_check (by decide)
@[aontu] theorem alts_when {as ws} : Means M (.alts E [.term f r g (.call .when as)] ws) ↔
    ws = [.of (.term f r g (.call .when as))] := alts_check (by decide)
@[aontu] theorem alts_contains {as ws} : Means M (.alts E [.term f r g (.call .contains as)] ws) ↔
    ws = [.of (.term f r g (.call .contains as))] := alts_check (by decide)
@[aontu] theorem alts_rest {as ws} : Means M (.alts E [.term f r g (.call .rest as)] ws) ↔
    ws = [.of (.term f r g (.call .rest as))] := alts_check (by decide)

/-! ## One term tried -/

@[aontu] theorem tries_must {c m} : Means M (.tries b E (.term f r g (.call .must [c, m])) j) ↔
    Means M (Tried E (.term f r g c) j b) := by
  constructor
  · intro k; cases tries_trial (by decide) k; assumption
  · intro k; exact .trial (.must k)

@[aontu] theorem tries_when {c t} : Means M (.tries b E (.term f r g (.call .when [c, t])) j) ↔
    (Means M (Tried E (.term f r g c) j true) ∧ Means M (Tried E (.term f r g t) j b)) ∨
      (b = true ∧ Means M (Tried E (.term f r g c) j false)) := by
  constructor
  · intro k
    cases tries_trial (by decide) k with
    | whenThen a b => exact .inl ⟨a, b⟩
    | whenPass a => exact .inr ⟨rfl, a⟩
  · rintro (⟨a, b⟩ | ⟨rfl, a⟩)
    · exact .trial (.whenThen a b)
    · exact .trial (.whenPass a)

@[aontu] theorem tries_when_else {c t e} :
    Means M (.tries b E (.term f r g (.call .when [c, t, e])) j) ↔
    (Means M (Tried E (.term f r g c) j true) ∧ Means M (Tried E (.term f r g t) j b)) ∨
      (Means M (Tried E (.term f r g c) j false) ∧ Means M (Tried E (.term f r g e) j b)) := by
  constructor
  · intro k
    cases tries_trial (by decide) k with
    | whenThen a b => exact .inl ⟨a, b⟩
    | whenElse a b => exact .inr ⟨a, b⟩
  · rintro (⟨a, b⟩ | ⟨a, b⟩)
    · exact .trial (.whenThen a b)
    · exact .trial (.whenElse a b)

/-! ## Counts -/

/-- A kind, a constraint, `any` or `nil` is a constraint to a call, whatever stands around it. -/
theorem comes_constraint {v : Val} (c : (Part.term f r g v).Constrains)
    (self : ∀ {ws}, Means M (.alts E [.term f r g v] ws) ↔ ws = [.of (.term f r g v)])
    (o : (Alt.of (.term f r g v)).settled = .of (.term f r g v)) {x} :
    Comes M (Means M) E (.term f r g v) x ↔ x = .constraint := by
  have one {bs l} (c : Chosen M (Means M) E [.term f r g v] bs) (t : Settlement bs l) :
      l = .of (.term f r g v) := by
    cases c with | strongest a b _ =>
    cases self.1 a
    exact (settlement_same (by simpa using b.2.1) b.1).1 t
  have whole {bs} (c : Chosen M (Means M) E [.term f r g v] bs) :
      Settlement bs (.of (.term f r g v)) := by
    cases c with | strongest a b _ =>
    cases self.1 a
    exact (settlement_same (by simpa using b.2.1) b.1).2 rfl
  have lit {d} : ¬ (Alt.of (.term f r g v)).HasLit d := by
    rintro ⟨_, _, _, h⟩; simp only [Alt.of, List.mem_singleton] at h; exact c.2 _ _ _ _ h.symm
  have bare {d} : ¬ Means M (.builds E (.of (.term f r g v)) (.value d)) := by
    intro m
    cases m.last with
    | generation q => cases q with
      | lit h => exact lit h
      | map h => obtain ⟨_, _, h⟩ := h; simp [Alt.of] at h
      | list h => obtain ⟨_, _, _, h⟩ := h; simp [Alt.of] at h
    | _ q => cases q
  constructor
  · intro m
    cases m with
    | constraint => rfl
    | value a => cases a.last with
      | generation q => cases q with
        | value _ c b => have := b _ (whole c); rw [o] at this; exact (bare this).elim
      | _ q => cases q
    | choice a b c n =>
      cases self.1 a
      exact (n (by rw [List.mem_singleton.1 b, List.mem_singleton.1 c])).elim
    | waits n => exact (n c).elim
    | absent a => cases a.last with
      | generation q => cases q with
        | absent _ c b =>
          have := b _ (whole c); rw [o] at this
          cases this.last with
          | generation q => cases q with
            | absence h => simp [Alt.of, Alt.Absent] at h
          | _ q => cases q
      | _ q => cases q
    | broken n => exact (n c).elim
  · rintro rfl; exact .constraint c

theorem counts_scalar {d : Data} (s : d.Scalar) (wf : d.WellFormed M.host) {n : Nat} :
    Counts M (Means M) E (.term f r g (.lit d)) n b ↔ (b = true ↔ d = .num ⟨.integer, n⟩) := by
  constructor
  · intro h
    cases h with
    | value c e => cases (comes_scalar s wf).1 c; exact e
    | constraint c e => cases (comes_scalar s wf).1 c; simp at e
    | uncountable c e => cases (comes_scalar s wf).1 c; simp at e
    | unmade c e => cases (comes_scalar s wf).1 c; simp at e
  · intro h; exact .value ((comes_scalar s wf).2 rfl) h

@[aontu] theorem counts_num {x : Number} (wf : (Data.num x).WellFormed M.host) {n : Nat} :
    Counts M (Means M) E (.term f r g (.lit (.num x))) n b ↔
      (b = true ↔ x.leaf = .integer ∧ x.val = (n : Rat)) := by
  rw [counts_scalar (d := .num x) trivial wf]; obtain ⟨l, v⟩ := x; simp

theorem counts_constraint {v : Val} (c : (Part.term f r g v).Constrains)
    (self : ∀ {ws}, Means M (.alts E [.term f r g v] ws) ↔ ws = [.of (.term f r g v)])
    (o : (Alt.of (.term f r g v)).settled = .of (.term f r g v)) {n : Nat} :
    Counts M (Means M) E (.term f r g v) n b ↔
      (¬ (Part.term f r g v).Uncountable ∧
        Means M (.judges b E [.term f r g v] (.num ⟨.integer, n⟩))) ∨
      ((Part.term f r g v).Uncountable ∧ b = false) := by
  have comes {x} := comes_constraint c self o (x := x)
  constructor
  · intro h
    cases h with
    | value c => cases comes.1 c
    | constraint _ _ a u t =>
      cases self.1 a
      exact .inl ⟨u _ (.head _) _ (.head _), t⟩
    | uncountable _ _ a hw hq u =>
      cases self.1 a
      simp only [List.mem_singleton] at hw; subst hw
      simp only [Alt.of, List.mem_singleton] at hq; subst hq
      exact .inr ⟨u, rfl⟩
    | unmade c e => cases comes.1 c; simp at e
  · rintro (⟨u, t⟩ | ⟨u, rfl⟩)
    · exact .constraint (comes.2 rfl) (by simp) (self.2 rfl) (by simpa [Alt.of] using u) t
    · exact .uncountable (comes.2 rfl) (by simp) (self.2 rfl) (.head _) (.head _) u

section
variable {n : Nat}

theorem settled_call {h as} (a : h ≠ .open_) (b : h ≠ .close) :
    (Alt.of (.term f r g (.call h as))).settled = .of (.term f r g (.call h as)) := by
  cases as <;> simp [Alt.of, Alt.settled, Part.isBare, Ne.symm a, Ne.symm b]

local macro "count" t:term : tactic => `(tactic| (
  rw [counts_constraint ⟨by simp [Part.Plain, Fn.checks], by simp⟩ $t
    (by first
      | exact settled_call (by decide) (by decide)
      | simp [Alt.of, Alt.settled, Part.isBare])]
  simp [Part.Uncountable]))
@[aontu] theorem counts_kind {k} : Counts M (Means M) E (.term f r g (.kind k)) n b ↔
    Means M (.judges b E [.term f r g (.kind k)] (.num ⟨.integer, n⟩)) := by count alts_kind
@[aontu] theorem counts_any : Counts M (Means M) E (.term f r g .any) n b ↔ b = false := by
  count alts_any
@[aontu] theorem counts_min {as} : Counts M (Means M) E (.term f r g (.call .min as)) n b ↔
    Means M (.judges b E [.term f r g (.call .min as)] (.num ⟨.integer, n⟩)) := by count alts_min
@[aontu] theorem counts_max {as} : Counts M (Means M) E (.term f r g (.call .max as)) n b ↔
    Means M (.judges b E [.term f r g (.call .max as)] (.num ⟨.integer, n⟩)) := by count alts_max
@[aontu] theorem counts_above {as} : Counts M (Means M) E (.term f r g (.call .above as)) n b ↔
    Means M (.judges b E [.term f r g (.call .above as)] (.num ⟨.integer, n⟩)) := by count alts_above
@[aontu] theorem counts_beneath {as} : Counts M (Means M) E (.term f r g (.call .beneath as)) n b ↔
    Means M (.judges b E [.term f r g (.call .beneath as)] (.num ⟨.integer, n⟩)) := by
  count alts_beneath
@[aontu] theorem counts_neq {as} : Counts M (Means M) E (.term f r g (.call .neq as)) n b ↔
    Means M (.judges b E [.term f r g (.call .neq as)] (.num ⟨.integer, n⟩)) := by count alts_neq
@[aontu] theorem counts_must {as} : Counts M (Means M) E (.term f r g (.call .must as)) n b ↔
    b = false := by count alts_must
end

/-! ## Terms tried and counted -/

/-- Try each term on the datum beside it, and `P` holds of how they come out. -/
@[aontu] def Trials (M : Setting) (E : Env) : List (Part × Data) → (List Bool → Prop) → Prop
  | [], P => P []
  | (c, j) :: cs, P =>
      Also (Means M (Tried E c j true)) (Trials M E cs fun bs => P (true :: bs)) ∨
        Also (Means M (Tried E c j false)) (Trials M E cs fun bs => P (false :: bs))

theorem trials_iff {cs P} : Trials M E cs P ↔ ∃ bs : List Bool, bs.length = cs.length ∧
    (∀ (i : Nat) c x, cs[i]? = some c → bs[i]? = some x → Means M (Tried E c.1 c.2 x)) ∧ P bs := by
  induction cs generalizing P with
  | nil => simp [Trials]
  | cons c cs ih =>
    obtain ⟨c, j⟩ := c
    have step (x : Bool) : Also (Means M (Tried E c j x)) (Trials M E cs fun bs => P (x :: bs)) ↔
        ∃ bs : List Bool, (x :: bs).length = ((c, j) :: cs).length ∧ (∀ (i : Nat) c' y,
          ((c, j) :: cs)[i]? = some c' → (x :: bs)[i]? = some y → Means M (Tried E c'.1 c'.2 y)) ∧
          P (x :: bs) := by
      rw [ih]
      constructor
      · rintro ⟨a, bs, l, t, p⟩
        refine ⟨bs, by simp [l], ?_, p⟩
        intro i c' y h k
        cases i with
        | zero => cases h; cases k; exact a
        | succ i => exact t i _ _ h k
      · rintro ⟨bs, l, t, p⟩
        exact ⟨t 0 _ _ rfl rfl, bs, by simpa using l, fun i c' y h k => t (i + 1) _ _ h k, p⟩
    simp only [Trials, step]
    constructor
    · rintro (⟨bs, h⟩ | ⟨bs, h⟩) <;> exact ⟨_, h⟩
    · rintro ⟨bs, l, t⟩
      match bs, l, t with
      | true :: bs, l, t => exact .inl ⟨bs, l, t⟩
      | false :: bs, l, t => exact .inr ⟨bs, l, t⟩

theorem countP_range (bs : List Bool) (h : Nat → Bool)
    (e : ∀ (i : Nat) (l : i < bs.length), h i = bs[i]) :
    (List.range bs.length).countP h = bs.countP id := by
  have : bs = (List.range bs.length).map h := by
    refine List.ext_getElem (by simp) fun i a c => ?_
    simp [e i a]
  conv => rhs; rw [this, List.countP_map]
  rfl

@[aontu] theorem tries_nof {n cs} : Means M (.tries b E (.term f r g (.call .nof (n :: cs))) j) ↔
    Trials M E (cs.map fun c => (.term f r g c, j)) fun bs =>
      Counts M (Means M) E (.term f r g n) (bs.countP id) b := by
  rw [trials_iff]
  constructor
  · intro k
    cases tries_trial (by decide) k with | @nof _ _ _ _ _ _ _ _ h t c =>
    refine ⟨(List.range cs.length).map h, by simp, ?_, ?_⟩
    · intro i c x a e
      simp only [List.getElem?_map, Option.map_eq_some_iff] at a e
      obtain ⟨c, a, rfl⟩ := a
      obtain ⟨i', e, rfl⟩ := e
      obtain ⟨_, e⟩ := List.getElem?_eq_some_iff.1 e
      simp at e; subst e; exact t _ _ a
    · rw [List.countP_map]; exact c
  · rintro ⟨bs, l, t, c⟩
    rw [List.length_map] at l
    refine .trial (.nof (h := fun i => bs[i]?.getD false) ?_ ?_)
    · intro i c a
      have := (List.getElem?_eq_some_iff.1 a).1
      have e : bs[i]? = some bs[i] := List.getElem?_eq_getElem (by omega)
      simp only [e, Option.getD_some]; exact t i (.term f r g c, j) _ (by simp [a]) e
    · rw [← l, countP_range bs _ (by intro i h; simp [h])]; exact c

/-! ## Size -/

@[aontu] theorem size_map {H fs n} : (Data.map fs).Size H n ↔ n = fs.length :=
  ⟨fun | .map => rfl, fun h => h ▸ .map⟩
@[aontu] theorem size_list {H xs n} : (Data.list xs).Size H n ↔ n = xs.length :=
  ⟨fun | .list => rfl, fun h => h ▸ .list⟩
@[aontu] theorem size_str {H s n} : (Data.str s).Size H n ↔ n = s.length :=
  ⟨fun | .str => rfl, fun h => h ▸ .str⟩
@[aontu] theorem size_num {H x n} : ¬ (Data.num x).Size H n := nofun
@[aontu] theorem size_bool {H x n} : ¬ (Data.bool x).Size H n := nofun
@[aontu] theorem size_null {H n} : ¬ Data.null.Size H n := nofun

@[aontu] theorem tries_len {n} : Means M (.tries b E (.term f r g (.call .len [n])) j) ↔
    (∃ k, Also (j.Size M.host k) (Counts M (Means M) E (.term f r g n) k b)) ∨
      (b = false ∧ ∀ k, ¬ j.Size M.host k) := by
  constructor
  · intro k
    cases tries_trial (by decide) k with
    | len a b => exact .inl ⟨_, a, b⟩
    | lenNone a => exact .inr ⟨rfl, a⟩
  · rintro (⟨_, a, b⟩ | ⟨rfl, a⟩)
    · exact .trial (.len a b)
    · exact .trial (.lenNone a)

/-! ## Members tried -/

theorem Data.Bag.member {j : Data} {x} {xs : List Data} (h : j.Bag xs) : x ∈ xs ↔ ∃ k, j.Member k x := by
  cases h with
  | list => rw [List.mem_iff_getElem?]
            constructor
            · rintro ⟨i, e⟩; exact ⟨_, .list e⟩
            · rintro ⟨_, m⟩; cases m; exact ⟨_, ‹_›⟩
  | map p =>
    simp only [List.mem_map, Prod.exists, exists_eq_right, p.mem_iff]
    exact exists_congr fun k => member_map.symm

@[aontu] theorem bag_list {xs ys} : (Data.list xs).Bag ys ↔ ys = xs :=
  ⟨fun | .list => rfl, fun h => h ▸ .list⟩
@[aontu] theorem bag_num {x ys} : ¬ (Data.num x).Bag ys := nofun
@[aontu] theorem bag_str {x ys} : ¬ (Data.str x).Bag ys := nofun
@[aontu] theorem bag_bool {x ys} : ¬ (Data.bool x).Bag ys := nofun
@[aontu] theorem bag_null {ys} : ¬ Data.null.Bag ys := nofun

/-- Trying each member alone, where no two are the same: the outcomes in order, or one for each. -/
theorem members_tried {c : Part} {xs : List Data} (d : xs.Nodup) {P : (List Bool) → Prop} :
    (∃ h : Data → Bool, (∀ x, x ∈ xs → Means M (Tried E c x (h x))) ∧ P (xs.map h)) ↔
    Trials M E (xs.map fun x => (c, x)) P := by
  rw [trials_iff]
  constructor
  · rintro ⟨h, t, p⟩
    refine ⟨xs.map h, by simp, ?_, p⟩
    intro i d x a e
    simp only [List.getElem?_map, Option.map_eq_some_iff] at a e
    obtain ⟨y, a, rfl⟩ := a
    obtain ⟨z, e, rfl⟩ := e
    cases a.symm.trans e
    exact t _ (List.mem_of_getElem? a)
  · rintro ⟨bs, l, t, p⟩
    classical
    rw [List.length_map] at l
    have at_ (i : Nat) (a : i < xs.length) (b : i < bs.length) :
        decide (∃ k : Nat, xs[k]? = some xs[i] ∧ bs[k]? = some true) = bs[i] := by
      have same {k : Nat} (e : xs[k]? = some xs[i]) : k = i := by
        obtain ⟨hk, e⟩ := List.getElem?_eq_some_iff.1 e
        rcases Nat.lt_trichotomy k i with l | l | l
        · exact (List.pairwise_iff_getElem.1 d _ _ hk a l e).elim
        · exact l
        · exact (List.pairwise_iff_getElem.1 d _ _ a hk l e.symm).elim
      rw [Bool.eq_iff_iff, decide_eq_true_iff]
      constructor
      · rintro ⟨k, e, h⟩; cases same e; simpa [b] using h
      · intro h; exact ⟨i, by simp [a], by simp [b, h]⟩
    refine ⟨fun x => decide (∃ k : Nat, xs[k]? = some x ∧ bs[k]? = some true), fun x hx => ?_, ?_⟩
    · obtain ⟨i, hi, rfl⟩ := List.getElem_of_mem hx
      have hb : i < bs.length := by omega
      simp only [at_ i hi hb]
      exact t i (c, xs[i]) _ (by simp [hi]) (by simp [hb])
    · have : (xs.map fun x => decide (∃ k : Nat, xs[k]? = some x ∧ bs[k]? = some true)) = bs := by
        refine List.ext_getElem (by simp [l]) fun i a b => ?_
        rw [List.getElem_map, at_ i (by simpa using a) b]
      rw [this]; exact p

@[aontu] theorem tries_contains {c n xs} (d : xs.Nodup) :
    Means M (.tries b E (.term f r g (.call .contains [c, n])) (.list xs)) ↔
    Trials M E (xs.map fun x => (.term f r g c, x)) fun bs =>
      Counts M (Means M) E (.term f r g n) (bs.countP id) b := by
  rw [← members_tried d]
  simp only [List.countP_map, Function.comp_def, id]
  constructor
  · intro k
    cases tries_trial (by decide) k with
    | contains a t c => cases a; exact ⟨_, t, c⟩
    | containsNone a => exact (a _ .list).elim
  · rintro ⟨h, t, c⟩; exact .trial (.contains .list t c)

@[aontu] theorem tries_contains_one {c xs} (d : xs.Nodup) :
    Means M (.tries b E (.term f r g (.call .contains [c])) (.list xs)) ↔
    Trials M E (xs.map fun x => (.term f r g c, x)) fun bs => (b = true ↔ 1 ≤ bs.countP id) := by
  rw [← members_tried d]
  simp only [List.countP_map, Function.comp_def, id]
  constructor
  · intro k
    cases tries_trial (by decide) k with
    | containsOne a t c => cases a; exact ⟨_, t, c⟩
    | containsNone a => exact (a _ .list).elim
  · rintro ⟨h, t, c⟩; exact .trial (.containsOne .list t c)

/-- What has no members is refused. -/
theorem tries_contains_none {as} (n : ∀ xs, ¬ j.Bag xs) :
    Means M (.tries b E (.term f r g (.call .contains as)) j) ↔ b = false := by
  constructor
  · intro k
    cases tries_trial (by decide) k with
    | contains a | containsOne a => exact (n _ a).elim
    | containsNone => rfl
  · rintro rfl; exact .trial (.containsNone n)
@[aontu] theorem tries_contains_num {as x} :
    Means M (.tries b E (.term f r g (.call .contains as)) (.num x)) ↔ b = false :=
  tries_contains_none fun _ => bag_num
@[aontu] theorem tries_contains_str {as x} :
    Means M (.tries b E (.term f r g (.call .contains as)) (.str x)) ↔ b = false :=
  tries_contains_none fun _ => bag_str

/-! ## The rest -/

/-- With no cover, every member is held to the term. -/
theorem tries_rest_alone {t j} {xs : List Data} (d : xs.Nodup) (m : ∀ x, x ∈ xs ↔ ∃ k, j.Member k x) :
    Means M (.tries b E (.term f r g (.call .rest [t])) j) ↔
    Trials M E (xs.map fun x => (.term f r g t, x)) fun bs => (b = true ↔ ∀ x, x ∈ bs → x = true) := by
  rw [← members_tried d]
  simp only [List.mem_map, forall_exists_index, and_imp, forall_apply_eq_imp_iff₂]
  have all (e : Data → Bool) : (∀ x, x ∈ xs → e x = true) ↔ ∀ k x, j.Member k x → e x = true :=
    ⟨fun h k x a => h x ((m x).2 ⟨k, a⟩), fun h x a => by obtain ⟨k, a⟩ := (m x).1 a; exact h k x a⟩
  constructor
  · intro k
    cases tries_trial (by decide) k with | @rest _ _ _ _ _ _ _ _ _ _ e _ _ a c =>
    refine ⟨e, fun x hx => ?_, c.trans ?_⟩
    · obtain ⟨k, hx⟩ := (m x).1 hx; exact a _ _ hx
    · rw [all]; simp
  · rintro ⟨e, a, c⟩
    refine .trial (.rest (w := fun _ => .unit) (h := fun _ _ _ => true) (e := e) (by simp) (by simp)
      (fun k x hx => a x ((m x).2 ⟨k, hx⟩)) (c.trans ?_))
    rw [all]; simp

@[aontu] theorem tries_rest_list {t xs} (d : xs.Nodup) :
    Means M (.tries b E (.term f r g (.call .rest [t])) (.list xs)) ↔
    Trials M E (xs.map fun x => (.term f r g t, x)) fun bs => (b = true ↔ ∀ x, x ∈ bs → x = true) :=
  tries_rest_alone d fun _ => Data.Bag.list.member
@[aontu] theorem tries_rest_map {t} {fs : List (String × Data)} (d : (fs.map (·.2)).Nodup) :
    Means M (.tries b E (.term f r g (.call .rest [t])) (.map fs)) ↔
    Trials M E ((fs.map (·.2)).map fun x => (.term f r g t, x)) fun bs =>
      (b = true ↔ ∀ x, x ∈ bs → x = true) :=
  tries_rest_alone d fun _ => by simp [member_map]

/-- With a cover of one key, each member is held to the term or to the cover. `ask` is what the cover
reads of a member. -/
theorem tries_rest_cover {t v s} {xs : List (String × Data)} {ask : String × Data → Data}
    (m : ∀ k x, j.Member k x ↔ (k, x) ∈ xs) (vals : (xs.map (·.2)).Nodup) (asks : (xs.map ask).Nodup)
    (which : (s = "keys" ∧ ask = fun x => .str x.1) ∨ (s = "members" ∧ ask = (·.2))) :
    Means M (.tries b E (.term f r g (.call .rest [t, .map [(s, false, v)] none])) j) ↔
    Trials M E ((xs.map (·.2)).map fun x => (.term f r g t, x)) fun es =>
      Trials M E ((xs.map ask).map fun x => (.term f r g v, x)) fun hs =>
        (b = true ↔ ∀ p, p ∈ es.zip hs → p.1 = true ∨ p.2 = true) := by
  have declares {q} : (Alt.of (.map [(s, false, .term f r g v)] none)).Declares q ↔ q = s := by
    simp only [Alt.Declares, Alt.declared, Alt.of, Part.declared]
    by_cases h : s = q <;> simp [h]
    exact fun e => h e.symm
  have declared {q o p} (h : (o, p) ∈ (Alt.of (.map [(s, false, .term f r g v)] none)).declared q) :
      q = s ∧ p = .term f r g v := by
    simp [Alt.declared, Alt.of, Part.declared] at h; simp [h]
  have reads {d} : Cover.Reads j s d ↔ ∃ x, x ∈ xs ∧ ask x = d := by
    rcases which with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
    · constructor
      · intro h
        generalize e : "keys" = q at h
        cases h with
        | key h => exact ⟨_, (m _ _).1 h, rfl⟩
        | _ => simp at e
      · rintro ⟨x, h, rfl⟩; exact .key ((m _ _).2 h)
    · constructor
      · intro h
        generalize e : "members" = q at h
        cases h with
        | member h => exact ⟨_, (m _ _).1 h, rfl⟩
        | _ => simp at e
      · rintro ⟨x, h, rfl⟩; exact .member ((m x.1 _).2 h)
  have evaluates {h k x} : Cover.Evaluates (Alt.of (.map [(s, false, .term f r g v)] none)) h j k x ↔
      h s (ask (k, x)) = true := by
    simp only [Cover.Evaluates, declares]
    rcases which with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;> simp
  have pairs (e h : Data → Bool) : (∀ p, p ∈ ((xs.map (·.2)).map e).zip ((xs.map ask).map h) →
      p.1 = true ∨ p.2 = true) ↔ ∀ k x, j.Member k x → e x = true ∨ h (ask (k, x)) = true := by
    rw [List.map_map, List.map_map, List.zip_map']
    simp only [List.mem_map, forall_exists_index, and_imp, m, Prod.forall, Function.comp]
    exact ⟨fun q k x hx => q _ _ k x hx rfl, fun q a b k x hx e => by cases e; exact q k x hx⟩
  rw [← members_tried vals]
  simp only [← members_tried asks, pairs]
  constructor
  · intro k
    cases tries_trial (by decide) k with | @rest _ _ _ _ _ _ _ _ w h e a c d i =>
    have e0 : w 0 = .of (.map [(s, false, .term f r g v)] none) := by
      simpa using alts_map.1 (a 0 _ rfl)
    refine ⟨e, fun x hx => ?_, h 0 s, fun x hx => ?_, i.trans ?_⟩
    · obtain ⟨y, hy, rfl⟩ := List.mem_map.1 hx; exact d _ _ ((m y.1 y.2).2 hy)
    · obtain ⟨y, hy, rfl⟩ := List.mem_map.1 hx
      exact c 0 s false _ _ (by simp) (by rw [e0]; simp [Alt.declared, Alt.of, Part.declared])
        (reads.2 ⟨_, hy, rfl⟩)
    · simp only [List.length_singleton, Nat.lt_one_iff, exists_eq_left, e0, evaluates]
  · rintro ⟨e, a, h, c, i⟩
    refine .trial (.rest (w := fun _ => .of (.map [(s, false, .term f r g v)] none))
      (h := fun _ _ => h) (e := e) ?_ ?_ (fun k x hx => a x (List.mem_map.2 ⟨_, (m k x).1 hx, rfl⟩))
      (i.trans ?_))
    · intro i c' hi
      cases i with
      | zero => cases hi; exact alts_map.2 rfl
      | succ i => simp at hi
    · intro i q o p d _ hp hd
      obtain ⟨rfl, rfl⟩ := declared hp
      obtain ⟨x, hx, rfl⟩ := reads.1 hd
      exact c _ (List.mem_map.2 ⟨_, hx, rfl⟩)
    · simp only [List.length_singleton, Nat.lt_one_iff, exists_eq_left, evaluates]

/-- The members of a list, each under its position. -/
@[aontu] def Data.listed (xs : List Data) : List (String × Data) := xs.zipIdx.map fun x => (toString x.2, x.1)

section
variable {t v : Val} {fs : List (String × Data)} {xs : List Data}

@[aontu] theorem tries_rest_keys (d : (fs.map (·.2)).Nodup ∧ (fs.map fun x => Data.str x.1).Nodup) :
    Means M (.tries b E (.term f r g (.call .rest [t, .map [("keys", false, v)] none])) (.map fs)) ↔
    Trials M E ((fs.map (·.2)).map fun x => (.term f r g t, x)) fun es =>
      Trials M E ((fs.map fun x => Data.str x.1).map fun x => (.term f r g v, x)) fun hs =>
        (b = true ↔ ∀ p, p ∈ es.zip hs → p.1 = true ∨ p.2 = true) :=
  tries_rest_cover (fun _ _ => member_map) d.1 d.2 (.inl ⟨rfl, rfl⟩)
@[aontu] theorem tries_rest_members (d : (fs.map (·.2)).Nodup) :
    Means M (.tries b E (.term f r g (.call .rest [t, .map [("members", false, v)] none])) (.map fs)) ↔
    Trials M E ((fs.map (·.2)).map fun x => (.term f r g t, x)) fun es =>
      Trials M E ((fs.map (·.2)).map fun x => (.term f r g v, x)) fun hs =>
        (b = true ↔ ∀ p, p ∈ es.zip hs → p.1 = true ∨ p.2 = true) :=
  tries_rest_cover (fun _ _ => member_map) d d (.inr ⟨rfl, rfl⟩)
@[aontu] theorem tries_rest_items (d : ((Data.listed xs).map (·.2)).Nodup) :
    Means M (.tries b E (.term f r g (.call .rest [t, .map [("members", false, v)] none])) (.list xs)) ↔
    Trials M E (((Data.listed xs).map (·.2)).map fun x => (.term f r g t, x)) fun es =>
      Trials M E (((Data.listed xs).map (·.2)).map fun x => (.term f r g v, x)) fun hs =>
        (b = true ↔ ∀ p, p ∈ es.zip hs → p.1 = true ∨ p.2 = true) :=
  tries_rest_cover (fun k x => by
    rw [member_list]
    simp only [Data.listed, List.mem_map, Prod.exists, Prod.mk.injEq, List.mk_mem_zipIdx_iff_getElem?]
    exact ⟨fun ⟨i, a, b⟩ => ⟨x, i, b, a.symm, rfl⟩, fun ⟨_, i, b, a, c⟩ => ⟨i, a.symm, c ▸ b⟩⟩)
    d d (.inr ⟨rfl, rfl⟩)
end

/-- A scalar has no members, so it passes. -/
@[aontu] theorem tries_rest_scalar {t} (s : j.Scalar) :
    Means M (.tries b E (.term f r g (.call .rest [t])) j) ↔ b = true := by
  rw [tries_rest_alone (xs := []) .nil fun x => by simp [s.member]]
  simp [Trials]

end Aontu
