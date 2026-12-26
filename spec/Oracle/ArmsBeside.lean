import Oracle.Gen

/-! The oracle's cases for a member or a check beside a choice, which reads the arm that is left. -/

open Aontu
open Case

/-- A member met with a choice, or with a lone default, reads its paths in
each arm apart, so what it reads is what the arm that is left holds,
whether a term of the document or the data leaves it. In
`x: ({k: 1} | {k: 2}) & {a: .k} & {k: 2}`, `a` is 2. So does a member a
level down, one read through a call or from the root, one a template
makes, one beside a name for the choice, and one that is an arm itself. -/
def armsBesideCases : List (Decls × Val × Data) :=
  let k1 : Val := m [("k", int 1)]
  let k2 : Val := m [("k", int 2)]
  let u : Val := .or [(0, k1), (0, k2)]
  let star : Val := .pref 1 k1
  let a (v : Val) : Val := m [("a", v)]
  let one : Val := a (rel 1 ["k"])
  let nest : Val := a (m [("b", rel 2 ["k"])])
  let inc : Val := a (c .plus [rel 1 ["k"], int 1])
  let left (w r : Val) : Val := m [("x", .meet (.meet w r) k2)]
  let arm (w r : Val) : Val := m [("x", .meet w (.or [(0, r), (0, .string)]))]
  let x (d : List (String × Data)) : Data := dm [("x", dm d)]
  let xp (d : List (String × Data)) : Data := x [("p", dm d)]
  let xl (d : List (String × Data)) : Data := dm [("x", .list [dm d])]
  let e0 : Data := dm []
  let k (d : List (String × Data)) : Data := x (("k", j 2) :: d)
  [([], left u one, e0), ([], left u one, x [("a", j 2)]), ([], left u one, x [("a", j 1)]),
    ([], left u (a (p ["x", "k"])), x [("a", j 2)]),
    ([], left u (a (p ["x", "k"])), x [("a", j 1)]),
    ([], left u inc, x [("a", j 3)]), ([], left u inc, x [("a", j 2)]),
    ([], left u nest, x [("a", dm [("b", j 2)])]), ([], left u nest, x [("a", dm [("b", j 1)])]),
    ([], left u (a (.call (.bnd .min) [rel 1 ["k"]])), x [("a", j 2)]),
    ([], left u (a (.call (.bnd .min) [rel 1 ["k"]])), x [("a", j 1)]),
    ([], left (.or [(0, k1), (0, k2), (0, m [("k", int 3)])]) one, x [("a", j 2)]),
    ([], left (.or [(0, k1), (0, k2), (0, m [("k", int 3)])]) one, x [("a", j 1)]),
    ([], left (.or [(1, k1), (0, k2)]) one, x [("a", j 2)]),
    ([], left (.or [(1, k1), (0, k2)]) one, x [("a", j 1)]),
    ([], m [("x", .meet one (.meet u k2))], x [("a", j 2)]),
    ([], m [("x", .meet one (.meet u k2))], x [("a", j 1)]),
    ([("c", u)], left (.alias "c") one, x [("a", j 2)]),
    ([("c", u)], left (.alias "c") one, x [("a", j 1)]),
    ([], left star one, e0), ([], left star one, x [("a", j 2)]), ([], left star one, x [("a", j 1)]),
    ([], left star inc, e0), ([], left star inc, x [("a", j 3)]), ([], left star inc, x [("a", j 2)]),
    ([], left star nest, e0), ([], left star nest, x [("a", dm [("b", j 1)])]),
    ([], m [("x", .map [("p", false, .meet u k2)] (some one) false)], xp [("a", j 2)]),
    ([], m [("x", .map [("p", false, .meet u k2)] (some one) false)], xp [("a", j 1)]),
    ([], m [("x", .map [("p", false, .meet star k2)] (some one) false)], xp [("a", j 2)]),
    ([], m [("x", .map [("p", false, .meet star k2)] (some one) false)], xp [("a", j 1)]),
    ([], m [("x", .list [.meet u k2] (some one) false)], xl [("a", j 2)]),
    ([], m [("x", .list [.meet u k2] (some one) false)], xl [("a", j 1)]),
    ([], arm u one, k []), ([], arm u one, k [("a", j 2)]), ([], arm u one, k [("a", j 1)]),
    ([], arm u (a (p ["x", "k"])), k [("a", j 2)]), ([], arm u (a (p ["x", "k"])), k [("a", j 1)]),
    ([], arm u inc, k [("a", j 3)]), ([], arm u inc, k [("a", j 2)]),
    ([], arm u nest, k [("a", dm [("b", j 2)])]), ([], arm u nest, k [("a", dm [("b", j 1)])]),
    ([], arm u (a (.select (p ["x", "k"]) [(int 1, int 3)] (some (int 4)))), k [("a", j 4)]),
    ([], arm u (a (.select (p ["x", "k"]) [(int 1, int 3)] (some (int 4)))), k [("a", j 3)]),
    ([], m [("x", .meet u (.or [(1, nest), (0, a (int 1))]))], k [("a", dm [("b", j 2)])]),
    ([], m [("x", .meet u (.or [(1, nest), (0, a (int 1))]))], k [("a", dm [("b", j 1)])])]

