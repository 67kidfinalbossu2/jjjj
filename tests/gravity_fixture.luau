-- Native Gravity data exposed by the supplied RJR source.
return function(e,tool,hum,root)
    local flight=e.Instance.new('BoolValue',tool);flight.Name='InFlight';flight.Value=false
    local level=e.Instance.new('IntValue',tool);level.Name='Level';level.Value=50
    local remote=e.Instance.new('RemoteFunction',hum);remote.Name=''
    local packets={}
    remote.InvokeServer=function(_, ...)
        local args=table.pack(...);packets[#packets+1]=args
        if args[2]==true then
            root.CFrame=args[3];root.Position=args[3].Position;flight.Value=true
        else flight.Value=false end
    end
    return flight,packets
end
