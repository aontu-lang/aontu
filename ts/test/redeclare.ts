/* Copyright (c) 2026 Richard Rodger, MIT License */


import { funcSig, parseSigLine } from '../dist/sig'


// Runs `body` with one builtin declared by another line.
function redeclare<T>(line: string, body: () => T): T {
  const sig = parseSigLine(line)
  const was = funcSig[sig.name]
  try {
    funcSig[sig.name] = sig
    return body()
  }
  finally {
    funcSig[sig.name] = was
  }
}


export {
  redeclare,
}
