import Oracle.Base

/-! The oracle's cases for `range`, a list of integers from a count. -/

open Aontu
open Case

/-- `range(n)` (task C4 of the lang refinement plan): the list of the
integers from 0 up to, and not including, `n`, an integer or a big
integer of no sign; a negative count and any other term are the schema's
error. The budget both engines count the members against is no part of
the definition, so these counts are small. Each document comes with the
data the definition generates and with data it refuses. -/
def rangeCases : List (Decls × Val × Data) :=
  let rg (n : Val) : Val := .call .range [n]
  let x1 (v : Data) : Data := dm [("x", v)]
  [([], m [("x", rg (int 3))], x1 (jl [j 0, j 1, j 2])),
    ([], m [("x", rg (int 3))], x1 (jl [j 1, j 2, j 3])),
    ([], m [("x", rg (int 1))], x1 (jl [j 0])),
    ([], m [("x", rg (int 0))], x1 (jl [])),
    ([], m [("x", rg (int 0))], x1 (jl [j 0])),
    ([], m [("n", int 3), ("x", rg (p ["n"]))], dm [("n", j 3), ("x", jl [j 0, j 1, j 2])]),
    ([], m [("x", rg (.call .add [int 1, int 2]))], x1 (jl [j 0, j 1, j 2])),
    ([], m [("x", rg (.lit (.num (.biginteger ⟨3⟩))))], x1 (jl [j 0, j 1, j 2])),
    ([], m [("x", rg (int (-1)))], dm []),
    ([], m [("n", int (-3)), ("x", rg (p ["n"]))], dm []),
    ([], m [("x", rg (.lit (.num (.biginteger ⟨-3⟩))))], dm []),
    ([], m [("x", rg (.lit (.num (.float (.dyadic 3 (-1))))))], dm []),
    ([], m [("x", rg (str "3"))], dm []),
    ([], m [("x", rg (.lit (.bool true)))], dm []),
    ([], m [("x", rg (.lit .null))], dm []),
    ([], m [("x", rg .integer)], dm []),
    ([], m [("x", rg (lst [int 1, int 2]))], dm []),
    ([], m [("x", .call .maybe [rg (int (-1))])], dm []),
    ([], m [("x", .meet (rg (int 3)) (lst [int 0, int 1, int 2]))], x1 (jl [j 0, j 1, j 2])),
    ([], m [("x", .meet (rg (int 2)) (lst [int 0, int 5]))], dm []),
    ([], m [("x", .or [(1, rg (int 2)), (0, lst [int 9])])], x1 (jl [j 0, j 1])),
    ([], m [("x", .or [(1, rg (int 2)), (0, lst [int 9])])], x1 (jl [j 9])),
    ([], m [("x", .call .sum [rg (int 5)])], x1 (j 10)),
    ([], m [("x", .call .sum [rg (int 5)])], x1 (j 15)),
    ([], m [("out", .call .each [rg (int 2), m [("i", .hole)]])], dm [("out", jl [dm [("i", j 0)], dm [("i", j 1)]])]),
    ([], m [("out", .call .each [rg (int 2), .call .each [rg (int 3), .hole]])],
      dm [("out", jl [jl [j 0, j 1, j 2], jl [j 0, j 1, j 2]])]),
    ([], m [("xs", lst [str "a", str "b", str "c"]), ("out", .call .each [rg (int 3), .call .at [p ["xs"], .hole]])],
      dm [("xs", jl [js "a", js "b", js "c"]), ("out", jl [js "a", js "b", js "c"])]),
    ([], m [("xs", lst [str "a", str "b", str "c"]), ("out", .call .each [rg (int 3), .call .at [p ["xs"], .hole]])],
      dm [("xs", jl [js "a", js "b", js "c"]), ("out", jl [js "c", js "b", js "a"])])]

theorem rangeCases_checkable : ∀ c ∈ rangeCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem range_verdict_exact : ∀ c ∈ rangeCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (rangeCases_checkable c hc).1 (rangeCases_checkable c hc).2 v

/-- The rows of `range`, numbered from rg0, in `oracle paths`. -/
def rangeRows : IO Unit := do
  IO.println "# range(n) follows in rows rg0 on: the integers from 0 up to, and not including,"
  IO.println "# n, an integer or a big integer of no sign, read through a reference and a call,"
  IO.println "# met and preferred, inside each, sum and at; and an error for a negative count"
  IO.println "# and any other term, under maybe too. The range budget is not modelled."
  pathRows "rg" rangeCases
