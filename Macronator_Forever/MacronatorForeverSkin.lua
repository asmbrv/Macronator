-- Macronator Forever Skin
-- Optional layout and art companion for Macronator. When loaded, the base dispatches
-- macro-window setup here; its 3.3.5a geometry is the scaffold, then Forever owns final anchors.

local GRID_BUTTONS, POPUP_BUTTONS, GRID_COLUMNS = 36, 56, 9
local ROOT = "Interface\\AddOns\\Macronator_Forever\\Textures\\"
local CONTROLS = ROOT .. "controls-basic.tga"
local SEARCH_FIELD_TEXTURE = ROOT .. "commonsearch.blp"
local SEARCH_FIELD_UV = {
    left = {0.886719, 0.949219, 0.335938, 0.648438},
    middle = {0.003906, 0.878906, 0.335938, 0.648438},
    right = {0.003906, 0.066406, 0.664062, 0.976562},
    magnifier = {0.074219, 0.167969, 0.664062, 0.851562},
    clear = {0.175781, 0.253906, 0.664062, 0.820312},
}
-- Match the black nine-slice silver buttons used by Forever Keybindings.
local TAB_SILVER_BUTTON = "Interface\\Buttons\\UI-Silver-Button-"
local TAB_SILVER_U = {0, 0.09375, 0.53125, 0.625}
local TAB_SILVER_V = {0, 0.1875, 0.625, 0.8125}
local TAB_SILVER_CORNER_W, TAB_SILVER_CORNER_H = 12, 6
local TAB_GAP = 0
local GRID_OUTER_MARGIN_FALLBACK = 25
-- The rendered Forever rim is slightly asymmetric around the frame anchor;
-- this visual correction equalizes the visible left/right column margins.
local GRID_VISUAL_CENTER_OFFSET_X = 6
local GRID_CONTAINER_INSET_X = 6
-- Keep popup edit controls in step with the base addon's 3.3.5a properties.
local POPUP_NAME_WIDTH, POPUP_SEARCH_WIDTH, POPUP_FIELD_HEIGHT = 160, 160, 22
-- Shorten only the Forever popup from the top; its bottom edge and footer stay put.
local POPUP_HEIGHT_REDUCTION = 23
local POPUP_FOREVER_HEIGHT = 416 - POPUP_HEIGHT_REDUCTION
local SCROLL_ARROW_SIZE, SCROLL_THUMB_CAP_SIZE = 13, 8
local BUTTONS = ROOT .. "chrome-buttons.tga"
local FRAME = ROOT .. "chrome-frame.tga"
-- Forever uses a separate embossed slot plate, bronze border, and macro icon.
-- Keep each as its own layer to prevent the plate from drawing over the rim.
local SLOT_BACKGROUND = ROOT .. "bagsitemslot2xc60.blp"
local SLOT_ART_ATLAS = ROOT .. "uiactionbar2xc60.blp"
local SLOT_BORDER_UV = {0, 0.09375, 0.677734375, 0.7734375}
-- The selected-slot atlas tile has a shadow strip beneath the actual rim.
-- End the crop at the gold frame's bottom edge so it cannot leak into the row gap.
local SLOT_SELECTED_BORDER_UV = {0, 0.09375, 0.775390625, 0.8603515625}
-- Compensate for the selected tile's different visible bounds after cropping,
-- so its rim matches the traditional border instead of appearing oversized.
local SLOT_SELECTED_BORDER_WIDTH_SCALE = 0.96
local SLOT_SELECTED_BORDER_HEIGHT_SCALE = 0.892
-- Independent fine positioning for the large preview icon; does not move its rim.
-- X negative moves left; WoW anchor Y is positive upward, so 5 is 1 px below the prior 6.
local PREVIEW_ICON_OFFSET_X, PREVIEW_ICON_OFFSET_Y = -1, 5
local COMMAND_EDITOR_GAP, SELECTED_PREVIEW_GAP, SELECTED_NAME_GAP = 5, 5, 3
local COMMAND_EDITOR_HEIGHT, COMMAND_SCROLL_TOP_INSET = 101, 8
local COMMAND_SCROLL_LEFT_INSET, COMMAND_SCROLL_RIGHT_INSET = 11, 20
local SELECTED_CLUSTER_BOTTOM_OFFSET = 18

local function texture(owner, layer, file, coords)
    local region = owner:CreateTexture(nil, layer)
    region:SetTexture(file)
    if coords then region:SetTexCoord(coords[1], coords[2], coords[3], coords[4]) end
    return region
end

local function hideTextures(frame, except)
    if not frame then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" and not (except and except[region]) then
            region:Hide()
        end
    end
end

local function clearLegacySlotArtwork(frame, keep, depth)
    if not frame then return end
    depth = depth or 0
    local regions = frame.macronatorForeverArtworkRegions
    if not regions then
        regions = { frame:GetRegions() }
        frame.macronatorForeverArtworkRegions = regions
    end
    for i = 1, #regions do
        local region = regions[i]
        if region:GetObjectType() == "Texture" and not (keep and keep[region]) then
            region:SetTexture(nil)
            region:Hide()
        end
    end
    -- Child and region lists are stable after skinning the fixed Blizzard templates.
    -- Cache them once; tab/update clicks then reuse references without per-frame tables.
    if depth < 3 and frame.GetChildren then
        local children = frame.macronatorForeverArtworkChildren
        if not children then
            children = { frame:GetChildren() }
            frame.macronatorForeverArtworkChildren = children
        end
        for i = 1, #children do
            clearLegacySlotArtwork(children[i], keep, depth + 1)
        end
    end
end

local function hideOldArtwork(frame, fragments)
    if not frame then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" then
            local path = region:GetTexture()
            if type(path) == "string" then
                path = string.lower(path)
                for _, fragment in ipairs(fragments) do
                    if string.find(path, fragment) then region:Hide(); break end
                end
            end
        end
    end
end

local function paintFrame(frame, isDialog)
    if not frame or frame.macronatorForeverFrameArt then return end
    if frame.SetBackdrop then frame:SetBackdrop(nil) end

    -- The base layout uses a dark translucent panel. A tiled rock texture looked
    -- pale in-game and made the Forever frame appear washed out.
    local background = texture(frame, "BACKGROUND")
    background:SetTexture(0, 0, 0, 0.8)
    -- Use the same interior bounds under the shared main-window frame art for
    -- both frames. This aligns the popup's fill with the inner edge of its rim.
    if isDialog then
        -- Extend only the popup fill to the inner edge of its frame artwork.
        background:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -8)
        background:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 8)
    else
        background:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -24)
        background:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 10)
    end

    local art = { background = background }
    local function corner(key, file, width, height, uv, point, x, y)
        local tex = texture(frame, "BORDER", file, uv)
        tex:SetSize(width, height)
        tex:SetPoint(point, frame, point, x, y)
        art[key] = tex
        return tex
    end
    local function edge(key, file, width, height, uv, ownFirst, relativeFirst, relativeFirstPoint, firstX, firstY, ownSecond, relativeSecond, relativeSecondPoint, secondX, secondY)
        local tex = texture(frame, "BORDER", file, uv)
        if width then tex:SetWidth(width) end
        if height then tex:SetHeight(height) end
        tex:SetDrawLayer("BORDER", -1)
        tex:SetPoint(ownFirst, relativeFirst, relativeFirstPoint, firstX or 0, firstY or 0)
        tex:SetPoint(ownSecond, relativeSecond, relativeSecondPoint, secondX or 0, secondY or 0)
        art[key] = tex
    end

    -- Reuse the exact same Forever main-window frame art for both windows.
    -- The popup fill still uses its own inset above, while this border keeps the
    -- same UV slices and edge joins as the main frame.
    local topLeftUV = isDialog
        and {664/1024, 854/1024, 204/512, 4/512}
        or {466/1024, 656/1024, 268/512, 458/512}
    local topRightUV = isDialog
        and {4/1024, 194/1024, 468/512, 268/512}
        or {664/1024, 854/1024, 268/512, 458/512}
    local tl = corner("topLeft", FRAME, 95, 95, topLeftUV, "TOPLEFT", 0, 0)
    local tr = corner("topRight", FRAME, 95, 95, topRightUV, "TOPRIGHT", 0, 0)
    local bl = corner("bottomLeft", FRAME, 95, 100, {664/1024,854/1024,4/512,204/512}, "BOTTOMLEFT", 0, 0)
    local br = corner("bottomRight", FRAME, 95, 100, {4/1024,194/1024,268/512,468/512}, "BOTTOMRIGHT", 0, 0)
    -- The new-macro popup reuses the bottom rail artwork upside down at the
    -- top. Only this dialog's top-edge UVs change; all anchors and sizing stay.
    local topEdgeUV = isDialog
        and {400/1024, 656/1024, 204/512, 4/512}
        or {202/1024, 458/1024, 268/512, 458/512}
    edge("top", FRAME, nil, 95, topEdgeUV, "TOPLEFT", tl, "TOPRIGHT", -1, 0, "TOPRIGHT", tr, "TOPLEFT", 1, 0)
    edge("bottom", FRAME, nil, 100, {400/1024,656/1024,4/512,204/512}, "BOTTOMLEFT", bl, "BOTTOMRIGHT", -1, 0, "BOTTOMRIGHT", br, "BOTTOMLEFT", 1, 0)
    edge("left", FRAME, 95, nil, {4/1024,194/1024,4/512,260/512}, "TOPLEFT", tl, "BOTTOMLEFT", 0, 1, "BOTTOMLEFT", bl, "TOPLEFT", 0, -1)
    edge("right", FRAME, 95, nil, {202/1024,392/1024,4/512,260/512}, "TOPRIGHT", tr, "BOTTOMRIGHT", 0, 1, "BOTTOMRIGHT", br, "TOPRIGHT", 0, -1)
    frame.macronatorForeverFrameArt = art
