-- The Junk Cannon (Shared.Turrets.JunkCannon): lobs one piece of junk at a time into the crowd. It comes down, hits everybody round it
-- and bounces on away from the castle, how often and how far depends on what it is. t:Junk() is the next item its owner's full
-- bag deleted: a Common is a pebble, an Epic or rarer a bomb, else a block (a structure) or a cog (a turret). None: boots and pans.
-- The damage of a shot is always the same, shared out evenly over its bounces: the crowd where it first comes down sets it (shot.Of).
-- Shows: Fire(what it is, the item's id or false, from, where it comes down each time, seconds in the barrel, seconds in the air,
--   seconds between two bounces). State Full: how many items are waiting (0 to 4).
local Shared = game:GetService("ReplicatedStorage").Shared
local ActAim = require(Shared.Util.ActAim)
local ActPath = require(Shared.Util.ActPath)
local ItemCatalog = require(Shared.Util.ItemCatalog)
local Rarities = require(Shared.Data.Rarities)
local JunkCannon = {}

function JunkCannon.Start(t) t.Shots = 0 end

local function sortOf(t, id: string?): string
	local item = id and ItemCatalog.Get(id)
	if not item then return t.A.Trash[t.Shots % #t.A.Trash + 1] end
	local tier = Rarities.ById[item.Rarity].Order
	if tier >= t.A.Bomb then return "Bomb" elseif tier == 1 then return "Pebble" end
	return item.Category == "Structure" and "Block" or "Cog"
end

function JunkCannon.Act(t)
	local A = t.A
	local m, aim = t:Pick("Pack", 7)
	if not aim then return nil end
	local id, left = t:Junk()
	t.Shots += 1
	t:Set("Full", math.min(left, 4))
	local sort = sortOf(t, id)
	local S = A.Sorts[sort]
	if m then aim = ActAim.Crowd(t, m, 7, A.Load + A.Fly) end
	local from = t:Aim(aim)
	-- it bounces on away from the castle, not into a wall
	local at = t:Ground(aim.X, aim.Z)
	local points = { at }
	if S.Bounces > 1 then
		local way = t:Path(at, Vector3.new(at.X - t.Foot.X, 0, at.Z - t.Foot.Z), S.Step * (S.Bounces - 1), 1, 0)
		local far = ActPath.Length(way)
		for i = 2, S.Bounces do points[i] = ActPath.At(way, math.min(S.Step * (i - 1), far)) end
	end
	t:Show("Fire", sort, id, from, points, A.Load, A.Fly, S.Gap)
	local shot = t:Shot(t:Budget(A.Every))
	for i, p in ipairs(points) do
		t:Later(A.Load + A.Fly + S.Gap * (i - 1), function()
			if i == 1 then shot.Of = #t:Near(p, A.Around) end
			-- shared by the bounces that find somebody; what one couldn't use, the next ones have
			local more = 0
			for j = i + 1, #points do if #t:Near(points[j], S.Radius) > 0 then more += 1 end end
			t:Blast(p, S.Radius, shot.Left / (more + 1), { Shot = shot, Kind = "Junk", From = from })
			if i == #points then t:Done(shot) end
		end)
	end
	return A.Every
end

return JunkCannon
