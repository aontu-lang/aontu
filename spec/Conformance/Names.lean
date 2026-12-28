import Conformance.Paths

/-!
# Names, and references that end

What `%n` reads as, where the bodies of names stand, and what shows that a reference is to no
recursive definition: `Unmet` asks it of each reference that has to come to a value. All of it is for a
document of one file that loads nothing, `one H ds v`.
-/

namespace Aontu

variable {H : Host} {ds : List (String × Val)} {v : Val} {data : Option Data} {E : Env}

/-! ## The bodies of a name -/

/-- The bodies of the name `n`, in the order declared. -/
@[aontu] def bodies (f : String) (r : Place) (n : String) : List (String × Val) → List Part
  | [] => []
  | d :: ds => if d.1 = n then .term f r [] d.2 :: bodies f r n ds else bodies f r n ds

theorem mem_bodies {f r n p} : p ∈ bodies f r n ds ↔ ∃ u, (n, u) ∈ ds ∧ p = .term f r [] u := by
  induction ds with
  | nil => simp [bodies]
  | cons d ds ih =>
    obtain ⟨m, u⟩ := d
    simp only [bodies]
    split
    · rename_i h; cases h
      simp only [List.mem_cons, ih, Prod.mk.injEq, true_and]
      constructor
      · rintro (rfl | ⟨w, a, b⟩)
        · exact ⟨u, .inl rfl, rfl⟩
        · exact ⟨w, .inr a, b⟩
      · rintro ⟨w, rfl | a, b⟩
        · exact .inl b
        · exact .inr ⟨w, a, b⟩
    · rename_i h
      simp only [ih, List.mem_cons, Prod.mk.injEq]
      exact exists_congr fun w => ⟨fun ⟨a, b⟩ => ⟨.inr a, b⟩, fun ⟨a, b⟩ =>
        ⟨a.resolve_left fun e => h e.1.symm, b⟩⟩

theorem binds_iff {f r n p} : Binds (doc ds v) f r n p ↔ p ∈ bodies f r n ds := by
  rw [mem_bodies]
  constructor
  · intro h
    cases h with
    | own a b => cases a; exact ⟨_, b, rfl⟩
    | taken a b => cases a; cases b
  · rintro ⟨u, h, rfl⟩; exact .own rfl h

theorem perm_of_nodup {α} {xs ys : List α} (a : xs.Nodup) (b : ys.Nodup)
    (h : ∀ x, x ∈ xs ↔ x ∈ ys) : xs.Perm ys := by
  classical
  exact List.perm_iff_count.2 fun x => by simp [a.count, b.count, h]

