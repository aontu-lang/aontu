type Reading = [string, undefined] | [undefined, string];
type ScalarType = {
    name: string;
    grammar: string;
    canon: (text: string, grammar: string) => Reading;
    order: (a: string, b: string) => number;
    ordered?: (a: string, b: string) => boolean;
    encodings?: string[];
    size?: (text: string) => number;
};
declare const SCALAR_TYPES: ScalarType[];
declare function article(name: string): string;
declare function scalarType(marker: any): ScalarType | undefined;
declare function readScalar(t: ScalarType, text: string, grammar?: string): Reading;
export type { ScalarType };
export { SCALAR_TYPES, article, readScalar, scalarType, };
