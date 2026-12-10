import type { Val, ValSpec } from '../type';
import { AontuContext } from '../ctx';
import { JunctionVal } from './JunctionVal';
declare class ConjunctVal extends JunctionVal {
    isConjunct: boolean;
    isGenable: boolean;
    cjo: number;
    waits: boolean;
    written: boolean;
    infix: boolean;
    clash?: Val[];
    own: boolean;
    constructor(spec: ValSpec, ctx?: AontuContext);
    append(peer: Val): ConjunctVal;
    unify(peer: Val, ctx: AontuContext): Val;
    private unheld;
    apart(peer: Val, ctx: AontuContext): Val | undefined;
    clone(ctx: AontuContext, spec?: ValSpec): Val;
    getJunctionSymbol(): string;
    gen(ctx?: AontuContext): any;
}
declare const bareDirective: (t: any) => boolean;
declare function sealsMade(ctx: AontuContext, child: Val): Val;
declare function holdsRef(v: any): boolean;
declare function placeTerms(t: any): Val[];
declare function norm(terms: Val[], carried: Val[], lift: boolean): Val[];
declare function unmarkedTemplate(cj: Val, ctx: AontuContext): Val;
declare function templateCopy(cj: Val, ctx: AontuContext): Val;
export { norm, bareDirective, sealsMade, holdsRef, placeTerms, ConjunctVal, templateCopy, unmarkedTemplate, };
