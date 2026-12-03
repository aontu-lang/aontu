import Oracle.Base

/-! The oracle's cases for `outer(up?)`, the member of an outer generator. -/

open Aontu
open Case

/-- `outer(n)` (ruling 91): inside a generator's template, the member of
the generator `n` levels further out than the one that binds `_`,
`outer(0)` being `_` and `outer()` `outer(1)`; each construct that binds
`_` is a level, `each`, `pack` (its template and its key), an `emit`
body, a `filter`'s condition and `apply`. A count past the generators
around it, in a spread's template or a name's body, where the count
starts again, and one not written as an integer of no sign are the
schema's error, and so is a named table whose body holds one, where it
is used. Each document comes with the data the definition generates and
with data it refuses The checker
reads no `filter`, so they carry no theorem. -/
def outerCases : List (Decls × Val × Data) :=
  let o (n : Val) : Val := .call .outer [n]
  let o1 : Val := .call .outer []
  let pl (a b : Val) : Val := .call .plus [a, b]
  let atk (d : Val) (k : String) : Val := .call .at [d, str k]
  let ea (d t : Val) : Val := .call .each [d, t]
  let em (s : Val) (b : List Val) : Val := .call .emit [s, m [("match", .any), ("body", lst b)]]
  let big (n : ℤ) : Val := .lit (.num (.biginteger ⟨n⟩))
  let ab : Val := lst [str "a", str "b"]
  let xy : Val := lst [str "x", str "y"]
  let jab : Data := jl [js "a", js "b"]
  let jxy : Data := jl [js "x", js "y"]
  [([], m [("as", ab), ("bs", xy), ("out", ea (p ["as"]) (ea (p ["bs"]) (pl (pl o1 (str "-")) .hole)))],
      dm [("as", jab), ("bs", jxy), ("out", jl [jl [js "a-x", js "a-y"], jl [js "b-x", js "b-y"]])]),
    ([], m [("as", ab), ("bs", xy), ("out", ea (p ["as"]) (ea (p ["bs"]) (pl (pl o1 (str "-")) .hole)))],
      dm [("as", jab), ("bs", jxy), ("out", jl [jl [js "x-a", js "y-a"], jl [js "x-b", js "y-b"]])]),
    ([], m [("xs", lst [m [("p", str "a-"), ("m", m [("k", str "1")])], m [("p", str "b-"), ("m", m [("k", str "2")])]]),
        ("out", ea (p ["xs"]) (.call .pack [atk .hole "m", pl (atk o1 "p") .hole]))],
      dm [("xs", jl [dm [("p", js "a-"), ("m", dm [("k", js "1")])], dm [("p", js "b-"), ("m", dm [("k", js "2")])]]),
        ("out", jl [dm [("k", js "a-1")], dm [("k", js "b-2")]])]),
    ([], m [("m", m [("a", m [("n", int 1), ("xs", xy)]), ("b", m [("n", int 2), ("xs", lst [str "z"])])]),
        ("out", .call .pack [p ["m"], ea (atk .hole "xs") (lst [atk o1 "n", .hole])])],
      dm [("m", dm [("a", dm [("n", j 1), ("xs", jxy)]), ("b", dm [("n", j 2), ("xs", jl [js "z"])])]),
        ("out", dm [("a", jl [jl [j 1, js "x"], jl [j 1, js "y"]]), ("b", jl [jl [j 2, js "z"]])])]),
    ([], m [("m", m [("a", lst [int 1, int 2]), ("b", lst [int 3])]), ("out", .call .pack [p ["m"], ea .hole (lst [.keyUp 1, o1])])],
      dm [("m", dm [("a", jl [j 1, j 2]), ("b", jl [j 3])]),
        ("out", dm [("a", jl [jl [js "0", jl [j 1, j 2]], jl [js "1", jl [j 1, j 2]]]), ("b", jl [jl [js "0", jl [j 3]]])])]),
    ([], m [("svcs", lst [m [("name", str "web"), ("ports", lst [int 80, int 443])], m [("name", str "db"), ("ports", lst [int 5432])]]),
        ("out", em (p ["svcs"]) [ea (atk .hole "ports") (pl (pl (atk o1 "name") (str ":")) .hole)])],
      dm [("svcs", jl [dm [("name", js "web"), ("ports", jl [j 80, j 443])], dm [("name", js "db"), ("ports", jl [j 5432])]]),
        ("out", jl [js "web:80", js "web:443", js "db:5432"])]),
    ([], m [("as", lst [m [("k", int 1), ("ks", lst [int 1])], m [("k", int 2), ("ks", lst [int 3])]]),
        ("out", .filter (p ["as"]) (m [("ks", ea (atk .hole "ks") (atk o1 "k"))]))],
      dm [("as", jl [dm [("k", j 1), ("ks", jl [j 1])], dm [("k", j 2), ("ks", jl [j 3])]]),
        ("out", jl [dm [("k", j 1), ("ks", jl [j 1])]])]),
    ([], m [("out", .call .apply [m [("n", int 2), ("xs", lst [int 1, int 3])], ea (atk .hole "xs") (.call .add [atk o1 "n", .hole])])],
      dm [("out", jl [j 3, j 5])]),
    ([], m [("as", ab), ("bs", xy), ("out", ea (p ["as"]) (em (p ["bs"]) [pl o1 .hole]))],
      dm [("as", jab), ("bs", jxy), ("out", jl [jl [js "ax", js "ay"], jl [js "bx", js "by"]])]),
    ([], m [("as", lst [m [("k", int 1)], m [("k", int 2)]]),
        ("bs", lst [m [("k", int 1), ("v", str "x")], m [("k", int 2), ("v", str "y")], m [("k", int 1), ("v", str "z")]]),
        ("out", ea (p ["as"]) (.call .pick [.filter (p ["bs"]) (m [("k", atk o1 "k")]), str "v"]))],
      dm [("as", jl [dm [("k", j 1)], dm [("k", j 2)]]),
        ("bs", jl [dm [("k", j 1), ("v", js "x")], dm [("k", j 2), ("v", js "y")], dm [("k", j 1), ("v", js "z")]]),
        ("out", jl [jl [js "x", js "z"], jl [js "y"]])]),
    ([], m [("xs", lst [int 1, int 2]), ("out", ea (p ["xs"]) (.call .apply [int 10, .call .add [o1, .hole]]))],
      dm [("xs", jl [j 1, j 2]), ("out", jl [j 11, j 12])]),
    ([], m [("xs", lst [int 1, int 2]), ("out", ea (p ["xs"]) (.call .apply [int 10, .call .add [o1, .hole]]))],
      dm [("xs", jl [j 1, j 2]), ("out", jl [j 20, j 20])]),
    ([], m [("gs", lst [m [("p", str "a-"), ("xs", xy)], m [("p", str "b-"), ("xs", lst [str "z"])]]),
        ("out", ea (p ["gs"]) (.call .pack [atk .hole "xs", .hole, pl (atk o1 "p") .hole]))],
      dm [("gs", jl [dm [("p", js "a-"), ("xs", jxy)], dm [("p", js "b-"), ("xs", jl [js "z"])]]),
        ("out", jl [dm [("a-x", js "x"), ("a-y", js "y")], dm [("b-z", js "z")]])]),
    ([], m [("xs", lst [int 1, int 2]), ("out", ea (p ["xs"]) (.call .add [o (int 0), int 1]))],
      dm [("xs", jl [j 1, j 2]), ("out", jl [j 2, j 3])]),
    ([], m [("as", ab), ("bs", lst [str "x"]), ("out", ea (p ["as"]) (ea (p ["bs"]) (pl (o (int 1)) .hole)))],
      dm [("as", jab), ("bs", jl [js "x"]), ("out", jl [jl [js "ax"], jl [js "bx"]])]),
    ([], m [("as", lst [str "a"]), ("bs", lst [str "b", str "c"]), ("cs", lst [str "x"]),
        ("out", ea (p ["as"]) (ea (p ["bs"]) (ea (p ["cs"]) (pl (pl (o (int 2)) o1) .hole))))],
      dm [("as", jl [js "a"]), ("bs", jl [js "b", js "c"]), ("cs", jl [js "x"]),
        ("out", jl [jl [jl [js "abx"], jl [js "acx"]]])]),
    ([], m [("as", lst [str "a"]), ("bs", lst [str "x"]), ("out", ea (p ["as"]) (ea (p ["bs"]) (pl (o (big 1)) .hole)))],
      dm [("as", jl [js "a"]), ("bs", jl [js "x"]), ("out", jl [jl [js "ax"]])]),
    ([], m [("xs", lst []), ("out", ea (p ["xs"]) (ea (lst [int 1]) o1))], dm [("xs", jl []), ("out", jl [])]),
    ([("T", .call .emit [.hole, m [("match", .any), ("body", lst [o (int 0)])]])],
      m [("x", .call .emit [lst [int 1, int 2], .alias "T"])], dm [("x", jl [j 1, j 2])]),
    ([("T", .call .emit [.hole, m [("match", .any), ("body", lst [ea (lst [str "a", str "b"]) (pl o1 .hole)])]])],
      m [("x", .call .emit [xy, .alias "T"])], dm [("x", jl [js "xa", js "xb", js "ya", js "yb"])]),
    ([("T", .call .emit [.hole, m [("match", .any), ("body", lst [o1])]])], m [("x", int 1)], dm [("x", j 1)]),
    ([], m [("x", o1)], dm []),
    ([], m [("x", o (int 0))], dm []),
    ([], m [("x", ea (lst [int 1]) o1)], dm []),
    ([], m [("x", ea (lst [int 1]) (ea (lst [int 2]) (o (int 2))))], dm []),
    ([], m [("x", ea (lst [int 1]) (ea (lst [int 2]) (.map [] (some (m [("v", o1)])) false)))], dm []),
    ([("t", .call .add [o1, int 1])], m [("x", ea (lst [int 1]) (ea (lst [int 2]) (.alias "t")))], dm []),
    ([("T", .call .emit [.hole, m [("match", .any), ("body", lst [o1])]])], m [("x", .call .emit [lst [int 1], .alias "T"])], dm []),
    ([("T", m [("match", .any), ("body", lst [o1])])], m [("x", .call .emit [lst [int 1], .alias "T"])], dm []),
    ([("T", .call .emit [.hole, m [("match", .any), ("body", lst [o1])]])],
      m [("x", ea (lst [int 5]) (.call .emit [lst [int 1], .alias "T"]))], dm []),
    ([], m [("x", ea (lst [int 1]) (ea (lst [int 2]) (o (str "a"))))], dm []),
    ([], m [("x", ea (lst [int 1]) (ea (lst [int 2]) (o (.lit (.num (.float (.dyadic 3 (-1))))))))], dm []),
    ([], m [("x", ea (lst [int 1]) (ea (lst [int 2]) (o (int (-1)))))], dm []),
    ([], m [("x", ea (lst [int 1]) (ea (lst [int 2]) (o (big (-1)))))], dm []),
    ([], m [("x", ea (lst [int 1]) (ea (lst [int 2]) (o (.call .add [int 1, int 1]))))], dm []),
    ([], m [("x", ea (lst [int 0]) (ea (lst [int 7]) (o o1)))], dm []),
    ([], m [("x", ea (lst [int 0]) (ea (lst [int 7]) (o .hole)))], dm []),
    ([], m [("x", ea (lst [int 1]) (ea (lst [int 2]) (.call .outer [int 1, int 2])))], dm [])]

/-- The rows of `outer`, numbered from ou0, in `oracle paths`. -/
def outerRows : IO Unit := do
  IO.println "# outer(n) follows in rows ou0 on (ruling 91): the member of the generator n"
  IO.println "# levels out from the one that binds `_`, each, pack, an emit body, a filter's"
  IO.println "# condition and apply each a level; a count past the generators, in a spread's"
  IO.println "# template or a name's body, and one not written as an integer of no sign are"
  IO.println "# the schema's error, as is a named table whose body holds one, where it is used."
  pathRows "ou" outerCases
