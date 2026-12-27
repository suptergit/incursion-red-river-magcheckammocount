local dir = assert(debug.getinfo(1,"S").source:match("^@(.*[/\\])"))
local frame = dofile(dir .. "count.lua")
local helpers = require("UEHelpers")
local widgetClass = "/Game/Blueprints/InventorySystem/Widgets/WeaponUI/W_ShowMagCapacity.W_ShowMagCapacity_C"
local path = widgetClass .. ":OnWeaponShowMagCapacity_Event"
local active, hooked, registrationPending
local function log(s) print("[MagCheckAmmoCount] " .. s .. "\n") end
-- Assigned at the end of this file, before anything runs in the game thread.
local readImmersive
local function immersiveEnabled() return readImmersive() end
local audio = dofile(dir .. "audio.lua")(helpers, log)

local function valid(obj)
    return obj and obj:IsValid()
end
local function requireValid(obj, name)
    assert(valid(obj), "invalid " .. name)
    return obj
end

local function clear()
    local old = active
    active = nil
    if not old then return end
    audio.stop(old)
    if old.stockFill then
        pcall(function()
            if old.stockFill:IsValid() then old.stockFill:SetRenderOpacity(old.stockOpacity) end
        end)
    end
    for _, key in ipairs({"label","bar","base","empty"}) do
        pcall(function() if old[key] and old[key]:IsValid() then old[key]:RemoveFromParent() end end)
    end
end
local function make(s, kind)
    local class = requireValid(StaticFindObject("/Script/UMG." .. kind), kind .. " class")
    return requireValid(StaticConstructObject(class, requireValid(s.widget,"HUD")), kind)
end
local function is(obj, name)
    local class = valid(obj) and obj:GetClass()
    return valid(class) and class:GetFName():ToString()==name
end

local function place(widget, source, parent, original)
    local slot = requireValid(parent:AddChildToOverlay(widget),"fill slot")
    slot:SetPadding(original.Padding)
    slot:SetHorizontalAlignment(original.HorizontalAlignment)
    slot:SetVerticalAlignment(original.VerticalAlignment)
    widget:SetRenderTransformPivot(source.RenderTransformPivot)
    widget:SetRenderTransform(source.RenderTransform)
end

-- Import for every overlay. Lua references do not keep a texture alive, and
-- its address can be reused after garbage collection. The materials of the
-- overlay hold the texture, so callers must drop it once the layers exist.
local function getFillOrder(widget)
    local library = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary")
    assert(library and library:IsValid(),"texture import library unavailable")
    requireValid(widget,"texture owner")
    local path = dir .. "immersive-fill-order.png"
    local file = assert(io.open(path,"rb"),"fill texture missing")
    local header = file:read(8)
    file:close()
    assert(header == "\137PNG\r\n\26\n","invalid fill texture header")
    log("Importing Immersive Mag texture")
    local began = os.clock()
    local texture = library:ImportFileAsTexture2D(widget,path)
    assert(texture and texture:IsValid(),"immersive fill texture unavailable")
    log(("Immersive Mag texture imported (%.1f ms)"):format((os.clock()-began)*1000))
    return texture
end

local function overlay(s,key,gain,initialFill)
    local src = s.source or s.widget.MagFill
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
    if s.fillOrder then
        mid:SetTextureParameterValue(FName("FillOrder"),requireValid(s.fillOrder,"fill texture"))
    end
    mid:SetScalarParameterValue(s.percent,initialFill)
    s[key] = image
    s[key.."MID"] = mid
    place(image,src,parent,original)
end

local function reveal(s, key, gain, materialFill, direction, shown)
    local src = requireValid(s.widget.MagFill,"mask source")
    local parent = src:GetParent()
    local original = src.Slot
    assert(is(parent,"Overlay") and is(original,"OverlaySlot"),"unexpected fill layout")
    local material = assert(StaticFindObject("/Game/Blueprints/UICore/Materials/M_UI_MagFill.M_UI_MagFill"))
    assert(material:IsValid(),"material unavailable")
    local owner = make(s,"Image")
    owner:SetBrushFromMaterial(material)
    local mid = owner:GetDynamicMaterial()
    assert(mid and mid:IsValid(),"no dynamic material")
    mid:SetScalarParameterValue(s.percent,materialFill)

    local bar = make(s,"ProgressBar")
    assert(is(bar,"ProgressBar"),"no progress bar")
    s[key] = bar
    local style = bar.WidgetStyle
    style.BackgroundImage.DrawAs = 0 -- NoDrawType
    style.FillImage.DrawAs = 3 -- Image
    style.FillImage.ImageSize = src.Brush.ImageSize
    style.FillImage.ResourceObject = mid
    bar.BarFillStyle = 0 -- Mask
    bar.BarFillType = direction
    bar.BorderPadding = {X=0,Y=0}
    assert(bar.BarFillStyle==0 and bar.BarFillType==direction,"mask configuration unavailable")
    bar:SetFillColorAndOpacity({R=gain,G=gain,B=gain,A=1})
    bar:SetPercent(shown)
    bar:SetVisibility(3)
    place(bar,src,parent,original)
    s[key.."MID"] = mid
end

