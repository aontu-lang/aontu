import Oracle.Base

/-! The oracle's cases for a spread that is a bare path or a name. -/

open Aontu
open Case

/-- A spread that is a bare path or a name reads at one place, beside its
map's members, so it is held to ruling 107 where nothing evaluates it, as
a generator's template is (ruling 146): an absolute path, a name no
declaration makes and a relative path in a result not taken, alone,
beside a member and beside the member it names, and a list's; a relative
path where a `match` or `when` takes the result, alone, a level down and
beside another member, an absolute one, and one read through another
path; and an absolute path in a generator's template in a result not
taken, while a relative one there reads at each instance. A spread's
template no member takes reads nothing, and a path that names something
is valid wherever it's written: a declared name, in a result not taken
and beside a member, and a path that climbs to a sibling of its map or
to a member of one. A name no declaration makes is refused wherever
it's written, in a template no member takes too. A spread that reads its
own member, relative, absolute or climbing, beside a sibling, in a map
met with another and in a list, is a cycle, and one to a member its map
lacks names nothing. A relative path an `emit`'s body writes as a spread
is the node's, which the binding leaves unbound, and names no place: an
`emit` in a result not taken holds only an absolute path of its table, a
member's or a spread's, and a piece holds no such spread in a result not
taken, alone, a level down, in a list, beside another arm and beside a
generator's template, while an absolute one there is held, and one the
piece reads names nothing. A spread over the whole document meets its
members, and a declaration is none, so a name spread there is no cycle
with its own body: over a member the data writes, admitted and refused,
and beside a use of another name. One whose body is a path to a member
is a cycle. -/
def bareSpreadCases : List (Decls × Val × Data) :=
  let no (r : Val) : Val := .select (int 1) [(int 2, r)] (some (int 3))
  let yes (r : Val) : Val := .select (int 1) [(int 1, r)] (some (int 3))
  let x (v : Val) : Val := m [("x", v)]
  let b1 : Val := rel 1 ["b"]
  let zz : Val := p ["zz"]
  let each (t : Val) : Val := c .each [lst [int 1], t]
  let y (v : Val) : Val := m [("x", v), ("y", int 1)]
  let em (b : List Val) : Val := c .emit [lst [int 1], m [("match", .any), ("body", lst b)]]
  let q : Val := nd ["q"]
  let dflt (r : Val) : Val := .select (int 1) [(int 1, str "x")] (some r)
  let t : Decls := [("T", m [("n", .integer)])]
  [([], x (no (tmpl zz)), dm []),
    ([], x (no (tmpl (.alias "Nope"))), dm []),
    ([], x (no (tmpl b1)), dm []),
    ([], x (no (ms [("a", int 1)] zz)), dm []),
    ([], x (no (ms [("b", int 1)] b1)), dm []),
    ([], x (no (.list [] (some zz) false)), dm []),
    ([], x (yes (tmpl b1)), dm []),
    ([], x (yes (m [("a", tmpl (rel 1 ["zz"]))])), dm []),
    ([], x (yes (ms [("c", int 1)] b1)), dm []),
    ([], x (yes (tmpl zz)), dm []),
    ([], x (.when (.lit (.bool true)) (tmpl b1) (some (int 3))), dm []),
    ([], m [("t", tmpl b1), ("x", p ["t"])], dm []),
    ([], x (no (each (tmpl zz))), dm []),
    ([], x (no (each (tmpl b1))), dm []),
    ([], x (.select (int 1) [(int 2, tmpl (m [("v", zz)]))] (some (m [("q", m [])]))), dm []),
    ([("N", m [("a", int 1)])], x (no (tmpl (.alias "N"))), dm []),
    ([("N", int 1)], x (ms [("b", int 1)] (.alias "N")), dm []),
    ([], y (yes (ms [("a", int 1)] (rel 2 ["y"]))), dm []),
    ([], y (no (tmpl (rel 2 ["y"]))), dm []),
    ([], y (tmpl (rel 2 ["y"])), dm []),
    ([], y (ms [("b", int 1)] (rel 2 ["y"])), dm []),
    ([], y (ms [("b", int 1)] (p ["y"])), dm []),
    ([], m [("x", ms [("b", int 1)] (rel 2 ["y", "b"])), ("y", m [("b", int 1)])], dm []),
    ([], x (tmpl (m [("v", .alias "Nope")])), dm []),
    ([], x (ms [("a", m [])] (m [("v", .alias "Nope")])), dm []),
    ([], x (ms [("b", int 1)] b1), dm []),
    ([], x (ms [("b", int 1), ("c", int 1)] (rel 1 ["c"])), dm []),
    ([], x (ms [("b", int 1)] (p ["x", "b"])), dm []),
    ([], x (ms [("b", int 1)] (rel 2 ["x", "b"])), dm []),
    ([], x (ms [("a", m []), ("b", m [])] (rel 1 ["a"])), dm []),
    ([], x (.meet (tmpl b1) (m [("b", int 1)])), dm []),
    ([], x (.list [int 1] (some (rel 1 ["0"])) false), dm []),
    ([], x (ms [("b", int 1)] (rel 1 ["c"])), dm []),
    ([], x (no (em [m [("a", q)]])), dm []),
    ([], x (no (em [tmpl q])), dm []),
    ([], x (no (em [tmpl zz])), dm []),
    ([], x (em [dflt (tmpl q)]), dm [("x", jl [js "x"])]),
    ([], x (em [m [("y", dflt (tmpl q))]]), dm [("x", jl [.map [("y", js "x")]])]),
    ([], x (em [dflt (m [("a", tmpl q)])]), dm [("x", jl [js "x"])]),
    ([], x (em [dflt (lst [.list [] (some q) false])]), dm [("x", jl [js "x"])]),
    ([], x (em [dflt (.or [(0, tmpl q), (0, int 3)])]), dm [("x", jl [js "x"])]),
    ([], x (em [dflt (each (tmpl b1))]), dm [("x", jl [js "x"])]),
    ([], x (em [dflt (tmpl zz)]), dm [("x", jl [js "x"])]),
    ([], x (em [dflt (.list [] (some zz) false)]), dm [("x", jl [js "x"])]),
    ([], x (em [tmpl q]), dm [("x", jl [.map []])]),
    ([], x (em [.list [] (some q) false]), dm [("x", jl [jl []])]),
    (t, tmpl (.alias "T"), dm [("a", .map [("n", j 1)])]),
    (t, tmpl (.alias "T"), dm [("a", .map [("n", js "x")])]),
    (("U", m [("m", int 1)]) :: t, ms [("a", .meet (.alias "U") (m [("n", int 1)]))] (.alias "T"), dm []),
    ([("T", p ["a"])], ms [("a", m [("n", int 1)])] (.alias "T"), dm [])]

