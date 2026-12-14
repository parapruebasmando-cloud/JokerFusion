-- Compatibility for the exact All in Jest 0.7.4 implementation.
-- Native ordinary Joker values still use AIJ's own ratio and marker. Divine
-- scoring is boosted at the output boundary, never by rewriting recipe state.
local M={}
local installed=setmetatable({},{__mode='k'})
local running_planet=false
local function center(card) return card and card.config and card.config.center end
local function active(card)
 return G and G.jokers and card and card.area==G.jokers and card.added_to_deck~=false and not(card.debuff or card.removed or card.getting_sliced or card.jfus_preview or card.jfus_virtual)
end
function M.supported(smods)
 local aij=smods and smods.Mods and smods.Mods.allinjest
 return aij and aij.version=='0.7.4'
end
function M.count()
 if not M.supported(SMODS) then return 0 end
 local n=0
 for _,card in ipairs(G and G.jokers and G.jokers.cards or {}) do
  local c=center(card)
  if active(card) and c and c.key=='j_aij_dongtong' then n=n+1 end
 end
 return n
end
function M.factor() return 1+M.count() end
local additive={chips=true,chip_mod=true,mult=true,mult_mod=true}
local multiplicative={xmult=true,x_mult=true,Xmult_mod=true,xchips=true,x_chips=true,Xchip_mod=true}
function M.boost(effect,context,card)
 if type(effect)~='table' or not active(card) or not context or context.final_scoring_step or context.repetition or not(context.joker_main or context.individual or context.other_joker) then return effect end
 local f=M.factor();if f==1 then return effect end
 local out={};for k,v in pairs(effect)do out[k]=v end
 for k,v in pairs(effect)do
  if additive[k] or multiplicative[k] then
   if type(v)=='number' and v==v and v~=math.huge and v~=-math.huge or type(v)=='table' and type(to_big)=='function' then
    if not multiplicative[k] or v~=1 then
     -- Big-number implementations may have their own comparison metamethods.
     local ok,result=pcall(function() if multiplicative[k] and type(v)=='table' and v==to_big(1) then return v end;return v*f end)
     if ok and result~=nil then out[k]=result end
    end
   end
  end
 end
 return out
end
-- AIJ stores a ratio marker per card. Reuse it so the original Card.update hook
-- and this fallback cannot multiply the same values twice.
function M.sync_native(smods)
 if not(G and G.jokers and G.GAME and All_in_Jest and type(All_in_Jest.contains_number)=='function' and type(jest_ability_calculate)=='function' and smods and type(smods.find_card)=='function')then return end
 local copies=smods.find_card('j_aij_dongtong') or {};local n=#copies
 local exclusions={x_chips=1,x_mult=1,extra_value=true,rarity=true,card_limit=true}
 for _,card in ipairs(G.jokers.cards or {})do
  local c=center(card);local a=card.ability
  if active(card) and c and not c.jfus_divine and c.dongtong_compat~=false and type(c.config)=='table' and type(a)=='table' and a.set=='Joker' and type(card.remove_from_deck)=='function' and type(card.add_to_deck)=='function' then
   local applied=a.jest_applied;local prev=type(applied)=='table' and applied.j_aij_dongtong or 0
   if type(prev)=='number' and prev>=0 and prev~=n and All_in_Jest.contains_number(c.config,exclusions) then
    a.jest_applied=type(applied)=='table' and applied or {};a.jest_applied.j_aij_dongtong=n
    card:remove_from_deck(true)
    jest_ability_calculate(card,'*',(1+n)/(1+prev),{x_chips=1,x_mult=1,extra_value=true,rarity=true,card_limit=true},nil,false,nil,'ability')
    card:add_to_deck(true)
   end
  end
 end
end
local base_planet={c_mercury=true,c_venus=true,c_earth=true,c_mars=true,c_jupiter=true,c_saturn=true,c_uranus=true,c_neptune=true,c_pluto=true,c_planet_x=true,c_ceres=true,c_eris=true}
local function hand_type(p,c)
 local a=p.ability or {};return type(a.consumeable)=='table' and a.consumeable.hand_type or a.hand_type or c.config and c.config.hand_type
