import Oracle.Base

/-! The oracle's cases for a path in a term nothing evaluates: a `match` result not taken, and an argument of `when` or `nof`. -/

open Aontu
open Case

/-- Ruling 107: every path a document writes has to name something in
the schema's own tree, the paths of a `match` result not taken among
them. A sibling conjunct and the result taken count, and the result's
own members and the data don't. Each `match` is over `1`, with a
pattern `2` that isn't taken or `1` that is. What a sibling supplies:
written after the match and before it, read by an absolute path, two
levels deep, by a path, as an optional member and as a default; two
results not taken; the default not taken; and what the result taken
supplies, and a path to a member it holds. What names nothing: a member
the result itself holds, an absolute and a relative path to no place,
one a level down, one inside `when` beside its own member, a result
that is a path, alone and in a member, one inside `when` and `nof`
with a scalar and a map taken, and the same with a sibling, which
names something. Then `when` and `nof` alone, whose argument reads its
own place; the result taken, an error already; a member only the data
supplies; a pattern that is a path to no place; a `match` in a result
not taken, with a sibling and without; a path into a generator's
output, to a member it makes and to one it doesn't; and a `match` in a
generator's template, which each instance reads. What `maybe` forgives
at its top and not beneath it. What a template keeps for its members:
a relative path in the template of an `each` and a `pack`, one that
climbs out, and a path in a spread's template, relative or absolute,
while an absolute path in a generator's template, the data a generator
reads, and the template of `apply`, which stands where the call does,
still have to name something. Last, an operation and a call over the
path, a `key()`, a list, two matches, a hidden result, a path two
levels down to the result's own member, a sibling that is a `match`,
`when` and `nof` beside a value, a `when` whose argument holds two such
paths and one beside a path that names something, and a `match` whose
second result isn't taken, with no default and with one. Two matches
met at one place, each held to its own results in either order; a
`match` that is the result taken, beside one not taken, and as the
default; a `match` under `maybe`, whose result not taken still counts;
and `at` at the top of `maybe`, whose data may name nothing while its
key may not, and `at` alone, whose data must. Then what a check's
argument supplies, which is nothing: `when` and `nof` whose argument
reads a member the argument itself holds, in the condition, in either
branch, a level down, through an operation, in a second alternative, in
a check inside it and in a list, beside a value that holds the member
and beside one that doesn't; a path to the check's own place and one to
a sibling of it, which name something; and a path in a generator's
instance. A path at the top of `maybe` in such an argument stays
forgiven, alone, met with a value and as the whole argument, and one
beneath it doesn't. Last, a `match` inside a check's argument, whose
result not taken counts as it does anywhere: in `when`, `nof` and
`contains`, alone and beside a value, in a condition, with a path that
names something, and with one to the argument's own member, taken or
not. And what `maybe` forgives through a rider: a path under `hide`,
`type`, `open`, `meta` and `deprecate` at its top, under two of them,
met with a value, and in a check's argument, while a path in a map a
rider holds and one under a default still have to name something. Then
a check in a result not taken, whose argument stands where the check
does: a path in a map, a list, a meet or an operation that is the
argument of `when` or `nof`, in a branch, the alternative or the
condition, a level down and in a check inside it, which climbs to what
a sibling of the result supplies or reads what the result taken holds,
and the same to no place. Last, `path()`, which takes the spelling of a
path and reads nothing there: absolute and relative, in a member, under
`maybe` and in a check's argument, in a result not taken and in an
argument of `when`, while a path in an argument it computes from still
has to name something. -/
def untakenPathCases : List (Decls × Val × Data) :=
  let d1 : Val := rel 1 ["d"]
  let a1 : Val := m [("a", int 1)]
  let ad : Val := m [("a", d1)]
  let d2 : Val := m [("d", int 2)]
  let no (r dflt : Val) : Val := .select (int 1) [(int 2, r)] (some dflt)
  let yes (r dflt : Val) : Val := .select (int 1) [(int 1, r)] (some dflt)
  let x (v : Val) : Val := m [("x", v)]
  let tt : Val := .lit (.bool true)
  let ff : Val := .lit (.bool false)
  let whenD : Val := .when tt d1 (some (int 2))
  let stray : Val := m [("a", int 1), ("b", d1)]
  let each (t : Val) : Val := c .each [lst [int 1], t]
  let w1 : Val := rel 1 ["w"]
  let b1 : Val := rel 1 ["b"]
  let own : Val := m [("a", b1), ("b", int 1)]
  let zz : Val := rel 1 ["zz"]
  let aint : Val := m [("a", .integer)]
  let ab1 : Val := m [("a", int 1), ("b", int 1)]
  let nozz : Val := no (p ["zz"]) (int 1)
  let two : Option Val := some (int 2)
  let q (v : Val) : Val := m [("q", .when tt v two)]
  let sd : Val := m [("d", int 1)]
  let dd : Val := rel 2 ["d"]
  let add : Val := m [("a", dd)]
  let spelt (n : ℕ) : Val := .addr ⟨n, ["zz"]⟩
  [([], x (.meet (no ad a1) d2), dm []), ([], x (.meet d2 (no ad a1)), dm []),
    ([], x (.meet (no (m [("a", p ["x", "d"])]) a1) d2), dm []),
    ([], x (.meet (no (m [("a", rel 1 ["d", "e"])]) a1) (m [("d", m [("e", int 1)])])), dm []),
    ([], m [("t", d2), ("x", .meet (no ad a1) (p ["t"]))], dm []),
    ([], x (.meet (no ad a1) (mo [("d", true, int 2)])), dm []),
    ([], x (.meet (no ad a1) (m [("d", .or [(1, int 1), (0, int 2)])])), dm []),
    ([], x (.meet (.select (int 1) [(int 2, ad), (int 3, m [("b", rel 1 ["e"])])] (some a1))
      (m [("d", int 1), ("e", int 2)])), dm []),
    ([], x (.meet (yes a1 (m [("b", d1)])) d2), dm []),
    ([], x (no ad (m [("a", int 1), ("d", int 3)])), dm []),
    ([], x (no (m [("b", p ["x", "a"])]) a1), dm []),
    ([], x (no (m [("a", d1), ("d", int 5)]) a1), dm []),
    ([], x (no (m [("a", p ["zz"])]) a1), dm []), ([], x (no (m [("a", rel 2 ["zz"])]) a1), dm []),
    ([], x (m [("y", no (m [("a", rel 2 ["d"])]) a1)]), dm []),
    ([], x (no (m [("a", whenD), ("d", int 1)]) a1), dm []),
    ([], x (no d1 (int 1)), dm []),
    ([], m [("y", int 1), ("x", m [("a", no (rel 1 ["b"]) (int 1))])], dm []),
    ([], x (no (m [("a", whenD)]) (int 3)), dm []), ([], x (no (m [("a", whenD)]) a1), dm []),
    ([], x (no (m [("a", .nof (int 1) [d1])]) (int 3)), dm []),
    ([], x (.meet (no (m [("a", whenD)]) a1) (m [("d", int 1)])), dm []),
    ([], x (.when tt stray (some (int 2))), dm []), ([], x (.when ff stray (some (int 2))), dm []),
    ([], x (.nof (int 1) [stray]), dm []),
    ([], x (no stray (int 3)), dm []), ([], x (yes stray (int 3)), dm []),
    ([], x (no ad a1), dm [("x", dm [("d", j 2)])]),
    ([], x (.select (int 1) [(p ["zz"], int 5)] (some (int 6))), dm []),
    ([], x (no (m [("a", yes d1 (int 2))]) a1), dm []),
    ([], x (.meet (no (m [("a", yes d1 (int 2))]) a1) (m [("d", int 4)])), dm []),
    ([], m [("l", each (m [("v", int 2)])), ("x", no (m [("a", p ["l", "0", "v"])]) a1)], dm []),
    ([], m [("l", each (m [("v", int 2)])), ("x", no (m [("a", p ["l", "1", "v"])]) a1)], dm []),
    ([], x (each (no ad a1)), dm []), ([], x (each (no ad (m [("a", int 1), ("d", int 3)]))), dm []),
    ([], x (no (m [("a", c .maybe [d1])]) a1), dm []),
    ([], x (no (m [("a", c .maybe [m [("b", d1)]])]) a1), dm []),
    ([], x (no (m [("l", each (m [("v", w1)]))]) a1), dm []),
    ([], x (no (m [("l", c .pack [lst [str "k"], m [("v", w1)]])]) a1), dm []),
    ([], x (no (m [("l", each (m [("v", rel 3 ["w"])]))]) a1), dm []),
    ([], x (no (m [("l", .map [] (some (m [("v", w1)])) false)]) a1), dm []),
    ([], x (no (m [("l", .map [] (some (m [("v", p ["zz"])])) false)]) a1), dm []),
    ([], x (no (m [("l", each (m [("v", p ["zz"])]))]) a1), dm []),
    ([], x (no (m [("l", c .each [rel 1 ["q"], .hole])]) a1), dm []),
    ([], x (no (m [("l", c .apply [m [("q", int 1)], m [("v", w1)]])]) a1), dm []),
    ([], x (no (m [("a", c .plus [d1, int 1])]) a1), dm []),
    ([], x (no (m [("a", c .upper [d1])]) a1), dm []),
    ([], x (no (m [("a", .keyUp 1)]) a1), dm []),
    ([], x (no (lst [d1]) (lst [int 1])), dm []),
    ([], m [("x", no (m [("a", p ["zz"])]) a1), ("y", no (m [("a", p ["yy"])]) a1)], dm []),
    ([], x (no (hide ad) a1), dm []),
    ([], x (no (m [("m", m [("a", rel 2 ["d"])]), ("d", int 1)]) a1), dm []),
    ([], x (.meet (no ad a1) (yes d2 (m []))), dm []),
    ([], x (.meet (int 5) (.when ff ad (some (int 5)))), dm []),
    ([], x (.meet a1 (.nof (int 1) [mo [("a", false, int 1), ("b", true, d1)]])), dm []),
    ([], x (.when tt (m [("a", d1), ("b", rel 1 ["e"])]) (some (int 2))), dm []),
    ([], m [("q", int 1), ("x", .when tt (m [("a", p ["q"]), ("b", d1)]) (some (int 2)))], dm []),
    ([], x (.select (int 1) [(int 1, a1), (int 2, m [("b", d1)])] none), dm []),
    ([], x (.select (int 1) [(int 1, a1), (int 3, m [("b", d1)])] (some a1)), dm []),
    ([], x (.meet (no (m [("a", p ["zz"])]) a1) (no (m [("a", int 2)]) a1)), dm []),
    ([], x (.meet (no (m [("a", int 2)]) a1) (no (m [("a", p ["zz"])]) a1)), dm []),
    ([], x (.select (int 1) [(int 1, no (m [("a", int 2)]) a1), (a1, m [("a", p ["zz"])])] none), dm []),
    ([], x (no (m [("a", p ["zz"])]) (no (m [("a", int 2)]) a1)), dm []),
    ([], x (c .maybe [no (p ["zz"]) (int 1)]), dm []),
    ([], x (no (c .maybe [c .at [p ["zz"], int 0]]) (int 1)), dm []),
    ([], m [("l", lst [int 5]), ("x", no (c .maybe [c .at [p ["l"], p ["zz"]]]) (int 1))], dm []),
    ([], x (no (c .at [p ["zz"], int 0]) (int 1)), dm []),
    ([], x (.meet (.select (int 1) [(int 1, a1), (int 2, m [("b", d1)])] none) d2), dm []),
    ([], x (.when tt own two), dm []), ([], x (.nof (int 1) [own]), dm []),
    ([], x (.when own (int 1) two), dm []), ([], x (.when tt (int 1) (some own)), dm []),
    ([], x (.when tt (m [("m", own)]) two), dm []),
    ([], x (.when tt (m [("a", c .plus [b1, int 1]), ("b", int 1)]) two), dm []),
    ([], x (.nof (int 1) [a1, m [("b", rel 1 ["a"]), ("a", int 2)]]), dm []),
    ([], x (.when tt (m [("a", .when .integer b1 none), ("b", int 1)]) two), dm []),
    ([], x (lst [.when tt own two]), dm []),
    ([], x (.meet (.when aint own none) ab1), dm []),
    ([], x (.meet (.when aint (m [("a", b1)]) none) ab1), dm []),
    ([], x (.when tt (m [("a", p ["x"])]) two), dm []),
    ([], x (m [("b", int 1), ("c", .meet (.when .integer b1 none) (int 1))]), dm []),
    ([], x (.when tt (m [("l", each (m [("v", w1), ("w", int 1)]))]) two), dm []),
    ([], x (.when tt (m [("a", c .maybe [zz])]) two), dm []),
    ([], x (.nof (int 1) [m [("a", c .maybe [zz])]]), dm []),
    ([], x (.when tt (m [("a", c .maybe [b1]), ("b", int 1)]) two), dm []),
    ([], x (.when tt (m [("a", .meet (c .maybe [zz]) (int 1))]) two), dm []),
    ([], x (.when tt (c .maybe [zz]) two), dm []),
    ([], x (.when tt (m [("a", c .maybe [m [("b", zz)]])]) two), dm []),
    ([], x (.when tt (m [("a", nozz)]) two), dm []),
    ([], x (.meet (.when aint (m [("a", nozz)]) none) a1), dm []),
    ([], x (.meet (.nof (int 1) [m [("a", nozz)]]) a1), dm []),
    ([], x (.meet (.when (no (p ["zz"]) .integer) (int 1) two) (int 1)), dm []),
    ([], x (.meet (.contains nozz (.min (.num one))) (lst [int 1])), dm []),
    ([], m [("q", int 1), ("x", .when tt (m [("a", no (p ["q"]) (int 1))]) two)], dm []),
    ([], x (.when tt (m [("a", no b1 (int 1)), ("b", int 1)]) two), dm []),
    ([], x (.when tt (m [("a", yes b1 (int 1)), ("b", int 1)]) two), dm []),
    ([], x (no (c .maybe [hide (p ["zz"])]) (int 1)), dm []),
    ([], x (no (c .maybe [.ride .type (p ["zz"]) []]) (int 1)), dm []),
    ([], x (no (c .maybe [.ride .opened (p ["zz"]) []]) (int 1)), dm []),
    ([], x (no (c .maybe [.ride .metadata (p ["zz"]) []]) (int 1)), dm []),
    ([], x (no (c .maybe [.ride .deprecate (p ["zz"]) []]) (int 1)), dm []),
    ([], x (no (c .maybe [hide (.ride .type (p ["zz"]) [])]) (int 1)), dm []),
    ([], x (no (c .maybe [.meet (hide (p ["zz"])) (int 1)]) (int 3)), dm []),
    ([], x (.when tt (m [("a", c .maybe [hide zz])]) two), dm []),
    ([], x (no (c .maybe [hide (m [("a", p ["zz"])])]) (int 1)), dm []),
    ([], x (no (c .maybe [.pref 1 (p ["zz"])]) (int 1)), dm []),
    ([], x (no (c .maybe [hide (c .at [p ["zz"], int 0])]) (int 1)), dm []),
    ([], x (.meet (no (q add) (m [])) sd), dm []), ([], x (no (q add) (m [])), dm []),
    ([], x (no (q ad) (m [("q", a1)])), dm []), ([], x (no (q ad) (int 1)), dm []),
    ([], x (no (q ad) (m [("q", sd)])), dm []),
    ([], x (.meet (no (m [("q", .nof (int 1) [add])]) (m [])) sd), dm []),
    ([], x (no (m [("q", .nof (int 1) [ad])]) (m [("q", a1)])), dm []),
    ([], x (.meet (no (m [("q", .nof (int 1) [a1, add])]) (m [])) sd), dm []),
    ([], x (no (q (m [("a", p ["zz"])])) (int 1)), dm []),
    ([], x (no (.when tt ad two) a1), dm []),
    ([], x (.meet (no (q (lst [dd])) (m [])) sd), dm []),
    ([], x (.meet (no (q (lst [d1])) (m [("q", m [])])) sd), dm []),
    ([], x (.meet (no (q (m [("a", m [("b", rel 3 ["d"])])])) (m [])) sd), dm []),
    ([], x (.meet (no (m [("q", .when tt (int 1) (some add))]) (m [])) sd), dm []),
    ([], x (.meet (no (m [("q", .when add (int 1) two)]) (m [])) sd), dm []),
    ([], x (no (q own) (m [("q", a1)])), dm []),
    ([], x (.meet (no (q (.meet d1 .integer)) (m [])) sd), dm []),
    ([], x (.meet (no (q (.meet dd .integer)) (m [])) sd), dm []),
    ([], x (.meet (no (q (c .plus [d1, int 1])) (m [])) sd), dm []),
    ([], x (.meet (no (q (m [("a", .when tt (m [("b", rel 3 ["d"])]) (some (int 1)))])) (m [])) sd), dm []),
    ([], x (no (spelt 0) (int 1)), dm []), ([], x (no (spelt 1) (int 1)), dm []),
    ([], x (no (m [("a", spelt 0)]) (int 1)), dm []),
    ([], x (no (c .path [str "$.zz"]) (int 1)), dm []),
    ([], x (no (c .path [c .plus [str "$.", p ["zz"]]]) (int 1)), dm []),
    ([], x (no (c .maybe [spelt 0]) (int 1)), dm []),
    ([], x (no (q (m [("a", spelt 1)])) (int 1)), dm []),
    ([], x (.when tt (m [("a", spelt 1)]) two), dm [])]

