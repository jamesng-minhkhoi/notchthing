// Plugin glyphs from apps/web/src/components/plugins/PluginGlyphs.tsx (16-unit stroke).
const GLYPHS = {
  music: '<path d="M6 12V3.6L13 2v8.4"/><circle cx="4" cy="12" r="2"/><circle cx="11" cy="10.4" r="2"/>',
  timer: '<circle cx="8" cy="9" r="5.2"/><path d="M8 6.4V9M6.4 1.8h3.2"/>',
  spark: '<path d="M8 1.8l1.5 4.2 4.2 1.5-4.2 1.5L8 13.2 6.5 9 2.3 7.5 6.5 6z"/>',
  tray: '<path d="M2.5 9.5v3a1 1 0 0 0 1 1h9a1 1 0 0 0 1-1v-3"/><path d="M8 2.2v7M5.2 6.6 8 9.4l2.8-2.8"/>',
  note: '<rect x="3" y="2" width="10" height="12" rx="2.2"/><path d="M5.6 5.8h4.8M5.6 8.4h4.8M5.6 11h2.6"/>',
  globe: '<circle cx="8" cy="8" r="6"/><path d="M2 8h12M8 2c1.8 1.7 2.6 3.7 2.6 6S9.8 12.3 8 14C6.2 12.3 5.4 10.3 5.4 8S6.2 3.7 8 2z"/>',
  habit: '<circle cx="8" cy="8" r="6"/><path d="m5.4 8.1 1.8 1.8 3.5-3.6"/>',
  wave: '<path d="M2 8h1.5M5 5v6M8 3v10M11 5.5v5M14 8h-.5"/>',
  plus: '<path d="M8 3v10M3 8h10"/>',
  grid: '<rect x="2.5" y="2.5" width="4.5" height="4.5" rx="1"/><rect x="9" y="2.5" width="4.5" height="4.5" rx="1"/><rect x="2.5" y="9" width="4.5" height="4.5" rx="1"/><rect x="9" y="9" width="4.5" height="4.5" rx="1"/>',
  sparkles: '<path d="M6.5 3.5l1.1 3.1 3.1 1.1-3.1 1.1-1.1 3.1-1.1-3.1-3.1-1.1 3.1-1.1z"/><path d="M12 1.8l.5 1.4 1.4.5-1.4.5-.5 1.4-.5-1.4-1.4-.5 1.4-.5z"/>',
  play: '<path d="M5 3.2v9.6L12.6 8z" fill="currentColor"/>',
  back: '<path d="M12 3.5v9L6 8zM4 3.5v9"/>',
  fwd: '<path d="M4 3.5v9L10 8zM12 3.5v9"/>',
};
document.querySelectorAll("[data-g]").forEach((el) => {
  const size = el.dataset.size || 13;
  el.innerHTML = `<svg class="gl" viewBox="0 0 16 16" style="width:${size}px;height:${size}px">${GLYPHS[el.dataset.g]}</svg>`;
  el.style.display = "inline-flex";
  if (el.dataset.c) el.style.color = el.dataset.c;
});
// Heatmaps: deterministic pseudo-random intensity so renders are stable.
document.querySelectorAll("[data-heat]").forEach((el) => {
  const [cols, rows] = el.dataset.heat.split("x").map(Number);
  const color = el.dataset.color || "48,209,88";
  let seed = Number(el.dataset.seed || 7);
  const rnd = () => ((seed = (seed * 9301 + 49297) % 233280) / 233280);
  el.style.cssText += `display:grid;grid-template-columns:repeat(${cols},1fr);gap:2px;`;
  for (let i = 0; i < cols * rows; i++) {
    const c = i % cols, r = rnd() + c / cols * .35;
    const a = r < .45 ? .07 : r < .7 ? .3 : r < .95 ? .6 : 1;
    el.insertAdjacentHTML("beforeend", `<i style="aspect-ratio:1;border-radius:2px;background:rgba(${color},${a})"></i>`);
  }
});
