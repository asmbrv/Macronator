-- MacronatorLayout
-- Layout-only adjustments for the native WoW 3.3.5a Macro UI.
-- Uses scalable stock-client dialog art where the original fixed panels cannot grow.

local WINDOW_WIDTH, WINDOW_HEIGHT = 476, 530
local MAX_MACRO_TEXT_BYTES = 1023
local GRID_BUTTON_SIZE, GRID_GAP = 42, 6
local GRID_COLUMNS, GRID_ROWS = 9, 4
local GRID_CONTENT_WIDTH = GRID_COLUMNS * GRID_BUTTON_SIZE + (GRID_COLUMNS - 1) * GRID_GAP
local GRID_CONTAINER_WIDTH = GRID_CONTENT_WIDTH + 12
local GRID_OUTER_MARGIN = (WINDOW_WIDTH - GRID_CONTENT_WIDTH) / 2
local SELECTED_CLUSTER_NAME_WIDTH, SELECTED_CLUSTER_GAP = 180, -5
local SELECTED_CLUSTER_CENTER_Y = -318
local SELECTED_CLUSTER_CONTROL_Y = -11
local SELECTED_NAME_GAP = 3
local GRID_VIEW_HEIGHT = 204
local POPUP_HEIGHT_REDUCTION = 23
local POPUP_WIDTH, POPUP_HEIGHT = 400, 416 - POPUP_HEIGHT_REDUCTION
local POPUP_WINDOW_GAP = 6
local POPUP_COLUMNS, POPUP_ROWS = 8, 7
local POPUP_BUTTON_SIZE, POPUP_GAP = 40, 2
local POPUP_ROW_HEIGHT = POPUP_BUTTON_SIZE + POPUP_GAP
local POPUP_GRID_WIDTH = POPUP_COLUMNS * POPUP_BUTTON_SIZE + (POPUP_COLUMNS - 1) * POPUP_GAP
local POPUP_GRID_HEIGHT = POPUP_ROWS * POPUP_BUTTON_SIZE + (POPUP_ROWS - 1) * POPUP_GAP
local POPUP_SCROLL_FRAME_HEIGHT = POPUP_GRID_HEIGHT + 4
local POPUP_SCROLLBAR_HEIGHT = math.floor(POPUP_GRID_HEIGHT * 0.85) + 3
local POPUP_SCROLLBAR_TOP_INSET = math.floor((POPUP_GRID_HEIGHT - POPUP_SCROLLBAR_HEIGHT) / 2)
local POPUP_SCROLLBAR_BOTTOM_INSET = POPUP_GRID_HEIGHT - POPUP_SCROLLBAR_HEIGHT - POPUP_SCROLLBAR_TOP_INSET
local POPUP_FIELD_WIDTH, POPUP_FIELD_HEIGHT = 160, 22
local POPUP_SEARCH_WIDTH = POPUP_FIELD_WIDTH
local POPUP_GRID_LEFT, POPUP_FIELD_LEFT = 22, 30
local ACP_SEARCH_TEXTURE = "Interface\\AddOns\\Macronator\\Textures\\commonsearch.blp"
local ACP_FOCUS_TEXTURE = "Interface\\AddOns\\Macronator\\Textures\\controls-basic.tga"
local ACP_SEARCH_UV = {
    left = {0.886719, 0.949219, 0.335938, 0.648438},
    middle = {0.003906, 0.878906, 0.335938, 0.648438},
    right = {0.003906, 0.066406, 0.664062, 0.976562},
    magnifier = {0.074219, 0.167969, 0.664062, 0.851562},
    clear = {0.175781, 0.253906, 0.664062, 0.820312},
}
local ACP_FOCUS_UV = {
    left = {0.03125, 0.15625, 0.015625, 0.171875},
    middle = {0.40625, 0.4375, 0.015625, 0.171875},
    right = {0.21875, 0.34375, 0.015625, 0.171875},
}

local Layout = {}
function Layout.GetGridOuterMargin()
    return GRID_OUTER_MARGIN
end
MacronatorLayout = Layout

local function foreverLayoutIsActive()
    local forever = _G.MacronatorForeverLayout
    return forever and type(forever.Apply) == "function"
end

-- DragonUI's stockpanels module skins MacroFrame on its first show. Macronator owns this
-- window whenever its layout is active; mark only these two frames before DragonUI's OnShow hook
-- runs so DragonUI keeps styling every other stock panel as usual.
local function claimMacroFramesFromDragonUI()
    local dragon = _G.DragonUI
    if not (dragon and dragon.IsModuleEnabled) then return end
    local ok, enabled = pcall(dragon.IsModuleEnabled, dragon, "stockpanels")
    if not ok or not enabled then return end
    if MacroFrame then MacroFrame._duiStockSkinned = true end
    if MacroPopupFrame then MacroPopupFrame._duiStockSkinned = true end
end

local function hideDragonUIArt(frame)
    if not frame then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" and not region.macronatorDragonUISkin then
            local texture = region:GetTexture()
            if type(texture) == "string" and string.find(string.lower(texture), "dragonui\\textures\\") then
                region:Hide()
                region:SetAlpha(0)
            end
        end
    end
end

local function enforceMacroOwnership()
    claimMacroFramesFromDragonUI()
    hideDragonUIArt(MacroFrame)
    hideDragonUIArt(MacroPopupFrame)
    -- If DragonUI had already built the window, its chrome host is a child frame and
    -- its scrollbar/button art lives on nested controls rather than on MacroFrame itself.
    if MacroFrame and MacroFrame._duiChrome then MacroFrame._duiChrome:Hide() end
    for _, frame in pairs({
        MacroButtonScrollFrame, MacroButtonScrollFrameScrollBar,
        MacroFrameScrollFrame, MacroFrameScrollFrameScrollBar,
        MacroFrameCloseButton, MacroNewButton, MacroExitButton,
        MacroEditButton, MacroDeleteButton, MacroFrameSelectedMacroButton,
        MacroPopupScrollFrame, MacroPopupScrollFrameScrollBar,
        MacroPopupOkayButton, MacroPopupCancelButton,
    }) do
        hideDragonUIArt(frame)
    end
