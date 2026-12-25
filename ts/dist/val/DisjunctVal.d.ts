import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { Site } from '../site';
import { JunctionVal } from '../val/JunctionVal';
declare class DisjunctVal extends JunctionVal {
    isDisjunct: boolean;
    isGenable: boolean;
    cjo: number;
    prefsRanked: boolean;
    lostArm: boolean;
    constructor(spec: {
        peg: Val[];
    }, ctx?: AontuContext, _sites?: Site[]);
    append(peer: Val): DisjunctVal;
    same(peer: any): boolean;
    unify(peer: Val, ctx: AontuContext): Val;
    private lose;
    readArms(peer: Val, ctx: AontuContext, written?: DisjunctVal): boolean;
    rankPrefs(ctx: AontuContext): Val | undefined;
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    getJunctionSymbol(): string;
    gen(ctx: AontuContext): any;
    arm(): Val;
}
declare function unread(v: any, which?: (ref: any) => boolean): boolean;
declare function unsettled(v: any): boolean;
declare function meetRanked(ctx: AontuContext, a: Val, b: Val): Val;
export { DisjunctVal, meetRanked, unread, unsettled, };
