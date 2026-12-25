function dateKey(offsetDays) {
  var d = new Date();
  d.setHours(12, 0, 0, 0);
  d.setDate(d.getDate() + (offsetDays || 0));
  var y = d.getFullYear();
  var m = d.getMonth() + 1;
  var day = d.getDate();
  return y + "-" + (m < 10 ? "0" + m : m) + "-" + (day < 10 ? "0" + day : day);
}

var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

function dayLabel(offsetDays, isDone, begin) {
  var d = new Date();
  d.setHours(12, 0, 0, 0);
  d.setDate(d.getDate() + (offsetDays || 0));
  var status = isDone ? "Done" : offsetDays === 0 ? "Not done yet" : offsetDays < begin ? "Not started" : "Missed";
  return MONTHS[d.getMonth()] + " " + d.getDate() + " · " + status;
}

/// How many days ago the habit began, as 0 or less. Older habits have no saved date, so their first tick counts.
function habitStart(habit) {
  var first = habit.createdAt || dateKey(0);
  Object.keys(habit.history || {}).forEach(function (k) {
    if (habit.history[k] && k < first) first = k;
  });
  // Noon to noon, rounded, so a clock change never shifts the day.
  var p = first.split("-");
  var today = new Date();
  today.setHours(12, 0, 0, 0);
  return Math.min(0, Math.round((new Date(p[0], p[1] - 1, p[2], 12) - today) / 86400000));
}

var STARTERS = [
  { label: "Read", name: "Read", icon: "book.fill", color: "green" },
  { label: "Run", name: "Run", icon: "figure.run", color: "amber" },
  { label: "Meditate", name: "Meditate", icon: "leaf.fill", color: "purple" },
  { label: "Drink water", name: "Drink water", icon: "drop.fill", color: "blue" }
];

function buildGrid(habit, weeks, withLabels) {
  var jsDay = new Date().getDay();
  var monOffset = (jsDay + 6) % 7;
  var total = weeks * 7;
  var startOffset = -((weeks - 1) * 7 + monOffset);
  var begin = habitStart(habit);
  var cells = [];
  var labels = withLabels ? [] : null;
  var todayIndex = -1;
  for (var i = 0; i < total; i++) {
    var off = startOffset + i;
    if (off === 0) todayIndex = i;
    if (off > 0) {
      cells.push(-1);
      if (labels) labels.push("");
    } else {
      var done = habit.history && habit.history[dateKey(off)] ? 1 : 0;
      cells.push(done);
      if (labels) labels.push(dayLabel(off, done, begin));
    }
  }
  return { cells: cells, todayIndex: todayIndex, labels: labels };
}

function buildWeekStrip(habit) {
  var cells = [];
  for (var off = -6; off <= 0; off++) {
    cells.push(habit.history && habit.history[dateKey(off)] ? 1 : 0);
  }
  return { cells: cells, todayIndex: 6 };
}

function calcStreak(habit) {
  var h = habit.history || {};
  var off = h[dateKey(0)] ? 0 : -1;
  var n = 0;
  while (h[dateKey(off)] && n < 365) {
    n++;
    off--;
  }
  return n;
}

function doneCount(habits) {
  var k = dateKey(0);
  var n = 0;
  for (var i = 0; i < habits.length; i++) {
    if (habits[i].history && habits[i].history[k]) n++;
  }
  return n;
}

/// "64% (4w)", counted only over days the habit existed. Today counts once it is done.
function rateText(habit) {
  var h = habit.history || {};
  var days = Math.min(28, 1 - habitStart(habit));
  var from = h[dateKey(0)] ? 0 : 1;
  if (days - from <= 0) return "New";
  var hit = 0;
  for (var i = from; i < days; i++) {
    if (h[dateKey(-i)]) hit++;
  }
  return Math.round((hit / (days - from)) * 100) + "% (" + (days === 28 ? "4w" : days + "d") + ")";
}

var COLORS = ["green", "amber", "purple", "blue", "red"];
var ICONS = ["checkmark.circle.fill", "book.fill", "figure.run", "leaf.fill", "drop.fill", "flame.fill"];
var ICON_NAMES = ["Check", "Book", "Run", "Leaf", "Drop", "Flame"];
var habitSeq = 0;

