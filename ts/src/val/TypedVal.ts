/* Copyright (c) 2026 Richard Rodger, MIT License */


import { ScalarVal } from './ScalarVal'


// A value of a scalar type of ts/src/scalartype.ts: its kind is the
// type, and its peg the value's canonical text.
class TypedVal extends ScalarVal {
  isTyped = true

  // The call is the literal, so canon writes it back.
  get canon(): string {
    return this.kind.name + '(' + JSON.stringify(this.peg) + ')'
  }

} /* node:coverage ignore next 5 */


export {
  TypedVal,
}
