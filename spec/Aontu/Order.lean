import Aontu.Meaning

/-!
# The order

When one document is an instance of another. `a` is below `b` where `b` admits every datum that `a`
admits, and `aontu subsume` asks whether the specific document is below the general one. A profile
other than `values` asks that the defaults, or the defaults and the marks, agree as well. The
chapter says which answers are right, not how to come to one.

Reference: docs/reference-language.md, "Subsumption", with "Profiles", and docs/reference-api.md,
"`aontu subsume`". The tables of "Rules, by value former" are consequences of the order, and stay
there. Examples of theirs, read by the declarations below:

- `integer` is below `number`: a datum that is an integer is a number.
- `hide(integer)` and `integer` are below each other by value. The mark tells them apart in `gen`.
- `[*1 | number]` is not below `[number]` with `defaults`: at `0` the first has the default `1`, and
  the second has none. A literal is no default of itself, so `1` is below `integer`.

A meet is what its two sides are at one place (`le_meet`, `Le.meet`), in any order (`Le.perm`). It
is the greatest term below both, except where a bare `open()` stands, which lifts a seal the other
side lays, and where one side refers to what the other writes: `b: $.a` alone admits nothing, and
beside `a: 1` it admits `{a: 1, b: 1}`. That much is not proved here.
-/

namespace Aontu

/-! ## The order of values -/

/-- At one place, `b` admits every datum that `a` admits. -/
def Le (M : Setting) (E : Env) (a b : List Part) : Prop :=
  ∀ j, j.WellFormed M.host → Means M (.judges true E a j) → Means M (.judges true E b j)

/-- Every list of terms is below itself. -/
theorem Le.refl {M E a} : Le M E a a := fun _ _ h => h

