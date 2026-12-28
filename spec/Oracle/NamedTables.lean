import Oracle.Base

/-! The oracle's cases for a table an `emit` takes by name, which is read at the nodes alone, as one written in the
`emit` is, wherever the `emit` stands (ruling 144). -/

open Aontu
open Case

/-- A table with one template, for any node. -/
def tableOf (body : List Val) : Val := m [("match", .any), ("body", lst body)]

/-- An `emit` of a table named `R`, over `s`. -/
def emitR (s : Val) : Val := c .emit [s, .alias "R"]

/-- Two nodes, `[1, 5]` and `[2, 6]`. -/
def pairNodes : Val := lst [lst [int 1, int 5], lst [int 2, int 6]]

/-- What the node holds at an index. -/
def ndAt (i : ℕ) : Val := .path [.node, .idx i]

/-- The table named `R`, as a map, as a list of one, and as the table of
`emit(_, t)`. -/
def namedWays (t : Val) : List Decls := [[("R", t)], [("R", lst [t])], [("R", c .emit [.hole, t])]]

/-- The documents of the issue: a `pack` over the node's first element, an
`each` over what that holds, the element itself, and a generator that reads
nothing of the node, each in a named table, and the second written in the
`emit` too. -/
def namedTableIssueCases : List (Decls × Val × Data) :=
  let doc (nodes t : Val) : Val := m [("nodes", nodes), ("out", c .emit [p ["nodes"], t])]
  let items : Val := lst [lst [m [("items", lst [int 1, int 2])]]]
  let each : Val := tableOf [c .each [.path [.node, .idx 0, .key "items"], int 1]]
  [([("R", tableOf [c .pack [ndAt 0, m [("x", int 1)]]])], doc items (.alias "R"), dm []),
    ([("R", each)], doc items (.alias "R"), dm []), ([], doc items each, dm []),
    ([("R", tableOf [ndAt 0])], doc (lst [lst [int 1]]) (.alias "R"), dm []),
    ([("R", tableOf [c .each [lst [int 1, int 2], int 1]])], doc items (.alias "R"), dm [])]

/-- A body that reads the node: by itself, in a map, a list or a copy, in
what a `match` chooses by and in its result, in what a call is given, and in
what a generator, a `filter` or a second `emit` is given. Each written in
the `emit` and named in every way, and named over what it makes and over
what it doesn't. -/
def namedTableBodyCases : List (Decls × Val × Data) :=
  let o (a b : Data) : List Data := [a, b]
  let q (v : Val) : Val := m [("q", v)]
  let jq (d : Data) : Data := jm [("q", d)]
  let bodies : List (List Val × List Data) :=
    [([ndAt 0], o (j 1) (j 2)), ([ndAt 1, ndAt 0], [j 5, j 1, j 6, j 2]), ([q (ndAt 1)], o (jq (j 5)) (jq (j 6))),
      ([lst [ndAt 1]], o (j 5) (j 6)), ([c .copy [ndAt 0]], o (j 1) (j 2)),
      ([.select (ndAt 0) [(int 1, ndAt 1)] (some (int 0))], o (j 5) (j 0)),
      ([c .plus [ndAt 0, int 1]], o (j 2) (j 3)), ([c .sum [lst [ndAt 0, ndAt 1]]], o (j 6) (j 8)),
      ([c .pack [q (ndAt 1), .hole]], o (jq (j 5)) (jq (j 6))),
      ([c .each [lst [ndAt 1, ndAt 0], .hole]], [j 5, j 1, j 6, j 2]),
      ([c .apply [ndAt 1, m [("w", .hole)]]], o (jm [("w", j 5)]) (jm [("w", j 6)])),
      ([.filter (lst [ndAt 0, ndAt 1]) (c (.bnd .min) [int 2])], [j 5, j 2, j 6]),
      ([c .emit [lst [ndAt 1], tableOf [.hole]]], o (j 5) (j 6))]
  bodies.flatMap fun (b, out) =>
    let t : Val := tableOf b
    let doc : Val := m [("x", emitR pairNodes)]
    ([], m [("x", c .emit [pairNodes, t])], dm []) :: (namedWays t).map (fun ds => (ds, doc, dm [])) ++
      [([("R", t)], doc, dm [("x", jl out)]), ([("R", t)], doc, dm [("x", jl (out.reverse))])]

