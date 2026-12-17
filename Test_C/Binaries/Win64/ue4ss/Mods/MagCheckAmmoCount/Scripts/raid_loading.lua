return function(enabled, isClass, getFillOrder, overlay, log)
    local classPath = "/Game/Blueprints/InventorySystem/Widgets/WeaponUI/W_ShowMagLoading.W_ShowMagLoading_C"
    local widgets = {}
    local function valid(obj)
        return obj and obj:IsValid()
    end

    local function clear(record)
        if record.stock then
            local ok, err = pcall(function()
                if valid(record.stock) then record.stock:SetRenderOpacity(record.opacity) end
            end)
            if not ok then log("Raid loading HUD restore: " .. tostring(err)) end
        end
        for _, name in ipairs({"fill", "empty"}) do
            pcall(function()
                if valid(record[name]) then record[name]:RemoveFromParent() end
            end)
            record[name], record[name.."MID"] = nil, nil
        end
        record.stock, record.opacity, record.lastFill = nil, nil, nil
    end

    local function updateWidget(record)
        local source = record.widget.ProgressFill
        if not isClass(source, "Image") or not valid(source:GetParent()) then
            clear(record)
            return
        end
        if record.stock and (not valid(record.stock) or record.stock:GetAddress() ~= source:GetAddress()) then
            clear(record)
        end
        local native = source:GetDynamicMaterial()
        if not valid(native) then return end
        local fill = native:K2_GetScalarParameterValue(record.percent)
        if type(fill) ~= "number" or fill ~= fill or fill < 0 or fill > 1 then return end

        if not record.stock then
            record.source = source
            record.fillOrder = getFillOrder(record.widget)
            overlay(record, "fill", 1, 1)
            overlay(record, "empty", 0, 1-fill)
            record.opacity = source:GetRenderOpacity()
            record.stock = source
            source:SetRenderOpacity(0)
            record.lastFill = fill
            log("Immersive Mag raid loading HUD active")
        elseif fill ~= record.lastFill then
            record.emptyMID:SetScalarParameterValue(record.percent, 1-fill)
            record.lastFill = fill
        end
    end

    local function remember(widget)
        if valid(widget) and not widget:GetFullName():find("Default__",1,true) then
            local address = widget:GetAddress()
            widgets[address] = widgets[address] or {widget=widget}
        end
    end

    if not LoopInGameThreadAfterFrames then return end
    NotifyOnNewObject(classPath, remember)
    local initialized
    LoopInGameThreadAfterFrames(2,function()
        local immersive = enabled()
        if immersive and not initialized then
            initialized = true
            for _, widget in ipairs(FindAllOf("W_ShowMagLoading_C") or {}) do remember(widget) end
        end
        for address, record in pairs(widgets) do
            if not valid(record.widget) then
                clear(record)
                widgets[address] = nil
            elseif not immersive then
                if record.stock then clear(record) end
                record.failed = nil
            elseif not record.failed then
                record.percent = record.percent or FName("Percent")
                local ok, err = pcall(updateWidget, record)
                if not ok then
                    clear(record)
                    record.failed = true
                    log("Immersive Mag raid loading HUD unavailable: " .. tostring(err))
                end
            end
        end
    end)
end
