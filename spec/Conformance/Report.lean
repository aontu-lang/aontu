import Aontu
import Conformance
import Lean.Util.CollectAxioms

/-!
# What is stated, and what is used

`make spec` runs this file and compares what it prints with the lists that are committed: the rules of
the specification, and for each module of `Conformance/Rows` the rows it proves, each with the rules its
proof uses. A list that no longer says what Lean says is written anew, and the target fails.
-/

open Lean Meta

namespace Aontu.Report

/-- The module that declares `n`. -/
def home (env : Environment) (n : Name) : Name :=
  ((env.getModuleIdxFor? n).map (env.header.moduleNames[·]!)).getD .anonymous

/-- `n` without the namespace of the specification. -/
def short (n : Name) : String := (n.replacePrefix `Aontu .anonymous).toString (escape := false)

/-- Every relation of the specification: an inductive one gives a line for each constructor, and one
that is defined gives a line for itself. -/
def rules : MetaM (Array (Name × Name)) := do
  let env ← getEnv
  let mut out := #[]
  for (n, i) in env.constants.map₁.toList do
    unless (`Aontu).isPrefixOf (home env n) && home env n != `Aontu.Examples do continue
    if n.isInternalDetail || n.components.any (·.toString.startsWith "below") then continue
    let said ← match i with
      | .inductInfo d =>
        if ← forallTelescope d.type fun _ t => return t.isProp then
          pure (if isStructure env n then #[n] else d.ctors.toArray)
        else pure #[]
      | .defnInfo d => if !env.isProjectionFn n && (← forallTelescope d.type fun _ t => return t.isProp)
        then pure #[n] else pure #[]
      | _ => pure #[]
    out := out ++ said.map ((home env n), ·)
  return out.qsort fun a b => a.1.lt b.1 || a.1 == b.1 && a.2.lt b.2

/-- `e` offers a choice, itself or in a definition of this library that it names. -/
partial def choice (env : Environment) (e : Expr) : Bool :=
  e.getUsedConstants.any fun c => c == ``Or || c == ``OnSome ||
    (`Conformance).isPrefixOf (home env c) &&
      match env.find? c with
      | some (.defnInfo d) => !d.type.getUsedConstants.contains c && choice env d.value
      | _ => false

/-- `e` only says of things that they do not hold, itself or as a definition of this library. -/
partial def denies (env : Environment) (e : Expr) : Bool :=
  match e with
  | .forallE _ _ b _ | .lam _ _ b _ | .mdata _ b => b.isConstOf ``False || denies env b
  | _ => match e.getAppFn with
    | .const ``Not _ | .const ``Rejects _ | .const ``Fails _ => true
    | .const ``And _ => e.getAppArgs.all (denies env)
    | .const c _ => (`Conformance).isPrefixOf (home env c) &&
        match env.find? c with
        | some (.defnInfo d) => denies env d.value
        | _ => false
    | _ => false

/-- What of a proof tells which rules hold: all of it, but where it proves an equivalence, which reads
rules backwards, only the direction that applies them, and nothing where that offers a choice, or where
it proves that something does not hold. -/
partial def telling (env : Environment) (type value : Expr) : Option Expr := do
  if type.getForallBody.isConstOf ``False || denies env type.getForallBody then none
  let some (_, said) := type.getForallBody.app2? ``Iff | return value
  if choice env said then none
  else
    let rec dig : Expr → Expr
      | .lam _ _ b _ | .letE _ _ _ b _ | .mdata _ b => dig b
      | e =>
        if e.isAppOfArity ``Iff.intro 4 then e.appArg!
        else if e.isAppOfArity ``Eq.mpr 4 then dig e.appArg!
        else e
    return dig value

/-- The rules a proof uses, followed through this library, but not through its theorems about every
document. -/
partial def used (env : Environment) (rules : NameSet) (e : Expr) :
    StateM (NameSet × NameSet) Unit := do
  for c in e.getUsedConstants do
    if (← get).1.contains c then continue
    modify fun s => (s.1.insert c, s.2)
    if rules.contains c then modify fun s => (s.1, s.2.insert c)
    else if (`Conformance).isPrefixOf (home env c) &&
        home env c ∉ [`Conformance.Induction, `Conformance.Quiet] then
      let some (.thmInfo i) := env.find? c | continue
      if let some v := telling env i.type i.value then used env rules v

