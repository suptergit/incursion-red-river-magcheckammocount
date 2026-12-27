local update, created
local function noop() end
local function valid() return true end
local function slot()
    return {SetPadding=noop,SetSize=noop,SetHorizontalAlignment=noop,SetVerticalAlignment=noop}
end
local parent={IsValid=valid,children={}}
function parent:GetChildIndex(w)
    for i,child in ipairs(self.children) do if child==w then return i-1 end end
    return -1
end
function parent:GetChildrenCount() return #self.children end
function parent:GetChildAt(i) return self.children[i+1] end
function parent:RemoveChild(w) table.remove(self.children,self:GetChildIndex(w)+1) end
function parent:AddChild(w)
    table.insert(self.children,w)
    w.Slot=slot()
    return w.Slot
end
local stamina={IsValid=valid, GetParent=function() return parent end, GetClass=noop,
    W_IRR_Setting_Switcher={SwitchersSetup={{ButtonType=1}}},
    TypeSwitcher={GetActiveWidgetIndex=function() return 0 end}}
local grenade={}
local following={}
for _,w in ipairs({stamina,following}) do parent:AddChild(w) end
local panel={IsValid=valid,GetFullName=function() return "Panel" end,GetAddress=function() return 1 end,
    ToggleStaminaAndHealth=stamina,GetOwningPlayer=function() return {IsValid=valid} end}
function LoopInGameThreadAfterFrames(_,cb) update=cb end
function NotifyOnNewObject() end
function FindAllOf() return {panel} end
function FName(s) return s end
function FText(s) return s end
function StaticFindObject()
    return {IsValid=valid,Create=function()
        local switcher={IsValid=valid,SetupSwitchers=noop,
            SetSwitcherIndex=function(self,i) self.index=i end,
            GetActiveSwitcherIndex=function(self) return self.index end}
        created={IsValid=valid,LabelText={SetText=noop},W_IRR_Setting_Switcher=switcher,
            TypeSwitcher={SetActiveWidgetIndex=noop}}
        return created
    end}
end
local function checkOrder(expected)
    assert(#expected==#parent.children)
    for i,w in ipairs(expected) do assert(parent.children[i]==w) end
end
local isEnabled=dofile("Scripts/settings.lua")("/nonexistent/ImmersiveTest/Scripts/",{},error)
assert(isEnabled())
update()
local switcher=created.W_IRR_Setting_Switcher
assert(switcher.SwitchersSetup[1].Text=="On" and switcher.SwitchersSetup[1].ID=="on")
assert(switcher.SwitchersSetup[2].Text=="Off" and switcher.SwitchersSetup[2].ID=="off")
assert(switcher.DefaultIndex==0 and switcher:GetActiveSwitcherIndex()==0)
checkOrder({stamina,created,following})
grenade.Slot=slot()
table.insert(parent.children,2,grenade)
update()
checkOrder({stamina,created,grenade,following})
update()
checkOrder({stamina,created,grenade,following})
print("Gameplay menu order OK")

local tmp = os.tmpname()
assert(os.remove(tmp))
assert(os.execute("mkdir -p '" .. tmp .. "/Scripts'"))
for _, value in ipairs({"off","on","invalid"}) do
    local output = assert(io.open(tmp .. "/settings.ini","w"))
    assert(output:write("immersive_mag=",value,"\n"))
    assert(output:close())
    local state=dofile("Scripts/settings.lua")(tmp .. "/Scripts/",{},function(message)
        assert(message=="Immersive Mag on" or message=="Immersive Mag off",message)
    end)
    local expected = value~="off"
    assert(state()==expected)
    update()
    local loadedSwitcher=created.W_IRR_Setting_Switcher
    assert(loadedSwitcher:GetActiveSwitcherIndex()==(expected and 0 or 1))
    loadedSwitcher:SetSwitcherIndex(expected and 1 or 0)
    update()
    assert(state()~=expected)
    local prefs=assert(io.open(tmp .. "/settings.ini","r"))
    assert(prefs:read("*l") == (expected and "immersive_mag=off" or "immersive_mag=on"))
    prefs:close()
end
assert(os.remove(tmp .. "/settings.ini"))
assert(os.remove(tmp .. "/Scripts"))
assert(os.remove(tmp))
print("Immersive Mag defaults and saved preferences OK")

-- A failing row must not be created again on every update.
local attempts, messages = 0, 0
function StaticFindObject()
    return {IsValid=valid,Create=function() attempts=attempts+1; error("row failed") end}
end
dofile("Scripts/settings.lua")("/nonexistent/ImmersiveTest/Scripts/",{},function() messages=messages+1 end)
for _=1,3 do update() end
assert(attempts==1 and messages==1)
print("Failed menu row is not retried OK")
