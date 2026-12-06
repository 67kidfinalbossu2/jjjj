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
local function read(path)return readfile(folder..'/'..path)end
local function load(path)local fn,why=loadstring(read(path),'WinterSoul/'..path);assert(fn,why);return fn()end
return load('App.lua')({Load=load,Read=function(path)return readfile(path)end,Fetch=read,Soul=Soul,Images=images,Config=config,Release='local-workspace',Session=(getgenv and getgenv())or _G,
 Asset=function(file)assert(getAsset,'Enable local asset support.');return getAsset(folder..'/assets/'..file)end})
