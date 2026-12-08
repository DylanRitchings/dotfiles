// Lists the real menu bar extras, one per line: "<AppleScript ref>|<name>".
// macOS 27 draws them inside MenuBarAgent (some wrapped in groups), under sketchybar.
// The ref is relative to `menu bar 1 of process "MenuBarAgent"`.
function label(el, fallback) {
  for (const k of ['description', 'title', 'name']) {
    try {
      const v = el[k]();
      if (v && v !== 'missing value') return String(v).replace(/[|"'\\\n]/g, '');
    } catch (e) {}
  }
  return fallback;
}

function run() {
  const bar = Application('System Events').processes.byName('MenuBarAgent').menuBars[0];
  const out = [];
  bar.uiElements().forEach((el, g) => {
    let kids = [];
    try { kids = el.uiElements(); } catch (e) {}
    if (kids.length === 0) out.push(`UI element ${g + 1}|${label(el, `Item ${g + 1}`)}`);
    kids.forEach((k, i) => out.push(`UI element ${i + 1} of UI element ${g + 1}|${label(k, `Item ${g + 1}.${i + 1}`)}`));
  });
  return out.join('\n');
}
