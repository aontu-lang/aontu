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

/-- Ruling 124: a path into the place of a `match` the schema leaves to
the data, here over `k: integer`, names what the match's sibling terms
and its results supply there, and the data's reading holds it to what
the result taken holds; a path nothing there supplies is the schema's
error, whatever the data is. First a sibling's member, read from
outside beside results that differ and results that are the same, and
by the sibling's own path; a result's path to a member the result
holds, in one result and in both, to a sibling's member, and to no
place, relative and absolute. Then a path from outside to a member
every result holds, one holds and none holds, two levels down, beside
a scalar default, with no default, a level down and in a list. A
result's path to a member another result holds, and to its own member
where the default is taken; the default's path to a sibling's member
and to no place; a path to a member beside it; a path a level up to a
sibling's member and to no place. A sibling's path to a member every
result holds, one holds and none holds. A scrutinee with a default and
one the schema settles, which take a result and hold the others to
their paths (ruling 107), and a relative scrutinee, with a result's
path to no place and one to the result's own member. Last, a `match`
that is a result, a path to the whole place, `maybe` in a result and
around a path nothing supplies, and a generator in a result, whose
template the result taken reads (ruling 123), with a relative path and
an absolute one to no place. -/
def untakenAwaitCases : List (Decls × Val × Data) :=
  let sel (pat r dflt : Val) : Val := .select (p ["k"]) [(pat, r)] (some dflt)
  let kd (fs : List (String × Val)) : Val := m (("k", .integer) :: fs)
  let k1 : Data := dm [("k", j 1)]
  let k2 : Data := dm [("k", j 2)]
  let a1 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])) (m [("d", int 1)])),
    ("y", p ["x", "d"])]
  let a2 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("a", int 1)])) (m [("d", int 1)])),
    ("y", p ["x", "d"])]
  let a3 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("a", int 1)])) (m [("d", int 1), ("e", rel 1 ["d"])]))]
  let a4 : Val := kd [("x", sel (int 1) (m [("a", rel 1 ["d"]), ("d", int 1)]) (m [("a", int 3)]))]
  let a5 : Val := kd [("x", sel (int 2) (m [("a", rel 1 ["d"]), ("d", int 1)]) (m [("a", rel 1 ["d"]), ("d", int 2)]))]
  let a6 : Val := kd [("x", .meet (sel (int 2) (m [("a", rel 1 ["d"])]) (m [("a", int 1)])) (m [("d", int 1)]))]
  let a7 : Val := kd [("x", sel (int 2) (m [("a", rel 1 ["d"])]) (m [("a", int 1)]))]
  let a8 : Val := kd [("x", sel (int 2) (m [("a", p ["zz"])]) (m [("a", int 1)]))]
  let b1 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])), ("y", p ["x", "a"])]
  let b2 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("b", int 1)])), ("y", p ["x", "a"])]
  let b3 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])), ("y", p ["x", "zz"])]
  let b4 : Val := kd [("x", sel (int 2) (m [("a", m [("b", int 5)])]) (m [("a", int 1)])),
    ("y", p ["x", "a", "b"])]
  let b5 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (int 7)), ("y", p ["x", "a"])]
  let b7 : Val := kd [("x", .select (p ["k"]) [(int 2, m [("a", int 5)])] none), ("y", p ["x", "a"])]
  let b8 : Val := kd [("x", m [("m", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)]))]),
    ("y", p ["x", "m", "a"])]
  let b9 : Val := kd [("x", sel (int 2) (lst [m [("a", int 5)]]) (lst [m [("a", int 1)]])),
    ("y", .path [.key "x", .idx 0, .key "a"])]
  let c1 : Val := kd [("x", sel (int 2) (m [("a", rel 1 ["d"])]) (m [("d", int 1)]))]
  let c2 : Val := kd [("x", sel (int 2) (m [("a", rel 1 ["d"]), ("d", int 1)]) (m [("a", int 3)]))]
  let c3 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("a", rel 1 ["d"])])) (m [("d", int 1)]))]
  let c4 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("a", rel 1 ["zz"])])) (m [("d", int 1)]))]
  let c5 : Val := kd [("x", sel (int 2) (m [("a", int 1), ("e", rel 1 ["a"])]) (m [("a", int 2)]))]
  let c6 : Val := kd [("x", .meet (sel (int 2) (m [("a", m [("b", rel 2 ["d"])])]) (m [("a", int 1)])) (m [("d", int 1)]))]
  let c7 : Val := kd [("x", .meet (sel (int 2) (m [("a", m [("b", rel 2 ["zz"])])]) (m [("a", int 1)])) (m [("d", int 1)]))]
  let d1 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("a", int 2)])) (m [("e", rel 1 ["a"])]))]
  let d2 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("b", int 2)])) (m [("e", rel 1 ["a"])]))]
  let d3 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("a", int 2)])) (m [("e", rel 1 ["zz"])]))]
  let e1 : Val := m [("k", .or [(1, int 1), (0, .integer)]), ("x", sel (int 2) (m [("a", rel 1 ["d"])]) (m [("a", int 1)]))]
  let e3 : Val := m [("k", int 1), ("x", sel (int 2) (m [("a", rel 1 ["d"])]) (m [("a", int 1)]))]
  let e4 : Val := m [("x", m [("k", .integer), ("m", .select (rel 1 ["k"]) [(int 2, m [("a", rel 1 ["d"])])] (some (m [("a", int 1)])))])]
  let e6 : Val := m [("x", m [("k", .integer), ("m", .select (rel 1 ["k"]) [(int 2, m [("a", rel 1 ["d"]), ("d", int 1)])] (some (m [("a", int 3)])))])]
  let f1 : Val := kd [("j", .integer), ("x", sel (int 2) (.select (p ["j"]) [(int 1, m [("a", rel 1 ["d"])])] (some (m [("a", int 2)]))) (m [("a", int 1)]))]
  let f3 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])), ("y", p ["x"])]
  let g1 : Val := kd [("x", sel (int 2) (m [("a", c .maybe [rel 1 ["d"]])]) (m [("a", int 1)]))]
  let g2 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", c .maybe [p ["x", "zz"]])]
  let h1 : Val := kd [("x", sel (int 2) (c .each [lst [int 1], m [("v", rel 1 ["b"])]]) (lst [m []]))]
  let h2 : Val := kd [("x", sel (int 2) (c .each [lst [int 1], m [("v", p ["zz"])]]) (lst [m []]))]
  [([], a1, dm []), ([], a1, k1), ([], a1, k2), ([], a2, k1), ([], a3, k1), ([], a4, dm []),
    ([], a4, k1), ([], a4, k2), ([], a5, k1), ([], a6, k1), ([], a7, dm []), ([], a7, k2),
    ([], a8, dm []), ([], a8, k2), ([], b1, dm []), ([], b1, k1), ([], b2, dm []), ([], b2, k1),
    ([], b2, k2), ([], b3, dm []), ([], b4, k1), ([], b4, k2), ([], b5, k1), ([], b7, k1),
    ([], b8, dm []), ([], b9, dm []), ([], c1, dm []), ([], c1, k1), ([], c1, k2), ([], c2, k1),
    ([], c3, k1), ([], c4, dm []), ([], c5, dm []), ([], c6, k1), ([], c7, dm []), ([], d1, k1),
    ([], d2, dm []), ([], d2, k1), ([], d3, dm []), ([], e1, dm []), ([], e3, dm []),
    ([], e4, dm []), ([], e4, dm [("x", dm [("k", j 2)])]), ([], e6, dm []),
    ([], e6, dm [("x", dm [("k", j 2)])]), ([], f1, dm []), ([], f3, dm []), ([], g1, dm []),
    ([], g1, k2), ([], g2, k1), ([], h1, dm []), ([], h1, k2), ([], h2, dm [])]

