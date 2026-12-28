"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.prefMet = exports.keepsChecks = exports.keptCheck = exports.WRAPPERS = exports.FuncBaseVal = void 0;
exports.awaitsCall = awaitsCall;
exports.trialUnify = trialUnify;
exports.inTrial = inTrial;
exports.sameMembers = sameMembers;
exports.feeding = feeding;
exports.offKind = offKind;
exports.openWrap = openWrap;
exports.readsPath = readsPath;
exports.wrapsBag = wrapsBag;
const type_1 = require("../type");
const unify_1 = require("../unify");
const utility_1 = require("../utility");
const err_1 = require("../err");
const siggate_1 = require("../siggate");
const top_1 = require("./top");
const ConjunctVal_1 = require("../val/ConjunctVal");
const FeatureVal_1 = require("../val/FeatureVal");
const SealVal_1 = require("../val/SealVal");
const members_1 = require("./members");
const Val_1 = require("./Val");
Object.defineProperty(exports, "WRAPPERS", { enumerable: true, get: function () { return Val_1.WRAPPERS; } });
Object.defineProperty(exports, "keptCheck", { enumerable: true, get: function () { return Val_1.keptCheck; } });
const walk_1 = require("../walk");
const PlaceVal_1 = require("../val/PlaceVal");
// Did the meet ADD a key or narrow a leaf, or only constrain? MEMBERS,
// not raw keys, so an unfilled optional is not something to add.
function sameKids(a, b, ctx, admit) {
    if (admit && true === b?.isNil) {
        return false;
    }
    if (admit && true === b?.isDisjunct && true !== a?.isDisjunct && Array.isArray(b.peg)) {
        return b.peg.some((arm) => sameKids(a, true === arm?.isPref ? arm.peg : arm, ctx, admit));
    }
    if (true === a?.isMap || true === a?.isList) {
        const am = (0, members_1.bagMembers)(a, ctx);
        let bm = (0, members_1.bagMembers)(b, ctx);
        if (null == am || null == bm) {
            return false;
        }
        if (admit && true === b.isMap) {
            bm = bm.filter((m) => !b.optionalKeys.includes(m.key) || am.some((n) => n.key === m.key));
        }
        if (am.length !== bm.length) {
            return false;
        }
        const peers = new Map(bm.map((m) => [m.key, m.val]));
        return am.every((m) => peers.has(m.key) && sameKids(m.val, peers.get(m.key), ctx, admit));
    }
    return a?.canon === b?.canon;
}
// A pref-free disjunction is several values at once: any match counts.
// Admitting, it reads the meet by arm, and an optional member the value lacks as none.
function sameMembers(a, b, ctx, admit = false) {
    if (true === a?.isDisjunct && Array.isArray(a.peg) &&
        !a.peg.some((m) => true === m?.isPref)) {
        return true;
    }
    return sameKids(a, b, ctx, admit);
}
// `whole` takes the meet with the members that failed in it, where only the meet itself has to stand.
function trialUnify(ctx, a, b, whole) {
    return inTrial(ctx, (err) => {
        const out = (0, unify_1.unite)(ctx, a, b, 'trial');
        return (true !== whole && 0 < err.length) || out.isNil ? undefined : out;
    });
}
// Whether `v`, or a path it reads where `at` is, waits for a call still to be made, but the one at `own` that asks or
// one it feeds: a trial of `v` can't tell yet. A path in what a call is given waits for what it reads to be done too.
function awaitsCall(ctx, v, own, at = own) {
    if (true === ctx.still || true === v.isScalar) {
        return false;
    }
    const made = [JSON.stringify(own), ...(ctx.feeds ?? [])];
    const actx = ctx.clone({ path: at });
    const snap = true === ctx.argsnap;
    actx.argsnap = false;
    const inst = v.clone(actx, { dup: true });
    (0, Val_1.repathInstance)(inst, at);
    let found = false;
    const asked = new Set();
    const seen = new Set();
    const visit = (t) => {
        found ||= true === t.staged && !t.done && true !== ctx.settle;
        // Each place is asked once, or a definition that names itself would be read level after level.
        const target = true === t.isRef ? (t.plainRefPath() ?? [t.canon]).join('\u0000') : undefined;
        if (undefined !== target && !asked.has(target)) {
            asked.add(target);
            const read = t.find(actx.clone({ path: t.path }));
            found ||= t.stalled(made) || snap && false === read?.done;
            (0, walk_1.walkVals)(read, visit, seen);
        }
        return !found;
    };
    inTrial(actx, () => (0, walk_1.walkVals)(inst, visit, seen));
    return found;
}
// The errors a trial makes, and the paths it leaves untaken, are its own.
function inTrial(ctx, trial) {
    const savedErr = ctx.err;
    const savedTrial = ctx._trialMode;
    // Restored by deletion where they were inherited: contexts are cached per (parent, key), and a property
    // written back would shadow the ancestor's, a later trial's among them.
    const ownErr = Object.prototype.hasOwnProperty.call(ctx, 'err');
    const ownTrial = Object.prototype.hasOwnProperty.call(ctx, '_trialMode');
    const trialErr = [];
    ctx.err = trialErr;
    ctx._trialMode = true;
    const ownUntaken = Object.prototype.hasOwnProperty.call(ctx, 'untaken');
    const savedUntaken = ctx.untaken;
    ctx.untaken = undefined;
    try {
        return trial(trialErr);
    }
    finally {
        if (ownErr) {
            ctx.err = savedErr;
        }
        else {
            delete ctx.err;
        }
        if (ownTrial) {
            ctx._trialMode = savedTrial;
        }
        else {
            delete ctx._trialMode;
        }
        if (ownUntaken) {
            ;
            ctx.untaken = savedUntaken;
        }
        else {
            delete ctx.untaken;
        }
    }
}
// A type() or hide() that waits only for checks kept as written, which each copy reads again.
const keepsChecks = (v) => (true === v.isTypeFunc || true === v.isHideFunc) && (0, Val_1.holdsKept)(v) && (0, Val_1.settledButChecks)(v);
exports.keepsChecks = keepsChecks;
// A must() holds a value of its own: no check alone.
const pendingMust = (v) => null != v.pending && 'must' === v.pending.atom;
// Is what a call wraps, through the calls and musts around it, a path and no name? A name's body stands as written.
function readsPath(w) {
    while (true) {
        if (true === w.isFunc && Val_1.WRAPPERS.has(w.funcname()) && 0 < w.peg.length) {
            w = w.peg[0];
        }
        else if (pendingMust(w)) {
            w = w.pending.args[0];
        }
        else {
            return true === w.isRef && undefined === w.aliasKey;
        }
    }
}
// What waits for its checks alone, and holds no map or list: a call whose value is its argument is made at once, and
// the checks meet what it meets. pref() has a value to prefer, which may yet be met by the check beside it.
const passesCheck = (call, v) => ((0, Val_1.waitingCheck)(v) && !pendingMust(v)) ||
    (keepsChecks(v) && !wrapsBag(v, true)) ||
    ((true === v.isConjunct || true === v.isDisjunct) && v.peg.some((t) => passesCheck(call, t)) &&
        v.peg.every((t) => passesCheck(call, t) || (true === t.done && true !== t.isMap && true !== t.isList &&
            !(true === call.isPrefFunc && true === v.isConjunct && true === t.isScalar))));
