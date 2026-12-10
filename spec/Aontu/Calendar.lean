/-!
# The calendar

The arithmetic beneath the scalar types of dates and durations: the
proleptic Gregorian calendar from the first of January of year 0, a
leap year among them, and the days a run of months spans from the first
of a month. Its 400-year cycle of 4800 months is 146097 days long and
repeats, so the fewest and most days a run of months spans from the
first of a month are found over one cycle (`Calendar.monthSpan`), and
the cycle's mean month, 146097 * 86400 / 4800 = 2629746 seconds, is a
month in a duration's mean length. `Calendar.placedV` is the placement
of the duration order, and `Calendar.placedV_mean_iff` the lemma it
rests on: two durations are placed, the first no longer by mean length,
exactly where the first is no longer from the first of every month.
-/

namespace Aontu.Calendar

/-- Whether year `y` is a leap year by the Gregorian rule, year 0 among them. -/
def leapYear (y : Nat) : Bool := y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)

theorem leapYear_iff (y : Nat) : leapYear y = true ↔ y % 4 = 0 ∧ (y % 100 ≠ 0 ∨ y % 400 = 0) := by
  unfold leapYear
  rw [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq, bne_iff_ne, beq_iff_eq]

/-- The days of month `m`, from 1, of year `y`. -/
def monthDays (y m : Nat) : Nat :=
  if m = 2 then (if leapYear y then 29 else 28)
  else if m = 4 ∨ m = 6 ∨ m = 9 ∨ m = 11 then 30 else 31

/-- The days from the first of January of year 0 to the first of January of year `y`. -/
def yearStart (y : Nat) : Nat := 365 * y + (y + 3) / 4 - (y + 99) / 100 + (y + 399) / 400

/-- The days from the first of January of year `y` to the first of its month `m`, from 0. -/
def monthOffset (y m : Nat) : Nat :=
  [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334].getD m 0 +
    if 2 ≤ m ∧ leapYear y = true then 1 else 0

/-- The days from the first of January of year 0 to the first of month `i`, counted from
that January. -/
def monthStart (i : Nat) : Nat := yearStart (i / 12) + monthOffset (i / 12) (i % 12)

