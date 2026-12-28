import Conformance.Verdict

/-! Rows of verdicts. -/

namespace Aontu

variable {H : Host}

theorem «def-verdict.tsv:e3» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .meet (.lit
    (int 1)) (.lit (int 2)))] none)] none)) (.map [("v", .map [("x", int 1)])]) .error := by
  row_error

theorem «def-verdict.tsv:e12» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .kind (.leaf
    .integer))] none)] none)) (.map [("v", .map [])]) .incomplete := by
  row_incomplete standing (.map [("v", .map [("x", int 1)])]) (.map [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:e14» : Vet H .partly (doc [] (.map [("v", false, .map [("x", false, .kind
    (.leaf .integer))] none)] none)) (.map [("v", .map [])]) .valid := by
  row_valid .null standing (.map [("v", .map [("x", int 1)])]) (.map [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:e21» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .pref 1
    (.lit (int 1)))] none)] none)) (.map [("v", .map [])]) .valid := by
  row_valid (.map [("v", .map [("x", int 1)])]) standing (.map [("v", .map [("x", int 1)])]) (.map
    [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:e22» : Vet H .unfilled (doc [] (.map [("v", false, .map [("x", false, .pref
    1 (.lit (int 1)))] none)] none)) (.map [("v", .map [])]) .incomplete := by
  row_incomplete standing (.map [("v", .map [("x", int 1)])]) (.map [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:e27» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .pref 1
    (.lit (int 1)))] none)] none)) (.map [("v", .map [("x", .str "a")])]) .invalid := by
  row_invalid standing (.map [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:e39» : Vet H {} (doc [] (.map [("v", false, .or [(1, .lit (int 1)), (1,
    .lit (int 2))])] none)) (.map [("v", int 1)]) .error := by
  row_error

theorem «def-verdict.tsv:e42» : Vet H {} (doc [] (.map [("v", false, .or [(0, .lit (int 1)), (0,
    .lit (int 2))])] none)) (.map [("v", int 3)]) .invalid := by
  row_invalid standing (.map [("v", int 1)])

theorem «def-verdict.tsv:e46» : Vet H .unfilled (doc [] (.map [("v", false, .or [(0, .lit (int 1)),
      (0, .lit (int 2))])] none)) (.map [("v", int 1)]) .valid := by
  row_valid (.map [("v", int 1)]) standing (.map [("v", int 1)]) (.map [("v", int 1)])

theorem «def-verdict.tsv:e54» : Vet H {} (doc [] (.map [("v", false, .map [("x", true, .kind (.leaf
    .integer))] none)] none)) (.map [("v", .map [])]) .valid := by
  row_valid (.map [("v", .map [])]) standing (.map [("v", .map [("x", int 1)])]) (.map [("v", .map
    [("x", int 1)])])

theorem «def-verdict.tsv:e57» : Vet H {} (doc [] (.map [("v", false, .map [("x", true, .kind (.leaf
    .integer))] none)] none)) (.map [("v", .map [("x", .str "a")])]) .invalid := by
  row_invalid standing (.map [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:e66» : Vet H {} (doc [] (.map [("v", false, .kind .string)] none)) (.map
    [("v", .str "")]) .invalid := by
  row_invalid standing (.map [("v", .str "a")])

theorem «def-verdict.tsv:e69» : Vet H {} (doc [] (.map [("v", false, .pref 1 (.lit (int 1)))] none))
    (.map [("v", int 2)]) .valid := by
  row_valid (.map [("v", int 2)]) standing (.map [("v", int 1)]) (.map [("v", int 2)])

theorem «def-verdict.tsv:e72» : Vet H {} (doc [] (.map [("v", false, .pref 1 (.lit (int 1)))]
      none)) (.map [("v", float (3 / 2))]) .invalid := by
  row_invalid standing (.map [("v", int 1)])

theorem «def-verdict.tsv:e95» : Vet H .partly (doc [] (.map [("v", false, .map [("x", false, .lit
    (int 1))] none)] none)) (.map [("v", .map [("x", int 1), ("y", int 2)])]) .valid := by
  row_valid (.map [("v", .map [("x", int 1), ("y", int 2)])]) standing (.map [("v", .map [("x",
    int 1)])]) (.map [("v", .map [("x", int 1), ("y", int 2)])])

theorem «def-verdict.tsv:e96» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .or [(1,
    .lit (int 1)), (0, .lit (int 2))])] none)] none)) (.map [("v", .map [])]) .valid := by
  row_valid (.map [("v", .map [("x", int 1)])]) standing (.map [("v", .map [("x", int 1)])]) (.map
    [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:e99» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .or [(0,
    .lit (int 1)), (0, .lit (int 2))])] none)] none)) (.map [("v", .map [])]) .incomplete := by
  row_incomplete standing (.map [("v", .map [("x", int 1)])]) (.map [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:e102» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .or [(1,
    .lit (int 1)), (1, .lit (int 2))])] none)] none)) (.map [("v", .map [])]) .error := by
  row_error

