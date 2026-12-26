import Aontu.Arith

/-!
# The values

The terms of the language: one constructor for each construct the
definition holds, each beside the reference's name for it. How a text
is read into a term is the grammar's business; what a term means is
`Admits`.
-/

namespace Aontu

/-- A scalar literal: one number, of any of the four leaves, or one
string, boolean, or null; or a value of a scalar type, which the call
`semver("1.2.3")` makes and which holds its canonical text. -/
inductive Scalar where
  | num (x : Number)
  | str (s : String)
  | bool (b : Bool)
  | null
  | typed (t : ScalarType) (s : String)
  deriving DecidableEq

/-- A scalar as the data it is. -/
def Scalar.data : Scalar → Data
  | .num x => .num x
  | .str s => .str s
  | .bool b => .bool b
  | .null => .null
  | .typed t s => .typed t s

/-- The end of a bound: a number, which bounds numbers by exact value,
a string, which bounds strings in code-point order, or a value of a
scalar type, which bounds that type's values in its order
(`ScalarType.le`). -/
inductive Bound where
  | num (n : Number)
  | str (s : String)
  | typed (t : ScalarType) (s : String)
  deriving DecidableEq

/-- The riders: the calls that put a record on a value and change
nothing it admits or generates. The record is a map of data the
definition carries and reads nothing of (decision 14 of the design
note's §7). A bare `open()` and a bare `close()` are written as riders
over `any` too, the directives the reading applies on their place
(`Val.directed`, decision 44), each reading as `any` wherever nothing
applies it. A seal on a term that is no literal map or list is a rider
as well, since what it seals is known only once the term is read
(`Val.arrived`, ruling 119): the reader writes `sealed true` for the
`close(v)` a document spells, and `sealed false` around each member,
element and template of a sealed map or list that is such a term.
A sealed literal that holds a spread, or holds a literal that does, is
written `sealed true` around the literal too, since a copy lifts what
the `close()` puts on the members the template reaches and leaves the
seals the template holds (ruling 164). -/
inductive Rider where
  | metadata                                -- `meta(v, r)`, an annotation; Lean keeps `meta`
  | deprecate                               -- `deprecate(v, r)`, the record `{}` where none is written
  | ident                                   -- `ident(v, r)`, the identity of an alias's value
  | type                                    -- `type(v)`, a mark: the value is a definition
  | hide                                    -- `hide(v)`, a mark: the value is no part of the output
  | opened                                  -- `open(v)`, every seal in `v` lifted and held open; Lean keeps `open`
  | lifts                                   -- a bare `open()`, every term at its place held open
  | seals                                   -- a bare `close()`, its place sealed once its terms have met
  | sealed (own : Bool)                     -- a seal on a term that arrives: `close(v)` where `own`, else what a sealed container holds
  | move (n : String)                       -- the value `move` makes of the path named `n` (`pathName`)
  | void                                    -- around `nil`, the `nil` a document writes, which forbids (`Val.void`)
  | parent                                  -- around `super(x)` in the `x | super(x)` a lone `*x` is (`Val.parentOf`)
  | failed                                  -- around `super(x)`, a lone `*x` whose `x` admits nothing alone (`Val.failedOf`)
  | acyclic                                 -- `acyclic()`, a graph atom: the relation its key names holds no cycle
  | inverse (k : String)                    -- `inverse(k)`, a graph atom: each edge of its relation is mirrored under `k`
  | gen                                     -- `gen(r)`, the output annotation: `r` says how the value is written
  deriving DecidableEq

/-- A rider's record: the members of a map of data, as both ports take
no other record (`func_arg`). -/
abbrev Record := List (String × Data)

/-- A value, each constructor beside the construct it is. A map has
keys, each required or optional, a spread that holds every member, and
a seal that refuses every member it does not declare; a list has its
positions and a spread. -/
inductive Val where
  | integer                                 -- `integer`
  | float                                   -- `float`
  | biginteger                              -- `biginteger`
  | bigdecimal                              -- `bigdecimal`
  | number                                  -- `number`, every number of the four leaves
  | string                                  -- `string`, every string but `""`
  | anyString                               -- `string & empty()`, every string
  | boolean                                 -- `boolean`
  | mapKind                                 -- `map`, every map
  | listKind                                -- `list`, every list
  | pathKind                                -- `path`, every address
  | typedKind (t : ScalarType)              -- `semver`, every value of a scalar type
  | lit (s : Scalar)                        -- a literal: `3`, `1.5`, `0d5`, `0d1.5`, `"a"`, `true`, `null`, `semver("1.2.3")`
  | min (b : Bound)                         -- `min(b)`
  | max (b : Bound)                         -- `max(b)`
  | above (b : Bound)                       -- `above(b)`
  | beneath (b : Bound)                     -- `below(b)`; Lean keeps `below` for every inductive type's own use
  | neq (vs : List Bound)                   -- `neq(v, …)`, numbers or strings, never both
  | mulof (d : Number)                   -- `mulof(d)`
  | len (c : Val)                           -- `len(c)`
  | unique (k : Option String)              -- `unique()`, or `unique("k")`
  | re (p : String)                         -- `re(p)`, the strings the pattern matches
  | format (g : String)                     -- `format(g)`, the strings the format reads
  | grammar (g : String)                    -- `parse(g)`, the strings the grammar `g` parses whole
  | any                                     -- `any`
  | nil                                     -- `nil`
  | absent                                  -- absence, what `maybe(v)` is where `v` names nothing; `maybe()` in the residual
  | nothing                                 -- what an atom over an argument outside its domain is, `min(true)`: it stands, and admits nothing
  | map (fs : List (String × Bool × Val)) (spread : Option Val) (closed : Bool)
                                            -- `{k: v, k?: v, &: s}`, sealed by `close()`
  | list (items : List Val) (spread : Option Val) (closed : Bool)
                                            -- `[a, b, &: s]`, sealed by `close()`
  | or (arms : List (ℕ × Val))              -- `a | *b | **c`: each arm with its rank, `0` for none
  | pref (r : ℕ) (x : Val)                  -- `*x` alone, which is `x | super(x)`; `**x` has rank 2
  | meet (a b : Val)                        -- `a & b`
  | alias (n : String)                      -- `%n`
  | path (p : List Seg)                     -- `$.a.b`
  | addr (a : Addr)                         -- `path($.a.b)`, the address `a` and every address it opens
  | nof (n : Val) (cs : List Val)           -- `nof(n, c₁, …, cₖ)`, the branches that admit counted by `n`
  | must (c : Val) (msg : String)           -- `must(c, "msg")`, which asks what `nof(1, c)` asks
  | when (c t : Val) (e : Option Val)       -- `when(c, t)` or `when(c, t, e)`: `t` where `c` admits, else `e`, or nothing
  | contains (c n : Val)                    -- `contains(c, n)`, the members `c` admits counted by `n`; `contains(c)` is `n = min(1)`
  | rest (t : Val) (cs : List (Option Val × Option Val × Option Val))  -- `rest(t, c₁, …)`: each member no cover evaluates held to `t`
  | select (s : Val) (arms : List (Val × Val)) (d : Option Val)  -- `match(s, p₁, r₁, …, d?)`, the first `rᵢ` whose `pᵢ` admits the value of `s`, else `d`; Lean keeps `match`
  | filter (s c : Val)                      -- `filter(s, c)`, the members of the value of `s` that `c` admits
  | ride (k : Rider) (v : Val) (r : Record) -- `meta(v, r)`, `deprecate(v, r)`, `ident(v, r)`, `type(v)`, `hide(v)`, a `move`'s value: `v` carrying `r`
  | link (v t : Val)                        -- `relate(t)` met with `v`: `v` carrying a link whose target meets `t`
  | key                                  -- `key(0)`, the key of the member a spread is tried on
  | keyUp (n : ℤ)                           -- `key(n)` as written, the key `n` levels above where it stands; `key()` is `key(1)`
  | hole                                    -- `_`, the placeholder a generator's template binds to its member
  | call (f : Fn) (args : List Val)         -- `add(a, b)`, `-(a)`, …: the value `f` computes from the values of `args`

/-! The language reads `|` and `*` by position, and the reader, not a
rule, carries the reading into the terms: an arm of a disjunction, and
the value of a `*` alone, which is a disjunction too, reads every list
literal beneath it as its own length, a sealed list, and `*x` as an arm
reads as the arm `x` of rank one. So `*1 | 2` is
`or [(1, lit 1), (0, lit 2)]`, and `*[1]` is `pref 1 (list [lit 1] none true)`.
A pattern of `match` and the condition of `filter` read a list literal
so too (ruling 103), since each asks which value it is, as an arm does:
`match(v, [], a, b)` is `select v [(list [] none true, a)] (some b)`. -/

/-! The reader carries one reading more: a meet that writes a bare
`open()` beside a `close` is `nil` (ruling 97, `Val.readSeals` of
`Aontu.Clash`). -/

/-- `nil` as a document writes it: the `nil` a meet makes of a conflict,
inside the rider `void`, so that it admits nothing and meets every term
as itself, as `nil` does, but stands, where a conflict makes the
document an error (ruling 54). An optional member that holds it is
absent, and a required one can't be met. -/
abbrev Val.void : Val := .ride .void .nil []

/-- Whether a term is `nil` as a document writes it (`Val.void`), with
any riders and links around it, as `type(nil)` is. -/
def Val.isVoid : Val → Bool
  | .ride .void .nil _ => true
  | .ride _ v _ => v.isVoid
  | .link v _ => v.isVoid
  | _ => false

/-- A lone preference's parent type, marked. `*x` alone is
`x | super(x)`, and the mark tells that second arm from one a document
writes: it admits what it admitted, and a disjunction that takes the
preference as an arm leaves it out (ruling 89). -/
abbrev Val.parentOf (t : Val) : Val := .ride .parent t []

/-- A lone preference whose own value fails, read as its parent type,
marked: it admits what the preference admits, and the place it stands
is a conflict, as both ports report it. -/
abbrev Val.failedOf (t : Val) : Val := .ride .failed t []

/-- Whether a term is a lone preference's parent type (`Val.parentOf`). -/
def Val.isParent : Val → Bool
  | .ride .parent _ _ => true
  | _ => false

/-- A term with the mark of a parent type read through (`Val.parentOf`). -/
def Val.unparent : Val → Val
  | .ride .parent v _ => v.unparent
  | v => v

/-- A cover of `rest`: its `if`, tried on the whole value, its `keys`,
tried on a member's key, and its `members`, tried on a member, each
written or not. -/
abbrev Cover := Option Val × Option Val × Option Val

/-- The alias declarations of a document: `%T = v` is `env "T" = some v`. -/
abbrev Env := String → Option Val

/-- The declarations of a document that declares no alias. -/
def Env.empty : Env := fun _ => none

/-! ## The size of a term

The number of constructors a term holds, computed: the budget the meet
of two terms never runs past. -/

mutual
def Val.size : Val → ℕ
  | .lit _ | .min _ | .max _ | .above _ | .beneath _ | .neq _ | .mulof _ | .unique _
  | .re _ | .format _ | .alias _ | .path _ => 1
  | .len c => c.size + 1
  | .map fs spread _ => sizeFields fs + sizeSpread spread + 1
  | .list items spread _ => sizeItems items + sizeSpread spread + 1
  | .or arms => sizeArms arms + 1
  | .pref _ x => x.size + 1
  | .meet a b => a.size + b.size + 1
  | .nof n cs => n.size + sizeItems cs + 1
  | .must c _ => c.size + 1
  | .when c t e => c.size + t.size + sizeSpread e + 1
  | .contains c n => c.size + n.size + 1
  | .rest t cs => t.size + sizeCovers cs + 1
  | .select s arms d => s.size + sizePairs arms + sizeSpread d + 1
  | .filter s c => s.size + c.size + 1
  | .ride _ v _ => v.size + 1
  | .link v t => v.size + t.size + 1
  | .call _ args => sizeItems args + 1
  | _ => 1

def sizePairs : List (Val × Val) → ℕ
  | [] => 0
  | (p, r) :: ps => p.size + r.size + sizePairs ps

def sizeCovers : List Cover → ℕ
  | [] => 0
  | (c, k, m) :: cs => sizeSpread c + sizeSpread k + sizeSpread m + sizeCovers cs

def sizeFields : List (String × Bool × Val) → ℕ
  | [] => 0
  | (_, _, v) :: fs => v.size + sizeFields fs

def sizeItems : List Val → ℕ
  | [] => 0
  | v :: vs => v.size + sizeItems vs

def sizeSpread : Option Val → ℕ
  | none => 0
  | some s => s.size

def sizeArms : List (ℕ × Val) → ℕ
  | [] => 0
  | (_, a) :: arms => a.size + sizeArms arms
end

/-! ## The parent type

`super(x)`, the immediate parent type of a value: a scalar's kind, a
kind's parent, a container of its members' parents, and a constraint's
domain. It is what a preference alone widens to: `*x` admits what
`x | super(x)` admits. -/

/-- The four leaves, as kinds are told apart. -/
inductive Leaf where
  | integer
  | float
  | biginteger
  | bigdecimal
  deriving DecidableEq

def Number.leaf : Number → Leaf
  | .integer _ => .integer
  | .float _ => .float
  | .biginteger _ => .biginteger
  | .bigdecimal _ => .bigdecimal

/-- The kind that admits exactly a leaf. -/
def Leaf.kind : Leaf → Val
  | .integer => .integer
  | .float => .float
  | .biginteger => .biginteger
  | .bigdecimal => .bigdecimal

/-- The domain a bound constrains: the numbers, the strings, or a scalar
type's values. -/
def Bound.domain : Bound → Val
  | .num _ => .number
  | .str _ => .string
  | .typed t _ => .typedKind t

/-- A kind: a term that admits scalars by their kind alone. `any` is no
kind here, since `any & x` is `x`, whose parent is `x`'s own. -/
def Val.isKind : Val → Bool
  | .integer | .float | .biginteger | .bigdecimal | .number | .string | .anyString | .boolean
  | .pathKind | .typedKind _ => true
  | .ride _ v _ => v.isKind
  | .link v _ => v.isKind
  | _ => false

/-- One of the four numeric leaves. -/
def Val.isLeaf : Val → Bool
  | .integer | .float | .biginteger | .bigdecimal => true
  | .ride _ v _ => v.isLeaf
  | .link v _ => v.isLeaf
  | _ => false

/-- The mark on what a `close()` around a container adds to a template or
to a member the template reaches. -/
def lentMark : Record := [("\u0000lent", .bool true)]

/-- The mark on a seal a template under a `close()` holds. -/
def ownMark : Record := [("\u0000own", .bool true)]

/-- Whether a rider is a mark of `lentMark`'s kind or `ownMark`'s. -/
def sealMark : Record → Bool
  | [(k, _)] => k == "\u0000lent" || k == "\u0000own"
  | _ => false

mutual
/-- The immediate parent type. A meet that holds a kind has that kind
for its parent, as `integer & min(3)` is a constraint on integers; a
meet of two kinds has the lower kind's parent; any other meet lifts
each side. A reference lifts as itself, a residual the engines keep
symbolic too. A rider is left behind, but the one around a written
`nil` (`Val.void`), whose parent is no value either, the one a `move` makes
(`Rider.move`), so that each arm a moved preference reads as carries
it, and `open(v)`'s, so that the parent stays open where `v` is. -/
def Val.super : Val → Val
  | .integer | .float | .biginteger | .bigdecimal => .number
  | .number | .string | .anyString | .boolean | .mapKind | .listKind | .pathKind | .typedKind _
  | .any | .absent | .nothing => .any
  | .nil => .nil
  | .lit (.num x) => x.leaf.kind
  | .lit (.str s) => if s = "" then .anyString else .string
  | .lit (.bool _) => .boolean
  | .lit .null => .lit .null
  | .lit (.typed t _) => .typedKind t
  | .min b | .max b | .above b | .beneath b => b.domain
  | .neq (v :: _) => v.domain
  | .neq [] => .any
  | .mulof _ => .number
  | .len _ | .unique _ => .any
  | .re _ | .format _ | .grammar _ => .string
  | .map fs spread closed => .map (superFields fs) (superSpread spread) closed
  | .list items spread closed => .list (superItems items) (superSpread spread) closed
  | .or arms => .or (superArms arms)
  | .pref _ x => x.super
  | .meet a b =>
    if a.isKind then (if b.isKind then (if a.isLeaf then a.super else b.super) else a)
    else if b.isKind then b else .meet a.super b.super
  | .alias n => .alias n
  | .path p => .path p
  | .addr _ => .pathKind
  | .nof _ _ | .must _ _ | .when _ _ _ | .contains _ _ | .rest _ _ | .select _ _ _ | .filter _ _
  | .call _ _ => .any
  | .ride (.move n) v r => .ride (.move n) v.super r
  | .ride .opened v r => .ride .opened v.super r
  | .ride .void v r => .ride .void v.super r
  | .ride .metadata v r => if sealMark r then .ride .metadata v.super r else v.super
  | .ride _ v _ => v.super
  | .link v _ => v.super
  | .key | .keyUp _ => .anyString
  | .hole => .any

def superFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.super) :: superFields fs

