import Oracle.Base

/-! The oracle's cases for a path to a place that computes its value at its top. -/

open Aontu
open Case

/-- Ruling 104: a path reads a call or an operation over a relative
path, at the top of the place it names, where the place stands, as it
reads a place that is itself a relative path. Each schema holds an `n`,
an `se` or an `l` at the root that the copy would read, beside the one
the place reads, and each is tried against the value the place holds
and the one a copy would make. An operation and a call; the path
written before its target; a call of a call; a meet, written after its
path too, and a hidden value at the top; a use of a name whose body is an operation, and of a name
of that name; a path into a use of a name whose body holds the
operation at a member; a fold, alone, written first, inside an
operation and inside a call; a second path to the first; a place deep
in the document read from a place beside another `n`; an element of a
list; `copy` of the path; and a string built from a sibling. Then what
a copy still reads again where it stands: a default at the top, a
member of a map and an element of a list. And a place whose operand
the data supplies: with no data the path waits as the call does, alone,
in a list and under `hide`, and with the data it reads the value. Last,
what stands at the top: a fold over a list written in place, whose
elements are its operands, and `copy` of a relative path, written
after its path. -/
def placeTopCases : List (Decls × Val × Data) :=
  let n1 : Val := rel 1 ["n"]
  let plus (a b : Val) : Val := c .plus [a, b]
  let op : Val := plus n1 (int 1)
  let x (v : Val) : Val := m [("n", int 1), ("m", v)]
  let top (v : Val) : Val := m [("n", int 10), ("x", x v), ("y", p ["x", "m"])]
  let first (v : Val) : Val := m [("y", p ["x", "m"]), ("n", int 10), ("x", x v)]
  let y (d : Data) : Data := dm [("y", d)]
  let up (v : Val) : Val := c .upper [v]
  let se (v : Val) : Val :=
    m [("se", str "z"), ("x", m [("se", str "a"), ("u", v)]), ("y", p ["x", "u"])]
  let l1 : Val := rel 1 ["l"]
  let nums (v : Val) : Val :=
    m [("l", lst [int 9, int 4]), ("x", m [("l", lst [int 3, int 1]), ("t", v)]), ("y", p ["x", "t"])]
  let strs (v : Val) : Val :=
    m [("l", lst [str "d", str "c"]), ("x", m [("l", lst [str "b", str "a"]), ("t", v)]),
      ("y", p ["x", "t"])]
  let wait (v yv : Val) : Val := m [("n", int 10), ("x", m [("n", .integer), ("m", v)]), ("y", yv)]
  let n1y (d : Data) : Data := dm [("x", dm [("n", j 1)]), ("y", d)]
  [([], top op, y (j 2)), ([], top op, y (j 11)),
    ([], first op, y (j 2)), ([], first op, y (j 11)),
    ([], top (c .add [n1, int 1]), y (j 2)), ([], top (c .add [n1, int 1]), y (j 11)),
    ([], se (up (rel 1 ["se"])), y (js "A")), ([], se (up (rel 1 ["se"])), y (js "Z")),
    ([], se (up (c .lower [rel 1 ["se"]])), y (js "A")),
    ([], top (.meet .integer op), y (j 2)), ([], top (.meet .integer op), y (j 11)),
    ([], first (.meet .integer op), y (j 2)), ([], first (.meet .integer op), y (j 11)),
    ([], top (hide op), y (j 2)), ([], top (hide op), y (j 11)),
    ([("T", op)], top (.alias "T"), y (j 2)), ([("T", op)], top (.alias "T"), y (j 11)),
    ([("T", op), ("U", .alias "T")], top (.alias "U"), y (j 2)),
    ([("T", x op)], m [("n", int 10), ("x", .alias "T"), ("y", p ["x", "m"])], y (j 2)),
    ([("T", x op)], m [("n", int 10), ("x", .alias "T"), ("y", p ["x", "m"])], y (j 11)),
    ([], nums (c .sum [l1]), y (j 4)), ([], nums (c .sum [l1]), y (j 13)),
    ([], m [("y", p ["x", "t"]), ("l", lst [int 9, int 4]),
      ("x", m [("l", lst [int 3, int 1]), ("t", c .sum [l1])])], y (j 4)),
    ([], m [("x", m [("l", lst [int 3, int 1]), ("t", c .sum [l1])]), ("y", p ["x", "t"])], y (j 4)),
    ([], nums (c .least [l1]), y (j 1)), ([], nums (c .least [l1]), y (j 4)),
    ([], nums (c .greatest [l1]), y (j 3)), ([], nums (c .greatest [l1]), y (j 9)),
    ([], strs (c .join [l1, str "-"]), y (js "b-a")), ([], strs (c .join [l1, str "-"]), y (js "d-c")),
    ([], nums (plus (c .sum [l1]) (int 1)), y (j 5)), ([], nums (plus (c .sum [l1]) (int 1)), y (j 14)),
    ([], strs (up (c .join [l1, str "-"])), y (js "B-A")),
    ([], m [("n", int 10), ("x", x op), ("y", p ["x", "m"]), ("z", p ["y"])], dm [("z", j 2)]),
    ([], m [("n", int 10), ("x", m [("k", x op)]), ("w", m [("n", int 7), ("y", p ["x", "k", "m"])])],
      dm [("w", dm [("y", j 2)])]),
    ([], m [("n", int 10), ("x", m [("k", x op)]), ("w", m [("n", int 7), ("y", p ["x", "k", "m"])])],
      dm [("w", dm [("y", j 8)])]),
    ([], m [("se", str "z"), ("x", m [("se", str "a"), ("l", lst [up (rel 2 ["se"])])]),
      ("y", p ["x", "l", "0"])], y (js "A")),
    ([], m [("n", int 10), ("x", x op), ("y", c .copy [p ["x", "m"]])], y (j 2)),
    ([], m [("tools", m [("a", m [("se", str "readonly"), ("row", plus (str "|") (rel 1 ["se"]))])]),
      ("docs", p ["tools", "a", "row"])], dm [("docs", js "|readonly")]),
    ([], top (.or [(1, op), (0, .string)]), y (j 11)), ([], top (.or [(1, op), (0, .string)]), y (j 2)),
    ([], top (m [("k", plus (rel 2 ["n"]) (int 1))]), y (dm [("k", j 11)])),
    ([], top (m [("k", plus (rel 2 ["n"]) (int 1))]), y (dm [("k", j 2)])),
    ([], m [("se", str "z"), ("x", m [("se", str "a"), ("l", lst [up (rel 2 ["se"])])]),
      ("y", p ["x", "l"])], y (jl [js "Z"])),
    ([], m [("se", str "z"), ("x", m [("se", str "a"), ("l", lst [up (rel 2 ["se"])])]),
      ("y", p ["x", "l"])], y (jl [js "A"])),
    ([], wait op (p ["x", "m"]), dm []), ([], wait op (p ["x", "m"]), n1y (j 2)),
    ([], wait op (p ["x", "m"]), n1y (j 11)),
    ([], wait op (lst [p ["x", "m"]]), dm []), ([], wait (hide op) (p ["x", "m"]), dm []),
    ([], m [("a", int 5), ("x", m [("a", int 1), ("t", c .sum [lst [rel 2 ["a"], int 2]])]),
      ("y", p ["x", "t"])], y (j 3)),
    ([], m [("a", int 5), ("x", m [("a", int 1), ("t", c .sum [lst [rel 2 ["a"], int 2]])]),
      ("y", p ["x", "t"])], y (j 7)),
    ([], m [("y", p ["x", "m"]), ("n", int 10), ("x", x (c .copy [n1]))], y (j 1)),
    ([], m [("y", p ["x", "m"]), ("n", int 10), ("x", x (c .copy [n1]))], y (j 10))]

