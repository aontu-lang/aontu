import Aontu.Judgement

/-!
# Conjunction and disjunction

How the terms at a place read together, and what they admit. `&` holds its terms together, `|`
offers a choice, and the terms at one place are met however they came there. A place admits a datum
where one of the alternatives its terms read as admits it, and refuses it where every one does.

Reference: docs/reference-language.md, "The value lattice", "Unification rules", "Conjunction `&`",
"Disjunction `|`", and "Optional keys `?`" on a written `nil`. Examples of theirs, read by the rules
below:

- `b: 2` beside `b: string|number` reads as `2` with `string`, and `2` with `number`. No datum is
  admitted by the first, and only `2` by the second.
- In `add("x", 1)|"x"` the first arm reads as no alternative, so the choice is `"x"` alone. By
  itself `add("x", 1)` refuses every datum.
- `1|1.0` keeps two alternatives, and `(1|1.0) & 1.0` admits the float: `1 & 1.0` admits nothing.
-/

namespace Aontu

/-- The rules of conjunction and disjunction, where `S` holds of the claims already known. -/
inductive ConjunctionRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  -- How terms read.
  /-- Where nothing is written, every datum is admitted. -/
  | none {E} : ConjunctionRule M S (.alts E [] [Alt.unit])
  /-- Terms at one place are met: each alternative of one goes with each of the rest. -/
  | more {E p q ps us ws} : S (.alts E [p] us) → S (.alts E (q :: ps) ws) →
      ConjunctionRule M S (.alts E (p :: q :: ps) (Alt.meets us ws))
  /-- The order of the terms at a place decides nothing. -/
  | order {E ps qs ws} : ps.Perm qs → S (.alts E ps ws) → ConjunctionRule M S (.alts E qs ws)
  /-- `a & b` is `a` and `b` at one place, unless it holds a bare `open()` beside a `close`. -/
  | meet {E f r g a b ws} : ¬ (Val.meet a b).SealClash →
      S (.alts E [.term f r g a, .term f r g b] ws) →
      ConjunctionRule M S (.alts E [.term f r g (.meet a b)] ws)
  /-- `a | b` offers the alternatives of each arm. An arm that reads as none drops out, and a list
  in an arm is its own length. -/
  | or {E f r g arms} {uss : List (List Alt)} : uss.length = arms.length →
      (∀ (i : Nat) n a us, arms[i]? = some (n, a) → uss[i]? = some us →
        S (.alts E [.clear .whole (.term f r g a)] us)) →
      ConjunctionRule M S (.alts E [.term f r g (.or arms)] (Alt.arms f r g arms uss))
  /-- A part that reads as itself is one alternative. -/
  | plain {E p} : p.Plain → ConjunctionRule M S (.alts E [p] [.of p])
  /-- A cleared part reads as the part does, each alternative cleared. -/
  | clear {E c p ws} : S (.alts E [p] ws) →
      ConjunctionRule M S (.alts E [.clear c p] (ws.map (Alt.cleared c)))
  -- What terms admit.
  /-- A place admits what one of its alternatives admits, whatever the ranks. -/
  | admits {E ps ws w j} : S (.alts E ps ws) → w ∈ ws → S (.holds true E w.settled j) →
      ConjunctionRule M S (.judges true E ps j)
  /-- A place refuses what all of its alternatives refuse. With none, it refuses every datum. -/
  | refuses {E ps ws j} : S (.alts E ps ws) → (∀ w, w ∈ ws → S (.holds false E w.settled j)) →
      ConjunctionRule M S (.judges false E ps j)
  -- What one part admits.
  /-- `any` admits every datum. -/
  | any {E f r g j} : ConjunctionRule M S (.tries true E (.term f r g .any) j)
  /-- A written `nil` admits none. -/
  | nil {E f r g j} : ConjunctionRule M S (.tries false E (.term f r g .nil) j)
  /-- What `maybe` makes of a path that names nothing asks nothing of a datum. -/
  | absent {E j} : ConjunctionRule M S (.tries true E .absent j)
  /-- A literal is an atom. -/
  | lit {E f r g d} : ConjunctionRule M S (.settles E (.term f r g (.lit d)) (.is d))
  /-- So is a kind. The chapter on calls says which calls are. -/
  | kind {E f r g k} : ConjunctionRule M S (.settles E (.term f r g (.kind k)) (.kind k))
  /-- An atom admits the data it holds of. -/
  | atom {E p a j} : S (.settles E p a) → a.Holds M.host j →
      ConjunctionRule M S (.tries true E p j)
  /-- An atom refuses every other datum. -/
  | atomNot {E p a j} : S (.settles E p a) → ¬ a.Holds M.host j →
      ConjunctionRule M S (.tries false E p j)

end Aontu