/-- A check met with a choice waits in each arm apart too. An arm whose
member takes a pass to settle holds its check open until it has, and the
check beside another arm, a bare kind or a list, is none the later for it. -/
def checksBesideCases : List (Decls × Val × Data) :=
  let opt (k : String) (v : Val) : Val := .map [(k, true, v)] none false
  let doc (v : Val) : Val :=
    m [("x", v), ("q", m [("b", p ["w", "c"])]), ("w", m [("c", int 1)])]
  let slow : Val := m [("a", p ["q", "b"])]
  let u : Val := .or [(0, slow), (0, .listKind)]
  let bag : Val := .or [(0, m []), (0, .listKind)]
  let must : Val := .must .mapKind "m"
  let one : Val := .nof (int 1) [m [("a", .any)]]
  let two : Val := .meet (.or [(0, opt "a" .any), (0, .listKind)]) (.or [(0, opt "b" .any), (0, .listKind)])
  let whole : Val := .when .mapKind (m [("a", .integer)]) none
  let e0 : Data := dm []
  let a1 : Data := dm [("x", dm [("a", j 1)])]
  let a2 : Data := dm [("x", dm [("a", j 2)])]
  let l1 : Data := dm [("x", .list [j 1])]
  [([], doc (.meet u must), a1), ([], doc (.meet u must), a2), ([], doc (.meet u must), l1),
    ([], doc (.meet must (.or [(0, .listKind), (0, slow)])), a1),
    ([], doc (.meet must (.or [(0, .listKind), (0, slow)])), l1),
    ([], doc (.meet (.pref 1 u) one), e0), ([], doc (.meet (.pref 1 u) one), a1),
    ([], doc (.meet (.pref 1 u) one), a2), ([], doc (.meet (.pref 1 u) one), l1),
    ([], doc (.meet u one), a1), ([], doc (.meet u one), l1),
    ([], doc (.meet (.meet two must) bag), a1), ([], doc (.meet (.meet two must) bag), l1),
    ([], doc (.meet (.meet (.or [(0, slow), (0, .any)]) must) bag), a1),
    ([], doc (.meet (.meet (.or [(0, slow), (0, .any)]) must) bag), l1),
    ([], doc (.meet (.or [(0, opt "a" (p ["q", "b"])), (0, .listKind)]) whole), a1),
    ([], doc (.meet (.or [(0, opt "a" (p ["q", "b"])), (0, .listKind)]) whole), a2),
    ([], doc (.meet (.or [(0, opt "a" (p ["q", "b"])), (0, .listKind)]) whole), l1),
    ([], doc (.meet u (.len (int 1))), a1), ([], doc (.meet u (.len (int 1))), a2),
    ([], doc (.map [] (some (.meet u must)) false), dm [("x", dm [("r", dm [("a", j 1)])])]),
    ([], doc (.map [] (some (.meet u must)) false), dm [("x", dm [("r", .list [j 1])])]),
    ([], doc (.meet (.meet u must) bag), a1), ([], doc (.meet (.meet u must) bag), a2)]

/-- Two arms that are one meet are one arm, written twice or made by a
choice beside it, so the value refuses a check that arm fails. Two arms
that differ, each failing one, leave the value to the data. -/
def equalArmsCases : List (Decls × Val × Data) :=
  let doc (v : Val) : Val :=
    m [("x", v), ("q", m [("b", p ["w", "c"])]), ("w", m [("c", int 1)])]
  let c1 : Val := m [("c", int 1)]
  let a1 : Val := m [("a", int 1)]
  let cq : Val := m [("c", p ["q", "b"])]
  let b : Val := .must (m [("b", .any)]) "m"
  let two : Val := .nof (int 1) [.mapKind, .mapKind]
  let u : Val := .or [(0, .mapKind), (0, m [])]
  let either (v w : Val) : Val := doc (.or [(0, v), (0, w)])
  let whole : Val := doc (.meet u (.when .mapKind a1 none))
  let lists : Val := .or [(0, m [("b", .integer)]), (0, .listKind), (0, .listKind)]
  let star : Val := doc (.meet (.must a1 "m") (.or [(1, a1), (0, .mapKind)]))
  let x (d : List (String × Data)) : Data := dm [("x", dm d)]
  let e0 : Data := dm []
  [([], either (.meet c1 b) (.meet c1 b), e0), ([], either (.meet c1 b) (.meet c1 b), x [("b", j 1)]),
    ([], either (.meet c1 b) (.meet (m [("d", int 1)]) b), e0),
    ([], either (.meet c1 two) (.meet c1 two), e0),
    ([], either (.meet c1 two) (.meet (m [("d", .integer)]) two), e0),
    ([], doc (.meet (.meet cq two) u), e0), ([], doc (.meet (.meet cq two) u), x [("a", j 1)]),
    ([], doc (.meet (.meet cq b) (.pref 1 u)), e0),
    ([], doc (.meet (.meet cq b) (.pref 1 u)), x [("b", j 2)]),
    ([], whole, x [("a", j 2)]), ([], whole, e0),
    ([], doc (.meet lists (.nof (int 1) [a1, a1])), dm [("x", .list [j 1])]),
    ([], star, x [("b", j 2)]), ([], star, x [("a", j 2)]),
    ([], either (m [("p", .meet c1 b)]) (m [("p", .meet c1 b)]), e0),
    ([], doc (.meet b (.or [(0, c1), (0, m [("c", .select (int 1) [(int 1, int 1)] (some (int 2)))])])), e0)]

/-- An arm reads its own paths in what it is met with too: its peer, and the
other terms of its meet. In `x: (*{b: .k} | {c: 1}) & {k: 2}` the default's
`b` is 2, and data that gives 2 fills nothing in. A default whose member
only the other side holds, whole or in part, stands. -/
def armsWithPeerCases : List (Decls × Val × Data) :=
  let c1 : Val := m [("c", int 1)]
  let either (a b : Val) : Val := .or [(1, a), (0, b)]
  let b (v : Val) : Val := m [("b", v)]
  let ki : Val := m [("k", .integer)]
  let one : Val := either (b (rel 1 ["k"])) c1
  let shut : Val := b (.ride (.sealed true) (.list [rel 2 ["k"]] none false) [])
  let inc : Val := b (c .plus [rel 1 ["k"], int 1])
  let deep (v : Val) : Val := m [("b", rel 1 ["k", "w"]), ("k", v)]
  let w2 : Val := m [("k", m [("w", int 2)])]
  let two : Val := either (m [("k", int 1)]) ki
  let doc (v : Val) : Val := m [("x", v)]
  let x (d : List (String × Data)) : Data := dm [("x", dm d)]
  let k (d : List (String × Data)) : Data := x (("k", j 2) :: d)
  let kd : Val := m [("k", .or [(1, int 3), (0, .integer)])]
  [([], doc one, k [("b", j 2)]), ([], doc (.meet one ki), k [("b", j 2)]),
    ([], doc (.meet one two), k []), ([], doc (.meet one two), k [("b", j 1)]),
    ([], doc (.meet one two), k [("c", j 1)]),
    ([], doc (.meet (either shut c1) (.or [(0, m [("k", int 1)]), (0, ki)])), k [("b", .list [j 1])]),
    ([], doc (.meet (either shut c1) (.or [(0, m [("k", int 1)]), (0, ki)])), k [("b", .list [j 2])]),
    ([], doc (.meet (.pref 1 shut) ki), k [("b", .list [j 2])]), ([], doc (.meet (.pref 1 shut) ki), dm []),
    ([], doc (.meet (either inc c1) kd), dm []), ([], doc (.meet (either inc c1) kd), k [("b", j 3)]),
    ([], doc (.meet (.or [(0, deep (m [])), (0, c1)]) w2), dm []),
    ([], doc (.meet (.pref 1 (deep (m []))) w2), dm []),
    ([], doc (.meet (.pref 1 (deep (m []))) w2), x [("b", j 2)]),
    ([], doc (.meet (either (deep (m [("w", .integer)])) c1) (m [("k", m [])])),
      x [("k", dm [("w", j 2)])])]

