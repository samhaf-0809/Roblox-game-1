# sz.py OUT DEVICE [setup asks...]: play on DEVICE, picture OUT
from dv import E; from lv import *
import sys
SET="local svc=game:GetService('StudioDeviceSimulatorService') for _,id in svc:GetDeviceListAsync() do if svc:GetDeviceInfoAsync(id).Name=='%s' then svc:SetDeviceAsync(id) task.wait(.4) return 'ok' end end"
def dev(n): return E(SET%n)
def play(on=True): call(['start_stop_play',{'is_start':on}]); time.sleep(4 if on else 1.2)
def reset(): return E("game:GetService('StudioDeviceSimulatorService'):StopSimulationAsync() task.wait(.3) return game:GetService('StudioDeviceSimulatorService'):GetDeviceAsync()")