set_option maxRecDepth 8192 in
theorem untakenPathCases_checkable : ∀ c ∈ untakenPathCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem untaken_path_verdict_exact : ∀ c ∈ untakenPathCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (untakenPathCases_checkable c hc).1 (untakenPathCases_checkable c hc).2 v

/-- The same where the term holds a `filter`, whose condition refuses a
member and names nothing without an error: in a result not taken, and
in an argument of `when`. And a `match` made inside a condition, alone
and under `maybe`, whose result not taken is the condition's and
counts for nothing. -/
def untakenPathCallCases : List (Decls × Val × Data) :=
  let d1 : Val := rel 1 ["d"]
  let cond : Val := m [("a", .filter (lst [int 1]) d1)]
  let stray : Val := .select (int 1) [(int 2, p ["zz"])] (some (int 1))
  [([], m [("x", .select (int 1) [(int 2, cond)] (some (m [("a", int 1)])))], dm []),
    ([], m [("x", .when (.lit (.bool true)) cond (some (int 2)))], dm []),
    ([], m [("x", .filter (lst [int 1]) stray)], dm []),
    ([], m [("x", .filter (lst [int 1]) (c .maybe [stray]))], dm [])]

/-- What lands elsewhere, and what has no place. A link's template lands
at its target, so a relative path in one is kept for the target where
nothing evaluates the link: to a member the template holds, to an
absent one and one that climbs, deeper, in a member, met with a spelt
path, under `maybe` and as the whole template, and in an argument of
`when` and `nof`, while an absolute path in the template, as the whole
of it and met with the link still has to name something. A path that
climbs off the top names nothing: alone, in a member, a list, a meet
and a check's argument, under a rider and beneath `maybe`, as a
generator's data, in the default not taken, at two places and where
the root holds the name, while `maybe` forgives it at its top and
`path()` takes its spelling. And a list's positions: a path through an
element the result taken doesn't hold, in a list, two lists and a
member, beside a scalar and a map taken, a sibling of an element by
index and by key, and a path to an element by its index, which names
something only where the list holds it. -/
def untakenPlaceCases : List (Decls × Val × Data) :=
  let no (r dflt : Val) : Val := .select (int 1) [(int 2, r)] (some dflt)
  let x (v : Val) : Val := m [("x", v)]
  let tt : Val := .lit (.bool true)
  let two : Option Val := some (int 2)
  let lk (t : Val) : Val := c .relate [t]
  let b1 : Val := rel 1 ["b"]
  let zz : Val := rel 1 ["zz"]
  let own : Val := m [("a", b1), ("b", int 1)]
  let off (n : ℕ) : Val := rel n ["zz"]
  let ab : Val := m [("a", b1)]
  [([], x (no (lk own) (int 1)), dm []), ([], x (no (lk (m [("a", zz)])) (int 1)), dm []),
    ([], x (no (lk (m [("a", off 2)])) (int 1)), dm []),
    ([], x (no (lk (m [("a", m [("b", off 3)])])) (int 1)), dm []),
    ([], x (no (m [("r", lk own)]) (int 1)), dm []),
    ([], m [("x", no (.meet (lk own) (.addr ⟨0, ["t"]⟩)) (int 1)), ("t", m [])], dm []),
    ([], x (no (lk (m [("a", c .maybe [p ["zz"]])])) (int 1)), dm []),
    ([], x (no (lk zz) (int 1)), dm []),
    ([], x (.when tt (m [("r", lk (m [("a", zz)]))]) two), dm []),
    ([], x (.nof (int 1) [m [("r", lk (m [("a", zz)]))]]), dm []),
    ([], x (no (lk (m [("a", p ["zz"])])) (int 1)), dm []),
    ([], x (no (lk (p ["zz"])) (int 1)), dm []),
    ([], x (no (m [("r", .meet (lk ab) (p ["zz"]))]) (int 1)), dm []),
    ([], x (no (off 3) (int 1)), dm []), ([], x (no (m [("a", off 4)]) (int 1)), dm []),
    ([], x (no (lst [off 4]) (int 1)), dm []),
    ([], x (no (m [("a", .meet (off 3) .integer)]) (int 1)), dm []),
    ([], x (no (m [("q", .when tt (m [("a", off 5)]) two)]) (int 1)), dm []),
    ([], x (no (hide (off 3)) (int 1)), dm []),
    ([], x (no (c .maybe [m [("a", off 4)]]) (int 1)), dm []),
    ([], x (no (c .each [off 3, m [("v", int 1)]]) (int 1)), dm []),
    ([], x (.select (int 1) [(int 1, int 5)] (some (off 3))), dm []),
    ([], m [("x", no (off 3) (int 1)), ("y", no (off 3) (int 1))], dm []),
    ([], m [("x", m [("y", no (off 3) (int 1))]), ("zz", int 1)], dm []),
    ([], x (no (c .maybe [off 3]) (int 1)), dm []),
    ([], x (no (.addr ⟨3, ["zz"]⟩) (int 1)), dm []),
    ([], x (no (lst [ab]) (lst [])), dm []), ([], x (no (lst [ab]) (lst [m []])), dm []),
    ([], x (no (lst [ab]) (lst [m [("b", int 1)]])), dm []),
    ([], x (no (lst [b1]) (int 1)), dm []), ([], x (no (lst [b1]) (lst [int 1])), dm []),
    ([], x (no (lst [int 1, ab]) (lst [int 1])), dm []),
    ([], x (no (lst [lst [ab]]) (lst [lst []])), dm []),
    ([], x (no (m [("l", lst [ab])]) (m [("l", lst [])])), dm []),
    ([], x (no (lst [ab]) (m [])), dm []),
    ([], x (no (lst [int 1, rel 1 ["0"]]) (lst [int 1])), dm []),
    ([], x (no (lst [m [("a", rel 2 ["1"])]]) (lst [int 1, int 2])), dm []),
    ([], x (no (lst [m [("a", rel 2 ["1"])]]) (lst [int 1])), dm []),
    ([], x (no (m [("a", rel 1 ["0"])]) (m [("b", int 1)])), dm []),
    ([], x (no (m [("a", p ["x", "0"])]) (lst [])), dm []),
    ([], m [("x", no (m [("a", p ["y", "0"])]) (int 1)), ("y", lst [int 5])], dm []),
    ([], m [("x", no (m [("a", p ["y", "1"])]) (int 1)), ("y", lst [int 5])], dm [])]

