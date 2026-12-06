local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local env=table.clone(e);local scope=rt:Run(fs.readFile('Scope.lua')).new();env.Scope=scope
local fixture=rt.Services.HttpService:JSONDecode(fs.readFile('tests/event-report-fixture.json'))
local row=fixture.fruit[1];local calls=0;local clock=0;local results;local joins=0;local fail=false;local waitHTTP=false
local logs={};local w={LogAutomation=function(_,channel,level,text)logs[#logs+1]={channel,level,text}end,Notify=function()end}
e.game.PlaceId=tonumber(row.placeId);e.game.JobId='00000000-0000-0000-0000-000000000000'
env._G.WinterSoulEventResults=function(values,selected,status)results={values,selected,status}end
env.JoinEventServer=function(place,id)assert(place==tonumber(row.placeId)and id=='edffc082-228b-4bb4-b061-a2ab89033d6a');joins+=1;return true end
env.os=setmetatable({time=function()return clock end},{__index=e.os})
local api=luau.load(fs.readFile('modules/utility/event_servers.lua'),{environment=env})()
assert(api.DecodeJob(row.jobId)=='edffc082-228b-4bb4-b061-a2ab89033d6a','Real public job IDs must be decoded before joining')
assert(api.Timestamp('2026-12-06T11:30:16.240472')==1796556616)
assert(not api.Timestamp('2026-02-30T00:00:00')and not api.Timestamp('bad'))
for _,bad in ipairs({'x','...','.%%.','edffc082','../../Loader.lua'})do assert(not api.DecodeJob(bad))end
clock=api.Timestamp(row.timestamp)+10
e.game.HttpGet=function(_,url)
 calls+=1;assert(url=='https://api.quantumonyx.cc/api/logs/fruit')
 if waitHTTP then env.task.wait(.5)end
 if fail then error('Fixture outage')end
 return rt.Services.HttpService:JSONEncode(fixture)
end
assert(#api.Filter(fixture,'fruit',clock)==1)
local function changed(key,value)
 local data={fruit={table.clone(row)}};data.fruit[1][key]=value;return #api.Filter(data,'fruit',clock)
end
assert(changed('players','12/12')==0 and changed('players','NaN')==0)
assert(changed('placeId','4442272183')==0 and changed('placeId','123')==0)
assert(changed('timestamp','2020-01-01T00:00:00')==0 and changed('timestamp','2026-12-07T00:00:00')==0)
assert(changed('jobId',e.game.JobId)==0)
assert(api.Refresh(w));assert(calls==1 and #api.Rows==1 and results[2]~='None',api.Status..' / '..calls..' / '..#api.Rows)
assert(api.Refresh(w)and calls==1,'Recent responses must be cached')
assert(api.Join(w,true)and joins==1)
api.Dispatch('same_sea',false,w);assert(changed('placeId','4442272183')==1)
e.advance(16);waitHTTP=true;assert(api.Refresh(w));assert(api.Busy and not api.Refresh(w))
api.Dispatch('cancel',nil,w);e.advance(1);assert(not api.Busy and #api.Rows==0,'Cancelled HTTP completion must not repopulate results')
e.advance(16);fail=true;waitHTTP=false;assert(api.Refresh(w));assert(api.Status:find('Request failed',1,true)and not api.Busy)
api.Stop();fail=false;e.advance(6);assert(api.Refresh(w)and #api.Rows==1,'Reset must allow a new search')
clock+=601;assert(not api.Join(w,false)and joins==1,'Stale selected rows must not join')
scope:Destroy();assert(#api.Rows==0)
print('PASS real encoded report, UTC dates, stale/full/wrong-sea rejection, cached coalesced requests, cancellation, reset and selected joins')
