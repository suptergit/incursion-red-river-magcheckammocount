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
    end,function(message) assert(not message:find("unavailable",1,true),message) end)

notify(widget)
tick()
assert(next(layers)==nil and opacity==0.85)
enabled=true
tick()
assert(layers.fill.fill==1 and layers.empty.fill==0.7 and opacity==0)
value=0.8
tick()
assert(math.abs(layers.empty.fill-0.2)<1e-9 and changed==1)
tick()
assert(changed==1)
value=0.2
tick()
assert(layers.empty.fill==0.8 and changed==2)
value=0
tick()
assert(layers.empty.fill==1)
enabled=false
tick()
assert(opacity==0.85 and layers.fill.removed and layers.empty.removed)
print("Raid loading HUD simulation OK")
