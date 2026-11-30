import Oracle.Base

/-! The oracle's cases for a quoted path segment that starts with `%`. -/

open Aontu
open Case

/-- A quoted path segment is a verbatim string whatever it starts with
(decision 112): `$.p."%a"` reads the member named `%a`, below a key, at
the end of a path and inside it, from a relative path, beside a member
named `a`, written in a map and read back, and by `at`. Each document
comes with the data the definition generates and with data it refuses. -/
def quotedSegmentCases : List (Decls × Val × Data) :=
  let pa : Val := m [("%a", int 1)]
  [([], m [("p", pa), ("x", p ["p", "%a"])], dm [("x", j 1)]),
    ([], m [("p", pa), ("x", p ["p", "%a"])], dm [("x", j 2)]),
    ([], m [("p", m [("%a", m [("b", int 2)])]), ("x", p ["p", "%a", "b"])], dm [("x", j 2)]),
    ([], m [("p", m [("q", pa)]), ("x", p ["p", "q", "%a"])], dm [("x", j 1)]),
    ([], m [("a", m [("p", pa), ("x", rel 1 ["p", "%a"])])], dm [("a", dm [("x", j 1)])]),
    ([], m [("a", m [("p", pa), ("x", rel 1 ["p", "%a"])])], dm [("a", dm [("x", j 3)])]),
    ([], m [("p", m [("%a", int 1), ("a", int 2)]), ("x", p ["p", "%a"])], dm [("x", j 1)]),
    ([], m [("p", m [("%a", int 1), ("a", int 2)]), ("x", p ["p", "%a"])], dm [("x", j 2)]),
    ([], m [("p", pa), ("q", m [("%a", p ["p", "%a"])])], dm [("q", dm [("%a", j 1)])]),
    ([], m [("p", pa), ("x", .call .at [p ["p"], str "%a"])], dm [("x", j 1)])]

theorem quotedSegmentCases_checkable : ∀ c ∈ quotedSegmentCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem quoted_segment_verdict_exact : ∀ c ∈ quotedSegmentCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (quotedSegmentCases_checkable c hc).1 (quotedSegmentCases_checkable c hc).2 v

/-- The rows of a quoted segment that starts with `%`, numbered from qs0,
in `oracle paths`. -/
def quotedSegmentRows : IO Unit := do
  IO.println "# A quoted path segment is a verbatim string whatever it starts with (decision"
  IO.println "# 112), in rows qs0 on: $.p.\"%a\" reads the member named %a, below a key, inside a"
  IO.println "# path, from a relative path, beside a member a, written and read back, and by at."
  pathRows "qs" quotedSegmentCases