theorem yearStart_succ (y : Nat) :
    yearStart (y + 1) = yearStart y + 365 + if leapYear y = true then 1 else 0 := by
  unfold yearStart
  have a1 : (y + 1 + 3) / 4 = (y + 3) / 4 + (if y % 4 = 0 then 1 else 0) := by split <;> omega
  have a2 : (y + 1 + 99) / 100 = (y + 99) / 100 + (if y % 100 = 0 then 1 else 0) := by split <;> omega
  have a3 : (y + 1 + 399) / 400 = (y + 399) / 400 + (if y % 400 = 0 then 1 else 0) := by split <;> omega
  have a4 : (y + 99) / 100 ≤ (y + 3) / 4 := by omega
  rw [a1, a2, a3]
  cases hl : leapYear y
  · have hn : ¬ (y % 4 = 0 ∧ (y % 100 ≠ 0 ∨ y % 400 = 0)) := fun e => by
      rw [(leapYear_iff y).mpr e] at hl; exact Bool.noConfusion hl
    simp only [Bool.false_eq_true, ↓reduceIte]
    repeat' split
    all_goals first
      | (clear hn; omega)
      | exact absurd ⟨‹y % 4 = 0›, .inl ‹¬ y % 100 = 0›⟩ hn
      | exact absurd ⟨‹y % 4 = 0›, .inr ‹y % 400 = 0›⟩ hn
  · obtain ⟨h4, h⟩ := (leapYear_iff y).mp hl
    simp only [↓reduceIte]
    rcases h with h | h <;> (repeat' split) <;> omega

theorem leapYear_add_400 (y : Nat) : leapYear (y + 400) = leapYear y := by
  unfold leapYear
  have h1 : (y + 400) % 4 = y % 4 := by omega
  have h2 : (y + 400) % 100 = y % 100 := by omega
  have h3 : (y + 400) % 400 = y % 400 := by omega
  rw [h1, h2, h3]

theorem monthStart_succ (i : Nat) :
    monthStart (i + 1) = monthStart i + monthDays (i / 12) (i % 12 + 1) := by
  unfold monthStart
  have hm : i % 12 < 12 := Nat.mod_lt _ (by decide)
  by_cases h : i % 12 = 11
  · have e1 : (i + 1) / 12 = i / 12 + 1 := by omega
    have e2 : (i + 1) % 12 = 0 := by omega
    rw [e1, e2, h, yearStart_succ]
    simp only [monthOffset, monthDays]
    cases leapYear (i / 12) <;> simp
  · have e1 : (i + 1) / 12 = i / 12 := by omega
    have e2 : (i + 1) % 12 = i % 12 + 1 := by omega
    rw [e1, e2]
    generalize i % 12 = m at hm h
    generalize i / 12 = y
    have : m = 0 ∨ m = 1 ∨ m = 2 ∨ m = 3 ∨ m = 4 ∨ m = 5 ∨ m = 6 ∨ m = 7 ∨ m = 8 ∨ m = 9 ∨ m = 10 := by omega
    simp only [monthOffset, monthDays]
    cases leapYear y <;> rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> simp <;> omega

/-- The 400-year cycle: 4800 months on, 146097 days on. -/
theorem monthStart_add_cycle (i : Nat) : monthStart (i + 4800) = monthStart i + 146097 := by
  unfold monthStart
  have e1 : (i + 4800) / 12 = i / 12 + 400 := by omega
  have e2 : (i + 4800) % 12 = i % 12 := by omega
  rw [e1, e2]
  have hy : yearStart (i / 12 + 400) = yearStart (i / 12) + 146097 := by unfold yearStart; omega
  have ho : monthOffset (i / 12 + 400) (i % 12) = monthOffset (i / 12) (i % 12) := by
    unfold monthOffset; rw [leapYear_add_400]
  rw [hy, ho]; omega

theorem monthStart_mono {i j : Nat} (h : i ≤ j) : monthStart i ≤ monthStart j := by
  induction j with
  | zero => cases Nat.le_zero.mp h; exact Nat.le_refl _
  | succ j ih =>
    rcases Nat.lt_or_eq_of_le h with h' | h'
    · rw [monthStart_succ]; exact Nat.le_trans (ih (Nat.le_of_lt_succ h')) (Nat.le_add_right _ _)
    · rw [h']; exact Nat.le_refl _

/-- The days from the first of month `i` to the first of the month `k` months on. -/
def span (i k : Nat) : Int := (monthStart (i + k) : Int) - monthStart i

theorem span_zero (i : Nat) : span i 0 = 0 := by simp [span]

theorem span_add (i k l : Nat) : span i (k + l) = span i k + span (i + k) l := by
  unfold span; rw [Nat.add_assoc]; omega

theorem span_cycle_start (i k : Nat) : span (i + 4800) k = span i k := by
  unfold span
  rw [show i + 4800 + k = (i + k) + 4800 by omega, monthStart_add_cycle, monthStart_add_cycle]
  omega

theorem span_cycle_len (i k : Nat) : span i (k + 4800) = span i k + 146097 := by
  unfold span
  rw [show i + (k + 4800) = (i + k) + 4800 by omega, monthStart_add_cycle]
  omega

theorem span_mod_start (i k : Nat) : span i k = span (i % 4800) k := by
  induction i using Nat.strongRecOn with
  | ind i ih =>
    by_cases h : i < 4800
    · rw [Nat.mod_eq_of_lt h]
    · have e : i = (i - 4800) + 4800 := by omega
      have e' : (i - 4800 + 4800) % 4800 = (i - 4800) % 4800 := by omega
      rw [e, span_cycle_start, ih (i - 4800) (by omega), e']

theorem span_mod_len (i k : Nat) : span i k = span i (k % 4800) + 146097 * (k / 4800 : Nat) := by
  induction k using Nat.strongRecOn with
  | ind k ih =>
    by_cases h : k < 4800
    · rw [Nat.mod_eq_of_lt h, Nat.div_eq_of_lt h]; omega
    · have e : k = (k - 4800) + 4800 := by omega
      rw [e, span_cycle_len, ih (k - 4800) (by omega)]
      have e1 : (k - 4800 + 4800) % 4800 = (k - 4800) % 4800 := by omega
      have e2 : (k - 4800 + 4800) / 4800 = (k - 4800) / 4800 + 1 := by omega
      rw [e1, e2]; omega

/-- The least of what `f` gives over a list, from a start. -/
theorem foldl_min_le (f : Nat → Int) : ∀ (l : List Nat) (m : Int),
    l.foldl (fun m i => min m (f i)) m ≤ m ∧ ∀ x ∈ l, l.foldl (fun m i => min m (f i)) m ≤ f x
  | [], m => ⟨Int.le_refl _, fun _ h => absurd h (List.not_mem_nil)⟩
  | y :: l, m => by
    obtain ⟨h1, h2⟩ := foldl_min_le f l (min m (f y))
    refine ⟨Int.le_trans h1 (Int.min_le_left _ _), fun x hx => ?_⟩
    rcases List.mem_cons.mp hx with rfl | hx
    · exact Int.le_trans h1 (Int.min_le_right _ _)
    · exact h2 x hx

theorem foldl_min_mem (f : Nat → Int) : ∀ (l : List Nat) (m : Int),
    l.foldl (fun m i => min m (f i)) m = m ∨ ∃ x ∈ l, l.foldl (fun m i => min m (f i)) m = f x
  | [], m => .inl rfl
  | y :: l, m => by
    rcases foldl_min_mem f l (min m (f y)) with h | ⟨x, hx, h⟩
    · simp only [List.foldl_cons]; rw [h]
      rcases Int.le_total m (f y) with h' | h'
      · exact .inl (Int.min_eq_left h')
      · exact .inr ⟨y, List.mem_cons_self, Int.min_eq_right h'⟩
    · exact .inr ⟨x, List.mem_cons_of_mem _ hx, h⟩

theorem foldl_max_le (f : Nat → Int) : ∀ (l : List Nat) (m : Int),
    m ≤ l.foldl (fun m i => max m (f i)) m ∧ ∀ x ∈ l, f x ≤ l.foldl (fun m i => max m (f i)) m
  | [], m => ⟨Int.le_refl _, fun _ h => absurd h (List.not_mem_nil)⟩
  | y :: l, m => by
    obtain ⟨h1, h2⟩ := foldl_max_le f l (max m (f y))
    refine ⟨Int.le_trans (Int.le_max_left _ _) h1, fun x hx => ?_⟩
    rcases List.mem_cons.mp hx with rfl | hx
    · exact Int.le_trans (Int.le_max_right _ _) h1
    · exact h2 x hx

theorem foldl_max_mem (f : Nat → Int) : ∀ (l : List Nat) (m : Int),
    l.foldl (fun m i => max m (f i)) m = m ∨ ∃ x ∈ l, l.foldl (fun m i => max m (f i)) m = f x
  | [], m => .inl rfl
  | y :: l, m => by
    rcases foldl_max_mem f l (max m (f y)) with h | ⟨x, hx, h⟩
    · simp only [List.foldl_cons]; rw [h]
      rcases Int.le_total m (f y) with h' | h'
      · exact .inr ⟨y, List.mem_cons_self, Int.max_eq_right h'⟩
      · exact .inl (Int.max_eq_left h')
    · exact .inr ⟨x, List.mem_cons_of_mem _ hx, h⟩

/-- The fewest days `r` months span from the first of a month of the 400-year cycle. -/
def spanMin (r : Nat) : Int := (List.range 4800).foldl (fun m i => min m (span i r)) (span 0 r)

/-- The most days `r` months span from the first of a month of the 400-year cycle. -/
def spanMax (r : Nat) : Int := (List.range 4800).foldl (fun m i => max m (span i r)) (span 0 r)

/-- The fewest and most days `k` months span from the first of a month. -/
def monthSpan (k : Nat) : Int × Int :=
  (spanMin (k % 4800) + 146097 * (k / 4800 : Nat), spanMax (k % 4800) + 146097 * (k / 4800 : Nat))

theorem monthSpan_le (i k : Nat) : (monthSpan k).1 ≤ span i k ∧ span i k ≤ (monthSpan k).2 := by
  rw [span_mod_len, span_mod_start]
  have hi : i % 4800 ∈ List.range 4800 := List.mem_range.mpr (Nat.mod_lt _ (by decide))
  exact ⟨Int.add_le_add_right ((foldl_min_le _ _ _).2 _ hi) _,
    Int.add_le_add_right ((foldl_max_le _ _ _).2 _ hi) _⟩

theorem monthSpan_min_at (k : Nat) : ∃ j, j < 4800 ∧ span j k = (monthSpan k).1 := by
  rcases foldl_min_mem (fun i => span i (k % 4800)) (List.range 4800) (span 0 (k % 4800)) with h | ⟨x, hx, h⟩
  · exact ⟨0, by decide, by rw [span_mod_len]; simp only [monthSpan, spanMin]; rw [h]⟩
  · exact ⟨x, List.mem_range.mp hx, by
      rw [span_mod_len]; simp only [monthSpan, spanMin]; rw [h]⟩

theorem monthSpan_max_at (k : Nat) : ∃ j, j < 4800 ∧ span j k = (monthSpan k).2 := by
  rcases foldl_max_mem (fun i => span i (k % 4800)) (List.range 4800) (span 0 (k % 4800)) with h | ⟨x, hx, h⟩
  · exact ⟨0, by decide, by rw [span_mod_len]; simp only [monthSpan, spanMax]; rw [h]⟩
  · exact ⟨x, List.mem_range.mp hx, by
      rw [span_mod_len]; simp only [monthSpan, spanMax]; rw [h]⟩

/-- The sum of `f i` for each `i` below `n`. -/
def sumTo (f : Nat → Int) : Nat → Int
  | 0 => 0
  | n + 1 => sumTo f n + f n

theorem sumTo_congr {f g : Nat → Int} (h : ∀ i, f i = g i) (n : Nat) : sumTo f n = sumTo g n := by
  rw [funext h]

theorem sumTo_add (f g : Nat → Int) : ∀ n, sumTo (fun i => f i + g i) n = sumTo f n + sumTo g n
  | 0 => rfl
  | n + 1 => by simp only [sumTo]; rw [sumTo_add f g n]; omega

theorem sumTo_const (c : Int) : ∀ n, sumTo (fun _ => c) n = n * c
  | 0 => by simp [sumTo]
  | n + 1 => by simp only [sumTo]; rw [sumTo_const c n]; push_cast; rw [Int.add_mul, Int.one_mul]

theorem sumTo_mul (c : Int) (f : Nat → Int) : ∀ n, sumTo (fun i => c * f i) n = c * sumTo f n
  | 0 => by simp [sumTo]
  | n + 1 => by simp only [sumTo]; rw [sumTo_mul c f n, Int.mul_add]

theorem sumTo_tele (g : Nat → Int) : ∀ n, sumTo (fun i => g (i + 1) - g i) n = g n - g 0
  | 0 => by simp [sumTo]
  | n + 1 => by simp only [sumTo]; rw [sumTo_tele g n]; omega

theorem sumTo_nonneg {f : Nat → Int} : ∀ {n}, (∀ i, i < n → 0 ≤ f i) → 0 ≤ sumTo f n
  | 0, _ => by simp [sumTo]
  | n + 1, h => by
    simp only [sumTo]
    have := sumTo_nonneg (n := n) fun i hi => h i (by omega)
    have := h n (by omega)
    omega

theorem sumTo_eq_zero {f : Nat → Int} : ∀ {n}, (∀ i, i < n → 0 ≤ f i) → sumTo f n ≤ 0 →
    ∀ i, i < n → f i = 0
  | 0, _, _, _, hi => absurd hi (Nat.not_lt_zero _)
  | n + 1, h, hs, i, hi => by
    simp only [sumTo] at hs
    have h1 := sumTo_nonneg (n := n) fun i hi => h i (by omega)
    have h2 := h n (by omega)
    rcases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ hi) with hi' | rfl
    · exact sumTo_eq_zero (fun i hi => h i (by omega)) (by omega) i hi'
    · omega

/-- Over a whole cycle from any month, a run of `k` months spans `146097 * k` days. -/
theorem sum_span_shift (c : Nat) : ∀ k, sumTo (fun i => span (i + c) k) 4800 = 146097 * k
  | 0 => by rw [sumTo_congr (g := fun _ => 0) (fun i => span_zero _), sumTo_const]; rfl
  | k + 1 => by
    rw [sumTo_congr (g := fun i => span (i + c) k + span (i + (c + k)) 1)
      (fun i => by rw [span_add, Nat.add_assoc]), sumTo_add, sum_span_shift c k]
    have ht := sumTo_tele (fun j => (monthStart (j + (c + k)) : Int)) 4800
    rw [sumTo_congr (g := fun i => span (i + (c + k)) 1) (fun i => by
      simp only [span]; rw [show i + 1 + (c + k) = i + (c + k) + 1 by omega])] at ht
    rw [ht, show 4800 + (c + k) = (c + k) + 4800 by omega, monthStart_add_cycle, Nat.zero_add]
    omega

/-- Some start of the cycle reads, `c` months on, the span at any month of it. -/
theorem exists_shift (c j k : Nat) (hj : j < 4800) : ∃ i, i < 4800 ∧ span (i + c) k = span j k := by
  refine ⟨(j + 4800 - c % 4800) % 4800, Nat.mod_lt _ (by decide), ?_⟩
  rw [span_mod_start ((j + 4800 - c % 4800) % 4800 + c)]
  have e : ((j + 4800 - c % 4800) % 4800 + c) % 4800 = j := by omega
  rw [e]

/-- Whether a run of `k` months and `ds` seconds more is never shorter, or never longer,
than none from the first of any month. -/
def placedK (k : Nat) (ds : Int) : Bool :=
  decide (0 ≤ (monthSpan k).1 * 86400 + ds) || decide ((monthSpan k).2 * 86400 + ds ≤ 0)

theorem sum_len (c k : Nat) (ds : Int) :
    sumTo (fun i => span (i + c) k * 86400 + ds) 4800 = 4800 * ((k : Int) * 2629746 + ds) := by
  rw [sumTo_add (fun i => span (i + c) k * 86400) (fun _ => ds), sumTo_const,
    sumTo_congr (g := fun i => 86400 * span (i + c) k) (fun i => Int.mul_comm _ _), sumTo_mul,
    sum_span_shift]
  omega

theorem placedK_nonneg (k c : Nat) (ds : Int) :
    (placedK k ds = true ∧ 0 ≤ (k : Int) * 2629746 + ds) ↔
      ∀ i, i < 4800 → 0 ≤ span (i + c) k * 86400 + ds := by
  have hsum := sum_len c k ds
  constructor
  · intro ⟨hp, hm⟩ i hi
    simp only [placedK, Bool.or_eq_true, decide_eq_true_eq] at hp
    rcases hp with hp | hp
    · have := (monthSpan_le (i + c) k).1
      omega
    · have hz : -(span (i + c) k * 86400 + ds) = 0 :=
        sumTo_eq_zero (f := fun j => -(span (j + c) k * 86400 + ds))
          (fun j _ => by have := (monthSpan_le (j + c) k).2; dsimp only; omega)
          (by rw [sumTo_congr (g := fun j => (-1) * (span (j + c) k * 86400 + ds))
                (fun j => by dsimp only; omega), sumTo_mul, hsum]; omega) i hi
      omega
  · intro h
    obtain ⟨j, hj, hjs⟩ := monthSpan_min_at k
    obtain ⟨i, hi, his⟩ := exists_shift c j k hj
    have h1 := h i hi
    have h2 := sumTo_nonneg (f := fun i => span (i + c) k * 86400 + ds) h
    refine ⟨?_, by omega⟩
    simp only [placedK, Bool.or_eq_true, decide_eq_true_eq]
    exact .inl (by omega)

theorem placedK_nonpos (k c : Nat) (ds : Int) :
    (placedK k ds = true ∧ (k : Int) * 2629746 + ds ≤ 0) ↔
      ∀ i, i < 4800 → span (i + c) k * 86400 + ds ≤ 0 := by
  have hsum := sum_len c k ds
  constructor
  · intro ⟨hp, hm⟩ i hi
    simp only [placedK, Bool.or_eq_true, decide_eq_true_eq] at hp
    rcases hp with hp | hp
    · have hz : span (i + c) k * 86400 + ds = 0 :=
        sumTo_eq_zero (f := fun j => span (j + c) k * 86400 + ds)
          (fun j _ => by have := (monthSpan_le (j + c) k).1; dsimp only; omega) (by omega) i hi
      omega
    · have := (monthSpan_le (i + c) k).2
      omega
  · intro h
    obtain ⟨j, hj, hjs⟩ := monthSpan_max_at k
    obtain ⟨i, hi, his⟩ := exists_shift c j k hj
    have h1 := h i hi
    have h2 := sumTo_nonneg (f := fun i => -(span (i + c) k * 86400 + ds)) (fun i hi => by
      have := h i hi; dsimp only; omega)
    rw [sumTo_congr (g := fun j => (-1) * (span (j + c) k * 86400 + ds))
      (fun j => by dsimp only; omega), sumTo_mul, hsum] at h2
    refine ⟨?_, by omega⟩
    simp only [placedK, Bool.or_eq_true, decide_eq_true_eq]
    exact .inr (by omega)

/-- The seconds a duration of `v.1` months and `v.2` seconds lasts from the first of month `i`. -/
def durLen (i : Nat) (v : Nat × Nat) : Int := span i v.1 * 86400 + v.2

/-- A duration's mean length in seconds, a month being the mean month of the cycle. -/
def meanLen (v : Nat × Nat) : Nat := v.1 * 2629746 + v.2

/-- Whether the order of mean lengths places two durations: equal months, or the one with
more months never shorter, or never longer, from the first of every month. -/
def placedV (a b : Nat × Nat) : Bool :=
  if a.1 = b.1 then true
  else if a.1 < b.1 then placedK (b.1 - a.1) ((b.2 : Int) - a.2)
  else placedK (a.1 - b.1) ((a.2 : Int) - b.2)

theorem placedV_refl (a : Nat × Nat) : placedV a a = true := by simp [placedV]

theorem placedV_symm (a b : Nat × Nat) : placedV a b = placedV b a := by
  unfold placedV
  by_cases h : a.1 = b.1
  · simp [h]
  · have h' : ¬ b.1 = a.1 := fun e => h e.symm
    rw [if_neg h, if_neg h']
    by_cases hl : a.1 < b.1
    · rw [if_pos hl, if_neg (by omega)]
    · rw [if_neg hl, if_pos (by omega)]

/-- The lemma of the duration order (decision 140): placed, and no longer by mean length,
exactly where no longer from the first of each month of the cycle. -/
theorem placedV_mean_iff (a b : Nat × Nat) :
    (placedV a b = true ∧ meanLen a ≤ meanLen b) ↔ ∀ i, i < 4800 → durLen i a ≤ durLen i b := by
  obtain ⟨ma, sa⟩ := a
  obtain ⟨mb, sb⟩ := b
  simp only [placedV, meanLen, durLen]
  by_cases h : ma = mb
  · subst h
    simp only [if_true, true_and]
    constructor
    · intro hm i _; omega
    · intro hall; have := hall 0 (by decide); omega
  · rw [if_neg h]
    by_cases hl : ma < mb
    · rw [if_pos hl]
      have e : ∀ i, span i mb = span i ma + span (i + ma) (mb - ma) := fun i => by
        rw [← span_add]; congr 1; omega
      have := placedK_nonneg (mb - ma) ma ((sb : Int) - sa)
      constructor
      · intro ⟨hp, hm⟩ i hi
        have := this.mp ⟨hp, by omega⟩ i hi
        rw [e]; omega
      · intro hall
        obtain ⟨hp, hm⟩ := this.mpr fun i hi => by have := hall i hi; rw [e] at this; omega
        exact ⟨hp, by omega⟩
    · rw [if_neg hl]
      have e : ∀ i, span i ma = span i mb + span (i + mb) (ma - mb) := fun i => by
        rw [← span_add]; congr 1; omega
      have := placedK_nonpos (ma - mb) mb ((sa : Int) - sb)
      constructor
      · intro ⟨hp, hm⟩ i hi
        have := this.mp ⟨hp, by omega⟩ i hi
        rw [e]; omega
      · intro hall
        obtain ⟨hp, hm⟩ := this.mpr fun i hi => by have := hall i hi; rw [e] at this; omega
        exact ⟨hp, by omega⟩

theorem placedV_trans {a b c : Nat × Nat} (h₁ : placedV a b = true) (h₁' : meanLen a ≤ meanLen b)
    (h₂ : placedV b c = true) (h₂' : meanLen b ≤ meanLen c) : placedV a c = true := by
  have hab := (placedV_mean_iff a b).mp ⟨h₁, h₁'⟩
  have hbc := (placedV_mean_iff b c).mp ⟨h₂, h₂'⟩
  exact ((placedV_mean_iff a c).mpr fun i hi => Int.le_trans (hab i hi) (hbc i hi)).1

/-- From the first of every month, not only those of one cycle: the
months repeat every 4800. -/
theorem placedV_mean_iff_all (a b : Nat × Nat) :
    (placedV a b = true ∧ meanLen a ≤ meanLen b) ↔ ∀ i, durLen i a ≤ durLen i b := by
  rw [placedV_mean_iff]
  refine ⟨fun h i => ?_, fun h i _ => h i⟩
  have := h (i % 4800) (Nat.mod_lt _ (by decide))
  simp only [durLen] at this ⊢
  rw [span_mod_start i a.1, span_mod_start i b.1]
  exact this

/-- Placed and level: as long as each other from the first of every month. -/
theorem placedV_level_iff (a b : Nat × Nat) :
    (placedV a b = true ∧ meanLen a = meanLen b) ↔ ∀ i, durLen i a = durLen i b := by
  have h₁ := placedV_mean_iff_all a b
  have h₂ := placedV_mean_iff_all b a
  rw [placedV_symm b a] at h₂
  constructor
  · intro ⟨hp, hm⟩ i
    have := h₁.mp ⟨hp, by omega⟩ i
    have := h₂.mp ⟨hp, by omega⟩ i
    omega
  · intro h
    have e₁ := h₁.mpr fun i => by rw [h i]; exact Int.le_refl _
    have e₂ := h₂.mpr fun i => by rw [h i]; exact Int.le_refl _
    exact ⟨e₁.1, by omega⟩

/-- 400 years and 146097 days are as long as each other from every start, yet unequal. -/
theorem durLen_400y (i : Nat) : durLen i (4800, 0) = durLen i (0, 146097 * 86400) := by
  have := span_cycle_len i 0
  rw [Nat.zero_add, span_zero] at this
  simp only [durLen, span_zero, this]
  omega

/-- The days of month `i`. -/
def monthLen (i : Nat) : Nat := monthDays (i / 12) (i % 12 + 1)

theorem monthLen_pos (i : Nat) : 1 ≤ monthLen i := by
  unfold monthLen monthDays
  split
  · split <;> decide
  · split <;> decide

theorem span_succ_start (j k : Nat) :
    span (j + 1) k = span j k + monthLen (j + k) - monthLen j := by
  unfold span monthLen
  rw [show j + 1 + k = (j + k) + 1 by omega, monthStart_succ, monthStart_succ]
  omega

/-- The days from day `d` of month `i` to the same day `m` months on, or to the last day
of that month where it has fewer. -/
def daysOn (i d m : Nat) : Int := span i m + (min d (monthLen (i + m)) : Nat) - d

/-- The seconds a duration of `v.1` months and `v.2` seconds lasts from day `d` of month
`i`: its months first, then its seconds. -/
def durLenOn (i d : Nat) (v : Nat × Nat) : Int := daysOn i d v.1 * 86400 + v.2

theorem durLenOn_first (i : Nat) (v : Nat × Nat) : durLenOn i 1 v = durLen i v := by
  simp only [durLenOn, daysOn, durLen, Nat.min_eq_left (monthLen_pos (i + v.1))]
  omega

/-- From a day late in a month, a run of months lands between the runs from the first of
that month and of the next. -/
theorem daysOn_between (i d k m : Nat) :
    (span (i + m) k ≤ daysOn i d (m + k) - daysOn i d m ∧
        daysOn i d (m + k) - daysOn i d m ≤ span (i + m + 1) k) ∨
      (span (i + m + 1) k ≤ daysOn i d (m + k) - daysOn i d m ∧
        daysOn i d (m + k) - daysOn i d m ≤ span (i + m) k) := by
  have e := span_succ_start (i + m) k
  have e' : span i (m + k) = span i m + span (i + m) k := span_add i m k
  simp only [daysOn]
  rw [e, e', show i + (m + k) = i + m + k by omega]
  rcases Nat.le_total d (monthLen (i + m)) with h₁ | h₁ <;>
    rcases Nat.le_total d (monthLen (i + m + k)) with h₂ | h₂ <;>
    simp only [Nat.min_eq_left, Nat.min_eq_right, h₁, h₂] <;>
    rcases Nat.le_total (monthLen (i + m)) (monthLen (i + m + k)) with h₃ | h₃ <;>
    first | (left; constructor <;> omega) | (right; constructor <;> omega)

/-- The lemma from every start: placed, and no longer by mean length, exactly where no
longer from any day of any month. -/
theorem placedV_mean_iff_every (a b : Nat × Nat) :
    (placedV a b = true ∧ meanLen a ≤ meanLen b) ↔
      ∀ i d, 1 ≤ d → d ≤ monthLen i → durLenOn i d a ≤ durLenOn i d b := by
  rw [placedV_mean_iff_all]
  refine ⟨fun h i d _ _ => ?_, fun h i => ?_⟩
  · obtain ⟨ma, sa⟩ := a
    obtain ⟨mb, sb⟩ := b
    simp only [durLenOn, durLen] at h ⊢
    rcases Nat.le_total ma mb with hm | hm
    · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le hm
      have h₀ := h i
      have h₁ := h (i + 1)
      rw [span_add] at h₀ h₁
      rw [show i + 1 + ma = i + ma + 1 by omega] at h₁
      rcases daysOn_between i d k ma with ⟨h₂, h₃⟩ | ⟨h₂, h₃⟩ <;> omega
    · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le hm
      have h₀ := h i
      have h₁ := h (i + 1)
      rw [span_add] at h₀ h₁
      rw [show i + 1 + mb = i + mb + 1 by omega] at h₁
      rcases daysOn_between i d k mb with ⟨h₂, h₃⟩ | ⟨h₂, h₃⟩ <;> omega
  · rw [← durLenOn_first, ← durLenOn_first]
    exact h i 1 (Nat.le_refl 1) (monthLen_pos i)

end Aontu.Calendar
