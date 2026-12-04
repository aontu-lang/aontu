"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.NomFuncVal = exports.NOM_STYLES = void 0;
const err_1 = require("../err");
const casing_1 = require("../casing");
const MapVal_1 = require("./MapVal");
const StringVal_1 = require("./StringVal");
const FuncBaseVal_1 = require("./FuncBaseVal");
const operand_1 = require("./operand");
const NOM_STYLES = [
    'camel', // userId
    'dot',
    'kebab',
    'pascal', // UserId
    'path',
    'snake',
    'text',
    'title',
    'upper', // USER_ID
];
exports.NOM_STYLES = NOM_STYLES;
// An acronym set: a list of concrete strings, or undefined when the
// value is not one.
function acronymsOf(v) {
    const l = (0, operand_1.operandOf)(v);
    if (true !== l?.isList) {
        return undefined;
    }
    const out = [];
    for (const el of l.peg) {
        const t = (0, operand_1.textOf)(el);
        if (undefined === t || '' === t) {
            return undefined;
        }
        out.push(t);
    }
    return out;
}
class NomFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(spec, ctx) {
        super(spec, ctx);
        this.isNamerFunc = true;
    }
    make(_ctx, spec) {
        return new NomFuncVal(spec);
    }
    funcname() {
        return 'nom';
    }
    resolve(ctx, args) {
        // Arity is checked at parse (funcArity); see the translate twin.
        const name = (0, operand_1.textOf)(args[0]);
        if (undefined === name || '' === name) {
            return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this, args[0], 'name');
        }
        let style;
        let acronyms = [];
        if (2 <= args.length) {
            const second = (0, operand_1.operandOf)(args[1]);
            if (true === second?.isList) {
                if (3 === args.length) {
                    return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this, args[2], 'arity');
                }
                const acr = acronymsOf(second);
                if (undefined === acr) {
                    return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this, args[1], 'acronyms');
                }
                acronyms = acr;
            }
            else {
                style = (0, operand_1.textOf)(second);
                if (undefined === style) {
                    return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this, args[1], 'style');
                }
                if (3 === args.length) {
                    const acr = acronymsOf(args[2]);
                    if (undefined === acr) {
                        return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this, args[2], 'acronyms');
                    }
                    acronyms = acr;
                }
            }
        }
        // One style: the string.
        if (undefined !== style) {
            const out = (0, casing_1.styleName)(name, style, acronyms);
            if (undefined === out) {
                return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this, args[1], 'style');
            }
            return this.place(new StringVal_1.StringVal({ peg: out }, ctx));
        }
        const peg = {};
        for (const s of NOM_STYLES) {
            const out = (0, casing_1.styleName)(name, s, acronyms);
            if (undefined === out) {
                return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this, args[0], 'name');
            }
            peg[s] = new StringVal_1.StringVal({ peg: out }, ctx);
        }
        const map = new MapVal_1.MapVal({ peg }, ctx);
        map.closed = true;
        return this.place(map);
    }
} /* node:coverage ignore next 6 */
exports.NomFuncVal = NomFuncVal;
//# sourceMappingURL=NomFuncVal.js.map