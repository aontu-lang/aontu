import Aontu.Syntax

/-!
# The atoms

The constraints that ask something of one datum by itself. An atom holds of a datum or it does not,
and a datum it does not hold of is refused. The constraints that try a term on a datum, such as
`must` and `len`, are no atoms, and nor are the checks of links.

Reference: docs/reference-language.md, "Scalar kinds (types)" with "The empty string" and "The type
of constraints", "First-class paths", "Scalar types", "Grammars", and of "The constraint algebra"
"Vocabulary", "Bounds and the number tower", "`re` and the pattern language", "`unique` semantics",
"Cross-field bounds and residuation" and "Formats". Examples of theirs, read by `Atom.Holds`:

- `min(0) & 0d5` is `0d5`, for a bound compares values and not leaves. `neq(1)` admits `1.0`, for
  the two are numbers, and are not the same number.
- `mulof(0.1) & 0.3` is `0.3`: the numbers they show are `0.1` and `0.3`, three times the first.
-/

namespace Aontu

/-- The atoms, each named for the call that writes it. `kind` is a kind, `is` a literal or the
address `path(p)` captures, `beneath` is `below`, and `grammar` is `parse` with no text to parse. -/
inductive Atom
  | kind (k : Kind) | is (d : Data)
  | min (b : Data) | max (b : Data) | above (b : Data) | beneath (b : Data)
  | neq (bs : List Data) | mulof (d : Number)
  | re (p : String) | format (g : String) | grammar (g : String)
  | empty | unique (k : Option String)

/-- The text a string constraint reads. No value of a scalar type has one. -/
inductive Data.Spells : Data → String → Prop
  /-- A string is its own text. -/
  | str {s} : Spells (.str s) s
  /-- An address is read by its spelling. -/
  | addr {a} : Spells (.addr a) a.text

/-- `a` and `b` are in one domain, so that a bound or an exclusion written with one can hold of the
other. A boolean, null, a map and a list are in none. -/
inductive Data.Comparable : Data → Data → Prop
  /-- All numbers are in one domain, whatever their leaves. -/
  | num {x y} : Comparable (.num x) (.num y)
  /-- So are all strings and addresses. -/
  | text {a b s t} : a.Spells s → b.Spells t → Comparable a b
  /-- Each scalar type is a domain of its own. -/
  | typed {t a b} : Comparable (.typed t a) (.typed t b)

/-- `a` is at most `b` in the order of their domain. -/
inductive AtMost (H : Host) : Data → Data → Prop
  /-- Numbers are ordered by value, exactly, whatever their leaves. -/
  | num {x y} : x.val ≤ y.val → AtMost H (.num x) (.num y)
  /-- Texts are ordered by code point. -/
  | text {a b s t} : a.Spells s → b.Spells t → s ≤ t → AtMost H a b
  /-- The values of a scalar type are in that type's own order. -/
  | typed {t a b} : H.le t a b → AtMost H (.typed t a) (.typed t b)

/-- What `unique` compares of a member: with no key the member itself, and with one the value the
member holds there. Only a map holds one. -/
def Data.Compared : Option String → Data → Data → Prop
  | none, x, u   => u = x
  | some k, x, u => ∃ fs, x = .map fs ∧ (k, u) ∈ fs

/-- The data of each kind. `string` holds every string but `""`, and `string & empty()` holds that
one too. `constraint` is the kind of constraints, and no datum is one. -/
def Kind.Holds : Kind → Data → Prop
  | .leaf l, j     => ∃ x, j = .num x ∧ x.leaf = l
  | .number, j     => ∃ x, j = .num x
  | .string, j     => ∃ s, j = .str s ∧ s ≠ ""
  | .anyString, j  => ∃ s, j = .str s
  | .boolean, j    => ∃ b, j = .bool b
  | .path, j       => ∃ a, j = .addr a
  | .map, j        => ∃ fs, j = .map fs
  | .list, j       => ∃ xs, j = .list xs
  | .typed t, j    => ∃ s, j = .typed t s
  | .constraint, _ => False