function nextHabitId() {
  return "h-" + Date.now() + "-" + (++habitSeq);
}

function resolveTargetIndex(hs, p) {
  if (!p) return -1;
  if (p.id) {
    for (var i = 0; i < hs.length; i++) {
      if (hs[i].id === p.id) return i;
    }
    return -1;
  }
  return (typeof p.index === "number" && hs[p.index]) ? p.index : -1;
}

function resolveDetailIndex(hs, state) {
  if (state.detailHabitId || typeof state.detailIndex === "number") {
    return resolveTargetIndex(hs, { id: state.detailHabitId, index: state.detailIndex });
  }
  return -1;
}

function saveAndSet(ctx, patch) {
  ctx.setState(patch);
  if (patch.habits) ctx.storage.set("habits", patch.habits);
  if (patch.viewMode) ctx.storage.set("viewMode", patch.viewMode);
}

function checkBtn(habit, index, isOn, size, offset) {
  return ui.button({
    label: "",
    icon: habit.name,
    style: "check",
    color: habit.color || "green",
    size: size || "md",
    active: isOn,
    a11yLabel: habit.name + (offset ? ", yesterday" : ", today"),
    actionId: "toggle_habit",
    payload: { id: habit.id, index: index, offset: offset || 0 }
  });
}

/// Ticks or unticks one day. `offset` is 0 for today, -1 for yesterday.
function toggleDay(ctx, index, offset) {
  var hs = ctx.state.habits.slice();
  var hist = Object.assign({}, hs[index].history || {});
  var k = dateKey(offset);
  if (hist[k]) delete hist[k];
  else hist[k] = 1;
  hs[index] = Object.assign({}, hs[index], { history: hist });
  saveAndSet(ctx, { habits: hs });
}

function draftIcon(s) {
  return s.draftIcon || ICONS[(s.habits || []).length % ICONS.length];
}

function addHabit(ctx, name, icon, color) {
  var hs = (ctx.state.habits || []).concat({ id: nextHabitId(), name: name, icon: icon, color: color, createdAt: dateKey(0), history: {} });
  saveAndSet(ctx, { habits: hs, adding: false, draftName: "", draftIcon: "", draftColor: COLORS[0], page: hs.length - 1, selected: hs.length - 1 });
}

function habitMenuItems(habit, index) {
  return [
    { label: "Rename Habit", icon: "pencil", actionId: "start_rename", payload: { id: habit.id, index: index } },
    { label: "Delete Habit…", icon: "trash", destructive: true, actionId: "request_delete_habit", payload: { id: habit.id, index: index } }
  ];
}

function deleteConfirmRow(habit, index) {
  return ui.hstack({ align: "center", spacing: 6 }, [
    ui.text("Delete \"" + habit.name + "\"?", { size: "xs", weight: "medium", color: "red", lines: 1 }),
    ui.spacer(),
    ui.button({ label: "Cancel", style: "subtle", size: "xs", actionId: "cancel_delete_habit" }),
    ui.button({ label: "Delete", style: "destructive", size: "xs", actionId: "confirm_delete_habit", payload: { id: habit.id, index: index } })
  ]);
}