end

local function hideArtwork(frame, patterns)
    if not frame then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" then
            local texture = region:GetTexture()
            if type(texture) == "string" then
                texture = string.lower(texture)
                for _, pattern in ipairs(patterns) do
                    if string.find(texture, pattern) then
                        region:Hide()
                        break
                    end
                end
            end
        end
    end
end

local function raiseMainFrameArtwork()
    if not MacroFrame then return end
    for _, region in ipairs({ MacroFrame:GetRegions() }) do
        if region:GetObjectType() == "Texture" and region:IsShown() then
            local texture = region:GetTexture()
            local isBackdropFill = type(texture) == "string"
                and string.find(string.lower(texture), "white8x8")
            if region == MacroFramePortrait then
                region:Hide()
            elseif not isBackdropFill then
                region:SetDrawLayer("ARTWORK", 2)
            end
        end
    end
end

local function applyClientBackdrop(frame, key, oldArtwork, backgroundInsets, backgroundFile, backgroundAlpha)
    if not frame or frame[key] then return end
    hideArtwork(frame, oldArtwork)
    local solidBackground = backgroundFile ~= nil
    frame:SetBackdrop({
        bgFile = backgroundFile or "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = not solidBackground,
        tileSize = 32,
        edgeSize = 32,
        insets = backgroundInsets or { left = 11, right = 12, top = 12, bottom = 11 },
    })
    frame:SetBackdropColor(0, 0, 0, backgroundAlpha or 0.92)
    frame:SetBackdropBorderColor(1, 1, 1, 1)
    frame[key] = true
end

local function getSelectedMacroName()
    if not MacroFrame or type(MacroFrame.selectedMacro) ~= "number" then return nil end

    -- Macronator stores overflow character macros outside the native API.
    if MacroFrame.macroBase and MacroFrame.macroBase ~= 0 then
        local slot = MacroFrame.selectedMacro - MacroFrame.macroBase
        local virtual = MacronatorVirtualCharacterMacros and MacronatorVirtualCharacterMacros[slot]
        if virtual then return virtual.name end
    end

    if type(GetMacroInfo) == "function" then
        local name = GetMacroInfo(MacroFrame.selectedMacro)
        return name
    end
end

local function setPopupHint(editBox, key, text, show)
    if not editBox then return end
    local hint = editBox[key]
    if not hint then
        hint = editBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hint:SetPoint("LEFT", editBox, "LEFT", 16, 0)
        hint:SetPoint("RIGHT", editBox, "RIGHT", -20, 0)
        hint:SetJustifyH("LEFT")
        hint:SetJustifyV("MIDDLE")
        hint:SetTextColor(0.35, 0.35, 0.35, 1)
        hint:SetText(text)
        editBox[key] = hint
    end
    if show then hint:Show() else hint:Hide() end
end

local function updatePopupFieldHints()
    if not MacroPopupFrame then return end
    local isNewMacro = MacroPopupFrame.mode == "new"
    local nameIsEmpty = MacroPopupEditBox and MacroPopupEditBox:GetText() == ""
    setPopupHint(MacroPopupEditBox, "macronatorNameHint", "Name", isNewMacro and nameIsEmpty)
    setPopupHint(MacroPopupSearchBox, "macronatorSearchHint", "Search Icon",
        MacroPopupSearchBox and MacroPopupSearchBox:GetText() == "")
end

local function installPopupTransactionBehavior()
    local frame = MacroPopupFrame
    if not frame then return end

    if not frame.macronatorPopupSnapshotHooked then
        frame:HookScript("OnShow", function(self)
            if self.mode == "new" then
                if MacroPopupEditBox then MacroPopupEditBox:SetText("") end
                if MacroPopupSearchBox then MacroPopupSearchBox:SetText("") end
            elseif self.mode == "edit" and MacroPopupEditBox then
                local currentName = getSelectedMacroName()
                if currentName then MacroPopupEditBox:SetText(currentName) end
            end
            self.macronatorPopupSnapshot = {
                mode = self.mode,
                name = MacroPopupEditBox and MacroPopupEditBox:GetText() or "",
                icon = self.selectedIcon,
                iconTexture = self.selectedIconTexture,
            }
            if type(MacroPopupOkayButton_Update) == "function" then
                MacroPopupOkayButton_Update()
            end
            updatePopupFieldHints()
        end)
        frame.macronatorPopupSnapshotHooked = true
    end

    if MacroPopupCancelButton and not MacroPopupCancelButton.macronatorCancelBehavior then
        -- This button owns cancellation so the edit snapshot restores name, icon, and search state.
        MacroPopupCancelButton:SetScript("OnClick", function()
            local snapshot = frame.macronatorPopupSnapshot
            local mode = snapshot and snapshot.mode or frame.mode
            if snapshot then
                frame.selectedIcon = snapshot.icon
                frame.selectedIconTexture = snapshot.iconTexture
            end
            if MacroPopupEditBox then
                local originalName = ""
                if mode ~= "new" then
                    originalName = (snapshot and snapshot.name) or getSelectedMacroName() or ""
                end
                MacroPopupEditBox:SetText(originalName)
            end
            -- Search is popup-only state: cancel must restore the full icon list.
            if MacroPopupSearchBox then MacroPopupSearchBox:SetText("") end
            if MacroPopupEditBox then MacroPopupEditBox:ClearFocus() end
            if MacroPopupSearchBox then MacroPopupSearchBox:ClearFocus() end
            updatePopupFieldHints()
            frame:Hide()
        end)
        MacroPopupCancelButton.macronatorCancelBehavior = true
    end