end
local function pack(...)return {n=select('#',...),...}end
local unpack_values=table.unpack or unpack
local function planet_calculate(original,self,card,ctx)
 if ctx and ctx.jfus_dong_managed then return end
 if not active(card) or running_planet or not ctx or not ctx.using_consumeable or ctx.aij_retriggered_consumable or ctx.blueprint or ctx.retrigger_joker or ctx.repetition then return end
 local p=ctx.consumeable;local c=center(p)
 if not c or c.set~='Planet' then return end
 local hand=hand_type(p,c);local n=card.ability and card.ability.extra and card.ability.extra.triggers
 if type(n)~='number' or n~=n or n<1 or n==math.huge then return end;n=math.floor(n)
 running_planet=true
 local result=pack(pcall(function()
  -- For the original planets, level directly: no second consumption of the
  -- same physical card, no second on-use UI flow. Custom use functions and
  -- bulk-use contexts keep their original AIJ route.
  if base_planet[c.key] and type(c.use)~='function' and not ctx.bulk_use and not ctx.bulk and not ctx.bulk_count and hand and G.GAME and G.GAME.hands and G.GAME.hands[hand] and type(level_up_hand)=='function' then
   for i=1,n do
    if SMODS and type(SMODS.calculate_context)=='function' then
     SMODS.calculate_context({using_consumeable=true,consumeable=p,area=ctx.from_area or ctx.area,from_area=ctx.from_area or ctx.area,aij_retriggered_consumable=true,jfus_dongfang_replay=true})
    end
    level_up_hand(p,hand,true,1)
   end
   if type(card_eval_status_text)=='function' and G.C then card_eval_status_text(card,'extra',nil,nil,nil,{message='+'..n..' niveles',colour=G.C.FILTER or G.C.GREEN}) end
   return nil,true
  end
  return original(self,card,ctx)
 end))
 running_planet=false
 if not result[1] then error(result[2],0) end
 return unpack_values(result,2,result.n)
end
local function blind_calculate(original,self,card,ctx)
 if not active(card) or not ctx or ctx.blueprint or ctx.retrigger_joker or ctx.repetition then return end
 local extra=card.ability and card.ability.extra
 if type(extra)~='table' then return end
 if ctx.end_of_round and not ctx.individual and not ctx.game_over then extra.has_doubled=false;return end
 if ctx.aij_before_setting_blind then return original(self,card,ctx) end
 -- The native SMODS event is a fallback if the Lovely injection did not fire.
 if not ctx.setting_blind or extra.has_doubled then return end
 local b=G.GAME and G.GAME.blind
 if not b or b.chips==nil then return end
 if SMODS and SMODS.find_card and #SMODS.find_card('j_aij_fall_of_count_chaligny')>0 then extra.has_doubled=true;return end
 if b.aij_original_chips~=nil and b.aij_original_mult and b.aij_added_chips~=nil and b.in_blind and All_in_Jest and type(All_in_Jest.get_current_blind_mult)=='function' and type(All_in_Jest.ease_blind_requirement)=='function' then
  local context={};for k,v in pairs(ctx)do context[k]=v end;context.aij_before_setting_blind=true
  return original(self,card,context)
 end
 b.chips=b.chips*2;if type(b.mult)=='number' then b.mult=b.mult*2 end
 if b.aij_original_chips~=nil then b.aij_original_chips=b.chips end
 if b.aij_original_mult~=nil then b.aij_original_mult=b.mult or b.aij_original_mult end
 if type(number_format)=='function' then b.chip_text=number_format(b.chips) end
 extra.has_doubled=true
 return true
end
function M.install(smods)
 if not M.supported(smods) or not(G and G.P_CENTERS)then return false end
 local t,f=G.P_CENTERS.j_aij_dongtong,G.P_CENTERS.j_aij_dongfang
 if not(t and f and type(t.calculate)=='function' and type(f.calculate)=='function')then return false end
 if installed[t] and installed[f] then return true end
 -- Registration can precede the external mod's injection; enforce the flag
 -- again once both original centers are present.
 for _,c in pairs(G.P_CENTERS)do if c.jfus_divine then c.dongtong_compat=false end end
 if not installed[t]then local old=t.calculate;t.calculate=function(self,card,ctx)return blind_calculate(old,self,card,ctx)end;installed[t]=true end
 if not installed[f]then local old=f.calculate;f.calculate=function(self,card,ctx)return planet_calculate(old,self,card,ctx)end;installed[f]=true end
 return true
end
return M
