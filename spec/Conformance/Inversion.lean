import Conformance.Induction
import Conformance.Data

/-!
# The rules, read backwards

Each theorem here says what a claim of one shape comes to: it holds exactly where the premises of the
rules that conclude it do. So a proof that something holds and a proof that it does not are both the
rewriting of a claim by these, down to facts about data. Each is an equivalence proved from the rules,
and adds nothing to them.

The simp set `aontu` collects them. A chapter with no theorem here is one whose rows the search
cannot reach.
-/

namespace Aontu

variable {M : Setting} {E : Env}

/-! ## How one term reads -/

/-- The rules that say how one part reads, but for the one that only permutes. -/
inductive Alone (M : Setting) (E : Env) (p : Part) (ws : List Alt) : Prop
  | meet {f r g a b} : p = .term f r g (.meet a b) → ¬ (Val.meet a b).SealClash →
      Means M (.alts E [.term f r g a, .term f r g b] ws) → Alone M E p ws
  | or {f r g arms} {uss : List (List Alt)} : p = .term f r g (.or arms) →
      uss.length = arms.length →
      (∀ (i : Nat) n a us, arms[i]? = some (n, a) → uss[i]? = some us →
        Means M (.alts E [.clear .whole (.term f r g a)] us)) →
      ws = Alt.arms f r g arms uss → Alone M E p ws
  | plain : p.Plain → ws = [.of p] → Alone M E p ws
  | clear {c q us} : p = .clear c q → Means M (.alts E [q] us) → ws = us.map (Alt.cleared c) →
      Alone M E p ws
  | container : ContainerRule M (Means M) (.alts E [p] ws) → Alone M E p ws
  | preference : PreferenceRule M (Means M) (.alts E [p] ws) → Alone M E p ws
  | reference : ReferenceRule M (Means M) (.alts E [p] ws) → Alone M E p ws
  | seal : SealRule M (Means M) (.alts E [p] ws) → Alone M E p ws
  | mark : MarkRule M (Means M) (.alts E [p] ws) → Alone M E p ws
  | call : CallRule M (Means M) (.alts E [p] ws) → Alone M E p ws
  | generator : GeneratorRule M (Means M) (.alts E [p] ws) → Alone M E p ws

/-- `ws` is what the terms `ps` read as, one at a time, met in some order. -/
def Together (M : Setting) (E : Env) (ps : List Part) (ws : List Alt) : Prop :=
  match ps with
  | [] => ws = [Alt.unit]
  | [p] => Alone M E p ws
  | ps => ∃ p q rs us vs, (p :: q :: rs).Perm ps ∧ Means M (.alts E [p] us) ∧
      Means M (.alts E (q :: rs) vs) ∧ ws = Alt.meets us vs

