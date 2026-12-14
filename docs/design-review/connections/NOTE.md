# Structure connections (universal snapping)

User request (2026-12-13): "every structure should be able to seamlessly connect with a different one".

## What it does
- Every ground structure (walls, barricades, rooms, platforms, lanterns; not mines) snaps flush against any side of any other placed one: wall lines, L and T corners, walls off room corners, rooms in rows, platforms beside rooms, lanterns as wall end posts.
- The piece turns straight or a quarter turn to its neighbour, whichever is closer to the player's rotation (R still matters).
- Along a side it magnets to both flush corners and the centre, otherwise slides in grid steps.
- When a spot touches several structures, the one touching the most wins, so a gap fills flush with everything around it. Blocked spots are skipped.
- Connected pieces share one floor height (the foundation fills the ground below).
- The server re-runs the same snap, so the client preview and the real placement always agree.

## Seams
- Placed things only block with their footprint. Decorations that stick out (room wall-slot ledges and braces, platform ladder steps, barricade crystals) no longer stop flush placement.
- Decorations that end up inside a neighbour are hidden and come back when that neighbour is picked up, sold or destroyed.
- A joint shows one post: the later piece drops a corner/end post that doubles its neighbour's (`r1_doubled_posts.jpg` before, `joints_close.jpg` after).
- Room wall slots blocked by a connected neighbour can't take a turret (and don't glow in build mode).

## Screenshots
- `r1_doubled_posts.jpg`: round 1, joints had two posts side by side.
- `fortress_overview.jpg`, `joints_close.jpg`: round 2, one shared post per joint; shacks, keep, stilt platform, brick wall, fence L, lanterns and a hay bale all joined.
