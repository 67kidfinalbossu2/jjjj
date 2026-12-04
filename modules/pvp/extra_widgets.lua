-- Shared Winter Soul floating controls; original Sanguine movement is retained.
local window=assert(WinterSoulWindow,'Winter Soul window is unavailable')
local LocalPlayer=game:GetService('Players').LocalPlayer
local Workspace=game:GetService('Workspace')
local widgets={};local API={}
local function doSanguineBoost()
    if not _G.DarlingX_SanguineBoost then return end
    pcall(function()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local cam = Workspace.CurrentCamera
        local dir = cam and cam.CFrame.LookVector or hrp.CFrame.LookVector
        local power = 400
        local duration = 0.9

        local att = Scope:New("Attachment", hrp)
        local lv = Scope:New("LinearVelocity", hrp)
        lv.MaxForce = math.huge
        lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
        lv.VectorVelocity = dir * power
        lv.Attachment0 = att

        task.delay(duration, function()
            if lv and lv.Parent then lv:Destroy() end
            if att and att.Parent then att:Destroy() end
        end)
    end)
end


local targets={SuperJump={'Super jump','Super Jump','Action'},Camlock={'Camlock','Camlock','Toggle'},DragonM1={'Dragon M1','Dragon Gun M1 [Ban Risk]','Toggle'},Sanguine={'Sanguine','Sanguine Boost','Action'},FruitFastAttack={'Fruit M1','Fruit Fast Attack','Toggle'},Macro={'Macro','Macro','Toggle'},KitOneShot={'Kitsune','Kit One Shot','Toggle'},AimLock={'Aim lock','Silent Aim Lock','Toggle'}}
for name,spec in pairs(targets)do
 API['Set'..name..'WidgetVisible']=function(value)
  local widget=widgets[name]
  if value and(not widget or widget.Destroyed)then
   local control=window:ResolveControl(spec[2])
   local callback
   if name=='SuperJump'then callback=function()RequireModule('modules/mobility/movement_engine.lua').DoSuperJump()end
   elseif name=='Sanguine'then callback=doSanguineBoost
   elseif name=='Camlock'then callback=function(value)
    local camlock=RequireModule('modules/pvp/camlock.lua')
    local acquired=camlock.SetActive(value)
    if value and not camlock.Active then
     if widgets.Camlock then widgets.Camlock:SetState(false)end
     window:Notify('Camlock','No living player is in range.')
    end
   end end
   local linkedControl=control;if callback then linkedControl=nil end
   widget=window:CreateWidget({Id=name,Label=spec[1],Type=spec[3],Control=linkedControl,Callback=callback});widgets[name]=widget
  end
  if widget and not widget.Destroyed then widget:SetVisible(value)end
 end
 API['Update'..name..'Visual']=function(value)local widget=widgets[name];if widget then if type(value)=='boolean'then widget:SetState(value)else widget:Refresh()end end end
end
API.UpdateFruitFastAttackVisual=API.UpdateFruitFastAttackVisual
API.DoSanguineBoost=doSanguineBoost
API.DoSuperJump=function()RequireModule('modules/mobility/movement_engine.lua').DoSuperJump()end
function API.Destroy()for _,widget in pairs(widgets)do widget:Destroy()end;table.clear(widgets)end
_G.DarlingX_ExtraWidgets=API
return API