/-- A default whose path leads to what a term beside it is yet to give waits
for that term, in a list, under a template, inside another default, and in
an arm too. It stands once the term gives the member. -/
def armsThatWaitCases : List (Decls × Val × Data) :=
  let up : Val := c .plus [p ["z"], int 1]
  let gone : Val := .pref 1 (m [("b", rel 1 ["gone"])])
  let y : Val := p ["w", "y"]
  let doc (v r : Val) : Val :=
    m [("x", v), ("w", m [("y", .select up [(int 4, r)] (some (m [])))]), ("z", .or [(1, int 3), (0, .integer)])]
  let g : Val := m [("gone", int 1)]
  let slow (v : Val) : Val := .pref 1 (m [("b", v), ("k", up)])
  let e0 : Data := dm []
  let z3 : Data := dm [("z", j 3)]
  let both (v r : Val) : List (Decls × Val × Data) := [([], doc v r, e0), ([], doc v r, z3)]
  both (.meet gone y) g ++ both (.meet (m [("a", gone)]) y) (m [("a", g)]) ++
    both (.list [.meet gone y] none false) g ++
    both (.map [("p", false, y)] (some (.meet gone (m [("c", int 1)]))) false) g ++
    both (.meet (.pref 1 (m [("a", gone)])) y) (m [("a", g)]) ++
    both (.meet (.or [(0, .meet gone (m [("c", up)])), (0, .string)]) y) g ++
    both (.meet (.pref 1 (m [("b", rel 1 ["k"]), ("d", up)])) (m [("k", int 2)])) g ++
    both (slow (rel 1 ["k"])) g ++ both (slow (.list [rel 2 ["k"]] none false)) g

/-- What the rest of a meet holds is read before the kind an arm holds
itself, one meet out or two, and a default beside a choice doesn't wait
for a value its own arm can never give. -/
def armsWithRestCases : List (Decls × Val × Data) :=
  let c1 : Val := m [("c", int 1)]
  let g1 : Val := m [("g", int 1)]
  let either (a b : Val) : Val := .or [(1, a), (0, b)]
  let ki : Val := m [("k", .integer)]
  let kd : Val := m [("k", .or [(1, int 3), (0, .integer)])]
  let b (v : Val) : Val := m [("b", v)]
  let own (v : Val) : Val := either (m [("b", v), ("k", .integer)]) c1
  let inc : Val := .meet (either (b (c .plus [rel 1 ["k"], int 1])) c1) (either (m [("k", int 2)]) ki)
  let orS (v : Val) : Val := m [("x", .or [(0, v), (0, .string)])]
  let rest (v t : Val) : Val := m [("x", .meet (.meet kd (own v)) t)]
  let made : Val := m [("x", .map [("p", false, m [])] (some (.meet (own (rel 1 ["k"])) kd)) false)]
  let e0 : Data := dm []
  let k (n : Data) : Data := dm [("x", dm [("k", n)])]
  [([], orS (.meet (either (b (rel 1 ["k"])) c1) kd), e0),
    ([], orS (.meet (own (rel 1 ["k"])) ki), k (j 1)), ([], orS (.meet (own (rel 1 ["k"])) g1), k (j 1)),
    ([], rest (rel 1 ["k"]) g1, e0), ([], rest (rel 1 ["k"]) g1, k (j 1)),
    ([], rest (m [("n", rel 2 ["k"])]) (b .any), k (j 1)),
    ([], m [("x", .meet inc g1)], e0), ([], m [("x", .meet inc g1)], k (j 1)),
    ([], m [("x", .meet inc (b (int 4)))], e0), ([], m [("x", .meet inc (b (int 4)))], k (j 3)),
    ([], made, e0), ([], made, dm [("x", dm [("p", dm [("k", j 1)])])]),
    ([], m [("x", .meet (.pref 1 (m [("b", .ride (.sealed true) (.list [rel 2 ["k"]] none false) []),
      ("k", .integer)])) kd)], k (j 3))]

/-- What stands beside a default is read again in what the data or the document
leaves of it, whatever call or operation it is. In
`x: *{k: 1} & {b: match($.x.k, 1, 3, 4)} & {k: 2}`, `b` is 4. -/
def armsLeftCases : List (Decls × Val × Data) :=
  let star : Val := .pref 1 (m [("k", int 1)])
  let xk : Val := p ["x", "k"]
  let pick : Val := .select xk [(int 1, int 3)] (some (int 4))
  let inc (v : Val) : Val := c .plus [v, int 1]
  let x (d : List (String × Data)) : Data := dm [("x", dm d)]
  let own : Val := m [("x", .meet star (m [("b", .or [(1, pick), (0, .integer)])]))]
  let left (v : Val) (good bad : Data) : List (Decls × Val × Data) :=
    let doc : Val := m [("x", .meet (.meet star (m [("b", v)])) (m [("k", int 2)]))]
    [([], doc, x [("b", good)]), ([], doc, x [("b", bad)])]
  [([], own, x [("k", j 2)]), ([], own, x [("k", j 2), ("b", j 4)]), ([], own, x [("k", j 2), ("b", j 3)])] ++
    left pick (j 4) (j 3) ++ left (inc (rel 1 ["k"])) (j 3) (j 2) ++ left (c .copy [rel 1 ["k"]]) (j 2) (j 1) ++
    left (c .each [.list [int 1] none false, m [("v", xk)]]) (.list [dm [("v", j 2)]]) (.list [dm [("v", j 1)]]) ++
    left (c .pack [m [("p", int 1)], xk]) (dm [("p", j 2)]) (dm [("p", j 1)]) ++
    left (m [("n", inc (rel 2 ["k"]))]) (dm [("n", j 3)]) (dm [("n", j 2)])

/-- An operation whose operand no path has read yet waits beside a kind, a
choice of kinds, a check or a map, and meets it once it is made: over `k: 2`,
the `c` of `x: {c: integer} & {c: .k + 1, k: integer}` is 3. -/
def operationsBesideCases : List (Decls × Val × Data) :=
  let up (v : Val) : Val := m [("c", c .plus [v, int 1])]
  let doc (v : Val) : Val :=
    m [("x", .meet (m [("c", v)]) (m [("c", c .plus [rel 1 ["k"], int 1]), ("k", .integer)]))]
  let late (v : Val) : Val := m [("x", .meet v (up (p ["w", "y"]))),
    ("w", m [("y", .select (p ["q", "z"]) [(int 1, int 2)] (some (int 3)))]), ("q", m [("z", .integer)])]
  let kinds : Val := .or [(0, .integer), (0, .string)]
  let e0 : Data := dm []
  let k (d : List (String × Data)) : Data := dm [("x", dm (("k", j 2) :: d))]
  let z (d : List (String × Data)) : Data := dm (("q", dm [("z", j 1)]) :: d)
  let each (v : Val) : List (Decls × Val × Data) :=
    [([], doc v, e0), ([], doc v, k []), ([], doc v, k [("c", j 3)]), ([], doc v, k [("c", j 4)])]
  each .integer ++ each kinds ++ each (.call (.bnd .min) [int 1]) ++
    [([], doc .string, k []), ([], doc .mapKind, e0), ([], doc .mapKind, k []), ([], doc (m []), k []),
      ([], doc (.or [(0, .integer), (0, .mapKind)]), k []),
      ([], late (m [("c", kinds)]), z []), ([], late (m [("c", kinds)]), z [("x", dm [("c", j 3)])]),
      ([], late (m [("c", kinds)]), z [("x", dm [("c", j 4)])]),
      ([], late (.pref 1 (m [("c", int 5)])), z []),
      ([], late (.pref 1 (m [("c", int 5)])), z [("x", dm [("c", j 4)])])]

