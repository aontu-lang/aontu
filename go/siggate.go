package aontu

// nameSlots says whether a call takes a word as a name in a slot.
var nameSlots = map[string]func(i int, word string) bool{
	"at":  func(i int, _ string) bool { return 0 < i },
	"esc": func(i int, word string) bool { return 1 == i && isEscVariant(word) },
	"usc": func(i int, word string) bool { return 1 == i && isEscVariant(word) },
	"format": func(_ int, word string) bool {
		_, _, code, _ := formatOf(word)
		return "" == code
	},
	"pick":    func(i int, _ string) bool { return 1 == i },
	"sort":    func(i int, _ string) bool { return 1 == i },
	"unique":  func(int, string) bool { return true },
	"inverse": func(int, string) bool { return true },
}

// namesKind: a kind where the call takes its word, quoted, as a name. A
// bare word that is a kind is the kind, never a name (`name_kind`).
func namesKind(call string, i int, arg Val) bool {
	slot, takes := nameSlots[call]
	switch arg.(type) {
	case *ScalarKindVal, *MapKindVal, *ListKindVal, *ConstraintKindVal, *TopVal:
		return takes && slot(i, arg.Canon())
	}
	return false
}

// sigRefuse answers the func_arg refusal, or nil. Before the call it
// reads the slots only a scalar fits, and `late`, after it, the others.
func sigRefuse(ctx *Ctx, f *FuncVal, args []Val, late bool) Val {
	sig, ok := funcSig[f.name]

	// key() reads its level off the written peg and `key_level` names
	// what is wrong with a bad one; the gate leaves the meaning where
	// it lives.
	if !ok || "key" == sig.Name {
		return nil
	}

	for i, a := range sig.Args {
		if a.Rest {
			break
		}
		if ModeValue != a.Mode {
			continue
		}
		decl := sigDecl(sig.Name, i)
		if decl.top || late == decl.scalarOnly {
			continue
		}
		if len(args) <= i {
			continue
		}
		arg := args[i]
		if nil == arg || arg.Nil() || DONE != arg.Dc() {
			continue
		}
		shaped := false
		switch arg.(type) {
		case *ScalarVal, *MapVal, *ListVal, *ScalarKindVal:
			shaped = true
		}
		if shaped && !declFits(decl, arg) {
			if namesKind(sig.Name, i, arg) {
				return makeNilErr(ctx, "name_kind", f, arg)
			}
			out := makeNilErrFull(ctx, "func_arg", f, arg, "", map[string]string{
				"func": sig.Name,
				"sig":  renderSig(sig),
				"arg":  a.Name,
				"argn": itoa(i + 1),
				"got":  arg.Canon(),
			})
			return out
		}
	}

	return nil
}

// The gate stops at a rest argument; a call that reads its rest as data
// asks for each one here.
func restRefuse(ctx *Ctx, f *FuncVal, args []Val) Val {
	sig := funcSig[f.name]
	fixed := len(sig.Args) - 1
	rest := sig.Args[fixed]
	decl := sigDecl(sig.Name, fixed)
	for i := fixed; i < len(args); i++ {
		if !declFits(decl, args[i]) {
			if namesKind(sig.Name, i, args[i]) {
				return makeNilErr(ctx, "name_kind", f, args[i])
			}
			return makeNilErrFull(ctx, "func_arg", f, args[i], "", map[string]string{
				"func": sig.Name,
				"sig":  renderSig(sig),
				"arg":  rest.Name,
				"argn": itoa(i + 1),
				"got":  args[i].Canon(),
			})
		}
	}
	return nil
}
