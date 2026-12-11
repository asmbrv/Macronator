-- Macronator

-- SecureActionButton macrotext in WoW 3.3.5a is limited to 1023 bytes.
local MAX_MACRO_TEXT_BYTES = 1023
local ACCOUNT_MACRO_LIMIT = 36
local NATIVE_CHARACTER_MACRO_LIMIT = 18
local CHARACTER_MACRO_LIMIT = 36
local VIRTUAL_CHARACTER_FIRST_SLOT = NATIVE_CHARACTER_MACRO_LIMIT + 1
local SECURE_MACRO_BUTTON_LIMIT = ACCOUNT_MACRO_LIMIT + CHARACTER_MACRO_LIMIT
local savedDataReady = false
local macroIconCount
local reportedDataWarnings = {}

local function warnSavedDataIssue(key)
    if reportedDataWarnings[key] then return end
    reportedDataWarnings[key] = true
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("Macronator: invalid saved macro data was skipped ("..key..").")
    end
end

local function isIntegerInRange(value, first, last)
    return type(value) == "number" and value >= first and value <= last
        and value == math.floor(value)
end

local function isValidMacroBody(body)
    return type(body) == "string" and string.len(body) <= MAX_MACRO_TEXT_BYTES
end

local function limitMacroName(name)
    local characterCount = 0
    for position = 1, string.len(name) do
        local byte = string.byte(name, position)
        if byte < 128 or byte >= 192 then
            characterCount = characterCount + 1
            if characterCount > 16 then
                return string.sub(name, 1, position - 1)
            end
        end
    end
    return name
end

local function getStoredBody(store, index, fallback, label)
    local body = store and store[index]
    if body == nil then return fallback end
    if isValidMacroBody(body) then return body end
    warnSavedDataIssue(label..":"..tostring(index))
    return fallback
end

local function getMacroIconCount()
    if not macroIconCount and type(GetNumMacroIcons) == "function" then
        local count = GetNumMacroIcons()
        if type(count) == "number" then macroIconCount = count end
    end
    return macroIconCount or 0
end

local function isValidVirtualMacroRecord(macro)
    if type(macro) ~= "table" or type(macro.name) ~= "string" or macro.name == "" then
        return false
    end
    if not isIntegerInRange(macro.icon, 1, getMacroIconCount()) then return false end
    return macro.body == nil or isValidMacroBody(macro.body)
end

local function ensureSavedTable(name)
    local value = _G[name]
    if value == nil then
        _G[name] = {}
        return true
    end
    if type(value) == "table" then return true end
    warnSavedDataIssue(name.." root")
    return false
end

local function setbody(index, body)
    if InCombatLockdown() then return end
    if not isIntegerInRange(index, 1, SECURE_MACRO_BUTTON_LIMIT) then
        warnSavedDataIssue("secure button id")
        return
    end
    if body == nil then body = "" end
    if not isValidMacroBody(body) then
        warnSavedDataIssue("secure macro body")
        return
    end
    local button = _G["ExtraMacros"..index] or CreateFrame("Button", "ExtraMacros"..index, nil, "SecureActionButtonTemplate")
    button:SetAttribute("type", "macro")
    button:SetAttribute("macrotext", body)
end

local function clearbody(index)
    if InCombatLockdown() then return end
    if not isIntegerInRange(index, 1, SECURE_MACRO_BUTTON_LIMIT) then return end
    local button = _G["ExtraMacros"..index]
    if button then
        button:SetAttribute("macrotext", "")
        button:SetAttribute("type", nil)
    end
end

local function getVirtualMacroCount()
    local count = 0
    for slot = VIRTUAL_CHARACTER_FIRST_SLOT, CHARACTER_MACRO_LIMIT do
        if isValidVirtualMacroRecord(MacronatorVirtualCharacterMacros[slot]) then
            count = count + 1
        elseif MacronatorVirtualCharacterMacros[slot] ~= nil then
            warnSavedDataIssue("virtual slot "..slot)
        end
    end
    return count
end

