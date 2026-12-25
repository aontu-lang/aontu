package aontu

import (
	"testing"
)

// A peer list that is already done is paired by the elements that stand,
// which a hidden element is not.
func TestListPairsADonePeerByItsStandingElements(t *testing.T) {
	hidden := newScalar(KindInteger, int64(9))
	hidden.setMarkHide(true)
	peer := newList([]Val{newScalar(KindInteger, int64(1)), hidden, newScalar(KindInteger, int64(2))})
	peer.setDc(DONE)
	l := newList([]Val{newScalar(KindInteger, int64(1)), newScalar(KindInteger, int64(2))})
	out, ok := l.Unify(peer, &Ctx{}).(*ListVal)
	if !ok || 2 != len(out.peg) || "1" != out.peg[0].Canon() || "2" != out.peg[1].Canon() {
		t.Fatalf("[1, 2] & done [1, hide(9), 2]: got %v", out)
	}
}

// A spread list meets a done peer's element past its own; one that reads
// as a maybe still to decide leaves the list waiting.
func TestSpreadListWaitsOnAnElementThatReadsUndecided(t *testing.T) {
	l := newList(nil)
	l.spread = newScalarKind(KindInteger)
	pe := newConjunct([]Val{newFunc("maybe", []Val{newRef([]any{"gone"}, true)}), top()})
	peer := newList([]Val{pe})
	peer.setDc(DONE)
	out := l.Unify(peer, &Ctx{})
	if DONE == out.Dc() {
		t.Fatalf("[&: integer] & done [maybe($.gone) & top]: settled as %v", out)
	}
}

func TestWrapSettledWaitsOnTheWrappersOtherArguments(t *testing.T) {
	if wrapSettled([]Val{newMap(), newRef([]any{"r"}, true)}, false) {
		t.Fatalf("meta({}, $.r): settled while $.r waits")
	}
}

// A meet made during evaluation holds no path, so where it stands is said.
func TestReadsOwnArmByThePlaceItStandsAt(t *testing.T) {
	arm := newDisjunct([]Val{&RefVal{absolute: true, peg: []any{"v", "x"}}, newInteger(1)})
	meet := newConjunct([]Val{arm, newScalarKind(KindInteger)})
	if !readsOwnArm(meet, []string{"v"}) || readsOwnArm(meet, []string{"w"}) {
		t.Fatalf("$.v.x | 1 beside integer: reads its own place at $.v alone")
	}
}

// Each maybe() asked since a reading began is led back to where that reading is, so what it read stands for nothing yet.
func TestMaybeReadsNothingFromAReadingThatLeadsBack(t *testing.T) {
	out, err := New().UnifyVars("x: {k: {}, &: {d: .b, a: *maybe(.b) | 1, b: .c, c: *.a | integer}}", nil)
	if nil != err {
		t.Fatal(err)
	}
	k := out.(*MapVal).peg["x"].(*MapVal).peg["k"].(*MapVal)
	if d, b := k.peg["d"].Canon(), k.peg["b"].Canon(); d != b {
		t.Fatalf("d: .b reads %s, and b holds %s", d, b)
	}
}
