import Conformance.Recursion

/-! Rows of paths, names and variables. -/

namespace Aontu

variable {H : Host}

set_option maxHeartbeats 1000000 in
theorem «ref.tsv:relative» : Outputs H (doc [] (.map [("z", false, .meet (.map [("x", false, .map
    [("a", false, .lit (int 62))] none)] none) (.map [("y", false, .path ⟨.up 1, [.text "x", .text
    "a"]⟩)] none))] none)) (.map [("z", .map [("x", .map [("a", int 62)]), ("y", int 62)])]) := by
  referring
  row_builds (.map [("z", .map [("x", .map [("a", int 62)]), ("y", int 62)])]) standing (.map
    [("z", .map [("x", .map [("a", int 62)]), ("y", int 62)])])

theorem «ref.tsv:fanout» : Outputs H (doc [] (.map [("src", false, .lit (int 42)), ("a", false,
    .path ⟨.file, [.text "src"]⟩), ("b", false, .path ⟨.file, [.text "src"]⟩), ("c", false, .path
    ⟨.file, [.text "src"]⟩)] none)) (.map [("src", int 42), ("a", int 42), ("b", int 42), ("c", int
    42)]) := by
  referring
  row_builds (.map [("src", int 42), ("a", int 42), ("b", int 42), ("c", int 42)]) standing (.map
    [("src", int 42), ("a", int 42), ("b", int 42), ("c", int 42)])

theorem «ref.tsv:key-under-a-reference-answers-at-the-destination» : Outputs H (doc [] (.map [("a",
    false, .map [("n", false, .call .key []), ("x", false, .lit (int 1))] none), ("b", false, .map
    [("c", false, .path ⟨.file, [.text "a"]⟩)] none)] none)) (.map [("a", .map [("n", .str "a"),
    ("x", int 1)]), ("b", .map [("c", .map [("n", .str "c"), ("x", int 1)])])]) := by
  referring
  row_builds (.map [("a", .map [("n", .str "a"), ("x", int 1)]), ("b", .map [("c", .map [("n",
    .str "c"), ("x", int 1)])])]) standing (.map [("a", .map [("n", .str "a"), ("x", int 1)]),
    ("b", .map [("c", .map [("n", .str "c"), ("x", int 1)])])])

theorem «root-paths.tsv:rp-entry-same» : Outputs H (doc [] (.map [("a", false, .lit (int 1)), ("b",
    false, .path ⟨.file, [.text "a"]⟩), ("c", false, .path ⟨.global, [.text "a"]⟩)] none)) (.map
    [("a", int 1), ("b", int 1), ("c", int 1)]) := by
  referring
  row_builds (.map [("a", int 1), ("b", int 1), ("c", int 1)]) standing (.map [("a", int 1), ("b",
    int 1), ("c", int 1)])

theorem «def-path.tsv:p15» : Vet H {} (doc [] (.map [("a", false, .lit (int 1)), ("b", false, .path
    ⟨.file, [.text "a"]⟩)] none)) (.map [("a", int 2), ("b", int 2)]) .invalid := by
  referring
  row_refuses standing (.map [("a", int 1), ("b", int 1)])

theorem «def-path.tsv:p0» : Vet H {} (doc [] (.map [("a", false, .lit (int 1)), ("b", false, .path
    ⟨.file, [.text "a"]⟩)] none)) (.map [("a", int 1), ("b", int 1)]) .valid := by
  referring
  row_passes (.map [("a", int 1), ("b", int 1)]) standing (.map [("a", int 1), ("b", int 1)]) (.map
    [("a", int 1), ("b", int 1)])

theorem «def-path.tsv:p4» : Vet H .unfilled (doc [] (.map [("a", false, .lit (int 1)), ("b", false,
    .path ⟨.file, [.text "a"]⟩)] none)) (.map [("a", int 1), ("b", int 2)]) .invalid := by
  referring
  row_refuses standing (.map [("a", int 1), ("b", int 1)])

theorem «def-path.tsv:p39» : Vet H {} (doc [] (.map [("b", false, .path ⟨.file, [.text "a"]⟩)]
    none)) (.map [("a", int 5), ("b", int 5)]) .error := by
  referring
  row_unusable

theorem «def-path.tsv:p51» : Vet H {} (doc [] (.map [("a", false, .path ⟨.file, [.text "nope"]⟩)]
    none)) (.map [("a", int 1)]) .error := by
  referring
  row_unusable

