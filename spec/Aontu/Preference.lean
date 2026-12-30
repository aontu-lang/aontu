import Aontu.Call

/-!
# Preference

What `*x`, `super(x)` and `pref(x)` read as, and which of the alternatives at a place it settles on.
`*x` alone is `x`, taken as a default, or the parent type of `x`, which is how it is overridden. As
an arm of a `|` it is `x` alone. The place then takes the alternatives with the strongest defaults
among those that can stand.

Reference: docs/reference-language.md, "Preference / default `*`" and "Parent types". Examples of
theirs, read by the rules below:

- `*8080 & 9090` reads as `8080 & 9090`, which refuses every datum, or `integer & 9090`. So it is
  `9090`.
- `*1 & **7` is `1`: of the alternatives that can stand, `1` with the parent type of `7` takes a
  default of rank 1, and `7` with the parent type of `1` takes one of rank 2. With `neq(1)` the
  second is the strongest left, and the answer is `7`.
- `super(integer & min(3))` is `integer`, `super(min(3))` is `number`, and `super({a: *1})` is
  `{a: integer}`.
-/

namespace Aontu

-- Lean refuses the judgement built on these rules where a rule binds a parameter of a premise.
set_option inductive.autoPromoteIndices false

/-! ## Parent types -/

/-- `v` is the parent type of the scalar `d`: its kind. That of `null` is `null`. -/
def Data.Parent : Data → Val → Prop
  | .num x, v     => v = .kind (.leaf x.leaf)
  | .str s, v     => v = .kind (if s = "" then .anyString else .string)
  | .bool _, v    => v = .kind .boolean
  | .null, v      => v = .lit .null
  | .addr _, v    => v = .kind .path
  | .typed t _, v => v = .kind (.typed t)
  | _, _          => False

/-- `v` is the domain a bound or an exclusion written with `d` compares in. That of a list `neq`
takes is its first item's. -/
def Data.Domain : Data → Val → Prop
  | .num _, v              => v = .kind .number
  | .str _, v | .addr _, v => v = .kind .string
  | .typed t _, v          => v = .kind (.typed t)
  | .list (d :: _), v      => d.Domain v
  | _, v                   => v = .any

/-- `v` is the parent type of a call of `f`, a constraint that is no bound and no exclusion. For one
on values of several kinds it is `any`. -/
def Fn.Constrains (f : Fn) (v : Val) : Prop :=
  match f with
  | .min | .max | .above | .beneath | .neq => False
  | .mulof                 => v = .kind .number
  | .re | .format | .parse => v = .kind .string
  | _                      => f ∈ Fn.checks ∧ v = .any

/-- A constraint stands among the parts. `gen` is an annotation, and constrains nothing. -/
def Alt.Constrained (w : Alt) : Prop :=
  ∃ f r g h as, h ∈ Fn.checks ∧ h ≠ .gen ∧ .term f r g (.call h as) ∈ w.parts

