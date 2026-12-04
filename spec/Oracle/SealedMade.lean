import Oracle.Base

/-! The oracle's cases for a bare `close()` beside a call that makes the value of its place. -/

open Aontu
open Case

/-- Ruling 121: a bare `close()` seals what a generator makes at its
place, as it seals a value written there. `each` beside the directive,
on either side and over a map a path names: against a key more, an
element more, the value made and no data. `pack` over a path and over a
list of names, with `key()` in its template; `apply`, `maybe` and an
`each` inside `apply`. A literal beside the call, whose keys the seal
takes too: beside `each`, beside `pack`, two calls at one place, and
the directive, the call and the literal each in a map of its own. A
validator beside the call: `len`, `list` and `contains`. A bare
`open()` at the place and `open(v)` around the call or its template,
which lift the seal from the members and leave the length. The
directive and the call as a spread's template, in a map and in a list.
A source the data gives, for `each` and for `pack`. A path's copy of
the place, sealed, `copy` of it, open, and the copy beside a validator.
A bare `close()` in the template a call writes. An optional key, a
scalar template and a template with a spread. The directive beside
`pref` and `super` over a path, and beside a path met with a
validator. And the directive last, after a literal, a call whose source
the data gives and a kind. -/
def sealedMadeCases : List (Decls × Val × Data) :=
  let sl : Val := .ride .seals .any []
  let op : Val := .ride .lifts .any []
  let x1 : Val := m [("x", int 1)]
  let z3 : Val := m [("z", int 3)]
  let ea (t : Val) : Val := .call .each [lst [int 1], t]
  let e : Val := ea x1
  let pk (t : Val) : Val := .call .pack [p ["t"], t]
  let a (v : Val) : Val := m [("a", v)]
  let ta (v : Val) : Val := m [("t", hide (m [("k", m [])])), ("a", v)]
  let on (k : String) (d : Data) : Data := dm [(k, d)]
  let x : Data := dm [("x", j 1)]
  let xy : Data := dm [("x", j 1), ("y", j 2)]
  let xz : Data := dm [("x", j 1), ("z", j 3)]
  let xzy : Data := dm [("x", j 1), ("z", j 3), ("y", j 2)]
  let la (d : List Data) : Data := on "a" (jl d)
  let ka (d : Data) : Data := on "a" (dm [("k", d)])
  let kj : Data := on "a" (dm [("k", x), ("j", x)])
  let idk : Val := m [("id", .keyUp 1)]
  let ap : Val := .call .apply [int 3, m [("x", .hole)]]
  let jw : Val := m [("j", m [("w", int 1)])]
  let len3 : Val := .len (.max (nb 3))
  let items (v : Val) : Val := m [("items", .list [] (some .number) false), ("a", v)]
  let it (d : List Data) : Data := dm [("items", jl [j 1, j 2]), ("a", jl d)]
  let tk (v : Val) : Val := m [("t", tmpl (m [])), ("a", v)]
  let ab (v : Val) : Val := m [("b", x1), ("a", v)]
  let bl (v : Val) : Val := m [("b", hide (lst [x1])), ("a", v)]
  let it1 (d : List Data) : Data := dm [("items", jl [j 1]), ("a", jl d)]
  let last (lit call kindOf : Val) : Val := .meet (.meet (.meet lit call) kindOf) sl
  let eachLast : Val := last (lst [z3]) (.call .each [p ["items"], x1]) .listKind
  let tka (d : List (String × Data)) : Data := dm [("t", dm [("k", dm [])]), ("a", dm d)]
  [([], a (.meet sl e), la [xy]), ([], a (.meet sl e), la [x, x]), ([], a (.meet sl e), la [x]),
    ([], a (.meet sl e), dm []), ([], a (.meet e sl), la [xy]), ([], a (.meet e sl), la [x]),
    ([], ta (.meet sl (.call .each [p ["t"], x1])), la [xy]), ([], ta (.meet sl (pk x1)), ka xy),
    ([], ta (.meet sl (pk x1)), kj), ([], ta (.meet sl (pk x1)), ka x), ([], ta (.meet (pk x1) sl), ka xy),
    ([], a (.meet sl (.call .pack [lst [str "k"], x1])), ka xy),
    ([], ta (.meet sl (pk idk)), ka (dm [("id", js "k"), ("y", j 2)])),
    ([], ta (.meet sl (pk idk)), ka (dm [("id", js "k")])),
    ([], a (.meet sl ap), on "a" (dm [("x", j 3), ("y", j 2)])), ([], a (.meet sl ap), on "a" (dm [("x", j 3)])),
    ([], a (.meet sl (.call .maybe [x1])), on "a" xy),
    ([], a (.meet sl (.call .apply [lst [int 1], .call .each [.hole, x1]])), la [xy]),
    ([], a (.meet (.meet sl e) (lst [z3])), la [xzy]), ([], a (.meet (.meet sl e) (lst [z3])), la [xz, x]),
    ([], a (.meet (.meet sl e) (lst [z3])), la [xz]), ([], a (.meet (.meet sl e) (lst [z3])), dm []),
    ([], ta (.meet (.meet sl (pk x1)) jw), on "a" (dm [("k", x), ("j", dm [("w", j 1)])])),
    ([], ta (.meet (.meet sl (pk x1)) jw), on "a" (dm [("k", x), ("j", dm [("w", j 1), ("y", j 2)])])),
    ([], ta (.meet (.meet sl (pk x1)) jw), on "a" (dm [("k", x), ("j", dm [("w", j 1)]), ("n", j 1)])),
    ([], a (.meet (.meet sl e) (ea z3)), la [xzy]), ([], a (.meet (.meet sl e) (ea z3)), la [xz]),
    ([], m [("v", .meet (.meet (a sl) (a e)) (a (lst [z3])))], on "v" (la [xzy])),
    ([], m [("v", .meet (.meet (a sl) (a e)) (a (lst [z3])))], on "v" (la [xz])),
    ([], m [("t", hide (m [("k", m [])])), ("b", .meet (a sl) (a (pk x1)))], on "b" (ka xy)),
    ([], m [("t", hide (m [("k", m [])])), ("b", .meet (a sl) (a (pk x1)))], on "b" (ka x)),
    ([], a (.meet (.meet sl e) len3), la [xy]), ([], a (.meet (.meet sl e) len3), la [x]),
    ([], a (.meet (.meet sl e) .listKind), la [xy]), ([], a (.meet (.meet sl e) (.contains x1 (int 1))), la [xy]),
    ([], m [("v", .meet (a op) (a (.meet sl e)))], on "v" (la [xy])),
    ([], m [("v", .meet (a op) (a (.meet sl e)))], on "v" (la [x, x])),
    ([], a (.meet sl (.ride .opened e [])), la [xy]), ([], a (.meet sl (.ride .opened e [])), la [x, x]),
    ([], a (.meet sl (ea (.ride .opened x1 []))), la [xy]),
    ([], a (.meet sl (ea (.ride .opened x1 []))), la [x, x]), ([], a (tmpl (.meet sl e)), ka (jl [xy])),
    ([], a (tmpl (.meet sl e)), ka (jl [x, x])), ([], a (tmpl (.meet sl e)), ka (jl [x])),
    ([], a (.list [] (some (.meet sl e)) false), la [jl [xy]]),
    ([], items (.meet sl (.call .each [p ["items"], x1])), it [x, xy]),
    ([], items (.meet sl (.call .each [p ["items"], x1])), it [x, x, x]),
    ([], items (.meet sl (.call .each [p ["items"], x1])), it [x, x]),
    ([], items (.meet sl (.call .each [p ["items"], x1])), it [x]),
    ([], tk (.meet sl (pk x1)), dm [("t", dm [("k", dm [])]), ("a", dm [("k", xy)])]),
    ([], tk (.meet sl (pk x1)), dm [("t", dm [("k", dm [])]), ("a", dm [("k", x)])]),
    ([], m [("a", .meet sl e), ("c", p ["a"])], on "c" (jl [xy])),
    ([], m [("a", .meet sl e), ("c", p ["a"])], on "c" (jl [x])),
    ([], m [("a", .meet sl e), ("c", .call .copy [p ["a"]])], on "c" (jl [xy])),
    ([], m [("a", .meet (.meet sl e) len3), ("c", p ["a"])], on "c" (jl [xy])), ([], a (ea (.meet sl x1)), la [xy]),
    ([], a (ea (.meet sl x1)), la [x, x]),
    ([], a (.meet sl (ea (mo [("x", false, int 1), ("y", true, .number)]))), la [xy]),
    ([], a (.meet sl (ea (mo [("x", false, int 1), ("y", true, .number)]))), la [x, x]),
    ([], a (.meet sl (.call .each [lst [int 1, int 2], .hole])), on "a" (jl [j 1, j 2, j 3])),
    ([], a (.meet sl (.call .each [lst [int 1, int 2], .hole])), on "a" (jl [j 1, j 2])),
    ([], a (.meet sl (ea (ms [("x", int 1)] .number))), la [xy]),
    ([], ab (.meet sl (.call .pref [p ["b"]])), on "a" xy), ([], ab (.meet sl (.call .pref [p ["b"]])), on "a" x),
    ([], ab (.meet sl (.call .super [p ["b"]])), on "a" xy), ([], bl (.meet (.meet sl (p ["b"])) len3), la [xy]),
    ([], bl (.meet (.meet sl (p ["b"])) .listKind), la [xy]), ([], items eachLast, it1 [xzy]),
    ([], items eachLast, it1 [xz, x]), ([], items eachLast, it1 [xz]),
    ([], tk (last jw (pk x1) .mapKind), tka [("k", x), ("j", dm [("w", j 1)]), ("q", x)]),
    ([], tk (last jw (pk x1) .mapKind), tka [("k", x), ("j", dm [("w", j 1)])])]

