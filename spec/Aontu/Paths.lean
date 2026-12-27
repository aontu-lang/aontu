import Aontu.Quote

/-!
# Paths

A path, `$.a.b`, names a position in the document and reads as what the
document holds there: the term at the position in the normal form of
the schema met with the data. The reading is by declaration: each path
a document writes becomes a name, declared as that term, so that the
expansion, the residuals, the checker and the alias-cycle rule of
`Aontu/Alias.lean` carry paths as they carry names, and a document that
reads only by its own paths is an `error` as a cycle of names is. A path
resolves within the schema's own tree, through maps by key and lists by
index and through nothing else, not a disjunction and not a reference
left as a residual; a path that does not is an `error`.
-/

namespace Aontu

/-! ## Positions -/

/-- The term at a path in a term: through maps by key and lists by
index, the riders around either read through, a name's own place as the
member `%` and the name of the one-member document a body is read in
(`ownDoc`), and through nothing else. -/
def Val.at : Val → List Seg → Option Val
  | v, [] => some v
  | v, .key k :: p =>
    match v.unride with
    | .map fs _ _ =>
      match fs.find? (fun f => f.1 == k) with
      | some f => f.2.2.at p
      | none => none
    | _ => none
  | v, .own n :: p =>
    match v.unride with
    | .map fs _ _ =>
      match fs.find? (fun f => f.1 == "%" ++ n) with
      | some f => f.2.2.at p
      | none => none
    | _ => none
  | v, .idx i :: p =>
    match v.unride with
    | .list items _ _ =>
      match items[i]? with
      | some w => w.at p
      | none => none
    | _ => none
  | _, .var _ :: _ => none
  | _, .up _ :: _ => none
  | _, .node :: _ => none
  | _, .lands _ :: _ => none
  | _, .global :: _ => none
termination_by structural _ p => p

/-- The step a written step takes in the container it meets, the riders
around it read through: in a map, the key its text spells, and in a
list, the index its text spells in canonical decimal. A variable names
no step until it's bound. -/
def Seg.stepIn (s : Seg) (v : Val) : Option Seg :=
  match s, v.unride with
  | .var _, _ | .up _, _ | .node, _ => none
  | s, .map _ _ _ => some (.key s.text)
  | .idx i, .list _ _ _ => some (.idx i)
  | .key k, .list _ _ _ => (indexOf? k).map .idx
  | _, _ => none

/-- A term with the riders around it read through, and a disjunction
left with one arm read as that arm, as a meet that leaves one arm
leaves that arm's value. -/
def Val.oneArm : Val → Val
  | .or [(_, a)] => a.oneArm
  | .ride _ v _ => v.oneArm
  | .link v _ => v.oneArm
  | v => v

/-- The term at a written path in a term: each step read as text, by
the container it meets (`Seg.stepIn`), through a disjunction left with
one arm (`Val.oneArm`). -/
def Val.atW : Val → List Seg → Option Val
  | v, [] => some v
  | v, s :: p =>
    match s.stepIn v.oneArm with
    | some t =>
      match v.oneArm.at [t] with
      | some w => w.atW p
      | none => none
    | none => none
termination_by structural _ p => p

/-- Whether a selection stands at a term's own place: alone, as a term
of a meet, or under what a walk reads through (`Val.oneArm`). -/
def Val.holdsSelect : Val → Bool
  | .select _ _ _ => true
  | .meet a b => a.holdsSelect || b.holdsSelect
  | .ride _ v _ => v.holdsSelect
  | .link v _ => v.holdsSelect
  | .or [(_, a)] => a.holdsSelect
  | _ => false

mutual
/-- Whether a spread's template stands at a term's own place: on a map
or a list that writes one, on either term of a meet, and on any result
of a selection. -/
def Val.templatedU : Val → Bool
  | .map _ spread _ => spread.isSome
  | .list _ spread _ => spread.isSome
  | .meet a b => a.templatedU || b.templatedU
  | .select _ arms d => tuArms arms || tuOpt d
  | .ride _ v _ => v.templatedU
  | .link v _ => v.templatedU
  | .or [(_, a)] => a.templatedU
  | _ => false

def tuArms : List (Val × Val) → Bool
  | [] => false
  | (_, r) :: arms => r.templatedU || tuArms arms

def tuOpt : Option Val → Bool
  | none => false
  | some r => r.templatedU
end

mutual
/-- Whether a term supplies a written path, `u` saying whether the walk
has met a selection still to be made: a map or a list by the member the
step names (`Seg.stepIn`), a place that holds such a selection by any
of its terms, the selection by any of its results, and a call or a
`filter` still to be made, which may come to hold anything, wherever
the walk has met a selection (ruling 124). There too, a member that
stands under a spread's template (`Val.templatedU`) supplies the rest
of the path whatever it is, since the template reads at the member only
once the selection is made. The path that ends before any selection is
`Val.atW`'s to read, so it supplies nothing here. -/
def Val.suppliesU (u : Bool) : Val → List Seg → Bool
  | _, [] => u
  | .map fs spread closed, s :: p =>
    match s.stepIn (.map fs spread closed) with
    | some t => suFields u fs t.text p || (u && spread.isSome && fs.any (·.1 == t.text))
    | none => false
  | .list items spread closed, s :: p =>
    match s.stepIn (.list items spread closed) with
    | some (.idx i) => suItems u items i p || (u && spread.isSome && decide (i < items.length))
    | _ => false
  | .meet a b, s :: p =>
    (u || a.holdsSelect || b.holdsSelect) &&
      (a.suppliesU true (s :: p) || b.suppliesU true (s :: p) ||
        ((a.templatedU || b.templatedU) && (a.suppliesU true [s] || b.suppliesU true [s])))
  | .select _ arms d, s :: p => suArms arms (s :: p) || suOpt d (s :: p)
  | .ride _ v _, s :: p => v.suppliesU u (s :: p)
  | .link v _, s :: p => v.suppliesU u (s :: p)
  | .or [(_, a)], s :: p => a.suppliesU u (s :: p)
  | .call _ _, _ :: _ => u
  | .filter _ _, _ :: _ => u
  | _, _ :: _ => false

def suFields (u : Bool) : List (String × Bool × Val) → String → List Seg → Bool
  | [], _, _ => false
  | (k', _, v) :: fs, k, p => if k' == k then v.suppliesU u p else suFields u fs k p

def suItems (u : Bool) : List Val → ℕ → List Seg → Bool
  | [], _, _ => false
  | v :: _, 0, p => v.suppliesU u p
  | _ :: vs, i + 1, p => suItems u vs i p

def suArms : List (Val × Val) → List Seg → Bool
  | [], _ => false
  | (_, r) :: arms, p => r.suppliesU true p || suArms arms p

def suOpt : Option Val → List Seg → Bool
  | none, _ => false
  | some r, p => r.suppliesU true p
end

/-- A selection with a term met into each of its results, so that
nothing reads the term before the selection is made. -/
def Val.intoArms : Val → Val → Option Val
  | .select s arms d, y => some (.select s (arms.map fun a => (a.1, .meet a.2 y)) (d.map fun e => .meet e y))
  | _, _ => none

/-- Two terms met at a place that waits on a selection: the selection
with the other term in each of its results (`Val.intoArms`), and else
their meet. -/
def Val.besideU (x y : Val) : Val :=
  ((x.intoArms y).or (y.intoArms x)).getD (.meet x y)

mutual
/-- The term a written path names in a term that supplies it
(`Val.suppliesU`): the selection the walk meets, with each result read
at the rest of the path, so that the term is the result's once the
selection is made and waits until then, the terms beside the selection
read into each result (`Val.besideU`). What supplies nothing reads as
`any`, which a meet takes no notice of. -/
def Val.atU : Val → List Seg → Val
  | v, [] => v
  | .map fs spread closed, s :: p =>
    match s.stepIn (.map fs spread closed) with
    | some t => atUFields fs t.text p
    | none => .any
  | .list items spread closed, s :: p =>
    match s.stepIn (.list items spread closed) with
    | some (.idx i) => atUItems items i p
    | _ => .any
  | .meet a b, s :: p => (a.atU (s :: p)).besideU (b.atU (s :: p))
  | .select sc arms d, s :: p => .select sc (atUArms arms (s :: p)) (atUOpt d (s :: p))
  | .ride _ v _, s :: p => v.atU (s :: p)
  | .link v _, s :: p => v.atU (s :: p)
  | .or [(_, a)], s :: p => a.atU (s :: p)
  | _, _ :: _ => .any

def atUFields : List (String × Bool × Val) → String → List Seg → Val
  | [], _, _ => .any
  | (k', _, v) :: fs, k, p => if k' == k then v.atU p else atUFields fs k p

def atUItems : List Val → ℕ → List Seg → Val
  | [], _, _ => .any
  | v :: _, 0, p => v.atU p
  | _ :: vs, i + 1, p => atUItems vs i p

def atUArms : List (Val × Val) → List Seg → List (Val × Val)
  | [], _ => []
  | (c, r) :: arms, p => (c, r.atU p) :: atUArms arms p

def atUOpt : Option Val → List Seg → Option Val
  | none, _ => none
  | some r, p => some (r.atU p)
end

/-! ## Paths as names -/

/-- The name a path is declared under: each key behind its length, so
that no two paths share a name, and no document can write it as an
alias, since an alias begins with a letter. -/
def pathName (p : List Seg) : String :=
  "$" ++ String.join (p.map fun
    | .key k => "." ++ toString k.length ++ ":" ++ k
    | .idx i => "#" ++ toString i
    | .var n => "$" ++ toString n.length ++ ":" ++ n
    | .up n => "^" ++ toString n
    | .node => "_"
    | .own n => "%" ++ toString n.length ++ ":" ++ n
    | .lands n => "<" ++ toString n
    | .global => "!")

mutual
/-- The term with each path replaced by a reference to the path's name,
but a reference into an `emit`'s node (`Seg.node`), which names no
place, and which the `emit` reads for each node, a path in a link's
template that starts at the link's target (`landsPath`), which the
template reads once it lands there (`Val.atTarget`), and a relative
path, which only a generator's template keeps (`plArgs`), and which
reads where each instance of the template lands. A `move` keeps the
name of the path it reads, a rider around the reference
(`Rider.move`), so that the value the call makes carries it into the
normal form (`Val.moves`). -/
def Val.pathsToAliases : Val → Val
  | .path p => if p.head? == some .node || landsPath p || relPath p then .path p else .alias (pathName p)
  | .len c => .len c.pathsToAliases
  | .map fs spread closed => .map (ptaFields fs) (ptaSpread spread) closed
  | .list items spread closed => .list (ptaItems items) (ptaSpread spread) closed
  | .or arms => .or (ptaArms arms)
  | .pref r x => .pref r x.pathsToAliases
  | .meet a b => .meet a.pathsToAliases b.pathsToAliases
  | .nof n cs => .nof n.pathsToAliases (ptaItems cs)
  | .must c m => .must c.pathsToAliases m
  | .when c t e => .when c.pathsToAliases t.pathsToAliases (ptaSpread e)
  | .contains c n => .contains c.pathsToAliases n.pathsToAliases
  | .rest t cs => .rest t.pathsToAliases (ptaCovers cs)
  | .select s arms d => .select s.pathsToAliases (ptaPairs arms) (ptaSpread d)
  | .filter s c => .filter s.pathsToAliases c.pathsToAliases
  | .call f args => .call f (ptaCall f args)
  | .ride k v r => .ride k v.pathsToAliases r
  | .link v lt => .link v.pathsToAliases lt
  | v => v

def ptaCall : Fn → List Val → List Val
  | .move, [v] =>
    match v.unride with
    | .path p => [.ride (.move (pathName p)) v.pathsToAliases []]
    | _ => [v.pathsToAliases]
  | _, [] => []
  | _, v :: vs => v.pathsToAliases :: ptaItems vs

def ptaPairs : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.pathsToAliases, r.pathsToAliases) :: ptaPairs ps

def ptaCovers : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs => (ptaSpread c, ptaSpread k, ptaSpread m) :: ptaCovers cs

def ptaFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.pathsToAliases) :: ptaFields fs

def ptaItems : List Val → List Val
  | [] => []
  | v :: vs => v.pathsToAliases :: ptaItems vs

def ptaSpread : Option Val → Option Val
  | none => none
  | some s => some s.pathsToAliases

def ptaArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.pathsToAliases) :: ptaArms as
end

/-- The name a path is declared under where a call reads it as data: the
path's name (`pathName`) with `^!` after its `$`, which no path's name
holds, since a climb's `^` is followed by a number. -/
def dataName (p : List Seg) : String := "$^!" ++ (pathName p).drop 1

mutual
/-- The term with each path a call reads as data read as a reference to
the path's name as data (`dataName`): a path in the first argument of a
call that reads it as data (`Fn.readsData`), in a `filter`'s source or
in a `match`'s scrutinee or pattern, at any depth there, `d` whether
the term stands in one. Rulings 93 and 101 read such a path's target
where the target stands, its keys among what it reads there. A path
`Val.pathsToAliases` keeps as written stays, and so does the path a
`move` reads, which names its source. -/
def Val.dataRefs (d : Bool) : Val → Val
  | .path p => if d && !(p.head? == some .node || landsPath p || relPath p) then .alias (dataName p) else .path p
  | .len c => .len (c.dataRefs d)
  | .map fs spread closed => .map (drFields d fs) (drSpread d spread) closed
  | .list items spread closed => .list (drItems d items) (drSpread d spread) closed
  | .or arms => .or (drArms d arms)
  | .pref r x => .pref r (x.dataRefs d)
  | .meet a b => .meet (a.dataRefs d) (b.dataRefs d)
  | .nof n cs => .nof (n.dataRefs d) (drItems d cs)
  | .must c m => .must (c.dataRefs d) m
  | .when c t e => .when (c.dataRefs d) (t.dataRefs d) (drSpread d e)
  | .contains c n => .contains (c.dataRefs d) (n.dataRefs d)
  | .rest t cs => .rest (t.dataRefs d) (drCovers d cs)
  | .select s arms e => .select (s.dataRefs true) (drPairs d arms) (drSpread d e)
  | .filter s c => .filter (s.dataRefs true) (c.dataRefs d)
  | .call f args => .call f (drCall d f args)
  | .ride k v r => .ride k (v.dataRefs d) r
  | .link v lt => .link (v.dataRefs d) lt
  | v => v

def drCall (d : Bool) : Fn → List Val → List Val
  | .move, args => args
  | _, [] => []
  | f, v :: vs => v.dataRefs (d || f.readsData) :: drItems d vs

def drPairs (d : Bool) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.dataRefs true, r.dataRefs d) :: drPairs d ps

def drCovers (d : Bool) : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs => (drSpread d c, drSpread d k, drSpread d m) :: drCovers d cs

def drFields (d : Bool) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.dataRefs d) :: drFields d fs

def drItems (d : Bool) : List Val → List Val
  | [] => []
  | v :: vs => v.dataRefs d :: drItems d vs

def drSpread (d : Bool) : Option Val → Option Val
  | none => none
  | some s => some (s.dataRefs d)

def drArms (d : Bool) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.dataRefs d) :: drArms d as
end

/-- The term with its paths read as names: each a call reads as data
under the path's name as data (`Val.dataRefs`), and every other under
the path's own (`Val.pathsToAliases`). -/
def Val.named (v : Val) : Val := (v.dataRefs false).pathsToAliases

/-! ## Relative paths -/

/-- A relative path's steps after its climb, without the mark a source's
`$` path carries (`Val.rootAt`): once placed, it names a place as any
relative path does. -/
def unmarkSteps : List Seg → List Seg
  | .global :: p => p
  | p => p

/-- The place a spread that is the relative path of `n` dots and `p`
names from the members of a map or list at `pos`: one step below it,
the same place for every member, since the path's first dot leaves the
member's own step behind. A path that climbs past the top stays as
written, and resolves nowhere. -/
def bareTo (pos : List Seg) (n : ℕ) (p : List Seg) : List Seg :=
  match pos with
  | .lands c :: rest =>
    if 0 < n then
      if n ≤ rest.length + 1 then .lands c :: rest.take (rest.length + 1 - n) ++ p
      else .lands (c + (n - (rest.length + 1))) :: p
    else .up n :: p
  | _ => if 0 < n ∧ n ≤ pos.length + 1 then pos.take (pos.length + 1 - n) ++ p else .up n :: p

/-- The written path `n` dots and `p` name from a term at `pos`: `n`
steps up from `pos`, then `p`, none where that climbs past the top; and
from a place in a link's template, which stands at the link's target
(`Seg.lands`), the place it names from there: a place in the template
while it stays inside, and past it as many steps above the template as
it climbs, which `Val.atTarget` reads from where the link stands. -/
def climb (pos : List Seg) (n : ℕ) (p : List Seg) : Option (List Seg) :=
  match pos with
  | .lands c :: rest =>
    if n ≤ rest.length then some (.lands c :: rest.take (rest.length - n) ++ p)
    else some (.lands (c + (n - rest.length)) :: p)
  | _ => if n ≤ pos.length then some (pos.take (pos.length - n) ++ p) else none

/-- A spread that is a relative path, placed where its members stand
(`bareTo`). Any other spread stays as written, to be read at each member
(`Decls.membersRead`). -/
def plBare (pos : List Seg) : Option Val → Option Val
  | some (.path (.up n :: p)) => some (.path (bareTo pos n (unmarkSteps p)))
  | s => s

/-- Whether a term holds a relative path that climbs no further than
the place it stands at's parent, `.n`, which in a `pack`'s key reads
the child's own place. -/
def Val.readsOwn (v : Val) : Bool :=
  v.paths.any fun | .up n :: _ => n ≤ 1 | _ => false

/-- Whether an `emit`'s table holds, in a member of an element of its
body, a `filter` whose condition holds a relative path (decision 111);
a filter that is an element itself is spliced before it's read. -/
def Val.memberFilters : Val → Bool
  | .map fs _ _ => fs.any fun f => f.1 == "body" && match f.2.2 with
    | .list items _ _ => items.any fun e => match e with
      | .filter _ _ => false
      | e => e.holds fun | .filter _ c => c.paths.any relPath | _ => false
    | _ => false
  | _ => false

/-- The address a captured `$` path written in a source `n` steps below
its own root reads before it lands (`Val.rootAt`): a climb of `n` steps
to that root, marked by a first step no written address holds. -/
def rootAddr (n : ℕ) (ks : List String) : Addr := ⟨n + 1, "$" :: ks⟩

/-- Whether a term is an address a source's `$` reads before it lands
(`rootAddr`), which a template's member reads as it reads a relative
path. -/
def Val.isRootAddr : Val → Bool
  | .addr ⟨_ + 1, "$" :: _⟩ => true
  | _ => false

/-- An address standing at `pos`: one a source's `$` reads
(`rootAddr`) made the global address of its node, the steps of the
place its climb reaches from `pos` joined to its own (ruling 35), and
any other as written, as is one whose climb passes the top. -/
def Addr.landedAt (a : Addr) (pos : List Seg) : Addr :=
  match a.up, a.steps with
  | n + 1, "$" :: ks =>
    match climb pos n [] with
    | some q => ⟨0, q.map Seg.text ++ ks⟩
    | none => a
  | _, _ => a

mutual
/-- The term standing at `pos`, each relative path it writes made
absolute where it stands, its dots climbing as many steps: a map's
member stands one key below the map and a list's element one index
below, as `resolveD` places a key. A path that climbs past the top stays
as written, and resolves nowhere. A spread that is a path stands where
its members do (`plBare`). A `filter`'s condition stands where the
member it tries lands, one step below the filter, a step no written
path names (`.up 0`): a path that climbs out of the member names the
same place for every member, and one that stays inside it keeps the
step and names nothing, as both ports read it. A link's template
stands where it lands, at the link's target (`Seg.lands`, ruling 50).
Any other spread and a template keep theirs as written, since each
stands at a position the written document doesn't name. -/
def Val.placed (pos : List Seg) : Val → Val
  | .path (.up n :: p) =>
    match climb pos n (unmarkSteps p) with
    | some q => .path q
    | none => .path (.up n :: p)
  | .addr a => .addr (a.landedAt pos)
  | .len c => .len (c.placed pos)
  | .map fs spread closed => .map (plFields pos fs) (plBare pos spread) closed
  | .list items spread closed => .list (plElems pos 0 items) (plBare pos spread) closed
  | .or arms => .or (plArms pos arms)
  | .pref r x => .pref r (x.placed pos)
  | .meet a b => .meet (a.placed pos) (b.placed pos)
  | .nof n cs => .nof (n.placed pos) (plItems pos cs)
  | .must c m => .must (c.placed pos) m
  | .when c t e => .when (c.placed pos) (t.placed pos) (plSpread pos e)
  | .contains c n => .contains (c.placed pos) (n.placed pos)
  | .rest t cs => .rest (t.placed pos) (plCovers pos cs)
  | .select s arms d => .select (s.placed pos) (plPairs pos arms) (plSpread pos d)
  | .filter s c => .filter (s.placed pos) (c.placed (pos ++ [.up 0]))
  | .call f args => .call f (plArgs pos f args)
  | .ride k v r => .ride k (v.placed pos) r
  | .link v lt => .link (v.placed pos) lt
  | v => v

def plPairs (pos : List Seg) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.placed pos, r.placed pos) :: plPairs pos ps

def plCovers (pos : List Seg) : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs => (plSpread pos c, plSpread pos k, plSpread pos m) :: plCovers pos cs

def plFields (pos : List Seg) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.placed (pos ++ [.key k])) :: plFields pos fs

def plElems (pos : List Seg) : ℕ → List Val → List Val
  | _, [] => []
  | i, v :: vs => v.placed (pos ++ [.idx i]) :: plElems pos (i + 1) vs

def plItems (pos : List Seg) : List Val → List Val
  | [] => []
  | v :: vs => v.placed pos :: plItems pos vs

/-- A call's arguments placed, but a generator's template and an
`emit`'s table that holds a filter in a body's member
(`Val.memberFilters`), which stay as written, a `pack`'s key, placed as
`plKey` places it, and a link's template, placed where it lands, at its
link's target (`Seg.lands`), wherever the link stands (ruling 50). -/
def plArgs (pos : List Seg) (f : Fn) : List Val → List Val
  | [] => []
  | v :: vs => v.placed (if f = .relate then [.lands 0] else pos) ::
      (if f = .pack then plKey pos vs
      else if f = .each ∨ f = .emit ∧ vs.any Val.memberFilters then vs else plArgs pos f vs)

/-- A `pack`'s template as written and its key placed by `plKeyRest`. -/
def plKey (pos : List Seg) : List Val → List Val
  | [] => []
  | t :: ks => t :: plKeyRest pos ks

/-- A `pack`'s key placed where each child lands, one step below the
call, a step no written path names (`.up 0`), so that a path climbing
out of the child reads where the call stands; but a key whose relative
path reads the child's own place (`Val.readsOwn`) stays as written,
since it reads the output the key makes, and waits (decision 117). -/
def plKeyRest (pos : List Seg) : List Val → List Val
  | [] => []
  | k :: ks => (if k.readsOwn then k else k.placed (pos ++ [.up 0])) :: ks

def plSpread (pos : List Seg) : Option Val → Option Val
  | none => none
  | some s => some (s.placed pos)

def plArms (pos : List Seg) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.placed pos) :: plArms pos as
end

/-- A declaration's body placed at its name's own place (`Val.placed`),
but an `emit` table that holds a filter in a body's member
(`Val.memberFilters`), which stays as written, as it does where an
`emit` names it in place (decision 111, ruling 87). -/
def Val.placedBody (pos : List Seg) (v : Val) : Val := if v.memberFilters then v else v.placed pos

mutual
/-- The schema's term at `pos`, placed as `Val.placed` places it, but a
spread that is a relative path on a map or a list reached through maps
by key, lists by index, meets and riders, where `Decls.membersRead` reads
one: it stays as written, to be read at each member wherever its map or
list lands, a path reference's copy included, as both ports read it. -/
def Val.placedT (pos : List Seg) : Val → Val
  | .map fs spread closed => .map (ptdFields pos fs) spread closed
  | .list items spread closed => .list (ptdElems pos 0 items) spread closed
  | .meet a b => .meet (a.placedT pos) (b.placedT pos)
  | .ride k v r => .ride k (v.placedT pos) r
  | .link v lt => .link (v.placedT pos) lt
  | v => v.placed pos

def ptdFields (pos : List Seg) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.placedT (pos ++ [.key k])) :: ptdFields pos fs

def ptdElems (pos : List Seg) : ℕ → List Val → List Val
  | _, [] => []
  | i, v :: vs => v.placedT (pos ++ [.idx i]) :: ptdElems pos (i + 1) vs
end

/-- A copy of a declaration's body placed where its use stands
(`Val.placedT`), but an `emit` table that holds a filter in a body's
member, which stays as written (`Val.placedBody`). -/
def Val.placedTBody (pos : List Seg) (v : Val) : Val := if v.memberFilters then v else v.placedT pos

/-- Whether a term holds a relative path, or a captured `$` path of a
source landed below the root (`Val.isRootAddr`), at any depth. -/
def Val.holdsRel (v : Val) : Bool := v.paths.any relPath || v.holds Val.isRootAddr

mutual
/-- The terms at a term's top: the term itself where it is a map, a
list, a disjunction, a default, written with `*` or as a call, or a
leaf, and where it is a meet, a rider, a link, a call, an atom or a
selection, the tops of what it is made of. A call or an operation,
alone or met with others, is what a place computes its own value by,
and its operands stand at the top with it. The data a call reads
(`Fn.readsData`) is an operand whole, a list written there too, so it
holds nothing beneath. -/
def Val.tops : Val → List Val
  | .meet a b => a.tops ++ b.tops
  | .ride _ v _ => v.tops
  | .link v _ => v.tops
  | .call .pref args => [.call .pref args]
  | .call .super args => [.call .super args]
  | .call _ [] => []
  | .call f (a :: rest) => (if f.readsData then [] else a.tops) ++ topsItems rest
  | .len c => c.tops
  | .nof n cs => n.tops ++ topsItems cs
  | .must c _ => c.tops
  | .when c t e => c.tops ++ t.tops ++ topsSpread e
  | .contains c n => c.tops ++ n.tops
  | .rest t cs => t.tops ++ topsCovers cs
  | .select s arms d => s.tops ++ topsPairs arms ++ topsSpread d
  | .filter s c => s.tops ++ c.tops
  | v => [v]

def topsItems : List Val → List Val
  | [] => []
  | v :: vs => v.tops ++ topsItems vs

def topsSpread : Option Val → List Val
  | none => []
  | some s => s.tops

def topsPairs : List (Val × Val) → List Val
  | [] => []
  | (p, r) :: ps => p.tops ++ r.tops ++ topsPairs ps

def topsCovers : List Cover → List Val
  | [] => []
  | (c, k, m) :: cs => topsSpread c ++ topsSpread k ++ topsSpread m ++ topsCovers cs
end

/-- The terms a term holds beneath its top (`Val.tops`): the members of
a map it writes and the elements of a list, a spread's template, the
arms of a disjunction and the value of a default. A path's copy of a
place reads these again where the copy stands, and reads the top where
the place stands (ruling 104 of the design note's §7), as it reads a
place that is itself a relative path. -/
def Val.underTop (v : Val) : List Val :=
  v.tops.flatMap fun
    | .map fs spread _ => fs.map (·.2.2) ++ spread.toList
    | .list items spread _ => items ++ spread.toList
    | .or arms => arms.map (·.2)
    | .pref _ x => [x]
    | .call .pref args => args
    | .call .super args => args
    | _ => []

/-- The names a term uses at its top (`Val.tops`). -/
def Val.topRefs (v : Val) : List String :=
  v.tops.filterMap fun
    | .alias n => some n
    | _ => none

/-- The written path a path standing at `pos` names: a relative one made
absolute as `Val.placed` makes it, any other as written. -/
def absPath (pos : List Seg) : List Seg → List Seg
  | .up n :: p => if n ≤ pos.length then pos.take (pos.length - n) ++ p else .up n :: p
  | p => p

/-! ## A copy reads its relative paths where it stands

Ruling 26 of the design note's §7: a copy is a destination. A use of a
name whose body writes a relative path reads a copy of the body placed
where the use stands, declared under a name of its own (`useName`), and
the body still reads at its own place too, where it must stand. -/

/-- The name a copy of a body at a position is declared under: the
name, `@` and the position's name (`pathName`), which no document can
write, since a name a document writes holds no `@`. -/
def useName (n : String) (pos : List Seg) : String := n ++ "@" ++ pathName pos

/-- Whether `m` names a copy of a body of `n` (`useName`), its name `n`
and `@` before the place's. -/
def isCopyOf (n m : String) : Bool := (n ++ "@").toList.isPrefixOf m.toList

/-- What a use stands for: a name, or the place a path reference names. -/
inductive Use where
  | name (n : String)
  | place (p : List Seg)
  deriving DecidableEq

/-- The key a use is copied under: a name's own, and for a path
reference, `^` and the path's name (`pathName`), which no name a
document writes begins with. -/
def Use.key : Use → String
  | .name n => n
  | .place p => "^" ++ pathName p

/-- A use read as written: the name, or the path to the place. -/
def Use.plain : Use → Val
  | .name n => .alias n
  | .place p => .path p

/-- A path reference to `p` standing at `pos`, read as the copy of what
the document writes at `p` (`useName`), met with `d` where it's given:
the data at `p` (`dataLit`). -/
def refUse (p pos : List Seg) : Option Val → Val
  | some d => .meet (.alias (useName (Use.place p).key pos)) d
  | none => .alias (useName (Use.place p).key pos)

/-- How a path reference reads, by the position it stands at and the
path as written: `some true` as the copy of what the document writes at
the place, `some false` as `any`, a recursion nothing meets, and `none`
as written. -/
abbrev Reads := List Seg → List Seg → Option Bool

mutual
/-- The term standing at `pos` with each use of a name that `rs` reads
as a copy where the use stands read as the copy of the name's body at
the use (`useName`), and each path
reference to a place `rt` holds, one whose terms read their own place
(`Decls.relTarget`), as the copy of what the document writes there
(`refUse`), met with what `dl` reads at the place, at the positions
`Val.placed` places a relative path: not in a generator's template or a
spread, which are read at each member, not the path a `move` reads,
which names its source, not in the data a call reads (`Fn.readsData`),
a `filter`'s source or a `match`'s scrutinee or pattern, read where
their targets stand, and not a reference that stands inside its own place, a
recursion, which reads as it's written. -/
def Val.atUses (rs : List Seg → String → Bool) (rt : Reads) (dl : List Seg → Option Val) (pos : List Seg) :
    Val → Val
  | .alias n => if rs pos n then .alias (useName n pos) else .alias n
  | .path q =>
    match rt pos q with
    | some true => refUse (absPath pos q) pos (dl (absPath pos q))
    | some false => .any
    | none => .path q
  | .len c => .len (c.atUses rs rt dl pos)
  | .map fs spread closed => .map (auFields rs rt dl pos fs) spread closed
  | .list items spread closed => .list (auElems rs rt dl pos 0 items) spread closed
  | .or arms => .or (auArms rs rt dl pos arms)
  | .pref r x => .pref r (x.atUses rs rt dl pos)
  | .meet a b => .meet (a.atUses rs rt dl pos) (b.atUses rs rt dl pos)
  | .nof n cs => .nof (n.atUses rs rt dl pos) (auItems rs rt dl pos cs)
  | .must c m => .must (c.atUses rs rt dl pos) m
  | .when c t e => .when (c.atUses rs rt dl pos) (t.atUses rs rt dl pos) (auSpread rs rt dl pos e)
  | .contains c n => .contains (c.atUses rs rt dl pos) (n.atUses rs rt dl pos)
  | .rest t cs => .rest (t.atUses rs rt dl pos) (auCovers rs rt dl pos cs)
  | .select s arms d => .select (s.atUses rs (fun _ _ => none) dl pos) (auPairs rs rt dl pos arms) (auSpread rs rt dl pos d)
  | .filter s c => .filter (s.atUses rs (fun _ _ => none) dl pos) (c.atUses rs rt dl (pos ++ [.up 0]))
  | .call f args =>
    .call f (auArgs rs (if f = .move then fun _ _ => none else rt)
      (if f = .move ∨ f.readsData then fun _ _ => none else rt) dl pos f args)
  | .ride k v r => .ride k (v.atUses rs rt dl pos) r
  | .link v lt => .link (v.atUses rs rt dl pos) lt
  | v => v

def auPairs (rs : List Seg → String → Bool) (rt : Reads) (dl : List Seg → Option Val) (pos : List Seg) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.atUses rs (fun _ _ => none) dl pos, r.atUses rs rt dl pos) :: auPairs rs rt dl pos ps

def auCovers (rs : List Seg → String → Bool) (rt : Reads) (dl : List Seg → Option Val) (pos : List Seg) : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs => (auSpread rs rt dl pos c, auSpread rs rt dl pos k, auSpread rs rt dl pos m) :: auCovers rs rt dl pos cs

def auFields (rs : List Seg → String → Bool) (rt : Reads) (dl : List Seg → Option Val) (pos : List Seg) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.atUses rs rt dl (pos ++ [.key k])) :: auFields rs rt dl pos fs

def auElems (rs : List Seg → String → Bool) (rt : Reads) (dl : List Seg → Option Val) (pos : List Seg) : ℕ → List Val → List Val
  | _, [] => []
  | i, v :: vs => v.atUses rs rt dl (pos ++ [.idx i]) :: auElems rs rt dl pos (i + 1) vs

def auItems (rs : List Seg → String → Bool) (rt : Reads) (dl : List Seg → Option Val) (pos : List Seg) : List Val → List Val
  | [] => []
  | v :: vs => v.atUses rs rt dl pos :: auItems rs rt dl pos vs

def auArgs (rs : List Seg → String → Bool) (rt rt₀ : Reads) (dl : List Seg → Option Val) (pos : List Seg) (f : Fn) :
    List Val → List Val
  | [] => []
  | v :: vs => v.atUses rs rt₀ dl pos :: (if f = .each ∨ f = .pack then vs else auArgs rs rt rt dl pos f vs)

def auSpread (rs : List Seg → String → Bool) (rt : Reads) (dl : List Seg → Option Val) (pos : List Seg) : Option Val → Option Val
  | none => none
  | some s => some (s.atUses rs rt dl pos)

def auArms (rs : List Seg → String → Bool) (rt : Reads) (dl : List Seg → Option Val) (pos : List Seg) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.atUses rs rt dl pos) :: auArms rs rt dl pos as
end

mutual
/-- Each use a term standing at `pos` holds, a name that `rs` reads as a
copy where the use stands or a path reference to a place `rt` holds,
with the position it stands at, where `Val.atUses` reads one. -/
def Val.usesAt (rs : List Seg → String → Bool) (rt : Reads) (pos : List Seg) : Val → List (Use × List Seg)
  | .alias n => if rs pos n then [(.name n, pos)] else []
  | .path q => if rt pos q == some true then [(.place (absPath pos q), pos)] else []
  | .len c => c.usesAt rs rt pos
  | .map fs _ _ => usFields rs rt pos fs
  | .list items _ _ => usElems rs rt pos 0 items
  | .or arms => usArms rs rt pos arms
  | .pref _ x => x.usesAt rs rt pos
  | .meet a b => a.usesAt rs rt pos ++ b.usesAt rs rt pos
  | .nof n cs => n.usesAt rs rt pos ++ usItems rs rt pos cs
  | .must c _ => c.usesAt rs rt pos
  | .when c t e => c.usesAt rs rt pos ++ t.usesAt rs rt pos ++ usSpread rs rt pos e
  | .contains c n => c.usesAt rs rt pos ++ n.usesAt rs rt pos
  | .rest t cs => t.usesAt rs rt pos ++ usCovers rs rt pos cs
  | .select s arms d => s.usesAt rs (fun _ _ => none) pos ++ usPairs rs rt pos arms ++ usSpread rs rt pos d
  | .filter s c => s.usesAt rs (fun _ _ => none) pos ++ c.usesAt rs rt (pos ++ [.up 0])
  | .call f args =>
    usArgs rs (if f = .move then fun _ _ => none else rt) (if f = .move ∨ f.readsData then fun _ _ => none else rt) pos f args
  | .ride _ v _ => v.usesAt rs rt pos
  | .link v _ => v.usesAt rs rt pos
  | _ => []

def usPairs (rs : List Seg → String → Bool) (rt : Reads) (pos : List Seg) : List (Val × Val) → List (Use × List Seg)
  | [] => []
  | (p, r) :: ps => p.usesAt rs (fun _ _ => none) pos ++ r.usesAt rs rt pos ++ usPairs rs rt pos ps

def usCovers (rs : List Seg → String → Bool) (rt : Reads) (pos : List Seg) : List Cover → List (Use × List Seg)
  | [] => []
  | (c, k, m) :: cs => usSpread rs rt pos c ++ usSpread rs rt pos k ++ usSpread rs rt pos m ++ usCovers rs rt pos cs

def usFields (rs : List Seg → String → Bool) (rt : Reads) (pos : List Seg) : List (String × Bool × Val) → List (Use × List Seg)
  | [] => []
  | (k, _, v) :: fs => v.usesAt rs rt (pos ++ [.key k]) ++ usFields rs rt pos fs

def usElems (rs : List Seg → String → Bool) (rt : Reads) (pos : List Seg) : ℕ → List Val → List (Use × List Seg)
  | _, [] => []
  | i, v :: vs => v.usesAt rs rt (pos ++ [.idx i]) ++ usElems rs rt pos (i + 1) vs

def usItems (rs : List Seg → String → Bool) (rt : Reads) (pos : List Seg) : List Val → List (Use × List Seg)
  | [] => []
  | v :: vs => v.usesAt rs rt pos ++ usItems rs rt pos vs

def usArgs (rs : List Seg → String → Bool) (rt rt₀ : Reads) (pos : List Seg) (f : Fn) :
    List Val → List (Use × List Seg)
  | [] => []
  | v :: vs => v.usesAt rs rt₀ pos ++ (if f = .each ∨ f = .pack then [] else usArgs rs rt rt pos f vs)

def usSpread (rs : List Seg → String → Bool) (rt : Reads) (pos : List Seg) : Option Val → List (Use × List Seg)
  | none => []
  | some s => s.usesAt rs rt pos

def usArms (rs : List Seg → String → Bool) (rt : Reads) (pos : List Seg) : List (ℕ × Val) → List (Use × List Seg)
  | [] => []
  | (_, a) :: as => a.usesAt rs rt pos ++ usArms rs rt pos as
end

/-- The place a spread that is a relative path names where its map or
list at `pos` is written (`bareTo`), with `pos`; none for any other
spread. -/
def bareAt (pos : List Seg) : Option Val → List (List Seg × List Seg)
  | some (.path (.up n :: p)) => [(pos, bareTo pos n (unmarkSteps p))]
  | _ => []

mutual
/-- The places the spreads that are relative paths name where the schema
writes them, each with the place of the map or list that holds it, on the maps and lists `Val.placedT` leaves them on. -/
def Val.bares (pos : List Seg) : Val → List (List Seg × List Seg)
  | .map fs spread _ => bareAt pos spread ++ baFields pos fs
  | .list items spread _ => bareAt pos spread ++ baElems pos 0 items
  | .meet a b => a.bares pos ++ b.bares pos
  | .ride _ v _ => v.bares pos
  | .link v _ => v.bares pos
  | _ => []

def baFields (pos : List Seg) : List (String × Bool × Val) → List (List Seg × List Seg)
  | [] => []
  | (k, _, v) :: fs => v.bares (pos ++ [.key k]) ++ baFields pos fs

def baElems (pos : List Seg) : ℕ → List Val → List (List Seg × List Seg)
  | _, [] => []
  | i, v :: vs => v.bares (pos ++ [.idx i]) ++ baElems pos (i + 1) vs
end

/-- The name the places of the schema's relative spreads are declared
under, which no document can write, since a name a document writes
begins with a letter. -/
def bareName : String := "&"

/-! ## Sources -/

/-- The extensions a source may be loaded with: aontu's own, the data
formats, each of which maps onto JSON, and text. -/
def loadExts : List String :=
  ["aontu", "json", "jsonld", "jsonc", "json5", "jsonic", "jsc", "toml", "yaml", "yml", "ini", "txt"]

/-- A file's steps as both ports read them, `acc` the steps so far, the
last first: a `.` and an empty step dropped, and a `..` taking back the
step before it, or kept where there's none to take. -/
def normSteps : List String → List String → List String
  | acc, [] => acc.reverse
  | acc, s :: ss =>
    if s == "." || s == "" then normSteps acc ss
    else if s == ".." then
      match acc with
      | t :: rest => if t == ".." then normSteps (s :: acc) ss else normSteps rest ss
      | [] => normSteps [s] ss
    else normSteps (s :: acc) ss

/-- Whether a load names a module: an alias the project declares,
`alias:` and its name, or a name written bare, with no `./`, `../` or
`/` before it, whose first step holds a dot, a domain. -/
def moduleRef (p : String) : Bool :=
  p.startsWith "alias:" ||
    (!(p.startsWith "./" || p.startsWith "../" || p.startsWith "/") && ((p.splitOn "/").headD "").contains '.')

/-- The name a source written `p` in the source named `src` loads: read
from `src`'s own directory, or from the top where `p` begins with `/`,
as both ports read it, its steps read as `normSteps` reads them, and
`.aontu` supplied where the last step names no extension. None where
the last step names one no source may be loaded with. A module
(`moduleRef`) names the source the calling program supplies for it, as
it supplies a variable's value: the import as written, a pin with it,
and a `/`, the directory the module stands for, so that its own loads
read from there. The document itself is the source named `""`. -/
def loadPath (src p : String) : Option String :=
  if moduleRef p then some (p ++ "/") else
  let q := "/".intercalate
    (normSteps [] ((if p.startsWith "/" then [] else (src.splitOn "/").dropLast) ++ p.splitOn "/"))
  match ((q.splitOn "/").getLast?.getD "").splitOn "." with
  | [_] => some (q ++ ".aontu")
  | parts => if parts.getLast?.getD "" ∈ loadExts then some q else none

/-- The term a document declares for the source it loads under a name:
`@` and the name, which no document can write, since a name a document
writes begins with a letter. A source is aontu's own term for a source
in the language, the term `Data.term` makes of data, or a string for
text. -/
def Decls.source? (ds : Decls) (q : String) : Option Val :=
  (ds.find? fun d => d.1 == "@" ++ q).map (·.2)

/-- The text a load's argument writes, where it's one string, and a
destructure's, `{ %b: %a } = @"p"`, which writes the names it takes
after it (`Decls.takeBinds`). -/
def loadArg? : List Val → Option String
  | .lit (.str p) :: _ => some p
  | _ => none

/-- Whether a load's arguments write a plain load, `@"p"`, and not a
destructure, `{ %a } = @"p"`, which writes the names it takes after the
path. -/
def plainLoad : List Val → Bool
  | [_] => true
  | _ => false

mutual
/-- The term with each `@"p"` it writes, at any depth, read as the term
`k` gives `p`, told whether the load is a plain one (`plainLoad`), and
left as written where `k` gives none. -/
def Val.mapLoads (k : String → Bool → Option Val) : Val → Val
  | .len c => .len (c.mapLoads k)
  | .map fs spread closed => .map (mlFields k fs) (mlSpread k spread) closed
  | .list items spread closed => .list (mlItems k items) (mlSpread k spread) closed
  | .or arms => .or (mlArms k arms)
  | .pref r x => .pref r (x.mapLoads k)
  | .meet a b => .meet (a.mapLoads k) (b.mapLoads k)
  | .nof n cs => .nof (n.mapLoads k) (mlItems k cs)
  | .must c m => .must (c.mapLoads k) m
  | .when c t e => .when (c.mapLoads k) (t.mapLoads k) (mlSpread k e)
  | .contains c n => .contains (c.mapLoads k) (n.mapLoads k)
  | .rest t cs => .rest (t.mapLoads k) (mlCovers k cs)
  | .select s arms d => .select (s.mapLoads k) (mlPairs k arms) (mlSpread k d)
  | .filter s c => .filter (s.mapLoads k) (c.mapLoads k)
  | .call f args =>
    match f, loadArg? args with
    | .load, some p => (k p (plainLoad args)).getD (.call f args)
    | _, _ => .call f (mlItems k args)
  | .ride rd v r => .ride rd (v.mapLoads k) r
  | .link v lt => .link (v.mapLoads k) lt
  | v => v

def mlPairs (k : String → Bool → Option Val) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.mapLoads k, r.mapLoads k) :: mlPairs k ps

def mlCovers (k : String → Bool → Option Val) : List Cover → List Cover
  | [] => []
  | (c, ky, m) :: cs => (mlSpread k c, mlSpread k ky, mlSpread k m) :: mlCovers k cs

def mlFields (k : String → Bool → Option Val) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (ky, o, v) :: fs => (ky, o, v.mapLoads k) :: mlFields k fs

def mlItems (k : String → Bool → Option Val) : List Val → List Val
  | [] => []
  | v :: vs => v.mapLoads k :: mlItems k vs

def mlSpread (k : String → Bool → Option Val) : Option Val → Option Val
  | none => none
  | some s => some (s.mapLoads k)

def mlArms (k : String → Bool → Option Val) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.mapLoads k) :: mlArms k as
end

/-- The name a declaration takes in the source named `q` that makes it:
`%`, the source's name, `%` and the declaration's own name, which no
document can write, since a name a document writes begins with a letter,
and which no other source shares, so that two sources that declare one
name hold two names. -/
def scopedName (q n : String) : String := "%" ++ q ++ "%" ++ n

/-- Whether a declaration's name is a source's own (`scopedName`) or one
it publishes (`exportName`). -/
def scopedDecl (n : String) : Bool := n.toList.head? == some '%' || n.toList.head? == some '!'

/-- The source a declaration's name scopes it to (`scopedName`,
`exportName`): the name from its second character to its last `%`,
since the declaration's own name holds none. None for a name no source
scopes. -/
def scopeOf (n : String) : Option String :=
  if scopedDecl n then some ("%".intercalate ((n.drop 1).splitOn "%").dropLast) else none

mutual
/-- A term written in the source named `q`, each alias it names read as
the source's own (`scopedName`), as both ports scope a name to the file
that declares it: the source reads its own declarations and none of the
document's, and the document none of the source's. A variable, `$` and
its name, is the calling program's and stays as it is. -/
def Val.scoped (q : String) : Val → Val
  | .alias n => if n.toList.head? == some '$' then .alias n else .alias (scopedName q n)
  | .len c => .len (c.scoped q)
  | .map fs spread closed => .map (scFields q fs) (scSpread q spread) closed
  | .list items spread closed => .list (scItems q items) (scSpread q spread) closed
  | .or arms => .or (scArms q arms)
  | .pref r x => .pref r (x.scoped q)
  | .meet a b => .meet (a.scoped q) (b.scoped q)
  | .nof n cs => .nof (n.scoped q) (scItems q cs)
  | .must c m => .must (c.scoped q) m
  | .when c t e => .when (c.scoped q) (t.scoped q) (scSpread q e)
  | .contains c n => .contains (c.scoped q) (n.scoped q)
  | .rest t cs => .rest (t.scoped q) (scCovers q cs)
  | .select s arms d => .select (s.scoped q) (scPairs q arms) (scSpread q d)
  | .filter s c => .filter (s.scoped q) (c.scoped q)
  | .call f args => .call f (scItems q args)
  | .ride rd v r => .ride rd (v.scoped q) r
  | .link v lt => .link (v.scoped q) lt
  | v => v

def scPairs (q : String) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.scoped q, r.scoped q) :: scPairs q ps

def scCovers (q : String) : List Cover → List Cover
  | [] => []
  | (c, ky, m) :: cs => (scSpread q c, scSpread q ky, scSpread q m) :: scCovers q cs

def scFields (q : String) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (ky, o, v) :: fs => (ky, o, v.scoped q) :: scFields q fs

def scItems (q : String) : List Val → List Val
  | [] => []
  | v :: vs => v.scoped q :: scItems q vs

def scSpread (q : String) : Option Val → Option Val
  | none => none
  | some s => some (s.scoped q)

def scArms (q : String) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.scoped q) :: scArms q as
end

/-- The name under which the source named `q` publishes a name it
declares: `!`, the source's name, `%` and the name, which no document
can write. -/
def exportName (q n : String) : String := "!" ++ q ++ "%" ++ n

/-- The declarations a source named `q` adds to a document that loads
it: its term under `@` and its name; each declaration it makes, `own`,
under its own name (`scopedName`), each read in the source's scope
(`Val.scoped`); and each name it publishes, `export({ %a })`, under the
name it publishes it by (`exportName`), naming its own. A name it
exports that it doesn't declare, one that arrived through a load among
them, it publishes as `nil`, which no destructure can take
(`Decls.takesLeft`), as both ports refuse to take it. -/
def Decls.ofSource (q : String) (own : Decls) (t : Val) (exports : List String := []) : Decls :=
  ("@" ++ q, t.scoped q) :: own.map (fun d => (scopedName q d.1, d.2.scoped q)) ++
    exports.map fun n => (exportName q n, if own.any (·.1 == n) then .alias (scopedName q n) else .nil)

/-- The names a destructure takes from the source named `q`, each the
document's name and the name the source publishes: `{ %b: %a }` takes
`a` as `b`, written as the two strings `b` and `a`, and `{ % }`, written
as `%`, takes each name the source publishes under its own. None for
names written any other way. -/
def Decls.takeNames (ds : Decls) (q : String) : List Val → Option (List (String × String))
  | [.lit (.str "%")] => some (ds.filterMap fun d =>
      if d.1.startsWith ("!" ++ q ++ "%") then some (d.1.drop (q.length + 2), d.1.drop (q.length + 2)) else none)
  | [] => some []
  | .lit (.str b) :: .lit (.str a) :: rest => (ds.takeNames q rest).map ((b, a) :: ·)
  | _ => none

mutual
/-- The destructures a document writes, each the text of its load and
the names it takes, wherever its values land while its names are the
document's: at the top, in a side of a meet, under a key, in a map's or
a list's spread, in an arm of a disjunction, under a preference or a
rider, and in a call's argument, as both ports bind them. A list's
element holds none, where the ports differ (#518). -/
def Val.takes : Val → List (String × List Val)
  | .call .load (.lit (.str p) :: names@(_ :: _)) => [(p, names)]
  | .call _ args => takesItems args
  | .meet a b => a.takes ++ b.takes
  | .map fs spread _ => takesFields fs ++ takesSpread spread
  | .list _ spread _ => takesSpread spread
  | .or arms => takesArms arms
  | .pref _ x => x.takes
  | .ride _ v _ => v.takes
  | .link v _ => v.takes
  | _ => []

def takesFields : List (String × Bool × Val) → List (String × List Val)
  | [] => []
  | (_, _, v) :: fs => v.takes ++ takesFields fs

def takesItems : List Val → List (String × List Val)
  | [] => []
  | v :: vs => v.takes ++ takesItems vs

def takesSpread : Option Val → List (String × List Val)
  | none => []
  | some s => s.takes

def takesArms : List (ℕ × Val) → List (String × List Val)
  | [] => []
  | (_, a) :: as => a.takes ++ takesArms as
end

/-- The names the destructures a term written in the source named `src`
binds, `""` the document itself: each name a destructure takes, under
the name the source gives it (`scopedName`), or its own in the
document, naming what the source it loads publishes (`exportName`), so
that it meets any declaration of the same name. -/
def Decls.takeBindsIn (ds : Decls) (src : String) (v : Val) : Decls :=
  v.takes.flatMap fun t => match loadPath src t.1 with
    | none => []
    | some q => ((ds.takeNames q t.2).getD []).map fun n =>
        (if src.isEmpty then n.1 else scopedName src n.1, .alias (exportName q n.2))

/-- Whether a destructure a term written in the source named `src` holds
asks for a name its source doesn't publish, or publishes without
declaring it (`nil`). -/
def Decls.takesLeftIn (ds : Decls) (src : String) (v : Val) : Bool :=
  v.takes.any fun t => match loadPath src t.1 with
    | none => true
    | some q => match ds.takeNames q t.2 with
      | none => true
      | some ns => ns.any fun n => match ds.find? (·.1 == exportName q n.2) with
        | some (_, .nil) => true
        | some _ => false
        | none => true


/-- Whether a declaration's name is a source's: `@` and the name it's
loaded by. -/
def sourceName (n : String) : Bool := n.toList.head? == some '@'

/-- How many sources a document declares. -/
def Decls.sourceCount (ds : Decls) : ℕ := (ds.filter fun d => sourceName d.1).length

/-- Whether a term is a load, plain or a destructure. -/
def Val.isLoad : Val → Bool
  | .call .load _ => true
  | _ => false

/-- The term with the loads at its top read as `kt` gives and every load
below as `k` gives (`Val.mapLoads`): the top is the term itself and each
side of a meet there, where a document writes a load beside its
members. -/
def Val.mapLoadsTop (kt k : String → Bool → Option Val) : Val → Val
  | .meet a b => .meet (a.mapLoadsTop kt k) (b.mapLoadsTop kt k)
  | v => if v.isLoad then v.mapLoads kt else v.mapLoads k

/-- Whether a path is written from a root, `$` and its steps: its first
step is a key, a position or a variable, or it has none. -/
def fromRoot : List Seg → Bool
  | [] | .key _ :: _ | .idx _ :: _ | .var _ :: _ => true
  | _ => false

mutual
/-- A term with its roots read: in the entry document (`none`), a path
from `$$` is the path from `$`, since the two are one there; in a source
read in below the entry document's root, `d` steps below the source's
own root (`some d`), a path from `$$` is the path from the entry
document's root, and a path from `$` names the source's own root where
it lands, as the relative path that climbs the `d` steps, marked by a
`Seg.global` after the climb, so that `Val.anchored` tells it from a
relative path the source writes, and a captured `$` path, an address,
as one that climbs to the source's root (`rootAddr`), so that it lands
global, where a relative one names its node from where it stands: a
map's
member, a list's element and a spread's template one step below their
container, a `filter`'s condition one below the filter, and an `each`'s
or a `pack`'s template and key one below the call, where each instance
lands, as `Val.placed` and each instance count a relative path's steps,
and so read at each use, at each member where the source stands in a
spread's template. -/
def Val.rootAt (d : Option ℕ) : Val → Val
  | .path (.global :: p) => .path p
  | .path p =>
    match d with
    | some n => if fromRoot p then .path (.up n :: .global :: p) else .path p
    | none => .path p
  | .addr a =>
    match d, a.up with
    | some n, 0 => .addr (rootAddr n a.steps)
    | _, _ => .addr a
  | .len c => .len (c.rootAt d)
  | .map fs spread closed => .map (raFields (d.map (· + 1)) fs) (raSpread (d.map (· + 1)) spread) closed
  | .list items spread closed => .list (raItems (d.map (· + 1)) items) (raSpread (d.map (· + 1)) spread) closed
  | .or arms => .or (raArms d arms)
  | .pref r x => .pref r (x.rootAt d)
  | .meet a b => .meet (a.rootAt d) (b.rootAt d)
  | .nof n cs => .nof (n.rootAt d) (raItems d cs)
  | .must c m => .must (c.rootAt d) m
  | .when c t e => .when (c.rootAt d) (t.rootAt d) (raSpread d e)
  | .contains c n => .contains (c.rootAt d) (n.rootAt d)
  | .rest t cs => .rest (t.rootAt d) (raCovers d cs)
  | .select s arms e => .select (s.rootAt d) (raPairs d arms) (raSpread d e)
  | .filter s c => .filter (s.rootAt d) (c.rootAt (d.map (· + 1)))
  | .call f args => .call f (raArgs d f args)
  | .ride k v r => .ride k (v.rootAt d) r
  | .link v lt => .link (v.rootAt d) lt
  | v => v

def raPairs (d : Option ℕ) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.rootAt d, r.rootAt d) :: raPairs d ps

def raCovers (d : Option ℕ) : List Cover → List Cover
  | [] => []
  | (c, ky, m) :: cs => (raSpread d c, raSpread d ky, raSpread d m) :: raCovers d cs

def raFields (d : Option ℕ) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (ky, o, v) :: fs => (ky, o, v.rootAt d) :: raFields d fs

def raItems (d : Option ℕ) : List Val → List Val
  | [] => []
  | v :: vs => v.rootAt d :: raItems d vs

/-- A call's arguments with their roots read: an `each`'s or a `pack`'s
template and key one step below the call, where each instance lands. -/
def raArgs (d : Option ℕ) (f : Fn) : List Val → List Val
  | [] => []
  | v :: vs => v.rootAt d :: raItems (if f = .each ∨ f = .pack then d.map (· + 1) else d) vs

def raSpread (d : Option ℕ) : Option Val → Option Val
  | none => none
  | some s => some (s.rootAt d)

def raArms (d : Option ℕ) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.rootAt d) :: raArms d as
end

mutual
/-- The term standing at `pos` with each path a source's `$` reads
(`Val.rootAt`) anchored where the source landed: made absolute where it
stands, as `Val.placed` places a relative path, so that a copy of a
value out of the landed source keeps reading there, and each address it
captures made global there (`Addr.landedAt`). A template, a
spread's and a generator's, a link's and a call's that `Val.placed`
leaves as written, keeps its paths relative: each member it lands at is
a landing of its own. -/
def Val.anchored (pos : List Seg) : Val → Val
  | .path (.up n :: .global :: p) =>
    match climb pos n p with
    | some q => .path q
    | none => .path (.up n :: .global :: p)
  | .addr a => .addr (a.landedAt pos)
  | .len c => .len (c.anchored pos)
  | .map fs spread closed => .map (anFields pos fs) spread closed
  | .list items spread closed => .list (anElems pos 0 items) spread closed
  | .or arms => .or (anArms pos arms)
  | .pref r x => .pref r (x.anchored pos)
  | .meet a b => .meet (a.anchored pos) (b.anchored pos)
  | .nof n cs => .nof (n.anchored pos) (anItems pos cs)
  | .must c m => .must (c.anchored pos) m
  | .when c t e => .when (c.anchored pos) (t.anchored pos) (anSpread pos e)
  | .contains c n => .contains (c.anchored pos) (n.anchored pos)
  | .rest t cs => .rest (t.anchored pos) cs
  | .select s arms d => .select (s.anchored pos) (anPairs pos arms) (anSpread pos d)
  | .filter s c => .filter (s.anchored pos) (c.anchored (pos ++ [.up 0]))
  | .call f args => .call f (if f = .relate then args else anArgs pos f args)
  | .ride k v r => .ride k (v.anchored pos) r
  | .link v lt => .link (v.anchored pos) lt
  | v => v

def anPairs (pos : List Seg) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.anchored pos, r.anchored pos) :: anPairs pos ps

def anFields (pos : List Seg) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.anchored (pos ++ [.key k])) :: anFields pos fs

def anElems (pos : List Seg) : ℕ → List Val → List Val
  | _, [] => []
  | i, v :: vs => v.anchored (pos ++ [.idx i]) :: anElems pos (i + 1) vs

def anItems (pos : List Seg) : List Val → List Val
  | [] => []
  | v :: vs => v.anchored pos :: anItems pos vs

/-- A call's arguments anchored: the first, and every other but a
generator's template and key and an `emit`'s table, which stay as
written. -/
def anArgs (pos : List Seg) (f : Fn) : List Val → List Val
  | [] => []
  | v :: vs => v.anchored pos :: (if f = .each ∨ f = .pack ∨ f = .emit then vs else anItems pos vs)

def anSpread (pos : List Seg) : Option Val → Option Val
  | none => none
  | some s => some (s.anchored pos)

def anArms (pos : List Seg) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.anchored pos) :: anArms pos as
end

mutual
/-- The term with each name it uses, at any depth, read as the term `k`
gives the name, and left as written where `k` gives none. -/
def Val.mapNames (k : String → Option Val) : Val → Val
  | .alias n => (k n).getD (.alias n)
  | .len c => .len (c.mapNames k)
  | .map fs spread closed => .map (mnFields k fs) (mnSpread k spread) closed
  | .list items spread closed => .list (mnItems k items) (mnSpread k spread) closed
  | .or arms => .or (mnArms k arms)
  | .pref r x => .pref r (x.mapNames k)
  | .meet a b => .meet (a.mapNames k) (b.mapNames k)
  | .nof n cs => .nof (n.mapNames k) (mnItems k cs)
  | .must c m => .must (c.mapNames k) m
  | .when c t e => .when (c.mapNames k) (t.mapNames k) (mnSpread k e)
  | .contains c n => .contains (c.mapNames k) (n.mapNames k)
  | .rest t cs => .rest (t.mapNames k) (mnCovers k cs)
  | .select s arms d => .select (s.mapNames k) (mnPairs k arms) (mnSpread k d)
  | .filter s c => .filter (s.mapNames k) (c.mapNames k)
  | .call f args => .call f (mnItems k args)
  | .ride rd v r => .ride rd (v.mapNames k) r
  | .link v lt => .link (v.mapNames k) lt
  | v => v

def mnPairs (k : String → Option Val) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.mapNames k, r.mapNames k) :: mnPairs k ps

def mnCovers (k : String → Option Val) : List Cover → List Cover
  | [] => []
  | (c, ky, m) :: cs => (mnSpread k c, mnSpread k ky, mnSpread k m) :: mnCovers k cs

def mnFields (k : String → Option Val) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (ky, o, v) :: fs => (ky, o, v.mapNames k) :: mnFields k fs

def mnItems (k : String → Option Val) : List Val → List Val
  | [] => []
  | v :: vs => v.mapNames k :: mnItems k vs

def mnSpread (k : String → Option Val) : Option Val → Option Val
  | none => none
  | some s => some (s.mapNames k)

def mnArms (k : String → Option Val) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.mapNames k) :: mnArms k as
end

/-- The bodies a document declares for a name, met, none where it
declares none. -/
def Decls.bodyOf (ds : Decls) (n : String) : Option Val :=
  match (ds.filter (·.1 == n)).map (·.2) with
  | [] => none
  | b :: bs => some (bs.foldl .meet b)

/-- The names `ns` reach through their bodies, `n` steps deep, each of
`ns` among them. -/
def Decls.namesFrom (ds : Decls) : ℕ → List String → List String
  | 0, ns => ns
  | n + 1, ns => ds.namesFrom n (ns ++ ns.flatMap fun a => ((ds.bodyOf a).map Val.refs).getD []).eraseDups

/-- Whether a name a source declares or publishes (`scopedDecl`) reads
its source's root at each use: its bodies, through the names they use,
write a path from `$` (`fromRoot`), none of them loads a source, and the
name doesn't reach itself, so that its bodies can stand in for each use
(`Decls.rootNamesIn`). -/
def Decls.readsRootAt (ds : Decls) (a : String) : Bool :=
  let rs := ds.namesFrom (ds.length + 1) [a]
  let bodies := rs.filterMap ds.bodyOf
  scopedDecl a && bodies.any (fun b => b.paths.any fromRoot || b.holds fun | .addr ⟨0, _⟩ => true | _ => false) &&
    bodies.all (fun b => !b.holds fun | .call .load _ => true | _ => false) &&
    !(ds.namesFrom (ds.length + 1) (((ds.bodyOf a).map Val.refs).getD [])).contains a

/-- A source's term with each use of a name that reads its source's root
(`Decls.readsRootAt`) read as the name's bodies, `n` deep, so that a `$`
path a body writes reads the root of the source where the use landed,
as a `$` path the term writes there does (ruling 36). -/
def Decls.rootNamesIn (ds : Decls) : ℕ → Val → Val
  | 0, v => v
  | n + 1, v => v.mapNames fun a => if ds.readsRootAt a then (ds.bodyOf a).map (ds.rootNamesIn n) else none

/-- How a source's term is read where it lands: at the entry document's
root (`glob`), where its root is that root, with its `$$` read as `$`,
and anywhere else from its own root (`Val.rootAt`), each use of a name
that reads its source's root read as its bodies first
(`Decls.rootNamesIn`). -/
def Decls.landedAt (ds : Decls) (glob : Bool) (t : Val) : Val :=
  (ds.rootNamesIn (ds.length + 1) t).rootAt (if glob then none else some 0)

/-- What a load written `p` in the source named `src` reads as, `rd`
reading a source's term in: the term the document declares for the
source it names (`loadPath`, `Decls.source?`), read in by `rd`, whole
wherever it lands, its declarations and destructures read in its own
scope (ruling 36). None, a load the reading can't make, for a source
the document declares no term for, one no source may be loaded with,
and one `seen` holds, a cycle. The term is read from its own root where
it lands, `glob` whether that is the entry document's root
(`Decls.landedAt`). -/
def Decls.readLoad (ds : Decls) (rd : String → Val → Val) (glob : Bool) (seen : List String)
    (src : String) (p : String) : Option Val :=
  (loadPath src p).bind fun q =>
    if q ∈ seen then none else (ds.source? q).map fun t => rd q (ds.landedAt glob t)

/-- A term written in the source named `src` with the sources it loads
read in, `n` deep, `seen` the sources it's being read into, `glob`
whether its top is the entry document's root: each `@"p"` read as
`Decls.readLoad` reads it, that term's own sources read in from there.
A load the reading can't make stays as written, which makes the
document an `error`. Each step of a chain reads a source not yet seen,
so a depth past the number of sources reads every chain to its end. -/
def Decls.loadIn (ds : Decls) : ℕ → List String → String → Bool → Val → Val
  | 0, _, _, _, v => v
  | n + 1, seen, src, glob, v =>
    v.mapLoadsTop (fun p _ => ds.readLoad (fun q => ds.loadIn n (q :: seen) q glob) glob seen src p)
      (fun p _ => ds.readLoad (fun q => ds.loadIn n (q :: seen) q false) false seen src p)

mutual
/-- The arguments of each load a term writes, at any depth. -/
def Val.loads : Val → List (List Val)
  | .call .load args => [args]
  | .call _ args => ldItems args
  | .len c => c.loads
  | .map fs spread _ => ldFields fs ++ ldSpread spread
  | .list items spread _ => ldItems items ++ ldSpread spread
  | .or arms => ldArms arms
  | .pref _ x => x.loads
  | .meet a b => a.loads ++ b.loads
  | .nof n cs => n.loads ++ ldItems cs
  | .must c _ => c.loads
  | .when c t e => c.loads ++ t.loads ++ ldSpread e
  | .contains c n => c.loads ++ n.loads
  | .rest t cs => t.loads ++ ldCovers cs
  | .select s arms d => s.loads ++ ldPairs arms ++ ldSpread d
  | .filter s c => s.loads ++ c.loads
  | .ride _ v _ => v.loads
  | .link v _ => v.loads
  | _ => []

def ldFields : List (String × Bool × Val) → List (List Val)
  | [] => []
  | (_, _, v) :: fs => v.loads ++ ldFields fs

def ldItems : List Val → List (List Val)
  | [] => []
  | v :: vs => v.loads ++ ldItems vs

def ldSpread : Option Val → List (List Val)
  | none => []
  | some s => s.loads

def ldArms : List (ℕ × Val) → List (List Val)
  | [] => []
  | (_, a) :: arms => a.loads ++ ldArms arms

def ldPairs : List (Val × Val) → List (List Val)
  | [] => []
  | (p, r) :: ps => p.loads ++ r.loads ++ ldPairs ps

def ldCovers : List Cover → List (List Val)
  | [] => []
  | (c, k, m) :: cs => ldSpread c ++ ldSpread k ++ ldSpread m ++ ldCovers cs
end

/-- The sources a term written in the source named `src` reads, `n`
deep, `seen` the sources it's being read into: each source it loads that
`Decls.loadIn` reads in, and those that source's term and the names it
declares read in turn. -/
def Decls.sourcesRead (ds : Decls) : ℕ → List String → String → Val → List String
  | 0, _, _, _ => []
  | n + 1, seen, src, v => v.loads.flatMap fun a => match (loadArg? a).bind (loadPath src) with
    | none => []
    | some q => if q ∈ seen then [] else match ds.source? q with
      | none => []
      | some t => q :: (t :: (ds.filter fun d => scopeOf d.1 == some q).map (·.2)).flatMap
          (ds.sourcesRead n (q :: seen) q)

/-- The terms a document writes destructures in, each beside the source
it's written in: its schema, each body, a body a source declares in
that source, and the term of each source the document reads (`read`),
so that a destructure binds its names wherever it's written, a body
used or not, as both ports bind them. -/
def Decls.takeSites (ds : Decls) (S : Val) (read : List String) : List (String × Val) :=
  ("", S) :: ((ds.filter fun d => !sourceName d.1 && (scopeOf d.1).all read.contains).map fun d =>
      ((scopeOf d.1).getD "", d.2)) ++
    read.eraseDups.filterMap fun q => (ds.source? q).map fun t => (q, t)

/-- The sources a document reads: those its schema and its own bodies
load, and those each of them loads in turn (`Decls.sourcesRead`). -/
def Decls.readSources (ds : Decls) (S : Val) : List String :=
  (S :: (ds.filter fun d => !sourceName d.1 && !scopedDecl d.1).map (·.2)).flatMap
    (ds.sourcesRead (ds.sourceCount + 1) [] "")

/-- The names a document's destructures bind, wherever they're written
(`Decls.takeSites`, `Decls.takeBindsIn`). -/
def Decls.takeBinds (ds : Decls) (S : Val) : Decls :=
  (ds.takeSites S (ds.readSources S)).flatMap fun s => ds.takeBindsIn s.1 s.2

/-- Whether a document's destructure, wherever it's written
(`Decls.takeSites`), asks for a name its source doesn't publish, or
publishes without declaring it (`nil`), which makes the document an
error whether or not anything reads the name, and a body's whether or
not anything uses the body, as every declaration is read: a wildcard,
`{ % }`, asks for every name the source publishes. -/
def Decls.takesLeft (ds : Decls) (S : Val) : Bool :=
  (ds.takeSites S (ds.readSources S)).any fun s => ds.takesLeftIn s.1 s.2

mutual
/-- The loads a term standing at `pos` writes where what they read lands
at a place of the tree (`Val.anchored`), each with that place: under a
map's member, a list's element, a meet's side, a disjunction's arm, a
preference or a rider. A load in a template lands at each member, and
one in a call's argument where the call puts it, so neither is listed:
each carries its source's bodies to where it lands (`Val.unlanded`). -/
def Val.loadsAt (pos : List Seg) : Val → List (List Seg × List Val)
  | .call .load args => [(pos, args)]
  | .map fs _ _ => laFields pos fs
  | .list items _ _ => laElems pos 0 items
  | .or arms => laArms pos arms
  | .pref _ x => x.loadsAt pos
  | .meet a b => a.loadsAt pos ++ b.loadsAt pos
  | .ride _ v _ => v.loadsAt pos
  | .link v _ => v.loadsAt pos
  | _ => []

def laFields (pos : List Seg) : List (String × Bool × Val) → List (List Seg × List Val)
  | [] => []
  | (k, _, v) :: fs => v.loadsAt (pos ++ [.key k]) ++ laFields pos fs

def laElems (pos : List Seg) : ℕ → List Val → List (List Seg × List Val)
  | _, [] => []
  | i, v :: vs => v.loadsAt (pos ++ [.idx i]) ++ laElems pos (i + 1) vs

def laArms (pos : List Seg) : List (ℕ × Val) → List (List Seg × List Val)
  | [] => []
  | (_, a) :: as => a.loadsAt pos ++ laArms pos as
end

/-- The name a body read at a landing is declared under: `?`, the name,
`@` and the landing's name (`pathName`), which no document can write and
nothing uses. -/
def checkName (n : String) (pos : List Seg) : String := "?" ++ n ++ "@" ++ pathName pos

/-- Each body of a name a source declares that reads its source's root
(`Decls.readsRootAt`), read once where the source lands at a place of
the tree (`Val.loadsAt`), as a body the entry document declares is read
at its root: its `$` that landing's root, declared under a name nothing
uses (`checkName`), so that a path naming nothing there is an `error`
whether or not anything uses the name (decision 135). `n` deep, `seen`
the sources being read into, the term written in `src` standing at
`pos`. -/
def Decls.landingChecks (ds : Decls) : ℕ → List String → String → List Seg → Val → Decls
  | 0, _, _, _, _ => []
  | n + 1, seen, src, pos, v => (v.loadsAt pos).flatMap fun l =>
    match (loadArg? l.2).bind (loadPath src) with
    | none => []
    | some q =>
      if q ∈ seen then []
      else match ds.source? q with
        | none => []
        | some t =>
          ((ds.filter fun d => d.1.startsWith (scopedName q "") && ds.readsRootAt d.1).map fun d =>
            (checkName d.1 l.1, ((ds.rootNamesIn (ds.length + 1) d.2).rootAt (some 0)).anchored l.1)) ++
            ds.landingChecks n (q :: seen) q l.1 t

/-- What a load of the source named `q` that lands at no place of the
tree carries to where it lands (`Val.unlanded`): for each body of a name
`q` declares that reads its source's root (`Decls.readsRootAt`), an
optional member under a name nothing writes (`checkName`) holding
`when(b, any, any)`, which admits every value and reads the body `b`
there, its `$` that landing's root (decision 136). None where `q`
declares no such body. -/
def Decls.landedReads (ds : Decls) (q : String) : Option Val :=
  let bs := ds.filter fun d => d.1.startsWith (scopedName q "") && ds.readsRootAt d.1
  if bs.isEmpty then none
  else some ((Val.map (bs.map fun d =>
      (checkName d.1 [], true, .when (ds.rootNamesIn (ds.length + 1) d.2) .any (some .any))) none false).rootAt
        (some 0))

/-- A plain load `@"p"` written in the source named `src`, met with what
its source carries to where it lands (`Decls.landedReads`). -/
def Decls.unlandedLoad (ds : Decls) (src p : String) (plain : Bool) : Option Val :=
  if plain then ((loadPath src p).bind ds.landedReads).map (.meet (.call .load [.lit (.str p)]))
  else none

mutual
/-- The term with each load that lands at no place of the tree
(`Val.loadsAt`), in a template or a call's argument, read as `k` gives
it, and each load that does left as written. -/
def Val.unlanded (k : String → Bool → Option Val) : Val → Val
  | .map fs spread closed => .map (ulFields k fs) (mlSpread k spread) closed
  | .list items spread closed => .list (ulItems k items) (mlSpread k spread) closed
  | .or arms => .or (ulArms k arms)
  | .pref r x => .pref r (x.unlanded k)
  | .meet a b => .meet (a.unlanded k) (b.unlanded k)
  | .ride rd v r => .ride rd (v.unlanded k) r
  | .link v lt => .link (v.unlanded k) lt
  | .call .load args => .call .load args
  | v => v.mapLoads k

def ulFields (k : String → Bool → Option Val) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (ky, o, v) :: fs => (ky, o, v.unlanded k) :: ulFields k fs

def ulItems (k : String → Bool → Option Val) : List Val → List Val
  | [] => []
  | v :: vs => v.unlanded k :: ulItems k vs

def ulArms (k : String → Bool → Option Val) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.unlanded k) :: ulArms k as
end

/-- The source a declaration's term is written in: a source's own term
in that source, a body in the source that scopes it, and any other in
the entry document. -/
def termSource (n : String) : String := if sourceName n then n.drop 1 else (scopeOf n).getD ""

/-- The declarations `ds` with each load in their terms that lands at no
place of the tree carrying what its source's bodies read there
(`Decls.unlandedLoad`), the bodies those of `dl`. -/
def Decls.unlandedIn (dl ds : Decls) : Decls :=
  ds.map fun d => (d.1, d.2.unlanded (dl.unlandedLoad (termSource d.1)))

/-- A document with the sources it loads read in where it loads them, as
both ports read a source in place: as deep as it declares sources, so
that a chain of loads reads to its end and a cycle never does. Its
schema and its own bodies read in from the document itself, the schema
at the root and a body below it, each body a
source declares from that source, a load of the source itself a cycle,
and the sources no longer declared, so that a source nothing loads is
no part of the document, nor are the names it declares
(`Decls.sourcesRead`). A body's term and the schema read `$$` as `$`
(`Val.rootAt`), and a source each body or the schema loads below the
root reads `$` from its own root where it lands, anchored there in the
schema (`Val.anchored`). Each body that reads its source's root is
read once more where the source lands (`Decls.landingChecks`), and at
each member or element a template or a call's argument puts it at
(`Decls.unlandedIn`). -/
def Decls.loaded (ds : Decls) (S : Val) : Decls × Val :=
  let read := ds.readSources S
  let du := (ds ++ ds.takeBinds S).unlandedIn ds
  let dl := du ++ ds.takeBinds S
  let S' := S.unlanded ((ds ++ ds.takeBinds S).unlandedLoad "")
  let own (v : Val) : Val := (dl.rootNamesIn (dl.length + 1) v).rootAt none
  ((du.filter fun d => !sourceName d.1 && (scopeOf d.1).all read.contains && !dl.readsRootAt d.1).map (fun d =>
      (d.1, dl.loadIn (ds.sourceCount + 1) (scopeOf d.1).toList ((scopeOf d.1).getD "") false (own d.2)))
      ++ ((ds.takeBinds S).filter fun d => !dl.readsRootAt d.1).map (fun d => (d.1, own d.2))
      ++ dl.landingChecks (ds.sourceCount + 1) [] "" [] S',
    (dl.loadIn (ds.sourceCount + 1) [] "" true (own S')).anchored [])

/-- Whether a term holds a load, at any depth: once the sources are read
in, one the reading couldn't make. -/
def Val.holdsLoad (v : Val) : Bool := !v.loads.isEmpty

/-- Whether a document, its sources read in, still holds a load, in its
schema or in a body: one the reading couldn't make. -/
def Decls.loadsLeft (ds : Decls) (S : Val) : Bool :=
  (ds.loaded S).2.holdsLoad || ((ds.loaded S).1.any fun d => d.2.holdsLoad) || ds.takesLeft S

/-- A variable's step: the text of the scalar the calling program binds
it to, a string as itself, a number as `Number.text` writes it and a
boolean as `true` or `false`, as both ports take a step only from a
scalar. A variable bound to nothing, to `null`, to a container or to
any other term, one that generates text among them, names no step. -/
def Decls.bindSeg (ds : Decls) : Seg → Option Seg
  | .var n =>
    match ds.filter (·.1 == "$" ++ n) with
    | [(_, .lit (.str s))] => some (.key s)
    | [(_, .lit (.num x))] => some (.key x.text)
    | [(_, .lit (.bool b))] => some (.key (if b then "true" else "false"))
    | _ => none
  | s => some s

/-- The term a written path names in a root: the path with each
variable bound (`Decls.bindSeg`), read by `Val.atW`. -/
def Decls.pathAt (ds : Decls) (root : Val) (p : List Seg) : Option Val :=
  (p.mapM ds.bindSeg).bind root.atW

/-- The term a written path names at a body's own place, a declared
name's own place (`Seg.own`) its first step, as both ports read a body
there: the rest of the path read in the normal form of that name's
bodies met, the body's own members among them. -/
def Decls.bodyAt (ds : Decls) : List Seg → Option Val
  | .own n :: p =>
    match ds.filter (fun d => d.1 == n) with
    | [] => none
    | bs => ds.pathAt (normaliseD ds (ds.readU (bs.foldl (fun acc d => .meet acc d.2) .any))) p
  | _ => none

/-- Whether a path starts at a declared name's own place (`Seg.own`), as
only a relative path a body writes does once it's placed. -/
def ownPath : List Seg → Bool
  | .own _ :: _ => true
  | _ => false

/-- The term a written path names where a selection still to be made
stands on its way, in the last of the roots that holds the path's first
step: what the selection's place supplies there (`Val.suppliesU`), read
as a term that waits on the selection (`Val.atU`). -/
def Decls.waitAt (ds : Decls) (roots : List Val) (p : List Seg) : Option Val :=
  match roots.reverse.find? (fun root => (ds.pathAt root (p.take 1)).isSome), p.mapM ds.bindSeg with
  | some root, some q => if root.suppliesU false q then some (root.atU q) else none
  | _, _ => none

/-- The term a written path names in the first of the roots it names
something in, or, for a path from a name's own place (`ownPath`), at a
body's own place, which no root holds and no path the schema writes
reaches: in the first of the places `bs` it names something in
(`Decls.bodyRoots`), and else in the normal form of the name's bodies
(`Decls.bodyAt`). A path that names nothing so, into a place that
holds a selection the schema leaves to the data, names what the place
supplies (`Decls.waitAt`, ruling 124). -/
def Decls.pathIn (ds : Decls) (roots : List Val) (p : List Seg) (bs : List Val := []) : Option Val :=
  ((roots.findSome? fun root => ds.pathAt root p).or
    (if ownPath p then (bs.findSome? fun root => ds.pathAt root p).or (ds.bodyAt p) else none)).or
    (ds.waitAt (if ownPath p then bs else roots) p)

/-- The term at a path as a call reads it for data: each key the term
holds read where the path lands, the steps of the path its position
from the top (`Val.keysIn`, ruling 93). A path from a name's own place
(`ownPath`) has no place of its own until a use gives the body one, so
its term stays as written. -/
def Decls.dataBody (ds : Decls) (p : List Seg) (w : Val) : Val :=
  if ownPath p then w else w.keysIn (((p.mapM ds.bindSeg).getD p).map .seg) true

/-- The declarations a document's paths make: each path's name, declared
as the term at the path in the first of the roots it names something
in, or of the places `bs` for a path a body writes, with that term's
own paths read as names too. A path to nothing declares nothing. A path
that the terms `us`, a body or one of these terms reads as data
(`Val.dataRefs`) is declared under its name as data too (`dataName`),
as the term with its keys read where the path lands
(`Decls.dataBody`), where a copy reads them where the copy stands. -/
def Decls.ofPaths (ds : Decls) (roots : List Val) (ps : List (List Seg)) (bs : List Val := [])
    (us : List Val := []) : Decls :=
  let plain : Decls := ps.filterMap fun p => (ds.pathIn roots p bs).map fun w => (pathName p, w.named)
  let used : List String :=
    (us.flatMap fun u => u.named.refs) ++ (ds.flatMap fun d => d.2.named.refs) ++ plain.flatMap fun d => d.2.refs
  plain ++ ps.filterMap fun p =>
    if used.contains (dataName p) then
      (ds.pathIn roots p bs).map fun w => (dataName p, (ds.dataBody p w).named)
    else none

/-- Whether a path names a place, as every path does but a reference
into an `emit`'s node (`Seg.node`) and a path in a link's template that
starts at the link's target (`landsPath`), which names one only once
the template lands there. -/
def placePath (p : List Seg) : Bool := p.head? != some .node && !landsPath p

/-- The paths a document writes: in the schema as read and in every body,
each that names a place (`placePath`). -/
def Decls.docPaths (ds : Decls) (S : Val) : List (List Seg) :=
  (((ds.read S).paths ++ ds.paths).filter placePath).eraseDups

mutual
/-- The relative paths the key of a keyed `pack` keeps as written, at
any depth: those that read the child's own place (`plKeyRest`). -/
def Val.keyRels : Val → List (List Seg)
  | .call .pack [d, t, k] => d.keyRels ++ t.keyRels ++ k.paths.filter relPath ++ k.keyRels
  | .len c => c.keyRels
  | .map fs spread _ => krFields fs ++ krSpread spread
  | .list items spread _ => krItems items ++ krSpread spread
  | .or arms => krArms arms
  | .pref _ x => x.keyRels
  | .meet a b => a.keyRels ++ b.keyRels
  | .nof n cs => n.keyRels ++ krItems cs
  | .must c _ => c.keyRels
  | .when c t e => c.keyRels ++ t.keyRels ++ krSpread e
  | .contains c n => c.keyRels ++ n.keyRels
  | .rest t cs => t.keyRels ++ krCovers cs
  | .select s arms d => s.keyRels ++ krPairs arms ++ krSpread d
  | .filter s c => s.keyRels ++ c.keyRels
  | .call _ args => krItems args
  | .ride _ v _ => v.keyRels
  | .link v t => v.keyRels ++ t.keyRels
  | _ => []

def krPairs : List (Val × Val) → List (List Seg)
  | [] => []
  | (p, r) :: ps => p.keyRels ++ r.keyRels ++ krPairs ps

def krCovers : List Cover → List (List Seg)
  | [] => []
  | (c, k, m) :: cs => krSpread c ++ krSpread k ++ krSpread m ++ krCovers cs

def krFields : List (String × Bool × Val) → List (List Seg)
  | [] => []
  | (_, _, v) :: fs => v.keyRels ++ krFields fs

def krItems : List Val → List (List Seg)
  | [] => []
  | v :: vs => v.keyRels ++ krItems vs

def krSpread : Option Val → List (List Seg)
  | none => []
  | some s => s.keyRels

def krArms : List (ℕ × Val) → List (List Seg)
  | [] => []
  | (_, a) :: as => a.keyRels ++ krArms as
end

/-- The paths a document writes that must name something: every path
that names a place but one `maybe` or a `filter`'s condition forgives
(`Val.forgive`), and one a keyed `pack`'s key keeps as written, which
waits on the output the key makes (`Val.keyRels`). -/
def Decls.strictPaths (ds : Decls) (S : Val) : List (List Seg) :=
  let kept := (ds.read S).keyRels ++ ds.foldl (fun acc (d : String × Val) => acc ++ d.2.keyRels) []
  (((ds.read S).forgive.paths ++ ds.foldl (fun acc (d : String × Val) => acc ++ d.2.forgive.paths) []).filter
    fun p => placePath p && !kept.contains p).eraseDups

/-! ## The results of a selection read apart

A selection the data decides takes one of its results, so no document
goes round a cycle that passes through two of them (decision 158). Each
selection carries a label for the choice it makes (`Val.labelF`), and
where a name refers to itself with no key between, the results of each
choice are read apart: a name a result writes is read, from there on,
where the choice takes that result (`Decls.apartAt`). What is left is a
cycle one result closes. -/

/-- The terms a term holds directly, in the order written. -/
def Val.kids : Val → List Val
  | .len c | .pref _ c | .must c _ | .ride _ c _ => [c]
  | .map fs spread _ => fs.map (·.2.2) ++ spread.toList
  | .list items spread _ => items ++ spread.toList
  | .or arms => arms.map (·.2)
  | .meet a b | .contains a b | .filter a b | .link a b => [a, b]
  | .nof n cs => n :: cs
  | .when c t e => c :: t :: e.toList
  | .rest t cs => t :: cs.flatMap fun c => c.1.toList ++ c.2.1.toList ++ c.2.2.toList
  | .select s arms d => s :: arms.flatMap (fun a => [a.1, a.2]) ++ d.toList
  | .call _ args => args
  | _ => []

/-- The term with each term it holds directly read by `f`, which takes
the place it stands at too: a member's and an element's a step beneath
`pos`, the term's own, and a spread's beneath `Seg.node`. -/
def Val.overKids (f : List Seg → Val → Val) (pos : List Seg) : Val → Val
  | .len c => .len (f pos c)
  | .map fs spread closed =>
    .map (fs.map fun m => (m.1, m.2.1, f (pos ++ [.key m.1]) m.2.2)) (spread.map (f (pos ++ [.node]))) closed
  | .list items spread closed =>
    .list (items.zipIdx.map fun e => f (pos ++ [.idx e.2]) e.1) (spread.map (f (pos ++ [.node]))) closed
  | .or arms => .or (arms.map fun a => (a.1, f pos a.2))
  | .pref r x => .pref r (f pos x)
  | .meet a b => .meet (f pos a) (f pos b)
  | .nof n cs => .nof (f pos n) (cs.map (f pos))
  | .must c m => .must (f pos c) m
  | .when c t e => .when (f pos c) (f pos t) (e.map (f pos))
  | .contains c n => .contains (f pos c) (f pos n)
  | .rest t cs => .rest (f pos t) (cs.map fun c => (c.1.map (f pos), c.2.1.map (f pos), c.2.2.map (f pos)))
  | .select s arms d => .select (f pos s) (arms.map fun a => (f pos a.1, f pos a.2)) (d.map (f pos))
  | .filter s c => .filter (f pos s) (f pos c)
  | .call g args => .call g (args.map (f pos))
  | .ride k v r => .ride k (f pos v) r
  | .link v t => .link (f pos v) (f pos t)
  | v => v

/-- Whether a name is one a path is read as (`pathName`): `$` alone, or
`$` and a step, so that a variable's name, `$` and a letter, and an
arm's own name (`Val.armed`), `$|`, are no path's. -/
def pathNamed (n : String) : Bool :=
  match n.toList with
  | ['$'] => true
  | '$' :: c :: _ => c == '.' || c == '#' || c == '$' || c == '^' || c == '%'
  | _ => false

/-- The name a path is read as (`pathName`), of an arm's own name for it
(`Val.armed`); any other name as it is. -/
def unarmed (n : String) : String :=
  match n.toList with
  | '$' :: '|' :: cs => String.mk (cs.dropWhile fun c => c == '|' || c.isDigit)
  | _ => n

/-- Whether a term reads the same wherever it stands: it holds no name
but a path's (`pathNamed`), no term a place settles (`Val.isUnbound`),
no address of a source still to land (`Val.isRootAddr`), where any other
is text, and no path that starts from where it stands, as one that
starts from a body's own place (`Seg.own`) doesn't. -/
def Val.placeless (v : Val) : Bool :=
  !v.holds fun
    | .alias n => !pathNamed n
    | .path p => p.any fun | .up _ | .node | .lands _ => true | _ => false
    | w => w.isUnbound || w.isRootAddr

/-- The label of the choice a selection at `pos` makes: its scrutinee
and its patterns, held as data (`Val.quote`), each path as its name
(`Val.named`), in an arm too (`unarmed`), beside `pos` where one of them
reads otherwise elsewhere (`Val.placeless`). Selections one label names
take the same result, whatever the data. -/
def choiceLabel (pos : List Seg) (s : Val) (arms : List (Val × Val)) : Data :=
  let c := (Val.select s (arms.map fun a => (a.1, .any)) none).named.mapNames fun n => some (.alias (unarmed n))
  .list (c.quote :: if c.placeless then [] else pos.map Seg.quote)

/-- The key a label is held under in the record of a pattern's rider,
under the prefix both ports refuse in a document's key. -/
def choiceKey : String := "\u0000aontu_choice"

/-- Whether a term is a key or a literal, which no data decides. -/
def Val.isFixed : Val → Bool
  | .key | .lit _ => true
  | _ => false

/-- A selection carrying the label `l` as metadata of its first pattern,
which no reading of a pattern sees. -/
def Val.withLabel (l : Data) : Val → Val
  | .select s ((p, r) :: arms) d => .select s ((.ride .metadata p [(choiceKey, l)], r) :: arms) d
  | v => v

/-- The term with each selection it holds, `n` deep, carrying its label
(`choiceLabel`), `pos` the term's place. One that chooses by keys and
literals alone (`Val.isFixed`) carries none. -/
def Val.labelF : ℕ → List Seg → Val → Val
  | 0, _, v => v
  | n + 1, pos, v =>
    match v with
    | .select s arms _ =>
      if s.isFixed && arms.all (·.1.isFixed) then v.overKids (Val.labelF n) pos
      else (v.overKids (Val.labelF n) pos).withLabel (choiceLabel pos s arms)
    | _ => v.overKids (Val.labelF n) pos

/-- The label the arms of a selection carry, if any (`Val.labelF`). -/
def choiceOf : List (Val × Val) → Option Data
  | (.ride .metadata _ [(k, l)], _) :: _ => if k = choiceKey then some l else none
  | _ => none

/-- The choices the selections of a term make, `n` deep: each label they
carry, with the number of results it has, the default's among them. -/
def Val.choicesF : ℕ → Val → List (Data × ℕ)
  | 0, _ => []
  | n + 1, v =>
    (match v with
      | .select _ arms _ => ((choiceOf arms).map (·, arms.length + 1)).toList
      | _ => []) ++ v.kids.flatMap (Val.choicesF n)

/-- The term as it reads, `n` deep, where the choice labelled `l` takes
its result `o`, or outside its results, `o` none: a selection of that
choice is the result it takes, `nil` where it has no default to take, and
outside them each of its results reads as it does where it's taken. A
name reads as the name `nm` gives it for the result. -/
def Val.apartF (l : Data) (nm : ℕ → String → String) : ℕ → Option ℕ → Val → Val
  | 0, _, v => v
  | n + 1, o, v =>
    match v, o with
    | .alias a, some i => .alias (nm i a)
    | .select s arms d, _ =>
      if choiceOf arms = some l then
        match o with
        | some i => Val.apartF l nm n o ((((arms.map (·.2))[i]?).or d).getD .nil)
        | none =>
          .select s (arms.zipIdx.map fun a => (Val.apartF l nm n none a.1.1, Val.apartF l nm n (some a.2) a.1.2))
            (d.map (Val.apartF l nm n (some arms.length)))
      else v.overKids (fun _ => Val.apartF l nm n o) []
    | _, _ => v.overKids (fun _ => Val.apartF l nm n o) []

/-- The names that refer to each other with no key between, one of them
through a selection its body makes the choice labelled `l` by: those a
cycle through the choice's results can pass. -/
def Decls.apartNames (ds : Decls) (l : Data) : List String :=
  let made := (ds.filter fun b => (b.2.choicesF b.2.size).any (·.1 == l)).map (·.1)
  ds.names.eraseDups.filter fun n =>
    let from_n := ds.reach ds.succUnguarded n
    made.any fun m => from_n.contains m && (ds.reach ds.succUnguarded m).contains n

/-- A document with the results of one choice read apart, `c` its label
and the number of its results, `k` telling it from the choices read so
before it: beside each name on a cycle the choice could be on
(`Decls.apartNames`), one name for each result, its bodies the name's as
they read where the choice takes that result, which the names written in
that result become (`Val.apartF`). -/
def Decls.apartAt (d : Decls × Val) (k : ℕ) (c : Data × ℕ) : Decls × Val :=
  let on := d.1.apartNames c.1
  let nm (i : ℕ) (n : String) : String := if on.contains n then s!"{n}\u0000{k}:{i}" else n
  let rd (o : Option ℕ) (v : Val) : Val := v.apartF c.1 nm v.size o
  (d.1.map (fun b => (b.1, rd none b.2)) ++ (List.range c.2).flatMap fun i =>
    (d.1.filter (on.contains ·.1)).map fun b => (nm i b.1, rd (some i) b.2), rd none d.2)

/-- The choices the selections of a document make (`Val.choicesF`). -/
def Decls.choices (ds : Decls) (S : Val) : List (Data × ℕ) :=
  (S.choicesF S.size ++ ds.flatMap fun b => b.2.choicesF b.2.size).eraseDups

/-- A document with the results of each choice of `cs` read apart
(`Decls.apartAt`), one choice after another, until no name refers to
itself with no key between, or one does through bodies that hold no
selection, a cycle whatever is taken. -/
def Decls.apart : List (Data × ℕ) → Decls × Val → Decls × Val
  | [], d => d
  | c :: cs, d =>
    if d.1.guardedB || !Decls.guardedB (d.1.filter fun b => (b.2.choicesF b.2.size).isEmpty) then d
    else Decls.apart cs (Decls.apartAt d cs.length c)

/-! ## The parent type of a recursive name

Ruling 169: the parent type of a name that refers to itself refers to
itself too, each level the parent type of the name's own. It's a name of
its own, `liftName`, whose body is the parent type of the name's body
as the body reads on its own (`Decls.callsMade`), with each recursive
name in it read as that name's parent type in turn. So it stays a
residual where a recursion does, and unfolds a level where a map or a
list meets it. -/

/-- What the name of a parent type ends with, which no name a document
writes and no file's path holds. -/
def liftMark : Char := '\u0000'

/-- How many parent types a name stands above the name a document
declares: the marks it ends with. -/
def liftDepth (n : String) : ℕ := (n.toList.reverse.takeWhile (· == liftMark)).length

/-- The name a parent type is the parent type of, however far above. -/
def liftBase (n : String) : String := String.mk (n.toList.reverse.dropWhile (· == liftMark)).reverse

/-- The name `k` parent types above `n`. Four parent types above any
value is above every kind, so the fourth is its own parent type. -/
def liftName (n : String) (k : ℕ := 1) : String :=
  liftBase n ++ String.mk (List.replicate (min 4 (liftDepth n + k)) liftMark)

/-- The parent type of a term as the declarations `ds` read it: each
name `Val.super` leaves that refers to itself read as the name of its
parent type. The parent type of a copy still to be made is the copy of
its value's. -/
def Decls.lift (ds : Decls) (v : Val) : Val :=
  let up (x : Val) : Val := x.super.mapNames fun n =>
    if 0 < liftDepth n || ds.recursiveB n then some (.alias (liftName n)) else none
  match v with
  | .call .copy [x] => .call .copy [up x]
  | v => up v

/-- Whether a term reads the parent type of a name (`liftName`). -/
def Val.lifts (v : Val) : Bool := v.refs.any (0 < liftDepth ·)

mutual
/-- The term with each preference whose parent type under `f` reads the
parent type of a name written as its two arms, `x | super(x)`, at any
depth the language reads one at. `Meet`'s own reading of a preference
lifts it by `Val.super`, which leaves a name as it stands. -/
def Val.parented (f : Val → Val) : Val → Val
  | .pref r x =>
    if (f x).lifts then .or [(r, x.parented f), (0, (f x).parentOf)] else .pref r (x.parented f)
  | .map fs s c => .map (paFields f fs) (paSpread f s) c
  | .list items s c => .list (paItems f items) (paSpread f s) c
  | .or arms => .or (paArms f arms)
  | .meet a b => .meet (a.parented f) (b.parented f)
  | .ride k v r => .ride k (v.parented f) r
  | .link v t => .link (v.parented f) t
  | .select s arms d => .select s (paPairs f arms) (paSpread f d)
  | .call g args => if g == .each || g == .pack || g == .emit || g == .copy then .call g (paItems f args) else .call g args
  | v => v

def paFields (f : Val → Val) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.parented f) :: paFields f fs

def paItems (f : Val → Val) : List Val → List Val
  | [] => []
  | v :: vs => v.parented f :: paItems f vs

def paSpread (f : Val → Val) : Option Val → Option Val
  | none => none
  | some s => some (s.parented f)

def paArms (f : Val → Val) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.parented f) :: paArms f arms

def paPairs (f : Val → Val) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p, r.parented f) :: paPairs f ps
end

/-- The disjunction `arms`, or the preference it's the two arms of, the
second its parent type (`Val.parentOf`). -/
def ofArms : List (ℕ × Val) → Val
  | [(r, x), (0, .ride .parent _ _)] => .pref r x
  | arms => .or arms

mutual
/-- The term with each preference `Val.parented` or `Decls.nodeChosen`
wrote as its two arms written as itself, so that `Val.super` lifts the
value it prefers once. -/
def Val.unparented : Val → Val
  | .or arms => ofArms (upArms arms)
  | .pref r x => .pref r x.unparented
  | .map fs s c => .map (upFields fs) (upSpread s) c
  | .list items s c => .list (upItems items) (upSpread s) c
  | .meet a b => .meet a.unparented b.unparented
  | .ride k v r => .ride k v.unparented r
  | .link v t => .link v.unparented t
  | .select s arms d => .select s (upPairs arms) (upSpread d)
  | .call g args => if g == .each || g == .pack || g == .emit || g == .copy then .call g (upItems args) else .call g args
  | v => v

def upFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.unparented) :: upFields fs

def upItems : List Val → List Val
  | [] => []
  | v :: vs => v.unparented :: upItems vs

def upSpread : Option Val → Option Val
  | none => none
  | some s => some s.unparented

def upArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.unparented) :: upArms arms

def upPairs : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p, r.unparented) :: upPairs ps
end

/-- The names of parent types among `ns`, and those their bodies read,
within `k` rounds. -/
def Decls.liftsFrom (ds : Decls) : ℕ → List String → List String
  | 0, ns => ns
  | k + 1, ns =>
    let more := (ns.flatMap fun n =>
      ((ds.bodies (liftBase n)).flatMap fun b => b.unparented.refs).filterMap fun m =>
        if (0 < liftDepth m || ds.recursiveB m) && !ns.contains (liftName m (liftDepth n)) then
          some (liftName m (liftDepth n)) else none).eraseDups
    if more.isEmpty then ns else ds.liftsFrom k (ns ++ more)

/-- The body `Decls.withLifts` holds for a parent type, and
`Decls.withOpens` for an opened name, none where
`Decls.callsMade` has made it. -/
def liftHeld : Val → Option Val
  | .map (("", true, .alias _) :: ("=", true, b) :: _) _ _ => some b
  | _ => none

/-! ## A recursive name under a copy

A `copy(v)` and an `open(v)` lift the seals of `v` at every level, a
level a recursion unfolds later among them (ruling 164): with
`%T = close({a: 1, k?: %T})`, `x: copy(%T)` takes a key more in `x` and
in `x.k`. A recursive name stays a residual until something meets it, so
what the calls read refers to a name of its own, `openName`, whose body
is the name's own with its seals lifted (`Val.lifted`) and each
recursive name outside its templates read so in turn. Under a `close()`
the name keeps its definition's seals, as both ports have it. -/

/-- What the name of an opened body ends with, before the marks of a
parent type (`liftMark`), which no name a document writes holds. -/
def openMark : Char := '\u0001'

def isOpenName (n : String) : Bool := (liftBase n).toList.getLast? == some openMark

def openName (n : String) : String :=
  if isOpenName n then n else (liftBase n).push openMark ++ String.mk (List.replicate (liftDepth n) liftMark)

/-- The name a document declares, of which `n` is the opened one, a
parent type, or both. -/
def openBase (n : String) : String := if isOpenName n then (liftBase n).dropRight 1 else liftBase n

/-- The term with each declared name it reads outside its templates read
opened, but a name that refers to itself with no key between, which
stays, so that the alias-cycle rule finds it. -/
def Decls.openedIn (ds : Decls) : Val → Val :=
  Val.walk Fn.landsArg (fun v => match v with
    | .alias n =>
      if ds.unguardedB (openBase n) || (ds.bodies (openBase n)).isEmpty then none else some (.alias (openName n))
    | _ => none) (some id) id

/-- Whether a term reads a recursive name, at any number of names. -/
def Decls.reachesRec (ds : Decls) (v : Val) : Bool :=
  v.refs.any fun m => ds.recursiveB (openBase m) || (ds.reach ds.succ (openBase m)).any ds.recursiveB

/-- Whether a meet holds a bare `close()`. -/
def Val.shutsHere : Val → Bool
  | .meet a b => a.shutsHere || b.shutsHere
  | .ride .seals .any _ => true
  | _ => false

def Val.openedName : Val → Option Val
  | .alias n => if isOpenName n then some (.alias n) else none
  | .ride (.sealed _) v _ => v.openedName
  | _ => none

/-- A copy of its arguments, and an opened name for a copy of one, which
is open already and stays a residual. -/
def openedCopy : List Val → Val
  | [v] => v.openedName.getD (.call .copy [v])
  | vs => .call .copy vs

mutual
/-- The term with what each `copy` and each `open` in it takes read by
`g`, innermost first, but a copy a `close()` stands over (`shut`). -/
def Val.copiesBy (g : Val → Val) (shut : Bool) : Val → Val
  | .call .copy args => openedCopy (if shut then cbItems g false args else (cbItems g false args).map g)
  | .ride .opened v r => .ride .opened (g (v.copiesBy g false)) r
  | .ride (.sealed own) v r => .ride (.sealed own) (v.copiesBy g true) r
  | .len c => .len (c.copiesBy g false)
  | .map fs s c => .map (cbFields g (shut || c) fs) (cbSpread g (shut || c) s) c
  | .list items s c => .list (cbItems g (shut || c) items) (cbSpread g (shut || c) s) c
  | .or arms => .or (cbArms g shut arms)
  | .pref r x => .pref r (x.copiesBy g shut)
  | .meet a b =>
    .meet (a.copiesBy g (shut || a.shutsHere || b.shutsHere)) (b.copiesBy g (shut || a.shutsHere || b.shutsHere))
  | .ride k v r => .ride k (v.copiesBy g shut) r
  | .link v t => .link (v.copiesBy g shut) (t.copiesBy g false)
  | .select s arms d => .select s (cbPairs g shut arms) (cbSpread g shut d)
  | .call f args => .call f (cbItems g false args)
  | v => v
termination_by structural v => v

def cbFields (g : Val → Val) (shut : Bool) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.copiesBy g shut) :: cbFields g shut fs
termination_by structural fs => fs

def cbItems (g : Val → Val) (shut : Bool) : List Val → List Val
  | [] => []
  | v :: vs => v.copiesBy g shut :: cbItems g shut vs
termination_by structural vs => vs

def cbSpread (g : Val → Val) (shut : Bool) : Option Val → Option Val
  | none => none
  | some s => some (s.copiesBy g shut)
termination_by structural s => s

def cbArms (g : Val → Val) (shut : Bool) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.copiesBy g shut) :: cbArms g shut arms
termination_by structural arms => arms

def cbPairs (g : Val → Val) (shut : Bool) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p, r.copiesBy g shut) :: cbPairs g shut ps
termination_by structural ps => ps
end

/-- The opened names among `ns`, and those their bodies read, within `k`
rounds. -/
def Decls.opensFrom (ds : Decls) : ℕ → List String → List String
  | 0, ns => ns
  | k + 1, ns =>
    let more := ((ns.flatMap fun n => (ds.openedIn ((ds.env (openBase n)).getD .any).lifted).refs.map liftBase).filter
      fun m => isOpenName m && !ns.contains m).eraseDups
    if more.isEmpty then ns else ds.opensFrom k (ns ++ more)

/-- A document with each recursion a `copy` or an `open` in it takes read
as an opened name, and each such name declared, its body held as
`Decls.withLifts` holds a parent type's until `Decls.callsMade` makes
it. -/
def Decls.withOpens (ds : Decls) (S : Val) : Decls × Val :=
  let g v := if ds.reachesRec v then ds.openedIn v else v
  let d : Decls := ds.map fun d => (d.1, d.2.copiesBy g false)
  let S' := S.copiesBy g false
  (d ++ (d.opensFrom ds.length (((S'.refs ++ d.flatMap (·.2.refs)).map liftBase).filter isOpenName).eraseDups).map
      fun n => (n, .map [("", true, .alias n), ("=", true, d.openedIn ((d.env (openBase n)).getD .any).lifted)] none false),
    S')

/-- A document's declarations with each parent type of a recursive name
that they or the schema `S` read declared. `Decls.callsMade` makes its
body from the name's own, which its second member holds here; the first
refers to the name itself, so that it stays a name until then. -/
def Decls.withLifts (ds : Decls) (S : Val) : Decls :=
  ds ++ (ds.liftsFrom (4 * ds.length)
    ((S.refs ++ ds.flatMap (·.2.refs)).filter fun n => 0 < liftDepth n).eraseDups).map
      fun n => (n, .map [("", true, .alias n), ("=", true,
        (((ds.env (liftBase n)).map fun b => (liftHeld b).getD b).getD .any).unparented)] none false)

/-- A document with each recursion under a copy opened
(`Decls.withOpens`), each preference over a recursive name written as
its two arms (`Val.parented`), and the parent types they read declared
(`Decls.withLifts`). -/
def Decls.lifted (ds : Decls) (S : Val) : Decls × Val :=
  let o := ds.withOpens S
  let d : Decls := o.1.map fun d => (d.1, d.2.parented o.1.lift)
  (d.withLifts (o.2.parented o.1.lift), o.2.parented o.1.lift)

/-! ## A check that waits for the data -/

/-- The domains a term in normal form can still turn out in, `n` deep:
those of any arm of a choice, and those every side of a meet shares. -/
def Val.mayDoms : ℕ → Val → List Dom
  | 0, v => v.doms
  | n + 1, v =>
    match v with
    | .or arms => (arms.flatMap fun a => Val.mayDoms n a.2).eraseDups
    | .meet a b => (Val.mayDoms n a).filter ((Val.mayDoms n b).contains ·)
    | .pref _ x | .ride _ x _ | .link x _ => Val.mayDoms n x
    | v => v.doms

/-- Whether a term in normal form generates a value, a default's among
them. -/
def Decls.hasValue (ds : Decls) (w : Val) : Bool := (genD ds w.unride.visible).isSome

/-- Whether a term is a name. -/
def Val.isName : Val → Bool
  | .alias _ => true
  | _ => false

/-- Whether a term is a `match`. -/
def Val.isMatch : Val → Bool
  | .select _ _ _ => true
  | _ => false

/-- Whether a term in normal form has no value yet: a call that waits,
a kind, a bound or a choice that generates nothing, and a `match` whose
subject does. A default is a value, and so is a map or a list whatever it
holds. -/
def Decls.noValue (ds : Decls) (w : Val) : Bool :=
  w.stalls || match w.unride with
  | .lit _ | .addr _ | .map _ _ _ | .list _ _ _ | .nil | .nothing | .absent | .alias _ | .path _
  | .filter _ _ | .call _ _ | .hole | .key | .keyUp _ => false
  | .select s _ _ => !ds.hasValue (normaliseD ds s)
  | u => !u.dead && !ds.hasValue w

/-- Whether a term holds a path the document reads (`pathName`). -/
def Val.readsPath (v : Val) : Bool :=
  v.holds fun
    | .alias n => match n.toList with
      | ['$'] => true
      | '$' :: c :: _ => c == '.' || c == '#' || c == '$' || c == '^' || c == '%'
      | _ => false
    | _ => false

/-- The domains a bound orders values in, of `l`: a string and a path
order together, and a truth, a null, a map and a list with nothing. -/
def orderDoms (l : List Dom) : List Dom :=
  (l.flatMap fun
    | .num => [.num]
    | .str | .addr => [.str, .addr]
    | .typed t => [.typed t]
    | _ => []).eraseDups

/-- An argument of a check as it reads, its names and its calls read, in
normal form. -/
def Decls.argOf (ds : Decls) (a : Val) : Val := normaliseD ds (ds.readU a)

/-- Whether a term reads, at any depth and inside a check it holds too, a
path to a field with no value yet. -/
def Decls.waitsIn (ds : Decls) (a : Val) : Bool :=
  a.holds fun
    | .alias n => (Val.alias n).readsPath && ds.noValue (ds.argOf (.alias n))
    | _ => false

/-- The domains the value of one argument `a` can be in, `w` how it reads:
any where it's a path to a check that waits, which is no argument yet. -/
def Val.argDoms (a w : Val) : List Dom :=
  match a with
  | .alias _ => if w.stalls then Val.any.doms else w.mayDoms w.size
  | _ => w.mayDoms w.size

/-- The domains the bound `b` over `args` can still order values in: none
where no argument waits (`Decls.waitsIn`), where one is a default, or
where no value the data gives could make the bound. A `neq`
over a sole list reads its elements. A path to a bound that waits says
nothing of its domains, so then every domain is left. -/
def Decls.boundWaits (ds : Decls) (b : Bnd) (args : List Val) : Option (List Dom) :=
  if !args.any Val.readsPath then none else
  let ws : List (Bool × Val × Val) := match b, args, args.map fun a => (ds.argOf a).unride with
    | .neq, [.list (x :: xs) _ _], _ => (x :: xs).map fun (v : Val) => (ds.waitsIn v, v, ds.argOf v)
    | .neq, _, [.list (x :: xs) _ _] => (x :: xs).map fun (v : Val) => (args.any Val.readsPath, v, ds.argOf v)
    | _, _, _ => args.map fun (a : Val) => (ds.waitsIn a, a, ds.argOf a)
  if !(ws.any fun w => w.1 && ds.noValue w.2.2) then none else
  if ws.any fun w => w.2.2.choiceLeft && ds.hasValue w.2.2 then none else
  if ws.any fun w => w.2.1.isName && w.2.2.stalls then some Val.any.doms else
  let ls := ws.map fun w =>
    let l := orderDoms (w.2.1.argDoms w.2.2)
    if b = .mulof then l.filter (· == .num) else l
  match ls.foldl (fun acc l => acc.filter (l.contains ·)) (orderDoms Val.any.doms) with
  | [] => none
  | l => some l

/-- How a size or a count `c` reads where it reads a path: as it stands
where it is a value, a number's kind or a bound; `some true` where it has
no value yet, a call or a `match` that waits, a choice with no default,
`any` or a trial, and `some false` where no number can come of it. -/
def Decls.countWaits (ds : Decls) (c : Val) : Option Bool :=
  if !c.readsPath then none else
  let w := ds.argOf c
  if w.dead || w.isAbsent then none else
  if !(c.argDoms w).contains .num then some false else
  if ds.waitsIn c && (w.stalls || w.unride.unsized || w.unride.isMatch ||
      (w.choiceLeft && !ds.hasValue w)) then some true else none

/-- The term that waits (`Val.waiting`) for a check over `args` whose
value is in one of the domains `l`, every domain read as any: it keeps
the arguments, so that a cycle through them stays one. -/
def Val.checkWaits (args : List Val) (l : List Dom) : Val :=
  let w := Val.call .plus [.any, .list args none true]
  let ks := l.filterMap fun
    | .num => some Val.number
    | .str => some .anyString
    | .addr => some .pathKind
    | .map => some .mapKind
    | .list => some .listKind
    | .typed t => some (.typedKind t)
    | _ => none
  if l = Val.any.doms then w else
  match ks with
  | [] => w
  | [k] => .meet w k
  | ks => .meet w (.or (ks.map (0, ·)))

/-- The term with each check it holds, `n` deep, that reads a path to a
field with no value yet read as the term that waits (ruling 163): a bound
(`Decls.boundWaits`), a size, and the count of a `nof` or a `contains`
(`Decls.countWaits`). A size no number can come of admits nothing, as
one over a string does, and a count none can come of is an error. -/
def Decls.checksWait (ds : Decls) : ℕ → Val → Val
  | 0, v => v
  | n + 1, v =>
    match v with
    | .call (.bnd b) args =>
      match ds.boundWaits b (args.map (ds.checksWait n)) with
      | some l => .checkWaits (args.map (ds.checksWait n)) l
      | none => v
    | .len c =>
      match ds.countWaits (ds.checksWait n c) with
      | some true => .checkWaits [ds.checksWait n c] (Val.len .any).doms
      | some false => .nothing
      | none => v
    | .nof c cs =>
      match ds.countWaits (ds.checksWait n c) with
      | some true => .checkWaits [ds.checksWait n c] Val.any.doms
      | some false => .nil
      | none => .nof c (cs.map (ds.checksWait n))
    | .contains t c =>
      match ds.countWaits (ds.checksWait n c) with
      | some true => .checkWaits [ds.checksWait n c] (Val.contains .any .any).doms
      | some false => .nil
      | none => .contains (ds.checksWait n t) c
    | _ => v.overKids (fun _ => ds.checksWait n) []

/-- Whether a term holds a check that reads a path. -/
def Val.checksPath (v : Val) : Bool :=
  v.holds fun
    | .call (.bnd _) args => args.any Val.readsPath
    | .len c | .nof c _ | .contains _ c => c.readsPath
    | _ => false

/-- The bodies `ds` with their checks waiting by how a body reads in
`rs`, and then by how it reads in what that gave, until a round changes
no body's size or `n` rounds are done. A check that turns into the term
that waits grows its body, so a round that changes none is the last. -/
def Decls.awaitRounds (ds : Decls) : ℕ → Decls → Decls
  | 0, rs => rs
  | n + 1, rs =>
    let next : Decls := ds.map fun b => (b.1, rs.checksWait b.2.size b.2)
    if next.map (·.2.size) = rs.map (·.2.size) then rs else ds.awaitRounds n next

/-- A document with each check that reads a path to a field with no value
yet waiting for the data (`Decls.checksWait`), where its names keep the
alias-cycle rule. A check over a check that waits waits in the round
after it, so a chain of any length waits in as many rounds as there are
names. -/
def Decls.awaiting (d : Decls × Val) : Decls × Val :=
  if (d.2.checksPath || d.1.any (·.2.checksPath)) && d.1.guardedB then
    let ds := d.1.awaitRounds (d.1.length + 1) d.1
    (ds, ds.checksWait d.2.size d.2)
  else d

/-- The document with its paths read as names from roots: each path is
declared as the term at it in the first root it names something in, or
of the places `bs` for a path a body writes, and the bodies and the
schema refer to the names, the results of each choice the document makes
read apart (`Decls.apart`), each check over a field with no value yet
waiting for the data (`Decls.awaiting`), and each preference over a
recursive name as its two arms (`Decls.lifted`). -/
def Decls.withPathsFrom (ds : Decls) (S : Val) (roots : List Val) (bs : List Val := []) : Decls × Val :=
  let d := Decls.awaiting (Decls.apart (ds.choices S)
    (ds.map (fun d => (d.1, d.2.named)) ++ ds.ofPaths roots (ds.docPaths S) bs [S], S.named))
  d.1.lifted d.2

/-! ## What a link names and sends -/

mutual
/-- The addresses at a term's leaves: the term where it's an address,
and those of each element of a list and each member of a map, through
meets, riders and a disjunction of one arm, as the relation kind's
normal form leaves its value. -/
def Val.addrs : Val → List Addr
  | .addr a => [a]
  | .list items _ _ => addrsItems items
  | .map fs _ _ => addrsFields fs
  | .meet a b => a.addrs ++ b.addrs
  | .ride _ v _ => v.addrs
  | .link v _ => v.addrs
  | .or arms => addrsArms arms
  | _ => []

def addrsArms : List (ℕ × Val) → List Addr
  | [(_, x)] => x.addrs
  | _ => []

def addrsItems : List Val → List Addr
  | [] => []
  | v :: vs => v.addrs ++ addrsItems vs

def addrsFields : List (String × Bool × Val) → List Addr
  | [] => []
  | (_, _, v) :: fs => v.addrs ++ addrsFields fs
end

/-- The addresses a link holds at its position, at the leaves of the
value it stands in there: one where that value is a path, and one at
each leaf of a bag. -/
def linkAddrs (e : List Seg × Val × Val) : List Addr := e.2.2.addrs

/-- The written path an address names from the position its link stands
at: from the root for `$`, and for `n` dots from the map or list that
holds the link and `n - 1` steps up from there, and for one a source's
`$` reads before it lands (`rootAddr`) from that source's root, where
its climb reaches (`climb`), none where that climbs past the top. -/
def Addr.from (a : Addr) (pos : List Seg) : Option (List Seg) :=
  match a.up, a.steps with
  | n + 1, "$" :: ks => climb pos n (ks.map .key)
  | _, _ =>
    if a.up = 0 then some (a.steps.map .key)
    else if a.up ≤ pos.length then some (pos.take (pos.length - a.up) ++ a.steps.map .key)
    else none

/-- What meets `t` into the term at a written path and asks nothing else,
each step read in a root by the container it meets: an open map holding
the step's key as optional, or a list as long as the root's holding
`any` at every other position, down to `t`; none where the path names
nothing in the root. -/
def Val.putW : Val → List Seg → Val → Option Val
  | _, [], t => some t
  | v, s :: p, t =>
    match s.stepIn v with
    | some (.key k) =>
      match v.at [.key k] with
      | some w => (w.putW p t).map fun u => .map [(k, true, u)] none false
      | none => none
    | some (.idx i) =>
      match v.unride with
      | .list items _ _ =>
        match items[i]? with
        | some w => (w.putW p t).map fun u =>
            .list (items.zipIdx.map fun e => if e.2 = i then u else .any) none false
        | none => none
      | _ => none
    | _ => none
termination_by structural _ p _ => p

mutual
/-- The values a term holds within the arms of a disjunction that the
rank rule picks (`picked`), through the riders: where a link's address
is read, as the output takes its arm. -/
def Val.pickedLeaves : Val → List Val
  | .or arms => pickedLeavesArms arms arms
  | .ride _ v _ => v.pickedLeaves
  | v => [v]

def pickedLeavesArms (all : List (ℕ × Val)) : List (ℕ × Val) → List Val
  | [] => []
  | (r, a) :: rest => (if picked all (r, a) then a.pickedLeaves else []) ++ pickedLeavesArms all rest
end

mutual
/-- The links a normal form holds below `pos`, each with its position,
its template, and each value it stands in that the rank rule picks:
a member's under its key,
an element's under its position, through riders and meets, and within
each arm of a disjunction the rule picks, since a link in an arm sends
where the output takes the arm (decision 33 of the design note's §7).
A spread's template holds no position, so its links send from the
members it reaches. -/
def Val.links (pos : List Seg) : Val → List (List Seg × Val × Val)
  | .map fs _ _ => linksFields pos fs
  | .list items _ _ => linksItems pos 0 items
  | .ride _ v _ => v.links pos
  | .link v t => (v.pickedLeaves.map fun w => (pos, t, w)) ++ v.links pos
  | .meet a b => a.links pos ++ b.links pos
  | .or arms => linksArms pos arms arms
  | _ => []

def linksFields (pos : List Seg) : List (String × Bool × Val) → List (List Seg × Val × Val)
  | [] => []
  | (k, _, v) :: fs => v.links (pos ++ [.key k]) ++ linksFields pos fs

def linksItems (pos : List Seg) : ℕ → List Val → List (List Seg × Val × Val)
  | _, [] => []
  | i, v :: vs => v.links (pos ++ [.idx i]) ++ linksItems pos (i + 1) vs

def linksArms (pos : List Seg) (all : List (ℕ × Val)) :
    List (ℕ × Val) → List (List Seg × Val × Val)
  | [] => []
  | (r, a) :: rest => (if picked all (r, a) then a.links pos else []) ++ linksArms pos all rest
end

/-- The links a tree holds, read from its normal form (`Val.links`),
the tree standing at `home`: each template read where its link stands,
each `key(n)` reading the link's own place, as both ports read a
template where its link stands. -/
def Decls.nfLinks (ds : Decls) (root : Val) (home : List Seg) : List (List Seg × Val × Val) :=
  (root.links []).map fun e => (e.1, resolveD ds none (some ((home ++ e.1).map .seg)) e.2.1, e.2.2)

mutual
/-- A link's template as it lands at its target `T` (ruling 50), the
link standing at `L`: a path that starts at the link's target
(`Seg.lands`) and stays inside the template read from `T`, and one that
climbs past the template read from `L`, as many steps above it as it
climbs (ruling 92), `nil` where that climbs past the top; a link's
template inside it kept as it is, since it lands at its own link's
target. -/
def Val.atTarget (L T : List Seg) : Val → Val
  | .path (.lands 0 :: p) => .path (T ++ p)
  | .path (.lands c :: p) => if c ≤ L.length then .path (L.take (L.length - c) ++ p) else .nil
  | .len c => .len (c.atTarget L T)
  | .map fs spread closed => .map (atFields L T fs) (atSpread L T spread) closed
  | .list items spread closed => .list (atItems L T items) (atSpread L T spread) closed
  | .or arms => .or (atArms L T arms)
  | .pref r x => .pref r (x.atTarget L T)
  | .meet a b => .meet (a.atTarget L T) (b.atTarget L T)
  | .nof n cs => .nof (n.atTarget L T) (atItems L T cs)
  | .must c m => .must (c.atTarget L T) m
  | .when c t e => .when (c.atTarget L T) (t.atTarget L T) (atSpread L T e)
  | .contains c n => .contains (c.atTarget L T) (n.atTarget L T)
  | .rest t cs => .rest (t.atTarget L T) (atCovers L T cs)
  | .select s arms d => .select (s.atTarget L T) (atPairs L T arms) (atSpread L T d)
  | .filter s c => .filter (s.atTarget L T) (c.atTarget L T)
  | .call f args => if f = .relate then .call f args else .call f (atItems L T args)
  | .ride k v r => .ride k (v.atTarget L T) r
  | .link v t => .link (v.atTarget L T) t
  | v => v

def atFields (L T : List Seg) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.atTarget L T) :: atFields L T fs

def atItems (L T : List Seg) : List Val → List Val
  | [] => []
  | v :: vs => v.atTarget L T :: atItems L T vs

def atSpread (L T : List Seg) : Option Val → Option Val
  | none => none
  | some s => some (s.atTarget L T)

def atArms (L T : List Seg) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.atTarget L T) :: atArms L T as

def atPairs (L T : List Seg) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.atTarget L T, r.atTarget L T) :: atPairs L T ps

def atCovers (L T : List Seg) : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs => (atSpread L T c, atSpread L T k, atSpread L T m) :: atCovers L T cs
end

mutual
/-- The links a term writes, at any depth: each `relate`,
in a call's arguments and in another link's template as well. -/
def Val.linkCalls : Val → ℕ
  | .call .relate args => lcItems args + 1
  | .call _ args => lcItems args
  | .ride _ v _ => v.linkCalls
  | .link v t => v.linkCalls + t.linkCalls
  | .len c => c.linkCalls
  | .map fs spread _ => lcFields fs + lcSpread spread
  | .list items spread _ => lcItems items + lcSpread spread
  | .or arms => lcArms arms
  | .pref _ x => x.linkCalls
  | .meet a b => a.linkCalls + b.linkCalls
  | .nof n cs => n.linkCalls + lcItems cs
  | .must c _ => c.linkCalls
  | .when c t e => c.linkCalls + t.linkCalls + lcSpread e
  | .contains c n => c.linkCalls + n.linkCalls
  | .rest t cs => t.linkCalls + lcCovers cs
  | .select s arms d => s.linkCalls + lcPairs arms + lcSpread d
  | .filter s c => s.linkCalls + c.linkCalls
  | _ => 0

def lcFields : List (String × Bool × Val) → ℕ
  | [] => 0
  | (_, _, v) :: fs => v.linkCalls + lcFields fs

def lcItems : List Val → ℕ
  | [] => 0
  | v :: vs => v.linkCalls + lcItems vs

def lcSpread : Option Val → ℕ
  | none => 0
  | some s => s.linkCalls

def lcArms : List (ℕ × Val) → ℕ
  | [] => 0
  | (_, a) :: arms => a.linkCalls + lcArms arms

def lcPairs : List (Val × Val) → ℕ
  | [] => 0
  | (p, r) :: ps => p.linkCalls + r.linkCalls + lcPairs ps

def lcCovers : List Cover → ℕ
  | [] => 0
  | (c, k, m) :: cs => lcSpread c + lcSpread k + lcSpread m + lcCovers cs
end

/-- One address's part in a body's own place, read in normal form as
`R`: `t` met at the path the address names from `pos`, read where it
lands (`Val.atTarget`), where `R` holds the target, and nothing where it
doesn't. -/
def ownFlow (R : Val) (pos : List Seg) (t : Val) (acc : Val) (a : Addr) : Val :=
  match (a.from pos).bind fun p => R.putW p (t.atTarget pos p) with
  | some u => .meet acc u
  | none => acc

/-- One link's part in a body's own place, read in normal form as `R`:
its template, its marks cleared, met at each target its addresses name
from where it stands (`ownFlow`). -/
def ownStep (R : Val) (acc : Val) (e : List Seg × Val × Val) : Val :=
  (linkAddrs e).foldl (ownFlow R e.1 e.2.1.unmark) acc

/-- A body's own place, `B`, with the template of each link it holds met
at the link's target where the place holds the target (`ownStep`), as
both ports meet a link's template into a member of its own body. A
target the place doesn't hold meets nothing here, since the link passes
judge it (`Decls.withRefers`). -/
def Decls.ownLinked (ds : Decls) (B : Val) : Val :=
  let R := normaliseD ds (ds.readU B)
  (ds.nfLinks R []).foldl (ownStep R) B

/-- A body's own place with its links' templates met in `n` times over
(`Decls.ownLinked`), each pass reading the place the last one made, so
that one link's template can make another link's target there. -/
def Decls.ownLinkedN (ds : Decls) (B : Val) : ℕ → Val
  | 0 => B
  | n + 1 => ds.ownLinked (ds.ownLinkedN B n)

/-- The tree at a declared name's own place, as the schema's own tree
reads it: the name's bodies met, at `%` and the name, with its links'
templates met in, a pass for each link the bodies write and one more
(`Decls.ownLinkedN`), in normal form, its calls made. -/
def Decls.ownPlace (ds : Decls) (n : String) : Val :=
  normaliseD ds (ds.readU (ds.ownLinkedN
    (.map [("%" ++ n, false, (ds.filter (·.1 == n)).foldl (fun acc d => .meet acc d.2) .any)] none false)
    ((ds.filter (·.1 == n)).foldl (fun k d => k + d.2.linkCalls) 1)))

/-- Whether a path names a member of the body a link written at `pos`
stands in, at the body's own place: the path's first step the link's
own, and the place holding a member there with its links' templates met
in (`Decls.ownPlace`), so that one link's template there can make
another link's target. -/
def Decls.atOwnBody (ds : Decls) (pos p : List Seg) : Bool :=
  p.head? == pos.head? && (match p with
    | .own n :: _ => (ds.pathAt (ds.ownPlace n) p).isSome
    | _ => false)

/-- One address's part in the schema: `t` met at the path the address
names from `pos` (`Addr.from`, `Val.putW`), read where it lands there
(`Val.atTarget`), in the first of `roots` it names something in;
nothing at a member of the link's own body
(`Decls.atOwnBody`), which the schema doesn't hold, where
`Decls.bodyClash` reads what the links send; and `miss` where it names
nothing or climbs past the top. -/
def referFlow (ds : Decls) (roots : List Val) (miss : Val) (pos : List Seg) (t : Val) (acc : Val)
    (a : Addr) : Val :=
  match (a.from pos).bind fun p => roots.findSome? fun root => root.putW p (t.atTarget pos p) with
  | some u => .meet acc u
  | none => if (a.from pos).any (ds.atOwnBody pos) then acc else .meet acc miss

/-- One link's part in the schema, the link written at `home`: for each
address the normal form it stands in holds at its position
(`linkAddrs`), the template with its marks cleared (`Val.unmark`), as a
reference copies it, met at the address's target read from where the
link stands, a relation's every leaf read from the relation's own
position. A link whose position holds no address has no target yet,
and meets nothing. -/
def referStep (ds : Decls) (roots : List Val) (miss : Val) (home : List Seg) (acc : Val)
    (e : List Seg × Val × Val) : Val :=
  (linkAddrs e).foldl (referFlow ds roots miss (home ++ e.1) e.2.1.unmark) acc

/-! ## Roots read in rounds -/

/-- The declared names whose own place (`Seg.own`) a path the bodies
write starts at. -/
def Decls.placedNames (ds : Decls) : List String :=
  (ds.paths.filterMap fun p => match p with
    | .own n :: _ => if ds.any (fun d => d.1 == n) then some n else none
    | _ => none).eraseDups

/-- The tree at each of the places `ns` names, a body's own place, as the
schema's own tree reads it (`Decls.ownPlace`). -/
def Decls.bodyRoots (ds : Decls) (ns : List String) : List Val :=
  ns.map ds.ownPlace

/-- Whether the terms `vs` a selection or a `must` tries read into the
place `here`: a member of it, or the place under a key or an element,
which the rest of the document settles (decisions 63, 76 and 85). Where
one reads the place with no key and no element between, as `$.a` does at
`a`, they close a cycle, which the alias-cycle rule refuses (decision
140). -/
def Val.readInto (here : List Seg) (vs : List Val) : Bool :=
  !vs.any (fun v => v.pathsToAliases.unguardedRefs.contains (pathName here)) &&
    vs.any fun v => v.paths.any here.isPrefixOf

mutual
/-- The term with each selection whose scrutinee or a pattern, and each
`must` whose condition, reads into the place it stands at
(`Val.readInto`) read as `any`, at any depth of maps, lists, meets,
disjunctions, preferences and riders: what the rest of the document
holds there, which such a path reads, without the term's own arms
(decisions 63, 76 and 85). -/
def Val.dropSelf (here : List Seg) : Val → Val
  | .map fs spread closed => .map (selfDropFields here fs) spread closed
  | .list items spread closed => .list (selfDropItems here 0 items) spread closed
  | .meet a b => .meet (a.dropSelf here) (b.dropSelf here)
  | .or arms => .or (selfDropArms here arms)
  | .pref r x => .pref r (x.dropSelf here)
  | .ride k v r => .ride k (v.dropSelf here) r
  | .link v t => .link (v.dropSelf here) t
  | .select s arms d =>
    if Val.readInto here (s :: arms.map (·.1)) then .any else .select s arms d
  | .must c m => if Val.readInto here [c] then .any else .must c m
  | v => v

def selfDropFields (here : List Seg) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.dropSelf (here ++ [.key k])) :: selfDropFields here fs

def selfDropItems (here : List Seg) (i : ℕ) : List Val → List Val
  | [] => []
  | v :: vs => v.dropSelf (here ++ [.idx i]) :: selfDropItems here (i + 1) vs

def selfDropArms (here : List Seg) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: arms => (r, a.dropSelf here) :: selfDropArms here arms
end

/-- The roots a document's paths read, round by round, `r` reading a
document to its root, beside the places of the bodies their own paths
start at (`Decls.bodyRoots`): the first round with its paths unread, and
each after with its paths read as names from the roots and the places
before it. A call over a path makes its value the round after the path
names something, and a path into that value names something the round
after that, so each round reaches one more step of a chain of paths, at
a body's own place as in the schema's tree. A path keeps the term the
first round that reaches it holds there. -/
def Decls.rounds (ds : Decls) (S : Val) (r : Decls → Val → Val) : ℕ → List Val × List Val
  | 0 => ([r (ds.lifted S).1 (ds.lifted S).2], ds.bodyRoots ds.placedNames)
  | n + 1 =>
    let rs := ds.rounds S r n
    let d := ds.withPathsFrom S rs.1 rs.2
    (rs.1 ++ [r d.1 d.2], rs.2 ++ d.1.bodyRoots ds.placedNames)

/-- A document's declarations with each recursive name's body, and each
copy of one placed where a use stands (`isCopyOf`), read where no place
is yet (`Decls.readU`), its calls and its selections made, so that each
unfolding of the name, at a meet or by the checker, holds them made, as
both ports make them wherever the body stands. One that waits on a
reference, a hole or what the data writes stays as written, and so does
the whole body of a name that refers to itself with no key and no element
between, so that the alias-cycle rule finds it there (decision 140). The
name of a parent type gets its body here, from the one `Decls.withLifts`
holds, and an opened name from the one `Decls.withOpens` holds. -/
def Decls.callsMade (ds : Decls) : Decls :=
  ds.map fun d =>
    if 0 < liftDepth d.1 then
      (d.1, ((liftHeld d.2).map fun b =>
        (List.range (liftDepth d.1)).foldl (fun acc _ => ds.lift acc)
          (if isOpenName d.1 then ds.openedIn (ds.readU b).lifted else ds.readU b)).getD d.2)
    else if isOpenName d.1 then (d.1, ((liftHeld d.2).map fun b => ds.openedIn (ds.readU b).lifted).getD d.2)
    else if !ds.unguardedB d.1 &&
        (ds.recursiveB d.1 || ds.any (fun e => isCopyOf e.1 d.1 && ds.recursiveB e.1)) then (d.1, ds.readU d.2)
    else d

/-- The schema's own tree, with the bodies' own places: the normal form
of the schema as read, before any data, its calls made (`Decls.readU`),
each recursive name's body with its calls made too (`Decls.callsMade`),
so that a path into a call a body holds reads what the call makes
wherever the name unfolds, in as many rounds as the document writes
paths, since a round that reaches no new path changes nothing after it.
The roots keep their keys as written, so that a key a path reaches reads
where the path lands. -/
def Decls.roundsS (ds : Decls) (S : Val) : List Val × List Val :=
  ds.rounds (S.dropSelf []) (fun d T => normaliseD d.callsMade (d.callsMade.readU T)) (ds.docPaths S).length

/-- The schema's own tree, round by round (`Decls.roundsS`). -/
def Decls.rootsS (ds : Decls) (S : Val) : List Val := (ds.roundsS S).1

/-- The tree the data reads in, with the bodies' own places, which no
data reaches: the normal form of the schema met with the data, each
recursive name's body with its calls made, in as many rounds. -/
def Decls.roundsD (ds : Decls) (S : Val) (j : Data) : List Val × List Val :=
  ds.rounds (S.dropSelf []) (fun d T => normaliseD d.callsMade (meetD d.callsMade (d.callsMade.readU T) j.term))
    (ds.docPaths S).length

/-- The tree the data reads in, round by round (`Decls.roundsD`). -/
def Decls.rootsD (ds : Decls) (S : Val) (j : Data) : List Val := (ds.roundsD S j).1

/-- Whether every path of the document that must name something
resolves in the schema's own tree (`Decls.roundsS`), so that a path into
a call's output resolves, the call's arguments paths or not. -/
def Decls.resolvesB (ds : Decls) (S : Val) : Bool :=
  let rs := ds.roundsS S
  (ds.strictPaths S).all fun p => (ds.pathIn rs.1 p rs.2).isSome

/-- Every path of the document that must name something resolves in
the schema's own tree. -/
def Decls.Resolves (ds : Decls) (S : Val) : Prop :=
  ∀ p, p ∈ ds.strictPaths S → (ds.pathIn (ds.roundsS S).1 p (ds.roundsS S).2).isSome = true

theorem Decls.resolvesB_iff {ds : Decls} {S : Val} : ds.resolvesB S = true ↔ ds.Resolves S := by
  simp only [Decls.resolvesB, Decls.Resolves, List.all_eq_true]

/-- The document with its paths read as names from the schema alone,
from its own tree, which is what the error class is judged on, each
recursive name's body with its calls made (`Decls.callsMade`). -/
def Decls.withPathsS (ds : Decls) (S : Val) : Decls × Val :=
  let rs := ds.roundsS S
  ((ds.withPathsFrom S rs.1 rs.2).1.callsMade, (ds.withPathsFrom S rs.1 rs.2).2)

/-- The document with its paths read as names from the data too, from
the tree the data reads in, which is what the other classes are judged
on, each recursive name's body with its calls made. -/
def Decls.withPaths (ds : Decls) (S : Val) (j : Data) : Decls × Val :=
  let rs := ds.roundsD S j
  ((ds.withPathsFrom S rs.1 rs.2).1.callsMade, (ds.withPathsFrom S rs.1 rs.2).2)

/-! ## The verdict with paths -/

/-- The verdict of a document whose paths are absolute, its declarations
`ds` and schema `S` as the schema alone reads them and `ds'` and `S'` as
the data does. It is an `error` where a path of `S` does not resolve in
the schema's own tree, or where the document is an error with its paths
read from the schema alone: a name declared nowhere, a cycle, a `nil` in
the schema. Otherwise the paths of `S'` read from the data too, and the
document is `invalid` where that reading is dead or an error, since the
data made it so, and `valid` or `incomplete` as that reading is. -/
def VetA (m : Mode) (ds : Decls) (S : Val) (ds' : Decls) (S' : Val) (j : Data) : Verdict → Prop
  | .error => ¬ ds.Resolves S ∨ Vet m (ds.withPathsS S).1 (ds.withPathsS S).2 j .error
  | .invalid =>
    ds.Resolves S ∧ ¬ Vet m (ds.withPathsS S).1 (ds.withPathsS S).2 j .error ∧
      (Vet m (ds'.withPaths S' j).1 (ds'.withPaths S' j).2 j .invalid ∨
        Vet m (ds'.withPaths S' j).1 (ds'.withPaths S' j).2 j .error)
  | v =>
    ds.Resolves S ∧ ¬ Vet m (ds.withPathsS S).1 (ds.withPathsS S).2 j .error ∧
      Vet m (ds'.withPaths S' j).1 (ds'.withPaths S' j).2 j v

/-- The verdict of a document whose paths are absolute, computed. -/
def vetA (m : Mode) (ds : Decls) (S : Val) (ds' : Decls) (S' : Val) (j : Data) : Verdict :=
  if ds.resolvesB S then
    if vet m (ds.withPathsS S).1 (ds.withPathsS S).2 j = .error then .error
    else
      match vet m (ds'.withPaths S' j).1 (ds'.withPaths S' j).2 j with
      | .error => .invalid
      | v => v
  else .error

/-! ## Moves -/

/-- The path a `move` reads its source from: its argument where that is
a path, the riders around it read through, as both ports read a rider's
value as the reference it wraps. -/
def movedSrc : Fn → List Val → List (List Seg)
  | .move, [v] =>
    match v.unride with
    | .path p => [p]
    | _ => []
  | _, _ => []

mutual
/-- The paths the `move` calls of a term read, each the call's argument
as written. -/
def Val.moved : Val → List (List Seg)
  | .len c => c.moved
  | .map fs spread _ => movedFields fs ++ movedSpread spread
  | .list items spread _ => movedItems items ++ movedSpread spread
  | .or arms => movedArms arms
  | .pref _ x => x.moved
  | .meet a b => a.moved ++ b.moved
  | .nof n cs => n.moved ++ movedItems cs
  | .must c _ => c.moved
  | .when c t e => c.moved ++ t.moved ++ movedSpread e
  | .contains c n => c.moved ++ n.moved
  | .rest t cs => t.moved ++ movedCovers cs
  | .select s arms d => s.moved ++ movedPairs arms ++ movedSpread d
  | .filter s c => s.moved ++ c.moved
  | .call f args => movedSrc f args ++ movedItems args
  | .ride _ v _ => v.moved
  | .link v _ => v.moved
  | _ => []

def movedPairs : List (Val × Val) → List (List Seg)
  | [] => []
  | (p, r) :: ps => p.moved ++ r.moved ++ movedPairs ps

def movedCovers : List Cover → List (List Seg)
  | [] => []
  | (c, k, m) :: cs => movedSpread c ++ movedSpread k ++ movedSpread m ++ movedCovers cs

def movedFields : List (String × Bool × Val) → List (List Seg)
  | [] => []
  | (_, _, v) :: fs => v.moved ++ movedFields fs

def movedItems : List Val → List (List Seg)
  | [] => []
  | v :: vs => v.moved ++ movedItems vs

def movedSpread : Option Val → List (List Seg)
  | none => []
  | some s => s.moved

def movedArms : List (ℕ × Val) → List (List Seg)
  | [] => []
  | (_, a) :: as => a.moved ++ movedArms as
end

/-- What hides the value at a path and asks nothing else: an open map
holding the path's key as optional, or an open list holding `any` at
each position before the path's index, down to `hide(any)`. A path the
schema names (`Decls.withMoves`) reaches an element the list holds, so
the open list adds no position, and the hidden element holds none
(decision 18). -/
def hideAt : List Seg → Val
  | [] => .ride .hide .any []
  | .key k :: p => .map [(k, true, hideAt p)] none false
  | .idx i :: p => .list (List.replicate i .any ++ [hideAt p]) none false
  | _ :: _ => .any

/-- The steps a written path takes in a term, each read by the container
it meets (`Seg.stepIn`), where the path names something there. -/
def Val.stepsW : Val → List Seg → Option (List Seg)
  | _, [] => some []
  | v, s :: p =>
    match s.stepIn v with
    | some t =>
      match v.at [t] with
      | some w => (w.stepsW p).map (t :: ·)
      | none => none
    | none => none
termination_by structural _ p => p

/-- The names of the paths the moves a document's reading makes read,
`r` reading the document to its roots: those the last root holds
(`Val.moves`), those the document read at its positions holds, where a
`key(n)` a template writes reads its key so that a move beside it is
made (#1065), and those each body that writes a `move` holds, read
with the paths the roots declare, used or not, as both ports read a
body where it's declared. -/
def Decls.movesMade (ds : Decls) (r : Decls → Val → List Val) (S : Val) : List String :=
  ((r ds S).getLast?.getD .any).moves ++
    (normaliseD (ds.withPathsFrom S (r ds S)).1.callsMade
      ((ds.withPathsFrom S (r ds S)).1.callsMade.readR (ds.withPathsFrom S (r ds S)).2)).moves ++
    (ds.filter fun d => !d.2.moved.isEmpty).flatMap fun d =>
      (normaliseD (ds.withPathsFrom S (r ds S)).1
        ((ds.withPathsFrom S (r ds S)).1.readU (((ds.withPathsFrom S (r ds S)).1.env d.1).getD .any))).moves

/-- The schema with the source each `move` the reading makes reads
hidden (`Decls.movesMade`), `r` reading the document to its roots, met
with `hideAt` of the steps its path takes in the first of the schema's
roots it names something in, each variable bound and each step read by
the container it meets, so that the document generates the value once,
at its new place, and the data needn't supply the source. A `move` in
an arm no selection takes, or in a template no member instantiates,
hides nothing, as both ports never make it. A path to nothing hides
nothing, so that it stays the error any path to nothing is. -/
def Decls.withMoves (ds : Decls) (r : Decls → Val → List Val) (S : Val) : Val :=
  (((S.moved ++ ds.foldl (fun acc (d : String × Val) => acc ++ d.2.moved) []).filter fun p =>
      pathName p ∈ ds.movesMade r S).filterMap fun p =>
      (p.mapM ds.bindSeg).bind fun q => (ds.rootsS S).findSome? fun root => root.stepsW q).foldl
    (fun acc p => .meet acc (hideAt p)) S

/-! ## Links -/

mutual
/-- The positions a term holds, as `Val.at` reads them: the empty path,
and each position below each member of a map and each element of a
list, the riders around either read through. -/
def Val.positions : Val → List (List Seg)
  | .map fs _ _ => [] :: positionsFields fs
  | .list items _ _ => [] :: positionsItems 0 items
  | .ride _ v _ => v.positions
  | .link v _ => v.positions
  | _ => [[]]

def positionsFields : List (String × Bool × Val) → List (List Seg)
  | [] => []
  | (k, _, v) :: fs => v.positions.map (.key k :: ·) ++ positionsFields fs

def positionsItems : ℕ → List Val → List (List Seg)
  | _, [] => []
  | i, v :: vs => v.positions.map (.idx i :: ·) ++ positionsItems (i + 1) vs
end

/-- What a term leaves for the next step of a path, each with the path
left after the step: a map's member at the step and its spread, which
holds every member, a list's element at the step and its spread, and a
generator's template, which makes every member of its output, `each`'s
and `pack`'s. -/
def Val.stepItems (t : Val) (s : Seg) (p : List Seg) : List (Val × List Seg) :=
  match t with
  | .map fs spread _ =>
    (match s.stepIn t with
      | some (.key k) => (fs.filter fun f => f.1 == k).map fun f => (f.2.2, p)
      | _ => []) ++ spread.toList.map fun sp => (sp, p)
  | .list items spread _ =>
    (match s.stepIn t with
      | some (.idx i) => items[i]?.toList.map fun w => (w, p)
      | _ => []) ++ spread.toList.map fun sp => (sp, p)
  | .call .each [_, tmpl] => [(tmpl, p)]
  | .call .pack [_, tmpl] => [(tmpl, p)]
  | _ => []

/-- A term on a path where no meet, rider or reference stands: the term
itself where the path is spent, and what it leaves for the next step
where it isn't (`Val.stepItems`). -/
def landLeaf (t : Val) : List Seg → List Val × List (Val × List Seg)
  | [] => ([t], [])
  | s :: p => ([], t.stepItems s p)

/-- One step of reading what the schema `S` writes at a path, on an
item, a term and the path left below it: a meet's two sides, a
rider's term and a `copy`'s argument on the same path, a path
reference's target read from the top of `S` with the rest of the path
after it, and any other term as `landLeaf` reads it. -/
def landStep (S : Val) (i : Val × List Seg) : List Val × List (Val × List Seg) :=
  match i.1 with
  | .meet a b => ([], [(a, i.2), (b, i.2)])
  | .ride _ v _ => ([], [(v, i.2)])
  | .link v _ => ([], [(v, i.2)])
  | .call .copy [v] => ([], [(v, i.2)])
  | .path q => ([], [(S, q ++ i.2)])
  | .call .copy [x] => ([], [(x, i.2)])
  | _ => landLeaf i.1 i.2

/-- One step of `landStep`, a name stepped into through each of its
bodies too, as a copy stands where its use does. -/
def Decls.landStepD (ds : Decls) (S : Val) (i : Val × List Seg) : List Val × List (Val × List Seg) :=
  match i.1 with
  | .alias n => ([], (ds.filter (·.1 == n)).map fun d => (d.2, i.2))
  | _ => landStep S i

/-- What the schema `S` writes at a path, a name's bodies read where the
name stands (`Decls.landStepD`), within `n` steps, so that a cycle of
references reads to the end of the budget and no further. -/
def Decls.landingD (ds : Decls) (S : Val) : ℕ → List (Val × List Seg) → List Val
  | 0, _ => []
  | _, [] => []
  | n + 1, i :: rest => (ds.landStepD S i).1 ++ ds.landingD S n ((ds.landStepD S i).2 ++ rest)

/-- The names whose bodies `Decls.landingD` reads within `n` steps. -/
def Decls.landedNames (ds : Decls) (S : Val) : ℕ → List (Val × List Seg) → List String
  | 0, _ => []
  | _, [] => []
  | n + 1, i :: rest =>
    (match i.1 with
      | .alias m => [m]
      | _ => []) ++ ds.landedNames S n ((ds.landStepD S i).2 ++ rest)

/-- The tree a body's links land in: the body's normal form, read under
`dp`, which declares the document's paths as names. -/
def Decls.bodyRoot (dp : Decls) (d : String × Val) : Val := normaliseD dp (dp.readU d.2.named)

/-- The schema with each link's template met into its target as the
tree `L` reads hold it, and `miss` for each link whose target they
don't hold: each link that lands at a position of that tree, read there
(`Decls.landedLinks`), and each that lands in a body, at a position of
the body's own tree (`Decls.bodyRoot`), read at the body's own place
(`Seg.own`), as both ports read a body where
it's declared, used or not (ruling 35). Read from the tree an earlier
pass made, so a link a template carries lands with it and sends too. -/
def Decls.referPass (ds : Decls) (r : Decls → Val → List Val) (S L : Val) (miss : Val) : Val :=
  let own := r ds L
  let dp := (ds.withPathsFrom L own).1
  let R := own.getLast?.getD .any
  ds.foldl (fun acc d => (ds.nfLinks (dp.bodyRoot d) [.own d.1]).foldl
      (referStep ds own miss [.own d.1]) acc)
    ((ds.nfLinks R []).foldl (referStep ds own miss []) S)

/-- The flows a document's links make, one for each address they hold:
the schema's and its bodies', each read as `Decls.referPass` reads it. -/
def Decls.referCount (ds : Decls) (r : Decls → Val → List Val) (S : Val) : ℕ :=
  let own := r ds S
  let dp := (ds.withPathsFrom S own).1
  let R := own.getLast?.getD .any
  ds.foldl (fun n d => n + ((ds.nfLinks (dp.bodyRoot d) [.own d.1]).map fun e =>
      (linkAddrs e).length).sum)
    ((ds.nfLinks R []).map fun e => (linkAddrs e).length).sum

/-- The schema after `n` passes, each meeting the templates of the links
the last pass's tree holds into the targets it holds, so that one link's
template can make another link's target, or carry another link, and
meeting them into that tree, so that a flow once found stays, even one
whose conflict leaves its own link no address to read again. -/
def Decls.referPasses (ds : Decls) (r : Decls → Val → List Val) (S : Val) : ℕ → Val
  | 0 => S
  | n + 1 => ds.referPass r (ds.referPasses r S n) (ds.referPasses r S n) .any

/-- The flows of one link, written at `home`, into a member of its own
body: each target no root holds that `Decls.atOwnBody` finds, with the
template, its marks cleared, read where it lands (`Val.atTarget`). -/
def bodyFlowsOf (ds : Decls) (roots : List Val) (home : List Seg) (e : List Seg × Val × Val) :
    List (List Seg × Val) :=
  (linkAddrs e).filterMap fun a =>
    (a.from (home ++ e.1)).bind fun p =>
      if (roots.findSome? fun root => root.putW p (e.2.1.unmark.atTarget (home ++ e.1) p)).isNone && ds.atOwnBody (home ++ e.1) p then
        some (p, e.2.1.unmark.atTarget (home ++ e.1) p)
      else none

/-- The flows a tree's links make into a member of their own body, the
schema's and each body's, read as `Decls.referPass` reads them. -/
def Decls.bodyFlows (ds : Decls) (r : Decls → Val → List Val) (L : Val) : List (List Seg × Val) :=
  let own := r ds L
  let dp := (ds.withPathsFrom L own).1
  let R := own.getLast?.getD .any
  (ds.nfLinks R []).flatMap (bodyFlowsOf ds own []) ++
    ds.flatMap fun d => (ds.nfLinks (dp.bodyRoot d) [.own d.1]).flatMap
      (bodyFlowsOf ds own [.own d.1])

/-- Whether the templates the flows send to a body's own place conflict
there, with the body's member or with each other, as both ports meet
each into the body's own place: the tree at the place, its links'
templates met in (`Decls.ownPlace`), with each template met at its
place, each recursive name read with its calls made (`Decls.callsMade`),
so that a template that is the name unfolds as both ports make it. -/
def Decls.bodyClash (ds : Decls) (fs : List (List Seg × Val)) : Bool :=
  ds.any fun d =>
    match fs.filter (fun f => f.1.head? == some (.own d.1)) with
    | [] => false
    | gs =>
      let b := ((ds.callsMade.ownPlace d.1).at [.own d.1]).getD .any
      ((normaliseD ds.callsMade (ds.callsMade.readU
        (gs.foldl (fun acc f => ((b.putW f.1.tail f.2).map acc.meet).getD acc) b))).staged ds.callsMade).illFormed

/-- The schema with each link's template met into its target, so that
the template flows into the target and a link to nothing is an error:
read in the tree the passes make, as many as the links make flows and
as the document writes links, so that links whose templates make each
other's targets, or carry each other, resolve in any order, a link
whose target is still missing meeting `nil`, as does the schema where
the templates sent to a body's own place conflict there. -/
def Decls.withRefers (ds : Decls) (r : Decls → Val → List Val) (S : Val) : Val :=
  let L := ds.referPasses r S (ds.referCount r S + S.linkCalls + ds.foldl (fun n d => n + d.2.linkCalls) 0)
  if ds.bodyClash (ds.bodyFlows r L) then .meet (ds.referPass r L L .nil) .nil else ds.referPass r L L .nil

/-! ## A spread read at each member -/

/-- Whether a spread's template reads its member's place: it's a
relative path, or holds a path or a `key(n)` at any depth, but isn't
itself an absolute path, which names the same place for every member. -/
def Val.perMember : Val → Bool
  | .path (.up _ :: _) => true
  | .path _ => false
  | s => !s.paths.isEmpty || s.holdsKey || s.holds Val.isRootAddr

mutual
/-- The term with each relative path and each `key(n)` it holds, at any
depth, read as `any`: a template as the tree its spread is read at holds
it, its members' structure kept, and what an absolute path names too,
since that's the same at every member, but none of the places the
template reads from its member's. -/
def Val.blank : Val → Val
  | .path (.up _ :: _) | .keyUp _ | .call .index _ | .addr ⟨_ + 1, "$" :: _⟩ => .any
  | .len c => .len c.blank
  | .map fs spread closed => .map (blFields fs) (blSpread spread) closed
  | .list items spread closed => .list (blItems items) (blSpread spread) closed
  | .or arms => .or (blArms arms)
  | .pref r x => .pref r x.blank
  | .meet a b => .meet a.blank b.blank
  | .nof n cs => .nof n.blank (blItems cs)
  | .must c m => .must c.blank m
  | .when c t e => .when c.blank t.blank (blSpread e)
  | .contains c n => .contains c.blank n.blank
  | .rest t cs => .rest t.blank (blCovers cs)
  | .select s arms d => .select s.blank (blPairs arms) (blSpread d)
  | .filter s c => .filter s.blank c.blank
  | .call f args => .call f (blItems args)
  | .ride k v r => .ride k v.blank r
  | .link v lt => .link v.blank lt
  | v => v

def blPairs : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.blank, r.blank) :: blPairs ps

def blCovers : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs => (blSpread c, blSpread k, blSpread m) :: blCovers cs

def blFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.blank) :: blFields fs

def blItems : List Val → List Val
  | [] => []
  | v :: vs => v.blank :: blItems vs

def blSpread : Option Val → Option Val
  | none => none
  | some s => some s.blank

def blArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.blank) :: blArms as
end

/-- A spread whose template reads its member's place, blanked. -/
def opSpread : Option Val → Option Val
  | some s => some (if s.perMember then s.blank else s)
  | none => none

mutual
/-- The term with each spread whose template reads its member's place
blanked (`Val.blank`), where `Val.neutral` reads one, a `copy`'s
argument among them, and in each result a selection can take, since the
result it takes stands where the selection does: the schema the tree a
spread is read at comes from. -/
def Val.opened : Val → Val
  | .map fs spread closed => .map (opFields fs) (opSpread spread) closed
  | .list items spread closed => .list (opItems items) (opSpread spread) closed
  | .meet a b => .meet a.opened b.opened
  | .ride k v r => .ride k v.opened r
  | .link v lt => .link v.opened lt
  | .call .copy [v] => .call .copy [v.opened]
  | .select s arms d => .select s (opPairs arms) (opResult d)
  | v => v

def opFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.opened) :: opFields fs

def opItems : List Val → List Val
  | [] => []
  | v :: vs => v.opened :: opItems vs

def opPairs : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p, r.opened) :: opPairs ps

def opResult : Option Val → Option Val
  | none => none
  | some e => some e.opened
end

/-- A spread whose template reads its member's place, left to admit any
value. -/
def ntSpread : Option Val → Option Val
  | some s => some (if s.perMember then .any else s)
  | none => none

/-- A term of a generator's template as the generator's own instance
holds it: `any` where it holds a relative path. -/
def relAny (v : Val) : Val := if v.holdsRel then .any else v

mutual
/-- A generator's template with each term that holds a relative path,
other than a map, a list, a meet or a rider, read as `any` (`relAny`):
what the generator's own instance holds, since the template's relative
paths read at each member instead (`Val.relPart`). -/
def Val.relBlank : Val → Val
  | .map fs spread closed => .map (rbFields fs) spread closed
  | .list items spread closed => .list (rbItems items) spread closed
  | .meet a b => .meet a.relBlank b.relBlank
  | .ride k v r => .ride k v.relBlank r
  | .link v lt => .link v.relBlank lt
  | v => relAny v

def rbFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.relBlank) :: rbFields fs

def rbItems : List Val → List Val
  | [] => []
  | v :: vs => v.relBlank :: rbItems vs
end

/-- A term of a generator's template as the part met at each member holds
it: whole where it holds a relative path, and `any` otherwise. -/
def relWhole (v : Val) : Val := if v.holdsRel then v else .any

mutual
/-- The part of a generator's template that reads its member's place
through a relative path, through maps by key, lists by index, meets and
riders: a map's members that hold one, in an open map, a list's
elements, and any other term that holds one, whole (`relWhole`). Met at
a member of the generator's output, it asks of the member what the
template's relative paths read there. -/
def Val.relPart : Val → Val
  | .map fs _ _ => .map (rpFields fs) none false
  | .list items _ _ => .list (rpItems items) none false
  | .meet a b => .meet a.relPart b.relPart
  | .ride k v r => .ride k v.relPart r
  | .link v lt => .link v.relPart lt
  | v => relWhole v

def rpFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => if v.holdsRel then (k, o, v.relPart) :: rpFields fs else rpFields fs

def rpItems : List Val → List Val
  | [] => []
  | v :: vs => v.relPart :: rpItems vs
end

mutual
/-- The term with each spread whose template reads its member's place
left to admit any value (`ntSpread`), through maps by key, lists by
index, meets, riders and a generator's template, whose relative paths
it reads as `any` (`Val.relBlank`), where `Decls.landingD` reads one: the
schema each member's instance is met into. -/
def Val.neutral : Val → Val
  | .map fs spread closed => .map (ntFields fs) (ntSpread spread) closed
  | .list items spread closed => .list (ntItems items) (ntSpread spread) closed
  | .meet a b => .meet a.neutral b.neutral
  | .ride k v r => .ride k v.neutral r
  | .link v lt => .link v.neutral lt
  | .call f args => .call f (ntArgs f args)
  | v => v

def ntFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.neutral) :: ntFields fs

def ntItems : List Val → List Val
  | [] => []
  | v :: vs => v.neutral :: ntItems vs

/-- A call's arguments, a `copy`'s neutral, since its value is the
argument where the call stands, a generator's template neutral and with
its relative paths read as `any` (`Val.relBlank`), and an `emit`'s table
neutral, so that each generator its bodies hold reads its template so
too, the relative paths read where each instance lands in the output
instead (`Val.landedRels`). -/
def ntArgs (f : Fn) : List Val → List Val
  | [d, t] =>
    if f == .each || f == .pack then [d, t.neutral.relBlank]
    else if f == .emit then [d, t.neutral] else [d, t]
  | [d, t, k] => if f == .pack then [d, t.neutral.relBlank, k] else [d, t, k]
  | [v] => if f == .copy then [v.neutral] else [v]
  | args => args
end

/-! ## A result no selection takes

Ruling 123: a template in a result a selection doesn't take makes no
instance, so both ports read none of its relative paths. The definition
finds which result each selection takes, where the schema or the data
settles it, and reads each other result so. -/

mutual
/-- A term of a result no selection takes, as the definition reads it,
`tmpl` saying whether it stands in a generator's template there. In
such a template each relative path, at any depth, reads as `any`: only
a template keeps a relative path as written, to be read where each
instance lands, and a result not taken makes no instance, so nothing
reads the path (ruling 123). Each spread whose template reads its
member's place is left to admit any value, in a generator's template
or out of one (`utMember`). Every other path stays as written and has
to name something whether or not its result is taken (ruling 107): an
absolute one, a relative one outside a generator's template, which an
enclosing template's instance reads or which climbs off the top, and a
spread that is a relative path, which linking places where it's
written (`plBare`). -/
def Val.untakenAt (tmpl : Bool) : Val → Val
  | .path p => if tmpl && relPath p then .any else .path p
  | .len c => .len (c.untakenAt tmpl)
  | .map fs spread closed => .map (utFields tmpl fs) (utMember tmpl spread) closed
  | .list items spread closed => .list (utItems tmpl items) (utMember tmpl spread) closed
  | .or arms => .or (utArms tmpl arms)
  | .pref r x => .pref r (x.untakenAt tmpl)
  | .meet a b => .meet (a.untakenAt tmpl) (b.untakenAt tmpl)
  | .nof n cs => .nof (n.untakenAt tmpl) (utItems tmpl cs)
  | .must c m => .must (c.untakenAt tmpl) m
  | .when c t e => .when (c.untakenAt tmpl) (t.untakenAt tmpl) (utSpread tmpl e)
  | .contains c n => .contains (c.untakenAt tmpl) (n.untakenAt tmpl)
  | .rest t cs => .rest (t.untakenAt tmpl) (utCovers tmpl cs)
  | .select s arms d => .select (s.untakenAt tmpl) (utPairs tmpl arms) (utSpread tmpl d)
  | .filter s c => .filter (s.untakenAt tmpl) (c.untakenAt tmpl)
  | .call f args => .call f (utArgs tmpl (f == .each || f == .pack) args)
  | .ride k v r => .ride k (v.untakenAt tmpl) r
  | .link v lt => .link (v.untakenAt tmpl) (lt.untakenAt tmpl)
  | v => v

def utPairs (tmpl : Bool) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.untakenAt tmpl, r.untakenAt tmpl) :: utPairs tmpl ps

def utCovers (tmpl : Bool) : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs => (utSpread tmpl c, utSpread tmpl k, utSpread tmpl m) :: utCovers tmpl cs

def utFields (tmpl : Bool) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.untakenAt tmpl) :: utFields tmpl fs

def utItems (tmpl : Bool) : List Val → List Val
  | [] => []
  | v :: vs => v.untakenAt tmpl :: utItems tmpl vs

/-- A call's arguments in a result not taken, `gen` saying whether the
call is an `each` or a `pack`, whose second argument is its
template. -/
def utArgs (tmpl gen : Bool) : List Val → List Val
  | [] => []
  | [d] => [d.untakenAt tmpl]
  | d :: t :: ks => d.untakenAt tmpl :: t.untakenAt (tmpl || gen) :: utItems tmpl ks

def utSpread (tmpl : Bool) : Option Val → Option Val
  | none => none
  | some s => some (s.untakenAt tmpl)

/-- A map's or a list's spread in a result not taken: left to admit any
value where its template reads its member's place (`Val.perMember`), as
`ntSpread` leaves one read at each member, there being no member here;
any other read as the result is. -/
def utMember (tmpl : Bool) : Option Val → Option Val
  | none => none
  | some s => some (if s.perMember then .any else s.untakenAt tmpl)

def utArms (tmpl : Bool) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.untakenAt tmpl) :: utArms tmpl as
end

/-- A result no selection takes, as the definition reads it
(`Val.untakenAt`), read from outside any template of its own. -/
def Val.untaken (v : Val) : Val := v.untakenAt false

/-- A selection's arms with each result replaced by its place among
them, as text, from `i` on. -/
def markArms : ℕ → List (Val × Val) → List (Val × Val)
  | _, [] => []
  | i, (p, _) :: ps => (p, .lit (.str (toString i))) :: markArms (i + 1) ps

/-- Which result a selection takes, read under the declarations `W`,
which declare the document's paths as names: its place among the arms,
and the arms' count for the default. The selection is read as a round
of the paths reads it (`Decls.readU`), each result replaced by its place
(`markArms`), so the reading that makes the selection names the result.
None where that reading takes no result yet: the scrutinee waits on the
data or on a member, a path of it names nothing, or no pattern admits
it and there is no default. -/
def Decls.taken (W : Decls) (s : Val) (arms : List (Val × Val)) (d : Option Val) : Option ℕ :=
  match (W.readU
    (Val.select s (markArms 0 arms) (d.map fun _ => .lit (.str (toString arms.length)))).named).unwrap with
  | .lit (.str m) => m.toNat?
  | _ => none

mutual
/-- The term with each result a selection doesn't take read as one not
taken (`Val.untaken`), at any depth, in a template and under a check
too: where the selection, read under `W`, takes one result
(`Decls.taken`), each other holds only templates nothing instantiates.
The result taken is read in turn, as is every result of a selection
that takes none yet, and a scrutinee and a pattern stay as written. -/
def Val.readTaken (W : Decls) : Val → Val
  | .len c => .len (c.readTaken W)
  | .map fs spread closed => .map (rtFields W fs) (rtSpread W spread) closed
  | .list items spread closed => .list (rtItems W items) (rtSpread W spread) closed
  | .or arms => .or (rtArms W arms)
  | .pref r x => .pref r (x.readTaken W)
  | .meet a b => .meet (a.readTaken W) (b.readTaken W)
  | .nof n cs => .nof (n.readTaken W) (rtItems W cs)
  | .must c m => .must (c.readTaken W) m
  | .when c t e => .when (c.readTaken W) (t.readTaken W) (rtSpread W e)
  | .contains c n => .contains (c.readTaken W) (n.readTaken W)
  | .rest t cs => .rest (t.readTaken W) (rtCovers W cs)
  | .select s arms d =>
    .select s (rtPairs W (W.taken s arms d) 0 arms) (rtResult W ((W.taken s arms d).all (· == arms.length)) d)
  | .filter s c => .filter (s.readTaken W) (c.readTaken W)
  | .call f args => .call f (rtItems W args)
  | .ride k v r => .ride k (v.readTaken W) r
  | .link v lt => .link (v.readTaken W) (lt.readTaken W)
  | v => v

/-- A selection's arms from the place `i` on, `t` the place of the
result it takes: that result read in turn (`Val.readTaken`), and each
other as one not taken; every result read in turn where it takes none
yet. -/
def rtPairs (W : Decls) (t : Option ℕ) : ℕ → List (Val × Val) → List (Val × Val)
  | _, [] => []
  | i, (p, r) :: ps => (p, if t.all (· == i) then r.readTaken W else r.untaken) :: rtPairs W t (i + 1) ps

/-- A selection's default, read in turn where the selection takes it or
takes no result yet (`own`), and as one not taken otherwise. -/
def rtResult (W : Decls) (own : Bool) : Option Val → Option Val
  | none => none
  | some e => some (if own then e.readTaken W else e.untaken)

def rtCovers (W : Decls) : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs => (rtSpread W c, rtSpread W k, rtSpread W m) :: rtCovers W cs

def rtFields (W : Decls) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.readTaken W) :: rtFields W fs

def rtItems (W : Decls) : List Val → List Val
  | [] => []
  | v :: vs => v.readTaken W :: rtItems W vs

def rtSpread (W : Decls) : Option Val → Option Val
  | none => none
  | some s => some (s.readTaken W)

def rtArms (W : Decls) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.readTaken W) :: rtArms W as
end

mutual
/-- Whether a term holds a spread whose template reads its member's
place, where `Val.neutral` reads one, or in a result a selection there
can take (`Decls.armsRead`), or is a table written as a map that holds a
filter in a body's member (`Val.memberFilters`), which an `emit` reads
where its output lands (ruling 87). -/
def Val.perMembers : Val → Bool
  | .map fs spread c =>
    (Val.map fs spread c).memberFilters || pmFields fs || (spread.map Val.perMember).getD false
  | .list items spread _ => pmItems items || (spread.map Val.perMember).getD false
  | .meet a b => a.perMembers || b.perMembers
  | .ride _ v _ => v.perMembers
  | .link v _ => v.perMembers
  | .call f args => pmArgs f args
  | .select _ arms d => pmPairs arms || pmResult d
  | _ => false

def pmFields : List (String × Bool × Val) → Bool
  | [] => false
  | (_, _, v) :: fs => v.perMembers || pmFields fs

def pmItems : List Val → Bool
  | [] => false
  | v :: vs => v.perMembers || pmItems vs

def pmPairs : List (Val × Val) → Bool
  | [] => false
  | (_, r) :: ps => r.perMembers || pmPairs ps

def pmResult : Option Val → Bool
  | none => false
  | some e => e.perMembers

/-- Whether a call is a generator whose template reads its member's
place: through a relative path, or a spread that does; or an `emit`
whose table holds a relative path, which only the template of a
generator its bodies hold keeps as written (`plArgs`). -/
def pmArgs (f : Fn) : List Val → Bool
  | [_, t] => (f == .each || f == .pack) && (t.holdsRel || t.perMembers) || f == .emit && t.holdsRel
  | [_, t, _] => f == .pack && (t.holdsRel || t.perMembers)
  | [v] => f == .copy && v.perMembers
  | _ => false
end

/-- The spread a map or a list holds, where its template reads its
member's place. -/
def Val.memberSpread : Val → Option Val
  | .map _ (some s) _ | .list _ (some s) _ => if s.perMember then some s else none
  | _ => none

/-- The members a tree holds at a position, the riders around it read
through: a map's keys, and a list's indices. -/
def Val.membersAt (root : Val) (p : List Seg) : List Seg :=
  match (root.at p).map Val.unride with
  | some (.map fs _ _) => fs.map fun f => .key f.1
  | some (.list items _ _) => (List.range items.length).map .idx
  | _ => []

/-- Which paths a template's instance reads as copies: the recursions
`Decls.placed` declares a copy of where the instance stands (ruling
168). -/
def Decls.copied (ds : Decls) : Reads := fun pos q =>
  if ds.any (·.1 == useName (Use.place (absPath pos q)).key pos) then some true else none

/-- A spread's template at the member `t` below the position `p`: tried
on the member's key (`Val.atKey`), placed at the member, below `base`
where the tree stands there, its own spreads that read their member's
place left to admit any value, since each lands at its own members too,
and met at the member's path in `root` (`Val.putW`). -/
def Val.spreadInst (root s : Val) (rt : Reads) (base p : List Seg) (t : Seg) : Option Val :=
  root.putW (p ++ [t]) (((s.atKey t.text).atUses (fun _ _ => false) rt (fun _ => none) (base ++ p ++ [t])).placed
    (base ++ p ++ [t])).neutral

/-- A generator's template where it reads its member's place through a
relative path, `each`'s or `pack`'s, with a key or without: the part that
does (`Val.relPart`). -/
def Val.genTemplate : Val → Option Val
  | .call .each [_, t] | .call .pack [_, t] | .call .pack [_, t, _] =>
    if t.holdsRel then some t.relPart else none
  | _ => none

/-- A generator's template part at the member `t` of its output at the
position `p`: placed at the member, below `base`, its own spreads and
generators that read their member's place left as `Val.neutral` leaves
them, and met at the member's path in `root` (`Val.putW`). -/
def Val.genInst (root u : Val) (rt : Reads) (base p : List Seg) (t : Seg) : Option Val :=
  root.putW (p ++ [t]) ((u.atUses (fun _ _ => false) rt (fun _ => none) (base ++ p ++ [t])).placed
    (base ++ p ++ [t])).neutral

/-- Whether a term is an `emit` whose table holds a relative path, which
only the template of a generator its bodies hold keeps as written
(`plArgs`), a named table's in the body its name declares. -/
def Decls.emitsRel (ds : Decls) : Val → Bool
  | .call .emit [_, .alias n] => (ds.bodies n).any Val.holdsRel
  | .call .emit [_, t] => t.holdsRel
  | _ => false

/-- Whether a term is a named table, `emit(_, t)`, whose table holds a
relative path, or a table written as a map that holds a filter in a
body's member (`Val.memberFilters`, ruling 87): only an `emit` takes it,
as its table, so each generator and filter its bodies hold reads its
relative paths where each instance lands (`Val.landedRels`), its own
template reading them as `any`. -/
def Val.relTable : Val → Bool
  | .call .emit [.hole, t] => t.holdsRel
  | t => t.memberFilters

/-- Whether a term is one a tree's positions stop at, its riders read
through, no map and no list, and holds a relative path. -/
def Val.relLeaf (u : Val) : Bool :=
  u.holdsRel && match u.unride with
    | .map _ _ _ | .list _ _ _ => false
    | _ => true

/-- What an `emit` standing at the position `p` of `root` leaves where the
template of a generator its bodies hold left a relative path: at each
position of its output whose term holds one (`Val.relLeaf`), the term,
placed where it landed, below `base`, and met at its path in `root`
(`Val.putW`), as both ports read such a path where its instance lands,
after any list the body splices. A term the checker can't read, a
`filter` among them (decision 111), is placed only where `wide` holds,
outside the fragment the proofs cover. -/
def Val.landedRels (root : Val) (wide : Bool) (base p : List Seg) : List Val :=
  ((root.at p).getD .any).positions.filterMap fun q =>
    match root.at (p ++ q) with
    | some u =>
      if u.relLeaf && (wide || ((u.placed (base ++ p ++ q)).neutral).checkableAB) then
        root.putW (p ++ q) (u.placed (base ++ p ++ q)).neutral
      else none
    | none => none

/-- What the templates that land at a position of `root` make there: for
each term the schema `P` writes at the position (`Decls.landingD`),
whether written there, in a template that holds the position, in the
body of a name used there or where a path reference copies it from, the
template of a spread on it that reads its member's place, and the part
of a generator's template that reads its member's place through a
relative path (`Val.genTemplate`), each at each member `root` holds
there, placed below `base`, where `root` stands; and for an `emit` whose
bodies hold such a generator, each term its output holds that a relative
path reads from, where it landed (`Val.landedRels`). -/
def Decls.instancesAt (ds : Decls) (P root : Val) (base p : List Seg) : List Val :=
  (ds.landingD P ((P.size + ds.bodiesSize + p.length + 2) * (P.size + ds.bodiesSize + 2)) [(P, p)]).flatMap
    fun w =>
      (w.memberSpread.toList.flatMap fun s => (root.membersAt p).filterMap (root.spreadInst s ds.copied base p)) ++
        (w.genTemplate.toList.flatMap fun u => (root.membersAt p).filterMap (root.genInst u ds.copied base p)) ++
        if ds.emitsRel w then root.landedRels (!(w.checkableAB && ds.all (·.2.checkableAB))) base p else []

/-- The term `P`, standing at `base`, with each template that reads its
member's place, a spread's or the part of a generator's that does
through a relative path, read at each member `root` holds wherever it
lands, a name's body among the places (`Decls.instancesAt`), at every
position of `root`; the spread left to admit any other member, and the
generator's own template its relative paths as `any` (`Val.neutral`),
as both ports try such a template only on the members there are, at the
place each stands. -/
def Decls.membersRead (ds : Decls) (P root : Val) (base : List Seg) : Val :=
  if P.perMembers || ds.any (·.2.perMembers) then
    (root.positions.flatMap (ds.instancesAt P root base)).foldl .meet P.neutral
  else P

/-- The names whose bodies the templates `P` writes are read through at
each position of `root` (`Decls.landedNames`): each holds a copy whose
own templates are read there, at the members where it stands. -/
def Decls.reached (ds : Decls) (P root : Val) : List String :=
  root.positions.flatMap fun p =>
    ds.landedNames P ((P.size + ds.bodiesSize + p.length + 2) * (P.size + ds.bodiesSize + 2)) [(P, p)]

mutual
/-- The term `v`, standing at `pos` in `root` and below `base` in the
document, with each result of each selection it holds, through maps by
key, lists by index, meets, riders and links, read at each member `root`
holds where the selection stands (`Decls.membersRead`): the result a
selection takes stands there, and `root`, read with its selections made,
holds the members that result meets, as both ports read a template in
the result they take. Where the selection, read under `W`, takes one
result (`Decls.taken`), each other is read as a result not taken
(`Val.untaken`) and at no member, since both ports read no template
there, a name's body among them (ruling 123). Where `W` is none or the
selection takes no result yet, every result is read at the members. -/
def Decls.armsRead (ds : Decls) (W : Option Decls) (root : Val) (base pos : List Seg) : Val → Val
  | .map fs spread closed => .map (ds.arFields W root base pos fs) spread closed
  | .list items spread closed => .list (ds.arElems W root base pos 0 items) spread closed
  | .meet a b => .meet (ds.armsRead W root base pos a) (ds.armsRead W root base pos b)
  | .ride k v r => .ride k (ds.armsRead W root base pos v) r
  | .link v lt => .link (ds.armsRead W root base pos v) lt
  | .select s arms d =>
    .select s (ds.arPairs W root base pos (W.bind fun w => w.taken s arms d) 0 arms)
      (ds.arResult W root base pos ((W.bind fun w => w.taken s arms d).all (· == arms.length)) d)
  | v => v

def Decls.arFields (ds : Decls) (W : Option Decls) (root : Val) (base pos : List Seg) :
    List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, ds.armsRead W root base (pos ++ [.key k]) v) :: ds.arFields W root base pos fs

def Decls.arElems (ds : Decls) (W : Option Decls) (root : Val) (base pos : List Seg) : ℕ → List Val → List Val
  | _, [] => []
  | i, v :: vs => ds.armsRead W root base (pos ++ [.idx i]) v :: ds.arElems W root base pos (i + 1) vs

def Decls.arPairs (ds : Decls) (W : Option Decls) (root : Val) (base pos : List Seg) (t : Option ℕ) :
    ℕ → List (Val × Val) → List (Val × Val)
  | _, [] => []
  | i, (p, r) :: ps =>
    (p, if t.all (· == i) then
        ds.membersRead (ds.armsRead W root base pos r) ((root.at pos).getD .any) (base ++ pos)
      else r.untaken) :: ds.arPairs W root base pos t (i + 1) ps

def Decls.arResult (ds : Decls) (W : Option Decls) (root : Val) (base pos : List Seg) (own : Bool) :
    Option Val → Option Val
  | none => none
  | some e =>
    some (if own then ds.membersRead (ds.armsRead W root base pos e) ((root.at pos).getD .any) (base ++ pos)
      else e.untaken)
end

mutual
/-- The names whose bodies `Decls.armsRead` reads a selection's results
through (`Decls.reached`): each holds a copy whose own templates are read
where the result stands. -/
def Decls.armsReached (ds : Decls) (root : Val) (pos : List Seg) : Val → List String
  | .map fs _ _ => ds.arnFields root pos fs
  | .list items _ _ => ds.arnElems root pos 0 items
  | .meet a b => ds.armsReached root pos a ++ ds.armsReached root pos b
  | .ride _ v _ => ds.armsReached root pos v
  | .link v _ => ds.armsReached root pos v
  | .select _ arms d => ds.arnPairs root pos arms ++ ds.arnResult root pos d
  | _ => []

def Decls.arnFields (ds : Decls) (root : Val) (pos : List Seg) : List (String × Bool × Val) → List String
  | [] => []
  | (k, _, v) :: fs => ds.armsReached root (pos ++ [.key k]) v ++ ds.arnFields root pos fs

def Decls.arnElems (ds : Decls) (root : Val) (pos : List Seg) : ℕ → List Val → List String
  | _, [] => []
  | i, v :: vs => ds.armsReached root (pos ++ [.idx i]) v ++ ds.arnElems root pos (i + 1) vs

def Decls.arnPairs (ds : Decls) (root : Val) (pos : List Seg) : List (Val × Val) → List String
  | [] => []
  | (_, r) :: ps =>
    ds.armsReached root pos r ++ ds.reached r ((root.at pos).getD .any) ++ ds.arnPairs root pos ps

def Decls.arnResult (ds : Decls) (root : Val) (pos : List Seg) : Option Val → List String
  | none => []
  | some e => ds.armsReached root pos e ++ ds.reached e ((root.at pos).getD .any)
end

mutual
/-- Each name the term `v`, standing at `pos`, uses, with the position
it's used at: through maps by key, lists by index, meets, riders and
links, and in a disjunction's arms, a preference and a selection's
results, which stand where the term does. -/
def Val.usedAt (pos : List Seg) : Val → List (String × List Seg)
  | .alias n => [(n, pos)]
  | .map fs _ _ => usdFields pos fs
  | .list items _ _ => usdItems pos 0 items
  | .meet a b => a.usedAt pos ++ b.usedAt pos
  | .ride _ v _ => v.usedAt pos
  | .link v _ => v.usedAt pos
  | .or arms => usdArms pos arms
  | .pref _ x => x.usedAt pos
  | .select _ arms d => usdPairs pos arms ++ usdResult pos d
  | _ => []

def usdFields (pos : List Seg) : List (String × Bool × Val) → List (String × List Seg)
  | [] => []
  | (k, _, v) :: fs => v.usedAt (pos ++ [.key k]) ++ usdFields pos fs

def usdItems (pos : List Seg) : ℕ → List Val → List (String × List Seg)
  | _, [] => []
  | i, v :: vs => v.usedAt (pos ++ [.idx i]) ++ usdItems pos (i + 1) vs

def usdArms (pos : List Seg) : List (ℕ × Val) → List (String × List Seg)
  | [] => []
  | (_, a) :: as => a.usedAt pos ++ usdArms pos as

def usdPairs (pos : List Seg) : List (Val × Val) → List (String × List Seg)
  | [] => []
  | (_, r) :: ps => r.usedAt pos ++ usdPairs pos ps

def usdResult (pos : List Seg) : Option Val → List (String × List Seg)
  | none => []
  | some e => e.usedAt pos
end

/-- The position each name is used at, where the schema `S` uses it or
the body of a name used at a position uses it, as deep as the document
declares names: the place a copy stands, since each copy has one use. -/
def Decls.usePlaces (ds : Decls) (S : Val) : List (String × List Seg) :=
  (List.range ds.length).foldl
    (fun acc _ => S.usedAt [] ++ ds.flatMap fun d => ((acc.lookup d.1).map fun q => d.2.usedAt q).getD []) []

/-- A copy's body with each selection's results read where the copy
stands (`Decls.armsRead`), where the document uses it at a position. -/
def Decls.copyArms (ds : Decls) (W : Option Decls) (root : Val) (places : List (String × List Seg))
    (d : String × Val) : Val :=
  ((places.lookup d.1).map fun q => ds.armsRead W root [] q d.2).getD d.2

/-- The tree a body's own place holds: the normal form of the name's
bodies, met, as `Decls.bodyAt` reads the place, each template that reads
its member's place blanked (`Val.opened`), so that a template in one body
reads at each member another body of the name writes. -/
def Decls.ownRoot (ds : Decls) (d : String × Val) : Val :=
  normaliseD ds (ds.readU ((ds.filter (·.1 == d.1)).foldl (fun acc e => .meet acc e.2.opened) .any))

/-- A body read at its own place (`Seg.own`): each template that
reads its member's place read at each member the body's own normal form
holds (`Decls.membersRead`), in a selection's results too
(`Decls.armsRead`), as both ports read a body there whether or not
anything uses it. -/
def Decls.ownRead (ds : Decls) (W : Option Decls) (d : String × Val) : Val :=
  ds.membersRead (ds.armsRead W (ds.ownRoot d) [.own d.1] [] d.2) (ds.ownRoot d) [.own d.1]

/-! ## A path reference's copy reads its relative paths where it stands

Ruling 26 again: a path reference to a place whose terms read their own
place is a copy of what the document writes there, read where the
reference stands, as a use of a name is. What the data writes at the
place is part of what the document writes there, as `vet(S, D)` and
`eval(S ∪ D)` are one question, so it meets the copy too. -/

/-- What a term leaves for the next step of a path through its members
alone, a map's member and a list's element at the step: as
`Val.stepItems` reads one, but no template, a spread's or a
generator's, which holds every member and names none. -/
def Val.stepMembers (t : Val) (s : Seg) (p : List Seg) : List (Val × List Seg) :=
  match s.stepIn t, t with
  | some (.key k), .map fs _ _ => (fs.filter fun f => f.1 == k).map fun f => (f.2.2, p)
  | some (.idx i), .list items _ _ => items[i]?.toList.map fun w => (w, p)
  | _, _ => []

/-- One step of reading what the schema `S` writes at a path, on an
item, a term, the position it stands at and the path left below it, as
`landStep` reads one, but a term that the path is spent at taken whole,
riders and all, a relative path reference read from where it stands
(`absPath`), and a name stepped into through each of its bodies; through
templates too where `tm` holds, and through members alone where it
doesn't (`Val.stepMembers`). -/
def Decls.landStepAt (ds : Decls) (S : Val) (tm : Bool) (i : Val × List Seg × List Seg) :
    List Val × List (Val × List Seg × List Seg) :=
  match i.1, i.2.2 with
  | .meet a b, _ => ([], [(a, i.2.1, i.2.2), (b, i.2.1, i.2.2)])
  | .path q, _ => if relPath (absPath i.2.1 q) then ([], []) else ([], [(S, [], absPath i.2.1 q ++ i.2.2)])
  | .ride .type (.path q) _, [] | .ride .hide (.path q) _, [] => ([], [(.path q, i.2.1, [])])
  | t, [] => ([t], [])
  | .ride _ v _, p => ([], [(v, i.2.1, p)])
  | .link v _, p => ([], [(v, i.2.1, p)])
  | .alias n, p => ([], (ds.filter (·.1 == n)).map fun d => (d.2, i.2.1, p))
  | .call .copy [x], p => ([], [(x, i.2.1, p)])
  | t, s :: p =>
    ([], ((if tm then t.stepItems s p else t.stepMembers s p).map fun w =>
      (w.1, i.2.1 ++ [(s.stepIn t).getD s], w.2)))

/-- What the schema `S` writes at a path, read from the items within `n`
steps (`Decls.landStepAt`). -/
def Decls.landingAt (ds : Decls) (S : Val) (tm : Bool) : ℕ → List (Val × List Seg × List Seg) → List Val
  | 0, _ => []
  | _, [] => []
  | n + 1, i :: rest => (ds.landStepAt S tm i).1 ++ ds.landingAt S tm n ((ds.landStepAt S tm i).2 ++ rest)

/-- The places the reading of `Decls.landingAt` is for, each item's
position with the path left below it: the place itself, and each place
a path reference on the way names, with what is left of the path, where
the data writes too. -/
def Decls.landPlaces (ds : Decls) (S : Val) : ℕ → List (Val × List Seg × List Seg) → List (List Seg)
  | 0, _ => []
  | _, [] => []
  | n + 1, i :: rest => (i.2.1 ++ i.2.2) :: ds.landPlaces S n ((ds.landStepAt S true i).2 ++ rest)

/-- The budget a reading of what the document writes at `p` takes, which
the schema and the bodies bound. -/
def Decls.landBudget (ds : Decls) (S : Val) (p : List Seg) : ℕ :=
  (S.size + ds.bodiesSize + p.length + 2) * (S.size + ds.bodiesSize + 2)

/-- What the document writes at a place (`Decls.landingAt`). -/
def Decls.written (ds : Decls) (S : Val) (p : List Seg) : List Val :=
  ds.landingAt S true (ds.landBudget S p) [(S, [], p)]

/-- Whether the document writes at a place through its members alone, so
that the place is one the schema holds, not one a template would
reach if a member stood there. -/
def Decls.writes (ds : Decls) (S : Val) (p : List Seg) : Bool :=
  !(ds.landingAt S false (ds.landBudget S p) [(S, [], p)]).isEmpty

/-- The places the data at a place is read from (`Decls.landPlaces`). -/
def Decls.writtenAt (ds : Decls) (S : Val) (p : List Seg) : List (List Seg) :=
  ds.landPlaces S (ds.landBudget S p) [(S, [], p)]

mutual
/-- Whether what the document writes at a place reads its own place, so
that a copy of it reads again where the copy stands: the schema holds
the place (`Decls.writes`), and one of its terms holds, beneath its top
(`Val.underTop`), a relative path, a template's among them, a use of a
name of `rs`, or a path reference to such a place, or uses at its top a
name whose bodies do (`Decls.deepName`), within `k` turns. A place
whose terms read their own place at their top alone, a call or an
operation over a relative path, is none: a path reads its value where
it stands (ruling 104). -/
def Decls.relTarget (ds : Decls) (S : Val) (rs : List String) : ℕ → List Seg → Bool
  | 0, _ => false
  | k + 1, p =>
    match ds.written S p with
    | [] => false
    | ws => ds.writes S p && ws.any fun w =>
        (w.underTop.any fun b => b.holdsRel || b.refs.any rs.contains ||
          b.paths.any fun q => !relPath q && ds.relTarget S rs k q) ||
        w.topRefs.any fun n => ds.deepName S rs k n

/-- Whether a name's bodies read their own place beneath their top, as
`Decls.relTarget` asks of a place, a name used at a body's top read the
same way, within `k` turns. -/
def Decls.deepName (ds : Decls) (S : Val) (rs : List String) : ℕ → String → Bool
  | 0, _ => false
  | k + 1, n =>
    (ds.filter (·.1 == n)).any fun d =>
      (d.2.underTop.any fun b => b.holdsRel || b.refs.any rs.contains ||
        b.paths.any fun q => !relPath q && ds.relTarget S rs k q) ||
      d.2.topRefs.any fun m => ds.deepName S rs k m
end

/-- Whether the document writes a relative path at all, in the schema or
in a body; a copy reads its own place only through one. -/
def Decls.writesRel (ds : Decls) (S : Val) : Bool :=
  S.holdsRel || ds.any (fun d => d.2.holdsRel)

/-- The names whose bodies read their own place: those whose bodies
write a relative path, use such a name, or hold a path reference to a
place whose terms read their own place (`Decls.relTarget`), read to a
fixed point. -/
def Decls.relNames (ds : Decls) (S : Val) : List String :=
  if ds.writesRel S then
    (List.range ds.length).foldl
      (fun rs _ => (ds.filter fun d => d.2.holdsRel || d.2.refs.any rs.contains ||
          d.2.paths.any fun q => !relPath q && ds.relTarget S rs (S.size + 1) q).map (·.1)) []
  else []

/-- The names whose uses read as copies wherever they stand: those whose
bodies read their own place (`Decls.relNames`), a recursive name aside,
whose uses `Decls.reachesAt` picks. -/
def Decls.copyNames (ds : Decls) (S : Val) : List String :=
  (ds.relNames S).filter fun n => !ds.recursiveB n

/-- Whether a use of a recursive name standing at `p` reads as the copy
of its body placed there (ruling 26): where the data `oj` writes at
`p`, or the document writes something there besides a use of a
recursive name, through its members and the names that aren't
recursive. So the copies stop where the recursion meets nothing to
unfold against, and a use beyond them reads its body at its own place,
as no data or term reaches there. -/
def Decls.reachesAt (ds : Decls) (S : Val) (oj : Option Data) (p : List Seg) : Bool :=
  (oj.bind fun j => j.at p).isSome ||
    (Decls.landingAt (ds.filter fun (d : String × Val) => !ds.recursiveB d.1) S false (ds.landBudget S p)
      [(S, [], p)]).any fun t => !(t.unride.alias?.any ds.recursiveB)

/-- The places a path reference to reads as a copy, those whose terms
read their own place through a relative path or a use of a name of `rs`
(`Decls.relTarget`); none where the document writes no relative path. -/
def Decls.copyTargets (ds : Decls) (S : Val) (rs : List String) : List Seg → Bool :=
  if ds.writesRel S then ds.relTarget S rs (S.size + 1) else fun _ => false

/-- What the schema `S` writes at a place as written: as
`Decls.written` reads it, but through a preference and each arm of a
disjunction too, and a path or a name the place holds left as it
stands. -/
def Decls.writtenRaw (ds : Decls) (S : Val) (tm : Bool) : ℕ → List (Val × List Seg × List Seg) → List Val
  | 0, _ => []
  | _, [] => []
  | n + 1, i :: rest =>
    match i.1.unride, i.2.2 with
    | .path q, [] => .path q :: ds.writtenRaw S tm n rest
    | .alias m, [] => .alias m :: ds.writtenRaw S tm n rest
    | .pref _ v, s :: p => ds.writtenRaw S tm n ((v, i.2.1, s :: p) :: rest)
    | .or arms, s :: p => ds.writtenRaw S tm n (arms.map (fun a => (a.2, i.2.1, s :: p)) ++ rest)
    | _, _ => (ds.landStepAt S tm i).1 ++ ds.writtenRaw S tm n ((ds.landStepAt S tm i).2 ++ rest)

/-- The uses the terms at a use's place hold, each with where it stands
and whether a key or an element lies between: of a name, its bodies
where it stands, and of a path, what the document writes at the place it
names (`Decls.writtenRaw`), the paths among them those `rt` reads. -/
def Decls.usesUnder (ds : Decls) (S : Val) (rt : Reads) (u : Use × List Seg) : List ((Use × List Seg) × Bool) :=
  match u.1 with
  | .name n => ((ds.filter (·.1 == n)).flatMap fun d => d.2.usesAt (fun _ _ => true) rt u.2).map
      fun w => (w, w.2 != u.2)
  | .place p => ((ds.writtenRaw S true (ds.landBudget S p) [(S, [], p)]).flatMap fun t =>
      t.usesAt (fun _ _ => true) rt p).map fun w => (w, w.2 != p)

/-- The uses following the uses `us` comes to, within `k` turns, each
with whether a key or an element lies between. -/
def Decls.usesFrom (ds : Decls) (S : Val) : ℕ → List ((Use × List Seg) × Bool) → List ((Use × List Seg) × Bool)
  | 0, us => us
  | k + 1, us =>
    let us' := (us ++ us.flatMap fun u => (ds.usesUnder S (fun _ _ => some true) u.1).map fun w => (w.1, w.2 || u.2)).eraseDups
    if us'.length == us.length then us else ds.usesFrom S k us'

/-- The uses following the terms at the place `p` comes to. -/
def Decls.usesOf (ds : Decls) (S : Val) (p : List Seg) : List ((Use × List Seg) × Bool) :=
  ds.usesFrom S (S.size + ds.bodiesSize + 1) (ds.usesUnder S (fun _ _ => some true) (.place p, p)).eraseDups

/-- Whether following the terms at a place comes back to the place, past
a key or an element at least. -/
def Decls.leadsHome (ds : Decls) (S : Val) (p : List Seg) : Bool := (ds.usesOf S p).any fun u => u.2 && u.1.1 == .place p

/-- Whether the path `q` standing at `pos` is a recursion (ruling 168):
it names a place around itself, directly or through the paths that place
holds at its top, or following the place it names comes, past a key or an element at least, to a path
written with the same steps that names the place too. -/
def Decls.recurs (ds : Decls) (S : Val) (pos q : List Seg) : Bool :=
  let p := absPath pos q
  p.isPrefixOf pos || (ds.usesOf S p).any (fun u => !u.2 && match u.1.1 with
      | .place r => r.isPrefixOf pos && r != pos
      | .name _ => false) ||
    (((.place p, p), false) :: ds.usesOf S p).any fun u =>
    (ds.usesUnder S (fun a q' => if q' == q && absPath a q' == p then some true else none) u.1).any fun w =>
      w.1.1 == .place p && (w.2 || u.2)

/-- Whether following the terms at a place comes to a recursion, there or
further on. -/
def Decls.leadsRound (ds : Decls) (S : Val) (p : List Seg) : Bool :=
  ds.leadsHome S p || (ds.usesOf S p).any fun u => match u.1.1 with
    | .place r => ds.leadsHome S r
    | .name _ => false

/-- Whether a term itself writes a place, through its members and the
arms and the preferences it holds, and no path or name, within `k`
steps. -/
def Val.writesPlace : ℕ → Val → List Seg → Bool
  | _, _, [] => true
  | 0, _, _ => false
  | k + 1, .meet a b, p => Val.writesPlace k a p || Val.writesPlace k b p
  | k + 1, .ride _ v _, p => Val.writesPlace k v p
  | k + 1, .link v _, p => Val.writesPlace k v p
  | k + 1, .pref _ v, p => Val.writesPlace k v p
  | k + 1, .or arms, p => arms.any fun a => Val.writesPlace k a.2 p
  | k + 1, v, s :: p => (v.stepMembers s p).any fun w => Val.writesPlace k w.1 w.2

/-- Whether the schema itself writes the place (`Val.writesPlace`). -/
def Val.holdsPlace (S : Val) (p : List Seg) : Bool := Val.writesPlace (S.size + p.length + 1) S p

/-- Whether a path standing at `pos` stays as written until something
meets it: a recursion, and one that leads to a recursion where only a
copy or a template puts it. -/
def Decls.unfolds (ds : Decls) (S : Val) (pos q : List Seg) : Bool :=
  ds.recurs S pos q || (!S.holdsPlace pos && ds.leadsRound S (absPath pos q))

/-- Whether the terms at a place refer to the place, through names and
paths from the top, a template's among them. -/
def Decls.loops (ds : Decls) (S : Val) (p : List Seg) : Bool :=
  let named (t : Val) := (ds.filter fun d => t.refs.any fun n => n == d.1 || (ds.reach ds.succ n).contains d.1).map (·.2)
  let from' (r : List Seg) := (ds.writtenRaw S true (ds.landBudget S r) [(S, [], r)]).flatMap fun t => (t :: named t).flatMap fun b => b.paths.filter (!relPath ·)
  let step (ps : List (List Seg)) := (ps ++ ps.flatMap from').eraseDups
  ((List.range (S.size + ds.bodiesSize)).foldl
    (fun ps _ => if (step ps).length == ps.length then ps else step ps) (from' p).eraseDups).contains p

/-- Whether the copy a use reads takes no seal of its own `type()`, as
no recursive name does: a use of one, a path to a place that leads back
to itself through names and paths from the top, and a relative path that
is a recursion. -/
def Decls.unsealed (ds : Decls) (S : Val) (u : Use × List Seg) : Bool :=
  match u.1 with
  | .name n => ds.recursiveB n
  | .place p =>
    ds.loops S p ||
      (ds.writtenRaw S true (ds.landBudget S u.2) [(S, [], u.2)]).any fun t =>
        !(t.usesAt (fun _ _ => false) (fun a q =>
          if a == u.2 && relPath q && absPath a q == p && ds.recurs S a q then some true else none) u.2).isEmpty

/-- Whether something meets a recursion standing at `pos`: the data
`oj`, or a term the document writes there besides one that holds a
recursion there. -/
def Decls.meetsAt (ds : Decls) (S : Val) (oj : Option Data) (pos : List Seg) : Bool :=
  (oj.bind fun j => j.at pos).isSome ||
    (ds.writtenRaw S true (ds.landBudget S pos) [(S, [], pos)]).any fun
      | .path q => !ds.unfolds S pos q
      | .alias n => !ds.recursiveB n
      | t => (t.usesAt (fun _ _ => false) (fun a q => if a == pos && ds.unfolds S a q then some true else none) pos).isEmpty

/-- Whether a path standing at `pos`, at the top of a `filter`'s
condition, names the filter: a call that reads its own value (ruling
140), where no level unfolds. -/
def Decls.triesOwn (ds : Decls) (S : Val) (pos q : List Seg) : Bool :=
  let p := pos.dropLast
  pos == p ++ [.up 0] && absPath pos q == p &&
    (ds.writtenRaw S true (ds.landBudget S p) [(S, [], p)]).any fun
      | .filter _ _ => true
      | _ => false

/-- How each path reference reads (ruling 168): one to a place whose
terms read their own place (`Decls.copyTargets`) as a copy where it
stands, but a recursion only where something meets it
(`Decls.meetsAt`). A relative one that nothing meets reads as `any`, as one from the top does but
where the place refers to itself through such paths alone, which reads as
written. -/
def Decls.reads (ds : Decls) (S : Val) (oj : Option Data) (rs : List String) : Reads := fun pos q =>
  if absPath pos q != pos && (ds.copyTargets S rs (absPath pos q) ||
      relPath q && (absPath pos q).isPrefixOf pos && !(ds.written S (absPath pos q)).isEmpty && !ds.triesOwn S pos q) then
    if ds.unfolds S pos q then
      if ds.meetsAt S oj pos then some true else if relPath q || !ds.loops S (absPath pos q) then some false else none
    else some true
  else none

/-- What a use is a copy of: a name's bodies, and for a path reference,
what the document writes at its place (`Decls.written`). -/
def Decls.useBodies (ds : Decls) (S : Val) : Use → List Val
  | .name n => (ds.filter (·.1 == n)).map (·.2)
  | .place p => ds.written S p

/-! ## A template writes out what it copies

Ruling 106 of the design note's §7: an instance of a template is where
its paths stand, so a use a template holds reads as a copy standing at
each instance (ruling 26). No written position names an instance, so the
template holds what the use copies, as written, and each instance reads
its relative paths where it stands, as it reads the template's own. -/

/-- Whether a path names one place wherever it's read from: it holds no
relative step, a template's member (`.up 0`) among them. -/
def fixedPath (p : List Seg) : Bool :=
  p.all fun
    | .up _ => false
    | _ => true

mutual
/-- The term standing at `pos` with the uses `sub` reads as copies
written out in each template it holds: a spread's, an `each`'s or a
`pack`'s, and a `filter`'s condition, each standing at a member, a step
no written path names (`.up 0`). In a template, a name where `tn` holds
and a path where `tp` holds read as what `sub` gives at the place they
stand: not the path a `move` reads, the data a call reads, a `filter`'s
source or a `match`'s scrutinee or pattern, read where their targets
stand (`Val.atUses`). -/
def Val.inlined (sub : List Seg → Use → Option Val) (tn tp : Bool) (pos : List Seg) : Val → Val
  | .alias n => if tn then (sub pos (.name n)).getD (.alias n) else .alias n
  | .path q => if tp then (sub pos (.place (absPath pos q))).getD (.path q) else .path q
  | .len c => .len (c.inlined sub tn tp pos)
  | .map fs spread closed =>
    .map (inlFields sub tn tp pos fs) (inlSpread sub true true (pos ++ [.up 0]) spread) closed
  | .list items spread closed =>
    .list (inlElems sub tn tp pos 0 items) (inlSpread sub true true (pos ++ [.up 0]) spread) closed
  | .or arms => .or (inlArms sub tn tp pos arms)
  | .pref r x => .pref r (x.inlined sub tn tp pos)
  | .meet a b => .meet (a.inlined sub tn tp pos) (b.inlined sub tn tp pos)
  | .nof n cs => .nof (n.inlined sub tn tp pos) (inlItems sub tn tp pos cs)
  | .must c m => .must (c.inlined sub tn tp pos) m
  | .when c t e => .when (c.inlined sub tn tp pos) (t.inlined sub tn tp pos) (inlSpread sub tn tp pos e)
  | .contains c n => .contains (c.inlined sub tn tp pos) (n.inlined sub tn tp pos)
  | .rest t cs => .rest (t.inlined sub tn tp pos) (inlCovers sub tn tp pos cs)
  | .select s arms d =>
    .select (s.inlined sub tn false pos) (inlPairs sub tn tp pos arms) (inlSpread sub tn tp pos d)
  | .filter s c => .filter (s.inlined sub tn false pos) (c.inlined sub true true (pos ++ [.up 0]))
  | .call f args =>
    .call f (inlArgs sub tn (tp && f != .move) (tp && f != .move && !f.readsData) pos f args)
  | .ride k v r => .ride k (v.inlined sub tn tp pos) r
  | .link v lt => .link (v.inlined sub tn tp pos) lt
  | v => v

def inlPairs (sub : List Seg → Use → Option Val) (tn tp : Bool) (pos : List Seg) :
    List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.inlined sub tn false pos, r.inlined sub tn tp pos) :: inlPairs sub tn tp pos ps

def inlCovers (sub : List Seg → Use → Option Val) (tn tp : Bool) (pos : List Seg) : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs =>
    (inlSpread sub tn tp pos c, inlSpread sub tn tp pos k, inlSpread sub tn tp pos m) :: inlCovers sub tn tp pos cs

def inlFields (sub : List Seg → Use → Option Val) (tn tp : Bool) (pos : List Seg) :
    List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.inlined sub tn tp (pos ++ [.key k])) :: inlFields sub tn tp pos fs

def inlElems (sub : List Seg → Use → Option Val) (tn tp : Bool) (pos : List Seg) : ℕ → List Val → List Val
  | _, [] => []
  | i, v :: vs => v.inlined sub tn tp (pos ++ [.idx i]) :: inlElems sub tn tp pos (i + 1) vs

def inlItems (sub : List Seg → Use → Option Val) (tn tp : Bool) (pos : List Seg) : List Val → List Val
  | [] => []
  | v :: vs => v.inlined sub tn tp pos :: inlItems sub tn tp pos vs

/-- A call's arguments, the first read with the paths `tp₀` allows, and
a generator's template in a template of its own, standing at a member. -/
def inlArgs (sub : List Seg → Use → Option Val) (tn tp tp₀ : Bool) (pos : List Seg) (f : Fn) :
    List Val → List Val
  | [] => []
  | v :: vs => v.inlined sub tn tp₀ pos ::
      (if f = .each ∨ f = .pack then inlItems sub true true (pos ++ [.up 0]) vs else inlArgs sub tn tp tp pos f vs)

def inlSpread (sub : List Seg → Use → Option Val) (tn tp : Bool) (pos : List Seg) : Option Val → Option Val
  | none => none
  | some s => some (s.inlined sub tn tp pos)

def inlArms (sub : List Seg → Use → Option Val) (tn tp : Bool) (pos : List Seg) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.inlined sub tn tp pos) :: inlArms sub tn tp pos as
end

/-- The terms of a list met, none for an empty one. -/
def meetAll : List Val → Option Val
  | [] => none
  | v :: vs => some (vs.foldl .meet v)

/-- What a use standing at `pos` in a template writes out, where it
reads as a copy: a name of `rn`, or a path to one place (`fixedPath`)
`rt` holds that the use doesn't stand inside. It's what the use copies
(`Decls.useBodies`), each term with its own uses written out in turn,
within `k` turns, met, and met with what `dl` reads at a place, without
the identity a body declares and without its marks, as a reference
copies a value (`Decls.env`). A use of a definition stays as written,
since its copy is an instance, sealed where the name is read. -/
def Decls.tmplCopy (ds : Decls) (S : Val) (rn : String → Bool) (rt : List Seg → Bool)
    (dl : List Seg → Option Val) : ℕ → List Seg → Use → Option Val
  | 0 => fun _ _ => none
  | k + 1 => fun pos u =>
    let copied : Bool :=
      match u with
      | .name n => rn n
      | .place p => fixedPath p && rt p && !p.isPrefixOf pos
    let data : Option Val :=
      match u with
      | .name _ => none
      | .place p => dl p
    if copied && !(ds.useBodies S u).any (·.hasMark .type) then
      (meetAll ((ds.useBodies S u).map (fun b => b.inlined (ds.tmplCopy S rn rt dl k) true true pos) ++
        data.toList)).map fun v => v.unident.unmark
    else none

/-- What a use in a template writes out (`Decls.tmplCopy`), but a path
from the top to a place that leads back to itself, which would write out
without end: the same path spelled from the member, so that it's read at
each (`Val.perMember`), as a copy where the data reach it. -/
def Decls.tmplSub (ds : Decls) (S : Val) (rn : String → Bool) (rt : List Seg → Bool)
    (dl : List Seg → Option Val) (k : ℕ) (pos : List Seg) (u : Use) : Option Val :=
  match u with
  | .place p =>
    if fixedPath p && rt p && ds.leadsHome S p && !p.isPrefixOf pos then some (.path (.up pos.length :: p))
    else ds.tmplCopy S rn (fun p => rt p && !ds.leadsHome S p) dl k pos u
  | .name _ => ds.tmplCopy S rn (fun p => rt p && !ds.leadsHome S p) dl k pos u

/-- The copies of the bodies the uses `us` read: each body of the name,
or each term the document writes at the place, its own uses read as
copies in turn, met with what `dl` reads at a place one names, and its
relative paths placed where the use stands as the schema's are
(`Val.placedT`), a spread that is one kept to be read at each member,
declared under the use's name (`useName`, `Use.key`), within `k` turns,
enough for every chain of uses that isn't recursive; a use the turns
don't reach reads as written (`Use.plain`). -/
def Decls.copies (ds : Decls) (S : Val) (rs : List Seg → String → Bool) (rt : Reads)
    (dl : List Seg → Option Val) (op : Use × List Seg → Bool) : ℕ → List (Use × List Seg) → Decls
  | 0, us => us.eraseDups.map fun u => (useName u.1.key u.2, u.1.plain)
  | k + 1, us =>
    (us.eraseDups.flatMap fun u =>
        (ds.useBodies S u.1).map fun b =>
          (useName u.1.key u.2, ((if op u then b.unmark else b).atUses rs rt dl u.2).placedTBody u.2)) ++
      ds.copies S rs rt dl op k (us.eraseDups.flatMap fun u => (ds.useBodies S u.1).flatMap fun b => b.usesAt rs rt u.2)

/-- The places the spreads of the copies `Decls.copies` declares name
(`Val.bares`), each copy where it stands, on the maps and lists the data
`j` writes, as both ports read a copy's spread once the data meets it. -/
def Decls.copyBares (ds : Decls) (S : Val) (rs : List Seg → String → Bool) (rt : Reads) (j : Data) :
    ℕ → List (Use × List Seg) → List (List Seg)
  | 0, _ => []
  | k + 1, us =>
    (us.eraseDups.flatMap fun u => (ds.useBodies S u.1).flatMap fun b =>
        ((b.bares u.2).filter fun p => (j.at p.1).isSome).map (·.2)) ++
      ds.copyBares S rs rt j k (us.eraseDups.flatMap fun u => (ds.useBodies S u.1).flatMap fun b => b.usesAt rs rt u.2)

/-- What the data `j` writes at the places `rs` name, met; none where it
writes at none. -/
def dataLit (j : Data) (rs : List (List Seg)) : Option Val :=
  match rs.eraseDups.filterMap fun r => (j.at r).map Data.term with
  | [] => none
  | v :: vs => some (vs.foldl .meet v)

/-- The recursions the data `j` meets that only a template writes there,
a spread's among them: each path a term of the document holds at a place
the data gives, that the reading `rt` copies, and that no member the
schema writes holds at the place. -/
def Decls.templateUses (ds : Decls) (S : Val) (rt : Reads) (j : Data) : List (Use × List Seg) :=
  j.term.positions.flatMap fun q =>
    if S.holdsPlace q then [] else
      ((ds.writtenRaw S true (ds.landBudget S q) [(S, [], q)]).flatMap (·.usesAt (fun _ _ => false) rt q)).filter
        fun u => !((ds.writtenRaw S false (ds.landBudget S q) [(S, [], q)]).flatMap
          (·.usesAt (fun _ _ => false) rt q)).contains u

/-- A document with each relative path it writes made absolute where it
stands: the schema from the top (`Val.placedT`), each body at its
name's own place (`Seg.own`), as both ports place a body, and in either, each use of a name whose uses read as
copies (`Decls.copyNames`) read as the copy of the body placed where the
use stands, a recursive name's where the data or the document reaches
the use (`Decls.reachesAt`), and each path reference to a place whose terms read their
own place (`Decls.copyTargets`) as the copy of what the document writes
there, each met with what the data `oj` writes at the place it names
where it's given (`Decls.copies`, ruling 26). A use in a template is
written out first (`Val.inlined`, `Decls.tmplCopy`, ruling 106), in a
document that writes a relative path, so that each instance reads the
copy where it stands. Each place a spread
that is a relative path names where the schema writes it (`Val.bares`)
is declared too, under a name no term refers to (`bareName`), since
both ports read such a spread there as well as at each member, so that
one naming nothing is an `error` with no member to read it at. -/
def Decls.placed (ds : Decls) (S : Val) (oj : Option Data := none) : Decls × Val :=
  let rn := ds.relNames S
  let rt := ds.copyTargets S (ds.copyNames S)
  let cp : List Seg → String → Bool := fun p n => rn.contains n && (!ds.recursiveB n || ds.reachesAt S oj p)
  let dl : List Seg → Option Val := fun p => oj.bind fun j => dataLit j (ds.writtenAt S p)
  let own (n : String) : List Seg := [.own n]
  let sub := ds.tmplSub S (fun n => rn.contains n && !ds.recursiveB n) rt dl (ds.length + S.size + ds.bodiesSize + 1)
  let T := if ds.writesRel S then S.inlined sub false false [] else S
  let dt : Decls := if ds.writesRel S then ds.map (fun d => (d.1, d.2.inlined sub false false (own d.1))) else ds
  let rd := ds.reads S oj (ds.copyNames S)
  let tu := (oj.map (ds.templateUses S rd)).getD []
  (dt.map (fun d => (d.1, (d.2.atUses cp rd dl (own d.1)).placedBody (own d.1))) ++
      dt.copies T cp rd dl (ds.unsealed S) (ds.length + S.size + ds.bodiesSize + (oj.map fun j => j.term.size).getD 0 + 1)
        (T.usesAt cp rd [] ++ (dt.flatMap fun d => d.2.usesAt cp rd (own d.1)) ++ tu) ++
      (tu.filterMap fun u => match u.1 with
        | .place p => (dl p).map fun w => (useName u.1.key u.2, w)
        | .name _ => none) ++
      ((S.bares []).map (·.2) ++ (oj.map fun j => dt.copyBares T cp rd j
        (ds.length + S.size + ds.bodiesSize + j.term.size + 1)
        (T.usesAt cp rd [] ++ (dt.flatMap fun d => d.2.usesAt cp rd (own d.1)) ++ tu)).getD []).map
          fun p => (bareName ++ pathName p, .path p),
    (T.atUses cp rd dl []).placedT [])

/-- A document's declarations with the relation kind declared under its
name, which a `relate` reads as (`relKind`). -/
def Decls.withRel (ds : Decls) : Decls := ds ++ [(relName, relKind)]

/-- A document with its links read, `r` reading a document to its roots,
the links and their targets read there: the relation kind declared
(`Decls.withRel`), its relative paths placed (`Decls.placed`), the
sources its moves read hidden (`Decls.withMoves`), and its links'
templates met into their targets (`Decls.withRefers`). -/
def Decls.linked (ds : Decls) (S : Val) (r : Decls → Val → List Val := Decls.rootsS)
    (oj : Option Data := none) : Decls × Val :=
  ((ds.withRel.placed S oj).1,
    (ds.withRel.placed S oj).1.withRefers r ((ds.withRel.placed S oj).1.withMoves r (ds.withRel.placed S oj).2))

/-- Whether a term is a map or a list with a spread. -/
def Val.hasSpread : Val → Bool
  | .map _ (some _) _ => true
  | .list _ (some _) _ => true
  | _ => false

/-- Whether a document writes a selection, in its schema or in a
declaration. -/
def Decls.selects (ds : Decls) (S : Val) : Bool := S.holds isSelect || ds.any (·.2.holds isSelect)

/-- Whether a document holds a template a result not taken leaves
unread: a relative path kept as written, as only a template keeps one
(`Val.untaken`), or a spread, whose template `Decls.armsRead` reads at
the members of the result taken; the relation kind's own spreads aside,
which hold no path. -/
def Decls.holdsTemplate (ds : Decls) (S : Val) : Bool :=
  S.holdsUp || S.holds Val.hasSpread ||
    ds.any fun d => d.1 != relName && (d.2.holdsUp || d.2.holds Val.hasSpread)

/-- The tree a document's spreads are read at, `r` reading a document to
its roots: the last root of the document with its links read, each
template that reads its member's place blanked (`Val.opened`), so that
the tree holds the members the templates and the links write and none
of the places the templates read; `any` where no spread reads its
member's place. -/
def Decls.spreadRoot (ds : Decls) (S : Val) (rl r : Decls → Val → List Val) (oj : Option Data := none) :
    Val :=
  if (ds.linked S rl oj).2.perMembers || (ds.linked S rl oj).1.any (·.2.perMembers) then
    (r ((ds.linked S rl oj).1.map fun d => (d.1, d.2.opened)) (ds.linked S rl oj).2.opened).getLast?.getD .any
  else .any

/-- The declarations a document's selections are read under to see
which result each takes (`Decls.taken`), `L` the document with its
links read (`Decls.linked`) and `rl` reading a document to the roots
its links are read in: those of `L`, each template that reads its
member's place blanked (`Val.opened`), with its paths declared as names
from those roots, as the next round of the paths would read them
(`Decls.rounds`); none where the document writes no selection
(`Decls.selects`) or `L` holds no template a result could leave unread
(`Decls.holdsTemplate`). The links' roots are the tree the data reads
in only where no name refers to itself with nothing between
(`Decls.linkReader`), so such a name is never unfolded beside data
here. -/
def Decls.takers (ds : Decls) (S : Val) (rl : Decls → Val → List Val) (L : Decls × Val) : Option Decls :=
  if ds.selects S && L.1.holdsTemplate L.2 then
    some (Decls.withPathsFrom (L.1.map fun d => (d.1, d.2.opened)) L.2.opened
      (rl (L.1.map fun d => (d.1, d.2.opened)) L.2.opened)).1.callsMade
  else none

/-- A document with each result its selections don't take read as one
not taken (`Val.readTaken`), in the schema and in each body, under the
declarations `W` (`Decls.takers`). -/
def Decls.readTaken (ds : Decls) (S : Val) (W : Decls) : Decls × Val :=
  (ds.map fun d => (d.1, d.2.readTaken W), S.readTaken W)

/-! ## A path in a disjunction's arm reads where the arm holds

Both ports read a path written in an arm of a disjunction in the
document where the disjunction holds that arm, once it's the one arm
left, and drop an arm whose path names nothing there, where a path from
outside into an arm names nothing. The definition reads each arm so: in
the document with the arm in the disjunction's place, its templates at
the members it holds there, and its paths as names of the arm's own,
declared from that document's roots. -/

mutual
/-- The term with each name a path is read as (`pathName`, which begins
with `$`) read under a name of the arm's own: `$`, `pre`, and the
path's name, which no document can write. -/
def Val.armed (pre : String) : Val → Val
  | .alias n => if pathNamed n then .alias ("$" ++ pre ++ n) else .alias n
  | .len c => .len (c.armed pre)
  | .map fs spread closed => .map (amFields pre fs) (amSpread pre spread) closed
  | .list items spread closed => .list (amItems pre items) (amSpread pre spread) closed
  | .or arms => .or (amArms pre arms)
  | .pref r x => .pref r (x.armed pre)
  | .meet a b => .meet (a.armed pre) (b.armed pre)
  | .nof n cs => .nof (n.armed pre) (amItems pre cs)
  | .must c m => .must (c.armed pre) m
  | .when c t e => .when (c.armed pre) (t.armed pre) (amSpread pre e)
  | .contains c n => .contains (c.armed pre) (n.armed pre)
  | .rest t cs => .rest (t.armed pre) (amCovers pre cs)
  | .select s arms d => .select (s.armed pre) (amPairs pre arms) (amSpread pre d)
  | .filter s c => .filter (s.armed pre) (c.armed pre)
  | .call f args => .call f (amItems pre args)
  | .ride rd v r => .ride rd (v.armed pre) r
  | .link v lt => .link (v.armed pre) lt
  | v => v

def amPairs (pre : String) : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p.armed pre, r.armed pre) :: amPairs pre ps

def amCovers (pre : String) : List Cover → List Cover
  | [] => []
  | (c, k, m) :: cs => (amSpread pre c, amSpread pre k, amSpread pre m) :: amCovers pre cs

def amFields (pre : String) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.armed pre) :: amFields pre fs

def amItems (pre : String) : List Val → List Val
  | [] => []
  | v :: vs => v.armed pre :: amItems pre vs

def amSpread (pre : String) : Option Val → Option Val
  | none => none
  | some s => some (s.armed pre)

def amArms (pre : String) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.armed pre) :: amArms pre as
end

mutual
/-- Each disjunction and each lone preference the term `v`, standing at
`pos`, holds through maps by key, lists by index, meets, riders, links
and a selection's results, which stand where it does: its address in
the term, the steps that reach it (`Val.replaceAt`), where it stands,
and the disjunction or the preference; and each one an arm or a
preferred value holds, before the node that holds it, so that an inner
node is read before the arm it stands in. A result's disjunctions are
read as a member's are (ruling 125); a lone preference there is no node,
`prefs` false, so its path still has to name something, as ruling 107
holds a path in a result, and one in an arm is read with the arm. -/
def Val.orNodes (pos : List Seg) (addr : List ℕ) (prefs : Bool) : Val → List (List ℕ × List Seg × Val)
  | .or arms => onArms pos addr prefs 0 arms ++ [(addr, pos, .or arms)]
  | .pref r x => x.orNodes pos (addr ++ [0]) prefs ++ (if prefs then [(addr, pos, .pref r x)] else [])
  | .map fs _ _ => onFields pos addr prefs 0 fs
  | .list items _ _ => onItems pos addr prefs 0 items
  | .meet a b => a.orNodes pos (addr ++ [0]) prefs ++ b.orNodes pos (addr ++ [1]) prefs
  | .ride _ v _ => v.orNodes pos (addr ++ [0]) prefs
  | .link v _ => v.orNodes pos (addr ++ [0]) prefs
  | .select _ arms d => onResults pos addr 0 arms ++ onDefault pos (addr ++ [arms.length]) d
  | _ => []

def onFields (pos : List Seg) (addr : List ℕ) (prefs : Bool) : ℕ → List (String × Bool × Val) →
    List (List ℕ × List Seg × Val)
  | _, [] => []
  | j, (k, _, v) :: fs => v.orNodes (pos ++ [.key k]) (addr ++ [j]) prefs ++ onFields pos addr prefs (j + 1) fs

def onItems (pos : List Seg) (addr : List ℕ) (prefs : Bool) : ℕ → List Val → List (List ℕ × List Seg × Val)
  | _, [] => []
  | j, v :: vs => v.orNodes (pos ++ [.idx j]) (addr ++ [j]) prefs ++ onItems pos addr prefs (j + 1) vs

def onArms (pos : List Seg) (addr : List ℕ) (prefs : Bool) : ℕ → List (ℕ × Val) → List (List ℕ × List Seg × Val)
  | _, [] => []
  | j, (_, a) :: as => a.orNodes pos (addr ++ [j]) prefs ++ onArms pos addr prefs (j + 1) as

def onResults (pos : List Seg) (addr : List ℕ) : ℕ → List (Val × Val) → List (List ℕ × List Seg × Val)
  | _, [] => []
  | j, (_, r) :: ps => r.orNodes pos (addr ++ [j]) false ++ onResults pos addr (j + 1) ps

def onDefault (pos : List Seg) (addr : List ℕ) : Option Val → List (List ℕ × List Seg × Val)
  | none => []
  | some e => e.orNodes pos addr false
end

/-- The arms a disjunction's paths read in, and a lone preference's
one, the value it prefers. -/
def Val.nodeArms : Val → List (ℕ × Val)
  | .or arms => arms
  | .pref r x => [(r, x)]
  | _ => []

/-- The term with the term at the address `a` (`Val.orNodes`) replaced
by `x`: a map's member and a list's element by their place, a meet's
side by `0` or `1`, a rider's value, a disjunction's arm by its place,
a preference's value, and a selection's result by its place, its
default past the last. -/
def Val.replaceAt : List ℕ → Val → Val → Val
  | [], _, x => x
  | j :: a, .map fs s c, x =>
    match fs[j]? with
    | some (k, o, v) => .map (fs.set j (k, o, Val.replaceAt a v x)) s c
    | none => .map fs s c
  | j :: a, .list items s c, x =>
    match items[j]? with
    | some v => .list (items.set j (Val.replaceAt a v x)) s c
    | none => .list items s c
  | 0 :: a, .meet l r, x => .meet (Val.replaceAt a l x) r
  | _ :: a, .meet l r, x => .meet l (Val.replaceAt a r x)
  | _ :: a, .ride k v r, x => .ride k (Val.replaceAt a v x) r
  | _ :: a, .link v t, x => .link (Val.replaceAt a v x) t
  | j :: a, .or arms, x =>
    match arms[j]? with
    | some (rk, b) => .or (arms.set j (rk, Val.replaceAt a b x))
    | none => .or arms
  | _ :: a, .pref r v, x => .pref r (Val.replaceAt a v x)
  | j :: a, .select s arms d, x =>
    match arms[j]? with
    | some (p, b) => .select s (arms.set j (p, Val.replaceAt a b x)) d
    | none => .select s arms (d.map fun e => Val.replaceAt a e x)
  | _ :: _, v, _ => v
termination_by structural a _ _ => a

/-- Whether the address `a` reaches its term in `v` through meets alone,
so that the term stands at the place the meet does. -/
def Val.meetsOnly : List ℕ → Val → Bool
  | [], _ => true
  | 0 :: a, .meet l _ => Val.meetsOnly a l
  | _ :: a, .meet _ r => Val.meetsOnly a r
  | _ :: _, _ => false
termination_by structural a _ => a

/-- A conjunct met beside a term at the term's own place, each lone
preference in it read as its value (`Val.chooseAt`). -/
def Val.prefsOpened : Val → Val
  | .pref _ v => v
  | .meet a b => .meet a.prefsOpened b.prefsOpened
  | v => v

/-- The term with `x` at the address `a`, each disjunction on the way
read as the arm the address passes through and each preference as its
value: the document where those arms hold. A lone preference met beside
the term at the term's own place reads as its value too, so that a path
in one preference's arm reads what another preference met there
prefers, the two read as one disjunction (ruling 53). A selection on
the way stays, so that it takes the result it takes: an arm in a result
it doesn't take reads the tree where the selection stands, as a path
there does (ruling 107). -/
def Val.chooseAt : List ℕ → Val → Val → Val
  | [], _, x => x
  | j :: a, .map fs s c, x =>
    match fs[j]? with
    | some (k, o, v) => .map (fs.set j (k, o, Val.chooseAt a v x)) s c
    | none => .map fs s c
  | j :: a, .list items s c, x =>
    match items[j]? with
    | some v => .list (items.set j (Val.chooseAt a v x)) s c
    | none => .list items s c
  | 0 :: a, .meet l r, x =>
    .meet (Val.chooseAt a l x) (if Val.meetsOnly a l then r.prefsOpened else r)
  | _ :: a, .meet l r, x =>
    .meet (if Val.meetsOnly a r then l.prefsOpened else l) (Val.chooseAt a r x)
  | _ :: a, .ride k v r, x => .ride k (Val.chooseAt a v x) r
  | _ :: a, .link v t, x => .link (Val.chooseAt a v x) t
  | j :: a, .or arms, x =>
    match arms[j]? with
    | some (_, b) => Val.chooseAt a b x
    | none => .or arms
  | _ :: a, .pref _ v, x => Val.chooseAt a v x
  | j :: a, .select s arms d, x =>
    match arms[j]? with
    | some (p, b) => .select s (arms.set j (p, Val.chooseAt a b x)) d
    | none => .select s arms (d.map fun e => Val.chooseAt a e x)
  | _ :: _, v, _ => v
termination_by structural a _ _ => a

/-- The term at the address `a` (`Val.orNodes`), if the term holds one. -/
def Val.termAt : List ℕ → Val → Option Val
  | [], v => some v
  | j :: a, .map fs _ _ => (fs[j]?).bind fun f => Val.termAt a f.2.2
  | j :: a, .list items _ _ => (items[j]?).bind (Val.termAt a)
  | 0 :: a, .meet l _ => Val.termAt a l
  | _ :: a, .meet _ r => Val.termAt a r
  | _ :: a, .ride _ v _ => Val.termAt a v
  | _ :: a, .link v _ => Val.termAt a v
  | j :: a, .or arms => (arms[j]?).bind fun p => Val.termAt a p.2
  | _ :: a, .pref _ v => Val.termAt a v
  | j :: a, .select _ arms d =>
    match arms[j]? with
    | some (_, b) => Val.termAt a b
    | none => d.bind (Val.termAt a)
  | _ :: _, _ => none
termination_by structural a _ => a

mutual
/-- The term with each use of a name `f` picks, through maps by key,
lists by index, meets, riders and links, read as `g` reads the name. -/
def Val.unfoldAt (f : String → Bool) (g : String → Val) : Val → Val
  | .alias n => if f n then g n else .alias n
  | .map fs spread closed => .map (ufFields f g fs) spread closed
  | .list items spread closed => .list (ufItems f g items) spread closed
  | .meet a b => .meet (a.unfoldAt f g) (b.unfoldAt f g)
  | .ride k v r => .ride k (v.unfoldAt f g) r
  | .link v lt => .link (v.unfoldAt f g) lt
  | v => v

def ufFields (f : String → Bool) (g : String → Val) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.unfoldAt f g) :: ufFields f g fs

def ufItems (f : String → Bool) (g : String → Val) : List Val → List Val
  | [] => []
  | v :: vs => v.unfoldAt f g :: ufItems f g vs
end

/-- A parent type marked `Val.parentOf` where it reads the parent type of
a name, so that a second lift takes the preference as the value it
prefers (`Val.unparented`). -/
def markLift (v : Val) : Val := if v.lifts then v.parentOf else v

/-- The name of the arm `i` of the disjunction named `tag`, which heads
the names its paths are read under (`Val.armed`). -/
def armPre (tag : String) (i : ℕ) : String := "|" ++ tag ++ "|" ++ toString i ++ "|"

/-- A disjunction with each arm a path must read `nil` where it names
nothing, as `ok` tells. -/
def iaArms (ok : List Seg → Bool) : Val → Val
  | .or arms => .or (arms.map fun a => if (a.2.forgive.paths.filter placePath).all ok then a else (a.1, .nil))
  | v => v

mutual
/-- The term with each arm of a disjunction inside it, below a member or
an element, `nil` where a path the arm must read names nothing, as `ok`
tells: a disjunction a name's body holds drops its own arm and not the
arm around it. -/
def Val.inArms (ok : List Seg → Bool) : Val → Val
  | .map fs spread closed => .map (iaFields ok fs) spread closed
  | .list items spread closed => .list (iaItems ok items) spread closed
  | .meet a b => .meet (a.inArms ok) (b.inArms ok)
  | .ride k v r => .ride k (v.inArms ok) r
  | v => v

def iaFields (ok : List Seg → Bool) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, iaArms ok (v.inArms ok)) :: iaFields ok fs

def iaItems (ok : List Seg → Bool) : List Val → List Val
  | [] => []
  | v :: vs => iaArms ok (v.inArms ok) :: iaItems ok vs
end

/-- Whether an arm holds something its place reads: a path, a template
that reads its member's place, or a name, whose body may hold one. -/
def Val.armReads (a : Val) : Bool := !a.paths.isEmpty || a.perMembers || !a.refs.isEmpty

/-! ### A default alone

The parent arm of a lone preference lifts what the preference holds as
the preference alone holds it (ruling 167 of the language plan, decision
160 of the design note's §7): in `x: *{a: number, b: .a} & {a: 5}` the
`.a` of the default is `number`, not 5. So the arm reads its own paths in
the document less the terms beside the preference (`Val.aloneAt`), and in
the whole document only where that names nothing, since a member the
default lacks is one the schema's other terms supply. -/

/-- What stays of a term met beside a lone preference: each value another
lone preference there prefers, since preferences met at one place read as
one default (ruling 53), those the values `kp` name among them, and
nothing else. -/
def Val.prefsLeft (kp : List Val) : Val → Val
  | .pref _ v => v
  | .meet a b => .meet (a.prefsLeft kp) (b.prefsLeft kp)
  | v => if kp.any (Val.beq v) then v else .any

/-- The values the lone preferences among a meet's conjuncts prefer. -/
def Val.preferred : Val → List Val
  | .pref _ v => [v]
  | .meet a b => a.preferred ++ b.preferred
  | _ => []

mutual
/-- The term `v` with what it holds at the steps `p`, a place beside a
lone preference, left out but for the values other preferences prefer
(`Val.prefsLeft`). -/
def Val.lessAt (kp : List Val) : Val → List Seg → Val
  | v, [] => v.prefsLeft kp
  | .map fs s c, .key k :: p => .map (lessFields kp fs k p) s c
  | .list items s c, .idx i :: p => .list (lessItems kp items i p) s c
  | .meet a b, p => .meet (a.lessAt kp p) (b.lessAt kp p)
  | .ride k v r, p => .ride k (v.lessAt kp p) r
  | .link v t, p => .link (v.lessAt kp p) t
  | v, _ => v

def lessFields (kp : List Val) : List (String × Bool × Val) → String → List Seg → List (String × Bool × Val)
  | [], _, _ => []
  | (k', o, v) :: fs, k, p => (k', o, if k' = k then v.lessAt kp p else v) :: lessFields kp fs k p

def lessItems (kp : List Val) : List Val → ℕ → List Seg → List Val
  | [], _, _ => []
  | v :: vs, 0, p => v.lessAt kp p :: vs
  | v :: vs, i + 1, p => v :: lessItems kp vs i p
end

/-- The steps from a term to the place the address `a` reaches in it
(`Val.orNodes`): a map's key and a list's index, and nothing for a side
of a meet, an arm or a rider, which stand where the term does. -/
def Val.stepsAt : List ℕ → Val → List Seg
  | j :: a, .map fs _ _ => ((fs[j]?).map fun f => .key f.1 :: Val.stepsAt a f.2.2).getD []
  | j :: a, .list items _ _ => ((items[j]?).map fun v => .idx j :: Val.stepsAt a v).getD []
  | 0 :: a, .meet l _ => Val.stepsAt a l
  | _ :: a, .meet _ r => Val.stepsAt a r
  | _ :: a, .ride _ v _ => Val.stepsAt a v
  | _ :: a, .link v _ => Val.stepsAt a v
  | j :: a, .or arms => ((arms[j]?).map fun p => Val.stepsAt a p.2).getD []
  | _ :: a, .pref _ v => Val.stepsAt a v
  | j :: a, .select _ arms d => (((arms[j]?).map (·.2)).or d).elim [] (Val.stepsAt a)
  | _, _ => []
termination_by structural a _ => a

/-- The term with `x` at the address `a`, as `Val.chooseAt` puts it there,
and nothing met beside it: each meet on the way keeps the side the
address takes, and leaves out what the other holds at the same place
(`Val.lessAt`), and each map or list on the way loses its spread. Where
the way passes an arm of a disjunction, the values its arms' preferences
prefer stay, since an arm two preferences make holds the value of one
beside the parent type of the other (`Val.meetOrs`). -/
def Val.aloneAt : List ℕ → List Val → Val → Val → Val
  | [], _, _, x => x
  | j :: a, kp, .map fs s c, x =>
    match fs[j]? with
    | some (k, o, v) => .map (fs.set j (k, o, Val.aloneAt a kp v x)) none c
    | none => .map fs s c
  | j :: a, kp, .list items s c, x =>
    match items[j]? with
    | some v => .list (items.set j (Val.aloneAt a kp v x)) none c
    | none => .list items s c
  | 0 :: a, kp, .meet l r, x => .meet (Val.aloneAt a kp l x) (r.lessAt kp (Val.stepsAt a l))
  | _ :: a, kp, .meet l r, x => .meet (l.lessAt kp (Val.stepsAt a r)) (Val.aloneAt a kp r x)
  | _ :: a, kp, .ride k v r, x => .ride k (Val.aloneAt a kp v x) r
  | _ :: a, kp, .link v t, x => .link (Val.aloneAt a kp v x) t
  | j :: a, kp, .or arms, x =>
    match arms[j]? with
    | some (_, b) => Val.aloneAt a (kp ++ arms.flatMap (·.2.preferred)) b x
    | none => .or arms
  | _ :: a, kp, .pref _ v, x => Val.aloneAt a kp v x
  | j :: a, kp, .select s arms d, x =>
    match arms[j]? with
    | some (p, b) => .select s (arms.set j (p, Val.aloneAt a kp b x)) d
    | none => .select s arms (d.map fun e => Val.aloneAt a kp e x)
  | _ :: _, _, v, _ => v
termination_by structural a _ _ _ => a

/-- The declarations of the paths `ps` a lone preference at `pos` reads
(`Decls.ofPaths`), as its parent arm lifts them: a path into the
preference's own place read in the roots `held`, which hold the
preference alone, where it names something there, and in `roots`, the
whole document's, where it doesn't, as every other path is. -/
def Decls.ofPathsHeld (ds : Decls) (held : List Val) (pos : List Seg) (roots : List Val) (ps : List (List Seg))
    (us : List Val) : Decls :=
  let own (p : List Seg) : Bool := pos.isPrefixOf p && (ds.pathIn held p).isSome
  ds.ofPaths held (ps.filter own) [] us ++ ds.ofPaths roots (ps.filter fun p => !own p) [] us

/-- The arm `a` of a disjunction standing at `pos`, read where it holds,
`doc` the document with a term in the disjunction's place and `root` the
tree that document with the arm there holds where the disjunction
stands: each name it uses read as its bodies (`expandF`), since a copy
is read where its use stands, its selections' results and its templates
read at the members `root` holds (`Decls.armsRead`,
`Decls.membersRead`), under the declarations `L1` as written; and its
paths read as names of its own, under `pre` (`Val.armed`), declared
from the roots `r` reads the document with the arm read so in the
disjunction's place, with each path the declared terms read in turn, so
that a chain of paths reads within the arm; `nil` where a path that must
name something names nothing there, or where a path names a dead term,
since the arm is dead there with the data met in. `alone`, the document
less the terms beside the preference with a term in its place, reads it
as a lone preference's parent arm (`Decls.nodeChosen`): the parent type
of the arm with each path read as the term it names (`expand`), so that
`Decls.lift` lifts what the arm reads as, a preference inside it as the
value it prefers (`Val.unparented`), a path into the preference's own
place read there first (`Decls.ofPathsHeld`). -/
def Decls.armChosen (L1 : Decls) (W : Option Decls) (r : Decls → Val → List Val) (doc : Val → Decls × Val)
    (pre : String) (pos : List Seg) (root a : Val) (alone : Option (Val → Decls × Val)) : Val × Decls :=
  let a₁ := L1.membersRead (L1.armsRead W root pos [] (expandF L1 (a.size + L1.bodiesSize + 1) a)) root pos
  let a₀ := if alone.isSome then (expandF L1 (a₁.size + L1.bodiesSize + 1) a₁).neutral else a₁
  let a' := a₀.inArms fun p => ((doc a₀).1.pathIn (r (doc a₀).1 (doc a₀).2) p).isSome
  let roots := r (doc a').1 (doc a').2
  let ps := (List.range ((doc a').1.docPaths (doc a').2).length).foldl
    (fun acc _ => (acc ++ acc.flatMap fun p =>
      ((doc a').1.pathIn roots p).toList.flatMap fun w => w.paths.filter placePath).eraseDups)
    (a'.paths.filter placePath).eraseDups
  if ((a'.forgive.paths.filter placePath).all fun p => ((doc a').1.pathIn roots p).isSome) &&
      !(((doc a').1.ofPaths roots ps [] [a']).any fun d => d.2.dead) then
    match alone with
    | some own =>
      let held := (doc a').1.ofPathsHeld (r (own a').1 (own a').2) pos roots ps [a']
      (markLift ((Decls.lift ((doc a').1.map (fun d => (d.1, d.2.named)) ++ held)
          (expand held (Decls.awaiting (held, a'.named)).2).unparented).armed pre),
        held.map fun d => ("$" ++ pre ++ d.1, d.2.armed pre))
    | none =>
      ((Decls.awaiting ((doc a').1.ofPaths roots ps [] [a'], a'.named)).2.armed pre,
        ((doc a').1.ofPaths roots ps [] [a']).map fun d => ("$" ++ pre ++ d.1, d.2.armed pre))
  else (.nil, [])

/-- The arms `as` of the disjunction at the node `n`, from the arm `i`
on, each read where it holds (`Decls.armChosen`) under a name of its
own, `tag` and its place among the arms (`armPre`), `doc` the document
with a term at an address and `root` the tree that document with an arm
in the disjunction's place holds there, with the declarations the arms'
paths make. -/
def Decls.armsAt (L1 : Decls) (W : Option Decls) (r : Decls → Val → List Val)
    (doc : List ℕ → Val → Decls × Val) (tag : String)
    (n : List ℕ × List Seg × Val) (root : List ℕ × List Seg × Val → Val → Val) :
    ℕ → List (ℕ × Val) → List (ℕ × Val) × Decls
  | _, [] => ([], [])
  | i, (rk, a) :: as =>
    ((rk, (L1.armChosen W r (doc n.1) (armPre tag i) n.2.1 (root n a) a none).1) ::
        (L1.armsAt W r doc tag n root (i + 1) as).1,
      (L1.armChosen W r (doc n.1) (armPre tag i) n.2.1 (root n a) a none).2 ++
        (L1.armsAt W r doc tag n root (i + 1) as).2)

/-- The term the node `n` reads as with each arm read where it holds
(`Decls.armChosen`), and the declarations the arms' paths make: a
disjunction's arms each under a name of its own (`Decls.armsAt`), and a
lone preference `*x` as `x | super(x)`, `x` read so and its parent arm
the parent type of what `x` reads as on its own, `xS`, which is `x` with
each node inside it read before any data, its paths read where it
stands in the schema's own tree (`Decls.rootsS`), and the arm lifted
with each path read as the term it names (decision 40), a path into the
preference's own place as the preference alone holds it, in the document
`alone` (decision 160). -/
def Decls.nodeChosen (L1 : Decls) (W : Option Decls) (r : Decls → Val → List Val)
    (doc alone : List ℕ → Val → Decls × Val)
    (tag : String) (n : List ℕ × List Seg × Val) (root : List ℕ × List Seg × Val → Val → Val) (xS : Val) :
    Val × Decls :=
  match n.2.2 with
  | .pref rk x =>
    (.or [(rk, (L1.armChosen W r (doc n.1) (armPre tag 0) n.2.1 (root n x) x none).1),
        (0, (L1.armChosen W Decls.rootsS (doc n.1) (armPre tag 1) n.2.1 (root n xS) xS (some (alone n.1))).1)],
      (L1.armChosen W r (doc n.1) (armPre tag 0) n.2.1 (root n x) x none).2 ++
        (L1.armChosen W Decls.rootsS (doc n.1) (armPre tag 1) n.2.1 (root n xS) xS (some (alone n.1))).2)
  | v => ((.or (L1.armsAt W r doc tag n root 0 v.nodeArms).1), (L1.armsAt W r doc tag n root 0 v.nodeArms).2)

/-- As `Decls.nodeChosen`, but a lone preference stays one, its value
read where it holds: what a preference around it lifts, which lifts the
value the inner one prefers once. -/
def Decls.nodeHeld (L1 : Decls) (W : Option Decls) (r : Decls → Val → List Val)
    (doc alone : List ℕ → Val → Decls × Val)
    (tag : String) (n : List ℕ × List Seg × Val) (root : List ℕ × List Seg × Val → Val → Val) (xS : Val) :
    Val × Decls :=
  match n.2.2 with
  | .pref rk x =>
    (.pref rk (L1.armChosen W r (doc n.1) (armPre tag 0) n.2.1 (root n x) x none).1,
      (L1.armChosen W r (doc n.1) (armPre tag 0) n.2.1 (root n x) x none).2)
  | _ => L1.nodeChosen W r doc alone tag n root xS

/-- The node `n` as the term `Q` holds it now, the nodes inside it read
already. -/
def nodeIn (Q : Val) (n : List ℕ × List Seg × Val) : List ℕ × List Seg × Val :=
  (n.1, n.2.1, (Q.termAt n.1).getD n.2.2)

/-- The value a lone preference's parent arm lifts (`Decls.nodeChosen`):
what the preference prefers, as the term `QS` holds it. -/
def prefValue (QS : Val) (n : List ℕ × List Seg × Val) : Val :=
  match (nodeIn QS n).2.2 with
  | .pref _ v => v
  | v => v

/-- Whether the node `n` stands inside a lone preference among the nodes
`ns`, read after it. -/
def underPref (ns : List (List ℕ × List Seg × Val)) (n : List ℕ × List Seg × Val) : Bool :=
  ns.any fun m => match m.2.2 with
    | .pref _ _ => m.1.isPrefixOf n.1
    | _ => false

/-- The term `Q` with each arm of each disjunction and lone preference at
the nodes `ns`, from the node `k` on, read where the arm holds
(`Decls.nodeChosen`), each node as `Q` holds it when its turn comes
(`nodeIn`), so that an arm holding a node read before it holds that
node's reading, with each name the reading declares read as its term
(`expand`), the node `k` named by `tag k`, and the declarations the
arms' paths make. `QS` is the term with each node inside a lone
preference read so before any data (`Decls.rootsS`), which the
preference's parent arm lifts. -/
def Decls.armsChosen (L1 : Decls) (W : Option Decls) (r : Decls → Val → List Val)
    (doc alone : List ℕ → Val → Decls × Val)
    (tag : ℕ → String) (root : List ℕ × List Seg × Val → Val → Val) :
    ℕ → List (List ℕ × List Seg × Val) → Val → Val → Val × Decls
  | _, [], Q, _ => (Q, [])
  | k, n :: ns, Q, QS =>
    let c := L1.nodeChosen W r doc alone (tag k) (nodeIn Q n) root (prefValue QS n)
    let s := if underPref ns n then L1.nodeHeld W Decls.rootsS doc alone (tag k) (nodeIn QS n) root (prefValue QS n)
      else c
    ((L1.armsChosen W r doc alone tag root (k + 1) ns (Q.replaceAt n.1 (expand c.2 c.1))
        (QS.replaceAt n.1 (expand s.2 s.1))).1,
      c.2 ++ (L1.armsChosen W r doc alone tag root (k + 1) ns (Q.replaceAt n.1 (expand c.2 c.1))
        (QS.replaceAt n.1 (expand s.2 s.1))).2)

/-- The disjunctions and lone preferences of a term whose arms read
something (`Val.armReads`), where `Val.orNodes` finds them from `pos`. -/
def Val.armNodes (v : Val) (pos : List Seg) : List (List ℕ × List Seg × Val) :=
  (v.orNodes pos [] true).filter fun n => n.2.2.nodeArms.any (·.2.armReads)

/-! ### Disjunctions met at one place -/

/-- The disjunctions among a meet's conjuncts, at any depth of the meet,
each as its arms, and the conjuncts that are no disjunction. -/
def Val.splitOrs : Val → List (List (ℕ × Val)) × List Val
  | .meet a b => (a.splitOrs.1 ++ b.splitOrs.1, a.splitOrs.2 ++ b.splitOrs.2)
  | .or arms => ([arms], [])
  | v => ([], [v])

/-! ### A member beside a disjunction

A path a member beside a disjunction writes into the disjunction's place
reads the arm that holds (ruling 166 of the language plan, decision 161 of
the design note's §7): in `x: ({k: 1} | {k: 2}) & {a: .k}` the `.k` is 1
in the first arm and 2 in the second, as it is where the member is an arm
itself. A member that is no arm is a disjunction of one, so the meet is
read as the disjunction of its meets with each arm (`Val.meetOrs`). Where
the two are written apart, one a template, another statement or beside a
name for the disjunction, they are brought together first
(`Val.landChoices`, `Val.gather`, `Val.nodesBeside`). -/

/-- Whether a term is a map or a list that reads its place: a path in a
member of it, or a template that reads its member's place. -/
def Val.readsIn : Val → Bool
  | .map fs s c => !(Val.map fs s c).paths.isEmpty || (Val.map fs s c).perMembers
  | .list items s c => !(Val.list items s c).paths.isEmpty || (Val.list items s c).perMembers
  | _ => false

/-- Whether a term reads its place itself, in a map or a list among its
conjuncts, its arms', or what a rider or a preference holds. A path or a
call alone stands for what it reads, and `maybe($.gone)` leaves its
member out, so a disjunction a template would land there stays out. -/
def Val.readsPlace : Val → Bool
  | .or arms => arms.any fun p => p.2.conjuncts.any Val.readsIn
  | .pref _ x | .ride _ x _ | .link x _ => x.conjuncts.any Val.readsIn
  | v => v.conjuncts.any Val.readsIn

/-- Whether a term holds a disjunction or a lone preference
(`Val.orNodes`). -/
def Val.holdsChoice (v : Val) : Bool := !(v.orNodes [] [] true).isEmpty

/-- The templates of the maps and lists among a meet's conjuncts. -/
def Val.templates : Val → List Val
  | .meet a b => a.templates ++ b.templates
  | .map _ s _ => s.toList
  | .list _ s _ => s.toList
  | _ => []

/-- A member that reads its place met with each template among `ts` that
holds a disjunction, as `h` tells, and reads no place itself. -/
def Val.withTemplates (h : Val → Bool) (ts : List Val) (v : Val) : Val :=
  (ts.filter fun t => v.readsPlace && h t && !t.readsPlace).foldl .meet v

mutual
/-- A term with each member that reads its place met with the disjunction
a template lands on it (`Val.withTemplates`), a map's or a list's own or
one of `ts`, those met beside it: through maps by key, lists by index,
disjunctions' arms, preferred values, meets, riders and links. -/
def Val.landChoices (h : Val → Bool) (ts : List Val) : Val → Val
  | .meet a b => .meet (a.landChoices h (ts ++ b.templates)) (b.landChoices h (ts ++ a.templates))
  | .map fs s c => .map (choiceFields h (ts ++ s.toList) fs) s c
  | .list items s c => .list (choiceItems h (ts ++ s.toList) items) s c
  | .or arms => .or (choiceArms h arms)
  | .pref r v => .pref r (v.landChoices h [])
  | .ride k v r => .ride k (v.landChoices h ts) r
  | .link v t => .link (v.landChoices h []) t
  | v => v

def choiceFields (h : Val → Bool) (ts : List Val) : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, (v.landChoices h []).withTemplates h ts) :: choiceFields h ts fs

def choiceItems (h : Val → Bool) (ts : List Val) : List Val → List Val
  | [] => []
  | v :: vs => (v.landChoices h []).withTemplates h ts :: choiceItems h ts vs

def choiceArms (h : Val → Bool) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.landChoices h []) :: choiceArms h as
end

/-- What each map among a meet's conjuncts declares under the key `k`. -/
def Val.keyTerms (k : String) : Val → List Val
  | .meet a b => a.keyTerms k ++ b.keyTerms k
  | .map fs _ _ => (fs.filter fun f => f.1 == k).map (·.2.2)
  | _ => []

/-- The element each list among a meet's conjuncts declares at `i`. -/
def Val.idxTerms (i : ℕ) : Val → List Val
  | .meet a b => a.idxTerms i ++ b.idxTerms i
  | .list vs _ _ => (vs[i]?).toList
  | _ => []

/-- The meet with what each map among its conjuncts declares under the
key `k` read as `any`, the key still declared. -/
def Val.blankKey (k : String) : Val → Val
  | .meet a b => .meet (a.blankKey k) (b.blankKey k)
  | .map fs s c => .map (fs.map fun f => (f.1, f.2.1, if f.1 == k then .any else f.2.2)) s c
  | v => v

/-- The meet with the element each list among its conjuncts declares at
`i` read as `any`. -/
def Val.blankIdx (i : ℕ) : Val → Val
  | .meet a b => .meet (a.blankIdx i) (b.blankIdx i)
  | .list vs s c => .list (vs.set i .any) s c
  | v => v

/-- Whether one of two terms met at one place holds a disjunction, as `h`
tells, and the other reads its place. -/
def nodeBeside (h : Val → Bool) (a b : Val) : Bool := (b.readsPlace && h a) || (a.readsPlace && h b)

/-- Two terms met, as two: each member the first declares that the second
declares too, one of them holding a disjunction the other reads beside
(`nodeBeside`), met in the first and `any` in the second. `h` tells
whether a term holds a disjunction. -/
def Val.gather (h : Val → Bool) : Val → Val → Val × Val
  | .map fs s c, b =>
    let beside (f : String × Bool × Val) : List Val := (b.keyTerms f.1).filter (nodeBeside h f.2.2)
    (.map (fs.map fun f => (f.1, f.2.1, (beside f).foldl .meet f.2.2)) s c,
      (fs.filter fun f => !(beside f).isEmpty).foldl (fun b f => b.blankKey f.1) b)
  | .list vs s c, b =>
    let beside (p : Val × ℕ) : List Val := (b.idxTerms p.2).filter (nodeBeside h p.1)
    (.list (vs.zipIdx.map fun p => (beside p).foldl .meet p.1) s c,
      (vs.zipIdx.filter fun p => !(beside p).isEmpty).foldl (fun b p => b.blankIdx p.2) b)
  | .meet a a', b => (.meet (a.gather h (a'.gather h b).2).1 (a'.gather h b).1, (a.gather h (a'.gather h b).2).2)
  | a, b => (a, b)

/-- Whether a map or a list among a term's conjuncts holds a member `p`
answers for. -/
def Val.memberAny (p : Val → Bool) : Val → Bool
  | .meet a b => a.memberAny p || b.memberAny p
  | .map fs _ _ => fs.any (p ·.2.2)
  | .list vs _ _ => vs.any p
  | _ => false

/-- Whether `p` answers for one of the conjuncts of a term. -/
def Val.conjunctAny (p : Val → Bool) : Val → Bool
  | .meet a b => a.conjunctAny p || b.conjunctAny p
  | v => p v

/-- Whether two members of one place among a meet's conjuncts can be such a
pair: one reads its place and one holds a disjunction. -/
def Val.gathers (h : Val → Bool) (v : Val) : Bool := v.memberAny Val.readsPlace && v.memberAny h

/-- A term with each two members one place declares brought together where
one holds a disjunction the other reads beside (`Val.gather`), within
`n` levels, through maps by key, lists by index, disjunctions' arms,
preferred values, meets, riders and links. `off` marks a part of a meet
that holds no such two (`Val.gathers`). -/
def Val.gatheredF (h : Val → Bool) : ℕ → Bool → Val → Val
  | 0, _, v => v
  | n + 1, off, v =>
    match v with
    | .meet a b =>
      if !off && (Val.meet a b).gathers h then
        .meet ((a.gather h b).1.gatheredF h n false) ((a.gather h b).2.gatheredF h n false)
      else .meet (a.gatheredF h n true) (b.gatheredF h n true)
    | .map fs s c => .map (fs.map fun f => (f.1, f.2.1, f.2.2.gatheredF h n false)) s c
    | .list vs s c => .list (vs.map (·.gatheredF h n false)) s c
    | .or arms => .or (arms.map fun p => (p.1, p.2.gatheredF h n false))
    | .pref r x => .pref r (x.gatheredF h n false)
    | .ride k x r => .ride k (x.gatheredF h n off) r
    | .link x t => .link (x.gatheredF h n false) t
    | v => v

/-- Whether a term is a lone preference, a node of a meet beside its
disjunctions or another lone preference (`Val.meetOrs`). -/
def Val.isPrefB : Val → Bool
  | .pref _ _ => true
  | _ => false

/-- Whether a term is a node of a meet: a disjunction or a lone
preference. -/
def Val.isNodeB : Val → Bool
  | .or _ => true
  | v => v.isPrefB

/-- A meet of one disjunction and a template that reads its member's
place, as the disjunction of the meets of the two, so that the template
lands on the members of each arm; any other term as written. -/
def Val.templateArms (v : Val) : Val :=
  if v.conjunctAny Val.isNodeB then
    match v.splitOrs with
    | ([arms], others) =>
      if others.any Val.perMembers then .or (arms.map fun p => (p.1, others.foldl .meet p.2)) else v
    | _ => v
  else v

mutual
/-- The term with each name for a disjunction read as the term `nm` gives,
where a conjunct that reads its place stands beside it, as `beside`
tells, and each template that reads its member's place beside one met
with each arm (`Val.templateArms`): through maps by key, lists by index, disjunctions' arms, preferred
values, meets, riders and links. -/
def Val.nodesBeside (nm : String → Option Val) (beside : Bool) : Val → Val
  | .meet a b => Val.templateArms <|
    .meet (a.nodesBeside nm (beside || a.conjunctAny Val.readsPlace || b.conjunctAny Val.readsPlace))
      (b.nodesBeside nm (beside || a.conjunctAny Val.readsPlace || b.conjunctAny Val.readsPlace))
  | .alias n => if beside then (nm n).getD (.alias n) else .alias n
  | .map fs s c => .map (nbFields nm fs) s c
  | .list items s c => .list (nbItems nm items) s c
  | .or arms => .or (nbArms nm arms)
  | .pref r v => .pref r (v.nodesBeside nm false)
  | .ride k v r => .ride k (v.nodesBeside nm beside) r
  | .link v t => .link (v.nodesBeside nm false) t
  | v => v

def nbFields (nm : String → Option Val) :
    List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.nodesBeside nm false) :: nbFields nm fs

def nbItems (nm : String → Option Val) : List Val → List Val
  | [] => []
  | v :: vs => v.nodesBeside nm false :: nbItems nm vs

def nbArms (nm : String → Option Val) : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.nodesBeside nm false) :: nbArms nm as
end

/-- A lone preference as the arms of a node met beside disjunctions
(`Val.meetOrs`): its value at its rank, and its parent arm kept as the
preference one rank weaker, so that the reading lifts what the value
reads as (decision 40), which the meet reads as `x | super(x)`. The
default that parent arm holds again only repeats an arm the value's own
arm makes, so it is dead wherever the rank rule could pick it. -/
def Val.prefArms : Val → List (ℕ × Val)
  | .pref r x => [(r, x), (0, .pref (r + 1) x)]
  | v => [(0, v)]

/-- A lone preference as the arms of a node of a meet, beside a conjunct
that reads its place: as `Val.prefArms` gives them, but that the parent
arm of a value that reads nothing is its parent type, since nothing is
left for the reading to lift. -/
def Val.prefAlone : Val → List (ℕ × Val)
  | .pref r x => [(r, x), (0, if x.armReads then .pref (r + 1) x else x.super.parentOf)]
  | v => [(0, v)]

/-- A meet whose conjuncts hold two nodes or more, each a disjunction or a
lone preference, an arm of one of which reads its place
(`Val.armReads`), read as one disjunction of the meets of the nodes'
arms (`orMeet`), the disjunctions' first, a lone preference's as
`Val.prefArms` gives them, ranked as the meet ranks them (`meetNodes`),
each met with the other conjuncts, so that a path in an arm, or in a
preference's value, reads the arm the meet makes there, two lone
preferences with no disjunction beside them among them (ruling 53). A
conjunct that is no node and reads its place (`Val.readsPlace`) is a
disjunction of one, so a meet that holds one beside a node is read so
too, a lone preference's arms as `Val.prefAlone` gives them (ruling
166); any other term as written. -/
def Val.meetOrs (v : Val) : Val :=
  if v.conjunctAny Val.isNodeB then
    let prefs := v.splitOrs.2.filter Val.isPrefB
    let others := v.splitOrs.2.filter fun c => !c.isPrefB
    let reads := others.any Val.readsPlace
    match v.splitOrs.1 ++ prefs.map (if reads then Val.prefAlone else Val.prefArms) with
    | as :: more =>
      if reads || (!more.isEmpty && (v.splitOrs.1.any (·.any (·.2.armReads)) ||
          prefs.any (·.nodeArms.any (·.2.armReads)))) then
        .or ((more.foldl orMeet as).map fun p => (p.1, others.foldl .meet p.2))
      else v
    | [] => v
  else v

mutual
/-- The term with each meet of disjunctions read as one (`Val.meetOrs`),
the meets inside it first, through maps by key, lists by index,
disjunctions' arms, preferred values, meets, riders, links and a
selection's results, where `Val.orNodes` finds the disjunctions. -/
def Val.distributed : Val → Val
  | .meet a b => (Val.meet a.distributed b.distributed).meetOrs
  | .map fs s c => .map (dsFields fs) s c
  | .list items s c => .list (dsItems items) s c
  | .or arms => .or (dsArms arms)
  | .pref r x => .pref r x.distributed
  | .ride k v r => .ride k v.distributed r
  | .link v t => .link v.distributed t
  | .select s arms d => .select s (dsPairs arms) (dsDefault d)
  | v => v

def dsFields : List (String × Bool × Val) → List (String × Bool × Val)
  | [] => []
  | (k, o, v) :: fs => (k, o, v.distributed) :: dsFields fs

def dsItems : List Val → List Val
  | [] => []
  | v :: vs => v.distributed :: dsItems vs

def dsArms : List (ℕ × Val) → List (ℕ × Val)
  | [] => []
  | (r, a) :: as => (r, a.distributed) :: dsArms as

def dsPairs : List (Val × Val) → List (Val × Val)
  | [] => []
  | (p, r) :: ps => (p, r.distributed) :: dsPairs ps

def dsDefault : Option Val → Option Val
  | none => none
  | some e => some e.distributed
end

/-- The names whose bodies, the names they hold read, hold a disjunction or
a lone preference, each with that body. -/
def Decls.nodeBodies (ds : Decls) : List (String × Val) :=
  (ds.map fun d => (d.1, expandF ds ds.bodiesSize (.alias d.1))).filter (·.2.holdsChoice)

/-- Whether a term holds a disjunction or a lone preference, itself or by
one of the names `ns` gives. -/
def Val.holdsBody (ns : List (String × Val)) (v : Val) : Bool :=
  v.holdsChoice || v.refs.any fun n => (ns.lookup n).isSome

/-- The term `v` with each member that reads its place beside a
disjunction, or beside a name for one, of those `ns` gives, brought
together with it (`Val.gatheredF`, `Val.nodesBeside`). -/
def Val.besideMet (ns : List (String × Val)) (v : Val) : Val :=
  if v.paths.isEmpty && !v.perMembers then v
  else (v.gatheredF (·.holdsBody ns) (v.size + 1) false).nodesBeside (ns.lookup ·) false

/-- The tree a document a reader `r` reads holds at `pos`, its templates
blanked (`Val.opened`), under the declarations `ds` blanked so too. -/
def Decls.treeAt (ds : Decls) (r : Decls → Val → List Val) (T : Val) (pos : List Seg) : Val :=
  (((r (ds.map fun d => (d.1, d.2.opened)) T.opened).getLast?.getD .any).at pos).getD .any

/-- The one-member document a body reads at its own place, `%` and its
name, as `Decls.bodyAt` reads the place. -/
def ownDoc (n : String) (b : Val) : Val := .map [("%" ++ n, false, b)] none false

/-- A document's declarations `ds'` and schema `P`, read with each arm of
each disjunction they hold read where it holds (`Decls.armsChosen`): the
schema's own, at the nodes `ns`, in the document itself, `root` the tree
it holds where a disjunction stands with an arm there, and each body's
at its own place, in the one-member document it reads there
(`ownDoc`); a declaration `drop` names left out where nothing the
reading keeps still uses it, since its use is read in an arm. -/
def Decls.readArms (L1 : Decls) (W : Option Decls) (ds' : Decls) (r : Decls → Val → List Val) (P : Val)
    (ns : List (List ℕ × List Seg × Val)) (root : List ℕ × List Seg × Val → Val → Val)
    (isBody : String → Bool) (drop : List String) : Decls × Val :=
  let own (d : String × Val) : Val × Decls :=
    L1.armsChosen W r (fun a x => (ds', ownDoc d.1 (d.2.chooseAt a x)))
      (fun a x => (ds', ownDoc d.1 (Val.aloneAt a [] d.2 x))) (fun k => d.1 ++ "#" ++ toString k)
      (fun n a => L1.treeAt r (ownDoc d.1 (d.2.chooseAt n.1 a)) n.2.1) 0 (d.2.armNodes [.own d.1]) d.2 d.2
  let top := L1.armsChosen W r (fun a x => (ds', P.chooseAt a x)) (fun a x => (ds', Val.aloneAt a [] P x)) toString
    root 0 ns P P
  let owned : Decls := ds'.map fun d => if isBody d.1 then (d.1, (own d).1) else d
  let armDs : Decls := (ds'.filter (isBody ·.1)).flatMap (fun d => (own d).2) ++ top.2
  let used := (List.range ds'.length).foldl
    (fun acc _ => acc ++ (owned.filter fun d => drop.contains d.1 && acc.contains d.1).flatMap (·.2.refs))
    (top.1.refs ++ armDs.flatMap (·.2.refs) ++ (owned.filter fun d => !drop.contains d.1).flatMap (·.2.refs))
  (owned.filter (fun d => isBody d.1 || !drop.contains d.1 || used.contains d.1) ++ armDs, top.1)

/-- A document as the definition reads it, from the document with its
links read, `L`, the tree its spreads are read at, `root`, and the
declarations its selections are read under, `W`, `r` reading a document
to its roots: each spread whose template reads its member's place read
at each member where it lands, a name's body among the places
(`Decls.membersRead`), in `root`, a member a link's template makes
among them, and in each result a selection can take, where the
selection stands (`Decls.armsRead`); each body read at its own place
too (`Decls.ownRead`), and each copy whose templates that reading
reaches (`Decls.reached`, `Decls.armsReached`) left to admit any
member, since each is read where the copy stands, its selections'
results read there (`Decls.copyArms`, `Decls.usePlaces`). A member that
reads its place beside a disjunction meets each of its arms, both where
the two are written and where a spread lands one (`Val.landChoices`,
`Val.besideMet`). -/
def Decls.preparedFrom (ds : Decls) (r : Decls → Val → List Val) (root : Val) (W : Option Decls)
    (L : Decls × Val) : Decls × Val :=
  let isBody (n : String) : Bool := ds.withRel.any (·.1 == n)
  let places := L.1.usePlaces L.2
<<<<<<< c015b31ec
  let orNames := (L.1.filter fun d => !isBody d.1 && !(d.2.armNodes []).isEmpty).map (·.1)
  let T := L.2.unfoldAt orNames.contains fun n => expandF L.1 1 (.alias n)
  let P := ((L.1.membersRead (L.1.armsRead W root [] [] T) root []).unfoldAt orNames.contains fun n =>
    (expandF L.1 1 (.alias n)).neutral).distributed
=======
  let nb := L.1.nodeBodies
  let read (v : Val) : Val := (v.besideMet nb).distributed
  let orNames := (L.1.filter fun d => !isBody d.1 &&
    (!((read d.2).armNodes []).isEmpty || (d.2.readsPlace && d.2.holdsBody nb))).map (·.1)
  let T := ((L.2.unfoldAt orNames.contains fun n => expandF L.1 1 (.alias n)).landChoices (·.holdsBody nb) []).besideMet nb
  let P := read (L.1.membersRead (L.1.armsRead W root [] [] T) root [])
>>>>>>> 10aff2b67
  let ns := P.armNodes []
  let armRoot (n : List ℕ × List Seg × Val) (a : Val) : Val := L.1.treeAt r (P.chooseAt n.1 a) n.2.1
  let reached := L.1.reached T root ++ L.1.armsReached root [] T ++
    (L.1.filter (isBody ·.1)).flatMap (fun b =>
      L.1.reached b.2 (L.1.ownRoot b) ++ L.1.armsReached (L.1.ownRoot b) [] b.2) ++
    (L.1.filter (!isBody ·.1)).flatMap (fun c =>
      ((places.lookup c.1).map fun q => L.1.armsReached root q c.2).getD []) ++
    ns.flatMap fun n => n.2.2.nodeArms.flatMap fun a =>
      L.1.reached a.2 (armRoot n a.2) ++ L.1.armsReached (armRoot n a.2) [] a.2
  let ds' : Decls := L.1.map fun d =>
    (d.1, if isBody d.1 then read (L.1.ownRead W (d.1, d.2.landChoices (·.holdsBody nb) []))
      else if reached.contains d.1 then (L.1.copyArms W root places d).neutral
      else if d.2.relTable then d.2.neutral else d.2)
  let armUses := (List.range L.1.length).foldl
    (fun acc _ => acc ++ (L.1.filter fun d => acc.contains d.1).flatMap (·.2.refs))
    (ns.flatMap fun n => n.2.2.nodeArms.flatMap (·.2.refs))
  L.1.readArms W ds' r P ns armRoot isBody (armUses ++ orNames)

/-- A document as the definition reads it, `rl` reading a document to the
roots its links are read in and `r` to those its spreads are read at:
its links read (`Decls.linked`), the data `oj`, where it's given, met
into each copy of a place it writes at (`Decls.placed`); each result a
selection doesn't take read as one not taken (`Decls.readTaken`), where
a selection can leave a template unread (`Decls.takers`); and its
spreads and its selections' results read from there
(`Decls.preparedFrom`), in the tree `Decls.spreadRoot` reads. -/
def Decls.prepared (ds : Decls) (S : Val) (rl r : Decls → Val → List Val) (oj : Option Data := none) :
    Decls × Val :=
  let L := ds.linked S rl oj
  match ds.takers S rl L with
  | none => ds.preparedFrom r (ds.spreadRoot S rl r oj) none L
  | some W => ds.preparedFrom r (ds.spreadRoot S rl r oj) (some W) (L.1.readTaken L.2 W)

/-- A document prepared, `d`, with each selection carrying its label, in
the schema and in each name's body at the name's own place, where the
document as written, `ds` and `S`, holds one (`Decls.selects`). -/
def Decls.labelled (ds : Decls) (S : Val) (d : Decls × Val) : Decls × Val :=
  if ds.selects S then (d.1.map fun b => (b.1, b.2.labelF b.2.size [.own b.1]), d.2.labelF d.2.size [])
  else d

/-- A document as the definition reads it before any data: its links and
its spreads read in the schema's own tree (`Decls.rootsS`), and each
selection and `must` that reads its own place read as `any`
(`Val.dropSelf`), since only the data supplies what such a path reads,
and each other selection labelled by its choice (`Decls.labelled`). -/
def Decls.preparedS (ds : Decls) (S : Val) : Decls × Val :=
  ds.labelled S ((ds.prepared S Decls.rootsS Decls.rootsS).1, (ds.prepared S Decls.rootsS Decls.rootsS).2.dropSelf [])

/-- The roots a document's links are read in beside data: the tree the
data reads in (`Decls.rootsD`), so that an address the data supplies is
read, checked and met into its target (ruling 37); or the schema's own
tree, for a document read before any data with a name that refers to
itself with nothing between, an `error` whatever the data is. -/
def Decls.linkReader (ds : Decls) (S : Val) (j : Data) : Decls → Val → List Val :=
  if ((ds.preparedS S).1.withPathsS (ds.preparedS S).2).1.guardedB then fun d T => d.rootsD T j
  else Decls.rootsS

/-- The document as the definition reads it beside data: its links read
in the roots `Decls.linkReader` picks, its spreads at the members of the
tree the data reads in (`Decls.rootsD`), and what the data writes at a
place met into each copy of the place, the copies its declarations hold
among them, and each selection labelled by its choice
(`Decls.labelled`). -/
def Decls.preparedD (ds : Decls) (S : Val) (j : Data) : Decls × Val :=
  ds.labelled S (ds.prepared S (ds.linkReader S j) (fun d T => d.rootsD T j) (some j))

/-! ## A cycle, whichever arm holds it

No data completes a document in which a place has to be read before
itself, so such a cycle refuses the document, whichever arm of a choice
and whichever result of a selection holds it (rulings 139 and 142). The
rounds read an arm where it holds, and there a path that waits for its
own place names nothing, as a path to nothing does. So a document is
asked for its cycles as it's written: what each place needs before it's
known (`Decls.needs`), the arms told apart, since no data takes two arms
of one choice. A path to a place where nothing stands names nothing, and
no cycle passes there: `n: $.n.a | 3` is 3. A member the data writes can
close a cycle too, through a template that lands on it, and that is the
data's fault. -/

/-- The arms a reading takes: each choice, by its label, beside the
number of the arm or the result it takes. -/
abbrev Arms := List (Data × ℕ)

/-- Whether two readings take the same arm of each choice they both
pass. -/
def Arms.agree (a b : Arms) : Bool := a.all fun x => b.all fun y => x.1 != y.1 || x.2 == y.2

/-- Whether a reading that takes the arms `b` takes all of `a`. -/
def Arms.within (a b : Arms) : Bool := a.all b.contains

/-- The arms a reading can take of several ways together: every union of
those that agree, the empty one first. -/
def Arms.unions (ways : List Arms) : List Arms :=
  ways.foldl (fun us w => us.foldl (fun out u =>
    let v := (u ++ w).eraseDups
    if w.agree u && !out.any fun o => o.within v && v.within o then out ++ [v] else out) us) [[]]

/-- The readings of `rs` that agree with the arms `as`, those arms taken
too. -/
def Arms.taking (as : Arms) (rs : List (Arms × List Seg)) : List (Arms × List Seg) :=
  (rs.filter fun r => as.agree r.1).map fun r => (as ++ r.1, r.2)

/-- A term as it stands at a place: the arms a reading takes to it, the
names it's read through, whether it stands in a result that waits for the
data to take it, whether it's a generator, or a `filter`'s source, which
is read whether anything stands at the place it names or not, whether a
path there leads to it (`Decls.withLed`), its position in what the place
is given, which tells the choices at one place apart, the term, and where
a mark or a `filter` stands around it, what those make of all they hold
in those arms. -/
structure Standing where
  took : Arms
  via : List String
  waits : Bool
  made : Bool
  led : Bool
  pos : List ℕ
  v : Val
  whole : Option Val

/-- The places a document writes, with what stands at each. -/
abbrev Places := List (List Seg × List Standing)

/-- A step as a path writes it, an index as a key. -/
def Seg.asKey : Seg → Seg
  | .idx i => .key (toString i)
  | s => s

/-- The place a path written at `here` names, if any: a relative one read
from there (`climb`), its variables bound (`Decls.bindSeg`), and each
index it writes a key (`Seg.asKey`). -/
def Decls.placeOf (ds : Decls) (here : List Seg) (p : List Seg) : Option (List Seg) :=
  let read (p : List Seg) : Option (List Seg) := (p.mapM ds.bindSeg).map (·.map Seg.asKey)
  match p with
  | .up k :: r => (read (unmarkSteps r)).bind (climb here k)
  | p => if placePath p then read p else none

/-- What a document's selections are read under: its paths and names as
declarations (`Decls.takersIn`), which read each place from outside its
arms, the places, by which each is read in the arms taken, how deep the
document goes (`Decls.depth`), whether it writes a `maybe`, without which
nothing is absent, whether it writes a spread whose template reads a path,
and whether the data stand beside the schema, so that a result still to
be taken waits for them. -/
structure Under where
  decls : Decls
  places : Places
  deep : ℕ
  lacks : Bool
  spreads : Bool
  late : Bool

/-- A place's step as a key read there has it, a numeral as the index a
path names an element by. -/
def Seg.landing : Seg → Step
  | .key k => .seg (match k.toNat? with
    | some i => if toString i == k then .idx i else .key k
    | none => .key k)
  | s => .seg s

/-- A term as it reads at `here`: its paths placed (`Val.placed`), and
its keys and indices read (`Val.keysIn`), at a name's own place those
that read a step of the body. -/
def Val.standing (here : List Seg) (v : Val) : Val :=
  match here with
  | .own _ :: r => (v.placed here).keysIn (r.map Seg.landing)
  | _ => (v.placed here).keysIn (here.map Seg.landing) true

/-- Whether a term stands at a place as what another there reads alone
(`Decls.standsF`), so that it gives the place no value. -/
def Val.askedAlone : Val → Bool
  | .select _ arms none => arms.all fun a => match a.2 with | .any => true | _ => false
  | .filter .any _ | .call .apply [_] => true
  | _ => false

/-- The terms that stand at the place `p` in arms that agree with `took`,
as the places `T` have them, each placed, beside the arms it stands in:
those there, and those where a path above leads, `n` paths on. -/
def Decls.heldAt (ds : Decls) (T : Places) : ℕ → Arms → List Seg → List (Arms × Val)
  | 0, _, _ => []
  | n + 1, took, p => (List.range (p.length + 1)).flatMap fun k =>
      ((T.lookup (p.take k)).getD []).flatMap fun t =>
        if !took.agree t.took || t.v.askedAlone then []
        else if k == p.length then [(t.took, t.v.placed p)]
        else match t.v with
          | .path q => (ds.placeOf (p.take k) q).toList.flatMap fun q =>
              (ds.heldAt T n (t.took ++ took) (q ++ p.drop k)).map fun u => ((t.took ++ u.1).eraseDups, u.2)
          | _ => []

/-- What stands at each place the paths `ps` name in arms that agree with
`took` (`Decls.heldAt`), and at each place those terms read, `n` places
long, each path once, as written at `here`. A place that a `filter` makes
isn't read as what it holds, nor one below `here`, which the data
supply. -/
def Decls.heldFrom (ds : Decls) (W : Under) (here : List Seg) (took : Arms) :
    ℕ → List (List Seg) → List (List Seg × List (Arms × Val)) → List (List Seg × List (Arms × Val))
  | 0, _, hs | _, [], hs => hs
  | n + 1, p :: ps, hs =>
    let filters (q : List Seg) : Bool := (List.range (q.length + 1)).any fun k =>
      ((W.places.lookup (q.take k)).getD []).any fun t => match t.v with | .filter .. => true | _ => false
    let ts := ((ds.placeOf here p).toList.filter fun q => !here.isPrefixOf q && !filters q).flatMap
      (ds.heldAt W.places W.deep took)
    let new := (ts.flatMap (·.2.paths)).eraseDups.filter fun q => !(p :: ps ++ hs.map (·.1)).contains q
    ds.heldFrom W here took n (ps ++ new) (hs ++ [(p, ts)])

/-- The declarations a term at `here` is read under in the arms `took`,
and the arms in which more stands at a place it reads: a place that only
some arms give something is what they give it where `took` takes them
(`Decls.heldFrom`), as a path and as data (`Decls.dataBody`), and any
other what `W` has it as, but for what `W` lacks or has as written. -/
def Decls.readAt (ds : Decls) (W : Under) (here : List Seg) (took : Arms) (v : Val) : Decls × List Arms :=
  let hs := (ds.heldFrom W here took (W.deep + W.places.length) v.paths.eraseDups []).filter
    fun h => h.2.any (!·.1.isEmpty) || !W.decls.any fun d => d.1 == pathName h.1 && d.2.paths.isEmpty
  let had := (hs.filter fun h => h.2.all (·.1.within took)).flatMap fun h => h.2.flatMap fun t =>
    [(pathName h.1, t.2.named), (dataName h.1, (ds.dataBody h.1 t.2).named)]
  ((W.decls.filter fun d => !had.any (·.1 == d.1)) ++ had,
    ((hs.flatMap (·.2)).map (·.1)).eraseDups.filter fun as => !as.within took)

/-- What a term at `here`, its paths names, makes there under `D`. -/
def Decls.madeAt (D : Decls) (here : List Seg) (v : Val) : Val :=
  (normaliseD D (resolveD D none (some (here.map Seg.landing)) (D.read v).filled)).armRead

/-- Whether a term is a mark, `type()` or `hide()`. -/
def Val.isMark : Val → Bool
  | .ride .type _ _ | .ride .hide _ _ => true
  | _ => false

/-- Whether a term could read as absence: a path, a name or a call, and a
meet of two such, where an `any` says nothing. -/
def Val.mayLack : Val → Bool
  | .path _ | .alias _ | .call _ _ | .select _ _ _ | .filter _ _ | .any => true
  | .ride _ v _ | .link v _ => v.mayLack
  | .meet a b => a.mayLack && b.mayLack
  | _ => false

/-- Whether a term at `here` is absent in the arms `took`. -/
def Decls.lacksAt (ds : Decls) (W : Under) (here : List Seg) (took : Arms) (v : Val) : Bool :=
  let v := v.standing here
  W.lacks && v.mayLack && ((ds.readAt W here took v).1.madeAt here v.named).isAbsent

/-- The elements of a list at `here` in the arms `took`, each beside the
steps a path leads to it by. One that's absent or marked leaves the list,
whose others close up, and stands where no path leads (`Seg.asKey`). A
path names an element after an absent one by the step it's written at
too. -/
def Decls.elementsAt (ds : Decls) (W : Under) (here : List Seg) (took : Arms) (items : List Val) :
    List (List Seg × Val) :=
  let left (v : Val) : Bool × Bool :=
    if v.holds Val.isMark || W.lacks && v.mayLack then
      let v := v.standing here
      let r := (ds.readAt W here took v).1.madeAt here v.named
      (r.marked, r.marked || r.isAbsent)
    else (false, false)
  let ls := items.map left
  (items.zip ls).zipIdx.map fun e =>
    let step (ls : List Bool) : Seg := Seg.asKey (.idx ((ls.take e.2).count false))
    (if e.1.2.2 then [.idx e.2] else [step (ls.map (·.1)), step (ls.map (·.2))].eraseDups, e.1.1)

/-- Whether a term is a `filter` or holds one. -/
def Val.filters (v : Val) : Bool := v.holds fun | .filter _ _ => true | _ => false

/-- A bag as written without its spreads, but for what a `filter` tries. -/
def Val.unspread : Val → Val
  | .meet a b => .meet a.unspread b.unspread
  | .ride k v r => .ride k v.unspread r
  | .link v t => .link v.unspread t
  | .map fs _ c => .map fs none c
  | .list items _ c => .list items none c
  | v => v

/-- What the terms `ts` give a place together in the arms `took`. -/
def Standing.together (ts : List Standing) (took : Arms) : Val :=
  (meetAll ((ts.filter fun t => t.took.within took && !t.v.askedAlone).map fun t => t.whole.getD t.v)).getD .any

/-- Whether the terms `ts` at `here`, read together in the arms `took`,
have a member at `s`: one the generator `f` takes of its source, which it
reads as data (`Decls.dataArg`), or, with none, one a spread lands on,
which is any that isn't absent or `nil`. -/
def Decls.givesAt (ds : Decls) (W : Under) (here : List Seg) (f : Option Fn) (ts : List Standing)
    (took : Arms) (s : Seg) : Bool :=
  let v := (Standing.together ts took).standing here
  let D := (ds.readAt W here took v).1
  let r := D.madeAt here (if f.isNone then v.unspread.named else D.dataArg v.named)
  match f with
  | some .pack => ((r.keyedMembers D).getD []).any fun m => Seg.key m.1 == s
  | some _ => ((r.segMembers D).getD []).any fun m => m.1.asKey == s
  | none => match r.bag with
    | .map fs _ _ => fs.any fun m => Seg.key m.1 == s && !(m.2.2.isAbsent || m.2.2.isVoid)
    | .list items _ _ => items.zipIdx.any fun e => Seg.asKey (.idx e.2) == s && !e.1.isVoid
    | _ => false

/-- Whether a term is a bag whose spread holds a mark. -/
def Val.veils : Val → Bool
  | .map _ (some v) _ | .list _ (some v) _ => v.holds Val.isMark
  | _ => false

/-- The members the terms `ts` at `here` give, of those `ks` that they
write, each in its arms: one that a term leaves open (`false`), as a
spread that holds a mark leaves each for a generator, counts where they
give it, read together (`Decls.givesAt`), once the places a document
writes are known. -/
def Decls.given (ds : Decls) (W : Under) (here : List Seg) (f : Option Fn) (ts : List Standing)
    (ks : List (Arms × Seg × Bool)) : List (Arms × Seg) :=
  (ks.filter fun k => W.places.isEmpty || (ks.all fun j => j.2.1 != k.2.1 || j.2.2) &&
    !(f.isSome && ts.any (·.v.veils)) || ds.givesAt W here f ts k.1 k.2.1).map fun k => (k.1, k.2.1)

/-- The results a selection at `here` can take in the arms `took` that
lead to it, each beside the arms it takes besides: the one it takes as
what it chooses by reads there (`Decls.readAt`, `Decls.taken`), if any,
and every one, labelled by its choice (`choiceLabel`), where it waits, or
where a path it chooses by names nothing there. Where only some arms say
what stands at a place it chooses by, it's read in each of them, `n`
choices long. -/
def Decls.resultsAt (ds : Decls) (W : Under) (here : List Seg) (s : Val) (arms : List (Val × Val))
    (d : Option Val) : ℕ → Arms → List (Arms × Val)
  | 0, _ => []
  | n + 1, took =>
    let rs := (arms.map (·.2) ++ d.toList).zipIdx
    let s' := s.standing here
    let ps := arms.map fun a => (a.1.standing here, Val.any)
    let D := ds.readAt W here took (.select s' ps none)
    if D.2.isEmpty then
      let ns := (Val.select s' ps none).named.refs
      match if (ns ++ ns.flatMap (D.1.reach D.1.succ)).all fun n => D.1.any (·.1 == n)
        then D.1.taken s' ps (some .any) else none with
      | some i => (rs.filter (·.2 == i)).map fun r => ([], r.1)
      | none => rs.map fun r => ([(choiceLabel here s' ps, r.2)], r.1)
    else D.2.flatMap fun as =>
      let as := as.filter fun a => !took.contains a
      (ds.resultsAt W here s arms d n (as ++ took)).map fun r => (as ++ r.1, r.2)

/-- Whether a function gives the places below it nothing they'd wait for:
a check, an annotation, an address, a position, and a `maybe`, which a
path that names nothing leaves absent. -/
def Fn.asks : Fn → Bool
  | .bnd _ | .acyclic | .inverse | .relate | .path | .gen | .index | .outer | .maybe => true
  | _ => false

/-- A template with the member `m` it's handed in place of each hole, and
of each `outer` that reads that far, `d` generators down, as `resolveD`
binds them (`Val.bindIn`), `n` deep. A spread binds none, so its template
stays as written (ruling 34). -/
def Val.handed (m : Val) : ℕ → ℕ → Val → Val
  | 0, _, v => v
  | n + 1, d, v =>
    match v with
    | .hole => if d == 0 then m else v
    | .call .outer args => if levelOf args == some d then m else v
    | .map fs spread closed => .map (fs.map fun f => (f.1, f.2.1, Val.handed m n d f.2.2)) spread closed
    | .list items spread closed => .list (items.map (Val.handed m n d)) spread closed
    | .filter s c => .filter (Val.handed m n d s) (Val.handed m n (d + 1) c)
    | .call f (s :: ts) =>
      let d' := if [Fn.each, .pack, .apply, .emit].contains f then d + 1 else d
      .call f (Val.handed m n d s :: ts.map (Val.handed m n d'))
    | v => v.overKids (fun _ => Val.handed m n d) []

/-- Whether a template reads the member it's handed. -/
def Val.readsHanded (v : Val) : Bool :=
  v.holds fun | .hole | .call .outer _ => true | _ => false

/-- The member at `s` of a generator's source as the source writes it,
`n` deep: the path to it where the source is one, or a name, a map's
member, a list's element, and of a choice or a selection, what each arm
or result that has one writes; a hole where it writes none. -/
def Val.memberAt (s : Seg) : ℕ → Val → Val
  | 0, _ => .hole
  | n + 1, v =>
    let any (vs : List Val) : Val :=
      match (vs.map (Val.memberAt s n)).filter fun | .hole => false | _ => true with
      | [] => .hole
      | [w] => w
      | ws => .or (ws.map fun w => (0, w))
    match v with
    | .path p => .path (p ++ [s])
    | .alias a => .path [.key ("%" ++ a), s]
    | .map fs _ _ => (fieldsMeet fs s.text).getD .hole
    | .list items _ _ => (s.text.toNat?.bind fun i => items[i]?).getD .hole
    | .ride _ v _ | .pref _ v | .call .copy [v] | .call .move [v] => Val.memberAt s n v
    | .meet a b =>
      match Val.memberAt s n a, Val.memberAt s n b with
      | .hole, w | w, .hole => w
      | v, w => .meet v w
    | .or arms => any (arms.map (·.2))
    | .select _ arms d => any (arms.map (·.2) ++ d.toList)
    | _ => .hole

/-- The member a generator at `here` over `v` hands its template at `s`:
its value where the source read under `D` settles one, and what the
source writes there otherwise (`Val.memberAt`). -/
def Decls.handsAt (D : Decls) (here : List Seg) (f : Fn) (v : Val) (s : Seg) (n : ℕ) : Val :=
  let r := D.madeAt here (v.standing here).named
  let m := if f == .pack then (r.keyedMembers D).bind fun ms => ms.lookup s.text
    else (r.members D).bind fun ms => s.text.toNat?.bind fun i => ms[i]?
  match m.bind (outputD D) with
  | some x => x.term
  | none => Val.memberAt s n (v.standing here)

/-- The template `v` of a generator at `here` over `c` as it lands at `s`
in the arms `took`: with the member it's handed (`Decls.handsAt`) in place
of what reads it. -/
def Decls.landsAt (ds : Decls) (W : Under) (here : List Seg) (took : Arms) (f : Fn) (c v : Val) (s : Seg) (n : ℕ) : Val :=
  if v.readsHanded then Val.handed ((ds.readAt W here took (c.standing here)).1.handsAt here f c s n) n 0 v else v

/-- The places a term at `here` reads with no key and no element between,
`n` deep, `took` the arms that lead to it and `via` the names it's read
through: a path's in the arms `on` gives for the place it names, a
name's in its bodies, a `filter`'s condition's from the member it tries,
a selection's by what it chooses by and by each result it can take
(`Decls.resultsAt`), and a generator's by its source alone, since its
template stands at each member. -/
def Decls.readsF (ds : Decls) (W : Under) (took : Arms) :
    ℕ → (List Seg → List Arms) → List Seg → List String → Val → List (Arms × List Seg)
  | 0, _, _, _, _ => []
  | n + 1, on, here, via, v =>
    match v with
    | .path p => (ds.placeOf here p).toList.flatMap fun q => (on q).map fun as => (as, q)
    | .alias a =>
      if via.contains a then [] else (ds.filter (·.1 == a)).flatMap fun d => ds.readsF W took n on here (a :: via) d.2
    | .map .. | .list .. | .call .path _ | .call .relate _ => []
    | .contains _ c | .link c _ | .call .each (c :: _) | .call .pack (c :: _) | .call .emit (c :: _)
    | .call .apply (c :: _) => ds.readsF W took n on here via c
    | .rest _ cs => cs.flatMap fun c => c.1.toList.flatMap (ds.readsF W took n on here via)
    | .select s arms d =>
      (s :: arms.map (·.1)).flatMap (ds.readsF W took n on here via) ++
        (ds.resultsAt W here s arms d n took).flatMap fun r => Arms.taking r.1 (ds.readsF W took n on here via r.2)
    | .filter s c => ds.readsF W took n on here via s ++ ds.readsF W took n on (here ++ [.up 0]) via c
    | v => v.kids.flatMap (ds.readsF W took n on here via)

/-- What the place `rest` below `here` needs of a term at `here` that is
no map and no list, `on` as `Decls.readsF` has it: of a path, the place
it names and that place's own `rest`; of a selection, what it chooses by,
unless that reads into the place the selection stands at (decisions 63
and 85); and of any other call, all it reads. A check gives no member, so
no place below it needs what it reads. -/
def Decls.readsAbove (ds : Decls) (W : Under) (on : List Seg → List Arms) (n : ℕ) (here rest : List Seg)
    (t : Standing) : List (Arms × List Seg) :=
  let rs := ds.readsF W t.took n on here t.via t.v
  match t.v with
  | .path _ => rs.flatMap fun r => r :: r.1.taking ((on (r.2 ++ rest)).map fun as => (as, r.2 ++ rest))
  | .select .. =>
    if (ds.readsF W t.took n (fun _ => [[]]) here t.via t.v).any fun r => here.isPrefixOf r.2 && r.2 != here then []
    else rs
  | .call f _ => if f.asks then [] else rs
  | _ => []

/-- What stands at `here` where a term does, `n` deep: a meet's terms,
what a rider, a default, a copy and a `filter` hold, a name's bodies,
unless the term is read through the name already, and each arm of a
choice and each result a selection can take, the arm noted. A selection
stands there too as what it chooses by, a `filter` as its condition and
an `apply` as its source; where what the selection chooses by or that
source is absent, nothing else of the term stands. -/
def Decls.standsF (ds : Decls) (W : Under) (here : List Seg) : ℕ → Standing → List Standing
  | 0, _ => []
  | n + 1, t =>
    let go (i : ℕ) (as : Arms) (v : Val) : List Standing :=
      if t.took.agree as then ds.standsF W here n { t with took := as ++ t.took, pos := i :: t.pos, v } else []
    match t.v with
    | .meet a b => go 0 [] a ++ go 1 [] b
    | .ride k v r => (go 0 [] v).map fun u =>
        if (Val.ride k .any []).isMark then { u with whole := some (.ride k (u.whole.getD u.v) r) } else u
    | .call .copy [v] => (go 0 [] v).map fun u =>
        if v.holds Val.isMark then { u with whole := some (.call .copy [u.whole.getD u.v]) } else u
    | .pref _ v | .link v _ | .call .move [v] | .call .pref [v] | .call .super [v] => go 0 [] v
    | .call .maybe [v] =>
      match v.unride with
      | .path _ | .alias _ => [t]
      | v => go 0 [] v
    | .call .each _ | .call .pack _ | .call .emit _ => [{ t with made := true }]
    | .call .apply (s :: v :: _) =>
      { t with v := .call .apply [s], made := true } ::
        if ds.lacksAt W here t.took s then [] else go 0 [] (if v.readsHanded then Val.handed (s.standing here) n 0 v else v)
    | .filter s c =>
      let us := go 0 [] s
      { t with v := .filter .any c } :: us.map fun u =>
        { u with made := true, whole := some (.filter (Standing.together us u.took) c) }
    | .alias a =>
      if t.via.contains a then []
      else (ds.filter (·.1 == a)).zipIdx.flatMap fun d =>
        ds.standsF W here n { t with via := a :: t.via, pos := d.2 :: t.pos, v := d.1.2 }
    | .or arms => arms.zipIdx.flatMap fun a =>
        go a.2 [(.list (.list (t.pos.map quoteNat) :: here.map Seg.quote), a.2)] a.1.2
    | .select s arms d =>
      { t with v := .select s (arms.map fun a => (a.1, .any)) none } ::
        (if ds.lacksAt W here t.took s then [] else ds.resultsAt W here s arms d n t.took).zipIdx.flatMap fun r =>
          (go r.2 r.1.1 r.1.2).map fun u => { u with waits := u.waits || W.late && !r.1.1.isEmpty }
    | _ => [t]

/-- The members a term at `here` writes, `n` deep, each beside the arms
that lead to it and whether it's there for sure, for the generator `f`
whose source the term gives, or else for a spread: a map's keys, a list's
indices, those at the place a path names, as `T` has it, and those a
generator makes of its source's (`Decls.given`): `each` as many elements
as stand there together, each in the fewest arms that give so many, and
`pack` a member for each key, or for each string of a list. A member that
could be absent isn't sure, nor is one beneath a `filter`; nor, for a
spread, is a `nil`, and, for a generator, an optional or a marked one, nor
an element a list leaves out (`Decls.elementsAt`). An `each` whose
template is marked makes elements that leave the list, so no path leads to
one. A term a path led to on the way (`seen`) isn't followed again: that
would only add arms. -/
def Decls.keysF (ds : Decls) (W : Under) (T : Places) :
    ℕ → List (List Seg × List ℕ) → Option Fn → List Seg → Standing → List (Arms × Seg × Bool)
  | 0, _, _, _, _ => []
  | n + 1, seen, f, here, t =>
    let source (f : Fn) (s : Val) : List (Arms × Seg) :=
      let us := ds.standsF W here n { t with pos := 0 :: t.pos, v := s, whole := none }
      ds.given W here (some f) us (us.flatMap (ds.keysF W T n seen (some f) here))
    let held : Bool := t.whole.all fun w => f.isNone && !w.filters
    let there (v : Val) : Bool := held && !(W.lacks && v.mayLack) && !(f.isNone && v.holds Val.isVoid)
    let sure (o : Bool) (v : Val) : Bool := there v && (f.isNone || !(o || v.holds Val.isMark))
    match t.v with
    | .map fs _ _ => fs.map fun m => (t.took, .key m.1, sure m.2.1 m.2.2)
    | .list items _ _ =>
      (ds.elementsAt W here t.took items).flatMap fun e =>
        let ss := if f.isNone then e.1 else if f == some .pack then e.2.text?.toList.map .key else e.1.getLast?.toList
        ss.map fun s => (t.took, s, held && !(f.isNone && e.2.holds Val.isVoid) && e.1.all fun s => s.asKey == s)
    | .path p => (ds.placeOf here p).toList.flatMap fun q => ((T.lookup q).getD []).flatMap fun u =>
        if t.took.agree u.took && !seen.contains (q, u.pos)
        then (ds.keysF W T n ((q, u.pos) :: seen) f q { u with took := t.took ++ u.took }).map fun k =>
          (k.1, k.2.1, held && k.2.2)
        else []
    | .call .pack [s, v] => (source .pack s).map fun k => (k.1, k.2, sure false v)
    | .call .each [s, v] =>
      let ks := if f == some .pack then [] else source .each s
      let us := Arms.unions (ks.map (·.1)).eraseDups
      let count (as : Arms) : ℕ := ((ks.filter fun k => k.1.within as).map (·.2)).eraseDups.length
      us.flatMap fun as =>
        let had := (us.filter fun u => u.within as && !as.within u).map count
        ((List.range (count as)).drop (had.foldl max 0)).map fun i =>
          (as, if v.marked then .idx i else Seg.asKey (.idx i), there v && !v.holds Val.isMark)
    | _ => []

/-- What stands at the member `s` of a place where the terms `ts` stand,
`n` deep: a map's member and a list's element, a generator's template
where it makes the member (`Decls.keysF`), with the member it's handed
(`Decls.landsAt`), and each spread's, with the arms of the term that
writes the member, where that gives one (`Decls.given`). A cycle that a
spread closes in one result is the schema's error, as it is with the
member written out (decision 162). Beside the data (`Under.late`), a
spread in a result a selection could still take, and one that would meet
only a member such a result writes, wait for the data to take the result,
since a member the data alone writes closes no cycle of the schema's. -/
def Decls.standsIn (ds : Decls) (W : Under) (T : Places) (n : ℕ) (here : List Seg) (ts : List Standing)
    (s : Seg) : List Standing :=
  let on (t : Standing) : List (Arms × Seg × Bool) := (ds.keysF W T n [] none here t).filter (·.2.1 == s)
  let ws := ((ds.given W here none ts ((ts.filter fun t => !t.waits).flatMap on)).map (·.1)).eraseDups
  ts.flatMap fun t =>
    let put (as : Arms) (i : ℕ) (v : Val) : Standing :=
      { t with took := as, made := false, led := false, pos := i :: t.pos, v, whole := none }
    let sp (v : Option Val) : List Standing :=
      if t.waits then []
      else v.toList.flatMap fun v => (ws.filter t.took.agree).map fun as => put (t.took ++ as).eraseDups 0 v
    match t.v with
    | .map fs v _ => (((fs.filter fun f => Seg.key f.1 == s).zipIdx 1).map fun f => put t.took f.2 f.1.2.2) ++ sp v
    | .list items v _ => ((ds.elementsAt W here t.took items).filter (·.1.contains s)).map (fun e => put t.took 1 e.2) ++ sp v
    | .call f [c, v] =>
      if f == .each || f == .pack then ((on t).map (·.1)).eraseDups.map fun as => put as 0 (ds.landsAt W here as f c v s n) else []
    | _ => []

/-- Whether a term is a map or a list. -/
def Val.isBag : Val → Bool
  | .map .. | .list .. => true
  | _ => false

/-- Whether a term writes members, or may give some. -/
def Val.members? : Val → Bool
  | .map (_ :: _) _ _ | .list (_ :: _) _ _ | .path _ | .call .pack _ | .call .each _ | .call .emit _ => true
  | _ => false

/-- Whether a term reads a path. -/
def Val.holdsPath (v : Val) : Bool := v.holds fun | .path _ => true | _ => false

/-- The maps and lists that read a path to which one of the places `ps`
leads, each beside the arms that lead to it, `k` places on: those there,
with their place, and those that the paths there, or above it, lead on to.
One place is followed once in arms that hold those of a way before it
(`seen`). -/
def Decls.ledF (ds : Decls) (T : Places) :
    ℕ → List (Arms × List Seg) → List (Arms × List Seg) → List (List Seg × Standing)
  | 0, _, _ | _, _, [] => []
  | k + 1, seen, r :: ps =>
    if seen.any fun s => s.2 == r.2 && s.1.within r.1 then ds.ledF T k seen ps
    else
      let ts := (List.range (r.2.length + 1)).flatMap fun i =>
        (((T.lookup (r.2.take i)).getD []).filter fun u => !u.led && r.1.agree u.took).map fun u =>
          (i, { u with took := (r.1 ++ u.took).eraseDups })
      (ts.filterMap fun (i, u) =>
        if i == r.2.length && u.v.isBag && u.v.holdsPath then some (r.2, u) else none) ++
        ds.ledF T k (r :: seen) (ps ++ ts.flatMap fun (i, u) => match u.v with
          | .path p => (ds.placeOf (r.2.take i) p).toList.map fun q => (u.took, q ++ r.2.drop i)
          | _ => [])

/-- What stands at `here`, where the terms `os` do. A map or a list that a
path there leads to (`Decls.ledF`) stands there too where another term
writes members beside the path, since the spreads it holds land on those
as well (ruling 165), but not again below itself. -/
def Decls.withLed (ds : Decls) (W : Under) (T : Places) (n : ℕ) (here : List Seg) (os : List Standing) :
    List Standing :=
  if !W.spreads || (os.filter (·.v.members?)).length < 2 then os
  else os ++ os.zipIdx.flatMap fun (t, i) => match t.v with
    | .path p => (ds.ledF T n [] ((ds.placeOf here p).toList.map fun q => (t.took, q))).filterMap fun (r, u) =>
        let a := pathName r ++ toString u.pos
        if t.via.contains a then none
        else some { u with via := a :: (t.via ++ u.via), waits := t.waits || u.waits, made := t.made || u.made,
                           led := true, pos := i :: (u.pos ++ t.pos) }
    | _ => []

/-- The terms `os` at `here`, and those that a path there leads to
(`Decls.withLed`), as the places `T` hold them. -/
def Places.withLed (T : Places) (here : List Seg) (os : List Standing) : List Standing :=
  os ++ ((T.lookup here).getD []).filter (·.led)

/-- How deep a document's terms go, each name's bodies read once. -/
def Decls.depth (ds : Decls) (S : Val) : ℕ := S.size + ds.bodiesSize + 2

/-- The places a document writes from `here` on, `m` deep, with what
stands at each, the terms `ts` given there: a template stands at each
member written, and a name's bodies where the name does, but not again
below themselves, where they only repeat. -/
def Decls.placesF (ds : Decls) (W : Under) (T : Places) (n : ℕ) :
    ℕ → List Seg → List Standing → Places
  | 0, _, _ => []
  | m + 1, here, ts =>
    let os := ds.withLed W T n here (ts.flatMap (ds.standsF W here n))
    (here, os) :: (os.flatMap fun t => (ds.keysF W T n [] none here t).map (·.2.1)).eraseDups.flatMap fun s =>
      match ds.standsIn W T n here os s with
      | [] => []
      | ts => ds.placesF W T n m (here ++ [s]) ts

/-- What the place of the name `a` is given (`Seg.own`): its bodies. -/
def Decls.bodiesAt (ds : Decls) (a : String) : List Standing :=
  (ds.filter (·.1 == a)).zipIdx.map fun d => ⟨[], [a], false, false, false, [d.2], d.1.2, none⟩

/-- The places a document writes, in its schema and at each name's own
place (`Seg.own`), `k` rounds: a member that waits for another place's,
as a generator's does for its source's, is found once that place is. -/
def Decls.placesR (ds : Decls) (W : Under) (S : Val) : ℕ → Places → Places
  | 0, T => T
  | k + 1, T =>
    let n := ds.depth S
    let T' := ds.placesF W T n n [] [⟨[], [], false, false, false, [0], S, none⟩] ++
      (ds.map (·.1)).eraseDups.flatMap fun a => ds.placesF W T n n [Seg.own a] (ds.bodiesAt a)
    let size (T : Places) : List ℕ := T.map (·.2.length)
    if size T' == size T then T else ds.placesR W S k T'

/-- The places a document writes (`Decls.placesR`). -/
def Decls.places (ds : Decls) (W : Under) (S : Val) : Places := ds.placesR W S (ds.depth S) []

/-- The terms on the way to the place `rest` below `here`, each beside
the place it stands at and what is left of the way from there, the terms
`ts` given at `here`. A name stands again below itself here, since a path
can lead there. -/
def Decls.wayF (ds : Decls) (W : Under) (T : Places) (n : ℕ) :
    List Seg → List Standing → List Seg → List (List Seg × List Seg × Standing)
  | here, ts, [] => (T.withLed here (ts.flatMap (ds.standsF W here n))).map fun t => (here, [], t)
  | here, ts, s :: rest =>
    let os := T.withLed here (ts.flatMap (ds.standsF W here n))
    (os.map fun t => (here, s :: rest, t)) ++
      ds.wayF W T n (here ++ [s]) ((ds.standsIn W T n here os s).map fun t => { t with via := [] }) rest

/-- The terms on the way to a place (`Decls.wayF`), from the schema's
top, or from the name's own place it lies in. -/
def Decls.way (ds : Decls) (W : Under) (S : Val) (T : Places) (p : List Seg) :
    List (List Seg × List Seg × Standing) :=
  match p with
  | .own a :: r => ds.wayF W T (ds.depth S) [.own a] (ds.bodiesAt a) r
  | _ => ds.wayF W T (ds.depth S) [] [⟨[], [], false, false, false, [0], S, none⟩] p

/-- The arms in which something stands at one of the places `ps`, each
beside the arms that lead to it, `k` places on: those of a term there, of
a generator above it, which may make it, and those in which something
stands where a path above it leads. A path that leads into its own place
can lead ever further down, and names nothing there. One place is followed
once in arms that hold those of a way before it (`seen`). -/
def Decls.standsAt (ds : Decls) (W : Under) (S : Val) (T : Places) :
    ℕ → List (Arms × List Seg) → List (Arms × List Seg) → List Arms
  | 0, _, _ | _, _, [] => []
  | k + 1, seen, r :: ps =>
    if seen.any fun s => s.2 == r.2 && s.1.within r.1 then ds.standsAt W S T k seen ps
    else
      let ts := ((ds.way W S T r.2).filter fun w => r.1.agree w.2.2.took).map fun w =>
        (w.1, w.2.1, (r.1 ++ w.2.2.took).eraseDups, w.2.2.v)
      (ts.flatMap fun
        | (_, [], as, _) | (_, _, as, .call .each _) | (_, _, as, .call .pack _) | (_, _, as, .call .emit _) => [as]
        | _ => []) ++
        ds.standsAt W S T k (r :: seen) (ps ++ ts.flatMap fun
          | (here, s :: rest, as, .path p) => (ds.placeOf here p).toList.map fun q => (as, q ++ s :: rest)
          | _ => [])

/-- What a place needs before it's known, each need beside the arms it
stands in: what it needs of each term on the way to it
(`Decls.readsAbove`), and what each term at the place itself reads, in
the arms where something stands at the place read (`Decls.standsAt`). A
generator reads its source in any arm. -/
def Decls.needs (ds : Decls) (W : Under) (S : Val) (T : Places) (p : List Seg) : List (Arms × List Seg) :=
  let n := ds.depth S
  ((ds.way W S T p).flatMap fun (here, rest, t) =>
    let on (q : List Seg) : List Arms := if t.made then [[]] else (ds.standsAt W S T n [] [([], q)]).eraseDups
    t.took.taking (if rest.isEmpty then ds.readsF W t.took n on here t.via t.v
      else ds.readsAbove W on n here rest t)).eraseDups

/-- Whether a document writes a term `p` holds of. -/
def Decls.holds (ds : Decls) (S : Val) (p : Val → Bool) : Bool := S.holds p || ds.any (·.2.holds p)

/-- Whether a term may leave out a member, for what lands on each: a mark,
an optional member, a `nil`, a `filter` or a `maybe`. -/
def Val.leavesOut (v : Val) : Bool :=
  match v with
  | .map fs _ _ => fs.any (·.2.1)
  | .filter _ _ | .call .maybe _ => true
  | v => v.isMark || v.isVoid

/-- Whether a term lands a template on members, or on a value. -/
def Val.lands : Val → Bool
  | .map _ (some _) _ | .list _ (some _) _ | .call .pack _ | .call .each _ | .call .apply _ => true
  | _ => false

/-- Whether a document writes a spread whose template reads a path. -/
def Decls.spreadsPath (ds : Decls) (S : Val) : Bool :=
  ds.holds S fun | .map _ (some v) _ | .list _ (some v) _ => v.holdsPath | _ => false

/-- What a document's selections are read under (`Under`), `L` the document
with its links read and `rl` reading a document to its roots: the
document's paths, and those of each term where it stands
(`Decls.places`), declared as names from the roots, as `Decls.takers`
declares them, and those places; none where the document writes no
selection, and lands no template on members that it may leave out. -/
def Decls.takersIn (ds : Decls) (S : Val) (rl : Decls → Val → List Val) (L : Decls × Val) : Decls × Places :=
  if ds.selects S || ds.holds S Val.lands && ds.holds S Val.leavesOut then
    let ds' : Decls := L.1.map fun d => (d.1, d.2.opened)
    let ps := ds.places ⟨[], [], ds.depth S, false, ds.spreadsPath S, false⟩ S
    let ts := ps.flatMap fun p => p.2.map fun t => t.v.placed p.1
    ((Decls.withPathsFrom ds' (.list (L.2.opened :: ts) none false) (rl ds' L.2.opened)).1.callsMade, ps)
  else ([], [])

/-- What each place needs (`Decls.needs`), from the places `ps` on, `k`
rounds of the places a need names. -/
def Decls.needsTable (ds : Decls) (W : Under) (S : Val) (T : Places) :
    ℕ → List (List Seg) → List (List Seg × List (Arms × List Seg)) → List (List Seg × List (Arms × List Seg))
  | 0, _, t => t
  | k + 1, ps, t =>
    let new := (ps.filter fun p => !t.any (·.1 == p)).eraseDups.map fun p => (p, ds.needs W S T p)
    if new.isEmpty then t else ds.needsTable W S T k (new.flatMap fun e => e.2.map (·.2)) (t ++ new)

/-- What each place needs as declarations, the arms left out: a name for
each place, whose body reads the names of the places it needs. -/
def needsDecls (t : List (List Seg × List (Arms × List Seg))) : Decls :=
  t.map fun e => (pathName e.1, e.2.foldl (fun acc r => .meet acc (.alias (pathName r.2))) .any)

/-- The readings `rs` but for each that takes the arms of one before it
and maybe more to the same place, since that one leads wherever it does. -/
def Arms.fewest (rs : List (Arms × List Seg)) : List (Arms × List Seg) :=
  rs.foldl (fun fs r => if fs.any fun f => f.2 == r.2 && f.1.all r.1.contains then fs else fs ++ [r]) []

/-- Whether one of the readings `rs` leads back to `a` within `n` places,
one arm taken of each choice, `t` what each place needs. -/
def leadsBack (t : List (List Seg × List (Arms × List Seg))) (a : List Seg) : ℕ → List (Arms × List Seg) → Bool
  | 0, _ => false
  | n + 1, rs => rs.any (·.2 == a) ||
      leadsBack t a n (Arms.fewest (rs ++ rs.flatMap fun r => r.1.taking ((t.lookup r.2).getD [])))

/-- Whether a place needs itself before it's known, one arm taken of each
choice, the selections read under `D` (`Decls.takersIn`). Where none does
with the arms left out, as the rule for names tells it (`Decls.guardedB`),
none does with them. -/
def Decls.cyclicBy (ds : Decls) (D : Decls × Places) (late : Bool) (S : Val) : Bool :=
  let lacks := ds.holds S fun | .call .maybe _ => true | _ => false
  let spreads := ds.spreadsPath S
  let T := ds.places ⟨D.1, D.2, ds.depth S, lacks, spreads, late⟩ S
  let W : Under := ⟨D.1, T, ds.depth S, lacks, spreads, late⟩
  let t := ds.needsTable W S T (ds.depth S) (T.map (·.1)) []
  let u := needsDecls t
  !u.guardedB &&
    (let on := t.filter fun e => u.unguardedB (pathName e.1)
     on.any fun e => leadsBack on e.1 on.length e.2)

/-- Whether a document holds a cycle as it's written. One that writes no
path holds none but a name's own (`Decls.guardedB`). -/
def Decls.cyclic (ds : Decls) (S : Val) : Bool :=
  !(ds.docPaths S).isEmpty && ds.cyclicBy (ds.takersIn S Decls.rootsS (ds.linked S Decls.rootsS)) false S

/-- Whether a document met with the data holds a cycle, which a member
the data writes can close. -/
def Decls.cyclicD (ds : Decls) (S : Val) (j : Data) : Bool :=
  !(ds.docPaths S).isEmpty &&
    ds.cyclicBy (ds.takersIn (.meet S j.term) (ds.linkReader S j) (ds.linked S (ds.linkReader S j) (some j)))
      true (.meet S j.term)

/-- Whether a document can't be read: it still holds a load
(`Decls.loadsLeft`); a spread's template that, as the document writes
it, holds a preference clash (`Decls.templatesClash`, ruling 90), which
can give no member a default whatever lands on it; or a cycle
(`Decls.cyclic`, ruling 139), which no data completes. Each is an
`error` before anything else is asked. -/
def Decls.unread (ds : Decls) (S : Val) : Bool :=
  ds.loadsLeft S || (ds.loaded S).1.templatesClash (ds.loaded S).2 || (ds.loaded S).1.cyclic (ds.loaded S).2

/-- A verdict where the data may close a cycle, `c` saying whether it
does (`Decls.cyclicD`): `invalid` then, but for an `error`, which is the
schema's whatever the data is. -/
def Verdict.closing (c : Bool) (v : Verdict) : Verdict := if c && v != .error then .invalid else v

theorem hideAt_checkableA : ∀ p, (hideAt p).CheckableA
  | [] => .ride .any
  | .key _ :: p => .map (fun _ _ _ hv => by
      simp only [List.mem_cons, List.mem_nil_iff, or_false, Prod.mk.injEq] at hv
      rw [hv.2.2]; exact hideAt_checkableA p) (fun _ h => nomatch h)
  | .idx i :: p => .list (fun v hv => by
      rcases List.mem_append.mp hv with h | h
      · rw [List.eq_of_mem_replicate h]; exact .any
      · rw [List.mem_singleton.mp h]; exact hideAt_checkableA p) (fun _ h => nomatch h)
  | .var _ :: _ | .up _ :: _ | .node :: _ | .own _ :: _ | .lands _ :: _ | .global :: _ => .any

theorem foldl_hide_checkableA : ∀ (ps : List (List Seg)) {S : Val}, S.CheckableA →
    (ps.foldl (fun acc p => Val.meet acc (hideAt p)) S).CheckableA
  | [], _, h => h
  | p :: ps, _, h => foldl_hide_checkableA ps (.meet h (hideAt_checkableA p))

/-- A schema the checker can read reads with its moves' sources hidden. -/
theorem withMoves_checkableA {ds : Decls} {r : Decls → Val → List Val} {S : Val} (h : S.CheckableA) :
    (ds.withMoves r S).CheckableA :=
  foldl_hide_checkableA _ h

/-- What meets a template the checker can read into a target is a term
it can read. -/
theorem putW_checkableA {t : Val} (ht : t.CheckableA) :
    ∀ (p : List Seg) {v u : Val}, v.putW p t = some u → u.CheckableA
  | [], v, u, h => by
    simp only [Val.putW, Option.some.injEq] at h
    exact h ▸ ht
  | s :: p, v, u, h => by
    simp only [Val.putW] at h
    split at h
    · split at h
      · rename_i k _ w _
        cases hw : w.putW p t with
        | none => rw [hw] at h; exact absurd h (by simp)
        | some u' =>
          rw [hw] at h
          simp only [Option.map_some, Option.some.injEq] at h
          rw [← h]
          refine .map (fun k' o v' hv => ?_) (fun _ hs => nomatch hs)
          simp only [List.mem_cons, List.mem_nil_iff, or_false, Prod.mk.injEq] at hv
          rw [hv.2.2]
          exact putW_checkableA ht p hw
      · exact absurd h (by simp)
    · split at h
      · split at h
        · rename_i i _ items _ _ w _
          cases hw : w.putW p t with
          | none => rw [hw] at h; exact absurd h (by simp)
          | some u' =>
            rw [hw] at h
            simp only [Option.map_some, Option.some.injEq] at h
            rw [← h]
            refine .list (fun x hx => ?_) (fun _ hs => nomatch hs)
            simp only [List.mem_map] at hx
            obtain ⟨e, -, rfl⟩ := hx
            split
            · exact putW_checkableA ht p hw
            · exact .any
        · exact absurd h (by simp)
      · exact absurd h (by simp)
    · exact absurd h (by simp)
termination_by p => p

theorem stepItems_checkableA {t : Val} (ht : t.CheckableA) {s : Seg} {p : List Seg} :
    ∀ j, j ∈ t.stepItems s p → j.1.CheckableA := by
  intro j hj
  cases ht
  case map fs spread closed hf hs =>
    unfold Val.stepItems at hj
    rw [List.mem_append] at hj
    rcases hj with hj | hj
    · split at hj
      · simp only [List.mem_map, List.mem_filter] at hj
        obtain ⟨⟨k', o', v'⟩, ⟨hm, -⟩, rfl⟩ := hj
        exact hf k' o' v' hm
      · simp at hj
    · simp only [List.mem_map, Option.mem_toList] at hj
      obtain ⟨sp, hsp, rfl⟩ := hj
      exact hs sp hsp
  case list items spread closed hi hs =>
    unfold Val.stepItems at hj
    rw [List.mem_append] at hj
    rcases hj with hj | hj
    · split at hj
      · simp only [List.mem_map, Option.mem_toList] at hj
        obtain ⟨w, hw, rfl⟩ := hj
        exact hi w (List.mem_of_getElem? hw)
      · simp at hj
    · simp only [List.mem_map, Option.mem_toList] at hj
      obtain ⟨sp, hsp, rfl⟩ := hj
      exact hs sp hsp
  case call f args hargs =>
    unfold Val.stepItems at hj
    split at hj
    next _ _ _ _ heq => cases heq
    next _ _ _ _ heq => cases heq
    next _ _ tmpl heq =>
      injection heq with _ ha
      subst ha
      simp only [List.mem_singleton] at hj
      rw [hj]; exact hargs tmpl (by simp)
    next _ _ tmpl heq =>
      injection heq with _ ha
      subst ha
      simp only [List.mem_singleton] at hj
      rw [hj]; exact hargs tmpl (by simp)
    next => simp at hj
  all_goals simp [Val.stepItems] at hj

theorem landLeaf_checkableA {t : Val} (ht : t.CheckableA) :
    ∀ (p : List Seg), (∀ u, u ∈ (landLeaf t p).1 → u.CheckableA) ∧
      (∀ j, j ∈ (landLeaf t p).2 → j.1.CheckableA)
  | [] => ⟨fun u hu => by simp only [landLeaf, List.mem_singleton] at hu; exact hu ▸ ht,
      fun _ h => by simp [landLeaf] at h⟩
  | _ :: _ => ⟨fun _ h => by simp [landLeaf] at h, stepItems_checkableA ht⟩

theorem landStep_checkableA {S : Val} (hS : S.CheckableA) {i : Val × List Seg}
    (hi : i.1.CheckableA) :
    (∀ u, u ∈ (landStep S i).1 → u.CheckableA) ∧ (∀ j, j ∈ (landStep S i).2 → j.1.CheckableA) := by
  unfold landStep
  split
  next a b heq =>
    rw [heq] at hi
    cases hi with
    | meet ha hb =>
      refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_cons, List.mem_nil_iff, or_false] at hj
      rcases hj with rfl | rfl
      · exact ha
      · exact hb
  next k v r heq =>
    rw [heq] at hi
    cases hi with
    | ride hv =>
      refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_singleton] at hj
      rw [hj]; exact hv
  next v t heq =>
    rw [heq] at hi
    cases hi with
    | link hv _ =>
      refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_singleton] at hj
      rw [hj]; exact hv
  next v heq =>
    rw [heq] at hi
    cases hi with
    | call ha =>
      refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_singleton] at hj
      rw [hj]; exact ha v (by simp)
  next =>
    refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
    simp only [List.mem_singleton] at hj
    rw [hj]; exact hS
  next x heq =>
    rw [heq] at hi
    cases hi with
    | call ha =>
      refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_singleton] at hj
      rw [hj]; exact ha x List.mem_cons_self
  next => exact landLeaf_checkableA hi i.2

/-- One step of reading what the document writes at a place leaves
terms the checker can read, where the schema and the bodies are such
terms. -/
theorem stepMembers_checkableA {t : Val} (ht : t.CheckableA) {s : Seg} {p : List Seg} :
    ∀ j, j ∈ t.stepMembers s p → j.1.CheckableA := by
  intro j hj
  unfold Val.stepMembers at hj
  split at hj
  · cases ht with
    | map hf _ =>
      simp only [List.mem_map, List.mem_filter] at hj
      obtain ⟨⟨k', o', v'⟩, ⟨hm, -⟩, rfl⟩ := hj
      exact hf k' o' v' hm
  · cases ht with
    | list hi _ =>
      simp only [List.mem_map, Option.mem_toList] at hj
      obtain ⟨w, hw, rfl⟩ := hj
      exact hi w (List.mem_of_getElem? hw)
  · simp at hj

theorem landStepAt_checkableA {ds : Decls} {S : Val} {tm : Bool} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) {i : Val × List Seg × List Seg} (hi : i.1.CheckableA) :
    (∀ u, u ∈ (ds.landStepAt S tm i).1 → u.CheckableA) ∧
      (∀ j, j ∈ (ds.landStepAt S tm i).2 → j.1.CheckableA) := by
  obtain ⟨t, pos, rest⟩ := i
  simp only at hi
  simp only [Decls.landStepAt]
  split
  · cases hi with
    | meet ha hb' =>
      refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_cons, List.mem_nil_iff, or_false] at hj
      rcases hj with rfl | rfl
      · exact ha
      · exact hb'
  · split
    · exact ⟨fun _ h => (nomatch h), fun _ h => (nomatch h)⟩
    · refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_singleton] at hj
      rw [hj]; exact hS
  · exact ⟨fun _ h => (nomatch h), fun j hj => by
      simp only [List.mem_singleton] at hj
      rw [hj]; exact .path⟩
  · exact ⟨fun _ h => (nomatch h), fun j hj => by
      simp only [List.mem_singleton] at hj
      rw [hj]; exact .path⟩
  · refine ⟨fun u hu => ?_, fun _ h => (nomatch h)⟩
    simp only [List.mem_singleton] at hu
    rw [hu]; exact hi
  · cases hi with
    | ride hv =>
      refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_singleton] at hj
      rw [hj]; exact hv
  · cases hi with
    | link hv _ =>
      refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_singleton] at hj
      rw [hj]; exact hv
  · refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
    simp only [List.mem_map, List.mem_filter] at hj
    obtain ⟨d, ⟨hd, -⟩, rfl⟩ := hj
    exact hb d hd
  · cases hi with
    | call ha =>
      refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
      simp only [List.mem_singleton] at hj
      rw [hj]; exact ha _ List.mem_cons_self
  · refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
    simp only [List.mem_map] at hj
    obtain ⟨w, hw, rfl⟩ := hj
    split at hw
    · exact stepItems_checkableA hi w hw
    · exact stepMembers_checkableA hi w hw

/-- What the document writes at a place, where the schema and the bodies
are terms the checker can read, is too. -/
theorem landingAt_checkableA {ds : Decls} {S : Val} {tm : Bool} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) :
    ∀ (n : ℕ) (items : List (Val × List Seg × List Seg)), (∀ i, i ∈ items → i.1.CheckableA) →
      ∀ u, u ∈ ds.landingAt S tm n items → u.CheckableA
  | 0, _, _, _, h => by simp [Decls.landingAt] at h
  | _ + 1, [], _, _, h => by simp [Decls.landingAt] at h
  | n + 1, i :: rest, hi, u, h => by
    have hs := landStepAt_checkableA (tm := tm) hb hS (hi i List.mem_cons_self)
    simp only [Decls.landingAt, List.mem_append] at h
    rcases h with h | h
    · exact hs.1 u h
    · refine landingAt_checkableA hb hS n _ (fun j hj => ?_) u h
      rw [List.mem_append] at hj
      rcases hj with hj | hj
      · exact hs.2 j hj
      · exact hi j (List.mem_cons_of_mem _ hj)

theorem written_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) {p : List Seg} : ∀ u, u ∈ ds.written S p → u.CheckableA :=
  landingAt_checkableA hb hS _ _ (fun i hi => by
    simp only [List.mem_singleton] at hi
    rw [hi]; exact hS)

theorem useBodies_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) : ∀ (u : Use) b, b ∈ ds.useBodies S u → b.CheckableA
  | .name n, b, h => by
    simp only [Decls.useBodies, List.mem_map, List.mem_filter] at h
    obtain ⟨d, ⟨hd, -⟩, rfl⟩ := h
    exact hb d hd
  | .place _, b, h => written_checkableA hb hS b h

/-- The data's terms met are a term the checker can read. -/
theorem dataLit_checkableA {j : Data} {rs : List (List Seg)} {w : Val} (h : dataLit j rs = some w) :
    w.CheckableA := by
  unfold dataLit at h
  split at h
  · exact nomatch h
  · next v vs hm =>
    simp only [Option.some.injEq] at h
    subst h
    have hall : ∀ x, x ∈ v :: vs → x.CheckableA := by
      intro x hx
      rw [← hm] at hx
      simp only [List.mem_filterMap, Option.map_eq_some_iff] at hx
      obtain ⟨_, _, _, _, rfl⟩ := hx
      exact Data.term_checkableA _
    have key : ∀ (l : List Val) (acc : Val), acc.CheckableA → (∀ x, x ∈ l → x.CheckableA) →
        (l.foldl .meet acc).CheckableA := by
      intro l
      induction l with
      | nil => intro acc ha _; exact ha
      | cons x xs ih =>
        intro acc ha hx
        exact ih _ (.meet ha (hx x List.mem_cons_self)) (fun y hy => hx y (List.mem_cons_of_mem _ hy))
    exact key vs v (hall v List.mem_cons_self) (fun x hx => hall x (List.mem_cons_of_mem _ hx))

theorem relKind_checkableA : relKind.CheckableA := by decide

/-- Declarations the checker can read can read with the relation kind
declared. -/
theorem Decls.withRel_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ d, d ∈ ds.withRel → d.2.CheckableA := by
  intro d hd
  simp only [Decls.withRel, List.mem_append, List.mem_singleton] at hd
  rcases hd with hd | rfl
  · exact hb d hd
  · exact relKind_checkableA

/-- The verdict of a document with paths whose sources are read in: the
document prepared (`Decls.prepared`), the relation kind declared, its
relative paths placed, the sources its moves read hidden, its links'
templates met into their targets and its spreads read at each member,
the verdict of the document whose paths are absolute. The error class
reads a spread at the members the schema's own tree holds, and the
others at those of the tree the data reads in, so that a member the
data alone supplies makes the document `invalid`, never an `error`. -/
def VetL (m : Mode) (ds : Decls) (S : Val) (j : Data) (v : Verdict) : Prop :=
  VetA m (ds.preparedS S).1 (ds.preparedS S).2 (ds.preparedD S j).1 (ds.preparedD S j).2 j v

/-- The verdict of a document with paths whose sources are read in,
computed. -/
def vetL (m : Mode) (ds : Decls) (S : Val) (j : Data) : Verdict :=
  vetA m (ds.preparedS S).1 (ds.preparedS S).2 (ds.preparedD S j).1 (ds.preparedD S j).2 j

/-- The verdict of a document with paths: the document with the sources
it loads read in where it loads them (`Decls.loaded`), and its verdict
as `VetL` gives it; an `error` where a load is left the reading couldn't
make (`Decls.loadsLeft`), wherever it stands, since both ports read
every load before anything else reads the document, so a selection
that leaves the load's arm out doesn't excuse it; an `error` where a
spread's template holds a preference clash as written, and where the
document holds a cycle (`Decls.unread`, rulings 90 and 139); and
`invalid` where the data closes one (`Decls.cyclicD`). -/
def VetP (m : Mode) (ds : Decls) (S : Val) (j : Data) (v : Verdict) : Prop :=
  if ds.unread S then v = .error
  else ∃ w, VetL m (ds.loaded S).1 (ds.loaded S).2 j w ∧
    v = w.closing ((ds.loaded S).1.cyclicD (ds.loaded S).2 j)

/-- The verdict with paths, computed. -/
def vetP (m : Mode) (ds : Decls) (S : Val) (j : Data) : Verdict :=
  if ds.unread S then .error
  else (vetL m (ds.loaded S).1 (ds.loaded S).2 j).closing ((ds.loaded S).1.cyclicD (ds.loaded S).2 j)

/-! ## Paths read as names keep a term checkable -/

theorem mem_ptaFields {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ ptaFields fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.pathsToAliases :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_ptaPairs {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ ptaPairs ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.pathsToAliases ∧ r = r₀.pathsToAliases :=
  mem_mapPairs rfl fun _ _ _ => rfl

theorem mem_ptaItems {items : List Val} {w : Val} :
    w ∈ ptaItems items ↔ ∃ v, v ∈ items ∧ w = v.pathsToAliases :=
  mem_mapItems rfl fun _ _ => rfl

theorem ptaSpread_eq {spread : Option Val} {t : Val} :
    ptaSpread spread = some t ↔ ∃ s, spread = some s ∧ t = s.pathsToAliases :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_ptaCovers {cs : List Cover} {c' : Cover} :
    c' ∈ ptaCovers cs ↔ ∃ c, c ∈ cs ∧ c' = (ptaSpread c.1, ptaSpread c.2.1, ptaSpread c.2.2) := by
  induction cs with
  | nil => simp [ptaCovers]
  | cons c cs ih =>
    obtain ⟨a, k, m⟩ := c
    simp only [ptaCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨d, hd, rfl⟩)
      · exact ⟨(a, k, m), .inl rfl, rfl⟩
      · exact ⟨d, .inr hd, rfl⟩
    · rintro ⟨d, rfl | hd, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨d, hd, rfl⟩

theorem mem_ptaArms {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ ptaArms arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.pathsToAliases :=
  mem_mapArms rfl fun _ _ _ => rfl

/-- A term the checker can read, its paths read as names, is one it can read. -/
theorem ptaCall_checkableA {f : Fn} {args : List Val}
    (h : ∀ a, a ∈ args → a.pathsToAliases.CheckableA) : ∀ w, w ∈ ptaCall f args → w.CheckableA := by
  intro w hw
  unfold ptaCall at hw
  split at hw
  · split at hw <;> (simp only [List.mem_singleton] at hw; subst hw)
    · exact .ride (h _ (List.mem_singleton.mpr rfl))
    · exact h _ (List.mem_singleton.mpr rfl)
  · exact nomatch hw
  · rcases List.mem_cons.mp hw with rfl | hw
    · exact h _ (List.mem_cons.mpr (.inl rfl))
    · obtain ⟨a, ha, rfl⟩ := mem_ptaItems.mp hw
      exact h a (List.mem_cons.mpr (.inr ha))

theorem pathsToAliases_checkableA {v : Val} (h : v.CheckableA) : v.pathsToAliases.CheckableA := by
  induction h with
  | len _ ih => exact .len ih
  | @map fs spread closed _ _ ihf ihs =>
    refine .map ?_ ?_
    · intro k o w hm
      obtain ⟨v, hv, rfl⟩ := mem_ptaFields.mp hm
      exact ihf k o v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := ptaSpread_eq.mp ht
      exact ihs s hs
  | @list items spread closed _ _ ihi ihs =>
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, rfl⟩ := mem_ptaItems.mp hm
      exact ihi v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := ptaSpread_eq.mp ht
      exact ihs s hs
  | @or arms _ ih =>
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_ptaArms.mp hm
    exact ih r a ha
  | pref _ ih => exact .pref ih
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | meet _ _ iha ihb => exact .meet iha ihb
  | path => simp only [Val.pathsToAliases]; split <;> constructor
  | @nof n cs _ _ ihn ihcs =>
    refine .nof ihn fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_ptaItems.mp hm
    exact ihcs c hc
  | @call f args _ ih => exact .call (ptaCall_checkableA ih)
  | must _ ih => exact .must ih
  | @when c t e _ _ _ ihc iht ihe =>
    refine .when ihc iht fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := ptaSpread_eq.mp he
    exact ihe s hs
  | contains _ _ ihc ihn => exact .contains ihc ihn
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    refine .rest iht ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_ptaCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := ptaSpread_eq.mp hv
      exact ih1 c hc s hs
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_ptaCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := ptaSpread_eq.mp hv
      exact ih2 c hc s hs
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_ptaCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := ptaSpread_eq.mp hv
      exact ih3 c hc s hs
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_ptaPairs.mp hm
      exact ihp p₀ r₀ hm₀
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_ptaPairs.mp hm
      exact ihr p₀ r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := ptaSpread_eq.mp he
      exact ihd e₀ he₀
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_ptaPairs.mp hm
      exact ihp p₀ r₀ hm₀
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_ptaPairs.mp hm
      exact ihr p₀ r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := ptaSpread_eq.mp he
      exact ihd e₀ he₀
  | _ => simp only [Val.pathsToAliases]; (constructor <;> assumption)

/-! ## Paths read as data keep a term checkable -/

/-- A pair is in a list of pairs mapped by one function on the patterns
and another on the results exactly where it is the image of a pair of
the list. -/
theorem mem_mapPairs2 {f h : Val → Val} {g : List (Val × Val) → List (Val × Val)} (h0 : g [] = [])
    (h1 : ∀ p r ps, g ((p, r) :: ps) = (f p, h r) :: g ps) {p r : Val} :
    ∀ {ps : List (Val × Val)}, (p, r) ∈ g ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = f p₀ ∧ r = h r₀
  | [] => by rw [h0]; exact ⟨nofun, fun ⟨_, _, hm, _⟩ => nomatch hm⟩
  | (p', r') :: ps => by
    rw [h1, List.mem_cons, mem_mapPairs2 h0 h1]
    constructor
    · rintro (hm | ⟨p₀, r₀, hm, rfl, rfl⟩)
      · cases hm; exact ⟨p', r', List.mem_cons_self, rfl, rfl⟩
      · exact ⟨p₀, r₀, List.mem_cons_of_mem _ hm, rfl, rfl⟩
    · rintro ⟨p₀, r₀, hm, rfl, rfl⟩
      rcases List.mem_cons.mp hm with hm | hm
      · cases hm; exact .inl rfl
      · exact .inr ⟨p₀, r₀, hm, rfl, rfl⟩

theorem mem_drFields {d : Bool} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ drFields d fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.dataRefs d :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_drPairs {d : Bool} {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ drPairs d ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.dataRefs true ∧ r = r₀.dataRefs d :=
  mem_mapPairs2 rfl fun _ _ _ => rfl

theorem mem_drItems {d : Bool} {items : List Val} {w : Val} :
    w ∈ drItems d items ↔ ∃ v, v ∈ items ∧ w = v.dataRefs d :=
  mem_mapItems rfl fun _ _ => rfl

theorem drSpread_eq {d : Bool} {spread : Option Val} {t : Val} :
    drSpread d spread = some t ↔ ∃ s, spread = some s ∧ t = s.dataRefs d :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_drCovers {d : Bool} {cs : List Cover} {c' : Cover} :
    c' ∈ drCovers d cs ↔ ∃ c, c ∈ cs ∧ c' = (drSpread d c.1, drSpread d c.2.1, drSpread d c.2.2) := by
  induction cs with
  | nil => simp [drCovers]
  | cons c cs ih =>
    obtain ⟨a, k, m⟩ := c
    simp only [drCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨e, he, rfl⟩)
      · exact ⟨(a, k, m), .inl rfl, rfl⟩
      · exact ⟨e, .inr he, rfl⟩
    · rintro ⟨e, rfl | he, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨e, he, rfl⟩

theorem mem_drArms {d : Bool} {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ drArms d arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.dataRefs d :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem drCall_checkableA {f : Fn} {args : List Val} (ha : ∀ a, a ∈ args → a.CheckableA)
    (h : ∀ a, a ∈ args → ∀ d, (a.dataRefs d).CheckableA) (d : Bool) :
    ∀ w, w ∈ drCall d f args → w.CheckableA := by
  intro w hw
  unfold drCall at hw
  split at hw
  · exact ha w hw
  · exact nomatch hw
  · rcases List.mem_cons.mp hw with rfl | hw
    · exact h _ (List.mem_cons.mpr (.inl rfl)) _
    · obtain ⟨a, ha', rfl⟩ := mem_drItems.mp hw
      exact h a (List.mem_cons.mpr (.inr ha')) d

/-- A term the checker can read, its paths read as data, is one it can read. -/
theorem dataRefs_checkableA {v : Val} (h : v.CheckableA) : ∀ d, (v.dataRefs d).CheckableA := by
  induction h with
  | len _ ih => exact fun d => .len (ih d)
  | @map fs spread closed _ _ ihf ihs =>
    intro d
    refine .map ?_ ?_
    · intro k o w hm
      obtain ⟨v, hv, rfl⟩ := mem_drFields.mp hm
      exact ihf k o v hv d
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := drSpread_eq.mp ht
      exact ihs s hs d
  | @list items spread closed _ _ ihi ihs =>
    intro d
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, rfl⟩ := mem_drItems.mp hm
      exact ihi v hv d
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := drSpread_eq.mp ht
      exact ihs s hs d
  | @or arms _ ih =>
    intro d
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_drArms.mp hm
    exact ih r a ha d
  | pref _ ih => exact fun d => .pref (ih d)
  | ride _ ih => exact fun d => .ride (ih d)
  | link _ ht ih _ => exact fun d => .link (ih d) ht
  | meet _ _ iha ihb => exact fun d => .meet (iha d) (ihb d)
  | path => intro d; simp only [Val.dataRefs]; split <;> constructor
  | @nof n cs _ _ ihn ihcs =>
    intro d
    refine .nof (ihn d) fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_drItems.mp hm
    exact ihcs c hc d
  | @call f args ha ih => exact fun d => .call (drCall_checkableA ha ih d)
  | must _ ih => exact fun d => .must (ih d)
  | @when c t e _ _ _ ihc iht ihe =>
    intro d
    refine .when (ihc d) (iht d) fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := drSpread_eq.mp he
    exact ihe s hs d
  | contains _ _ ihc ihn => exact fun d => .contains (ihc d) (ihn d)
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    intro d
    refine .rest (iht d) ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_drCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := drSpread_eq.mp hv
      exact ih1 c hc s hs d
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_drCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := drSpread_eq.mp hv
      exact ih2 c hc s hs d
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_drCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := drSpread_eq.mp hv
      exact ih3 c hc s hs d
  | @selectKey arms e _ _ _ ihp ihr ihd =>
    intro d
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e' he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_drPairs.mp hm
      exact ihp p₀ r₀ hm₀ true
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_drPairs.mp hm
      exact ihr p₀ r₀ hm₀ d
    · obtain ⟨e₀, he₀, rfl⟩ := drSpread_eq.mp he
      exact ihd e₀ he₀ d
  | @selectLit sc arms e _ _ _ ihp ihr ihd =>
    intro d
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e' he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_drPairs.mp hm
      exact ihp p₀ r₀ hm₀ true
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_drPairs.mp hm
      exact ihr p₀ r₀ hm₀ d
    · obtain ⟨e₀, he₀, rfl⟩ := drSpread_eq.mp he
      exact ihd e₀ he₀ d
  | _ => intro d; simp only [Val.dataRefs]; (constructor <;> assumption)

/-- A term the checker can read, its paths read as names, is one it can read. -/
theorem named_checkableA {v : Val} (h : v.CheckableA) : v.named.CheckableA :=
  pathsToAliases_checkableA (dataRefs_checkableA h false)

/-! ## Keys read at a position keep a term checkable -/

theorem keyUpIn_checkableA (pos : List Step) (n : ℤ) : (keyUpIn pos n).CheckableA := by
  unfold keyUpIn
  split
  · exact .lit
  · split
    · exact .lit
    · split
      · exact .key
      · exact .keyUp
    · exact .keyUp

theorem mem_keysInFields {pos : List Step} {top : Bool} :
    ∀ {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val},
    (k, o, w) ∈ keysInFields pos top fs → ∃ v, (k, o, v) ∈ fs ∧ w = v.keysIn (pos ++ [.seg (.key k)]) top
  | [], _, _, _, h => nomatch h
  | (k', o', v') :: fs, k, o, w, h => by
    simp only [keysInFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl, rfl⟩ | h
    · exact ⟨v', List.mem_cons_self, rfl⟩
    · obtain ⟨v, hv, rfl⟩ := mem_keysInFields h
      exact ⟨v, List.mem_cons_of_mem _ hv, rfl⟩

theorem mem_keysInElems {pos : List Step} {top : Bool} :
    ∀ {known : Bool} {i : ℕ} {vs : List Val} {w : Val},
    w ∈ keysInElems pos top known i vs → ∃ v, v ∈ vs ∧ ∃ pos' top', w = v.keysIn pos' top'
  | _, _, [], _, h => nomatch h
  | known, i, v' :: vs, w, h => by
    simp only [keysInElems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v', List.mem_cons_self, _, _, rfl⟩
    · obtain ⟨v, hv, pos', top', rfl⟩ := mem_keysInElems h
      exact ⟨v, List.mem_cons_of_mem _ hv, pos', top', rfl⟩

theorem mem_keysInItems {pos : List Step} {top : Bool} : ∀ {vs : List Val} {w : Val},
    w ∈ keysInItems pos top vs → ∃ v, v ∈ vs ∧ w = v.keysIn pos top :=
  Iff.mp (mem_mapItems rfl fun _ _ => rfl)

theorem mem_keysInHead {pos : List Step} {top : Bool} : ∀ {vs : List Val} {w : Val},
    w ∈ keysInHead pos top vs → w ∈ vs ∨ ∃ v, v ∈ vs ∧ w = v.keysIn pos top
  | [], _, h => nomatch h
  | v' :: vs, w, h => by
    simp only [keysInHead, List.mem_cons] at h
    rcases h with rfl | h
    · exact .inr ⟨v', List.mem_cons_self, rfl⟩
    · exact .inl (List.mem_cons_of_mem _ h)

theorem keysInSpread_some {pos : List Step} {top : Bool} : ∀ {sp : Option Val} {w : Val},
    keysInSpread pos top sp = some w → ∃ s, sp = some s ∧ w = s.keysIn pos top
  | none, _, h => nomatch h
  | some s, _, h => by simp only [keysInSpread, Option.some.injEq] at h; exact ⟨s, rfl, h.symm⟩

theorem mem_keysInArms {pos : List Step} {top : Bool} {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ keysInArms pos top arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.keysIn pos top :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem mem_keysInPairs {pos : List Step} {top : Bool} {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ keysInPairs pos top ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.keysIn pos top ∧ r = r₀.keysIn pos top :=
  mem_mapPairs rfl fun _ _ _ => rfl

/-- A term the checker can read, its keys read at a position, is one it can read. -/
theorem keysIn_checkableA {v : Val} (h : v.CheckableA) : ∀ pos top, (v.keysIn pos top).CheckableA := by
  induction h with
  | len _ ih => exact fun pos top => .len (ih pos top)
  | @map fs spread closed _ _ ihf ihs =>
    intro pos top
    refine .map ?_ ?_
    · intro k o w hm
      obtain ⟨v, hv, rfl⟩ := mem_keysInFields hm
      exact ihf k o v hv _ _
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := keysInSpread_some ht
      exact ihs s hs _ _
  | @list items spread closed _ _ ihi ihs =>
    intro pos top
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, pos', top', rfl⟩ := mem_keysInElems hm
      exact ihi v hv _ _
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := keysInSpread_some ht
      exact ihs s hs _ _
  | @or arms _ ih =>
    intro pos top
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_keysInArms.mp hm
    exact ih r a ha _ _
  | pref _ ih => exact fun pos top => .pref (ih pos top)
  | ride _ ih => exact fun pos top => .ride (ih pos top)
  | link _ ht ih _ => exact fun pos top => .link (ih pos top) ht
  | meet _ _ iha ihb => exact fun pos top => .meet (iha pos top) (ihb pos top)
  | @nof n cs _ _ ihn ihcs =>
    intro pos top
    refine .nof (ihn pos top) fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_keysInItems hm
    exact ihcs c hc _ _
  | @call f args ha ih =>
    intro pos top
    cases f
    all_goals simp only [Val.keysIn]
    all_goals first
      | (split
         · exact indexAt_checkableA _ ha
         · exact indexIn_checkableA _ ha)
      | (refine .call fun w hw => ?_
         first
           | (rcases mem_keysInHead hw with h | ⟨a, ha', rfl⟩
              · exact ha w h
              · exact ih a ha' _ _)
           | (obtain ⟨a, ha', rfl⟩ := mem_keysInItems hw
              exact ih a ha' _ _))
  | must _ ih => exact fun pos top => .must (ih pos top)
  | @when c t e _ _ _ ihc iht ihe =>
    intro pos top
    refine .when (ihc pos top) (iht pos top) fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := keysInSpread_some he
    exact ihe s hs _ _
  | contains _ _ ihc ihn => exact fun pos top => .contains (ihc pos top) (ihn pos top)
  | @rest t cs ht h1 h2 h3 _ _ _ _ => intro pos top; simp only [Val.keysIn]; exact .rest ht h1 h2 h3
  | keyUp =>
    intro pos top
    simp only [Val.keysIn]
    split
    · exact keyUpAt_checkableA _ _
    · exact keyUpIn_checkableA _ _
  | @selectKey arms e _ _ _ ihp ihr ihd =>
    intro pos top
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e' he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_keysInPairs.mp hm
      exact ihp p₀ r₀ hm₀ _ _
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_keysInPairs.mp hm
      exact ihr p₀ r₀ hm₀ _ _
    · obtain ⟨e₀, he₀, rfl⟩ := keysInSpread_some he
      exact ihd e₀ he₀ _ _
  | @selectLit sc arms e _ _ _ ihp ihr ihd =>
    intro pos top
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e' he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_keysInPairs.mp hm
      exact ihp p₀ r₀ hm₀ _ _
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_keysInPairs.mp hm
      exact ihr p₀ r₀ hm₀ _ _
    · obtain ⟨e₀, he₀, rfl⟩ := keysInSpread_some he
      exact ihd e₀ he₀ _ _
  | _ => intro pos top; simp only [Val.keysIn]; (constructor <;> assumption)

/-! ## Placing keeps a term checkable -/

theorem mem_plFields {pos : List Seg} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ plFields pos fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.placed (pos ++ [.key k]) := by
  induction fs with
  | nil => simp [plFields]
  | cons f fs ih =>
    obtain ⟨k', o', v'⟩ := f
    simp only [plFields, List.mem_cons, Prod.mk.injEq, ih]
    constructor
    · rintro (⟨rfl, rfl, rfl⟩ | ⟨v, hm, rfl⟩)
      · exact ⟨v', Or.inl ⟨rfl, rfl, rfl⟩, rfl⟩
      · exact ⟨v, Or.inr hm, rfl⟩
    · rintro ⟨v, ⟨rfl, rfl, rfl⟩ | hm, rfl⟩
      · exact Or.inl ⟨rfl, rfl, rfl⟩
      · exact Or.inr ⟨v, hm, rfl⟩

theorem mem_plElems {pos : List Seg} : ∀ {i : ℕ} {items : List Val} {w : Val},
    w ∈ plElems pos i items → ∃ v, v ∈ items ∧ ∃ j, w = v.placed (pos ++ [.idx j])
  | _, [], _, h => by simp [plElems] at h
  | i, v :: vs, w, h => by
    simp only [plElems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, List.mem_cons_self, i, rfl⟩
    · obtain ⟨u, hu, j, rfl⟩ := mem_plElems h
      exact ⟨u, List.mem_cons_of_mem _ hu, j, rfl⟩

theorem mem_plItems {pos : List Seg} {items : List Val} {w : Val} :
    w ∈ plItems pos items ↔ ∃ v, v ∈ items ∧ w = v.placed pos :=
  mem_mapItems rfl fun _ _ => rfl

theorem mem_plKeyRest {pos : List Seg} : ∀ {vs : List Val} {w : Val},
    w ∈ plKeyRest pos vs → ∃ v, v ∈ vs ∧ ((∃ q, w = v.placed q) ∨ w = v)
  | [], _, h => by simp [plKeyRest] at h
  | k :: ks, w, h => by
    simp only [plKeyRest, List.mem_cons] at h
    rcases h with h | h
    · split at h
      · exact ⟨k, List.mem_cons_self, .inr h⟩
      · exact ⟨k, List.mem_cons_self, .inl ⟨_, h⟩⟩
    · exact ⟨w, List.mem_cons_of_mem _ h, .inr rfl⟩

theorem mem_plKey {pos : List Seg} : ∀ {vs : List Val} {w : Val},
    w ∈ plKey pos vs → ∃ v, v ∈ vs ∧ ((∃ q, w = v.placed q) ∨ w = v)
  | [], _, h => by simp [plKey] at h
  | t :: ks, w, h => by
    simp only [plKey, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨_, List.mem_cons_self, .inr rfl⟩
    · obtain ⟨u, hu, hw⟩ := mem_plKeyRest h
      exact ⟨u, List.mem_cons_of_mem _ hu, hw⟩

theorem mem_plArgs {pos : List Seg} {f : Fn} : ∀ {args : List Val} {w : Val},
    w ∈ plArgs pos f args → ∃ v, v ∈ args ∧ ((∃ q, w = v.placed q) ∨ w = v)
  | [], _, h => by simp [plArgs] at h
  | v :: vs, w, h => by
    simp only [plArgs, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, List.mem_cons_self, .inl ⟨_, rfl⟩⟩
    · split at h
      · obtain ⟨u, hu, hw⟩ := mem_plKey h
        exact ⟨u, List.mem_cons_of_mem _ hu, hw⟩
      · split at h
        · exact ⟨w, List.mem_cons_of_mem _ h, .inr rfl⟩
        · obtain ⟨u, hu, hw⟩ := mem_plArgs h
          exact ⟨u, List.mem_cons_of_mem _ hu, hw⟩

theorem mem_plPairs {pos : List Seg} {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ plPairs pos ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.placed pos ∧ r = r₀.placed pos :=
  mem_mapPairs rfl fun _ _ _ => rfl

theorem plSpread_eq {pos : List Seg} {spread : Option Val} {t : Val} :
    plSpread pos spread = some t ↔ ∃ s, spread = some s ∧ t = s.placed pos :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_plCovers {pos : List Seg} {cs : List Cover} {c' : Cover} :
    c' ∈ plCovers pos cs ↔ ∃ c, c ∈ cs ∧ c' = (plSpread pos c.1, plSpread pos c.2.1, plSpread pos c.2.2) := by
  induction cs with
  | nil => simp [plCovers]
  | cons c cs ih =>
    obtain ⟨a, k, m⟩ := c
    simp only [plCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨d, hd, rfl⟩)
      · exact ⟨(a, k, m), .inl rfl, rfl⟩
      · exact ⟨d, .inr hd, rfl⟩
    · rintro ⟨d, rfl | hd, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨d, hd, rfl⟩

theorem mem_plArms {pos : List Seg} {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ plArms pos arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.placed pos :=
  mem_mapArms rfl fun _ _ _ => rfl

/-- A term the checker can read, its relative paths placed, is one it
can read. -/
theorem plBare_checkableA {pos : List Seg} {spread : Option Val} (hs : ∀ s, spread = some s → s.CheckableA) :
    ∀ s, plBare pos spread = some s → s.CheckableA := by
  intro s h
  unfold plBare at h
  split at h
  · injection h with h
    subst h
    exact .path
  · exact hs s h

theorem placed_checkableA {v : Val} (h : v.CheckableA) : ∀ pos, (v.placed pos).CheckableA := by
  induction h with
  | len _ ih => intro pos; exact .len (ih pos)
  | @map fs spread closed _ hs ihf _ =>
    intro pos
    refine .map ?_ (plBare_checkableA hs)
    intro k o w hm
    obtain ⟨v, hv, rfl⟩ := mem_plFields.mp hm
    exact ihf k o v hv _
  | @list items spread closed _ hs ihi _ =>
    intro pos
    refine .list ?_ (plBare_checkableA hs)
    intro w hm
    obtain ⟨v, hv, j, rfl⟩ := mem_plElems hm
    exact ihi v hv _
  | @or arms _ ih =>
    intro pos
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_plArms.mp hm
    exact ih r a ha pos
  | pref _ ih => intro pos; exact .pref (ih pos)
  | ride _ ih => intro pos; exact .ride (ih pos)
  | link _ ht ih _ => intro pos; exact .link (ih pos) ht
  | meet _ _ iha ihb => intro pos; exact .meet (iha pos) (ihb pos)
  | @path p =>
    intro pos
    match p with
    | .up n :: q =>
      simp only [Val.placed]
      split <;> exact .path
    | [] => exact .path
    | .key _ :: _ => exact .path
    | .idx _ :: _ => exact .path
    | .var _ :: _ => exact .path
    | .node :: _ => exact .path
    | .own _ :: _ => exact .path
    | .lands _ :: _ => exact .path
    | .global :: _ => exact .path
  | @nof n cs _ _ ihn ihcs =>
    intro pos
    refine .nof (ihn pos) fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_plItems.mp hm
    exact ihcs c hc pos
  | @call f args hargs ih =>
    intro pos
    refine .call fun w hm => ?_
    obtain ⟨a, ha, ⟨q, hw⟩ | hw⟩ := mem_plArgs hm
    · rw [hw]; exact ih a ha q
    · rw [hw]; exact hargs a ha
  | must _ ih => intro pos; exact .must (ih pos)
  | @when c t e _ _ _ ihc iht ihe =>
    intro pos
    refine .when (ihc pos) (iht pos) fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := plSpread_eq.mp he
    exact ihe s hs pos
  | contains _ _ ihc ihn => intro pos; exact .contains (ihc pos) (ihn pos)
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    intro pos
    refine .rest (iht pos) ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_plCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := plSpread_eq.mp hv
      exact ih1 c hc s hs pos
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_plCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := plSpread_eq.mp hv
      exact ih2 c hc s hs pos
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_plCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := plSpread_eq.mp hv
      exact ih3 c hc s hs pos
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    intro pos
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_plPairs.mp hm
      exact ihp p₀ r₀ hm₀ pos
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_plPairs.mp hm
      exact ihr p₀ r₀ hm₀ pos
    · obtain ⟨e₀, he₀, rfl⟩ := plSpread_eq.mp he
      exact ihd e₀ he₀ pos
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    intro pos
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_plPairs.mp hm
      exact ihp p₀ r₀ hm₀ pos
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_plPairs.mp hm
      exact ihr p₀ r₀ hm₀ pos
    · obtain ⟨e₀, he₀, rfl⟩ := plSpread_eq.mp he
      exact ihd e₀ he₀ pos
  | _ => intro pos; simp only [Val.placed]; (constructor <;> assumption)

theorem mem_mlFields {ld : String → Bool → Option Val} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ mlFields ld fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.mapLoads ld :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_mlPairs {ld : String → Bool → Option Val} {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ mlPairs ld ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.mapLoads ld ∧ r = r₀.mapLoads ld :=
  mem_mapPairs rfl fun _ _ _ => rfl

theorem mem_mlItems {ld : String → Bool → Option Val} {items : List Val} {w : Val} :
    w ∈ mlItems ld items ↔ ∃ v, v ∈ items ∧ w = v.mapLoads ld :=
  mem_mapItems rfl fun _ _ => rfl

theorem mlSpread_eq {ld : String → Bool → Option Val} {spread : Option Val} {t : Val} :
    mlSpread ld spread = some t ↔ ∃ s, spread = some s ∧ t = s.mapLoads ld :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_mlCovers {ld : String → Bool → Option Val} {cs : List Cover} {c' : Cover} :
    c' ∈ mlCovers ld cs ↔ ∃ c, c ∈ cs ∧ c' = (mlSpread ld c.1, mlSpread ld c.2.1, mlSpread ld c.2.2) := by
  induction cs with
  | nil => simp [mlCovers]
  | cons c cs ih =>
    obtain ⟨a, k, m⟩ := c
    simp only [mlCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨d, hd, rfl⟩)
      · exact ⟨(a, k, m), .inl rfl, rfl⟩
      · exact ⟨d, .inr hd, rfl⟩
    · rintro ⟨d, rfl | hd, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨d, hd, rfl⟩

theorem mem_mlArms {ld : String → Bool → Option Val} {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ mlArms ld arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.mapLoads ld :=
  mem_mapArms rfl fun _ _ _ => rfl

/-- A term the checker can read, its paths read as names, is one it can read. -/
theorem mapLoads_checkableA {ld : String → Bool → Option Val} (hk : ∀ p b w, ld p b = some w → w.CheckableA)
    {v : Val} (h : v.CheckableA) : (v.mapLoads ld).CheckableA := by
  induction h with
  | len _ ih => exact .len ih
  | @map fs spread closed _ _ ihf ihs =>
    refine .map ?_ ?_
    · intro k o w hm
      obtain ⟨v, hv, rfl⟩ := mem_mlFields.mp hm
      exact ihf k o v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := mlSpread_eq.mp ht
      exact ihs s hs
  | @list items spread closed _ _ ihi ihs =>
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, rfl⟩ := mem_mlItems.mp hm
      exact ihi v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := mlSpread_eq.mp ht
      exact ihs s hs
  | @or arms _ ih =>
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_mlArms.mp hm
    exact ih r a ha
  | pref _ ih => exact .pref ih
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | meet _ _ iha ihb => exact .meet iha ihb
  | @nof n cs _ _ ihn ihcs =>
    refine .nof ihn fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_mlItems.mp hm
    exact ihcs c hc
  | @call f args hargs ih =>
    simp only [Val.mapLoads]
    split
    · next p _ =>
      cases hkp : ld p (plainLoad args) with
      | none => exact .call hargs
      | some w => exact hk p _ w hkp
    · refine .call fun w hm => ?_
      obtain ⟨a, ha, rfl⟩ := mem_mlItems.mp hm
      exact ih a ha
  | must _ ih => exact .must ih
  | @when c t e _ _ _ ihc iht ihe =>
    refine .when ihc iht fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := mlSpread_eq.mp he
    exact ihe s hs
  | contains _ _ ihc ihn => exact .contains ihc ihn
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    refine .rest iht ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_mlCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := mlSpread_eq.mp hv
      exact ih1 c hc s hs
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_mlCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := mlSpread_eq.mp hv
      exact ih2 c hc s hs
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_mlCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := mlSpread_eq.mp hv
      exact ih3 c hc s hs
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_mlPairs.mp hm
      exact ihp p₀ r₀ hm₀
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_mlPairs.mp hm
      exact ihr p₀ r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := mlSpread_eq.mp he
      exact ihd e₀ he₀
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_mlPairs.mp hm
      exact ihp p₀ r₀ hm₀
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_mlPairs.mp hm
      exact ihr p₀ r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := mlSpread_eq.mp he
      exact ihd e₀ he₀
  | _ => simp only [Val.mapLoads]; (constructor <;> assumption)

theorem Decls.source?_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) {q : String} {w : Val}
    (h : ds.source? q = some w) : w.CheckableA := by
  simp only [Decls.source?, Option.map_eq_some_iff] at h
  obtain ⟨d, hd, rfl⟩ := h
  exact hb d (List.mem_of_find?_eq_some hd)

theorem mapLoadsTop_checkableA {kt k : String → Bool → Option Val}
    (hkt : ∀ p b w, kt p b = some w → w.CheckableA) (hk : ∀ p b w, k p b = some w → w.CheckableA)
    {v : Val} (h : v.CheckableA) : (v.mapLoadsTop kt k).CheckableA := by
  have h0 := h
  induction h with
  | meet ha hb iha ihb =>
    simp only [Val.mapLoadsTop]
    exact .meet (iha ha) (ihb hb)
  | _ =>
    simp only [Val.mapLoadsTop]
    first
      | exact mapLoads_checkableA hk h0
      | (split
         · exact mapLoads_checkableA hkt h0
         · exact mapLoads_checkableA hk h0)

theorem mem_ulFields {ld : String → Bool → Option Val} {fs : List (String × Bool × Val)} {k : String} {o : Bool}
    {w : Val} : (k, o, w) ∈ ulFields ld fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.unlanded ld :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_ulItems {ld : String → Bool → Option Val} {items : List Val} {w : Val} :
    w ∈ ulItems ld items ↔ ∃ v, v ∈ items ∧ w = v.unlanded ld :=
  mem_mapItems rfl fun _ _ => rfl

theorem mem_ulArms {ld : String → Bool → Option Val} {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ ulArms ld arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.unlanded ld :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem unlanded_checkableA {ld : String → Bool → Option Val} (hk : ∀ p b w, ld p b = some w → w.CheckableA)
    {v : Val} (h : v.CheckableA) : (v.unlanded ld).CheckableA := by
  have h0 := h
  induction h with
  | @map fs spread closed hf hs ihf _ =>
    refine .map ?_ ?_
    · intro k o w hm
      obtain ⟨v, hv, rfl⟩ := mem_ulFields.mp hm
      exact ihf k o v hv (hf k o v hv)
    · intro t ht
      obtain ⟨s, hs', rfl⟩ := mlSpread_eq.mp ht
      exact mapLoads_checkableA hk (hs s hs')
  | @list items spread closed hi hs ihi _ =>
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, rfl⟩ := mem_ulItems.mp hm
      exact ihi v hv (hi v hv)
    · intro t ht
      obtain ⟨s, hs', rfl⟩ := mlSpread_eq.mp ht
      exact mapLoads_checkableA hk (hs s hs')
  | @or arms ha ih =>
    refine .or fun r b hm => ?_
    obtain ⟨a, ha', rfl⟩ := mem_ulArms.mp hm
    exact ih r a ha' (ha r a ha')
  | pref ha ih => exact .pref (ih ha)
  | ride hv ih => exact .ride (ih hv)
  | link hv ht ih _ => exact .link (ih hv) ht
  | meet ha hb iha ihb => exact .meet (iha ha) (ihb hb)
  | @call f args _ _ =>
    by_cases hf : f = .load
    · subst hf
      exact h0
    · have he : (Val.call f args).unlanded ld = (Val.call f args).mapLoads ld := by
        cases f <;> first | exact absurd rfl hf | rfl
      rw [he]
      exact mapLoads_checkableA hk h0
  | _ => exact mapLoads_checkableA hk h0

theorem mem_raFields {d : Option ℕ} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ raFields d fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.rootAt d :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_raPairs {d : Option ℕ} {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ raPairs d ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.rootAt d ∧ r = r₀.rootAt d :=
  mem_mapPairs rfl fun _ _ _ => rfl

theorem mem_raItems {d : Option ℕ} {items : List Val} {w : Val} :
    w ∈ raItems d items ↔ ∃ v, v ∈ items ∧ w = v.rootAt d :=
  mem_mapItems rfl fun _ _ => rfl

theorem raSpread_eq {d : Option ℕ} {spread : Option Val} {t : Val} :
    raSpread d spread = some t ↔ ∃ s, spread = some s ∧ t = s.rootAt d :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_raArms {d : Option ℕ} {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ raArms d arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.rootAt d :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem mem_raCovers {d : Option ℕ} {cs : List Cover} {c' : Cover} :
    c' ∈ raCovers d cs ↔ ∃ c, c ∈ cs ∧ c' = (raSpread d c.1, raSpread d c.2.1, raSpread d c.2.2) := by
  induction cs with
  | nil => simp [raCovers]
  | cons c cs ih =>
    obtain ⟨a, k, m⟩ := c
    simp only [raCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨e, he, rfl⟩)
      · exact ⟨(a, k, m), .inl rfl, rfl⟩
      · exact ⟨e, .inr he, rfl⟩
    · rintro ⟨e, rfl | he, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨e, he, rfl⟩

theorem mem_raArgs {d : Option ℕ} {f : Fn} {args : List Val} {w : Val} :
    w ∈ raArgs d f args → ∃ v, v ∈ args ∧ ∃ e, w = v.rootAt e := by
  cases args with
  | nil => simp [raArgs]
  | cons v vs =>
    simp only [raArgs, List.mem_cons]
    rintro (rfl | h)
    · exact ⟨v, .inl rfl, d, rfl⟩
    · obtain ⟨u, hu, rfl⟩ := mem_raItems.mp h
      exact ⟨u, .inr hu, _, rfl⟩

/-- A term the checker can read, its roots read, is one it can read. -/
theorem rootAt_checkableA {v : Val} (h : v.CheckableA) : ∀ d, (v.rootAt d).CheckableA := by
  induction h with
  | len _ ih => intro d; exact .len (ih d)
  | @map fs spread closed _ hs ihf ihs =>
    intro d
    refine .map ?_ ?_
    · intro k o w hm
      obtain ⟨v, hv, rfl⟩ := mem_raFields.mp hm
      exact ihf k o v hv _
    · intro t ht
      obtain ⟨s, hs', rfl⟩ := raSpread_eq.mp ht
      exact ihs s hs' _
  | @list items spread closed _ hs ihi ihs =>
    intro d
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, rfl⟩ := mem_raItems.mp hm
      exact ihi v hv _
    · intro t ht
      obtain ⟨s, hs', rfl⟩ := raSpread_eq.mp ht
      exact ihs s hs' _
  | @or arms _ ih =>
    intro d
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_raArms.mp hm
    exact ih r a ha d
  | pref _ ih => intro d; exact .pref (ih d)
  | ride _ ih => intro d; exact .ride (ih d)
  | link _ ht ih _ => intro d; exact .link (ih d) ht
  | meet _ _ iha ihb => intro d; exact .meet (iha d) (ihb d)
  | @path p =>
    intro d
    match p, d with
    | .global :: _, _ => exact .path
    | [], none | .key _ :: _, none | .idx _ :: _, none | .var _ :: _, none | .up _ :: _, none
      | .node :: _, none | .own _ :: _, none | .lands _ :: _, none => exact .path
    | [], some _ | .key _ :: _, some _ | .idx _ :: _, some _ | .var _ :: _, some _ | .up _ :: _, some _
      | .node :: _, some _ | .own _ :: _, some _ | .lands _ :: _, some _ =>
      simp only [Val.rootAt]; split <;> exact .path
  | @nof n cs _ _ ihn ihcs =>
    intro d
    refine .nof (ihn d) fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_raItems.mp hm
    exact ihcs c hc d
  | @call f args hargs ih =>
    intro d
    refine .call fun w hm => ?_
    obtain ⟨a, ha, e, rfl⟩ := mem_raArgs hm
    exact ih a ha e
  | must _ ih => intro d; exact .must (ih d)
  | @when c t e _ _ _ ihc iht ihe =>
    intro d
    refine .when (ihc d) (iht d) fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := raSpread_eq.mp he
    exact ihe s hs d
  | contains _ _ ihc ihn => intro d; exact .contains (ihc d) (ihn d)
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    intro d
    refine .rest (iht d) ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_raCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := raSpread_eq.mp hv
      exact ih1 c hc s hs d
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_raCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := raSpread_eq.mp hv
      exact ih2 c hc s hs d
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_raCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := raSpread_eq.mp hv
      exact ih3 c hc s hs d
  | @selectKey arms e _ _ _ ihp ihr ihd =>
    intro d
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e' he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_raPairs.mp hm
      exact ihp p₀ r₀ hm₀ d
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_raPairs.mp hm
      exact ihr p₀ r₀ hm₀ d
    · obtain ⟨e₀, he₀, rfl⟩ := raSpread_eq.mp he
      exact ihd e₀ he₀ d
  | @selectLit sc arms e _ _ _ ihp ihr ihd =>
    intro d
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e' he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_raPairs.mp hm
      exact ihp p₀ r₀ hm₀ d
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_raPairs.mp hm
      exact ihr p₀ r₀ hm₀ d
    · obtain ⟨e₀, he₀, rfl⟩ := raSpread_eq.mp he
      exact ihd e₀ he₀ d
  | _ => intro d; simp only [Val.rootAt]; first | (constructor <;> assumption) | (split <;> constructor)

theorem mem_anFields {pos : List Seg} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ anFields pos fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.anchored (pos ++ [.key k]) := by
  induction fs with
  | nil => simp [anFields]
  | cons f fs ih =>
    obtain ⟨k', o', v'⟩ := f
    simp only [anFields, List.mem_cons, Prod.mk.injEq, ih]
    constructor
    · rintro (⟨rfl, rfl, rfl⟩ | ⟨v, hm, rfl⟩)
      · exact ⟨v', Or.inl ⟨rfl, rfl, rfl⟩, rfl⟩
      · exact ⟨v, Or.inr hm, rfl⟩
    · rintro ⟨v, ⟨rfl, rfl, rfl⟩ | hm, rfl⟩
      · exact Or.inl ⟨rfl, rfl, rfl⟩
      · exact Or.inr ⟨v, hm, rfl⟩

theorem mem_anElems {pos : List Seg} : ∀ {i : ℕ} {items : List Val} {w : Val},
    w ∈ anElems pos i items → ∃ v, v ∈ items ∧ ∃ j, w = v.anchored (pos ++ [.idx j])
  | _, [], _, h => by simp [anElems] at h
  | i, v :: vs, w, h => by
    simp only [anElems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, List.mem_cons_self, i, rfl⟩
    · obtain ⟨u, hu, j, rfl⟩ := mem_anElems h
      exact ⟨u, List.mem_cons_of_mem _ hu, j, rfl⟩

theorem mem_anItems {pos : List Seg} {items : List Val} {w : Val} :
    w ∈ anItems pos items ↔ ∃ v, v ∈ items ∧ w = v.anchored pos :=
  mem_mapItems rfl fun _ _ => rfl

theorem mem_anPairs {pos : List Seg} {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ anPairs pos ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.anchored pos ∧ r = r₀.anchored pos :=
  mem_mapPairs rfl fun _ _ _ => rfl

theorem anSpread_eq {pos : List Seg} {spread : Option Val} {t : Val} :
    anSpread pos spread = some t ↔ ∃ s, spread = some s ∧ t = s.anchored pos :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_anArms {pos : List Seg} {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ anArms pos arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.anchored pos :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem mem_anArgs {pos : List Seg} {f : Fn} {args : List Val} {w : Val} :
    w ∈ anArgs pos f args → ∃ v, v ∈ args ∧ (w = v.anchored pos ∨ w = v) := by
  cases args with
  | nil => simp [anArgs]
  | cons v vs =>
    simp only [anArgs, List.mem_cons]
    rintro (rfl | h)
    · exact ⟨v, .inl rfl, .inl rfl⟩
    · split at h
      · exact ⟨w, .inr h, .inr rfl⟩
      · obtain ⟨u, hu, rfl⟩ := mem_anItems.mp h
        exact ⟨u, .inr hu, .inl rfl⟩

/-- A term the checker can read, its source's roots anchored, is one it
can read. -/
theorem anchored_checkableA {v : Val} (h : v.CheckableA) : ∀ pos, (v.anchored pos).CheckableA := by
  induction h with
  | len _ ih => intro pos; exact .len (ih pos)
  | @map fs spread closed _ hs ihf _ =>
    intro pos
    refine .map ?_ hs
    intro k o w hm
    obtain ⟨v, hv, rfl⟩ := mem_anFields.mp hm
    exact ihf k o v hv _
  | @list items spread closed _ hs ihi _ =>
    intro pos
    refine .list ?_ hs
    intro w hm
    obtain ⟨v, hv, j, rfl⟩ := mem_anElems hm
    exact ihi v hv _
  | @or arms _ ih =>
    intro pos
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_anArms.mp hm
    exact ih r a ha pos
  | pref _ ih => intro pos; exact .pref (ih pos)
  | ride _ ih => intro pos; exact .ride (ih pos)
  | link _ ht ih _ => intro pos; exact .link (ih pos) ht
  | meet _ _ iha ihb => intro pos; exact .meet (iha pos) (ihb pos)
  | @path p =>
    intro pos
    match p with
    | .up n :: .global :: q =>
      simp only [Val.anchored]
      split <;> exact .path
    | [] | .key _ :: _ | .idx _ :: _ | .var _ :: _ | .node :: _ | .own _ :: _ | .lands _ :: _
      | .global :: _ | [.up _] | .up _ :: .key _ :: _ | .up _ :: .idx _ :: _ | .up _ :: .var _ :: _
      | .up _ :: .up _ :: _ | .up _ :: .node :: _ | .up _ :: .own _ :: _ | .up _ :: .lands _ :: _ =>
      exact .path
  | @nof n cs _ _ ihn ihcs =>
    intro pos
    refine .nof (ihn pos) fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_anItems.mp hm
    exact ihcs c hc pos
  | @call f args hargs ih =>
    intro pos
    simp only [Val.anchored]
    split
    · exact .call hargs
    · refine .call fun w hm => ?_
      obtain ⟨a, ha, hw | hw⟩ := mem_anArgs hm
      · rw [hw]; exact ih a ha pos
      · rw [hw]; exact hargs a ha
  | must _ ih => intro pos; exact .must (ih pos)
  | @when c t e _ _ _ ihc iht ihe =>
    intro pos
    refine .when (ihc pos) (iht pos) fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := anSpread_eq.mp he
    exact ihe s hs pos
  | contains _ _ ihc ihn => intro pos; exact .contains (ihc pos) (ihn pos)
  | @rest t cs _ h1 h2 h3 iht _ _ _ =>
    intro pos
    exact .rest (iht pos) h1 h2 h3
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    intro pos
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_anPairs.mp hm
      exact ihp p₀ r₀ hm₀ pos
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_anPairs.mp hm
      exact ihr p₀ r₀ hm₀ pos
    · obtain ⟨e₀, he₀, rfl⟩ := anSpread_eq.mp he
      exact ihd e₀ he₀ pos
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    intro pos
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_anPairs.mp hm
      exact ihp p₀ r₀ hm₀ pos
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_anPairs.mp hm
      exact ihr p₀ r₀ hm₀ pos
    · obtain ⟨e₀, he₀, rfl⟩ := anSpread_eq.mp he
      exact ihd e₀ he₀ pos
  | _ => intro pos; simp only [Val.anchored]; (constructor <;> assumption)

theorem mem_mnFields {k : String → Option Val} {fs : List (String × Bool × Val)} {ky : String} {o : Bool} {w : Val} :
    (ky, o, w) ∈ mnFields k fs ↔ ∃ v, (ky, o, v) ∈ fs ∧ w = v.mapNames k :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_mnPairs {k : String → Option Val} {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ mnPairs k ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.mapNames k ∧ r = r₀.mapNames k :=
  mem_mapPairs rfl fun _ _ _ => rfl

theorem mem_mnItems {k : String → Option Val} {items : List Val} {w : Val} :
    w ∈ mnItems k items ↔ ∃ v, v ∈ items ∧ w = v.mapNames k :=
  mem_mapItems rfl fun _ _ => rfl

theorem mnSpread_eq {k : String → Option Val} {spread : Option Val} {t : Val} :
    mnSpread k spread = some t ↔ ∃ s, spread = some s ∧ t = s.mapNames k :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_mnCovers {k : String → Option Val} {cs : List Cover} {c' : Cover} :
    c' ∈ mnCovers k cs ↔ ∃ c, c ∈ cs ∧ c' = (mnSpread k c.1, mnSpread k c.2.1, mnSpread k c.2.2) := by
  induction cs with
  | nil => simp [mnCovers]
  | cons c cs ih =>
    obtain ⟨a, ky, m⟩ := c
    simp only [mnCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨d, hd, rfl⟩)
      · exact ⟨(a, ky, m), .inl rfl, rfl⟩
      · exact ⟨d, .inr hd, rfl⟩
    · rintro ⟨d, rfl | hd, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨d, hd, rfl⟩

theorem mem_mnArms {k : String → Option Val} {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ mnArms k arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.mapNames k :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem mapNames_checkableA {k : String → Option Val} (hk : ∀ n w, k n = some w → w.CheckableA)
    {v : Val} (h : v.CheckableA) : (v.mapNames k).CheckableA := by
  induction h with
  | len _ ih => exact .len ih
  | @map fs spread closed _ _ ihf ihs =>
    refine .map ?_ ?_
    · intro ky o w hm
      obtain ⟨v, hv, rfl⟩ := mem_mnFields.mp hm
      exact ihf ky o v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := mnSpread_eq.mp ht
      exact ihs s hs
  | @list items spread closed _ _ ihi ihs =>
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, rfl⟩ := mem_mnItems.mp hm
      exact ihi v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := mnSpread_eq.mp ht
      exact ihs s hs
  | @or arms _ ih =>
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_mnArms.mp hm
    exact ih r a ha
  | pref _ ih => exact .pref ih
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | meet _ _ iha ihb => exact .meet iha ihb
  | @nof n cs _ _ ihn ihcs =>
    refine .nof ihn fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_mnItems.mp hm
    exact ihcs c hc
  | @call f args _ ih =>
    refine .call fun w hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_mnItems.mp hm
    exact ih a ha
  | must _ ih => exact .must ih
  | @when c t e _ _ _ ihc iht ihe =>
    refine .when ihc iht fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := mnSpread_eq.mp he
    exact ihe s hs
  | contains _ _ ihc ihn => exact .contains ihc ihn
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    refine .rest iht ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_mnCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := mnSpread_eq.mp hv
      exact ih1 c hc s hs
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_mnCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := mnSpread_eq.mp hv
      exact ih2 c hc s hs
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_mnCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := mnSpread_eq.mp hv
      exact ih3 c hc s hs
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_mnPairs.mp hm
      exact ihp p₀ r₀ hm₀
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_mnPairs.mp hm
      exact ihr p₀ r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := mnSpread_eq.mp he
      exact ihd e₀ he₀
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_mnPairs.mp hm
      exact ihp p₀ r₀ hm₀
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_mnPairs.mp hm
      exact ihr p₀ r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := mnSpread_eq.mp he
      exact ihd e₀ he₀
  | @alias n =>
    simp only [Val.mapNames]
    cases hkn : k n with
    | none => exact .alias
    | some w => exact hk n w hkn
  | _ => simp only [Val.mapNames]; (constructor <;> assumption)

theorem Decls.bodyOf_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) {n : String} {w : Val}
    (h : ds.bodyOf n = some w) : w.CheckableA := by
  simp only [Decls.bodyOf] at h
  split at h
  · exact nomatch h
  · next b bs hbs =>
    cases h
    have hm : ∀ v, v ∈ b :: bs → v.CheckableA := by
      intro v hv
      rw [← hbs] at hv
      obtain ⟨d, hd, rfl⟩ := List.mem_map.mp hv
      exact hb d (List.mem_filter.mp hd).1
    have hfold : ∀ (l : List Val) (acc : Val), acc.CheckableA → (∀ v, v ∈ l → v.CheckableA) →
        (l.foldl .meet acc).CheckableA := by
      intro l
      induction l with
      | nil => intro acc ha _; exact ha
      | cons x xs ih =>
        intro acc ha hl
        exact ih _ (.meet ha (hl x (.head _))) fun v hv => hl v (.tail _ hv)
    exact hfold bs b (hm b (.head _)) fun v hv => hm v (.tail _ hv)

theorem Decls.rootNamesIn_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ (n : ℕ) {v : Val}, v.CheckableA → (ds.rootNamesIn n v).CheckableA
  | 0, _, h => h
  | n + 1, _, h => by
    simp only [Decls.rootNamesIn]
    refine mapNames_checkableA (fun a w hw => ?_) h
    split at hw
    · obtain ⟨b, hb', rfl⟩ := Option.map_eq_some_iff.mp hw
      exact Decls.rootNamesIn_checkableA hb n (Decls.bodyOf_checkableA hb hb')
    · exact nomatch hw

theorem Decls.landedAt_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (glob : Bool)
    {t : Val} (h : t.CheckableA) : (ds.landedAt glob t).CheckableA := by
  simp only [Decls.landedAt]
  exact rootAt_checkableA (Decls.rootNamesIn_checkableA hb _ h) _

theorem Decls.readLoad_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    {rd : String → Val → Val} (hrd : ∀ q {v : Val}, v.CheckableA → (rd q v).CheckableA)
    {glob : Bool} {seen : List String} {src : String} {p : String} {w : Val}
    (hw : ds.readLoad rd glob seen src p = some w) : w.CheckableA := by
  simp only [Decls.readLoad, Option.bind_eq_some_iff] at hw
  obtain ⟨q, -, hq⟩ := hw
  split at hq
  · exact nomatch hq
  · obtain ⟨t, ht, rfl⟩ := Option.map_eq_some_iff.mp hq
    exact hrd q (Decls.landedAt_checkableA hb glob (Decls.source?_checkableA hb ht))

theorem Decls.loadIn_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ (n : ℕ) (seen : List String) (src : String) (glob : Bool) {v : Val},
      v.CheckableA → (ds.loadIn n seen src glob v).CheckableA
  | 0, _, _, _, _, h => h
  | n + 1, seen, src, glob, v, h => by
    simp only [Decls.loadIn]
    exact mapLoadsTop_checkableA
      (fun _ _ _ hw => Decls.readLoad_checkableA hb
        (fun q _ hv => Decls.loadIn_checkableA hb n (q :: seen) q glob hv) hw)
      (fun _ _ _ hw => Decls.readLoad_checkableA hb
        (fun q _ hv => Decls.loadIn_checkableA hb n (q :: seen) q false hv) hw) h

theorem Decls.takeBindsIn_alias {ds : Decls} {src : String} {v : Val} {d : String × Val}
    (h : d ∈ ds.takeBindsIn src v) : ∃ n, d.2 = .alias n := by
  simp only [Decls.takeBindsIn, List.mem_flatMap] at h
  obtain ⟨t, -, ht⟩ := h
  split at ht
  · simp at ht
  · simp only [List.mem_map] at ht
    obtain ⟨n, -, rfl⟩ := ht
    exact ⟨_, rfl⟩

theorem Decls.takeBinds_alias {ds : Decls} {S : Val} {d : String × Val} (h : d ∈ ds.takeBinds S) :
    ∃ n, d.2 = .alias n := by
  simp only [Decls.takeBinds, List.mem_flatMap] at h
  obtain ⟨s, -, hs⟩ := h
  exact Decls.takeBindsIn_alias hs

theorem Decls.withTakes_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ d, d ∈ ds ++ ds.takeBinds S → d.2.CheckableA := by
  intro d hd
  rcases List.mem_append.mp hd with hd | hd
  · exact hb d hd
  · obtain ⟨n, hn⟩ := Decls.takeBinds_alias hd
    rw [hn]
    exact .alias

theorem Decls.landingChecks_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ (n : ℕ) (seen : List String) (src : String) (pos : List Seg) (v : Val) (d : String × Val),
      d ∈ ds.landingChecks n seen src pos v → d.2.CheckableA
  | 0, _, _, _, _, _, hd => nomatch hd
  | n + 1, seen, src, pos, v, d, hd => by
    simp only [Decls.landingChecks, List.mem_flatMap] at hd
    obtain ⟨l, -, hl⟩ := hd
    split at hl
    · exact nomatch hl
    · split at hl
      · exact nomatch hl
      · split at hl
        · exact nomatch hl
        · rcases List.mem_append.mp hl with hl | hl
          · simp only [List.mem_map, List.mem_filter] at hl
            obtain ⟨d', ⟨hd', -⟩, rfl⟩ := hl
            exact anchored_checkableA (rootAt_checkableA (Decls.rootNamesIn_checkableA hb _ (hb d' hd')) _) _
          · exact Decls.landingChecks_checkableA hb n _ _ _ _ d hl

theorem Decls.landedReads_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) {q : String} {w : Val}
    (h : ds.landedReads q = some w) : w.CheckableA := by
  unfold Decls.landedReads at h
  simp only at h
  split at h
  · exact nomatch h
  · cases h
    refine rootAt_checkableA (.map ?_ fun _ ht => by simp at ht) _
    intro k o w hm
    simp only [List.mem_map] at hm
    obtain ⟨d, hd, he⟩ := hm
    cases he
    have hd' : d ∈ ds := (List.mem_filter.mp hd).1
    exact .when (Decls.rootNamesIn_checkableA hb _ (hb d hd')) .any fun e he => by cases he; exact .any

theorem Decls.unlandedLoad_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (src : String) :
    ∀ p b w, ds.unlandedLoad src p b = some w → w.CheckableA := by
  intro p b w h
  unfold Decls.unlandedLoad at h
  split at h
  · obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.mp h
    obtain ⟨q, -, hq⟩ := Option.bind_eq_some_iff.mp hr
    refine .meet (.call fun a ha => ?_) (Decls.landedReads_checkableA hb hq)
    simp only [List.mem_singleton] at ha
    rw [ha]
    exact .lit
  · exact nomatch h

theorem Decls.unlandedIn_checkableA {dl ds : Decls} (hdl : ∀ d, d ∈ dl → d.2.CheckableA)
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) : ∀ d, d ∈ dl.unlandedIn ds → d.2.CheckableA := by
  intro d hd
  simp only [Decls.unlandedIn, List.mem_map] at hd
  obtain ⟨d', hd', rfl⟩ := hd
  exact unlanded_checkableA (Decls.unlandedLoad_checkableA hdl _) (hb d' hd')

/-- The declarations a document's loads that land at no place carry
their sources' bodies into, beside the names its destructures take, are
ones the checker can read. -/
theorem Decls.unlandedTakes_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ d, d ∈ (ds ++ ds.takeBinds S).unlandedIn ds ++ ds.takeBinds S → d.2.CheckableA := by
  intro d hd
  rcases List.mem_append.mp hd with hd | hd
  · exact Decls.unlandedIn_checkableA (Decls.withTakes_checkableA hb) hb d hd
  · obtain ⟨n, hn⟩ := Decls.takeBinds_alias hd
    rw [hn]
    exact .alias

theorem Decls.loaded_bodies_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ d, d ∈ (ds.loaded S).1 → d.2.CheckableA := by
  intro d hd
  have hl := Decls.unlandedTakes_checkableA (S := S) hb
  have hu := Decls.unlandedIn_checkableA (Decls.withTakes_checkableA (S := S) hb) hb
  simp only [Decls.loaded, List.mem_append, List.mem_map, List.mem_filter] at hd
  rcases hd with (⟨d', ⟨hd', -⟩, rfl⟩ | ⟨d', ⟨hd', -⟩, rfl⟩) | hd
  · exact Decls.loadIn_checkableA hl _ _ _ _
      (rootAt_checkableA (Decls.rootNamesIn_checkableA hl _ (hu d' hd')) _)
  · exact rootAt_checkableA (Decls.rootNamesIn_checkableA hl _ (hl d' (List.mem_append_right _ hd'))) _
  · exact Decls.landingChecks_checkableA hl _ _ _ _ _ d hd

theorem Decls.loaded_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) : (ds.loaded S).2.CheckableA :=
  have hl := Decls.unlandedTakes_checkableA (S := S) hb
  anchored_checkableA (Decls.loadIn_checkableA hl _ _ _ _
    (rootAt_checkableA (Decls.rootNamesIn_checkableA hl _
      (unlanded_checkableA (Decls.unlandedLoad_checkableA (Decls.withTakes_checkableA hb) _) hS)) _)) _

theorem mem_ptdFields {pos : List Seg} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ ptdFields pos fs → ∃ v, (k, o, v) ∈ fs ∧ w = v.placedT (pos ++ [.key k]) := by
  induction fs with
  | nil => simp [ptdFields]
  | cons f fs ih =>
    obtain ⟨k', o', v'⟩ := f
    simp only [ptdFields, List.mem_cons, Prod.mk.injEq]
    rintro (⟨rfl, rfl, rfl⟩ | hm)
    · exact ⟨v', Or.inl ⟨rfl, rfl, rfl⟩, rfl⟩
    · obtain ⟨v, hv, rfl⟩ := ih hm
      exact ⟨v, Or.inr hv, rfl⟩

theorem mem_ptdElems {pos : List Seg} : ∀ {i : ℕ} {items : List Val} {w : Val},
    w ∈ ptdElems pos i items → ∃ v, v ∈ items ∧ ∃ j, w = v.placedT (pos ++ [.idx j])
  | _, [], _, h => by simp [ptdElems] at h
  | i, v :: vs, w, h => by
    simp only [ptdElems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, List.mem_cons_self, i, rfl⟩
    · obtain ⟨u, hu, j, rfl⟩ := mem_ptdElems h
      exact ⟨u, List.mem_cons_of_mem _ hu, j, rfl⟩

theorem placedT_checkableA {v : Val} (h : v.CheckableA) : ∀ pos, (v.placedT pos).CheckableA := by
  induction h with
  | @map fs spread closed _ hs ihf _ =>
    intro pos
    refine .map ?_ hs
    intro k o w hm
    obtain ⟨v, hv, rfl⟩ := mem_ptdFields hm
    exact ihf k o v hv _
  | @list items spread closed _ hs ihi _ =>
    intro pos
    refine .list ?_ hs
    intro w hm
    obtain ⟨v, hv, j, rfl⟩ := mem_ptdElems hm
    exact ihi v hv _
  | meet _ _ iha ihb => intro pos; exact .meet (iha pos) (ihb pos)
  | ride _ ih => intro pos; exact .ride (ih pos)
  | link _ ht ih _ => intro pos; exact .link (ih pos) ht
  | len hc _ => intro pos; exact placed_checkableA (.len hc) pos
  | or ha _ => intro pos; exact placed_checkableA (.or ha) pos
  | pref hx _ => intro pos; exact placed_checkableA (.pref hx) pos
  | nof hn hcs _ _ => intro pos; exact placed_checkableA (.nof hn hcs) pos
  | call ha _ => intro pos; exact placed_checkableA (.call ha) pos
  | must hc _ => intro pos; exact placed_checkableA (.must hc) pos
  | when hc ht he _ _ _ => intro pos; exact placed_checkableA (.when hc ht he) pos
  | contains hc hn _ _ => intro pos; exact placed_checkableA (.contains hc hn) pos
  | rest ht h1 h2 h3 _ _ _ _ => intro pos; exact placed_checkableA (.rest ht h1 h2 h3) pos
  | selectKey hp hr hd _ _ _ => intro pos; exact placed_checkableA (.selectKey hp hr hd) pos
  | selectLit hp hr hd _ _ _ => intro pos; exact placed_checkableA (.selectLit hp hr hd) pos
  | _ => intro pos; exact placed_checkableA (by constructor <;> assumption) pos

theorem mem_auFields {rs : List Seg → String → Bool} {rt : Reads} {dl : List Seg → Option Val} {pos : List Seg} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ auFields rs rt dl pos fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.atUses rs rt dl (pos ++ [.key k]) := by
  induction fs with
  | nil => simp [auFields]
  | cons f fs ih =>
    obtain ⟨k', o', v'⟩ := f
    simp only [auFields, List.mem_cons, Prod.mk.injEq, ih]
    constructor
    · rintro (⟨rfl, rfl, rfl⟩ | ⟨v, hm, rfl⟩)
      · exact ⟨v', Or.inl ⟨rfl, rfl, rfl⟩, rfl⟩
      · exact ⟨v, Or.inr hm, rfl⟩
    · rintro ⟨v, ⟨rfl, rfl, rfl⟩ | hm, rfl⟩
      · exact Or.inl ⟨rfl, rfl, rfl⟩
      · exact Or.inr ⟨v, hm, rfl⟩

theorem mem_auElems {rs : List Seg → String → Bool} {rt : Reads} {dl : List Seg → Option Val} {pos : List Seg} : ∀ {i : ℕ} {items : List Val} {w : Val},
    w ∈ auElems rs rt dl pos i items → ∃ v, v ∈ items ∧ ∃ j, w = v.atUses rs rt dl (pos ++ [.idx j])
  | _, [], _, h => by simp [auElems] at h
  | i, v :: vs, w, h => by
    simp only [auElems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, List.mem_cons_self, i, rfl⟩
    · obtain ⟨u, hu, j, rfl⟩ := mem_auElems h
      exact ⟨u, List.mem_cons_of_mem _ hu, j, rfl⟩

theorem mem_auItems {rs : List Seg → String → Bool} {rt : Reads} {dl : List Seg → Option Val} {pos : List Seg} {items : List Val} {w : Val} :
    w ∈ auItems rs rt dl pos items ↔ ∃ v, v ∈ items ∧ w = v.atUses rs rt dl pos :=
  mem_mapItems rfl fun _ _ => rfl

theorem mem_auArgs {rs : List Seg → String → Bool} {rt rt₀ : Reads} {dl : List Seg → Option Val} {pos : List Seg} {f : Fn} : ∀ {args : List Val} {w : Val},
    w ∈ auArgs rs rt rt₀ dl pos f args → ∃ v, v ∈ args ∧ ((∃ r, w = v.atUses rs r dl pos) ∨ w = v)
  | [], _, h => by simp [auArgs] at h
  | v :: vs, w, h => by
    simp only [auArgs, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, List.mem_cons_self, .inl ⟨rt₀, rfl⟩⟩
    · split at h
      · exact ⟨w, List.mem_cons_of_mem _ h, .inr rfl⟩
      · obtain ⟨u, hu, hw⟩ := mem_auArgs h
        exact ⟨u, List.mem_cons_of_mem _ hu, hw⟩

theorem mem_auPairs {rs : List Seg → String → Bool} {rt : Reads} {dl : List Seg → Option Val} {pos : List Seg} {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ auPairs rs rt dl pos ps ↔
      ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.atUses rs (fun _ _ => none) dl pos ∧ r = r₀.atUses rs rt dl pos :=
  mem_mapPairs2 rfl fun _ _ _ => rfl

theorem auSpread_eq {rs : List Seg → String → Bool} {rt : Reads} {dl : List Seg → Option Val} {pos : List Seg} {spread : Option Val} {t : Val} :
    auSpread rs rt dl pos spread = some t ↔ ∃ s, spread = some s ∧ t = s.atUses rs rt dl pos :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_auCovers {rs : List Seg → String → Bool} {rt : Reads} {dl : List Seg → Option Val} {pos : List Seg} {cs : List Cover} {c' : Cover} :
    c' ∈ auCovers rs rt dl pos cs ↔ ∃ c, c ∈ cs ∧ c' = (auSpread rs rt dl pos c.1, auSpread rs rt dl pos c.2.1, auSpread rs rt dl pos c.2.2) := by
  induction cs with
  | nil => simp [auCovers]
  | cons c cs ih =>
    obtain ⟨a, k, m⟩ := c
    simp only [auCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨d, hd, rfl⟩)
      · exact ⟨(a, k, m), .inl rfl, rfl⟩
      · exact ⟨d, .inr hd, rfl⟩
    · rintro ⟨d, rfl | hd, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨d, hd, rfl⟩

theorem mem_auArms {rs : List Seg → String → Bool} {rt : Reads} {dl : List Seg → Option Val} {pos : List Seg} {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ auArms rs rt dl pos arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.atUses rs rt dl pos :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem atUses_checkableA {rs : List Seg → String → Bool} {dl : List Seg → Option Val}
    (hdl : ∀ p w, dl p = some w → w.CheckableA) {v : Val} (h : v.CheckableA) :
    ∀ rt pos, (v.atUses rs rt dl pos).CheckableA := by
  induction h with
  | len _ ih => intro rt pos; exact .len (ih rt pos)
  | @map fs spread closed _ hs ihf _ =>
    intro rt pos
    refine .map ?_ hs
    intro k o w hm
    obtain ⟨v, hv, rfl⟩ := mem_auFields.mp hm
    exact ihf k o v hv rt _
  | @list items spread closed _ hs ihi _ =>
    intro rt pos
    refine .list ?_ hs
    intro w hm
    obtain ⟨v, hv, j, rfl⟩ := mem_auElems hm
    exact ihi v hv rt _
  | @or arms _ ih =>
    intro rt pos
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_auArms.mp hm
    exact ih r a ha rt pos
  | pref _ ih => intro rt pos; exact .pref (ih rt pos)
  | ride _ ih => intro rt pos; exact .ride (ih rt pos)
  | link _ ht ih _ => intro rt pos; exact .link (ih rt pos) ht
  | meet _ _ iha ihb => intro rt pos; exact .meet (iha rt pos) (ihb rt pos)
  | @alias n =>
    intro rt pos
    simp only [Val.atUses]
    split <;> exact .alias
  | @path q =>
    intro rt pos
    simp only [Val.atUses]
    split
    · unfold refUse
      split
      · next w hw => exact .meet .alias (hdl _ w hw)
      · exact .alias
    · exact .any
    · exact .path
  | @nof n cs _ _ ihn ihcs =>
    intro rt pos
    refine .nof (ihn rt pos) fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_auItems.mp hm
    exact ihcs c hc rt pos
  | @call f args hargs ih =>
    intro rt pos
    refine .call fun w hm => ?_
    obtain ⟨a, ha, ⟨r, hw⟩ | hw⟩ := mem_auArgs hm
    · rw [hw]; exact ih a ha r pos
    · rw [hw]; exact hargs a ha
  | must _ ih => intro rt pos; exact .must (ih rt pos)
  | @when c t e _ _ _ ihc iht ihe =>
    intro rt pos
    refine .when (ihc rt pos) (iht rt pos) fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := auSpread_eq.mp he
    exact ihe s hs rt pos
  | contains _ _ ihc ihn => intro rt pos; exact .contains (ihc rt pos) (ihn rt pos)
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    intro rt pos
    refine .rest (iht rt pos) ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_auCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := auSpread_eq.mp hv
      exact ih1 c hc s hs rt pos
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_auCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := auSpread_eq.mp hv
      exact ih2 c hc s hs rt pos
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_auCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := auSpread_eq.mp hv
      exact ih3 c hc s hs rt pos
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    intro rt pos
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_auPairs.mp hm
      exact ihp p₀ r₀ hm₀ (fun _ _ => none) pos
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_auPairs.mp hm
      exact ihr p₀ r₀ hm₀ rt pos
    · obtain ⟨e₀, he₀, rfl⟩ := auSpread_eq.mp he
      exact ihd e₀ he₀ rt pos
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    intro rt pos
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_auPairs.mp hm
      exact ihp p₀ r₀ hm₀ (fun _ _ => none) pos
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_auPairs.mp hm
      exact ihr p₀ r₀ hm₀ rt pos
    · obtain ⟨e₀, he₀, rfl⟩ := auSpread_eq.mp he
      exact ihd e₀ he₀ rt pos
  | _ => intro rt pos; simp only [Val.atUses]; (constructor <;> assumption)

theorem mem_inlFields {sub : List Seg → Use → Option Val} {tn tp : Bool} {pos : List Seg}
    {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ inlFields sub tn tp pos fs → ∃ v, (k, o, v) ∈ fs ∧ w = v.inlined sub tn tp (pos ++ [.key k]) := by
  induction fs with
  | nil => simp [inlFields]
  | cons f fs ih =>
    obtain ⟨k', o', v'⟩ := f
    simp only [inlFields, List.mem_cons, Prod.mk.injEq]
    rintro (⟨rfl, rfl, rfl⟩ | hm)
    · exact ⟨v', Or.inl ⟨rfl, rfl, rfl⟩, rfl⟩
    · obtain ⟨v, hv, rfl⟩ := ih hm
      exact ⟨v, Or.inr hv, rfl⟩

theorem mem_inlElems {sub : List Seg → Use → Option Val} {tn tp : Bool} {pos : List Seg} :
    ∀ {i : ℕ} {items : List Val} {w : Val},
    w ∈ inlElems sub tn tp pos i items → ∃ v, v ∈ items ∧ ∃ j, w = v.inlined sub tn tp (pos ++ [.idx j])
  | _, [], _, h => by simp [inlElems] at h
  | i, v :: vs, w, h => by
    simp only [inlElems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, List.mem_cons_self, i, rfl⟩
    · obtain ⟨u, hu, j, rfl⟩ := mem_inlElems h
      exact ⟨u, List.mem_cons_of_mem _ hu, j, rfl⟩

theorem mem_inlItems {sub : List Seg → Use → Option Val} {tn tp : Bool} {pos : List Seg} {items : List Val}
    {w : Val} : w ∈ inlItems sub tn tp pos items ↔ ∃ v, v ∈ items ∧ w = v.inlined sub tn tp pos :=
  mem_mapItems rfl fun _ _ => rfl

theorem mem_inlArgs {sub : List Seg → Use → Option Val} {tn : Bool} {pos : List Seg} {f : Fn} :
    ∀ {tp tp₀ : Bool} {args : List Val} {w : Val},
    w ∈ inlArgs sub tn tp tp₀ pos f args → ∃ v, v ∈ args ∧ ∃ a b q, w = v.inlined sub a b q
  | _, _, [], _, h => by simp [inlArgs] at h
  | tp, tp₀, v :: vs, w, h => by
    simp only [inlArgs, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v, List.mem_cons_self, tn, tp₀, pos, rfl⟩
    · split at h
      · obtain ⟨u, hu, rfl⟩ := mem_inlItems.mp h
        exact ⟨u, List.mem_cons_of_mem _ hu, true, true, _, rfl⟩
      · obtain ⟨u, hu, hw⟩ := mem_inlArgs h
        exact ⟨u, List.mem_cons_of_mem _ hu, hw⟩

theorem mem_inlPairs {sub : List Seg → Use → Option Val} {tn tp : Bool} {pos : List Seg}
    {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ inlPairs sub tn tp pos ps ↔
      ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.inlined sub tn false pos ∧ r = r₀.inlined sub tn tp pos :=
  mem_mapPairs2 rfl fun _ _ _ => rfl

theorem inlSpread_eq {sub : List Seg → Use → Option Val} {tn tp : Bool} {pos : List Seg}
    {spread : Option Val} {t : Val} :
    inlSpread sub tn tp pos spread = some t ↔ ∃ s, spread = some s ∧ t = s.inlined sub tn tp pos :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_inlCovers {sub : List Seg → Use → Option Val} {tn tp : Bool} {pos : List Seg} {cs : List Cover}
    {c' : Cover} :
    c' ∈ inlCovers sub tn tp pos cs ↔
      ∃ c, c ∈ cs ∧ c' = (inlSpread sub tn tp pos c.1, inlSpread sub tn tp pos c.2.1, inlSpread sub tn tp pos c.2.2) := by
  induction cs with
  | nil => simp [inlCovers]
  | cons c cs ih =>
    obtain ⟨a, k, m⟩ := c
    simp only [inlCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨d, hd, rfl⟩)
      · exact ⟨(a, k, m), .inl rfl, rfl⟩
      · exact ⟨d, .inr hd, rfl⟩
    · rintro ⟨d, rfl | hd, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨d, hd, rfl⟩

theorem mem_inlArms {sub : List Seg → Use → Option Val} {tn tp : Bool} {pos : List Seg} {arms : List (ℕ × Val)}
    {r : ℕ} {b : Val} :
    (r, b) ∈ inlArms sub tn tp pos arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.inlined sub tn tp pos :=
  mem_mapArms rfl fun _ _ _ => rfl

/-- A term the checker can read, its templates' uses written out as
terms it can read, is one it can read. -/
theorem inlined_checkableA {sub : List Seg → Use → Option Val}
    (hsub : ∀ pos u w, sub pos u = some w → w.CheckableA) {v : Val} (h : v.CheckableA) :
    ∀ tn tp pos, (v.inlined sub tn tp pos).CheckableA := by
  induction h with
  | len _ ih => intro tn tp pos; exact .len (ih tn tp pos)
  | @map fs spread closed _ _ ihf ihs =>
    intro tn tp pos
    refine .map ?_ ?_
    · intro k o w hm
      obtain ⟨v, hv, rfl⟩ := mem_inlFields hm
      exact ihf k o v hv tn tp _
    · intro s hs
      obtain ⟨s₀, hs₀, rfl⟩ := inlSpread_eq.mp hs
      exact ihs s₀ hs₀ true true _
  | @list items spread closed _ _ ihi ihs =>
    intro tn tp pos
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, j, rfl⟩ := mem_inlElems hm
      exact ihi v hv tn tp _
    · intro s hs
      obtain ⟨s₀, hs₀, rfl⟩ := inlSpread_eq.mp hs
      exact ihs s₀ hs₀ true true _
  | @or arms _ ih =>
    intro tn tp pos
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_inlArms.mp hm
    exact ih r a ha tn tp pos
  | pref _ ih => intro tn tp pos; exact .pref (ih tn tp pos)
  | ride _ ih => intro tn tp pos; exact .ride (ih tn tp pos)
  | link _ ht ih _ => intro tn tp pos; exact .link (ih tn tp pos) ht
  | meet _ _ iha ihb => intro tn tp pos; exact .meet (iha tn tp pos) (ihb tn tp pos)
  | @alias n =>
    intro tn tp pos
    simp only [Val.inlined]
    split
    · cases hw : sub pos (.name n) with
      | none => exact .alias
      | some w => exact hsub _ _ w hw
    · exact .alias
  | @path q =>
    intro tn tp pos
    simp only [Val.inlined]
    split
    · cases hw : sub pos (.place (absPath pos q)) with
      | none => exact .path
      | some w => exact hsub _ _ w hw
    · exact .path
  | @nof n cs _ _ ihn ihcs =>
    intro tn tp pos
    refine .nof (ihn tn tp pos) fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_inlItems.mp hm
    exact ihcs c hc tn tp pos
  | @call f args _ ih =>
    intro tn tp pos
    refine .call fun w hm => ?_
    obtain ⟨a, ha, t₁, t₂, q, rfl⟩ := mem_inlArgs hm
    exact ih a ha t₁ t₂ q
  | must _ ih => intro tn tp pos; exact .must (ih tn tp pos)
  | @when c t e _ _ _ ihc iht ihe =>
    intro tn tp pos
    refine .when (ihc tn tp pos) (iht tn tp pos) fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := inlSpread_eq.mp he
    exact ihe s hs tn tp pos
  | contains _ _ ihc ihn => intro tn tp pos; exact .contains (ihc tn tp pos) (ihn tn tp pos)
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    intro tn tp pos
    refine .rest (iht tn tp pos) ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_inlCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := inlSpread_eq.mp hv
      exact ih1 c hc s hs tn tp pos
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_inlCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := inlSpread_eq.mp hv
      exact ih2 c hc s hs tn tp pos
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_inlCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := inlSpread_eq.mp hv
      exact ih3 c hc s hs tn tp pos
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    intro tn tp pos
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_inlPairs.mp hm
      exact ihp p₀ r₀ hm₀ tn false pos
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_inlPairs.mp hm
      exact ihr p₀ r₀ hm₀ tn tp pos
    · obtain ⟨e₀, he₀, rfl⟩ := inlSpread_eq.mp he
      exact ihd e₀ he₀ tn tp pos
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    intro tn tp pos
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_inlPairs.mp hm
      exact ihp p₀ r₀ hm₀ tn false pos
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_inlPairs.mp hm
      exact ihr p₀ r₀ hm₀ tn tp pos
    · obtain ⟨e₀, he₀, rfl⟩ := inlSpread_eq.mp he
      exact ihd e₀ he₀ tn tp pos
  | _ => intro tn tp pos; simp only [Val.inlined]; (constructor <;> assumption)

/-- Terms the checker can read, met, are one it can read. -/
theorem meetAll_checkableA {l : List Val} {w : Val} (hl : ∀ x, x ∈ l → x.CheckableA)
    (h : meetAll l = some w) : w.CheckableA := by
  cases l with
  | nil => exact nomatch h
  | cons b bs =>
    simp only [meetAll, Option.some.injEq] at h
    subst h
    exact foldl_meet_checkableA bs (hl b List.mem_cons_self) fun x hx => hl x (List.mem_cons_of_mem _ hx)

/-- What a use in a template writes out is a term the checker can read. -/
theorem tmplCopy_checkableA {ds : Decls} {S : Val} {rn : String → Bool} {rt : List Seg → Bool}
    {dl : List Seg → Option Val} (hdl : ∀ p w, dl p = some w → w.CheckableA)
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    ∀ k pos u w, ds.tmplCopy S rn rt dl k pos u = some w → w.CheckableA
  | 0, _, _, _, h => by simp [Decls.tmplCopy] at h
  | k + 1, pos, u, w, h => by
    simp only [Decls.tmplCopy] at h
    rw [Option.ite_none_right_eq_some] at h
    obtain ⟨m, hm, rfl⟩ := Option.map_eq_some_iff.mp h.2
    refine (Val.checkableA_unident (meetAll_checkableA (fun x hx => ?_) hm)).unmark
    rcases List.mem_append.mp hx with hx | hx
    · obtain ⟨b₀, hb₀, rfl⟩ := List.mem_map.mp hx
      exact inlined_checkableA (tmplCopy_checkableA hdl hb hS k) (useBodies_checkableA hb hS u b₀ hb₀) _ _ _
    · cases u with
      | name _ => simp at hx
      | place p =>
        simp only [Option.mem_toList] at hx
        exact hdl p x hx

theorem tmplSub_checkableA {ds : Decls} {S : Val} {rn : String → Bool} {rt : List Seg → Bool}
    {dl : List Seg → Option Val} (hdl : ∀ p w, dl p = some w → w.CheckableA)
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    ∀ k pos u w, ds.tmplSub S rn rt dl k pos u = some w → w.CheckableA := by
  intro k pos u w h
  unfold Decls.tmplSub at h
  split at h
  · split at h
    · cases h
      exact .path
    · exact tmplCopy_checkableA hdl hb hS k _ _ w h
  · exact tmplCopy_checkableA hdl hb hS k _ _ w h

/-- A document's bodies with their templates' uses written out are terms
the checker can read, and so is the schema. -/
theorem inlinedDoc_checkableA {ds : Decls} {S : Val} {sub : List Seg → Use → Option Val} {c : Bool}
    (hsub : ∀ pos u w, sub pos u = some w → w.CheckableA) (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) :
    (∀ d, d ∈ (if c then ds.map (fun d => (d.1, d.2.inlined sub false false [.own d.1])) else ds) →
        d.2.CheckableA) ∧
      (if c then S.inlined sub false false [] else S).CheckableA := by
  cases c
  · exact ⟨hb, hS⟩
  · refine ⟨fun d hd => ?_, inlined_checkableA hsub hS _ _ _⟩
    simp only [if_true, List.mem_map] at hd
    obtain ⟨d', hd', rfl⟩ := hd
    exact inlined_checkableA hsub (hb d' hd') _ _ _

theorem copies_checkableA {ds : Decls} {S : Val} {rs : List Seg → String → Bool} {rt : Reads}
    {dl : List Seg → Option Val} {op : Use × List Seg → Bool} (hdl : ∀ p w, dl p = some w → w.CheckableA)
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    ∀ k us d, d ∈ ds.copies S rs rt dl op k us → d.2.CheckableA
  | 0, _, d, h => by
    simp only [Decls.copies, List.mem_map] at h
    obtain ⟨u, -, rfl⟩ := h
    cases u.1 <;> constructor
  | k + 1, us, d, h => by
    simp only [Decls.copies, List.mem_append, List.mem_flatMap, List.mem_map] at h
    rcases h with ⟨u, -, b, hbu, rfl⟩ | h
    · have hc : (if op u then b.unmark else b).CheckableA := by
        split
        · exact (useBodies_checkableA hb hS u.1 b hbu).unmark
        · exact useBodies_checkableA hb hS u.1 b hbu
      generalize (if op u then b.unmark else b) = c at hc ⊢
      unfold Val.placedTBody
      split
      · exact atUses_checkableA hdl hc _ _
      · exact placedT_checkableA (atUses_checkableA hdl hc _ _) _
    · exact copies_checkableA hdl hb hS k _ d h

/-- What the data writes at the places a copy names is a term the
checker can read. -/
theorem dataAt_checkableA {ds : Decls} {S : Val} {oj : Option Data} :
    ∀ p w, (oj.bind fun j => dataLit j (ds.writtenAt S p)) = some w → w.CheckableA := by
  intro _ w h
  simp only [Option.bind_eq_some_iff] at h
  obtain ⟨_, -, h⟩ := h
  exact dataLit_checkableA h

theorem Decls.placed_bodies_checkableA {ds : Decls} {S : Val} {oj : Option Data}
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    ∀ d, d ∈ (ds.placed S oj).1 → d.2.CheckableA := by
  intro d hd
  have hI := inlinedDoc_checkableA (c := ds.writesRel S)
    (tmplSub_checkableA (rn := fun n => (ds.relNames S).contains n && !ds.recursiveB n)
      (rt := ds.copyTargets S (ds.copyNames S)) (dataAt_checkableA (ds := ds) (S := S) (oj := oj)) hb hS
      (ds.length + S.size + ds.bodiesSize + 1)) hb hS
  simp only [Decls.placed, List.mem_append, List.mem_map, List.mem_filterMap] at hd
  rcases hd with ((⟨d', hd', rfl⟩ | hd) | ⟨u, -, hu⟩) | ⟨p, -, rfl⟩
  · unfold Val.placedBody
    split
    · exact atUses_checkableA dataAt_checkableA (hI.1 d' hd') _ _
    · exact placed_checkableA (atUses_checkableA dataAt_checkableA (hI.1 d' hd') _ _) _
  · exact copies_checkableA dataAt_checkableA hI.1 hI.2 _ _ d hd
  · split at hu
    · obtain ⟨w, hw, rfl⟩ := Option.map_eq_some_iff.mp hu
      exact dataAt_checkableA _ w hw
    · exact nomatch hu
  · exact .path

/-- The schema with its uses read as copies, the data met into each copy
of a place it writes at, is a term the checker can read. -/
theorem Decls.placed_checkableA {ds : Decls} {S : Val} {oj : Option Data}
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    (ds.placed S oj).2.CheckableA :=
  placedT_checkableA (atUses_checkableA dataAt_checkableA
    (inlinedDoc_checkableA (c := ds.writesRel S)
      (tmplSub_checkableA (rn := fun n => (ds.relNames S).contains n && !ds.recursiveB n)
        (rt := ds.copyTargets S (ds.copyNames S)) (dataAt_checkableA (ds := ds) (S := S) (oj := oj)) hb hS
        (ds.length + S.size + ds.bodiesSize + 1)) hb hS).2 _ []) []

/-! ## Reading a spread at each member keeps a term checkable -/

theorem ntSpread_checkableA {spread : Option Val} (hs : ∀ s, spread = some s → s.CheckableA) :
    ∀ s, ntSpread spread = some s → s.CheckableA := by
  intro s h
  cases spread with
  | none => exact nomatch h
  | some t =>
    simp only [ntSpread, Option.some.injEq] at h
    subst h
    split
    · exact .any
    · exact hs t rfl

theorem mem_ntFields {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ ntFields fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.neutral :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_ntItems {items : List Val} {w : Val} : w ∈ ntItems items ↔ ∃ v, v ∈ items ∧ w = v.neutral :=
  mem_mapItems rfl fun _ _ => rfl

theorem relAny_checkableA {v : Val} (h : v.CheckableA) : (relAny v).CheckableA := by
  unfold relAny
  split
  · exact .any
  · exact h

theorem relWhole_checkableA {v : Val} (h : v.CheckableA) : (relWhole v).CheckableA := by
  unfold relWhole
  split
  · exact h
  · exact .any

theorem mem_rbFields {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ rbFields fs → ∃ v, (k, o, v) ∈ fs ∧ w = v.relBlank :=
  Iff.mp (mem_mapFields rfl fun _ _ _ _ => rfl)

theorem mem_rbItems {items : List Val} {w : Val} : w ∈ rbItems items → ∃ v, v ∈ items ∧ w = v.relBlank :=
  Iff.mp (mem_mapItems rfl fun _ _ => rfl)

theorem relBlank_checkableA {v : Val} (h : v.CheckableA) : v.relBlank.CheckableA := by
  induction h with
  | @map fs spread closed _ hs ihf _ =>
    refine .map (fun k o w hm => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_rbFields hm
    exact ihf k o v hv
  | @list items spread closed _ hs ihi _ =>
    refine .list (fun w hm => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_rbItems hm
    exact ihi v hv
  | meet _ _ iha ihb => exact .meet iha ihb
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | len hc _ => exact relAny_checkableA (.len hc)
  | or ha _ => exact relAny_checkableA (.or ha)
  | pref hx _ => exact relAny_checkableA (.pref hx)
  | nof hn hcs _ _ => exact relAny_checkableA (.nof hn hcs)
  | call ha _ => exact relAny_checkableA (.call ha)
  | must hc _ => exact relAny_checkableA (.must hc)
  | when hc ht he _ _ _ => exact relAny_checkableA (.when hc ht he)
  | contains hc hn _ _ => exact relAny_checkableA (.contains hc hn)
  | rest ht h1 h2 h3 _ _ _ _ => exact relAny_checkableA (.rest ht h1 h2 h3)
  | selectKey hp hr hd _ _ _ => exact relAny_checkableA (.selectKey hp hr hd)
  | selectLit hp hr hd _ _ _ => exact relAny_checkableA (.selectLit hp hr hd)
  | _ => exact relAny_checkableA (by constructor <;> assumption)

theorem mem_rpFields {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ rpFields fs → ∃ v, (k, o, v) ∈ fs ∧ w = v.relPart := by
  induction fs with
  | nil => simp [rpFields]
  | cons f fs ih =>
    obtain ⟨k', o', v'⟩ := f
    simp only [rpFields]
    split
    · simp only [List.mem_cons, Prod.mk.injEq]
      rintro (⟨rfl, rfl, rfl⟩ | hm)
      · exact ⟨v', Or.inl ⟨rfl, rfl, rfl⟩, rfl⟩
      · obtain ⟨v, hv, rfl⟩ := ih hm
        exact ⟨v, Or.inr hv, rfl⟩
    · intro hm
      obtain ⟨v, hv, rfl⟩ := ih hm
      exact ⟨v, List.mem_cons_of_mem _ hv, rfl⟩

theorem mem_rpItems {items : List Val} {w : Val} : w ∈ rpItems items → ∃ v, v ∈ items ∧ w = v.relPart :=
  Iff.mp (mem_mapItems rfl fun _ _ => rfl)

theorem relPart_checkableA {v : Val} (h : v.CheckableA) : v.relPart.CheckableA := by
  induction h with
  | @map fs spread closed _ hs ihf _ =>
    refine .map (fun k o w hm => ?_) (fun _ h => nomatch h)
    obtain ⟨v, hv, rfl⟩ := mem_rpFields hm
    exact ihf k o v hv
  | @list items spread closed _ hs ihi _ =>
    refine .list (fun w hm => ?_) (fun _ h => nomatch h)
    obtain ⟨v, hv, rfl⟩ := mem_rpItems hm
    exact ihi v hv
  | meet _ _ iha ihb => exact .meet iha ihb
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | len hc _ => exact relWhole_checkableA (.len hc)
  | or ha _ => exact relWhole_checkableA (.or ha)
  | pref hx _ => exact relWhole_checkableA (.pref hx)
  | nof hn hcs _ _ => exact relWhole_checkableA (.nof hn hcs)
  | call ha _ => exact relWhole_checkableA (.call ha)
  | must hc _ => exact relWhole_checkableA (.must hc)
  | when hc ht he _ _ _ => exact relWhole_checkableA (.when hc ht he)
  | contains hc hn _ _ => exact relWhole_checkableA (.contains hc hn)
  | rest ht h1 h2 h3 _ _ _ _ => exact relWhole_checkableA (.rest ht h1 h2 h3)
  | selectKey hp hr hd _ _ _ => exact relWhole_checkableA (.selectKey hp hr hd)
  | selectLit hp hr hd _ _ _ => exact relWhole_checkableA (.selectLit hp hr hd)
  | _ => exact relWhole_checkableA (by constructor <;> assumption)

theorem ntArgs_checkableA {f : Fn} {args : List Val} (ha : ∀ a, a ∈ args → a.CheckableA)
    (iha : ∀ a, a ∈ args → a.neutral.CheckableA) : ∀ a, a ∈ ntArgs f args → a.CheckableA := by
  intro a hm
  unfold ntArgs at hm
  split at hm
  · rename_i d t
    split at hm
    · simp only [List.mem_cons, List.mem_nil_iff, or_false] at hm
      rcases hm with rfl | rfl
      · exact ha _ (by simp)
      · exact relBlank_checkableA (iha t (by simp))
    · split at hm
      · simp only [List.mem_cons, List.mem_nil_iff, or_false] at hm
        rcases hm with rfl | rfl
        · exact ha _ (by simp)
        · exact iha t (by simp)
      · exact ha a hm
  · rename_i d t k
    split at hm
    · simp only [List.mem_cons, List.mem_nil_iff, or_false] at hm
      rcases hm with rfl | rfl | rfl
      · exact ha _ (by simp)
      · exact relBlank_checkableA (iha t (by simp))
      · exact ha _ (by simp)
    · exact ha a hm
  · rename_i v
    split at hm
    · simp only [List.mem_singleton] at hm
      rw [hm]; exact iha v (by simp)
    · exact ha a hm
  · exact ha a hm

theorem neutral_checkableA {v : Val} (h : v.CheckableA) : v.neutral.CheckableA := by
  induction h with
  | @map fs spread closed _ hs ihf _ =>
    refine .map (fun k o w hm => ?_) (ntSpread_checkableA hs)
    obtain ⟨v, hv, rfl⟩ := mem_ntFields.mp hm
    exact ihf k o v hv
  | @list items spread closed _ hs ihi _ =>
    refine .list (fun w hm => ?_) (ntSpread_checkableA hs)
    obtain ⟨v, hv, rfl⟩ := mem_ntItems.mp hm
    exact ihi v hv
  | meet _ _ iha ihb => exact .meet iha ihb
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | len hc _ => exact .len hc
  | or ha _ => exact .or ha
  | pref hx _ => exact .pref hx
  | nof hn hcs _ _ => exact .nof hn hcs
  | call ha iha => exact .call (ntArgs_checkableA ha iha)
  | must hc _ => exact .must hc
  | when hc ht he _ _ _ => exact .when hc ht he
  | contains hc hn _ _ => exact .contains hc hn
  | rest ht h1 h2 h3 _ _ _ _ => exact .rest ht h1 h2 h3
  | selectKey hp hr hd _ _ _ => exact .selectKey hp hr hd
  | selectLit hp hr hd _ _ _ => exact .selectLit hp hr hd
  | _ => (constructor <;> assumption)

theorem memberSpread_checkableA {v s : Val} (h : v.CheckableA) (hs : v.memberSpread = some s) : s.CheckableA := by
  unfold Val.memberSpread at hs
  split at hs
  · split at hs
    · injection hs with hs
      subst hs
      cases h with
      | map _ h => exact h _ rfl
    · exact nomatch hs
  · split at hs
    · injection hs with hs
      subst hs
      cases h with
      | list _ h => exact h _ rfl
    · exact nomatch hs
  · exact nomatch hs

theorem genTemplate_checkableA {v u : Val} (h : v.CheckableA) (hg : v.genTemplate = some u) : u.CheckableA := by
  unfold Val.genTemplate at hg
  split at hg
  · split at hg
    · injection hg with hg
      subst hg
      cases h with
      | call ha => exact relPart_checkableA (ha _ (by simp))
    · exact nomatch hg
  · split at hg
    · injection hg with hg
      subst hg
      cases h with
      | call ha => exact relPart_checkableA (ha _ (by simp))
    · exact nomatch hg
  · split at hg
    · injection hg with hg
      subst hg
      cases h with
      | call ha => exact relPart_checkableA (ha _ (by simp))
    · exact nomatch hg
  · exact nomatch hg

/-- A step that reads a name's bodies where it stands leaves terms the
checker can read, where the schema and the bodies are such terms. -/
theorem landStepD_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA)
    {i : Val × List Seg} (hi : i.1.CheckableA) :
    (∀ u, u ∈ (ds.landStepD S i).1 → u.CheckableA) ∧ (∀ j, j ∈ (ds.landStepD S i).2 → j.1.CheckableA) := by
  unfold Decls.landStepD
  split
  · refine ⟨fun _ h => (nomatch h), fun j hj => ?_⟩
    simp only [List.mem_map, List.mem_filter] at hj
    obtain ⟨d, ⟨hd, -⟩, rfl⟩ := hj
    exact hb d hd
  · exact landStep_checkableA hS hi

theorem landingD_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    ∀ (n : ℕ) (items : List (Val × List Seg)), (∀ i, i ∈ items → i.1.CheckableA) →
      ∀ u, u ∈ ds.landingD S n items → u.CheckableA
  | 0, _, _, _, h => by simp [Decls.landingD] at h
  | _ + 1, [], _, _, h => by simp [Decls.landingD] at h
  | n + 1, i :: rest, hi, u, h => by
    have hs := landStepD_checkableA hb hS (hi i List.mem_cons_self)
    simp only [Decls.landingD, List.mem_append] at h
    rcases h with h | h
    · exact hs.1 u h
    · refine landingD_checkableA hb hS n _ (fun j hj => ?_) u h
      rw [List.mem_append] at hj
      rcases hj with hj | hj
      · exact hs.2 j hj
      · exact hi j (List.mem_cons_of_mem _ hj)

theorem landedRels_checkableA {root : Val} {base p : List Seg} :
    ∀ u, u ∈ root.landedRels false base p → u.CheckableA := by
  intro u hu
  simp only [Val.landedRels, List.mem_filterMap] at hu
  obtain ⟨q, -, hq⟩ := hu
  split at hq
  · split at hq
    · rename_i h
      have h' := ((Bool.and_eq_true _ _).mp h).2
      simp only [Bool.false_or] at h'
      exact putW_checkableA ((Val.checkableAB_iff _).mp h') _ hq
    · exact absurd hq (by simp)
  · exact absurd hq (by simp)

theorem noData_checkableA : ∀ (p : List Seg) (w : Val), (fun _ : List Seg => (none : Option Val)) p = some w →
    w.CheckableA := fun _ _ h => by simp at h

theorem instancesAt_checkableA {ds : Decls} {P root : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hP : P.CheckableA) (base p : List Seg) : ∀ u, u ∈ ds.instancesAt P root base p → u.CheckableA := by
  intro u hu
  simp only [Decls.instancesAt, List.mem_flatMap, List.mem_append, List.mem_filterMap] at hu
  obtain ⟨w, hw, hu⟩ := hu
  have hw' := landingD_checkableA hb hP _ [(P, p)] (fun i hi => by
    simp only [List.mem_cons, List.mem_nil_iff, or_false] at hi
    subst hi
    exact hP) w hw
  rcases hu with (⟨s, hs, t, -, ht⟩ | ⟨g, hg, t, -, ht⟩) | hl
  · exact putW_checkableA (neutral_checkableA (placed_checkableA (atUses_checkableA noData_checkableA
      ((memberSpread_checkableA hw' (Option.mem_toList.mp hs)).atKey _) _ _) _)) _ ht
  · exact putW_checkableA (neutral_checkableA (placed_checkableA (atUses_checkableA noData_checkableA
      (genTemplate_checkableA hw' (Option.mem_toList.mp hg)) _ _) _)) _ ht
  · split at hl
    · have hw : (w.checkableAB && ds.all (·.2.checkableAB)) = true := by
        simp only [Bool.and_eq_true, List.all_eq_true]
        exact ⟨(Val.checkableAB_iff _).mpr hw', fun d hd => (Val.checkableAB_iff _).mpr (hb d hd)⟩
      rw [hw] at hl
      exact landedRels_checkableA u hl
    · exact absurd hl (by simp)

theorem membersRead_checkableA {ds : Decls} {P : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hP : P.CheckableA) (root : Val) (base : List Seg) : (ds.membersRead P root base).CheckableA := by
  unfold Decls.membersRead
  split
  · refine foldl_meet_checkableA _ (neutral_checkableA hP) fun u hu => ?_
    obtain ⟨p, -, hu⟩ := List.mem_flatMap.mp hu
    exact instancesAt_checkableA hb hP base p u hu
  · exact hP

/-! ### A result not taken stays checkable -/

section
variable {tmpl : Bool}

theorem mem_utFields {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ utFields tmpl fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.untakenAt tmpl :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_utPairs {ps : List (Val × Val)} {p r : Val} :
    (p, r) ∈ utPairs tmpl ps ↔ ∃ p₀ r₀, (p₀, r₀) ∈ ps ∧ p = p₀.untakenAt tmpl ∧ r = r₀.untakenAt tmpl :=
  mem_mapPairs rfl fun _ _ _ => rfl

theorem mem_utItems {items : List Val} {w : Val} :
    w ∈ utItems tmpl items ↔ ∃ v, v ∈ items ∧ w = v.untakenAt tmpl :=
  mem_mapItems rfl fun _ _ => rfl

theorem utSpread_eq {spread : Option Val} {t : Val} :
    utSpread tmpl spread = some t ↔ ∃ s, spread = some s ∧ t = s.untakenAt tmpl :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_utCovers {cs : List Cover} {c' : Cover} :
    c' ∈ utCovers tmpl cs ↔
      ∃ c, c ∈ cs ∧ c' = (utSpread tmpl c.1, utSpread tmpl c.2.1, utSpread tmpl c.2.2) := by
  induction cs with
  | nil => simp [utCovers]
  | cons c cs ih =>
    obtain ⟨a, k, m⟩ := c
    simp only [utCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨d, hd, rfl⟩)
      · exact ⟨(a, k, m), .inl rfl, rfl⟩
      · exact ⟨d, .inr hd, rfl⟩
    · rintro ⟨d, rfl | hd, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨d, hd, rfl⟩

theorem mem_utArms {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ utArms tmpl arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.untakenAt tmpl :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem utMember_checkableA {spread : Option Val}
    (ih : ∀ s, spread = some s → (s.untakenAt tmpl).CheckableA) :
    ∀ t, utMember tmpl spread = some t → t.CheckableA := by
  intro t ht
  cases spread with
  | none => exact nomatch ht
  | some s =>
    simp only [utMember, Option.some.injEq] at ht
    subst ht
    split
    · exact .any
    · exact ih s rfl

theorem utArgs_checkableA {gen : Bool} : ∀ {args : List Val},
    (∀ a, a ∈ args → ∀ t, (a.untakenAt t).CheckableA) → ∀ a, a ∈ utArgs tmpl gen args → a.CheckableA
  | [], _, _, hm => nomatch hm
  | [d], ih, a, hm => by
    simp only [utArgs, List.mem_cons, List.not_mem_nil, or_false] at hm
    subst hm
    exact ih d List.mem_cons_self tmpl
  | d :: t :: ks, ih, a, hm => by
    simp only [utArgs, List.mem_cons] at hm
    rcases hm with rfl | rfl | hm
    · exact ih d List.mem_cons_self tmpl
    · exact ih t (List.mem_cons_of_mem _ List.mem_cons_self) (tmpl || gen)
    · obtain ⟨v, hv, rfl⟩ := mem_utItems.mp hm
      exact ih v (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hv)) tmpl
end

/-- A term the checker can read, read as one of a result not taken, in a
generator's template or out of one, is one it can read. -/
theorem untakenAt_checkableA {v : Val} (h : v.CheckableA) : ∀ tmpl, (v.untakenAt tmpl).CheckableA := by
  induction h with
  | len _ ih => exact fun t => .len (ih t)
  | @map fs spread closed _ _ ihf ihs =>
    intro t
    refine .map ?_ (utMember_checkableA fun s hs => ihs s hs t)
    intro k o w hm
    obtain ⟨v, hv, rfl⟩ := mem_utFields.mp hm
    exact ihf k o v hv t
  | @list items spread closed _ _ ihi ihs =>
    intro t
    refine .list ?_ (utMember_checkableA fun s hs => ihs s hs t)
    intro w hm
    obtain ⟨v, hv, rfl⟩ := mem_utItems.mp hm
    exact ihi v hv t
  | @or arms _ ih =>
    intro t
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_utArms.mp hm
    exact ih r a ha t
  | pref _ ih => exact fun t => .pref (ih t)
  | ride _ ih => exact fun t => .ride (ih t)
  | link _ _ ihv iht => exact fun t => .link (ihv t) (iht t)
  | meet _ _ iha ihb => exact fun t => .meet (iha t) (ihb t)
  | path => intro t; simp only [Val.untakenAt]; split <;> constructor
  | @nof n cs _ _ ihn ihcs =>
    intro t
    refine .nof (ihn t) fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_utItems.mp hm
    exact ihcs c hc t
  | @call f args _ ih => exact fun _ => .call (utArgs_checkableA ih)
  | must _ ih => exact fun t => .must (ih t)
  | @when c t e _ _ _ ihc iht ihe =>
    intro tm
    refine .when (ihc tm) (iht tm) fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := utSpread_eq.mp he
    exact ihe s hs tm
  | contains _ _ ihc ihn => exact fun t => .contains (ihc t) (ihn t)
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    intro tm
    refine .rest (iht tm) ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_utCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := utSpread_eq.mp hv
      exact ih1 c hc s hs tm
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_utCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := utSpread_eq.mp hv
      exact ih2 c hc s hs tm
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_utCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := utSpread_eq.mp hv
      exact ih3 c hc s hs tm
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    intro t
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_utPairs.mp hm
      exact ihp p₀ r₀ hm₀ t
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_utPairs.mp hm
      exact ihr p₀ r₀ hm₀ t
    · obtain ⟨e₀, he₀, rfl⟩ := utSpread_eq.mp he
      exact ihd e₀ he₀ t
  | @selectLit sc arms d _ _ _ ihp ihr ihd =>
    intro t
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨p₀, r₀, hm₀, rfl, -⟩ := mem_utPairs.mp hm
      exact ihp p₀ r₀ hm₀ t
    · obtain ⟨p₀, r₀, hm₀, -, rfl⟩ := mem_utPairs.mp hm
      exact ihr p₀ r₀ hm₀ t
    · obtain ⟨e₀, he₀, rfl⟩ := utSpread_eq.mp he
      exact ihd e₀ he₀ t
  | _ => intro t; simp only [Val.untakenAt]; (constructor <;> assumption)

/-- A term the checker can read, read as a result not taken, is one it
can read. -/
theorem untaken_checkableA {v : Val} (h : v.CheckableA) : v.untaken.CheckableA :=
  untakenAt_checkableA h false

section
variable {W : Decls}

theorem mem_rtFields {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ rtFields W fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.readTaken W :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_rtItems {items : List Val} {w : Val} : w ∈ rtItems W items ↔ ∃ v, v ∈ items ∧ w = v.readTaken W :=
  mem_mapItems rfl fun _ _ => rfl

theorem rtSpread_eq {spread : Option Val} {t : Val} :
    rtSpread W spread = some t ↔ ∃ s, spread = some s ∧ t = s.readTaken W :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_rtCovers {cs : List Cover} {c' : Cover} :
    c' ∈ rtCovers W cs ↔ ∃ c, c ∈ cs ∧ c' = (rtSpread W c.1, rtSpread W c.2.1, rtSpread W c.2.2) := by
  induction cs with
  | nil => simp [rtCovers]
  | cons c cs ih =>
    obtain ⟨a, k, m⟩ := c
    simp only [rtCovers, List.mem_cons, ih]
    constructor
    · rintro (rfl | ⟨d, hd, rfl⟩)
      · exact ⟨(a, k, m), .inl rfl, rfl⟩
      · exact ⟨d, .inr hd, rfl⟩
    · rintro ⟨d, rfl | hd, rfl⟩
      · exact .inl rfl
      · exact .inr ⟨d, hd, rfl⟩

theorem mem_rtArms {arms : List (ℕ × Val)} {r : ℕ} {b : Val} :
    (r, b) ∈ rtArms W arms ↔ ∃ a, (r, a) ∈ arms ∧ b = a.readTaken W :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem rtPairs_checkableA {t : Option ℕ} : ∀ (arms : List (Val × Val)) (i : ℕ),
    (∀ p r, (p, r) ∈ arms → p.CheckableA) → (∀ p r, (p, r) ∈ arms → r.CheckableA) →
    (∀ p r, (p, r) ∈ arms → (r.readTaken W).CheckableA) →
    (∀ p r, (p, r) ∈ rtPairs W t i arms → p.CheckableA) ∧ (∀ p r, (p, r) ∈ rtPairs W t i arms → r.CheckableA)
  | [], _, _, _, _ => ⟨fun _ _ h => (nomatch h), fun _ _ h => (nomatch h)⟩
  | (p', r') :: ps, i, hp, hr, ih => by
    have rest := rtPairs_checkableA (t := t) ps (i + 1) (fun p r hm => hp p r (List.mem_cons_of_mem _ hm))
      (fun p r hm => hr p r (List.mem_cons_of_mem _ hm)) (fun p r hm => ih p r (List.mem_cons_of_mem _ hm))
    simp only [rtPairs, List.mem_cons, Prod.mk.injEq]
    refine ⟨fun p r h => ?_, fun p r h => ?_⟩
    · rcases h with ⟨rfl, -⟩ | h
      · exact hp _ _ List.mem_cons_self
      · exact rest.1 p r h
    · rcases h with ⟨-, rfl⟩ | h
      · split
        · exact ih p' r' List.mem_cons_self
        · exact untaken_checkableA (hr p' r' List.mem_cons_self)
      · exact rest.2 p r h

theorem rtResult_checkableA (own : Bool) {d : Option Val} (hd : ∀ e, d = some e → e.CheckableA)
    (ih : ∀ e, d = some e → (e.readTaken W).CheckableA) : ∀ e, rtResult W own d = some e → e.CheckableA := by
  intro e h
  cases d with
  | none => exact nomatch h
  | some e' =>
    simp only [rtResult, Option.some.injEq] at h
    subst h
    split
    · exact ih e' rfl
    · exact untaken_checkableA (hd e' rfl)

/-- A term the checker can read, each result its selections don't take
read as not taken, is one it can read. -/
theorem readTaken_checkableA {v : Val} (h : v.CheckableA) : (v.readTaken W).CheckableA := by
  induction h with
  | len _ ih => exact .len ih
  | @map fs spread closed _ _ ihf ihs =>
    refine .map ?_ ?_
    · intro k o w hm
      obtain ⟨v, hv, rfl⟩ := mem_rtFields.mp hm
      exact ihf k o v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := rtSpread_eq.mp ht
      exact ihs s hs
  | @list items spread closed _ _ ihi ihs =>
    refine .list ?_ ?_
    · intro w hm
      obtain ⟨v, hv, rfl⟩ := mem_rtItems.mp hm
      exact ihi v hv
    · intro t ht
      obtain ⟨s, hs, rfl⟩ := rtSpread_eq.mp ht
      exact ihs s hs
  | @or arms _ ih =>
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_rtArms.mp hm
    exact ih r a ha
  | pref _ ih => exact .pref ih
  | ride _ ih => exact .ride ih
  | link _ _ ihv iht => exact .link ihv iht
  | meet _ _ iha ihb => exact .meet iha ihb
  | @nof n cs _ _ ihn ihcs =>
    refine .nof ihn fun w hm => ?_
    obtain ⟨c, hc, rfl⟩ := mem_rtItems.mp hm
    exact ihcs c hc
  | @call f args _ ih =>
    refine .call fun w hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_rtItems.mp hm
    exact ih a ha
  | must _ ih => exact .must ih
  | @when c t e _ _ _ ihc iht ihe =>
    refine .when ihc iht fun e' he => ?_
    obtain ⟨s, hs, rfl⟩ := rtSpread_eq.mp he
    exact ihe s hs
  | contains _ _ ihc ihn => exact .contains ihc ihn
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    refine .rest iht ?_ ?_ ?_
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_rtCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := rtSpread_eq.mp hv
      exact ih1 c hc s hs
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_rtCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := rtSpread_eq.mp hv
      exact ih2 c hc s hs
    · intro c' hc' v hv
      obtain ⟨c, hc, rfl⟩ := mem_rtCovers.mp hc'
      obtain ⟨s, hs, rfl⟩ := rtSpread_eq.mp hv
      exact ih3 c hc s hs
  | @selectKey arms d hp hr hd _ ihr ihd =>
    have hpr := rtPairs_checkableA (W := W) (t := W.taken .key arms d) arms 0 hp hr ihr
    exact .selectKey hpr.1 hpr.2 (rtResult_checkableA _ hd ihd)
  | @selectLit sc arms d hp hr hd _ ihr ihd =>
    have hpr := rtPairs_checkableA (W := W) (t := W.taken (.lit sc) arms d) arms 0 hp hr ihr
    exact .selectLit hpr.1 hpr.2 (rtResult_checkableA _ hd ihd)
  | _ => simp only [Val.readTaken]; (constructor <;> assumption)
end

/-- A document the checker can read, each result its selections don't
take read as not taken, is one it can read. -/
theorem Decls.readTaken_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) (W : Decls) :
    (∀ d, d ∈ (ds.readTaken S W).1 → d.2.CheckableA) ∧ (ds.readTaken S W).2.CheckableA := by
  refine ⟨fun d hd => ?_, _root_.Aontu.readTaken_checkableA hS⟩
  simp only [Decls.readTaken, List.mem_map] at hd
  obtain ⟨d', hd', rfl⟩ := hd
  exact _root_.Aontu.readTaken_checkableA (hb d' hd')

section
variable {ds : Decls} {W : Option Decls} {root : Val} {base : List Seg}

theorem arFields_checkableA : ∀ (fs : List (String × Bool × Val)) (pos : List Seg),
    (∀ k o v, (k, o, v) ∈ fs → ∀ pos, (ds.armsRead W root base pos v).CheckableA) →
    ∀ k o w, (k, o, w) ∈ ds.arFields W root base pos fs → w.CheckableA
  | [], _, _, _, _, _, h => nomatch h
  | (k', o', v') :: fs, pos, ih, k, o, w, h => by
    simp only [Decls.arFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨-, -, rfl⟩ | h
    · exact ih k' o' v' List.mem_cons_self _
    · exact arFields_checkableA fs pos (fun k o v hv => ih k o v (List.mem_cons_of_mem _ hv)) k o w h

theorem arElems_checkableA : ∀ (items : List Val) (pos : List Seg) (i : ℕ),
    (∀ v, v ∈ items → ∀ pos, (ds.armsRead W root base pos v).CheckableA) →
    ∀ w, w ∈ ds.arElems W root base pos i items → w.CheckableA
  | [], _, _, _, _, h => nomatch h
  | v :: vs, pos, i, ih, w, h => by
    simp only [Decls.arElems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ih v List.mem_cons_self _
    · exact arElems_checkableA vs pos (i + 1) (fun v hv => ih v (List.mem_cons_of_mem _ hv)) w h

theorem arPairs_checkableA (hb : ∀ d, d ∈ ds → d.2.CheckableA) {t : Option ℕ} :
    ∀ (arms : List (Val × Val)) (pos : List Seg) (i : ℕ),
    (∀ p r, (p, r) ∈ arms → p.CheckableA) → (∀ p r, (p, r) ∈ arms → r.CheckableA) →
    (∀ p r, (p, r) ∈ arms → ∀ pos, (ds.armsRead W root base pos r).CheckableA) →
    (∀ p r, (p, r) ∈ ds.arPairs W root base pos t i arms → p.CheckableA) ∧
      (∀ p r, (p, r) ∈ ds.arPairs W root base pos t i arms → r.CheckableA)
  | [], _, _, _, _, _ => ⟨fun _ _ h => (nomatch h), fun _ _ h => (nomatch h)⟩
  | (p', r') :: ps, pos, i, hp, hr, ih => by
    have rest := arPairs_checkableA hb (t := t) ps pos (i + 1) (fun p r hm => hp p r (List.mem_cons_of_mem _ hm))
      (fun p r hm => hr p r (List.mem_cons_of_mem _ hm)) (fun p r hm => ih p r (List.mem_cons_of_mem _ hm))
    simp only [Decls.arPairs, List.mem_cons, Prod.mk.injEq]
    refine ⟨fun p r h => ?_, fun p r h => ?_⟩
    · rcases h with ⟨rfl, -⟩ | h
      · exact hp _ _ List.mem_cons_self
      · exact rest.1 p r h
    · rcases h with ⟨-, rfl⟩ | h
      · split
        · exact membersRead_checkableA hb (ih p' r' List.mem_cons_self _) _ _
        · exact untaken_checkableA (hr p' r' List.mem_cons_self)
      · exact rest.2 p r h

theorem arResult_checkableA (hb : ∀ d, d ∈ ds → d.2.CheckableA) (pos : List Seg) (own : Bool) {d : Option Val}
    (hd : ∀ e, d = some e → e.CheckableA)
    (ih : ∀ e, d = some e → ∀ pos, (ds.armsRead W root base pos e).CheckableA) :
    ∀ e, ds.arResult W root base pos own d = some e → e.CheckableA := by
  intro e h
  cases d with
  | none => exact nomatch h
  | some e' =>
    simp only [Decls.arResult, Option.some.injEq] at h
    subst h
    split
    · exact membersRead_checkableA hb (ih e' rfl _) _ _
    · exact untaken_checkableA (hd e' rfl)

/-- A term with each selection's results read where the selection stands
is one the checker can read. -/
theorem armsRead_checkableA (hb : ∀ d, d ∈ ds → d.2.CheckableA) {v : Val} (h : v.CheckableA) :
    ∀ pos, (ds.armsRead W root base pos v).CheckableA := by
  induction h with
  | @map fs spread closed _ hs ihf _ =>
    intro pos
    exact .map (arFields_checkableA fs pos ihf) hs
  | @list items spread closed _ hs ihi _ =>
    intro pos
    exact .list (arElems_checkableA items pos 0 ihi) hs
  | meet _ _ iha ihb => exact fun pos => .meet (iha pos) (ihb pos)
  | ride _ ih => exact fun pos => .ride (ih pos)
  | link _ ht ih _ => exact fun pos => .link (ih pos) ht
  | len hc _ => exact fun _ => .len hc
  | or ha _ => exact fun _ => .or ha
  | pref hx _ => exact fun _ => .pref hx
  | nof hn hcs _ _ => exact fun _ => .nof hn hcs
  | call ha _ => exact fun _ => .call ha
  | must hc _ => exact fun _ => .must hc
  | when hc ht he _ _ _ => exact fun _ => .when hc ht he
  | contains hc hn _ _ => exact fun _ => .contains hc hn
  | rest ht h1 h2 h3 _ _ _ _ => exact fun _ => .rest ht h1 h2 h3
  | @selectKey arms d hp hr hd _ ihr ihd =>
    intro pos
    have hpr := arPairs_checkableA hb (t := W.bind fun w => w.taken .key arms d) arms pos 0 hp hr ihr
    exact .selectKey hpr.1 hpr.2 (arResult_checkableA hb pos _ hd ihd)
  | @selectLit s arms d hp hr hd _ ihr ihd =>
    intro pos
    have hpr := arPairs_checkableA hb (t := W.bind fun w => w.taken (.lit s) arms d) arms pos 0 hp hr ihr
    exact .selectLit hpr.1 hpr.2 (arResult_checkableA hb pos _ hd ihd)
  | _ => exact fun _ => by constructor <;> assumption
end

/-- A body read at its own place is a term the checker can read. -/
theorem ownRead_checkableA {ds : Decls} {W : Option Decls} {d : String × Val}
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hd : d.2.CheckableA) : (ds.ownRead W d).CheckableA :=
  membersRead_checkableA hb (armsRead_checkableA hb hd _) _ _

/-- The term at a path in a term the checker can read is one it can read. -/
theorem at_checkableA : ∀ (p : List Seg) {v w : Val}, v.CheckableA → v.at p = some w → w.CheckableA
  | [], _, _, hv, h => by
    simp only [Val.at, Option.some.injEq] at h
    exact h ▸ hv
  | .key k :: p, v, w, hv, h => by
    have hu := Val.checkableA_unride hv
    simp only [Val.at] at h
    split at h
    · rename_i fs _ _ hm
      rw [hm] at hu
      cases hu with
      | map hf _ =>
        split at h
        · rename_i f hfind
          exact at_checkableA p (hf f.1 f.2.1 f.2.2 (List.mem_of_find?_eq_some hfind)) h
        · exact absurd h (by simp)
    · exact absurd h (by simp)
  | .idx i :: p, v, w, hv, h => by
    have hu := Val.checkableA_unride hv
    simp only [Val.at] at h
    split at h
    · rename_i items _ _ hm
      rw [hm] at hu
      cases hu with
      | list hi _ =>
        split at h
        · rename_i x hx
          exact at_checkableA p (hi x (List.mem_of_getElem? hx)) h
        · exact absurd h (by simp)
    · exact absurd h (by simp)
  | .var _ :: _, _, _, _, h => by simp [Val.at] at h
  | .up _ :: _, _, _, _, h => by simp [Val.at] at h
  | .node :: _, _, _, _, h => by simp [Val.at] at h
  | .lands _ :: _, _, _, _, h => by simp [Val.at] at h
  | .global :: _, _, _, _, h => by simp [Val.at] at h
  | .own _ :: p, v, w, hv, h => by
    have hu := Val.checkableA_unride hv
    simp only [Val.at] at h
    split at h
    · rename_i fs _ _ hm
      rw [hm] at hu
      cases hu with
      | map hf _ =>
        split at h
        · rename_i f hfind
          exact at_checkableA p (hf f.1 f.2.1 f.2.2 (List.mem_of_find?_eq_some hfind)) h
        · exact absurd h (by simp)
    · exact absurd h (by simp)

/-- The term at a written path in a term the checker can read is one it
can read. -/
theorem oneArm_checkableA : ∀ {v : Val}, v.CheckableA → v.oneArm.CheckableA
  | .or [(_, a)], .or ha => by
    simp only [Val.oneArm]
    exact oneArm_checkableA (ha _ a List.mem_cons_self)
  | .ride _ _ _, .ride h => by simp only [Val.oneArm]; exact oneArm_checkableA h
  | .link _ _, .link h _ => by simp only [Val.oneArm]; exact oneArm_checkableA h
  | .or [], h | .or (_ :: _ :: _), h => by simp only [Val.oneArm]; exact h
  | .integer, h | .float, h | .biginteger, h | .bigdecimal, h | .number, h | .string, h
  | .anyString, h | .boolean, h | .mapKind, h | .listKind, h | .pathKind, h | .typedKind _, h
  | .lit _, h
  | .min _, h | .max _, h | .above _, h | .beneath _, h | .neq _, h | .mulof _, h | .len _, h
  | .unique _, h | .re _, h | .format _, h | .grammar _, h | .any, h | .nil, h | .absent, h
  | .nothing, h | .map _ _ _, h | .list _ _ _, h | .pref _ _, h | .meet _ _, h | .alias _, h
  | .path _, h | .addr _, h | .nof _ _, h | .must _ _, h | .when _ _ _, h | .contains _ _, h
  | .rest _ _, h | .select _ _ _, h | .filter _ _, h | .call _ _, h | .key, h | .keyUp _, h
  | .hole, h => by simp only [Val.oneArm]; exact h

theorem atW_checkableA : ∀ (p : List Seg) {v w : Val}, v.CheckableA → v.atW p = some w → w.CheckableA
  | [], _, _, hv, h => by
    simp only [Val.atW, Option.some.injEq] at h
    exact h ▸ hv
  | s :: p, v, w, hv, h => by
    simp only [Val.atW] at h
    split at h
    · rename_i t _
      split at h
      · rename_i u hu
        exact atW_checkableA p (at_checkableA [t] (oneArm_checkableA hv) hu) h
      · exact absurd h (by simp)
    · exact absurd h (by simp)

/-- A path with no step names the term it starts at. -/
theorem Val.atU_nil (v : Val) : v.atU [] = v := by
  cases v <;> simp only [Val.atU]

theorem atUFields_cases : ∀ (fs : List (String × Bool × Val)) (k : String) (p : List Seg),
    atUFields fs k p = .any ∨ ∃ k' o v, (k', o, v) ∈ fs ∧ atUFields fs k p = v.atU p
  | [], _, _ => .inl (by simp only [atUFields])
  | (k', o, v) :: fs, k, p => by
    simp only [atUFields]
    split
    · exact .inr ⟨k', o, v, List.mem_cons_self, rfl⟩
    · rcases atUFields_cases fs k p with h | ⟨k'', o', v', hm, h⟩
      · exact .inl h
      · exact .inr ⟨k'', o', v', List.mem_cons_of_mem _ hm, h⟩

theorem atUItems_cases : ∀ (items : List Val) (i : ℕ) (p : List Seg),
    atUItems items i p = .any ∨ ∃ v, v ∈ items ∧ atUItems items i p = v.atU p
  | [], _, _ => .inl (by simp only [atUItems])
  | v :: _, 0, p => .inr ⟨v, List.mem_cons_self, by simp only [atUItems]⟩
  | _ :: vs, i + 1, p => by
    simp only [atUItems]
    rcases atUItems_cases vs i p with h | ⟨v', hm, h⟩
    · exact .inl h
    · exact .inr ⟨v', List.mem_cons_of_mem _ hm, h⟩

theorem mem_atUArms : ∀ {arms : List (Val × Val)} {p : List Seg} {c w : Val},
    (c, w) ∈ atUArms arms p → ∃ r, (c, r) ∈ arms ∧ w = r.atU p
  | [], _, _, _, h => by simp only [atUArms, List.not_mem_nil] at h
  | (c', r') :: arms, p, c, w, h => by
    simp only [atUArms, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl⟩ | h
    · exact ⟨r', List.mem_cons_self, rfl⟩
    · obtain ⟨r, hr, rfl⟩ := mem_atUArms h
      exact ⟨r, List.mem_cons_of_mem _ hr, rfl⟩

theorem intoArms_checkableA {x y w : Val} (hx : x.CheckableA) (hy : y.CheckableA)
    (h : x.intoArms y = some w) : w.CheckableA := by
  cases hx with
  | selectKey hp hr hd =>
    simp only [Val.intoArms, Option.some.injEq] at h
    subst h
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨a, ha, he⟩ := List.mem_map.mp hm
      simp only [Prod.mk.injEq] at he
      exact he.1 ▸ hp a.1 a.2 ha
    · obtain ⟨a, ha, he⟩ := List.mem_map.mp hm
      simp only [Prod.mk.injEq] at he
      exact he.2 ▸ .meet (hr a.1 a.2 ha) hy
    · obtain ⟨e', he', rfl⟩ := Option.map_eq_some_iff.mp he
      exact .meet (hd e' he') hy
  | selectLit hp hr hd =>
    simp only [Val.intoArms, Option.some.injEq] at h
    subst h
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨a, ha, he⟩ := List.mem_map.mp hm
      simp only [Prod.mk.injEq] at he
      exact he.1 ▸ hp a.1 a.2 ha
    · obtain ⟨a, ha, he⟩ := List.mem_map.mp hm
      simp only [Prod.mk.injEq] at he
      exact he.2 ▸ .meet (hr a.1 a.2 ha) hy
    · obtain ⟨e', he', rfl⟩ := Option.map_eq_some_iff.mp he
      exact .meet (hd e' he') hy
  | _ => simp [Val.intoArms] at h

theorem besideU_checkableA {x y : Val} (hx : x.CheckableA) (hy : y.CheckableA) :
    (x.besideU y).CheckableA := by
  unfold Val.besideU
  cases h1 : x.intoArms y with
  | some w => simp only [Option.some_or, Option.getD_some]; exact intoArms_checkableA hx hy h1
  | none =>
    simp only [Option.none_or]
    cases h2 : y.intoArms x with
    | some w => simp only [Option.getD_some]; exact intoArms_checkableA hy hx h2
    | none => simp only [Option.getD_none]; exact .meet hx hy

/-- The term a path names where a selection waits is one the checker
can read, in a term it can read. -/
theorem atU_checkableA {v : Val} (h : v.CheckableA) : ∀ p, (v.atU p).CheckableA := by
  intro p
  cases p with
  | nil => rw [Val.atU_nil]; exact h
  | cons s p =>
    induction h generalizing s p with
    | @map fs spread closed hf hs ihf _ =>
      simp only [Val.atU]
      split
      · rename_i t _
        rcases atUFields_cases fs t.text p with h | ⟨k', o, v, hm, h⟩
        · rw [h]; exact .any
        · rw [h]
          cases p with
          | nil => rw [Val.atU_nil]; exact hf k' o v hm
          | cons s' p' => exact ihf k' o v hm s' p'
      · exact .any
    | @list items spread closed hi hs ihi _ =>
      simp only [Val.atU]
      split
      · rename_i i _
        rcases atUItems_cases items i p with h | ⟨v, hm, h⟩
        · rw [h]; exact .any
        · rw [h]
          cases p with
          | nil => rw [Val.atU_nil]; exact hi v hm
          | cons s' p' => exact ihi v hm s' p'
      · exact .any
    | meet _ _ iha ihb => simp only [Val.atU]; exact besideU_checkableA (iha s p) (ihb s p)
    | ride _ ih => simp only [Val.atU]; exact ih s p
    | link _ _ ih _ => simp only [Val.atU]; exact ih s p
    | @or arms ha ih =>
      match arms, ha, ih with
      | [(_, a)], _, ih => simp only [Val.atU]; exact ih _ a List.mem_cons_self s p
      | [], _, _ => simp only [Val.atU]; exact .any
      | _ :: _ :: _, _, _ => simp only [Val.atU]; exact .any
    | @selectKey arms d hp hr hd _ ihr ihd =>
      simp only [Val.atU]
      refine .selectKey (fun c w hm => ?_) (fun c w hm => ?_) (fun e he => ?_)
      · obtain ⟨r, hr', -⟩ := mem_atUArms hm; exact hp c r hr'
      · obtain ⟨r, hr', rfl⟩ := mem_atUArms hm; exact ihr c r hr' s p
      · cases d with
        | none => simp only [atUOpt] at he; exact absurd he (by simp)
        | some e' => simp only [atUOpt, Option.some.injEq] at he; exact he ▸ ihd e' rfl s p
    | @selectLit sc arms d hp hr hd _ ihr ihd =>
      simp only [Val.atU]
      refine .selectLit (fun c w hm => ?_) (fun c w hm => ?_) (fun e he => ?_)
      · obtain ⟨r, hr', -⟩ := mem_atUArms hm; exact hp c r hr'
      · obtain ⟨r, hr', rfl⟩ := mem_atUArms hm; exact ihr c r hr' s p
      · cases d with
        | none => simp only [atUOpt] at he; exact absurd he (by simp)
        | some e' => simp only [atUOpt, Option.some.injEq] at he; exact he ▸ ihd e' rfl s p
    | _ => simp only [Val.atU]; exact .any

theorem Decls.pathAt_checkableA {ds : Decls} {root w : Val} {p : List Seg} (hr : root.CheckableA)
    (h : ds.pathAt root p = some w) : w.CheckableA := by
  unfold Decls.pathAt at h
  cases hq : p.mapM ds.bindSeg with
  | none => rw [hq] at h; exact absurd h (by simp)
  | some q => rw [hq] at h; exact atW_checkableA q hr h

theorem foldl_meetBodies_checkableA :
    ∀ (bs : Decls) {acc : Val}, acc.CheckableA → (∀ d, d ∈ bs → d.2.CheckableA) →
      (bs.foldl (fun acc d => .meet acc d.2) acc).CheckableA
  | [], _, h, _ => h
  | b :: bs, _, h, hb =>
    foldl_meetBodies_checkableA bs (.meet h (hb b List.mem_cons_self)) fun d hd => hb d (List.mem_cons_of_mem _ hd)

theorem Decls.bodyAt_checkableA {ds : Decls} {w : Val} {p : List Seg}
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (h : ds.bodyAt p = some w) : w.CheckableA := by
  unfold Decls.bodyAt at h
  split at h
  · split at h
    · exact absurd h (by simp)
    · exact Decls.pathAt_checkableA (normaliseD_checkableA hb (readU_checkableA hb
        (foldl_meetBodies_checkableA _ .any fun d hd => hb d (List.mem_filter.mp hd).1))) h
  · exact absurd h (by simp)

theorem Decls.waitAt_checkableA {ds : Decls} {roots : List Val} {w : Val} {p : List Seg}
    (hr : ∀ root, root ∈ roots → root.CheckableA) (h : ds.waitAt roots p = some w) : w.CheckableA := by
  unfold Decls.waitAt at h
  split at h
  · rename_i root q hf _
    split at h
    · simp only [Option.some.injEq] at h
      exact h ▸ atU_checkableA (hr root (List.mem_reverse.mp (List.mem_of_find?_eq_some hf))) q
    · exact absurd h (by simp)
  · exact absurd h (by simp)

theorem Decls.pathIn_checkableA {ds : Decls} {roots bs : List Val} {w : Val} {p : List Seg}
    (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hr : ∀ root, root ∈ roots → root.CheckableA) (hbs : ∀ root, root ∈ bs → root.CheckableA)
    (h : ds.pathIn roots p bs = some w) : w.CheckableA := by
  unfold Decls.pathIn at h
  have hw : ∀ u, ds.waitAt (if ownPath p then bs else roots) p = some u → u.CheckableA := fun u hu => by
    split at hu
    · exact Decls.waitAt_checkableA hbs hu
    · exact Decls.waitAt_checkableA hr hu
  cases hf : roots.findSome? (fun root => ds.pathAt root p) with
  | none =>
    rw [hf, Option.none_or] at h
    cases hg : (if ownPath p then (bs.findSome? fun root => ds.pathAt root p).or (ds.bodyAt p) else none) with
    | none =>
      rw [hg, Option.none_or] at h
      exact hw w h
    | some u =>
      rw [hg, Option.some_or, Option.some.injEq] at h
      subst h
      split at hg
      · cases hb' : bs.findSome? (fun root => ds.pathAt root p) with
        | none =>
          rw [hb', Option.none_or] at hg
          exact Decls.bodyAt_checkableA hb hg
        | some u' =>
          rw [hb', Option.some_or, Option.some.injEq] at hg
          obtain ⟨root, hm, hw'⟩ := List.exists_of_findSome?_eq_some hb'
          exact hg ▸ Decls.pathAt_checkableA (hbs root hm) hw'
      · exact absurd hg (by simp)
  | some u =>
    rw [hf, Option.some_or, Option.some_or, Option.some.injEq] at h
    obtain ⟨root, hm, hw'⟩ := List.exists_of_findSome?_eq_some hf
    exact h ▸ Decls.pathAt_checkableA (hr root hm) hw'

theorem Decls.dataBody_checkableA {ds : Decls} {p : List Seg} {w : Val} (h : w.CheckableA) :
    (ds.dataBody p w).CheckableA := by
  unfold Decls.dataBody
  split
  · exact h
  · exact keysIn_checkableA h _ _

theorem Decls.ofPaths_checkableA {ds : Decls} {roots bs us : List Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hr : ∀ root, root ∈ roots → root.CheckableA) (hbs : ∀ root, root ∈ bs → root.CheckableA)
    (ps : List (List Seg)) : ∀ d, d ∈ ds.ofPaths roots ps bs us → d.2.CheckableA := by
  intro d hd
  simp only [Decls.ofPaths, List.mem_append, List.mem_filterMap] at hd
  rcases hd with ⟨p, -, hp⟩ | ⟨p, -, hp⟩
  · cases hw : ds.pathIn roots p bs with
    | none => rw [hw] at hp; exact absurd hp (by simp)
    | some w =>
      rw [hw] at hp
      simp only [Option.map_some, Option.some.injEq] at hp
      rw [← hp]
      exact named_checkableA (Decls.pathIn_checkableA hb hr hbs hw)
  · split at hp
    · cases hw : ds.pathIn roots p bs with
      | none => rw [hw] at hp; exact absurd hp (by simp)
      | some w =>
        rw [hw] at hp
        simp only [Option.map_some, Option.some.injEq] at hp
        rw [← hp]
        exact named_checkableA (Decls.dataBody_checkableA (Decls.pathIn_checkableA hb hr hbs hw))
    · exact absurd hp (by simp)

/-! ## Reading results apart keeps a term checkable -/

/-- A term whose parts `f` keeps checkable stays checkable read by `f`,
where `f` leaves a key and a literal, a checkable selection's only
scrutinees, as they stand. -/
theorem overKids_checkableA {f : List Seg → Val → Val}
    (hf : ∀ (pos : List Seg) {v : Val}, v.CheckableA → (f pos v).CheckableA)
    (hk : ∀ pos, f pos .key = .key) (hl : ∀ pos s, f pos (.lit s) = .lit s)
    (pos : List Seg) {v : Val} (h : v.CheckableA) : (v.overKids f pos).CheckableA := by
  have opt : ∀ {pos : List Seg} {o : Option Val} {w : Val}, (∀ s, o = some s → s.CheckableA) →
      o.map (f pos) = some w → w.CheckableA := by
    intro pos o w ho hw
    obtain ⟨s, hs, rfl⟩ := Option.map_eq_some_iff.mp hw
    exact hf _ (ho s hs)
  have items : ∀ {pos : List Seg} {vs : List Val}, (∀ v, v ∈ vs → v.CheckableA) →
      ∀ w, w ∈ vs.map (f pos) → w.CheckableA := by
    intro pos vs hvs w hw
    obtain ⟨v, hv, rfl⟩ := List.mem_map.mp hw
    exact hf _ (hvs v hv)
  have pats : ∀ {pos : List Seg} {ps : List (Val × Val)}, (∀ p r, (p, r) ∈ ps → p.CheckableA) →
      (∀ p r, (p, r) ∈ ps → r.CheckableA) →
      ∀ p r, (p, r) ∈ ps.map (fun a => (f pos a.1, f pos a.2)) → p.CheckableA ∧ r.CheckableA := by
    intro pos ps hp hr p r hm
    obtain ⟨⟨p₀, r₀⟩, hm₀, he⟩ := List.mem_map.mp hm
    cases he
    exact ⟨hf _ (hp p₀ r₀ hm₀), hf _ (hr p₀ r₀ hm₀)⟩
  cases h with
  | len h => exact .len (hf _ h)
  | map hfs hs =>
    refine .map (fun k o w hm => ?_) fun t ht => opt hs ht
    obtain ⟨⟨k₀, o₀, w₀⟩, hm₀, he⟩ := List.mem_map.mp hm
    cases he
    exact hf _ (hfs k₀ o₀ w₀ hm₀)
  | list hi hs =>
    refine .list (fun w hw => ?_) fun t ht => opt hs ht
    obtain ⟨e, he, rfl⟩ := List.mem_map.mp hw
    exact hf _ (hi _ (List.fst_mem_of_mem_zipIdx he))
  | or ha =>
    refine .or fun r a hm => ?_
    obtain ⟨⟨r₀, a₀⟩, hm₀, he⟩ := List.mem_map.mp hm
    cases he
    exact hf _ (ha r₀ a₀ hm₀)
  | pref h => exact .pref (hf _ h)
  | meet ha hb => exact .meet (hf _ ha) (hf _ hb)
  | nof hn hcs => exact .nof (hf _ hn) (items hcs)
  | call ha => exact .call (items ha)
  | must h => exact .must (hf _ h)
  | when hc ht he => exact .when (hf _ hc) (hf _ ht) fun e' h => opt he h
  | contains hc hn => exact .contains (hf _ hc) (hf _ hn)
  | rest ht h1 h2 h3 =>
    refine .rest (hf _ ht) ?_ ?_ ?_ <;>
      (intro c hc v hv
       obtain ⟨c₀, hc₀, rfl⟩ := List.mem_map.mp hc)
    · exact opt (h1 c₀ hc₀) hv
    · exact opt (h2 c₀ hc₀) hv
    · exact opt (h3 c₀ hc₀) hv
  | ride h => exact .ride (hf _ h)
  | link hv ht => exact .link (hf _ hv) (hf _ ht)
  | selectKey hp hr hd =>
    simp only [Val.overKids, hk]
    exact .selectKey (fun p r hm => (pats hp hr p r hm).1) (fun p r hm => (pats hp hr p r hm).2)
      fun e he => opt hd he
  | selectLit hp hr hd =>
    simp only [Val.overKids, hl]
    exact .selectLit (fun p r hm => (pats hp hr p r hm).1) (fun p r hm => (pats hp hr p r hm).2)
      fun e he => opt hd he
  | _ => simp only [Val.overKids]; (constructor <;> assumption)

theorem withLabel_checkableA {l : Data} {v : Val} (h : v.CheckableA) : (v.withLabel l).CheckableA := by
  unfold Val.withLabel
  split
  · have arm : ∀ {p r : Val} {arms : List (Val × Val)} {m : Record},
        (∀ q w, (q, w) ∈ (p, r) :: arms → q.CheckableA) → (∀ q w, (q, w) ∈ (p, r) :: arms → w.CheckableA) →
        ∀ q w, (q, w) ∈ (Val.ride .metadata p m, r) :: arms → q.CheckableA ∧ w.CheckableA := by
      intro p r arms m hp hr q w hm
      rcases List.mem_cons.mp hm with he | hm
      · cases he; exact ⟨.ride (hp p r List.mem_cons_self), hr p r List.mem_cons_self⟩
      · exact ⟨hp q w (List.mem_cons_of_mem _ hm), hr q w (List.mem_cons_of_mem _ hm)⟩
    cases h with
    | selectKey hp hr hd =>
      exact .selectKey (fun q w hm => (arm hp hr q w hm).1) (fun q w hm => (arm hp hr q w hm).2) hd
    | selectLit hp hr hd =>
      exact .selectLit (fun q w hm => (arm hp hr q w hm).1) (fun q w hm => (arm hp hr q w hm).2) hd
  · exact h

theorem labelF_checkableA : ∀ (n : ℕ) (pos : List Seg) {v : Val}, v.CheckableA → (v.labelF n pos).CheckableA
  | 0, _, _, h => h
  | n + 1, pos, v, h => by
    have hv := overKids_checkableA (f := Val.labelF n) (fun pos {_} h => labelF_checkableA n pos h)
      (fun pos => by cases n <;> rfl) (fun pos s => by cases n <;> rfl) pos h
    unfold Val.labelF
    split
    · split
      · exact hv
      · exact withLabel_checkableA hv
    · exact hv

theorem apartF_checkableA (l : Data) (nm : ℕ → String → String) :
    ∀ (n : ℕ) (o : Option ℕ) {v : Val}, v.CheckableA → (v.apartF l nm n o).CheckableA
  | 0, _, _, h => h
  | n + 1, o, v, h => by
    have ih := fun (o : Option ℕ) {v : Val} (h : v.CheckableA) => apartF_checkableA l nm n o h
    have hv := overKids_checkableA (f := fun _ => Val.apartF l nm n o) (fun _ {_} h => ih o h)
      (fun _ => by cases n <;> cases o <;> rfl) (fun _ s => by cases n <;> cases o <;> rfl) [] h
    unfold Val.apartF
    split
    · exact .alias
    · rename_i s arms d
      split
      · have hs : (∀ p r, (p, r) ∈ arms → p.CheckableA) ∧ (∀ p r, (p, r) ∈ arms → r.CheckableA) ∧
            ∀ e, d = some e → e.CheckableA := by
          cases h with
          | selectKey hp hr hd => exact ⟨hp, hr, hd⟩
          | selectLit hp hr hd => exact ⟨hp, hr, hd⟩
        split
        · rename_i i
          refine ih _ ?_
          cases ha : (arms.map (·.2))[i]? with
          | some r =>
            obtain ⟨a, ha', rfl⟩ := List.mem_map.mp (List.mem_of_getElem? ha)
            exact hs.2.1 a.1 a.2 ha'
          | none =>
            cases d with
            | some e => exact hs.2.2 e rfl
            | none => exact .nil
        · have hp : ∀ p r, (p, r) ∈ arms.zipIdx.map (fun a =>
              (Val.apartF l nm n none a.1.1, Val.apartF l nm n (some a.2) a.1.2)) →
              p.CheckableA ∧ r.CheckableA := by
            intro p r hm
            obtain ⟨a, ha, he⟩ := List.mem_map.mp hm
            cases he
            have hm' := List.fst_mem_of_mem_zipIdx ha
            exact ⟨ih _ (hs.1 _ _ hm'), ih _ (hs.2.1 _ _ hm')⟩
          have hd : ∀ e, d.map (Val.apartF l nm n (some arms.length)) = some e → e.CheckableA := by
            intro e he
            obtain ⟨e₀, he₀, rfl⟩ := Option.map_eq_some_iff.mp he
            exact ih _ (hs.2.2 e₀ he₀)
          cases h with
          | selectKey => exact .selectKey (fun p r hm => (hp p r hm).1) (fun p r hm => (hp p r hm).2) hd
          | selectLit => exact .selectLit (fun p r hm => (hp p r hm).1) (fun p r hm => (hp p r hm).2) hd
      · exact hv
    · exact hv

/-- A document whose every body and whose schema the checker can read. -/
abbrev Decls.ReadableDoc (d : Decls × Val) : Prop := (∀ b, b ∈ d.1 → b.2.CheckableA) ∧ d.2.CheckableA

theorem Decls.labelled_checkableA {ds : Decls} {S : Val} {d : Decls × Val} (h : Decls.ReadableDoc d) :
    Decls.ReadableDoc (ds.labelled S d) := by
  unfold Decls.labelled
  split
  · refine ⟨fun b hb => ?_, labelF_checkableA _ _ h.2⟩
    obtain ⟨b₀, hb₀, rfl⟩ := List.mem_map.mp hb
    exact labelF_checkableA _ _ (h.1 b₀ hb₀)
  · exact h

theorem Decls.apartAt_checkableA {d : Decls × Val} (k : ℕ) (c : Data × ℕ) (h : Decls.ReadableDoc d) :
    Decls.ReadableDoc (Decls.apartAt d k c) := by
  refine ⟨fun b hb => ?_, apartF_checkableA _ _ _ _ h.2⟩
  simp only [Decls.apartAt, List.mem_append, List.mem_map, List.mem_flatMap, List.mem_filter] at hb
  rcases hb with ⟨b₀, hb₀, rfl⟩ | ⟨i, -, b₀, ⟨hb₀, -⟩, rfl⟩
  · exact apartF_checkableA _ _ _ _ (h.1 b₀ hb₀)
  · exact apartF_checkableA _ _ _ _ (h.1 b₀ hb₀)

theorem Decls.apart_checkableA : ∀ (cs : List (Data × ℕ)) {d : Decls × Val}, Decls.ReadableDoc d →
    Decls.ReadableDoc (Decls.apart cs d)
  | [], _, h => h
  | c :: cs, d, h => by
    unfold Decls.apart
    split
    · exact h
    · exact Decls.apart_checkableA cs (Decls.apartAt_checkableA _ _ h)

/-! ## A lifted name keeps a term checkable -/

theorem mem_paFields {f : Val → Val} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ paFields f fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.parented f :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_paItems {f : Val → Val} {items : List Val} {w : Val} :
    w ∈ paItems f items ↔ ∃ v, v ∈ items ∧ w = v.parented f :=
  mem_mapItems rfl fun _ _ => rfl

theorem paSpread_eq {f : Val → Val} {spread : Option Val} {t : Val} :
    paSpread f spread = some t ↔ ∃ s, spread = some s ∧ t = s.parented f :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_paArms {f : Val → Val} {arms : List (ℕ × Val)} {r : ℕ} {w : Val} :
    (r, w) ∈ paArms f arms ↔ ∃ a, (r, a) ∈ arms ∧ w = a.parented f :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem mem_paPairs {f : Val → Val} : ∀ {ps : List (Val × Val)} {p r : Val},
    (p, r) ∈ paPairs f ps → ∃ r₀, (p, r₀) ∈ ps ∧ r = r₀.parented f
  | (p₀, r₀) :: ps, p, r, h => by
    simp only [paPairs, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl⟩ | h
    · exact ⟨r₀, List.mem_cons_self, rfl⟩
    · obtain ⟨r₁, h₁, h₂⟩ := mem_paPairs h
      exact ⟨r₁, List.mem_cons_of_mem _ h₁, h₂⟩

theorem parented_checkableA {f : Val → Val} (hf : ∀ v, v.CheckableA → (f v).CheckableA) {v : Val}
    (h : v.CheckableA) : (v.parented f).CheckableA := by
  induction h with
  | @pref r x hx ih =>
    simp only [Val.parented]
    split
    · refine .or fun r' a hm => ?_
      simp only [List.mem_cons, Prod.mk.injEq, List.mem_nil_iff, or_false] at hm
      rcases hm with ⟨-, rfl⟩ | ⟨-, rfl⟩
      · exact ih
      · exact .ride (hf _ hx)
    · exact .pref ih
  | @map fs spread closed _ _ ihf ihs =>
    refine .map (fun k o w hm => ?_) (fun t ht => ?_)
    · obtain ⟨v, hv, rfl⟩ := mem_paFields.mp hm
      exact ihf k o v hv
    · obtain ⟨s, hs, rfl⟩ := paSpread_eq.mp ht
      exact ihs s hs
  | @list items spread closed _ _ ihi ihs =>
    refine .list (fun w hm => ?_) (fun t ht => ?_)
    · obtain ⟨v, hv, rfl⟩ := mem_paItems.mp hm
      exact ihi v hv
    · obtain ⟨s, hs, rfl⟩ := paSpread_eq.mp ht
      exact ihs s hs
  | @or arms _ ih =>
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_paArms.mp hm
    exact ih r a ha
  | meet _ _ iha ihb => exact .meet iha ihb
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | @call g args ha ih =>
    simp only [Val.parented]
    split
    · refine .call fun w hm => ?_
      obtain ⟨a, ha, rfl⟩ := mem_paItems.mp hm
      exact ih a ha
    · exact .call ha
  | @selectKey arms d hp _ _ _ ihr ihd =>
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨r₀, hm₀, -⟩ := mem_paPairs hm
      exact hp p r₀ hm₀
    · obtain ⟨r₀, hm₀, rfl⟩ := mem_paPairs hm
      exact ihr p r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := paSpread_eq.mp he
      exact ihd e₀ he₀
  | @selectLit sc arms d hp _ _ _ ihr ihd =>
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨r₀, hm₀, -⟩ := mem_paPairs hm
      exact hp p r₀ hm₀
    · obtain ⟨r₀, hm₀, rfl⟩ := mem_paPairs hm
      exact ihr p r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := paSpread_eq.mp he
      exact ihd e₀ he₀
  | _ => simp only [Val.parented]; (constructor <;> assumption)

theorem mem_upFields {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ upFields fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.unparented :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_upItems {items : List Val} {w : Val} : w ∈ upItems items ↔ ∃ v, v ∈ items ∧ w = v.unparented :=
  mem_mapItems rfl fun _ _ => rfl

theorem upSpread_eq {spread : Option Val} {t : Val} :
    upSpread spread = some t ↔ ∃ s, spread = some s ∧ t = s.unparented :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_upArms {arms : List (ℕ × Val)} {r : ℕ} {w : Val} :
    (r, w) ∈ upArms arms ↔ ∃ a, (r, a) ∈ arms ∧ w = a.unparented :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem mem_upPairs : ∀ {ps : List (Val × Val)} {p r : Val},
    (p, r) ∈ upPairs ps → ∃ r₀, (p, r₀) ∈ ps ∧ r = r₀.unparented
  | (p₀, r₀) :: ps, p, r, h => by
    simp only [upPairs, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl⟩ | h
    · exact ⟨r₀, List.mem_cons_self, rfl⟩
    · obtain ⟨r₁, h₁, h₂⟩ := mem_upPairs h
      exact ⟨r₁, List.mem_cons_of_mem _ h₁, h₂⟩

theorem ofArms_checkableA {arms : List (ℕ × Val)} (h : ∀ r a, (r, a) ∈ arms → a.CheckableA) :
    (ofArms arms).CheckableA := by
  unfold ofArms
  split
  · exact .pref (h _ _ List.mem_cons_self)
  · exact .or h

theorem unparented_checkableA {v : Val} (h : v.CheckableA) : v.unparented.CheckableA := by
  induction h with
  | pref _ ih => exact .pref ih
  | @map fs spread closed _ _ ihf ihs =>
    refine .map (fun k o w hm => ?_) (fun t ht => ?_)
    · obtain ⟨v, hv, rfl⟩ := mem_upFields.mp hm
      exact ihf k o v hv
    · obtain ⟨s, hs, rfl⟩ := upSpread_eq.mp ht
      exact ihs s hs
  | @list items spread closed _ _ ihi ihs =>
    refine .list (fun w hm => ?_) (fun t ht => ?_)
    · obtain ⟨v, hv, rfl⟩ := mem_upItems.mp hm
      exact ihi v hv
    · obtain ⟨s, hs, rfl⟩ := upSpread_eq.mp ht
      exact ihs s hs
  | @or arms _ ih =>
    refine ofArms_checkableA fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_upArms.mp hm
    exact ih r a ha
  | meet _ _ iha ihb => exact .meet iha ihb
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | @call g args ha ih =>
    simp only [Val.unparented]
    split
    · refine .call fun w hm => ?_
      obtain ⟨a, ha, rfl⟩ := mem_upItems.mp hm
      exact ih a ha
    · exact .call ha
  | @selectKey arms d hp _ _ _ ihr ihd =>
    refine .selectKey (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨r₀, hm₀, -⟩ := mem_upPairs hm
      exact hp p r₀ hm₀
    · obtain ⟨r₀, hm₀, rfl⟩ := mem_upPairs hm
      exact ihr p r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := upSpread_eq.mp he
      exact ihd e₀ he₀
  | @selectLit sc arms d hp _ _ _ ihr ihd =>
    refine .selectLit (fun p r hm => ?_) (fun p r hm => ?_) (fun e he => ?_)
    · obtain ⟨r₀, hm₀, -⟩ := mem_upPairs hm
      exact hp p r₀ hm₀
    · obtain ⟨r₀, hm₀, rfl⟩ := mem_upPairs hm
      exact ihr p r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := upSpread_eq.mp he
      exact ihd e₀ he₀
  | _ => simp only [Val.unparented]; (constructor <;> assumption)

/-! ## An opened name keeps a term checkable -/

theorem mem_cbFields {g : Val → Val} {shut : Bool} {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val} :
    (k, o, w) ∈ cbFields g shut fs ↔ ∃ v, (k, o, v) ∈ fs ∧ w = v.copiesBy g shut :=
  mem_mapFields rfl fun _ _ _ _ => rfl

theorem mem_cbItems {g : Val → Val} {shut : Bool} {items : List Val} {w : Val} :
    w ∈ cbItems g shut items ↔ ∃ v, v ∈ items ∧ w = v.copiesBy g shut :=
  mem_mapItems rfl fun _ _ => rfl

theorem cbSpread_eq {g : Val → Val} {shut : Bool} {spread : Option Val} {t : Val} :
    cbSpread g shut spread = some t ↔ ∃ s, spread = some s ∧ t = s.copiesBy g shut :=
  mapSpread_eq rfl fun _ => rfl

theorem mem_cbArms {g : Val → Val} {shut : Bool} {arms : List (ℕ × Val)} {r : ℕ} {w : Val} :
    (r, w) ∈ cbArms g shut arms ↔ ∃ a, (r, a) ∈ arms ∧ w = a.copiesBy g shut :=
  mem_mapArms rfl fun _ _ _ => rfl

theorem mem_cbPairs {g : Val → Val} {shut : Bool} : ∀ {ps : List (Val × Val)} {p r : Val},
    (p, r) ∈ cbPairs g shut ps → ∃ r₀, (p, r₀) ∈ ps ∧ r = r₀.copiesBy g shut
  | (p', r') :: ps, p, r, h => by
    simp only [cbPairs, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl⟩ | h
    · exact ⟨r', List.mem_cons_self .., rfl⟩
    · obtain ⟨r₁, h₁, h₂⟩ := mem_cbPairs h
      exact ⟨r₁, List.mem_cons_of_mem _ h₁, h₂⟩

theorem openedName_checkableA : ∀ {v w : Val}, v.openedName = some w → w.CheckableA
  | .alias n, w, h => by
    simp only [Val.openedName] at h
    split at h <;> cases h
    exact .alias
  | .ride (.sealed _) v _, w, h => openedName_checkableA (v := v) h

theorem openedCopy_checkableA {vs : List Val} (h : ∀ v, v ∈ vs → v.CheckableA) : (openedCopy vs).CheckableA := by
  unfold openedCopy
  split
  · next v =>
    cases he : v.openedName with
    | none => exact .call h
    | some w => exact openedName_checkableA he
  · exact .call h

theorem copiesBy_checkableA {g : Val → Val} (hg : ∀ v, v.CheckableA → (g v).CheckableA) {v : Val}
    (h : v.CheckableA) : ∀ shut, (v.copiesBy g shut).CheckableA := by
  have pairs : ∀ {shut : Bool} {arms : List (Val × Val)} {p r : Val}, (p, r) ∈ cbPairs g shut arms →
      (∀ p r, (p, r) ∈ arms → ∀ shut, (r.copiesBy g shut).CheckableA) → r.CheckableA := by
    intro shut arms p r hm ih
    obtain ⟨r₀, hm₀, rfl⟩ := mem_cbPairs hm
    exact ih p r₀ hm₀ shut
  induction h with
  | @map fs spread closed _ _ ihf ihs =>
    intro shut
    refine .map (fun k o w hm => ?_) (fun t ht => ?_)
    · obtain ⟨v, hv, rfl⟩ := mem_cbFields.mp hm
      exact ihf k o v hv _
    · obtain ⟨s, hs, rfl⟩ := cbSpread_eq.mp ht
      exact ihs s hs _
  | @list items spread closed _ _ ihi ihs =>
    intro shut
    refine .list (fun w hm => ?_) (fun t ht => ?_)
    · obtain ⟨v, hv, rfl⟩ := mem_cbItems.mp hm
      exact ihi v hv _
    · obtain ⟨s, hs, rfl⟩ := cbSpread_eq.mp ht
      exact ihs s hs _
  | @or arms _ ih =>
    intro shut
    refine .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_cbArms.mp hm
    exact ih r a ha _
  | pref _ ih => exact fun shut => .pref (ih shut)
  | meet _ _ iha ihb => exact fun shut => .meet (iha _) (ihb _)
  | @ride k v r _ ih =>
    intro shut
    cases k with
    | opened => exact .ride (hg _ (ih false))
    | _ => exact .ride (ih _)
  | link _ _ ih iht => exact fun shut => .link (ih shut) (iht false)
  | len _ ih => exact fun _ => .len (ih false)
  | @call f args ha ih =>
    intro shut
    have hi : ∀ w, w ∈ cbItems g false args → w.CheckableA := fun w hm => by
      obtain ⟨v, hv, rfl⟩ := mem_cbItems.mp hm
      exact ih v hv false
    cases f with
    | copy =>
      simp only [Val.copiesBy]
      split
      · exact openedCopy_checkableA hi
      · refine openedCopy_checkableA fun w hm => ?_
        obtain ⟨v, hv, rfl⟩ := List.mem_map.mp hm
        exact hg v (hi v hv)
    | _ => exact .call hi
  | @selectKey arms d hp _ _ _ ihr ihd =>
    intro shut
    refine .selectKey (fun p r hm => ?_) (fun p r hm => pairs hm ihr) (fun e he => ?_)
    · obtain ⟨r₀, hm₀, -⟩ := mem_cbPairs hm
      exact hp p r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := cbSpread_eq.mp he
      exact ihd e₀ he₀ shut
  | @selectLit sc arms d hp _ _ _ ihr ihd =>
    intro shut
    refine .selectLit (fun p r hm => ?_) (fun p r hm => pairs hm ihr) (fun e he => ?_)
    · obtain ⟨r₀, hm₀, -⟩ := mem_cbPairs hm
      exact hp p r₀ hm₀
    · obtain ⟨e₀, he₀, rfl⟩ := cbSpread_eq.mp he
      exact ihd e₀ he₀ shut
  | _ => intro shut; simp only [Val.copiesBy]; (constructor <;> assumption)

theorem Decls.openedIn_checkableA {ds : Decls} {v : Val} (h : v.CheckableA) : (ds.openedIn v).CheckableA :=
  Val.walk_checkableA (fun v w he hv => by
    split at he
    · split at he <;> cases he
      exact .alias
    · exact nomatch he) (fun _ he _ hv => by cases he; exact hv) (fun _ h => h) h

theorem Decls.withOpens_checkableA {d : Decls × Val} (h : Decls.ReadableDoc d) :
    Decls.ReadableDoc (d.1.withOpens d.2) := by
  have hg : ∀ v : Val, v.CheckableA → (if d.1.reachesRec v then d.1.openedIn v else v).CheckableA := fun v hv => by
    split
    · exact Decls.openedIn_checkableA hv
    · exact hv
  have hd : ∀ e, e ∈ (d.1.map fun e => (e.1, e.2.copiesBy
      (fun v => if d.1.reachesRec v then d.1.openedIn v else v) false)) → e.2.CheckableA := fun e he => by
    obtain ⟨e', he', rfl⟩ := List.mem_map.mp he
    exact copiesBy_checkableA hg (h.1 e' he') false
  refine ⟨fun e he => ?_, copiesBy_checkableA hg h.2 false⟩
  rcases List.mem_append.mp he with he | he
  · exact hd e he
  · obtain ⟨n, -, rfl⟩ := List.mem_map.mp he
    refine .map (fun k o v hv => ?_) (fun _ h => nomatch h)
    simp only [List.mem_cons, Prod.mk.injEq, List.mem_nil_iff, or_false] at hv
    rcases hv with ⟨-, -, rfl⟩ | ⟨-, -, rfl⟩
    · exact .alias
    · exact Decls.openedIn_checkableA (Val.CheckableA.lifted
        (getD_checkableA (fun _ hx => Decls.env_checkableA hd hx) .any))

theorem Decls.lift_checkableA {ds : Decls} {v : Val} (h : v.CheckableA) : (ds.lift v).CheckableA := by
  have up : ∀ x : Val, x.CheckableA → (x.super.mapNames fun n =>
      if 0 < liftDepth n || ds.recursiveB n then some (.alias (liftName n)) else none).CheckableA := fun x hx => by
    refine mapNames_checkableA (fun n w hw => ?_) hx.super
    split at hw
    · cases hw
      exact .alias
    · exact nomatch hw
  unfold Decls.lift
  split
  · next x =>
    cases h with
    | call h => exact .call fun w hw => List.mem_singleton.mp hw ▸ up x (h x List.mem_cons_self)
  · exact up _ h

theorem liftHeld_checkableA {v b : Val} (h : v.CheckableA) (hb : liftHeld v = some b) : b.CheckableA := by
  unfold liftHeld at hb
  split at hb
  · cases hb
    cases h with
    | map hf _ => exact hf _ _ _ (List.mem_cons_of_mem _ List.mem_cons_self)
  · exact nomatch hb

theorem Decls.withLifts_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ d, d ∈ ds.withLifts S → d.2.CheckableA := by
  intro d hd
  simp only [Decls.withLifts, List.mem_append, List.mem_map] at hd
  rcases hd with hd | ⟨n, -, rfl⟩
  · exact hb d hd
  · refine .map (fun k o v hv => ?_) (fun _ h => nomatch h)
    simp only [List.mem_cons, Prod.mk.injEq, List.mem_nil_iff, or_false] at hv
    rcases hv with ⟨-, -, rfl⟩ | ⟨-, -, rfl⟩
    · exact .alias
    · refine unparented_checkableA ?_
      cases he : ds.env (liftBase n) with
      | none => exact .any
      | some b =>
        have h := Decls.env_checkableA hb he
        simp only [Option.map_some, Option.getD_some]
        cases hl : liftHeld b with
        | none => exact h
        | some b' => exact liftHeld_checkableA h hl

theorem Decls.lifted_checkableA {d : Decls × Val} (h : Decls.ReadableDoc d) :
    Decls.ReadableDoc (d.1.lifted d.2) := by
  have h := Decls.withOpens_checkableA h
  refine ⟨Decls.withLifts_checkableA fun e he => ?_, parented_checkableA (fun _ => Decls.lift_checkableA) h.2⟩
  obtain ⟨e', he', rfl⟩ := List.mem_map.mp he
  exact parented_checkableA (fun _ => Decls.lift_checkableA) (h.1 e' he')

theorem Val.checkWaits_checkableA {args : List Val} {l : List Dom}
    (h : ∀ a, a ∈ args → a.CheckableA) : (Val.checkWaits args l).CheckableA := by
  have hw : (Val.call .plus [.any, .list args none true]).CheckableA := .call fun a ha => by
    rcases List.mem_cons.1 ha with rfl | ha
    · exact .any
    · rw [List.mem_singleton.1 ha]
      exact .list h fun _ h => nomatch h
  unfold Val.checkWaits
  extract_lets w ks
  have hk : ∀ k, k ∈ ks → k.CheckableA := by
    intro k hk
    obtain ⟨d, _, hd⟩ := List.mem_filterMap.1 hk
    cases d <;> simp only [Option.some.injEq, reduceCtorEq] at hd <;> subst hd <;> constructor
  clear_value ks
  split
  · exact hw
  split
  · exact hw
  · exact .meet hw (hk _ (by simp))
  · refine .meet hw (.or fun r a ha => ?_)
    simp only [List.mem_map, Prod.mk.injEq] at ha
    obtain ⟨b, hb, rfl, rfl⟩ := ha
    exact hk _ hb

theorem Decls.checksWait_checkableA (ds : Decls) :
    ∀ (n : ℕ) {v : Val}, v.CheckableA → (ds.checksWait n v).CheckableA
  | 0, _, h => h
  | n + 1, v, h => by
    unfold Decls.checksWait
    split
    · split
      · cases h with
        | call ha =>
          refine Val.checkWaits_checkableA fun a h' => ?_
          obtain ⟨a', h'', rfl⟩ := List.mem_map.1 h'
          exact ds.checksWait_checkableA n (ha a' h'')
      · exact h
    · split
      · cases h with | len hc => exact Val.checkWaits_checkableA (by simpa using ds.checksWait_checkableA n hc)
      · exact .nothing
      · exact h
    · cases h with
      | nof hn hc =>
        split
        · exact Val.checkWaits_checkableA (by simpa using ds.checksWait_checkableA n hn)
        · exact .nil
        · refine .nof hn fun c hc' => ?_
          obtain ⟨c', h', rfl⟩ := List.mem_map.1 hc'
          exact ds.checksWait_checkableA n (hc c' h')
    · cases h with
      | contains hc hn =>
        split
        · exact Val.checkWaits_checkableA (by simpa using ds.checksWait_checkableA n hn)
        · exact .nil
        · exact .contains (ds.checksWait_checkableA n hc) hn
    · exact overKids_checkableA (f := fun _ => ds.checksWait n) (fun _ {_} h => ds.checksWait_checkableA n h)
        (fun _ => by cases n <;> rfl) (fun _ s => by cases n <;> rfl) [] h

theorem Decls.awaitRounds_checkableA {ds : Decls} (h : ∀ b, b ∈ ds → b.2.CheckableA) :
    ∀ (n : ℕ) {rs : Decls}, (∀ b, b ∈ rs → b.2.CheckableA) → ∀ b, b ∈ ds.awaitRounds n rs → b.2.CheckableA
  | 0, _, hr => hr
  | n + 1, rs, hr => by
    unfold Decls.awaitRounds
    extract_lets next
    split
    · exact hr
    · refine Decls.awaitRounds_checkableA h n fun b hb => ?_
      obtain ⟨b', hb', rfl⟩ := List.mem_map.1 hb
      exact Decls.checksWait_checkableA _ _ (h b' hb')

theorem Decls.awaiting_checkableA {d : Decls × Val} (h : Decls.ReadableDoc d) :
    Decls.ReadableDoc (Decls.awaiting d) := by
  unfold Decls.awaiting
  split
  · exact ⟨Decls.awaitRounds_checkableA h.1 _ h.1, Decls.checksWait_checkableA _ _ h.2⟩
  · exact h

theorem Decls.withPathsFrom_checkableA {ds : Decls} {S : Val} {roots bs : List Val}
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) (hr : ∀ root, root ∈ roots → root.CheckableA)
    (hbs : ∀ root, root ∈ bs → root.CheckableA) : Decls.ReadableDoc (ds.withPathsFrom S roots bs) := by
  refine Decls.lifted_checkableA (Decls.awaiting_checkableA
    (Decls.apart_checkableA _ ⟨fun d hd => ?_, named_checkableA hS⟩))
  simp only [List.mem_append, List.mem_map] at hd
  rcases hd with ⟨d', hd', rfl⟩ | hd
  · exact named_checkableA (hb d' hd')
  · exact Decls.ofPaths_checkableA hb hr hbs _ d hd

/-! ## Reading the links keeps a term checkable -/

mutual
theorem Val.atTarget_checkableA (L T : List Seg) : ∀ {v : Val}, v.CheckableA → (v.atTarget L T).CheckableA
  | .path p, _ => by
    match p with
    | .lands 0 :: q => simp only [Val.atTarget]; exact .path
    | .lands (c + 1) :: q =>
      simp only [Val.atTarget]
      split
      · exact .path
      · exact .nil
    | [] | .key _ :: _ | .idx _ :: _ | .var _ :: _ | .up _ :: _ | .node :: _ | .own _ :: _ | .global :: _ =>
      simp only [Val.atTarget]; exact .path
  | .len _, .len h => .len (Val.atTarget_checkableA L T h)
  | .map _ _ _, .map hf hs => .map (atFields_checkableA L T hf) (atSpread_checkableA L T hs)
  | .list _ _ _, .list hi hs => .list (atItems_checkableA L T hi) (atSpread_checkableA L T hs)
  | .or _, .or ha => .or (atArms_checkableA L T ha)
  | .pref _ _, .pref h => .pref (Val.atTarget_checkableA L T h)
  | .meet _ _, .meet ha hb => .meet (Val.atTarget_checkableA L T ha) (Val.atTarget_checkableA L T hb)
  | .nof _ _, .nof hn hc => .nof (Val.atTarget_checkableA L T hn) (atItems_checkableA L T hc)
  | .must _ _, .must h => .must (Val.atTarget_checkableA L T h)
  | .when _ _ _, .when hc ht he =>
    .when (Val.atTarget_checkableA L T hc) (Val.atTarget_checkableA L T ht) (atSpread_checkableA L T he)
  | .contains _ _, .contains hc hn => .contains (Val.atTarget_checkableA L T hc) (Val.atTarget_checkableA L T hn)
  | .rest _ _, .rest ht h1 h2 h3 => .rest (Val.atTarget_checkableA L T ht) (atCovers_checkableA L T h1 h2 h3).1
      (atCovers_checkableA L T h1 h2 h3).2.1 (atCovers_checkableA L T h1 h2 h3).2.2
  | .select _ _ _, .selectKey hp hr hd => by
    simp only [Val.atTarget]
    exact .selectKey (atPairs_checkableA L T hp hr).1 (atPairs_checkableA L T hp hr).2 (atSpread_checkableA L T hd)
  | .select _ _ _, .selectLit hp hr hd => by
    simp only [Val.atTarget]
    exact .selectLit (atPairs_checkableA L T hp hr).1 (atPairs_checkableA L T hp hr).2 (atSpread_checkableA L T hd)
  | .call f _, .call ha => by
    simp only [Val.atTarget]
    split
    · exact .call ha
    · exact .call (atItems_checkableA L T ha)
  | .ride _ _ _, .ride h => .ride (Val.atTarget_checkableA L T h)
  | .link _ _, .link hv ht => .link (Val.atTarget_checkableA L T hv) ht
  | .integer, h | .float, h | .biginteger, h | .bigdecimal, h | .number, h | .string, h
  | .anyString, h | .boolean, h | .mapKind, h | .listKind, h | .pathKind, h | .typedKind _, h
  | .lit _, h | .addr _, h | .min _, h | .max _, h | .above _, h | .beneath _, h | .neq _, h
  | .mulof _, h | .unique _, h | .format _, h | .grammar _, h | .any, h | .absent, h | .hole, h
  | .nil, h | .nothing, h | .alias _, h | .key, h | .keyUp _, h => h

theorem atFields_checkableA (L T : List Seg) : ∀ {fs : List (String × Bool × Val)},
    (∀ k o v, (k, o, v) ∈ fs → v.CheckableA) → ∀ k o v, (k, o, v) ∈ atFields L T fs → v.CheckableA
  | [], _, _, _, _, h => nomatch h
  | (k', o', v') :: fs, hf, k, o, v, h => by
    simp only [atFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl, rfl⟩ | h
    · exact Val.atTarget_checkableA L T (hf _ _ _ List.mem_cons_self)
    · exact atFields_checkableA L T (fun k o v hm => hf k o v (List.mem_cons_of_mem _ hm)) k o v h

theorem atItems_checkableA (L T : List Seg) : ∀ {vs : List Val},
    (∀ v, v ∈ vs → v.CheckableA) → ∀ v, v ∈ atItems L T vs → v.CheckableA
  | [], _, _, h => nomatch h
  | v' :: vs, hv, v, h => by
    simp only [atItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact Val.atTarget_checkableA L T (hv v' List.mem_cons_self)
    · exact atItems_checkableA L T (fun v hm => hv v (List.mem_cons_of_mem _ hm)) v h

theorem atSpread_checkableA (L T : List Seg) : ∀ {s : Option Val},
    (∀ s', s = some s' → s'.CheckableA) → ∀ s', atSpread L T s = some s' → s'.CheckableA
  | none, _, _, h => nomatch h
  | some s, hs, s', h => by
    simp only [atSpread, Option.some.injEq] at h
    rw [← h]; exact Val.atTarget_checkableA L T (hs s rfl)

theorem atArms_checkableA (L T : List Seg) : ∀ {arms : List (ℕ × Val)},
    (∀ r a, (r, a) ∈ arms → a.CheckableA) → ∀ r a, (r, a) ∈ atArms L T arms → a.CheckableA
  | [], _, _, _, h => nomatch h
  | (r', a') :: arms, ha, r, a, h => by
    simp only [atArms, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl⟩ | h
    · exact Val.atTarget_checkableA L T (ha _ _ List.mem_cons_self)
    · exact atArms_checkableA L T (fun r a hm => ha r a (List.mem_cons_of_mem _ hm)) r a h

theorem atPairs_checkableA (L T : List Seg) : ∀ {ps : List (Val × Val)},
    (∀ p r, (p, r) ∈ ps → p.CheckableA) → (∀ p r, (p, r) ∈ ps → r.CheckableA) →
    (∀ p r, (p, r) ∈ atPairs L T ps → p.CheckableA) ∧ (∀ p r, (p, r) ∈ atPairs L T ps → r.CheckableA)
  | [], _, _ => ⟨fun _ _ h => (nomatch h), fun _ _ h => (nomatch h)⟩
  | (p', r') :: ps, hp, hr => by
    have ih := atPairs_checkableA L T (ps := ps) (fun p r hm => hp p r (List.mem_cons_of_mem _ hm))
      (fun p r hm => hr p r (List.mem_cons_of_mem _ hm))
    refine ⟨fun p r h => ?_, fun p r h => ?_⟩ <;>
      simp only [atPairs, List.mem_cons, Prod.mk.injEq] at h <;> rcases h with ⟨rfl, rfl⟩ | h
    · exact Val.atTarget_checkableA L T (hp _ _ List.mem_cons_self)
    · exact ih.1 p r h
    · exact Val.atTarget_checkableA L T (hr _ _ List.mem_cons_self)
    · exact ih.2 p r h

theorem atCovers_checkableA (L T : List Seg) : ∀ {cs : List Cover},
    (∀ c, c ∈ cs → ∀ v, c.1 = some v → v.CheckableA) →
    (∀ c, c ∈ cs → ∀ v, c.2.1 = some v → v.CheckableA) →
    (∀ c, c ∈ cs → ∀ v, c.2.2 = some v → v.CheckableA) →
    (∀ c, c ∈ atCovers L T cs → ∀ v, c.1 = some v → v.CheckableA) ∧
    (∀ c, c ∈ atCovers L T cs → ∀ v, c.2.1 = some v → v.CheckableA) ∧
    (∀ c, c ∈ atCovers L T cs → ∀ v, c.2.2 = some v → v.CheckableA)
  | [], _, _, _ => ⟨fun _ h => (nomatch h), fun _ h => (nomatch h), fun _ h => (nomatch h)⟩
  | (c1, c2, c3) :: cs, h1, h2, h3 => by
    have ih := atCovers_checkableA L T (cs := cs) (fun c hm => h1 c (List.mem_cons_of_mem _ hm))
      (fun c hm => h2 c (List.mem_cons_of_mem _ hm)) (fun c hm => h3 c (List.mem_cons_of_mem _ hm))
    refine ⟨fun c h => ?_, fun c h => ?_, fun c h => ?_⟩ <;>
      simp only [atCovers, List.mem_cons] at h <;> rcases h with rfl | h
    · exact atSpread_checkableA L T (h1 _ List.mem_cons_self)
    · exact ih.1 c h
    · exact atSpread_checkableA L T (h2 _ List.mem_cons_self)
    · exact ih.2.1 c h
    · exact atSpread_checkableA L T (h3 _ List.mem_cons_self)
    · exact ih.2.2 c h
end

theorem referFlow_checkableA {ds : Decls} {roots : List Val} {miss acc t : Val} {pos : List Seg}
    {a : Addr} (hm : miss.CheckableA) (hacc : acc.CheckableA) (ht : t.CheckableA) :
    (referFlow ds roots miss pos t acc a).CheckableA := by
  unfold referFlow
  split
  next u hu =>
    cases hq : a.from pos with
    | none => rw [hq] at hu; exact absurd hu (by simp)
    | some p =>
      rw [hq] at hu
      simp only [Option.bind_some] at hu
      obtain ⟨root, -, hr⟩ := List.exists_of_findSome?_eq_some hu
      exact .meet hacc (putW_checkableA (Val.atTarget_checkableA pos p ht) p hr)
  next =>
    split
    · exact hacc
    · exact .meet hacc hm

theorem foldl_referFlow_checkableA {ds : Decls} {roots : List Val} {miss t : Val} {pos : List Seg}
    (hm : miss.CheckableA) (ht : t.CheckableA) :
    ∀ (as : List Addr) {acc : Val}, acc.CheckableA →
      (as.foldl (referFlow ds roots miss pos t) acc).CheckableA
  | [], _, h => h
  | _ :: as, _, h => foldl_referFlow_checkableA hm ht as (referFlow_checkableA hm h ht)

theorem referStep_checkableA {ds : Decls} {roots : List Val} {miss acc : Val} {home : List Seg}
    {e : List Seg × Val × Val} (hm : miss.CheckableA) (hacc : acc.CheckableA)
    (he : e.2.1.CheckableA) : (referStep ds roots miss home acc e).CheckableA :=
  foldl_referFlow_checkableA hm he.unmark _ hacc

theorem foldl_referStep_checkableA {ds : Decls} {roots : List Val} {miss : Val} {home : List Seg}
    (hm : miss.CheckableA) :
    ∀ (es : List (List Seg × Val × Val)) {acc : Val}, acc.CheckableA → (∀ e, e ∈ es → e.2.1.CheckableA) →
      (es.foldl (referStep ds roots miss home) acc).CheckableA
  | [], _, h, _ => h
  | e :: es, _, h, he =>
    foldl_referStep_checkableA hm es (referStep_checkableA hm h (he e List.mem_cons_self))
      fun e' h' => he e' (List.mem_cons_of_mem _ h')

theorem mem_linksFields {pos : List Seg} {e : List Seg × Val × Val} :
    ∀ {fs : List (String × Bool × Val)}, e ∈ linksFields pos fs →
      ∃ k o v, (k, o, v) ∈ fs ∧ e ∈ v.links (pos ++ [.key k])
  | [], h => by simp [linksFields] at h
  | (k, o, v) :: fs, h => by
    simp only [linksFields, List.mem_append] at h
    rcases h with h | h
    · exact ⟨k, o, v, List.mem_cons_self, h⟩
    · obtain ⟨k', o', v', hm, h'⟩ := mem_linksFields h
      exact ⟨k', o', v', List.mem_cons_of_mem _ hm, h'⟩

theorem mem_linksItems {pos : List Seg} {e : List Seg × Val × Val} :
    ∀ {i : ℕ} {vs : List Val}, e ∈ linksItems pos i vs → ∃ j v, v ∈ vs ∧ e ∈ v.links (pos ++ [.idx j])
  | _, [], h => by simp [linksItems] at h
  | i, v :: vs, h => by
    simp only [linksItems, List.mem_append] at h
    rcases h with h | h
    · exact ⟨i, v, List.mem_cons_self, h⟩
    · obtain ⟨j, w, hm, h'⟩ := mem_linksItems h
      exact ⟨j, w, List.mem_cons_of_mem _ hm, h'⟩

theorem mem_linksArms {pos : List Seg} {all : List (ℕ × Val)} {e : List Seg × Val × Val} :
    ∀ {arms : List (ℕ × Val)}, e ∈ linksArms pos all arms → ∃ r a, (r, a) ∈ arms ∧ e ∈ a.links pos
  | [], h => by simp [linksArms] at h
  | (r, a) :: rest, h => by
    simp only [linksArms, List.mem_append] at h
    rcases h with h | h
    · split at h
      · exact ⟨r, a, List.mem_cons_self, h⟩
      · simp at h
    · obtain ⟨r', a', hm, h'⟩ := mem_linksArms h
      exact ⟨r', a', List.mem_cons_of_mem _ hm, h'⟩

/-- Each template a normal form the checker can read holds, it can
read too. -/
theorem Val.links_checkableA {v : Val} (h : v.CheckableA) :
    ∀ (pos : List Seg) e, e ∈ v.links pos → e.2.1.CheckableA := by
  induction h with
  | map _ _ ihf _ =>
    intro pos e he
    simp only [Val.links] at he
    obtain ⟨k, o, w, hm, h'⟩ := mem_linksFields he
    exact ihf k o w hm _ e h'
  | list _ _ ihi _ =>
    intro pos e he
    simp only [Val.links] at he
    obtain ⟨j, w, hm, h'⟩ := mem_linksItems he
    exact ihi w hm _ e h'
  | ride _ ih =>
    intro pos e he
    simp only [Val.links] at he
    exact ih pos e he
  | @link v t _ ht ihv _ =>
    intro pos e he
    simp only [Val.links, List.mem_append, List.mem_map] at he
    rcases he with ⟨w, -, rfl⟩ | he
    · exact ht
    · exact ihv pos e he
  | meet _ _ iha ihb =>
    intro pos e he
    simp only [Val.links, List.mem_append] at he
    exact he.elim (iha pos e) (ihb pos e)
  | or _ ih =>
    intro pos e he
    simp only [Val.links] at he
    obtain ⟨r, a, hm, h'⟩ := mem_linksArms he
    exact ih r a hm pos e h'
  | _ => intro pos e he; simp [Val.links] at he

theorem Decls.nfLinks_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) {root : Val}
    (hr : root.CheckableA) (home : List Seg) : ∀ e, e ∈ ds.nfLinks root home → e.2.1.CheckableA := by
  intro e he
  simp only [Decls.nfLinks, List.mem_map] at he
  obtain ⟨e', he', rfl⟩ := he
  exact resolveD_checkableA hb (Val.links_checkableA hr [] e' he') fun _ h => nomatch h

theorem ownFlow_checkableA {R acc t : Val} {pos : List Seg} {a : Addr}
    (hacc : acc.CheckableA) (ht : t.CheckableA) : (ownFlow R pos t acc a).CheckableA := by
  unfold ownFlow
  split
  next u hu =>
    cases hq : a.from pos with
    | none => rw [hq] at hu; exact absurd hu (by simp)
    | some p =>
      rw [hq] at hu
      simp only [Option.bind_some] at hu
      exact .meet hacc (putW_checkableA (Val.atTarget_checkableA pos p ht) p hu)
  next => exact hacc

theorem foldl_ownFlow_checkableA {R t : Val} {pos : List Seg} (ht : t.CheckableA) :
    ∀ (as : List Addr) {acc : Val}, acc.CheckableA → (as.foldl (ownFlow R pos t) acc).CheckableA
  | [], _, h => h
  | _ :: as, _, h => foldl_ownFlow_checkableA ht as (ownFlow_checkableA h ht)

theorem foldl_ownStep_checkableA {R : Val} :
    ∀ (es : List (List Seg × Val × Val)) {acc : Val}, acc.CheckableA → (∀ e, e ∈ es → e.2.1.CheckableA) →
      (es.foldl (ownStep R) acc).CheckableA
  | [], _, h, _ => h
  | e :: es, _, h, he =>
    foldl_ownStep_checkableA es (foldl_ownFlow_checkableA (he e List.mem_cons_self).unmark _ h)
      fun e' h' => he e' (List.mem_cons_of_mem _ h')

theorem Decls.ownLinked_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) {B : Val}
    (hB : B.CheckableA) : (ds.ownLinked B).CheckableA :=
  foldl_ownStep_checkableA _ hB
    (Decls.nfLinks_checkableA hb (normaliseD_checkableA hb (readU_checkableA hb hB)) [])

theorem Decls.ownLinkedN_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) {B : Val}
    (hB : B.CheckableA) : ∀ n, (ds.ownLinkedN B n).CheckableA
  | 0 => hB
  | n + 1 => Decls.ownLinked_checkableA hb (Decls.ownLinkedN_checkableA hb hB n)

theorem Decls.ownPlace_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (n : String) :
    (ds.ownPlace n).CheckableA := by
  have hB : (Val.map [("%" ++ n, false, (ds.filter (·.1 == n)).foldl (fun acc d => .meet acc d.2) .any)]
      none false).CheckableA := by
    refine .map (fun _ _ _ hv => ?_) (fun _ h => nomatch h)
    simp only [List.mem_cons, List.mem_nil_iff, or_false, Prod.mk.injEq] at hv
    rw [hv.2.2]
    exact foldl_meetBodies_checkableA _ .any fun d hd => hb d (List.mem_filter.mp hd).1
  exact normaliseD_checkableA hb (readU_checkableA hb (Decls.ownLinkedN_checkableA hb hB _))

theorem Decls.bodyRoots_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (ns : List String) :
    ∀ root, root ∈ ds.bodyRoots ns → root.CheckableA := by
  intro root h
  simp only [Decls.bodyRoots, List.mem_map] at h
  obtain ⟨n, -, rfl⟩ := h
  exact Decls.ownPlace_checkableA hb n

/-- A document's declarations with each recursive name's calls made are
terms the checker can read. -/
theorem Decls.callsMade_checkableA {ds : Decls} (hb : ∀ d, d ∈ ds → d.2.CheckableA) :
    ∀ d, d ∈ ds.callsMade → d.2.CheckableA := by
  intro d hd
  simp only [Decls.callsMade, List.mem_map] at hd
  obtain ⟨d', hd', rfl⟩ := hd
  split
  · cases h : liftHeld d'.2 with
    | none => exact hb d' hd'
    | some b =>
      have hf : ∀ (l : List ℕ) {v : Val}, v.CheckableA →
          (l.foldl (fun acc _ => ds.lift acc) v).CheckableA := by
        intro l
        induction l with
        | nil => exact fun h => h
        | cons _ l ih => exact fun h => ih (Decls.lift_checkableA h)
      have hr := readU_checkableA hb (liftHeld_checkableA (hb d' hd') h)
      refine hf _ ?_
      split
      · exact Decls.openedIn_checkableA hr.lifted
      · exact hr
  · split
    · cases h : liftHeld d'.2 with
      | none => exact hb d' hd'
      | some b =>
        exact Decls.openedIn_checkableA (readU_checkableA hb (liftHeld_checkableA (hb d' hd') h)).lifted
    · split
      · exact readU_checkableA hb (hb d' hd')
      · exact hb d' hd'

theorem mem_selfDropFields {here : List Seg} :
    ∀ {fs : List (String × Bool × Val)} {k : String} {o : Bool} {w : Val},
    (k, o, w) ∈ selfDropFields here fs → ∃ v, (k, o, v) ∈ fs ∧ w = v.dropSelf (here ++ [.key k])
  | [], _, _, _, h => nomatch h
  | (k', o', v') :: fs, k, o, w, h => by
    simp only [selfDropFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl, rfl⟩ | h
    · exact ⟨v', List.mem_cons_self, rfl⟩
    · obtain ⟨v, hv, rfl⟩ := mem_selfDropFields h
      exact ⟨v, List.mem_cons_of_mem _ hv, rfl⟩

theorem mem_selfDropItems {here : List Seg} :
    ∀ {i : ℕ} {items : List Val} {w : Val},
    w ∈ selfDropItems here i items → ∃ v j, v ∈ items ∧ w = v.dropSelf (here ++ [.idx j])
  | _, [], _, h => nomatch h
  | i, v' :: vs, w, h => by
    simp only [selfDropItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v', i, List.mem_cons_self, rfl⟩
    · obtain ⟨v, j, hv, rfl⟩ := mem_selfDropItems h
      exact ⟨v, j, List.mem_cons_of_mem _ hv, rfl⟩

theorem mem_selfDropArms {here : List Seg} :
    ∀ {arms : List (ℕ × Val)} {r : ℕ} {w : Val},
    (r, w) ∈ selfDropArms here arms → ∃ a, (r, a) ∈ arms ∧ w = a.dropSelf here
  | [], _, _, h => nomatch h
  | (r', a') :: arms, r, w, h => by
    simp only [selfDropArms, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl⟩ | h
    · exact ⟨a', List.mem_cons_self, rfl⟩
    · obtain ⟨a, ha, rfl⟩ := mem_selfDropArms h
      exact ⟨a, List.mem_cons_of_mem _ ha, rfl⟩

/-- A term the checker can read reads with each selection and `must`
that reads its own place read as `any`. -/
theorem dropSelf_checkableA {v : Val} (h : v.CheckableA) (here : List Seg) : (v.dropSelf here).CheckableA := by
  induction h generalizing here with
  | @map fs spread closed _ hs ihf _ =>
    refine .map (fun k o w hm => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_selfDropFields hm
    exact ihf k o v hv _
  | @list items spread closed _ hs ihi _ =>
    refine .list (fun w hm => ?_) hs
    obtain ⟨v, j, hv, rfl⟩ := mem_selfDropItems hm
    exact ihi v hv _
  | @or arms _ ih =>
    refine .or fun r w hm => ?_
    obtain ⟨a, ha, rfl⟩ := mem_selfDropArms hm
    exact ih r a ha _
  | pref _ ih => exact .pref (ih here)
  | meet _ _ iha ihb => exact .meet (iha here) (ihb here)
  | ride _ ih => exact .ride (ih here)
  | link _ ht ih _ => exact .link (ih here) ht
  | must hc _ =>
    simp only [Val.dropSelf]
    split
    · exact .any
    · exact .must hc
  | selectKey hp hr hd _ _ _ =>
    simp only [Val.dropSelf]
    split
    · exact .any
    · exact .selectKey hp hr hd
  | selectLit hp hr hd _ _ _ =>
    simp only [Val.dropSelf]
    split
    · exact .any
    · exact .selectLit hp hr hd
  | len hc _ => exact .len hc
  | nof hn hcs _ _ => exact .nof hn hcs
  | call ha _ => exact .call ha
  | when hc ht he _ _ _ => exact .when hc ht he
  | contains hc hn _ _ => exact .contains hc hn
  | rest ht h1 h2 h3 _ _ _ _ => exact .rest ht h1 h2 h3
  | _ => (constructor <;> assumption)

/-- Every round's root, and every place a round reads, is one the
checker can read, where `r` reads a document the checker can read to
one. -/
theorem Decls.rounds_checkableA {r : Decls → Val → Val}
    (hr : ∀ {d : Decls} {T : Val}, (∀ x, x ∈ d → x.2.CheckableA) → T.CheckableA → (r d T).CheckableA)
    {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    ∀ n, (∀ root, root ∈ (ds.rounds S r n).1 → root.CheckableA) ∧
      ∀ root, root ∈ (ds.rounds S r n).2 → root.CheckableA
  | 0 => ⟨fun root h => by
      simp only [Decls.rounds, List.mem_singleton] at h
      rw [h]
      exact hr (Decls.lifted_checkableA (d := (ds, S)) ⟨hb, hS⟩).1 (Decls.lifted_checkableA (d := (ds, S)) ⟨hb, hS⟩).2,
    Decls.bodyRoots_checkableA hb _⟩
  | n + 1 =>
    have ih := Decls.rounds_checkableA hr hb hS n
    have hd := Decls.withPathsFrom_checkableA hb hS ih.1 ih.2
    ⟨fun root h => by
      simp only [Decls.rounds, List.mem_append, List.mem_singleton] at h
      rcases h with h | h
      · exact ih.1 root h
      · rw [h]
        exact hr hd.1 hd.2,
    fun root h => by
      simp only [Decls.rounds, List.mem_append] at h
      rcases h with h | h
      · exact ih.2 root h
      · exact Decls.bodyRoots_checkableA hd.1 _ root h⟩

theorem Decls.roundsS_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) : (∀ root, root ∈ (ds.roundsS S).1 → root.CheckableA) ∧
      ∀ root, root ∈ (ds.roundsS S).2 → root.CheckableA :=
  Decls.rounds_checkableA (fun hd hT => normaliseD_checkableA (Decls.callsMade_checkableA hd)
    (readU_checkableA (Decls.callsMade_checkableA hd) hT)) hb (dropSelf_checkableA hS []) _

theorem Decls.roundsD_checkableA {ds : Decls} {S : Val} {j : Data} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) : (∀ root, root ∈ (ds.roundsD S j).1 → root.CheckableA) ∧
      ∀ root, root ∈ (ds.roundsD S j).2 → root.CheckableA :=
  Decls.rounds_checkableA
    (fun hd hT => normaliseD_checkableA (Decls.callsMade_checkableA hd)
      (meetD_checkableA (Decls.callsMade_checkableA hd) (readU_checkableA (Decls.callsMade_checkableA hd) hT)
        (Data.term_checkableA j)))
    hb (dropSelf_checkableA hS []) _

theorem Decls.rootsS_checkableA {ds : Decls} {S : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) : ∀ root, root ∈ ds.rootsS S → root.CheckableA :=
  (Decls.roundsS_checkableA hb hS).1

theorem Decls.rootsD_checkableA {ds : Decls} {S : Val} {j : Data} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) : ∀ root, root ∈ ds.rootsD S j → root.CheckableA :=
  (Decls.roundsD_checkableA hb hS).1

theorem Decls.bodyRoot_checkableA {dp : Decls} (hdp : ∀ x, x ∈ dp → x.2.CheckableA)
    {d : String × Val} (hd : d.2.CheckableA) : (dp.bodyRoot d).CheckableA :=
  normaliseD_checkableA hdp (readU_checkableA hdp (named_checkableA hd))

theorem getLastD_any_checkableA {rs : List Val} (h : ∀ r, r ∈ rs → r.CheckableA) :
    (rs.getLast?.getD .any).CheckableA := by
  cases hl : rs.getLast? with
  | none => exact .any
  | some r => exact h r (List.mem_of_getLast? hl)

theorem foldl_bodyLinks_checkableA {ds dp : Decls} {roots : List Val} {miss : Val}
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hdp : ∀ x, x ∈ dp → x.2.CheckableA)
    (hm : miss.CheckableA) :
    ∀ (bs : Decls) {acc : Val}, acc.CheckableA → (∀ d, d ∈ bs → d.2.CheckableA) →
      (bs.foldl (fun acc d => (ds.nfLinks (dp.bodyRoot d) [.own d.1]).foldl
        (referStep ds roots miss [.own d.1]) acc) acc).CheckableA
  | [], _, h, _ => h
  | d :: bs, _, h, hd =>
    foldl_bodyLinks_checkableA hb hdp hm bs
      (foldl_referStep_checkableA hm _ h
        (Decls.nfLinks_checkableA hb (Decls.bodyRoot_checkableA hdp (hd d List.mem_cons_self)) _))
      fun d' h' => hd d' (List.mem_cons_of_mem _ h')

/-- A reader of a document's roots whose every root the checker can read,
where it can read the document and its bodies. -/
abbrev RootsReadable (r : Decls → Val → List Val) : Prop :=
  ∀ {d : Decls} {T : Val}, (∀ x, x ∈ d → x.2.CheckableA) → T.CheckableA → ∀ root, root ∈ r d T → root.CheckableA

theorem rootsS_readable : RootsReadable Decls.rootsS := fun hb hT => Decls.rootsS_checkableA hb hT

theorem rootsD_readable (j : Data) : RootsReadable fun d T => d.rootsD T j :=
  fun hb hT => Decls.rootsD_checkableA hb hT

/-- A schema the checker can read, under bodies it can read, reads with
the templates of the links a pass finds targets for met into them,
whatever tree the pass reads, so long as the checker can read it. -/
theorem Decls.linkReader_readable {ds : Decls} {S : Val} {j : Data} : RootsReadable (ds.linkReader S j) := by
  unfold Decls.linkReader
  split
  · exact rootsD_readable j
  · exact rootsS_readable

theorem referPass_checkableA {ds : Decls} {r : Decls → Val → List Val} {S L miss : Val}
    (hr : RootsReadable r) (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) (hL : L.CheckableA)
    (hm : miss.CheckableA) : (ds.referPass r S L miss).CheckableA := by
  have hro := hr hb hL
  have hdp := (Decls.withPathsFrom_checkableA (bs := []) hb hL hro (fun _ h => nomatch h)).1
  exact foldl_bodyLinks_checkableA hb hdp hm ds
    (foldl_referStep_checkableA hm _ hS (Decls.nfLinks_checkableA hb (getLastD_any_checkableA hro) _)) hb

theorem referPasses_checkableA {ds : Decls} {r : Decls → Val → List Val} {S : Val} (hr : RootsReadable r)
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) : ∀ n, (ds.referPasses r S n).CheckableA
  | 0 => hS
  | n + 1 =>
    referPass_checkableA hr hb (referPasses_checkableA hr hb hS n) (referPasses_checkableA hr hb hS n) .any

theorem withRefers_checkableA {ds : Decls} {r : Decls → Val → List Val} {S : Val} (hr : RootsReadable r)
    (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) : (ds.withRefers r S).CheckableA := by
  dsimp only [Decls.withRefers]
  split
  · exact .meet (referPass_checkableA hr hb (referPasses_checkableA hr hb hS _)
      (referPasses_checkableA hr hb hS _) .nil) .nil
  · exact referPass_checkableA hr hb (referPasses_checkableA hr hb hS _) (referPasses_checkableA hr hb hS _) .nil

section
variable {f : String → Bool} {g : String → Val}

theorem ufFields_checkableA : ∀ (fs : List (String × Bool × Val)),
    (∀ k o v, (k, o, v) ∈ fs → (v.unfoldAt f g).CheckableA) →
    ∀ k o w, (k, o, w) ∈ ufFields f g fs → w.CheckableA
  | [], _, _, _, _, h => nomatch h
  | (k', o', v') :: fs, ih, k, o, w, h => by
    simp only [ufFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨-, -, rfl⟩ | h
    · exact ih k' o' v' List.mem_cons_self
    · exact ufFields_checkableA fs (fun k o v hv => ih k o v (List.mem_cons_of_mem _ hv)) k o w h

theorem ufItems_checkableA : ∀ (items : List Val), (∀ v, v ∈ items → (v.unfoldAt f g).CheckableA) →
    ∀ w, w ∈ ufItems f g items → w.CheckableA
  | [], _, _, h => nomatch h
  | v :: vs, ih, w, h => by
    simp only [ufItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ih v List.mem_cons_self
    · exact ufItems_checkableA vs (fun v hv => ih v (List.mem_cons_of_mem _ hv)) w h

/-- A term with uses of names read as terms the checker can read is one
it can read. -/
theorem unfoldAt_checkableA (hg : ∀ n, f n = true → (g n).CheckableA) {v : Val} (h : v.CheckableA) :
    (v.unfoldAt f g).CheckableA := by
  induction h with
  | @map fs spread closed _ hs ihf _ => exact .map (ufFields_checkableA fs ihf) hs
  | @list items spread closed _ hs ihi _ => exact .list (ufItems_checkableA items ihi) hs
  | meet _ _ iha ihb => exact .meet iha ihb
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | @alias n =>
    simp only [Val.unfoldAt]
    split
    · rename_i hn
      exact hg n hn
    · exact .alias
  | len hc _ => exact .len hc
  | or ha _ => exact .or ha
  | pref hx _ => exact .pref hx
  | nof hn hcs _ _ => exact .nof hn hcs
  | call ha _ => exact .call ha
  | must hc _ => exact .must hc
  | when hc ht he _ _ _ => exact .when hc ht he
  | contains hc hn _ _ => exact .contains hc hn
  | rest ht h1 h2 h3 _ _ _ _ => exact .rest ht h1 h2 h3
  | selectKey hp hr hd _ _ _ => exact .selectKey hp hr hd
  | selectLit hp hr hd _ _ _ => exact .selectLit hp hr hd
  | _ => (constructor <;> assumption)
end

section
variable {pre : String}

theorem amFields_checkableA : ∀ (fs : List (String × Bool × Val)),
    (∀ k o v, (k, o, v) ∈ fs → (v.armed pre).CheckableA) →
    ∀ k o w, (k, o, w) ∈ amFields pre fs → w.CheckableA
  | [], _, _, _, _, h => nomatch h
  | (k', o', v') :: fs, ih, k, o, w, h => by
    simp only [amFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨-, -, rfl⟩ | h
    · exact ih k' o' v' List.mem_cons_self
    · exact amFields_checkableA fs (fun k o v hv => ih k o v (List.mem_cons_of_mem _ hv)) k o w h

theorem amItems_checkableA : ∀ (items : List Val), (∀ v, v ∈ items → (v.armed pre).CheckableA) →
    ∀ w, w ∈ amItems pre items → w.CheckableA
  | [], _, _, h => nomatch h
  | v :: vs, ih, w, h => by
    simp only [amItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ih v List.mem_cons_self
    · exact amItems_checkableA vs (fun v hv => ih v (List.mem_cons_of_mem _ hv)) w h

theorem amSpread_checkableA {sp : Option Val} (ih : ∀ s, sp = some s → (s.armed pre).CheckableA) :
    ∀ s, amSpread pre sp = some s → s.CheckableA := by
  intro s h
  cases sp with
  | none => exact nomatch h
  | some t =>
    simp only [amSpread, Option.some.injEq] at h
    subst h
    exact ih t rfl

theorem amArms_checkableA : ∀ (arms : List (ℕ × Val)), (∀ r a, (r, a) ∈ arms → (a.armed pre).CheckableA) →
    ∀ r a, (r, a) ∈ amArms pre arms → a.CheckableA
  | [], _, _, _, h => nomatch h
  | (r', a') :: as, ih, r, a, h => by
    simp only [amArms, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨-, rfl⟩ | h
    · exact ih r' a' List.mem_cons_self
    · exact amArms_checkableA as (fun r a hm => ih r a (List.mem_cons_of_mem _ hm)) r a h

theorem amPairs_checkableA : ∀ (arms : List (Val × Val)),
    (∀ p r, (p, r) ∈ arms → (p.armed pre).CheckableA) → (∀ p r, (p, r) ∈ arms → (r.armed pre).CheckableA) →
    (∀ p r, (p, r) ∈ amPairs pre arms → p.CheckableA) ∧ (∀ p r, (p, r) ∈ amPairs pre arms → r.CheckableA)
  | [], _, _ => ⟨fun _ _ h => (nomatch h), fun _ _ h => (nomatch h)⟩
  | (p', r') :: ps, ihp, ihr => by
    have rest := amPairs_checkableA ps (fun p r hm => ihp p r (List.mem_cons_of_mem _ hm))
      (fun p r hm => ihr p r (List.mem_cons_of_mem _ hm))
    simp only [amPairs, List.mem_cons, Prod.mk.injEq]
    refine ⟨fun p r h => ?_, fun p r h => ?_⟩
    · rcases h with ⟨rfl, -⟩ | h
      · exact ihp p' r' List.mem_cons_self
      · exact rest.1 p r h
    · rcases h with ⟨-, rfl⟩ | h
      · exact ihr p' r' List.mem_cons_self
      · exact rest.2 p r h

theorem amCovers_checkableA : ∀ (cs : List Cover),
    (∀ c, c ∈ cs → ∀ v, c.1 = some v → (v.armed pre).CheckableA) →
    (∀ c, c ∈ cs → ∀ v, c.2.1 = some v → (v.armed pre).CheckableA) →
    (∀ c, c ∈ cs → ∀ v, c.2.2 = some v → (v.armed pre).CheckableA) →
    (∀ c, c ∈ amCovers pre cs → ∀ v, c.1 = some v → v.CheckableA) ∧
      (∀ c, c ∈ amCovers pre cs → ∀ v, c.2.1 = some v → v.CheckableA) ∧
      (∀ c, c ∈ amCovers pre cs → ∀ v, c.2.2 = some v → v.CheckableA)
  | [], _, _, _ => ⟨fun _ h => (nomatch h), fun _ h => (nomatch h), fun _ h => (nomatch h)⟩
  | (x, y, z) :: cs, h1, h2, h3 => by
    have rest := amCovers_checkableA cs (fun c hc => h1 c (List.mem_cons_of_mem _ hc))
      (fun c hc => h2 c (List.mem_cons_of_mem _ hc)) (fun c hc => h3 c (List.mem_cons_of_mem _ hc))
    simp only [amCovers, List.mem_cons]
    refine ⟨fun c hc => ?_, fun c hc => ?_, fun c hc => ?_⟩ <;> rcases hc with rfl | hc
    · exact amSpread_checkableA (h1 _ List.mem_cons_self)
    · exact rest.1 c hc
    · exact amSpread_checkableA (h2 _ List.mem_cons_self)
    · exact rest.2.1 c hc
    · exact amSpread_checkableA (h3 _ List.mem_cons_self)
    · exact rest.2.2 c hc

/-- An arm's paths read under names of its own leave a term the checker
can read. -/
theorem armed_checkableA {v : Val} (h : v.CheckableA) : (v.armed pre).CheckableA := by
  induction h with
  | @map fs spread closed _ _ ihf ihs => exact .map (amFields_checkableA fs ihf) (amSpread_checkableA ihs)
  | @list items spread closed _ _ ihi ihs => exact .list (amItems_checkableA items ihi) (amSpread_checkableA ihs)
  | @or arms _ iha => exact .or (amArms_checkableA arms iha)
  | pref _ ih => exact .pref ih
  | meet _ _ iha ihb => exact .meet iha ihb
  | @alias n =>
    simp only [Val.armed]
    split <;> exact .alias
  | len _ ih => exact .len ih
  | @nof n cs _ _ ihn ihcs => exact .nof ihn (amItems_checkableA cs ihcs)
  | @call f args _ iha => exact .call (amItems_checkableA args iha)
  | must _ ih => exact .must ih
  | when _ _ _ ihc iht ihe => exact .when ihc iht (amSpread_checkableA ihe)
  | contains _ _ ihc ihn => exact .contains ihc ihn
  | @rest t cs _ _ _ _ iht ih1 ih2 ih3 =>
    have hc := amCovers_checkableA cs ih1 ih2 ih3
    exact .rest iht hc.1 hc.2.1 hc.2.2
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | @selectKey arms d _ _ _ ihp ihr ihd =>
    have hp := amPairs_checkableA arms ihp ihr
    exact .selectKey hp.1 hp.2 (amSpread_checkableA ihd)
  | @selectLit s arms d _ _ _ ihp ihr ihd =>
    have hp := amPairs_checkableA arms ihp ihr
    exact .selectLit hp.1 hp.2 (amSpread_checkableA ihd)
  | _ => (constructor <;> assumption)
end

/-- A selection's pairs with one result replaced by a term the checker
can read hold patterns and results it can read. -/
theorem pairsSet_checkableA {arms : List (Val × Val)} {j : ℕ} {p b b' : Val}
    (hp : ∀ p r, (p, r) ∈ arms → p.CheckableA) (hr : ∀ p r, (p, r) ∈ arms → r.CheckableA)
    (hj : arms[j]? = some (p, b)) (hb : b'.CheckableA) :
    (∀ p' r', (p', r') ∈ arms.set j (p, b') → p'.CheckableA) ∧
      ∀ p' r', (p', r') ∈ arms.set j (p, b') → r'.CheckableA := by
  refine ⟨fun p' r' hm => ?_, fun p' r' hm => ?_⟩
  · rcases List.mem_or_eq_of_mem_set hm with hm | hm
    · exact hp p' r' hm
    · simp only [Prod.mk.injEq] at hm
      obtain ⟨rfl, -⟩ := hm
      exact hp _ b (List.mem_of_getElem? hj)
  · rcases List.mem_or_eq_of_mem_set hm with hm | hm
    · exact hr p' r' hm
    · simp only [Prod.mk.injEq] at hm
      obtain ⟨-, rfl⟩ := hm
      exact hb

/-- A term with a term the checker can read in place of the one at an
address is one it can read. -/
theorem replaceAt_checkableA : ∀ (a : List ℕ) {v x : Val}, v.CheckableA → x.CheckableA →
    (v.replaceAt a x).CheckableA
  | [], _, _, _, hx => by simp only [Val.replaceAt]; exact hx
  | j :: a, v, x, hv, hx => by
    cases hv with
    | @map fs s c hf hs =>
      simp only [Val.replaceAt]
      split
      · rename_i k o w hj
        refine .map (fun k' o' w' hm => ?_) hs
        rcases List.mem_or_eq_of_mem_set hm with hm | hm
        · exact hf k' o' w' hm
        · simp only [Prod.mk.injEq] at hm
          obtain ⟨-, -, rfl⟩ := hm
          exact replaceAt_checkableA a (hf k o w (List.mem_of_getElem? hj)) hx
      · exact .map hf hs
    | @list items s c hi hs =>
      simp only [Val.replaceAt]
      split
      · rename_i w hj
        refine .list (fun w' hm => ?_) hs
        rcases List.mem_or_eq_of_mem_set hm with hm | rfl
        · exact hi w' hm
        · exact replaceAt_checkableA a (hi w (List.mem_of_getElem? hj)) hx
      · exact .list hi hs
    | meet hl hr =>
      cases j with
      | zero => exact .meet (replaceAt_checkableA a hl hx) hr
      | succ j => exact .meet hl (replaceAt_checkableA a hr hx)
    | ride h => cases j <;> exact .ride (replaceAt_checkableA a h hx)
    | link h ht => cases j <;> exact .link (replaceAt_checkableA a h hx) ht
    | len hc => cases j <;> exact .len hc
    | @or arms ha =>
      simp only [Val.replaceAt]
      split
      · rename_i rk b hj
        refine .or (fun rk' a' hm => ?_)
        rcases List.mem_or_eq_of_mem_set hm with hm | hm
        · exact ha rk' a' hm
        · simp only [Prod.mk.injEq] at hm
          obtain ⟨-, rfl⟩ := hm
          exact replaceAt_checkableA a (ha rk b (List.mem_of_getElem? hj)) hx
      · exact .or ha
    | pref hx' => cases j <;> exact .pref (replaceAt_checkableA a hx' hx)
    | nof hn hcs => cases j <;> exact .nof hn hcs
    | call ha => cases j <;> exact .call ha
    | must hc => cases j <;> exact .must hc
    | when hc ht he => cases j <;> exact .when hc ht he
    | contains hc hn => cases j <;> exact .contains hc hn
    | rest ht h1 h2 h3 => cases j <;> exact .rest ht h1 h2 h3
    | @selectKey arms d hp hr hd =>
      simp only [Val.replaceAt]
      split
      · rename_i p b hj
        have h := pairsSet_checkableA hp hr hj (replaceAt_checkableA a (hr p b (List.mem_of_getElem? hj)) hx)
        exact .selectKey h.1 h.2 hd
      · refine .selectKey hp hr fun e' he => ?_
        cases d with
        | none => simp at he
        | some e =>
          simp only [Option.map_some, Option.some.injEq] at he
          exact he ▸ replaceAt_checkableA a (hd e rfl) hx
    | @selectLit s arms d hp hr hd =>
      simp only [Val.replaceAt]
      split
      · rename_i p b hj
        have h := pairsSet_checkableA hp hr hj (replaceAt_checkableA a (hr p b (List.mem_of_getElem? hj)) hx)
        exact .selectLit h.1 h.2 hd
      · refine .selectLit hp hr fun e' he => ?_
        cases d with
        | none => simp at he
        | some e =>
          simp only [Option.map_some, Option.some.injEq] at he
          exact he ▸ replaceAt_checkableA a (hd e rfl) hx
    | _ => cases j <;> (constructor <;> assumption)

/-- A term the checker can read with each lone preference among its
conjuncts read as its value is one the checker can read. -/
theorem prefsOpened_checkableA {v : Val} (h : v.CheckableA) : v.prefsOpened.CheckableA := by
  induction h with
  | pref hx _ => exact hx
  | meet _ _ iha ihb => exact .meet iha ihb
  | _ => constructor <;> assumption

/-- A term with a term the checker can read at an address, each
disjunction and preference on the way read as the arm it passes
through, is one the checker can read. -/
theorem chooseAt_checkableA : ∀ (a : List ℕ) {v x : Val}, v.CheckableA → x.CheckableA →
    (v.chooseAt a x).CheckableA
  | [], _, _, _, hx => by simp only [Val.chooseAt]; exact hx
  | j :: a, v, x, hv, hx => by
    cases hv with
    | @map fs s c hf hs =>
      simp only [Val.chooseAt]
      split
      · rename_i k o w hj
        refine .map (fun k' o' w' hm => ?_) hs
        rcases List.mem_or_eq_of_mem_set hm with hm | hm
        · exact hf k' o' w' hm
        · simp only [Prod.mk.injEq] at hm
          obtain ⟨-, -, rfl⟩ := hm
          exact chooseAt_checkableA a (hf k o w (List.mem_of_getElem? hj)) hx
      · exact .map hf hs
    | @list items s c hi hs =>
      simp only [Val.chooseAt]
      split
      · rename_i w hj
        refine .list (fun w' hm => ?_) hs
        rcases List.mem_or_eq_of_mem_set hm with hm | rfl
        · exact hi w' hm
        · exact chooseAt_checkableA a (hi w (List.mem_of_getElem? hj)) hx
      · exact .list hi hs
    | meet hl hr =>
      cases j with
      | zero =>
        simp only [Val.chooseAt]
        exact .meet (chooseAt_checkableA a hl hx) (by split <;> first | exact prefsOpened_checkableA hr | exact hr)
      | succ j =>
        simp only [Val.chooseAt]
        exact .meet (by split <;> first | exact prefsOpened_checkableA hl | exact hl) (chooseAt_checkableA a hr hx)
    | ride h => cases j <;> exact .ride (chooseAt_checkableA a h hx)
    | link h ht => cases j <;> exact .link (chooseAt_checkableA a h hx) ht
    | len hc => cases j <;> exact .len hc
    | @or arms ha =>
      simp only [Val.chooseAt]
      split
      · rename_i rk b hj
        exact chooseAt_checkableA a (ha rk b (List.mem_of_getElem? hj)) hx
      · exact .or ha
    | pref hx' => cases j <;> exact chooseAt_checkableA a hx' hx
    | nof hn hcs => cases j <;> exact .nof hn hcs
    | call ha => cases j <;> exact .call ha
    | must hc => cases j <;> exact .must hc
    | when hc ht he => cases j <;> exact .when hc ht he
    | contains hc hn => cases j <;> exact .contains hc hn
    | rest ht h1 h2 h3 => cases j <;> exact .rest ht h1 h2 h3
    | @selectKey arms d hp hr hd =>
      simp only [Val.chooseAt]
      split
      · rename_i p b hj
        have h := pairsSet_checkableA hp hr hj (chooseAt_checkableA a (hr p b (List.mem_of_getElem? hj)) hx)
        exact .selectKey h.1 h.2 hd
      · refine .selectKey hp hr fun e' he => ?_
        cases d with
        | none => simp at he
        | some e =>
          simp only [Option.map_some, Option.some.injEq] at he
          exact he ▸ chooseAt_checkableA a (hd e rfl) hx
    | @selectLit s arms d hp hr hd =>
      simp only [Val.chooseAt]
      split
      · rename_i p b hj
        have h := pairsSet_checkableA hp hr hj (chooseAt_checkableA a (hr p b (List.mem_of_getElem? hj)) hx)
        exact .selectLit h.1 h.2 hd
      · refine .selectLit hp hr fun e' he => ?_
        cases d with
        | none => simp at he
        | some e =>
          simp only [Option.map_some, Option.some.injEq] at he
          exact he ▸ chooseAt_checkableA a (hd e rfl) hx
    | _ => cases j <;> (constructor <;> assumption)

theorem prefsLeft_checkableA {kp : List Val} {v : Val} (h : v.CheckableA) : (v.prefsLeft kp).CheckableA := by
  induction h with
  | pref hx _ => exact hx
  | meet _ _ iha ihb => exact .meet iha ihb
  | _ =>
    simp only [Val.prefsLeft]
    split
    · constructor <;> assumption
    · exact .any

mutual
theorem lessAt_checkableA {kp : List Val} : ∀ {v : Val}, v.CheckableA → ∀ p, (v.lessAt kp p).CheckableA := by
  intro v h
  induction h with
  | @map fs spread closed _ hs ihf _ =>
    intro p
    match p with
    | [] => rw [Val.lessAt]; exact prefsLeft_checkableA (.map ‹_› hs)
    | .key k :: p => rw [Val.lessAt]; exact .map (lessFields_checkableA fs ‹_› ihf k p) hs
    | .idx _ :: _ | .var _ :: _ | .up _ :: _ | .node :: _ | .own _ :: _ | .global :: _ | .lands _ :: _ =>
      simp only [Val.lessAt]; exact .map ‹_› hs
  | @list items spread closed _ hs ihi _ =>
    intro p
    match p with
    | [] => rw [Val.lessAt]; exact prefsLeft_checkableA (.list ‹_› hs)
    | .idx i :: p => rw [Val.lessAt]; exact .list (lessItems_checkableA items ‹_› ihi i p) hs
    | .key _ :: _ | .var _ :: _ | .up _ :: _ | .node :: _ | .own _ :: _ | .global :: _ | .lands _ :: _ =>
      simp only [Val.lessAt]; exact .list ‹_› hs
  | meet ha hb iha ihb =>
    intro p
    cases p with
    | nil => rw [Val.lessAt]; exact prefsLeft_checkableA (.meet ha hb)
    | cons s p => simp only [Val.lessAt]; exact .meet (iha _) (ihb _)
  | ride hv ih =>
    intro p
    cases p with
    | nil => rw [Val.lessAt]; exact prefsLeft_checkableA (.ride hv)
    | cons s p => simp only [Val.lessAt]; exact .ride (ih _)
  | link hv ht ih _ =>
    intro p
    cases p with
    | nil => rw [Val.lessAt]; exact prefsLeft_checkableA (.link hv ht)
    | cons s p => simp only [Val.lessAt]; exact .link (ih _) ht
  | _ =>
    intro p
    cases p with
    | nil => rw [Val.lessAt]; exact prefsLeft_checkableA (by constructor <;> assumption)
    | cons s p => simp only [Val.lessAt]; constructor <;> assumption

theorem lessFields_checkableA {kp : List Val} : ∀ (fs : List (String × Bool × Val)),
    (∀ k o v, (k, o, v) ∈ fs → v.CheckableA) → (∀ k o v, (k, o, v) ∈ fs → ∀ p, (v.lessAt kp p).CheckableA) →
    ∀ (k : String) (p : List Seg) k' o v, (k', o, v) ∈ lessFields kp fs k p → v.CheckableA
  | [], _, _, _, _, _, _, _, h => nomatch h
  | (k₀, o₀, v₀) :: fs, hf, ih, k, p, k', o, v, h => by
    rw [lessFields, List.mem_cons] at h
    rcases h with h | h
    · cases h
      split
      · exact ih k₀ o₀ v₀ List.mem_cons_self p
      · exact hf k₀ o₀ v₀ List.mem_cons_self
    · exact lessFields_checkableA fs (fun k o v h => hf k o v (List.mem_cons_of_mem _ h))
        (fun k o v h => ih k o v (List.mem_cons_of_mem _ h)) k p k' o v h

theorem lessItems_checkableA {kp : List Val} : ∀ (vs : List Val),
    (∀ v, v ∈ vs → v.CheckableA) → (∀ v, v ∈ vs → ∀ p, (v.lessAt kp p).CheckableA) →
    ∀ (i : ℕ) (p : List Seg) v, v ∈ lessItems kp vs i p → v.CheckableA
  | [], _, _, _, _, _, h => nomatch h
  | v₀ :: vs, hf, ih, 0, p, v, h => by
    rw [lessItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ih v₀ List.mem_cons_self p
    · exact hf v (List.mem_cons_of_mem _ h)
  | v₀ :: vs, hf, ih, i + 1, p, v, h => by
    rw [lessItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact hf v List.mem_cons_self
    · exact lessItems_checkableA vs (fun v h => hf v (List.mem_cons_of_mem _ h))
        (fun v h => ih v (List.mem_cons_of_mem _ h)) i p v h
end

/-- A term the checker can read stays one with a term it can read put
alone at an address. -/
theorem aloneAt_checkableA : ∀ (a : List ℕ) {kp : List Val} {v x : Val}, v.CheckableA → x.CheckableA →
    (Val.aloneAt a kp v x).CheckableA
  | [], _, _, _, _, hx => by simp only [Val.aloneAt]; exact hx
  | j :: a, kp, v, x, hv, hx => by
    cases hv with
    | @map fs s c hf hs =>
      simp only [Val.aloneAt]
      split
      · rename_i k o w hj
        refine .map (fun k' o' w' hm => ?_) (fun _ h => nomatch h)
        rcases List.mem_or_eq_of_mem_set hm with hm | hm
        · exact hf k' o' w' hm
        · simp only [Prod.mk.injEq] at hm
          obtain ⟨-, -, rfl⟩ := hm
          exact aloneAt_checkableA a (hf k o w (List.mem_of_getElem? hj)) hx
      · exact .map hf hs
    | @list items s c hi hs =>
      simp only [Val.aloneAt]
      split
      · rename_i w hj
        refine .list (fun w' hm => ?_) (fun _ h => nomatch h)
        rcases List.mem_or_eq_of_mem_set hm with hm | rfl
        · exact hi w' hm
        · exact aloneAt_checkableA a (hi w (List.mem_of_getElem? hj)) hx
      · exact .list hi hs
    | meet hl hr =>
      cases j with
      | zero =>
        simp only [Val.aloneAt]
        exact .meet (aloneAt_checkableA a hl hx) (lessAt_checkableA hr _)
      | succ j =>
        simp only [Val.aloneAt]
        exact .meet (lessAt_checkableA hl _) (aloneAt_checkableA a hr hx)
    | ride h => cases j <;> exact .ride (aloneAt_checkableA a h hx)
    | link h ht => cases j <;> exact .link (aloneAt_checkableA a h hx) ht
    | len hc => cases j <;> exact .len hc
    | @or arms ha =>
      simp only [Val.aloneAt]
      split
      · rename_i rk b hj
        exact aloneAt_checkableA a (ha rk b (List.mem_of_getElem? hj)) hx
      · exact .or ha
    | pref hx' => cases j <;> exact aloneAt_checkableA a hx' hx
    | nof hn hcs => cases j <;> exact .nof hn hcs
    | call ha => cases j <;> exact .call ha
    | must hc => cases j <;> exact .must hc
    | when hc ht he => cases j <;> exact .when hc ht he
    | contains hc hn => cases j <;> exact .contains hc hn
    | rest ht h1 h2 h3 => cases j <;> exact .rest ht h1 h2 h3
    | @selectKey arms d hp hr hd =>
      simp only [Val.aloneAt]
      split
      · rename_i p b hj
        have h := pairsSet_checkableA hp hr hj (aloneAt_checkableA (kp := kp) a (hr p b (List.mem_of_getElem? hj)) hx)
        exact .selectKey h.1 h.2 hd
      · refine .selectKey hp hr fun e' he => ?_
        cases d with
        | none => simp at he
        | some e =>
          simp only [Option.map_some, Option.some.injEq] at he
          exact he ▸ aloneAt_checkableA a (hd e rfl) hx
    | @selectLit s arms d hp hr hd =>
      simp only [Val.aloneAt]
      split
      · rename_i p b hj
        have h := pairsSet_checkableA hp hr hj (aloneAt_checkableA (kp := kp) a (hr p b (List.mem_of_getElem? hj)) hx)
        exact .selectLit h.1 h.2 hd
      · refine .selectLit hp hr fun e' he => ?_
        cases d with
        | none => simp at he
        | some e =>
          simp only [Option.map_some, Option.some.injEq] at he
          exact he ▸ aloneAt_checkableA a (hd e rfl) hx
    | _ => cases j <;> (constructor <;> assumption)

/-- The term a term the checker can read holds at an address is one it
can read. -/
theorem termAt_checkableA : ∀ (a : List ℕ) {v w : Val}, v.CheckableA → v.termAt a = some w → w.CheckableA
  | [], _, _, hv, h => by
    simp only [Val.termAt, Option.some.injEq] at h
    exact h ▸ hv
  | j :: a, v, w, hv, h => by
    cases hv with
    | @map fs s c hf hs =>
      simp only [Val.termAt] at h
      cases hj : fs[j]? with
      | none => rw [hj] at h; exact nomatch h
      | some f =>
        rw [hj] at h
        obtain ⟨k, o, u⟩ := f
        exact termAt_checkableA a (hf k o u (List.mem_of_getElem? hj)) h
    | @list items s c hi hs =>
      simp only [Val.termAt] at h
      cases hj : items[j]? with
      | none => rw [hj] at h; exact nomatch h
      | some u =>
        rw [hj] at h
        exact termAt_checkableA a (hi u (List.mem_of_getElem? hj)) h
    | meet hl hr =>
      cases j with
      | zero => exact termAt_checkableA a hl (by simpa only [Val.termAt] using h)
      | succ j => exact termAt_checkableA a hr (by simpa only [Val.termAt] using h)
    | ride h' => cases j <;> exact termAt_checkableA a h' (by simpa only [Val.termAt] using h)
    | link h' _ => cases j <;> exact termAt_checkableA a h' (by simpa only [Val.termAt] using h)
    | @or arms ha =>
      simp only [Val.termAt] at h
      cases hj : arms[j]? with
      | none => rw [hj] at h; exact nomatch h
      | some p =>
        rw [hj] at h
        obtain ⟨rk, u⟩ := p
        exact termAt_checkableA a (ha rk u (List.mem_of_getElem? hj)) h
    | pref hx' => cases j <;> exact termAt_checkableA a hx' (by simpa only [Val.termAt] using h)
    | @selectKey arms d _ hr hd =>
      simp only [Val.termAt] at h
      cases hj : arms[j]? with
      | some pb =>
        rw [hj] at h
        obtain ⟨p, b⟩ := pb
        exact termAt_checkableA a (hr p b (List.mem_of_getElem? hj)) h
      | none =>
        rw [hj] at h
        cases d with
        | none => exact nomatch h
        | some e => exact termAt_checkableA a (hd e rfl) h
    | @selectLit s arms d _ hr hd =>
      simp only [Val.termAt] at h
      cases hj : arms[j]? with
      | some pb =>
        rw [hj] at h
        obtain ⟨p, b⟩ := pb
        exact termAt_checkableA a (hr p b (List.mem_of_getElem? hj)) h
      | none =>
        rw [hj] at h
        cases d with
        | none => exact nomatch h
        | some e => exact termAt_checkableA a (hd e rfl) h
    | _ => cases j <;> simp [Val.termAt] at h

mutual
/-- Each disjunction and lone preference a term the checker can read
holds where `Val.orNodes` finds it is a term the checker can read. -/
theorem orNodes_checkableA : ∀ {v : Val}, v.CheckableA → ∀ (pos : List Seg) (addr : List ℕ) (prefs : Bool) n,
    n ∈ v.orNodes pos addr prefs → n.2.2.CheckableA
  | .or _, .or ha, pos, addr, prefs, n, hn => by
    simp only [Val.orNodes, List.mem_append, List.mem_singleton] at hn
    rcases hn with hn | rfl
    · exact onArms_checkableA ha pos addr prefs 0 n hn
    · exact .or ha
  | .pref _ _, .pref hx, pos, addr, prefs, n, hn => by
    simp only [Val.orNodes, List.mem_append] at hn
    rcases hn with hn | hn
    · exact orNodes_checkableA hx pos _ prefs n hn
    · split at hn
      · rw [List.mem_singleton] at hn
        subst hn
        exact .pref hx
      · simp only [List.not_mem_nil] at hn
  | .map fs _ _, .map hf _, pos, addr, prefs, n, hn => onFields_checkableA hf pos addr prefs 0 n hn
  | .list items _ _, .list hi _, pos, addr, prefs, n, hn => onItems_checkableA hi pos addr prefs 0 n hn
  | .meet _ _, .meet hl hr, pos, addr, prefs, n, hn => by
    simp only [Val.orNodes, List.mem_append] at hn
    rcases hn with hn | hn
    · exact orNodes_checkableA hl pos _ prefs n hn
    · exact orNodes_checkableA hr pos _ prefs n hn
  | .ride _ _ _, .ride h, pos, addr, prefs, n, hn => orNodes_checkableA h pos _ prefs n hn
  | .link _ _, .link h _, pos, addr, prefs, n, hn => orNodes_checkableA h pos _ prefs n hn
  | .select _ _ _, .selectKey _ hr hd, pos, addr, _, n, hn => by
    simp only [Val.orNodes, List.mem_append] at hn
    rcases hn with hn | hn
    · exact onResults_checkableA hr pos addr 0 n hn
    · exact onDefault_checkableA hd pos _ n hn
  | .select _ _ _, .selectLit _ hr hd, pos, addr, _, n, hn => by
    simp only [Val.orNodes, List.mem_append] at hn
    rcases hn with hn | hn
    · exact onResults_checkableA hr pos addr 0 n hn
    · exact onDefault_checkableA hd pos _ n hn
  | .len _, _, _, _, _, _, hn
  | .nof _ _, _, _, _, _, _, hn | .call _ _, _, _, _, _, _, hn
  | .must _ _, _, _, _, _, _, hn | .when _ _ _, _, _, _, _, _, hn
  | .contains _ _, _, _, _, _, _, hn | .rest _ _, _, _, _, _, _, hn
  | .alias _, _, _, _, _, _, hn
  | .path _, _, _, _, _, _, hn => by simp only [Val.orNodes, List.not_mem_nil] at hn
  | .integer, _, _, _, _, _, hn | .float, _, _, _, _, _, hn
  | .biginteger, _, _, _, _, _, hn | .bigdecimal, _, _, _, _, _, hn
  | .number, _, _, _, _, _, hn | .string, _, _, _, _, _, hn
  | .anyString, _, _, _, _, _, hn | .boolean, _, _, _, _, _, hn
  | .mapKind, _, _, _, _, _, hn | .listKind, _, _, _, _, _, hn
  | .pathKind, _, _, _, _, _, hn | .typedKind _, _, _, _, _, _, hn | .lit _, _, _, _, _, _, hn
  | .addr _, _, _, _, _, _, hn | .min _, _, _, _, _, _, hn
  | .max _, _, _, _, _, _, hn | .above _, _, _, _, _, _, hn
  | .beneath _, _, _, _, _, _, hn | .neq _, _, _, _, _, _, hn
  | .mulof _, _, _, _, _, _, hn | .unique _, _, _, _, _, _, hn
  | .grammar _, _, _, _, _, _, hn | .any, _, _, _, _, _, hn
  | .absent, _, _, _, _, _, hn | .hole, _, _, _, _, _, hn
  | .nil, _, _, _, _, _, hn | .nothing, _, _, _, _, _, hn
  | .key, _, _, _, _, _, hn | .keyUp _, _, _, _, _, _, hn =>
    by simp only [Val.orNodes, List.not_mem_nil] at hn

theorem onFields_checkableA : ∀ {fs : List (String × Bool × Val)}, (∀ k o v, (k, o, v) ∈ fs → v.CheckableA) →
    ∀ (pos : List Seg) (addr : List ℕ) (prefs : Bool) (j : ℕ) n, n ∈ onFields pos addr prefs j fs → n.2.2.CheckableA
  | [], _, _, _, _, _, _, hn => by simp only [onFields, List.not_mem_nil] at hn
  | (k, o, v) :: fs, hf, pos, addr, prefs, j, n, hn => by
    simp only [onFields, List.mem_append] at hn
    rcases hn with hn | hn
    · exact orNodes_checkableA (hf k o v List.mem_cons_self) _ _ prefs n hn
    · exact onFields_checkableA (fun k o v hv => hf k o v (List.mem_cons_of_mem _ hv)) pos addr prefs (j + 1) n hn

theorem onItems_checkableA : ∀ {items : List Val}, (∀ v, v ∈ items → v.CheckableA) →
    ∀ (pos : List Seg) (addr : List ℕ) (prefs : Bool) (j : ℕ) n, n ∈ onItems pos addr prefs j items → n.2.2.CheckableA
  | [], _, _, _, _, _, _, hn => by simp only [onItems, List.not_mem_nil] at hn
  | v :: vs, hi, pos, addr, prefs, j, n, hn => by
    simp only [onItems, List.mem_append] at hn
    rcases hn with hn | hn
    · exact orNodes_checkableA (hi v List.mem_cons_self) _ _ prefs n hn
    · exact onItems_checkableA (fun v hv => hi v (List.mem_cons_of_mem _ hv)) pos addr prefs (j + 1) n hn

theorem onArms_checkableA : ∀ {arms : List (ℕ × Val)}, (∀ r a, (r, a) ∈ arms → a.CheckableA) →
    ∀ (pos : List Seg) (addr : List ℕ) (prefs : Bool) (j : ℕ) n, n ∈ onArms pos addr prefs j arms → n.2.2.CheckableA
  | [], _, _, _, _, _, _, hn => by simp only [onArms, List.not_mem_nil] at hn
  | (r, a) :: as, ha, pos, addr, prefs, j, n, hn => by
    simp only [onArms, List.mem_append] at hn
    rcases hn with hn | hn
    · exact orNodes_checkableA (ha r a List.mem_cons_self) _ _ prefs n hn
    · exact onArms_checkableA (fun r' a' h => ha r' a' (List.mem_cons_of_mem _ h)) pos addr prefs (j + 1) n hn

theorem onResults_checkableA : ∀ {arms : List (Val × Val)}, (∀ p r, (p, r) ∈ arms → r.CheckableA) →
    ∀ (pos : List Seg) (addr : List ℕ) (j : ℕ) n, n ∈ onResults pos addr j arms → n.2.2.CheckableA
  | [], _, _, _, _, _, hn => by simp only [onResults, List.not_mem_nil] at hn
  | (p, r) :: ps, hr, pos, addr, j, n, hn => by
    simp only [onResults, List.mem_append] at hn
    rcases hn with hn | hn
    · exact orNodes_checkableA (hr p r List.mem_cons_self) _ _ false n hn
    · exact onResults_checkableA (fun p' r' h => hr p' r' (List.mem_cons_of_mem _ h)) pos addr (j + 1) n hn

theorem onDefault_checkableA : ∀ {d : Option Val}, (∀ e, d = some e → e.CheckableA) →
    ∀ (pos : List Seg) (addr : List ℕ) n, n ∈ onDefault pos addr d → n.2.2.CheckableA
  | none, _, _, _, _, hn => by simp only [onDefault, List.not_mem_nil] at hn
  | some e, hd, pos, addr, n, hn => by
    simp only [onDefault] at hn
    exact orNodes_checkableA (hd e rfl) pos addr false n hn
end

/-- The arms of a disjunction or a lone preference the checker can read
are terms it can read. -/
theorem nodeArms_checkableA {v : Val} (h : v.CheckableA) : ∀ rk a, (rk, a) ∈ v.nodeArms → a.CheckableA := by
  intro rk a hm
  cases h with
  | or ha => exact ha rk a hm
  | pref hx =>
    simp only [Val.nodeArms, List.mem_singleton, Prod.mk.injEq] at hm
    exact hm.2 ▸ hx
  | _ => simp [Val.nodeArms] at hm

theorem markLift_checkableA {v : Val} (h : v.CheckableA) : (markLift v).CheckableA := by
  unfold markLift
  split
  · exact .ride h
  · exact h

theorem Decls.ofPathsHeld_checkableA {ds : Decls} {held roots : List Val} {pos : List Seg} {ps : List (List Seg)}
    {us : List Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hh : ∀ v, v ∈ held → v.CheckableA)
    (hr : ∀ v, v ∈ roots → v.CheckableA) : ∀ d, d ∈ ds.ofPathsHeld held pos roots ps us → d.2.CheckableA := by
  intro d hd
  rcases List.mem_append.mp hd with hd | hd
  · exact Decls.ofPaths_checkableA (bs := []) hb hh (fun _ h => nomatch h) _ d hd
  · exact Decls.ofPaths_checkableA (bs := []) hb hr (fun _ h => nomatch h) _ d hd

theorem iaArms_checkableA {ok : List Seg → Bool} {v : Val} (h : v.CheckableA) :
    (iaArms ok v).CheckableA := by
  cases h with
  | or ha =>
    simp only [iaArms]
    refine .or fun r b hm => ?_
    obtain ⟨a, hma, he⟩ := List.mem_map.mp hm
    split at he
    · exact ha r b (he ▸ hma)
    · cases he
      exact .nil
  | _ => simp only [iaArms]; (constructor <;> assumption)

theorem mem_iaFields {ok : List Seg → Bool} {k : String} {o : Bool} {w : Val} :
    ∀ {fs : List (String × Bool × Val)}, (k, o, w) ∈ iaFields ok fs →
      ∃ v, (k, o, v) ∈ fs ∧ iaArms ok (v.inArms ok) = w
  | [], h => by simp [iaFields] at h
  | (k', o', v') :: fs, h => by
    simp only [iaFields, List.mem_cons] at h
    rcases h with h | h
    · cases h
      exact ⟨v', List.mem_cons_self, rfl⟩
    · obtain ⟨v, hv, he⟩ := mem_iaFields h
      exact ⟨v, List.mem_cons_of_mem _ hv, he⟩

theorem mem_iaItems {ok : List Seg → Bool} {w : Val} :
    ∀ {vs : List Val}, w ∈ iaItems ok vs → ∃ v, v ∈ vs ∧ iaArms ok (v.inArms ok) = w
  | [], h => by simp [iaItems] at h
  | v' :: vs, h => by
    simp only [iaItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ⟨v', List.mem_cons_self, rfl⟩
    · obtain ⟨v, hv, he⟩ := mem_iaItems h
      exact ⟨v, List.mem_cons_of_mem _ hv, he⟩

/-- A term with the arms inside it read is a term the checker can read. -/
theorem inArms_checkableA {ok : List Seg → Bool} {v : Val} (h : v.CheckableA) :
    (v.inArms ok).CheckableA := by
  induction h with
  | @map fs spread closed _ hs ihf _ =>
    refine .map (fun k o w hm => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_iaFields hm
    exact iaArms_checkableA (ihf k o v hv)
  | @list items spread closed _ hs ihi _ =>
    refine .list (fun w hm => ?_) hs
    obtain ⟨v, hv, rfl⟩ := mem_iaItems hm
    exact iaArms_checkableA (ihi v hv)
  | meet _ _ iha ihb => exact .meet iha ihb
  | ride _ ih => exact .ride ih
  | _ => simp only [Val.inArms]; (constructor <;> assumption)

/-- An arm read where it holds is a term the checker can read. -/
theorem Decls.armChosen_checkableA {L1 : Decls} {W : Option Decls} {r : Decls → Val → List Val}
    {doc : Val → Decls × Val}
    {pre : String} {pos : List Seg} {root a : Val} {alone : Option (Val → Decls × Val)} (hr : RootsReadable r)
    (hL : ∀ d, d ∈ L1 → d.2.CheckableA)
    (hdoc : ∀ x, x.CheckableA → (∀ d, d ∈ (doc x).1 → d.2.CheckableA) ∧ (doc x).2.CheckableA)
    (hown : ∀ own, alone = some own → ∀ x, x.CheckableA →
      (∀ d, d ∈ (own x).1 → d.2.CheckableA) ∧ (own x).2.CheckableA)
    (ha : a.CheckableA) : (L1.armChosen W r doc pre pos root a alone).1.CheckableA := by
  have ha₁ := membersRead_checkableA
    (P := L1.armsRead W root pos [] (expandF L1 (a.size + L1.bodiesSize + 1) a)) hL
    (armsRead_checkableA hL (expandF_checkableA hL _ _ ha) _) root pos
  have ha₀ : (if alone.isSome then (expandF L1 ((L1.membersRead (L1.armsRead W root pos []
      (expandF L1 (a.size + L1.bodiesSize + 1) a)) root pos).size + L1.bodiesSize + 1) (L1.membersRead
        (L1.armsRead W root pos [] (expandF L1 (a.size + L1.bodiesSize + 1) a)) root pos)).neutral else
      L1.membersRead (L1.armsRead W root pos [] (expandF L1 (a.size + L1.bodiesSize + 1) a)) root pos).CheckableA := by
    split
    · exact neutral_checkableA (expandF_checkableA hL _ _ ha₁)
    · exact ha₁
  unfold Decls.armChosen
  dsimp only
  generalize (if alone.isSome then _ else _ : Val) = a₀ at ha₀ ⊢
  have ha' := inArms_checkableA (ok := fun p => ((doc a₀).1.pathIn (r (doc a₀).1 (doc a₀).2) p).isSome) ha₀
  have hd := hdoc _ ha'
  split
  · split
    · rename_i own
      have ho := hown own rfl _ ha'
      exact markLift_checkableA (armed_checkableA (Decls.lift_checkableA (unparented_checkableA
        (expand_checkableA (Decls.ofPathsHeld_checkableA hd.1 (hr ho.1 ho.2) (hr hd.1 hd.2))
          (Decls.awaiting_checkableA
            ⟨Decls.ofPathsHeld_checkableA hd.1 (hr ho.1 ho.2) (hr hd.1 hd.2), named_checkableA ha'⟩).2))))
    · exact armed_checkableA (Decls.awaiting_checkableA
        ⟨Decls.ofPaths_checkableA (bs := []) hd.1 (hr hd.1 hd.2) (fun _ h => nomatch h) _, named_checkableA ha'⟩).2
  · exact .nil

/-- The declarations an arm's paths make where it holds are terms the
checker can read. -/
theorem Decls.armChosen_decls_checkableA {L1 : Decls} {W : Option Decls} {r : Decls → Val → List Val}
    {doc : Val → Decls × Val}
    {pre : String} {pos : List Seg} {root a : Val} {alone : Option (Val → Decls × Val)} (hr : RootsReadable r)
    (hL : ∀ d, d ∈ L1 → d.2.CheckableA)
    (hdoc : ∀ x, x.CheckableA → (∀ d, d ∈ (doc x).1 → d.2.CheckableA) ∧ (doc x).2.CheckableA)
    (hown : ∀ own, alone = some own → ∀ x, x.CheckableA →
      (∀ d, d ∈ (own x).1 → d.2.CheckableA) ∧ (own x).2.CheckableA)
    (ha : a.CheckableA) : ∀ d, d ∈ (L1.armChosen W r doc pre pos root a alone).2 → d.2.CheckableA := by
  have ha₁ := membersRead_checkableA
    (P := L1.armsRead W root pos [] (expandF L1 (a.size + L1.bodiesSize + 1) a)) hL
    (armsRead_checkableA hL (expandF_checkableA hL _ _ ha) _) root pos
  have ha₀ : (if alone.isSome then (expandF L1 ((L1.membersRead (L1.armsRead W root pos []
      (expandF L1 (a.size + L1.bodiesSize + 1) a)) root pos).size + L1.bodiesSize + 1) (L1.membersRead
        (L1.armsRead W root pos [] (expandF L1 (a.size + L1.bodiesSize + 1) a)) root pos)).neutral else
      L1.membersRead (L1.armsRead W root pos [] (expandF L1 (a.size + L1.bodiesSize + 1) a)) root pos).CheckableA := by
    split
    · exact neutral_checkableA (expandF_checkableA hL _ _ ha₁)
    · exact ha₁
  unfold Decls.armChosen
  dsimp only
  generalize (if alone.isSome then _ else _ : Val) = a₀ at ha₀ ⊢
  have ha' := inArms_checkableA (ok := fun p => ((doc a₀).1.pathIn (r (doc a₀).1 (doc a₀).2) p).isSome) ha₀
  have hd := hdoc _ ha'
  split
  · split
    · rename_i own
      have ho := hown own rfl _ ha'
      intro d h
      simp only [List.mem_map] at h
      obtain ⟨d', hd', rfl⟩ := h
      exact armed_checkableA (Decls.ofPathsHeld_checkableA hd.1 (hr ho.1 ho.2) (hr hd.1 hd.2) d' hd')
    · intro d h
      simp only [List.mem_map] at h
      obtain ⟨d', hd', rfl⟩ := h
      exact armed_checkableA (Decls.ofPaths_checkableA (bs := []) hd.1 (hr hd.1 hd.2) (fun _ h => nomatch h) _ d' hd')
  · intro d h
    exact nomatch h

theorem Decls.armsAt_checkableA {L1 : Decls} {W : Option Decls} {r : Decls → Val → List Val}
    {doc : List ℕ → Val → Decls × Val}
    {tag : String} {n : List ℕ × List Seg × Val}
    {root : List ℕ × List Seg × Val → Val → Val} (hr : RootsReadable r)
    (hL : ∀ d, d ∈ L1 → d.2.CheckableA)
    (hdoc : ∀ a x, x.CheckableA → (∀ d, d ∈ (doc a x).1 → d.2.CheckableA) ∧ (doc a x).2.CheckableA) :
    ∀ (i : ℕ) (as : List (ℕ × Val)), (∀ rk a, (rk, a) ∈ as → a.CheckableA) →
    (∀ rk a, (rk, a) ∈ (L1.armsAt W r doc tag n root i as).1 → a.CheckableA) ∧
      ∀ d, d ∈ (L1.armsAt W r doc tag n root i as).2 → d.2.CheckableA
  | _, [], _ => ⟨fun _ _ h => (nomatch h), fun _ h => (nomatch h)⟩
  | i, (rk, a) :: as, ha => by
    have rest := Decls.armsAt_checkableA (W := W) (tag := tag) (n := n) (root := root) hr hL hdoc (i + 1) as
      (fun rk' a' hm => ha rk' a' (List.mem_cons_of_mem _ hm))
    have h0 := ha rk a List.mem_cons_self
    simp only [Decls.armsAt, List.mem_cons, Prod.mk.injEq, List.mem_append]
    refine ⟨fun r' a' h => ?_, fun d h => ?_⟩
    · rcases h with ⟨-, rfl⟩ | h
      · exact Decls.armChosen_checkableA hr hL (hdoc n.1) (by intro _ h; cases h) h0
      · exact rest.1 r' a' h
    · rcases h with h | h
      · exact Decls.armChosen_decls_checkableA hr hL (hdoc n.1) (by intro _ h; cases h) h0 d h
      · exact rest.2 d h

/-- A disjunction or a lone preference read with each arm where it holds
is a term the checker can read, and so is each declaration it makes. -/
theorem Decls.nodeChosen_checkableA {L1 : Decls} {W : Option Decls} {r : Decls → Val → List Val}
    {doc alone : List ℕ → Val → Decls × Val} {tag : String} {n : List ℕ × List Seg × Val}
    {root : List ℕ × List Seg × Val → Val → Val} {xS : Val} (hr : RootsReadable r)
    (hL : ∀ d, d ∈ L1 → d.2.CheckableA)
    (hdoc : ∀ a x, x.CheckableA → (∀ d, d ∈ (doc a x).1 → d.2.CheckableA) ∧ (doc a x).2.CheckableA)
    (halone : ∀ a x, x.CheckableA → (∀ d, d ∈ (alone a x).1 → d.2.CheckableA) ∧ (alone a x).2.CheckableA)
    (hn : n.2.2.CheckableA) (hxS : xS.CheckableA) :
    (L1.nodeChosen W r doc alone tag n root xS).1.CheckableA ∧
      ∀ d, d ∈ (L1.nodeChosen W r doc alone tag n root xS).2 → d.2.CheckableA := by
  unfold Decls.nodeChosen
  split
  · rename_i rk x hx
    rw [hx] at hn
    cases hn with
    | pref hx' =>
      refine ⟨.or fun rk' a' hm => ?_, fun d h => ?_⟩
      · simp only [List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at hm
        rcases hm with ⟨-, rfl⟩ | ⟨-, rfl⟩
        · exact Decls.armChosen_checkableA hr hL (hdoc n.1) (by intro _ h; cases h) hx'
        · exact Decls.armChosen_checkableA rootsS_readable hL (hdoc n.1) (fun _ h => by cases h; exact halone n.1) hxS
      · simp only [List.mem_append] at h
        rcases h with h | h
        · exact Decls.armChosen_decls_checkableA hr hL (hdoc n.1) (by intro _ h; cases h) hx' d h
        · exact Decls.armChosen_decls_checkableA rootsS_readable hL (hdoc n.1)
            (fun _ h => by cases h; exact halone n.1) hxS d h
  · have ha := Decls.armsAt_checkableA (W := W) (tag := tag) (n := n) (root := root) hr hL hdoc 0 _
      (nodeArms_checkableA hn)
    exact ⟨.or ha.1, ha.2⟩

theorem Decls.nodeHeld_checkableA {L1 : Decls} {W : Option Decls} {r : Decls → Val → List Val}
    {doc alone : List ℕ → Val → Decls × Val} {tag : String} {n : List ℕ × List Seg × Val}
    {root : List ℕ × List Seg × Val → Val → Val} {xS : Val} (hr : RootsReadable r)
    (hL : ∀ d, d ∈ L1 → d.2.CheckableA)
    (hdoc : ∀ a x, x.CheckableA → (∀ d, d ∈ (doc a x).1 → d.2.CheckableA) ∧ (doc a x).2.CheckableA)
    (halone : ∀ a x, x.CheckableA → (∀ d, d ∈ (alone a x).1 → d.2.CheckableA) ∧ (alone a x).2.CheckableA)
    (hn : n.2.2.CheckableA) (hxS : xS.CheckableA) :
    (L1.nodeHeld W r doc alone tag n root xS).1.CheckableA ∧
      ∀ d, d ∈ (L1.nodeHeld W r doc alone tag n root xS).2 → d.2.CheckableA := by
  unfold Decls.nodeHeld
  split
  · rename_i rk x hx
    have hx' : x.CheckableA := by
      rw [hx] at hn
      cases hn
      assumption
    exact ⟨.pref (Decls.armChosen_checkableA hr hL (hdoc n.1) (by intro _ h; cases h) hx'),
      Decls.armChosen_decls_checkableA hr hL (hdoc n.1) (by intro _ h; cases h) hx'⟩
  · exact Decls.nodeChosen_checkableA hr hL hdoc halone hn hxS

theorem nodeIn_checkableA {Q : Val} {n : List ℕ × List Seg × Val} (hQ : Q.CheckableA)
    (hn : n.2.2.CheckableA) : (nodeIn Q n).2.2.CheckableA := by
  unfold nodeIn
  dsimp only
  cases h : Q.termAt n.1 with
  | none => exact hn
  | some w => exact termAt_checkableA n.1 hQ h

theorem prefValue_checkableA {QS : Val} {n : List ℕ × List Seg × Val} (hQS : QS.CheckableA)
    (hn : n.2.2.CheckableA) : (prefValue QS n).CheckableA := by
  have h := nodeIn_checkableA hQS hn
  unfold prefValue
  revert h
  cases (nodeIn QS n).2.2 <;> intro h <;> first | exact h | (cases h; assumption)

theorem Decls.armsChosen_checkableA {L1 : Decls} {W : Option Decls} {r : Decls → Val → List Val}
    {doc alone : List ℕ → Val → Decls × Val} {tag : ℕ → String}
    {root : List ℕ × List Seg × Val → Val → Val} (hr : RootsReadable r)
    (hL : ∀ d, d ∈ L1 → d.2.CheckableA)
    (hdoc : ∀ a x, x.CheckableA → (∀ d, d ∈ (doc a x).1 → d.2.CheckableA) ∧ (doc a x).2.CheckableA)
    (halone : ∀ a x, x.CheckableA → (∀ d, d ∈ (alone a x).1 → d.2.CheckableA) ∧ (alone a x).2.CheckableA) :
    ∀ (k : ℕ) (ns : List (List ℕ × List Seg × Val)) (Q QS : Val),
    (∀ n, n ∈ ns → n.2.2.CheckableA) → Q.CheckableA → QS.CheckableA →
    (L1.armsChosen W r doc alone tag root k ns Q QS).1.CheckableA ∧
      ∀ d, d ∈ (L1.armsChosen W r doc alone tag root k ns Q QS).2 → d.2.CheckableA
  | _, [], _, _, _, hQ, _ => ⟨hQ, fun _ h => (nomatch h)⟩
  | k, n :: ns, Q, QS, hns, hQ, hQS => by
    have hn := hns n List.mem_cons_self
    have hx := prefValue_checkableA hQS hn
    have ha := Decls.nodeChosen_checkableA (W := W) (tag := tag k) (n := nodeIn Q n) (root := root) hr hL hdoc halone
      (nodeIn_checkableA hQ hn) hx
    have hs : (if underPref ns n then
          L1.nodeHeld W Decls.rootsS doc alone (tag k) (nodeIn QS n) root (prefValue QS n)
        else L1.nodeChosen W r doc alone (tag k) (nodeIn Q n) root (prefValue QS n)).1.CheckableA ∧
        ∀ d, d ∈ (if underPref ns n then
          L1.nodeHeld W Decls.rootsS doc alone (tag k) (nodeIn QS n) root (prefValue QS n)
        else L1.nodeChosen W r doc alone (tag k) (nodeIn Q n) root (prefValue QS n)).2 → d.2.CheckableA := by
      split
      · exact Decls.nodeHeld_checkableA (W := W) (tag := tag k) (n := nodeIn QS n) (root := root)
          rootsS_readable hL hdoc halone (nodeIn_checkableA hQS hn) hx
      · exact ha
    have rest := Decls.armsChosen_checkableA (W := W) (tag := tag) (root := root) hr hL hdoc halone (k + 1) ns
      (Q.replaceAt n.1 (expand (L1.nodeChosen W r doc alone (tag k) (nodeIn Q n) root (prefValue QS n)).2
        (L1.nodeChosen W r doc alone (tag k) (nodeIn Q n) root (prefValue QS n)).1))
      (QS.replaceAt n.1 (expand (if underPref ns n then
          L1.nodeHeld W Decls.rootsS doc alone (tag k) (nodeIn QS n) root (prefValue QS n)
        else L1.nodeChosen W r doc alone (tag k) (nodeIn Q n) root (prefValue QS n)).2
        (if underPref ns n then
          L1.nodeHeld W Decls.rootsS doc alone (tag k) (nodeIn QS n) root (prefValue QS n)
        else L1.nodeChosen W r doc alone (tag k) (nodeIn Q n) root (prefValue QS n)).1))
      (fun n' hn' => hns n' (List.mem_cons_of_mem _ hn'))
      (replaceAt_checkableA _ hQ (expand_checkableA ha.2 ha.1))
      (replaceAt_checkableA _ hQS (expand_checkableA hs.2 hs.1))
    simp only [Decls.armsChosen, List.mem_append]
    exact ⟨rest.1, fun d h => h.elim (ha.2 d) (rest.2 d)⟩

theorem ownDoc_checkableA {n : String} {b : Val} (hb : b.CheckableA) : (ownDoc n b).CheckableA :=
  .map (fun k o v h => by
    simp only [List.mem_singleton, Prod.mk.injEq] at h
    obtain ⟨-, -, rfl⟩ := h
    exact hb) (fun _ h => nomatch h)

theorem splitOrs_checkableA {v : Val} (h : v.CheckableA) :
    (∀ as, as ∈ v.splitOrs.1 → ∀ p, p ∈ as → p.2.CheckableA) ∧
      ∀ c, c ∈ v.splitOrs.2 → c.CheckableA := by
  induction h with
  | meet _ _ iha ihb =>
    simp only [Val.splitOrs, List.mem_append]
    exact ⟨fun as h => h.elim (iha.1 as) (ihb.1 as), fun c h => h.elim (iha.2 c) (ihb.2 c)⟩
  | @or arms ha _ =>
    refine ⟨fun as h p hp => ?_, fun c h => ?_⟩
    · simp only [Val.splitOrs, List.mem_singleton] at h
      subst h
      exact ha p.1 p.2 hp
    · simp only [Val.splitOrs, List.not_mem_nil] at h
  | _ =>
    refine ⟨fun as h => ?_, fun c h => ?_⟩
    · simp only [Val.splitOrs, List.not_mem_nil] at h
    · simp only [Val.splitOrs, List.mem_singleton] at h
      subst h
      constructor <;> assumption

theorem foldMeet_checkableA : ∀ {cs : List Val} {acc : Val}, acc.CheckableA → (∀ c, c ∈ cs → c.CheckableA) →
    (cs.foldl .meet acc).CheckableA
  | [], _, hacc, _ => hacc
  | c :: cs, _, hacc, hc => foldMeet_checkableA (cs := cs) (.meet hacc (hc c List.mem_cons_self))
      fun c' h => hc c' (List.mem_cons_of_mem _ h)

theorem keyTerms_checkableA {k : String} {v : Val} (h : v.CheckableA) : ∀ w, w ∈ v.keyTerms k → w.CheckableA := by
  induction h with
  | meet _ _ iha ihb =>
    intro w hw
    rcases List.mem_append.mp hw with hw | hw
    · exact iha w hw
    · exact ihb w hw
  | map hf _ _ _ =>
    intro w hw
    obtain ⟨f, hm, rfl⟩ := List.mem_map.mp hw
    exact hf f.1 f.2.1 f.2.2 (List.mem_filter.mp hm).1
  | _ => intro w hw; exact nomatch hw

theorem idxTerms_checkableA {i : ℕ} {v : Val} (h : v.CheckableA) : ∀ w, w ∈ v.idxTerms i → w.CheckableA := by
  induction h with
  | meet _ _ iha ihb =>
    intro w hw
    rcases List.mem_append.mp hw with hw | hw
    · exact iha w hw
    · exact ihb w hw
  | list hi _ _ _ =>
    intro w hw
    exact hi w (List.mem_of_getElem? (Option.mem_toList.mp hw))
  | _ => intro w hw; exact nomatch hw

theorem blankKey_checkableA {k : String} {v : Val} (h : v.CheckableA) : (v.blankKey k).CheckableA := by
  induction h with
  | meet _ _ iha ihb => exact .meet iha ihb
  | map hf hs _ _ =>
    refine .map (fun k' o w hm => ?_) hs
    obtain ⟨f, hm', he⟩ := List.mem_map.mp hm
    cases he
    split
    · exact .any
    · exact hf _ _ _ hm'
  | _ => simp only [Val.blankKey]; constructor <;> assumption

theorem blankIdx_checkableA {i : ℕ} {v : Val} (h : v.CheckableA) : (v.blankIdx i).CheckableA := by
  induction h with
  | meet _ _ iha ihb => exact .meet iha ihb
  | list hi hs _ _ =>
    refine .list (fun w hm => ?_) hs
    rcases List.mem_or_eq_of_mem_set hm with hm | rfl
    · exact hi w hm
    · exact .any
  | _ => simp only [Val.blankIdx]; constructor <;> assumption

theorem gather_checkableA {h : Val → Bool} {a : Val} (ha : a.CheckableA) : ∀ {b : Val}, b.CheckableA →
    (a.gather h b).1.CheckableA ∧ (a.gather h b).2.CheckableA := by
  have hkeys : ∀ (fs : List (String × Bool × Val)) {b : Val}, b.CheckableA →
      (fs.foldl (fun b f => b.blankKey f.1) b).CheckableA := by
    intro fs
    induction fs with
    | nil => exact fun h => h
    | cons f fs ih => exact fun h => ih (blankKey_checkableA h)
  have hidx : ∀ (ps : List (Val × ℕ)) {b : Val}, b.CheckableA →
      (ps.foldl (fun b p => b.blankIdx p.2) b).CheckableA := by
    intro ps
    induction ps with
    | nil => exact fun h => h
    | cons f fs ih => exact fun h => ih (blankIdx_checkableA h)
  induction ha with
  | meet _ _ iha ihb =>
    intro b hb
    exact ⟨.meet (iha (ihb hb).2).1 (ihb hb).1, (iha (ihb hb).2).2⟩
  | map hf hs _ _ =>
    intro b hb
    refine ⟨.map (fun k o w hm => ?_) hs, hkeys _ hb⟩
    obtain ⟨f, hm', he⟩ := List.mem_map.mp hm
    cases he
    exact foldMeet_checkableA (hf f.1 f.2.1 f.2.2 hm') fun c hc => keyTerms_checkableA hb c (List.mem_filter.mp hc).1
  | list hi hs _ _ =>
    intro b hb
    refine ⟨.list (fun w hm => ?_) hs, hidx _ hb⟩
    obtain ⟨p, hm', rfl⟩ := List.mem_map.mp hm
    exact foldMeet_checkableA (hi p.1 (List.fst_mem_of_mem_zipIdx hm'))
      fun c hc => idxTerms_checkableA hb c (List.mem_filter.mp hc).1
  | _ => intro b hb; exact ⟨by simp only [Val.gather]; constructor <;> assumption, hb⟩

theorem gatheredF_checkableA {f : Val → Bool} : ∀ (n : ℕ) (off : Bool) {v : Val},
    v.CheckableA → (v.gatheredF f n off).CheckableA
  | 0, _, _, h => h
  | n + 1, off, v, h => by
    cases h with
    | meet ha hb =>
      simp only [Val.gatheredF]
      split
      · exact .meet (gatheredF_checkableA n false (gather_checkableA ha hb).1)
          (gatheredF_checkableA n false (gather_checkableA ha hb).2)
      · exact .meet (gatheredF_checkableA n true ha) (gatheredF_checkableA n true hb)
    | map hf hs =>
      refine .map (fun k o w hm => ?_) hs
      obtain ⟨f, hm', he⟩ := List.mem_map.mp hm
      cases he
      exact gatheredF_checkableA n false (hf f.1 f.2.1 f.2.2 hm')
    | list hi hs =>
      refine .list (fun w hm => ?_) hs
      obtain ⟨v, hm', rfl⟩ := List.mem_map.mp hm
      exact gatheredF_checkableA n false (hi v hm')
    | or ha =>
      refine .or fun r a hm => ?_
      obtain ⟨p, hm', he⟩ := List.mem_map.mp hm
      cases he
      exact gatheredF_checkableA n false (ha p.1 p.2 hm')
    | pref hx => exact .pref (gatheredF_checkableA n _ hx)
    | ride hx => exact .ride (gatheredF_checkableA n _ hx)
    | link hx ht => exact .link (gatheredF_checkableA n _ hx) ht
    | _ => simp only [Val.gatheredF]; constructor <;> assumption

/-- The templates of a term the checker can read are such terms. -/
theorem templates_checkableA {v : Val} (h : v.CheckableA) : ∀ t, t ∈ v.templates → t.CheckableA := by
  induction h with
  | meet _ _ iha ihb =>
    intro t ht
    rcases List.mem_append.mp ht with ht | ht
    · exact iha t ht
    · exact ihb t ht
  | map _ hs _ _ => exact fun t ht => hs t (Option.mem_toList.mp ht)
  | list _ hs _ _ => exact fun t ht => hs t (Option.mem_toList.mp ht)
  | _ => intro t ht; exact absurd ht (by simp [Val.templates])

/-- A term the checker can read stays one with each member that reads its
place met with the disjunction a template lands on it. -/
theorem landChoices_checkableA {h : Val → Bool} {v : Val} (hv : v.CheckableA) :
    ∀ ts : List Val, (∀ t, t ∈ ts → t.CheckableA) → (v.landChoices h ts).CheckableA := by
  have hw : ∀ {ts : List Val} {v : Val}, (∀ t, t ∈ ts → t.CheckableA) → v.CheckableA →
      (v.withTemplates h ts).CheckableA := fun hts hv =>
    foldMeet_checkableA hv fun c hc => hts c (List.mem_filter.mp hc).1
  have h0 : ∀ t, t ∈ ([] : List Val) → t.CheckableA := fun _ ht => absurd ht List.not_mem_nil
  induction hv with
  | meet ha hb iha ihb =>
    refine fun ts hts => .meet (iha _ fun t ht => ?_) (ihb _ fun t ht => ?_)
    · rcases List.mem_append.mp ht with ht | ht
      · exact hts t ht
      · exact templates_checkableA hb t ht
    · rcases List.mem_append.mp ht with ht | ht
      · exact hts t ht
      · exact templates_checkableA ha t ht
  | @map _ s _ _ hs ihf _ =>
    refine fun ts hts => .map (fun k o w hm => ?_) hs
    obtain ⟨v, hv, rfl⟩ := (mem_mapFields (g := choiceFields h (ts ++ s.toList)) rfl fun _ _ _ _ => rfl).mp hm
    refine hw (fun t ht => ?_) (ihf k o v hv [] h0)
    rcases List.mem_append.mp ht with ht | ht
    · exact hts t ht
    · exact hs t (Option.mem_toList.mp ht)
  | @list _ s _ _ hs ihi _ =>
    refine fun ts hts => .list (fun w hm => ?_) hs
    obtain ⟨v, hv, rfl⟩ := (mem_mapItems (g := choiceItems h (ts ++ s.toList)) rfl fun _ _ => rfl).mp hm
    refine hw (fun t ht => ?_) (ihi v hv [] h0)
    rcases List.mem_append.mp ht with ht | ht
    · exact hts t ht
    · exact hs t (Option.mem_toList.mp ht)
  | or _ ih =>
    refine fun _ _ => .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := (mem_mapArms (g := choiceArms h) rfl fun _ _ _ => rfl).mp hm
    exact ih r a ha [] h0
  | pref _ ih => exact fun _ _ => .pref (ih [] h0)
  | ride _ ih => exact fun ts hts => .ride (ih ts hts)
  | link _ ht ih _ => exact fun _ _ => .link (ih [] h0) ht
  | _ => intro _ _; simp only [Val.landChoices]; constructor <;> assumption

/-- A term the checker can read stays one with a template met with each
arm of the disjunction beside it. -/
theorem templateArms_checkableA {v : Val} (h : v.CheckableA) : v.templateArms.CheckableA := by
  have hs := splitOrs_checkableA h
  unfold Val.templateArms
  split
  rotate_left
  · exact h
  split
  · rename_i arms others heq
    rw [heq] at hs
    split
    · refine .or fun r a h' => ?_
      obtain ⟨p, hp, he⟩ := List.mem_map.mp h'
      cases he
      exact foldMeet_checkableA (hs.1 arms (List.mem_singleton.mpr rfl) p hp) hs.2
    · exact h
  · exact h

/-- A term the checker can read stays one with each name for a
disjunction read as the disjunction. -/
theorem nodesBeside_checkableA {nm : String → Option Val} {v : Val}
    (hn : ∀ n w, nm n = some w → w.CheckableA) (h : v.CheckableA) : ∀ b : Bool, (v.nodesBeside nm b).CheckableA := by
  induction h with
  | meet _ _ iha ihb => exact fun _ => templateArms_checkableA (.meet (iha _) (ihb _))
  | @alias n =>
    intro b
    rw [Val.nodesBeside]
    split
    · cases he : nm n with
      | none => exact .alias
      | some w => exact hn n w he
    · exact .alias
  | map _ hs ihf _ =>
    refine fun _ => .map (fun k o w hm => ?_) hs
    obtain ⟨v, hv, rfl⟩ := (mem_mapFields (g := nbFields nm) rfl fun _ _ _ _ => rfl).mp hm
    exact ihf k o v hv false
  | list _ hs ihi _ =>
    refine fun _ => .list (fun w hm => ?_) hs
    obtain ⟨v, hv, rfl⟩ := (mem_mapItems (g := nbItems nm) rfl fun _ _ => rfl).mp hm
    exact ihi v hv false
  | or _ ih =>
    refine fun _ => .or fun r b hm => ?_
    obtain ⟨a, ha, rfl⟩ := (mem_mapArms (g := nbArms nm) rfl fun _ _ _ => rfl).mp hm
    exact ih r a ha false
  | pref _ ih => exact fun _ => .pref (ih false)
  | ride _ ih => exact fun b => .ride (ih b)
  | link _ ht ih _ => exact fun _ => .link (ih false) ht
  | _ => intro b; simp only [Val.nodesBeside]; constructor <;> assumption

theorem prefArms_checkableA {c : Val} (h : c.CheckableA) : ∀ p, p ∈ c.prefArms → p.2.CheckableA := by
  cases c with
  | pref r x =>
    cases h with
    | pref hx =>
      intro p hp
      simp only [Val.prefArms, List.mem_cons, List.not_mem_nil, or_false] at hp
      rcases hp with rfl | rfl
      · exact hx
      · exact .pref hx
  | _ => intro p hp; rw [List.mem_singleton.mp hp]; exact h

theorem prefAlone_checkableA {c : Val} (h : c.CheckableA) : ∀ p, p ∈ c.prefAlone → p.2.CheckableA := by
  cases c with
  | pref r x =>
    cases h with
    | pref hx =>
      intro p hp
      simp only [Val.prefAlone, List.mem_cons, List.not_mem_nil, or_false] at hp
      rcases hp with rfl | rfl
      · exact hx
      · dsimp only
        split
        · exact .pref hx
        · exact .ride hx.super
  | _ => intro p hp; rw [List.mem_singleton.mp hp]; exact h

theorem meetOrs_checkableA {v : Val} (h : v.CheckableA) : v.meetOrs.CheckableA := by
  have hs := splitOrs_checkableA h
  have hfold : ∀ (more : List (List (ℕ × Val))) (acc : List (ℕ × Val)),
      (∀ p, p ∈ acc → p.2.CheckableA) → (∀ as', as' ∈ more → ∀ p, p ∈ as' → p.2.CheckableA) →
      ∀ p, p ∈ more.foldl orMeet acc → p.2.CheckableA := by
    intro more
    induction more with
    | nil => intro acc hacc _; exact hacc
    | cons c cs ih =>
      intro acc hacc hr
      exact ih (orMeet acc c) (orMeet_checkableA hacc (hr c List.mem_cons_self))
        fun as' h' => hr as' (List.mem_cons_of_mem _ h')
  have hor : ∀ as : List (ℕ × Val), (∀ p, p ∈ as → p.2.CheckableA) →
      (Val.or (as.map fun p => (p.1, (v.splitOrs.2.filter fun c => !c.isPrefB).foldl .meet p.2))).CheckableA := by
    intro as has
    refine .or fun r a h' => ?_
    obtain ⟨p, hp, he⟩ := List.mem_map.mp h'
    cases he
    exact foldMeet_checkableA (has p hp) fun c hc => hs.2 c (List.mem_filter.mp hc).1
  unfold Val.meetOrs
  split
  rotate_left
  · exact h
  dsimp only
  split
  · rename_i as more heq
    have hm : ∀ as', as' ∈ as :: more → ∀ p, p ∈ as' → p.2.CheckableA := by
      intro as' h'
      rw [← heq] at h'
      rcases List.mem_append.mp h' with h' | h'
      · exact hs.1 as' h'
      · obtain ⟨c, hc, rfl⟩ := List.mem_map.mp h'
        have hc' := hs.2 c (List.mem_filter.mp hc).1
        split
        · exact prefAlone_checkableA hc'
        · exact prefArms_checkableA hc'
    split
    · exact hor _ (hfold more as (hm as List.mem_cons_self)
        fun as' h' => hm as' (List.mem_cons_of_mem _ h'))
    · exact h
  · exact h

mutual
theorem distributed_checkableA : ∀ {v : Val}, v.CheckableA → v.distributed.CheckableA := by
  intro v h
  induction h with
  | @map fs spread closed _ hs ihf _ => exact .map (dsFields_checkableA fs ihf) hs
  | @list items spread closed _ hs ihi _ => exact .list (dsItems_checkableA items ihi) hs
  | @or arms _ iha => exact .or (dsArms_checkableA arms iha)
  | pref _ ih => exact .pref ih
  | meet _ _ iha ihb => exact meetOrs_checkableA (.meet iha ihb)
  | ride _ ih => exact .ride ih
  | link _ ht ih _ => exact .link ih ht
  | @selectKey arms d hp _ _ _ ihr ihd =>
    have h := dsPairs_checkableA arms hp ihr
    exact .selectKey h.1 h.2 (dsDefault_checkableA d ihd)
  | @selectLit s arms d hp _ _ _ ihr ihd =>
    have h := dsPairs_checkableA arms hp ihr
    exact .selectLit h.1 h.2 (dsDefault_checkableA d ihd)
  | _ => constructor <;> assumption

theorem dsPairs_checkableA : ∀ (arms : List (Val × Val)), (∀ p r, (p, r) ∈ arms → p.CheckableA) →
    (∀ p r, (p, r) ∈ arms → r.distributed.CheckableA) →
    (∀ p r, (p, r) ∈ dsPairs arms → p.CheckableA) ∧ ∀ p r, (p, r) ∈ dsPairs arms → r.CheckableA
  | [], _, _ => ⟨fun _ _ h => (nomatch h), fun _ _ h => (nomatch h)⟩
  | (p, r) :: ps, hp, ih => by
    have rest := dsPairs_checkableA ps (fun p r h => hp p r (List.mem_cons_of_mem _ h))
      (fun p r h => ih p r (List.mem_cons_of_mem _ h))
    refine ⟨fun p' r' h => ?_, fun p' r' h => ?_⟩
    · simp only [dsPairs, List.mem_cons, Prod.mk.injEq] at h
      rcases h with ⟨rfl, -⟩ | h
      · exact hp _ r List.mem_cons_self
      · exact rest.1 p' r' h
    · simp only [dsPairs, List.mem_cons, Prod.mk.injEq] at h
      rcases h with ⟨-, rfl⟩ | h
      · exact ih p r List.mem_cons_self
      · exact rest.2 p' r' h

theorem dsDefault_checkableA : ∀ (d : Option Val), (∀ e, d = some e → e.distributed.CheckableA) →
    ∀ e, dsDefault d = some e → e.CheckableA
  | none, _, _, h => nomatch h
  | some e, ih, e', h => by
    simp only [dsDefault, Option.some.injEq] at h
    exact h ▸ ih e rfl

theorem dsFields_checkableA : ∀ (fs : List (String × Bool × Val)),
    (∀ k o v, (k, o, v) ∈ fs → v.distributed.CheckableA) →
    ∀ k o v, (k, o, v) ∈ dsFields fs → v.CheckableA
  | [], _, _, _, _, h => nomatch h
  | (k, o, v) :: fs, ih, k', o', v', h => by
    simp only [dsFields, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl, rfl⟩ | h
    · exact ih _ _ _ List.mem_cons_self
    · exact dsFields_checkableA fs (fun k o v h' => ih k o v (List.mem_cons_of_mem _ h')) k' o' v' h

theorem dsItems_checkableA : ∀ (items : List Val), (∀ v, v ∈ items → v.distributed.CheckableA) →
    ∀ v, v ∈ dsItems items → v.CheckableA
  | [], _, _, h => nomatch h
  | v :: vs, ih, v', h => by
    simp only [dsItems, List.mem_cons] at h
    rcases h with rfl | h
    · exact ih _ List.mem_cons_self
    · exact dsItems_checkableA vs (fun v h' => ih v (List.mem_cons_of_mem _ h')) v' h

theorem dsArms_checkableA : ∀ (arms : List (ℕ × Val)), (∀ r a, (r, a) ∈ arms → a.distributed.CheckableA) →
    ∀ r a, (r, a) ∈ dsArms arms → a.CheckableA
  | [], _, _, _, h => nomatch h
  | (r, a) :: as, ih, r', a', h => by
    simp only [dsArms, List.mem_cons, Prod.mk.injEq] at h
    rcases h with ⟨rfl, rfl⟩ | h
    · exact ih _ _ List.mem_cons_self
    · exact dsArms_checkableA as (fun r a h' => ih r a (List.mem_cons_of_mem _ h')) r' a' h
end

/-- A term the checker can read stays one with each member beside a
disjunction brought together with it, under declarations it can read. -/
theorem besideMet_checkableA {ds : Decls} {v : Val} (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hv : v.CheckableA) :
    (v.besideMet ds.nodeBodies).CheckableA := by
  unfold Val.besideMet
  split
  · exact hv
  · refine nodesBeside_checkableA (fun n w h => ?_) (gatheredF_checkableA _ _ hv) false
    obtain ⟨_, hk⟩ := lookup_some_mem h
    obtain ⟨d, _, he⟩ := List.mem_map.mp (List.mem_filter.mp hk).1
    cases he
    exact expandF_checkableA hb _ _ .alias

/-- A document's declarations and schema read with each arm read where it
holds are terms the checker can read. -/
theorem Decls.readArms_checkableA {L1 : Decls} {W : Option Decls} {ds' : Decls} {r : Decls → Val → List Val}
    {P : Val}
    {ns : List (List ℕ × List Seg × Val)} {root : List ℕ × List Seg × Val → Val → Val}
    {isBody : String → Bool} {drop : List String} (hr : RootsReadable r) (hds : ∀ d, d ∈ ds' → d.2.CheckableA)
    (hL : ∀ d, d ∈ L1 → d.2.CheckableA) (hP : P.CheckableA)
    (hns : ∀ n, n ∈ ns → n.2.2.CheckableA) :
    (L1.readArms W ds' r P ns root isBody drop).2.CheckableA ∧
      ∀ d, d ∈ (L1.readArms W ds' r P ns root isBody drop).1 → d.2.CheckableA := by
  have top := Decls.armsChosen_checkableA (W := W) (doc := fun a x => (ds', P.chooseAt a x))
    (alone := fun a x => (ds', Val.aloneAt a [] P x)) (tag := toString)
    (root := root) hr hL (fun a x hx => ⟨hds, chooseAt_checkableA a hP hx⟩)
    (fun a x hx => ⟨hds, aloneAt_checkableA a hP hx⟩) 0 ns P P hns hP hP
  have own : ∀ d, d ∈ ds' → _ := fun d hd => Decls.armsChosen_checkableA (W := W)
    (doc := fun a x => (ds', ownDoc d.1 (d.2.chooseAt a x)))
    (alone := fun a x => (ds', ownDoc d.1 (Val.aloneAt a [] d.2 x))) (tag := fun k => d.1 ++ "#" ++ toString k)
    (root := fun n a => L1.treeAt r (ownDoc d.1 (d.2.chooseAt n.1 a)) n.2.1) hr hL
    (fun a x hx => ⟨hds, ownDoc_checkableA (chooseAt_checkableA a (hds d hd) hx)⟩)
    (fun a x hx => ⟨hds, ownDoc_checkableA (aloneAt_checkableA a (hds d hd) hx)⟩) 0
    (d.2.armNodes [.own d.1]) d.2 d.2
    (fun n hn => orNodes_checkableA (hds d hd) _ [] _ n (List.mem_filter.mp hn).1) (hds d hd) (hds d hd)
  unfold Decls.readArms
  dsimp only
  refine ⟨top.1, fun d hd => ?_⟩
  simp only [List.mem_append, List.mem_map, List.mem_flatMap, List.mem_filter] at hd
  rcases hd with ⟨⟨d', hd', rfl⟩, -⟩ | ⟨d', ⟨hd', -⟩, hm⟩ | hd
  · split
    · exact (own d' hd').1
    · exact hds d' hd'
  · exact (own d' hd').2 d hm
  · exact top.2 d hd

/-- A document the definition reads from one the checker can read, and
its declarations, each body read at its own place, each other template
left to admit any member and each arm read where it holds, are terms
the checker can read. -/
theorem Decls.preparedFrom_readable {ds : Decls} {r : Decls → Val → List Val} {root : Val}
    {W : Option Decls} {L : Decls × Val} (hr : RootsReadable r) (hL : ∀ d, d ∈ L.1 → d.2.CheckableA)
    (hL2 : L.2.CheckableA) :
    (ds.preparedFrom r root W L).2.CheckableA ∧ ∀ d, d ∈ (ds.preparedFrom r root W L).1 → d.2.CheckableA := by
<<<<<<< c015b31ec
  have hT : ∀ f : String → Bool, (L.2.unfoldAt f fun n => expandF L.1 1 (.alias n)).CheckableA :=
    fun _ => unfoldAt_checkableA (fun n _ => expandF_checkableA hL 1 (.alias n) .alias) hL2
  have hU : ∀ (f : String → Bool) (v : Val), v.CheckableA →
      (v.unfoldAt f fun n => (expandF L.1 1 (.alias n)).neutral).CheckableA :=
    fun _ _ hv => unfoldAt_checkableA (fun n _ => neutral_checkableA (expandF_checkableA hL 1 (.alias n) .alias)) hv
  unfold Decls.preparedFrom
  dsimp only
  refine Decls.readArms_checkableA hr ?_ hL
    (distributed_checkableA (hU _ _ (membersRead_checkableA hL (armsRead_checkableA hL (hT _) _) _ _)))
    fun n hn => orNodes_checkableA
      (distributed_checkableA (hU _ _ (membersRead_checkableA hL (armsRead_checkableA hL (hT _) _) _ _))) [] [] _ n
      (List.mem_filter.mp hn).1
=======
  have hread : ∀ {v : Val}, v.CheckableA → ((v.besideMet L.1.nodeBodies).distributed).CheckableA :=
    fun hv => distributed_checkableA (besideMet_checkableA hL hv)
  have hland : ∀ {v : Val}, v.CheckableA → (v.landChoices (·.holdsBody L.1.nodeBodies) []).CheckableA := fun hv =>
    landChoices_checkableA hv [] fun _ ht => absurd ht List.not_mem_nil
  have hP : ∀ f : String → Bool, (((L.1.membersRead (L.1.armsRead W root [] []
      (((L.2.unfoldAt f fun n => expandF L.1 1 (.alias n)).landChoices (·.holdsBody L.1.nodeBodies) []).besideMet
        L.1.nodeBodies)) root []).besideMet L.1.nodeBodies).distributed).CheckableA := fun _ =>
    hread (membersRead_checkableA hL (armsRead_checkableA hL
      (besideMet_checkableA hL (hland (unfoldAt_checkableA (fun n _ => expandF_checkableA hL 1 (.alias n) .alias) hL2))) _) _ _)
  unfold Decls.preparedFrom
  dsimp only
  refine Decls.readArms_checkableA hr ?_ hL (hP _)
    fun n hn => orNodes_checkableA (hP _) [] [] _ n (List.mem_filter.mp hn).1
>>>>>>> 10aff2b67
  intro d hd
  simp only [List.mem_map] at hd
  obtain ⟨d', hd', rfl⟩ := hd
  dsimp only
  split
  · exact hread (ownRead_checkableA hL (hland (hL d' hd')))
  · split
    · refine neutral_checkableA ?_
      unfold Decls.copyArms
      cases (Decls.usePlaces _ _).lookup d'.1 with
      | none => exact hL d' hd'
      | some q => exact armsRead_checkableA hL (hL d' hd') q
    · split
      · exact neutral_checkableA (hL d' hd')
      · exact hL d' hd'

/-- A document the definition reads, and its declarations, are terms the
checker can read. -/
theorem Decls.prepared_readable {ds : Decls} {S : Val} {rl r : Decls → Val → List Val} {oj : Option Data}
    (hrl : RootsReadable rl) (hr : RootsReadable r) (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    (ds.prepared S rl r oj).2.CheckableA ∧ ∀ d, d ∈ (ds.prepared S rl r oj).1 → d.2.CheckableA := by
  have hL0 : ∀ d, d ∈ (ds.linked S rl oj).1 → d.2.CheckableA :=
    Decls.placed_bodies_checkableA (Decls.withRel_checkableA hb) hS
  have hL02 : (ds.linked S rl oj).2.CheckableA :=
    withRefers_checkableA hrl (Decls.placed_bodies_checkableA (Decls.withRel_checkableA hb) hS)
      (withMoves_checkableA (Decls.placed_checkableA (Decls.withRel_checkableA hb) hS))
  unfold Decls.prepared
  dsimp only
  split
  · exact Decls.preparedFrom_readable hr hL0 hL02
  · exact Decls.preparedFrom_readable hr (Decls.readTaken_checkableA hL0 hL02 _).1
      (Decls.readTaken_checkableA hL0 hL02 _).2

theorem Decls.prepared_checkableA {ds : Decls} {S : Val} {rl r : Decls → Val → List Val} {oj : Option Data}
    (hrl : RootsReadable rl) (hr : RootsReadable r) (hb : ∀ d, d ∈ ds → d.2.CheckableA) (hS : S.CheckableA) :
    (ds.prepared S rl r oj).2.CheckableA :=
  (Decls.prepared_readable hrl hr hb hS).1

/-- A document's declarations as the definition reads them are terms
the checker can read. -/
theorem Decls.prepared_bodies_checkableA {ds : Decls} {S : Val} {rl r : Decls → Val → List Val}
    {oj : Option Data} (hrl : RootsReadable rl) (hr : RootsReadable r) (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) : ∀ d, d ∈ (ds.prepared S rl r oj).1 → d.2.CheckableA :=
  (Decls.prepared_readable hrl hr hb hS).2

/-- `vetA` computes `VetA` wherever the checker can read the document
it hands `vet` with the data's paths read as names, whatever the
schema's own reading holds, since the `error` class reads only the
names, the alias-cycle rule and the schema's form (`vet_error_iff`): a
selection the schema leaves open, which waits for the data, among
them. -/
theorem vetA_iff_data {m : Mode} {ds ds' : Decls} {S S' : Val} {j : Data}
    (hbP : ∀ d, d ∈ (ds'.withPaths S' j).1 → d.2.CheckableA)
    (hRP : ((ds'.withPaths S' j).1.readR (ds'.withPaths S' j).2).CheckableA) (v : Verdict) :
    vetA m ds S ds' S' j = v ↔ VetA m ds S ds' S' j v := by
  have hvP := vet_iff (m := m) (ds := (ds'.withPaths S' j).1) (S := (ds'.withPaths S' j).2) (j := j) hbP hRP
  unfold vetA
  by_cases hr : ds.resolvesB S = true
  · rw [if_pos hr]
    have hR := Decls.resolvesB_iff.mp hr
    by_cases he : vet m (ds.withPathsS S).1 (ds.withPathsS S).2 j = .error
    · rw [if_pos he]
      have hE := vet_error_iff.mp he
      cases v <;> simp only [VetA, hR, hE, not_true_eq_false, false_and, and_false, or_true,
        reduceCtorEq]
    · rw [if_neg he]
      have hE : ¬ Vet m (ds.withPathsS S).1 (ds.withPathsS S).2 j .error := fun h => he (vet_error_iff.mpr h)
      cases hp : vet m (ds'.withPaths S' j).1 (ds'.withPaths S' j).2 j <;> cases v <;>
        simp only [VetA, hR, hE, ← hvP, hp, not_true_eq_false, not_false_eq_true,
          or_true, or_false, and_false, and_true, reduceCtorEq]
  · rw [if_neg hr]
    have hR : ¬ ds.Resolves S := fun h => hr (Decls.resolvesB_iff.mpr h)
    cases v <;> simp only [VetA, hR, not_false_eq_true, true_or, false_and, reduceCtorEq]

/-- `vetA` computes `VetA` on every document whose reading with the data
has bodies and a schema that read no pattern and no format. The
schema's own reading decides only the `error` class, which `vet`
computes on any document (`vet_error_iff`). -/
theorem vetA_iff {m : Mode} {ds ds' : Decls} {S S' : Val} {j : Data}
    (hb' : ∀ d, d ∈ ds' → d.2.CheckableA) (hS' : S'.CheckableA) (v : Verdict) :
    vetA m ds S ds' S' j = v ↔ VetA m ds S ds' S' j v :=
  have hP := Decls.withPathsFrom_checkableA hb' hS'
    (Decls.roundsD_checkableA (j := j) hb' hS').1 (Decls.roundsD_checkableA (j := j) hb' hS').2
  have hbP := Decls.callsMade_checkableA hP.1
  vetA_iff_data hbP (readR_checkableA hbP hP.2) v

/-- Whether the checker can read the document `vetA` hands `vet` with
the data's paths read as names, with its bodies, computed. -/
def Decls.readsDB (ds' : Decls) (S' : Val) (j : Data) : Bool :=
  (ds'.withPaths S' j).1.all (·.2.checkableAB) && ((ds'.withPaths S' j).1.readR (ds'.withPaths S' j).2).checkableAB

theorem vetA_iff_readsD {m : Mode} {ds ds' : Decls} {S S' : Val} {j : Data} (h : ds'.readsDB S' j = true)
    (v : Verdict) : vetA m ds S ds' S' j = v ↔ VetA m ds S ds' S' j v := by
  simp only [Decls.readsDB, Bool.and_eq_true, List.all_eq_true] at h
  exact vetA_iff_data (fun d hd => (Val.checkableAB_iff _).mp (h.1 d hd)) ((Val.checkableAB_iff _).mp h.2) v

/-- `vetL` computes `VetL` on every document whose bodies and schema
read no pattern and no format. -/
theorem vetL_iff {m : Mode} {ds : Decls} {S : Val} {j : Data} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) (v : Verdict) : vetL m ds S j = v ↔ VetL m ds S j v :=
  have h : Decls.ReadableDoc (ds.preparedD S j) := Decls.labelled_checkableA
    ⟨Decls.prepared_bodies_checkableA Decls.linkReader_readable (rootsD_readable j) hb hS,
      Decls.prepared_checkableA Decls.linkReader_readable (rootsD_readable j) hb hS⟩
  vetA_iff (ds := (ds.preparedS S).1) (S := (ds.preparedS S).2) (ds' := (ds.preparedD S j).1)
    (S' := (ds.preparedD S j).2) h.1 h.2 v

/-- `vetP` computes `VetP` where `vetL` computes `VetL` on the document
with its sources read in. -/
theorem vetP_iff_vetL {m : Mode} {ds : Decls} {S : Val} {j : Data}
    (h : ∀ w, vetL m (ds.loaded S).1 (ds.loaded S).2 j = w ↔ VetL m (ds.loaded S).1 (ds.loaded S).2 j w)
    (v : Verdict) : vetP m ds S j = v ↔ VetP m ds S j v := by
  unfold vetP VetP
  by_cases hl : ds.unread S = true
  · rw [if_pos hl, if_pos hl]
    exact eq_comm
  · rw [if_neg hl, if_neg hl]
    exact ⟨fun e => ⟨_, (h _).mp rfl, e.symm⟩, fun ⟨w, hw, e⟩ => by rw [e, (h w).mpr hw]⟩

/-- `vetP` computes `VetP` on every document whose bodies, sources and
schema read no pattern and no format. -/
theorem vetP_iff {m : Mode} {ds : Decls} {S : Val} {j : Data} (hb : ∀ d, d ∈ ds → d.2.CheckableA)
    (hS : S.CheckableA) (v : Verdict) : vetP m ds S j = v ↔ VetP m ds S j v :=
  vetP_iff_vetL (vetL_iff (Decls.loaded_bodies_checkableA hb) (Decls.loaded_checkableA hb hS)) v

/-- Whether the checker can read the document a document's verdict hands
`vet` with the data's paths read as names, computed: what one whose
selection the schema leaves open for the data needs. -/
def Decls.readsPD (ds : Decls) (S : Val) (j : Data) : Bool :=
  ((ds.loaded S).1.preparedD (ds.loaded S).2 j).1.readsDB ((ds.loaded S).1.preparedD (ds.loaded S).2 j).2 j

/-- `vetP` computes `VetP` on every document `Decls.readsPD` reads. -/
theorem vetP_iff_readsD {m : Mode} {ds : Decls} {S : Val} {j : Data} (h : ds.readsPD S j = true)
    (v : Verdict) : vetP m ds S j = v ↔ VetP m ds S j v :=
  vetP_iff_vetL (vetA_iff_readsD h) v

/-! ## The output with paths -/

/-- What a document whose paths are absolute generates, where every
path resolves: the output of the document with its paths read as names
from the schema alone. -/
def OutputA (ds : Decls) (root : Data) (S : Val) (j : Data) : Prop :=
  ds.Resolves S ∧ OutputD (ds.withPathsS S).1 root ((ds.withPathsS S).1.readR (ds.withPathsS S).2) j

/-- What a document whose paths are absolute generates, computed. -/
def outputA (ds : Decls) (S : Val) : Option Data :=
  if ds.resolvesB S then outputD (ds.withPathsS S).1 ((ds.withPathsS S).1.readR (ds.withPathsS S).2)
  else none

/-- `outputA` computes `OutputA` where the reading keeps the alias-cycle
rule and the checker can read its bodies and its normal form. -/
theorem outputA_iff {ds : Decls} {S : Val} {root : Data} (hg : (ds.withPathsS S).1.Guarded)
    (hb : ∀ d, d ∈ (ds.withPathsS S).1 → d.2.CheckableA)
    (h : (normaliseD (ds.withPathsS S).1 ((ds.withPathsS S).1.readR (ds.withPathsS S).2)).CheckableA)
    (j : Data) : outputA ds S = some j ↔ OutputA ds root S j := by
  unfold outputA OutputA
  refine Iff.trans ?_ (and_congr Decls.resolvesB_iff (outputD_iff hg hb h j))
  generalize outputD _ _ = x
  generalize ds.resolvesB S = b
  cases b <;> simp

/-- What a document with paths whose sources are read in generates: the
document prepared before any data (`Decls.preparedS`), the relation
kind declared, its relative paths placed, the sources its moves read
hidden, its links' templates met into their targets and its spreads
read at each member of the schema's own tree, what the document whose
paths are absolute generates. -/
def OutputL (ds : Decls) (root : Data) (S : Val) (j : Data) : Prop :=
  OutputA (ds.preparedS S).1 root (ds.preparedS S).2 j

/-- What a document with paths whose sources are read in generates,
computed. -/
def outputL (ds : Decls) (S : Val) : Option Data :=
  outputA (ds.preparedS S).1 (ds.preparedS S).2

/-- What a document with paths generates: what the document with its
sources read in generates (`Decls.loaded`, `OutputL`), where it holds
no load the reading couldn't make. -/
def OutputP (ds : Decls) (root : Data) (S : Val) (j : Data) : Prop :=
  ds.unread S = false ∧ OutputL (ds.loaded S).1 root (ds.loaded S).2 j

/-- What a document with paths generates, computed. -/
def outputP (ds : Decls) (S : Val) : Option Data :=
  if ds.unread S then none else outputL (ds.loaded S).1 (ds.loaded S).2

/-- `outputL` computes `OutputL` where the reading of the placed
document keeps the alias-cycle rule and the checker can read its bodies
and its normal form. -/
theorem outputL_iff {ds : Decls} {S : Val} {root : Data}
    (hg : ((ds.preparedS S).1.withPathsS (ds.preparedS S).2).1.Guarded)
    (hb : ∀ d, d ∈ ((ds.preparedS S).1.withPathsS (ds.preparedS S).2).1 → d.2.CheckableA)
    (h : (normaliseD ((ds.preparedS S).1.withPathsS (ds.preparedS S).2).1
      (((ds.preparedS S).1.withPathsS (ds.preparedS S).2).1.readR
        ((ds.preparedS S).1.withPathsS (ds.preparedS S).2).2)).CheckableA)
    (j : Data) : outputL ds S = some j ↔ OutputL ds root S j :=
  outputA_iff hg hb h j

/-- `outputP` computes `OutputP` where `outputL` computes `OutputL` on
the document with its sources read in. -/
theorem outputP_iff {ds : Decls} {S : Val} {root : Data} {j : Data}
    (h : outputL (ds.loaded S).1 (ds.loaded S).2 = some j ↔ OutputL (ds.loaded S).1 root (ds.loaded S).2 j) :
    outputP ds S = some j ↔ OutputP ds root S j := by
  unfold outputP OutputP
  by_cases hl : ds.unread S = true
  · rw [if_pos hl]
    exact ⟨fun h' => (nomatch h'), fun ⟨h1, _⟩ => by rw [hl] at h1; exact nomatch h1⟩
  · rw [if_neg hl]
    exact ⟨fun h' => ⟨by simpa using hl, h.mp h'⟩, fun h' => h.mpr h'.2⟩

end Aontu