end

local function styleMacroCommandBackground()
    local frame = MacroFrameTextBackground
    if not frame then return end

    if frame.SetBackdrop then
        local current = frame.GetBackdrop and frame:GetBackdrop()
        if type(current) == "table" then
            local backdrop = {}
            for key, value in pairs(current) do backdrop[key] = value end
            backdrop.bgFile = "Interface\\Buttons\\WHITE8X8"
            backdrop.tile = false
            frame:SetBackdrop(backdrop)
            frame:SetBackdropColor(0, 0, 0, 0.62)
        elseif frame.SetBackdropColor then
            frame:SetBackdropColor(0, 0, 0, 0.62)
        end
    end

    -- Some 3.3.5a clients draw the blue fill as a BACKGROUND texture instead of a backdrop.
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" and region.GetDrawLayer and region:GetDrawLayer() == "BACKGROUND" then
            region:SetVertexColor(0, 0, 0, 0.62)
        end
    end
end

local function updateMacroByteCount()
    if not MacroFrameText then return end
    local body = MacroFrameText:GetText() or ""
    local byteCount = string.len(body)
    if byteCount > MAX_MACRO_TEXT_BYTES then
        local cutPosition = MAX_MACRO_TEXT_BYTES
        local sequenceStart = cutPosition
        local currentByte = string.byte(body, sequenceStart)
        while currentByte and currentByte >= 128 and currentByte < 192 do
            sequenceStart = sequenceStart - 1
            currentByte = string.byte(body, sequenceStart)
        end

        local sequenceLength = 1
        if currentByte and currentByte >= 240 then
            sequenceLength = 4
        elseif currentByte and currentByte >= 224 then
            sequenceLength = 3
        elseif currentByte and currentByte >= 192 then
            sequenceLength = 2
        end
        if sequenceStart + sequenceLength - 1 > MAX_MACRO_TEXT_BYTES then
            cutPosition = sequenceStart - 1
        end

        MacroFrameText:SetText(string.sub(body, 1, cutPosition))
        MacroFrameText:SetCursorPosition(MacroFrameText:GetNumLetters())
        body = MacroFrameText:GetText() or ""
        byteCount = string.len(body)
    end
    if MacroFrameCharLimitText then
        MacroFrameCharLimitText:SetText(byteCount.."/"..MAX_MACRO_TEXT_BYTES)
    end
end

local function restoreCommandScrollArt()
    local scroll = MacroFrameScrollFrame
    local bar = MacroFrameScrollFrameScrollBar
    if not (scroll and bar) then return end

    -- Match UIPanelScrollFrameTemplate from the 3.3.5a FrameXML: a 16px
    -- scrollbar anchored between the scroll frame's top and bottom, with the
    -- stock up/down buttons and thumb supplied by the inherited template.
    bar:ClearAllPoints()
    bar:SetWidth(10)
    bar:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 5, -18)
    bar:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 11, 18)
    if MacroFrameTextBackground then
        bar:SetFrameLevel(MacroFrameTextBackground:GetFrameLevel() + 2)
    end
    bar:Show()
end


local function setCommandAreaVisible(visible)
    local method = visible and "Show" or "Hide"
    for _, frame in pairs({ MacroFrameTextBackground, MacroFrameEnterMacroText, MacroFrameScrollFrame, MacroFrameTextButton, MacroFrameCharLimitText }) do
        if frame then frame[method](frame) end
    end
    if MacroFrameText then
        if visible then
            MacroFrameText:Show()
            MacroFrameText:EnableMouse(true)
        else
            MacroFrameText:ClearFocus()
            MacroFrameText:Hide()
        end
    end
end

local positionSelectedMacroCluster
local refreshSelectedMacroCluster
local function installDetailVisibility()
    if not MacroFrame or MacroFrame.macronatorLayoutDetailHooks then return end
    local showDetails = MacroFrame_ShowDetails
    local hideDetails = MacroFrame_HideDetails
    MacroFrame_ShowDetails = function(...)
        if showDetails then showDetails(...) end
        setCommandAreaVisible(true)
        if refreshSelectedMacroCluster then refreshSelectedMacroCluster() end
    end
    MacroFrame_HideDetails = function(...)
        if hideDetails then hideDetails(...) end
        setCommandAreaVisible(false)
    end
    MacroFrame.macronatorLayoutDetailHooks = true
    setCommandAreaVisible(MacroFrame.selectedMacro ~= nil)
end

local function positionMacroFrames(centerWithPopup)
    if MacroFrame then
        MacroFrame:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
        MacroFrame:ClearAllPoints()
        local groupOffset = centerWithPopup and -((POPUP_WIDTH + POPUP_WINDOW_GAP) / 2) or 0
        MacroFrame:SetPoint("CENTER", UIParent, "CENTER", groupOffset, 0)
        MacroFrame:SetClampedToScreen(true)
    end
end

local function getSelectedClusterAnchor()
    local centerColumn = _G["MacroButton5"]
    if centerColumn and centerColumn.GetCenter and MacroFrame and MacroFrame.GetTop then
        local _, columnCenterY = centerColumn:GetCenter()
        local frameTop = MacroFrame:GetTop()
        if columnCenterY and frameTop then
            -- Align horizontally to the middle macro column, preserving the
            -- selected slot's established height relative to the window.
            return centerColumn, "CENTER", SELECTED_CLUSTER_CENTER_Y - (columnCenterY - frameTop)
        end
    end
    return MacroFrame, "TOP", SELECTED_CLUSTER_CENTER_Y
