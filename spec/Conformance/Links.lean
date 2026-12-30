import Conformance.Lists
import Conformance.Paths
import Conformance.Bounds

/-!
# Links and declared relations

What is enough for a document with links to output a value, or to output none. `Goes` goes over every
place the document could take and says what holds there, from which come all the links and declarations
it can have. `Reach` finds by its keys one place that the document does take. Both speak of places whose
terms read one way: a document with a choice in it is not for this module, nor is one that moves.
-/

namespace Aontu

variable {M : Setting} {E : Env}

/-! ## The terms -/

section
variable {f : String} {r : Place} {g : List (List Part)} {ws : List Alt}

/-- Such a call reads as itself. -/
theorem alts_graph {h as} (c : h ∈ [Fn.relate, .acyclic, .inverse]) :
    Means M (.alts E [.term f r g (.call h as)] ws) ↔ ws = [.of (.term f r g (.call h as))] := by
  constructor
  · intro m
    simp only [List.mem_cons, List.not_mem_nil, or_false] at c
    rcases c with rfl | rfl | rfl <;> cases together m <;> rename_i q <;> (try cases q)
    all_goals first
      | rfl
      | (simp_all [Fn.OnValues, Fn.isCited, Fn.isComponent, Fn.Needs]; done)
  · rintro rfl
    simp only [List.mem_cons, List.not_mem_nil, or_false] at c
    rcases c with rfl | rfl | rfl <;> exact .conjunction (.plain (by simp [Part.Plain, Fn.checks]))

@[aontu] theorem alts_relate {as} : Means M (.alts E [.term f r g (.call .relate as)] ws) ↔
    ws = [.of (.term f r g (.call .relate as))] := alts_graph (by simp)
@[aontu] theorem alts_acyclic {as} : Means M (.alts E [.term f r g (.call .acyclic as)] ws) ↔
    ws = [.of (.term f r g (.call .acyclic as))] := alts_graph (by simp)
@[aontu] theorem alts_inverse {as} : Means M (.alts E [.term f r g (.call .inverse as)] ws) ↔
    ws = [.of (.term f r g (.call .inverse as))] := alts_graph (by simp)

/-- No atom is written by such a call. -/
theorem no_atom {h ds a} (c : h ∈ [Fn.relate, .acyclic, .inverse]) : ¬ Atom.Written h ds a := by
  intro w
  simp only [List.mem_cons, List.not_mem_nil, or_false] at c
  rcases c with rfl | rfl | rfl <;> cases w <;> simp_all

theorem unwritten {h as a} (c : h ∈ [Fn.relate, .acyclic, .inverse])
    (m : Means M (.settles E (.term f r g (.call h as)) a)) : False := by
  cases m.last with
  | call q => cases q with | check _ w => exact no_atom c w
  | _ q => cases q

@[aontu] theorem tries_relate {as j b} : Means M (.tries b E (.term f r g (.call .relate as)) j) ↔
    (b = true ↔ j.Links) := by
  have c : Fn.relate ∈ [Fn.relate, .acyclic, .inverse] := by simp
  constructor
  · intro m
    cases m.last with
    | mark q => cases q with
      | relate h => exact h
      | graph h => simp at h
    | conjunction q => cases q <;> exact (unwritten c ‹_›).elim
    | container q => cases q <;> contradiction
    | call q => cases q; exact (no_atom c ‹_›).elim
    | _ q => cases q <;> simp_all
  · exact fun h => .mark (.relate h)

theorem tries_graph {h as j b} (c : h ∈ [Fn.acyclic, .inverse]) :
    Means M (.tries b E (.term f r g (.call h as)) j) ↔ b = true := by
  have k : h ∈ [Fn.relate, .acyclic, .inverse] := List.mem_cons_of_mem _ c
  constructor
  · intro m
    cases m.last with
    | mark q => cases q <;> first | rfl | simp at c
    | conjunction q => cases q <;> exact (unwritten k ‹_›).elim
    | container q => cases q <;> contradiction
    | call q => cases q; exact (no_atom k ‹_›).elim
    | _ q => cases q <;> simp_all
  · rintro rfl
    exact .mark (.graph (by simpa using c))

@[aontu] theorem tries_acyclic {as j b} : Means M (.tries b E (.term f r g (.call .acyclic as)) j) ↔
    b = true := tries_graph (by simp)
@[aontu] theorem tries_inverse {as j b} : Means M (.tries b E (.term f r g (.call .inverse as)) j) ↔
    b = true := tries_graph (by simp)

end

@[aontu] theorem links_addr {a} : (Data.addr a).Links := .addr
@[aontu] theorem links_num {a} : ¬ (Data.num a).Links := nofun
@[aontu] theorem links_str {a} : ¬ (Data.str a).Links := nofun
@[aontu] theorem links_bool {a} : ¬ (Data.bool a).Links := nofun
@[aontu] theorem links_null : ¬ Data.null.Links := nofun
@[aontu] theorem links_list {xs} : (Data.list xs).Links ↔ OnAll xs Data.Links :=
  ⟨fun | .list h => h, .list⟩
