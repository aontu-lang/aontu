import Conformance.Links

/-! Rows of links and declared relations. -/

namespace Aontu

set_option maxHeartbeats 1000000

variable {H : Host}

theorem «path.tsv:refer-merges-second-path» : Outputs H (doc [] (.map [("a", false, .map [("b",
    false, .map [("c", false, .lit (int 1))] none)] none), ("d", false, .meet (.meet (.call .relate
    []) (.call .path [.path ⟨.file, [.text "a"]⟩])) (.call .path [.path ⟨.file, [.text "a", .text
    "b"]⟩]))] none)) (.map [("a", .map [("b", .map [("c", int 1)])]), ("d", .str "$.a.b")]) := by
  refine outputs_links (.map [("a", .map [("b", .map [("c", int 1)])]), ("d", .addr ⟨0, ["a",
    "b"]⟩)]) [(["d"], [], ["a"]), (["d"], [], ["a", "b"])] [] [] (fun _ => 0) [] (.map [("a", .map
    [("b", .map [("c", int 1)])]), ("d", .addr ⟨0, ["a", "b"]⟩)]) (by plain) Post.none ?_ ?_ ?_ ?_
    ?_ ?_ ?_ (by shown) <;> linking

theorem «refer.tsv:address-not-a-number» : Fails H (doc [] (.map [("a", false, .map [] none), ("b",
    false, .meet (.call .relate []) (.lit (int 1)))] none)) := by
  refine fails_links [] (by plain) Post.none ?_ ?_ (bad_broken ?_) <;> linking

theorem «refer.tsv:bare-refer-is-not-concrete» : Fails H (doc [] (.map [("b", false, .call .relate
    [])] none)) := by
  refine fails_links [] (by plain) Post.none ?_ ?_ (bad_nothing ?_) <;> linking

theorem «refer.tsv:flow-conflict» : Fails H (doc [] (.map [("a", false, .map [("kind", false, .lit
    (int 1))] none), ("b", false, .meet (.call .relate [.map [("kind", false, .lit (int 2))] none])
    (.call .path [.path ⟨.file, [.text "a"]⟩]))] none)) := by
  refine fails_links [(["b"], [.term "" [] [] (.map [("kind", false, .lit (int 2))] none)], ["a"])]
    (by plain) (post (L := [(["b"], [.term "" [] [] (.map [("kind", false, .lit (int 2))] none)],
    ["a"])]) (by plain) .none (.map [("a", .map [("kind", int 1)]), ("b", (.addr ⟨0, ["a"]⟩))])
    ⟨["b"], [.term "" [] [] (.map [("kind", false, .lit (int 2))] none)], [], ⟨0, ["a"]⟩, ["a"]⟩ ?_
    ?_ rfl ?_ ?_ ?_) ?_ ?_ (bad_broken ?_) <;> linking

theorem «refer.tsv:flow-forward» : Outputs H (doc [] (.map [("b", false, .meet (.call .relate [.map
    [("k", false, .lit (int 1))] none]) (.call .path [.path ⟨.file, [.text "a"]⟩])), ("a", false,
    .map [] none)] none)) (.map [("a", .map [("k", int 1)]), ("b", .str "$.a")]) := by
  refine outputs_links (.map [("b", (.addr ⟨0, ["a"]⟩)), ("a", .map [("k", int 1)])]) [(["b"],
    [.term "" [] [] (.map [("k", false, .lit (int 1))] none)], ["a"])] [] [] (fun _ => 0) [] (.map
    [("a", .map [("k", int 1)]), ("b", (.addr ⟨0, ["a"]⟩))]) (by plain) (post (L := [(["b"], [.term
    "" [] [] (.map [("k", false, .lit (int 1))] none)], ["a"])]) (by plain) .none (.map [("b",
    (.addr ⟨0, ["a"]⟩)), ("a", .map [])]) ⟨["b"], [.term "" [] [] (.map [("k", false, .lit (int 1))]
    none)], [], ⟨0, ["a"]⟩, ["a"]⟩ ?_ ?_ rfl ?_ ?_ ?_) ?_ ?_ ?_ ?_ ?_ ?_ ?_ (by shown) <;> linking