/-- How terms read is how each reads alone, whatever order they are taken in. -/
theorem together {ps ws} (m : Means M (.alts E ps ws)) : Together M E ps ws := by
  suffices ∀ c, Means M c → ∀ E ps ws, c = .alts E ps ws → Together M E ps ws from this _ m _ _ _ rfl
  intro c m
  apply Means.rec (motive_1 := fun c _ => ∀ E ps ws, c = .alts E ps ws → Together M E ps ws)
    (motive_2 := fun c _ => ∀ E ps ws, c = .alts E ps ws → Together M E ps ws)
    (motive_3 := fun _ _ => True) (motive_4 := fun _ _ => True) (motive_5 := fun _ _ => True)
    (motive_6 := fun _ _ => True) (motive_7 := fun _ _ => True) (motive_8 := fun _ _ => True)
    (motive_9 := fun _ _ => True) (motive_10 := fun _ _ => True) (motive_11 := fun _ _ => True)
    (motive_12 := fun _ _ _ _ => True) (motive_13 := fun _ _ _ _ => True)
    (motive_14 := fun _ _ _ _ _ => True) (motive_15 := fun _ _ _ _ _ _ _ => True)
    (motive_16 := fun _ _ _ _ _ => True) (motive_17 := fun _ _ _ _ => True)
    (motive_18 := fun _ _ _ _ => True) (motive_19 := fun _ _ _ => True)
    (motive_20 := fun _ _ _ => True) (motive_21 := fun _ _ _ => True)
    (motive_22 := fun _ _ _ _ _ _ => True) (motive_23 := fun _ _ _ _ _ => True)
    (motive_24 := fun _ _ _ _ _ => True) (motive_25 := fun _ _ _ _ => True)
    (motive_26 := fun _ _ _ _ _ => True) (motive_27 := fun _ _ _ _ => True)
    (motive_28 := fun _ _ _ _ _ _ _ => True) (t := m)
  case trial | generation => rintro _ r - E ps ws rfl; cases r
  case container => rintro _ r - E ps ws rfl; cases ps with
    | nil => cases r
    | cons p ps => cases ps with
      | nil => exact .container r
      | cons => cases r
  case preference => rintro _ r - E ps ws rfl; cases ps with
    | nil => cases r
    | cons p ps => cases ps with
      | nil => exact .preference r
      | cons => cases r
  case reference => rintro _ r - E ps ws rfl; cases ps with
    | nil => cases r
    | cons p ps => cases ps with
      | nil => exact .reference r
      | cons => cases r
  case «seal» => rintro _ r - E ps ws rfl; cases ps with
    | nil => cases r
    | cons p ps => cases ps with
      | nil => exact .seal r
      | cons => cases r
  case mark => rintro _ r - E ps ws rfl; cases ps with
    | nil => cases r
    | cons p ps => cases ps with
      | nil => exact .mark r
      | cons => cases r
  case call => rintro _ r - E ps ws rfl; cases ps with
    | nil => cases r
    | cons p ps => cases ps with
      | nil => exact .call r
      | cons => cases r
  case generator => rintro _ r - E ps ws rfl; cases ps with
    | nil => cases r
    | cons p ps => cases ps with
      | nil => exact .generator r
      | cons => cases r
  all_goals first | (intros; trivial) | skip
  case none => rintro _ _ _ _ ⟨⟩; rfl
  case more => rintro _ _ _ _ _ _ a b - - _ _ _ ⟨⟩; exact ⟨_, _, _, _, _, .refl _, a, b, rfl⟩
  case meet => rintro _ _ _ _ _ _ _ a b - _ _ _ ⟨⟩; exact .meet rfl a b
  case or => rintro _ _ _ _ _ _ a b - _ _ _ ⟨⟩; exact .or rfl a b rfl
  case plain => rintro _ _ a _ _ _ ⟨⟩; exact .plain a rfl
  case clear => rintro _ _ _ _ a - _ _ _ ⟨⟩; exact .clear rfl a rfl
  case order =>
    rintro _ ps qs ws p h t _ _ _ ⟨⟩
    replace t := t _ _ _ rfl
    match ps, p, t with
    | [], p, t => simpa [← List.nil_perm.1 p] using t
    | [a], p, t => simpa [← List.singleton_perm.1 p] using t
    | a :: b :: cs, p, t =>
      match qs, p, t with
      | [], p, _ => simp at p
      | [_], p, _ => simp at p
      | _ :: _ :: _, p, ⟨x, y, zs, us, vs, q, h⟩ => exact ⟨x, y, zs, us, vs, q.trans p, h⟩
  all_goals (intros; simp_all)