/-- What is below a term is below all that the term is below. -/
theorem Le.trans {M E a b c} (h : Le M E a b) (h' : Le M E b c) : Le M E a c :=
  fun j w k => h' j w (h j w k)

/-- What terms admit, they admit by the way they read. With no alternative they admit nothing. -/
theorem Le.reads {M E a b}
    (h : ∀ ws, Means M (.alts E a ws) → ws = [] ∨ Means M (.alts E b ws)) : Le M E a b := by
  intro j _ k
  cases k with
  | conjunction k => cases k with
    | admits r m k => cases h _ r with
      | inl e => subst e; cases m
      | inr r => exact .conjunction (.admits r m k)
  | _ k => nomatch k

/-- The order of the terms at a place decides nothing. -/
theorem Le.perm {M E a b} (h : a.Perm b) : Le M E a b :=
  Le.reads fun _ k => .inr (.conjunction (.order h k))

/-- Two terms at one place are below their meet, unless it holds a bare `open()` and a `close`. -/
theorem le_meet {M E f r g a b} (h : ¬ (Val.meet a b).SealClash) :
    Le M E [.term f r g a, .term f r g b] [.term f r g (.meet a b)] :=
  Le.reads fun _ k => .inr (.conjunction (.meet h k))

/-- A meet reads as its two sides do at one place, or as no alternative. -/
theorem Means.meet {M E f r g a b ws} : ∀ {c}, Means M c →
    c = .alts E [.term f r g (.meet a b)] ws →
    ws = [] ∨ Means M (.alts E [.term f r g a, .term f r g b] ws)
  | _, .conjunction k, h => match k with
    | .order p k => k.meet (by cases h; rw [List.perm_singleton.mp p])
    | .meet _ k => by cases h; exact .inr k
    | .plain p => by cases h; exact p.elim
    | .none | .more .. | .or .. | .clear .. | .admits .. | .refuses .. | .any | .nil | .absent
    | .lit | .kind | .atom .. | .atomNot .. => nomatch h
  | _, .seal k, h => by cases k <;> cases h; exact .inl rfl
  | _, .container k, h | _, .preference k, h | _, .reference k, h | _, .mark k, h | _, .trial k, h
  | _, .call k, h | _, .generator k, h | _, .generation k, h => by cases k <;> cases h

/-- A meet is below its two sides at one place. With `le_meet`, it is what they are together. -/
theorem Le.meet {M E f r g a b} :
    Le M E [.term f r g (.meet a b)] [.term f r g a, .term f r g b] :=
  Le.reads fun _ k => k.meet rfl

/-! ## Two documents -/

/-- `S` is an instance of `G`: it admits only what `G` admits. The two are read against one host. -/
def Setting.Le (S G : Setting) : Prop := ∀ j, j.WellFormed S.host → S.Admits j → G.Admits j

/-- `Position M E ps`: the terms `ps` stand at the place `E` of the document. A member is known by
its key, an item by its place in the list, and a spread's template is at no position. -/
inductive Setting.Position (M : Setting) : Env → List Part → Prop
  /-- The document stands at the root. -/
  | root : Position M [] M.root
  /-- What is declared at `k` stands below the one alternative left. A choice still open is one
  position, and so is a lone default. -/
  | member {E ps ws w k} : Position M E ps → Means M (.alts E ps ws) → w ∈ ws →
      (∀ u, u ∈ ws → u ≠ w → ∀ j, j.WellFormed M.host → Means M (.holds false E u.settled j)) →
      w.settled.Declares k → Position M (⟨w.settled, k⟩ :: E) (M.standing E w.settled k)

/-- The effective default of a place is `j`: the place settles on a default, and comes to `j`. A
literal is no default, though its place comes to it. -/
def Default (M : Setting) (E : Env) (ps : List Part) (j : Data) : Prop :=
  (∃ bs b, Chosen M (Means M) E ps bs ∧ b ∈ bs ∧ b.defaults ≠ []) ∧
    Means M (.gives E ps (.value j))

/-- The terms at a place carry the mark `m`, however they read. -/
def Carries (M : Setting) (E : Env) (ps : List Part) (m : Fn) : Prop :=
  ∃ ws, Means M (.alts E ps ws) ∧ ws ≠ [] ∧ ∀ w, w ∈ ws → m ∈ w.marks

/-- Every default of `S`, at a position both have, is the default of `G` there. One that only `G`
has asks nothing. -/
def Setting.DefaultsAgree (S G : Setting) : Prop :=
  ∀ E ps F qs i, S.Position E ps → G.Position F qs → Env.place E = Env.place F →
    Default S E ps i → ∃ j, Default G F qs j ∧ i.Same j

/-- At a position both have, both are marked `type` or neither is, and so with `hide`. -/
def Setting.MarksAgree (S G : Setting) : Prop :=
  ∀ E ps F qs m, S.Position E ps → G.Position F qs → Env.place E = Env.place F →
    m ∈ [.type, .hide] → (Carries S E ps m ↔ Carries G F qs m)

/-! ## The contract of `subsume` -/

/-- What `subsume` compares: the data admitted, the defaults too, or those and the marks. -/
inductive Profile | values | defaults | gen
  deriving DecidableEq

/-- What a profile asks beyond the order. -/
def Profile.Agrees (S G : Setting) : Profile → Prop
  | .values => True
  | .defaults => S.DefaultsAgree G
  | .gen => S.DefaultsAgree G ∧ S.MarksAgree G

/-- What `subsume` answers of two documents that stand. For one that does not, it is an error. -/
inductive Subsumption | subsumes | doesNotSubsume | undecided
  deriving DecidableEq

/-- `Permitted p G S a`: an implementation may answer `a` when asked, under the profile `p`, whether
the general `G` subsumes the specific `S`. -/
inductive Subsumption.Permitted (p : Profile) (G S : Setting) : Subsumption → Prop
  /-- A yes stands only where the order holds, and all that the profile asks. -/
  | subsumes : S.Le G → p.Agrees S G → Permitted p G S .subsumes
  /-- A no names a failing case: a datum that `S` admits and `G` does not. -/
  | witness {j} : j.WellFormed S.host → S.Admits j → ¬ G.Admits j → Permitted p G S .doesNotSubsume
  /-- Or it names a default or a mark that the profile compares, and that differs. -/
  | differs : ¬ p.Agrees S G → Permitted p G S .doesNotSubsume
  /-- An implementation that finds neither says so. -/
  | undecided : Permitted p G S .undecided

end Aontu
