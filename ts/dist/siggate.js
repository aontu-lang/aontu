"use strict";
/* Copyright (c) 2021-2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.argRefusal = argRefusal;
exports.refusedAt = refusedAt;
exports.namesKind = namesKind;
exports.sigArgs = sigArgs;
const err_1 = require("./err");
const sig_1 = require("./sig");
const sigval_1 = require("./sigval");
const escape_1 = require("./escape");
const formatgrammar_1 = require("./formatgrammar");
const operand_1 = require("./val/operand");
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
// The refusal of argument `i`, which names it as it arrived.
function argRefusal(ctx, fn, i, arg) {
    const name = fn.funcname();
    return namesKind(name, i, (0, operand_1.operandOf)(arg)) ? (0, err_1.makeNilErr)(ctx, 'name_kind', fn, arg) :
        (0, err_1.makeNilErr)(ctx, 'func_arg', fn, arg, undefined, {
            func: name,
            sig: (0, sig_1.renderSig)(sig_1.funcSig[name]),
            arg: (0, sigval_1.sigSlot)(name, i).name,
            argn: '' + (i + 1),
            got: arg.canon,
        });
}
// The same, standing at the call itself.
function refusedAt(ctx, fn, i, arg) {
    const nil = argRefusal(ctx, fn, i, arg);
    nil.path = fn.path;
    const { row, col, url, len, src } = fn.site;
    Object.assign(nil.site, { row, col, url, len, src });
    return nil;
}
// What a capture made of its argument, the path or its own refusal of it.
function captured(fn, arg) {
    return true === arg.isPath ||
        (true === arg.isNil && 'path_address' === arg.why && arg === fn.peg[0]);
}
const UNASKED = ['trial', 'template'];
// The arguments as the function reads them, or the refusal of the first
// that is no value of its slot.
function sigArgs(ctx, fn, args) {
    const name = fn.funcname();
    const out = [];
    for (let i = 0; i < args.length; i++) {
        const arg = args[i];
        const mode = (0, sigval_1.sigSlot)(name, i).mode;
        const read = UNASKED.includes(mode) || true !== arg.done ||
            ('capture' === mode && captured(fn, arg)) ? arg : (0, sigval_1.slotReads)(name, i, arg);
        if (undefined === read) {
            return { args, refused: argRefusal(ctx, fn, i, arg) };
        }
        out.push(read);
    }
    return { args: out };
} /* node:coverage ignore next 8 */
//# sourceMappingURL=siggate.js.map