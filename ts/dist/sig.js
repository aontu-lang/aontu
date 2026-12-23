"use strict";
/* Copyright (c) 2021-2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.funcSig = void 0;
exports.parseSigLine = parseSigLine;
exports.parseSigText = parseSigText;
exports.renderSig = renderSig;
exports.renderSigArg = renderSigArg;
const parser_1 = require("@tabnas/parser");
const sigdecl_1 = require("./sigdecl");
const ARG_MODES = {
    capture: true, template: true, trial: true, projector: true, text: true,
};
function sigGrammar(tn) {
    tn.options({
        fixed: {
            token: {
                '#OP': '(',
                '#CP': ')',
                '#QM': '?',
                '#PI': '|',
                '#DD': '...',
            },
        },
        rule: { start: 'sig' },
    });
    // Parse-level validation errors, collected by the actions: the
    // engine's own errors cover token shape, these cover word choice (a
    // mode that is not a mode). Read after parse by parseSigLine.
    const errs = [];
    tn.sigErrs = errs;
    const mode = (word) => {
        if (true !== ARG_MODES[word]) {
            errs.push('mode:' + word);
            return 'value';
        }
        return word;
    };
    tn.grammar({
        ref: {
            '@sig-bo': (r) => {
                r.node = { name: '', args: [], out: '' };
                r.u.words = [];
            },
            '@signame': (r) => {
                r.node.name = String(r.o0.val);
            },
            '@sigargs': (r) => {
                r.node.args = r.child.node;
            },
            '@sigout': (r) => {
                r.node.out = r.u.words.join('|');
            },
            '@args-bo': (r) => {
                r.node = [];
            },
            '@arg-bo': (r) => {
                r.u.sig = { name: '', mode: 'value', type: '' };
            },
            '@arg-rest': (r) => {
                r.u.sig.rest = true;
                r.u.sig.name = String(r.o1.val);
            },
            '@arg-modename': (r) => {
                r.u.sig.mode = mode(String(r.o0.val));
                r.u.sig.name = String(r.o1.val);
            },
            '@arg-name': (r) => {
                r.u.sig.name = String(r.o0.val);
            },
            '@arg-opt': (r) => {
                r.u.sig.opt = true;
            },
            '@arg-done': (r) => {
                const sig = r.u.sig;
                const at = r.child.node;
                if (Array.isArray(at)) {
                    sig.group = at;
                    sig.type = '';
                }
                else {
                    sig.type = String(at);
                }
                r.node.push(sig);
            },
            '@argtype-bo': (r) => {
                r.u.words = [];
            },
            '@argtype-bc': (r) => {
                r.node = 0 < r.u.words.length ?
                    r.u.words.join('|') : r.child.node;
            },
            '@type-word': (r) => {
                r.parent.u.words.push(String(r.o0.val));
            },
            '@group-bo': (r) => {
                r.node = [];
            },
            '@gm-two': (r) => {
                r.u.gm = { mode: mode(String(r.o0.val)), type: String(r.o1.val) };
            },
            '@gm-one': (r) => {
                r.u.gm = { mode: 'value', type: String(r.o0.val) };
            },
            '@gm-done': (r) => {
                r.node.push(r.u.gm);
            },
        },
        rule: {
            sig: {
                open: [
                    { s: '#TX #OP', a: '@signame', p: 'args' },
                ],
                close: [
                    { s: '#CL', p: 'type', a: '@sigargs' },
                    { s: '#ZZ', a: '@sigout' },
                ],
            },
            args: {
                open: [
                    { s: '#CP', b: 1 },
                    { p: 'arg' },
                ],
                close: [
                    { s: '#CP' },
                ],
            },
            arg: {
                open: [
                    { s: '#DD #TX', a: '@arg-rest' },
                    { s: '#TX #TX', a: '@arg-modename' },
                    { s: '#TX', a: '@arg-name' },
                ],
                close: [
                    { s: '#QM #CL', a: '@arg-opt', p: 'argtype' },
                    { s: '#CL', p: 'argtype' },
                    { s: '#CA', a: '@arg-done', r: 'arg' },
                    { s: '#CP', a: '@arg-done', b: 1 },
                ],
            },
            argtype: {
                open: [
                    { s: '#OP', p: 'group' },
                    { p: 'type' },
                ],
                close: [
                    {},
                ],
            },
            type: {
                open: [
                    { s: '#TX', a: '@type-word' },
                ],
                close: [
                    { s: '#PI', r: 'type' },
                    {},
                ],
            },
            group: {
                open: [
                    { p: 'gmember' },
                ],
                close: [
                    { s: '#CP' },
                ],
            },
            gmember: {
                open: [
                    { s: '#TX #TX', a: '@gm-two' },
                    { s: '#TX', a: '@gm-one' },
                ],
                close: [
                    { s: '#CA', a: '@gm-done', r: 'gmember' },
                    { s: '#CP', a: '@gm-done', b: 1 },
                ],
            },
        },
    });
}
let sigParser = undefined;
function makeSigParser() {
    if (undefined === sigParser) {
        sigParser = new parser_1.Tabnas({ plugins: [sigGrammar] });
    }
    return sigParser;
}
// Parse ONE declaration line. A malformed line is an Error: the
// declaration is repository content, read at build and test time, so
// failing loudly is the right shape (the round-trip suite holds the
// gate).
function parseSigLine(line) {
    const tn = makeSigParser();
    tn.sigErrs.length = 0;
    const out = tn.parse(line);
    if (0 < tn.sigErrs.length) {
        throw new Error('signature: bad declaration ' +
            tn.sigErrs.join(',') + ': ' + line);
    }
    if (null == out || '' === out.name || '' === out.out) {
        throw new Error('signature: incomplete declaration: ' + line);
    }
    return out;
}
// Render one argument of a signature -- the piece the LSP's
// signatureHelp parameters share with the whole-line renderer.
function renderSigArg(a) {
    const type = undefined === a.group ? a.type :
        '(' + a.group.map((g) => ('value' === g.mode ? '' : g.mode + ' ') + g.type).join(', ') + ')';
    return (true === a.rest ? '...' : '') +
        ('value' === a.mode || true === a.rest ? '' : a.mode + ' ') +
        a.name +
        (true === a.opt ? '?' : '') +
        ': ' + type;
}
// Render the canonical line for a parsed signature -- the round-trip
// twin of parseSigLine, and the one renderer every consumer (hints,
// docs, LSP) uses.
function renderSig(sig) {
    return sig.name + '(' +
        sig.args.map(renderSigArg).join(', ') + ') : ' + sig.out;
}
// Parse the whole declaration text: comment (#) and blank lines are
// the loader's to skip, one FuncSig per remaining line, name-keyed.
// A duplicate name is an error for the same reason a bad line is.
function parseSigText(text) {
    const reg = Object.create(null);
    for (const rawline of text.split('\n')) {
        const line = rawline.trim();
        if ('' === line || line.startsWith('#')) {
            continue;
        }
        const sig = parseSigLine(line);
        if (undefined !== reg[sig.name]) {
            throw new Error('signature: duplicate declaration: ' + sig.name);
        }
        reg[sig.name] = sig;
    }
    return reg;
}
const funcSig = parseSigText(sigdecl_1.SIGDECL); /* node:coverage ignore next 9 */
exports.funcSig = funcSig;
//# sourceMappingURL=sig.js.map