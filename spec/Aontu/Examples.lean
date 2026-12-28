import Aontu.Order
import Aontu.Vet
import Lean.Elab.Command
import Lean.Util.CollectAxioms

/-!
# Examples

Small documents, each with what the rules derive of it. A proof names the rules a reader would apply
by hand, the last one first. Nothing here adds to the language.

Reference: docs/reference-language.md, "Conjunction `&`", "Optional keys `?`", "Preference / default
`*`", "References and paths", "Closed values: `close` / `open`", "Marks: `type` and `hide`", "Band
B: `when`", "Composing calls", "Optional input: `maybe`" and "Generation".
-/

namespace Aontu.Examples

/-- The document of one file, `v`, which declares no name, read alone or beside data. -/
abbrev doc (H : Host) (v : Val) (data : Option Data := none) : Setting :=
  { host := H, data
    doc := { files := fun _ => some { body := v }, entry := "m", vars := fun _ => none } }

/-- A term of that file. -/
abbrev T (v : Val) : Part := .term "m" [] [] v

/-- An integer. -/
abbrev int (n : Rat) : Data := .num ⟨.integer, n⟩

variable {H : Host} {M : Setting} {E : Env}

/-! ## Steps that recur -/

/-- A part that reads as itself is one alternative. -/
theorem reads {p : Part} (h : p.Plain := by trivial) : Means M (.alts E [p] [.of p]) :=
  .conjunction (.plain h)

/-- A place with one alternative refuses what a part of it refuses. -/
theorem refuses {ps w p j} (alts : Means M (.alts E ps [w])) (here : p ∈ w.settled.parts)
    (no : Means M (.tries false E p j)) : Means M (.judges false E ps j) :=
  .conjunction (.refuses alts fun | _, .head _ => .container (.part here no))

/-- An alternative of both `1` and `2` refuses every datum: one that is `1` is not `2`. -/
theorem one_or_two {w j} (one : T (.lit (int 1)) ∈ w.parts) (two : T (.lit (int 2)) ∈ w.parts) :
    Means M (.holds false E w j) := by
  by_cases h : (Atom.is (int 1)).Holds M.host j
  · refine .container (.part two (.conjunction (.atomNot (.conjunction .lit) ?_)))
    cases h; exact nofun
  · exact .container (.part one (.conjunction (.atomNot (.conjunction .lit) h)))

/-- With one alternative chosen, there is one way to settle: that one. -/
theorem settles {w l : Alt} (h : Settlement [w] l) : l = w := by
  obtain ⟨cs, sub, apart, all, rfl⟩ := h
  match cs with
  | [] => simpa using all w
  | [c] => simp [List.mem_singleton.1 (sub c (.head _)), Alt.join, Alt.meet, Alt.unit]
  | c :: d :: _ =>
    simp [List.mem_singleton.1 (sub c (by simp)), List.mem_singleton.1 (sub d (by simp))] at apart

/-- A place comes to what one alternative builds, where every other is weaker or refuses all. -/
theorem gives {ps ws w j} (met : ∃ p, p ∈ ps ∧ ¬ p.Unmet M (Env.place E))
    (alts : Means M (.alts E ps ws)) (here : w ∈ ws)
    (rest : ∀ v, v ∈ ws → v = w ∨ w.Stronger v ∨ ∀ j, Means M (.holds false E v.settled j))
    (builds : Means M (.builds E w.settled (.value j)))
    (tries : ∀ p, p ∈ w.settled.parts → Means M (.tries true E p j)) :
    Means M (.gives E ps (.value j)) := by
  refine .generation (.value (bs := [w]) (fun u => met.elim fun p h => h.2 (u.2 p h.1))
    (.strongest alts ⟨nofun, by simpa, by simp [Alt.Stronger]⟩ fun v hv out weak j _ => ?_)
    (fun l hl => by rw [settles hl]; exact builds) fun l hl => by rw [settles hl]; exact tries)
  exact ((rest v hv).resolve_left (by simpa using out)).resolve_left (weak w (.head _)) j

/-! ## The documents -/

