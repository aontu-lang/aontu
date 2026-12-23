import Aontu.Output

/-!
# The order, rule by rule

`aontu subsume general specific` asks the order `Le`: whether every
instance of the specific document is an instance of the general. The
rows of the reference's table, "Rules, by value former", are theorems of
`Le` here: the scalars, the kinds, the bounds under the kinds that cover
their domains, disjunction, preference and the meet. The containers and
the constraint algebra follow, and then `leDecF`, which decides the
order where those rows do, each answer with its proof. A `match` reads
the order by it, to take an arm before the data comes (`certainArm`).
The three profiles the command answers under, and the order on
documents, are in `Aontu/Profiles.lean`.
-/

namespace Aontu

section
variable {env : Env}

/-! ## The table: the ends -/

/-- `nil` on the general side admits nothing, so only a specific side
that admits nothing is below it: the reference's `compat_narrowed`. -/
theorem le_nil_iff (a : Val) : a ⊑[env] .nil ↔ ∀ j, ¬ Instance env a j := by
  constructor
  · intro h j hj
    exact nomatch (h j hj).2
  · intro h j hj
    exact (h j hj).elim

/-- `any` on the specific side admits every value, so the general side
must too. -/
theorem any_le_iff (b : Val) : .any ⊑[env] b ↔ ∀ j, j.WellFormed → Admits env j b j :=
  ⟨fun h j hw => (h j ⟨hw, .any⟩).2, fun h j hj => ⟨hj.1, h j hj.1⟩⟩

/-! ## The table: the kinds -/

/-- A number of each leaf. -/
def Leaf.some : Leaf → Number
  | .integer => .integer (.of 0)
  | .float => .float ⟨false, 0, 0, by decide, by decide, fun h => nomatch h⟩
  | .biginteger => .biginteger ⟨0⟩
  | .bigdecimal => .bigdecimal (.of 0 0)

theorem Leaf.some_leaf (l : Leaf) : l.some.leaf = l := by cases l <;> rfl

/-- A leaf other than the one given. -/
def Leaf.other : Leaf → Leaf
  | .integer => .float
  | _ => .integer

theorem Leaf.other_ne (l : Leaf) : l.other ≠ l := by cases l <;> decide

/-- A leaf's kind admits a number exactly when the number is of that
leaf. -/
theorem admits_leaf_iff {root : Data} (l : Leaf) (x : Number) :
    Admits env root l.kind (.num x) ↔ x.leaf = l := by
  constructor
  · intro h
    cases l <;> cases x <;> first | rfl | cases h
  · intro h
    cases l <;> cases x <;> first
      | exact .integer | exact .float | exact .biginteger | exact .bigdecimal | exact nomatch h

/-- `number` is above each leaf: `number ⊒ integer`. -/
theorem leaf_le_number (l : Leaf) : l.kind ⊑[env] .number := by
  intro j ⟨hw, h⟩
  refine ⟨hw, ?_⟩
  cases l <;> cases h <;> exact .number

/-- No leaf is above `number`: a number of another leaf shows it. -/
theorem number_not_le_leaf (l : Leaf) : ¬ (.number ⊑[env] l.kind) := by
  intro h
  have e := (admits_leaf_iff l _).1 (h (.num l.other.some) ⟨.num, .number⟩).2
  rw [Leaf.some_leaf] at e
  exact Leaf.other_ne l e

/-- Two leaves are below each other only when they are one: the leaves
are disjoint. -/
theorem leaf_le_leaf_iff (l m : Leaf) : l.kind ⊑[env] m.kind ↔ l = m := by
  constructor
  · intro h
    have e := (admits_leaf_iff m _).1
      (h (.num l.some) ⟨.num, (admits_leaf_iff l _).2 (Leaf.some_leaf l)⟩).2
    exact (Leaf.some_leaf l).symm.trans e
  · rintro rfl
    exact Le.refl env _

/-- `string & empty()` is above `string`. -/
theorem string_le_anyString : .string ⊑[env] .anyString := by
  intro j ⟨hw, h⟩
  cases h with | string _ => exact ⟨hw, .anyString⟩

/-- `string` is not above `string & empty()`: `""` shows it. -/
theorem anyString_not_le_string : ¬ (.anyString ⊑[env] .string) := by
  intro h
  have h' := (h (.str "") ⟨.str, .anyString⟩).2
  cases h' with | string hne => exact hne rfl

/-! ## The table: the literals -/

theorem Scalar.data_wf (s : Scalar) : s.data.WellFormed := by cases s <;> constructor

theorem Scalar.data_inj {s t : Scalar} (h : s.data = t.data) : s = t := by
  cases s <;> cases t <;> simp [Scalar.data] at h <;> simp [h]

/-- A concrete value subsumes only itself, its leaf included: `1` is
not above `1.0`. -/
theorem lit_le_lit_iff (s t : Scalar) : .lit s ⊑[env] .lit t ↔ s = t := by
  constructor
  · intro h
    exact Scalar.data_inj (admits_lit_iff.1 (h s.data ⟨s.data_wf, admits_lit_iff.2 rfl⟩).2)
  · rintro rfl
    exact Le.refl env _

/-- A number's leaf is above the number, and `number` above both. -/
theorem lit_num_le_leaf (x : Number) : .lit (.num x) ⊑[env] x.leaf.kind := by
  intro j ⟨hw, h⟩
  refine ⟨hw, ?_⟩
  cases h
  cases x <;> first | exact .integer | exact .float | exact .biginteger | exact .bigdecimal

theorem lit_num_le_number (x : Number) : .lit (.num x) ⊑[env] .number :=
  (lit_num_le_leaf x).trans (leaf_le_number _)

theorem lit_str_le_anyString (s : String) : .lit (.str s) ⊑[env] .anyString := by
  intro j ⟨hw, h⟩
  cases h
  exact ⟨hw, .anyString⟩

/-- `string` is above a string literal other than `""`, which only
`string & empty()` is above. -/
theorem lit_str_le_string {s : String} (hs : s ≠ "") : .lit (.str s) ⊑[env] .string := by
  intro j ⟨hw, h⟩
  cases h
  exact ⟨hw, .string hs⟩

theorem lit_bool_le_boolean (b : Bool) : .lit (.bool b) ⊑[env] .boolean := by
  intro j ⟨hw, h⟩
  cases h
  exact ⟨hw, .boolean⟩

/-- Every value a map admits is a map, and every value a list admits a
list: each is below its kind. -/
theorem map_le_mapKind (fs : List (String × Bool × Val)) (spread : Option Val) (closed : Bool) :
    .map fs spread closed ⊑[env] .mapKind := by
  intro j ⟨hw, h⟩
  cases h
  exact ⟨hw, .mapKind⟩

theorem list_le_listKind (items : List Val) (spread : Option Val) (closed : Bool) :
    .list items spread closed ⊑[env] .listKind := by
  intro j ⟨hw, h⟩
  cases h
  exact ⟨hw, .listKind⟩

/-- A path value is below every path value whose address opens its own,
so a prefix subsumes its extensions, and every path value is below
`path`. -/
theorem addr_le_addr {a b : Addr} (h : a.Opens b) : .addr b ⊑[env] .addr a := by
  intro j ⟨hw, hj⟩
  cases hj with
  | addr hc => exact ⟨hw, .addr (h.trans hc)⟩

theorem addr_le_pathKind (a : Addr) : .addr a ⊑[env] .pathKind := by
  intro j ⟨hw, h⟩
  cases h
  exact ⟨hw, .pathKind⟩

/-- `{}` and `[]`, open and with no spread, admit every map and every
list, so each kind is below them: the kind and its empty literal admit
the same values, and only `Output` tells them apart. -/
theorem mapKind_le_open_map : .mapKind ⊑[env] .map [] none false := by
  intro j ⟨hw, h⟩
  cases h
  exact ⟨hw, .map (fun _ _ _ _ hm _ => nomatch hm) (fun _ _ _ hm _ => nomatch hm)
    (fun _ hs => nomatch hs) (fun hc => nomatch hc)⟩

theorem listKind_le_open_list : .listKind ⊑[env] .list [] none false := by
  intro j ⟨hw, h⟩
  cases h
  exact ⟨hw, .list (Nat.zero_le _) (fun hc => nomatch hc) (fun _ _ _ hv _ => by simp at hv)
    (fun _ hs => nomatch hs)⟩

/-! ## The table: a kind over a residual

A kind covers a residual whose domain it admits whole: `number` every
bound with a number at its end and every `mulof`, and
`string & empty()` every bound with a string at its end, every pattern
and every format. `string` covers none of the last three, since each
may admit `""`. -/

theorem min_num_le_number (n : Number) : .min (.num n) ⊑[env] .number := by
  intro j ⟨hw, h⟩
  cases h with | min _ => exact ⟨hw, .number⟩

theorem max_num_le_number (n : Number) : .max (.num n) ⊑[env] .number := by
  intro j ⟨hw, h⟩
  cases h with | max _ => exact ⟨hw, .number⟩

theorem above_num_le_number (n : Number) : .above (.num n) ⊑[env] .number := by
  intro j ⟨hw, h⟩
  cases h with | above _ => exact ⟨hw, .number⟩

theorem beneath_num_le_number (n : Number) : .beneath (.num n) ⊑[env] .number := by
  intro j ⟨hw, h⟩
  cases h with | beneath _ => exact ⟨hw, .number⟩

theorem mulof_le_number (d : Number) : .mulof d ⊑[env] .number := by
  intro j ⟨hw, h⟩
  cases h with | mulof _ _ => exact ⟨hw, .number⟩