theorem «refer.tsv:held-path-kind» : Outputs H (doc [] (.map [("a", false, .map [("k", false, .lit
    (int 1))] none), ("b", false, .meet (.meet (.call .relate []) (.kind .path)) (.call .path [.path
    ⟨.file, [.text "a"]⟩]))] none)) (.map [("a", .map [("k", int 1)]), ("b", .str "$.a")]) := by
  refine outputs_links (.map [("a", .map [("k", int 1)]), ("b", (.addr ⟨0, ["a"]⟩))]) [(["b"], [],
    ["a"])] [] [] (fun _ => 0) [] (.map [("a", .map [("k", int 1)]), ("b", (.addr ⟨0, ["a"]⟩))]) (by
    plain) Post.none ?_ ?_ ?_ ?_ ?_ ?_ ?_ (by shown) <;> linking

theorem «refer.tsv:link-inside-list» : Outputs H (doc [] (.map [("a", false, .map [("p", false,
    .list [.lit (int 1), .lit (int 2)] none false)] none), ("b", false, .meet (.call .relate [])
    (.call .path [.path ⟨.file, [.text "a", .text "p", .text "1"]⟩]))] none)) (.map [("a", .map
    [("p", .list [int 1, int 2])]), ("b", .str "$.a.p.1")]) := by
  refine outputs_links (.map [("a", .map [("p", .list [int 1, int 2])]), ("b", .addr ⟨0, ["a", "p",
    "1"]⟩)]) [(["b"], [], ["a", "p", "1"])] [] [] (fun _ => 0) [] (.map [("a", .map [("p", .list
    [int 1, int 2])]), ("b", .addr ⟨0, ["a", "p", "1"]⟩)]) (by plain) Post.none ?_ ?_ ?_ ?_ ?_ ?_ ?_
    (by shown) <;> linking

theorem «refer.tsv:link-not-embedding» : Outputs H (doc [] (.map [("a", false, .map [("port", false,
    .lit (int 8080))] none), ("b", false, .meet (.call .relate []) (.call .path [.path ⟨.file,
    [.text "a"]⟩]))] none)) (.map [("a", .map [("port", int 8080)]), ("b", .str "$.a")]) := by
  refine outputs_links (.map [("a", .map [("port", int 8080)]), ("b", (.addr ⟨0, ["a"]⟩))]) [(["b"],
    [], ["a"])] [] [] (fun _ => 0) [] (.map [("a", .map [("port", int 8080)]), ("b", (.addr ⟨0,
    ["a"]⟩))]) (by plain) Post.none ?_ ?_ ?_ ?_ ?_ ?_ ?_ (by shown) <;> linking

theorem «refer.tsv:relative-sibling» : Outputs H (doc [] (.map [("x", false, .map [("auth", false,
    .map [("port", false, .lit (int 80))] none), ("dep", false, .meet (.call .relate []) (.call
    .path [.path ⟨.up 1, [.text "auth"]⟩]))] none)] none)) (.map [("x", .map [("auth", .map
    [("port", int 80)]), ("dep", .str ".auth")])]) := by
  refine outputs_links (.map [("x", .map [("auth", .map [("port", int 80)]), ("dep", .addr ⟨1,
    ["auth"]⟩)])]) [(["x", "dep"], [], ["x", "auth"])] [] [] (fun _ => 0) [] (.map [("x", .map
    [("auth", .map [("port", int 80)]), ("dep", .addr ⟨1, ["auth"]⟩)])]) (by plain) Post.none ?_ ?_
    ?_ ?_ ?_ ?_ ?_ (by shown) <;> linking

theorem «refer.tsv:unresolved-empty-document» : Fails H (doc [] (.map [("b", false, .meet (.call
    .relate []) (.call .path [.path ⟨.file, [.text "nope"]⟩]))] none)) := by
  refine fails_links [(["b"], [], ["nope"])] (by plain) Post.none ?_ ?_ (bad_lead (.map [("b",
    (.addr ⟨0, ["nope"]⟩))]) ⟨["b"], [], [], ⟨0, ["nope"]⟩, ["nope"]⟩ rfl ?_ ?_ ?_) <;> linking

