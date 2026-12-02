import type { Val } from './type';
export type Edge = {
    from: string;
    key: string;
    to: string;
    at: string;
    hidden?: true;
};
export type Graph = {
    edges: Edge[];
};
export type RelDecl = {
    acyclic?: boolean;
    inverses: Set<string>;
};
export declare const picked: (arms: any[]) => any[];
export declare function graphOf(root: Val): Graph;
export declare function writtenOf(root: Val): {
    graph: Graph;
    decls: Map<string, RelDecl>;
    sites: Map<string, any>;
};
export declare function declsOf(root: Val): Map<string, RelDecl>;
