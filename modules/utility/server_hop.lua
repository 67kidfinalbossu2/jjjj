-- General server discovery: native browser first, paginated public API fallback, one owned search.
local player=game:GetService('Players').LocalPlayer;local RS=game:GetService('ReplicatedStorage');local httpService=game:GetService('HttpService')
local api={Active=false,Status='Ready',Minimum=1,Maximum=11,Population='Balanced'}
local generation=0;local pending={};local visited={};local path='WinterSoul-visited-'..player.UserId..'-'..game.PlaceId..'.json'
local uuid='^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$'
if type(readfile)=='function'then pcall(function()local raw=readfile(path);assert(#raw<65536);local saved=httpService:JSONDecode(raw);if type(saved)=='table'then for id,at in pairs(saved)do if type(id)=='string'and id:match(uuid)and type(at)=='number'and os.time()-at<1800 and at<=os.time()+30 then visited[id]=at end end end end)end
local function status(window,text,level)api.Status=text;if window then window:LogAutomation('hop_search',level or'INFO',text)end end
local function valid(token)return api.Active and token==generation and not Scope.Destroyed end
local function bounded(token,kind,fn,seconds)
 if pending[kind]then return false,'Previous '..kind..' request is still pending'end
 local call={};pending[kind]=call
 Scope.Task.spawn(function()call.OK,call.Result=pcall(fn);call.Done=true;if pending[kind]==call then pending[kind]=nil end end)
 local deadline=os.clock()+seconds
 while valid(token)and not call.Done and os.clock()<deadline do Scope.Task.wait(.1)end
 if not valid(token)then return false,'Cancelled'end
 if not call.Done then return false,kind..' request timed out'end
 return call.OK,call.Result
end
function api.Filter(rows)
 local out,seen={},{}
 for _,row in pairs(rows or{})do
  local id=row.Id;local count,capacity=tonumber(row.Count),tonumber(row.Capacity)
  if type(id)=='string'and id:match(uuid)and id~=game.JobId and not seen[id]and(not visited[id]or os.time()-visited[id]>=1800)and count and count>=api.Minimum and count<=api.Maximum and(not capacity or count<capacity)then
   seen[id]=true;out[#out+1]={PlaceId=game.PlaceId,JobId=id,Players=count}
  end
 end
 table.sort(out,function(a,b)
  if a.Players==b.Players then return a.JobId<b.JobId end
  if api.Population=='Quiet'then return a.Players<b.Players elseif api.Population=='Busy'then return a.Players>b.Players end
  local x,y=math.abs(a.Players-6),math.abs(b.Players-6);return x==y and a.Players<b.Players or x<y
 end)
 return out
end
local function saveVisited(candidates)
 local now=os.time();for id,at in pairs(visited)do if now-at>=1800 then visited[id]=nil end end
 for _,row in ipairs(candidates)do visited[row.JobId]=now end
 local count=0;for id in pairs(visited)do count+=1;if count>300 then visited[id]=nil end end
 if type(writefile)=='function'then pcall(writefile,path,httpService:JSONEncode(visited))end
end
function api.Start(window)
 if api.Active then return false,'A server search is already running'end
 assert(api.Minimum<=api.Maximum,'Minimum players cannot exceed maximum players')
 api.Active=true;generation+=1;local token=generation;status(window,'Searching for another server')
 Scope.Task.spawn(function()
  local ok,why=pcall(function()
   local rows={};local browser=RS:FindFirstChild('__ServerBrowser');local candidates={}
   if browser and browser:IsA('RemoteFunction')then
    for page=1,5 do
     if not valid(token)then return end;status(window,'Native server page '..page)
     local good,data=bounded(token,'browser',function()return browser:InvokeServer(page)end,4)
     if not good or type(data)~='table'then status(window,'Native browser unavailable; trying public servers','WARN');break end
     for id,info in pairs(data)do if type(info)=='table'then rows[#rows+1]={Id=info.Job or info.JobId or id,Count=info.Count or info.playing,Capacity=info.Capacity or info.MaxPlayers or info.maxPlayers}end end
     candidates=api.Filter(rows);if #candidates>=4 or next(data)==nil then break end
    end
   end
   if #candidates==0 then
    local cursor;local cursors={}
    for page=1,4 do
     if not valid(token)then return end;status(window,'Public server page '..page)
     local url='https://games.roblox.com/v1/games/'..game.PlaceId..'/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true'
     if cursor then url..='&cursor='..httpService:UrlEncode(cursor)end
     local good,data=bounded(token,'HTTP',function()
      local fetch=request or http_request or(syn and syn.request)or(http and http.request)
      local raw
      if type(fetch)=='function'then local response=fetch({Url=url,Method='GET'});assert(tonumber(response.StatusCode or response.Status)==200,'Server list HTTP '..tostring(response.StatusCode or response.Status));raw=response.Body
      else raw=game:HttpGet(url,true)end
      assert(type(raw)=='string'and#raw<=2097152,'Invalid server response');return httpService:JSONDecode(raw)
     end,8)
     if not good or type(data)~='table'or type(data.data)~='table'then error('Server list failed · '..tostring(data),0)end
     for _,row in ipairs(data.data)do rows[#rows+1]={Id=row.id,Count=row.playing,Capacity=row.maxPlayers}end
     candidates=api.Filter(rows);if #candidates>=4 then break end
     cursor=data.nextPageCursor
     if type(cursor)~='string'or cursor==''or cursors[cursor]then break end;cursors[cursor]=true
     Scope.Task.wait(.35)
    end
   end
   if not valid(token)then return end
   assert(#candidates>0,'No available unvisited server matches '..api.Minimum..'–'..api.Maximum..' players')
   local choices={};for i=1,math.min(#candidates,4)do choices[i]=candidates[i]end
   saveVisited(choices);status(window,'Found '..#candidates..' servers · trying up to '..#choices..' destinations')
   local joined,message=JoinServerCandidates(choices)
   if not joined then error(message or'Could not start the server change',0)end
  end)
  if token==generation then api.Active=false;if not ok then status(window,tostring(why):sub(1,240),'ERROR')end end
 end)
 return true
end
function api.Stop(window)
 generation+=1;api.Active=false
 status(window,window and'Server search cancelled'or'Search stopped')
end
function api.Dispatch(key,value,window)
 if key=='start'then return api.Start(window)
 elseif key=='cancel'then api.Stop(window);if type(CancelServerChange)=='function'then CancelServerChange()end
 elseif key=='minimum'then api.Minimum=math.clamp(tonumber(value)or 1,0,12)
 elseif key=='maximum'then api.Maximum=math.clamp(tonumber(value)or 11,1,12)
 elseif key=='population'then api.Population=value
 elseif key=='status'then window:Notify('Server hop',api.Status)end
end
function api.Destroy()generation+=1;api.Active=false end;Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
