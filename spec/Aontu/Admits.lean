import Aontu.Syntax
import Aontu.Text

/-!
# What a value admits, and what it refuses

`Judge env root b v j`: the value `v`, tried on the data `j`, comes out
`b`, where `env` holds the alias declarations and `root` is the whole
value `j` is found inside. `true` is admission, `j` an instance of `v`,
written `Admits env root v j`; `false` is refusal, `v` ruling `j` out,
written `Refuses env root v j`. Each rule is one constructor, and a
judgement holds exactly when a finite derivation of it exists, so
recursion through an alias follows the data down and stops where the
data stops. The two polarities are one relation so that a rule can read
a refusal where it needs one: a trial schema counts the branches that
refuse a value as well as those that admit it, which a rule of
admission alone cannot say, since Lean's kernel refuses a rule that
mentions its own negation. No rule reads `root`: a path reads by
declaration, in `spec/Aontu/Paths.lean`, and `root` rides the relation
for the profiles of subsumption to come. `nil` admits nothing and
refuses everything; `any` admits everything and refuses nothing; a name
declared as itself alone, `%U = %U`, admits nothing and refuses nothing,
since no derivation of either is finite.

Refusal is the complement of admission, rule for rule: `judge_unique`
proves that no value both admits and refuses a datum, and `checkR_iff`,
in `spec/Aontu/Alias.lean`, that the checker's `true` is admission and
its `false` refusal, so that a value the checker can read judges every
datum one way or the other.
-/

namespace Aontu

/-- What the definition leaves to the engines: which strings a pattern
matches, and which strings a format, a name or a grammar, reads to its
end, each a predicate on two strings; which patterns lie in the subset
that `rep` and `split` hand to the host's own regex engine, a subset
the reference states on a pattern's syntax, which the definition does
not hold, how many groups such a pattern captures, which the engines
count on its text before any match is read, and where its leftmost
match at or after a code point of a text falls; how a string
changes case, Unicode's default case conversion at the version of each
engine's tables; and which grammars an RFC 5234 compiler compiles, as
`abnf` asks, and the tree its parser builds of a string a grammar reads
whole, as `parse` asks, none where it doesn't; and, of each grammar a
scalar type reads, its own or an encoding a second argument names, the
texts it reads, which the format of the same name reads too, so that
`format("semver")` holds of a string exactly where `semver(s)` makes a
value of it, `format("date-time")` exactly where `datetime(s)` reads it
and `format("hex")` exactly where `bytes(s, "hex")` reads it, and the
fields the grammar reads in such a text, from which the definition
computes its canonical text. Nothing here says what any of
them holds of, so a theorem about `re`, `format`, `rep`, `split`,
`upper`, `lower`, `abnf`, `parse` or a scalar type's call holds whatever
they are. -/
structure Host where
  pattern : String → String → Prop
  format : String → String → Prop
  portable : String → Bool
  groups : String → ℕ
  find : String → String → ℕ → Option Match
  upper : String → String
  lower : String → String
  compiles : String → Bool
  tree : String → String → Option Data
  scalar : String → String → Bool
  reading : String → String → Reading
  format_scalar : ∀ g s, (ScalarType.ofGrammar? g).isSome = true → (format g s ↔ scalar g s = true)

instance : Inhabited Host :=
  ⟨⟨fun _ _ => True, fun _ _ => True, fun _ => false, fun _ => 0, fun _ _ _ => none, id, id,
    fun _ => false, fun _ _ => none, fun _ _ => true, fun _ _ => .text,
    fun _ _ _ => ⟨fun _ => rfl, fun _ => trivial⟩⟩⟩

/-- The canonical text a type's call makes of a text by a grammar the
type reads: where the grammar reads it, the canonical text of what it
reads, unless the type refuses it; none where the grammar refuses it. -/
def Host.canonOf (h : Host) (t : ScalarType) (g x : String) : Option String :=
  if t.reads g && h.scalar g x then (t.spec.canon g x (h.reading g x)).toOption else none

/-- Whether a pattern reads a character as itself alone. -/
def plainChar (c : Char) : Bool := !"\\^$.|?*+()[]{}".contains c

/-- A pattern read as fixed text: runs of characters it reads as
themselves, each with whether a group captures it, the groups neither
nested nor empty; `none` for any other pattern. -/
def fixedPieces (p : String) : Option (List (Bool × List Char)) :=
  let step : Option (List (Bool × List Char) × Option (List Char)) → Char →
      Option (List (Bool × List Char) × Option (List Char))
    | some (acc, none), '(' => some (acc, some [])
    | some (acc, none), c => if plainChar c then some (acc ++ [(false, [c])], none) else none
    | some (acc, some g), ')' => if g = [] then none else some (acc ++ [(true, g)], none)
    | some (acc, some g), c => if plainChar c then some (acc, some (g ++ [c])) else none
    | none, _ => none
  match p.toList.foldl step (some ([], none)) with
  | some (acc, none) => some acc
  | _ => none

/-- The leftmost match of a fixed pattern at or after a code point of a
text, each group capturing its own run; none for any other pattern. -/
def fixedFind (p t : String) (i : ℕ) : Option Match :=
  (fixedPieces p).bind fun ps =>
    let lit := ps.flatMap (·.2)
    let ts := t.toList
    (List.range (ts.length + 1 - i)).findSome? fun k =>
      if lit.isPrefixOf (ts.drop (i + k)) then
        some ⟨i + k, i + k + lit.length,
          (ps.filter (·.1)).map fun g => some (String.mk g.2)⟩
      else none

/-- Whether a character stands for itself in a quoted ABNF literal the
oracle's host reads: printable ASCII but the quote. -/
def literalChar (c : Char) : Bool := 0x20 ≤ c.toNat && c.toNat ≤ 0x7E && c != '"'

/-- A grammar of one rule whose body is one quoted literal, as the
oracle's host reads it: `name = "lit"`, the name a letter and then
letters, digits or `-`, the literal one or more characters, matched
without regard to ASCII case, or exactly after `%s`, a newline after it
or not. The rule's name, whether case counts, and the literal; `none`
for any other grammar. -/
def oneLiteral (g : String) : Option (String × Bool × List Char) :=
  let cs := g.toList
  let name := cs.takeWhile fun c => c.isAlphanum || c == '-'
  let rest := cs.drop name.length
  let body (exact : Bool) (r : List Char) : Option (String × Bool × List Char) :=
    match r with
    | '"' :: r =>
      let lit := r.takeWhile literalChar
      match r.drop lit.length with
      | ['"'] | ['"', '\n'] =>
        if lit.isEmpty then none else some (String.mk name, exact, lit)
      | _ => none
    | _ => none
  match name, rest with
  | c :: _, ' ' :: '=' :: ' ' :: '%' :: 's' :: r => if c.isAlpha then body true r else none
  | c :: _, ' ' :: '=' :: ' ' :: r => if c.isAlpha then body false r else none
  | _, _ => none

/-- The tree the oracle's host builds of a string a grammar of one
literal reads whole: the rule, the text it matched and no children. -/
def oneLiteralTree (g s : String) : Option Data :=
  (oneLiteral g).bind fun (name, exact, lit) =>
    let low (l : List Char) := l.map Char.toLower
    if (if exact then s.toList = lit else low s.toList = low lit) then
      some (.map [("kids", .list []), ("rule", .str name), ("src", .str s)])
    else none

/-- Whether a character is one a semver identifier holds: an ASCII
letter or digit, or `-`. -/
def semverIdChar (c : Char) : Bool := c.isAlphanum || c == '-'

/-- A number of a version core: `0`, or digits that start with no `0`. -/
def semverNumeric : List Char → Bool
  | ['0'] => true
  | c :: cs => c.isDigit && c != '0' && cs.all Char.isDigit
  | [] => false

/-- A pre-release identifier: one or more of its characters, a number
with no leading zero where they are all digits. -/
def semverPreId (cs : List Char) : Bool :=
  !cs.isEmpty && cs.all semverIdChar && (!cs.all Char.isDigit || semverNumeric cs)

/-- A build identifier: one or more of its characters. -/
def semverBuildId (cs : List Char) : Bool := !cs.isEmpty && cs.all semverIdChar

/-- Whether a text is a version by the grammar
`grammar/format/semver.abnf`: three numbers apart by dots, then a
pre-release after a `-`, then a build after a `+`, each of identifiers
apart by dots. -/
def semverReads (s : String) : Bool :=
  let cs := s.toList
  let v := cs.takeWhile (· ≠ '+')
  let core := v.takeWhile (· ≠ '-')
  (match splitOn '.' core with
    | [a, b, c] => semverNumeric a && semverNumeric b && semverNumeric c
    | _ => false) &&
  (core.length == v.length || (splitOn '.' (v.drop (core.length + 1))).all semverPreId) &&
  (v.length == cs.length || (splitOn '.' (cs.drop (v.length + 1))).all semverBuildId)

/-- `n` decimal digits at the head of a text, the number they write and
the rest. -/
def digitsN (n : Nat) (cs : List Char) : Option (Nat × List Char) :=
  if (cs.take n).length = n && (cs.take n).all Char.isDigit then some (digitsValue (cs.take n), cs.drop n)
  else none

/-- A character at the head of a text, the rest after it. -/
def charThen (c : Char) : List Char → Option (List Char)
  | d :: cs => if d = c then some cs else none
  | [] => none

/-- A `full-date` at the head of a text, `YYYY-MM-DD` of a month and a day
the calendar holds, year 0 a leap year: its year, month and day, and the
rest. -/
def readDate (cs : List Char) : Option ((Nat × Nat × Nat) × List Char) := do
  let (y, r) ← digitsN 4 cs
  let r ← charThen '-' r
  let (m, r) ← digitsN 2 r
  let r ← charThen '-' r
  let (d, r) ← digitsN 2 r
  if 1 ≤ m ∧ m ≤ 12 ∧ 1 ≤ d ∧ d ≤ Calendar.monthDays y m then some ((y, m, d), r) else none

/-- A `time-offset`: `Z` or `z`, or a sign, hours and minutes, the
minutes east of UTC it writes. -/
def readOffset : List Char → Option Int
  | ['Z'] | ['z'] => some 0
  | c :: cs =>
    if c = '+' ∨ c = '-' then do
      let (h, r) ← digitsN 2 cs
      let r ← charThen ':' r
      let (m, r) ← digitsN 2 r
      if r.isEmpty ∧ h ≤ 23 ∧ m ≤ 59 then
        some (if c = '-' then -((h * 60 + m : Nat) : Int) else ((h * 60 + m : Nat) : Int))
      else none
    else none
  | [] => none

