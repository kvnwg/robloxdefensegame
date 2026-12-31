-- TurretFx Crayon: somebody draws on your screen with crayons: a wobbly frame round the edges, a sun, a star, a flower and a castle in the
-- corners. The middle stays free, it lies under the HUD, takes no taps, and about a second later it is rubbed out again. For shows that may
-- draw over the screen (Stage s:Screen: your own Infinite turret, not with Settings > Performance). Used by TurretShows.Playtime.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DRAW, STAY, RUB = 0.5, 0.25, 0.25 -- seconds until it is drawn, it stays, it goes
local AGAIN = 40                        -- at most once in so many seconds
local EDGE = 0.045                      -- the frame's distance from the edge (of the screen's height)
local THICK = 0.011                     -- a crayon's width (the same)

local Crayon = {}

local RED, ORANGE, YELLOW = Color3.fromHex("e8483f"), Color3.fromHex("ff9a3d"), Color3.fromHex("ffd23a")
local GREEN, BLUE, PURPLE, PINK = Color3.fromHex("55b848"), Color3.fromHex("3f8ee8"), Color3.fromHex("9a5fe0"), Color3.fromHex("ff7fbf")

-- The strokes for a screen that is `wide` high ones wide (16 : 9 = 1.78): a list of { x0, y0, x1, y1, colour } in screen heights, in the order
-- they are drawn. No Instances here, so it can be looked at outside Studio.
function Crayon.Strokes(wide: number)
	local list = {}
	local function line(x0, y0, x1, y1, c) table.insert(list, { x0, y0, x1, y1, c }) end
	local function path(c, points)
		for i = 2, #points do line(points[i - 1][1], points[i - 1][2], points[i][1], points[i][2], c) end
	end
	-- the frame, by a hand that can't quite do straight lines yet: each side starts and ends a little beside the last one
	local function side(c, x0, y0, x1, y1, n, seed)
		local px, py = x0, y0
		local nx, ny = y1 - y0, x0 - x1
		local long = math.sqrt(nx * nx + ny * ny)
		for i = 1, n do
			local u = i / n
			local off = math.sin(i * 2.1 + seed) * 0.009
			local x, y = x0 + (x1 - x0) * u + nx / long * off, y0 + (y1 - y0) * u + ny / long * off
			line(px, py, x, y, c)
			px, py = x, y
		end
	end
	local e, w = EDGE, wide
	side(RED, e - 0.02, e, w - e + 0.015, e + 0.006, 8, 0)
	side(ORANGE, w - e, e - 0.02, w - e - 0.006, 1 - e + 0.015, 5, 1)
	side(GREEN, w - e + 0.02, 1 - e, e - 0.012, 1 - e - 0.006, 8, 2)
	side(BLUE, e, 1 - e + 0.02, e + 0.004, e - 0.016, 5, 3)
	-- a sun (top left)
	local function round(cx, cy, r, n, c)
		local p = {}
		for i = 0, n do
			local a = i / n * 6.6 + 0.4
			p[i + 1] = { cx + math.cos(a) * r * (1 + 0.05 * math.sin(i * 2)), cy + math.sin(a) * r }
		end
		path(c, p)
	end
	round(e + 0.085, e + 0.085, 0.042, 7, YELLOW)
	for i = 0, 5 do
		local a = i * 1.047 + 0.3
		line(e + 0.085 + math.cos(a) * 0.055, e + 0.085 + math.sin(a) * 0.055, e + 0.085 + math.cos(a) * 0.08, e + 0.085 + math.sin(a) * 0.08, ORANGE)
	end
	-- a star in one go (top right)
	local star = {}
	for i = 0, 5 do
		local a = -1.571 + i * 2.513
		star[i + 1] = { w - e - 0.095 + math.cos(a) * 0.06, e + 0.095 + math.sin(a) * 0.06 }
	end
	path(PURPLE, star)
	-- a flower (bottom left)
	local fx, fy = e + 0.09, 1 - e - 0.13
	line(fx, fy + 0.03, fx + 0.004, 1 - e - 0.01, GREEN)
	line(fx, fy + 0.09, fx + 0.04, fy + 0.065, GREEN)
	for i = 0, 4 do
		local a = i * 1.257
		line(fx + math.cos(a) * 0.014, fy + math.sin(a) * 0.014, fx + math.cos(a) * 0.045, fy + math.sin(a) * 0.045, PINK)
	end
	-- your castle, with a flag (bottom right)
	local x, y = w - e - 0.2, 1 - e - 0.015
	path(BLUE, { { x, y }, { x, y - 0.1 }, { x + 0.03, y - 0.1 }, { x + 0.03, y - 0.075 }, { x + 0.12, y - 0.075 }, { x + 0.12, y - 0.1 }, { x + 0.15, y - 0.1 }, { x + 0.15, y } })
	line(x + 0.075, y - 0.075, x + 0.075, y - 0.14, BLUE)
	path(RED, { { x + 0.075, y - 0.14 }, { x + 0.115, y - 0.125 }, { x + 0.075, y - 0.11 } })
	return list
end

local gui, frames, last, going

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "CrayonFrame"
	gui.DisplayOrder = -10 -- (under the HUD)
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	frames = {}
end

function Crayon.Draw()
	local now = os.clock()
	if going or last and now - last < AGAIN then return end
	last = now
	if not gui then build() end
	local size = workspace.CurrentCamera.ViewportSize
	local high = size.Y
	local strokes = Crayon.Strokes(size.X / high)
	for i, l in ipairs(strokes) do
		local f = frames[i]
		if not f then
			f = Instance.new("Frame")
			f.BorderSizePixel = 0
			f.Active = false
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = f
			f.Parent = gui
			frames[i] = f
		end
		f.BackgroundColor3 = l[5]
		f.Rotation = math.deg(math.atan2(l[4] - l[2], l[3] - l[1]))
		f.Visible = false
	end
	for i = #strokes + 1, #frames do frames[i].Visible = false end
	gui.Enabled = true
	local n = #strokes
	local drawn = 0
	going = RunService.RenderStepped:Connect(function()
		local t = os.clock() - now
		if t >= DRAW + STAY + RUB then
			going:Disconnect()
			going = nil
			gui.Enabled = false
			return
		end
		-- (three or four crayons at once: every stroke takes a tenth of the time, one after the other)
		local pen = t / DRAW
		for i = drawn + 1, n do
			local l, f = strokes[i], frames[i]
			local k = math.min((pen - (i - 1) / n * 0.9) / 0.1, 1)
			if k <= 0 then break end
			local dx, dy = (l[3] - l[1]) * k, (l[4] - l[2]) * k
			f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) * high + THICK * high, THICK * high)
			f.Position = UDim2.fromOffset((l[1] + dx / 2) * high, (l[2] + dy / 2) * high)
			f.BackgroundTransparency = 0.12
			f.Visible = true
			if k == 1 then drawn = i end
		end
		local out = (t - DRAW - STAY) / RUB
		if out > 0 then
			for i = 1, n do frames[i].BackgroundTransparency = 0.12 + 0.88 * out end
		end
	end)
end

return Crayon
