import Conformance.Lists
import Conformance.Numbers

/-! Rows of maps and lists. -/

namespace Aontu

variable {H : Host}

theorem «optional.tsv:keep-nested-fill» : Outputs H (doc [] (.map [("a", false, .meet (.map [("id",
    true, .map [("field", false, .kind .string)] none), ("z", false, .lit (int 2))] none) (.map
    [("id", false, .map [("field", false, .lit (.str "F1"))] none)] none))] none)) (.map [("a",
    .map [("id", .map [("field", .str "F1")]), ("z", int 2)])]) := by
  row_outputs (.map [("a", .map [("id", .map [("field", .str "F1")]), ("z", int 2)])]) standing
    (.map [("a", .map [("id", .map [("field", .str "F1")]), ("z", int 2)])])

theorem «def-fragment.tsv:c11089» : Rejects H {} (doc [] (.map [("v", false, .meet (.call .min
    [.lit (int 0)]) (.map [("x", true, .kind .anyString)] none))] none)) (.map [("v", dec (7 /
    2))]) := by
  row_rejected

theorem «def-fragment.tsv:c2317» : Rejects H {} (doc [] (.map [("v", false, .meet (.kind
    .anyString) .any)] none)) (.map [("v", .map [("x", .str "")])]) := by
  row_rejected

theorem «def-fragment.tsv:c13385» : Rejects H {} (doc [] (.map [("v", false, .meet (.map [("x",
    true, .kind .anyString)] none) (.map [("x", false, .kind .string)] none))] none)) (.map [("v",
    dec (7 / 2))]) := by
  row_rejected

theorem «def-fragment.tsv:c8228» : Rejects H {} (doc [] (.map [("v", false, .meet (.map [("x",
    true, .call .min [.lit (int 0)])] none) (.map [("x", true, .nil)] none))] none)) (.map [("v",
    int (-1))]) := by
  row_rejected

theorem «def-fragment.tsv:c8931» : Rejects H {} (doc [] (.map [("v", false, .meet (.map [("x",
    true, .call .min [.lit (int 3)])] none) (.call .min [.lit (int 0)]))] none)) (.map [("v", int
    3)]) := by
  row_rejected

theorem «def-fragment.tsv:c2234» : Rejects H {} (doc [] (.map [("v", false, .meet (.kind .string)
    (.map [("x", false, .kind .anyString)] none))] none)) (.map [("v", .map [("x", int 0)])]) := by
  row_rejected

theorem «map.tsv:key-proto-meets-optional» : Outputs H (doc [] (.map [("a", false, .meet (.map
    [("__proto__", true, .kind .number)] none) (.map [("__proto__", false, .lit (int 12))] none))]
    none)) (.map [("a", .map [("__proto__", int 12)])]) := by
  row_outputs (.map [("a", .map [("__proto__", int 12)])]) standing (.map [("a", .map
    [("__proto__", int 12)])])

theorem «map.tsv:astral-key-order-ascii-first» : Outputs H (doc [] (.map [("x", false, .map [("😀",
    false, .lit (int 1)), ("a", false, .lit (int 2)), ("Ａ", false, .lit (int 3))] none)] none))
    (.map [("x", .map [("a", int 2), ("Ａ", int 3), ("😀", int 1)])]) := by
  row_outputs (.map [("x", .map [("a", int 2), ("Ａ", int 3), ("😀", int 1)])]) standing (.map [("x",
    .map [("a", int 2), ("Ａ", int 3), ("😀", int 1)])])

theorem «map.tsv:brace» : Outputs H (doc [] (.map [("a", false, .map [("b", false, .lit (int 1)),
    ("c", false, .lit (int 2))] none)] none)) (.map [("a", .map [("b", int 1), ("c", int 2)])]) :=
    by
  row_outputs (.map [("a", .map [("b", int 1), ("c", int 2)])]) standing (.map [("a", .map [("b",
    int 1), ("c", int 2)])])

theorem «map.tsv:nest3» : Outputs H (doc [] (.map [("a", false, .map [("b", false, .map [("c",
    false, .lit (int 1))] none)] none)] none)) (.map [("a", .map [("b", .map [("c", int 1)])])]) :=
    by
  row_outputs (.map [("a", .map [("b", .map [("c", int 1)])])]) standing (.map [("a", .map [("b",
    .map [("c", int 1)])])])

