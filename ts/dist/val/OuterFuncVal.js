"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.OuterFuncVal = void 0;
const err_1 = require("../err");
const sig_1 = require("../sig");
const FuncBaseVal_1 = require("./FuncBaseVal");
class OuterFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isOuterFunc = true;
    }
    funcname() {
        return 'outer';
    }
    // A written count is filled where it stands (fillPlace), so a call
    // that resolves has a count that is not one.
    resolve(ctx, args) {
        const sig = sig_1.funcSig.outer;
        return (0, err_1.makeNilErr)(ctx, 'func_arg', this, args[0], undefined, {
            func: sig.name,
            sig: (0, sig_1.renderSig)(sig),
            arg: sig.args[0].name,
            argn: '1',
            got: args[0].canon,
        });
    }
} /* node:coverage ignore next 5 */
exports.OuterFuncVal = OuterFuncVal;
//# sourceMappingURL=OuterFuncVal.js.map