local function getVirtualMacroSlotForID(macroID)
    if not MacroFrame or MacroFrame.macroBase ~= ACCOUNT_MACRO_LIMIT then return nil end
    if not isIntegerInRange(macroID, ACCOUNT_MACRO_LIMIT + VIRTUAL_CHARACTER_FIRST_SLOT,
        ACCOUNT_MACRO_LIMIT + CHARACTER_MACRO_LIMIT) then return nil end
    local slot = macroID - ACCOUNT_MACRO_LIMIT
    if not isValidVirtualMacroRecord(MacronatorVirtualCharacterMacros[slot]) then return nil end
    return slot
end

local function findMacroIconIndex(texture)
    if type(texture) ~= "string" or texture == "" then return nil end
    local target = string.lower(texture)
    for iconIndex = 1, getMacroIconCount() do
        local macroTexture = GetMacroIconInfo(iconIndex)
        if type(macroTexture) == "string" and string.lower(macroTexture) == target then
            return iconIndex
        end
    end
end

local function setSelectedMacroDetails(name, iconIndex, texture)
    local macroID = MacroFrame and MacroFrame.selectedMacro
    if not macroID then return end
    if InCombatLockdown() then return end
    if not isIntegerInRange(iconIndex, 1, getMacroIconCount()) then iconIndex = nil end

    local virtualSlot = getVirtualMacroSlotForID(macroID)
    if virtualSlot then
        local macro = MacronatorVirtualCharacterMacros[virtualSlot]
        if name and name ~= "" then macro.name = name end
        if iconIndex then macro.icon = iconIndex end
    else
        EditMacro(macroID, name, iconIndex)
    end

    if iconIndex and MacroPopupFrame then
        MacroPopupFrame.selectedIcon = iconIndex
        MacroPopupFrame.selectedIconTexture = texture
    end
    MacroFrame_Update()
end

local function insertDraggedSpellIntoMacro(self)
    if not self or type(GetCursorInfo) ~= "function" then return end

    local cursorType, spellIndex, bookType = GetCursorInfo()
    if cursorType ~= "spell" then return end

    if type(spellIndex) ~= "number" or type(GetSpellName) ~= "function" then
        if ClearCursor then ClearCursor() end
        return
    end

    bookType = bookType or BOOKTYPE_SPELL
    local spellName, spellRank = GetSpellName(spellIndex, bookType)
    if type(spellName) ~= "string" or spellName == "" then
        if ClearCursor then ClearCursor() end
        return
    end

    local castCommand = "/cast "..spellName
    if type(spellRank) == "string" and spellRank ~= "" then
        castCommand = castCommand.."("..spellRank..")"
    end
    local command = "#showtooltip "..spellName.."\n"..castCommand
    local macroName = limitMacroName(spellName)

    local body = MacroFrameText:GetText() or ""
    local separator = "\n"
    if body == "" or string.sub(body, -1) == "\n" then separator = "" end
    -- Keep a clean command boundary if the existing body ends in a carriage return.
    if string.sub(body, -1) == "\r" then separator = "\n" end

    if string.len(body) + string.len(separator) + string.len(command) > MAX_MACRO_TEXT_BYTES then
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("Macronator: spell command would exceed the 1023-byte macro limit.")
        end
        if ClearCursor then ClearCursor() end
        return
    end

    local spellTexture
    local iconIndex
    if type(GetSpellTexture) == "function" then
        spellTexture = GetSpellTexture(spellIndex, bookType)
        iconIndex = findMacroIconIndex(spellTexture)
    end
    setSelectedMacroDetails(macroName, iconIndex, spellTexture)

    MacroFrameText:SetFocus()
    MacroFrameText:SetText(body..separator..command)
    MacroFrameText:SetCursorPosition(MacroFrameText:GetNumLetters())
    if ClearCursor then ClearCursor() end
end

local function hookSpellDropTarget(frame)
    if not frame or frame.macronatorSpellDropHooked then return end
    frame:HookScript("OnReceiveDrag", insertDraggedSpellIntoMacro)
    frame.macronatorSpellDropHooked = true
end

local function getFirstFreeVirtualSlot()
    for slot = VIRTUAL_CHARACTER_FIRST_SLOT, CHARACTER_MACRO_LIMIT do
        if MacronatorVirtualCharacterMacros[slot] == nil then return slot end
    end
end