set_option maxRecDepth 8192 in
theorem untakenPlaceCases_checkable : ∀ c ∈ untakenPlaceCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem untaken_place_verdict_exact : ∀ c ∈ untakenPlaceCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (untakenPlaceCases_checkable c hc).1 (untakenPlaceCases_checkable c hc).2 v

/-- Ruling 123: a template in a result a selection doesn't take makes no
instance, so nothing reads its relative paths, whatever the result taken
holds where the template would land. Each `match` is over `1`, with a
pattern `2` that isn't taken or `1` that is. A generator's template in a
result not taken: beside an empty list, a list of one map with the
member and without, and a map; over a map's members, in a `pack`, as
the default not taken, one that climbs off the top, under an operation,
in a check and in a link's template. The result taken reads its template
still: an `each` and a `pack` whose path names nothing, and whose
template or a sibling supplies it, a level down, in a check, and as the
default taken. A spread's template in a result not taken, on a map and a
list, relative and absolute, met with a kind, beside a member of its own
and two levels deep, and one that reads its key; and in the result
taken, where a member reads it. A named template: its body is read at
its own place whether or not the result that uses it is taken, and at no
member of the result taken; and a selection in a body, used once, twice
and not at all. A selection in a result, taken and not. What a template
in a result not taken still has to name: an absolute path, a path
outside the template, and a relative path met with the generator. A
`key(n)` there asks nothing. Several arms, where each result not taken
is left unread and the one taken is read; a pattern that is a kind, a
choice and a name. And where the selection stands: in a list, met with
a value, under a rider, in a check, in a spread's template, in a
generator's template and in a disjunction's arm. Other generators: a
keyed `pack`, an `each` in an `each`, and one in a list. Last, a
template in a template. A selection in a generator's template holds
its result not taken to its paths at each instance, while a generator's
or a spread's template in that result stays unread: a generator there,
taken and not, a spread, a path to the instance's own member and one to
the template's, and a selection in the template not taken. A template
not taken leaves unread a path that climbs off the top, a generator in
it, a spread in it and a check in it. And what stands beside a
template still has to name something: the data a generator reads, a
member beside it, a value met with it, and the template of `apply`,
which stands where the call does. -/
def untakenTemplateCases : List (Decls × Val × Data) :=
  let no (r dflt : Val) : Val := .select (int 1) [(int 2, r)] (some dflt)
  let yes (r dflt : Val) : Val := .select (int 1) [(int 1, r)] (some dflt)
  let x (v : Val) : Val := m [("x", v)]
  let tt : Val := .lit (.bool true)
  let b1 : Val := rel 1 ["b"]
  let vb : Val := m [("v", b1)]
  let vb2 : Val := m [("v", b1), ("b", int 2)]
  let vw : Val := m [("v", rel 1 ["w"])]
  let vzz : Val := m [("v", p ["zz"])]
  let each (t : Val) : Val := c .each [lst [int 1], t]
  let pack (t : Val) : Val := c .pack [lst [str "k"], t]
  let e0 : Val := lst [m []]
  let k1 : Val := m [("k", int 1)]
  let q0 : Val := m [("q", m [])]
  let sp (t : Val) : Val := .map [] (some t) false
  let spq (t q : Val) : Val := .map [("q", false, q)] (some t) false
  let lsp (t : Val) : Val := .list [] (some t) false
  let T : Val := .alias "T"
  let g : Val := each vb
  let b1d : Val := rel 1 ["d"]
  [([], x (no (each b1) (lst [])), dm []), ([], x (no (each b1) e0), dm []),
    ([], x (no (each b1) (m [("b", int 1)])), dm []),
    ([], x (no g e0), dm []), ([], x (no g (lst [m [("b", int 1)]])), dm []),
    ([], x (no (m [("l", each vw)]) (m [("l", e0)])), dm []),
    ([], x (no (c .each [k1, b1]) k1), dm []), ([], x (no (pack b1) k1), dm []),
    ([], x (yes e0 g), dm []),
    ([], x (no (each (rel 3 ["b"])) (m [("a", int 1)])), dm []),
    ([], x (no (c .plus [each b1, int 1]) (int 1)), dm []),
    ([], x (no (.when tt (each b1) (some (int 2))) (int 1)), dm []),
    ([], x (no (c .relate [m [("a", each (rel 1 ["zz"]))]]) (int 1)), dm []),
    ([], x (yes (each b1) (lst [])), dm []), ([], x (yes g (int 3)), dm []),
    ([], x (yes (each vb2) (int 3)), dm []),
    ([], x (.meet (yes g (int 3)) (lst [m [("b", int 2)]])), dm []),
    ([], x (yes (m [("l", each vw)]) (int 3)), dm []),
    ([], x (yes (m [("l", each (m [("v", rel 1 ["w"]), ("w", int 4)]))]) (int 3)), dm []),
    ([], x (yes (pack vb) (int 3)), dm []), ([], x (yes (pack vb2) (int 3)), dm []),
    ([], x (yes (.when tt (each b1) (some (int 2))) (int 1)), dm []),
    ([], x (no (int 3) g), dm []), ([], x (no (int 3) (each vb2)), dm []),
    ([], x (no (sp vb) q0), dm []), ([], x (no (sp vb) (m [("q", m [("b", int 1)])])), dm []),
    ([], x (no (lsp vb) e0), dm []),
    ([], x (no (sp vzz) q0), dm []), ([], x (no (lsp vzz) e0), dm []),
    ([], x (no (sp (.meet (p ["zz"]) .integer)) (m [("q", int 1)])), dm []),
    ([], x (no (spq vb (m [])) q0), dm []),
    ([], x (no (sp (sp vb)) (m [("q", m [("r", m [])])])), dm []),
    ([], x (no (sp (m [("v", .keyUp 1)])) q0), dm []),
    ([], x (yes (spq vb (m [])) (int 3)), dm []),
    ([], x (yes (spq vb (m [("b", int 1)])) (int 3)), dm []),
    ([], x (.meet (yes (lsp vb) (int 3)) e0), dm []),
    ([], x (.meet (yes (sp vb) (int 3)) q0), dm []),
    ([], x (yes (spq vzz (m [])) (int 3)), dm []),
    ([("T", g)], x (no T e0), dm []), ([("T", each vb2)], x (no T e0), dm []),
    ([("T", g)], x (yes T e0), dm []), ([("T", each vb2)], x (yes T (int 3)), dm []),
    ([("T", no g e0)], x T, dm []), ([("T", yes g e0)], x T, dm []),
    ([("T", m [("m", no g e0)])], x T, dm []),
    ([("T", m [("m", no g e0)])], m [("x", T), ("y", T)], dm []),
    ([("T", no g e0)], x (int 1), dm []),
    ([], x (no (yes g (int 2)) e0), dm []), ([], x (yes (no g e0) (int 3)), dm []),
    ([], x (yes (yes g e0) (int 3)), dm []),
    ([], x (no (no g (int 3)) (yes e0 g)), dm []),
    ([], x (no (each vzz) e0), dm []),
    ([], x (no (each (m [("v", b1), ("w", p ["zz"])])) e0), dm []),
    ([], x (no (m [("a", rel 1 ["zz"])]) e0), dm []),
    ([], x (no (.meet g (rel 1 ["zz"])) e0), dm []),
    ([], x (no (each (m [("v", .keyUp 1)])) e0), dm []),
    ([], x (.select (int 2) [(int 1, g), (int 2, e0)] (some (int 3))), dm []),
    ([], x (.select (int 1) [(int 1, e0), (int 2, g)] none), dm []),
    ([], x (.select (int 2) [(int 1, e0), (int 2, g)] (some (int 3))), dm []),
    ([], x (.select (int 3) [(int 1, g), (int 2, g)] (some e0)), dm []),
    ([], x (.select (int 2) [(int 1, g), (int 2, each vb2)] (some e0)), dm []),
    ([], x (.select (int 1) [(.string, g)] (some e0)), dm []),
    ([], x (.select (int 1) [(.or [(0, int 2), (0, int 3)], g)] (some e0)), dm []),
    ([], x (.select (int 1) [(.integer, e0)] (some g)), dm []),
    ([("P", int 2)], x (.select (int 1) [(.alias "P", g)] (some e0)), dm []),
    ([], x (lst [no g e0, int 1]), dm []), ([], x (.meet (no g e0) e0), dm []),
    ([], x (.meet (no g e0) (lst [m [("b", int 1)]])), dm []),
    ([], x (.ride .opened (no g e0) []), dm []), ([], x (.meet (no g e0) .listKind), dm []),
    ([], x (.when tt (no g e0) (some (int 1))), dm []),
    ([], x (.map [("q", false, .any)] (some (no g e0)) false), dm []),
    ([], x (each (no g e0)), dm []),
    ([], x (.or [(0, no g e0), (0, int 3)]), dm []), ([], x (.or [(0, yes g e0), (0, int 3)]), dm []),
    ([], x (no (c .pack [lst [str "k"], vb, str "z"]) k1), dm []),
    ([], x (no (c .each [lst [lst [int 1]], c .each [lst [int 2], vb]]) (lst [e0])), dm []),
    ([], x (no (each (m [("v", c .each [lst [int 2], m [("w", rel 2 ["b"])]])])) (lst [m [("v", e0)]])), dm []),
    ([], x (no (lst [g]) (lst [e0])), dm []),
    ([], x (each (no (c .each [lst [int 2], vb]) e0)), dm []),
    ([], x (each (yes (c .each [lst [int 2], vb]) (int 3))), dm []),
    ([], x (each (no (sp vb) q0)), dm []),
    ([], x (each (m [("m", no (m [("a", b1d)]) (m [("a", int 1)]))])), dm []),
    ([], x (each (m [("m", no (m [("a", rel 2 ["d"])]) (m [("a", int 1)])), ("d", int 3)])), dm []),
    ([], x (no (each (no (m [("a", b1d)]) (int 1))) e0), dm []),
    ([], x (no (each (m [("v", rel 3 ["zz"])])) e0), dm []),
    ([], x (no (each (c .each [lst [int 2], m [("v", rel 2 ["b"])]])) (lst [e0])), dm []),
    ([], x (no (each (.map [("v", false, b1)] (some (m [("w", rel 1 ["c"])])) false)) e0), dm []),
    ([], x (no (each (.when tt vb (some (int 2)))) e0), dm []),
    ([], x (no (c .each [rel 1 ["src"], m [("v", int 1)]]) e0), dm []),
    ([], x (no (m [("a", g), ("c", rel 1 ["zz"])]) (m [("a", e0)])), dm []),
    ([], x (no (.meet g (lst [m [("w", rel 1 ["zz"])]])) e0), dm []),
    ([], x (no (c .apply [lst [int 1], vb]) e0), dm [])]

