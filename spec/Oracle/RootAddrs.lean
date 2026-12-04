import Oracle.Base

/-! The oracle's cases for the address a captured `$` path or a relation's address in an included file generates. -/

open Aontu
open Case

/-- The sources the cases load, each a fixture of `test/spec/files`. -/
def rootAddrFiles : Decls :=
  let r0 : Val := .call .relate []
  [("@" ++ fx "cap_path.aontu", m [("a", m []), ("q", ad 0 ["a"]), ("r", ad 1 ["a"])]),
    ("@" ++ fx "cap_relate.aontu", m [("a", m []), ("u", .meet r0 (ad 0 ["a"]))]),
    ("@" ++ fx "cap_list.aontu", m [("a", m []), ("b", m []), ("l", .meet r0 (lst [ad 0 ["a"], ad 0 ["b"]]))]),
    ("@" ++ fx "cap_map.aontu", m [("a", m []), ("mp", .meet r0 (m [("x", ad 0 ["a"])]))]),
    ("@" ++ fx "cap_acyclic.aontu",
      m [("a", m [("d", .meet (.meet r0 (.call .acyclic [])) (lst [ad 0 ["b"]]))]), ("b", m [])]),
    ("@" ++ fx "cap_inverse.aontu",
      m [("a", m [("dependsOn", .meet (.meet r0 (.call .inverse [str "usedBy"])) (lst [ad 0 ["b"]]))]),
        ("b", m [("usedBy", .meet r0 (lst [ad 0 ["a"]]))])]),
    ("@" ++ fx "cap_each.aontu", m [("a", m []), ("l", .call .each [lst [int 1, int 2], m [("q", ad 0 ["a"])]])]),
    ("@" ++ fx "cap_emit.aontu", m [("k", int 5), ("l", lst [m [("a", int 1)], m [("a", int 2)]]),
      ("x", .call .emit [p ["l"], m [("match", .any), ("body", lst [p ["k"]])]])])]

