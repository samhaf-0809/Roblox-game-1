from sz import *; from lv import *
setup(); cam('12,11,-38','0,4,0')
for n,(v,lv) in enumerate([('trolley',1),('pirate',6),('hover',10)]):
    ask('level:%d'%lv,4); ask('vehicle:'+v,2)
    cam('13,10,-32' if v!='pirate' else '14,12,-42','0,4,0' if v!='pirate' else '0,8,0'); snap('f%d'%n)
