-- CastleToughUI: how tough the castle is and which roll makes it so (helper, no Start; user, 2026-12-31: "with the stuctures u get").
-- The best structure of the run counts (Services.CastleService; RunState CastleTough, CastleToughFrom, CastleNext, CastleNextFrom). A
-- better roll: the number climbs in the break in which it starts to count, or when one looks at it the next time, with a tick
-- for each step, and the picture turns over to the new one. No pop-up. Numbers: Data.CastleBuild.Tough.
--   Card(parent) -> { Layout(right, top, k, touch), Show(on) }      top right in the build screen: picture, tier, number, name
--   Tag(button)      a small shield with the number on the roll bar's STRUCTURES button (only with GameConfig.Castle.On)
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = RS:WaitForChild("Shared")
local BUILD = require(Shared:WaitForChild("Data"):WaitForChild("CastleBuild"))
local GameConfig = require(Shared.Data:WaitForChild("GameConfig"))
local CastleTough = require(Shared:WaitForChild("Util"):WaitForChild("CastleTough"))
local NumberFormat = require(Shared.Util:WaitForChild("NumberFormat"))
local UIKit = require(script.Parent.UIKit)
local ItemPicture = require(script.Parent.ItemPicture)
local RarityText = require(script.Parent.RarityText)
local Glyphs = require(script.Parent.CastleGlyphs)

local TOUGH, SAY = BUILD.Tough, BUILD.Say
local T, C, SP = UIKit.T, UIKit.T.Color, UIKit.T.Space
local new = UIKit.new

local CastleToughUI = {}

local function runState() return RS:FindFirstChild("RunState") end
local function read(name)
	local rs = runState()
	return rs and rs:GetAttribute(name)
end
local function sfx(name, o)
	pcall(function() require(script.Parent.AudioController).Play(name, o) end)
end

local function short(n) return NumberFormat.Short(math.floor(n + 0.5)) end

-- the number goes up to what it is now: ticks that get higher, then it lands. alive() = is it still to be seen?
local function climb(label, from, to, alive)
	UIKit.tweenNumber(label, from, to, short, TOUGH.Climb)
	local n = math.floor(TOUGH.Climb / TOUGH.Tick)
	for i = 1, n do
		if not alive() then return end
		sfx("RollTick", { Volume = 0.4, Speed = 0.8 + i / n * 0.9 })
		task.wait(TOUGH.Tick)
	end
	if not alive() then return end
	sfx("AssembleLock", { Volume = 0.6, Speed = 1.15 })
	UIKit.punch(label, 1.3, 0.24)
end

---------------------------------------------------------------- IN THE BUILD SCREEN

