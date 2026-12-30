import Conformance.Quiet
import Conformance.Generation

/-!
# When a document stands

`Usable` asks that nothing a document writes is broken, on a cycle or badly formed. These theorems
give what is enough for a document of one file that writes no `match`, no `_`, no `ident` and no load,
which is a `Plain` one. It is `Plainly` written where it writes no loud call at all. `Stands` is what is
left to show of its places.
-/

namespace Aontu

/-- The file is written plainly, within `n` generators: each call has the arguments it takes, and is of
a function that `A` allows, and none is `ident`. A hole is `_`, with a generator to bind it. Nothing
is loaded. -/
inductive Val.Plain (A : Fn → Prop := (· ∉ Fn.loud)) : Val → (n : Nat := 0) → Prop
  | lit {d n} : Plain A (.lit d) n
  | kind {k n} : Plain A (.kind k) n
  | any {n} : Plain A .any n
  | nil {n} : Plain A .nil n
  | map {fs sp n} : (∀ x, x ∈ fs → Plain A x.2.2 n) → (∀ t, sp = some t → Plain A t n) →
      Plain A (.map fs sp) n
  | list {xs sp whole n} : (∀ x, x ∈ xs → Plain A x n) → (∀ t, sp = some t → Plain A t n) →
      Plain A (.list xs sp whole) n
  | or {as n} : (∀ a, a ∈ as → Plain A a.2 n) → Plain A (.or as) n
  | pref {m v n} : Plain A v n → Plain A (.pref m v) n
  | meet {a b n} : Plain A a n → Plain A b n → Plain A (.meet a b) n
  | name {m n} : Plain A (.name m) n
  | var {m n} : Plain A (.var m) n
  | path {p n} : Plain A (.path p) n
  | call {f as n} : A f ∧ f ≠ .ident ∧ f ≠ .outer ∧ f.Count as.length →
      (∀ a, a ∈ as.zipIdx → Plain A a.1 (n + f.binds a.2)) → Plain A (.call f as) n
  | hole {n} : A .outer → 0 < n → Plain A (.call .outer [.lit (.num ⟨.integer, 0⟩)]) n

variable {A : Fn → Prop}

theorem Val.Plain.arg {f as n a} (h : Val.Plain A (.call f as) n) (m : a ∈ as) :
    ∃ n, Val.Plain A a n := by
  obtain ⟨i, hi, rfl⟩ := List.getElem_of_mem m
  cases h with
  | call _ k => exact ⟨_, k (_, i) (List.mk_mem_zipIdx_iff_getElem?.2 (List.getElem?_eq_getElem hi))⟩
  | hole => rw [List.mem_singleton.1 m]; exact ⟨n, .lit⟩

theorem Val.Plain.quiet {v : Val} {n} (h : Val.Plain A v n) : v.Quiet A := by
  induction h with
  | call a _ ih =>
    refine .call a.1 fun a h => ?_
    obtain ⟨i, hi, rfl⟩ := List.getElem_of_mem h
    exact ih (_, i) (List.mk_mem_zipIdx_iff_getElem?.2 (List.getElem?_eq_getElem hi))
  | hole a _ => exact .call a fun a h => by rw [List.mem_singleton.1 h]; exact .lit
  | _ => constructor <;> assumption

theorem Val.Plain.child {v m n u} (h : Val.Plain A v m) (c : v.Child n u) : Val.Plain A u (m + n) := by
  cases c <;> cases h
  case field h k _ => exact k _ h
  case spread k => exact k _ rfl
  case item h k _ => exact k _ h
  case listSpread k => exact k _ rfl
  case arm h k => exact k _ h
  case pref k => exact k
  case meet h a b =>
    simp only [List.mem_cons, List.not_mem_nil, or_false] at h
    rcases h with rfl | rfl <;> assumption
  case arg.call =>
    rename_i at_ _ k
    exact k (_, _) (List.mk_mem_zipIdx_iff_getElem?.2 at_)
  case arg.hole =>
    have at_ := List.mem_of_getElem? ‹[_][_]? = some _›
    rw [List.mem_singleton.1 at_]; exact .lit

theorem Val.Plain.within {v m n u} (h : Val.Plain A v m) (c : v.Within n u) : Val.Plain A u (m + n) := by
  induction c generalizing m with
  | here => exact h
  | child a _ ih => rw [← Nat.add_assoc]; exact ih (h.child a)

/-- The document of one file, whose value is `v`, with the names `ds` declared. -/
abbrev doc (ds : List (String × Val)) (v : Val) : Doc :=
  { files := fun _ => some { decls := ds, body := v }, entry := "", vars := fun _ => none }

/-- That document, read beside data or alone, with nothing sent. -/
abbrev one (H : Host) (ds : List (String × Val)) (v : Val) (data : Option Data := none) : Setting :=
  { host := H, data, doc := doc ds v }

variable {H : Host} {ds : List (String × Val)} {v : Val} {data : Option Data}