/-- A `full-time` that a text ends with: hour, minute, second, a
fraction after a `.`, and an offset, a second of 60 only in the minute
that is 23:59 in UTC. -/
def readClock (cs : List Char) : Option Clock := do
  let (h, r) ← digitsN 2 cs
  let r ← charThen ':' r
  let (mi, r) ← digitsN 2 r
  let r ← charThen ':' r
  let (s, r) ← digitsN 2 r
  let (f, r) ← match r with
    | '.' :: r' =>
      let ds := r'.takeWhile Char.isDigit
      if ds.isEmpty then none else some (ds.map (·.toNat - '0'.toNat), r'.drop ds.length)
    | _ => some ([], r)
  let off ← readOffset r
  if h ≤ 23 ∧ mi ≤ 59 ∧ (s ≤ 59 ∨ s = 60 ∧ ((h * 60 + mi : Nat) - off) % 1440 = 1439) then
    some ⟨h, mi, s, f, off⟩
  else none

/-- A `date-time`: a `full-date`, `T` or `t`, and a `full-time`. -/
def readDateTime (cs : List Char) : Option ((Nat × Nat × Nat) × Clock) := do
  let (ymd, r) ← readDate cs
  match r with
  | t :: r' => if t = 'T' ∨ t = 't' then (readClock r').map (ymd, ·) else none
  | [] => none

/-- Digits and the letter after them, in upper case, and the rest. -/
def readUnit (cs : List Char) : Option ((Nat × Char) × List Char) :=
  let ds := cs.takeWhile Char.isDigit
  match cs.drop ds.length with
  | c :: r => if ds.isEmpty then none else some ((digitsValue ds, c.toUpper), r)
  | [] => none

