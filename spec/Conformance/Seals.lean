import Conformance.Lists

/-!
# Seals, read backwards

The rules of `close` and `open`, and of the parts they leave.
-/

namespace Aontu

variable {M : Setting} {E : Env}

/-- Take each rule that could have said how a call reads, and drop those that say it of another. -/
macro "read_back" h:ident : tactic => `(tactic| (
  cases together $h <;> (try rename_i r) <;> (try cases ‹_ = _›) <;>
    first
    | (cases r <;> first
        | assumption
        | (simp_all [Part.Plain, Fn.OnValues, Fn.isCited, Fn.isComponent, Fn.Needs, Fn.checks]; done)
        | skip)
    | (simp_all [Part.Plain, Fn.checks]; done)))

/-- The functions whose calls write an atom. -/
theorem Atom.Written.fn {f ds a} (h : Atom.Written f ds a) : f ∈ ([.min, .max, .above, .beneath, .neq,
    .mulof, .re, .format, .parse, .empty, .unique] : List Fn) := by
  cases h with
  | bound h => simp only [List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at h
               rcases h with ⟨rfl, _⟩ | ⟨rfl, _⟩ | ⟨rfl, _⟩ | ⟨rfl, _⟩ <;> decide
  | _ => decide

/-- A call of any other settles on none. -/
theorem settles_none {f r g h as a} (n : h ∉ ([.min, .max, .above, .beneath, .neq, .mulof, .re, .format,
    .parse, .empty, .unique] : List Fn)) : ¬ Means M (.settles E (.term f r g (.call h as)) a) := by
  intro k
  cases k.last with
  | call r => cases r; exact n (Atom.Written.fn ‹_›)
  | _ r => cases r

/-! ## Parts that stand for themselves -/

theorem alts_itself {p : Part} (plain : p.Plain) (n : ∀ f r g v, p ≠ .term f r g v) {ws} :
    Means M (.alts E [p] ws) ↔ ws = [.of p] := by
  constructor
  · intro h
    cases together h with
    | plain _ e => exact e
    | meet e | or e => exact (n _ _ _ _ e).elim
    | clear e => subst e; exact plain.elim
    | container r | preference r | reference r | «seal» r | mark r | call r | generator r =>
      cases r <;> first | exact (n _ _ _ _ rfl).elim | exact plain.elim
  · rintro rfl; exact .conjunction (.plain plain)

@[aontu] theorem alts_aMap {fs sp ws} : Means M (.alts E [.map fs sp] ws) ↔ ws = [.of (.map fs sp)] :=
  alts_itself (p := .map fs sp) trivial (by intros; nofun)
@[aontu] theorem alts_aList {xs sp w ws} : Means M (.alts E [.list xs sp w] ws) ↔
    ws = [.of (.list xs sp w)] := alts_itself (p := .list xs sp w) trivial (by intros; nofun)
@[aontu] theorem alts_within_itself {ps ws} : Means M (.alts E [.within ps] ws) ↔ ws = [.of (.within ps)] :=
  alts_itself (p := .within ps) trivial (by intros; nofun)
@[aontu] theorem alts_held_itself {ws} : Means M (.alts E [.held] ws) ↔ ws = [.of .held] :=
  alts_itself (p := .held) trivial (by intros; nofun)
@[aontu] theorem alts_absent_itself {ws} : Means M (.alts E [.absent] ws) ↔ ws = [.of .absent] :=
  alts_itself (p := .absent) trivial (by intros; nofun)

section
variable {f : String} {r : Place} {g : List (List Part)} {ws : List Alt}

/-! ## The calls -/

@[aontu] theorem alts_bareClose : Means M (.alts E [.term f r g (.call .close [])] ws) ↔
    ws = [.of (.term f r g (.call .close []))] := by
  constructor
  · intro h; read_back h
  · rintro rfl; exact .conjunction (.plain trivial)
@[aontu] theorem alts_bareOpen : Means M (.alts E [.term f r g (.call .open_ [])] ws) ↔
    ws = [.of (.term f r g (.call .open_ []))] := by
  constructor
  · intro h; read_back h
  · rintro rfl; exact .conjunction (.plain trivial)

/-- One alternative is sealed, and a choice is left as it is. -/
@[aontu] def Alt.closes : List Alt → List Alt
  | [w] => [w.sealed]
  | ws => ws

@[aontu] theorem alts_close {v} : Means M (.alts E [.term f r g (.call .close [v])] ws) ↔
    ∃ us, Also (Means M (.alts E [.term f r g v] us)) (ws = Alt.closes us) := by
  constructor
  · intro h
    read_back h
    · rename_i a; exact ⟨_, a, rfl⟩
    · rename_i n a
      refine ⟨_, a, ?_⟩
      match ws, n with
      | [], _ => rfl
      | _ :: _ :: _, _ => rfl
  · rintro ⟨us, a, rfl⟩
    match us, a with
    | [], a => exact .seal (.closeChoice a (by simp [Alt.closes]))
    | [w], a => exact .seal (.close a)
    | _ :: _ :: _, a => exact .seal (.closeChoice a (by simp [Alt.closes]))

@[aontu] theorem alts_open {v} : Means M (.alts E [.term f r g (.call .open_ [v])] ws) ↔
    ∃ us, Also (Means M (.alts E [.term f r g v] us)) (ws = us.map Alt.opened) := by
  constructor
  · intro h
    read_back h
    rename_i a; exact ⟨_, a, rfl⟩
  · rintro ⟨us, a, rfl⟩; exact .seal (.open_ a)

/-! ## What a seal admits -/

/-- A bare `close()` or `open()`. -/
theorem tries_bare {h : Fn} (e : h = .close ∨ h = .open_) {b j} :
    Means M (.tries b E (.term f r g (.call h [])) j) ↔ b = true := by
  constructor
  · intro k
    cases k.last with
    | «seal» r => cases r; rfl
    | conjunction r =>
      cases r <;> rename_i a _ <;> exact absurd a (settles_none (by rcases e with rfl | rfl <;> decide))
    | call r => cases r; have := Atom.Written.fn ‹_›; rcases e with rfl | rfl <;> simp at this
    | container r => cases r <;> contradiction
    | trial r | mark r => cases r <;> simp_all
    | _ r => cases r
  · rintro rfl; exact .seal (.bare e)
@[aontu] theorem tries_bareClose {b j} : Means M (.tries b E (.term f r g (.call .close [])) j) ↔
    b = true := tries_bare (.inl rfl)
@[aontu] theorem tries_bareOpen {b j} : Means M (.tries b E (.term f r g (.call .open_ [])) j) ↔
    b = true := tries_bare (.inr rfl)

end

@[aontu] theorem tries_held {b j} : Means M (.tries b E .held j) ↔ b = true := by
  constructor
  · intro k
    cases k.last with
    | «seal» r => cases r; rfl
    | conjunction r => cases r with
      | atom => rfl
      | atomNot a => cases a.last with | _ r => cases r
    | container r => cases r <;> contradiction
    | _ r => cases r
  · rintro rfl; exact .seal .held

/-- `P` holds of the key of each member, or of some. -/
@[aontu] def Data.EachKey (P : String → Prop) : Data → Prop
  | .map fs => OnAll fs fun x => P x.1
  | .list xs => EachItem (fun k _ => P k) 0 xs
  | _ => True
@[aontu] def Data.SomeKey (P : String → Prop) : Data → Prop
  | .map fs => OnSome fs fun x => P x.1
  | .list xs => SomeItem (fun k _ => P k) 0 xs
  | _ => False

theorem each_key {j : Data} {P : String → Prop} : j.EachKey P ↔ ∀ k x, j.Member k x → P k := by
  cases j with
  | map fs => simp only [Data.EachKey, OnAll, member_map, Prod.forall]
  | list xs =>
    simp only [Data.EachKey, each_item, Nat.zero_add, member_list]
    exact ⟨by rintro h _ x ⟨i, rfl, e⟩; exact h i x e, fun h i x e => h _ x ⟨i, rfl, e⟩⟩
  | _ => exact ⟨fun _ _ _ m => (nomatch m), fun _ => trivial⟩
theorem some_key {j : Data} {P : String → Prop} : j.SomeKey P ↔ ∃ k x, j.Member k x ∧ P k := by
  cases j with
  | map fs => simp only [Data.SomeKey, OnSome, member_map, Prod.exists]
  | list xs =>
    simp only [Data.SomeKey, some_item, Nat.zero_add, member_list]
    exact ⟨by rintro ⟨i, x, e, h⟩; exact ⟨_, x, ⟨i, rfl, e⟩, h⟩, by
      rintro ⟨_, x, ⟨i, rfl, e⟩, h⟩; exact ⟨i, x, e, h⟩⟩
  | _ => exact ⟨False.elim, fun ⟨_, _, m, _⟩ => (nomatch m)⟩

/-- The seal of what reads as `ws` bars no member of `j`, or bars one. A choice bars none. -/
@[aontu] def Alt.SealTakes (j : Data) : List Alt → Prop
  | [w] => j.EachKey fun k => ¬ w.Bars k
  | _ => True
@[aontu] def Alt.SealBars (j : Data) : List Alt → Prop
  | [w] => j.SomeKey w.Bars
  | _ => False

@[aontu] theorem tries_within {ps j} : Means M (.tries true E (.within ps) j) ↔
    ∃ ws, Also (Means M (.alts E ps ws)) (Alt.SealTakes j ws) := by
  constructor
  · intro k
    cases k.last with
    | «seal» r => cases r with
      | within a b => exact ⟨_, a, each_key.2 b⟩
      | @withinChoice _ _ ws _ a b =>
        refine ⟨_, a, ?_⟩
        match ws, b with
        | [], _ => trivial
        | _ :: _ :: _, _ => trivial
    | conjunction r => cases r; rename_i a _; cases a.last with | _ r => cases r
    | container r => cases r <;> contradiction
    | _ r => cases r
  · rintro ⟨ws, a, b⟩
    match ws, a, b with
    | [], a, _ => exact .seal (.withinChoice a (by simp))
    | [w], a, b => exact .seal (.within a (each_key.1 b))
    | _ :: _ :: _, a, _ => exact .seal (.withinChoice a (by simp))

@[aontu] theorem tries_within_not {ps j} : Means M (.tries false E (.within ps) j) ↔
    ∃ ws, Also (Means M (.alts E ps ws)) (Alt.SealBars j ws) := by
  constructor
  · intro k
    cases k.last with
    | «seal» r => cases r with | withinNot a m b => exact ⟨_, a, some_key.2 ⟨_, _, m, b⟩⟩
    | conjunction r => cases r; rename_i a _; cases a.last with | _ r => cases r
    | container r => cases r <;> contradiction
    | _ r => cases r
  · rintro ⟨ws, a, b⟩
    match ws, a, b with
    | [w], a, b => obtain ⟨k, x, m, b⟩ := some_key.1 b; exact .seal (.withinNot a m b)

/-- The part is a list with a spread, or holds its value open. -/
@[aontu] def Part.IsSpreadList : Part → Prop
  | .list _ (some _) _ => True
  | _ => False
@[aontu] def Part.IsHeld : Part → Prop
  | .held => True
  | _ => False

@[aontu] theorem bars_iff {w : Alt} {k} : w.Bars k ↔ (w.HasMap ∨ w.HasList) ∧ ¬ w.Held ∧
    ¬ w.Declares k ∧ ¬ OnSome w.parts Part.IsSpreadList := by
  refine and_congr .rfl (and_congr .rfl (and_congr .rfl ?_))
  constructor
  · rintro h ⟨p, hp, k⟩; cases p <;> try exact k.elim
    rename_i xs sp w; cases sp
    · exact k.elim
    · exact h _ _ _ hp
  · intro h xs t w hp; exact h ⟨_, hp, trivial⟩
@[aontu] theorem held_iff {w : Alt} : w.Held ↔ (OnSome w.parts Part.IsHeld ∨
    OnSome w.parts fun p => p.isBare .open_ = true) ∧ OnAll w.parts fun p => ¬ p.isBare .close = true := by
  refine and_congr (or_congr ?_ .rfl) .rfl
  constructor
  · intro h; exact ⟨_, h, trivial⟩
  · rintro ⟨p, h, k⟩; cases p <;> first | exact k.elim | exact h

/-- What is enough for an optional key to be dropped, in the words the search reads. -/
theorem barred_by {w : Alt} {k} (d : w.Declares k) (r : ¬ w.Requires k)
    (h : OnSome w.parts fun p => ∃ ps, Also (p = .within ps)
      (∃ u, Means M (.alts E ps [u]) ∧ u.Bars k)) : Means M (.leaves E w k .absent) := by
  obtain ⟨_, a, ps, rfl, u, b, c⟩ := h
  exact .seal (.barred d r a b c)

macro_rules | `(tactic| seek_step) => `(tactic| refine barred_by ?_ ?_ ?_)

attribute [aontu] Alt.sealed Alt.opened Part.opened

/-- The part is a seal that bars a key the alternative requires. -/
@[aontu] def Part.Overrun (M : Setting) (E : Env) (w : Alt) : Part → Prop
  | .within ps => ∃ ws, Also (Means M (.alts E ps ws)) (OnSome w.keys fun k => Also (w.Requires k)
      (Also (∃ vs, Also (Means M (.alts (⟨w, k⟩ :: E) (M.written E w k) vs)) (¬ LeftOut vs))
        (Alt.SealBars (.map [(k, .null)]) ws)))
  | _ => False

/-- There is such a part. -/
@[aontu] def Alt.Overrun (M : Setting) (E : Env) (w : Alt) : Prop := OnSome w.parts (Part.Overrun M E w)

theorem Alt.Overrun.dead {w : Alt} (n : ¬ M.Nils E w) (h : w.Overrun M E) : Dead M E w := by
  obtain ⟨p, a, h⟩ := h
  cases p <;> try exact h.elim
  obtain ⟨ws, b, k, _, c, ⟨vs, d, e⟩, s⟩ := h
  refine .empty (fun j _ => ?_) n
  by_cases m : ∃ x, j.Member k x
  · obtain ⟨x, m⟩ := m
    refine holds_false.2 (.inl ⟨_, a, tries_within_not.2 ⟨ws, b, ?_⟩⟩)
    match ws, s with
    | [u], s =>
      have s : (Data.map [(k, .null)]).SomeKey u.Bars := s
      obtain ⟨k', _, hk, s⟩ := some_key.1 s
      rw [member_map, List.mem_singleton] at hk; cases hk; exact some_key.2 ⟨_, x, m, s⟩
  · exact holds_false.2 (.inr (.inl ⟨k, mem_keys c.declares, c, fun x hx => m ⟨x, hx⟩, vs, d, e⟩))

/-- `broken_by`, where a seal may be why. -/
theorem broken_sealed {ps} (h : ∃ ws, Also (Means M (.alts E ps ws)) (OnAll ws fun w =>
    (w.settled.Overrun M E ∧ ¬ M.Nils E w.settled) ∨ Dies M E w.settled)) : Broken M E ps := by
  obtain ⟨ws, a, b⟩ := h
  refine .dead a fun w hw => ?_
  rcases b w hw with ⟨o, n⟩ | ⟨c, d⟩ | ⟨k, _, c, d, e⟩
  · exact o.dead n
  · exact .empty (fun j _ => c.refuses j) d
  · exact .member c d e

macro_rules | `(tactic| seek_step) => `(tactic| refine broken_sealed ?_)

end Aontu
