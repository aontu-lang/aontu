import Aontu.Judgement

/-!
# Closed values

What `close` and `open` do. A seal is one more part beside the parts it closes: `within ps` asks
that a datum has no member that `ps` do not declare, and beneath a member the seal goes on, with
what `ps` declare there. So closing reaches every depth, and narrowing a declared member is free.

`close(v)` seals what `v` reads as, and `open(v)` lifts every seal and leaves a mark, `held`, where
a seal from above stops. With no argument they act on all that stands at their place, once that has
been read: see `Alt.settled`. A copy of a `type` is sealed by `Alt.cleared`, and how a seal passes to
the member at `k` is `Part.sealAt`. No rule here restates them.

Reference: docs/reference-language.md, "Closed values: `close` / `open`", and "Marks: `type` and
`hide`" on the instances of a type. Examples of theirs, read by the rules below:

- `close({x: 1}) & {y: 2}` admits nothing. The seal is within `{x: 1}`, which bars `y`, and a datum
  without `y` lacks a required key.
- `a: close({b: 1}) & {a?: number}` gives `{b: 1}`: the optional key is barred, so it is left out.
- `close({x: open({y: 1})}) & {x: {z: 2}}` admits `{x: {y: 1, z: 2}}`. The seal passes to `x` as
  within `open({y: 1})`, which reads with `held` and bars nothing.
-/

namespace Aontu

/-! ## What a seal bars -/

/-- A seal from above stops here: the value is held open by `open(v)`, or by a bare `open()` with no
bare `close()` beside it. -/
def Alt.Held (w : Alt) : Prop :=
  (.held ∈ w.parts ∨ ∃ p, p ∈ w.parts ∧ p.isBare .open_) ∧ ∀ p, p ∈ w.parts → ¬ p.isBare .close

/-- A seal within `w` bars a member at `k`: `w` is a map or a list that nothing holds open, declares
nothing at `k`, and is no list with a spread, which declares every element. The spread of a map
declares no key: it gives a shape to the keys that are there. -/
def Alt.Bars (w : Alt) (k : String) : Prop :=
  (w.HasMap ∨ w.HasList) ∧ ¬ w.Held ∧ ¬ w.Declares k ∧
    ∀ xs t whole, Part.list xs (some t) whole ∉ w.parts

/-! ## Sealing and opening -/

/-- `w`, sealed. What holds its own level open goes, and what holds a member open stays. -/
def Alt.sealed (w : Alt) : Alt :=
  let ps := w.settled.parts.filter fun
    | .held => false
    | p => !p.isBare .open_
  { w with parts := ps ++ [.within ps] }

/-- A part, open at every depth. An opened seal bars nothing and stays for the sake of the templates
within it: they keep the seal `close` gave them. -/
def Part.opened : Part → Part
  | .within ps => .within (.held :: (ps.filter (!·.isBare .close)).map (Part.inside .seals))
  | p => p.inside .seals

/-- `w`, open at every depth, and held open against a seal from above. -/
def Alt.opened (w : Alt) : Alt :=
  { w with parts := .held :: (w.settled.parts.filter (!·.isBare .close)).map Part.opened }

/-! ## A meet that contradicts itself -/

/-- `Operand v a`: `a` is one of the terms that the written meet `v` holds together. A meet in
parentheses among them gives its own. -/
inductive Val.Operand : Val → Val → Prop
  /-- A term is an operand of itself. -/
  | here {v} : Operand v v
  /-- What is met on the left is an operand. -/
  | left {a b v} : Operand a v → Operand (.meet a b) v
  /-- So is what is met on the right. -/
  | right {a b v} : Operand b v → Operand (.meet a b) v

/-- One written meet holds a bare `open()` and a `close`, with an argument or without. -/
def Val.SealClash (v : Val) : Prop :=
  v.Operand (.call .open_ []) ∧ ∃ as, v.Operand (.call .close as)

/-! ## The rules -/

/-- The rules of seals, where `S` holds of the claims already known. -/
inductive SealRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  -- How `close` and `open` read.
  /-- `close(v)` is `v`, sealed. A scalar has no members, and its seal bars nothing. -/
  | close {E f r g v w} : S (.alts E [.term f r g v] [w]) →
      SealRule M S (.alts E [.term f r g (.call .close [v])] [w.sealed])
  /-- A choice and a default take no seal: closed, they are as they were. -/
  | closeChoice {E f r g v ws} : S (.alts E [.term f r g v] ws) → ws.length ≠ 1 →
      SealRule M S (.alts E [.term f r g (.call .close [v])] ws)
  /-- `open(v)` is `v` with no seal, in each alternative and each default. -/
  | open_ {E f r g v ws} : S (.alts E [.term f r g v] ws) →
      SealRule M S (.alts E [.term f r g (.call .open_ [v])] (ws.map Alt.opened))
  /-- A bare `open()` and a `close` written in one meet conflict where they stand. -/
  | clash {E f r g a b} : (Val.meet a b).SealClash →
      SealRule M S (.alts E [.term f r g (.meet a b)] [])
  -- What a seal admits.
  /-- A seal admits a datum none of whose members it bars. -/
  | within {E ps w j} : S (.alts E ps [w]) → (∀ k x, j.Member k x → ¬ w.Bars k) →
      SealRule M S (.tries true E (.within ps) j)
  /-- It refuses a datum with a member it bars. -/
  | withinNot {E ps w k x j} : S (.alts E ps [w]) → j.Member k x → w.Bars k →
      SealRule M S (.tries false E (.within ps) j)
  /-- A seal that reaches a choice or a default asks nothing. -/
  | withinChoice {E ps ws j} : S (.alts E ps ws) → ws.length ≠ 1 →
      SealRule M S (.tries true E (.within ps) j)
  /-- What holds a value open asks nothing of a datum. -/
  | held {E j} : SealRule M S (.tries true E .held j)
  /-- Nor does a bare `close()` or `open()` by itself. -/
  | bare {E f r g h j} : h = .close ∨ h = .open_ →
      SealRule M S (.tries true E (.term f r g (.call h [])) j)
  -- What a seal leaves out of the output.
  /-- An optional key that a seal at the place bars is dropped, not refused. -/
  | barred {E w k ps u} : w.Declares k → ¬ w.Requires k → .within ps ∈ w.parts →
      S (.alts E ps [u]) → u.Bars k → SealRule M S (.leaves E w k .absent)

end Aontu
