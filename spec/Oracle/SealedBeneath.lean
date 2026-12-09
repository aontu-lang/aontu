import Oracle.Base

/-! The oracle's cases for a bare `close()` over a call or a path beneath its place. -/

open Aontu
open Case

/-- Ruling 128: a bare `close()` seals its place at every depth, whatever
made the value there. `each` a member beneath the directive, against a
key more, an element more, the value made and no data, with the
directive and the map in two statements, at an element and two levels
beneath; `pack` over a path; an `each` that makes no element; a literal
met with the call in another statement, whose keys the seal takes; and
`open(v)` around the call, which stays open. A source the data gives, a
path's copy of the place, the directive in a spread's template, `copy`
of the call, a literal met with it, a choice, which the seal leaves
open, a hidden call, and a member that says itself whether it is
sealed: `close(v)` and a bare `close()` around the call seal it, and a
bare `open()` beside it holds it open. A path beneath the directive,
which the definition sealed before the ports did: at a member, through
`copy`, two levels beneath, at an element and in two statements, a path
to a scalar, and one to a value held open, which stays open. -/
def sealedBeneathCases : List (Decls × Val × Data) :=
  let sl : Val := .ride .seals .any []
  let x1 : Val := m [("x", int 1)]
  let e : Val := .call .each [lst [int 1], x1]
  let a (v : Val) : Val := m [("a", v)]
  let am (v : Val) : Val := a (.meet sl (m [("m", v)]))
  let on (k : String) (d : Data) : Data := dm [(k, d)]
  let x : Data := dm [("x", j 1)]
  let xy : Data := dm [("x", j 1), ("y", j 2)]
  let ma (d : Data) : Data := on "a" (on "m" d)
  let mla (d : List Data) : Data := ma (jl d)
  let two (v : Val) : Val := .meet (a sl) (a (m [("m", v)]))
  let ta (v : Val) : Val := m [("t", hide (m [("k", m [])])), ("a", .meet sl (m [("m", v)]))]
  let nm (d : Data) : Data := on "a" (on "n" (on "m" d))
  let w5 : Val := a (m [("m", lst [m [("w", int 5)]])])
  let xw : Data := dm [("x", j 1), ("w", j 5)]
  let xwy : Data := dm [("x", j 1), ("w", j 5), ("y", j 2)]
  let ss : Val := m [("s", .list [] (some .number) false),
    ("a", .meet sl (m [("m", .call .each [p ["s"], x1])]))]
  let sd (s : List Data) (d : List Data) : Data := dm [("s", jl (s)), ("a", on "m" (jl d))]
  let cp : Val := m [("a", .meet sl (m [("m", e)])), ("b", p ["a"])]
  let ba (v : Val) : Val := m [("b", x1), ("a", v)]
  [([], am e, mla [xy]), ([], am e, mla [x, x]), ([], am e, mla [x]), ([], am e, dm []),
    ([], two e, mla [xy]), ([], two e, mla [x]),
    ([], a (.meet sl (lst [e])), on "a" (jl [jl [xy]])), ([], a (.meet sl (lst [e])), on "a" (jl [jl [x]])),
    ([], ta (.call .pack [p ["t"], x1]), ma (dm [("k", xy)])),
    ([], ta (.call .pack [p ["t"], x1]), ma (dm [("k", x), ("j", x)])),
    ([], ta (.call .pack [p ["t"], x1]), ma (dm [("k", x)])),
    ([], a (.meet sl (m [("n", m [("m", e)])])), nm (jl [xy])),
    ([], a (.meet sl (m [("n", m [("m", e)])])), nm (jl [x])),
    ([], am (.call .each [lst [], x1]), mla [x]),
    ([], .meet (am e) w5, mla [xw]), ([], .meet (am e) w5, mla [xwy]),
    ([], am (.ride .opened e []), mla [xy]),
    ([], ss, sd [j 1] [xy]), ([], ss, sd [j 1] [x]), ([], ss, sd [j 1, j 2] [x, x, x]),
    ([], cp, on "b" (on "m" (jl [xy]))), ([], cp, on "b" (on "m" (jl [x]))),
    ([], a (tmpl (.meet sl (m [("m", e)]))), on "a" (on "k" (on "m" (jl [xy])))),
    ([], a (tmpl (.meet sl (m [("m", e)]))), on "a" (on "k" (on "m" (jl [x])))),
    ([], am (.call .copy [e]), mla [xy]), ([], am (.meet e (lst [x1])), mla [xy]),
    ([], am (.or [(0, e), (0, m [("z", int 1)])]), mla [xy]),
    ([], am (hide e), on "a" (dm [])),
    ([], am (.ride (.sealed true) e []), mla [xy]), ([], am (.meet sl e), mla [xy]),
    ([], am (.meet (.ride .lifts .any []) e), mla [xy]),
    ([], ba (.meet sl (m [("m", p ["b"])])), ma xy), ([], ba (.meet sl (m [("m", p ["b"])])), ma x),
    ([], ba (.meet sl (m [("m", .call .copy [p ["b"]])])), ma xy),
    ([], ba (.meet sl (m [("n", m [("m", p ["b"])])])), nm xy),
    ([], ba (.meet sl (lst [p ["b"]])), on "a" (jl [xy])),
    ([], .meet (ba sl) (a (m [("m", p ["b"])])), ma xy),
    ([], m [("b", int 1), ("a", .meet sl (m [("m", p ["b"])]))], ma (j 1)),
    ([], m [("b", .ride .opened x1 []), ("a", .meet sl (m [("m", p ["b"])]))], ma xy)]

