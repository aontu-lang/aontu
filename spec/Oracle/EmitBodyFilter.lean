import Oracle.Base

/-! The oracle's cases for a `filter` in a member an `emit` body makes. -/

open Aontu
open Case

/-- A `filter` in a member of an `emit` body reads that member, as one in
a member the other generators make does (decision 111): a condition that
climbs to a sibling, a bound over it, a sibling a hole fills from each
node, and a climb that names nothing. Each document comes with the data
the definition generates and with data it refuses or fills. The checker
reads no `filter`, so they carry no theorem. -/
def emitBodyFilterCases : List (Decls × Val × Data) :=
  let em (s : Val) (b : List Val) : Val := .call .emit [s, m [("match", .any), ("body", lst b)]]
  let l3 : Val := lst [int 1, int 2, int 3]
  let doc (s c : Val) (lim : Val := int 2) : Val :=
    m [("l", l3), ("x", em s [m [("lim", lim), ("f", .filter (p ["l"]) c)]])]
  let x1 (lim : Data) (f : List Data) : Data := dm [("x", jl [dm [("lim", lim), ("f", jl f)]])]
  let mn : Val := .call (.bnd .min) [rel 2 ["lim"]]
  [([], doc (lst [int 5]) (rel 2 ["lim"]), x1 (j 2) [j 2]),
    ([], doc (lst [int 5]) (rel 2 ["lim"]), x1 (j 2) [j 1, j 2, j 3]),
    ([], doc (lst [int 5]) (rel 2 ["lim"]), x1 (j 2) []),
    ([], doc (lst [int 5]) mn, x1 (j 2) [j 2, j 3]),
    ([], doc (lst [int 5]) mn, x1 (j 2) [j 1, j 2, j 3]),
    ([], doc (lst [int 2, int 3]) mn .hole,
      dm [("x", jl [dm [("lim", j 2), ("f", jl [j 2, j 3])], dm [("lim", j 3), ("f", jl [j 3])]])]),
    ([], doc (lst [int 2, int 3]) mn .hole,
      dm [("x", jl [dm [("lim", j 2), ("f", jl [j 2, j 3])], dm [("lim", j 3), ("f", jl [j 2, j 3])]])]),
    ([], doc (lst [int 5]) (rel 2 ["gone"]), x1 (j 2) []),
    ([], doc (lst [int 5]) (rel 2 ["gone"]), x1 (j 2) [j 1, j 2, j 3])]

/-- The rows of a `filter` in an `emit` body's member, numbered from ef0,
in `oracle paths`. -/
def emitBodyFilterRows : IO Unit := do
  IO.println "# A filter in a member an emit body makes reads that member (decision 111), in"
  IO.println "# rows ef0 on: a condition climbing to a sibling, a bound over it, a sibling a"
  IO.println "# hole fills from each node, and a climb that names nothing."
  pathRows "ef" emitBodyFilterCases
