import Aontu.Host

/-!
# The abstract syntax

The terms a document is made of. How a text is read as a term is the grammar's business; the last
section says what the reading settles that the rules rely on.

Reference: docs/reference-language.md, "Lexical structure", "Scalar kinds (types)", "Maps",
"Lists", "Disjunction `|`", "References and paths", "Variables `$name`", "Aliases `%`",
"Functions" and "Source loading"; docs/reference-functions.md, "The call surface". Examples of
theirs, as terms:

- `*1 | number` is `.or [(1, .lit (.num ⟨.integer, 1⟩)), (0, .kind .number)]`.
- `.x.a` is `.path ⟨.up 1, [.text "x", .text "a"]⟩`, and `$$.a` is `.path ⟨.global, [.text "a"]⟩`.
- `keyed(re("^env_"), string)` is the call `.call .keyed`, of two arguments, which `Fn.Count` allows;
  it does not allow `mul` one.
-/

namespace Aontu

/-! ## Kinds and paths -/

/-- The kinds, each the word that names it but two. A scalar type's kind is `typed`, as `semver` is
`typed .semver`. `anyString` is `string & empty()`, every string, where `string` holds every string
but `""` ("The empty string"). -/
inductive Kind
  | leaf (l : Leaf)
  | number
  | string
  | anyString
  | boolean
  | path
  | map
  | list
  | typed (t : ScalarType)
  | constraint

/-- Where a path starts: `$`, the root of the file that writes it; `$$`, the root of the entry
document; or as many places up as it has leading dots, so that `.a` is beside the path. -/
inductive Start
  | file
  | global
  | up (dots : Nat)

/-- A step of a path: a key, or `$n`, the text a variable holds. A list reads a key as a position,
from zero, in decimal. -/
inductive Step
  | text (s : String)
  | var (n : String)

/-- A path as written: `$.a.b`, `$$.a.b`, `.a.b`. -/
structure Path where
  start : Start
  steps : List Step

/-- A place in the output: the keys that lead to it from the root of the entry document, a list's
positions among them. -/
abbrev Place := List String

/-! ## Terms -/

/-- The terms. -/
inductive Val where
  /-- A literal: a scalar. A datum met with a term stands as a literal too, so this holds any
  datum: what a file of another format holds, a variable's value, the address a path captures. -/
  | lit (d : Data)
  /-- A kind: `integer`, `string`, `map`. -/
  | kind (k : Kind)
  /-- `any`, which every value meets. -/
  | any
  /-- `nil` as a document writes it, which no value meets. -/
  | nil
  /-- `{k: v, k?: v, &: s}`: the fields, each with whether it is optional, and the spread. -/
  | map (fields : List (String × Bool × Val)) (spread : Option Val)
  /-- `[a, b, &: s]`: the items and the spread. A `whole` list with no spread is its own length. -/
  | list (items : List Val) (spread : Option Val) (whole : Bool)
  /-- `a | *b | **c`: the arms, each with its rank, `0` for an arm that is no default. -/
  | or (arms : List (Nat × Val))
  /-- `*a` where it is no arm of a `|`, and its rank: `1` for `*`, `2` for `**`. -/
  | pref (rank : Nat) (v : Val)
  /-- `a & b`. -/
  | meet (a b : Val)
  /-- `%n`, a name the file declares or takes. -/
  | name (n : String)
  /-- `$n`, a variable the calling program supplies. -/
  | var (n : String)
  /-- A reference to what stands at a path. -/
  | path (p : Path)
  /-- `@"file"`, with the text as written, which `Host.file` reads. -/
  | load (file : String)
  /-- `f(a, …)`: a function on its arguments as written. -/
  | call (f : Fn) (args : List Val)

/-- `Operand v a`: `a` is one of the terms that the written meet `v` holds together. A meet in
parentheses among them gives its own. -/
inductive Val.Operand : Val → Val → Prop
  /-- A term is an operand of itself. -/
  | here {v} : Operand v v
  /-- What is met on the left is an operand. -/
  | left {a b v} : Operand a v → Operand (.meet a b) v
  /-- So is what is met on the right. -/
  | right {a b v} : Operand b v → Operand (.meet a b) v

/-- One written meet holds a bare `open()` and a `close`, with an argument or without. -/
def Val.SealClash (v : Val) : Prop :=
  v.Operand (.call .open_ []) ∧ ∃ as, v.Operand (.call .close as)

