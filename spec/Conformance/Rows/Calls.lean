import Conformance.Calls
import Conformance.Paths

/-! Rows of calls on values. -/

namespace Aontu

variable {H : Host}

theorem «plus.tsv:str-concat» : Outputs H (doc [] (.map [("x", false, .call .plus [.lit (.str "a"),
    .lit (.str "b")])] none)) (.map [("x", .str "ab")]) := by
  row_builds (.map [("x", .str "ab")]) standing (.map [("x", .str "ab")])

theorem «agg.tsv:agg-least-empty» : Fails H (doc [] (.map [("x", false, .call .least [.list [] none
    false])] none)) := by
  row_breaks

theorem «agg.tsv:agg-sum-not-a-bag» : Fails H (doc [] (.map [("x", false, .call .sum [.lit (int
    3)])] none)) := by
  row_breaks

theorem «gen-join.tsv:join-list-sep» : Outputs H (doc [] (.map [("o", false, .call .join [.list
    [.lit (.str "a"), .lit (.str "b"), .lit (.str "c")] none false, .lit (.str "-")])] none)) (.map
    [("o", .str "a-b-c")]) := by
  row_builds (.map [("o", .str "a-b-c")]) standing (.map [("o", .str "a-b-c")])

theorem «gen-join.tsv:join-empty-list» : Outputs H (doc [] (.map [("o", false, .call .join [.list []
    none false, .lit (.str ",")])] none)) (.map [("o", .str "")]) := by
  row_builds (.map [("o", .str "")]) standing (.map [("o", .str "")])

theorem «marks.tsv:top-plus» : Outputs H (doc [] (.call .plus [.lit (int 1), .lit (int 2)])) (int 3)
    := by
  row_builds (int 3) standing (int 3)

theorem «func.tsv:key-basic» : Outputs H (doc [] (.map [("a", false, .map [("b", false, .map [("c",
    false, .call .key [])] none)] none)] none)) (.map [("a", .map [("b", .map [("c", .str "b")])])])
    := by
  row_builds (.map [("a", .map [("b", .map [("c", .str "b")])])]) standing (.map [("a", .map [("b",
    .map [("c", .str "b")])])])

theorem «plus.tsv:int-add» : Outputs H (doc [] (.map [("x", false, .call .plus [.lit (int 1), .lit
    (int 2)])] none)) (.map [("x", int 3)]) := by
  row_builds (.map [("x", int 3)]) standing (.map [("x", int 3)])

end Aontu
