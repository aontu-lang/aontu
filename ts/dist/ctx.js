"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.AontuContext = void 0;
const type_1 = require("./type");
const MapVal_1 = require("./val/MapVal");
const ListVal_1 = require("./val/ListVal");
const err_1 = require("./err");
const REFUSED = '\u0004';
class AontuContext {
    constructor(cfg) {
        this.cc = -1;
        this.settle = false;
        // A settling pass changed nothing: what still waits, waits for nothing.
        this.still = false;
        // Only a copy reads what stands here: a declaration's body, or one a type() or a hide() marks.
        this.aside = false;
        // Templates meet: what a path within them names stands at a member, not here.
        this.tmpl = false;
        // A verdict is on the schema as written, so what only a copy reads counts in it too.
        this.judged = false;
        // The data are still to come, or meet the schema here: a check over a field with no value waits for one.
        this.awaits = false;
        // The data have left this place out: a call around a bag is made as where they meet it.
        this.left = false;
        this._finds = [];
        this.member = false;
        this.keeps = false;
        this.vars = {};
        this.probe = false;
        this.root = cfg.root;
        this.path = [...(cfg.path ?? [])];
        this.src = cfg.src;
        this.collect = cfg.collect ?? null != cfg.err;
        this.prov = cfg.prov;
        this.reads = cfg.reads;
        this.err = cfg.err ?? [];
        this.explain = Array.isArray(cfg.explain) ? cfg.explain : null;
        this.fs = cfg.fs ?? null;
        this.errfs = cfg.errfs ?? null;
        // Multiple unify passes will keep incrementing Val counter.
        this.vc = null == cfg.vc ? 1_000_000_000 : cfg.vc;
        this.cc = null == cfg.cc ? this.cc : cfg.cc;
        this.vars = cfg.vars ?? this.vars;
        this.texts = cfg.texts;
        this.seenI = cfg.seenI ?? 0;
        this.seen = cfg.seen ?? {};
        this.tooDeep = new Map();
        this.ways = new Map();
        this.bodies = new Map();
        this.srcpath = cfg.srcpath ?? undefined;
        this.deps = cfg.deps ?? {};
        this._pathmap = new Map();
        this._pathTrie = new Map();
        this._keyed = new Map();
        this._undecided = new Map();
        this._asking = new Map();
        this._pathidxNext = { n: 1 }; // 0 reserved for the root path
        this._depth = { n: 0, reach: Infinity, spent: 0, cycles: 0, of: new Map() };
        this._pathidx = 0;
        this.manifest = [];
        this.loads = [];
        this.opts = (0, type_1.DEFAULT_OPTS)();
        this.addopts(cfg.opts);
        // The shared defaults, whose boundaries test/spec/budget.tsv pins; a trust profile may set its own.
        const budget = this.opts.trust?.budget ?? {};
        this.budget = {
            passes: budget.passes ?? 9,
            revisits: 999,
            depth: budget.depth ?? 1000,
            alias: budget.alias ?? 1000000,
            trials: budget.trials ?? 100000,
            range: budget.range ?? 100000,
        };
        this._trials = { n: 0, memo: new Map(), range: 0 };
        this._read = [];
        this.taken = new Map();
    }
    begins(cc) {
        this.cc = cc;
        this.seen = {};
        this.tooDeep = new Map();
        this.taken = new Map();
    }
    get tries() {
        return true === this._trialMode || true === this._tried;
    }
    readsAt(path) {
        this._read.push(path.join('\u0000'));
    }
    // What was read from a point on, each place once, and the errors recorded. A refused cycle depends on how deep it was
    // met, so what met one is kept for no more than who asks next, with all the same held.
    metSince(from, errs = []) {
        const refused = this.refusedSince(from);
        const places = refused ? [REFUSED] : [...new Set(this._read.splice(from))];
        refused || places.forEach((to) => this._read.push(to));
        return {
            pass: this.taken, root: this.root, path: this.path, trial: this.tries, places, errs,
            end: this._read.length, view: this.view(places),
        };
    }
    metAgain(met) {
        const refused = REFUSED === met?.places[0];
        const same = undefined !== met && met.pass === this.taken && met.root === this.root && sameItems(met.path, this.path) &&
            (!met.trial || this.tries) && met.errs.every((e) => this.err.includes(e)) &&
            (!refused || met.end === this._read.length) && sameItems(met.view, this.view(met.places));
        if (same && !refused) {
            met.places.forEach((to) => this._read.push(to));
            met.places.filter((to) => to.startsWith('\u0003') && this._asking.has(to.slice(1)))
                .forEach((to) => this._asking.set(to.slice(1), true));
        }
        return same;
    }
    refuses() {
        this._read.push(REFUSED);
    }
    refusedSince(from) {
        return this._read.includes(REFUSED, from);
    }
    // Whether a refused cycle is recorded here, or around the reading that gathers its errors here.
    stands(cycle) {
        const stands = this.err.includes(cycle) || this._around?.[0] === this.err && this._around.includes(cycle);
        stands && this.refuses();
        return stands;
    }
    around(own) {
        return [own, ...(this._around?.[0] === this.err ? this._around.slice(1) : []),
            ...this.err.filter((e) => e === this._depth.cycle || 'unify_cycle' === e.why)];
    }
    // Whether the maybe() at a place is being asked.
    asks(at) {
        this._read.push('\u0002' + at);
        return this._asking.has(at);
    }
    // What the maybe() at a place asks has led back to it.
    asksBack(at) {
        this._read.push('\u0003' + at);
        this._asking.set(at, true);
    }
    // What reading these places depends on beside the tree: how the context reads, and what is held above them, or at all.
    view(places) {
        const it = this;
        const reads = [it.settle, it.still, it.aside, it.tmpl, it.judged, it._starred, it._apart, it.argsnap, it.argseen,
            it.checkArg, it.member, it._callAt, it._meetsHeld, it._matchRead, it.feeds?.join('\u0000')];
        return REFUSED === places[0] ? [...reads, this._armAt, this._restAt, this._besideAt] : [...reads,
            ...places.filter((to) => to.startsWith('\u0002')).map((to) => this._asking.has(to.slice(1))),
            ...heldAbove(this._armAt, places), ...heldAbove(this._restAt, places),
            ...[...(this._besideAt ?? [])].filter(([key]) => places.includes('\u0001' + key)).flat(2)];
    }
    clone(cfg) {
        const ctx = Object.create(this);
        ctx.path = cfg.path ?? this.path;
        ctx.root = cfg.root ?? this.root;
        if (undefined !== cfg.root) {
            ctx.ways = new Map();
            ctx.bodies = new Map();
        }
        ctx.var = Object.create(this.vars);
        ctx.collect = null != cfg.collect ? !!cfg.collect : ctx.collect;
        ctx.err = cfg.err ?? ctx.err;
        // A trial's errors are read where it's made.
        if (undefined !== cfg.err) {
            ctx.aside = false;
        }
        ctx.explain = Array.isArray(cfg.explain) ? cfg.explain : ctx.explain;
        ctx._pathstr = undefined;
        if (cfg.path !== undefined) {
            ctx._pathidx = undefined;
        }
        return ctx;
    }
    holdArm(path, arm, peer, own) {
        const ctx = Object.create(this);
        if (undefined === this._callAt) {
            ctx._armAt = new Map(this._armAt)
                .set(path.join('\u0000'), [arm, true === peer?.isTop ? undefined : peer, true === own]);
        }
        return ctx;
    }
    holdCall(path, arm, peer) {
        const ctx = this.holdArm(path, arm, peer, true);
        ctx._callAt = this._callAt ?? path.join('\u0000');
        return ctx;
    }
    holdRest(path, terms) {
        const rest = terms.filter((t) => !t.isTop);
        if (0 === rest.length) {
            return this;
        }
        const ctx = Object.create(this);
        const key = path.join('\u0000');
        ctx._restAt = new Map(this._restAt).set(key, [...this._restAt?.get(key) ?? [], ...rest]);
        return ctx;
    }
    // What a selection reads beside itself at its place: the data or the map its meet stands beside, and a literal in it.
    holdBeside(path, data, lit) {
        const ctx = Object.create(this);
        const key = path.join('\u0000');
        const was = this._besideAt?.get(key);
        ctx._besideAt = new Map(this._besideAt).set(key, [data ?? was?.[0] ?? was?.[1], lit]);
        return ctx;
    }
    setAside(tmpl = this.tmpl) {
        const ctx = Object.create(this);
        ctx.aside = true;
        ctx.tmpl = tmpl;
        return ctx;
    }
    // The context a member is found by a trial in, and none where that trial is being made.
    finding(at) {
        if (this._finds.some(([terms, part]) => terms === at[0] && part === at[1])) {
            return undefined;
        }
        const ctx = Object.create(this);
        ctx._finds = [...this._finds, at];
        return ctx;
    }
    asWritten() {
        const ctx = Object.create(this);
        ctx.awaits = false;
        return ctx;
    }
    starred() {
        const ctx = Object.create(this);
        ctx._starred = true;
        return ctx;
    }
    holds(keyed) {
        this._keyed.set(this.pathstr, keyed);
    }
    keyedAt(path) {
        return this._keyed.get(path.map(p => String(p).replaceAll('.', '\\.')).join('.'));
    }
    // Whether a list's element there may still move: one before it could be absent.
    movesAt(path, at) {
        return true !== this.still && 0 < this._undecided.size &&
            (this._undecided.get(path.slice(0, at).join('\u0000')) ?? Infinity) < Number(path[at]);
    }
    descend(key) {
        let childCache;
        if (Object.prototype.hasOwnProperty.call(this, '_childCache')) {
            childCache = this._childCache;
            const cached = childCache.get(key);
            if (cached !== undefined)
                return cached;
        }
        else {
            childCache = new Map();
            this._childCache = childCache;
        }
        const ctx = Object.create(this);
        ctx._pathstr = undefined;
        const parentIdx = this._pathidx;
        let childMap = this._pathTrie.get(parentIdx);
        if (childMap === undefined) {
            childMap = new Map();
            this._pathTrie.set(parentIdx, childMap);
        }
        let entry = childMap.get(key);
        if (entry === undefined) {
            entry = { idx: this._pathidxNext.n++, path: this.path.concat(key) };
            childMap.set(key, entry);
        }
        ctx._pathidx = entry.idx;
        ctx.path = entry.path;
        childCache.set(key, ctx);
        return ctx;
    }
    addopts(opts) {
        if (null != opts) {
            Object.assign(this.opts, opts);
        }
        this.collect = this.opts.collect ?? (null != this.opts.err || this.collect);
        this.err = this.opts.err ?? this.err;
        this.deps = this.opts.deps ?? this.deps;
        this.fs = this.opts.fs ?? this.fs;
        this.errfs = this.opts.errfs ?? this.errfs;
        this.explain = this.opts.explain ?? this.explain;
        this.src = ('string' === typeof this.opts.src ? this.opts.src : undefined) ?? this.src;
        this.srcpath = this.opts.path ?? this.srcpath;
    }
    adderr(err) {
        if (null != err && err.isNil) {
            if (null == err.primary) {
                err.primary = err;
            }
            if (!this.err.includes(err)) {
                this.err.push(err);
            }
            // The message waits for errmsg() or NilVal.gen: most of these are
            // transient, a trial's, and formatting each was a major hot path.
        }
    }
    errmsg() {
        return this.err
            .map((err) => (err && (null == err.msg || '' === err.msg)
            ? ((0, err_1.descErr)(err, this), err.msg)
            : err?.msg))
            .filter(msg => null != msg)
            .join('\n------\n');
    }
    find(path) {
        let node = this.root;
        let pI = 0;
        for (; pI < path.length; pI++) {
            let part = path[pI];
            if (node instanceof MapVal_1.MapVal) {
                node = node.peg[part];
            }
            else if (node instanceof ListVal_1.ListVal) {
                node = node.peg[part];
            }
            else {
                break;
            }
        }
        if (pI < path.length) {
            node = undefined;
        }
        return node;
    }
    get pathidx() {
        if (undefined === this._pathidx) {
            const key = this.path.join('\x00');
            let idx = this._pathmap.get(key);
            if (undefined === idx) {
                idx = this._pathmap.size;
                this._pathmap.set(key, idx);
            }
            this._pathidx = idx;
        }
        return this._pathidx;
    }
    get pathstr() {
        return this._pathstr ??
            (this._pathstr = this.path.map(p => String(p).replaceAll('.', '\\.')).join('.'));
    }
}
exports.AontuContext = AontuContext;
const sameItems = (a, b) => a === b || (a.length === b.length && a.every((v, i) => v === b[i]));
function heldAbove(held, places) {
    return [...(held ?? [])].filter(([key]) => places.some((to) => '' === key || to.startsWith(key + '\u0000'))).flat(2);
} /* node:coverage ignore next 9 */
//# sourceMappingURL=ctx.js.map