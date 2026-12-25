import type { Val, ValList, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { BagVal } from './BagVal';
type Stands = number[][];
declare class ListVal extends BagVal {
    isList: boolean;
    was?: Stands;
    counted?: number[];
    told?: number;
    constructor(spec: {
        peg: ValList;
    }, ctx?: AontuContext);
    get teller(): number;
    unify(peer: Val, ctx: AontuContext): Val;
    private met;
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    get canon(): string;
}
export { ListVal, };
