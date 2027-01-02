import Aontu.Call

/-!
# Trials

The constraints that try terms on a datum and count or choose by the outcome: `must`, `nof`, `when`,
`contains` and `rest`, and `len`, which counts and tries nothing. Each speaks of the whole value, so
every member it reads is there. Where a trial, or the count a call names, is undecided, so is the
constraint.

A trial's argument that holds a conflict at any depth reads as `nil`, though a value might lack the
member it stands at: `when({b?: 1 & 2}, t)` never applies `t`. No rule here restates that.

Reference: docs/reference-language.md, "`len` semantics" and "Band B: `must`" to "Band B: `rest`".
Examples of theirs, read by the rules below:

- `must({a: 1}, "m") & {}` is refused, for the value lacks a member the term requires.
- `nof(1, {x: number}, {y: string})` admits `{x: 1}`, and `nof(1, {x?: number}, {y?: string})`
  refuses it, for there two terms admit it.
- `rest(nil, {keys: "x"}, {if: {k: 1}, keys: "y"})` refuses `{x: 1, k: 1, y: 2}` at `k`.
-/

namespace Aontu

-- Lean refuses the judgement built on these rules where a rule binds a parameter of a premise.
set_option inductive.autoPromoteIndices false

/-- The claim that the term `p`, tried on `j`, admits it, or refuses it. The term is read beside
`j`, so a path in it reads the fields of `j`: `must({end: min(.start)}, "m")`. -/
def Tried (E : Env) (p : Part) (j : Data) (b : Bool) : Claim :=
  .judges b E [p, .term "" [] [] (.lit j)] j

/-! ## Counts -/

/-- `any`, or a constraint that tries terms: no count is held to one. -/
def Part.Uncountable : Part → Prop
  | .term _ _ _ .any        => True
  | .term _ _ _ (.call f _) => f ∈ [.must, .nof, .when, .contains, .rest]
  | _                       => False

/-- `Counts M S E p n b`: the count `n` is one that the argument `p` admits, or is not. -/
inductive Counts (M : Setting) (S : Claim → Prop) : Env → Part → Nat → Bool → Prop
  /-- An integer is the count itself, and no other value is a count. -/
  | value {E p} {n : Nat} {d b} : Comes M S E p (.value d) →
      (b = true ↔ d = .num ⟨.integer, n⟩) → Counts M S E p n b
  /-- A constraint is held to the count, an integer. -/
  | constraint {E p} {n : Nat} {g ws b} : Comes M S E p g → g ∈ [.constraint, .waits] →
      S (.alts E [p] ws) → (∀ w, w ∈ ws → ∀ q, q ∈ w.parts → ¬ q.Uncountable) →
      S (.judges b E [p] (.num ⟨.integer, n⟩)) → Counts M S E p n b
  /-- An argument that is no constraint on numbers admits no count. -/
  | uncountable {E p} {n : Nat} {g ws w q} : Comes M S E p g → g ∈ [.constraint, .waits] →
      S (.alts E [p] ws) → w ∈ ws → q ∈ w.parts → q.Uncountable → Counts M S E p n false
  /-- Nor does a choice still to make, or what is broken. -/
  | unmade {E p} {n : Nat} {g} : Comes M S E p g → g ∈ [.choice, .broken] → Counts M S E p n false

/-! ## Covers -/

/-- What the trial schema at the key `s` of a cover is tried on, where `rest` holds `j`: `if` on the
whole value, `keys` on the key of each member, `members` on each member. -/
inductive Cover.Reads (j : Data) : String → Data → Prop
  /-- `if` reads the value. -/
  | whole : Reads j "if" j
  /-- `keys` reads a key, a list's being its position in decimal. -/
  | key {k x} : j.Member k x → Reads j "keys" (.str k)
  /-- `members` reads a member. -/
  | member {k x} : j.Member k x → Reads j "members" x

/-- The cover `w` evaluates the member `x` of `j` at `k`, where `h` is how its trials come out. It
applies where its `if` admits the value or is not written, and evaluates what its `keys` or its
`members` admits. -/
def Cover.Evaluates (w : Alt) (h : String → Data → Bool) (j : Data) (k : String)
    (x : Data) : Prop :=
  (w.Declares "if" → h "if" j = true) ∧
    (w.Declares "keys" ∧ h "keys" (.str k) = true ∨ w.Declares "members" ∧ h "members" x = true)

