export type PluginPermission =
  | "network"
  | "notifications"
  | "files"
  | "clipboard"
  | "calendar"
  | "notes"
  | "mcp"
  | "processes"
  | "telemetry";

export type DropType =
  | "drop:url"
  | "drop:audio"
  | "drop:file"
  | "drop:image"
  | "drop:text";

/**
 * What a color means, not which color it is. The person picks the style, and the host picks the shade:
 * your plugin may be drawn on black, on a light card, on a photo, or in a single ink.
 *
 * - `primary` / `secondary` / `muted`: text, from most to least important.
 * - `green` good or done · `amber` careful · `red` trouble · `blue` / `purple` neutral categories.
 *
 * In a one-ink style every token looks the same, so never let color be the only signal:
 * pair it with a word, a number or an icon.
 */
export type NotchColor =
  | "primary"
  | "secondary"
  | "muted"
  | "green"
  | "amber"
  | "blue"
  | "purple"
  | "red";

export type TextSize = "xs" | "sm" | "md" | "lg" | "xl" | "hero";

export type BrandGlyphName =
  | "antigravity"
  | "claude"
  | "codex"
  | "cursor"
  | "opencode"
  | "pi"
  | "generic";

export type StatusGlyphName =
  | "orbit"
  | "dots"
  | "sonar"
  | "check"
  | "check_muted";

export type ButtonStyle =
  | "primary"
  | "ghost"
  | "subtle"
  | "destructive"
  | "check"
  | "orb"
  | "orb_amber"
  | "orb_amber_solid"
  | "text_active"
  | "text_muted"
  | "icon_halo"
  | "chip"
  | "chip_active";

export interface RunningProcessInfo {
  pid: number;
  name: string;
  command: string;
  cwd?: string;
  cpu: number;
}

export interface SystemTelemetrySnapshot {
  cpu: {
    totalPercent: number;
    userPercent: number;
    systemPercent: number;
    gpuPercent?: number | null;
    cores: number;
  };
  memory: {
    usedGB: number;
    totalGB: number;
    percent: number;
    swapGB: number;
    pressure: "Normal" | "Elevated" | "High" | string;
  };
  network: {
    iface: string;
    ip?: string | null;
    rxBytesPerSec: number;
    txBytesPerSec: number;
    sessionRxBytes: number;
    sessionTxBytes: number;
  };
  disk: {
    freeGB: number;
    totalGB: number;
    usedPercent: number;
    readBytesPerSec: number;
    writeBytesPerSec: number;
  };
  power: {
    batteryPercent?: number | null;
    isCharging: boolean;
    watts?: number | null;
    cycleCount?: number | null;
    healthPercent?: number | null;
  };
  thermal: {
    state: string;
    tempC?: number | null;
  };
  fans: Array<{
    index: number;
    name: string;
    rpm: number;
    minRPM: number;
    maxRPM: number;
    mode: string;
  }>;
  /** Refreshed only while the notch is expanded; holds the last list while collapsed. */
  topProcesses: Array<{
    pid: number;
    name: string;
    cpu: number;
    memoryMB: number;
  }>;
}

/** One usage window of an AI account. Times are epoch milliseconds. */
export interface AccountUsageLimit {
  label: string;
  /** 0-100, may be fractional. */
  percentUsed: number;
  /** Once this has passed, `percentUsed` is out of date: do not show it. */
  resetsAt?: number;
  /** When the number was read. */
  updatedAt?: number;
}

export interface LocalAccountUsageInfo {
  id: string;
  agent: string;
  brand: BrandGlyphName | string;
  email: string;
  plan: string;
  percentUsed?: number | null;
  detail: string;
  sessionsToday?: number;
  streakDays?: number;
  sessionsLast30d?: number;
  dailyCounts?: number[];
  dailyLabels?: string[];
  /** 5-hour and weekly limits. Empty when the agent reports none. */
  limits?: AccountUsageLimit[];
}

export type PreferenceFieldType = "text" | "number" | "toggle" | "select" | "secret";

export interface PluginPreferenceSpec {
  key: string;
  title: string;
  description?: string;
  type: PreferenceFieldType;
  defaultValue?: string | number | boolean;
  options?: string[];
  optionLabels?: Record<string, string>;
}

export type NotchMotionPreset = "silk" | "snappy" | "none";

export interface NotchMenuItem {
  label: string;
  icon?: string;
  destructive?: boolean;
  actionId: string;
  payload?: Record<string, unknown>;
}

