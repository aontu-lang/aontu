import Conformance.Marks
import Conformance.Paths

/-! Rows of `type`, `hide` and `copy`. -/

namespace Aontu

variable {H : Host}

theorem «func.tsv:copy-scalar» : Outputs H (doc [] (.map [("x", false, .call .copy [.lit (int 1)])]
    none)) (.map [("x", int 1)]) := by
  row_builds (.map [("x", int 1)]) standing (.map [("x", int 1)])

theorem «func.tsv:copy-map» : Outputs H (doc [] (.map [("x", false, .call .copy [.map [("a", false,
    .lit (int 1)), ("b", false, .lit (int 2))] none])] none)) (.map [("x", .map [("a", int 1), ("b",
    int 2)])]) := by
  row_builds (.map [("x", .map [("a", int 1), ("b", int 2)])]) standing (.map [("x", .map [("a", int
    1), ("b", int 2)])])

theorem «func.tsv:hide-list-elem» : Outputs H (doc [] (.map [("l", false, .list [.lit (int 1), .call
    .hide [.lit (int 2)], .lit (int 3)] none false)] none)) (.map [("l", .list [int 1, int 3])]) :=
    by
  row_builds (.map [("l", .list [int 1, int 3])]) standing (.map [("l", .list [int 1, int 3])])

theorem «marks.tsv:copy-clears-a-mark-in-a-default» : Outputs H (doc [] (.map [("x", false, .call
    .copy [.map [("a", false, .or [(1, .map [("b", false, .lit (int 1)), ("h", false, .call .hide
    [.lit (int 2)]), ("t", false, .call .type [.lit (int 3)])] none), (0, .map [] none)])] none])]
    none)) (.map [("x", .map [("a", .map [("b", int 1), ("h", int 2), ("t", int 3)])])]) := by
  row_builds (.map [("x", .map [("a", .map [("b", int 1), ("h", int 2), ("t", int 3)])])]) standing
    (.map [("x", .map [("a", .map [("b", int 1), ("h", int 2), ("t", int 3)])])])

theorem «marks.tsv:top-conjunct» : Outputs H (doc [] (.meet (.lit (int 1)) (.kind .number))) (int 1)
    := by
  row_builds (int 1) standing (int 1)

theorem «marks.tsv:hide-spread-scalar» : Outputs H (doc [] (.map [("K", false, .lit (.bool true))]
    (some (.call .hide [.lit (.bool true)])))) (.map [("K", .bool true)]) := by
  row_builds (.map [("K", .bool true)]) standing (.map [("K", .bool true)])

theorem «marks.tsv:marked-meet-refused-at-the-root» : Fails H (doc [] (.meet (.call .hide [.map
    [("s", false, .kind (.leaf .integer)), ("u", false, .path ⟨.up 1, [.text "t"]⟩)] none]) (.map
    [("s", false, .lit (.str "a"))] none))) := by
  row_breaks

end Aontu
