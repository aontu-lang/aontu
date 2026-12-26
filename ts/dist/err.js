"use strict";
/* Copyright (c) 2021-2025 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.AontuError = exports.framed = exports.lostToKind = void 0;
exports.getHint = getHint;
exports.makeNilErr = makeNilErr;
exports.overKind = overKind;
exports.descErr = descErr;
exports.failureText = failureText;
exports.setColor = setColor;
exports.colorActive = colorActive;
const aliasname_1 = require("./aliasname");
const node_path_1 = require("node:path");
const jsonic_1 = require("@tabnas/jsonic");
const NilVal_1 = require("./val/NilVal");
const hints_1 = require("./hints");
const aontumodel_1 = require("./aontumodel");
const MODEL_TEXT = new Map(Object.entries(aontumodel_1.AONTU_SOURCES));
const { errmsg, strinject } = jsonic_1.util;
let COLOR;
function setColor(on) {
    COLOR = on;
}
function colorActive() {
    if (null != COLOR) {
        return COLOR;
    }
    const no = globalThis.process?.env?.NO_COLOR;
    return null == no || '' === no;
}
function getHint(why, details) {
    if (hints_1.hints[why]) {
        let txt = hints_1.hints[why];
        return details ? strinject(txt, details) : txt;
    }
    return undefined;
}
function makeNilErr(ctx, why, av, bv, attempt, details) {
    if (ctx !== undefined && ctx._trialMode === true) {
        if (ctx.err.length === 0)
            ctx.err.push(NilVal_1.TRIAL_NIL);
        return NilVal_1.TRIAL_NIL;
    }
    const nilval = NilVal_1.NilVal.make(ctx, why, av, bv, attempt, details);
    return nilval;
}
// A call or a check refused over what is still a kind, which a copy may read as a value.
function overKind(ctx, nil) {
    // A call can answer with a refusal another field holds, which refuses no arm.
    if (NilVal_1.TRIAL_NIL === nil) {
        ctx.err.push(NilVal_1.TRIAL_OVER_KIND);
    }
    else {
        nil.overKind = true;
    }
    return nil;
}
const lostToKind = (errs) => errs.some((e) => NilVal_1.TRIAL_OVER_KIND === e || true === e.overKind);
exports.lostToKind = lostToKind;
const framed = (v) => v.framed ?? v.canon;
exports.framed = framed;
function descErr(err, errctx) {
    if (err?.isNil) {
        if ((null == err.msg || '' === err.msg) && null != err.parse) {
            err.msg = parseMessage(err, errctx);
        }
        else if (null == err.msg || '' === err.msg) {
            let v1 = err.primary;
            let v2 = err.secondary;
            let v1src = resolveSrc(v1, errctx);
            let v2src = resolveSrc(v2, errctx);
            // A list index is a number here, and only a key can be an alias.
            let path = ['$', ...err.path.map((p) => 'string' === typeof p ? (0, aliasname_1.aliasPathSegment)(p) : p)]
                .filter((p) => null != p && '' !== p);
            // '$' is neither null nor '', so the filter always leaves it.
            let valpath = path.join('.');
            let attempt = null != err.attempt ? err.attempt : (null == v2 ? 'resolve' : 'unify');
            const details = err.details;
            err.msg = [
                errmsg({
                    color: { active: colorActive() },
                    name: 'aontu',
                    code: err.why,
                    txts: {
                        msg: 'Cannot ' +
                            attempt +
                            ' value' + (null == v2 ? '' : 's') +
                            ' at path ' + valpath,
                        hint: getHint(err.why, err.details)
                    }
                }),
                '\n',
                (null != v1 && errmsg({
                    color: { active: colorActive(), line: '\x1b[34m' },
                    txts: {
                        msg: 'Cannot ' + attempt + ' value: ' + framed(v1) +
                            (null == v2 ? '' : ' with value: ' + framed(v2)), // + ' #' + err.id,
                        site: ''
                    },
                    smsg: (null == details?.key ? '' : 'key ' + details?.key + ' ') +
                        'value was: ' + framed(v1),
                    file: frameFile(v1.site),
                    src: v1src,
                    row: v1.site.row,
                    col: v1.site.col,
                })),
                (null != v2 && errmsg({
                    color: { active: colorActive(), line: '\x1b[34m' },
                    txts: {
                        msg: 'Cannot ' + attempt + ' value: ' + framed(v2) +
                            ' with value: ' + framed(v1), // + ' #' + err.id,
                        site: ''
                    },
                    smsg: (null == details?.key ? '' : 'key ' + details?.key + ' ') +
                        'value was: ' + framed(v2),
                    file: frameFile(v2.site),
                    src: v2src,
                    row: v2.site.row,
                    col: v2.site.col,
                })),
                // A NAME IS WHERE THE VALUE ENTERED THIS PATH, which is not
                // where it is written (ALIASES.0.md A-1).
                ...[v1, v2].map((v) => null != v?.site?.via && errmsg({
                    color: { active: colorActive(), line: '\x1b[34m' },
                    txts: {
                        msg: 'Value arrived through ' + v.site.via.name,
                        site: ''
                    },
                    smsg: 'used ' + v.site.via.name + ' here',
                    file: frameFile(v.site.via),
                    src: resolveSrc({ site: v.site.via }, errctx),
                    row: v.site.via.row,
                    col: v.site.via.col,
                })),
            ]
                .filter((n) => null != n && false !== n)
                .join('\n')
                .replace(/\n\n/g, '\n');
        }
        return err;
    }
    else {
        return err.map((n) => descErr(n, errctx));
    }
}
// A parse-stage refusal: the failure's own text in place of a value
// path, rendered by the renderer every other refusal uses.
function parseMessage(err, errctx) {
    const p = err.parse;
    const head = errmsg({
        color: { active: colorActive() },
        name: 'aontu',
        code: p.code,
        txts: { msg: p.msg, hint: getHint(err.why, err.details) },
    });
    const frame = 0 < p.row && errmsg({
        color: { active: colorActive(), line: '\x1b[34m' },
        txts: { msg: p.msg, site: '' },
        smsg: p.msg,
        file: resolveFile(p.url),
        src: p.src ?? resolveSrc({ site: { url: p.url } }, errctx),
        row: p.row,
        col: p.col,
    });
    return [head, '\n', frame]
        .filter((n) => false !== n)
        .join('\n')
        .replace(/\n\n/g, '\n') + p.tail;
}
// A value with no position is in no file a reader could go to.
function frameFile(site) {
    return site.row < 0 ? '<no-file>' : resolveFile(site.url);
}
function resolveFile(url) {
    const cwd = process.cwd();
    // The PLATFORM'S separator, not '/': a hardcoded slash never matched
    // a Windows cwd, so every Windows report named the absolute path
    // where the POSIX report (and the Go CLI, which prints the entry as
    // typed) named `clash.aontu` -- caught by the docs transcript for
    // reading a conflict error, which pins the relative spelling.
    let out = url?.replace(cwd + node_path_1.sep, '') ?? '<no-file>';
    out = out === cwd || '' === out ? '<no-file>' : out;
    return out;
}
function resolveSrc(v, errctx) {
    let src = undefined;
    const url = v?.site.url;
    // Cache reads on errctx for the lifetime of the error-formatting pass.
    // When many NilVals share the same source file (common during batch
    // descErr after unify), this avoids re-reading the same file N times.
    const cache = errctx ? (errctx._srcCache ??= new Map()) : null;
    if (undefined !== errctx?.texts?.[url]) {
        return errctx.texts[url];
    }
    const model = MODEL_TEXT.get(url);
    if (undefined !== model) {
        return model;
    }
    if (null != url) {
        if (cache && cache.has(url)) {
            src = cache.get(url);
        }
        else {
            try {
                // errfs first: the CLI gives the renderer a reader without
                // giving the resolver one (type.ts, `errfs`).
                const reader = errctx?.errfs ?? errctx?.fs;
                const fileExists = reader?.existsSync(url);
                if (fileExists) {
                    src = reader?.readFileSync(url, 'utf8') ?? undefined;
                }
            }
            catch (fe) {
                // ignore as more important to report original error
            }
            if (cache && null != src) {
                cache.set(url, src);
            }
        }
    }
    if (undefined == src || '' === src) {
        if (errctx?.src) {
            src = errctx.src;
        }
        else if (errctx) {
            src = 'SOURCE-NOT-FOUND:' + (null != url ? (' ' + url) : '') +
                (null == (errctx?.errfs ?? errctx?.fs) ? ' (NO-FS)' : '');
        }
    }
    return src;
}
// Why a document was refused, in one line: the first error's code and
// message, with the place of one that stopped the parse, or '' for none.
// Go's failureText.
function failureText(ctx, path) {
    if (0 === ctx.err.length) {
        return '';
    }
    const at = ctx.err[0].parse;
    const place = null == at || 0 >= at.row ? '' :
        ' at ' + (null == at.url || path === at.url ? '' : at.url + ':') + at.row + ':' + at.col;
    return ctx.errmsg().split('\n')[0].replace(/\x1b\[[0-9;]*m/g, '')
        .replace(/^\[aontu\/([^\]]*)\]/, '$1') + place;
}
class AontuError extends Error {
    constructor(msg, errs) {
        super(msg);
        this.aontu = true;
        this.name = this.constructor.name;
        this.errs = () => errs ?? [];
        this.stack = this.stack?.split('\n')
            .filter(line => !line.match(/aontu\/(src|dist)\//))
            .join('\n');
    }
} /* node:coverage ignore next 14 */
exports.AontuError = AontuError;
//# sourceMappingURL=err.js.map