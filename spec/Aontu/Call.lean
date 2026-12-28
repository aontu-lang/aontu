import Aontu.Judgement

/-!
# Calls on values

How a call comes by the values of its arguments, and what stands where it is written. What the
function answers of those values is `Fn.Answers`, and what a check of them holds of is `Atom.Holds`.

Reference: docs/reference-language.md, "The `+` operator and grouping", "Functions", "Composing
calls", "Optional input: `maybe`" and "Cross-field bounds and residuation";
docs/reference-generation.md, "The component tree". Examples of theirs, read by the rules below:

- `(*1 & **1) + 1` is `2`: the one arm that is not the parent type of a default builds `1`.
- `(*1 | integer) + 1` waits, for its arms differ. `len(*2 | integer)` is refused for the same.
- `{x: 1} + {y: 1}` waits, and `1.0 + 0d2`, two numbers with no sum, is refused.
-/

namespace Aontu

-- Lean refuses the judgement built on these rules where a rule binds a parameter of a premise.
set_option inductive.autoPromoteIndices false

/-! ## Arguments -/

/-- What an argument has for a call that reads it by value, and what the call itself comes to. -/
inductive Given
  /-- One value. -/
  | value (d : Data)
  /-- A choice still to make. -/
  | choice
  /-- A kind, a constraint, `any` or `nil`, written as the argument. -/
  | constraint
  /-- No value yet: data may still bring one. -/
  | waits
  /-- The absence `maybe` makes. -/
  | absent
  /-- Nothing can stand there: a conflict, or a path that names nothing. -/
  | broken

/-- The part is written as a kind, a constraint, `any` or `nil`, and no value can fill it. -/
def Part.Constrains (p : Part) : Prop := p.Plain ∧ ∀ f r g d, p ≠ .term f r g (.lit d)

/-- The alternative is an arm: no parent type that a lone default also stands for. -/
def Alt.IsArm (w : Alt) : Prop := w.lifted = false ∨ w.defaults ≠ []

