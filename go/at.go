/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import "strconv"

// atFunc is at(d, ...k). Twin of ts/src/val/AtFuncVal.ts.
func atFunc(ctx *Ctx, f *FuncVal, base []string, args []Val) Val {
	read := []Val{args[0]}
	for _, k := range args[1:] {
		read = append(read, unpref(k))
	}
	if refused := restRefuse(ctx, f, read); nil != refused {
		return refused
	}

	node := args[0]
	if n, ok := node.(*NilVal); ok && "reference" != codeClass(n.why) {
		return n
	}
	for _, key := range read[1:] {
		node = atStep(throughWrap(node), key.(*ScalarVal))
		if nil == node {
			return makeNilErr(ctx, "no_path", f, nil)
		}
	}

	out := asData(clonePath(node, cp(base)), true)
	fixSeals(out, true)
	return liftCopy(out, node.markedType())
}

// A list counts a negative integer from its end, which a path step does not.
func atStep(node Val, key *ScalarVal) Val {
	part := ""
	if KindString == key.kind {
		part = key.peg.(string)
	} else {
		at := key.peg.(int64)
		if l, ok := node.(*ListVal); ok && at < 0 {
			at += int64(len(l.peg))
		}
		part = strconv.FormatInt(at, 10)
	}
	switch n := node.(type) {
	case *MapVal:
		return n.peg[part]
	case *ListVal:
		if idx, ok := listIndex(part); ok && idx < len(n.peg) {
			return n.peg[idx]
		}
	}
	return nil
}
