import Conformance.Marks
import Conformance.Trials

/-! Rows of `must`, `nof`, `when`, `contains`, `rest` and `len`. -/

namespace Aontu

variable {H : Host}

theorem «constraint-must.tsv:must-basic» : Outputs H (doc [] (.map [("a", false, .meet (.call .must
    [.or [(0, .lit (.str "gold")), (0, .lit (.str "silver"))], .lit (.str
    "tier must be a support tier name")]) (.lit (.str "gold")))] none)) (.map [("a", .str "gold")])
    := by
  row_builds (.map [("a", .str "gold")]) standing (.map [("a", .str "gold")])

theorem «constraint-must.tsv:must-reject-code» : Fails H (doc [] (.map [("a", false, .meet (.call
    .must [.or [(0, .lit (.str "gold")), (0, .lit (.str "silver"))], .lit (.str
    "tier must be a support tier name")]) (.lit (.str "lead")))] none)) := by
  row_breaks

theorem «constraint-must.tsv:must-container-arg» : Outputs H (doc [] (.map [("a", false, .meet
    (.call .must [.map [("k", false, .lit (int 1))] none, .lit (.str "m")]) (.map [("k", false, .lit
    (int 1))] none))] none)) (.map [("a", .map [("k", int 1)])]) := by
  row_builds (.map [("a", .map [("k", int 1)])]) standing (.map [("a", .map [("k", int 1)])])

theorem «constraint-must.tsv:must-trial-optional-member-passes» : Outputs H (doc [] (.map [("a",
    false, .meet (.call .must [.map [("x", true, .kind .number)] none, .lit (.str "m")]) (.map []
    none))] none)) (.map [("a", .map [])]) := by
  row_builds (.map [("a", .map [])]) standing (.map [("a", .map [])])

theorem «constraint-must.tsv:must-and-nof-one-admit-alike» : Outputs H (doc [] (.map [("a", false,
    .meet (.call .must [.map [("x", false, .kind .number)] none, .lit (.str "m")]) (.map [("x",
    false, .lit (int 1))] none)), ("b", false, .meet (.call .nof [.lit (int 1), .map [("x", false,
    .kind .number)] none]) (.map [("x", false, .lit (int 1))] none))] none)) (.map [("a", .map
    [("x", int 1)]), ("b", .map [("x", int 1)])]) := by
  row_builds (.map [("a", .map [("x", int 1)]), ("b", .map [("x", int 1)])]) standing (.map [("a",
    .map [("x", int 1)]), ("b", .map [("x", int 1)])])

theorem «constraint-must.tsv:must-condition-default» : Outputs H (doc [] (.map [("x", false, .meet
    (.lit (int 3)) (.call .must [.or [(1, .call .min [.lit (int 1)]), (0, .kind (.leaf .integer))],
    .lit (.str "m")]))] none)) (.map [("x", int 3)]) := by
  row_builds (.map [("x", int 3)]) standing (.map [("x", int 3)])

theorem «constraint-nof.tsv:nof-admits-a-boolean» : Outputs H (doc [] (.map [("a", false, .meet
    (.call .nof [.lit (int 1), .kind .boolean, .lit .null]) (.lit (.bool true)))] none)) (.map
    [("a", .bool true)]) := by
  row_builds (.map [("a", .bool true)]) standing (.map [("a", .bool true)])

theorem «constraint-nof.tsv:nof-a-repeated-branch-counts-twice» : Fails H (doc [] (.map [("a",
    false, .meet (.call .nof [.lit (int 1), .kind .string, .kind .string]) (.lit (.str "s")))]
    none)) := by
  row_breaks

theorem «constraint-nof.tsv:nof-refuses-when-none-admits» : Fails H (doc [] (.map [("a", false,
    .meet (.call .nof [.lit (int 1), .kind .string, .kind .number]) (.lit (.bool true)))] none)) :=
    by
  row_breaks

theorem «constraint-nof.tsv:nof-nested» : Outputs H (doc [] (.map [("a", false, .meet (.call .nof
    [.lit (int 1), .map [("b", false, .call .nof [.lit (int 0), .kind .string])] none]) (.map [("b",
    false, .lit (int 1))] none))] none)) (.map [("a", .map [("b", int 1)])]) := by
  row_builds (.map [("a", .map [("b", int 1)])]) standing (.map [("a", .map [("b", int 1)])])

theorem «constraint-nof.tsv:nof-a-count-constraint» : Outputs H (doc [] (.map [("a", false, .meet
    (.call .nof [.call .max [.lit (int 1)], .kind .string, .kind .number]) (.lit (int 1)))] none))
    (.map [("a", int 1)]) := by
  row_builds (.map [("a", int 1)]) standing (.map [("a", int 1)])

