from lag import *
ALL="local o={} for _,c in workspace.Lanes.Lane1.Cargo:GetChildren() do local p=c.PrimaryPart if not p.Anchored then table.insert(o,string.format('%s %.1f %.1f %.1f %s drops%s holder%s',c.Name,p.Position.X,p.Position.Y,p.Position.Z,p.CollisionGroup,tostring(p:GetAttribute('Drops')),tostring(p:GetAttribute('Holder')))) end end return table.concat(o,'; ')"
def both(): print(' S',S(ALL)); print(' C',C(ALL))
