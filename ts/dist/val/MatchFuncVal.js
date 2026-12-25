"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.given = exports.KeyedFuncVal = exports.MatchFuncVal = void 0;
exports.effectiveScrutinee = effectiveScrutinee;
exports.defaulted = defaulted;
exports.generates = generates;
exports.heldToMatch = heldToMatch;
const err_1 = require("../err");
const unify_1 = require("../unify");
const walk_1 = require("../walk");
const top_1 = require("./top");
const BagVal_1 = require("./BagVal");
const PrefVal_1 = require("./PrefVal");
const FuncBaseVal_1 = require("./FuncBaseVal");
const ConstraintVal_1 = require("./ConstraintVal");
const RefVal_1 = require("./RefVal");
const subsume_1 = require("../subsume");
const admission_1 = require("./admission");
const Val_1 = require("./Val");
function effectiveScrutinee(v) {
    let out = v;
    if (true === out?.isDisjunct && Array.isArray(out.peg)) {
        const prefs = out.peg.filter((m) => true === m?.isPref);
        if (0 === prefs.length) {
            return v;
        }
        out = prefs.reduce((a, b) => b.rank < a.rank ? b : a);
    }
    return (0, PrefVal_1.prefInnerPeg)(out);
}
// What a selection is made by, as the output reads it: a scalar, or a bag
// whose output members are such; a nil or an absence goes on as before.
function generates(v) {
    const s = effectiveScrutinee(v);
    const unseen = (k, c) => true === c.mark?.type || true === c.mark?.hide ||
        true === s.optionalKeys?.includes(k) || true === s.aliasKeys?.includes(k);
    return true === s?.isScalar || true === s?.isNil || true === s?.isAbsent ||
        ((true === s?.isMap || true === s?.isList) &&
            Object.entries(s.peg).every(([k, c]) => unseen(k, c) || generates(c)));
}
// A default the data could still replace: the scrutinee is read again until the document settles.
function defaulted(v) {
    const s = effectiveScrutinee(v);
    return s !== v || ((true === s?.isMap || true === s?.isList) && Object.values(s.peg).some(defaulted));
}
// What the document gives, rather than a kind or a default the data may replace.
const given = (v) => generates(v) && !defaulted(v);
exports.given = given;
function below(scrutinee, pattern) {
    const state = { profile: 'values', findings: [], generalUrl: '', specificUrl: '', pairs: (0, subsume_1.newPairs)() };
    return 'yes' === (0, subsume_1.subsumeNode)(state, [], pattern, scrutinee);
}
// The scrutinee as the output reads it: a member the generated value leaves out is no member.
function outputOf(v, own, ctx) {
    if (true !== v?.isMap || null == own || 'object' !== typeof own || Array.isArray(own)) {
        return v;
    }
    const out = v.clone(ctx);
    const peg = (0, BagVal_1.keyTable)();
    for (const k of Object.keys(out.peg)) {
        if (Object.prototype.hasOwnProperty.call(own, k)) {
            peg[k] = outputOf(out.peg[k], own[k], ctx);
        }
    }
    out.peg = peg;
    out.optionalKeys = out.optionalKeys.filter((k) => undefined !== peg[k]);
    return out;
}
// Once the tree settles, a path that waits on a match the schema leaves to the data, or on a `+` (ruling 147), and
// each path such a match holds, read where the match stands, is held to what the place supplies (ruling 124). A match
// whose scrutinee or a pattern reads the match's own place is the data's to settle, its results with it.
function heldToMatch(ctx, res) {
    const untaken = ctx.untaken;
    (0, PrefVal_1.strictRefs)(res, (ref, at) => {
        const to = ref.plainRefPath(at);
        if (undefined !== to && (0, PrefVal_1.awaitedAt)(res, to)) {
            (0, Val_1.noteUntaken)(untaken, ref, at);
        }
    }, undefined, false, false, (match, tmpl) => {
        if (!match.readsOwn()) {
            (0, PrefVal_1.strictRefs)((0, PrefVal_1.placed)(match, ctx, match.path), (ref, at) => (0, Val_1.noteUntaken)(untaken, ref, at), undefined, false, tmpl);
        }
    });
}
class MatchFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isMatchFunc = true;
        this.staged = true;
        this.chooses = true;
    }
    clone(ctx, spec) {
        const out = super.clone(ctx, spec);
        out.asks = this.asks;
        return out;
    }
    funcname() {
        return 'match';
    }
    callname() {
        return 'match';
    }
    prepare(_ctx, _args) {
        return null;
    }
    hasDefault() {
        return 0 === this.peg.length % 2;
    }
    // The scrutinee and each pattern.
    choice() {
        return this.peg.filter((_, i) => 0 === i || (1 === i % 2 && !this.defaultAt(i)));
    }
    // The same, as written.
    asked() {
        return this.asks ?? this.choice();
    }
    readsOwn() {
        return this.choice().some((arg) => (0, ConstraintVal_1.readsPlace)(arg, this.path));
    }
    // The results the data could take, each read where the match stands.
    results(ctx) {
        return this.peg.filter((_, i) => 0 < i && (0 === i % 2 || this.defaultAt(i)))
            .map((result) => (0, PrefVal_1.placed)(result, ctx, this.path));
    }
    defaultAt(i) {
        return this.hasDefault() && i === this.peg.length - 1;
    }
    unify(peer, ctx) {
        const out = this.drive(peer, ctx) && this.due(ctx) ? super.unify(peer, ctx) : undefined;
        // What holds a recursion is taken once the document settles, as maybe() takes it.
        return undefined === out || (!ctx.settle && (0, walk_1.holdsRecurse)(out)) ? this.residuate(peer, ctx) : out;
    }
    // Nothing changes a scalar, so a match that chooses by one waits only in a default or read by place.
    due(ctx) {
        return ctx.settle || (true === this.peg[0].isScalar && !ctx._starred && !(0, RefVal_1.byPlace)(this));
    }
    // The result as written that the schema settles a copy on, a nil where it takes none, or none while the data
    // could still choose (ruling 142).
    settledOn(ctx) {
        const at = ctx.clone({ path: this.path });
        const copy = (0, PrefVal_1.placed)(this, at, this.path);
        return (0, FuncBaseVal_1.inTrial)(at, () => copy.drive((0, top_1.top)(), at) ? copy.resolve(at, copy.peg) : undefined);
    }
    // The scrutinee and the PATTERNS are driven; the results are not (see the header), and the odd positions one at a
    // time. A path to the match's own place reads the peer held there; a scrutinee waits, read again, until it generates
    // a value or no data could change the arm it takes (ruling 87).
    drive(peer, ctx) {
        const beside = ctx._besideAt?.get(this.path.join('\u0000'));
        ctx.readsAt(['\u0001' + this.path.join('\u0000')]);
        const at = peer.isTop ? beside?.[0] ?? beside?.[1] : peer;
        const held = undefined === at ? ctx : ctx.holdCall(this.path, at, beside?.[1]);
        this.asks ??= this.choice().map((arg) => arg.done ? arg : arg.clone(ctx, { dup: true }));
        const scrut = this.peg[0].done ? undefined : this.peg[0].clone(ctx, { dup: true });
        let ready = this.driveStagedArgs(held, 1, true);
        const open = ready && (!generates(this.peg[0]) || (!ctx.settle && defaulted(this.peg[0])));
        const last = this.peg.length - (this.hasDefault() ? 1 : 0);
        for (let i = 1; i < last; i += 2) {
            const arg = this.peg[i];
            const own = (0, ConstraintVal_1.readsPlace)(arg, this.path);
            // A pattern reads as the scrutinee does, and one that reads the match's own place once that has settled.
            if (!arg.done && (!own || ctx.settle)) {
                const pctx = (0, FuncBaseVal_1.feeding)(own ? held : ctx, this.path);
                pctx.argsnap = true;
                const next = (0, unify_1.driveArg)(pctx, arg.clone(ctx, { dup: true }));
                this.peg[i] = (0, unify_1.overOpen)(next) ? arg : next;
            }
            ready = ready && true === this.peg[i].done && !(0, FuncBaseVal_1.awaitsCall)(ctx, this.peg[i], this.path);
        }
        if (open && !(ready && this.certain(ctx))) {
            this.peg[0] = scrut ?? this.peg[0];
            ready = false;
        }
        return ready;
    }
    // The first arm the scrutinee shares a value with is taken where every value it admits satisfies the pattern.
    certain(ctx) {
        const last = this.peg.length - (this.hasDefault() ? 1 : 0);
        for (let i = 1; i < last; i += 2) {
            if (undefined !== (0, FuncBaseVal_1.trialUnify)(ctx, this.peg[0].clone(ctx), this.peg[i].clone(ctx))) {
                return below(this.peg[0], this.peg[i]);
            }
        }
        return true;
    }
    // The paths of the results not taken still have to name something once the document settles (ruling 107), but not a
    // spread an emit leaves to its node, which nothing reads there (ruling 146).
    taking(ctx, args, taken) {
        const untaken = ctx.untaken;
        if (undefined !== untaken) {
            const last = args.length - (this.hasDefault() ? 1 : 0);
            const results = this.hasDefault() ? [last] : [];
            for (let ri = 2; ri < last; ri += 2) {
                results.push(ri);
            }
            for (const ri of results.filter((ri) => ri !== taken)) {
                (0, PrefVal_1.strictRefs)((0, PrefVal_1.placed)(args[ri], ctx), (ref, at) => true === ref.unbound || (0, Val_1.noteUntaken)(untaken, ref, at));
            }
        }
        return (0, PrefVal_1.placed)(args[taken], ctx);
    }
    resolve(ctx, args) {
        const read = effectiveScrutinee(args[0]);
        // A pattern asks for the scrutinee whole, so a mark on it hides none of it.
        const scrutinee = read.mark.type || read.mark.hide ?
            (0, admission_1.unmarkedTrial)(read.clone(ctx, { dup: true }), ctx, false) : read;
        const dflt = this.hasDefault() ?
            args[args.length - 1] : undefined;
        const last = args.length - (undefined === dflt ? 0 : 1);
        const tried = [];
        const open = !generates(args[0]);
        const own = open ? undefined : (0, admission_1.ownJson)(scrutinee, ctx);
        const output = undefined === own ? undefined : outputOf(scrutinee, own, ctx);
        for (let i = 1; i < last; i += 2) {
            const pattern = args[i];
            tried.push(pattern.canon);
            const admits = undefined === output ? undefined :
                !(0, admission_1.sealedMiss)(pattern, own) && (0, admission_1.admitsSettled)(ctx, pattern, output, own, this.path);
            if (undefined !== admits) {
                if (admits) {
                    return this.taking(ctx, args, i + 1);
                }
                continue;
            }
            // Against clones: `unite` refines a bag in place, and a pattern that failed must stay as written.
            const met = (0, FuncBaseVal_1.trialUnify)(ctx, scrutinee.clone(ctx), pattern.clone(ctx));
            if (undefined !== met && ((0, FuncBaseVal_1.sameMembers)(scrutinee, met, ctx, true) || (open && below(args[0], pattern)))) {
                return this.taking(ctx, args, i + 1);
            }
        }
        if (undefined !== dflt) {
            return this.taking(ctx, args, args.length - 1);
        }
        return (0, err_1.makeNilErr)(ctx, 'match_none', this, undefined, 'resolve', {
            value: scrutinee.canon,
            tried: tried.join(' '),
        });
    }
}
exports.MatchFuncVal = MatchFuncVal;
// keyed() IS CARRIED OUT BY ITS MATCH AND WRITTEN UNDER ITS OWN NAME.
class KeyedFuncVal extends MatchFuncVal {
    callname() {
        return 'keyed';
    }
    get called() {
        const [, p, t, e] = this.peg;
        return 'keyed(' + p.canon + ',' + t.canon + (true === e.isTop ? '' : ',' + e.canon) + ')';
    }
} /* node:coverage ignore next 11 */
exports.KeyedFuncVal = KeyedFuncVal;
//# sourceMappingURL=MatchFuncVal.js.map