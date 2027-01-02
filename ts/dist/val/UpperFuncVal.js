"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.UpperFuncVal = void 0;
const err_1 = require("../err");
const valutil_1 = require("../val/valutil");
const caserange_1 = require("./caserange");
const FuncBaseVal_1 = require("./FuncBaseVal");
class UpperFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isUpperFunc = true;
    }
    make(_ctx, spec) {
        return new UpperFuncVal(spec);
    }
    funcname() {
        return 'upper';
    }
    resolve(ctx, args) {
        const arg = args[0];
        const oldpeg = arg.peg;
        const start = (0, caserange_1.rangeArg)(args[1]);
        const len = (0, caserange_1.rangeArg)(args[2]);
        const ranged = undefined !== start || undefined !== len;
        if (ranged &&
            (Number.isNaN(start) || Number.isNaN(len) ||
                'string' !== typeof oldpeg)) {
            return this.place((0, err_1.makeNilErr)(ctx, 'invalid-arg', arg));
        }
        const peg = 'string' === typeof oldpeg ?
            (0, caserange_1.caseRange)(oldpeg, start ?? 0, len ?? -1, true) :
            'number' === typeof oldpeg ? Math.ceil(oldpeg) :
                'bigint' === typeof oldpeg ? oldpeg : oldpeg.ceil();
        // The ceiling keeps the argument's kind: upper(2) is an integer
        // 2, upper(1.1) is a number 2.
        return this.place((0, valutil_1.makeScalarLike)(peg, arg));
    }
} /* node:coverage ignore next 6 */
exports.UpperFuncVal = UpperFuncVal;
//# sourceMappingURL=UpperFuncVal.js.map