# Loading screen, start screen and PLAY menu revamp (user request 2026-12-14)

> "the ui for loading in, when u click play. the start solo run image when u first load in. it all needs to be
> revamped, add images and icons wherever u can, add satisfying animations haptics and sounds wherever u can"

## What is wrong now (`r0_*` shots)
- **Loading screen:** the banned look. It is a navy-to-purple gradient with flat yellow rays, a purple die and a plain text logo. Nothing says "tower defense": no turrets, no world.
- **"Start Solo Run" box:** the pre-lobby Studio panel, a navy box with eight grey number buttons. The PLAY menu replaced it (D10), but it can still flash on screen.
- **PLAY menu:** the world tiles are text only, and every locked world shows the same chest. The Fresh start / Continue toggle looks like a second tab row, the panel bottom is empty, and PLAY SOLO is a flat slab.
- **PLAY button:** a plain gold slab with dark text and no icon, unlike every other button.

## What makes the references feel premium
- **Key art, not a gradient:** a world scene behind the logo.
- **Chunky logo:** a gold fill, a thick dark outline and a dark extrusion under it for depth, tilted slightly.
- **Pictures for choices:** each world is a picture card you want to tap. Locked ones are dimmed with a big lock.
- **One loud action:** a big glossy green or gold button with an icon, breathing gently.
- **Motion:** every selection bounces and makes a click, and big moments get a whoosh.

## Plan
### Loading screen (`ReplicatedFirst.LoadingScreen`)
- **Background:** a painted vista in the Grasslands palette, not navy or purple.
  - A teal sky warming to a gold horizon, with a big soft sun.
  - Three layers of rolling hills (far light, near dark) drifting at different speeds, plus clouds and floating sparkles.
- **Logo:**
  - "ROLL A" on a small line, "DEFENSE" huge under it, tilted −3°.
  - Gold gradient fill, a 5 px near-black stroke and a dark extrusion copy offset down.
  - A white rolling die with red pips bounces on the "ROLL A" line.
  - A ribbon under it reads "ROLL · BUILD · DEFEND".
- **Turrets on the hill:** a 3D lineup of three turrets standing on the near hill (Common, Legendary, Infinite: small to huge), slowly turning. It fades in once `Shared` has replicated.
- **Progress bar:** a charcoal capsule in a thick outline, with a glossy gold fill and a lip. Diagonal stripes slide along it, the percent sits on the right, and the status line sits under it.
- **Tip:** a charcoal pill with a gold "TIP" tag.
- **Exit:**
  - The logo punches (1.08x), then everything fades.
  - The AudioController plays the panel whoosh when it is ready.
  - A light haptic tick on phones.

### Start screen (`StartScreen`)
- The old "Start Solo Run" overlay is gone for good (the PLAY menu does it).
- The run-server "waiting" text becomes a themed card: "Waiting for your party" with a spinning die.

### PLAY button (lobby, bottom centre)
- A glossy green block (the reference's PLAY colour) with a lip and a white stroked "PLAY" label.
- A glossy play icon breaks out of its left.
- It breathes gently every few seconds, and the shine sweep stays.
- Press: squash, click and haptic.

### PLAY menu
- **World cards:** each world card shows its own world's picture (the portal door art, `LobbyPortals.DrawArt`, cropped to the horizon).
  - A number badge and the name, on a dark fade at the bottom.
  - A status chip: difficulty, "CLEARED" in green, or "WAVE 25" for a checkpoint.
  - **Locked:** dimmed and greyed, with a big lock icon and "Clear world N".
  - **Selected:** gold 4 px border, a check badge and a bounce. Selecting plays a click and a haptic tick.
- **Big picture:** the picked world's picture fills a banner above the buttons, with "WORLD 1 · GRASSLANDS", its difficulty and its mechanic line.
- **Fresh start / Continue:** a segmented switch with icons. The selected half lights up in teal.
- **PLAY SOLO:** a big glossy green button with the play icon. It breathes, and pressing it plays a whoosh and a haptic, then the menu pops out.
- **With others:** the same cards and buttons in the theme.

### Every screen
- Desktop and phone (iPhone 17 Pro) screenshots, at least 2 critique rounds. Finals go in this folder with a NOTE.md.
