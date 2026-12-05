-- Closed continents (Dali, 2026-12-02): Outland, Northrend and the Isle of Quel'Danas are closed on the server
-- (closed_continents.cpp + rev_1802290000000000000.sql), so the world map stops offering them:
--   * Outland and Northrend are left out of the continent list, and the zoomed-out view with the Outland button
--     is skipped (zooming out stops at Azeroth).
--   * Isle of Quel'Danas is left out of the Eastern Kingdoms zone list, and hovering or clicking it on the
--     Eastern Kingdoms map does nothing. The same goes for Northrend on the Azeroth map.
--   * If a closed map gets shown some other way, the map moves back to Azeroth (or to Eastern Kingdoms for
--     Quel'Danas), unless the player is standing on that map (a GM visiting).
-- The Blood Elf and Draenei zones are listed under Eastern Kingdoms and Kalimdor and are not touched.
-- The world map XML binds its handlers by reference, so the buttons are re-bound below, not only the globals.

local CLOSED_CONTINENTS = { [3] = true, [4] = true }; -- Outland, Northrend (WorldMapContinent ids)
local CLOSED_MAP_FILES = { ["Sunwell"] = true }; -- Isle of Quel'Danas (WorldMapArea 499)
local CLOSED_AREA_NAMES = { ["Outland"] = true, ["Northrend"] = true, ["Isle of Quel'Danas"] = true }; -- enUS names

local continentButtonOf = {}; -- continent id -> its button position in the filtered list
local zoneButtonOf = {}; -- zone index -> its button position in the filtered list
local hoveringClosedArea = false;

local function IsCosmicView()
	return GetCurrentMapContinent() == WORLDMAP_COSMIC_ID and not GetMapInfo();
end

local function IsWorldView()
	return GetCurrentMapContinent() == WORLDMAP_WORLD_ID and GetCurrentMapZone() == WORLDMAP_WORLD_ID and not GetMapInfo();
end

local function PlayerIsOnShownMap()
	local x, y = GetPlayerMapPosition("player");
	return x ~= 0 or y ~= 0;
end

-- Continent dropdown

local function ClosedContinents_ContinentButton_OnClick(self)
	UIDropDownMenu_SetSelectedID(WorldMapContinentDropDown, self:GetID());
	SetMapZoom(self.value);
end

function WorldMapFrame_LoadContinents(...)
	local info = UIDropDownMenu_CreateInfo();
	local position = 0;
	continentButtonOf = {};
	for i = 1, select("#", ...), 1 do
		if ( not CLOSED_CONTINENTS[i] ) then
			position = position + 1;
			continentButtonOf[i] = position;
			info.text = select(i, ...);
			info.value = i;
			info.func = ClosedContinents_ContinentButton_OnClick;
			info.checked = nil;
			UIDropDownMenu_AddButton(info);
		end
	end
end

function WorldMapContinentsDropDown_Update()
	UIDropDownMenu_Initialize(WorldMapContinentDropDown, WorldMapContinentsDropDown_Initialize);
	UIDropDownMenu_SetWidth(WorldMapContinentDropDown, 130);

	local position = continentButtonOf[GetCurrentMapContinent()];
	if ( position ) then
		UIDropDownMenu_SetSelectedID(WorldMapContinentDropDown, position);
	else
		UIDropDownMenu_ClearAll(WorldMapContinentDropDown);
	end
end

-- Zone dropdown

local function ClosedContinents_ZoneButton_OnClick(self)
	UIDropDownMenu_SetSelectedID(WorldMapZoneDropDown, self:GetID());
	SetMapZoom(GetCurrentMapContinent(), self.value);
end

function WorldMapFrame_LoadZones(...)
	local info = UIDropDownMenu_CreateInfo();
	local position = 0;
	zoneButtonOf = {};
	for i = 1, select("#", ...), 1 do
		local name = select(i, ...);
		if ( not CLOSED_AREA_NAMES[name] ) then
			position = position + 1;
			zoneButtonOf[i] = position;
			info.text = name;
			info.value = i;
			info.func = ClosedContinents_ZoneButton_OnClick;
			info.checked = nil;
			UIDropDownMenu_AddButton(info);
		end
	end
end

function WorldMapZoneDropDown_Update()
	UIDropDownMenu_Initialize(WorldMapZoneDropDown, WorldMapZoneDropDown_Initialize);
	UIDropDownMenu_SetWidth(WorldMapZoneDropDown, 130);

	local continent = GetCurrentMapContinent();
	if ( (continent == WORLDMAP_WORLD_ID) or (continent == WORLDMAP_COSMIC_ID) or CLOSED_CONTINENTS[continent] ) then
		UIDropDownMenu_ClearAll(WorldMapZoneDropDown);
	else
		UIDropDownMenu_SetSelectedID(WorldMapZoneDropDown, zoneButtonOf[GetCurrentMapZone()] or 0);
	end
end

-- Zoom out stops at the Azeroth map instead of going on to the view with the Outland button.

local StockZoomOut = WorldMapZoomOutButton_OnClick;

function WorldMapZoomOutButton_OnClick()
	if ( IsWorldView() ) then
		WorldMapTooltip:Hide();
		return;
	end
	StockZoomOut();
end

WorldMapZoomOutButton:SetScript("OnClick", WorldMapZoomOutButton_OnClick);
WorldMapMagnifyingGlassButton:SetScript("OnClick", WorldMapZoomOutButton_OnClick);
OutlandButton:SetScript("OnClick", nil);

-- Hovering a closed land shows no highlight or name, and clicking it does nothing.

WorldMapButton:HookScript("OnUpdate", function()
	hoveringClosedArea = (WorldMapFrame.areaName ~= nil) and (CLOSED_AREA_NAMES[WorldMapFrame.areaName] == true);
	if ( hoveringClosedArea ) then
		WorldMapFrame.areaName = nil;
		WorldMapHighlight:Hide();
		if ( not WorldMapFrame.poiHighlight ) then
			WorldMapFrameAreaLabel:SetText(nil);
		end
	end
end);

WorldMapButton:SetScript("OnMouseUp", function(self, mouseButton)
	if ( mouseButton == "LeftButton" and hoveringClosedArea ) then
		CloseDropDownMenus();
		return;
	end
	WorldMapButton_OnClick(self, mouseButton);
end);

-- Safety net: any other way onto a closed map moves the map back.

local function IsShownMapClosed()
	if ( IsCosmicView() ) then
		return true;
	end
	if ( CLOSED_CONTINENTS[GetCurrentMapContinent()] ) then
		return true;
	end
	local mapFileName = GetMapInfo();
	return (mapFileName ~= nil) and (CLOSED_MAP_FILES[mapFileName] == true);
end

hooksecurefunc("WorldMapFrame_UpdateMap", function()
	if ( not IsShownMapClosed() or PlayerIsOnShownMap() ) then
		return;
	end
	if ( CLOSED_MAP_FILES[GetMapInfo() or ""] ) then
		SetMapZoom(GetCurrentMapContinent());
	else
		SetMapZoom(WORLDMAP_WORLD_ID);
	end
end);
