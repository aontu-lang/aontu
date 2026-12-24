import Oracle.Gen

/-! The oracle's cases for a path that names a place its own stands in, in an arm, in a default, and in the
argument of a check or a `match`. -/

open Aontu
open Case

/-- Two maps under `x`, or under `v`, each of whose members read the other. -/
def readEachOther (at_ : String) (opt two : Bool) : Val :=
  let kid (k l to : String) : Val :=
    .map ((k, opt, p [at_, to]) :: if two then [(l, opt, p [at_, to])] else []) none false
  m [("a", kid "b" "e" "c"), ("c", kid "d" "f" "a")]

/-- Two maps that read each other are a recursion wherever they stand: as an
arm, as a default, starred in a choice, and as a default met with a choice.
Each level is a copy the data can stop at, so `x: *{a: {b?: $.x.c}, c: {d?:
$.x.a}}` takes `{"x": {"a": {"b": {}}}}` and refuses a number at `b`. -/
def readsBackInArmsCases : List (Decls × Val × Data) :=
  let x (d : List (String × Data)) : Data := dm [("x", dm d)]
  let e : Data := dm []
  let ax (d : Data) : Data := x [("a", d)]
  let b (d : Data) : Data := ax (dm [("b", d)])
  let o2 : Val := readEachOther "x" true true
  let n2 : Val := readEachOther "x" false true
  let o1 : Val := readEachOther "x" true false
  let n1 : Val := readEachOther "x" false false
  let ks : Val := .or [(0, m [("k", int 1)]), (0, m [("k", int 2)])]
  let doc (v : Val) : Val := m [("x", v)]
  let arm (v : Val) : Val := doc (.or [(0, v), (0, int 1)])
  let last (v : Val) : Val := doc (.or [(0, int 1), (0, v)])
  let lone (v : Val) : Val := doc (.pref 1 v)
  let star (v : Val) : Val := doc (.or [(1, v), (0, int 1)])
  let beside (v : Val) : Val := doc (.meet (.pref 1 v) ks)
  let k1 (d : List (String × Data)) : Data := x (d ++ [("k", j 1)])
  [([], arm o2, e), ([], arm o2, b e), ([], arm o2, b (j 1)), ([], arm o2, b (dm [("d", j 1)])),
    ([], last o2, ax e), ([], last o2, b (dm [("d", j 1)])),
    ([], lone o2, e), ([], lone o2, b e), ([], lone o2, b (j 1)),
    ([], star o2, e), ([], star o2, b e), ([], star o2, b (j 1)),
    ([], beside o2, k1 []), ([], beside o2, k1 [("a", dm [("b", e)])]),
    ([], arm n2, ax e), ([], arm n2, b (j 1)), ([], lone n2, e), ([], lone n2, b (j 1)),
    ([], lone o1, e), ([], lone o1, b e), ([], lone o1, b (j 1)), ([], lone n1, e), ([], lone n1, b (j 1)),
    ([], arm o1, e), ([], arm n1, e)]

/-- A path in a default beside a choice may lead to a member that reads it
again, by a `match` or by a path of its own. -/
def readsBackBesideCases : List (Decls × Val × Data) :=
  let x (d : List (String × Data)) : Data := dm [("x", dm (("k", j 2) :: d))]
  let u (l : String) : Val := .or [(0, m [("j", rel 1 ["k"])]), (0, m [(l, int 2)])]
  let look (to : String) : Val := .select (p ["x", to]) [(int 1, int 3)] (some (int 4))
  let doc (w v : Val) : Val := m [("x", .meet w (.pref 1 v))]
  let self : Val := m [("a", m [("b", look "a")])]
  let pair : Val := m [("a", m [("b", look "c")]), ("c", m [("d", look "a")])]
  let on : Val := m [("a", m [("b", look "c")]), ("c", m [("e", int 1), ("d", p ["x", "a", "b"])])]
  let b4 : String × Data := ("a", dm [("b", j 4)])
  let d4 : String × Data := ("c", dm [("d", j 4)])
  [([], doc (u "k") self, x []), ([], doc (u "k") self, x [b4]), ([], doc (u "z") self, x [b4]),
    ([], doc (u "k") pair, x []), ([], doc (u "k") pair, x [b4]), ([], doc (u "k") pair, x [b4, d4]),
    ([], doc (u "k") on, x []), ([], doc (u "z") on, x [b4]),
    ([], doc (.or [(1, m [("j", rel 1 ["k"])]), (0, m [("k", int 2)])]) (readEachOther "x" false false), x []),
    ([], doc (.or [(1, m [("j", rel 1 ["k"])]), (0, m [("k", int 2)])]) (readEachOther "x" false false),
      x [("a", j 5)])]