/-- An arm inside a default, or met with one, fails where its path names
nothing in the default nor in what meets it, through a seal too. In
`x: *{k: 2, a: *(.l.m) | 5}`, `a` is 5. An arm that waits on such a path has
no parent type to fall back on: what it refuses leaves the other arm. -/
def armsLostCases : List (Decls × Val × Data) :=
  let lm : Val := rel 1 ["l", "m"]
  let c1 : Val := m [("c", int 1)]
  let k2 : Val := m [("k", int 2)]
  let either (a b : Val) : Val := .or [(1, a), (0, b)]
  let star (v : Val) : Val := .pref 1 v
  let k (v : Val) : Val := m [("k", int 2), ("a", v)]
  let five : Val := either lm (int 5)
  let same : Val := .or [(0, lm), (0, int 5)]
  let kind : Val := either lm .integer
  let shut (v : Val) : Val := .ride (.sealed true) v []
  let wide (v : Val) : Val := .ride .opened v []
  let e0 : Data := dm []
  let x (d : List (String × Data)) : Data := dm [("x", dm d)]
  let a3 : Data := x [("a", j 3)]
  let l3 : Data := x [("l", dm [("m", j 3)])]
  let doc (v : Val) (d : Data) : Decls × Val × Data := ([], m [("x", v)], d)
  [doc (star (k five)) e0, doc (star (k kind)) e0, doc (star (k kind)) a3, doc (star (k same)) e0,
    doc (.meet (star k2) (m [("a", kind)])) a3, doc (.meet (star k2) (m [("a", same)])) a3,
    doc (either (k five) c1) a3, doc (.or [(0, k five), (0, c1)]) a3,
    doc (.meet (either k2 c1) (m [("a", kind)])) e0, doc (.meet (either k2 c1) (m [("a", kind)])) a3,
    doc (star (m [("k", int 2), ("w", m [("a", either (rel 2 ["l", "m"]) (int 5))])])) e0,
    doc (star (m [("k", int 2), ("w", m [("a", either (rel 1 ["l"]) .integer)])])) (x [("w", dm [("l", j 3)])]),
    doc (star (.list [either (rel 1 ["l"]) (int 5)] none false)) (dm [("x", .list [j 3])]),
    doc (star (k (either (c .plus [lm, int 1]) (int 5)))) e0, doc (star (k (either (p ["x", "l"]) (int 5)))) e0,
    doc (star (k (either (m [("b", rel 2 ["l"])]) (int 5)))) (x [("a", dm [("b", j 3)])]),
    doc (star (shut (k five))) e0, doc (star (shut (k kind))) a3, doc (star (shut (k same))) l3,
    doc (star (shut (m [("k", .integer), ("a", either (rel 1 ["k"]) (int 5))]))) (x [("k", j 3)]),
    doc (either (shut (k five)) c1) e0, doc (either (shut (k five)) c1) a3,
    doc (star (wide (k five))) l3, doc (star (wide (k kind))) l3,
    doc (either (wide (k five)) c1) (x [("a", j 3), ("k", j 1)]),
    doc (star (m [("a", .or [(0, int 1), (0, m [("c", rel 2 ["q"])])])])) e0,
    doc (star (m [("a", .or [(0, m [("c", rel 1 ["q"])]), (0, int 1)])])) e0,
    doc (star (m [("a", either (m [("c", rel 1 ["q"])]) (int 1))])) e0,
    doc (star (m [("a", .or [(0, int 1), (1, m [("c", rel 2 ["q"])])])])) e0]

/-- A default's parent type lifts what the default reads before any data, with
what the rest of the schema has where the default lacks the member. In
`x: *{b: .a} & {a: 5}`, `b` takes 6 and refuses 2.5, wherever the default
stands. In `x: *{a: number, b: .a}`, data that give `a` 5 leave `b` its 2.5. -/
def liftedAloneCases : List (Decls × Val × Data) :=
  let n : Number := .float (.dyadic 5 (-1))
  let half : Data := .num n
  let a5 : Val := m [("a", int 5)]
  let own : Val := .pref 1 (m [("a", .number), ("b", rel 1 ["a"])])
  let lent : Val := .pref 1 (m [("b", rel 1 ["a"])])
  let two : Val := .pref 1 (m [("a", .integer), ("b", rel 1 ["a"]), ("c", rel 1 ["d"])])
  let both : Val := .meet lent a5
  let nest : Val := m [("p", both)]
  let c1 : Val := m [("c", int 1)]
  let x (d : Data) : Data := dm [("x", d)]
  let xp (d : Data) : Data := x (dm [("p", d)])
  let ab (d : Data) : Data := dm [("a", j 5), ("b", d)]
  let doc (v : Val) (d : Data) : Decls × Val × Data := ([], m [("x", v)], d)
  let given (v : Val) (put : Data → Data) : List (Decls × Val × Data) :=
    [doc v (put (ab half)), doc v (put (ab (j 6))), doc v (put (ab (.str "s")))]
  let each (v : Val) (put : Data → Data) : List (Decls × Val × Data) :=
    doc v (put (dm [("b", half)])) :: given v put
  let named (d : Data) : Decls × Val × Data :=
    ([], m [("x", .meet lent (p ["q", "c"])), ("q", m [("c", a5)])], x (dm [("b", d)]))
  let cd (b' c' : Data) : Data := x (dm [("a", j 5), ("b", b'), ("c", c'), ("d", j 3)])
  [doc own (x (ab half)), doc own (x (ab (.str "s"))),
    doc (.meet own (m [("a", .number)])) (x (ab half)), doc (.meet own (m [("a", .number)])) (x (ab (.str "s"))),
    named half, named (j 6), named (.str "s"),
    doc (.meet lent (m [("a", int 5), ("b", .lit (.num n))])) (dm []),
    doc (.meet lent (m [("a", int 5), ("b", int 6)])) (dm []),
    doc (.meet two (m [("d", int 3)])) (cd (j 6) (j 4)), doc (.meet two (m [("d", int 3)])) (cd half (j 4)),
    doc (.meet two (m [("d", int 3)])) (cd half half)] ++
    each both x ++ each nest xp ++ each (.map [("p", true, both)] none false) xp ++
    each (.list [both] none false) (fun d => x (.list [d])) ++
    each (.map [("k", false, a5)] (some lent) false) (fun d => x (dm [("k", d)])) ++
    [doc (.pref 1 nest) (xp (ab (j 6))), doc (.pref 1 nest) (xp (ab (.str "s")))] ++
    each (.or [(0, nest), (0, c1)]) xp ++ each (.or [(1, nest), (0, c1)]) xp

