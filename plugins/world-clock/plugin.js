function formatZone(tz, use24h) {
  try {
    return new Intl.DateTimeFormat("en-US", {
      timeZone: tz,
      hour: "2-digit",
      minute: "2-digit",
      hour12: !use24h,
    }).format(new Date());
  } catch (e) {
    return "--:--";
  }
}

function isDaylight(tz) {
  try {
    const h = Number(
      new Intl.DateTimeFormat("en-US", { timeZone: tz, hour: "numeric", hour12: false }).format(new Date())
    );
    return h >= 6 && h < 18;
  } catch (e) {
    return true;
  }
}

function cityLabel(tz) {
  const parts = String(tz || "UTC").split("/");
  return (parts[parts.length - 1] || tz).replace(/_/g, " ");
}

function syncClocks(ctx, minuteKey) {
  const prefs = ctx.preferences || {};
  const z1 = prefs.primaryZone || "America/New_York";
  const z2 = prefs.secondaryZone || "Asia/Tokyo";
  const use24 = Boolean(prefs.use24h);
  const patch = {
    primaryZone: z1,
    secondaryZone: z2,
    primaryLabel: cityLabel(z1),
    primaryTime: formatZone(z1, use24),
    secondaryLabel: cityLabel(z2),
    secondaryTime: formatZone(z2, use24),
  };
  if (minuteKey !== undefined) {
    patch.minuteKey = minuteKey;
  }
  ctx.setState(patch);
}

definePlugin({
  initialState: {
    minuteKey: "",
    primaryZone: "America/New_York",
    secondaryZone: "Asia/Tokyo",
    primaryLabel: "New York",
    primaryTime: "--:--",
    secondaryLabel: "Tokyo",
    secondaryTime: "--:--",
  },

  onMount(ctx) {
    syncClocks(ctx, String(Math.floor(Date.now() / 60000)));
  },

  onTick(ctx) {
    const key = String(Math.floor(Date.now() / 60000));
    if (key === ctx.state.minuteKey) return;
    syncClocks(ctx, key);
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "preferences_changed") {
      syncClocks(ctx, String(Math.floor(Date.now() / 60000)));
    }
  },

  renderCollapsed(state) {
    return {
      left: ui.icon("globe", { color: "blue", size: 11 }),
      right: ui.text(state.primaryTime || "--:--", { size: "xs", mono: true, color: "secondary" }),
      priority: 25,
    };
  },

  renderCard(state) {
    const row = function (tz, label, time) {
      const day = isDaylight(tz);
      return ui.vstack({ align: "leading", spacing: 1 }, [
        ui.hstack({ align: "center", spacing: 4 }, [
          ui.icon(day ? "sun.max.fill" : "moon.stars.fill", { color: day ? "amber" : "blue", size: 10 }),
          ui.text(label, { size: "xs", color: "muted", lines: 1 }),
        ]),
        ui.text(time || "--:--", { size: "lg", weight: "semibold", mono: true, lines: 1 }),
      ]);
    };
    return ui.vstack({ align: "leading", spacing: 10 }, [
      row(state.primaryZone || "America/New_York", state.primaryLabel || "New York", state.primaryTime),
      row(state.secondaryZone || "Asia/Tokyo", state.secondaryLabel || "Tokyo", state.secondaryTime),
    ]);
  },

  renderExpanded(state) {
    const z1 = state.primaryZone || "America/New_York";
    const z2 = state.secondaryZone || "Asia/Tokyo";
    const d1 = isDaylight(z1);
    const d2 = isDaylight(z2);
    return ui.grid({ columns: 2, spacing: 10 }, [
      ui.vstack({ spacing: 2 }, [
        ui.hstack({ align: "center", spacing: 4 }, [
          ui.icon(d1 ? "sun.max.fill" : "moon.stars.fill", { color: d1 ? "amber" : "blue", size: 10 }),
          ui.text(state.primaryLabel || "New York", { size: "xs", color: "muted" }),
        ]),
        ui.text(state.primaryTime || "--:--", { size: "lg", weight: "semibold", mono: true }),
      ]),
      ui.vstack({ spacing: 2 }, [
        ui.hstack({ align: "center", spacing: 4 }, [
          ui.icon(d2 ? "sun.max.fill" : "moon.stars.fill", { color: d2 ? "amber" : "blue", size: 10 }),
          ui.text(state.secondaryLabel || "Tokyo", { size: "xs", color: "muted" }),
        ]),
        ui.text(state.secondaryTime || "--:--", { size: "lg", weight: "semibold", mono: true }),
      ]),
    ]);
  },
});
