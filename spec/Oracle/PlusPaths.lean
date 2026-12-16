import Oracle.Base

/-! The oracle's cases for a path into a `+` still to be made. -/

open Aontu
open Case

/-- A path into a `+` still to be made names nothing, as no sum the schema
makes supplies its steps, so it is the schema's error (ruling 147): a
`+` of two maps read at a member of either operand and at a key neither
holds, and at its own place, which waits; a map beside a number and
beside a list; operands that are paths; a relative path; a path two
steps in; a `+` inside another, met with a map, inside a list, hidden,
marked as a type, read through another path and under a key; data that
gives the place; a path in an operand that reads the `+` itself, and one
beside it; a `+` the data makes, beside a number with data and without,
and beside a list; `null` beside a number and a list beside a number; a
sum of two lists, read; and `maybe` over such a path and over the place. -/
def plusPathCases : List (Decls × Val × Data) :=
  let pl (a b : Val) : Val := .call .plus [a, b]
  let ma : Val := m [("a", int 1)]
  let md : Val := m [("d", int 2)]
  let mm : Val := pl ma md
  [([], m [("x", mm), ("y", p ["x", "d"])], dm []),
    ([], m [("x", mm), ("y", p ["x", "a"])], dm []),
    ([], m [("x", mm), ("y", p ["x", "zz"])], dm []),
    ([], m [("x", mm), ("y", p ["x"])], dm []),
    ([], m [("x", pl ma (int 1)), ("y", p ["x", "a"])], dm []),
    ([], m [("x", pl ma (lst [int 1])), ("y", .path [.key "x", .idx 0])], dm []),
    ([], m [("x", pl (p ["p"]) (p ["q"])), ("p", ma), ("q", md), ("y", p ["x", "d"])], dm []),
    ([], m [("x", mm), ("y", rel 1 ["x", "d"])], dm []),
    ([], m [("x", pl (m [("a", m [("b", int 1)])]) md), ("y", p ["x", "a", "b"])], dm []),
    ([], m [("x", pl mm (m [("e", int 3)])), ("y", p ["x", "e"])], dm []),
    ([], m [("x", .meet mm md), ("y", p ["x", "d"])], dm []),
    ([], m [("x", lst [mm]), ("y", .path [.key "x", .idx 0, .key "d"])], dm []),
    ([], m [("x", hide mm), ("y", p ["x", "d"])], dm []),
    ([], m [("x", type mm), ("y", p ["x", "d"])], dm []),
    ([], m [("x", mm), ("z", p ["x"]), ("y", p ["z", "d"])], dm []),
    ([], m [("x", m [("q", mm)]), ("y", p ["x", "q", "d"])], dm []),
    ([], m [("x", mm), ("y", p ["x", "d"])], dm [("x", dm [("a", j 1), ("d", j 2)])]),
    ([], m [("x", pl ma (m [("d", p ["x", "a"])]))], dm []),
    ([], m [("x", m [("s", mm), ("y", rel 1 ["s", "d"])])], dm []),
    ([], m [("k", .integer), ("x", pl (p ["k"]) (int 1)), ("y", p ["x", "a"])], dm [("k", j 2)]),
    ([], m [("k", .integer), ("x", pl (p ["k"]) (int 1)), ("y", p ["x", "a"])], dm []),
    ([], m [("k", .any), ("x", pl (p ["k"]) (lst [int 1])), ("y", .path [.key "x", .idx 0])],
      dm [("k", .list [j 5])]),
    ([], m [("x", pl (.lit .null) (int 1)), ("y", p ["x", "a"])], dm []),
    ([], m [("x", pl (lst [int 1]) (int 1)), ("y", .path [.key "x", .idx 0])], dm []),
    ([], m [("x", pl (lst [int 1]) (lst [int 2])), ("y", .path [.key "x", .idx 1])], dm []),
    ([], m [("x", mm), ("y", .call .maybe [p ["x", "d"]])], dm []),
    ([], m [("x", mm), ("y", .call .maybe [p ["x"]])], dm [])]

theorem plusPathCases_checkable : ∀ c ∈ plusPathCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem plus_path_verdict_exact : ∀ c ∈ plusPathCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (plusPathCases_checkable c hc).1 (plusPathCases_checkable c hc).2 v

/-- The same paths where a `match` the data decides stands (ruling 124):
a `+` of two maps as a result, which may supply any member until the
data takes it, so a path into it waits, and is the data's error once the
data takes it, as it is when the data takes the other result; a path to
such a `+` as a result, likewise; and a `+` whose operand is such a
`match`, which is still a `+`, so a path into it names nothing. A
`match` over a path is no checkable term, so these carry no theorem. -/
def plusPathSelectCases : List (Decls × Val × Data) :=
  let pl (a b : Val) : Val := .call .plus [a, b]
  let ma : Val := m [("a", int 1)]
  let md : Val := m [("d", int 2)]
  let res : Val := .select (p ["k"]) [(int 2, pl ma md)] (some (m [("b", int 1)]))
  let via : Val := .select (p ["k"]) [(int 1, p ["t", "z"])] (some (m [("b", int 1)]))
  [([], m [("k", .integer), ("x", res), ("y", p ["x", "d"])], dm []),
    ([], m [("k", .integer), ("x", res), ("y", p ["x", "d"])], dm [("k", j 2)]),
    ([], m [("k", .integer), ("x", res), ("y", p ["x", "d"])], dm [("k", j 3)]),
    ([], m [("k", .integer), ("t", m [("z", pl ma md)]), ("x", via), ("y", p ["x", "d"])], dm []),
    ([], m [("k", .integer), ("t", m [("z", pl ma md)]), ("x", via), ("y", p ["x", "d"])], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", pl (.select (p ["k"]) [(int 1, ma)] (some md)) md), ("y", p ["x", "d"])],
      dm [])]

def plusPathRows : IO Unit := do
  IO.println "# A path into a `+` still to be made names nothing (ruling 147), in rows ps0"
  IO.println "# on: no sum the schema makes supplies its steps, so it is the schema's error,"
  IO.println "# where the operands are two maps, a map and a scalar or a list, kinds, paths"
  IO.println "# and what the data gives, and the `+` stands alone, in a meet, a list, a key"
  IO.println "# or under a mark. A path to the place itself waits, and so does `maybe`."
  IO.println "# Rows pt0 on hold such a `+` where a `match` the data decides stands: a path"
  IO.println "# into its place waits, and is the data's error once the data takes it. A path"
  IO.println "# into a `+` whose operand is such a `match` is the schema's error, as above."
  pathRows "ps" plusPathCases
  pathRows "pt" plusPathSelectCases