local function setCharacterMacros()
    MacroFrame.macroBase = ACCOUNT_MACRO_LIMIT
    MacroFrame.macroMax = CHARACTER_MACRO_LIMIT

    local _, nativeCount = GetNumMacros()
    if nativeCount > 0 then
        MacroFrame_SelectMacro(MacroFrame.macroBase + 1)
    else
        local firstVirtualSlot
        for slot = VIRTUAL_CHARACTER_FIRST_SLOT, CHARACTER_MACRO_LIMIT do
            if isValidVirtualMacroRecord(MacronatorVirtualCharacterMacros[slot]) then
                firstVirtualSlot = slot
                break
            end
        end
        if firstVirtualSlot then
            MacroFrame_SelectMacro(MacroFrame.macroBase + firstVirtualSlot)
        else
            MacroFrame_SelectMacro(nil)
        end
    end
end

local function new()
    if InCombatLockdown() then return end

    local index
    local virtualSlot

    if MacroPopupFrame.mode == "new" then
        local name = MacroPopupEditBox:GetText()
        local icon = MacroPopupFrame.selectedIcon
        local accountCount, characterCount = GetNumMacros()

        if MacroFrame.macroBase == 0 then
            index = CreateMacro(name, icon, nil, false)
            if not index then return end

            for i = accountCount - 1, index, -1 do
                StoredMacros[i + 1] = StoredMacros[i]
            end
            StoredMacros[index] = nil
        elseif characterCount < NATIVE_CHARACTER_MACRO_LIMIT then
            index = CreateMacro(name, icon, nil, true)
            if not index then return end

            for i = characterCount + ACCOUNT_MACRO_LIMIT - 1, index, -1 do
                StoredMacrosPerCharacter[i + 1] = StoredMacrosPerCharacter[i]
            end
            StoredMacrosPerCharacter[index] = nil
        else
            virtualSlot = getFirstFreeVirtualSlot()
            if not virtualSlot then return end

            MacronatorVirtualCharacterMacros[virtualSlot] = {
                name = name,
                icon = icon,
                body = "",
            }
            index = ACCOUNT_MACRO_LIMIT + virtualSlot
            setbody(index, "")
        end

    elseif MacroPopupFrame.mode == "edit" then
        local name = MacroPopupEditBox:GetText()
        virtualSlot = getVirtualMacroSlotForID(MacroFrame.selectedMacro)
        if virtualSlot then
            local macro = MacronatorVirtualCharacterMacros[virtualSlot]
            if name == "" then name = macro.name or "" end
            macro.name = name
            macro.icon = MacroPopupFrame.selectedIcon or macro.icon
            index = MacroFrame.selectedMacro
        else
            if name == "" then
                local currentName = GetMacroInfo(MacroFrame.selectedMacro)
                local snapshot = MacroPopupFrame.macronatorPopupSnapshot
                name = currentName or (snapshot and snapshot.name) or ""
            end
            index = EditMacro(MacroFrame.selectedMacro, name, MacroPopupFrame.selectedIcon)
        end
    end

    if not index then return end
    MacroPopupFrame:Hide()
    MacroFrame_SelectMacro(index)
    MacroFrame_Update()
end

local function save()
    if InCombatLockdown() or not (MacroFrame.textChanged and MacroFrame.selectedMacro) then return end

    local body = MacroFrameText:GetText()
    if body:len() > MAX_MACRO_TEXT_BYTES then
        DEFAULT_CHAT_FRAME:AddMessage("Macronator: macro text cannot exceed "..MAX_MACRO_TEXT_BYTES.." bytes in WoW 3.3.5a.")
        return
    end

    local virtualSlot = getVirtualMacroSlotForID(MacroFrame.selectedMacro)
    if virtualSlot then
        MacronatorVirtualCharacterMacros[virtualSlot].body = body
        setbody(MacroFrame.selectedMacro, body)
        MacroFrame.textChanged = nil
        return
    end

    if body:len() < 256 then
        if MacroFrame.macroBase == 0 then
            StoredMacros[MacroFrame.selectedMacro] = nil
        else
            StoredMacrosPerCharacter[MacroFrame.selectedMacro] = nil
        end

        EditMacro(MacroFrame.selectedMacro, nil, nil, body)
        clearbody(MacroFrame.selectedMacro)
    else
        if MacroFrame.macroBase == 0 then
            StoredMacros[MacroFrame.selectedMacro] = body
        else
            StoredMacrosPerCharacter[MacroFrame.selectedMacro] = body
        end

        EditMacro(MacroFrame.selectedMacro, nil, nil, "/click ExtraMacros"..MacroFrame.selectedMacro)
        setbody(MacroFrame.selectedMacro, body)
    end

    MacroFrame.textChanged = nil
