import Conformance.Lists
import Conformance.Numbers
import Conformance.Paths

/-!
# Calls on values, read backwards

A call has for an argument what it reads as. So an argument that reads as one scalar, or as a list of
literals, is that value, whatever is written there: `_`, `key()`, or a call that answers one. Where
the arguments are values, a call reads as its one answer.
-/

namespace Aontu

variable {M : Setting} {E : Env} {f : String} {r : Place} {g : List (List Part)} {ws : List Alt}

/-! ## Positions -/

/-- The number that the digits write after `n`. -/
def digits (n : Nat) (cs : List Char) : Nat := cs.foldl (fun a c => 10 * a + (c.toNat - 48)) n

theorem digit_char : ∀ m, m < 10 → (Nat.digitChar m).toNat - 48 = m := by decide

theorem digits_core {k n ds} (h : n < k) : digits 0 (Nat.toDigitsCore 10 k n ds) = digits n ds := by
  induction k generalizing n ds with
  | zero => omega
  | succ k ih =>
    have d := digit_char (n % 10) (Nat.mod_lt _ (by decide))
    simp only [Nat.toDigitsCore]
    split
    · simp only [digits, List.foldl_cons, d]; congr 1; omega
    · rw [ih (by omega)]; simp only [digits, List.foldl_cons, d]; congr 1; omega

/-- No two positions are written alike. -/
theorem position_injective {m n : Nat} (h : toString m = toString n) : m = n := by
  have k (n : Nat) : digits 0 (toString n).data = n := digits_core (k := n + 1) (by omega)
  rw [← k m, ← k n, h]

/-! ## What reads as one value -/

/-- The part reads as one alternative, which builds `d` alone and admits it, and is no recursion that
nothing has met. -/
structure Part.ReadsAs (M : Setting) (E : Env) (p : Part) (d : Data) : Prop where
  formed : d.WellFormed M.host
  same : d.Same d
  met : ¬ p.Unmet M (Env.place E)
  one : ∃ w, (∀ ws, Means M (.alts E [p] ws) ↔ ws = [w]) ∧
    (∀ o, Means M (.builds E w.settled o) ↔ o = .value d) ∧
    (∀ q, q ∈ w.settled.parts → Means M (.tries true E q d) ∧ ¬ Means M (.tries false E q d)) ∧
    ¬ Means M (.holds false E w.settled d)

variable {p : Part} {d : Data}

/-- A place that reads as one value comes to it. -/
theorem Part.ReadsAs.gives (h : p.ReadsAs M E d) {o} : Means M (.gives E [p] o) ↔ o = .value d := by
  obtain ⟨_, same, met, w, one, b, t, _⟩ := h
  have only {bs l} (c : Chosen M (Means M) E [p] bs) (t : Settlement bs l) : l = w := by
    cases c with | strongest a b _ =>
    cases (one _).1 a
    exact (settlement_same (by simpa using b.2.1) b.1).1 t
  have whole {bs} (c : Chosen M (Means M) E [p] bs) : Settlement bs w := by
    cases c with | strongest a b _ =>
    cases (one _).1 a
    exact (settlement_same (by simpa using b.2.1) b.1).2 rfl
  constructor
  · intro m
    cases m.last with
    | generation q => cases q with
      | value _ c k => exact (b _).1 (k _ (whole c))
      | absent _ c k => exact (b _).1 (k _ (whole c))
      | unmet h => exact (met (h.2 _ (.head _))).elim
      | stuck _ c l k _ => rw [only c l] at k; exact (b _).1 k
      | lone _ a h _ k =>
        cases (one _).1 a
        rw [List.mem_singleton.1 h] at k; exact (b _).1 k
      | differ _ c l l' x y _ _ n =>
        rw [only c l] at x; rw [only c l'] at y
        cases (b _).1 x; cases (b _).1 y; exact (n same).elim
      | mixed _ c l _ a _ => rw [only c l] at a; cases (b _).1 a
      | address _ c l a _ _ m' n =>
        rw [only c l] at a m'; cases (b _).1 a; exact ((t _ m').2 n).elim
      | short _ c l a _ m' n =>
        rw [only c l] at a m'; cases (b _).1 a; exact ((t _ m').2 n).elim
    | _ q => cases q
  · rintro rfl
    exact Aontu.gives (by rintro ⟨_, h⟩; exact met (h _ (.head _))) ((one _).2 rfl)
      (.head _) (by simp) ((b _).2 rfl) fun q m => (t q m).1

/-- As an argument it is that value. -/
theorem Part.ReadsAs.comes (h : p.ReadsAs M E d) (c : ¬ p.Constrains) {x} :
    Comes M (Means M) E p x ↔ x = .value d := by
  have gives {o} := h.gives (o := o)
  obtain ⟨wf, _, _, w, one, b, _, live⟩ := h
  constructor
  · intro m
    cases m with
    | value a => cases gives.1 a; rfl
    | choice a b c n =>
      cases (one _).1 a
      exact (n (by rw [List.mem_singleton.1 b, List.mem_singleton.1 c])).elim
    | constraint k => exact (c k).elim
    | waits _ a => cases gives.1 a
    | absent a => cases gives.1 a
    | broken _ a k =>
      cases (one _).1 a
      exact (live (k _ (.head _) d wf)).elim
  · rintro rfl
    refine .value (bs := [w]) (gives.2 rfl) ((one _).2 rfl) ?_ (fun w a _ n => (n a).elim)
    simp only [List.mem_singleton]
    rintro _ rfl; exact (b _).2 rfl

