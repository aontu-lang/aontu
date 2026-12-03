import Oracle.Base

/-! The oracle's cases for a relative path in the key of `pack` with a key. -/

open Aontu
open Case

/-- A relative path that reads a child's own place in the key of
`pack(d, t, k)` waits, since the key never settles (decision 117): alone,
under a call, beside `at(_, n)` and in a disjunction, over a member, but
not over an empty list or map, which has no key to read; one that
climbs to where the call stands reads there. Each document comes with data the
definition answers. -/
def packKeyWaitCases : List (Decls × Val × Data) :=
  let atc (d : Val) (ks : List Val) : Val := .call .at (d :: ks)
  let pk (d t k : Val) : Val := .call .pack [d, t, k]
  let xs : Val := lst [m [("n", str "a")]]
  let jx : Data := jl [dm [("n", js "a")]]
  let doc (k : Val) : Val := m [("xs", xs), ("out", pk (p ["xs"]) .hole k)]
  let out (key : String) : Data := dm [("xs", jx), ("out", dm [(key, dm [("n", js "a")])])]
  [([], doc (rel 1 ["n"]), dm [("xs", jx)]),
    ([], doc (rel 1 ["n"]), out "a"),
    ([], doc (.call .plus [str "k-", rel 1 ["n"]]), out "k-a"),
    ([], doc (.meet (atc .hole [str "n"]) (rel 1 ["n"])), out "a"),
    ([], doc (.or [(0, rel 1 ["n"]), (0, str "a")]), out "a"),
    ([], m [("xs", xs), ("o", m [("n", str "z"), ("out", pk (p ["xs"]) .hole (rel 2 ["n"]))])],
      dm [("xs", jx), ("o", dm [("n", js "z"), ("out", dm [("z", dm [("n", js "a")])])])]),
    ([], m [("xs", xs), ("o", m [("n", str "z"), ("out", pk (p ["xs"]) .hole (rel 2 ["n"]))])],
      dm [("xs", jx), ("o", dm [("n", js "z"), ("out", dm [("a", dm [("n", js "a")])])])]),
    ([], m [("n", str "k"), ("out", pk (lst []) .hole (rel 1 ["n"]))], dm [("n", js "k"), ("out", dm [])]),
    ([], m [("n", str "k"), ("out", pk (m []) .hole (rel 1 ["n"]))], dm [("n", js "k"), ("out", dm [])]),
    ([], m [("n", str "k"), ("out", pk (lst [m [("n", str "a")]]) .hole (rel 1 ["n"]))],
      dm [("n", js "k"), ("out", dm [("a", dm [("n", js "a")])])])]

/-- The rows of a relative path in the key of `pack` with a key, numbered
from kw0, in `oracle paths`. -/
def packKeyWaitRows : IO Unit := do
  IO.println "# A relative path that reads a child's own place in the key of pack(d, t, k)"
  IO.println "# waits (decision 117), in rows kw0 on: alone, under a call, beside at(_, n) and"
  IO.println "# in a disjunction, over a member but not over an empty list or map; one that"
  IO.println "# climbs to where the call stands reads there."
  pathRows "kw" packKeyWaitCases
