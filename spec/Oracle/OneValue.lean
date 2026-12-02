import Oracle.Base

/-! The oracle's cases for a term whose arms all hold one value, read by a call. -/

open Aontu
open Case

/-- Ruling 113: where every arm of a term holds one value, a call reads
that value, whatever the arms' ranks and whoever wrote them, and the
parent type a lone preference stands for is no arm. Several defaults of
one value a meet makes: two and three of one rank, a default met with a
choice that holds its value, on either side and through `pref`, and
with a choice that holds the default too. Arms a document writes: two
ranks of one value in either order, a default beside its own value in
either order, twin defaults, alone and beside the value, a default
beside its kind narrowed to the value, three arms one of them dead, and
such a choice met with a kind, with itself, starred and under `pref`.
Two defaults of two ranks met, in either order, with a third rank and
with a bound, whose parent type is no arm. Under `+` through a path and
in place, `add`, the folds and `sort`; strings under `+` and `join`, as
a member and as the separator, and `upper`, which still refuses a
default; and a list under `+`. Arms that differ wait as they did: two
ranks of two values, met or written, a default beside another value, an
integer beside the float of its digits, a live arm of another value,
and two ranks met with a choice of kinds, which writes the alternative.
Then data that takes the value, overrides it and refuses the sum; the
two ranks met reaching an arm of a disjunction, where the parent type is
left out as ruling 89 leaves a lone default's; and the two ranks met,
then narrowed through a path: by another value, which leaves the parent
type as the value it is, by the default, and by a bound that kills both
defaults. -/
def oneValueCases : List (Decls × Val × Data) :=
  let pl (a b : Val) : Val := .call .plus [a, b]
  let px : Val := p ["p"]
  let lone : Val := .pref 1 (int 1)
  let weak : Val := .pref 2 (int 1)
  let or1 : Val := .or [(0, int 1), (0, .string)]
  let left : Val := .or [(1, int 1), (0, .string)]
  let writ : Val := .or [(1, int 1), (0, int 1)]
  let layers : Val := .meet lone weak
  let kinds : Val := .or [(0, .integer), (0, .string)]
  let sa : Val := str "a"
  let swrit : Val := .or [(1, sa), (0, sa)]
  let slayers : Val := .meet (.pref 1 sa) (.pref 2 sa)
  let l1 : Val := .list [int 1] none true
  let via (v : Val) : Val := m [("p", v), ("x", pl px (int 1))]
  let inp (v : Val) : Val := m [("x", pl v (int 1))]
  let on (v c : Val) : Val := m [("p", v), ("x", c)]
  let arm (v : Val) : Val := m [("p", v), ("q", .or [(0, px), (0, .string)])]
  let narrow (v : Val) : Val := m [("p", layers), ("q", .meet px v), ("x", pl (p ["q"]) (int 1))]
  let floor5 : Val := .min (.num (.integer (.of 5)))
  [([], via (.meet lone lone), dm []),
    ([], via (.meet (.meet lone lone) lone), dm []),
    ([], via (.meet lone or1), dm []),
    ([], via (.meet or1 lone), dm []),
    ([], via (.meet (.call .pref [int 1]) or1), dm []),
    ([], via (.meet left lone), dm []),
    ([], via (.meet lone left), dm []),
    ([], via (.or [(1, int 1), (2, int 1)]), dm []),
    ([], via (.or [(2, int 1), (1, int 1)]), dm []),
    ([], via writ, dm []),
    ([], via (.or [(0, int 1), (1, int 1)]), dm []),
    ([], via (.or [(1, int 1), (1, int 1)]), dm []),
    ([], via (.or [(1, int 1), (1, int 1), (0, int 1)]), dm []),
    ([], via (.meet (.or [(1, int 1), (0, .integer)]) (int 1)), dm []),
    ([], via (.meet (.or [(1, int 1), (0, int 1), (0, .string)]) .integer), dm []),
    ([], via (.meet writ .integer), dm []),
    ([], via (.meet writ writ), dm []),
    ([], via (.pref 1 writ), dm []),
    ([], via (.call .pref [writ]), dm []),
    ([], via layers, dm []),
    ([], via (.meet weak lone), dm []),
    ([], via (.meet layers (.pref 3 (int 1))), dm []),
    ([], via (.meet layers (.min (.num (.integer (.of 0))))), dm []),
    ([], inp writ, dm []),
    ([], inp layers, dm []),
    ([], inp (.meet lone lone), dm []),
    ([], on writ (.call .add [px, int 1]), dm []),
    ([], on layers (.call .add [px, int 1]), dm []),
    ([], on writ (.call .sum [lst [px, int 2]]), dm []),
    ([], on layers (.call .sum [lst [px, int 2]]), dm []),
    ([], on writ (.call .least [lst [px, int 2]]), dm []),
    ([], on writ (.call .sort [lst [px, int 0]]), dm []),
    ([], on layers (.call .sort [lst [px, int 0]]), dm []),
    ([], on swrit (pl px (str "b")), dm []),
    ([], on slayers (pl px (str "b")), dm []),
    ([], on swrit (.call .join [lst [px, str "b"], str "-"]), dm []),
    ([], on slayers (.call .join [lst [px, str "b"], str "-"]), dm []),
    ([], on swrit (.call .join [lst [str "x", str "y"], px]), dm []),
    ([], on swrit (.call .upper [px]), dm []),
    ([], on (.or [(1, l1), (0, l1)]) (pl px (lst [int 2])), dm []),
    ([], via (.meet (.pref 2 (int 2)) lone), dm []),
    ([], via (.or [(1, int 1), (2, int 2)]), dm []),
    ([], via (.or [(1, int 1), (0, int 2)]), dm []),
    ([], via (.or [(1, int 1), (0, .lit (.num (.float (.dyadic 1 0))))]), dm []),
    ([], via (.meet (.or [(1, int 1), (0, int 2), (0, .string)]) .integer), dm []),
    ([], via (.meet layers kinds), dm []),
    ([], on (.or [(1, sa), (0, str "b")]) (pl px (str "b")), dm []),
    ([], on (.meet (.pref 2 (int 2)) lone) (.call .add [px, int 1]), dm []),
    ([], via writ, dm [("p", j 1)]),
    ([], via writ, dm [("p", j 2)]),
    ([], via writ, dm [("p", j 1), ("x", j 2)]),
    ([], via writ, dm [("x", j 3)]),
    ([], via layers, dm [("p", j 1)]),
    ([], via layers, dm [("p", j 2)]),
    ([], via layers, dm [("p", j 2), ("x", j 3)]),
    ([], via layers, dm [("x", j 3)]),
    ([], via (.meet lone or1), dm [("p", j 2)]),
    ([], arm layers, dm []),
    ([], arm layers, dm [("q", j 1)]),
    ([], arm layers, dm [("q", j 7)]),
    ([], arm layers, dm [("q", .str "s")]),
    ([], arm (.meet lone (.pref 2 (int 5))), dm [("q", j 5)]),
    ([], arm (.meet lone (.pref 2 (int 5))), dm [("q", j 7)]),
    ([], narrow (int 7), dm []),
    ([], narrow (int 7), dm [("q", j 7)]),
    ([], narrow (int 7), dm [("x", j 9)]),
    ([], narrow (int 1), dm []),
    ([], narrow floor5, dm []),
    ([], narrow floor5, dm [("q", j 6)]),
    ([], narrow floor5, dm [("q", j 1)])]

set_option maxRecDepth 8192 in
theorem oneValueCases_checkable : ∀ c ∈ oneValueCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem one_value_verdict_exact : ∀ c ∈ oneValueCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (oneValueCases_checkable c hc).1 (oneValueCases_checkable c hc).2 v
