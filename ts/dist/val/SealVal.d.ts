import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { FeatureVal } from './FeatureVal';
declare class SealVal extends FeatureVal {
    isSeal: boolean;
    closed: boolean;
    beneath: boolean;
    lent: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    unify(peer: Val, ctx: AontuContext): Val;
    get canon(): "close()" | "open()";
    same(peer: any): boolean;
}
type Later = (cj: Val, lent: boolean) => Val | undefined;
declare function sealCjo(closed: boolean): number;
declare function shutLater(ctx: AontuContext, t: any): Val;
declare function shutTerms(t: any): Val[];
declare function bagOf(v: any): any;
declare function sealTree(v: any, closed: boolean, dir?: boolean, ctx?: AontuContext, later?: Later, lent?: boolean): boolean;
declare function markedElement(list: any, e: any): boolean;
declare function plainCopy(v: any, path: boolean): Val;
declare function dropPendingMarkWrappers(v: Val): Val;
declare function liftCopy(v: Val, typed: boolean): Val;
declare function fixSeals(v: any): void;
declare function sealBag(v: any, closed: boolean, dir?: boolean, ctx?: AontuContext, later?: Later): void;
declare function sealChild(ctx: AontuContext, child: any, dir?: boolean, later?: Later, lent?: boolean): Val;
declare const takes: (bag: any, peer: any) => boolean;
export { SealVal, sealCjo, shutLater, shutTerms, sealTree, sealBag, sealChild, bagOf, takes, fixSeals, markedElement, plainCopy, liftCopy, dropPendingMarkWrappers, };
