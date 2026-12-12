import Aontu.Syntax

/-!
# The oracle's printer

Values and data as text, in the spelling of the published
grammar `grammar/aontu.abnf`, every key quoted as canon writes it. It
is no part of the definition, which says nothing about text: that an
engine reads this text as this value is a claim about its reader, which
the rows test and no theorem makes. It prints the forms the oracle
writes, data as well as terms in aontu's own syntax, and answers `none`
for a term the spelling cannot carry, such as absence or a sealed
container with an open one beneath it.
-/

namespace Aontu

/-- `s` as a JSON string: `"`, `\` and the control characters escaped. -/
def quote (s : String) : String :=
  "\"" ++ String.join (s.toList.map esc) ++ "\""
where
  esc (c : Char) : String :=
    if c = '"' then "\\\""
    else if c = '\\' then "\\\\"
    else if c.toNat < 0x20 then
      let ds := Nat.toDigits 16 c.toNat
      "\\u" ++ String.mk (List.replicate (4 - ds.length) '0' ++ ds)
    else c.toString

/-- A big decimal's digits, its point placed by its scale: `0.5`, `1.25`. -/
def BigDecimal.digits (x : BigDecimal) : String :=
  if x.scale ≤ 0 then toString (x.coef.natAbs * 10 ^ (-x.scale).toNat)
  else
    let s := x.scale.toNat
    let digits := toString x.coef.natAbs
    let padded := String.mk (List.replicate (s + 1 - digits.length) '0') ++ digits
    let cut := padded.length - s
    padded.take cut ++ "." ++ padded.drop cut

/-- A float's text: the decimal it shows, with a point so that it reads
back as a float: `1.0`, `1.5`, `100.0`. -/
def Float.src (x : Float) : String :=
  let (c, k) := x.shortest
  let digits := toString c.natAbs
  let sign := if c < 0 then "-" else ""
  if 0 ≤ k then sign ++ digits ++ String.mk (List.replicate k.toNat '0') ++ ".0"
  else
    let s := (-k).toNat
    let padded := String.mk (List.replicate (s + 1 - digits.length) '0') ++ digits
    let cut := padded.length - s
    sign ++ padded.take cut ++ "." ++ padded.drop cut

/-- A number as aontu writes it in a term, each leaf marked so that it
reads back in its leaf: an integer plainly, a float with a point, an
exact number after `0d`, an integral big decimal with one decimal
place. -/
def Number.src : Number → Option String
  | .integer x => some (toString x.value)
  | .float x => some x.src
  | .biginteger x => some ((if x.value < 0 then "-" else "") ++ "0d" ++ toString x.value.natAbs)
  | .bigdecimal x =>
    some ((if x.coef < 0 then "-" else "") ++ "0d" ++ x.digits ++ (if x.scale ≤ 0 then ".0" else ""))

/-- A scalar as the grammar writes it, a scalar type's value as the
call that makes it from its text. -/
def Scalar.src : Scalar → Option String
  | .num x => x.src
  | .str s => some (quote s)
  | .bool b => some (if b then "true" else "false")
  | .null => some "null"
  | .typed t s => some s!"{t.name}({quote s})"

def Bound.src : Bound → Option String
  | .num n => n.src
  | .str s => some (quote s)
  | .typed t s => some s!"{t.name}({quote s})"

/-- A value behind its stars: a map or list literal as it stands, since
both engines read `*(` before a literal container as a bag (#349), and
anything else in parentheses. -/
def prefSrc (r : ℕ) (s : String) : String :=
  let stars := String.mk (List.replicate r '*')
  if s.startsWith "{" || s.startsWith "[" then stars ++ s else stars ++ s!"({s})"

/-- A step of an address as the grammar spells it, where it can: a plain
name, or a position. -/
def plainStep (k : String) : Bool :=
  k.length > 0 && (k.all Char.isDigit || (k.all (fun c => c.isAlphanum || c == '_') && !k.front.isDigit))

/-- A path value as the call that captures it: `path($.a.b)`, `path(.b)`,
where its text spells it, every step a plain name or a position and at
least one step after its start. -/
def Addr.src (a : Addr) : Option String :=
  if a.steps.length > 0 && a.steps.all plainStep then some s!"path({a.text})" else none

/-- A step of a path as the grammar spells it: a key that is a plain
name, a key in quotes, a position, a variable, or a climb, whose last
dot the step after it writes. -/
def segSrc : Seg → Option String
  | .key k =>
    if k.length > 0 && k.all (fun c => c.isAlphanum || c == '_') && !k.front.isDigit
    then some ("." ++ k) else some ("." ++ quote k)
  | .idx i => some ("." ++ toString i)
  | .var n => some (".$" ++ n)
  | .up n => some (String.mk (List.replicate (n - 1) '.'))
  | .node => some ""
  | .own _ => none
  | .lands _ => none
  | .global => some "$"

mutual
def Data.src : Data → Option String
  | .num x => x.src
  | .str s => some (quote s)
  | .bool b => some (if b then "true" else "false")
  | .null => some "null"
  | .map fs => do pure ("{" ++ ", ".intercalate (← membersSrc fs) ++ "}")
  | .list xs => do pure ("[" ++ ", ".intercalate (← elemsSrc xs) ++ "]")
  | .addr a => a.src
  | .typed t s => some s!"{t.name}({quote s})"

def membersSrc : List (String × Data) → Option (List String)
  | [] => some []
  | (k, x) :: fs => do pure ((quote k ++ ": " ++ (← x.src)) :: (← membersSrc fs))

def elemsSrc : List Data → Option (List String)
  | [] => some []
  | x :: xs => do pure ((← x.src) :: (← elemsSrc xs))
end

/-- The call a rider is written as. -/
def Rider.name : Rider → String
  | .metadata => "meta"
  | .deprecate => "deprecate"
  | .ident => "ident"
  | .type => "type"
  | .hide => "hide"
  | .opened => "open"
  | .lifts => "open"
  | .seals => "close"
  | .sealed _ => "close"
  | .move _ => "move"
  | .void => "nil"
  | .parent => "parent"
  | .failed => "failed"
  | .acyclic => "acyclic"
  | .inverse _ => "inverse"
  | .gen => "gen"

/-! A pattern of `match` and the condition of `filter` read every list
literal beneath them as its own length (the reader's convention in
`spec/Aontu/Syntax.lean`), so a list left open there, with no spread to
make it any length, has no spelling. -/
mutual
def looseList : Val → Bool
  | .list items spread closed => (!closed && spread.isNone) || looseItems items || looseSpread spread
  | .map fs spread _ => looseFields fs || looseSpread spread
  | .or arms => looseArms arms
  | .pref _ x => looseList x
  | .meet a b => looseList a || looseList b
  | .ride _ v _ => looseList v
  | .link v _ => looseList v
  | .call _ args => looseItems args
  | _ => false

def looseFields : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => looseList v || looseFields fs

def looseItems : List Val → Bool
  | [] => false
  | v :: vs => looseList v || looseItems vs

def looseSpread : Option Val → Bool
  | none => false
  | some s => looseList s

def looseArms : List (ℕ × Val) → Bool
  | [] => false
  | (_, a) :: arms => looseList a || looseArms arms
end

/-! `close()` seals every level, so a sealed container prints as
`close(…)` only where no open container sits beneath it, and a reference
or a path, which may stand for one, counts as open, but a term held open
by `open()` does not, since the seal stops at it, nor one sealed as it
arrives, which `close` reaches (ruling 119), nor a choice, whose arms no
seal reaches; a term the spelling cannot carry has no text. -/
mutual
def openBelow : Val → Bool
  | .map fs spread closed => !closed || openFields fs || openSpread spread
  | .list items spread closed => !closed || openItems items || openSpread spread
  | .or _ => false
  | .pref _ x => openBelow x
  | .meet a b => openBelow a || openBelow b
  | .len c => openBelow c
  | .nof n cs => openBelow n || openItems cs
  | .must c _ => openBelow c
  | .when c t e => openBelow c || openBelow t || openSpread e
  | .contains c n => openBelow c || openBelow n
  | .rest t cs => openBelow t || openCovers cs
  | .select s arms d => openBelow s || openPairs arms || openSpread d
  | .filter s c => openBelow s || openBelow c
  | .ride .opened _ _ => false
  | .ride (.sealed _) _ _ => false
  | .ride _ v _ => openBelow v
  | .link v _ => openBelow v
  | .call _ args => openItems args
  | .alias _ | .path _ => true
  | _ => false

def openFields : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => openBelow v || openFields fs

def openItems : List Val → Bool
  | [] => false
  | v :: vs => openBelow v || openItems vs

def openSpread : Option Val → Bool
  | none => false
  | some s => openBelow s

def openPairs : List (Val × Val) → Bool
  | [] => false
  | (p, r) :: ps => openBelow p || openBelow r || openPairs ps

def openCovers : List Cover → Bool
  | [] => false
  | (c, k, m) :: cs => openSpread c || openSpread k || openSpread m || openCovers cs
end

/-- The name a call is written with. -/
def Fn.name : Fn → String
  | .add => "add"
  | .sub => "sub"
  | .mul => "mul"
  | .div => "div"
  | .mod => "mod"
  | .rem => "rem"
  | .neg => "-"
  | .sum => "sum"
  | .least => "least"
  | .greatest => "greatest"
  | .plus => "+"
  | .join => "join"
  | .pick => "pick"
  | .at => "at"
  | .range => "range"
  | .index => "index"
  | .outer => "outer"
  | .sort => "sort"
  | .upper => "upper"
  | .lower => "lower"
  | .translate => "translate"
  | .esc => "esc"
  | .usc => "usc"
  | .encode => "encode"
  | .decode => "decode"
  | .super => "super"
  | .pref => "pref"
  | .move => "move"
  | .copy => "copy"
  | .relate => "relate"
  | .path => "path"
  | .typed t => t.name
  | .abnf => "abnf"
  | .parse => "parse"
  | .load => "@"
  | .split => "split"
  | .rep => "rep"
  | .nom => "nom"
  | .cmp c => c.name
  | .each => "each"
  | .pack => "pack"
  | .emit => "emit"
  | .apply => "apply"
  | .maybe => "maybe"
  | .acyclic => "acyclic"
  | .inverse => "inverse"
  | .gen => "gen"
  | .bnd .min => "min"
  | .bnd .max => "max"
  | .bnd .above => "above"
  | .bnd .below => "below"
  | .bnd .neq => "neq"
  | .bnd .mulof => "mulof"

/-- The names a destructure takes, as it writes them: `%a` where the
document's name is the source's, `%b: %a` where it takes `a` as `b`,
and `%` for every name the source publishes. -/
def takeNamesSrc : List Val → Option (List String)
  | [.lit (.str "%")] => some ["%"]
  | [] => some []
  | .lit (.str b) :: .lit (.str a) :: rest => do
    let r ← takeNamesSrc rest
    pure ((if b == a then "%" ++ a else "%" ++ b ++ ": %" ++ a) :: r)
  | _ => none

mutual
def Val.src : Val → Option String
  | .integer => some "integer"
  | .float => some "float"
  | .biginteger => some "biginteger"
  | .bigdecimal => some "bigdecimal"
  | .number => some "number"
  | .string => some "string"
  | .anyString => some "string & empty()"
  | .boolean => some "boolean"
  | .mapKind => some "map"
  | .listKind => some "list"
  | .pathKind => some "path"
  | .typedKind t => some t.name
  | .lit s => s.src
  | .addr a => a.src
  | .min b => do pure s!"min({← b.src})"
  | .max b => do pure s!"max({← b.src})"
  | .above b => do pure s!"above({← b.src})"
  | .beneath b => do pure s!"below({← b.src})"
  | .neq vs => do pure s!"neq({", ".intercalate (← vs.mapM Bound.src)})"
  | .mulof d => do pure s!"mulof({← d.src})"
  | .len c => do pure s!"len({← c.src})"
  | .unique none => some "unique()"
  | .unique (some k) => some s!"unique({quote k})"
  | .re p => some s!"re({quote p})"
  | .format g => some s!"format({quote g})"
  | .grammar g => some s!"parse({quote g})"
  | .any => some "any"
  | .nil => some "nil"
  | .absent | .nothing => none
  | .map fs spread closed => do
    let entries ← fieldsSrc closed fs
    let rest ← spreadSrc closed spread
    let body := "{" ++ ", ".intercalate (entries ++ rest) ++ "}"
    if closed then
      if openFields fs || openSpread spread then none else pure s!"close({body})"
    else pure body
  | .list items spread closed => do
    let entries ← heldItemsSrc closed items
    let rest ← spreadSrc closed spread
    let body := "[" ++ ", ".intercalate (entries ++ rest) ++ "]"
    if closed then
      if openItems items || openSpread spread then none else pure s!"close({body})"
    else pure body
  | .or arms => do pure (" | ".intercalate (← armsSrc arms))
  | .pref r x => do pure (prefSrc r (← x.src))
  | .meet a b => do pure s!"({← a.src}) & ({← b.src})"
  | .alias n => some (if n.startsWith "$" then n else "%" ++ n)
  | .key => some "key(0)"
  | .keyUp n => some s!"key({n})"
  | .hole => some "_"
  | .path p => do
    pure ((if p.head? matches some (.up _) | some .node then "" else "$") ++ String.join (← p.mapM segSrc))
  | .nof n cs => do pure s!"nof({← n.src}, {", ".intercalate (← itemsSrc cs)})"
  | .must c m => do pure s!"must({← c.src}, {quote m})"
  | .when c t e => do pure s!"when({", ".intercalate ([← c.src, ← t.src] ++ (← elseSrc e))})"
  | .contains c n => do
    let cs ← c.src
    let ns ← n.src
    pure (if ns = "min(1)" then s!"contains({cs})" else s!"contains({cs}, {ns})")
  | .rest t cs => do pure s!"rest({", ".intercalate ([← t.src] ++ (← coversSrc cs))})"
  | .select s arms d =>
    if arms.any (fun p => looseList p.1) then none
    else do pure s!"match({", ".intercalate ([← s.src] ++ (← pairsSrc arms) ++ (← elseSrc d))})"
  | .filter s c => if looseList c then none else do pure s!"filter({← s.src}, {← c.src})"
  | .call .plus [a, b] => do pure s!"({← a.src}) + ({← b.src})"
  | .call .load [.lit (.str p)] => some ("@" ++ quote p)
  | .call .load (.lit (.str p) :: names) => do
    pure ("{ " ++ ", ".intercalate (← takeNamesSrc names) ++ " } = @" ++ quote p)
  | .call .load (t :: names@(_ :: _)) => do
    pure ("{ " ++ ", ".intercalate (← takeNamesSrc names) ++ " } = " ++ (← t.src))
  | .call f args => do pure s!"{f.name}({", ".intercalate (← itemsSrc args)})"
  | .ride .parent v _ => v.src
  | .ride .type v [] => do pure s!"type({← v.src})"
  | .ride .hide v [] => do pure s!"hide({← v.src})"
  | .ride .opened v [] => do pure s!"open({← v.src})"
  | .ride (.sealed true) v [] => do pure s!"close({← v.src})"
  | .ride .lifts .any [] => some "open()"
  | .ride .seals .any [] => some "close()"
  | .ride .acyclic .absent [] => some "acyclic()"
  | .ride (.inverse k) .absent [] => some s!"inverse({quote k})"
  | .ride .void .nil [] => some "nil"
  | .ride .type _ _ | .ride .hide _ _ | .ride .opened _ _ | .ride .lifts _ _ | .ride .seals _ _
  | .ride (.sealed _) _ _
  | .ride (.move _) _ _ | .ride .void _ _ | .ride .acyclic _ _ | .ride (.inverse _) _ _ | .ride .failed _ _ => none
  | .ride .gen v r => do pure s!"({← v.src}) & gen({← (Data.map r).src})"
  | .ride k v r => do pure s!"{k.name}({← v.src}, {← (Data.map r).src})"
  | .link v t => do pure s!"(relate({← t.src})) & ({← v.src})"

/-- A container's members as it writes them: one sealed as it arrives
is written bare in a sealed container, whose `close` seals it there, and
has no text in an open one. -/
def fieldsSrc (closed : Bool) : List (String × Bool × Val) → Option (List String)
  | [] => some []
  | (k, o, .ride (.sealed false) v []) :: fs => do
    let t ← if closed then v.src else none
    let rest ← fieldsSrc closed fs
    pure ((quote k ++ (if o then "?" else "") ++ ": " ++ t) :: rest)
  | (k, o, v) :: fs => do
    let t ← v.src
    let rest ← fieldsSrc closed fs
    pure ((quote k ++ (if o then "?" else "") ++ ": " ++ t) :: rest)

def heldItemsSrc (closed : Bool) : List Val → Option (List String)
  | [] => some []
  | .ride (.sealed false) v [] :: vs => do
    pure ((← if closed then v.src else none) :: (← heldItemsSrc closed vs))
  | v :: vs => do pure ((← v.src) :: (← heldItemsSrc closed vs))

def spreadSrc (closed : Bool) : Option Val → Option (List String)
  | none => some []
  | some (.ride (.sealed false) v []) => do pure ["&: " ++ (← if closed then v.src else none)]
  | some s => do pure ["&: " ++ (← s.src)]

def elseSrc : Option Val → Option (List String)
  | none => some []
  | some e => do pure [← e.src]

/-- A cover's field, where it is written. -/
def coverFieldSrc (name : String) : Option Val → Option (List String)
  | none => some []
  | some v => do pure [quote name ++ ": " ++ (← v.src)]

/-- A match's arms, each pattern before its result. -/
def pairsSrc : List (Val × Val) → Option (List String)
  | [] => some []
  | (p, r) :: ps => do pure ((← p.src) :: (← r.src) :: (← pairsSrc ps))

/-- Each cover as the map literal the language reads it from. -/
def coversSrc : List Cover → Option (List String)
  | [] => some []
  | (c, k, m) :: cs => do
    let fs := (← coverFieldSrc "if" c) ++ (← coverFieldSrc "keys" k) ++ (← coverFieldSrc "members" m)
    pure (("{" ++ ", ".intercalate fs ++ "}") :: (← coversSrc cs))

def itemsSrc : List Val → Option (List String)
  | [] => some []
  | v :: vs => do pure ((← v.src) :: (← itemsSrc vs))

/-- Each arm in parentheses, a preferred one behind its stars. -/
def armsSrc : List (ℕ × Val) → Option (List String)
  | [] => some []
  | (r, a) :: arms => do
    let s ← a.src
    pure ((if r = 0 then s!"({s})" else prefSrc r s) :: (← armsSrc arms))
end

/-! ## JSON

What the engines write for a generated document: compact JSON with the
members in key order, which the `gens` mode compares byte for byte. A
number of any leaf but `integer` has no text here, since its JSON is a
reader's choice the rows keep away from. -/

mutual
def Data.json : Data → Option String
  | .num (.integer x) => some (toString x.value)
  | .num _ => none
  | .str s => some (quote s)
  | .bool b => some (if b then "true" else "false")
  | .null => some "null"
  | .map fs => do pure ("{" ++ ",".intercalate (← membersJson fs) ++ "}")
  | .list xs => do pure ("[" ++ ",".intercalate (← elemsJson xs) ++ "]")
  | .addr a => some (quote a.text)
  | .typed _ s => some (quote s)

def membersJson : List (String × Data) → Option (List String)
  | [] => some []
  | (k, x) :: fs => do pure ((quote k ++ ":" ++ (← x.json)) :: (← membersJson fs))

def elemsJson : List Data → Option (List String)
  | [] => some []
  | x :: xs => do pure ((← x.json) :: (← elemsJson xs))
end

end Aontu
