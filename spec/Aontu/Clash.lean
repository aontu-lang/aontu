import Aontu.Syntax

/-!
# A seal lifted and set in one meet

A bare `open()` lifts every seal at its place, and a `close` sets one.
A meet that writes both says nothing either could mean, so the language
reads it as a conflict where it stands, as `1 & 2` is: an error at a
place of its own, and in a disjunction only the arm that holds it fails
(ruling 97 of §7 of `sketch/DEFINITION.0.md`).

The rule reads what one meet writes, so it is the reader's, as the
reading of `|` and `*` is (`Aontu.Syntax`), and the reader carries it
into the terms: the whole meet is `nil`, the `nil` a meet makes of a
conflict. Only the operands of one written meet clash, a meet in
parentheses among them read through. A seal that arrives another way
is still lifted: two maps' members at one key, a spread's template over
a member, and a name or a path, which meets the terms beside it only
once it is read.

`Val.readSeals` is that reading of a term the text spells out, where a
sealed map or list is one `close` is written around. A list an arm reads
as its own length is the same term with no `close` written, which only
the text tells apart, so a reader of text decides the clash of the text.
-/

namespace Aontu

/-- The operands of a meet that may be a directive, as its text writes
them: the terms its `&` joins, a meet in parentheses read through, and
through a link and an output annotation, which are written as meets too
(`relate(t) & v` and `v & gen(r)`). -/
def Val.operands : Val → List Val
  | .meet a b => a.operands ++ b.operands
  | .link v _ => v.operands
  | .ride .gen v _ => v.operands
  | v => [v]

/-- Whether a term is a bare `open()`. -/
def Val.bareOpen : Val → Bool
  | .ride .lifts .any [] => true
  | _ => false

/-- Whether a term is written with `close`: a bare `close()`, the map
or list a `close` seals, or the term one is written around. -/
def Val.closeWritten : Val → Bool
  | .ride .seals .any [] => true
  | .ride (.sealed true) _ [] => true
  | .map _ _ true => true
  | .list _ _ true => true
  | _ => false

/-- Whether a meet writes a bare `open()` beside a `close` among its
operands (ruling 97). -/
def Val.sealClash (v : Val) : Bool :=
  v.operands.any Val.bareOpen && v.operands.any Val.closeWritten

mutual
/-- A term as the reader reads its text: each meet that writes a bare
`open()` beside a `close` is `nil`, wherever it stands (ruling 97). -/
def Val.readSeals : Val → Val
  | .meet a b => if (Val.meet a b).sealClash then .nil else .meet a.readSeals b.readSeals
  | .len c => .len c.readSeals
  | .map fs spread closed => .map (readSealsFields fs) (readSealsSpread spread) closed
  | .list items spread closed => .list (readSealsItems items) (readSealsSpread spread) closed
  | .or arms => .or (readSealsArms arms)
  | .pref r x => .pref r x.readSeals
  | .nof n cs => .nof n.readSeals (readSealsItems cs)
  | .must c m => .must c.readSeals m
  | .when c t e => .when c.readSeals t.readSeals (readSealsSpread e)
  | .contains c n => .contains c.readSeals n.readSeals
  | .rest t cs => .rest t.readSeals (readSealsCovers cs)
  | .select s arms d => .select s.readSeals (readSealsPairs arms) (readSealsSpread d)
  | .filter s c => .filter s.readSeals c.readSeals
  | .ride k v r => .ride k v.readSeals r
  | .link v t => .link v.readSeals t.readSeals
  | .call f args => .call f (readSealsItems args)
  | v => v

def readSealsFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.readSeals) :: readSealsFields fs

def readSealsItems : List Val → List Val
  | [] => []
  | v :: vs => v.readSeals :: readSealsItems vs

def readSealsSpread : Option Val → Option Val
  | none => none
  | some s => some s.readSeals

def readSealsArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.readSeals) :: readSealsArms arms

def readSealsPairs : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.readSeals, r.readSeals) :: readSealsPairs ps

def readSealsCovers : List (Option Val × Option Val × Option Val) →
    List (Option Val × Option Val × Option Val)
  | [] => []
  | (a, b, c) :: cs => (readSealsSpread a, readSealsSpread b, readSealsSpread c) :: readSealsCovers cs
end

/-- A meet that clashes reads as `nil`. -/
theorem Val.readSeals_of_clash {a b : Val} (h : (Val.meet a b).sealClash = true) :
    (Val.meet a b).readSeals = .nil := by
  simp only [Val.readSeals, h, if_true]

/-- A meet that doesn't clash reads term by term. -/
theorem Val.readSeals_of_not_clash {a b : Val} (h : (Val.meet a b).sealClash = false) :
    (Val.meet a b).readSeals = .meet a.readSeals b.readSeals := by
  simp only [Val.readSeals, h, Bool.false_eq_true, if_false]

/-- The clash is the meet's, whichever side writes which. -/
theorem Val.sealClash_comm (a b : Val) : (Val.meet a b).sealClash = (Val.meet b a).sealClash := by
  simp only [Val.sealClash, Val.operands, List.any_append, Bool.or_comm]

/-- A parenthesis changes nothing: the operands of one written meet
clash however they are grouped. -/
theorem Val.sealClash_assoc (a b c : Val) :
    (Val.meet (.meet a b) c).sealClash = (Val.meet a (.meet b c)).sealClash := by
  simp only [Val.sealClash, Val.operands, List.append_assoc]

/-- No term is both a bare `open()` and a `close`. -/
theorem Val.closeWritten_of_bareOpen {v : Val} (h : v.bareOpen = true) : v.closeWritten = false := by
  unfold Val.bareOpen at h
  split at h
  · rfl
  · exact absurd h (by simp)

/-- A term that is no meet, link or output annotation is one operand,
and one operand alone doesn't clash: a member's directive is its own
place's, and a call's argument the call's. -/
theorem Val.sealClash_of_operands_single {v : Val} (h : v.operands = [v]) : v.sealClash = false := by
  simp only [Val.sealClash, h, List.any_cons, List.any_nil, Bool.or_false]
  cases hb : v.bareOpen
  · rfl
  · simp [Val.closeWritten_of_bareOpen hb]

end Aontu
