-- Artisans Guild: the stock guild registrar text says every charter needs "9 unique player signatures".
-- This server needs 4 signatures for a normal guild (5 people with the founder) and 2 for an Artisans Guild
-- (3 people), so the purchase page shows the right number for the charter being sold.
-- If the server settings MinPetitionSigns or Artisans.CharterSignatures change, update the two numbers below.

local NORMAL_TEXT = "To create a guild you must purchase this charter, get 4 unique player signatures, and return the charter to me.  Please enter the desired name for your guild.";
local ARTISAN_TEXT = "To create an Artisans Guild you must purchase this charter, get 2 unique player signatures, and return the charter to me.  Only characters of level 10 or lower can join an Artisans Guild.  Please enter the desired name for your guild.";

local function ArtisansUpdateRegistrarText()
	if ( not GuildRegistrarPurchaseText ) then
		return;
	end
	local name = GetPetitionItemInfo(1);
	if ( name and string.find(name, "Artisan", 1, true) ) then
		GuildRegistrarPurchaseText:SetText(ARTISAN_TEXT);
	else
		GuildRegistrarPurchaseText:SetText(NORMAL_TEXT);
	end
end

if ( GuildRegistrarPurchaseFrame ) then
	GuildRegistrarPurchaseFrame:HookScript("OnShow", ArtisansUpdateRegistrarText);
end

-- the item name can arrive after the window opens, so refresh when the registrar's list updates
local artisansRegistrarEvents = CreateFrame("Frame");
artisansRegistrarEvents:RegisterEvent("PETITION_VENDOR_SHOW");
artisansRegistrarEvents:RegisterEvent("PETITION_VENDOR_UPDATE");
artisansRegistrarEvents:SetScript("OnEvent", ArtisansUpdateRegistrarText);