/-- Close the cases of a term that rules of other shapes conclude. -/
local macro "others" h:ident : tactic => `(tactic| (
  cases together $h <;> (try rename_i r) <;> (try cases ‹_ = _›) <;>
    first
    | (simp_all [Part.Plain, Fn.checks]; done)
    | (cases r <;> first
        | (simp_all [Part.Plain, Fn.OnValues, Fn.isCited, Fn.isComponent, Fn.Needs, Fn.checks]; done)
        | skip)))

section
variable {f : String} {r : Place} {g : List (List Part)} {ws : List Alt}

/-- A name reads as its bodies, met, or as none where it has none. -/
@[aontu] theorem alts_name {n} (once : (bodies f r n ds).Nodup) :
    Means (one H ds v data) (.alts E [.term f r g (.name n)] ws) ↔
      Also (bodies f r n ds = []) (ws = []) ∨ Also (¬ bodies f r n ds = [])
        (∃ us, Also (Means (one H ds v data) (.alts E (bodies f r n ds) us))
          (ws = us.map (Alt.cleared .marks))) := by
  have all : Declares (doc ds v) f r n (bodies f r n ds) := ⟨once, fun p => binds_iff.symm⟩
  constructor
  · intro h
    others h
    · rename_i bs us ne a d
      have perm : bs.Perm (bodies f r n ds) :=
        perm_of_nodup d.1 once fun p => (d.2 p).trans binds_iff
      refine .inr ⟨fun e => ne ?_, us, (alts_perm perm).1 a, rfl⟩
      simpa [e] using perm
    · rename_i d
      refine .inl ⟨List.eq_nil_iff_forall_not_mem.2 fun p hp => ?_, rfl⟩
      exact List.not_mem_nil ((d.2 p).2 (binds_iff.2 hp))
  · rintro (⟨e, rfl⟩ | ⟨ne, us, a, rfl⟩)
    · exact .reference (.nameNone (e ▸ all))
    · exact .reference (.name all ne a)

end

/-! ## Where the bodies stand -/

theorem under_plain {a b : Val} {ks} (u : a.Under ks b) (p : a.Plain) : b.Plain := by
  induction u with
  | here => exact p
  | field m _ ih => cases p with | map a b => exact ih (a _ m)
  | item m _ ih => cases p with | list a b => exact ih (a _ (List.mem_of_getElem? m))
  | spread _ ih => cases p with | map a b => exact ih (b _ rfl)
  | listSpread _ ih => cases p with | list a b => exact ih (b _ rfl)
  | arm m _ ih => cases p with | or a => exact ih (a _ m)
  | pref _ ih => cases p with | pref a => exact ih a
  | meet m _ ih =>
    cases p with | meet a b =>
    simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl
    · exact ih a
    · exact ih b
  | arg _ _ m _ ih => cases p with | call _ a => exact ih (a _ m)

/-- The one file lands at the top. -/
theorem lands_one (h : Plainly ds v) {f r} (l : (one H ds v data).Lands f r) : f = "" ∧ r = [] := by
  induction l with
  | entry => exact ⟨rfl, rfl⟩
  | load _ a u _ _ =>
    cases a
    cases under_plain u h.1

/-- A document with names can be used where its root and the body of each name stand. The datum offered
for the body of `n` is what `x` has at `%n`. -/
theorem usable_named (h : Plainly ds v) (x : Data)
    (s : StandsBy (one H ds v data) [] (one H ds v data).root x)
    (t : ∀ ws, When (Means (one H ds v data) (.alts [] (one H ds v data).root ws)) (OnAll ws fun w =>
      OnAll ds fun d => StandsBy (one H ds v data) [⟨w.settled, "%" ++ d.1⟩] [.term "" [] [] d.2]
        (x.under ("%" ++ d.1)))) : (one H ds v data).Usable := by
  refine usable h fun E ps a => ?_
  cases a with
  | root => exact s
  | body l a b _ c d =>
    cases a
    obtain ⟨rfl, rfl⟩ := lands_one h l
    exact t _ c _ d _ b

/-! ## References that end -/

variable {M : Setting}

/-- A definition is not recursive where nothing it refers to is. -/
theorem not_recursive {t : Target} (h : ∀ u, t.Mentions M u → ¬ u.Recursive M) : ¬ t.Recursive M := by
  intro c
  have : ∀ {t u : Target}, Relation.TransGen (Target.Mentions M) t u →
      ∃ x, t.Mentions M x ∧ (x = u ∨ Relation.TransGen (Target.Mentions M) x u) := by
    intro t u c
    induction c with
    | single a => exact ⟨_, a, .inl rfl⟩
    | tail _ b ih =>
      obtain ⟨x, a, rfl | c⟩ := ih
      · exact ⟨_, a, .inr (.single b)⟩
      · exact ⟨_, a, .inr (.tail c b)⟩
  obtain ⟨x, a, rfl | c'⟩ := this c
  · exact h _ a c
  · exact h _ a (.tail c' a)

theorem under_trans {a b c : Val} {ks ls} (h : a.Under ks b) (k : b.Under ls c) :
    a.Under (ks ++ ls) c := by
  induction h with
  | here => exact k
  | field m _ ih => exact .field m (ih k)
  | item m _ ih => exact .item m (ih k)
  | spread _ ih => exact .spread (ih k)
  | listSpread _ ih => exact .listSpread (ih k)
  | arm m _ ih => exact .arm m (ih k)
  | pref _ ih => exact .pref (ih k)
  | meet m _ ih => exact .meet m (ih k)
  | arg a b m _ ih => exact .arg a b m (ih k)

/-- No reference that `v` writes `t` or more steps down is to a recursive definition, where `v` stands
so that `t` steps down is the place `q`. -/
def Ends (M : Setting) (t q : Place) (v : Val) : Prop :=
  ∀ ks x u, v.Under (t ++ ks) x → x.Refers M.doc "" [] (q ++ ks) u → ¬ u.Recursive M

/-- No reference is written in `v` at the steps `t` or on the way there. -/
def Unled (t : Place) (v : Val) : Prop :=
  ∀ ks ls x, v.Under ks x → t = ks ++ ls → (∀ n, x ≠ .name n) ∧ ∀ p, x ≠ .path p

section
variable {t q : Place} {k : String}

/-- Take apart where a term is written. -/
local macro "under" : tactic => `(tactic| (
  intro ks x u h r
  first
  | (cases h <;> cases r; done)
  | (generalize e : _ ++ ks = l at h; cases h <;> first | (cases r; done) | skip)))