/-- The denominator a number shows is positive, as its value's is. -/
theorem Number.shown_den_pos (x : Number) : 0 < x.shown.2 := by
  cases x with
  | float f =>
    show 0 < (match f.shortest with
      | (c, k) => if 0 ≤ k then (c * 10 ^ k.toNat, 1) else (c, 10 ^ (-k).toNat)).2
    rcases f.shortest with ⟨c, k⟩
    dsimp only
    split
    · exact Nat.one_pos
    · exact Nat.pow_pos (by decide)
  | integer x => exact Number.den_pos _
  | biginteger x => exact Number.den_pos _
  | bigdecimal x => exact Number.den_pos _

/-- A multiple of a multiple of `b` is a multiple of `b`. -/
theorem Number.multipleOf_trans {x a b : Number} (hxa : x.multipleOf a) (hab : a.multipleOf b) :
    x.multipleOf b := by
  unfold Number.multipleOf at *
  have hd : (a.shown.2 : ℤ) ≠ 0 := by
    have := a.shown_den_pos
    omega
  obtain ⟨p, hp⟩ := Int.dvd_of_emod_eq_zero hxa
  obtain ⟨q, hq⟩ := Int.dvd_of_emod_eq_zero hab
  apply Int.emod_eq_zero_of_dvd
  refine ⟨p * q, ?_⟩
  apply Int.eq_of_mul_eq_mul_left hd
  calc (a.shown.2 : ℤ) * (x.shown.1 * b.shown.2) = (x.shown.1 * a.shown.2) * b.shown.2 := by ac_rfl
    _ = ((a.shown.1 * x.shown.2) * p) * b.shown.2 := by rw [hp]
    _ = (a.shown.1 * b.shown.2) * (x.shown.2 * p) := by ac_rfl
    _ = ((b.shown.1 * a.shown.2) * q) * (x.shown.2 * p) := by rw [hq]
    _ = (a.shown.2 : ℤ) * ((b.shown.1 * x.shown.2) * (p * q)) := by ac_rfl

/-- `mulof(a)` sits below `mulof(b)` where `a` is a multiple of `b`:
every multiple of `a` is one of `b`. -/
theorem mulof_le_mulof {a b : Number} (hb : b.Positive) (hab : a.multipleOf b) :
    .mulof a ⊑[env] .mulof b := by
  intro j ⟨hw, hj⟩
  cases hj with
  | mulof _ hx => exact ⟨hw, .mulof hb (Number.multipleOf_trans hx hab)⟩

/-- A number that shows a whole number is a multiple of `d` where one is. -/
theorem Number.whole_multipleOf {v : ℤ} {x d : Number} (hx : x.shown = (v, 1))
    (h : (d.shown.2 : ℤ) % d.shown.1 = 0) : x.multipleOf d := by
  unfold Number.multipleOf
  rw [hx]
  apply Int.emod_eq_zero_of_dvd
  simpa using Int.dvd_trans (Int.dvd_of_emod_eq_zero h) (Int.dvd_mul_left v (d.shown.2 : ℤ))

/-- `integer` sits below `mulof(d)` where one is a multiple of `d`:
every whole number is then one too. -/
theorem integer_le_mulof {d : Number} (hd : d.Positive) (h : (d.shown.2 : ℤ) % d.shown.1 = 0) :
    .integer ⊑[env] .mulof d := by
  intro j ⟨hw, hj⟩
  cases hj with | integer => exact ⟨hw, .mulof hd (Number.whole_multipleOf rfl h)⟩

/-- And so does `biginteger`. -/
theorem biginteger_le_mulof {d : Number} (hd : d.Positive) (h : (d.shown.2 : ℤ) % d.shown.1 = 0) :
    .biginteger ⊑[env] .mulof d := by
  intro j ⟨hw, hj⟩
  cases hj with | biginteger => exact ⟨hw, .mulof hd (Number.whole_multipleOf rfl h)⟩

/-- A number sits below `mulof(d)` where it is a multiple of `d`. -/
theorem lit_num_le_mulof {x d : Number} (hd : d.Positive) (h : x.multipleOf d) :
    .lit (.num x) ⊑[env] .mulof d := by
  intro j ⟨hw, hj⟩
  cases hj
  exact ⟨hw, .mulof hd h⟩

/-- An address spells with `$` from the root and with `.` from a
relative start. -/
theorem Addr.text_head (a : Addr) : ∃ cs, a.text.data = '$' :: cs ∨ a.text.data = '.' :: cs := by
  obtain ⟨up, steps⟩ := a
  cases up with
  | zero => exact ⟨_, .inl rfl⟩
  | succ n => exact ⟨_, .inr rfl⟩

/-- So every spelling sits at `$` or above, and below `/`, the
character after `.`. -/
theorem Addr.dollar_le_text (a : Addr) : "$" ≤ a.text := by
  intro h
  have h' : a.text.data < ['$'] := h
  obtain ⟨cs, hd | hd⟩ := a.text_head <;> rw [hd] at h'
  · cases h' with
    | rel hc => exact absurd hc (by decide)
    | cons h'' => cases h''
  · cases h' with
    | rel hc => exact absurd hc (by decide)

theorem Addr.text_lt_slash (a : Addr) : a.text < "/" := by
  show a.text.data < ['/']
  obtain ⟨cs, hd | hd⟩ := a.text_head <;> rw [hd]
  · exact List.Lex.rel (by decide)
  · exact List.Lex.rel (by decide)

