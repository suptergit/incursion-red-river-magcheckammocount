local queue, hook, now, label, bar = {},nil,0
local base
local function noop() end
local function valid() return true end
local root={AddChildToOverlay=function(_,child)
    child.slot={SetHorizontalAlignment=function(self,v) self.h=v end,
        SetVerticalAlignment=function(self,v) self.v=v end,
        SetPadding=function(self,v) self.padding=v end}
    return child.slot
end}
local panel={GetParent=function() return root end}
local w={IsValid=valid,Caliber={GetParent=function() return panel end},
ProgressBar_39={Slot={HorizontalAlignment=0,VerticalAlignment=0,Padding=7},GetParent=function() return root end, WidgetStyle={BackgroundImage={DrawAs=2}}}}
function StaticConstructObject(kind)
    local obj={IsValid=valid,SetFont=noop,SetShadowColorAndOpacity=noop,SetShadowOffset=noop,SetVisibility=noop,
    SetRenderTransformPivot=noop,SetRenderTransform=noop,SetText=function(self,t) self.text=t end, SetRenderTranslation=noop,SetFillColorAndOpacity=function(self,c) self.gain=c.R end,
    SetColorAndOpacity=function(self,c) self.color=c.SpecifiedColor.R end,
    SetPercent=function(self,p) self.p=p end,RemoveFromParent=function(self) self.removed=true end}
    if kind:find("TextBlock") then label=obj else base=bar; bar=obj end
    return setmetatable(obj,{__newindex=function(self,k,v)
        if k=="WidgetStyle" then v={BackgroundImage={DrawAs=v.BackgroundImage.DrawAs}} end
        rawset(self,k,v)
    end})
end
function StaticFindObject(p) if p:find("Event") then return {IsValid=valid} end return p end
function FText(t) return t end
function ExecuteInGameThreadAfterFrames(n,f) table.insert(queue,f) end
function RegisterHook(_,f) assert(not hook); hook=f end
Key={F8=119}
RegisterKeyBind=noop
function NotifyOnNewObject(_,f) f() end
package.loaded.UEHelpers={GetGameplayStatics=function() return {GetRealTimeSeconds=function() return now end} end}
local function step()
    now=now+1/60
    local q=queue; queue={}
    for _,f in ipairs(q) do f() end
end
local function arg(v) return {get=function() return v end} end
local function check(on,n,b) hook(arg(w),arg(on),arg(n),arg(b)) end
dofile("Scripts/main.lua")
step()
for _,n in ipairs({51,0,1,150}) do
    local b=n>60 and 150 or 60
    local previous, oldBar = label,bar
    local fill = n==51 and 0.8 or n/b
    w.ProgressBar_39.Percent=fill
    check(true,n,b)
    assert(base.gain < 1 and bar.gain > 1 and base.p==fill and bar.p==0)
    if previous then assert(previous.removed and oldBar.removed) end
    assert(bar.slot.h==0 and bar.slot.v==0 and bar.slot.padding==7)
    for i=1,52 do step(); if i==22 and n==51 then assert(label.color<1 and bar.p>0 and bar.p<base.p) end end
    assert(label.text==n.."/"..b and label.color==1 and bar.p==fill and base.p==fill and #queue==0)
    check(false,0,0)
    assert(not label.removed and not bar.removed and #queue==0)
end
check(true,51,60); step(); check(false,0,0); step()
assert(label.removed and base.removed and bar.removed and #queue==0)
