import type { HostVars, TrustOptions } from './type';
import type { VetFinding } from './vet';
import type { WhyRecord } from './provenance';
export type QueryView = 'json' | 'canon' | 'types' | 'keys';
export type QueryOptions = {
    view?: QueryView;
    depth?: number;
    path?: string;
    trust?: TrustOptions;
    textExt?: string[];
    bytesExt?: string[];
    readByExtension?: boolean;
    hostVars?: HostVars;
    exactNumbers?: boolean;
    base?: string;
};
export type QueryReport = {
    ok: boolean;
    out: string;
    findings: VetFinding[];
};
export declare function nearestKey(want: string, have: string[]): string | undefined;
export declare function pathParts(path: string): string[];
export declare function answeredKeys(m: any): string[];
export declare function projectFor(v: any, view: QueryView, depth: number): string;
export declare function evalFailure(ctx: any, failed?: any): VetFinding;
export declare function noPathFinding(root: any, path: string): VetFinding;
export declare function get(src: string, path: string, opts?: QueryOptions): QueryReport;
export type WhyReport = {
    ok: boolean;
    record?: WhyRecord;
    findings: VetFinding[];
};
export declare function why(src: string, path: string, opts?: QueryOptions): WhyReport;
export declare function whyParts(src: string, parts: string[], opts?: QueryOptions): WhyReport;
