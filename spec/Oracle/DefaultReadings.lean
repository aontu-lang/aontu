import Oracle.Gen

/-! The oracle's cases for a default that holds another default, a call or a check that waits, a call over a
path that leads back to the default itself, or a name that refers to itself. -/

open Aontu
open Case

/-- `v` as a lone default, and as the starred arm of a choice. -/
def lone (v : Val) : Val := .pref 1 v

def starred (v w : Val) : Val := .or [(1, v), (0, w)]

/-- `v + 0`. -/
def plus0 (v : Val) : Val := c .plus [v, int 0]

/-- A default in a default, or in an arm, judges the paths written in it
where it stands: `v: .k + 0` names the `k` beside it, however deep the
defaults around it are. One that names nothing there is still the schema's
error. -/
def nestedDefaultCases : List (Decls × Val × Data) :=
  let one : Val := int 1
  let own (rest : List (String × Val)) : Val :=
    m ([("k", .integer), ("v", plus0 (rel 1 ["k"]))] ++ rest)
  let lost : Val := m [("k", .integer), ("v", plus0 (rel 1 ["z"]))]
  let q : String × Val := ("q", .integer)
  let on (a : Val) : Val := m [("j", plus0 (p ["q"])), ("a", a)]
  let doc (v : Val) : Val := m [q, ("x", v)]
  let q1 : String × Data := ("q", j 1)
  let kv (n : Data) : Data := dm [("k", j 1), ("v", n)]
  let e : Data := dm []
  let bare : Data := dm [q1]
  let full : Data := dm [q1, ("x", dm [("j", j 1), ("a", kv (j 1))])]
  let part : Data := dm [q1, ("x", dm [("a", dm [("k", j 1)])])]
  let bad : Data := dm [q1, ("x", dm [("a", kv (j 2))])]
  let two : Val := m [("x", lone (own [("a", lone (own [("a", one)]))]))]
  let z : Val := m [("z", one)]
  [([], two, e), ([], two, dm [("x", dm [("k", j 1), ("v", j 1), ("a", dm [("k", j 1), ("v", j 1), ("a", j 1)])])]),
    ([], two, dm [("x", dm [("k", j 1)])]), ([], two, dm [("x", dm [("k", j 1), ("a", kv (j 2))])]),
    ([], doc (lone (on (lone (own [])))), bare), ([], doc (lone (on (lone (own [])))), full),
    ([], doc (lone (on (lone (own [])))), part), ([], doc (lone (on (lone (own [])))), bad),
    ([], doc (lone (on (lone (own [])))), e),
    ([], doc (lone (on (lone (lone (own []))))), bare), ([], doc (lone (on (lone (lone (own []))))), full),
    ([], doc (lone (on (lone (lone (own []))))), part), ([], doc (lone (on (lone (lone (own []))))), bad),
    ([], doc (.or [(0, on (lone (own []))), (0, one)]), bare), ([], doc (.or [(0, on (lone (own []))), (0, one)]), full),
    ([], doc (.or [(0, on (lone (own []))), (0, one)]), bad),
    ([], doc (starred (on (lone (own []))) z), bare), ([], doc (starred (on (lone (own []))) z), full),
    ([], doc (starred (on (lone (own []))) z), bad),
    ([], doc (lone (on (lone lost))), bare), ([], doc (lone (on (lone lost))), full),
    ([], doc (starred (on (lone lost)) z), bare)]

