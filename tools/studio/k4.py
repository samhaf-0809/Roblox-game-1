from k2 import *
HIDE="for _,x in workspace:GetDescendants() do if x:IsA('BillboardGui') or x:IsA('SurfaceGui') then x.Enabled=false end end local g=workspace:FindFirstChild('GuideArrow') if g then g:Destroy() end for _,x in _G.sc:GetDescendants() do if x:IsA('Highlight') and x.Parent.Name=='golden Sofa' then x.FillColor=Color3.fromRGB(255,208,0) x.FillTransparency=.22 end end"
W1=WAIT1.replace("11,1.5,13.5,0,2.6,0","11.5,1.5,12.2,0,2.55,0")
W2=WAIT2.replace("11,1.5,3.5,0,2.3,0","11.2,1.5,4.2,0,3.56,0").replace("14.5,1.5,.6","15,1.5,.4")
# things that cut through each other: compare each item's main box, shrunk a little
CHECK="""local o={} local M={} for _,m in _G.sc:GetChildren() do if m:IsA('Model') then local cf,s=m:GetBoundingBox() table.insert(M,{m.Name,cf,s*.94}) end end
local function sep(a,b) local d=b[2].Position-a[2].Position local ax={a[2].XVector,a[2].YVector,a[2].ZVector,b[2].XVector,b[2].YVector,b[2].ZVector} for i=1,3 do for j=4,6 do local c=ax[i]:Cross(ax[j]) if c.Magnitude>.01 then table.insert(ax,c.Unit) end end end
for _,n in ax do local r=0 for _,q in {a,b} do r+=math.abs(q[2].XVector:Dot(n))*q[3].X/2+math.abs(q[2].YVector:Dot(n))*q[3].Y/2+math.abs(q[2].ZVector:Dot(n))*q[3].Z/2 end if math.abs(d:Dot(n))>r then return true end end return false end
for i=1,#M do for j=i+1,#M do if M[i][3].Z<15 and M[j][3].Z<15 and not sep(M[i],M[j]) then table.insert(o,M[i][1]..' x '..M[j][1]) end end end return #M..' models; touching: '..table.concat(o,', ')"""
def a(): pack('van',sofa='1.6,15.1,10.8',srot='0,-2.5,-.28',man='-1.6,0,17.4',yaw=-.4,wait=W2,fov=50); C(HIDE); cam('19.5,12.6,24.5','1.2,7.1,4'); print(C(CHECK))
def b(): pack('van',sofa='3.2,15,10.6',srot='0,2.36,.3',man='1.8,0,17.4',yaw=-.15,wait=W1,fov=46); C(HIDE); cam('-18,13,30','2.4,7.2,5'); print(C(CHECK))
if __name__=='__main__': a(); shot108('k1'); b(); shot108('k2')
