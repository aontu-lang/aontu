import Oracle.Base

/-! The oracle's cases for a bare `close()` and the value its place ends up with. -/

open Aontu
open Case

/-- Ruling 98: a bare `close()` seals the value its place ends up with,
whichever call made it, and a path that copies the place copies it
sealed. A place sealed beside a path, copied by another path: against a
key more and the keys it holds, met with a key more in the schema, with
the copy written first, through a second path, where the directive
stands at a member and the path takes the member or the whole map, with
a level beneath, and under a bare `open()`, which lifts the seal the
copy carries. A bare `close()` beside `copy`, of a path and of a
literal, beside `super` and `pref`, and at a member; a `copy` and a
`super` beneath the place it seals, in a member and in an element; a
definition whose body holds one, sealed for its instance; the directive
and the call in two maps met; a `copy` of a `copy`; a `copy` beside
another map, whose keys the seal takes too; a `copy` of a sealed value
and of an open one, each level sealed; a `copy` of a list, its length
fixed; and a bare `open()` beside the `copy` of a sealed value. -/
def sealedValueCases : List (Decls × Val × Data) :=
  let sl : Val := .ride .seals .any []
  let op : Val := .ride .lifts .any []
  let x1 : Val := m [("x", int 1)]
  let cp (v : Val) : Val := .call .copy [v]
  let sup (v : Val) : Val := .call .super [v]
  let viaB : Val := .meet sl (p ["b"])
  let doc (c : Val) : Val := m [("b", x1), ("a", viaB), ("c", c)]
  let a (v : Val) : Val := m [("a", v)]
  let ab (v : Val) : Val := m [("b", x1), ("a", v)]
  let on (k : String) (d : Data) : Data := dm [(k, d)]
  let x : Data := dm [("x", j 1)]
  let xy : Data := dm [("x", j 1), ("y", j 2)]
  let x2y : Data := dm [("x", j 2), ("y", j 2)]
  let pq : Data := dm [("x", dm [("p", j 1), ("q", j 2)])]
  let deep : Val := m [("x", m [("p", int 1)])]
  let typed (b : Val) : Decls := [("T", .ride .type b [])]
  [([], doc (p ["a"]), on "c" xy), ([], doc (p ["a"]), on "c" x),
    ([], doc (.meet (p ["a"]) (m [("y", int 2)])), dm []),
    ([], m [("c", p ["a"]), ("a", viaB), ("b", x1)], on "c" xy),
    ([], m [("b", x1), ("a", viaB), ("c", p ["a"]), ("d", p ["c"])], on "d" xy),
    ([], m [("b", x1), ("a", m [("m", viaB)]), ("c", p ["a", "m"])], on "c" xy),
    ([], m [("b", x1), ("a", m [("m", viaB)]), ("c", p ["a"])], on "c" (dm [("m", xy)])),
    ([], m [("b", deep), ("a", viaB), ("c", p ["a"])], on "c" pq),
    ([], doc (.meet op (p ["a"])), on "c" xy),
    ([], m [("b", x1), ("a", .meet sl (cp (p ["b"]))), ("c", p ["a"])], on "c" xy),
    ([], ab (.meet sl (cp (p ["b"]))), on "a" xy), ([], ab (.meet sl (cp (p ["b"]))), on "a" x),
    ([], a (.meet sl (cp x1)), on "a" xy),
    ([], a (.meet sl (sup x1)), on "a" x2y),
    ([], a (.meet sl (.call .pref [x1])), on "a" xy),
    ([], ab (m [("m", .meet sl (cp (p ["b"])))]), on "a" (dm [("m", xy)])),
    ([], a (.meet sl (m [("m", cp x1)])), on "a" (dm [("m", xy)])),
    ([], a (.meet sl (m [("m", sup x1)])), on "a" (dm [("m", x2y)])),
    ([], a (.meet sl (lst [cp x1])), on "a" (jl [xy])),
    (typed (m [("m", cp x1)]), m [("v", .alias "T")], on "v" (dm [("m", xy)])),
    (typed (cp x1), m [("v", .alias "T")], on "v" xy),
    (typed (m [("m", sup x1)]), m [("v", .alias "T")], on "v" (dm [("m", x2y)])),
    ([], m [("v", .meet (m [("x", sl)]) (m [("x", cp (m [("y", int 1)]))]))],
      on "v" (dm [("x", dm [("y", j 1), ("z", j 2)])])),
    ([], a (.meet sl (cp (cp x1))), on "a" xy),
    ([], a (.meet (.meet sl (cp x1)) (m [("y", int 2)])), on "a" (dm [("x", j 1), ("y", j 2), ("z", j 3)])),
    ([], a (.meet (.meet sl (cp x1)) (m [("y", int 2)])), on "a" xy),
    ([], a (.meet sl (cp (cl [("x", cl [("p", int 1)])]))), on "a" pq),
    ([], a (.meet sl (cp deep)), on "a" pq),
    ([], a (.meet sl (cp (lst [int 1, int 2]))), on "a" (jl [j 1, j 2, j 3])),
    ([], a (.meet op (cp (cl [("x", int 1)]))), on "a" xy)]

set_option maxRecDepth 8192 in
theorem sealedValueCases_checkable : ∀ c ∈ sealedValueCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem sealed_value_verdict_exact : ∀ c ∈ sealedValueCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (sealedValueCases_checkable c hc).1 (sealedValueCases_checkable c hc).2 v
