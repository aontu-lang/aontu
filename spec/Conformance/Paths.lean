import Conformance.Nothing

/-!
# Paths, read backwards

What `$.a`, `.a`, `key()`, `index()` and `path($.a)` read as. A path is followed step by step, and
each step is written with what is asked of what it finds, `P`, so that the search does no more than
the step it is at: `Named` for the place a path names, `Near` for the place around it, `Finds` for
what stands there.
-/

namespace Aontu

/-- That an alternative can stand is asked of one place within another, as deep as the document goes. -/
macro_rules
  | `(tactic| aontu) => `(tactic| simp (maxDischargeDepth := 16) [aontu, *])

variable {M : Setting} {E : Env}

@[aontu] theorem forall_when_same {α} {a : α} {P : α → Prop} : (∀ x, When (a = x) (P x)) ↔ P a := by
  simp [When]
@[aontu] theorem exists_also_same {α} {a : α} {P : α → Prop} : (∃ x, Also (a = x) (P x)) ↔ P a := by
  simp [Also]

@[aontu] theorem forall_either {α} {P Q R : α → Prop} :
    (∀ x, P x ∨ Q x → R x) ↔ (∀ x, P x → R x) ∧ ∀ x, Q x → R x := by
  simp only [or_imp, forall_and]
@[aontu] theorem exists_either {α} {P Q : α → Prop} : (∃ x, P x ∨ Q x) ↔ (∃ x, P x) ∨ ∃ x, Q x :=
  exists_or

/-! ## The place a path names -/

/-- The steps spell keys that `P` holds of. -/
def Spelt (D : Doc) (ks : List Step) (P : Place → Prop) : Prop := ∃ qs, Step.Spells D ks qs ∧ P qs

@[aontu] theorem spelt_nil {D P} : Spelt D [] P ↔ P [] := by
  constructor
  · rintro ⟨_, h, p⟩; cases h; exact p
  · exact fun p => ⟨_, .nil, p⟩
@[aontu] theorem spelt_text {D s ks P} :
    Spelt D (.text s :: ks) P ↔ Spelt D ks fun qs => P (s :: qs) := by
  constructor
  · rintro ⟨_, h, p⟩; cases h with | text h => exact ⟨_, h, p⟩
  · rintro ⟨_, h, p⟩; exact ⟨_, .text h, p⟩
@[aontu] theorem spelt_var {D : Doc} {n ks P} : Spelt D (.var n :: ks) P ↔
    ∃ s, Also (D.vars n = some (.str s)) (Spelt D ks fun qs => P (s :: qs)) := by
  constructor
  · rintro ⟨_, h, p⟩; cases h with | var e h => exact ⟨_, e, _, h, p⟩
  · rintro ⟨_, e, _, h, p⟩; exact ⟨_, .var e h, p⟩

/-- The path names a place that `P` holds of. -/
def Named (D : Doc) (r here : Place) (p : Path) (P : Place → Prop) : Prop :=
  ∃ q, p.Names D r here q ∧ P q

@[aontu] theorem named_file {D r here ks P} :
    Named D r here ⟨.file, ks⟩ P ↔ Spelt D ks fun qs => P (r ++ qs) := by
  constructor
  · rintro ⟨_, h, p⟩; cases h with | file h => exact ⟨_, h, p⟩
  · rintro ⟨_, h, p⟩; exact ⟨_, .file h, p⟩
@[aontu] theorem named_global {D r here ks P} :
    Named D r here ⟨.global, ks⟩ P ↔ Spelt D ks P := by
  constructor
  · rintro ⟨_, h, p⟩; cases h with | global h => exact ⟨_, h, p⟩
  · rintro ⟨_, h, p⟩; exact ⟨_, .global h, p⟩
@[aontu] theorem named_up {D r here n ks P} : Named D r here ⟨.up n, ks⟩ P ↔
    Also (n ≤ here.length) (Spelt D ks fun qs => P (here.take (here.length - n) ++ qs)) := by
  constructor
  · rintro ⟨_, h, p⟩
    cases h with | up h e l =>
    subst e l
    exact ⟨by simp, _, h, by simpa using p⟩
  · rintro ⟨l, _, h, p⟩
    exact ⟨_, .up h (List.take_append_drop (here.length - n) here).symm (by simp; omega), p⟩

/-- `P` holds of the place around `E` that `q` is found from: where that is, the alternative taken
there, and the steps left. -/
def Near (E : Env) (q : Place) (P : Env → Alt → Place → Prop) : Prop :=
  ∃ E' w ks, E.Nearest q E' w ks ∧ P E' w ks

