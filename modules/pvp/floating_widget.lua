local API={AllWidgets={}}
function API.LockAll(value)WinterSoulWindow.WidgetsLocked=value==true end
function API.create(config)
 local widget=WinterSoulWindow:CreateWidget(config)
 API.AllWidgets[widget.Id]=widget
 return widget
end
function API.GetWidget(id)return API.AllWidgets[id]end
function API.SetWidgetVisible(id,value)local widget=API.AllWidgets[id];if widget then widget:SetVisible(value)end end
function API.Destroy()for _,widget in pairs(API.AllWidgets)do widget:Destroy()end;table.clear(API.AllWidgets)end
return API