/-- A string bound admits an address by its spelling (decision 23 of
the design note's §7), so it is below `string & empty()` only where no
spelling reaches it: a lower end at `/` or above, an upper end below
`$`. -/
theorem min_str_le_anyString {t : String} (ht : "/" ≤ t) : .min (.str t) ⊑[env] .anyString := by
  intro j ⟨hw, h⟩
  cases h with
  | minStr _ => exact ⟨hw, .anyString⟩
  | minAddr h => exact (String.none_between_above (Addr.text_lt_slash _) ht h).elim

theorem max_str_le_anyString {t : String} (ht : t < "$") : .max (.str t) ⊑[env] .anyString := by
  intro j ⟨hw, h⟩
  cases h with
  | maxStr _ => exact ⟨hw, .anyString⟩
  | maxAddr h => exact (String.none_between (Addr.dollar_le_text _) h ht).elim

theorem above_str_le_anyString {t : String} (ht : "/" ≤ t) :
    .above (.str t) ⊑[env] .anyString := by
  intro j ⟨hw, h⟩
  cases h with
  | aboveStr _ => exact ⟨hw, .anyString⟩
  | aboveAddr h =>
    exact (String.none_between_above h (lt_asymm_chars (Addr.text_lt_slash _)) ht).elim

theorem beneath_str_le_anyString {t : String} (ht : t ≤ "$") :
    .beneath (.str t) ⊑[env] .anyString := by
  intro j ⟨hw, h⟩
  cases h with
  | beneathStr _ => exact ⟨hw, .anyString⟩
  | beneathAddr h => exact (String.none_between_beneath (Addr.dollar_le_text _) h ht).elim

/-- A pattern or a format that reads an address's spelling admits the
address, which `string & empty()` refuses. -/
theorem re_not_le_anyString {p : String} {a : Addr} (h : host.pattern p a.text) :
    ¬ (.re p ⊑[env] .anyString) := by
  intro hle
  have h' := (hle (.addr a) ⟨.addr, .reAddr h⟩).2
  cases h'

theorem format_not_le_anyString {g : String} {a : Addr} (h : host.format g a.text) :
    ¬ (.format g ⊑[env] .anyString) := by
  intro hle
  have h' := (hle (.addr a) ⟨.addr, .formatAddr h⟩).2
  cases h'

/-- `string` is not above a pattern that matches `""`: the reference's
"`string` admits any pattern residual" holds of a pattern only where it
refuses the empty string. -/
theorem re_not_le_string {p : String} (h : host.pattern p "") : ¬ (.re p ⊑[env] .string) := by
  intro hle
  have h' := (hle (.str "") ⟨.str, .re h⟩).2
  cases h' with | string hne => exact hne rfl

/-- The empty string is below every string in code-point order. -/
theorem String.empty_le (t : String) : "" ≤ t := by
  intro h
  have h' : t.data < [] := h
  generalize t.data = l at h'
  cases h'

/-- `max("b")` admits `""`, so `string` is not above it either. -/
theorem max_str_not_le_string (t : String) : ¬ (.max (.str t) ⊑[env] .string) := by
  intro hle
  have h' := (hle (.str "") ⟨.str, .maxStr (String.empty_le t)⟩).2
  cases h' with | string hne => exact hne rfl

/-- A lower bound at `/` or above refuses `""` and every spelling, so
`string` is above it. -/
theorem min_str_le_string {t : String} (ht : "/" ≤ t) : .min (.str t) ⊑[env] .string := by
  intro j ⟨hw, h⟩
  cases h with
  | minStr hs => exact ⟨hw, .string fun he => by subst he; exact String.none_between ht hs (by decide)⟩
  | minAddr h => exact (String.none_between_above (Addr.text_lt_slash _) ht h).elim

theorem above_str_le_string {t : String} (ht : "/" ≤ t) : .above (.str t) ⊑[env] .string := by
  intro j ⟨hw, h⟩
  cases h with
  | aboveStr hs => exact ⟨hw, .string fun he => by subst he; exact String.empty_le t hs⟩
  | aboveAddr h =>
    exact (String.none_between_above h (lt_asymm_chars (Addr.text_lt_slash _)) ht).elim

/-! ## The table: disjunction, preference and the meet -/

/-- An arm is below its disjunction. -/
theorem arm_le_or {arms : List (ℕ × Val)} {r : ℕ} {a : Val} (h : (r, a) ∈ arms) :
    a ⊑[env] .or arms :=
  fun _ hj => ⟨hj.1, .or h hj.2⟩

/-- A disjunction on the specific side is below a value exactly when
every arm is: the reference's "every specific alternative must be
admitted by A". -/
theorem or_le_iff {arms : List (ℕ × Val)} {b : Val} :
    .or arms ⊑[env] b ↔ ∀ r a, (r, a) ∈ arms → a ⊑[env] b := by
  constructor
  · intro h r a hm
    exact (arm_le_or hm).trans h
  · intro h j ⟨hw, hj⟩
    rcases admits_or_iff.1 hj with ⟨r, a, hm, ha⟩
    exact h r a hm j ⟨hw, ha⟩

/-- A value below some arm is below the disjunction: the reference's
"some general alternative must admit B", which is sufficient, and not
necessary, since two arms may admit between them what neither admits
alone. -/
theorem le_or_of_mem {a b : Val} {arms : List (ℕ × Val)} {r : ℕ} (h : a ⊑[env] b)
    (hm : (r, b) ∈ arms) : a ⊑[env] .or arms :=
  h.trans (arm_le_or hm)

/-- A preference alone is above its value and above its value's parent
type. -/
theorem le_pref (r : ℕ) (x : Val) : x ⊑[env] .pref r x :=
  fun _ hj => ⟨hj.1, .pref hj.2⟩

theorem super_le_pref (r : ℕ) (x : Val) : x.super ⊑[env] .pref r x :=
  fun _ hj => ⟨hj.1, .prefSuper hj.2⟩

/-- A preference alone compares as what it admits, `x | super(x)`: the
two are below each other. -/
theorem pref_le_or (r : ℕ) (x : Val) : .pref r x ⊑[env] .or [(r, x), (0, x.super)] := by
  intro j ⟨hw, h⟩
  refine ⟨hw, ?_⟩
  cases h with
  | pref h => exact .or (List.mem_cons_self) h
  | prefSuper h => exact .or (List.mem_cons_of_mem _ (List.mem_singleton.mpr rfl)) h

theorem or_le_pref (r : ℕ) (x : Val) : .or [(r, x), (0, x.super)] ⊑[env] .pref r x := by
  rw [or_le_iff]
  intro r' a hm
  rcases List.mem_cons.1 hm with h | h
  · cases h
    exact le_pref _ _
  · cases List.mem_singleton.1 h
    exact super_le_pref _ _

/-- Below a meet is below both sides, and back. -/
theorem le_meet_iff {a b c : Val} : c ⊑[env] .meet a b ↔ c ⊑[env] a ∧ c ⊑[env] b :=
  ⟨fun h => ⟨h.trans (meet_le_left env a b), h.trans (meet_le_right env a b)⟩,
   fun ⟨ha, hb⟩ => le_meet ha hb⟩

/-- A rider changes nothing in the order, on either side: the record it
carries is no part of what it admits (decision 14 of the design note's
§7). -/
theorem ride_le_iff {k : Rider} {v : Val} {r : Record} {b : Val} :
    .ride k v r ⊑[env] b ↔ v ⊑[env] b :=
  ⟨fun h j ⟨hw, hj⟩ => h j ⟨hw, .ride hj⟩, fun h j ⟨hw, hj⟩ => h j ⟨hw, judge_ride_iff.mp hj⟩⟩

theorem le_ride_iff {a : Val} {k : Rider} {v : Val} {r : Record} :
    a ⊑[env] .ride k v r ↔ a ⊑[env] v :=
  ⟨fun h j hj => ⟨(h j hj).1, judge_ride_iff.mp (h j hj).2⟩,
   fun h j hj => ⟨(h j hj).1, .ride (h j hj).2⟩⟩

/-! ## The table: maps and lists

The order on containers follows the members' order under the root the
members are judged under: `Le` quantifies over instances, whose root is
the instance itself, and `judge_root` carries an admission from one
root to any other. -/

/-- A value below another admits, under any root, what the first admits. -/
theorem admits_of_le {a b : Val} (h : a ⊑[env] b) {root j : Data} (hw : j.WellFormed)
    (hj : Admits env root a j) : Admits env root b j :=
  judge_root (h j ⟨hw, judge_root hj⟩).2

/-- A map on the general side with no spread is above a map on the
specific side as its keys say: each key the general side declares, the
specific side declares too, with a value below it, required where the
general side requires it; and a sealed general side has a sealed
specific side declaring no key the general side does not. The specific
side's other keys and its spread only narrow it. The reference's rule
for an optional key the specific side lacks is not here: an open
specific side admits any value at it, so it is below only a value that
admits any (#377). -/
theorem map_le {fsg fss : List (String × Bool × Val)} {sps : Option Val} {cs cg : Bool}
    (hk : ∀ k og vg, (k, og, vg) ∈ fsg →
      ∃ os vs, (k, os, vs) ∈ fss ∧ vs ⊑[env] vg ∧ (og = false → os = false))
    (hc : cg = true → cs = true ∧ ∀ k os vs, (k, os, vs) ∈ fss → ∃ og vg, (k, og, vg) ∈ fsg) :
    .map fss sps cs ⊑[env] .map fsg none cg := by
  intro j ⟨hw, hj⟩
  refine ⟨hw, ?_⟩
  cases hj with
  | map hp ha _ hcl =>
    refine .map ?_ ?_ (fun _ h => nomatch h) ?_
    · intro k og vg x hm hx
      obtain ⟨os, vs, hms, hle, _⟩ := hk k og vg hm
      have hwx : x.WellFormed := by
        cases hw with | map _ hm' => exact hm' k x (lookup_mem hx)
      exact admits_of_le hle hwx (hp k os vs x hms hx)
    · intro k og vg hm hx
      obtain ⟨os, vs, hms, _, hreq⟩ := hk k og vg hm
      cases og with
      | true => rfl
      | false =>
        have hos := ha k os vs hms hx
        rw [hreq rfl] at hos
        exact nomatch hos
    · intro hcg k x hkx
      obtain ⟨hcs, hkeys⟩ := hc hcg
      obtain ⟨os, vs, hms⟩ := hcl hcs k x hkx
      exact hkeys k os vs hms

/-- A map that requires a key is above no value that admits the empty
map: the reference's `compat_required_added`. -/
theorem not_le_map_required {a : Val} {fsg : List (String × Bool × Val)} {sp : Option Val}
    {c : Bool} {k : String} {vg : Val} (hk : (k, false, vg) ∈ fsg)
    (ha : Admits env (.map []) a (.map [])) : ¬ a ⊑[env] .map fsg sp c := by
  intro hle
  have h := (hle (.map []) ⟨.map List.nodup_nil (fun _ _ h => nomatch h), ha⟩).2
  cases h with
  | map _ hopt _ _ => exact nomatch hopt k false vg hk rfl

/-- A list on the general side with no spread is above a list on the
specific side as its positions say: each has a position below it on
the specific side, and a sealed general side has a sealed specific side
of the same length with no spread. -/
theorem list_le {ig is : List Val} {sps : Option Val} {cs cg : Bool}
    (hn : ig.length ≤ is.length)
    (hi : ∀ (i : ℕ) (vg vs : Val), ig[i]? = some vg → is[i]? = some vs → vs ⊑[env] vg)
    (hc : cg = true → cs = true ∧ sps = none ∧ is.length = ig.length) :
    .list is sps cs ⊑[env] .list ig none cg := by
  intro j ⟨hw, hj⟩
  refine ⟨hw, ?_⟩
  cases hj with
  | list hlen hcl hp _ =>
    refine .list (Nat.le_trans hn hlen) ?_ ?_ (fun _ h => nomatch h)
    · intro hcg _
      obtain ⟨hcs, hsp, heq⟩ := hc hcg
      rw [hcl hcs hsp, heq]
    · intro i vg x hig hx
      cases his : is[i]? with
      | none =>
        have hlt : ¬ ig.length ≤ i := fun hle => by
          rw [List.getElem?_eq_none_iff.2 hle] at hig
          exact nomatch hig
        exact absurd (Nat.le_trans hn (List.getElem?_eq_none_iff.1 his)) hlt
      | some vs =>
        have hwx : x.WellFormed := by
          cases hw with | list hm => exact hm x (List.mem_of_getElem? hx)
        exact admits_of_le (hi i vg vs hig his) hwx (hp i vs x his hx)

/-- A map on the general side with a spread is above a map on the
specific side as `map_le` says of its keys, and when the spread holds
every member the specific side can have: each value the specific side
declares is below the spread, and its other members are refused by a
seal or held by its own spread, itself below the general one. A specific
side open with no spread admits any member, so it is below only a
spread that admits any. Neither spread reads a member's key here. -/
theorem map_le_spread {fsg fss : List (String × Bool × Val)} {sps : Option Val} {sg : Val}
    {cs cg : Bool}
    (hk : ∀ k og vg, (k, og, vg) ∈ fsg →
      ∃ os vs, (k, os, vs) ∈ fss ∧ vs ⊑[env] vg ∧ (og = false → os = false))
    (hc : cg = true → cs = true ∧ ∀ k os vs, (k, os, vs) ∈ fss → ∃ og vg, (k, og, vg) ∈ fsg)
    (hv : ∀ k os vs, (k, os, vs) ∈ fss → vs ⊑[env] sg)
    (ho : cs = true ∨ ∃ ss, sps = some ss ∧ ss ⊑[env] sg)
    (hkg : sg.keyed = false) (hks : ∀ ss, sps = some ss → ss.keyed = false) :
    .map fss sps cs ⊑[env] .map fsg (some sg) cg := by
  intro j ⟨hw, hj⟩
  cases hj with
  | map hp ha hs hcl =>
    cases hw with
    | map hn hm =>
      refine ⟨.map hn hm, .map ?_ ?_ ?_ ?_⟩
      · intro k og vg x hm' hx
        obtain ⟨os, vs, hms, hle, _⟩ := hk k og vg hm'
        exact admits_of_le hle (hm k x (lookup_mem hx)) (hp k os vs x hms hx)
      · intro k og vg hm' hx
        obtain ⟨os, vs, hms, _, hreq⟩ := hk k og vg hm'
        cases og with
        | true => rfl
        | false =>
          have hos := ha k os vs hms hx
          rw [hreq rfl] at hos
          exact nomatch hos
      · intro s hs' k x hmem
        cases hs'
        rw [Val.atKey_of_keyed k hkg]
        cases hd : declared k fss with
        | true =>
          obtain ⟨os, vs, hms⟩ := declared_iff.1 hd
          exact admits_of_le (hv k os vs hms) (hm k x hmem)
            (hp k os vs x hms (lookup_eq_some_of_nodup hn hmem))
        | false =>
          rcases ho with hcs | ⟨ss, hsps, hle⟩
          · obtain ⟨o, v, hm'⟩ := hcl hcs k x hmem
            have hd' := declared_iff.2 ⟨o, v, hm'⟩
            rw [hd] at hd'
            exact nomatch hd'
          · have h := hs ss hsps k x hmem
            rw [Val.atKey_of_keyed k (hks ss hsps)] at h
            exact admits_of_le hle (hm k x hmem) h
      · intro hcg k x hkx
        obtain ⟨hcs, hkeys⟩ := hc hcg
        obtain ⟨os, vs, hms⟩ := hcl hcs k x hkx
        exact hkeys k os vs hms

/-- A list on the general side with a spread is above a list on the
specific side as `list_le` says of its positions, and when the spread
holds every member the specific side can have: each of its items is
below the spread, and the members past its positions are refused by a
seal with no spread or held by its own spread, itself below the general
one. The general side's own seal asks nothing here: beside a spread it
fixes no length, so `close([integer, &: integer])` and
`[integer, &: integer]` admit the same lists. Neither spread reads an
element's position here. -/
theorem list_le_spread {ig is : List Val} {sps : Option Val} {sg : Val} {cs cg : Bool}
    (hn : ig.length ≤ is.length)
    (hi : ∀ (i : ℕ) (vg vs : Val), ig[i]? = some vg → is[i]? = some vs → vs ⊑[env] vg)
    (hv : ∀ v, v ∈ is → v ⊑[env] sg)
    (ho : (cs = true ∧ sps = none) ∨ ∃ ss, sps = some ss ∧ ss ⊑[env] sg)
    (hkg : sg.keyed = false) (hks : ∀ ss, sps = some ss → ss.keyed = false) :
    .list is sps cs ⊑[env] .list ig (some sg) cg := by
  intro j ⟨hw, hj⟩
  cases hj with
  | list hlen hcl hp hs =>
    cases hw with
    | list hm =>
      refine ⟨.list hm, .list (Nat.le_trans hn hlen) ?_ ?_ ?_⟩
      · intro _ h
        exact nomatch h
      · intro i vg x hig hx
        cases his : is[i]? with
        | none =>
          have hlt : ¬ ig.length ≤ i := fun hle => by
            rw [List.getElem?_eq_none_iff.2 hle] at hig
            exact nomatch hig
          exact absurd (Nat.le_trans hn (List.getElem?_eq_none_iff.1 his)) hlt
        | some vs =>
          exact admits_of_le (hi i vg vs hig his) (hm x (List.mem_of_getElem? hx)) (hp i vs x his hx)
      · intro s hs' k x hkx
        cases hs'
        rw [Val.atKey_of_keyed k hkg]
        have hx := mem_namedItems hkx
        rcases ho with ⟨hcs, hsp⟩ | ⟨ss, hsps, hle⟩
        · obtain ⟨i, hi'⟩ := List.mem_iff_getElem?.1 hx
          cases his : is[i]? with
          | none =>
            have hle := List.getElem?_eq_none_iff.1 his
            rw [List.getElem?_eq_none_iff.2 (hcl hcs hsp ▸ hle)] at hi'
            exact nomatch hi'
          | some vs =>
            exact admits_of_le (hv vs (List.mem_of_getElem? his)) (hm x hx) (hp i vs x his hi')
        · have h := hs ss hsps k x hkx
          rw [Val.atKey_of_keyed k (hks ss hsps)] at h
          exact admits_of_le hle (hm x hx) h

/-! ## The table: the constraint algebra

The reference's second table, "Subsumption" under the constraints,
orders the residuals among themselves: an interval contains another,
`neq` of fewer values is more general, `len` follows its count, and a
concrete scalar is below a bound that admits it. -/

theorem Number.le_refl (x : Number) : x.le x := Int.le_refl _

theorem String.le_refl (t : String) : t ≤ t := fun h => lt_asymm_chars h h

theorem String.le_trans {a b c : String} (h₁ : a ≤ b) (h₂ : b ≤ c) : a ≤ c := by
  intro hca
  rcases lt_total_chars a.data b.data with hab | hab | hab
  · exact h₂ (lt_trans_chars hca hab)
  · exact h₂ (show c.data < b.data from hab ▸ hca)
  · exact h₁ hab

/-- A closed lower bound is below another exactly when its end is at or
above the other's: `min(3) ⊑ min(0)`. -/
theorem min_le_min_iff (n m : Number) : .min (.num n) ⊑[env] .min (.num m) ↔ m.le n := by
  constructor
  · intro h
    have h' := (h (.num n) ⟨.num, .min (Number.le_refl n)⟩).2
    cases h' with | min h' => exact h'
  · intro hle j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj with | min h' => exact .min (Number.le_trans hle h')

theorem max_le_max_iff (n m : Number) : .max (.num n) ⊑[env] .max (.num m) ↔ n.le m := by
  constructor
  · intro h
    have h' := (h (.num n) ⟨.num, .max (Number.le_refl n)⟩).2
    cases h' with | max h' => exact h'
  · intro hle j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj with | max h' => exact .max (Number.le_trans h' hle)

theorem above_le_above_of_le {n m : Number} (h : m.le n) :
    .above (.num n) ⊑[env] .above (.num m) := by
  intro j ⟨hw, hj⟩
  refine ⟨hw, ?_⟩
  cases hj with | above h' => exact .above (Number.lt_of_le_of_lt h h')

