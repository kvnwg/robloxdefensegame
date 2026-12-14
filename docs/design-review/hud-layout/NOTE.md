# HUD layout, roll ticker, Luck badges, rebirth steps (2026-12-14)

User requests: move the wave card left (right of the Roblox buttons), move the roll slot up, add a ticker
with a ticking sound before each result, fix the Luck badge covering the ticker, and make rebirths easier.

- `01-desktop-hud-platform.jpg`: desktop. The wave card and AUTO WAVE sit top-left, right of the Roblox menu buttons.
  A Stilt Platform holds three mortars, which used to be ground-only.
- `02-phone-before-toast-fix.jpg`: iPhone 17 Pro. The roll slot is pushed right of the wave card, and an
  "+1 Index entry!" toast covered its item name.
- `03-phone-after-toast-fix.jpg`: the toast stack now drops below the slot when they would overlap
  (`UI.Toasts.SlotHalfWidth/SlotGap/SlotMemory`). On desktop they never meet, so nothing changes there.
- `04-rebirth-wave-50.jpg`: the first rebirth needs wave 50 (D14), shown in gold with a "Wave 0/50" bar.
- `05-ticker-frames.jpg`: 0.1 s frames of Auto Roll. Items flick past (with a rare tease), then the result lands and holds.
- `06-badge-then-ticker.jpg`: an X2 badge lands in the slot. When the next roll starts it slides left, and the
  ticker plays beside it (before the fix it played behind the badge). X3 lands, then Log Hut, and the badges fly in.

Sound: the first tick (W18_Wheel_Tick) is 90% energy under 800 Hz, and its pitch slid from 1.18 down to 0.92,
which the user heard as whining. It was replaced by a crisp single click (asset 137727855471828; energy
low/mid/high 27/44/29%, one transient, short tail, measured with AudioAnalyzer) at a steady pitch.
