"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.ANNOTATION_NAME = void 0;
exports.annotationRefusal = annotationRefusal;
exports.engineVersion = engineVersion;
exports.noteAnnotation = noteAnnotation;
exports.readingAnnotations = readingAnnotations;
exports.versionRefusal = versionRefusal;
// THE LANGUAGE A FILE IS WRITTEN IN: its `%aontu = { version: "x.y" }`
// declaration, read as written (rulings 37 and 118 to 121).
const aontu_1 = require("./aontu");
const numcmp_1 = require("./val/numcmp");
const ANNOTATION_NAME = '%aontu';
exports.ANNOTATION_NAME = ANNOTATION_NAME;
const MINOR_RE = /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$/;
const RELEASE_RE = /^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$/;
const QUOTED_RE = /^["'`]/;
const FORM_NOT_MAP = '%aontu must be a map written here, { version: "x.y" }';
const FORM_NO_VERSION = '%aontu names no version: write { version: "x.y" }';
const FORM_NOT_STRING = 'the version must be written as a string, "x.y"';
const FORM_NOT_MINOR = 'the version must be a major and a minor release, "x.y"';
let NOTES;
// The engine's language: its release's major and minor.
function engineVersion() {
    return aontu_1.VERSION.split('.').slice(0, 2).join('.');
}
// What the version string says, or undefined for one this engine reads.
function versionRefusal(text) {
    const m = MINOR_RE.exec(text);
    if (null == m) {
        const r = RELEASE_RE.exec(text);
        return {
            code: 'version_form',
            msg: null == r ? FORM_NOT_MINOR :
                'the version names a full release: write its minor release, "' +
                    r[1] + '.' + r[2] + '"',
        };
    }
    const engine = engineVersion();
    const [major, minor] = engine.split('.');
    const c = (0, numcmp_1.cmpDigits)(m[1], major);
    return 0 < c || (0 === c && 0 < (0, numcmp_1.cmpDigits)(m[2], minor)) ? {
        code: 'version_newer',
        msg: 'this file is written in language version ' + text +
            ', newer than this engine\'s ' + engine,
    } : undefined;
}
// What is wrong in a `%aontu` declaration, at the value, or at its name
// where no one place in this file wrote the value.
function annotationRefusal(val, name, here) {
    if (true !== val?.isMap || !here(val)) {
        return { code: 'version_form', msg: FORM_NOT_MAP, at: name };
    }
    const ver = val.peg.version;
    if (undefined === ver) {
        return { code: 'version_form', msg: FORM_NO_VERSION, at: name };
    }
    if (true !== ver.isString || !here(ver) || !QUOTED_RE.test(ver.site.src)) {
        return {
            code: 'version_form', msg: FORM_NOT_STRING, at: here(ver) ? ver.site : name,
        };
    }
    const refusal = versionRefusal(ver.peg);
    return undefined === refusal ? undefined : { ...refusal, at: ver.site };
}
// Each version string `parse` reads, for `aontu upgrade` to restate.
function readingAnnotations(notes, parse) {
    NOTES = notes;
    try {
        return parse();
    }
    finally {
        NOTES = undefined;
    }
}
function noteAnnotation(ver) {
    NOTES?.push({ row: ver.site.row, col: ver.site.col, src: ver.site.src, version: ver.peg });
} /* node:coverage ignore next 12 */
//# sourceMappingURL=langversion.js.map