@[aontu] theorem near_nil {q P} : ¬ Near [] q P := by rintro ⟨_, _, _, h, _⟩; cases h
@[aontu] theorem near_cons {F : Frame} {q P} : Near (F :: E) q P ↔
    Also (q.take (Env.place E).length = Env.place E) (P E F.alt (q.drop (Env.place E).length)) ∨
      Also (¬ q.take (Env.place E).length = Env.place E) (Near E q P) := by
  have key : ∀ {q : Place}, q.take (Env.place E).length = Env.place E ↔ ∃ ks, q = Env.place E ++ ks :=
    fun {q} => ⟨fun h => ⟨q.drop (Env.place E).length, by
      conv => lhs; rw [← List.take_append_drop (Env.place E).length q, h]⟩,
      by rintro ⟨ks, rfl⟩; simp⟩
  constructor
  · rintro ⟨_, _, _, h, p⟩
    cases h with
    | here e => subst e; exact .inl ⟨by simp, by simpa using p⟩
    | out n h => exact .inr ⟨fun h => by obtain ⟨ks, e⟩ := key.1 h; exact n ks e, _, _, _, h, p⟩
  · rintro (⟨h, p⟩ | ⟨h, _, _, _, k, p⟩)
    · refine ⟨_, _, _, .here ?_, p⟩
      conv => lhs; rw [← List.take_append_drop (Env.place E).length q, h]
    · exact ⟨_, _, _, .out (fun ks e => h (key.2 ⟨ks, e⟩)) k, p⟩

/-! ## What waits -/

section
variable {f : String} {r : Place} {g : List (List Part)}

@[aontu] theorem plain_map {fs sp} : (Part.map fs sp).Plain := trivial
@[aontu] theorem plain_list {xs sp w} : (Part.list xs sp w).Plain := trivial
@[aontu] theorem plain_within {ps} : (Part.within ps).Plain := trivial
@[aontu] theorem plain_held : Part.held.Plain := trivial
@[aontu] theorem plain_absent : Part.absent.Plain := trivial
@[aontu] theorem plain_kind {k} : (Part.term f r g (.kind k)).Plain := trivial
@[aontu] theorem plain_any : (Part.term f r g .any).Plain := trivial
@[aontu] theorem plain_nil : (Part.term f r g .nil).Plain := trivial
@[aontu] theorem plain_num {x} : (Part.term f r g (.lit (.num x))).Plain := trivial
@[aontu] theorem plain_str {x} : (Part.term f r g (.lit (.str x))).Plain := trivial
@[aontu] theorem plain_bool {x} : (Part.term f r g (.lit (.bool x))).Plain := trivial
@[aontu] theorem plain_null : (Part.term f r g (.lit .null)).Plain := trivial
@[aontu] theorem plain_addr {x} : (Part.term f r g (.lit (.addr x))).Plain := trivial
@[aontu] theorem plain_path {p} : ¬ (Part.term f r g (.path p)).Plain := id
@[aontu] theorem plain_name {p} : ¬ (Part.term f r g (.name p)).Plain := id
attribute [aontu] Alt.Waits

end

/-! ## What is read again by a copy -/

section
variable {f : String} {r : Place} {g : List (List Part)}

@[aontu] theorem again_term {v} : (Part.term f r g v).Again ↔ v.Again := .rfl
@[aontu] theorem again_clear {c p} : (Part.clear c p).Again ↔ p.Again := .rfl
@[aontu] theorem again_super {p} : ¬ (Part.super p).Again := id
@[aontu] theorem again_partMap {fs sp} : ¬ (Part.map fs sp).Again := id
@[aontu] theorem again_partList {xs sp w} : ¬ (Part.list xs sp w).Again := id
@[aontu] theorem again_within {ps} : ¬ (Part.within ps).Again := id
@[aontu] theorem again_lit {d} : ¬ (Val.lit d).Again := nofun
@[aontu] theorem again_kind {d} : ¬ (Val.kind d).Again := nofun
@[aontu] theorem again_any : ¬ Val.any.Again := nofun
@[aontu] theorem again_nil : ¬ Val.nil.Again := nofun
@[aontu] theorem again_map {fs sp} : ¬ (Val.map fs sp).Again := nofun
@[aontu] theorem again_list {fs sp w} : ¬ (Val.list fs sp w).Again := nofun
@[aontu] theorem again_name {n} : ¬ (Val.name n).Again := nofun
@[aontu] theorem again_var {n} : ¬ (Val.var n).Again := nofun
@[aontu] theorem again_path {n} : ¬ (Val.path n).Again := nofun
@[aontu] theorem again_pref {n v} : (Val.pref n v).Again := .pref
@[aontu] theorem again_or {as} : (Val.or as).Again ↔ OnSome as fun a => When (a.1 = 0) a.2.Again := by
  constructor
  · intro h; cases h with | arm a b => exact ⟨_, a, b⟩
  · rintro ⟨_, a, b⟩; exact .arm a b
@[aontu] theorem again_meet {a b} : (Val.meet a b).Again ↔ a.Again ∨ b.Again := by
  constructor
  · intro h
    cases h with | meet m h =>
    simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl
    · exact .inl h
    · exact .inr h
  · rintro (h | h)
    · exact .meet (.head _) h
    · exact .meet (.tail _ (.head _)) h
