-- Giant Toaster (Shared.Turrets.GiantToaster): the lever goes down, two slices pop out and fly side by side into the crowd, where
-- they roll on along the ground (or over a roof, at those who hover there). Whoever they roll into gets a knock and burns. When both would pass
-- whoever they are for, one goes straight at them.
-- Shows: Push(seconds until they pop); Pop(from, seconds in the air, how high, the way each rolls: from, to, from, to, seconds
--   they roll). A slice rolls over everybody, only a wall stops it.
-- Piloted (Act.Pilot): the pilot holds the lever down and lets go. Golden: burning slices that roll far, and the next bread toasts quicker.
-- Too early: white bread that only flops into them. Too late: black, it goes up in smoke where it lands. All of them pay the same share
-- of its DPS; only golden ones make the pilot better.
-- Shows: Down(how much quicker it toasts); Toast("Golden" | "Early" | "Late", from, seconds in the air, how high, the ways, seconds they roll,
--   golden ones in a row).
local RS = game:GetService("ReplicatedStorage")
local ActAim = require(RS.Shared.Util.ActAim)
local ActPath = require(RS.Shared.Util.ActPath)
local PilotMath = require(RS.Shared.Util.PilotMath)
local V3 = Vector3.new
local GiantToaster = {}

function GiantToaster.Start(t)
	t.Toast = {}
end

-- would the pair meet anybody round here, so far to the side?
local function meets(t, mid, dir, side, roll, shift): boolean
	local A = t.A
	for i = -1, 1, 2 do
		local at = mid + side * (shift + i * A.Apart / 2) + V3(0, A.Radius, 0)
		if #t:Along(at - dir * roll * 0.35, at + dir * roll * 0.65, 2 * A.Radius) > 0 then return true end
	end
	return false
end

-- the way of a slice for whoever is at `at`: it comes down `back` studs before them
local function rolls(t, at, dir, back, roll)
	local A = t.A
	local floor, built = ActAim.Floor(t, at)
	if not built then return t:Path(t:Ground(at.X - dir.X * back, at.Z - dir.Z * back), dir, roll, A.Radius, 0) end
	local from = ActAim.Floor(t, at - dir * back)
	return ActAim.Roof(t, math.abs(from.Y - floor.Y) < 0.6 and from or floor, dir, roll, A.Radius)
end

-- two slices off to a point, roll = studs they go on; kind: how a piloted one was toasted. Returns what the show needs.
local function send(t, target, aim, seconds, roll, kind)
	local A = t.A
	if target and target.Health > 0 then aim = target.Position end
	local muzzle = t:Aim(aim)
	local off = V3(aim.X - muzzle.X, 0, aim.Z - muzzle.Z)
	local air = math.max(off.Magnitude / A.FlySpeed, A.FlyMin)
	if target and target.Facing and not target.Target then off += target.Facing * (target.Speed * air) end
	local dir = off.Magnitude > 0.5 and off.Unit or t.Front
	local side = V3(-dir.Z, 0, dir.X)
	local mid = ActAim.Floor(t, aim)
	local shift = target and not meets(t, mid, dir, side, roll, 0) and A.Apart / 2 or 0
	-- they come down a little before the crowd's middle and roll through it
	local far = math.max(off.Magnitude - roll * 0.35, 2)
	local shot = t:Shot(t:Budget(seconds))
	local now, ways = os.clock(), {}
	for i = -1, 1, 2 do
		local at = V3(muzzle.X, aim.Y, muzzle.Z) + dir * off.Magnitude + side * (shift + i * A.Apart / 2)
		local way = rolls(t, at, dir, off.Magnitude - far, roll)
		table.insert(ways, way[1])
		table.insert(ways, way[#way])
		table.insert(t.Toast, { Shot = shot, Way = way, Length = ActPath.Length(way), Lands = now + air, Kind = kind })
	end
	shot.Out = 2
	return muzzle, air, 5 + off.Magnitude * 0.12, ways, roll / A.RollSpeed
end

local function pop(t, target, aim)
	t:Show("Pop", send(t, target, aim, t.A.Every, t.A.Roll))
end

function GiantToaster.Act(t)
	local A = t.A
	local aim, target = ActAim.Thick(t, 7)
	if not aim then return nil end
	t:Aim(aim)
	t:Show("Push", A.Push)
	t:Later(A.Push, function() pop(t, target, aim) end)
	return A.Every
end

function GiantToaster.Step(t, now)
	local A = t.A
	for i = #t.Toast, 1, -1 do
		local toast = t.Toast[i]
		if now >= toast.Lands then
			local d = (now - toast.Lands) * A.RollSpeed
			local shot = toast.Shot
			local at = ActPath.At(toast.Way, d) + V3(0, A.Radius, 0)
			if toast.Kind == "Late" then -- up in smoke, each slice with half of it
				t:Blast(at, A.Pilot.Smoke, shot.Left / shot.Out, { Shot = shot })
				d = math.huge
			end
			for _, m in ipairs(d < math.huge and t:Near(at, A.Radius) or {}) do
				if not shot.Hit[m] then
					local part = m.Data.IsBoss and shot.Total or shot.Total / A.Full -- (a boss gets both slices)
					if toast.Kind == "Early" then -- (white bread doesn't burn)
						t:Hurt(m, part, { Shot = shot, From = at })
						continue
					end
					t:Hurt(m, part * A.Knock, { Shot = shot, Kind = "Fire", From = at })
					if m.Health > 0 and not t:Burn(m, part * (1 - A.Knock), A.Burn, { Shot = shot }) then
						t:Hurt(m, part * (1 - A.Knock) * 0.5, { Shot = shot, From = at }) -- (soaked)
					end
				end
			end
			if d >= toast.Length then
				shot.Out -= 1
				if shot.Out == 0 then t:Done(shot) end
				table.remove(t.Toast, i)
			end
		end
	end
end

---------------------------------------------------------------- piloted
local Pilot = {}
GiantToaster.Pilot = Pilot

function Pilot.Start(t)
	t.Row = 0 -- golden ones in a row
end

local function quick(t): number
	local P = t.A.Pilot
	return 1 + P.Quick * math.min(t.Row, P.QuickMost)
end

local function let(t, p, held)
	local P = t.A.Pilot
	local kind = PilotMath.Timing(held, P.Timing, quick(t))
	local golden = kind == "Golden"
	t.Row = golden and t.Row + 1 or 0
	local at, near = p:Spot(t), {}
	for _, m in ipairs(t:Seen()) do
		local dx, dz = m.Position.X - at.X, m.Position.Z - at.Z
		if dx * dx + dz * dz <= P.Snap * P.Snap then table.insert(near, m) end
	end
	local target, aim = t:Pick("Pack", 7, near)
	local n = t.Row
	local muzzle, air, high, ways, roll = send(t, target, aim or at, p:Due(t), golden and P.Roll or kind == "Early" and P.Flop or 1, kind)
	t:Show("Toast", kind, muzzle, air, high, ways, roll, n)
	p:Score(golden and 1 or 0, golden and P.Score.Golden or P.Score.Off)
end

function Pilot.Press(t)
	t:Show("Down", quick(t))
end

function Pilot.Release(t, p, _, held)
	let(t, p, held)
end

function Pilot.Step(t, p, now)
	t:Aim(p:Spot(t))
	if p.Held and (now - p.HeldAt) * quick(t) >= t.A.Pilot.Burnt then -- forgotten: it pops by itself
		p.Held = false
		let(t, p, now - p.HeldAt)
	end
end

function Pilot.Rest(t)
	t.Row = 0
end

return GiantToaster