/-- Where the `emit` stands: below the top, in an arm, a default, a result
the data take, a copy, a spread's template, what a `pack` lands and what
one is given, in a second table and in a name's body. -/
def namedTablePlaceCases : List (Decls × Val × Data) :=
  let one : Val := int 1
  let e : Val := emitR pairNodes
  let q (v : Val) : Val := m [("q", v)]
  let x (v : Val) : Val := m [("x", v)]
  let places : List (Decls × Val) :=
    [([], x (m [("o", e)])), ([], x (.or [(0, m [("o", e)]), (0, m [("z", one)])])), ([], x (.pref 1 e)),
      ([], m [("k", .integer), ("x", .select (p ["k"]) [(one, e)] (some one))]), ([], x (c .copy [e])),
      ([], x (ms [("q", m [])] (m [("o", e)]))), ([], x (c .pack [q one, m [("o", e)]])),
      ([], x (c .pack [q e, .hole])), ([], x (c .emit [lst [pairNodes], tableOf [emitR .hole]])),
      ([("U", e)], x (.alias "U")), ([("U", m [("o", e)])], x (.alias "U"))]
  let bodies : List Val := [ndAt 0, c .pack [m [("q", ndAt 0)], int 1], c .sum [lst [ndAt 0, int 1]]]
  bodies.flatMap (fun b => places.map fun (ds, v) => (("R", tableOf [b]) :: ds, v, dm [])) ++
    [([("R", tableOf [ndAt 0])], m [("k", .integer), ("x", .select (p ["k"]) [(one, e)] (some one))], dm [("k", j 1)]),
      ([("R", tableOf [ndAt 0])], m [("k", .integer), ("x", .select (p ["k"]) [(one, e)] (some one))], dm [("k", j 2)])]

/-- An `emit` in what another call is given: a generator, a `filter`, a
fold, an index, what a `match` chooses by and a second `emit`, by a table
that reads nothing of the node and by one that does, over what the call
makes and over what it doesn't. -/
def namedTableGivenCases : List (Decls × Val × Data) :=
  let e : Val := emitR pairNodes
  let q : Val := m [("q", e)]
  let l (a b : Data) : Data := jl [a, b]
  let calls (a b : Data) : List (Val × Data × Data) :=
    [(c .pack [q, .hole], jm [("q", l a b)], jm [("q", l b (j 9))]), (c .each [e, .hole], l a b, l b (j 9)),
      (c .apply [e, m [("w", .hole)]], jm [("w", l a b)], jm [("w", l b (j 9))]),
      (.filter e .integer, l a b, l b (j 9)), (c .emit [e, tableOf [.hole]], l a b, l b (j 9)),
      (c .least [e], a, j 9), (c .greatest [e], b, j 9), (c .sort [e], l a b, l b (j 9)), (c .at [e, int 0], a, j 9),
      (.select e [(int 1, int 3)] (some (int 2)), j 2, j 3), (c .each [c .copy [e], .hole], l a b, l b (j 9)),
      (c .pack [m [("q", c .each [e, .hole])], .hole], jm [("q", l a b)], jm [("q", l b (j 9))])]
  let rows (t : Val) (a b : Data) : List (Decls × Val × Data) :=
    (calls a b).flatMap fun (v, yes, no) =>
      [dm [], dm [("x", yes)], dm [("x", no)]].map fun d => ([("R", t)], m [("x", v)], d)
  rows (tableOf [int 7]) (j 7) (j 7) ++ rows (tableOf [ndAt 0]) (j 1) (j 2)

