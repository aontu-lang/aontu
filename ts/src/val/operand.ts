/* Copyright (c) 2025 Richard Rodger, MIT License */


// A call reads a preference as its value, and arms that all hold one value as that value (rulings 99 and 113).
function operandOf(v: any): any {
  while (v?.isPref) {
    v = v.peg
  }
  if (true === v?.isDisjunct) {
    const arms: any[] = v.peg.filter((m: any) => true !== m.parentType).map(operandOf)
    if (0 < arms.length && arms.every((m) => arms[0].same(m))) {
      return arms[0]
    }
  }
  return v
} /* node:coverage ignore next 5 */


export {
  operandOf,
}
