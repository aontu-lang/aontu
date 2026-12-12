import Oracle.Base

/-! The oracle's cases for a file read whole where it lands: its declarations and destructures read in it (ruling 36). -/

open Aontu
open Case

/-- A file is whole where it lands (ruling 36): a file that takes a name
with a destructure at its top and uses it, loaded under a key and at the
top; a file whose bodies read `$`, one through another, under a key
beside a member of the same key in the entry document, two keys down,
at the top, and copied out of where it landed (`Decls.rootNamesIn`);
two files that declare one name; a name the entry document declares,
which a file can't read, and a name a file declares, which the entry
document can't; a body reading `$$`; a name a file takes from another
whose body reads `$`; and a body nothing uses whose `$` path names
nothing where its file lands, under a key and at the top, and in the
entry document, read once at its landing (`Decls.landingChecks`), beside
the same body where the landing holds the key it names; and a file whose
body reads `$` as a spread's template, read at each member: two members,
a member whose key comes after the spread, a nested template, a member
that lacks the key, and the file both under a key and as a template in
one document; and a body nothing uses whose `$` path names nothing,
in a file that is a spread's template, read at each member
(`Val.unlanded`, decision 136): a member that holds the key, a member
that lacks it in the schema, an `error`, and in the data alone,
`invalid`, no member at all, a nested template, and the file as
`each`'s template, read at each element. Each document
comes with the data the definition generates and with data it
refuses. -/
def wholeFileCases : List (Decls × Val × Data) :=
  let take (s : String) (names : List String) : Val := .call .load (.lit (.str s) :: names.map str)
  let Lib := fx "whole_lib.aontu"
  let C := fx "whole_c.aontu"
  let D := fx "whole_decl.aontu"
  let N1 := fx "whole_n1.aontu"
  let N2 := fx "whole_n2.aontu"
  let Fr := fx "whole_free.aontu"
  let G := fx "whole_global.aontu"
  let Ex := fx "whole_ex.aontu"
  let Tk := fx "whole_take.aontu"
  let U := fx "whole_unused.aontu"
  let T := fx "whole_tpl.aontu"
  let F : Decls :=
    Decls.ofSource Lib [("A", .integer)] (m [("k", int 0)]) ["A"] ++
    Decls.ofSource C [] (.meet (take "./whole_lib.aontu" ["A", "A"]) (m [("x", .meet (.alias "A") (int 5))])) ++
    Decls.ofSource D [("B", p ["k"]), ("C", m [("z", .alias "B")])]
      (m [("k", int 1), ("x", .alias "B"), ("y", .alias "C")]) ++
    Decls.ofSource N1 [("N", int 1)] (m [("a", .alias "N")]) ++
    Decls.ofSource N2 [("N", int 2)] (m [("b", .alias "N")]) ++
    Decls.ofSource Fr [] (m [("a", .alias "N")]) ++
    Decls.ofSource G [("G", .path [.global, .key "top"])] (m [("x", .alias "G")]) ++
    Decls.ofSource Ex [("E", p ["k"])] (m [("k", int 3)]) ["E"] ++
    Decls.ofSource Tk [] (.meet (take "./whole_ex.aontu" ["E", "E"]) (m [("x", .alias "E")])) ++
    Decls.ofSource U [("U", p ["zz"])] (m [("k", int 1)]) ++
    Decls.ofSource T [("B", p ["k"])] (m [("x", .alias "B")])
  let c5 : Data := dm [("k", j 0), ("x", j 5)]
  let tpl : Val := .meet (ms [] (ld T)) (m [("m", m [("k", int 2)]), ("n", m [("k", int 3)])])
  let late : Val := .meet (m [("k", int 9), ("s", ms [] (ld T))]) (m [("s", m [("m", m [("k", int 4)])])])
  let nest : Val := m [("k", int 9), ("s", .meet (ms [] (ms [] (ld T))) (m [("a", m [("m", m [("k", int 2)])])]))]
  let bare : Val := m [("k", int 9), ("s", .meet (ms [] (ld T)) (m [("m", m [])]))]
  let both : Val := m [("k", int 9), ("v", .meet (m [("k", int 5)]) (ld T)),
    ("s", .meet (ms [] (ld T)) (m [("m", m [("k", int 2)])]))]
  let dd : Data := dm [("k", j 1), ("x", j 1), ("y", dm [("z", j 1)])]
  let ut (w : Val) : Val := m [("t", .meet (ms [] (ld U)) w)]
  let un (w : Val) : Val := m [("t", .meet (ms [] (ms [] (ld U))) w)]
  let ue (l : List Val) (w : Val) : Val := m [("x", .call .each [lst l, .meet (ld U) w])]
  let uz : Data := dm [("k", j 1), ("zz", j 2)]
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
    (F, m [("k", int 9), ("v", ld D), ("c", p ["v", "x"]), ("d", p ["v", "y"])],
      dm [("c", j 1), ("d", dm [("z", j 1)]), ("k", j 9), ("v", dd)]),
    (F, m [("k", int 9), ("v", ld D), ("c", p ["v", "x"]), ("d", p ["v", "y"])], dm [("d", dm [("z", j 9)])]),
    (F, m [("p", ld N1), ("q", ld N2)], dm [("p", dm [("a", j 1)]), ("q", dm [("b", j 2)])]),
    (F, m [("p", ld N1), ("q", ld N2)], dm [("q", dm [("b", j 1)])]),
    (("N", int 5) :: F, m [("p", ld Fr)], dm []),
    (F, m [("p", ld N1), ("q", .alias "N")], dm []),
    (F, m [("top", int 7), ("v", ld G)], dm [("top", j 7), ("v", dm [("x", j 7)])]),
    (F, m [("top", int 7), ("v", ld G)], dm [("v", dm [("x", j 1)])]),
    (F, m [("k", int 9), ("t", ld Tk)], dm [("k", j 9), ("t", dm [("k", j 3), ("x", j 3)])]),
    (F, m [("k", int 9), ("t", ld Tk)], dm [("t", dm [("x", j 9)])]),
    (F, m [("v", ld U)], dm [("v", dm [("k", j 1)])]),
    (F, m [("v", ld U)], dm [("v", dm [("k", j 2)])]),
    (F, ld U, dm [("k", j 1)]),
    (("U", p ["zz"]) :: F, m [("k", int 1)], dm [("k", j 1)]),
    (("U", p ["zz"]) :: F, m [("k", int 1)], dm [("k", j 2)]),
    (F, m [("v", .meet (ld U) (m [("zz", int 3)]))], dm [("v", dm [("k", j 1), ("zz", j 3)])]),
    (F, m [("v", .meet (ld U) (m [("zz", int 3)]))], dm [("v", dm [("zz", j 4)])]),
    (F, m [("k", int 9), ("s", tpl)],
      dm [("k", j 9), ("s", dm [("m", dm [("k", j 2), ("x", j 2)]), ("n", dm [("k", j 3), ("x", j 3)])])]),
    (F, m [("k", int 9), ("s", tpl)], dm [("s", dm [("n", dm [("x", j 2)])])]),
    (F, late, dm [("k", j 9), ("s", dm [("m", dm [("k", j 4), ("x", j 4)])])]),
    (F, late, dm [("s", dm [("m", dm [("x", j 9)])])]),
    (F, nest, dm [("k", j 9), ("s", dm [("a", dm [("m", dm [("k", j 2), ("x", j 2)])])])]),
    (F, nest, dm [("s", dm [("a", dm [("m", dm [("x", j 9)])])])]),
    (F, bare, dm [("k", j 9), ("s", dm [("m", dm [])])]),
    (F, bare, dm [("s", dm [("m", dm [("k", j 5), ("x", j 5)])])]),
    (F, both, dm [("k", j 9), ("s", dm [("m", dm [("k", j 2), ("x", j 2)])]), ("v", dm [("k", j 5), ("x", j 5)])]),
    (F, both, dm [("s", dm [("m", dm [("x", j 5)])])]),
    (F, ut (m [("m", m [("zz", int 2)])]), dm [("t", dm [("m", uz)])]),
    (F, ut (m [("m", m [("zz", int 2)])]), dm [("t", dm [("m", dm [("k", j 5), ("zz", j 2)])])]),
    (F, ut (m [("m", m [("k", int 1)])]), dm [("t", dm [("m", dm [("k", j 1)])])]),
    (F, ut (m [("m", m [("zz", int 2)]), ("n", m [])]), dm [("t", dm [("m", uz), ("n", dm [("k", j 1)])])]),
    (F, m [("t", ms [] (ld U))], dm [("t", dm [])]),
    (F, m [("t", ms [] (ld U))], dm [("t", dm [("m", uz)])]),
    (F, m [("t", ms [] (ld U))], dm [("t", dm [("m", dm [("k", j 1)])])]),
    (F, un (m [("a", m [("m", m [("zz", int 2)])])]), dm [("t", dm [("a", dm [("m", uz)])])]),
    (F, un (m [("a", m [("m", m [("k", int 1)])])]), dm [("t", dm [("a", dm [("m", dm [("k", j 1)])])])]),
    (F, ue [int 1] (m [("zz", .hole)]), dm [("x", .list [dm [("k", j 1), ("zz", j 1)]])]),
    (F, ue [int 1] (m [("a", .hole)]), dm [("x", .list [dm [("a", j 1), ("k", j 1)]])]),
    (F, m [("x", .call .each [lst [], ld U])], dm [("x", .list [])])]

/-- The rows of a file read whole where it lands, numbered from wf0, in
`oracle paths`. -/
def wholeFileRows : IO Unit := do
  IO.println "# A file is whole where it lands (ruling 36), in rows wf0 on: a file that takes"
  IO.println "# a name with a destructure and uses it; a file whose bodies read $, under a key,"
  IO.println "# two keys down, at the top and copied out; two files that declare one name;"
  IO.println "# names that reach neither way; a body reading $$; a name taken from a file"
  IO.println "# whose body reads $; and a body nothing uses whose $ path names nothing where"
  IO.println "# its file lands, or in the entry document, an error since it is read once at"
  IO.println "# its landing (decision 135), beside one whose landing holds the key; and a"
  IO.println "# file whose body reads $ as a spread's template, read at each member: two"
  IO.println "# members, a key after the spread, a nested template, a member lacking the key"
  IO.println "# and one file both under a key and a template; and a body nothing uses whose $"
  IO.println "# path names nothing, in a file that is a spread's template, read at each"
  IO.println "# member (decision 136): a member lacking the key in the schema is an error, in"
  IO.println "# the data alone invalid, and no member no error; a nested template; and the"
  IO.println "# file as each's template, read at each element."
  pathRows "wf" wholeFileCases
