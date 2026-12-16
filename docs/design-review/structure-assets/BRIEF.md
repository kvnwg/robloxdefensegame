# Creator Store structure models: insert, judge in the game, wire in (user request 2026-12-16)

For the Claude Code session on the PC. The user, word for word:
> also use roblox assets for really nice structures that we can use

It is an open line in `docs/FIXES.md`. **Check** there: a review note with the candidates and why, screenshots of the
chosen ones in the game (desktop and phone), and the models in use.

A cloud session (no Studio) did the desk part:
- `SHORTLIST.md` in this folder: every family tried, with links, numbers and why each wins or loses.
- Two new ModuleScripts in `src/`, **off** (`Data.StructureKits.Enabled = false`):
  - `ReplicatedStorage/Shared/Util/StructureKits.lua` fits a stored kit model into a structure's hitbox, paints it and
    hides the code-built look.
  - `ReplicatedStorage/Shared/Data/StructureKits.lua` says which kit dresses which structure.

  Tested with Lune in a mock world (fitting, turning, painting, hiding, picking); never run in Studio.

**Nothing has been inserted or seen in the game yet.**

## Goal

- **Find out in the game** whether a Creator Store family makes our structures look better than the code-built ones,
  kind by kind, and use it where it does.
- **Start with RabiMaster9's free 16-model sampler**
  ([103418393425079](https://create.roblox.com/store/asset/103418393425079)). It is the only family whose parts take
  `Color`, so tier colours, styles and mutation tints keep working, and its full pack covers every kind we build.
  Runner-up: Flojuhu's free 8-part sample ([70725527478070](https://create.roblox.com/store/asset/70725527478070)).
- **Only the look changes.** The code-built model keeps the invisible hitbox, the turret slots, the solid walls
  monsters and players bump into, passages, fortress room cells and rubble. Its parts are hidden under the kit, not
  removed.
- **If no kit beats ours in the screenshots,** say so with the screenshots and keep the code-built look. Then the
  line needs the user's word: mark it **Blocked:** with the reason, or let the user cancel it.

## Needs the user

- **Buying.** Only the user can buy.
  - The full RabiMaster9 pack ([140095403706545](https://create.roblox.com/store/asset/140095403706545), $2.99): only
    after the free sampler wins in the screenshots.
  - Flojuhu packs ($2.99–$9.99): only if the runner-up is chosen.

  Show the user the screenshots and the price and ask. Never buy anything yourself.
- **Their verdict on the look:** show them the before and after screenshots.

## Insert

### 1. Load into a scratch folder, never straight into ReplicatedStorage

Edit mode, command bar or MCP:
```lua
local id = 103418393425079 -- RabiMaster9 sampler (free)
local ok, m = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
if not ok then m = game:GetObjects("rbxassetid://" .. id)[1] end
local import = game.ServerStorage:FindFirstChild("KitImport") or Instance.new("Folder")
import.Name = "KitImport"
import.Parent = game.ServerStorage
m.Parent = import
```
Or use the Toolbox: search the id, insert, move it into `ServerStorage.KitImport`.

### 2. Look at what came in

1. **Count what is inside:**
   ```lua
   local n = {}
   for _, d in ipairs(game.ServerStorage.KitImport:GetDescendants()) do n[d.ClassName] = (n[d.ClassName] or 0) + 1 end
   for k, v in pairs(n) do print(k, v) end
   ```
   - Expect only Model, Folder, MeshPart (maybe Part, Attachment, WeldConstraint).
   - **Any Script, LocalScript or ModuleScript:** the seller says there are none. Note it in the review, delete it,
     and never run anything from the pack.
2. **Size up each model** (`Model:GetBoundingBox()`) and note its front: the door, or the side to face the player.
3. **Triangles:** the sampler's 16 models have 16,116 in all, far under the limits (about 8k per wall or hut piece,
   25k per keep). For full-pack pieces, if `EditableMesh` works in your Studio, count the faces per piece:
   ```lua
   local AS = game:GetService("AssetService")
   local function tris(model)
       local t = 0
       for _, p in ipairs(model:GetDescendants()) do
           if p:IsA("MeshPart") then
               local ok, em = pcall(function() return AS:CreateEditableMeshAsync(Content.fromUri(p.MeshId)) end)
               if ok and em then t += #em:GetFaces() em:Destroy() end
           end
       end
       return t
   end
   ```
   If it doesn't work, use the pack totals and flag any piece with more than 40 MeshParts.

### 3. Clean every piece you keep

- **Delete:**
  - scripts, ClickDetector, ProximityPrompt, DragDetector, Sound, Humanoid;
  - welds and constraints (everything is anchored);
  - ground plates, display stands, labels and gallery props.
- **Every BasePart:**
  - Anchored on; CanCollide, CanQuery and CanTouch off; Massless on;
  - `CollisionFidelity = Box`: only Studio can set it, scripts can't at runtime;
  - RenderFidelity Automatic, DoubleSided off, CastShadow off on parts under about 4 studs³.
- **Colour groups, optional but better:** put the parts into Folders named after our palette keys, so a style colours
  more than the pack's team-colour parts:
  - `Main`: big wall and body surfaces;
  - `Frame`: beams, posts, edges;
  - `Trim`: roof caps, bands, flags;
  - `Accent`: small bright details.

  If you don't regroup, the pack's `TeamColor` folder takes the style colour (default `Paint`).
- **Front:** turn it so its front looks along −Z, the front of our structures, or note the turn as `Yaw` in the data.
- **Name** it as in the data (`RTS_CastleKeep`, `RTS_ThatchedCottage`, `RTS_Barracks`, `RTS_SpikedRoller`, ...), and
  move it to a Folder `ReplicatedStorage.StructureKits`. Clients need it too: the bag icons, the build ghost and the
  roll cutscene build structures with `ItemModels` on the client.
- **When done, delete `ServerStorage.KitImport`:**
  - The full pack must never ship. ReplicatedStorage goes to every player on join, and 1,300 models would bloat the
    place and every client's memory.
  - Keep only the pieces in use: aim under 40 pieces and under 100k triangles in all.
- **Check:** after creating the modules (Wire in, step 1), run
  `require(game.ReplicatedStorage.Shared.Util.StructureKits).Report()`. Every kit should show `to-clean 0`, and for
  the RTS family `textured 0` (textured pieces ignore our colours).

## Judge in context (before switching anything on)

Design quality bar: several candidates, in context, from the player's real camera, desktop and phone, at least 2
rounds, an honest critique. Save everything in this folder.

### 1. Build a comparison row

Press Play, PLAY SOLO (Grasslands). Server side of the MCP: build pairs on the flat plaza edge, ours on the left and
the kit on the right, at the same footprint:
```lua
local RS = game:GetService("ReplicatedStorage")
local IM = require(RS.Shared.Util.ItemModels)
local Catalog = require(RS.Shared.Util.ItemCatalog)
local SK = require(RS.Shared.Util.StructureKits)
local row = workspace:FindFirstChild("KitCompare") or Instance.new("Folder")
row.Name = "KitCompare"
row.Parent = workspace
local function pair(id, kit, x, z)
    local item = Catalog.Get(id)
    local size = IM.Size(item)
    local base = CFrame.new(x, size.Y / 2, z) -- the plaza is flat at Y = 0
    local ours = IM.Build(item)
    ours:PivotTo(base)
    ours.Parent = row
    SK.Place(row, kit, size, base * CFrame.new(size.X + 4, 0, 0), { Main = item.Color, Item = item.Color })
end
pair("TimberShack", "RTS_ThatchedCottage", 0, 60) -- Common room 12 x 8 x 12
pair("StoneKeep", "RTS_Barracks", 40, 60) -- Uncommon room 16 x 10 x 16
pair("CrateStack", "RTS_SpikedRoller", 80, 60) -- Common barricade 5 x 3 x 3
```
- `SK.Place` works with the data still off. It needs a `Kits` entry only for `Yaw` and `Fit`.
- **Fortresses:** build one (`EternityCitadel`, Infinite, 3 × 3) and put the keep kit beside it at a keep room's size,
  e.g. `SK.Place(row, "RTS_CastleKeep", Vector3.new(17, 19, 17), CFrame.new(150, 9.5, 60), { Main = Color3.fromRGB(140, 140, 150) })`
  (an Infinite keep room is 17 × 19 × 17).
  - **Room sizes** (`ItemCatalog` applyFortress, `GameConfig.Placement.Fortress`): 11–17 wide (Epic to Infinite).
    A plain room is about 0.72 × its width tall (barricade rooms 0.6 ×), a tower about 0.97 ×, a keep about 1.15 ×.
  - **Towers** are the corner rooms of grids 3 or more wide or deep: Legendary and rarer walls (3 × 1 and up: the two
    end rooms), Mythic and rarer rooms, Celestial and rarer barricades.
  - **A keep** is only the centre of a 3 × 3: Divine and rarer rooms, the Infinite barricade.
  - **All other fortress rooms are plain** (role "Room"): Epic and Legendary rooms (2 × 2), Epic walls (2 × 1) and
    barricades up to Divine (2 × 1, 2 × 2).

### 2. Shoot it, critique it, decide

1. **Camera:** stand on the plaza as a player and look at the row from the normal third-person distance. Desktop, then
   phone (Test > Device > iPhone), with the same views.
2. **Round 1:** the raw pieces against ours (`round1-desktop-*.jpg`, `round1-phone-*.jpg`).
3. **Round 2:** wire it in (below) with the data on, so the kit gets our palette, keeps the Neon tier accents, and
   uses the `Keep` list you choose (e.g. banners). Build the real items with `IM.Build`:
   - Common `TimberShack`;
   - Rare `WatchtowerPost` (platform);
   - Epic `GraniteKeep` (2 × 2 fortress of plain rooms);
   - Legendary `CrystalBastion` (it must still read gold);
   - Mythic `MoonstoneHall` (3 × 2: four corner towers);
   - Infinite `EternityCitadel` (3 × 3: keep and towers; it must still read rainbow).

   From the command bar, `require` gives a separate copy of the modules: set `Enabled` and the mapping on that copy,
   then call `IM.Build` in the same run of the command bar.
4. **Write `NOTE.md`.** Per kind:
   - what looks cheap, generic, out of scale, wrong colour, too bare, or "AI-looking" (the look the user hates);
   - whether it sits in the Grasslands world and in one more (Desert or Snow), next to our turrets;
   - whether it reads on a phone.

   Then a table: kind × tier → kit or ours, and why. Reject anything that breaks the Asset rules (style, scale,
   colour, poly level or texture clash; realistic textures; dated look; bad topology).
5. **If the sampler wins** for at least rooms or fortress keeps: show the user, ask them to buy the full pack, then
   repeat 1–4 with its walls, towers, spikes and decks.
6. **If it loses:** try Flojuhu's free sample the same way. Its colours come from a texture, so judge it in its own
   colours. If both lose, keep ours (see Goal).

## Wire in

1. **Create 2 ModuleScripts** with their source from `src/`:
   - `ReplicatedStorage.Shared.Data.StructureKits`
   - `ReplicatedStorage.Shared.Util.StructureKits`
2. **ItemModels hook:** 1 require and 2 lines. Other builders are changing ItemModels too (spiked ring, new
   structures, fortress stacking), so add these to the current Studio version.
   - At the top, after `local TurretDesigns = require(...)`:
     ```lua
     local StructureKits = require(script.Parent:WaitForChild("StructureKits"))
     ```
   - In `ItemModels.Build`, after the structure `if/elseif` chain, before `addMutationEffect(model, mutationId)`:
     ```lua
     if item.Category == "Structure" and not item.Fortress then StructureKits.Dress(item, model, look(item)) end
     ```
   - In `buildFortress`, right after `buildRoom(fake, sub)` (the room is still at the origin, so the kit moves with it
     into its `Cell_<n>` folder):
     ```lua
     StructureKits.Dress(fake, sub, look(fake), cell.Keep and "Keep" or cell.Tower and "Tower" or "Room")
     ```
3. **PlacementService, only if rooms get kits:** in `isRoom(o)`, add `and not o.Model:GetAttribute("Kit")`.
   Passages cut the hidden code-built walls, but the kit's walls would still stand in the doorway. Kit rooms then
   don't open into each other. Or keep rooms code-built.
4. **Data:** fill `Kits`, the mapping, then set `Enabled = true`. A starting point for the sampler (measure each
   `Yaw` in Studio):
   ```lua
   Kits = {
       RTS_CastleKeep = { Asset = 103418393425079, Piece = "Castle Keep", Yaw = 0, Fit = "Footprint", MaxHeight = 1.1 },
       RTS_ThatchedCottage = { Asset = 103418393425079, Piece = "Thatched Cottage", Yaw = 0, Fit = "Footprint", MaxHeight = 1.2 },
       RTS_Barracks = { Asset = 103418393425079, Piece = "Barracks", Yaw = 0, Fit = "Footprint", MaxHeight = 1.2 },
       RTS_SpikedRoller = { Asset = 103418393425079, Piece = "Spiked Roller", Yaw = 0, Fit = "Footprint" },
   },
   ByKind = { Barricade = { [1] = "RTS_SpikedRoller" } }, -- rooms only once they have a flat top for the roof slot
   Fortress = { Keep = { [4] = "RTS_CastleKeep" }, Tower = {}, Room = {} }, -- a tier entry covers that tier and up
   ```
   - `Items[id] = "Kit"` picks a piece for one item, e.g. a watchtower piece for `WatchtowerPost`, a tent for `TentCamp`.
   - `Items[id] = false` keeps that item code-built.
5. **The tier look on a kit:**
   - Its `TeamColor` parts (or your `Main` / `Frame` / `Trim` folders) take the style colours from `look()`: Stone
     grey, Marble white, Magma dark, Crystal tint, ...
   - Neon tier accents stay, and particles and lights stay (they aren't parts).
   - Our trims (gold and silver bands, banners, parapets) are hidden unless listed in `Keep`, e.g.
     `Keep = { "Floor", "Banner*", "Parapet", "Corbel" }`. Choose in the round 2 screenshots so Legendary and rarer
     still read gold and Infinite still reads rainbow.
6. **Fit rules worth knowing:**
   - **Uniform scale only:** nothing is stretched. `Footprint` fits the tighter of X and Z; `Width` fits the length
     (for walls; the thickness may stick out a little).
   - **Turret roof slots sit at the box's top** (`size.Y / 2`), so anything with roof slots needs a flat top at that
     height: rooms, platforms, fortress rooms. Pick flat-topped pieces (keeps, crenellated towers, decks), set
     `MaxHeight` near 1, or use `Lift`.
   - **Wall slots sit on our wall faces:** a kit wall inset or outset from the footprint leaves those turrets floating
     or buried.
   - **Doors:** our door is at the front centre (4 wide, 6 wide from 24 studs). The kit's door must line up with it,
     or players walk into an invisible wall.
7. **Then:** back up `ItemModels` (and `PlacementService` if changed) and the 2 new modules to `src/`, regenerate
   `tools/studio_manifest.txt`, run `python tools/verify_export.py`, commit and push. Until the modules exist in
   Studio, the verifier lists both as EXTRA.

## Checks

Proof for the fix list: the screenshots and notes in this folder. Desktop and phone size for every look check.

1. **Output:** Play is clean, no red. `StructureKits.Report()` lists every kit with `to-clean 0`.
2. **Placing:** give yourself each dressed item from the client command bar
   (`game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "TimberShack")`). Place it:
   - on flat ground, on a slope (the foundation fills the gap), and turned a quarter;
   - snapped to a neighbour: seams hide what pokes into the neighbour, with no double posts or z-fighting at joints;
   - stacked where stacking is allowed.
3. **Walking and monsters:**
   - Walk in through the door, around it and onto the roof: no invisible walls in the open, no walking through
     visible walls.
   - START WAVE with a horde: monsters stop at the walls and attack from outside, never inside (D7).
4. **Turrets:** mount turrets on every roof and wall slot. Each stands on a visible surface, not floating or inside a
   roof.
5. **Fortresses:** place an Epic fortress (plain rooms) and `EternityCitadel` (keep and towers), then DEBUG
   "Hit structure 30%" until rooms fall.
   - A fallen room crumbles with the kit's pieces, its rubble has the right colour, and the toast shows.
   - Turrets drop onto the next room's roof.
   - If anything still rebuilds fallen rooms, it brings the kit back.
6. **Falling stacks:** stack a dressed piece on another and break the lower one: DEBUG "Break structure" breaks your
   structure nearest to you, or name it (`DebugRequest:FireServer("BreakStructure", "<its id>")`). The upper one drops
   with its kit look and lands; its turrets are mounted again.
7. **Icons and ghosts:**
   - The STRUCTURES panel cards show the kit model well framed.
   - The build ghost shows it, and the rarity tag sits right over it.
   - A rare-pull cutscene's giant item (DEBUG Pull 10K until a structure lands) shows the kit, and no hidden part
     comes back.
8. **Mutations:** on the comparison row (server side), build `IM.Build(item, "Golden")`, then `"Rainbow"`, `"Shadow"`
   and `"Void"` for a dressed item. The kit takes the tint, and Golden turns metal. The `DebugRequest` remote passes
   only one argument, so `GiveItem` can't take a mutation.
9. **Performance:** build 30 dressed structures with `IM.Build` on the plaza (mixed kinds, including 3 Infinite
   fortresses), then the same 30 with the data off.
   - Compare `Stats`: RenderCPUFrameTime, HeartbeatTimeMs, PhysicsStepTimeMs, and the BasePart count.
   - Also look at it in the phone emulator.
   - Expect the same or better: kit parts never collide, query or touch.

## For docs/TESTING.md (paste when it works)

```
### Structure kits: Creator Store look (2026-12-16)
1. Command bar: `require(game.ReplicatedStorage.Shared.Util.StructureKits).Report()` lists every kit in
   ReplicatedStorage.StructureKits with `to-clean 0` (and `textured 0` for a recolourable family).
2. Start a solo Grasslands run and give yourself one dressed item of each kind
   (`game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "<id>")`). Each shows the kit model in its
   card, its build ghost and when placed, in its style colour, with its tier accents.
3. Walk in through the door and around it: no invisible walls, no walking through walls. Monsters attack it from
   outside and never get in.
4. Mount turrets on every roof and wall slot: each stands on a visible surface.
5. Eternity Citadel (keep and towers dressed): DEBUG "Hit structure 30%" until a room falls; it crumbles with the
   kit's pieces and leaves rubble.
6. Set `Data.StructureKits.Enabled = false` before Play: every structure looks as it did before (code-built).
```

## For docs/BUILT.md (paste, filled in with what was picked)

```
- **Structure kits** (user 2026-12-16 "also use roblox assets for really nice structures that we can use"; review
  `docs/design-review/structure-assets/`): Creator Store models dress code-built structures.
  - Stored, cleaned, in `ReplicatedStorage.StructureKits` (one Model per piece). Data: `Data.StructureKits` (`Kits`:
    fit and paint per piece; `Items` / `ByKind` / `Fortress`: which piece dresses what; `Enabled`).
  - `Util.StructureKits.Dress` (called by `ItemModels.Build`, and by `buildFortress` for each room) clones the piece,
    fits it uniformly into the hitbox, paints its `TeamColor` / `Main` / `Frame` / `Trim` parts from `look()`, and
    hides the code-built parts (`KitT` attribute). They stay solid for collision, slots, passages and rubble.
  - Kit rooms get no passages (`PlacementService` isRoom).
  - Family: <picked>. Pieces in use: <list>. Kinds still code-built: <list, why>.
```

## For CLAUDE.md (a Design decision; number it when you add it)

```
### Dn. Structure kits from the Creator Store (user request 2026-12-16, review `docs/design-review/structure-assets/`)
- "also use roblox assets for really nice structures that we can use": structures can wear a Creator Store model
  (`Data.StructureKits`, `Util.StructureKits`, pieces in `ReplicatedStorage.StructureKits`) where it beat the
  code-built look in the in-context screenshots. One family: <picked>.
- Only the look changes: the code-built model (hitbox, slots, solid walls, passages, fortress room cells, rubble)
  stays underneath, hidden. Kit pieces never collide, query or touch, and are recoloured by tier, style and mutation.
- Keep only the pieces in use in ReplicatedStorage (every client loads it); never ship a whole pack.
```

And under "Needs the user", while a paid pack is waiting:
```
- **Structure kit purchase:** buy <pack, id, price> on the Creator Store (signed in as the place owner), so the PC
  session can insert it. Only after the free sample won (screenshots in docs/design-review/structure-assets/).
```