@[aontu] theorem ends_lit {d} : Ends M t q (.lit d) := by under
@[aontu] theorem ends_kind {d} : Ends M t q (.kind d) := by under
@[aontu] theorem ends_any : Ends M t q .any := by under
@[aontu] theorem ends_nil : Ends M t q .nil := by under
@[aontu] theorem ends_name {n} : Ends (one H ds v data) t q (.name n) ↔
    When (t = []) (¬ Target.Recursive (one H ds v data) (.name "" n)) := by
  constructor
  · rintro h rfl; exact h [] _ _ .here .name
  · intro h ks x u a r
    generalize e : t ++ ks = l at a
    cases a
    obtain ⟨rfl, rfl⟩ := List.append_eq_nil_iff.1 e
    cases r with
    | name => exact h rfl
    | taken a b => cases a; cases b
@[aontu] theorem ends_path {p} : Ends M t q (.path p) ↔
    When (t = []) (¬ Named M.doc [] q p fun u => (Target.place u).Recursive M) := by
  constructor
  · rintro h rfl ⟨u, a, b⟩; exact h [] _ _ .here (.path (by simpa using a)) b
  · intro h ks x u a r
    generalize e : t ++ ks = l at a
    cases a
    obtain ⟨rfl, rfl⟩ := List.append_eq_nil_iff.1 e
    cases r with | path a => exact fun c => h rfl ⟨_, by simpa using a, c⟩

@[aontu] theorem ends_map_here {fs} (h : OnAll fs fun f => Ends M [] (q ++ [f.1]) f.2.2) :
    Ends M [] q (.map fs none) := by
  intro ks x u a r
  cases a with
  | here => cases r
  | field m a => exact h _ m _ x u a (by simpa using r)
@[aontu] theorem ends_map {fs} (h : OnAll fs fun f => When (f.1 = k) (Ends M t q f.2.2)) :
    Ends M (k :: t) q (.map fs none) := by
  intro ks x u a r
  cases a with | field m a => exact h _ m rfl _ x u a r