@[aontu] theorem again_call {f as} : (Val.call f as).Again ↔ f ∈ [.key, .index, .pref] ∨
    Also (f.OnValues as ∨ f ∈ [.type, .hide]) (OnSome as Val.Again) := by
  constructor
  · intro h
    cases h with
    | call h => exact .inl h
    | arg a b c => exact .inr ⟨a, _, b, c⟩
  · rintro (h | ⟨a, _, b, c⟩)
    · exact .call h
    · exact .arg a b c

end

/-! ## What stands at a place -/

/-- `P` holds of what the steps `ks` find below `w`. -/
def Finds (M : Setting) (E : Env) (w : Alt) (ks : Place) (P : Found → Prop) : Prop :=
  ∃ r, Means M (.finds E w ks r) ∧ P r

/-- Take the last rule of a claim of what a path finds. -/
local macro "last_rule" h:ident : tactic => `(tactic| (
  cases ($h).last <;> rename_i r <;> cases r))

@[aontu] theorem finds_here {w P} : Finds M E w [] P ↔ P (.stands [w]) := by
  constructor
  · rintro ⟨_, h, p⟩; last_rule h; exact p
  · exact fun p => ⟨_, .reference .here, p⟩

theorem alts_perm {ps qs ws} (h : ps.Perm qs) :
    Means M (.alts E ps ws) ↔ Means M (.alts E qs ws) :=
  ⟨fun k => .conjunction (.order h k), fun k => .conjunction (.order h.symm k)⟩

open Classical in
@[aontu] theorem finds_last {w : Alt} {k P} : Finds M E w [k] P ↔
    Also (w.Declares k) (∃ qs, Also (qs.Perm ((M.standing E w k).filter fun p => p.Again))
      (∃ ws, Also (Means M (.alts (⟨w, k⟩ :: E) ((M.standing E w k).filter fun p => ¬ p.Again) ws))
        (P (.stands (ws.map fun v => { v with parts := v.parts ++ qs }))))) ∨
    Also (¬ w.Declares k) (Also w.Waits (P .waits) ∨ Also (¬ w.Waits) (P .nothing)) := by
  constructor
  · rintro ⟨_, h, p⟩
    last_rule h
    · rename_i ps qs ws _ _ _ _ _
      have d := ‹w.Declares k›
      have perm := ‹(ps ++ qs).Perm _›
      have n := ‹∀ p, p ∈ ps → ¬ p.Again›
      have a := ‹∀ q, q ∈ qs → q.Again›
      have al := ‹Means M (.alts _ ps ws)›
      refine .inl ⟨d, qs, ?_, ws, ?_, p⟩
      · have := perm.filter (fun p => decide p.Again)
        rwa [List.filter_append, List.filter_eq_nil_iff.2 (by simpa using n),
          List.filter_eq_self.2 (by simpa using a), List.nil_append] at this
      · have := perm.filter (fun p => decide ¬ p.Again)
        rw [List.filter_append, List.filter_eq_nil_iff (l := qs) |>.2 (by simpa using a),
          List.filter_eq_self (l := ps) |>.2 (by simpa using n), List.append_nil] at this
        exact (alts_perm this).1 al
    · contradiction
    · contradiction
    · contradiction
    · exact .inr ⟨‹_›, .inr ⟨‹_›, p⟩⟩
    · exact .inr ⟨‹_›, .inl ⟨‹_›, p⟩⟩
  · rintro (⟨d, qs, perm, ws, al, p⟩ | ⟨d, ⟨w, p⟩ | ⟨w, p⟩⟩)
    · refine ⟨_, .reference (.last d ?_ ?_ ?_ al), p⟩
      · refine (List.Perm.append_left _ perm).trans ?_
        refine (List.perm_append_comm).trans ?_
        simpa using List.filter_append_perm (fun p => decide p.Again) (M.standing E w k)
      · intro p h; simpa using (List.mem_filter.1 h).2
      · intro p h; simpa using (List.mem_filter.1 (perm.subset h)).2
    · exact ⟨_, .reference (.waits d w), p⟩
    · exact ⟨_, .reference (.nothing d w), p⟩

/-- Some datum is not refused. -/
def Lives (M : Setting) (E : Env) (w : Alt) : Prop :=
  ∃ j, j.WellFormed M.host ∧ ¬ Means M (.holds false E w j)

/-- `P` holds of what the steps `ks` find past the alternatives `ws`. -/
def Onward (M : Setting) (E : Env) (ks : Place) (P : Found → Prop) (ws : List Alt) : Prop :=
  (∃ v, v ∈ ws ∧ (∀ u, u ∈ ws → u ≠ v → ∀ j, j.WellFormed M.host →
    Means M (.holds false E u.settled j)) ∧ Finds M E v.settled ks P) ∨
  (P .nothing ∧ ((∀ u, u ∈ ws → ∀ j, j.WellFormed M.host → Means M (.holds false E u.settled j)) ∨
    ∃ u v i j, u ∈ ws ∧ v ∈ ws ∧ u ≠ v ∧ Means M (.holds true E u.settled i) ∧
      Means M (.holds true E v.settled j)))

@[aontu] theorem finds_step {w : Alt} {k l ks P} : Finds M E w (k :: l :: ks) P ↔
    Also (w.Declares k) (∃ ws, Also (Means M (.alts (⟨w, k⟩ :: E) (M.standing E w k) ws))
      (Onward M (⟨w, k⟩ :: E) (l :: ks) P ws)) ∨
    Also (¬ w.Declares k) (Also w.Waits (P .waits) ∨ Also (¬ w.Waits) (P .nothing)) := by
  constructor
  · rintro ⟨_, h, p⟩
    last_rule h
    · exact .inl ⟨‹_›, _, ‹_›, .inl ⟨_, ‹_›, ‹_›, _, ‹_›, p⟩⟩
    · rename_i ws u v i j hu hv ne d al hi hj n
      exact .inl ⟨d, _, al, .inr ⟨p, .inr ⟨_, _, _, _, hu, hv, ne, hi, hj⟩⟩⟩
    · exact .inl ⟨‹_›, _, ‹_›, .inr ⟨p, .inl ‹_›⟩⟩
    · exact .inr ⟨‹_›, .inr ⟨‹_›, p⟩⟩
    · exact .inr ⟨‹_›, .inl ⟨‹_›, p⟩⟩
  · rintro (⟨d, ws, al, ⟨v, hv, o, r, f, p⟩ | ⟨p, h | ⟨u, v, i, j, a, b, c, e, f⟩⟩⟩ |
      ⟨d, ⟨w, p⟩ | ⟨w, p⟩⟩)
    · exact ⟨_, .reference (.step nofun d al hv o f), p⟩
    · exact ⟨_, .reference (.dead nofun d al h), p⟩
    · exact ⟨_, .reference (.split nofun d al a b c e f), p⟩
    · exact ⟨_, .reference (.waits d w), p⟩
    · exact ⟨_, .reference (.nothing d w), p⟩

/-- A path goes on past the one alternative there is, where that can stand. -/
@[aontu] theorem onward_one {ks P} {v : Alt} (h : Lives M E v.settled) :
    Onward M E ks P [v] ↔ Finds M E v.settled ks P := by
  constructor
  · rintro (⟨u, hu, _, f⟩ | ⟨_, h' | ⟨a, b, _, _, ha, hb, ne, _⟩⟩)
    · rw [List.mem_singleton.1 hu] at f; exact f
    · obtain ⟨j, wf, n⟩ := h; exact (n (h' v (.head _) j wf)).elim
    · exact (ne ((List.mem_singleton.1 ha).trans (List.mem_singleton.1 hb).symm)).elim
  · intro f; exact .inl ⟨v, .head _, fun u hu n => (n (List.mem_singleton.1 hu)).elim, f⟩

/-! ## Alternatives that can stand -/

/-- The terms at a place can stand where one alternative of every reading can. -/
def LivesAt (M : Setting) (E : Env) (ps : List Part) : Prop :=
  ∃ x, x.WellFormed M.host ∧ ¬ Means M (.judges false E ps x)

@[aontu] theorem livesAt {ps} (h : ∃ v, (∀ ws, When (Means M (.alts E ps ws)) (OnSome ws (v = ·))) ∧
    Lives M E v.settled) : LivesAt M E ps := by
  obtain ⟨v, a, j, wf, n⟩ := h
  refine ⟨j, wf, fun h => ?_⟩
  obtain ⟨ws, al, all⟩ := judges_false.1 h
  obtain ⟨_, hw, rfl⟩ := a ws al
  exact n (all _ hw)

@[aontu] theorem exists_eq_when {α} {a : α} {P : α → Prop} :
    (∃ v, v = a ∧ P v) ↔ P a := by simp

section
variable {f : String} {r : Place} {g : List (List Part)} {ds ms l}

theorem lives_scalar {p : Part} {j : Data} (s : j.Scalar) (wf : j.WellFormed M.host)
    (k : p.keys = []) (t : ¬ Means M (.tries false E p j)) : Lives M E ⟨[p], ds, ms, l⟩ :=
  ⟨j, wf, fun h => by
    have := (holds_false_scalar s).1 h
    simp only [FailsHere, Alt.keys, onSome_cons, onSome_nil, List.flatMap_cons, k, List.flatMap_nil,
      List.append_nil, or_false] at this
    exact t this⟩

@[aontu] theorem lives_num {x} (h : x.leaf.Holds x.val) :
    Lives M E ⟨[.term f r g (.lit (.num x))], ds, ms, l⟩ :=
  lives_scalar (j := .num x) trivial (.num h) rfl (by simp [aontu])
@[aontu] theorem lives_str {x} : Lives M E ⟨[.term f r g (.lit (.str x))], ds, ms, l⟩ :=
  lives_scalar (j := .str x) trivial .str rfl (by simp [aontu])
@[aontu] theorem lives_bool {x} : Lives M E ⟨[.term f r g (.lit (.bool x))], ds, ms, l⟩ :=
  lives_scalar (j := .bool x) trivial .bool rfl (by simp [aontu])
@[aontu] theorem lives_null : Lives M E ⟨[.term f r g (.lit .null)], ds, ms, l⟩ :=
  lives_scalar (j := .null) trivial .null rfl (by simp [aontu])
@[aontu] theorem lives_any : Lives M E ⟨[.term f r g .any], ds, ms, l⟩ :=
  lives_scalar (j := .null) trivial .null rfl (by simp [aontu])
@[aontu] theorem lives_string : Lives M E ⟨[.term f r g (.kind .string)], ds, ms, l⟩ :=
  lives_scalar (j := .str "a") trivial .str rfl (by simp [aontu])
theorem one_holds {l : Leaf} : l.Holds 1 := by
  have i : Leaf.integer.Holds 1 := holds_integer (by decide)
  cases l with
  | integer => exact i
  | float => exact i.1
  | biginteger => exact holds_biginteger rfl
  | bigdecimal =>
    have big : (1 : Int) < 10 ^ 4096 := by
      exact_mod_cast Nat.one_lt_pow (n := 4096) (a := 10) (by decide) (by decide)
    exact .inr ⟨1, 0, by simp, by decide, by omega, big, by decide, by decide⟩
@[aontu] theorem lives_leaf {k} : Lives M E ⟨[.term f r g (.kind (.leaf k))], ds, ms, l⟩ :=
  lives_scalar (j := .num ⟨k, 1⟩) trivial (.num one_holds) rfl (by simp [aontu, Kind.Holds])
@[aontu] theorem lives_number : Lives M E ⟨[.term f r g (.kind .number)], ds, ms, l⟩ :=
  lives_scalar (j := .num ⟨.integer, 1⟩) trivial (.num one_holds) rfl (by simp [aontu, Kind.Holds])

end

/-- The part is a map with no template. -/
@[aontu] def Part.Mere : Part → Prop
  | .map _ none => True
  | _ => False

theorem without_repeats {α} (P : α → Prop) (xs : List α) :
    ∃ ys : List α, ys.Nodup ∧ ∀ x, x ∈ ys ↔ x ∈ xs ∧ P x := by
  induction xs with
  | nil => exact ⟨[], by simp, by simp⟩
  | cons a xs ih =>
    obtain ⟨ys, n, h⟩ := ih
    by_cases c : P a ∧ a ∉ ys
    · refine ⟨a :: ys, by simp [c.2, n], fun x => ?_⟩
      simp only [List.mem_cons, h]
      constructor
      · rintro (rfl | ⟨b, d⟩)
        · exact ⟨.inl rfl, c.1⟩
        · exact ⟨.inr b, d⟩
      · rintro ⟨rfl | b, d⟩
        · exact .inl rfl
        · exact .inr ⟨b, d⟩
    · refine ⟨ys, n, fun x => ?_⟩
      simp only [List.mem_cons, h]
      constructor
      · rintro ⟨b, d⟩; exact ⟨.inr b, d⟩
      · rintro ⟨rfl | b, d⟩
        · exact (h x).1 (Classical.byContradiction fun e => c ⟨d, e⟩)
        · exact ⟨b, d⟩

/-- Maps with no template can stand together where what stands at each required key can. -/
@[aontu] theorem lives_maps {w : Alt} (m : OnAll w.parts Part.Mere)
    (h : OnAll w.keys fun k => When (w.Requires k) (LivesAt M (⟨w, k⟩ :: E) (M.standing E w k))) :
    Lives M E w := by
  classical
  let x : String → Data := fun k => if h' : LivesAt M (⟨w, k⟩ :: E) (M.standing E w k) then h'.choose
    else .null
  have good : ∀ k, w.Requires k → (x k).WellFormed M.host ∧
      ¬ Means M (.judges false (⟨w, k⟩ :: E) (M.standing E w k) (x k)) := by
    intro k r
    have l := h k (mem_keys r.declares) r
    simp only [x, l, dite_true]
    exact l.choose_spec
  obtain ⟨ks, nodup, mem⟩ := without_repeats w.Requires w.keys
  replace mem : ∀ {k}, k ∈ ks ↔ w.Requires k := fun {k} =>
    (mem k).trans ⟨(·.2), fun r => ⟨mem_keys r.declares, r⟩⟩
  refine ⟨.map (ks.map fun k => (k, x k)), wf_map.2 ⟨?_, ?_⟩, fun b => ?_⟩
  · simpa [Function.comp_def] using nodup
  · intro f hf
    obtain ⟨k, hk, rfl⟩ := List.mem_map.1 hf
    exact (good k (mem.1 hk)).1
  · rcases holds_false.1 b with ⟨p, hp, t⟩ | ⟨k, _, r, n, _⟩ | ⟨k, y, my, jy⟩
    · have := m p hp
      match p, this with
      | .map _ none, _ => exact tries_map_not.1 t ⟨_, rfl⟩
    · exact n (x k) (.map (List.mem_map.2 ⟨k, mem.2 r, rfl⟩))
    · obtain ⟨k', hk, e⟩ := List.mem_map.1 (member_map.1 my)
      cases e
      exact (good k (mem.1 hk)).2 jy

/-! ## Parts already read -/

/-- A part that only stands for itself. -/
local macro "itself" : tactic => `(tactic| (
  constructor
  · intro h
    cases together h with
    | plain _ h => exact h
    | or e | meet e | clear e => cases e
    | container r | preference r | reference r | «seal» r | mark r | call r | generator r => cases r
  · intro h; subst h; exact .conjunction (.plain trivial)))

