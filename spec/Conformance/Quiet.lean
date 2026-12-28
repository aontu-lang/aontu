import Conformance.Induction
import Aontu.Vet

/-!
# Documents that send nothing

`Output` and `Vet` read a document once all that its links and moves send has been sent. A document
that writes no `relate`, `move`, `acyclic`, `inverse` or `match` sends nothing, declares no relation
and leaves no result open: `linked_iff`, `graphHolds` and `decides_iff`. Most rows are of this kind.

The proof is one induction over the rules: whatever a quiet term reads as is quiet. A row that writes
one of the five functions needs its links worked out by hand.
-/

namespace Aontu

/-- The functions that send, declare a graph, or leave a choice of result. -/
def Fn.loud : List Fn := [.relate, .move, .acyclic, .inverse, .match_]

/-- `A` allows every function whose calls a rule can write of itself, and not `match`. -/
class Soft (A : Fn → Prop) : Prop where
  made : ∀ f, f ∉ Fn.loud → A f
  match_ : ¬ A .match_

instance : Soft (· ∉ Fn.loud) := ⟨fun _ h => h, by simp [Fn.loud]⟩

/-- Every call written in the term is of a function that `A` allows. -/
inductive Val.Quiet (A : Fn → Prop) : Val → Prop
  | lit {d} : Quiet A (.lit d)
  | kind {k} : Quiet A (.kind k)
  | any : Quiet A .any
  | nil : Quiet A .nil
  | map {fs sp} : (∀ x, x ∈ fs → Quiet A x.2.2) → (∀ t, sp = some t → Quiet A t) → Quiet A (.map fs sp)
  | list {xs sp whole} : (∀ x, x ∈ xs → Quiet A x) → (∀ t, sp = some t → Quiet A t) →
      Quiet A (.list xs sp whole)
  | or {as} : (∀ a, a ∈ as → Quiet A a.2) → Quiet A (.or as)
  | pref {n v} : Quiet A v → Quiet A (.pref n v)
  | meet {a b} : Quiet A a → Quiet A b → Quiet A (.meet a b)
  | name {n} : Quiet A (.name n)
  | var {n} : Quiet A (.var n)
  | path {p} : Quiet A (.path p)
  | load {t} : Quiet A (.load t)
  | call {f as} : A f → (∀ a, a ∈ as → Quiet A a) → Quiet A (.call f as)

/-- So is every call in what a part was read from. -/
inductive Part.Quiet (A : Fn → Prop) : Part → Prop
  | term {f r g v} : v.Quiet A → (∀ ps, ps ∈ g → ∀ p, p ∈ ps → Quiet A p) → Quiet A (.term f r g v)
  | map {fs sp} : (∀ x, x ∈ fs → Quiet A x.2.2) → (∀ t, sp = some t → Quiet A t) → Quiet A (.map fs sp)
  | list {xs sp whole} : (∀ x, x ∈ xs → Quiet A x) → (∀ t, sp = some t → Quiet A t) →
      Quiet A (.list xs sp whole)
  | super {p} : Quiet A p → Quiet A (.super p)
  | clear {c p} : Quiet A p → Quiet A (.clear c p)
  | within {ps} : (∀ p, p ∈ ps → Quiet A p) → Quiet A (.within ps)
  | held : Quiet A .held
  | absent : Quiet A .absent

def Quiets (A : Fn → Prop) (ps : List Part) : Prop := ∀ p, p ∈ ps → p.Quiet A
def Alt.Quiet (A : Fn → Prop) (w : Alt) : Prop := Quiets A w.parts ∧ ∀ d, d ∈ w.defaults → d.2.Quiet A
def QuietAlts (A : Fn → Prop) (ws : List Alt) : Prop := ∀ w, w ∈ ws → w.Quiet A
def Env.Quiet (A : Fn → Prop) (E : Env) : Prop := ∀ F, F ∈ E → F.alt.Quiet A

/-- So are the calls of each file, and of what is sent. -/
structure Setting.Quiet (A : Fn → Prop) (M : Setting) : Prop where
  body : ∀ f F, M.doc.files f = some F → F.body.Quiet A
  decls : ∀ f F, M.doc.files f = some F → ∀ n v, (n, v) ∈ F.decls → v.Quiet A
  sent : ∀ s, s ∈ M.sent → s.2.Quiet A

variable {M : Setting} {E : Env} {A : Fn → Prop} [Soft A]

-- Which theorems need `Soft` is not worth a section each.
set_option linter.unusedSectionVars false

attribute [local grind] Quiets Alt.Quiet QuietAlts Env.Quiet
attribute [local grind =] Alt.meets Alt.meet
attribute [local grind] Part.Quiet Val.Quiet
@[local grind =] theorem mem_nil {α} {a : α} : a ∈ ([] : List α) ↔ False := by simp

theorem quiet_declared {w : Alt} (h : w.Quiet A) (k) : ∀ x, x ∈ w.declared k → x.2.Quiet A := by
  intro x hx
  simp only [Alt.declared, List.mem_flatMap] at hx
  obtain ⟨p, hp, hx⟩ := hx
  have q := h.1 p hp
  cases q <;> simp [Part.declared] at hx
  · grind
  · obtain ⟨i, a, h, rfl⟩ := hx
    grind [List.mem_zipIdx]

