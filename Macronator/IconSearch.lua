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

    --local label = search:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    --label:SetPoint("BOTTOMLEFT", search, "BOTTOMLEFT", 0, -10)
    --label:SetText("|cffffffffSearch Icon:|r")

    -- 3. Função de Filtragem (Lógica extraída de IconChoice_RebuildFilteredIcons)
    local function RebuildFilter()
        local text = search:GetText():lower()
        wipe(filteredIcons)
        for i, path in ipairs(allIcons) do
            if text == "" or path:lower():find(text) then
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

    -- 4. Hook da função de atualização do Grid
    -- Substituímos a lógica padrão para ler da nossa tabela filteredIcons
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
                
                -- Define o ID real do ícone para que a Blizzard saiba qual foi selecionado
                button:SetID(realIndex) 
                button:Show()

                if MacroPopupFrame.selectedIcon == realIndex then
                    button:SetChecked(true)
                else
                    button:SetChecked(false)
                end
            else
                button:SetID(0)
                button:Hide()
            end
        end

        -- Atualiza a barra de rolagem com base no tamanho da lista filtrada
        FauxScrollFrame_Update(MacroPopupScrollFrame, math.ceil(numIcons / NUM_ICONS_PER_ROW), NUM_ICON_ROWS, MACRO_ICON_ROW_HEIGHT)
    end
end)