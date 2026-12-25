"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.PlaceVal = void 0;
exports.boundArgStart = boundArgStart;
exports.countRefused = countRefused;
exports.writtenCount = writtenCount;
exports.hasPlace = hasPlace;
exports.rebuild = rebuild;
exports.unboundHole = unboundHole;
exports.tableNames = tableNames;
exports.unknownCall = unknownCall;
exports.waitsOnHole = waitsOnHole;
exports.fillPlace = fillPlace;
const Val_1 = require("./Val");
const BagVal_1 = require("./BagVal");
const err_1 = require("../err");
const sig_1 = require("../sig");
const keyorder_1 = require("../keyorder");
class PlaceVal extends Val_1.Val {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isPlace = true;
    }
    // A hole left unbound stands for any value, as the definition reads an
    // unused declaration's body: against TOP it waits, never done, so a
    // call holding it is never made around it.
    unify(peer, _ctx) {
        if (peer.isTop) {
            this.notdone();
            return this;
        }
        return peer;
    }
    get canon() {
        return '_';
    }
    // A hole admits everything, so nothing sits above it, as for TOP.
    superior() {
        return this;
    }
}
exports.PlaceVal = PlaceVal;
// The calls whose arguments from the second on are templates.
const BINDING = new Set(['pack', 'each', 'apply', 'filter', 'emit']);
function boundArgStart(v) {
    return true === v?.isFunc ? boundFrom(v.funcname()) : Infinity;
}
function boundFrom(name) {
    return BINDING.has(name) ? 1 : Infinity;
}
// The generator an `outer` call names, counted out from the nearest (`_`
// is 0); undefined for a count that is not written as one.
function outerUp(v) {
    if (true !== v?.isOuterFunc) {
        return undefined;
    }
    const up = v.peg[0];
    if (undefined === up) {
        return 1;
    }
    return writtenCount(up) ? Number(up.peg) : undefined;
}
function writtenCount(up) {
    return (true === up.isInteger || true === up.isBigInteger) && 0 <= up.peg;
}
// An `outer` count that is not written as one is refused as written.
function countRefused(ctx, call, up, attempt) {
    const sig = sig_1.funcSig.outer;
    return (0, err_1.makeNilErr)(ctx, 'func_arg', call, up, attempt, {
        func: sig.name,
        sig: (0, sig_1.renderSig)(sig),
        arg: sig.args[0].name,
        argn: '1',
        got: up.canon,
    });
}
// Whether a named table holds an `outer` that counts past the generators
// in it: no generator around the emit that uses it fills one.
function strayOuter(v, level) {
    if (true === v?.isOuterFunc) {
        const up = outerUp(v);
        return undefined === up || level <= up;
    }
    const call = true === v?.isVal ? callOf(v) : undefined;
    const from = undefined === call ? Infinity : boundFrom(call.name);
    return true === v?.isVal &&
        partsOf(v).some((c, i) => strayOuter(c, from <= i ? level + 1 : level));
}
// A hole nothing binds where it is written (ruling 34): one outside the
// template of a generator, an apply or a filter's condition, one in a
// spread's template, and a name whose body holds one, though not as an
// emit's table. It is reported at the member it is written in.
function unboundHole(ctx, root) {
    const decls = new Map();
    declsIn(root, decls, new Set());
    const holed = new Set();
    const tables = new Set();
    for (const [key, body] of decls) {
        if (strayOuter(body, true === body.isFunc && 'emit' === body.funcname() ? 0 : 1)) {
            tables.add(key);
        }
    }
    let grew = true;
    while (grew) {
        grew = false;
        for (const [key, body] of decls) {
            if (!holed.has(key) && undefined !== looseIn(body, holed, tables, 0, [])) {
                holed.add(key);
                grew = true;
            }
        }
    }
    const found = looseIn(root, holed, tables, 0, []);
    if (undefined === found) {
        return undefined;
    }
    const at = found[0];
    const nil = true === at.isOuterFunc && undefined === outerUp(at) ?
        countRefused(ctx, at, at.peg[0], 'parse') :
        (0, err_1.makeNilErr)(ctx, 'hole_unbound', at, undefined, 'parse');
    nil.path = found[1];
    return nil;
}
// An unknown name, a wrong count or a spread among the arguments is refused
// wherever it stands, even where a trial or maybe would read it as admitting
// nothing (decision 77 of sketch/DEFINITION.0.md). A declaration's body
// counts, reported where it is declared, and of several the least by path is
// reported.
function unknownCall(root) {
    const found = [];
    const seen = new Set();
    refusedCallIn(root, [], false, seen, found);
    for (const [body, path] of declBodies(root)) {
        refusedCallIn(body, path, true, seen, found);
    }
    let least = undefined;
    for (const f of found) {
        if (undefined === least ||
            (0, keyorder_1.cmpCodePoint)(f[1].join('\x00'), least[1].join('\x00')) < 0) {
            least = f;
        }
    }
    if (undefined === least) {
        return undefined;
    }
    const nil = least[0];
    nil.path = least[1];
    return nil;
}
// `maybe()` is how canon writes an absence, so it is read back as one.
function refusedCall(v) {
    return true === v.isNil && ('unknown_function' === v.why ||
        ('invalid-arg' === v.why && null != v.refusedCall) ||
        ('func_arity' === v.why &&
            !('maybe' === v.refusedCall?.name && 0 === v.refusedCall.args.length)));
}
// Both walks keep their own stack, as aliasCycle does: a document may nest
// deeper than the host's stack, and the order is the recursive one.
function refusedCallIn(start, startPath, startCalls, seen, found) {
    const stack = [[start, startPath, startCalls]];
    while (0 < stack.length) {
        const [v, path, calls] = stack.pop();
        if (true !== v?.isVal || seen.has(v)) {
            continue;
        }
        seen.add(v);
        if (refusedCall(v)) {
            found.push([v, path]);
            continue;
        }
        const next = [];
        const call = callOf(v);
        const peg = v.peg;
        if (undefined !== call) {
            call.args.forEach((arg) => next.push([arg, path, true]));
        }
        else {
            if (Array.isArray(peg) || true === peg?.isVal) {
                [peg].flat().forEach((item, i) => next.push([item,
                    true === v.isList && !calls ? [...path, '' + i] : path,
                    calls || true === v.isOp || true === v.isConstraint]));
            }
            else if (null != peg && 'object' === typeof peg) {
                for (const k of Object.keys(peg)) {
                    if (!(v.aliasKeys ?? []).includes(k)) {
                        next.push([peg[k], calls ? path : [...path, k], calls]);
                    }
                }
            }
            next.push([v.spread?.cj, path, calls]);
        }
        pushReversed(stack, next);
    }
}
// One push per item: a list's elements, spread as arguments, overflow the
// host's limit on them long before the stack does.
function pushReversed(stack, next) {
    for (let i = next.length - 1; 0 <= i; i--) {
        stack.push(next[i]);
    }
}
function declBodies(start) {
    const out = [];
    const seen = new Set();
    const stack = [[start, []]];
    while (0 < stack.length) {
        const [v, path] = stack.pop();
        if (true !== v?.isVal || seen.has(v)) {
            continue;
        }
        seen.add(v);
        for (const k of v.aliasKeys ?? []) {
            out.push([v.peg[k], path]);
        }
        const next = [];
        const peg = v.peg;
        if (true === v.isMap && null != peg && 'object' === typeof peg) {
            for (const k of Object.keys(peg)) {
                if (!(v.aliasKeys ?? []).includes(k)) {
                    next.push([peg[k], [...path, k]]);
                }
            }
            next.push([v.spread?.cj, path]);
        }
        else {
            partsOf(v).forEach((c) => next.push([c, path]));
        }
        pushReversed(stack, next);
    }
    return out;
}
function declsIn(v, decls, seen) {
    if (true !== v?.isVal || seen.has(v)) {
        return;
    }
    seen.add(v);
    for (const key of v.aliasKeys ?? []) {
        decls.set(key, v.peg[key]);
    }
    partsOf(v).forEach((c) => declsIn(c, decls, seen));
}
// The names an emit takes as its table whose bodies are written as a map
// or a list: each is left as written, as the body of `emit(_, t)` is.
function tableNames(root) {
    const decls = new Map();
    declsIn(root, decls, new Set());
    const used = new Set();
    const seen = new Set();
    const stack = [root];
    while (0 < stack.length) {
        const v = stack.pop();
        if (true !== v?.isVal || seen.has(v)) {
            continue;
        }
        seen.add(v);
        const call = callOf(v);
        const named = 'emit' === call?.name ? call.args[1] : undefined;
        if (undefined !== named?.aliasKey) {
            used.add(named.aliasKey);
        }
        pushReversed(stack, partsOf(v));
    }
    return new Set([...used].filter((key) => {
        const body = decls.get(key);
        return true === body?.isMap || true === body?.isList;
    }));
}
// The path steps through members only: a list or a map inside a call's
// arguments is no member, and the engines shape those differently.
// `level` counts the templates `v` stands in.
function looseIn(v, holed, tables, level, path, calls = false) {
    const up = true === v?.isPlace ? 0 : outerUp(v);
    if (undefined !== up || true === v?.isOuterFunc) {
        return undefined !== up && up < level ? undefined : [v, path];
    }
    if (true === v?.isRef) {
        return holed.has(v.aliasKey) ? [v, path] : undefined;
    }
    if (true !== v?.isVal) {
        return undefined;
    }
    const call = callOf(v);
    if (undefined !== call) {
        const from = boundFrom(call.name);
        for (let i = 0; i < call.args.length; i++) {
            const arg = call.args[i];
            if ('emit' === call.name && 1 === i && undefined !== arg?.aliasKey) {
                if (tables.has(arg.aliasKey)) {
                    return [arg, path];
                }
                continue;
            }
            const found = looseIn(arg, holed, tables, from <= i ? level + 1 : level, path, true);
            if (undefined !== found) {
                return found;
            }
        }
        return undefined;
    }
    const peg = v.peg;
    if (Array.isArray(peg) || true === peg?.isVal) {
        const items = [peg].flat();
        for (let i = 0; i < items.length; i++) {
            const found = looseIn(items[i], holed, tables, level, true === v.isList && !calls ? [...path, '' + i] : path, calls || true === v.isOp || true === v.isConstraint);
            if (undefined !== found) {
                return found;
            }
        }
    }
    else if (null != peg && 'object' === typeof peg) {
        for (const k of Object.keys(peg)) {
            if (!(v.aliasKeys ?? []).includes(k)) {
                const found = looseIn(peg[k], holed, tables, level, calls ? path : [...path, k], calls);
                if (undefined !== found) {
                    return found;
                }
            }
        }
    }
    return looseIn(v.spread?.cj, holed, tables, 0, path, calls);
}
// A call's name and arguments: a refused one's are as written.
function callOf(v) {
    return true === v.isFunc ? { name: v.funcname(), args: v.peg } : v.refusedCall;
}
function partsOf(v) {
    const peg = callOf(v)?.args ?? v.peg;
    const parts = Array.isArray(peg) ? [...peg] : true === peg?.isVal ? [peg] :
        null != peg && 'object' === typeof peg ? Object.values(peg) : [];
    return null == v.spread?.cj ? parts : [...parts, v.spread.cj];
}
// A hole at any depth, but in a nested generator's template; with bags
// false none a container holds, as a call waits on its own arguments' holes.
function holeIn(v, bags) {
    if (true === v?.isPlace) {
        return true;
    }
    if (!bags && (true === v?.isMap || true === v?.isList)) {
        return false;
    }
    const peg = v?.peg;
    const kids = Array.isArray(peg) ? peg.slice(0, boundArgStart(v)) :
        true === peg?.isVal ? [peg] : bags && null != peg && 'object' === typeof peg ? Object.values(peg) : [];
    return kids.some((c) => true === c?.isVal && holeIn(c, bags));
}
function hasPlace(v) {
    return holeIn(v, true);
}
function waitsOnHole(v) {
    return holeIn(v, false);
}
// Each hole an instance's template holds, bound to the value it is made
// from, and each `outer` a nested generator's template holds that counts
// out to this one: a hole there is that generator's own.
function fillPlace(v, fill, ctx) {
    return fillAt(v, fill, ctx, 0);
}
function fillAt(v, fill, ctx, level) {
    if (level === (true === v.isPlace ? 0 : outerUp(v))) {
        return fill.clone(ctx, { path: [...v.path] });
    }
    // A count is read as written, so no fill reaches into one.
    if (true === v.isOuterFunc) {
        return v;
    }
    const peg = v.peg;
    const bound = boundArgStart(v);
    if (Array.isArray(peg)) {
        let changed = false;
        const out = peg.map((c, cI) => {
            if (true !== c?.isVal) {
                return c;
            }
            const f = fillAt(c, fill, ctx, bound <= cI ? level + 1 : level);
            changed = changed || f !== c;
            return f;
        });
        return changed ? rebuild(v, out, ctx) : v;
    }
    if (true === peg?.isVal) {
        const f = fillAt(peg, fill, ctx, level);
        return f === peg ? v : rebuild(v, f, ctx);
    }
    if (null != peg && 'object' === typeof peg) {
        let changed = false;
        const out = (0, BagVal_1.keyTable)();
        for (const k of Object.keys(peg)) {
            const c = peg[k];
            // No isVal guard: a slot holding something that is not a Val
            // answers itself, because fillAt's own first tests -- is it a
            // hole, has it a peg -- are all false for one.
            const f = fillAt(c, fill, ctx, level);
            changed = changed || f !== c;
            out[k] = f;
        }
        return changed ? rebuild(v, out, ctx) : v;
    }
    return v;
}
// A clone carrying a new peg. `clone` shares the peg by reference (see
// Val.clone), which is exactly what must NOT happen here: the tree
// being filled is a template, and the fill is one destination's.
function rebuild(v, peg, ctx) {
    const out = v.clone(ctx);
    out.peg = peg;
    // A waiting bound reads its arguments from `pending`, not its peg.
    if (null != out.pending) {
        out.pending = { atom: out.pending.atom, args: out.atomArgs(peg) };
    }
    out.dc = 0;
    return out;
} /* node:coverage ignore next 15 */
//# sourceMappingURL=PlaceVal.js.map