theorem quiet_templates {w : Alt} (h : w.Quiet A) : Quiets A w.templates := by
  intro x hx
  simp only [Alt.templates, List.mem_filterMap] at hx
  obtain ⟨p, hp, hx⟩ := hx
  have q := h.1 p hp
  cases q <;> simp [Part.template] at hx <;> grind

theorem quiet_sealAt {p : Part} (h : p.Quiet A) {k q} (e : p.sealAt k = some q) : q.Quiet A := by
  cases h <;> simp [Part.sealAt] at e
  subst e
  have : ({ parts := _ } : Alt).Quiet A := ⟨‹_›, by simp⟩
  refine .within ?_
  split
  · intro p hp; simp at hp; have := quiet_declared this k; grind
  · exact fun p hp => quiet_templates this p hp

theorem quiet_written (m : M.Quiet A) {w : Alt} (h : w.Quiet A) (k) : Quiets A (M.written E w k) := by
  intro x hx
  simp only [Setting.written, List.mem_append, List.mem_map, List.mem_filter] at hx
  rcases hx with ⟨y, hy, rfl⟩ | ⟨y, ⟨hy, _⟩, rfl⟩
  · exact quiet_declared h k y hy
  · exact m.sent y hy

theorem quiet_standing (m : M.Quiet A) {w : Alt} (h : w.Quiet A) (k) : Quiets A (M.standing E w k) := by
  intro x hx
  simp only [Setting.standing, List.mem_append, List.mem_map, List.mem_filterMap] at hx
  rcases hx with (hx | ⟨t, ht, rfl⟩) | ⟨p, hp, hx⟩
  · exact quiet_written m h k x hx
  · exact .clear (quiet_templates h t ht)
  · exact quiet_sealAt (h.1 p hp) hx

theorem quiet_settled {w : Alt} (h : w.Quiet A) : w.settled.Quiet A := by
  have add : ∀ ps, Quiets A ps → Quiets A (if ps.any (·.isBare .close) then ps ++ [.within ps] else ps) := by
    intro ps q p hp
    split at hp
    · rcases List.mem_append.1 hp with hp | hp
      · exact q p hp
      · rw [List.mem_singleton.1 hp]; exact .within q
    · exact q p hp
  refine ⟨add _ fun p hp => ?_, h.2⟩
  split at hp
  · exact h.1 p (List.mem_filter.1 hp).1
  · exact h.1 p hp

theorem quiet_inside {c} {p : Part} (h : p.Quiet A) : (p.inside c).Quiet A := by
  cases h <;> simp only [Part.inside]
  · exact .term ‹_› ‹_›
  · refine .map (by grind) ?_
    intro t ht; simp at ht; obtain ⟨a, h, rfl⟩ := ht; cases c <;> simp [Clear.spread] <;> grind
  · refine .list (by grind) ?_
    intro t ht; simp at ht; obtain ⟨a, h, rfl⟩ := ht; cases c <;> simp [Clear.spread] <;> grind
  all_goals grind

theorem quiet_opened {p : Part} (h : p.Quiet A) : p.opened.Quiet A := by
  have i := @quiet_inside
  cases h
  case term h h' => exact i (c := .seals) (.term h h')
  case map h h' => exact i (c := .seals) (.map h h')
  case list h h' => exact i (c := .seals) (.list h h')
  case «super» h => exact i (c := .seals) (.super h)
  case clear h => exact i (c := .seals) (.clear h)
  case held => exact i (c := .seals) .held
  case absent => exact i (c := .seals) .absent
  case within ps h =>
    refine .within fun p hp => ?_
    simp only [List.mem_cons, List.mem_map, List.mem_filter] at hp
    rcases hp with rfl | ⟨q, ⟨hq, _⟩, rfl⟩
    · exact .held
    · exact i (c := .seals) (h q hq)

theorem quiet_cleared {c} {w : Alt} (h : w.Quiet A) : (w.cleared c).Quiet A := by
  have i := @quiet_inside
  have o := @quiet_opened
  have s := quiet_settled h
  cases c <;> simp only [Alt.cleared, Alt.opened] <;> grind

theorem quiet_meet {u v : Alt} (h : u.Quiet A) (k : v.Quiet A) : (u.meet v).Quiet A := by
  grind
theorem quiet_lits {f r g} {d : Data} (h : ∀ ps, ps ∈ g → Quiets A ps) : (Part.term f r g (.lit d)).Quiet A :=
  .term .lit h

attribute [local grind ←] quiet_settled quiet_inside quiet_opened quiet_cleared quiet_meet
attribute [local grind →] quiet_declared quiet_templates
grind_pattern quiet_written => M.Quiet A, M.written E w k
grind_pattern quiet_standing => M.Quiet A, M.standing E w k
attribute [local grind =] Alt.of Alt.unit Alt.lift Alt.mark Alt.copied

