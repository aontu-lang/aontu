import type { ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { Val } from './Val';
declare abstract class FeatureVal extends Val {
    isFeature: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    superior(): Val;
    protected samePart(mine: Val, theirs: Val): boolean;
    protected sameParts(peer: Val): boolean;
    gen(ctx: AontuContext): undefined;
}
export { FeatureVal, };