/-- A captured `$` path in a source generates the global address of its
node where the source lands (ruling 35, `Addr.landedAt`), and a relative
one keeps its spelling: the source at the top, where nothing moves,
under a key, two keys down, and copied out of where it landed; in an
`each` template; as a spread's template with two members, each naming
its own; and an `emit` written in a source, whose source and body read
the source's root. Each document comes with the data the definition
generates and with data it refuses, the address as the file spells it
among them. -/
def rootAddrCases : List (Decls × Val × Data) :=
  let F := rootAddrFiles
  let A (ks : List String) : Data := .addr ⟨0, ks⟩
  let ld' (s : String) : Val := ld (fx s)
  let tpl (s : String) : Val := .meet (ms [] (ld' s)) (m [("m", m []), ("n", m [])])
  let pq (ks : List String) : Data := dm [("a", dm []), ("q", A ks), ("r", .addr ⟨1, ["a"]⟩)]
  [(F, ld' "cap_path.aontu", pq ["a"]),
    (F, ld' "cap_path.aontu", dm [("q", A ["b"])]),
    (F, m [("v", ld' "cap_path.aontu")], dm [("v", pq ["v", "a"])]),
    (F, m [("v", ld' "cap_path.aontu")], dm [("v", dm [("q", A ["a"])])]),
    (F, m [("w", m [("v", ld' "cap_path.aontu")])], dm [("w", dm [("v", pq ["w", "v", "a"])])]),
    (F, m [("w", m [("v", ld' "cap_path.aontu")])], dm [("w", dm [("v", dm [("q", A ["v", "a"])])])]),
    (F, m [("v", ld' "cap_path.aontu"), ("z", p ["v", "q"])], dm [("v", pq ["v", "a"]), ("z", A ["v", "a"])]),
    (F, m [("v", ld' "cap_path.aontu"), ("z", p ["v", "q"])], dm [("z", A ["a"])]),
    (F, m [("v", ld' "cap_each.aontu")],
      dm [("v", dm [("a", dm []), ("l", jl [dm [("q", A ["v", "a"])], dm [("q", A ["v", "a"])]])])]),
    (F, m [("v", ld' "cap_each.aontu")], dm [("v", dm [("l", jl [dm [("q", A ["a"])], dm [("q", A ["a"])]])])]),
    (F, m [("s", tpl "cap_path.aontu")],
      dm [("s", dm [("m", pq ["s", "m", "a"]), ("n", pq ["s", "n", "a"])])]),
    (F, m [("s", tpl "cap_path.aontu")], dm [("s", dm [("n", dm [("q", A ["s", "m", "a"])])])]),
    (F, m [("k", int 9), ("v", ld' "cap_emit.aontu")],
      dm [("k", j 9), ("v", dm [("k", j 5), ("l", jl [dm [("a", j 1)], dm [("a", j 2)]]), ("x", jl [j 5, j 5])])]),
    (F, m [("k", int 9), ("v", ld' "cap_emit.aontu")], dm [("v", dm [("x", jl [j 9, j 9])])])]

/-- A relation's address in a source names its node where the source
lands (ruling 35): a path value, a list and a map of them, `acyclic()`
and `inverse(k)` with its mirror, under a key, and the path value at the
top and as a spread's template with two members. Each document comes
with the data the definition generates and with data it refuses. -/
def rootRelateCases : List (Decls × Val × Data) :=
  let F := rootAddrFiles
  let A (ks : List String) : Data := .addr ⟨0, ks⟩
  let ld' (s : String) : Val := ld (fx s)
  let rel (ks : List String) : Data := dm [("a", dm []), ("u", A ks)]
  [(F, ld' "cap_relate.aontu", rel ["a"]),
    (F, ld' "cap_relate.aontu", dm [("u", A ["b"])]),
    (F, m [("v", ld' "cap_relate.aontu")], dm [("v", rel ["v", "a"])]),
    (F, m [("v", ld' "cap_relate.aontu")], dm [("v", dm [("u", A ["a"])])]),
    (F, m [("v", ld' "cap_list.aontu")], dm [("v", dm [("a", dm []), ("b", dm []), ("l", jl [A ["v", "a"], A ["v", "b"]])])]),
    (F, m [("v", ld' "cap_list.aontu")], dm [("v", dm [("l", jl [A ["a"], A ["b"]])])]),
    (F, m [("v", ld' "cap_map.aontu")], dm [("v", dm [("a", dm []), ("mp", dm [("x", A ["v", "a"])])])]),
    (F, m [("v", ld' "cap_map.aontu")], dm [("v", dm [("mp", dm [("x", A ["a"])])])]),
    (F, m [("v", ld' "cap_acyclic.aontu")], dm [("v", dm [("a", dm [("d", jl [A ["v", "b"]])]), ("b", dm [])])]),
    (F, m [("v", ld' "cap_acyclic.aontu")], dm [("v", dm [("a", dm [("d", jl [A ["v", "a"]])])])]),
    (F, m [("v", ld' "cap_inverse.aontu")],
      dm [("v", dm [("a", dm [("dependsOn", jl [A ["v", "b"]])]), ("b", dm [("usedBy", jl [A ["v", "a"]])])])]),
    (F, m [("v", ld' "cap_inverse.aontu")], dm [("v", dm [("b", dm [("usedBy", jl [A ["a"]])])])]),
    (F, m [("s", .meet (ms [] (ld' "cap_relate.aontu")) (m [("m", m []), ("n", m [])]))],
      dm [("s", dm [("m", rel ["s", "m", "a"]), ("n", rel ["s", "n", "a"])])]),
    (F, m [("s", .meet (ms [] (ld' "cap_relate.aontu")) (m [("m", m []), ("n", m [])]))],
      dm [("s", dm [("m", dm [("u", A ["s", "n", "a"])])])])]

/-- The rows of a captured `$` path and a relation's address in an
included file, numbered from ad0 and cr0, in `oracle paths`. -/
def rootAddrRows : IO Unit := do
  IO.println "# A captured $ path in an included file generates the global address of its"
  IO.println "# node (ruling 35), and a relative one keeps its spelling, in rows ad0 on: at"
  IO.println "# the top, under a key, two keys down, copied out, in an each template, as a"
  IO.println "# spread's template with two members, and an emit written in the file."
  pathRows "ad" rootAddrCases
  IO.println "# A relation's address in an included file names its node there (ruling 35), in"
  IO.println "# rows cr0 on: a path value, a list and a map of them, acyclic() and inverse(k)"
  IO.println "# with its mirror, and a spread's template with two members."
  pathRows "cr" rootRelateCases (verdict := vetG)
