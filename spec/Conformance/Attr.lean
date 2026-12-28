import Lean.Meta.Tactic.Simp.RegisterCommand

/-- The equivalences the search rewrites by: the rules read backwards, and the facts about data. A
module cannot use a simp set it declares, so the set stands alone here. -/
register_simp_attr aontu
