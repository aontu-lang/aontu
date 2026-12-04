"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.caseSpan = caseSpan;
exports.caseRange = caseRange;
exports.rangeArg = rangeArg;
const INDEX_MIN = -(2n ** 63n);
const INDEX_MAX = 2n ** 63n - 1n;
// The half-open code-point span [lo, hi) a (start, len) selects over a string of `n` code points.
function caseSpan(n, start, len) {
    const span = len < 0 ? n : len;
    if (0 <= start) {
        const lo = Math.min(start, n);
        return [lo, Math.min(lo + span, n)];
    }
    const hi = Math.max(0, n + start);
    return [Math.max(0, hi - span), hi];
}
// `text` with the selected run cased, and the rest verbatim, code point for code point.
function caseRange(text, start, len, up) {
    const cps = Array.from(text);
    const [lo, hi] = caseSpan(cps.length, start, len);
    if (hi <= lo) {
        return text;
    }
    const mid = cps.slice(lo, hi).join('');
    return cps.slice(0, lo).join('') +
        (up ? mid.toUpperCase() : mid.toLowerCase()) +
        cps.slice(hi).join('');
}
function rangeArg(v) {
    if (null == v) {
        return undefined;
    }
    const p = (true === v?.isScalar) ? v.peg : undefined;
    // The kind decides, not the digits: the float `1.0` is no index.
    if (true === v.isInteger) {
        return p;
    }
    // A biginteger that fits the integer leaf is the same index. Past what a number holds exactly, both ends clamp.
    if ('bigint' === typeof p && INDEX_MIN <= p && p <= INDEX_MAX) {
        return Number(p);
    }
    return NaN;
}
//# sourceMappingURL=caserange.js.map