-- Ownership for imported features. No update loop and no automatic feature startup.
local Scope={};Scope.__index=Scope
local hiddenGuis=setmetatable({},{__mode="k"})
function Scope.new()
    local self=setmetatable({Connections={},Threads={},Objects={},Drawings={},Hooks={},ThreadByRef=setmetatable({},{__mode="k"}),Tweens={},Bound={},Destroyed=false},Scope)
    local tasks={wait=task.wait}
    tasks.cancel=function(thread)
        local token=self.ThreadByRef[thread];if token then self.Threads[token]=nil;self.ThreadByRef[thread]=nil end
        return task.cancel(thread)
    end
    local function schedule(mode,delay,fn,...)
        if self.Destroyed then return nil end
        local args=table.pack(...);local token={};self.Threads[token]=true
        local function run()
            if not self.Destroyed then
                local ok,err=pcall(fn,table.unpack(args,1,args.n));if not ok and not self.Destroyed then if self.OnError then pcall(self.OnError,err)end;warn('[Winter Soul feature] '..tostring(err)) end
            end
            self.Threads[token]=nil;if token.Thread then self.ThreadByRef[token.Thread]=nil end
        end
        if mode=='spawn' then token.Thread=task.spawn(run)
        elseif mode=='defer' then token.Thread=task.defer(run)
        else token.Thread=task.delay(delay,run) end
        if self.Threads[token] then self.ThreadByRef[token.Thread]=token end
        return token.Thread
    end
    tasks.spawn=function(fn,...) return schedule('spawn',0,fn,...) end
    tasks.defer=function(fn,...) return schedule('defer',0,fn,...) end
    tasks.delay=function(n,fn,...) return schedule('delay',n,fn,...) end
    self.Task=tasks
    self.TweenService={Create=function(_,object,info,properties)
        local t=game:GetService("TweenService"):Create(object,info,properties);self.Tweens[t]=true
        t.Completed:Once(function() self.Tweens[t]=nil end);return t
    end}
    return self
end
function Scope:Connect(signal,callback)
    assert(not self.Destroyed,'Feature has been destroyed')
    self.ConnectionAdds=(self.ConnectionAdds or 0)+1
    if self.ConnectionAdds%64==0 then for i=#self.Connections,1,-1 do if not self.Connections[i].Connected then table.remove(self.Connections,i) end end end
    local c=signal:Connect(function(...) if not self.Destroyed then return callback(...) end end)
    self.Connections[#self.Connections+1]=c;return c
end
function Scope:New(class,parent)
    assert(not self.Destroyed,'Feature has been destroyed')
    local object=Instance.new(class);if object:IsA("GuiObject")or class=="ScreenGui"then object.AutoLocalize=false end;object:SetAttribute("WinterSoulOwned",true);self.Objects[object]=true
    if class=='ScreenGui'and self.HideFirstScreen then object.Enabled=false;self.HideFirstScreen=false end
    object.Destroying:Once(function() self.Objects[object]=nil end)
    if parent then object.Parent=parent end
    return object
end
function Scope:BindToRenderStep(name,priority,callback)
    self.Bound[name]=true
    game:GetService("RunService"):BindToRenderStep(name,priority,function(...) if not self.Destroyed then callback(...) end end)
end
function Scope:UnbindFromRenderStep(name)
    self.Bound[name]=nil;game:GetService("RunService"):UnbindFromRenderStep(name)
end
function Scope:HideGui(gui)
    if self.Destroyed or gui.Name=='WinterSoul'or gui:GetAttribute('WinterSoulOwned')then return end
    local record=hiddenGuis[gui]
    if not record then record={Enabled=gui.Enabled,Owners={}};hiddenGuis[gui]=record end
    record.Owners[self]=true;self.HiddenGuis=self.HiddenGuis or {};self.HiddenGuis[gui]=true
    gui.Enabled=false
end
function Scope:ShowGui(gui)
    local record=hiddenGuis[gui]
    if not record or not record.Owners[self]then return end
    record.Owners[self]=nil
    if self.HiddenGuis then self.HiddenGuis[gui]=nil end
    if not next(record.Owners)then hiddenGuis[gui]=nil;pcall(function()gui.Enabled=record.Enabled end)end
end
function Scope:ReleaseGuis()
    for gui in pairs(self.HiddenGuis or{})do self:ShowGui(gui)end
end
function Scope:Destroy()
    if self.Destroyed then return end;self.Destroyed=true
    for name in pairs(self.Bound) do pcall(function() game:GetService("RunService"):UnbindFromRenderStep(name) end) end
    for t in pairs(table.clone(self.Tweens)) do pcall(function() t:Cancel() end) end
    for _,c in ipairs(self.Connections) do pcall(function() c:Disconnect() end) end
    for token in pairs(self.Threads) do if token.Thread and token.Thread~=coroutine.running() then pcall(task.cancel,token.Thread) end end
    for object in pairs(self.Drawings) do pcall(function() if object.Remove then object:Remove() elseif object.Destroy then object:Destroy() end end) end
    for object in pairs(table.clone(self.Objects)) do pcall(function() object:Destroy() end) end
    for i=#self.Hooks,1,-1 do pcall(self.Hooks[i]) end
    self:ReleaseGuis()
    table.clear(self.Threads);table.clear(self.ThreadByRef);table.clear(self.Connections);table.clear(self.Objects);table.clear(self.Drawings);table.clear(self.Hooks);table.clear(self.Bound);table.clear(self.Tweens)
end
return Scope
