"use strict";
/* Copyright (c) 2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.hcanon = hcanon;
exports.canonHash = canonHash;
const node_crypto_1 = require("node:crypto");
const keyorder_1 = require("./keyorder");
const rider_1 = require("./rider");
const PathVal_1 = require("./val/PathVal");
const CloseFuncVal_1 = require("./val/CloseFuncVal");
const PrefVal_1 = require("./val/PrefVal");
function render(v, inh) {
    if (true !== v?.isVal) {
        return String(v);
    }
    const mtype = true === v.mark?.type;
    const mhide = true === v.mark?.hide;
    const inner = {
        type: inh.type || mtype,
        hide: inh.hide || mhide,
        identity: inh.identity,
    };
    let s;
    if (true === v.isMap) {
        const keys = Object.keys(v.peg)
            .filter((k) => !v.aliasKeys.includes(k))
            .sort(keyorder_1.cmpCodePoint);
        s = '{' + spreadText(v, 0 < keys.length, inner) +
            keys.map((k) => JSON.stringify(k) +
                (v.optionalKeys.includes(k) ? '?' : '') +
                ':' +
                render(v.peg[k], inner)).join(',') +
            '}';
        if (true === v.closed) {
            s = 'close(' + s + ')';
        }
        s = (0, PathVal_1.relateText)(v) + s;
    }
    else if (true === v.isList) {
        const keys = Object.keys(v.peg);
        s = '[' + spreadText(v, 0 < keys.length, inner) +
            keys.map((k) => render(v.peg[k], inner)).join(',') +
            ']';
        if (true === v.closed) {
            s = 'close(' + s + ')';
        }
        s = (0, PathVal_1.relateText)(v) + s;
    }
    else if (true === v.isPref) {
        s = (0, PrefVal_1.prefText)(v, (peg) => render(peg, inner));
    }
    else if (true === v.isConjunct || true === v.isDisjunct) {
        s = junctionText(v, true === v.isConjunct ? '&' : '|', inner);
    }
    else if (true === v.isRef && undefined !== v.expansion) {
        s = render(v.expansion, inner);
    }
    else if (true === v.isRecurse) {
        s = v.spelled(v.calls);
    }
    // A template sealed as it arrives: the seal is written where a map or a list may arrive (ruling 119).
    else if (true === v.arrives) {
        s = render(v.peg[0], inner);
        s = (0, CloseFuncVal_1.mayBag)(v.peg[0]) ? 'close(' + s + ')' : s;
    }
    // A relation's member template has no text of its own, since its
    // container writes the `relate()`. Identity compares values apart from
    // their containers, so there the template is its call.
    else if (true === v.isPendingLink && inh.identity) {
        s = v.call;
    }
    else {
        s = v.canon;
    }
    if (mtype && !inh.type) {
        s = 'type(' + s + ')';
    }
    if (mhide && !inh.hide) {
        s = 'hide(' + s + ')';
    }
    // The riders go outermost, as canonRiders renders them: the wrappers
    // are reparseable calls, so the order only has to be fixed.
    return (0, rider_1.riderText)(s, v);
}
// A bag's template, where it has one with a text of its own.
function spreadText(v, members, inner) {
    const s = v.spread.cj ? render(v.spread.cj, inner) : '';
    return '' === s ? '' : '&:' + s + (members ? ',' : '');
}
function junctionText(v, sym, inner) {
    const parts = v.peg.map((m) => [m.cjo,
        true === m?.isJunction && 1 < m.peg.length
            ? '(' + render(m, inner) + ')'
            : render(m, inner)]).filter((p) => '' !== p[1]);
    // As canon writes a meet: terms of one rank in code-point order.
    if ('&' === sym) {
        parts.sort((a, b) => a[0] - b[0] || (0, keyorder_1.cmpCodePoint)(a[1], b[1]));
    }
    return parts.map((p) => p[1]).join(sym);
}
// The hash form of an EVALUATED Val (unify first; parse-level canon
// parenthesisation differs between the ports and is excluded by
// construction — AGENTS.md).
function hcanon(v, identity = false) {
    return render(v, { type: false, hide: false, identity });
}
function canonHash(v) {
    return 'aon1-' +
        (0, node_crypto_1.createHash)('sha256').update(hcanon(v), 'utf8').digest('base64url');
}
//# sourceMappingURL=hcanon.js.map