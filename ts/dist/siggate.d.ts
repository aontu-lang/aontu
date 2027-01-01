import type { Val } from './type';
import { AontuContext } from './ctx';
declare function namesKind(call: string, i: number, arg: any): boolean;
declare function argRefusal(ctx: AontuContext, fn: any, i: number, arg: Val): Val;
declare function refusedAt(ctx: AontuContext, fn: any, i: number, arg: Val): Val;
declare function sigArgs(ctx: AontuContext, fn: any, args: Val[]): {
    args: Val[];
    refused?: Val;
};
export { argRefusal, refusedAt, namesKind, sigArgs, };
