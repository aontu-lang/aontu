import Oracle.Base

/-! The oracle's cases for a check that waits for the data (ruling 163). -/

open Aontu
open Case

/-- Ruling 163: a check whose argument is or holds a path to a field with
no value yet waits for the data, wherever the schema writes it. Each
shape stands against data that gives the field a value the check admits
and one it refuses, and against data that leaves the field out: a bound
beside a kind, alone and beside a value; in a type, a hidden map, a name,
a template of a map and of a list, an arm of a choice and beside a
default; under an absolute path; each bound, `neq` over two paths and
over a list; a size, and the counts of `contains` and `nof`; a check
inside a trial; a path to a string, a path and a choice, with a default
that is a kind and without one, to `any`, a bound and an optional field;
through a call; and a check over a check that waits. Then what no data
can mend, an error or a refusal still; then a check in a condition, a
result and a pattern; and last a size and a count over an optional field
of each kind. -/
def checkWaitCases : List (Decls × Val × Data) :=
  let r (fs : List (String × Val)) : Val := m [("r", m fs)]
  let i : Val := .integer
  let at_ (k : String) : Val := rel 1 [k]
  let mn (k : String) : Val := bnd .min [at_ k]
  let on (hi : Val) (lo : Val := .integer) : Val := r [("lo", lo), ("hi", hi)]
  let im : Val := .meet i (mn "lo")
  let lh : Val := m [("lo", i), ("hi", im)]
  let d (fs : List (String × Data)) : Data := dm [("r", dm fs)]
  let two (a b : Data) : Data := d [("lo", a), ("hi", b)]
  let hi (b : Data) : Data := d [("hi", b)]
  let or2 (a b : Val) : Val := .or [(0, a), (0, b)]
  let three (ds : Decls) (S : Val) (a b c : Data) : List (Decls × Val × Data) := [(ds, S, a), (ds, S, b), (ds, S, c)]
  let std (S : Val) (ds : Decls := []) : List (Decls × Val × Data) :=
    three ds S (two (j 3) (j 4)) (two (j 3) (j 2)) (hi (j 4))
  let nv (v : Val) (n : Val := .integer) : Val := r [("n", n), ("v", v)]
  let nvs (S : Val) (a b c e f : Data) : List (Decls × Val × Data) :=
    three [] S (d [("n", a), ("v", b)]) (d [("n", c), ("v", e)]) (d [("v", f)])
  let none_ (S : Val) : List (Decls × Val × Data) := [([], S, dm [])]
  std (on im) ++ [([], on im, dm []), ([], on im, d [("lo", j 3)])] ++
  std (on (mn "lo")) ++
  three [] (on (.meet (int 5) (mn "lo"))) (two (j 3) (j 5)) (d [("lo", j 7)]) (hi (j 5)) ++
  std (m [("T", type lh), ("r", p ["T"])]) ++ std (m [("T", hide lh), ("r", p ["T"])]) ++
  std (m [("r", .alias "T")]) [("T", lh)] ++
  three [] (m [("r", tmpl lh)]) (d [("a", dm [("lo", j 3), ("hi", j 4)])]) (d [("a", dm [("lo", j 3), ("hi", j 2)])])
    (d [("a", dm [("hi", j 4)])]) ++
  three [] (m [("r", .list [] (some lh) false)]) (dm [("r", jl [dm [("lo", j 3), ("hi", j 4)]])])
    (dm [("r", jl [dm [("lo", j 3), ("hi", j 4)], dm [("lo", j 3), ("hi", j 2)]])]) (dm [("r", jl [dm [("hi", j 4)]])]) ++
  std (m [("r", or2 lh .string)]) ++ std (on (or2 im (str "none"))) ++
  std (on (.or [(1, int 9), (0, im)])) ++
  three [] (m [("lo", i), ("r", m [("hi", .meet i (bnd .min [p ["lo"]]))])])
    (dm [("lo", j 3), ("r", dm [("hi", j 4)])]) (dm [("lo", j 3), ("r", dm [("hi", j 2)])]) (dm [("r", dm [("hi", j 4)])]) ++
  [([], m [("T", type lh), ("z", i)], dm [("z", j 1)])] ++
  std (on (.meet i (bnd .above [at_ "lo"]))) ++
  three [] (on (.meet i (bnd .max [at_ "lo"]))) (two (j 3) (j 2)) (two (j 3) (j 4)) (hi (j 2)) ++
  three [] (on (.meet i (bnd .below [at_ "lo"]))) (two (j 3) (j 2)) (two (j 3) (j 3)) (hi (j 2)) ++
  three [] (r [("a", i), ("b", i), ("v", .meet i (bnd .neq [at_ "a", at_ "b"]))])
    (d [("a", j 1), ("b", j 2), ("v", j 3)]) (d [("a", j 1), ("b", j 2), ("v", j 2)]) (d [("a", j 1), ("v", j 3)]) ++
  nvs (nv (.meet i (bnd .neq [lst [p ["r", "n"], int 2]]))) (j 1) (j 3) (j 1) (j 1) (j 3) ++
  nvs (nv (.meet i (bnd .mulof [at_ "n"]))) (j 3) (j 6) (j 3) (j 7) (j 6) ++
  nvs (nv (.meet .string (.len (at_ "n")))) (j 2) (js "ab") (j 3) (js "ab") (js "ab") ++
  nvs (nv (.meet .string (.len (at_ "n"))) (or2 (int 2) (int 3))) (j 2) (js "ab") (j 3) (js "ab") (js "ab") ++
  nvs (nv (.meet .string (.len (mn "n")))) (j 2) (js "ab") (j 3) (js "ab") (js "ab") ++
  nvs (nv (.meet (.list [] (some i) false) (.contains (mn "n") (.min (nb 1))))) (j 3) (jl [j 4]) (j 3) (jl [j 2]) (jl [j 4]) ++
  nvs (nv (.meet (.list [] (some i) false) (.contains (int 1) (at_ "n"))) (or2 (int 1) (int 2)))
    (j 1) (jl [j 1]) (j 2) (jl [j 1]) (jl [j 1]) ++
  nvs (nv (.meet i (.nof (int 1) [mn "n", int 1]))) (j 3) (j 4) (j 3) (j 2) (j 4) ++
  nvs (nv (.meet i (.nof (at_ "n") [.min (nb 3), .max (nb 9)])) (or2 (int 1) (int 2))) (j 2) (j 4) (j 1) (j 4) (j 4) ++
  nvs (nv (.meet i (.when (mn "n") (int 5) none))) (j 3) (j 5) (j 3) (j 4) (j 4) ++
  nvs (nv (.meet i (.must (mn "n") "m"))) (j 3) (j 4) (j 3) (j 2) (j 4) ++
  three [] (on (.meet .string (mn "lo")) .string) (two (js "b") (js "c")) (two (js "b") (js "a")) (hi (js "c")) ++
  [([], on (.meet .string (mn "lo")) .pathKind, hi (js "b"))] ++
  std (on im (or2 (int 1) (int 3))) ++ std (on im (or2 i .string)) ++ std (on im .any) ++
  std (on im (.meet i (.min (nb 1)))) ++ std (on im (.or [(1, i), (0, .string)])) ++
  std (m [("r", .map [("lo", true, i), ("hi", false, im)] none false)]) ++
  std (on (.meet i (bnd .min [c .plus [at_ "lo", int 0]]))) ++
  std (on (.meet i (bnd .min [c .add [at_ "lo", int 0]]))) ++
  three [] (r [("lo", i), ("mi", im), ("hi", .meet i (mn "mi"))])
    (d [("lo", j 1), ("mi", j 2), ("hi", j 3)]) (d [("lo", j 1), ("mi", j 2), ("hi", j 1)]) (d [("lo", j 1), ("hi", j 3)]) ++
  three [] (r [("lo", i), ("up", i), ("v", .meet (.meet i (mn "lo")) (bnd .max [at_ "up"]))])
    (d [("lo", j 1), ("up", j 3), ("v", j 2)]) (d [("lo", j 1), ("up", j 3), ("v", j 4)]) (d [("lo", j 1), ("v", j 2)]) ++
  three [] (r [("lo", i), ("p", .string), ("a", mn "lo"), ("hi", .meet i (bnd .neq [at_ "a", at_ "p"]))])
    (dm []) (d [("a", j 1), ("p", js "a"), ("hi", j 2)]) (d [("hi", j 2)]) ++
  three [] (r [("lo", i), ("a", mn "lo"), ("v", .meet .string (.len (at_ "a")))])
    (dm []) (d [("lo", j 1), ("a", j 2), ("v", js "ab")]) (d [("lo", j 1), ("a", j 2), ("v", js "a")]) ++
  [([], on (mn "lo"), hi (js "x")), ([], on (mn "lo"), two (js "a") (j 4)), ([], on (mn "lo") (or2 (int 1) (int 3)), hi (js "x"))] ++
  (three [] (on im .string) (dm []) (two (js "a") (j 4)) (hi (j 4))) ++
  none_ (on im .boolean) ++ none_ (on im .mapKind) ++ none_ (on im (lst [i])) ++ none_ (on im (.lit .null)) ++
  none_ (nv (.meet .string (.len (at_ "n"))) .string) ++ none_ (nv (.meet i (bnd .mulof [at_ "n"])) .string) ++
  none_ (nv (.meet .string (.len (mn "n"))) .string) ++
  none_ (r [("a", i), ("b", .string), ("v", bnd .neq [at_ "a", at_ "b"])]) ++
  none_ (r [("a", i), ("b", .string), ("v", .meet i (bnd .neq [at_ "a", at_ "b"]))]) ++
  none_ (on (.meet (.lit (.bool true)) (mn "lo")) .any) ++ none_ (on (.meet (m []) (mn "lo"))) ++
  none_ (on (.meet (m [("a", i)]) (mn "lo")) .any) ++
  none_ (nv (.meet i (.len (at_ "n")))) ++ 
  none_ (on (.meet i (mn "no"))) ++ none_ (r [("lo", .meet i (mn "hi")), ("hi", im)]) ++ none_ (r [("lo", mn "hi"), ("hi", mn "lo")]) ++
  none_ (on (.meet i (bnd .min [i]))) ++ none_ (on (.meet .string im)) ++
  std (on im (.or [(1, int 1), (0, i)])) ++ std (on (mn "lo") (.or [(1, int 1), (0, i)])) ++
  std (on (.meet i (bnd .min [.alias "lo"]))) [("lo", i)] ++
  std (on (.meet i (.alias "w"))) [("w", bnd .min [p ["r", "lo"]])] ++
  none_ (on (.meet .string (.meet i (mn "lo")))) ++
  std (on (.meet .string (mn "lo")))  ++
  three [] (m [("lo", i), ("l", lst [int 1, int 3]), ("f", .filter (p ["l"]) (bnd .min [p ["lo"]]))]) (dm [])
    (dm [("lo", j 2), ("f", jl [j 3])]) (dm [("lo", j 2), ("f", jl [j 1])]) ++
  three [] (m [("k", i), ("lo", i), ("x", .select (p ["k"]) [(int 1, .meet i (bnd .min [p ["lo"]]))] (some i))])
    (dm []) (dm [("k", j 1), ("lo", j 3), ("x", j 2)]) (dm [("k", j 2), ("lo", j 3), ("x", j 2)]) ++
  three [] (m [("lo", i), ("x", .select (p ["lo"]) [(bnd .min [int 3], int 1)] (some (int 2)))])
    (dm []) (dm [("lo", j 3), ("x", j 1)]) (dm [("lo", j 3), ("x", j 2)]) ++
  (let oc (f : Val → Val) (n : Val) (t : Data) (t2 : Val := .any) : Decls × Val × Data :=
    ([], .map [("n", true, n), ("t", false, .meet t2 (f (p ["n"])))] none false, dm [("t", t)])
   let one := jl [j 1]
   let lf : Val → Val := .len
   let cf : Val → Val := .contains (int 1)
   let nfn : Val → Val := fun c => .nof c [.min (nb 3)]
   let bm : Val := .meet (.min (nb 1)) (.max (nb 3))
   [oc lf .integer one, oc lf .string one, oc lf .any one, oc lf (.min (nb 1)) one, oc lf bm one,
    oc lf (.meet .integer (.min (nb 2))) one, oc lf (or2 (int 1) (int 2)) one, oc lf (or2 .integer .string) one,
    oc lf (.or [(1, .integer), (0, .string)]) one, oc lf (.or [(1, int 1), (0, .integer)]) one,
    oc lf (.must (.min (nb 1)) "m") one, oc lf (.nof (int 1) [int 1]) one, oc lf (.meet .integer (.must (.min (nb 1)) "m")) one,
    oc lf (str "a") one .listKind, oc lf .string one .listKind, oc lf (or2 .string (int 1)) one .listKind,
    oc cf .integer one, oc cf .any one, oc cf .string one, oc cf (.min (nb 1)) one, oc cf (or2 (int 1) (int 2)) one,
    oc nfn .integer (j 4), oc nfn .any (j 4), oc nfn .string (j 4), oc nfn (or2 (int 1) (int 2)) (j 4),
    oc cf (str "a") one, oc nfn (str "a") (j 4), oc (fun v => .nof (bnd .min [v]) [.min (nb 3)]) .string (j 4),
    oc (fun v => or2 (.nof v [int 1]) (int 5)) .string (j 5),
    oc (fun v => .len (bnd .min [v])) .integer one, oc (fun v => .len (bnd .min [v])) .string one,
    oc (fun v => .len (bnd .min [v])) .string one .listKind,
    oc (fun v => bnd .min [v]) .integer (j 1), oc (fun v => bnd .min [v]) (int 1) (j 1), oc (fun v => bnd .min [v]) bm (j 1),
    oc (fun v => .must (bnd .min [v]) "m") .integer (j 1), oc (fun v => .must (.len v) "m") .integer one,
    oc (fun v => .nof (int 1) [.len v]) .any one, oc (fun v => bnd .min [v]) (.must (int 1) "m") (j 1)])

