import Oracle.Base

/-! The oracle's cases for a relative path that leads back to itself, and for a template in a default. -/

open Aontu
open Case

/-- Ruling 168: a relative path that leads back to itself is a
recursion, which stays as written until the data or the schema meets
it, and is then a copy of the template read again from its new place.
The document of the ruling comes first, with the level left out, given,
given twice and wrong; the same with a `t` beside the level, where the
second level names something; the place itself, `x: {n: {k?: ..n}}`;
then the level a list's elements and a map's members, under a spread,
through a place that is itself a path, plain and marked; two templates
that name each other, and the same template written twice; a level the
schema meets, one inside a choice, a default and a check, and one
`maybe` forgives; a recursion by an absolute path beside it; and a name
whose body leads back through the document. Last, what is no recursion:
a path to a place beside it, one to a place that names nothing, and a
template in a list whose members read a sibling of the list's own. -/
def relativeRecursionCases : List (Decls × Val × Data) :=
  let up2 (k : String) : Val := rel 2 [k]
  let node (fs : List (String × Bool × Val)) : Val := type (mo (("v", false, .integer) :: fs))
  let doc (t : Val) : Val := m [("t", t), ("x", p ["t"])]
  let doc2 (t u : Val) : Val := m [("t", t), ("u", u), ("x", p ["t"])]
  let xd (d : Data) : Data := dm [("x", d)]
  let one : Data := dm [("v", j 1)]
  let lv (k : String) (n : ℤ) (d : Data) (h : IntegerLeaf n := by decide) : Data := dm [("v", .integer n h), (k, d)]
  let R : Val := doc (node [("k", true, up2 "t")])
  let S : Val := doc (node [("t", true, .integer), ("k", true, up2 "t")])
  let N : Val := m [("x", m [("n", mo [("v", false, .integer), ("k", true, up2 "n")])])]
  let Ls : Val := doc (type (mo [("ks", true, .list [] (some (rel 3 ["t"])) false)]))
  let Lr : Val := doc (type (mo [("ks", false, .list [] (some (rel 3 ["t"])) false)]))
  let Ms : Val := doc (type (mo [("ks", true, tmpl (rel 3 ["t"]))]))
  let ks (d : Data) : Data := dm [("ks", d)]
  let U (u : Val) : Val := doc2 (node [("k", true, up2 "u")]) u
  let two : Val := m [("a", mo [("x", true, up2 "b")]), ("b", mo [("y", true, up2 "a")])]
  let twice : Val := m [("t", mo [("k", true, up2 "t")]), ("x", mo [("k", true, up2 "t")])]
  let W : Val := doc (node [("k", true, .meet (up2 "t") (m [("w", int 1)]))])
  let A : Val := doc (node [("k", true, .or [(0, .lit .null), (0, up2 "t")])])
  let B : Val := doc (node [("k", true, c .maybe [up2 "t"])])
  let C : Val := doc (node [("n", true, p ["t"]), ("k", true, rel 1 ["n"])])
  let D : Val := doc (node [("j", true, p ["t"]), ("k", true, up2 "t")])
  let sp : Val := m [("t", node [("k", true, up2 "t")]), ("x", tmpl (p ["t"]))]
  let sn : Val := m [("t", node [("k", true, .or [(0, .lit .null), (0, up2 "t")])]), ("x", tmpl (p ["t"]))]
  let el : Val := type (m [("ks", .list [] (some (rel 3 ["zz"])) false)])
  let at' (t : Val) : Val := m [("t", t), ("zz", int 1), ("y", m [("x", p ["t"])])]
  let yd (d : Data) : Data := dm [("y", dm [("x", d)])]
  [([], R, dm []), ([], R, xd one), ([], R, xd (lv "k" 1 one)), ([], R, xd (lv "k" 1 (lv "k" 2 one))),
    ([], R, xd (dm [("v", js "s")])), ([], R, xd (dm [("v", j 1), ("n", j 1)])),
    ([], S, xd one), ([], S, xd (dm [("v", j 1), ("t", j 1)])),
    ([], N, dm []), ([], N, dm [("x", dm [("n", one)])]), ([], N, dm [("x", dm [("n", lv "k" 1 one)])]),
    ([], N, dm [("x", dm [("n", lv "k" 1 (dm [("v", j 2)]))])]),
    ([], Ls, xd (dm [])), ([], Ls, xd (ks (jl []))), ([], Ls, xd (ks (jl [dm []]))),
    ([], Ls, xd (ks (jl [ks (jl [])]))), ([], Ls, xd (ks (jl [ks (jl [dm []])]))), ([], Ls, xd (ks (jl [j 1]))),
    ([], Lr, xd (ks (jl []))), ([], Lr, xd (ks (jl [ks (jl [])]))), ([], Lr, xd (ks (jl [ks (jl [ks (jl [])])]))),
    ([], Ms, xd (ks (dm [("a", dm [])]))), ([], Ms, xd (ks (dm [("a", ks (dm []))]))),
    ([], Ms, xd (ks (dm [("a", ks (dm [("a", dm [])]))]))),
    ([], U (p ["t"]), xd one), ([], U (p ["t"]), xd (lv "k" 1 one)),
    ([], U (rel 1 ["t"]), xd (lv "k" 1 one)), ([], U (hide (rel 1 ["t"])), xd (lv "k" 1 one)),
    ([], U (type (rel 1 ["t"])), xd (lv "k" 1 one)), ([], U (hide (p ["t"])), xd (lv "k" 1 one)),
    ([], two, dm []), ([], two, dm [("a", dm [("x", dm [])])]), ([], two, dm [("a", dm []), ("b", dm [])]),
    ([], twice, dm []), ([], twice, xd (dm [("k", dm [])])), ([], twice, xd (dm [("k", dm [("k", dm [])])])),
    ([], W, dm []), ([], W, xd one), ([], W, xd (lv "k" 1 one)),
    ([], A, xd one), ([], A, xd (dm [("v", j 1), ("k", .null)])), ([], A, xd (lv "k" 1 one)),
    ([], B, xd one), ([], B, xd (lv "k" 1 one)),
    ([], C, xd one), ([], C, xd (lv "n" 1 one)), ([], C, xd (dm [("v", j 1), ("m", j 1)])),
    ([], D, xd one), ([], D, xd (lv "j" 1 one)),
    ([], sp, xd (dm [("a", one)])), ([], sp, xd (dm [("a", lv "k" 1 one)])),
    ([], sn, xd (dm [("a", one)])), ([], sn, xd (dm [("a", dm [("v", j 1), ("k", .null)])])),
    ([], sn, xd (dm [("a", lv "k" 1 one)])),
    ([], at' el, dm []), ([], at' el, yd (ks (jl []))), ([], at' el, yd (ks (jl [j 1]))),
    ([("t", m [("ks", .list [] (some (rel 3 ["zz"])) false)])],
      m [("zz", int 1), ("y", mo [("x", true, .alias "t")])], dm [("y", dm [])]),
    ([("t", m [("ks", .list [] (some (rel 3 ["zz"])) false)])],
      m [("zz", int 1), ("y", mo [("x", true, .alias "t")])], yd (ks (jl []))),
    ([("t", mo [("v", false, .integer), ("k", true, .or [(0, .lit .null), (0, p ["zz"])])])],
      m [("x", .or [(0, .lit .null), (0, .alias "t")])], xd one)]

/-- Ruling 168, a recursion through two templates that name each other,
`t` whose `t` is `..x`, and `x` whose `n` names `t`: the way the path to
`t` is spelled, relative or from the top, and a term met into the `..x`
change nothing, so the level is left out unread, and where the data
give it, its own `..x` names nothing. A level that must be there waits. -/
def mutualRecursionCases : List (Decls × Val × Data) :=
  let d (o o' : Bool) (t q : Val) : Val :=
    m [("t", type (mo [("v", false, .integer), ("t", o, t)])), ("x", mo [("v", false, .integer), ("n", o', q)])]
  let one : Data := dm [("x", dm [("v", j 1)])]
  let two : Data := dm [("x", dm [("v", j 1), ("n", dm [("v", j 2)])])]
  let x : Val := rel 2 ["x"]
  let w : Val := .meet x (m [("w", int 1)])
  [d false true w (rel 2 ["t"]), d false true w (p ["t"]), d false true x (p ["t"]), d false true x (rel 2 ["t"]),
    d false true (.meet x (m [])) (p ["t"]), d true true x (p ["t"]), d false false w (p ["t"])].flatMap
      fun S => [([], S, one), ([], S, two)]

/-- A copy of a template that names itself from the top reads the
template at each member it reaches, as a path to it does; and a copy
that nothing meets, `x: $.t`, that leads back to itself waits, however
the path is written, where the value written in place stands. -/
def copiedRecursionCases : List (Decls × Val × Data) :=
  let t (v : Val) : Val := m [("t", tmpl (mo [("v", false, int 1), ("k", true, p ["t"])])), ("x", v)]
  let xm (d : Data) : Data := dm [("x", dm [("m", d)])]
  let lv (n : Data) : Data := dm [("v", j 1), ("k", dm [("n", dm [("v", n)])])]
  let five (q : Val) : Val := mo [("v", false, int 5), ("k", true, q)]
  let back (q : Val) : Val := m [("t", five q), ("x", p ["t"])]
  let own (q : Val) : Val := m [("x", five q)]
  ([c .copy [p ["t"]], p ["t"]].flatMap fun v =>
    [([], t v, xm (dm [("v", j 1)])), ([], t v, xm (dm [("v", j 2)])), ([], t v, xm (lv (j 1))),
      ([], t v, xm (lv (j 2)))]) ++
    [([], back (rel 2 ["x"]), dm []), ([], back (p ["x"]), dm []), ([], back (rel 2 ["x"]), dm [("x", dm [])]),
      ([], own (rel 2 ["x"]), dm []), ([], own (p ["x"]), dm [])]

/-- A default over a list whose template names a name or a path lifts
the template as it does one written in place, so a wrong element is
refused and one of the right kind is taken: a name, a path and a map
written there, a map's template beside them, a name that refers to
itself, and a relative path that leads back to its own template, with
the element of the right kind and the wrong one, and with an element's
own list written, whose path names nothing; and the document whose
level is a recursion nothing meets, alone and against its own value. -/
def defaultTemplateCases : List (Decls × Val × Data) :=
  let a (t : Val) : Val := m [("x", .pref 1 (m [("a", .list [] (some t) false)]))]
  let b (t : Val) : Val := m [("x", .pref 1 (m [("a", tmpl t)]))]
  let u (t : Val) : Val := .meet (m [("u", m [("k", int 1)])]) t
  let K : Decls := [("u", m [("k", int 1)])]
  let r (d : Data) : Data := dm [("x", dm [("a", jl [dm [("k", d)]])])]
  let q (d : Data) : Data := dm [("x", dm [("a", dm [("z", dm [("k", d)])])])]
  let T : Val := m [("t", type (mo [("v", false, int 1), ("ks", true, .list [] (some (rel 3 ["t"])) false)])),
    ("x", .pref 1 (p ["t"]))]
  let L (d : Data) : Data := dm [("x", dm [("v", j 2), ("ks", jl [dm [("v", d)]])])]
  let L2 (ds : List Data) : Data := dm [("x", dm [("v", j 2), ("ks", jl [dm [("v", j 3), ("ks", jl ds)]])])]
  let V : Val := m [("t", type (m [("v", .integer), ("t", .meet (rel 2 ["x"]) (m [("w", int 1)]))])),
    ("x", .meet (.pref 1 (.alias "T")) (m [("v", int 1)]))]
  let D : Decls := [("T", mo [("v", false, .integer), ("n", true, rel 2 ["t"])])]
  [(K, a (.alias "u"), r (j 2)), (K, a (.alias "u"), r (js "s")), ([], u (a (p ["u"])), r (j 2)),
    ([], u (a (p ["u"])), r (js "s")), ([], a (m [("k", int 1)]), r (j 2)), ([], a (m [("k", int 1)]), r (js "s")),
    (K, b (.alias "u"), q (j 2)), (K, b (.alias "u"), q (js "s")),
    ([("u", mo [("k", false, int 1), ("n", true, .alias "u")])], a (.alias "u"), r (j 2)),
    ([("u", mo [("k", false, int 1), ("n", true, .alias "u")])], a (.alias "u"), r (js "s")),
    ([], T, L (j 3)), ([], T, L (js "s")), ([], T, L2 []), ([], T, L2 [dm [("v", j 4)]]), (D, V, dm []), (D, V, dm [("x", dm [("v", j 1)])])]

/-- The rows of a relative recursion, and of a template in a default. -/
def pathRowsRelativeRecursion : IO Unit := do
  IO.println "# A relative path that leads back to itself is a recursion (ruling 168), in"
  IO.println "# rows ry0 on: it stays as written until the data or the schema meets it, and"
  IO.println "# is then a copy that reads its relative paths again from its new place, where"
  IO.println "# one that names nothing is an error though the level leaves it out. The level"
  IO.println "# under a key, in a list and under a template, through a marked place and two"
  IO.println "# templates, in a choice and beside a recursion by an absolute path, and the"
  IO.println "# same two templates with the path back spelled each way. Then a copy of a"
  IO.println "# template that names itself, and a copy that leads back to itself unmet."
  pathRows "ry" (relativeRecursionCases ++ mutualRecursionCases ++ copiedRecursionCases)
  IO.println "# A default over a list or a map whose template names a name or a path, in"
  IO.println "# rows rw0 on, takes each member as it does under a template written in place."
  pathRows "rw" defaultTemplateCases