/-- A path written in the argument of a check or a `match` reads what the
rest of the document holds at the call's own place, and a path in what it
reads is a recursion where it names a place its own stands in. -/
def readsBackInCallsCases : List (Decls × Val × Data) :=
  let v (d : List (String × Data)) : Data := dm [("v", dm d)]
  let c : String × Data := ("c", dm [])
  let e : Data := dm []
  let both : Val := readEachOther "v" true true
  let must (t : Val) : Val := .must t "m"
  let doc (t : Val) : Val := m [("v", .meet t both)]
  let whole : Val := must both
  let own : Val := must (m [("a", p ["v", "a"])])
  let sel : Val := .select (p ["v", "a"]) [(m [("b", int 1)], m [("z", int 1)])] (some (m []))
  [([], doc whole, e), ([], doc whole, v [("a", e), c]), ([], doc whole, v [("a", dm [("b", j 1)]), c]),
    ([], doc own, e), ([], doc own, v [("a", e), c]), ([], doc own, v [("a", dm [("b", j 1)]), c]),
    ([], doc sel, v [("a", e), c]), ([], doc sel, v [("a", dm [("b", e)]), c]),
    ([], doc sel, v [("a", dm [("b", j 1)]), c])]

/-- A check or a `match` at the root of a document reads the document's
members, as one at a member reads that member's: `must({x: $.x}, "m")`. -/
def readsBackAtRootCases : List (Decls × Val × Data) :=
  let x (d : Data) : Data := dm [("x", d)]
  let px : Val := p ["x"]
  let must (t : Val) : Val := .must t "m"
  let same : Val := must (m [("x", px)])
  let either : Val := must (m [("x", .or [(0, int 1), (0, px)])])
  let sum : Val := must (m [("y", px)])
  let open_ (t : Val) : Val := .meet (m [("x", .any)]) t
  let sel : Val := open_ (.select (m [("x", px)]) [(m [("x", int 1)], m [("y", int 1)])] (some (m [])))
  let two (d : Data) : Data := dm [("x", j 1), ("y", d)]
  [([], same, dm []), ([], same, x (j 1)), ([], same, x (dm [("y", j 1)])),
    ([], .meet (m [("x", .integer)]) same, x (j 2)), ([], .meet (m [("x", .integer)]) same, x (dm [])),
    ([], either, x (j 1)), ([], either, x (j 2)), ([], sum, two (j 1)), ([], sum, two (j 2)),
    ([], sel, x (j 1)), ([], sel, x (j 2)), ([], sel, two (j 1)), ([], sel, two (j 2))]

