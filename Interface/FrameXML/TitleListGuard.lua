-- Title list guard (Dali, 2026-12-29: "Build the guard").
-- At login the 64-bit client once took a title for known that has no name. The character window's title list then
-- stopped with "PaperDollFrame.lua:2608: bad argument #1 to 'strtrim'". A title without a name now counts as not
-- known, so the list skips it and is built to its end.

local StockIsTitleKnown = IsTitleKnown;

function IsTitleKnown(id)
	local known = StockIsTitleKnown(id);
	if ( known and known ~= 0 and not GetTitleName(id) ) then
		return 0;
	end
	return known;
end
