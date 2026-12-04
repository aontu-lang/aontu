import Oracle.Base

/-! The oracle's cases for the one preferred arm a disjunction is left with. -/

open Aontu
open Case

/-- Ruling 115: where a meet or a dead arm leaves a disjunction its one
preferred arm, the arm stands at its rank with no parent type, as
ruling 89 reads an arm, so the meet admits nothing one of its sides
refuses. A default beside a kind, met with another kind on either side,
with a wider kind and with a bound, each of which a parent type would
pass; three arms, two of them dead; a conflict and a written `nil` as
the dead arm; two ranks of one value; a map; and two bounds. Each
against no data, the default, a value the parent type would admit and
one it wouldn't. Beside them the arm with its alternative alive, a lone
default, which keeps its parent type, a meet with a choice, and a meet
with the default's own value, which leaves the arm nothing wider. -/
def armAloneCases : List (Decls × Val × Data) :=
  let x (v : Val) : Val := m [("p", v)]
  let d (y : Data) : Data := dm [("p", y)]
  let half : Data := .num (.float (.dyadic 3 (-1)))
  let floor (n : ℤ) (h : IntegerLeaf n := by decide) : Val := .min (.num (.integer ⟨n, h⟩))
  let left : Val := .or [(1, int 1), (0, .string)]
  let meet : Val := .meet left .integer
  let three : Val := .meet (.or [(1, int 1), (0, .string), (0, .boolean)]) .integer
  let mapArm : Val := .meet (.or [(1, m [("a", int 1)]), (0, .string)]) .mapKind
  let bounds : Val :=
    .meet (.meet (.or [(1, int 5), (0, .string)]) (floor 3)) (.max (.num (.integer ⟨9, by decide⟩)))
  [([], x meet, dm []), ([], x meet, d (j 1)), ([], x meet, d (j 2)), ([], x meet, d (.str "s")),
    ([], x (.meet .integer left), d (j 1)), ([], x (.meet .integer left), d (j 2)),
    ([], x (.meet left .number), d (j 2)), ([], x (.meet left .number), d half),
    ([], x (.meet left (floor 0)), d (j 1)), ([], x (.meet left (floor 0)), d (j 2)),
    ([], x three, d (j 1)), ([], x three, d (j 2)),
    ([], x (.or [(1, int 1), (0, .meet (int 1) (int 2))]), d (j 1)),
    ([], x (.or [(1, int 1), (0, .meet (int 1) (int 2))]), d (j 2)),
    ([], x (.or [(1, int 1), (0, Val.void)]), d (j 1)), ([], x (.or [(1, int 1), (0, Val.void)]), d (j 2)),
    ([], x (.or [(1, int 1), (2, int 1)]), dm []), ([], x (.or [(1, int 1), (2, int 1)]), d (j 2)),
    ([], x mapArm, d (dm [("a", j 1)])), ([], x mapArm, d (dm [("a", j 2)])),
    ([], x bounds, d (j 5)), ([], x bounds, d (j 3)),
    ([], x left, d (j 2)), ([], x left, d (.str "s")),
    ([], x (.pref 1 (int 1)), d (j 2)),
    ([], x (.meet left (.or [(0, .integer), (0, .boolean)])), d (j 1)),
    ([], x (.meet left (.or [(0, .integer), (0, .boolean)])), d (j 2)),
    ([], x (.meet left (int 1)), d (j 1)), ([], x (.meet left (int 1)), d (j 2))]

set_option maxRecDepth 8192 in
theorem armAloneCases_checkable : ∀ c ∈ armAloneCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem arm_alone_verdict_exact : ∀ c ∈ armAloneCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (armAloneCases_checkable c hc).1 (armAloneCases_checkable c hc).2 v

/-- #983: an arm the ranked meet leaves alone stands at its own place, so
a path in a default reads what a default of another rank supplies. Two
ranks in either order and written either way round; three ranks; a path
in each; a path from a member's own map; the meet one level down, in a
list and as an arm of a disjunction; and two defaults of one rank beside
one of another. -/
def rankedPathCases : List (Decls × Val × Data) :=
  let x (v : Val) : Val := m [("x", v)]
  let ab : Val := m [("a", int 1), ("b", rel 1 ["d"])]
  let d2 : Val := m [("d", int 2)]
  let hi : Val := .meet (.pref 2 ab) (.pref 1 d2)
  [([], x hi, dm []),
    ([], x (.meet (.pref 1 ab) (.pref 2 d2)), dm []),
    ([], x (.meet (.pref 1 d2) (.pref 2 ab)), dm []),
    ([], x (.meet (.pref 2 d2) (.pref 1 ab)), dm []),
    ([], x (.meet (.meet (.pref 3 ab) (.pref 2 d2)) (.pref 1 (m [("e", int 3)]))), dm []),
    ([], x (.meet (.pref 2 (m [("a", rel 1 ["d"])])) (.pref 1 (m [("d", rel 1 ["e"]), ("e", int 3)]))), dm []),
    ([], x (.meet (.pref 2 (m [("a", m [("b", rel 2 ["d"])])])) (.pref 1 d2)), dm []),
    ([], m [("y", x hi)], dm []),
    ([], x (lst [hi]), dm []),
    ([], x (.or [(0, hi), (0, .string)]), dm []),
    ([], x (.meet hi (.pref 1 (m [("f", int 4)]))), dm [])]

set_option maxRecDepth 8192 in
theorem rankedPathCases_checkable : ∀ c ∈ rankedPathCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem ranked_path_verdict_exact : ∀ c ∈ rankedPathCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (rankedPathCases_checkable c hc).1 (rankedPathCases_checkable c hc).2 v