/-- Prove the first half of an equivalence below: take each rule that could have concluded the claim,
and drop those that conclude another. -/
local macro "invert" : tactic => `(tactic| (
  intro h
  cases together h <;> (try rename_i r) <;> (try cases ‹_ = _›) <;>
    (try simp only [or_assoc] at *) <;>
    first
    | trivial
    | rfl
    | (cases r <;> first
        | rfl
        | (simp_all [Part.Plain, Fn.OnValues, Fn.isCited, Fn.isComponent, Fn.Needs, Fn.checks]; done))
    | (simp_all [Part.Plain, Fn.checks]; done)))

section
variable {f : String} {r : Place} {g : List (List Part)} {ws : List Alt}

/-- A term that only stands for itself. -/
local macro "itself" : tactic => `(tactic| (
  constructor
  · invert
  · intro h; subst h; refine .conjunction (.plain ?_); simp [Part.Plain, Fn.checks]))

@[aontu] theorem alts_num {x} : Means M (.alts E [.term f r g (.lit (.num x))] ws) ↔
    ws = [.of (.term f r g (.lit (.num x)))] := by itself
@[aontu] theorem alts_str {x} : Means M (.alts E [.term f r g (.lit (.str x))] ws) ↔
    ws = [.of (.term f r g (.lit (.str x)))] := by itself
@[aontu] theorem alts_bool {x} : Means M (.alts E [.term f r g (.lit (.bool x))] ws) ↔
    ws = [.of (.term f r g (.lit (.bool x)))] := by itself
@[aontu] theorem alts_null : Means M (.alts E [.term f r g (.lit .null)] ws) ↔
    ws = [.of (.term f r g (.lit .null))] := by itself
@[aontu] theorem alts_addr {x} : Means M (.alts E [.term f r g (.lit (.addr x))] ws) ↔
    ws = [.of (.term f r g (.lit (.addr x)))] := by itself
@[aontu] theorem alts_typed {t x} : Means M (.alts E [.term f r g (.lit (.typed t x))] ws) ↔
    ws = [.of (.term f r g (.lit (.typed t x)))] := by itself
@[aontu] theorem alts_kind {k} : Means M (.alts E [.term f r g (.kind k)] ws) ↔
    ws = [.of (.term f r g (.kind k))] := by itself
@[aontu] theorem alts_any : Means M (.alts E [.term f r g .any] ws) ↔
    ws = [.of (.term f r g .any)] := by itself
@[aontu] theorem alts_nil : Means M (.alts E [.term f r g .nil] ws) ↔
    ws = [.of (.term f r g .nil)] := by itself
@[aontu] theorem alts_min {as} : Means M (.alts E [.term f r g (.call .min as)] ws) ↔
    ws = [.of (.term f r g (.call .min as))] := by itself
@[aontu] theorem alts_max {as} : Means M (.alts E [.term f r g (.call .max as)] ws) ↔
    ws = [.of (.term f r g (.call .max as))] := by itself
@[aontu] theorem alts_above {as} : Means M (.alts E [.term f r g (.call .above as)] ws) ↔
    ws = [.of (.term f r g (.call .above as))] := by itself
@[aontu] theorem alts_beneath {as} : Means M (.alts E [.term f r g (.call .beneath as)] ws) ↔
    ws = [.of (.term f r g (.call .beneath as))] := by itself
@[aontu] theorem alts_neq {as} : Means M (.alts E [.term f r g (.call .neq as)] ws) ↔
    ws = [.of (.term f r g (.call .neq as))] := by itself

@[aontu] theorem alts_map {fs sp} : Means M (.alts E [.term f r g (.map fs sp)] ws) ↔
    ws = [.of (.map (fs.map fun x => (x.1, x.2.1, .term f r g x.2.2)) (sp.map (.term f r g)))] := by
  constructor
  · invert
  · rintro rfl; exact .container .map

@[aontu] theorem alts_litMap {fs} : Means M (.alts E [.term f r g (.lit (.map fs))] ws) ↔
    ws = [.of (.map (fs.map fun x => (x.1, false, .term f r g (.lit x.2))) none)] := by
  constructor
  · invert
  · rintro rfl; exact .container .litMap

