local queue, hook, now, label, bar = {},nil,0
local base
local function noop() end
local function valid() return true end
local function typed(kind,t)
    t.IsValid=valid
    t.GetClass=function() return {GetFName=function() return {ToString=function() return kind end} end} end
    return t
end
local root=typed("Overlay",{AddChildToOverlay=function(_,child)
    child.slot={SetHorizontalAlignment=function(self,v) self.h=v end,
        SetVerticalAlignment=function(self,v) self.v=v end,
        SetPadding=function(self,v) self.padding=v end}
    return child.slot
end})
local panel=typed("VerticalBox",{GetParent=function() return root end})
local src=typed("Image",{Brush={ImageSize={X=48,Y=88}},Slot=typed("OverlaySlot",{HorizontalAlignment=0,VerticalAlignment=0,Padding=7}),
    GetParent=function() return root end,
    GetDynamicMaterial=function(self) return {IsValid=valid,K2_GetScalarParameterValue=function(_,key)
        assert(key=="Percent"); return self.fill end} end})
local w={IsValid=valid,Caliber={GetParent=function() return panel end},MagFill=src}
local function setup(self)
    return {IsValid=valid,SetScalarParameterValue=function(mid,key,value)
        assert(key=="Percent"); self.p=value; mid.p=value end}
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
        bar=typed("ProgressBar",obj)
        obj.WidgetStyle={BackgroundImage={},FillImage={}}
        obj.SetPercent=function(self,p) self.p=p end
        obj.SetFillColorAndOpacity=function(self,c) self.gain=c.R end
    else
        assert(kind:find("Image"))
        typed("Image",obj)
        local tint=obj.SetColorAndOpacity
        obj.SetColorAndOpacity=function(self,c)
            tint(self,c)
            if c.R<1 then base=self end
        end
    end
    return obj
end
local classLoaded = false
function StaticFindObject(p)
    if p:find("Event") then return classLoaded and {IsValid=valid} or nil end
    if p:find("M_UI_MagFill") then return {IsValid=valid} end
    return p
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
package.loaded.UEHelpers={GetGameplayStatics=function() return {GetRealTimeSeconds=function() return now end} end}
local function step()
    now=now+1/60
    local q=queue; queue={}
    for _,f in ipairs(q) do f() end
end
local function arg(v) return {get=function() return v end} end
local function check(on,n,b) hook(arg(w),arg(on),arg(n),arg(b)) end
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
