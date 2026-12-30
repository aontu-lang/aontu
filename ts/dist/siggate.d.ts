import type { Val } from './type';
import { AontuContext } from './ctx';
declare function namesKind(call: string, i: number, arg: any): boolean;
declare function sigRefuse(ctx: AontuContext, fn: any, args: Val[], late: boolean): Val | undefined;
declare function restRefuse(ctx: AontuContext, fn: any, args: Val[]): Val | undefined;
export { namesKind, restRefuse, sigRefuse, };
