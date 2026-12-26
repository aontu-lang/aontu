import Oracle.Gen

/-! The oracle's cases for a cycle that one arm of a choice closes, which is the schema's error whatever the data
takes (ruling 139), for the cycles the same search finds in what a place holds, and for the paths that close none. -/

open Aontu
open Case

/-- `x: v`, with what stands beside `x`. -/
def atX (v : Val) (rest : List (String × Val) := []) : Val := m (("x", v) :: rest)

/-- A choice between `v` and a map that closes no cycle. -/
def orZ (v : Val) : Val := .or [(0, v), (0, m [("z", int 1)])]

/-- What `x` holds where it closes a cycle by itself, beside what stands
next to `x`: a member that reads itself, by a path from the top or by one
from where it stands, in a call, an operation, a bound and an element, and
through a neighbour of either; a generator, a call or a path whose place
holds what it reads; and a member that reads what a template gives it. -/
def armForms : List (Val × List (String × Val)) :=
  let a : Val := p ["x", "a"]
  let own : Val := rel 1 ["a"]
  let back : String × Val := ("b", own)
  let made : Val := m [("v", int 1)]
  let t : Val := m [("t", m [("k", m [])])]
  let xt : Val := p ["x", "t"]
  let k1 : Val := m [("k", int 1)]
  let toT (v : Val) : List (String × Val) := [("y", v)]
  [(m [("a", a)], []), (m [("a", own)], []), (m [("a", rel 1 ["b"]), back], []),
    (m [("a", p ["x", "b"]), ("b", a)], []), (m [("a", c .copy [own])], []), (m [("a", c .plus [own, int 1])], []),
    (m [("a", bnd .min [own])], []), (m [("a", m [("d", p ["x", "a", "d"])])], []),
    (lst [.path [.key "x", .idx 0]], []), (m [("a", p ["y"])], toT a), (m [("n", int 1), ("a", p ["y"])], toT (c .copy [a])),
    (.meet t (c .pack [xt, made]), []), (.meet t (c .pack [c .copy [xt], made]), []),
    (.meet t (c .pack [p ["y"], made]), toT xt), (m [("a", c .pack [p ["y", "b"], made])], toT a),
    (.meet t (c .copy [xt]), []), (.meet t xt, []), (.meet t (c .move [xt]), []), (.meet t (p ["y"]), toT xt),
    (m [("a", .filter (p ["x", "s"]) .any), ("s", m [("k", p ["x", "a", "k"])])], []),
    (m [("a", c .pack [k1, p ["x", "b"]]), ("b", rel 1 ["a", "k"])], []),
    (m [("a", c .pack [p ["y"], p ["x", "b"]]), ("b", rel 1 ["a", "k"])], toT k1),
    (m [("a", c .each [lst [int 1], p ["x", "b"]]), ("b", .path [.up 1, .key "a", .idx 0])], []),
    (m [("m", ms [("k", m [])] (m [("a", own)]))], []), (m [("m", ms [("k", m [])] (m [("a", rel 1 ["b"]), back]))], []),
    (m [("m", c .pack [m [("q", int 1)], .meet t (c .pack [p ["x", "m", "q", "t"], made])])], [])]

/-- Each on its own, and in one arm of a choice. -/
def armFormCases : List (Decls × Val × Data) :=
  armForms.flatMap fun f => [([], atX f.1 f.2, dm []), ([], atX (orZ f.1) f.2, dm [])]

/-- Where the arm stands: beside the other arm, starred, in a default, in a
choice of a choice, under a mark, a seal and a copy, met with a map, a kind
and a check, in an element, a name's body, what a path names, a member the
schema gives a template or the data do, and the whole document; and where
the data take the other arm, or the arm is refused by a neighbour. -/
def armPlaceCases : List (Decls × Val × Data) :=
  let e : Data := dm []
  let v : Val := m [("a", rel 1 ["a"])]
  let one : Val := m [("a", int 1)]
  let ch : Val := .or [(0, v), (0, one)]
  let rooted : Val := .or [(0, m [("a", p ["x", "a"])]), (0, one)]
  let never : Val := .or [(0, m [("k", str "never"), ("a", p ["y"])]), (0, one)]
  let y : List (String × Val) := [("y", p ["x", "a"])]
  let spread : Val := m [("x", ms [("k", m [])] ch)]
  [([], atX (.or [(0, one), (0, v)]), e), ([], atX (.or [(1, v), (0, one)]), e), ([], atX (.or [(1, one), (0, v)]), e),
    ([], atX (.pref 1 v), e), ([], atX (.or [(0, .or [(0, v), (0, int 2)]), (0, int 3)]), e),
    ([], atX (hide ch), e), ([], atX (type ch), e), ([], atX (.ride (.sealed true) ch []), e), ([], atX (c .copy [ch]), e),
    ([], atX (.meet (m [("b", rel 1 ["a"])]) (.or [(0, m [("a", rel 1 ["b"])]), (0, one)])), e),
    ([], atX (.meet .mapKind ch), e), ([], atX (.meet (.must one "m") ch), e),
    ([], atX (lst [.or [(0, m [("a", .path [.key "x", .idx 0, .key "a"])]), (0, one)]]), e),
    ([("c", ch)], atX (.alias "c"), e), ([("c", rooted)], atX (.alias "c"), e), ([], atX (p ["y"]) [("y", rooted)], e),
    ([], spread, e), ([], m [("x", ms [] ch)], dm [("x", dm [("k", dm [])])]),
    ([], .or [(0, m [("x", p ["y"]), ("y", p ["x"])]), (0, m [("z", int 1)])], dm [("z", j 1)]),
    ([], atX ch, dm [("x", dm [("a", j 1)])]), ([], atX (.meet (m [("k", int 1)]) never) y, e),
    ([], atX (.meet (m [("k", p ["k"])]) never) (("k", .integer) :: y), dm [("k", j 1)])]

