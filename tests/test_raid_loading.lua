local tick, notify
local beforeEnd, afterEnd, hideFinal
local visibility, hintVisibility = 3, 3
local value, opacity = 0.3, 0.85
local layers, changed = {}, 0
local widget, source = {}, {}
local function valid() return true end
function source:IsValid() return true end
function source:GetAddress() return 2 end
function source:GetParent() return {IsValid=valid} end
function source:GetRenderOpacity() return opacity end
function source:SetRenderOpacity(v) opacity=v end
function source:GetDynamicMaterial() return {IsValid=valid,K2_GetScalarParameterValue=function(_,key)
    assert(key=="Percent")
    return value
end} end
widget.ProgressFill=source
widget.IsValid=valid
-- Blueprint fields remain at their defaults during a real raid.
widget.CurrentCapacity, widget.MaxCapacity = 0, 1
local rounds, ratio = 3, 0.3
function widget:GetMagRounds() return rounds end
function widget:GetMagFill() return ratio end
widget.StopHintText = {IsValid=valid,Font="raid font"}
function widget.StopHintText:GetVisibility() return hintVisibility end
function widget.StopHintText:SetVisibility(v) hintVisibility=v end
local function hudY()
    -- The centered layout moves when the stop prompt is removed from layout.
    return hintVisibility == 1 and 120 or 100
end
function widget:GetVisibility() return visibility end
function widget:SetVisibility(v) visibility=v end
function StaticFindObject(path)
    if path == "/Script/Test_C.MagLoadWidgetBase:HandleMagLoadEnded" then
        return {IsValid=valid}
    end
end
function RegisterHook(_,pre,post)
    beforeEnd, afterEnd = pre, post
end
function ExecuteInGameThreadWithDelay(ms,fn)
    assert(ms==400)
    hideFinal=fn
end
function FText(s) return s end
function widget:GetAddress() return 1 end
function widget:GetFullName() return "W_ShowMagLoading_C RaidHUD" end
function FName(s) return s end
function FindAllOf(name) assert(name=="W_ShowMagLoading_C");return {widget} end
function NotifyOnNewObject(_,fn) notify=fn end
function LoopInGameThreadAfterFrames(_,fn) tick=fn end
local texture={}
dofile("Scripts/raid_loading.lua")(function(obj,class) return obj==source and class=="Image" end,
    function(owner) assert(owner==widget);return texture end,
    function(record,key,gain,starting)
        assert(record.source==source and record.fillOrder==texture)
        local layer={gain=gain,fill=starting,IsValid=valid,RemoveFromParent=function(self) self.removed=true end}
        layers[key]=layer
        record[key]=layer
        record[key.."MID"]={IsValid=valid,SetScalarParameterValue=function(_,key,v)
            assert(key=="Percent")
            layer.fill=v
            changed=changed+1
        end}
    end,
    function(record,parent,font)
        assert(font=="raid font")
        local label={IsValid=valid,SetText=function(self,text) self.text=text end,
            RemoveFromParent=function(self) self.removed=true end}
        layers.label=label
        record.label=label
    end,
    function(message) assert(not message:find("unavailable",1,true),message) end)

notify(widget)
tick()
assert(layers.fill.fill==1 and layers.empty.fill==0.7 and opacity==0 and layers.label.text=="3/10")
rounds, ratio, value = 8, 0.3, 0.8 -- Material confirms the same capacity on a new count.
tick()
assert(layers.fill.fill==1 and math.abs(layers.empty.fill-0.2)<1e-9 and changed==1)
assert(layers.label.text=="8/10")
ratio, value=0.8,0.8
tick()
assert(changed==1)
ratio=nil
tick()
assert(layers.label.text=="8/10" and changed==1)
rounds, ratio, value = 2, 0.2, 0.8
tick()
assert(layers.fill.fill==1 and layers.empty.fill==0.8 and changed==2)
assert(layers.label.text=="2/10")
rounds, ratio, value = 0, 0, 0
tick()
assert(layers.fill.fill==1 and layers.empty.fill==1 and layers.label.text=="0/10")

local showing=true
function widget:IsShowingMagLoad() return showing end
showing=false
tick()
assert(opacity==0.85 and layers.fill.removed and layers.empty.removed and layers.background.removed and layers.label.removed)
showing=true
local definition={IsValid=valid, GetMagCapacity=function() return 20 end}
function widget:GetShownOperation() return {MagIdentifier={ItemDefinition=definition}} end
rounds, ratio, value = 0, 0, 0
tick()
assert(layers.label.text=="0/20" and layers.empty.fill==1)
rounds, ratio, value = 1, 0, 0.3
tick()
assert(layers.label.text=="1/20" and math.abs(layers.empty.fill-0.95)<1e-9)
showing=false
tick()
showing=true
function widget:GetShownOperation() return {} end
rounds, ratio, value = 0, 0, 0
tick()
assert(layers.label.text=="0/–")
rounds, ratio, value = 1, 0.05, 0
tick()
assert(layers.label.text=="1/–")
value=0.05
tick()
assert(layers.label.text=="1/20")
showing=false
tick()
assert(opacity==0.85 and layers.fill.removed and layers.empty.removed and layers.background.removed and layers.label.removed)
local function finish(mode, start, done)
    local context = {get=function() return widget end}
    beforeEnd(context, {get=function() return {Mode=mode, MagRoundsAtStart=start, RoundsDone=done} end})
    showing, visibility, hintVisibility = false, 1, 1
    rounds, ratio, value = 0, 0, 0
    afterEnd(context)
