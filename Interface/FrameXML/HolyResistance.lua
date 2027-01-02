-- Holy resistance on the character sheet (Dali, 2026-12-30: "beneath the shadow resist you could a small holy resist
-- marker"). Holy resistance counts for players on our server, but the stock sheet only shows the other five schools.
-- A sixth icon below Shadow, built like the stock ones: its ID is the school, and the game's own
-- PaperDollFrame_SetResistances fills in the number and the tooltip because the count is now six.

local frame = CreateFrame("Frame", "MagicResFrame6", CharacterResistanceFrame, "MagicResistanceFrameTemplate");
frame:SetID(1);
frame:SetPoint("TOP", MagicResFrame5, "BOTTOM", 0, 0);

local icon = frame:CreateTexture(nil, "BACKGROUND");
icon:SetTexture("Interface\\PaperDollInfoFrame\\UI-Character-HolyResistance");
icon:SetTexCoord(0, 1, 0, 0.90625);
icon:SetAllPoints(frame);

local text = frame:CreateFontString("MagicResText6", "BACKGROUND", "GameFontHighlightSmall");
text:SetPoint("BOTTOM", frame, "BOTTOM", 0, 3);

NUM_RESISTANCE_TYPES = 6;