/-- So is one in an operand, or in the template of a generator, that names
the map that holds the member. -/
def readsBackInOperandsCases : List (Decls × Val × Data) :=
  let x (d : Data) : Data := dm [("x", d)]
  let a (d : Data) : Data := x (dm [("a", d)])
  let doc (w : Val → Val) (v : Val) : Val := m [("x", w (m [("a", m [("b", v)])]))]
  let or0 (v : Val) : Val := .or [(0, v), (0, m [])]
  let or1 (v : Val) : Val := .or [(0, v), (0, m [("c", int 1)])]
  let sum : Val := c .plus [p ["x", "a"], int 1]
  let gen : Val := c .each [.list [int 1, int 2] none false, p ["x", "a"]]
  [([], doc or0 sum, a (dm [("b", j 2)])), ([], doc or1 sum, dm []), ([], doc (.pref 1) sum, a (j 1)),
    ([], doc or0 gen, a (dm [("b", j 2)])), ([], doc or1 gen, dm []), ([], doc or1 gen, a (j 1)),
    ([], doc (.pref 1) gen, dm []), ([], doc (.pref 1) gen, a (j 1))]

/-- An arm, a check or a `match` written in that argument stands at no place
of the document, and a path in one reads what the outer call's place holds:
`must({y: .x} | {z: .x}, "m")` asks that `y` or `z` repeats `x`. -/
def readsBackInArgumentsCases : List (Decls × Val × Data) :=
  let xyz (y z : Data) : Data := dm [("x", j 1), ("y", y), ("z", z)]
  let xy (y : Data) : Data := dm [("x", j 1), ("y", y)]
  let v (d : Data) : Data := dm [("v", d)]
  let must (t : Val) : Val := .must t "m"
  let doc (t : Val) : Val := m [("v", t)]
  let vx : Val := p ["v", "x"]
  let either (w : Val) : Val := must (.or [(0, m [("y", w)]), (0, m [("z", w)])])
  let beside : Val := m [("w", doc (.meet (m [("x", int 1), ("y", .integer), ("z", .integer)])
    (either (rel 1 ["x"]))))]
  let last : Val := doc (.meet (m [("x", int 1)]) (must (.or [(0, int 1), (0, m [("y", vx)])])))
  let check : Val := doc (must (.meet (m [("y", .integer)]) (.must (m [("y", vx)]) "n")))
  let sel : Val := .meet .integer (.select vx [(int 1, int 2)] (some (int 3)))
  let select : Val := doc (.meet (m [("x", int 1)]) (must (m [("y", sel)])))
  let pattern : Val := doc (.meet (m [("x", .integer)])
    (.select (int 1) [(.or [(0, vx), (0, int 9)], m [("r", int 1)])] (some (m [("r", int 2)]))))
  [([], doc (either vx), v (xyz (j 1) (j 2))), ([], doc (either vx), v (xyz (j 2) (j 2))),
    ([], beside, dm [("w", v (xyz (j 1) (j 2)))]), ([], beside, dm [("w", v (xyz (j 2) (j 2)))]), ([], beside, dm []),
    ([], either (p ["x"]), xyz (j 2) (j 1)), ([], either (p ["x"]), xyz (j 2) (j 2)),
    ([], last, v (xy (j 1))), ([], last, v (xy (j 2))),
    ([], check, v (xy (j 1))), ([], check, v (xy (j 2))), ([], check, v (dm [("x", j 1)])),
    ([], select, v (xy (j 2))), ([], select, v (xy (j 1))),
    ([], pattern, v (dm [("x", j 1)])), ([], pattern, v (dm [("x", j 2)])),
    ([], pattern, v (dm [("x", j 1), ("r", j 1)])), ([], pattern, v (dm [("x", j 1), ("r", j 2)]))]