theorem «path.tsv:capture-absolute» : Outputs H (doc [] (.map [("a", false, .map [("b", false, .lit
    (int 1))] none), ("d", false, .call .path [.path ⟨.file, [.text "a", .text "b"]⟩])] none))
    (.map [("a", .map [("b", int 1)]), ("d", .str "$.a.b")]) := by
  referring
  row_builds (.map [("a", .map [("b", int 1)]), ("d", .addr ⟨0, ["a", "b"]⟩)]) standing (.map
    [("a", .map [("b", int 1)]), ("d", .addr ⟨0, ["a", "b"]⟩)])

theorem «path.tsv:capture-relative» : Outputs H (doc [] (.map [("x", false, .map [("auth", false,
    .map [("p", false, .lit (int 1))] none), ("dep", false, .call .path [.path ⟨.up 1, [.text
    "auth"]⟩])] none)] none)) (.map [("x", .map [("auth", .map [("p", int 1)]), ("dep", .str
    ".auth")])]) := by
  referring
  row_builds (.map [("x", .map [("auth", .map [("p", int 1)]), ("dep", .addr ⟨1, ["auth"]⟩)])])
    standing (.map [("x", .map [("auth", .map [("p", int 1)]), ("dep", .addr ⟨1, ["auth"]⟩)])])

theorem «path.tsv:capture-parent-step» : Outputs H (doc [] (.map [("x", false, .map [("auth",
    false, .map [] none), ("b", false, .map [("dep", false, .call .path [.path ⟨.up 2, [.text
    "auth"]⟩])] none)] none)] none)) (.map [("x", .map [("auth", .map []), ("b", .map [("dep", .str
    "..auth")])])]) := by
  referring
  row_builds (.map [("x", .map [("auth", .map []), ("b", .map [("dep", .addr ⟨2, ["auth"]⟩)])])])
    standing (.map [("x", .map [("auth", .map []), ("b", .map [("dep", .addr ⟨2, ["auth"]⟩)])])])

theorem «path.tsv:prefix-meet-longer-wins» : Outputs H (doc [] (.map [("a", false, .map [("b",
    false, .map [("c", false, .lit (int 1))] none)] none), ("d", false, .meet (.call .path [.path
    ⟨.file, [.text "a"]⟩]) (.call .path [.path ⟨.file, [.text "a", .text "b"]⟩]))] none)) (.map
    [("a", .map [("b", .map [("c", int 1)])]), ("d", .str "$.a.b")]) := by
  referring
  row_builds (.map [("a", .map [("b", .map [("c", int 1)])]), ("d", .addr ⟨0, ["a", "b"]⟩)])
    standing (.map [("a", .map [("b", .map [("c", int 1)])]), ("d", .addr ⟨0, ["a", "b"]⟩)])

theorem «path.tsv:capture-is-data-target-absent» : Outputs H (doc [] (.map [("d", false, .call
    .path [.path ⟨.file, [.text "nope"]⟩])] none)) (.map [("d", .str "$.nope")]) := by
  referring
  row_builds (.map [("d", .addr ⟨0, ["nope"]⟩)]) standing (.map [("d", .addr ⟨0, ["nope"]⟩)])

theorem «path.tsv:kind-admits-value» : Outputs H (doc [] (.map [("a", false, .map [] none), ("d",
    false, .meet (.kind .path) (.call .path [.path ⟨.file, [.text "a"]⟩]))] none)) (.map [("a",
    .map []), ("d", .str "$.a")]) := by
  referring
  row_builds (.map [("a", .map []), ("d", .addr ⟨0, ["a"]⟩)]) standing (.map [("a", .map []),
    ("d", .addr ⟨0, ["a"]⟩)])

theorem «path.tsv:promotion-not-number» : Fails H (doc [] (.map [("d", false, .meet (.kind .path)
    (.lit (int 1)))] none)) := by
  row_breaks

theorem «optional.tsv:drop-ref» : Outputs H (doc [] (.map [("m", false, .map [("x", true, .kind
    .number), ("y", false, .lit (.str "Y"))] none), ("n", false, .path ⟨.file, [.text "m"]⟩)]
    none)) (.map [("m", .map [("y", .str "Y")]), ("n", .map [("y", .str "Y")])]) := by
  referring
  row_builds (.map [("m", .map [("y", .str "Y")]), ("n", .map [("y", .str "Y")])]) standing (.map
    [("m", .map [("x", int 1), ("y", .str "Y")]), ("n", .map [("x", int 1), ("y", .str "Y")])])

theorem «alias.tsv:alias-of-alias» : Outputs H (doc [("a", .name "b"), ("b", .lit (int 2))] (.map
    [("x", false, .name "a")] none)) (.map [("x", int 2)]) := by
  named_outputs (.map [("x", int 2)]) standing (.map [("%a", int 2), ("%b", int 2), ("x", int 2)])

