import Oracle.Base

/-! The oracle's cases for a use a template holds that reads as a copy at each instance. -/

open Aontu
open Case

/-- Ruling 106: an instance of a template is where its paths stand, so
a path in a template to a place that reads its own place is a copy
standing at each instance. `src` holds a `w` and a map `a` whose `v`
reads it by a relative path, and each template is tried against the
value the copy reads where its instance stands and the one the place
holds. An `each` and a `pack` whose template holds a `w` of its own;
the same with no `w` to read, an `error` as the plain copy is, and a
template that is the path itself; the template written before its
target; a spread's template, with a member that holds the `w`, with
none, and one that is the path itself; a path to a place that is
itself a path to the map; an `each` inside an `each`; a relative path
three levels down, and one in a list; the path met with a map in the
template, and a place the document writes twice. Then a name: one
whose body reads its own place, used in a template, alone and with two
bodies, a path to a use of it, and a relative path that climbs out of
the template to the map. What stays: the data a call reads, read where
its target stands; and a template that holds a path to a generator,
which instantiates where the copy stands. A spread inside an `each`
and an `each` inside a spread; a hidden source and an optional member;
and a template whose `w` the data supplies, with no data, with the
value the copy reads and with the target's, for an `each` and for a
spread. Last, what all three read alike already: the map written in
the template, the plain copy with a `w` and with none, and a path to
the relative path itself, the top of its place. And a reference lifts
a mark: a hidden place a template copies shows in each instance, a
hidden member of the map it copies does too, and so does a use of a
hidden name. -/
def templateCopyCases : List (Decls × Val × Data) :=
  let a : Val := m [("v", rel 2 ["w"])]
  let src : Val := m [("w", int 1), ("a", a)]
  let sa : Val := p ["src", "a"]
  let each (t : Val) : Val := c .each [lst [int 1], t]
  let pack (t : Val) : Val := c .pack [lst [str "k"], t]
  let doc (cv : Val) : Val := m [("src", src), ("c", cv)]
  let d (g : Val) : Val := m [("d", g)]
  let w5 (x : Val) : Val := m [("w", int 5), ("x", x)]
  let bare (x : Val) : Val := m [("x", x)]
  let wd (g : Val) : Val := m [("w", int 2), ("d", g)]
  let at0 (x : Data) : Data := dm [("c", dm [("d", jl [x])])]
  let atK (k : String) (x : Data) : Data := dm [("c", dm [("d", dm [(k, x)])])]
  let xd (x : Data) : Data := dm [("x", x)]
  let v5 : Data := dm [("v", j 5)]
  let v1 : Data := dm [("v", j 1)]
  let sp (fs : List (String × Val)) (t : Val) : Val := .map (fs.map fun f => (f.1, false, f.2)) (some t) false
  let dflt : Val := .or [(1, int 1), (0, .integer)]
  let T : Val := m [("w", dflt), ("q", m [("v", rel 2 ["w"])])]
  let w2 (x : Val) : Val := .meet x (m [("w", int 2)])
  let q (n : Data) : Data := dm [("q", dm [("v", n)])]
  [([], doc (d (each (w5 sa))), at0 (xd v5)), ([], doc (d (each (w5 sa))), at0 (xd v1)),
    ([], doc (d (pack (w5 sa))), atK "k" (xd v5)), ([], doc (d (pack (w5 sa))), atK "k" (xd v1)),
    ([], doc (wd (each (bare sa))), dm []), ([], doc (wd (pack (bare sa))), dm []),
    ([], doc (wd (each sa)), dm []),
    ([], m [("c", d (each (w5 sa))), ("src", src)], at0 (xd v5)),
    ([], m [("c", d (each (w5 sa))), ("src", src)], at0 (xd v1)),
    ([], doc (d (sp [("m", m [("w", int 5)])] (bare sa))), atK "m" (xd v5)),
    ([], doc (d (sp [("m", m [("w", int 5)])] (bare sa))), atK "m" (xd v1)),
    ([], doc (wd (sp [("m", m [])] (bare sa))), dm []),
    ([], doc (wd (sp [("m", m [])] sa)), dm []),
    ([], m [("src", src), ("mid", m [("w", int 3), ("b", sa)]), ("c", d (each (w5 (p ["mid", "b"]))))],
      at0 (xd v5)),
    ([], m [("src", src), ("mid", m [("w", int 3), ("b", sa)]), ("c", d (each (w5 (p ["mid", "b"]))))],
      at0 (xd (dm [("v", j 3)]))),
    ([], doc (d (each (m [("w", int 5), ("y", c .each [lst [int 2], m [("w", int 6), ("x", sa)]])]))),
      at0 (dm [("y", jl [xd (dm [("v", j 6)])])])),
    ([], doc (d (each (m [("w", int 5), ("y", c .each [lst [int 2], m [("w", int 6), ("x", sa)]])]))),
      at0 (dm [("y", jl [xd v5])])),
    ([], m [("src", m [("w", int 1), ("a", m [("b", m [("v", rel 3 ["w"])])])]), ("c", d (each (w5 sa)))],
      at0 (xd (dm [("b", v5)]))),
    ([], m [("src", m [("w", int 1), ("a", m [("b", m [("v", rel 3 ["w"])])])]), ("c", d (each (w5 sa)))],
      at0 (xd (dm [("b", v1)]))),
    ([], m [("src", m [("w", int 1), ("a", lst [rel 2 ["w"]])]), ("c", d (each (w5 sa)))], at0 (xd (jl [j 5]))),
    ([], m [("src", m [("w", int 1), ("a", lst [rel 2 ["w"]])]), ("c", d (each (w5 sa)))], at0 (xd (jl [j 1]))),
    ([], doc (d (each (w5 (.meet sa (m [("u", int 9)]))))), at0 (xd (dm [("u", j 9), ("v", j 5)]))),
    ([], m [("src", .meet src (m [("a", m [("u", int 3)])])), ("c", d (each (w5 sa)))],
      at0 (xd (dm [("u", j 3), ("v", j 5)]))),
    ([("T", T)], m [("c", d (each (bare (w2 (.alias "T")))))], at0 (xd (q (j 2)))),
    ([("T", T)], m [("c", d (each (bare (w2 (.alias "T")))))], at0 (xd (q (j 1)))),
    ([("T", m [("w", dflt)]), ("T", m [("q", m [("v", rel 2 ["w"])])])],
      m [("c", d (each (bare (w2 (.alias "T")))))], at0 (xd (q (j 2)))),
    ([("T", T)], m [("src", m [("a", .alias "T")]), ("c", d (each (bare (w2 sa))))], at0 (xd (q (j 2)))),
    ([("T", T)], m [("src", m [("a", .alias "T")]), ("c", d (each (bare (w2 sa))))], at0 (xd (q (j 1)))),
    ([], m [("c", m [("w", int 2), ("a", a), ("d", each (w5 (rel 3 ["a"])))])], at0 (xd v5)),
    ([], m [("c", m [("w", int 2), ("a", a), ("d", each (w5 (rel 3 ["a"])))])], at0 (xd (dm [("v", j 2)]))),
    ([], doc (d (each (w5 (c .each [sa, .hole])))), at0 (xd (jl [j 1]))),
    ([], doc (d (each (w5 (c .each [sa, .hole])))), at0 (xd (jl [j 5]))),
    ([], m [("src", m [("w", int 1), ("l", each (m [("v", rel 3 ["w"])]))]),
      ("c", m [("w", int 5), ("d", each (m [("w", int 6), ("x", p ["src", "l"])]))])],
      at0 (xd (jl [dm [("v", j 6)]]))),
    ([], m [("src", m [("w", int 1), ("l", each (m [("v", rel 3 ["w"])]))]),
      ("c", m [("w", int 5), ("d", each (m [("w", int 6), ("x", p ["src", "l"])]))])],
      at0 (xd (jl [v1]))),
    ([], doc (d (each (sp [("m", m [("w", int 5)])] (bare sa)))), at0 (dm [("m", xd v5)])),
    ([], doc (d (each (sp [("m", m [("w", int 5)])] (bare sa)))), at0 (dm [("m", xd v1)])),
    ([], doc (d (sp [("m", m [])] (m [("y", each (w5 sa))]))), atK "m" (dm [("y", jl [xd v5])])),
    ([], doc (d (sp [("m", m [])] (m [("y", each (w5 sa))]))), atK "m" (dm [("y", jl [xd v1])])),
    ([], m [("src", hide src), ("c", d (each (w5 sa)))], at0 (xd v5)),
    ([], m [("src", hide src), ("c", d (each (w5 sa)))], at0 (xd v1)),
    ([], doc (d (each (mo [("w", false, int 5), ("x", true, sa)]))), at0 (xd v5)),
    ([], doc (d (each (m [("w", .integer), ("x", sa)]))), dm []),
    ([], doc (d (each (m [("w", .integer), ("x", sa)]))), at0 (dm [("w", j 7), ("x", dm [("v", j 7)])])),
    ([], doc (d (each (m [("w", .integer), ("x", sa)]))), at0 (dm [("w", j 7), ("x", v1)])),
    ([], doc (d (sp [] (m [("w", .integer), ("x", sa)]))), atK "m" (dm [("w", j 7), ("x", dm [("v", j 7)])])),
    ([], doc (d (sp [] (m [("w", .integer), ("x", sa)]))), atK "m" (dm [("w", j 7), ("x", v1)])),
    ([], m [("c", d (each (w5 a)))], at0 (xd v5)),
    ([], doc (d (w5 sa)), dm [("c", dm [("d", xd v5)])]), ([], doc (d (w5 sa)), dm [("c", dm [("d", xd v1)])]),
    ([], doc (wd (bare sa)), dm []),
    ([], doc (wd (each (bare (p ["src", "a", "v"])))), at0 (xd (j 1))),
    ([], doc (wd (each (bare (p ["src", "a", "v"])))), at0 (xd (j 2))),
    ([], m [("w", int 1), ("src", hide a), ("xs", each (w5 (p ["src"])))], dm [("xs", jl [xd v5])]),
    ([], m [("w", int 1), ("src", hide a), ("xs", each (w5 (p ["src"])))], dm [("xs", jl [xd v1])]),
    ([], m [("src", m [("w", int 1), ("a", m [("v", hide (rel 2 ["w"])), ("u", int 2)])]), ("c", d (each (w5 sa)))],
      at0 (xd (dm [("u", j 2), ("v", j 5)]))),
    ([("T", hide T)], m [("c", d (each (bare (w2 (.alias "T")))))], at0 (xd (q (j 2))))]

