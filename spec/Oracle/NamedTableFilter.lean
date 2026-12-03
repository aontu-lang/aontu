import Oracle.Base

/-! The oracle's cases for a `filter` in a member of a named `emit` table's body, and a table that mixes one with other relative paths. -/

open Aontu
open Case

/-- A `filter` in a member of an `emit` body reads that member where the
table is named, as where it's written in place (decision 111, ruling 87):
a table that is an `emit(_, t)` call and one that is a map, a condition
that climbs to a sibling, a bound over a sibling a hole fills from each
node, in an `emit(_, t)` table only, since both engines take any data
where a map table's hole fills it, and a climb that names nothing. A table that holds such a filter
stays as written as a whole (ruling 88), so a node path beside it, a
`filter` that is a body element, and one in another element read where
the output lands, written in place and named, a node path only in an
`emit(_, t)` table, since both engines refuse one in a named map table
as `no_path` wherever it stands. Each document comes with
the data the definition generates and with data it refuses. The checker
reads no `filter`, so they carry no theorem. -/
def namedTableFilterCases : List (Decls × Val × Data) :=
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
  let t1 : Val := tb [m [("lim", int 2), ("f", fl (rel 2 ["lim"]))]]
  let t2 : Val := tb [m [("lim", .hole), ("f", fl mn)]]
  let tg : Val := tb [m [("lim", int 2), ("f", fl (rel 2 ["gone"]))]]
  let td : Val := tb [m [("lim", nd ["k"]), ("f", fl (rel 2 ["lim"]))]]
  let te : Val := tb [m [("lim", int 2), ("f", fl (rel 2 ["lim"]))], nd ["k"]]
  let tf : Val := tb [m [("lim", int 2), ("f", fl (rel 2 ["lim"]))], fl (int 2)]
  let tgm : Val := tb [m [("lim", int 2), ("f", fl (rel 2 ["lim"]))], m [("h", fl (int 3))]]
  let k13 : Val := lst [m [("k", int 1)], m [("k", int 3)]]
  let k1 : Val := lst [m [("k", int 1)]]
  [([("T", wrap t1)], doc (lst [int 5]), out [lf (j 2) [j 2]]),
    ([("T", wrap t1)], doc (lst [int 5]), out [lf (j 2) [j 1, j 2, j 3]]),
    ([("T", wrap t1)], doc (lst [int 5]), out [lf (j 2) []]),
    ([("T", t1)], doc (lst [int 5]), out [lf (j 2) [j 2]]),
    ([("T", t1)], doc (lst [int 5]), out [lf (j 2) [j 1]]),
    ([("T", t1)], doc (lst [int 5]), out [lf (j 2) []]),
    ([("T", wrap t2)], doc (lst [int 2, int 3]), out [lf (j 2) [j 2, j 3], lf (j 3) [j 3]]),
    ([("T", wrap t2)], doc (lst [int 2, int 3]), out [lf (j 2) [j 2, j 3], lf (j 3) [j 2, j 3]]),
    ([("T", wrap tg)], doc (lst [int 5]), out [lf (j 2) []]),
    ([("T", tg)], doc (lst [int 5]), out [lf (j 2) [j 1, j 2, j 3]]),
    ([], m [("l", l3), ("x", em k13 td)], out [lf (j 1) [j 1], lf (j 3) [j 3]]),
    ([], m [("l", l3), ("x", em k13 td)], out [lf (j 1) [j 1], lf (j 3) [j 1]]),
    ([("T", wrap td)], doc k13, out [lf (j 1) [j 1], lf (j 3) [j 3]]),
    ([("T", wrap td)], doc k13, out [lf (j 1) [j 1], lf (j 3) [j 1]]),
    ([], m [("l", l3), ("x", em k1 te)], out [lf (j 2) [j 2], j 1]),
    ([], m [("l", l3), ("x", em k1 te)], out [lf (j 2) [j 2], j 2]),
    ([], m [("l", l3), ("x", em (lst [int 1]) tf)], out [lf (j 2) [j 2], j 2]),
    ([], m [("l", l3), ("x", em (lst [int 1]) tf)], out [lf (j 2) [j 2], j 3]),
    ([("T", tf)], doc (lst [int 1]), out [lf (j 2) [j 2], j 2]),
    ([("T", tf)], doc (lst [int 1]), out [lf (j 2) [j 2], j 3]),
    ([], m [("l", l3), ("x", em (lst [int 1]) tgm)], out [lf (j 2) [j 2], dm [("h", jl [j 3])]]),
    ([], m [("l", l3), ("x", em (lst [int 1]) tgm)], out [lf (j 2) [j 2], dm [("h", jl [j 2])]]),
    ([("T", wrap tgm)], doc (lst [int 1]), out [lf (j 2) [j 2], dm [("h", jl [j 3])]]),
    ([("T", wrap tgm)], doc (lst [int 1]), out [lf (j 2) [j 2], dm [("h", jl [j 2])]])]

/-- The rows of a `filter` in a named table's body member and of a mixed
table, numbered from nf0, in `oracle paths`. -/
def namedTableFilterRows : IO Unit := do
  IO.println "# A filter in a member of a named emit table's body reads that member (decision"
  IO.println "# 111, ruling 87), in rows nf0 on: an emit(_, t) table and a map, a climb to a"
  IO.println "# sibling, a bound over a sibling a hole fills, a climb that names nothing; and a"
  IO.println "# table holding such a filter beside a node path, a filter element and a filter"
  IO.println "# in another element, which stays as written as a whole (ruling 88), in place"
  IO.println "# and named."
  pathRows "nf" namedTableFilterCases
