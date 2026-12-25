import Oracle.Gen

/-! The oracle's cases for a call whose argument names the call's own whole place, which is a cycle (ruling 140),
and for a condition, a pattern or a trial that waits for a path. -/

open Aontu
open Case

/-- Each form that reads the value of an argument, over the argument given. -/
def readingForms : List (Val → Val) :=
  let y : Val := m [("y", int 1)]
  [fun v => c .copy [v], fun v => c .maybe [v], fun v => c .lower [v], fun v => c .plus [v, int 1],
    fun v => .select v [(int 1, int 2)] (some (int 3)), fun v => .select (int 1) [(v, int 2)] (some (int 3)),
    fun v => c .apply [v, y], fun v => c .pack [v, y], fun v => c .each [v, int 1], fun v => .filter v .integer,
    fun v => bnd .min [v], fun v => .must v "m", fun v => .nof (int 1) [v], fun v => .when v y none,
    fun v => .when .any v none, .len, hide, type]

/-- `x: {a: v}`, with what stands beside `a`. -/
def atA (v : Val) (rest : List (String × Val) := []) : Val := m [("x", m (("a", v) :: rest))]

/-- A call whose argument names the place the call stands at, by a path from
the top or by one from the call, a `filter`'s condition read from the child
it's tried on; the call beside a map; and with data at the place. -/
def ownPlaceCases : List (Decls × Val × Data) :=
  let e : Data := dm []
  let own : Val := p ["x", "a"]
  let t : Val := m [("t", int 1)]
  let one : Val := lst [int 1]
  let on (s : Val) : Val := .select s [(t, m [("y", int 2)])] none
  let app (s : Val) : Val := c .apply [s, m [("y", int 1)]]
  readingForms.flatMap (fun f => [([], atA (f own), e), ([], atA (f (rel 1 ["a"])), e)]) ++
    [([], atA (.filter one own), e), ([], atA (.filter one (rel 2 ["a"])), e),
      ([], atA (.filter t (rel 2 ["a"])), e), ([], atA (.filter one (bnd .min [rel 2 ["a"]])), e),
      ([], atA (.meet t (on own)), e), ([], atA (.meet t (on (rel 1 ["a"]))), e),
      ([], atA (.meet t (app own)), e), ([], atA (.meet t (app (rel 1 ["a"]))), e),
      ([], atA (.meet t (on own)), dm [("x", dm [("a", dm [("t", j 1), ("y", j 2)])])]),
      ([], atA (.meet .integer (c .maybe [rel 1 ["a"]])), dm [("x", dm [("a", j 1)])]),
      ([], atA (.or [(0, c .maybe [rel 1 ["a"]]), (0, int 3)]), e),
      ([], atA (.or [(1, c .maybe [rel 1 ["a"]]), (0, .integer)]), dm [("x", dm [("a", j 1)])])]

