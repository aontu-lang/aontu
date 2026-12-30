import Conformance.Generators
import Conformance.Names
import Conformance.Nothing

/-! Rows of `match`, `each`, `filter`, `pack`, `apply`, `emit`, `at` and `maybe`. -/

namespace Aontu

variable {H : Host}

theorem «gen-each.tsv:each-template-alone» : Outputs H (doc [] (.map [("o", false, .call .each
    [.list [.lit (.str "a"), .lit (.str "b")] none false, .lit (.str "x")])] none)) (.map [("o",
    .list [.str "x", .str "x"])]) := by
  row_builds (.map [("o", .list [.str "x", .str "x"])]) standing (.map [("o", .list [.str "x", .str
    "x"])])

theorem «gen-each.tsv:each-key-is-index» : Outputs H (doc [] (.map [("o", false, .call .each [.list
    [.lit (.str "a"), .lit (.str "b")] none false, .map [("k", false, .call .key [])] none])] none))
    (.map [("o", .list [.map [("k", .str "0")], .map [("k", .str "1")]])]) := by
  row_builds (.map [("o", .list [.map [("k", .str "0")], .map [("k", .str "1")]])]) standing (.map
    [("o", .list [.map [("k", .str "0")], .map [("k", .str "1")]])])

theorem «gen-filter.tsv:filter-empty-map» : Outputs H (doc [] (.map [("d", false, .call .filter
    [.map [] none, .kind (.leaf .integer)])] none)) (.map [("d", .map [])]) := by
  row_builds (.map [("d", .map [])]) standing (.map [("d", .map [])])

theorem «gen-filter.tsv:filter-keeps-nothing» : Outputs H (doc [] (.map [("d", false, .call .filter
    [.list [.lit (int 1), .lit (int 2)] none false, .kind .string])] none)) (.map [("d", .list [])])
    := by
  row_builds (.map [("d", .list [])]) standing (.map [("d", .list [])])

theorem «gen-filter.tsv:filter-atom-condition» : Outputs H (doc [] (.map [("d", false, .call .filter
    [.list [.lit (int 1), .lit (int 2), .lit (int 3)] none false, .call .min [.lit (int 2)]])]
    none)) (.map [("d", .list [int 2, int 3])]) := by
  row_builds (.map [("d", .list [int 2, int 3])]) standing (.map [("d", .list [int 2, int 3])])

theorem «gen-emit.tsv:emit-empty-selection» : Outputs H (doc [] (.map [("o", false, .call .emit
    [.list [] none false, .map [("match", false, .map [] none), ("body", false, .list [.lit (.str
    "x")] none false)] none])] none)) (.map [("o", .list [])]) := by
  row_builds (.map [("o", .list [])]) standing (.map [("o", .list [])])

theorem «gen-emit.tsv:emit-scalar-nodes» : Outputs H (doc [] (.map [("o", false, .call .emit [.list
    [.lit (int 1), .lit (int 2)] none false, .map [("match", false, .kind (.leaf .integer)),
    ("body", false, .list [.lit (.str "n")] none false)] none])] none)) (.map [("o", .list [.str
    "n", .str "n"])]) := by
  row_builds (.map [("o", .list [.str "n", .str "n"])]) standing (.map [("o", .list [.str "n", .str
    "n"])])

theorem «at.tsv:at-literal-map» : Outputs H (doc [] (.map [("x", false, .call .at_ [.map [("a",
    false, .lit (int 2)), ("b", false, .lit (int 3))] none, .lit (.str "b")])] none)) (.map [("x",
    int 3)]) := by
  row_builds (.map [("x", int 3)]) standing (.map [("x", int 3)])

theorem «gen-each.tsv:each-empty-map» : Outputs H (doc [] (.map [("o", false, .call .each [.map []
    none, .map [("v", false, .call .outer [.lit (int 0)])] none])] none)) (.map [("o", .list [])])
    := by
  row_builds (.map [("o", .list [])]) standing (.map [("o", .list [])])

theorem «gen-each.tsv:each-bound-constraint-template» : Outputs H (doc [] (.map [("o", false, .call
    .each [.list [.lit (int 5), .lit (int 7)] none false, .meet (.call .outer [.lit (int 0)]) (.call
    .min [.lit (int 3)])])] none)) (.map [("o", .list [int 5, int 7])]) := by
  row_builds (.map [("o", .list [int 5, int 7])]) standing (.map [("o", .list [int 5, int 7])])