end

local function skinCloseButton(button)
    if not button then return end
    -- Keep the close control inside the Forever title strip.
    button:SetSize(20, 20)
    if MacroFrame then
        button:ClearAllPoints()
        -- Align the close button's center with the title's center line.
        button:SetPoint("RIGHT", MacroFrame, "TOPRIGHT", -10, -27)
    end
    if button.macronatorForeverClose then return end
    for _, method in ipairs({"GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture"}) do
        local tex = button[method] and button[method](button)
        if tex then tex:SetTexture(nil); tex:Hide() end
    end
    local states = {
        {"SetNormalTexture", "GetNormalTexture", {292/512,356/512,148/512,212/512}},
        {"SetPushedTexture", "GetPushedTexture", {436/512,500/512,148/512,212/512}},
        {"SetDisabledTexture", "GetDisabledTexture", {364/512,428/512,148/512,212/512}},
        {"SetHighlightTexture", "GetHighlightTexture", {4/512,68/512,220/512,284/512}},
    }
    for _, state in ipairs(states) do
        local tex = button[state[2]] and button[state[2]](button)
        if not tex then tex = button:CreateTexture(nil, state[1] == "SetHighlightTexture" and "HIGHLIGHT" or "ARTWORK"); button[state[1]](button, tex) end
        tex:SetTexture(BUTTONS)
        tex:SetTexCoord(unpack(state[3]))
        tex:SetAllPoints(button)
        tex:Show()
        if state[1] == "SetHighlightTexture" then tex:SetBlendMode("ADD") end
    end
    if MacroFrame then button:SetFrameLevel(MacroFrame:GetFrameLevel() + 10) end
    button.macronatorForeverClose = true
end

