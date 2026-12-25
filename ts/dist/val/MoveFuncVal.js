"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.MoveFuncVal = void 0;
const err_1 = require("../err");
const FuncBaseVal_1 = require("./FuncBaseVal");
const PrefFuncVal_1 = require("./PrefFuncVal");
class MoveFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isMoveFunc = true;
    }
    make(_ctx, spec) {
        return new MoveFuncVal(spec);
    }
    funcname() {
        return 'move';
    }
    prepare(_ctx, _args) {
        return null;
    }
    // What is moved away is the value a path names, a rider, a mark or a seal around the path read through.
    resolve(ctx, args) {
        if (undefined === args[0] || args[0].isNil) {
            return args[0] ?? (0, err_1.makeNilErr)(ctx, 'arg', this);
        }
        const src = args[0].clone(ctx, { dup: true });
        let named = src;
        while (true === named?.isFunc && FuncBaseVal_1.WRAPPERS.has(named.funcname())) {
            named = named.peg[0];
        }
        if (true === named?.isRef) {
            named.mark._hide_found = true;
        }
        return this.place(new PrefFuncVal_1.PrefFuncVal({ peg: [src] }, ctx));
    }
} /* node:coverage ignore next 6 */
exports.MoveFuncVal = MoveFuncVal;
//# sourceMappingURL=MoveFuncVal.js.map