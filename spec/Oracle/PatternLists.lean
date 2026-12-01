import Oracle.Base

/-! The oracle's cases for a list literal in a pattern of `match` or `filter`. -/

open Aontu
open Case

/-- Ruling 103: a list literal in a pattern of `match`, and in the
condition of `filter`, is sealed to its own length, as an arm of a
disjunction is, so a pattern asks which value it is. The empty list
against a longer list, a list of one and the empty list; a list of one
against lists of one and of two, and a list of two against a list of
one; a list in a list and a list in a map's member, required and
optional, the map itself open; a spread, which makes the list any
length, alone and after an element; a list met with its kind; two
patterns that differ only in length; then `filter` over the same
patterns, keeping the members of the pattern's length, in a list and in
a map, with a list in a list and in a map, a spread, and a choice of a
list and a kind. Each document comes with the data both engines
generate and with the data an open list would give. -/
def patternListCases : List (Decls × Val × Data) :=
  let sl (xs : List Val) : Val := .list xs none true
  let any1 : Val := .list [] (some .integer) true
  let head1 : Val := .list [.integer] (some .integer) true
  let hit : Val := str "hit"
  let miss : Val := str "miss"
  let mt (s pat : Val) : Val := m [("x", .select s [(pat, hit)] (some miss))]
  let fl (s c : Val) : Val := m [("x", .filter s c)]
  let x (d : Data) : Data := dm [("x", d)]
  let h : Data := x (.str "hit")
  let ms : Data := x (.str "miss")
  let l1 : Val := lst [int 1]
  let l12 : Val := lst [int 1, int 2]
  let d1 : Data := .list [j 1]
  let d12 : Data := .list [j 1, j 2]
  let two : Val :=
    m [("x", .select l12 [(sl [.integer], str "one"), (sl [.integer, .integer], str "two")] (some miss))]
  let lists : Val := lst [l1, l12, lst []]
  let deep : Val := lst [lst [l12], lst [lst [int 3]]]
  let maps : Val := lst [m [("a", l12)], m [("a", lst [int 3])]]
  [([], mt l12 (sl []), ms), ([], mt l12 (sl []), h),
    ([], mt l1 (sl []), ms), ([], mt l1 (sl []), h),
    ([], mt (lst []) (sl []), h), ([], mt (lst []) (sl []), ms),
    ([], mt l1 (sl [.integer]), h), ([], mt l1 (sl [.integer]), ms),
    ([], mt l12 (sl [.integer]), ms), ([], mt l12 (sl [.integer]), h),
    ([], mt l1 (sl [.integer, .integer]), ms), ([], mt l1 (sl [.integer, .integer]), h),
    ([], mt (lst [l12]) (sl [sl [.integer]]), ms), ([], mt (lst [l12]) (sl [sl [.integer]]), h),
    ([], mt (lst [l1]) (sl [sl [.integer]]), h), ([], mt (lst [l1]) (sl [sl [.integer]]), ms),
    ([], mt (m [("a", l12)]) (m [("a", sl [.integer])]), ms), ([], mt (m [("a", l12)]) (m [("a", sl [.integer])]), h),
    ([], mt (m [("a", l1), ("b", int 2)]) (m [("a", sl [.integer])]), h),
    ([], mt (m [("a", l1), ("b", int 2)]) (m [("a", sl [.integer])]), ms),
    ([], mt (m [("a", l12)]) (.map [("a", true, sl [.integer])] none false), ms),
    ([], mt (m [("a", l12)]) (.map [("a", true, sl [.integer])] none false), h),
    ([], mt l12 any1, h), ([], mt l12 any1, ms),
    ([], mt l12 head1, h), ([], mt l12 head1, ms),
    ([], mt l12 (.meet (sl [.integer]) .listKind), ms), ([], mt l12 (.meet (sl [.integer]) .listKind), h),
    ([], two, x (.str "two")), ([], two, x (.str "one")),
    ([], fl lists (sl []), x (.list [.list []])), ([], fl lists (sl []), x (.list [d1, d12, .list []])),
    ([], fl lists (sl [.integer]), x (.list [d1])), ([], fl lists (sl [.integer]), x (.list [d1, d12])),
    ([], fl deep (sl [sl [.integer]]), x (.list [.list [.list [j 3]]])),
    ([], fl deep (sl [sl [.integer]]), x (.list [.list [d12], .list [.list [j 3]]])),
    ([], fl maps (m [("a", sl [.integer])]), x (.list [dm [("a", .list [j 3])]])),
    ([], fl maps (m [("a", sl [.integer])]), x (.list [dm [("a", d12)], dm [("a", .list [j 3])]])),
    ([], fl (lst [l1, l12, lst [str "a"]]) any1, x (.list [d1, d12])),
    ([], fl (lst [l1, l12, lst [str "a"]]) any1, x (.list [d1])),
    ([], fl (lst [l1, l12, str "s"]) (.or [(0, sl [.integer]), (0, .string)]), x (.list [d1, .str "s"])),
    ([], fl (lst [l1, l12, str "s"]) (.or [(0, sl [.integer]), (0, .string)]), x (.list [d1, d12, .str "s"])),
    ([], fl (m [("a", l1), ("b", l12)]) (sl [.integer]), x (dm [("a", d1)])),
    ([], fl (m [("a", l1), ("b", l12)]) (sl [.integer]), x (dm [("a", d1), ("b", d12)]))]