definePlugin({
  initialState: {
    habits: [],
    viewMode: "cards",
    page: 0,
    selected: 0,
    detailIndex: null,
    detailHabitId: null,
    editingName: false,
    renameDraft: "",
    confirmDeleteId: null,
    adding: false,
    draftName: "",
    draftIcon: "",
    draftColor: "green"
  },

  onMount: function (ctx) {
    var savedHabits = ctx.storage.get("habits");
    var savedMode = ctx.storage.get("viewMode");
    var prefMode = ctx.preferences && ctx.preferences.viewMode;
    saveAndSet(ctx, {
      habits: Array.isArray(savedHabits) ? savedHabits : [],
      viewMode: savedMode || prefMode || "cards"
    });
  },

  renderCollapsed: function (s) {
    var hs = s.habits || [];
    if (!hs.length) return null;
    var done = doneCount(hs);
    var allDone = done === hs.length;
    return {
      left: ui.icon(allDone ? "checkmark.seal.fill" : "checkmark.circle", {
        color: allDone ? "green" : "primary",
        size: 12
      }),
      right: ui.text(done + "/" + hs.length, {
        size: "xs",
        mono: true,
        color: allDone ? "green" : "primary"
      }),
      priority: 55,
      accentColor: allDone ? "green" : "primary"
    };
  },

  renderCard: function (s) {
    var hs = s.habits || [];
    if (!hs.length) return ui.text("No habits yet", { size: "xs", color: "muted" });
    var mode = s.viewMode || "cards";
    var today = dateKey(0);

    if (mode === "list") {
      return ui.vstack({ align: "leading", spacing: 6 }, hs.slice(0, 4).map(function (h, i) {
        var isOn = Boolean(h.history && h.history[today]);
        return ui.hstack({ align: "center", spacing: 6 }, [
          ui.icon(h.icon || "checkmark.circle.fill", { color: h.color || "green", size: 12 }),
          ui.text(h.name, { size: "xs", color: isOn ? "secondary" : "primary", lines: 1 }),
          ui.spacer(),
          checkBtn(h, i, isOn, "xs")
        ]);
      }));
    }

    if (mode === "hero") {
      var selIdx = Math.max(0, Math.min(hs.length - 1, s.selected || 0));
      var sh = hs[selIdx];
      var sg = buildGrid(sh, 14, false);
      return ui.vstack({ align: "leading", spacing: 6 }, [
        ui.text(rateText(sh).split(" ")[0], { size: "xl", weight: "semibold", mono: true, color: "primary" }),
        ui.text(sh.name, { size: "xs", color: "muted", lines: 1 }),
        ui.heatmap(sg.cells, { rows: 7, color: sh.color || "green", cellSize: 7, spacing: 2, todayIndex: sg.todayIndex })
      ]);
    }

    var idx = Math.max(0, Math.min(hs.length - 1, s.page || 0));
    var h = hs[idx];
    var isOn = Boolean(h.history && h.history[today]);
    var g = buildGrid(h, 14, false);
    return ui.vstack({ align: "leading", spacing: 8 }, [
      ui.hstack({ align: "center", spacing: 6 }, [
        ui.icon(h.icon || "checkmark.circle.fill", { color: h.color || "green", size: 22, tiled: true }),
        ui.vstack({ align: "leading", spacing: 1 }, [
          ui.text(h.name, { size: "xs", weight: "semibold", color: "primary", lines: 1 }),
          ui.text(calcStreak(h) + " days", { size: "xs", mono: true, color: "muted", lines: 1 })
        ]),
        ui.spacer(),
        checkBtn(h, idx, isOn, "sm")
      ]),
      ui.heatmap(g.cells, { rows: 7, color: h.color || "green", cellSize: 7, spacing: 2, todayIndex: g.todayIndex })
    ]);
  },

  renderExpanded: function (s) {
    var hs = s.habits || [];
    var mode = s.viewMode || "cards";
    var today = dateKey(0);
    var done = doneCount(hs);
    var allDone = hs.length > 0 && done === hs.length;

    // On-demand Habit Detail view (26-week heatmap + inline rename + safe delete)
    var dIdx = resolveDetailIndex(hs, s);
    if (dIdx >= 0 && hs[dIdx]) {
      var dh = hs[dIdx];
      var dOn = Boolean(dh.history && dh.history[today]);
      var dg = buildGrid(dh, 26, true);
      var detailHeader;
      if (s.editingName) {
        detailHeader = ui.hstack({ align: "center", spacing: 8 }, [
          ui.button({ icon: "xmark", style: "icon_halo", a11yLabel: "Cancel rename", actionId: "cancel_rename" }),
          ui.icon(dh.icon || "checkmark.circle.fill", { color: dh.color || "green", size: 24, tiled: true }),
          ui.input({
            placeholder: "Habit name...",
            value: s.renameDraft || "",
            actionId: "rename_draft",
            submitActionId: "save_rename"
          }),
          ui.button({
            label: "Save",
            style: "primary",
            disabled: !(s.renameDraft || "").trim(),
            actionId: "save_rename"
          })
        ]);
      } else {
        detailHeader = ui.hstack({ align: "center", spacing: 8 }, [
          ui.button({ icon: "chevron.left", style: "icon_halo", a11yLabel: "Back to habits", actionId: "close_detail" }),
          ui.icon(dh.icon || "checkmark.circle.fill", { color: dh.color || "green", size: 24, tiled: true }),
          ui.text(dh.name, { size: "sm", weight: "semibold", color: "primary", lines: 1 }),
          ui.text("· " + rateText(dh), { size: "xs", mono: true, color: "muted", lines: 1 }),
          ui.spacer(),
          ui.button({
            icon: "ellipsis",
            style: "icon_halo",
            a11yLabel: "Habit options",
            menuItems: habitMenuItems(dh, dIdx)
          })
        ]);
      }
      var detailParts = [detailHeader];
      if (s.confirmDeleteId === dh.id) {
        detailParts.push(deleteConfirmRow(dh, dIdx));
      }
      detailParts.push(
        ui.heatmap(dg.cells, { rows: 7, color: dh.color || "green", cellSize: 10, spacing: 2.5, todayIndex: dg.todayIndex, cellLabels: dg.labels }),
        ui.hstack({ align: "center", spacing: 8 }, [
          ui.text(calcStreak(dh) + "-day streak", { size: "xs", mono: true, color: "secondary", lines: 1 }),
          ui.spacer(),
          ui.text("Yesterday", { size: "xs", color: "muted", lines: 1 }),
          checkBtn(dh, dIdx, Boolean(dh.history && dh.history[dateKey(-1)]), "md", -1),
          ui.text("Today", { size: "xs", color: "primary", lines: 1 }),
          checkBtn(dh, dIdx, dOn, "md")
        ])
      );
      return ui.vstack({ align: "leading", spacing: 10 }, detailParts);
    }

    if (!hs.length) {
      return ui.vstack({ align: "leading", spacing: 10 }, [
        ui.text("Pick your first habit", { size: "md", weight: "semibold", color: "primary" }),
        ui.hstack({ align: "center", spacing: 6 }, STARTERS.map(function (x, i) {
          return ui.button({ label: x.label, style: "chip", color: x.color, a11yLabel: "Add " + x.name, actionId: "add_starter", payload: { index: i } });
        })),
        ui.hstack({ align: "center", spacing: 8 }, [
          ui.input({ placeholder: "Or type your own...", value: s.draftName || "", actionId: "draft_change", submitActionId: "add_habit" }),
          ui.button({ label: "Add", style: "primary", disabled: !(s.draftName || "").trim(), actionId: "add_habit" })
        ])
      ]);
    }

    var cardsBtn = ui.button({ icon: "square.grid.2x2", style: "icon_halo", active: mode === "cards", a11yLabel: "Cards view", actionId: "set_mode", payload: { mode: "cards" } });
    var listBtn = ui.button({ icon: "list.bullet", style: "icon_halo", active: mode === "list", a11yLabel: "List view", actionId: "set_mode", payload: { mode: "list" } });
    var addBtn = ui.button({ icon: s.adding ? "xmark" : "plus", style: "icon_halo", active: Boolean(s.adding), a11yLabel: s.adding ? "Close add habit" : "New habit", actionId: "toggle_add" });

    var header = s.adding
      ? ui.hstack({ align: "center", spacing: 6 }, [
          ui.text("Habits", { size: "md", weight: "semibold", color: "primary" }),
          ui.text(done + "/" + hs.length + (allDone ? " · All done" : ""), { size: "xs", mono: true, color: allDone ? "green" : "muted" }),
          ui.spacer(),
          addBtn,
          cardsBtn,
          listBtn
        ])
      : ui.hoverRow({
          spacing: 6,
          content: [
            ui.text("Habits", { size: "md", weight: "semibold", color: "primary" }),
            ui.text(done + "/" + hs.length + (allDone ? " · All done" : ""), { size: "xs", mono: true, color: allDone ? "green" : "muted" })
          ],
          trailing: ui.hstack({ align: "center", spacing: 6 }, [cardsBtn, listBtn]),
          actions: [addBtn, cardsBtn, listBtn]
        });

    var rows = [header];

    if (s.adding) {
      rows.push(ui.hstack({ align: "center", spacing: 6 }, [
        ui.input({
          placeholder: "New habit name...",
          value: s.draftName || "",
          actionId: "draft_change",
          submitActionId: "add_habit"
        }),
        ui.button({ label: "Add", style: "primary", disabled: !(s.draftName || "").trim(), actionId: "add_habit" })
      ]));
      var icon = draftIcon(s);
      rows.push(ui.hstack({ align: "center", spacing: 4 }, ICONS.map(function (name, i) {
        return ui.button({ icon: name, style: "icon_halo", active: name === icon, color: name === icon ? s.draftColor : undefined, a11yLabel: ICON_NAMES[i] + " icon", actionId: "pick_icon", payload: { icon: name } });
      }).concat([ui.spacer()], COLORS.map(function (c) {
        return ui.button({ icon: c === s.draftColor ? "checkmark.circle.fill" : "circle.fill", style: "icon_halo", active: true, color: c, a11yLabel: c.charAt(0).toUpperCase() + c.slice(1) + " color", actionId: "pick_color", payload: { color: c } });
      }))));
    }

    if (mode === "list") {
      for (var i = 0; i < hs.length; i++) {
        var item = hs[i];
        var itemOn = Boolean(item.history && item.history[today]);
        var wk = buildWeekStrip(item);
        rows.push(ui.hoverRow({
          spacing: 8,
          tapActionId: "open_detail",
          tapPayload: { id: item.id, index: i },
          contextMenu: habitMenuItems(item, i),
          content: [
            ui.icon(item.icon || "checkmark.circle.fill", { color: item.color || "green", size: 28, tiled: true }),
            ui.vstack({ align: "leading", spacing: 1 }, [
              ui.text(item.name, { size: "sm", weight: "medium", color: "primary", lines: 1 }),
              ui.text(calcStreak(item) + "-day streak", { size: "xs", mono: true, color: "muted", lines: 1 })
            ])
          ],
          trailing: ui.hstack({ align: "center", spacing: 8 }, [
            ui.heatmap(wk.cells, { rows: 1, color: item.color || "green", cellSize: 10, spacing: 3, todayIndex: wk.todayIndex }),
            checkBtn(item, i, itemOn, "md")
          ]),
          actions: [
            ui.heatmap(wk.cells, { rows: 1, color: item.color || "green", cellSize: 10, spacing: 3, todayIndex: wk.todayIndex }),
            checkBtn(item, i, itemOn, "md")
          ]
        }));
        if (s.confirmDeleteId === item.id) {
          rows.push(deleteConfirmRow(item, i));
        }
      }
      return ui.vstack({ align: "leading", spacing: 4 }, rows);
    }

    if (mode === "hero") {
      var selIdx = Math.max(0, Math.min(hs.length - 1, s.selected || 0));
      var sh = hs[selIdx];
      var shOn = Boolean(sh.history && sh.history[today]);
      var sg = buildGrid(sh, 26, true);
      rows.push(ui.hstack({ align: "center", spacing: 8 }, [
        ui.icon(sh.icon || "checkmark.circle.fill", { color: sh.color || "green", size: 28, tiled: true }),
        ui.vstack({ align: "leading", spacing: 1 }, [
          ui.text(sh.name, { size: "sm", weight: "semibold", color: "primary", lines: 1 }),
          ui.text(calcStreak(sh) + "-day streak · " + rateText(sh), { size: "xs", mono: true, color: "muted", lines: 1 })
        ]),
        ui.spacer(),
        checkBtn(sh, selIdx, shOn, "md")
      ]));
      rows.push(ui.heatmap(sg.cells, { rows: 7, color: sh.color || "green", cellSize: 10, spacing: 2.5, todayIndex: sg.todayIndex, cellLabels: sg.labels }));
      rows.push(ui.hstack({ align: "center", spacing: 6 }, hs.slice(0, 5).map(function (x, i) {
        return ui.button({
          label: x.name.split(" ")[0],
          style: "chip",
          color: x.color || "green",
          active: i === selIdx,
          actionId: "select_habit",
          payload: { index: i }
        });
      })));
      return ui.vstack({ align: "leading", spacing: 10 }, rows);
    }

    var page = Math.max(0, Math.min(hs.length - 1, s.page || 0));
    var h = hs[page];
    var isOn = Boolean(h.history && h.history[today]);
    var g = buildGrid(h, 26, true);
    var dotColors = hs.map(function (x) {
      return x.history && x.history[today] ? (x.color || "green") : null;
    });
    rows.push(ui.hoverRow({
      spacing: 10,
      tapActionId: "open_detail",
      tapPayload: { id: h.id, index: page },
      contextMenu: habitMenuItems(h, page),
      content: [
        ui.icon(h.icon || "checkmark.circle.fill", { color: h.color || "green", size: 30, tiled: true }),
        ui.vstack({ align: "leading", spacing: 1 }, [
          ui.text(h.name, { size: "sm", weight: "semibold", color: "primary", lines: 1 }),
          ui.text(calcStreak(h) + "-day streak", { size: "xs", mono: true, color: "muted", lines: 1 })
        ])
      ],
      trailing: checkBtn(h, page, isOn, "md"),
      actions: [checkBtn(h, page, isOn, "md")]
    }));
    if (s.confirmDeleteId === h.id) {
      rows.push(deleteConfirmRow(h, page));
    }
    rows.push(ui.heatmap(g.cells, { rows: 7, color: h.color || "green", cellSize: 10, spacing: 2.5, todayIndex: g.todayIndex, cellLabels: g.labels }));
    rows.push(ui.hstack({ align: "center", spacing: 8 }, [
      ui.spacer(),
      ui.pager(hs.length, page, { dotColors: dotColors, actionId: "jump_habit" }),
      ui.spacer()
    ]));
    return ui.vstack({ align: "leading", spacing: 8 }, rows);
  },

  onAction: function (id, p, ctx) {
    var hs = (ctx.state.habits || []).slice();
    if (id === "set_mode" && p && p.mode) {
      saveAndSet(ctx, { viewMode: p.mode, detailIndex: null, detailHabitId: null, editingName: false, confirmDeleteId: null });
      return;
    }
    if (id === "open_detail" && p) {
      var openIdx = resolveTargetIndex(hs, p);
      if (openIdx >= 0 && hs[openIdx]) {
        ctx.setState({ detailIndex: openIdx, detailHabitId: hs[openIdx].id, editingName: false, confirmDeleteId: null, renameDraft: hs[openIdx].name });
      }
      return;
    }
    if (id === "close_detail") {
      ctx.setState({ detailIndex: null, detailHabitId: null, editingName: false, confirmDeleteId: null, renameDraft: "" });
      return;
    }
    if (id === "start_rename") {
      var idx = p && (p.id || typeof p.index === "number") ? resolveTargetIndex(hs, p) : resolveDetailIndex(hs, ctx.state);
      if (idx >= 0 && hs[idx]) {
        ctx.setState({ detailIndex: idx, detailHabitId: hs[idx].id, editingName: true, confirmDeleteId: null, renameDraft: hs[idx].name });
      }
      return;
    }
    if (id === "cancel_rename") {
      ctx.setState({ editingName: false, renameDraft: "" });
      return;
    }
    if (id === "rename_draft" && p && typeof p.value === "string") {
      ctx.setState({ renameDraft: p.value });
      return;
    }
    if (id === "save_rename") {
      var rIdx = resolveDetailIndex(hs, ctx.state);
      var nextName = String((p && p.value) || ctx.state.renameDraft || "").trim();
      if (rIdx >= 0 && hs[rIdx] && nextName) {
        hs[rIdx] = Object.assign({}, hs[rIdx], { name: nextName });
        saveAndSet(ctx, { habits: hs, editingName: false, renameDraft: "" });
      }
      return;
    }
    if (id === "request_delete_habit" && p) {
      var reqIdx = resolveTargetIndex(hs, p);
      if (reqIdx >= 0 && hs[reqIdx]) {
        ctx.setState({ confirmDeleteId: hs[reqIdx].id, editingName: false });
      }
      return;
    }
    if (id === "cancel_delete_habit") {
      ctx.setState({ confirmDeleteId: null });
      return;
    }
    if ((id === "confirm_delete_habit" || id === "delete_habit") && p) {
      var delIdx = resolveTargetIndex(hs, p);
      if (delIdx >= 0) {
        hs.splice(delIdx, 1);
        var nextPage = Math.max(0, Math.min(hs.length - 1, ctx.state.page || 0));
        saveAndSet(ctx, { habits: hs, detailIndex: null, detailHabitId: null, editingName: false, confirmDeleteId: null, page: nextPage, selected: nextPage });
      }
      return;
    }
    if (id === "prev_habit" && hs.length) {
      ctx.setState({ page: ((ctx.state.page || 0) - 1 + hs.length) % hs.length });
      return;
    }
    if (id === "next_habit" && hs.length) {
      ctx.setState({ page: ((ctx.state.page || 0) + 1) % hs.length });
      return;
    }
    if ((id === "jump_habit" || id === "select_habit") && p && typeof p.index === "number") {
      ctx.setState(id === "jump_habit" ? { page: p.index } : { selected: p.index });
      return;
    }
    if (id === "toggle_habit" && p) {
      var tIdx = resolveTargetIndex(hs, p);
      if (tIdx >= 0) toggleDay(ctx, tIdx, p.offset === -1 ? -1 : 0);
      return;
    }
    if (id === "toggle_add") {
      ctx.setState({ adding: !ctx.state.adding, draftName: "", draftIcon: "" });
      return;
    }
    if (id === "pick_icon" && p && ICONS.indexOf(p.icon) !== -1) {
      ctx.setState({ draftIcon: p.icon });
      return;
    }
    if (id === "pick_color" && p && COLORS.indexOf(p.color) !== -1) {
      ctx.setState({ draftColor: p.color });
      return;
    }
    if (id === "add_starter" && p && STARTERS[p.index]) {
      addHabit(ctx, STARTERS[p.index].name, STARTERS[p.index].icon, STARTERS[p.index].color);
      return;
    }
    if (id === "draft_change" && p && typeof p.value === "string") {
      ctx.setState({ draftName: p.value });
      return;
    }
    if (id === "add_habit") {
      var name = String((p && p.value) || ctx.state.draftName || "").trim();
      if (name) addHabit(ctx, name, draftIcon(ctx.state), ctx.state.draftColor);
      return;
    }
    if (id === "preferences_changed") {
      var prefMode = ctx.preferences && ctx.preferences.viewMode;
      if (prefMode) saveAndSet(ctx, { viewMode: prefMode });
    }
  },

  onKeyDown: function (key, ctx) {
    var s = ctx.state;
    var hs = s.habits || [];
    var mode = s.viewMode || "cards";
    var open = resolveDetailIndex(hs, s);
    // Keys only ever act on the one habit that is on screen. The list shows several, so it takes none.
    if (!hs.length || (open < 0 && mode === "list")) return false;
    var field = mode === "hero" ? "selected" : "page";
    var shown = Math.max(0, Math.min(hs.length - 1, s[field] || 0));
    if (open < 0 && (key === "arrowLeft" || key === "arrowRight")) {
      var patch = {};
      patch[field] = (shown + (key === "arrowRight" ? 1 : -1) + hs.length) % hs.length;
      ctx.setState(patch);
      return true;
    }
    if (key === "space" || key === "enter") {
      toggleDay(ctx, open >= 0 ? open : shown, 0);
      return true;
    }
    return false;
  },

  onMCP: function (name, args, ctx) {
    if (name !== "log_habit") return { ok: false, error: "Unknown tool" };
    var query = String((args && args.name) || "").trim().toLowerCase();
    if (!query) return { ok: false, error: "Say which habit: pass its name" };
    var hs = (ctx.state.habits || []).slice();
    var k = dateKey(0);
    for (var i = 0; i < hs.length; i++) {
      if (hs[i].name.toLowerCase().indexOf(query) !== -1) {
        var target = Object.assign({}, hs[i]);
        var hist = Object.assign({}, target.history || {});
        hist[k] = 1;
        target.history = hist;
        hs[i] = target;
        saveAndSet(ctx, { habits: hs });
        return { ok: true, habit: target.name, done: true };
      }
    }
    return { ok: false, error: "Habit not found" };
  }
});
