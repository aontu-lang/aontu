import Oracle.Base

/-! The oracle's cases for a check that waits for the data (ruling 163). -/

open Aontu
open Case

/-- A choice of two arms with no default. -/
def or2_ (a b : Val) : Val := .or [(0, a), (0, b)]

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
field has no value while the data gives it none, whatever the check would
refuse, and takes the arm the data's value picks. Then a choice the
schema puts beside a check that waits, where the data gives the field the
check reads and where it leaves it out. -/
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

/-- A check in the argument of another check waits for its own field, and
once the field has a value the argument is read as it stands: a kind or a
bound orders nothing, so a bound over it admits nothing, and counts as a
size does. A meet or a choice that holds a check is an argument alike.
Each shape stands against data that gives the field a value and data that
leaves it out, under each bound, a size, the counts of `contains` and
`nof`, and in a trial, an arm, a type and a deeper check; then over a
field of a kind the check can't take, a default, and a check that reads
the list it stands in, or its own place, written, through a spread or
through a copy. -/
def nestedWaitCases : List (Decls × Val × Data) :=
  let i : Val := .integer
  let or2 (a b : Val) : Val := .or [(0, a), (0, b)]
  let a : Val := rel 1 ["a"]
  let mn (v : Val) : Val := bnd .min [v]
  let bl (v : Val) : Val := bnd .below [v]
  let ia : Val := .meet i (mn a)
  let am : Val := .meet (mn a) (.max (nb 9))
  let ch : Val := or2 ia .string
  let c1 (v : Val) : Val := .contains v (.min (nb 1))
  let R (k : Val) (v : Val) : Val := m [("r", m [("a", k), ("b", v)])]
  let d (l : List (String × Data)) : Data := dm [("r", dm l)]
  let l2 : Data := jl [j 1, j 2]
  let two (v : Val) (x : Data) (b : Data) (k : Val := i) : List (Decls × Val × Data) :=
    [([], R k v, d [("a", x), ("b", b)]), ([], R k v, d [("b", b)])]
  let bad (v : Val) (k : Val := .string) : List (Decls × Val × Data) := [([], R k v, dm [])]
  let w (c : Val) : Val := m [("r", m [("a", i), ("c", .meet (str "x") c), ("b", c1 a)])]
  two (or2 (int 1) (bl ia)) (j 2) (j 1) ++ two (.meet i (bl ia)) (j 2) (j 1) ++ two (bl am) (j 3) (j 4) ++
  two (.meet i (bl (mn a))) (j 2) (j 3) ++ two (bl ch) (j 2) (j 1) ++ two (bl ia) (j 2) (j 1) ++
  two (.meet (str "x") (.when (int 5) (mn ia) none)) (j 2) (js "x") ++
  two (.meet i (.when (bl ia) (int 5) none)) (j 2) (j 1) ++
  [([], w (.when (int 5) (mn (mn (rel 1 ["b"]))) none), d [("a", j 2), ("b", l2), ("c", js "x")]),
   ([], w (.when (int 5) (mn (mn (rel 1 ["b"]))) none), d [("a", j 2), ("c", js "x")])] ++
  two (.meet i (mn ia)) (j 2) (j 3) ++ two (.meet i (bnd .max [ia])) (j 2) (j 1) ++
  two (.meet i (bnd .above [am])) (j 2) (j 3) ++ two (.meet i (bnd .mulof [ia])) (j 2) (j 4) ++
  two (.meet i (bnd .neq [ia, int 2])) (j 2) (j 3) ++ two (.meet i (bnd .neq [lst [.meet i (mn (p ["r", "a"])), int 2]])) (j 2) (j 3) ++
  two (.meet .string (.len ia)) (j 1) (js "ab") ++ two (.meet .string (.len ia)) (j 3) (js "ab") ++
  two (.meet .string (.len am)) (j 1) (js "ab") ++ two (.meet .string (.len ch)) (j 1) (js "ab") ++
  two (.meet .listKind (.contains (int 1) ia)) (j 1) l2 ++ two (.meet .listKind (.contains (int 1) ia)) (j 3) l2 ++
  two (.contains (int 1) am) (j 1) l2 ++ two (.contains (int 1) (mn a)) (j 3) l2 ++
  two (.meet .listKind (c1 (bl ia))) (j 1) l2 ++
  two (.meet i (.nof ia [.min (nb 3)])) (j 1) (j 4) ++ two (.meet i (.nof am [.min (nb 3)])) (j 2) (j 4) ++
  two (.meet i (.nof (int 0) [bl ia])) (j 1) (j 4) ++ two (.meet i (.must (bl ia) "m")) (j 1) (j 4) ++
  two (.meet i (bl (.meet i (mn ia)))) (j 1) (j 4) ++ two (.meet i (bl (mn (mn a)))) (j 1) (j 4) ++
  two (.meet i (bl (.meet i (mn (c .plus [a, int 0]))))) (j 1) (j 4) ++
  two (or2 (.meet i (bl ia)) .string) (j 2) (js "s") ++ two (or2 (.meet i (bl ia)) .string) (j 2) (j 1) ++
  two (.meet i (bl ia)) (j 2) (j 1) (or2 (int 1) (int 2)) ++ two (.meet i (bl ia)) (j 2) (j 1) .any ++
  two (.meet i (bl ia)) (j 2) (j 1) (.or [(1, int 1), (0, i)]) ++ two (.meet i (bl ia)) (j 2) (j 1) (int 2) ++
  (let t := m [("T", type (m [("a", i), ("b", .meet i (bl ia))])), ("r", p ["T"])]
   [([], t, d [("a", j 2), ("b", j 1)]), ([], t, d [("b", j 1)]), ([], t, dm [])]) ++
  bad (.meet i (bl ia)) ++ bad (bl am) ++ bad (.meet i (bl (mn a))) ++ bad (.meet .string (bl ia)) i ++
  bad (.meet .string (.len ia)) ++ bad (.meet .listKind (.contains (int 1) ia)) ++ bad (or2 (int 1) (bl ia)) ++
  (let own := m [("r", m [("a", .meet .listKind (c1 (mn (p ["r", "a"]))))])]
   [([], own, d [("a", jl [j 1])])]) ++
  (let own := m [("d", bnd .neq [p ["r", "x", "d"]])]
   let spread := m [("r", ms [("x", m [])] own)]
   let written := m [("r", m [("x", own)])]
   let copy := m [("T", type (m [("d", bnd .neq [p ["r", "d"]])])), ("r", p ["T"])]
   let x5 := d [("x", dm [("d", j 5)])]
   [([], spread, x5), ([], spread, dm []), ([], written, x5), ([], written, dm []),
    ([], copy, d [("d", j 5)]), ([], copy, dm [])])

