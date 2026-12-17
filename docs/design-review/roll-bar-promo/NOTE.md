# Roll bar: FOCUS removed, KEEP ROLLING pops up (2026-12-17)

Three asks from the user's playtest, in order:

1. "i dont know what i clicked but it's full screen on the roll and i can't get out of it"
2. "just remove the focus button"
3. "keep rolling sale promo shouldn't be on the screen permanetnly. it can pop up sometimes, with an X on the top right to remove it"

## 1. The stuck screen

`before-stuck-focus-desktop.jpg` is the user's screen: dim, blurred, a big X5 badge in the centre, no buttons.

What happened, read from the live client:

- FOCUS mode was on (RollUI attribute `Focus`). FOCUS turned off every other ScreenGui, ProgressUI included.
- The gold KEEP ROLLING tag on the "Rolling resumes ..." pill stays clickable in FOCUS (it rides on the roll bar). Pressing it opened the SHOP, which lives in ProgressUI, so it was invisible.
- The SHOP frame is tracked as a menu without its ScreenGui (`UIKit.trackMenu`), so it still counted as open: `MenuOpen` went true, the view blurred, and the roll bar slid off the bottom, taking the FOCUS button, the only way out, with it.

I closed the hidden SHOP from the console to free the user's game. Then I fixed it so a menu paused FOCUS and showed on top, and checked that on desktop and phone. The user then asked for the button to go, so that fix went too.

## 2. FOCUS removed

`RollController` has no FOCUS button or FOCUS mode now. `RevealController`'s focus code and `RP.Focus` stay but are unused (the `Focus` attribute is never set).

- **Round 1, phone** (`round1-phone-no-focus.jpg`): the band reads ODDS, TURRETS, EQUIP BEST, STRUCTURES. Without FOCUS mirroring ODDS, the dark band ran on empty past STRUCTURES, which looked lopsided (worse on desktop).
- **Fix:** the band's fade now starts at 0.8 and ends at 0.92 (it was 0.86 to 1), so it stops just past STRUCTURES (`round3-desktop-promo.jpg`, `round3-phone-promo.jpg`).

## 3. KEEP ROLLING pops up now and then

The pill's status text ("Rolling resumes next wave" / "in Ns" / "at wave N") stays in every break. The gold KEEP ROLLING tag only pops up sometimes (`Data.UI.RollGate.Status.Promo`):

| Setting | Value | Meaning |
|---|---|---|
| FirstDelay | 40 s | after joining, before it can first pop up |
| Every | 210 s | from one pop-up to the next |
| ShowSeconds | 14 s | it tucks itself away after this, or when the break ends |
| AfterClose | 600 s | it stays away this long after its X |

It pops in with a Back bounce (0.28 s) and shrinks away (0.14 s). The red X at its top right (`PromoClose`) is a small red square, like every window's X (Theme.Close colours, lip gradient). It is 24 units, about 17 px on an iPhone 17 Pro. Its tap target is 30 units, at least 44 px on touch screens.

Critique rounds:

- **Round 1, phone** (`round1-phone-promo-x-too-small.jpg`): at 18 units the X was about 11 px on the phone and read as a red dot. Made it 24 units, with a 2.5 outline and a 2 text stroke.
- **Round 2, desktop** (`round2-desktop-x-covers-g.jpg`): the X read clearly but covered the G of ROLLING. Moved its centre to 7 right and 3 above the tag's corner, so it sits on the corner like a badge and pokes out of the pill.
- **Round 3** (`round3-desktop-promo.jpg`, `round3-phone-promo.jpg`): KEEP ROLLING reads whole, and the X is clear on both screens.
- **After the X** (`round3-desktop-after-x.jpg`): the pill is just the status text.

Checked in Studio:

- **Desktop, mouse:** the tag popped up 36–45 s after joining, in the first break after the First Round Buff. Clicking the X hid the tag at once, without opening the SHOP, and 16 s later it was still away.
- **Phone, iPhone 17 Pro sim, via keyboard selection:** tapping the tag opened the SHOP; after closing it, the tag stayed away. The next pop-up came 210.1 s after the first and hid itself at 224.4 s (14.3 s). The pill showed the whole time.

Not checked: a gamepad (the pill is `Selectable` only while the tag is up; the X can be picked by selection too).
