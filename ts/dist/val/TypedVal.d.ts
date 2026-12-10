import { ScalarVal } from './ScalarVal';
declare class TypedVal extends ScalarVal {
    isTyped: boolean;
    get canon(): string;
}
export { TypedVal, };
