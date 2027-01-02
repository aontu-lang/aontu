"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.HideFuncVal = void 0;
const utility_1 = require("../utility");
const FuncBaseVal_1 = require("./FuncBaseVal");
class HideFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isHideFunc = true;
        // The function does not mark itself!
        this.mark.type = false;
        this.mark.hide = false;
    }
    make(_ctx, spec) {
        return new HideFuncVal(spec);
    }
    funcname() {
        return 'hide';
    }
    resolve(ctx, args) {
        let out = args[0];
        if (!out.isNil) {
            out = out.clone(ctx);
            (0, utility_1.walk)(out, (_key, val) => {
                val.mark.hide = true;
                return val;
            });
        }
        return out;
    }
} /* node:coverage ignore next 6 */
exports.HideFuncVal = HideFuncVal;
//# sourceMappingURL=HideFuncVal.js.map