local function makeCountLabel(s,root,font)
    local label = make(s,"TextBlock")
    s.label = label
    label:SetFont(font)
    label:SetShadowColorAndOpacity({R=0,G=0,B=0,A=1})
    label:SetShadowOffset({X=1,Y=1})
    label:SetText(FText(""))
    label:SetVisibility(3)
    local slot = requireValid(requireValid(root,"label parent"):AddChildToOverlay(label),"label slot")
    slot:SetHorizontalAlignment(2)
    slot:SetVerticalAlignment(1)
    label:SetRenderTranslation({X=0,Y=-30})
    return label
end

local function start(s)
    local w = s.widget
    local caliber = requireValid(w.Caliber,"Caliber")
    local root = caliber:GetParent()
    for i=1,5 do
        if is(root,"Overlay") then break end
        assert(root and root:IsValid(),"no HUD parent")
        root = root:GetParent()
    end
    assert(is(root,"Overlay"),"HUD overlay unavailable")
    log("Creating count label")
    makeCountLabel(s,root,caliber.Font)
    local ok, err = pcall(function()
        local src = w.MagFill
        assert(is(src,"Image"),"missing MagFill")
        s.percent = FName("Percent")
        local stock = src:GetDynamicMaterial()
        assert(stock and stock:IsValid(),"missing stock material")
        local fill = stock:K2_GetScalarParameterValue(s.percent)
        assert(type(fill)=="number" and fill>=0 and fill<=1,"invalid fill")
        if s.immersive and s.n == 0 then fill = 0 end
        s.fill = fill
        log("MagFill percent=" .. tostring(fill))
        if s.immersive then
            -- A separate texture guides the moving edge along the magazine.
            -- The existing material still supplies the silhouette.
            local gotTexture, texture = pcall(getFillOrder, w)
            if gotTexture then
                s.fillOrder = texture
            else
                log("Immersive Mag fill order unavailable: " .. tostring(texture))
            end
            overlay(s,"bar",2.4,1)
            overlay(s,"base",0.30,1)
            overlay(s,"empty",0,1-fill)
            s.stockOpacity = src:GetRenderOpacity()
            s.stockFill = src
            src:SetRenderOpacity(0)
            log(s.fillOrder and "Immersive Mag custom fill order active" or "Immersive Mag stock fill order active")
            return
        end
        overlay(s,"base",0.30,fill)
        local masked, maskError = pcall(reveal,s,"bar",2.4,fill,6,0)
        s.masked = masked
        if masked then log("Bottom-to-top mask active") end
        if not masked then
            if s.bar and s.bar:IsValid() then s.bar:RemoveFromParent() end
            s.bar,s.barMID = nil,nil
            log("Material fill fallback: " .. tostring(maskError))
            overlay(s,"bar",2.4,0)
        end
    end)
    s.fillOrder = nil
    if not ok then
        for _, layer in ipairs({"bar","base","empty"}) do
            pcall(function() if valid(s[layer]) then s[layer]:RemoveFromParent() end end)
        end
        s.bar,s.base,s.empty=nil,nil,nil
        if s.stockFill then
            pcall(function() if valid(s.stockFill) then s.stockFill:SetRenderOpacity(s.stockOpacity) end end)
            s.stockFill = nil
        end
        log("Text only: " .. tostring(err))
    end
end
local function update(s)
    requireValid(s.widget,"HUD during count")
    requireValid(s.clock,"game clock during count")
    local elapsed = s.clock:GetRealTimeSeconds(s.widget) - s.time
    if elapsed > 3 then clear(); return end
    local f = frame(elapsed,true,s.n,s.max,0.78)
    if not f then clear(); return end
    if not s.label then start(s) end
    requireValid(s.label,"count label")
    if f.text and s.text ~= f.text then
        local c = f.done and 1 or 0.43
        s.label:SetColorAndOpacity({ColorUseRule=0,SpecifiedColor={R=c,G=c,B=c,A=1}})
        s.label:SetText(FText(f.text))
        s.text = f.text
    end
    if s.bar then
        local progress = f.done and 1 or f.whiteFill / f.baseFill
        requireValid(s.baseMID,"base material")
        requireValid(s.barMID,"bar material")
        requireValid(s.bar,"count bar")
        if s.immersive then requireValid(s.stockFill,"original fill") end
        if s.immersive then
            s.baseMID:SetScalarParameterValue(s.percent,1-s.fill*progress)
        elseif s.masked then
            s.bar:SetPercent(s.fill > 0 and progress or 0)
        else
            s.barMID:SetScalarParameterValue(s.percent,s.fill*progress)
        end
    end
    audio.tick(s,f,elapsed)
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
    requireValid(w,"HUD on open")
    local clock = requireValid(helpers.GetGameplayStatics(),"game clock")
    active = {widget=w,n=a,max=b,clock=clock,time=clock:GetRealTimeSeconds(w),immersive=immersiveEnabled()}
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
log("1.3.3 loaded (local test)")

-- Start game-thread work last. This file still runs on the loader thread.
readImmersive = dofile(dir .. "settings.lua")(dir, helpers, log)
dofile(dir .. "raid_loading.lua")(immersiveEnabled,is,getFillOrder,overlay,makeCountLabel,log)
schedule()
