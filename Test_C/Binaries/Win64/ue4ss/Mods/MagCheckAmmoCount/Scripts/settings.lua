return function(directory, helpers, log)
    local path = directory .. "../settings.ini"
    local enabled = true
    local input = io.open(path, "r")
    if input then
        local saved = input:read("*a"):match("immersive_mag%s*=%s*(%a+)")
        if saved == "off" then enabled = false end
        input:close()
    end
    if not LoopInGameThreadAfterFrames then return function() return enabled end end

    local panels = {}
    local classPath = "/Game/Blueprints/UICore/Widgets/Settings/WB_GameplaySettings.WB_GameplaySettings_C"
    local function valid(obj)
        return obj and obj:IsValid()
    end

    local function remember(panel)
        if valid(panel) and not panel:GetFullName():find("Default__",1,true) then
            local address = panel:GetAddress()
            panels[address] = panels[address] or {panel=panel}
        end
    end

    local function copySlot(slot, source)
        slot:SetPadding(source.Padding)
        slot:SetSize(source.Size)
        slot:SetHorizontalAlignment(source.HorizontalAlignment)
        slot:SetVerticalAlignment(source.VerticalAlignment)
    end

    local function placeAfter(parent, anchor, row)
        local anchorIndex = parent:GetChildIndex(anchor)
        local rowIndex = parent:GetChildIndex(row)
        if rowIndex == anchorIndex + 1 then return end
        if rowIndex >= 0 then parent:RemoveChild(row) end
        anchorIndex = parent:GetChildIndex(anchor)
        local following = {}
        for index = anchorIndex + 1, parent:GetChildrenCount() - 1 do
            local child = parent:GetChildAt(index)
            following[#following + 1] = {widget=child, slot=child.Slot}
        end
        for _, entry in ipairs(following) do parent:RemoveChild(entry.widget) end
        copySlot(parent:AddChild(row), anchor.Slot)
        for _, entry in ipairs(following) do copySlot(parent:AddChild(entry.widget),entry.slot) end
    end

    local function makeRow(panel)
        local template = panel.ToggleStaminaAndHealth
        if not valid(template) then return end
        local parent = template:GetParent()
        local owner = panel:GetOwningPlayer()
        if not valid(owner) then owner = helpers.GetPlayerController() end
        if not valid(parent) or not valid(owner) then return end
        local style = template.W_IRR_Setting_Switcher.SwitchersSetup
        if #style < 1 then return end
        local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
        if not valid(library) then return end
        local row = library:Create(panel,template:GetClass(),owner)
        assert(valid(row),"settings row unavailable")
        row.BarType = template.BarType
        row.LabelContainerWidth = template.LabelContainerWidth
        row.DescriptionText = FText("")
        row.Title = FText("Immersive Mag")
        row.LabelText:SetText(row.Title)
        row.TypeSwitcher:SetActiveWidgetIndex(template.TypeSwitcher:GetActiveWidgetIndex())
        local switcher = row.W_IRR_Setting_Switcher
        switcher.DefaultIndex = enabled and 0 or 1
        local buttons = {}
        for i, label in ipairs({"On","Off"}) do
            buttons[i] = {ButtonType=style[1].ButtonType, ButtonClass=style[1].ButtonClass,
                ID=FName(label:lower()), Text=FText(label), bEnabled=true}
        end
        switcher.SwitchersSetup = buttons
        placeAfter(parent,template,row)
        switcher:SetupSwitchers()
        switcher:SetSwitcherIndex(enabled and 0 or 1)
        return row, switcher
    end

    NotifyOnNewObject(classPath,remember)
    local initialized, lastError
    LoopInGameThreadAfterFrames(6,function()
        local ok, err = pcall(function()
            if not initialized then
                initialized = true
                for _, panel in ipairs(FindAllOf("WB_GameplaySettings_C") or {}) do remember(panel) end
            end
            local changed
            for address, record in pairs(panels) do
                if not valid(record.panel) then
                    panels[address] = nil
                else
                    if not record.row and not record.failed then
                        local made, row, switcher = pcall(makeRow, record.panel)
                        if made then
                            record.row, record.switcher = row, switcher
                            record.selected = enabled
                        else
                            -- Retrying would create another widget every few frames.
                            record.failed = true
                            log("Immersive Mag settings row: " .. tostring(row))
                        end
                    end
                    if valid(record.row) and valid(record.switcher) then
                        -- GrenadeWheel may insert its section after our row was created.
                        local anchor = record.panel.ToggleStaminaAndHealth
                        local parent = valid(anchor) and anchor:GetParent()
                        if valid(parent) and parent:GetChildIndex(record.row) >= 0 then
                            placeAfter(parent,anchor,record.row)
                        end
                        local selected = record.switcher:GetActiveSwitcherIndex()
                        if (selected == 0 or selected == 1) and (selected == 0) ~= record.selected then
                            changed = selected == 0
                            record.selected = changed
                        end
                    end
                end
            end
            if changed ~= nil and changed ~= enabled then
                enabled = changed
                for _, record in pairs(panels) do
                    if valid(record.switcher) and record.selected ~= enabled then
                        record.switcher:SetSwitcherIndex(enabled and 0 or 1)
                        record.selected = enabled
                    end
                end
                local output, writeError = io.open(path,"w")
                if output then
                    output:write("immersive_mag=",enabled and "on" or "off","\n")
                    output:close()
                else
                    log("Could not save Immersive Mag: " .. tostring(writeError))
                end
                log("Immersive Mag " .. (enabled and "on" or "off"))
            end
        end)
        if not ok and err ~= lastError then log("Immersive Mag settings: " .. tostring(err)); lastError = err end
    end)
    return function() return enabled end
end