/-- Units whose letters follow on in `us`, as many as follow, and the rest. -/
def readUnitsFrom : List (Char × DurationUnit) → List Char → List (Nat × DurationUnit) × List Char
  | [], cs => ([], cs)
  | (l, u) :: us, cs =>
    match readUnit cs with
    | some ((n, c), r) =>
      if c = l then
        let (xs, r') := readUnitsFrom us r
        ((n, u) :: xs, r')
      else ([], cs)
    | none => ([], cs)

/-- One or more units, their letters a run of `us` in order from any of
them, and the rest: what `Y [M [D]]`, `M [D]` and `D` read of a
duration's date part, and `H [M [S]]`, `M [S]` and `S` of its time part. -/
def readUnits (us : List (Char × DurationUnit)) (cs : List Char) :
    Option (List (Nat × DurationUnit) × List Char) :=
  match readUnit cs with
  | some ((n, c), r) =>
    match us.dropWhile (·.1 != c) with
    | (_, u) :: rest =>
      let (xs, r') := readUnitsFrom rest r
      some ((n, u) :: xs, r')
    | [] => none
  | none => none

/-- A duration's time part, `T` and its units, to the end of a text. -/
def readDurTime : List Char → Option (List (Nat × DurationUnit))
  | t :: r =>
    if t.toUpper = 'T' then
      match readUnits [('H', .hour), ('M', .minute), ('S', .second)] r with
      | some (xs, []) => some xs
      | _ => none
    else none
  | [] => none

/-- A duration by the grammar `grammar/format/duration.abnf`: `P`, then a
time part alone, weeks alone, or a date part and a time part after it;
every letter in either case. -/
def readDuration (s : String) : Option (List (Nat × DurationUnit)) :=
  match s.toList with
  | p :: cs =>
    if p.toUpper = 'P' then
      match readDurTime cs, readUnit cs with
      | some xs, _ => some xs
      | none, some ((n, 'W'), []) => some [(n, .week)]
      | none, _ =>
        match readUnits [('Y', .year), ('M', .month), ('D', .day)] cs with
        | some (xs, []) => some xs
        | some (xs, r) => (readDurTime r).map (xs ++ ·)
        | none => none
    else none
  | [] => none

/-- Whether a text is a UUID by the grammar `grammar/format/uuid.abnf`:
hex digits of either case in groups of 8, 4, 4, 4 and 12 apart by `-`. -/
def uuidReads (s : String) : Bool :=
  let gs := splitOn '-' s.toList
  gs.map List.length == [8, 4, 4, 4, 12] && gs.all (·.all fun c => (hexValue? c).isSome)

/-- RFC 3986's `dec-octet`: a number to 255 with no leading zero. -/
def decOctet (cs : List Char) : Bool :=
  1 ≤ cs.length && cs.length ≤ 3 && cs.all Char.isDigit && (cs.length == 1 || cs.head? != some '0') &&
    digitsValue cs ≤ 255

/-- RFC 5321's `Snum`: one to three digits, a number to 255. -/
def snum (cs : List Char) : Bool :=
  1 ≤ cs.length && cs.length ≤ 3 && cs.all Char.isDigit && digitsValue cs ≤ 255

/-- A dotted quad whose four numbers `n` reads. -/
def quadReads (n : List Char → Bool) (cs : List Char) : Bool :=
  let ps := splitOn '.' cs
  ps.length == 4 && ps.all n

/-- Whether a text is an IPv4 address by the grammar
`grammar/format/ipv4.abnf`: four `dec-octet`s apart by dots. -/
def ipv4Reads (s : String) : Bool := quadReads decOctet s.toList

/-- One to four hex digits. -/
def h16 (cs : List Char) : Bool := 1 ≤ cs.length && cs.length ≤ 4 && cs.all fun c => (hexValue? c).isSome

/-- The groups pieces of an IPv6 address apart by `:` write, each one to
four hex digits or, last where `tail`, a dotted quad `v4` reads, two
groups; none for any other piece. -/
def v6Count (v4 : List Char → Bool) (tail : Bool) : List (List Char) → Option ℕ
  | [] => some 0
  | [p] => if h16 p then some 1 else if tail && v4 p then some 2 else none
  | p :: ps => if h16 p then (v6Count v4 tail ps).map (· + 1) else none

/-- Whether a text is an IPv6 address whose dotted quad `v4` reads: with
no `::`, `full` groups, and with one, at most `most` beside it, the
dotted quad last. -/
def ipv6With (v4 : List Char → Bool) (full most : ℕ) (cs : List Char) : Bool :=
  match cutGap cs with
  | none => v6Count v4 true (splitOn ':' cs) == some full
  | some (h, t) =>
    match (if h.isEmpty then some 0 else v6Count v4 false (splitOn ':' h)),
        (if t.isEmpty then some 0 else v6Count v4 true (splitOn ':' t)) with
    | some a, some b => a + b ≤ most
    | _, _ => false

/-- Whether a text is an IPv6 address by the grammar
`grammar/format/ipv6.abnf`, RFC 3986's `IPv6address`: eight groups, or
at most seven beside `::`, a dotted quad of `dec-octet`s last. -/
def ipv6Reads (s : String) : Bool := ipv6With (quadReads decOctet) 8 7 s.toList

/-- Characters each `ok` reads, or a `%` and two hex digits. -/
def pctAll (ok : Char → Bool) : List Char → Bool
  | '%' :: a :: b :: rest => (hexValue? a).isSome && (hexValue? b).isSome && pctAll ok rest
  | '%' :: _ => false
  | c :: rest => ok c && pctAll ok rest
  | [] => true

/-- RFC 3986's `sub-delims`. -/
def subDelim (c : Char) : Bool := "!$&'()*+,;=".toList.contains c

/-- RFC 3986's `pchar`, but a percent-encoding. -/
def pchar (c : Char) : Bool := uriUnreserved c || subDelim c || c == ':' || c == '@'

/-- RFC 3986's `IPvFuture`: `v`, hex digits, a dot and one or more
characters. -/
def ipvFuture (cs : List Char) : Bool :=
  match cs with
  | v :: rest =>
    let hs := rest.takeWhile fun c => (hexValue? c).isSome
    let more := rest.drop (hs.length + 1)
    v.toLower == 'v' && !hs.isEmpty && (rest.drop hs.length).head? == some '.' && !more.isEmpty &&
      more.all fun c => uriUnreserved c || subDelim c || c == ':'
  | [] => false

/-- RFC 3986's `authority`: user information through an `@`, a host, an
IP literal in brackets or a name, and a port of digits after a `:`. -/
def authorityReads (cs : List Char) : Bool :=
  let user := cs.takeWhile (· ≠ '@')
  let hp := if user.length = cs.length then cs else cs.drop (user.length + 1)
  (user.length = cs.length || pctAll (fun c => uriUnreserved c || subDelim c || c == ':') user) &&
  match hp with
  | '[' :: more =>
    let lit := more.takeWhile (· ≠ ']')
    let after := more.drop (lit.length + 1)
    lit.length < more.length && (ipv6Reads (String.mk lit) || ipvFuture lit) &&
      (after.isEmpty || (after.head? == some ':' && (after.drop 1).all Char.isDigit))
  | _ =>
    let host := hp.takeWhile (· ≠ ':')
    pctAll (fun c => uriUnreserved c || subDelim c) host && (hp.drop (host.length + 1)).all Char.isDigit

/-- Whether a text is a URI by the grammar `grammar/format/uri.abnf`,
RFC 3986's `URI`: a scheme, `:`, an authority after `//` and a path
after it, or a path, then a query after `?` and a fragment after `#`. -/
def uriReads (s : String) : Bool :=
  let cs := s.toList
  let scheme := cs.takeWhile (· ≠ ':')
  let rest := cs.drop (scheme.length + 1)
  let hq := rest.takeWhile (· ≠ '#')
  let hier := hq.takeWhile (· ≠ '?')
  scheme.length < cs.length &&
  (match scheme with
    | a :: more => a.isAlpha && more.all fun c => c.isAlphanum || c == '+' || c == '-' || c == '.'
    | [] => false) &&
  pctAll (fun c => pchar c || c == '/' || c == '?') (hq.drop (hier.length + 1)) &&
  pctAll (fun c => pchar c || c == '/' || c == '?') (rest.drop (hq.length + 1)) &&
  match hier with
  | '/' :: '/' :: more =>
    let auth := more.takeWhile (· ≠ '/')
    authorityReads auth && pctAll (fun c => pchar c || c == '/') (more.drop auth.length)
  | _ => pctAll (fun c => pchar c || c == '/') hier

/-- RFC 5321's `Quoted-string` after its opening quote: characters but
`"` and `\` from space to `~`, and pairs of a `\` and one, to the closing
quote, which ends the text. -/
def mailQuoted : List Char → Bool
  | ['"'] => true
  | '\\' :: c :: rest => 32 ≤ c.toNat && c.toNat ≤ 126 && mailQuoted rest
  | c :: rest => c ≠ '"' && c ≠ '\\' && 32 ≤ c.toNat && c.toNat ≤ 126 && mailQuoted rest
  | [] => false

/-- RFC 5321's `sub-domain`: letters, digits and `-`, a letter or digit
first and last. -/
def subDomain (cs : List Char) : Bool :=
  !cs.isEmpty && cs.all (fun c => c.isAlphanum || c == '-') && cs.head? != some '-' &&
    cs.getLast? != some '-'

/-- Whether a text is a mailbox by the grammar `grammar/format/email.abnf`,
RFC 5321's `Mailbox`: a dot-string or a quoted string, `@`, and a domain
or an address literal, an IPv4 one of `Snum`s or an IPv6 one tagged
`IPv6` in either case, of eight groups, or at most six beside `::`, a
dotted quad of `Snum`s last. -/
def emailReads (s : String) : Bool :=
  let cs := s.toList
  let dom := (cs.reverse.takeWhile (· ≠ '@')).reverse
  let loc := cs.take (cs.length - dom.length - 1)
  dom.length < cs.length &&
  (match loc with
    | '"' :: more => mailQuoted more
    | _ => dotString loc) &&
  match dom with
  | '[' :: more =>
    more.getLast? == some ']' &&
      (let inner := more.dropLast
       if (inner.take 5).map Char.toLower = "ipv6:".toList then ipv6With (quadReads snum) 8 6 (inner.drop 5)
       else quadReads snum inner)
  | _ => (splitOn '.' dom).all subDomain

/-- The texts the oracle's host reads by each grammar a scalar type
reads. -/
def oracleScalar (g s : String) : Bool :=
  match g with
  | "semver" => semverReads s
  | "date" => match readDate s.toList with
    | some (_, []) => true
    | _ => false
  | "time" => (readClock s.toList).isSome
  | "date-time" => (readDateTime s.toList).isSome
  | "duration" => (readDuration s).isSome
  | "uuid" => uuidReads s
  | "uri" => uriReads s
  | "ipv4" => ipv4Reads s
  | "ipv6" => ipv6Reads s
  | "email" => emailReads s
  | _ => ((Encoding.ofName? g).bind fun e => e.read s.toList).isSome

/-- The fields the oracle's host reads in a text by each grammar. -/
def oracleReading (g s : String) : Reading :=
  match g with
  | "time" => ((readClock s.toList).map Reading.clock).getD .text
  | "date-time" => ((readDateTime s.toList).map fun (ymd, c) => .instant ymd.1 ymd.2.1 ymd.2.2 c).getD .text
  | "duration" => ((readDuration s).map Reading.duration).getD .text
  | _ => .text

/-- The host the oracle computes with, whose case conversion changes the
ASCII letters only, as every engine's does on a string of them, whose
regex engine reads fixed patterns alone, as every engine reads them,
whose grammars are each one rule of one literal, and whose scalar types
read their grammars as every engine does: a row reads no other letter,
no other pattern but one outside the subset, no other grammar but one
that compiles in no engine, and no format but a scalar type's. -/
def oracleHost : Host :=
  ⟨fun _ _ => True, fun g s => (ScalarType.ofGrammar? g).isSome = true → oracleScalar g s = true,
    fun p => (fixedPieces p).isSome,
    fun p => ((fixedPieces p).map fun ps => (ps.filter (·.1)).length).getD 0, fixedFind,
    String.map Char.toUpper, String.map Char.toLower,
    fun g => (oneLiteral g).isSome, oneLiteralTree, oracleScalar, oracleReading,
    fun _ _ h => ⟨fun f => f h, fun e _ => e⟩⟩

/-- The predicates behind `re` and `format`, the subset, the groups and
the matches behind `rep` and `split` at a pattern, the case conversion
behind `upper` and `lower`, and the compiler and parser behind `abnf`
and `parse`: a constant no proof can unfold, so no theorem rests on what
they are, and which the oracle runs as `oracleHost`. -/
@[implemented_by oracleHost]
opaque host : Host

/-- Two predicates that agree on a list hold of all of it alike. -/
theorem all_congr {α : Type} {p q : α → Bool} :
    ∀ {l : List α}, (∀ x, x ∈ l → p x = q x) → l.all p = l.all q
  | [], _ => rfl
  | x :: l, h => by
    simp only [List.all_cons]
    rw [h x (List.mem_cons_self), all_congr fun y hy => h y (List.mem_cons_of_mem x hy)]

/-- Two predicates that agree on a list hold of some of it alike. -/
theorem any_congr {α : Type} {p q : α → Bool} :
    ∀ {l : List α}, (∀ x, x ∈ l → p x = q x) → l.any p = l.any q
  | [], _ => rfl
  | x :: l, h => by
    simp only [List.any_cons]
    rw [h x (List.mem_cons_self), any_congr fun y hy => h y (List.mem_cons_of_mem x hy)]

/-- Whether a cover applies, by its condition's answer `g`: one without a
condition always does. -/
def coverApplies (c : Cover) (g : Bool) : Bool :=
  match c.1 with
  | none => true
  | some _ => g

/-- Whether a cover's `keys` or `members` trial, by its answer `g`,
evaluates a member: one not written evaluates none. -/
def coverHolds (o : Option Val) (g : Bool) : Bool :=
  match o with
  | none => false
  | some _ => g

/-- Whether some cover evaluates the member `x` under the key `k`, the
covers' trials answered by `gc`, `gk` and `gm`. -/
def evaluatedBy (cs : List Cover) (gc : Cover → Bool) (gk : Cover → String → Bool) (gm : Cover → Data → Bool)
    (k : String) (x : Data) : Bool :=
  cs.any fun c => coverApplies c (gc c) && (coverHolds c.2.1 (gk c k) || coverHolds c.2.2 (gm c x))

theorem evaluatedBy_congr {cs : List Cover} {gc gc' : Cover → Bool} {gk gk' : Cover → String → Bool}
    {gm gm' : Cover → Data → Bool} {k : String} {x : Data}
    (hc : ∀ c, c ∈ cs → ∀ v, c.1 = some v → gc c = gc' c)
    (hk : ∀ c, c ∈ cs → ∀ v, c.2.1 = some v → gk c k = gk' c k)
    (hm : ∀ c, c ∈ cs → ∀ v, c.2.2 = some v → gm c x = gm' c x) :
    evaluatedBy cs gc gk gm k x = evaluatedBy cs gc' gk' gm' k x := by
  unfold evaluatedBy
  apply any_congr
  intro c hcs
  have e1 : coverApplies c (gc c) = coverApplies c (gc' c) := by
    unfold coverApplies
    cases h : c.1 with
    | none => rfl
    | some v => exact hc c hcs v h
  have e2 : coverHolds c.2.1 (gk c k) = coverHolds c.2.1 (gk' c k) := by
    unfold coverHolds
    cases h : c.2.1 with
    | none => rfl
    | some v => exact hk c hcs v h
  have e3 : coverHolds c.2.2 (gm c x) = coverHolds c.2.2 (gm' c x) := by
    unfold coverHolds
    cases h : c.2.2 with
    | none => rfl
    | some v => exact hm c hcs v h
  rw [e1, e2, e3]

/-- Whether a term lies outside `len`'s domain though it may admit a
number: `any` or a trial, under any rider, or a meet of two such terms,
as both ports refuse `len(any)` and `len(must(integer, "m"))` their
argument (decision 28 of the design note's §7). -/
def Val.unsized : Val → Bool
  | .any | .nof _ _ | .must _ _ | .when _ _ _ | .contains _ _ | .rest _ _ => true
  | .ride _ v _ => v.unsized
  | .link v _ => v.unsized
  | .meet a b => a.unsized && b.unsized
  | _ => false

inductive Judge (env : Env) (root : Data) : Bool → Val → Data → Prop
  /-- A kind admits the values of its kind, and refuses every other
  value. -/
  | integer {x : Integer} : Judge env root true .integer (.num (.integer x))
  | integerNot {j : Data} : (∀ x : Integer, j ≠ .num (.integer x)) → Judge env root false .integer j
  | float {x : Float} : Judge env root true .float (.num (.float x))
  | floatNot {j : Data} : (∀ x : Float, j ≠ .num (.float x)) → Judge env root false .float j
  | biginteger {x : BigInteger} : Judge env root true .biginteger (.num (.biginteger x))
  | bigintegerNot {j : Data} :
      (∀ x : BigInteger, j ≠ .num (.biginteger x)) → Judge env root false .biginteger j
  | bigdecimal {x : BigDecimal} : Judge env root true .bigdecimal (.num (.bigdecimal x))
  | bigdecimalNot {j : Data} :
      (∀ x : BigDecimal, j ≠ .num (.bigdecimal x)) → Judge env root false .bigdecimal j
  | number {x : Number} : Judge env root true .number (.num x)
  | numberNot {j : Data} : (∀ x : Number, j ≠ .num x) → Judge env root false .number j
  | string {s : String} : s ≠ "" → Judge env root true .string (.str s)
  | stringNot {j : Data} : (∀ s, j = .str s → s = "") → Judge env root false .string j
  | anyString {s : String} : Judge env root true .anyString (.str s)
  | anyStringNot {j : Data} : (∀ s, j ≠ .str s) → Judge env root false .anyString j
  | boolean {b : Bool} : Judge env root true .boolean (.bool b)
  | booleanNot {j : Data} : (∀ b, j ≠ .bool b) → Judge env root false .boolean j
  | mapKind {fs : List (String × Data)} : Judge env root true .mapKind (.map fs)
  | mapKindNot {j : Data} : (∀ fs, j ≠ .map fs) → Judge env root false .mapKind j
  | listKind {xs : List Data} : Judge env root true .listKind (.list xs)
  | listKindNot {j : Data} : (∀ xs, j ≠ .list xs) → Judge env root false .listKind j
  | pathKind {a : Addr} : Judge env root true .pathKind (.addr a)
  | pathKindNot {j : Data} : (∀ a, j ≠ .addr a) → Judge env root false .pathKind j
  | typedKind {t : ScalarType} {s : String} : Judge env root true (.typedKind t) (.typed t s)
  | typedKindNot {t : ScalarType} {j : Data} :
      (∀ s, j ≠ .typed t s) → Judge env root false (.typedKind t) j
  /-- A literal admits its own value alone, of its own leaf, and refuses
  every other. -/
  | num {x : Number} : Judge env root true (.lit (.num x)) (.num x)
  | str {s : String} : Judge env root true (.lit (.str s)) (.str s)
  | bool {b : Bool} : Judge env root true (.lit (.bool b)) (.bool b)
  | null : Judge env root true (.lit .null) .null
  | typed {t : ScalarType} {s : String} : Judge env root true (.lit (.typed t s)) (.typed t s)
  | litNot {s : Scalar} {j : Data} : j ≠ s.data → Judge env root false (.lit s) j
  /-- A path value admits each address its own opens: itself, and every
  address that adds steps to it, so that two paths meet by the prefix
  rule. It refuses every other value. -/
  | addr {a b : Addr} : a.Opens b → Judge env root true (.addr a) (.addr b)
  | addrNot {a : Addr} {j : Data} :
      (∀ b, j = .addr b → ¬ a.Opens b) → Judge env root false (.addr a) j
  /-- A bound with a number at its end admits a number, by exact value,
  one with a string at its end a string, in code-point order, and an
  address by its spelling, and one with a scalar type's value at its end
  a value of that type the type's order places with the end and inside
  it (`ScalarType.le`, and `ScalarType.lt` for a strict bound); the
  bound's domain is its end's, so `min(0)` admits no string and
  `max("b")` no number or version. It refuses a value of its domain that
  falls outside it, and every value outside its domain. -/
  | min {n x : Number} : n.le x → Judge env root true (.min (.num n)) (.num x)
  | minStr {b s : String} : b ≤ s → Judge env root true (.min (.str b)) (.str s)
  | minAddr {b : String} {a : Addr} : b ≤ a.text → Judge env root true (.min (.str b)) (.addr a)
  | minTyped {t : ScalarType} {b s : String} :
      t.le b s = true → Judge env root true (.min (.typed t b)) (.typed t s)
  | minNot {b : Bound} {j : Data} :
      (∀ n x, b = .num n → j = .num x → ¬ n.le x) → (∀ t s, b = .str t → j = .str s → ¬ t ≤ s) →
      (∀ t a, b = .str t → j = .addr a → ¬ t ≤ a.text) →
      (∀ t c s, b = .typed t c → j = .typed t s → t.le c s = false) →
      Judge env root false (.min b) j
  | max {n x : Number} : x.le n → Judge env root true (.max (.num n)) (.num x)
  | maxStr {b s : String} : s ≤ b → Judge env root true (.max (.str b)) (.str s)
  | maxAddr {b : String} {a : Addr} : a.text ≤ b → Judge env root true (.max (.str b)) (.addr a)
  | maxTyped {t : ScalarType} {b s : String} :
      t.le s b = true → Judge env root true (.max (.typed t b)) (.typed t s)
  | maxNot {b : Bound} {j : Data} :
      (∀ n x, b = .num n → j = .num x → ¬ x.le n) → (∀ t s, b = .str t → j = .str s → ¬ s ≤ t) →
      (∀ t a, b = .str t → j = .addr a → ¬ a.text ≤ t) →
      (∀ t c s, b = .typed t c → j = .typed t s → t.le s c = false) →
      Judge env root false (.max b) j
  | above {n x : Number} : n.lt x → Judge env root true (.above (.num n)) (.num x)
  | aboveStr {b s : String} : b < s → Judge env root true (.above (.str b)) (.str s)
  | aboveAddr {b : String} {a : Addr} : b < a.text → Judge env root true (.above (.str b)) (.addr a)
  | aboveTyped {t : ScalarType} {b s : String} :
      t.lt b s = true → Judge env root true (.above (.typed t b)) (.typed t s)
  | aboveNot {b : Bound} {j : Data} :
      (∀ n x, b = .num n → j = .num x → ¬ n.lt x) → (∀ t s, b = .str t → j = .str s → ¬ t < s) →
      (∀ t a, b = .str t → j = .addr a → ¬ t < a.text) →
      (∀ t c s, b = .typed t c → j = .typed t s → t.lt c s = false) →
      Judge env root false (.above b) j
  | beneath {n x : Number} : x.lt n → Judge env root true (.beneath (.num n)) (.num x)
  | beneathStr {b s : String} : s < b → Judge env root true (.beneath (.str b)) (.str s)
  | beneathAddr {b : String} {a : Addr} : a.text < b → Judge env root true (.beneath (.str b)) (.addr a)
  | beneathTyped {t : ScalarType} {b s : String} :
      t.lt s b = true → Judge env root true (.beneath (.typed t b)) (.typed t s)
  | beneathNot {b : Bound} {j : Data} :
      (∀ n x, b = .num n → j = .num x → ¬ x.lt n) → (∀ t s, b = .str t → j = .str s → ¬ s < t) →
      (∀ t a, b = .str t → j = .addr a → ¬ a.text < t) →
      (∀ t c s, b = .typed t c → j = .typed t s → t.lt s c = false) →
      Judge env root false (.beneath b) j
  /-- `neq` excludes each of its ends by identity, a number by leaf and
  value, so `neq(1)` admits the float `1.0`, and a scalar type's value
  by its whole canonical text, so `neq(semver("1.0.0+a"))` admits
  `semver("1.0.0+b")`; its domain is its ends', so a list of numbers
  admits no string, a list of strings no number, and a list of both
  nothing. It refuses a value that is one of its ends, or outside its
  domain. -/
  | neq {vs : List Bound} {x : Number} :
      (∀ v, v ∈ vs → ∃ n, v = .num n ∧ n ≠ x) → Judge env root true (.neq vs) (.num x)
  | neqStr {vs : List Bound} {s : String} :
      (∀ v, v ∈ vs → ∃ t, v = .str t ∧ t ≠ s) → Judge env root true (.neq vs) (.str s)
  | neqTyped {vs : List Bound} {t : ScalarType} {s : String} :
      (∀ v, v ∈ vs → ∃ c, v = .typed t c ∧ c ≠ s) → Judge env root true (.neq vs) (.typed t s)
  | neqNot {vs : List Bound} {j : Data} :
      (∀ x, j = .num x → ∃ v, v ∈ vs ∧ ∀ n, v = .num n → n = x) →
      (∀ s, j = .str s → ∃ v, v ∈ vs ∧ ∀ t, v = .str t → t = s) →
      (∀ t s, j = .typed t s → ∃ v, v ∈ vs ∧ ∀ c, v = .typed t c → c = s) →
      Judge env root false (.neq vs) j
  /-- `mulof` reads the value a number shows, which for a float is
  its shortest decimal; `mulof(0)` and a negative divisor admit
  nothing. -/
  | mulof {d x : Number} :
      d.Positive → x.multipleOf d → Judge env root true (.mulof d) (.num x)
  | mulofNot {d : Number} {j : Data} :
      (∀ x, j = .num x → d.Positive → ¬ x.multipleOf d) → Judge env root false (.mulof d) j
  /-- `len(c)` judges a string, a list, a map, or a value of `bytes` as
  `c` judges its size, an integer; `len(0)` admits `""`, and any other
  scalar has no size, so `len` refuses it, as it refuses a size no
  integer leaf holds. A `c` outside `len`'s domain, `any` or a trial
  (`Val.unsized`), admits no size. -/
  | len {b : Bool} {c : Val} {j : Data} {n : ℕ} (h : IntegerLeaf n) :
      c.unsized = false → j.size = some n → Judge env root b c (.num (.integer ⟨n, h⟩)) →
        Judge env root b (.len c) j
  | lenNone {c : Val} {j : Data} : j.size = none → Judge env root false (.len c) j
  | lenBig {c : Val} {j : Data} {n : ℕ} :
      j.size = some n → ¬ IntegerLeaf n → Judge env root false (.len c) j
  | lenOut {c : Val} {j : Data} : c.unsized = true → Judge env root false (.len c) j
  /-- `unique()` admits a list or a map whose members are pairwise
  distinct as values, and `unique("k")` one whose members each give
  `k` a value and whose values at `k` are; a member that is no map, or
  lacks the key, is a distinctness the container cannot show, so
  `unique` refuses it, as it refuses a scalar and two members alike. -/
  | unique {k : Option String} {j : Data} {ms : List Data} :
      j.members = some ms →
      (∀ x, x ∈ ms → (x.project k).isSome) →
      ms.Pairwise (fun x y => ∀ x' y', x.project k = some x' → y.project k = some y' →
        ¬ x'.Same y') →
      Judge env root true (.unique k) j
  | uniqueNone {k : Option String} {j : Data} : j.members = none → Judge env root false (.unique k) j
  | uniqueBare {k : Option String} {j : Data} {ms : List Data} {x : Data} :
      j.members = some ms → x ∈ ms → x.project k = none → Judge env root false (.unique k) j
  | uniqueDup {k : Option String} {j : Data} {ms : List Data} :
      j.members = some ms →
      ¬ ms.Pairwise (fun x y => ∀ x' y', x.project k = some x' → y.project k = some y' →
        ¬ x'.Same y') →
      Judge env root false (.unique k) j
  /-- `re(p)` admits the strings the pattern matches, and `format(g)`
  the strings the format reads, by the host's predicates, and each the
  addresses whose spelling its predicate holds of; each admits `""`
  exactly where its predicate holds of it, admits no other kind of
  value, and refuses whatever it does not admit. -/
  | re {p s : String} : host.pattern p s → Judge env root true (.re p) (.str s)
  | reAddr {p : String} {a : Addr} : host.pattern p a.text → Judge env root true (.re p) (.addr a)
  | reNot {p : String} {j : Data} :
      (∀ s, j = .str s → ¬ host.pattern p s) → (∀ a, j = .addr a → ¬ host.pattern p a.text) →
      Judge env root false (.re p) j
  | format {g s : String} : host.format g s → Judge env root true (.format g) (.str s)
  | formatAddr {g : String} {a : Addr} : host.format g a.text → Judge env root true (.format g) (.addr a)
  | formatNot {g : String} {j : Data} :
      (∀ s, j = .str s → ¬ host.format g s) → (∀ a, j = .addr a → ¬ host.format g a.text) →
      Judge env root false (.format g) j
  /-- `parse(g)` admits the strings the host's parser reads whole under
  the grammar `g`, the empty string under none, and refuses every other
  value: a grammar that doesn't compile reads no string, so it admits
  nothing. -/
  | grammar {g s : String} :
      s ≠ "" → (host.tree g s).isSome = true → Judge env root true (.grammar g) (.str s)
  | grammarNot {g : String} {j : Data} :
      (∀ s, j = .str s → s ≠ "" → (host.tree g s).isSome = false) →
      Judge env root false (.grammar g) j
  | any {j : Data} : Judge env root true .any j
  /-- Absence admits every value, as `any` does: it differs from `any`
  in what it generates, and nothing else. -/
  | absent {j : Data} : Judge env root true .absent j
  /-- `_`, a hole no generator filled, admits every value, as `any`
  does: the value is the one that fills it. -/
  | hole {j : Data} : Judge env root true .hole j
  | nil {j : Data} : Judge env root false .nil j
  /-- An atom over an argument outside its domain refuses every value,
  though it stands: only what it meets finds the refusal. -/
  | nothing {j : Data} : Judge env root false .nothing j
  /-- A call the reading could not make, outside its function's domain,
  refuses every value; `vet` reads a document that holds one as an
  error before it judges. -/
  | call {f : Fn} {args : List Val} {j : Data} : Judge env root false (.call f args) j
  /-- A map: every declared key that is present holds its value, and
  holds every declaration of it; a key that is absent is optional in
  every declaration; the spread holds every member, declared or not,
  read under the member's key (`Val.atKey`); a sealed map holds no key
  it does not declare. It refuses a value that is no map, and a map
  that breaks any one of those. -/
  | map {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} :
      (∀ k o v x, (k, o, v) ∈ fs → lookup k jfs = some x → Judge env root true v x) →
      (∀ k o v, (k, o, v) ∈ fs → lookup k jfs = none → o = true) →
      (∀ s, spread = some s → ∀ k x, (k, x) ∈ jfs → Judge env root true (s.atKey k) x) →
      (closed = true → ∀ k x, (k, x) ∈ jfs → ∃ o v, (k, o, v) ∈ fs) →
      Judge env root true (.map fs spread closed) (.map jfs)
  | mapNot {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool} {j : Data} :
      (∀ jfs, j ≠ .map jfs) → Judge env root false (.map fs spread closed) j
  | mapField {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} {k : String} {o : Bool} {v : Val} {x : Data} :
      (k, o, v) ∈ fs → lookup k jfs = some x → Judge env root false v x →
      Judge env root false (.map fs spread closed) (.map jfs)
  | mapMissing {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} {k : String} {o : Bool} {v : Val} :
      (k, o, v) ∈ fs → lookup k jfs = none → o = false →
      Judge env root false (.map fs spread closed) (.map jfs)
  | mapSpread {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} {s : Val} {k : String} {x : Data} :
      spread = some s → (k, x) ∈ jfs → Judge env root false (s.atKey k) x →
      Judge env root false (.map fs spread closed) (.map jfs)
  | mapClosed {fs : List (String × Bool × Val)} {spread : Option Val} {closed : Bool}
      {jfs : List (String × Data)} {k : String} {x : Data} :
      closed = true → (k, x) ∈ jfs → (∀ o v, (k, o, v) ∉ fs) →
      Judge env root false (.map fs spread closed) (.map jfs)
  /-- A list: each of its positions is present and holds its value;
  later elements are allowed, but in a sealed list without a spread,
  whose length is its positions'; the spread holds every element, read
  under the element's position as a string (`namedItems`). It refuses a
  value that is no list, and a list that breaks any one of those. -/
  | list {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data} :
      items.length ≤ xs.length →
      (closed = true → spread = none → xs.length = items.length) →
      (∀ (i : ℕ) (v : Val) (x : Data), items[i]? = some v → xs[i]? = some x →
        Judge env root true v x) →
      (∀ s, spread = some s → ∀ k x, (k, x) ∈ namedItems 0 xs → Judge env root true (s.atKey k) x) →
      Judge env root true (.list items spread closed) (.list xs)
  | listNot {items : List Val} {spread : Option Val} {closed : Bool} {j : Data} :
      (∀ xs, j ≠ .list xs) → Judge env root false (.list items spread closed) j
  | listShort {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data} :
      xs.length < items.length → Judge env root false (.list items spread closed) (.list xs)
  | listLong {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data} :
      closed = true → spread = none → xs.length ≠ items.length →
      Judge env root false (.list items spread closed) (.list xs)
  | listItem {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data}
      {i : ℕ} {v : Val} {x : Data} :
      items[i]? = some v → xs[i]? = some x → Judge env root false v x →
      Judge env root false (.list items spread closed) (.list xs)
  | listSpread {items : List Val} {spread : Option Val} {closed : Bool} {xs : List Data}
      {s : Val} {k : String} {x : Data} :
      spread = some s → (k, x) ∈ namedItems 0 xs → Judge env root false (s.atKey k) x →
      Judge env root false (.list items spread closed) (.list xs)
  /-- A disjunction admits what any arm admits, whatever the arm's
  rank: a rank picks the output, which is no part of admission. It
  refuses what every arm refuses. -/
  | or {arms : List (ℕ × Val)} {r : ℕ} {a : Val} {j : Data} :
      (r, a) ∈ arms → Judge env root true a j → Judge env root true (.or arms) j
  | orNone {arms : List (ℕ × Val)} {j : Data} :
      (∀ r a, (r, a) ∈ arms → Judge env root false a j) → Judge env root false (.or arms) j
  /-- A preference alone admits its value, and what its value's parent
  type admits: `*1` admits `2`, and refuses `1.5` and `"a"`, which
  both refuse. -/
  | pref {r : ℕ} {x : Val} {j : Data} : Judge env root true x j → Judge env root true (.pref r x) j
  | prefSuper {r : ℕ} {x : Val} {j : Data} :
      Judge env root true x.super j → Judge env root true (.pref r x) j
  | prefNone {r : ℕ} {x : Val} {j : Data} :
      Judge env root false x j → Judge env root false x.super j → Judge env root false (.pref r x) j
  /-- A meet admits what both sides admit, and refuses what either
  refuses. -/
  | meet {a b : Val} {j : Data} :
      Judge env root true a j → Judge env root true b j → Judge env root true (.meet a b) j
  | meetLeft {a b : Val} {j : Data} : Judge env root false a j → Judge env root false (.meet a b) j
  | meetRight {a b : Val} {j : Data} : Judge env root false b j → Judge env root false (.meet a b) j
  /-- An alias judges as its declaration judges. A name with no
  declaration, and a path left unread, refuse every value: the answer
  for a reading the definition was not given, which no verdict reaches,
  since `Vet` refuses a document with an undeclared name as an `error`
  and `VetP` reads every path, in `spec/Aontu/Paths.lean`, before it
  judges. -/
  | alias {b : Bool} {n : String} {v : Val} {j : Data} :
      env n = some v → Judge env root b v j → Judge env root b (.alias n) j
  | aliasNone {n : String} {j : Data} : env n = none → Judge env root false (.alias n) j
  | path {p : List Seg} {j : Data} : Judge env root false (.path p) j
  /-- A trial schema tries each branch on the value, as a term is tried,
  and counts those that admit it: `nof(n, c₁, …)` judges as `n` judges
  the count, an integer, and `must(c, m)` as `c` judges the value, which
  is what `nof(1, c)` asks. Each branch judges the value one way or the
  other, so a branch that judges it neither way, a name declared as
  itself alone, leaves the trial unjudged; a count no integer leaf holds
  is refused. -/
  | nof {b : Bool} {n : Val} {cs : List Val} {j : Data} {f : Val → Bool} {k : ℕ} (h : IntegerLeaf k) :
      (∀ c, c ∈ cs → Judge env root (f c) c j) → cs.countP f = k →
      Judge env root b n (.num (.integer ⟨k, h⟩)) → Judge env root b (.nof n cs) j
  | nofBig {n : Val} {cs : List Val} {j : Data} {f : Val → Bool} {k : ℕ} :
      (∀ c, c ∈ cs → Judge env root (f c) c j) → cs.countP f = k → ¬ IntegerLeaf k →
      Judge env root false (.nof n cs) j
  | must {b : Bool} {c : Val} {m : String} {j : Data} :
      Judge env root b c j → Judge env root b (.must c m) j
  /-- A conditional holds the value to the branch its condition picks:
  where `c` admits the value, `when(c, t, e)` judges it as `t` does;
  where `c` refuses it, as `e` does; and an `e` not written admits it. -/
  | whenThen {b : Bool} {c t : Val} {e : Option Val} {j : Data} :
      Judge env root true c j → Judge env root b t j → Judge env root b (.when c t e) j
  | whenElse {b : Bool} {c t e : Val} {j : Data} :
      Judge env root false c j → Judge env root b e j → Judge env root b (.when c t (some e)) j
  | whenPass {c t : Val} {j : Data} :
      Judge env root false c j → Judge env root true (.when c t none) j
  /-- `contains(c, n)` judges a list or a map as `n` judges the number of
  its members `c` admits, an integer, each member tried alone. A scalar
  has no members, so `contains` refuses it, as it refuses a count no
  integer leaf holds. -/
  | contains {b : Bool} {c n : Val} {j : Data} {ms : List Data} {f : Data → Bool} {k : ℕ} (h : IntegerLeaf k) :
      j.members = some ms → (∀ x, x ∈ ms → Judge env root (f x) c x) → ms.countP f = k →
      Judge env root b n (.num (.integer ⟨k, h⟩)) → Judge env root b (.contains c n) j
  | containsNone {c n : Val} {j : Data} : j.members = none → Judge env root false (.contains c n) j
  | containsBig {c n : Val} {j : Data} {ms : List Data} {f : Data → Bool} {k : ℕ} :
      j.members = some ms → (∀ x, x ∈ ms → Judge env root (f x) c x) → ms.countP f = k → ¬ IntegerLeaf k →
      Judge env root false (.contains c n) j
  /-- `rest(t, c₁, …)` holds each member no cover evaluates to `t`. A
  cover applies where its `if`, tried on the whole value, admits it, or
  where it has none, and evaluates a member its `keys` admits by key or
  its `members` admits; each trial answers one way or the other. A
  scalar has no members, so `rest` admits it. -/
  | rest {b : Bool} {t : Val} {cs : List Cover} {j : Data} {ns : List (String × Data)}
      {gc : Cover → Bool} {gk : Cover → String → Bool} {gm : Cover → Data → Bool} {ft : Data → Bool} :
      j.named = some ns →
      (∀ c, c ∈ cs → ∀ v, c.1 = some v → Judge env root (gc c) v j) →
      (∀ c, c ∈ cs → ∀ v, c.2.1 = some v → ∀ k x, (k, x) ∈ ns → Judge env root (gk c k) v (.str k)) →
      (∀ c, c ∈ cs → ∀ v, c.2.2 = some v → ∀ k x, (k, x) ∈ ns → Judge env root (gm c x) v x) →
      (∀ k x, (k, x) ∈ ns → Judge env root (ft x) t x) →
      ns.all (fun m => evaluatedBy cs gc gk gm m.1 m.2 || ft m.2) = b →
      Judge env root b (.rest t cs) j
  | restNone {t : Val} {cs : List Cover} {j : Data} : j.named = none → Judge env root true (.rest t cs) j
  /-- A rider judges as its value: the record it carries decides
  nothing. -/
  | ride {b : Bool} {k : Rider} {v : Val} {r : Record} {j : Data} :
      Judge env root b v j → Judge env root b (.ride k v r) j
  /-- A link judges as its value: the template it carries asks
  something of its target, and nothing of the value. -/
  | link {b : Bool} {v t : Val} {j : Data} :
      Judge env root b v j → Judge env root b (.link v t) j
  /-- A selection on a literal, as a spread's `key` reads one: judged as
  the result of the first arm whose pattern admits the literal's value,
  each pattern before it refusing it; as its default where every
  pattern refuses it; and refusing every value where it has none, as
  `selectArm` chooses. A selection on anything else is made as the
  document is read, or not at all. -/
  | selectArm {b : Bool} {s : Scalar} {arms : List (Val × Val)} {d : Option Val} {i : ℕ}
      {p r : Val} {j : Data} :
      arms[i]? = some (p, r) →
      (∀ (i' : ℕ) (q : Val × Val), i' < i → arms[i']? = some q → Judge env root false q.1 s.data) →
      Judge env root true p s.data → Judge env root b r j →
      Judge env root b (.select (.lit s) arms d) j
  | selectElse {b : Bool} {s : Scalar} {arms : List (Val × Val)} {e : Val} {j : Data} :
      (∀ q, q ∈ arms → Judge env root false q.1 s.data) → Judge env root b e j →
      Judge env root b (.select (.lit s) arms (some e)) j
  | selectNone {s : Scalar} {arms : List (Val × Val)} {j : Data} :
      (∀ q, q ∈ arms → Judge env root false q.1 s.data) →
      Judge env root false (.select (.lit s) arms none) j
  /-- A `key` no spread has read, and a selection on one, refuse every
  value, as a path left unread does: in a spread, `Val.atKey` reads it
  first. -/
  | key {j : Data} : Judge env root false .key j
  /-- A `key(n)` no reading placed refuses every value, as `key` does: the
  reading writes in the key where it knows the position. -/
  | keyUp {n : ℤ} {j : Data} : Judge env root false (.keyUp n) j
  | selectKey {arms : List (Val × Val)} {d : Option Val} {j : Data} :
      Judge env root false (.select .key arms d) j

/-- `j` is an instance of `v`: the trial comes out `true`. -/
abbrev Admits (env : Env) (root : Data) : Val → Data → Prop := Judge env root true

/-- `v` rules `j` out: the trial comes out `false`. -/
abbrev Refuses (env : Env) (root : Data) : Val → Data → Prop := Judge env root false

/-- `j` is an instance of `v` under the declarations `env`: `j` is a
value, taken whole, so that it is its own root. This is the question
`aontu vet` answers. A Lean `Data` that is no value, a map that gives
one key twice, is no instance of anything, so it is never a witness. -/
abbrev Instance (env : Env) (v : Val) (j : Data) : Prop := j.WellFormed ∧ Admits env j v j

/-- Two predicates that agree on a list count alike. -/
theorem countP_congr {α : Type} {p q : α → Bool} :
    ∀ {l : List α}, (∀ x, x ∈ l → p x = q x) → l.countP p = l.countP q
  | [], _ => rfl
  | x :: l, h => by
    simp only [List.countP_cons, h x (List.mem_cons_self),
      countP_congr fun y hy => h y (List.mem_cons_of_mem x hy)]

/-- A value judges a datum one way at most: no value both admits and
refuses it. A judgement that holds is therefore the judgement. -/
theorem judge_unique {env : Env} {root : Data} {b : Bool} {v : Val} {j : Data}
    (h : Judge env root b v j) : ∀ {b' : Bool}, Judge env root b' v j → b = b' := by
  induction h with
  | integer | float | biginteger | bigdecimal | number | anyString | boolean | mapKind | listKind | pathKind
  | typedKind =>
    intro b' h'; cases h' <;> first | rfl | (rename_i hn; exact absurd rfl (hn _))
  | integerNot hn | floatNot hn | bigintegerNot hn | bigdecimalNot hn | numberNot hn | anyStringNot hn | booleanNot hn | mapKindNot hn | listKindNot hn | pathKindNot hn
  | typedKindNot hn =>
    intro b' h'; cases h' <;> first | rfl | exact absurd rfl (hn _)
  | min h | max h | above h | beneath h =>
    intro b' h'; cases h' <;> first | rfl | (rename_i hn _ _ _; exact absurd h (hn _ _ rfl rfl))
  | minStr h | maxStr h | aboveStr h | beneathStr h =>
    intro b' h'; cases h' <;> first | rfl | (rename_i _ hn _ _; exact absurd h (hn _ _ rfl rfl))
  | minAddr h | maxAddr h | aboveAddr h | beneathAddr h =>
    intro b' h'; cases h' <;> first | rfl | (rename_i _ _ hn _; exact absurd h (hn _ _ rfl rfl))
  | minTyped h | maxTyped h | aboveTyped h | beneathTyped h =>
    intro b' h'; cases h' <;> first
      | rfl
      | (rename_i _ _ _ hn; rw [hn _ _ _ rfl rfl] at h; exact nomatch h)
  | minNot hn hs ha ht | maxNot hn hs ha ht | aboveNot hn hs ha ht | beneathNot hn hs ha ht =>
    intro b' h'; cases h' <;> first
      | rfl
      | (rename_i h; exact absurd h (hn _ _ rfl rfl))
      | (rename_i h; exact absurd h (hs _ _ rfl rfl))
      | (rename_i h; exact absurd h (ha _ _ rfl rfl))
      | (rename_i h; rw [ht _ _ _ rfl rfl] at h; exact nomatch h)
  | string hs => intro b' h'; cases h' with
    | string _ => rfl
    | stringNot hn => exact absurd (hn _ rfl) hs
  | stringNot hn => intro b' h'; cases h' with
    | string hs => exact absurd (hn _ rfl) hs
    | stringNot _ => rfl
  | num => intro b' h'; cases h' with
    | num => rfl
    | litNot hn => exact absurd rfl hn
  | str => intro b' h'; cases h' with
    | str => rfl
    | litNot hn => exact absurd rfl hn
  | bool => intro b' h'; cases h' with
    | bool => rfl
    | litNot hn => exact absurd rfl hn
  | null => intro b' h'; cases h' with
    | null => rfl
    | litNot hn => exact absurd rfl hn
  | typed => intro b' h'; cases h' with
    | typed => rfl
    | litNot hn => exact absurd rfl hn
  | @litNot s j hn => intro b' h'; cases h' with
    | num | str | bool | null | typed => exact absurd rfl hn
    | litNot _ => rfl
  | addr h => intro b' h'; cases h' with
    | addr _ => rfl
    | addrNot hn => exact absurd h (hn _ rfl)
  | addrNot hn => intro b' h'; cases h' with
    | addr h => exact absurd h (hn _ rfl)
    | addrNot _ => rfl
  | neq h => intro b' h'; cases h' with
    | neq _ => rfl
    | neqNot hn _ _ =>
      obtain ⟨v, hv, hvn⟩ := hn _ rfl
      obtain ⟨n, rfl, hnx⟩ := h v hv
      exact absurd (hvn n rfl) hnx
  | neqStr h => intro b' h'; cases h' with
    | neqStr _ => rfl
    | neqNot _ hn _ =>
      obtain ⟨v, hv, hvt⟩ := hn _ rfl
      obtain ⟨t, rfl, hts⟩ := h v hv
      exact absurd (hvt t rfl) hts
  | neqTyped h => intro b' h'; cases h' with
    | neqTyped _ => rfl
    | neqNot _ _ hn =>
      obtain ⟨v, hv, hvc⟩ := hn _ _ rfl
      obtain ⟨c, rfl, hcs⟩ := h v hv
      exact absurd (hvc c rfl) hcs
  | neqNot hn hs ht => intro b' h'; cases h' with
    | neq h =>
      obtain ⟨v, hv, hvn⟩ := hn _ rfl
      obtain ⟨n, rfl, hnx⟩ := h v hv
      exact absurd (hvn n rfl) hnx
    | neqStr h =>
      obtain ⟨v, hv, hvt⟩ := hs _ rfl
      obtain ⟨t, rfl, hts⟩ := h v hv
      exact absurd (hvt t rfl) hts
    | neqTyped h =>
      obtain ⟨v, hv, hvc⟩ := ht _ _ rfl
      obtain ⟨c, rfl, hcs⟩ := h v hv
      exact absurd (hvc c rfl) hcs
    | neqNot _ _ _ => rfl
  | mulof hp hm => intro b' h'; cases h' with
    | mulof _ _ => rfl
    | mulofNot hn => exact absurd hm (hn _ rfl hp)
  | mulofNot hn => intro b' h'; cases h' with
    | mulof hp hm => exact absurd hm (hn _ rfl hp)
    | mulofNot _ => rfl
  | len h hu hs _ ih => intro b' h'; cases h' with
    | len h' _ hs' hc' => rw [hs] at hs'; cases hs'; exact ih hc'
    | lenNone hs' => rw [hs] at hs'; cases hs'
    | lenBig hs' hn => rw [hs] at hs'; cases hs'; exact absurd h hn
    | lenOut hu' => rw [hu] at hu'; cases hu'
  | lenNone hs => intro b' h'; cases h' with
    | len _ _ hs' _ => rw [hs] at hs'; cases hs'
    | lenNone _ => rfl
    | lenBig _ _ => rfl
    | lenOut _ => rfl
  | lenBig hs hn => intro b' h'; cases h' with
    | len h _ hs' _ => rw [hs] at hs'; cases hs'; exact absurd h hn
    | lenNone _ => rfl
    | lenBig _ _ => rfl
    | lenOut _ => rfl
  | lenOut hu => intro b' h'; cases h' with
    | len _ hu' _ _ => rw [hu] at hu'; cases hu'
    | lenNone _ => rfl
    | lenBig _ _ => rfl
    | lenOut _ => rfl
  | unique hm h1 h2 => intro b' h'; cases h' with
    | unique _ _ _ => rfl
    | uniqueNone hm' => rw [hm] at hm'; cases hm'
    | uniqueBare hm' hx hp =>
      rw [hm] at hm'; cases hm'
      have := h1 _ hx
      rw [hp] at this
      cases this
    | uniqueDup hm' hnp => rw [hm] at hm'; cases hm'; exact absurd h2 hnp
  | uniqueNone hm => intro b' h'; cases h' with
    | unique hm' _ _ => rw [hm] at hm'; cases hm'
    | uniqueNone _ => rfl
    | uniqueBare _ _ _ => rfl
    | uniqueDup _ _ => rfl
  | uniqueBare hm hx hp => intro b' h'; cases h' with
    | unique hm' h1 _ =>
      rw [hm] at hm'; cases hm'
      have := h1 _ hx
      rw [hp] at this
      cases this
    | uniqueNone _ => rfl
    | uniqueBare _ _ _ => rfl
    | uniqueDup _ _ => rfl
  | uniqueDup hm hnp => intro b' h'; cases h' with
    | unique hm' _ h2 => rw [hm] at hm'; cases hm'; exact absurd h2 hnp
    | uniqueNone _ => rfl
    | uniqueBare _ _ _ => rfl
    | uniqueDup _ _ => rfl
  | re h => intro b' h'; cases h' with
    | re _ => rfl
    | reNot hn _ => exact absurd h (hn _ rfl)
  | reAddr h => intro b' h'; cases h' with
    | reAddr _ => rfl
    | reNot _ hn => exact absurd h (hn _ rfl)
  | reNot hn ha => intro b' h'; cases h' with
    | re h => exact absurd h (hn _ rfl)
    | reAddr h => exact absurd h (ha _ rfl)
    | reNot _ _ => rfl
  | format h => intro b' h'; cases h' with
    | format _ => rfl
    | formatNot hn _ => exact absurd h (hn _ rfl)
  | formatAddr h => intro b' h'; cases h' with
    | formatAddr _ => rfl
    | formatNot _ hn => exact absurd h (hn _ rfl)
  | formatNot hn ha => intro b' h'; cases h' with
    | format h => exact absurd h (hn _ rfl)
    | formatAddr h => exact absurd h (ha _ rfl)
    | formatNot _ _ => rfl
  | grammar hs ht => intro b' h'; cases h' with
    | grammar _ _ => rfl
    | grammarNot hn => exact absurd ht (by rw [hn _ rfl hs]; decide)
  | grammarNot hn => intro b' h'; cases h' with
    | grammar hs ht => exact absurd ht (by rw [hn _ rfl hs]; decide)
    | grammarNot _ => rfl
  | any => intro b' h'; cases h' with
    | any => rfl
  | absent => intro b' h'; cases h' with
    | absent => rfl
  | hole => intro b' h'; cases h' with
    | hole => rfl
  | nil => intro b' h'; cases h' with
    | nil => rfl
  | nothing => intro b' h'; cases h' with
    | nothing => rfl
  | call => intro b' h'; cases h' with
    | call => rfl
  | map h1 h2 h3 h4 ih1 ih3 => intro b' h'; cases h' with
    | map _ _ _ _ => rfl
    | mapNot hn => exact absurd rfl (hn _)
    | mapField hm hx hr => exact nomatch ih1 _ _ _ _ hm hx hr
    | mapMissing hm hx ho => rw [h2 _ _ _ hm hx] at ho; cases ho
    | mapSpread hs hm hr => exact nomatch ih3 _ hs _ _ hm hr
    | mapClosed hc hm hn =>
      obtain ⟨o, v, hv⟩ := h4 hc _ _ hm
      exact absurd hv (hn o v)
  | mapNot hn => intro b' h'; cases h' with
    | map _ _ _ _ => exact absurd rfl (hn _)
    | mapNot _ => rfl
    | mapField _ _ _ => exact absurd rfl (hn _)
    | mapMissing _ _ _ => exact absurd rfl (hn _)
    | mapSpread _ _ _ => exact absurd rfl (hn _)
    | mapClosed _ _ _ => exact absurd rfl (hn _)
  | mapField hm hx _ ih => intro b' h'; cases h' with
    | map h1 _ _ _ => exact nomatch ih (h1 _ _ _ _ hm hx)
    | mapNot hn => exact absurd rfl (hn _)
    | mapField _ _ _ | mapMissing _ _ _ | mapSpread _ _ _ | mapClosed _ _ _ => rfl
  | mapMissing hm hx ho => intro b' h'; cases h' with
    | map _ h2 _ _ => rw [h2 _ _ _ hm hx] at ho; cases ho
    | mapNot hn => exact absurd rfl (hn _)
    | mapField _ _ _ | mapMissing _ _ _ | mapSpread _ _ _ | mapClosed _ _ _ => rfl
  | mapSpread hs hm _ ih => intro b' h'; cases h' with
    | map _ _ h3 _ => exact nomatch ih (h3 _ hs _ _ hm)
    | mapNot hn => exact absurd rfl (hn _)
    | mapField _ _ _ | mapMissing _ _ _ | mapSpread _ _ _ | mapClosed _ _ _ => rfl
  | mapClosed hc hm hn => intro b' h'; cases h' with
    | map _ _ _ h4 =>
      obtain ⟨o, v, hv⟩ := h4 hc _ _ hm
      exact absurd hv (hn o v)
    | mapNot hn' => exact absurd rfl (hn' _)
    | mapField _ _ _ | mapMissing _ _ _ | mapSpread _ _ _ | mapClosed _ _ _ => rfl
  | list h1 h2 h3 h4 ih3 ih4 => intro b' h'; cases h' with
    | list _ _ _ _ => rfl
    | listNot hn => exact absurd rfl (hn _)
    | listShort hl => exact absurd h1 (Nat.not_le_of_lt hl)
    | listLong hc hs hl => exact absurd (h2 hc hs) hl
    | listItem hv hx hr => exact nomatch ih3 _ _ _ hv hx hr
    | listSpread hs hx hr => exact nomatch ih4 _ hs _ _ hx hr
  | listNot hn => intro b' h'; cases h' with
    | list _ _ _ _ => exact absurd rfl (hn _)
    | listNot _ => rfl
    | listShort _ => exact absurd rfl (hn _)
    | listLong _ _ _ => exact absurd rfl (hn _)
    | listItem _ _ _ => exact absurd rfl (hn _)
    | listSpread _ _ _ => exact absurd rfl (hn _)
  | listShort hl => intro b' h'; cases h' with
    | list h1 _ _ _ => exact absurd h1 (Nat.not_le_of_lt hl)
    | listNot hn => exact absurd rfl (hn _)
    | listShort _ | listLong _ _ _ | listItem _ _ _ | listSpread _ _ _ => rfl
  | listLong hc hs hl => intro b' h'; cases h' with
    | list _ h2 _ _ => exact absurd (h2 hc hs) hl
    | listNot hn => exact absurd rfl (hn _)
    | listShort _ | listLong _ _ _ | listItem _ _ _ | listSpread _ _ _ => rfl
  | listItem hv hx _ ih => intro b' h'; cases h' with
    | list _ _ h3 _ => exact nomatch ih (h3 _ _ _ hv hx)
    | listNot hn => exact absurd rfl (hn _)
    | listShort _ | listLong _ _ _ | listItem _ _ _ | listSpread _ _ _ => rfl
  | listSpread hs hx _ ih => intro b' h'; cases h' with
    | list _ _ _ h4 => exact nomatch ih (h4 _ hs _ _ hx)
    | listNot hn => exact absurd rfl (hn _)
    | listShort _ | listLong _ _ _ | listItem _ _ _ | listSpread _ _ _ => rfl
  | or hm _ ih => intro b' h'; cases h' with
    | or _ _ => rfl
    | orNone hall => exact nomatch ih (hall _ _ hm)
  | orNone _ ih => intro b' h'; cases h' with
    | or hm ha => exact nomatch ih _ _ hm ha
    | orNone _ => rfl
  | pref _ ih => intro b' h'; cases h' with
    | pref _ | prefSuper _ => rfl
    | prefNone hx _ => exact nomatch ih hx
  | prefSuper _ ih => intro b' h'; cases h' with
    | pref _ | prefSuper _ => rfl
    | prefNone _ hs => exact nomatch ih hs
  | prefNone _ _ ihx ihs => intro b' h'; cases h' with
    | pref hx => exact nomatch ihx hx
    | prefSuper hs => exact nomatch ihs hs
    | prefNone _ _ => rfl
  | meet _ _ iha ihb => intro b' h'; cases h' with
    | meet _ _ => rfl
    | meetLeft ha => exact nomatch iha ha
    | meetRight hb => exact nomatch ihb hb
  | meetLeft _ iha => intro b' h'; cases h' with
    | meet ha _ => exact nomatch iha ha
    | meetLeft _ | meetRight _ => rfl
  | meetRight _ ihb => intro b' h'; cases h' with
    | meet _ hb => exact nomatch ihb hb
    | meetLeft _ | meetRight _ => rfl
  | alias he _ ih => intro b' h'; cases h' with
    | alias he' hv => rw [he] at he'; cases he'; exact ih hv
    | aliasNone he' => rw [he] at he'; cases he'
  | aliasNone he => intro b' h'; cases h' with
    | alias he' _ => rw [he] at he'; cases he'
    | aliasNone _ => rfl
  | path => intro b' h'; cases h' with
    | path => rfl
  | @nof _ _ cs _ f k h _ hk _ ihf ihn => intro b' h'; cases h' with
    | @nof _ _ _ _ f' k' h' hf' hk' hn' =>
      have hkk : k = k' := by rw [← hk, ← hk']; exact countP_congr fun c hc => ihf c hc (hf' c hc)
      subst hkk
      exact ihn hn'
    | @nofBig _ _ _ f' k' hf' hk' hbig =>
      have hkk : k = k' := by rw [← hk, ← hk']; exact countP_congr fun c hc => ihf c hc (hf' c hc)
      subst hkk
      exact absurd h hbig
  | @nofBig _ cs _ f k _ hk hbig ihf => intro b' h'; cases h' with
    | @nof _ _ _ _ f' k' h' hf' hk' _ =>
      have hkk : k = k' := by rw [← hk, ← hk']; exact countP_congr fun c hc => ihf c hc (hf' c hc)
      subst hkk
      exact absurd h' hbig
    | nofBig _ _ _ => rfl
  | must _ ih => intro b' h'; cases h' with
    | must h => exact ih h
  | whenThen _ _ ihc iht => intro b' h'; cases h' with
    | whenThen _ ht' => exact iht ht'
    | whenElse hc' _ => exact nomatch ihc hc'
    | whenPass hc' => exact nomatch ihc hc'
  | whenElse _ _ ihc ihe => intro b' h'; cases h' with
    | whenThen hc' _ => exact nomatch ihc hc'
    | whenElse _ he' => exact ihe he'
  | whenPass _ ihc => intro b' h'; cases h' with
    | whenThen hc' _ => exact nomatch ihc hc'
    | whenPass _ => rfl
  | @contains _ _ _ _ ms f k h hm hf hk _ ihf ihn => intro b' h'; cases h' with
    | @contains _ _ _ _ ms' f' k' h' hm' hf' hk' hn' =>
      rw [hm] at hm'; cases hm'
      have hkk : k = k' := by rw [← hk, ← hk']; exact countP_congr fun x hx => ihf x hx (hf' x hx)
      subst hkk
      exact ihn hn'
    | containsNone hm' => rw [hm] at hm'; cases hm'
    | @containsBig _ _ _ ms' f' k' hm' hf' hk' hbig =>
      rw [hm] at hm'; cases hm'
      have hkk : k = k' := by rw [← hk, ← hk']; exact countP_congr fun x hx => ihf x hx (hf' x hx)
      subst hkk
      exact absurd h hbig
  | containsNone hm => intro b' h'; cases h' with
    | contains _ hm' _ _ _ => rw [hm] at hm'; cases hm'
    | containsNone _ => rfl
    | containsBig _ _ _ _ => rfl
  | @containsBig _ _ _ ms f k hm hf hk hbig ihf => intro b' h'; cases h' with
    | @contains _ _ _ _ ms' f' k' h' hm' hf' hk' _ =>
      rw [hm] at hm'; cases hm'
      have hkk : k = k' := by rw [← hk, ← hk']; exact countP_congr fun x hx => ihf x hx (hf' x hx)
      subst hkk
      exact absurd h' hbig
    | containsNone _ => rfl
    | containsBig _ _ _ _ => rfl
  | @rest _ _ cs _ ns gc gk gm ft hm hc hk hmm hft hb ihc ihk ihm ihft => intro b' h'; cases h' with
    | @rest _ _ _ _ ns' gc' gk' gm' ft' hm' hc' hk' hmm' hft' hb' =>
      rw [hm] at hm'; cases hm'
      rw [← hb, ← hb']
      apply all_congr
      intro m hmem
      rw [evaluatedBy_congr (fun c hcs v hv => ihc c hcs v hv (hc' c hcs v hv))
        (fun c hcs v hv => ihk c hcs v hv m.1 m.2 hmem (hk' c hcs v hv m.1 m.2 hmem))
        (fun c hcs v hv => ihm c hcs v hv m.1 m.2 hmem (hmm' c hcs v hv m.1 m.2 hmem)),
        ihft m.1 m.2 hmem (hft' m.1 m.2 hmem)]
    | restNone hm' => rw [hm] at hm'; cases hm'
  | restNone hm => intro b' h'; cases h' with
    | rest hm' _ _ _ _ _ => rw [hm] at hm'; cases hm'
    | restNone _ => rfl
  | ride _ ih => intro b' h'; cases h' with
    | ride h' => exact ih h'
  | link _ ih => intro b' h'; cases h' with
    | link h' => exact ih h'
  | @selectArm _ _ _ _ i _ _ _ hi _ _ _ ihpre ihp ihr => intro b' h'; cases h' with
    | @selectArm _ _ _ _ i' _ _ _ hi' hpre' hp' hr' =>
      rcases Nat.lt_trichotomy i i' with hlt | heq | hgt
      · exact nomatch ihp (hpre' i _ hlt hi)
      · subst heq
        rw [hi] at hi'
        cases hi'
        exact ihr hr'
      · exact nomatch ihpre i' _ hgt hi' hp'
    | selectElse hall _ => exact nomatch ihp (hall _ (List.mem_of_getElem? hi))
    | selectNone hall => exact nomatch ihp (hall _ (List.mem_of_getElem? hi))
  | selectElse _ _ ihall ihe => intro b' h'; cases h' with
    | selectArm hi _ hp _ => exact nomatch ihall _ (List.mem_of_getElem? hi) hp
    | selectElse _ he' => exact ihe he'
  | selectNone _ ihall => intro b' h'; cases h' with
    | selectArm hi _ hp _ => exact nomatch ihall _ (List.mem_of_getElem? hi) hp
    | selectNone _ => rfl
  | key => intro b' h'; cases h' with
    | key => rfl
  | keyUp => intro b' h'; cases h' with
    | keyUp => rfl
  | selectKey => intro b' h'; cases h' with
    | selectKey => rfl

/-- One step of rebuilding a judgement from its premises: the first rule
of `Judge` whose premises the context holds, for an induction over
`Judge` that changes what no rule reads. -/
macro "judge_rebuild" : tactic => `(tactic| first
    | (apply Judge.integer <;> assumption)
    | (apply Judge.integerNot <;> assumption)
    | (apply Judge.float <;> assumption)
    | (apply Judge.floatNot <;> assumption)
    | (apply Judge.biginteger <;> assumption)
    | (apply Judge.bigintegerNot <;> assumption)
    | (apply Judge.bigdecimal <;> assumption)
    | (apply Judge.bigdecimalNot <;> assumption)
    | (apply Judge.number <;> assumption)
    | (apply Judge.numberNot <;> assumption)
    | (apply Judge.string <;> assumption)
    | (apply Judge.stringNot <;> assumption)
    | (apply Judge.anyString <;> assumption)
    | (apply Judge.anyStringNot <;> assumption)
    | (apply Judge.boolean <;> assumption)
    | (apply Judge.booleanNot <;> assumption)
    | (apply Judge.mapKind <;> assumption)
    | (apply Judge.mapKindNot <;> assumption)
    | (apply Judge.listKind <;> assumption)
    | (apply Judge.listKindNot <;> assumption)
    | (apply Judge.pathKind <;> assumption)
    | (apply Judge.pathKindNot <;> assumption)
    | (apply Judge.typedKind <;> assumption)
    | (apply Judge.typedKindNot <;> assumption)
    | (apply Judge.num <;> assumption)
    | (apply Judge.str <;> assumption)
    | (apply Judge.bool <;> assumption)
    | (apply Judge.null <;> assumption)
    | (apply Judge.typed <;> assumption)
    | (apply Judge.litNot <;> assumption)
    | (apply Judge.addr <;> assumption)
    | (apply Judge.addrNot <;> assumption)
    | (apply Judge.min <;> assumption)
    | (apply Judge.minStr <;> assumption)
    | (apply Judge.minAddr <;> assumption)
    | (apply Judge.minTyped <;> assumption)
    | (apply Judge.minNot <;> assumption)
    | (apply Judge.max <;> assumption)
    | (apply Judge.maxStr <;> assumption)
    | (apply Judge.maxAddr <;> assumption)
    | (apply Judge.maxTyped <;> assumption)
    | (apply Judge.maxNot <;> assumption)
    | (apply Judge.above <;> assumption)
    | (apply Judge.aboveStr <;> assumption)
    | (apply Judge.aboveAddr <;> assumption)
    | (apply Judge.aboveTyped <;> assumption)
    | (apply Judge.aboveNot <;> assumption)
    | (apply Judge.beneath <;> assumption)
    | (apply Judge.beneathStr <;> assumption)
    | (apply Judge.beneathAddr <;> assumption)
    | (apply Judge.beneathTyped <;> assumption)
    | (apply Judge.beneathNot <;> assumption)
    | (apply Judge.neq <;> assumption)
    | (apply Judge.neqStr <;> assumption)
    | (apply Judge.neqTyped <;> assumption)
    | (apply Judge.neqNot <;> assumption)
    | (apply Judge.mulof <;> assumption)
    | (apply Judge.mulofNot <;> assumption)
    | (apply Judge.len <;> assumption)
    | (apply Judge.lenNone <;> assumption)
    | (apply Judge.lenBig <;> assumption)
    | (apply Judge.lenOut <;> assumption)
    | (apply Judge.unique <;> assumption)
    | (apply Judge.uniqueNone <;> assumption)
    | (apply Judge.uniqueBare <;> assumption)
    | (apply Judge.uniqueDup <;> assumption)
    | (apply Judge.re <;> assumption)
    | (apply Judge.reAddr <;> assumption)
    | (apply Judge.reNot <;> assumption)
    | (apply Judge.format <;> assumption)
    | (apply Judge.formatAddr <;> assumption)
    | (apply Judge.formatNot <;> assumption)
    | (apply Judge.grammar <;> assumption)
    | (apply Judge.grammarNot <;> assumption)
    | (apply Judge.any <;> assumption)
    | (apply Judge.absent <;> assumption)
    | (apply Judge.hole <;> assumption)
    | (apply Judge.nil <;> assumption)
    | (apply Judge.nothing <;> assumption)
    | (apply Judge.map <;> assumption)
    | (apply Judge.mapNot <;> assumption)
    | (apply Judge.mapField <;> assumption)
    | (apply Judge.mapMissing <;> assumption)
    | (apply Judge.mapSpread <;> assumption)
    | (apply Judge.mapClosed <;> assumption)
    | (apply Judge.list <;> assumption)
    | (apply Judge.listNot <;> assumption)
    | (apply Judge.listShort <;> assumption)
    | (apply Judge.listLong <;> assumption)
    | (apply Judge.listItem <;> assumption)
    | (apply Judge.listSpread <;> assumption)
    | (apply Judge.or <;> assumption)
    | (apply Judge.orNone <;> assumption)
    | (apply Judge.pref <;> assumption)
    | (apply Judge.prefSuper <;> assumption)
    | (apply Judge.prefNone <;> assumption)
    | (apply Judge.meet <;> assumption)
    | (apply Judge.meetLeft <;> assumption)
    | (apply Judge.meetRight <;> assumption)
    | (apply Judge.alias <;> assumption)
    | (apply Judge.aliasNone <;> assumption)
    | (apply Judge.path <;> assumption)
    | (apply Judge.nof <;> assumption)
    | (apply Judge.nofBig <;> assumption)
    | (apply Judge.must <;> assumption)
    | (apply Judge.whenThen <;> assumption)
    | (apply Judge.whenElse <;> assumption)
    | (apply Judge.whenPass <;> assumption)
    | (apply Judge.contains <;> assumption)
    | (apply Judge.containsNone <;> assumption)
    | (apply Judge.containsBig <;> assumption)
    | (apply Judge.rest <;> assumption)
    | (apply Judge.restNone <;> assumption)
    | (apply Judge.ride <;> assumption)
    | (apply Judge.link <;> assumption)
    | (apply Judge.selectArm <;> assumption)
    | (apply Judge.selectElse <;> assumption)
    | (apply Judge.selectNone <;> assumption)
    | (apply Judge.key <;> assumption)
    | (apply Judge.keyUp <;> assumption)
    | (apply Judge.selectKey <;> assumption)
    | exact Judge.call)

/-- No rule reads `root`: a judgement under one root is a judgement under
any, so `root` rides the relation and decides nothing. -/
theorem judge_root {env : Env} {r r' : Data} {b : Bool} {v : Val} {j : Data}
    (h : Judge env r b v j) : Judge env r' b v j := by
  induction h <;> judge_rebuild

/-- The judgement a term's trial comes out: the computed answer `c` is the
judgement `b` exactly when the two agree. -/
theorem Judge.toIff {env : Env} {root : Data} {c : Bool} {v : Val} {j : Data}
    (h : Judge env root c v j) {b : Bool} : c = b ↔ Judge env root b v j :=
  ⟨fun e => e ▸ h, fun h' => judge_unique h h'⟩

/-- A rider judges every datum as its value does. -/
theorem judge_ride_iff {env : Env} {root : Data} {b : Bool} {k : Rider} {v : Val} {r : Record}
    {j : Data} : Judge env root b (.ride k v r) j ↔ Judge env root b v j :=
  ⟨fun h => by cases h with | ride h => exact h, .ride⟩

/-- A link judges every datum as its value does. -/
theorem judge_link_iff {env : Env} {root : Data} {b : Bool} {v t : Val}
    {j : Data} : Judge env root b (.link v t) j ↔ Judge env root b v j :=
  ⟨fun h => by cases h with | link h => exact h, .link⟩

/-- The marks a template carries around it judge nothing, so dropping
them leaves the term judging every datum as it did. -/
theorem judge_dropMarks_iff {env : Env} {root : Data} (v : Val) :
    ∀ {b : Bool} {j : Data}, Judge env root b v.dropMarks j ↔ Judge env root b v j := by
  induction v using Val.dropMarks.induct with
  | case1 v r ih => intro b j; simp only [Val.dropMarks]; rw [ih, judge_ride_iff]
  | case2 v r ih => intro b j; simp only [Val.dropMarks]; rw [ih, judge_ride_iff]
  | case3 k v r hk1 hk2 ih =>
    intro b j
    rw [Val.dropMarks.eq_3 k v r hk1 hk2, judge_ride_iff, judge_ride_iff, ih]
  | case4 v t ih => intro b j; simp only [Val.dropMarks]; rw [judge_link_iff, judge_link_iff, ih]
  | case5 a c iha ihc =>
    intro b j
    simp only [Val.dropMarks]
    constructor
    · intro h
      cases h with
      | meet ha hc => exact .meet (iha.mp ha) (ihc.mp hc)
      | meetLeft ha => exact .meetLeft (iha.mp ha)
      | meetRight hc => exact .meetRight (ihc.mp hc)
    · intro h
      cases h with
      | meet ha hc => exact .meet (iha.mpr ha) (ihc.mpr hc)
      | meetLeft ha => exact .meetLeft (iha.mpr ha)
      | meetRight hc => exact .meetRight (ihc.mpr hc)
  | case6 r a ih =>
    intro b j
    simp only [Val.dropMarks]
    constructor
    · intro h
      cases h with
      | or hm ha =>
        simp only [List.mem_singleton, Prod.mk.injEq] at hm
        obtain ⟨rfl, rfl⟩ := hm
        exact .or (List.mem_singleton.mpr rfl) (ih.mp ha)
      | orNone hall =>
        refine .orNone fun r' a' hm => ?_
        simp only [List.mem_singleton, Prod.mk.injEq] at hm
        obtain ⟨rfl, rfl⟩ := hm
        exact ih.mp (hall _ _ (List.mem_singleton.mpr rfl))
    · intro h
      cases h with
      | or hm ha =>
        simp only [List.mem_singleton, Prod.mk.injEq] at hm
        obtain ⟨rfl, rfl⟩ := hm
        exact .or (List.mem_singleton.mpr rfl) (ih.mpr ha)
      | orNone hall =>
        refine .orNone fun r' a' hm => ?_
        simp only [List.mem_singleton, Prod.mk.injEq] at hm
        obtain ⟨rfl, rfl⟩ := hm
        exact ih.mpr (hall _ _ (List.mem_singleton.mpr rfl))
  | case7 v h1 h2 h3 h4 h5 h6 => intro b j; rw [Val.dropMarks.eq_7 v h1 h2 h3 h4 h5 h6]

theorem admits_dropMarks_iff {env : Env} {root : Data} {v : Val} {j : Data} :
    Admits env root v.dropMarks j ↔ Admits env root v j := judge_dropMarks_iff v

end Aontu