/-- A check over a check that waits, over another, and so on: each waits,
and the data judges each by the one before it. A chain of four and one of
five, in a map and in a template, and one through a path to elsewhere;
two maps whose checks read each other's ends, and two whose fields share
a name. Then a chain that closes on itself, a cycle still. -/
def waitChainCases : List (Decls × Val × Data) :=
  let i : Val := .integer
  let mn (v : Val) : Val := bnd .min [v]
  let imn (v : Val) : Val := .meet i (mn v)
  let r (fs : List (String × Val)) : Val := m [("r", m fs)]
  let e : Data := dm []
  let d (l : List (String × Data)) : Data := dm [("r", dm l)]
  let ch (n : ℕ) : List (String × Val) :=
    ("a0", i) :: (List.range n).map fun k => (s!"a{k + 1}", imn (rel 1 [s!"a{k}"]))
  let up (n : ℕ) : List (String × Data) := ([j 1, j 2, j 3, j 4, j 5].take (n + 1)).zipIdx.map fun x => (s!"a{x.2}", x.1)
  let day : Val := m [("day", m [("start", i), ("end", imn (rel 1 ["start"]))]),
    ("night", m [("end", imn (p ["day", "end"])), ("start", .meet i (bnd .max [rel 1 ["end"]]))])]
  let dd (a b c e : Data) : Data := dm [("day", dm [("start", a), ("end", b)]), ("night", dm [("start", c), ("end", e)])]
  let far : Val := m [("a", i), ("b", mn (rel 1 ["a"])), ("k", m [("c", mn (p ["b"])), ("q", m [("e", mn (p ["k", "c"]))])])]
  let two : Val := m [("T", m [("a", i), ("b", mn (rel 1 ["a"]))]), ("r", m [("b", mn (p ["T", "b"])), ("a", bnd .max [rel 1 ["b"]])])]
  let same : Val := r [("k", m [("a", i), ("b", mn (rel 1 ["a"]))]), ("a", .meet i (bnd .max [rel 1 ["b"]])),
    ("b", imn (rel 1 ["k", "b"]))]
  let ring : Val := r [("a", imn (rel 1 ["d"])), ("b", imn (rel 1 ["a"])), ("c", imn (rel 1 ["b"])), ("d", imn (rel 1 ["c"]))]
  [([], r (ch 3), d (up 3)), ([], r (ch 3), d [("a0", j 1), ("a1", j 2), ("a2", j 3), ("a3", j 2)]),
   ([], r (ch 3), d [("a0", j 1), ("a1", j 0), ("a2", j 3), ("a3", j 3)]), ([], r (ch 3), e),
   ([], r (ch 3), d [("a0", j 1), ("a1", j 2), ("a3", j 4)]),
   ([], r (ch 4), d (up 4)), ([], r (ch 4), e),
   ([], m [("r", tmpl (m (ch 3)))], d [("k", dm (up 3))]),
   ([], m [("r", tmpl (m (ch 3)))], d [("k", dm [("a0", j 1), ("a1", j 2), ("a2", j 3), ("a3", j 2)])]),
   ([], day, dd (j 1) (j 2) (j 2) (j 4)), ([], day, dd (j 1) (j 2) (j 5) (j 4)), ([], day, dd (j 1) (j 5) (j 2) (j 4)), ([], day, e),
   ([], far, dm [("a", j 1), ("b", j 2), ("k", dm [("c", j 3), ("q", dm [("e", j 4)])])]),
   ([], far, dm [("a", j 1), ("b", j 2), ("k", dm [("c", j 3), ("q", dm [("e", j 2)])])]), ([], far, e),
   ([], two, dm [("T", dm [("a", j 1), ("b", j 2)]), ("r", dm [("a", j 3), ("b", j 3)])]),
   ([], two, dm [("T", dm [("a", j 1), ("b", j 4)]), ("r", dm [("a", j 3), ("b", j 3)])]),
   ([], same, d [("k", dm [("a", j 1), ("b", j 2)]), ("a", j 3), ("b", j 3)]),
   ([], same, d [("k", dm [("a", j 1), ("b", j 2)]), ("a", j 4), ("b", j 3)]), ([], ring, e),
   ([], ring, d [("a", j 1), ("b", j 1), ("c", j 1), ("d", j 1)])]

