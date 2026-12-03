





local _, ns = nil, NolvusQuests
local D=ns.Nav.danger
local floor,abs,min,max,byte=math.floor,math.abs,math.min,math.max,string.byte
local REVIEWED=70959
local _,build=GetBuildInfo()
if not (tonumber(build) and tonumber(build)<=REVIEWED) then
 ns.Log('ground: client build '..tostring(build)..' is newer than the enemy-town data (70532, 70959); the arrow still eases by it')
end
local pad=.55+1e-7
local function intersects(disks,radii,x,y,dx,dy,dd,half)
 if not disks then return false end

 for i=1,#disks,7 do
  local a,b,c,d,e,f,k=byte(disks,i,i+6)
  local u,v=((a*256+b)*256+c-8388608)/10-x,((d*256+e)*256+f-8388608)/10-y
  if half then
   u,v=max(0,abs(u)-half),max(0,abs(v)-half)
  else
   local t=dd>0 and min(1,max(0,(u*dx+v*dy)/dd)) or 0
   u,v=u-t*dx,v-t*dy
  end
  if u*u+v*v<=radii[k] then return true end
 end
 return false
end

local function touches(cells,bins,radii,enemy,x,y,dx,dy,dd,lo,hi,le,ri,half)
 for r=floor(lo/128),floor(hi/128) do for c=floor(le/128),floor(ri/128) do
  if intersects(bins[r*512+c],radii,x,y,dx,dy,dd,half) then return true end
 end end
 for r=floor(512-(hi+pad)*.03),floor(512-(lo-pad)*.03) do for c=floor(512-(ri+pad)*.03),floor(512-(le-pad)*.03) do
  local v=cells[floor(r/16)*64+floor(c/16)];if type(v)=='string' then v=byte(v,(r%16)*16+c%16+1) end
  if v and floor(v/64)==enemy then

   local cx,cy=(511.5-r)/.03,(511.5-c)/.03
   if abs((cx-x)*dy-(cy-y)*dx)<=(.5/.03+pad)*(abs(dx)+abs(dy)) then return true end
  end
 end end
 return false
end



function D.Blocked() return nil end




local lastCells,lastBins,lastX,lastY,lastNear
function D.NearEnemyGround(map,x,y,profile)
 local cells,bins=D.areaCells and D.areaCells[map],D.hubBins and D.hubBins[map] and D.hubBins[map][profile]
 if not (cells and bins and D.hubRadii and (profile=='Alliance' or profile=='Horde')) then return false end
 local i,j=floor(x/4),floor(y/4)
 if lastCells~=cells or lastBins~=bins or lastX~=i or lastY~=j then
  local cx,cy=i*4+2,j*4+2
  lastNear=touches(cells,bins,D.hubRadii,profile=='Alliance' and 2 or 1,cx,cy,0,0,0,cx-4,cx+4,cy-4,cy+4,4)
  lastCells,lastBins,lastX,lastY=cells,bins,i,j
 end
 return lastNear
end
