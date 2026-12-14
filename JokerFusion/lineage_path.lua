-- Keep a single recipe per node. Only walk upwards by one tier.
return function(g,D,resolve,target)
 local job={target=target,graph=g,counts={},parents={}}
 local function build()
  local seen,used={},{}
  local function branch(k)
   local card=g.cards[k]
   if not card then return false end
   if card.tier==1 or job.parents[k] then return true end
   if seen[k] then return false end
   seen[k]=true
   local pool=g.pools[card.tier-1]
   local n=#pool
   -- Spread ingredients across the pool before allowing repeats.
   for pass=1,2 do
    for gap=1,n do
     for i=1,(gap==n and n or n-gap) do
      local a,b=pool[i],pool[gap==n and i or i+gap]
      local distinct=a~=b and not used[a] and not used[b]
      if (pass==1)==distinct then
       coroutine.yield()
       for _,out in ipairs(resolve(g,a,b)) do
        if out==k and branch(a) and branch(b) then
         job.parents[k]={a,b};used[a]=true;used[b]=true
         return true
        end
       end
      end
     end
    end
   end
   return false
  end
  local d=D.by_key[target]
  if d then
   local valid=false
   for _,out in ipairs(resolve(g,d.a,d.b)) do if out==target then valid=true end end
   if not valid or not branch(d.a) or not branch(d.b) then return false end
   job.parents[target]={d.a,d.b}
  elseif not branch(target) then return false end
  local function mark(k)
   job.counts[k]=(job.counts[k] or 0)+1
   for _,v in ipairs(job.parents[k] or {})do mark(v) end
  end
  mark(target)
  return true
 end
 local thread=coroutine.create(build)
 function job:step()
  if self.done then return end
  local clock=love and love.timer and love.timer.getTime or os.clock
  local deadline=clock()+.002
  for i=1,256 do
   local ok,v=coroutine.resume(thread)
   if not ok or coroutine.status(thread)=='dead' then
    self.done=true;self.valid=ok and v==true;return
   end
   if i%16==0 and clock()>=deadline then return end
  end
 end
 return job
end
