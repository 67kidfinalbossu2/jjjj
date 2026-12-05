local session=(getgenv and getgenv())or _G
local function restoreGravity(window)
    if not session.WinterSoulResumeGravityBounty then return end
    if session.WinterSoulResumeGravityConfig or session.WinterSoulResumeGravityStats then
        window.MonodyRuntime:RestoreGravityResume(session.WinterSoulResumeGravityConfig,session.WinterSoulResumeGravityStats)
        session.WinterSoulResumeGravityConfig=nil;session.WinterSoulResumeGravityStats=nil
    end
end
local prior=session.WinterSoulActiveWindow
if session.WinterSoulBooting then return prior end
if prior and not prior.Destroyed then
    local resumes={WinterSoulResumeTiki='Tiki Kaitun',WinterSoulResumeBounty='Auto bounty',WinterSoulResumeGravityBounty='Gravity bounty'}
    local queued=false
    for flag,name in pairs(resumes)do
        if session[flag]then queued=true;if prior.ConfigReady then if flag=='WinterSoulResumeGravityBounty'then restoreGravity(prior)end;session[flag]=nil;local control=prior:ResolveControl(name);if control then control:Set(true)end end end
    end
    if queued then return prior end
    prior:Destroy()
end
session.WinterSoulBooting=true
local booted,result=pcall(function()
-- Winter Soul — by Darling. Runtime sources are pinned to one reviewed release.
local release = "2fc8cf22882cc81ceeee7c595e4457e89ec8c49d"
local base = "https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/" .. release .. "/"
local config = (getgenv and getgenv().WinterSoulConfig) or {}
assert(type(loadstring) == "function", "Winter Soul requires loadstring support.")
local sources = {}
local function fetch(path)
    local lastError
    for attempt=1,3 do
        local ok, body = pcall(function() return game:HttpGet(base .. path) end)
        if ok and type(body)=="string" and #body>0 then return body end
        lastError=ok and "Empty response" or tostring(body)
        if attempt<3 then task.wait(.2*attempt) end
    end
    error("Winter Soul download failed: " .. path .. " (3 attempts). " .. tostring(lastError):sub(1,180),0)
end
local function read(path)
    path = path:gsub("^WinterSoul/", "")
    assert(not path:find("..", 1, true) and path:match("^[%w_/-]+%.lua$"), "Invalid Winter Soul source path")
    if not sources[path] then sources[path] = fetch(path) end
    return sources[path]
end
local function load(path)
    local fn, err = loadstring(read(path), "WinterSoul/" .. path)
    assert(fn, err)
    return fn()
end
local images = {}
for key, value in pairs(config.Images or {}) do images[key] = value end
local getAsset = getcustomasset or getsynasset
local cache = "WinterSoulImages_" .. release:sub(1, 12)
local function image(file)
    assert(type(getAsset) == "function" and type(writefile) == "function" and type(isfile) == "function"
        and type(makefolder) == "function" and type(isfolder) == "function",
        "Winter Soul needs local image support, or WinterSoulConfig.Images with Rain, Room and Night asset IDs.")
    if not isfolder(cache) then makefolder(cache) end
    local path = cache .. "/" .. file
    if not isfile(path) then
        local body = fetch("assets/" .. file)
        assert(body:sub(1, 8) == "\137PNG\r\n\26\n", "Invalid Winter Soul image: " .. file)
        writefile(path, body)
    end
    return getAsset(path)
end
for key, file in pairs({Rain = "rain.png", Room = "room.png", Night = "night.png"}) do
    if not images[key] then images[key] = image(file) end
end
if not images.HomePortrait then
    if type(getAsset)=="function" and type(writefile)=="function" and type(isfile)=="function" and type(makefolder)=="function" and type(isfolder)=="function" then
        images.HomePortrait=image("home-portrait.png")
    else images.HomePortrait=images.Room end
end
if not images.Snowflake and type(getAsset)=="function" and type(writefile)=="function" and type(isfile)=="function" and type(makefolder)=="function" and type(isfolder)=="function" then
    images.Snowflake=image("snowflake-icon.png")
end
local Soul = load("WinterSoul.lua")
local catalog = load("MonodyCatalog.lua")
local create = load("Monody.lua")
local createRuntime = load("MonodyRuntime.lua")
local window = create(Soul, images, catalog, function(window)
    return createRuntime(window, {Folder = "WinterSoul", Read = read, StartupFactory=load("Startup.lua"), FruitFactory=load("FruitPreferences.lua"), Asset = function(file) if file=="companion-winter.png" and images.Companion then return images.Companion end; return image(file) end})
end, {Preview = false,IntroFactory=config.CinematicIntro~=false and load("modules/ui/entrance.lua")or nil,IntroPack=function()return fetch("assets/intro/winter-intro.bin")end})

window.Release=release:sub(1,12)
local global=(getgenv and getgenv())or _G
window.MonodyRuntime:PrepareStartup(global)
local migrate=window.Options.MigrateConfig
window.Options.MigrateConfig=function(saved)
    migrate(saved)
    -- A hop snapshot is newer than the general profile; restore it before enabling this mode.
    if global.WinterSoulResumeGravityBounty or global.WinterSoulResumeBounty then
        saved.Flags['AutoBountyGravity/Gravity bounty']=nil;saved.Flags['AutoBounty/Auto bounty']=nil
    end
end
window:EnableAutoConfig(function()
if window.MonodyRuntime then
 window.MonodyRuntime:RestoreKeybinds()
 local ok,why=pcall(window.MonodyRuntime.RestoreFruitPreferences,window.MonodyRuntime)
 if not ok then window:Notify('Visual fruits',tostring(why):sub(1,150))end
end
if global.WinterSoulResumeBountyTeam then window.MonodyRuntime.Globals.WinterSoulKitInitialTeam=global.WinterSoulResumeBountyTeam;global.WinterSoulResumeBountyTeam=nil end
for flag,name in pairs({WinterSoulResumeTiki='Tiki Kaitun',WinterSoulResumeBounty='Auto bounty',WinterSoulResumeGravityBounty='Gravity bounty'})do
 if global[flag] then if flag=='WinterSoulResumeGravityBounty'then restoreGravity(window)end;global[flag]=nil;local control=window:ResolveControl(name);if control then control:Set(true)end end
end
end)
return window

end)
session.WinterSoulBooting=nil
if not booted then error(result,0)end
session.WinterSoulActiveWindow=result
result:AddCleanup(function()if session.WinterSoulActiveWindow==result then session.WinterSoulActiveWindow=nil end end)
return result