export type NotchNode =
  | {
      type: "hstack" | "vstack";
      spacing?: number;
      align?: "leading" | "center" | "trailing";
      padding?: number;
      motion?: NotchMotionPreset;
      children: NotchNode[];
    }
  | {
      type: "grid";
      columns: number;
      spacing?: number;
      children: NotchNode[];
    }
  | {
      type: "scroll";
      axis?: "horizontal" | "vertical";
      maxHeight?: number;
      children: NotchNode[];
    }
  | {
      type: "spacer";
      minLength?: number;
    }
  | {
      type: "text";
      value: string;
      size?: TextSize;
      weight?: "regular" | "medium" | "semibold";
      color?: NotchColor;
      mono?: boolean;
      lines?: number;
    }
  | {
      type: "icon";
      sfSymbol: string;
      color?: NotchColor;
      size?: number;
    }
  | {
      type: "image";
      src: string;
      size?: number;
      radius?: number;
    }
  | {
      type: "badge";
      label: string;
      color?: NotchColor;
      pulse?: boolean;
    }
  | {
      type: "progress";
      value: number;
      color?: NotchColor;
      interactive?: boolean;
      actionId?: string;
    }
  | {
      type: "ring";
      value: number;
      label?: string;
      color?: NotchColor;
      size?: number;
    }
  | {
      type: "ruler";
      value: number;
      ticks?: number;
      color?: NotchColor;
    }
  | {
      type: "slider";
      value: number;
      min?: number;
      max?: number;
      actionId: string;
      color?: NotchColor;
    }
  | {
      type: "toggle";
      label: string;
      value: boolean;
      actionId: string;
    }
  | {
      type: "input";
      placeholder: string;
      value: string;
      actionId: string;
      submitActionId?: string;
    }
  | {
      type: "waveform";
      active: boolean;
      color?: NotchColor;
    }
  | {
      type: "button";
      label: string;
      icon?: string;
      style?: ButtonStyle;
      actionId: string;
      payload?: Record<string, unknown>;
      color?: NotchColor;
      size?: TextSize;
      active?: boolean;
      disabled?: boolean;
      a11yLabel?: string;
      a11yHint?: string;
      menuItems?: NotchMenuItem[];
    }
  | {
      type: "dropzone";
      label: string;
      accepts: DropType[];
    }
  | {
      type: "heatmap";
      cells: number[];
      rows?: number;
      color?: NotchColor;
      cellSize?: number;
      spacing?: number;
      todayIndex?: number;
      cellLabels?: string[];
    }
  | {
      type: "pager";
      count: number;
      activeIndex: number;
      dotColors?: Array<NotchColor | null>;
      actionId?: string;
    }
  | {
      type: "file_tiles";
      files: Array<{ name: string; path: string }>;
      removeActionId?: string;
      clearActionId?: string;
      emptyTitle?: string;
      emptySubtitle?: string;
    }
  | {
      type: "mosaic";
      items: VisualItem[];
      columns?: number;
      compact?: boolean;
      actionId?: string;
      pinActionId?: string;
      removeActionId?: string;
      emptyTitle?: string;
      emptySubtitle?: string;
    }
  | {
      type: "deck";
      items: VisualItem[];
      activeIndex: number;
      compact?: boolean;
      actionId?: string;
      stepActionId?: string;
      pinActionId?: string;
      removeActionId?: string;
      emptyTitle?: string;
      emptySubtitle?: string;
    }
  | {
      type: "hover_row";
      spacing?: number;
      content: NotchNode[];
      trailing?: NotchNode;
      actions: NotchNode[];
      tapActionId?: string;
      tapPayload?: Record<string, unknown>;
      detail?: NotchNode;
      contextMenu?: NotchMenuItem[];
    };

export interface VisualItem {
  id: string;
  kind: "image" | "pdf" | "file" | "color" | "url" | "code" | "text";
  title: string;
  subtitle?: string;
  path?: string;
  pinned?: boolean;
  copied?: boolean;
  /** Draws a ring around the tile. Use it for the item your onKeyDown will act on. */
  selected?: boolean;
}

export interface CollapsedRender {
  left?: NotchNode;
  right?: NotchNode;
  priority?: number;
  accentColor?: NotchColor;
  /** True while something is going on, such as a running timer. It then shows in place of the music bars and keeps a dimmed or hidden notch visible. */
  live?: boolean;
  /** One short line for the small Overview grid, such as the latest note. Without it the grid shows the text of `right`. */
  summary?: string;
}

export interface DropPayload {
  kind: DropType;
  value: string;
  fileName?: string;
}