/-- The relations whose rules a proof is asked for: the rule families, what is broken, and the
verdicts. The others say how data and terms are taken apart, and turn up in any proof. -/
def told (n : Name) : Bool :=
  n.toString.endsWith "Rule" || n ∈ [``Broken, ``Dead, ``Vet, ``Vet.Permitted]

/-- The type is a claim of `Claim.lean` for every host, with no hypothesis, in words that are the
specification's, its own or Lean's: the gate compares the text of a statement, which a `variable` or a
definition beside it could give another meaning. -/
def plainly (env : Environment) : Expr → Bool
  | .forallE _ (.const ``Host _) b _ =>
    b.getAppFn.constName?.any (· ∈ [``Outputs, ``Fails, ``Rejects, ``Vet]) &&
      b.getUsedConstants.all fun c => !(`Conformance).isPrefixOf (home env c) ||
        home env c ∈ [`Conformance.Claim, `Conformance.Stand]
  | _ => false

/-- The rows a module proves. -/
def rows (module : Name) (rules : NameSet) : MetaM (Array String) := do
  let env ← getEnv
  let mut out := #[]
  for (n, i) in env.constants.map₁.toList do
    let (.thmInfo t, .str _ said) := (i, n) | continue
    unless home env n == module do continue
    let file :: row := said.splitOn ":" | continue
    unless file.endsWith ".tsv" do continue
    unless plainly env t.type do throwError "{n} does not claim plainly what its row says"
    for a in ← collectAxioms n do
      unless a ∈ [``propext, ``Quot.sound, ``Classical.choice] do
        throwError "{n} rests on {a}"
    let (_, _, from_) := (used env rules t.value).run ({}, {})
    let names := (from_.toList.map short).toArray.qsort (· < ·)
    out := out.push s!"{file}\t{":".intercalate row}\t{",".intercalate names.toList}"
  return out.qsort (· < ·)

def lines (head : String) (xs : Array String) : String :=
  "\n".intercalate (head :: xs.toList) ++ "\n"

/-- Write `text` where `path` says anything else, and tell. -/
def settle (path : System.FilePath) (text : String) : IO Bool := do
  if ← path.pathExists then
    if (← IO.FS.readFile path) == text then return true
  IO.FS.writeFile path text
  IO.eprintln s!"spec/{path} was out of date, and is written anew: commit it"
  return false

def report : MetaM Bool := do
  let env ← getEnv
  let all ← rules
  let mut same ← settle "rules.tsv" <| lines
    "# rule, module. Written by `make spec` from the specification; do not edit."
    (all.map fun (m, r) => s!"{short r}\t{m}")
  let names := all.foldl (init := ({} : NameSet)) fun s (_, r) =>
    if told r.getPrefix && (env.find? r).any (·.isCtor) then s.insert r else s
  for m in env.header.moduleNames do
    if (`Conformance.Rows).isPrefixOf m && m != `Conformance.Rows then
      let text := lines "# file, row, rules the proof uses. Written by `make spec`; do not edit."
        (← rows m names)
      same := (← settle s!"Conformance/Rows/{m.getString!}.tsv" text) && same
  return same

end Aontu.Report

def main : IO UInt32 := do
  initSearchPath (← findSysroot)
  let env ← importModules #[{ module := `Conformance }, { module := `Aontu }] {} (loadExts := true)
  let (same, _) ← (Aontu.Report.report.run').toIO
    { fileName := "", fileMap := default, maxHeartbeats := 0 } { env }
  return if same then 0 else 1
