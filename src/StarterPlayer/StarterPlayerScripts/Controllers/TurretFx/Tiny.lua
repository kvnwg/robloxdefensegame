-- TurretFx Tiny: a monster the Shrink Lamp caught is really small on this client: the whole model is scaled down with a wobble,
-- its feet stay on the ground, and when the time is up it pops back to its own size. The server never knows (where it walks, what
-- hits it and its size there stay as they are); it only writes until when and how small on the monster (Data.TurretShow.Attr
-- Tiny, TinyTo). TurretFx.Held watches those two for every monster and calls Read, Step and Drop.
--   TinyNow = this client's own attribute on the monster: how small it is right now (nil: as big as it was made).
--     EnemyAnimController reads it, so short legs take short, quick steps.
-- A change of size costs some microseconds a part, so only the wobble writes, Hz times a second and at most MaxAFrame monsters a
-- frame; far away or with Settings > Performance it is one write down and one write up.
local RS = game:GetService("ReplicatedStorage")
local Show = require(RS.Shared.Data.TurretShow)
local Kit = require(script.Parent.Parent.MonsterFx.Kit)

local CFG, ATTR = Show.Tiny, Show.Attr
local CF = CFrame.new

local Tiny = {}
local list = {} -- monster -> { To, Until, From, T0, K, Next, Joints, High, Base }
Tiny.List = list

-- its model at k times the size it was made in. The root stays where the server has it, so everything that hangs on the root
-- comes down to the ground.
local function size(model, r, k: number)
	if math.abs(k - r.K) < 0.004 then return end
	r.K = k
	model:ScaleTo(r.Base * k)
	for _, e in ipairs(r.Joints) do
		e.J.C0 = CF(0, r.Low * (k - 1), 0) * (e.C0.Rotation + e.C0.Position * k)
	end
	model:SetAttribute("TinyNow", k < 0.999 and k or nil)
end

local function record(model)
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	if not root then return nil end
	local r = { K = 1, To = 1, From = 1, T0 = 0, Until = 0, Next = 0, Base = model:GetScale(), Joints = {},
		-- (a flyer shrinks where it hangs)
		Low = model:GetAttribute("Rig") == "Fly" and 0 or tonumber(model:GetAttribute("RootHeight")) or root.Size.Y / 2 }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part0 == root then table.insert(r.Joints, { J = d, C0 = d.C0 }) end
	end
	return r
end

local function go(r, to: number, now: number)
	if r.To == to then return end
	r.From, r.To, r.T0, r.Next = r.K, to, now, now
end

-- One of its two attributes changed.
function Tiny.Read(model)
	local til, to = model:GetAttribute(ATTR.Tiny), model:GetAttribute(ATTR.TinyTo)
	local now = workspace:GetServerTimeNow()
	local on = type(til) == "number" and type(to) == "number" and til > now
	local r = list[model]
	if not r then
		if not on then return end
		r = record(model)
		if not r then return end
		list[model] = r
	end
	r.Until = on and til or 0
	go(r, on and math.clamp(to, 0.2, 1) or 1, now)
end

function Tiny.Drop(model)
	list[model] = nil
end

-- 0 to 1 with a wobble at the end
local function spring(k: number): number
	return 1 - (1 - k) ^ 2 * math.cos(k * CFG.Wobble)
end

function Tiny.Step(now: number)
	if not next(list) then return end
	local left = Kit.Low() and 3 or CFG.MaxAFrame
	for model, r in pairs(list) do
		if not model.Parent then
			list[model] = nil
			continue
		end
		if r.To < 1 and now >= r.Until then go(r, 1, now) end
		if r.K == r.To then
			if r.To == 1 then list[model] = nil end
		elseif now >= r.Next and left > 0 then
			left -= 1
			local root = model.PrimaryPart
			local k = (now - r.T0) / CFG.Seconds
			if k >= 1 or Kit.Low() or not root or not Kit.Near(root.Position, CFG.Radius) then
				size(model, r, r.To)
				r.K = r.To
			else
				r.Next = now + 1 / CFG.Hz
				size(model, r, r.From + (r.To - r.From) * spring(k))
			end
		end
	end
end

return Tiny
