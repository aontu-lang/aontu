import Oracle.Base

/-! The oracle's cases for a cycle a result of a waiting `match` closes. -/

open Aontu
open Case

/-- A `match` the schema leaves to the data stands for every result the
data could take, so a cycle any of them closes is the schema's error,
whatever the data takes, as one in an arm of a choice is (ruling 142): a
result whose member reads a path that reads the member back, with no
data, where the data takes the other result, which lacks the member or
holds it, and where the data takes the result that closes the cycle; a
cycle in the default where the data takes the other result; and one a
level down, in a list, met with a kind on either side, in an arm of a
choice, through another path, in a map a level down and through another
`match` the data decides. A result whose own members read each other,
by absolute or relative paths, is a cycle too. A `match` the schema
settles stands for the result it takes, an error where that result closes
the cycle and valid where it doesn't, and a path with a key between it
and the member closes none. A `match` over a path is no checkable term,
so these carry no theorem. -/
def resultCycleCases : List (Decls × Val × Data) :=
  let k2 (r d : Val) : Val := .select (p ["k"]) [(int 2, r)] (some d)
  let doc (x y : Val) : Val := m [("k", .integer), ("x", x), ("y", y)]
  let ya : Val := m [("a", p ["y"])]
  let a1 : Val := m [("a", int 1)]
  let xa : Val := p ["x", "a"]
  [([], doc (k2 ya a1) xa, dm []),
    ([], doc (k2 ya (m [("b", int 1)])) xa, dm [("k", j 1)]),
    ([], doc (k2 ya a1) xa, dm [("k", j 1)]),
    ([], doc (k2 ya (m [("b", int 1)])) xa, dm [("k", j 2)]),
    ([], doc (k2 a1 ya) xa, dm [("k", j 2)]),
    ([], doc (k2 (m [("a", m [("v", p ["y"])])]) (m [("a", m [("v", int 1)])])) (p ["x", "a", "v"]),
      dm [("k", j 1)]),
    ([], doc (k2 (lst [p ["y"]]) (lst [int 1])) (p ["x", "0"]), dm [("k", j 1)]),
    ([], doc (k2 (m [("a", .meet (p ["y"]) .integer)]) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 ya a1) (.meet xa .integer), dm [("k", j 1)]),
    ([], doc (k2 (m [("a", .or [(0, p ["y"]), (0, int 3)])]) a1) xa, dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 ya a1), ("y", p ["z"]), ("z", xa)], dm [("k", j 1)]),
    ([], m [("k", .integer),
        ("w", m [("x", k2 (m [("a", p ["w", "y"])]) a1), ("y", p ["w", "x", "a"])])],
      dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (m [("a", p ["z", "b"])]) a1),
        ("z", .select (p ["k"]) [(int 3, m [("b", xa)])] (some (m [("b", int 2)])))], dm []),
    ([], m [("k", .integer), ("x", k2 (m [("a", p ["x", "b"]), ("b", xa)]) (m []))], dm []),
    ([], m [("k", .integer), ("x", k2 (m [("a", rel 1 ["b"]), ("b", rel 1 ["a"])]) (m []))], dm []),
    ([], m [("k", int 2), ("x", k2 ya a1), ("y", xa)], dm []),
    ([], m [("k", int 1), ("x", k2 ya a1), ("y", xa)], dm []),
    ([], doc (k2 ya a1) (m [("w", xa)]), dm [("k", j 1)])]

def resultCycleRows : IO Unit := do
  IO.println "# A cycle any result of a `match` the data decides closes is the schema's"
  IO.println "# error, whatever the data takes (ruling 142), in rows wc0 on; a `match` the"
  IO.println "# schema settles stands for the result it takes."
  pathRows "wc" resultCycleCases
