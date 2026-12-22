-- Masterwork crafting: marks the recipes this character has mastered in the profession window with a star, and
-- shows the bonus they chose with Artisan's Flux under the selected recipe.
-- The list comes from the server (masterwork_crafting.cpp) as addon messages, whispered to ourselves:
--   we send  "LOAMW" "list"                                   after login and after a UI reload
--   it sends "LOAMW" "R"                                      forget the list
--            "LOAMW" "A<item>:<bonus>,<item>:<bonus>,..."     add (also sent when a new item is mastered)
-- bonus: 0 Stamina, 1 Strength, 2 Agility, 3 Intellect

local PREFIX = "LOAMW";
local BONUS_NAMES = { [0] = "Stamina", [1] = "Strength", [2] = "Agility", [3] = "Intellect" };
local STAR_TEXTURE = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1";

local mastered = {};	-- item id -> bonus
local hooked = false;
local requested = false;

-- the bonus of the item a recipe makes, nil when it is not mastered (or the window shows someone else's profession)
local function MasterworkBonusOfSkill(skillIndex)
	if ( not skillIndex or skillIndex < 1 or ( IsTradeSkillLinked and IsTradeSkillLinked() ) ) then
		return nil;
	end
	local link = GetTradeSkillItemLink(skillIndex);
	local itemId = link and tonumber(string.match(link, "item:(%d+)"));
	return itemId and mastered[itemId];
end

-- a star in front of every mastered recipe of the list (the spot where a category shows its plus or minus)
local function MasterworkUpdateList()
	for i = 1, ( TRADE_SKILLS_DISPLAYED or 8 ) do
		local button = _G["TradeSkillSkill"..i];
		if ( button ) then
			local bonus = nil;
			if ( button:IsShown() ) then
				local skillIndex = button:GetID();
				local _, skillType = GetTradeSkillInfo(skillIndex);
				if ( skillType and skillType ~= "header" ) then
					bonus = MasterworkBonusOfSkill(skillIndex);
				end
			end
			local star = button.masterworkStar;
			if ( bonus ) then
				if ( not star ) then
					star = button:CreateTexture(nil, "OVERLAY");
					star:SetTexture(STAR_TEXTURE);
					star:SetWidth(12);
					star:SetHeight(12);
					star:SetPoint("LEFT", button, "LEFT", 5, 0);
					button.masterworkStar = star;
				end
				star:Show();
			elseif ( star ) then
				star:Hide();
			end
		end
	end
end

-- "Masterwork: +5 Stamina" above the reagents of the selected recipe, in the place of the recipe's description
local function MasterworkUpdateDetail()
	if ( not TradeSkillDescription or not TradeSkillReagentLabel ) then
		return;
	end
	local skillIndex = GetTradeSkillSelectionIndex();
	local bonus = MasterworkBonusOfSkill(skillIndex);
	if ( not bonus ) then
		return;
	end
	local line = "|cffffd100Masterwork: +5 "..( BONUS_NAMES[bonus] or "?" ).."|r";
	local description = GetTradeSkillDescription(skillIndex);
	if ( description and description ~= "" and description ~= " " ) then
		line = description.."\n\n"..line;
	end
	TradeSkillDescription:SetText(line);
	TradeSkillReagentLabel:SetPoint("TOPLEFT", "TradeSkillDescription", "BOTTOMLEFT", 0, -10);
end

-- the profession window is loaded the first time it opens
local function MasterworkHookTradeSkill()
	if ( hooked or not TradeSkillFrame_Update or not TradeSkillFrame_SetSelection ) then
		return;
	end
	hooked = true;
	hooksecurefunc("TradeSkillFrame_Update", MasterworkUpdateList);
	hooksecurefunc("TradeSkillFrame_SetSelection", MasterworkUpdateDetail);
end

local masterworkEvents = CreateFrame("Frame");
masterworkEvents:RegisterEvent("PLAYER_ENTERING_WORLD");
masterworkEvents:RegisterEvent("ADDON_LOADED");
masterworkEvents:RegisterEvent("CHAT_MSG_ADDON");
masterworkEvents:SetScript("OnEvent", function(self, event, arg1, arg2, arg3, arg4)
	if ( event == "ADDON_LOADED" ) then
		if ( arg1 == "Blizzard_TradeSkillUI" ) then
			MasterworkHookTradeSkill();
		end
	elseif ( event == "PLAYER_ENTERING_WORLD" ) then
		MasterworkHookTradeSkill();
		if ( not requested ) then
			requested = true;
			SendAddonMessage(PREFIX, "list", "WHISPER", UnitName("player"));
		end
	elseif ( event == "CHAT_MSG_ADDON" ) then
		-- only our own whisper counts: another player could send the same prefix
		if ( arg1 ~= PREFIX or arg3 ~= "WHISPER" or arg4 ~= UnitName("player") or not arg2 ) then
			return;
		end
		local op = string.sub(arg2, 1, 1);
		if ( op == "R" ) then
			mastered = {};
		elseif ( op == "A" ) then
			for itemId, bonus in string.gmatch(string.sub(arg2, 2), "(%d+):(%d+)") do
				mastered[tonumber(itemId)] = tonumber(bonus);
			end
		else
			return;
		end
		if ( hooked and TradeSkillFrame and TradeSkillFrame:IsShown() ) then
			TradeSkillFrame_Update();
			MasterworkUpdateDetail();
		end
	end
end);