end

positionSelectedMacroCluster = function()
    if not MacroFrame or foreverLayoutIsActive() then return end

    local selectedButton = MacroFrameSelectedMacroButton
    local background = MacroFrameSelectedMacroBackground
    local icon = MacroFrameSelectedMacroButtonIcon
    local anchor, anchorPoint, anchorY = getSelectedClusterAnchor()
    local preview = background or selectedButton

    if selectedButton then
        selectedButton:SetSize(51, 51)
        selectedButton:ClearAllPoints()
        selectedButton:SetPoint("CENTER", anchor, anchorPoint, -30, anchorY)
    end
    if background then
        background:SetSize(74, 74)
        background:ClearAllPoints()
        if selectedButton then
            background:SetPoint("CENTER", selectedButton, "CENTER", 0, 0)
        else
            background:SetPoint("CENTER", anchor, anchorPoint, -15, anchorY)
        end
    end
    if icon and (selectedButton or preview) then
        icon:SetSize(44, 44)
        icon:ClearAllPoints()
        icon:SetPoint("CENTER", selectedButton or preview, "CENTER", 0, 0)
    end
    if selectedButton then
        for _, region in ipairs({ selectedButton:GetRegions() }) do
            if region:GetObjectType() == "Texture" and region ~= icon then
                local texture = region:GetTexture()
                if type(texture) == "string" and string.find(string.lower(texture), "ui%-emptyslot%-disabled") then
                    region:SetSize(55, 55)
                    region:ClearAllPoints()
                    region:SetPoint("CENTER", selectedButton, "CENTER", 0, 0)
                end
            end
        end
    end

    if MacroEditButton then
        MacroEditButton:SetSize(84, 24)
        MacroEditButton:ClearAllPoints()
        if preview then
            MacroEditButton:SetPoint("LEFT", preview, "RIGHT", SELECTED_CLUSTER_GAP,
                SELECTED_CLUSTER_CONTROL_Y)
        else
            MacroEditButton:SetPoint("CENTER", anchor, anchorPoint, 0,
                anchorY + SELECTED_CLUSTER_CONTROL_Y)
        end
    end
    if MacroFrameSelectedMacroName and MacroEditButton then
        MacroFrameSelectedMacroName:ClearAllPoints()
        MacroFrameSelectedMacroName:SetWidth(SELECTED_CLUSTER_NAME_WIDTH)
        MacroFrameSelectedMacroName:SetPoint("BOTTOMLEFT", MacroEditButton, "TOPLEFT", 0, SELECTED_NAME_GAP)
        MacroFrameSelectedMacroName:SetJustifyH("LEFT")
    end
end
refreshSelectedMacroCluster = function()
    if foreverLayoutIsActive() then
        local forever = _G.MacronatorForeverLayout
        if forever and type(forever.PositionSelectedMacroCluster) == "function" then
            forever.PositionSelectedMacroCluster()
        end
    elseif positionSelectedMacroCluster then
        positionSelectedMacroCluster()
    end
end

local function installSelectedMacroClusterHooks()
    if foreverLayoutIsActive() then return end
    if MacroEditButton and not MacroEditButton.macronatorBaseClusterHooked then
        MacroEditButton:HookScript("OnShow", positionSelectedMacroCluster)
        MacroEditButton.macronatorBaseClusterHooked = true
    end
    if MacroFrameSelectedMacroButton and not MacroFrameSelectedMacroButton.macronatorBaseClusterHooked then
        MacroFrameSelectedMacroButton:HookScript("OnShow", positionSelectedMacroCluster)
        MacroFrameSelectedMacroButton.macronatorBaseClusterHooked = true
    end
end

function Layout.LayoutMacroGrid()
    if not MacroButtonContainer or not MacroButtonScrollFrame then return end
    local step = GRID_BUTTON_SIZE + GRID_GAP
    local gridWidth = GRID_CONTAINER_WIDTH
    local gridHeight = 6 + GRID_ROWS * GRID_BUTTON_SIZE + (GRID_ROWS - 1) * GRID_GAP
    MacroButtonContainer:SetSize(gridWidth, gridHeight)
    MacroButtonContainer:ClearAllPoints()
    MacroButtonContainer:SetPoint("CENTER", MacroButtonScrollFrame, "CENTER", 0, 0)
    for i = 1, GRID_COLUMNS * GRID_ROWS do
        local button = _G["MacroButton"..i]
        if button then
            local column = (i - 1) % GRID_COLUMNS
            local row = math.floor((i - 1) / GRID_COLUMNS)
            button:SetSize(GRID_BUTTON_SIZE, GRID_BUTTON_SIZE)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", MacroButtonContainer, "TOPLEFT", 6 + column * step, -6 - row * step)
            local icon = _G["MacroButton"..i.."Icon"]
            if icon then
                icon:ClearAllPoints()
                icon:SetSize(36, 36)
                icon:SetPoint("CENTER", button, "CENTER", 0, -1)
            end
            local name = _G["MacroButton"..i.."Name"]
            if name then
                name:SetWidth(GRID_BUTTON_SIZE)
                name:Hide()
            end
        end
    end
end

