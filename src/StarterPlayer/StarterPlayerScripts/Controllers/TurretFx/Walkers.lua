-- TurretFx Walkers: draws the helpers of a turret (chickens, gnomes; Services.TurretHelpers sends them out and really walks them).
-- One message for every new way is enough: both sides walk with the same lines (Util.HelperMath), and each message puts a helper
-- that is a little off back in its place. In a show:
--   s.Hens = Walkers.New(s, "Hen", { Reach = A.Reach, Pose = fn(w, a, now, dt), OnHome = fn(w) })      in Setup; "Hen" = one of show.Props
--   s.Hens:Go(no, from, to, speed, seconds)     its message came: to = a monster's Model, or a point: home
--   s.Hens:Drop(no) -> where it was             it fell, the act said so
--   s.Hens:Step(dt, now)                        every Step
-- w = { No, At (its feet), Dir (flat, 1 long), Moving, There (arrived at a monster), Since (server time it arrived), Way (studs it
-- has walked: for its legs) }. Pose bends the actor's groups and may return a CFrame to add (a hop, a tilt).
local RS = game:GetService("ReplicatedStorage")
local HelperMath = require(RS.Shared.Util.HelperMath)

local Walkers = {}
Walkers.__index = Walkers
local V3 = Vector3.new

function Walkers.New(s, prop: string, o)
	return setmetatable({ S = s, Prop = prop, O = o or {}, List = {} }, Walkers)
end

function Walkers:Go(no: number, from: Vector3, to, speed: number, seconds: number)
	local s = self.S
	local w = self.List[no]
	if not w then
		w = { No = no, Actor = s:Actor(self.Prop, self.O.Size), Off = Vector3.zero, Dir = V3(0, 0, -1), Y = from.Y, SampledAt = from, Way = 0, Since = s.At }
		self.List[no] = w
	else
		w.Off = V3(w.At.X - from.X, 0, w.At.Z - from.Z)
		if w.Off.Magnitude > 12 then w.Off = Vector3.zero end
	end
	w.P, w.At = from, from + w.Off
	w.To, w.Speed, w.Ends, w.There, w.Moving = to, speed, s.At + seconds, false, true
	self:Walk(w, workspace:GetServerTimeNow() - s.At, s.At) -- (it set off when the message was sent)
end

function Walkers:Walk(w, dt, now)
	local to, stop = w.To, 0.3
	w.Moving = false
	if not to then return end -- (a monster this client hasn't got)
	local home = typeof(to) == "Vector3"
	if not home then
		local root = to.Parent and to.PrimaryPart
		if not root or to:GetAttribute("Dead") then return end
		stop = (tonumber(to:GetAttribute("Radius")) or 1) + (self.O.Reach or 1)
		to = root.Position
	end
	local x, z, there, dx, dz = HelperMath.Walk(w.P.X, w.P.Z, to.X, to.Z, stop, w.Speed * math.max(dt, 0))
	w.Way += math.sqrt((x - w.P.X) ^ 2 + (z - w.P.Z) ^ 2)
	w.Moving = not there
	if there and not w.There then w.Since = now end
	w.There = there
	w.P = V3(x, w.P.Y, z)
	w.Want = V3(dx, 0, dz)
	if there and home then w.Home = true end
end

function Walkers:Drop(no: number): Vector3?
	local w = self.List[no]
	if not w then return nil end
	self.List[no] = nil
	self.S:Free(w.Actor)
	return w.At
end

function Walkers:Step(dt: number, now: number)
	local s = self.S
	for no, w in pairs(self.List) do
		self:Walk(w, dt, now)
		w.Off *= math.max(1 - dt * 6, 0)
		if (w.P - w.SampledAt).Magnitude > 1.5 then
			w.SampledAt = w.P
			w.Y = s:Ground(w.P.X, w.P.Z).Y
		end
		local y = w.At.Y + (w.Y - w.At.Y) * math.min(dt * 12, 1)
		w.At = V3(w.P.X + w.Off.X, y, w.P.Z + w.Off.Z)
		if w.Want then
			local d = w.Dir:Lerp(w.Want, math.min(dt * 10, 1))
			w.Dir = d.Magnitude > 0.05 and d.Unit or w.Want
		end
		if w.Home or now > w.Ends then
			if w.Home and self.O.OnHome then self.O.OnHome(w) end
			self:Drop(no)
		elseif w.Actor then
			local a = w.Actor
			local more = self.O.Pose and self.O.Pose(w, a, now, dt)
			local cf = CFrame.lookAt(w.At, w.At + w.Dir)
			a.CF = more and cf * more or cf
		end
	end
end

return Walkers
