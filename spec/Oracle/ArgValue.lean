import Oracle.Base

/-! The oracle's cases for an argument rulings 113 and 120 don't name, over a term whose arms all hold one value. -/

open Aontu
open Case

/-- Ruling 133: every argument a call computes with or checks against
reads a term whose arms all hold one value as that value, as rulings
113 and 120 have the operands of `+` and the arguments of the calls on
numbers and on text read it. Each argument, through a path, over a
lone default, a default written beside its own value, a default a meet
folds out of a choice that holds its value, the arm a dead arm leaves,
and a choice whose arms differ, which is refused: the end of `min`,
`max`, `above`, `below`, `mulof`, and `neq`; a member of `neq`'s list;
`sort`'s direction and projector; a `pack` key; a component's spec, the
name in it, and a text among its children; a size; the count of `nof`
and of `contains`; a key of `at`, a name and an index; `pick`'s
projector; `inverse`'s name; and the count of `range`. Then a default
whose value the check refuses, and a choice in `neq`'s list. Then the
default written in the call, as are a choice and two defaults alike.
And data that takes the default, overrides it, and refuses what the
call makes. Last, the name a component's default spec fixes, against
data naming the node so and otherwise, and a meet naming it otherwise. -/
def argValueCases : List (Decls × Val × Data) :=
  let px : Val := p ["p"]
  let on (v k : Val) : Val := m [("p", v), ("x", k)]
  let lone (v : Val) : Val := .pref 1 v
  let writ (v : Val) : Val := .or [(1, v), (0, v)]
  let fold (v w : Val) : Val := .meet (lone v) (.or [(0, v), (0, w)])
  let dead (v w t : Val) : Val := .meet (.or [(0, v), (0, w)]) t
  let wide (v t : Val) : Val := .or [(1, v), (0, t)]
  let five (v w t k : Val) : List (Decls × Val × Data) :=
    [([], on (lone v) k, dm []), ([], on (writ v) k, dm []), ([], on (fold v w) k, dm []),
      ([], on (dead v w t) k, dm []), ([], on (wide v t) k, dm [])]
  let num (v k : Val) : List (Decls × Val × Data) := five v .string .integer k
  let txt (v k : Val) : List (Decls × Val × Data) := five v .integer .string k
  let bnd (b : Bnd) (a : List Val) : Val := c (.bnd b) a
  let ab : Val := str "ab"
  let pair : Val := lst [int 1, str "a"]
  let nofp (n : Val) : Val := .nof n [.integer, .string]
  let desc (d : Val) : Val := c .sort [lst [int 2, int 1], str "", d]
  let byN (k : Val) : Val := c .sort [lst [m [("n", int 2)], m [("n", int 1)]], k]
  let packK (k : Val) : Val := c .pack [lst [k], m [("v", int 1)]]
  let file (a : List Val) : Val := c (.cmp .file) a
  let fileNode (s : String) : Data :=
    dm [("children", jl []), ("cmp", js "File"), ("props", dm [("name", js s)])]
  num (int 2) (.meet (int 3) (bnd .min [px])) ++
  num (int 5) (.meet (int 3) (bnd .max [px])) ++
  num (int 2) (.meet (int 3) (bnd .above [px])) ++
  num (int 5) (.meet (int 3) (bnd .below [px])) ++
  num (int 2) (.meet (int 4) (bnd .mulof [px])) ++
  num (int 2) (.meet (int 3) (bnd .neq [px])) ++
  num (int 2) (.meet (int 3) (bnd .neq [lst [px, int 4]])) ++
  txt (str "desc") (desc px) ++
  txt (str "n") (byN px) ++
  txt (str "k") (packK px) ++
  txt (str "a.txt") (file [px]) ++
  txt (str "a.txt") (file [m [("name", px)]]) ++
  txt (str "hi") (file [str "a.txt", lst [px]]) ++
  num (int 2) (.meet ab (.len px)) ++
  num (int 1) (.meet (int 1) (nofp px)) ++
  num (int 1) (.meet pair (.contains .integer px)) ++
  txt (str "k") (c .at [m [("k", int 1)], px]) ++
  num (int 1) (c .at [lst [str "a", str "b"], px]) ++
  txt (str "a") (c .pick [lst [m [("a", int 1)]], px]) ++
  txt (str "k") (.meet (m [("a", m [("k", str "b")]), ("b", m [("k", str "a")])]) (c .inverse [px])) ++
  num (int 3) (c .range [px]) ++
  [([], on (lone (int 2)) (.meet (int 1) (bnd .min [px])), dm []),
    ([], on (lone (int 2)) (.meet (int 2) (bnd .neq [px])), dm []),
    ([], on (lone (int 2)) (.meet (int 3) (bnd .mulof [px])), dm []),
    ([], on (lone (int 2)) (.meet (int 2) (bnd .neq [lst [px, int 4]])), dm []),
    ([], on (.or [(1, int 2), (0, int 5)]) (.meet (int 3) (bnd .neq [lst [px, int 4]])), dm []),
    ([], on (lone (int 2)) (.meet (str "abc") (.len px)), dm []),
    ([], on (fold (int 2) .string) (.meet (str "abc") (.len px)), dm []),
    ([], on (.or [(1, int 2), (1, int 2)]) (.meet (str "abc") (.len px)), dm []),
    ([], on (lone (int 2)) (.meet (int 1) (nofp px)), dm []),
    ([], on (lone (int 2)) (.meet pair (.contains .integer px)), dm []),
    ([], x (.meet ab (.len (lone (int 2)))), dm []),
    ([], x (.meet (str "abc") (.len (lone (int 2)))), dm []),
    ([], x (.meet ab (.len (.or [(1, int 2), (0, int 3)]))), dm []),
    ([], x (.meet ab (.len (.or [(1, int 2), (1, int 2)]))), dm []),
    ([], x (.meet (int 3) (bnd .min [lone (int 2)])), dm []),
    ([], x (.meet (int 3) (bnd .min [.or [(1, int 2), (0, int 1)]])), dm []),
    ([], x (.meet (int 1) (nofp (lone (int 1)))), dm []),
    ([], x (.meet (int 1) (nofp (lone (int 2)))), dm []),
    ([], x (.meet pair (.contains .integer (lone (int 1)))), dm []),
    ([], x (.meet pair (.contains .integer (lone (int 2)))), dm []),
    ([], x (desc (lone (str "desc"))), dm []),
    ([], x (packK (lone (str "k"))), dm []),
    ([], x (file [lone (str "a.txt")]), dm []),
    ([], x (file [str "a.txt", lst [lone (str "hi")]]), dm []),
    ([], on (lone (int 2)) (.meet (int 3) (bnd .min [px])), dm [("p", j 3)]),
    ([], on (lone (int 2)) (.meet (int 3) (bnd .min [px])), dm [("p", j 4)]),
    ([], on (lone (int 2)) (.meet (int 3) (bnd .min [px])), dm [("x", j 3)]),
    ([], on (lone (int 2)) (.meet ab (.len px)), dm [("p", j 2)]),
    ([], on (lone (int 2)) (.meet ab (.len px)), dm [("p", j 3)]),
    ([], on (lone (str "desc")) (desc px), dm [("p", js "asc")]),
    ([], on (lone (str "desc")) (desc px), dm [("x", jl [j 2, j 1])]),
    ([], on (lone (str "desc")) (desc px), dm [("x", jl [j 1, j 2])]),
    ([], on (lone (str "k")) (packK px), dm [("p", js "q")]),
    ([], on (lone (str "a.txt")) (file [px]), dm [("p", js "b.txt")]),
    ([], on (lone (str "a.txt")) (file [px]), dm [("x", fileNode "a.txt")]),
    ([], on (lone (str "a.txt")) (file [px]), dm [("x", fileNode "b.txt")]),
    ([], x (.meet (file [lone (str "a.txt")]) (m [("props", m [("name", str "b.txt")])])), dm [])]