def superItems : List Val → List Val
  | [] => []
  | v :: vs => v.super :: superItems vs

def superSpread : Option Val → Option Val
  | none => none
  | some s => some s.super

def superArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.super) :: superArms arms
end

/-! ## The marks

`type()` and `hide()` are the riders that mark a value (decision 10 of
the design note's §7). A mark rides every meet, as the riders do, so a
term carries one where one rides it at its own position, through `&`
and the other riders. -/

/-- Whether a term carries the mark `m` at its own position. A
disjunction of one arm, its others dead, carries the arm's. -/
def Val.hasMark (m : Rider) : Val → Bool
  | .ride k v _ => decide (k = m) || v.hasMark m
  | .link v _ => v.hasMark m
  | .meet a b => a.hasMark m || b.hasMark m
  | .or [(_, a)] => a.hasMark m
  | _ => false

/-- Whether a term carries a mark, `type()` or `hide()`, at its own position. -/
def Val.marked (v : Val) : Bool := v.hasMark .type || v.hasMark .hide

/-- A term with the marks written around it dropped, the ones
`Val.hasMark` reads: through the riders, a link, `&` and a disjunction of
one arm. A spread's template meets each member so (ruling 39 of the
design note's §7), as a mark belongs to the field it is written at. -/
def Val.dropMarks : Val → Val
  | .ride .type v _ => v.dropMarks
  | .ride .hide v _ => v.dropMarks
  | .ride k v r => .ride k v.dropMarks r
  | .link v t => .link v.dropMarks t
  | .meet a b => .meet a.dropMarks b.dropMarks
  | .or [(r, a)] => .or [(r, a.dropMarks)]
  | v => v

/-- Whether a term is absence, through the riders it carries. -/
def Val.isAbsent : Val → Bool
  | .absent => true
  | .ride _ v _ => v.isAbsent
  | .link v _ => v.isAbsent
  | _ => false

/-- Whether a term is a call or a `key(n)` at its own position, through
`&` and the riders: a value the reading has not made, which a literal
meets as a pair rather than by the checker. -/
def Val.callAt : Val → Bool
  | .call _ _ | .keyUp _ => true
  | .meet a b => a.callAt || b.callAt
  | .ride _ v _ => v.callAt
  | .link v _ => v.callAt
  | _ => false

/-! ## The key a spread is tried under

A spread holds every member of its container, and `key` in it reads the
key of the member it is tried on (decision 13 of the design note's §7):
a map's member's key, or a list's element's position, as a string. A
`key` stands at its spread's own position through `&`, the riders and
the scrutinee of a `match`, which is where the importer writes it, and
beneath any other form stands at none. -/

/-- A spread's term as it is tried on the member under the key `k`:
each `key` at the spread's own position read as the string `k`. -/
def Val.atKey (k : String) : Val → Val
  | .key => .lit (.str k)
  | .meet a b => .meet (a.atKey k) (b.atKey k)
  | .select s arms d => .select (s.atKey k) arms d
  | .ride t v r => .ride t (v.atKey k) r
  | .link v t => .link (v.atKey k) t
  | v => v

/-- A term read under a key, where one is given. -/
def Val.atKeyO : Option String → Val → Val
  | none, v => v
  | some k, v => v.atKey k

/-- Whether a term holds a `key` at its own position, one `atKey` reads. -/
def Val.keyed : Val → Bool
  | .key => true
  | .meet a b => a.keyed || b.keyed
  | .select s _ _ => s.keyed
  | .ride _ v _ => v.keyed
  | .link v _ => v.keyed
  | _ => false

/-- A kind holds no `key`. -/
theorem Val.keyed_of_isKind {v : Val} (h : v.isKind = true) : v.keyed = false := by
  cases v <;> simp_all [Val.isKind, Val.keyed]
  all_goals (rename_i v _; exact Val.keyed_of_isKind h)

/-- No parent type holds a `key`: the parent of `key` is every string, so a
spread's parent reads the same under any key. -/
theorem Val.keyed_super : ∀ v : Val, v.super.keyed = false
  | .meet a b => by
    simp only [Val.super]
    split
    · split
      · split
        · exact Val.keyed_super a
        · exact Val.keyed_super b
      · exact Val.keyed_of_isKind ‹_›
    · split
      · exact Val.keyed_of_isKind ‹_›
      · simp only [Val.keyed, Val.keyed_super a, Val.keyed_super b, Bool.or_self]
  | .ride (.move _) v _ => by simp only [Val.super, Val.keyed]; exact Val.keyed_super v
  | .ride .opened v _ => by simp only [Val.super, Val.keyed]; exact Val.keyed_super v
  | .ride .void v _ => by simp only [Val.super, Val.keyed]; exact Val.keyed_super v
  | .ride .metadata v _ => by simp only [Val.super]; split <;> exact Val.keyed_super v
  | .ride .deprecate v _ | .ride .ident v _ | .ride .type v _ | .ride .hide v _
  | .ride .lifts v _ | .ride .seals v _ | .ride (.sealed _) v _ | .ride .parent v _ | .ride .failed v _
  | .ride .acyclic v _ | .ride (.inverse _) v _ | .ride .gen v _ => by
    simp only [Val.super]; exact Val.keyed_super v
  | .link v _ => by simp only [Val.super]; exact Val.keyed_super v
  | .pref _ x => by simp only [Val.super]; exact Val.keyed_super x
  | .lit (.num x) => by simp only [Val.super]; cases x.leaf <;> rfl
  | .lit (.str s) => by simp only [Val.super]; split <;> rfl
  | .min b | .max b | .above b | .beneath b | .neq (b :: _) => by
    simp only [Val.super]; cases b <;> rfl
  | .integer | .float | .biginteger | .bigdecimal | .number | .string | .anyString | .boolean
  | .mapKind | .listKind | .pathKind | .typedKind _ | .lit (.bool _) | .lit .null | .lit (.typed _ _)
  | .neq [] | .mulof _
  | .len _ | .unique _ | .re _ | .format _ | .grammar _ | .any | .nil | .absent | .nothing | .map _ _ _ | .list _ _ _
  | .or _ | .alias _ | .path _ | .addr _ | .nof _ _ | .must _ _ | .when _ _ _ | .contains _ _ | .rest _ _
  | .select _ _ _ | .filter _ _ | .key | .keyUp _ | .call _ _ | .hole => rfl

/-- A term with no `key` at its own position is its own reading under
any key. -/
theorem Val.atKey_of_keyed (k : String) {v : Val} (h : v.keyed = false) : v.atKey k = v := by
  induction v using Val.atKey.induct with
  | case1 => exact nomatch h
  | case2 a b iha ihb =>
    simp only [Val.keyed, Bool.or_eq_false_iff] at h
    simp only [Val.atKey, iha h.1, ihb h.2]
  | case3 s arms d ih =>
    simp only [Val.keyed] at h
    simp only [Val.atKey, ih h]
  | case4 t v r ih =>
    simp only [Val.keyed] at h
    simp only [Val.atKey, ih h]
  | case5 v t ih =>
    simp only [Val.keyed] at h
    simp only [Val.atKey, ih h]
  | case6 v h1 h2 h3 h4 h5 => exact Val.atKey.eq_6 k v h1 h2 h3 h4 h5

/-! ## The key a term reads where it stands

`key(n)` reads the key `n` levels above the position it stands at: `0`
its own key, `key()` its parent's, and `""` above the top or below the
bottom. A position is the steps from the top of the document, each a
map's key or a list's index, where the document writes it. The member a
spread holds is a step no position names until the spread is tried on
it, which is where `Val.atKey` reads a `key` standing at the spread's
own position. -/

/-- A step of a position: a key or an index the document writes, or the
member a spread holds. -/
inductive Step where
  | seg (s : Seg)
  | spread
  deriving DecidableEq

/-- A step's text, as `key()` answers it: a key, or an index in decimal,
and a variable, a climb or the step into a node as written, which no
position holds, and a name's own place as `%` and the name. -/
def Seg.text : Seg → String
  | .key k => k
  | .idx i => toString i
  | .var n => "$" ++ n
  | .up n => String.mk (List.replicate n '.')
  | .node => ""
  | .own n => "%" ++ n
  | .lands n => "^" ++ toString n
  | .global => "$"

/-- `key(n)` read at the position `pos`, outermost step first: the text of
the step `n` levels up, `""` where there is none, and, where that step is
the member a spread holds, the `key` the spread reads at its own position,
or `key(n)` still beneath it. -/
def keyUpAt (pos : List Step) (n : ℤ) : Val :=
  if n < 0 then .lit (.str "") else
  match pos.reverse[n.toNat]? with
  | some (.seg s) => .lit (.str s.text)
  | some .spread => if n = 0 then .key else .keyUp n
  | none => .lit (.str "")

/-- `keyed(p, t)` and `keyed(p, t, e)` as the reader carries them into
the terms: the selection on `key(0)` whose one arm holds a key `p` admits
to `t`, and whose default is `e`, `any` where none is written. It is a
spelling of that selection and adds no form. -/
def Val.keyedCall (p t : Val) (e : Option Val := none) : Val :=
  .select (.keyUp 0) [(p, t)] (some (e.getD .any))

/-- `key(n)` read in a declaration's body at `pos`, the steps from the
body's own top down, outermost first: the text of a step inside the
body and `""` below none, as `keyUpAt` reads them, and `key(n)` as
written, which only a use places, where it reaches the body's top or
above (ruling 88). -/
def keyUpIn (pos : List Step) (n : ℤ) : Val :=
  if n < 0 then .lit (.str "") else
  match pos.reverse[n.toNat]? with
  | some (.seg s) => .lit (.str s.text)
  | some .spread => if n = 0 then .key else .keyUp n
  | none => .keyUp n

/-- The level `index` or `outer` names, as written: an integer or a big
integer of no sign, and 1 where none is written; none for any other
argument, a reference or a call among them, read before any reading. -/
def levelOf : List Val → Option ℕ
  | [] => some 1
  | [.lit (.num (.integer x))] => if 0 ≤ x.value then some x.value.toNat else none
  | [.lit (.num (.biginteger x))] => if 0 ≤ x.value then some x.value.toNat else none
  | _ => none

/-- A position as the integer `index` answers. -/
def indexLit (i : ℕ) : Val :=
  if h : IntegerLeaf (i : ℤ) then .lit (.num (.integer ⟨i, h⟩)) else .nothing

/-- `index(up)` read at the position `pos`, as `keyUpAt` reads `key(up)`
(ruling 90): the index of the step `up` levels up where that step is a
position in a list, `nil` where it is a map's key, where there is none
and where the level isn't written as one, and `index(up)` still beneath
a spread's member. -/
def indexAt (pos : List Step) (args : List Val) : Val :=
  match levelOf args with
  | none => .nil
  | some n =>
    match pos.reverse[n]? with
    | some (.seg (.idx i)) => indexLit i
    | some .spread => .call .index args
    | _ => .nil

/-- `index(up)` read in a declaration's body, as `keyUpIn` reads
`key(up)`: as `indexAt` reads it where the step is inside the body, and
as written where it reaches the body's top or above. -/
def indexIn (pos : List Step) (args : List Val) : Val :=
  match levelOf args with
  | none => .nil
  | some n =>
    match pos.reverse[n]? with
    | some (.seg (.idx i)) => indexLit i
    | some .spread | none => .call .index args
    | _ => .nil

/-- The members the generators around a template work on, nearest
first, as a reading carries them in the member it binds (`Val.bindIn`). -/
def Val.outers : Option Val → List Val
  | some (.call .outer ms) => ms
  | some v => [v]
  | none => []

/-- The member `m` bound inside the generators `b` carries, so that `_`
reads `m` and `outer(n)` the member `n` levels out (ruling 91). -/
def Val.bindIn (b : Option Val) (m : Val) : Val := .call .outer (m :: Val.outers b)

/-- The member a binding holds, nearest first. -/
def Val.bound : Val → Val
  | .call .outer (m :: _) => m
  | v => v

/-- A position one step down, where there is one. -/
def stepped (here : Option (List Step)) (s : Step) : Option (List Step) := here.map (· ++ [s])

/-! ## Helpers that rewrite each value

A traversal over `Val` keeps a helper for each list it recurses through,
so that its recursion stays structural. A helper that rewrites each
value by one function `f` is `List.map` in effect, and these lemmas say
what its members are once, from the helper's two equations. -/

section
variable {f : Val → Val}

theorem mem_mapItems {g : List Val → List Val} (h0 : g [] = [])
    (h1 : ∀ v vs, g (v :: vs) = f v :: g vs) {w : Val} :
    ∀ {vs : List Val}, w ∈ g vs ↔ ∃ v, v ∈ vs ∧ w = f v
  | [] => by rw [h0]; exact ⟨nofun, fun ⟨_, h, _⟩ => nomatch h⟩
  | v :: vs => by
    rw [h1, List.mem_cons, mem_mapItems h0 h1]
    exact ⟨fun | .inl h => ⟨v, List.mem_cons_self, h⟩
               | .inr ⟨u, hu, h⟩ => ⟨u, List.mem_cons_of_mem _ hu, h⟩,
      fun ⟨u, hu, h⟩ => (List.mem_cons.mp hu).elim (fun e => .inl (e ▸ h)) fun hu => .inr ⟨u, hu, h⟩⟩

theorem mem_mapFields {g : List (String × Bool × Val) → List (String × Bool × Val)} (h0 : g [] = [])
    (h1 : ∀ k o v fs, g ((k, o, v) :: fs) = (k, o, f v) :: g fs) {k : String} {o : Bool} {w : Val} :
    ∀ {fs : List (String × Bool × Val)}, (k, o, w) ∈ g fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = f v
  | [] => by rw [h0]; exact ⟨nofun, fun ⟨_, h, _⟩ => nomatch h⟩
  | (k', o', v') :: fs => by
    rw [h1, List.mem_cons, mem_mapFields h0 h1]
    constructor
    · rintro (h | ⟨u, hu, rfl⟩)
      · cases h; exact ⟨v', List.mem_cons_self, rfl⟩
      · exact ⟨u, List.mem_cons_of_mem _ hu, rfl⟩
    · rintro ⟨u, hu, rfl⟩
      rcases List.mem_cons.mp hu with h | hu
      · cases h; exact .inl rfl
      · exact .inr ⟨u, hu, rfl⟩

theorem mem_mapArms {g : List (ℕ × Val) → List (ℕ × Val)} (h0 : g [] = [])
    (h1 : ∀ r a arms, g ((r, a) :: arms) = (r, f a) :: g arms) {r : ℕ} {b : Val} :
    ∀ {arms : List (ℕ × Val)}, (r, b) ∈ g arms ↔ ∃ a, (r, a) ∈ arms ∧ b = f a
  | [] => by rw [h0]; exact ⟨nofun, fun ⟨_, h, _⟩ => nomatch h⟩
  | (r', a') :: arms => by
    rw [h1, List.mem_cons, mem_mapArms h0 h1]
    constructor
    · rintro (h | ⟨u, hu, rfl⟩)
      · cases h; exact ⟨a', List.mem_cons_self, rfl⟩
      · exact ⟨u, List.mem_cons_of_mem _ hu, rfl⟩
    · rintro ⟨u, hu, rfl⟩
      rcases List.mem_cons.mp hu with h | hu
      · cases h; exact .inl rfl
      · exact .inr ⟨u, hu, rfl⟩

theorem mem_mapPairs {g : List (Val × Val) → List (Val × Val)} (h0 : g [] = [])
    (h1 : ∀ p r ps, g ((p, r) :: ps) = (f p, f r) :: g ps) {p r : Val} :
    ∀ {ps : List (Val × Val)}, (p, r) ∈ g ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = f p₀ ∧ r = f r₀
  | [] => by rw [h0]; exact ⟨nofun, fun ⟨_, _, h, _⟩ => nomatch h⟩
  | (p', r') :: ps => by
    rw [h1, List.mem_cons, mem_mapPairs h0 h1]
    constructor
    · rintro (h | ⟨p₀, r₀, hm, rfl, rfl⟩)
      · cases h; exact ⟨p', r', List.mem_cons_self, rfl, rfl⟩
      · exact ⟨p₀, r₀, List.mem_cons_of_mem _ hm, rfl, rfl⟩
    · rintro ⟨p₀, r₀, hm, rfl, rfl⟩
      rcases List.mem_cons.mp hm with h | hm
      · cases h; exact .inl rfl
      · exact .inr ⟨p₀, r₀, hm, rfl, rfl⟩

theorem mapSpread_eq {g : Option Val → Option Val} (h0 : g none = none)
    (h1 : ∀ s, g (some s) = some (f s)) {spread : Option Val} {t : Val} :
    g spread = some t ↔ ∃ s, spread = some s ∧ t = f s := by
  cases spread with
  | none => rw [h0]; exact ⟨nofun, fun ⟨_, h, _⟩ => nomatch h⟩
  | some s => rw [h1]; exact ⟨fun h => ⟨s, rfl, (Option.some.inj h).symm⟩, fun ⟨_, h, e⟩ => by cases h; rw [e]⟩

end

end Aontu