@[aontu] theorem links_map {fs} : (Data.map fs).Links ↔ OnAll fs fun x => x.2.Links :=
  ⟨fun | .map h => fun _ m => h _ _ m, fun h => .map fun _ _ m => h _ m⟩

@[aontu] theorem is_addr {H a j} : (Atom.is (.addr a)).Holds H j ↔ ∃ b, j = .addr b ∧ a.Opens b := .rfl
attribute [aontu] Addr.Opens

@[aontu] theorem leads_iff {a : Addr} {p q : Place} : a.Leads p q ↔ (a.up = 0 ∧ q = a.steps) ∨
    ((a.up ≠ 0 ∧ a.up ≤ p.length) ∧ q = p.take (p.length - a.up) ++ a.steps) := by
  constructor
  · rintro (h | ⟨n, b, c, rfl, e, rfl⟩)
    · exact .inl h
    · exact .inr ⟨⟨n, by simp [e]⟩, by simp [e]⟩
  · rintro (h | ⟨⟨n, l⟩, rfl⟩)
    · exact .inl h
    · exact .inr ⟨n, _, p.drop (p.length - a.up), (List.take_append_drop _ _).symm,
        by simp; omega, rfl⟩

attribute [aontu] exists_or

/-! ## Every place there could be -/

/-- `P` holds of `w` at `E`, and of each alternative a place below could settle on. -/
inductive Under (M : Setting) (P : Env → Alt → Prop) : Env → Alt → Prop
  | mk {E w} : P E w → (∀ k, w.Declares k → ∀ u, M.Settles (⟨w, k⟩ :: E) (M.standing E w k) u →
      Under M P (⟨w, k⟩ :: E) u) → Under M P E w

/-- `P` holds of each alternative that the terms at `E` could settle on, and of those below. -/
def Goes (M : Setting) (P : Env → Alt → Prop) (E : Env) (ps : List Part) : Prop :=
  ∀ w, M.Settles E ps w → Under M P E w

/-- `P` holds of the one alternative there is, if there is any. -/
@[aontu] def Sole (P : Alt → Prop) : List Alt → Prop
  | [] => True
  | [w] => P w
  | _ => False

/-- `Under`, in the words the search reads. -/
@[aontu] def Beneath (M : Setting) (P : Env → Alt → Prop) (E : Env) (w : Alt) : Prop :=
  P E w ∧ OnAll w.keys fun k => When (w.Declares k) (Goes M P (⟨w, k⟩ :: E) (M.standing E w k))

theorem Beneath.under {P w} (h : Beneath M P E w) : Under M P E w :=
  .mk h.1 fun k d u s => h.2 k (mem_keys d) d u s

theorem goes_by {P ps} (h : ∀ ws, When (Means M (.alts E ps ws))
    (Sole (fun w => Beneath M P E w.settled) ws)) : Goes M P E ps := by
  rintro _ ⟨met, dead, bs, k, ⟨a, s, out⟩, ⟨cs, sub, apart, all, rfl⟩, rfl⟩
  clear out met dead; rename_i ws
  obtain ⟨b, hb⟩ := List.exists_mem_of_ne_nil _ s.1
  have b' := s.2.1 b hb
  have this := h _ a
  match ws, this, b', s with
  | [], _, b', _ => cases b'
  | [w], this, _, s =>
    have eq : ∀ b, b ∈ bs → b = w := fun b hb => List.mem_singleton.1 (s.2.1 b hb)
    have : Alt.join cs = w := by
      match cs, sub, apart, all with
      | [], _, _, all => obtain ⟨c, hc, _⟩ := all b hb; cases hc
      | [c], sub, _, _ => simp [eq c (sub c (.head _)), Alt.join, Alt.meet, Alt.unit]
      | c :: d :: _, sub, apart, _ =>
        simp [eq c (sub c (by simp)), eq d (sub d (by simp))] at apart
    rw [this]; exact Beneath.under ‹_›
  | _ :: _ :: _, this, _, _ => exact this.elim

theorem Under.beneath {P w E' u} (h : Under M P E w) (b : M.Below E w E' u) : P E' u := by
  suffices Under M P E' u by cases this; assumption
  induction b with
  | here => exact h
  | member _ d s ih => cases ih with | mk _ k => exact k _ d _ s

section
variable {v : Val}

theorem starts_doc (d : M.doc = doc [] v) {E ps} (h : M.Starts E ps) : E = [] ∧ ps = M.root := by
  cases h with
  | root => exact ⟨rfl, rfl⟩
  | body _ a b => rw [d] at a; cases a; cases b

theorem Goes.takes {P} (d : M.doc = doc [] v) (h : Goes M P [] M.root) {E ps w}
    (t : M.Takes E ps w) : P E w := by
  suffices Under M P E w by cases this; assumption
  induction t with
  | start a s => obtain ⟨rfl, rfl⟩ := starts_doc d a; exact h _ s
  | member _ k s ih => cases ih with | mk _ m => exact m _ k _ s