set_option maxRecDepth 8192 in
theorem templateCopyCases_checkable : ∀ c ∈ templateCopyCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem template_copy_verdict_exact : ∀ c ∈ templateCopyCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (templateCopyCases_checkable c hc).1 (templateCopyCases_checkable c hc).2 v

/-- The same where the template is a `filter`'s condition or holds a
selection, and for `key()`, which reads where its instance stands
whatever reaches it. A condition that is a path to a map whose relative
path climbs out of the member, read from where the filter stands, in
the document and in an `each`; one whose relative path stays in the
member, which names nothing there, so no member is kept; and a `match`
in a template whose result is the path. Then a path in the template of
an `each` and of a `pack` to a `key()`, and to a `key(2)`, each against
the instance's key and the target's, with the template written first
too; a path outside a `pack` to a key its template made, and to the
member that holds it; and what reads alike already: a path in a
template to the map that holds the key, in a spread's template and in
a written member to the key, and a plain path to it. Last, a key met
with a string, which the copy meets too, so the document is an error
where the copy's key is another, in either order, written either way
round, in a `pack` and through a key a generator made, and stands
where the copy's key is the same. -/
def templateCopyCallCases : List (Decls × Val × Data) :=
  let each (t : Val) : Val := c .each [lst [int 1], t]
  let two : Val := lst [m [("v", int 2)], m [("v", int 1)]]
  let at0 (x : Data) : Data := dm [("c", dm [("d", jl [x])])]
  let ks (v : Val) : Val := m [("a", m [("n", v)])]
  let n : Val := p ["src", "a", "n"]
  let xs (x : Data) : Data := dm [("xs", x)]
  let v (s : String) : Data := dm [("v", js s)]
  let made : Val := c .pack [p ["n"], m [("k", .keyUp 1)]]
  [([], m [("src", m [("a", m [("v", rel 3 ["w"])])]), ("w", int 9),
      ("c", m [("w", int 2), ("d", .filter two (p ["src", "a"]))])], dm [("c", dm [("d", jl [dm [("v", j 2)]])])]),
    ([], m [("src", m [("a", m [("v", rel 3 ["w"])])]), ("w", int 9),
      ("c", m [("w", int 2), ("d", .filter two (p ["src", "a"]))])], dm [("c", dm [("d", jl [dm [("v", j 1)]])])]),
    ([], m [("src", m [("a", m [("v", rel 3 ["w"])])]), ("w", int 9),
      ("c", m [("d", each (m [("w", int 2), ("y", .filter two (p ["src", "a"]))]))])],
      at0 (dm [("y", jl [dm [("v", j 2)]])])),
    ([], m [("src", m [("w", int 1), ("a", m [("v", rel 2 ["w"])])]),
      ("c", m [("w", int 2), ("d", .filter two (p ["src", "a"]))])], dm [("c", dm [("d", jl [])])]),
    ([], m [("src", m [("w", int 1), ("a", m [("v", rel 2 ["w"])])]),
      ("c", m [("d", each (m [("w", int 5), ("x", .select (int 1) [(int 1, p ["src", "a"])] none)]))])],
      at0 (dm [("x", dm [("v", j 5)])])),
    ([], m [("src", ks (.keyUp 1)), ("xs", each (m [("v", n)]))], xs (jl [v "0"])),
    ([], m [("src", ks (.keyUp 1)), ("xs", each (m [("v", n)]))], xs (jl [v "a"])),
    ([], m [("xs", each (m [("v", n)])), ("src", ks (.keyUp 1))], xs (jl [v "0"])),
    ([], m [("xs", each (m [("v", n)])), ("src", ks (.keyUp 1))], xs (jl [v "a"])),
    ([], m [("src", ks (.keyUp 1)), ("xs", c .pack [lst [str "k"], m [("v", n)]])], xs (dm [("k", v "k")])),
    ([], m [("src", ks (.keyUp 1)), ("xs", c .pack [lst [str "k"], m [("v", n)]])], xs (dm [("k", v "a")])),
    ([], m [("src", ks (.keyUp 2)), ("xs", each (m [("v", n)]))], xs (jl [v "xs"])),
    ([], m [("src", ks (.keyUp 2)), ("xs", each (m [("v", n)]))], xs (jl [v "src"])),
    ([], m [("n", lst [str "a"]), ("d", made), ("e", p ["d", "a", "k"])], dm [("e", js "")]),
    ([], m [("n", lst [str "a"]), ("d", made), ("e", p ["d", "a", "k"])], dm [("e", js "a")]),
    ([], m [("e", p ["d", "a", "k"]), ("n", lst [str "a"]), ("d", made)], dm [("e", js "")]),
    ([], m [("e", p ["d", "a", "k"]), ("n", lst [str "a"]), ("d", made)], dm [("e", js "a")]),
    ([], m [("n", lst [str "a"]), ("d", made), ("e", p ["d", "a"])], dm [("e", dm [("k", js "e")])]),
    ([], m [("src", ks (.keyUp 1)), ("xs", each (m [("v", p ["src", "a"])]))], xs (jl [dm [("v", dm [("n", js "v")])]])),
    ([], m [("src", ks (.keyUp 1)),
      ("t", .map [("m", false, m [])] (some (m [("v", n)])) false)], dm [("t", dm [("m", v "m")])]),
    ([], m [("src", ks (.keyUp 1)), ("t", m [("m", m [("v", n)])])], dm [("t", dm [("m", v "m")])]),
    ([], m [("src", ks (.keyUp 1)), ("x", n)], dm [("x", js "")]),
    ([], m [("src", ks (.meet (.keyUp 1) (str "a"))), ("xs", each (m [("v", n)]))], dm []),
    ([], m [("xs", each (m [("v", n)])), ("src", ks (.meet (.keyUp 1) (str "a")))], dm []),
    ([], m [("src", ks (.meet (.keyUp 1) (str "a"))), ("t", m [("a", m [("v", n)])])], dm [("t", dm [("a", v "a")])]),
    ([], m [("n", lst [str "a"]), ("d", c .pack [p ["n"], m [("k", .meet (.keyUp 1) (str "a"))]]),
      ("e", p ["d", "a", "k"])], dm []),
    ([], m [("src", ks (.meet (.keyUp 1) (str "a"))), ("xs", c .pack [lst [str "k"], m [("v", n)]])], dm []),
    ([], m [("src", ks (.meet (str "a") (.keyUp 1))), ("xs", each (m [("v", n)]))], dm [])]

