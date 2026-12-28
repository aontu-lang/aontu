import Aontu.Data

/-!
# What other standards supply

The names of the functions, and what the language takes from elsewhere rather than states: patterns,
formats, grammars, letter case, the text of a number, the texts and orders of the scalar types, and
the files loads name. Each is a field of `Host`, which names the standard or the section of the
reference that fixes it.

Reference: docs/reference-language.md, "Functions", "Scalar types", "Formats", "Grammars", "`re`
and the pattern language", "`len` semantics" and "Source loading"; docs/reference-functions.md,
"The call surface"; docs/reference-generation.md, "The components". Examples of theirs, read by
the declarations below:

- `duration("PT60M")` and `duration("PT1H")` are one value: `makes` gives both the text `PT1H`.
- `len(5)` admits `bytes("aGVsbG8=")`: the size is five bytes, though the text has eight characters.
- `P1M` is neither at most nor at least `P30D`: `le .duration` holds neither way.
-/

namespace Aontu

/-- The functions: the ninety names a call may use, those of the scalar types under `ofType`, and
two with no name, `plus` for `a + b` and `neg` for `-a`. Five are spelled apart because Lean keeps
the word: `open_`, `match_`, `meta_`, `at_`, and `beneath` for `below`. -/
inductive Fn
  | upper | lower | copy | pref | super | type | hide | maybe | close | open_ | move | path
  | ofType (t : ScalarType)
  | min | max | above | beneath | re | format | len | empty | key | index | unique | neq | mulof
  | must | nof | when | contains | rest
  | deprecate | meta_ | ident | gen | acyclic | inverse | relate
  | pack | each | apply | filter | outer | match_ | keyed
  | add | sub | mul | div | mod | rem | sum | least | greatest | pick | at_ | range | sort | join
  | esc | usc | encode | decode | rep | split | emit | abnf | parse | nom | translate
  | project | folder | file | content | line | fragment | slot | inject | copyfiles | listitems
  | plus | neg
  deriving DecidableEq

/-- What the language takes from other standards, and from the files a document is read with. -/
structure Host where
  /-- `pattern p s`: the pattern `p` matches somewhere in `s` (ECMA-262 regular expressions under
  the flag `u`, less what "`re` and the pattern language" leaves out). -/
  pattern : String → String → Prop
  /-- `format g s`: `g`, a format's name or an ABNF grammar, reads `s` to its end ("Formats"). -/
  format : String → String → Prop
  /-- `parses g s t`: the grammar `g` reads `s` to its end and builds `t` (RFC 5234 and RFC 7405;
  "Grammars" says what is built). -/
  parses : String → String → Data → Prop
  /-- A string in upper case (Unicode, default case conversion). -/
  upper : String → String
  /-- A string in lower case (Unicode, default case conversion). -/
  lower : String → String
  /-- `shows x s`: `s` is the text of `x` that `+` and `join` read. A float's is that of ECMA-262,
  Number::toString. Any other number's is its exact decimal digits, without the marker `0d`. -/
  shows : Number → String → Prop
  /-- `makes t s e c`: the type `t` reads the text `s` as the value whose canonical text is `c`.
  `e` is the encoding a call of `bytes` names, and is `none` for every other type. Each row gives
  what the type reads and its canonical text; "Scalar types" has a section on each.

  | Type | It reads | Canonical text |
  |---|---|---|
  | `semver` | Semantic Versioning 2.0.0 | as written |
  | `date` | RFC 3339, `full-date` | as written |
  | `time` | RFC 3339, `full-time` | in UTC, the fraction without zeros at its end |
  | `datetime` | RFC 3339, `date-time` | in UTC, the fraction without zeros at its end |
  | `duration` | RFC 3339, `duration` | its months, then its seconds, in the largest units |
  | `uuid` | RFC 9562, section 4 | in lower case |
  | `uri` | RFC 3986, `URI` | normalised by section 6.2.2 |
  | `ipv4` | RFC 2673, section 3.2 | as written |
  | `ipv6` | RFC 4291, section 2.2 | by RFC 5952 |
  | `email` | RFC 5321, `Mailbox` | the domain in lower case, no needless quotes |
  | `bytes` | RFC 4648: base64, or as `e` says | base64 with its padding | -/
  makes : ScalarType → String → Option String → String → Prop
  /-- `le t a b`: in the order of `t`, the value with canonical text `a` is at most the one with
  `b`. Two values may each be at most the other and still differ, as versions that differ in build
  metadata do.

  | Type | The order |
  |---|---|
  | `semver` | precedence, Semantic Versioning 2.0.0, section 11 |
  | `date` | the calendar |
  | `time` | the time of day in UTC |
  | `datetime` | the instant |
  | `duration` | not longer from the start of any month; some pairs have no order |
  | `uuid`, `ipv4`, `ipv6` | the number its bits write |
  | `uri`, `email` | the canonical text, by code point |
  | `bytes` | byte by byte, and a value before any longer one it begins | -/
  le : ScalarType → String → String → Prop
  /-- `bytes s n`: the `bytes` value with canonical text `s` holds `n` bytes (RFC 4648). -/
  bytes : String → Nat → Prop
  /-- The file, if any, a load in the first file names by the second text ("Source loading"). -/
  file : String → String → Option String
  /-- `cited f ds d`: on the arguments `ds`, `f` answers `d`, as the section of the reference on
  `f` says. `Fn.Answers` lists the functions left to it: those that rewrite text ("Text",
  "Encodings") and the components ("The components"). `cited .gen [o] d` is that the options `o` are
  those of a type `d` is of ("Output options: `gen`"). -/
  cited : Fn → List Data → Data → Prop

/-- The data a document can be met with or can generate. -/
inductive Data.WellFormed (H : Host) : Data → Prop
  /-- A number holds a value of its leaf. -/
  | num {x} : x.leaf.Holds x.val → WellFormed H (.num x)
  /-- Every string is well formed. -/
  | str {s} : WellFormed H (.str s)
  /-- So is each boolean. -/
  | bool {b} : WellFormed H (.bool b)
  /-- So is null. -/
  | null : WellFormed H .null
  /-- A map gives each key once, and its members are well formed. -/
  | map {fs} : (fs.map (·.1)).Nodup → (∀ k x, (k, x) ∈ fs → WellFormed H x) → WellFormed H (.map fs)
  /-- The members of a list are well formed. -/
  | list {xs} : (∀ x, x ∈ xs → WellFormed H x) → WellFormed H (.list xs)
  /-- Every address is well formed. -/
  | addr {a} : WellFormed H (.addr a)
  /-- A value of a scalar type holds a canonical text: one its type reads as itself. -/
  | typed {t s} : H.makes t s none s → WellFormed H (.typed t s)

/-- `j` has the size `n`, which `len` constrains. A datum no rule names has no size. -/
inductive Data.Size (H : Host) : Data → Nat → Prop
  /-- A string's size is its count of code points. -/
  | str {s} : Size H (.str s) s.length
  /-- An address has the size of its text. -/
  | addr {a} : Size H (.addr a) a.text.length
  /-- A `bytes` value's size is its count of bytes. -/
  | bytes {s n} : H.bytes s n → Size H (.typed .bytes s) n
  /-- A map's size is its count of members. -/
  | map {fs} : Size H (.map fs) fs.length
  /-- A list's size is its count of items. -/
  | list {xs} : Size H (.list xs) xs.length

end Aontu
