import Oracle.Base

/-! The oracle's cases for a preference a call reads as its operand. -/

open Aontu
open Case

/-- Ruling 99: `&` distributes over `|`, and a call reads what is left.
A preference alone is its value: a lone `*1`, as it stands and with its
parent type narrowed by a kind, a bound or its own value on either
side; and the one preferred arm a meet leaves of a choice, the meet on
either side, with two arms dead, and against a choice whose arms it
settles. A preferred arm with a written alternative beside it is a
choice still, even where the alternative is the arm's own parent kind:
`+` and `join` wait for the data, and a call on numbers refuses it, as
each does for any choice. Two preferred arms of one rank left are a
clash, and two of different ranks a choice. Under `+` through a path and
in place, on either side; under `add`, a fold and `sort`; over strings
under `+`, `join`, as a member and as the separator, and `upper`, which
reads the one arm a meet leaves and refuses a choice as a call on
numbers does; and against data that takes the default, overrides it and
refuses the sum. -/
def prefOperandCases : List (Decls × Val × Data) :=
  let pl (a b : Val) : Val := .call .plus [a, b]
  let px : Val := p ["p"]
  let lone : Val := .pref 1 (int 1)
  let writ : Val := .or [(1, int 1), (0, .integer)]
  let writn : Val := .or [(1, int 1), (0, .number)]
  let left : Val := .or [(1, int 1), (0, .string)]
  let meet : Val := .meet left .integer
  let meetr : Val := .meet .integer left
  let three : Val := .meet (.or [(1, int 1), (0, .string), (0, .boolean)]) .integer
  let both : Val := .meet left (.or [(0, .integer), (0, .boolean)])
  let two : Val := .meet (.or [(1, int 1), (1, int 2), (0, .string)]) .integer
  let rank : Val := .meet (.or [(2, int 1), (1, int 2), (0, .string)]) .integer
  let floor : Val := .min (.num (.integer (.of 0)))
  let slone : Val := .pref 1 (str "a")
  let swrit : Val := .or [(1, str "a"), (0, .string)]
  let smeet : Val := .meet (.or [(1, str "a"), (0, .integer)]) .string
  let via (v : Val) : Val := m [("p", v), ("x", pl px (int 1))]
  let inp (v : Val) : Val := m [("x", v)]
  let on (v c : Val) : Val := m [("p", v), ("x", c)]
  [([], via lone, dm []),
    ([], via writ, dm []),
    ([], via writn, dm []),
    ([], via meet, dm []),
    ([], via meetr, dm []),
    ([], via three, dm []),
    ([], via both, dm []),
    ([], via two, dm []),
    ([], via rank, dm []),
    ([], inp (pl writ (int 1)), dm []),
    ([], inp (pl (int 1) writ), dm []),
    ([], inp (pl meet (int 1)), dm []),
    ([], inp (pl (int 1) meet), dm []),
    ([], via (.meet lone .integer), dm []),
    ([], via (.meet lone floor), dm []),
    ([], via (.meet lone (int 1)), dm []),
    ([], via (.meet (int 1) lone), dm []),
    ([], via (.meet writ (int 1)), dm []),
    ([], via lone, dm [("p", j 1)]),
    ([], via lone, dm [("p", j 1), ("x", j 2)]),
    ([], via lone, dm [("p", j 2), ("x", j 3)]),
    ([], via lone, dm [("x", j 3)]),
    ([], via writ, dm [("p", j 1)]),
    ([], via writ, dm [("p", j 2)]),
    ([], via writ, dm [("p", j 2), ("x", j 3)]),
    ([], via writ, dm [("x", j 3)]),
    ([], via meet, dm [("p", j 1), ("x", j 2)]),
    ([], via meet, dm [("x", j 3)]),
    ([], via meet, dm [("p", .str "s")]),
    ([], on lone (.call .add [px, int 1]), dm []),
    ([], on writ (.call .add [px, int 1]), dm []),
    ([], on meet (.call .add [px, int 1]), dm []),
    ([], inp (.call .add [meet, int 1]), dm []),
    ([], on writ (.call .sum [lst [px, int 2]]), dm []),
    ([], on meet (.call .sum [lst [px, int 2]]), dm []),
    ([], on meet (.call .least [lst [px, int 2]]), dm []),
    ([], on writ (.call .sort [lst [px, int 0]]), dm []),
    ([], on meet (.call .sort [lst [px, int 0]]), dm []),
    ([], on slone (pl px (str "b")), dm []),
    ([], on swrit (pl px (str "b")), dm []),
    ([], on smeet (pl px (str "b")), dm []),
    ([], on swrit (.call .join [lst [px, str "b"], str "-"]), dm []),
    ([], on smeet (.call .join [lst [px, str "b"], str "-"]), dm []),
    ([], on swrit (.call .join [lst [str "a", str "b"], px]), dm []),
    ([], on smeet (.call .join [lst [str "a", str "b"], px]), dm []),
    ([], on swrit (.call .upper [px]), dm []),
    ([], on smeet (.call .upper [px]), dm [])]

set_option maxRecDepth 8192 in
theorem prefOperandCases_checkable : ∀ c ∈ prefOperandCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem pref_operand_verdict_exact : ∀ c ∈ prefOperandCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (prefOperandCases_checkable c hc).1 (prefOperandCases_checkable c hc).2 v