end

local function deleteVirtualCharacterMacro(selectedMacro, slot)
    local dense = true
    local foundEmpty = false
    for current = VIRTUAL_CHARACTER_FIRST_SLOT, CHARACTER_MACRO_LIMIT do
        local macro = MacronatorVirtualCharacterMacros[current]
        if macro == nil then
            foundEmpty = true
        elseif not isValidVirtualMacroRecord(macro) or foundEmpty then
            dense = false
        end
    end

    if dense then
        local oldLastSlot = VIRTUAL_CHARACTER_FIRST_SLOT + getVirtualMacroCount() - 1
        for current = slot, oldLastSlot - 1 do
            MacronatorVirtualCharacterMacros[current] = MacronatorVirtualCharacterMacros[current + 1]
            local moved = MacronatorVirtualCharacterMacros[current]
            if isValidVirtualMacroRecord(moved) then
                setbody(ACCOUNT_MACRO_LIMIT + current, moved.body)
            end
        end
        MacronatorVirtualCharacterMacros[oldLastSlot] = nil
        clearbody(ACCOUNT_MACRO_LIMIT + oldLastSlot)
    else
        -- Keep malformed/sparse records in their original slots during recovery.
        MacronatorVirtualCharacterMacros[slot] = nil
        clearbody(ACCOUNT_MACRO_LIMIT + slot)
    end

    local nextSlot
    for current = slot, CHARACTER_MACRO_LIMIT do
        if isValidVirtualMacroRecord(MacronatorVirtualCharacterMacros[current]) then
            nextSlot = current
            break
        end
    end
    if not nextSlot then
        for current = slot - 1, VIRTUAL_CHARACTER_FIRST_SLOT, -1 do
            if isValidVirtualMacroRecord(MacronatorVirtualCharacterMacros[current]) then
                nextSlot = current
                break
            end
        end
    end
    if nextSlot then
        MacroFrame.selectedMacro = ACCOUNT_MACRO_LIMIT + nextSlot
    elseif select(2, GetNumMacros()) > 0 then
        MacroFrame.selectedMacro = ACCOUNT_MACRO_LIMIT + select(2, GetNumMacros())
    else
        MacroFrame.selectedMacro = nil
    end

    MacroFrame_Update()
    MacroFrameText:ClearFocus()
end

local function delete()
    if InCombatLockdown() then return end

    local selectedMacro = MacroFrame.selectedMacro
    if type(selectedMacro) ~= "number" then return end
    local virtualSlot = getVirtualMacroSlotForID(selectedMacro)
    if virtualSlot then
        deleteVirtualCharacterMacro(selectedMacro, virtualSlot)
        return
    end

    local global, perchar = GetNumMacros()
    if MacroFrame.macroBase == 0 then
        if selectedMacro < 1 or selectedMacro > global then return end
    elseif selectedMacro <= ACCOUNT_MACRO_LIMIT or selectedMacro > ACCOUNT_MACRO_LIMIT + perchar then
        return
    end
    DeleteMacro(selectedMacro)

    if MacroFrame.macroBase == 0 then
        for i = selectedMacro, global - 1 do
            StoredMacros[i] = StoredMacros[i + 1]
            local body = getStoredBody(StoredMacros, i, nil, "account body")
            if body then
                EditMacro(i, nil, nil, "/click ExtraMacros"..i)
                setbody(i, body)
            else
                clearbody(i)
            end
        end
        StoredMacros[global] = nil
        clearbody(global)
    else
        local lastCharacterMacroID = ACCOUNT_MACRO_LIMIT + perchar
        for i = selectedMacro, lastCharacterMacroID - 1 do
            StoredMacrosPerCharacter[i] = StoredMacrosPerCharacter[i + 1]
            local body = getStoredBody(StoredMacrosPerCharacter, i, nil, "character body")
            if body then
                EditMacro(i, nil, nil, "/click ExtraMacros"..i)
                setbody(i, body)
            else
                clearbody(i)
            end
        end
        StoredMacrosPerCharacter[lastCharacterMacroID] = nil
        clearbody(lastCharacterMacroID)
    end

    local numMacros = select(PanelTemplates_GetSelectedTab(MacroFrame), GetNumMacros())
    if selectedMacro > numMacros + MacroFrame.macroBase then
        selectedMacro = selectedMacro - 1
    end
    if selectedMacro <= MacroFrame.macroBase then
        MacroFrame.selectedMacro = nil
    else
        MacroFrame.selectedMacro = selectedMacro
    end

    MacroFrame_Update()
    MacroFrameText:ClearFocus()
