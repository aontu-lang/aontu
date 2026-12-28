import Oracle.Gen
import Oracle.Base

/-! The oracle's cases for a `filter` or an `emit` in what another call reads. What its condition, its pattern, its
body, or its replacement reads may come from a call declared after it, and it waits for that call as it does standing
alone (#1335). -/

open Aontu
open Case

/-- What stands at `v`, and at a `w` it may read. -/
abbrev ReadThere := List (String × Val)

/-- A number a call makes: at `v`, and where a path at `v` leads. -/
def madeNumber : List ReadThere :=
  let one : Val := c .sum [lst [int 0, int 1]]
  [[("v", one)], [("v", p ["w"]), ("w", one)]]

/-- A map with that number: made in it, and read there by a path. -/
def madeMap : List ReadThere :=
  let one : Val := c .sum [lst [int 0, int 1]]
  [[("v", m [("n", one)])], [("v", m [("n", p ["w"])]), ("w", one)]]

/-- A list a call makes, one a path at `v` leads to, and one written with an element a call makes. -/
def madeList : List ReadThere :=
  let two : Val := c .at [lst [lst [int 1, int 2]], int 0]
  [[("v", two)], [("v", p ["w"]), ("w", two)], [("v", lst [p ["w"]]), ("w", c .sum [lst [int 0, int 1]])]]

/-- A text a call makes, and one a path at `v` leads to. -/
def madeText : List ReadThere :=
  let q : Val := c .join [lst [str "q"], str ""]
  [[("v", q)], [("v", p ["w"]), ("w", q)]]

/-- Two templates, the first for what `pat` admits. -/
def twoTemplates (pat : Val) : Val :=
  lst [m [("match", pat), ("body", lst [str "a"])], m [("match", .any), ("body", lst [str "b"])]]

/-- Each call beside what it reads: a table that an `emit` takes stands in it, and by a name too. -/
def givenCalls : List (Decls × Val × ReadThere) :=
  let v : Val := p ["v"]
  let nums : Val := lst [int 1, int 2]
  let maps : Val := lst [m [("n", int 1)], m [("n", int 2)]]
  let on (x : Val) (ms : List ReadThere) : List (Decls × Val × ReadThere) := ms.map fun o => ([], x, o)
  let table (n t : Val) (ms : List ReadThere) : List (Decls × Val × ReadThere) :=
    on (c .emit [n, t]) ms ++ ms.map fun o => ([("R", t)], c .emit [n, .alias "R"], o)
  on (.filter nums v) madeNumber ++ on (.filter maps v) madeMap ++ on (.filter maps (m [("n", v)])) madeNumber ++
    on (.filter (.filter nums v) .any) madeNumber ++ table nums (twoTemplates v) madeNumber ++
    table maps (twoTemplates v) madeMap ++ table maps (twoTemplates (m [("n", v)])) madeNumber ++
    table (lst [int 1]) (m [("match", int 1), ("body", lst [v])]) madeList ++
    table (lst [int 1]) (m [("match", int 1), ("replace", m [("a", v)]), ("body", lst [str "a-b"])]) madeText

/-- Each in what an `each` and a `pack` read, with what it reads declared after it and before it. -/
def givenCallDocs : List (Decls × Val) :=
  let sum : Val := c .sum [.filter (lst [int 1, int 2]) (p ["v"])]
  let orders (ds : Decls) (x : Val) (o : ReadThere) : List (Decls × Val) :=
    [(ds, m (("x", x) :: o)), (ds, m (o ++ [("x", x)]))]
  givenCalls.flatMap (fun (ds, x, o) =>
    orders ds (c .each [x, .hole]) o ++ orders ds (c .pack [m [("k", x)], .hole]) o) ++
    madeNumber.flatMap fun o => orders [] sum o

/-- A table an `emit` reads by a path, with a mark in it: it counts where another call reads what the `emit` makes as it
does where the `emit` stands alone. -/
def givenTableDocs : List (Decls × Val) :=
  let one : Val := lst [int 1]
  [(one, m [("match", int 1), ("body", lst [m [("a", int 1), ("b", hide (int 2))]])]),
    (one, m [("match", int 1), ("body", hide (lst [str "a"]))]),
    (lst [m [("n", int 1)]], m [("match", m [("n", type .integer)]), ("body", lst [str "a"])])].flatMap fun (n, t) =>
    let x : Val := c .emit [n, p ["q"]]
    [x, c .each [x, .hole], c .pack [m [("k", x)], .hole]].map fun x => ([], m [("x", x), ("q", t)])

/-- Such a call read by a check, and by a call beside data: a value it admits and one it refuses. What the call waits
for is made from the schema alone, or from what the data give. -/
def givenVerdictCases : List (Decls × Val × Data) :=
  let v : Val := p ["v"]
  let open_ (k : Val) : Val := .list [] (some k) false
  let got : Val := .filter (lst [int 1, int 2]) v
  let letters : Val := c .emit [lst [int 1, int 2], twoTemplates v]
  let alone : List (String × Val) := [("v", c .sum [lst [int 0, int 1]])]
  let given : List (String × Val) := [("ns", open_ .integer), ("v", c .sum [p ["ns"]])]
  let on (x : Val) (yes no : Data) : List (Decls × Val × Data) :=
    let ns : String × Data := ("ns", jl [j 0, j 1])
    [(alone, []), (given, [ns])].flatMap fun (o, d) => [m (("x", x) :: o), m (o ++ [("x", x)])].flatMap fun S =>
      [yes, no].map fun k => ([], S, dm (("x", k) :: d))
  on (c .each [got, .hole]) (jl [j 1]) (jl [j 2]) ++
    on (c .each [letters, .hole]) (jl [js "a", js "b"]) (jl [js "b", js "b"]) ++ on (c .sum [got]) (j 1) (j 0) ++
    on (.meet .integer (c (.bnd .neq) [c .sum [got]])) (j 0) (j 1) ++
    on (.meet (open_ .integer) (.len (c .sum [got]))) (jl [j 3]) (jl [j 3, j 4]) ++
    on (.meet (open_ .integer) (.nof (int 1) [got])) (jl [j 1]) (jl [j 2]) ++
    on (.meet (open_ .integer) (.must got "m")) (jl [j 1]) (jl [j 2]) ++
    on (.meet (open_ (open_ .string)) (.contains letters (int 1))) (jl [jl [js "a", js "b"]]) (jl [jl [js "b", js "b"]])

def givenCallRows : IO Unit := do
  IO.println "# A filter or an emit in what another call or a check reads, where a call declared after it"
  IO.println "# makes what its condition or its table reads (#1335), beside data: rows gk0 on."
  pathRows "gk" givenVerdictCases

def givenCallGenRows : IO Unit := do
  IO.println "# What a filter or an emit writes in what another call reads, where a call declared after"
  IO.println "# it makes what its condition, its table, or its replacement reads (#1335), and the"
  IO.println "# marks of a table it reads by a path: rows gv0 on."
  writeRows "gv" (givenCallDocs ++ givenTableDocs)
