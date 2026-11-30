import Oracle.Custom

/-! The oracle's cases for the gaps the hand-written rows showed
(`ts/scripts/defcheck.cjs`), apart from `Gen` so that they build on
their own. -/

open Aontu
open Case

/-- Documents whose root is left out, which write `null` since nothing
holds the root (#1075): a map, a list and an empty map under `hide()`
or `type()`, a hidden map met with another, and a marked scalar, a
type met with its kind and a hidden choice. -/
def leftRootCases : List (Decls × Val) :=
  [([], hide (m [("a", int 1)])),
    ([], type (m [("a", int 1)])),
    ([], hide (lst [int 1])),
    ([], hide (m [])),
    ([], .meet (hide (m [("a", int 1)])) (m [("b", int 2)])),
    ([], hide (int 1)),
    ([], .meet (type (int 1)) .number),
    ([], hide (str "x")),
    ([], hide (.or [(1, m [("a", int 1)]), (0, m [("b", int 2)])]))]

/-- A `move` of a member whose value a spread's template makes with
`key(n)` (#1065): the move is made, so the member is written once, at
its new place, with the key it has there, beside a member that stays,
with `key(0)`, and moved within the map that holds it. -/
def movedKeyCases : List (Decls × Val) :=
  let src (n : ℤ) (ks : List String) : Val :=
    .meet (tmpl (m [("n", .keyUp n)])) (m (ks.map fun k => (k, m [])))
  let mv : Val := c .move [p ["src", "a"]]
  [([], m [("src", src 1 ["a"]), ("x", mv)]),
    ([], m [("src", src 1 ["a", "b"]), ("x", mv)]),
    ([], m [("src", src 0 ["a"]), ("x", mv)]),
    ([], m [("x", .meet (.meet (tmpl (m [("k", .keyUp 1)])) (m [("a", m [])]))
      (m [("c", c .move [p ["x", "a"]])]))])]

/-- Data a call reads through a path, as the output has it (#1069): a
member or an element a mark of its own leaves out is no part of what
`each`, `filter`, `join`, `pack`, `sum` and `pick` read, at any depth,
where a plain copy of the same path writes it (decision 10); and a
source whose root is hidden is read whole. -/
def hiddenDataCases : List (Decls × Val) :=
  let src := m [("a", str "keep"), ("b", hide (str "SECRET"))]
  [([], m [("m", src), ("o", c .each [p ["m"], .meet .hole .hole])]),
    ([], m [("m", src), ("f", .filter (p ["m"]) .string)]),
    ([], m [("m", src), ("leak", c .join [p ["m"], str "-"])]),
    ([], m [("m", m [("a", int 1), ("b", hide (int 2))]), ("d", c .pack [p ["m"], m [("x", int 1)]])]),
    ([], m [("m", src), ("l", p ["m"])]),
    ([], m [("m", lst [int 1, hide (int 2), int 3]), ("s", c .sum [p ["m"]])]),
    ([], m [("m", m [("a", m [("x", int 1), ("y", hide (int 2))])]), ("o", c .each [p ["m"], .hole])]),
    ([], m [("m", hide (m [("a", int 1), ("b", int 2)])), ("o", c .each [p ["m"], .hole])]),
    ([], m [("m", m [("a", m [("o", int 1)]), ("b", hide (m [("o", int 2)]))]), ("r", c .pick [p ["m"], str "o"])])]

/-- Optional members judged empty on what they write (#1075): a list or
a map whose one value `empty: "omit"` leaves out writes empty, so the
member is left out, beside a required one that keeps its empty list, a
list that keeps another element, and an optional member whose own
optional member is empty. -/
def omittedCases : List (Decls × Val) :=
  let om : Val := c .gen [m [("empty", str "omit")]]
  let gone : Val := .meet (.lit .null) om
  [([], m [("m", .meet (mo [("a", true, lst [gone])]) (.len (int 1)))]),
    ([], m [("m", mo [("a", true, lst [gone])])]),
    ([], m [("m", m [("a", lst [gone])])]),
    ([], m [("m", mo [("a", true, m [("b", gone)])])]),
    ([], m [("m", mo [("a", true, lst [int 1, gone])])]),
    ([], m [("m", mo [("a", true, mo [("b", true, lst [])])])])]

/-- The `gens` rows of the gaps, each with the JSON `outputW` writes. -/
def gapRows : IO Unit := do
  writeRows "gr" leftRootCases
  writeRows "gh" hiddenDataCases
  writeRows "go" omittedCases
  writeRows "gm" movedKeyCases
