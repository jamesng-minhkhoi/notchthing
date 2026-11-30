import type { DropType, NotchColor, NotchNode, TextSize } from "./types.js";

export const ui = {
  hstack(
    opts: { spacing?: number; align?: "leading" | "center" | "trailing"; padding?: number },
    children: NotchNode[]
  ): NotchNode {
    return { type: "hstack", ...opts, children };
  },

  vstack(
    opts: { spacing?: number; align?: "leading" | "center" | "trailing"; padding?: number },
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

  icon(sfSymbol: string, opts?: { color?: NotchColor; size?: number }): NotchNode {
    return { type: "icon", sfSymbol, ...opts };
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
    label: string;
    actionId: string;
    icon?: string;
    style?: "primary" | "ghost" | "subtle";
    payload?: Record<string, unknown>;
  }): NotchNode {
    return { type: "button", ...opts };
  },

  dropzone(label: string, accepts: DropType[]): NotchNode {
    return { type: "dropzone", label, accepts };
  },
};