theorem «constraint-when.tsv:when-no-else-passes» : Outputs H (doc [] (.map [("a", false, .meet
    (.call .when [.kind .string, .lit (.str "a")]) (.lit (int 5)))] none)) (.map [("a", int 5)]) :=
    by
  row_builds (.map [("a", int 5)]) standing (.map [("a", int 5)])

theorem «constraint-when.tsv:when-a-boolean» : Outputs H (doc [] (.map [("a", false, .meet (.call
    .when [.kind .boolean, .lit (.bool true), .lit .null]) (.lit (.bool true)))] none)) (.map [("a",
    .bool true)]) := by
  row_builds (.map [("a", .bool true)]) standing (.map [("a", .bool true)])

theorem «constraint-when.tsv:when-any-always-holds» : Outputs H (doc [] (.map [("a", false, .meet
    (.call .when [.any, .kind .number]) (.lit (int 5)))] none)) (.map [("a", int 5)]) := by
  row_builds (.map [("a", int 5)]) standing (.map [("a", int 5)])

theorem «constraint-when.tsv:when-a-dependent-schema» : Outputs H (doc [] (.map [("a", false, .meet
    (.call .when [.map [("k", false, .any)] none, .map [("n", false, .kind .number)] none]) (.map
    [("k", false, .lit (int 1)), ("n", false, .lit (int 2))] none))] none)) (.map [("a", .map [("k",
    int 1), ("n", int 2)])]) := by
  row_builds (.map [("a", .map [("k", int 1), ("n", int 2)])]) standing (.map [("a", .map [("k", int
    1), ("n", int 2)])])

theorem «constraint-when.tsv:when-else-refuses» : Fails H (doc [] (.map [("a", false, .meet (.call
    .when [.kind .string, .lit (.str "a"), .call .min [.lit (int 0)]]) (.lit (int (-1))))] none)) :=
    by
  row_breaks

theorem «constraint-contains.tsv:contains-refuses-a-string» : Fails H (doc [] (.map [("a", false,
    .meet (.call .contains [.kind .string]) (.lit (.str "abc")))] none)) := by
  row_breaks

theorem «constraint-contains.tsv:contains-two-members-match» : Outputs H (doc [] (.map [("a", false,
    .meet (.call .contains [.kind .number, .lit (int 2)]) (.list [.lit (int 1), .lit (int 2), .lit
    (.str "x")] none false))] none)) (.map [("a", .list [int 1, int 2, .str "x"])]) := by
  row_builds (.map [("a", .list [int 1, int 2, .str "x"])]) standing (.map [("a", .list [int 1, int
    2, .str "x"])])

theorem «constraint-contains.tsv:contains-none-is-allowed» : Outputs H (doc [] (.map [("a", false,
    .meet (.call .contains [.kind .number, .lit (int 0)]) (.list [.lit (.str "x")] none false))]
    none)) (.map [("a", .list [.str "x"])]) := by
  row_builds (.map [("a", .list [.str "x"])]) standing (.map [("a", .list [.str "x"])])

theorem «constraint-length.tsv:length-map» : Outputs H (doc [] (.map [("a", false, .meet (.call .len
    [.lit (int 2)]) (.map [("x", false, .lit (int 1)), ("y", false, .lit (int 2))] none))] none))
    (.map [("a", .map [("x", int 1), ("y", int 2)])]) := by
  row_builds (.map [("a", .map [("x", int 1), ("y", int 2)])]) standing (.map [("a", .map [("x", int
    1), ("y", int 2)])])

theorem «constraint-length.tsv:length-scalar-not-string» : Fails H (doc [] (.map [("a", false, .meet
    (.call .len [.lit (int 3)]) (.lit (int 5)))] none)) := by
  row_breaks

theorem «constraint-length.tsv:length-exact-list-gens» : Outputs H (doc [] (.map [("a", false, .meet
    (.call .len [.lit (int 3)]) (.list [.lit (int 1), .lit (int 2), .lit (int 3)] none false))]
    none)) (.map [("a", .list [int 1, int 2, int 3])]) := by
  row_builds (.map [("a", .list [int 1, int 2, int 3])]) standing (.map [("a", .list [int 1, int 2,
    int 3])])

theorem «rest.tsv:rest-gens-no-member» : Outputs H (doc [] (.map [("a", false, .meet (.call .rest
    [.nil]) (.map [] none))] none)) (.map [("a", .map [])]) := by
  row_builds (.map [("a", .map [])]) standing (.map [("a", .map [])])

theorem «rest.tsv:rest-gens-no-cover» : Outputs H (doc [] (.map [("a", false, .meet (.call .rest
    [.kind .number]) (.map [("b", false, .lit (int 2))] none))] none)) (.map [("a", .map [("b", int
    2)])]) := by
  row_builds (.map [("a", .map [("b", int 2)])]) standing (.map [("a", .map [("b", int 2)])])

end Aontu
