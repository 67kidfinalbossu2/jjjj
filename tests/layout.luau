-- Export native, visible text bounds for offline font/geometry review.
local Runtime=require('./runtime')
local fs,serde=require('@lune/fs'),require('@lune/serde')
local results={}
for _,viewport in ipairs({{1440,960},{910,958},{390,844},{320,700},{844,390}}) do
    local rt=Runtime.new();rt.Services.Workspace.CurrentCamera.ViewportSize=rt.Env.Vector2.new(viewport[1],viewport[2])
    local w=rt:Run(fs.readFile('Monody.lua'))(rt:Run(fs.readFile('WinterSoul.lua')),{Rain='rain',Room='room',Night='night'},rt:Run(fs.readFile('MonodyCatalog.lua')),nil,{Preview=true})
    rt.Env.advance(3.2)
    for _,page in ipairs(w.Pages) do
        w:SelectPage(page.Name);rt.Env.advance(1)
        local function walk(o,path,visible)
            if o.Visible==false then visible=false end
            if not visible then return end
            if o.ClassName=='TextLabel' or o.ClassName=='TextBox' then
                local size=o.Size
                local width=size.X.Scale*(o.Parent.Size.X.Offset or 0)+size.X.Offset
                local height=size.Y.Scale*(o.Parent.Size.Y.Offset or 0)+size.Y.Offset
                results[#results+1]={viewport=viewport,page=page.Name,path=path,text=o.Text,width=width,height=height,fontSize=o.TextSize,weight=tostring(o.FontFace and o.FontFace.Weight),wrap=o.TextWrapped==true,truncated=o.TextTruncate==rt.Env.Enum.TextTruncate.AtEnd}
            end
            for _,child in ipairs(o:GetChildren()) do if child.ClassName:sub(1,2)~='UI' then walk(child,path..'/'..child.Name,visible) end end
        end
        walk(w.Main,'WinterSoul',true)
    end
    w:Destroy()
end
fs.writeFile('tests/text-bounds.json',serde.encode('json',results))
print(string.format('Exported %d visible text bounds',#results))
