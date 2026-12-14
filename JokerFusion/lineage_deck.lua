-- A run-local family challenge. Only the starting Divine is eternal.
return function(D,cfg,mod,log)
 local B={}
 local function state() return G and G.GAME and G.GAME.jfus_lineage_deck end
 local function running() return G and G.STAGES and G.STAGE==G.STAGES.RUN and G.GAME end
 local function permitted(k)
  return k and G.P_CENTERS and G.P_CENTERS[k] and not (G.GAME.banned_keys and G.GAME.banned_keys[k])
 end
 function B.active() return not not state() end
 function B.resolve(keys)
  local s=state();if not s or not s.ingredient or #keys~=2 then return {} end
  if keys[1]~=s.ingredient and keys[2]~=s.ingredient then return {} end
  local d=D.lookup(keys[1],keys[2],s.include_modded)
  if d and permitted(keys[1]) and permitted(keys[2]) then return {d.key} end
  return {}
 end
 function B.protected(card)
  local a=card and (card.jfus_stored and card.data and card.data.ability or card.ability)
  return a and a.jfus_lineage_anchor==true
 end
 local function pick(s)
  local keys={}
  for _,d in ipairs(D.list) do
   if not d.legacy and d.a==d.b and D.available(d,s.include_modded) and permitted(d.a) then keys[#keys+1]=d.key end
  end
  table.sort(keys)
  if #keys==0 then return false end
  local d=D.by_key[pseudorandom_element(keys,pseudoseed('jfus_lineage_start'))]
  if not d then return false end
  s.divine=d.key;s.ingredient=d.a;return true
 end
 local function contains(area,c) for _,v in ipairs(area.cards or {}) do if v==c then return true end end return false end
 local function clean(v,area)
  if not v then return end
  if v.added_to_deck and v.remove_from_deck then pcall(v.remove_from_deck,v) end
  if contains(area,v) and area.remove_card then pcall(area.remove_card,area,v) end
  if v.remove then pcall(v.remove,v) end
 end
 function B.grant()
  local s=state();if not running() or not s or not s.pending or not (G.jokers and G.jokers.config and type(G.jokers.cards)=='table') then return false end
  local area=G.jokers
  for _,c in ipairs(area.cards) do if B.protected(c) then s.pending=false;return true end end
  for _,c in ipairs(G.GAME.jfus_reserve or {}) do if B.protected(c) then s.pending=false;return true end end
  if #area.cards+(G.GAME.joker_buffer or 0)>=area.config.card_limit then return false end
  if s.divine and D.mode_allows and not D.mode_allows(s.divine) then s.divine=nil;s.ingredient=nil end
  if not s.divine and not pick(s) then return false end
  local v;local ok,err=pcall(function()
   v=SMODS.create_card{set='Joker',key=s.divine,area=area,no_edition=true,skip_materialize=true,allow_duplicates=true}
   assert(v and v.config and v.config.center and v.config.center.key==s.divine,'Divino inicial incorrecto')
   v.ability=v.ability or {}
   if v.set_eternal then v:set_eternal(true) end
   v.ability.eternal=true;v.ability.perishable=nil;v.ability.perish_tally=nil;v.ability.jfus_lineage_anchor=true
   v:add_to_deck();area:emplace(v);assert(contains(area,v),'No se incorporo el Divino inicial')
  end)
  if not ok then clean(v,area);if not s.reported then s.reported=true;log('Baraja del linaje: '..tostring(err)) end;return false end
  s.pending=false;s.reported=nil
  if v.start_materialize then pcall(v.start_materialize,v) end
  return true
 end
 function B.apply()
  if state() then return end
  G.GAME.jfus_lineage_deck={pending=true,include_modded=cfg.include_modded~=false,rewards={}}
 end
 function B.win(c)
  local s=state();if not s or not running() or not c.end_of_round or c.individual or c.repetition or c.blueprint or c.retrigger_joker or c.game_over or c.skip_blind then return end
  if not (c.beat_boss==true or (c.beat_boss==nil and G.GAME.blind and G.GAME.blind.boss)) then return end
  if not s.ingredient and not pick(s) then return end
  local stamp=tostring(G.GAME.round_resets and G.GAME.round_resets.ante or 0)..':'..tostring(G.GAME.round or 0)
  if s.last_boss==stamp then return end
  s.last_boss=stamp;s.rewards=s.rewards or {};s.rewards[#s.rewards+1]={set='Joker',n=1,keys={s.ingredient},negative=false,fusion_ingredient=true,source='Baraja del linaje'}
 end
 function B.deliver()
  local s=state();if not running() or not s or s.pending or not (s.rewards and s.rewards[1]) then return false end
  if not (G.STATES and (G.STATE==G.STATES.SHOP or G.STATE==G.STATES.BLIND_SELECT or G.STATE==G.STATES.SELECTING_HAND)) or G.OVERLAY_MENU or G.OVERLAY_TUTORIAL or G.TAROT_INTERRUPT or G.VIEWING_DECK or (G.SETTINGS and G.SETTINGS.paused) or (G.CONTROLLER and (G.CONTROLLER.locked or (G.CONTROLLER.dragging and G.CONTROLLER.dragging.target))) then return false end
  local area=G.jokers;if not (area and area.config and type(area.cards)=='table') then return false end
  if #area.cards+(G.GAME.joker_buffer or 0)>=area.config.card_limit then
   if (G.GAME.joker_buffer or 0)>0 or not D.engine.can_reserve_reward or not D.engine.can_reserve_reward() then return false end
  end
  local ok=D.engine.claim(s.ingredient,s.rewards)
  if ok and type(save_run)=='function' then pcall(save_run) end
  return ok
 end
 SMODS.Back{key='lineage_trial',unlocked=true,discovered=true,atlas='heritage_backs',pos={x=1,y=0},config={jfus_lineage_trial=true},
  loc_txt={name='Baraja del linaje',text={'Comienza con una autofusión {C:attention}Divina{}','aleatoria y {C:attention}Eterna{}.','Cada {C:attention}jefe{} derrotado crea su','ingrediente {C:legendary}Legendario{} original.','Solo puedes fusionar parejas que','incluyan ese Legendario.'}},apply=function() B.apply() end}
 local calc=mod.calculate
 mod.calculate=function(self,c,...)
  local r=calc and calc(self,c,...);B.win(c);return r
 end
 local update=Game.update;local elapsed=0;local prior
 Game.update=function(self,dt,...)
  local r=update(self,dt,...);local s=state()
  if s~=prior then elapsed=0;prior=s end
  if s and (s.pending or (s.rewards and s.rewards[1])) then
   elapsed=elapsed+(dt or 0)
   if elapsed>=.25 then elapsed=0;B.grant();B.deliver() end
  end
  return r
 end
 -- Retain native Eternal even if an external sticker effect tries to remove it.
 if Card and type(Card.set_eternal)=='function' then
  local old=Card.set_eternal
  Card.set_eternal=function(self,v,...)
   if B.protected(self) and not v then return end
   return old(self,v,...)
  end
 end
 -- Also guard direct destruction animations used by some third-party cards.
 -- Do not hook Card.remove: selling/moving/teardown must retain their native lifecycle.
 if Card then
  for _,name in ipairs({'start_dissolve','shatter'}) do
   local old=Card[name]
   if type(old)=='function' then
    Card[name]=function(self,...)
     if running() and state() and self.area==G.jokers and B.protected(self) then return end
     return old(self,...)
    end
   end
  end
 end
 return B
end
