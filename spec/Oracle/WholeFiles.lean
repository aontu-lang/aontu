import Oracle.Base

/-! The oracle's cases for a file read whole where it lands: its declarations and destructures read in it (ruling 36). -/

open Aontu
open Case

/-- A file is whole where it lands (ruling 36): the document of #842, a
file that takes a name with a destructure at its top, loaded under a key
and at the top; a file whose bodies read `$`, one through another, under
a key beside a member of the same key in the entry document, two keys
down, at the top, as a spread's template with two members, and copied
out of where it landed (`Decls.rootNamesIn`); two files that declare one
name; a name the entry document declares, which a file can't read, and
a name a file declares, which the entry document can't; a body nothing
uses whose `$` path names nothing, which nothing reads; a body reading
`$$`; and a name a file takes from another whose body reads `$`. Each
document comes with the data the definition generates and with data it
refuses. -/
def wholeFileCases : List (Decls × Val × Data) :=
  let take (s : String) (names : List String) : Val := .call .load (.lit (.str s) :: names.map str)
  let Lib := fx "whole_lib.aontu"
  let C := fx "whole_c.aontu"
  let D := fx "whole_decl.aontu"
  let T := fx "whole_tpl.aontu"
  let N1 := fx "whole_n1.aontu"
  let N2 := fx "whole_n2.aontu"
  let Fr := fx "whole_free.aontu"
  let U := fx "whole_unused.aontu"
  let G := fx "whole_global.aontu"
  let Ex := fx "whole_ex.aontu"
  let Tk := fx "whole_take.aontu"
  let F : Decls :=
    Decls.ofSource Lib [("A", .integer)] (m [("k", int 0)]) ["A"] ++
    Decls.ofSource C [] (.meet (take "./whole_lib.aontu" ["A", "A"]) (m [("x", .meet (.alias "A") (int 5))])) ++
    Decls.ofSource D [("B", p ["k"]), ("C", m [("z", .alias "B")])]
      (m [("k", int 1), ("x", .alias "B"), ("y", .alias "C")]) ++
    Decls.ofSource T [("B", p ["k"])] (m [("x", .alias "B")]) ++
    Decls.ofSource N1 [("N", int 1)] (m [("a", .alias "N")]) ++
    Decls.ofSource N2 [("N", int 2)] (m [("b", .alias "N")]) ++
    Decls.ofSource Fr [] (m [("a", .alias "N")]) ++
    Decls.ofSource U [("U", p ["zz"])] (m [("k", int 1)]) ++
    Decls.ofSource G [("G", .path [.global, .key "top"])] (m [("x", .alias "G")]) ++
    Decls.ofSource Ex [("E", p ["k"])] (m [("k", int 3)]) ["E"] ++
    Decls.ofSource Tk [] (.meet (take "./whole_ex.aontu" ["E", "E"]) (m [("x", .alias "E")]))
  let c5 : Data := dm [("k", j 0), ("x", j 5)]
  let dd : Data := dm [("k", j 1), ("x", j 1), ("y", dm [("z", j 1)])]
  let tpl : Val := .meet (ms [] (ld T)) (m [("m", m [("k", int 2)]), ("n", m [("k", int 3)])])
  [(F, m [("a", ld C)], dm [("a", c5)]),
    (F, m [("a", ld C)], dm [("a", dm [("x", j 6)])]),
    (F, ld C, c5),
    (F, ld C, dm [("x", .str "five")]),
    (F, m [("k", int 9), ("v", ld D)], dm [("k", j 9), ("v", dd)]),
    (F, m [("k", int 9), ("v", ld D)], dm [("v", dm [("y", dm [("z", j 9)])])]),
    (F, m [("v", ld D)], dm [("v", dd)]),
    (F, m [("v", ld D)], dm [("v", dm [("x", j 2)])]),
    (F, m [("k", int 9), ("w", m [("v", ld D)])], dm [("k", j 9), ("w", dm [("v", dd)])]),
    (F, m [("k", int 9), ("w", m [("v", ld D)])], dm [("w", dm [("v", dm [("x", j 9)])])]),
    (F, ld D, dd),
    (F, ld D, dm [("y", dm [("z", j 2)])]),
    (F, m [("k", int 9), ("s", tpl)],
      dm [("k", j 9), ("s", dm [("m", dm [("k", j 2), ("x", j 2)]), ("n", dm [("k", j 3), ("x", j 3)])])]),
    (F, m [("k", int 9), ("s", tpl)], dm [("s", dm [("n", dm [("x", j 2)])])]),
    (F, m [("k", int 9), ("v", ld D), ("c", p ["v", "x"]), ("d", p ["v", "y"])],
      dm [("c", j 1), ("d", dm [("z", j 1)]), ("k", j 9), ("v", dd)]),
    (F, m [("k", int 9), ("v", ld D), ("c", p ["v", "x"]), ("d", p ["v", "y"])], dm [("d", dm [("z", j 9)])]),
    (F, m [("p", ld N1), ("q", ld N2)], dm [("p", dm [("a", j 1)]), ("q", dm [("b", j 2)])]),
    (F, m [("p", ld N1), ("q", ld N2)], dm [("q", dm [("b", j 1)])]),
    (("N", int 5) :: F, m [("p", ld Fr)], dm []),
    (F, m [("p", ld N1), ("q", .alias "N")], dm []),
    (F, m [("v", ld U)], dm [("v", dm [("k", j 1)])]),
    (F, m [("v", ld U)], dm [("v", dm [("k", j 2)])]),
    (F, m [("top", int 7), ("v", ld G)], dm [("top", j 7), ("v", dm [("x", j 7)])]),
    (F, m [("top", int 7), ("v", ld G)], dm [("v", dm [("x", j 1)])]),
    (F, m [("k", int 9), ("t", ld Tk)], dm [("k", j 9), ("t", dm [("k", j 3), ("x", j 3)])]),
    (F, m [("k", int 9), ("t", ld Tk)], dm [("t", dm [("x", j 9)])])]

/-- The rows of a file read whole where it lands, numbered from wf0, in
`oracle paths`. -/
def wholeFileRows : IO Unit := do
  IO.println "# A file is whole where it lands (ruling 36), in rows wf0 on: the document of"
  IO.println "# #842; a file whose bodies read $, under a key, two keys down, at the top, as a"
  IO.println "# spread's template and copied out; two files that declare one name; names that"
  IO.println "# reach neither way; a body nothing uses; a body reading $$; and a name taken"
  IO.println "# from a file whose body reads $."
  pathRows "wf" wholeFileCases