/-- A starred arm has no parent type to fall back on, so data its value
refuses leave the arms beside it, whether the value was written or a call or
a check gave it. -/
def starredWaitsCases : List (Decls × Val × Data) :=
  let r (v : Val) : Val := m [("r", v)]
  let z : Val := m [("z", int 1)]
  let qk : Val := p ["q", "k"]
  let look (s a b : Val) : Val := .select s [(int 1, a)] (some b)
  let mk : Val := look qk (r (int 1)) (r (int 2))
  let own (s pat : Val) : Val := .meet (m [("x", .integer)]) (.select s [(pat, r (int 1))] (some (r (int 2))))
  let doc (v : Val) : Val := m [("q", m [("k", .integer)]), ("v", v)]
  let d (k : Data) (v : List (String × Data)) : Data := dm [("q", dm [("k", k)]), ("v", dm v)]
  let r1 : List (String × Data) := [("r", j 1)]
  let r2 : List (String × Data) := [("r", j 2)]
  let xr (x : Data) (n : Data) : Data := dm [("v", dm [("x", x), ("r", n)])]
  let vx : Val := p ["v", "x"]
  let a : Val := m [("v", starred (own vx (int 1)) z)]
  let b : Val := m [("v", starred (own (m [("p", vx)]) (m [("p", int 1)])) z)]
  let low (v : Val) : Val := bnd .min [v]
  [([], doc (starred mk z), d (j 1) r2), ([], doc (starred mk z), d (j 1) r1), ([], doc (starred mk z), d (j 2) r1),
    ([], doc (starred mk z), d (j 1) []), ([], doc (starred mk z), dm [("v", dm r2)]),
    ([], doc (starred (look (int 1) (r (int 1)) (r (int 2))) z), d (j 1) r2),
    ([], doc (starred (r (look qk (int 1) (int 2))) z), d (j 1) r2),
    ([], doc (starred (r (look qk (int 1) (int 2))) z), d (j 1) r1),
    ([], doc (starred (r (look (int 1) (int 1) (int 2))) z), d (j 1) r2),
    ([], doc (starred (.meet (r .integer) mk) z), d (j 1) r2), ([], doc (starred (.meet (r .integer) mk) z), d (j 1) r1),
    ([], doc (starred (c .copy [mk]) z), d (j 1) r2), ([], doc (starred (r (plus0 (look qk (int 1) (int 2)))) z), d (j 1) r2),
    ([], doc (.or [(2, mk), (1, z)]), d (j 1) r2), ([], doc (.or [(1, starred mk z), (0, m [("y", int 1)])]), d (j 1) r2),
    ([], doc (.meet (starred mk z) (r .integer)), d (j 1) r2), ([], doc (.meet (r .integer) (starred mk z)), d (j 1) r2),
    ([], doc (.meet (lone mk) (starred z (r (int 2)))), d (j 1) []),
    ([], a, xr (j 1) (j 2)), ([], a, xr (j 1) (j 1)), ([], a, xr (j 2) (j 1)),
    ([], b, xr (j 1) (j 2)), ([], b, xr (j 1) (j 1)), ([], b, xr (j 2) (j 1)),
    ([], doc (starred (r (low qk)) z), d (j 5) r2), ([], doc (starred (r (low qk)) z), d (j 1) r2),
    ([], doc (starred (r (.meet .integer (low qk))) z), d (j 5) r2),
    ([], doc (starred (r (bnd .neq [qk])) z), d (j 1) r1), ([], doc (starred (r (bnd .neq [qk])) z), d (j 1) r2),
    ([], doc (starred (r (.nof (int 1) [qk, int 9])) z), d (j 5) r2),
    ([], doc (starred (r (.nof (int 1) [qk, int 9])) z), d (j 1) r1)]

/-- A default over a call whose path leads back to the default, straight or
by way of a neighbour, is a cycle, as one over the path itself is. -/
def defaultLeadsBackCases : List (Decls × Val × Data) :=
  let straight (f : Val → Val) : Val := m [("a", lone (f (rel 1 ["a"])))]
  let around (f : Val → Val) : Val := m [("a", lone (f (rel 1 ["b"]))), ("b", rel 1 ["a"])]
  let e : Data := dm []
  let a1 : Data := dm [("a", j 1)]
  let low (v : Val) : Val := bnd .min [v]
  [([], straight fun x => c .maybe [x], e), ([], straight fun x => c .copy [x], e),
    ([], straight fun x => c .pref [x], e), ([], straight plus0, e), ([], straight plus0, a1),
    ([], straight low, e), ([], straight low, a1),
    ([], around fun x => c .maybe [x], e)]

