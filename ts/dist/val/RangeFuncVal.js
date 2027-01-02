"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.RangeFuncVal = void 0;
const err_1 = require("../err");
const FuncBaseVal_1 = require("./FuncBaseVal");
const IntegerVal_1 = require("./IntegerVal");
const ListVal_1 = require("./ListVal");
class RangeFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isRangeFunc = true;
    }
    make(_ctx, spec) {
        return new RangeFuncVal(spec);
    }
    funcname() {
        return 'range';
    }
    resolve(ctx, args) {
        const n = args[0].peg;
        // A call resolved again at its place is counted once.
        const made = ctx._trials;
        const key = 'range ' + JSON.stringify(ctx.path) + ' ' + n;
        if (!made.memo.has(key)) {
            if (ctx.budget.range < made.range + Number(n)) {
                return this.place((0, err_1.makeNilErr)(ctx, 'range_budget', this, undefined, undefined, {
                    budget: String(ctx.budget.range),
                }));
            }
            made.range += Number(n);
            made.memo.set(key, true);
        }
        const peg = [];
        for (let i = 0; i < n; i++) {
            peg.push(new IntegerVal_1.IntegerVal({ peg: i }, ctx.descend(String(i))));
        }
        return this.place(new ListVal_1.ListVal({ peg }, ctx));
    }
} /* node:coverage ignore next 5 */
exports.RangeFuncVal = RangeFuncVal;
//# sourceMappingURL=RangeFuncVal.js.map