theorem «map.tsv:nest» : Outputs H (doc [] (.map [("a", false, .map [("b", false, .lit (int 1))]
    none)] none)) (.map [("a", .map [("b", int 1)])]) := by
  row_outputs (.map [("a", .map [("b", int 1)])]) standing (.map [("a", .map [("b", int 1)])])

theorem «map.tsv:astral-key-order-vs-pua» : Outputs H (doc [] (.map [("x", false, .map [("😀",
    false, .lit (int 1)), ("", false, .lit (int 2))] none)] none)) (.map [("x", .map [("", int
    2), ("😀", int 1)])]) := by
  row_outputs (.map [("x", .map [("", int 2), ("😀", int 1)])]) standing (.map [("x", .map [("",
    int 2), ("😀", int 1)])])

theorem «map.tsv:empty» : Outputs H (doc [] (.map [] none)) (.map []) := by
  row_outputs (.map []) standing (.map [])

theorem «list.tsv:list-empty» : Outputs H (doc [] (.map [("a", false, .list [] none false)] none))
    (.map [("a", .list [])]) := by
  row_builds (.map [("a", .list [])]) standing (.map [("a", .list [])])

theorem «list.tsv:list-nested» : Outputs H (doc [] (.map [("a", false, .list [.list [.lit (int 1),
    .lit (int 2)] none false, .list [.lit (int 3), .lit (int 4)] none false] none false)] none))
    (.map [("a", .list [.list [int 1, int 2], .list [int 3, int 4]])]) := by
  row_builds (.map [("a", .list [.list [int 1, int 2], .list [int 3, int 4]])]) standing (.map
    [("a", .list [.list [int 1, int 2], .list [int 3, int 4]])])

theorem «list.tsv:list-bare-spread» : Fails H (doc [] (.list [.lit (int 1)] (some (.kind .string))
    false)) := by
  row_breaks

theorem «list.tsv:list-bare-spread-holds» : Outputs H (doc [] (.list [.lit (int 1), .lit (int 2)]
    (some (.kind .number)) false)) (.list [int 1, int 2]) := by
  row_builds (.list [int 1, int 2]) standing (.list [int 1, int 2])

theorem «edge.tsv:edge-list-extend» : Outputs H (doc [] (.map [("a", false, .meet (.list [.lit (int
    1)] none false) (.list [.lit (int 1), .lit (int 2)] none false))] none)) (.map [("a", .list [int
    1, int 2])]) := by
  row_builds (.map [("a", .list [int 1, int 2])]) standing (.map [("a", .list [int 1, int 2])])

theorem «edge.tsv:edge-list-pref-elem» : Outputs H (doc [] (.map [("a", false, .list [.or [(1, .lit
    (int 1)), (0, .lit (int 2))]] none false)] none)) (.map [("a", .list [int 1])]) := by
  row_builds (.map [("a", .list [int 1])]) standing (.map [("a", .list [int 1])])

theorem «optional.tsv:map-optional-still-works-gens» : Outputs H (doc [] (.map [("a", false, .map
    [("x", true, .lit (int 1))] none)] none)) (.map [("a", .map [("x", int 1)])]) := by
  row_builds (.map [("a", .map [("x", int 1)])]) standing (.map [("a", .map [("x", int 1)])])

theorem «optional.tsv:partial-empty» : Outputs H (doc [] (.map [("a", false, .meet (.map [("y",
    true, .kind .number), ("z", false, .lit (int 2))] none) (.map [] none))] none)) (.map [("a",
    .map [("z", int 2)])]) := by
  row_builds (.map [("a", .map [("z", int 2)])]) standing (.map [("a", .map [("y", int 1), ("z", int
    2)])])

theorem «optional.tsv:required-wins-supplied-empty-map» : Outputs H (doc [] (.map [("x", false,
    .meet (.map [("a", true, .map [("b", true, .kind .number)] none)] none) (.map [("a", false, .map
    [] none)] none))] none)) (.map [("x", .map [("a", .map [])])]) := by
  row_builds (.map [("x", .map [("a", .map [])])]) standing (.map [("x", .map [("a", .map [("b", int
    1)])])])

theorem «optional.tsv:required-wins-missing-key-refused» : Fails H (doc [] (.map [("a", false, .meet
    (.meet (.map [("x", true, .kind (.leaf .integer))] none) (.map [("x", false, .kind (.leaf
    .integer))] none)) (.map [] none))] none)) := by
  row_withholds