theorem «refer.tsv:unresolved-inside-a-node» : Fails H (doc [] (.map [("a", false, .map [("port",
    false, .lit (int 8080))] none), ("b", false, .meet (.call .relate []) (.call .path [.path
    ⟨.file, [.text "a", .text "nope"]⟩]))] none)) := by
  refine fails_links [(["b"], [], ["a", "nope"])] (by plain) Post.none ?_ ?_ (bad_lead (.map [("a",
    .map [("port", int 8080)]), ("b", .addr ⟨0, ["a", "nope"]⟩)]) ⟨["b"], [], [], ⟨0, ["a",
    "nope"]⟩, ["a", "nope"]⟩ rfl ?_ ?_ ?_) <;> linking

theorem «relation.tsv:atom-relation-member-is-a-link-target» : Outputs H (doc [] (.map [("p", false,
    .map [] none), ("r", false, .meet (.meet (.call .relate []) (.call .acyclic [])) (.map [("a",
    false, .call .path [.path ⟨.file, [.text "p"]⟩])] none)), ("q", false, .meet (.call .relate [])
    (.call .path [.path ⟨.file, [.text "r", .text "a"]⟩]))] none)) (.map [("p", .map []), ("q", .str
    "$.r.a"), ("r", .map [("a", .str "$.p")])]) := by
  refine outputs_links (.map [("p", .map []), ("r", .map [("a", (.addr ⟨0, ["p"]⟩))]), ("q", .addr
    ⟨0, ["r", "a"]⟩)]) [(["r"], [], ["p"]), (["q"], [], ["r", "a"])] ["r"] [] (fun p =>
    p.length.pred + if p = [] then 1 else 0) [] (.map [("p", .map []), ("q", .addr ⟨0, ["r", "a"]⟩),
    ("r", .map [("a", (.addr ⟨0, ["p"]⟩))])]) (by plain) Post.none ?_ ?_ ?_ ?_ ?_ ?_ ?_ (by shown)
    <;> linking

theorem «relation.tsv:atoms-are-transparent-at-generation» : Outputs H (doc [] (.map [("a", false,
    .map [("dependsOn", false, .meet (.meet (.call .relate []) (.call .acyclic [])) (.list [.call
    .path [.path ⟨.file, [.text "b"]⟩]] none false))] none), ("b", false, .map [] none)] none))
    (.map [("a", .map [("dependsOn", .list [.str "$.b"])]), ("b", .map [])]) := by
  refine outputs_links (.map [("a", .map [("dependsOn", (.list [.addr ⟨0, ["b"]⟩]))]), ("b", .map
    [])]) [(["a", "dependsOn"], [], ["b"])] ["dependsOn"] [] (fun p => if p = ["a"] then 1 else 0)
    [] (.map [("a", .map [("dependsOn", (.list [.addr ⟨0, ["b"]⟩]))]), ("b", .map [])]) (by plain)
    Post.none ?_ ?_ ?_ ?_ ?_ ?_ ?_ (by shown) <;> linking

theorem «relation.tsv:bare-atom-is-silent» : Outputs H (doc [] (.map [("s", false, .map [("d", true,
    .call .acyclic [])] none)] none)) (.map [("s", .map [])]) := by
  refine outputs_links (.map [("s", .map [("d", .null)])]) [] ["d"] [] (fun _ => 0) [] (.map [("s",
    .map [])]) (by plain) Post.none ?_ ?_ ?_ ?_ ?_ ?_ ?_ (by shown) <;> linking

