-- Each search belongs to one view. Iterate each unordered input pair exactly
-- once, yielding to Game.update instead of blocking on large modded pools.
return function(engine,D,cfg,Lineage,Decks)
 local function resolve(g,a,b)
  local pair={a,b}
  if Lineage.active() then return Lineage.resolve(pair) end
  if Decks.restricted() then
   local r=Decks.resolve({{jfus_stored=true,key=a},{jfus_stored=true,key=b}})
   if r then return r end
  end
  if cfg.divine_mode or Decks.restricted() then
   return engine.resolve_divine(g,pair,nil,function(x,y)return D.lookup(x,y,cfg.include_modded)end)
  end
  return engine.resolve(g,pair)
 end
 local function search(g,k,uses,route)
  local s={rows={},i=1,j=1,n=#g.keys,done=false,key=k,uses=uses,checked=0,limit=6}
  local d=D.by_key[k]
  local pin=not uses and route and route.valid and route.graph==g and route.parents[k]
  -- Try promotions first. A normal legendary can only come from two rares.
  local keys=g.keys
  if not uses and g.cards[k] and not Lineage.active() and not Decks.restricted() then
   local tier=g.cards[k].tier
   if tier==4 and cfg.divine_mode then keys=g.pools[3]
   elseif tier>1 then
    keys={}
    for _,id in ipairs(g.pools[tier-1]) do keys[#keys+1]=id end
    for _,id in ipairs(g.keys) do if g.cards[id].tier~=tier-1 then keys[#keys+1]=id end end
   end
   s.n=#keys
  end
  local function add(a,b,out)
   s.rows[#s.rows+1]={a=a,b=b,key=out}
  end
  if d and not uses and Decks.kind()~='wild' then
   if Decks.kind()=='blood' or Decks.kind()=='founder' then
    for _,result in ipairs(resolve(g,d.a,d.b))do if result==k then add(d.a,d.b,k)end end
    if #s.rows==0 then s.reason='Fusión no disponible con esta baraja' end
   else add(d.a,d.b,k) end
   s.done=true
  elseif d and not uses then
   -- Only rare or legendary pairs can reach Divine on the chaos deck.
   keys={}
   for t=4,3,-1 do for _,v in ipairs(g.pools[t])do keys[#keys+1]=v end end
   s.n=#keys
  elseif d and Decks.kind()~='evolution' then
   s.done=true
  elseif not g.cards[k] and not d then
   s.done=true;s.reason='Fuera del catálogo activo'
  elseif pin then add(pin[1],pin[2],k)
  end
  function s:step(limit)
   if self.done or self.paused then return end
   local clock=love and love.timer and love.timer.getTime
   local untilTime=clock and clock()+.003
   for count=1,limit do
    if self.i>self.n then self.done=true;break end
    local a=uses and k or keys[self.i]
    local b=keys[self.j]
    for _,out in ipairs(resolve(g,a,b)) do
     local pinned=pin and ((pin[1]==a and pin[2]==b) or (pin[1]==b and pin[2]==a))
     if not pinned and (uses or out==k) then add(a,b,out) end
    end
    self.checked=self.checked+1
    self.j=self.j+1
    if self.j>self.n then
     if uses then self.done=true;break end
     self.i=self.i+1;self.j=self.i
    end
    if not uses and #self.rows>=self.limit then self.paused=true;break end
    if count%32==0 and clock and clock()>=untilTime then break end
   end
  end
  function s:more()
   if self.paused then self.limit=self.limit+6;self.paused=false;return true end
  end
  s:step(384)
  return s
 end
 return search,resolve
end
