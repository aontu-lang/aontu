"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.IndexFuncVal = void 0;
const IntegerVal_1 = require("../val/IntegerVal");
const ScalarKindVal_1 = require("../val/ScalarKindVal");
const RecurseVal_1 = require("../val/RecurseVal");
const KeyFuncVal_1 = require("./KeyFuncVal");
const err_1 = require("../err");
const POSITION = /^(0|[1-9][0-9]*)$/;
class IndexFuncVal extends KeyFuncVal_1.KeyFuncVal {
    make(_ctx, spec) {
        return new IndexFuncVal(spec);
    }
    funcname() {
        return 'index';
    }
    resolve(ctx, _args) {
        const level = this.level(ctx);
        if (true === level.isVal) {
            return level;
        }
        const { here, at, waits } = level;
        let out;
        if (waits) {
            out = new ScalarKindVal_1.ScalarKindVal({ peg: ScalarKindVal_1.Integer });
        }
        else if (POSITION.test(here[at] ?? '') &&
            !keyedBy((0, RecurseVal_1.walkTarget)(ctx.root, here.slice(0, at)))) {
            out = new IntegerVal_1.IntegerVal({ peg: Number(here[at]) });
        }
        else {
            return (0, err_1.makeNilErr)(ctx, 'index_not_position', this);
        }
        ;
        out.reread = [this];
        out.unplaced = waits;
        return out;
    }
}
exports.IndexFuncVal = IndexFuncVal;
// A key spelled as a numeral is a map's key where the tree holds a map there.
function keyedBy(v) {
    return true === (0, RecurseVal_1.unmarked)(v)?.isMap;
}
//# sourceMappingURL=IndexFuncVal.js.map