end

local function update()
    local accountCount, characterCount = GetNumMacros()
    local hasSelectedMacro = false

    for i = 1, ACCOUNT_MACRO_LIMIT do
        local macroButton = _G["MacroButton"..i]
        local macroIcon = _G["MacroButton"..i.."Icon"]
        local macroName = _G["MacroButton"..i.."Name"]
        local name, texture, body
        local virtualSlot

        if i <= MacroFrame.macroMax then
            if MacroFrame.macroBase == 0 then
                if i <= accountCount then
                    name, texture, body = GetMacroInfo(i)
                    body = getStoredBody(StoredMacros, i, body, "account body")
                end
            elseif i <= NATIVE_CHARACTER_MACRO_LIMIT then
                if i <= characterCount then
                    local macroID = MacroFrame.macroBase + i
                    name, texture, body = GetMacroInfo(macroID)
                    body = getStoredBody(StoredMacrosPerCharacter, macroID, body,
                        "character body")
                end
            else
                virtualSlot = i
                local macro = MacronatorVirtualCharacterMacros[virtualSlot]
                if isValidVirtualMacroRecord(macro) then
                    name = macro.name
                    texture = GetMacroIconInfo(macro.icon)
                    body = macro.body or ""
                elseif macro ~= nil then
                    warnSavedDataIssue("virtual slot "..virtualSlot)
                end
            end

            if name then
                macroIcon:SetTexture(texture)
                macroName:SetText(name)
                macroButton:Enable()

                if MacroFrame.selectedMacro == MacroFrame.macroBase + i then
                    hasSelectedMacro = true
                    macroButton:SetChecked(1)
                    MacroFrameSelectedMacroName:SetText(name)
                    MacroFrameText:SetText(body or "")
                    MacroFrameSelectedMacroButton:SetID(i)
                    MacroFrameSelectedMacroButtonIcon:SetTexture(texture)
                    MacroPopupFrame.selectedIconTexture = texture
                else
                    macroButton:SetChecked(0)
                end
            else
                macroButton:SetChecked(0)
                macroIcon:SetTexture("")
                macroName:SetText("")
                macroButton:Disable()
            end
            macroButton:Show()
        else
            macroButton:Hide()
        end
    end

    if MacroFrame.selectedMacro and hasSelectedMacro then
        MacroFrame_ShowDetails()
        MacroDeleteButton:Enable()
    else
        MacroFrame.selectedMacro = nil
        MacroFrame_HideDetails()
        MacroDeleteButton:Disable()
    end

    local canCreate
    if MacroFrame.macroBase == 0 then
        canCreate = accountCount < ACCOUNT_MACRO_LIMIT
    else
        canCreate = characterCount < NATIVE_CHARACTER_MACRO_LIMIT
            or getFirstFreeVirtualSlot() ~= nil
    end
    if canCreate then
        MacroNewButton:Enable()
    else
        MacroNewButton:Disable()
    end

    if MacroPopupFrame:IsShown() then
        MacroEditButton:Disable()
        MacroDeleteButton:Disable()
    else
        MacroEditButton:Enable()
        MacroDeleteButton:Enable()
    end
    if not MacroFrame.selectedMacro then MacroDeleteButton:Disable() end

    -- Reapply Base-only selected-macro anchors after this function refreshes the icon.
    local layout = _G.MacronatorLayout
    if layout and type(layout.PositionBaseSelectedMacroCluster) == "function" then
        layout.PositionBaseSelectedMacroCluster()
    end
