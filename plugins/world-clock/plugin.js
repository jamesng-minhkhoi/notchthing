const PREF_KEYS = ["primaryZone", "secondaryZone", "thirdZone", "fourthZone"];
const DEFAULT_ZONES = ["America/New_York", "Asia/Tokyo"];
const DAY_MS = 86400000;
const formatters = {};

/// Formatters are slow to create, so each one is kept.
function formatter(key, options) {
  if (!formatters[key]) formatters[key] = new Intl.DateTimeFormat("en-US", options);
  return formatters[key];
}

/// The time on a city's wall, as if it were UTC, so two places can be subtracted.
function wallClock(tz, at) {
  const f = formatter("wall:" + tz, {
    timeZone: tz, year: "numeric", month: "numeric", day: "numeric", hour: "numeric", minute: "numeric", hourCycle: "h23",
  });
  const v = {};
  f.formatToParts(at).forEach(function (x) { v[x.type] = Number(x.value); });
  return Date.UTC(v.year, v.month - 1, v.day, v.hour % 24, v.minute);
}

function localWallClock(at) {
  return Date.UTC(at.getFullYear(), at.getMonth(), at.getDate(), at.getHours(), at.getMinutes());
}

function timeText(wall, use24h) {
  const d = new Date(wall);
  const h = d.getUTCHours();
  const m = d.getUTCMinutes();
  const mm = (m < 10 ? "0" : "") + m;
  if (use24h) return (h < 10 ? "0" : "") + h + ":" + mm;
  return (h % 12 || 12) + ":" + mm + (h < 12 ? " AM" : " PM");
}

function offsetText(ms) {
  const total = Math.round(ms / 60000);
  if (total === 0) return "Same time";
  const abs = Math.abs(total);
  const h = Math.floor(abs / 60);
  const m = abs % 60;
  return (total > 0 ? "+" : "−") + (h ? h + "h" : "") + (h && m ? " " : "") + (m ? m + "m" : "");
}

/// Days from the real today, so "Tomorrow" means the same thing on every row.
function dayText(wall, today) {
  const days = Math.floor(wall / DAY_MS) - Math.floor(today / DAY_MS);
  return days === 0 ? "" : days === 1 ? "Tomorrow" : days === -1 ? "Yesterday" : days > 0 ? "In " + days + " days" : -days + " days ago";
}

function cityLabel(tz) {
  const special = { "Asia/Ho_Chi_Minh": "Ho Chi Minh City", "America/Sao_Paulo": "São Paulo", "America/Bogota": "Bogotá", "UTC": "UTC" };
  return special[tz] || tz.split("/").pop().replace(/_/g, " ");
}

function chosenZones(prefs) {
  const zones = [];
  PREF_KEYS.forEach(function (key, i) {
    const tz = String((prefs && prefs[key]) || DEFAULT_ZONES[i] || "none");
    if (tz === "none" || zones.indexOf(tz) !== -1) return;
    try {
      wallClock(tz, new Date());
      zones.push(tz);
    } catch (e) {
      // A zone this Mac doesn't know is left out.
    }
  });
  return zones;
}

/// Everything one row needs, `shift` hours from now.
function readCity(tz, state, shift) {
  const now = new Date();
  const at = new Date(now.getTime() + shift * 3600000);
  const wall = wallClock(tz, at);
  const hour = new Date(wall).getUTCHours();
  return {
    label: cityLabel(tz),
    time: timeText(wall, state.use24h),
    offset: offsetText(wall - localWallClock(at)),
    day: dayText(wall, localWallClock(now)),
    isDay: hour >= 6 && hour < 18,
  };
}

function minuteKey() {
  return Math.floor(Date.now() / 60000);
}

function sync(ctx) {
  const prefs = ctx.preferences || {};
  ctx.setState({ minuteKey: minuteKey(), zones: chosenZones(prefs), use24h: Boolean(prefs.use24h) });
}

definePlugin({
  initialState: { minuteKey: 0, zones: DEFAULT_ZONES, use24h: false, shift: 0 },

  onMount(ctx) {
    sync(ctx);
  },

  onTick(ctx) {
    if (minuteKey() !== ctx.state.minuteKey) ctx.setState({ minuteKey: minuteKey() });
  },

  onEvent(name, _payload, ctx) {
    if (name === "hud:open" && ctx.state.shift) ctx.setState({ shift: 0 });
  },

  onAction(actionId, payload, ctx) {
    if (actionId === "preferences_changed") sync(ctx);
    if (actionId === "shift" && payload && typeof payload.value === "number") {
      const half = Math.round(payload.value * 2) / 2;
      ctx.setState({ shift: Math.max(0, Math.min(24, half)) });
    }
  },

  renderCollapsed(state) {
    if (!state.zones.length) return null;
    return {
      left: ui.icon("globe", { color: "blue", size: 11 }),
      right: ui.text(readCity(state.zones[0], state, 0).time, { size: "xs", mono: true, color: "secondary" }),
      priority: 25,
    };
  },

  renderCard(state) {
    return ui.vstack({ align: "leading", spacing: 10 }, state.zones.slice(0, 2).map(function (tz) {
      const c = readCity(tz, state, 0);
      return ui.vstack({ align: "leading", spacing: 1 }, [
        ui.hstack({ align: "center", spacing: 4 }, [
          ui.icon(c.isDay ? "sun.max.fill" : "moon.stars.fill", { color: c.isDay ? "amber" : "blue", size: 10 }),
          ui.text(c.label + (c.day ? " · " + c.day : ""), { size: "xs", color: "muted", lines: 1 }),
        ]),
        ui.text(c.time, { size: "lg", weight: "semibold", mono: true, lines: 1 }),
      ]);
    }));
  },

  renderExpanded(state) {
    const rows = state.zones.map(function (tz) {
      const c = readCity(tz, state, state.shift);
      return ui.hstack({ align: "center", spacing: 8 }, [
        ui.icon(c.isDay ? "sun.max.fill" : "moon.stars.fill", { color: c.isDay ? "amber" : "blue", size: 22, tiled: true }),
        ui.text(c.label, { size: "sm", weight: "medium", color: "primary", lines: 1 }),
        ui.text(c.offset + (c.day ? " · " + c.day : ""), { size: "xs", color: "muted", lines: 1 }),
        ui.spacer(),
        ui.text(c.time, { size: "md", weight: "semibold", mono: true, lines: 1 }),
      ]);
    });
    let here = "Now";
    if (state.shift) {
      const now = new Date();
      const wall = localWallClock(new Date(now.getTime() + state.shift * 3600000));
      const day = dayText(wall, localWallClock(now));
      here = "Here " + timeText(wall, state.use24h) + (day ? " · " + day : "");
    }
    rows.push(ui.hstack({ align: "center", spacing: 10 }, [
      ui.text(here, { size: "xs", color: state.shift ? "primary" : "muted", lines: 1 }),
      ui.slider({ value: state.shift, min: 0, max: 24, actionId: "shift", color: "amber" }),
    ]));
    return ui.vstack({ align: "leading", spacing: 11 }, rows);
  },
});
