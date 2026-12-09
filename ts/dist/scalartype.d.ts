type ScalarType = {
    name: string;
    grammar: string;
    canon: (text: string) => string;
    order: (a: string, b: string) => number;
};
declare const SCALAR_TYPES: ScalarType[];
declare function scalarType(marker: any): ScalarType | undefined;
declare function readScalar(t: ScalarType, text: string): [string, undefined] | [undefined, string];
export type { ScalarType };
export { SCALAR_TYPES, readScalar, scalarType, };