set_option maxRecDepth 8192 in
theorem untakenTemplateCases_checkable : ∀ c ∈ untakenTemplateCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem untaken_template_verdict_exact : ∀ c ∈ untakenTemplateCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (untakenTemplateCases_checkable c hc).1 (untakenTemplateCases_checkable c hc).2 v

/-- The same where the scrutinee is a path, so that the schema or the
data settles which result is taken: a member the schema writes, taken
and not, a default's value, a selection a level down and in a list, a
relative path to a sibling, an operation and a call over the path, and
a selection whose scrutinee is another's result. Where the schema
leaves the scrutinee to the data, no result is taken until the data
gives it, and then the template of the result it takes is read: a path
that names nothing there makes the data `invalid`. And a scrutinee the
schema holds to a kind, beside a pattern of that kind, which no data
could turn from the arm, so its template is read before any data. -/
def untakenTemplatePathCases : List (Decls × Val × Data) :=
  let b1 : Val := rel 1 ["b"]
  let vb : Val := m [("v", b1)]
  let vb2 : Val := m [("v", b1), ("b", int 2)]
  let each (t : Val) : Val := c .each [lst [int 1], t]
  let g : Val := each vb
  let e0 : Val := lst [m []]
  let sel (s pat r dflt : Val) : Val := .select s [(pat, r)] (some dflt)
  let k (v : Val) (y : Val) : Val := m [("k", v), ("x", y)]
  let pk : Val := p ["k"]
  let k1d : Data := dm [("k", j 1)]
  let k2d : Data := dm [("k", j 2)]
  let open1 : Val := k .integer (sel pk (int 2) g e0)
  let open2 : Val := k .integer (sel pk (int 1) g e0)
  let open3 : Val := k .integer (sel pk (int 1) (each vb2) e0)
  let open4 : Val := k .integer (.meet (sel pk (int 1) g e0) e0)
  let open5 : Val := k .integer (.meet (sel pk (int 1) g e0) (lst [m [("b", int 7)]]))
  let rk (pat r : Val) : Val := m [("x", m [("k", int 1), ("y", sel (rel 1 ["k"]) pat r e0)])]
  let chain (pat r dflt : Val) : Val :=
    m [("k", .select (int 1) [(int 1, int 2)] (some (int 3))), ("x", sel pk pat r dflt)]
  [([], k (int 1) (sel pk (int 2) g e0), dm []), ([], k (int 1) (sel pk (int 1) g e0), dm []),
    ([], k (int 1) (sel pk (int 1) (each vb2) e0), dm []),
    ([], k (int 2) (sel pk (int 2) e0 g), dm []),
    ([], k (.or [(1, int 1), (0, .integer)]) (sel pk (int 2) g e0), dm []),
    ([], k (int 1) (m [("m", sel pk (int 2) g e0)]), dm []),
    ([], k (int 1) (lst [sel pk (int 2) g e0]), dm []),
    ([], rk (int 2) g, dm []), ([], rk (int 1) g, dm []), ([], rk (int 1) (each vb2), dm []),
    ([], k (int 1) (sel (c .plus [pk, int 1]) (int 3) g e0), dm []),
    ([], k (int 1) (sel (c .plus [pk, int 1]) (int 2) g e0), dm []),
    ([], k (str "a") (sel (c .upper [pk]) (str "B") g e0), dm []),
    ([], chain (int 2) e0 g, dm []), ([], chain (int 3) e0 (each vb2), dm []),
    ([], chain (int 3) e0 g, dm []),
    ([], open1, dm []), ([], open1, k1d), ([], open1, k2d),
    ([], open2, dm []), ([], open2, k1d), ([], open2, k2d),
    ([], open3, dm []), ([], open3, k1d), ([], open3, k2d),
    ([], open4, dm []), ([], open4, k1d), ([], open4, k2d),
    ([], open5, dm []), ([], open5, k1d), ([], open5, k2d),
    ([], k .string (sel pk (int 2) g e0), dm []),
    ([], k .string (sel pk .string g e0), dm []),
    ([], k .string (sel pk .string e0 g), dm []),
    ([], k .string (sel pk .string g e0), dm [("k", js "a")]),
    ([], k .string (sel pk .string e0 g), dm [("k", js "a")])]

