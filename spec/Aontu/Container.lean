import Aontu.Judgement

/-!
# Maps and lists

How maps and lists read, and which data an alternative admits, members and all. Several maps at one
place are one map: a key is held to what each of them declares there, and to every spread. Lists
meet the same way, by position. A map is open, and so is a list a document writes, unless a seal or
a `whole` list says otherwise: a member nobody declares is held to the spreads alone.

Reference: docs/reference-language.md, "Maps", "Lists", "Optional keys `?`" and "Spreads `&:`"; and
"Marks: `type` and `hide`" on what holds no position. Examples of theirs, read by the rules below:

- `{x?: integer} & {x: integer}` requires `x`: one side that declares it is not optional.
- `{k?: nil}` admits a map without `k`, which is no required key, and refuses one with it, for the
  member at `k` is held to `nil`.
- In `w: { &: {p: integer}, &: {r: integer}, x: {p: 1, r: 5} }` the terms at `w.x` are its own map
  and both templates, so it needs a `p` and an `r` that are integers.
- `[1, hide(2), 3]` is `[1, 3]`: the marked item holds no position.
-/

namespace Aontu

/-- What a container asks of a datum itself, whatever its members. A map asks for a map. A list asks
for a list with an item at each of its positions, and with no more where it is its own length. -/
def Part.Shape : Part → Data → Prop
  | .map _ _, j => ∃ fs, j = .map fs
  | .list xs sp whole, j => ∃ ys, j = .list ys ∧ xs.length ≤ ys.length ∧
      (whole = true → sp = none → ys.length = xs.length)
  | _, _ => False

/-- The part is a map or a list. -/
def Part.IsContainer : Part → Prop
  | .map _ _ | .list _ _ _ => True
  | _ => False

/-- The items of `xs` at the positions `keep` picks, as parts, in the order written. -/
def Part.kept (f : String) (r : Place) (g : List (List Part)) (keep : Nat → Bool)
    (xs : List Val) : List Part :=
  (xs.zipIdx.filter (keep ·.2)).map (.term f r g ·.1)

/-- The rules of maps and lists, where `S` holds of the claims already known. -/
inductive ContainerRule (M : Setting) (S : Claim → Prop) : Claim → Prop
  -- How containers read.
  /-- A map reads as its fields and its spread, each a term written where the map is. -/
  | map {E f r g fs sp} : ContainerRule M S (.alts E [.term f r g (.map fs sp)]
      [.of (.map (fs.map fun x => (x.1, x.2.1, .term f r g x.2.2)) (sp.map (.term f r g)))])
  /-- A list reads as the items that hold a position, and its spread. An item that is marked or
  absent holds none; `vss i` is how the item at `i` reads, in the list as written. -/
  | list {E f r g xs sp whole} {keep : Nat → Bool} {vss : Nat → List Alt} :
      (∀ (i : Nat) x, xs[i]? = some x →
        S (.alts (⟨.of (.list (xs.map (.term f r g)) (sp.map (.term f r g)) whole), toString i⟩ ::
          E) [.term f r g x] (vss i))) →
      (∀ i, i < xs.length → (keep i = true ↔ ¬ LeftOut (vss i))) →
      ContainerRule M S (.alts E [.term f r g (.list xs sp whole)]
        [.of (.list (Part.kept f r g keep xs) (sp.map (.term f r g)) whole)])
  /-- A datum that is a map reads as the map that requires each of its members. -/
  | litMap {E f r g fs} : ContainerRule M S (.alts E [.term f r g (.lit (.map fs))]
      [.of (.map (fs.map fun x => (x.1, false, .term f r g (.lit x.2))) none)])
  /-- A datum that is a list reads as the list of its items. -/
  | litList {E f r g xs} : ContainerRule M S (.alts E [.term f r g (.lit (.list xs))]
      [.of (.list (xs.map fun x => .term f r g (.lit x)) none false)])
  -- What a container admits by itself.
  /-- A container admits a datum of its shape. -/
  | shape {E p j} : p.Shape j → ContainerRule M S (.tries true E p j)
  /-- It refuses any other. -/
  | shapeNot {E p j} : p.IsContainer → ¬ p.Shape j → ContainerRule M S (.tries false E p j)
  -- What an alternative admits.
  /-- An alternative admits a datum where each part does, the datum has every required key, and each
  of its members is admitted by all that stands at its key. A key whose value is marked or absent
  may be missing; `vss k` is how what is declared at a missing key `k` reads. -/
  | holds {E w j} {vss : String → List Alt} : (∀ p, p ∈ w.parts → S (.tries true E p j)) →
      (∀ k, w.Requires k → (∀ x, ¬ j.Member k x) →
        S (.alts (⟨w, k⟩ :: E) ((w.declared k).map (·.2)) (vss k))) →
      (∀ k, w.Requires k → (∀ x, ¬ j.Member k x) → LeftOut (vss k)) →
      (∀ k x, j.Member k x → S (.judges true (⟨w, k⟩ :: E) (M.standing E w k) x)) →
      ContainerRule M S (.holds true E w j)
  /-- An alternative refuses what one of its parts refuses. -/
  | part {E w p j} : p ∈ w.parts → S (.tries false E p j) → ContainerRule M S (.holds false E w j)
  /-- It refuses a datum that lacks a required key, unless the key may be missing. -/
  | missing {E w k j vs} : w.Requires k → (∀ x, ¬ j.Member k x) →
      S (.alts (⟨w, k⟩ :: E) ((w.declared k).map (·.2)) vs) → ¬ LeftOut vs →
      ContainerRule M S (.holds false E w j)
  /-- It refuses a datum with a member that what stands at its key refuses. -/
  | member {E w k x j} : j.Member k x → S (.judges false (⟨w, k⟩ :: E) (M.standing E w k) x) →
      ContainerRule M S (.holds false E w j)

end Aontu
