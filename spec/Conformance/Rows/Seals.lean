import Conformance.Marks
import Conformance.Paths
import Conformance.Trials

/-! Rows of `close` and `open`. -/

namespace Aontu

variable {H : Host}

theorem «close.tsv:close-map» : Outputs H (doc [] (.call .close [.map [("x", false, .lit (int 1))]
    none])) (.map [("x", int 1)]) := by
  row_builds (.map [("x", int 1)]) standing (.map [("x", int 1)])

theorem «close.tsv:close-match» : Outputs H (doc [] (.meet (.call .close [.map [("x", false, .lit
    (int 1))] none]) (.map [("x", false, .lit (int 1))] none))) (.map [("x", int 1)]) := by
  row_builds (.map [("x", int 1)]) standing (.map [("x", int 1)])

theorem «close.tsv:close-narrow» : Outputs H (doc [] (.meet (.call .close [.map [("x", false, .lit
    (int 1))] none]) (.map [("x", false, .kind .number)] none))) (.map [("x", int 1)]) := by
  row_builds (.map [("x", int 1)]) standing (.map [("x", int 1)])

theorem «close.tsv:close-scalar» : Outputs H (doc [] (.call .close [.lit (int 42)])) (int 42) := by
  row_builds (int 42) standing (int 42)

theorem «close.tsv:open-reopen» : Outputs H (doc [] (.meet (.call .open_ [.call .close [.map [("x",
    false, .lit (int 1))] none]]) (.map [("y", false, .lit (int 2))] none))) (.map [("x", int 1),
    ("y", int 2)]) := by
  row_builds (.map [("x", int 1), ("y", int 2)]) standing (.map [("y", int 2), ("x", int 1)])

theorem «close.tsv:close-a-dropped-key-keeps-its-own-conflict» : Fails H (doc [] (.map [("a", false,
    .meet (.call .close [.map [("b", false, .lit (int 1))] none]) (.map [("a", true, .meet (.lit
    (int 1)) (.lit (int 2)))] none))] none)) := by
  row_breaks

theorem «close.tsv:close-list» : Outputs H (doc [] (.call .close [.list [.lit (int 1), .lit (int 2)]
    none false])) (.list [int 1, int 2]) := by
  row_builds (.list [int 1, int 2]) standing (.list [int 1, int 2])

theorem «close.tsv:close-list-extra» : Fails H (doc [] (.meet (.call .close [.list [.lit (int 1),
    .lit (int 2)] none false]) (.list [.lit (int 3), .lit (int 4), .lit (int 5)] none false))) := by
  row_breaks

theorem «seal.tsv:closed-list-spread-judges-elements» : Fails H (doc [] (.map [("a", false, .meet
    (.call .close [.list [] (some (.kind (.leaf .integer))) false]) (.list [.lit (.str "s")] none
    false))] none)) := by
  row_breaks

theorem «seal.tsv:sealed-list-takes-the-spread-at-each-position» : Fails H (doc [] (.map [("a",
    false, .meet (.call .close [.list [.lit (int 1), .lit (int 2)] none false]) (.list [] (some
    (.kind .string)) false))] none)) := by
  row_breaks

theorem «seal.tsv:type-instance-is-closed» : Fails H (doc [] (.map [("T", false, .call .type [.map
    [("x", false, .lit (int 1))] none]), ("a", false, .meet (.path ⟨.file, [.text "T"]⟩) (.map
    [("y", false, .lit (int 2))] none))] none)) := by
  row_breaks

theorem «seal.tsv:closed-spread-refuses-an-undeclared-key» : Fails H (doc [] (.map [("a", false,
    .meet (.call .close [.map [("x", false, .lit (int 1))] (some (.kind (.leaf .integer)))]) (.map
    [("y", false, .lit (int 2))] none))] none)) := by
  row_breaks

theorem «seal.tsv:seal-over-a-contains» : Fails H (doc [] (.map [("v", false, .meet (.call .close
    [.meet (.list [.kind (.leaf .integer)] none false) (.call .contains [.lit (int 1)])]) (.list
    [.lit (int 1), .lit (int 2)] none false))] none)) := by
  row_breaks

theorem «seal.tsv:close-on-reference-closes-copy» : Fails H (doc [] (.map [("b", false, .map [("y",
    false, .lit (int 1))] none), ("a", false, .meet (.call .close [.path ⟨.file, [.text "b"]⟩])
    (.map [("z", false, .lit (int 2))] none))] none)) := by
  row_breaks

end Aontu
