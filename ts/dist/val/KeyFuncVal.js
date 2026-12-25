"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.KeyFuncVal = void 0;
const StringVal_1 = require("../val/StringVal");
const ScalarKindVal_1 = require("../val/ScalarKindVal");
const FuncBaseVal_1 = require("./FuncBaseVal");
const err_1 = require("../err");
class KeyFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isKeyFunc = true;
        this.staged = true;
    }
    make(_ctx, spec) {
        return new KeyFuncVal(spec);
    }
    funcname() {
        return 'key';
    }
    // A list's position is read once no element before it could be absent.
    due(ctx) {
        if (!super.due(ctx) || 0 === ctx._undecided.size) {
            return super.due(ctx);
        }
        const place = this.reads(ctx);
        return undefined === place || !ctx.movesAt(place.here, place.at);
    }
    // The path the level is read in and its place there: a bad level has none.
    reads(ctx) {
        const arg = this.peg?.[0];
        // A level far outside the path simply misses, whatever its kind, so Number() here needs no bound of its own.
        const move = null == arg ? 1 : arg.isInteger || arg.isBigInteger ? Number(arg.peg) : undefined;
        if (undefined === move) {
            return undefined;
        }
        const here = this.path.every((seg) => 'string' === typeof seg) ? this.path : ctx.path;
        return { here, at: here.length - (1 + move) };
    }
    // That place, and whether it waits, or the refusal of a bad level.
    level(ctx) {
        const place = this.reads(ctx);
        if (undefined === place) {
            return (0, err_1.makeNilErr)(ctx, 'key_level', this);
        }
        const { here, at } = place;
        // A key that climbs out of a declaration's body waits for the use that places it.
        return { here, at, waits: at <= 0 && true === ctx.root?.aliasKeys?.includes(here[0]) };
    }
    resolve(ctx, _args) {
        const level = this.level(ctx);
        if (true === level.isVal) {
            return level;
        }
        const { here, at, waits } = level;
        const out = waits ? new ScalarKindVal_1.ScalarKindVal({ peg: String, emptyOk: true }) :
            new StringVal_1.StringVal({ peg: here[at] ?? '' });
        out.reread = [this];
        out.unplaced = waits;
        return out;
    }
    gen(_ctx) {
        return undefined;
    }
} /* node:coverage ignore next 6 */
exports.KeyFuncVal = KeyFuncVal;
//# sourceMappingURL=KeyFuncVal.js.map