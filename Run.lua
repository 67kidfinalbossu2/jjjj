-- Put the extracted WinterSoul folder in your runtime's filesystem workspace.
-- Then run: loadstring(readfile("WinterSoul/Run.lua"))()
local config=(getgenv and getgenv().WinterSoulConfig) or {}
local folder=config.Folder or "WinterSoul"
assert(type(readfile)=="function" and type(loadstring)=="function","Use the Studio setup in README.md when filesystem loading is unavailable.")
local getAsset=getcustomasset or getsynasset
local images=config.Images or {}
for key,file in pairs({Rain="rain.png",Room="room.png",Night="night.png"}) do
    if not images[key] then
        local path=folder.."/assets/"..file
        assert(type(getAsset)=="function","Provide Roblox image asset IDs through WinterSoulConfig.Images, or use a runtime with local image support.")
        if type(isfile)=="function" then assert(isfile(path),"Missing Winter Soul image: "..path) end
        images[key]=getAsset(path)
    end
end
if not images.HomePortrait and type(getAsset)=="function" then images.HomePortrait=getAsset(folder.."/assets/home-portrait.png")end
images.HomePortrait=images.HomePortrait or images.Room
if not images.Snowflake and type(getAsset)=="function"then images.Snowflake=getAsset(folder.."/assets/snowflake-icon.png")end
-- The avatar is resolved from LocalPlayer in Roblox. No username is hardcoded.
local Soul=loadstring(readfile(folder.."/WinterSoul.lua"),"WinterSoul")()
local catalog=loadstring(readfile(folder.."/MonodyCatalog.lua"),"MonodyCatalog")()
local create=loadstring(readfile(folder.."/Monody.lua"),"WinterSoulMonody")()
local createRuntime=loadstring(readfile(folder.."/MonodyRuntime.lua"),"WinterSoulRuntime")()
local window=create(Soul,images,catalog,function(w)
    return createRuntime(w,{Folder=folder,Asset=function(file) if file=="companion-winter.png" and images.Companion then return images.Companion end;assert(getAsset,"Supply WinterSoulConfig.Images.Companion or enable local image support.");return getAsset(folder.."/assets/"..file)end})
end,{Preview=false,IntroFactory=config.CinematicIntro~=false and loadstring(readfile(folder.."/modules/ui/entrance.lua"),"WinterSoulIntro")()or nil,IntroPack=function()return readfile(folder.."/assets/intro/winter-intro.bin")end})
window:EnableAutoConfig(function()if window.MonodyRuntime then
 window.MonodyRuntime:RestoreKeybinds()
 local ok,why=pcall(window.MonodyRuntime.RestoreFruitPreferences,window.MonodyRuntime)
 if not ok then window:Notify('Visual fruits',tostring(why):sub(1,150))end
end end)
return window
