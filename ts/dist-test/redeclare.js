"use strict";
/* Copyright (c) 2026 Richard Rodger, MIT License */
Object.defineProperty(exports, "__esModule", { value: true });
exports.redeclare = redeclare;
const sig_1 = require("../dist/sig");
// Runs `body` with one builtin declared by another line.
function redeclare(line, body) {
    const sig = (0, sig_1.parseSigLine)(line);
    const was = sig_1.funcSig[sig.name];
    try {
        sig_1.funcSig[sig.name] = sig;
        return body();
    }
    finally {
        sig_1.funcSig[sig.name] = was;
    }
}
//# sourceMappingURL=redeclare.js.map