/-- A default over a path to another default reads what that one holds, link
after link, and data at one link reach the ones before it. -/
def defaultLinksCases : List (Decls × Val × Data) :=
  let key (i : ℕ) : String := "k" ++ toString i
  let links (n : ℕ) (link : Val → Val) (last : Val) : Val :=
    m ((List.range n).map (fun i => (key i, link (rel 1 [key (i + 1)]))) ++ [(key n, last)])
  let y (n : Data) : Data := dm [("y", n)]
  let ymap (x : Val) : Val := .meet (.map [("y", true, int 1)] none false) (starred x (m [("y", int 1)]))
  let kind (x : Val) : Val := .meet .integer (starred x .integer)
  let e : Data := dm []
  let maps : Val := links 3 ymap (m [("y", int 1)])
  let low (x : Val) : Val := .meet .integer (lone x)
  [([], maps, e), ([], maps, dm [("k0", y (j 2))]), ([], maps, dm [("k2", y (j 1))]), ([], maps, dm [("k2", dm [])]),
    ([], links 3 kind (int 1), e), ([], links 3 kind (int 1), dm [("k0", j 2)]), ([], links 3 kind .integer, e),
    ([], links 3 kind .integer, dm [("k3", j 1)]), ([], links 3 kind .integer, dm [("k2", j 1)]),
    ([], links 3 low (int 1), e), ([], links 3 low (int 1), dm [("k2", j 2)]), ([], links 3 low .integer, dm [("k3", j 1)])]

/-- A default whose path a sum beside it supplies waits as long as the sum
does, and one that dies once its path is read leaves its neighbours whole. -/
def defaultBesideSumCases : List (Decls × Val × Data) :=
  let bk : Val := m [("b", rel 1 ["k"])]
  let sum : Val := m [("k", c .plus [p ["z"], int 1])]
  let z : String × Val := ("z", starred (int 3) .integer)
  let w : String × Val := ("w", m [("y", sum)])
  let c1 : Val := m [("c", int 1)]
  let b1 (rest : List (String × Val)) : Val := m ([("b", c .plus [rel 1 ["k"], int 1])] ++ rest)
  let ks : Val := starred (m [("k", int 2)]) (m [("k", .integer)])
  let b4 : Val := m [("b", int 4)]
  let e : Data := dm []
  let k2 : Data := dm [("x", dm [("k", j 2)])]
  [([], m [("x", .meet (lone bk) sum), z], e), ([], m [("x", .meet (starred bk c1) sum), z], e),
    ([], m [("x", .meet (lone bk) (p ["w", "y"])), w, z], e), ([], m [("x", .meet (starred bk c1) (p ["w", "y"])), w, z], e),
    ([], m [("x", .meet (lone bk) sum), z], dm [("z", j 4), ("x", dm [("k", j 5)])]),
    ([], m [("x", .meet (.meet (starred (b1 []) c1) ks) b4)], k2),
    ([], m [("x", .meet (.meet (starred (b1 []) .mapKind) ks) b4)], k2),
    ([], m [("x", .meet (.meet (starred (b1 [("k", .integer)]) c1) b4) ks)], k2),
    ([], m [("x", .meet (starred (b1 [("k", .integer)]) c1) (.meet ks b4))], k2)]

/-- A copy of `b` reads its `.k` where the copy stands, and there no arm of
it holds: the arm over it falls, and the default around it takes the other. -/
def failsInPlaceCases : List (Decls × Val × Data) :=
  let k (n : Data) : String × Data := ("k", n)
  let is (n : Val) : ℕ × Val := (0, .meet (rel 1 ["k"]) n)
  let doc (w : Val) : Val :=
    m [("k", .integer), ("b", .or [is (int 1), is (int 2)]), ("x", m [("k", int 3), ("p", w)])]
  let five : Val := starred (p ["b"]) (int 5)
  let x (d : List (String × Data)) : Data := dm [k (j 1), ("x", dm d)]
  let ds : List Data := [dm [k (j 1)], x [k (j 3)], x [("p", j 5)], x [("p", j 1)]]
  [doc (lone five), doc (.meet (lone five) .integer)].flatMap fun v => ds.map fun d => ([], v, d)