theorem beneath_le_beneath_of_le {n m : Number} (h : n.le m) :
    .beneath (.num n) ⊑[env] .beneath (.num m) := by
  intro j ⟨hw, hj⟩
  refine ⟨hw, ?_⟩
  cases hj with | beneath h' => exact .beneath (Number.lt_of_lt_of_le h' h)

/-- A closed bound is below a strict one exactly when its end lies
strictly inside: `min(3) ⊑ above(2)`. -/
theorem min_le_above_iff (n m : Number) : .min (.num n) ⊑[env] .above (.num m) ↔ m.lt n := by
  constructor
  · intro h
    have h' := (h (.num n) ⟨.num, .min (Number.le_refl n)⟩).2
    cases h' with | above h' => exact h'
  · intro hlt j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj with | min h' => exact .above (Number.lt_of_lt_of_le hlt h')

theorem max_le_beneath_iff (n m : Number) : .max (.num n) ⊑[env] .beneath (.num m) ↔ n.lt m := by
  constructor
  · intro h
    have h' := (h (.num n) ⟨.num, .max (Number.le_refl n)⟩).2
    cases h' with | beneath h' => exact h'
  · intro hlt j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj with | max h' => exact .beneath (Number.lt_of_le_of_lt h' hlt)

/-- A strict bound is below a closed one whose end is at or inside it:
`above_le_min` with the ends apart. -/
theorem above_le_min_of_le {n m : Number} (h : m.le n) : .above (.num n) ⊑[env] .min (.num m) := by
  intro j ⟨hw, hj⟩
  refine ⟨hw, ?_⟩
  cases hj with | above h' => exact .min (Number.le_of_lt (Number.lt_of_le_of_lt h h'))

theorem beneath_le_max_of_le {n m : Number} (h : n.le m) :
    .beneath (.num n) ⊑[env] .max (.num m) := by
  intro j ⟨hw, hj⟩
  refine ⟨hw, ?_⟩
  cases hj with | beneath h' => exact .max (Number.le_of_lt (Number.lt_of_lt_of_le h' h))

/-- A concrete number is below a bound exactly when the bound admits
it: the reference's membership rule. -/
theorem lit_le_min_iff (x n : Number) : .lit (.num x) ⊑[env] .min (.num n) ↔ n.le x := by
  constructor
  · intro h
    have h' := (h (.num x) ⟨.num, .num⟩).2
    cases h' with | min h' => exact h'
  · intro hle j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj
    exact .min hle

theorem lit_le_max_iff (x n : Number) : .lit (.num x) ⊑[env] .max (.num n) ↔ x.le n := by
  constructor
  · intro h
    have h' := (h (.num x) ⟨.num, .num⟩).2
    cases h' with | max h' => exact h'
  · intro hle j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj
    exact .max hle

theorem lit_le_above_iff (x n : Number) : .lit (.num x) ⊑[env] .above (.num n) ↔ n.lt x := by
  constructor
  · intro h
    have h' := (h (.num x) ⟨.num, .num⟩).2
    cases h' with | above h' => exact h'
  · intro hlt j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj
    exact .above hlt

