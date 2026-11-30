export type PluginPermission =
  | "network"
  | "notifications"
  | "files"
  | "clipboard"
  | "calendar"
  | "mcp";

export type DropType =
  | "drop:url"
  | "drop:audio"
  | "drop:file"
  | "drop:image"
  | "drop:text";

export type NotchColor =
  | "primary"
  | "secondary"
  | "muted"
  | "green"
  | "amber"
  | "blue"
  | "purple"
  | "red";

export type TextSize = "xs" | "sm" | "md" | "lg" | "xl";

export type NotchNode =
  | {
      type: "hstack" | "vstack";
      spacing?: number;
      align?: "leading" | "center" | "trailing";
      padding?: number;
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
      type: "waveform";
      active: boolean;
      color?: NotchColor;
    }
  | {
      type: "button";
      label: string;
      icon?: string;
      style?: "primary" | "ghost" | "subtle";
      actionId: string;
      payload?: Record<string, unknown>;
    }
  | {
      type: "dropzone";
      label: string;
      accepts: DropType[];
    };

export interface CollapsedRender {
  left?: NotchNode;
  right?: NotchNode;
  priority?: number;
}

export interface DropPayload {
  kind: DropType;
  value: string;
  fileName?: string;
}

export interface PluginContext<S extends Record<string, unknown>> {
  state: S;
  setState: (patch: Partial<S>) => void;
  notify: (title: string, body?: string) => void;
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
  dropTypes?: DropType[];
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

export interface NotchPluginDefinition<S extends Record<string, unknown>> {
  initialState: S;
  renderCollapsed: (state: S) => CollapsedRender | null;
  renderExpanded: (state: S) => NotchNode;
  onTick?: (ctx: PluginContext<S>) => void;
  onAction?: (
    actionId: string,
    payload: Record<string, unknown> | undefined,
    ctx: PluginContext<S>
  ) => void;
  onDrop?: (payload: DropPayload, ctx: PluginContext<S>) => void;
  onMCP?: (
    toolName: string,
    args: Record<string, unknown>,
    ctx: PluginContext<S>
  ) => Record<string, unknown> | void;
}
