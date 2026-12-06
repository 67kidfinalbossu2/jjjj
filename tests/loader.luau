local Runtime = require('./runtime')
local fs, luau = require('@lune/fs'), require('@lune/luau')
local rt = Runtime.new()
local downloads = {}
local introPack=fs.readFile('assets/intro/winter-intro.bin')
local source = fs.readFile('Loader.lua')
local release = assert(source:match('local release%s*=%s*"(%x+)"'))
rt.Env.getfenv = function() return rt.Env end
rt.Env.loadstring = function(source, name)
    return luau.load(source, {debugName = name, environment = rt.Env})
end
rt.Env.getcustomasset = function(path) assert(rt.Files[path]); return path end
rt.Env.game.HttpGet = function(_, url)
    local path = assert(url:match('/'..release..'/(.+)$'))
    downloads[path] = (downloads[path] or 0) + 1
    if path=='assets/intro/winter-intro.bin'then return introPack end
    return fs.readFile(path)
end
rt.Env._G.WinterSoulConfig={Mode='pvp'}
local w = rt:Run(source)
print("Startup UI instances:", w:GetDiagnostics().Instances)
assert(#w.Pages == 23 and w:GetDiagnostics().BuiltPages == 1)
assert(w.PageMap.Home.Body:FindFirstChild('HomePortrait',true).Image==w.Images.HomePortrait)
assert(w.Images.HomePortrait~=w.Images.Rain,'The new portrait must only replace the lower-right card')
assert(w.Cinematic and not w.Intro.Visible,'The supplied clip must be the default entrance')
for path in pairs(downloads) do
    assert((not path:match('^modules/')and not path:match('^factories/'))or path=='modules/ui/entrance.lua','Feature downloaded eagerly')
end
for _, file in ipairs({'rain.png', 'room.png', 'night.png', 'home-portrait.png', 'snowflake-icon.png'}) do assert(downloads['assets/' .. file] == 1) end
local wasReady=w.ConfigReady;w.ConfigReady=false;rt.Env._G.WinterSoulResumeTiki=true
assert(rt:Run(source)==w,'Competing queued callbacks must reuse the current window')
rt.Env._G.WinterSoulResumeTiki=nil;w.ConfigReady=wasReady
w:Destroy()
w = rt:Run(source)
for _, file in ipairs({'rain.png', 'room.png', 'night.png', 'home-portrait.png', 'snowflake-icon.png'}) do assert(downloads['assets/' .. file] == 1, 'Image cache missed') end
w:Destroy()
assert(rt:CountInputListeners() == 0)
-- Supplying Roblox asset IDs removes the local image/filesystem requirement.
rt.Env.getcustomasset = nil
local writefile=rt.Env.writefile
rt.Env.writefile = nil
rt.Env._G.WinterSoulConfig = {Images = {Rain = 'rbxassetid://1', Room = 'rbxassetid://2', Night = 'rbxassetid://3'}}
w = rt:Run(source)
assert(#w.Pages == 23)
rt.Env.writefile=writefile
w:Destroy()
w=rt:Run(source)
w:EnsurePage('Config')
local startup=w.FlagMap.StartupAnimation
assert(startup and startup:Get(),'Config must expose the startup animation preference')
startup:Set(false)
assert(not w.Cinematic and not w.Intro.Visible and w.Main.GroupTransparency==0)
assert(not w.ReducedMotion,'Disabling the entrance must preserve ordinary UI motion')
assert(w:SaveConfig())
local packRequests=downloads['assets/intro/winter-intro.bin']or 0
w:Destroy()
w=rt:Run(source)
assert(w.StartupAnimationEnabled==false and not w.Cinematic and not w.Intro.Visible,'The saved preference must prevent the very first frame, before auto-config/spawn')
assert((downloads['assets/intro/winter-intro.bin']or 0)==packRequests,'Disabled startup must not fetch the media pack')
w:EnsurePage('Config');assert(not w.FlagMap.StartupAnimation:Get())
w:ReplayEntrance();assert(not w.Cinematic,'Replay must respect the disabled preference')
w.FlagMap.StartupAnimation:Set(true)
w:ReplayEntrance();assert(w.Cinematic,'The entrance must work again after enabling it')
w:Destroy()
print('PASS remote loader startup, lazy sources, cached images, asset-ID fallback, saved startup-animation gate and cleanup')
