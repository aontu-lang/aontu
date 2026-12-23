"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.CopyFuncVal = void 0;
const err_1 = require("../err");
const FuncBaseVal_1 = require("./FuncBaseVal");
const SealVal_1 = require("./SealVal");
class CopyFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isCopyFunc = true;
        this.mark.type = false;
        this.mark.hide = false;
    }
    make(_ctx, spec) {
        return new CopyFuncVal(spec);
    }
    funcname() {
        return 'copy';
    }
    prepare(_ctx, _args) {
        return null;
    }
    resolve(ctx, args) {
        const val = args?.[0];
        return null == val || null == ctx ?
            (0, err_1.makeNilErr)(ctx, 'invalid-arg', this) :
            (0, SealVal_1.plainCopy)(val.clone(ctx, { dup: true }), false);
    }
} /* node:coverage ignore next 6 */
exports.CopyFuncVal = CopyFuncVal;
//# sourceMappingURL=CopyFuncVal.js.map