/-- A part that reads as a scalar does. -/
theorem reads_scalar (s : d.Scalar) (wf : d.WellFormed M.host) (met : ¬ p.Unmet M (Env.place E))
    (one : ∀ ws, Means M (.alts E [p] ws) ↔ ws = [.of (.term f r g (.lit d))]) : p.ReadsAs M E d := by
  refine ⟨wf, .scalar s, met, _, one, fun o => ?_, fun q m => ?_, ?_⟩
  · rw [settled_lit]; exact builds_scalar s
  · rw [mem_settled_lit] at m; subst m
    exact ⟨tries_lit.2 (Atom.is_self s), fun n => tries_lit_not.1 n (Atom.is_self s)⟩
  · rw [settled_lit, holds_false_scalar s]
    rintro (⟨p, a, b⟩ | ⟨k, a, _⟩)
    · simp only [Alt.of, List.mem_singleton] at a
      subst a; exact tries_lit_not.1 b (Atom.is_self s)
    · simp [Alt.keys, Alt.of, Part.keys] at a

theorem reads_lit (s : d.Scalar) (wf : d.WellFormed M.host) :
    (Part.term f r g (.lit d)).ReadsAs M E d := reads_scalar s wf unmet_lit fun _ => alts_scalar s

/-! ## Containers of literals -/

/-- A literal, a scalar a document can write. -/
@[aontu] def Val.IsReady (H : Host) : Val → Prop
  | .lit d => d.Scalar ∧ d.WellFormed H
  | _ => False

/-- The datum a literal writes. -/
@[aontu] def Val.datum : Val → Data
  | .lit d => d
  | _ => .null

theorem Val.IsReady.eq {H v} (h : Val.IsReady H v) : v = .lit v.datum := by
  cases v <;> first | exact h.elim | rfl
theorem Val.IsReady.scalar {H v} (h : Val.IsReady H v) : v.datum.Scalar ∧ v.datum.WellFormed H := by
  cases v <;> first | exact h.elim | exact h

/-- `w` holds the scalars `xs` at their keys, and nothing else. -/
structure Alt.Holding (M : Setting) (E : Env) (w : Alt) (xs : List (String × Data)) : Prop where
  settled : w.settled = w
  sent : M.sent = []
  at_ : ∀ k d, (k, d) ∈ xs → ∃ f r g, w.declared k = [(false, .term f r g (.lit d))]
  only : ∀ k, w.Declares k → ∃ d, (k, d) ∈ xs
  templates : w.templates = []
  seals : ∀ k, w.parts.filterMap (Part.sealAt k) = []
  ready : ∀ k d, (k, d) ∈ xs → d.Scalar ∧ d.WellFormed M.host

variable {w : Alt} {xs : List (String × Data)}

theorem Alt.Holding.stand (h : w.Holding M E xs) {k d} (m : (k, d) ∈ xs) : ∃ f r g,
    M.written E w k = [.term f r g (.lit d)] ∧ M.standing E w k = [.term f r g (.lit d)] := by
  obtain ⟨f, r, g, e⟩ := h.at_ k d m
  exact ⟨f, r, g, by simp [Setting.written, h.sent, e],
    by simp [Setting.standing, Setting.written, h.sent, e, h.templates, h.seals]⟩

theorem Alt.Holding.requires (h : w.Holding M E xs) {k d} (m : (k, d) ∈ xs) : w.Requires k := by
  obtain ⟨f, r, g, e⟩ := h.at_ k d m; exact ⟨_, by rw [e]; exact .head _⟩

theorem Alt.Holding.leaves (h : w.Holding M E xs) {k d} (m : (k, d) ∈ xs) {o} :
    Means M (.leaves E w k o) ↔ o = .value d := by
  obtain ⟨f, r, g, a, b⟩ := h.stand m
  obtain ⟨s, wf⟩ := h.ready k d m
  have q := h.requires m
  have kept {vs} (k : Means M (.alts (⟨w, k⟩ :: E) [.term f r g (.lit d)] vs)) : ¬ LeftOut vs := by
    cases (alts_scalar s).1 k; simp [LeftOut, Alt.of, Alt.Marked, Alt.Absent]
  constructor
  · intro l
    cases l.last with
    | generation l => cases l with
      | written _ _ _ _ c => rw [b] at c; exact (gives_scalar s).1 c
      | leftOut c n => rw [a] at c; exact (kept c n).elim
      | unfilled _ n => exact (n q).elim
      | gone _ c => rw [b] at c; exact (gives_scalar s).1 c
      | forbidden _ n => exact (n q).elim
      | lacking _ _ _ c => rw [b] at c; exact (gives_scalar s).1 c
    | «seal» l => cases l; contradiction
    | _ l => cases l
  · rintro rfl
    refine .generation (.written (vs := [.of (.term f r g (.lit d))]) ?_ ?_ q.declares (.inl q) ?_)
    · rw [a]; exact (alts_scalar s).2 rfl
    · exact kept ((alts_scalar s).2 rfl)
    · rw [b]; exact (gives_scalar s).2 rfl