set_option maxRecDepth 8192 in
theorem sealedBeneathCases_checkable : ∀ c ∈ sealedBeneathCases.map readCase,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem sealed_beneath_verdict_exact : ∀ c ∈ sealedBeneathCases.map readCase, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (sealedBeneathCases_checkable c hc).1 (sealedBeneathCases_checkable c hc).2 v

/-- The same beneath a call that selects or filters. `filter` over a
path, against a key more and the value made. A `match` whose result is
a call. A `match` beneath the directive, which the definition sealed
before the ports did: its scrutinee read beside the member and through
a path. -/
def sealedBeneathSelectCases : List (Decls × Val × Data) :=
  let sl : Val := .ride .seals .any []
  let x1 : Val := m [("x", int 1)]
  let e : Val := .call .each [lst [int 1], x1]
  let a (v : Val) : Val := m [("a", v)]
  let on (k : String) (d : Data) : Data := dm [(k, d)]
  let x : Data := dm [("x", j 1)]
  let xy : Data := dm [("x", j 1), ("y", j 2)]
  let mla (d : List Data) : Data := on "a" (on "m" (jl d))
  let tl (v : Val) : Val := m [("t", hide (lst [x1])), ("a", .meet sl (m [("m", v)]))]
  let q2 : Val := m [("q", int 2)]
  let ks (v : Val) : Val := m [("k", .string), ("a", .meet sl (m [("body", v)]))]
  let kb (d : Data) : Data := dm [("k", js "p"), ("a", on "body" d)]
  let pq (s : Val) : Val := .select s [(str "p", m [("p", int 1)])] (some q2)
  let kind : Val := a (.meet sl (m [("kind", .string), ("body", pq (p ["a", "kind"]))]))
  let kd (d : Data) : Data := on "a" (dm [("kind", js "p"), ("body", d)])
  let p1 : Data := dm [("p", j 1)]
  let pz : Data := dm [("p", j 1), ("z", j 3)]
  [([], tl (.filter (p ["t"]) x1), mla [xy]), ([], tl (.filter (p ["t"]) x1), mla [x]),
    ([], ks (.select (p ["k"]) [(str "p", e)] (some q2)), kb (jl [xy])),
    ([], ks (.select (p ["k"]) [(str "p", e)] (some q2)), kb (jl [x])),
    ([], kind, kd pz), ([], kind, kd p1),
    ([], ks (pq (p ["k"])), kb pz), ([], ks (pq (p ["k"])), kb p1)]