theorem quiet_term {f r g v} : Quiets A [.term f r g v] ↔ v.Quiet A ∧ ∀ ps, ps ∈ g → Quiets A ps := by
  constructor
  · intro h; cases h _ (.head _) with | term a b => exact ⟨a, b⟩
  · rintro ⟨a, b⟩ p hp; rw [List.mem_singleton.1 hp]; exact .term a b

theorem quiet_one {p} : QuietAlts A [Alt.of p] ↔ p.Quiet A := by
  simp [QuietAlts, Alt.Quiet, Quiets, Alt.of]

theorem quiet_ranked {n p u} (h : p.Quiet A) (k : u.Quiet A) : (Alt.ranked n p u).Quiet A := by
  refine ⟨k.1, fun d hd => ?_⟩
  simp only [Alt.ranked] at hd
  split at hd
  · exact k.2 d hd
  · rw [List.mem_singleton.1 hd]; exact h
  · obtain ⟨e, he, rfl⟩ := List.mem_map.1 hd; exact k.2 e he

theorem quiet_sealed {w : Alt} (h : w.Quiet A) : w.sealed.Quiet A := by
  have s := (quiet_settled h).1
  refine ⟨fun p hp => ?_, h.2⟩
  simp only [Alt.sealed, List.mem_append, List.mem_singleton] at hp
  rcases hp with hp | rfl
  · exact s p (List.mem_filter.1 hp).1
  · exact .within fun q hq => s q (List.mem_filter.1 hq).1


/-- What a claim answers is quiet where what it asks of is. -/
def Claim.Quiet (A : Fn → Prop) : Claim → Prop
  | .alts E ps ws => E.Quiet A → Quiets A ps → QuietAlts A ws
  | .finds E w _ (.stands ws) => E.Quiet A → w.Quiet A → QuietAlts A ws
  | .members E p ms => E.Quiet A → p.Quiet A → ∀ m, m ∈ ms → Quiets A m.2
  | _ => True


theorem quiet_domain {d : Data} {v} (h : d.Domain v) : v.Quiet A := by
  cases d with
  | list xs =>
    cases xs with
    | nil => rw [Data.Domain.eq_def] at h; subst h; exact .any
    | cons d ds => rw [Data.Domain] at h; exact quiet_domain h
  | _ => simp only [Data.Domain] at h; subst h; constructor