@[aontu] theorem alts_partMap {fs sp ws} : Means M (.alts E [.map fs sp] ws) ↔
    ws = [.of (.map fs sp)] := by itself
@[aontu] theorem alts_partList {xs sp w ws} : Means M (.alts E [.list xs sp w] ws) ↔
    ws = [.of (.list xs sp w)] := by itself
@[aontu] theorem alts_within {ps ws} : Means M (.alts E [.within ps] ws) ↔
    ws = [.of (.within ps)] := by itself
@[aontu] theorem alts_held {ws} : Means M (.alts E [.held] ws) ↔ ws = [.of .held] := by itself
@[aontu] theorem alts_absent {ws} : Means M (.alts E [.absent] ws) ↔ ws = [.of .absent] := by itself

/-! ## The terms -/

/-- `ws` is a copy of the alternatives `vs`, one at a time. -/
@[aontu] def Copies (M : Setting) (E : Env) : List Alt → List Alt → Prop
  | [], ws => ws = []
  | v :: vs, ws => ∃ us, Also (Means M (.alts E v.settled.parts us))
      (∃ rest, Also (Copies M E vs rest) (ws = us.map v.settled.copied ++ rest))

theorem copies {vs ws} : Copies M E vs ws ↔ ∃ uss : List (List Alt), uss.length = vs.length ∧
    (∀ (i : Nat) v us, vs[i]? = some v → uss[i]? = some us → Means M (.alts E v.settled.parts us)) ∧
    ws = (List.zipWith (fun v us => us.map v.settled.copied) vs uss).flatten := by
  induction vs generalizing ws with
  | nil =>
    constructor
    · rintro rfl; exact ⟨[], rfl, by simp, rfl⟩
    · rintro ⟨uss, h, _, rfl⟩; rw [List.length_eq_zero_iff.1 h]; rfl
  | cons v vs ih =>
    constructor
    · rintro ⟨us, h, rest, k, rfl⟩
      obtain ⟨uss, len, all, rfl⟩ := ih.1 k
      refine ⟨us :: uss, by simp [len], ?_, by simp⟩
      rintro (_ | i) a b ha hb
      · cases ha; cases hb; exact h
      · exact all i a b ha hb
    · rintro ⟨uss, len, all, rfl⟩
      cases uss with
      | nil => simp at len
      | cons us uss =>
        exact ⟨us, all 0 _ _ rfl rfl, _, ih.2 ⟨uss, by simpa using len,
          fun i a b ha hb => all (i + 1) a b ha hb, rfl⟩, by simp⟩

