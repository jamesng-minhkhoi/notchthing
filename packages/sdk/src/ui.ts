import type {
  BrandGlyphName,
  ButtonStyle,
  DropType,
  NotchColor,
  NotchMotionPreset,
  NotchNode,
  StatusGlyphName,
  TextSize,
} from "./types.js";

export const ui = {
  hstack(
    opts: { spacing?: number; align?: "leading" | "center" | "trailing"; padding?: number; motion?: NotchMotionPreset },
    children: NotchNode[]
  ): NotchNode {
    return { type: "hstack", ...opts, children };
  },

  vstack(
    opts: { spacing?: number; align?: "leading" | "center" | "trailing"; padding?: number; motion?: NotchMotionPreset },
    children: NotchNode[]
  ): NotchNode {
    return { type: "vstack", ...opts, children };
  },

  grid(opts: { columns: number; spacing?: number }, children: NotchNode[]): NotchNode {
    return { type: "grid", ...opts, children };
  },

  scroll(
    opts: { axis?: "horizontal" | "vertical"; maxHeight?: number },
    children: NotchNode[]
  ): NotchNode {
    return { type: "scroll", ...opts, children };
  },

  spacer(minLength?: number): NotchNode {
    return { type: "spacer", minLength };
  },

  text(
    value: string,
    opts?: {
      size?: TextSize;
      weight?: "regular" | "medium" | "semibold";
      color?: NotchColor;
      mono?: boolean;
      lines?: number;
    }
  ): NotchNode {
    return { type: "text", value, ...opts };
  },

  icon(sfSymbol: string, opts?: { color?: NotchColor; size?: number; tiled?: boolean }): NotchNode {
    const sym = opts?.tiled && !sfSymbol.startsWith("tile:") ? `tile:${sfSymbol}` : sfSymbol;
    return { type: "icon", sfSymbol: sym, color: opts?.color, size: opts?.size };
  },

  brand(
    name: BrandGlyphName,
    opts?: { tiled?: boolean; color?: NotchColor; size?: number }
  ): NotchNode {
    const prefix = opts?.tiled ? "brand:tile:" : "brand:";
    return {
      type: "icon",
      sfSymbol: `${prefix}${name}`,
      color: opts?.color ?? "primary",
      size: opts?.size ?? 12,
    };
  },

  status(kind: StatusGlyphName, opts?: { size?: number }): NotchNode {
    return {
      type: "icon",
      sfSymbol: `status:${kind}`,
      size: opts?.size ?? 13,
    };
  },

  segmented(
    options: Array<{ label: string; actionId: string; active: boolean }>
  ): NotchNode {
    return {
      type: "hstack",
      align: "center",
      spacing: 6,
      children: options.map((o) => ({
        type: "button" as const,
        label: o.label,
        style: o.active ? ("primary" as const) : ("subtle" as const),
        actionId: o.actionId,
      })),
    };
  },

  orb(opts: {
    label?: string;
    icon?: string;
    variant?: "neutral" | "amber" | "amber_solid";
    actionId: string;
    payload?: Record<string, unknown>;
  }): NotchNode {
    const style: ButtonStyle =
      opts.variant === "amber_solid"
        ? "orb_amber_solid"
        : opts.variant === "amber"
          ? "orb_amber"
          : "orb";
    return {
      type: "button",
      label: opts.label ?? "",
      icon: opts.icon,
      style,
      actionId: opts.actionId,
      payload: opts.payload,
    };
  },

  image(src: string, opts?: { size?: number; radius?: number }): NotchNode {
    return { type: "image", src, ...opts };
  },

  badge(label: string, opts?: { color?: NotchColor; pulse?: boolean }): NotchNode {
    return { type: "badge", label, ...opts };
  },

  progress(
    value: number,
    opts?: { color?: NotchColor; interactive?: boolean; actionId?: string }
  ): NotchNode {
    return { type: "progress", value: Math.max(0, Math.min(1, value)), ...opts };
  },

  ring(
    value: number,
    opts?: { label?: string; color?: NotchColor; size?: number }
  ): NotchNode {
    return { type: "ring", value: Math.max(0, Math.min(1, value)), ...opts };
  },

  ruler(
    value: number,
    opts?: { ticks?: number; color?: NotchColor }
  ): NotchNode {
    return { type: "ruler", value: Math.max(0, Math.min(1, value)), ...opts };
  },

  slider(opts: {
    value: number;
    actionId: string;
    min?: number;
    max?: number;
    color?: NotchColor;
  }): NotchNode {
    return { type: "slider", ...opts };
  },

  toggle(opts: { label: string; value: boolean; actionId: string }): NotchNode {
    return { type: "toggle", ...opts };
  },

  input(opts: {
    placeholder: string;
    value: string;
    actionId: string;
    submitActionId?: string;
  }): NotchNode {
    return { type: "input", ...opts };
  },

  waveform(active: boolean, color: NotchColor = "green"): NotchNode {
    return { type: "waveform", active, color };
  },

  button(opts: {
    label?: string;
    actionId?: string;
    icon?: string;
    style?: ButtonStyle;
    payload?: Record<string, unknown>;
    color?: NotchColor;
    size?: TextSize;
    active?: boolean;
    disabled?: boolean;
    a11yLabel?: string;
    a11yHint?: string;
    menuItems?: import("./types.js").NotchMenuItem[];
  }): NotchNode {
    return { type: "button", label: opts.label ?? "", actionId: opts.actionId ?? "", ...opts };
  },

  dropzone(label: string, accepts: DropType[]): NotchNode {
    return { type: "dropzone", label, accepts };
  },

  heatmap(
    cells: number[],
    opts?: {
      rows?: number;
      color?: NotchColor;
      cellSize?: number;
      spacing?: number;
      todayIndex?: number;
      cellLabels?: string[];
    }
  ): NotchNode {
    return { type: "heatmap", cells, ...opts };
  },

  pager(
    count: number,
    activeIndex: number,
    opts?: {
      dotColors?: Array<NotchColor | null>;
      actionId?: string;
    }
  ): NotchNode {
    return { type: "pager", count, activeIndex, ...opts };
  },

  fileTiles(
    files: Array<{ name: string; path: string }>,
    opts?: {
      removeActionId?: string;
      clearActionId?: string;
      emptyTitle?: string;
      emptySubtitle?: string;
    }
  ): NotchNode {
    return { type: "file_tiles", files, ...opts };
  },

  mosaic(
    items: import("./types.js").VisualItem[],
    opts?: {
      columns?: number;
      compact?: boolean;
      actionId?: string;
      pinActionId?: string;
      removeActionId?: string;
      emptyTitle?: string;
      emptySubtitle?: string;
    }
  ): NotchNode {
    return { type: "mosaic", items, ...opts };
  },

  deck(
    items: import("./types.js").VisualItem[],
    activeIndex: number,
    opts?: {
      compact?: boolean;
      actionId?: string;
      stepActionId?: string;
      pinActionId?: string;
      removeActionId?: string;
      emptyTitle?: string;
      emptySubtitle?: string;
    }
  ): NotchNode {
    return { type: "deck", items, activeIndex, ...opts };
  },

  hoverRow(opts: {
    spacing?: number;
    content: NotchNode[];
    trailing?: NotchNode;
    actions?: NotchNode[];
    tapActionId?: string;
    tapPayload?: Record<string, unknown>;
    detail?: NotchNode;
    contextMenu?: import("./types.js").NotchMenuItem[];
  }): NotchNode {
    return {
      type: "hover_row",
      spacing: opts.spacing,
      content: opts.content,
      trailing: opts.trailing,
      actions: opts.actions ?? [],
      tapActionId: opts.tapActionId,
      tapPayload: opts.tapPayload,
      detail: opts.detail,
      contextMenu: opts.contextMenu,
    };
  },
};