local function installMacroGridRefreshHook()
    if MacroFrame.macronatorLayoutGridRefreshHooked then return end
    if not foreverLayoutIsActive() then
        if type(hooksecurefunc) == "function" and MacroFrame_Update then
            hooksecurefunc("MacroFrame_Update", function()
                if MacroFrame and MacroFrame.macronatorLayoutApplied then
                    Layout.LayoutMacroGrid()
                    if refreshSelectedMacroCluster then refreshSelectedMacroCluster() end
                end
            end)
        end
        for _, tab in ipairs({ MacroFrameTab1, MacroFrameTab2 }) do
            if tab and not tab.macronatorLayoutGridRefreshHooked then
                tab:HookScript("OnClick", Layout.LayoutMacroGrid)
                tab.macronatorLayoutGridRefreshHooked = true
            end
        end
    end
    MacroFrame.macronatorLayoutGridRefreshHooked = true
end

local function layoutMacroControls()
    if not MacroFrame then return end
    for _, region in ipairs({ MacroFrame:GetRegions() }) do
        if region:GetObjectType() == "FontString" then
            local title = region:GetText()
            if title == CREATE_MACROS or title == "Create Macros" or title == "Macros" then region:SetText("Macronator") end
        end
    end
    if MacroFrameTab1 then
        MacroFrameTab1:SetText("General")
        PanelTemplates_TabResize(MacroFrameTab1, 24)
    end
    if MacroFrameTab2 then
        MacroFrameTab2:SetText("Character")
        PanelTemplates_TabResize(MacroFrameTab2, 24)
    end
    if MacroButtonScrollFrame then
        NUM_MACROS_PER_ROW = GRID_COLUMNS
        MacroButtonScrollFrame:SetSize(GRID_CONTAINER_WIDTH, GRID_VIEW_HEIGHT)
        MacroButtonScrollFrame:ClearAllPoints()
        MacroButtonScrollFrame:SetPoint("TOP", MacroFrame, "TOP", 0, -76)
    end
    if MacroButtonScrollFrameScrollBar then MacroButtonScrollFrameScrollBar:Hide() end
    for _, suffix in ipairs({ "Top", "Bottom", "Middle" }) do
        local art = _G["MacroButtonScrollFrame"..suffix]
        if art then art:Hide() end
    end
    for _, name in ipairs({ "MacroHorizontalBarLeft", "MacroHorizontalBarMiddle", "MacroHorizontalBarRight" }) do
        local art = _G[name]
        if art then art:Hide() end
    end
    hideArtwork(MacroFrame, { "ui%-classtrainer%-horizontalbar" })
    Layout.LayoutMacroGrid()
    if MacroFrameTab1 and MacroFrameTab2 then
        local tabWidth = MacroFrameTab1:GetWidth() + MacroFrameTab2:GetWidth()
        MacroFrameTab1:ClearAllPoints()
        MacroFrameTab1:SetPoint("TOPLEFT", MacroFrame, "TOPLEFT", math.max(20, (WINDOW_WIDTH - tabWidth) / 2), -39)
    end


    if MacroFrameEnterMacroText then
        MacroFrameEnterMacroText:ClearAllPoints()
        MacroFrameEnterMacroText:SetText("Macro Commands:")
        MacroFrameEnterMacroText:SetPoint("BOTTOMLEFT", MacroFrameTextBackground, "TOPLEFT", 4, 2)
    end
    if MacroEditButton then
        MacroEditButton:SetSize(84, 24)
        if MacroEditButton.SetText then
            MacroEditButton:SetText("Edit Info")
        elseif MacroEditButton.GetFontString then
            local label = MacroEditButton:GetFontString()
            if label then label:SetText("Edit Info") end
        end
    end
    if MacroFrameSelectedMacroButton then MacroFrameSelectedMacroButton:SetSize(51, 51) end

    if MacroFrameTextBackground then
        MacroFrameTextBackground:SetSize(410, 101)
        MacroFrameTextBackground:ClearAllPoints()
        MacroFrameTextBackground:SetPoint("TOP", MacroFrame, "TOP", 0, -371)
        styleMacroCommandBackground()
    end
    if MacroFrameScrollFrame then
        MacroFrameScrollFrame:SetSize(379, 84)
        MacroFrameScrollFrame:ClearAllPoints()
        MacroFrameScrollFrame:SetPoint("TOP", MacroFrame, "TOP", 0, -379)
    end
    if MacroFrameScrollFrameScrollBar then
        restoreCommandScrollArt()
        if MacroFrameText and not MacroFrame.macronatorTextScrollbarHooked then
            MacroFrameText:HookScript("OnTextChanged", function()
                if MacroFrameScrollFrameScrollBar then MacroFrameScrollFrameScrollBar:Show() end
                updateMacroByteCount()
            end)
            MacroFrame.macronatorTextScrollbarHooked = true
        end
    end
    if MacroFrameText then
        MacroFrameText:SetMaxLetters(MAX_MACRO_TEXT_BYTES)
        if MacroFrameText.SetMaxBytes then
            MacroFrameText:SetMaxBytes(MAX_MACRO_TEXT_BYTES)
        end
        MacroFrameText:SetSize(365, 78)
        updateMacroByteCount()
        if not MacroFrame.macronatorCommandFontAdjusted then
            local font, size, flags = MacroFrameText:GetFont()
            if font and size then
                MacroFrameText:SetFont(font, size + 1, flags)
                MacroFrame.macronatorCommandFontAdjusted = true
            end
        end
    end
    if MacroFrameTextButton then MacroFrameTextButton:SetSize(377, 84) end
    if MacroFrameCharLimitText then
        MacroFrameCharLimitText:ClearAllPoints()
        MacroFrameCharLimitText:SetWidth(100)
        MacroFrameCharLimitText:SetJustifyH("RIGHT")
        MacroFrameCharLimitText:SetPoint("BOTTOMRIGHT", MacroFrameTextBackground, "TOPRIGHT", -6, 2)
        updateMacroByteCount()
    end
    if MacroNewButton then
        MacroNewButton:SetSize(84, 24)
        MacroNewButton:SetText("Create")
        MacroNewButton:ClearAllPoints()
        MacroNewButton:SetPoint("BOTTOMLEFT", MacroFrame, "BOTTOMLEFT", GRID_OUTER_MARGIN, 18)
    end
    if MacroExitButton then
        MacroExitButton:Hide()
    end
    if MacroDeleteButton then
        MacroDeleteButton:SetSize(84, 24)
        MacroDeleteButton:ClearAllPoints()
        MacroDeleteButton:SetPoint("BOTTOMRIGHT", MacroFrame, "BOTTOMRIGHT", -GRID_OUTER_MARGIN, 18)
    end
    if MacroFrameCloseButton then
        MacroFrameCloseButton:ClearAllPoints()
        MacroFrameCloseButton:SetPoint("TOPRIGHT", MacroFrame, "TOPRIGHT", -5, -5)
    end
    installSelectedMacroClusterHooks()
    positionSelectedMacroCluster()
    MacroFrame.macronatorLayoutApplied = true
