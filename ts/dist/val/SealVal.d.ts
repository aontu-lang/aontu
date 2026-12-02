import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FeatureVal } from './FeatureVal';
declare class SealVal extends FeatureVal {
    isSeal: boolean;
    closed: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    unify(peer: Val, ctx: AontuContext): Val;
    get canon(): "close()" | "open()";
    same(peer: any): boolean;
}
declare function sealCjo(closed: boolean): number;
declare function sealTree(v: any, closed: boolean, dir?: boolean, ctx?: AontuContext): boolean;
declare function unsealTree(v: any): void;
declare function fixSeals(v: any): void;
declare function sealBag(v: any, closed: boolean, dir?: boolean, ctx?: AontuContext): void;
declare function sealChild(ctx: AontuContext, child: any, dir?: boolean): Val;
declare const takes: (bag: any, peer: any) => boolean;
export { SealVal, sealCjo, sealTree, sealBag, sealChild, takes, fixSeals, unsealTree, };
