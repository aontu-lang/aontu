import Oracle.Base

/-! The oracle's cases for a list that reaches an arm, a pattern or a condition another way. -/

open Aontu
open Case

/-- Ruling 114, in an arm of a disjunction: a list that stands as an arm
is its own length however it got there, as one written there is. A
name, a path to a hidden member, `open()`, `copy()`, and a name met
with the kind `list`, each against a longer list, which the arm
refuses, and one of its length; a name in a member of a map and in an
element of a list; a name of two elements against three and two; a
name whose list has a spread, which is any length still; and the name
outside an arm, an open list as it was. -/
def ownLengthArmCases : List (Decls × Val × Data) :=
  let P : Decls := [("P", .list [.integer] none false)]
  let P2 : Decls := [("P", .list [.integer, .integer] none false)]
  let PS : Decls := [("P", .list [] (some .integer) false)]
  let nm : Val := .alias "P"
  let opened : Val := .ride .opened (lst [.integer]) []
  let copied : Val := .call .copy [lst [.integer]]
  let hidden : Val := .ride .hide (.list [.integer] none false) []
  let arm (a : Val) : Val := m [("x", .or [(0, a), (0, .string)])]
  let parm : Val := m [("p", hidden), ("x", .or [(0, p ["p"]), (0, .string)])]
  let x (d : Data) : Data := dm [("x", d)]
  let d1 : Data := .list [j 1]
  let d12 : Data := .list [j 1, j 2]
  [(P, arm nm, x d12), (P, arm nm, x d1), (P, arm nm, x (.str "s")),
    ([], parm, x d12), ([], parm, x d1),
    ([], arm opened, x d12), ([], arm opened, x d1),
    ([], arm copied, x d12), ([], arm copied, x d1),
    (P, arm (.meet nm .listKind), x d12), (P, arm (.meet nm .listKind), x d1),
    (P, arm (m [("a", nm)]), x (dm [("a", d12)])), (P, arm (m [("a", nm)]), x (dm [("a", d1)])),
    (P, arm (lst [nm]), x (.list [d12])), (P, arm (lst [nm]), x (.list [d1])),
    (P2, arm nm, x (.list [j 1, j 2, j 3])), (P2, arm nm, x d12),
    (PS, arm nm, x d12), (PS, arm nm, x d1),
    (P, m [("x", nm)], x d12)]

set_option maxRecDepth 8192 in
theorem ownLengthArmCases_checkable : ∀ c ∈ ownLengthArmCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem own_length_arm_verdict_exact : ∀ c ∈ ownLengthArmCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (ownLengthArmCases_checkable c hc).1 (ownLengthArmCases_checkable c hc).2 v

/-- Ruling 114, in a pattern of `match` and the condition of `filter`:
the same list by the same ways, a name, a path, `open()`, `copy()` and
a name met with `list`, and in `filter` a literal met with `list`,
which both ports read open before; a name in a member of a map; a name
of two elements; and a name whose list has a spread. The list under
`open()` and `copy()` is written sealed, as the reader reads a literal
in a pattern. Each document comes with the data both engines generate
and with the data an open list would give. -/
def ownLengthPatternCases : List (Decls × Val × Data) :=
  let P : Decls := [("P", .list [.integer] none false)]
  let P2 : Decls := [("P", .list [.integer, .integer] none false)]
  let PS : Decls := [("P", .list [] (some .integer) false)]
  let sl (xs : List Val) : Val := .list xs none true
  let nm : Val := .alias "P"
  let opened : Val := .ride .opened (sl [.integer]) []
  let copied : Val := .call .copy [sl [.integer]]
  let hidden : Val := .ride .hide (.list [.integer] none false) []
  let hit : Val := str "hit"
  let miss : Val := str "miss"
  let l1 : Val := lst [int 1]
  let l12 : Val := lst [int 1, int 2]
  let lists : Val := lst [l1, l12]
  let maps : Val := lst [m [("a", l1)], m [("a", l12)]]
  let mt (s pat : Val) : Val := m [("x", .select s [(pat, hit)] (some miss))]
  let pmt (s : Val) : Val := m [("p", hidden), ("x", .select s [(p ["p"], hit)] (some miss))]
  let fl (s c : Val) : Val := m [("x", .filter s c)]
  let pfl : Val := m [("p", hidden), ("x", .filter lists (p ["p"]))]
  let x (d : Data) : Data := dm [("x", d)]
  let h : Data := x (.str "hit")
  let ms : Data := x (.str "miss")
  let d1 : Data := .list [j 1]
  let d12 : Data := .list [j 1, j 2]
  let short : Data := x (.list [d1])
  let both : Data := x (.list [d1, d12])
  [(P, mt l12 nm, ms), (P, mt l12 nm, h), (P, mt l1 nm, h),
    ([], pmt l12, ms), ([], pmt l12, h),
    ([], mt l12 opened, ms), ([], mt l12 opened, h),
    ([], mt l12 copied, ms), ([], mt l12 copied, h),
    (P, mt l12 (.meet nm .listKind), ms), (P, mt l12 (.meet nm .listKind), h),
    (P, mt (m [("a", l12)]) (m [("a", nm)]), ms), (P, mt (m [("a", l12)]) (m [("a", nm)]), h),
    (P2, mt l12 nm, h), (P2, mt l1 nm, ms),
    (PS, mt l12 nm, h),
    (P, fl lists nm, short), (P, fl lists nm, both),
    ([], pfl, short), ([], pfl, both),
    ([], fl lists opened, short), ([], fl lists opened, both),
    ([], fl lists copied, short), ([], fl lists copied, both),
    (P, fl lists (.meet nm .listKind), short), (P, fl lists (.meet nm .listKind), both),
    ([], fl lists (.meet (sl [.integer]) .listKind), short),
    ([], fl lists (.meet (sl [.integer]) .listKind), both),
    (P, fl maps (m [("a", nm)]), x (.list [dm [("a", d1)]])),
    (P, fl maps (m [("a", nm)]), x (.list [dm [("a", d1)], dm [("a", d12)]])),
    (P2, fl lists nm, x (.list [d12])), (P2, fl lists nm, both),
    (PS, fl lists nm, both), (PS, fl lists nm, short)]