/-- `Lifts M S E w p q`: `q` is the parent type of `p`, a part of the alternative `w`. -/
inductive Part.Lifts (M : Setting) (S : Claim → Prop) : Env → Alt → Part → Part → Prop
  /-- A scalar lifts to its kind. -/
  | scalar {E w f r g d v} : d.Parent v → Lifts M S E w (.term f r g (.lit d)) (.term f r g v)
  /-- `number` stands above the four numeric leaves. -/
  | leaf {E w f r g l} : ¬ w.Constrained →
      Lifts M S E w (.term f r g (.kind (.leaf l))) (.term f r g (.kind .number))
  /-- A constraint on a leaf lifts to the leaf. -/
  | constrained {E w f r g l} : w.Constrained →
      Lifts M S E w (.term f r g (.kind (.leaf l))) (.term f r g (.kind (.leaf l)))
  /-- `any` stands above every other kind. -/
  | kind {E w f r g k} : (∀ l, k ≠ .leaf l) →
      Lifts M S E w (.term f r g (.kind k)) (.term f r g .any)
  /-- `any` lifts to itself, and so does a written `nil`, which stays without a value. -/
  | same {E w f r g v} : v = .any ∨ v = .nil → Lifts M S E w (.term f r g v) (.term f r g v)
  /-- A bound and an exclusion lift to the domain they compare in. -/
  | bound {E w f r g h a as d v} : h ∈ [.min, .max, .above, .beneath, .neq] →
      Comes M S E (.term f r g a) (.value d) → d.Domain v →
      Lifts M S E w (.term f r g (.call h (a :: as))) (.term f r g v)
  /-- One whose argument has no value has no domain yet, and lifts to `any`, but one that is refused
  for its argument lifts to `nil`. -/
  | unbound {E w f r g h a as x v} : h ∈ [.min, .max, .above, .beneath, .neq] →
      Comes M S E (.term f r g a) x → (x, v) ∈ [(.waits, .any), (.constraint, .any),
        (.absent, .any), (.choice, .nil), (.broken, .nil)] →
      Lifts M S E w (.term f r g (.call h (a :: as))) (.term f r g v)
  /-- Any other constraint lifts by what it is on. -/
  | check {E w f r g h as v} : h.Constrains v →
      Lifts M S E w (.term f r g (.call h as)) (.term f r g v)
  /-- A map lifts to the map of its members' parents, each as optional as it was. -/
  | map {E w fs sp} : Lifts M S E w (.map fs sp)
      (.map (fs.map fun x => (x.1, x.2.1, .super x.2.2)) (sp.map .super))
  /-- A list lifts item by item. -/
  | list {E w xs sp whole} : Lifts M S E w (.list xs sp whole)
      (.list (xs.map .super) (sp.map .super) whole)
  /-- A parent is closed or open as the part was, and that of an absence is absent. -/
  | seal {E w p} : (∃ ps, p = .within ps) ∨ p = .held ∨ p = .absent ∨ p.isBare .close = true ∨
      p.isBare .open_ = true → Lifts M S E w p p
  /-- The parent of a part that waits for a value waits with it. -/
  | waits {E w p} : ¬ p.Plain → Lifts M S E w p (.super p)

/-- The parent of an alternative is the parent of each of its parts. Its defaults and its marks are
left behind. -/
inductive Alt.Lifts (M : Setting) (S : Claim → Prop) : Env → Alt → Alt → Prop
  /-- Part by part. -/
  | parts {E w qs} : qs.length = w.parts.length →
      (∀ (i : Nat) p q, w.parts[i]? = some p → qs[i]? = some q → Part.Lifts M S E w p q) →
      Lifts M S E w { parts := qs }

/-! ## `pref(v)` -/

/-- The part `p` is a literal, and one of the parts of `w`. -/
def Alt.Writes (w : Alt) (p : Part) : Prop := p ∈ w.parts ∧ ∃ f r g d, p = .term f r g (.lit d)

/-- A member, with `pref` around what is written there. -/
def Part.preferred : Part → Part
  | .term f r g v => .term f r g (.call .pref [v])
  | .clear c p => .clear c p.preferred
  | p => p

/-- A container with each of its members preferred, but not its template. -/
def Part.prefers : Part → Part
  | .map fs sp => .map (fs.map fun x => (x.1, x.2.1, x.2.2.preferred)) sp
  | .list xs sp whole => .list (xs.map Part.preferred) sp whole
  | p => p

/-- `Prefers u v`: where `x` reads as `u`, `pref(x)` reads as `v`. -/
inductive Alt.Prefers : Alt → Alt → Prop
  /-- A scalar becomes a default of rank 1. -/
  | scalar {u p} : u.defaults = [] → u.Writes p → Prefers u { u with defaults := [(1, p)] }
  /-- A default becomes a rank weaker. -/
  | weaker {u} : u.defaults ≠ [] →
      Prefers u { u with defaults := u.defaults.map fun d => (d.1 + 1, d.2) }
  /-- A container is reached member by member. A kind and a constraint stay as they are. -/
  | inside {u} : u.defaults = [] → (∀ p, ¬ u.Writes p) →
      Prefers u { u with parts := u.parts.map Part.prefers }

