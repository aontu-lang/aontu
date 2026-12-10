"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.TypedVal = void 0;
const ScalarVal_1 = require("./ScalarVal");
// A value of a scalar type of ts/src/scalartype.ts: its kind is the
// type, and its peg the value's canonical text.
class TypedVal extends ScalarVal_1.ScalarVal {
    constructor() {
        super(...arguments);
        this.isTyped = true;
    }
    // The call is the literal, so canon writes it back.
    get canon() {
        return this.kind.name + '(' + JSON.stringify(this.peg) + ')';
    }
} /* node:coverage ignore next 5 */
exports.TypedVal = TypedVal;
//# sourceMappingURL=TypedVal.js.map