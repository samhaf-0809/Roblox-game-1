from lib import *
def E(c,t='Edit'): return call(['execute_luau',{'code':c,'datamodel_type':t}])
if __name__=='__main__':
    print(E("""local svc=game:GetService('StudioDeviceSimulatorService') local r=settings().Rendering local o={'Device '..svc:GetDeviceAsync(),'q '..tostring(r.EditQualityLevel)..' '..tostring(r.QualityLevel)}
local k,s=pcall(function() return svc:GetSimulatorStateAsync('Performance') end) table.insert(o,'perf '..game.HttpService:JSONEncode(k and s or {tostring(s)}):sub(1,600)) pcall(function() table.insert(o,'orient '..tostring(svc:GetOrientationAsync())) end) pcall(function() table.insert(o,'scaling '..tostring(svc:GetScalingModeAsync())) end)
local n={} for _,id in svc:GetDeviceListAsync() do local i=svc:GetDeviceInfoAsync(id) table.insert(n,i.Name..' '..i.Width..'x'..i.Height) end table.insert(o,table.concat(n,', ')) return table.concat(o,'\\n')"""))