theorem lit_le_beneath_iff (x n : Number) : .lit (.num x) ⊑[env] .beneath (.num n) ↔ x.lt n := by
  constructor
  · intro h
    have h' := (h (.num x) ⟨.num, .num⟩).2
    cases h' with | beneath h' => exact h'
  · intro hlt j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj
    exact .beneath hlt

/-- The same for the bounds on strings, in code-point order. -/
theorem min_str_le_min_iff (t u : String) : .min (.str t) ⊑[env] .min (.str u) ↔ u ≤ t := by
  constructor
  · intro h
    have h' := (h (.str t) ⟨.str, .minStr (String.le_refl t)⟩).2
    cases h' with | minStr h' => exact h'
  · intro hle j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj with
    | minStr h' => exact .minStr (String.le_trans hle h')
    | minAddr h' => exact .minAddr (String.le_trans hle h')

theorem max_str_le_max_iff (t u : String) : .max (.str t) ⊑[env] .max (.str u) ↔ t ≤ u := by
  constructor
  · intro h
    have h' := (h (.str t) ⟨.str, .maxStr (String.le_refl t)⟩).2
    cases h' with | maxStr h' => exact h'
  · intro hle j ⟨hw, hj⟩
    refine ⟨hw, ?_⟩
    cases hj with
    | maxStr h' => exact .maxStr (String.le_trans h' hle)
    | maxAddr h' => exact .maxAddr (String.le_trans h' hle)

/-- Excluding fewer values is more general: `neq(1) ⊒ neq(1, 2)`. -/
theorem neq_le_neq {S T : List Bound} (h : ∀ v, v ∈ S → v ∈ T) : .neq T ⊑[env] .neq S := by
  intro j ⟨hw, hj⟩
  refine ⟨hw, ?_⟩
  cases hj with
  | neq hT => exact .neq fun v hv => hT v (h v hv)
  | neqStr hT => exact .neqStr fun v hv => hT v (h v hv)
  | neqTyped hT => exact .neqTyped fun v hv => hT v (h v hv)

/-- `len` follows its count: the reference's row reuses the table over
the integers, where the general count is in `len`'s domain at all. -/
theorem len_le_len {c d : Val} (hc : c.unsized = false) (h : d ⊑[env] c) :
    .len d ⊑[env] .len c := by
  intro j ⟨hw, hj⟩
  refine ⟨hw, ?_⟩
  cases hj with
  | len hil _ hsz hd => exact .len hil hc hsz (admits_of_le h .num hd)

/-- A literal is below a `len` whose count admits its size, as `len(5)`
is above `"hello"` and `bytes("aGVsbG8=")`, five bytes. -/
theorem lit_le_len {x : Scalar} {c : Val} {n : ℕ} (hil : IntegerLeaf n) (hc : c.unsized = false)
    (hsz : x.data.size = some n) (h : .lit (.num (.integer ⟨n, hil⟩)) ⊑[env] c) : .lit x ⊑[env] .len c := by
  intro j ⟨hw, hj⟩
  refine ⟨hw, ?_⟩
  cases hj <;> exact .len hil hc hsz (admits_of_le h .num .num)

/-! ## The table: a scalar type

A scalar type's kind is above each of its values and each of its
bounds, since a bound implies the kind. A value is below a bound that
admits it, a bound below a bound whose interval holds its own, and a
value below only itself (`lit_le_lit_iff`), so the kind is below no
value. -/

theorem lit_typed_le_typedKind (t : ScalarType) (s : String) : .lit (.typed t s) ⊑[env] .typedKind t := by
  intro j ⟨hw, h⟩
  cases h
  exact ⟨hw, .typedKind⟩

theorem min_typed_le_typedKind (t : ScalarType) (b : String) : .min (.typed t b) ⊑[env] .typedKind t := by
  intro j ⟨hw, h⟩
  cases h with | minTyped _ => exact ⟨hw, .typedKind⟩

theorem max_typed_le_typedKind (t : ScalarType) (b : String) : .max (.typed t b) ⊑[env] .typedKind t := by
  intro j ⟨hw, h⟩
  cases h with | maxTyped _ => exact ⟨hw, .typedKind⟩

theorem above_typed_le_typedKind (t : ScalarType) (b : String) :
    .above (.typed t b) ⊑[env] .typedKind t := by
  intro j ⟨hw, h⟩
  cases h with | aboveTyped _ => exact ⟨hw, .typedKind⟩

theorem beneath_typed_le_typedKind (t : ScalarType) (b : String) :
    .beneath (.typed t b) ⊑[env] .typedKind t := by
  intro j ⟨hw, h⟩
  cases h with | beneathTyped _ => exact ⟨hw, .typedKind⟩

/-- A bound's admission is monotone in its type's order on values: a
lower bound that admits a value admits every value above it, and an
upper bound every value below it. It is not in the total preorder alone:
`min(duration("P30D"))` admits `P31D` and not `P1M1D`, which is longer
by mean length but not from every start. -/
theorem admits_min_typed_mono {root : Data} {t : ScalarType} {b x y : String}
    (hx : Admits env root (.min (.typed t b)) (.typed t x)) (h : t.le x y = true) :
    Admits env root (.min (.typed t b)) (.typed t y) := by
  cases hx with | minTyped h' => exact .minTyped (t.le_trans h' h)

theorem admits_above_typed_mono {root : Data} {t : ScalarType} {b x y : String}
    (hx : Admits env root (.above (.typed t b)) (.typed t x)) (h : t.le x y = true) :
    Admits env root (.above (.typed t b)) (.typed t y) := by
  cases hx with
  | aboveTyped h' => exact .aboveTyped (t.lt_of_lt_of_le h' h)

theorem admits_max_typed_anti {root : Data} {t : ScalarType} {b x y : String}
    (hy : Admits env root (.max (.typed t b)) (.typed t y)) (h : t.le x y = true) :
    Admits env root (.max (.typed t b)) (.typed t x) := by
  cases hy with | maxTyped h' => exact .maxTyped (t.le_trans h h')

theorem admits_beneath_typed_anti {root : Data} {t : ScalarType} {b x y : String}
    (hy : Admits env root (.beneath (.typed t b)) (.typed t y)) (h : t.le x y = true) :
    Admits env root (.beneath (.typed t b)) (.typed t x) := by
  cases hy with
  | beneathTyped h' => exact .beneathTyped (t.lt_of_le_of_lt h h')

/-- The kind admits a second text beside any one value's, so it is
below none of them. -/
theorem typedKind_not_le_lit (t : ScalarType) (s : String) : ¬ (.typedKind t ⊑[env] .lit (.typed t s)) := by
  intro h
  have hw : ∀ w, w ≠ s → False := fun w hne => by
    have e := admits_lit_iff.mp (h (.typed t w) ⟨.typed, .typedKind⟩).2
    cases e
    exact hne rfl
  by_cases hs : s = "0"
  · exact hw "1" (by rw [hs]; decide)
  · exact hw "0" (Ne.symm hs)

/-- A value is below a bound exactly when the bound admits it, in its
type's order. -/
theorem lit_typed_le_min_iff (t : ScalarType) (x b : String) :
    .lit (.typed t x) ⊑[env] .min (.typed t b) ↔ t.le b x = true := by
  constructor
  · intro h
    have h' := (h (.typed t x) ⟨.typed, .typed⟩).2
    cases h' with | minTyped h' => exact h'
  · intro hle j ⟨hw, hj⟩
    cases hj
    exact ⟨hw, .minTyped hle⟩

theorem lit_typed_le_max_iff (t : ScalarType) (x b : String) :
    .lit (.typed t x) ⊑[env] .max (.typed t b) ↔ t.le x b = true := by
  constructor
  · intro h
    have h' := (h (.typed t x) ⟨.typed, .typed⟩).2
    cases h' with | maxTyped h' => exact h'
  · intro hle j ⟨hw, hj⟩
    cases hj
    exact ⟨hw, .maxTyped hle⟩

theorem lit_typed_le_above_iff (t : ScalarType) (x b : String) :
    .lit (.typed t x) ⊑[env] .above (.typed t b) ↔ t.lt b x = true := by
  constructor
  · intro h
    have h' := (h (.typed t x) ⟨.typed, .typed⟩).2
    cases h' with | aboveTyped h' => exact h'
  · intro hlt j ⟨hw, hj⟩
    cases hj
    exact ⟨hw, .aboveTyped hlt⟩

theorem lit_typed_le_beneath_iff (t : ScalarType) (x b : String) :
    .lit (.typed t x) ⊑[env] .beneath (.typed t b) ↔ t.lt x b = true := by
  constructor
  · intro h
    have h' := (h (.typed t x) ⟨.typed, .typed⟩).2
    cases h' with | beneathTyped h' => exact h'
  · intro hlt j ⟨hw, hj⟩
    cases hj
    exact ⟨hw, .beneathTyped hlt⟩

/-- A bound is below another of its type whose interval holds its own:
`min(semver("2.0.0")) ⊑ min(semver("1.0.0"))`. -/
theorem min_typed_le_min_iff (t : ScalarType) (a b : String) :
    .min (.typed t a) ⊑[env] .min (.typed t b) ↔ t.le b a = true := by
  constructor
  · intro h
    have h' := (h (.typed t a) ⟨.typed, .minTyped (t.le_refl a)⟩).2
    cases h' with | minTyped h' => exact h'
  · intro hle j ⟨hw, hj⟩
    cases hj with | minTyped h' => exact ⟨hw, .minTyped (t.le_trans hle h')⟩

