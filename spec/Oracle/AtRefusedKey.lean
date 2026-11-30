import Oracle.Base

/-! The oracle's cases for a refused key of `at` under `maybe`. -/

open Aontu
open Case

/-- `maybe` forgives a step or data that names nothing and nothing else
(decision 109): a key of another kind stays the schema's error at any
depth of the data and under a meet, and so does data that is a call
naming nothing, beside a step that names nothing, which is absence.
Each document comes with data. -/
def atRefusedKeyCases : List (Decls × Val × Data) :=
  let atc (d : Val) (ks : List Val) : Val := .call .at (d :: ks)
  let mb (v : Val) : Val := .call .maybe [v]
  let ab : Val := m [("a", int 1), ("b", int 2)]
  let mx (v : Val) : Val := m [("m", ab), ("x", v)]
  let tr : Val := .lit (.bool true)
  [([], mx (mb (atc (atc (p ["m"]) [tr]) [str "b"])), dm []),
    ([], mx (mb (atc (atc (p ["m"]) [tr]) [str "b"])), dm [("x", j 2)]),
    ([], mx (mb (atc (p ["m"]) [tr])), dm []),
    ([], mx (mb (atc (p ["m"]) [str "a", tr])), dm []),
    ([], mx (mb (atc (p ["m"]) [.lit .null])), dm []),
    ([], mx (mb (.meet (atc (atc (p ["m"]) [tr]) [str "b"]) (int 2))), dm []),
    ([], mx (mb (atc (.call .upper [p ["gone"]]) [str "a"])), dm []),
    ([], mx (mb (atc (atc (p ["m"]) [str "c"]) [str "b"])), dm []),
    ([], mx (mb (atc (atc (p ["m"]) [str "c"]) [str "b"])), dm [("x", j 2)])]

theorem atRefusedKeyCases_checkable : ∀ c ∈ atRefusedKeyCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem at_refused_key_verdict_exact : ∀ c ∈ atRefusedKeyCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (atRefusedKeyCases_checkable c hc).1 (atRefusedKeyCases_checkable c hc).2 v

/-- The rows of a refused key under `maybe`, numbered from rk0, in `oracle paths`. -/
def atRefusedKeyRows : IO Unit := do
  IO.println "# A refused key of at under maybe (decision 109) follows in rows rk0 on: a key"
  IO.println "# of another kind stays an error at any depth and under a meet, and so does data"
  IO.println "# that is a call naming nothing, beside a step that names nothing, absence."
  pathRows "rk" atRefusedKeyCases
