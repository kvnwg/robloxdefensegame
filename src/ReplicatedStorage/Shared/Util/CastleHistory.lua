-- CastleHistory: what a player did to the castle, to take it back and do it again (castle step 2, the build screen:
-- docs/design-review/castle/BUILD.md part G). Plain tables, no Instances; Services.CastleService keeps one a player and run.
-- A step is everything one press did: a wall, a whole row, a part that was taken down with all that stood on it, a design.
--
--   New() -> h                    h.Undo, h.Redo = { step }, the newest last
--   Note(h, step)                 it was done just now: what was taken back before can't be done again. Keeps the last
--       GameConfig.Castle.Steps
--       step = { Parts = { { Id, From = part or nil, To = part or nil } }, Ways = { { Key, From = { shut, open }, To = { shut, open } } }
--                Hung = { { Part = Id, Mount, Now = PlacedId } } }        turrets that lost their place, and where they lie now
--                Look = true: only what they look like (CastleState.Wear): that can be taken back in a fight too
--   More(h, step, Id, part)       a design grows on: one part more of a step that was noted
--   Peek(h, back) -> step, list   the step to take back (back) or to do again; list = what CastleState.Change takes for it
--   Done(h, back)                 it is taken back (or done again): it goes over to the other pile
--   Refused(h, back) -> skip      it couldn't be: the first time it stays (whatever is in the way may go), the second time in
--       a row it is dropped, so that nobody is stuck on it
--   Drop(h, back)                 that step can't be done any more at all (a part of it is gone)
local Shared = script.Parent.Parent
local STEPS = require(Shared:WaitForChild("Data"):WaitForChild("GameConfig")).Castle.Steps

local CastleHistory = {}

function CastleHistory.New()
	return { Undo = {}, Redo = {} }
end

function CastleHistory.Note(h, step)
	table.insert(h.Undo, step)
	if #h.Undo > STEPS then table.remove(h.Undo, 1) end
	table.clear(h.Redo)
	h.Stuck = nil
end

function CastleHistory.More(h, step, id, part)
	table.insert(step.Parts, { Id = id, To = table.clone(part) })
	h.Stuck = nil
end

local function pile(h, back) return back and h.Undo or h.Redo, back and h.Redo or h.Undo end

function CastleHistory.Peek(h, back: boolean)
	local from = pile(h, back)
	local step = from[#from]
	if not step then return nil end
	local list = {}
	for _, c in ipairs(step.Parts) do
		-- (clones: CastleState keeps what it is given)
		local to
		if back then to = c.From else to = c.To end
		to = to and table.clone(to) or nil
		if to and c.From and c.To and c.From.Room ~= c.To.Room then to.Room = to.Room or false end -- (it became a special room, or a plain one)
		if to and c.From and c.To and c.From.Trim ~= c.To.Trim then to.Trim = to.Trim or "" end
		table.insert(list, { Id = c.Id, To = to })
	end
	return step, list
end

function CastleHistory.Done(h, back: boolean)
	local from, to = pile(h, back)
	table.insert(to, table.remove(from))
	h.Stuck = nil
end

function CastleHistory.Drop(h, back: boolean)
	table.remove((pile(h, back)))
	h.Stuck = nil
end

function CastleHistory.Refused(h, back: boolean): boolean
	local from = pile(h, back)
	local step = from[#from]
	if h.Stuck == step then
		CastleHistory.Drop(h, back)
		return true
	end
	h.Stuck = step
	return false
end

return CastleHistory