theorem «gen-each.tsv:each-list» : Outputs H (doc [] (.map [("o", false, .call .each [.list [.lit
    (.str "a"), .lit (.str "b")] none false, .map [("n", false, .call .outer [.lit (int 0)])]
    none])] none)) (.map [("o", .list [.map [("n", .str "a")], .map [("n", .str "b")]])]) := by
  row_builds (.map [("o", .list [.map [("n", .str "a")], .map [("n", .str "b")]])]) standing (.map
    [("o", .list [.map [("n", .str "a")], .map [("n", .str "b")]])])

theorem «at.tsv:at-literal-list» : Outputs H (doc [] (.map [("x", false, .call .at_ [.list [.lit
    (int 1), .lit (int 2)] none false, .lit (int 1)])] none)) (.map [("x", int 2)]) := by
  row_builds (.map [("x", int 2)]) standing (.map [("x", int 2)])

theorem «gen-each.tsv:each-data-scalar» : Fails H (doc [] (.map [("o", false, .call .each [.lit (int
    1), .call .outer [.lit (int 0)]])] none)) := by
  row_breaks

theorem «gen-pack.tsv:pack-key-integer» : Fails H (doc [] (.map [("d", false, .call .pack [.list
    [.lit (int 1)] none false, .map [("x", false, .lit (int 1))] none])] none)) := by
  row_breaks

theorem «gen-pack.tsv:pack-literal-list» : Outputs H (doc [] (.map [("d", false, .call .pack [.list
    [.lit (.str "a"), .lit (.str "b")] none false, .map [("x", false, .lit (int 1))] none])] none))
    (.map [("d", .map [("a", .map [("x", int 1)]), ("b", .map [("x", int 1)])])]) := by
  row_builds (.map [("d", .map [("a", .map [("x", int 1)]), ("b", .map [("x", int 1)])])]) standing
    (.map [("d", .map [("a", .map [("x", int 1)]), ("b", .map [("x", int 1)])])])

theorem «gen-emit.tsv:emit-template-not-map» : Fails H (doc [] (.map [("o", false, .call .emit
    [.list [.map [("k", false, .lit (int 1))] none] none false, .list [.kind (.leaf .integer)] none
    false])] none)) := by
  row_breaks

theorem «gen-emit.tsv:emit-data-integer» : Fails H (doc [] (.map [("o", false, .call .emit [.lit
    (int 1), .map [("match", false, .map [] none), ("body", false, .list [.lit (.str "x")] none
    false)] none])] none)) := by
  row_breaks

theorem «at.tsv:at-miss-scalar» : Fails H (doc [] (.map [("x", false, .call .at_ [.lit (int 1), .lit
    (.str "a")])] none)) := by
  row_breaks

theorem «maybe.tsv:maybe-keeps-conflict» : Fails H (doc [] (.map [("b", false, .call .maybe [.meet
    (.lit (int 1)) (.lit (int 2))])] none)) := by
  row_breaks

theorem «maybe.tsv:maybe-missing-gen» : Outputs H (doc [] (.map [("a", false, .lit (int 1)), ("b",
    false, .call .maybe [.path ⟨.file, [.text "gone"]⟩])] none)) (.map [("a", int 1)]) := by
  row_builds (.map [("a", int 1)]) standing (.map [("a", int 1), ("b", int 1)])

theorem «at.tsv:at-miss-data» : Fails H (doc [] (.map [("x", false, .call .at_ [.path ⟨.file, [.text
    "gone"]⟩, .lit (.str "a")])] none)) := by
  row_breaks

theorem «at.tsv:at-key-boolean» : Fails H (doc [] (.map [("m", false, .map [("a", false, .lit (int
    1))] none), ("x", false, .call .at_ [.path ⟨.file, [.text "m"]⟩, .lit (.bool true)])] none)) :=
    by
  row_breaks

theorem «at.tsv:at-key-float» : Fails H (doc [] (.map [("xs", false, .list [.lit (int 1), .lit (int
    2)] none false), ("x", false, .call .at_ [.path ⟨.file, [.text "xs"]⟩, .lit (float (3 / 2))])]
    none)) := by
  row_breaks

theorem «index.tsv:index-a-numeral-key-in-apply» : Fails H (doc [] (.map [("x", false, .list [.call
    .apply [.lit (int 1), .map [("0", false, .call .index [.lit (int 0)])] none]] none false)]
    none)) := by
  row_breaks

end Aontu