const passes = (call) => true === call.isPrefFunc ||
    (Val_1.WRAPPERS.has(call.funcname()) && true !== call.isTypeFunc && true !== call.isHideFunc);
// A choice whose arms wait for their checks alone, or a must() over a path to one. A seal or a rider leaves the arms of
// a choice as they are, and pref() prefers what no check may yet refuse.
const prefMet = (v) => (true === v.isConjunct && v.peg.some((t) => true === t.isScalar) &&
    v.peg.some(Val_1.waitingCheck)) || true === (0, Val_1.heldBy)(v)?.some(prefMet);
exports.prefMet = prefMet;
function armsWait(call, v, written) {
    while (true !== call.isPrefFunc && pendingMust(v) && readsPath(written)) {
        v = v.pending.args[0];
    }
    return true === v.isDisjunct && 1 < v.peg.length &&
        (0, Val_1.settledButChecks)(v) && !(0, Val_1.holdsUnread)(v) && !(true === call.isPrefFunc && prefMet(v));
}
// A rider, a mark or a seal around a container holding a hole, or, `waits`, around any: no call.
// A mark over a call still to be made would leave it unmade.
function wrapsBag(v, waits) {
    const inner = true === v?.isFunc && Val_1.WRAPPERS.has(v.funcname()) ? v.peg[0] : undefined;
    const bag = (0, SealVal_1.bagOf)(inner);
    return null != inner && !(waits && (true === v.isTypeFunc || true === v.isHideFunc) && !keepsChecks(v)) &&
        (true === bag.isMap || true === bag.isList ? true === waits || (0, PlaceVal_1.hasPlace)(bag) : wrapsBag(inner, waits));
}
// A mark that is a default's own value: vet doesn't open it for its checks, as evaluation has none waiting.
const starHeld = (ctx, call) => true === ctx.awaits &&
    (true === call.isTypeFunc || true === call.isHideFunc) && true === ctx._armAt?.has(call.path.join('\u0000'));
