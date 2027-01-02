package aontu

import "slices"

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

// sigArgs reads a call's written arguments as its function takes them, or
// answers the refusal of the first that is no value of its slot. A trial and
// a template are never driven, so neither is asked.
func sigArgs(ctx *Ctx, f *FuncVal, args []Val) ([]Val, Val) {
	read := slices.Clone(args)
	for i, arg := range args {
		slot := sigSlotAt(f.name, i)
		if ModeTrial == slot.Mode || ModeTemplate == slot.Mode || DONE != arg.Dc() {
			continue
		}
		// The address a capture refused is the call's own refusal.
		if n, isNil := arg.(*NilVal); isNil && ModeCapture == slot.Mode && "path_address" == n.why && f.peg[i] == arg {
			continue
		}
		v, ok := slotReads(f.name, i, arg)
		if !ok {
			return nil, argRefusal(ctx, f.name, f, i, arg)
		}
		read[i] = v
	}
	return read, nil
}

// argRefusal refuses argument i, named as it was driven.
func argRefusal(ctx *Ctx, name string, call Val, i int, arg Val) *NilVal {
	sig := funcSig[name]
	if namesKind(sig.Name, i, unpref(arg)) {
		return makeNilErr(ctx, "name_kind", call, arg)
	}
	return makeNilErrFull(ctx, "func_arg", call, arg, "", map[string]string{
		"func": sig.Name,
		"sig":  renderSig(sig),
		"arg":  sig.Args[min(i, len(sig.Args)-1)].Name,
		"argn": itoa(i + 1),
		"got":  arg.Canon(),
	})
}
