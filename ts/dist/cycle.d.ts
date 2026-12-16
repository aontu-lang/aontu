import type { Val } from './type';
declare function aliasCycle(ctx: any, root: Val): Val | undefined;
declare function resultCycle(ctx: any, res: Val): void;
export { aliasCycle, resultCycle, };
