-- SMODS.insert_repetitions expands effects with a native Lua numeric for.
-- Large-number objects are valid for chips/mult, but not loop counts.
local M={}
local installed=setmetatable({},{__mode='k'})
local reported={}
local function finite(n)return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
local function safe_call(fn,...)
 if type(fn)~='function' then return nil end
 local ok,n=pcall(fn,...);if ok and finite(n)then return n end
end
function M.number(v)
 if finite(v)then return v end
 if type(v)=='string'then return safe_call(tonumber,v)end
 if type(v)=='table'or type(v)=='userdata'or type(v)=='cdata'then
  local n=safe_call(to_number,v);if n then return n end
  for _,key in ipairs({'to_number','toNumber','tonumber'})do
   local ok,fn=pcall(function()return v[key]end)
   if ok then n=safe_call(fn,v);if n then return n end end
  end
  return safe_call(tonumber,v)
 end
end
local function source(c)
 if type(c)~='table'then return 'unknown' end
 if c.object then c=c.object end
 return tostring(c.config and c.config.center and c.config.center.key or c.key or c.ability and c.ability.name or 'unknown')
end
local function warn(log,c,v,n,kind)
 local k=source(c)..'|'..type(v)..'|'..tostring(kind)..'|'..(n and 'converted' or 'invalid')
 if reported[k]then return end;reported[k]=true
 if log then log('[Repetitions] source='..source(c)..' type='..type(v)..' context='..tostring(kind or 'playing_card')..' '..(n and ('converted='..tostring(n))or 'invalid count omitted'))end
end
function M.install(smods,log)
 if not smods or type(smods.insert_repetitions)~='function' or installed[smods]then return false end
 local previous=smods.insert_repetitions
 smods.insert_repetitions=function(ret,eval,card,kind,...)
  -- Do not touch valid normal effects, or any scoring multipliers.
  if type(eval)~='table'then return previous(ret,eval,card,kind,...)end
  local seen,changed={},false;local cur=eval
  while type(cur)=='table' and not seen[cur]do
   seen[cur]=true;local v=cur.repetitions
   if v~=nil and (not finite(v) or v>9007199254740991)then changed=true end
   cur=cur.extra
  end
  if cur~=nil then changed=true end
  if not changed then return previous(ret,eval,card,kind,...)end
  local head,tail;seen={};cur=eval
  while type(cur)=='table' and not seen[cur]do
   seen[cur]=true;local e={};for k,v in pairs(cur)do if k~='extra'then e[k]=v end end
   local v=e.repetitions
   if v~=nil and (not finite(v) or v>9007199254740991)then
    local n=M.number(v)
    if n and n>=0 and n<=9007199254740991 then n=math.floor(n)else n=nil end
    warn(log,e.card or e.retrigger_card or card,v,n,kind)
    e.repetitions=n or 0
   end
   if tail then tail.extra=e else head=e end;tail=e;cur=cur.extra
  end
  return previous(ret,head,card,kind,...)
 end
 installed[smods]=true;return true
end
return M
