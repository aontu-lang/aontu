import Aontu.Document

/-!
# The verdict

What `vet` says of data held to a schema. The schema is read alone and beside the data, which stands
at the root as one more term there. What is wrong with the schema alone is never the data's fault.

Reference: docs/reference-api.md, "`aontu vet`": the verdicts, `--partial`, `--no-fill`, and when a
relation's graph is judged; docs/reference-language.md, "Emptiness", and "Optional keys `?`" on a
written `nil`. How a number in the data reads, with `--exact-numbers` or without, is
`NumText.Reads`. Findings, exit codes, `--closed`, `--at` and coverage are left to the reference.
Examples of theirs, read by the rules below:

- Against `x: integer`, `{"x": 2}` is `valid`, `{"x": "a"}` is `invalid`, and `{}` is `incomplete`,
  or `valid` under `--partial`.
- Against `x: 3`, `{}` is `valid`, and `incomplete` under `--no-fill`.
- `x: 1 & 2` is an `error` whatever the data, and `x: nil` makes any data `invalid`.
-/

namespace Aontu

/-- What `vet` answers. -/
inductive Verdict
  /-- The data holds, and is complete. -/
  | valid
  /-- The data does not hold, and no more data can mend it. -/
  | invalid
  /-- Nothing is contradicted, but not all is there. -/
  | incomplete
  /-- The schema cannot be used. -/
  | error

/-- How `vet` is asked. Without `fill`, which `--no-fill` takes away, the data has to be an instance
as written. With `lenient`, which is `--partial`, it need not be complete. -/
structure Mode where
  fill : Bool := true
  lenient : Bool := false

/-- The data contradicts the schema, where `M` is the two together: it leaves them unusable, or
something required is `nil`, or they generate a value whose graph is not as declared. -/
def Setting.Refuses (M : Setting) : Prop :=
  ¬ M.Usable ∨ (∃ w, Means M (.alts [] M.root [w]) ∧ M.Nils [] w.settled) ∨
    (∃ d, M.Generates d) ∧ ¬ M.GraphHolds

/-- The data `j` is as complete as the mode asks, where `M` is the schema alone and `M'` the two
together: they generate a value and, with no filling, the schema admits `j` as it is. -/
def Mode.Complete (m : Mode) (M M' : Setting) (j : Data) : Prop :=
  m.lenient = true ∨ (∃ d, M'.Generates d) ∧ (m.fill = true ∨ M.Admits j)

/-- `Vet H m D j v`: `v` is the verdict on the data `j` against the schema `D`. -/
inductive Vet (H : Host) (m : Mode) (D : Doc) (j : Data) : Verdict → Prop
  /-- The schema cannot be used, whatever the data. -/
  | error {M} : Linked { host := H, doc := D } M → ¬ M.Usable → Vet H m D j .error
  /-- The schema can be used, and the data contradicts it. -/
  | invalid {M M'} : Linked { host := H, doc := D } M →
      Linked { host := H, doc := D, data := some j } M' → M.Usable → M'.Refuses →
      Vet H m D j .invalid
  /-- The data contradicts nothing, and is complete. -/
  | valid {M M'} : Linked { host := H, doc := D } M →
      Linked { host := H, doc := D, data := some j } M' → M.Usable → ¬ M'.Refuses →
      m.Complete M M' j → Vet H m D j .valid
  /-- The data contradicts nothing, and is not complete. -/
  | incomplete {M M'} : Linked { host := H, doc := D } M →
      Linked { host := H, doc := D, data := some j } M' → M.Usable → ¬ M'.Refuses →
      ¬ m.Complete M M' j → Vet H m D j .incomplete

/-- The constraints whose emptiness the reference leaves undecided: a pattern, a format, a grammar and
the trials. -/
def Fn.Opaque (f : Fn) : Prop :=
  f ∈ [.re, .format, .parse, .must, .nof, .when, .contains, .rest]

/-- What an implementation may answer. That nothing meets some constraints is stated here over every
datum. The reference asks no one to find it out where one of these takes part and no value stands to
try it on, and there a verdict that needs no contradiction stands for `error` and `invalid` too. -/
inductive Vet.Permitted (H : Host) (m : Mode) (D : Doc) (j : Data) : Verdict → Prop
  /-- The verdict itself. -/
  | exact {v} : Vet H m D j v → Permitted H m D j v
  /-- A weaker one, where such a place is dead: in the schema alone, or beside the data. -/
  | undecided {o v M E ps ws w f r g h as} : Vet H m D j v →
      (o, v) ∈ [(none, .error), (some j, .invalid)] →
      Linked { host := H, doc := D, data := o } M → M.Writes E ps → Means M (.alts E ps ws) →
      w ∈ ws → .term f r g (.call h as) ∈ w.parts → h.Opaque → (∀ d, ¬ w.HasLit d) →
      Dead M E w.settled → Permitted H m D j (if m.lenient then .valid else .incomplete)

end Aontu