end

local function createPopupButtons()
    if not MacroPopupFrame or not MacroPopupScrollFrame then return end
    for i = 1, POPUP_COLUMNS * POPUP_ROWS do
        local button = _G["MacroPopupButton"..i]
        if not button then
            button = CreateFrame("CheckButton", "MacroPopupButton"..i, MacroPopupFrame, "MacroPopupButtonTemplate")
        end
        if button then
            button:SetID(i)
            button:SetSize(POPUP_BUTTON_SIZE, POPUP_BUTTON_SIZE)
            button:ClearAllPoints()
            local column = (i - 1) % POPUP_COLUMNS
            local row = math.floor((i - 1) / POPUP_COLUMNS)
            button:SetPoint("TOPLEFT", MacroPopupScrollFrame, "TOPLEFT", column * POPUP_ROW_HEIGHT, -row * POPUP_ROW_HEIGHT)
            local icon = _G["MacroPopupButton"..i.."Icon"]
            if icon then
                icon:ClearAllPoints()
                icon:SetSize(34, 34)
                icon:SetPoint("CENTER", button, "CENTER", 0, -1)
            end
            for _, region in ipairs({ button:GetRegions() }) do
                if region:GetObjectType() == "Texture" and region ~= icon then
                    local texture = region:GetTexture()
                    if type(texture) == "string" and string.find(string.lower(texture), "ui%-emptyslot%-disabled") then
                        region:SetSize(43, 43)
                        region:ClearAllPoints()
                        region:SetPoint("CENTER", button, "CENTER", 0, -1)
                    end
                end
            end
        end
    end
end