/-- `Comes M S E p g`: the argument `p`, written at `E`, has `g` for a call. -/
inductive Comes (M : Setting) (S : Claim → Prop) : Env → Part → Given → Prop
  /-- An argument is a value where it generates that value and each arm that can stand, `bs`, holds
  it. So `*2` is `2`. -/
  | value {E p ws d} {bs : List Alt} : S (.gives E [p] (.value d)) → S (.alts E [p] ws) →
      (∀ b, b ∈ bs → S (.builds E b.settled (.value d))) →
      (∀ w, w ∈ ws → w.IsArm → w ∉ bs → ∀ j, j.WellFormed M.host → S (.holds false E w.settled j)) →
      Comes M S E p (.value d)
  /-- It is a choice where two arms can stand and do not hold one value. -/
  | choice {E p ws u v i j o o'} : S (.alts E [p] ws) → u ∈ ws → v ∈ ws → u ≠ v → u.IsArm →
      v.IsArm → S (.holds true E u.settled i) → S (.holds true E v.settled j) →
      S (.builds E u.settled o) → S (.builds E v.settled o') →
      (∀ d d', o = .value d → o' = .value d' → ¬ d.Same d') → Comes M S E p .choice
  /-- A kind or a constraint written in place is no value, and no data fills it. -/
  | constraint {E p} : p.Constrains → Comes M S E p .constraint
  /-- It waits where one arm can stand and that arm holds no value. -/
  | waits {E p ws w} : ¬ p.Constrains → S (.alts E [p] ws) → w ∈ ws → w.IsArm →
      S (.builds E w.settled .nothing) → (∀ v, v ∈ ws → v.IsArm → v ≠ w →
        ∀ j, j.WellFormed M.host → S (.holds false E v.settled j)) → Comes M S E p .waits
  /-- It is absent where it comes to no member. -/
  | absent {E p} : S (.gives E [p] .absent) → Comes M S E p .absent
  /-- It is broken where no alternative can stand, as where there is none. -/
  | broken {E p ws} : ¬ p.Constrains → S (.alts E [p] ws) →
      (∀ w, w ∈ ws → ∀ j, j.WellFormed M.host → S (.holds false E w.settled j)) →
      Comes M S E p .broken

/-! ## What a call comes to -/

/-- The call of `f` on `as` reads its arguments by value and answers one. A scalar type with no
argument is its kind, and `parse` with one is a check. -/
def Fn.OnValues : Fn → List Val → Prop
  | .ofType _, as => as ≠ []
  | .parse, as    => as.length = 2
  | f, _          => f.isCited ∨ f ∈ [.plus, .neg, .add, .sub, .mul, .div, .mod, .rem, .sum, .least,
      .greatest, .pick, .range, .sort, .join, .upper, .lower]

/-- The components, whose answer is a node of the component tree. -/
def Fn.isComponent (f : Fn) : Prop :=
  f ∈ [.project, .folder, .file, .content, .line, .fragment, .slot, .inject, .copyfiles, .listitems]

/-- `Returns H f gs g`: the call of `f` comes to `g` where its arguments have `gs`. -/
inductive Fn.Returns (H : Host) (f : Fn) : List Given → Given → Prop
  /-- On values, the call is what the function answers. -/
  | answers {ds d} : f.Answers H ds d → Returns H f (ds.map .value) (.value d)
  /-- Values the function has no answer for are refused, and so are two numbers with no sum. -/
  | refused {ds} : (∀ d, ¬ f.Answers H ds d) → (f = .plus → ∀ d, d ∈ ds → Kind.number.Holds d) →
      Returns H f (ds.map .value) .broken
  /-- Any other pair that makes no sum leaves the `+` waiting. -/
  | noSum {ds d} : f = .plus → (∀ d, ¬ f.Answers H ds d) → d ∈ ds → ¬ Kind.number.Holds d →
      Returns H f (ds.map .value) .waits
  /-- A call on a broken argument is broken. -/
  | broken {gs} : .broken ∈ gs → Returns H f gs .broken
  /-- A call on an absent argument is absent, whatever the others are. -/
  | absent {gs} : .broken ∉ gs → .absent ∈ gs → Returns H f gs .absent
  /-- A choice, or a constraint, is refused as an argument, but by `+` and `join`. -/
  | valueless {gs} : .broken ∉ gs → .absent ∉ gs → .choice ∈ gs ∨ .constraint ∈ gs →
      f ∉ [.plus, .join] → Returns H f gs .broken
  /-- Those two wait for data to make the choice, and any call for an argument that waits. -/
  | waits {gs g} : .broken ∉ gs → .absent ∉ gs → g ∈ gs → (∀ d, g ≠ .value d) →
      (.choice ∈ gs ∨ .constraint ∈ gs → f ∈ [.plus, .join]) → Returns H f gs .waits

/-- `gs` lists what each of the arguments `as` has. -/
inductive Args (M : Setting) (S : Claim → Prop) :
    Env → String → Place → List (List Part) → List Val → List Given → Prop
  /-- One for each argument, in order. -/
  | each {E f r g as gs} : gs.length = as.length →
      (∀ (i : Nat) a x, as[i]? = some a → gs[i]? = some x → Comes M S E (.term f r g a) x) →
      Args M S E f r g as gs

/-- The rules of calls on values. -/
inductive CallRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  /-- A call that answers reads as the value it answers. -/
  | value {E f r g h as gs d ws} : h.OnValues as → ¬ h.isComponent → Args M S E f r g as gs →
      h.Returns M.host gs (.value d) → S (.alts E [.term f r g (.lit d)] ws) →
      CallRule M S (.alts E [.term f r g (.call h as)] ws)
  /-- The node a component answers is closed. -/
  | component {E f r g h as gs d ws} : h.isComponent → Args M S E f r g as gs →
      h.Returns M.host gs (.value d) → S (.alts E [.term f r g (.call .close [.lit d])] ws) →
      CallRule M S (.alts E [.term f r g (.call h as)] ws)
  /-- A call that is refused reads as no alternative, so an arm of a `|` that holds it drops. One
  that is absent reads as the absence, and one that waits as itself, which nothing judges. -/
  | valueless {E f r g h as gs x ws} : h.OnValues as → Args M S E f r g as gs →
      h.Returns M.host gs x → (x, ws) ∈ [(.broken, []), (.absent, [.of .absent]),
        (.waits, [.of (.term f r g (.call h as))])] →
      CallRule M S (.alts E [.term f r g (.call h as)] ws)
  /-- A scalar type called with no argument is its kind. -/
  | kind {E f r g t ws} : S (.alts E [.term f r g (.kind (.typed t))] ws) →
      CallRule M S (.alts E [.term f r g (.call (.ofType t) [])] ws)
  /-- A check whose arguments are values is the atom they write. Until they are, it is undecided. -/
  | check {E f r g h as ds a} : Args M S E f r g as (ds.map .value) → Atom.Written h ds a →
      CallRule M S (.settles E (.term f r g (.call h as)) a)
  /-- A check that can write no atom, of values as `re(1)` or of a choice as `min(2 | 3)`, admits
  nothing. -/
  | unwritten {E f r g h as gs ds₀ a₀ j} : Atom.Written h ds₀ a₀ → Args M S E f r g as gs →
      .waits ∉ gs → .absent ∉ gs → (∀ ds a, gs = ds.map .value → ¬ Atom.Written h ds a) →
      CallRule M S (.tries false E (.term f r g (.call h as)) j)

end Aontu