/-! ## The rules -/

/-- The rules of trials. -/
inductive TrialRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  /-- `len(n)` holds the size of the value to `n`. -/
  | len {E f r g n j k b} : j.Size M.host k → Counts M S E (.term f r g n) k b →
      TrialRule M S (.tries b E (.term f r g (.call .len [n])) j)
  /-- It refuses a value that has no size. -/
  | lenNone {E f r g n j} : (∀ k, ¬ j.Size M.host k) →
      TrialRule M S (.tries false E (.term f r g (.call .len [n])) j)
  /-- `must(c, m)` admits what `c` admits. The message `m` decides nothing. -/
  | must {E f r g c m j b} : S (Tried E (.term f r g c) j b) →
      TrialRule M S (.tries b E (.term f r g (.call .must [c, m])) j)
  /-- `nof(n, c, …)` holds to `n` the number of the terms that admit the value, a term written twice
  counting twice. `h` is how each comes out. -/
  | nof {E f r g n cs j b} {h : Nat → Bool} :
      (∀ (i : Nat) c, cs[i]? = some c → S (Tried E (.term f r g c) j (h i))) →
      Counts M S E (.term f r g n) ((List.range cs.length).countP h) b →
      TrialRule M S (.tries b E (.term f r g (.call .nof (n :: cs))) j)
  /-- Where `c` admits the value, `when(c, t, e)` holds it to `t`, and `e` is not asked. -/
  | whenThen {E f r g c t es j b} : S (Tried E (.term f r g c) j true) →
      S (Tried E (.term f r g t) j b) →
      TrialRule M S (.tries b E (.term f r g (.call .when (c :: t :: es))) j)
  /-- Where `c` refuses it, `when(c, t, e)` holds it to `e`. -/
  | whenElse {E f r g c t e j b} : S (Tried E (.term f r g c) j false) →
      S (Tried E (.term f r g e) j b) →
      TrialRule M S (.tries b E (.term f r g (.call .when [c, t, e])) j)
  /-- With no `e` written, a value that `c` refuses passes. -/
  | whenPass {E f r g c t j} : S (Tried E (.term f r g c) j false) →
      TrialRule M S (.tries true E (.term f r g (.call .when [c, t])) j)
  /-- `contains(c, n)` holds to `n` the number of members that `c` admits, each tried alone. -/
  | contains {E f r g c n j xs b} {h : Data → Bool} : j.Bag xs →
      (∀ x, x ∈ xs → S (Tried E (.term f r g c) x (h x))) →
      Counts M S E (.term f r g n) (xs.countP h) b →
      TrialRule M S (.tries b E (.term f r g (.call .contains [c, n])) j)
  /-- With no `n` written, at least one member has to be admitted. -/
  | containsOne {E f r g c j xs b} {h : Data → Bool} : j.Bag xs →
      (∀ x, x ∈ xs → S (Tried E (.term f r g c) x (h x))) → (b = true ↔ 1 ≤ xs.countP h) →
      TrialRule M S (.tries b E (.term f r g (.call .contains [c])) j)
  /-- A scalar has no members, and is refused. -/
  | containsNone {E f r g as j} : (∀ xs, ¬ j.Bag xs) →
      TrialRule M S (.tries false E (.term f r g (.call .contains as)) j)
  /-- `rest(t, c, …)` holds to `t` each member that no cover evaluates. `w i` is what the cover at
  `i` reads as, `h i` how its trials come out, and `e` how those of `t` do. A scalar has no members,
  so it passes. -/
  | rest {E f r g t cs j b} {w : Nat → Alt} {h : Nat → String → Data → Bool} {e : Data → Bool} :
      (∀ (i : Nat) c, cs[i]? = some c → S (.alts E [.term f r g c] [w i])) →
      (∀ (i : Nat) s o p d, i < cs.length → (o, p) ∈ (w i).declared s → Cover.Reads j s d →
        S (Tried E p d (h i s d))) →
      (∀ k x, j.Member k x → S (Tried E (.term f r g t) x (e x))) →
      (b = true ↔ ∀ k x, j.Member k x →
        e x = true ∨ ∃ i, i < cs.length ∧ Cover.Evaluates (w i) (h i) j k x) →
      TrialRule M S (.tries b E (.term f r g (.call .rest (t :: cs))) j)

end Aontu
