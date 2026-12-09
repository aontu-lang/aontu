"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.SCALAR_TYPES = void 0;
exports.readScalar = readScalar;
exports.scalarType = scalarType;
const formatgrammar_1 = require("./formatgrammar");
const numcmp_1 = require("./val/numcmp");
const DIGITS = /^[0-9]+$/;
// A pre-release identifier of digits is numeric, and below any other.
function cmpIdent(a, b) {
    const an = DIGITS.test(a);
    const bn = DIGITS.test(b);
    return an && bn ? (0, numcmp_1.cmpDigits)(a, b) : an ? -1 : bn ? 1 : a < b ? -1 : a > b ? 1 : 0;
}
// The core, and the pre-release identifiers where there are any; the
// build is no part of precedence.
function semverParts(s) {
    const plus = s.indexOf('+');
    const v = -1 === plus ? s : s.slice(0, plus);
    const dash = v.indexOf('-');
    return -1 === dash ? [v.split('.'), undefined] :
        [v.slice(0, dash).split('.'), v.slice(dash + 1).split('.')];
}
// Precedence, by section 11 of semver.org 2.0.0.
function semverOrder(a, b) {
    const [ac, ap] = semverParts(a);
    const [bc, bp] = semverParts(b);
    for (let i = 0; i < 3; i++) {
        const c = (0, numcmp_1.cmpDigits)(ac[i], bc[i]);
        if (0 !== c) {
            return Math.sign(c);
        }
    }
    if (undefined === ap || undefined === bp) {
        return undefined === ap ? (undefined === bp ? 0 : 1) : -1;
    }
    for (let i = 0; i < ap.length && i < bp.length; i++) {
        const c = cmpIdent(ap[i], bp[i]);
        if (0 !== c) {
            return Math.sign(c);
        }
    }
    return ap.length === bp.length ? 0 : ap.length < bp.length ? -1 : 1;
}
const SEMVER = {
    name: 'semver',
    grammar: 'semver',
    canon: (text) => text,
    order: semverOrder,
};
const SCALAR_TYPES = [SEMVER];
exports.SCALAR_TYPES = SCALAR_TYPES;
const grammars = new Map();
// The type of a kind marker, or of a type's name.
function scalarType(marker) {
    return SCALAR_TYPES.find((t) => marker === t || marker === t.name);
}
// The canonical text of the value the text spells, or why it spells none.
function readScalar(t, text) {
    let gs = grammars.get(t);
    if (undefined === gs) {
        gs = (0, formatgrammar_1.formatOf)(t.grammar)[0]?.gs;
        grammars.set(t, gs);
    }
    const why = (0, formatgrammar_1.grammarWhy)(gs, text);
    return undefined === why ? [t.canon(text), undefined] : [undefined, why];
} /* node:coverage ignore next 9 */
//# sourceMappingURL=scalartype.js.map