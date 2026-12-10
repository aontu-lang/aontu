type Reading = [string, undefined] | [undefined, string];
type ScalarType = {
    name: string;
    grammar: string;
    canon: (text: string) => Reading;
    order: (a: string, b: string) => number;
    ordered?: (a: string, b: string) => boolean;
};
declare const SCALAR_TYPES: ScalarType[];
declare function article(name: string): string;
declare function scalarType(marker: any): ScalarType | undefined;
declare function readScalar(t: ScalarType, text: string): Reading;
export type { ScalarType };
export { SCALAR_TYPES, article, readScalar, scalarType, };