/-- A default whose own member another term of the schema narrows
(ruling 167): its parent type lifts what the member's path reads where
the default stands alone, so `x: *{a: number, b: .a} & {a: 5}` takes any
`b`. The two in either order, as one document, copied, in a template,
beside one, sealed, inside a member, met there, in a list and under a
name; a path two steps down and one from the root, and one through a
third member; the default in an arm, and beside a choice; and a member
the default lacks, two steps down, which the schema supplies. -/
def heldAloneCases : List (Decls × Val × Data) :=
  let half : Data := .num (.float (.dyadic 5 (-1)))
  let a (v : Val) : Val := m [("a", v)]
  let a5 : Val := a (int 5)
  let own : Val := .pref 1 (m [("a", .number), ("b", rel 1 ["a"])])
  let both : Val := .meet own a5
  let deep (k : String) : Val := .pref 1 (m [("a", m [("m", .number)]), ("b", rel 1 ["a", k])])
  let doc (v : Val) (d : Data) : Decls × Val × Data := ([], m [("x", v)], d)
  let x (d : Data) : Data := dm [("x", d)]
  let xp (d : Data) : Data := x (dm [("p", d)])
  let b (d : Data) : Data := dm [("b", d)]
  let ab (d : Data) : Data := dm [("a", j 5), ("b", d)]
  let each (f : Data → Decls × Val × Data) : List (Decls × Val × Data) := [f half, f (js "s"), f (j 6)]
  each (fun d => doc both (x (b d))) ++ each (fun d => doc both (x (ab d))) ++
    [doc both (dm []), doc (.meet own (m [("a", int 5), ("b", .lit (.num (.float (.dyadic 5 (-1)))))])) (dm [])] ++
    each (fun d => doc (.meet a5 own) (x (b d))) ++
    each (fun d => ([], m [("t", m [("k", both)]), ("x", p ["t"])], x (dm [("k", b d)]))) ++
    each (fun d => doc (tmpl both) (xp (b d))) ++
    [doc (ms [("p", m [])] both) (xp (b half)), doc (ms [("p", own)] a5) (xp (b half)),
      doc (.ride (.sealed true) both []) (x (b half)), doc (m [("p", both)]) (xp (b half)),
      doc (.meet (m [("p", own)]) (m [("p", a5)])) (xp (b half)), doc (lst [both]) (x (jl [b half])),
      ([("c", both)], m [("x", .alias "c")], x (b half)),
      ([("c", own)], m [("x", .meet (.alias "c") a5)], x (b half)),
      ([], m [("x", .meet (p ["t"]) own), ("t", a5)], x (b half)),
      doc (.meet (deep "m") (a (m [("m", int 5)]))) (x (b half)),
      doc (.meet (deep "n") (a (m [("m", int 5), ("n", int 5)]))) (x (b half)),
      doc (.meet (.pref 1 (m [("a", .number), ("b", p ["x", "a"])])) a5) (x (b half)),
      doc (.meet (.pref 1 (m [("a", .number), ("c", rel 1 ["a"]), ("b", rel 1 ["c"])])) a5) (x (b half)),
      doc (.or [(0, m [("p", both)]), (0, m [("p", int 1)])]) (xp (b half)),
      doc (.meet own (.or [(0, a5), (0, a (int 6))])) (x (ab half)),
      doc (.meet own (.or [(0, a5), (0, .string)])) (x (ab half)),
      doc (.meet own (.pref 1 a5)) (x (dm [("a", j 6), ("b", half)]))]

/-- A member beside a disjunction that reads a key of its arms (ruling
166) reads the key in each: beside a map, or beside another arm; beside
a lone default; in a template over a member that is the disjunction and
over an element; and beside a name for it. Each over data that takes an
arm, one that contradicts it and none, then one arm that lacks the key,
a path from the root, one through a call, a `match` and a sum, the two
in statements of their own, under an optional key, inside a name's own
body and beside a template that is the disjunction. -/
def memberInArmsCases : List (Decls × Val × Data) :=
  let k (n : ℤ) (h : IntegerLeaf n := by decide) : Val := m [("k", int n h)]
  let u : Val := .or [(0, k 1), (0, k 2)]
  let star : Val := .pref 1 (k 1)
  let a (v : Val) : Val := m [("a", v)]
  let one : Val := a (rel 1 ["k"])
  let arm : Val := .or [(0, one), (0, .string)]
  let tag : Val := .or [(0, m [("t", str "p")]), (0, m [("t", str "q")])]
  let pu (v : Val) : Val := m [("p", v)]
  let doc (v : Val) : Decls × Val := ([], m [("x", v)])
  let named (b v : Val) : Decls × Val := ([("c", b)], m [("x", v)])
  let c : Val := .alias "c"
  let x (d : Data) : Data := dm [("x", d)]
  let ka (n : ℤ) (h : IntegerLeaf n := by decide) : Data := dm [("k", j 2), ("a", j n h)]
  let over (s : Decls × Val) (ds : List Data) : List (Decls × Val × Data) := ds.map fun d => (s.1, s.2, d)
  let all (s : Decls × Val) (put : Data → Data := x) : List (Decls × Val × Data) :=
    over s [dm [], put (ka 2), put (ka 1)]
  let inP (d : Data) : Data := x (dm [("p", d)])
  let inL (d : Data) : Data := x (jl [d])
  all (doc (.meet u one)) ++ all (doc (.meet one u)) ++ all (doc (.meet u arm)) ++
    all (doc (.meet star one)) ++ over (doc (.meet star one)) [x (dm [("k", j 2)])] ++
    all (doc (ms [("p", u)] one)) inP ++ all (doc (ms [("p", star)] one)) inP ++
    all (doc (.list [u] (some one) false)) inL ++
    all (named u (.meet c one)) ++ all (named u (.meet c arm)) ++ all (named star (.meet c one)) ++
    all (named u (ms [("p", c)] one)) inP ++
    over (doc (.meet (.or [(0, k 1), (0, m [("j", int 2)])]) one))
      [dm [], x (dm [("k", j 1), ("a", j 1)]), x (dm [("j", j 2), ("a", j 1)])] ++
    all (doc (.meet u (a (p ["x", "k"])))) ++ all (doc (.meet u (a (.call .maybe [rel 1 ["k"]])))) ++
    over (doc (.meet tag (m [("label", .call .plus [str "is-", rel 1 ["t"]])])))
      [dm [], x (dm [("t", js "q")]), x (dm [("t", js "q"), ("label", js "is-q")]),
        x (dm [("t", js "q"), ("label", js "is-p")])] ++
    over (doc (.meet tag (m [("l", .select (rel 1 ["t"]) [(str "p", int 1), (str "q", int 2)] none)])))
      [x (dm [("t", js "q"), ("l", j 2)]), x (dm [("t", js "q"), ("l", j 1)])] ++
    all (doc (.meet (pu u) (pu one))) inP ++
    all (doc (.meet (.map [("p", true, u)] none false) (.map [("p", true, one)] none false))) inP ++
    all (doc (.meet (lst [u]) (lst [one]))) inL ++
    all (named (.meet u one) c) ++ all (named (pu u) (.meet c (pu one))) inP ++
    all (doc (.meet (.or [(0, pu (k 1)), (0, pu (k 2))]) (tmpl one))) inP ++
    all (doc (.meet (.meet u one) (m [("b", rel 1 ["a"])]))) ++
    all (doc (.ride (.sealed true) (.meet u one) [])) ++
    all (doc (ms [("p", one)] u)) inP ++ all (doc (.meet (tmpl u) (pu one))) inP ++
    all (doc (.list [one] (some u) false)) inL ++ all (named u (ms [("p", one)] c)) inP

