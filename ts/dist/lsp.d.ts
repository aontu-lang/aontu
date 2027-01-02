import type { Val } from './type';
import type { CursorPath, DocSymbol, PathSite } from './cursor';
import type { WhyConjunct } from './provenance';
declare const SEVERITY_ERROR = 1;
declare const SEVERITY_WARNING = 2;
declare const SEVERITY_INFORMATION = 3;
declare const SEVERITY_HINT = 4;
declare const LSP_VERSION = "0.77.1";
declare const HIGHLIGHT_READ = 2;
declare const HIGHLIGHT_WRITE = 3;
declare const REQUEST_FAILED = -32803;
type Position = {
    line: number;
    character: number;
};
type Range = {
    start: Position;
    end: Position;
};
type Diagnostic = {
    range: Range;
    severity: number;
    code?: string;
    source: string;
    message: string;
    tags?: number[];
    relatedInformation?: {
        location: Location;
        message: string;
    }[];
};
type Message = {
    jsonrpc?: string;
    id?: number | string | null;
    method?: string;
    params?: any;
};
type OutMessage = {
    jsonrpc: string;
    id?: number | string | null;
    method?: string;
    params?: any;
    result?: any;
    error?: {
        code: number;
        message: string;
    };
};
declare function computeDiagnostics(src: string, opts?: {
    vars?: Record<string, Val>;
    trust?: any;
    textExt?: string[];
    bytesExt?: string[];
    base?: string;
}): Diagnostic[];
type MarkupContent = {
    kind: 'markdown' | 'plaintext';
    value: string;
};
type Hover = {
    contents: MarkupContent;
    range?: Range;
};
export declare function contributionsMarkdown(conjuncts: WhyConjunct[]): string;
type Location = {
    uri: string;
    range: Range;
};
type TextEdit = {
    range: Range;
    newText: string;
};
declare function computeFormatting(text: string): TextEdit[] | null;
declare function computePathAt(text: string, pos: Position, trust?: any): CursorPath | null;
declare function computeSitesOf(text: string, path: string[], trust?: any): PathSite[] | null;
declare function computeSymbols(text: string, trust?: any, base?: string): DocSymbol[] | null;
type DocumentHighlight = {
    range: Range;
    kind: number;
};
declare function computeReferences(src: string, position: Position, uri: string, includeDeclaration: boolean, trust?: any): Location[] | null;
declare function computeHighlights(src: string, position: Position, trust?: any, base?: string): DocumentHighlight[] | null;
type WorkspaceEdit = {
    changes: Record<string, TextEdit[]>;
};
type Renamed<T> = {
    result: T | null;
} | {
    error: string;
};
declare function computePrepareRename(src: string, position: Position, uri: string, root?: string, trust?: any, open?: Record<string, string>): Renamed<{
    range: Range;
    placeholder: string;
}>;
declare function computeRename(src: string, position: Position, uri: string, newName: string, root?: string, trust?: any, open?: Record<string, string>): Renamed<WorkspaceEdit>;
type CodeAction = {
    title: string;
    kind: string;
    edit: WorkspaceEdit;
};
declare function computeCodeActions(src: string, range: Range, uri: string, only?: unknown, trust?: any): CodeAction[] | null;
declare function computeDefinition(src: string, position: Position, uri: string): Location | null;
declare function computePathDefinition(src: string, position: Position, uri: string, trust?: any): Location[] | null;
declare function computeHover(src: string, position: Position, provenance?: boolean, trust?: any, base?: string): Hover | null;
type CompletionItem = {
    label: string;
    kind?: number;
    detail?: string;
    insertText?: string;
};
declare const COMPLETION_FUNCTION = 3;
declare const COMPLETION_FIELD = 5;
declare const COMPLETION_VARIABLE = 6;
declare const COMPLETION_KEYWORD = 14;
declare const BUILTIN_FUNCS: string[];
declare function computeCompletions(src: string, position?: Position, opts?: {
    trust?: any;
    trigger?: string;
    base?: string;
}): CompletionItem[];
export declare function uriToPath(uri: unknown): string | undefined;
export declare function pathToUri(path: string): string;
declare class LspHandler {
    private docs;
    private shutdownOK;
    private exited;
    private trust;
    private root;
    private provenance;
    get shouldExit(): boolean;
    get exitCode(): number;
    doc(uri: string): string | undefined;
    handle(msg: Message): OutMessage[];
    private publish;
}
export { computeDiagnostics, computeHover, computeDefinition, computePathDefinition, computeCompletions, computeFormatting, computePathAt, computeSitesOf, computeSymbols, computeReferences, computeHighlights, computePrepareRename, computeRename, computeCodeActions, LspHandler, LSP_VERSION, BUILTIN_FUNCS, SEVERITY_ERROR, SEVERITY_WARNING, SEVERITY_INFORMATION, SEVERITY_HINT, COMPLETION_FUNCTION, COMPLETION_FIELD, COMPLETION_VARIABLE, COMPLETION_KEYWORD, HIGHLIGHT_READ, HIGHLIGHT_WRITE, REQUEST_FAILED, };
export type { Position, Range, Diagnostic, Message, OutMessage, Hover, MarkupContent, CompletionItem, Location, TextEdit, CursorPath, DocSymbol, DocumentHighlight, PathSite, WorkspaceEdit, CodeAction, };