/-- What a link is: where it is, the templates it sends, and where it leads. -/
abbrev Tie := Place × List Part × Place

/-- The part is a `relate` whose templates are `ts`. -/
@[aontu] def Part.Relates : Part → List Part → Prop
  | .term f r g (.call .relate as), ts => ts = as.map (.term f r g)
  | _, _ => False

/-- The part, at the field `k`, declares only what is in `A`, which lists the relations declared
`acyclic()`, or in `B`, which lists those with an `inverse`. -/
@[aontu] def Part.Says (A : List String) (B : List (String × String)) (k : String) : Part → Prop
  | .term _ _ _ (.call .acyclic []) => k ∈ A
  | .term _ _ _ (.call .inverse [.lit (.str n)]) => (k, n) ∈ B
  | .term _ _ _ (.call .inverse [_]) => False
  | _ => True

/-- The place has only links that are in `L`. -/
@[aontu] def Bound (M : Setting) (L : List Tie) (E : Env) (w : Alt) : Prop :=
  OnAll w.parts fun p => ∀ ts, When (p.Relates ts) (Beneath M (fun _ u => ∀ a,
    When (u.HasLit (.addr a)) (∀ q, When (a.Leads (Env.place E) q) ((Env.place E, ts, q) ∈ L))) E w)

/-- So it has, and it declares only what is in `A` and `B`. -/
@[aontu] def Listed (M : Setting) (L : List Tie) (A : List String) (B : List (String × String))
    (E : Env) (w : Alt) : Prop :=
  Bound M L E w ∧ OnAll w.parts fun p => p.Says A B ((Env.place E).getLastD "")

variable {L : List Tie} {A : List String} {B : List (String × String)}

theorem Goes.bound (h : Goes M (Listed M L A B) E ps) : Goes M (Bound M L) E ps := fun w s => by
  have := h w s
  clear h s
  induction this with
  | mk p _ ih => exact .mk p.1 ih

theorem place_cons {w k} : (Env.place (⟨w, k⟩ :: E)) = Env.place E ++ [k] := by
  simp [Env.place]

theorem link_listed (d : M.doc = doc [] v) (h : Goes M (Bound M L) [] M.root) {E ts q}
    (l : M.Link E ts q) : (Env.place E, ts, q) ∈ L := by
  obtain ⟨ps, w, f, r, g, as, E', u, a, t, hp, rfl, b, ad, le⟩ := l
  exact ((h.takes d t _ hp) _ rfl).under.beneath b a ad.1 q le

theorem says_inverse {f r g v k} (h : Part.Says A B k (.term f r g (.call .inverse [v]))) :
    ∃ n, v = .lit (.str n) ∧ (k, n) ∈ B := by
  cases v with
  | lit d => cases d <;> simp_all [Part.Says]
  | _ => simp [Part.Says] at h

theorem declares_listed (d : M.doc = doc [] v) (h : Goes M (Listed M L A B) [] M.root) {k x}
    (l : M.Declares k x) : (x = none ∧ k ∈ A) ∨ ∃ n, x = some (.value (.str n)) ∧ (k, n) ∈ B := by
  cases l with
  | acyclic t hp =>
    have := (h.takes d t).2 _ hp
    rw [place_cons] at this
    exact .inl ⟨rfl, by simpa [Part.Says] using this⟩
  | inverse t hp c =>
    have := (h.takes d t).2 _ hp
    rw [place_cons] at this
    obtain ⟨n, rfl, m⟩ := says_inverse this
    exact .inr ⟨n, by rw [(comes_scalar (d := .str n) trivial .str).1 c], by simpa using m⟩

/-! ## A place there is -/

/-- `P` holds of the alternative that stands at the place `q` below, each place on the way reading one
way, with what a recursion needs. -/
@[aontu] def Reach (M : Setting) (P : Env → Alt → Prop) : Place → Env → List Part → Prop
  | [], E, ps => ¬ Unmet M E ps ∧ ∃ ws, Also (Means M (.alts E ps ws))
      (∃ w, ws = [w] ∧ P E w.settled)
  | k :: q, E, ps => ¬ Unmet M E ps ∧ ∃ ws, Also (Means M (.alts E ps ws))
      (∃ w, ws = [w] ∧ Also (w.settled.Declares k)
        (Reach M P q (⟨w.settled, k⟩ :: E) (M.standing E w.settled k)))

/-- So it does at `q` below the alternative `w`. -/
@[aontu] def From (M : Setting) (P : Env → Alt → Prop) (E : Env) (w : Alt) : Place → Prop
  | [] => P E w
  | k :: q => Also (w.Declares k) (Reach M P q (⟨w, k⟩ :: E) (M.standing E w k))

/-- Its members stand. -/
def Firm (M : Setting) (E : Env) (w : Alt) : Prop :=
  ∀ k, w.Declares k → Stands M (⟨w, k⟩ :: E) (M.standing E w k)