@[aontu] theorem ends_spread {fs s} (h : Ends M (k :: t) q (.map fs none)) (h' : Ends M t q s) :
    Ends M (k :: t) q (.map fs (some s)) := by
  intro ks x u a r
  cases a with
  | field m a => exact h _ _ u (.field m a) r
  | spread a => exact h' _ x u a r
@[aontu] theorem ends_spread_here {fs s} (h : Ends M [] q (.map fs none))
    (h' : ∀ k, Ends M [] (q ++ [k]) s) : Ends M [] q (.map fs (some s)) := by
  intro ks x u a r
  cases a with
  | here => cases r
  | field m a => exact h _ _ u (.field m a) r
  | spread a => exact h' _ _ x u a (by simpa using r)
@[aontu] theorem ends_or {as} (h : OnAll as fun a => Ends M t q a.2) : Ends M t q (.or as) := by
  intro ks x u a r
  generalize e : t ++ ks = l at a
  cases a with
  | here => cases r
  | arm m a => subst e; exact h _ m _ x u a r
@[aontu] theorem ends_pref {n a} (h : Ends M t q a) : Ends M t q (.pref n a) := by
  intro ks x u a r
  generalize e : t ++ ks = l at a
  cases a with
  | here => cases r
  | pref a => subst e; exact h _ x u a r
@[aontu] theorem ends_meet {a b} (h : Ends M t q a ∧ Ends M t q b) : Ends M t q (.meet a b) := by
  intro ks x u a r
  generalize e : t ++ ks = l at a
  cases a with
  | here => cases r
  | meet m a =>
    subst e
    simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl
    · exact h.1 _ x u a r
    · exact h.2 _ x u a r
@[aontu] theorem ends_call {f as} (h : OnAll as fun a => Ends M t q a) : Ends M t q (.call f as) := by
  intro ks x u a r
  generalize e : t ++ ks = l at a
  cases a with
  | here => cases r
  | arg _ _ m a => subst e; exact h _ m _ x u a r
@[aontu] theorem ends_items {xs w} (h : OnAll xs.zipIdx fun x => Ends M [] (q ++ [toString x.2]) x.1) :
    Ends M [] q (.list xs none w) := by
  intro ks x u a r
  cases a with
  | here => cases r
  | item m a => exact h (_, _) (List.mem_zipIdx_iff_getElem?.2 m) _ x u a (by simpa using r)
@[aontu] theorem ends_item {xs w} (h : OnAll xs fun x => Ends M t q x) :
    Ends M (k :: t) q (.list xs none w) := by
  intro ks x u a r
  generalize e : _ ++ ks = l at a
  cases a with
  | here => cases r
  | item m a => cases e; exact h _ (List.mem_of_getElem? m) _ x u a r

/-- Take apart where a term is written, for `Unled`. -/
@[aontu] theorem clear_lit {d} : Unled t (.lit d) := by intro _ _ _ h _; cases h; simp
@[aontu] theorem clear_kind {d} : Unled t (.kind d) := by intro _ _ _ h _; cases h; simp
@[aontu] theorem clear_any : Unled t .any := by intro _ _ _ h _; cases h; simp
@[aontu] theorem clear_nil : Unled t .nil := by intro _ _ _ h _; cases h; simp
@[aontu] theorem clear_map_here {fs sp} : Unled [] (.map fs sp) := by
  intro ks ls x h e
  obtain ⟨rfl, rfl⟩ := List.nil_eq_append_iff.1 e
  cases h; simp
@[aontu] theorem clear_list_here {fs sp w} : Unled [] (.list fs sp w) := by
  intro ks ls x h e
  obtain ⟨rfl, rfl⟩ := List.nil_eq_append_iff.1 e
  cases h; simp
@[aontu] theorem clear_map {fs} (h : OnAll fs fun f => When (f.1 = k) (Unled t f.2.2)) :
    Unled (k :: t) (.map fs none) := by
  intro ks ls x a e
  cases a with
  | here => simp
  | field m a => cases e; exact h _ m rfl _ ls x a rfl
@[aontu] theorem clear_spread {fs s} (h : Unled (k :: t) (.map fs none)) (h' : Unled t s) :
    Unled (k :: t) (.map fs (some s)) := by
  intro ks ls x a e
  cases a with
  | here => simp
  | field m a => exact h _ ls x (.field m a) e
  | spread a => cases e; exact h' _ ls x a rfl
@[aontu] theorem clear_list {xs w} (h : OnAll xs fun x => Unled t x) :
    Unled (k :: t) (.list xs none w) := by
  intro ks ls x a e
  cases a with
  | here => simp
  | item m a => cases e; exact h _ (List.mem_of_getElem? m) _ ls x a rfl
@[aontu] theorem clear_or {as} (h : OnAll as fun a => Unled t a.2) : Unled t (.or as) := by
  intro ks ls x a e
  cases a with
  | here => simp
  | arm m a => exact h _ m _ ls x a e
@[aontu] theorem clear_pref {n a} (h : Unled t a) : Unled t (.pref n a) := by
  intro ks ls x a e
  cases a with
  | here => simp
  | pref a => exact h _ ls x a e
@[aontu] theorem clear_meet {a b} (h : Unled t a ∧ Unled t b) : Unled t (.meet a b) := by
  intro ks ls x a e
  cases a with
  | here => simp
  | meet m a =>
    simp only [List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl
    · exact h.1 _ ls x a e
    · exact h.2 _ ls x a e
@[aontu] theorem clear_call {f as} (h : OnAll as fun a => Unled t a) : Unled t (.call f as) := by
  intro ks ls x a e
  cases a with
  | here => simp
  | arg _ _ m a => exact h _ m _ ls x a e
end

@[aontu] theorem name_ends (h : Plainly ds v) {n}
    (e : OnAll ds fun d => When (d.1 = n) (Ends (one H ds v data) [] ["%" ++ n] d.2)) :
    ¬ Target.Recursive (one H ds v data) (.name "" n) := by
  refine not_recursive fun u hu => ?_
  obtain ⟨f, r, w, ks, x, a, b, c⟩ := hu
  cases a with | name l a m =>
  cases a
  obtain ⟨_, rfl⟩ := lands_one h l
  exact e _ m rfl ks x u b c

@[aontu] theorem place_ends (h : Plainly ds v) {t} (c : Unled t v)
    (e : Ends (one H ds v data) t t v) : ¬ Target.Recursive (one H ds v data) (.place t) := by
  have direct : ∀ {t' f r x}, Target.Writes (one H ds v data) t' f r x →
      ∀ q ls, t' = .place q → t = q ++ ls → f = "" ∧ r = [] ∧ v.Under q x := by
    intro t' f r x w
    induction w with
    | name => rintro _ _ ⟨⟩
    | place l a b =>
      rintro _ _ ⟨⟩ _
      cases a
      obtain ⟨rfl, rfl⟩ := lands_one h l
      exact ⟨rfl, rfl, b⟩
    | @copy _ _ _ _ _ _ _ _ ks _ _ rf _ _ ih _ =>
      rintro _ ls ⟨⟩ hq
      have := ih _ (ks ++ ls) rfl (by rw [hq, List.append_assoc])
      have := c _ (ks ++ ls) _ this.2.2 (by rw [hq, List.append_assoc])
      cases rf with
      | name => exact (this.1 _ rfl).elim
      | taken a b => cases a; cases b
      | path => exact (this.2 _ rfl).elim
  refine not_recursive fun u hu => ?_
  obtain ⟨f, r, w, ks, x, a, b, c'⟩ := hu
  obtain ⟨rfl, rfl, d⟩ := direct a _ [] rfl (by simp)
  exact e ks x u (under_trans d b) c'

section
variable {q : Place} {f : String} {r : Place} {g : List (List Part)}

@[aontu] theorem unmet_name {n} : (Part.term f r g (.name n)).Unmet (one H ds v data) q ↔
    Target.Recursive (one H ds v data) (.name f n) := by
  constructor
  · intro h
    cases h with | ref a b =>
    cases a with
    | name => exact b
    | taken a c => cases a; cases c
  · intro h; exact .ref .name h
@[aontu] theorem unmet_path {p} : (Part.term f r g (.path p)).Unmet M q ↔
    Named M.doc r q p fun u => (Target.place u).Recursive M := by
  constructor
  · intro h
    cases h with | ref a b => cases a with | path a => exact ⟨_, a, b⟩
  · rintro ⟨_, a, b⟩; exact .ref (.path a) b
end

/-! ## The rows that refer -/

theorem outputs_plain {e} (p : Plainly ds v) (h : Plainly ds v → Outputs H (doc ds v) e) :
    Outputs H (doc ds v) e := h p
theorem fails_plain (p : Plainly ds v) (h : Plainly ds v → Fails H (doc ds v)) : Fails H (doc ds v) :=
  h p
theorem vet_plain {m j a} (p : Plainly ds v) (h : Plainly ds v → Vet H m (doc ds v) j a) :
    Vet H m (doc ds v) j a := h p
theorem rejects_plain {m j} (p : Plainly ds v) (h : Plainly ds v → Rejects H m (doc ds v) j) :
    Rejects H m (doc ds v) j := h p

/-- Have in hand that the document is `Plainly` written, by which the search shows that its references
end. Goes before the tactic of a row that refers. -/
macro "referring" : tactic => `(tactic| (
  first
  | refine outputs_plain ?_ fun written => ?_
  | refine fails_plain ?_ fun written => ?_
  | refine vet_plain ?_ fun written => ?_
  | refine rejects_plain ?_ fun written => ?_
  · plain))

/-- As `row_outputs`, for a document that declares names: `x` has a member `%n` for the name `n`. -/
macro "named_outputs" d:term:max "standing " x:term:max : tactic => `(tactic| (
  referring
  refine outputs ‹_› (usable_named ‹_› $x ?_ ?_) $d ?_ ?_
  · search
  · aontu <;> search
  · search
  · repeat (first | exact rfl | constructor)))

end Aontu
