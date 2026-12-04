-- Equip before looking for tool-created values/remotes. Never dispatch a skill here.
return function(tool,humanoid,character,validate,active)
    if not tool or not tool.Parent then return false,'Gravity tool unavailable'end
    if not humanoid or humanoid.Health<=0 or humanoid.Sit then return false,'Living, unseated character required'end
    local level=tool:FindFirstChild('Level')
    if level and tonumber(level.Value)and tonumber(level.Value)<50 then return false,'Gravity mastery 50 is required'end
    local previous=character:FindFirstChildOfClass('Tool')
    local changed=tool.Parent~=character
    if changed then
        local ok,why=pcall(humanoid.EquipTool,humanoid,tool)
        if not ok then return false,'Could not equip Gravity: '..tostring(why)end
    end
    local deadline=os.clock()+(changed and 2 or 0)
    local ok,why
    repeat
        if active and not active()then ok,why=false,'Gravity preparation cancelled';break end
        if humanoid.Parent~=character or humanoid.Health<=0 or not tool.Parent then ok,why=false,'Character or tool changed during preparation';break end
        if tool.Parent~=character then ok,why=false,'Gravity must remain equipped during preparation';break end
        ok,why=validate(tool,humanoid)
        if ok then return true,why end
        if os.clock()>=deadline then break end
        task.wait(.05)
    until false
    if changed and previous and previous.Parent and tool.Parent==character and humanoid.Parent==character and humanoid.Health>0 then
        pcall(humanoid.EquipTool,humanoid,previous)
    end
    return false,why
end
