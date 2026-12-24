import Oracle.Gen

/-! The oracle's cases for a default that reads its value where it stands. -/

open Aontu
open Case

/-- A default is read where it stands, once what it reads has settled,
as any other value is: `*v` of a `match`, a sum or a fold is a default of
what the call gives, one of a path into what a call makes is a default
of the value there, and one written in a template, a name's body, or a
result reads the instance's own members, not the template's. A default
that reads as absence stands for nothing, and a `maybe` in one that names
nothing leaves its key out. A path that names nothing is the default's
error. -/
def defaultReadCases : List (Decls × Val × Data) :=
  let star (v : Val) : Val := .pref 1 v
  let or1 (v w : Val) : Val := .or [(1, v), (0, w)]
  let one : Val := lst [int 1]
  let k : String × Val := ("k", .integer)
  let k2 : Val := m [("k", int 2)]
  let w5 : String × Val := ("w", int 5)
  let made (v : Val) : Val := c .each [one, m [w5, ("x", v)]]
  let bag (t : Val) : Val := .map [("p", false, k2)] (some t) false
  let own (v : Val) : Val := m [k, ("q", v)]
  let el : Val := m [("x", int 1)]
  let mb (v : Val) : Val := c .maybe [v]
  let none' : Val := .select (p ["k"]) [(int 1, el)] (some (m [("y", int 2)]))
  let e0 : Data := dm []
  let mq (n : Data) : Data := dm [("m", dm [("p", dm [("q", n)])])]
  [([], m [("a", or1 (c .each [one, el]) (.list [] (some .any) false))], e0),
    ([], m [("a", or1 (c .each [one, el]) (.list [] (some .any) false))], dm [("a", .list [j 5])]),
    ([], m [("a", star (c .each [one, el]))], dm [("a", .list [dm [("x", j 1)]])]),
    ([], m [("a", or1 (c .pack [lst [str "k"], el]) (m []))], e0),
    ([], m [k, ("a", or1 none' (m []))], e0),
    ([], m [k, ("a", or1 none' (m []))], dm [("k", j 1), ("a", dm [("x", j 1)])]),
    ([], m [k, ("a", or1 none' (m []))], dm [("k", j 1), ("a", dm [("x", j 2)])]),
    ([], m [("a", or1 (p ["m", "x"]) .integer),
      ("m", .select (int 1) [(int 1, m [("x", int 5)])] (some (m [("x", int 6)])))], e0),
    ([], m [("a", or1 (.path [.key "m", .idx 0]) .integer), ("m", c .each [one, .hole])], e0),
    ([], m [("a", or1 (.path [.key "m", .idx 0]) .integer), ("m", c .each [one, .hole])], dm [("a", j 7)]),
    ([], m [("d", made (star (rel 1 ["w"])))], e0),
    ([], m [("d", made (or1 (m [("v", rel 2 ["w"])]) .string))], e0),
    ([], m [("d", made (star (rel 1 ["q"])))], e0),
    ([], m [("d", c .pack [lst [str "p"], m [w5, ("x", or1 (c .plus [rel 1 ["w"], int 1]) .integer)]])], e0),
    ([], m [("d", .select (int 1) [(int 1, m [w5, ("x", or1 (rel 1 ["w"]) .string)])] (some (int 3)))], e0),
    ([], m [("m", bag (own (star (rel 1 ["k"]))))], e0),
    ([], m [("m", bag (own (or1 (rel 1 ["k"]) (int 1))))], mq (j 2)),
    ([], m [("m", bag (own (or1 (rel 1 ["k"]) (int 1))))], mq (j 3)),
    ([], m [("m", bag (own (or1 (rel 1 ["k"]) .integer)))], mq (j 3)),
    ([], m [("m", bag (own (m [("r", or1 (rel 2 ["k"]) (int 1))])))], e0),
    ([], m [("m", .meet (.list [] (some (own (or1 (rel 1 ["k"]) (int 1)))) false) (lst [k2]))], e0),
    ([("c", own (or1 (rel 1 ["k"]) .integer))], m [("m", bag (.alias "c"))], mq (j 3)),
    ([], m [("x", star (m [("a", int 1), ("b", mb (rel 1 ["d"]))]))], e0),
    ([], m [("x", star (m [("a", int 1), ("b", mb (rel 1 ["d"]))]))], dm [("x", dm [("d", j 5)])]),
    ([], m [("x", star (m [("a", int 1), ("b", mb (rel 1 ["d"]))]))], dm [("x", dm [("b", j 2)])]),
    ([], star (m [("a", int 1), ("b", mb (rel 1 ["d"]))]), e0),
    ([], star (m [("a", int 1), ("b", mb (rel 1 ["d"]))]), dm [("d", j 5)]),
    ([], m [("x", star (m [("a", int 1), ("b", rel 1 ["d"])]))], e0),
    ([], m [("a", or1 (mb (p ["gone"])) (int 3))], e0),
    ([], m [("a", or1 (mb (p ["gone"])) (int 3))], dm [("a", j 3)])]

/-- What such defaults write where the data leaves them alone. -/
def defaultGenCases : List (Decls × Val) :=
  let star (v : Val) : Val := .pref 1 v
  let or1 (v w : Val) : Val := .or [(1, v), (0, w)]
  let one : Val := lst [int 1]
  let k2 : Val := m [("k", int 2)]
  let w5 : String × Val := ("w", int 5)
  let own (v : Val) : Val := m [("k", .integer), ("q", v)]
  let bag (t : Val) : Val := .map [("p", false, k2)] (some t) false
  let absent (k : String) : Val := c .maybe [rel 1 [k]]
  [([], m [("a", or1 (c .each [one, m [("x", int 1)]]) (.list [] (some .any) false))]),
    ([], m [("a", or1 (.path [.key "m", .idx 0]) .integer), ("m", c .each [one, .hole])]),
    ([], m [("a", or1 (p ["m", "x"]) .integer), ("m", .select (int 1) [(int 1, m [("x", int 5)])] none)]),
    ([], m [("d", c .each [one, m [w5, ("x", or1 (m [("v", rel 2 ["w"])]) .string)]])]),
    ([], m [("d", c .pack [lst [str "p"], m [w5, ("x", star (c .plus [rel 1 ["w"], int 1]))]])]),
    ([], m [("m", bag (own (star (rel 1 ["k"]))))]),
    ([], m [("m", bag (own (or1 (rel 1 ["k"]) (int 1))))]),
    ([], m [("m", bag (own (m [("r", or1 (rel 2 ["k"]) (int 1))])))]),
    ([], m [("m", .meet (.list [] (some (own (or1 (rel 1 ["k"]) (int 1)))) false) (lst [k2]))]),
    ([("c", own (or1 (rel 1 ["k"]) .integer))], m [("m", bag (.alias "c"))]),
    ([], m [("x", star (m [("a", int 1), ("b", absent "d")]))]),
    ([], m [("x", star (m [("a", int 1), ("b", absent "a")]))]),
    ([], m [("x", star (m [("a", int 1), ("b", absent "d"), ("d", absent "e")]))]),
    ([], star (m [("a", int 1), ("b", absent "d")]))]

def defaultReadRows : IO Unit := do
  IO.println "# A default reads its value where it stands, once what it reads has settled, in"
  IO.println "# rows dr0 on: over what a call makes, over a path into that, in what a call, a"
  IO.println "# result, a spread or a name makes, and with a `maybe` in it, against data that"
  IO.println "# leaves it, overrides it, or adds what it reads. One that reads as absence"
  IO.println "# stands for nothing, and one with a path to nothing in it is an error."
  pathRows "dr" defaultReadCases

def defaultGenRows : IO Unit := do
  IO.println "# What a default writes that reads its value where it stands, in rows dr0 on."
  writeRows "dr" defaultGenCases
