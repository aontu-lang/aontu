import Oracle.Base

/-! The oracle's cases for a quoted segment that starts with `%` at the root. -/

open Aontu
open Case

/-- A quoted path segment is verbatim at the root too (decision 118):
`$."%a"` reads the key `%a`, at the end of a path and inside one, beside
a declared `%a`, which only the bare `%a` names, and names nothing where
the root holds no such key, though `%a` is declared. Each document comes
with the data the definition generates and with data it refuses. -/
def rootQuotedCases : List (Decls × Val × Data) :=
  let a5 : Decls := [("a", int 5)]
  [([], m [("%a", int 1), ("x", p ["%a"])], dm [("%a", j 1), ("x", j 1)]),
    ([], m [("%a", int 1), ("x", p ["%a"])], dm [("%a", j 1), ("x", j 2)]),
    ([], m [("%a", m [("b", int 2)]), ("x", p ["%a", "b"])], dm [("%a", dm [("b", j 2)]), ("x", j 2)]),
    ([], m [("%a", m [("b", int 2)]), ("x", p ["%a", "b"])], dm [("%a", dm [("b", j 2)]), ("x", j 3)]),
    (a5, m [("%a", int 1), ("x", p ["%a"])], dm [("%a", j 1), ("x", j 1)]),
    (a5, m [("%a", int 1), ("x", p ["%a"])], dm [("%a", j 1), ("x", j 5)]),
    (a5, m [("%a", int 1), ("x", .alias "a")], dm [("%a", j 1), ("x", j 5)]),
    (a5, m [("x", p ["%a"])], dm [("x", j 5)])]

theorem rootQuotedCases_checkable : ∀ c ∈ rootQuotedCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem root_quoted_verdict_exact : ∀ c ∈ rootQuotedCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (rootQuotedCases_checkable c hc).1 (rootQuotedCases_checkable c hc).2 v

/-- The rows of a quoted segment that starts with `%` at the root,
numbered from qr0, in `oracle paths`. -/
def rootQuotedRows : IO Unit := do
  IO.println "# A quoted segment is verbatim at the root too (decision 118), in rows qr0 on:"
  IO.println "# $.\"%a\" reads the key %a, at the end of a path and inside one, beside a declared"
  IO.println "# %a, which only the bare %a names, and names nothing where no such key is."
  pathRows "qr" rootQuotedCases