theorem settles_one {ps w} (s : Stands M E ps) (met : ¬ Unmet M E ps)
    (a : Means M (.alts E ps [w])) : M.Settles E ps w.settled ∧ Firm M E w.settled := by
  cases s with | mk _ all alive _ =>
  have firm : Firm M E w.settled := fun k d => all _ a w (.head _) k d
  obtain ⟨u, hu, al⟩ := alive _ a
  cases List.mem_singleton.1 hu
  refine ⟨⟨met, fun d => ?_, [w], w, chosen a (.head _) (by simp), settlement_one.2 rfl, rfl⟩, firm⟩
  cases d with
  | empty n _ => obtain ⟨j, wf, h⟩ := al.some; exact h (n j wf)
  | member d _ b => exact (firm _ d).whole b
  | template t _ b =>
    rcases al.template with h | ⟨k, h⟩
    · exact t h
    · exact h (b k)

theorem below_trans {w E' u E'' x} (a : M.Below E w E' u) (b : M.Below E' u E'' x) :
    M.Below E w E'' x := by
  induction b with
  | here => exact a
  | member _ d s ih => exact .member ih d s

theorem reach {P q E ps} (s : Stands M E ps) (h : Reach M P q E ps) : ∃ w E' u,
    M.Settles E ps w ∧ M.Below E w E' u ∧ Env.place E' = Env.place E ++ q ∧ P E' u ∧ Firm M E' u := by
  induction q generalizing E ps with
  | nil =>
    obtain ⟨met, _, a, w, rfl, p⟩ := h
    have := settles_one s met a
    exact ⟨_, _, _, this.1, .here, by simp, p, this.2⟩
  | cons k q ih =>
    obtain ⟨met, _, a, w, rfl, dk, h⟩ := h
    obtain ⟨st, firm⟩ := settles_one s met a
    obtain ⟨_, _, _, s', b, e, p, f⟩ := ih (firm k dk) h
    exact ⟨_, _, _, st, below_trans (.member .here dk s') b, by rw [e, place_cons]; simp, p, f⟩

theorem from_below {P q w} (s : Firm M E w) (h : From M P E w q) : ∃ E' u,
    M.Below E w E' u ∧ Env.place E' = Env.place E ++ q ∧ P E' u := by
  cases q with
  | nil => exact ⟨_, _, .here, by simp, h⟩
  | cons k q =>
    obtain ⟨_, _, _, s', b, e, p, _⟩ := reach (s k h.1) h.2
    exact ⟨_, _, below_trans (.member .here h.1 s') b, by rw [e, place_cons]; simp, p⟩

theorem takes_below {ps w E' u} (t : M.Takes E ps w) (b : M.Below E w E' u) :
    ∃ ps', M.Takes E' ps' u := by
  induction b with
  | here => exact ⟨_, t⟩
  | member _ d s ih => obtain ⟨_, t⟩ := ih; exact ⟨_, .member t d s⟩

theorem takes_reach {P q} (s : Stands M [] M.root) (h : Reach M P q [] M.root) :
    ∃ E ps w, M.Takes E ps w ∧ Env.place E = q ∧ P E w ∧ Firm M E w := by
  obtain ⟨_, E, w, st, b, e, p, f⟩ := reach s h
  obtain ⟨_, t⟩ := takes_below (.start .root st) b
  exact ⟨E, _, w, t, by simpa [Env.place] using e, p, f⟩

/-- The address `a` stands `i` below, and a `relate` whose templates are `ts` stands here. -/
@[aontu] def Bears (M : Setting) (ts : List Part) (i : Place) (a : Addr) (E : Env) (w : Alt) : Prop :=
  (OnSome w.parts fun p => p.Relates ts) ∧
    From M (fun _ u => u.HasLit (.addr a) ∧
      OnAll u.parts fun p => ∀ d, When (p.IsLit d) ((Atom.is d).Holds M.host (.addr a))) E w i

/-- A link of the document: at `p`, with the address `a` at `i` below. -/
@[aontu] def Tied (M : Setting) (p : Place) (ts : List Part) (i : Place) (a : Addr) : Prop :=
  Reach M (Bears M ts i a) p [] M.root

theorem link_at {p ts i a q} (s : Stands M [] M.root) (_ : M.doc = doc [] v) (h : Tied M p ts i a) (le : a.Leads p q) :
    ∃ E, M.Link E ts q ∧ Env.place E = p := by
  obtain ⟨E, _, w, t, rfl, ⟨⟨x, hx, rel⟩, fr⟩, f⟩ := takes_reach s h
  obtain ⟨E', u, b, _, lit, all⟩ := from_below f fr
  unfold Part.Relates at rel
  split at rel
  · refine ⟨E, ⟨_, w, _, _, _, _, E', u, a, t, hx, rel, b, ⟨lit, fun d hd => ?_⟩, le⟩, rfl⟩
    obtain ⟨p, hp, k⟩ := hasLit_iff.1 hd
    exact all p hp d k
  · exact rel.elim

theorem edge_at {k p ts i a q} (s : Stands M [] M.root) (d : M.doc = doc [] v) (h : Tied M (p ++ [k]) ts i a)
    (le : a.Leads (p ++ [k]) q) : M.Edge k p q := by
  obtain ⟨E, l, e⟩ := link_at s d h le
  match E, e with
  | [], e => simp [Env.place] at e
  | ⟨w, k'⟩ :: E, e =>
    rw [place_cons] at e
    obtain ⟨rfl, hk⟩ := List.append_inj' e rfl
    cases hk
    exact ⟨w, E, ts, l, rfl⟩

/-! ## What is sent -/

/-- The functions but `match` and `move`. -/
@[aontu] def Tame (f : Fn) : Prop := f ≠ .match_ ∧ f ≠ .move

instance : DecidablePred Tame := fun f => inferInstanceAs (Decidable (f ≠ .match_ ∧ f ≠ .move))

instance : Soft Tame := ⟨fun f h => by constructor <;> rintro rfl <;> simp [Fn.loud] at h, by simp [Tame]⟩

theorem tame_moves {v p} (h : Val.Moves v p) : ¬ v.Quiet Tame := by
  induction h with
  | path => intro q; exact (quiet_loud q).2 rfl
  | meet h _ ih =>
    intro q; cases q with | meet a b =>
    simp only [List.mem_cons, List.not_mem_nil, or_false] at h
    rcases h with rfl | rfl
    · exact ih a
    · exact ih b
  | arg h _ ih =>
    intro q
    exact ih (quiet_arg q (h.elim (·.2) List.mem_of_mem_head?))

/-- What the links of `L` send. -/
@[aontu] def parcels (L : List Tie) : List (Place × Part) :=
  L.flatMap fun l => l.2.1.map fun t => (l.2.2, .clear .template t)

theorem sends_listed (d : M.doc = doc [] v) (m : M.Quiet Tame)
    (h : Goes M (Bound M L) [] M.root) {s} (k : M.Sends s) : s ∈ parcels L := by
  cases k with
  | link l t => exact List.mem_flatMap.2 ⟨_, link_listed d h l, List.mem_map.2 ⟨_, t, rfl⟩⟩
  | move t k mv =>
    have ⟨_, hp, hw⟩ := quiet_takes m t
    rcases k with k | ⟨n, k⟩
    · exact (tame_moves mv (quiet_of_term (hp _ k)).1).elim
    · exact (tame_moves mv (quiet_of_term (hw.2 _ k)).1).elim

theorem linked_all (d : M.doc = doc [] v) (m : M.Quiet Tame)
    (h : Goes M (Bound M L) [] M.root) (all : OnAll (parcels L) fun s => s ∈ M.sent) {M'} :
    Linked M M' ↔ M' = M := by
  constructor
  · rintro (_ | ⟨h', n, _⟩)
    · rfl
    · exact (n (all _ (sends_listed d m h h'))).elim
  · rintro rfl; exact .done fun s k => all s (sends_listed d m h k)

/-- Of a document whose links send one part, that part is sent. -/
theorem linked_one {s} (d : M.doc = doc [] v) (m : M.Quiet Tame)
    (h : Goes M (Bound M L) [] M.root) (all : OnAll (parcels L) fun x => x = s)
    (sends : M.Sends s) (n : s ∉ M.sent) {M'} :
    Linked M M' ↔ Linked { M with sent := s :: M.sent } M' := by
  constructor
  · rintro (h' | ⟨h', _, k⟩)
    · exact (n (h' _ sends)).elim
    · cases all _ (sends_listed d m h h'); exact k
  · exact .send sends n

/-! ## What a document with links outputs -/

theorem usable_links (p : Plainly [] v Tame) (d : M.doc = doc [] v) (m : M.Quiet Tame)
    (s : Stands M [] M.root) (h : Goes M (Listed M L A B) [] M.root)
    (leads : OnAll L fun l => Reach M (fun _ _ => True) l.2.2 [] M.root) : M.Usable where
  entry := ⟨_, by rw [d]⟩
  formed f F u := by
    refine p.formed d ?_
    cases u with
    | entry e => exact e
    | load _ _ _ _ e => exact e
  reads M' k E ps w := by
    rw [(decides_iff m).1 k] at w ⊢
    suffices Stands M E ps from this.reads
    induction w with
    | start a => obtain ⟨rfl, rfl⟩ := starts_doc d a; exact s
    | member _ a b c ih => cases ih; rename_i h _ _; exact h _ a _ b _ c
  whole E ps a := by obtain ⟨rfl, rfl⟩ := starts_doc d a; exact s.whole
  leads E ts q l := by
    obtain ⟨E', ps, w, t, e, _⟩ := takes_reach s (leads _ (link_listed d h.bound l))
    exact ⟨E', ps, w, t, e⟩
  names k x l := by
    rcases declares_listed d h l with ⟨h, _⟩ | ⟨n, h, _⟩
    · cases h
    · cases h; exact ⟨n, rfl⟩

/-- The links of `L` that the relation `k` has. -/
@[aontu] def Holds (L : List Tie) (k : String) (P : Place → Place → Prop) : Prop :=
  OnAll L fun l => When (l.1.getLast? = some k) (P l.1.dropLast l.2.2)

theorem edge_listed (d : M.doc = doc [] v) (h : Goes M (Bound M L) [] M.root) {k P a b}
    (all : Holds L k P) (e : M.Edge k a b) : P a b := by
  obtain ⟨w, E, ts, l, rfl⟩ := e
  have := all _ (link_listed d h l)
  rw [place_cons] at this
  simpa [When] using this

/-- The graph is as declared where `rank` falls along each relation in `A`, and each edge of one in `B`
has its reverse. -/
theorem graph_links (d : M.doc = doc [] v) (h : Goes M (Listed M L A B) [] M.root) (rank : Place → Nat)
    (falls : OnAll A fun k => Holds L k fun a b => rank b < rank a)
    (turns : OnAll B fun x => Holds L x.1 fun a b => M.Edge x.2 b a) : M.GraphHolds := by
  constructor
  · intro k l a t
    rcases declares_listed d h l with ⟨_, m⟩ | ⟨_, e, _⟩
    · have : ∀ b, Relation.TransGen (M.Edge k) a b → rank b < rank a := fun b t => by
        induction t with
        | single e => exact edge_listed d h.bound (falls k m) e
        | tail _ e ih => exact Nat.lt_trans (edge_listed d h.bound (falls k m) e) ih
      exact Nat.lt_irrefl _ (this a t)
    · cases e
  · intro k n l a b e
    rcases declares_listed d h l with ⟨h, _⟩ | ⟨_, h, m⟩
    · cases h
    · cases h; exact edge_listed (P := fun a b => M.Edge _ b a) d h.bound (turns _ m) e

end

/-! ## What is enough for a row -/

variable {H : Host} {v : Val} {L K : List Tie} {A : List String} {B : List (String × String)}

/-- A link for the search to show: the place, the templates, the address and how far below it stands,
and where it leads. -/
structure Lead where
  at_ : Place
  ts : List Part := []
  below : Place := []
  addr : Addr
  to : Place

/-- The document has the link. -/
@[aontu] def Lead.Of (l : Lead) (M : Setting) : Prop :=
  l.addr.Leads l.at_ l.to ∧ Tied M l.at_ l.ts l.below l.addr

/-- `W` leads from `a` to `c` by the relation `k`, one link after another. -/
@[aontu] def Ring (M : Setting) (k : String) (a : Place) : List Lead → Place → Prop
  | [], _ => False
  | [l], c => l.at_ = a ++ [k] ∧ l.to = c ∧ l.Of M
  | l :: ls, c => l.at_ = a ++ [k] ∧ l.Of M ∧ Ring M k l.to ls c

theorem Ring.edges {k a W c} (s : Stands M [] M.root) (d : M.doc = doc [] v) (h : Ring M k a W c) :
    Relation.TransGen (M.Edge k) a c := by
  induction W generalizing a with
  | nil => exact h.elim
  | cons l ls ih =>
    cases ls with
    | nil =>
      obtain ⟨e, rfl, le, t⟩ := h
      rw [e] at le t; exact .single (edge_at s d t le)
    | cons m ls =>
      obtain ⟨e, ⟨le, t⟩, h⟩ := h
      rw [e] at le t; exact .trans (.single (edge_at s d t le)) (ih h)

/-- The setting of the document with the parts `ss` sent. -/
abbrev sent (H : Host) (v : Val) (ss : List (Place × Part)) : Setting :=
  { host := H, doc := doc [] v, sent := ss }

theorem Tame.first (p : Plainly [] v Tame) : (sent H v []).Quiet Tame := p.quiet

theorem Tame.next {s ss} (m : (sent H v ss).Quiet Tame) (h : (sent H v ss).Sends s) :
    (sent H v (s :: ss)).Quiet Tame where
  body := m.body
  decls := m.decls
  sent x hx := by
    rcases List.mem_cons.1 hx with rfl | hx
    · cases h with
      | link l t =>
        obtain ⟨ps, w, f, r, g, as, _, _, _, tk, hp, rfl, _⟩ := l
        have ⟨a, b⟩ := quiet_of_term ((quiet_takes m tk).2.2.1 _ hp)
        obtain ⟨u, hu, rfl⟩ := List.mem_map.1 t
        exact .clear (.term (quiet_arg a hu) b)
      | move t k mv =>
        have ⟨_, hp, hw⟩ := quiet_takes m t
        rcases k with k | ⟨n, k⟩
        · exact (tame_moves mv (quiet_of_term (hp _ k)).1).elim
        · exact (tame_moves mv (quiet_of_term (hw.2 _ k)).1).elim
    · exact m.sent x hx

/-- `ss` is all that the document sends, in the order it is sent. -/
inductive Post (H : Host) (v : Val) : List (Place × Part) → Prop
  | none : Post H v []
  | more {ss s} : Post H v ss → (sent H v ss).Sends s → s ∉ ss →
      (∀ M', Linked (sent H v ss) M' → Linked (sent H v (s :: ss)) M') → Post H v (s :: ss)

theorem Post.quiet (p : Plainly [] v Tame) {ss} (h : Post H v ss) : (sent H v ss).Quiet Tame := by
  induction h with
  | none => exact Tame.first p
  | more _ s _ _ ih => exact Tame.next ih s

theorem Post.linked {ss} (h : Post H v ss) :
    (∀ {M'}, Linked (sent H v ss) M' → Linked (sent H v []) M') ∧
      ∀ {M'}, Linked (sent H v []) M' → Linked (sent H v ss) M' := by
  induction h with
  | none => exact ⟨id, id⟩
  | more _ s n k ih => exact ⟨fun l => ih.1 (.send s n l), fun l => k _ (ih.2 l)⟩

/-- One more part is sent: the first template of the link `l`, and there is no other. -/
theorem post (p : Plainly [] v Tame) {ss} (h : Post H v ss) (x : Data) (l : Lead) {t : Part}
    (s : StandsBy (sent H v ss) [] (sent H v ss).root x) (of : l.Of (sent H v ss)) (e : l.ts = [t])
    (g : Goes (sent H v ss) (Bound (sent H v ss) L) [] (sent H v ss).root)
    (all : OnAll (parcels L) fun y => y = (l.to, .clear .template t) ∨ y ∈ ss)
    (n : (l.to, Part.clear .template t) ∉ ss) : Post H v ((l.to, .clear .template t) :: ss) := by
  have q := h.quiet p
  obtain ⟨E, k, _⟩ := link_at s rfl of.2 of.1
  have snd : (sent H v ss).Sends (l.to, .clear .template t) := .link k (by rw [e]; exact .head _)
  refine .more h snd n fun M' k => ?_
  rcases k with k | ⟨h', n', k⟩
  · exact (n (k _ snd)).elim
  · rcases all _ (sends_listed rfl q g h') with rfl | h
    · exact k
    · exact (n' h).elim

/-- What is enough for a document with links to output what is written out as `e`. `x` is as for
`row_valid`, `L` the links, `A` and `B` the relations declared, `rank` a number that falls along each
link of a relation declared `acyclic()`, and `W` the links that a declared `inverse` asks for. -/
theorem outputs_links {e ss} (x : Data) (L : List Tie) (A : List String) (B : List (String × String))
    (rank : Place → Nat) (W : List Lead) (d : Data) (p : Plainly [] v Tame) (h : Post H v ss)
    (s : StandsBy (sent H v ss) [] (sent H v ss).root x)
    (g : Goes (sent H v ss) (Listed (sent H v ss) L A B) [] (sent H v ss).root)
    (all : OnAll (parcels L) fun y => y ∈ ss)
    (leads : OnAll L fun l => Reach (sent H v ss) (fun _ _ => True) l.2.2 [] (sent H v ss).root)
    (falls : OnAll A fun k => Holds L k fun a b => rank b < rank a)
    (turns : OnAll B fun x => Holds L x.1 fun a b => OnSome W fun l =>
      l.at_ = b ++ [x.2] ∧ l.to = a ∧ l.Of (sent H v ss))
    (gen : (sent H v ss).Generates d) (sh : d.Shown e) : Outputs H (doc [] v) e := by
  have q := h.quiet p
  refine ⟨d, ⟨sent H v ss, h.linked.1 ((linked_all rfl q g.bound all).2 rfl),
    usable_links p rfl q s g leads, graph_links rfl g rank falls ?_, gen⟩, sh⟩
  intro y hy l hl k
  obtain ⟨w, _, e, to, le, t⟩ := turns y hy l hl k
  rw [e] at le t
  rw [← to]; exact edge_at s rfl t le

/-- What is enough for it to output nothing. -/
theorem fails_links {ss} (L : List Tie)
    (p : Plainly [] v Tame) (h : Post H v ss)
    (g : Goes (sent H v ss) (Bound (sent H v ss) L) [] (sent H v ss).root)
    (all : OnAll (parcels L) fun y => y ∈ ss)
    (bad : ¬ ((sent H v ss).Usable ∧ (sent H v ss).GraphHolds ∧ ∃ d, (sent H v ss).Generates d)) :
    Fails H (doc [] v) := by
  rintro d ⟨M, l, u, gr, gn⟩
  cases (linked_all rfl (h.quiet p) g all).1 (h.linked.2 l)
  exact bad ⟨u, gr, d, gn⟩

theorem bad_broken (h : Broken M [] M.root) {P} : ¬ (M.Usable ∧ P) := fun u => u.1.whole _ _ .root h

theorem bad_nothing (h : Void M [] M.root) {P Q : Prop} : ¬ (P ∧ Q ∧ ∃ d, M.Generates d) :=
  fun ⟨_, _, d, g⟩ => h.1 d g

/-- A link leads to no place there could be. -/
theorem bad_lead (x : Data) (l : Lead) (d : M.doc = doc [] v) (s : StandsBy M [] M.root x) (of : l.Of M)
    (h : Goes M (fun E _ => ¬ Env.place E = l.to) [] M.root) {P} : ¬ (M.Usable ∧ P) := by
  rintro ⟨u, _⟩
  obtain ⟨_, k, _⟩ := link_at s d of.2 of.1
  obtain ⟨_, _, _, t, e⟩ := u.leads _ _ _ k
  exact h.takes d t e

/-- The place declares its relation `acyclic()`. -/
@[aontu] def SaysAcyclic (w : Alt) : Prop := OnSome w.parts fun
  | .term _ _ _ (.call .acyclic []) => True
  | _ => False
/-- It declares that its relation has the inverse `d`. -/
@[aontu] def SaysInverse (d : Data) (w : Alt) : Prop := OnSome w.parts fun
  | .term _ _ _ (.call .inverse [.lit x]) => x = d
  | _ => False

theorem last_key {q k} (e : Env.place E = q ++ [k]) : ∃ w E', E = ⟨w, k⟩ :: E' := by
  match E, e with
  | [], e => simp [Env.place] at e
  | ⟨w, k'⟩ :: E, e => rw [place_cons] at e; obtain ⟨_, e⟩ := List.append_inj' e rfl; cases e; exact ⟨w, E, rfl⟩

/-- A relation declared `acyclic()`, at the field `k` of `q`, goes round from `a` to `a`. -/
theorem bad_round (x : Data) (q : Place) (k : String) (a : Place) (W : List Lead)
    (d : M.doc = doc [] v) (s : StandsBy M [] M.root x)
    (says : Reach M (fun _ w => SaysAcyclic w) (q ++ [k]) [] M.root) (r : Ring M k a W a) {P Q} :
    ¬ (P ∧ M.GraphHolds ∧ Q) := by
  rintro ⟨_, u, _⟩
  obtain ⟨E, _, w, t, e, ⟨y, hy, says⟩, _⟩ := takes_reach s says
  obtain ⟨_, _, rfl⟩ := last_key e
  split at says
  · exact u.1 k (.acyclic t hy) a (Ring.edges s d r)
  · exact says.elim

/-- The value given to `inverse`, at the field `k` of `q`, is no name. -/
theorem bad_name (x : Data) (q : Place) (k : String) (y : Data) (c : y.Scalar)
    (wf : y.WellFormed M.host) (no : ∀ n, y ≠ .str n) (s : StandsBy M [] M.root x)
    (says : Reach M (fun _ w => SaysInverse y w) (q ++ [k]) [] M.root) {P} : ¬ (M.Usable ∧ P) := by
  rintro ⟨u, _⟩
  obtain ⟨E, _, w, t, e, ⟨z, hz, says⟩, _⟩ := takes_reach s says
  obtain ⟨_, _, rfl⟩ := last_key e
  split at says
  · subst says
    obtain ⟨n, e⟩ := u.names _ _ (.inverse t hz ((comes_scalar c wf).2 rfl))
    cases e; exact no n rfl
  · exact says.elim

/-- The link `l`, of a relation `k` whose inverse is `n`, has no reverse. -/
theorem bad_turn (x : Data) (q : Place) (k n : String) (a : Place) (l : Lead) (d : M.doc = doc [] v)
    (s : StandsBy M [] M.root x)
    (says : Reach M (fun _ w => SaysInverse (.str n) w) (q ++ [k]) [] M.root)
    (at_ : l.at_ = a ++ [k]) (of : l.Of M) (g : Goes M (Bound M L) [] M.root)
    (none : OnAll L fun y => ¬ (y.1 = l.to ++ [n] ∧ y.2.2 = a)) {P Q} : ¬ (P ∧ M.GraphHolds ∧ Q) := by
  rintro ⟨_, u, _⟩
  obtain ⟨E, _, w, t, e, ⟨z, hz, says⟩, _⟩ := takes_reach s says
  obtain ⟨_, _, rfl⟩ := last_key e
  obtain ⟨le, tied⟩ := of
  rw [at_] at le tied
  split at says
  · subst says
    obtain ⟨w', E', ts, k', e'⟩ := u.2 k n (.inverse t hz ((comes_scalar (d := .str n) trivial .str).2 rfl)) _ _
      (edge_at s d tied le)
    exact none _ (link_listed d g k') ⟨by rw [place_cons, ← e'], rfl⟩
  · exact says.elim

macro_rules
  | `(tactic| search) => `(tactic| (refine goes_by ?_ <;> aontu <;> search))

/-- Prove what the output is written out as. -/
macro "shown" : tactic => `(tactic| repeat (first | exact rfl | constructor))

/-- Prove each part of what is asked of a document with links. -/
macro "linking" : tactic => `(tactic| first
  | with_reducible exact rfl
  | with_reducible exact Post.none
  | search
  | (aontu; done)
  | (aontu; search))

end Aontu
