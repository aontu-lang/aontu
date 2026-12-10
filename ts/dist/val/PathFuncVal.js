"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.PathFuncVal = void 0;
const err_1 = require("../err");
const FuncBaseVal_1 = require("./FuncBaseVal");
const PathVal_1 = require("./PathVal");
// The address a reference SPELLS, or undefined when its segments
// cannot spell one (a variable segment, a parent step after the first
// named segment). Leading `.` entries in a relative ref's peg are
// parent steps; the spelling is the same grammar a link reads, so one
// address parser stays the single gate.
function captureSpelling(rv) {
    const parts = [];
    let up = 0;
    let lead = true;
    for (const p of rv.peg) {
        if ('string' !== typeof p) {
            return undefined;
        }
        if ('.' === p) {
            if (!lead) {
                return undefined;
            }
            up++;
        }
        else {
            lead = false;
            parts.push(p);
        }
    }
    const rooted = rv.absolute || undefined !== rv.froot;
    if (0 === parts.length || (rooted && 0 < up)) {
        return undefined;
    }
    const segs = rooted ? [...(rv.froot ? rv.scope() : []), ...parts] : parts;
    // Checked before the join, where a dot in a landing key would split into another node's address.
    if (!segs.every(PathVal_1.isAddressSegment)) {
        return undefined;
    }
    return rooted ? '$.' + segs.join('.') : '.'.repeat(up + 1) + segs.join('.');
}
class PathFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isPathFunc = true;
        this.prepared = 0;
        // The address prepare took from a written reference or string, which canon writes once.
        this.captured = false;
    }
    make(_ctx, spec) {
        const pathfunc = new PathFuncVal(spec);
        pathfunc.prepared = this.prepared;
        pathfunc.captured = this.captured;
        return pathfunc;
    }
    funcname() {
        return 'path';
    }
    prepare(ctx, args) {
        if (0 === this.prepared) {
            this.prepared++;
            const arg = args[0];
            // The kind form: no argument to capture.
            if (null == arg) {
                return [];
            }
            let spelling;
            if (true === arg.isRef) {
                spelling = captureSpelling(arg);
            }
            else if (true === arg.isScalar && 'string' === typeof arg.peg) {
                spelling = (0, PathVal_1.textAddress)(arg.peg);
            }
            else {
                return args;
            }
            if (undefined === spelling || undefined === (0, PathVal_1.parseAddress)(spelling)) {
                return [(0, err_1.makeNilErr)(ctx, 'path_address', this, arg)];
            }
            this.captured = true;
            return [new PathVal_1.PathVal({ peg: spelling }, ctx)];
        }
        return args;
    }
    get canon() {
        return this.captured ? this.peg[0].canon : super.canon;
    }
    resolve(ctx, args) {
        if (0 === args.length) {
            const out = new PathVal_1.PathKindVal({}, ctx);
            out.site = this.site;
            out.path = this.path;
            return out;
        }
        const arg = args[0];
        if (true === arg.isPath || true === arg.isNil) {
            return arg;
        }
        // The COMPUTED argument, driven by the loop above: a string
        // converts by the address grammar, exactly as a literal does at
        // capture; anything else was never a path expression.
        if (true === arg.isScalar && 'string' === typeof arg.peg && true !== arg.isTyped) {
            const spelling = (0, PathVal_1.textAddress)(arg.peg);
            if (undefined === (0, PathVal_1.parseAddress)(spelling)) {
                return (0, err_1.makeNilErr)(ctx, 'path_address', this, arg);
            }
            return new PathVal_1.PathVal({ peg: spelling }, ctx);
        }
        return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this);
    }
} /* node:coverage ignore next 6 */
exports.PathFuncVal = PathFuncVal;
//# sourceMappingURL=PathFuncVal.js.map