/-! ## Files and documents -/

/-- A file: its declarations, and the value it lands where it is loaded. No declaration is part of
that value, and a name belongs to the file that declares it. -/
structure File where
  /-- `%n = v`, wherever in the file it stands. A name declared twice is listed twice, and its
  bodies meet. -/
  decls : List (String × Val) := []
  /-- The names `export({ %a, %b })` publishes. -/
  exports : List String := []
  /-- The names taken from other files, each beside its file as `Doc.files` names it:
  `{ %a: %b } = @"f"` takes the `b` that file publishes as `a`, the pair `("a", "b")`, and
  `{%} = @"f"`, which is `none`, takes every name it publishes. -/
  takes : List (String × Option (String × String)) := []
  /-- The value. -/
  body : Val

/-- A document: the files it is read from, the one it starts at, and its variables. -/
structure Doc where
  /-- The files there are, by name. One of another format is a file whose body is a literal. -/
  files : String → Option File
  /-- The name of the entry document. -/
  entry : String
  /-- The variables the calling program supplies. -/
  vars : String → Option Data

/-! ## Argument counts -/

/-- `f` takes `n` arguments ("The call surface"). A call with any other number is refused. -/
def Fn.Count (f : Fn) (n : Nat) : Prop :=
  match f with
  | .acyclic | .empty => n = 0
  | .ofType .bytes | .project => n ≤ 2
  | .ofType _ | .close | .open_ | .path | .key | .index | .outer | .unique | .relate => n ≤ 1
  | .deprecate | .contains | .join | .esc | .usc | .parse | .folder | .file | .fragment | .slot
  | .inject | .listitems => 1 ≤ n ∧ n ≤ 2
  | .upper | .lower | .sort | .nom => 1 ≤ n ∧ n ≤ 3
  | .plus | .add | .sub | .mul | .div | .mod | .rem | .must | .ident | .each | .apply | .filter
  | .pick | .encode | .decode | .split | .emit => n = 2
  | .when | .keyed | .pack | .translate => 2 ≤ n ∧ n ≤ 3
  | .rep => n = 3
  | .neq | .rest => 1 ≤ n
  | .nof | .meta_ | .at_ => 2 ≤ n
  | .match_ => 3 ≤ n
  | _ => n = 1

/-!
## What the reading settles

A term is what a text says once these are settled. No rule restates them.

- **Arms.** `|` and `*` are read by position. `*x` as an arm of a `|` is the arm `x` with a rank,
  and anywhere else it is `pref`: `*1 | 2` is `.or [(1, 1), (0, 2)]`, and `*1` is `.pref 1 1`.
- **Whole lists.** A list written at any depth in an arm of a `|`, in the value of a `*`, in a
  pattern of `match`, or in the condition of `filter` is `whole`, since each asks which value it is:
  `[]` there is the empty list alone. Every other list written is open. The rules see to a list that
  a name or a path brings there.
- **The empty string.** A conjunction that writes `string` and `empty()` among its terms, in any
  order and with no parenthesis between them, reads the two as `anyString`.
- **Keys.** A key a map writes twice is one field, whose value is the meet of the two; it is
  optional where both are. Several spreads are one spread, their meet. `a: b: 1` is
  `a: { b: 1 }`, and `[a: 1]` is `[{ a: 1 }]`.
- **Operators.** `a + b` is the call `plus` and `-a` the call `neg`. A leading `+` is dropped.
- **Placeholders.** `_` is `outer(0)`. `keyed(p, t, e)` means `match(key(0), p, t, e)`, with `any`
  for an `e` left out. `at(d, a, b)` is `at(at(d, a), b)`.
- **Nodes.** A path of one dot in the body of an `emit` template, outside any template within that
  body, reads the node: `.pin` is `at(_, "pin")`.
- **Names.** `%n: v` is the field `n: v` and the declaration of `v` as `n`. `%n = v` before a value
  leaves the value where it stands. `{ %a %b }` as a value is `{ a: %a, b: %b }`.
- **Loads.** A load with no key meets the map that holds it. The file a destructure takes names
  from is loaded where the destructure stands: `k: { %a } = @"f"` is `k: @"f"`, and a member of
  `takes`.
-/

end Aontu
