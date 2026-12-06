-- Farm's own pages; PvP and dedicated automation modes do not inherit this hub layout.
return function(catalog)
 local out={};for _,tab in ipairs(catalog)do local c=table.clone(tab);c.Controls=table.clone(tab.Controls);if c.Id=='Farm'then c.Name='Level Farm'end;out[#out+1]=c end
 local function control(kind,name,key,default,extra)
  local c={Kind=kind,Name=name,Feature='farm_hub',Key=key,Default=default,Section='General'}
  for k,v in pairs(extra or{})do c[k]=v end;return c
 end
 local function toggle(n,k)return control('Toggle',n,k,false)end
 local function button(n,k)return control('Button',n,k)end
 local function input(n,k,d)return control('Input',n,k,d or'',{Placeholder='Enter a name'})end
 local function choice(n,k,values)return control('Dropdown',n,k,nil,{Options=values,DefaultIndex=1})end
 local function slider(n,k,d,a,b,step)return control('Slider',n,k,d,{Min=a,Max=b,Increment=step or 1})end
 local function page(id,name,controls)
  for _,c in ipairs(controls)do c.Section=name end;out[#out+1]={Id=id,Name=name,Controls=controls}
 end
 page('FarmCombat','Combat',{
  {Kind='Dropdown',Name='Farm weapon',Feature='farm',Key='weapon',Options={'Melee','Sword','Blox Fruit','Gun'},Section='Weapons'},
  {Kind='Toggle',Name='Farm fruit fast attack',Feature='npc_aura',Key='farm_fruit',Default=false,Section='Weapons'},
  {Kind='Toggle',Name='Farm gun aura',Feature='npc_aura',Key='farm',Default=false,Section='Weapons'},
  {Kind='Toggle',Name='Guitar M1 route',Feature='npc_aura',Key='guitar',Default=true,Section='Weapons'},
  button('Combat diagnostics','combat_status'),
 })
 page('FarmMaterials','Materials',{
  choice('Material','material',{'Bones','Ectoplasm','Magma Ore','Leather','Scrap Metal','Angel Wings','Fish Tail','Radioactive Material','Vampire Fang','Mystic Droplet','Mini Tusk','Gunpowder','Demonic Wisp','Dragon Scale','Conjured Cocoa'}),toggle('Farm material','material_enabled'),button('Material inventory','materials_inventory'),
 })
 page('FarmBosses','Bosses',{
  choice('Boss','boss',{'Any boss'}),button('Refresh bosses','refresh_bosses'),toggle('Farm bosses','boss_enabled'),button('Boss status','boss_status'),
 })
 page('FarmMastery','Mastery',{
  choice('Mastery finisher','finisher',{'Blox Fruit','Gun'}),slider('Finisher health (%)','finish_health',25,5,90,5),toggle('Farm mastery','mastery_enabled'),button('Equipped mastery','mastery_status'),
 })
 page('FarmRaids','Raids',{
  choice('Raid','raid',{'Flame','Ice','Sand','Dark','Light','Magma','Quake','Buddha','Spider','Rumble','Phoenix','Dough'}),button('Buy raid chip','buy_chip'),button('Go to raid summon','raid_lobby'),button('Summon raid','summon_raid'),toggle('Clear raid islands','raid_enabled'),button('Raid status','raid_status'),
 })
 page('FarmSea','Sea Events',{
  choice('Sea NPC','sea_target',{'Terrorshark','Sea Beast','Shark','Piranha','Fish Crew Member'}),toggle('Farm sea NPCs','sea_enabled'),toggle('Farm elite hunters','elite_enabled'),button('Scan sea events','sea_status'),
 })
 page('FarmFruits','Fruit Tools',{
  button('Refresh fruit stock','fruit_stock'),input('Fruit storage name','fruit_name',''),button('Buy selected fruit with Beli','buy_fruit'),toggle('Auto store physical fruits','auto_store'),button('Store physical fruits now','store_fruits'),button('Stored fruits','stored_fruits'),
 })
 page('FarmStyles','Fighting Styles',{
  choice('Fighting style','style',{'Dark Step','Electric','Water Kung Fu','Superhuman','Death Step','Sharkman Karate','Electric Claw','Dragon Talon','Godhuman','Sanguine Art'}),button('Buy or equip style','buy_style'),button('Weapon mastery overview','mastery_status'),
 })
 page('FarmStats','Stats',{
  choice('Allocate stat','stat',{'Melee','Defense','Sword','Gun','Demon Fruit'}),slider('Points per request','stat_batch',3,1,100,1),toggle('Auto allocate stats','auto_stats'),button('Allocate once','allocate_once'),button('Refresh stats','stats_status'),
 })
 page('FarmQuests','Quest Progress',{
  button('Second Sea progress','second_progress'),button('Third Sea progress','third_progress'),button('Bartilo progress','bartilo_progress'),button('Citizen progress','citizen_progress'),button('Current quest','quest_status'),
 })
 page('FarmInventory','Inventory',{
  button('Refresh inventory','inventory'),button('Materials and counts','materials_inventory'),button('Refresh stored fruits','stored_fruits'),button('Equipped weapons','mastery_status'),button('Roll bones reward','bones_roll'),
 })
 page('FarmActivity','Activity', {button('Farm overview','overview'),button('Stop farming','stop')})
 return out
end
