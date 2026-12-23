export declare function walkVals(v: any, visit: (v: any) => boolean, seen: Set<any>): void;
export declare function settledTrials(v: any): any[];
export declare function collectNils(root: any, seen: Set<any>): any[];
export declare function parseNilIn(v: any): any;
export declare function elisionsIn(v: any, key: string): any[];
export declare function landElisions(v: any, from: string, to: string): void;
export declare function eachPart(root: any, visit: (v: any) => void): void;
export declare function holdsReference(root: any): boolean;