set_option maxRecDepth 8192 in
theorem sealedMadeCases_checkable : ∀ c ∈ sealedMadeCases.map readCase,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem sealed_made_verdict_exact : ∀ c ∈ sealedMadeCases.map readCase, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (sealedMadeCases_checkable c hc).1 (sealedMadeCases_checkable c hc).2 v

/-- The same beside a call that selects or filters. `filter` beside the
directive. A `match` beside it, on either side, whose result is a call,
and whose scrutinee the data gives: each arm against its own keys, a
key more and the other arm's keys. A `match` that reads its own place:
the kind the data gives, a default the data overrides or leaves, a
level down, a map the data gives whole or in part, two selections at
one place, one inside another, and a pattern that is a path. A bare
`close()` in a result a `match` writes. Two of those selections with
no directive, which take the arm the data picks all the same. A default
inside a map the selection reads. And the directive last, after a
literal, a `match` and a kind. -/
def sealedMadeSelectCases : List (Decls × Val × Data) :=
  let sl : Val := .ride .seals .any []
  let x1 : Val := m [("x", int 1)]
  let y2 : Val := m [("y", int 2)]
  let e : Val := .call .each [lst [int 1], x1]
  let a (v : Val) : Val := m [("a", v)]
  let sa (v : Val) : Val := m [("s", hide (m [("k", x1)])), ("a", v)]
  let on (k : String) (d : Data) : Data := dm [(k, d)]
  let x : Data := dm [("x", j 1)]
  let xy : Data := dm [("x", j 1), ("y", j 2)]
  let xz : Data := dm [("x", j 1), ("z", j 3)]
  let la (d : List Data) : Data := on "a" (jl d)
  let ka (d : Data) : Data := on "a" (dm [("k", d)])
  let kj : Data := on "a" (dm [("k", x), ("j", x)])
  let sel (s pat r : Val) : Val := .select s [(pat, r)] (some y2)
  let ka1 (v : Val) : Val := m [("k", int 1), ("a", v)]
  let kn (v : Val) : Val := m [("k", .number), ("a", v)]
  let byK (k d : Data) : Data := dm [("k", k), ("a", d)]
  let p1 : Val := m [("p", int 1)]
  let q2 : Val := m [("q", int 2)]
  let pq (s pat : Val) : Val := .select s [(pat, p1)] (some q2)
  let kind (v : Val) : Val := m [("kind", v)]
  let own (lit pat : Val) : Val := .meet (.meet sl lit) (pq (p ["a", "kind"]) pat)
  let str1 : Val := own (kind .string) (str "p")
  let dflt : Val := own (kind (.or [(1, str "p"), (0, .string)])) (str "p")
  let ak (k : Data) (fs : List (String × Data)) : Data := on "a" (dm (("kind", k) :: fs))
  let tp : Val := m [("t", str "p")]
  let tpu : Val := m [("t", str "p"), ("u", int 1)]
  let bag : Val := own (kind (m [("t", .string)])) tp
  let mix : Val := own (kind (m [("t", .string), ("u", int 1)])) tpu
  let t (s : String) : Data := dm [("t", js s)]
  let two : Val := .meet (.meet (.meet sl (m [("kind", .string), ("n", .number)])) (pq (p ["a", "kind"]) (str "p")))
    (.select (p ["a", "n"]) [(int 1, m [("m", int 1)])] (some (m [("w", int 2)])))
  let nest : Val := .meet (.meet sl (kind .string))
    (.select (p ["a", "kind"]) [(str "p", .select (p ["k"]) [(str "x", p1)] (some (m [("r", int 3)])))] (some q2))
  let pat : Val := .meet (.meet sl (m [("kind", .string), ("want", str "p")])) (pq (p ["a", "kind"]) (p ["a", "want"]))
  let bare (lit pat : Val) : Val := .meet lit (pq (p ["a", "kind"]) pat)
  let dfltB : Val := bare (kind (.or [(1, str "p"), (0, .string)])) (str "p")
  let mixB : Val := bare (kind (m [("t", .string), ("u", int 1)])) tpu
  let ps : Val := .or [(1, str "p"), (0, .string)]
  let dfltIn : Val := own (kind (m [("t", ps)])) tp
  let kindLast : Val := .meet (.meet (.meet (m [("j", int 1)]) (pq (p ["k"]) (str "p"))) .mapKind) sl
  let kj1 (k : String) (fs : List (String × Data)) : Data := dm [("k", js k), ("a", dm (("j", j 1) :: fs))]
  [([], sa (.meet sl (.filter (p ["s"]) x1)), ka xy), ([], sa (.meet sl (.filter (p ["s"]) x1)), kj),
    ([], ka1 (.meet sl (sel (p ["k"]) (int 1) x1)), on "a" xz),
    ([], ka1 (.meet sl (sel (p ["k"]) (int 1) x1)), on "a" x),
    ([], ka1 (.meet (sel (p ["k"]) (int 1) x1) sl), on "a" xz),
    ([], ka1 (.meet sl (sel (p ["k"]) (int 1) e)), la [xy]),
    ([], ka1 (.meet sl (sel (p ["k"]) (int 1) e)), la [x, x]),
    ([], ka1 (.meet sl (sel (p ["k"]) (int 1) e)), la [x]),
    ([], kn (.meet sl (sel (p ["k"]) (int 1) x1)), byK (j 1) xz),
    ([], kn (.meet sl (sel (p ["k"]) (int 1) x1)), byK (j 1) x),
    ([], kn (.meet sl (sel (p ["k"]) (int 1) x1)), byK (j 2) (dm [("y", j 2)])),
    ([], kn (.meet sl (sel (p ["k"]) (int 1) x1)), byK (j 2) (dm [("y", j 2), ("z", j 3)])),
    ([], kn (.meet sl (sel (p ["k"]) (int 1) x1)), byK (j 1) (dm [("y", j 2)])),
    ([], a str1, ak (js "p") [("p", j 1), ("z", j 3)]), ([], a str1, ak (js "p") [("p", j 1)]),
    ([], a str1, ak (js "q") [("q", j 2)]), ([], a str1, ak (js "p") [("q", j 2)]), ([], a str1, ak (js "p") []),
    ([], a str1, on "a" (dm [("p", j 1)])),
    ([], a (.meet (.meet (pq (p ["a", "kind"]) (str "p")) (kind .string)) sl), ak (js "p") [("p", j 1), ("z", j 3)]),
    ([], a dflt, ak (js "q") [("q", j 2)]), ([], a dflt, ak (js "q") [("p", j 1)]),
    ([], a dflt, on "a" (dm [("p", j 1)])), ([], a dflt, on "a" (dm [("p", j 1), ("z", j 3)])),
    ([], a (m [("b", .meet (.meet sl (kind .string)) (pq (p ["a", "b", "kind"]) (str "p")))]),
      on "a" (on "b" (dm [("kind", js "p"), ("p", j 1), ("z", j 3)]))),
    ([], a bag, ak (t "p") [("p", j 1), ("z", j 3)]), ([], a bag, ak (t "p") [("p", j 1)]),
    ([], a mix, ak (t "p") [("p", j 1)]), ([], a mix, ak (t "p") [("q", j 2)]),
    ([], a mix, ak (t "q") [("q", j 2)]), ([], a two, ak (js "p") [("n", j 1), ("p", j 1), ("m", j 1), ("z", j 3)]),
    ([], a two, ak (js "p") [("n", j 1), ("p", j 1), ("m", j 1)]),
    ([], m [("k", .string), ("a", nest)], dm [("k", js "y"), ("a", dm [("kind", js "p"), ("r", j 3)])]),
    ([], m [("k", .string), ("a", nest)], dm [("k", js "y"), ("a", dm [("kind", js "p"), ("p", j 1)])]),
    ([], a pat, ak (js "p") [("want", js "p"), ("p", j 1), ("z", j 3)]), ([], a pat, ak (js "p") [("p", j 1)]),
    ([], ka1 (sel (p ["k"]) (int 1) (.meet sl x1)), on "a" xz),
    ([], a dfltB, ak (js "q") [("q", j 2)]), ([], a dfltB, ak (js "q") [("q", j 3)]),
    ([], a dfltB, ak (js "q") [("p", j 1)]), ([], a mixB, ak (t "p") [("p", j 2)]),
    ([], a mixB, ak (t "p") [("p", j 1)]), ([], a dfltIn, ak (t "q") [("q", j 2)]),
    ([], a dfltIn, ak (t "q") [("p", j 1)]),
    ([], m [("k", .string), ("a", kindLast)], kj1 "p" [("p", j 1), ("z", j 3)]),
    ([], m [("k", .string), ("a", kindLast)], kj1 "p" [("p", j 1)])]
