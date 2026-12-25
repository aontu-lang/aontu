"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.Provenance = exports.INNER_OF = exports.WRITTEN = exports.FROM_SPREAD = void 0;
exports.markSpread = markSpread;
const keyorder_1 = require("./keyorder");
// Set on a spread template's per-key clone, at the one place a spread
// is applied (MapVal/ListVal.unify), and carried by a clone of it.
exports.FROM_SPREAD = '_fromSpread';
exports.WRITTEN = '_written';
exports.INNER_OF = '_innerOf';
function markSpread(v, seen) {
    const marked = seen ?? new Set();
    if (null == v || true !== v.isVal || marked.has(v)) {
        return;
    }
    marked.add(v);
    v[exports.FROM_SPREAD] = true;
    if (true === v.isMap || true === v.isList) {
        for (const m of [...Object.values(v.peg), v.spread.cj]) {
            markSpread(m, marked);
        }
    }
    else if (Array.isArray(v.peg)) {
        // A junction, a func's arguments, an op's operands: every one of
        // them can hold the value that reaches the destination.
        for (const m of v.peg) {
            markSpread(m, marked);
        }
    }
    else if (true === v.isPref) {
        markSpread(v.peg, marked);
    }
}
// The children that stand at the SAME path as v. See INNER_OF.
function samePathKids(v) {
    if (true === v.isMap || true === v.isList || true === v.isConjunct) {
        return [];
    }
    if (true === v.isPref) {
        return null != v.peg && true === v.peg.isVal ? [v.peg] : [];
    }
    return Array.isArray(v.peg)
        ? v.peg.filter((k) => null != k && true === k.isVal) : [];
}
function cmpSite(a, b) {
    return (0, keyorder_1.cmpCodePoint)(a.site.file, b.site.file) ||
        a.site.row - b.site.row ||
        a.site.col - b.site.col ||
        (0, keyorder_1.cmpCodePoint)(a.canon, b.canon);
}
function roleOf(v) {
    if (true === v[exports.FROM_SPREAD]) {
        return 'spread';
    }
    if (true === v.isRef) {
        return 'ref';
    }
    if (true === v.isPref) {
        return 'pref';
    }
    return 'literal';
}
// A call drives its arguments in place; its author wrote them as they were.
function statement(v) {
    const driven = [];
    const restore = (w) => {
        if (true === w.isFunc && undefined !== w.written) {
            driven.push([w, w.peg]);
            w.peg = w.written;
        }
        kidsOf(w).forEach(restore);
    };
    restore(v);
    const canon = v.canon;
    driven.reverse().forEach(([w, peg]) => w.peg = peg);
    return canon;
}
function kidsOf(v) {
    const kids = true === v.isMap || true === v.isList ? Object.values(v.peg ?? {}) :
        Array.isArray(v.peg) ? v.peg : [v.peg];
    return kids.filter((k) => true === k?.isVal);
}
// A template is one value at every member, so what leaves a place is seen there again.
function tells(rec, told) {
    rec.conjuncts = told;
    rec.seen = new Set(told.map((c) => c.id));
}
class Provenance {
    constructor() {
        this.paths = new Map();
        this.containers = new Map();
        this.lists = [];
    }
    within(depth, list, unify) {
        const outer = this.lists;
        this.lists = outer.slice(0, depth);
        this.lists[depth] = list;
        try {
            return unify();
        }
        finally {
            this.lists = outer;
        }
    }
    // A list that leaves elements out moves the others up, each at its place in `kept`, with what it recorded of them.
    moved(path, list, kept) {
        const head = path.map((p) => p + '.').join('');
        const told = [];
        for (const [key, rec] of this.paths) {
            const own = key.startsWith(head) ? rec.conjuncts.filter((c) => list === c.lists[path.length]) : [];
            tells(rec, rec.conjuncts.filter((c) => !own.includes(c)));
            told.push([key.slice(head.length), own]);
        }
        for (const [below, own] of told) {
            const [at, ...steps] = below.split('.');
            const to = kept.indexOf(Number(at));
            if (0 < own.length && 0 <= to) {
                const rec = this.recordAt(head + [to, ...steps].join('.'));
                tells(rec, [...rec.conjuncts, ...own]);
            }
        }
    }
    // Lists that meet stand as one, so what either recorded moves with it.
    joined(path, list, into) {
        for (const rec of this.paths.values()) {
            for (const c of rec.conjuncts.filter((c) => list === c.lists[path.length])) {
                c.lists = c.lists.map((l, depth) => path.length === depth ? into : l);
            }
        }
    }
    writtenFrom(v) {
        if (null == v || true !== v.isVal || true === v[exports.WRITTEN]) {
            return;
        }
        v[exports.WRITTEN] = true;
        for (const k of kidsOf(v)) {
            this.writtenFrom(k);
        }
        // OUTERMOST WINS: the walk is top-down, so a value already pointed
        // at a container is inside that one and this one, and the answer
        // the author wants is the whole written statement.
        for (const k of samePathKids(v)) {
            if (null == k[exports.INNER_OF]) {
                k[exports.INNER_OF] = v.id;
                this.containers.set(v.id, v);
            }
        }
        if (null != v.spread?.cj) {
            this.writtenFrom(v.spread.cj);
        }
    }
    // A copy of a value read in part stands for the whole one, as its author wrote it.
    drove(from, to) {
        to[exports.INNER_OF] = from.id;
        this.containers.set(from.id, from);
    }
    // One meet. Both operands are candidate contributions; the result is
    // remembered so a later meet does not mistake it for a source.
    record(path, a, b, out) {
        const rec = this.recordAt(path.join('.'));
        this.contribute(rec, a);
        this.contribute(rec, b);
        if (null != out && true === out.isVal && out !== a && out !== b) {
            rec.made.add(out.id);
        }
    }
    recordAt(key) {
        const rec = this.paths.get(key) ?? { conjuncts: [], made: new Set(), seen: new Set() };
        this.paths.set(key, rec);
        return rec;
    }
    contribute(rec, v) {
        if (null == v || true !== v.isVal || true === v.isTop || true === v.isNil ||
            rec.made.has(v.id) || rec.seen.has(v.id)) {
            return;
        }
        // PART OF a written value is not a value beside it: report the
        // whole statement the author wrote, whichever piece of it the
        // fixpoint happened to meet here. See INNER_OF.
        let outer = v;
        for (let up = this.containers.get(outer[exports.INNER_OF]); null != up; up = this.containers.get(outer[exports.INNER_OF])) {
            outer = up;
        }
        if (outer !== v) {
            this.contribute(rec, outer);
            return;
        }
        // Not the author's: see WRITTEN.
        if (true !== v[exports.WRITTEN] && true !== v[exports.FROM_SPREAD]) {
            return;
        }
        if (true === v.isConjunct && Array.isArray(v.peg)) {
            rec.seen.add(v.id);
            for (const term of v.peg) {
                this.contribute(rec, term);
            }
            return;
        }
        rec.seen.add(v.id);
        rec.conjuncts.push({
            canon: statement(v),
            id: v.id,
            lists: this.lists,
            role: roleOf(v),
            // COALESCED, unlike vet's siteOf: a `why` run reads whatever
            // source it was handed, and an inline document (a spec row, a
            // piped stdin) has no file name to stamp. The Go port answers
            // the empty string for the same value, so the two agree.
            site: {
                col: v.site.col, file: v.site.url ?? '', len: v.site.len,
                row: v.site.row,
            },
            src: v.site.src,
            ...(true === v.isPref ? { rank: v.rank } : {}),
        });
    }
    stands(path, v) {
        const key = path.join('.');
        const rec = this.paths.get(key);
        if (null != rec && 0 < rec.conjuncts.length) {
            return;
        }
        this.record(path, v, undefined, undefined);
    }
    at(path) {
        const rec = this.paths.get(path.join('.'));
        if (null == rec) {
            return [];
        }
        const shown = new Map();
        const order = ['spread', 'ref', 'pref', 'literal'];
        const out = [];
        for (const c of rec.conjuncts.slice().sort(cmpSite)) {
            if (c.site.row < 0) {
                out.push(c);
                continue;
            }
            const key = [c.src, c.site.file,
                c.site.row, c.site.col, c.site.len].join('\u0000');
            const had = shown.get(key);
            if (null == had) {
                shown.set(key, c);
                out.push(c);
            }
            else if (order.indexOf(c.role) < order.indexOf(had.role)) {
                had.role = c.role;
            }
        }
        return out.map(({ id, lists, ...rest }) => rest);
    }
}
exports.Provenance = Provenance;
//# sourceMappingURL=provenance.js.map