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
and the member closes none. So does one a result holds, a level down, in
the default or in another such result, or none where it takes none; one
there that reads the data, or whose subject reads the waiting match's
own place, stands for every result it could take, and one whose
pattern reads there closes the cycle its default does. So it does
under a choice, a meet, a rider, a preference, a `+` or a call, and
where its subject or its result is a relative path, as a relative path
in a call or a check there reads where the call stands. What a waiting
`match` chooses by is read wherever a path steps through it, so a
subject or a pattern that leads back beneath its place is a cycle, a
member another term supplies or not, unless the `match` reads there
itself, which the data supplies. One in a result that names its own
whole place is a cycle, as it is on its own, and one that reads
beneath its place stands for every result. A pattern that is a path
leading elsewhere closes none, and a `match` with one waits for it, in
a result or not. A generator whose source leads beneath its place
through a result, or in a result of a `match` the source is, is a
cycle, and so is one a result holds (ruling 139); and a path that steps
through another path reads what that one names. A template in a result reads
at its members once the data takes the result, so a cycle it closes is
the data's, a path or a map; one the document writes, a path to a
waiting `match` or to a member it supplies, reads there already. A
document that is a list, a rider or a `match` holds the rule as a map
does, before any `match` waits too: names that read each other, a
member that reads itself, and a generator whose source leads beneath
its place. A `match` over a path is no checkable term, so these carry
no theorem. -/
def resultCycleCases : List (Decls × Val × Data) :=
  let k2 (r d : Val) : Val := .select (p ["k"]) [(int 2, r)] (some d)
  let doc (x y : Val) : Val := m [("k", .integer), ("x", x), ("y", y)]
  let ya : Val := m [("a", p ["y"])]
  let a1 : Val := m [("a", int 1)]
  let xa : Val := p ["x", "a"]
  let on2 (r d : Val) : Val := .select (int 1) [(int 2, r)] (some d)
  let on1 (r d : Val) : Val := .select (int 1) [(int 1, r)] (some d)
  let tr (t : Val) : Val := m [("t", t), ("r", .select (p ["x", "t"]) [(int 1, ya)] (some a1))]
  let ma (v : Val) : Val := m [("a", v)]
  let y : Val := p ["y"]
  let v1 : Val := m [("v", int 1)]
  let bc (s : Val) : Val := .select s [(int 1, m [("b", int 1)])] (some (m [("b", int 2)]))
  let one (k : String) : Val := .select (p [k]) [(int 2, a1)] (some (ma (int 2)))
  let by1 (q r d : Val) : Val := .select (int 1) [(q, r)] (some d)
  let own (s : Val) : Val := .select s [(int 1, int 3)] (some (int 4))
  let c1 : Val := m [("c", int 1)]
  let at0 (ks : List String) : Val := .path (.idx 0 :: ks.map .key)
  let on0 (r d : Val) : Val := .select (at0 ["k"]) [(int 2, r)] (some d)
  let l0 (x y : Val) : Val := lst [m [("k", .integer), ("x", x), ("y", y)]]
  let y0 : Val := ma (at0 ["y"])
  let xa0 : Val := at0 ["x", "a"]
  let qb : Val := p ["x", "q", "b"]
  let q (t : Val) : Val := ms [("q", m [])] t
  let b1 : Val := m [("b", int 1)]
  let qb1 : Val := m [("q", b1)]
  let w : String × Val := ("w", m [("b", y)])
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
    ([], doc (k2 ya a1) (m [("w", xa)]), dm [("k", j 1)]),
    ([], doc (k2 (on2 ya a1) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (on2 ya a1) a1) xa, dm []),
    ([], doc (k2 (on1 ya a1) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (m [("b", on2 ya a1)]) (m [("b", a1)])) (p ["x", "b", "a"]), dm [("k", j 1)]),
    ([], m [("k", .integer), ("j", .integer),
        ("x", k2 (.select (p ["j"]) [(int 2, ya)] (some a1)) a1), ("y", xa)], dm [("k", j 1), ("j", j 1)]),
    ([], doc (k2 (.select (int 1) [(int 2, ya)] none) a1) xa, dm [("k", j 1)]),
    ([], m [("k", .integer), ("j", int 1), ("x", k2 (.select (p ["j"]) [(int 2, ya)] (some a1)) a1),
        ("y", xa)], dm [("k", j 1)]),
    ([], doc (k2 a1 (on1 ya a1)) xa, dm [("k", j 2)]),
    ([], doc (k2 a1 (on2 ya a1)) xa, dm [("k", j 2)]),
    ([], doc (k2 (on1 (on2 ya a1) a1) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (.select (p ["k"]) [(int 3, ya)] (some a1)) a1) xa, dm [("k", j 1)]),
    ([], m [("k", .integer), ("q", int 2), ("x", k2 (.select (int 1) [(p ["q"], ya)] (some a1)) a1),
        ("y", xa)], dm [("k", j 1)]),
    ([], doc (k2 (tr (int 2)) (m [("t", int 3), ("r", a1)])) (p ["x", "r", "a"]), dm [("k", j 1)]),
    ([], doc (k2 (tr (int 1)) (m [("t", int 3), ("r", a1)])) (p ["x", "r", "a"]), dm [("k", j 1)]),
    ([], doc (k2 (ma (on2 y (int 1))) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (on2 y (int 1))) a1) xa, dm []),
    ([], doc (k2 (ma (on1 y (int 1))) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (m [("b", on2 y (int 1))])) (ma (m [("b", int 1)]))) (p ["x", "a", "b"]), dm [("k", j 1)]),
    ([], doc (k2 (ma (.or [(0, int 3), (0, on2 y (int 1))])) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.or [(0, int 3), (0, on1 y (int 1))])) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.meet (on2 y (int 1)) .integer)) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.meet (on1 y (int 1)) .integer)) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.ride .deprecate (on2 y (int 1)) [])) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.ride .deprecate (on1 y (int 1)) [])) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.or [(1, on2 y (int 1)), (0, .integer)])) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.or [(1, on1 y (int 1)), (0, .integer)])) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.call .plus [int 1, on2 y (int 1)])) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.call .plus [int 1, on1 y (int 1)])) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.call .upper [on2 y (str "a")])) (ma (str "b"))) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.call .add [int 1, y])) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.select y [(int 3, int 4)] (some (int 1)))) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (.select (rel 2 ["y"]) [(int 3, int 4)] (some (int 1)))) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (on1 (rel 2 ["y"]) (int 1))) a1) xa, dm [("k", j 1)]),
    ([], doc (k2 (ma (on2 (rel 2 ["y"]) (int 1))) a1) xa, dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (m [("a", .call .add [int 1, rel 1 ["b"]]), ("b", rel 1 ["a"])]) a1)],
      dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (m [("a", .len (rel 1 ["b"])), ("b", rel 1 ["a"])]) a1)], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (m [("a", .call .maybe [rel 1 ["b"]]), ("b", rel 1 ["a"])]) a1)],
      dm [("k", j 1)]),
    ([], m [("x", one "y"), ("y", xa)], dm []),
    ([], m [("x", one "y"), ("y", .meet xa .integer)], dm []),
    ([], doc (k2 (one "y") a1) xa, dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", one "w"), ("w", k2 xa (int 5))], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", .select (p ["k"]) [(p ["q", "y"], a1)] (some (ma (int 2)))), ("q", m [("y", xa)])],
      dm [("k", j 1)]),
    ([], m [("x", one "y"), ("y", .integer)], dm [("y", j 2)]),
    ([], m [("x", .meet (m [("k", .integer)]) (bc (p ["q"]))), ("q", p ["x", "k"])], dm [("x", dm [("k", j 1)])]),
    ([], m [("x", .meet a1 (.select y [(int 2, m [("b", int 1)])] (some (m [("c", int 2)])))), ("y", xa)], dm []),
    ([], m [("x", .meet (m [("k", .integer)]) (bc (p ["x", "k"]))), ("y", p ["x", "k"])], dm [("x", dm [("k", j 1)])]),
    ([], doc (.meet (ma .integer) (k2 (ma y) a1)) xa, dm [("k", j 1)]),
    ([], doc (.meet a1 (k2 (ma y) (m [("b", int 2)]))) xa, dm [("k", j 1)]),
    ([], doc (.meet a1 (k2 (m [("b", y)]) (m [("b", int 2)]))) xa, dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", .call .pack [p ["z", "a"], v1]), ("z", k2 (ma (p ["x", "b"])) (ma (m [])))],
      dm [("k", j 1)]),
    ([], m [("k", .integer), ("a", .meet (m [("t", m [("k", m [])])])
        (.call .pack [k2 (p ["a", "t"]) (m [("k", m [])]), v1]))], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", .call .pack [k2 xa (m []), v1])], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", ma (.call .pack [k2 (p ["x", "a", "b"]) (m []), v1]))], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (ma (.call .pack [on2 xa (m []), v1])) (ma (m [])))], dm [("k", j 1)]),
    ([], doc (k2 (ma (.filter y (m []))) (ma (m []))) xa, dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (ma (.call .pack [p ["x", "a", "b"], v1])) a1)], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (ma (.call .pack [p ["x", "a", "b"], v1])) (ma (m [("b", m [])])))],
      dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (ma y) a1), ("z", p ["x"]), ("y", p ["z", "a"])], dm [("k", j 1)]),
    ([], doc (k2 (ma (p ["y", "b"])) (ma (m [("b", int 1)]))) xa, dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (ma (p ["w", "b"])) a1), ("w", y), ("y", m [("b", xa)])], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (ma (p ["w", "b"])) a1), ("w", y), ("y", m [("b", int 1), ("c", xa)])],
      dm [("k", j 1)]),
    ([], doc (k2 (ma (own xa)) a1) xa, dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 (ma (own xa)) a1)], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", k2 a1 (ma (own xa)))], dm []),
    ([], m [("k", .integer), ("x", k2 (m [("b", m [("c", own (p ["x", "b", "c"]))])]) (m [("b", c1)]))],
      dm [("k", j 1)]),
    ([], doc (k2 (.meet (m [("b", int 1)]) (.select (p ["x", "b"]) [(int 1, c1)] (some (m [("c", y)]))))
        (m [("c", int 3)])) (p ["x", "c"]), dm [("k", j 1)]),
    ([], doc (k2 (.meet (m [("b", int 2)]) (by1 (p ["x", "b"]) c1 (m [("c", y)]))) (m [("c", int 3)]))
        (p ["x", "c"]), dm [("k", j 1)]),
    ([], m [("v", by1 (p ["v", "z"]) (m [("y", p ["w"])]) (m [("y", int 1)])), ("w", p ["v", "y"])], dm []),
    ([], m [("v", by1 (p ["v", "z"]) (m [("y", int 1)]) (m [("y", int 2)]))],
      dm [("v", dm [("z", j 1), ("y", j 1)])]),
    ([], m [("q", int 1), ("k", .integer), ("x", k2 (ma (by1 (p ["q"]) (int 4) (int 1))) a1), ("y", xa)],
      dm [("k", j 2), ("y", j 4)]),
    ([], m [("q", int 1), ("k", .integer), ("x", k2 (ma (by1 (p ["q"]) (int 4) (int 1))) a1), ("y", xa)],
      dm [("k", j 2), ("y", j 1)]),
    ([], m [("q", .integer), ("k", .integer), ("x", k2 (ma (by1 (p ["q"]) (int 4) (int 1))) a1), ("y", xa)],
      dm [("k", j 2), ("q", j 3), ("y", j 4)]),
    ([], m [("j", .integer), ("k", .integer),
        ("x", k2 (ma (.select (p ["j"]) [(p ["q", "w"], int 4)] (some (int 1)))) a1), ("y", xa),
        ("q", m [("w", int 3)])], dm [("k", j 2), ("j", j 3), ("y", j 4)]),
    ([], m [("q", int 1), ("x", ma (by1 (p ["q"]) (int 4) (int 1))), ("y", xa)], dm [("y", j 4)]),
    ([], m [("q", int 1), ("x", ma (by1 (p ["q"]) (int 4) (int 1))), ("y", xa)], dm [("y", j 1)]),
    ([], m [("q", int 1), ("x", by1 (p ["q"]) a1 (ma (int 2))), ("y", xa)], dm [("y", j 1)]),
    ([], doc (k2 (q (m [("b", y)])) qb1) qb, dm [("k", j 1)]),
    ([], doc (k2 (q (m [("b", y)])) qb1) qb, dm [("k", j 2)]),
    ([], m [("k", .integer), w, ("x", k2 (q (p ["w"])) qb1), ("y", qb)], dm [("k", j 1)]),
    ([], m [("k", .integer), w, ("x", k2 (.list [m []] (some (p ["w"])) false) (lst [b1])),
        ("y", .path [.key "x", .idx 0, .key "b"])], dm [("k", j 1)]),
    ([], m [("k", .integer), ("w", y), ("x", k2 (q (p ["w"])) (m [("q", int 1)])), ("y", p ["x", "q"])],
      dm [("k", j 1)]),
    ([], m [("k", .integer), ("w", k2 (m [("b", y)]) b1), ("x", q (p ["w"])), ("y", qb)], dm [("k", j 1)]),
    ([], m [("k", .integer), ("w", k2 (m [("t", m [("b", y)])]) (m [("t", b1)])), ("x", q (p ["w", "t"])), ("y", qb)],
      dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", q (k2 (m [("b", y)]) b1)), ("y", qb)], dm [("k", j 1)]),
    ([], m [("k", .integer),
        ("x", k2 (.map [("c", false, m [])] (some (m [("b", .select (p ["q", "y"]) [(int 3, int 2)] none)])) false)
          (m [("c", m [])])), ("q", m [("y", p ["x", "c", "b"])])],
      dm [("k", j 2), ("q", dm [("y", j 1)])]),
    ([], l0 (on0 y0 a1) xa0, jl [dm [("k", j 1)]]),
    ([], l0 (on0 y0 a1) xa0, jl [dm [("k", j 2)]]),
    ([], l0 (on0 y0 a1) xa0, jl [dm []]),
    ([], l0 (on0 a1 y0) xa0, jl [dm [("k", j 2)]]),
    ([], lst [.select (.path [.idx 1]) [(int 2, ma (.path [.idx 2]))] (some a1), .integer, .path [.idx 0, .key "a"]],
      jl [dm [], j 1]),
    ([], .meet (lst [m [("k", .integer), ("y", xa0)]]) (lst [m [("x", on0 y0 a1)]]), jl [dm [("k", j 1)]]),
    ([], lst [m [("x", on2 y0 a1), ("y", xa0)]], jl [dm []]),
    ([], l0 (on0 (ma (m [("b", at0 ["y"])])) (ma (m [("b", int 1)]))) xa0, jl [dm [("k", j 1)]]),
    ([], .ride .deprecate (doc (k2 ya a1) xa) [], dm [("k", j 1)]),
    ([], hide (doc (k2 ya a1) xa), dm [("k", j 1)]),
    ([], on1 (doc (k2 ya a1) xa) a1, dm [("k", j 1)]),
    ([], .select .integer [(int 2, m [("a", y), ("y", p ["a"])])] (some a1), dm []),
    ([], lst [.path [.idx 1], .path [.idx 0]], jl [j 1, j 1]),
    ([], lst [m [("x", y0), ("y", xa0)]], jl [dm []]),
    ([], lst [m [("a", at0 ["a"])]], jl [dm []]),
    ([], lst [m [("a", c .pack [at0 ["a", "b"], v1])]], jl [dm []]),
    ([], lst [c .pack [at0 ["a"], v1]], jl [dm []]),
    ([], .ride .deprecate (m [("x", y), ("y", p ["x"])]) [], dm [])]

def resultCycleRows : IO Unit := do
  IO.println "# A cycle any result of a `match` the data decides closes is the schema's"
  IO.println "# error, whatever the data takes (ruling 142), in rows wc0 on; a `match` the"
  IO.println "# schema settles, one a result holds among them, stands for the result it takes."
  pathRows "wc" resultCycleCases
