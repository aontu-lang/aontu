import Oracle.Base
import Oracle.Custom

/-! The oracle's cases of a bag met with its own kind, which the calls
that read a bag's members read as the bag, and of such a call in a
spread's template over a sibling the data alone supplies (#1088), apart
so that they build on their own. -/

open Aontu
open Case

/-- A fold, a generator or a step of `at` over a bag met with its own
kind, `list & [1]` or `map & {a: 1}`, which reads the bag: the kind on
either side, met twice, and reached through a path; and a list met with
`map`, which is no bag, so the call is one the schema can't build. -/
def kindBagCases : List (Decls × Val × Data) :=
  let l (xs : List Val) : Val := .meet .listKind (lst xs)
  let mk (fs : List (String × Val)) : Val := .meet .mapKind (m fs)
  let doc (v : Val) : Decls × Val × Data := ([], m [("x", v)], dm [])
  [doc (c .each [l [int 1], .hole]),
    doc (c .each [mk [("a", int 1)], .hole]),
    doc (c .pack [l [str "a"], int 1]),
    doc (c .pack [mk [("a", int 1)], .hole]),
    doc (c .sum [l [int 1, int 2]]),
    doc (c .least [l [int 2, int 1]]),
    doc (c .join [l [str "a", str "b"], str "-"]),
    doc (c .pick [l [m [("k", int 1)]], str "k"]),
    doc (c .sort [l [int 2, int 1]]),
    doc (.filter (l [int 1, str "a"]) .integer),
    doc (c .emit [l [m [("name", str "n")]],
      mp [("match", mp [("name", .string)]), ("body", lst [nd ["name"]])]]),
    doc (c .at [l [int 1, int 2], int 0]),
    doc (c .at [mk [("a", int 1)], str "a"]),
    doc (c .each [.meet (lst [int 1]) .listKind, .hole]),
    doc (c .sum [.meet .listKind (l [int 1, int 2])]),
    doc (c .each [.meet .mapKind (lst [int 1]), .hole]),
    ([], m [("t", l [int 1]), ("x", c .each [p ["t"], .hole])], dm []),
    ([], m [("t", mk [("a", int 1)]), ("x", c .pack [p ["t"], .hole])], dm []),
    ([], m [("t", l [int 1, int 2]), ("x", c .at [p ["t"], int 1])], dm [])]

/-- A call in a spread's template over a sibling the data alone
supplies (#1088), which reads the sibling as the data writes it at each
member, so that the data's own output is held to what the call makes:
`each`, `emit`, `pack`, `sum` and `at`, over one member and two, two
nodes, an empty selection and no member, against an output the call
doesn't make, and with no output written; and outside a spread, where
the schema alone can't build the call. -/
def spreadDataCases : List (Decls × Val × Data) :=
  let rule : Val := mp [("match", mp [("name", .string)]), ("body", lst [nd ["name"]])]
  let node (name : String) : Data := dm [("name", js name), ("kids", jl [])]
  let one (fs : List (String × Val)) : Val := m [("items", tmpl (m fs))]
  let eachS : Val := one [("tree", .listKind), ("out", c .each [rel 1 ["tree"], .hole])]
  let emitS : Val := one [("tree", .listKind), ("out", c .emit [rel 1 ["tree"], rule])]
  let sumS : Val := one [("ns", .listKind), ("total", c .sum [rel 1 ["ns"]])]
  let mem (tree out : List Data) : Data := dm [("tree", jl tree), ("out", jl out)]
  let items (ms : List (String × Data)) : Data := dm [("items", dm ms)]
  [([], eachS, items [("x", mem [node "n0"] [node "n0"])]),
    ([], eachS, items [("x", mem [node "n0"] [js "n0"])]),
    ([], eachS, items [("x", dm [("tree", jl [node "n0"])])]),
    ([], emitS, items [("x", mem [node "n0"] [js "n0"])]),
    ([], emitS, items [("x", mem [node "n0"] [js "zz"])]),
    ([], emitS, items [("x", mem [node "n0", node "n1"] [js "n0", js "n1"])]),
    ([], emitS, items [("x", mem [node "n0"] [js "n0"]), ("y", mem [node "n1"] [js "n1"])]),
    ([], emitS, items [("x", mem [node "n0"] [js "n1"]), ("y", mem [node "n1"] [js "n0"])]),
    ([], emitS, items []),
    ([], emitS, items [("x", mem [] [])]),
    ([], m [("items", m [("x", m [("tree", .listKind), ("out", c .emit [rel 1 ["tree"], rule])])])],
      items [("x", mem [node "n0"] [js "n0"])]),
    ([], one [("names", .listKind), ("out", c .pack [rel 1 ["names"], int 1])],
      items [("x", dm [("names", jl [js "a", js "b"]), ("out", dm [("a", j 1), ("b", j 1)])])]),
    ([], sumS, items [("x", dm [("ns", jl [j 1, j 2]), ("total", j 3)])]),
    ([], sumS, items [("x", dm [("ns", jl [j 1, j 2]), ("total", j 4)])]),
    ([], one [("ns", .listKind), ("first", c .at [rel 1 ["ns"], int 0])],
      items [("x", dm [("ns", jl [j 5, j 6]), ("first", j 5)])]),
    ([], one [("ns", .listKind), ("first", c .at [rel 1 ["ns"], int 0])],
      items [("x", dm [("ns", jl [j 5, j 6]), ("first", j 6)])])]

/-- The rows of both, in the three modes, with the one class `vetP` gives. -/
def emitDataRows : IO Unit := do
  IO.println "# A bag met with its own kind, `list & [1]` or `map & {a: 1}`, read as the bag"
  IO.println "# by each call that reads a bag's members, in rows kb0 on; and such a call in a"
  IO.println "# spread's template over a sibling the data alone supplies, read at each member"
  IO.println "# as the data writes it (#1088), in rows sd0 on."
  pathRows "kb" kindBagCases
  pathRows "sd" spreadDataCases
