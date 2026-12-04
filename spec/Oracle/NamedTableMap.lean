import Oracle.Base

/-! The oracle's cases for a named `emit` table written as a map: a hole bound per node, and a node path. -/

open Aontu
open Case

/-- A named `emit` table written as a map reads as the `emit(_, t)`
form does (rulings 98 and 99): a hole in a body member is bound per
node, so a `filter` bound that climbs to it reads each node's value,
and a node path reads the node, alone, over two nodes, beside a
`filter` element, and as a member a `filter` climbs to. Each map table
comes with its `emit(_, t)` twin, and each document with the data the
definition generates and with data it refuses. The checker reads no
`filter`, so they carry no theorem. -/
def namedTableMapCases : List (Decls × Val × Data) :=
  let l3 : Val := lst [int 1, int 2, int 3]
  let jl3 : Data := jl [j 1, j 2, j 3]
  let tb (b : List Val) : Val := m [("match", .any), ("body", lst b)]
  let fl (c : Val) : Val := .filter (p ["l"]) c
  let mn : Val := .call (.bnd .min) [rel 2 ["lim"]]
  let em (s t : Val) : Val := .call .emit [s, t]
  let wrap (t : Val) : Val := .call .emit [.hole, t]
  let doc (s : Val) : Val := m [("l", l3), ("x", em s (.alias "T"))]
  let out (xs : List Data) : Data := dm [("l", jl3), ("x", jl xs)]
  let lf (lim : Data) (f : List Data) : Data := dm [("lim", lim), ("f", jl f)]
  let ndoc (s : Val) : Val := m [("x", em s (.alias "T"))]
  let nout (xs : List Data) : Data := dm [("x", jl xs)]
  let th : Val := tb [m [("lim", .hole), ("f", fl mn)]]
  let tk : Val := tb [nd ["k"]]
  let td : Val := tb [m [("lim", nd ["k"]), ("f", fl (rel 2 ["lim"]))]]
  let te : Val := tb [m [("lim", int 2), ("f", fl (rel 2 ["lim"]))], nd ["k"]]
  let k13 : Val := lst [m [("k", int 1)], m [("k", int 3)]]
  let k1 : Val := lst [m [("k", int 1)]]
  [([("T", th)], doc (lst [int 2, int 3]), out [lf (j 2) [j 2, j 3], lf (j 3) [j 3]]),
    ([("T", th)], doc (lst [int 2, int 3]), out [lf (j 2) [j 2, j 3], lf (j 3) [j 2, j 3]]),
    ([("T", th)], doc (lst [int 2, int 3]), out [lf (j 2) [j 1], lf (j 3) [j 1]]),
    ([("T", wrap th)], doc (lst [int 2, int 3]), out [lf (j 2) [j 1], lf (j 3) [j 1]]),
    ([("T", tk)], ndoc k1, nout [j 1]),
    ([("T", tk)], ndoc k1, nout [j 2]),
    ([("T", wrap tk)], ndoc k1, nout [j 1]),
    ([("T", wrap tk)], ndoc k1, nout [j 2]),
    ([("T", tk)], ndoc k13, nout [j 1, j 3]),
    ([("T", tk)], ndoc k13, nout [j 1, j 1]),
    ([("T", wrap tk)], ndoc k13, nout [j 1, j 3]),
    ([("T", wrap tk)], ndoc k13, nout [j 1, j 1]),
    ([("T", te)], doc k1, out [lf (j 2) [j 2], j 1]),
    ([("T", te)], doc k1, out [lf (j 2) [j 2], j 2]),
    ([("T", wrap te)], doc k1, out [lf (j 2) [j 2], j 1]),
    ([("T", wrap te)], doc k1, out [lf (j 2) [j 2], j 2]),
    ([("T", td)], doc k13, out [lf (j 1) [j 1], lf (j 3) [j 3]]),
    ([("T", td)], doc k13, out [lf (j 1) [j 1], lf (j 3) [j 1]])]

/-- The rows of a named table written as a map, numbered from nm0, in
`oracle paths`. -/
def namedTableMapRows : IO Unit := do
  IO.println "# A named emit table written as a map reads as the emit(_, t) form does"
  IO.println "# (rulings 98 and 99), in rows nm0 on: a hole bound per node that a filter's"
  IO.println "# bound climbs to, and a node path alone, over two nodes, beside a filter"
  IO.println "# element and as the member a filter climbs to, each with its emit(_, t) twin."
  pathRows "nm" namedTableMapCases