/-- The same with more readers and more shapes of result. List results:
a path to an element one result holds and none holds, and to a member
of an element, one holds and none. A path through another path that
waits on the place, to a member a result holds and to no place, and
three steps long; a `match` whose scrutinee reads the place, read by a
path in turn, and one whose scrutinee names nothing; and a path through
a path to the whole place, to no place. A `match` that is a result,
over a scrutinee the schema settles, read at the member of the result
it takes and of the one it doesn't, and over the same scrutinee as the
outer one; two matches met at one place, read at a member one holds and
at no place; a `match` a level down over another scrutinee. The shapes
of a result: hidden, an optional member, a member under the result's
spread, a meet, a default that is a path, to a member it supplies and
to no place, a generator's output, likewise, a sibling that holds a kind, a sibling
that is a path, and a member that is a call. The readers: a call over a
path nothing supplies, a member beside one that reads a path a result
supplies, `maybe` and a disjunction over such a path, a list over it
and one nothing supplies, an operation over each, a disjunction over a
path nothing supplies, and a path met with a kind it conflicts with, to
a result's member and to a sibling's. Then the data: a member only the
data gives, which the schema can't name, and a kind a sibling supplies;
a scrutinee with a default, an optional one, a map, a `match` with two
patterns, and a scrutinee with a default beside a sibling's member.
Last, a result that is an operation over two maps, which may supply the
member. -/
def untakenAwaitReadCases : List (Decls × Val × Data) :=
  let sel (pat r dflt : Val) : Val := .select (p ["k"]) [(pat, r)] (some dflt)
  let kd (fs : List (String × Val)) : Val := m (("k", .integer) :: fs)
  let k1 : Data := dm [("k", j 1)]
  let k2 : Data := dm [("k", j 2)]
  let l02 : Val := kd [("x", sel (int 2) (lst [int 1, int 2]) (lst [int 3])), ("y", .path [.key "x", .idx 1])]
  let l03 : Val := kd [("x", sel (int 2) (lst [int 1, int 2]) (lst [int 3])), ("y", .path [.key "x", .idx 2])]
  let l04 : Val := kd [("x", sel (int 2) (lst [m [("a", int 1)]]) (lst [m [("b", int 2)]])),
    ("y", .path [.key "x", .idx 0, .key "a"])]
  let l05 : Val := kd [("x", sel (int 2) (lst [m [("a", int 1)]]) (lst [m [("b", int 2)]])),
    ("y", .path [.key "x", .idx 0, .key "c"])]
  let c01 : Val := kd [("x", sel (int 2) (m [("a", m [("b", int 1)])]) (m [("a", m [("c", int 2)])])),
    ("y", p ["x", "a"]), ("z", p ["y", "b"])]
  let c02 : Val := kd [("x", sel (int 2) (m [("a", m [("b", int 1)])]) (m [("a", m [("c", int 2)])])),
    ("y", p ["x", "a"]), ("z", p ["y", "zz"])]
  let c03 : Val := kd [("x", sel (int 2) (m [("a", m [("b", int 1)])]) (m [("a", m [("c", int 2)])])),
    ("y", p ["x"]), ("w", p ["y"]), ("z", p ["w", "a", "b"])]
  let c05 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("a", int 2)])),
    ("z", .select (p ["x", "a"]) [(int 1, m [("r", int 1)])] (some (m [("r", int 2)]))),
    ("y", p ["z", "r"])]
  let c06 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("a", int 2)])),
    ("z", .select (p ["x", "zz"]) [(int 1, m [("r", int 1)])] (some (m [("r", int 2)])))]
  let c07 : Val := kd [("x", sel (int 2) (m [("a", m [("b", int 1)])]) (m [("a", m [("c", int 2)])])),
    ("y", p ["x"]), ("z", p ["y", "a", "zz"])]
  let n01 : Val := m [("j", int 1), ("k", .integer), ("x", sel (int 2) (.select (p ["j"]) [(int 1, m [("d", int 1)])] (some (m [("e", int 2)]))) (m [("a", int 1)])),
    ("y", p ["x", "d"])]
  let n02 : Val := m [("j", int 1), ("k", .integer), ("x", sel (int 2) (.select (p ["j"]) [(int 1, m [("d", int 1)])] (some (m [("e", int 2)]))) (m [("a", int 1)])),
    ("y", p ["x", "e"])]
  let n03 : Val := kd [("x", sel (int 2) (sel (int 3) (m [("d", int 1)]) (m [("e", int 2)])) (m [("a", int 1)])),
    ("y", p ["x", "e"])]
  let n04 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])) (sel (int 3) (m [("c", int 1)]) (m [("d", int 1)]))),
    ("y", p ["x", "d"])]
  let n05 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])) (sel (int 3) (m [("c", int 1)]) (m [("d", int 1)]))),
    ("y", p ["x", "zz"])]
  let n07 : Val := m [("j", .integer), ("k", .integer), ("x", m [("m", .select (p ["j"]) [(int 1, m [("a", int 1)])] (some (m [("b", int 2)])))]),
    ("y", p ["x", "m", "b"])]
  let n08 : Val := m [("j", .integer), ("k", .integer), ("x", m [("m", .select (p ["j"]) [(int 1, m [("a", int 1)])] (some (m [("b", int 2)])))]),
    ("y", p ["x", "m", "zz"])]
  let d03 : Val := kd [("x", hide (sel (int 2) (m [("d", int 1)]) (m [("a", int 1)]))), ("y", p ["x", "d"])]
  let d06 : Val := kd [("x", sel (int 2) (mo [("d", true, int 1)]) (m [("a", int 1)])), ("y", p ["x", "d"])]
  let d07 : Val := kd [("x", sel (int 2) (.map [("a", false, m [])] (some (m [("v", int 1)])) false) (m [("b", int 1)])),
    ("y", p ["x", "a", "v"])]
  let d08 : Val := kd [("x", sel (int 2) (.meet (m [("a", int 1)]) (m [("d", int 2)])) (m [("b", int 1)])),
    ("y", p ["x", "d"])]
  let d09 : Val := m [("p", m [("q", int 1)]), ("k", .integer), ("x", sel (int 2) (m [("a", int 1)]) (p ["p"])),
    ("y", p ["x", "q"])]
  let d10 : Val := m [("p", m [("q", int 1)]), ("k", .integer), ("x", sel (int 2) (m [("a", int 1)]) (p ["p"])),
    ("y", p ["x", "zz"])]
  let d12 : Val := kd [("x", sel (int 2) (c .each [lst [int 1], m [("v", int 1)]]) (lst [])),
    ("y", .path [.key "x", .idx 0, .key "v"])]
  let d13 : Val := kd [("x", sel (int 2) (c .each [lst [int 1], m [("v", int 1)]]) (lst [])),
    ("y", .path [.key "x", .idx 0, .key "zz"])]
  let d16 : Val := kd [("x", .meet (sel (int 2) (m [("d", int 1)]) (m [("a", int 1)])) (m [("a", .integer)])),
    ("y", p ["x", "d"])]
  let d17 : Val := m [("p", m [("d", int 1)]), ("k", .integer), ("x", .meet (sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])) (p ["p"])),
    ("y", p ["x", "d"])]
  let d19 : Val := kd [("x", sel (int 2) (m [("a", c .add [p ["k"], int 1]), ("d", int 1)]) (m [("a", int 1)])),
    ("y", p ["x", "d"])]
  let w02 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", c .add [p ["x", "zz"], int 1])]
  let w03 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", m [("m", p ["x", "a"]), ("n", rel 1 ["m"])])]
  let w04 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", c .maybe [p ["x", "a"]])]
  let w05 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", .or [(0, p ["x", "a"]), (0, str "z")])]
  let w06 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", lst [p ["x", "a"], p ["x", "zz"]])]
  let w07 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", c .plus [int 1, p ["x", "a"]])]
  let w08 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", c .plus [int 1, p ["x", "zz"]])]
  let w09 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", .or [(0, p ["x", "zz"]), (0, str "z")])]
  let w10 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])),
    ("y", .meet (p ["x", "a"]) .string)]
  let w11 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])) (m [("d", int 1)])),
    ("y", .meet (p ["x", "d"]) .string)]
  let u01 : Val := kd [("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])), ("y", p ["x", "d"])]
  let u02 : Val := kd [("x", .meet (sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])) (m [("d", .integer)])),
    ("y", p ["x", "d"])]
  let u03 : Val := m [("k", .or [(1, int 1), (0, .integer)]), ("x", sel (int 2) (m [("a", rel 1 ["d"]), ("d", int 1)]) (m [("a", int 3)]))]
  let u04 : Val := mo [("k", true, .integer), ("x", false, .meet (sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])) (m [("d", int 1)])),
    ("y", false, p ["x", "d"])]
  let u05 : Val := m [("p", m [("t", .string)]), ("x", .select (p ["p"]) [(m [("t", str "a")], m [("d", int 1)])] (some (m [("e", int 2)]))),
    ("y", p ["x", "d"])]
  let u06 : Val := kd [("x", .select (p ["k"]) [(int 2, m [("d", int 1)]), (int 3, m [("d", int 2)])] none),
    ("y", p ["x", "d"])]
  let u07 : Val := m [("k", .or [(1, int 1), (0, .integer)]), ("x", .meet (sel (int 2) (m [("a", int 5)]) (m [("a", int 1)])) (m [("d", int 1)])),
    ("y", p ["x", "d"])]
  let d14 : Val := kd [("x", sel (int 2) (c .plus [m [("a", int 1)], m [("d", int 2)]]) (m [("b", int 1)])),
    ("y", p ["x", "d"])]
  [([], l02, dm []), ([], l02, k1), ([], l03, dm []), ([], l04, k2), ([], l05, dm []),
    ([], c01, dm []), ([], c01, k1), ([], c01, k2), ([], c02, dm []), ([], c03, dm []),
    ([], c03, k1), ([], c05, k1), ([], c06, dm []), ([], c07, dm []), ([], n01, dm []),
    ([], n01, k1), ([], n02, dm []), ([], n03, dm []), ([], n03, k1), ([], n04, k1),
    ([], n05, dm []), ([], n07, dm []), ([], n07, dm [("j", j 1)]), ([], n08, dm []),
    ([], d03, dm []), ([], d03, k1), ([], d06, dm []), ([], d06, k1), ([], d07, dm []),
    ([], d07, k1), ([], d07, k2), ([], d08, k1), ([], d09, dm []), ([], d09, k1), ([], d10, dm []),
    ([], d12, dm []), ([], d12, k2), ([], d13, dm []), ([], d16, k1), ([], d16, k2), ([], d17, k1),
    ([], d19, dm []), ([], d19, k1), ([], w02, dm []), ([], w03, k1), ([], w04, k1),
    ([], w05, dm []), ([], w06, dm []), ([], w07, k1), ([], w08, dm []), ([], w09, k1),
    ([], w10, dm []), ([], w10, k1), ([], w11, k1),
    ([], u01, dm [("k", j 1), ("x", dm [("d", j 7)])]), ([], u02, dm [("x", dm [("d", j 7)])]),
    ([], u02, dm [("k", j 1), ("x", dm [("d", j 7)])]), ([], u03, dm []), ([], u04, k2),
    ([], u05, dm [("p", dm [("t", js "a")])]), ([], u05, dm [("p", dm [("t", js "b")])]),
    ([], u06, k2), ([], u06, dm [("k", j 5)]), ([], u07, dm []), ([], d14, dm []), ([], d14, k1)]