/-- The same cycle through a member beside the call; in an arm of a choice,
or in a choice the call reads; in a map that a mark or a seal holds (#1272);
and in a list, a name's body, what a type's copy holds, and a template a
member uses. -/
def ownPlaceBesideCases : List (Decls × Val × Data) :=
  let e : Data := dm []
  let back : List (String × Val) := [("b", rel 1 ["a"])]
  let b : Val := rel 1 ["b"]
  let one : Val := lst [int 1]
  let some5 (v : Val) : Val := .or [(0, v), (0, int 5)]
  let few : List (Val → Val) := [fun v => c .copy [v], fun v => c .maybe [v], fun v => c .plus [v, int 1],
    fun v => .select v [(int 1, int 2)] (some (int 3)), fun v => bnd .min [v]]
  let inTmpl (ks : List (String × Val)) (t : List (String × Val)) : Val := m [("x", ms ks (m t))]
  let k0 : List (String × Val) := [("k", m [])]
  let kd : Data := dm [("x", dm [("k", dm [])])]
  let look (s : Val) : Val := .select s [(int 1, int 2)] (some (int 3))
  let held : List (Val → Val) := [hide, type, fun v => .ride (.sealed true) v [], fun v => .ride .opened v []]
  readingForms.map (fun f => ([], atA (f b) back, e)) ++
    [([], atA (.filter one (rel 2 ["b"])) back, e), ([], atA (.filter one (p ["x", "b"])) back, e),
      ([], atA (.filter one (rel 2 ["b"])) [("b", c .copy [rel 1 ["a"]])], e)] ++
    few.map (fun f => ([], atA (some5 (f b)) back, e)) ++ few.map (fun f => ([], atA (f (some5 b)) back, e)) ++
    held.map (fun f => ([], m [("x", f (m [("a", c .copy [rel 1 ["a"]])]))], e)) ++
    [([], m [("x", lst [c .copy [.path [.key "x", .idx 0]]])], e), ([], m [("x", lst [look (.path [.key "x", .idx 0])])], e),
      ([("c", m [("a", look (rel 1 ["a"]))])], m [("x", .alias "c")], e),
      ([("c", m [("a", c .plus [rel 1 ["a"], int 1])])], m [("x", .alias "c")], e),
      ([], m [("t", type (m [("a", look (rel 1 ["a"]))])), ("x", p ["t"])], e),
      ([], inTmpl k0 [("a", c .copy [rel 1 ["a"]])], e), ([], inTmpl k0 [("a", c .copy [b]), ("b", rel 1 ["a"])], e),
      ([], inTmpl k0 [("a", look b), ("b", rel 1 ["a"])], e),
      ([], inTmpl [] [("a", c .copy [b]), ("b", rel 1 ["a"])], e),
      ([], inTmpl [] [("a", c .copy [b]), ("b", rel 1 ["a"])], kd),
      ([], inTmpl [("k", m [("b", rel 1 ["a"])])] [("a", c .copy [b])], e)]

/-- A path from a condition reads from the child it's tried on, so one of
its steps names a place beneath the `filter`, and two name one beside it:
no cycle, whether something stands there or nothing does. Nor is a call's
argument that names a place beneath the call's own. -/
def besideOwnPlaceCases : List (Decls × Val × Data) :=
  let e : Data := dm []
  let d2 : Data := dm [("x", dm [("b", j 2)])]
  let one2 : Val := lst [int 1, int 2]
  let t : Val := m [("t", int 1)]
  [([], atA (.filter one2 (rel 2 ["b"])) [("b", int 2)], e),
    ([], atA (.filter one2 (rel 2 ["b"])) [("b", .integer)], e), ([], atA (.filter one2 (rel 2 ["b"])) [("b", .integer)], d2),
    ([], atA (.filter one2 (rel 2 ["z"])), e), ([], atA (.filter one2 (rel 1 ["b"])), e),
    ([], atA (.meet (m [("b", int 1)]) (.filter (m [("q", int 1)]) (rel 1 ["b"]))), e),
    ([], atA (.meet t (.select (p ["x", "a", "t"]) [(int 1, m [("y", int 2)])] none)), e),
    ([], atA (.meet t (.select (rel 1 ["a", "t"]) [(int 1, m [("y", int 2)])] none)), e),
    ([], atA (.meet t (.select (p ["x", "a", "t"]) [(int 2, m [("y", int 2)])] (some (m [("y", int 3)])))), e)]

/-- A condition or a pattern that is a path, or holds one at any depth,
waits for what the path names before a result is taken: the result the
condition or the pattern then takes is a cycle, or isn't (#1282). -/
def waitsForPathCases : List (Decls × Val × Data) :=
  let e : Data := dm []
  let own : Val := p ["x"]
  let k : Val := p ["k"]
  let one2 : Val := lst [int 1, int 2]
  let two : Val := .list [int 2] none true
  let pk (v : Val) : Val := m [("p", v)]
  let doc (kv : Val) (v : Val) : Val := m [("k", kv), ("x", v)]
  let kd (n : ℤ) (h : IntegerLeaf n := by decide) : Data := dm [("k", j n h)]
  let pick (r o : Val) : Val := .select (.filter one2 k) [(two, r)] (some o)
  let pat (r o : Val) : Val := .select (pk (int 1)) [(pk k, r)] (some o)
  let sub (r o : Val) : Val := .select (pk k) [(pk (int 1), r)] (some o)
  [([], doc (int 2) (pick own (int 1)), e), ([], doc (int 1) (pick own (int 1)), e),
    ([], doc .integer (pick own (int 1)), e), ([], doc .integer (pick own (int 1)), kd 2),
    ([], doc .integer (pick own (int 1)), kd 1), ([], doc .integer (pick (int 5) (int 1)), kd 2),
    ([], doc .integer (pick (int 5) (int 1)), kd 1),
    ([], m [("k", int 2), ("x", pick (p ["y"]) (int 1)), ("y", pick own (int 1))], e),
    ([], doc (int 2) (c .each [.filter one2 k, own]), e),
    ([], doc (int 1) (pat own (int 1)), e), ([], doc (int 2) (pat own (int 1)), e),
    ([], doc .integer (pat own (int 1)), e), ([], doc .integer (pat (int 5) (int 1)), kd 1),
    ([], doc .integer (pat (int 5) (int 1)), kd 2),
    ([], doc (int 1) (sub own (int 1)), e), ([], doc (int 2) (sub own (int 1)), e),
    ([], doc .integer (sub own (int 1)), e), ([], doc .integer (sub (int 5) (int 1)), kd 1)]

/-- A check over a call that waits for a path, which another member reads:
the call holds no conflict before it's made. -/
def checkOverWaitingCases : List (Decls × Val × Data) :=
  let called : Val := c .copy [p ["b"]]
  let docs : List Val := [.nof (int 0) [called], .nof called [int 5], .when called (int 2) (some (int 3)),
    .when .any called none, .must called "m"]
  docs.flatMap fun v =>
    let S : Val := m [("a", v), ("b", int 1), ("c", p ["a"])]
    [([], S, dm []), ([], S, dm [("c", j 1)]), ([], S, dm [("c", j 2)])]

/-- The rows of a call that names its own place, with their header. -/
def ownPlaceRows : IO Unit := do
  IO.println "# A call whose argument names the call's own whole place is a cycle (ruling 140):"
  IO.println "# each form that reads an argument's value, over a path from the top and one from"
  IO.println "# the call, a `filter`'s condition read from the child it's tried on; the same"
  IO.println "# through a member beside the call, in an arm of a choice, in a marked or a"
  IO.println "# sealed map, a list, a name, a type's copy and a template; then paths beneath or"
  IO.println "# beside the place, which are none; a condition or a pattern that waits for a"
  IO.println "# path (#1282); and a check over a call that waits for one, which another member"
  IO.println "# reads."
  pathRows "oc" (ownPlaceCases ++ ownPlaceBesideCases ++ besideOwnPlaceCases ++ waitsForPathCases ++
    checkOverWaitingCases)

/-- What the settled ones write. -/
def ownPlaceGenRows : IO Unit := do
  let one2 : Val := lst [int 1, int 2]
  let k : Val := p ["k"]
  let two : Val := .list [int 2] none true
  let doc (kv : Val) (v : Val) : Val := m [("k", kv), ("x", v)]
  let pk (v : Val) : Val := m [("p", v)]
  IO.println "# What a condition or a pattern that holds a path writes, once the path is read:"
  IO.println "# rows oc0 on."
  writeRows "oc" [([], atA (.filter one2 (rel 2 ["b"])) [("b", int 2)]), ([], atA (.filter one2 (rel 2 ["z"]))),
    ([], doc (int 2) (.select (.filter one2 k) [(two, int 5)] (some (int 1)))),
    ([], doc (int 1) (.select (.filter one2 k) [(two, int 5)] (some (int 1)))),
    ([], doc (int 1) (.select (pk (int 1)) [(pk k, int 5)] (some (int 1)))),
    ([], doc (int 2) (.select (pk k) [(pk (int 1), int 5)] (some (int 1))))]
