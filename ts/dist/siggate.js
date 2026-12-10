"use strict";
/* Copyright (c) 2021-2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.namesKind = namesKind;
exports.restRefuse = restRefuse;
exports.sigRefuse = sigRefuse;
const err_1 = require("./err");
const sig_1 = require("./sig");
const ScalarKindVal_1 = require("./val/ScalarKindVal");
const scalartype_1 = require("./scalartype");
const escape_1 = require("./escape");
const formatgrammar_1 = require("./formatgrammar");
const SIG_KIND = new Map([
    ['string', String],
    ['number', Number],
    ['integer', ScalarKindVal_1.Integer],
    ['float', ScalarKindVal_1.Float],
    ['biginteger', ScalarKindVal_1.BigInteger],
    ['bigdecimal', ScalarKindVal_1.BigDecimal],
    ['boolean', Boolean],
    ['path', ScalarKindVal_1.Path],
    ...scalartype_1.SCALAR_TYPES.map((t) => [t.name, t]),
]);
function gateWords(type) {
    const out = [];
    for (const word of type.split('|')) {
        const marker = SIG_KIND.get(word);
        if (undefined === marker) {
            return undefined;
        }
        out.push(marker);
    }
    return out;
}
// The declared type admits a driven Val when the Val is a concrete
// scalar whose leaf kind is, or sits below, one of the declared
// words -- the same walk subsumption makes, so `number` admits every
// numeric leaf, and `string` admits neither a path nor a semver value.
function admits(markers, arg) {
    const leaf = arg.superior?.();
    if (true !== arg.isScalar || true !== leaf?.isScalarKind) {
        return false;
    }
    for (const marker of markers) {
        if (marker === leaf.peg || (0, ScalarKindVal_1.kindSubsumes)(marker, leaf.peg)) {
            return true;
        }
    }
    return false;
}
// Whether a call takes a word as a name in a slot.
const NAME_SLOTS = {
    at: (i) => 0 < i,
    esc: (i, word) => 1 === i && (0, escape_1.isEscVariant)(word),
    usc: (i, word) => 1 === i && (0, escape_1.isEscVariant)(word),
    format: (_i, word) => undefined !== (0, formatgrammar_1.formatOf)(word)[0],
    pick: (i) => 1 === i,
    sort: (i) => 1 === i,
    unique: () => true,
    inverse: () => true,
};
// A kind where the call takes its word, quoted, as a name: a bare word
// that is a kind is the kind, never a name (`name_kind`).
function namesKind(call, i, arg) {
    const kind = true === arg?.isScalarKind || true === arg?.isMapKind ||
        true === arg?.isListKind || true === arg?.isConstraintKind || true === arg?.isTop;
    return kind && true === NAME_SLOTS[call]?.(i, arg.canon);
}
// The gate. Answers the func_arg refusal, or undefined to let the
// call resolve.
function sigRefuse(ctx, fn, args) {
    const sig = sig_1.funcSig[fn.funcname()];
    // key() reads its level off the written peg and `key_level` names
    // what is wrong with a bad one; the gate leaves the meaning where
    // it lives.
    if (undefined === sig || 'key' === sig.name) {
        return undefined;
    }
    for (let i = 0; i < sig.args.length; i++) {
        const a = sig.args[i];
        if (true === a.rest) {
            break;
        }
        if ('value' !== a.mode) {
            continue;
        }
        const markers = gateWords(a.type);
        if (undefined === markers) {
            continue;
        }
        const arg = args[i];
        if (undefined === arg || true === arg.isNil || true !== arg.done) {
            continue;
        }
        const shaped = (true === arg.isScalar) ||
            (true === arg.isMap) || (true === arg.isList) ||
            (true === arg.isScalarKind);
        if (shaped && !admits(markers, arg)) {
            return namesKind(sig.name, i, arg) ? (0, err_1.makeNilErr)(ctx, 'name_kind', fn, arg) :
                (0, err_1.makeNilErr)(ctx, 'func_arg', fn, arg, undefined, {
                    func: sig.name,
                    sig: (0, sig_1.renderSig)(sig),
                    arg: a.name,
                    argn: '' + (i + 1),
                    got: arg.canon,
                });
        }
    }
    return undefined;
}
// The gate stops at a rest argument; a call that reads its rest as data
// asks for each one here.
function restRefuse(ctx, fn, args) {
    const sig = sig_1.funcSig[fn.funcname()];
    const fixed = sig.args.length - 1;
    const rest = sig.args[fixed];
    const markers = gateWords(rest.type);
    for (let i = fixed; i < args.length; i++) {
        const arg = args[i];
        if (!admits(markers, arg)) {
            return namesKind(sig.name, i, arg) ? (0, err_1.makeNilErr)(ctx, 'name_kind', fn, arg) :
                (0, err_1.makeNilErr)(ctx, 'func_arg', fn, arg, undefined, {
                    func: sig.name,
                    sig: (0, sig_1.renderSig)(sig),
                    arg: rest.name,
                    argn: '' + (i + 1),
                    got: arg.canon,
                });
        }
    }
    return undefined;
} /* node:coverage ignore next 6 */
//# sourceMappingURL=siggate.js.map