theorem quiet_lift {S w p q} (h : Part.Lifts M S E w p q) (k : p.Quiet A) : q.Quiet A := by
  cases h
  case scalar f r g d v h =>
    refine .term ?_ (by cases k; assumption)
    cases d <;> simp only [Data.Parent] at h <;> subst h <;> constructor
  case bound f r g h a as d v c h m =>
    exact .term (quiet_domain h) (by cases k; assumption)
  case unbound f r g h a as x v c h m =>
    refine .term ?_ (by cases k; assumption)
    simp only [List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at h
    rcases h with ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩ <;> constructor
  case check f r g h as v c =>
    refine .term ?_ (by cases k; assumption)
    cases h <;> simp only [Fn.Constrains] at c <;> first | exact c.elim | (subst c; constructor) |
      (rw [c.2]; constructor)
  case map fs sp =>
    cases k with | map a b =>
    refine .map ?_ ?_
    · grind
    · intro t ht; obtain ⟨u, hu, rfl⟩ := Option.map_eq_some_iff.1 ht; exact .super (b u hu)
  case list xs sp whole =>
    cases k with | list a b =>
    refine .list ?_ ?_
    · grind
    · intro t ht; obtain ⟨u, hu, rfl⟩ := Option.map_eq_some_iff.1 ht; exact .super (b u hu)
  all_goals grind

theorem quiet_lifts {S w v} (h : Alt.Lifts M S E w v) (k : w.Quiet A) : v.Quiet A := by
  cases h with | parts len h =>
  refine ⟨fun q hq => ?_, by simp⟩
  obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.1 hq
  exact quiet_lift (h i _ _ (List.getElem?_eq_getElem (len ▸ hi)) (List.getElem?_eq_getElem hi))
    (k.1 _ (List.getElem_mem _))

theorem quiet_preferred {p : Part} (h : p.Quiet A) : p.preferred.Quiet A := by
  induction h with
  | term a b => exact .term (.call (Soft.made _ (by simp [Fn.loud])) (by simpa using a)) b
  | clear _ h => exact .clear h
  | _ => simp only [Part.preferred]; constructor <;> assumption

theorem quiet_prefers {u v} (h : Alt.Prefers u v) (k : u.Quiet A) : v.Quiet A := by
  cases h with
  | scalar a b => exact ⟨k.1, fun d hd => by rw [List.mem_singleton.1 hd]; exact k.1 _ b.1⟩
  | weaker _ => exact ⟨k.1, fun d hd => by obtain ⟨e, he, rfl⟩ := List.mem_map.1 hd; exact k.2 e he⟩
  | inside _ _ =>
    refine ⟨fun p hp => ?_, k.2⟩
    obtain ⟨q, hq, rfl⟩ := List.mem_map.1 hp
    have := @quiet_preferred
    cases k.1 q hq <;> simp only [Part.prefers]
    · exact .term ‹_› ‹_›
    · exact .map (by grind) ‹_›
    · exact .list (by grind) ‹_›
    all_goals constructor <;> assumption

theorem quiet_binds (m : M.Quiet A) {f r n p} (h : Binds M.doc f r n p) : p.Quiet A := by
  cases h with
  | own a b => exact .term (m.decls _ _ a _ _ b) (by simp)
  | taken _ _ _ a _ b => exact .term (m.decls _ _ a _ _ b) (by simp)

theorem quiet_hole : Val.hole.Quiet A :=
  .call (Soft.made _ (by simp [Fn.loud])) (by intro a h; rw [List.mem_singleton.1 h]; exact .lit)

/-- Every body of a template is quiet once it is given quiet nodes. -/
def Templates.Quiet (A : Fn → Prop) (ts : Templates) : Prop := ∀ t, t ∈ ts → ∀ ps, Quiets A ps → Quiets A (t.2 ps)

theorem quiet_table (m : M.Quiet A) {p ts} (h : Table M.doc p ts) (k : p.Quiet A) :
    Templates.Quiet A ts := by
  induction h with
  | one a b =>
    cases k with | term k g =>
    cases k with | map k _ =>
    cases k _ b with | list k _ =>
    intro t ht ps hps x hx
    rw [List.mem_singleton.1 ht] at hx
    obtain ⟨y, hy, rfl⟩ := List.mem_map.1 hx
    exact .term (k y hy) (by grind)
  | list len h ih =>
    cases k with | term k g =>
    cases k with | list k _ =>
    intro t ht
    obtain ⟨ts, hts, ht⟩ := List.mem_flatten.1 ht
    obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.1 hts
    exact ih i _ _ (List.getElem?_eq_getElem (len ▸ hi)) (List.getElem?_eq_getElem hi)
      (.term (k _ (List.getElem_mem _)) g) t ht
  | call _ ih =>
    cases k with | term k g =>
    cases k with | call _ k => exact ih (.term (k _ (.tail _ (.head _))) g)
  | name b _ ih => exact ih (quiet_binds m b)


theorem quiet_of_term {f r g v} (h : (Part.term f r g v).Quiet A) : v.Quiet A ∧ ∀ ps, ps ∈ g → Quiets A ps := by
  cases h with | term a b => exact ⟨a, b⟩

theorem quiet_arg {f as a} (h : (Val.call f as).Quiet A) (k : a ∈ as) : a.Quiet A := by
  cases h with | call _ h => exact h a k

theorem quiet_loud {f as} (h : (Val.call f as).Quiet A) : A f := by
  cases h with | call h _ => exact h

theorem quiet_data {f r d} : (Part.term f r [] (.lit d)).Quiet A := .term .lit (by simp)

theorem quiet_hands {S E ps qs} (h : Hands M S E ps qs) (k : Quiets A ps) : Quiets A qs := by
  cases h with
  | value _ _ _ => intro p hp; rw [List.mem_singleton.1 hp]; exact quiet_data
  | _ => exact k

/-- One hypothesis of the induction, used. -/
abbrev Known (A : Fn → Prop) (M : Setting) (c : Claim) : Prop := Means M c ∧ c.Quiet A

theorem quiet_env {E : Env} {w k} (h : E.Quiet A) (hw : w.Quiet A) : Env.Quiet A (⟨w, k⟩ :: E) := by
  intro F hF
  rcases List.mem_cons.1 hF with rfl | hF
  · exact hw
  · exact h F hF

theorem quiet_makes {E c flat n e qs} (h : Makes M (Known A M) E c flat n e qs) (hE : E.Quiet A)
    (hc : c.Quiet A) (he : e.Quiet A) : Quiets A qs := by
  cases h with
  | spared _ _ => simp [Quiets]
  | item _ _ _ => intro p hp; rw [List.mem_singleton.1 hp]; exact he
  | splice _ a _ v =>
    have fr : Env.Quiet A (Frame.item c n :: E) := by
      refine quiet_env hE ⟨fun p hp => ?_, by simp⟩
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hp
      rcases hp with rfl | rfl
      · exact .list (by simp) (by simp)
      · exact hc
    have := (a.2 fr (by simpa [Quiets] using he) _ (.head _)).1 _ (by rw [v]; exact .head _)
    cases this with | list h _ => exact h

theorem quiet_lists {E c flat es qs} (h : Lists M (Known A M) E c flat es qs) (hE : E.Quiet A)
    (hc : c.Quiet A) (he : Quiets A es) : Quiets A qs := by
  cases h with | mk len h =>
  intro p hp
  obtain ⟨qs, hqs, hp⟩ := List.mem_flatten.1 hp
  obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.1 hqs
  exact quiet_makes (h i _ _ (List.getElem?_eq_getElem (len ▸ hi)) (List.getElem?_eq_getElem hi)) hE hc
    (he _ (List.getElem_mem _)) p hp

theorem quiet_map {f : Alt → Alt} {ws} (h : QuietAlts A ws) (k : ∀ w, w.Quiet A → (f w).Quiet A) :
    QuietAlts A (ws.map f) := by
  intro w hw; obtain ⟨u, hu, rfl⟩ := List.mem_map.1 hw; exact k u (h u hu)

theorem quiet_copies {ws : List Alt} {uss : List (List Alt)} (h : ∀ (i : Nat) v us, ws[i]? = some v → uss[i]? = some us →
    v.Quiet A → QuietAlts A us) (k : QuietAlts A ws) :
    QuietAlts A (List.zipWith (fun v us => us.map v.settled.copied) ws uss).flatten := by
  intro w hw
  obtain ⟨vs, hvs, hw⟩ := List.mem_flatten.1 hw
  obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.1 hvs
  simp only [List.getElem_zipWith, List.mem_map] at hw
  simp only [List.length_zipWith, Nat.lt_min] at hi
  obtain ⟨u, hu, rfl⟩ := hw
  have hv := k _ (List.getElem_mem hi.1)
  have := h i _ _ (List.getElem?_eq_getElem hi.1) (List.getElem?_eq_getElem hi.2) hv u hu
  exact quiet_cleared ⟨fun p hp => this.1 p (by simpa [Alt.meet] using hp), fun d hd => by
    simp only [Alt.meet, List.mem_append] at hd
    exact hd.elim ((quiet_settled hv).2 d) (this.2 d)⟩

theorem quiet_nearest {E q E' w ks} (h : Env.Nearest E q E' w ks) (hE : E.Quiet A) :
    E'.Quiet A ∧ w.Quiet A := by
  induction h with
  | here => exact ⟨fun F hF => hE F (.tail _ hF), hE _ (.head _)⟩
  | out _ _ ih => exact ih fun F hF => hE F (.tail _ hF)

theorem quiet_means (m : M.Quiet A) {c} (h : Means M c) : c.Quiet A := by
  refine Means.least (fun c q r => ?_) h
  clear q h
  cases r with
  | trial r => cases r <;> trivial
  | generation r => cases r <;> trivial
  | conjunction r =>
    cases r <;> try trivial
    all_goals (first | (simp only [Claim.Quiet] at *; intro hE hp
                        grind [quiet_term, quiet_one, quiet_ranked, quiet_sealed]) | skip)
    case clear a =>
      intro hE hp
      have q := hp _ (.head _)
      cases q with | clear q =>
      exact quiet_map (a.2 hE (by simpa [Quiets] using q)) fun _ => quiet_cleared
    case or f r g arms uss len h =>
      intro hE hp w hw
      have ⟨hv, hg⟩ := quiet_term.1 hp
      cases hv with | or hv =>
      obtain ⟨us, hus, hw⟩ := List.mem_flatten.1 hw
      obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.1 hus
      simp only [List.length_zipWith, Nat.lt_min] at hi
      simp only [List.getElem_zipWith, List.mem_map, List.mem_filter] at hw
      obtain ⟨u, ⟨hu, _⟩, rfl⟩ := hw
      have ha := hv _ (List.getElem_mem hi.1)
      refine quiet_ranked (.term ha hg) ((h i _ _ _ (List.getElem?_eq_getElem hi.1)
        (List.getElem?_eq_getElem hi.2)).2 hE ?_ u hu)
      intro p hp; rw [List.mem_singleton.1 hp]; exact .clear (.term ha hg)
  | container r =>
    cases r <;> try trivial
    all_goals (first | (simp only [Claim.Quiet] at *; intro hE hp
                        grind [quiet_term, quiet_one, quiet_ranked, quiet_sealed]) | skip)
    case map f r g fs sp =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      cases hv with | map a b =>
      refine quiet_one.2 (.map (by simp only [List.mem_map]; rintro _ ⟨x, hx, rfl⟩; exact .term (a x hx) hg) ?_)
      intro t ht; obtain ⟨u, hu, rfl⟩ := Option.map_eq_some_iff.1 ht; exact .term (b u hu) hg
    case list f r g xs sp whole keep vss _ _ =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      cases hv with | list a b =>
      refine quiet_one.2 (.list ?_ ?_)
      · intro x hx
        obtain ⟨⟨y, i⟩, hy, rfl⟩ := List.mem_map.1 hx
        exact .term (a y (List.fst_mem_of_mem_zipIdx (List.mem_filter.1 hy).1)) hg
      · intro t ht; obtain ⟨u, hu, rfl⟩ := Option.map_eq_some_iff.1 ht; exact .term (b u hu) hg
  | preference r =>
    cases r <;> try trivial
    all_goals (first | (simp only [Claim.Quiet] at *; intro hE hp
                        grind [quiet_term, quiet_one, quiet_ranked, quiet_sealed]) | skip)
    case pref f r g n x us vs a b =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      cases hv with | pref hv =>
      have q : (Part.term f r g x).Quiet A := .term hv hg
      intro w hw
      rcases List.mem_append.1 hw with hw | hw
      · obtain ⟨u, hu, rfl⟩ := List.mem_map.1 hw
        exact quiet_ranked q (a.2 hE (by simpa [Quiets] using .clear q) u (List.mem_filter.1 hu).1)
      · obtain ⟨u, hu, rfl⟩ := List.mem_map.1 hw
        exact b.2 hE (by simpa [Quiets] using .super (.clear q)) u hu
    case parent p us vs a len h =>
      intro hE hp w hw
      have hp : p.Quiet A := by cases hp _ (.head _); assumption
      obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.1 hw
      refine quiet_lifts (h i _ _ (List.getElem?_eq_getElem (len ▸ hi)) (List.getElem?_eq_getElem hi)) ?_
      exact a.2 hE (by simpa [Quiets] using hp) _ (List.mem_filter.1 (List.getElem_mem _)).1
    case lone f r g x u v p vs a _ _ pr b =>
      intro hE hp w hw
      have ⟨hv, hg⟩ := quiet_term.1 hp
      have q : (Part.term f r g x).Quiet A := .term (quiet_arg hv (.head _)) hg
      rcases List.mem_cons.1 hw with rfl | hw
      · exact quiet_prefers pr (a.2 hE (by simpa [Quiets] using q) _ (.head _))
      · obtain ⟨u, hu, rfl⟩ := List.mem_map.1 hw
        exact b.2 hE (by simpa [Quiets] using .super q) u hu
    case each f r g x us vs a _ mt =>
      intro hE hp w hw
      have ⟨hv, hg⟩ := quiet_term.1 hp
      obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.1 hw
      refine quiet_prefers (mt.2 i _ _ (List.getElem?_eq_getElem (mt.1 ▸ hi)) (List.getElem?_eq_getElem hi)) ?_
      exact a.2 hE (quiet_term.2 ⟨quiet_arg hv (.head _), hg⟩) _ (List.getElem_mem _)
  | reference r =>
    cases r <;> try trivial
    all_goals (first | (simp only [Claim.Quiet] at *; intro hE hp
                        grind [quiet_term, quiet_one, quiet_ranked, quiet_sealed]) | skip)
    case name n bs ws d _ a =>
      intro hE _
      exact quiet_map (a.2 hE fun p hp => quiet_binds m ((d.2 p).1 hp)) fun _ => quiet_cleared
    case path q E' w ks ws uss _ near fd len h =>
      intro hE _
      have near := quiet_nearest near hE
      exact quiet_copies (fun i v us a b hv => (h i v us a b).2 hE (quiet_settled hv).1)
        (fd.2 near.1 near.2)
    case load f r g t h F ws _ a b =>
      intro hE _
      exact b.2 hE (by simpa [Quiets] using .term (m.body _ _ a) (by simp))
    case step E w k ks ws v r _ _ a hv _ b =>
      cases r <;> try trivial
      intro hE hw
      have fr : Env.Quiet A (⟨w, k⟩ :: E) := quiet_env hE hw
      exact b.2 fr (quiet_settled (a.2 fr (quiet_standing m hw k) v hv))
    all_goals
      rename_i h
      intro hE hp
      have hp := hp _ (.head _)
      simp only [List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at h
      rcases h with ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩ <;>
        first | exact quiet_one.2 hp | exact quiet_one.2 .absent | (intro w hw; cases hw)
  | «seal» r =>
    cases r <;> try trivial
    all_goals (first | (simp only [Claim.Quiet] at *; intro hE hp
                        grind [quiet_term, quiet_one, quiet_ranked, quiet_sealed]) | skip)
    case open_ f r g v ws a =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      exact quiet_map (a.2 hE (quiet_term.2 ⟨quiet_arg hv (.head _), hg⟩)) fun w h => quiet_cleared (c := .seals) h
  | mark r =>
    cases r <;> try trivial
    all_goals (first | (simp only [Claim.Quiet] at *; intro hE hp
                        grind [quiet_term, quiet_one, quiet_ranked, quiet_sealed]) | skip)
    case type f r g v w a =>
      intro hE hp u hu
      have ⟨hv, hg⟩ := quiet_term.1 hp
      rw [List.mem_singleton.1 hu]
      exact a.2 hE (quiet_term.2 ⟨quiet_arg hv (.head _), hg⟩) w (.head _)
  | call r =>
    cases r <;> try trivial
    all_goals (first | (simp only [Claim.Quiet] at *; intro hE hp
                        grind [quiet_term, quiet_one, quiet_ranked, quiet_sealed]) | skip)
    case component a b c d =>
      intro hE hp
      exact d.2 hE (quiet_term.2 ⟨.call (Soft.made _ (by simp [Fn.loud])) (by simpa using .lit), (quiet_term.1 hp).2⟩)
  | generator r =>
    cases r <;> try trivial
    all_goals (first | (simp only [Claim.Quiet] at *; intro hE hp
                        grind [quiet_term, quiet_one, quiet_ranked, quiet_sealed]) | skip)
    case members p w ms o a _ _ _ _ h =>
      intro hE hp x hx
      cases a with | mk a hw _ =>
      have hw := quiet_settled (a.2 hE (by simpa [Quiets] using hp) _ hw)
      exact quiet_hands (h x.1 x.2 hx) (quiet_standing m hw _)
    case match_ =>
      intro hE hp
      exact (Soft.match_ (quiet_loud (quiet_term.1 hp).1)).elim
    case filter f r g d c w ms p keep a b _ h =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      have k := b.2 hE (.term (quiet_arg hv (.head _)) hg)
      have q : ∀ x, x ∈ ms → (Part.term f r (x.2 :: g) .hole).Quiet A := fun x hx =>
        .term quiet_hole fun ps hps => by
          rcases List.mem_cons.1 hps with rfl | hps
          · exact k x hx
          · exact hg ps hps
      refine quiet_one.2 ?_
      rcases h with ⟨_, rfl⟩ | ⟨_, rfl⟩
      · refine .map (fun x hx => ?_) (by simp)
        obtain ⟨y, hy, rfl⟩ := List.mem_map.1 hx; exact q y (List.mem_filter.1 hy).1
      · refine .list (fun x hx => ?_) (by simp)
        obtain ⟨y, hy, rfl⟩ := List.mem_map.1 hx; exact q y (List.mem_filter.1 hy).1
    case each f r g d t ms qs a h =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      have ms := a.2 hE (.term (quiet_arg hv (.head _)) hg)
      refine quiet_one.2 (.list (quiet_lists h hE (hp _ (.head _)) fun x hx => ?_) (by simp))
      obtain ⟨y, hy, rfl⟩ := List.mem_map.1 hx
      exact .term (quiet_arg hv (.tail _ (.head _))) fun ps hps => by
        rcases List.mem_cons.1 hps with rfl | hps
        · exact ms y hy
        · exact hg ps hps
    case pack f r g d t k w ws _ h a =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      refine a.2 hE (quiet_term.2 ⟨.call (Soft.made _ (by simp [Fn.loud])) fun x hx => ?_, hg⟩)
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hx
      rcases hx with rfl | rfl | rfl
      · exact quiet_arg hv (.head _)
      · exact quiet_arg hv (.tail _ (.head _))
      · rcases h with ⟨_, rfl⟩ | ⟨_, rfl⟩
        · exact .call (Soft.made _ (by simp [Fn.loud])) (by simpa using .lit)
        · exact quiet_hole
    case packKey f r g d t k ms ss a len _ =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      have ms := a.2 hE (.term (quiet_arg hv (.head _)) hg)
      refine quiet_one.2 (.map (fun x hx => ?_) (by simp))
      obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.1 hx
      simp only [List.length_zipWith, Nat.lt_min] at hi
      simp only [List.getElem_zipWith]
      exact .term (quiet_arg hv (.tail _ (.head _))) fun ps hps => by
        rcases List.mem_cons.1 hps with rfl | hps
        · exact ms _ (List.getElem_mem _)
        · exact hg ps hps
    case apply f r g v t qs ws _ h a =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      have qs := quiet_hands h (quiet_term.2 ⟨quiet_arg hv (.head _), hg⟩)
      refine a.2 hE (quiet_term.2 ⟨quiet_arg hv (.tail _ (.head _)), fun ps hps => ?_⟩)
      rcases List.mem_cons.1 hps with rfl | hps
      · exact qs
      · exact hg ps hps
    case emit f r g d t ts ms qs ess a tb len fl h =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      have ms := a.2 hE (.term (quiet_arg hv (.head _)) hg)
      have tq := quiet_table m tb (.term (quiet_arg hv (.tail _ (.head _))) hg)
      refine quiet_one.2 (.list (quiet_lists h hE (hp _ (.head _)) fun x hx => ?_) (by simp))
      obtain ⟨es, hes, hx⟩ := List.mem_flatten.1 hx
      obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.1 hes
      have := fl i _ _ (List.getElem?_eq_getElem (len ▸ hi)) (List.getElem?_eq_getElem hi)
      generalize ess[i] = es at this hx
      cases this with | mk _ _ =>
      exact tq _ (by simp) _ (ms _ (List.getElem_mem _)) x hx
    case at_ f r g d k w x s vs uss a _ _ _ fd len h =>
      intro hE hp
      have ⟨hv, hg⟩ := quiet_term.1 hp
      cases a with | mk a hw _ =>
      have hw := quiet_settled (a.2 hE (quiet_term.2 ⟨quiet_arg hv (.head _), hg⟩) _ hw)
      exact quiet_copies (fun i v us a b hv => (h i v us a b).2 hE (quiet_settled hv).1)
        (fd.2 hE hw)

/-! ## What a quiet document sends and leaves open -/

theorem quiet_root (m : M.Quiet A) : Quiets A M.root := by
  intro p hp
  simp only [Setting.root, List.mem_append, List.mem_map, List.mem_filter, Option.mem_toList] at hp
  rcases hp with (⟨F, hF, rfl⟩ | ⟨d, _, rfl⟩) | ⟨s, ⟨hs, _⟩, rfl⟩
  · exact .term (m.body _ _ hF) (by simp)
  · exact quiet_data
  · exact m.sent s hs

theorem quiet_starts (m : M.Quiet A) {E ps} (h : M.Starts E ps) : E.Quiet A ∧ Quiets A ps := by
  cases h with
  | root => exact ⟨by simp [Env.Quiet], quiet_root m⟩
  | body _ a b _ c d =>
    have hw := quiet_settled (quiet_means m c (by simp [Env.Quiet]) (quiet_root m) _ d)
    exact ⟨quiet_env (by simp [Env.Quiet]) hw, by
      intro p hp; rw [List.mem_singleton.1 hp]; exact .term (m.decls _ _ a _ _ b) (by simp)⟩

theorem quiet_joined {cs : List Alt} (h : QuietAlts A cs) : (Alt.join cs).Quiet A := by
  induction cs with
  | nil => exact ⟨by simp [Quiets, Alt.join, Alt.unit], by simp [Alt.join, Alt.unit]⟩
  | cons c cs ih =>
    exact quiet_meet (h c (.head _)) (ih fun w hw => h w (.tail _ hw))

theorem quiet_chosen (m : M.Quiet A) {E ps bs l} (hE : E.Quiet A) (hp : Quiets A ps)
    (h : Chosen M (Means M) E ps bs) (s : Settlement bs l) : l.Quiet A := by
  cases h with | strongest a b _ =>
  obtain ⟨cs, sub, _, _, rfl⟩ := s
  exact quiet_joined fun c hc => quiet_means m a hE hp c (b.2.1 c (sub c hc))

theorem quiet_takes (m : M.Quiet A) {E ps w} (h : M.Takes E ps w) :
    E.Quiet A ∧ Quiets A ps ∧ w.Quiet A := by
  have settle {E ps w} (hE : E.Quiet A) (hp : Quiets A ps) (h : M.Settles E ps w) : w.Quiet A := by
    obtain ⟨_, _, bs, k, c, s, rfl⟩ := h
    exact quiet_settled (quiet_chosen m hE hp c s)
  induction h with
  | start a b => have ⟨hE, hp⟩ := quiet_starts m a; exact ⟨hE, hp, settle hE hp b⟩
  | member _ _ b ih =>
    obtain ⟨hE, _, hw⟩ := ih
    exact ⟨quiet_env hE hw, quiet_standing m hw _,
      settle (quiet_env hE hw) (quiet_standing m hw _) b⟩

theorem quiet_moves {v p} (h : Val.Moves v p) : ¬ v.Quiet (· ∉ Fn.loud) := by
  induction h with
  | path => intro q; exact absurd (by simp [Fn.loud]) (quiet_loud q)
  | meet h _ ih =>
    intro q; cases q with | meet a b =>
    simp only [List.mem_cons, List.not_mem_nil, or_false] at h
    rcases h with rfl | rfl
    · exact ih a
    · exact ih b
  | arg h _ ih =>
    intro q
    exact ih (quiet_arg q (h.elim (·.2) List.mem_of_mem_head?))

/-- No link is taken, -/
theorem no_link (m : M.Quiet (· ∉ Fn.loud)) {E ts q} : ¬ M.Link E ts q := by
  rintro ⟨ps, w, f, r, g, as, _, _, _, t, h, _⟩
  exact absurd (by simp [Fn.loud]) (quiet_loud (quiet_of_term ((quiet_takes m t).2.2.1 _ h)).1)

/-- nothing is sent, -/
theorem no_sends (m : M.Quiet (· ∉ Fn.loud)) {s} : ¬ M.Sends s := by
  rintro (⟨h, _⟩ | ⟨t, h, mv, _⟩)
  · exact no_link m h
  · have ⟨_, hp, hw⟩ := quiet_takes m t
    rcases h with h | ⟨n, h⟩
    · exact quiet_moves mv (quiet_of_term (hp _ h)).1
    · exact quiet_moves mv (quiet_of_term (hw.2 _ h)).1

/-- and no relation is declared. -/
theorem no_declares (m : M.Quiet (· ∉ Fn.loud)) {k x} : ¬ M.Declares k x := by
  rintro (⟨t, h⟩ | ⟨t, h, _⟩) <;>
    exact absurd (by simp [Fn.loud]) (quiet_loud (quiet_of_term ((quiet_takes m t).2.2.1 _ h)).1)

/-- So such a document is read as it stands, -/
theorem linked_iff (m : M.Quiet (· ∉ Fn.loud)) {M'} : Linked M M' ↔ M' = M := by
  constructor
  · rintro (_ | ⟨h, _⟩)
    · rfl
    · exact (no_sends m h).elim
  · rintro rfl; exact .done fun _ h => (no_sends m h).elim

/-- its graph is as declared, -/
theorem graphHolds (m : M.Quiet (· ∉ Fn.loud)) : M.GraphHolds :=
  ⟨fun _ h => (no_declares m h).elim, fun _ _ h => (no_declares m h).elim⟩

/-- and no `match` of it waits. -/
theorem decides_iff (m : M.Quiet A) {M'} : M.Decides M' ↔ M' = M := by
  have writes : ∀ {E ps}, M.Writes E ps → E.Quiet A ∧ Quiets A ps := by
    intro E ps h
    induction h with
    | start a => exact quiet_starts m a
    | member _ a b _ ih =>
      have hw := quiet_settled (quiet_means m a ih.1 ih.2 _ b)
      exact ⟨quiet_env ih.1 hw, quiet_standing m hw _⟩
  constructor
  · intro h
    cases h with
    | none => rfl
    | take a b c d =>
      have ⟨hE, hp⟩ := writes a
      exact (Soft.match_ (quiet_loud (quiet_of_term ((quiet_means m b hE hp _ c).1 _ d)).1)).elim
  · rintro rfl; exact .none

end Aontu
