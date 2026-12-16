package aontu

import "strings"

// sigKindWords maps the scalar-kind words the gate enforces to their
// lattice kinds. A declared type is gate-checkable only when EVERY
// union word is here.
var sigKindWords = map[string]Kind{
	"string":     KindString,
	"number":     KindNumber,
	"integer":    KindInteger,
	"float":      KindFloat,
	"biginteger": KindBigInteger,
	"bigdecimal": KindBigDecimal,
	"boolean":    KindBoolean,
	"path":       KindPath,
}

func sigGateKinds(atype string) []Kind {
	words := strings.Split(atype, "|")
	out := make([]Kind, 0, len(words))
	for _, word := range words {
		k, ok := sigKindWords[word]
		if !ok {
			return nil
		}
		out = append(out, k)
	}
	return out
}

func sigAdmits(kinds []Kind, arg Val) bool {
	sv, ok := arg.(*ScalarVal)
	if !ok {
		return false
	}
	for _, k := range kinds {
		if k == sv.kind || kindSubsumes(k, sv.kind) {
			return true
		}
	}
	return false
}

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

// sigRefuse answers the func_arg refusal, or nil to let the call
// resolve. Mirrors sigRefuse in ts/src/siggate.ts.
func sigRefuse(ctx *Ctx, f *FuncVal, args []Val) Val {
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
		kinds := sigGateKinds(a.Type)
		if nil == kinds {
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
		if shaped && !sigAdmits(kinds, arg) {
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
	kinds := sigGateKinds(rest.Type)
	for i := fixed; i < len(args); i++ {
		if !sigAdmits(kinds, args[i]) {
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