set_option maxRecDepth 8192 in
theorem placeTopCases_checkable : ∀ c ∈ placeTopCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem place_top_verdict_exact : ∀ c ∈ placeTopCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (placeTopCases_checkable c hc).1 (placeTopCases_checkable c hc).2 v

/-- The same for a place whose top is a generator or a selection over a
relative path: `each`, `pack` and `filter` over a sibling, and a
`match` whose scrutinee is one, each written after its target and
before it; and a `join` whose list holds a default of `key()`, which
reads where it stands, so that a copy makes the call again. -/
def placeTopCallCases : List (Decls × Val × Data) :=
  let l1 : Val := rel 1 ["l"]
  let seq (v : Val) : Val :=
    m [("l", lst [int 7, int 8]), ("x", m [("l", lst [int 1, int 2]), ("m", v)]), ("y", p ["x", "m"])]
  let first (v : Val) : Val :=
    m [("y", p ["x", "m"]), ("l", lst [int 7, int 8]), ("x", m [("l", lst [int 1, int 2]), ("m", v)])]
  let y (d : Data) : Data := dm [("y", d)]
  let pick (n : Val) : Val := .select n [(int 1, str "one")] (some (str "other"))
  let sel (v : Val) : Val := m [("n", int 10), ("x", m [("n", int 1), ("m", v)]), ("y", p ["x", "m"])]
  [([], seq (c .each [l1, .hole]), y (jl [j 1, j 2])), ([], seq (c .each [l1, .hole]), y (jl [j 7, j 8])),
    ([], first (c .each [l1, .hole]), y (jl [j 1, j 2])),
    ([], seq (.filter l1 (.min (.num (.integer ⟨2, by decide⟩)))), y (jl [j 2])),
    ([], seq (.filter l1 (.min (.num (.integer ⟨2, by decide⟩)))), y (jl [j 7, j 8])),
    ([], sel (pick (rel 1 ["n"])), y (js "one")), ([], sel (pick (rel 1 ["n"])), y (js "other")),
    ([], m [("y", p ["x", "m"]), ("n", int 10), ("x", m [("n", int 1), ("m", pick (rel 1 ["n"]))])],
      y (js "one")),
    ([], m [("x", m [("m", c .join [lst [.pref 1 (.keyUp 1)], str "-"])]), ("y", p ["x", "m"])], y (js "y")),
    ([], m [("x", m [("m", c .join [lst [.pref 1 (.keyUp 1)], str "-"])]), ("y", p ["x", "m"])], y (js "m"))]
