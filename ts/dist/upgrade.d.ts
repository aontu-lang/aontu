import type { VetFinding } from './vet';
type UpgradeOptions = {
    path?: string;
};
type SourceUpgradeReport = {
    verdict: 'upgraded';
    text: string;
    changed: boolean;
} | {
    verdict: 'error';
    errors: VetFinding[];
};
declare function upgrade(src: string, opts?: UpgradeOptions): SourceUpgradeReport;
export type { SourceUpgradeReport, UpgradeOptions };
export { upgrade, };