/-- A generator beneath its own place, and a `filter`'s condition that names
its own whole place, each in an arm or in a default (#1228). -/
def armGeneratorCases : List (Decls × Val × Data) :=
  let e : Data := dm []
  let made : Val := m [("v", int 1)]
  let z : Val := m [("z", int 1)]
  let t : Val := m [("t", m [("k", m [])])]
  let gen : Val := c .pack [p ["x", "t"], made]
  let low : Val := c .pack [rel 1 ["x", "t"], made]
  let f : Val := .filter (lst [int 1]) (rel 2 ["b"])
  let b (v : Val) : List (String × Val) := [("b", v)]
  [([], atX (.meet t (.or [(0, gen), (0, z)])), e), ([], atX (.meet t (.or [(1, gen), (0, z)])), e),
    ([], atX (.meet t (.or [(0, z), (1, gen)])), e), ([], atX (.meet t (.or [(0, gen), (0, c .pack [p ["x", "t"], z])])), e),
    ([], atX (.pref 1 (.meet t gen)), e), ([], m [("r", m [("x", .meet t (.or [(0, low), (0, z)]))])], e),
    ([], m [("k", .integer), ("x", .meet t (.or [(0, c .pack [.select (p ["k"]) [(int 2, p ["x", "t"])] (some z), made]), (0, z)]))],
      dm [("k", j 1)]),
    ([], atX (.or [(0, f), (0, int 5)]) (b (rel 1 ["x"])), e), ([], atX (.pref 1 f) (b (rel 1 ["x"])), e),
    ([], atX (.filter (lst [int 1]) (.or [(0, rel 2 ["b"]), (0, int 1)])) (b (rel 1 ["x"])), e),
    ([], atX (.filter (lst [int 1]) (.or [(0, rel 2 ["b"]), (0, int 1)])) (b (p ["x"])), e)]

/-- In a result a waiting `match` could take, or an arm of one, whatever the
data takes: a generator beneath its own place or that reads a member its
template gives, and a path back. -/
def resultArmCases : List (Decls × Val × Data) :=
  let one : Val := m [("a", int 1)]
  let made : Val := m [("v", int 1)]
  let t : Val := m [("t", m [("k", m [])])]
  let doc (v w : Val) (rest : List (String × Val) := []) : Val :=
    m ([("k", .integer), ("x", .select (p ["k"]) [(int 2, v)] (some w))] ++ rest)
  let y : List (String × Val) := [("y", p ["x", "a"])]
  let kd (n : ℤ) (h : IntegerLeaf n := by decide) : Data := dm [("k", j n h)]
  let docs : List Val := [doc (c .pack [one, p ["y"]]) one y,
    doc (c .each [lst [int 1], p ["y"]]) (lst [int 1]) [("y", .path [.key "x", .idx 0])],
    doc (.or [(0, m [("a", p ["x", "a"])]), (0, one)]) (m [("a", int 2)]),
    doc (m [("a", c .pack [p ["x", "a", "b"], made])]) one,
    m [("k", .integer), ("x", .meet t (.select (p ["k"]) [(int 2, c .pack [p ["x", "t"], made])] (some one)))]]
  docs.flatMap fun d => [([], d, kd 1), ([], d, kd 2)]

/-- A cycle that takes one arm of each of several choices, at one place or
at two, and in a template several members use. -/
def severalChoiceCases : List (Decls × Val × Data) :=
  let e : Data := dm []
  let one (k : String) : Val := m [(k, int 1)]
  let ab : Val := .or [(0, m [("a", rel 1 ["b"])]), (0, one "a")]
  let ba : Val := .or [(0, one "b"), (0, m [("b", rel 1 ["a"])])]
  let far (q : String) : Val := .meet (.or [(0, m [("a", p ["x", q, "b"])]), (0, one "c")]) (.or [(0, one "d"), (0, m [("b", rel 1 ["a"])])])
  [([], m [("x", orZ (m [("a", p ["y", "a"])])), ("y", orZ (m [("a", p ["x", "a"])]))], e),
    ([], atX (.or [(0, p ["y"]), (0, int 1)]) [("y", .or [(0, p ["x"]), (0, int 1)])], e), ([], atX (.meet ab ba), e),
    ([], m [("x", ms [("p", m [])] (far "p"))], e), ([], m [("x", ms [("p", m []), ("q", m [])] (far "q"))], e),
    ([("c", far "r")], m [("x", m [("p", .alias "c"), ("q", .alias "c"), ("r", .alias "c")])], e)]

/-- None: a cycle that would take both arms of one choice, or both results
of `match`es that choose alike; a path to a member no arm leads back from; a
recursion through a key; and a member another arm or a neighbour gives. -/
def noArmCycleCases : List (Decls × Val × Data) :=
  let e : Data := dm []
  let xa : Val := p ["x", "a"]
  let xb : Val := p ["x", "b"]
  let one : Val := m [("a", int 1)]
  let or1 (v : Val) : Val := .or [(0, v), (0, one)]
  let look (r o : Val) : Val := .select (p ["k"]) [(int 1, r)] (some o)
  [([], atX (.or [(0, m [("a", xb), ("b", int 1)]), (0, m [("a", int 1), ("b", xa)])]), e),
    ([], atX (.or [(0, m [("a", p ["x", "b", "c"]), ("b", int 1)]), (0, m [("a", int 1), ("b", xa)])]), e),
    ([], atX (or1 (m [("a", xb), ("b", int 1)])), e), ([], atX (or1 (m [("a", m [("b", xa)])])), e),
    ([], atX (or1 (m [("a", p ["y"])])) [("y", int 1)], e), ([], atX (or1 (m [("a", p ["y", "a"])])) [("y", .or [(0, m [("a", int 2)]), (0, one)])], e),
    ([], atX (or1 (m [("a", .integer), ("n", p ["x"])])), dm [("x", dm [("a", j 1)])]),
    ([], m [("k", .integer), ("x", m [("a", look xb (int 2)), ("b", look (int 3) xa)])], e),
    ([], m [("k", .integer), ("x", orZ (m [("a", look xb (int 2)), ("b", look (int 3) xa)]))], dm [("k", j 1)]),
    ([], atX (orZ (.meet (m [("t", int 1)]) (.select (p ["x", "t"]) [(int 1, m [("y", int 2)])] none))), e),
    ([], atX (.filter (lst [int 1]) (.or [(0, rel 2 ["b"]), (0, int 1)])) [("b", int 1)], e)]

/-- A path to a place where nothing stands names nothing, and no cycle
passes there: an arm whose path leads into the choice's own place, or
through another path to it, drops out; one where something stands is a
cycle, the data's where the data write it. A generator's source, and a
`filter`'s, is read whether anything stands there or not. -/
def nothingStandsCases : List (Decls × Val × Data) :=
  let e : Data := dm []
  let nil3 (v : Val) : Val := m [("n", .or [(0, v), (0, int 3)])]
  let na : Val := p ["n", "a"]
  let orZn (v : Val) (rest : List (String × Val) := []) : Val := m (("n", orZ v) :: rest)
  let three : Data := dm [("n", dm [("a", j 3)])]
  let made : Val := m [("v", int 1)]
  [([], nil3 na, e), ([], nil3 (p ["n", "a", "b"]), e), ([], nil3 (c .copy [na]), e), ([], nil3 (.meet na (int 3)), e),
    ([], m [("n", .or [(1, na), (0, int 3)])], e), ([], orZn (p ["m", "a"]) [("m", p ["n"])], e), ([], nil3 na, three),
    ([], orZn (.meet (m [("a", m [("k", int 1)])]) na), e), ([], orZn (.meet (m [("a", .integer)]) na), e),
    ([], orZn (.meet (p ["s"]) na) [("s", m [("a", m [("k", int 1)])])], e),
    ([], m [("n", .meet (m [("a", int 1)]) (.or [(0, na), (0, m [("b", int 1)])]))], e),
    ([], orZn (p ["m"]) [("m", m [("t", p ["n", "t"])])], e),
    ([], orZn (c .pack [na, made]), e), ([], orZn (.filter na .any), e), ([], orZn (c .pack [c .maybe [na], made]), e)]

/-- A member the data write closes the cycle a template holds, in an arm
too, which is the data's error. -/
def dataArmCases : List (Decls × Val × Data) :=
  let k : Data := dm [("x", dm [("m", dm [("k", dm [])])])]
  let made : Val := m [("v", int 1)]
  let own : Val := m [("m", tmpl (m [("a", rel 1 ["a"])]))]
  let pair : Val := m [("m", tmpl (m [("a", rel 1 ["b"]), ("b", c .copy [rel 1 ["a"]])]))]
  let gen : Val := m [("m", tmpl (.meet (m [("t", m [("k", m [])])]) (c .pack [p ["x", "m", "k", "t"], made])))]
  [own, pair, gen].flatMap fun v => [([], atX v, k), ([], atX (orZ v), k), ([], atX (orZ v), dm [])]

/-- Cycles the rounds lose the path of, which the search reads as the
document writes them: through a call over a `match` that waits, a result
written as a path, a pattern, a spread that is a path, in a wrapped map and
at a member a `match` gives, and a result of a `match` that reads its own
place. -/
def lostPathCases : List (Decls × Val × Data) :=
  let ka : String × Val := ("k", .integer)
  let made : Val := m [("v", int 1)]
  let one : Val := m [("a", int 1)]
  let toY : Val := m [("a", p ["y"])]
  let xa : Val := p ["x", "a"]
  let y : List (String × Val) := [("y", xa)]
  let sel (v w : Val) : Val := .select (p ["k"]) [(int 2, v)] (some w)
  let doc (v w : Val) (rest : List (String × Val) := []) : Val := m ([ka, ("x", sel v w)] ++ rest)
  let own (r d : Val) : Val := .select (p ["x", "k"]) [(int 2, r)] (some d)
  let k (n : ℤ) (h : IntegerLeaf n := by decide) : Data := dm [("k", j n h)]
  let xk : Data := dm [("x", dm [("k", j 1)])]
  let both (d : Val) : List (Decls × Val × Data) := [([], d, k 1), ([], d, k 2)]
  let q : List (String × Val) := [("w", m [("b", p ["y"])]), ("y", p ["x", "q", "b"])]
  let qb : Val := m [("q", m [("b", int 1)])]
  let spread : Val := doc (ms [("q", m [])] (p ["w"])) qb q
  let wrapped : Val :=
    m [("x", ms [("c", m [])] (p ["r", "w"])), ("z", p ["r", "x", "c", "b"]), ("w", m [("b", p ["r", "z"])])]
  let four : Val := m [("a", .select (int 1) [(p ["y"], int 4)] (some (int 1)))]
  both (doc (m [("a", c .upper [p ["y"]])]) (m [("a", str "b")]) y) ++
    both (doc (m [("a", c .pack [p ["y"], made])]) (m [("a", m [])]) y) ++
    [([], doc (m [("a", c .upper [.select (int 1) [(int 1, p ["y"])] (some (str "a"))])]) (m [("a", str "b")]) y, k 1),
      ([], doc (m [("a", c .upper [.select xa [(str "p", str "q")] (some (str "r"))])]) (m [("a", str "s")]), k 1),
      ([], doc (m [("a", c .pack [xa, made])]) (m [("a", m [])]), k 1), ([], doc (c .pack [p ["x"], made]) (m []), k 1)] ++
    both (doc (p ["w", "t"]) one (("w", m [("t", toY)]) :: y)) ++
    [([], m (("x", four) :: y), dm []), ([], m (("x", four) :: y), dm [("y", j 4)]),
      ([], atX (m [("a", .select (int 1) [(xa, int 3)] (some (int 4)))]), dm []),
      ([], m ([ka, ("x", .select (int 1) [(p ["y"], one)] (some (m [("a", int 2)])))] ++ y), k 1),
      ([], atX (.meet (m [ka]) (.select (int 1) [(p ["q"], m [("b", int 1)])] (some (m [("b", int 2)])))) [("q", p ["x", "k"])], xk)] ++
    both (doc four one y) ++
    [wrapped, .ride .deprecate wrapped [], .ride (.sealed true) wrapped [], hide wrapped].map (fun v => ([], m [("r", v)], dm [])) ++
    both spread ++ [([], spread, dm [("k", j 2), ("y", j 3)]), ([], spread, dm [("k", j 2), ("x", dm [("q", dm [("b", j 3)])])])] ++
    both (m ([ka, ("x", .meet (tmpl (p ["w"])) (sel (m [("q", m [])]) qb))] ++ q)) ++
    [([], atX (.meet (m [ka]) (own (m [("a", p ["x", "y"]), ("y", xa)]) one)), xk),
      ([], atX (.meet (m [ka, ("a", .integer)]) (own toY one)) y, xk),
      ([], .meet (m [ka, ("a", .integer), ("y", .integer)]) (sel (m [("a", p ["y"]), ("y", p ["a"])]) one), dm [("k", j 1), ("y", j 1)])] ++
    both (doc (.meet (m [("b", int 1)]) (.select (int 1) [(p ["x", "b"], m [("c", int 1)])] (some (m [("c", p ["y"])]))))
      (m [("c", int 3)]) [("y", p ["x", "c"])])

/-- A path that leads into its own place, in one arm of a choice, where the
other arm leads back up. It could lead ever further down, where nothing
stands, and closes no cycle, unless a generator reads it. -/
def furtherDownCases : List (Decls × Val × Data) :=
  let y : Val := p ["y"]
  let ya : Val := p ["y", "a"]
  let up : Val := m [("a", y)]
  let toZ : Val := m [("a", p ["z"])]
  let e : Data := dm []
  let on (v w : Val) (rest : List (String × Val) := []) : Val := m (("y", .or [(0, v), (0, w)]) :: rest)
  [([], on ya up, e), ([], on ya (m [("a", y), ("b", int 1)]), dm [("y", dm [("b", j 1)])]), ([], on up ya, e),
    ([], on ya (m [("a", int 1)]), dm [("y", dm [("a", j 1)])]), ([], on ya toZ [("z", y)], e),
    ([], on (p ["z", "a"]) toZ [("z", y)], e), ([], on (c .copy [ya]) up, e),
    ([], on (c .pack [ya, m [("v", int 1)]]) up, e), ([], on ya (m [("a", .or [(0, y), (0, int 1)])]), e),
    ([], m [("y", .or [(0, ya), (0, p ["y", "b"]), (0, m [("a", y), ("b", y)])])], e),
    ([], atX (m [("y", .or [(0, rel 1 ["y", "a"]), (0, m [("a", rel 2 ["y"])])])]), e),
    ([], m [("y", .or [(1, ya), (0, up)])], e)]

/-- A name whose body leads out of the place it's used at, in an operand and
in a call; two ways to one place; and cycles that only evaluation brings out:
through keys an `each` makes, a result it takes, and a copy's own reading. -/
def madeLaterCases : List (Decls × Val × Data) :=
  let toB : Decls := [("c", rel 1 ["b"])]
  let n : Val := .alias "c"
  let a : Val := rel 1 ["a"]
  let ab (v w : Val) : Val := atX (m [("a", v), ("b", w)])
  let or3 (v : Val) : Val := .or [(0, v), (0, int 3)]
  let plus (v : Val) : Val := c .plus [v, int 1]
  let two (l r : String) (rest : List (String × Val)) : Val :=
    atX (m [("k", p ["x", "up", "a"]), ("up", .or [(0, .meet (p [l]) (p [r])), (0, m [("b", int 1)])])]) rest
  let keys (v : Val) : Val := c .pack [c .each [lst [int 1], str "s"], v]
  let ring : Val := keys (m [("k", rel 1 ["j"]), ("j", rel 1 ["k"])])
  let t : Val := p ["x", "t"]
  let km : Val := m [("k", m [])]
  let from' (v : Val) : Val := c .pack [v, m [("v", int 1)]]
  let onT (v : Val) : Val := atX (.meet (m [("t", km)]) v)
  let takes (n : ℤ) (v w : Val) (h : IntegerLeaf n := by decide) : Val := .select (int n h) [(int 1, v)] (some w)
  let r : Val := type (m [("x", m [("t", rel 2 ["y"])]), ("y", int 1)])
  [(toB, ab (plus n) a), (toB, ab (c .upper [n]) a), (toB, ab (or3 (plus n)) a), (toB, ab (or3 (plus n)) (or3 a)),
    (("d", n) :: toB, ab (plus (.alias "d")) a), (toB, ab (bnd .min [n]) a),
    ([], two "z" "w" [("z", p ["q"]), ("w", p ["q"]), ("q", m [("a", p ["x", "k"])])]),
    ([], two "z" "z" [("z", m [("a", p ["x", "k"])])]), ([], two "z" "w" [("z", p ["q"]), ("w", p ["q"]), ("q", m [("a", int 1)])]),
    ([], atX (keys (m [("k", p ["x", "s", "j"]), ("j", int 1)]))), ([], atX ring), ([], atX (orZ ring)),
    ([], onT (takes 1 (from' t) km)), ([], onT (takes 1 (orZ (from' t)) km)), ([], onT (from' (takes 1 t km))),
    ([], onT (from' (takes 0 km t))),
    ([], atX (orZ (m [("a", c .pack [takes 1 (m [("k", int 1)]) km, p ["x", "b"]]), ("b", rel 1 ["a", "k"])]))),
    ([], m [("r", r), ("s", orZ (m [("u", p ["r", "x"]), ("y", p ["s", "u", "t"])]))])].map fun d =>
    (d.1, d.2, dm [])

/-- A result of a `match` that stands in an arm of a choice: one the data
can take, or that the schema takes, closes a cycle, and one it leaves out
closes none. -/
def armResultCases : List (Decls × Val × Data) :=
  let xb : Val := p ["x", "b"]
  let k : String × Val := ("k", .integer)
  let e : Data := dm []
  let sel (v w : Val) : Val := .select (int 1) [(int 1, v)] (some w)
  let left (v : Val) : Val := .select (p ["k"]) [(int 1, int 1)] (some v)
  let on (v : Val) (rest : List (String × Val) := []) : Val := atX (orZ (m [("a", v), ("b", p ["x", "a"])])) rest
  let y : List (String × Val) := [("y", p ["x", "a"])]
  let alone (v : Val) (rest : List (String × Val)) : Val := atX (orZ (m [("a", v)])) rest
  let kd (n : ℤ) (h : IntegerLeaf n := by decide) : Data := dm [("k", j n h)]
  [([], alone (sel (int 1) (p ["x", "a"])) [], e), ([], on (sel (int 1) xb), e), ([], on (sel xb (int 1)), e),
    ([], on (.or [(0, sel (int 1) xb), (0, int 5)]), e), ([], on (sel (int 1) (rel 1 ["b"])), e),
    ([], on (sel (rel 1 ["b"]) (int 1)), e), ([], alone (sel (p ["y"]) (int 1)) y, e),
    ([], on (.select (p ["mode"]) [(str "dev", xb)] (some (int 1))) [("mode", str "dev")], e)] ++
    [alone (left (p ["x", "a"])) [k], on (left xb) [k], on (left (rel 1 ["b"])) [k], alone (left (p ["y"])) (k :: y)].flatMap
      fun d => [([], d, e), ([], d, kd 1), ([], d, kd 2)]

/-- A path from one result of a waiting `match` to what another gives. No data
take both, so none is a cycle, but a generator's source is one whatever stands
there. -/
def otherResultCases : List (Decls × Val × Data) :=
  let xa : Val := p ["x", "a"]
  let z : Val := m [("z", int 1)]
  let sel (d : Val) : Val := .select (p ["k"]) [(int 2, m [("a", int 1)])] (some d)
  let on (v : Val) : Val := m [("k", .integer), ("x", p ["y"]), ("y", v)]
  let kd (n : ℤ) (h : IntegerLeaf n := by decide) : Data := dm [("k", j n h)]
  [on (sel xa), on (sel (c .plus [xa, int 1])), on (sel (.or [(0, xa), (0, int 4)])), on (.or [(0, sel xa), (0, z)]),
    m [("k", .integer), ("y", .or [(0, sel (c .pack [p ["y", "a"], m [("v", int 1)]])), (0, z)])]].flatMap fun d =>
      [([], d, dm []), ([], d, kd 2), ([], d, kd 3)]

/-- A result of a `match` that something else than the document's own maps leads
to or on from: an arm a tag settles, a call, a name, a path above, a default, a
template. One the `match` can't take closes no cycle, and one the data could
have it take does. Then a result it does take, in a choice at the cycle's own
place and in another result. -/
def ledResultCases : List (Decls × Val × Data) :=
  let y : Val := p ["y"]
  let a (v : Val) : Val := m [("a", v)]
  let one : Val := m [("v", int 1)]
  let never (v : Val) (w : Val := int 1) : Val := .select (int 1) [(int 1, w)] (some v)
  let left (v : Val) : Val := .select (p ["k"]) [(int 1, int 1)] (some v)
  let k : String × Val := ("k", .integer)
  let held : List (Decls × Val × List (String × Val)) :=
    [([], .meet (m [("s", int 1)]) (.or [(0, m [("s", int 1), ("a", y)]), (0, m [("s", int 2)])]), []),
      ([], c .copy [a y], []), ([], c .pref [a y], []), ([], .filter (a y) .any, []), ([], c .apply [int 1, a y], []),
      ([], c .maybe [a y], []), ([], c .pack [a (int 1), y], []), ([("c", a y)], .alias "c", []), ([], p ["w"], [("w", a y)]),
      ([], .meet (p ["w"]) (m [("b", int 1)]), [("w", a y)])]
  let reads (v r : Val) (rest : List (String × Val) := []) : List Val :=
    [atX v (("y", never r) :: rest), atX v (("y", left r) :: k :: rest)]
  let within (f : Val → Val) (r : Val) : List Val :=
    [atX (f (never y)) [("y", r)], atX (f (left y)) [("y", r), k]]
  let or5 : Val := .or [(0, p ["x", "a"]), (0, int 5)]
  let xaq : Val := p ["x", "a", "q"]
  let q (v : Val) : Val := m [("q", v)]
  held.flatMap (fun (ds, v, rest) =>
    [(ds, atX v (("y", never (p ["x", "a"])) :: rest), dm []), (ds, atX v (("y", left (p ["x", "a"])) :: k :: rest), dm [])]) ++
  (reads (a y) (p ["z", "a"]) [("z", p ["x"])] ++ reads (.or [(1, a y), (0, m [("z", int 1)])]) or5 ++ reads (.pref 1 (a y)) or5 ++
    within (fun v => .filter (a v) .any) (p ["x", "a"]) ++ within (fun v => c .pref [a v]) (p ["x", "a"]) ++
    within (fun v => ms [("a", .any)] (q v)) xaq ++ within (fun v => c .pack [a (int 1), q v]) xaq ++
    [atX (a y) [("z", p ["x"]), ("y", .select (p ["mode"]) [(str "dev", int 1)] (some (p ["z", "a"]))), ("mode", str "dev")],
      m [("a", c .copy [c .pack [p ["b"], one]]), ("b", never (p ["a", "q"]) (q (int 1)))],
      atX (c .copy [a (c .pack [p ["b"], one])]) [("b", never xaq (q (int 1)))],
      atX (.meet (p ["w"]) (tmpl y)) [("w", a .any), ("y", never (p ["x", "a"]) (q (int 1)))],
      atX (m [("a", .or [(0, .select (int 1) [(int 1, p ["x", "b"])] (some (int 1))), (0, int 5)]), ("b", p ["x", "a"])]),
      m [("a", .select (int 1) [(int 1, .select (int 1) [(int 1, p ["a"])] (some (int 1)))] (some (int 2)))]]).map
    fun v => ([], v, dm [])

/-- A generator, a `filter` or an `apply` whose source a path gives, where that
leads beneath the call's own place; two readers of one member, written in any
order; and an `apply` or a `match` that reads what it gives. -/
def sourceByPathCases : List (Decls × Val × Data) :=
  let xs (ks : List String) : Val := p ("x" :: ks)
  let y : Val := p ["y"]
  let ab : Val := xs ["a", "b"]
  let one (k : String) (v : Val := int 1) : Val := m [(k, v)]
  let by' (v : Val) (w : Val := ab) (rest : List (String × Val) := []) : Val := atX v (("y", w) :: rest)
  let keep : Val := .filter y .any
  let made : Val := c .pack [y, one "v"]
  let each : Val := c .each [y, one "v"]
  let l : Val := m [("p", .meet y (tmpl (one "m"))), ("q", int 1)]
  let r : Val := m [("p", one "a" (one "b")), ("q", xs ["p"])]
  let x (v w : Val) : String × Val := ("x", .or [(0, v), (0, w)])
  let yq : String × Val := ("y", xs ["q"])
  let z : String × Val := ("z", .meet y (tmpl (one "b" (p ["w"]))))
  let w : String × Val := ("w", p ["z", "a", "b"])
  let own (v : Val) (rest : List (String × Val) := []) : List Val := [m (("n", v) :: rest), m (("n", orZ v) :: rest)]
  ([by' each, by' made, by' (orZ each) (.path [.key "x", .idx 0, .key "v"]), by' (type made), by' (.meet made (one "a" (one "b"))),
    by' keep (xs ["a"]), by' keep (c .copy [xs ["a"]]), by' keep (p ["w"]) [("w", xs ["a"])], by' (orZ keep) (xs ["a"]),
    by' (.meet keep (one "b")) (xs ["a"]), by' (type keep) (xs ["a"]), by' (.pref 1 keep) (.or [(0, xs ["a"]), (0, int 5)]),
    by' (.meet (type y) (ms [("a", one "b" y)] (one "m"))), by' (.or [(0, c .pack [y, one "m"]), (0, one "a" (one "b" (p ["v"])))]) ab [("v", ab)],
    m [x l r, yq, z, w], m [z, w, yq, x l r], m [yq, x r l, w, z],
    m [("z", .select y [(int 1, one "b")] (some (int 2))), ("y", p ["z", "b"])]] ++
    own (c .apply [y, one "v"]) [("y", p ["n", "a"])] ++ own (c .apply [int 1, one "v" (p ["n", "v"])]) ++
    own (c .apply [int 1, .meet (one "a") (p ["n", "a"])])).map fun v => ([], v, dm [])

/-- A result of a `match` that leads beneath a call whose source reads that
`match`: in an arm, a default, or a copy, through a path, or in a template. -/
def resultSourceCases : List (Decls × Val × Data) :=
  let y : Val := p ["y"]
  let made (f : Fn) : Val := c f [y, m [("v", int 1)]]
  let keep : Val := .filter y .any
  let xa : Val := p ["x", "a"]
  let or5 (w : ℕ) (v : Val) : Val := .or [(w, v), (0, int 5)]
  let takes (v r : Val) (rest : List (String × Val) := []) : Val :=
    atX v (("y", .select (int 1) [(int 1, r)] (some (int 1))) :: rest)
  let waits (v r : Val) : List (Decls × Val × Data) :=
    [dm [], dm [("k", j 1)], dm [("k", j 2)]].map fun d =>
      ([], atX v [("k", .integer), ("y", .select (p ["k"]) [(int 1, int 1)] (some r))], d)
  waits (orZ (made .apply)) xa ++ waits (orZ (m [("p", made .pack)])) (p ["x", "p", "a"]) ++
    [takes (or5 1 (made .apply)) (or5 0 xa), takes (.pref 1 (made .apply)) (or5 0 xa), takes (c .copy [made .apply]) xa,
      takes (or5 1 keep) (or5 0 xa), takes (.pref 1 keep) (or5 0 xa), takes (or5 1 (made .each)) (or5 0 (.path [.key "x", .idx 0])),
      takes (.pref 1 (made .pack)) (or5 0 xa), takes (p ["w"]) xa [("w", keep)],
      takes (ms [("p", m [])] (made .each)) (.path [.key "x", .key "p", .idx 0])].map fun v => ([], v, dm [])

/-- An `each` over members that stand in arms which exclude each other: it
makes as many elements as stand together, and a path to one past those names
nothing. Then a place whose paths lead only further down it, and a template
and a condition that are a relative path. -/
def countedCases : List (Decls × Val × Data) :=
  let one (k : String) : Val := m [(k, int 1)]
  let or2 (v w : Val) : Val := .or [(0, v), (0, w)]
  let xs (ks : List String) : Val := p ("x" :: ks)
  let abc : Val := .meet (or2 (one "a") (one "b")) (one "c")
  let each (s : Val) (i : ℕ) : Val := orZ (c .each [s, m [("v", or2 (.path [.key "x", .idx i, .key "v"]) (int 3))]])
  let both : Val := .meet (xs ["a"]) (xs ["b"])
  let by' (v : Val) : Val := atX (p ["y"]) [("y", v), ("w", int 1)]
  let e : Data := dm []
  ([abc, .meet (or2 (one "a") (m [])) (one "c"), .meet (or2 (one "a") (one "b")) (.meet (or2 (one "d") (one "e")) (one "f")),
      or2 (m [("a", int 1), ("b", int 1)]) (one "c")].flatMap fun s => (List.range 4).map fun i => ([], atX (each s i), e)) ++
    [([], atX (each (p ["y"]) 1) [("y", abc)], dm [("x", dm [("z", j 1)])]),
      ([], atX (each (p ["y"]) 2) [("y", abc)], dm [("x", dm [("z", j 1)])]),
      ([], atX (or2 (m [("a", xs []), ("b", xs []), ("c", int 1)]) both), e),
      ([], atX (or2 (m [("a", one "c"), ("b", xs ["a"])]) both), dm [("x", dm [("b", dm [("c", j 1)])])]),
      ([], by' (c .each [lst [int 1], rel 2 ["w"]]), e), ([], by' (.filter (lst [int 1, int 2]) (rel 2 ["w"])), e)]

/-- A name whose body holds a choice. Each use of it chooses for itself: one
closes no cycle that would take both its arms, and two close one that takes an
arm at each, at one place or at two. Then one beside a `match` whose result
closes the cycle, inside the name or outside it. -/
def namedChoiceCases : List (Decls × Val × Data) :=
  let use (k : String) : Val := .alias k
  let one (k : String) : Val := m [(k, int 1)]
  let far (q : String) (ks : List String) : Val :=
    .or [(0, m [("a", p (["x", q] ++ ks ++ ["b"]))]), (0, m [("b", p (["x", "k"] ++ ks ++ ["a"]))]),
      (0, m [("a", int 1), ("b", int 1)])]
  let near : Val := .or [(0, m [("a", rel 1 ["b"]), ("b", int 1)]), (0, m [("a", int 1), ("b", rel 1 ["a"])])]
  let deep (v : Val) : Val := m [("p", ms [("m", m [])] v)]
  let at' (v : Val) : Val := atX (m [("k", v)])
  let two (v : Val) : Val := atX (m [("k", v), ("l", v)])
  let kl : Val := m [("k", int 1), ("l", int 1)]
  let spread (v : Val) : Val := atX (.meet v (ms [] (use "c")))
  let once : List Val := [at' (use "c"), at' (.meet (use "c") (one "r")),
    atX (m [("k", .meet (m [("r", p ["s"])]) (use "c"))]) [("s", int 1)], atX (c .pack [one "k", use "c"])]
  let twice : List Val := [at' (.meet (use "c") (use "c")), spread (m [("k", use "c")])]
  let apart : List Val := [two (use "c"), atX (c .pack [kl, use "c"]), spread (m [("k", m []), ("l", m [])])]
  let named (v : Val) (ss : List Val) : List (Decls × Val × Data) := ss.map fun s => ([("c", v)], s, dm [])
  let or2 (a b : Val) : Val := .or [(0, a), (0, b)]
  let ring (v : Val) : Val := atX v [("y", v), ("z", rel 1 ["x"])]
  let taken (v : Val) : Val := .select (int 1) [(int 1, v)] (some (int 1))
  let out : Val := or2 (rel 1 ["y"]) (int 1)
  named (far "k" []) (once ++ twice) ++ named (m [("p", far "k" ["p"])]) twice ++
    named (deep (far "k" ["p", "m"])) (once.drop 1 ++ twice.take 1) ++
    named near (once ++ twice ++ apart) ++ named (deep near) (once ++ twice ++ apart) ++
    named (far "l" []) apart ++ named (deep (far "l" ["p", "m"])) apart ++
    [([("c", far "l" []), ("d", use "c")], two (use "d"), dm []),
      ([("c", or2 (p ["y"]) (p ["z"]))], ring (c .upper [use "c"]), dm []),
      ([("c", or2 (rel 1 ["y"]) (rel 1 ["z"]))], ring (use "c"), dm [])] ++
    ([(or2 (taken (p ["y"])) (rel 1 ["q"]), use "c", p ["x"]), (out, use "c", taken (p ["x"])),
      (out, .pref 1 (use "c"), taken (p ["x"])), (out, .filter (lst [int 1, int 2]) (use "c"), taken (p ["x"])),
      (or2 (.select (int 1) [(int 2, int 1)] (some (rel 1 ["y"]))) (rel 1 ["q"]), c .upper [use "c"], p ["x"]),
      (m [("a", taken (p ["y"])), ("b", or2 (rel 2 ["q"]) (int 1))], or2 (use "c") (int 5), p ["x", "a"])].map
      fun (v, x, y) => ([("c", v)], atX x [("y", y), ("q", int 1)], dm [])) ++
    [([("c", or2 (.select (p ["k"]) [(int 2, int 1)] (some (rel 1 ["y"]))) (int 1))],
      atX (.pref 1 (use "c")) [("y", p ["x"]), ("k", .integer)], dm [])]

/-- A `match` in a generator's template, which is read where the template
lands: by the member it's handed, by a key, by a member beside it, or by what a
path names, a place the schema settles or one it leaves to the data. Most are in
a result that isn't taken yet, some in an arm, and `y` reads the member at which
the `match` takes the result that closes the cycle, or the one at which it
doesn't. Then a generator over a choice or over a `match` that waits, whose
members differ from arm to arm. -/
def templateChoiceCases : List (Decls × Val × Data) :=
  let one : Val := int 1
  let two : Val := int 2
  let or2 (v w : Val) : Val := .or [(0, v), (0, w)]
  let qr (v w : Val) : Val := m [("q", v), ("r", w)]
  let on (s : Val) (w : Val := one) (v : Val := p ["y"]) (d : Val := one) : Val := .select s [(w, v)] (some d)
  let b (v : Val) : Val := m [("b", v)]
  let cp (v : Val) : Val := c .copy [v]
  let pack (t : Val) (s : Val := qr one two) : Val := c .pack [s, t]
  let waits (v : Val) : Val := .select (p ["k"]) [(two, v)] (some (m [("z", one)]))
  let doc (v : Val) (w : String) (rest : List (String × Val)) (ks : List String := ["b"]) : Decls × Val × Data :=
    ([], m (("k", .integer) :: rest ++ [("x", v), ("y", c .maybe [p (["x", w] ++ ks)])]), dm [("k", j 2)])
  let two' (f : Val → Val) (v : Val) (rest : List (String × Val) := []) (ks : List String := ["b"]) : List (Decls × Val × Data) :=
    ["q", "r"].map fun w => doc (f v) w rest ks
  let both (v : Val) (rest : List (String × Val) := []) (ks : List String := ["b"]) : List (Decls × Val × Data) :=
    two' waits v rest ks ++ two' orZ v rest ks
  let h : Val := b (on .hole)
  let words : Val := lst [str "q", str "r"]
  let j' : List (String × Val) := [("j", .integer)]
  let of (v w : Val) : Val := .select (p ["j"]) [(one, v)] (some w)
  let el (f : Val → Val) (i : ℕ) : Decls × Val × Data :=
    ([], m [("k", .integer), ("x", f (c .each [lst [one, two], h])), ("y", c .maybe [.path [.key "x", .idx i, .key "b"]])], dm [("k", j 2)])
  both (pack h) ++ two' waits (pack (b (on .hole (str "q"))) words) ++ both (pack h (p ["s"])) [("s", qr one two)] ++
    both (pack h (p ["s"])) [("s", qr .integer two)] ++ two' waits (pack (pack (b (on (c .outer [one]))) (m [("u", one)]))) [] ["u", "b"] ++
    both (m [("q", c .apply [one, h]), ("r", c .apply [two, h])]) ++ [doc (waits (pack (b (on (k 1) (str "q"))))) "q" []] ++
    [one, two, .integer].map (fun w => doc (waits (pack (b (on (cp (p ["w"])))))) "q" [("w", w)]) ++
    [doc (waits (pack (m [("c", two), ("b", on (cp (rel 1 ["c"])))]))) "q" [],
      doc (waits (pack (b (on (cp (p ["s", "r"])))))) "q" [("s", qr one two)]] ++
    two' waits (pack (b (on .hole one (on (cp (p ["j"])))))) j' ++ two' waits (.meet (pack h) (m [("q", b one)])) ++
    two' waits (pack (b (on (c .upper [.hole]) (str "Q"))) words) ++ both (pack (or2 h (b two))) ++
    two' waits (pack (b (on .hole one (m [("v", p ["y"])]) (m [("v", one)])))) [] ["b", "v"] ++
    [el waits 0, el waits 1, el orZ 0, el orZ 1] ++
    [of (qr one two) (qr one two), of (qr one two) (qr two (int 3)), of (m [("q", one)]) (m [("r", two)])].map
      (fun s => doc (orZ (pack h s)) "r" j') ++
    [doc (orZ (pack h (of (qr two two) (qr (int 3) two)))) "q" j', doc (orZ (c .copy [pack h (of (qr one two) (qr one two))])) "r" j',
      doc (waits (pack h (or2 (qr one two) (qr one (int 3))))) "r" [], doc (orZ (pack h (or2 (qr one two) (qr one (int 3))))) "r" []]

/-- What a generator's template or a spread lands on. A generator makes a
member for each its source gives: none for one that is marked, that is
optional and gives nothing, that a `filter` drops or that names nothing. A
spread meets each that stands at its place, a hidden one too, but none that
names nothing. `t` is a template that reads itself, and with `u` the cycle
passes `y`, which reads the member the template would make. A list closes up
over a hidden element, so what stands after one is read at the place before
it, and no path leads to the hidden one. -/
def landedCases : List (Decls × Val × Data) :=
  let one : Val := int 1
  let two : Val := int 2
  let e : Val := m []
  let hid : Val := hide one
  let gone : Val := c .maybe [p ["q"]]
  let k (v : Val) : Val := m [("k", v)]
  let kl (v w : Val) : Val := m [("k", v), ("l", w)]
  let opt (v : Val) : Val := key "k" true v
  let t : Val := m [("a", rel 1 ["a"])]
  let u : Val := m [("a", p ["y"])]
  let pack (s : Val) (t : Val := t) : Val := c .pack [s, t]
  let each (s : Val) (t : Val := t) : Val := c .each [s, t]
  let sp (fs : List (String × Bool × Val)) (t : Val := t) : Val := .map fs (some t) false
  let ls (vs : List Val) (t : Val := u) : Val := .list vs (some t) false
  let waits (v : Val) : Val := .select (p ["i"]) [(two, v)] (some (m [("z", one)]))
  let doc (v : Val) (rest : List (String × Val) := []) : Decls × Val × Data := ([], atX v rest, dm [])
  let back (v : Val) (at' : List Seg) (rest : List (String × Val) := []) : Decls × Val × Data :=
    ([], atX v (("y", c .maybe [.path (.key "x" :: at' ++ [.key "a"])]) :: rest), dm [])
  let three (f : Val → Decls × Val × Data) (v : Val) : List (Decls × Val × Data) :=
    [f v, f (orZ v), (let (ds, s, _) := f (waits v); (ds, .meet s (m [("i", .integer)]), dm [("i", j 2)]))]
  let two' (f : Val → Decls × Val × Data) (v : Val) : List (Decls × Val × Data) := [f v, f (orZ v)]
  let none : List Val := [k hid, k (type one), k (.meet one (hide .any)), k (.select one [(one, hid)] (some two)), opt .integer, opt e,
    opt hid, .filter (k one) two, .meet (k one) (k (hide .integer)), gone]
  let some' : List Val := [opt one, opt (k one), kl hid one, .meet (opt .integer) (opt one), hide (k hid), c .copy [k hid],
    .filter (kl one two) two, .or [(0, k hid), (0, k one)]]
  none.flatMap (three fun v => doc (pack v)) ++ some'.flatMap (three fun v => doc (pack v)) ++
    [k hid, opt .integer, kl hid one].flatMap (three fun v => doc (each v)) ++
    [([("c", k hid)], atX (pack (.alias "c")), dm []), doc (pack (p ["s"])) [("s", k hid)], doc (pack (p ["s"])) [("s", kl hid one)],
      doc (pack (k (p ["s"]))) [("s", hid)], doc (pack (opt (p ["s"]))) [("s", one)], doc (pack (lst [str "k", hide (str "l")])),
      ([], atX (pack (p ["s"])) [("s", opt .integer)], dm [("s", dm [("k", j 1)])]),
      ([], atX (pack (.filter (k (p ["j"])) one)) [("j", .integer)], dm [("j", j 1)]),
      ([], atX (pack (.filter (k (p ["j"])) one)) [("j", .integer)], dm [("j", j 2)])] ++
    (three (fun v => back v [.key "k"]) (pack (k hid) u)) ++ (three (fun v => back v [.key "l"]) (pack (kl hid one) u)) ++
    (three (fun v => back v [.idx 0]) (each (lst [hid, one]) u)) ++ (three (fun v => back v [.idx 1]) (each (lst [hid, one]) u)) ++
    (three (fun v => back v [.idx 0]) (each (lst [gone, one]) u)) ++ (three (fun v => back v [.idx 0]) (each (lst [one]) (hide u))) ++
    (three (fun v => back v [.key "k"]) (pack (k one) (hide u))) ++
    [sp [("k", false, hide e)], sp [("k", true, e)]].flatMap (three doc) ++
    (two' (fun v => back v [.key "k"]) (sp [("k", false, gone)] u)) ++
    (three (fun v => back v [.key "k"]) (.meet (.filter (k one) two) (sp [] u))) ++
    [ls [hide e, e], lst [hid, u], lst [hide u, one]].flatMap
      (fun v => [0, 1].flatMap fun i => three (fun v => back v [.idx i]) v) ++
    ([0, 1].flatMap fun i => two' (fun v => back v [.idx i]) (ls [gone, e])) ++ three doc (lst [hide t, one]) ++ (three (fun v => back v []) (c .apply [gone, u])) ++ (three (fun v => back v []) (c .apply [one, u])) ++
    (two' (fun v => back v []) (.select gone [(one, u)] (some two))) ++
    [back (c .apply [p ["g"], u]) [] [("g", gone)], back (orZ (c .apply [p ["g"], u])) [] [("g", gone)]]

/-- What a choice, a call or a term beside a member leaves out of a
generator's source or a spread's reach, read as `landedCases` reads it: a
choice that collapses into a marked arm, a mark a call hands on, a spread
whose every arm is marked, a `nil`, and a `filter` over what a path leads to.
A check leaves out nothing, so a template lands on an optional one. What
follows an element that only could leave its list stands where evaluation
puts it. What follows one that does closes up in a result of a waiting
`match` too. -/
def leftOutCases : List (Decls × Val × Data) :=
  let one : Val := int 1
  let two : Val := int 2
  let e : Val := m []
  let hid : Val := hide one
  let nl : Val := .void
  let gone : Val := c .maybe [p ["q"]]
  let k (v : Val) : Val := m [("k", v)]
  let u : Val := m [("a", p ["y"])]
  let or2 (a b : Val) : Val := .or [(0, a), (0, b)]
  let pack (s : Val) : Val := c .pack [s, u]
  let sp (fs : List (String × Bool × Val)) (t : Val := u) : Val := .map fs (some t) false
  let ls (vs : List Val) : Val := .list vs (some u) false
  let waits (v : Val) : Val := .select (p ["i"]) [(two, v)] (some (m [("z", one)]))
  let back (at' : List Seg) (v : Val) (rest : List (String × Val) := []) : Decls × Val × Data :=
    ([], atX v (("y", c .maybe [.path (.key "x" :: at' ++ [.key "a"])]) :: rest), dm [])
  let three (f : Val → Decls × Val × Data) (v : Val) : List (Decls × Val × Data) :=
    [f v, f (orZ v), (let (ds, s, _) := f (waits v); (ds, .meet s (m [("i", .integer)]), dm [("i", j 2)]))]
  let two' (f : Val → Decls × Val × Data) (v : Val) : List (Decls × Val × Data) := [f v, f (orZ v)]
  let atK := back [.key "k"]
  let atI (i : ℕ) := back [.idx i]
  let result (i : ℕ) (n : Data) : Decls × Val × Data :=
    let (ds, s, _) := atI i (orZ (c .each [.select (p ["i"]) [(two, lst [hid, two])] (some (lst [])), u]))
    (ds, .meet s (m [("i", .integer)]), dm [("i", n)])
  [k (or2 hid nl), k (or2 (type one) nl), k (c .move [hide .integer]), k (c .pref [hide .integer]), k (c .maybe [hid]),
      sp [("k", false, e)] (or2 (hide .any) (hide .integer))].flatMap (fun s => three atK (pack s)) ++
    ["k", "l"].flatMap (fun s => two' (fun v => back [.key s] v [("s", m [("k", one), ("l", two)])]) (pack (.filter (p ["s"]) two))) ++
    ["k", "l"].flatMap (fun s => two' (back [.key s]) (sp [("k", false, nl), ("l", false, e)])) ++
    [sp [("k", false, .meet gone .any), ("l", false, e)], sp [("k", true, .len two), ("l", false, e)],
      sp [("k", true, .must (k one) "m"), ("l", false, e)], .meet (k (hide (.when .any (k one) none))) (sp [])].flatMap (two' atK) ++
    ([ls [nl, e], ls [gone, e], lst [c .maybe [hid], u], lst [.select one [(one, hid)] (some two), u],
      lst [.select one [(one, two)] (some hid), u]].flatMap fun v => [0, 1].flatMap fun i => two' (atI i) v) ++
    [result 0 (j 2), result 0 (j 1), result 1 (j 2)]

/-- A generator's source that a `filter` gives, whose condition reads beneath
the generator's place, by a path from the top or from the member it tries,
through a neighbour, and behind a path or a name; in an arm, a default and a
result of a waiting `match`; and the subject of a `match` there that a
`maybe()` forgives. Ruling 141 makes each a cycle. A condition that reads
beside the place closes none. -/
def sourceConditionCases : List (Decls × Val × Data) :=
  let one : Val := int 1
  let made : Val := m [("v", one)]
  let k : Val := m [("k", one)]
  let xb : Val := p ["x", "b"]
  let each (s : Val) : Val := c .each [s, one]
  let pack (s : Val) : Val := c .pack [s, made]
  let near : Val := each (.filter (lst [one]) (rel 1 ["b"]))
  let forgiven : Val := each (.select (c .maybe [xb]) [(one, lst [one])] (some (lst [one])))
  let waits (v : Val) (n : Data) : Decls × Val × Data :=
    ([], atX (.select (p ["j"]) [(int 2, v)] (some (m [("z", one)]))) [("j", .integer)], dm [("j", n)])
  let doc (v : Val) (rest : List (String × Val) := []) : Decls × Val × Data := ([], atX v rest, dm [])
  let byY : Val := pack (.filter k (p ["y"]))
  let y : List (String × Val) := [("y", p ["x", "k"])]
  [doc (each (.filter (lst [one]) xb)), doc near, doc (orZ near), doc (.pref 1 near), waits near (j 1), waits near (j 2),
    doc (pack (.filter k (rel 1 ["b"]))), doc byY y, doc (orZ byY) y, doc (m [("m", near), ("b", one)]),
    doc (m [("m", each (.filter (lst [one]) (rel 2 ["b"]))), ("b", one)]),
    doc (each (p ["s"])) [("s", .filter (lst [one]) xb)], ([("c", .filter (lst [one]) xb)], atX (each (.alias "c")), dm []),
    doc (pack (p ["s"])) [("s", .filter k (p ["x", "k", "v"]))], doc forgiven, waits forgiven (j 1),
    doc (each (.filter (lst [one]) (p ["w", "b"]))) [("w", m [("b", one)])],
    doc (pack (p ["s"])) [("s", .filter k (p ["w"])), ("w", one)]]

/-- A generator's template that reads the member it makes, or another it
makes, whole or a member it doesn't write otherwise: bare, forgiven, copied,
and in an arm; on its own, in an arm, and in a result of a waiting `match`.
One that reads a member its template writes beside closes no cycle. -/
def ownMemberCases : List (Decls × Val × Data) :=
  let one : Val := int 1
  let k : Val := m [("k", one)]
  let kl : Val := m [("k", one), ("l", one)]
  let xk : Val := p ["x", "k"]
  let pack (s t : Val) : Val := c .pack [s, t]
  let each (t : Val) : Val := c .each [lst [one], t]
  let reads (at' : List Seg) (n : String) : Val := m [("v", .path (.key "x" :: at' ++ [.key n])), ("w", one)]
  let waits (v : Val) (n : Data) : Decls × Val × Data :=
    ([], atX (.select (p ["j"]) [(int 2, v)] (some (m [("z", one)]))) [("j", .integer)], dm [("j", n)])
  let doc (v : Val) : Decls × Val × Data := ([], atX v, dm [])
  [pack k xk, each (.path [.key "x", .idx 0]), pack kl (p ["x", "l"]), pack k (c .maybe [xk]), pack k (c .copy [xk]),
      pack k (.or [(0, xk), (0, one)]), pack k (rel 1 ["k"]), pack k (reads [.key "k"] "v"), pack kl (reads [.key "l"] "v"),
      pack k (reads [.key "k"] "w"), each (reads [.idx 0] "w"), pack kl (reads [.key "l"] "w"), orZ (pack k xk),
      orZ (pack k (reads [.key "k"] "v")), orZ (pack k (reads [.key "k"] "w"))].map doc ++
    [waits (pack k xk) (j 1), waits (pack k xk) (j 2), waits (pack k (reads [.key "k"] "w")) (j 2)]

/-- The forms the reference and the changelog write out, where no list above
has them: a template that reads its own member, through a `maybe()` and an
operation too, with no member to land on but the data's; a copy of what
stands beneath it; a pattern; a `match` that takes the member it's handed;
a name that holds a choice, used once and twice; and an arm that reads
beneath the choice's own place. -/
def writtenOutCases : List (Decls × Val × Data) :=
  let one : Val := int 1
  let a : Val := rel 1 ["a"]
  let y : Val := p ["y"]
  let xa : Val := p ["x", "a"]
  let k : Val := m [("k", one)]
  let lands (v : Val) : Val := atX (ms [("k", m [])] (m [("a", v)]))
  let handed : Val := c .pack [m [("q", one), ("r", int 2)], m [("b", .select .hole [(one, y)] (some one))]]
  let use : Val := .alias "c"
  let ways : Decls := [("c", .or [(0, m [("a", rel 1 ["b"]), ("b", one)]), (0, m [("a", one), ("b", a)])])]
  [lands (.or [(0, c .maybe [a]), (0, int 3)]), lands (c .plus [a, one]), lands a, atX (ms [] (m [("a", a)])),
      m [("a", .meet (m [("t", k)]) (c .copy [p ["a", "t"]]))],
      atX (.select one [(y, m [("a", one)])] (some (m [("a", int 2)]))) [("y", xa)],
      atX (orZ handed) [("y", c .maybe [p ["x", "q", "b"]])], atX (orZ handed) [("y", c .maybe [p ["x", "r", "b"]])],
      atX handed [("y", p ["x", "q", "b"])], atX handed [("y", p ["x", "r", "b"])],
      m [("n", .or [(0, .meet (m [("a", k)]) (p ["n", "a"])), (0, int 3)])],
      atX (.or [(0, m [("a", xa)]), (0, m [("a", one)])])].map (fun v => ([], v, dm [])) ++
    [([], atX (ms [] (m [("a", a)])), dm [("x", dm [("k", dm [])])]), (ways, atX use, dm []), (ways, atX (.meet use use), dm [])]

/-- A generator's source, or a map beside a spread, through a path that steps
off the top, which names nothing, or out of a name's body, which reads from
where the name is used. -/
def stepsOutCases : List (Decls × Val × Data) :=
  let one : Val := int 1
  let t : Val := m [("a", rel 1 ["a"])]
  let k : Val := m [("k", one)]
  let ks : Val := m [("k", m [])]
  let hidden (v : Val) : Val := m [("k", .ride .hide v [])]
  let made (up : Nat) : Val := c .pack [rel up ["q"], t]
  let spread (up : Nat) : Val := .meet (ms [] t) (rel up ["q"])
  let use : Val := .alias "c"
  let named (body x q : Val) : Decls × Val × Data := ([("c", body)], atX x [("q", q)], dm [])
  [([], atX (orZ (made 2)) [("q", k)], dm []), ([], atX (orZ (spread 2)) [("q", ks)], dm []),
    named (made 1) use k, named (made 1) (orZ use) k, named (made 1) use (hidden one), named (m [("b", made 2)]) (orZ use) k,
    named (spread 1) use (hidden (m [])), named (spread 1) (orZ use) ks]

/-- The rows of a cycle in an arm, with their header. -/
def armCycleRows : IO Unit := do
  IO.println "# A cycle that one arm of a choice closes is the schema's error, whatever the"
  IO.println "# data take (ruling 139): each form on its own and in an arm; where the arm can"
  IO.println "# stand; a generator beneath its own place (#1228), in an arm, a default and a"
  IO.println "# result of a waiting `match`; an arm of each of several choices; a cycle that"
  IO.println "# would take both arms of one, which is none; a path to a place where nothing"
  IO.println "# stands, which names nothing; and a member only the data write. Then cycles"
  IO.println "# the rounds lose the path of: through a call over a `match` that waits (#1203),"
  IO.println "# a result written as a path (#1206), a pattern (#1269), a spread that is a path"
  IO.println "# (#1272, #1273), and a `match` that reads its own place (#1183). Then a path"
  IO.println "# that leads ever further down its own place, a name read in an operand, keys"
  IO.println "# that evaluation makes, a result of a `match` in an arm, a path from one"
  IO.println "# result to what another gives, a result that an arm, a call, a name, a path"
  IO.println "# above or a template leads to, and a call whose source leads beneath the"
  IO.println "# call's own place through a path or a result. Then an `each` over members that"
  IO.println "# exclude each other, which makes as many elements as stand together, a"
  IO.println "# relative path as a template or a condition, and names whose body holds a"
  IO.println "# choice, which each use of one makes for itself, beside a `match` too. Then"
  IO.println "# a `match` in a generator's template, which is read where the template lands."
  IO.println "# Then the members a generator's template or a spread lands on: none that is"
  IO.println "# absent, nor for a generator one that is hidden, that is optional and gives"
  IO.println "# nothing, or that a `filter` drops. Last a condition in a generator's source"
  IO.println "# that reads beneath the generator's place (ruling 141), a template that reads"
  IO.println "# the member it makes, the forms the reference and the changelog write out, and"
  IO.println "# a source whose path steps off the top or out of a name's body."
  pathRows "ac" (armFormCases ++ armPlaceCases ++ armGeneratorCases ++ resultArmCases ++ severalChoiceCases ++
    noArmCycleCases ++ nothingStandsCases ++ dataArmCases ++ lostPathCases ++ furtherDownCases ++ madeLaterCases ++
    armResultCases ++ otherResultCases ++ ledResultCases ++ sourceByPathCases ++ resultSourceCases ++ countedCases ++
    namedChoiceCases ++ templateChoiceCases ++ landedCases ++ leftOutCases ++
    sourceConditionCases ++ ownMemberCases ++ writtenOutCases ++ stepsOutCases)

/-- What those that close no cycle write. -/
def armCycleGenRows : IO Unit := do
  let xa : Val := p ["x", "a"]
  let na : Val := p ["n", "a"]
  let or3 (v : Val) : Val := m [("n", .or [(0, v), (0, int 3)])]
  let on (bc : List String) : Val := .or [(0, m [("a", p bc), ("b", int 1)]), (0, m [("a", int 1), ("b", xa)])]
  IO.println "# What a document writes whose cycle would take both arms of a choice, or lead"
  IO.println "# through a place where nothing stands (ruling 139): rows ac0 on."
  writeRows "ac" [([], atX (on ["x", "b"])), ([], atX (on ["x", "b", "c"])), ([], or3 na), ([], or3 (p ["n", "a", "b"])),
    ([], or3 (c .copy [na])), ([], or3 (.meet na (int 3))), ([], m [("n", orZ (p ["m", "a"])), ("m", p ["n"])]),
    ([], atX (.filter (lst [int 1]) (.or [(0, rel 2 ["b"]), (0, int 1)])) [("b", int 1)])]