@[aontu] theorem alts_litList {xs} : Means M (.alts E [.term f r g (.lit (.list xs))] ws) ↔
    ws = [.of (.list (xs.map fun x => .term f r g (.lit x)) none false)] := by
  constructor
  · invert
  · rintro rfl; exact .container .litList

@[aontu] theorem alts_meet {a b} : Means M (.alts E [.term f r g (.meet a b)] ws) ↔
    ((Val.meet a b).SealClash ∧ ws = []) ∨ (¬ (Val.meet a b).SealClash ∧
      Means M (.alts E [.term f r g a, .term f r g b] ws)) := by
  constructor
  · invert
  · rintro (⟨h, rfl⟩ | ⟨h, k⟩)
    · exact .seal (.clash h)
    · exact .conjunction (.meet h k)

/-- What the arms of a `|` come to, one arm at a time. -/
def ReadsArms (M : Setting) (E : Env) (f : String) (r : Place) (g : List (List Part)) :
    List (Nat × Val) → List Alt → Prop
  | [], ws => ws = []
  | a :: as, ws => ∃ us vs, Means M (.alts E [.clear .whole (.term f r g a.2)] us) ∧
      ReadsArms M E f r g as vs ∧
      ws = (us.filter (!·.lifted)).map (Alt.ranked a.1 (.term f r g a.2)) ++ vs

theorem reads_arms {arms} : ReadsArms M E f r g arms ws ↔ ∃ uss : List (List Alt),
    uss.length = arms.length ∧ (∀ (i : Nat) n a us, arms[i]? = some (n, a) → uss[i]? = some us →
      Means M (.alts E [.clear .whole (.term f r g a)] us)) ∧ ws = Alt.arms f r g arms uss := by
  induction arms generalizing ws with
  | nil =>
    constructor
    · rintro rfl; exact ⟨[], rfl, by simp, rfl⟩
    · rintro ⟨uss, h, _, rfl⟩; rw [List.length_eq_zero_iff.1 h]; rfl
  | cons a as ih =>
    constructor
    · rintro ⟨us, vs, h, k, rfl⟩
      obtain ⟨uss, len, all, rfl⟩ := ih.1 k
      refine ⟨us :: uss, by simp [len], ?_, by simp [Alt.arms]⟩
      rintro (_ | i) n b us' hb hu
      · cases hb; cases hu; exact h
      · exact all i n b us' hb hu
    · rintro ⟨uss, len, all, rfl⟩
      cases uss with
      | nil => simp at len
      | cons us uss =>
        exact ⟨us, _, all 0 _ _ _ rfl rfl, ih.2 ⟨uss, by simpa using len,
          fun i n b us' hb hu => all (i + 1) n b us' hb hu, rfl⟩, by simp [Alt.arms]⟩

@[aontu] theorem alts_or {arms} : Means M (.alts E [.term f r g (.or arms)] ws) ↔
    ReadsArms M E f r g arms ws := by
  rw [reads_arms]
  constructor
  · intro h
    cases together h with
    | or e a b c => cases e; exact ⟨_, a, b, c⟩
    | plain e => cases e
    | meet e => cases e
    | clear e => cases e
    | container r | preference r | reference r | «seal» r | mark r | call r | generator r => cases r
  · rintro ⟨uss, len, all, rfl⟩; exact .conjunction (.or len all)

end

@[aontu] theorem alts_clear {c p ws} : Means M (.alts E [.clear c p] ws) ↔
    ∃ us, Means M (.alts E [p] us) ∧ ws = us.map (Alt.cleared c) := by
  constructor
  · intro h
    cases together h with
    | clear e h k => cases e; exact ⟨_, h, k⟩
    | plain e => cases e
    | or e => cases e
    | meet e => cases e
    | container r | preference r | reference r | «seal» r | mark r | call r | generator r => cases r
  · rintro ⟨us, h, rfl⟩; exact .conjunction (.clear h)

