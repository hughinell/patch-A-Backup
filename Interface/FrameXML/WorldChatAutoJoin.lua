-- World chat auto-join (Dali, 2026-12-27: "make every player on startup auto join world").
-- Every character is put into the server-wide "World" channel a few seconds after it logs in, unless it is in it
-- already. A character that left the channel is put back in at its next login.
--
-- This has to happen here, in the game, and not on the server: a channel only shows in a chat window when the
-- game itself asked to join it. (The server used to put every character into a "Global" channel on its own side;
-- no game ever showed it, so nobody could read it or talk in it.) The join below is the game's own /join command,
-- so it does exactly what typing "/join World" does, in the main chat window.
--
-- The join waits until the game's own channels (General and the others, plus the saved ones) have come in and
-- nothing has changed for a few seconds, so World does not take the number of one of them. Inside a dungeon no
-- such channel ever comes; there it stops waiting after half a minute and joins anyway.

local CHANNEL_NAME = "World";
local SETTLE_SECONDS = 4;
local GIVE_UP_SECONDS = 30;

local waited = 0;
local quiet = 0;
local lastCount = -1;

-- GetChannelList returns number, name, number, name, ...; only the names are text
local function IsInChannel(name, ...)
	name = strlower(name);
	for i = 1, select("#", ...) do
		local value = select(i, ...);
		if ( type(value) == "string" and strlower(value) == name ) then
			return true;
		end
	end
	return false;
end

local frame = CreateFrame("Frame");
frame:Hide();

frame:SetScript("OnUpdate", function(self, elapsed)
	waited = waited + elapsed;
	local count = select("#", GetChannelList());
	if ( count ~= lastCount ) then
		lastCount = count;
		quiet = 0;
	else
		quiet = quiet + elapsed;
	end
	if ( (count > 0 and quiet >= SETTLE_SECONDS) or waited >= GIVE_UP_SECONDS ) then
		self:Hide();
		if ( not IsInChannel(CHANNEL_NAME, GetChannelList()) ) then
			SlashCmdList["JOIN"](CHANNEL_NAME);
		end
	end
end);

-- once per login (and per interface reload), not at every loading screen
frame:RegisterEvent("PLAYER_ENTERING_WORLD");
frame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD");
	waited, quiet, lastCount = 0, 0, -1;
	self:Show();
end);
