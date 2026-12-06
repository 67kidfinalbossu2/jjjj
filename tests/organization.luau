local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local Soul=rt:Run(fs.readFile('WinterSoul.lua'));local catalog=rt:Run(fs.readFile('MonodyCatalog.lua'))
local ids={};local byId={};for _,tab in ipairs(catalog)do ids[#ids+1]=tab.Id;byId[tab.Id]=tab end
assert(table.concat(ids,',')=='Home,OpStuff,Aimbot,Soru,Esp,PvP,AutoBounty,AutoBountyGravity,Macro,Players,Streaming,TikiKaitun,Dungeon,Farm,HopServer,Teleport,FFlags,Skins,Fruits,Shop,Visuals,WaifuAI,ScriptHub,Developers,Keybinds,HUD,Music,Config,Themes')
assert(byId.Players.Name=='Player List'and byId.Dungeon.Name=='Dungeons')
assert(#byId.Fruits.Controls==3 and byId.Fruits.Controls[1].Feature=='fruit_original')
local boatActions={};for _,c in ipairs(byId.PvP.Controls)do boatActions[c.Name]=true end
assert(not boatActions['Find and extract players']and boatActions['Start boat run']and not boatActions['Leviathan boat test']and not boatActions['Start Kit bounty + boat'])
local bountyBoat;for _,c in ipairs(byId.AutoBounty.Controls)do if c.Name=='Bounty boat'then bountyBoat=c end end;assert(bountyBoat and bountyBoat.Options[1]=='Dinghy')
for _,tab in ipairs(catalog)do for _,control in ipairs(tab.Controls)do
 assert(control.Feature~='fruit_visuals'and control.Key~='equip'and control.Key~='eat')
 if control.Name=='Custom Sky'or control.Name=='Sky Preset'or control.Name=='Buddha rainbow'or control.Name=='Delete Ghost Ship'then assert(tab.Id=='Visuals')end
 if control.Name=='Graphics profile'or control.Name=='Reduced effects'or control.Name=='No Animations'then assert(tab.Id=='FFlags')end
end end
local w=rt:Run(fs.readFile('Monody.lua'))(Soul,{Rain='rain',Room='room',Night='night'},catalog,nil,{Preview=true})
e.advance(3.2)
local legacy={Flags={['Skins/Buddha rainbow']=true,['FFlags/Custom Sky']=true,['FFlags/Sky Preset']='Winter',['Config/No Animations']=true},Pages={['Skins/Buddha rainbow']='Skins'}}
w.Options.MigrateConfig(legacy)
assert(legacy.Flags['Visuals/Buddha rainbow']and legacy.Flags['Visuals/Custom Sky']and legacy.Flags['Visuals/Sky Preset']=='Winter'and legacy.Flags['FFlags/No Animations'])
assert(legacy.Pages['Visuals/Buddha rainbow']=='Visuals')
w:SelectPage('Themes');local themes=Soul:GetThemes();assert(#themes==15)
for _,theme in ipairs(themes)do w:SetTheme(theme);assert(w.Theme==theme)end
w:SetTheme('Midnight');assert(w:SaveConfig());w:SetTheme('Light');assert(w:LoadConfig());assert(w.Theme=='Midnight','New palettes must survive config save/load')
assert(w.PageMap.Players==w.PageMap['Player List']and w.PageMap.Dungeon==w.PageMap.Dungeons)
w:Destroy();assert(rt:CountInputListeners()==0)
print('PASS requested tab order, single ESP, original-only fruit actions, visual/graphics ownership, migration and fifteen saved themes')
