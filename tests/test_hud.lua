local queue, hook, now, label, bar = {},nil,0
local fillTexture = {IsValid=function() return true end}
local base, empty
local function noop() end
local function valid() return true end
local function typed(kind,t)
    t.IsValid=valid
    t.GetClass=function() return {IsValid=valid,GetFName=function() return {ToString=function() return kind end} end} end
    return t
end
local root=typed("Overlay",{AddChildToOverlay=function(_,child)
    child.slot={IsValid=valid,SetHorizontalAlignment=function(self,v) self.h=v end,
        SetVerticalAlignment=function(self,v) self.v=v end,
        SetPadding=function(self,v) self.padding=v end}
    return child.slot
end})
local panel=typed("VerticalBox",{GetParent=function() return root end})
local src=typed("Image",{Brush={ImageSize={X=48,Y=88}},Slot=typed("OverlaySlot",{HorizontalAlignment=0,VerticalAlignment=0,Padding=7}),
    GetParent=function() return root end,
    opacity=0.9, GetRenderOpacity=function(self) return self.opacity end,
    SetRenderOpacity=function(self,value) self.opacity=value end,
    GetDynamicMaterial=function(self) return {IsValid=valid,K2_GetScalarParameterValue=function(_,key)
        assert(key=="Percent"); return self.fill end} end})
local owned = 0
local w={IsValid=valid,GetOwningPlayer=function() owned=owned+1; return package.loaded.UEHelpers.GetPlayerController() end,Caliber={IsValid=valid,GetParent=function() return panel end},MagFill=src}
local function setup(self)
    return {IsValid=valid,SetScalarParameterValue=function(mid,key,value)
        assert(key=="Percent"); self.p=value; mid.p=value end,
        SetTextureParameterValue=function(_,key,texture)
            assert(key=="FillOrder" and texture==fillTexture)
            self.fillOrder=texture
        end}
end
function StaticConstructObject(kind)
    local obj={IsValid=valid,SetFont=noop,SetShadowColorAndOpacity=noop,SetShadowOffset=noop,SetVisibility=noop,
    SetRenderTransformPivot=noop,SetRenderTransform=noop,SetText=function(self,t) self.text=t end, SetRenderTranslation=noop,
    SetBrushFromMaterial=noop,GetDynamicMaterial=setup,
    SetColorAndOpacity=function(self,c) if c.R then self.gain=c.R else self.color=c.SpecifiedColor.R end end,
    RemoveFromParent=function(self) self.removed=true end}
    if kind:find("TextBlock") then
        label=obj
    elseif kind:find("ProgressBar") then
        typed("ProgressBar",obj)
        obj.WidgetStyle={BackgroundImage={},FillImage={}}
        obj.SetPercent=function(self,p) self.p=p end
        obj.SetFillColorAndOpacity=function(self,c) self.gain=c.R; if c.R<1 then base=self else bar=self end end
    else
        assert(kind:find("Image"))
        typed("Image",obj)
        local tint=obj.SetColorAndOpacity
        obj.SetColorAndOpacity=function(self,c)
            tint(self,c)
            if c.R==0 then empty=self elseif c.R<1 then base=self else bar=self end
        end
    end
    return obj
end
local classLoaded = false
function StaticFindObject(p)
    if p:find("Event") then return classLoaded and {IsValid=valid} or nil end
    if p:find("M_UI_MagFill") then return {IsValid=valid} end
    return {IsValid=valid,find=function(_,token) return p:find(token) end}
end
function FName(s) return s end
function FText(t) return t end
function ExecuteInGameThreadAfterFrames(n,f) table.insert(queue,f) end
function RegisterHook(_,f) assert(not hook); hook=f end
Key={F8=119}
local arm
function RegisterKeyBind(k,f) assert(k==Key.F8); arm=f end
local newWidget
function NotifyOnNewObject(_,f) newWidget=f end
package.loaded.UEHelpers={GetGameplayStatics=function() return {IsValid=valid,GetRealTimeSeconds=function() return now end} end}
local function step()
    now=now+1/60
    local q=queue; queue={}
    for _,f in ipairs(q) do f() end
end
local function arg(v) return {get=function() return v end} end
local function check(on,n,b) hook(arg(w),arg(on),arg(n),arg(b)) end
local immersive = false
local nativeDofile = dofile
function dofile(path)
    if path:match("settings%.lua$") then return function() return function() return immersive end end end
    return nativeDofile(path)