theorem max_typed_le_max_iff (t : ScalarType) (a b : String) :
    .max (.typed t a) ⊑[env] .max (.typed t b) ↔ t.le a b = true := by
  constructor
  · intro h
    have h' := (h (.typed t a) ⟨.typed, .maxTyped (t.le_refl a)⟩).2
    cases h' with | maxTyped h' => exact h'
  · intro hle j ⟨hw, hj⟩
    cases hj with | maxTyped h' => exact ⟨hw, .maxTyped (t.le_trans h' hle)⟩

/-- A strict bound is below another of its type whose end is at or
outside its own, and of two ends the order places, only then. -/
theorem above_typed_le_above_of_le {t : ScalarType} {a b : String} (hle : t.le b a = true) :
    .above (.typed t a) ⊑[env] .above (.typed t b) := by
  intro j ⟨hw, hj⟩
  cases hj with
  | aboveTyped h' => exact ⟨hw, .aboveTyped (t.lt_of_le_of_lt hle h')⟩

theorem beneath_typed_le_beneath_of_le {t : ScalarType} {a b : String} (hle : t.le a b = true) :
    .beneath (.typed t a) ⊑[env] .beneath (.typed t b) := by
  intro j ⟨hw, hj⟩
  cases hj with
  | beneathTyped h' => exact ⟨hw, .beneathTyped (t.lt_of_lt_of_le h' hle)⟩

theorem above_typed_le_above_iff (t : ScalarType) (a b : String) (hp : t.placed a b = true) :
    .above (.typed t a) ⊑[env] .above (.typed t b) ↔ t.le b a = true := by
  refine ⟨fun h => ?_, above_typed_le_above_of_le⟩
  cases hba : t.le b a with
  | true => rfl
  | false =>
    have h' := (h (.typed t b) ⟨.typed, .aboveTyped (t.lt_of_not_le hp hba)⟩).2
    cases h' with | aboveTyped h' => rw [t.lt_irrefl] at h'; exact nomatch h'

theorem beneath_typed_le_beneath_iff (t : ScalarType) (a b : String) (hp : t.placed a b = true) :
    .beneath (.typed t a) ⊑[env] .beneath (.typed t b) ↔ t.le a b = true := by
  refine ⟨fun h => ?_, beneath_typed_le_beneath_of_le⟩
  cases hab : t.le a b with
  | true => rfl
  | false =>
    have hp' : t.placed b a = true := by rw [t.placed_symm]; exact hp
    have h' := (h (.typed t b) ⟨.typed, .beneathTyped (t.lt_of_not_le hp' hab)⟩).2
    cases h' with | beneathTyped h' => rw [t.lt_irrefl] at h'; exact nomatch h'

/-- A closed bound is below a strict one exactly when its end lies
strictly inside. -/
theorem min_typed_le_above_iff (t : ScalarType) (a b : String) :
    .min (.typed t a) ⊑[env] .above (.typed t b) ↔ t.lt b a = true := by
  constructor
  · intro h
    have h' := (h (.typed t a) ⟨.typed, .minTyped (t.le_refl a)⟩).2
    cases h' with | aboveTyped h' => exact h'
  · intro hlt j ⟨hw, hj⟩
    cases hj with
    | minTyped h' => exact ⟨hw, .aboveTyped (t.lt_of_lt_of_le hlt h')⟩

theorem max_typed_le_beneath_iff (t : ScalarType) (a b : String) :
    .max (.typed t a) ⊑[env] .beneath (.typed t b) ↔ t.lt a b = true := by
  constructor
  · intro h
    have h' := (h (.typed t a) ⟨.typed, .maxTyped (t.le_refl a)⟩).2
    cases h' with | beneathTyped h' => exact h'
  · intro hlt j ⟨hw, hj⟩
    cases hj with
    | maxTyped h' => exact ⟨hw, .beneathTyped (t.lt_of_le_of_lt h' hlt)⟩

/-- A strict bound is below a closed one whose end is at or inside it. -/
theorem above_typed_le_min_of_le {t : ScalarType} {a b : String} (h : t.le b a = true) :
    .above (.typed t a) ⊑[env] .min (.typed t b) := by
  intro j ⟨hw, hj⟩
  cases hj with
  | aboveTyped h' => exact ⟨hw, .minTyped (t.le_trans h (t.le_of_lt h'))⟩

theorem beneath_typed_le_max_of_le {t : ScalarType} {a b : String} (h : t.le a b = true) :
    .beneath (.typed t a) ⊑[env] .max (.typed t b) := by
  intro j ⟨hw, hj⟩
  cases hj with
  | beneathTyped h' => exact ⟨hw, .maxTyped (t.le_trans (t.le_of_lt h') h)⟩

/-! ## Deciding the order on the scalars

`leDecF` answers with a proof where a theorem above puts `a` below `b`,
by the forms of the scalars and the connectives: the ends, the kinds,
the literals, the residuals under the kinds that cover their domains,
disjunction, preference and the meet. Where it answers `none` it says
nothing: two containers, or two bounds, it leaves undecided, and a
refutation comes from an instance that tells the two apart,
`not_le_of_witness`. It is sound by construction, since what it
returns is the proof, and it is no part of the contract: an engine may
decide more. -/

/-- Every arm of a disjunction below `b`, found arm by arm. -/
def armsAllDec (dec : (a b : Val) → Option (PLift (a ⊑[env] b))) (b : Val) :
    (arms : List (ℕ × Val)) → Option (PLift (∀ r a, (r, a) ∈ arms → a ⊑[env] b))
  | [] => some ⟨fun _ _ h => absurd h (List.not_mem_nil)⟩
  | (_, x) :: rest =>
    match dec x b, armsAllDec dec b rest with
    | some ⟨h⟩, some ⟨hs⟩ => some ⟨fun r' a hm => by
        rcases List.mem_cons.1 hm with h' | h'
        · cases h'
          exact h
        · exact hs r' a h'⟩
    | _, _ => none

/-- Some arm of a disjunction above `a`, found arm by arm; `hsub` keeps
the arms seen so far inside the whole disjunction. -/
def armsAnyDec (dec : (a b : Val) → Option (PLift (a ⊑[env] b))) (a : Val)
    (arms₀ : List (ℕ × Val)) :
    (arms : List (ℕ × Val)) → (∀ p, p ∈ arms → p ∈ arms₀) → Option (PLift (a ⊑[env] .or arms₀))
  | [], _ => none
  | p :: rest, hsub =>
    match dec a p.2 with
    | some ⟨h⟩ => some ⟨le_or_of_mem h (hsub p (List.mem_cons_self))⟩
    | none => armsAnyDec dec a arms₀ rest fun q hq => hsub q (List.mem_cons_of_mem _ hq)

