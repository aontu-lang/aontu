import Oracle.Subsume
import Oracle.SubsumeRowCases

/-! The oracle's cases: the rows of `test/spec/subsume.tsv` whose documents
the definition reads (`Oracle/SubsumeRowCases.lean`), each with the
answers its profile's contract allows, so that a golden the contract
refuses fails. -/

open Aontu
open Case

/-- Data a term may admit, built along its structure, for a term that
generates nothing: a map's from its required members' first samples,
each member then varied or left out, a list's from its elements', an
arm's, a side's, and the pool's own that the term admits. The checker
tries each before it tells a pair apart, so one that is no instance
tells nothing. -/
partial def rowSamples (ds : Decls) (pool : List Data) (v : Val) : List Data :=
  let own := pool.filter fun j => checkR ds v j
  match v with
  | .map fs _ _ =>
    let base := fs.filterMap fun f =>
      if f.2.1 then none else (rowSamples ds pool f.2.2).head?.map fun j => (f.1, j)
    (.map base :: fs.flatMap fun f =>
      let rest := base.filter (·.1 != f.1)
      .map rest :: (rowSamples ds pool f.2.2).map fun j => .map (rest ++ [(f.1, j)])) ++ own
  | .list items _ _ => .list (items.filterMap fun i => (rowSamples ds pool i).head?) :: own
  | .or arms => arms.flatMap fun a => rowSamples ds pool a.2
  | .pref _ x | .ride _ x _ | .link x _ => rowSamples ds pool x
  | .meet a b => rowSamples ds pool a ++ rowSamples ds pool b ++ own
  | _ => own

/-- The instances a row's pair is tried on: the specific side's generated
document, and that document with each of its own and the general side's
top keys left out or holding each instance the profiles try; and, since
a specific side that writes a kind generates no document, the data its
reading may admit (`rowSamples`), the first of them with each of the
general side's top keys holding each instance too. -/
def rowInstances (g s : Decls × Val) : List Data :=
  let keys (v : Val) : List String := match v with
    | .map fs _ _ => fs.map (·.1)
    | _ => []
  let pool := profileInstances ++ subInstances
  let sampled := rowSamples s.1 pool (s.1.readR s.2)
  let widened := match sampled.head? with
    | some (.map fs) => (keys g.2).flatMap fun k =>
        pool.map fun j => .map (fs.filter (·.1 != k) ++ [(k, j)])
    | _ => []
  (match genD s.1 (s.1.readR s.2) with
  | some (.map fs) =>
    let ks := (keys s.2 ++ keys g.2).eraseDups
    .map fs :: ks.flatMap fun k =>
      let rest := fs.filter (·.1 != k)
      .map rest :: pool.map fun j => .map (rest ++ [(k, j)])
  | some d => [d]
  | none => []) ++ sampled ++ widened

/-- Whether the order on documents reads a document whole: it writes no
path, and its reading leaves no call, no `key(n)` and no link, which the
reading with paths (`vetP`) reads and `Decls.readR` doesn't. -/
def rowPlain (c : Decls × Val) : Bool :=
  c.2.paths.isEmpty && c.1.all (fun d => d.2.paths.isEmpty) &&
    !(c.1.readR c.2).holds fun
      | .call _ _ | .keyUp _ | .link _ _ => true
      | _ => false

/-- Whether the checker reads a document, so that an instance it refuses
is one the document refuses. -/
def rowReads (c : Decls × Val) : Bool :=
  c.1.guardedB && c.1.bodiesCheckableB && c.2.checkableAB