/-- In a check, a starred arm is judged though the data hold no value for an
optional member of the map beside it. -/
def starredInCheckCases : List (Decls × Val × Data) :=
  let yk : Val := m [("y", .integer)]
  let z1 : Val := m [("z", int 1)]
  let ch : Val := starred (m [("y", int 1)]) z1
  let doc (q c : Val) : Val :=
    m [("v", .meet (mo [("y", false, .integer), ("z", false, .integer), ("q", true, q)]) c)]
  let on (y z : Data) (rest : List (String × Data)) : Data := dm [("v", dm ([("y", y), ("z", z)] ++ rest))]
  let fits : Data := on (j 1) (j 2) []
  [([], doc .integer (.must ch "m"), fits), ([], doc .integer (.must ch "m"), on (j 2) (j 2) []),
    ([], doc .integer (.must ch "m"), on (j 2) (j 1) []), ([], doc .integer (.must ch "m"), on (j 1) (j 2) [("q", j 1)]),
    ([], doc .any (.when ch yk (some z1)), fits), ([], doc .any (.nof (int 1) [ch, m [("z", int 7)]]), fits),
    ([], doc .string (.must (lone ch) "m"), fits),
    ([], doc (.must .integer "m") (.must (starred yk z1) "m"), fits)]

/-- A map with a check beside it is one value: as an arm of a disjunction it
meets a default's own type, or another disjunction, as any arm does. -/
def checkedArmCases : List (Decls × Val × Data) :=
  let w : String × Val := ("w", m [("k", int 1)])
  let yk : Val := m [("y", p ["w", "k"])]
  let y1 : String × Data := ("y", j 1)
  let r1 : Val := m [("r", int 1)]
  let either (a b : Val) : Val := .or [(0, a), (0, b)]
  let map : Val := .must .mapKind "m"
  let y : Val := m [("y", .any)]
  let over (a ck : Val) : Val := m [w, ("v", .meet (lone a) ck)]
  let two (a b : Val) : Val := m [w, ("v", .meet (.meet a map) (.meet (m [("t", int 1)]) b))]
  let v (fs : List (String × Data)) : Data := dm [("v", dm fs)]
  let ds : List Data := [dm [], v [y1], v [("r", j 1)], v [y1, ("r", j 1)], v [("y", j 2)]]
  ds.map (fun d => ([], over (either yk r1) map, d)) ++
    [([], over (either yk (m [("r", .integer)])) map, v [y1]), ([], over (either yk r1) (.len (bnd .min [int 1])), v [y1]),
      ([], over (either yk r1) (.nof (int 1) [y, m [("r", .any)]]), v [y1]),
      ([], over (either yk r1) (.when y (m [("y", .integer)]) none), v [y1]),
      ([], two (either yk r1) (either .mapKind r1), dm []), ([], two (either yk r1) (either .mapKind r1), v [y1]),
      ([], two (starred yk r1) (starred (m [("y", int 1)]) .mapKind), v [("r", j 1)]),
      ([], two (starred yk r1) (starred (m [("y", int 1)]) .mapKind), v [("y", j 2)])]

/-- Two values that differ only in what a default in them admits are two: each
stands as an arm of its own, and a meet of the two admits what both do. -/
def admitsApartCases : List (Decls × Val × Data) :=
  let s : Val := lone (int 1)
  let one : Val := .meet s (int 1)
  let least : Val := .meet s (bnd .min [int 1])
  let a (v : Val) : Val := m [("a", v)]
  let either (v w : Val) : Val := m [("v", .or [(0, v), (0, w)])]
  let both (v w : Val) : Val :=
    m [("p", .meet (lone (a (int 1))) (a v)), ("q", .meet (lone (a (int 1))) (a w)), ("v", .meet (p ["p"]) (p ["q"]))]
  let v (d : Data) : Data := dm [("v", d)]
  let two : Data := v (dm [("a", j 2)])
  let zed (w : Val) : Val := m [("v", .meet (lone (m [("z", int 1)])) w)]
  let yz : Data := v (dm [("y", j 1), ("z", j 2)])
  [([], either (a one) (a s), two), ([], either (a one) (a s), v (dm [("a", j 1)])), ([], either (a one) (a s), dm []),
    ([], either (a s) (a one), two), ([], either (a least) (a s), v (dm [("a", j 0)])),
    ([], either (lst [one]) (lst [s]), v (.list [j 2])),
    ([], either (a (lone (a one))) (a (lone (a s))), v (dm [("a", dm [("a", j 2)])])),
    ([], both one s, two), ([], both s one, two), ([], both least s, two), ([], both least s, v (dm [("a", j 0)])),
    ([], zed (ms [("y", int 1)] s), yz), ([], zed (m [("y", int 1), ("z", s)]), yz),
    ([], zed (ms [("y", int 1)] s), v (dm [("y", j 1)]))]

