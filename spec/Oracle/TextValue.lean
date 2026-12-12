import Oracle.Base

/-! The oracle's cases for a call on text over a term whose arms all hold one value. -/

open Aontu
open Case

/-- Ruling 120: a call on text reads a term whose arms all hold one
value as that value, as ruling 113 has `+` and the calls on numbers
read it. Each argument of each call, through a path, over a lone
default and over a default written beside its own value: `upper` and
`lower` over a string, a number and each end of a range; `esc` and
`usc` with their variant; `encode` and `decode` with their name; `rep`
with its pattern and its replacement; `split` with its separator;
`translate` with both sets; `nom` with its style, an acronym list as
its second argument and as its third, and a member of that list;
`abnf`; and `parse` with its grammar and its text, and alone as a
constraint. Then `upper` over each way a term holds one value: two
defaults met, two ranks met and written, a default met with a choice
that holds its value, on either side, and the arm a dead arm leaves. A
choice whose arms differ is refused as it was: a default beside its
kind and beside another string. The term written in the call. A default
of the wrong kind, refused as the value is: a boolean, a number where a
string goes, a name that names no encoding, a string as a range, a
range on a number, and a name with no word in it. And data that takes
the default, overrides it and refuses what the call makes. Then the kind
decides, not the digits: a default float is refused as either end of a
range, as the float is. And a path is its own kind and no text: refused
as a default under `upper`, `esc` and `parse`, and where it stands as a
pattern, a replacement, a separator and a member of an acronym list. -/
def textValueCases : List (Decls × Val × Data) :=
  let px : Val := p ["p"]
  let on (v c : Val) : Val := m [("p", v), ("x", c)]
  let lone (v : Val) : Val := .pref 1 v
  let writ (v : Val) : Val := .or [(1, v), (0, v)]
  let both (v c : Val) : List (Decls × Val × Data) :=
    [([], on (lone v) c, dm []), ([], on (writ v) c, dm [])]
  let ab : Val := str "ab"
  let one : Val := int 1
  let dec : Val := .lit (.num (.bigdecimal (.of 15 1)))
  let g : Val := str "a = \"b\""
  let acr : Val := .list [str "ID"] none true
  let up (v : Val) : Val := .call .upper [v]
  let f1 : Val := .lit (.num (.float (.dyadic 1 0)))
  let adr : Val := ad 0 ["a", "b"]
  both ab (up px) ++
  both (str "AB") (.call .lower [px]) ++
  both ab (.call .upper [px, int 0, one]) ++
  both dec (up px) ++
  both dec (.call .lower [px]) ++
  both one (.call .upper [str "abc", px]) ++
  both one (.call .upper [str "abc", int 0, px]) ++
  both one (.call .lower [str "ABC", px]) ++
  both (str "a\"b") (.call .esc [px]) ++
  both (str "xml") (.call .esc [str "a<b", px]) ++
  both (str "a\\nb") (.call .usc [px]) ++
  both (str "xml") (.call .usc [str "a&lt;b", px]) ++
  both (str "hi") (.call .encode [px, str "base64"]) ++
  both (str "base64") (.call .encode [str "hi", px]) ++
  both (str "aGk=") (.call .decode [px, str "base64"]) ++
  both (str "base64") (.call .decode [str "aGk=", px]) ++
  both (str "abc") (.call .rep [px, str "b", str "x"]) ++
  both (str "b") (.call .rep [str "abc", px, str "x"]) ++
  both (str "x") (.call .rep [str "abc", str "b", px]) ++
  both (str "a,b") (.call .split [px, str ","]) ++
  both (str ",") (.call .split [str "a,b", px]) ++
  both (str "abc") (.call .translate [px, str "ab", str "xy"]) ++
  both ab (.call .translate [str "abc", px, str "xy"]) ++
  both (str "xy") (.call .translate [str "abc", str "ab", px]) ++
  both (str "user id") (.call .nom [px]) ++
  both (str "user id") (.call .nom [px, str "camel"]) ++
  both (str "camel") (.call .nom [str "user id", px]) ++
  both acr (.call .nom [str "user id", px]) ++
  both acr (.call .nom [str "user id", str "camel", px]) ++
  both (str "ID") (.call .nom [str "user id", str "camel", lst [px]]) ++
  both g (.call .abnf [px]) ++
  both g (.call .parse [px, str "b"]) ++
  both (str "b") (.call .parse [g, px]) ++
  both g (.meet (.call .parse [px]) (str "b")) ++
  [([], on (.meet (lone ab) (lone ab)) (up px), dm []),
    ([], on (.meet (lone ab) (.pref 2 ab)) (up px), dm []),
    ([], on (.or [(1, ab), (2, ab)]) (up px), dm []),
    ([], on (.meet (lone ab) (.or [(0, ab), (0, .integer)])) (up px), dm []),
    ([], on (.meet (.or [(1, ab), (0, .integer)]) (lone ab)) (up px), dm []),
    ([], on (.meet (.or [(1, ab), (0, .integer)]) .string) (up px), dm []),
    ([], on (.meet (lone ab) .string) (up px), dm []),
    ([], on (.or [(1, ab), (0, .string)]) (up px), dm []),
    ([], on (.or [(1, ab), (0, str "zz")]) (up px), dm []),
    ([], on (.meet (lone ab) (.pref 2 (str "zz"))) (up px), dm []),
    ([], m [("x", up (lone ab))], dm []),
    ([], m [("x", up (writ ab))], dm []),
    ([], m [("x", .call .esc [writ (str "a\"b")])], dm []),
    ([], m [("x", .call .rep [str "abc", lone (str "b"), str "x"])], dm []),
    ([], on (lone (.lit (.bool true))) (up px), dm []),
    ([], on (lone one) (.call .esc [px]), dm []),
    ([], on (lone (str "nope")) (.call .encode [str "hi", px]), dm []),
    ([], on (lone ab) (.call .upper [str "abc", px]), dm []),
    ([], on (lone dec) (.call .upper [px, int 0, one]), dm []),
    ([], on (lone (str "")) (.call .nom [px]), dm []),
    ([], on (lone (str "a&b")) (.call .usc [px, str "xml"]), dm []),
    ([], on (lone ab) (up px), dm [("p", .str "zz")]),
    ([], on (lone ab) (up px), dm [("p", .str "ab")]),
    ([], on (lone ab) (up px), dm [("x", .str "AB")]),
    ([], on (lone ab) (up px), dm [("x", .str "ZZ")]),
    ([], on (lone ab) (up px), dm [("p", .str "zz"), ("x", .str "ZZ")]),
    ([], on (writ ab) (up px), dm [("p", .str "zz")]),
    ([], on (.or [(1, ab), (0, .string)]) (up px), dm [("p", .str "zz")]),
    ([], on (lone f1) (.call .upper [str "abc", px]), dm []),
    ([], on (lone f1) (.call .upper [str "abc", int 0, px]), dm []),
    ([], on (lone f1) (.call .lower [str "ABC", px]), dm []),
    ([], on (lone f1) (.call .lower [str "ABC", int 0, px]), dm []),
    ([], on (lone adr) (up px), dm []),
    ([], on (lone adr) (.call .esc [px]), dm []),
    ([], on (lone adr) (.call .parse [g, px]), dm []),
    ([], on adr (.call .rep [str "abc", px, str "x"]), dm []),
    ([], on adr (.call .rep [str "abc", str "b", px]), dm []),
    ([], on adr (.call .split [str "a.b", px]), dm []),
    ([], on adr (.call .nom [str "user id", str "camel", lst [px]]), dm [])]

set_option maxRecDepth 8192 in
theorem textValueCases_checkable : ∀ c ∈ textValueCases,
    (∀ d, d ∈ c.1 → d.2.CheckableA) ∧ c.2.1.CheckableA := by decide

theorem text_value_verdict_exact : ∀ c ∈ textValueCases, ∀ (m : Mode) (v : Verdict),
    vetP m c.1 c.2.1 c.2.2 = v ↔ VetP m c.1 c.2.1 c.2.2 v :=
  fun c hc _ v => vetP_iff (textValueCases_checkable c hc).1 (textValueCases_checkable c hc).2 v
