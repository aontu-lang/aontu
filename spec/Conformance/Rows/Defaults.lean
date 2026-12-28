import Conformance.Verdict
import Conformance.Recursion

/-! Rows of `|` and `*`. -/

namespace Aontu

variable {H : Host}

theorem «def-choice.tsv:d734» : Rejects H {} (doc [] (.map [("v", false, .map [("x", true, .or [(0,
    .any), (0, .lit (int 1))])] none)] none)) (.map [("v", big 1)]) := by
  row_bars

theorem «def-choice.tsv:d328» : Rejects H {} (doc [] (.map [("v", false, .pref 1 (.kind (.leaf
    .integer)))] none)) (.map [("v", .map [("y", int 1)])]) := by
  row_bars

theorem «def-choice.tsv:d662» : Rejects H {} (doc [] (.map [("v", false, .map [("x", true, .or [(0,
    .or [(0, .lit (int 1)), (0, .lit (int 2))]), (0, .lit (int 3))])] none)] none)) (.map [("v",
    int 0)]) := by
  row_bars

theorem «def-choice.tsv:d753» : Rejects H {} (doc [] (.map [("v", false, .map [("x", true, .or [(0,
    .call .min [.lit (int 0)]), (0, .kind .string)])] none)] none)) (.map [("v", int 3)]) := by
  row_bars

theorem «def-choice.tsv:d312» : Vet H {} (doc [] (.map [("v", false, .pref 1 (.kind (.leaf
    .integer)))] none)) (.map [("v", int 2)]) .valid := by
  row_passes (.map [("v", int 2)]) standing (.map [("v", int 1)]) (.map [("v", int 2)])

theorem «def-choice.tsv:d713» : Rejects H {} (doc [] (.map [("v", false, .map [("x", true, .or [(0,
    .nil), (0, .lit (int 1))])] none)] none)) (.map [("v", .str "")]) := by
  row_bars

theorem «disjunct.tsv:guard-pref-disjunct-gens» : Outputs H (doc [] (.map [("a", false, .or [(1,
    .lit (int 8080)), (0, .lit (int 1024))])] none)) (.map [("a", int 8080)]) := by
  row_builds (.map [("a", int 8080)]) standing (.map [("a", int 8080)])

theorem «disjunct.tsv:unify-pick» : Outputs H (doc [] (.map [("a", false, .meet (.lit (int 1)) (.or
    [(0, .lit (int 1)), (0, .lit (int 2))]))] none)) (.map [("a", int 1)]) := by
  row_builds (.map [("a", int 1)]) standing (.map [("a", int 1)])

theorem «disjunct.tsv:disjunct-pref-null-top-nested-gens» : Outputs H (doc [] (.map [("x", false,
    .map [("y", false, .or [(1, .lit .null), (0, .any)])] none)] none)) (.map [("x", .map [("y",
    .null)])]) := by
  row_builds (.map [("x", .map [("y", .null)])]) standing (.map [("x", .map [("y", .null)])])

theorem «disjunct.tsv:disjunct-null-plain-gens» : Outputs H (doc [] (.map [("x", false, .or [(0,
    .lit .null), (0, .lit .null)])] none)) (.map [("x", .null)]) := by
  row_builds (.map [("x", .null)]) standing (.map [("x", .null)])

theorem «disjunct.tsv:conj-commute» : Outputs H (doc [] (.map [("x", false, .meet (.or [(0, .lit
    (int 1)), (0, .lit (int 2))]) (.lit (int 2)))] none)) (.map [("x", int 2)]) := by
  row_builds (.map [("x", int 2)]) standing (.map [("x", int 2)])

theorem «pref.tsv:pref-choice-outside-gen» : Outputs H (doc [] (.map [("x", false, .or [(1, .lit
    (int 1)), (0, .lit (int 2))])] none)) (.map [("x", int 1)]) := by
  row_builds (.map [("x", int 1)]) standing (.map [("x", int 1)])

theorem «pref.tsv:default-str» : Outputs H (doc [] (.map [("a", false, .or [(1, .lit (.str
    "green")), (0, .kind .string)])] none)) (.map [("a", .str "green")]) := by
  row_builds (.map [("a", .str "green")]) standing (.map [("a", .str "green")])

theorem «pref.tsv:pref-kind-gate-spread-bool-err» : Fails H (doc [] (.map [("a", false, .map [("b",
    false, .lit (.bool true))] (some (.pref 1 (.lit (int 1)))))] none)) := by
  row_breaks

theorem «pref.tsv:deep» : Outputs H (doc [] (.map [("a", false, .map [("b", false, .map [("c",
    false, .or [(1, .lit (int 1)), (0, .kind .number)])] none)] none)] none)) (.map [("a", .map
    [("b", .map [("c", int 1)])])]) := by
  row_builds (.map [("a", .map [("b", .map [("c", int 1)])])]) standing (.map [("a", .map [("b",
    .map [("c", int 1)])])])