theorem «relation.tsv:generation-refuses-a-missing-inverse» : Fails H (doc [] (.map [("a", false,
    .map [("dependsOn", false, .meet (.meet (.call .relate []) (.call .inverse [.lit (.str
    "usedBy")])) (.list [.call .path [.path ⟨.file, [.text "b"]⟩]] none false))] none), ("b", false,
    .map [] none)] none)) := by
  refine fails_links [(["a", "dependsOn"], [], ["b"])] (by plain) Post.none ?_ ?_ (bad_turn (L :=
    [(["a", "dependsOn"], [], ["b"])]) (.map [("a", .map [("dependsOn", (.list [.addr ⟨0,
    ["b"]⟩]))]), ("b", .map [])]) ["a"] "dependsOn" "usedBy" ["a"] ⟨["a", "dependsOn"], [], ["0"],
    ⟨0, ["b"]⟩, ["b"]⟩ rfl ?_ ?_ rfl ?_ ?_ ?_) <;> linking

theorem «relation.tsv:inverse-name-refused» : Fails H (doc [] (.map [("d", false, .meet (.call
    .relate []) (.call .inverse [.lit (int 1)]))] none)) := by
  refine fails_links [] (by plain) Post.none ?_ ?_ (bad_name (.map [("d", .addr ⟨0, ["d"]⟩)]) [] "d"
    (int 1) trivial ?_ ?_ ?_ ?_) <;> linking

theorem «relation.tsv:lone-atom-refuses-generation» : Fails H (doc [] (.map [("rules", false, .map
    [("next", false, .call .acyclic [])] none), ("a", false, .map [("next", false, .meet (.call
    .relate []) (.list [.call .path [.path ⟨.file, [.text "b"]⟩]] none false))] none), ("b", false,
    .map [("next", false, .meet (.call .relate []) (.list [.call .path [.path ⟨.file, [.text "a"]⟩]]
    none false))] none)] none)) := by
  refine fails_links [(["a", "next"], [], ["b"]), (["b", "next"], [], ["a"])] (by plain) Post.none
    ?_ ?_ (bad_round (.map [("rules", .map [("next", .null)]), ("a", .map [("next", (.list [.addr
    ⟨0, ["b"]⟩]))]), ("b", .map [("next", (.list [.addr ⟨0, ["a"]⟩]))])]) ["rules"] "next" ["a"]
    [⟨["a", "next"], [], ["0"], ⟨0, ["b"]⟩, ["b"]⟩, ⟨["b", "next"], [], ["0"], ⟨0, ["a"]⟩, ["a"]⟩]
    rfl ?_ ?_ ?_) <;> linking

theorem «relation.tsv:target-holds» : Outputs H (doc [] (.map [("a", false, .map [("dependsOn",
    false, .meet (.call .relate [.map [("kind", false, .lit (.str "service"))] none]) (.list [.call
    .path [.path ⟨.file, [.text "b"]⟩]] none false))] none), ("b", false, .map [("kind", false, .lit
    (.str "service"))] none)] none)) (.map [("a", .map [("dependsOn", .list [.str "$.b"])]), ("b",
    .map [("kind", .str "service")])]) := by
  refine outputs_links (.map [("a", .map [("dependsOn", (.list [.addr ⟨0, ["b"]⟩]))]), ("b", .map
    [("kind", .str "service")])]) [(["a", "dependsOn"], [.term "" [] [] (.map [("kind", false, .lit
    (.str "service"))] none)], ["b"])] [] [] (fun _ => 0) [] (.map [("a", .map [("dependsOn", (.list
    [.addr ⟨0, ["b"]⟩]))]), ("b", .map [("kind", .str "service")])]) (by plain) (post (L := [(["a",
    "dependsOn"], [.term "" [] [] (.map [("kind", false, .lit (.str "service"))] none)], ["b"])])
    (by plain) .none (.map [("a", .map [("dependsOn", (.list [.addr ⟨0, ["b"]⟩]))]), ("b", .map
    [("kind", .str "service")])]) ⟨["a", "dependsOn"], [.term "" [] [] (.map [("kind", false, .lit
    (.str "service"))] none)], ["0"], ⟨0, ["b"]⟩, ["b"]⟩ ?_ ?_ rfl ?_ ?_ ?_) ?_ ?_ ?_ ?_ ?_ ?_ ?_
    (by shown) <;> linking

end Aontu
