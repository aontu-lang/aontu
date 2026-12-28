import Conformance.Search

/-! Rows of scalars, kinds, bounds and conjunction. -/

namespace Aontu

variable {H : Host}

theorem «scalar.tsv:null» : Outputs H (doc [] (.map [("a", false, .lit .null)] none)) (.map [("a",
    .null)]) := by
  row_outputs (.map [("a", .null)]) standing (.map [("a", .null)])

theorem «scalar.tsv:surrogate-4hex-pair» : Outputs H (doc [] (.map [("x", false, .lit (.str "😀"))]
    none)) (.map [("x", .str "😀")]) := by
  row_outputs (.map [("x", .str "😀")]) standing (.map [("x", .str "😀")])

theorem «scalar.tsv:surrogate-nested-map-leaf» : Outputs H (doc [] (.map [("a", false, .map [("b",
    false, .lit (.str "😀"))] none)] none)) (.map [("a", .map [("b", .str "😀")])]) := by
  row_outputs (.map [("a", .map [("b", .str "😀")])]) standing (.map [("a", .map [("b", .str "😀")])])

theorem «scalar.tsv:zero» : Outputs H (doc [] (.map [("a", false, .lit (int 0))] none)) (.map
    [("a", int 0)]) := by
  row_outputs (.map [("a", int 0)]) standing (.map [("a", int 0)])

theorem «scalar.tsv:int» : Outputs H (doc [] (.map [("a", false, .lit (int 1))] none)) (.map [("a",
    int 1)]) := by
  row_outputs (.map [("a", int 1)]) standing (.map [("a", int 1)])

theorem «scalar.tsv:surrogate-braced-pair» : Outputs H (doc [] (.map [("x", false, .lit (.str
    "😀"))] none)) (.map [("x", .str "😀")]) := by
  row_outputs (.map [("x", .str "😀")]) standing (.map [("x", .str "😀")])

theorem «scalar.tsv:surrogate-mixed-4hex-braced» : Outputs H (doc [] (.map [("x", false, .lit (.str
    "😀"))] none)) (.map [("x", .str "😀")]) := by
  row_outputs (.map [("x", .str "😀")]) standing (.map [("x", .str "😀")])

theorem «conjunct.tsv:bool-kind» : Outputs H (doc [] (.map [("a", false, .meet (.lit (.bool true))
    (.kind .boolean))] none)) (.map [("a", .bool true)]) := by
  row_outputs (.map [("a", .bool true)]) standing (.map [("a", .bool true)])

theorem «conjunct.tsv:int-float-conflict» : Fails H (doc [] (.map [("x", false, .meet (.lit (int
    1)) (.lit (float 1)))] none)) := by
  row_fails

theorem «conjunct.tsv:str-kind» : Outputs H (doc [] (.map [("a", false, .meet (.lit (.str "hello"))
    (.kind .string))] none)) (.map [("a", .str "hello")]) := by
  row_outputs (.map [("a", .str "hello")]) standing (.map [("a", .str "hello")])

theorem «conjunct.tsv:num-int» : Outputs H (doc [] (.map [("a", false, .meet (.kind .number) (.lit
    (int 2)))] none)) (.map [("a", int 2)]) := by
  row_outputs (.map [("a", int 2)]) standing (.map [("a", int 2)])

theorem «conjunct.tsv:equal-int» : Outputs H (doc [] (.map [("a", false, .meet (.lit (int 1)) (.lit
    (int 1)))] none)) (.map [("a", int 1)]) := by
  row_outputs (.map [("a", int 1)]) standing (.map [("a", int 1)])

theorem «conjunct.tsv:equal-str» : Outputs H (doc [] (.map [("a", false, .meet (.lit (.str "foo"))
    (.lit (.str "foo")))] none)) (.map [("a", .str "foo")]) := by
  row_outputs (.map [("a", .str "foo")]) standing (.map [("a", .str "foo")])

theorem «conjunct.tsv:map-deep-merge» : Outputs H (doc [] (.map [("a", false, .meet (.map [("x",
    false, .map [("p", false, .lit (int 1))] none)] none) (.map [("x", false, .map [("q", false,
    .lit (int 2))] none)] none))] none)) (.map [("a", .map [("x", .map [("p", int 1), ("q", int
    2)])])]) := by
  row_outputs (.map [("a", .map [("x", .map [("p", int 1), ("q", int 2)])])]) standing (.map [("a",
    .map [("x", .map [("p", int 1), ("q", int 2)])])])

theorem «conjunct.tsv:map-merge» : Outputs H (doc [] (.map [("a", false, .meet (.map [("x", false,
    .lit (int 1))] none) (.map [("y", false, .lit (int 2))] none))] none)) (.map [("a", .map [("x",
    int 1), ("y", int 2)])]) := by
  row_outputs (.map [("a", .map [("x", int 1), ("y", int 2)])]) standing (.map [("a", .map [("x",
    int 1), ("y", int 2)])])

end Aontu
