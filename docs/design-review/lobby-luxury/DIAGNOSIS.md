# Why the reference lobby looks luxurious and ours looks cheap

Compared at the same kind of view: player camera, third person, standing in the hub. See `compare_1_arrival.jpg`, `compare_2_attraction.jpg`, `compare_3_paths.jpg` (reference on top, ours below). We copy the feel, not the reference game's names, characters or buildings.

## 1. The ground (the biggest difference)
- **Reference:** the bottom 40% of the screen is calm. It's a soft, rolling landscape of smooth mounds and gentle slopes, covered in **tall, crisp, stylized grass blades** that catch the light. Paths are only slightly darker, smooth, curving strips worn into it, with soft edges. Buildings and rocks *grow out of* the grass, so you never see a hard seam where an object meets the floor.
- **Ours:** the bottom 40% is a **grid of big dark Slate flagstones with black grout lines**: high contrast, repetitive and noisy. It reads instantly as "parts on a baseplate". The rest is flat, short Roblox grass. Every object stands on the floor with a hard edge. Slate is the most-used material in the lobby (3,765 of 10,436 parts).

## 2. One palette vs a theme park of unrelated colours
- **Reference:** one mood. Everything (snow, grass, trees, rocks, buildings) is tinted by the same cool blue-lavender night. It's a mid-value cool base, and the only saturated or bright things are **small accents at the points of interest**: string lights, a sign, the yellow building, a glowing pad. That's why the accents feel special.
- **Ours:** every landmark is its own full-saturation colour scheme at the same brightness: a purple dice arch, a white marble temple, a glowing yellow sandstone gate, a neon-green tunnel, a pink shell, a purple crypt, a brown tree. On top of that come green grass, a grey floor and grey mountains. Nothing is subordinate, so nothing is special, and the eye has nowhere to rest.

## 3. Light: soft vs blown out
- **Reference:** soft, diffuse moonlight, low contrast, gentle glows that stay inside their shapes.
- **Ours:** heavy bloom (threshold 1.4, intensity 0.9) turns every lamp head and the string-light bulbs into white blobs, and overexposes the Desert facade into a yellow-white patch. There are 677 Neon parts.

## 4. Clutter in front of the view
- **Reference:** the foreground is open. Lights are small coloured bulbs draped on buildings and trees.
- **Ours:** 30 identical tall black lamp posts with oversized yellow heads line every path, plus 12 straight string-light lines sagging across the whole view. They are the largest, brightest things in the foreground and block the landmarks.

## 5. Space and depth
- **Reference:** attractions are spaced far apart with open ground between them. Each view has clear layers: foreground grass, mid-ground path and props, a building as the subject, then trees, hazy far silhouettes (castle, mountain) and a starry sky.
- **Ours:** 8 portals, the Dice Shop, the museum and the leaderboards are packed into a tight ring around a small plaza. From anywhere you see 3–4 facades edge to edge, forming a wall. Behind them is a ring of identical grey textured mountains, with no haze, so there's no depth.

## 6. Organic vs boxy
- **Reference:** everything is rounded and soft: blob rocks, mound terrain, soft tree canopies, curved paths, smooth stylized shading. There are no realistic textures.
- **Ours:** blocks. The Desert and Volcano facades are visibly stacked rectangles, Minecraft-like. Doors are flat rectangles, leaderboards are flat rectangles with neon borders, the floor is rectangles. We mix Roblox's realistic texture materials (Slate, Marble, Basalt, Sandstone, Wood, Metal), which look dated up close.

## 7. Doors and signs
- **Reference:** door openings have depth: a glowing interior you can see into, with light and objects inside. Each attraction has one floating glowing title plus a short line saying what it is ("Improve your buddy and weapons!"). Glowing chevrons on the ground lead you to it, and a glowing ring marks the entry.
- **Ours:** the door is a **flat poster** (chains, padlock, small red "LOCKED clear world 1" text) that reads as a placeholder. Titles have heavy dark outlines, and the subline only says "World N". There are no chevrons and no entry rings.

## 8. Life
- **Reference:** NPCs, other players, little props (barrels, presents, a quest board, banners), motion everywhere.
- **Ours:** empty and static, apart from the train and the fountain.

## What to change, in order of impact
1. **Ground:** replace the paved plaza and flat grass with a soft landscape (smooth mounds, curving low-contrast paths) and fields of tall stylized grass clumps that hide every seam.
2. **Palette and light:** one mood (cool twilight). Desaturate and darken the landmarks' base colours toward it, and keep saturation and glow only for accents (signs, doors, pads). Bloom down to a soft glow. Smooth materials only, no realistic textures.
3. **Declutter:** remove the lamp-post forest and straight string lights. Add a few warm lights placed *on* buildings and trees, and colourful bulbs draped on landmarks.
4. **Space:** a bigger island with landmarks spread out along winding paths instead of a tight ring, so each one is a destination framed against the sky. Hazy, soft background silhouettes instead of the grey mountain ring.
5. **Doors:** glowing interiors with depth. Show locked worlds with an in-world barrier (ice, vines, a rune seal), not a poster.
6. **Guidance:** glowing chevrons on the paths and glowing entry rings. A one-line description under each title.
7. **Life:** small props around each attraction, ambient particles (fireflies, snow motes), simple idle NPCs.