@[aontu] theorem alts_none {ws} : Means M (.alts E [] ws) ↔ ws = [Alt.unit] :=
  ⟨together, by rintro rfl; exact .conjunction .none⟩

/-- Two terms are met, in either order. -/
@[aontu] theorem alts_two {p q ws} : Means M (.alts E [p, q] ws) ↔
    ∃ us vs, Means M (.alts E [p] us) ∧ Means M (.alts E [q] vs) ∧
      (ws = Alt.meets us vs ∨ ws = Alt.meets vs us) := by
  constructor
  · intro h
    obtain ⟨a, b, cs, us, vs, perm, hu, hv, rfl⟩ := together h
    have len : cs = [] := by have := perm.length_eq; simpa using this
    subst len
    have : (a = p ∧ b = q) ∨ (a = q ∧ b = p) := by
      have ha : a ∈ [p, q] := perm.subset (.head _)
      simp only [List.mem_cons, List.not_mem_nil, or_false] at ha
      rcases ha with rfl | rfl
      · exact .inl ⟨rfl, by simpa using perm⟩
      · have := perm.trans (List.Perm.swap a p [])
        exact .inr ⟨rfl, by simpa using this⟩
    rcases this with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
    · exact ⟨us, vs, hu, hv, .inl rfl⟩
    · exact ⟨vs, us, hv, hu, .inr rfl⟩
  · rintro ⟨us, vs, hu, hv, rfl | rfl⟩
    · exact .conjunction (.more hu hv)
    · exact .conjunction (.order (.swap _ _ _) (.conjunction (.more hv hu)))

/-! ## What terms admit -/

/-- The keys the parts declare something at. -/
def Part.keys : Part → List String
  | .map fs _ => fs.map (·.1)
  | .list xs _ _ => (List.range xs.length).map toString
  | _ => []

/-- The keys the alternative declares something at. -/
def Alt.keys (w : Alt) : List String := w.parts.flatMap Part.keys

theorem mem_keys {w : Alt} {k} (h : w.Declares k) : k ∈ w.keys := by
  obtain ⟨x, hx⟩ := List.exists_mem_of_ne_nil _ h
  simp only [Alt.declared, List.mem_flatMap] at hx
  obtain ⟨p, hp, hx⟩ := hx
  refine List.mem_flatMap.2 ⟨p, hp, ?_⟩
  cases p <;> simp only [Part.declared, List.not_mem_nil] at hx
  · simp only [List.mem_map, List.mem_filter, decide_eq_true_eq] at hx
    obtain ⟨y, ⟨a, rfl⟩, _⟩ := hx
    exact List.mem_map.2 ⟨y, a, rfl⟩
  · simp only [List.mem_map, List.mem_filter, decide_eq_true_eq] at hx
    obtain ⟨⟨y, i⟩, ⟨a, rfl⟩, _⟩ := hx
    have := List.mem_zipIdx a
    exact List.mem_map.2 ⟨i, by simp; omega, rfl⟩

theorem Alt.Requires.declares {w : Alt} {k} : w.Requires k → w.Declares k
  | ⟨_, h⟩ => List.ne_nil_of_mem h

@[aontu] theorem judges_true {ps j} : Means M (.judges true E ps j) ↔
    ∃ ws, Also (Means M (.alts E ps ws)) (OnSome ws fun w => Means M (.holds true E w.settled j)) := by
  constructor
  · intro h
    cases h.last with
    | conjunction r => cases r with | admits a b c => exact ⟨_, a, _, b, c⟩
    | _ r => cases r
  · rintro ⟨ws, a, w, b, c⟩; exact .conjunction (.admits a b c)

@[aontu] theorem judges_false {ps j} : Means M (.judges false E ps j) ↔
    ∃ ws, Also (Means M (.alts E ps ws)) (OnAll ws fun w => Means M (.holds false E w.settled j)) := by
  constructor
  · intro h
    cases h.last with
    | conjunction r => cases r with | refuses a b => exact ⟨_, a, b⟩
    | _ r => cases r
  · rintro ⟨ws, a, b⟩; exact .conjunction (.refuses a b)