/-- A `match` whose subject has no value yet has none either, so a check
over it waits: each bound, a size and a count over one, written in the
check or read by a path, whatever its results are; its subject a choice,
a default, an optional field and a check that waits; in a `+`, a
template, an arm and a trial. A result no bound takes is the data's
fault, and a subject none of its patterns could take the schema's. -/
def waitMatchCases : List (Decls × Val × Data) :=
  let i : Val := .integer
  let mt (s : Val) (a b : Val) : Val := .select s [(int 2, a)] (some b)
  let mn (v : Val) : Val := bnd .min [v]
  let e : Data := dm []
  let c_ (k : Val) (v : Val) : Val := m [("a", k), ("c", v)]
  let ac (a c : Data) : Data := dm [("a", a), ("c", c)]
  let a34 : Val := mt (p ["a"]) (int 3) (int 4)
  let two (S : Val) (a c : Data) : List (Decls × Val × Data) := [([], S, ac a c), ([], S, dm [("c", c)])]
  let at_ : Val := m [("r", tmpl (m [("a", i), ("c", mn (mt (rel 1 ["a"]) (int 3) (int 4)))]))]
  let k (l : List (String × Data)) : Data := dm [("r", dm [("k", dm l)])]
  let own : Val := m [("r", m [("a", i), ("b", mt (rel 1 ["a"]) i (int 4)), ("c", bnd .neq [rel 1 ["b"]])])]
  let d (l : List (String × Data)) : Data := dm [("r", dm l)]
  let far : Val := m [("a", i), ("b", .meet i (mn (p ["a"]))), ("c", mn (mt (p ["b"]) (int 3) (int 4)))]
  [([], m [("a", i), ("k", m [("c", mn a34)])], dm [("a", j 1), ("k", dm [("c", j 4)])]),
   ([], m [("a", i), ("k", m [("c", mn a34)])], dm [("k", dm [("c", j 4)])])] ++
  two (c_ i (mn a34)) (j 1) (j 3) ++ [([], c_ i (mn a34), e)] ++ two (c_ i (.meet i (mn a34))) (j 2) (j 3) ++
  two (c_ i (.meet i (bnd .neq [a34, int 5]))) (j 2) (j 4) ++ two (c_ i (bnd .mulof [a34])) (j 2) (j 7) ++
  two (c_ i (.meet .string (.len a34))) (j 2) (js "abc") ++
  two (c_ i (.contains (int 1) (mt (p ["a"]) (int 1) (int 2)))) (j 2) (jl [j 1]) ++
  two (c_ i (.meet i (.nof (mt (p ["a"]) (int 1) (int 0)) [.min (nb 3)]))) (j 2) (j 4) ++
  [([], m [("a", i), ("m", a34), ("c", mn (p ["m"]))], ac (j 1) (j 4)),
   ([], m [("a", i), ("m", a34), ("c", mn (p ["m"]))], dm [("c", j 4)])] ++
  two (c_ (or2_ (int 1) (int 2)) (mn a34)) (j 2) (j 3) ++ two (c_ (.or [(1, int 1), (0, i)]) (mn a34)) (j 2) (j 3) ++
  [([], .map [("a", true, i), ("c", false, mn a34)] none false, ac (j 2) (j 3)),
   ([], .map [("a", true, i), ("c", false, mn a34)] none false, dm [("c", j 5)])] ++
  [([], far, dm [("a", j 1), ("b", j 2), ("c", j 3)]), ([], far, e)] ++
  two (c_ i (mn (c .plus [int 1, a34]))) (j 2) (j 4) ++
  [([], at_, k [("a", j 2), ("c", j 3)]), ([], at_, k [("a", j 2), ("c", j 1)]), ([], at_, k [("c", j 3)])] ++
  two (c_ i (or2_ (int 5) (mn a34))) (j 2) (j 5) ++ two (c_ i (.meet i (.must (bnd .below [a34]) "m"))) (j 2) (j 2) ++
  two (c_ i (.meet i (mn (mt (p ["a"]) (.lit (.bool true)) (.lit (.bool false)))))) (j 2) (j 1) ++
  two (c_ i (.meet i (mn (mt (p ["a"]) (str "x") (str "y"))))) (j 2) (j 1) ++
  two (c_ i (.meet .string (mn a34))) (j 2) (js "x") ++
  [([], own, d [("a", j 2), ("b", j 5), ("c", j 6)]), ([], own, d [("a", j 2), ("b", j 5), ("c", j 5)]), ([], own, d [("a", j 2), ("c", j 6)])] ++
  [([], c_ .string (.meet i (mn (.select (p ["a"]) [(int 2, int 3)] none))), e)]