end
dofile("Scripts/main.lua")
assert(not hook and #queue==1)
step()
assert(not hook and #queue==0)
classLoaded=true
assert(not newWidget())
arm()
assert(#queue==1)
step()
assert(hook and newWidget() and #queue==0)
for _,n in ipairs({51,0,1,150}) do
    local b=n>60 and 150 or 60
    local previous, oldBar = label,bar
    local fill = n==51 and 0.8 or n/b
    src.fill=fill
    check(true,n,b); step()
    assert(base.gain < 1 and bar.gain > 1 and base.p==fill and bar.p==0)
    if previous then assert(previous.removed and oldBar.removed) end
    assert(bar.BarFillStyle==0 and bar.BarFillType==6 and bar.BorderPadding.Y==0 and bar.WidgetStyle.FillImage.ResourceObject.p==fill)
    assert(bar.slot.h==0 and bar.slot.v==0 and bar.slot.padding==7)
    for i=1,52 do step(); if i==22 and n==51 then assert(label.color<1 and bar.p>0 and bar.p<1) end end
    assert(label.text==n.."/"..b and label.color==1 and bar.p==(fill > 0 and 1 or 0) and base.p==fill and #queue==0)
    check(false,0,0)
    assert(not label.removed and not bar.removed and #queue==0)
end
-- The illuminated layer must advance between frames before the first digit.
src.fill=0.6
check(true,12,20)
local previousFill = 0
local framesBeforeFirstDigit = 0
for i=1,52 do
    step()
    assert(bar.p >= previousFill and bar.p <= 1)
    if label.text == "" and bar.p > previousFill then
        framesBeforeFirstDigit = framesBeforeFirstDigit + 1
    end
    previousFill = bar.p
end
assert(framesBeforeFirstDigit >= 3 and label.text=="12/20" and bar.p==1 and bar.WidgetStyle.FillImage.ResourceObject.p==src.fill)
check(false,0,0)

check(true,51,60); step(); check(false,0,0); step()
assert(label.removed and base.removed and bar.removed and #queue==0)

local prev=label
check(true,20,20);check(false,0,0);step()
assert(label==prev and #queue==0)
w.MagFill=nil
check(true,10,20)
for i=1,60 do step() end
assert(label.text=="10/20" and #queue==0)
print("HUD 1.4.1 simulation OK")

local imports = 0
local posted, stopped = 0, {}
local pawn = {IsValid=valid, K2_GetActorLocation=function() return {X=0,Y=0,Z=0} end}
package.loaded.UEHelpers.GetPlayerController = function() return {IsValid=valid, Pawn=pawn} end
local sound = {IsValid=valid, ExecuteAction=function(_,action,id)
    assert(action==0 and id==posted and not stopped[id]); stopped[id]=true
end}
local function signature(names)
    return {IsValid=valid, ForEachProperty=function(_,callback)
        for _, name in ipairs(names) do
            callback({GetFName=function() return {ToString=function() return name end} end})
        end
    end}
end
local normalFind = StaticFindObject
function StaticFindObject(path)
    if path:find("Default__KismetRenderingLibrary",1,true) then
        return {IsValid=valid,ImportFileAsTexture2D=function(_,owner,path)
            assert(owner==w and path:match("immersive%-fill%-order%.png$"))
            imports = imports + 1
            return fillTexture
        end}
    end
    if path:find("sfx_wea_foley_general_fill_mag",1,true) then return sound end
    if path:find("Default__AkGameplayStatics",1,true) then
        return {IsValid=valid, PostEventAtLocation=function(_,event,location,orientation,context)
            assert(event==sound and context==pawn and location.Z==0 and orientation.Roll==0)
            posted=posted+1
            return posted
        end}
    end
    if path:find(":PostEventAtLocation",1,true) then
        return signature({"AkEvent","Location","Orientation","WorldContextObject","ReturnValue"})
    end
    if path:find(":ExecuteAction",1,true) then
        return signature({"ActionType","PlayingID"})
    end
    return normalFind(path)
end
w.MagFill=src
src.fill=0.6
immersive=true
check(true,12,20)
step()
assert(base.p==1 and bar.p==1 and empty.p==0.4 and src.opacity==0)
assert(base.fillOrder==fillTexture and bar.fillOrder==fillTexture and empty.fillOrder==fillTexture)
for i=1,28 do step() end
assert(posted>0 and base.p<1 and base.p>0.4 and bar.p==1 and empty.p==0.4)
check(false,0,0)
assert(stopped[posted] and src.opacity==0.9 and empty.removed)
local afterCancel = posted
for i=1,8 do step() end
assert(posted==afterCancel)
check(true,12,20)
for i=1,55 do step() end
assert(posted>afterCancel and stopped[posted] and base.p==empty.p and empty.p==0.4 and label.color==1)
local afterCompletion=posted
check(false,0,0)
check(true,0,20)
for i=1,55 do step() end
assert(posted==afterCompletion)
-- Every overlay imports its own texture. None is kept between checks.
assert(imports==3 and owned>0)
print("Immersive Mag simulation OK")

-- Record attempts even when the guarded callback catches Lua errors.
local function invalid() return false end
local accesses = 0
local function expire(obj, method)
    local original = obj[method]
    obj.IsValid = invalid
    obj[method] = function(...)
        accesses = accesses + 1
        return original(...)
    end
    return function()
        obj.IsValid, obj[method] = valid, original
    end
end
local getClock = package.loaded.UEHelpers.GetGameplayStatics
local clock = getClock()
package.loaded.UEHelpers.GetGameplayStatics = function() return clock end
local read = clock.GetRealTimeSeconds
clock.GetRealTimeSeconds = function(self, widget)
    if not widget:IsValid() then accesses = accesses + 1 end
    return read(self)
end
w.IsValid = invalid
check(true,12,20)
assert(#queue==0 and accesses==0)
w.IsValid = valid
local restore = expire(clock,"GetRealTimeSeconds")
check(true,12,20)
assert(#queue==0 and accesses==0)
restore()
restore = expire(w.Caliber,"GetParent")
check(true,12,20); step()
assert(#queue==0 and accesses==0)
restore()
check(true,12,20); step()
restore = expire(label,"SetText")
for i=1,28 do step() end
assert(#queue==0 and accesses==0 and src.opacity==0.9)
restore()
check(true,12,20)
for i=1,28 do step() end
assert(not stopped[posted])
restore = expire(sound,"ExecuteAction")
check(false,0,0); step()
assert(accesses==0 and #queue==0 and src.opacity==0.9)
restore()
check(true,12,20)
for i=1,28 do step() end
restore = expire(pawn,"K2_GetActorLocation")
for i=1,28 do step() end
assert(accesses==0 and label.text=="12/20" and stopped[posted])
restore()
check(true,12,20)
for i=1,55 do step() end
assert(label.text=="12/20" and stopped[posted] and #queue==0)
print("Invalid HUD, clock, label, Wwise event and pawn recovery OK")