/-- The document is written plainly throughout. -/
def Plainly (ds : List (String × Val)) (v : Val) (A : Fn → Prop := (· ∉ Fn.loud)) : Prop :=
  v.Plain A ∧ ∀ d, d ∈ ds → d.2.Plain A

theorem Plainly.quiet (h : Plainly ds v A) : (one H ds v data).Quiet A where
  body _ _ e := by cases e; exact h.1.quiet
  decls _ _ e n u m := by cases e; exact (h.2 _ m).quiet
  sent := nofun

theorem Plainly.formed (h : Plainly ds v A) {M : Setting} (d : M.doc = doc ds v) {f F}
    (e : M.doc.files f = some F) : F.Formed M f := by
  rw [d] at e; cases e
  have held {u} : File.Holds { decls := ds, body := v } u → u.Plain A := by
    rintro (rfl | ⟨n, h'⟩)
    · exact h.1
    · exact h.2 _ h'
  constructor
  · intro u n g as a b
    cases (held a).within b with
    | call k _ => exact k.2.2.2
    | hole => exact Nat.le_refl _
  · rintro ⟨n, as, a, b⟩
    cases h.1.within a with
    | call k _ => exact k.2.2.1 rfl
    | hole _ c => have := b 0 ⟨.inl rfl, by simp⟩; omega
  · intro u n t a b
    cases (held a).within b
  · intro _ _ _ a; simp at a
  · refine ⟨fun n as a => ?_, fun k u w m x n as a b _ c d => ?_⟩
    · cases h.1.within a with | call k _ => exact k.2.1 rfl
    · have op : ∀ {a b : Val}, a.Operand b → a.Plain A → b.Plain A := by
        intro a b o p
        induction o with
        | here => exact p
        | left _ ih => cases p; exact ih ‹_›
        | right _ ih => cases p; exact ih ‹_›
      cases ((op b (h.2 _ a)).child c).within d with | call k _ => exact k.2.1 rfl

/-! ## The places -/

/-- An alternative at `E` is alive: some datum is not refused by it, nor is a `nil` why, and no
template spoils it. Its members are for `Stands`. -/
structure Alive (M : Setting) (E : Env) (w : Alt) : Prop where
  some : ∃ j, j.WellFormed M.host ∧ ¬ Means M (.holds false E w j)
  template : w.templates = [] ∨ ∃ k, ¬ Broken M (⟨w, k⟩ :: E) w.templates

/-- The terms at `E` stand: they have a reading, no member of any reading is without one, one of the
alternatives is alive with members that stand, and no two defaults clash. -/
inductive Stands (M : Setting) : Env → List Part → Prop
  | mk {E ps} : (∃ ws, Means M (.alts E ps ws)) →
      (∀ ws, Means M (.alts E ps ws) → ∀ w, w ∈ ws → ∀ k, w.settled.Declares k →
        Stands M (⟨w.settled, k⟩ :: E) (M.standing E w.settled k)) →
      (∀ ws, Means M (.alts E ps ws) → ∃ w, w ∈ ws ∧ Alive M E w.settled) →
      ¬ RankClash M E ps → Stands M E ps

theorem Stands.reads {M E ps} (h : Stands M E ps) : ∃ ws, Means M (.alts E ps ws) := by
  cases h; assumption

theorem Stands.whole {M E ps} (h : Stands M E ps) : ¬ Broken M E ps := by
  induction h with
  | mk _ _ alive clash ih =>
    intro b
    cases b with
    | clash c => exact clash c
    | dead a d =>
      obtain ⟨w, hw, al⟩ := alive _ a
      cases d w hw with
      | empty n _ => obtain ⟨j, wf, h⟩ := al.some; exact h (n j wf)
      | member d _ b => exact ih _ a w hw _ d b
      | template t _ b =>
        rcases al.template with h | ⟨k, h⟩
        · exact t h
        · exact h (b k)

/-- No datum passes every part of the alternative. -/
@[aontu] def Alt.Barren (M : Setting) (E : Env) (w : Alt) : Prop :=
  ∀ j, ¬ OnAll w.parts fun p => Means M (.tries true E p j)

/-- The defaults at `E` do not clash: but for alternatives that nothing meets, one alternative at most
takes a default, and the datum `x` is not refused by it. -/
@[aontu] def Agree (M : Setting) (E : Env) (ps : List Part) (x : Data) : Prop :=
  ∀ ws, When (Means M (.alts E ps ws)) (OnSome ws fun w =>
    (OnAll ws fun u => u.defaults = [] ∨ u = w ∨ u.settled.Barren M E) ∧
      ¬ Means M (.holds false E w.settled x))

theorem Agree.noClash {M E ps x} (h : Agree M E ps x) (wf : x.WellFormed M.host) :
    ¬ RankClash M E ps := by
  rintro ⟨bs, ⟨a, s, _⟩, c, n⟩
  obtain ⟨w, _, all, alive⟩ := h _ a
  have eq : ∀ b, b ∈ bs → b = w := fun b hb => by
    rcases all b (s.2.1 b hb) with h | h | h
    · exact ((c b hb).1 h).elim
    · exact h
    · obtain ⟨j, hj⟩ := (c b hb).2
      exact (h j ((holds_true).1 hj).1).elim
  have w1 : w ∈ bs := by
    obtain ⟨b, hb⟩ := List.exists_mem_of_ne_nil _ s.1; exact eq b hb ▸ hb
  refine alive (n w ⟨[w], by simpa using w1, by simp, fun b hb => ⟨w, .head _, by rw [eq b hb]⟩, ?_⟩ x wf)
  simp [Alt.join, Alt.meet, Alt.unit]

/-- What the datum holds at the key, or `null`: only a hint for the search, which offers it as the
datum that a place does not refuse. -/
@[aontu] def Data.under (k : String) : Data → Data
  | .map fs => ((fs.find? (·.1 = k)).map (·.2)).getD .null
  | .list xs => ((xs.zipIdx.find? fun x => toString x.2 = k).map (·.1)).getD .null
  | _ => .null

/-- `Stands`, with the datum the search is to offer there. -/
def StandsBy (M : Setting) (E : Env) (ps : List Part) (_ : Data) : Prop := Stands M E ps

/-- What is enough for terms to stand, in the words the search reads. -/
theorem stand {M E ps} (x : Data) (wf : x.WellFormed M.host) (alts : ∃ ws, Means M (.alts E ps ws))
    (all : ∀ ws, When (Means M (.alts E ps ws)) (OnAll ws fun w => OnAll w.settled.keys fun k =>
      When (w.settled.Declares k)
        (StandsBy M (⟨w.settled, k⟩ :: E) (M.standing E w.settled k) (x.under k))))
    (alive : ∀ ws, When (Means M (.alts E ps ws)) (OnSome ws fun w =>
      ¬ Means M (.holds false E w.settled x) ∧ w.settled.templates = []))
    (agree : Agree M E ps x) : StandsBy M E ps x :=
  .mk alts (fun ws a w hw k h => all ws a w hw k (mem_keys h) h)
    (fun ws a => by
      obtain ⟨w, hw, h, t⟩ := alive ws a
      exact ⟨w, hw, ⟨x, wf, h⟩, .inl t⟩)
    (agree.noClash wf)

/-- The alternative is dead: no datum passes every part, or a member is broken. -/
@[aontu] def Dies (M : Setting) (E : Env) (w : Alt) : Prop :=
  (w.Empty M E ∧ ¬ M.Nils E w) ∨ OnSome w.keys fun k => Also (w.Declares k)
    (¬ w.Forbids k ∧ Broken M (⟨w, k⟩ :: E) (M.standing E w k))

/-- What is enough for terms to be broken, in the words the search reads. -/
theorem broken_by {M E ps} (h : ∃ ws, Also (Means M (.alts E ps ws)) (OnAll ws fun w =>
    Dies M E w.settled)) : Broken M E ps := by
  obtain ⟨ws, a, b⟩ := h
  refine .dead a fun w hw => ?_
  rcases b w hw with ⟨c, d⟩ | ⟨k, _, c, d, e⟩
  · exact .empty (fun j _ => c.refuses j) d
  · exact .member c d e

/-- A plain document can be used where its root and the bodies of its names stand. -/
theorem usable (h : Plainly ds v) (s : ∀ E ps, (one H ds v data).Starts E ps →
    Stands (one H ds v data) E ps) : (one H ds v data).Usable where
  entry := ⟨_, rfl⟩
  formed f F u := by
    refine h.formed rfl ?_
    cases u with
    | entry e => exact e
    | load _ _ _ _ e => exact e
  reads M' d E ps w := by
    rw [(decides_iff h.quiet).1 d] at w ⊢
    suffices Stands (one H ds v data) E ps from this.reads
    induction w with
    | start a => exact s _ _ a
    | member _ a b c ih => cases ih; rename_i h _ _; exact h _ a _ b _ c
  whole E ps a := (s E ps a).whole
  leads _ _ _ l := (no_link h.quiet l).elim
  names _ _ d := (no_declares h.quiet d).elim

/-- With no name declared, the document starts at its root alone. -/
theorem starts_root {E ps} : (one H [] v data).Starts E ps ↔ E = [] ∧ ps = (one H [] v data).root := by
  constructor
  · intro h
    cases h with
    | root => exact ⟨rfl, rfl⟩
    | body _ a b => cases a; cases b
  · rintro ⟨rfl, rfl⟩; exact .root

theorem usable_root (h : Plainly [] v) (x : Data)
    (s : StandsBy (one H [] v data) [] (one H [] v data).root x) : (one H [] v data).Usable :=
  usable h fun E ps a => by obtain ⟨rfl, rfl⟩ := starts_root.1 a; exact s

end Aontu
