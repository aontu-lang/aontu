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
at the result's members before the data takes it, a path or a map, so a
cycle it closes there is the schema's error too (`spreadCycleCases`), as
is one the document writes, a path to a waiting `match` or to a member it
supplies. A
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

/-- A cycle a spread closes in one result of a waiting `match` is the
schema's error, as the same cycle is with the member written out
(decision 162): with no data and beside data that takes either result,
where the default holds it, where the template is a path, a name's body
or a relative path, where the whole result is a name or a path, in a
list, a level down, in a spread's own spread, where the template's
members read each other or the member's own, where the member is
optional, where a rider or a mark rides the result, and through another
path, and so where the reader alone is a `match` and the spread stands
outside one. The member may stand beside the `match` or in another one's
result, and so may the spread, a level down or more, but not each in
another result of one choice. A generator beside the spread may make it.
No member closes none, though the data give one. Nor does a result the
schema leaves, one the reader's own result leaves, a key between, or a
key that a `match` in the template tells apart. A `match` over a path is
no checkable term, so these carry no theorem. -/

def spreadCycleCases : List (Decls × Val × Data) :=
  let k : String × Val := ("k", .integer)
  let k2 (r d : Val) : Val := .select (p ["k"]) [(int 2, r)] (some d)
  let e : Val := m []
  let y : Val := p ["y"]
  let b (v : Val) : Val := m [("b", v)]
  let qb1 : Val := m [("q", b (int 1))]
  let q0 : Val := ms [("q", e)] (b y)
  let xqb : Val := p ["x", "q", "b"]
  let doc (x : Val) (more : List (String × Val) := []) : Val := m ([k, ("x", x), ("y", xqb)] ++ more)
  let alone (x : Val) : Val := m [("x", x), ("y", xqb)]
  let d0 : Data := dm []
  let d (n : ℤ) (h : IntegerLeaf n := by decide) : Data := dm [("k", j n h)]
  let opt (v : Val) (s : Val) : Val := .map [("q", true, v)] (some s) false
  let on (n : ℤ) (h : IntegerLeaf n := by decide) : Val := .select (int 1) [(int n h, q0)] (some qb1)
  let w : String × Val := ("w", b y)
  let j2 (r t : Val) : Val := .select (p ["j"]) [(int 2, r)] (some t)
  let own (v : Val) : Val := m [("q", e), ("k", v)]
  let loose (s : Val) : Val := .map [("k", false, .integer), ("x", false, s), ("y", true, xqb)] none false
  let bc : Val := m [("b", rel 1 ["c"]), ("c", rel 1 ["b"])]
  let two (x : Val) : List (Decls × Val × Data) :=
    let s := m [k, ("j", .integer), ("x", x)]
    let kj (a b : Data) : Data := dm [("k", a), ("j", b)]
    [([], s, d0), ([], s, kj (j 2) (j 2)), ([], s, kj (j 1) (j 1)), ([], s, kj (j 2) (j 1)), ([], s, kj (j 1) (j 2))]
  let r1 : Val := m [("q", m [("r", e)])]
  [([], doc (k2 (m [("q", b y)]) qb1), d0),
    ([], doc (k2 (m [("q", b y)]) qb1), d 1),
    ([], doc (k2 q0 qb1), d0),
    ([], alone q0, d0),
    ([], doc (k2 qb1 q0), d0),
    ([], doc (k2 qb1 q0), d 2),
    ([], doc (k2 (ms [("q", e)] (p ["w"])) qb1) [w], d0),
    ([("w", b y)], doc (k2 (ms [("q", e)] (.alias "w")) qb1), d0),
    ([("w", b y)], doc (k2 (ms [("q", e)] (.alias "w")) qb1), d 1),
    ([("w", q0)], doc (k2 (.alias "w") qb1), d 1),
    ([], m [k, ("x", k2 (.list [e] (some (b y)) false) (lst [b (int 1)])), ("y", .path [.key "x", .idx 0, .key "b"])], d0),
    ([], m [k, ("x", k2 (m [("a", q0)]) (m [("a", qb1)])), ("y", p ["x", "a", "q", "b"])], d 1),
    ([], doc (k2 (m [("q", ms [("b", e)] y)]) qb1), d 1),
    ([], m [k, ("x", k2 (ms [("q", m [("c", e)])] (tmpl (b y))) (m [("q", m [("c", b (int 1))])])),
        ("y", p ["x", "q", "c", "b"])], d 1),
    ([], m [k, ("x", k2 (ms [("q", e)] (m [("a", rel 1 ["b"]), ("b", rel 1 ["a"])])) e)], d 1),
    ([], m [k, ("x", k2 (ms [("q", e)] (m [("a", rel 1 ["b"]), ("b", int 1)])) e)], d 1),
    ([], m [k, ("x", k2 (ms [("q", e)] (m [("a", rel 1 ["b"]), ("b", int 1)])) e)], d 2),
    ([], doc (k2 (ms [("q", m [("r", y)])] (b (rel 1 ["r"]))) qb1), d 1),
    ([], doc (k2 (ms [("q", m [("r", int 1)])] (b (rel 1 ["r"]))) qb1), d 2),
    ([], doc (k2 (ms [("q", e), ("r", y)] (b (rel 2 ["r"]))) qb1), d 1),
    ([], doc (k2 (opt e (b y)) qb1), d0),
    ([], doc (k2 (opt e (b y)) qb1), d 1),
    ([], doc (k2 (opt (b y) .any) qb1), d 1),
    ([], doc (k2 (tmpl (b y)) qb1), d0),
    ([], doc (k2 (tmpl (b y)) qb1), d 1),
    ([], doc (k2 (tmpl (b y)) qb1), dm [("x", dm [("q", dm [])])]),
    ([], doc (k2 (tmpl (b y)) qb1), dm [("k", j 1), ("x", dm [("q", dm [])])]),
    ([], doc (k2 (tmpl (b y)) qb1), dm [("k", j 2), ("x", dm [("q", dm [])])]),
    ([], loose (k2 (tmpl (b y)) qb1), dm [("x", dm [("q", dm [])])]),
    ([], loose (k2 (tmpl (b y)) qb1), dm [("k", j 1), ("x", dm [("q", dm [])])]),
    ([], loose (k2 (tmpl (b y)) qb1), dm [("k", j 2), ("x", dm [("q", dm [])])]),
    ([], doc (.meet (m [("q", e)]) (k2 (tmpl (b y)) e)), d0),
    ([], doc (.meet (m [("q", e)]) (k2 (tmpl (b y)) e)), d 1),
    ([], doc (.meet (m [("q", e)]) (k2 (m [("q", b y)]) e)), d0),
    ([], doc (.meet (tmpl (b y)) (k2 (m [("q", e)]) e)), d0),
    ([], doc (.meet (tmpl (b y)) (k2 (m [("q", e)]) qb1)), d 1),
    ([], doc (.meet (k2 (tmpl (b y)) e) (k2 (m [("q", e)]) qb1)), d 1),
    ([], doc (.meet (k2 (tmpl (b y)) e) (k2 (m [("r", e)]) qb1)), d 1),
    ([], doc (.meet (k2 (tmpl (b y)) e) (j2 (m [("q", e)]) qb1)) [("j", .integer)], dm [("k", j 1), ("j", j 1)]),
    ([], m [k, ("x", k2 (ms [("q", m [("c", int 1)])] (b (rel 1 ["c"]))) (ms [("q", b (int 1))] (m [("c", rel 1 ["b"])])))], d 1),
    ([], m [k, ("x", k2 (ms [("q", m [("c", int 1)])] (b (rel 1 ["c"]))) (ms [("q", b (int 1))] (m [("c", rel 1 ["b"])])))], d 2),
    ([], m [k, ("x", k2 q0 qb1), ("y", k2 (int 1) xqb)], d 1),
    ([], m [k, ("x", k2 q0 qb1), ("y", k2 (int 1) xqb)], d 2),
    ([], m [k, ("x", q0), ("y", k2 (int 1) xqb)], d 1),
    ([], m [k, ("x", ms [("q", m [("c", y)])] (b (rel 1 ["c"]))), ("y", k2 (int 1) xqb)], d 1),
    ([], m [k, ("x", k2 q0 qb1), ("y", m [("w", xqb)])], d 1),
    ([], m [k, ("x", k2 (ms [("q", e)] (m [("c", y)])) qb1), ("y", .call .maybe [xqb])], d 1),
    ([], m [k, ("x", k2 q0 qb1), ("y", .meet xqb .integer)], d 1),
    ([], m [k, ("x", k2 q0 qb1), ("z", xqb), ("y", p ["z"])], d 1),
    ([], m [("k", int 1), ("x", k2 q0 qb1), ("y", xqb)], d0),
    ([], m [("k", int 2), ("x", k2 q0 qb1), ("y", xqb)], d0),
    ([], doc (k2 (on 2) qb1), d 1),
    ([], doc (k2 (on 1) qb1), d 1),
    ([], doc (k2 (k2 q0 qb1) qb1), d 1),
    ([], doc (k2 (.select (p ["k"]) [(int 3, q0)] (some qb1)) qb1), d 1),
    ([], doc (k2 (.meet (.call .pack [m [("q", int 1)], e]) (tmpl (b y))) qb1), d 1),
    ([], doc (k2 (.ride .deprecate q0 []) qb1), d 1),
    ([], doc (k2 (hide q0) qb1), d 1),
    ([], doc (.ride .deprecate (k2 q0 qb1) []), d 1),
    ([], m [k, ("x", k2 q0 qb1), ("t", p ["x"]), ("y", p ["t", "q", "b"])], d 1),
    ([], m [k, ("r", m [("a", q0)]), ("x", k2 (p ["r", "a"]) qb1), ("y", xqb)], d 1),
    ([], doc (k2 (.select (p ["y"]) [(int 1, q0)] (some qb1)) qb1), d 1),
    ([], doc (k2 (ms [("q", e)] (m [("b", .or [(0, y), (0, int 1)])])) qb1), d 1),
    ([], doc (k2 (ms [("q", e)] (m [("b", c .add [y, int 1])])) qb1), d 1),
    ([], doc (k2 (ms [("q", e)] (m [("b", .len y)])) qb1), d 1),
    ([], doc (k2 (ms [("q", e), ("r", e)] (b (.select (.keyUp 1) [(str "r", y)] (some (int 1))))) qb1), d 1),
    ([], doc (k2 (ms [("q", e), ("r", e)] (b (.select (.keyUp 1) [(str "q", y)] (some (int 1))))) qb1), d 1),
    ([], doc (.meet (own .integer) (.select (p ["x", "k"]) [(int 2, tmpl (b y))] (some e))), dm [("x", d 1)]),
    ([], doc (.meet (own .integer) (.select (p ["x", "k"]) [(int 2, m [("q", b y)])] (some e))), dm [("x", d 1)]),
    ([], m [k, ("w", b y), ("x", k2 (ms [("q", e)] (rel 2 ["w"])) qb1), ("y", xqb)], d 1),
    ([], .ride .deprecate (doc (k2 q0 qb1)) [], d 1),
    ([], lst [m [("k", .integer), ("x", .select (.path [.idx 0, .key "k"]) [(int 2, ms [("q", e)] (b (.path [.idx 0, .key "y"])))] (some qb1)),
        ("y", .path [.idx 0, .key "x", .key "q", .key "b"])]], jl [d 1]),
    ([("t", m [("k", .integer), ("x", .select (rel 1 ["k"]) [(int 2, ms [("q", e)] (b (rel 3 ["y"])))] (some qb1)), ("y", rel 1 ["x", "q", "b"])])],
      m [("a", .alias "t")], dm [("a", d 1)])] ++
  two (.meet (k2 (m [("q", tmpl bc)]) e) (j2 r1 e)) ++
  two (k2 (m [("q", ms [("r", e)] bc)]) e) ++
  two (.meet (k2 (m [("q", tmpl bc)]) e) (j2 r1 (m [("q", m [("s", int 1)])]))) ++
  two (.meet (k2 (m [("p", m [("q", tmpl bc)])]) e) (j2 (m [("p", r1)]) e)) ++
  two (.meet (k2 (m [("q", tmpl bc)]) e) (j2 (m [("p", m [("r", e)])]) e)) ++
  two (.meet (k2 (m [("r", m [("c", int 1)])]) e) (j2 (m [("r", tmpl (m [("c", rel 1 ["c"])]))]) e)) ++
  two (.meet (k2 (m [("r", m [("c", int 1)])]) e) (j2 (m [("r", tmpl (m [("c", int 1)]))]) e)) ++
  two (k2 (m [("r", ms [("c", int 1)] (m [("c", rel 1 ["c"])]))]) e)