/-- The items of a list, with their keys. -/
def numbered (ds : List Data) : List (String × Data) := ds.zipIdx.map fun x => (toString x.2, x.1)

theorem mem_numbered {ds k} : (k, d) ∈ numbered ds ↔ ∃ i : Nat, k = toString i ∧ ds[i]? = some d := by
  simp only [numbered, List.mem_map, Prod.exists, List.mk_mem_zipIdx_iff_getElem?, Prod.mk.injEq]
  constructor
  · rintro ⟨_, i, h, rfl, rfl⟩; exact ⟨i, rfl, h⟩
  · rintro ⟨i, rfl, h⟩; exact ⟨_, i, h, rfl, rfl⟩

/-- The alternative that a list of literals reads as. -/
@[aontu] def Alt.listing (f : String) (r : Place) (g : List (List Part)) (ds : List Data) (whole : Bool) : Alt :=
  .of (.list (ds.map fun d => .term f r g (.lit d)) none whole)

theorem holding_list {ds whole} (sent : M.sent = [])
    (h : ∀ d, d ∈ ds → d.Scalar ∧ d.WellFormed M.host) :
    (Alt.listing f r g ds whole).Holding M E (numbered ds) where
  settled := by simp [Alt.listing, Alt.of, Alt.settled, Part.isBare]
  sent := sent
  at_ k d m := by
    obtain ⟨i, rfl, e⟩ := mem_numbered.1 m
    refine ⟨f, r, g, ?_⟩
    obtain ⟨hi, e⟩ := List.getElem?_eq_some_iff.1 e
    have key (n : Nat) : (toString n = toString i) = (n = i) :=
      propext ⟨position_injective, fun h => h ▸ rfl⟩
    simp only [Alt.declared, Alt.listing, Alt.of, List.flatMap_cons, List.flatMap_nil, Part.declared,
      List.append_nil, key]
    have one : ∀ (l : List Part) (n : Nat) (x : Part), n ≤ i → l[i - n]? = some x →
        (l.zipIdx n).filter (fun x => decide (x.2 = i)) = [(x, i)] := by
      intro l
      induction l with
      | nil => simp
      | cons a l ih =>
        intro n x hn hx
        rw [List.zipIdx_cons, List.filter_cons]
        by_cases c : n = i
        · subst c
          simp at hx; subst hx
          simp only [decide_true, ite_true, List.cons.injEq, true_and, List.filter_eq_nil_iff]
          intro y hy; have := List.le_snd_of_mem_zipIdx hy; simp; omega
        · simp only [c, decide_false, Bool.false_eq_true, ite_false]
          refine ih (n + 1) x (by omega) ?_
          rwa [show i - n = (i - (n + 1)) + 1 by omega, List.getElem?_cons_succ] at hx
    rw [one _ 0 (.term f r g (.lit d)) (by omega) (by simp [hi, e])]; rfl
  only k n := by
    obtain ⟨x, m⟩ := List.exists_mem_of_ne_nil _ n
    simp only [Alt.declared, Alt.listing, Alt.of, List.flatMap_cons, List.flatMap_nil, Part.declared,
      List.append_nil, List.mem_map, List.mem_filter, Prod.exists, List.mk_mem_zipIdx_iff_getElem?,
      decide_eq_true_eq, List.getElem?_map, Option.map_eq_some_iff] at m
    obtain ⟨_, i, ⟨⟨d, e, _⟩, rfl⟩, _⟩ := m
    exact ⟨d, mem_numbered.2 ⟨i, rfl, e⟩⟩
  templates := by simp [Alt.templates, Alt.listing, Alt.of, Part.template]
  seals k := by simp [Alt.listing, Alt.of, Part.sealAt]
  ready k d m := by
    obtain ⟨i, _, e⟩ := mem_numbered.1 m; exact h _ (List.mem_of_getElem? e)

/-- The alternative that a map of literals reads as. -/
@[aontu] def Alt.record (f : String) (r : Place) (g : List (List Part)) (fs : List (String × Data)) : Alt :=
  .of (.map (fs.map fun x => (x.1, false, .term f r g (.lit x.2))) none)

theorem holding_map {fs : List (String × Data)} (sent : M.sent = []) (n : (fs.map (·.1)).Nodup)
    (h : ∀ k d, (k, d) ∈ fs → d.Scalar ∧ d.WellFormed M.host) :
    (Alt.record f r g fs).Holding M E fs where
  settled := by simp [Alt.record, Alt.of, Alt.settled, Part.isBare]
  sent := sent
  at_ k d m := by
    refine ⟨f, r, g, ?_⟩
    simp only [Alt.declared, Alt.record, Alt.of, List.flatMap_cons, List.flatMap_nil, Part.declared,
      List.append_nil]
    clear h
    induction fs with
    | nil => cases m
    | cons a fs ih =>
      obtain ⟨k', d'⟩ := a
      simp only [List.map_cons, List.nodup_cons, List.mem_map, not_exists, not_and] at n
      rw [List.map_cons, List.filter_cons]
      rcases List.mem_cons.1 m with e | m
      · cases e
        simp only [decide_true, ite_true, List.map_cons, List.cons.injEq, true_and,
          List.map_eq_nil_iff, List.filter_eq_nil_iff, List.mem_map]
        rintro _ ⟨x, hx, rfl⟩; simpa using n.1 x hx
      · have : k' ≠ k := fun e => n.1 _ m e.symm
        simp only [this, decide_false, Bool.false_eq_true, ite_false]; exact ih n.2 m
  only k c := by
    obtain ⟨x, m⟩ := List.exists_mem_of_ne_nil _ c
    simp only [Alt.declared, Alt.record, Alt.of, List.flatMap_cons, List.flatMap_nil, Part.declared,
      List.append_nil, List.mem_map, List.mem_filter, decide_eq_true_eq] at m
    obtain ⟨_, ⟨⟨a, e, rfl⟩, rfl⟩, _⟩ := m
    exact ⟨a.2, e⟩
  templates := by simp [Alt.templates, Alt.record, Alt.of, Part.template]
  seals k := by simp [Alt.record, Alt.of, Part.sealAt]
  ready := h

