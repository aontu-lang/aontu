"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.OuterFuncVal = void 0;
const err_1 = require("../err");
const FuncBaseVal_1 = require("./FuncBaseVal");
const PlaceVal_1 = require("./PlaceVal");
class OuterFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isOuterFunc = true;
    }
    funcname() {
        return 'outer';
    }
    // A written count, or none, that resolves is one no generator filled.
    resolve(ctx, args) {
        return undefined === args[0] || (0, PlaceVal_1.writtenCount)(args[0]) ?
            (0, err_1.makeNilErr)(ctx, 'hole_unbound', this, undefined, 'parse') :
            (0, PlaceVal_1.countRefused)(ctx, this, args[0]);
    }
} /* node:coverage ignore next 5 */
exports.OuterFuncVal = OuterFuncVal;
//# sourceMappingURL=OuterFuncVal.js.map