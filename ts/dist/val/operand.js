"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.operandOf = operandOf;
exports.textOf = textOf;
// A call reads a preference as its value, and arms that all hold one value as that value (rulings 99 and 113).
function operandOf(v) {
    while (v?.isPref) {
        v = v.peg;
    }
    if (true === v?.isDisjunct) {
        const arms = v.peg.filter((m) => true !== m.parentType).map(operandOf);
        if (0 < arms.length && arms.every((m) => arms[0].same(m))) {
            return arms[0];
        }
    }
    return v;
}
// The string a call on text reads, by value as any operand is. A path is a string too.
function textOf(v) {
    const s = operandOf(v);
    return true === s?.isScalar && 'string' === typeof s.peg ? s.peg : undefined;
} /* node:coverage ignore next 6 */
//# sourceMappingURL=operand.js.map