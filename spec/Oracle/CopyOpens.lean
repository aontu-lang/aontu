import Oracle.Base

/-! The oracle's cases for a copy of a value whose template a `close()` around it closed. -/

open Aontu
open Case

/-- A sealed literal that holds a spread, as the reader writes it. -/
def Case.shut (v : Val) : Val := .ride (.sealed true) v []

/-- Ruling 164: `copy(close(v))` is `copy(v)`. The issue's document
first, a sealed map whose template and whose member take a key more in a
copy, the same through a name and a path, with the seal the template's
own, which stays, on a new member and on the declared one, and with no
seal outside, each under a copy, a bare path and a copy closed again,
against a key more in a new member and in the declared one and a wrong
value, and under `open` against the new member alone, since the engines
lift a template's seal from the declared one there and the definition
doesn't (decision 44); then a list's template, a template a level down, one a path
brings, one a selection brings, a copy written over the value, and the
copy written before what it copies. -/
def copyOpensCases : List (Decls × Val × Data) :=
  let a : Val := m [("a", int 1)]
  let bag (t b : Val) : Val := .map [("b", false, b)] (some t) false
  let use (v x : Val) : Val := m [("y", v), ("x", x)]
  let y : Val := p ["y"]
  let xd (k : String) (d : Data) : Data := dm [("x", dm [(k, d)])]
  let more : Data := dm [("c", j 2)]
  let bad : Data := dm [("a", j 2)]
  let ds : List Data := [xd "m" more, xd "b" more, xd "m" bad]
  let vs : List Val := [shut (bag a a), shut (bag a (m [])), shut (bag (cl [("a", int 1)]) a), bag (cl [("a", int 1)]) a]
  let us : List Val := [c .copy [y], y, .ride (.sealed true) (c .copy [y]) []]
  let els (d : Data) : Data := dm [("x", jl [d])]
  let lst : Val := shut (.list [] (some a) false)
  let deep : Val := shut (m [("c", tmpl a)])
  let low (k : String) : Data := xd k (dm [("m", more)])
  let T : Decls := [("T", bag a a)]
  let viaPath (x : Val) : Val := m [("T", a), ("y", shut (bag (p ["T"]) a)), ("x", x)]
  let sealedPath (x : Val) : Val := m [("C", cl [("a", int 1)]), ("t", bag (p ["C"]) a), ("x", x)]
  let picked (x : Val) : Val :=
    m [("k", int 1), ("y", bag (.select (p ["k"]) [(int 1, cl [("a", int 1)])] (some (int 2))) a), ("x", x)]
  let met (u : Val) : Val := use (tmpl (m [("a", int 1), ("u", u)])) (c .copy [y])
  (vs.flatMap fun v => (us.flatMap fun u => ds.map fun d => ([], use v u, d)) ++
    [([], use v (.ride .opened y []), xd "m" more), ([], use v (.ride .opened y []), xd "m" bad)]) ++
    [([], use lst (c .copy [y]), els more), ([], use lst (c .copy [y]), els bad), ([], use lst y, els more),
      ([], use lst (c .copy [y]), els (dm [("a", j 1)])),
      ([], use deep (c .copy [y]), low "c"), ([], use deep (c .copy [y]), low "d"), ([], use deep y, low "c"),
      ([], viaPath (c .copy [y]), xd "m" more), ([], viaPath (c .copy [y]), xd "m" bad), ([], viaPath y, xd "m" more),
      ([], sealedPath (c .copy [p ["t"]]), xd "b" more), ([], sealedPath (c .copy [p ["t"]]), xd "m" more),
      ([], picked (c .copy [y]), xd "b" more), ([], picked y, xd "b" more),
      (T, m [("x", c .copy [.ride (.sealed true) (.alias "T") []])], xd "m" more),
      (T, m [("x", .ride (.sealed true) (.alias "T") [])], xd "m" more),
      (T, m [("x", .ride (.sealed true) (.alias "T") [])], xd "b" more),
      ([("T", shut (bag a a))], m [("x", c .copy [.alias "T"])], xd "b" more),
      ([], m [("x", c .copy [shut (bag a a)])], xd "b" more),
      ([], m [("x", c .copy [shut (tmpl (tmpl (cl [("a", int 1)])))])], xd "b" (dm [("c", more)])),
      ([], m [("x", c .copy [shut (tmpl (tmpl a))])], xd "b" (dm [("c", more)])),
      ([], m [("x", c .copy [y]), ("y", shut (bag a a))], xd "m" more),
      ([], m [("x", c .copy [y]), ("y", shut (bag (cl [("a", int 1)]) a))], xd "b" more),
      ([], met (cl [("b", int 1)]), xd "m" (dm [("u", more)])), ([], met (m [("b", int 1)]), xd "m" (dm [("u", more)])),
      ([], use (shut (bag a a)) (c .super [y]), xd "b" (dm [("a", j 4)])),
      ([], use (c .super [shut (bag a a)]) (c .copy [y]),
        dm [("y", dm [("b", dm [("a", j 4)])]), ("x", dm [("b", dm [("a", j 4), ("c", j 2)])])])]

