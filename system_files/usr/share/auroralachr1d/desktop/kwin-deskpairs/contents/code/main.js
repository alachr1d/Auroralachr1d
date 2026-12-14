const L = 0, R = 1;
const apps = [
  { re: /fmpnliohjhemenmnlpbfagaolkdacoja/, pair: true },
  { re: /^(google-chrome|com\.google\.Chrome)$/, pair: true },
  { re: /konsole/, pair: true },
  { re: /firefox/, side: L },
  { re: /[Tt]hunderbird/, side: R },
  { re: /filelight/, side: L },
  { re: /dolphin/, pair: true },
  { re: /^WinBox$/, side: L },
  { re: /[Ww]ireshark/, side: R },
  { re: /[Bb]azaar/, side: L },
  { re: /systemsettings/, side: R },
  { re: /[Rr]emmina/, side: R },
  { re: /virt-manager/, side: L, nomax: true },
];
function screens() { return workspace.screens.slice().sort((a, b) => a.geometry.x - b.geometry.x); }
function find(w) { for (const a of apps) if (a.re.test(w.resourceClass)) return a; return null; }
function isRC(w) { return /konsole/.test(w.resourceClass) && /Remote Control/.test(w.caption); }
function toRC(w) { const s = screens(); w.desktops = [workspace.desktops[5]]; if (s.length > 1) workspace.sendClientToScreen(w, s[L]); }
function place(w) {
  if (!w.normalWindow) return;
  if (/konsole/.test(w.resourceClass)) w.captionChanged.connect(() => { if (isRC(w) && w.desktops[0] !== workspace.desktops[5]) toRC(w); });
  if (isRC(w)) { toRC(w); return; }
  const s = screens(); if (s.length < 2) return;
  const a = find(w); if (!a) return;
  let side = a.side;
  if (a.pair) {
    const d = w.desktops[0];
    const leftTaken = workspace.windowList().some(o => o !== w && o.normalWindow && !isRC(o) && find(o) === a &&
      (!d || o.desktops.indexOf(d) >= 0) && o.output === s[L]);
    side = leftTaken ? R : L;
  }
  workspace.sendClientToScreen(w, s[side]);
  if (!a.nomax) w.setMaximize(true, true);
}
workspace.windowAdded.connect(place);