end

local function refreshVirtualMacroPopup(self)
    if not self or self.mode ~= "edit" then return end
    local slot = getVirtualMacroSlotForID(MacroFrame.selectedMacro)
    if not slot then return end

    local macro = MacronatorVirtualCharacterMacros[slot]
    MacroPopupEditBox:SetText(macro.name or "")
    if MacroPopupFrame_Update then MacroPopupFrame_Update() end
    MacroPopupOkayButton_Update()
end

local function initializeVirtualMacroPopup()
    if MacroPopupFrame.mode ~= "edit" then return end
    local slot = getVirtualMacroSlotForID(MacroFrame.selectedMacro)
    if not slot then return end
    local macro = MacronatorVirtualCharacterMacros[slot]
    MacroPopupFrame.selectedIcon = macro.icon
    MacroPopupFrame.selectedIconTexture = GetMacroIconInfo(macro.icon)
    refreshVirtualMacroPopup(MacroPopupFrame)
end

local function restoreStoredBodies(store, first, last, label)
    for index = first, last do
        local body = store[index]
        if body ~= nil then
            if isValidMacroBody(body) then
                setbody(index, body)
            else
                warnSavedDataIssue(label.." body "..index)
            end
        end
    end
    for index in pairs(store) do
        if not isIntegerInRange(index, first, last) then
            warnSavedDataIssue(label.." index")
        end
    end
end

local holder = CreateFrame("Frame")
holder:RegisterEvent("ADDON_LOADED")

holder:SetScript("OnEvent", function(self, event, addon)
    if addon == "Macronator" then
        if not (ensureSavedTable("StoredMacros")
            and ensureSavedTable("StoredMacrosPerCharacter")
            and ensureSavedTable("MacronatorVirtualCharacterMacros")) then
            return
        end

        savedDataReady = true
        restoreStoredBodies(StoredMacros, 1, ACCOUNT_MACRO_LIMIT, "account")
        restoreStoredBodies(StoredMacrosPerCharacter,
            ACCOUNT_MACRO_LIMIT + 1, ACCOUNT_MACRO_LIMIT + NATIVE_CHARACTER_MACRO_LIMIT,
            "character")
        for slot, macro in pairs(MacronatorVirtualCharacterMacros) do
            if isIntegerInRange(slot, VIRTUAL_CHARACTER_FIRST_SLOT, CHARACTER_MACRO_LIMIT) then
                if isValidVirtualMacroRecord(macro) then
                    setbody(ACCOUNT_MACRO_LIMIT + slot, macro.body)
                else
                    warnSavedDataIssue("virtual slot "..slot)
                end
            else
                warnSavedDataIssue("virtual slot index")
            end
        end

    elseif addon == "Blizzard_MacroUI" then
        if not savedDataReady then return end
        hookSpellDropTarget(MacroFrameText)
        hookSpellDropTarget(MacroFrameTextButton)
        MacroFrameText:SetMaxLetters(MAX_MACRO_TEXT_BYTES)
        -- macrotext and the SavedVariables guard are byte-limited, so enforce
        -- the same unit while the user types (including multibyte UTF-8 text).
        if MacroFrameText.SetMaxBytes then
            MacroFrameText:SetMaxBytes(MAX_MACRO_TEXT_BYTES)
        end
        MACROFRAME_CHAR_LIMIT = MACROFRAME_CHAR_LIMIT:gsub("%d+", tostring(MAX_MACRO_TEXT_BYTES))

        -- These callbacks intentionally replace Blizzard macro handlers: virtual Character slots
        -- and validated sidecar bodies need one consistent owner.
        MacroFrame_SetCharacterMacros = setCharacterMacros
        MacroFrame_SaveMacro = save
        MacroFrame_DeleteMacro = delete
        MacroFrame_Update = update
        MacroPopupOkayButton_OnClick = new

        if MacroPopupFrame and not MacroPopupFrame.macronatorVirtualPopupHooked then
            MacroPopupFrame:HookScript("OnShow", initializeVirtualMacroPopup)
            MacroPopupFrame.macronatorVirtualPopupHooked = true
        end
    end
end)