local function skinTab(tab)
    if not tab then return end
    local name = tab:GetName()
    if not name then return end
    local art = tab.macronatorForeverTabArt
    if not art or not art.pieces then
        art = { pieces = {} }
        for row = 1, 3 do
            for column = 1, 3 do
                art.pieces[#art.pieces + 1] = texture(tab, "ARTWORK", TAB_SILVER_BUTTON .. "Up")
            end
        end
        tab.macronatorForeverTabArt = art
    end
    -- The Keybindings selected-state atlas draws a bright yellow stripe across
    -- the tab. Keep the tabs in the black-button style and use text color alone
    -- to indicate which page is active.
    local keep = {}
    for _, piece in ipairs(art.pieces) do keep[piece] = true end
    hideTextures(tab, keep)

    for row = 1, 3 do
        for column = 1, 3 do
            local index = (row - 1) * 3 + column
            local piece = art.pieces[index]
            piece:ClearAllPoints()
            piece:SetTexture(TAB_SILVER_BUTTON .. "Up")
            piece:SetTexCoord(TAB_SILVER_U[column], TAB_SILVER_U[column + 1],
                TAB_SILVER_V[row], TAB_SILVER_V[row + 1])
            if column == 1 then
                piece:SetPoint("LEFT", tab, "LEFT", 0, 0)
                piece:SetWidth(TAB_SILVER_CORNER_W)
            elseif column == 3 then
                piece:SetPoint("RIGHT", tab, "RIGHT", 0, 0)
                piece:SetWidth(TAB_SILVER_CORNER_W)
            else
                piece:SetPoint("LEFT", tab, "LEFT", TAB_SILVER_CORNER_W, 0)
                piece:SetPoint("RIGHT", tab, "RIGHT", -TAB_SILVER_CORNER_W, 0)
            end
            if row == 1 then
                piece:SetPoint("TOP", tab, "TOP", 0, 0)
                piece:SetHeight(TAB_SILVER_CORNER_H)
            elseif row == 3 then
                piece:SetPoint("BOTTOM", tab, "BOTTOM", 0, 0)
                piece:SetHeight(TAB_SILVER_CORNER_H)
            else
                piece:SetPoint("TOP", tab, "TOP", 0, -TAB_SILVER_CORNER_H)
                piece:SetPoint("BOTTOM", tab, "BOTTOM", 0, TAB_SILVER_CORNER_H)
            end
            piece:SetDrawLayer("ARTWORK", 1)
            piece:Show()
        end
    end
    local highlight = tab:GetHighlightTexture()
    if highlight then highlight:SetTexture(nil); highlight:Hide() end

    local text = _G[name .. "Text"]
    if text then
        text:SetWidth(0)
        local maxLabelWidth = text:GetStringWidth()
        for _, tabName in ipairs({"MacroFrameTab1Text", "MacroFrameTab2Text"}) do
            local otherText = _G[tabName]
            if otherText and otherText.GetStringWidth then
                maxLabelWidth = math.max(maxLabelWidth, otherText:GetStringWidth())
            end
        end
        local width = math.max(62, math.floor(maxLabelWidth + 40.5))
        tab:SetWidth(width)
        text:ClearAllPoints()
        text:SetPoint("CENTER", tab, "CENTER", 0, 0)
        text:SetWidth(width - 40)
        text:SetJustifyH("CENTER")
        text:SetJustifyV("MIDDLE")
    end
    tab:SetHeight(32)
    tab.macronatorForeverTabArt = art
    tab.macronatorForeverTabKeep = keep
    tab.macronatorForeverTab = true

    local function update(self)
        hideTextures(tab, keep)
        local active = PanelTemplates_GetSelectedTab and PanelTemplates_GetSelectedTab(MacroFrame) == self:GetID()
        for _, piece in ipairs(art.pieces) do piece:Show() end
        if text then
            text:SetFontObject(active and GameFontHighlightSmall or GameFontNormalSmall)
        end
        -- Draw the selected tab above its neighbor to keep the shared seam clean.
        local parent = tab:GetParent()
        if parent then tab:SetFrameLevel(parent:GetFrameLevel() + (active and 4 or 1)) end
    end
    tab.macronatorForeverTabUpdate = update
    if not tab.macronatorForeverTabHooks then
        tab:HookScript("OnShow", function(self)
            self.macronatorForeverTabUpdate(self)
        end)
        tab:HookScript("OnClick", function()
            if MacroFrameTab1 then MacroFrameTab1.macronatorForeverTabUpdate(MacroFrameTab1) end
            if MacroFrameTab2 then MacroFrameTab2.macronatorForeverTabUpdate(MacroFrameTab2) end
        end)
        tab.macronatorForeverTabHooks = true
    end
    update(tab)
end

local function centerMacroTabs()
    if not (MacroFrame and MacroFrameTab1 and MacroFrameTab2) then return end
    local first, second = MacroFrameTab1, MacroFrameTab2
    local total = first:GetWidth() + second:GetWidth() + TAB_GAP
    first:ClearAllPoints()
    first:SetPoint("TOPLEFT", MacroFrame, "TOP", GRID_VISUAL_CENTER_OFFSET_X - total / 2 - 1, -48)
    second:ClearAllPoints()
    second:SetPoint("TOPLEFT", first, "TOPRIGHT", TAB_GAP, 0)
end

local function centerMacroGridInWindow()
    if not (MacroFrame and MacroButtonScrollFrame) then return end
    MacroButtonScrollFrame:ClearAllPoints()
    -- Center the rendered column bounds against the Forever window border.
    MacroButtonScrollFrame:SetPoint("TOP", MacroFrame, "TOP", GRID_VISUAL_CENTER_OFFSET_X, -76)
end

local function getGridOuterMargin()
    local layout = _G.MacronatorLayout
    if layout and type(layout.GetGridOuterMargin) == "function" then
        local margin = layout.GetGridOuterMargin()
        if type(margin) == "number" then return margin end
    end
    return GRID_OUTER_MARGIN_FALLBACK
end

local function getGridLeftInset()
    if MacroFrame and MacroButtonScrollFrame and MacroButtonContainer and MacroButton1 then
        local frameWidth = MacroFrame:GetWidth()
        local scrollWidth = MacroButtonScrollFrame:GetWidth()
        local containerWidth = MacroButtonContainer:GetWidth()
        local rim = MacroButton1.macronatorForeverSlotBorder
        local buttonWidth = MacroButton1:GetWidth()
        local rimOverhang = rim and math.max(0, (rim:GetWidth() - buttonWidth) / 2) or 1
        return (frameWidth - scrollWidth) / 2 + GRID_VISUAL_CENTER_OFFSET_X
            + (scrollWidth - containerWidth) / 2 + GRID_CONTAINER_INSET_X - rimOverhang
    end
    return getGridOuterMargin()
end

local function getGridRightInset()
    if MacroFrame and MacroButtonScrollFrame and MacroButtonContainer and MacroButton1 then
        local frameWidth = MacroFrame:GetWidth()
        local scrollWidth = MacroButtonScrollFrame:GetWidth()
        local containerWidth = MacroButtonContainer:GetWidth()
        local rim = MacroButton1.macronatorForeverSlotBorder
        local buttonWidth = MacroButton1:GetWidth()
        local rimOverhang = rim and math.max(0, (rim:GetWidth() - buttonWidth) / 2) or 1
        return (frameWidth - scrollWidth) / 2 - GRID_VISUAL_CENTER_OFFSET_X
            + (scrollWidth - containerWidth) / 2 + GRID_CONTAINER_INSET_X - rimOverhang
    end
    return getGridOuterMargin()
end
local function updateSlotEmblem(button)
    local emblem = button and button.macronatorForeverSlotEmblem
    if not emblem then return end
    local isPreview = button == MacroFrameSelectedMacroButton
    local icon = button:GetName() and _G[button:GetName() .. "Icon"]
    local iconTexture = icon and icon:GetTexture()
    local shouldShow = isPreview or not (iconTexture and iconTexture ~= "")
    if shouldShow and not emblem:IsShown() then emblem:Show()
    elseif not shouldShow and emblem:IsShown() then emblem:Hide() end
end

local SLOT_STATE_TEXTURE_METHODS = {"GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture", "GetCheckedTexture"}

local function updateSlotSelection(button)
    if not button then return end
    local name = button:GetName()
    local icon = name and _G[name .. "Icon"]
    local isPopupButton = name and string.find(name, "MacroPopupButton", 1, true)
    local isMainMacroButton = name and string.sub(name, 1, 11) == "MacroButton" and not isPopupButton
    local isSelected

    if isPopupButton then
        isSelected = button.macronatorForeverPopupSelected or button:GetChecked()
    elseif isMainMacroButton then
        local id = tonumber(string.sub(name, 12))
        isSelected = MacroFrame and MacroFrame.selectedMacro
            and MacroFrame.selectedMacro == ((MacroFrame.macroBase or 0) + id)
    else
        isSelected = button:GetChecked()
    end

    updateSlotEmblem(button)
    for i = 1, #SLOT_STATE_TEXTURE_METHODS do
        local method = SLOT_STATE_TEXTURE_METHODS[i]
        local stateTexture = button[method] and button[method](button)
        if stateTexture and stateTexture ~= icon then
            stateTexture:SetTexture(nil)
            stateTexture:Hide()
        end
    end

    local border = button.macronatorForeverSlotBorder
    local selectedBorder = button.macronatorForeverSelectedBorder
    local selectedBorderFrame = button.macronatorForeverSelectedBorderFrame
    if not (border and selectedBorder and selectedBorderFrame) then return end
    local keep = button.macronatorForeverKeepRegions
    if keep then clearLegacySlotArtwork(button, keep) end

    border:Show()
    if isSelected then
        selectedBorderFrame:Show()
        selectedBorder:SetTexture(SLOT_ART_ATLAS)
        selectedBorder:SetTexCoord(unpack(SLOT_SELECTED_BORDER_UV))
        selectedBorder:SetAlpha(1)
        selectedBorder:Show()
    else
        selectedBorder:Hide()
        selectedBorderFrame:Hide()
        selectedBorder:SetTexture(nil)
        selectedBorder:SetAlpha(0)
    end
end
local function refreshMainSlotArtwork()
    -- FrameXML re-shows this legacy selected-macro plate in MacroFrame_Update.
    local legacyPlate = MacroFrameSelectedMacroBackground
    if legacyPlate then
        if legacyPlate.SetTexture then legacyPlate:SetTexture(nil) end
        legacyPlate:Hide()
    end
    legacyPlate = MacroFrameSelectedMacroButtonBackground
    if legacyPlate then
        if legacyPlate.SetTexture then legacyPlate:SetTexture(nil) end
        legacyPlate:Hide()
    end
    for i = 1, GRID_BUTTONS do
        updateSlotSelection(_G["MacroButton" .. i])
    end
    updateSlotSelection(MacroFrameSelectedMacroButton)
end

local function refreshPopupSlotArtwork()
    for i = 1, POPUP_BUTTONS do
        local button = _G["MacroPopupButton" .. i]
        if button then
            button.macronatorForeverPopupSelected = button:GetChecked() and true or false
            updateSlotSelection(button)
        end
    end
end

local function skinGridButton(button, icon)
    if not button then return end
    local iconTexture = icon and icon:GetTexture()
    local hasIcon = iconTexture and iconTexture ~= ""
    local keep = {}
    if icon then keep[icon] = true end
    local highlight, checked = button:GetHighlightTexture(), button:GetCheckedTexture()
    if highlight then highlight:SetTexture(nil); highlight:Hide() end
    if checked then checked:SetTexture(nil); checked:Hide() end
    local isPreview = button == MacroFrameSelectedMacroButton
    local cellExtra = isPreview and 7 or 2
    local borderExtra = cellExtra
    local emblem = button.macronatorForeverSlotEmblem
    local border = button.macronatorForeverSlotBorder
    local selectedBorder = button.macronatorForeverSelectedBorder
    local selectedBorderFrame = button.macronatorForeverSelectedBorderFrame
    local isPopupButton = button:GetName() and string.find(button:GetName(), "MacroPopupButton", 1, true)
    if not isPopupButton and not emblem then
        emblem = texture(button, "BACKGROUND", SLOT_BACKGROUND)
        button.macronatorForeverSlotEmblem = emblem
    end
    if emblem then keep[emblem] = true end
    if border then keep[border] = true end
    if selectedBorder then keep[selectedBorder] = true end
    hideTextures(button, keep)

    if not border then
        border = texture(button, "ARTWORK", SLOT_ART_ATLAS, SLOT_BORDER_UV)
        button.macronatorForeverSlotBorder = border
    end
    if not selectedBorderFrame then
        -- The gold rim gets its own higher-level child frame so the slot template
        -- and icon cannot paint over it, regardless of their local texture layers.
        selectedBorderFrame = CreateFrame("Frame", nil, button)
        selectedBorderFrame:SetFrameStrata(button:GetFrameStrata())

        selectedBorderFrame:EnableMouse(false)
        button.macronatorForeverSelectedBorderFrame = selectedBorderFrame
    end
    if not selectedBorder then
        selectedBorder = texture(selectedBorderFrame, "OVERLAY", SLOT_ART_ATLAS,
            SLOT_SELECTED_BORDER_UV)
        button.macronatorForeverSelectedBorder = selectedBorder
    end
    if not button.macronatorForeverSelectionOnShowHooked then
        button:HookScript("OnShow", function(self) updateSlotSelection(self) end)
        button.macronatorForeverSelectionOnShowHooked = true
    end
    if isPopupButton and not button.macronatorForeverSelectionHooked then
        button:HookScript("OnClick", function(self)
            for i = 1, POPUP_BUTTONS do
                local candidate = _G["MacroPopupButton" .. i]
                if candidate then
                    local selected = candidate == self
                    candidate.macronatorForeverPopupSelected = selected
                    candidate:SetChecked(selected and 1 or 0)
                    updateSlotSelection(candidate)
                end
            end
        end)
        button.macronatorForeverSelectionHooked = true
    end
    border:ClearAllPoints()
    border:SetPoint("CENTER", button, "CENTER", 0, -1)
    selectedBorder:ClearAllPoints()
    selectedBorder:SetPoint("CENTER", border, "CENTER", 0, 3)
    -- Draw the slot rim above the icon texture so the large preview cannot
    -- paint over its border, regardless of the selected icon's texture state.
    border:SetDrawLayer("OVERLAY", 2)
    selectedBorder:SetDrawLayer("OVERLAY", 7)
    if emblem then
        emblem:ClearAllPoints()
        local emblemInset = isPreview and 2 or 4 -- enlarge only the large preview emblem by 2 px
        emblem:SetSize(button:GetWidth() - emblemInset, button:GetHeight() - emblemInset)
        emblem:SetPoint("CENTER", button, "CENTER", -1, 2)
        emblem:SetTexture(SLOT_BACKGROUND)
        emblem:SetDrawLayer("BACKGROUND", 0)
        if isPreview or not hasIcon then emblem:Show() else emblem:Hide() end
    end
    -- The dark Forever emblem is aligned with the border and sits behind the icon.
    border:SetSize(button:GetWidth() + borderExtra, button:GetHeight() + borderExtra)
    selectedBorderFrame:ClearAllPoints()
    selectedBorderFrame:SetSize(border:GetWidth(), border:GetHeight())
    selectedBorderFrame:SetPoint("CENTER", button, "CENTER", 0, -1)
    selectedBorderFrame:SetFrameLevel(button:GetFrameLevel() + 4)
    border:SetTexture(SLOT_ART_ATLAS)
    border:SetTexCoord(SLOT_BORDER_UV[1], SLOT_BORDER_UV[2], SLOT_BORDER_UV[3], SLOT_BORDER_UV[4])
    -- Gold marks a selected grid slot. The Edit Info preview uses only the
    -- bronze frame, matching the grid without an extra selected rim.
    selectedBorder:SetSize(
        (button:GetWidth() + borderExtra) * SLOT_SELECTED_BORDER_WIDTH_SCALE,
        (button:GetHeight() + borderExtra) * SLOT_SELECTED_BORDER_HEIGHT_SCALE
    )
    selectedBorder:SetTexture(SLOT_ART_ATLAS)
    selectedBorder:SetTexCoord(unpack(SLOT_SELECTED_BORDER_UV))
    selectedBorder:SetAlpha(0)
    border:Show()
    selectedBorder:Hide()
    selectedBorderFrame:Hide()
    if icon then
        if isPreview then
            icon:ClearAllPoints()
            icon:SetSize(48, 48)
            -- Fit the icon inside the visible opening of the oversized preview rim.
            icon:SetPoint("CENTER", border, "CENTER",
                PREVIEW_ICON_OFFSET_X, PREVIEW_ICON_OFFSET_Y)
        elseif button:GetWidth() >= 42 then
            icon:ClearAllPoints()
            -- Let the icon fill the inner space while the bronze rim stays
            -- visible around its outside edge.
            icon:SetSize(36, 36)
            icon:SetPoint("CENTER", button, "CENTER", -1, 3)
        elseif button:GetName() and string.find(button:GetName(), "MacroPopupButton", 1, true) then
            icon:ClearAllPoints()
            icon:SetSize(34, 34)
            icon:SetPoint("CENTER", button, "CENTER", -1, 3)
        end
        icon:SetDrawLayer("ARTWORK", 1)
    end
    if icon then keep[icon] = true end
    if emblem then keep[emblem] = true end
    keep[border] = true
    keep[selectedBorder] = true
    button.macronatorForeverKeepRegions = keep
    updateSlotSelection(button)
end

local positionForeverSelectedMacroCluster

local function setMacroDetailShown(frame, shown)
    if not frame then return end
    if shown then frame:Show() else frame:Hide() end
end

local function updateMainMacroDetailVisibility()
    local shown = MacroFrame and MacroFrame.selectedMacro ~= nil
    setMacroDetailShown(MacroFrameTextBackground, shown)
    setMacroDetailShown(MacroFrameScrollFrame, shown)
    setMacroDetailShown(MacroFrameScrollFrameScrollBar, shown)
    setMacroDetailShown(MacroFrameCharLimitText, shown)
    setMacroDetailShown(MacroFrameSelectedMacroButton, shown)
    setMacroDetailShown(MacroFrameSelectedMacroName, shown)
    setMacroDetailShown(MacroEditButton, shown)
end
local function installSlotSelectionRefresh()
    if not MacroFrame or MacroFrame.macronatorForeverSlotSelectionHooked then return end
    if type(hooksecurefunc) == "function" then
        -- Observe Blizzard/Base refreshes after they finish; Forever does not replace Base handlers.
        if type(MacroFrame_Update) == "function" then
            hooksecurefunc("MacroFrame_Update", function()
                refreshMainSlotArtwork()
                if positionForeverSelectedMacroCluster then positionForeverSelectedMacroCluster() end
                updateMainMacroDetailVisibility()
            end)
        end
        if type(MacroPopupFrame_Update) == "function" then
            hooksecurefunc("MacroPopupFrame_Update", refreshPopupSlotArtwork)
        end

        MacroFrame.macronatorForeverSlotSelectionHooked = true
    end
end

local function skinEditBox(editBox)
    if not editBox or editBox.macronatorForeverField then return end
    if not editBox.macronatorACPStyleApplied then
        local baseLayout = _G.MacronatorLayout
        if baseLayout and type(baseLayout.ApplyPopupFieldStyle) == "function" then
            baseLayout.ApplyPopupFieldStyle()
        end
    end
    if editBox.macronatorACPStyleApplied then
        -- Base already built the exact shared ACP field (border, focus, magnifier,
        -- placeholder and search clear button). Keep it intact; repainting it here
        -- added a second clear button to Name and a second border on focus.
        editBox:SetFontObject(GameFontHighlightSmall)
        editBox:SetJustifyH("LEFT")
        editBox:SetJustifyV("MIDDLE")
        editBox:SetTextInsets(16, 20, 0, 0)
        editBox.macronatorForeverFieldArt = editBox.macronatorClearButton
        editBox.macronatorForeverField = true
        return
    end
    local name = editBox:GetName()
    local isSearch = name == "MacroPopupSearchBox"
    for _, part in ipairs({"Left", "Middle", "Right"}) do
        local piece = editBox[part] or (name and _G[name .. part])
        if piece then piece:SetTexture(nil); piece:Hide() end
    end
    -- Preserve the Base focus slices: its focus hooks already control them, and
    -- drawing another set here would make the selected edge look doubled.
    local focusPieces = editBox.macronatorACPFocusPieces
    local preserved = {}
    if focusPieces then
        for _, glow in ipairs(focusPieces) do preserved[glow] = true end
    end
    hideTextures(editBox, preserved)
    editBox:SetFontObject(GameFontHighlightSmall)
    editBox:SetJustifyH("LEFT")
    editBox:SetJustifyV("MIDDLE")
    -- Match ACP Forever exactly: same font, vertical alignment, and text corridor.
    editBox:SetTextInsets(16, 20, 0, 0)

    local border = {
        left = texture(editBox, "BACKGROUND", SEARCH_FIELD_TEXTURE, SEARCH_FIELD_UV.left),
        middle = texture(editBox, "BACKGROUND", SEARCH_FIELD_TEXTURE, SEARCH_FIELD_UV.middle),
        right = texture(editBox, "BACKGROUND", SEARCH_FIELD_TEXTURE, SEARCH_FIELD_UV.right),
    }
    border.left:SetSize(8, 20)
    border.left:SetPoint("LEFT", editBox, "LEFT", -5, 0)
    border.right:SetSize(8, 20)
    border.right:SetPoint("RIGHT", editBox, "RIGHT", 0, 0)
    border.middle:SetHeight(20)
    border.middle:SetPoint("LEFT", border.left, "RIGHT", 0, 0)
    border.middle:SetPoint("RIGHT", border.right, "LEFT", 0, 0)

    -- The Base layout owns and updates these same ACP focus slices. Reuse them
    -- instead of creating a second overlay for Forever.
    if not focusPieces then focusPieces = {} end
    local function paintFocusGlow(focused)
        for _, glow in ipairs(focusPieces) do
            if focused then glow:Show() else glow:Hide() end
        end
    end

    local hint = isSearch and editBox.macronatorSearchHint or editBox.macronatorNameHint
    if hint then
        hint:ClearAllPoints()
        hint:SetDrawLayer("OVERLAY")
        hint:SetPoint("TOPLEFT", editBox, "TOPLEFT", 16, 0)
        hint:SetPoint("BOTTOMRIGHT", editBox, "BOTTOMRIGHT", -20, 0)
        hint:SetJustifyH("LEFT")
        hint:SetJustifyV("MIDDLE")
        hint:SetFontObject(GameFontDisableSmall)
        hint:SetTextColor(0.35, 0.35, 0.35)
    end

    local fieldArt = { border = border }
    local clear = CreateFrame("Button", nil, editBox)
    clear:SetSize(17, 17)
    clear:SetPoint("RIGHT", editBox, "RIGHT", -3, 0)
    clear.icon = texture(clear, "ARTWORK", SEARCH_FIELD_TEXTURE, SEARCH_FIELD_UV.clear)
    clear.icon:SetSize(10, 10)
    clear.icon:SetPoint("TOPLEFT", clear, "TOPLEFT", 3, -3)
    clear.icon:SetAlpha(0.5)
    clear:SetScript("OnEnter", function(self) self.icon:SetAlpha(1) end)
    clear:SetScript("OnLeave", function(self) self.icon:SetAlpha(0.5) end)
    clear:SetScript("OnMouseDown", function(self) self.icon:SetPoint("TOPLEFT", self, "TOPLEFT", 4, -4) end)
    clear:SetScript("OnMouseUp", function(self) self.icon:SetPoint("TOPLEFT", self, "TOPLEFT", 3, -3) end)
    clear:SetScript("OnClick", function()
        PlaySound("igMainMenuOptionCheckBoxOn")
        editBox:SetText("")
        editBox:ClearFocus()
    end)
    fieldArt.clearButton = clear

    if isSearch then
        local magnifier = texture(editBox, "OVERLAY", SEARCH_FIELD_TEXTURE, SEARCH_FIELD_UV.magnifier)
        magnifier:SetSize(10, 10)
        magnifier:SetPoint("LEFT", editBox, "LEFT", 1, -1)
        fieldArt.magnifier = magnifier
        local function updateSearchDecoration()
            local empty = (editBox:GetText() or "") == ""
            local active = editBox.macronatorForeverFocused or not empty
            local tint = active and 1 or 0.6
            magnifier:SetVertexColor(tint, tint, tint)
            paintFocusGlow(editBox.macronatorForeverFocused)
            if empty then clear:Hide() else clear:Show() end
            if editBox.macronatorSearchHint then
                if empty then editBox.macronatorSearchHint:Show() else editBox.macronatorSearchHint:Hide() end
            end
        end
        editBox:HookScript("OnEditFocusGained", function(self)
            self.macronatorForeverFocused = true
            updateSearchDecoration()
        end)
        editBox:HookScript("OnEditFocusLost", function(self)
            self.macronatorForeverFocused = false
            updateSearchDecoration()
        end)
        editBox:HookScript("OnHide", function(self)
            self.macronatorForeverFocused = false
            updateSearchDecoration()
        end)
        editBox:HookScript("OnShow", function(self)
            self.macronatorForeverFocused = self:HasFocus() and true or false
            updateSearchDecoration()
        end)
        -- Add a hook so IconSearch.lua keeps owning its original filter script.
        editBox:HookScript("OnTextChanged", updateSearchDecoration)
        updateSearchDecoration()
    else
        local function updateNameDecoration()
            local empty = (editBox:GetText() or "") == ""
            paintFocusGlow(editBox.macronatorForeverFocused)
            if empty then clear:Hide() else clear:Show() end
        end
        editBox:HookScript("OnEditFocusGained", function(self)
            self.macronatorForeverFocused = true
            updateNameDecoration()
        end)
        editBox:HookScript("OnEditFocusLost", function(self)
            self.macronatorForeverFocused = false
            updateNameDecoration()
        end)
        editBox:HookScript("OnHide", function(self)
            self.macronatorForeverFocused = false
            updateNameDecoration()
        end)
        editBox:HookScript("OnShow", function(self)
            self.macronatorForeverFocused = self:HasFocus() and true or false
            updateNameDecoration()
        end)
        editBox:HookScript("OnTextChanged", updateNameDecoration)
        updateNameDecoration()
    end
    editBox.macronatorForeverFocused = editBox:HasFocus() and true or false
    paintFocusGlow(editBox.macronatorForeverFocused)
    fieldArt.focusPieces = focusPieces
    editBox.macronatorForeverFieldArt = fieldArt
    editBox.macronatorForeverField = true
end

local function clearEditBoxArtwork(editBox)
    if not editBox or editBox.macronatorForeverPlainEditor then return end
    local name = editBox:GetName()
    for _, part in ipairs({"Left", "Middle", "Right"}) do
        local piece = editBox[part] or (name and _G[name .. part])
        if piece then piece:SetTexture(nil); piece:Hide() end
    end
    hideTextures(editBox)
    editBox.macronatorForeverPlainEditor = true
end

local function skinCommandEditor(frame)
    if not frame or frame.macronatorForeverCommandField then return end
    if frame.SetBackdrop then frame:SetBackdrop(nil) end
    hideTextures(frame)

    -- Keep the readable dark fill and suppress the decorative border for now.
    local fill = texture(frame, "BACKGROUND")
    fill:SetTexture(0, 0, 0, 0.38)
    fill:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    frame.macronatorForeverCommandField = { fill = fill }
end

local function sizeCommandEditorToGrid()
    local background = MacroFrameTextBackground
    local firstBottomRow = _G["MacroButton" .. (GRID_BUTTONS - GRID_COLUMNS + 1)]
    if not (background and MacroButton1 and firstBottomRow and MacroButtonContainer) then return end

    -- Center the command editor under the full visible grid, with a 5px gap.
    -- Use local dimensions instead of screen-coordinate measurements so the
    -- editor remains centered at every UI scale. The container has 6px padding
    -- at each side and the Forever rim overhangs each button by one pixel.
    local rim = MacroButton1.macronatorForeverSlotBorder
    local rimOverhang = rim and math.max(0, (rim:GetWidth() - MacroButton1:GetWidth()) / 2) or 1
    local width = MacroButtonContainer:GetWidth() - 2 * GRID_CONTAINER_INSET_X + 2 * rimOverhang
    background:ClearAllPoints()
    background:SetSize(width, COMMAND_EDITOR_HEIGHT)
    background:SetPoint("TOPLEFT", firstBottomRow, "BOTTOMLEFT", -rimOverhang, -COMMAND_EDITOR_GAP)

    local scroll = MacroFrameScrollFrame
    if scroll then
        scroll:ClearAllPoints()
        scroll:SetPoint("TOPLEFT", background, "TOPLEFT",
            COMMAND_SCROLL_LEFT_INSET, -COMMAND_SCROLL_TOP_INSET)
        scroll:SetSize(math.max(1, width - COMMAND_SCROLL_LEFT_INSET - COMMAND_SCROLL_RIGHT_INSET), 84)
        if MacroFrameText then
            MacroFrameText:SetSize(math.max(1, scroll:GetWidth() - 14), 78)
        end
        if MacroFrameTextButton then
            MacroFrameTextButton:SetSize(math.max(1, scroll:GetWidth() - 2), 84)
        end
    end

    if MacroFrameEnterMacroText then MacroFrameEnterMacroText:Hide() end
    if MacroFrameCharLimitText then
        MacroFrameCharLimitText:ClearAllPoints()
        MacroFrameCharLimitText:SetWidth(100)
        MacroFrameCharLimitText:SetJustifyH("RIGHT")
        MacroFrameCharLimitText:SetPoint("TOPRIGHT", background, "BOTTOMRIGHT", 0, -2)
        MacroFrameCharLimitText:Show()
    end
end

positionForeverSelectedMacroCluster = function()
    local preview = MacroFrameSelectedMacroButton
    local editor = MacroFrameTextBackground
    if not (MacroFrame and preview and editor and MacroEditButton) then return end

    -- Place the selected macro beneath the editor at the grid's middle column.
    preview:SetSize(51, 51)
    preview:ClearAllPoints()
    preview:SetPoint("TOP", editor, "BOTTOM", 0, -SELECTED_PREVIEW_GAP)

    if MacroFrameSelectedMacroButtonIcon then
        MacroFrameSelectedMacroButtonIcon:ClearAllPoints()
        MacroFrameSelectedMacroButtonIcon:SetSize(48, 48)
        local border = preview.macronatorForeverSlotBorder
        MacroFrameSelectedMacroButtonIcon:SetPoint("CENTER", border or preview, "CENTER",
            PREVIEW_ICON_OFFSET_X, PREVIEW_ICON_OFFSET_Y)
    end
    if MacroFrameSelectedMacroName then
        MacroFrameSelectedMacroName:ClearAllPoints()
        MacroFrameSelectedMacroName:SetWidth(180)
        MacroFrameSelectedMacroName:SetPoint("TOP", preview, "BOTTOM", 0, -SELECTED_NAME_GAP)
        MacroFrameSelectedMacroName:SetJustifyH("CENTER")
    end

    -- The Edit Info button shares the footer row with Create and Delete.
    MacroEditButton:SetSize(84, 24)
    MacroEditButton:ClearAllPoints()
    MacroEditButton:SetPoint("BOTTOM", MacroFrame, "BOTTOM",
        GRID_VISUAL_CENTER_OFFSET_X, SELECTED_CLUSTER_BOTTOM_OFFSET)
    if MacroFrameEnterMacroText then MacroFrameEnterMacroText:Hide() end
end

local function raiseMacroTitle(region)
    if not region then return end
    -- Use a fixed-width centered text box anchored to the actual Forever top
    -- rail; the rail's center can differ visually from the stock title region.
    region:ClearAllPoints()
    region:SetWidth(180)
    region:SetJustifyH("CENTER")
    local rail = MacroFrame and MacroFrame.macronatorForeverFrameArt
        and MacroFrame.macronatorForeverFrameArt.top
    if rail then
        region:SetPoint("CENTER", rail, "CENTER", 0, rail:GetHeight() / 2 - 27)
    else
        region:SetPoint("CENTER", MacroFrame, "TOP", 0, -27)
    end
end

local function skinActionButton(button)
    if not button or button.macronatorForeverAction then return end
    for _, method in ipairs({"GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture"}) do
        local region = button[method] and button[method](button)
        if region then region:SetTexture(nil); region:Hide() end
    end
    local art = {
        left = texture(button, "BACKGROUND", BUTTONS),
        middle = texture(button, "BACKGROUND", BUTTONS),
        right = texture(button, "BACKGROUND", BUTTONS),
        glow = texture(button, "HIGHLIGHT", BUTTONS, {4/512,225/512,4/512,68/512}),
    }
    art.left:SetPoint("TOPLEFT", button, "TOPLEFT")
    art.left:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT")
    art.right:SetPoint("TOPRIGHT", button, "TOPRIGHT")
    art.right:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT")
    art.middle:SetPoint("TOPLEFT", art.left, "TOPRIGHT")
    art.middle:SetPoint("BOTTOMRIGHT", art.right, "BOTTOMLEFT")
    art.glow:SetAllPoints(button)
    art.glow:SetBlendMode("ADD")
    art.glow:Hide()
    button.macronatorForeverActionArt = art

    local states = {
        normal = {
            left = {76/512,133/512,220/512,284/512},
            middle = {274/512,306/512,220/512,284/512},
            right = {232/512,378/512,4/512,68/512},
        },
        pressed = {
            left = {208/512,265/512,220/512,284/512},
            middle = {354/512,386/512,220/512,284/512},
            right = {158/512,304/512,76/512,140/512},
        },
        disabled = {
            left = {142/512,199/512,220/512,284/512},
            middle = {314/512,346/512,220/512,284/512},
            right = {4/512,150/512,76/512,140/512},
        },
    }
    local function paint(self, forced)
        local enabled = self:IsEnabled()
        local disabled = not enabled or enabled == 0
        local pushed = forced == "PUSHED" or (not forced and self:GetButtonState() == "PUSHED")
        local state = disabled and states.disabled or pushed and states.pressed or states.normal
        local width, height = self:GetWidth(), self:GetHeight()
        local scale = height / 128
        local leftWidth, rightWidth = 114 * scale, 292 * scale
        if leftWidth + rightWidth > width then
            local shrink = width / (leftWidth + rightWidth)
            leftWidth, rightWidth = leftWidth * shrink, rightWidth * shrink
        end
        art.left:SetSize(leftWidth, height)
        art.right:SetSize(rightWidth, height)
        local leftUV = state.left
        local rightUV = state.right
        local leftFraction = leftWidth / (114 * scale)
        local rightFraction = rightWidth / (292 * scale)
        art.left:SetTexCoord(leftUV[1], leftUV[1] + (leftUV[2] - leftUV[1]) * leftFraction, leftUV[3], leftUV[4])
        art.middle:SetTexCoord(unpack(state.middle))
        art.right:SetTexCoord(rightUV[2] - (rightUV[2] - rightUV[1]) * rightFraction, rightUV[2], rightUV[3], rightUV[4])
        if not disabled and self:IsMouseOver() then art.glow:Show() else art.glow:Hide() end
    end
    button:HookScript("OnShow", paint)
    button:HookScript("OnEnable", paint)
    button:HookScript("OnDisable", paint)
    button:HookScript("OnMouseDown", function(self) paint(self, "PUSHED") end)
    button:HookScript("OnMouseUp", paint)
    button:HookScript("OnEnter", paint)
    button:HookScript("OnLeave", paint)
    button.macronatorForeverAction = paint
    paint(button)
end

local SCROLL_UV = {
    up = { normal = {0.03125,0.1640625,0.5625,0.60546875}, pushed = {0.234375,0.3671875,0.5625,0.60546875}, over = {0.4375,0.5703125,0.5625,0.60546875} },
    down = { normal = {0.25,0.3828125,0.4609375,0.50390625}, pushed = {0.453125,0.5859375,0.4609375,0.50390625}, over = {0.65625,0.7890625,0.4609375,0.50390625} },
}

local function skinArrow(button, direction)
    if not button or button.macronatorForeverArrow then return end
    local methodNames = {"GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture"}
    for _, method in ipairs(methodNames) do
        local region = button[method] and button[method](button)
        if region then region:SetTexture(nil); region:Hide() end
    end
    local textures = {}
    for key, method in pairs({normal="SetNormalTexture", pushed="SetPushedTexture", over="SetHighlightTexture", disabled="SetDisabledTexture"}) do
        local tex = button[method == "SetNormalTexture" and "GetNormalTexture" or method == "SetPushedTexture" and "GetPushedTexture" or method == "SetHighlightTexture" and "GetHighlightTexture" or "GetDisabledTexture"](button)
        if not tex then tex = button:CreateTexture(nil, key == "over" and "HIGHLIGHT" or "ARTWORK"); button[method](button, tex) end
        tex:SetTexture(CONTROLS)
        tex:SetAllPoints(button)
        tex:Show()
        if key == "over" then tex:SetBlendMode("ADD") end
        textures[key] = tex
    end
    local function update(self)
        local enabled = self:IsEnabled() and self:IsEnabled() ~= 0
        local pushed = self:GetButtonState() == "PUSHED"
        textures.normal:SetTexCoord(unpack(SCROLL_UV[direction].normal))
        textures.pushed:SetTexCoord(unpack(SCROLL_UV[direction].pushed))
        textures.disabled:SetTexCoord(unpack(SCROLL_UV[direction].normal))
        textures.over:SetTexCoord(unpack(SCROLL_UV[direction].over))
        textures.normal:SetAlpha(enabled and not pushed and 1 or 0)
        textures.pushed:SetAlpha(enabled and pushed and 1 or 0)
        textures.disabled:SetAlpha(enabled and 0 or 1)
    end
    button:HookScript("OnShow", update)
    button:HookScript("OnEnable", update)
    button:HookScript("OnDisable", update)
    button:HookScript("OnMouseDown", update)
    button:HookScript("OnMouseUp", update)
    button.macronatorForeverArrowUpdate = update
    button.macronatorForeverArrow = true
    update(button)
end

local function positionPopupScrollBar()
    local scroll = MacroPopupScrollFrame
    local bar = MacroPopupScrollFrameScrollBar
    if not (scroll and bar) then return end

    -- Reserve a lower stop zone so the thumb cap clears the down arrow. Apply
    -- after FrameXML layout updates as well as during the Forever skin pass.
    bar:ClearAllPoints()
    bar:SetWidth(13)
    bar:SetPoint("TOPLEFT", scroll, "TOPLEFT", scroll:GetWidth(), -20)
    bar:SetPoint("BOTTOMLEFT", scroll, "TOPLEFT", scroll:GetWidth(), -251)

    local up, down = MacroPopupScrollFrameScrollBarScrollUpButton, MacroPopupScrollFrameScrollBarScrollDownButton
    if up then
        up:ClearAllPoints()
        up:SetSize(SCROLL_ARROW_SIZE, SCROLL_ARROW_SIZE)
        up:SetPoint("TOPLEFT", scroll, "TOPLEFT", scroll:GetWidth(), 0)
        up:SetFrameLevel(bar:GetFrameLevel() + 5)
    end
    if down then
        down:ClearAllPoints()
        down:SetSize(SCROLL_ARROW_SIZE, SCROLL_ARROW_SIZE)
        down:SetPoint("BOTTOMLEFT", scroll, "BOTTOMLEFT", scroll:GetWidth(), 0)
        down:SetFrameLevel(bar:GetFrameLevel() + 5)
    end
end

local function sizeScrollArrows(scrollName)
    local up = _G[scrollName .. "ScrollBarScrollUpButton"]
    local down = _G[scrollName .. "ScrollBarScrollDownButton"]
    if up then up:SetSize(SCROLL_ARROW_SIZE, SCROLL_ARROW_SIZE) end
    if down then down:SetSize(SCROLL_ARROW_SIZE, SCROLL_ARROW_SIZE) end
end

local function matchCommandScrollThumbToPopup()
    local popupBar = MacroPopupScrollFrameScrollBar
    local commandBar = MacroFrameScrollFrameScrollBar
    if not (popupBar and commandBar) then return end
    local popupThumb = popupBar:GetThumbTexture()
    local commandThumb = commandBar:GetThumbTexture()
    if not (popupThumb and commandThumb) then return end
    local width, height = popupThumb:GetSize()
    if width and height and width > 0 and height > 0 then
        commandThumb:SetSize(width, height)
    end
end

local function skinScrollBar(scrollName)
    local scroll = _G[scrollName]
    local bar = _G[scrollName .. "ScrollBar"]
    if not (scroll and bar) or bar.macronatorForeverScroll then return end
    for _, suffix in ipairs({"Top", "Bottom", "Middle"}) do
        local piece = _G[scrollName .. suffix]
        if piece then piece:Hide() end
    end
    if bar.SetBackdrop then bar:SetBackdrop(nil) end
    local legacyBorder = _G[scrollName .. "ScrollBarBorder"]
    if legacyBorder then legacyBorder:Hide() end
    local legacyThumb = bar:GetThumbTexture()
    local keep = {}
    if legacyThumb then keep[legacyThumb] = true end
    hideTextures(bar, keep)

    local track = {}
    track.top = texture(bar, "BACKGROUND", CONTROLS, {0.53125,0.59375,0.640625,0.671875})
    track.bottom = texture(bar, "BACKGROUND", CONTROLS, {0.40625,0.46875,0.640625,0.671875})
    track.middle = texture(bar, "BACKGROUND", CONTROLS, {0.65625,0.71875,0.640625,0.6484375})
    track.top:SetSize(8,8); track.bottom:SetSize(8,8)
    track.top:SetPoint("TOP", bar, "TOP", 0, -10)
    track.bottom:SetPoint("BOTTOM", bar, "BOTTOM", 0, 10)
    track.middle:SetPoint("TOPLEFT", track.top, "BOTTOMLEFT")
    track.middle:SetPoint("BOTTOMRIGHT", track.bottom, "TOPRIGHT")

    local thumb = bar:GetThumbTexture()
    if thumb then
        thumb:SetTexture(nil); thumb:Hide()
        local capTop = texture(bar, "ARTWORK", CONTROLS, {0.03125,0.09375,0.640625,0.671875})
        local capBottom = texture(bar, "ARTWORK", CONTROLS, {0.640625,0.703125,0.5625,0.59375})
        local body = texture(bar, "ARTWORK", CONTROLS, {0.78125,0.84375,0.640625,0.6484375})
        capTop:SetSize(SCROLL_THUMB_CAP_SIZE, SCROLL_THUMB_CAP_SIZE)
        capBottom:SetSize(SCROLL_THUMB_CAP_SIZE, SCROLL_THUMB_CAP_SIZE)
        capTop:SetPoint("TOP", thumb, "TOP", 0, 0)
        capBottom:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 0)
        body:SetPoint("TOPLEFT", capTop, "BOTTOMLEFT")
        body:SetPoint("BOTTOMRIGHT", capBottom, "TOPRIGHT")
    end
    skinArrow(_G[scrollName .. "ScrollBarScrollUpButton"], "up")
    skinArrow(_G[scrollName .. "ScrollBarScrollDownButton"], "down")
    sizeScrollArrows(scrollName)
    if scrollName == "MacroPopupScrollFrame" then positionPopupScrollBar() end
    bar.macronatorForeverScroll = true