theorem holds_true {w j} : Means M (.holds true E w j) ↔
    OnAll w.parts (fun p => Means M (.tries true E p j)) ∧
    OnAll w.keys (fun k => When (w.Requires k) (When (∀ x, ¬ j.Member k x)
      (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (LeftOut vs)))) ∧
    ∀ k x, j.Member k x → Means M (.judges true (⟨w, k⟩ :: E) (M.standing E w k) x) := by
  constructor
  · intro h
    cases h.last with
    | container r => cases r with
      | holds a b c d => exact ⟨a, fun k _ h n => ⟨_, b k h n, c k h n⟩, d⟩
    | _ r => cases r
  · rintro ⟨a, b, c⟩
    classical
    refine .container (.holds (vss := fun k => if h : w.Requires k ∧ ∀ x, ¬ j.Member k x then
      (b k (mem_keys h.1.declares) h.1 h.2).choose else []) a (fun k h n => ?_) (fun k h n => ?_) c)
    · simp only [h, n, not_false_eq_true, implies_true, and_self, dite_true]
      exact (b k (mem_keys h.declares) h n).choose_spec.1
    · simp only [h, n, not_false_eq_true, implies_true, and_self, dite_true]
      exact (b k (mem_keys h.declares) h n).choose_spec.2

theorem holds_false {w j} : Means M (.holds false E w j) ↔
    OnSome w.parts (fun p => Means M (.tries false E p j)) ∨
    OnSome w.keys (fun k => Also (w.Requires k) (Also (∀ x, ¬ j.Member k x)
      (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs)))) ∨
    ∃ k x, j.Member k x ∧ Means M (.judges false (⟨w, k⟩ :: E) (M.standing E w k) x) := by
  constructor
  · intro h
    cases h.last with
    | container r => cases r with
      | part a b => exact .inl ⟨_, a, b⟩
      | missing a b c d => exact .inr (.inl ⟨_, mem_keys a.declares, a, b, _, c, d⟩)
      | member a b => exact .inr (.inr ⟨_, _, a, b⟩)
    | _ r => cases r
  · rintro (⟨p, a, b⟩ | ⟨k, _, a, b, vs, c, d⟩ | ⟨k, x, a, b⟩)
    · exact .container (.part a b)
    · exact .container (.missing a b c d)
    · exact .container (.member a b)

/-- A datum with no member to look into. -/
def Data.Scalar : Data → Prop
  | .map _ | .list _ => False
  | _ => True

theorem Data.Scalar.member {j : Data} (h : j.Scalar) {k x} : ¬ j.Member k x := by
  intro m; cases m <;> exact h

/-! An alternative is looked into only where the datum is known: these are the two above for each kind
of datum. -/

/-- The premises of `holds true` on a datum with no members. -/
@[aontu] def HoldsHere (M : Setting) (E : Env) (w : Alt) (j : Data) : Prop :=
  OnAll w.parts (fun p => Means M (.tries true E p j)) ∧
    OnAll w.keys (fun k => When (w.Requires k)
      (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (LeftOut vs)))

/-- Those of `holds false`. -/
@[aontu] def FailsHere (M : Setting) (E : Env) (w : Alt) (j : Data) : Prop :=
  OnSome w.parts (fun p => Means M (.tries false E p j)) ∨
    OnSome w.keys (fun k => Also (w.Requires k)
      (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs)))

theorem holds_true_scalar {w j} (s : j.Scalar) : Means M (.holds true E w j) ↔ HoldsHere M E w j := by
  rw [holds_true]
  simp only [s.member, When, not_false_eq_true, implies_true, forall_const, and_true, false_implies,
    HoldsHere]

