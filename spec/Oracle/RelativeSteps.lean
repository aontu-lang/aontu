import Oracle.Gen

/-! The oracle's cases for a relative path whose steps spell the start of its own place. -/

open Aontu
open Case

/-- A relative path reads from the map around it, so its steps name keys
there and never the place it's written at, though they may be spelled
alike: under a key its first step repeats, further down, in a list's
element, in what `each`, `pack` and a spread make, in a sum, a `maybe`
or a check, and in a copy by a name or a path. Only a path that climbs
to a map around it, or a rooted one that names it, reads itself. -/
def nearPathCases : List (Decls × Val × Data) :=
  let near : String × Val := ("b", rel 1 ["d"])
  let d3 : String × Val := ("d", int 3)
  let both : Val := m [near, d3]
  let port : Val := m [("port", m [("port", .integer), ("admin", c .plus [rel 1 ["port"], int 1])])]
  let least : Val := m [("d", m [("b", c (.bnd .min) [rel 1 ["d"]]), d3])]
  let e0 : Data := dm []
  let d (n : Data) : Data := dm [("d", n)]
  [([], m [("d", both)], e0),
    ([], m [("d", m [near])], e0),
    ([], m [("d", m [near])], d (d (j 4))),
    ([], m [("d", m [near, ("d", .integer)])], d (d (j 4))),
    ([], m [("d", m [near, ("d", .integer)])], e0),
    ([], port, dm [("port", dm [("port", j 80)])]),
    ([], port, dm [("port", dm [("port", j 80), ("admin", j 80)])]),
    ([], m [("x", m [("y", m [("a", rel 1 ["x", "y"]), ("x", m [("y", int 3)])])])], e0),
    ([], m [("l", lst [m [("a", rel 1 ["l"]), ("l", int 3)]])], e0),
    ([], m [("d", .call .each [lst [int 1], both])], e0),
    ([], m [("d", .call .pack [lst [str "p"], both])], e0),
    ([], m [("d", .map [("x", false, m [d3])] (some (m [near])) false)], e0),
    ([], m [("d", m [("b", .call .maybe [rel 1 ["d"]])])], e0),
    ([], least, d (dm [("b", j 4)])),
    ([], least, d (dm [("b", j 2)])),
    ([("c", both)], m [("d", .alias "c")], e0),
    ([], m [("t", both), ("d", p ["t"])], e0),
    ([], m [("d", m [("d", rel 1 ["d"])])], e0),
    ([], m [("d", m [("b", rel 2 ["d"])])], e0),
    ([], m [("d", m [("b", p ["d"])])], e0)]

theorem nearPathCases_checkable : ∀ c ∈ nearPathCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem nearPath_verdict_exact : ∀ c ∈ nearPathCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (nearPathCases_checkable c hc).1 (nearPathCases_checkable c hc).2 v

/-- The documents of `nearPathCases` that generate, each written out. -/
def nearGenCases : List (Decls × Val) :=
  let both : Val := m [("b", rel 1 ["d"]), ("d", int 3)]
  [([], m [("d", both)]),
    ([], m [("port", m [("port", int 80), ("admin", c .plus [rel 1 ["port"], int 1])])]),
    ([], m [("x", m [("y", m [("a", rel 1 ["x", "y"]), ("x", m [("y", int 3)])])])]),
    ([], m [("l", lst [m [("a", rel 1 ["l"]), ("l", int 3)]])]),
    ([], m [("d", .call .pack [lst [str "p"], both])]),
    ([], m [("d", m [("b", .call .maybe [rel 1 ["d"]])])]),
    ([("c", both)], m [("d", .alias "c")])]

def nearPathRows : IO Unit := do
  IO.println "# A relative path whose steps spell the start of its own place reads the key"
  IO.println "# beside it all the same, in rows ns0 on: under a key its first step repeats,"
  IO.println "# further down, in a list, in what a call or a spread makes, under a call, a"
  IO.println "# check or a sum, and in a copy. A path that climbs to the map it's in, and a"
  IO.println "# rooted one that names it, still read themselves."
  pathRows "ns" nearPathCases

def nearGenRows : IO Unit := do
  IO.println "# A relative path whose steps spell the start of its own place, in rows ns0 on,"
  IO.println "# each written as it would be under any other key."
  writeRows "ns" nearGenCases