theorem «alias.tsv:alias-redeclare-conflicts» : Fails H (doc [("n", .lit (int 1)), ("n", .lit (int
    2))] (.map [("a", false, .name "n")] none)) := by
  referring
  row_breaks

theorem «index.tsv:index-the-top-key» : Fails H (doc [] (.map [("x", false, .call .index [.lit (int
    0)])] none)) := by
  row_breaks

theorem «index.tsv:index-a-map-level» : Fails H (doc [] (.map [("x", false, .map [("a", false,
    .call .index [.lit (int 0)])] none)] none)) := by
  row_breaks

theorem «def-path.tsv:p84» : Vet H {} (doc [] (.map [("a", false, .pref 1 (.lit (int 1))), ("b",
    false, .path ⟨.file, [.text "a"]⟩)] none)) (.map [("b", int 1)]) .valid := by
  referring
  row_passes (.map [("a", int 1), ("b", int 1)]) standing (.map [("a", int 1), ("b", int 1)]) (.map
    [("a", int 1), ("b", int 1)])

theorem «def-path.tsv:p204» : Vet H {} (doc [] (.map [("x", false, .pref 1 (.path ⟨.file, [.text
    "y"]⟩)), ("y", false, .lit (int 1))] none)) (.map []) .valid := by
  referring
  row_passes (.map [("x", int 1), ("y", int 1)]) standing (.map [("x", int 1), ("y", int 1)]) (.map
    [("x", int 1), ("y", int 1)])

theorem «def-path.tsv:j60» : Vet H {} (doc [("T", .map [("x", false, .lit (int 1)), ("y", false,
    .path ⟨.up 1, [.text "x"]⟩)] none)] (.map [] none)) (.map []) .valid := by
  named_valid (.map []) standing (.map [("%T", .map [("x", int 1), ("y", int 1)])]) (.map [("%T",
    .map [("x", int 1), ("y", int 1)])])

set_option maxHeartbeats 1000000 in
theorem «def-path.tsv:p150» : Vet H {} (doc [("T", .map [("v", false, .path ⟨.file, [.text "c"]⟩)]
    none)] (.map [("c", false, .lit (int 7)), ("a", false, .name "T")] none)) (.map [("a", .map
    [("v", int 7)])]) .valid := by
  named_valid (.map [("c", int 7), ("a", .map [("v", int 7)])]) standing (.map [("%T", .map [("v",
    int 7)]), ("c", int 7), ("a", .map [("v", int 7)])]) (.map [("%T", .map [("v", int 7)]), ("c",
    int 7), ("a", .map [("v", int 7)])])

theorem «def-path.tsv:p24» : Vet H {} (doc [] (.map [("a", false, .kind (.leaf .integer)), ("b",
    false, .path ⟨.file, [.text "a"]⟩)] none)) (.map [("a", int 1)]) .valid := by
  referring
  row_passes (.map [("a", int 1), ("b", int 1)]) standing (.map [("a", int 1), ("b", int 1)]) (.map
    [("a", int 1), ("b", int 1)])

theorem «ref.tsv:key» : Outputs H (doc [] (.map [("a", false, .map [("k", false, .call .key [])]
    none)] none)) (.map [("a", .map [("k", .str "a")])]) := by
  row_builds (.map [("a", .map [("k", .str "a")])]) standing (.map [("a", .map [("k", .str "a")])])

theorem «ref.tsv:basic» : Outputs H (doc [] (.map [("a", false, .lit (int 1)), ("b", false, .path
    ⟨.file, [.text "a"]⟩)] none)) (.map [("a", int 1), ("b", int 1)]) := by
  referring
  row_builds (.map [("a", int 1), ("b", int 1)]) standing (.map [("a", int 1), ("b", int 1)])

theorem «ref.tsv:no-path» : Fails H (doc [] (.map [("a", false, .path ⟨.file, [.text "nope"]⟩)]
    none)) := by
  referring
  row_breaks

theorem «def-path.tsv:p72» : Vet H {} (doc [] (.map [("a", true, .lit (int 1)), ("b", false, .path
    ⟨.file, [.text "a"]⟩)] none)) (.map [("b", int 1)]) .valid := by
  referring
  row_passes (.map [("a", int 1), ("b", int 1)]) standing (.map [("a", int 1), ("b", int 1)]) (.map
    [("a", int 1), ("b", int 1)])

theorem «var.tsv:unknown» : Fails H (doc [] (.map [("a", false, .var "nope")] none)) := by
  row_breaks

end Aontu
