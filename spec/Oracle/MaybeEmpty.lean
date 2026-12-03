import Oracle.Base

/-! The oracle's cases for a choice under `maybe` whose arms all name nothing. -/

open Aontu
open Case

/-- A disjunction under `maybe` whose arms all name nothing is the empty
choice, not absence (decision 116): two references, two `at`s, one of
each, an arm that names nothing beside a meet, and the choice met with a
value; an arm that names something, or a third that is there, keeps the
choice. Each document comes with data the definition refuses or takes. -/
def maybeEmptyCases : List (Decls × Val × Data) :=
  let atc (d : Val) (ks : List Val) : Val := .call .at (d :: ks)
  let mb (v : Val) : Val := .call .maybe [v]
  let x1 (v : Data) : Data := dm [("x", v)]
  let ab : Val := m [("a", int 1), ("b", int 2)]
  let mx (v : Val) : Val := m [("m", ab), ("x", v)]
  let c : Val := p ["m", "c"]
  let d : Val := p ["m", "d"]
  let ac : Val := atc (p ["m"]) [str "c"]
  let ad : Val := atc (p ["m"]) [str "d"]
  [([], mx (mb (.or [(0, c), (0, d)])), dm []),
    ([], mx (mb (.or [(0, c), (0, d)])), x1 (j 1)),
    ([], mx (mb (.or [(0, ac), (0, ad)])), dm []),
    ([], mx (mb (.or [(0, ac), (0, ad)])), x1 (j 1)),
    ([], mx (mb (.or [(0, ac), (0, d)])), dm []),
    ([], mx (mb (.or [(0, .meet c (int 2)), (0, d)])), dm []),
    ([], mx (mb (.meet (.or [(0, c), (0, d)]) (int 2))), x1 (j 2)),
    ([], mx (mb (.or [(0, c), (0, d), (0, int 3)])), x1 (j 3)),
    ([], mx (mb (.or [(0, c), (0, p ["m", "a"])])), x1 (j 1)),
    ([], mx (mb (.or [(0, ac), (0, atc (p ["m"]) [str "a"])])), x1 (j 1))]

/-- The rows of a choice under `maybe` whose arms all name nothing,
numbered from me0, in `oracle paths`. -/
def maybeEmptyRows : IO Unit := do
  IO.println "# A choice under maybe whose arms all name nothing is the empty choice, not"
  IO.println "# absence (decision 116), in rows me0 on: two references, two at calls, one of"
  IO.println "# each, beside a meet and met with a value; an arm that is there keeps it."
  pathRows "me" maybeEmptyCases