/-- `1 & 2` is broken, for its one alternative refuses every datum, so it cannot be used. -/
theorem meet_unusable : ¬ (doc H (.meet (.lit (int 1)) (.lit (int 2)))).Usable := fun u =>
  u.whole [] _ .root (.dead (.conjunction (.meet
    (fun ⟨h, _⟩ => by cases h with | left h | right h => cases h)
    (.conjunction (.more (p := T (.lit (int 1))) (q := T (.lit (int 2))) reads reads)))) fun
    | _, .head _ => .empty (fun _ _ => one_or_two (.head _) (.tail _ (.head _))) fun n => by
      cases n with | here h | member h =>
        simp [Alt.of, Alt.meet, Alt.settled, Part.isBare, Alt.Requires, Alt.declared,
          Part.declared] at h)

/-- `{k?: nil}` refuses any map with a `k`, for the member at `k` is held to `nil`. -/
theorem nil_forbids {d} : Means (doc H .any) (.judges false []
    [T (.map [("k", true, .nil)] none)] (.map [("k", d)])) :=
  .conjunction (.refuses (.container .map) fun
    | _, .head _ => .container (.member (.map (.head _))
        (refuses (reads (p := T .nil)) (.head _) (.conjunction .nil))))

/-- In `{a: 1, b: $.a}`, the path at `b` reads as a copy of what stands at `a`. -/
theorem path_reads {v} : Means (doc H v)
    (.alts [⟨.of (.map [("a", false, T (.lit (int 1))), ("b", false, T v)] none), "b"⟩]
      [T (.path ⟨.file, [.text "a"]⟩)] [.of (T (.lit (int 1)))]) :=
  .reference (.path (ws := [.of (T (.lit (int 1)))]) (uss := [[.of (T (.lit (int 1)))]])
    (.file (.text .nil)) (.here rfl)
    (.reference (.last (ps := [T (.lit (int 1))]) (qs := [])
      (by simp [Alt.Declares, Alt.of, Alt.declared, Part.declared]) (.refl _)
      (fun | _, .head _ => nofun) nofun reads)) rfl fun
    | 0, _, _, hv, hu => by cases hv; cases hu; exact reads
    | _ + 1, _, _, hv, _ => nomatch hv)

/-- `close({x: 1})` refuses `{x: 1, y: 2}`: nothing within the seal declares `y`. -/
theorem close_refuses : Means M (.judges false E
    [T (.call .close [.map [("x", false, .lit (int 1))] none])]
    (.map [("x", int 1), ("y", int 2)])) :=
  refuses (.seal (.close (.container .map))) (.tail _ (.head _))
    (.seal (.withinNot (k := "y") reads (.map (.tail _ (.head _))) (by
      simp [Alt.Bars, Alt.HasMap, Alt.Held, Alt.Declares, Alt.of, Alt.declared, Part.declared,
        Part.isBare])))

/-- `{x: hide(1)}` gives `{}`: what is written at `x` reads as marked, so `x` is left out. -/
theorem hide_leaves :
    (doc H (.map [("x", false, .call .hide [.lit (int 1)])] none)).Generates (.map []) := by
  refine gives ⟨_, .head _, fun | .ref r _ => nomatch r⟩ (.container .map) (.head _)
    (fun | _, .head _ => .inl rfl)
    (.generation (.map ⟨_, _, .head _⟩ .nil nofun fun k hk _ => ?_))
    fun | _, .head _ => .container (.shape ⟨_, rfl⟩)
  obtain rfl : "x" = k := by
    simpa [Alt.Declares, Alt.of, Alt.declared, Part.declared, Alt.settled, Part.isBare] using hk
  exact .generation (.leftOut (.mark (.hide (reads (p := T (.lit (int 1))))))
    ⟨nofun, fun | _, .head _ => .inl nofun⟩ hk)

/-- `when(integer, t)` admits `"a"`, which is no integer, so nothing more is asked of it. -/
theorem when_passes {t} : Means M (.tries true E
    (T (.call .when [.kind (.leaf .integer), t])) (.str "a")) :=
  .trial (.whenPass (refuses (.conjunction (.more reads reads)) (.head _)
    (.conjunction (.atomNot (.conjunction .kind) fun ⟨_, h, _⟩ => nomatch h))))