set_option maxRecDepth 8192 in
theorem argValueCases_checkable : ∀ c ∈ argValueCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem arg_value_verdict_exact : ∀ c ∈ argValueCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (argValueCases_checkable c hc).1 (argValueCases_checkable c hc).2 v

/-- The rows of an argument read by value, with their header. -/
def pathRowsArgValue : IO Unit := do
  IO.println "# Every other argument a call computes with or checks against reads such a"
  IO.println "# term as that value too (ruling 133, #1173), in rows av0 on: the end of a"
  IO.println "# bound; a member of `neq`'s list; `sort`'s direction and projector; a `pack`"
  IO.println "# key; a component's spec, the name in it, and a text among its children; a"
  IO.println "# size; the count of `nof` and of `contains`; a key of `at`, a name and an"
  IO.println "# index; `pick`'s projector; `inverse`'s name; and the count of `range`. Each"
  IO.println "# over a lone default, a default written beside its own value, a default a"
  IO.println "# meet folds out of a choice, the arm a dead arm leaves, and a choice whose"
  IO.println "# arms differ, which is refused. Then a default the check refuses, the"
  IO.println "# default written in the call, and data that takes the default, overrides it,"
  IO.println "# and refuses what the call makes. Last, the name a component's default spec"
  IO.println "# fixes, against data naming the node so and otherwise, and a meet naming it"
  IO.println "# otherwise."
  pathRows "av" argValueCases