end

local function hidePopupNameArtwork()
    for _, name in ipairs({"MacroPopupNameLeft", "MacroPopupNameMiddle", "MacroPopupNameRight"}) do
        local part = _G[name]
        if part then part:SetTexture(nil); part:Hide() end
    end
end

local function skinMainWindow()
    if not MacroFrame then return end
    hideOldArtwork(MacroFrame, {"ui%-character%-general", "macroframe%-bot", "ui%-classtrainer%-horizontalbar"})
    if not MacroFrame.macronatorForeverLegacyCleared then
        hideTextures(MacroFrame)
        MacroFrame.macronatorForeverLegacyCleared = true
    end
    if MacroFramePortrait then MacroFramePortrait:Hide() end
    local oldPortrait = MacroFrame.macronatorForeverPortrait
    if oldPortrait then oldPortrait:Hide() end
    local titleText = CREATE_MACROS or "Macros"
    for _, region in ipairs({MacroFrame:GetRegions()}) do
        if region:GetObjectType() == "FontString" and (region:GetText() == titleText or region:GetText() == "Create Macros" or region:GetText() == "Macros" or region:GetText() == "Macronator") then
            region:SetText("Macronator")
            region:SetDrawLayer("OVERLAY", 7)
            raiseMacroTitle(region)
        end
    end
    paintFrame(MacroFrame, false)
    if MacroFrameCloseButton then skinCloseButton(MacroFrameCloseButton) end
    skinTab(MacroFrameTab1)
    skinTab(MacroFrameTab2)
    centerMacroTabs()
    -- The main panel fill is inset asymmetrically inside the outer rim. Align
    -- the grid viewport to that fill before measuring the editor beneath it.
    centerMacroGridInWindow()
    for i = 1, GRID_BUTTONS do
        local button = _G["MacroButton" .. i]
        if button then skinGridButton(button, _G["MacroButton" .. i .. "Icon"]) end
    end
    skinGridButton(MacroFrameSelectedMacroButton, MacroFrameSelectedMacroButtonIcon)
    if MacroFrameSelectedMacroBackground then MacroFrameSelectedMacroBackground:Hide() end
    skinActionButton(MacroNewButton)
    skinActionButton(MacroExitButton)
    skinActionButton(MacroEditButton)
    skinActionButton(MacroDeleteButton)
    -- Align Create exactly with the rendered left edge of the first column.
    local footerLeftMargin, footerRightMargin = getGridLeftInset(), getGridRightInset()
    if MacroNewButton then
        MacroNewButton:SetSize(84, 24)
        MacroNewButton:SetText("Create")
        MacroNewButton:ClearAllPoints()
        MacroNewButton:SetPoint("BOTTOMLEFT", MacroFrame, "BOTTOMLEFT", footerLeftMargin, 18)
    end
    if MacroDeleteButton then
        MacroDeleteButton:SetSize(84, 24)
        MacroDeleteButton:SetText("Delete")
        MacroDeleteButton:ClearAllPoints()
        MacroDeleteButton:SetPoint("BOTTOMRIGHT", MacroFrame, "BOTTOMRIGHT", -footerRightMargin, 18)
    end
    for _, button in ipairs({MacroNewButton, MacroEditButton, MacroDeleteButton}) do
        if button then
            button:SetFrameLevel(MacroFrame:GetFrameLevel() + 8)
            button:Show()
        end
    end
    clearEditBoxArtwork(MacroFrameText)
    sizeCommandEditorToGrid()
    positionForeverSelectedMacroCluster()
    skinScrollBar("MacroButtonScrollFrame")
    skinScrollBar("MacroFrameScrollFrame")