/-- `v` is a list of literals. -/
@[aontu] def Val.IsFlat (H : Host) : Val → Prop
  | .list vs none _ => OnAll vs (Val.IsReady H)
  | _ => False

/-- Each item reads as itself, so the list reads as the list of them. -/
theorem alts_flat {vs whole} (h : ∀ v, v ∈ vs → v.IsReady M.host) :
    Means M (.alts E [.term f r g (.list vs none whole)] ws) ↔
      ws = [Alt.listing f r g (vs.map Val.datum) whole] := by
  have kept {w n ps} : ReadsItems M E f r g w n vs ps ↔ ps = vs.map (.term f r g) := by
    induction vs generalizing n ps with
    | nil => simp [ReadsItems]
    | cons v vs ih =>
      have hv := h v (.head _)
      rw [hv.eq]
      simp only [ReadsItems, Also, alts_scalar hv.scalar.1, ih fun v hv => h v (.tail _ hv)]
      simp [LeftOut, Alt.of, Alt.Marked, Alt.Absent]
  rw [alts_list]
  simp only [kept, Also, exists_eq_left, Option.map_none]
  have : vs.map (Part.term f r g) = (vs.map Val.datum).map fun d => .term f r g (.lit d) := by
    rw [List.map_map]
    exact List.map_congr_left fun v hv => by rw [Function.comp, ← (h v hv).eq]
  rw [this]; rfl

theorem Alt.Holding.builds_list {ds : List Data} {whole}
    (h : (Alt.listing f r g ds whole).Holding M E (numbered ds)) {o} :
    Means M (.builds E (Alt.listing f r g ds whole) o) ↔ o = .value (.list ds) := by
  have key {k o} (l : Means M (.leaves E (Alt.listing f r g ds whole) k o))
      (d : (Alt.listing f r g ds whole).Declares k) : ∃ x, (k, x) ∈ numbered ds ∧ o = .value x := by
    obtain ⟨x, m⟩ := h.only k d; exact ⟨x, m, (h.leaves m).1 l⟩
  have has {n : Nat} (l : n < ds.length) : (toString n, ds[n]) ∈ numbered ds :=
    mem_numbered.2 ⟨n, rfl, by simp [l]⟩
  constructor
  · intro b
    cases b.last with
    | generation q => cases q with
      | lit k => obtain ⟨_, _, _, k⟩ := k; simp [Alt.listing, Alt.of] at k
      | map k => obtain ⟨_, _, k⟩ := k; simp [Alt.listing, Alt.of] at k
      | @list _ _ xs _ a c =>
        congr 2
        have declares (i : Nat) {x} (e : xs[i]? = some x) :
            ∃ y, (toString i, y) ∈ numbered ds ∧ x = y := by
          have l := c i x e
          have d : (Alt.listing f r g ds whole).Declares (toString i) := by
            cases l.last with
            | generation l => cases l; assumption
            | _ l => cases l
          obtain ⟨y, m, e⟩ := key l d
          cases e; exact ⟨_, m, rfl⟩
        have same (i : Nat) (hi : i < xs.length) : ∃ hd : i < ds.length, xs[i] = ds[i] := by
          obtain ⟨y, m, e⟩ := declares i (List.getElem?_eq_getElem hi)
          obtain ⟨j, e', k⟩ := mem_numbered.1 m
          cases position_injective e'
          obtain ⟨l, k⟩ := List.getElem?_eq_some_iff.1 k
          exact ⟨l, e.trans k.symm⟩
        refine List.ext_getElem ?_ fun i hi _ => (same i hi).2
        rcases Nat.lt_trichotomy xs.length ds.length with l | l | l
        · obtain ⟨j, hj, e⟩ := a _ (h.requires (has l)).declares
          cases position_injective e; omega
        · exact l
        · obtain ⟨l', _⟩ := same _ l; omega
      | absence k | defaulted k => simp [Alt.listing, Alt.of, Alt.Absent] at k
      | untold _ _ k => exact (k ⟨_, _, _, .head _⟩).elim
      | lacks _ l =>
        have d := l
        cases l.last with
        | generation l => cases l with
          | lacking _ _ q => obtain ⟨_, _, e⟩ := key d q.declares; cases e
        | _ l => cases l
      | waits k => obtain ⟨p, k, n⟩ := k; simp only [Alt.listing, Alt.of, List.mem_singleton] at k
                   subst k; exact (n trivial).elim
      | unread k => simp [Alt.listing, Alt.of] at k
    | _ q => cases q
  · rintro rfl
    refine .generation (.list ⟨_, _, _, .head _⟩ (fun k d => ?_) fun i x e => ?_)
    · obtain ⟨x, m⟩ := h.only k d
      obtain ⟨i, rfl, e⟩ := mem_numbered.1 m
      exact ⟨i, (List.getElem?_eq_some_iff.1 e).1, rfl⟩
    · exact (h.leaves (mem_numbered.2 ⟨i, rfl, e⟩)).2 rfl

