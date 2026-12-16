import Oracle.Base

/-! The oracle's cases for a member's marked fields, handed to a template,
and for a marked member still waiting on a call. -/

open Aontu
open Case

/-- A generator hands each member to its template with the member's own
marked fields kept, `hide()` and `type()`, and drops only the members a
mark of their own leaves out (decision 110): `at` steps to such a field,
`_` copies it still marked, and a meet reaches it, through `pack` with a
key and without, `each`, `apply`, `emit` and a `filter`'s source. Each
document comes with the data the definition generates and with data it
refuses. -/
def markedMemberCases : List (Decls × Val × Data) :=
  let atc (d : Val) (ks : List Val) : Val := .call .at (d :: ks)
  let o1 (v : Data) : Data := dm [("out", v)]
  let hm : Val := m [("a", m [("n", hide (str "p")), ("v", int 1)])]
  let tm : Val := m [("a", m [("n", type (str "p")), ("v", int 1)])]
  let hx : Val := lst [m [("n", hide (int 1)), ("v", int 1)]]
  let tx : Val := lst [m [("n", type (int 1)), ("v", int 1)]]
  let hx2 : Val := lst [m [("n", hide (int 1)), ("v", int 1)], m [("n", int 2), ("v", int 2)]]
  let v1 : Data := dm [("v", j 1)]
  [([], m [("m", hm), ("out", .call .pack [p ["m"], .hole, atc .hole [str "n"]])], o1 (dm [("p", v1)])),
    ([], m [("m", hm), ("out", .call .pack [p ["m"], .hole, atc .hole [str "n"]])], o1 (dm [("a", v1)])),
    ([], m [("m", tm), ("out", .call .pack [p ["m"], .hole, atc .hole [str "n"]])], o1 (dm [("p", v1)])),
    ([], m [("m", tm), ("out", .call .pack [p ["m"], .hole, atc .hole [str "n"]])], o1 (dm [("a", v1)])),
    ([], m [("m", hm), ("out", .call .pack [p ["m"], atc .hole [str "v"], atc .hole [str "n"]])], o1 (dm [("p", j 1)])),
    ([], m [("m", hm), ("out", .call .pack [p ["m"], atc .hole [str "n"]])], o1 (dm [("a", js "p")])),
    ([], m [("m", hm), ("out", .call .pack [p ["m"], atc .hole [str "n"]])], o1 (dm [("a", js "q")])),
    ([], m [("m", tm), ("out", .call .pack [p ["m"], atc .hole [str "n"]])], o1 (dm [("a", js "p")])),
    ([], m [("m", hm), ("out", .call .pack [p ["m"], .hole])], o1 (dm [("a", v1)])),
    ([], m [("m", hm), ("out", .call .pack [p ["m"], .hole])], o1 (dm [("a", dm [("n", js "p"), ("v", j 1)])])),
    ([], m [("xs", hx), ("out", .call .each [p ["xs"], atc .hole [str "n"]])], o1 (jl [j 1])),
    ([], m [("xs", hx), ("out", .call .each [p ["xs"], atc .hole [str "n"]])], o1 (jl [])),
    ([], m [("xs", tx), ("out", .call .each [p ["xs"], atc .hole [str "n"]])], o1 (jl [j 1])),
    ([], m [("xs", lst [m [("n", type (m [("q", int 1)])), ("v", int 1)]]),
      ("out", .call .each [p ["xs"], atc .hole [str "n"]])], o1 (jl [dm [("q", j 1)]])),
    ([], m [("xs", hx), ("out", .call .each [p ["xs"], .hole])], o1 (jl [v1])),
    ([], m [("xs", hx), ("out", .call .each [p ["xs"], .meet .hole (m [("n", int 1)])])], o1 (jl [v1])),
    ([], m [("xs", hx), ("out", .call .each [p ["xs"], .meet .hole (m [("n", int 1)])])],
      o1 (jl [dm [("n", j 1), ("v", j 1)]])),
    ([], m [("xs", hx), ("out", .call .each [p ["xs"], .meet .hole (m [("n", int 2)])])], dm []),
    ([], m [("xs", lst [hide (m [("n", int 1)]), m [("n", int 2)]]),
      ("out", .call .each [p ["xs"], atc .hole [str "n"]])], o1 (jl [j 2])),
    ([], m [("x", m [("n", hide (int 1)), ("v", int 1)]), ("out", .call .apply [p ["x"], atc .hole [str "n"]])],
      o1 (j 1)),
    ([], m [("x", m [("n", hide (int 1)), ("v", int 1)]), ("out", .call .apply [p ["x"], .hole])], o1 v1),
    ([], m [("xs", hx), ("out", .call .emit [p ["xs"], m [("match", .any), ("body", lst [atc .hole [str "n"]])]])],
      o1 (jl [j 1])),
    ([], m [("xs", hx2), ("out", .call .pick [p ["xs"], str "n"])], o1 (jl [j 2]))]