/-- A trial names no end, so a bound over one admits nothing and the data
that meets it is refused: each trial under a bound, each bound over one,
written there or read by a path, in an arm, a trial and an optional field
left out. A kind of number beside it is the schema's error. -/
def boundOverTrialCases : List (Decls × Val × Data) :=
  let i : Val := .integer
  let ct : Val := .contains (int 2) (.min (nb 1))
  let mn (v : Val) : Val := bnd .min [v]
  let c_ (v : Val) : Val := m [("c", v)]
  let c3 : Data := dm [("c", j 3)]
  let r (b c : Val) : Val := m [("r", m [("c", c), ("b", b)])]
  let b2 : Data := dm [("r", dm [("c", j 3), ("b", jl [j 1, j 2])])]
  [([], c_ (mn ct), c3), ([], c_ (mn ct), dm []), ([], .map [("c", true, mn ct)] none false, dm []),
   ([], c_ (mn (.nof (int 0) [int 1])), c3), ([], c_ (mn (.must i "m")), c3), ([], c_ (mn (.must (int 2) "m")), c3),
   ([], c_ (mn (.when (int 1) (int 2) none)), c3), ([], c_ (mn (.when (int 1) (int 2) (some (int 3)))), c3),
   ([], c_ (bnd .max [ct]), c3), ([], c_ (bnd .above [ct]), c3), ([], c_ (bnd .below [ct]), c3),
   ([], c_ (bnd .mulof [ct]), c3), ([], c_ (bnd .neq [ct]), c3), ([], c_ (bnd .neq [int 1, ct]), c3),
   ([], r ct (mn (rel 1 ["b"])), b2), ([], r ct (mn (rel 1 ["b"])), dm []), ([], r ct (mn (mn (rel 1 ["b"]))), b2),
   ([], c_ (or2_ .string (mn ct)), dm [("c", js "a")]), ([], c_ (or2_ .string (mn ct)), c3),
   ([], c_ (.meet i (.must (mn ct) "m")), c3), ([], c_ (.meet i (mn ct)), c3)]

