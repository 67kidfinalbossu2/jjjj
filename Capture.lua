-- Lightweight legacy UI records used only while collecting callback closures.
-- They are never parented to Roblox and allocate no renderable Instances.
local Capture={}
local methods={}
local function signal()
    local listeners={};local result={_CaptureSignal=true}
    function result:Connect(fn)
        local connection={Connected=true}
        function connection:Disconnect() self.Connected=false end
        listeners[#listeners+1]={connection,fn};return connection
    end
    function result:Fire(...) for _,entry in ipairs(listeners) do if entry[1].Connected then entry[2](...) end end end
    function result:Once(fn) local c;c=self:Connect(function(...) c:Disconnect();fn(...) end);return c end
    return result
end
function methods:GetChildren() return table.clone(self._children) end
function methods:GetDescendants()
    local out={};local function visit(o) for _,c in ipairs(o._children) do out[#out+1]=c;visit(c) end end;visit(self);return out
end
function methods:FindFirstChild(name,recursive)
    for _,c in ipairs(recursive and self:GetDescendants() or self._children) do if c.Name==name then return c end end
end
methods.WaitForChild=methods.FindFirstChild
function methods:FindFirstChildOfClass(class) for _,c in ipairs(self._children) do if c:IsA(class) then return c end end end
function methods:IsA(class)
    return self.ClassName==class or class=='Instance' or class=='GuiObject' or (class=='GuiButton' and (self.ClassName=='TextButton' or self.ClassName=='ImageButton'))
end
function methods:GetPropertyChangedSignal(key) self._events[key]=self._events[key] or signal();return self._events[key] end
function methods:SetAttribute(key,value) self._attributes[key]=value end
function methods:GetAttribute(key) return self._attributes[key] end
function methods:Destroy()
    self.Parent=nil;self._destroyed=true
    for _,c in ipairs(self:GetChildren()) do c:Destroy() end
    for _,event in pairs(self._events) do event:Fire() end
end
function methods:ClearAllChildren() for _,c in ipairs(self:GetChildren()) do c:Destroy() end end
function methods:GetFullName() return self.Name end
local events={Activated=true,MouseButton1Click=true,InputBegan=true,InputChanged=true,InputEnded=true,MouseEnter=true,MouseLeave=true,FocusLost=true,Focused=true,Changed=true}
function Capture.new(class,parent)
    local item=setmetatable({_props={ClassName=class,Name=class},_children={},_events={},_attributes={}},{
        __index=function(o,key)
            if methods[key] then return methods[key] end
            if o._props[key]~=nil then return o._props[key] end
            if events[key] then o._events[key]=o._events[key] or signal();return o._events[key] end
            if key=='AbsoluteSize' then return Vector2.new(640,480) end
            if key=='AbsolutePosition' or key=='AbsoluteContentSize' or key=='CanvasPosition' or key=='TextBounds' then return Vector2.zero end
            if key=='Text' then return '' end
            if key=='Visible' then return true end
            return methods.FindFirstChild(o,key)
        end,
        __newindex=function(o,key,value)
            if key=='Parent' then
                local previous=o._props.Parent
                if previous and previous._children then local index=table.find(previous._children,o);if index then table.remove(previous._children,index) end end
                if value and value._children then value._children[#value._children+1]=o end
            end
            o._props[key]=value
        end,
    })
    item.Parent=parent;return item
end
return Capture