/-- A `filter`'s source, read as a generator's: a condition reaches a
member's marked field. The checker reads no `filter`, so these cases
carry no theorem. -/
def markedFilterCases : List (Decls × Val × Data) :=
  let hx2 : Val := lst [m [("n", hide (int 1)), ("v", int 1)], m [("n", int 2), ("v", int 2)]]
  [([], m [("xs", hx2), ("out", .filter (p ["xs"]) (m [("n", int 2)]))],
      dm [("out", jl [dm [("n", j 2), ("v", j 2)]])]),
    ([], m [("xs", hx2), ("out", .filter (p ["xs"]) (m [("n", int 1)]))], dm [("out", jl [dm [("v", j 1)]])])]

theorem markedMemberCases_checkable : ∀ c ∈ markedMemberCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem marked_member_verdict_exact : ∀ c ∈ markedMemberCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (markedMemberCases_checkable c hc).1 (markedMemberCases_checkable c hc).2 v

/-- The rows of a member's marked fields, numbered from mk0, in `oracle paths`. -/
def markedMemberRows : IO Unit := do
  IO.println "# A generator hands each member to its template with the member's own marked"
  IO.println "# fields kept and drops only the marked members themselves (decision 110), in"
  IO.println "# rows mk0 on: at stepping to a hide() or type() field, _ copying it still"
  IO.println "# marked and a meet reaching it, through pack with a key and without, each,"
  IO.println "# apply, emit and a filter's source."
  pathRows "mk" (markedMemberCases ++ markedFilterCases)

/-- A member a mark leaves out is left out while its value still waits on
a call (ruling 149), as it's left out once the call is made: a `match`
and a sum, through `hide()` and `type()`, beneath the mark, in a hidden
member inside a map, met with a map, with data, and as a list's element,
alone and beside one that's written. A member no mark holds still
waits, and so does a path that copies the hidden member to a place
that's written, while a call that errs still errs, and one the document
settles is read. The checker decides no `match` on a path, so these
cases carry no theorem. -/
def pendingMarkCases : List (Decls × Val × Data) :=
  let mt : Val := .select (rel 1 ["k"]) [(int 1, int 2)] (some (int 3))
  let tb : Val := m [("k", .integer), ("m", mt)]
  let my : Val := .select (p ["y"]) [(int 1, int 2)] (some (int 3))
  let hy : String × Val := ("y", hide .integer)
  [([], m [("t", hide tb), ("x", int 1)], dm []),
    ([], m [("t", hide tb), ("x", int 1)], dm [("x", j 1)]),
    ([], m [("t", hide (m [("k", .integer), ("m", .call .plus [rel 1 ["k"], int 1])])), ("x", int 1)], dm []),
    ([], m [("t", type tb), ("x", int 1)], dm []),
    ([], m [("t", hide (m [("u", tb)])), ("x", int 1)], dm []),
    ([], m [("t", m [("u", hide tb), ("v", int 1)]), ("x", int 1)], dm []),
    ([], m [("t", .meet (hide tb) (m [("z", int 1)])), ("x", int 1)], dm []),
    ([], m [("t", hide (m [("k", int 1), ("m", mt)])), ("x", p ["t", "m"])], dm []),
    ([], m [("t", tb), ("x", int 1)], dm []),
    ([], m [("t", hide tb), ("x", p ["t"])], dm []),
    ([], m [("t", hide (m [("k", .string), ("m", c .upper [rel 1 ["k"]])])), ("x", int 1)], dm []),
    ([], m [("a", lst [hide my]), hy], dm []),
    ([], m [("a", lst [hide (m [("k", .integer), ("m", my)])]), hy], dm []),
    ([], m [("a", lst [type my, int 2]), hy], dm []),
    ([], m [("a", lst [hide (.call .plus [p ["y"], int 1])]), hy], dm []),
    ([], m [("a", lst [hide my, int 5]), hy], dm []),
    ([], m [("a", lst [my]), hy], dm []),
    ([], m [("a", lst [hide my]), ("y", int 1)], dm [])]

/-- The rows of a marked member still waiting on a call, numbered from pm0, in `oracle paths`. -/
def pendingMarkRows : IO Unit := do
  IO.println "# A member hide() or type() leaves out is left out while its value still"
  IO.println "# waits on a call (ruling 149), in rows pm0 on: a match and a sum, beneath"
  IO.println "# the mark, inside a map, met with a map, with data and as a list's element,"
  IO.println "# beside a member no mark holds, a copy of the member, a call that errs and"
  IO.println "# one the document settles."
  pathRows "pm" pendingMarkCases
