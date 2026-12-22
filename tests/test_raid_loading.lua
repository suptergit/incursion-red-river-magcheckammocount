local enabled, tick, notify = false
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
function FText(s) return s end
function widget:GetAddress() return 1 end
function widget:GetFullName() return "W_ShowMagLoading_C RaidHUD" end
function FName(s) return s end
function FindAllOf(name) assert(name=="W_ShowMagLoading_C");return {widget} end
function NotifyOnNewObject(_,fn) notify=fn end
function LoopInGameThreadAfterFrames(_,fn) tick=fn end
local texture={}
dofile("Scripts/raid_loading.lua")(function() return enabled end,
    function(obj,class) return obj==source and class=="Image" end,
    function(owner) assert(owner==widget);return texture end,
    function(record,key,gain,starting)
        assert(record.source==source and record.fillOrder==texture)
        local layer={gain=gain,fill=starting,IsValid=valid,RemoveFromParent=function(self) self.removed=true end}
        layers[key]=layer
        record[key]=layer
        record[key.."MID"]={SetScalarParameterValue=function(_,key,v)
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
assert(next(layers)==nil and opacity==0.85)
enabled=true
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
enabled=false
tick()
assert(opacity==0.85 and layers.fill.removed and layers.empty.removed and layers.background.removed and layers.label.removed)
print("Raid loading HUD count and direction OK")
