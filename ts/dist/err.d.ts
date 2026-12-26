import { Val, ErrContext } from './type';
import { AontuContext } from './ctx';
import { NilVal } from './val/NilVal';
declare function setColor(on: boolean | undefined): void;
declare function colorActive(): boolean;
declare function getHint(why: any, details?: Record<string, any>): string | undefined;
declare function makeNilErr(ctx?: AontuContext, why?: any, av?: Val, bv?: Val, attempt?: string, details?: Record<string, any>): NilVal;
declare function overKind(ctx: AontuContext, nil: any): Val;
declare const lostToKind: (errs: any[]) => boolean;
declare const framed: (v: any) => string;
declare function descErr<NILS extends NilVal | NilVal[]>(err: NILS | any, errctx?: ErrContext): any;
declare function failureText(ctx: AontuContext, path: string): string;
declare class AontuError extends Error {
    aontu: boolean;
    constructor(msg: string, errs?: NilVal[]);
    errs: () => NilVal[];
}
export { getHint, lostToKind, makeNilErr, overKind, descErr, failureText, framed, AontuError, setColor, colorActive, };