/-- `maybe()` forgives a path that names nothing. One that leads back to
the call itself, alone or by way of another, is a cycle, whatever stands
beside it. -/
def maybeLeadsBackCases : List (Decls × Val × Data) :=
  let may (k : String) : Val := c .maybe [rel 1 [k]]
  let e : Data := dm []
  let one (k : String) : Data := dm [(k, j 1)]
  let x (v : Val) : Val := m [("x", m [("n", v)])]
  let ab (v w : Val) : Val := m [("a", v), ("b", w)]
  let each : Val := m [("x", ms [("k", m [])] (m [("a", may "a")]))]
  [([], m [("a", may "a")], e), ([], m [("a", may "a")], one "a"),
    ([], x (may "n"), e), ([], x (may "n"), dm [("x", e)]), ([], x (may "n"), dm [("x", one "n")]),
    ([], ab (may "b") (may "a"), e), ([], ab (may "b") (may "a"), one "a"),
    ([], ab (may "a") (may "a"), e), ([], ab (may "a") (may "a"), one "b"),
    ([], ab (may "a") (starred (rel 1 ["a"]) (int 1)), e), ([], ab (may "a") (starred (rel 1 ["a"]) (int 1)), one "b"),
    ([], ab (may "a") (int 1), e), ([], each, e), ([], each, dm [("x", dm [("k", one "a")])])]

