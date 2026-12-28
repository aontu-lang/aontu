import Aontu.Conjunction
import Aontu.Container
import Aontu.Generation
import Aontu.Seal
import Aontu.Mark
import Aontu.Trial
import Aontu.Generator

/-!
# The meaning of a document

The chapters before this one each give rules by which claims follow from claims. Together they are
one judgement, `Means`: a claim holds where the rules derive it, and only there. It is the least one
closed under them, so a term that has to be read before it can be, as `a: $.a` has, has no reading.
A claim is meant to have one answer. That is not proved here.

Reference: docs/reference-language.md, "The value lattice", "Unification rules" and "Generation".
Examples of theirs: `*1 | number` admits `2` and generates `1`, and `{a: 1, b: $.a}` generates
`{a: 1, b: 1}`.

## What each form can read as

A term with no reading is an error, so each form has a rule for every way it can go. *None* is no
alternative, which an arm of a `|` drops; *waits* is the term as written; *as v* is whatever `v`
reads as.

| Form | None | One | Many | Waits |
|---|---|---|---|---|
| literal, kind, `any`, `nil`, map, list | | always | | |
| `a \| b` | every arm none | one arm left | the arms | as an arm |
| `a & b` | a side none, or `open()` beside `close` | | the pairs | as a side |
| `*a` | `a` none | | `a` and its parent type | as `a` |
| name, variable | undeclared, no value | | as its bodies | as its bodies |
| path | names nothing | | as what stands there | into what waits |
| load | | | as the file's value | as the file's value |
| `key` `index` | no level, no position | the value | | |
| `outer`, `_` | | | as the member | as the member |
| `path(v)` | spells no address, or `v` refused | the address, the kind | | `v` waits |
| calls on values, `+`, scalar types | refused | the value, the kind, absence | | an argument waits |
| `min` to `rest`, `gen`, `relate`, `acyclic`, `inverse` | | itself | | |
| `close` `open` `copy` `move` `type` `hide` | `v` none | | as `v` | as `v` |
| `meta` `deprecate` `ident` | `v` none, or no record | | as `v` | as `v` |
| `super` `pref` | `v` none | | as `v` | as `v` |
| `match` | no arm taken, or an argument refused | | as the result | a pattern waits, or data decides |
| `each` `pack` `filter` `emit` | no source, key, table or template taken | the container | | the source waits |
| `apply` `at` | an argument refused, no member | | as the instance, the member | an argument waits |
| `maybe` | `v` refused | absence | as `v` | as `v` |

A generator of an absent argument is absent. `keyed` is read as a `match`. These have no reading,
and the chapter on documents refuses them: `_` with no generator around it, a load with no file, a
call with a wrong number of arguments, and a cycle.

## What an alternative can come to

| What stands there | Value | Nothing | Absent |
|---|---|---|---|
| a literal | itself | a call that waits beside it | |
| a map, a list | its members' values | a required member has none, or a part refuses it | |
| kinds and constraints alone | | always | |
| a term that waits, a recursion nothing has met | | always | |
| what `maybe` makes, alone | | as a default | always, but as a default |

A place comes to what every way to settle comes to, and to nothing where the ways differ. One where
nothing can stand comes to none of the three: it is broken. A member is written, left out where it
is marked, absent, barred by a seal, or optional with no value, and leaves its container with
nothing otherwise.
-/

namespace Aontu

/-- The meaning of a document: the least judgement closed under the rules of every chapter. -/
inductive Means (M : Setting) : Claim → Prop
  /-- Conjunction, disjunction, and what a place admits. -/
  | conjunction {c} : ConjunctionRule M (Means M) c → Means M c
  /-- Maps and lists. -/
  | container {c} : ContainerRule M (Means M) c → Means M c
  /-- Defaults and parent types. -/
  | preference {c} : PreferenceRule M (Means M) c → Means M c
  /-- Names, paths, variables and loads. -/
  | reference {c} : ReferenceRule M (Means M) c → Means M c
  /-- `close` and `open`. -/
  | seal {c} : SealRule M (Means M) c → Means M c
  /-- Marks and annotations. -/
  | mark {c} : MarkRule M (Means M) c → Means M c
  /-- The constraints that try terms. -/
  | trial {c} : TrialRule M (Means M) c → Means M c
  /-- Calls on values. -/
  | call {c} : CallRule M (Means M) c → Means M c
  /-- `match`, `each` and the other generators. -/
  | generator {c} : GeneratorRule M (Means M) c → Means M c
  /-- What a place comes to in the output. -/
  | generation {c} : GenerationRule M (Means M) c → Means M c

/-- The document admits `j`. -/
def Setting.Admits (M : Setting) (j : Data) : Prop := Means M (.judges true [] M.root j)

/-- The document generates `j`. -/
def Setting.Generates (M : Setting) (j : Data) : Prop := Means M (.gives [] M.root (.value j))

end Aontu