/-- The template of a sealed literal meets the members beside it, as it
does where a name or a path brings the value: a member that has what the
template asks, one that lacks it, and one with a key the template lacks,
in a map and in a list, in the document alone and against data. -/
def sealedTemplateMeetsCases : List (Decls × Val × Data) :=
  let a : Val := m [("a", int 1)]
  let n : Val := m [("x", .number)]
  let y (v : Val) : Val := m [("y", v)]
  let bag (t b : Val) : Val := .map [("b", false, b)] (some t) false
  let li (t b : Val) : Val := .list [b] (some t) false
  let yd (d : Data) : Data := dm [("y", d)]
  let b (d : Data) : Data := yd (dm [("b", d)])
  let more : Data := dm [("c", j 1)]
  [([], y (shut (bag a (m []))), dm []), ([], y (shut (bag a (m []))), b (dm [])),
    ([], y (shut (bag a (m []))), b more), ([], y (shut (bag a (m []))), b (dm [("a", j 1)])),
    ([], y (shut (bag a (m []))), yd (dm [("m", dm [])])),
    ([], y (shut (tmpl a)), yd (dm [("m", dm [])])), ([], y (shut (tmpl a)), dm []),
    ([], y (shut (bag n (m [("y", int 2)]))), dm []), ([], y (shut (bag n (m [("y", int 2)]))), b (dm [("x", j 1)])),
    ([], y (shut (li a (m []))), dm []), ([], y (shut (li a (m []))), yd (jl [more])),
    ([], y (shut (li n (m [("y", int 2)]))), yd (jl [dm [("x", j 1)]])),
    ([("T", bag n (m [("y", int 2)]))], y (.ride (.sealed true) (.alias "T") []), b (dm [("x", j 1)])),
    ([("T", bag n (m []))], y (.ride (.sealed true) (.alias "T") []), b (dm [("x", j 1)])),
    ([("T", bag a (m []))], y (.ride (.sealed true) (.alias "T") []), b more)]

/-- A copy and an `open` of a name or a path that refers to itself reach
each level it unfolds: a closed one, by a name and by a path, against a
key more at the top, a level down and two, beside the same with no copy,
closed around the copy and closed inside it; a seal a member writes; a
level in a list, in a choice and through two names; and a level under a
template, whose own seal stays. -/
def copyOpensLevelsCases : List (Decls × Val × Data) :=
  let t : Val := .alias "T"
  let body (r : Val) : List (String × Bool × Val) := [("a", false, int 1), ("k", true, r)]
  let sealed (r : Val) : Val := .map (("a", false, int 1) :: [("k", true, .ride (.sealed false) r [])]) none true
  let x (v : Val) : Val := m [("x", v)]
  let xd (d : Data) : Data := dm [("x", d)]
  let top : Data := dm [("a", j 1), ("c", j 2)]
  let lv (d : Data) : Data := dm [("a", j 1), ("k", d)]
  let ds : List Data := [xd top, xd (lv top), xd (lv (lv top))]
  let close (v : Val) : Val := .ride (.sealed true) v []
  let us (r : Val) : List Val := [c .copy [r], .ride .opened r [], r, close (c .copy [r])]
  let byName (b u : Val) (d : Data) : Decls × Val × Data := ([("T", b)], x u, d)
  let byPath (b u : Val) (d : Data) : Decls × Val × Data := ([], m [("T", b), ("x", u)], d)
  let u : Val := mo (("u", false, cl [("v", int 1)]) :: body t)
  let ud : Data := dm [("a", j 1), ("u", dm [("v", j 1), ("c", j 2)])]
  let two : Decls := [("T", sealed (.alias "U")),
    ("U", .map [("b", false, int 1), ("j", true, .ride (.sealed false) t [])] none true)]
  let held : Val := tmpl (sealed t)
  let loose : Val := tmpl (mo (body t))
  let mn (d : Data) : Data := xd (dm [("m", d)])
  (us t).flatMap (fun u => ds.map (byName (sealed t) u)) ++
    (us (p ["T"])).flatMap (fun u => ds.map (byPath (sealed (p ["T"])) u)) ++
    ds.map (byName (mo (body t)) (c .copy [close t])) ++
    [byName u (c .copy [t]) (xd ud), byName u (.ride .opened t []) (xd (lv ud)), byName u t (xd ud),
      byName u (c .copy [t]) (xd (lv ud)),
      byName (mo (body (.list [t] none false))) (c .copy [close t]) (xd (lv (jl [top]))),
      byName (sealed (.or [(0, .lit .null), (0, t)])) (c .copy [t]) (xd (lv top)),
      (two, x (c .copy [t]), xd (lv (dm [("b", j 1), ("c", j 2)]))),
      (two, x (c .copy [t]), xd (lv (dm [("b", j 1), ("j", top)]))),
      (two, x t, xd (lv (dm [("b", j 1), ("c", j 2)]))),
      byName held (c .copy [t]) (mn top), byName held (c .copy [t]) (mn (lv (dm [("n", top)]))),
      byName loose (c .copy [close t]) (mn top), byName loose (c .copy [close t]) (mn (lv (dm [("n", top)]))),
      byName (mo (body t)) (c .copy [.pref 1 (close t)]) (xd (dm [("a", j 2), ("k", dm [("a", j 3)])])),
      byName (mo (body t)) (.pref 1 (c .copy [close t])) (xd (dm [("a", j 2), ("k", dm [("a", j 3)])]))]

/-- The rows of a copy of a closed template. -/
def pathRowsCopyOpens : IO Unit := do
  IO.println "# A copy of a value a `close()` closed (ruling 164), in rows co0 on: what the"
  IO.println "# `close()` puts on a template is lifted, on a new member and on a declared"
  IO.println "# one, and a seal the template writes stays. In a map and a list, through a"
  IO.println "# name, a path and a selection, under a copy, a path, a copy closed again and"
  IO.println "# an `open`; then a sealed literal whose template meets the members beside it."
  pathRows "co" (copyOpensCases ++ sealedTemplateMeetsCases)
  IO.println "# A copy and an `open` of a name or a path that refers to itself, in rows cu0"
  IO.println "# on, reach each level it unfolds."
  pathRows "cu" copyOpensLevelsCases