/-- Ruling 169: the parent type of a name that refers to itself lifts
each level, so a default over a recursion takes at each level what its
parent type takes at the first. The document of the ruling comes first,
against a value of the kind of the default's own at one level and at
two, a level that lacks the key, one of another kind, one two levels
down, and the default's own value; then the recursion as the default
itself, its optional level a list's elements, a list's template or a
map's, through two names, a name declared by a type and one whose
members read a path beside them; a sealed one; a level that is a choice,
and one the recursion must hold; a default over the lifted value of
another; a default in a default; and one a template, a result or a
name's own body holds. -/
def recursiveDefaultCases : List (Decls × Val × Data) :=
  let t : Val := .alias "t"
  let own (v : Val) : Val := mo [("k", false, int 1), ("b", true, v)]
  let T (v : Val) : Decls := [("t", v)]
  let R : Decls := T (own t)
  let at' (v : Val) : Val := m [("x", v)]
  let a (v : Val) : Val := at' (lone (m [("a", v)]))
  let xd (d : Data) : Data := dm [("x", d)]
  let ad (d : Data) : Data := xd (dm [("a", d)])
  let lv (n b : Data) : Data := dm [("k", n), ("b", b)]
  let e (n : Data) : Data := dm [("k", n)]
  let good : Data := lv (j 2) (e (j 3))
  let bad : Data := lv (j 2) (e (.str "s"))
  let lacks : Data := dm [("b", e (j 2))]
  let listed : Decls := T (m [("k", int 1), ("c", .list [] (some t) false)])
  let cs (n c : Data) : Data := dm [("k", n), ("c", c)]
  let two : Decls := [("t", own (.alias "u")), ("u", mo [("n", false, str "s"), ("a", true, t)])]
  let na (n : Data) : Data := lv (j 2) (dm [("n", .str "t"), ("a", e n)])
  let N : Val := type (own (p ["N"]))
  let doc (v : Val) : Val := m [("N", N), ("x", lone (m [("a", v)]))]
  let beside : Decls := T (mo [("k", false, int 1), ("j", false, rel 1 ["k"]), ("b", true, t)])
  let kj (n o : Data) (b : List (String × Data)) : Data := dm ([("k", n), ("j", o)] ++ b)
  let sealedT : Decls := T (.map [("k", false, int 1), ("b", true, .ride (.sealed false) t [])] none true)
  let least : Decls := T (.or [(0, cl [("k", int 1)]), (0, cl [("k", int 1), ("b", .ride (.sealed false) t [])])])
  let y (v : Val) : Val := m [("y", v), ("x", lone (p ["y"]))]
  let deep (n : Data) : Data := ad (lv (j 3) (e n))
  let half : Data := .num (.float (.dyadic 5 (-1)))
  [(R, a t, ad (e (j 2))), (R, a t, ad good), (R, a t, ad lacks), (R, a t, ad (dm [("b", j 1)])),
    (R, a t, ad (lv (j 2) (lv (j 3) (e (.str "s"))))), (R, a t, ad (lv (j 1) (e (j 1)))), (R, a t, dm []),
    (R, at' (lone t), xd good), (R, at' (lone t), xd bad),
    (R, a (.list [t] none false), ad (jl [good])), (R, a (.list [t] none false), ad (jl [bad])),
    (listed, a t, ad (cs (j 2) (jl [cs (j 3) (jl [])]))), (listed, a t, ad (cs (j 2) (jl [cs (.str "s") (jl [])]))),
    (T (own (tmpl t)), a t, ad (lv (j 2) (dm [("p", e (j 3))]))),
    (T (own (tmpl t)), a t, ad (lv (j 2) (dm [("p", e (.str "s"))]))),
    (two, a t, ad (na (j 3))), (two, a t, ad (na (.str "z"))),
    ([], doc (p ["N"]), ad good), ([], doc (p ["N"]), ad bad),
    (beside, a t, ad (kj (j 2) (j 2) [("b", kj (j 3) (j 4) [])])),
    (beside, a t, ad (kj (j 2) (j 2) [("b", kj (j 3) (.str "s") [])])),
    (sealedT, a t, ad good), (sealedT, a t, ad (lv (j 2) (dm [("k", j 3), ("z", j 1)]))),
    (T (own (.or [(0, .lit (.bool false)), (0, t)])), a t, ad (lv (j 2) (lv (j 3) (.bool true)))),
    (T (own (.or [(0, .lit (.bool false)), (0, t)])), a t, ad (lv (j 2) (lv (j 3) (j 7)))),
    (T (m [("k", int 1), ("b", t)]), a t, ad good), (least, a t, ad good), (least, a t, ad bad),
    (R, y (lone (m [("a", t)])), deep (j 2)), (R, y (lone (m [("a", t)])), deep half),
    (R, y (.meet (lone (m [("a", t)])) (m [("a", m [("k", int 2)])])), deep half),
    (R, y (.meet (lone (m [("a", t)])) (m [("a", m [("k", int 2)])])), deep (.str "s")),
    (R, a (lone t), ad good), (R, a (lone t), ad (e half)), (T (m [("k", int 1)]), a (lone t), ad (e half)),
    (T (own (lone t)), a t, ad (lv (j 1) (e half))), (T (own (lone t)), at' t, xd (lv (j 1) good)),
    (R, at' (tmpl (lone t)), xd (dm [("p", good)])), (R, at' (tmpl (lone t)), xd (dm [("p", bad)])),
    (R, at' (tmpl (lone t)), xd (dm [("p", lacks)])),
    (R, at' (.list [] (some (lone t)) false), xd (jl [good])), (R, at' (.list [] (some (lone t)) false), xd (jl [bad]))]

/-- The rows of these cases. -/
def defaultReadingsRows : IO Unit := do
  IO.println "# A default that holds another default, a call or a check that waits, or a"
  IO.println "# path that leads back to it, in rows dd0 on. First a default in a default,"
  IO.println "# which judges its own paths; then a starred arm over a `match`, a copy, a sum,"
  IO.println "# or a check, against data its value takes and refuses; a default over a call"
  IO.println "# whose path leads back to the default; defaults that read one another, link"
  IO.println "# after link; a default beside a sum that supplies its member; one in a"
  IO.println "# default over a copy that no value fits where it stands; a starred arm in a"
  IO.println "# check, beside a map with an optional member that the data leave out; a map"
  IO.println "# with a check beside it, as an arm; two values that differ only in what a"
  IO.println "# default in them admits; and a `maybe()` whose path leads back to it."
  pathRows "dd" (nestedDefaultCases ++ starredWaitsCases ++ defaultLeadsBackCases ++ defaultLinksCases ++
    defaultBesideSumCases ++ failsInPlaceCases ++ starredInCheckCases ++ checkedArmCases ++
    admitsApartCases ++ maybeLeadsBackCases)

/-- The rows of a default over a recursion. -/
def recursiveDefaultRows : IO Unit := do
  IO.println "# A default over a name that refers to itself, in rows dl0 on: its parent type"
  IO.println "# refers to itself too, each level the parent type of the name's own (ruling"
  IO.println "# 169). The level at one key, in a list, under a template, through two names, a"
  IO.println "# declared type, a seal and a choice; a default over a value lifted already; a"
  IO.println "# default in a default; and one a template or the name's own body holds."
  pathRows "dl" recursiveDefaultCases

/-- What the settled ones write. -/
def defaultReadingsGenRows : IO Unit := do
  let qv (n : ℤ) (h : IntegerLeaf n := by decide) : String × Val := ("q", m [("k", int n h)])
  let r (v : Val) : Val := m [("r", v)]
  let z : Val := m [("z", int 1)]
  let mk : Val := .select (p ["q", "k"]) [(int 1, r (int 1))] (some (r (int 2)))
  let own (rest : List (String × Val)) : Val :=
    m ([("k", int 1), ("v", plus0 (rel 1 ["k"]))] ++ rest)
  let ymap (x : Val) : Val := .meet (.map [("y", true, int 1)] none false) (starred x (m [("y", int 1)]))
  let s (h : ℤ) (l : IntegerLeaf h := by decide) : Val := lone (int h l)
  let either (vs : List Val) : Decls × Val := ([], m [("v", .or (vs.map (0, ·)))])
  let a (v : Val) : Val := m [("a", v)]
  let b1 : Val := m [("b", int 1)]
  IO.println "# What a default that holds another default, or a call, writes: rows dd0 on. From"
  IO.println "# dd7 on, arms that write the same data though a member of one is a default, a"
  IO.println "# disjunction, or a map beside a check (#348)."
  writeRows "dd" [([], m [("x", lone (own [("a", lone (own [("a", int 1)]))]))]),
    ([], m [("x", lone (m [("j", plus0 (p ["q"])), ("a", lone (own []))])), ("q", int 3)]),
    ([], m [qv 1, ("v", starred mk z)]), ([], m [qv 1, ("v", .meet (starred mk z) (r (int 2)))]),
    ([], m [qv 2, ("v", .meet (starred mk z) (r (int 2)))]),
    ([], m [("k0", ymap (rel 1 ["k1"])), ("k1", ymap (rel 1 ["k2"])), ("k2", m [("y", int 1)])]),
    ([], m [("x", .meet (lone (m [("b", rel 1 ["k"])])) (m [("k", c .plus [p ["z"], int 1])])), ("z", int 3)]),
    either [lst [s 1], lst [int 1]], either [m [("x", s 1)], m [("x", int 1)]],
    either [lst [s 1, int 2], lst [int 1, s 2]], either [lst [s 1, int 2], lst [int 1, int 2]],
    either [m [("x", int 1), ("y", s 2)], m [("x", s 1), ("y", int 2)]],
    either [lst [s 1, int 2], lst [int 1, s 2], lst [int 1, int 2]],
    either [a b1, a (lone b1)], either [a (int 1), a (starred (int 1) (int 2))],
    either [a b1, a (.meet b1 (.must .mapKind "m"))], either [a b1, a (.or [(0, b1), (0, m [("b", s 1)])])]]