// A mark in a default's value around a choice whose arms wait: made at once, so the default dies where no arm fits.
function underStar(ctx, call) {
    if (true !== ctx.awaits || (true !== call.isTypeFunc && true !== call.isHideFunc)) {
        return false;
    }
    for (let n = call.path.length; 0 <= n; n--) {
        if (true === ctx._armAt?.has(call.path.slice(0, n).join('\u0000'))) {
            return true;
        }
    }
    return false;
}
// No call in a wrapped map or list makes it another kind, so a peer of one refuses it while they wait.
function offKind(ctx, v, peer) {
    if (true === v?.isFunc && Val_1.WRAPPERS.has(v.funcname())) {
        return offKind(ctx, v.peg[0], peer);
    }
    const bag = (0, SealVal_1.bagOf)(v);
    const leaf = true === peer.isScalar || true === peer.isScalarKind;
    const why = true === bag?.isMap && (leaf || true === peer.isList || true === peer.isListKind) ? 'map' :
        true === bag?.isList && (leaf || true === peer.isMap || true === peer.isMapKind) ? 'list' : undefined;
    return undefined === why ? undefined : (0, err_1.makeNilErr)(ctx, why, bag, peer);
}
function wrapSettled(args, waits) {
    return args.slice(1).every((a) => a.done) &&
        (!wrapsBag(args[0], waits) || wrapSettled(args[0].peg, waits));
}
// An outer seal reaches the container once the wrappers inside resolve.
function openWrap(ctx, v, waits) {
    return wrapsBag(v, waits) ? v.resolve(ctx, [openWrap(ctx, v.peg[0], waits), ...v.peg.slice(1)]) : v;
}
// A member under a call whose data is being driven is its input, not its output.
function feeding(ctx, path) {
    const out = ctx.clone({});
    out.feeds = [...(ctx.feeds ?? []), JSON.stringify(path)];
    return out;
}
// What a call that waits for its place reads as: any value, which a use reads again.
function waiting(ctx) {
    const out = (0, top_1.top)().clone(ctx);
    out.unplaced = true;
    return out;
}
class FuncBaseVal extends FeatureVal_1.FeatureVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isFunc = true;
        this.forgives = false;
        this.isGenable = true;
        this.staged = false;
        // A fold drives its own argument, and a copy still makes it again (ruling 26).
        this.folds = false;
        // What the call makes doesn't tell what chose it: a copy knows it by the call alone (ruling 26).
        this.chooses = false;
        // copy() took the call, so what it makes is a copy.
        this.copyMade = false;
    }
    validateArgs(args, min) {
        if (min < args.length) {
            throw new err_1.AontuError('The ' + this.funcname() + ' function needs at least ' +
                min + ' argument' + (1 === min ? '' : 's') + '.');
        }
    }
    make(ctx, spec) {
        return this.chooses ? new this.constructor(spec, ctx) :
            (0, err_1.makeNilErr)(ctx, 'func:' + this.funcname(), this, undefined, 'make');
    }
    choice() {
        return this.peg.slice(0, 1);
    }
    // Where `seen`, a path's copy shows its hidden members, as a copy anywhere else does.
    driveStagedArgs(ctx, count, seen = false) {
        let alldone = true;
        const actx = feeding(ctx, this.path);
        actx.argsnap = true;
        actx.argseen = seen;
        this.written ??= this.peg.map((a) => this.folds ? a.clone(ctx, { dup: true }) : a);
        for (let i = 0; i < count && i < this.peg.length; i++) {
            const arg = this.peg[i];
            if (!arg.done) {
                // Charged to the depth budget, as FuncBaseVal's own arg loop is:
                // this recurses without going through `unite`.
                arg._met = undefined;
                this.peg[i] = (0, unify_1.driveArg)(actx, arg);
            }
            alldone = alldone && true === this.peg[i].done;
        }
        return alldone;
    }
    due(ctx) {
        return ctx.settle;
    }
    stagedReady(ctx, count) {
        const ready = this.driveStagedArgs(ctx, count);
        return ready && true === ctx.settle;
    }
    // What a fold makes once its data is ready, if it is. It keeps the arguments it was written with: a copy
    // of it moves, and a driven bag would carry its relative reads along. A refusal they raised while it waits
    // is kept instead, or each pass would raise it again.
    folded(ctx, count, make) {
        const written = this.peg;
        const raised = ctx.err.length;
        let was = this.canon;
        this.peg = written.map((a) => a.clone(ctx, { dup: true }));
        this.given = [...this.peg];
        let ready = this.stagedReady(ctx, count);
        // The next pass starts over, and a template meets what a maybe() makes a turn later: so take the turns here.
        for (let turn = 1; !ready && ctx.settle && turn < ctx.budget.passes &&
            raised === ctx.err.length && was !== this.canon; turn++) {
            was = this.canon;
            ready = this.stagedReady(ctx, count);
        }
        const out = ready ? make() : undefined;
        if (ready || raised === ctx.err.length || true === ctx._trialMode) {
            this.peg = written;
        }
        return out;
    }
    same(peer) {
        return super.same(peer) || true === peer?.isFunc && this.funcname() === peer.funcname() &&
            this.arrives === peer.arrives && this.sameParts(peer);
    }
    clone(ctx, spec) {
        const out = super.clone(ctx, spec);
        if (true === spec?.dup && Array.isArray(this.peg)) {
            out.peg = this.peg.map((a) => a.clone(ctx, { dup: true, path: out.path }));
        }
        // A fold that keeps a refusal is framed as written, pass after pass.
        if (this.folds) {
            out.written = this.written;
        }
        out.copyMade = this.copyMade;
        return out;
    }
    // The shape a staged func holds while it waits: not done, so the pass
    // loop keeps going; unchanged against TOP, so nothing reads an answer
    // it has not given; and collapsed against an identical twin at the
    // same position, so `key() & key()` does not grow a conjunct per pass.
    residuate(peer, ctx) {
        this.notdone();
        if (peer.isTop || (peer.id === this.id)) {
            // Cloned rather than returned: a driver that met the same object twice in one pass would charge the
            // revisit budget and report `unify_cycle`.
            return this.clone(ctx);
        }
        if (peer.isNil) {
            return peer;
        }
        if (peer.isFunc
            && peer.funcname() === this.funcname()
            && peer.path.join('.') === this.path.join('.')
            && peer.canon === this.canon) {
            return this;
        }
        const out = new ConjunctVal_1.ConjunctVal({ peg: [this, peer] }, ctx);
        out.site.row = this.site.row;
        out.site.col = this.site.col;
        out.site.url = this.site.url;
        out.site.len = this.site.len;
        out.site.src = this.site.src;
        return out;
    }
    unify(peer, ctx) {
        if (this.staged && !this.due(ctx)) {
            return this.residuate(peer, ctx);
        }
        const met = !peer.isTop && !peer.isNil && this.id !== peer.id;
        let through = met && wrapsBag(this);
        const te = ctx.explain && (0, utility_1.explainOpen)(ctx, ctx.explain, 'Func:' + this.funcname(), this, peer);
        let why = '';
        let out = this;
        let pegdone = true;
        if (this.id !== peer.id) {
            if (peer.isTop && (this.mark.type || this.mark.hide)) {
                this.dc = type_1.DONE;
            }
            else {
                let newpeg = [];
                // A mark on an argument stays there: a call marked before it's made would be left unmade.
                const mark = { type: this.mark.type, hide: this.mark.hide };
                let pegprep = this.prepare(ctx, this.peg);
                if (null === pegprep) {
                    pegdone = true;
                    newpeg = this.peg;
                }
                else {
                    this.peg = pegprep;
                    for (let arg of this.peg) {
                        let newarg = arg;
                        if (!arg.done) {
                            const inctx = this.isTypeFunc || this.isHideFunc ? ctx.setAside() : ctx;
                            const argctx = te ? inctx.clone({ explain: (0, utility_1.ec)(te, 'ARG') }) : inctx;
                            newarg = (0, unify_1.driveArg)(argctx, arg);
                            // The argument's riders ride its value, as a meet's do.
                            newarg = newarg.isNil ? newarg : (0, unify_1.rideOn)(argctx, newarg, arg, undefined);
                        }
                        pegdone &&= this.argReady(newarg) ||
                            (ctx.awaits && 0 === newpeg.length && ((passes(this) &&
                                (passesCheck(this, newarg) || armsWait(this, newarg, arg))) ||
                                (underStar(ctx, this) && armsWait(this, newarg, arg))));
                        newpeg.push(newarg);
                    }
                }
                // ABSENCE PROPAGATES, ahead of deferResolve.
                const gone = this.forgives ? undefined :
                    newpeg.find((a) => true === a.isAbsent);
                const off = met && !pegdone ? offKind(ctx, this, peer) : undefined;
                if (undefined !== off) {
                    (0, utility_1.explainClose)(te, this);
                    return off;
                }
                // What the document can't settle in a sealed or ridden bag waits for what the bag meets, or to be left out.
                const waits = (met || ctx.left) && !pegdone && !through && ctx.settle && wrapsBag(this, true) &&
                    !starHeld(ctx, this);
                through ||= waits;
                if ((pegdone || (through && wrapSettled(newpeg, waits))) &&
                    (undefined !== gone || !this.deferResolve(ctx, newpeg))) {
                    // The signature gate (sketch/SIGNATURES.0.md): the driven arguments against the declared
                    // signature, before the builtin's own logic sees them.
                    if (through) {
                        newpeg = [openWrap(ctx, newpeg[0], waits), ...newpeg.slice(1)];
                    }
                    // A call over a key that waits for its place waits with it, as any value.
                    const keyed = !newpeg.some((a) => a.isNil) &&
                        newpeg.some((a) => (0, unify_1.holds)(a, unify_1.unplaced));
                    let made = gone ?? (keyed ? waiting(ctx) :
                        (0, siggate_1.sigRefuse)(ctx, this, newpeg) ?? this.resolve(ctx, newpeg));
                    // A call that finds as it's made that it still has to wait answers itself.
                    if (made === this) {
                        (0, utility_1.explainClose)(te, this);
                        return this.residuate(peer, ctx);
                    }
                    if (made.isNil && (0, unify_1.readsKind)(this.chooses ? newpeg.slice(0, 1) : newpeg)) {
                        made = (0, err_1.overKind)(ctx, made);
                    }
                    const resolved = this.copyMade && !made.isNil ?
                        (0, SealVal_1.plainCopy)(made.clone(ctx, { dup: true }), false) : made;
                    // The TOP peer is DROPPED as the unit it is, and what a waiting maybe() read isn't driven twice.
                    out = peer.isTop && (resolved.done || true === this.waits) ? resolved :
                        (0, unify_1.unite)(te ? ctx.clone({ explain: (0, utility_1.ec)(te, 'PEG') }) : ctx, resolved, peer, 'func-' + this.funcname() + '/' + this.id);
                    (0, utility_1.propagateMarks)(this, out);
                    // A conflict with a template that arrives keeps its own place (ruling 119).
                    if (!(out.isNil && (true === this.arrives || true === out.ownPlace || waits))) {
                        // A rider's value is its argument, and a link's its address, written where it is.
                        if (!(this.rides() || this.answersAt(out)) || out.site.row < 0) {
                            out.site.row = this.site.row;
                            out.site.col = this.site.col;
                            out.site.url = this.site.url;
                            out.site.len = this.site.len;
                            out.site.src = this.site.src;
                        }
                        // A meet with the root's declaring map lands at the root.
                        out.path = true === peer.isMap && 0 < peer.aliasKeys.length ?
                            peer.path : this.path;
                    }
                    if (null !== pegprep || this.folds || this.chooses) {
                        out = (0, unify_1.rereadCall)(ctx, out, this.chooses ? this.choice() : newpeg, peer, () => {
                            const again = this.make(ctx, { peg: newpeg, mark });
                            again.path = this.path;
                            again.site = this.site;
                            again.copyMade = this.copyMade;
                            return again;
                        }, Val_1.WRAPPERS.has(this.funcname()) ? 'wraps' : this.chooses ? 'chooses' : this.folds ? 'folds' : undefined);
                    }
                    why += 'pegdone';
                }
                else if (peer.isTop) {
                    this.notdone();
                    out = this.make(ctx, { peg: newpeg, mark });
                    out.copyMade = this.copyMade;
                    out.stuck = ctx.settle && (this.isTypeFunc || this.isHideFunc) &&
                        newpeg[0]?.canon === this.peg[0]?.canon;
                    out.site.row = this.site.row;
                    out.site.col = this.site.col;
                    out.site.url = this.site.url;
                    out.site.len = this.site.len;
                    out.site.src = this.site.src;
                    out.path = this.path;
                    ctx.prov?.drove(this, out);
                    why += 'top';
                }
                else if (peer.isNil) {
                    this.notdone();
                    out = peer;
                    why += 'nil';
                }
                else {
                    this.notdone();
                    out = new ConjunctVal_1.ConjunctVal({ peg: [this, peer], mark }, ctx);
                    out.site.row = this.site.row;
                    out.site.col = this.site.col;
                    out.site.url = this.site.url;
                    out.site.len = this.site.len;
                    out.site.src = this.site.src;
                    out.path = this.path;
                    why += 'defer';
                }
            }
        }
        (0, utility_1.explainClose)(te, out);
        return out;
    }
    get canon() {
        return this.copyMade ? 'copy(' + this.called + ')' : this.called;
    }
    get called() {
        return this.funcname() + '(' + (this.peg.map((p) => p.canon).join(',')) + ')';
    }
    get framed() {
        return this.funcname() + '(' + (this.written ?? this.peg).map((p) => p.canon).join(',') + ')';
    }
    funcname() {
        return 'func';
    }
    rides() {
        return false;
    }
    answersAt(_out) {
        return false;
    }
    prepare(_ctx, args) {
        return args;
    }
    argReady(arg) {
        return arg.done;
    }
    resolve(ctx, _args) {
        return (0, err_1.makeNilErr)(ctx, 'func:' + this.funcname(), this, undefined, 'resolve');
    }
    deferResolve(_ctx, _args) {
        return false;
    }
} /* node:coverage ignore next 18 */
exports.FuncBaseVal = FuncBaseVal;
//# sourceMappingURL=FuncBaseVal.js.map