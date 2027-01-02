-- Boutique try-on panel (loaded through FrameXML.toc).
--
-- When the shop window of a boutique vendor opens, a panel appears beside it: the player's own character in
-- underwear and plain trousers on a model that can be turned, slot buttons on both sides of it as on the character
-- sheet, and the vendor's goods as a list. A slot button narrows the list to the pieces for that slot. A click on a
-- piece puts it on the model, a second click takes it off, so a whole outfit can be put together before buying.
-- A right-click buys one piece; a button buys everything that is tried on.
--
-- Everything is read from the open shop window, so the server needs nothing but an ordinary vendor. To make another
-- vendor a boutique, add its creature entry to BOUTIQUE_VENDORS.
--
-- A vendor in CRAFTED_VENDORS also gets a tick box, "Made by crafters". With it ticked the list shows the cosmetic
-- clothes our own recipes make instead of the goods (BoutiqueCrafted.lua, written by a script from the server's
-- database; no stat gear, no weapons). They are not for sale. They can be tried on like the rest, and their tooltip
-- names the profession and says roughly where the recipe is found.
--
-- The whole file runs inside pcall: a mistake in here prints one red chat line instead of disturbing the interface.

local BoutiqueTryOn_ok, BoutiqueTryOn_err = pcall(function()

local BOUTIQUE_VENDORS = {
    [97609] = true,   -- Ilyena Moonthread, The Park, Stormwind
    [97610] = true,   -- Elandor Dawnthread, shirts, beside her
    [97616] = true,   -- Aerin Solarspark, Valley of Strength, Orgrimmar
    [97617] = true,   -- Tamuk Broadcollar, shirts, one floor below her
}

-- Vendors whose window can also show what crafters make.
local CRAFTED_VENDORS = {
    [97609] = true,   -- Ilyena Moonthread
    [97616] = true,   -- Aerin Solarspark
}

local ROW_HEIGHT = 28
local VISIBLE_ROWS = 10
local LIST_LEFT = 348
local LIST_WIDTH = 270
local SLOT_SIZE = 36

-- The slot buttons beside the model: the group they stand for, the character sheet's slot (for its empty picture),
-- and where they sit (column 1 left of the model, column 2 right of it).
local SLOTS = {
    { group = "Head",      token = "HeadSlot",          column = 1, row = 1 },
    { group = "Shoulders", token = "ShoulderSlot",      column = 1, row = 2 },
    { group = "Back",      token = "BackSlot",          column = 1, row = 3 },
    { group = "Chest",     token = "ChestSlot",         column = 1, row = 4 },
    { group = "Shirt",     token = "ShirtSlot",         column = 1, row = 5 },
    { group = "Tabard",    token = "TabardSlot",        column = 1, row = 6 },
    { group = "Wrists",    token = "WristSlot",         column = 1, row = 7 },
    { group = "Hands",     token = "HandsSlot",         column = 2, row = 1 },
    { group = "Waist",     token = "WaistSlot",         column = 2, row = 2 },
    { group = "Legs",      token = "LegsSlot",          column = 2, row = 3 },
    { group = "Feet",      token = "FeetSlot",          column = 2, row = 4 },
    { group = "Main Hand", token = "MainHandSlot",      column = 2, row = 5 },
    { group = "Off Hand",  token = "SecondaryHandSlot", column = 2, row = 6 },
    { group = "Ranged",    token = "RangedSlot",        column = 2, row = 7 },
}

-- Slot groups in the order of the list. One piece of each group can be tried on at a time.
local GROUPS = {
    "Head", "Shoulders", "Back", "Chest", "Shirt", "Tabard", "Wrists", "Hands", "Waist", "Legs", "Feet",
    "Main Hand", "Off Hand", "Ranged",
}
local GROUP_ORDER = {}
for position, name in ipairs(GROUPS) do
    GROUP_ORDER[name] = position
end
local OTHER_GOODS = "Other goods"

-- Plain trousers the model wears until the player tries on a leg piece (Dali, 2026-12-24: "draw pants on the models
-- permanently until the player selects a pair"): tops are judged over trousers, not over underwear, and no bare
-- strip shows between a top and low underwear. A stock piece every game has (Tuxedo Pants). It is not for sale
-- here and never part of what is bought. Left off under a dress or robe, whose bare legs belong to its look.
local DEFAULT_LEGS = 10035
local DEFAULT_LEGS_LINK = "|cffffffff|Hitem:" .. DEFAULT_LEGS .. ":0:0:0:0:0:0:0:0|h[Tuxedo Pants]|h|r"
local CHEST_SLOT, LEGS_SLOT = 5, 7   -- the character's own chest and legs slots
local STILL_ARRIVING = "Still arriving"   -- the server has not told the game about these items yet

local GROUP_OF = {
    INVTYPE_HEAD = "Head", INVTYPE_SHOULDER = "Shoulders", INVTYPE_CLOAK = "Back",
    INVTYPE_CHEST = "Chest", INVTYPE_ROBE = "Chest", INVTYPE_BODY = "Shirt", INVTYPE_TABARD = "Tabard",
    INVTYPE_WRIST = "Wrists", INVTYPE_HAND = "Hands", INVTYPE_WAIST = "Waist", INVTYPE_LEGS = "Legs",
    INVTYPE_FEET = "Feet",
    INVTYPE_WEAPON = "Main Hand", INVTYPE_2HWEAPON = "Main Hand", INVTYPE_WEAPONMAINHAND = "Main Hand",
    INVTYPE_WEAPONOFFHAND = "Off Hand", INVTYPE_SHIELD = "Off Hand", INVTYPE_HOLDABLE = "Off Hand",
    INVTYPE_RANGED = "Ranged", INVTYPE_RANGEDRIGHT = "Ranged", INVTYPE_THROWN = "Ranged",
}

-- The numbers BoutiqueCrafted.lua uses for the slot of a piece (the server's inventory types).
local INVENTORY_TYPE = {
    [1] = "INVTYPE_HEAD", [3] = "INVTYPE_SHOULDER", [4] = "INVTYPE_BODY", [5] = "INVTYPE_CHEST",
    [6] = "INVTYPE_WAIST", [7] = "INVTYPE_LEGS", [8] = "INVTYPE_FEET", [9] = "INVTYPE_WRIST", [10] = "INVTYPE_HAND",
    [13] = "INVTYPE_WEAPON", [14] = "INVTYPE_SHIELD", [15] = "INVTYPE_RANGED", [16] = "INVTYPE_CLOAK",
    [17] = "INVTYPE_2HWEAPON", [19] = "INVTYPE_TABARD", [20] = "INVTYPE_ROBE", [21] = "INVTYPE_WEAPONMAINHAND",
    [22] = "INVTYPE_WEAPONOFFHAND", [23] = "INVTYPE_HOLDABLE", [25] = "INVTYPE_THROWN", [26] = "INVTYPE_RANGEDRIGHT",
}

local HINT_SALE = "Pick a slot beside the model. Click a piece to try it on, again to take it off. "
    .. "Right-click to buy it."
local HINT_CRAFTED = "Made by crafters, not sold here. Click a piece to try it on. "
    .. "Its tooltip says where the recipe is found."

local floor = math.floor

local goods = {}          -- everything the vendor sells, in list order
local goodsByIndex = {}   -- [shop slot] = entry of goods
local goodsById = {}      -- [item] = entry of goods
local crafted = {}        -- the pieces crafters make, in list order
local craftedById = {}    -- [item] = entry of crafted
local showCrafted = false -- false: the list shows the goods for sale; true: the pieces crafters make
local askQueue = {}       -- pieces crafters make that the game has not heard of yet
local groupCount = {}     -- [group] = how many pieces the list has for it
local rows = {}           -- the list as shown: { header = "Head" } or { item = <entry of goods or crafted> }
local worn = {}           -- [group] = item of the piece that is tried on
local filter = nil        -- nil: the list shows everything; a group: only the pieces for that slot
local overOwnGear = false -- false: on the bare character; true: over what the character wears
local retries = 0         -- list rebuilds left while item names and slots are still arriving
local redress = 0         -- model refreshes left after the panel opened
local askedForDefault = false   -- the server was asked about the plain trousers during this visit
local defaultWait = 0     -- half seconds left to wait for its answer

local UpdateList, DressModel, SetFilter, ShowPieceTooltip   -- defined further down

------------------------------------------------------------------------------------------------------------------------
-- Small helpers
------------------------------------------------------------------------------------------------------------------------

-- The creature entry of the vendor we are talking to: the six hex digits before the last six of its id.
local function VendorEntry()
    local guid = UnitGUID("npc")
    return guid and tonumber(guid:sub(-12, -7), 16) or nil
end

local function IsBoutiqueVendor()
    local entry = VendorEntry()
    return (entry and BOUTIQUE_VENDORS[entry]) and true or false
end

-- The piece that is tried on in a slot group: one of the vendor's goods, or a piece crafters make.
local function WornPiece(group)
    local id = worn[group]
    return id and (goodsById[id] or craftedById[id]) or nil
end

-- The link the model and the chat need. A piece crafters make has one once the game knows the item.
local function PieceLink(item)
    if item.crafted then
        local _, link = GetItemInfo(item.id)
        return link
    end
    return GetMerchantItemLink(item.index)
end

-- Reads BoutiqueCrafted.lua once: the pieces by slot, and inside a slot by name.
local function BuildCrafted()
    if type(BoutiqueCraftedPieces) ~= "table" then
        return
    end
    local hints = type(BoutiqueCraftedHints) == "table" and BoutiqueCraftedHints or {}
    for _, row in ipairs(BoutiqueCraftedPieces) do
        local id, name, quality, inventoryType, profession, skill, hintIndex = unpack(row)
        local equipLoc = INVENTORY_TYPE[inventoryType]
        local group = equipLoc and GROUP_OF[equipLoc]
        if id and name and group and not craftedById[id] then
            local madeBy = "Made by crafters: " .. (profession or "a profession")
            if skill and skill > 0 then
                madeBy = madeBy .. " (" .. skill .. ")"
            end
            local item = {
                crafted = true,
                id = id,
                name = name,
                quality = quality or 1,
                group = group,
                robe = (equipLoc == "INVTYPE_ROBE"),
                usable = true,
                profession = profession or "",
                madeBy = madeBy,
                hint = hints[hintIndex],
            }
            crafted[#crafted + 1] = item
            craftedById[id] = item
        end
    end
    table.sort(crafted, function(a, b)
        local orderA, orderB = GROUP_ORDER[a.group], GROUP_ORDER[b.group]
        if orderA ~= orderB then
            return orderA < orderB
        end
        if a.name ~= b.name then
            return a.name < b.name
        end
        return a.id < b.id
    end)
end
BuildCrafted()

local function FormatMoney(copper)
    if not copper or copper <= 0 then
        return "Free"
    end
    local gold = floor(copper / 10000)
    local silver = floor((copper % 10000) / 100)
    local rest = copper % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = "|cffffd700" .. gold .. "g|r" end
    if silver > 0 then parts[#parts + 1] = "|cffc7c7cf" .. silver .. "s|r" end
    if rest > 0 then parts[#parts + 1] = "|cffeda55f" .. rest .. "c|r" end
    return table.concat(parts, " ")
end

------------------------------------------------------------------------------------------------------------------------
-- The panel
------------------------------------------------------------------------------------------------------------------------

local frame = CreateFrame("Frame", "BoutiqueTryOnFrame", MerchantFrame)
frame:SetSize(664, 470)
frame:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", -30, -12)
frame:SetToplevel(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetClampedToScreen(true)
frame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
})
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:Hide()

local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 22, -20)
title:SetText("Boutique")

local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
hint:SetPoint("TOPLEFT", 22, -42)
hint:SetText(HINT_SALE)

local closeButton = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeButton:SetPoint("TOPRIGHT", -6, -6)

local statusText = frame:CreateFontString(nil, "OVERLAY", "GameFontRedSmall")
statusText:SetPoint("TOPLEFT", LIST_LEFT, -438)
statusText:SetWidth(LIST_WIDTH + 20)
statusText:SetJustifyH("LEFT")

local function SetStatus(text)
    statusText:SetText(text or "")
end

-- Character preview -----------------------------------------------------------------------------------------------------

local modelBack = CreateFrame("Frame", nil, frame)
modelBack:SetSize(230, 350)
modelBack:SetPoint("TOPLEFT", 62, -62)
modelBack:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
modelBack:SetBackdropColor(0, 0, 0, 0.55)
modelBack:SetBackdropBorderColor(0.6, 0.5, 0.3)

local model = CreateFrame("DressUpModel", "BoutiqueTryOnModel", modelBack)
model:SetPoint("TOPLEFT", 4, -4)
model:SetPoint("BOTTOMRIGHT", -4, 4)
model:EnableMouse(true)
model:EnableMouseWheel(true)

-- Left button turns the character, right button moves it up and down, the wheel moves it closer.
model:SetScript("OnMouseDown", function(self, button)
    self.dragButton = button
    self.lastX, self.lastY = GetCursorPosition()
end)
model:SetScript("OnMouseUp", function(self)
    self.dragButton = nil
end)
model:SetScript("OnHide", function(self)
    self.dragButton = nil
end)
model:SetScript("OnUpdate", function(self)
    if not self.dragButton then
        return
    end
    local x, y = GetCursorPosition()
    local dx, dy = x - (self.lastX or x), y - (self.lastY or y)
    self.lastX, self.lastY = x, y
    if self.dragButton == "LeftButton" then
        self.facing = (self.facing or 0) + dx / 60
        self:SetFacing(self.facing)
    elseif self.dragButton == "RightButton" and self.GetPosition and self.SetPosition then
        local closer, across, up = self:GetPosition()
        up = (up or 0) + dy / 60
        if up < -2 then up = -2 elseif up > 2 then up = 2 end
        self:SetPosition(closer or 0, across or 0, up)
    end
end)
model:SetScript("OnMouseWheel", function(self, delta)
    if not (self.GetPosition and self.SetPosition) then
        return
    end
    local closer, across, up = self:GetPosition()
    closer = (closer or 0) + delta * 0.4
    if closer < -1 then closer = -1 elseif closer > 2.5 then closer = 2.5 end
    self:SetPosition(closer, across or 0, up or 0)
end)

-- The chest piece on the model is a dress or robe: the one tried on, else the character's own.
local function ChestIsRobe()
    local item = WornPiece("Chest")
    if item then
        return item.robe and true or false
    end
    if overOwnGear then
        local link = GetInventoryItemLink("player", CHEST_SLOT)
        if link then
            local _, _, _, _, _, _, _, _, equipLoc = GetItemInfo(link)
            return equipLoc == "INVTYPE_ROBE"
        end
    end
    return false
end

-- The model wears the plain trousers while no leg piece is tried on, the character's own trousers are not shown,
-- and no dress or robe is on it.
local function ShowsDefaultLegs()
    if worn["Legs"] then
        return false
    end
    if overOwnGear and GetInventoryItemLink("player", LEGS_SLOT) then
        return false
    end
    return not ChestIsRobe()
end

-- The game may not know an item yet. Showing it in a tooltip makes the game ask the server; a private, unseen
-- tooltip does that.
local askTooltip
local function AskServer(id)
    if not askTooltip then
        askTooltip = CreateFrame("GameTooltip", "BoutiqueTryOnAskTooltip", nil, "GameTooltipTemplate")
    end
    askTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
    askTooltip:SetHyperlink("item:" .. id)
    askTooltip:Hide()
end

-- The plain trousers are asked about once a visit, and the timer dresses the model again when the answer is here.
local function AskForDefaultLegs()
    if askedForDefault then
        return
    end
    askedForDefault = true
    AskServer(DEFAULT_LEGS)
    defaultWait = 20
end

-- Fills the game's tooltip with a piece: from the shop window, or, for a piece crafters make, the item itself,
-- the profession that makes it and the line on where its recipe is found.
ShowPieceTooltip = function(item)
    if not item.crafted then
        GameTooltip:SetMerchantItem(item.index)
        return
    end
    if GetItemInfo(item.id) then
        GameTooltip:SetHyperlink("item:" .. item.id)
    else
        AskServer(item.id)   -- the full tooltip is there the next time
        local r, g, b = GetItemQualityColor(item.quality)
        GameTooltip:SetText(item.name, r, g, b)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(item.madeBy, 1, 0.82, 0)
    if item.hint then
        GameTooltip:AddLine(item.hint, 1, 1, 1, true)
    end
end

-- Puts the tried-on pieces on the model, on the bare character or over its own clothes.
DressModel = function()
    if overOwnGear then
        if model.Dress then model:Dress() end
    else
        if model.Undress then model:Undress() end
    end
    if ShowsDefaultLegs() then
        if not GetItemInfo(DEFAULT_LEGS) then
            AskForDefaultLegs()
        end
        model:TryOn(DEFAULT_LEGS_LINK)   -- before the tried-on pieces, so that they go over it
    end
    for _, group in ipairs(GROUPS) do
        local item = WornPiece(group)
        local link = item and PieceLink(item)
        if link then
            model:TryOn(link)
        end
    end
end

-- The camera built into the Worgen woman's model stands further back than those of the other races and a little to one
-- side, which made her smaller here. She starts closer to it, about as big as the others. Worgen can also wear their
-- human form, so the model that is shown decides; race and gender only when the game does not name it.
local function StartPosition()
    local isWorgenWoman
    local path = model.GetModel and model:GetModel()
    if type(path) == "string" and path ~= "" then
        isWorgenWoman = strfind(strlower(path), "worgenfemale", 1, true)
    else
        local _, race = UnitRace("player")
        isWorgenWoman = race == "Worgen" and UnitSex("player") == 3
    end
    if isWorgenWoman then
        return 0.8, 0.15, 0
    end
    return 0, 0, 0
end

local function ResetModel()
    model:SetUnit("player")
    model.facing = 0
    model:SetFacing(0)
    if model.SetPosition then
        model:SetPosition(StartPosition())
    end
    DressModel()
end

local takeOffButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
takeOffButton:SetSize(100, 22)
takeOffButton:SetPoint("TOPLEFT", 20, -418)
takeOffButton:SetText("Take all off")
takeOffButton:SetScript("OnClick", function()
    wipe(worn)
    SetStatus("")
    DressModel()
    UpdateList()
end)

local ownGearCheck = CreateFrame("CheckButton", "BoutiqueTryOnOwnGear", frame, "UICheckButtonTemplate")
ownGearCheck:SetSize(24, 24)
ownGearCheck:SetPoint("LEFT", takeOffButton, "RIGHT", 6, 0)
local ownGearLabel = _G["BoutiqueTryOnOwnGearText"]
if ownGearLabel then
    ownGearLabel:SetText("Over my own clothes")
end
ownGearCheck:SetScript("OnClick", function(self)
    overOwnGear = self:GetChecked() and true or false
    DressModel()
end)

local modelHint = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
modelHint:SetPoint("TOPLEFT", 22, -446)
modelHint:SetText("Drag to turn, right-drag to move, wheel to zoom.")

-- Slot buttons beside the model -------------------------------------------------------------------------------------------

local slotButtons = {}

-- Each button shows the piece that is tried on in its slot (or the empty slot), how many pieces the vendor has for
-- it, and whether the list is narrowed to it. Slots the vendor has nothing for are faded and cannot be clicked.
local function UpdateSlotButtons()
    for _, button in ipairs(slotButtons) do
        local item = WornPiece(button.group)
        if item and item.texture then
            button.icon:SetTexture(item.texture)
            button.icon:SetDesaturated(false)
        else
            button.icon:SetTexture(button.emptyTexture)
            button.icon:SetDesaturated(true)
        end
        local count = groupCount[button.group] or 0
        if count > 0 then
            button:SetAlpha(1)
            button:EnableMouse(true)
            button.count:SetText(count)
        else
            button:SetAlpha(0.3)
            button:EnableMouse(false)
            button.count:SetText("")
        end
        if filter == button.group then
            button.selected:Show()
        else
            button.selected:Hide()
        end
    end
end

for _, slot in ipairs(SLOTS) do
    local _, emptyTexture = GetInventorySlotInfo(slot.token)

    local button = CreateFrame("Button", nil, frame)
    button:SetSize(SLOT_SIZE, SLOT_SIZE)
    button:SetPoint("TOPLEFT", slot.column == 1 and 20 or 298, -66 - (slot.row - 1) * (SLOT_SIZE + 8))
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button.group = slot.group
    button.emptyTexture = emptyTexture

    button.icon = button:CreateTexture(nil, "BORDER")
    button.icon:SetAllPoints()
    button.icon:SetTexture(emptyTexture)

    button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    button.count:SetPoint("BOTTOMRIGHT", -2, 2)

    button.selected = button:CreateTexture(nil, "OVERLAY")
    button.selected:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    button.selected:SetBlendMode("ADD")
    button.selected:SetSize(66, 66)
    button.selected:SetPoint("CENTER")
    button.selected:Hide()

    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")

    button:SetScript("OnClick", function(self, mouseButton)
        if mouseButton == "RightButton" then
            if worn[self.group] then
                worn[self.group] = nil
                SetStatus("")
                DressModel()
                UpdateList()
            end
        elseif filter == self.group then
            SetFilter(nil)   -- a second click shows everything again
        else
            SetFilter(self.group)
        end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local item = WornPiece(self.group)
        if item then
            ShowPieceTooltip(item)
            GameTooltip:AddLine("Right-click to take it off", 0.3, 1, 0.3)
        else
            local count = groupCount[self.group] or 0
            GameTooltip:SetText(self.group)
            GameTooltip:AddLine(count .. (count == 1 and " piece" or " pieces")
                .. (showCrafted and " made by crafters" or " for sale"), 1, 1, 1)
            if self.group == "Legs" and ShowsDefaultLegs() then
                GameTooltip:AddLine("The plain trousers stay on until you try on a pair", 0.7, 0.7, 0.7)
            end
        end
        if filter == self.group then
            GameTooltip:AddLine("Click to show everything again", 0.3, 1, 0.3)
        else
            GameTooltip:AddLine("Click to show only this slot", 0.3, 1, 0.3)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    slotButtons[#slotButtons + 1] = button
end

-- Buying ----------------------------------------------------------------------------------------------------------------

local function BuyItems(items)
    if not items or not MerchantFrame:IsShown() or not IsBoutiqueVendor() then
        return
    end
    for _, item in ipairs(items) do
        -- the shop may have changed since the list was built: buy only when the slot still holds the same item
        if not item.crafted and item.link and GetMerchantItemLink(item.index) == item.link then
            BuyMerchantItem(item.index, 1)
        end
    end
end

StaticPopupDialogs["BOUTIQUE_TRYON_BUY"] = {
    text = "Buy %s?\nPrice: %s",
    button1 = YES,
    button2 = NO,
    OnAccept = function(self, data)
        BuyItems(data or self.data)
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
}

local function AskToBuy(items)
    local buying = {}
    local total, special, fromCrafters = 0, false, false
    for _, item in ipairs(items) do
        if item.crafted then
            fromCrafters = true
        elseif not item.soldOut and item.link then
            buying[#buying + 1] = item
            total = total + (item.price or 0)
            if item.extendedCost then special = true end
        end
    end
    if #buying == 0 then
        SetStatus(fromCrafters and "A crafter makes that. It is not sold here." or "There is nothing to buy there.")
        return
    end
    local what
    if #buying == 1 then
        what = buying[1].link or buying[1].name
    else
        what = #buying .. " pieces"
    end
    local priceText = FormatMoney(total)
    if special then
        priceText = (total > 0 and (priceText .. " and ") or "") .. "a special price (see the tooltip)"
    end
    local dialog = StaticPopup_Show("BOUTIQUE_TRYON_BUY", what, priceText)
    if dialog then
        dialog.data = buying
    end
end

local function WornItems()
    local list = {}
    for _, group in ipairs(GROUPS) do
        local item = WornPiece(group)
        if item then
            list[#list + 1] = item
        end
    end
    return list
end

local summaryText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
summaryText:SetPoint("TOPLEFT", LIST_LEFT, -380)
summaryText:SetWidth(LIST_WIDTH + 20)
summaryText:SetJustifyH("LEFT")

local buyAllButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
buyAllButton:SetSize(190, 24)
buyAllButton:SetPoint("TOPLEFT", LIST_LEFT, -404)
buyAllButton:SetText("Buy what I am trying on")
buyAllButton:SetScript("OnClick", function()
    AskToBuy(WornItems())
end)

local function UpdateSummary()
    local list = WornItems()
    if #list == 0 then
        summaryText:SetText("Nothing tried on yet.")
        buyAllButton:Disable()
        return
    end
    local total, special, buyable = 0, false, 0
    for _, item in ipairs(list) do
        if not item.crafted then
            buyable = buyable + 1
            total = total + (item.price or 0)
            if item.extendedCost then special = true end
        end
    end
    local text = "Trying on " .. #list .. (#list == 1 and " piece" or " pieces")
    if buyable > 0 then
        text = text .. ": " .. FormatMoney(total)
        if special then
            text = text .. " and special prices"
        end
    end
    if buyable < #list then
        text = text .. (buyable > 0 and ", " or ": ") .. (#list - buyable) .. " made by crafters"
    end
    summaryText:SetText(text)
    if buyable > 0 then
        buyAllButton:Enable()
    else
        buyAllButton:Disable()
    end
end

-- The list --------------------------------------------------------------------------------------------------------------

local function ToggleTryOn(item)
    if not item.group then
        SetStatus("That cannot be tried on.")
        return
    end
    if not item.id or not PieceLink(item) then
        if item.crafted then
            AskServer(item.id)
        end
        SetStatus("That piece has not arrived from the server yet, try again in a moment.")
        return
    end
    SetStatus("")
    if worn[item.group] == item.id then
        worn[item.group] = nil
    else
        worn[item.group] = item.id
    end
    DressModel()
    UpdateList()
end

local listTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
listTitle:SetPoint("TOPLEFT", LIST_LEFT, -65)

local showAllButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
showAllButton:SetSize(80, 20)
showAllButton:SetPoint("TOPLEFT", LIST_LEFT + LIST_WIDTH - 80, -60)
showAllButton:SetText("Show all")
showAllButton:SetScript("OnClick", function()
    SetFilter(nil)
end)

local emptyText = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
emptyText:SetPoint("TOPLEFT", LIST_LEFT + 4, -96)
emptyText:SetText("Nothing here.")
emptyText:Hide()

local scroll = CreateFrame("ScrollFrame", "BoutiqueTryOnScroll", frame, "FauxScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", LIST_LEFT, -84)
scroll:SetSize(LIST_WIDTH, VISIBLE_ROWS * ROW_HEIGHT)
scroll:SetScript("OnVerticalScroll", function(self, offset)
    FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, UpdateList)
end)

local rowButtons = {}
for i = 1, VISIBLE_ROWS do
    local row = CreateFrame("Button", nil, frame)
    row:SetSize(LIST_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    row.selected = row:CreateTexture(nil, "BACKGROUND")
    row.selected:SetAllPoints()
    row.selected:SetTexture(1, 0.82, 0, 0.15)
    row.selected:Hide()

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(24, 24)
    row.icon:SetPoint("LEFT", 2, 0)

    row.check = row:CreateTexture(nil, "OVERLAY")
    row.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    row.check:SetSize(16, 16)
    row.check:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 5, -4)
    row.check:Hide()

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.name:SetPoint("LEFT", 32, 0)
    row.name:SetWidth(158)
    row.name:SetHeight(12)
    row.name:SetJustifyH("LEFT")

    row.price = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.price:SetPoint("RIGHT", -4, 0)
    row.price:SetJustifyH("RIGHT")

    row.header = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.header:SetPoint("BOTTOMLEFT", 2, 5)
    row.header:Hide()

    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    row:SetScript("OnClick", function(self, button)
        local item = self.item
        if not item then
            return
        end
        local link = PieceLink(item)
        if link and IsModifiedClick() and HandleModifiedItemClick(link) then
            return   -- a chat link or the usual dressing room
        end
        if button == "RightButton" then
            AskToBuy({ item })   -- says so when a crafter makes the piece
        else
            ToggleTryOn(item)
        end
    end)
    row:SetScript("OnEnter", function(self)
        local item = self.item
        if not item then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        ShowPieceTooltip(item)
        if item.group then
            GameTooltip:AddLine("Click to try it on", 0.3, 1, 0.3)
        end
        if not item.crafted then
            GameTooltip:AddLine("Right-click to buy", 0.3, 1, 0.3)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    row:Hide()
    rowButtons[i] = row
end

UpdateList = function()
    FauxScrollFrame_Update(scroll, #rows, VISIBLE_ROWS, ROW_HEIGHT)
    local offset = FauxScrollFrame_GetOffset(scroll) or 0
    for i = 1, VISIBLE_ROWS do
        local row = rowButtons[i]
        local data = rows[i + offset]
        if not data then
            row.item = nil
            row:Hide()
        elseif data.header then
            row.item = nil
            row.header:SetText(data.header)
            row.header:Show()
            row.icon:Hide()
            row.check:Hide()
            row.selected:Hide()
            row.name:Hide()
            row.price:Hide()
            row:EnableMouse(false)
            row:Show()
        else
            local item = data.item
            row.item = item
            row.header:Hide()

            if item.crafted and not item.texture then
                -- the game's own files know the picture, no need to ask the server
                item.texture = GetItemIcon and GetItemIcon(item.id) or select(10, GetItemInfo(item.id))
            end
            row.icon:SetTexture(item.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
            if item.usable then
                row.icon:SetVertexColor(1, 1, 1)
            else
                row.icon:SetVertexColor(1, 0.3, 0.3)   -- this character cannot wear it
            end
            row.icon:Show()

            local r, g, b = 1, 1, 1
            if item.quality then
                r, g, b = GetItemQualityColor(item.quality)
            end
            row.name:SetText(item.name)
            row.name:SetTextColor(r, g, b)
            row.name:Show()

            if item.crafted then
                row.price:SetText("|cffd0b070" .. item.profession .. "|r")
            elseif item.soldOut then
                row.price:SetText("|cffff4040Sold out|r")
            elseif item.extendedCost then
                row.price:SetText("Special price")
            else
                row.price:SetText(FormatMoney(item.price))
            end
            row.price:Show()

            if item.group and item.id and worn[item.group] == item.id then
                row.check:Show()
                row.selected:Show()
            else
                row.check:Hide()
                row.selected:Hide()
            end
            row:EnableMouse(true)
            row:Show()
        end
    end

    if filter then
        listTitle:SetText(filter .. " (" .. #rows .. ")")
        showAllButton:Enable()
    else
        if showCrafted then
            listTitle:SetText("Made by crafters (" .. #crafted .. ")")
        else
            listTitle:SetText("Everything (" .. #goods .. ")")
        end
        showAllButton:Disable()
    end
    if #rows == 0 then
        emptyText:Show()
    else
        emptyText:Hide()
    end
    UpdateSlotButtons()
    UpdateSummary()
end

-- The rows of the list: everything under slot headers, or only the pieces for the chosen slot.
local function BuildRows()
    wipe(rows)
    local current
    for _, item in ipairs(showCrafted and crafted or goods) do
        if filter then
            if item.group == filter then
                rows[#rows + 1] = { item = item }
            end
        else
            local group = item.group or (item.quality and OTHER_GOODS or STILL_ARRIVING)
            if group ~= current then
                current = group
                rows[#rows + 1] = { header = group }
            end
            rows[#rows + 1] = { item = item }
        end
    end
end

local function ScrollToTop()
    local bar = _G["BoutiqueTryOnScrollScrollBar"]
    if bar and bar.SetValue then
        bar:SetValue(0)
    end
    if FauxScrollFrame_SetOffset then
        FauxScrollFrame_SetOffset(scroll, 0)
    end
end

SetFilter = function(group)
    filter = group
    SetStatus("")
    BuildRows()
    ScrollToTop()
    UpdateList()
end

-- How many pieces the list has for each slot group.
local function CountGroups()
    wipe(groupCount)
    for _, item in ipairs(showCrafted and crafted or goods) do
        if item.group then
            groupCount[item.group] = (groupCount[item.group] or 0) + 1
        end
    end
end

-- Reads the shop window. Returns true while some item has not arrived from the server yet.
local function BuildGoods()
    wipe(goods)
    wipe(goodsByIndex)
    wipe(goodsById)
    local waiting = false
    for index = 1, (GetMerchantNumItems() or 0) do
        local name, texture, price, _, numAvailable, isUsable, extendedCost = GetMerchantItemInfo(index)
        local link = GetMerchantItemLink(index)
        local quality, equipLoc
        if link then
            local _, _, itemQuality, _, _, _, _, _, itemEquipLoc = GetItemInfo(link)
            quality, equipLoc = itemQuality, itemEquipLoc
        end
        if not name or not link or not quality then
            waiting = true
        end
        local item = {
            index = index,
            id = link and tonumber(link:match("item:(%d+)")) or nil,
            name = name or "...",
            texture = texture,
            price = price or 0,
            extendedCost = extendedCost and true or false,
            link = link,
            quality = quality,
            group = equipLoc and GROUP_OF[equipLoc] or nil,
            robe = (equipLoc == "INVTYPE_ROBE"),
            usable = isUsable and true or false,
            soldOut = (numAvailable == 0),
        }
        goods[#goods + 1] = item
        goodsByIndex[index] = item
        if item.id then
            goodsById[item.id] = item
        end
    end

    -- by slot, and inside a slot in the vendor's own order
    table.sort(goods, function(a, b)
        local orderA = a.group and GROUP_ORDER[a.group] or 99
        local orderB = b.group and GROUP_ORDER[b.group] or 99
        if orderA ~= orderB then
            return orderA < orderB
        end
        return a.index < b.index
    end)

    CountGroups()
    if filter and (showCrafted or not waiting) and not groupCount[filter] then
        filter = nil   -- the list has nothing for the chosen slot any more
    end
    BuildRows()

    -- forget tried-on pieces the vendor no longer has (what crafters make stays)
    if not waiting then
        for _, group in ipairs(GROUPS) do
            local item = WornPiece(group)
            if worn[group] and (not item or item.group ~= group) then
                worn[group] = nil
            end
        end
    end
    return waiting
end

local function Refresh()
    retries = BuildGoods() and 20 or 0
    UpdateList()
end

-- The tick box that turns the list into what crafters make ------------------------------------------------------------

local craftedCheck = CreateFrame("CheckButton", "BoutiqueTryOnCrafted", frame, "UICheckButtonTemplate")
craftedCheck:SetSize(24, 24)
craftedCheck:SetPoint("TOPLEFT", LIST_LEFT - 4, -14)
local craftedLabel = _G["BoutiqueTryOnCraftedText"]
if craftedLabel then
    craftedLabel:SetText("Made by crafters (not sold here)")
end
craftedCheck:Hide()

-- Shows the goods for sale, or the pieces crafters make. What is tried on stays on.
local function SetCraftedView(on)
    showCrafted = on and true or false
    craftedCheck:SetChecked(showCrafted)
    hint:SetText(showCrafted and HINT_CRAFTED or HINT_SALE)
    wipe(askQueue)
    if showCrafted then
        for _, item in ipairs(crafted) do
            if not GetItemInfo(item.id) then
                askQueue[#askQueue + 1] = item.id   -- the timer asks the server about these, a few at a time
            end
        end
    end
    CountGroups()
    if filter and not groupCount[filter] then
        filter = nil
    end
    SetStatus("")
    BuildRows()
    ScrollToTop()
    UpdateList()
end

craftedCheck:SetScript("OnClick", function(self)
    SetCraftedView(self:GetChecked())
end)
craftedCheck:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Made by crafters")
    GameTooltip:AddLine("Shows the clothes our crafters can make, in place of the goods for sale.", 1, 1, 1, true)
    GameTooltip:AddLine("They are not sold here. Hover over one to read where its recipe is found.", 1, 1, 1, true)
    GameTooltip:Show()
end)
craftedCheck:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

-- Opening and closing ---------------------------------------------------------------------------------------------------

local reopenButton = CreateFrame("Button", "BoutiqueTryOnReopenButton", MerchantFrame, "UIPanelButtonTemplate")
reopenButton:SetSize(70, 20)
reopenButton:SetPoint("TOPRIGHT", MerchantFrame, "TOPRIGHT", -44, -46)
reopenButton:SetText("Try on")
reopenButton:Hide()

local function Open()
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", -30, -12)
    title:SetText(UnitName("npc") or "Boutique")
    SetStatus("")
    askedForDefault = false
    local entry = VendorEntry()
    if entry and CRAFTED_VENDORS[entry] and #crafted > 0 then
        craftedCheck:Show()
    else
        craftedCheck:Hide()
        showCrafted = false
    end
    craftedCheck:SetChecked(showCrafted)
    hint:SetText(showCrafted and HINT_CRAFTED or HINT_SALE)
    Refresh()
    frame:Show()
end

reopenButton:SetScript("OnClick", Open)

frame:SetScript("OnShow", function()
    reopenButton:Hide()
    ResetModel()
    redress = 2   -- once more a moment later, in case the character was not on the model yet
end)

frame:SetScript("OnHide", function()
    -- closed by its own X while the shop is still open: leave a button to bring it back
    if MerchantFrame:IsShown() and IsBoutiqueVendor() then
        reopenButton:Show()
    end
end)

frame:SetScript("OnUpdate", function(self, elapsed)
    self.timer = (self.timer or 0) + elapsed
    if self.timer < 0.5 then
        return
    end
    self.timer = 0
    if retries > 0 then
        retries = retries - 1
        if not BuildGoods() then
            retries = 0
        end
        UpdateList()
    end
    if showCrafted and #askQueue > 0 then
        for _ = 1, 10 do
            local id = table.remove(askQueue)
            if not id then
                break
            end
            if not GetItemInfo(id) then
                AskServer(id)
            end
        end
    end
    if redress > 0 then
        redress = redress - 1
        DressModel()
    end
    if defaultWait > 0 then
        defaultWait = defaultWait - 1
        if GetItemInfo(DEFAULT_LEGS) then   -- the plain trousers have arrived: put them on
            defaultWait = 0
            DressModel()
        end
    end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_UPDATE")
events:RegisterEvent("MERCHANT_CLOSED")
events:SetScript("OnEvent", function(self, event)
    if event == "MERCHANT_SHOW" then
        if IsBoutiqueVendor() then
            wipe(worn)
            filter = nil
            showCrafted = false
            wipe(askQueue)
            Open()
        else
            frame:Hide()
            reopenButton:Hide()
        end
    elseif event == "MERCHANT_UPDATE" then
        if frame:IsShown() then
            Refresh()
        end
    elseif event == "MERCHANT_CLOSED" then
        frame:Hide()
        reopenButton:Hide()
    end
end)

end)

if not BoutiqueTryOn_ok then
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff4040BoutiqueTryOn failed to load:|r " .. tostring(BoutiqueTryOn_err))
    elseif geterrorhandler then
        geterrorhandler()(BoutiqueTryOn_err)
    end
end