/-- A check in an arm of a choice, or beside a default, over a field that
is itself a check that waits: it reads the value the data give and waits
without one, as it does at the top of its field. Each sibling stands
under each place, then an arm that holds a map and a list, a size, a
`must`, a third arm, a chain, a template, a type and a name, and last
two arms and three that wait on each other, a cycle whatever the data. -/
def waitArmCases : List (Decls × Val × Data) :=
  let i : Val := .integer
  let at_ (k : String) : Val := rel 1 [k]
  let ck (o : Bnd) (k : String) : Val := bnd o [at_ k]
  let r (b e : Val) : Val := m [("r", m [("b", b), ("a", i), ("e", e)])]
  let d (l : List (String × Data)) : Data := dm [("r", dm l)]
  let abe (e : Data) : Data := d [("a", j 1), ("b", j 3), ("e", e)]
  let ask (S : Val) (ok : Data) (no : Data) : List (Decls × Val × Data) :=
    [([], S, abe ok), ([], S, abe no), ([], S, d [("b", j 3), ("e", ok)]), ([], S, d [("a", j 1), ("e", ok)]), ([], S, dm [])]
  let sibs : List Val := [ck .min "a", .meet i (ck .min "a"), ck .neq "a"]
  let im : Val := .meet i (ck .min "a")
  let lt : Val := m [("b", im), ("a", i), ("e", or2_ (int 8) (ck .neq "b"))]
  let two (b : Val) : Val := m [("r", m [("a", or2_ (int 2) (ck .min "b")), ("b", or2_ (int 9) b)])]
  let ring : Val := m [("r", m [("a", or2_ (int 2) (ck .min "b")), ("b", or2_ (int 9) (ck .min "c")), ("c", or2_ (int 1) (ck .min "a"))])]
  let far : Val := m [("r", m [("a", i), ("b", .meet i (ck .min "a")), ("c", .meet i (ck .min "b")), ("e", or2_ (int 8) (ck .min "c"))])]
  sibs.flatMap (fun b =>
    ask (r b (or2_ (int 8) (ck .above "b"))) (j 5) (j 2) ++ ask (r b (.or [(1, int 5), (0, .meet i (ck .neq "b"))])) (j 6) (j 3) ++
    ask (r b (.meet (or2_ (int 8) (ck .neq "b")) (ck .neq "a"))) (j 5) (j 1)) ++
  ask (r im (or2_ (m [("v", int 8)]) (m [("v", bnd .neq [rel 2 ["b"]])]))) (dm [("v", j 5)]) (dm [("v", j 3)]) ++
  ask (r im (or2_ .string (.list [bnd .neq [rel 2 ["b"]]] none false))) (jl [j 5]) (jl [j 3]) ++
  ask (r im (or2_ (int 8) (.meet .string (.len (at_ "b"))))) (js "abc") (js "ab") ++
  ask (r im (or2_ (int 8) (.meet i (.must (ck .neq "b") "m")))) (j 5) (j 3) ++
  ask (r im (.or [(0, int 8), (0, ck .above "b"), (0, str "x")])) (js "x") (j 2) ++
  [([], far, d [("a", j 1), ("b", j 2), ("c", j 3), ("e", j 4)]), ([], far, d [("a", j 1), ("b", j 2), ("c", j 3), ("e", j 2)]),
   ([], far, d [("c", j 3), ("e", j 4)]), ([], far, dm []),
   ([], m [("r", tmpl lt)], d [("k", dm [("a", j 1), ("b", j 3), ("e", j 5)])]),
   ([], m [("r", tmpl lt)], d [("k", dm [("a", j 1), ("b", j 3), ("e", j 3)])]),
   ([], m [("r", tmpl lt)], d [("k", dm [("b", j 3), ("e", j 5)])]),
   ([], m [("T", type lt), ("r", p ["T"])], abe (j 5)), ([], m [("T", type lt), ("r", p ["T"])], abe (j 3)),
   ([("T", lt)], m [("r", .alias "T")], abe (j 5)), ([("T", lt)], m [("r", .alias "T")], abe (j 3)),
   ([], two (.len (at_ "a")), dm []), ([], two (.len (at_ "a")), d [("a", j 2), ("b", j 9)]),
   ([], two (.meet .string (.len (at_ "a"))), d [("a", j 2), ("b", j 9)]),
   ([], two (ck .min "a"), d [("a", j 2), ("b", j 9)]), ([], ring, dm []), ([], ring, d [("a", j 2), ("b", j 9), ("c", j 1)])]

