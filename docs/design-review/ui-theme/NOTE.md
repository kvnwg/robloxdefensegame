# UI theme pass: review notes (2026-12-14)

Plan: `PLAN.md`. Desktop is 1450x772 in Studio; phone is the iPhone 17 Pro in the Device emulator (landscape, 750x381 viewport).

## Round 1 (`r1_*`)
- **Daily** (`r1_daily`): the template, fine.
- **Shop** (`r1_shop_dark_test_buttons`): the TEST buttons were near-black on near-black rows and hard to see. Raised buttons are now Blue / Neutral / Green across Shop, Dice, Boosts and Photo mode.
- **Dice, Quests, Boosts:** fine. Boosts' disabled USE is now Neutral grey.
  - Possible later: a drawn die per rarity instead of the shared star icon.
- **Lucky Spin** (`r1_spin_flat_wheel`): a flat black disc. Rebuilt as a casino wheel:
  - 8 saturated wedges drawn from thin spokes, with white dividers.
  - A dark rim with 16 blinking bulbs and a gold inner line.
  - A prize icon and amount on each wedge, a red diamond pointer and a gold hub (`Data.UI.Spin`).
- **Index:** tier tags on every tile.
- **Rebirth:** the reward side is green and Rebirth Stats is violet.
- **Run HUD** (`r1_run_hud`): glossy BAG / BUILD / ODDS / FOCUS blocks with break-out icons, and the tier line under the roll result.
- **Game over** (`r1_gameover_old`): old box. Rebuilt as a themed card: DEFEATED / WORLD CLEARED header, PLAY AGAIN, CONTINUE and LOBBY (`r2_gameover_card`).

## Round 2 (`r2_*`)
- **Settings** (`r2_settings_gear`): the emoji fallback crashed it (`ImageTransparency` on a TextLabel). Two fixes:
  - `UIKit.icon` now maps image properties onto text properties.
  - The gear is a real glossy 3D gear: free Creator Store decal 109355848827921, picked from 16 candidates because it matches the icon pack's gloss and outline.
- **Spin** (`r2_spin_wheel`): the amounts crowded the hub. They now sit along the rim and the icons sit mid-wedge (`final_spin`).
- **Wave banner** (`r2_wave_banner_overlap`): an old navy box over the roll slot. It is now boxless (`final_wave_banner`):
  - A blue "GET READY" ribbon (red "BOSS WAVE" on boss waves), tilted -3°.
  - A huge gold "WAVE N" with a 6 px ink outline.
  - It sits at 45% screen height, below the roll slot.
- **Hotbar** (`r2_hotbar`, `r2_hotbar_drag`): DPS is rounded (whole numbers from 10).

## Round 3 (phone)
- **Daily, Shop:** `phone_daily`, `phone_shop` fit with room to spare.
- **Spin** (`r3_phone_spin_pointer_overlap`): the wheel was placed by percentage, so on the short phone window its pointer hit the subtitle. It is now anchored in pixels below the subtitle (`final_phone_spin`).

## Still to theme
- Augment picker, build tray, lobby walk-up cards, revive overlay, start screen, PLAY menu internals, upgrade tree header, toasts.