/-- An instance the specific document admits and the general one refuses
puts the pair outside the order, where the checker reads both:
`not_leD_of_witness`, its side conditions decided. -/
theorem row_witness_exact {g s : Decls × Val} {j : Data} (hg : rowReads g = true)
    (hs : rowReads s = true) (hj : j.wf = true)
    (h1 : checkR s.1 (s.1.readR s.2) j = true) (h2 : checkR g.1 (g.1.readR g.2) j = false) :
    ¬ LeD g.1 g.2 s.1 s.2 := by
  simp only [rowReads, Bool.and_eq_true] at hg hs
  obtain ⟨⟨hgg, hgb⟩, hgv⟩ := hg
  obtain ⟨⟨hsg, hsb⟩, hsv⟩ := hs
  exact not_leD_of_witness (Decls.guardedB_iff.1 hgg) (Decls.bodiesCheckableB_iff.1 hgb)
    (readR_checkableA (Decls.bodiesCheckableB_iff.1 hgb) ((Val.checkableAB_iff _).1 hgv))
    (Decls.guardedB_iff.1 hsg) (Decls.bodiesCheckableB_iff.1 hsb)
    (readR_checkableA (Decls.bodiesCheckableB_iff.1 hsb) ((Val.checkableAB_iff _).1 hsv))
    ((Data.wf_iff _).1 hj) h1 h2

/-- What a row's contract allows, the general first: `subsumes` where
the order holds and the profile's walk fails nowhere, `does_not_subsume`
where an instance tells the two apart or a position refutes what the
profile asks, and no row otherwise. A side with declarations is
compared through its names (`leCoD`), so only the `values` profile can
hold there; an instance refutes every profile, where the checker reads
both sides (`row_witness_exact`). A row either of whose documents is
ill-formed as `vetP` reads it, or isn't one the order reads whole
(`rowPlain`), has no answer. -/
def rowAnswer (pr : Profile) (g s : Decls × Val) : Option String :=
  if [g, s].any fun c => !rowPlain c || vetP {} c.1 c.2 (.map []) == .error then none else
  let refutes := rowReads g && rowReads s && (rowInstances g s).any fun j =>
    j.wf && checkR s.1 (s.1.readR s.2) j && !(checkR g.1 (g.1.readR g.2) j)
  let (holds, fails) :=
    if g.1.isEmpty && s.1.isEmpty then
      let gv := Decls.readR [] g.2
      let sv := Decls.readR [] s.2
      let ns := normalise sv
      let ng := normalise gv
      let le := (leDecF .empty 64 sv gv).isSome
      let dHolds := le && defaultsAt ns ng && defaultsBelow ns ng
      let dFails := refutes || (segPaths ns).any (defaultsRefutesAt sv gv)
      match pr with
      | .values => (le, refutes)
      | .defaults => (dHolds, dFails)
      | .gen => (dHolds && marksAt ns ng && marksBelow ns ng,
          dFails || (markPaths ns).any (marksRefuteAt sv gv))
    else
      ((match pr with | .values => true | _ => false) && (leCoD 64 g.1 g.2 s.1 s.2).isSome, refutes)
  if holds && fails then some "both"
  else if holds then some "[\"subsumes\",\"undecided\"]"
  else if fails then some "[\"does_not_subsume\",\"undecided\"]"
  else none

/-- A document's text: its declarations, one to a line, and its term, a
map's braces dropped after a declaration, since neither CLI reads a
braced map there; none where the printer spells no text for one of them. -/
def rowSrc (c : Decls × Val) : Option String := do
  let lines ← c.1.mapM fun d => d.2.cell.map ("%" ++ d.1 ++ " = " ++ ·)
  let tsrc ← c.2.cell
  let body := match c.2, lines with
    | .map _ _ _, _ :: _ => (tsrc.drop 1).dropRight 1
    | _, _ => tsrc
  pure ("\\n".intercalate (lines ++ [body]))

/-- The rows: each `subsume.tsv` row the definition decides and the
printer spells, under its own name with `def-` in front, its documents
as the definition read them. -/
def subsumeRowRows : IO Unit := do
  for (name, pr, g, s) in SubsumeRowCases.cases do
    if let (some want, some gsrc, some ssrc) := (rowAnswer pr g s, rowSrc g, rowSrc s) then
      if want == "both" then throw (IO.userError s!"a row both holds and fails: {name}")
      let pname := match pr with | .values => "values" | .defaults => "defaults" | .gen => "gen"
      IO.println ("def-" ++ name ++ "\tsubsumption\t" ++ gsrc ++ "\t" ++ ssrc
        ++ "\t{\"verdict\":" ++ want ++ ",\"opts\":{\"profile\":\"" ++ pname ++ "\"}}")