/-- A check over a path to a choice one arm of which is a check, or to a
list whose template is one: it reads the value the place has where the
place stands, in its own map and from another, and waits without one.
Each bound, a size and the counts of `contains` and `nof`, a `must`, an
arm and a spread; then a path that copies, over a list an element of
which reads its own place. -/
def checkOverChoiceCases : List (Decls × Val × Data) :=
  let i : Val := .integer
  let at_ (k : String) : Val := rel 1 [k]
  let e_ : Val := p ["r", "e"]
  let ck (o : Bnd) (k : String) : Val := bnd o [at_ k]
  let far (b e : Val) (c : Val) : Val := m [("r", m [("b", b), ("e", e)]), ("s", m [("c", c)])]
  let rs (r s : List (String × Data)) : Data := dm [("r", dm r), ("s", dm s)]
  let ch : Val := or2_ (int 8) (ck .neq "b")
  let ask (S : Val) (e ok no : Data) : List (Decls × Val × Data) :=
    [([], S, rs [("b", j 3), ("e", e)] [("c", ok)]), ([], S, rs [("b", j 3), ("e", e)] [("c", no)]),
     ([], S, rs [("e", e)] [("c", ok)]), ([], S, dm [])]
  let near : Val := m [("r", m [("d", or2_ (str "x") (ck .neq "c")), ("c", i), ("e", ck .min "d")])]
  let d (l : List (String × Data)) : Data := dm [("r", dm l)]
  let ln : Val := m [("r", m [("d", .len (at_ "e")), ("e", .list [] (some (bnd .min [rel 2 ["d"]])) false)])]
  let ab : Val := m [("r", m [("c", ck .above "b"), ("a", i), ("b", .list [] (some (bnd .neq [rel 2 ["a"]])) false)])]
  let cp (s : List (String × Val)) : Val :=
    m [("r", m [("a", int 1), ("l", .list [rel 2 ["a"], int 7] none false)]), ("s", m s)]
  let nq : Val := bnd .neq [p ["r", "l"]]
  let s1 (n : Data) : Data := dm [("s", dm [("c", n)])]
  [([], near, d [("e", j 5)]), ([], near, d [("c", j 1), ("d", j 3), ("e", j 5)]), ([], near, d [("c", j 1), ("d", j 3), ("e", j 2)]),
   ([], near, d [("c", j 3), ("d", j 3), ("e", j 5)]), ([], near, dm [])] ++
  ask (far i ch (.meet i (bnd .min [e_]))) (j 5) (j 5) (j 4) ++ ask (far i ch (bnd .max [e_])) (j 5) (j 5) (j 6) ++
  ask (far i ch (bnd .neq [e_])) (j 5) (j 4) (j 5) ++ ask (far i ch (bnd .above [e_])) (j 5) (j 6) (j 5) ++
  ask (far i ch (.meet .string (.len e_))) (j 2) (js "ab") (js "a") ++
  ask (far i ch (.contains (int 1) e_)) (j 1) (jl [j 1]) (jl [j 2]) ++
  ask (far i ch (.meet i (.nof e_ [.min (nb 1), .max (nb 0)]))) (j 1) (j 4) (js "x") ++
  ask (far i ch (.meet i (.must (bnd .min [e_]) "m"))) (j 5) (j 6) (j 4) ++
  ask (far i ch (or2_ (int 0) (bnd .min [e_]))) (j 5) (j 0) (j 4) ++
  ask (far i ch (bnd .min [c .plus [e_, int 1]])) (j 5) (j 6) (j 5) ++
  ask (far (int 3) ch (.meet i (bnd .min [e_]))) (j 5) (j 5) (j 4) ++
  ask (far (or2_ (int 2) (int 3)) ch (.meet i (bnd .min [e_]))) (j 5) (j 5) (j 4) ++
  [([], m [("r", m [("b", i), ("e", ch)]), ("s", tmpl (m [("c", bnd .min [e_])]))],
      rs [("b", j 3), ("e", j 5)] [("k", dm [("c", j 5)])]),
   ([], m [("r", m [("b", i), ("e", ch)]), ("s", tmpl (m [("c", bnd .min [e_])]))],
      rs [("b", j 3), ("e", j 5)] [("k", dm [("c", j 4)])]),
   ([], m [("r", m [("b", int 3), ("e", or2_ (int 8) (at_ "b"))]), ("s", m [("b", int 6), ("c", bnd .min [e_])])],
      rs [("e", j 3)] [("c", j 4)]),
   ([], ln, dm []),
   ([], ab, d [("a", j 2), ("b", jl [j 1, j 3]), ("c", j 4)]), ([], ab, dm []),
   ([], cp [("a", int 5), ("c", nq)], s1 (j 1)), ([], cp [("a", int 5), ("c", nq)], s1 (j 5)), ([], cp [("c", nq)], s1 (j 1)),
   ([], cp [("c", .len (p ["r", "l"]))], s1 (js "x"))]

