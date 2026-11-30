import Oracle.Base

/-! The oracle's cases for `at` under `maybe` beyond its whole argument. -/

open Aontu
open Case

/-- `maybe` reads its whole top, meet sides, arms and riders included,
and an `at` anywhere there counts as a reference (decision 108): a step
or data that names nothing is absence where that is all that is wrong,
a conflict of a member that is there stays, and so does a key that names
nothing. Each document comes with the data the definition generates and
with data it refuses. -/
def atMaybeCases : List (Decls × Val × Data) :=
  let atc (d : Val) (ks : List Val) : Val := .call .at (d :: ks)
  let mb (v : Val) : Val := .call .maybe [v]
  let x1 (v : Data) : Data := dm [("x", v)]
  let ab : Val := m [("a", int 1), ("b", int 2)]
  let mx (v : Val) : Val := m [("m", ab), ("x", v)]
  let miss : Val := atc (p ["m"]) [str "c"]
  [([], mx (mb (.meet miss (int 2))), dm []),
    ([], mx (mb (.meet miss (int 2))), x1 (j 2)),
    ([], mx (mb (.meet (int 2) miss)), dm []),
    ([], mx (mb (.or [(0, miss), (0, int 3)])), x1 (j 3)),
    ([], mx (mb (.or [(0, miss), (0, int 3)])), dm []),
    ([], mx (mb (.or [(0, miss), (1, int 4)])), x1 (j 4)),
    ([], mx (mb (.or [(0, miss), (0, atc (p ["m"]) [str "a"])])), x1 (j 1)),
    ([], mx (mb (.or [(0, .meet miss (int 2)), (0, int 3)])), x1 (j 3)),
    ([], mx (mb (.meet (atc (p ["m"]) [str "a"]) (int 2))), dm []),
    ([], mx (mb (.meet (atc (p ["m"]) [str "a"]) (int 1))), x1 (j 1)),
    ([], mx (.meet (mb (.meet miss .integer)) (int 5)), x1 (j 5)),
    ([], mx (.meet (mb (.meet miss .integer)) (int 5)), x1 (j 6)),
    ([], mx (mb (.meet (atc (p ["m"]) [str "a", str "b"]) (int 2))), dm []),
    ([], mx (mb (.meet (atc miss [str "b"]) (int 2))), dm []),
    ([], mx (mb (.meet (atc (p ["gone"]) [str "a"]) (int 2))), dm []),
    ([], mx (mb (.meet (atc (p ["m"]) [p ["gone"]]) (int 2))), dm []),
    ([], mx (mb (.meet miss (p ["gone"]))), dm []),
    ([], mx (mb (.meet miss (atc (p ["m"]) [str "d"]))), dm []),
    ([], mx (mb (.meet miss (m [("c", int 1)]))), dm []),
    ([], mx (mb (hide miss)), dm []),
    ([], mx (mb (type miss)), dm []),
    ([], mx (lst [mb (.meet miss (int 2)), int 7]), x1 (jl [j 7])),
    ([], m [("xs", lst [m [("n", int 1)], m [], m [("n", int 3)]]),
      ("out", .call .each [p ["xs"], mb (.meet (atc .hole [str "n"]) .integer)])],
      dm [("out", jl [j 1, j 3])]),
    ([], m [("xs", lst [m [("n", int 1)], m [], m [("n", int 3)]]),
      ("out", .call .each [p ["xs"], mb (.meet (atc .hole [str "n"]) .integer)])],
      dm [("out", jl [j 1, j 0, j 3])])]

theorem atMaybeCases_checkable : ∀ c ∈ atMaybeCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem at_maybe_verdict_exact : ∀ c ∈ atMaybeCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (atMaybeCases_checkable c hc).1 (atMaybeCases_checkable c hc).2 v

/-- The rows of `at` under `maybe` beyond its whole argument, numbered
from am0, in `oracle paths`. -/
def atMaybeRows : IO Unit := do
  IO.println "# at under maybe beyond its whole argument (decision 108) follows in rows am0"
  IO.println "# on: an at at a side of a meet, in an arm or under a rider whose step or data"
  IO.println "# names nothing is absence where that is all that is wrong, a conflict of a"
  IO.println "# member that is there stays, and so does a key that names nothing."
  pathRows "am" atMaybeCases
