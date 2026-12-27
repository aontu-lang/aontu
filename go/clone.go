/* Copyright (c) 2025 Richard Rodger, MIT License */

package aontu

import (
	"slices"
	"strconv"
)

func cp(p []string) []string { return append([]string{}, p...) }

func itoa(i int) string { return strconv.Itoa(i) }

// setPaths assigns the path from root to every Val in a freshly parsed
// tree (mirrors the path tracking that ts/src/lang.ts does during
// parse). References use these paths for relative resolution and cycle
// detection.
func setPaths(v Val, path []string) {
	setPathsAt(v, path, path, path)
}

// A spread's members are pathed as its holder's are, but an elided member
// stands where it is written: under the spread's `&`.
func setPathsAt(v Val, own, path, written []string) {
	if rv, ok := v.(*RefVal); ok {
		rv.froot = landing(rv, path)
	}
	v.setvpath(own)
	member := func(m Val, seg string) {
		at := append(cp(path), seg)
		if nv, ok := m.(*NilVal); ok && "elided_value" == nv.why {
			at = append(cp(written), seg)
		}
		setPathsAt(m, at, append(cp(path), seg), append(cp(path), seg))
	}
	switch n := v.(type) {
	case *MapVal:
		if n.spread != nil {
			setPathsAt(n.spread, append(cp(path), "&"), path, append(cp(written), "&"))
		}
		for _, k := range n.keys {
			member(n.peg[k], k)
		}
	case *ListVal:
		if n.spread != nil {
			setPathsAt(n.spread, append(cp(path), "&"), path, append(cp(written), "&"))
		}
		for i, e := range n.peg {
			member(e, itoa(i))
		}
	case *ConjunctVal:
		for _, t := range n.peg {
			setPathsAt(t, path, path, written)
		}
	case *DisjunctVal:
		for _, t := range n.peg {
			setPathsAt(t, path, path, written)
		}
	case *PrefVal:
		setPathsAt(n.peg, path, path, written)
	case *ExpectVal:
		setPathsAt(n.peg, path, path, written)
	case *PlusOpVal:
		for _, t := range n.peg {
			setPaths(t, path)
		}
	case *FuncVal:
		for _, a := range n.peg {
			if n.name == "hide" || n.name == "type" {
				setPathsAt(a, own, path, written)
			} else {
				setPaths(a, path)
			}
		}
	case *ConstraintVal:
		// A pending atom's arguments (G1 phase 4) carry refs that
		// resolve — and report — from the atom's own location. Without
		// this arm an unresolvable `min($.zz)` located its no_path at
		// the ROOT while TypeScript locates it at the constraint.
		if nil != n.pending {
			for _, a := range n.pending.args {
				setPaths(a, path)
			}
		}
		for _, m := range n.musts {
			setPaths(m.v, path)
		}
		for _, b := range n.settledTrials() {
			// A settled check shares its arguments with its copies, so a refusal among them keeps its own place.
			if !b.Nil() {
				setPaths(b, path)
			}
		}
	}
}

func overlayPath(dest, orig []string) []string {
	if len(orig) <= len(dest) {
		return cp(dest)
	}
	out := make([]string, len(orig))
	copy(out, dest)
	copy(out[len(dest):], orig[len(dest):])
	return out
}

// clonePlace is where TS's Val.clone puts a copy given no destination
// of its own, as its spreadClone re-paths a whole instance: the tail of
// the original past a spread marker, or past the destination's depth.
func clonePlace(dest, orig []string) []string {
	cut := len(dest)
	for i, s := range orig {
		if "&" == s {
			cut = i + 1
			break
		}
	}
	return append(cp(dest), orig[min(cut, len(orig)):]...)
}

func repathArg(v Val, base []string, settle bool) {
	if fv, ok := v.(*FuncVal); ok && ("key" == fv.name || "index" == fv.name) && settle {
		return
	}
	v.setvpath(overlayPath(base, v.vpath()))
	switch n := v.(type) {
	case *MapVal:
		if n.spread != nil {
			repathArg(n.spread, base, settle)
		}
		for _, k := range n.keys {
			repathArg(n.peg[k], append(cp(base), k), settle)
		}
	case *ListVal:
		if n.spread != nil {
			repathArg(n.spread, base, settle)
		}
		for i, e := range n.peg {
			repathArg(e, append(cp(base), itoa(i)), settle)
		}
	case *ConjunctVal:
		for _, t := range n.peg {
			repathArg(t, base, settle)
		}
	case *DisjunctVal:
		for _, t := range n.peg {
			repathArg(t, base, settle)
		}
	case *PrefVal:
		repathArg(n.peg, base, settle)
	case *PlusOpVal:
		for _, t := range n.peg {
			repathArg(t, base, settle)
		}
	case *FuncVal:
		for _, a := range n.peg {
			repathArg(a, base, settle)
		}
	}
}