/-- Arms that differ only in a mark, which are two values, and arms whose
marks stand on what each of them was tried against. -/
def markedArmsCases : List (Decls × Val × Data) :=
  let h (v : Val) (r : List (String × Val)) : Val := m ([("h", v)] ++ r)
  let x (d : List (String × Data)) : Data := dm [("x", dm d)]
  let two (v w : Val) (r : List (String × Val)) : Val := .or [(0, h v r), (0, h w r)]
  let doc (v : Val) (d : Data) : Decls × Val × Data := ([], m [("x", v), ("q", int 3)], d)
  let one : Val := int 1
  let pick : List (String × Val) := [("a", .or [(1, one), (0, .integer)])]
  let ranked (n o : Nat) : Val := .meet (.pref n (h (hide one) [("k", one)])) (.pref o (h one [("k", int 2)]))
  let kept (c : Val) : Val := .meet (.meet (m [("a", one)]) c)
    (.or [(0, m [("a", hide .integer), ("t", one)]), (0, m [("a", .integer), ("t", int 2)])])
  [doc (two (hide one) one []) (dm []), doc (two (hide one) one []) (x [("h", j 1)]),
    doc (two one (hide one) []) (dm []), doc (two (type one) one []) (dm []),
    doc (two (hide one) (type one) []) (dm []), doc (two (hide one) (hide one) []) (dm []),
    doc (two (hide .integer) .integer []) (x [("h", j 1)]),
    doc (two (hide one) one pick) (dm []), doc (two one (hide one) pick) (x [("a", j 2)]),
    doc (two (hide one) (hide one) pick) (dm []),
    doc (two (hide one) one [("a", p ["q"])]) (dm []), doc (two (hide one) one [("a", c .plus [p ["q"], one])]) (dm []),
    doc (.or [(0, m [("k", h (hide one) [])]), (0, m [("k", h one [])])]) (dm []),
    doc (.or [(1, h (hide one) []), (0, h one [])]) (dm []),
    doc (ranked 2 1) (x [("k", j 2)]), doc (ranked 1 2) (x [("k", j 2)]),
    doc (kept (.must .mapKind "m")) (x [("t", j 2)]), doc (kept (.must .mapKind "m")) (x [("t", j 1)])]

/-- Three choices in the result of a `match`, the first with an arm that reads
a member the third supplies. -/
def threeChoices : Val :=
  let or2 (v w : Val) : Val := .or [(0, v), (0, w)]
  let own : Val := m [("b", rel 1 ["k"]), ("k", .integer)]
  .select (int 1) [(int 1, .meet (.meet (or2 own (str "s")) (or2 (m [("c", int 1)]) (str "t")))
    (or2 (m [("k", int 1)]) (m [("k", str "a")])))] none

/-- What a term beside an arm supplies. An arm of another choice may hold the
member a path reads, so the path waits for that choice, and a check holds no
member, so a path that only a check stands beside names nothing. -/
def suppliedBesideCases : List (Decls × Val × Data) :=
  let bk : Val := m [("b", rel 1 ["k"])]
  let held (v : Val) : Val := .meet v (.must .mapKind "m")
  let perhaps : Val := held (.pref 1 (m [("b", c .maybe [rel 1 ["k"]])]))
  let either : Val := .or [(0, held bk), (0, m [("c", int 1)])]
  let doc (v : Val) (d : Data) : Decls × Val × Data := ([], m [("x", v)], d)
  let x (d : List (String × Data)) : Data := dm [("x", dm d)]
  [doc threeChoices (dm []), doc threeChoices (x [("k", j 1)]), doc threeChoices (x [("b", j 2)]),
    doc (held (.pref 1 bk)) (dm []), doc (held (.pref 1 bk)) (x [("k", j 1)]),
    doc perhaps (dm []), doc perhaps (x [("b", j 2)]),
    doc either (dm []), doc either (x [("b", j 1)])]

/-- Two paths that print alike but for their quotes, each to a `match` that
waits for `z`: `$."q.b"` takes one step and `$.q.b` two. -/
def alikeSteps (a b v w x : Val) : Decls × Val :=
  let made (r o : Val) : Val := .select (p ["z"]) [(int 1, r)] (some o)
  ([], m [("z", .or [(1, int 1), (0, .integer)]), ("q.b", made a b), ("q", m [("b", made v w)]), ("x", x)])

/-- A meet of the two holds both values. -/
def alikeStepsMet : Decls × Val :=
  let a (n : Val) : Val := m [("a", n)]
  let b (n : Val) : Val := m [("c", n)]
  alikeSteps (a (int 1)) (a (int 2)) (b (int 3)) (b (int 4)) (.meet (p ["q.b"]) (p ["q", "b"]))

