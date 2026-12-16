"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.TypedFuncVal = exports.TYPED_FUNCS = void 0;
const err_1 = require("../err");
const scalartype_1 = require("../scalartype");
const FuncBaseVal_1 = require("./FuncBaseVal");
const operand_1 = require("./operand");
const ScalarKindVal_1 = require("./ScalarKindVal");
const TypedVal_1 = require("./TypedVal");
// The call of a scalar type: with no argument the kind, and with text
// the value the type's grammar reads in it, or the grammar a second
// argument names.
class TypedFuncVal extends FuncBaseVal_1.FuncBaseVal {
    constructor(stype, spec, ctx) {
        super(spec, ctx);
        this.isTypedFunc = true;
        this.stype = stype;
    }
    funcname() {
        return this.stype.name;
    }
    resolve(ctx, args) {
        if (0 === args.length) {
            return this.place(new ScalarKindVal_1.ScalarKindVal({ peg: this.stype }, ctx));
        }
        const arg = (0, operand_1.operandOf)(args[0]);
        const name = (0, operand_1.operandOf)(args[1]);
        if (true === arg.isNil || true === name?.isNil) {
            return true === arg.isNil ? arg : name;
        }
        if (undefined !== name && true !== name.isString) {
            return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this);
        }
        if (undefined !== name && !this.stype.encodings.includes(name.peg)) {
            return (0, err_1.makeNilErr)(ctx, 'encode_name', this);
        }
        if (true === arg.isTyped && this.stype === arg.kind) {
            return arg;
        }
        if (true !== arg.isString) {
            return (0, err_1.makeNilErr)(ctx, 'invalid-arg', this);
        }
        const [text, why] = (0, scalartype_1.readScalar)(this.stype, arg.peg, name?.peg);
        return this.place(undefined === text ?
            (0, err_1.makeNilErr)(ctx, 'scalar_text', this, arg, undefined, { a: (0, scalartype_1.article)(this.stype.name), type: this.stype.name, reason: why }) :
            new TypedVal_1.TypedVal({ peg: text, kind: this.stype }, ctx));
    }
} /* node:coverage ignore next 3 */
exports.TypedFuncVal = TypedFuncVal;
function typedFuncClass(stype) {
    class Typed extends TypedFuncVal {
        constructor(spec, ctx) {
            super(stype, spec, ctx);
        }
        make(_ctx, spec) {
            return new Typed(spec);
        }
    }
    return Typed;
}
const TYPED_FUNCS = {};
exports.TYPED_FUNCS = TYPED_FUNCS;
for (const stype of scalartype_1.SCALAR_TYPES) {
    TYPED_FUNCS[stype.name] = typedFuncClass(stype);
} /* node:coverage ignore next 6 */
//# sourceMappingURL=TypedFuncVal.js.map