section
variable {f : String} {r : Place} {g : List (List Part)} {ws : List Alt}

/-- What the path reads as, where it finds what is given. -/
@[aontu] def Fetched (M : Setting) (E : Env) (t : Part) (ws : List Alt) : Found → Prop
  | .stands vs => Copies M E vs ws
  | .nothing => ws = []
  | .waits => ws = [.of t]

/-- Close the cases of a term that rules of other shapes conclude. -/
local macro "others" h:ident : tactic => `(tactic| (
  cases together $h <;> (try rename_i r) <;> (try cases ‹_ = _›) <;>
    first
    | (simp_all [Part.Plain, Fn.checks]; done)
    | (cases r <;> first
        | (simp_all [Part.Plain, Fn.OnValues, Fn.isCited, Fn.isComponent, Fn.Needs, Fn.checks]; done)
        | skip)))

@[aontu] theorem alts_path {p} : Means M (.alts E [.term f r g (.path p)] ws) ↔
    Named M.doc r (Env.place E) p (fun q => Near E q fun E' w ks =>
      Finds M E' w ks (Fetched M E (.term f r g (.path p)) ws)) ∨
    Also (¬ Named M.doc r (Env.place E) p fun _ => True) (ws = []) := by
  constructor
  · intro h
    others h
    · exact .inl ⟨_, ‹_›, _, _, _, ‹_›, .stands _, ‹_›, copies.2 ⟨_, ‹_›, ‹_›, rfl⟩⟩
    · exact .inl ⟨_, ‹_›, _, _, _, ‹_›, .nothing, ‹_›, rfl⟩
    · exact .inr ⟨by rintro ⟨q, h, _⟩; exact ‹∀ q, ¬ _› q h, rfl⟩
    · exact .inl ⟨_, ‹_›, _, _, _, ‹_›, .waits, ‹_›, rfl⟩
  · rintro (⟨q, a, _, _, _, b, x, c, d⟩ | ⟨a, rfl⟩)
    · match x, d with
      | .stands vs, d =>
        obtain ⟨uss, len, all, rfl⟩ := copies.1 d
        exact .reference (.path a b c len all)
      | .nothing, d => cases d; exact .reference (.pathNone a b c)
      | .waits, d => cases d; exact .reference (.pathWaits a b c)
    · exact .reference (.pathOff fun q h => a ⟨q, h, trivial⟩)

attribute [aontu] Alt.copied

/-! ## Levels -/

/-- The arguments write a level that `P` holds of. -/
def Levelled (as : List Val) (P : Nat → Prop) : Prop := ∃ n : Nat, Level as n ∧ P n
/-- The arguments write a level below the place itself. -/
def Below (as : List Val) : Prop := ∃ n, Level as n ∧ n < 0

/-- A level is one or the other. -/
theorem level_or {as n} (h : Level as n) : Levelled as (fun _ => True) ∨ Below as := by
  by_cases c : n < 0
  · exact .inr ⟨n, h, c⟩
  · exact .inl ⟨n.toNat, by rwa [Int.toNat_of_nonneg (by omega)], trivial⟩

/-- No arguments write two levels. -/
theorem level_one {as n m} (h : Level as n) (k : Level as m) : n = m := by
  unfold Level at h k
  split at h
  · exact h.trans k.symm
  · exact Rat.intCast_inj.1 (h.2.symm.trans k.2)
  · exact h.elim

@[aontu] theorem levelled_none {P} : Levelled [] P ↔ P 1 := by
  constructor
  · rintro ⟨n, h, p⟩; cases Int.ofNat.inj h; exact p
  · exact fun p => ⟨1, rfl, p⟩
@[aontu] theorem levelled_num {l q P} : Levelled [.lit (.num ⟨l, q⟩)] P ↔
    Also ((l = .integer ∨ l = .biginteger) ∧ q.den = 1 ∧ 0 ≤ q.num) (P q.num.toNat) := by
  constructor
  · rintro ⟨n, ⟨a, b⟩, p⟩
    change q = _ at b
    subst b
    exact ⟨⟨a, by simp, by simp⟩, by simpa using p⟩
  · rintro ⟨⟨a, b, c⟩, p⟩
    refine ⟨_, ⟨a, ?_⟩, p⟩
    show q = _
    have : ((q.num.toNat : Int) : Rat) = q.num := by rw [Int.toNat_of_nonneg c]
    exact (whole_eq b).trans this.symm

@[aontu] theorem levelled_str {x P} : ¬ Levelled [.lit (.str x)] P := by rintro ⟨_, h, _⟩; cases h
@[aontu] theorem levelled_bool {x P} : ¬ Levelled [.lit (.bool x)] P := by rintro ⟨_, h, _⟩; cases h

@[aontu] theorem below_none : ¬ Below [] := by rintro ⟨n, h, c⟩; cases h; omega
@[aontu] theorem below_num {l q} : Below [.lit (.num ⟨l, q⟩)] ↔
    (l = .integer ∨ l = .biginteger) ∧ q.den = 1 ∧ q.num < 0 := by
  constructor
  · rintro ⟨n, ⟨a, b⟩, c⟩
    change q = _ at b
    subst b
    exact ⟨a, by simp, by simpa using c⟩
  · rintro ⟨a, b, c⟩
    exact ⟨q.num, ⟨a, whole_eq b⟩, c⟩
@[aontu] theorem below_str {x} : ¬ Below [.lit (.str x)] := by rintro ⟨_, h, _⟩; cases h
@[aontu] theorem below_bool {x} : ¬ Below [.lit (.bool x)] := by rintro ⟨_, h, _⟩; cases h

@[aontu] theorem alts_key {as} : Means M (.alts E [.term f r g (.call .key as)] ws) ↔
    Levelled as (fun n => ws = [.of (.term f r g (.lit (.str ((E[n]?.map Frame.key).getD ""))))]) ∨
    Also (Below as) (ws = [.of (.term f r g (.lit (.str "")))]) ∨
    Also (¬ Levelled as (fun _ => True) ∧ ¬ Below as) (ws = []) := by
  constructor
  · intro h
    others h
    · exact .inl ⟨_, ‹_›, rfl⟩
    · exact .inr (.inl ⟨⟨_, ‹_›, ‹_›⟩, rfl⟩)
    · exact .inr (.inr ⟨⟨by rintro ⟨n, h, _⟩; exact ‹∀ n : Int, ¬ _› n h,
        by rintro ⟨n, h, _⟩; exact ‹∀ n : Int, ¬ _› n h⟩, rfl⟩)
  · rintro (⟨n, a, rfl⟩ | ⟨⟨n, a, b⟩, rfl⟩ | ⟨⟨a, b⟩, rfl⟩)
    · exact .reference (.key a)
    · exact .reference (.keyBelow a b)
    · exact .reference (.levelNot (.inl rfl) fun n h => (level_or h).elim a b)

@[aontu] theorem alts_index {as} : Means M (.alts E [.term f r g (.call .index as)] ws) ↔
    Levelled as (fun n => (∃ F, Also (E[n]? = some F) (Also F.alt.HasList (∃ i : Nat,
        F.key = toString i ∧ ws = [.of (.term f r g (.lit (.num ⟨.integer, i⟩)))]))) ∨
      Also (∀ F, When (E[n]? = some F) (¬ F.alt.HasList)) (ws = [])) ∨
    Also (¬ Levelled as fun _ => True) (ws = []) := by
  constructor
  · intro h
    others h
    · exact .inl ⟨_, ‹_›, .inl ⟨_, ‹_›, ‹_›, _, ‹_›, rfl⟩⟩
    · rename_i b a
      by_cases c : Levelled as fun _ => True
      · obtain ⟨n, h, _⟩ := c
        exact .inl ⟨n, h, .inr ⟨fun F => b n F (level_one a h), rfl⟩⟩
      · exact .inr ⟨c, rfl⟩
    · exact .inr ⟨by rintro ⟨n, h, _⟩; exact ‹∀ n : Int, ¬ _› n h, rfl⟩
  · rintro (⟨n, a, ⟨F, b, c, i, d, rfl⟩ | ⟨b, rfl⟩⟩ | ⟨a, rfl⟩)
    · exact .reference (.index a b c d)
    · exact .reference (.indexNot a fun m F e => Int.ofNat.inj e ▸ b F)
    · by_cases c : Below as
      · obtain ⟨n, h, c⟩ := c
        exact .reference (.indexNot h fun m F e => by omega)
      · exact .reference (.levelNot (.inr rfl) fun n h => (level_or h).elim a c)

/-! ## Addresses -/

/-- What `path` is given writes an address that can be spelled and that `P` holds of. -/
def Captured (D : Doc) (r : Place) (v : Val) (P : Addr → Prop) : Prop :=
  ∃ a, v.Captures D r a ∧ a.Spellable ∧ P a

@[aontu] theorem captured_file {D ks P} : Captured D r (.path ⟨.file, ks⟩) P ↔
    Spelt D ks fun qs => Also (Addr.Spellable ⟨0, r ++ qs⟩) (P ⟨0, r ++ qs⟩) := by
  constructor
  · rintro ⟨_, h, p⟩; cases h with | file h => exact ⟨_, h, p⟩
  · rintro ⟨_, h, p⟩; exact ⟨_, .file h, p⟩
@[aontu] theorem captured_global {D ks P} : Captured D r (.path ⟨.global, ks⟩) P ↔
    Spelt D ks fun qs => Also (Addr.Spellable ⟨0, qs⟩) (P ⟨0, qs⟩) := by
  constructor
  · rintro ⟨_, h, p⟩; cases h with | global h => exact ⟨_, h, p⟩
  · rintro ⟨_, h, p⟩; exact ⟨_, .global h, p⟩
@[aontu] theorem captured_up {D n ks P} : Captured D r (.path ⟨.up n, ks⟩) P ↔
    Spelt D ks fun qs => Also (Addr.Spellable ⟨n, qs⟩) (P ⟨n, qs⟩) := by
  constructor
  · rintro ⟨_, h, p⟩; cases h with | up h => exact ⟨_, h, p⟩
  · rintro ⟨_, h, p⟩; exact ⟨_, .up h, p⟩

@[aontu] theorem alts_capture {p} :
    Means M (.alts E [.term f r g (.call .path [.path p])] ws) ↔
      Captured M.doc r (.path p) (fun a => ws = [.of (.term f r g (.lit (.addr a)))]) ∨
      Also (¬ Captured M.doc r (.path p) fun _ => True) (ws = []) := by
  constructor
  · intro h
    others h
    · exact .inl ⟨_, ‹_›, ‹_›, rfl⟩
    · exact .inr ⟨by rintro ⟨a, h, s, _⟩; exact ‹∀ a, _ → ¬ _› a h s, rfl⟩
    · exact absurd (show Val.Written (.path p) from trivial) ‹_›
    · exact absurd (show Val.Written (.path p) from trivial) ‹_›
  · rintro (⟨a, h, s, rfl⟩ | ⟨n, rfl⟩)
    · exact .reference (.capture h s)
    · exact .reference (.captureNot trivial fun a h s => n ⟨a, h, s, trivial⟩)

@[aontu] theorem alts_pathKind : Means M (.alts E [.term f r g (.call .path [])] ws) ↔
    ws = [.of (.term f r g (.kind .path))] := by
  constructor
  · intro h
    others h
  · rintro rfl; exact .reference .pathKind

@[aontu] theorem alts_var {n} : Means M (.alts E [.term f r g (.var n)] ws) ↔
    (∃ d, Also (M.doc.vars n = some d) (Means M (.alts E [.term f r g (.lit d)] ws))) ∨
      Also (M.doc.vars n = none) (ws = []) := by
  constructor
  · intro h
    others h
    · exact .inl ⟨_, ‹_›, ‹_›⟩
    · exact .inr ⟨‹_›, rfl⟩
  · rintro (⟨d, a, b⟩ | ⟨a, rfl⟩)
    · exact .reference (.var a b)
    · exact .reference (.varNone a)

attribute [aontu] Addr.Spellable Addr.Opens

end

end Aontu