/-- Decision 27: a template in `copy()`'s argument is read at each member
of the copy. A `match` over `key(1)` whose result is taken by no pattern
and by the pattern that is the member's key, against no data, a member
the data adds and a value the result refuses; the same in a list, a level
down, in a `copy` of a `copy` and in a `copy` of a `type`; a bare
`key(1)`; a relative path; and a `match` whose taken result reads the
place it stands at, an error whatever the data is. -/
def copyArgTemplateCases : List (Decls × Val × Data) :=
  let cp (v : Val) : Val := c .copy [v]
  let x (v : Val) : Val := m [("x", v)]
  let body (b : Val) : Val := .map [("r", false, m [("c", int 2)])] (some (m [("b", b)])) false
  let q (k : String) (t : Val := int 5) : Val := .select (.keyUp 1) [(str k, t)] (some (int 1))
  let xd (d : Data) : Data := dm [("x", d)]
  let bd (k : String) (d : Data) : Data := dm [(k, dm [("b", d)])]
  let four (S : Val) (f : Data → Data) (k : String) (good bad : Data) : List (Decls × Val × Data) :=
    [([], S, dm []), ([], S, xd (f (bd k good))), ([], S, xd (f (bd k bad))), ([], S, xd (f (dm [("s", dm [])])))]
  let cyc : Val := m [("x", cp (body (q "r" (p ["y"])))), ("y", c .maybe [p ["x", "r", "b"]]), ("k", .integer)]
  four (x (cp (body (q "q")))) id "r" (j 1) (j 5) ++
  four (x (cp (body (q "r")))) id "r" (j 5) (j 1) ++
  four (x (cp (body (q "s")))) id "s" (j 5) (j 1) ++
  four (x (cp (m [("w", body (q "q"))]))) (fun d => dm [("w", d)]) "r" (j 1) (j 5) ++
  four (x (cp (cp (body (q "q"))))) id "r" (j 1) (j 5) ++
  four (x (cp (type (body (q "q"))))) id "r" (j 1) (j 5) ++
  four (x (cp (body (.keyUp 1)))) id "r" (js "r") (js "s") ++
  four (x (cp (body (rel 1 ["c"])))) id "r" (j 2) (j 4) ++
  (let l : Val := x (cp (.list [m []] (some (m [("b", q "0")])) false))
   [([], l, dm []), ([], l, xd (jl [dm [("b", j 5)]])), ([], l, xd (jl [dm [("b", j 1)]])),
    ([], l, xd (jl [dm [], dm [("b", j 1)]]))]) ++
  [([], cyc, dm []), ([], cyc, dm [("k", j 2)])]

/-- The rows of a template's copies, with their header. -/
def pathRowsTemplateCopy : IO Unit := do
  IO.println "# A use a template holds reads as a copy standing at each instance (ruling 106,"
  IO.println "# #1105), in rows ti0 on: a path in the template of an `each`, a `pack` or a"
  IO.println "# spread to a map that reads its own place, and a use of a name whose body"
  IO.println "# does, each against the value the copy reads at the instance and the one the"
  IO.println "# place holds; with no place to read there the document is an error, as the"
  IO.println "# plain copy is. Rows tk0 on are the same for a `filter`'s condition and a"
  IO.println "# `match` in a template, and for `key()`: a path in a template to a key, and"
  IO.println "# one outside to a key a generator made, read the key where the copy stands."
  pathRows "ti" templateCopyCases
  pathRows "tk" templateCopyCallCases
  IO.println "# Rows cg0 on hold a template in the argument of `copy()`, read at each member"
  IO.println "# of the copy (decision 27): a `match` over `key(1)`, alone, in a list, a level"
  IO.println "# down, in a `copy` of a `copy` and of a `type`, `key(1)` itself, a relative"
  IO.println "# path, and a `match` whose taken result reads its own place, an error."
  pathRows "cg" copyArgTemplateCases