/-- `re(string)` admits nothing: no data can fill a kind written as an argument. -/
theorem re_refuses {j} : Means M (.tries false E (T (.call .re [.kind .string])) j) :=
  .call (.unwritten (gs := [.constraint]) (ds₀ := [.str ""]) .re (.each rfl fun
      | 0, _, _, ha, hx => by cases ha; cases hx; exact .constraint ⟨trivial, by simp⟩
      | _ + 1, _, _, ha, _ => nomatch ha)
    (by simp) (by simp) fun ds _ h => by cases ds <;> simp at h)

/-- In `{a: maybe($.gone)}` the path names nothing, and `a` reads as an absence. -/
theorem maybe_absent {v} : Means (doc H v) (.alts [⟨.of (.map [("a", false, T v)] none), "a"⟩]
    [T (.call .maybe [.path ⟨.file, [.text "gone"]⟩])] [.of .absent]) :=
  .generator (.maybeNot (b := true) (.path (.reference (.pathNone (.file (.text .nil)) (.here rfl)
    (.reference (.nothing (by simp [Alt.Declares, Alt.of, Alt.declared, Part.declared])
      fun | ⟨_, .head _, h⟩ => h trivial))))))

/-- `*1 | number`. -/
abbrev port : Val := .or [(1, .lit (int 1)), (0, .kind .number)]

/-- It reads as its arms, the first a default of rank 1. -/
theorem port_reads : Means M (.alts E [T port]
    [{ parts := [T (.lit (int 1))], defaults := [(1, T (.lit (int 1)))] },
     .of (T (.kind .number))]) :=
  .conjunction (.or (uss := [[.of (T (.lit (int 1)))], [.of (T (.kind .number))]]) rfl fun
    | 0, _, _, _, ha, hu => by
      cases ha; cases hu; exact .conjunction (.clear (reads (p := T (.lit (int 1)))))
    | 1, _, _, _, ha, hu => by
      cases ha; cases hu; exact .conjunction (.clear (reads (p := T (.kind .number))))
    | _ + 2, _, _, _, ha, _ => nomatch ha)

/-- Alone it gives `1`, for the arm with the default is the stronger. -/
theorem port_gives : (doc H port).Generates (int 1) :=
  gives ⟨_, .head _, fun | .ref r _ => nomatch r⟩ port_reads (.head _)
    (fun | _, .head _ => .inl rfl
         | _, .tail _ (.head _) => .inr (.inl ⟨1, by decide, fun | 0, _ => rfl⟩))
    (.generation (.lit ⟨_, _, _, .head _⟩))
    fun | _, .head _ => .conjunction (.atom (.conjunction .lit) .num)

/-- Beside the data `2` it gives `2`: the arm `1` has the default, but refuses every datum there. -/
theorem port_filled : (doc H port (some (int 2))).Generates (int 2) :=
  gives ⟨_, .head _, fun | .ref r _ => nomatch r⟩
    (.conjunction (.more (q := T (.lit (int 2))) port_reads reads)) (.tail _ (.head _))
    (fun | _, .head _ => .inr (.inr fun _ => one_or_two (.head _) (.tail _ (.head _)))
         | _, .tail _ (.head _) => .inl rfl)
    (.generation (.lit ⟨_, _, _, .tail _ (.head _)⟩))
    fun | _, .head _ => .conjunction (.atom (.conjunction .kind) ⟨_, rfl⟩)
        | _, .tail _ (.head _) => .conjunction (.atom (.conjunction .lit) .num)

end Aontu.Examples

/-! ## What the theorems rest on

Every theorem of the specification rests on the three axioms of Lean's core and on nothing else: no
proof is left out. `Classical.choice` comes in with the arithmetic of `Rat`, which numbers use. The
build fails here otherwise. -/

open Lean in
run_cmd do
  let env ← getEnv
  let ours := env.constants.toList.filter fun (n, c) => n.getRoot == `Aontu && c matches .thmInfo _
  let (_, used) := ((ours.forM fun (n, _) => CollectAxioms.collect n).run env).run {}
  let more := used.axioms.filter (· ∉ [``propext, ``Quot.sound, ``Classical.choice])
  unless more.isEmpty do throwError "the theorems rest on more axioms: {more}"
