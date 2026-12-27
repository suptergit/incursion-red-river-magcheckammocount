return function(isClass, getFillOrder, overlay, makeCountLabel, log)
    local classPath = "/Game/Blueprints/InventorySystem/Widgets/WeaponUI/W_ShowMagLoading.W_ShowMagLoading_C"
    local widgets = {}
    local finalDisplayMs = 400
    local itemCapacityLogged

    local function valid(obj)
        return obj and obj:IsValid()
    end

    local function restoreVisibility(record, resumed)
        if not record.linger then return end
        local widget = record.widget
        if valid(widget) then
            local hint = widget.StopHintText
            if valid(hint) and record.hintVisibility and hint:GetVisibility() == 2 then
                hint:SetVisibility(resumed and record.activeHintVisibility or record.hintVisibility)
            end
            if not resumed and record.widgetVisibility and widget:GetVisibility() == 3 then
                widget:SetVisibility(record.widgetVisibility)
            end
        end
        record.linger, record.widgetVisibility, record.hintVisibility = nil, nil, nil
    end

    local function clear(record)
        restoreVisibility(record, false)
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
        record.progressCandidates, record.progressRatio, record.lastProgress = nil, nil, nil
        record.labelText, record.lastRounds, record.finalRounds = nil, nil, nil
        record.activeHintVisibility, record.fillOrder = nil, nil
    end

    local function showCount(record, parent, rounds, capacity)
        if not valid(record.label) then
            record.label, record.labelText = nil, nil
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
        return nil, tostring(capacity)
    end

    local function readExactCapacity(widget)
        local ok, identifier = pcall(function() return widget:GetShownOperation().MagIdentifier end)
        local operationError, itemError = identifier, nil
        if ok then
            local capacity, err = capacityFromDefinition(identifier)
            if capacity then return capacity end
            operationError = err
        end
        local tracked, item = pcall(function() return widget:GetTrackedItem() end)
        itemError = item
        if tracked then
            local capacity, err = capacityFromDefinition(item)
            if capacity then return capacity end
            itemError = err
        end
        if not itemCapacityLogged then
            itemCapacityLogged = true
            log(("Raid item capacity not readable: operation=%s, item=%s")
                :format(tostring(operationError),tostring(itemError)))
        end
    end

    -- While a round moves, the native fill is (rounds +/- round progress) / capacity.
    -- Two different samples must agree before the capacity is shown.
    local function capacityFromProgress(record, rounds, ratio)
        local ok, progress = pcall(function() return record.widget:GetRoundProgress() end)
        if not ok or type(progress) ~= "number" or progress ~= progress then return end
        record.lastProgress = progress
        -- Without a round in motion, the fill already equals rounds / capacity.
        local moving = progress > 0.001
        if not ratio or ratio <= 0 or progress <= 0.01 or progress >= 1 or ratio == record.progressRatio then return nil, moving end
        local previous, current = record.progressCandidates or {}, {}
        record.progressCandidates, record.progressRatio = current, ratio
        for _, direction in ipairs({1,-1,0}) do
            local exact = (rounds + direction*progress)/ratio
            local capacity = math.floor(exact+0.5)
            if capacity >= math.max(rounds,1) and capacity <= 1000 and math.abs(exact-capacity) < 0.02 then
                if previous[direction] == capacity then return capacity end
                current[direction] = capacity
            end
        end
        return nil, moving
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
        if record.capacityKind == "progress" and rounds > record.capacity then
            record.capacity, record.capacityKind = nil, nil
        end
        local moving
        if not record.capacity then
            local capacity
            capacity, moving = capacityFromProgress(record, rounds, ratio)
            if capacity then
                record.capacity, record.capacityKind = capacity, "progress"
                log(("Raid capacity %d from round progress at %d rounds"):format(capacity,rounds))
            end
        end
        if record.capacityKind ~= "item" and record.capacityKind ~= "progress"
            and not moving and rounds > 0 then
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
                    log(("Raid native count %d/%d"):format(rounds,capacity))
                end
            end
        end
        if not record.capacity and record.lastDiagnosticRounds ~= rounds then
            record.lastDiagnosticRounds = rounds
            log(("Raid awaiting capacity: rounds=%d, native fill=%s, material fill=%s, progress=%s")
                :format(rounds,tostring(ratio),tostring(stockFill),tostring(record.lastProgress)))
        end
        return rounds, record.capacity, ratio
    end

    local function readOperationResult(record, operation)
        local done, start = operation.RoundsDone, operation.MagRoundsAtStart
        if type(done) ~= "number" or done < 0 or done % 1 ~= 0
            or type(start) ~= "number" or start < 0 or start % 1 ~= 0 then return end

        if done == 0 then return start end
        local _, mode = pcall(function() return operation.Mode end)
        if mode == 1 then return start + done end
        if mode == 2 then return start - done end
        -- Some builds expose the counters without exposing the mode.
        if record.lastRounds > start then return start + done end
        if record.lastRounds < start then return start - done end
    end

    local function readFinalRounds(record)
        if record.finalRounds then return record.finalRounds end
        local hasResult, result = pcall(function()
            local operation = record.widget:GetShownOperation()
            if type(operation.EndReason) == "number" and operation.EndReason > 0 then
                return readOperationResult(record, operation)
            end
        end)
        if hasResult and result then return result end
        local rounds, ratio = record.widget:GetMagRounds(), record.widget:GetMagFill()
        local capacity = record.capacity
        -- The game may reset both getters when it hides the widget.
        -- Accept a final tick only when both still agree on a nonzero count.
        if type(rounds) == "number" and type(ratio) == "number"
            and rounds > 0 and math.abs(rounds-record.lastRounds) == 1
            and math.abs(rounds/capacity-ratio) < 0.00001 then
            return rounds
        end
    end

    local function showFinalCount(record)
        local capacity = record.capacity
        if not capacity or not record.lastRounds or not valid(record.label)
            or not valid(record.stock) or not valid(record.emptyMID) or not ExecuteInGameThreadWithDelay then
            return
        end
        local ok, rounds = pcall(readFinalRounds, record)
        if not ok or not rounds or rounds < 0 or rounds > capacity or rounds == record.lastRounds then
            return
        end

        local widget = record.widget
        local hint = widget.StopHintText
        local token = {}
        record.linger = token
        if valid(hint) and record.activeHintVisibility and record.activeHintVisibility ~= 1 then
            local visibility = hint:GetVisibility()
            if visibility ~= 2 then
                record.hintVisibility = visibility
                -- Hide the stop prompt while keeping its space in the HUD layout.
                hint:SetVisibility(2) -- Hidden
            end
        end
        local visibility = widget:GetVisibility()
        if visibility == 1 or visibility == 2 then
            record.widgetVisibility = visibility
            widget:SetVisibility(3) -- HitTestInvisible
        end

        record.emptyMID:SetScalarParameterValue(record.percent, 1-rounds/capacity)
        showCount(record, record.stock:GetParent(), rounds, capacity)
        log(("Raid final count %d/%d"):format(rounds,capacity))
        ExecuteInGameThreadWithDelay(finalDisplayMs, function()
            if record.linger ~= token then return end
            local ok, resumed = pcall(function() return record.widget:IsShowingMagLoad() end)
            if ok and resumed then restoreVisibility(record, true) end
            clear(record)
        end)
        return true
    end

    local function updateWidget(record)
        local canCheck, showing = pcall(function() return record.widget:IsShowingMagLoad() end)
        if canCheck and showing == false then
            if record.linger then return end
            if record.stock and not showFinalCount(record) then clear(record) end
            record.countFailed = nil
            return
        end
        if record.linger then
            restoreVisibility(record, true)
            clear(record)
        end
        local source = record.widget.ProgressFill
        if not isClass(source, "Image") or not valid(source:GetParent()) then
            clear(record)
            return
        end
        if record.stock and (not valid(record.stock) or record.stock:GetAddress() ~= source:GetAddress()) then
            clear(record)
        end
        if record.stock and not (valid(record.empty) and valid(record.emptyMID)) then clear(record) end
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
                log("Raid count unavailable: " .. tostring(result))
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
            record.fillOrder = nil -- Only the materials may keep the texture.
            record.opacity = source:GetRenderOpacity()
            record.stock = source
            source:SetRenderOpacity(0)
            log("1.3.5 raid loading HUD active")
        elseif fill ~= record.lastFill then
            -- Keep the remaining rounds anchored at the magazine lips.
            record.emptyMID:SetScalarParameterValue(record.percent,dark)
        end
        record.lastFill = fill

        local hint = record.widget.StopHintText
        if valid(hint) then record.activeHintVisibility = hint:GetVisibility() end
        if not record.countFailed and rounds and (not capacity or rounds <= capacity) then
            local ok, err = pcall(showCount,record,source:GetParent(),rounds,capacity)
            if ok then
                record.lastRounds = rounds
            else
                if valid(record.label) then record.label:RemoveFromParent() end
                record.label, record.countFailed = nil, true
                log("Raid count unavailable: " .. tostring(err))
            end
        end

    end

    local function refreshWidget(record)
        local ok, err = pcall(updateWidget, record)
        if not ok then
            clear(record)
            record.failed = true
            log("Raid loading HUD unavailable: " .. tostring(err))
        end
    end

    local function remember(widget)
        if valid(widget) and not widget:GetFullName():find("Default__",1,true) then
            local address = widget:GetAddress()
            widgets[address] = widgets[address] or {widget=widget}
        end
    end

    local function endingRecord(context)
        local widget = context:get()
        if not valid(widget) then return end
        local record = widgets[widget:GetAddress()]
        if record and record.stock and not record.failed and not record.linger then return record end
    end

    local function captureFinalRounds(context, ...)
        local record = endingRecord(context)
        if not record or not record.lastRounds then return end

        for index = 1, select("#", ...) do
            local parameter = select(index, ...)
            local ok, rounds = pcall(function() return readOperationResult(record, parameter:get()) end)
            if ok and rounds then
                record.finalRounds = rounds
                return
            end
        end
    end

    local function updateAfterOperationEnd(context)
        local record = endingRecord(context)
        if record and record.widget:IsShowingMagLoad() == false then
            -- Restore the HUD before the engine renders the frame that ends the operation.
            refreshWidget(record)
        end
    end

    local function hookOperationEnd()
        if not StaticFindObject or not RegisterHook then return end
        local hookCount = 0
        for _, module in ipairs({"Test_C", "IRRCoreUI", "IRRCore"}) do
            for _, class in ipairs({"MagLoadWidgetBase", "MagLoadHUDWidget"}) do
                local path = ("/Script/%s.%s:HandleMagLoadEnded"):format(module,class)
                if valid(StaticFindObject(path)) then
                    local ok = pcall(RegisterHook, path, function(...)
                        pcall(captureFinalRounds, ...)
                    end, function(context)
                        local updated, err = pcall(updateAfterOperationEnd, context)
                        if not updated then log("Raid end update: " .. tostring(err)) end
                    end)
                    if ok then hookCount = hookCount + 1 end
                end
            end
        end
        log(("Raid end hooks registered: %d"):format(hookCount))
    end

    if not LoopInGameThreadAfterFrames then return end
    NotifyOnNewObject(classPath, remember)
    local initialized
    LoopInGameThreadAfterFrames(2,function()
        if not initialized then
            initialized = true
            hookOperationEnd()
            for _, widget in ipairs(FindAllOf("W_ShowMagLoading_C") or {}) do remember(widget) end
        end
        for address, record in pairs(widgets) do
            if not valid(record.widget) then
                clear(record)
                widgets[address] = nil
            elseif not record.failed then
                record.percent = record.percent or FName("Percent")
                refreshWidget(record)
            end
        end
    end)
end
