local Runtime=require('./runtime');local fs=require('@lune/fs')
for _,size in ipairs({{320,700},{390,844},{844,390},{320,480}})do
 local rt=Runtime.new();rt.Services.Workspace.CurrentCamera.ViewportSize=rt.Env.Vector2.new(size[1],size[2])
 local w=rt:Run(fs.readFile('Monody.lua'))(rt:Run(fs.readFile('WinterSoul.lua')),{Rain='rain',Room='room',Night='night'},rt:Run(fs.readFile('MonodyCatalog.lua')),nil,{Preview=true})
 rt.Env.advance(3.2)
 assert(w.Width*(w.LayoutScale or 1)<=size[1]-16 and w.Height*(w.LayoutScale or 1)<=size[2]-16,'Window must fit within phone/landscape viewport')
 for _,page in ipairs(w.Pages)do
  w:SelectPage(page.Name)
  if not page.HomeLayout then
   local bottom=0
   for _,row in ipairs(page.Rows)do
    assert(row.Root.Position.X.Offset>=0 and row.Root.Position.X.Offset+row.Root.Size.X.Offset<=w.Content.Size.X.Offset+.5,'Control extends past its page')
    bottom=math.max(bottom,row.Root.Position.Y.Offset+row.Root.Size.Y.Offset)
   end
   assert(bottom<=page.Scroll.CanvasSize.Y.Offset+.5,'Last control must be reachable by vertical scrolling')
  end
 end
 w:Destroy()
end
print('PASS every tab fits phone/landscape widths and its last control is reachable by scrolling')
