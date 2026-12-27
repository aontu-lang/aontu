"use strict";
/* Copyright (c) 2021-2023 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.driveArg = exports.unite = exports.unplaced = exports.overOpen = exports.readsKind = exports.rereadTerms = exports.Unify = void 0;
exports.rereadCall = rereadCall;
exports.holds = holds;
exports.drives = drives;
exports.holdsLink = holdsLink;
exports.linksOf = linksOf;
exports.rootLinks = rootLinks;
exports.ride = ride;
exports.rideOn = rideOn;
const ctx_1 = require("./ctx");
const type_1 = require("./type");
const err_1 = require("./err");
const RelateFuncVal_1 = require("./val/RelateFuncVal");
const PrefVal_1 = require("./val/PrefVal");
const MatchFuncVal_1 = require("./val/MatchFuncVal");
const Val_1 = require("./val/Val");
const cycle_1 = require("./cycle");
const keyorder_1 = require("./keyorder");
const PathVal_1 = require("./val/PathVal");
const ConjunctVal_1 = require("./val/ConjunctVal");
const ListVal_1 = require("./val/ListVal");
const MapVal_1 = require("./val/MapVal");
const BagVal_1 = require("./val/BagVal");
const RefVal_1 = require("./val/RefVal");
const FuncBaseVal_1 = require("./val/FuncBaseVal");
const PlaceVal_1 = require("./val/PlaceVal");
const alias_1 = require("./alias");
const rider_1 = require("./rider");
const lang_1 = require("./lang");
const utility_1 = require("./utility");
const top_1 = require("./val/top");
const genrec_1 = require("./genrec");
// On the way back from a refused cycle, no other branch of it is unfolded as deep again.
const CYCLE_FLOOR = 20;
// A trial drops the refusal and tries its next arm as deep, so past this many all is refused.
const REFUSAL_LIMIT = 100;
// After a RangeError, the depth stays this far short of where it came, and no shallower than the floor.
const RANGE_MARGIN = 40;
const RANGE_FLOOR = 100;
const refusedCycle = (ctx, a, b) => {
    const depth = ctx._depth;
    const deep = Math.min(ctx.budget.depth, depth.reach) <= depth.n;
    const spent = REFUSAL_LIMIT <= depth.spent;
    if (!deep && (undefined === depth.cycle || !(spent || CYCLE_FLOOR <= depth.n))) {
        return undefined;
    }
    if (!deep && ctx.stands(depth.cycle)) {
        return depth.cycle;
    }
    depth.spent += deep && depth.n <= depth.reach ? 1 : 0;
    return deep || spent ? refuse(ctx, (0, err_1.makeNilErr)(ctx, 'unify_cycle', a, b), deep) : undefined;
};
const refuse = (ctx, cycle, deep) => {
    ctx._depth.cycles += deep ? 1 : 0;
    ctx._depth.cycle = cycle;
    ctx.refuses();
    return cycle;
};
// A trial records its first error alone, so what fails after that is met again.
const noteMet = (ctx, out, from) => {
    if (!out.done) {
        out._met = true === ctx._trialMode && 0 < ctx.err.length ? undefined : ctx.metSince(from[0], ctx.err.slice(from[1]));
    }
};
// An argument is driven alone, in its caller's stead.
const driveArg = (ctx, arg) => {
    if (ctx.metAgain(arg._met)) {
        return arg;
    }
    const from = [ctx._read.length, ctx.err.length];
    const cycle = refusedCycle(ctx, arg, (0, top_1.top)());
    if (undefined !== cycle) {
        return cycle;
    }
    ctx._depth.n++;
    try {
        const met = arg.unify((0, top_1.top)(), ctx);
        const out = true === met.isNil ? leftToCopies(ctx, met, arg, (0, top_1.top)(), from[1]) : met;
        noteMet(ctx, out, from);
        return undefined === arg.reread ? out : rereadOn(ctx, out, arg, (0, top_1.top)());
    }
    finally {
        ctx._depth.n--;
    }
};
exports.driveArg = driveArg;
// Vals should only have to unify downwards (in .unify) over Vals they understand.
// and for complex Vals, TOP, which means self unify if not yet done
// The meet's riders are the union of its operands'.
function ride(out, a, b) {
    if (null != out.deprecation || null != a?.deprecation || null != b?.deprecation) {
        out.deprecation = (0, rider_1.unionRecords)([out.deprecation, a?.deprecation, b?.deprecation], (s) => s);
    }
    if (null != out.meta || null != a?.meta || null != b?.meta) {
        out.meta = (0, rider_1.unionRecords)([out.meta, a?.meta, b?.meta], (v) => v.canon);
    }
    if (null != out.via || null != a?.via || null != b?.via) {
        out.via = (0, rider_1.unionVia)(out.via, a?.via, b?.via);
    }
    if (null != out.through || null != a?.through || null != b?.through) {
        out.through = (0, rider_1.unionVia)(out.through, a?.through, b?.through);
    }
    if (null != out.identity || null != a?.identity || null != b?.identity) {
        out.identity = (0, rider_1.unionRecords)([out.identity, a?.identity, b?.identity], (v) => v.canon);
    }
    if (null != out.reldecl || null != a?.reldecl || null != b?.reldecl) {
        out.reldecl = (0, rider_1.unionDecls)([out.reldecl, a?.reldecl, b?.reldecl]);
    }
}
// The meet's riders go to its result, a top's on a fresh top where they
// add to its own, since an operand top may be a value written elsewhere.
// An output record is unified, not joined, so it can refuse the meet.
function rideOn(ctx, out, a, b) {
    if (!out.isTop) {
        ride(out, a, b);
        return (0, genrec_1.genOn)(ctx, out, a, b);
    }
    if (!(0, rider_1.rides)(a) && !(0, rider_1.rides)(b)) {
        return out;
    }
    const t = (0, genrec_1.genOn)(ctx, out.clone(ctx), a, b);
    if (t.isNil) {
        return t;
    }
    ride(t, a, b);
    return (0, rider_1.riderText)('', t) === (0, rider_1.riderText)('', out) ? out : t;
}
// A meet carries the marks of both its sides (ruling 38), `any`'s
// included, a top taking them on a fresh top as it takes the riders.
function markOn(ctx, out, a, b) {
    const hide = (true === a?.mark?.hide || true === b?.mark?.hide) && !out.mark.hide;
    const type = (true === a?.mark?.type || true === b?.mark?.type) && !out.mark.type;
    if (!hide && !type) {
        return out;
    }
    const t = out.isTop ? out.clone(ctx) : out;
    t.mark.hide = t.mark.hide || hide;
    t.mark.type = t.mark.type || type;
    return t;
}
function drives(v) {
    return v.isConjunct
        || v.isDisjunct
        || v.isRef
        || v.isPref
        || v.isVar
        || v.isFunc
        || v.isExpect
        || v.isPendingLink
        // An op DRIVES while an operand has not decided.
        || (v.isOp && ((0, PlaceVal_1.waitsOnHole)(v) || v.holdsStaged))
        // A graph atom DRIVES: no peer knows it, and it hands each back.
        || v.isGraphAtom
        // The recursive residual DRIVES for the same reason: its peer is the
        // concrete structure it expands against.
        || v.isRecurse;
}
const plain = (t) => null == t || (true === t.isTop && undefined === t.reread);
// What a value stands for as written: what a relative path read there, or the value itself.
const rereadTerms = (t) => plain(t) ? [] : (t.reread ?? [t]);
exports.rereadTerms = rereadTerms;
// Whether a value, or one a map, a list or a meet in it holds, carries the mark.
function holds(v, mark) {
    const kids = true === v.isMap || true === v.isList || true === v.isConjunct ? v.peg : {};
    return mark(v) || Object.keys(kids).some((k) => holds(kids[k], mark));
}
// Whether a bound in it is over a value still a kind, or, with `nils`, over a default too.
const overOpen = (v, nils) => holds(v, (n) => 'data' === n.kept || (true === n.overKind && true !== n.never && (true === nils || true !== n.isNil)));
exports.overOpen = overOpen;
// A disjunction a meet or a call leaves ranks its defaults as a written one does (foldArms in
// spec/Aontu/Meet.lean), in a spread's template too (ruling 90). A copy is ranked.
function rankSettled(ctx, v, seen) {
    if (seen.has(v)) {
        return;
    }
    seen.add(v);
    if (true === v.isDisjunct && !v.prefsRanked && !landsRead(v)) {
        v.clone(ctx, { path: v.path }).rankPrefs(ctx.clone({ path: v.path }));
    }
    const marks = true === v.isTypeFunc || true === v.isHideFunc;
    const kids = true === v.isPref ? [v.peg] :
        true === v.isBag || true === v.isJunction || marks ? Object.values(v.peg) : [];
    const tmpl = v.spread?.cj;
    const made = null == tmpl ? [] : landsRead(tmpl, true) ? [tmpl] :
        [(0, FuncBaseVal_1.trialUnify)(ctx.clone({ path: [...v.path, '&'] }), tmpl.clone(ctx), (0, top_1.top)()) ?? tmpl];
    kids.concat(made).forEach((k) => rankSettled(ctx, k, seen));
}
// Whether a template reads the member it lands on, at any depth: a key, a hole or a relative
// path, and with `any` a path of either kind or a trial, which settling it early would read or move.
function landsRead(v, any = false) {
    const kids = true === v?.isRef || null == v?.peg || 'object' !== typeof v.peg ? [] :
        true === v.peg.isVal ? [v.peg] : Object.values(v.peg);
    return true === v?.isKeyFunc || true === v?.isPlace || (any && true === v?.isConstraint) ||
        (true === v?.isRef && (any || !v.absolute)) ||
        kids.concat(v?.spread?.cj ?? []).some((k) => landsRead(k, any));
}
const rereads = (v) => undefined !== v.reread;
const readsData = (v) => rereads(v) || undefined !== v.dataRead;
const unplaced = (v) => true === v.unplaced;
exports.unplaced = unplaced;
// A copy makes a call over what a relative path read again (ruling 26), but for a wrapper's: its value is its argument.
// A filter's condition is still to be read, so a relative path in it counts.
function rereadCall(ctx, out, args, peer, again, kind) {
    const marked = (a) => 'wraps' === kind ? rereads(a) : 'checks' === kind ? (0, RefVal_1.holdsReread)(a) :
        holds(a, 'folds' === kind ? readsData : rereads) || ('chooses' === kind && (0, ConjunctVal_1.holdsRef)(a, true));
    if (true === out.isNil || !args.some(marked)) {
        return out;
    }
    const kept = out.clone(ctx, { path: out.path });
    kept.reread = [again(), ...rereadTerms(peer)];
    return kept;
}
// A meet keeps what a relative path read as written, beside the term it met (ruling 26).
// The mark goes on a value of this place's own, a meet's residue or a copy, and on none that holds a conflict.
function rereadOn(ctx, out, a, b) {
    const alone = plain(a) || plain(b);
    if (null == out || (alone && (out === a || out === b || undefined !== out.reread)) ||
        holds(out, (v) => true === v.isNil)) {
        return out;
    }
    const kept = true === out.isConjunct ? out : out.clone(ctx, { path: out.path });
    kept.reread = [...rereadTerms(a), ...rereadTerms(b)];
    return kept;
}
// A call or a check refused over a kind, or over a default the data may replace, may stand where a copy reads.
const readsKind = (read) => !read.some((a) => a.isNil) && !read.every(MatchFuncVal_1.given);
exports.readsKind = readsKind;
// A staged call drives its arguments in place.
const writtenArgs = (t) => true === t.staged ? t.written : undefined;
// In what only a copy reads, what a kind refused waits as written, and each copy reads its own.
function leftToCopies(ctx, out, a, b, errs) {
    const aside = (v) => true === v?.mark?.type || true === v?.mark?.hide;
    // A fold's map or list shows what its paths read in what it gave, not in what was written.
    const reads = (v) => [v, ...(v.given ?? [])].some((g) => (0, RefVal_1.holdsReread)(g, true)) ||
        (!v.done && (0, ConjunctVal_1.holdsRef)(v, false, true));
    const terms = [...rereadTerms(a), ...rereadTerms(b)];
    const lost = terms.some((t) => true === t.lostArm);
    if (ctx.tries || ctx.judged || !(ctx.aside || aside(a) || aside(b)) ||
        true === a?.isNil || true === b?.isNil || !terms.some(reads) ||
        ![out, ...ctx.err.slice(errs)].every((e) => lost || true === e.overKind)) {
        return out;
    }
    ctx.err.length = errs;
    const path = a.path;
    const written = terms.map((t) => {
        const c = t.clone(ctx, { path, dup: true });
        c.peg = writtenArgs(t)?.map((w) => w.clone(ctx, { dup: true })) ?? c.peg;
        return c;
    });
    const held = 1 === written.length ? written[0] : new ConjunctVal_1.ConjunctVal({ peg: written }, ctx);
    held.path = path;
    held.site = a.site;
    held.left = true;
    return held;
}
const unite = (ctx, a, b, whence) => {
    const errs = ctx.err.length;
    const met = meet(ctx, a, b, whence);
    const out = true === met?.isNil ? leftToCopies(ctx, met, a, b, errs) : met;
    return undefined === a?.reread && undefined === b?.reread ? out : rereadOn(ctx, out, a, b);
};
exports.unite = unite;
const meet = (ctx, a, b, whence) => {
    if (a !== undefined && a !== null) {
        if (a === b) {
            if (a.done)
                return a;
        }
        else if (b !== undefined && b !== null && undefined === ctx.prov) {
            if (a.done && b.done) {
                if (a.id === b.id) {
                    // The riders and the marks survive the fast path (G3, G12).
                    return rideOn(ctx, markOn(ctx, a, a, b), a, b);
                }
                if (a.constructor === b.constructor && a.peg === b.peg
                    && a.kind === b.kind
                    && a.emptyOk === b.emptyOk
                    && a.needsNonEmpty === b.needsNonEmpty
                    && a.link === b.link
                    && a.flows === b.flows
                    && a.relates === b.relates
                    && a.relroot === b.relroot
                    && a.heldBy === b.heldBy
                    && a.shuts === b.shuts
                    && !a.isNil && !b.isNil
                    && !a.isMap && !a.isList
                    && !a.isConjunct && !a.isDisjunct
                    && !a.isRef && !a.isPref && !a.isFunc && !a.isExpect
                    && !a.isTop && !b.isTop
                    && !a.isPendingLink
                    && !a.isRelate && !a.isGraphAtom && !a.isRecurse) {
                    // The riders survive this fast path too: `deprecate(5) & 5`.
                    ride(a, a, b);
                    return (0, genrec_1.genOn)(ctx, markOn(ctx, a, a, b), a, b);
                }
            }
        }
    }
    if ((true === a?.shuts && false === b?.isTop) || (true === b?.shuts && false === a?.isTop)) {
        return new ConjunctVal_1.ConjunctVal({ peg: [a, b] }, ctx).unify((0, top_1.top)(), ctx);
    }
    // ABSENCE IS THE UNIT OF THE MEET. The dispatch below is
    // the LEFT operand's, so `&` commutes only if it is answered here.
    if (null != a && null != b) {
        if (true === a.isAbsent) {
            return a.unify(b, ctx);
        }
        if (true === b.isAbsent) {
            return b.unify(a, ctx);
        }
    }
    const te = ctx.explain && (0, utility_1.explainOpen)(ctx, ctx.explain, 'unite', a, b);
    let out = a;
    let why = 'u';
    // A meet the pass memo answers does no work, so it is not a revisit.
    const memoised = null != a && (null == b || true === b.isTop) && !a.done
        && ctx.metAgain(a._met);
    // Cycle-detection key: the numeric path index for speed, or under debug the full string, to be readable.
    const saw = memoised ? undefined : ctx.opts.debug
        ? (a ? a.id + (a.done ? '' : '*') : '') + '~' +
            (b ? b.id + (b.done ? '' : '*') : '') + '@' + ctx.pathstr
        : (a ? a.id + (a.done ? 'd' : '') : 0) + '~' +
            (b ? b.id + (b.done ? 'd' : '') : 0) + '~' + ctx.pathidx;
    // NOTE: if this error occurs "unreasonably", attemp to avoid unnecesary unification
    // See for example PrefVal peg.id equality inspection.
    const sawCount = undefined === saw ? 0 : ctx.seen[saw] ?? 0;
    // Met with nothing, a done value goes no deeper.
    const cycle = true === a?.done && (null == b || b.isTop) ? undefined : refusedCycle(ctx, a, b);
    if (undefined !== cycle) {
        out = cycle;
    }
    else if (ctx.budget.revisits < sawCount) {
        out = (0, err_1.makeNilErr)(ctx, 'unify_cycle', a, b);
    }
    else {
        if (undefined !== saw) {
            ctx.seen[saw] = sawCount + 1;
        }
        ctx._depth.n++;
        try {
            let unified = false;
            if (a == null) {
                out = b;
                why = 'b';
            }
            else if (b == null || b.isTop) {
                out = a;
                why = 'a';
            }
            else if (a.isTop) {
                out = b;
                why = 'b';
            }
            else if (a.isNil) {
                out = update(a, b);
                why = 'an';
            }
            else if (b.isNil) {
                out = update(b, a);
                why = 'bn';
            }
            else if (a.isConjunct || a.isExpect) {
                out = a.unify(b, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'AC') }) : ctx);
                unified = true;
                why = 'a*';
            }
            // A graph atom answers from either side, even beside a driver.
            else if (drives(b) && true !== a.isGraphAtom) {
                out = b.unify(a, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'BW') }) : ctx);
                unified = true;
                why = 'bv';
            }
            // These answer from either side, but a hole in a match matches nothing.
            else if ((true === b.isConstraintKind
                || true === b.isEmptyConstraint
                || true === b.isSeal
                || (true === b.isPlace && true !== ctx._matchRead))
                && !drives(a)) {
                out = b.unify(a, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'BK') }) : ctx);
                unified = true;
                why = 'bk';
            }
            else if (a.constructor === b.constructor && a.peg === b.peg
                && a.kind === b.kind
                && a.emptyOk === b.emptyOk
                && a.needsNonEmpty === b.needsNonEmpty
                && a.link === b.link
                && a.flows === b.flows
                && a.relates === b.relates
                && a.relroot === b.relroot
                && a.heldBy === b.heldBy
                && !a.isRelate && !a.isGraphAtom && !a.isRecurse) {
                out = update(a, b);
                why = 'up';
            }
            else if (true === b.isOp && !b.done && true !== a.isOp && (true === a.isDisjunct || !drives(a))) {
                out = b.unify(a, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'BO') }) : ctx);
                unified = true;
                why = 'bo';
            }
            else {
                out = a.unify(b, te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'GN') }) : ctx);
                unified = true;
                why = 'ab';
            }
            if (!out || !out.unify) {
                out = (0, err_1.makeNilErr)(ctx, 'unite', a, b, whence + '/nil');
                why += 'N';
            }
            if (!out.done && !unified) {
                if (memoised || ctx.metAgain(out._met)) {
                    why += 't';
                }
                else {
                    const from = [ctx._read.length, ctx.err.length];
                    out = out.unify((0, top_1.top)(), te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'ND') }) : ctx);
                    noteMet(ctx, out, from);
                    why += 'T';
                }
            }
        }
        catch (err) {
            out = (0, err_1.makeNilErr)(ctx, 'internal', a, b, undefined, {
                error: String(err?.message ?? err),
                ...(err instanceof RangeError ? { overflow: true } : {}),
            });
            if (err instanceof RangeError) {
                ctx._depth.reach = Math.max(RANGE_FLOOR, ctx._depth.n - RANGE_MARGIN);
                refuse(ctx, out, true);
            }
        }
        finally {
            ctx._depth.n--;
        }
    }
    ctx.explain && (0, utility_1.explainClose)(te, out);
    if (undefined !== ctx.prov) {
        ctx.prov.record(ctx.path, a, b, out);
    }
    // Under an anchor, the data's choice or default stands where it lands, not where the data wrote it:
    // a check that waits in it reads from there.
    if (undefined !== ctx._fixroot && (true === out?.isDisjunct || true === out?.isPref)) {
        out.path = ctx.path;
    }
    if (null != out && true === out.isVal && !out.isNil) {
        out = rideOn(ctx, markOn(ctx, out, a, b), a, b);
    }
    if (undefined !== ctx.reads &&
        null != out && true === out.isVal && !out.isTop && !out.isNil) {
        riders(a, b, out);
    }
    return out;
};
function riders(a, b, to) {
    const av = Object(a);
    const bv = Object(b);
    if (null == to.origin) {
        const org = av.origin ?? bv.origin;
        if (null != org) {
            to.origin = org;
        }
    }
}
function update(x, _y) {
    return x;
}
// The still-refining paths named by a budget_passes error: the first
// `max` non-done nodes of the residue, as `$.dotted.paths`. Depth-first
// over bag children only -- this feeds an error message, not a report,
// so a small deterministic sample beats completeness.
function residuePaths(v, max) {
    const out = [];
    const visit = (n, isroot) => {
        if (null == n || max <= out.length) {
            return;
        }
        if (!isroot && !n.done) {
            out.push('$' + (0 < (n.path?.length ?? 0) ? '.' + n.path.join('.') : ''));
        }
        if (n.isMap || n.isList) {
            for (const k in n.peg) {
                visit(n.peg[k], false);
            }
        }
    };
    visit(v, true);
    return out;
}
// `hide(X) & Y` is refused as `hide(X & Y)` is. A mark whose argument never settles leaves the meet unmade, so each is
// made here where it stands, for its errors alone.
function unmadeMeets(uctx, root) {
    const err = [];
    const tree = [root];
    const bare = (t) => true === t.isFunc && (0, Val_1.pendingMarkWrapper)(t) ? bare(t.peg[0]) : t;
    const made = (cj, at, put) => {
        const terms = cj.peg.map((t) => bare(t).clone(uctx, { dup: true, path: at }));
        const meet = new ConjunctVal_1.ConjunctVal({ peg: terms, path: at }, uctx);
        const mark = cj.peg.find(Val_1.pendingMarkWrapper);
        const out = mark.make(uctx, { peg: [meet], path: at });
        out.site = mark.site;
        return settleAt(uctx, tree, err, out, at, put, false);
    };
    const within = (v, at) => {
        if (true === v.isMap || true === v.isList) {
            for (const key of Object.keys(v.peg)) {
                // A name an `emit` reads as its table is left as written, for the nodes to read.
                if (!(v.aliasKeys?.includes(key) && uctx._tableNames?.has(key))) {
                    visit(v.peg[key], [...at, key], (w) => { v.peg[key] = w; });
                }
            }
        }
        else if (true === v.isConjunct) {
            v.peg.forEach((t) => within(t, at));
        }
        else if (true === v.isFunc && FuncBaseVal_1.WRAPPERS.has(v.funcname())) {
            visit(v.peg[0], at, (w) => { v.peg[0] = w; });
        }
    };
    const visit = (v, at, put) => {
        if (true !== v?.isVal || true === v.done) {
            return;
        }
        if (true === v.isConjunct && (0, Val_1.pendingMarkWrapper)(v)) {
            within(made(v, at, put), at);
            put(v);
        }
        else {
            within(v, at);
        }
    };
    visit(root, [], (v) => { tree[0] = v; });
    err.forEach((e) => uctx.adderr(e));
}
// Drives a value where it stands in a settled tree, by passes of its own, until it changes no more.
function settleAt(uctx, tree, err, out, at, put, left) {
    let last;
    for (let cc = 0, settle = false, still = false; cc < uctx.budget.passes && type_1.DONE !== out.dc; cc++) {
        put(out);
        let ctx = uctx.clone({ root: tree[0], err });
        Object.assign(ctx, { settle, still, left, explain: null, untaken: undefined, prov: undefined, reads: undefined });
        ctx.begins(cc);
        for (const key of at) {
            ctx = ctx.descend(key);
        }
        out = unite(ctx, out, (0, top_1.top)(), 'unmade');
        const same = last === out.canon;
        if (still && same) {
            break;
        }
        still = settle && same;
        settle = same;
        last = out.canon;
    }
    put(out);
    return out;
}
// Under vet, a call around a bag that the data left out is made where it stands, as it is where they meet it.
function unmetWraps(uctx, root) {
    const isBag = (v) => true === v.isMap || true === v.isList;
    const within = (bag, at) => {
        for (const key of Object.keys(bag.peg)) {
            const v = bag.peg[key];
            if (isBag(v)) {
                within(v, [...at, key]);
            }
            else if (reopen(v)) {
                settleAt(uctx, [root], uctx.err, v, [...at, key], (w) => { bag.peg[key] = w; }, true);
            }
        }
    };
    if (isBag(root)) {
        within(root, []);
    }
}
// Whether a value holds a call around a bag still to be made. A default is done once nothing moves, whatever its value
// waits for, so what holds such a call is opened to be read again. Evaluation leaves a call unmade that holds a must()
// or a check behind another, and a meet has met its peer, so those stay as they are.
function reopen(v) {
    if (true === v.isConjunct || (true === v.isFunc && (0, Val_1.holdsUnread)(v))) {
        return false;
    }
    let opened = true === v.isFunc && (0, FuncBaseVal_1.wrapsBag)(v, true);
    for (const t of true === v.isPref ? [v.peg] : (0, Val_1.heldBy)(v) ?? []) {
        opened = reopen(t) || opened;
    }
    if (opened) {
        v.dc = 0;
    }
    return opened;
}
// The links a result holds where the output reads them: through maps,
// lists, marks and meets, the value a preference stands as, and the arms
// of a disjunction the rank rule picks, those of the lowest rank where
// any has one and every arm where none has. A spread's template holds
// no position, so its links are its members'.
function linksOf(root) {
    const out = [];
    const visit = (node, put, at, under) => {
        if (true === node.isPath) {
            if (undefined !== node.linkto) {
                out.push({ link: node, at, from: true === node.relroot ? at : under ?? at, put });
            }
        }
        else if (true === node.isMap || true === node.isList) {
            const peg = node.peg;
            const below = true === node.relroot ? at : under;
            for (const k of Object.keys(peg)) {
                visit(peg[k], (v) => { peg[k] = v; }, [...at, k], below);
            }
        }
        else if (true === node.isDisjunct || true === node.isConjunct) {
            const arms = node.peg;
            const ranks = true === node.isDisjunct
                ? arms.filter((a) => true === a.isPref).map((a) => a.rank) : [];
            const rank = 0 === ranks.length ? undefined : Math.min(...ranks);
            arms.forEach((a, i) => {
                if (undefined === rank || (true === a.isPref && rank === a.rank)) {
                    visit(a, (v) => { arms[i] = v; }, at, under);
                }
            });
        }
        else if (true === node.isPref) {
            visit(node.peg, (v) => { node.peg = v; }, at, under);
        }
    };
    visit(root, () => undefined, [], undefined);
    return out;
}
// A link reads its address where it stands, so one a path reference
// copied is made again from its own place, and names nothing where its
// address climbs past the root. A template that is the recursive name
// the link stands in waits for data, and is not sent on from the copy.
function seatLinks(ctx, links) {
    return links.filter((site) => {
        const link = site.link;
        const addr = (0, PathVal_1.parseAddress)(link.peg);
        const to = (0, PathVal_1.addressPath)(addr, site.from);
        if (undefined !== to && to.join('\x00') === link.linkto.join('\x00')) {
            return true;
        }
        const made = (0, PathVal_1.linkAt)(ctx, link.peg, site.from, undefined, link.relates.filter((t) => true !== t.isRecurse), true === link.relroot);
        if (undefined === made) {
            const nil = (0, err_1.makeNilErr)(ctx, 'rel_unresolved', link, undefined, 'relate', { addr: link.peg });
            nil.path = site.at;
            site.put(nil);
            return false;
        }
        const seated = Object.assign(Object.create(Object.getPrototypeOf(link)), link);
        seated.link = made.link;
        seated.linkto = made.linkto;
        seated.flows = made.flows;
        seated.path = site.from;
        site.put(seated);
        site.link = seated;
        return true;
    });
}
// A link with no `relate()` at or above it has one where it stands, as
// a copy of one link out of a bag of them does, so canon writes the call.
function rootLinks(root) {
    const visit = (node, put, under) => {
        if (true === node.isPath) {
            if (undefined !== node.linkto && !under && true !== node.relroot) {
                const rooted = Object.assign(Object.create(Object.getPrototypeOf(node)), node);
                rooted.relroot = true;
                put(rooted);
            }
        }
        else if (true === node.isMap || true === node.isList) {
            const peg = node.peg;
            const below = under || true === node.relroot;
            for (const k of Object.keys(peg)) {
                visit(peg[k], (v) => { peg[k] = v; }, below);
            }
        }
        else if (true === node.isDisjunct || true === node.isConjunct) {
            const arms = node.peg;
            arms.forEach((a, i) => visit(a, (v) => { arms[i] = v; }, under));
        }
        else if (true === node.isPref) {
            visit(node.peg, (v) => { node.peg = v; }, under);
        }
    };
    visit(root, () => undefined, false);
}
// The templates of the links the output takes whose targets the result
// holds, each once, in a fixed order.
function flowsOf(root, links) {
    const seen = new Map();
    for (const { link } of links) {
        for (const [key, t] of link.flows ?? []) {
            const id = flowId(key, t);
            const to = key.split('\x00');
            if (!seen.has(id) && undefined !== (0, RelateFuncVal_1.findAt)(root, to)) {
                seen.set(id, { to, t, id });
            }
        }
    }
    return [...seen.keys()].sort().map((id) => seen.get(id));
}
// A template is the same as another only with the same templates in the
// links it holds, which its canon leaves out.
function flowId(key, t) {
    const inner = linksOf(t).flatMap(({ link }) => (link.flows ?? [])
        .map(([k, n]) => flowId(k, n))).sort();
    return key + '\x01' + t.canon + (0 === inner.length ? '' : '\x02' + inner.join('\x03'));
}
// What meets each template at its target and asks nothing else: an open
// map holding the step's key as optional, or a list holding `any` before
// the step's position, as the result holds the container, down to the
// template.
function flowDoc(ctx, root, flows, depth) {
    const here = flows.filter((f) => depth === f.to.length).map((f) => (0, RefVal_1.landedAt)(ctx, f.t, f.to));
    const below = flows.filter((f) => depth < f.to.length);
    if (0 < below.length) {
        const steps = [...new Set(below.map((f) => f.to[depth]))];
        const path = below[0].to.slice(0, depth);
        const inner = (k) => flowDoc(ctx, root.peg[k], below.filter((f) => k === f.to[depth]), depth + 1);
        if (true === root.isList) {
            const last = Math.max(...steps.map(Number));
            const items = [];
            for (let i = 0; i <= last; i++) {
                items.push(steps.includes('' + i) ? inner('' + i) : (0, top_1.top)());
            }
            here.push(new ListVal_1.ListVal({ peg: items, path }, ctx));
        }
        else {
            const peg = (0, BagVal_1.keyTable)();
            for (const k of steps) {
                peg[k] = inner(k);
            }
            const m = new MapVal_1.MapVal({ peg, path }, ctx);
            m.optionalKeys = steps;
            here.push(m);
        }
    }
    return 1 === here.length ? here[0] : new ConjunctVal_1.ConjunctVal({ peg: here }, ctx);
}
// Whether a tree holds a link anywhere, so that its evaluation has to
// start again with templates met in.
function holdsLink(v, seen = new Set()) {
    if (null == v || true !== v.isVal || seen.has(v)) {
        return false;
    }
    seen.add(v);
    if (true === v.isRelateFunc || true === v.isPendingLink
        || true === v.isRelate || undefined !== v.linkto) {
        return true;
    }
    const peg = v.peg;
    return (null != peg && 'object' === typeof peg &&
        (true === peg.isVal ? holdsLink(peg, seen)
            : Object.values(peg).some((c) => holdsLink(c, seen))))
        || holdsLink(v.spread?.cj, seen);
}
class Unify {
    constructor(root, lang, ctx, src) {
        this.lang = lang || new lang_1.Lang();
        if ('string' === typeof root) {
            root = this.lang.parse(root);
        }
        if ('string' !== typeof src) {
            src = '';
        }
        this.cc = 0;
        this.root = root;
        this.res = root;
        // Always use a fresh array for mutable error collection to avoid
        // mutating the shared EMPTY_ERR singleton on Val instances.
        this.err = ctx?.err ?? (root.err.length > 0 ? root.err : []);
        this.explain = ctx?.explain ?? root.explain ?? null;
        let res = root;
        let uctx;
        // Only unify if no syntax errors
        if (!root.isNil) {
            if (ctx instanceof ctx_1.AontuContext) {
                uctx = ctx;
                // The first pass reads references from the root, as below.
                uctx.root = uctx.root ?? res;
            }
            else {
                uctx = new ctx_1.AontuContext({
                    ...(ctx || {}),
                    root: res,
                    err: this.err,
                    explain: this.explain,
                    src,
                });
            }
            uctx.err = this.err;
            uctx.explain = this.explain;
            const explain = null == ctx?.explain ? undefined : ctx?.explain;
            const te = explain && (0, utility_1.explainOpen)(uctx, explain, 'root', res);
            // A document with links is evaluated in rounds: each round the
            // document as written, with the templates of the links the last
            // round's output takes met at their targets, until no template is
            // new. A copy of the first tree is kept for the rounds after it.
            const errBase = this.err.length;
            const pristine = holdsLink(res) ? res.clone(uctx, { dup: true }) : undefined;
            let applied = '';
            let links = [];
            for (let round = 0;; round++) {
                // Ref-spread snapshot store (snapshotRefSpread in MapVal), shared across a round's passes.
                ;
                uctx.snapmap = new Map();
                uctx.untaken = new Map();
                // NOTE: if true === res.done already, then this loop never needs to run.
                const maxcc = uctx.budget.passes;
                let prevCanon = undefined;
                let lastCanon = undefined;
                let settle = false;
                let still = false;
                for (this.cc = 0; this.cc < maxcc && type_1.DONE !== res.dc; this.cc++) {
                    uctx.begins(this.cc);
                    uctx._read.length = 0;
                    uctx.settle = settle;
                    uctx.still = still;
                    if (this.cc === maxcc - 1) {
                        prevCanon = lastCanon ?? res.canon;
                    }
                    res = unite(te ? uctx.clone({ explain: (0, utility_1.ec)(te, 'run') }) : uctx, res, (0, top_1.top)(), 'unify');
                    if (type_1.DONE !== res.dc) {
                        const nowCanon = res.canon;
                        const same = undefined !== lastCanon && lastCanon === nowCanon;
                        still = settle && same;
                        settle = same;
                        lastCanon = nowCanon;
                    }
                    uctx = uctx.clone({ root: res });
                }
                if (maxcc <= this.cc && type_1.DONE !== res.dc && 0 === uctx.err.length
                    && undefined !== prevCanon && prevCanon !== res.canon) {
                    (0, err_1.makeNilErr)(uctx, 'budget_passes', undefined, undefined, 'resolve', {
                        budget: 'passes',
                        limit: maxcc,
                        paths: residuePaths(res, 4).join(' ') || '$',
                    });
                }
                links = seatLinks(uctx, linksOf(res));
                const flows = undefined === pristine ? [] : flowsOf(res, links);
                const ids = flows.map((f) => f.id).join('\n');
                if (ids === applied) {
                    break;
                }
                if (uctx.budget.passes <= round) {
                    if (0 === uctx.err.length) {
                        const sent = applied.split('\n');
                        (0, err_1.makeNilErr)(uctx, 'budget_passes', undefined, undefined, 'resolve', {
                            budget: 'passes',
                            limit: uctx.budget.passes,
                            paths: [...new Set(flows.filter((f) => !sent.includes(f.id))
                                    .map((f) => '$.' + f.to.join('.')))].join(' '),
                        });
                    }
                    break;
                }
                applied = ids;
                this.err.length = errBase;
                res = new ConjunctVal_1.ConjunctVal({
                    peg: [pristine.clone(uctx, { dup: true }), flowDoc(uctx, res, flows, 0)],
                }, uctx);
                uctx = uctx.clone({ root: res });
            }
            rankSettled(uctx, res, new Set());
            // A path in a match result not taken names something in the settled tree (ruling 107), and so does
            // one that waits on a match the schema leaves to the data, or stands in it (ruling 124), or on a `+` (ruling 147).
            const untaken = uctx.untaken;
            if (type_1.DONE !== res.dc) {
                (0, MatchFuncVal_1.heldToMatch)(uctx, res);
                (0, cycle_1.resultCycle)(uctx, res);
                unmadeMeets(uctx, res);
            }
            if (uctx.awaits && null != uctx._ownroot) {
                unmetWraps(uctx, res);
            }
            for (const k of [...untaken.keys()].sort(keyorder_1.cmpCodePoint)) {
                const u = untaken.get(k);
                if (undefined === u.to || (0, PrefVal_1.namesNothing)(res, u.to, uctx)) {
                    (0, err_1.makeNilErr)(uctx, 'no_path', u.ref).path = u.at;
                }
            }
            // A link the output takes names something the document holds.
            for (const { link, at, put } of links) {
                if (undefined === (0, RelateFuncVal_1.findAt)(res, link.linkto)) {
                    const nil = (0, err_1.makeNilErr)(uctx, 'rel_unresolved', link, undefined, 'relate', { addr: link.peg });
                    nil.path = at;
                    put(nil);
                }
            }
            rootLinks(res);
            // The settled tree's alias references canon as the values they
            // name (ts/src/alias.ts): attached here, once, after the last
            // pass, from the snapshot store this run kept.
            (0, alias_1.expandAliases)(res, uctx.snapmap, uctx.err);
            uctx.explain && (0, utility_1.explainClose)(te, res);
        }
        this.res = res;
    }
} /* node:coverage ignore next 19 */
exports.Unify = Unify;
//# sourceMappingURL=unify.js.map