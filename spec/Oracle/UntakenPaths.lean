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
  pathRows "up" untakenPathCases
  pathRows "uq" untakenPathCallCases
  pathRows "ur" untakenPlaceCases
