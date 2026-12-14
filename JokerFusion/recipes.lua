-- Deterministic free fusion, Lua 5.1 / LuaJIT compatible.
local M={}
local MOD=2147483647
local aliases={common=1,uncommon=2,rare=3,legendary=4}
local display_aliases={poke_safari=3,poke_mega=4,cry_exotic=4}
function M.rarity(r)
    if type(r)=='number' then return r end
    local s=tostring(r or 'unknown'); return aliases[s:lower()] or tonumber(s) or s
end
function M.seed(s)
    s=tostring(s or ''):match('^%s*(%d+)%s*$'); if not s then return nil end
    s=s:gsub('^0+',''); return s=='' and '0' or s
end
local function enc(s) s=tostring(s); return #s..':'..s end
function M.pair(a,b) if b<a then a,b=b,a end; return enc(a)..enc(b) end
local function hash(s)
    local h=104729
    for i=1,#s do h=(h*131+s:byte(i)+i)%MOD; h=(h*48271+1)%MOD end
    for i=1,5 do h=(h*48271+(h%65521)*(h%32749)+i)%MOD end
    return h
end
function M.tier(r)
    r=M.rarity(r)
    local t=display_aliases[tostring(r):lower()] or r
    return type(t)=='number' and t>=1 and t<=4 and t==math.floor(t) and t or 3
end
function M.signature(keys)
    local a={}; for i,k in ipairs(keys) do a[i]=k end; table.sort(a)
    local s=enc(#a); for _,k in ipairs(a) do s=s..enc(k) end; return s
end
function M.hash(s) return hash(s) end
function M.build(seed,catalog,settings)
    settings=settings or {}
    local g={seed=M.seed(seed) or '0',cards={},keys={},pools={{},{},{},{}},by_tier={},options=math.max(1,math.min(5,math.floor(tonumber(settings.options) or 3))),restrict=settings.restrict_rarity~=false,include_modded=settings.include_modded~=false}
    for _,c in ipairs(catalog) do
        if type(c.key)=='string' and not g.cards[c.key] and (g.include_modded or not c.modded) then
            local r=M.rarity(c.rarity); local t=tonumber(c.tier) or display_aliases[tostring(r):lower()] or r
            if type(t)~='number' or t<1 or t>4 or t~=math.floor(t) then t=3 end
            g.cards[c.key]={rarity=r,tier=t}; g.keys[#g.keys+1]=c.key
        end
    end
    table.sort(g.keys)
    for _,k in ipairs(g.keys) do local c=g.cards[k]; g.pools[c.tier][#g.pools[c.tier]+1]=k end
    return g
end
-- Mandatory ascension gate: exactly 2 matching non-legendary jokers.
-- Mixed tiers cannot ascend; legendary ingredients never generate a legendary.
function M.resolve(g,keys,external)
    if not g or type(keys)~='table' or #keys~=2 then return {} end
    local lo,hi=4,1
    for i,k in ipairs(keys) do
        local t=g.cards[k] and g.cards[k].tier or M.tier(external and external[i])
        lo=math.min(lo,t); hi=math.max(hi,t)
    end
    local advance=lo==hi and lo<4
    local cap=math.min(lo,3)
    local s=enc(g.seed)..M.signature(keys)
    local out,used={},{}
    local function pick(p,salt)
        if #p==0 then return end
        local idx=hash(s..salt)%#p+1
        for _=1,#p do
            local k=p[idx]; if not used[k] then used[k]=true; out[#out+1]=k; return end
            idx=idx%#p+1
        end
    end
    if advance then pick(g.pools[lo+1],'|upgrade|') end
    local pool=g.pools[cap]
    -- Prefer same/lower tier; no fallback may bypass the mandatory gate.
    if #pool==0 then
        for t=cap-1,1,-1 do if #g.pools[t]>0 then pool=g.pools[t]; break end end
    end
    for i=#out+1,g.options do pick(pool,'|choice|'..i) end
    if advance and #out<g.options then
        for i=#out+1,g.options do pick(g.pools[lo+1],'|extra|'..i) end
    end
    return out
end
-- Divine mode: preserve the normal ascension path until a legendary is selected.
function M.resolve_divine(g,keys,external,lookup)
    if not g or #keys~=2 then return {} end
    local legendary=false
    for i,k in ipairs(keys) do
        local tier=g.cards[k] and g.cards[k].tier or M.tier(external and external[i])
        if tier==4 then legendary=true end
    end
    if legendary then
        if #keys~=2 then return {} end
        local d=lookup(keys[1],keys[2]); return d and {d.key} or {}
    end
    return M.resolve(g,keys,external)
end
return M