end

local function skinMacroPopup()
    if MacroPopupFrame then
        hidePopupNameArtwork()
        if not MacroPopupFrame.macronatorForeverLegacyCleared then
            hideTextures(MacroPopupFrame)
            MacroPopupFrame.macronatorForeverLegacyCleared = true
        end
        paintFrame(MacroPopupFrame, true)
        -- The outer popup keeps its footer and all bottom-anchored controls in
        -- place; moving its top edge down removes excess headroom without
        -- changing the controls' on-screen positions.
        MacroPopupFrame:SetHeight(POPUP_FOREVER_HEIGHT)
        MacroPopupFrame:ClearAllPoints()
        MacroPopupFrame:SetPoint("LEFT", MacroFrame, "RIGHT", 6, -POPUP_HEIGHT_REDUCTION / 2)
        MacroPopupFrame:SetClampedToScreen(true)
        for i = 1, POPUP_BUTTONS do
            local button = _G["MacroPopupButton" .. i]
            if button then skinGridButton(button, _G["MacroPopupButton" .. i .. "Icon"]) end
        end
        skinActionButton(MacroPopupOkayButton)
        skinActionButton(MacroPopupCancelButton)
        if MacroPopupScrollFrame and not MacroPopupScrollFrame.macronatorForeverScrollPositionHook then
            MacroPopupScrollFrame:HookScript("OnShow", positionPopupScrollBar)
            MacroPopupScrollFrame:HookScript("OnSizeChanged", positionPopupScrollBar)
            MacroPopupScrollFrame.macronatorForeverScrollPositionHook = true
        end
        positionPopupScrollBar()
        if MacroPopupEditBox then
            MacroPopupEditBox:SetSize(POPUP_NAME_WIDTH, POPUP_FIELD_HEIGHT)
            MacroPopupEditBox:ClearAllPoints()
            MacroPopupEditBox:SetPoint("TOPLEFT", MacroPopupFrame, "TOPLEFT", 26, -(41 - POPUP_HEIGHT_REDUCTION))
            MacroPopupEditBox:SetJustifyH("LEFT")
            MacroPopupEditBox:SetJustifyV("MIDDLE")
            MacroPopupEditBox:SetMaxLetters(16)
        end
        if MacroPopupSearchBox then
            MacroPopupSearchBox:SetSize(POPUP_SEARCH_WIDTH, POPUP_FIELD_HEIGHT)
            MacroPopupSearchBox:ClearAllPoints()
            MacroPopupSearchBox:SetPoint("LEFT", MacroPopupFrame, "BOTTOMLEFT", 28, 30)
            MacroPopupSearchBox:SetJustifyH("LEFT")
            MacroPopupSearchBox:SetJustifyV("MIDDLE")
            MacroPopupSearchBox:SetMaxLetters(16)
        end
        local baseLayout = _G.MacronatorLayout
        if baseLayout and type(baseLayout.ApplyPopupFieldStyle) == "function" then
            baseLayout.ApplyPopupFieldStyle()
        end
        skinEditBox(MacroPopupEditBox)
        skinEditBox(MacroPopupSearchBox)
        skinScrollBar("MacroPopupScrollFrame")
        matchCommandScrollThumbToPopup()
        if MacroPopupScrollFrame then
            MacroPopupScrollFrame:ClearAllPoints()
            MacroPopupScrollFrame:SetPoint("TOPLEFT", MacroPopupFrame, "TOPLEFT", 22, -(69 - POPUP_HEIGHT_REDUCTION))
            positionPopupScrollBar()
        end
        if MacroFrameScrollFrame and not MacroFrameScrollFrame.macronatorForeverArrowSizeHook then
            MacroFrameScrollFrame:HookScript("OnShow", function() sizeScrollArrows("MacroFrameScrollFrame") end)
            MacroFrameScrollFrame:HookScript("OnSizeChanged", function() sizeScrollArrows("MacroFrameScrollFrame") end)
            MacroFrameScrollFrame.macronatorForeverArrowSizeHook = true
        end
        sizeScrollArrows("MacroFrameScrollFrame")
    end
