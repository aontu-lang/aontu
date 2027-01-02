import type { ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { Val } from './Val';
import { FeatureVal } from './FeatureVal';
declare abstract class BagVal extends FeatureVal {
    isBag: boolean;
    isGenable: boolean;
    closed: boolean;
    opened: boolean;
    dirSealed: boolean;
    isData: boolean;
    optionalKeys: string[];
    aliasKeys: string[];
    exportKeys: string[];
    spread: {
        cj: Val | undefined;
    };
    constructor(spec: ValSpec, ctx?: AontuContext);
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    spreadClone(ctx: AontuContext): Val;
    handleExpectedVal(key: string, val: Val, parent: Val, ctx: AontuContext): Val;
    same(peer: any): boolean;
    gen(ctx: AontuContext): any;
}
export { BagVal, };
export declare function scopedCanon(v: Val): string;
export declare function templateKey(cj: any): string;
export declare function seals(v: any, at: string): string;
export declare function keyTable<T = any>(): Record<string, T>;
export declare function putKey(out: any, key: string, val: any): void;
export declare function templateDeclares(bag: any, ctx: AontuContext): Val | undefined;
export declare function sizingResidue(v: any): {
    con: any;
    bag: any;
} | undefined;
export declare function bagGenable(child: any): boolean;
export declare function unexpanded(v: any): any;
export declare function undecided(child: any, marks?: boolean): boolean;
export declare function beforeSpread(v: any, ctx: AontuContext): boolean;