function CastleToughUI.Card(parent)
	local card = {}
	local box = new("Frame", { Name = "Tough", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(10, 10) }, parent)
	local tile = new("Frame", { Name = "Tile", BackgroundColor3 = C.Panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5) }, box)
	UIKit.corner(tile, T.Radius.M)
	local edge = UIKit.stroke(tile, T.Stroke.Outline + 1, C.Ink)
	local scale = new("UIScale", { Name = "TurnScale" }, tile)
	local function text(name, max, color)
		return UIKit.label(box, { Name = name, Max = max, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 })
	end
	local number = text("Number", TOUGH.Number)
	local word = text("Word", 15, C.TextDim)
	word.Text = "TOUGHNESS"
	local from = text("From", 15)
	local later = text("Later", 15, C.Green)
	local tier = UIKit.label(box, { Name = "Tier", Max = 15, ZIndex = 7 })

	local shown, seen, seenFrom = false, nil, nil
	local size, drawn = 0, nil

	-- the roll it comes from: its picture on the stage of its tier (nothing rolled yet: a castle)
	local function picture(source)
		if drawn == source .. size then return end
		drawn = source .. size
		for _, d in ipairs(tile:GetChildren()) do if d.Name == "Stage" or d.Name == "Glyph" then d:Destroy() end end
		local item, mutation = CastleTough.Read(source)
		RarityText.Apply(tier, nil)
		tier.Text = ""
		if item then
			ItemPicture.Stage(tile, item, mutation, { Size = UDim2.fromScale(1, 1), Aspect = 1 })
			tier.Text = string.upper(item.Rarity)
			RarityText.Apply(tier, item.Rarity)
			from.Text = SAY.Best:format(ItemPicture.Name(item, mutation))
			from.TextColor3 = C.Text
		else
			Glyphs.Draw(tile, "Castle", size * 0.5, { Color = C.TextFaint })
			from.Text = SAY.First
			from.TextColor3 = C.TextDim
		end
		edge.Color = C.Ink
	end

	local run = 0
	local function refresh()
		if not shown then return end
		local tough, source = read("CastleTough"), read("CastleToughFrom") or ""
		box.Visible = tough ~= nil
		if not tough then
			seen, seenFrom = nil, nil
			return
		end
		local coming = read("CastleNext")
		local text2 = coming and SAY.Later:format(short(coming)) or ""
		if later.Text ~= text2 then
			later.Text = text2
			if coming then UIKit.punch(later, 0.5, 0.2) end
		end
		if seen == tough and seenFrom == source then return picture(source) end
		run += 1
		local my = run
		local was = seen
		seen, seenFrom = tough, source
		if not was or was >= tough then
			UIKit.numberTo(number, tough, short, { Instant = true })
			return picture(source)
		end
		UIKit.numberTo(number, was, short, { Instant = true })
		task.spawn(function()
			local function alive() return shown and my == run end
			task.wait(TOUGH.Wait)
			if not alive() then return end
			TweenService:Create(scale, TweenInfo.new(TOUGH.Turn, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
			task.wait(TOUGH.Turn)
			picture(source)
			TweenService:Create(scale, TweenInfo.new(TOUGH.Turn * 2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			UIKit.punch(tier, 0.4, 0.24)
			climb(number, was, tough, alive)
		end)
	end

	function card.Layout(right, top, k, touch)
		size = touch and TOUGH.TouchTile or math.floor(TOUGH.Tile * k + 0.5)
		local wide = touch and TOUGH.TouchText or TOUGH.Text * k
		local h = size
		box.Position, box.Size = UDim2.fromOffset(right, top), UDim2.fromOffset(size + SP.M + wide, h)
		tile.Position, tile.Size = UDim2.new(1, -size / 2, 0, size / 2), UDim2.fromOffset(size, size)
		tier.AnchorPoint = Vector2.new(0.5, 0.5)
		tier.Position, tier.Size = UDim2.new(1, -size / 2, 0, size + 1), UDim2.fromOffset(size + 24, touch and 15 or 18 * k)
		local function line(l, y, high)
			l.AnchorPoint, l.Position, l.Size = Vector2.new(1, 0), UDim2.new(1, -(size + SP.M), 0, y * h), UDim2.fromOffset(wide, high * h)
		end
		line(number, -0.08, 0.56)
		line(word, 0.46, 0.2)
		line(from, 0.68, 0.2)
		line(later, 0.92, 0.2)
		if shown then
			local source = read("CastleToughFrom") or ""
			if seenFrom == source then picture(source) end
		end
	end

	function card.Show(on)
		if on == shown then return end
		shown = on
		scale.Scale = 1
		if on then refresh() else run += 1 end
	end

	task.spawn(function()
		local rs = RS:WaitForChild("RunState")
		for _, name in ipairs({ "CastleTough", "CastleToughFrom", "CastleNext" }) do
			rs:GetAttributeChangedSignal(name):Connect(function() task.defer(refresh) end) -- (all of them are there then)
		end
	end)
	card.Frame = box
	return card
end

---------------------------------------------------------------- ON THE STRUCTURES BUTTON

function CastleToughUI.Tag(button)
	if not GameConfig.Castle.On then return end
	local h = TOUGH.Tag
	local tag = new("Frame", { Name = "ToughTag", BackgroundColor3 = C.Panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.16, 0, 0.06, 0),
		Size = UDim2.fromOffset(h * 2, h), ZIndex = 7, Visible = false }, button)
	UIKit.corner(tag, T.Radius.S)
	local edge = UIKit.stroke(tag, T.Stroke.Outline, C.Ink)
	Glyphs.Draw(tag, "Shield", h * 0.6, { Position = UDim2.new(0, h * 0.5, 0.5, 0), Edge = 0, ZIndex = 8 })
	local label = UIKit.label(tag, { Name = "Number", Max = 15, Position = UDim2.fromOffset(h * 0.9, 1), Size = UDim2.new(1, -h * 0.9 - 4, 1, -2), ZIndex = 8 })
	local seen, run = nil, 0
	local function refresh()
		local tough = read("CastleTough")
		tag.Visible = tough ~= nil
		if not tough then
			seen = nil
			return
		end
		edge.Color = read("CastleNext") and C.Green or C.Ink -- (a better one was rolled: it counts after this wave)
		if seen == tough then return end
		local was = seen
		seen = tough
		run += 1
		local my = run
		tag.Size = UDim2.fromOffset(h * 0.9 + 8 + #short(tough) * 10, h)
		if not was or was >= tough then return UIKit.numberTo(label, tough, short, { Instant = true }) end
		UIKit.numberTo(label, was, short, { Instant = true })
		task.spawn(function()
			local gui = button:FindFirstAncestorOfClass("ScreenGui")
			local function alive() return my == run and (not gui or gui.Enabled) end
			task.wait(TOUGH.Wait)
			if not alive() then return UIKit.numberTo(label, tough, short, { Instant = true }) end
			UIKit.punch(tag, 1.6, TOUGH.Climb + 0.2) -- (bigger while it climbs)
			climb(label, was, tough, alive)
		end)
	end
	task.spawn(function()
		local rs = RS:WaitForChild("RunState")
		for _, name in ipairs({ "CastleTough", "CastleNext" }) do rs:GetAttributeChangedSignal(name):Connect(function() task.defer(refresh) end) end
		refresh()
	end)
	return tag
end

return CastleToughUI