theorem «pref.tsv:pref-kind-gate-spread-map-err» : Fails H (doc [] (.map [("a", false, .map [("b",
    false, .map [] none)] (some (.pref 1 (.lit (int 1)))))] none)) := by
  row_breaks

theorem «pref.tsv:pref-twin-of-a-choice-met-at-another-arm» : Outputs H (doc [] (.map [("x", false,
    .meet (.or [(0, .or [(1, .or [(1, .lit (int 1)), (0, .lit (int 2))]), (1, .lit (int 2))]), (0,
    .lit (int 3))]) (.lit (int 3)))] none)) (.map [("x", int 3)]) := by
  row_builds (.map [("x", int 3)]) standing (.map [("x", int 3)])

theorem «defaults.tsv:defaults-equal-ranks-of-another-kind-refuse» : Fails H (doc [] (.map [("a",
    false, .meet (.pref 1 (.lit (int 1))) (.pref 1 (.lit (.str "a"))))] none)) := by
  row_breaks

theorem «defaults.tsv:defaults-refuse-other-shape» : Fails H (doc [] (.map [("a", false, .meet
    (.pref 1 (.lit (int 1))) (.map [("x", false, .lit (int 2))] none))] none)) := by
  row_breaks

theorem «def-path.tsv:pf3» : Vet H {} (doc [] (.map [("b", false, .call .pref [.lit (int 1)])]
    none)) (.map [("b", int 2)]) .valid := by
  row_passes (.map [("b", int 2)]) standing (.map [("b", int 1)]) (.map [("b", int 2)])

theorem «def-path.tsv:pf6» : Vet H {} (doc [] (.map [("b", false, .call .pref [.lit (int 1)])]
    none)) (.map [("b", .str "x")]) .invalid := by
  row_refuses standing (.map [("b", int 1)])

theorem «super.tsv:super-map-as-schema-gens» : Outputs H (doc [] (.map [("x", false, .meet (.call
    .super [.map [("a", false, .lit (int 1))] none]) (.map [("a", false, .lit (int 7))] none))]
    none)) (.map [("x", .map [("a", int 7)])]) := by
  row_builds (.map [("x", .map [("a", int 7)])]) standing (.map [("x", .map [("a", int 7)])])

theorem «super.tsv:super-map-as-schema-errc» : Fails H (doc [] (.map [("x", false, .meet (.call
    .super [.map [("a", false, .lit (int 1))] none]) (.map [("a", false, .lit (float (15 / 2)))]
    none))] none)) := by
  row_breaks

theorem «def-path.tsv:pf0» : Vet H {} (doc [] (.map [("b", false, .call .pref [.lit (int 1)])]
    none)) (.map []) .valid := by
  row_passes (.map [("b", int 1)]) standing (.map [("b", int 1)]) (.map [("b", int 1)])

theorem «def-path.tsv:pf9» : Vet H {} (doc [] (.map [("b", false, .call .pref [.map [("x", false,
    .lit (int 1))] none])] none)) (.map []) .valid := by
  row_passes (.map [("b", .map [("x", int 1)])]) standing (.map [("b", .map [("x", int 1)])]) (.map
    [("b", .map [("x", int 1)])])

theorem «def-path.tsv:pf12» : Vet H {} (doc [] (.map [("b", false, .call .pref [.map [("x", false,
    .lit (int 1))] none])] none)) (.map [("b", .map [("x", int 2)])]) .valid := by
  row_passes (.map [("b", .map [("x", int 2)])]) standing (.map [("b", .map [("x", int 1)])]) (.map
    [("b", .map [("x", int 2)])])

theorem «path.tsv:super-lifts-to-kind» : Outputs H (doc [] (.map [("a", false, .map [] none), ("b",
    false, .map [] none), ("d", false, .meet (.call .super [.call .path [.path ⟨.file, [.text
    "b"]⟩]]) (.call .path [.path ⟨.file, [.text "a"]⟩]))] none)) (.map [("a", .map []), ("b", .map
    []), ("d", .str "$.a")]) := by
  referring
  row_builds (.map [("a", .map []), ("b", .map []), ("d", .addr ⟨0, ["a"]⟩)]) standing (.map
    [("a", .map []), ("b", .map []), ("d", .addr ⟨0, ["a"]⟩)])

theorem «def-choice.tsv:d750» : Rejects H {} (doc [] (.map [("v", false, .map [("x", true, .or [(0,
    .call .min [.lit (int 0)]), (0, .kind .string)])] none)] none)) (.map [("v", int 0)]) := by
  row_bars

theorem «pref.tsv:pref-kind-disjunct» : Outputs H (doc [] (.map [("x", false, .call .pref [.or [(0,
    .kind .boolean), (0, .lit (int 11))]])] none)) (.map [("x", int 11)]) := by
  row_builds (.map [("x", int 11)]) standing (.map [("x", int 11)])

theorem «disjunct.tsv:disjunct-scalar-unresolved» : Fails H (doc [] (.map [("x", false, .or [(0,
    .lit (int 1)), (0, .lit (int 2))])] none)) := by
  row_nothing

end Aontu