/-- A spread that waits lands on what stands beside a path that leads to
it too, and the cycle it closes there is the schema's error in the same
way (decision 162): through a chain of paths, a step into the result, a
name, a copy, a rider, a result, an arm or a list, where the template is
a path itself, and where the member is written, made by a generator, held
by another `match`'s result, or reached by a path of its own. Two such
spreads close one together. None does where the member's own value or the
other side ends the reads, nor where the spread and the member are in two
results of one choice. A generator's members count in a result as they do
beside it, where the schema settles its source. -/

def spreadLedCases : List (Decls × Val × Data) :=
  let k : String × Val := ("k", .integer)
  let k2 (r d : Val) : Val := .select (p ["k"]) [(int 2, r)] (some d)
  let j2 (r d : Val) : Val := .select (p ["j"]) [(int 2, r)] (some d)
  let e : Val := m []
  let y : Val := p ["y"]
  let w : Val := p ["w"]
  let v : Val := p ["v"]
  let b (v : Val) : Val := m [("b", v)]
  let q : Val := m [("q", e)]
  let bc : Val := m [("b", rel 1 ["c"]), ("c", rel 1 ["b"])]
  let xqb : Val := p ["x", "q", "b"]
  let over (S : Val) (ds : Decls := []) : List (Decls × Val × Data) :=
    [(ds, S, dm []), (ds, S, dm [("k", j 1)]), (ds, S, dm [("k", j 2)])]
  let on (t x : Val) (more : List (String × Val)) : Val := m ([k, ("x", x), ("w", t)] ++ more)
  let led (x : Val) (more : List (String × Val) := []) : Val := on (k2 (tmpl (b y)) e) x (("y", xqb) :: more)
  let made (x : Val) (more : List (String × Val) := []) : Val := m ([k, ("x", x), ("y", xqb)] ++ more)
  let pq (s : Val) : Val := .call .pack [s, e]
  over (led (.meet w q)) ++
  over (on (.meet (tmpl (b y)) (k2 (m [("r", e)]) e)) (.meet w q) [("y", xqb)]) ++
  over (led (.meet v q) [("v", p ["u"]), ("u", w)]) ++
  over (on (k2 (tmpl (b y)) e) (.meet v (m [("p", q)])) [("v", k2 (m [("p", w)]) e), ("y", p ["x", "p", "q", "b"])]) ++
  over (on (k2 (m [("p", tmpl (b y))]) (m [("p", e)])) (.meet (p ["w", "p"]) q) [("y", xqb)]) ++
  over (led (.meet (.alias "c") q)) [("c", w)] ++
  over (led (.meet (c .copy [w]) q)) ++
  over (led (.meet (.ride .opened w []) q)) ++
  over (led (.meet (k2 (.meet w e) e) q)) ++
  over (led (.meet w (j2 q e)) [("j", .integer)]) ++
  over (led (.meet w v) [("v", q)]) ++
  over (on (k2 (tmpl (p ["t"])) e) (.meet w q) [("t", b y), ("y", xqb)]) ++
  over (on (k2 (.list [] (some (b y)) false) (lst []))
    (.meet w (lst [e])) [("y", .path [.key "x", .idx 0, .key "b"])]) ++
  over (led (.or [(0, .meet w q), (0, m [("z", int 1)])])) ++
  over (led (.meet (.or [(0, w), (0, m [("z", int 1)])]) q)) ++
  over (led (.meet w (pq (lst [str "q"])))) ++
  over (on (k2 (tmpl bc) e) (.meet w q) []) ++
  over (on (k2 (tmpl (b (rel 1 ["c"]))) e) (.meet (.meet w v) q)
    [("j", .integer), ("v", j2 (tmpl (m [("c", rel 1 ["b"])])) e)]) ++
  over (on (k2 (tmpl (m [("c", rel 1 ["b"])])) e) (.meet w (m [("q", b (int 1))])) []) ++
  over (on (k2 (tmpl (b (rel 1 ["c"]))) e) (.meet w (m [("q", m [("c", y)])])) [("y", int 1)]) ++
  over (on (k2 (tmpl bc) e) (.meet w (k2 e q)) []) ++
  over (made (k2 (.meet (pq (m [("q", int 1)])) (tmpl (b y))) e)) ++
  over (made (.meet (pq (m [("q", int 1)])) (k2 (tmpl (b y)) e))) ++
  over (made (k2 (.meet (pq (p ["d"])) (tmpl (b y))) e) [("d", m [("q", int 1)])]) ++
  over (made (.meet (pq (p ["d"])) (k2 (tmpl (b y)) e)) [("d", m [("q", int 1)])])

def resultCycleRows : IO Unit := do
  IO.println "# A cycle any result of a `match` the data decides closes is the schema's"
  IO.println "# error, whatever the data takes (ruling 142), in rows wc0 on; a `match` the"
  IO.println "# schema settles, one a result holds among them, stands for the result it takes."
  pathRows "wc" resultCycleCases
  IO.println "# So is a cycle a spread closes there, at a member the results hold (decision"
  IO.println "# 162), in rows wd0 on, and none where they hold no such member."
  pathRows "wd" spreadCycleCases
  IO.println "# Nor does it matter how a path, a name or a copy leads to the spread, in rows"
  IO.println "# we0 on."
  pathRows "we" spreadLedCases