theorem «def-verdict.tsv:e108» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .kind
    (.leaf .integer))] none)] none)) (.map [("v", int 1)]) .invalid := by
  row_invalid standing (.map [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:e120» : Vet H {} (doc [] (.map [("v", false, .or [(0, .or [(1, .lit (int
    1)), (1, .lit (int 2))]), (0, .lit (int 3))])] none)) (.map [("v", int 3)]) .error := by
  row_error

theorem «def-verdict.tsv:e138» : Vet H {} (doc [] (.map [("v", false, .or [(0, .nil), (0, .lit (int
    1))])] none)) (.map [("v", int 1)]) .valid := by
  row_valid (.map [("v", int 1)]) standing (.map [("v", int 1)]) (.map [("v", int 1)])

theorem «def-verdict.tsv:e141» : Vet H {} (doc [] (.map [("v", false, .or [(0, .nil), (0, .lit (int
    1))])] none)) (.map [("v", int 2)]) .invalid := by
  row_invalid standing (.map [("v", int 1)])

theorem «def-verdict.tsv:e156» : Vet H {} (doc [] (.map [("v", false, .lit (.str "a"))] none)) (.map
    [("v", .str "a")]) .valid := by
  row_valid (.map [("v", .str "a")]) standing (.map [("v", .str "a")]) (.map [("v", .str "a")])

theorem «def-verdict.tsv:e162» : Vet H {} (doc [] (.map [("v", false, .lit .null)] none)) (.map
    [("v", .null)]) .valid := by
  row_valid (.map [("v", .null)]) standing (.map [("v", .null)]) (.map [("v", .null)])

theorem «def-verdict.tsv:e165» : Vet H {} (doc [] (.map [("v", false, .lit (.bool true))] none))
    (.map [("v", .bool false)]) .invalid := by
  row_invalid standing (.map [("v", .bool true)])

theorem «def-verdict.tsv:n124» : Vet H {} (doc [] (.map [("v", false, .kind (.leaf .biginteger))]
      none)) (.map [("v", float 1)]) .invalid := by
  row_invalid standing (.map [("v", big 1)])

theorem «def-verdict.tsv:na0» : Vet H {} (doc [] (.map [("v", false, .or [(1, .map [("b", false,
    .lit (int 1))] none), (0, .map [] none)])] none)) (.map [("v", .map [])]) .valid := by
  row_valid (.map [("v", .map [("b", int 1)])]) standing (.map [("v", .map [("b", int 1)])]) (.map
    [("v", .map [("b", int 1)])])

theorem «def-verdict.tsv:na6» : Vet H {} (doc [] (.map [("v", false, .or [(1, .lit (int 1)), (0,
    .kind (.leaf .integer))])] none)) (.map [("v", int 2)]) .valid := by
  row_valid (.map [("v", int 2)]) standing (.map [("v", int 1)]) (.map [("v", int 2)])

theorem «def-verdict.tsv:na36» : Vet H {} (doc [] (.map [("v", false, .or [(1, .map [("b", false,
    .lit (int 1))] none), (0, .map [] none)])] none)) (.map [("v", .map [("b", int 1)])]) .valid := by
  row_valid (.map [("v", .map [("b", int 1)])]) standing (.map [("v", .map [("b", int 1)])]) (.map
    [("v", .map [("b", int 1)])])

theorem «def-verdict.tsv:pa0» : Vet H {} (doc [] (.map [("v", false, .or [(1, .map [("b", false,
    .lit (int 1))] none), (0, .lit (.str "z"))])] none)) (.map [("v", .map [("b", int 2)])])
    .invalid := by
  row_invalid standing (.map [("v", .map [("b", int 1)])])

theorem «def-verdict.tsv:pa9» : Vet H {} (doc [] (.map [("v", false, .or [(1, .lit (.str "q")), (0,
    .lit (int 5))])] none)) (.map [("v", .str "r")]) .invalid := by
  row_invalid standing (.map [("v", .str "q")])

theorem «def-verdict.tsv:rk3» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .or [(1,
    .lit (int 1)), (1, .kind (.leaf .integer))])] none)] none)) (.map [("v", .map [])]) .valid := by
  row_valid (.map [("v", .map [("x", int 1)])]) standing (.map [("v", .map [("x", int 1)])]) (.map
    [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:rk4» : Vet H .unfilled (doc [] (.map [("v", false, .map [("x", false, .or
    [(1, .lit (int 1)), (1, .kind (.leaf .integer))])] none)] none)) (.map [("v", .map [])])
    .incomplete := by
  row_incomplete standing (.map [("v", .map [("x", int 1)])]) (.map [("v", .map [("x", int 1)])])

theorem «def-verdict.tsv:rk18» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .meet
    (.pref 1 (.lit (int 1))) (.pref 1 (.pref 1 (.lit (.str "s")))))] none)] none)) (.map [("v", .map
    [])]) .error := by
  row_error

theorem «def-verdict.tsv:rk60» : Vet H {} (doc [] (.map [("v", false, .map [("x", false, .meet (.or
    [(1, .lit (int 1)), (0, .lit (int 7))]) (.or [(1, .lit (int 7)), (0, .lit (int 1))]))] none)]
    none)) (.map [("v", .map [])]) .error := by
  row_error

end Aontu
