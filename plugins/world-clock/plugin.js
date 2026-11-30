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

function cityLabel(tz) {
  const parts = String(tz || "UTC").split("/");
  return (parts[parts.length - 1] || tz).replace(/_/g, " ");
}

definePlugin({
  initialState: {
    minuteKey: "",
    primaryLabel: "New York",
    primaryTime: "--:--",
    secondaryLabel: "Tokyo",
    secondaryTime: "--:--",
  },

  onMount(ctx) {
    const prefs = ctx.preferences || {};
    const z1 = prefs.primaryZone || "America/New_York";
    const z2 = prefs.secondaryZone || "Asia/Tokyo";
    const use24 = Boolean(prefs.use24h);
    ctx.setState({
      minuteKey: String(Math.floor(Date.now() / 60000)),
      primaryLabel: cityLabel(z1),
      primaryTime: formatZone(z1, use24),
      secondaryLabel: cityLabel(z2),
      secondaryTime: formatZone(z2, use24),
    });
  },

  onTick(ctx) {
    const key = String(Math.floor(Date.now() / 60000));
    if (key === ctx.state.minuteKey) return;
    const prefs = ctx.preferences || {};
    const z1 = prefs.primaryZone || "America/New_York";
    const z2 = prefs.secondaryZone || "Asia/Tokyo";
    const use24 = Boolean(prefs.use24h);
    ctx.setState({
      minuteKey: key,
      primaryLabel: cityLabel(z1),
      primaryTime: formatZone(z1, use24),
      secondaryLabel: cityLabel(z2),
      secondaryTime: formatZone(z2, use24),
    });
  },

  onAction(actionId, _payload, ctx) {
    if (actionId === "preferences_changed") {
      const prefs = ctx.preferences || {};
      const z1 = prefs.primaryZone || "America/New_York";
      const z2 = prefs.secondaryZone || "Asia/Tokyo";
      const use24 = Boolean(prefs.use24h);
      ctx.setState({
        primaryLabel: cityLabel(z1),
        primaryTime: formatZone(z1, use24),
        secondaryLabel: cityLabel(z2),
        secondaryTime: formatZone(z2, use24),
      });
    }
  },

  renderCollapsed(state) {
    return {
      left: ui.icon("globe", { color: "blue", size: 11 }),
      right: ui.text(state.primaryTime || "--:--", { size: "xs", mono: true, color: "secondary" }),
      priority: 25,
    };
  },

  renderExpanded(state) {
    return ui.grid({ columns: 2, spacing: 10 }, [
      ui.vstack({ spacing: 2 }, [
        ui.text(state.primaryLabel || "New York", { size: "xs", color: "muted" }),
        ui.text(state.primaryTime || "--:--", { size: "lg", weight: "semibold", mono: true }),
      ]),
      ui.vstack({ spacing: 2 }, [
        ui.text(state.secondaryLabel || "Tokyo", { size: "xs", color: "muted" }),
        ui.text(state.secondaryTime || "--:--", { size: "lg", weight: "semibold", mono: true }),
      ]),
    ]);
  },
});
