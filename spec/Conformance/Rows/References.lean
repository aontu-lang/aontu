import Conformance.Recursion

/-! Rows of paths, names and variables. -/

namespace Aontu

variable {H : Host}

set_option maxRecDepth 4000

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

theorem «def-call.tsv:x2133» : Vet H {} (doc [] (.map [("v", false, .call .key [.lit (int (-1))])]
    none)) (.map [("v", .str "")]) .valid := by
  row_valid (.map [("v", .str "")]) standing (.map [("v", .str "")]) (.map [("v", .str "")])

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

/-! A list that is as long as its data, by a name whose text refers to it. -/

section
variable {v : Val} {data : Option Data}

/-- The text of the name `N` of the rows below. -/
abbrev chain : List (String × Val) :=
  [("N", .map [("n", false, .kind (.leaf .integer)), ("next", true, .name "N")] none)]

theorem chain_reads {E : Env} {i ws} : Means (one H chain v data)
    (.alts E [(Part.term "" [] [] (.name "N")).used i] ws) ↔ ws = [.of (.map
      [("n", false, (Part.term "" [] [] (.kind (.leaf .integer))).used (i + 1)),
        ("next", true, (Part.term "" [] [] (.name "N")).used (i + 1))] none)] := by
  induction i generalizing ws with
  | zero => simp [aontu, Part.used]
  | succ i ih => simp [aontu, Part.used, ih]

theorem chain_integer {E : Env} {i ws} : Means (one H chain v data)
    (.alts E [(Part.term "" [] [] (.kind (.leaf .integer))).used i] ws) ↔
      ws = [.of (.term "" [] [] (.kind (.leaf .integer)))] := by
  induction i generalizing ws with
  | zero => simp [aontu, Part.used]
  | succ i ih => simp [aontu, Part.used, ih]

@[aontu] theorem chain_recursive : Target.Recursive (one H chain v data) (.name "" "N") :=
  recursive_name (.head _) (.field (.tail _ (.head _)) .here)

theorem chain_kept : Kept (one H chain v data) (UsesOf "N") := by
  rintro E _ ⟨i, rfl⟩
  have a := @chain_reads H v data
  have b := @chain_integer H v data
  refine parts_by (.map [("n", int 1)]) ?_ ?_ ?_ ?_ ?_
  · aontu
  · aontu
  · aontu
    refine ⟨?_, .known ⟨_, rfl⟩⟩
    refine stand_to (int 1) ?_ ?_ ?_ ?_ ?_ <;> aontu
  · aontu
  · aontu
end

set_option maxHeartbeats 2000000 in
theorem «alias.tsv:alias-recursion-through-a-key» : Outputs H (doc [("N", .map [("n", false, .kind
    (.leaf .integer)), ("next", true, .name "N")] none)] (.map [("v", false, .meet (.name "N")
    (.map [("n", false, .lit (int 1)), ("next", false, .map [("n", false, .lit (int 2))] none)]
    none))] none)) (.map [("v", .map [("n", int 1), ("next", .map [("n", int 2)])])]) := by
  referring
  refine outputs ‹_› (usable_kept ‹_› chain_kept (.map [("%N", .map [("n", int 1)]), ("v", .map
    [("n", int 1), ("next", .map [("n", int 2)])])]) ?_ ?_) (.map [("v", .map [("n", int 1),
    ("next", .map [("n", int 2)])])]) ?_ ?_
  · seek
  · aontu <;> seek
  · seek
  · repeat (first | exact rfl | constructor)

theorem «ref.tsv:list-index» : Outputs H (doc [] (.map [("a", false, .list [.lit (int 10), .lit
    (int 20), .lit (int 30)] none false), ("b", false, .path ⟨.file, [.text "a", .text "1"]⟩)]
    none)) (.map [("a", .list [int 10, int 20, int 30]), ("b", int 20)]) := by
  referring
  row_builds (.map [("a", .list [int 10, int 20, int 30]), ("b", int 20)]) standing (.map [("a",
    .list [int 10, int 20, int 30]), ("b", int 20)])

theorem «def-path.tsv:p174» : Vet H {} (doc [] (.map [("a", false, .or [(0, .map [("v", false, .lit
    (int 1))] none), (0, .map [("v", false, .lit (int 2))] none)]), ("b", false, .path ⟨.file,
    [.text "a", .text "v"]⟩)] none)) (.map [("a", .map [("v", int 1)]), ("b", int 1)]) .error := by
  referring
  row_unusable

theorem «def-path.tsv:p42» : Vet H {} (doc [] (.map [("b", false, .path ⟨.file, [.text "a"]⟩)]
    none)) (.map [("b", int 5)]) .error := by
  referring
  row_unusable

theorem «budget.tsv:path-cycle-a-climb-off-the-top-is-left-to-evaluation» : Fails H (doc [] (.map
    [("a", false, .path ⟨.up 3, [.text "b"]⟩)] none)) := by
  referring
  row_breaks

theorem «path.tsv:kind-unmet» : Fails H (doc [] (.map [("y", false, .kind .path)] none)) := by
  row_withholds

theorem «ref.tsv:relative-add» : Outputs H (doc [] (.map [("x", false, .map [("a", false, .lit (int
    4))] none), ("y", false, .path ⟨.up 1, [.text "x", .text "a"]⟩)] none)) (.map [("x", .map
    [("a", int 4)]), ("y", int 4)]) := by
  referring
  row_builds (.map [("x", .map [("a", int 4)]), ("y", int 4)]) standing (.map [("x", .map [("a",
    int 4)]), ("y", int 4)])

end Aontu
