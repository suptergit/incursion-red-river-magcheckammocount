local dir = assert(debug.getinfo(1,"S").source:match("^@(.*[/\\])"))
local frame = dofile(dir .. "count.lua")
local helpers = require("UEHelpers")
local path = "/Game/Blueprints/InventorySystem/Widgets/WeaponUI/W_ShowMagCapacity.W_ShowMagCapacity_C:OnWeaponShowMagCapacity_Event"
local active, hooked
local function log(s) print("[MCR] " .. s .. "\n") end
local function clear()
    local old = active
    active = nil
    if not old then return end
    for _, key in ipairs({"label","bar","base"}) do
        pcall(function() if old[key] and old[key]:IsValid() then old[key]:RemoveFromParent() end end)
    end
end
local function make(s, kind)
    return StaticConstructObject(StaticFindObject("/Script/UMG." .. kind), s.widget)
end
local function overlay(s,key,gain)
    local src = s.widget.ProgressBar_39
    local bar = make(s,"ProgressBar")
    -- Copy the game's shape before attaching, leaving the original visible below it.
    bar.WidgetStyle = src.WidgetStyle
    bar.WidgetStyle.BackgroundImage.DrawAs = 0
    if bar.WidgetStyle.BackgroundImage.DrawAs ~= 0 then error("background unavailable") end
    bar.BarFillType = src.BarFillType
    bar.BarFillStyle = src.BarFillStyle
    bar:SetFillColorAndOpacity({R=gain,G=gain,B=gain,A=1})
    bar:SetPercent(0)
    bar:SetVisibility(3)
    s[key] = bar
    local slot = src:GetParent():AddChildToOverlay(bar)
    -- New overlay slots default to top left at the brush's desired size.
    slot:SetHorizontalAlignment(0)
    slot:SetVerticalAlignment(0)
    local ok, err = pcall(function()
        local original = src.Slot
        slot:SetPadding(original.Padding)
        slot:SetHorizontalAlignment(original.HorizontalAlignment)
        slot:SetVerticalAlignment(original.VerticalAlignment)
        bar:SetRenderTransformPivot(src.RenderTransformPivot)
        bar:SetRenderTransform(src.RenderTransform)
    end)
    if not ok then log("Layout fallback: " .. tostring(err)) end
end
local function start(s)
    local w = s.widget
    local root = w.Caliber:GetParent():GetParent()
    local label = make(s,"TextBlock")
    s.label = label
    label:SetFont(w.Caliber.Font)
    label:SetShadowColorAndOpacity({R=0,G=0,B=0,A=1})
    label:SetShadowOffset({X=1,Y=1})
    label:SetText(FText(""))
    label:SetVisibility(3)
    local slot = root:AddChildToOverlay(label)
    slot:SetHorizontalAlignment(2)
    slot:SetVerticalAlignment(1)
    label:SetRenderTranslation({X=0,Y=-30})
    -- The copied fill texture is gray. White tint alone leaves it unchanged.
    local ok, err = pcall(function()
        overlay(s,"base",0.30)
        overlay(s,"bar",2.4)
    end)
    if not ok then
        pcall(function() s.bar:RemoveFromParent() end)
        pcall(function() s.base:RemoveFromParent() end)
        s.bar,s.base=nil,nil
        log("Text only: " .. tostring(err))
    end
end
local function update(s)
    if not s.widget:IsValid() then clear(); return end
    local elapsed = s.clock:GetRealTimeSeconds(s.widget) - s.time
    if elapsed > 3 then clear(); return end
    local f = frame(elapsed,true,s.n,s.max,0.78)
    if not f then clear(); return end
    if not s.label then start(s) end
    if f.text and s.text ~= f.text then
        local c = f.done and 1 or 0.43
        s.label:SetColorAndOpacity({ColorUseRule=0,SpecifiedColor={R=c,G=c,B=c,A=1}})
        s.label:SetText(FText(f.text))
        s.text = f.text
    end
    if s.bar then
        -- Follow the stock estimate, including any delayed HUD initialization.
        local fill = s.widget.ProgressBar_39.Percent
        if not fill or fill <= 0 or fill > 1 then fill = f.baseFill end
        if s.n == 0 then fill = 0 end
        local progress = f.done and 1 or f.whiteFill / f.baseFill
        s.base:SetPercent(fill)
        s.bar:SetPercent(fill * progress)
    end
    if f.done then s.done=true; log("Complete " .. f.text); return end
    ExecuteInGameThreadAfterFrames(1,function()
        if active ~= s then return end
        local ok, err = pcall(update,s)
        if not ok then clear(); log(tostring(err)) end
    end)
end
local function event(ctx,trigger,n,max)
    if not trigger:get() then
        -- Completed children inherit the stock HUD fade and disappear with it.
        -- The next opening replaces them before the next frame.
        if active and not active.done then clear() end
        return
    end
    clear()
    local w, a, b = ctx:get(), n:get(), max:get()
    if b <= 0 or a < 0 or a > b then return end
    local clock = helpers.GetGameplayStatics()
    active = {widget=w,n=a,max=b,clock=clock,time=clock:GetRealTimeSeconds(w)}
    update(active)
end
local function observe(...)
    local ok, err = pcall(event,...)
    if not ok then clear(); log(tostring(err)) end
end
local function arm()
    if hooked then return end
    local fn = StaticFindObject(path)
    if not fn or not fn:IsValid() then return end
    RegisterHook(path,observe)
    hooked = true
    log("Ready")
end
local function schedule()
    ExecuteInGameThreadAfterFrames(1,function()
        local ok,err = pcall(arm)
        if not ok then log(tostring(err)) end
    end)
end
RegisterKeyBind(Key.F8,schedule)
schedule()
NotifyOnNewObject("/Game/Blueprints/InventorySystem/Widgets/WeaponUI/W_ShowMagCapacity.W_ShowMagCapacity_C",function()
    schedule()
    return true
end)
