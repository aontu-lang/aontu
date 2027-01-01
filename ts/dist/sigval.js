"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.sigHooks = void 0;
exports.countReads = countReads;
exports.declFits = declFits;
exports.settledArg = settledArg;
exports.sigDecl = sigDecl;
exports.sigMember = sigMember;
exports.sigSlot = sigSlot;
exports.sigTrial = sigTrial;
exports.sigValue = sigValue;
exports.slotReads = slotReads;
const ctx_1 = require("./ctx");
const site_1 = require("./site");
const walk_1 = require("./walk");
const sig_1 = require("./sig");
Object.defineProperty(exports, "sigHooks", { enumerable: true, get: function () { return sig_1.sigHooks; } });
const admission_1 = require("./val/admission");
const genwrite_1 = require("./val/genwrite");
const operand_1 = require("./val/operand");
const ScalarKindVal_1 = require("./val/ScalarKindVal");
const top_1 = require("./val/top");
const decls = new Map();
// A string is taken whole, so no call is read in it.
const CALL = /"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|([a-z][a-z0-9]*) *\(/g;
const HOLDS = 'holds what a declaration can\'t';
function refuse(text, why) {
    return new Error('signature: a declared value ' + why + ': ' + text);
}
// One value text produced, once, when it is asked for.
function sigValue(text) {
    let decl = decls.get(text);
    if (undefined === decl) {
        decl = produce(text);
        decls.set(text, decl);
    }
    return decl;
}
function produce(text) {
    if (sigAsks(text, text, new Set())) {
        throw refuse(text, 'asks for itself');
    }
    let val = sig_1.sigHooks.parse(text);
    if (undefined === val || 0 < val.err.length) {
        throw refuse(text, 'does not parse');
    }
    if (!declarable(val)) {
        throw refuse(text, HOLDS);
    }
    (0, walk_1.walkVals)(val, (v) => {
        v.site = new site_1.Site();
        return true;
    }, new Set());
    const ctx = new ctx_1.AontuContext({ err: [] });
    val = (0, admission_1.trialMeet)(ctx, val, (0, top_1.top)());
    if (!val.done || true === val.isNil || 0 < ctx.err.length) {
        throw refuse(text, 'does not settle');
    }
    const arms = (true === val.isDisjunct ? val.peg : [val]).map((arm) => {
        const kind = sigArmKind(arm);
        if (undefined === kind) {
            throw refuse(text, HOLDS);
        }
        return { kind, val: arm };
    });
    return {
        text,
        val,
        arms,
        top: arms.some((arm) => 'top' === arm.kind),
    };
}
// Whether producing `from` would ask for `text`, through the slots of
// the functions it calls.
function sigAsks(from, text, seen) {
    return [...from.matchAll(CALL)].some((call) => sigTexts(sig_1.funcSig[call[1]]).some((slot) => text === slot ||
        (!seen.has(slot) && sigAsks(slot, text, seen.add(slot)))));
}
function sigTexts(sig) {
    return (sig?.args ?? []).flatMap((a) => (a.group ?? [a]).map((g) => g.type));
}
// Read as parsed, since a call settles to its answer.
function declarable(val) {
    let fits = true;
    (0, walk_1.walkVals)(val, (v) => {
        fits &&= true === v.isTop || true === v.isScalar || true === v.isScalarKind ||
            true === v.isMapKind || true === v.isListKind || true === v.isConstraintKind ||
            true === v.isEmptyConstraint || true === v.isList || true === v.isJunction ||
            (true === v.isConstraint && undefined === v.invalid) ||
            (true === v.isMap && 0 === v.aliasKeys.length);
        return fits;
    }, new Set());
    return fits;
}
// The kind of a settled arm, or undefined where no slot may declare it.
function sigArmKind(val) {
    return true === val.isTop ? 'top' : true === val.isScalarKind ? 'scalar' :
        true === val.isMapKind ? 'map' : true === val.isListKind ? 'list' :
            true === val.isConstraintKind && undefined === val.held ? 'constraint' :
                sigScalarOnly(val) ? 'other' : undefined;
}
function sigScalarOnly(val) {
    return true === val.isScalarKind || true === val.isScalar || true === val.isEmptyConstraint ||
        (true === val.isConstraint && undefined !== val.domain) ||
        (true === val.isConjunct && val.peg.some(sigScalarOnly) && !val.peg.some((v) => true === v.isMap || true === v.isList || true === v.isMapKind || true === v.isListKind));
}
// Slot `i` of a builtin. A slot at or past a rest argument is the rest.
function sigSlot(fn, i) {
    const args = sig_1.funcSig[fn]?.args ?? [];
    const rest = args.findIndex((a) => true === a.rest);
    return args[-1 < rest && rest < i ? rest : i];
}
// The mode and the type slot `i` is read by, a group's by position.
function sigMember(fn, i) {
    const slot = sigSlot(fn, i);
    const group = slot?.group;
    return undefined === group ? slot :
        group[(i - sig_1.funcSig[fn].args.indexOf(slot)) % group.length];
}
// The declared value of slot `i`.
function sigDecl(fn, i) {
    const type = sigMember(fn, i)?.type;
    return undefined === type ? undefined : sigValue(type);
}
// The argument of slot `i` read by value, or undefined where that is no
// value of the one the slot declares.
function slotReads(fn, i, arg) {
    const decl = sigDecl(fn, i);
    if (decl.top) {
        return arg;
    }
    const read = (0, operand_1.operandOf)(arg);
    return declFits(decl, read) ||
        (isConstraint(read) && decl.arms.some((arm) => 'constraint' === arm.kind)) ? read : undefined;
}
function isConstraint(v) {
    return true === v.isConstraint || true === v.isEmptyConstraint || true === v.isGraphAtom;
}
// The count of slot `i` read by value, a kind or a constraint as its meet
// with the one the slot declares, or undefined where that is no count. What
// asks more of a number than where it lies would be lost in a count.
function countReads(fn, i, arg) {
    const decl = sigDecl(fn, i);
    const read = (0, operand_1.operandOf)(arg);
    if (true !== read.isScalarKind && (true !== read.isConstraint || !countable(read))) {
        return declFits(decl, read) ? read : undefined;
    }
    const ctx = new ctx_1.AontuContext({ err: [] });
    const met = (0, admission_1.trialMeet)(ctx, decl.val.clone(ctx, { dup: true }), read);
    return true === met.isNil || 0 < ctx.err.length ? undefined : met;
}
function countable(c) {
    return 'number' === c.domain && undefined === c.count && !c.uniq && 0 === c.res.length +
        c.fmts.length + c.uniqBy.length + c.musts.length + c.nofs.length + c.whens.length +
        c.contains.length + c.rests.length;
}
// A nil is settled too: no data makes a value of it.
function settledArg(v) {
    return true === v.isNil || true === v.isScalar || true === v.isMap || true === v.isList;
}
// A scalar is tried against the whole value, not arm by arm: a choice
// left open between different results is refused.
function declFits(decl, arg) {
    if (decl.top || (true !== arg?.isScalar && true !== arg?.isMap && true !== arg?.isList)) {
        return decl.top;
    }
    return true === arg.isScalar && decl.arms.some((arm) => 'other' === arm.kind) ?
        sigTrial(decl.val, arg) : decl.arms.some((arm) => armFits(arm, arg));
}
// A bare kind is answered by comparing kinds, which costs far less than
// a trial. No settled value meets the bare kind `constraint`.
function armFits(arm, arg) {
    return 'map' === arm.kind ? true === arg.isMap :
        'list' === arm.kind ? true === arg.isList :
            'scalar' === arm.kind && true === arg.isScalar && kindFits(arm.val, arg);
}
function kindFits(kind, arg) {
    return (0, ScalarKindVal_1.kindSubsumes)(kind.peg, arg.superior().peg) &&
        ('' !== arg.peg || true === kind.emptyOk || String !== kind.peg);
}
// The document `value & arg`, in a context of its own. Generation is the
// judge: only there are `string & ""` and a path's spelling refused.
function sigTrial(value, arg) {
    const ctx = new ctx_1.AontuContext({ err: [] });
    const out = (0, genwrite_1.genPlain)((0, admission_1.trialMeet)(ctx, value.clone(ctx, { dup: true }), arg), ctx);
    return undefined !== out && 0 === ctx.err.length;
} /* node:coverage ignore next 19 */
//# sourceMappingURL=sigval.js.map