import Conformance.Stand

/-!
# What a row claims

The statements that shared rows make of the specification, one for each kind of answer a row can
give. `ts/scripts/conformance.cjs` writes them from the rows; nothing else here is trusted.

| Row | Statement |
|---|---|
| `gen`, `gens` with the value `e` | `Outputs H D e` |
| `err`, `errc` | `Fails H D` |
| `verdict` with one answer `v` | `Vet H m D j v` |
| `verdict` with a list that leaves out `valid` | `Rejects H m D j` |
-/

namespace Aontu

/-- A whole number with no point. -/
abbrev int (q : Rat) : Data := .num ⟨.integer, q⟩
/-- A number of the leaf float. -/
abbrev float (q : Rat) : Data := .num ⟨.float, q⟩
/-- `0d` and digits. -/
abbrev big (q : Rat) : Data := .num ⟨.biginteger, q⟩
/-- `0d` with a point or an exponent. -/
abbrev dec (q : Rat) : Data := .num ⟨.bigdecimal, q⟩

/-- `d` is written out as the JSON `e`: numbers by value, whatever their leaves, and an address or a
value of a scalar type as its text. -/
inductive Data.Shown : Data → Data → Prop
  | num {x y} : x.val = y.val → Shown (.num x) (.num y)
  | str {s} : Shown (.str s) (.str s)
  | bool {b} : Shown (.bool b) (.bool b)
  | null : Shown .null .null
  | addr {a} : Shown (.addr a) (.str a.text)
  | typed {t s} : Shown (.typed t s) (.str s)
  | noFields : Shown (.map []) (.map [])
  | field {k x y fs gs} : Shown x y → Shown (.map fs) (.map gs) →
      Shown (.map ((k, x) :: fs)) (.map ((k, y) :: gs))
  | noItems : Shown (.list []) (.list [])
  | item {x y xs ys} : Shown x y → Shown (.list xs) (.list ys) → Shown (.list (x :: xs)) (.list (y :: ys))

/-- The document outputs what is written out as `e`. -/
def Outputs (H : Host) (D : Doc) (e : Data) : Prop := ∃ d, Output H D d ∧ d.Shown e

/-- The document outputs nothing: it is an error, or not complete. -/
def Fails (H : Host) (D : Doc) : Prop := ∀ d, ¬ Output H D d

/-- The data does not pass, whichever of the other verdicts is given. -/
def Rejects (H : Host) (m : Mode) (D : Doc) (j : Data) : Prop := ¬ Vet H m D j .valid

/-- `vet` with `partial`. -/
abbrev Mode.partly : Mode := { lenient := true }
/-- `vet` with `noFill`. -/
abbrev Mode.unfilled : Mode := { fill := false }

/-! ## What is enough for each -/

variable {H : Host} {ds : List (String × Val)} {v : Val} {j : Data} {m : Mode}

theorem outputs {e} (p : Plainly ds v) (u : (one H ds v).Usable) (d : Data)
    (g : (one H ds v).Generates d) (s : d.Shown e) : Outputs H (doc ds v) e :=
  ⟨d, ⟨_, (linked_iff p.quiet).2 rfl, u, graphHolds p.quiet, g⟩, s⟩

theorem fails (p : Plainly ds v)
    (h : ¬ (one H ds v).Usable ∨ ∀ d, ¬ (one H ds v).Generates d) : Fails H (doc ds v) := by
  rintro d ⟨M, l, u, _, g⟩
  cases (linked_iff p.quiet).1 l
  exact h.elim (· u) (· d g)

theorem vet_valid (p : Plainly ds v) (u : (one H ds v).Usable) (u' : (one H ds v j).Usable)
    (n : ∀ w, Means (one H ds v j) (.alts [] (one H ds v j).root [w]) →
      ¬ (one H ds v j).Nils [] w.settled)
    (c : m.Complete (one H ds v) (one H ds v j) j) : Vet H m (doc ds v) j .valid :=
  .valid ((linked_iff p.quiet).2 rfl) ((linked_iff p.quiet).2 rfl) u
    (by rintro (h | ⟨w, a, b⟩ | ⟨_, h⟩)
        · exact h u'
        · exact n w a b
        · exact h (graphHolds p.quiet)) c

/-- With no name declared, and in the words the search reads: `x` is what the schema alone does not
refuse, `y` what it does not beside the data, and `z` what the two come to. -/
theorem vet_valid_root (p : Plainly [] v) (x y : Data) {z : Data}
    (s : StandsBy (one H [] v) [] (one H [] v).root x)
    (t : StandsBy (one H [] v j) [] (one H [] v j).root y)
    (n : ∀ w, When (Means (one H [] v j) (.alts [] (one H [] v j).root [w]))
      (¬ (one H [] v j).Nils [] w.settled))
    (g : m.lenient = true ∨ Means (one H [] v j) (.gives [] (one H [] v j).root (.value z)))
    (f : m.fill = true ∨ m.lenient = true ∨ Means (one H [] v) (.judges true [] (one H [] v).root j)) :
    Vet H m (doc [] v) j .valid :=
  vet_valid p (usable_root p x s) (usable_root p y t) n
    (by rcases g with g | g
        · exact .inl g
        · rcases f with f | f | f
          · exact .inr ⟨⟨z, g⟩, .inl f⟩
          · exact .inl f
          · exact .inr ⟨⟨z, g⟩, .inr f⟩)

theorem vet_error (p : Plainly ds v) (u : ¬ (one H ds v).Usable) : Vet H m (doc ds v) j .error :=
  .error ((linked_iff p.quiet).2 rfl) u

theorem vet_invalid (p : Plainly ds v) (u : (one H ds v).Usable) (r : (one H ds v j).Refuses) :
    Vet H m (doc ds v) j .invalid :=
  .invalid ((linked_iff p.quiet).2 rfl) ((linked_iff p.quiet).2 rfl) u r

theorem rejects (p : Plainly ds v) (h : (one H ds v j).Refuses ∨ ¬ (one H ds v).Usable ∨
    ¬ m.Complete (one H ds v) (one H ds v j) j) : Rejects H m (doc ds v) j := by
  intro t
  cases t with | valid a b c d e =>
  cases (linked_iff p.quiet).1 a
  cases (linked_iff (M := one H ds v j) p.quiet).1 b
  exact h.elim d (·.elim (· c) (· e))

/-- What is broken at the root cannot be used. -/
theorem unusable {data} (h : Broken (one H ds v data) [] (one H ds v data).root) :
    ¬ (one H ds v data).Usable := fun u => u.whole _ _ .root h

theorem refuses {M : Setting} (h : Broken M [] M.root) : M.Refuses := .inl fun u => u.whole _ _ .root h

end Aontu
