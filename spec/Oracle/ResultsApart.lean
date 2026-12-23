import Oracle.Base

/-! The oracle's cases for the results of a waiting `match` read apart. -/

open Aontu
open Case

/-- A cycle has to close within one result of a waiting `match`, since no
data takes two (decision 158): a member that reads another in one result
and is read by it in the next closes none, with no data, or with data
that takes either; nor does it with three results, with no default,
where a member stands a level down or in a list, where the results meet
a kind, are an arm of a choice, ride or are written elsewhere, where the
members read each other through a call, through another `match`, by a
relative path, through a spread's members or through a copy, or where
another path reads the member. One that one result closes on its own is
still the schema's error beside such a pair, longer ones and those of an
arm no value of the subject can meet among them. Two `match`es that
choose by the same subject and the same patterns, however their paths
are spelled, take the same result, so they are read as one, a `match`
within a result of its own choice among them; two that choose by others
are not, nor are two that read alike but choose by what stands at their
own places, a key or a relative path. One in the template of an `each`
or a `pack` starts from where each instance lands, so there `..v` is not
the path it would be beside the `match`, and one in an `apply` is. A
name's body and a name that stands for the subject are read the same
way, and so are names that read each other. The subject may be a
literal, where a pattern waits for the data. An address a pattern
captures is its text, so `path(.foo)` and `path($.q.foo)` are two
patterns, though one place holds what each leads to, and `path(.foo)` is
one pattern wherever it stands. A `match` over a path is no checkable
term, so these carry no theorem. -/
def resultsApartCases : List (Decls × Val × Data) :=
  let k : String × Val := ("k", .integer)
  let by1 (s : Val) (q r d : Val) : Val := .select s [(q, r)] (some d)
  let k2 : Val → Val → Val := by1 (p ["k"]) (int 2)
  let ab (a b : Val) : Val := m [("a", a), ("b", b)]
  let xa : Val := p ["x", "a"]
  let xb : Val := p ["x", "b"]
  let i1 : Val := int 1
  let r0 : Val := ab xb i1
  let r1 : Val := ab i1 xa
  let rc : Val := ab xb xa
  let ii : Val := ab i1 i1
  let pair : Val := k2 r0 r1
  let doc (x : Val) : Val := m [k, ("x", x)]
  let qa : Val := p ["q", "a"]
  let qb : Val := p ["q", "b"]
  let two (a b : Val) : Val := m [k, ("l", .integer), ("q", ab a b)]
  let e : Val := m []
  let d0 : Data := dm []
  let d (n : ℤ) (h : IntegerLeaf n := by decide) : Data := dm [("k", j n h)]
  let cn : Val := .alias "c"
  let near : Val := .addr ⟨1, ["foo"]⟩
  let far : Val := .addr ⟨0, ["q", "foo"]⟩
  let over (l q r : Val) : Val := m [("k", l), ("q", ab (by1 (p ["k"]) q qb i1) (by1 (p ["k"]) r i1 qa))]
  let on (q a b : Val) : Val := m [("v", .integer),
    ("q", m [("v", .integer), ("a", by1 a q qb i1), ("b", by1 b q i1 qa)])]
  let l2 : Val := .list [int 2] none true
  let each (t : Val) : Val := .call .each [.list [i1] none false, t]
  let pack (t : Val) : Val := .call .pack [m [("m", i1)], t]
  let both : Data := dm [("v", j 1), ("q", dm [("v", j 2)])]
  [([], doc pair, d0),
    ([], doc pair, d 1),
    ([], doc pair, d 2),
    ([], doc (.select (p ["k"]) [(int 2, r0), (int 3, r1)] (some ii)), d0),
    ([], doc (.select (p ["k"]) [(int 2, r0), (int 3, r1)] (some ii)), d 3),
    ([], doc (.select (p ["k"]) [(int 2, r0), (int 3, r1)] none), d 2),
    ([], doc (.select (p ["k"]) [(int 2, r0), (int 3, rc)] (some r1)), d 1),
    ([], doc (by1 (p ["k"]) (str "s") rc r1), d 1),
    ([], m [k, ("x", k2 (m [("a", p ["y"]), ("b", xa), ("c", i1)]) (m [("a", i1), ("b", p ["y"]), ("c", p ["y"])])),
        ("y", xb)], d0),
    ([], m [k, ("x", k2 (ab (p ["y"]) i1) (ab i1 (p ["z"]))), ("y", xb), ("z", xa)], d0),
    ([], doc (k2 (ab (m [("c", xb)]) i1) (ab (m [("c", i1)]) (p ["x", "a", "c"]))), d 1),
    ([], doc (k2 (lst [p ["x", "1"], i1]) (lst [i1, p ["x", "0"]])), d 2),
    ([], doc (.meet (ab .integer .integer) pair), dm [("k", j 2), ("x", dm [("a", j 1)])]),
    ([], doc (.meet (ab .integer .integer) pair), dm [("k", j 2), ("x", dm [("a", j 2)])]),
    ([], doc (.or [(0, pair), (0, str "s")]), d 1),
    ([], doc (.ride .deprecate pair []), d0),
    ([], m [k, ("p", m [("t", r0)]), ("x", k2 (p ["p", "t"]) r1)], d 2),
    ([], doc (k2 (ab (c .add [i1, xb]) i1) (ab i1 (c .add [i1, xa]))), d 1),
    ([], doc (k2 (ab (by1 xb i1 (int 5) (int 6)) i1) (ab i1 (by1 xa i1 (int 5) (int 6)))), d 1),
    ([], doc (k2 (ab (rel 1 ["b"]) i1) (ab i1 (rel 1 ["a"]))), d 2),
    ([], m [("x", .meet (m [("m", e), ("n", e)]) (.map [] (some (m [k, ("a", by1 (rel 1 ["k"]) (int 2) i1 (rel 1 ["b"])),
        ("b", by1 (rel 1 ["k"]) (int 2) (.meet (rel 1 ["a"]) .integer) i1)])) false))],
      dm [("x", dm [("m", d 1), ("n", d 2)])]),
    ([], m [k, ("x", k2 (ab (p ["y", "b"]) i1) r1), ("y", p ["x"])], d0),
    ([], m [k, ("x", pair), ("y", p ["x"]), ("z", p ["y", "a"])], d 1),
    ([], m [k, ("x", pair), ("w", xa), ("z", xb)], d 2),
    ([], m [k, ("x", m [("b", k2 (p ["z", "b"]) (m [("c", i1)]))]), ("z", m [("b", k2 (int 3) xb)])], d0),
    ([], two (k2 qb i1) (k2 i1 qa), d0),
    ([], two (k2 qb i1) (k2 i1 qa), d 2),
    ([], two (k2 qb i1) (k2 qa i1), d 1),
    ([], two (k2 qb i1) (by1 (p ["l"]) (int 2) i1 qa), dm [("k", j 1), ("l", j 1)]),
    ([], two (k2 qb i1) (by1 (p ["k"]) (int 3) qa i1), d 1),
    ([], m [("q", m [k, ("a", by1 (rel 1 ["k"]) (int 2) qb i1), ("b", by1 (p ["q", "k"]) (int 2) i1 (rel 1 ["a"]))])],
      dm [("q", d 1)]),
    ([], m [("a", m [("x", m [("p", by1 (.keyUp 1) (str "x") (p ["a", "y", "p"]) i1)]),
        ("y", m [("p", by1 (.keyUp 1) (str "x") i1 (p ["a", "x", "p"]))])])], d0),
    ([], m [("x", m [k, ("a", by1 (rel 1 ["k"]) (int 2) (p ["y", "a"]) i1)]),
        ("y", m [k, ("a", by1 (rel 1 ["k"]) (int 2) i1 xa)])], dm [("x", d 1), ("y", d 1)]),
    ([], m [k, ("l", .integer), ("x", k2 (by1 (p ["l"]) (int 3) r0 r1) ii)], dm [("k", j 2), ("l", j 1)]),
    ([], m [k, ("l", .integer), ("x", k2 (by1 (p ["l"]) (int 3) rc r1) ii)], dm [("k", j 2), ("l", j 1)]),
    ([], doc (k2 (k2 r0 rc) r1), d 2),
    ([], doc (k2 (k2 rc r0) r1), d 1),
    ([], m [("k", int 2), ("q", ab (k2 qb i1) (k2 i1 qa))], d0),
    ([], m [("k", int 2), ("q", ab (k2 qb i1) (k2 qa i1))], d0),
    ([("c", pair)], doc cn, d0),
    ([("c", pair)], doc cn, d 2),
    ([("c", p ["k"])], doc (by1 cn (int 2) r0 r1), d 1),
    ([("c", p ["k"])], two (by1 cn (int 2) qb i1) (by1 cn (int 2) i1 qa), d 1),
    ([("c", k2 (.alias "d") i1), ("d", k2 i1 cn)], doc cn, d 1),
    ([("c", k2 (.alias "d") (.alias "d")), ("d", k2 i1 cn)], doc cn, d 1),
    ([], m [("k", m [("n", .integer)]), ("q", ab (by1 i1 (p ["k", "n"]) qb i1) (by1 i1 (p ["k", "n"]) i1 qa))],
      dm [("k", dm [("n", j 2)])]),
    ([], over .pathKind near far, d0),
    ([], over far near far, d0),
    ([], over .pathKind far far, d0),
    ([], over .pathKind near near, d0),
    ([], over near near near, d0),
    ([], on l2 (each (rel 2 ["v"])) (each (p ["v"])), d0),
    ([], on l2 (each (rel 2 ["v"])) (each (p ["v"])), both),
    ([], on l2 (each (p ["v"])) (each (p ["v"])), both),
    ([], on (m [("m", int 2)]) (pack (rel 2 ["v"])) (pack (p ["v"])), d0),
    ([], on (int 2) (.call .apply [i1, rel 1 ["v"]]) (.call .apply [i1, p ["q", "v"]]), both)]

def resultsApartRows : IO Unit := do
  IO.println "# No data takes two results of a `match`, so a cycle has to close within one"
  IO.println "# (decision 158), in rows ra0 on; `match`es that choose by the same subject"
  IO.println "# and patterns take the same result, so they are read as one."
  pathRows "ra" resultsApartCases
