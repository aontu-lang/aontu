import Oracle.Base

/-! The oracle's cases for a generator whose source lies beneath its own place. -/

open Aontu
open Case

/-- Ruling 134: a generator merges what it makes into its own place, so a
source that lies beneath that place reads what the generator makes, and
the value is the schema's error. A `pack` source one step and two steps
beneath, under a key, through a name and through two, by a relative
path, in a meet, met with a seal, sealed, as a default, in a list, and
before the place holds anything, and against data; an `each`, an
`apply` and an `emit` source beneath. Then sources that are no cycle:
one beside the place, at the top, by a relative path beside it, and
deeper elsewhere; a template that reads beneath the place; and names
that meet twice on their way elsewhere. After them, a source that is a
choice, `|` or `*`, with an arm beneath; then, no cycle, a `match` that
doesn't take its result beneath the place, alone, met, and holding a
choice, and an `each` in an `emit` table that reads the node. -/
def sourceBeneathCases : List (Decls × Val × Data) :=
  let kx : Val := m [("x", int 1)]
  let sk : Val := m [("k", m [])]
  let tk : Val := m [("t", sk)]
  let k1 : Val := m [("k", int 1)]
  let a0 : Val := .path [.key "a", .idx 0]
  let pk (s : Val) : Val := c .pack [s, kx]
  let onA (s : Val) : Val := .meet tk (pk s)
  let sel (r : Val) : Val := .select (int 0) [(int 1, r)] (some sk)
  let at0 : Val := .path [.node, .idx 0, .key "items"]
  [([], m [("a", onA (p ["a", "t"]))], dm []),
    ([], m [("a", onA (p ["a", "t"]))], dm [("a", dm [("t", dm [("k", dm [])]), ("k", dm [("x", j 1)])])]),
    ([], m [("a", .meet (m [("t", m [("u", sk)])]) (pk (p ["a", "t", "u"])))], dm []),
    ([], m [("o", m [("a", onA (p ["o", "a", "t"]))])], dm []),
    ([], m [("b", p ["a", "t"]), ("a", onA (p ["b"]))], dm []),
    ([], m [("c", p ["a", "t"]), ("b", p ["c"]), ("a", onA (p ["b"]))], dm []),
    ([], m [("a", onA (rel 1 ["a", "t"]))], dm []),
    ([], m [("a", onA (.meet (p ["a", "t"]) (m [])))], dm []),
    ([], m [("a", .meet (.ride .seals .any []) (onA (p ["a", "t"])))], dm []),
    ([], m [("a", .ride (.sealed true) (onA (p ["a", "t"])) [])], dm []),
    ([], m [("a", .pref 1 (onA (p ["a", "t"])))], dm []),
    ([], m [("l", lst [.meet tk (pk (.path [.key "l", .idx 0, .key "t"]))])], dm []),
    ([], m [("a", pk (p ["a", "t"]))], dm []),
    ([], m [("a", .meet (lst [lst [int 1]]) (c .each [a0, int 1]))], dm []),
    ([], m [("a", .meet (m [("t", int 1)]) (c .apply [p ["a", "t"], m [("y", .hole)]]))], dm []),
    ([], m [("a", .meet (lst [lst [k1]]) (c .emit [a0, m [("match", k1), ("body", lst [lst [k1]])]]))], dm []),
    ([], m [("a", m [("t", sk), ("out", pk (p ["a", "t"]))])], dm []),
    ([], m [("t", sk), ("a", pk (p ["t"]))], dm []),
    ([], m [("t", sk), ("a", pk (rel 1 ["t"]))], dm []),
    ([], m [("s", m [("u", sk)]), ("a", pk (p ["s", "u"]))], dm []),
    ([], m [("s", sk), ("a", .meet (m [("t", m [("y", int 1)])]) (c .pack [p ["s"], p ["a", "t"]]))], dm []),
    ([], m [("d", sk), ("c", p ["d"]), ("e", p ["d"]), ("b", .meet (p ["c"]) (p ["e"])), ("a", pk (p ["b"]))], dm []),
    ([], m [("a", onA (.or [(0, p ["a", "t"]), (0, sk)]))], dm []),
    ([], m [("a", onA (.or [(1, sk), (0, p ["a", "t"])]))], dm []),
    ([], m [("a", onA (sel (p ["a", "t"])))], dm []),
    ([], m [("a", onA (.meet (sel (p ["a", "t"])) (m [])))], dm []),
    ([], m [("a", onA (sel (.or [(0, p ["a", "t"]), (0, sk)])))], dm []),
    ([], m [("nodes", lst [lst [m [("items", lst [int 1, int 2])]]]),
      ("out", c .emit [p ["nodes"], m [("match", .any), ("body", lst [c .each [at0, int 1]])]])], dm [])]

set_option maxRecDepth 8192 in
theorem sourceBeneathCases_checkable : ∀ c ∈ sourceBeneathCases.map readCase,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem source_beneath_verdict_exact : ∀ c ∈ sourceBeneathCases.map readCase, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (sourceBeneathCases_checkable c hc).1 (sourceBeneathCases_checkable c hc).2 v

/-- The rows of a generator's source beneath its own place, with their header. -/
def pathRowsSourceBeneath : IO Unit := do
  IO.println "# A generator whose source lies beneath its own place reads what it makes"
  IO.println "# there, the schema's error (ruling 134, #1185), in rows gb0 on: a `pack`"
  IO.println "# source one step and two steps beneath, under a key, through a name and"
  IO.println "# through two, by a relative path, in a meet, met with a seal, sealed, as a"
  IO.println "# default, in a list, before the place holds anything, and against data; an"
  IO.println "# `each`, an `apply` and an `emit` source beneath. Then sources that are no"
  IO.println "# cycle: beside the place, at the top, by a relative path beside it, deeper"
  IO.println "# elsewhere, a template that reads beneath the place, and names that meet"
  IO.println "# twice on their way elsewhere. From gb66, a source that is a choice, `|`"
  IO.println "# or `*`, with an arm beneath; then, no cycle, a `match` that doesn't take"
  IO.println "# its result beneath the place, alone, met, and holding a choice, and an"
  IO.println "# `each` in an `emit` table that reads the node."
  pathRows "gb" sourceBeneathCases
