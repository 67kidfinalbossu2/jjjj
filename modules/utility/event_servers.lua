-- Public event reports are JSON data, never downloaded/executed Lua.
local http=game:GetService('HttpService')
local categories={['Dropped fruits']='fruit',['Pirate raid']='pirate',Factory='factory',['Elite hunters']='elites',['Mirage island']='mirage',['Kitsune island']='kitsune',['Prehistoric island']='prehistoric',['Four-hour servers']='fourhours',['Legendary Sword Dealer']='legendarysword',['Full moon']='fullmoon',['Near full moon']='nearfullmoon',['Dough King']='doughking',Darkbeard='darkbeard'}
local allowed={};for _,id in pairs(categories)do allowed[id]=true end
local seas={[2753915549]=1,[85211729168715]=1,[4442272183]=2,[79091703265657]=2,[7449423635]=3,[100117331123089]=3}
local api={Event='Dropped fruits',MaxAge=600,CurrentSea=true,Rows={},Status='Ready',Busy=false,Selected='None'}
local generation=0;local alive=true;local cache={};local nextRequest=0;local labels={}
local uuid='^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$'
function api.DecodeJob(value)
 if type(value)~='string'or#value>256 then return end
 if value:match(uuid)then return value:lower()end
 if value:sub(1,1)~='.'or value:sub(-1)~='.'then return end
 local raw=value:sub(2,-2);local chars={}
 for i=1,#raw do if i%5~=0 then chars[#chars+1]=raw:sub(i,i)end end
 raw=table.concat(chars);if #raw~=72 then return end
 local alphabet,key='kQ9mZ2xW7nR4vB1jY6tF3hD8pL5cG0sA','QnTmOnyX';local out={}
 local function part(c,n)local index=alphabet:find(c,1,true);if not index then return end;return(index-1-key:byte((n-1)%#key+1)-n)%32 end
 for i=1,#raw,2 do
  local n=(i+1)/2;local a,b=part(raw:sub(i,i),n),part(raw:sub(i+1,i+1),n+100)
  if not a or not b or a+b*32>255 then return end;out[#out+1]=string.char(a+b*32)
 end
 local decoded=table.concat(out);return decoded:match(uuid)and decoded:lower()or nil
end
function api.Timestamp(value)
 if type(value)~='string'then return end
 local y,m,d,h,n,s=value:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)T(%d%d):(%d%d):(%d%d)')
 y,m,d,h,n,s=tonumber(y),tonumber(m),tonumber(d),tonumber(h),tonumber(n),tonumber(s)
 if not y or y<2020 or y>2100 or m<1 or m>12 or h>23 or n>59 or s>59 then return end
 local leap=y%4==0 and(y%100~=0 or y%400==0);local months={31,leap and 29 or 28,31,30,31,30,31,31,30,31,30,31}
 if d<1 or d>months[m]then return end
 local prev=y-1;local days=365*(y-1970)+math.floor(prev/4)-math.floor(1969/4)-math.floor(prev/100)+math.floor(1969/100)+math.floor(prev/400)-math.floor(1969/400)
 for i=1,m-1 do days+=months[i]end
 return((days+d-1)*24+h)*3600+n*60+s
end
local function summary(row)
 if type(row.eliteName)=='string'then return row.eliteName:sub(1,80)end
 if type(row.sword)=='string'then return row.sword:sub(1,80)end
 if type(row.uptime)=='string'then return row.uptime:sub(1,80)end
 local names={};for i,fruit in ipairs(type(row.fruits)=='table'and row.fruits or{})do if i>10 then break end;if type(fruit)=='table'and type(fruit.name)=='string'then names[#names+1]=fruit.name:sub(1,40)end end
 return#names>0 and table.concat(names,', ')or'Event reported'
end
function api.Filter(data,category,now)
 local out,seen={},{};local input=type(data)=='table'and data[category]
 if type(input)~='table'then return out end
 for i,row in ipairs(input)do
  if i>400 then break end;if type(row)~='table'then continue end
  local job=api.DecodeJob(row.jobId);local place=tonumber(row.placeId);local at=api.Timestamp(row.timestamp)
  local count,capacity=tostring(row.players):match('^(%d+)/(%d+)$');count,capacity=tonumber(count),tonumber(capacity)
  if job and job~=game.JobId and seas[place]and(not api.CurrentSea or seas[place]==seas[game.PlaceId])and at and at<=now+30 and now-at<=api.MaxAge and count and capacity and capacity<=100 and count>=0 and count<capacity then
   local previous=seen[job]
   if previous and previous.At>=at then continue end
   local entry={PlaceId=place,JobId=job,At=at,Players=count,Capacity=capacity,Detail=summary(row),Sea=seas[place]};seen[job]=entry
  end
 end
 for _,entry in pairs(seen)do out[#out+1]=entry end
 table.sort(out,function(a,b)if a.At==b.At then return a.JobId<b.JobId end;return a.At>b.At end);return out
end
local function status(window,message,level)
 api.Status=message;if window then window:LogAutomation('hop_search',level or'INFO',message)end
end
local function publish(window,rows)
 api.Rows=rows;labels={};local options={'None'}
 for i,row in ipairs(rows)do
  local label=string.format('%02d · Sea %d · %d/%d · %s',i,row.Sea,row.Players,row.Capacity,row.Detail):sub(1,170)
  options[#options+1]=label;labels[label]=row
 end
 api.Selected=options[2]or'None'
 if type(_G.WinterSoulEventResults)=='function'then _G.WinterSoulEventResults(options,api.Selected,api.Status)end
end
function api.Refresh(window)
 if api.Busy then return false,'A request is already running'end
 local category=categories[api.Event];assert(allowed[category],'Choose an event category')
 generation+=1;local token=generation
 local cached=cache[category]
 if cached and os.clock()-cached.At<15 then local rows=api.Filter(cached.Data,category,os.time());status(window,#rows..' available reports · cached');publish(window,rows);return true end
 if os.clock()<nextRequest then status(window,'Wait '..math.ceil(nextRequest-os.clock())..'s before another API request','WARN');return false end
 nextRequest=os.clock()+5;api.Busy=true;status(window,'Fetching '..api.Event..' reports')
 Scope.Task.spawn(function()
  local ok,result=pcall(function()
   local raw=game:HttpGet('https://api.quantumonyx.cc/api/logs/'..category)
   assert(type(raw)=='string'and#raw<=2097152,'Invalid report response size')
   local data=http:JSONDecode(raw);assert(type(data)=='table'and type(data[category])=='table','Unexpected event response')
   return data
  end)
  api.Busy=false
  if not alive or token~=generation then return end
  if not ok then status(window,'Request failed · '..tostring(result):sub(1,150),'ERROR');return end
  cache[category]={At=os.clock(),Data=result}
  local rows=api.Filter(result,category,os.time());status(window,#rows..' available reports · max age '..math.floor(api.MaxAge/60)..'m');publish(window,rows)
 end)
 return true
end
function api.Join(window,selected)
 local row;if selected then row=labels[api.Selected]else row=api.Rows[1]end
 if not row then status(window,'Refresh reports and choose an available server','WARN');return false end
 if os.time()-row.At>api.MaxAge then status(window,'This report expired; refresh first','WARN');return false end
 local ok,why
 if not selected and type(JoinServerCandidates)=='function'then local choices={};for _,candidate in ipairs(api.Rows)do if os.time()-candidate.At<=api.MaxAge then choices[#choices+1]=candidate;if #choices>=4 then break end end end;ok,why=JoinServerCandidates(choices)
 else ok,why=JoinEventServer(row.PlaceId,row.JobId)end
 status(window,ok and('Joining Sea '..row.Sea..' · '..row.Detail)or tostring(why),ok and'INFO'or'ERROR');return ok
end
function api.Dispatch(key,value,window)
 if key=='event'then api.Event=value;generation+=1;publish(window,{})
 elseif key=='age'then api.MaxAge=math.clamp(tonumber(value)or 10,1,120)*60;generation+=1;publish(window,{})
 elseif key=='same_sea'then api.CurrentSea=value==true;generation+=1;publish(window,{})
 elseif key=='refresh'then api.Refresh(window)
 elseif key=='join'then api.Join(window,false)
 elseif key=='selected'then api.Selected=value
 elseif key=='join_selected'then api.Join(window,true)
 elseif key=='cancel'then generation+=1;status(window,'Search cancelled; an outstanding HTTP request will be discarded')
 elseif key=='status'then window:Notify('Hop Server',api.Status)end
end
function api.Stop()generation+=1;api.Rows={};table.clear(labels)end
function api.Destroy()alive=false;generation+=1;table.clear(cache);table.clear(labels);api.Rows={}end
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