theorem holds_false_scalar {w j} (s : j.Scalar) : Means M (.holds false E w j) ↔ FailsHere M E w j := by
  rw [holds_false]
  simp only [s.member, Also, not_false_eq_true, implies_true, true_and, false_and, exists_false,
    or_false, FailsHere]

@[aontu] theorem holds_true_num {w x} : Means M (.holds true E w (.num x)) ↔
    HoldsHere M E w (.num x) := holds_true_scalar trivial
@[aontu] theorem holds_false_num {w x} : Means M (.holds false E w (.num x)) ↔
    FailsHere M E w (.num x) := holds_false_scalar trivial
@[aontu] theorem holds_true_str {w x} : Means M (.holds true E w (.str x)) ↔
    HoldsHere M E w (.str x) := holds_true_scalar trivial
@[aontu] theorem holds_false_str {w x} : Means M (.holds false E w (.str x)) ↔
    FailsHere M E w (.str x) := holds_false_scalar trivial
@[aontu] theorem holds_true_bool {w x} : Means M (.holds true E w (.bool x)) ↔
    HoldsHere M E w (.bool x) := holds_true_scalar trivial
@[aontu] theorem holds_false_bool {w x} : Means M (.holds false E w (.bool x)) ↔
    FailsHere M E w (.bool x) := holds_false_scalar trivial
@[aontu] theorem holds_true_null {w} : Means M (.holds true E w .null) ↔
    HoldsHere M E w .null := holds_true_scalar trivial
@[aontu] theorem holds_false_null {w} : Means M (.holds false E w .null) ↔
    FailsHere M E w .null := holds_false_scalar trivial
@[aontu] theorem holds_true_addr {w x} : Means M (.holds true E w (.addr x)) ↔
    HoldsHere M E w (.addr x) := holds_true_scalar trivial
@[aontu] theorem holds_false_addr {w x} : Means M (.holds false E w (.addr x)) ↔
    FailsHere M E w (.addr x) := holds_false_scalar trivial
@[aontu] theorem holds_true_typed {w t x} : Means M (.holds true E w (.typed t x)) ↔
    HoldsHere M E w (.typed t x) := holds_true_scalar trivial
@[aontu] theorem holds_false_typed {w t x} : Means M (.holds false E w (.typed t x)) ↔
    FailsHere M E w (.typed t x) := holds_false_scalar trivial

@[aontu] theorem holds_true_map {w gs} : Means M (.holds true E w (.map gs)) ↔
    OnAll w.parts (fun p => Means M (.tries true E p (.map gs))) ∧
    OnAll w.keys (fun k => When (w.Requires k) (When (k ∉ gs.map (·.1))
      (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (LeftOut vs)))) ∧
    OnAll gs (fun g => Means M (.judges true (⟨w, g.1⟩ :: E) (M.standing E w g.1) g.2)) := by
  rw [holds_true]
  refine and_congr .rfl (and_congr ?_ ?_)
  · simp only [OnAll, When, member_map, List.mem_map, Prod.exists, exists_and_right, exists_eq_right,
      not_exists]
  · simp only [OnAll, member_map, Prod.forall]

@[aontu] theorem holds_false_map {w gs} : Means M (.holds false E w (.map gs)) ↔
    OnSome w.parts (fun p => Means M (.tries false E p (.map gs))) ∨
    OnSome w.keys (fun k => Also (w.Requires k) (Also (k ∉ gs.map (·.1))
      (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs)))) ∨
    OnSome gs (fun g => Means M (.judges false (⟨w, g.1⟩ :: E) (M.standing E w g.1) g.2)) := by
  rw [holds_false]
  refine or_congr .rfl (or_congr ?_ ?_)
  · simp only [OnSome, Also, member_map, List.mem_map, Prod.exists, exists_and_right, exists_eq_right,
      not_exists]
  · simp only [OnSome, member_map, Prod.exists]

/-! ## What one part admits -/