/-- A check over a path to a `match` that chooses by `key(1)`, which
reads where the `match` stands: settled in the schema, so the check
judges the data, unless the result it takes, or another field it chooses
by, has no value yet. Beside the check, in a template, in an arm, under a
size, a chain and an absolute path. -/
def checkOverKeyCases : List (Decls × Val × Data) :=
  let i : Val := .integer
  let mt (a b : Val) : Val := .select (.keyUp 1) [(str "a", a)] (some b)
  let v12 : Val := mt (int 1) (int 2)
  let mn : Val := bnd .min [rel 1 ["v"]]
  let vw (v w : Val) : Val := m [("v", v), ("w", w)]
  let at_ (k : String) (t : Val) : Val := m [("x", m [(k, t)])]
  let d (k : String) (l : List (String × Data)) : Data := dm [("x", dm [(k, dm l)])]
  let both (S : Val) (a b : Data) : List (Decls × Val × Data) :=
    [([], S, d "a" [("w", a)]), ([], S, d "a" [("w", b)]), ([], S, dm [])]
  let sp (t : Val) : Val := m [("x", tmpl t)]
  both (at_ "a" (vw v12 mn)) (j 1) (j 0) ++
  [([], at_ "b" (vw v12 mn), d "b" [("w", j 2)]), ([], at_ "b" (vw v12 mn), d "b" [("w", j 1)])] ++
  both (at_ "a" (vw (.meet v12 i) (.meet i mn))) (j 1) (j 0) ++
  both (at_ "a" (vw v12 (or2_ (int 0) mn))) (j 1) (j (-1)) ++
  both (at_ "a" (vw v12 (.meet .string (.len (rel 1 ["v"]))))) (js "x") (js "xy") ++
  both (at_ "a" (vw (mt i (int 2)) mn)) (j 5) (j 1) ++
  [([], at_ "a" (vw (mt i (int 2)) mn), d "a" [("v", j 3), ("w", j 5)]),
   ([], at_ "a" (vw (mt i (int 2)) mn), d "a" [("v", j 3), ("w", j 1)]),
   ([], at_ "b" (vw (mt i (int 2)) mn), d "b" [("w", j 5)]),
   ([], sp (vw v12 mn), dm [("x", dm [("a", dm [("w", j 1)]), ("b", dm [("w", j 2)])])]),
   ([], sp (vw v12 mn), dm [("x", dm [("a", dm [("w", j 1)]), ("b", dm [("w", j 1)])])]),
   ([], sp (vw (mt i (int 2)) mn), d "a" [("w", j 5)]),
   ([], sp (vw (mt i (int 2)) mn), d "a" [("v", j 3), ("w", j 5)]),
   ([], at_ "a" (m [("v", v12), ("u", mn), ("w", bnd .neq [rel 1 ["u"]])]), d "a" [("u", j 3), ("w", j 5)]),
   ([], at_ "a" (m [("v", v12), ("u", mn), ("w", bnd .neq [rel 1 ["u"]])]), d "a" [("u", j 3), ("w", j 3)]),
   ([], m [("x", m [("a", m [("v", v12)])]), ("y", bnd .min [p ["x", "a", "v"]])], dm [("y", j 5)]),
   ([], m [("x", m [("a", m [("v", v12)])]), ("y", bnd .min [p ["x", "a", "v"]])], dm [("y", j 0)])]

