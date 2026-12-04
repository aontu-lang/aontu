import Oracle.Base

/-! The oracle's cases for `$`, the root of the source it's written in, and `$$`, the global root. -/

open Aontu
open Case

/-- A path from `$` in a source reads the source's own root where it
lands, and one from `$$` the entry document's root (`Val.rootAt`): the
source at the root, under a key beside a member of the same key in the
entry document, met with a member that reads the entry document, two
keys down, in a list and met with a map; `$$` in the entry document,
where it is `$`, and in a source, at the root, under a key and naming
nothing; a source that loads another under a key; a source as a
spread's template, read at each member, and one that writes a template
of its own; a copy of a value out of the landed source, which keeps
reading where it landed (`Val.anchored`), and a module's hidden
defaults read through such a copy; and a source's `$` in an `each`
template and in a list. Each document comes with the data the
definition generates and with data it refuses. -/
def rootPathCases : List (Decls × Val × Data) :=
  let P := fx "root_part.aontu"
  let G := fx "root_global.aontu"
  let O := fx "root_outer.aontu"
  let I := fx "root_inner.aontu"
  let Tp := fx "root_tpl.aontu"
  let Mb := fx "root_member.aontu"
  let Ti := fx "root_tplin.aontu"
  let Dp := fx "root_deep.aontu"
  let Md := fx "root_module.aontu"
  let E := fx "rootpath_each.aontu"
  let L := fx "rootpath_list.aontu"
  let gp (ks : List String) : Val := .path (.global :: ks.map .key)
  let F : Decls :=
    [("@" ++ P, m [("a", int 1), ("b", p ["a"]), ("c", rel 1 ["a"])]),
      ("@" ++ G, m [("a", int 1), ("b", p ["a"]), ("d", gp ["a"])]),
      ("@" ++ O, m [("k", int 5), ("in", ld "./root_inner.aontu"), ("r", p ["in", "q"]), ("s", p ["k"])]),
      ("@" ++ I, m [("q", p ["p"]), ("p", int 7), ("t", gp ["top"])]),
      ("@" ++ Tp, m [("b", p ["a"]), ("c", rel 1 ["a"])]),
      ("@" ++ Mb, m [("x", m [("a", p ["k"])]), ("b", p ["k"])]),
      ("@" ++ Ti, .meet (m [("a", int 1), ("s", ms [] (m [("b", p ["a"])]))]) (m [("s", m [("m", m [])])])),
      ("@" ++ Dp, m [("x", m [("y", m [("z", p ["a"])])]), ("a", int 1)]),
      ("@" ++ Md, m [("defaults", hide (m [("port", int 8080)])),
        ("spec", m [("name", .string), ("port", p ["defaults", "port"])])]),
      ("@" ++ E, m [("n", int 5), ("l", .call .each [lst [int 1, int 2], m [("v", p ["n"])]])]),
      ("@" ++ L, m [("a", int 1), ("l", lst [p ["a"], m [("x", p ["a"])]])])]
  let part : Data := dm [("a", j 1), ("b", j 1), ("c", j 1)]
  let deep (z : ℤ) (h : IntegerLeaf z := by decide) : Data := dm [("y", dm [("z", .integer z h)])]
  let tpl : Val := .meet (ms [] (ld Tp)) (m [("m", m [("a", int 2)]), ("n", m [("a", int 3)])])
  let mbr : Val := .meet (ms [] (ld Mb)) (m [("m", m [("k", int 1)]), ("n", m [("k", int 2)])])
  let mbrOut (na : ℤ) (h : IntegerLeaf na := by decide) : Data :=
    dm [("m", dm [("b", j 1), ("k", j 1), ("x", dm [("a", j 1)])]),
      ("n", dm [("b", j 2), ("k", j 2), ("x", dm [("a", .integer na h)])])]
  let svc : Val := m [("lib", hide (ld Md)), ("svc", .meet (p ["lib", "spec"]) (m [("name", str "checkout")]))]
  [(F, ld P, part),
    (F, ld P, dm [("b", j 2)]),
    (F, m [("v", ld P)], dm [("v", part)]),
    (F, m [("v", ld P)], dm [("v", dm [("b", j 2)])]),
    (F, m [("a", int 9), ("v", ld P)], dm [("a", j 9), ("v", part)]),
    (F, m [("a", int 9), ("v", ld P)], dm [("v", dm [("b", j 9)])]),
    (F, m [("a", int 9), ("v", .meet (ld P) (m [("e", p ["a"])]))],
      dm [("a", j 9), ("v", dm [("a", j 1), ("b", j 1), ("c", j 1), ("e", j 9)])]),
    (F, m [("a", int 9), ("v", .meet (ld P) (m [("e", p ["a"])]))], dm [("v", dm [("e", j 1)])]),
    (F, m [("w", m [("v", ld P)])], dm [("w", dm [("v", part)])]),
    (F, m [("w", m [("v", ld P)])], dm [("w", dm [("v", dm [("b", j 2)])])]),
    (F, m [("w", lst [ld P])], dm [("w", jl [part])]),
    (F, m [("w", lst [ld P])], dm [("w", jl [dm [("b", j 2)]])]),
    (F, m [("a", int 5), ("v", .meet (m [("x", int 1)]) (ld P))],
      dm [("a", j 5), ("v", dm [("x", j 1), ("a", j 1), ("b", j 1), ("c", j 1)])]),
    (F, m [("a", int 5), ("v", .meet (m [("x", int 1)]) (ld P))], dm [("v", dm [("b", j 5)])]),
    ([], m [("a", int 1), ("b", p ["a"]), ("c", gp ["a"])], dm [("a", j 1), ("b", j 1), ("c", j 1)]),
    ([], m [("a", int 1), ("b", p ["a"]), ("c", gp ["a"])], dm [("c", j 2)]),
    (F, m [("a", int 9), ("v", ld G)], dm [("a", j 9), ("v", dm [("a", j 1), ("b", j 1), ("d", j 9)])]),
    (F, m [("a", int 9), ("v", ld G)], dm [("v", dm [("d", j 1)])]),
    (F, m [("v", ld G)], dm []),
    (F, ld G, dm [("a", j 1), ("b", j 1), ("d", j 1)]),
    (F, ld G, dm [("d", j 2)]),
    (F, m [("top", int 1), ("w", ld O)],
      dm [("top", j 1), ("w", dm [("k", j 5), ("in", dm [("q", j 7), ("p", j 7), ("t", j 1)]), ("r", j 7), ("s", j 5)])]),
    (F, m [("top", int 1), ("w", ld O)], dm [("w", dm [("s", j 1)])]),
    (F, .meet (m [("top", int 1)]) (ld O),
      dm [("top", j 1), ("k", j 5), ("in", dm [("q", j 7), ("p", j 7), ("t", j 1)]), ("r", j 7), ("s", j 5)]),
    (F, .meet (m [("top", int 1)]) (ld O), dm [("in", dm [("t", j 2)])]),
    (F, m [("a", int 0), ("s", tpl)],
      dm [("a", j 0), ("s", dm [("m", dm [("a", j 2), ("b", j 2), ("c", j 2)]), ("n", dm [("a", j 3), ("b", j 3), ("c", j 3)])])]),
    (F, m [("a", int 0), ("s", tpl)], dm [("s", dm [("m", dm [("b", j 0)])])]),
    (F, m [("s", mbr)], dm [("s", mbrOut 2)]),
    (F, m [("s", mbr)], dm [("s", mbrOut 1)]),
    (F, m [("a", int 0), ("v", ld Ti)], dm [("a", j 0), ("v", dm [("a", j 1), ("s", dm [("m", dm [("b", j 1)])])])]),
    (F, m [("a", int 0), ("v", ld Ti)], dm [("v", dm [("s", dm [("m", dm [("b", j 0)])])])]),
    (F, m [("v", ld Dp), ("w", p ["v"])], dm [("v", dm [("x", deep 1), ("a", j 1)]), ("w", dm [("x", deep 1), ("a", j 1)])]),
    (F, m [("v", ld Dp), ("w", p ["v"])], dm [("w", dm [("x", deep 2)])]),
    (F, m [("v", ld Dp), ("w", m [("q", p ["v", "x"])])], dm [("v", dm [("x", deep 1), ("a", j 1)]), ("w", dm [("q", deep 1)])]),
    (F, m [("v", ld Dp), ("w", m [("q", p ["v", "x"])])], dm [("w", dm [("q", deep 2)])]),
    (F, m [("v", ld Dp), ("w", m [("a", int 2), ("q", p ["v", "x"])])],
      dm [("v", dm [("x", deep 1), ("a", j 1)]), ("w", dm [("a", j 2), ("q", deep 1)])]),
    (F, m [("v", ld Dp), ("w", m [("a", int 2), ("q", p ["v", "x"])])], dm [("w", dm [("q", deep 2)])]),
    (F, m [("s", mbr), ("w", p ["s", "m"])], dm [("s", mbrOut 2), ("w", dm [("b", j 1), ("k", j 1), ("x", dm [("a", j 1)])])]),
    (F, m [("s", mbr), ("w", m [("q", p ["s", "n", "x"])])], dm [("s", mbrOut 2), ("w", dm [("q", dm [("a", j 2)])])]),
    (F, m [("s", mbr), ("w", m [("q", p ["s", "n", "x"])])], dm [("w", dm [("q", dm [("a", j 1)])])]),
    (F, svc, dm [("svc", dm [("name", .str "checkout"), ("port", j 8080)])]),
    (F, svc, dm [("svc", dm [("name", .str "checkout"), ("port", j 1)])]),
    (F, m [("v", ld E)], dm [("v", dm [("n", j 5), ("l", jl [dm [("v", j 5)], dm [("v", j 5)]])])]),
    (F, m [("v", ld E)], dm [("v", dm [("l", jl [dm [("v", j 5)], dm [("v", j 6)]])])]),
    (F, m [("v", ld L)], dm [("v", dm [("a", j 1), ("l", jl [j 1, dm [("x", j 1)]])])]),
    (F, m [("v", ld L)], dm [("v", dm [("l", jl [j 1, dm [("x", j 2)]])])])]

/-- The rows of `$` and `$$`, numbered from rp0, in `oracle paths`. -/
def rootPathRows : IO Unit := do
  IO.println "# A path from $ in a source reads the source's own root where it lands, and one"
  IO.println "# from $$ the entry document's root, in rows rp0 on: a source at the root, under"
  IO.println "# a key, two keys down and in a list; $$ in the entry document and in a source; a"
  IO.println "# source that loads another; a source as a spread's template; a copy out of a"
  IO.println "# landed source, which keeps reading where it landed; and a source's $ in an each"
  IO.println "# template and in a list."
  pathRows "rp" rootPathCases
