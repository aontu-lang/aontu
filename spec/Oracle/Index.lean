import Oracle.Base

/-! The oracle's cases for `index(up?)`, a position as an integer. -/

open Aontu
open Case

/-- `index(up)` (ruling 90): what `key(up)` answers, as an integer, where
the level it names is a position in a list, counted as `key`'s level is,
0 the value's own and 1 where none is written; a level that is a map's
key, one past the top and a level not written as an integer of no sign
are the schema's error. In a generator's template it reads where each
child lands, in a `filter`'s condition the position the member takes in
the result, and in a declaration's body where the use places it. Each
document comes with the data the definition generates and with data it
refuses The checker
reads no `filter`, so they carry no theorem. -/
def indexUpCases : List (Decls × Val × Data) :=
  let ix (n : Val) : Val := .call .index [n]
  let ix1 : Val := .call .index []
  let x1 (v : Data) : Data := dm [("x", v)]
  let big (n : ℤ) : Val := .lit (.num (.biginteger ⟨n⟩))
  let hosts : Val := lst [str "a", str "b", str "c"]
  let xs : Val := lst [str "p", str "q", str "r"]
  [([], m [("x", lst [str "a", ix (int 0)])], x1 (jl [js "a", j 1])),
    ([], m [("x", lst [str "a", ix (int 0)])], x1 (jl [js "a", j 2])),
    ([], m [("x", lst [m [("p", ix1)], m [("p", ix1)]])], x1 (jl [dm [("p", j 0)], dm [("p", j 1)]])),
    ([], m [("x", lst [m [("p", ix (int 1))], m [("p", ix (int 1))]])], x1 (jl [dm [("p", j 0)], dm [("p", j 0)]])),
    ([], m [("x", lst [str "a", lst [str "b", m [("p", ix (int 2))]]])],
      x1 (jl [js "a", jl [js "b", dm [("p", j 1)]]])),
    ([], m [("x", lst [str "a", ix (big 0)])], x1 (jl [js "a", j 1])),
    ([], m [("x", lst [lst [str "a", m [("p", ix (big 2))]]])], x1 (jl [jl [js "a", dm [("p", j 0)]]])),
    ([], m [("x", .meet (lst [str "a", ix (int 0)]) (lst [.string, .integer]))], x1 (jl [js "a", j 1])),
    ([], m [("x", lst [str "a", .meet (ix (int 0)) (int 1)])], x1 (jl [js "a", j 1])),
    ([], m [("x", lst [str "a", .meet (ix (int 0)) (int 2)])], x1 (jl [js "a", j 2])),
    ([], m [("x", m [("a", ix (int 0))])], x1 (dm [("a", j 0)])),
    ([], m [("x", lst [m [("p", int 1), ("q", ix (int 0))]])], x1 (jl [dm [("p", j 1), ("q", j 0)]])),
    ([], m [("x", ix (int 0))], x1 (j 0)),
    ([], m [("x", lst [ix (int 3)])], x1 (jl [j 0])),
    ([], m [("x", lst [ix (int (-1))])], x1 (jl [j 0])),
    ([], m [("x", m [("0", ix (int 0))])], x1 (dm [("0", j 0)])),
    ([], m [("x", lst [ix (.lit (.num (.float (.dyadic 3 (-1)))))])], x1 (jl [j 0])),
    ([], m [("x", lst [ix (str "a")])], x1 (jl [j 0])),
    ([], m [("x", lst [ix (.lit (.bool true))])], x1 (jl [j 0])),
    ([], m [("n", int 0), ("x", lst [str "a", ix (p ["n"])])], dm [("n", j 0), ("x", jl [js "a", j 1])]),
    ([], m [("hosts", hosts), ("nodes", .call .each [p ["hosts"], m [("host", .hole), ("port", .call .add [int 8000, ix1])]])],
      dm [("hosts", jl [js "a", js "b", js "c"]), ("nodes", jl [dm [("host", js "a"), ("port", j 8000)],
        dm [("host", js "b"), ("port", j 8001)], dm [("host", js "c"), ("port", j 8002)]])]),
    ([], m [("hosts", hosts), ("nodes", .call .each [p ["hosts"], m [("host", .hole), ("port", .call .add [int 8000, ix1])]])],
      dm [("hosts", jl [js "a", js "b", js "c"]), ("nodes", jl [dm [("host", js "a"), ("port", j 8000)],
        dm [("host", js "b"), ("port", j 8000)], dm [("host", js "c"), ("port", j 8002)]])]),
    ([], m [("xs", xs), ("y", .call .each [p ["xs"], ix (int 0)])],
      dm [("xs", jl [js "p", js "q", js "r"]), ("y", jl [j 0, j 1, j 2])]),
    ([], m [("xs", lst [lst [str "p", str "q"], lst [str "r"]]),
        ("y", .call .each [p ["xs"], .call .each [.hole, lst [ix (int 1), ix (int 0), ix (int 2)]]])],
      dm [("xs", jl [jl [js "p", js "q"], jl [js "r"]]),
        ("y", jl [jl [jl [j 0, j 1, j 0], jl [j 1, j 1, j 0]], jl [jl [j 0, j 1, j 1]]])]),
    ([], m [("xs", lst [lst [str "p", str "q"], lst [str "r"]]), ("y", .call .each [p ["xs"], .call .each [.hole, ix (int 2)]])],
      dm [("xs", jl [jl [js "p", js "q"], jl [js "r"]])]),
    ([], m [("xs", xs), ("back", .call .each [p ["xs"], .call .at [p ["xs"], .call .sub [int (-1), ix (int 0)]]])],
      dm [("xs", jl [js "p", js "q", js "r"]), ("back", jl [js "r", js "q", js "p"])]),
    ([], m [("xs", xs), ("back", .call .each [p ["xs"], .call .at [p ["xs"], .call .sub [int (-1), ix (int 0)]]])],
      dm [("xs", jl [js "p", js "q", js "r"]), ("back", jl [js "p", js "q", js "r"])]),
    ([], m [("y", .call .pack [lst [str "p", str "q"], m [("i", ix1)]])], dm []),
    ([], m [("y", .call .pack [m [("a", lst [str "p", str "q"])], .call .each [.hole, ix (int 0)]])],
      dm [("y", dm [("a", jl [j 0, j 1])])]),
    ([], m [("v", .call .emit [lst [int 7, int 8], m [("match", .any), ("body", lst [ix (int 0)])]])],
      dm [("v", jl [j 0, j 1])]),
    ([], m [("v", .call .emit [lst [int 7, int 8], m [("match", .any), ("body", lst [m [("i", ix1)]])]])],
      dm [("v", jl [dm [("i", j 0)], dm [("i", j 1)]])]),
    ([], m [("v", .call .emit [lst [int 7, int 8], m [("match", .any), ("body", lst [ix (int 0)])]])],
      dm [("v", jl [j 7, j 8])]),
    ([], m [("y", .filter (lst [int 5, int 1, int 1, int 7]) (.call (.bnd .above) [ix (int 0)]))],
      dm [("y", jl [j 5, j 7])]),
    ([], m [("y", .filter (lst [int 0, int 0, int 2]) (ix (int 0)))], dm [("y", jl [j 0])]),
    ([], m [("y", .filter (lst [int 0, int 0, int 2]) (ix (int 0)))], dm [("y", jl [j 0, j 0])]),
    ([], m [("y", lst [str "a", .call .apply [int 1, .call .add [.hole, ix (int 0)]]])], dm [("y", jl [js "a", j 2])]),
    ([], m [("y", lst [.call .apply [int 1, m [("v", .hole), ("i", ix1)]]])], dm [("y", jl [dm [("v", j 1), ("i", j 0)]])]),
    ([], m [("y", .call .apply [lst [str "p", str "q"], m [("first", ix (int 0))]])], dm []),
    ([("T", ix (int 0))], m [("x", lst [str "a", .alias "T"])], x1 (jl [js "a", j 1])),
    ([("T", ix (int 0))], m [("x", lst [str "a", .alias "T"])], x1 (jl [js "a", j 0])),
    ([("T", ix (int 0))], m [("x", m [("a", .alias "T")])], x1 (dm [("a", j 0)])),
    ([("T", m [("i", ix1)])], m [("x", lst [.alias "T", .alias "T"])], x1 (jl [dm [("i", j 0)], dm [("i", j 1)]])),
    ([("T", .call .add [int 1, ix (int 0)])], m [("x", lst [str "a", .alias "T"])], x1 (jl [js "a", j 2])),
    ([], m [("xs", lst [str "a", ix (int 0)]), ("y", p ["xs"])], dm [("xs", jl [js "a", j 1]), ("y", jl [js "a", j 1])]),
    ([], m [("x", .meet (.list [] (some (m [("i", ix1)])) false) (lst [m [], m []]))],
      x1 (jl [dm [("i", j 0)], dm [("i", j 1)]])),
    ([], m [("x", .list [] (some (m [("i", ix1)])) false)], x1 (jl [dm [("i", j 0)], dm [("i", j 1)]])),
    ([], m [("x", .list [] (some (m [("i", ix1)])) false)], x1 (jl [dm [("i", j 1)]])),
    ([], m [("x", .call .each [lst [int 1], m [("0", ix (int 0))]])], dm []),
    ([], m [("x", .filter (m [("0", m [("a", int 1)])]) (m [("a", ix (int 1))]))], x1 (dm [])),
    ([], m [("x", .filter (lst [m [("a", int 0)]]) (m [("a", ix (int 1))]))], x1 (jl [dm [("a", j 0)]]))]

/-- The rows of `index`, numbered from ix0, in `oracle paths`. -/
def indexUpRows : IO Unit := do
  IO.println "# index(up) follows in rows ix0 on (ruling 90): the position of the level up"
  IO.println "# levels above as an integer, 0 the value's own and 1 where none is written, in"
  IO.println "# a list, a generator's template, an emit body, a filter's condition, apply, a"
  IO.println "# declaration's body and a spread's template; a map's key, a level past the top"
  IO.println "# and one not written as an integer of no sign are the schema's error."
  pathRows "ix" indexUpCases
