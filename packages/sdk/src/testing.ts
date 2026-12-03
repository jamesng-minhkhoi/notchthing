import type {
  CollapsedRender,
  DropPayload,
  NotchNode,
  NotchPluginDefinition,
  PluginContext,
} from "./types.js";

export interface MockFetchResponse {
  ok: boolean;
  status: number;
  body: string;
}

export interface TestPluginOptions {
  preferences?: Record<string, string | number | boolean>;
  initialStorage?: Record<string, unknown>;
  clipboardText?: string | null;
  mockFetch?: (url: string, opts?: { method?: string }) => Promise<MockFetchResponse>;
}

export interface TestPluginHarness<S extends Record<string, unknown>> {
  readonly state: S;
  readonly storage: Map<string, unknown>;
  readonly notifications: Array<{ title: string; body: string }>;
  readonly logs: string[];
  readonly openedURLs: string[];
  mount(): void;
  unmount(): void;
  expand(): void;
  tick(): void;
  action(actionId: string, payload?: Record<string, unknown>): void;
  keyDown(key: string): boolean;
  event(name: string, payload?: unknown): void;
  drop(payload: DropPayload): void;
  mcp(toolName: string, args?: Record<string, unknown>): Record<string, unknown> | void;
  renderCollapsed(): CollapsedRender | null;
  renderCard(): NotchNode;
  renderExpanded(): NotchNode;
}

/**
 * Zero-macOS deterministic test harness for NotchThing plugins.
 * Works in Vitest, Jest, or Node's built-in `node:test` on Linux/macOS/Windows.
 */
export function createTestPlugin<S extends Record<string, unknown>>(
  definition: NotchPluginDefinition<S>,
  options: TestPluginOptions = {}
): TestPluginHarness<S> {
  let state: S = { ...definition.initialState };
  const storage = new Map<string, unknown>(Object.entries(options.initialStorage ?? {}));
  const notifications: Array<{ title: string; body: string }> = [];
  const logs: string[] = [];
  const openedURLs: string[] = [];
  let clipboardText: string | null = options.clipboardText ?? null;
  const preferences: Record<string, string | number | boolean> = { ...(options.preferences ?? {}) };

  const makeCtx = (): PluginContext<S> => ({
    get state() {
      return state;
    },
    get preferences() {
      return preferences;
    },
    storage: {
      get: <T = unknown>(key: string): T | null =>
        storage.has(key) ? (storage.get(key) as T) : null,
      set: (key: string, value: unknown) => {
        storage.set(key, value);
      },
      delete: (key: string) => {
        storage.delete(key);
      },
    },
    clipboard: {
      readText: () => clipboardText,
      writeText: (text: string) => {
        clipboardText = text;
        return true;
      },
      pasteToActiveApp: (text: string) => {
        clipboardText = text;
        return true;
      },
    },
    setState(patch: Partial<S>) {
      state = { ...state, ...patch };
    },
    notify(title: string, body: string) {
      notifications.push({ title, body });
    },
    openURL(url: string) {
      openedURLs.push(url);
      return true;
    },
    async fetch(url: string, opts?: { method?: string }): Promise<MockFetchResponse> {
      if (options.mockFetch) return options.mockFetch(url, opts);
      return { ok: false, status: 403, body: "Mock fetch not configured" };
    },
    notes: {
      async list() { return { ok: true, notes: [] }; },
      async create() { return { ok: true, id: "mock-note" }; },
      async open() { return { ok: true }; },
      async delete() { return { ok: true }; },
    },
    files: {
      open() { return true; },
      quickLook() { return true; },
      share() { return true; },
    },
    log(message: string) {
      logs.push(String(message));
    },
  });

  return {
    get state() {
      return state;
    },
    storage,
    notifications,
    logs,
    openedURLs,
    mount: () => definition.onMount?.(makeCtx()),
    unmount: () => definition.onUnmount?.(makeCtx()),
    expand: () => definition.onExpand?.(makeCtx()),
    tick: () => definition.onTick?.(makeCtx()),
    action: (actionId, payload) => definition.onAction?.(actionId, payload, makeCtx()),
    keyDown: (key: string) => Boolean(definition.onKeyDown?.(key, makeCtx())),
    event: (name, payload) => definition.onEvent?.(name, payload, makeCtx()),
    drop: (payload) => definition.onDrop?.(payload, makeCtx()),
    mcp: (toolName, args = {}) => definition.onMCP?.(toolName, args, makeCtx()),
    renderCollapsed: () => definition.renderCollapsed(state, makeCtx()),
    renderCard: () =>
      definition.renderCard
        ? definition.renderCard(state, makeCtx())
        : definition.renderExpanded(state, makeCtx()),
    renderExpanded: () => definition.renderExpanded(state, makeCtx()),
  };
}