/-- The same where a spread's template stands at the place. A result's
spread: a member it reaches; a member the template doesn't give, which
waits for the data too, since a member under a template supplies the
rest of the path whatever it is, the conservative reading; and a member
no result holds, which is the schema's error. A sibling's spread over a
result's member, over a member nothing holds, and over the member of
the result not taken; a spread in a list result, at an element it
reaches and past the last; a spread a level down; a spread on the
parent of the place, over a member of the place and over the place, to
a member it gives and to no place; a result's spread over a sibling's
member; a spread in the default, beside a member only the other result
holds, alone and with a sibling; a template's own spread, two levels
down; scalar results beside a sibling's map; a spread over a member
that holds a scalar; a reader whose key sorts before the place, to no
place; and a sibling's spread, read below a member to one it doesn't
give and at the member. Then a path as a term at the place: a sibling
that is a path to another `match`'s place and a result's member that is
one, each to a member it supplies and to no place; a result's path that
leads back through the result; a sibling path to a settled map; results
that conflict, a member, a whole result and a list met with a map; and
a sibling path through a path that waits, to a member it supplies and
to no place. Last, with no data, a template met with the `match`, to a
member it doesn't give, and a spread in the default beside a sibling:
each waits, the conservative reading ruling 145 keeps (#1205). -/
def untakenAwaitSpreadCases : List (Decls × Val × Data) :=
  let sel (pat r dflt : Val) : Val := .select (p ["k"]) [(pat, r)] (some dflt)
  let kd (fs : List (String × Val)) : Val := m (("k", .integer) :: fs)
  let k1 : Data := dm [("k", j 1)]
  let k2 : Data := dm [("k", j 2)]
  let e01 : Val := kd [("x", sel (int 2) (.map [("a", false, m [])] (some (m [("v", int 1)])) false) (m [("b", int 1)])),
    ("y", p ["x", "a", "v"])]
  let e02 : Val := kd [("x", sel (int 2) (.map [("a", false, m [])] (some (m [("v", int 1)])) false) (m [("b", int 1)])),
    ("y", p ["x", "a", "zz"])]
  let e03 : Val := kd [("x", sel (int 2) (.map [] (some (m [("v", int 1)])) false) (m [("b", int 1)])),
    ("y", p ["x", "a", "v"])]
  let e04 : Val := kd [("x", .meet (sel (int 2) (m [("a", m [])]) (m [("b", int 1)])) (.map [] (some (m [("v", int 1)])) false)),
    ("y", p ["x", "a", "v"])]
  let e05 : Val := kd [("x", .meet (sel (int 2) (m [("a", m [])]) (m [("b", int 1)])) (.map [] (some (m [("v", int 1)])) false)),
    ("y", p ["x", "zz", "v"])]
  let e06 : Val := kd [("x", .meet (sel (int 2) (m [("a", m [])]) (m [("b", m [])])) (.map [] (some (m [("v", int 1)])) false)),
    ("y", p ["x", "b", "v"])]
  let e07 : Val := kd [("x", sel (int 2) (.list [m []] (some (m [("v", int 1)])) false) (lst [m [("b", int 1)]])),
    ("y", .path [.key "x", .idx 0, .key "v"])]
  let e08 : Val := kd [("x", sel (int 2) (.list [m []] (some (m [("v", int 1)])) false) (lst [m [("b", int 1)]])),
    ("y", .path [.key "x", .idx 1, .key "v"])]
  let e09 : Val := kd [("x", sel (int 2) (m [("a", .map [("b", false, m [])] (some (m [("v", int 1)])) false)]) (m [("b", int 1)])),
    ("y", p ["x", "a", "b", "v"])]
  let e10 : Val := kd [("t", .map [("x", false, sel (int 2) (m [("a", m [])]) (m [("b", m [])]))] (some (.map [] (some (m [("v", int 1)])) false)) false),
    ("y", p ["t", "x", "a", "v"])]
  let e11 : Val := kd [("t", .map [("x", false, sel (int 2) (m [("a", int 5)]) (m [("a", int 1)]))] (some (m [("d", int 1)])) false),
    ("y", p ["t", "x", "d"])]
  let e12 : Val := kd [("t", .map [("x", false, sel (int 2) (m [("a", int 5)]) (m [("a", int 1)]))] (some (m [("d", int 1)])) false),
    ("y", p ["t", "x", "zz"])]
  let e13 : Val := kd [("x", .meet (sel (int 2) (.map [] (some (m [("v", int 1)])) false) (m [("b", int 1)])) (m [("a", m [])])),
    ("y", p ["x", "a", "v"])]
  let e14 : Val := kd [("x", sel (int 2) (m [("a", m [])]) (.map [] (some (m [("v", int 1)])) false)),
    ("y", p ["x", "a", "v"])]
  let e15 : Val := kd [("x", .meet (sel (int 2) (m [("a", m [])]) (.map [] (some (m [("v", int 1)])) false)) (m [("c", int 1)])),
    ("y", p ["x", "a", "v"])]
  let e16 : Val := kd [("x", sel (int 2) (.map [("a", false, m [("c", m [])])] (some (.map [] (some (m [("w", int 1)])) false)) false) (m [("b", int 1)])),
    ("y", p ["x", "a", "c", "w"])]
  let e17 : Val := kd [("x", .meet (sel (int 2) (int 5) (int 6)) (m [("d", int 1)])), ("y", p ["x", "d"])]
  let e18 : Val := kd [("x", sel (int 2) (.map [("a", false, int 5)] (some (m [("v", int 1)])) false) (m [("b", int 1)])),
    ("y", p ["x", "a", "v"])]
  let e19 : Val := m [("a", p ["x", "zz"]), ("k", .integer), ("x", sel (int 2) (m [("a", int 5)]) (m [("a", int 1)]))]
  let e21 : Val := kd [("x", .meet (sel (int 2) (m [("a", m [])]) (m [("b", int 1)])) (.map [] (some (m [("v", int 1)])) false)),
    ("y", p ["x", "a", "zz"])]
  let e22 : Val := kd [("x", .meet (sel (int 2) (m [("a", m [])]) (m [("b", int 1)])) (.map [] (some (m [("v", int 1)])) false)),
    ("y", p ["x", "a"])]
  let f01 : Val := kd [("j", .integer), ("p", .select (p ["j"]) [(int 1, m [("d", int 1)])] (some (m [("e", int 2)]))),
    ("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])) (p ["p"])),
    ("y", p ["x", "d"])]
  let f02 : Val := kd [("j", .integer), ("p", .select (p ["j"]) [(int 1, m [("d", int 1)])] (some (m [("e", int 2)]))),
    ("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])) (p ["p"])),
    ("y", p ["x", "zz"])]
  let f03 : Val := kd [("j", .integer), ("p", .select (p ["j"]) [(int 1, m [("d", int 1)])] (some (m [("e", int 2)]))),
    ("x", sel (int 2) (m [("a", p ["p"])]) (m [("b", int 1)])), ("y", p ["x", "a", "d"])]
  let f04 : Val := kd [("j", .integer), ("p", .select (p ["j"]) [(int 1, m [("d", int 1)])] (some (m [("e", int 2)]))),
    ("x", sel (int 2) (m [("a", p ["p"])]) (m [("b", int 1)])), ("y", p ["x", "a", "zz"])]
  let f05 : Val := kd [("x", sel (int 2) (m [("a", p ["y"])]) (m [("b", int 1)])), ("y", p ["x", "a", "q"])]
  let f10 : Val := kd [("t", m [("d", int 1)]), ("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])) (p ["t"])),
    ("y", p ["x", "d"])]
  let f11 : Val := kd [("x", sel (int 2) (m [("a", .meet (int 1) (str "s"))]) (m [("b", int 1)])),
    ("y", p ["x", "a"])]
  let f12 : Val := kd [("x", sel (int 2) (.meet (int 1) (str "s")) (m [("a", int 1)])), ("y", p ["x", "a"])]
  let f13 : Val := kd [("x", sel (int 2) (.meet (lst [int 1]) (m [("a", int 1)])) (m [("a", int 1)])),
    ("y", p ["x", "a"])]
  let f15 : Val := kd [("j", .integer), ("p", .select (p ["j"]) [(int 1, m [("d", int 1)])] (some (m [("e", int 2)]))),
    ("y", p ["p"]), ("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])) (p ["y"])),
    ("z", p ["x", "d"])]
  let f16 : Val := kd [("j", .integer), ("p", .select (p ["j"]) [(int 1, m [("d", int 1)])] (some (m [("e", int 2)]))),
    ("y", p ["p"]), ("x", .meet (sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])) (p ["y"])),
    ("z", p ["x", "zz"])]
  [([], e01, dm []), ([], e01, k1), ([], e01, k2), ([], e02, dm []), ([], e02, k2),
    ([], e03, dm []), ([], e04, k1), ([], e04, k2), ([], e05, dm []), ([], e06, k2), ([], e07, k1),
    ([], e07, k2), ([], e08, dm []), ([], e09, k2), ([], e10, k2), ([], e11, k1), ([], e12, dm []),
    ([], e13, k2), ([], e14, dm []), ([], e15, k2), ([], e16, k2), ([], e17, dm []), ([], e17, k1),
    ([], e18, k2), ([], e19, dm []), ([], e21, k2), ([], e22, k2),
    ([], f01, dm [("k", j 2), ("j", j 1)]), ([], f01, dm [("k", j 2), ("j", j 2)]), ([], f02, dm []),
    ([], f03, dm [("k", j 2), ("j", j 1)]), ([], f03, dm [("k", j 2), ("j", j 2)]),
    ([], f03, dm [("k", j 1), ("j", j 1)]), ([], f04, dm []), ([], f05, dm []), ([], f10, k2),
    ([], f11, dm []), ([], f11, k2), ([], f12, k2), ([], f12, k1), ([], f13, k1),
    ([], f15, dm [("k", j 2), ("j", j 1)]), ([], f16, dm []),
    ([], e21, dm []), ([], e15, dm [])]

/-- The same where a `match` or a call reads the path as data, which
the data can't give either. A scrutinee into the place, to a member no
result holds, also with that member in the data, and in a result; the
source of a generator and of an aggregate, likewise. A `match` whose
scrutinee reads its own place is the data's to settle, beside a map. A
scrutinee to a member a result holds; a pattern to no place; a
generator's source in a result; a scrutinee in a result, to a member
the result holds; a scrutinee a level down; to a member one result
holds; beside a result's path; two levels down; and through a path that
waits. Last, more on a `match` that reads its own place: a path from
elsewhere to a member nothing holds there, such a `match` in a result
of another, over a member nothing holds, a path to its scrutinee, and
one beside a map that holds it. -/
def untakenAwaitDataCases : List (Decls × Val × Data) :=
  let sel (pat r dflt : Val) : Val := .select (p ["k"]) [(pat, r)] (some dflt)
  let kd (fs : List (String × Val)) : Val := m (("k", .integer) :: fs)
  let k1 : Data := dm [("k", j 1)]
  let k2 : Data := dm [("k", j 2)]
  let h03 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])),
    ("y", .select (p ["x", "s"]) [(int 1, int 5)] (some (int 6)))]
  let h04 : Val := kd [("x", sel (int 2) (m [("a", .select (p ["x", "s"]) [(int 1, int 5)] (some (int 6)))]) (m [("b", int 1)]))]
  let h06 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])),
    ("y", c .each [p ["x", "items"], m [("v", int 1)]])]
  let h07 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])),
    ("y", c .sum [p ["x", "nums"]])]
  let h12 : Val := m [("v", .meet (m [("x", .number)]) (.select (p ["v", "x"]) [(int 1, m [("y", int 1)])] (some (m [("y", int 2)]))))]
  let h13 : Val := kd [("x", sel (int 2) (m [("s", int 1)]) (m [("b", int 1)])),
    ("y", .select (p ["x", "s"]) [(int 1, int 5)] (some (int 6)))]
  let h14 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])),
    ("y", .select (int 1) [(p ["x", "s"], int 5)] (some (int 6)))]
  let h15 : Val := kd [("x", sel (int 2) (m [("a", c .each [p ["x", "items"], m [("v", int 1)]])]) (m [("b", int 1)]))]
  let h16 : Val := kd [("x", sel (int 2) (m [("a", .select (p ["x", "s"]) [(int 1, int 5)] (some (int 6))), ("s", int 1)]) (m [("b", int 1)]))]
  let h19 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])),
    ("y", m [("n", .select (p ["x", "s"]) [(int 1, int 5)] (some (int 6)))])]
  let h20 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])),
    ("y", .select (p ["x", "a"]) [(int 1, int 5)] (some (int 6)))]
  let h21 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])),
    ("y", .select (p ["x", "s"]) [(int 1, m [("q", p ["x", "t"])])] (some (int 6)))]
  let h22 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])),
    ("y", .select (p ["x", "s", "t"]) [(int 1, int 5)] (some (int 6)))]
  let h24 : Val := kd [("x", sel (int 2) (m [("a", int 1)]) (m [("b", int 1)])),
    ("y", p ["x", "a"]), ("z", .select (p ["y"]) [(int 1, int 5)] (some (int 6)))]
  let i02 : Val := m [("order", .select (p ["order", "status"]) [(str "shipped", m [("trackingNo", .string)])] (some (m []))),
    ("y", p ["order", "zz"])]
  let i10 : Val := kd [("x", sel (int 2) (m [("a", .select (p ["x", "a", "s"]) [(int 1, m [("p", int 1)])] (some (m [("p", int 2)])))]) (m [("b", int 1)]))]
  let i13 : Val := m [("v", .meet (m [("x", .number)]) (.select (p ["v", "x"]) [(int 1, m [("y", int 1)])] (some (m [("y", int 2)])))),
    ("w", p ["v", "x"])]
  let i14 : Val := m [("order", .meet (m [("status", .string)]) (.select (p ["order", "status"]) [(str "shipped", m [("trackingNo", .string)])] (some (m [])))),
    ("y", p ["order", "status"])]
  [([], h03, dm []), ([], h03, dm [("k", j 2), ("x", dm [("s", j 1)])]), ([], h04, dm []),
    ([], h06, dm []), ([], h07, dm [("k", j 2), ("x", dm [("nums", jl [j 1, j 2])])]),
    ([], h12, dm [("v", dm [("x", j 1), ("y", j 1)])]),
    ([], h12, dm [("v", dm [("x", j 1), ("y", j 2)])]), ([], h13, dm []), ([], h13, k2),
    ([], h13, k1), ([], h14, dm []), ([], h15, dm []), ([], h16, k2), ([], h16, k1),
    ([], h19, dm []), ([], h20, k2), ([], h20, k1), ([], h21, dm []), ([], h22, dm []),
    ([], h24, k2), ([], h24, k1), ([], i02, dm []), ([], i10, dm []),
    ([], i13, dm [("v", dm [("x", j 1)])]), ([], i14, dm []),
    ([], i14, dm [("order", dm [("status", js "placed")])])]