/-- What an alternative holds is not refused by it. -/
theorem Alt.Holding.lives {j : Data} (h : w.Holding M E xs)
    (parts : ∀ p, p ∈ w.parts → ¬ Means M (.tries false E p j)) (m : ∀ k x, j.Member k x ↔ (k, x) ∈ xs) :
    ¬ Means M (.holds false E w j) := by
  rw [holds_false]
  rintro (⟨p, a, b⟩ | ⟨k, _, q, n, _⟩ | ⟨k, x, a, b⟩)
  · exact parts p a b
  · obtain ⟨x, hx⟩ := h.only k q.declares; exact n x ((m _ _).2 hx)
  · have hx := (m _ _).1 a
    obtain ⟨f, r, g, _, e⟩ := h.stand hx
    obtain ⟨s, wf⟩ := h.ready _ _ hx
    rw [e] at b
    obtain ⟨ws, b, c⟩ := judges_false.1 b
    cases (alts_scalar s).1 b
    obtain ⟨_, _, _, v, one, _, _, live⟩ := reads_lit (M := M) (E := ⟨w, k⟩ :: E) (f := f) (r := r) (g := g) s wf
    cases (one _).1 ((alts_scalar s).2 rfl)
    exact live (c _ (.head _))

theorem Alt.Holding.lives_list {ds : List Data} {whole}
    (h : (Alt.listing f r g ds whole).Holding M E (numbered ds))
    (shape : (Part.list (ds.map fun d => Part.term f r g (.lit d)) none whole).Shape (.list ds)) :
    ¬ Means M (.holds false E (Alt.listing f r g ds whole) (.list ds)) := by
  refine h.lives (fun p m => ?_) fun k x => member_list.trans mem_numbered.symm
  simp only [Alt.listing, Alt.of, List.mem_singleton] at m
  subst m; exact fun n => tries_list_not.1 n shape

theorem reads_flat {vs whole} (sent : M.sent = []) (h : ∀ v, v ∈ vs → v.IsReady M.host) :
    (Part.term f r g (.list vs none whole)).ReadsAs M E (.list (vs.map Val.datum)) := by
  have ready : ∀ d, d ∈ vs.map Val.datum → d.Scalar ∧ d.WellFormed M.host := by
    simp only [List.mem_map]; rintro _ ⟨v, hv, rfl⟩; exact (h v hv).scalar
  have hold := holding_list (E := E) (f := f) (r := r) (g := g) (whole := whole) sent ready
  have flat (ws) := alts_flat (E := E) (f := f) (r := r) (g := g) (ws := ws) (whole := whole) h
  generalize vs.map Val.datum = ds at *
  have shape : (Part.list (ds.map fun d => Part.term f r g (.lit d)) none whole).Shape (.list ds) :=
    ⟨ds, rfl, by simp, by simp⟩
  refine ⟨.list fun x hx => (ready x hx).2, .list rfl ?_, unmet_list,
    Alt.listing f r g ds whole, flat, fun o => ?_, fun q m => ?_, ?_⟩
  · intro i x y hx hy
    cases hx.symm.trans hy; exact .scalar (ready x (List.mem_of_getElem? hx)).1
  · rw [hold.settled]
    exact hold.builds_list
  · rw [hold.settled] at m
    simp only [Alt.listing, Alt.of, List.mem_singleton] at m
    subst m
    exact ⟨tries_list.2 shape, fun n => tries_list_not.1 n shape⟩
  · rw [hold.settled]
    exact hold.lives_list shape

/-! ## Calls whose arguments are known -/

