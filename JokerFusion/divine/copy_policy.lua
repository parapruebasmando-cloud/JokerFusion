-- Explicit event routes: never execute a complete original calculate on the live
-- state just to copy a reward. No passive or counter-consuming route is exposed.
return function(H,B,clone,log)
 local M={errors={}}
 local extra={
  espejo_infinito=function(s,c,card)if c.ending_shop then H.copy_each(card)end end,
  -- The original's adjacent positions and accumulated values determine its copies.
  rostros_robados=function(s,c,card)return H.copy_right(card,c,1+math.floor((s.n or 0)/5))end,
  usurpador_divino=function(s,c,card)
   if c.debuff_card or c.debuff_hand then return end
   local scoring=c.joker_main or c.individual or c.repetition or c.other_joker or c.final_scoring_step
   return H.copy_neighbors(card,c,H.boss() and scoring and 2 or 1)
  end,
  dacosta_dacosta=function(s,c,card)
   local e=H.copy_neighbors(card,c,1)
   if c.joker_main then return {xmult=H.times(1,s.x,#H.adjacent(card)),extra=e}end
   return e
  end,
  -- Explicit direct discard income, independent from any growth.
  yorick_colquhoun=function(s,c)if H.discard(c)then H.money(2+math.floor(s.n/50))end end,
 }
 local function held_rep(c)return c.repetition and c.cardarea==G.hand and c.other_card and not c.other_card.debuff end
 local score_only={
  dinastia=function(s,c)if H.played(c) and H.royal(c.other_card)then return {xmult=(s.p1_base or 2)+math.max(0,(s.x or 0)-1)*(s.p1_gain or 1)}end end,
  -- A bank consumed on the next hand is not reusable. Other effects on the
  -- same Joker are still eligible, including repeatable round bonuses.
  bogdonoff_marceau=function(s,c)if held_rep(c)then return {repetitions=math.min(20,math.floor(math.max(0,-(G.GAME.dollars or 0))/50))}end end,
  biancolleli_marceau=function(s,c)if held_rep(c)then return {repetitions=math.min(20,math.floor(s.n/5))}end;if c.joker_main then return {mult=25*#H.cards(G.hand,function(v)return not v.debuff end)}end end,
  dacosta_marceau=function(s,c,card)if held_rep(c)then for i,v in ipairs(G.jokers.cards)do if v==card and G.jokers.cards[i+1]then return {repetitions=math.min(20,math.floor(s.n/5))}end end end end,
 }
 local chain={rostros_robados=true,usurpador_divino=true,dacosta_dacosta=true}
 local active=setmetatable({},{__mode='k'})
 function M.begin_normal(d,card)
  if not chain[d.id]then return true end
  if active[card]then return false end
  active[card]=true;return true
 end
 function M.end_normal(d,card)if chain[d.id]then active[card]=nil end end
 function M.routes(d)
  local out={}
  if d.rework and not d.dong_spec then if d.copy_score then out[#out+1]="Fórmula de puntuación explícita"end;if d.copy_reward then out[#out+1]="Recompensa directa explícita"end;return out end
  if d.dong_spec then
   local k=d.dong_partner;local f=d.dong_family~='t'
   if f then out[#out+1]='Reactivaciones habituales de Planetas (sin cargas)'end
   if d.dong_copy and ((f and ({marceau=true,angoulevent=true,silvio=true,melpomene=true,thomazina=true,komar=true,tarlton=true,triboulet=true})[k]) or (not f and (k=='angoulevent' or k=='silvio')))then out[#out+1]='Puntuación/reactivaciones de cartas' end
   if d.dong_copy and ((f and ({colquhoun=true,coryat=true,pablillos=true,servilius=true,bluet=true,sommers=true})[k]) or (not f and ({pablillos=true,servilius=true,sommers=true,archy=true,bluet=true})[k]))then out[#out+1]='Recompensa directa' end
  else
   if B.defs[d.id] then out[#out+1]='Puntuación aislada (lista anterior)'end
   if d.copy_score or score_only[d.id]then out[#out+1]='Fórmula de puntuación explícita' end
   if d.copy_reward or (extra[d.id] and not chain[d.id])then out[#out+1]='Recompensa directa explícita' end
   if chain[d.id]then out[#out+1]='Cadena de copias' end
  end
  return out
 end
 function M.compat(d)if d.rework and not d.dong_spec then return d.copy_score~=nil or d.copy_reward~=nil end;return B.defs[d.id]~=nil or d.copy_reward~=nil or d.copy_score~=nil or extra[d.id]~=nil or d.dong_copy==true or score_only[d.id]~=nil end
 local function framed(R,card,c,fn,...)
  R.enter(card,c);local ok,r=pcall(fn,...);R.leave();if not ok then error(r,0)end;return r
 end
 function M.calculate(d,card,c,R)
  if c.no_blueprint or active[card] or c.retrigger_joker then return end
  active[card]=true
  local ok,result=pcall(function()
   if d.dong_spec then return R.boost(framed(R,card,c,R.copy_effect,d,card,c),c,card,1,true)end
   local s=clone(card.ability.extra)
   local e
   if d.rework then local ctx={};for k,v in pairs(c)do ctx[k]=v end;ctx.blueprint=nil;ctx.blueprint_card=nil;if d.copy_reward then framed(R,card,ctx,d.copy_reward,s,ctx,card)end;if d.copy_score then return R.boost(framed(R,card,ctx,d.copy_score,s,ctx,card),c,card,1,true)end;return end
   -- Preserve Blueprint context for recursive calls; native recursion limit
   -- and the per-source guard jointly prevent circular chains.
   if chain[d.id]then return extra[d.id](s,c,card)end
   local f=d.copy_reward or extra[d.id]
   if f and not c.retrigger_joker then
    local ctx={};for k,v in pairs(c)do ctx[k]=v end
    ctx.blueprint=nil;ctx.blueprint_card=nil
    framed(R,card,ctx,f,s,ctx,card)
   end
   local formula=d.copy_score or score_only[d.id]
   if formula then local ctx={};for k,v in pairs(c)do ctx[k]=v end;ctx.blueprint=nil;local r=framed(R,card,ctx,formula,s,ctx,card);if r then return R.boost(r,c,card,1,true)end end
   if d.rework then return end
   e=B.calculate(d.id,card,c)
   return R.boost(e,c,card,1,true)
  end)
  active[card]=nil
  if not ok then if not M.errors[d.id]then M.errors[d.id]=tostring(result);log('Copia '..d.id..': '..tostring(result))end;return end
  return result
 end
 return M
end
