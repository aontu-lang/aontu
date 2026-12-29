"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
const node_test_1 = require("node:test");
const Assert = __importStar(require("node:assert"));
const Path = __importStar(require("node:path"));
const conformance = require(Path.join(__dirname, '..', 'scripts', 'conformance.cjs'));
const ruleTags = require(Path.join(__dirname, '..', 'scripts', 'rule-tags.cjs'));
const ruleTagCases = require(Path.join(__dirname, '..', '..', 'test', 'rule-tags', 'cases.json'));
(0, node_test_1.describe)('conformance', () => {
    (0, node_test_1.test)('every theorem says what its row says', () => {
        const { wrong, count } = conformance.checkRows();
        Assert.deepStrictEqual(wrong, []);
        Assert.ok(0 < count);
    });
    (0, node_test_1.test)('every tag names a rule, and no rule loses its last tag', (t) => {
        const { wrong, tagged, rules, without } = ruleTags.checkTags();
        t.diagnostic(`${tagged} of ${rules} rules tagged; untagged: ${without.join(' ')}`);
        Assert.deepStrictEqual(wrong, []);
    });
    (0, node_test_1.test)('the gate of the tags finds what both ports have to find', () => {
        for (const { what, wrong, tagged, ...input } of ruleTagCases) {
            const found = ruleTags.checkTags(input);
            Assert.deepStrictEqual(found.wrong, wrong, what);
            Assert.strictEqual(found.tagged, tagged, what);
        }
    });
    (0, node_test_1.test)('a row that changes changes its theorem', () => {
        const row = conformance.loadRows('def-choice.tsv').get('d3');
        const says = (change) => conformance.statement({ ...row, ...change }).says;
        const now = says({});
        for (const change of [
            { src: 'v: (1) | (3)' },
            { src: 'v: (1) | *2' },
            { src: 'v?: (1) | (2)' },
            { data: 'v: 1.0' },
            { expect: '{"verdict":"invalid"}' },
            { expect: '{"verdict":"valid","opts":{"partial":true}}' },
        ]) {
            Assert.notStrictEqual(says(change), now, JSON.stringify(change));
        }
    });
    (0, node_test_1.test)('what the translation does not know is refused', () => {
        const row = conformance.loadRows('def-choice.tsv').get('d3');
        for (const change of [
            { src: 'v: @"none.aontu"' },
            { src: 'v: }' },
            { data: 'v: integer' },
            { data: 'v?: 1' },
            { expect: '{"verdict":"valid","opts":{"exactNumbers":true}}' },
            { expect: '{"verdict":["valid","incomplete"]}' },
            { expect: '{"verdict":"valid","out":"v: 1"}' },
            { mode: 'canon' },
        ]) {
            Assert.throws(() => conformance.statement({ ...row, ...change }), conformance.Untranslated, JSON.stringify(change));
        }
    });
    (0, node_test_1.test)('a string keeps its white space where a statement is folded', () => {
        const { fold } = conformance;
        Assert.strictEqual(fold(' f\n  "a" \t b '), 'f "a" b');
        for (const held of ['a\u00a0b', 'a\u2003b', 'a  b', 'a\nb', '\\"a  b', '\\\\']) {
            Assert.strictEqual(fold(`f  "${held}"  "c  d"`), `f "${held}" "c  d"`);
        }
        const row = conformance.loadRows('def-choice.tsv').get('d3');
        const says = (src) => fold(conformance.statement({ ...row, src }).says);
        Assert.notStrictEqual(says('v: "a b"'), says('v: "a\u00a0b"'));
    });
    (0, node_test_1.test)('open() and close() of two statements are not one written meet', () => {
        const row = conformance.loadRows('def-choice.tsv').get('d3');
        const says = (src) => conformance.statement({ ...row, src }).says;
        for (const src of [
            'a: open()\na: close({x:1})',
            'a: close()\na: {x:1}\na: open()',
            'a: open() & {}\na: close({x:1})',
            '&: open()\n&: close({x:1})',
            '%n = open() & {}\n%n = close({x:1})\na: %n',
        ]) {
            Assert.throws(() => says(src), conformance.Untranslated, src);
        }
        for (const src of [
            'a: open() & close({x:1})',
            'a: open() & ({x:1} & close())',
            'a: {y:2}\na: open() & close({x:1})',
            'a: open() & close({x:1})\na: {y:2}',
            'a: open({x:1})\na: close({x:1})',
            'a: {x:1}\na: close()',
            '{x: open()} & {x: close({y:1})}',
            'a: b: open()\na: b: close({x:1})',
        ]) {
            Assert.match(says(src), /\.close/, src);
        }
    });
});
//# sourceMappingURL=conformance.test.js.map