/-- Ruling 125 (#1143): a result's disjunctions read as a member's do, so
an arm whose path names nothing drops out, in the result taken and in
one not taken, whose arms read the tree where the selection stands, as
its paths do (ruling 107). Each `match` is over `1`. The arm `.d | "z"`
in a map the result taken holds and in one not taken; preferred, beside
a kind, not taken; in the default taken; as the whole result, taken and
not; beside a member the result taken holds, which keeps both arms, and
one a result not taken holds, which doesn't count; under a scrutinee
the data settles, with no data and either way; in a list; beside a
member equal to the other arm; reading a sibling of the selection,
which keeps both arms; in a `match` the result taken holds; in a meet
of two disjunctions; not taken, beside the member the result taken
holds; with data that agrees, data that doesn't, and data that supplies
the member; with both arms naming nothing, taken and not; by an
absolute path, taken and not; not taken, beside a member the result
taken holds; a lone preference not taken; with data for a default
taken; with data a taken result refuses; a level down; and three arms,
alone and with one preferred. Last, a lone preference in a result not
taken, which is no choice there, so its path still has to name
something (ruling 107): one that reads another preference, an arm it
prefers, a disjunction it prefers, one beside a member the result
itself holds, one to a member the result taken holds, an absolute one,
the whole result, and one met with a kind; and a disjunction whose
preferred arm stands first. -/
def untakenArmCases : List (Decls × Val × Data) :=
  let d1 : Val := rel 1 ["d"]
  let z : Val := str "z"
  let dz : Val := .or [(0, d1), (0, z)]
  let yes (r dflt : Val) : Val := .select (int 1) [(int 1, r)] (some dflt)
  let no (r dflt : Val) : Val := .select (int 1) [(int 2, r)] (some dflt)
  let x (v : Val) : Val := m [("x", v)]
  let a1 : Val := m [("a", int 1)]
  let kx (v : Val) : Val := m [("k", .integer), ("x", v)]
  let byK (r dflt : Val) : Val := .select (p ["k"]) [(int 1, r)] (some dflt)
  let xa (s : String) : Data := dm [("x", dm [("a", js s)])]
  [([], x (yes (m [("a", dz)]) (int 3)), dm []),
    ([], x (no (m [("a", dz)]) a1), dm []),
    ([], x (no (m [("a", .or [(1, d1), (0, .string)])]) a1), dm []),
    ([], x (no a1 (m [("a", dz)])), dm []),
    ([], x (yes dz (int 3)), dm []),
    ([], x (no dz (int 3)), dm []),
    ([], x (yes (m [("a", dz), ("d", int 2)]) (int 3)), dm []),
    ([], x (no (m [("a", dz), ("d", int 2)]) a1), dm []),
    ([], kx (byK (m [("a", dz)]) a1), dm []),
    ([], kx (byK (m [("a", dz)]) a1), dm [("k", j 1)]),
    ([], kx (byK (m [("a", dz)]) a1), dm [("k", j 2)]),
    ([], x (yes (lst [dz]) (int 3)), dm []),
    ([], x (yes (m [("a", dz), ("d", z)]) (int 3)), dm []),
    ([], m [("x", yes (m [("a", .or [(0, rel 2 ["y"]), (0, z)])]) (int 3)), ("y", str "w")], dm []),
    ([], x (yes (yes (m [("a", dz)]) (int 3)) (int 4)), dm []),
    ([], x (yes (m [("a", .meet dz (.or [(0, z), (0, str "y")]))]) (int 3)), dm []),
    ([], x (no (m [("a", dz)]) (m [("a", z), ("d", z)])), dm []),
    ([], x (yes (m [("a", dz)]) (int 3)), xa "z"),
    ([], x (yes (m [("a", dz)]) (int 3)), xa "q"),
    ([], x (yes (m [("a", dz)]) (int 3)), dm [("x", dm [("d", js "w"), ("a", js "w")])]),
    ([], x (yes (m [("a", .or [(0, d1), (0, rel 1 ["e"])])]) (int 3)), dm []),
    ([], x (no (m [("a", .or [(0, d1), (0, rel 1 ["e"])])]) a1), dm []),
    ([], x (yes (m [("a", .or [(0, p ["x", "d"]), (0, z)])]) (int 3)), dm []),
    ([], x (no (m [("a", .or [(0, p ["x", "d"]), (0, z)]), ("d", int 2)]) a1), dm []),
    ([], x (no (m [("a", dz)]) (m [("a", int 1), ("d", int 5)])), dm []),
    ([], x (no (m [("a", .pref 1 d1)]) a1), dm []),
    ([], x (no (int 3) (m [("a", dz)])), xa "z"),
    ([], kx (byK (m [("a", dz)]) a1), dm [("k", j 1), ("x", dm [("a", js "q")])]),
    ([], x (yes (m [("b", m [("a", .or [(0, rel 2 ["d"]), (0, z)])])]) (int 3)), dm []),
    ([], x (yes (m [("a", .or [(0, d1), (0, z), (0, str "y")])]) (int 3)), dm []),
    ([], x (yes (m [("a", .or [(0, d1), (1, z), (0, str "y")])]) (int 3)), dm []),
    ([], x (no (m [("a", .pref 1 (rel 1 ["b"])), ("b", .pref 1 (str "q"))]) a1), dm []),
    ([], x (no (m [("a", .or [(1, d1), (0, z)])]) a1), dm []),
    ([], x (no (m [("a", .pref 1 dz)]) a1), dm []),
    ([], x (no (m [("a", .pref 1 d1), ("d", int 2)]) a1), dm []),
    ([], x (no (m [("a", .pref 1 d1)]) (m [("a", int 1), ("d", int 5)])), dm []),
    ([], x (no (m [("a", .pref 1 (p ["y"]))]) a1), dm []),
    ([], x (no (.pref 1 d1) (int 3)), dm []),
    ([], x (no (m [("a", .meet (.pref 1 d1) .string)]) a1), dm []),
    ([], x (no (m [("a", .or [(1, str "q"), (0, d1)])]) a1), dm [])]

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
  IO.println "# Rows uu0 on hold a path into the place of a `match` the schema leaves to the"
  IO.println "# data (ruling 124, #1142): it names what the match's sibling terms and its"
  IO.println "# results supply there, and the data's reading holds it to what the result"
  IO.println "# taken holds. A path nothing there supplies is the schema's error, whatever"
  IO.println "# the data is. Rows uv0 on hold more readers and shapes of result, rows ux0 on"
  IO.println "# a spread's template at the place, under which a member supplies the rest of"
  IO.println "# the path whatever it is (ruling 145, #1205, keeps that reading), and a path"
  IO.println "# as a term there, and rows uy0 on a path that a `match` or a call reads as"
  IO.println "# data."
  IO.println "# Rows uz0 on hold a disjunction in a `match` result (ruling 125, #1143): its"
  IO.println "# arms read as a member's do, so an arm whose path names nothing drops out, in"
  IO.println "# the result taken and in one not taken, whose arms read the tree where the"
  IO.println "# selection stands. A lone preference there is no choice, so its path still"
  IO.println "# has to name something."
  pathRows "up" untakenPathCases
  pathRows "uq" untakenPathCallCases
  pathRows "ur" untakenPlaceCases
  pathRows "us" untakenTemplateCases
  pathRows "ut" untakenTemplatePathCases
  pathRows "uu" untakenAwaitCases
  pathRows "uv" untakenAwaitReadCases
  pathRows "ux" untakenAwaitSpreadCases
  pathRows "uy" untakenAwaitDataCases
  pathRows "uz" untakenArmCases
