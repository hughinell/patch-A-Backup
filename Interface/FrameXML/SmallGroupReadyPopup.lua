-- Dungeon Finder ready popup for groups of three or four (Dali, 2026-12-30: "fix the lua issue").
-- The client always reports five group members, so after accepting, the popup also drew the empty places of a small
-- group and stopped with "LFGFrame.lua:337: Unknown role: UNKNOWN". An empty place has no role and is hidden now.

local StockUpdateIcon = LFDDungeonReadyStatus_UpdateIcon;

function LFDDungeonReadyStatus_UpdateIcon(button)
	local _, role = GetLFGProposalMember(button:GetID());
	if ( not role or role == "UNKNOWN" ) then
		button:Hide();
		return;
	end
	StockUpdateIcon(button);
end
