-- CastleBuild: the numbers of the castle's build screen (castle step 2, docs/design-review/castle/BUILD.md part G). Colours, corners,
-- strokes and type come from UIKit.T; what is here is only this screen's. Used by Util.CastlePreview and the controllers CastleBuild*.
return {
	-- what is worked out before a part is placed (Util.CastlePreview)
	Preview = {
		RowFrom = 12, -- studs one has to pull before a wall becomes a row
		RowKeep = 0.06, -- how much nearer another direction has to be before a row swings over to it
		RowRound = 0.35, -- a part of the row appears when the pointer is this far (of a part) before its end
		RowMost = 24, -- parts in one row
		PegFoot = 4, PegEvery = 9, PegHigh = 6, -- the marks where a turret can hang: for a turret this wide, so far apart, so high
	},
}
