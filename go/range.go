/* Copyright (c) 2026 Richard Rodger, MIT License */

package aontu

import (
	"fmt"
	"math/big"
	"strings"
)

// rangeFunc is range(n). Twin of ts/src/val/RangeFuncVal.ts.
func rangeFunc(ctx *Ctx, f *FuncVal, base []string, args []Val) Val {
	arg := args[0]
	n := big.NewInt(-1)
	if sv, ok := arg.(*ScalarVal); ok && KindBigInteger == sv.kind {
		n.Set(sv.peg.(*big.Int))
	} else if ok && KindInteger == sv.kind {
		n.SetInt64(sv.peg.(int64))
	}

	if n.Sign() < 0 {
		sig := funcSig["range"]
		return makeNilErrFull(ctx, "func_arg", f, arg, "", map[string]string{
			"func": sig.Name,
			"sig":  renderSig(sig),
			"arg":  sig.Args[0].Name,
			"argn": "1",
			"got":  arg.Canon(),
		})
	}

	budget := ctx.budgetRange
	if 0 == budget {
		budget = trialBudget
	}
	// A call resolved again at its place is counted once.
	made := ctx.trialsOf()
	key := fmt.Sprintf("range %s %s", strings.Join(base, "\x00"), n.String())
	if !made.memo[key] {
		if big.NewInt(int64(budget-made.ranged)).Cmp(n) < 0 {
			return makeNilErrFull(ctx, "range_budget", f, nil, "", map[string]string{
				"budget": itoa(budget),
			})
		}
		made.ranged += int(n.Int64())
		made.memo[key] = true
	}

	count := int(n.Int64())
	elems := make([]Val, 0, count)
	for i := 0; i < count; i++ {
		elems = append(elems, newInteger(int64(i)))
	}
	out := newList(elems)
	out.setvpath(cp(base))
	return out
}
