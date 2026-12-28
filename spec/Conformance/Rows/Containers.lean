import Conformance.Search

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

end Aontu