/-- A choice of the two is two arms. -/
def alikeStepsCases : List (Decls × Val × Data) :=
  let one : Val := p ["q.b"]
  let two : Val := p ["q", "b"]
  let nums (x : Val) (d : List (String × Data)) : Decls × Val × Data :=
    let doc := alikeSteps (int 1) (int 2) (int 3) (int 4) x
    (doc.1, doc.2, dm d)
  let either (f : Val → Val) : Val := .or [(0, f one), (0, f two)]
  let inc (v : Val) : Val := c .plus [v, int 1]
  let bag (v : Val) : Val := m [("v", v)]
  let met (d : List (String × Data)) : Decls × Val × Data :=
    (alikeStepsMet.1, alikeStepsMet.2, dm [("x", dm d)])
  [nums (either inc) [], nums (either inc) [("x", j 4)], nums (either inc) [("z", j 2), ("x", j 5)],
    nums (either bag) [], nums (either bag) [("x", dm [("v", j 3)])],
    nums (.or [(0, one), (0, one)]) [("x", j 3)], nums (.meet one two) [],
    met [("c", j 3)], met [("a", j 2)]]

/-- What such a member writes. -/
def armsBesideGenCases : List (Decls × Val) :=
  let k1 : Val := m [("k", int 1)]
  let k2 : Val := m [("k", int 2)]
  let u : Val := .or [(0, k1), (0, k2)]
  let star : Val := .pref 1 k1
  let a (v : Val) : Val := m [("a", v)]
  let one : Val := a (rel 1 ["k"])
  let nest : Val := a (m [("b", rel 2 ["k"])])
  let left (w r : Val) : Val := m [("x", .meet (.meet w r) k2)]
  [([], left u one), ([], left u (a (p ["x", "k"]))), ([], left u nest),
    ([], left u (a (c .plus [rel 1 ["k"], int 1]))),
    ([], left u (.pref 1 nest)), ([], left u (.or [(0, one), (0, .string)])),
    ([("c", u)], left (.alias "c") one),
    ([], left star one), ([], left star nest),
    ([], m [("x", .map [("p", false, .meet u k2)] (some one) false)]),
    ([], m [("x", .map [("p", false, .meet star k2)] (some one) false)]),
    ([], m [("x", .list [.meet u k2, .meet u k1] (some one) false)])]

/-- What an arm writes that reads its own paths in what it is met with. -/
def armsWithPeerGenCases : List (Decls × Val) :=
  let c1 : Val := m [("c", int 1)]
  let k1 : Val := m [("k", int 1)]
  let k2 : Val := m [("k", int 2)]
  let ki : Val := m [("k", .integer)]
  let kd : Val := m [("k", .or [(1, int 3), (0, .integer)])]
  let w2 : Val := m [("k", m [("w", int 2)])]
  let either (a b : Val) : Val := .or [(1, a), (0, b)]
  let b (v : Val) : Val := m [("b", v)]
  let one : Val := either (b (rel 1 ["k"])) c1
  let up (v : Val) : Val := c .plus [v, int 1]
  let shut : Val := b (.ride (.sealed true) (.list [rel 2 ["k"]] none false) [])
  let deep (v : Val) : Val := m [("b", rel 1 ["k", "w"]), ("k", v)]
  let own : Val := either (m [("b", rel 1 ["k"]), ("k", .integer)]) c1
  let two (n : Val) : Val := either (m [("k", n)]) ki
  let doc (v : Val) : Decls × Val := ([], m [("x", v)])
  let late (v r : Val) : Decls × Val := ([], m [("x", .meet v (p ["w", "y"])),
    ("w", m [("y", .select (up (p ["z"])) [(int 4, r)] (some (m [])))]), ("z", int 3)])
  [doc (.meet one k2), doc (.meet k2 one), doc (.meet (either (b (p ["x", "k"])) c1) k2),
    doc (.meet (either (b (.list [rel 2 ["k"]] none false)) c1) k2),
    doc (.meet (either (b (up (rel 1 ["k"]))) c1) k2), doc (.meet (either shut c1) k2),
    doc (.meet (.meet one ki) k2), doc (.meet one kd), doc (.meet (either (b (rel 1 ["k"])) .mapKind) k2),
    doc (.meet (.pref 1 (b (rel 1 ["k"]))) k2), doc (.meet (either (deep (m [])) c1) w2),
    doc (.meet (.pref 1 (deep (m []))) w2), doc (.meet (either (deep (m [("w", .integer)])) c1) w2),
    late one k2, late (.pref 1 (b (rel 1 ["gone"]))) (m [("gone", int 1)]),
    doc (.meet (.or [(0, .meet (either (b (rel 1 ["gone"])) c1) (m [("c", int 4)])), (0, str "s")])
      (m [("gone", int 1)])),
    doc (.list [.meet one k2] none false), doc (.map [("p", false, k2)] (some one) false),
    doc (.meet (.meet (either shut c1) (two (int 1))) k2), doc (.meet (.meet one (two (int 1))) k2),
    ([], m [("x", .pref 1 (m [("b", rel 1 ["k"]), ("k", up (p ["z"]))])), ("z", int 3)]),
    ([("c", one)], m [("x", .meet (.alias "c") k2)]),
    doc (.meet (.or [(0, .meet one ki), (0, str "s")]) k1), doc (.meet kd own), doc (.meet (.meet kd own) k2),
    doc (.meet (.meet (either (b (up (rel 1 ["k"]))) c1) (two (int 2))) (m [("g", int 1)]))]

/-- What a member writes beside a default the document overrides, what an
operation writes beside a kind or a check, and which arm is left where a path
of another names nothing. -/
def armsLeftGenCases : List (Decls × Val) :=
  let star (v : Val) : Val := .pref 1 v
  let either (a b : Val) : Val := .or [(1, a), (0, b)]
  let xk : Val := p ["x", "k"]
  let rk : Val := rel 1 ["k"]
  let pick : Val := .select xk [(int 1, int 3)] (some (int 4))
  let inc (v : Val) : Val := c .plus [v, int 1]
  let k2 : Val := m [("k", int 2)]
  let left (d : List (String × Val)) : Decls × Val :=
    ([], m [("x", .meet (.meet (star (m [("k", int 1)])) (m d)) k2)])
  let op (v : Val) : Decls × Val :=
    ([], m [("x", .meet (.meet (m [("c", v)]) (m [("c", inc rk), ("k", .integer)])) k2)])
  let c1 : Val := m [("c", int 1)]
  let five : Val := either (rel 1 ["l", "m"]) (int 5)
  let k (v : Val) : Val := m [("k", int 2), ("a", v)]
  let a (v : Val) : Val := m [("a", v)]
  let doc (v : Val) : Decls × Val := ([], m [("x", v)])
  [left [("b", pick)], left [("b", pick), ("c", inc rk)], left [("b", rk), ("c", inc rk)], left [("b", c .copy [rk])],
    left [("b", c .each [.list [int 1] none false, m [("v", xk)]])], left [("b", c .pack [m [("p", int 1)], xk])],
    left [("b", m [("n", inc (rel 2 ["k"]))])], left [("b", either pick .integer)],
    op .integer, op (.or [(0, .integer), (0, .string)]), op (.or [(0, .integer), (0, str "n")]),
    op (.call (.bnd .min) [int 1]),
    doc (star (k five)), doc (.meet (star (k five)) (a (int 5))), doc (.meet (either (k five) c1) (a (int 3))),
    doc (.meet (either (k five) c1) (a (int 5))), doc (.meet (either k2 c1) (a five)),
    doc (.meet (either k2 (m [("l", m [("m", int 7)])])) (a five)),
    doc (star (.ride (.sealed true) (k five) [])), doc (star (.ride .opened (k five) [])),
    doc (either (.ride (.sealed true) (k five) []) c1)]

