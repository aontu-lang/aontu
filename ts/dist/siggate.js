"use strict";
/* Copyright (c) 2021-2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.namesKind = namesKind;
exports.restRefuse = restRefuse;
exports.sigRefuse = sigRefuse;
const err_1 = require("./err");
const sig_1 = require("./sig");
const sigval_1 = require("./sigval");
const escape_1 = require("./escape");
const formatgrammar_1 = require("./formatgrammar");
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
// The func_arg refusal, or undefined. Asked before the call of a slot only
// a scalar can meet, and, `late`, after it of every other.
function sigRefuse(ctx, fn, args, late) {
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
        const decl = (0, sigval_1.sigDecl)(sig.name, i);
        if (decl.top || late === decl.scalarOnly) {
            continue;
        }
        const arg = args[i];
        if (undefined === arg || true === arg.isNil || true !== arg.done) {
            continue;
        }
        const shaped = (true === arg.isScalar) ||
            (true === arg.isMap) || (true === arg.isList) ||
            (true === arg.isScalarKind);
        if (shaped && !(0, sigval_1.declFits)(decl, arg)) {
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
    const decl = (0, sigval_1.sigDecl)(sig.name, fixed);
    for (let i = fixed; i < args.length; i++) {
        const arg = args[i];
        if (!(0, sigval_1.declFits)(decl, arg)) {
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
} /* node:coverage ignore next 7 */
//# sourceMappingURL=siggate.js.map