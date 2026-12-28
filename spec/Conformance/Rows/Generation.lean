import Conformance.Recursion

/-! Rows of what a place comes to, and what is not complete. -/

namespace Aontu

variable {H : Host}

theorem «optional.tsv:drop-type» : Outputs H (doc [] (.map [("x", true, .kind .number), ("y",
    false, .lit (.str "Y"))] none)) (.map [("y", .str "Y")]) := by
  row_builds (.map [("y", .str "Y")]) standing (.map [("y", .str "Y"), ("x", int 1)])

theorem «optional.tsv:drop-top» : Outputs H (doc [] (.map [("x", true, .any), ("y", false, .lit
    (.str "Y"))] none)) (.map [("y", .str "Y")]) := by
  row_builds (.map [("y", .str "Y")]) standing (.map [("y", .str "Y"), ("x", int 1)])

theorem «optional.tsv:drop-nested-map» : Outputs H (doc [] (.map [("id", true, .map [("field",
    false, .kind .string)] none), ("y", false, .lit (.str "Y"))] none)) (.map [("y", .str "Y")]) :=
    by
  row_builds (.map [("y", .str "Y")]) standing (.map [("y", .str "Y"), ("id", .map [("field", .str
    "a")])])

theorem «optional.tsv:partial-fill» : Outputs H (doc [] (.map [("a", false, .meet (.map [("y",
    true, .kind .number), ("z", false, .lit (int 2))] none) (.map [("y", false, .lit (int 11))]
    none))] none)) (.map [("a", .map [("y", int 11), ("z", int 2)])]) := by
  row_builds (.map [("a", .map [("y", int 11), ("z", int 2)])]) standing (.map [("a", .map [("y",
    int 11), ("z", int 2)])])

theorem «optional.tsv:default-kept» : Outputs H (doc [] (.map [("a", false, .meet (.map [("y",
    true, .kind .number), ("z", false, .pref 1 (.lit (int 3)))] none) (.map [("y", false, .lit (int
    11))] none))] none)) (.map [("a", .map [("y", int 11), ("z", int 3)])]) := by
  row_builds (.map [("a", .map [("y", int 11), ("z", int 3)])]) standing (.map [("a", .map [("y",
    int 11), ("z", int 3)])])

theorem «error.tsv:top-no-gen» : Fails H (doc [] (.map [("a", false, .any)] none)) := by
  row_withholds

theorem «error.tsv:kind-no-gen» : Fails H (doc [] (.map [("a", false, .kind .number)] none)) := by
  row_withholds

theorem «def-gen.tsv:g30» : Outputs H (doc [] (.map [("v", false, .map [("x", true, .lit (int 1))]
    none)] none)) (.map [("v", .map [("x", int 1)])]) := by
  row_builds (.map [("v", .map [("x", int 1)])]) standing (.map [("v", .map [("x", int 1)])])

theorem «def-gen.tsv:g35» : Outputs H (doc [] (.map [("v", false, .map [("x", true, .kind (.leaf
    .integer)), ("y", false, .pref 1 (.lit (int 1)))] none)] none)) (.map [("v", .map [("y", int
    1)])]) := by
  row_builds (.map [("v", .map [("y", int 1)])]) standing (.map [("v", .map [("x", int 1), ("y",
    int 1)])])

theorem «def-gen.tsv:g77» : Outputs H (doc [] (.map [("v", false, .map [("a", false, .map [] none)]
    none)] none)) (.map [("v", .map [("a", .map [])])]) := by
  row_builds (.map [("v", .map [("a", .map [])])]) standing (.map [("v", .map [("a", .map [])])])

theorem «optional.tsv:partial-empty» : Outputs H (doc [] (.map [("a", false, .meet (.map [("y",
    true, .kind .number), ("z", false, .lit (int 2))] none) (.map [] none))] none)) (.map [("a",
    .map [("z", int 2)])]) := by
  row_builds (.map [("a", .map [("z", int 2)])]) standing (.map [("a", .map [("y", int 1), ("z",
    int 2)])])

theorem «optional.tsv:fill» : Outputs H (doc [] (.map [("a", false, .meet (.map [("x", true, .kind
    .number)] none) (.map [("x", false, .lit (int 11))] none))] none)) (.map [("a", .map [("x", int
    11)])]) := by
  row_builds (.map [("a", .map [("x", int 11)])]) standing (.map [("a", .map [("x", int 11)])])

theorem «optional.tsv:optional-dup-merge» : Outputs H (doc [] (.map [("a", false, .meet (.lit (int
    1)) (.lit (int 1)))] none)) (.map [("a", int 1)]) := by
  row_builds (.map [("a", int 1)]) standing (.map [("a", int 1)])

theorem «def-gen.tsv:g75» : Outputs H (doc [] (.map [("v", false, .map [("a", true, .map [] none)]
    none)] none)) (.map [("v", .map [])]) := by
  row_builds (.map [("v", .map [])]) standing (.map [("v", .map [("a", .map [])])])

end Aontu