end

local function skinAll()
    skinMainWindow()
    skinMacroPopup()
    installSlotSelectionRefresh()
    refreshMainSlotArtwork()
    refreshPopupSlotArtwork()
    skinCommandEditor(MacroFrameTextBackground)
    updateMainMacroDetailVisibility()
end

local function applyForeverLayout()
    if not MacroFrame then return end
    -- Base supplies the shared, validated 3.3.5a structure once. Its dispatcher
    -- routes here when this companion is loaded; this direct entry avoids recursion.
    local baseLayout = _G.MacronatorLayout
    if not MacroFrame.macronatorForeverBaseLayoutReady and baseLayout and type(baseLayout.ApplyBase) == "function" then
        baseLayout.ApplyBase()
        MacroFrame.macronatorForeverBaseLayoutReady = true
    end
    -- Frame grouping is shared with the base layout, but its selection depends
    -- on the Forever-owned open/closed state rather than the base event handler.
    if baseLayout and type(baseLayout.PositionFrames) == "function" then
        baseLayout.PositionFrames(MacroPopupFrame and MacroPopupFrame:IsShown())
    end
    skinAll()
end

MacronatorForeverLayout = MacronatorForeverLayout or {}
MacronatorForeverLayout.Apply = applyForeverLayout
MacronatorForeverLayout.PositionSelectedMacroCluster = positionForeverSelectedMacroCluster

local function initialize()
    applyForeverLayout()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(_, event, addon)
    if event == "PLAYER_LOGIN" or addon == "Blizzard_MacroUI" then initialize() end
end)
