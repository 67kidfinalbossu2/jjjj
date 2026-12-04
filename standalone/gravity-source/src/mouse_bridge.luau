-- Adapt only the game's native Mouse table, keeping original writes/restoration.
return function(mouse)
    if type(mouse) ~= 'table' then return nil, 'Native Mouse module unavailable' end
    local prior = getmetatable(mouse)
    if prior ~= nil and type(prior) ~= 'table' then return nil, 'Native Mouse metatable is protected' end
    local stored = {Hit = rawget(mouse, 'Hit'), Target = rawget(mouse, 'Target')}
    local meta = table.clone(prior or {})
    local part, hit
    local function original(t, k)
        if stored[k] ~= nil then return stored[k] end
        local index = prior and prior.__index
        if type(index) == 'function' then return index(t, k) end
        return type(index) == 'table' and index[k] or nil
    end
    meta.__index = function(t, k)
        if k == 'Hit' then return hit or original(t, k) end
        if k == 'Target' then return part or original(t, k) end
        local index = prior and prior.__index
        if type(index) == 'function' then return index(t, k) end
        return type(index) == 'table' and index[k] or nil
    end
    meta.__newindex = function(t, k, v)
        if k == 'Hit' or k == 'Target' then stored[k] = v; return end
        local index = prior and prior.__newindex
        if type(index) == 'function' then index(t, k, v)
        elseif type(index) == 'table' then index[k] = v else rawset(t, k, v) end
    end
    local ok, why = pcall(function()
        setmetatable(mouse, meta)
        rawset(mouse, 'Hit', nil); rawset(mouse, 'Target', nil)
    end)
    if not ok then return nil, tostring(why) end
    return {
        Set = function(_, nextPart, nextHit) part, hit = nextPart, nextHit end,
        Destroy = function()
            part, hit = nil, nil
            if getmetatable(mouse) ~= meta then return end
            setmetatable(mouse, prior)
            rawset(mouse, 'Hit', stored.Hit); rawset(mouse, 'Target', stored.Target)
        end,
    }
end
