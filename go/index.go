/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import "strings"

// indexFunc is key() read as a position: the level must be a list's element.
func indexFunc(ctx *Ctx, f *FuncVal, base []string) Val {
	here, idx, waits, bad := keyLevel(ctx, f, base)
	if nil != bad {
		return bad
	}
	var out Val
	if waits {
		k := newScalarKind(KindInteger)
		k.unplaced = true
		out = k
	} else {
		pos, ok := 0, false
		if 0 <= idx && idx < len(here) {
			pos, ok = listIndex(here[idx])
		}
		if !ok || keyedBy(ctx, here[:idx]) {
			return makeNilErr(ctx, "index_not_position", f, nil)
		}
		out = newInteger(int64(pos))
	}
	out.setRereads([]Val{f})
	return out
}

// A key spelled as a numeral is a position only where a list was seen to hold it.
func keyedBy(ctx *Ctx, at []string) bool {
	keyed, seen := ctx.keyed[strings.Join(at, "\x00")]
	return keyed || !seen
}
