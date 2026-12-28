import Conformance.Lists
import Conformance.Numbers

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

theorem «number-model.tsv:exp-out-of-int64-err» : Fails H (doc [] (.map [("x", false, .meet (.lit
    (float 1000000000000000000000)) (.kind (.leaf .integer)))] none)) := by
  row_breaks

theorem «number-model.tsv:int-add-unify-integer» : Outputs H (doc [] (.map [("x", false, .meet
    (.call .plus [.lit (int 1), .lit (int 2)]) (.kind (.leaf .integer)))] none)) (.map [("x", int
    3)]) := by
  row_builds (.map [("x", int 3)]) standing (.map [("x", int 3)])

theorem «number-model.tsv:float-add-unify-integer-err» : Fails H (doc [] (.map [("x", false, .meet
    (.call .plus [.lit (float (3 / 2)), .lit (float (3 / 2))]) (.kind (.leaf .integer)))] none)) :=
    by
  row_breaks

theorem «number-model.tsv:upper-num-unify-number» : Outputs H (doc [] (.map [("x", false, .meet
    (.call .upper [.lit (float (2476979795053773 / 2251799813685248))]) (.kind .number))] none))
    (.map [("x", int 2)]) := by
  row_builds (.map [("x", float 2)]) standing (.map [("x", float 2)])

theorem «number-tower.tsv:float-plus-bigint-err» : Fails H (doc [] (.map [("x", false, .call .plus
    [.lit (float 1), .lit (big 2)])] none)) := by
  row_breaks

theorem «number-tower.tsv:int-vs-bigint-err» : Fails H (doc [] (.map [("x", false, .meet (.lit (int
    5)) (.lit (big 5)))] none)) := by
  row_breaks

theorem «number-tower.tsv:float-meet-integer-err» : Fails H (doc [] (.map [("a", false, .meet (.kind
    (.leaf .float)) (.kind (.leaf .integer)))] none)) := by
  row_breaks

theorem «number-tower.tsv:number-disjunct-admits-float» : Outputs H (doc [] (.map [("a", false,
    .meet (.lit (float (3 / 2))) (.or [(0, .kind .number), (0, .kind .string)]))] none)) (.map
    [("a", float (3 / 2))]) := by
  row_builds (.map [("a", float (3 / 2))]) standing (.map [("a", float (3 / 2))])

theorem «constraint-bound.tsv:bound-exact-endpoint-member» : Outputs H (doc [] (.map [("a", false,
    .meet (.call .min [.lit (dec (3 / 2))]) (.lit (int 2)))] none)) (.map [("a", int 2)]) := by
  row_builds (.map [("a", int 2)]) standing (.map [("a", int 2)])

theorem «constraint-bound.tsv:bound-reject-above-max» : Fails H (doc [] (.map [("a", false, .meet
    (.call .max [.lit (int 65535)]) (.lit (int 99999)))] none)) := by
  row_breaks

theorem «constraint-bound.tsv:neq-leaf-aware-float-ok» : Outputs H (doc [] (.map [("a", false, .meet
    (.call .neq [.lit (int 1)]) (.lit (float 1)))] none)) (.map [("a", int 1)]) := by
  row_builds (.map [("a", float 1)]) standing (.map [("a", float 1)])

theorem «constraint-bound.tsv:bound-string-lexical» : Outputs H (doc [] (.map [("a", false, .meet
    (.call .min [.lit (.str "m")]) (.lit (.str "x")))] none)) (.map [("a", .str "x")]) := by
  row_builds (.map [("a", .str "x")]) standing (.map [("a", .str "x")])

theorem «constraint-bound.tsv:bound-empty-window» : Fails H (doc [] (.map [("a", false, .meet (.call
    .min [.lit (int 5)]) (.call .max [.lit (int 3)]))] none)) := by
  row_breaks

theorem «constraint-bound.tsv:bound-domain-mix-empty» : Fails H (doc [] (.map [("a", false, .meet
    (.call .min [.lit (int 0)]) (.call .min [.lit (.str "a")]))] none)) := by
  row_breaks

theorem «constraint-bound.tsv:bound-integral-gap» : Fails H (doc [] (.map [("a", false, .meet (.meet
    (.kind (.leaf .integer)) (.call .above [.lit (int 1)])) (.call .beneath [.lit (int 2)]))] none))
    := by
  row_withholds

theorem «types.tsv:any-admits» : Outputs H (doc [] (.map [("a", false, .meet .any (.lit (int 1)))]
    none)) (.map [("a", int 1)]) := by
  row_builds (.map [("a", int 1)]) standing (.map [("a", int 1)])

theorem «types.tsv:any-unmet» : Fails H (doc [] (.map [("a", false, .any)] none)) := by
  row_withholds

theorem «types.tsv:string-refuses-the-empty-string» : Fails H (doc [] (.map [("b", false, .meet
    (.kind .string) (.lit (.str "")))] none)) := by
  row_breaks

theorem «types.tsv:empty-admits-the-empty-string» : Outputs H (doc [] (.map [("c", false, .meet
    (.kind .anyString) (.lit (.str "")))] none)) (.map [("c", .str "")]) := by
  row_builds (.map [("c", .str "")]) standing (.map [("c", .str "")])

theorem «cue.tsv:cue-s10» : Outputs H (doc [] (.map [("a", false, .call .div [.lit (int 7), .lit
    (int 2)]), ("b", false, .call .mod [.lit (int (-7)), .lit (int 2)]), ("c", false, .call .rem
    [.lit (int (-7)), .lit (int 2)])] none)) (.map [("a", int 3), ("b", int 1), ("c", int (-1))]) :=
    by
  row_builds (.map [("a", int 3), ("b", int 1), ("c", int (-1))]) standing (.map [("a", int 3),
    ("b", int 1), ("c", int (-1))])

theorem «cue.tsv:cue-s11» : Outputs H (doc [] (.map [("a", false, .call .div [.lit (float 7), .lit
    (int 2)])] none)) (.map [("a", float (7 / 2))]) := by
  row_builds (.map [("a", float (7 / 2))]) standing (.map [("a", float (7 / 2))])

theorem «arith.tsv:arith-div-by-zero» : Fails H (doc [] (.map [("x", false, .call .div [.lit (int
    7), .lit (int 0)])] none)) := by
  row_breaks

theorem «edge.tsv:edge-disjunct-empty» : Fails H (doc [] (.map [("a", false, .meet (.or [(0, .lit
    (int 1)), (0, .lit (int 2))]) (.lit (int 3)))] none)) := by
  row_breaks

theorem «edge.tsv:edge-constraint-nil» : Fails H (doc [] (.map [("a", false, .meet (.call .min [.lit
    (int 0)]) .nil)] none)) := by
  row_withholds

theorem «edge.tsv:edge-neg-bound-member» : Outputs H (doc [] (.map [("a", false, .meet (.meet (.kind
    (.leaf .integer)) (.call .min [.lit (float (-5 / 2))])) (.lit (int (-2))))] none)) (.map [("a",
    int (-2))]) := by
  row_builds (.map [("a", int (-2))]) standing (.map [("a", int (-2))])

theorem «arith.tsv:arith-integer-range» : Fails H (doc [] (.map [("x", false, .call .mul [.lit (int
    4503599627370496), .lit (int 4503599627370496)])] none)) := by
  row_breaks

end Aontu