end

showing, visibility = true, 3
function widget:GetShownOperation() return {MagIdentifier={ItemDefinition=definition}} end
rounds, ratio, value = 19, 0.95, 0.95
tick()
assert(layers.label.text=="19/20")
local activeY = hudY()
local finalLabel = layers.label
finish(1, 0, 20)
-- End values and visibility are restored before the next polling tick.
assert(layers.label==finalLabel and not finalLabel.removed)
assert(finalLabel.text=="20/20" and layers.empty.fill==0 and visibility==3 and hintVisibility==2)
assert(hudY()==activeY)
tick()
assert(layers.label==finalLabel and visibility==3)
hideFinal()
assert(finalLabel.removed and visibility==1 and hintVisibility==1 and opacity==0.85)

showing, visibility, hintVisibility = true, 3, 3
rounds, ratio, value = 19, 0.95, 0.95
tick()
finish(1, 0, 19)
assert(layers.label.text=="19/20" and layers.label.removed and visibility==1)

showing, visibility, hintVisibility = true, 3, 3
rounds, ratio, value = 1, 0.05, 0.05
tick()
local unloadLabel = layers.label
finish(2, 20, 20)
assert(layers.label==unloadLabel and not unloadLabel.removed)
assert(unloadLabel.text=="0/20" and layers.empty.fill==1 and visibility==3)
local previousTimer = hideFinal
showing, visibility = true, 3
rounds, ratio, value = 5, 0.25, 0.25
tick()
previousTimer()
assert(layers.label.text=="5/20" and not layers.label.removed and hintVisibility==3)

-- When the end hook is unavailable, the native count and fill can still agree.
showing, visibility = false, 1
rounds, ratio, value = 6, 0.3, 0.3
tick()
assert(layers.label.text=="6/20" and math.abs(layers.empty.fill-0.7)<1e-9)
hideFinal()
assert(layers.label.removed and visibility==1)
showing, visibility = true, 3
rounds, ratio, value = 29, 29/30, 29/30
function widget:GetShownOperation() return {} end
tick()
assert(layers.label.text=="29/30")
showing, visibility = false, 1
rounds, ratio, value = 0, 0, 0
function widget:GetShownOperation()
    return {MagRoundsAtStart=0, RoundsDone=30, EndReason=2}
end
tick()
assert(layers.label.text=="30/30" and layers.empty.fill==0)
hideFinal()
assert(layers.label.removed and visibility==1)
-- The game may remove the label or fill while the HUD is still showing.
local expired = function() return false end
function widget:GetShownOperation() return {MagIdentifier={ItemDefinition=definition}} end
showing, visibility = true, 3
rounds, ratio, value = 4, 0.2, 0.2
tick()
local oldLabel = layers.label
oldLabel.IsValid, oldLabel.SetText = expired, function() error("expired label used") end
rounds, ratio, value = 5, 0.25, 0.25
tick()
assert(layers.label~=oldLabel and layers.label.text=="5/20")
local oldEmpty = layers.empty
oldEmpty.IsValid = expired
rounds, ratio, value = 6, 0.3, 0.3
tick()
assert(layers.empty~=oldEmpty and layers.label.text=="6/20" and opacity==0)
-- The round progress reveals the capacity while the first round is still moving.
function widget:GetShownOperation() return {} end
for _, capacity in ipairs({15,30,100}) do
    for _, case in ipairs({{0,1},{1,1},{capacity-1,-1}}) do
        local start, direction = case[1], case[2]
        showing=false
        tick()
        if hideFinal then hideFinal() end
        showing, visibility = true, 3
        local progress = 0
        function widget:GetRoundProgress() return progress end
        local function sample(p)
            progress, rounds = p, start
            ratio = (start+direction*p)/capacity
            value = ratio
            tick()
        end
        sample(0.137)
        assert(layers.label.text==start.."/–")
        sample(0.262)
        assert(layers.label.text==start.."/"..capacity, layers.label.text)
        sample(0.7)
        assert(layers.label.text==start.."/"..capacity)
    end
end
-- An unrelated progress value must not produce a capacity.
showing=false
tick()
if hideFinal then hideFinal() end
showing, visibility = true, 3
for i=1,8 do
    local p = i/9
    function widget:GetRoundProgress() return (p*0.37+0.2)%1 end
    rounds, ratio = 3, (3+p)/30
    value = ratio
    tick()
    assert(layers.label.text=="3/–", layers.label.text)
end
print("Raid loading HUD count, direction and final round OK")
