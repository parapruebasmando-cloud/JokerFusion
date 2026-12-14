-- A native Back; all run-specific fields are saved in G.GAME, never global config.
return function(D,cfg,log,settings)
 local B={}
 settings=settings or {}
 local initial=settings.legendary_deck_start or 10
 local gain=settings.legendary_gain or 1
 function B.apply()
  local game=G.GAME
  if game.jfus_divine_deck then return end
  game.jfus_divine_deck={pending=true,wins=0}
  game.jfus_legendary=game.jfus_legendary or {}
  game.jfus_legendary.chance=initial/100
  -- The native Back.apply runs before all areas are initialized. Queue the
  -- starting gift and retain the update fallback until the area is ready.
  if G.E_MANAGER and type(Event)=='function' then
   G.E_MANAGER:add_event(Event({trigger='after',delay=0,func=function()
    if G.GAME==game then B.grant() end;return true
   end}))
  end
 end
 function B.grant()
  if not (G and G.GAME and G.STAGES and G.STAGE==G.STAGES.RUN) then return end
  local s=G.GAME.jfus_divine_deck
  if not s or not s.pending or not G.jokers or type(G.jokers.cards)~='table' or not G.jokers.config then return end
  -- A persisted marker on the actual Joker also protects against a restored run.
  for _,card in ipairs(G.jokers.cards)do if card.ability and card.ability.jfus_starting_divine then s.pending=false;return end end
  if #G.jokers.cards>=G.jokers.config.card_limit then return end
  local keys=D.keys(cfg.include_modded~=false)
  if #keys==0 then return end
  table.sort(keys)
  if not s.key or not D.by_key[s.key] or not D.available(D.by_key[s.key],cfg.include_modded~=false) then
   s.key=pseudorandom_element(keys,pseudoseed('jfus_divine_deck_start'))
  end
  local v
  local ok,err=pcall(function()
   v=SMODS.create_card{set='Joker',key=s.key,area=G.jokers,no_edition=true,skip_materialize=true,allow_duplicates=true}
   assert(v and v.config and v.config.center and v.config.center.key==s.key,'No se pudo crear el Divino inicial')
   v.ability=v.ability or {};v.ability.jfus_starting_divine=true
   v:add_to_deck();G.jokers:emplace(v)
   s.pending=false
   if v.start_materialize then v:start_materialize() end
  end)
  if not ok then
   -- Avoid retrying endlessly if another mod rejects the card. Keep a log.
   s.pending=false;s.error=tostring(err);log('Baraja divina: '..s.error)
   if v and not v.added_to_deck and v.remove then pcall(v.remove,v) end
  end
 end
 SMODS.Atlas{key='heritage_backs',path='heritage_backs.png',px=71,py=95}
 SMODS.Back{key='divine_trial',unlocked=true,discovered=true,atlas='heritage_backs',pos={x=0,y=0},config={jfus_divine_trial=true},
  loc_txt={name='Baraja del desafío divino',text={'Comienza con un {C:attention}Divino{} aleatorio','y {C:attention}'..initial..'%{} de probabilidad legendaria.','Cada ciega vencida duplica los','puntos de todas las ciegas futuras.','{C:inactive}(+'..gain..' pp por victoria){}'}},apply=function()B.apply()end}
 local update=Game.update
 Game.update=function(self,dt,...)local r=update(self,dt,...);B.grant();return r end
 return B
end
