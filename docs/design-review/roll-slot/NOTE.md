# Roll slot stays centred: Studio check (2026-12-17)

FIXES line: "in certain scenarios, the rolled it apepars top left of the centre and is cut off by the top of the screen".
Desktop is the Studio play window at 1450 x 772; phone is the iPhone 17 Pro in the Device emulator, landscape,
750 x 381 viewport. Solo Grasslands runs with Auto Roll on.

## What was still wrong after the 2026-12-16 fix

The src fix of 2026-12-16 (content anchored on its centre, `popTo`, `applyHome`) was synced into Studio and is right,
but the result still showed up and left of the slot now and then. It happened about once in every 4 to 6 screenshots
when the Index was open during a wave, less often with nothing open:

- `before-1-offcentre-thornring.jpg`: the gem and model centred on the slot's top-left corner, cut off by the top of
  the screen, while the odds, name and tier line sat where they belong.
- `before-2-offcentre-nodiscard.jpg`: the same with no bag-full delete involved.
- `before-3-offcentre-scale1-puff-centred.jpg`: the pop scale held at 1 by hand, and the grey bag-full puff (which
  hangs off the anchor, not off the gem) sat correctly in the centre while the gem and model were half a slot up and
  left. So it was neither the bloom scale nor the slot position.

**Cause.** Inside the slot's content, the `Float` frame (holding the glow, backing, gem, model rack and flash) was built
with the default top-left anchor. The first `UIKit.punch` on it runs `UIKit.centerPivot`, which turns it into a
centre-anchored frame and from then on rewrites every Position write through a `Position` changed handler. The slot's
bob wrote `UDim2.fromOffset(0, bob)` every frame, and the handler corrected it to `{0.5, 0}, {0.5, bob}`. That
correction can run deferred. On a frame drawn between the two writes (more likely under load, like the Index's 26
model tiles), the Float stood centred on the content's top-left corner: half a slot (64 px) up and left, cut off at the
top. The odds, name and tier line are outside the Float, so they stayed put, as in the screenshots. A render-step
logger never caught it, because by the time it read the frame the handler had already fixed it.

**Fix** (`RevealController`): `Float` is built centre-anchored at `(0.5, 0.5)`, and the bob writes
`UDim2.new(0.5, 0, 0.5, bob)`. `centerPivot` then sees an already centred frame and installs no handler, so there is no
second write to miss.

## Checks after the fix (TESTING "Roll slot stays centred")

A render-step check counted every frame whose Float wasn't centre-anchored at `(0.5, 0.5)`: **0 bad of 412 frames**
on desktop with the Index open, **0 bad of 2,160 frames** on the phone.

| Step | Desktop | Phone |
|---|---|---|
| 1. Auto Roll | 10 of 10 screenshots centred with the Index open in a night wave (`after-desktop-1..3`), where before about 1 in 5 was off | `after-phone-1..2`: on screen, right of the wave card |
| 2. Skip below 1 in 100 | quick results full size in the slot (`after-desktop-step2-6-...`) | `after-phone-step2-6-...` |
| 3. Luck chain | x2 x3 x5 row centred with the slot (`...chain-x2-x3-x5`); badge beside the ticker (`...badge-beside-ticker`); a new badge lands in the centre (`...new-badge-centred`); a chain set with no event (the rejoin / missed-event path) rebuilds the row, centred together with the empty slot waiting for the item (`...row-rebuilt`) | `after-phone-step3-chain`, `...badge-beside-ticker` |
| 4. Rare pull | DEBUG ForcePull 1000: cutscene, then the next result at the top centre, full size (`...step4-next-result`) | `after-phone-step4-cutscene`, `...next-result` |
| 5. Full bag | "BAG FULL · DELETED": the puff and the label sit on the slot's centre (`...step5-bagfull-deleted`); an older item deleted shows its line under the new one | `after-phone-step5-older-deleted` |
| 6. Double Roll | the twin card right of the slot, clear of the top-right HUD (`...step2-6-...`) | the twin clears Claim and Lucky Spin, just |
| 7. Notes | none left off-centre | none left off-centre |

## Notes for later (not this line)

- On phones the slot sits about 115 px right of the screen centre on purpose (D15 `AvoidLeft`: the wave card is wide
  there). That is the designed spot, not the bug.
- On phones, the toast stack drops below the slot and can cover the "<name> deleted (bag full)" caption under it
  (`after-phone-step5-older-deleted.jpg`).
- A desynced badge row (server chain 1, client row more) is only rebuilt after a 1.5 s gap with no result
  (`RollPresentation.Badges.ReconcileAfter`); with Auto Roll results less than 1.5 s apart it waits for a pause. That only happens if
  an event is lost: a respawn and a rejoin rebuild from `LuckChain` on their own.
- Under the phone emulator, mouse clicks don't reach GUI buttons, so the Daily Rewards window was hidden from a script.