theorem «optional.tsv:default-kept» : Outputs H (doc [] (.map [("a", false, .meet (.map [("y", true,
    .kind .number), ("z", false, .pref 1 (.lit (int 3)))] none) (.map [("y", false, .lit (int 11))]
    none))] none)) (.map [("a", .map [("y", int 11), ("z", int 3)])]) := by
  row_builds (.map [("a", .map [("y", int 11), ("z", int 3)])]) standing (.map [("a", .map [("y",
    int 11), ("z", int 3)])])

theorem «containerkind.tsv:disjunct-of-kinds» : Outputs H (doc [] (.map [("y", false, .meet (.or
    [(0, .kind .map), (0, .kind .list)]) (.map [("a", false, .lit (int 1))] none))] none)) (.map
    [("y", .map [("a", int 1)])]) := by
  row_builds (.map [("y", .map [("a", int 1)])]) standing (.map [("y", .map [("a", int 1)])])

theorem «containerkind.tsv:list-kind-refuses-map» : Fails H (doc [] (.map [("y", false, .meet (.kind
    .list) (.map [("a", false, .lit (int 1))] none))] none)) := by
  row_breaks

theorem «containerkind.tsv:map-kind-with-spread» : Outputs H (doc [] (.map [("s", false, .meet
    (.meet (.kind .map) (.map [] (some (.kind (.leaf .integer))))) (.map [("a", false, .lit (int
    1))] none))] none)) (.map [("s", .map [("a", int 1)])]) := by
  row_builds (.map [("s", .map [("a", int 1)])]) standing (.map [("s", .map [("a", int 1)])])

theorem «spread.tsv:basic» : Outputs H (doc [] (.map [("c", false, .map [("y", false, .map [("k",
    false, .lit (int 3))] none), ("z", false, .map [("k", false, .lit (int 4))] none)] (some (.map
    [("x", false, .lit (int 2))] none)))] none)) (.map [("c", .map [("y", .map [("k", int 3), ("x",
    int 2)]), ("z", .map [("k", int 4), ("x", int 2)])])]) := by
  row_builds (.map [("c", .map [("y", .map [("k", int 3), ("x", int 2)]), ("z", .map [("k", int 4),
    ("x", int 2)])])]) standing (.map [("c", .map [("y", .map [("k", int 3), ("x", int 2)]), ("z",
    .map [("k", int 4), ("x", int 2)])])])

theorem «spread.tsv:pref» : Outputs H (doc [] (.map [("a", false, .map [("b", false, .map [("c",
    false, .map [] none), ("d", false, .map [] none)] (some (.map [("x", false, .or [(1, .lit (int
    1)), (0, .kind .number)])] none)))] none)] none)) (.map [("a", .map [("b", .map [("c", .map
    [("x", int 1)]), ("d", .map [("x", int 1)])])])]) := by
  row_builds (.map [("a", .map [("b", .map [("c", .map [("x", int 1)]), ("d", .map [("x", int
    1)])])])]) standing (.map [("a", .map [("b", .map [("c", .map [("x", int 1)]), ("d", .map [("x",
    int 1)])])])])

theorem «spread.tsv:list-spread» : Outputs H (doc [] (.map [("x", false, .list [.map [("y", false,
    .lit (int 1))] none, .map [("y", false, .lit (int 2))] none] (some (.map [("x", false, .lit (int
    1))] none)) false)] none)) (.map [("x", .list [.map [("x", int 1), ("y", int 1)], .map [("x",
    int 1), ("y", int 2)]])]) := by
  row_builds (.map [("x", .list [.map [("x", int 1), ("y", int 1)], .map [("x", int 1), ("y", int
    2)]])]) standing (.map [("x", .list [.map [("x", int 1), ("y", int 1)], .map [("x", int 1),
    ("y", int 2)]])])

theorem «types.tsv:map-kind-refuses-a-list» : Fails H (doc [] (.map [("a", false, .meet (.kind .map)
    (.list [.lit (int 1)] none false))] none)) := by
  row_breaks

theorem «types.tsv:any-in-a-list-does-not-generate» : Fails H (doc [] (.map [("a", false, .list
    [.any] none false)] none)) := by
  row_withholds

end Aontu
