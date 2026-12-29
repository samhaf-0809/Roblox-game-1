import sys
from k8 import *
ARCH="local n=0 for _,x in workspace.Lanes.Lane1:GetDescendants() do if x:IsA('BasePart') and not x:IsDescendantOf(workspace.Lanes.Lane1.Cargo) and x.Position.Y>4 and ((x.Parent.Name=='World' and math.abs(x.Position.Z+29)<1.5 and math.abs(x.Position.X)<25) or x.Parent.Name=='Showroom') then x.Transparency=1 x.CastShadow=false n+=1 end end for _,x in workspace:GetDescendants() do if x:IsA('Light') and x.Parent:IsA('BasePart') and x.Parent.Transparency==1 then x.Enabled=false end end return n"
if __name__=='__main__':
    print(dev('HD 1080')); time.sleep(.5); print(C(ARCH))
    shot(); shot108('k1'); cam('20.5,7.2,25.5','2.6,7.6,4.6'); shot108('k2')