/-! ## The rules -/

/-- The rules of preference, where `S` holds of the claims already known. -/
inductive PreferenceRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  /-- `*x` alone is `x`, a default, or the parent type of `x`. A list in `x` is its own length. -/
  | pref {E f r g n x us vs} : S (.alts E [.clear .whole (.term f r g x)] us) →
      S (.alts E [.super (.clear .whole (.term f r g x))] vs) →
      PreferenceRule M S (.alts E [.term f r g (.pref n x)]
        ((us.filter (!·.lifted)).map (Alt.ranked n (.term f r g x)) ++ vs.map Alt.lift))
  /-- A parent type is read alternative by alternative. That of a default is its value's, so the
  parent type the default also stands for is left out. -/
  | parent {E p us vs} : S (.alts E [p] us) → vs.length = (us.filter (!·.lifted)).length →
      (∀ (i : Nat) u v, (us.filter (!·.lifted))[i]? = some u → vs[i]? = some v →
        Alt.Lifts M S E u v) → PreferenceRule M S (.alts E [.super p] vs)
  /-- `super(x)` is the parent type of `x`. -/
  | super {E f r g x ws} : S (.alts E [.super (.term f r g x)] ws) →
      PreferenceRule M S (.alts E [.term f r g (.call .super [x])] ws)
  /-- `pref(x)` of one scalar is `*x`. -/
  | lone {E f r g x u v p vs} : S (.alts E [.term f r g x] [u]) → u.Writes p → u.defaults = [] →
      u.Prefers v → S (.alts E [.super (.term f r g x)] vs) →
      PreferenceRule M S (.alts E [.term f r g (.call .pref [x])] (v :: vs.map Alt.lift))
  /-- `pref(x)` of anything else reaches each alternative of `x`. -/
  | each {E f r g x us vs} : S (.alts E [.term f r g x] us) →
      (∀ u, us = [u] → u.defaults = [] → ∀ p, ¬ u.Writes p) → Matched Alt.Prefers us vs →
      PreferenceRule M S (.alts E [.term f r g (.call .pref [x])] vs)

/-! ## What a place settles on -/

/-- `u` takes stronger defaults than `v`: more of them at the lowest rank where the two differ. -/
def Alt.Stronger (u v : Alt) : Prop :=
  ∃ r, v.count r < u.count r ∧ ∀ r', r' < r → u.count r' = v.count r'

/-- `bs` are some of `ws`, and none of them is stronger than another. -/
def Strongest (bs ws : List Alt) : Prop :=
  bs ≠ [] ∧ (∀ b, b ∈ bs → b ∈ ws) ∧ ∀ b, b ∈ bs → ∀ c, c ∈ bs → ¬ b.Stronger c

/-- `bs` are the alternatives the place settles among: every one left out is weaker than one of
them, or refuses every datum. -/
inductive Chosen (M : Setting) (S : Claim → Prop) : Env → List Part → List Alt → Prop
  /-- Of what the terms read as, the strongest. -/
  | strongest {E ps ws bs} : S (.alts E ps ws) → Strongest bs ws →
      (∀ w, w ∈ ws → w ∉ bs → (∀ b, b ∈ bs → ¬ b.Stronger w) →
        ∀ j, j.WellFormed M.host → S (.holds false E w.settled j)) → Chosen M S E ps bs

/-- `l` is one way to settle on `bs`. Defaults of one rank have to agree, so `l` joins one of `bs`
for each different choice of defaults among them. Of those with one choice it takes one, so two arms
that are no default are two ways to settle. -/
def Settlement (bs : List Alt) (l : Alt) : Prop :=
  ∃ cs : List Alt, (∀ c, c ∈ cs → c ∈ bs) ∧ cs.Pairwise (fun c d => c.defaults ≠ d.defaults) ∧
    (∀ b, b ∈ bs → ∃ c, c ∈ cs ∧ c.defaults = b.defaults) ∧ l = Alt.join cs

end Aontu