/-- Each key the general side declares, found on the specific side with a
value below it, required where the general side requires it. -/
def fieldsDec (dec : (a b : Val) → Option (PLift (a ⊑[env] b))) (fss : List (String × Bool × Val)) :
    (fsg : List (String × Bool × Val)) →
      Option (PLift (∀ k og vg, (k, og, vg) ∈ fsg →
        ∃ os vs, (k, os, vs) ∈ fss ∧ vs ⊑[env] vg ∧ (og = false → os = false)))
  | [] => some ⟨fun _ _ _ h => absurd h (List.not_mem_nil)⟩
  | (k, og, vg) :: rest =>
    match hf : fss.find? (fun f => f.1 == k) with
    | none => none
    | some (k', os, vs) =>
      if hreq : og = false → os = false then
        match dec vs vg, fieldsDec dec fss rest with
        | some ⟨h⟩, some ⟨hs⟩ => some ⟨fun k₁ o₁ v₁ hm => by
            rcases List.mem_cons.1 hm with h' | h'
            · cases h'
              have hk : k' = k := by simpa using List.find?_some hf
              subst hk
              exact ⟨os, vs, List.mem_of_find?_eq_some hf, h, hreq⟩
            · exact hs k₁ o₁ v₁ h'⟩
        | _, _ => none
      else none

/-- Each key the specific side declares, declared by the general side
too: what a sealed general side asks of a sealed specific side. -/
def keysDec (fsg : List (String × Bool × Val)) :
    (fss : List (String × Bool × Val)) →
      Option (PLift (∀ k os vs, (k, os, vs) ∈ fss → ∃ og vg, (k, og, vg) ∈ fsg))
  | [] => some ⟨fun _ _ _ h => absurd h (List.not_mem_nil)⟩
  | (k, _, _) :: rest =>
    match hf : fsg.find? (fun f => f.1 == k), keysDec fsg rest with
    | some (k', og, vg), some ⟨hs⟩ => some ⟨fun k₁ o₁ v₁ hm => by
        rcases List.mem_cons.1 hm with h' | h'
        · cases h'
          have hk : k' = k := by simpa using List.find?_some hf
          subst hk
          exact ⟨og, vg, List.mem_of_find?_eq_some hf⟩
        · exact hs k₁ o₁ v₁ h'⟩
    | _, _ => none

/-- Each position of the general side with the specific side's position
below it. -/
def itemsDec (dec : (a b : Val) → Option (PLift (a ⊑[env] b))) :
    (ig is : List Val) →
      Option (PLift (∀ (i : ℕ) (vg vs : Val), ig[i]? = some vg → is[i]? = some vs → vs ⊑[env] vg))
  | [], _ => some ⟨fun _ _ _ h => by simp at h⟩
  | _ :: _, [] => some ⟨fun _ _ _ _ h => by simp at h⟩
  | vg :: ig', vs :: is' =>
    match dec vs vg, itemsDec dec ig' is' with
    | some ⟨h⟩, some ⟨hs⟩ => some ⟨fun i vg' vs' hig his => by
        cases i with
        | zero =>
          simp at hig his
          subst hig
          subst his
          exact h
        | succ i => exact hs i vg' vs' (by simpa using hig) (by simpa using his)⟩
    | _, _ => none

/-- Every declared value of a map below one term, found value by value. -/
def valuesDec (dec : (a b : Val) → Option (PLift (a ⊑[env] b))) (sg : Val) :
    (fss : List (String × Bool × Val)) →
      Option (PLift (∀ k os vs, (k, os, vs) ∈ fss → vs ⊑[env] sg))
  | [] => some ⟨fun _ _ _ h => absurd h (List.not_mem_nil)⟩
  | (_, _, vs) :: rest =>
    match dec vs sg, valuesDec dec sg rest with
    | some ⟨h⟩, some ⟨hs⟩ => some ⟨fun k₁ o₁ v₁ hm => by
        rcases List.mem_cons.1 hm with h' | h'
        · cases h'
          exact h
        · exact hs k₁ o₁ v₁ h'⟩
    | _, _ => none

/-- Every item of a list below one term, found item by item. -/
def itemsAllDec (dec : (a b : Val) → Option (PLift (a ⊑[env] b))) (sg : Val) :
    (is : List Val) → Option (PLift (∀ v, v ∈ is → v ⊑[env] sg))
  | [] => some ⟨fun _ h => absurd h (List.not_mem_nil)⟩
  | v :: rest =>
    match dec v sg, itemsAllDec dec sg rest with
    | some ⟨h⟩, some ⟨hs⟩ => some ⟨fun v' hm => by
        rcases List.mem_cons.1 hm with h' | h'
        · subst h'
          exact h
        · exact hs v' h'⟩
    | _, _ => none

/-- Whether the specific side's other members are covered: a seal refuses
them, or its own spread holds them and sits below the general spread. -/
def coverDec (dec : (a b : Val) → Option (PLift (a ⊑[env] b))) (sg : Val) (sps : Option Val)
    (cs : Bool) : Option (PLift (cs = true ∨ ∃ ss, sps = some ss ∧ ss ⊑[env] sg)) :=
  match cs with
  | true => some ⟨.inl rfl⟩
  | false =>
    match sps with
    | none => none
    | some ss =>
      match dec ss sg with
      | some ⟨h⟩ => some ⟨.inr ⟨ss, rfl, h⟩⟩
      | none => none

/-- A spread that reads no key, as `Option.any` reads it. -/
theorem spreads_unkeyed {sps : Option Val} (h : sps.any Val.keyed = false) :
    ∀ ss, sps = some ss → ss.keyed = false := by
  intro ss hs
  subst hs
  simpa using h

/-- `a` below `b`, with the proof, where the forms decide it in `n`
steps; the connectives first, the right side's meet and disjunction
before the left side's, since below a meet is below both sides and
below a disjunction is below some arm; then two maps and two lists
whose general side has no spread, by `map_le` and `list_le`; then two
bounds, a literal under a bound, two `neq` and two `len`, by the
constraint algebra's rows; then the scalars, a whole number under
`mulof`, and two patterns, formats or grammars written alike; then a
scalar type's kind over its values and bounds, and its bounds and
values among themselves in its order. -/
def leDecF (env : Env) : ℕ → (a b : Val) → Option (PLift (a ⊑[env] b))
  | 0, _, _ => none
  | n + 1, a, b =>
    match a, b with
    | _, .any => some ⟨le_any env _⟩
    | .nil, _ => some ⟨nil_le env _⟩
    | .ride k .nil r, _ => some ⟨ride_nil_le env k r _⟩
    | a, .meet b₁ b₂ =>
      match leDecF env n a b₁, leDecF env n a b₂ with
      | some ⟨h₁⟩, some ⟨h₂⟩ => some ⟨le_meet h₁ h₂⟩
      | _, _ => none
    | .meet a₁ a₂, b =>
      match leDecF env n a₁ b with
      | some ⟨h⟩ => some ⟨(meet_le_left env a₁ a₂).trans h⟩
      | none =>
        match leDecF env n a₂ b with
        | some ⟨h⟩ => some ⟨(meet_le_right env a₁ a₂).trans h⟩
        | none => none
    | .or arms, b =>
      match armsAllDec (leDecF env n) b arms with
      | some ⟨h⟩ => some ⟨or_le_iff.2 h⟩
      | none => none
    | a, .or arms => armsAnyDec (leDecF env n) a arms arms fun _ h => h
    | .pref r x, b =>
      match leDecF env n x b, leDecF env n x.super b with
      | some ⟨h₁⟩, some ⟨h₂⟩ => some ⟨(pref_le_or r x).trans (or_le_iff.2 fun r' a hm => by
          rcases List.mem_cons.1 hm with h' | h'
          · cases h'
            exact h₁
          · cases List.mem_singleton.1 h'
            exact h₂)⟩
      | _, _ => none
    | a, .pref r x =>
      match leDecF env n a x with
      | some ⟨h⟩ => some ⟨h.trans (le_pref r x)⟩
      | none =>
        match leDecF env n a x.super with
        | some ⟨h⟩ => some ⟨h.trans (super_le_pref r x)⟩
        | none => none
    | .map fss sps cs, .map fsg none cg =>
      match fieldsDec (leDecF env n) fss fsg with
      | none => none
      | some ⟨hk⟩ =>
        match cg with
        | false => some ⟨map_le hk fun h => nomatch h⟩
        | true =>
          match cs with
          | false => none
          | true =>
            match keysDec fsg fss with
            | some ⟨hkeys⟩ => some ⟨map_le hk fun _ => ⟨rfl, hkeys⟩⟩
            | none => none
    | .map fss sps cs, .map fsg (some sg) cg =>
      if hkg : sg.keyed = false then
        if hks : (sps.any Val.keyed) = false then
          match fieldsDec (leDecF env n) fss fsg, valuesDec (leDecF env n) sg fss,
              coverDec (leDecF env n) sg sps cs with
          | some ⟨hk⟩, some ⟨hv⟩, some ⟨ho⟩ =>
            match cg with
            | false => some ⟨map_le_spread hk (fun h => nomatch h) hv ho hkg (spreads_unkeyed hks)⟩
            | true =>
              match cs with
              | false => none
              | true =>
                match keysDec fsg fss with
                | some ⟨hkeys⟩ =>
                  some ⟨map_le_spread hk (fun _ => ⟨rfl, hkeys⟩) hv ho hkg (spreads_unkeyed hks)⟩
                | none => none
          | _, _, _ => none
        else none
      else none
    | .list is sps cs, .list ig none cg =>
      if hn : ig.length ≤ is.length then
        match itemsDec (leDecF env n) ig is with
        | none => none
        | some ⟨hi⟩ =>
          match cg with
          | false => some ⟨list_le hn hi fun h => nomatch h⟩
          | true =>
            match cs, sps with
            | true, none =>
              if heq : is.length = ig.length then some ⟨list_le hn hi fun _ => ⟨rfl, rfl, heq⟩⟩
              else none
            | _, _ => none
      else none
    | .list is sps cs, .list ig (some sg) _ =>
      if hn : ig.length ≤ is.length then
        if hkg : sg.keyed = false then
          if hks : (sps.any Val.keyed) = false then
            match itemsDec (leDecF env n) ig is, itemsAllDec (leDecF env n) sg is with
            | some ⟨hi⟩, some ⟨hv⟩ =>
              match cs, sps, hks with
              | true, none, _ => some ⟨list_le_spread hn hi hv (.inl ⟨rfl, rfl⟩) hkg (fun _ h => nomatch h)⟩
              | _, some ss, hks =>
                match leDecF env n ss sg with
                | some ⟨hle⟩ =>
                  some ⟨list_le_spread hn hi hv (.inr ⟨ss, rfl, hle⟩) hkg (spreads_unkeyed hks)⟩
                | none => none
              | false, none, _ => none
            | _, _ => none
          else none
        else none
      else none
    | .min (.num k), .min (.num m) => if h : m.le k then some ⟨(min_le_min_iff k m).2 h⟩ else none
    | .max (.num k), .max (.num m) => if h : k.le m then some ⟨(max_le_max_iff k m).2 h⟩ else none
    | .above (.num k), .above (.num m) => if h : m.le k then some ⟨above_le_above_of_le h⟩ else none
    | .beneath (.num k), .beneath (.num m) =>
      if h : k.le m then some ⟨beneath_le_beneath_of_le h⟩ else none
    | .min (.num k), .above (.num m) => if h : m.lt k then some ⟨(min_le_above_iff k m).2 h⟩ else none
    | .max (.num k), .beneath (.num m) =>
      if h : k.lt m then some ⟨(max_le_beneath_iff k m).2 h⟩ else none
    | .above (.num k), .min (.num m) => if h : m.le k then some ⟨above_le_min_of_le h⟩ else none
    | .beneath (.num k), .max (.num m) => if h : k.le m then some ⟨beneath_le_max_of_le h⟩ else none
    | .lit (.num x), .min (.num k) => if h : k.le x then some ⟨(lit_le_min_iff x k).2 h⟩ else none
    | .lit (.num x), .max (.num k) => if h : x.le k then some ⟨(lit_le_max_iff x k).2 h⟩ else none
    | .lit (.num x), .above (.num k) => if h : k.lt x then some ⟨(lit_le_above_iff x k).2 h⟩ else none
    | .lit (.num x), .beneath (.num k) =>
      if h : x.lt k then some ⟨(lit_le_beneath_iff x k).2 h⟩ else none
    | .min (.str t), .min (.str u) => if h : u ≤ t then some ⟨(min_str_le_min_iff t u).2 h⟩ else none
    | .max (.str t), .max (.str u) => if h : t ≤ u then some ⟨(max_str_le_max_iff t u).2 h⟩ else none
    | .neq T, .neq S => if h : ∀ v, v ∈ S → v ∈ T then some ⟨neq_le_neq h⟩ else none
    | .len d, .len c =>
      if hc : c.unsized = false then
        match leDecF env n d c with
        | some ⟨h⟩ => some ⟨len_le_len hc h⟩
        | none => none
      else none
    | .lit x, .len c =>
      match hs : x.data.size with
      | some k =>
        if hil : IntegerLeaf k then
          if hc : c.unsized = false then
            match leDecF env n (.lit (.num (.integer ⟨k, hil⟩))) c with
            | some ⟨h⟩ => some ⟨lit_le_len hil hc hs h⟩
            | none => none
          else none
        else none
      | none => none
    | .integer, .integer | .float, .float | .biginteger, .biginteger | .bigdecimal, .bigdecimal
    | .number, .number | .string, .string | .anyString, .anyString | .boolean, .boolean
    | .mapKind, .mapKind | .listKind, .listKind | .pathKind, .pathKind =>
      some ⟨Le.refl env _⟩
    | .addr b, .addr a => if h : a.Opens b then some ⟨addr_le_addr h⟩ else none
    | .addr a, .pathKind => some ⟨addr_le_pathKind a⟩
    | .map fs sp cl, .mapKind => some ⟨map_le_mapKind fs sp cl⟩
    | .list is sp cl, .listKind => some ⟨list_le_listKind is sp cl⟩
    | .mapKind, .map [] none false => some ⟨mapKind_le_open_map⟩
    | .listKind, .list [] none false => some ⟨listKind_le_open_list⟩
    | .integer, .number => some ⟨leaf_le_number .integer⟩
    | .float, .number => some ⟨leaf_le_number .float⟩
    | .biginteger, .number => some ⟨leaf_le_number .biginteger⟩
    | .bigdecimal, .number => some ⟨leaf_le_number .bigdecimal⟩
    | .string, .anyString => some ⟨string_le_anyString⟩
    | .lit s, .lit t => if h : s = t then some ⟨h ▸ Le.refl env _⟩ else none
    | .lit (.num x), .number => some ⟨lit_num_le_number x⟩
    | .lit (.num (.integer i)), .integer => some ⟨lit_num_le_leaf (.integer i)⟩
    | .lit (.num (.float f)), .float => some ⟨lit_num_le_leaf (.float f)⟩
    | .lit (.num (.biginteger i)), .biginteger => some ⟨lit_num_le_leaf (.biginteger i)⟩
    | .lit (.num (.bigdecimal d)), .bigdecimal => some ⟨lit_num_le_leaf (.bigdecimal d)⟩
    | .lit (.str s), .anyString => some ⟨lit_str_le_anyString s⟩
    | .lit (.str s), .string => if h : s = "" then none else some ⟨lit_str_le_string h⟩
    | .lit (.bool c), .boolean => some ⟨lit_bool_le_boolean c⟩
    | .min (.num k), .number => some ⟨min_num_le_number k⟩
    | .max (.num k), .number => some ⟨max_num_le_number k⟩
    | .above (.num k), .number => some ⟨above_num_le_number k⟩
    | .beneath (.num k), .number => some ⟨beneath_num_le_number k⟩
    | .mulof d, .number => some ⟨mulof_le_number d⟩
    | .mulof a, .mulof b =>
      if h : b.Positive ∧ a.multipleOf b then some ⟨mulof_le_mulof h.1 h.2⟩ else none
    | .min (.str t), .anyString => if h : "/" ≤ t then some ⟨min_str_le_anyString h⟩ else none
    | .max (.str t), .anyString => if h : t < "$" then some ⟨max_str_le_anyString h⟩ else none
    | .above (.str t), .anyString =>
      if h : "/" ≤ t then some ⟨above_str_le_anyString h⟩ else none
    | .beneath (.str t), .anyString =>
      if h : t ≤ "$" then some ⟨beneath_str_le_anyString h⟩ else none
    | .min (.str t), .string => if h : "/" ≤ t then some ⟨min_str_le_string h⟩ else none
    | .above (.str t), .string => if h : "/" ≤ t then some ⟨above_str_le_string h⟩ else none
    | .integer, .mulof d =>
      if h : d.Positive ∧ (d.shown.2 : ℤ) % d.shown.1 = 0 then some ⟨integer_le_mulof h.1 h.2⟩
      else none
    | .biginteger, .mulof d =>
      if h : d.Positive ∧ (d.shown.2 : ℤ) % d.shown.1 = 0 then some ⟨biginteger_le_mulof h.1 h.2⟩
      else none
    | .lit (.num x), .mulof d =>
      if h : d.Positive ∧ x.multipleOf d then some ⟨lit_num_le_mulof h.1 h.2⟩ else none
    | .re p, .re q => if h : p = q then some ⟨h ▸ Le.refl env _⟩ else none
    | .format p, .format q => if h : p = q then some ⟨h ▸ Le.refl env _⟩ else none
    | .grammar p, .grammar q => if h : p = q then some ⟨h ▸ Le.refl env _⟩ else none
    | .unique k, .unique l => if h : k = l then some ⟨h ▸ Le.refl env _⟩ else none
    | .typedKind t, .typedKind u => if h : t = u then some ⟨h ▸ Le.refl env _⟩ else none
    | .lit (.typed t s), .typedKind u =>
      if h : t = u then some ⟨h ▸ lit_typed_le_typedKind t s⟩ else none
    | .min (.typed t b), .typedKind u =>
      if h : t = u then some ⟨h ▸ min_typed_le_typedKind t b⟩ else none
    | .max (.typed t b), .typedKind u =>
      if h : t = u then some ⟨h ▸ max_typed_le_typedKind t b⟩ else none
    | .above (.typed t b), .typedKind u =>
      if h : t = u then some ⟨h ▸ above_typed_le_typedKind t b⟩ else none
    | .beneath (.typed t b), .typedKind u =>
      if h : t = u then some ⟨h ▸ beneath_typed_le_typedKind t b⟩ else none
    | .lit (.typed t x), .min (.typed u b) =>
      if h : t = u ∧ t.le b x = true then some ⟨h.1 ▸ (lit_typed_le_min_iff t x b).2 h.2⟩ else none
    | .lit (.typed t x), .max (.typed u b) =>
      if h : t = u ∧ t.le x b = true then some ⟨h.1 ▸ (lit_typed_le_max_iff t x b).2 h.2⟩ else none
    | .lit (.typed t x), .above (.typed u b) =>
      if h : t = u ∧ t.lt b x = true then some ⟨h.1 ▸ (lit_typed_le_above_iff t x b).2 h.2⟩
      else none
    | .lit (.typed t x), .beneath (.typed u b) =>
      if h : t = u ∧ t.lt x b = true then some ⟨h.1 ▸ (lit_typed_le_beneath_iff t x b).2 h.2⟩
      else none
    | .min (.typed t a), .min (.typed u b) =>
      if h : t = u ∧ t.le b a = true then some ⟨h.1 ▸ (min_typed_le_min_iff t a b).2 h.2⟩ else none
    | .max (.typed t a), .max (.typed u b) =>
      if h : t = u ∧ t.le a b = true then some ⟨h.1 ▸ (max_typed_le_max_iff t a b).2 h.2⟩ else none
    | .above (.typed t a), .above (.typed u b) =>
      if h : t = u ∧ t.le b a = true then some ⟨h.1 ▸ above_typed_le_above_of_le h.2⟩
      else none
    | .beneath (.typed t a), .beneath (.typed u b) =>
      if h : t = u ∧ t.le a b = true then some ⟨h.1 ▸ beneath_typed_le_beneath_of_le h.2⟩
      else none
    | .min (.typed t a), .above (.typed u b) =>
      if h : t = u ∧ t.lt b a = true then some ⟨h.1 ▸ (min_typed_le_above_iff t a b).2 h.2⟩
      else none
    | .max (.typed t a), .beneath (.typed u b) =>
      if h : t = u ∧ t.lt a b = true then some ⟨h.1 ▸ (max_typed_le_beneath_iff t a b).2 h.2⟩
      else none
    | .above (.typed t a), .min (.typed u b) =>
      if h : t = u ∧ t.le b a = true then some ⟨h.1 ▸ above_typed_le_min_of_le h.2⟩ else none
    | .beneath (.typed t a), .max (.typed u b) =>
      if h : t = u ∧ t.le a b = true then some ⟨h.1 ▸ beneath_typed_le_max_of_le h.2⟩ else none
    | _, _ => none

/-- The procedure's `some` is the order: what it returns is the proof. -/
theorem leDecF_sound {n : ℕ} {a b : Val} (h : (leDecF env n a b).isSome = true) : a ⊑[env] b :=
  match hd : leDecF env n a b with
  | some ⟨hle⟩ => hle
  | none => by rw [hd] at h; exact nomatch h

/-- An instance that one value admits and the other refuses puts the
first outside the order: the refutation the rows carry. -/
theorem not_le_of_witness {s g : Val} {j : Data} (hs : s.Checkable) (hg : g.Checkable)
    (hj : j.WellFormed) (h1 : check s j = true) (h2 : check g j = false) : ¬ s ⊑[env] g := by
  intro hle
  have hg' := (hle j ⟨hj, (check_iff hs j).1 h1⟩).2
  exact nomatch judge_unique hg' ((check_iff hg j).1 h2)

end

end Aontu