theorem bareSpreadCases_checkable : ∀ c ∈ bareSpreadCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem bare_spread_verdict_exact : ∀ c ∈ bareSpreadCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (bareSpreadCases_checkable c hc).1 (bareSpreadCases_checkable c hc).2 v

/-- The same where a `match` the data decides stands (ruling 124): a
relative path as the spread of a result, which names nothing the place
supplies, whatever the data takes, and with no data; one that climbs
to a sibling, which names something once the data takes it; and one an
`emit`'s body writes, the node's, which names no place, whichever result
the data takes. A `match` over a path is no checkable term, so these
carry no theorem. -/
def bareSpreadSelectCases : List (Decls × Val × Data) :=
  let sel (s : Val) : Val := .select (p ["k"]) [(int 1, tmpl s)] (some (int 3))
  let body (s : Val) : Val :=
    c .emit [lst [int 1], m [("match", .any), ("body", lst [.select (p ["k"]) [(int 1, str "x")] (some (tmpl s))])]]
  [([], m [("k", .integer), ("x", sel (rel 1 ["b"]))], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", sel (rel 1 ["b"]))], dm []),
    ([], m [("k", .integer), ("x", sel (rel 1 ["b"]))], dm [("k", j 2)]),
    ([], m [("k", .integer), ("x", sel (rel 2 ["y"])), ("y", int 1)], dm [("k", j 1)]),
    ([], m [("k", .integer), ("x", body (nd ["q"]))], dm [("k", j 1), ("x", jl [js "x"])]),
    ([], m [("k", .integer), ("x", body (nd ["q"]))], dm [("k", j 2), ("x", jl [.map []])])]

def bareSpreadRows : IO Unit := do
  IO.println "# A spread that is a bare path or a name reads at one place, beside its"
  IO.println "# map's members (ruling 146), in rows bs0 on: it is held to what the settled"
  IO.println "# document holds in a result not taken, as a generator's template is, and where"
  IO.println "# a `match` or `when` takes the result; a name no declaration makes is refused"
  IO.println "# wherever it's written; and a spread that reads its own member is a cycle."
  IO.println "# A relative path an `emit`'s body writes as a spread is the node's, and names no place."
  IO.println "# A declaration is no member of the document a name is spread over."
  IO.println "# Rows bt0 on hold such a spread in a result of a `match` the data decides."
  pathRows "bs" bareSpreadCases
  pathRows "bt" bareSpreadSelectCases
