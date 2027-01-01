# Kitchen, Forge, Windmill, Water Spout: known from afar (2027-01-01)

The user: "i want it to feel like a gaem where u can actualyl build a sick looking castle with the stuctures u get." and "but what i also want to give the
players is freedom. where they can build their unique looking castles as well."

What the rooms do and where it is built: `../COMBOS.md` part 11. Here only how they look (`Util/RoomModels`). Drawn with the real cubes and the real
scripts, **not in Studio**. Nobody has seen it in the game yet.

## Plan

Before, a special room was a castle room with small things on it: from 60 studs only the mill could be told apart, and from behind none of them.
In the references (`docs/reference-notes.md`, "Silhouette over detail") a thing is known by its shape at a distance, with flat colour and little detail. So:

1. **One sign each on the roof**, seen from every side, each another colour and outline: red soup pot, black chimney that glows, sails, blue and white tank with a duck.
2. **One face each on the wall** it works from, near: the cook under an awning, the furnace with a mouth, the lion on blue tiles.
3. **One slow move each**, all the time: the spoon stirs, the fire, the sails, the duck turns. The big moves (throw, bellows, gust, water) stay as they were.
4. **The player's own cloth:** awning and sails have the colour of the banners (LOOK > FLAG). Pot, furnace and tank keep theirs: by them one knows the room.

## Pictures

| Picture | What |
|---|---|
| `before-after.jpg` | the same four castles in the same looks, before and now |
| `near.jpg` | close by, one in each of the four walls (desktop) |
| `from-60-studs-phone.jpg` | 60 studs off, from before and from behind (phone) |
| `less-room.jpg` | a storey on top; a doorway under the sails; a castle against the mill's back; pointed roofs |
| `build-screen.jpg` | in the hand and on the cards, desktop and phone |
| `kitchen.mp4`, `forge.mp4`, `windmill.mp4`, `water-spout.mp4`, `windmill-back.mp4` | the moves in a fight (desktop) |
| `four.mp4`, `four-phone.mp4` | all four in one castle |
| `eight-rooms.jpg` | beside the next four (Tar Kettle, Storm Spire, Observatory, Ice House), which still have their first models here |

The films and pictures of these four in `../combos/` still show the first models.

## Critique

**Round 1** (roof signs, awning, face on the furnace, tiles behind the lions). From afar all four read from before. Wrong:
- The sails were four blank boards: paper, not a mill.
- Nothing of the mill showed from behind.
- The pot was a red block with a white rim; one guessed a bucket.
- The bellows were a brown box beside the furnace, and we have no boxes lying about.
- Awning and sails were always red, also in a violet castle.

**Round 2.** *Now:*
- Sails are a ladder of dark wood with cloth on one side, two and two in a colour, before a little wooden house of their own.
- The mill has the same sails on its back. Where a part of the castle stands there, a small one turns on a post on the corner of its roof.
- The pot has a belly, a foot, two handles, the tail of a fish and a spoon that goes round.
- The bellows have three folds of red leather between two boards, and a pipe of copper.
- Cloth has the colour of the banners.

**Round 3.** The small mill stood flat behind the tower's own pointed roof, and its sails were lost among the battlements. *Now* it stands on the corner, a third
bigger and higher, and turns to the corner, so one sees it from both sides. Full sails swept through a doorway under them. *Now* smaller ones hang over it, and one walks out
below. In two places two colours lay in one plane and would have shimmered; `room_looks_tests` looks for that now.

**Still weaker than the rest:**
- With a storey on top there is no roof for the sign. Kitchen and Forge then show from before only (a small chimney on the wall), the Water Spout by its lions.
- The Forge beside a doorway is small; from 60 studs one sees its fire and the chimney, not its face.
- Where a tower one storey higher stands right beside the mill's back, a blade of the small one may touch its wall for a moment.

## What it costs

| Room | Blocks before | Blocks now | Move all the time |
|---|---|---|---|
| Kitchen (feeds 2 / 4) | 43 / 45 | 68 / 70 | 2 |
| Forge | 28 | 43 | as before |
| Windmill | 35 | 50 (44 with the small one) | 44 (39), before 33 |
| Water Spout (2 / 4 lions) | 65 / 101 | 56 / 98 | as before |

No new looks to bake: the blocks are loose parts from the shared pool, drawn within 260 studs and moved only when near and on screen, as before.

## Tests

`tools/castle/room_looks_tests.luau`: where the mill's sails go (open, joined, something on top, doorways, turrets in the way), sails clear of the ground and of who walks
out under them, no two colours in one plane, cloth in every one of the 10 colours.