theorem args_known {as : List Val} {ds : List Data} (len : as.length = ds.length)
    (h : ∀ (i : Nat) a d, as[i]? = some a → ds[i]? = some d → ∀ x,
      Comes M (Means M) E (.term f r g a) x ↔ x = .value d) {gs} :
    Args M (Means M) E f r g as gs ↔ gs = ds.map .value := by
  constructor
  · rintro ⟨n, all⟩
    refine List.ext_getElem (by simp [n, len]) fun i a b => ?_
    have l : i < as.length := by omega
    have l' : i < ds.length := by omega
    rw [List.getElem_map]
    exact (h i _ _ (List.getElem?_eq_getElem l) (List.getElem?_eq_getElem l') _).1
      (all i _ _ (List.getElem?_eq_getElem l) (List.getElem?_eq_getElem a))
  · rintro rfl
    refine ⟨by simp [len], fun i a x ha hx => ?_⟩
    rw [List.getElem?_map, Option.map_eq_some_iff] at hx
    obtain ⟨d, hd, rfl⟩ := hx
    exact (h i a d ha hd _).2 rfl

/-- The functions of a bag, and `range`. -/
def Fn.folds : List Fn := [.sum, .least, .greatest, .pick, .range, .sort, .join]

/-- Where its arguments are values, a call reads as its answers, and is refused if it has none. -/
theorem alts_fold {h as} {ds : List Data} (m : h ∈ Fn.folds)
    (a : ∀ gs, Args M (Means M) E f r g as gs ↔ gs = ds.map .value) :
    Means M (.alts E [.term f r g (.call h as)] ws) ↔
      (∃ d, Also (h.Answers M.host ds d) (Means M (.alts E [.term f r g (.lit d)] ws))) ∨
      Also (∀ d, ¬ h.Answers M.host ds d) (ws = []) := by
  have on : h.OnValues as ∧ ¬ h.isComponent ∧ h ≠ .plus := by
    simp only [Fn.folds, List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> simp [Fn.OnValues, Fn.isComponent]
  constructor
  · intro k
    have k : CallRule M (Means M) (.alts E [.term f r g (.call h as)] ws) := by
      simp only [Fn.folds, List.mem_cons, List.not_mem_nil, or_false] at m
      rcases m with rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
      · cases together k with
        | call q => exact q
        | plain p => simp [Part.Plain, Fn.checks] at p
        | meet e | or e | clear e => cases e
        | container q | preference q | reference q | «seal» q | mark q | generator q =>
          cases q <;> simp_all [Fn.Needs]
    cases k with
    | value _ _ e m n =>
      cases (a _).1 e
      generalize e' : ds.map Given.value = gs at m
      cases m with
      | answers m => cases value_injective e'; exact .inl ⟨_, m, n⟩
    | component c => exact (on.2.1 c).elim
    | valueless _ e m n =>
      cases (a _).1 e
      generalize e' : ds.map Given.value = gs at m
      cases m with
      | answers => simp at n
      | refused k => cases value_injective e'; exact .inr ⟨k, by simpa using n⟩
      | noSum p => exact (on.2.2 p).elim
      | waits _ _ i k => subst e'; obtain ⟨d, _, rfl⟩ := List.mem_map.1 i; exact (k d rfl).elim
      | _ => subst e'; simp_all
    | kind => simp_all [Fn.OnValues]
  · rintro (⟨d, k, n⟩ | ⟨k, rfl⟩)
    · exact .call (.value on.1 on.2.1 ((a _).2 rfl) (.answers k) n)
    · exact .call (.valueless on.1 ((a _).2 rfl) (.refused k fun e => (on.2.2 e).elim) (by simp))

/-- A literal, or a list of them. -/
@[aontu] def Val.IsGiven (H : Host) : Val → Prop
  | .lit d => d.Scalar ∧ d.WellFormed H
  | .list vs none _ => OnAll vs (Val.IsReady H)
  | _ => False

/-- The value it is. -/
@[aontu] def Val.given : Val → Data
  | .lit d => d
  | .list vs _ _ => .list (vs.map Val.datum)
  | _ => .null

theorem args_given {as : List Val} (sent : M.sent = []) (h : OnAll as (Val.IsGiven M.host)) (gs) :
    Args M (Means M) E f r g as gs ↔ gs = (as.map Val.given).map .value := by
  refine args_known (by simp) fun i a d ha hd x => ?_
  rw [List.getElem?_map, ha] at hd; cases hd
  have k := h a (List.mem_of_getElem? ha)
  match a, k with
  | .lit d, k => exact (reads_lit k.1 k.2).comes (fun c => c.2 _ _ _ _ rfl)
  | .list vs none w, k => exact (reads_flat sent k).comes (fun c => c.1)

section
variable {as : List Val} (sent : M.sent = []) (h : OnAll as (Val.IsGiven M.host))
include sent h

/-- What a call on values reads as. -/
@[aontu] def Folded (M : Setting) (E : Env) (f : String) (r : Place) (g : List (List Part)) (h : Fn)
    (ds : List Data) (ws : List Alt) : Prop :=
  (∃ d, Also (h.Answers M.host ds d) (Means M (.alts E [.term f r g (.lit d)] ws))) ∨
    Also (∀ d, ¬ h.Answers M.host ds d) (ws = [])

@[aontu] theorem alts_sum : Means M (.alts E [.term f r g (.call .sum as)] ws) ↔
    Folded M E f r g .sum (as.map Val.given) ws := alts_fold (by decide) (args_given sent h)
@[aontu] theorem alts_least : Means M (.alts E [.term f r g (.call .least as)] ws) ↔
    Folded M E f r g .least (as.map Val.given) ws := alts_fold (by decide) (args_given sent h)
@[aontu] theorem alts_greatest : Means M (.alts E [.term f r g (.call .greatest as)] ws) ↔
    Folded M E f r g .greatest (as.map Val.given) ws := alts_fold (by decide) (args_given sent h)
@[aontu] theorem alts_pick : Means M (.alts E [.term f r g (.call .pick as)] ws) ↔
    Folded M E f r g .pick (as.map Val.given) ws := alts_fold (by decide) (args_given sent h)
@[aontu] theorem alts_range : Means M (.alts E [.term f r g (.call .range as)] ws) ↔
    Folded M E f r g .range (as.map Val.given) ws := alts_fold (by decide) (args_given sent h)
@[aontu] theorem alts_sort : Means M (.alts E [.term f r g (.call .sort as)] ws) ↔
    Folded M E f r g .sort (as.map Val.given) ws := alts_fold (by decide) (args_given sent h)
@[aontu] theorem alts_join : Means M (.alts E [.term f r g (.call .join as)] ws) ↔
    Folded M E f r g .join (as.map Val.given) ws := alts_fold (by decide) (args_given sent h)
end

/-! ## Their answers -/

section
variable {H : Host} {z : Data}

@[aontu] theorem bag_items {xs ys} : (Data.list xs).Bag ys ↔ ys = xs :=
  ⟨fun | .list => rfl, fun h => h ▸ .list⟩

/-- Add the numbers in turn, and `P` holds of what they come to. -/
@[aontu] def Summing (x : Number) : List Data → (Number → Prop) → Prop
  | [], P => P x
  | .num y :: ds, P => ∃ z, Also (Computes .add x y z) (Summing z ds P)
  | _ :: _, _ => False

theorem summing {x ds P} : Summing x ds P ↔ ∃ z, Sums x ds z ∧ P z := by
  induction ds generalizing x with
  | nil => exact ⟨fun h => ⟨x, .nil, h⟩, by rintro ⟨_, h, p⟩; cases h; exact p⟩
  | cons d ds ih =>
    cases d with
    | num y =>
      simp only [Summing, Also, ih]
      constructor
      · rintro ⟨z, a, w, b, p⟩; exact ⟨w, .cons a b, p⟩
      · rintro ⟨w, h, p⟩; cases h with | cons a b => exact ⟨_, a, _, b, p⟩
    | _ => exact ⟨False.elim, by rintro ⟨_, h, _⟩; cases h⟩

/-- The rules of `Fn.Answers` for one function. -/
local macro "answered" h:ident : tactic => `(tactic| (
  cases $h:ident <;> first
    | (rename_i a _; simp [Fn.isCited] at a; done)
    | (simp_all [Fn.isCited]; done)
    | (rename_i a; obtain ⟨_, _, _, a, _⟩ := a; cases a; simp_all; done)
    | (rename_i d _; cases d <;> simp_all; done)
    | skip))

@[aontu] theorem answers_sum {xs} : Fn.sum.Answers H [.list xs] z ↔
    Summing ⟨.integer, 0⟩ xs fun n => z = .num n := by
  rw [summing]
  constructor
  · intro h; answered h
    cases ‹Data.Bag _ _›; exact ⟨_, ‹_›, rfl⟩
  · rintro ⟨n, s, rfl⟩; exact .sum .list s
theorem no_bag {h d} (m : h ∈ [Fn.sum, .least, .greatest]) (n : ∀ xs, ¬ d.Bag xs) :
    ¬ Fn.Answers H h [d] z := by
  intro k
  simp only [List.mem_cons, List.not_mem_nil, or_false] at m
  rcases m with rfl | rfl | rfl <;> answered k <;> exact n _ ‹_›
@[aontu] theorem answers_sum_num {x} : ¬ Fn.sum.Answers H [.num x] z := no_bag (by decide) nofun
@[aontu] theorem answers_sum_str {x} : ¬ Fn.sum.Answers H [.str x] z := no_bag (by decide) nofun
@[aontu] theorem answers_least_num {x} : ¬ Fn.least.Answers H [.num x] z := no_bag (by decide) nofun
@[aontu] theorem answers_least_str {x} : ¬ Fn.least.Answers H [.str x] z := no_bag (by decide) nofun
@[aontu] theorem answers_least_none : ¬ Fn.least.Answers H [.list []] z := by
  intro k; answered k
  cases ‹Data.Bag _ _›; obtain ⟨ys, zs, e, _⟩ := ‹FirstOf _ _ _›; cases ys <;> cases e
@[aontu] theorem answers_pick_num {x k} : ¬ Fn.pick.Answers H [.num x, k] z := by
  intro h; answered h
  rename_i z c
  obtain ⟨_, _, _, e, _⟩ := c
  generalize z.leaf = l at e
  cases e; simp_all
@[aontu] theorem answers_pick_key {xs x} : ¬ Fn.pick.Answers H [.list xs, .bool x] z := by
  intro h; answered h; obtain ⟨_, k, _⟩ := ‹Data.Projects _ _›; cases k
@[aontu] theorem answers_pick_empty {xs} : ¬ Fn.pick.Answers H [.list xs, .str ""] z := by
  intro h; answered h; obtain ⟨_, k, n, _⟩ := ‹Data.Projects _ _›; cases k; exact n rfl

/-- `range` of an integer. -/
@[aontu] theorem answers_range {q : Rat} (w : q.den = 1 ∧ 0 ≤ q.num) :
    Fn.range.Answers H [.num ⟨.integer, q⟩] z ↔
      z = .list ((List.range q.num.toNat).map fun i : Nat => .num ⟨.integer, (i : Int)⟩) := by
  have e : q = ((q.num.toNat : Int) : Rat) := by
    rw [Int.toNat_of_nonneg w.2]; exact whole_eq w.1
  constructor
  · intro h; answered h
    rename_i n a
    rcases a with a | ⟨a, _⟩
    · simp only [Data.num.injEq, Number.mk.injEq, true_and] at a
      subst a; simp
    · simp at a
  · rintro rfl; exact .range (.inl (by rw [← e]))

/-- `join` of strings. -/
@[aontu] def Data.string : Data → String
  | .str s => s
  | _ => ""
@[aontu] def Data.IsString : Data → Prop
  | .str _ => True
  | _ => False

theorem spells_str {s t} : (Data.str s).Spells t ↔ t = s := by
  constructor
  · intro h; cases h; rfl
  · rintro rfl; constructor
theorem text_str {s t} : (Data.str s).Text H t ↔ t = s := by
  constructor
  · intro h; cases h with | spelled h => exact spells_str.1 h
  · rintro rfl; exact .spelled (spells_str.2 rfl)

theorem texts {xs ss} (h : OnAll xs Data.IsString) :
    Matched (Data.Text H) xs ss ↔ ss = xs.map Data.string := by
  constructor
  · rintro ⟨n, all⟩
    refine List.ext_getElem (by simp [n]) fun i a b => ?_
    have l : i < xs.length := by omega
    have t := all i _ _ (List.getElem?_eq_getElem l) (List.getElem?_eq_getElem a)
    have s := h _ (List.getElem_mem l)
    rw [List.getElem_map]
    generalize xs[i] = x at *
    cases x <;> first | exact s.elim | exact text_str.1 t
  · rintro rfl
    refine ⟨by simp, fun i x y hx hy => ?_⟩
    have s := h x (List.mem_of_getElem? hx)
    rw [List.getElem?_map, hx] at hy; cases hy
    cases x <;> first | exact s.elim | exact text_str.2 rfl

@[aontu] theorem answers_join {xs sep} (h : OnAll xs Data.IsString) :
    Fn.join.Answers H [.list xs, .str sep] z ↔ z = .str (sep.intercalate (xs.map Data.string)) := by
  constructor
  · intro k; answered k
    cases ‹Data.Bag _ _›; rename_i t; rw [(texts h).1 t]
  · rintro rfl; exact .join .list ((texts h).2 rfl)
@[aontu] theorem answers_join_default {xs} (h : OnAll xs Data.IsString) :
    Fn.join.Answers H [.list xs] z ↔ z = .str ("".intercalate (xs.map Data.string)) := by
  rw [← answers_join h (sep := "")]
  constructor
  · intro k
    cases k with
    | default d k => cases d <;> first | exact k | simp_all
    | extreme h => simp at h
    | cited h => simp [Fn.isCited] at h
  · intro k; exact .default .join k
end

/-! ## Texts added -/

/-- `+` on two strings joins them. -/
@[aontu] theorem alts_plus_str {a b : String} :
    Means M (.alts E [.term f r g (.call .plus [.lit (.str a), .lit (.str b)])] ws) ↔
      ws = [.of (.term f r g (.lit (.str (a ++ b))))] := by
  have k : Data.Ready M.host [.str a, .str b] := by
    simp [Data.Ready, OnAll, Data.Scalar, Data.WellFormed.str]
  have back {x} (e : Args M (Means M) E f r g [.lit (.str a), .lit (.str b)] x) :
      x = [.value (.str a), .value (.str b)] := (args_scalars (ds := [.str a, .str b]) k).1 e
  have ans {d} : Fn.plus.Answers M.host [.str a, .str b] d ↔ d = .str (a ++ b) := by
    constructor
    · intro h
      cases h with
      | default a => cases a <;> simp_all
      | plusText _ a b => rw [text_str.1 a, text_str.1 b]
      | cited h => simp [Fn.isCited] at h
    · rintro rfl
      exact .plusText (.inl (.inl ⟨_, spells_str.2 rfl⟩)) (text_str.2 rfl) (text_str.2 rfl)
  have two {ds : List Data} (h : ds.map Given.value = [.value (.str a), .value (.str b)]) :
      ds = [.str a, .str b] := value_injective (es := [.str a, .str b]) h
  constructor
  · intro h
    cases together h with
    | plain p => simp [Part.Plain, Fn.checks] at p
    | meet e | or e | clear e => cases e
    | container q | preference q | reference q | «seal» q | mark q | generator q =>
      cases q <;> simp_all [Fn.Needs]
    | call q =>
      cases q with
      | value _ _ e m n =>
        cases back e
        generalize e' : [Given.value (.str a), .value (.str b)] = gs at m
        cases m with
        | answers m => cases two e'.symm; cases ans.1 m; exact alts_str.1 n
      | component c => simp [Fn.isComponent] at c
      | valueless _ e m n =>
        cases back e
        generalize e' : [Given.value (.str a), .value (.str b)] = gs at m
        cases m with
        | answers => simp at n
        | refused n | noSum _ n => cases two e'.symm; exact (n _ (ans.2 rfl)).elim
        | _ => subst e'; simp_all
  · rintro rfl
    exact .call (.value (by simp [Fn.OnValues]) (by simp [Fn.isComponent])
      ((args_scalars (ds := [.str a, .str b]) k).2 rfl) (.answers (ds := [.str a, .str b]) (ans.2 rfl))
      (alts_str.2 rfl))

end Aontu