local function applyNameArtToSearchBox()
    local function applyACPStyle(editBox, isSearch)
        if not editBox or editBox.macronatorACPStyleApplied then return end
        for _, region in ipairs({ editBox:GetRegions() }) do
            if region:GetObjectType() == "Texture" then region:Hide() end
        end

        local function addSlice(name, size, point, relative, relativePoint, x, y)
            local slice = editBox:CreateTexture(nil, "BACKGROUND")
            local uv = ACP_SEARCH_UV[name]
            slice:SetTexture(ACP_SEARCH_TEXTURE)
            slice:SetTexCoord(uv[1], uv[2], uv[3], uv[4])
            slice:SetSize(size[1], size[2])
            slice:SetPoint(point, relative, relativePoint, x, y)
            return slice
        end

        local left = addSlice("left", {8, 20}, "LEFT", editBox, "LEFT", -5, 0)
        local right = addSlice("right", {8, 20}, "RIGHT", editBox, "RIGHT", 0, 0)
        local middle = editBox:CreateTexture(nil, "BACKGROUND")
        middle:SetTexture(ACP_SEARCH_TEXTURE)
        local uv = ACP_SEARCH_UV.middle
        middle:SetTexCoord(uv[1], uv[2], uv[3], uv[4])
        middle:SetHeight(20)
        middle:SetPoint("LEFT", left, "RIGHT", 0, 0)
        middle:SetPoint("RIGHT", right, "LEFT", 0, 0)

        local glowPieces = {}
        for _, piece in ipairs({
            {left, ACP_FOCUS_UV.left},
            {middle, ACP_FOCUS_UV.middle},
            {right, ACP_FOCUS_UV.right},
        }) do
            local glow = editBox:CreateTexture(nil, "OVERLAY")
            glow:SetTexture(ACP_FOCUS_TEXTURE)
            local coords = piece[2]
            glow:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
            glow:SetAllPoints(piece[1])
            glow:SetBlendMode("ADD")
            glow:SetVertexColor(1, 0.82, 0, 0.8)
            glow:Hide()
            glowPieces[#glowPieces + 1] = glow
        end
        local icon, clear
        if isSearch then
            icon = editBox:CreateTexture(nil, "OVERLAY")
            uv = ACP_SEARCH_UV.magnifier
            icon:SetTexture(ACP_SEARCH_TEXTURE)
            icon:SetTexCoord(uv[1], uv[2], uv[3], uv[4])
            icon:SetSize(10, 10)
            icon:SetPoint("LEFT", editBox, "LEFT", 1, -1)

            clear = CreateFrame("Button", nil, editBox)
            clear:SetSize(17, 17)
            clear:SetPoint("RIGHT", editBox, "RIGHT", -3, 0)
            clear.icon = clear:CreateTexture(nil, "ARTWORK")
            uv = ACP_SEARCH_UV.clear
            clear.icon:SetTexture(ACP_SEARCH_TEXTURE)
            clear.icon:SetTexCoord(uv[1], uv[2], uv[3], uv[4])
            clear.icon:SetSize(10, 10)
            clear.icon:SetPoint("TOPLEFT", clear, "TOPLEFT", 3, -3)
            clear.icon:SetAlpha(0.5)
            clear:SetScript("OnEnter", function(self) self.icon:SetAlpha(1) end)
            clear:SetScript("OnLeave", function(self) self.icon:SetAlpha(0.5) end)
            clear:SetScript("OnClick", function()
                editBox:SetText("")
                editBox:SetFocus()
            end)
        end

        local function updateDecor()
            local empty = (editBox:GetText() or "") == ""
            local focused = editBox.macronatorACPFocused and true or false
            for _, glow in ipairs(glowPieces) do
                if focused then glow:Show() else glow:Hide() end
            end
            if isSearch then
                local tint = (focused or not empty) and 1 or 0.6
                icon:SetVertexColor(tint, tint, tint)
                if focused or not empty then clear:Show() else clear:Hide() end
                setPopupHint(editBox, "macronatorSearchHint", "Search Icon", empty)
            else
                local isNewMacro = MacroPopupFrame and MacroPopupFrame.mode == "new"
                setPopupHint(editBox, "macronatorNameHint", "Name", isNewMacro and empty)
            end
        end

        editBox:SetTextInsets(16, 20, 0, 0)
        editBox:SetJustifyH("LEFT")
        editBox:SetJustifyV("MIDDLE")
        editBox.macronatorACPFocused = editBox:HasFocus() and true or false
        editBox:HookScript("OnEditFocusGained", function()
            editBox.macronatorACPFocused = true
            updateDecor()
        end)
        editBox:HookScript("OnEditFocusLost", function()
            editBox.macronatorACPFocused = false
            updateDecor()
        end)
        editBox:HookScript("OnHide", function()
            editBox.macronatorACPFocused = false
            updateDecor()
        end)
        editBox:HookScript("OnShow", function()
            editBox.macronatorACPFocused = editBox:HasFocus() and true or false
            updateDecor()
        end)
        editBox:HookScript("OnTextChanged", updateDecor)
        editBox.macronatorACPStyleApplied = true
        editBox.macronatorClearButton = clear
        updateDecor()
    end

    applyACPStyle(MacroPopupEditBox, false)
    applyACPStyle(MacroPopupSearchBox, true)

    for _, name in ipairs({"MacroPopupNameLeft", "MacroPopupNameMiddle", "MacroPopupNameRight"}) do
        local oldArt = _G[name]
        if oldArt then
            oldArt:SetAlpha(0)
            oldArt:Hide()
        end
    end
end

-- The Forever companion may need to reapply field art after Blizzard creates
-- the popup edit boxes, which can happen after the first layout pass.
Layout.ApplyPopupFieldStyle = applyNameArtToSearchBox

function Layout.LayoutPopupControls()
    if not MacroPopupFrame or not MacroFrame then return end
    NUM_ICONS_PER_ROW = POPUP_COLUMNS
    NUM_ICON_ROWS = POPUP_ROWS
    NUM_MACRO_ICONS_SHOWN = POPUP_COLUMNS * POPUP_ROWS
    MACRO_ICON_ROW_HEIGHT = POPUP_ROW_HEIGHT
    MacroPopupFrame:SetSize(POPUP_WIDTH, POPUP_HEIGHT)
    MacroPopupFrame:ClearAllPoints()
    MacroPopupFrame:SetPoint("LEFT", MacroFrame, "RIGHT", POPUP_WINDOW_GAP, -POPUP_HEIGHT_REDUCTION / 2)
    MacroPopupFrame:SetClampedToScreen(true)
    if MacroPopupEditBox then
        MacroPopupEditBox:SetSize(POPUP_FIELD_WIDTH, POPUP_FIELD_HEIGHT)
        MacroPopupEditBox:ClearAllPoints()
        MacroPopupEditBox:SetPoint("TOPLEFT", MacroPopupFrame, "TOPLEFT", POPUP_FIELD_LEFT, -(41 - POPUP_HEIGHT_REDUCTION))
        MacroPopupEditBox:SetTextInsets(16, 20, 0, 0)
        MacroPopupEditBox:SetJustifyH("LEFT")
        MacroPopupEditBox:SetJustifyV("MIDDLE")
        MacroPopupEditBox:SetMaxLetters(16)
        if not MacroPopupEditBox.macronatorHintHooks then
            MacroPopupEditBox:HookScript("OnTextChanged", updatePopupFieldHints)
            MacroPopupEditBox.macronatorHintHooks = true
        end
    end
    for _, region in ipairs({ MacroPopupFrame:GetRegions() }) do
        if region:GetObjectType() == "FontString" then
            local text = region:GetText()
            if text == MACRO_POPUP_CHOOSE_ICON then
                region:Hide()
            elseif text == MACRO_POPUP_TEXT or text == "Enter Macro Name (Max 16 Characters):" then
                region:Hide()
            end
        end
    end
    if MacroPopupScrollFrame then
        -- The popup uses ClassTrainerListScrollFrameTemplate in the stock UI.
        -- Hide its separate decorative rail so only the actual narrow slider remains.
        hideArtwork(MacroPopupScrollFrame, { "ui%-classtrainer%-scrollbar" })
        MacroPopupScrollFrame:SetSize(POPUP_GRID_WIDTH + 8, POPUP_SCROLL_FRAME_HEIGHT)
        MacroPopupScrollFrame:ClearAllPoints()
        MacroPopupScrollFrame:SetPoint("TOPLEFT", MacroPopupFrame, "TOPLEFT", POPUP_GRID_LEFT, -(69 - POPUP_HEIGHT_REDUCTION))
    end
    if MacroPopupScrollFrameScrollBar then
        MacroPopupScrollFrameScrollBar:ClearAllPoints()
        MacroPopupScrollFrameScrollBar:SetWidth(13)
        -- Shorten the bar by 25% and center it within the icon selection height.
        MacroPopupScrollFrameScrollBar:SetPoint("TOPLEFT", MacroPopupScrollFrame, "TOPLEFT", POPUP_GRID_WIDTH + 8, -POPUP_SCROLLBAR_TOP_INSET)
        MacroPopupScrollFrameScrollBar:SetPoint("BOTTOMLEFT", MacroPopupScrollFrame, "TOPLEFT", POPUP_GRID_WIDTH + 8, -POPUP_GRID_HEIGHT + POPUP_SCROLLBAR_BOTTOM_INSET)
        MacroPopupScrollFrameScrollBar:Show()
    end
    createPopupButtons()
    if MacroPopupSearchBox then
        MacroPopupSearchBox:SetSize(POPUP_SEARCH_WIDTH, POPUP_FIELD_HEIGHT)
        MacroPopupSearchBox:ClearAllPoints()
        -- Center the field vertically on the footer button row.
        MacroPopupSearchBox:SetPoint("LEFT", MacroPopupFrame, "BOTTOMLEFT", POPUP_FIELD_LEFT, 26)
        MacroPopupSearchBox:SetTextInsets(16, 20, 0, 0)
        MacroPopupSearchBox:SetJustifyH("LEFT")
        MacroPopupSearchBox:SetJustifyV("MIDDLE")
        MacroPopupSearchBox:SetMaxLetters(16)
        if not MacroPopupSearchBox.macronatorHintHooks then
            -- HookScript preserves IconSearch.lua's existing filter handler.
            MacroPopupSearchBox:HookScript("OnTextChanged", updatePopupFieldHints)
            MacroPopupSearchBox.macronatorHintHooks = true
        end
        applyNameArtToSearchBox()
    end
    if MacroPopupCancelButton then
        MacroPopupCancelButton:SetSize(84, 24)
        MacroPopupCancelButton:ClearAllPoints()
        MacroPopupCancelButton:SetPoint("BOTTOMRIGHT", MacroPopupFrame, "BOTTOMRIGHT", -18, 18)
    end
    if MacroPopupOkayButton and MacroPopupCancelButton then
        MacroPopupOkayButton:SetSize(84, 24)
        MacroPopupOkayButton:ClearAllPoints()
        MacroPopupOkayButton:SetPoint("RIGHT", MacroPopupCancelButton, "LEFT", -6, 0)
        MacroPopupOkayButton:SetText("Confirm")
    end
    updatePopupFieldHints()
end

local function applyBaseLayout()
    if not MacroFrame then return end
    enforceMacroOwnership()
    installPopupTransactionBehavior()
    positionMacroFrames()
    applyClientBackdrop(MacroFrame, "macronatorNativeBackdrop", {
        "ui%-character%-general%-topleft", "ui%-character%-general%-topright",
        "macroframe%-botleft", "macroframe%-botright",
    }, { left = 8, right = 8, top = 8, bottom = 8 }, "Interface\\Buttons\\WHITE8X8", 0.80)
    applyClientBackdrop(MacroPopupFrame, "macronatorNativeBackdrop", {
        "macropopup%-topleft", "macropopup%-topright",
        "macropopup%-botleft", "macropopup%-botright",
    }, { left = 8, right = 8, top = 8, bottom = 8 }, "Interface\\Buttons\\WHITE8X8", 0.80)
    installDetailVisibility()
    layoutMacroControls()
    raiseMainFrameArtwork()
    installMacroGridRefreshHook()
    Layout.LayoutPopupControls()
    if not MacroFrame.macronatorLayoutShowHooked then
        MacroFrame:HookScript("OnShow", function()
            if foreverLayoutIsActive() then
                return _G.MacronatorForeverLayout.Apply()
            end
            enforceMacroOwnership()
            positionMacroFrames(MacroPopupFrame and MacroPopupFrame:IsShown())
            layoutMacroControls()
            raiseMainFrameArtwork()
            Layout.LayoutPopupControls()
        end)
        MacroFrame.macronatorLayoutShowHooked = true
    end
    if MacroPopupFrame and not MacroPopupFrame.macronatorLayoutShowHooked then
        MacroPopupFrame:HookScript("OnShow", function()
            if foreverLayoutIsActive() then
                return _G.MacronatorForeverLayout.Apply()
            end
            enforceMacroOwnership()
            positionMacroFrames(true)
            layoutMacroControls()
            raiseMainFrameArtwork()
            Layout.LayoutPopupControls()
        end)
        MacroPopupFrame:HookScript("OnHide", function()
            if foreverLayoutIsActive() then
                return _G.MacronatorForeverLayout.Apply()
            end
            positionMacroFrames(false)
            layoutMacroControls()
            raiseMainFrameArtwork()
            Layout.LayoutPopupControls()
        end)
        MacroPopupFrame.macronatorLayoutShowHooked = true
    end
end

local function applyLayout()
    if not MacroFrame then return end
    if foreverLayoutIsActive() then
        return _G.MacronatorForeverLayout.Apply()
    end
    return applyBaseLayout()
end

function Layout.PositionBaseSelectedMacroCluster()
    if foreverLayoutIsActive() then return end
    if positionSelectedMacroCluster then positionSelectedMacroCluster() end
end
-- The Forever companion calls this explicitly as the geometry foundation,
-- then applies its own anchors and artwork. Normal startup is dispatched above.
Layout.ApplyBase = applyBaseLayout
Layout.Apply = applyLayout
Layout.PositionFrames = positionMacroFrames

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, addon)
    if event == "PLAYER_LOGIN" or addon == "Blizzard_MacroUI" then applyLayout() end
end)