export interface PluginStorageAPI {
  get<T = unknown>(key: string): T | null;
  set(key: string, value: unknown): void;
  delete(key: string): void;
}

export interface PluginClipboardAPI {
  readText(): string | null;
  writeText(text: string): boolean;
  /** Writes `text` to the system pasteboard and synthesizes ⌘V into the frontmost app when Accessibility is granted. */
  pasteToActiveApp(text: string): boolean;
}

export interface PluginNetworkResponse {
  ok: boolean;
  status: number;
  body: string;
}

export interface AppleNoteItem {
  id: string;
  title: string;
  snippet: string;
  /** The whole note, title included. Missing on older app versions. */
  text?: string;
  folder: string;
  timeLabel: string;
}

export interface PluginNotesAPI {
  list(opts?: { folder?: string; limit?: number }): Promise<{
    ok: boolean;
    notes?: AppleNoteItem[];
    needsPermission?: boolean;
    error?: string;
  }>;
  create(opts: { title: string; body?: string; folder?: string }): Promise<{
    ok: boolean;
    id?: string;
    needsPermission?: boolean;
    error?: string;
  }>;
  open(id: string): Promise<{ ok: boolean; needsPermission?: boolean; error?: string }>;
  delete(id: string): Promise<{ ok: boolean; needsPermission?: boolean; error?: string }>;
}

export interface PluginFilesAPI {
  open(path: string): boolean;
  quickLook(path: string): boolean;
  share(path: string): boolean;
}

export interface PluginContext<S extends Record<string, unknown>> {
  readonly state: S;
  readonly preferences: Record<string, string | number | boolean>;
  readonly storage: PluginStorageAPI;
  readonly clipboard: PluginClipboardAPI;
  readonly notes: PluginNotesAPI;
  readonly files: PluginFilesAPI;
  setState(patch: Partial<S>): void;
  notify(title: string, body?: string): void;
  openURL(url: string): boolean;
  fetch(
    url: string,
    opts?: { method?: string; headers?: Record<string, string>; body?: string }
  ): Promise<PluginNetworkResponse>;
  log(message: string): void;
}

export interface PluginCommandSpec {
  id: string;
  title: string;
  defaultShortcut?: string;
}

export interface PluginManifest {
  id: string;
  name: string;
  shortName: string;
  icon: string;
  version: string;
  minHostVersion: string;
  author: string;
  repository: string;
  description: string;
  entry: string;
  permissions: PluginPermission[];
  allowedDomains?: string[];
  processMatch?: string[];
  dropTypes?: DropType[];
  preferences?: PluginPreferenceSpec[];
  commands?: PluginCommandSpec[];
  collapsed?: {
    supportsLeftSlot?: boolean;
    supportsRightSlot?: boolean;
    defaultPriority?: number;
  };
  mcpTools?: Array<{
    name: string;
    description: string;
    inputSchema: Record<string, unknown>;
  }>;
}

/** Segregated optional plugin traits (ISP) composed into NotchPluginDefinition. */
export interface LifecycleAware<S extends Record<string, unknown>> {
  onMount?: (ctx: PluginContext<S>) => void;
  onUnmount?: (ctx: PluginContext<S>) => void;
  onExpand?: (ctx: PluginContext<S>) => void;
  onTick?: (ctx: PluginContext<S>) => void;
  onEvent?: (name: string, payload: unknown, ctx: PluginContext<S>) => void;
}

export interface DropHandler<S extends Record<string, unknown>> {
  onDrop?: (payload: DropPayload, ctx: PluginContext<S>) => void;
}

export interface MCPHandler<S extends Record<string, unknown>> {
  onMCP?: (
    toolName: string,
    args: Record<string, unknown>,
    ctx: PluginContext<S>
  ) => Record<string, unknown> | void;
}

export interface NotchPluginDefinition<S extends Record<string, unknown>>
  extends LifecycleAware<S>,
    DropHandler<S>,
    MCPHandler<S> {
  initialState: S;
  renderCollapsed: (state: S, ctx: PluginContext<S>) => CollapsedRender | null;
  renderCard?: (state: S, ctx: PluginContext<S>) => NotchNode;
  renderExpanded: (state: S, ctx: PluginContext<S>) => NotchNode;
  onAction?: (
    actionId: string,
    payload: Record<string, unknown> | undefined,
    ctx: PluginContext<S>
  ) => void;
  onKeyDown?: (key: string, ctx: PluginContext<S>) => boolean | void;
}