/-- What the arm that is left writes, where an arm that isn't marks or
annotates a member the document holds. -/
def markedArmsGenCases : List (Decls × Val) :=
  let arm (t : String) (v : Val) : Val := m [("t", str t), ("h", v)]
  let doc (v : Val) : Decls × Val := ([], m [("x", v)])
  let two (mk : Val → Val) (v : Val) : Val := .or [(0, arm "p" (mk v)), (0, arm "q" v)]
  let q1 : Val := arm "q" (int 1)
  let a1 : Val := m [("a", int 1)]
  let ai : Val := m [("a", .integer)]
  let u : Val := two hide .integer
  let as : Val := c .gen [m [("as", str "string")]]
  let v (a w : Val) : Decls × Val := ([], m [("v", .meet a w)])
  [doc (.meet u q1), doc (.meet q1 u), doc (.meet u (arm "p" (int 1))),
    doc (.meet (.or [(0, arm "q" .integer), (0, arm "p" (hide .integer))]) q1),
    doc (.meet (two type .integer) q1), doc (.meet (two hide .any) q1),
    doc (.meet (two hide (.call (.bnd .min) [int 0])) q1), doc (.meet (two hide ai) (arm "q" a1)),
    doc (.meet (two hide (.list [.integer] none true)) (arm "q" (.list [int 1] none false))),
    doc (.meet (.or [(0, arm "p" (m [("a", hide .integer)])), (0, arm "q" ai)]) (arm "q" a1)),
    ([], m [("x", .meet u (p ["d"])), ("d", q1)]), ([("c", u)], m [("x", .meet (.alias "c") q1)]),
    ([], m [("x", .map [("k", false, q1)] (some u) false)]), doc (.meet u (.or [(1, q1), (0, arm "p" (int 2))])),
    doc (.meet (.pref 2 (m [("h", hide (int 1)), ("k", int 1)])) (.pref 1 (m [("h", int 1), ("k", int 2)]))),
    v (.or [(1, .meet (.lit (.bool false)) as), (0, .boolean)]) (.lit (.bool true)),
    v (.or [(1, .meet (.lit (.bool false)) as), (0, .integer)]) (.lit (.bool true)),
    v (.or [(0, .meet (.lit (.bool false)) as), (0, .boolean)]) (.lit (.bool true)),
    v (.meet (.pref 1 (int 1)) as) (int 2),
    doc (.meet (.or [(0, arm "p" (.meet .integer as)), (0, arm "q" .integer)]) q1)]

def armsBesideRows : IO Unit := do
  IO.println "# A member beside a choice or a lone default reads its paths in the arm that is"
  IO.println "# left, in rows ba0 on: the arm a term of the document leaves, or the data where"
  IO.println "# the member is an arm itself, one step down or two, from the root, through a"
  IO.println "# call, in what a template makes, and beside a name for the choice. A check"
  IO.println "# beside a choice waits in each arm apart, in rows ba138 on, and two arms that are"
  IO.println "# one meet are one arm, in rows ba210 on. An arm reads its own paths in what it is"
  IO.println "# met with, in rows ba258 on, waits for what a term beside it is yet to give, in"
  IO.println "# rows ba303 on, and reads the rest of its meet before a kind of its own, in rows"
  IO.println "# ba357 on. What stands beside a default is read again in what is left of it, in"
  IO.println "# rows ba396 on, an operation that waits meets a kind or a check once it is made,"
  IO.println "# in rows ba441 on, an arm fails whose path names nothing in the default that"
  IO.println "# holds it, in rows ba507 on, and a default's parent type lifts what the default"
  IO.println "# reads before any data, in rows ba594 on. Arms that differ in a mark are two, and an"
  IO.println "# arm's marks stand on no other arm's value, in rows ba720 on. A path waits for a"
  IO.println "# choice that may supply it, and names nothing where only a check stands beside it,"
  IO.println "# in rows ba774 on. Two paths that print alike but for their quotes are two, in"
  IO.println "# rows ba801 on. A default's parent type lifts a member the default holds as the"
  IO.println "# default alone holds it (ruling 167), in rows ba828 on. A member beside a choice"
  IO.println "# that reads a key only the arms hold reads it in each arm (ruling 166), in rows"
  IO.println "# ba930 on."
  pathRows "ba" (armsBesideCases ++ checksBesideCases ++ equalArmsCases ++ armsWithPeerCases ++
    armsThatWaitCases ++ armsWithRestCases ++ armsLeftCases ++ operationsBesideCases ++ armsLostCases ++
    liftedAloneCases ++ markedArmsCases ++ suppliedBesideCases ++ alikeStepsCases ++ heldAloneCases ++
    memberInArmsCases)

def armsBesideGenRows : IO Unit := do
  IO.println "# What a member beside a choice or a lone default writes, in rows ba0 on, and an"
  IO.println "# arm that reads its own paths in what it is met with, in rows ba12 on. What is"
  IO.println "# left of a default, an operation beside a kind, and an arm whose path is lost"
  IO.println "# write theirs in rows ba38 on, and the arm that is left, where another marks a"
  IO.println "# member the document holds, in rows ba59 on. Row ba79 is a path that waits for"
  IO.println "# the last of three choices, and row ba80 a meet of two paths that print alike but"
  IO.println "# for their quotes. Row ba81 is a default met with a member it holds, narrowed."
  writeRows "ba" (armsBesideGenCases ++ armsWithPeerGenCases ++ armsLeftGenCases ++ markedArmsGenCases ++
    [([], m [("x", threeChoices)]), alikeStepsMet,
      ([], m [("x", .meet (.pref 1 (m [("a", .number), ("b", rel 1 ["a"])]))
        (m [("a", int 5), ("b", .lit (.num (.float (.dyadic 5 (-1)))))]))])])