/-- A pattern that reads its `match`'s own place, and a `match` in an arm of a
choice, wait for the data that stand there: over `{x: integer}` the pattern
`$.v.x` is the number the data give, not every integer. -/
def readsBackInPatternsCases : List (Decls × Val × Data) :=
  let v (x r : Data) : Data := dm [("v", dm [("x", x), ("r", r)])]
  let vx : Val := p ["v", "x"]
  let r (n : Val) : Val := m [("r", n)]
  let z : Val := m [("z", int 1)]
  let kx : Val := m [("x", .integer)]
  let doc (t : Val) : Val := m [("v", t)]
  let sel (s pat : Val) : Val := .select s [(pat, r (int 1))] (some (r (int 2)))
  let one (pat : Val) : Val := doc (.meet kx (sel (int 1) pat))
  let on (x : Val) : Val := doc (.meet x (sel (int 1) vx))
  let arm (s pat : Val) : Val := doc (.or [(0, .meet kx (sel s pat)), (0, z)])
  let bare (s pat : Val) : Val := doc (.meet kx (.or [(0, sel s pat), (0, z)]))
  let lone (s pat : Val) : Val := doc (.pref 1 (.meet kx (sel s pat)))
  let met (s pat : Val) : Val := doc (.meet (.or [(0, .meet kx (sel s pat)), (0, z)]) (m []))
  let either : Val := .or [(0, vx), (0, int 9)]
  let two (d : Val) : List (Decls × Val × Data) := [([], d, v (j 2) (j 2)), ([], d, v (j 2) (j 1))]
  two (one vx) ++ two (one either) ++ two (one (c .plus [vx, int 0])) ++ [([], one (c .copy [vx]), v (j 2) (j 2)),
    ([], doc (.meet kx (sel (m [("p", int 1)]) (m [("p", vx)]))), v (j 2) (j 2)),
    ([], on (.map [("x", true, .integer)] none false), v (j 2) (j 2)), ([], on (m [("x", .any)]), v (j 2) (j 2)),
    ([], on (m [("x", .or [(0, int 1), (0, int 2)])]), v (j 2) (j 2))] ++
    two (arm (int 1) vx) ++ two (arm (int 1) either) ++ two (arm vx (int 1)) ++ two (bare (int 1) vx) ++
    two (bare vx (int 1)) ++ two (lone (int 1) vx) ++ two (met (int 1) either) ++ two (met vx (int 1))

/-- What such maps, checks and selections write. -/
def readsBackGenCases : List (Decls × Val) :=
  let x (v w : Val) : Decls × Val := ([], m [("x", .meet v w)])
  let o1 : Val := readEachOther "x" true false
  let o2 : Val := readEachOther "x" true true
  let ab : Val := m [("a", m [("b", m [])])]
  let must (t : Val) : Val := .must t "m"
  let one : Val := m [("x", int 1)]
  [x (.or [(0, o2), (0, int 1)]) ab, x (.pref 1 o2) ab, x (.or [(1, o1), (0, int 1)]) ab, x (.pref 1 o1) (m []),
    ([], .meet (must (m [("x", p ["x"])])) one),
    ([], .meet (.select (m [("x", p ["x"])]) [(one, m [("y", int 1)])] (some (m []))) (m [("x", int 2)]))]

def readsBackRows : IO Unit := do
  IO.println "# A path that names a place its own stands in is a recursion wherever it stands:"
  IO.println "# in an arm, a default and a choice, in rows rb0 on, and in a default beside a"
  IO.println "# choice, where a `match` reads the way back, in rows rb75 on. One written in the"
  IO.println "# argument of a check or a `match` reads what the rest of the document holds at"
  IO.println "# the call's place, in rows rb105 on, at the document's root too, in rows rb132 on."
  IO.println "# An operand and a generator's template read back as a member does, in rows rb171 on,"
  IO.println "# and an arm, a check or a `match` in a call's argument as that argument does, in rows rb195 on."
  IO.println "# A pattern that reads its `match`'s own place waits for the data there, in an arm too, in rows rb249 on."
  pathRows "rb" (readsBackInArmsCases ++ readsBackBesideCases ++ readsBackInCallsCases ++ readsBackAtRootCases ++
    readsBackInOperandsCases ++ readsBackInArgumentsCases ++ readsBackInPatternsCases)

def readsBackGenRows : IO Unit := do
  IO.println "# What maps that read each other write in an arm and in a default, in rows rb0 on,"
  IO.println "# and what a check and a `match` at the document's root write, in rows rb4 on."
  writeRows "rb" readsBackGenCases
