import Oracle.Base

/-! The oracle's cases for relative paths in `pack` with a key. -/

open Aontu
open Case

/-- A relative path in the template of `pack(d, t, k)` reads where each
child lands, under the key `k` answered, as one in the template of the
two-argument `pack` does: a sibling, a climb out of a nested map, a
climb to the document, beside `key()`, in a meet, and under a key every
member shares. Each document comes with the data the definition
generates and with data it refuses. -/
def packKeyPathCases : List (Decls × Val × Data) :=
  let atc (d : Val) (ks : List Val) : Val := .call .at (d :: ks)
  let pk (d t k : Val) : Val := .call .pack [d, t, k]
  let o1 (v : Data) : Data := dm [("out", v)]
  let xs2 : Val := lst [m [("n", str "a"), ("v", int 1)], m [("n", str "b"), ("v", int 2)]]
  let xs1 : Val := lst [m [("n", str "a"), ("v", int 1)]]
  let vw (v w : Data) : Data := dm [("v", v), ("w", w)]
  [([], m [("xs", xs2), ("out", pk (p ["xs"]) (m [("v", atc .hole [str "v"]), ("w", rel 1 ["v"])]) (atc .hole [str "n"]))],
      o1 (dm [("a", vw (j 1) (j 1)), ("b", vw (j 2) (j 2))])),
    ([], m [("xs", xs2), ("out", pk (p ["xs"]) (m [("v", atc .hole [str "v"]), ("w", rel 1 ["v"])]) (atc .hole [str "n"]))],
      o1 (dm [("a", vw (j 1) (j 2)), ("b", vw (j 2) (j 2))])),
    ([], m [("xs", xs2), ("q", int 9),
      ("out", pk (p ["xs"]) (m [("v", atc .hole [str "v"]), ("w", rel 3 ["q"])]) (atc .hole [str "n"]))],
      dm [("q", j 9), ("out", dm [("a", vw (j 1) (j 9)), ("b", vw (j 2) (j 9))])]),
    ([], m [("xs", xs2), ("q", int 9),
      ("out", pk (p ["xs"]) (m [("v", atc .hole [str "v"]), ("w", rel 3 ["q"])]) (atc .hole [str "n"]))],
      dm [("q", j 9), ("out", dm [("a", vw (j 1) (j 1)), ("b", vw (j 2) (j 9))])]),
    ([], m [("xs", xs1), ("out", pk (p ["xs"]) (m [("v", atc .hole [str "v"]), ("w", m [("u", rel 2 ["v"])])])
      (atc .hole [str "n"]))], o1 (dm [("a", vw (j 1) (dm [("u", j 1)]))])),
    ([], m [("xs", xs1), ("out", pk (p ["xs"]) (m [("v", atc .hole [str "v"]), ("w", m [("u", rel 2 ["v"])])])
      (atc .hole [str "n"]))], o1 (dm [("a", vw (j 1) (dm [("u", j 2)]))])),
    ([], m [("xs", xs1), ("out", pk (p ["xs"]) (.meet (m [("v", atc .hole [str "v"])]) (m [("w", rel 1 ["v"])]))
      (atc .hole [str "n"]))], o1 (dm [("a", vw (j 1) (j 1))])),
    ([], m [("m", m [("a", int 1), ("b", int 2)]),
      ("out", pk (p ["m"]) (m [("k", .keyUp 0), ("w", rel 1 ["k"])]) (.call .plus [str "s-", .keyUp 0]))],
      o1 (dm [("s-a", dm [("k", js "s-a"), ("w", js "s-a")]), ("s-b", dm [("k", js "s-b"), ("w", js "s-b")])])),
    ([], m [("m", m [("a", int 1), ("b", int 2)]),
      ("out", pk (p ["m"]) (m [("k", .keyUp 0), ("w", rel 1 ["k"])]) (.call .plus [str "s-", .keyUp 0]))],
      o1 (dm [("s-a", dm [("k", js "s-a"), ("w", js "a")]), ("s-b", dm [("k", js "s-b"), ("w", js "s-b")])])),
    ([], m [("xs", xs1), ("out", pk (p ["xs"]) (m [("v", atc .hole [str "v"]), ("w", rel 1 ["v"])]) (str "k"))],
      o1 (dm [("k", vw (j 1) (j 1))]))]

theorem packKeyPathCases_checkable : ∀ c ∈ packKeyPathCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem pack_key_path_verdict_exact : ∀ c ∈ packKeyPathCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (packKeyPathCases_checkable c hc).1 (packKeyPathCases_checkable c hc).2 v

/-- The rows of relative paths in `pack` with a key, numbered from kp0,
in `oracle paths`. -/
def packKeyPathRows : IO Unit := do
  IO.println "# A relative path in the template of pack(d, t, k) follows in rows kp0 on, read"
  IO.println "# where each child lands under the key k answered: a sibling, a climb out of a"
  IO.println "# nested map and to the document, beside key(), in a meet, and under a key every"
  IO.println "# member shares."
  pathRows "kp" packKeyPathCases
