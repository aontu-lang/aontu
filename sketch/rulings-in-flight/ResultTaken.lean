import Oracle.Base

/-! The oracle's cases for a `match` the schema settles, read by the result it takes. -/

open Aontu
open Case

/-- A `match` the schema settles reads as the result it takes (ruling 143),
whether a literal, a path, a name, a default or a list the data can still
add to is what settles it, and whether the path that would close the cycle
stands in a result, in the default, a level down, in another `match` or in
what holds the `match`, a call, a choice, a mark or a template among them.
A path back to the `match` in the result it takes is a cycle, and one in a
result it doesn't take is none, nor is it in the source of a generator.
Where the data then moves what the `match` chooses by, the cycle is the
data's. -/
def resultTakenCases : List (Decls × Val × Data) :=
  let by1 (s q r d : Val) : Val := .select s [(q, r)] (some d)
  let own : Val := p ["w", "x"]
  let e : Val := m []
  let e0 : Data := dm []
  let k : Val := p ["q", "k"]
  let q (n : Val) (fs : List (String × Val)) : Val := m (("q", m [("k", n)]) :: fs)
  let w (x : Val) (more : List (String × Val) := []) : String × Val := ("w", m (("x", x) :: more))
  let star : Val := .or [(1, int 1), (0, .integer)]
  let shut : Val := .list [] none true
  let arm : Val := .or [(0, p ["x", "b"]), (0, int 1)]
  let kid : Val := m [("k", e)]
  let src (g : Val → Val) (s : Val) : Val := .meet (m [("t", kid)]) (g (by1 s (int 1) (p ["a", "t"]) kid))
  let pack (v : Val) : Val := .call .pack [v, m [("x", int 1)]]
  let two (n : Val) (x : Val) : List (Decls × Val × Data) := [([], q n [w x], e0)]
  let both (x : Val) : List (Decls × Val × Data) := two (int 0) x ++ two (int 1) x
  [([], m [w (by1 (int 0) (int 1) own (int 2))], e0),
    ([], m [w (by1 (int 1) (int 1) own (int 2))], e0),
    ([("k", int 0)], m [w (by1 (.alias "k") (int 1) own (int 2))], e0),
    ([("k", int 1)], m [w (by1 (.alias "k") (int 1) own (int 2))], e0)] ++
  both (by1 k (int 1) own (int 2)) ++ both (by1 k (int 1) (int 2) own) ++
  both (by1 (int 1) k own (int 2)) ++
  [([], m [w (by1 k (int 1) own (int 2)), ("q", m [("k", int 0)])], e0),
    ([], q (int 0) [w (by1 k (int 1) (p ["w", "y"]) (int 2)) [("y", own)]], e0),
    ([], q (int 1) [w (by1 k (int 1) (p ["w", "y"]) (int 2)) [("y", own)]], e0),
    ([], q (int 0) [w (by1 k (int 1) (p ["w", "y"]) (int 2)) [("y", p ["w", "z"]), ("z", own)]], e0),
    ([], q (int 1) [w (by1 k (int 1) (p ["w", "y"]) (int 2)) [("y", p ["w", "z"]), ("z", own)]], e0),
    ([], q (int 0) [w (by1 k (int 1) (m [("a", p ["w", "y", "b"])]) (m [("a", int 1)]))
      [("y", m [("b", p ["w", "x", "a"])])]], e0),
    ([], q (int 1) [w (by1 k (int 1) (m [("a", p ["w", "y", "b"])]) (m [("a", int 1)]))
      [("y", m [("b", p ["w", "x", "a"])])]], e0),
    ([], q (int 1) [w (by1 k (int 1) (m [("a", p ["w", "x", "a"])]) e)], e0),
    ([], q (int 1) [w (by1 k (int 1) (m [("a", p ["w", "x", "b"]), ("b", p ["w", "x", "a"])]) e)], e0),
    ([("c", own)], q (int 1) [w (by1 k (int 1) (.alias "c") (int 2))], e0)] ++
  both (by1 (int 3) (int 3) (by1 k (int 1) own (int 2)) (int 4)) ++
  both (.meet (by1 k (int 1) own (int 2)) .integer) ++
  both (.pref 1 (by1 k (int 1) own (int 2))) ++
  both (.call .maybe [by1 k (int 1) own (int 2)]) ++
  both (.ride .hide (by1 k (int 1) own (int 2)) []) ++
  both (c .plus [by1 k (int 1) own (int 2), int 1]) ++
  both (.or [(0, by1 k (int 1) own (int 2)), (0, str "s")]) ++
  both (.map [("p", false, e)] (some (m [("v", by1 k (int 1) (p ["w", "x", "p", "v"]) (int 2))])) false) ++
  both (.call .each [.list [int 1] none false, m [("v", by1 k (int 1) (p ["w", "x", "0", "v"]) (int 2))]]) ++
  [([], m [("a", src pack (int 0))], e0),
    ([], m [("a", src pack (int 1))], e0),
    ([], q (int 0) [("a", src pack k)], e0),
    ([], q (int 1) [("a", src pack k)], e0),
    ([], q (int 0) [("a", src (fun v => .filter v (int 1)) k)], e0),
    ([], q (int 1) [("a", src (fun v => .filter v (int 1)) k)], e0),
    ([], q (int 0) [("a", src (fun v => .call .apply [v, m [("x", int 1)]]) k)], e0),
    ([], q (int 1) [("a", src (fun v => .call .apply [v, m [("x", int 1)]]) k)], e0),
    ([], q star [w (by1 k (int 1) (int 2) own)], e0),
    ([], q star [w (by1 k (int 1) (int 2) own)], dm [("q", dm [("k", j 1)])]),
    ([], q star [w (by1 k (int 1) (int 2) own)], dm [("q", dm [("k", j 2)])]),
    ([], q star [w (by1 k (int 1) own (int 2))], dm [("q", dm [("k", j 2)])]),
    ([], q (lst []) [w (by1 k shut (int 2) own)], e0),
    ([], q (lst []) [w (by1 k shut (int 2) own)], dm [("q", dm [("k", .list [j 7])])]),
    ([], q (m [("a", int 1)]) [w (by1 k (m [("b", int 2)]) own (int 5))], e0),
    ([], q (m [("a", int 1)]) [w (by1 k (m [("b", int 2)]) own (int 5))],
      dm [("q", dm [("k", dm [("b", j 2)])])]),
    ([], q .integer [w (by1 (int 1) k (int 2) own)], e0),
    ([], q .integer [w (by1 (int 1) k (int 2) own)], dm [("q", dm [("k", j 1)])]),
    ([], q .integer [w (by1 (int 1) k (int 2) own)], dm [("q", dm [("k", j 2)])]),
    ([], m [("x", m [("a", by1 (int 1) (int 1) arm (int 2)), ("b", rel 1 ["a"])])], e0),
    ([], m [("x", m [("a", by1 (int 0) (int 1) arm (int 2)), ("b", rel 1 ["a"])])], e0),
    ([], m [("x", p ["y"]), ("y", m [("b", p ["x", "b"])])], e0)]

def resultTakenRows : IO Unit := do
  IO.println "# A `match` the schema settles stands for the result it takes (ruling 143), in"
  IO.println "# rows rt0 on: a path back to it closes a cycle in that result alone, whatever"
  IO.println "# settles it, and the cycle is the data's where the data moves what it chooses by."
  pathRows "rt" resultTakenCases
