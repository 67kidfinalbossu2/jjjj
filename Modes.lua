-- Mode definitions and device-local selection. Features are loaded by the selected entry only.
local Modes={}
Modes.List={
 {Id='pvp',Name='PvP',Icon='snowflake',Image='Rain',Description='Winter Soul combat and utilities.'},
 {Id='kit',Name='Kit Bounty',Icon='crosshair',Image='HomePortrait',Description='Kitsune hunting and boat extraction.'},
 {Id='gravity',Name='Gravity Bounty',Icon='orbit',Image='Night',Description='Gravity travel and hunting.'},
 {Id='fragments',Name='Fragments',Icon='sparkles',Image='Room',Description='Tiki fragment farming.'},
 {Id='hvh',Name='HVH',Icon='swords',Image='Night',Description='Interface only. Features will be added later.'},
 {Id='dungeons',Name='Dungeons',Icon='door-open',Image='HomePortrait',Description='Dungeon automation.'},
 {Id='farm',Name='Farm',Icon='leaf',Image='Room',Description='Coming soon.',Soon=true},
}
Modes.ById={};for _,mode in ipairs(Modes.List)do Modes.ById[mode.Id]=mode end
local common={Home=true,Config=true,Themes=true,HUD=true}
local modePages={kit={AutoBounty=true,Players=true,FFlags=true,Keybinds=true},gravity={AutoBountyGravity=true,Players=true,FFlags=true,Keybinds=true},fragments={TikiKaitun=true,FFlags=true},dungeons={Dungeon=true,FFlags=true},hvh={}}
local isolated={AutoBounty=true,AutoBountyGravity=true,TikiKaitun=true,Dungeon=true}
function Modes.Catalog(catalog,id)
 assert(Modes.ById[id]and not Modes.ById[id].Soon,'Unavailable Winter Soul mode')
 local out={}
 for _,tab in ipairs(catalog)do
  local include=(common[tab.Id]and not(id=='hvh'and tab.Id=='HUD'))or(id=='pvp'and not isolated[tab.Id])or(modePages[id]and modePages[id][tab.Id])
  if include then
   local copy=table.clone(tab);copy.Controls={}
   for _,control in ipairs(tab.Controls)do copy.Controls[#copy.Controls+1]=table.clone(control)end
   out[#out+1]=copy
  end
 end
 return out
end
function Modes.Selection(env,session,player,http,gameId)
 local api={};local path='WinterSoul-mode-'..player.UserId..'-'..tostring(gameId)..'.json'
 local function valid(id)return type(id)=='string'and Modes.ById[id]and not Modes.ById[id].Soon end
 function api.Read()
  if valid(session.WinterSoulSelectedMode)then return session.WinterSoulSelectedMode end
  if type(env.readfile)~='function'then return end
  local ok,data=pcall(function()local raw=env.readfile(path);assert(#raw<4096);return http:JSONDecode(raw)end)
  if ok and type(data)=='table'and data.Version==1 and data.UserId==player.UserId and data.GameId==gameId and valid(data.Mode)then return data.Mode end
 end
 function api.Save(id)
  assert(valid(id),'Choose an available Winter Soul mode')
  session.WinterSoulSelectedMode=id
  if type(env.writefile)~='function'then return false,'Selection is remembered for this session; file saving is unavailable.'end
  local raw=http:JSONEncode({Version=1,UserId=player.UserId,GameId=gameId,Mode=id})
  local ok,why=pcall(function()env.writefile(path,raw);if type(env.readfile)=='function'then assert(env.readfile(path)==raw,'Selection read-back failed')end end)
  return ok,ok and'Selection saved.'or tostring(why)
 end
 return api
end
function Modes.Resolve(selection,session,config)
 if session.WinterSoulShowModePicker then session.WinterSoulShowModePicker=nil;return end
 local direct=session.WinterSoulLaunchMode;session.WinterSoulLaunchMode=nil
 if direct and Modes.ById[direct]and not Modes.ById[direct].Soon then return direct end
 if config.Mode and Modes.ById[config.Mode]and not Modes.ById[config.Mode].Soon then return config.Mode end
 if session.WinterSoulResumeGravityBounty then return'gravity'end
 if session.WinterSoulResumeBounty then return'kit'end
 if session.WinterSoulResumeTiki then return'fragments'end
 return selection.Read()
end
return Modes