/-- A choice whose arm is a check that waits: an open choice, so the
field has no value while the data gives it none, and takes the arm the
data's value picks. Two such checks that read each other close a cycle,
the schema's error where the members are written side by side. Then
a choice the schema puts beside a check that waits, where the data gives
the field the check reads and where it leaves it out. -/
def waitChoiceCases : List (Decls × Val × Data) :=
  let i : Val := .integer
  let or2 (a b : Val) : Val := .or [(0, a), (0, b)]
  let ln : Val := .len (rel 1 ["a"])
  let b9 : Val := or2 (int 9) ln
  let di : Val := .or [(1, int 1), (0, i)]
  let mb : Val := bnd .min [rel 1 ["b"]]
  let t (a : Val) : Val := tmpl (m [("a", a), ("b", b9)])
  let r (v : Val) : Val := m [("r", v)]
  let e : Data := dm []
  let lh (v : Val) : Val := r (m [("lo", i), ("hi", .meet (bnd .min [rel 1 ["lo"]]) v)])
  let d (l : List (String × Data)) : Data := dm [("r", dm l)]
  [([], r (m [("a", di), ("b", b9)]), e),
   ([], r (m [("a", di), ("b", b9)]), d [("a", j 2)]),
   ([], r (m [("a", di), ("b", b9)]), d [("a", j 2), ("b", js "ab")]),
   ([], r (m [("a", i), ("b", b9)]), e),
   ([], r (m [("a", i), ("b", b9)]), d [("a", j 2)]),
   ([], r (m [("a", i), ("b", b9)]), d [("a", j 2), ("b", js "ab")]),
   ([], r (m [("a", .string), ("b", b9)]), d [("a", js "x")]),
   ([], r (m [("a", or2 mb (int 2)), ("b", b9)]), e),
   ([], r (m [("a", or2 mb (int 2)), ("b", or2 (int 9) (int 9))]), e),
   ([], r (.meet (t di) (m [("k", m [("a", or2 (int 2) (int 3))])])), e),
   ([], r (.meet (t i) (m [("k", m [("a", or2 (int 2) i)])])), dm [("r", dm [("k", dm [("a", j 2), ("b", js "ab")])])]),
   ([], r (.meet (t i) (m [("k", m [("a", int 2)])])), e),
   ([], r (.meet (tmpl (m [("b", .meet i b9)])) (m [("k", m [("a", int 2)])])), e),
   ([], r (m [("a", i), ("b", .meet i b9)]), e), ([], r (m [("a", i), ("b", .meet (.min (nb 9)) b9)]), e),
   ([], r (m [("a", .min (nb 9)), ("b", or2 (int 9) (.meet (int 1) (bnd .min [rel 1 ["a"]])))]), e),
   ([], r (m [("a", i), ("b", or2 (int 9) (.meet (int 1) (bnd .min [rel 1 ["a"]])))]), e),
   ([], r (m [("a", i), ("b", or2 (int 9) (.meet (int 1) (bnd .min [rel 1 ["a"]])))]), d [("a", j 2)]),
   ([], r (m [("a", i), ("b", or2 (int 9) (.meet (int 1) (bnd .min [rel 1 ["a"]])))]), d [("a", j 0)]),
   ([], r (m [("a", .min (nb 9)), ("b", or2 (int 9) (.meet (int 1) (bnd .min [rel 1 ["a"]])))]), d [("a", j 9)]),
   ([], r (m [("a", .string), ("b", or2 (int 9) (.meet .listKind (.len (rel 1 ["a"]))))]), d [("a", js "x")]),
   ([], lh (or2 (int 3) (int 5)), e), ([], lh (or2 (int 3) (int 5)), d [("lo", j 4)]),
   ([], lh (or2 (int 3) (int 5)), d [("lo", j 6)]), ([], lh (or2 (int 3) (int 5)), d [("lo", j 1)]),
   ([], lh (or2 (int 3) (int 5)), d [("hi", j 3)]), ([], lh (or2 (int 3) (.string)), e),
   ([], lh (or2 (int 3) (.string)), d [("lo", j 1)]), ([], lh (.or [(1, int 3), (0, i)]), e),
   ([], lh (.or [(1, int 3), (0, i)]), d [("lo", j 4)]),
   ([], r (m [("b", i), ("a", .meet (bnd .min [c .plus [rel 1 ["b"], int 1]]) (or2 (int 1) (int 2)))]), e),
   ([], r (m [("b", i), ("a", .meet (bnd .min [c .plus [rel 1 ["b"], int 1]]) (or2 (int 1) (int 2)))]), d [("b", j 1)]),
   ([], m [("n", str "a"), ("v", .meet .listKind (.len (p ["n"])))], e)]

def checksWaitRows : IO Unit := do
  IO.println "# A check over a path to a field with no value yet waits for the data (ruling"
  IO.println "# 163, decision 164), in rows ck0 on: each bound, a size, a count and a check"
  IO.println "# inside a trial, wherever the schema writes it. What no data can mend stays"
  IO.println "# the schema's error."
  pathRows "ck" (checkWaitCases ++ waitChoiceCases)
