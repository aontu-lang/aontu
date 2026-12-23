"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.GreatestFuncVal = exports.LeastFuncVal = exports.SumFuncVal = exports.SortFuncVal = exports.PickFuncVal = exports.JoinFuncVal = exports.AggFuncVal = void 0;
const err_1 = require("../err");
const siggate_1 = require("../siggate");
const IntegerVal_1 = require("./IntegerVal");
const ListVal_1 = require("./ListVal");
const StringVal_1 = require("./StringVal");
const FuncBaseVal_1 = require("./FuncBaseVal");
const arith_1 = require("./arith");
const numcmp_1 = require("./numcmp");
const keyorder_1 = require("../keyorder");
const members_1 = require("./members");
const PlusOpVal_1 = require("./PlusOpVal");
const operand_1 = require("./operand");
const RefVal_1 = require("./RefVal");
function bagChildren(data, ctx) {
    return (0, members_1.memberVals)(data, ctx);
}
class AggFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx, op) {
        super(spec, ctx);
        this.isAggFunc = true;
        this.staged = true;
        this.folds = true;
        this.op = op;
    }
    make(_ctx, spec) {
        return new this.constructor(spec);
    }
    funcname() {
        return this.op;
    }
    prepare(_ctx, _args) {
        return null;
    }
    unify(peer, ctx) {
        if (!this.foldReady(ctx, 1)) {
            return this.residuate(peer, ctx);
        }
        return super.unify(peer, ctx);
    }
    resolve(ctx, args) {
        const children = bagChildren(args?.[0], ctx);
        if (undefined === children) {
            return this.place((0, err_1.makeNilErr)(ctx, 'aggregate_data', this, undefined, this.op));
        }
        if ('sum' === this.op) {
            let total = new IntegerVal_1.IntegerVal({ peg: 0 });
            for (const child of children) {
                total = (0, arith_1.arith)(ctx, 'add', this, total, child, this.op);
                // A refusal inside the fold IS the answer: adding on past a
                // non-numeric child or an overflow would report the wrong
                // reason, or none.
                if (true === total.isNil) {
                    return this.place(total);
                }
            }
            return this.place(total);
        }
        if (0 === children.length) {
            return this.place((0, err_1.makeNilErr)(ctx, 'aggregate_empty', this, undefined, this.op));
        }
        const want = 'least' === this.op ? -1 : 1;
        let best = undefined;
        const vals = [];
        for (const child of children) {
            const c = (0, operand_1.operandOf)(child);
            vals.push(c);
            // Numbers, or the values of one scalar type, which orders its own.
            const typed = true === c?.isTyped;
            if (!(c?.isVal && c.isScalar && (typed || ('string' !== typeof c.peg &&
                'boolean' !== typeof c.peg && !c.isNull)) &&
                (undefined === best || (typed ? best.kind === c.kind : true !== best.isTyped)))) {
                return this.place((0, err_1.makeNilErr)(ctx, 'invalid-arg', this, undefined, this.op));
            }
            // The EXACT comparator (numcmp), never binary64: a bigdecimal and
            // an integer in one bag must order by their values and not by
            // whatever their float images happen to be.
            if (undefined === best ||
                want === (typed ? c.kind.order(c.peg, best.peg) : (0, numcmp_1.cmpNumeric)(c, best))) {
                best = c;
            }
        }
        // Under a partial order the least is placed below every other value.
        const ordered = true === best.isTyped ? best.kind.ordered : undefined;
        if (undefined !== ordered && vals.some((c) => !ordered(best.peg, c.peg))) {
            return this.place((0, err_1.makeNilErr)(ctx, 'invalid-arg', this, undefined, this.op));
        }
        // The winner is returned as itself, so it keeps its own kind: the
        // least of a bag of bigdecimals is a bigdecimal.
        return this.place(best.clone(ctx));
    }
}
exports.AggFuncVal = AggFuncVal;
class PickFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isPickFunc = true;
        // The bag must settle before it is projected, exactly as it must
        // before it is folded.
        this.staged = true;
        this.folds = true;
    }
    make(_ctx, spec) {
        return new PickFuncVal(spec);
    }
    funcname() {
        return 'pick';
    }
    // The base drives neither argument: `unify` drives both by hand, as a
    // staged func must advance what it waits on every pass, so a key given
    // through a rider, a name or a path is read as its value.
    prepare(_ctx, _args) {
        return null;
    }
    unify(peer, ctx) {
        if (!this.foldReady(ctx, 2)) {
            return this.residuate(peer, ctx);
        }
        return super.unify(peer, ctx);
    }
    resolve(ctx, args) {
        const children = bagChildren(args?.[0], ctx);
        const key = (0, operand_1.operandOf)(args?.[1]);
        if (undefined === children) {
            return this.place((0, err_1.makeNilErr)(ctx, 'aggregate_data', this, undefined, 'pick'));
        }
        // The key is a STRING for a map child and the decimal spelling of an
        // index for a list child -- the same rule a reference segment
        // follows, so `pick(d, 0)` and `$.d.0.x` agree about what `0` names.
        const name = null == key?.peg || true === key.isTyped || true === key.isPath ? undefined :
            'string' === typeof key.peg ? key.peg :
                'number' === typeof key.peg && key.isInteger ? String(key.peg) :
                    undefined;
        // `""` names no key: it is `sort`'s spelling of the member itself.
        if (undefined === name || '' === name) {
            return this.place((0, siggate_1.namesKind)('pick', 1, key) ? (0, err_1.makeNilErr)(ctx, 'name_kind', this, key) :
                (0, err_1.makeNilErr)(ctx, 'invalid-arg', this, undefined, 'pick'));
        }
        const peg = [];
        for (const child of children) {
            const got = fieldOf(child, name);
            if (null == got) {
                return this.place((0, err_1.makeNilErr)(ctx, 'pick_key', this, undefined, 'pick', { key: name }));
            }
            peg.push(foldMember(ctx.descend(String(peg.length)), got));
        }
        return this.place(new ListVal_1.ListVal({ peg }, ctx));
    }
}
exports.PickFuncVal = PickFuncVal;
// A member a fold answers is a value read, as a reference's copy is: its
// own relative reads stay where it was read.
function foldMember(ctx, v) {
    const out = (0, RefVal_1.asData)(v.clone(ctx), true);
    out.reread = undefined;
    return out;
}
// `pick`'s rule, plus: the empty string is the member itself, which is
// how a keyless descending sort is spelled.
function projectorName(key) {
    // Only an absent projector is the member itself: a supplied `null`,
    // written or reached through a rider or a path, is none.
    if (undefined === key) {
        return ['', true];
    }
    key = (0, operand_1.operandOf)(key);
    if ('string' === typeof key.peg && true !== key.isTyped && true !== key.isPath) {
        return [key.peg, true];
    }
    if ('number' === typeof key.peg && key.isInteger) {
        return [String(key.peg), true];
    }
    return ['', false];
}
// A list member's index is the string's digits after one optional sign,
// as Go's strconv.Atoi reads them, never what Number() makes of it.
function fieldOf(child, name) {
    return true === child?.isMap ? child.peg[name] :
        true === child?.isList && /^[+-]?[0-9]+$/.test(name) ?
            child.peg[Number(name)] :
            undefined;
}
const SORT_DIRECTIONS = { asc: 1, desc: -1 };
function directionOf(v) {
    if (undefined === v) {
        return 1;
    }
    const dir = (0, operand_1.operandOf)(v);
    return 'string' === typeof dir.peg ? SORT_DIRECTIONS[dir.peg] : undefined;
}
// Text by code point, numbers by the exact comparator, the values of a
// scalar type by its own order, nothing else.
function sortDomain(u) {
    if (true !== u?.isVal || true !== u.isScalar || true === u.isNull || true === u.isPath) {
        return undefined;
    }
    if (true === u.isTyped) {
        return u.kind.name;
    }
    if ('string' === typeof u.peg) {
        return 'text';
    }
    return 'boolean' === typeof u.peg ? undefined : 'number';
}
class SortFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isSortFunc = true;
        // The bag must settle before it is ordered, exactly as it must
        // before it is projected.
        this.staged = true;
        this.folds = true;
    }
    make(_ctx, spec) {
        return new SortFuncVal(spec);
    }
    funcname() {
        return 'sort';
    }
    // The base drives no argument: `unify` drives all three by hand, as
    // `pick` drives its key.
    prepare(_ctx, _args) {
        return null;
    }
    unify(peer, ctx) {
        if (!this.foldReady(ctx, 3)) {
            return this.residuate(peer, ctx);
        }
        return super.unify(peer, ctx);
    }
    resolve(ctx, args) {
        const children = bagChildren(args?.[0], ctx);
        if (undefined === children) {
            return this.place((0, err_1.makeNilErr)(ctx, 'aggregate_data', this, undefined, 'sort'));
        }
        const [name, nameok] = projectorName(args?.[1]);
        if (!nameok) {
            const key = (0, operand_1.operandOf)(args[1]);
            return this.place((0, siggate_1.namesKind)('sort', 1, key) ? (0, err_1.makeNilErr)(ctx, 'name_kind', this, key) :
                (0, err_1.makeNilErr)(ctx, 'invalid-arg', this, undefined, 'sort'));
        }
        const dir = directionOf(args?.[2]);
        if (undefined === dir) {
            return this.place((0, err_1.makeNilErr)(ctx, 'sort_dir', this, undefined, 'sort', { dir: args[2].canon }));
        }
        const rows = [];
        let domain = undefined;
        for (const child of children) {
            const at = '' === name ? child : fieldOf(child, name);
            if (null == at) {
                return this.place((0, err_1.makeNilErr)(ctx, 'sort_key', this, undefined, 'sort', { key: name }));
            }
            const u = (0, operand_1.operandOf)(at);
            const found = sortDomain(u);
            if (undefined === found ||
                (undefined !== domain && found !== domain)) {
                return this.place((0, err_1.makeNilErr)(ctx, 'sort_domain', this, undefined, 'sort', { member: u.canon }));
            }
            domain = found;
            rows.push({ idx: rows.length, val: child, key: u });
        }
        // The source index breaks every tie, so the order is TOTAL and
        // neither port's sort algorithm can reorder equals.
        rows.sort((a, b) => {
            const c = 'text' === domain ?
                (0, keyorder_1.cmpCodePoint)(a.key.peg, b.key.peg) :
                'number' === domain ? (0, numcmp_1.cmpNumeric)(a.key, b.key) : a.key.kind.order(a.key.peg, b.key.peg);
            return 0 === c ? a.idx - b.idx : dir * c;
        });
        // Under a partial order each value must be placed against the next.
        const ordered = true === rows[0]?.key.isTyped ? rows[0].key.kind.ordered : undefined;
        const unplaced = undefined === ordered ? undefined :
            rows.find((r, i) => 0 < i && !ordered(rows[i - 1].key.peg, r.key.peg));
        if (undefined !== unplaced) {
            return this.place((0, err_1.makeNilErr)(ctx, 'sort_domain', this, undefined, 'sort', { member: unplaced.key.canon }));
        }
        const peg = rows.map((r, i) => foldMember(ctx.descend(String(i)), r.val));
        return this.place(new ListVal_1.ListVal({ peg }, ctx));
    }
}
exports.SortFuncVal = SortFuncVal;
function memberVerdict(v) {
    const u = (0, operand_1.operandOf)(v);
    if (undefined !== (0, PlusOpVal_1.plusText)(u)) {
        return 'text';
    }
    if (true === u?.isMap || true === u?.isList || true === u?.isNull) {
        return 'never';
    }
    return 'notyet';
}
function sepVerdict(v) {
    const u = (0, operand_1.operandOf)(v);
    if (u?.isVal && u.isScalar) {
        return 'string' === typeof u.peg ? 'text' : 'never';
    }
    if (true === u?.isMap || true === u?.isList || true === u?.isNull) {
        return 'never';
    }
    return 'notyet';
}
class JoinFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isJoinFunc = true;
        // The bag must settle before it is folded, exactly as it must before
        // it is summed or projected.
        this.staged = true;
        this.folds = true;
    }
    make(_ctx, spec) {
        return new JoinFuncVal(spec);
    }
    funcname() {
        return 'join';
    }
    // The base does not drive: `unify` drives by hand, because a staged
    // func must advance what it is waiting on every pass rather than only
    // on the pass it fires.
    prepare(_ctx, _args) {
        return null;
    }
    unify(peer, ctx) {
        if (!this.foldReady(ctx, 2)) {
            return this.residuate(peer, ctx);
        }
        return super.unify(peer, ctx);
    }
    deferResolve(ctx, args) {
        const children = bagChildren(args?.[0], ctx);
        if (undefined === children) {
            // Not a bag at all: let `resolve` say so rather than waiting for
            // a settling that has already happened.
            return false;
        }
        const sep = args?.[1];
        if (undefined !== sep && 'notyet' === sepVerdict(sep)) {
            return true;
        }
        return children.some((c) => 'notyet' === memberVerdict(c));
    }
    resolve(ctx, args) {
        const children = bagChildren(args?.[0], ctx);
        if (undefined === children) {
            return this.place((0, err_1.makeNilErr)(ctx, 'aggregate_data', this, undefined, 'join'));
        }
        let sep = '';
        if (1 < args.length) {
            const text = (0, operand_1.textOf)(args[1]);
            if (undefined === text) {
                return this.place((0, err_1.makeNilErr)(ctx, 'invalid-arg', this, undefined, 'join'));
            }
            sep = text;
        }
        const parts = [];
        for (const child of children) {
            const u = (0, operand_1.operandOf)(child);
            const text = (0, PlusOpVal_1.plusText)(u);
            if (undefined === text) {
                return this.place((0, err_1.makeNilErr)(ctx, 'join_member', this, undefined, 'join', { member: String(u?.canon) }));
            }
            parts.push(text);
        }
        return this.place(new StringVal_1.StringVal({ peg: parts.join(sep) }));
    }
}
exports.JoinFuncVal = JoinFuncVal;
class SumFuncVal extends AggFuncVal {
    constructor(spec, ctx) { super(spec, ctx, 'sum'); }
}
exports.SumFuncVal = SumFuncVal;
class LeastFuncVal extends AggFuncVal {
    constructor(spec, ctx) { super(spec, ctx, 'least'); }
}
exports.LeastFuncVal = LeastFuncVal;
class GreatestFuncVal extends AggFuncVal {
    constructor(spec, ctx) {
        super(spec, ctx, 'greatest');
    }
} /* node:coverage ignore next 11 */
exports.GreatestFuncVal = GreatestFuncVal;
//# sourceMappingURL=AggFuncVal.js.map