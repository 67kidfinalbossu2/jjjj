-- Mode definitions and device-local selection. Features are loaded by the selected entry only.
local Modes={}
Modes.List={
 {Id='pvp',Name='PvP',Icon='snowflake',Image='Rain',Description='Winter Soul combat and utilities.'},
 {Id='kit',Name='Kit Bounty',Icon='crosshair',Image='HomePortrait',Description='Kitsune hunting and boat extraction.'},
 {Id='gravity',Name='Gravity Bounty',Icon='orbit',Image='Night',Description='Gravity travel and hunting.'},
 {Id='fragments',Name='Fragments',Icon='sparkles',Image='Room',Description='Tiki fragment farming.'},
 {Id='dungeons',Name='Dungeons',Icon='door-open',Image='HomePortrait',Description='Dungeon automation.'},
 {Id='hop',Name='Hop Server',Icon='globe',Image='Night',Description='Search recent event reports.'},
 {Id='farm',Name='Farm',Icon='leaf',Image='Room',Description='Quest and NPC farming.'},
}
Modes.ById={};for _,mode in ipairs(Modes.List)do Modes.ById[mode.Id]=mode end
local common={Home=true,Config=true,Themes=true}
local modePages={pvp={HUD=true,Keybinds=true},kit={AutoBounty=true,Players=true,FFlags=true},gravity={AutoBountyGravity=true,Players=true,FFlags=true},fragments={TikiKaitun=true,FFlags=true},dungeons={Dungeon=true,FFlags=true},farm={Farm=true,TikiKaitun=true,Dungeon=true,FFlags=true,Teleport=true,HopServer=true},hop={HopServer=true}}
local isolated={AutoBounty=true,AutoBountyGravity=true,TikiKaitun=true,Dungeon=true,Farm=true,HopServer=true}
function Modes.Catalog(catalog,id,secondary)
 assert(Modes.ById[id]and not Modes.ById[id].Soon,'Unavailable Winter Soul mode')
 assert(not secondary or(Modes.ById[secondary]and secondary~=id),'Unavailable second mode')
 local out={}
 for _,tab in ipairs(catalog)do
  local farmPage=tab.Id:match('^Farm')~=nil
  local include=((id=='farm'or secondary=='farm')and farmPage)or common[tab.Id]or((id=='pvp'or secondary=='pvp')and not isolated[tab.Id]and not farmPage)or(modePages[id]and modePages[id][tab.Id])or(modePages[secondary]and modePages[secondary][tab.Id])
  if tab.Id=='HUD'or tab.Id=='Keybinds'then include=id=='pvp'or secondary=='pvp'end
  if include then
   local copy=table.clone(tab);copy.Controls={}
   for _,control in ipairs(tab.Controls)do copy.Controls[#copy.Controls+1]=table.clone(control)end
   out[#out+1]=copy
  end
 end
 local farmOrder={'Home','Farm','FarmCombat','FarmMaterials','FarmBosses','FarmMastery','FarmRaids','FarmSea','FarmFruits','FarmStyles','FarmStats','FarmQuests','FarmInventory','FarmActivity','Teleport','HopServer','FFlags','TikiKaitun','Dungeon','Config','Themes'}
 if id=='farm'then local priority={};for i,name in ipairs(farmOrder)do priority[name]=i end;table.sort(out,function(a,b)return(priority[a.Id]or 17.5)<(priority[b.Id]or 17.5)end)end
 return out
end
function Modes.Selection(env,session,player,http,gameId)
 local api={};local path='WinterSoul-mode-'..player.UserId..'-'..tostring(gameId)..'.json'
 local function valid(id)return type(id)=='string'and Modes.ById[id]and not Modes.ById[id].Soon end
 function api.Read()
  if valid(session.WinterSoulSelectedMode)then local secondary=session.WinterSoulSecondaryMode;return session.WinterSoulSelectedMode,valid(secondary)and secondary~=session.WinterSoulSelectedMode and secondary or nil end
  if type(env.readfile)~='function'then return end
  local ok,data=pcall(function()local raw=env.readfile(path);assert(#raw<4096);return http:JSONDecode(raw)end)
  if ok and type(data)=='table'and (data.Version==1 or data.Version==2)and data.UserId==player.UserId and data.GameId==gameId and valid(data.Mode)then return data.Mode,valid(data.Secondary)and data.Secondary~=data.Mode and data.Secondary or nil end
 end
 function api.Save(id,secondary)
  assert(valid(id),'Choose an available Winter Soul mode')
  assert(secondary==nil or(valid(secondary)and secondary~=id),'Choose a different secondary mode')
  session.WinterSoulSelectedMode=id;session.WinterSoulSecondaryMode=secondary
  if type(env.writefile)~='function'then return false,'Selection is remembered for this session; file saving is unavailable.'end
  local raw=http:JSONEncode({Version=2,UserId=player.UserId,GameId=gameId,Mode=id,Secondary=secondary})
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
 local primary,secondary=selection.Read()
 local function includes(id)return primary==id or secondary==id or(primary=='farm'or secondary=='farm')and(id=='fragments'or id=='dungeons')end
 if(session.WinterSoulResumeGravityBounty and includes('gravity'))or(session.WinterSoulResumeBounty and includes('kit'))or(session.WinterSoulResumeTiki and includes('fragments'))then return primary,secondary end
 if session.WinterSoulResumeGravityBounty then return'gravity'end
 if session.WinterSoulResumeBounty then return'kit'end
 if session.WinterSoulResumeTiki then return'fragments'end
 return primary,secondary
end
return Modes