section
variable {f : String} {r : Place} {g : List (List Part)} {j : Data}

@[aontu] theorem settles_lit {d a} : Means M (.settles E (.term f r g (.lit d)) a) ↔ a = .is d := by
  constructor
  · intro h
    cases h.last with
    | conjunction r => cases r; rfl
    | _ r => cases r
  · rintro rfl; exact .conjunction .lit

@[aontu] theorem settles_kind {k a} : Means M (.settles E (.term f r g (.kind k)) a) ↔
    a = .kind k := by
  constructor
  · intro h
    cases h.last with
    | conjunction r => cases r; rfl
    | _ r => cases r
  · rintro rfl; exact .conjunction .kind

/-- A part that settles on one atom is tried as that atom is. -/
local macro "tried" "[" l:term "]" : tactic => `(tactic| (
  constructor
  · intro h
    cases h.last with
    | conjunction r => cases r; rename_i a b; rw [$l:term] at a; cases a; exact b
    | container r => cases r <;> contradiction
    | _ r => cases r
  · intro h
    first
    | exact .conjunction (.atom ($l |>.2 rfl) h)
    | exact .conjunction (.atomNot ($l |>.2 rfl) h)))

@[aontu] theorem tries_lit {d} : Means M (.tries true E (.term f r g (.lit d)) j) ↔
    (Atom.is d).Holds M.host j := by tried [settles_lit]
@[aontu] theorem tries_lit_not {d} : Means M (.tries false E (.term f r g (.lit d)) j) ↔
    ¬ (Atom.is d).Holds M.host j := by tried [settles_lit]
@[aontu] theorem tries_kind {k} : Means M (.tries true E (.term f r g (.kind k)) j) ↔
    k.Holds j := by tried [settles_kind]
@[aontu] theorem tries_kind_not {k} : Means M (.tries false E (.term f r g (.kind k)) j) ↔
    ¬ k.Holds j := by tried [settles_kind]

@[aontu] theorem tries_any {b} : Means M (.tries b E (.term f r g .any) j) ↔ b = true := by
  constructor
  · intro h
    cases h.last with
    | conjunction r => cases r with
      | any => rfl
      | atom => rfl
      | atomNot a => cases a.last with | _ r => cases r
    | container r => cases r <;> contradiction
    | _ r => cases r
  · rintro rfl; exact .conjunction .any

@[aontu] theorem tries_nil {b} : Means M (.tries b E (.term f r g .nil) j) ↔ b = false := by
  constructor
  · intro h
    cases h.last with
    | conjunction r => cases r with
      | nil => rfl
      | atomNot => rfl
      | atom a => cases a.last with | _ r => cases r
    | container r => cases r <;> contradiction
    | _ r => cases r
  · rintro rfl; exact .conjunction .nil

end

/-- A part that is a container is tried by its shape. -/
local macro "shaped" : tactic => `(tactic| (
  constructor
  · intro h
    cases h.last with
    | conjunction r => cases r; rename_i a b; cases a.last with | _ r => cases r
    | container r => cases r <;> assumption
    | _ r => cases r
  · intro h
    first | exact .container (.shape h) | exact .container (.shapeNot trivial h)))

@[aontu] theorem tries_map {fs sp j} : Means M (.tries true E (.map fs sp) j) ↔
    ∃ gs, j = .map gs := by shaped
@[aontu] theorem tries_map_not {fs sp j} : Means M (.tries false E (.map fs sp) j) ↔
    ¬ ∃ gs, j = .map gs := by shaped
@[aontu] theorem tries_list {xs sp whole j} : Means M (.tries true E (.list xs sp whole) j) ↔
    (Part.list xs sp whole).Shape j := by shaped
@[aontu] theorem tries_list_not {xs sp whole j} : Means M (.tries false E (.list xs sp whole) j) ↔
    ¬ (Part.list xs sp whole).Shape j := by shaped

end Aontu
