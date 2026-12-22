return function(enabled, isClass, getFillOrder, overlay, makeCountLabel, log)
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
        for _, name in ipairs({"label", "background", "fill", "empty"}) do
            pcall(function()
                if valid(record[name]) then record[name]:RemoveFromParent() end
            end)
            record[name], record[name.."MID"] = nil, nil
        end
        record.stock, record.opacity, record.lastFill = nil, nil, nil
        record.capacity, record.capacityKind, record.capacityVotes, record.lastDiagnosticRounds = nil, nil, nil, nil
        record.labelText, record.reportedCount, record.reportedInvalid = nil, nil, nil
    end

    local function showCount(record, parent, rounds, capacity)
        if not record.label then
            local hint = record.widget.StopHintText
            if not valid(hint) then return end
            makeCountLabel(record,parent,hint.Font)
        end
        local text = capacity and ("%d/%d"):format(rounds,capacity) or ("%d/–"):format(rounds)
        if record.labelText ~= text then
            record.label:SetText(FText(text))
            record.labelText = text
        end
    end

    local function capacityFromDefinition(item)
        if not item then return end
        local ok, capacity = pcall(function()
            local definition = item.ItemDefinition
            if valid(definition) then return definition:GetMagCapacity() end
        end)
        if ok and type(capacity) == "number" and capacity > 0 and capacity % 1 == 0 then
            return capacity
        end
    end

    local function readExactCapacity(widget)
        local ok, identifier = pcall(function() return widget:GetShownOperation().MagIdentifier end)
        if ok then
            local capacity = capacityFromDefinition(identifier)
            if capacity then return capacity end
        end
        local tracked, item = pcall(function() return widget:GetTrackedItem() end)
        if tracked then return capacityFromDefinition(item) end
    end

    local function readRounds(record, stockFill)
        local rounds = record.widget:GetMagRounds()
        local ratio = record.widget:GetMagFill()
        if type(rounds) ~= "number" or rounds < 0 or rounds % 1 ~= 0 then return end
        if type(ratio) ~= "number" or ratio ~= ratio or ratio < 0 or ratio > 1 then ratio = nil end

        if record.capacityKind ~= "item" then
            local exactCapacity = readExactCapacity(record.widget)
            if exactCapacity and exactCapacity >= rounds then
                record.capacity, record.capacityKind = exactCapacity, "item"
            end
        end
        if record.capacityKind ~= "item" and rounds > 0 then
            -- The getters and the material can update on different frames.
            -- Accumulate independent round counts instead of waiting for two
            -- adjacent snapshots to match.
            local candidates = {}
            for name, fill in pairs({native=ratio, material=stockFill}) do
                if fill > 0 then
                    local capacity = math.floor(rounds/fill+0.5)
                    if capacity >= rounds and capacity <= 1000 and math.abs(rounds/capacity-fill)<0.00001 then
                        local evidence = candidates[capacity] or {}
                        evidence[name] = true
                        candidates[capacity] = evidence
                    end
                end
            end
            record.capacityVotes = record.capacityVotes or {}
            for capacity, evidence in pairs(candidates) do
                local votes = record.capacityVotes[capacity]
                if not votes then
                    votes = {count=0, seen={}}
                    record.capacityVotes[capacity] = votes
                end
                if not votes.seen[rounds] then
                    votes.seen[rounds] = true
                    votes.count = votes.count+1
                end
                local agreed = evidence.native and evidence.material
                if (agreed or votes.count >= 2)
                    and (not record.capacity or votes.count > record.capacityVotes[record.capacity].count) then
                    record.capacity, record.capacityKind = capacity, "ratio"
                    log(("Immersive Mag raid native count %d/%d"):format(rounds,capacity))
                end
            end
        end
        if not record.capacity and record.lastDiagnosticRounds ~= rounds then
            record.lastDiagnosticRounds = rounds
            log(("Immersive Mag raid awaiting capacity: rounds=%d, native fill=%s, material fill=%s")
                :format(rounds,tostring(ratio),tostring(stockFill)))
        end
        return rounds, record.capacity, ratio
    end

    local function updateWidget(record)
        local canCheck, showing = pcall(function() return record.widget:IsShowingMagLoad() end)
        if canCheck and showing == false then
            if record.stock then clear(record) end
            record.countFailed = nil
            return
        end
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
        local rounds, capacity, ratio
        if not record.countFailed then
            local ok, result, max, nativeRatio = pcall(readRounds,record,fill)
            if ok then
                rounds, capacity, ratio = result, max, nativeRatio
            else
                record.countFailed = true
                log("Immersive Mag raid count unavailable: " .. tostring(result))
            end
        end
        if rounds and capacity and rounds <= capacity then
            fill = rounds/capacity
        elseif ratio then
            fill = ratio
        end

        local dark = 1-fill
        if not record.stock then
            record.source = source
            record.fillOrder = getFillOrder(record.widget)
            overlay(record, "background", 0, 1)
            overlay(record, "fill", 1, 1)
            overlay(record, "empty", 0, dark)
            record.opacity = source:GetRenderOpacity()
            record.stock = source
            source:SetRenderOpacity(0)
            log("Immersive Mag 1.3 raid loading HUD active")
        elseif fill ~= record.lastFill then
            -- Keep the remaining rounds anchored at the magazine lips.
            record.emptyMID:SetScalarParameterValue(record.percent,dark)
        end
        record.lastFill = fill

        if not record.countFailed and rounds and (not capacity or rounds <= capacity) then
            local ok, err = pcall(showCount,record,source:GetParent(),rounds,capacity)
            if not ok then
                if valid(record.label) then record.label:RemoveFromParent() end
                record.label, record.countFailed = nil, true
                log("Immersive Mag raid count unavailable: " .. tostring(err))
            end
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
                record.failed, record.countFailed = nil, nil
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