def checksWaitRows : IO Unit := do
  IO.println "# A check over a path to a field with no value yet waits for the data (ruling"
  IO.println "# 163, decision 164), in rows ck0 on: each bound, a size, a count and a check"
  IO.println "# inside a trial, wherever the schema writes it. What no data can mend stays"
  IO.println "# the schema's error."
  pathRows "ck" (checkWaitCases ++ waitChoiceCases ++ nestedWaitCases)
  IO.println "# A check over a check that waits waits with it, however long the chain, in rows"
  IO.println "# cx0 on, and a chain that closes on itself is a cycle still."
  pathRows "cx" waitChainCases
  IO.println "# A check over a `match` that waits on its subject waits too, in rows cy0 on."
  pathRows "cy" waitMatchCases
  IO.println "# A trial names no end, so a bound over one admits nothing, in rows cz0 on."
  pathRows "cz" boundOverTrialCases
  IO.println "# A check in an arm of a choice, or beside a default, waits as one at the top of"
  IO.println "# its field does, in rows wb0 on."
  pathRows "wb" waitArmCases
  IO.println "# A check over a path to a choice with a check in an arm reads the value the place"
  IO.println "# has where it stands, in rows wg0 on, and a list element is read at the copy."
  pathRows "wg" checkOverChoiceCases
  IO.println "# A check over a path to a match that chooses by a key judges the data where the"
  IO.println "# place's key settles the match, in rows wh0 on."
  pathRows "wh" checkOverKeyCases
