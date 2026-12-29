import Aontu.Meaning
import Lean.Elab.Tactic

/-!
# Induction over the judgement

`Means` is the least judgement closed under the rules, and `Means.least` says so in a form a proof can
use: what every rule keeps holds of every claim. Lean's own induction principle for `Means` has a
case for each rule of each chapter; here they are the one hypothesis `AnyRule`.
-/

namespace Aontu
open Lean Elab Tactic Meta

/-- The claim `c` follows by one rule, of any chapter, from claims in `S`. -/
inductive AnyRule (M : Setting) (S : Claim → Prop) (c : Claim) : Prop
  | conjunction : ConjunctionRule M S c → AnyRule M S c
  | container : ContainerRule M S c → AnyRule M S c
  | preference : PreferenceRule M S c → AnyRule M S c
  | reference : ReferenceRule M S c → AnyRule M S c
  | seal : SealRule M S c → AnyRule M S c
  | mark : MarkRule M S c → AnyRule M S c
  | trial : TrialRule M S c → AnyRule M S c
  | call : CallRule M S c → AnyRule M S c
  | generator : GeneratorRule M S c → AnyRule M S c
  | generation : GenerationRule M S c → AnyRule M S c

/-- One rule derives what `Means` holds of. -/
theorem AnyRule.means {M : Setting} {c} : AnyRule M (Means M) c → Means M c
  | .conjunction r => .conjunction r
  | .container r => .container r
  | .preference r => .preference r
  | .reference r => .reference r
  | .seal r => .seal r
  | .mark r => .mark r
  | .trial r => .trial r
  | .call r => .call r
  | .generator r => .generator r
  | .generation r => .generation r

/-- What `Means` holds of, one rule derives. -/
theorem Means.last {M : Setting} {c} : Means M c → AnyRule M (Means M) c
  | .conjunction r => .conjunction r
  | .container r => .container r
  | .preference r => .preference r
  | .reference r => .reference r
  | .seal r => .seal r
  | .mark r => .mark r
  | .trial r => .trial r
  | .call r => .call r
  | .generator r => .generator r
  | .generation r => .generation r

/-- Close a premise that says of `Means` and of the invariant what two hypotheses say apart. -/
local syntax "premise" : tactic
local macro_rules | `(tactic| premise) => `(tactic| first
  | assumption
  | exact ⟨by assumption, by assumption⟩
  | (intros; exact ⟨by solve_by_elim (config := {maxDepth := 8}),
      by solve_by_elim (config := {maxDepth := 8})⟩))

/-- Apply the constructor whose premises the hypotheses are. -/
local elab "same_rule" : tactic => do
  let g ← getMainGoal
  let t ← g.withContext do whnfR (← g.getType)
  let some n := t.getAppFn.constName? | throwError "no head {t}"
  let some (.inductInfo i) := (← getEnv).find? n | throwError "not inductive"
  let s ← saveState
  for c in i.ctors do
    try
      setGoals (← g.apply (← mkConstWithFreshMVarLevels c))
      evalTactic (← `(tactic| all_goals premise))
      return
    catch _ => s.restore
  throwError "no constructor of {n}"

set_option maxHeartbeats 2000000 in
/-- What every rule keeps, where it holds of the claims the rule reads, holds of every claim. -/
theorem Means.least {M : Setting} {I : Claim → Prop} (h : ∀ c, AnyRule M (Means M) c →
    AnyRule M (fun c => Means M c ∧ I c) c → I c) {c} (m : Means M c) : I c := by
  let S := fun c => Means M c ∧ I c
  apply Means.rec (motive_1 := fun c _ => I c)
    (motive_2 := fun c _ => ConjunctionRule M S c) (motive_3 := fun c _ => ContainerRule M S c)
    (motive_4 := fun c _ => PreferenceRule M S c) (motive_5 := fun c _ => ReferenceRule M S c)
    (motive_6 := fun c _ => SealRule M S c) (motive_7 := fun c _ => MarkRule M S c)
    (motive_8 := fun c _ => TrialRule M S c) (motive_9 := fun c _ => CallRule M S c)
    (motive_10 := fun c _ => GeneratorRule M S c) (motive_11 := fun c _ => GenerationRule M S c)
    (motive_12 := fun a b c _ => Alt.Lifts M S a b c) (motive_13 := fun a b c _ => Comes M S a b c)
    (motive_14 := fun a b c d _ => Counts M S a b c d)
    (motive_15 := fun a b c d e f _ => Args M S a b c d e f)
    (motive_16 := fun a b c d _ => Shares M S a b c d) (motive_17 := fun a b c _ => Only M S a b c)
    (motive_18 := fun a b c _ => Hands M S a b c) (motive_19 := fun a b _ => Ready M S a b)
    (motive_20 := fun a b _ => Viable M S a b) (motive_21 := fun a b _ => Pending M S a b)
    (motive_22 := fun a b c d e _ => Lists M S a b c d e)
    (motive_23 := fun a b c d _ => Fills M S a b c d) (motive_24 := fun a b c d _ => Fault M S a b c d)
    (motive_25 := fun a b c _ => Chosen M S a b c) (motive_26 := fun a b c d _ => Part.Lifts M S a b c d)
    (motive_27 := fun a b c _ => Ranges M S a b c)
    (motive_28 := fun a b c d e f _ => Makes M S a b c d e f) (t := m)
  all_goals (intros; first
    | (rename_i q r; first
      | exact h _ (.conjunction q) (.conjunction r)
      | exact h _ (.container q) (.container r)
      | exact h _ (.preference q) (.preference r)
      | exact h _ (.reference q) (.reference r)
      | exact h _ (.seal q) (.seal r)
      | exact h _ (.mark q) (.mark r)
      | exact h _ (.trial q) (.trial r)
      | exact h _ (.call q) (.call r)
      | exact h _ (.generator q) (.generator r)
      | exact h _ (.generation q) (.generation r))
    | ((try dsimp only at *); same_rule)
    | skip)
  all_goals try dsimp only at *
  · rename_i a b c d e f g h i j k
    exact .split a b ⟨c, i⟩ d e f ⟨g, j⟩ ⟨h, k⟩
  · rename_i a b c d e f g h i j k l m
    exact .choice a ⟨b, j⟩ c k e f g ⟨h, l⟩ ⟨i, m⟩
  · rename_i a b c d e f g h i j k l m n
    exact .differ a j c d ⟨e, k⟩ ⟨f, l⟩ (fun p q => ⟨g p q, m p q⟩) (fun p q => ⟨h p q, n p q⟩) i
  · rename_i a b c d e f g h i j k
    exact .mixed a h c d ⟨e, i⟩ ⟨f, j⟩ (fun p q => ⟨g p q, k p q⟩)
  · rename_i a b c d e f g h i j k l m n o p
    exact .choice ⟨a, l⟩ b c d e f ⟨g, m⟩ ⟨h, n⟩ ⟨i, o⟩ ⟨j, p⟩ k
  · rename_i a b c d e f g h
    exact .part f b c ⟨d, g⟩ ⟨e, h⟩

end Aontu