/-- The data each atom holds of.

- An address holds of each address it opens, and any other literal of the datum it writes.
- `min` and `max` hold at their end, and `above` and `below` do not. None holds outside its domain.
- `neq` holds of what is in the domain of each value it lists and is the same as none of them. A
  number and a string listed together leave it nothing.
- `mulof` holds of the whole multiples of a positive number, both read by the decimals they show.
- `re` and `format` hold of a text the pattern matches or the grammar reads, and `parse(g)` of a
  string the grammar reads, but never of `""`.
- `empty` holds of every string. `unique` holds of a map or a list whose members all differ, and
  `unique(k)` of one whose members are maps that each hold something at `k`, all different. -/
def Atom.Holds (H : Host) : Atom → Data → Prop
  | .kind k, j      => k.Holds j
  | .is (.addr a), j => ∃ b, j = .addr b ∧ a.Opens b
  | .is d, j        => d.Same j
  | .min b, j       => AtMost H b j
  | .max b, j       => AtMost H j b
  | .above b, j     => AtMost H b j ∧ ¬ AtMost H j b
  | .beneath b, j   => AtMost H j b ∧ ¬ AtMost H b j
  | .neq bs, j      => ∀ b, b ∈ bs → b.Comparable j ∧ ¬ b.Same j
  | .mulof d, j     => ∃ x p q, j = .num x ∧ d.Shows p ∧ x.Shows q ∧ 0 < p ∧ ∃ n : Int, q = n * p
  | .re p, j        => ∃ s, j.Spells s ∧ H.pattern p s
  | .format g, j    => ∃ s, j.Spells s ∧ H.format g s
  | .grammar g, j   => ∃ s t, j = .str s ∧ s ≠ "" ∧ H.parses g s t
  | .empty, j       => ∃ s, j = .str s
  | .unique k, j    => (Kind.map.Holds j ∨ Kind.list.Holds j) ∧
      (∀ a x, j.Member a x → ∃ u, Data.Compared k x u) ∧
      ∀ a b x y u v, a ≠ b → j.Member a x → j.Member b y →
        Data.Compared k x u → Data.Compared k y v → ¬ u.Same v

/-- `Written f ds a`: the call of `f` on the values `ds` is the atom `a`. A bound of a value that is
in no domain is an atom that holds of nothing. -/
inductive Atom.Written : Fn → List Data → Atom → Prop
  /-- `min(b)`, `max(b)`, `above(b)` and `below(b)`. -/
  | bound {f a b} : (f, a) ∈ [(.min, .min b), (.max, .max b), (.above, .above b),
      (.beneath, .beneath b)] → Written f [b] a
  /-- `neq(b, …)` lists its arguments. -/
  | neq {bs} : bs ≠ [] → (∀ xs, bs ≠ [.list xs]) → Written .neq bs (.neq bs)
  /-- `neq([b, …])`, of one list that is not empty, lists the items of the list. -/
  | neqList {bs} : bs ≠ [] → Written .neq [.list bs] (.neq bs)
  /-- `mulof(d)`, of a number. -/
  | mulof {d} : Written .mulof [.num d] (.mulof d)
  /-- `re(p)`, of a string. -/
  | re {p} : Written .re [.str p] (.re p)
  /-- `format(g)`, of a string: a grammar or the name of a format. -/
  | format {g} : Written .format [.str g] (.format g)
  /-- `parse(g)`, of a string. With a second argument it answers a value. -/
  | grammar {g} : Written .parse [.str g] (.grammar g)
  /-- `empty()`. -/
  | empty : Written .empty [] .empty
  /-- `unique()` compares the members, and `unique(k)` what they hold at `k`. -/
  | unique {k : Option String} : Written .unique (k.toList.map .str) (.unique k)

end Aontu