func clonePath(v Val, path []string) Val {
	return cloneAt(v, path, false)
}

func instanceClone(v Val, path []string) Val {
	return cloneAt(v, path, true)
}

func cloneAt(v Val, path []string, deep bool) Val {
	out := clonePathRec(v, path, deep)
	out.setPosu(true)
	return out
}

func clonePathRec(v Val, path []string, deep bool) Val {
	if v == nil {
		return nil
	}
	out := clonePathKind(v, path, deep)
	out.setSrcurl(v.srcurl())
	out.setSrctext(v.srctext())
	out.setPos(v.pos())
	out.setPosu(v.posu())
	out.setCopiedBy(v.copiedBy())
	if v.written() {
		out.setWritten()
	}
	if v.fromSpread() {
		out.setFromSpread()
	}
	if nil != v.innerOf() {
		out.setInnerOf(v.innerOf())
	}
	out.setRereads(v.rereads())
	out.setDataReads(v.dataReads())
	out.setUnplaced(v.isUnplaced())
	out.setParentType(v.isParentType())
	out.setFromPlace(v.isFromPlace())
	out.setMet(out, v.metBy(v))
	if out != v {
		setSprOn(out, sprOf(v))
		out.(sprVal).setSid(v.(sprVal).getSid())
	}
	return out
}

