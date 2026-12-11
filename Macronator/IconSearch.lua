-- Lógica extraída do Macronator para pesquisa de ícones no MacroPopupFrame nativo
local allIcons = {}
local filteredIcons = {}

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, event, addon)
    if addon ~= "Blizzard_MacroUI" then return end

    -- 1. Inicializa o cache de ícones
    for i = 1, GetNumMacroIcons() do
        allIcons[i] = GetMacroIconInfo(i)
        filteredIcons[i] = i
    end

    -- 2. Cria a caixa de busca dentro do frame da Blizzard
    local search = CreateFrame("EditBox", "MacroPopupSearchBox", MacroPopupFrame, "InputBoxTemplate")
    search:SetSize(106, 22)
    search:SetPoint("BOTTOMLEFT", MacroPopupFrame, "BOTTOMLEFT", 18, 12)
    search:SetAutoFocus(false)
    -- Keep the search limit consistent even before the layout module reapplies it.
    search:SetMaxLetters(16)

    --local label = search:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    --label:SetPoint("BOTTOMLEFT", search, "BOTTOMLEFT", 0, -10)
    --label:SetText("|cffffffffSearch Icon:|r")

    -- 3. Função de Filtragem (Lógica extraída de IconChoice_RebuildFilteredIcons)
    local function RebuildFilter()
        local text = search:GetText():lower()
        FauxScrollFrame_SetOffset(MacroPopupScrollFrame, 0)
        MacroPopupScrollFrameScrollBar:SetValue(0)
        wipe(filteredIcons)
        for i, path in ipairs(allIcons) do
            if type(path) == "string" and (text == "" or path:lower():find(text, 1, true)) then
                table.insert(filteredIcons, i)
            end
        end
        MacroPopupFrame_Update() -- Atualiza o grid da Blizzard
    end

    search:SetScript("OnTextChanged", RebuildFilter)
    search:SetScript("OnEscapePressed", function(eb)
        eb:SetText("")
        eb:ClearFocus()
    end)

    -- This updater is an intentional owner: the stock 3.3.5a routine rewrites the name box on refresh and assumes unfiltered icon IDs.
    -- Filtering also needs a custom mapping from visible grid positions back to real icon IDs.
    MacroPopupFrame_Update = function()
        local numIcons = #filteredIcons
        local offset = FauxScrollFrame_GetOffset(MacroPopupScrollFrame)

        for i = 1, NUM_ICONS_PER_ROW * NUM_ICON_ROWS do
            local button = _G["MacroPopupButton"..i]
            local icon = _G["MacroPopupButton"..i.."Icon"]
            local index = offset * NUM_ICONS_PER_ROW + i

            if index <= numIcons then
                local realIndex = filteredIcons[index]
                icon:SetTexture(allIcons[realIndex])
                
                -- Keep the visible slot ID: Blizzard's click handler normally adds
                -- the scroll offset itself. The replacement click handler below maps
                -- that filtered position to the actual macro icon ID.
                button:SetID(i)
                button:Show()

                if MacroPopupFrame.selectedIcon == realIndex then
                    button:SetChecked(true)
                else
                    button:SetChecked(false)
                end
            else
                button:SetID(i)
                button:Hide()
            end

            if not button.macronatorSearchClickHooked then
                button:SetScript("OnClick", function(self)
                    local filteredIndex = FauxScrollFrame_GetOffset(MacroPopupScrollFrame) * NUM_ICONS_PER_ROW + self:GetID()
                    local realIcon = filteredIcons[filteredIndex]
                    if realIcon then MacroPopupButton_SelectTexture(realIcon) end
                end)
                button.macronatorSearchClickHooked = true
            end
        end

        -- Atualiza a barra de rolagem com base no tamanho da lista filtrada
        FauxScrollFrame_Update(MacroPopupScrollFrame, math.ceil(numIcons / NUM_ICONS_PER_ROW), NUM_ICON_ROWS, MACRO_ICON_ROW_HEIGHT)
    end
end)
