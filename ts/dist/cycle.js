"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.aliasCycle = aliasCycle;
exports.resultCycle = resultCycle;
const err_1 = require("./err");
const PrefVal_1 = require("./val/PrefVal");
// A path steps through these as through the value they hold.
const RIDERS = new Set(['hide', 'type', 'meta', 'deprecate', 'ident', 'close', 'open']);
// A generator merges what it makes into its own place, so a source
// beneath that place reads what it makes: a cycle (ruling 134).
const MAKERS = new Set(['pack', 'each', 'filter', 'apply', 'emit']);
const OPEN = 1;
const DONE = 2;
// THE ALIAS-CYCLE RULE (decisions 1, 2 and 7 of sketch/DEFINITION.0.md
// section 7): a name or a path that reaches itself with no key and no
// element between has no finite derivation, so it is refused before
// evaluation instead of by a budget. A name is a path from the root, so
// one graph holds both, and a step into a member is the guard.
function aliasCycle(ctx, root) {
    const starts = [];
    const roots = rootMaps(root);
    positions(roots, [], starts);
    const found = cycleIn(graph(roots, starts), starts);
    if (undefined !== found) {
        const nil = (0, err_1.makeNilErr)(ctx, 'path_cycle', found.ref);
        nil.path = found.path;
        return nil;
    }
    return undefined;
}
// Once the tree settles, a `match` the schema leaves to the data stands for every result the data could take, so a
// cycle one of them closes, or what it chooses by, is the schema's error, whatever the data (ruling 142). One the
// schema settles, wherever another's result holds it, stands for the result it takes.
function resultCycle(ctx, res) {
    const opened = new Map();
    let waits = false;
    const open = (v) => {
        if (true !== v.isMatchFunc || true === v.done) {
            return undefined;
        }
        let out = opened.get(v);
        if (undefined === out) {
            const own = v.readsOwn();
            const taken = own ? undefined : v.settledOn(ctx);
            waits ||= undefined === taken;
            out = undefined !== taken ? { results: taken.isNil ? [] : [taken], choice: [], own } :
                { results: v.results(ctx), choice: v.choice(), own };
            opened.set(v, out);
        }
        return out;
    };
    const starts = [];
    const roots = rootMaps(res);
    positions(roots, [], starts, open);
    const g = graph(roots, starts, open);
    const found = waits ? cycleIn(g, starts) : undefined;
    if (undefined !== found) {
        (0, err_1.makeNilErr)(ctx, 'path_cycle', found.ref).path = found.path;
    }
}
function cycleIn(g, starts) {
    const state = new Map();
    // The search keeps its own stack: a chain of names can run deeper
    // than the host's.
    const stack = [];
    const enter = (path) => {
        const id = path.join('\u0000');
        if (OPEN === state.get(id)) {
            return stack.find((frame) => frame.id === id);
        }
        if (undefined === state.get(id)) {
            state.set(id, OPEN);
            stack.push({ id, path, edges: edges(g, path), at: 0, ref: undefined });
        }
        return undefined;
    };
    // A cycle is reported where the document first reaches it, as the
    // engines report one they meet while evaluating.
    for (const start of starts) {
        let found = enter(start);
        while (undefined === found && 0 < stack.length) {
            const top = stack[stack.length - 1];
            if (top.at < top.edges.length) {
                const [ref, to] = top.edges[top.at++];
                top.ref = ref;
                found = enter(to);
            }
            else {
                state.set(top.id, DONE);
                stack.pop();
            }
        }
        if (undefined !== found) {
            return found;
        }
    }
    return undefined;
}
// Each place's reads, the places that read each place, and the places
// read beneath each one, so that a generator's check walks back from
// what lies beneath its place instead of on from each of its sources.
function graph(roots, starts, open) {
    const g = { roots, reads: new Map(), readers: new Map(), beneath: new Map(), led: new Map(), open };
    for (const from of starts) {
        for (const [, to] of reads(g, from)) {
            const id = to.join('\u0000');
            if (!g.readers.has(id)) {
                for (let i = 0; i < to.length; i++) {
                    add(g.beneath, to.slice(0, i).join('\u0000'), to);
                }
            }
            add(g.readers, id, from);
        }
    }
    return g;
}
function add(map, id, path) {
    const at = map.get(id);
    if (undefined === at) {
        map.set(id, [path]);
    }
    else {
        at.push(path);
    }
}
// A generator a result holds is no source here: which one the data takes is still to say (ruling 139).
function edges(g, path) {
    const out = [...reads(g, path)];
    for (const term of termsAt(g.roots, path)) {
        for (const source of sources(term, [])) {
            for (const [ref, to] of refsOf(source, true, g.open)) {
                if (beneathFrom(g, path, to)) {
                    out.push([ref, path]);
                }
            }
        }
    }
    return out;
}
function reads(g, path) {
    const id = path.join('\u0000');
    let out = g.reads.get(id);
    if (undefined === out) {
        const passed = [];
        out = termsAt(g.roots, path, g.open, passed).concat(passed).flatMap((v) => refsOf(v, false, g.open));
        g.reads.set(id, out);
    }
    return out;
}
function refsOf(v, source, open) {
    const out = [];
    for (const [ref, from] of unguarded(v, undefined, [], source, open)) {
        const to = target(ref, from);
        if (undefined !== to) {
            out.push([ref, to]);
        }
    }
    return out;
}
// The sources of the generators a term stands for at its own place.
function sources(v, out) {
    if (true === v?.isFunc && MAKERS.has(v.funcname())) {
        out.push(v.peg[0]);
    }
    else if (true === v?.isVal && true !== v.isMap && true !== v.isList &&
        true !== v.isRef && true !== v.isConstraint) {
        const kids = true === v.isFunc ?
            (RIDERS.has(v.funcname()) ? [v.peg[0]] : []) :
            Array.isArray(v.peg) ? v.peg : [v.peg];
        for (const k of kids) {
            sources(k, out);
        }
    }
    return out;
}
// Whether a place, or one its names lead to, lies beneath `at`: the
// places that lead beneath `at` are found once for each `at`.
function beneathFrom(g, at, from) {
    if (at.length < from.length && at.every((step, i) => step === from[i])) {
        return true;
    }
    const id = at.join('\u0000');
    let led = g.led.get(id);
    if (undefined === led) {
        led = new Set();
        const todo = [...(g.beneath.get(id) ?? [])];
        while (0 < todo.length) {
            const pid = todo.pop().join('\u0000');
            if (!led.has(pid)) {
                led.add(pid);
                for (const reader of g.readers.get(pid) ?? []) {
                    todo.push(reader);
                }
            }
        }
        g.led.set(id, led);
    }
    return led.has(from.join('\u0000'));
}
function rootMaps(v) {
    return true === v?.isMap ? [v] :
        true === v?.isConjunct && Array.isArray(v.peg) ? v.peg.flatMap(rootMaps) : [];
}
// The place a reference names, or none where a call or a template's place decides it.
function target(ref, from) {
    return true !== ref.absolute && null === from ? undefined : ref.plainRefPath(from);
}
// The terms at a place. Once the tree settles, a step reads through a path to what it names, once each, and through a
// `match` to its results, where what the `match` chooses by goes to `passed`.
function termsAt(roots, path, open, passed, seen = new Set()) {
    const bags = (v) => unwrap(v, open, passed).flatMap((u) => {
        if (undefined === open || true !== u.isRef || seen.has(u)) {
            return [u];
        }
        seen.add(u);
        const to = target(u, undefined);
        return undefined === to ? [] : termsAt(roots, to, open, passed, seen).flatMap(bags);
    });
    let at = roots;
    for (const step of path) {
        const next = [];
        const terms = at.flatMap(bags);
        for (const v of terms) {
            if (true === v.isMap && Object.prototype.hasOwnProperty.call(v.peg, step)) {
                next.push(v.peg[step]);
            }
            else if (true === v.isList && /^(0|[1-9][0-9]*)$/.test(step) && +step < v.peg.length) {
                next.push(v.peg[+step]);
            }
        }
        // A spread that is a path or a name meets each member there is (ruling 146).
        if (0 < next.length) {
            next.push(...terms.filter((v) => true === v.spread?.cj?.isRef).map((v) => v.spread.cj));
        }
        at = next;
    }
    return at;
}
function unwrap(v, open, passed) {
    const opened = open?.(v);
    if (undefined !== opened) {
        passed?.push(...(opened.own ? [] : opened.choice));
        return opened.results.flatMap((r) => unwrap(r, open, passed));
    }
    if (true === v?.isConjunct && Array.isArray(v.peg)) {
        return v.peg.flatMap((t) => unwrap(t, open, passed));
    }
    return true === v?.isFunc && RIDERS.has(v.funcname()) && null != v.peg[0] ?
        unwrap(v.peg[0], open, passed) : [v];
}
// The references a term holds with no key and no element between, each with where a relative one reads from. Only a
// trial's count and branches are read, so `contains` keeps its member term and `rest` all but a cover's `if`, as the
// definition reads them.
function unguarded(v, from, out, source, open) {
    if (true !== v?.isVal || true === v.isMap || true === v.isList) {
        return out;
    }
    if (true === v.isRef) {
        out.push([v, from]);
        return out;
    }
    const opened = open?.(v);
    if (undefined !== opened) {
        opened.choice.forEach((c) => unguarded(c, opened.own ? null : from, out, source, open));
        opened.results.forEach((r) => unguarded(r, from, out, source, open));
        return out;
    }
    const kids = true === v.isConstraint ? trialArgs(v) :
        true === v.isFunc ? callArgs(v, source) :
            Array.isArray(v.peg) ? v.peg : [v.peg];
    const call = true === v.isConstraint || true === v.isFunc;
    kids.forEach((k, i) => unguarded(k, !call ? from :
        undefined === open || (0, PrefVal_1.landsElsewhere)(v, i) ? null : true === v.isConstraint ? from ?? v.path : from, out, source, open));
    return out;
}
// Which result a `match` in a source takes is evaluation's to say, so
// there the check reads its subject alone.
function callArgs(v, source) {
    const name = v.funcname();
    return 'path' === name ? [] : source && 'match' === name ? v.peg.slice(0, 1) : v.peg;
}
function trialArgs(v) {
    const atom = v.pending?.atom;
    const args = v.pending?.args ?? [];
    return [
        ...('contains' === atom ? args.slice(1) :
            'rest' === atom ? args.slice(1).filter((c) => true === c?.isMap)
                .map((c) => c.peg.if) : args),
        ...v.musts.map((m) => m.v),
    ];
}
// Every place the document writes, in the order it writes them.
function positions(terms, path, out, open) {
    for (const v of terms.flatMap((t) => unwrap(t, open))) {
        if (true === v.isMap) {
            for (const k of Object.keys(v.peg)) {
                out.push([...path, k]);
                positions([v.peg[k]], [...path, k], out, open);
            }
        }
        else if (true === v.isList) {
            v.peg.forEach((e, i) => {
                out.push([...path, '' + i]);
                positions([e], [...path, '' + i], out, open);
            });
        }
    }
} /* node:coverage ignore next 6 */
//# sourceMappingURL=cycle.js.map