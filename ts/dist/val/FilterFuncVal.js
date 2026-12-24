"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.FilterFuncVal = void 0;
const err_1 = require("../err");
const MapVal_1 = require("./MapVal");
const BagVal_1 = require("./BagVal");
const ListVal_1 = require("./ListVal");
const FuncBaseVal_1 = require("./FuncBaseVal");
const MatchFuncVal_1 = require("./MatchFuncVal");
const admission_1 = require("./admission");
const subsume_1 = require("../subsume");
const PrefVal_1 = require("./PrefVal");
const top_1 = require("./top");
const Val_1 = require("./Val");
const PlaceVal_1 = require("./PlaceVal");
const members_1 = require("./members");
const RecurseVal_1 = require("./RecurseVal");
const ConjunctVal_1 = require("./ConjunctVal");
const MAKERS = new Set(['pack', 'each', 'apply', 'match', 'emit']);
const making = (v) => true === v?.isRef || (true === v?.isFunc && !v.done && MAKERS.has(v.funcname()));
// A member a generator or a path is still to make is not yet where a path reads it; a generator's input is.
function unmade(ctx, path) {
    const feeds = ctx.feeds ?? [];
    for (let i = 0; i < path.length; i++) {
        const at = path.slice(0, i);
        const node = (0, RecurseVal_1.unmarked)((0, RecurseVal_1.walkTarget)(ctx.root, at));
        if (!feeds.includes(JSON.stringify(at)) &&
            (making(node) || (true === node?.isConjunct && node.peg.some(making)))) {
            return true;
        }
    }
    return false;
}
class FilterFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isFilterFunc = true;
        // THE STAGING RULE (G8 phase 0). A subset of a bag that is still
        // being merged into is a subset of the wrong bag.
        this.staged = true;
        this.chooses = true;
    }
    funcname() {
        return 'filter';
    }
    prepare(_ctx, _args) {
        return null;
    }
    choice() {
        return this.peg;
    }
    unify(peer, ctx) {
        if (!this.stagedReady(ctx, 1) || ((0, ConjunctVal_1.holdsRef)(this.peg[1]) && unmade(ctx, this.path)) ||
            (0, FuncBaseVal_1.awaitsCall)(ctx, this.peg[1], this.path, [...this.path, '0'])) {
            return this.residuate(peer, ctx);
        }
        return super.unify(peer, ctx);
    }
    resolve(ctx, args) {
        const data = args[0];
        const cond = args[1];
        const keeps = (child, kctx) => {
            const inst = (0, admission_1.unmarkedTrial)(cond.clone(kctx, { dup: true }), kctx, false);
            (0, Val_1.repathInstance)(inst, inst.path);
            const test = (0, PlaceVal_1.fillPlace)(inst, child, kctx);
            // Each value the child admits must be admitted: a disjunction is read arm by arm (ruling 51), and one a
            // member holds by the meet, which has to leave it as it is.
            const arms = (true === child.isDisjunct ? child.peg : [child]).map(PrefVal_1.prefInnerPeg);
            const owns = arms.map((arm) => (0, admission_1.ownJson)(arm, kctx));
            const declares = 0 < (test.aliasKeys ?? []).length;
            if (!declares && !arms.some(MatchFuncVal_1.defaulted) && owns.every((own) => undefined !== own)) {
                // A list is its own length however it reaches the condition (ruling 114).
                const read = (0, FuncBaseVal_1.trialUnify)(kctx, test.clone(kctx), (0, top_1.top)()) ?? test;
                const verdicts = arms.map((arm, i) => !(0, admission_1.sealedMiss)(read, owns[i]) && (0, admission_1.admitsSettled)(kctx, test, arm, owns[i], kctx.path, true));
                // A default alone also stands for its parent type, which the condition must admit whole.
                const parent = true === child.isPref && verdicts.every((v) => true === v) ?
                    (0, subsume_1.subsumeNode)({ profile: 'values', findings: [], generalUrl: '', specificUrl: '', pairs: (0, subsume_1.newPairs)() }, [], test, child.superpeg) : 'yes';
                if ('undecided' !== parent && verdicts.every((v) => undefined !== v)) {
                    return 'yes' === parent && verdicts.every((v) => true === v);
                }
            }
            const met = (0, FuncBaseVal_1.trialUnify)(kctx, child.clone(kctx), test);
            return undefined !== met && (0, FuncBaseVal_1.sameMembers)(child, met, kctx, true);
        };
        // The candidates are the bag's MEMBERS -- what generation would
        // emit (./members.ts, BUGS.md §79) -- so a hidden child is never
        // selected into the result.
        if (true === data?.isMap) {
            ctx.holds(true);
            const peg = (0, BagVal_1.keyTable)();
            for (const { key, val } of (0, members_1.bagMembers)(data, ctx)) {
                const kctx = ctx.descend(key);
                if (keeps(val, kctx)) {
                    peg[key] = val.clone(kctx);
                }
            }
            return new MapVal_1.MapVal({ peg }, ctx);
        }
        if (true === data?.isList) {
            ctx.holds(false);
            const peg = [];
            for (const { val: el } of (0, members_1.bagMembers)(data, ctx)) {
                const ectx = ctx.descend(String(peg.length));
                if (keeps(el, ectx)) {
                    peg.push(el.clone(ectx));
                }
            }
            return new ListVal_1.ListVal({ peg }, ctx);
        }
        return (0, err_1.makeNilErr)(ctx, 'filter_data', this);
    }
} /* node:coverage ignore next 5 */
exports.FilterFuncVal = FilterFuncVal;
//# sourceMappingURL=FilterFuncVal.js.map