/-- The nodes the data give: a table read at each, or at none. -/
def namedTableDataCases : List (Decls × Val × Data) :=
  let doc : Val := m [("s", .list [] (some .any) false), ("x", emitR (p ["s"]))]
  let node (a b : Data) : Data := jl [a, b]
  let over (ds : Decls) : List (Decls × Val × Data) :=
    [dm [], dm [("s", jl [])], dm [("s", jl [node (j 1) (j 5)])], dm [("s", jl [node (j 1) (j 5)]), ("x", jl [j 5])],
      dm [("s", jl [node (j 1) (j 5)]), ("x", jl [j 1])], dm [("s", jl [j 1])]].map fun d => (ds, doc, d)
  (namedWays (tableOf [ndAt 1])).flatMap over

/-- Names beside a table's: a table that a name for a name, a copy or a
hidden body stands for, and a body that names a second table. -/
def namedTableNameCases : List (Decls × Val × Data) :=
  let b : Val := c .sum [lst [ndAt 0, int 1]]
  let t : Val := tableOf [b]
  let doc : Val := m [("x", emitR pairNodes)]
  [([("R", .alias "T"), ("T", t)], doc, dm []), ([("R", c .copy [t])], doc, dm []), ([("R", hide t)], doc, dm []),
    ([("R", tableOf [c .emit [lst [ndAt 1], .alias "T"]]), ("T", tableOf [.hole])], doc, dm [("x", jl [j 5, j 6])]),
    ([("R", tableOf [c .emit [lst [ndAt 1], .alias "T"]]), ("T", tableOf [.hole])], doc, dm [("x", jl [j 6, j 5])])]

/-- What stays as it was: a body that doesn't stand, or names what the node
doesn't hold, in a choice too, is an error at the node that reads it, and
none where no node does, though one no `emit` takes is judged where it's
declared; and an `emit` over its own place is a cycle by either
spelling. -/
def namedTableStayCases : List (Decls × Val × Data) :=
  let ill : Val := tableOf [.meet (int 1) (int 2)]
  let x (v : Val) : Val := m [("x", v)]
  let lost : List Val := [tableOf [ndAt 7], tableOf [.or [(0, ndAt 7), (0, ndAt 1)]]]
  lost.flatMap (fun t => [([("R", t)], x (emitR pairNodes), dm []), ([], x (c .emit [pairNodes, t]), dm []),
    ([("R", t)], x (emitR (lst [])), dm [])]) ++
  [([("R", tableOf [int 7])], x (int 1), dm []),
    ([("R", ill)], x (int 1), dm []), ([("R", ill)], x (emitR (lst [])), dm []),
    ([("R", ill)], x (emitR pairNodes), dm []),
    ([], x (c .emit [lst [], ill]), dm []), ([], x (c .emit [pairNodes, ill]), dm []),
    ([("R", tableOf [ndAt 0])], x (emitR (p ["x"])), dm []), ([], x (c .emit [p ["x"], tableOf [ndAt 0]]), dm [])]

/-- The rows of a table an `emit` takes by name, numbered from tt0, in
`oracle paths`. -/
def namedTableRows : IO Unit := do
  IO.println "# A table an emit takes by name (ruling 144), in rows tt0 on, is read at the"
  IO.println "# nodes alone, as one written in the emit is: by what its body reads of the"
  IO.println "# node, by where the emit stands, in what another call is given, over nodes"
  IO.println "# the data give, and by the names it goes by. A body that doesn't stand is an"
  IO.println "# error where a node reads it, and one no emit takes where it's declared."
  pathRows "tt" (namedTableIssueCases ++ namedTableBodyCases ++ namedTablePlaceCases ++ namedTableGivenCases ++
    namedTableDataCases ++ namedTableNameCases ++ namedTableStayCases)
