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
second result isn't taken, with no default and with one. -/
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
    ([], x (.meet (.select (int 1) [(int 1, a1), (int 2, m [("b", d1)])] none) d2), dm [])]

set_option maxRecDepth 8192 in
theorem untakenPathCases_checkable : ∀ c ∈ untakenPathCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem untaken_path_verdict_exact : ∀ c ∈ untakenPathCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (untakenPathCases_checkable c hc).1 (untakenPathCases_checkable c hc).2 v

/-- The same where the term holds a `filter`, whose condition refuses a
member and names nothing without an error: in a result not taken, and
in an argument of `when`. -/
def untakenPathCallCases : List (Decls × Val × Data) :=
  let d1 : Val := rel 1 ["d"]
  let cond : Val := m [("a", .filter (lst [int 1]) d1)]
  [([], m [("x", .select (int 1) [(int 2, cond)] (some (m [("a", int 1)])))], dm []),
    ([], m [("x", .when (.lit (.bool true)) cond (some (int 2)))], dm [])]

/-- The rows of the paths nothing evaluates, with their header. -/
def pathRowsUntaken : IO Unit := do
  IO.println "# A path in a term nothing evaluates still has to name something (ruling 107,"
  IO.println "# #984), in rows up0 on: a `match` result not taken, where a sibling conjunct"
  IO.println "# and the result taken count and the result's own members and the data don't,"
  IO.println "# and an argument of `when` or `nof` that reads its own place. `maybe` forgives"
  IO.println "# a path at its top, and a template keeps its relative paths for its members."
  IO.println "# Rows uq0 on hold a `filter`, whose condition names nothing without an error."
  pathRows "up" untakenPathCases
  pathRows "uq" untakenPathCallCases