func clonePathKind(v Val, path []string, deep bool) Val {
	switch n := v.(type) {
	case *TopVal:
		// Return a fresh TOP so marks (e.g. hide(top)) don't leak onto
		// the shared singleton.
		out := newTop()
		out.path = overlayPath(path, n.path)
		copyMarks(out, n)
		return out
	case *NilVal:
		c := *n
		c.path = cp(path)
		return &c
	case *AbsentVal:
		out := newAbsent()
		out.site.sp = n.site.sp
		out.path = overlayPath(path, n.path)
		return out
	case *ScalarVal:
		c := *n
		c.path = cp(path)
		return &c
	case *ScalarKindVal:
		c := *n
		c.path = cp(path)
		return &c
	case *MapKindVal:
		c := *n
		c.path = cp(path)
		return &c
	case *ListKindVal:
		c := *n
		c.path = cp(path)
		return &c
	case *PendingLinkVal:
		c := *n
		c.path = cp(path)
		return &c
	case *EmptyVal:
		c := *n
		c.path = cp(path)
		return &c
	case *SealVal:
		c := *n
		c.path = cp(path)
		return &c
	case *GraphAtomVal:
		c := *n
		c.path = cp(path)
		return &c
	case *RelateVal:
		c := *n
		c.path = cp(path)
		return &c
	case *ConstraintKindVal:
		c := *n
		c.path = cp(path)
		if nil != n.held {
			c.held = cloneAt(n.held, path, deep)
		}
		return &c
	case *RecurseVal:
		// The recursive residual clones per position for the same
		// reason: shared, an expansion at one instance carried the
		// DEFINITION's path into every error it raised there.
		c := *n
		c.path = cp(path)
		if nil != n.reask {
			c.reask = cloneAt(n.reask, path, deep).(*RefVal)
			c.reask.template = n.reask.template
		}
		return &c
	case *ConstraintVal:
		// Residuals are immutable after construction (constraint.go), so
		// bounds and exclusions are shared, like a ScalarKindVal's marker.
		// A waiting atom's arguments are not: a trial settles them in place.
		// One that a bag still settling has opened again is settled in a copy.
		c := *n
		c.path, c.kept, c.admits = cp(path), "", nil
		if nil != n.pending {
			args := make([]Val, len(n.pending.args))
			for i, a := range n.pending.args {
				at := a.vpath()
				if deep {
					at = path
				}
				args[i] = cloneAt(a, at, deep)
			}
			c.pending = &constraintPending{atom: n.pending.atom, args: args}
		} else if !n.refusedArg {
			c.dc = DONE
		}
		return &c
	case *ExpectVal:
		out := &ExpectVal{peg: cloneAt(n.peg, path, deep)}
		out.dc = n.dc
		out.site.sp = n.site.sp
		out.path = overlayPath(path, n.path)
		copyMarks(out, n)
		return out
	case *MapVal:
		out := newMap()
		out.dc = n.dc
		out.path = overlayPath(path, n.path)
		// The source site travels with the clone (TS Val.clone copies
		// site.row/col), so a ref-carried bag still frames at its brace.
		out.site.sp = n.site.sp
		out.closed = n.closed
		out.opened = n.opened
		out.dirSealed, out.isData = n.dirSealed, n.isData
		out.optional = append([]string{}, n.optional...)
		out.aliasKeys = append([]string{}, n.aliasKeys...)
		if n.spread != nil {
			out.spread = cloneAt(n.spread, append(cp(out.path), "&"), deep)
		}
		copyMarks(out, n)
		for _, k := range n.keys {
			out.set(k, cloneAt(n.peg[k], append(cp(path), k), deep))
		}
		return out
	case *ListVal:
		out := &ListVal{}
		out.dc = n.dc
		out.path = overlayPath(path, n.path)
		out.site.sp = n.site.sp
		out.closed = n.closed
		out.opened = n.opened
		out.dirSealed, out.isData, out.was, out.told = n.dirSealed, n.isData, n.was, n.told
		if n.spread != nil {
			out.spread = cloneAt(n.spread, append(cp(out.path), "&"), deep)
		}
		copyMarks(out, n)
		for i, e := range n.peg {
			out.peg = append(out.peg, cloneAt(e, append(cp(path), itoa(i)), deep))
		}
		return out
	case *ConjunctVal:
		out := newConjunct(nil)
		out.dc = n.dc
		out.own, out.unmade = n.own, n.unmade
		out.clash = n.clash
		out.path = overlayPath(path, n.path)
		copyMarks(out, n)
		for _, t := range n.peg {
			out.peg = append(out.peg, cloneAt(t, path, deep))
		}
		return out
	case *DisjunctVal:
		out := newDisjunct(nil)
		out.dc = n.dc
		out.path = overlayPath(path, n.path)
		copyMarks(out, n)
		for _, t := range n.peg {
			out.peg = append(out.peg, cloneAt(t, path, deep))
		}
		return out
	case *PrefVal:
		peg := n.peg
		if deep {
			peg = cloneAt(n.peg, path, true)
		}
		// `narrowed` rides with it: it is the override space the meets
		// so far have left, and resuper() reapplies it whenever the gate
		// is recomputed. Dropping it widened a pinned default back out.
		out := &PrefVal{peg: peg, superpeg: n.superpeg,
			narrowed: n.narrowed, alone: n.alone, sole: n.sole, absent: n.absent, before: n.before, rank: n.rank}
		out.dc = n.dc
		out.site.sp = n.site.sp
		out.path = overlayPath(path, n.path)
		copyMarks(out, n)
		return out
	case *RefVal:
		// rxc travels with the clone: a spread template is cloned per
		// destination, and each clone's residual must start where the
		// level it came from left off (BUGS.md §57).
		out := &RefVal{absolute: n.absolute, prefix: n.prefix, hideFound: n.hideFound, copyFound: n.copyFound,
			expansion: n.expansion, rxc: n.rxc, quoted: n.quoted, global: n.global, filed: n.filed, fileDepth: n.fileDepth,
			unbound: n.unbound, source: n.asWritten()}
		out.dc = n.dc
		out.site.sp = n.site.sp
		// A `&`-spelt path (rootPaths) overlaid on an instance's drops the marker the instance has no segment for.
		base := n.path
		if i := slices.Index(base, "&"); 0 <= i && i < len(path) && "&" != path[i] {
			base = append(cp(base[:i]), base[i+1:]...)
		}
		out.path = overlayPath(path, base)
		out.froot = landing(n, out.path)
		copyMarks(out, n)
		out.peg = append([]any{}, n.peg...)
		return out
	case *VarVal:
		out := &VarVal{peg: n.peg}
		out.dc = n.dc
		out.site.sp = n.site.sp
		out.path = overlayPath(path, n.path)
		copyMarks(out, n)
		return out
	case *PlusOpVal:
		out := &PlusOpVal{}
		out.dc = n.dc
		out.path = overlayPath(path, n.path)
		copyMarks(out, n)
		for _, t := range n.peg {
			out.peg = append(out.peg, cloneAt(t, path, deep))
		}
		return out
	case *PlaceVal:
		// A HOLE IS A POSITION. Left uncloned it kept the one path the
		// parse gave it, and the fill inserted there (fillPlace) then
		// carried its SOURCE paths into a destination that is somewhere
		// else, so a finding under the fill named a path that does not
		// exist.
		out := newPlace()
		out.dc = n.dc
		out.site.sp = n.site.sp
		out.path = overlayPath(path, n.path)
		copyMarks(out, n)
		return out
	case *FuncVal:
		out := &FuncVal{name: n.name, prepared: n.prepared, declared: n.declared, keyed: n.keyed, arrives: n.arrives, captured: n.captured, copyMade: n.copyMade, asks: n.asks}
		out.dc = n.dc
		out.site.sp = n.site.sp
		out.path = overlayPath(path, n.path)
		copyMarks(out, n)
		// A fold that keeps a refusal is framed as written, pass after pass.
		if foldFuncs[n.name] {
			out.writtenArgs = n.writtenArgs
		}
		if deep {
			args := make([]Val, 0, len(n.peg))
			for _, a := range n.peg {
				args = append(args, cloneAt(a, path, true))
			}
			out.peg = args
		} else {
			out.peg = n.peg
		}
		return out
	}
	return v
}
