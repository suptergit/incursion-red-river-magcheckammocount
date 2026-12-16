local dir = assert(debug.getinfo(1,"S").source:match("^@(.*[/\\])"))
local frame = dofile(dir .. "count.lua")
local helpers = require("UEHelpers")
local widgetClass = "/Game/Blueprints/InventorySystem/Widgets/WeaponUI/W_ShowMagCapacity.W_ShowMagCapacity_C"
local path = widgetClass .. ":OnWeaponShowMagCapacity_Event"
local active, hooked, registrationPending
local function log(s) print("[MagCheckAmmoCount] " .. s .. "\n") end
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
local function is(obj, name)
    return obj and obj:IsValid() and obj:GetClass():GetFName():ToString()==name
end

local function place(widget, source, parent, original)
    local slot = parent:AddChildToOverlay(widget)
    slot:SetPadding(original.Padding)
    slot:SetHorizontalAlignment(original.HorizontalAlignment)
    slot:SetVerticalAlignment(original.VerticalAlignment)
    widget:SetRenderTransformPivot(source.RenderTransformPivot)
    widget:SetRenderTransform(source.RenderTransform)
end

local function overlay(s,key,gain,initialFill)
    local src = s.widget.MagFill
    assert(is(src,"Image"),"MagFill is not an Image")
    local parent = src:GetParent()
    assert(is(parent,"Overlay"),"unexpected fill parent")
    local original = src.Slot
    assert(is(original,"OverlaySlot"),"unexpected slot")
    local material = StaticFindObject("/Game/Blueprints/UICore/Materials/M_UI_MagFill.M_UI_MagFill")
    assert(material and material:IsValid(),"material unavailable")
    local image = make(s,"Image")
    assert(is(image,"Image"),"image unavailable")
    -- Each layer needs its own material instance. Never write to the stock MID.
    image:SetBrushFromMaterial(material)
    image:SetVisibility(3)
    image:SetColorAndOpacity({R=gain,G=gain,B=gain,A=1})
    local mid = image:GetDynamicMaterial()
    assert(mid and mid:IsValid(),"no dynamic material")
    mid:SetScalarParameterValue(s.percent,initialFill)
    s[key] = image
    s[key.."MID"] = mid
    place(image,src,parent,original)
end

local function reveal(s)
    local src = s.widget.MagFill
    local parent = src:GetParent()
    local original = src.Slot
    assert(is(parent,"Overlay") and is(original,"OverlaySlot"),"unexpected fill layout")
    local material = assert(StaticFindObject("/Game/Blueprints/UICore/Materials/M_UI_MagFill.M_UI_MagFill"))
    assert(material:IsValid(),"material unavailable")
    local owner = make(s,"Image")
    owner:SetBrushFromMaterial(material)
    local mid = owner:GetDynamicMaterial()
    assert(mid and mid:IsValid(),"no dynamic material")
    mid:SetScalarParameterValue(s.percent,s.fill)

    local bar = make(s,"ProgressBar")
    assert(is(bar,"ProgressBar"),"no progress bar")
    s.bar = bar
    local style = bar.WidgetStyle
    style.BackgroundImage.DrawAs = 0 -- NoDrawType
    style.FillImage.DrawAs = 3 -- Image
    style.FillImage.ImageSize = src.Brush.ImageSize
    style.FillImage.ResourceObject = mid
    bar.BarFillStyle = 0 -- Mask
    bar.BarFillType = 6 -- BottomToTop
    bar.BorderPadding = {X=0,Y=0}
    assert(bar.BarFillStyle==0 and bar.BarFillType==6,"mask configuration unavailable")
    bar:SetFillColorAndOpacity({R=2.4,G=2.4,B=2.4,A=1})
    bar:SetPercent(0)
    bar:SetVisibility(3)
    place(bar,src,parent,original)
    s.barMID = mid
    s.masked = true
    log("Bottom-to-top mask active")
end

local function start(s)
    local w = s.widget
    local root = w.Caliber:GetParent()
    for i=1,5 do
        if is(root,"Overlay") then break end
        assert(root and root:IsValid(),"no HUD parent")
        root = root:GetParent()
    end
    assert(is(root,"Overlay"),"HUD overlay unavailable")
    log("Creating count label")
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
    local ok, err = pcall(function()
        local src = w.MagFill
        assert(is(src,"Image"),"missing MagFill")
        s.percent = FName("Percent")
        local stock = src:GetDynamicMaterial()
        assert(stock and stock:IsValid(),"missing stock material")
        local fill = stock:K2_GetScalarParameterValue(s.percent)
        assert(type(fill)=="number" and fill>=0 and fill<=1,"invalid fill")
        s.fill = fill
        log("MagFill percent=" .. tostring(fill))
        overlay(s,"base",0.30,fill)
        local masked, maskError = pcall(reveal,s)
        if not masked then
            if s.bar and s.bar:IsValid() then s.bar:RemoveFromParent() end
            s.bar,s.barMID = nil,nil
            log("Material fill fallback: " .. tostring(maskError))
            overlay(s,"bar",2.4,0)
        end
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
        local progress = f.done and 1 or f.whiteFill / f.baseFill
        if not s.baseMID:IsValid() or not s.barMID:IsValid() then clear(); return end
        if s.masked then
            s.bar:SetPercent(s.fill > 0 and progress or 0)
        else
            s.barMID:SetScalarParameterValue(s.percent,s.fill*progress)
        end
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
    -- Wait until the game has set up the material and finished its event.
    local pending = active
    log("HUD on " .. a .. "/" .. b)
    ExecuteInGameThreadAfterFrames(1,function()
        if active ~= pending then return end
        local ok,err = pcall(update,pending)
        if not ok then clear(); log(tostring(err)) end
    end)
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
    if hooked or registrationPending then return end
    registrationPending = true
    ExecuteInGameThreadAfterFrames(1,function()
        registrationPending = false
        local ok,err = pcall(arm)
        if not ok then log(tostring(err)) end
    end)
end
RegisterKeyBind(Key.F8,schedule)
NotifyOnNewObject(widgetClass,function()
    schedule()
    return hooked == true
end)
schedule()