/-- The rows of the paths nothing evaluates, with their header. -/
def pathRowsUntaken : IO Unit := do
  IO.println "# A path in a term nothing evaluates still has to name something (ruling 107,"
  IO.println "# #984), in rows up0 on: a `match` result not taken, where a sibling conjunct"
  IO.println "# and the result taken count and the result's own members and the data don't,"
  IO.println "# and an argument of `when` or `nof`, which supplies no member to a path below"
  IO.println "# its own place. `maybe` forgives a path at its top, in a check's argument too,"
  IO.println "# and a template keeps its relative paths for its members. A `match` inside a"
  IO.println "# check's argument is held to its results as one anywhere. A check in a result"
  IO.println "# not taken has its argument where the check stands, and `path()` takes the"
  IO.println "# spelling of a path and reads nothing there."
  IO.println "# Rows uq0 on hold a `filter`, whose condition names nothing without an error."
  IO.println "# Rows ur0 on hold what lands elsewhere and what has no place: a link's"
  IO.println "# template, kept for its target, a path that climbs off the top, which names"
  IO.println "# nothing, and a list's positions."
  IO.println "# Rows us0 on hold a template in a result not taken (ruling 123, #1147): it"
  IO.println "# makes no instance, so nothing reads its relative paths, a generator's or a"
  IO.println "# spread's, at any member of the result taken, while the result taken reads"
  IO.println "# its own. An absolute path in a generator's template still has to name"
  IO.println "# something there. Rows ut0 on hold the same where the scrutinee is a path, so"
  IO.println "# that the schema or the data settles which result is taken."
  pathRows "up" untakenPathCases
  pathRows "uq" untakenPathCallCases
  pathRows "ur" untakenPlaceCases
  pathRows "us" untakenTemplateCases
  pathRows "ut" untakenTemplatePathCases
