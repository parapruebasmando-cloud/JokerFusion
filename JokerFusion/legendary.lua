-- Persistent chance per actual Joker offer in shop or booster.
return function(mod,cfg,log,settings)
 local L={}
 settings=settings or {}
 local initial=(settings.legendary_start or 1)/100
 local gain=(settings.legendary_gain or 1)/100
 local function run() return G and G.GAME and G.STAGE==G.STAGES.RUN end
 local function state()
  if not run() then return end
  G.GAME.jfus_legendary=G.GAME.jfus_legendary or {chance=initial}
  local s=G.GAME.jfus_legendary
  if s.shop_version~=3 then
   s.shop_version=3
   for _,source in ipairs({'shop','pack'}) do
    for _,field in ipairs({'rolls','hits','spawned','empty','overridden','fallback','natural','scan','errors','recovered'}) do s[source..'_'..field]=0 end
   end
  end
  return s
 end
 local function legendary(c) return c and c.set=='Joker' and (c.rarity==4 or c.rarity=='Legendary' or c.rarity=='legendary') end
 local function eligible(c,k)
  return legendary(c) and not c.jfus_divine and not c.no_collection and not (c.no_pool_flag and (c.no_pool_flag==true or (G.GAME.pool_flags or {})[c.no_pool_flag])) and not c.no_doe and not c.demo and not (G.GAME.banned_keys and G.GAME.banned_keys[k])
 end
 local function pool()
  local keys={}
  for k,c in pairs(G.P_CENTERS or {}) do if eligible(c,k) then keys[#keys+1]=k end end
  table.sort(keys); return keys
 end
 -- Prefer the game's pool, but do not let its default Soul/duplicate restrictions
 -- silently cancel a successful fusion-shop roll. Check explicit bans and mod gates.
 local function shop_pool(source)
  local append=source=='pack' and 'buf' or 'sho'
  local out,seen={},{}
  if type(get_current_pool)=='function' then
   local ok,keys=pcall(get_current_pool,'Joker',nil,true,append)
   if ok and type(keys)=='table' then
    for _,k in ipairs(keys) do
     if type(k)=='string' and not seen[k] and eligible(G.P_CENTERS[k],k) then
      seen[k]=true; out[#out+1]=k
     end
    end
   end
  end
  if #out>0 then table.sort(out); return out,false end
  for k,c in pairs(G.P_CENTERS or {}) do
   if eligible(c,k) then
    local allowed=true
    if c.in_pool then
     local ok,result=pcall(c.in_pool,c,{source=append,legendary=true})
     allowed=ok and result~=false
    end
    if allowed and (not c.pool_flag or (G.GAME.pool_flags or {})[c.pool_flag]) then out[#out+1]=k end
   end
  end
  table.sort(out); return out,true
 end
 local function random_key(stream)
  local keys=pool(); if #keys==0 then return end
  return pseudorandom_element(keys,pseudoseed(stream))
 end
 function L.chance() local s=state(); return math.max(0,math.min(1,((s and s.chance or initial)+(G and G.GAME and G.GAME.jfus_passives and G.GAME.jfus_passives.legendary_bonus or 0))*(L.deck_chance_multiplier and L.deck_chance_multiplier() or 1))) end
 function L.boost(boss)
  local s=state(); if not s then return end
  s.chance=math.min(1,s.chance+gain)
  if boss then s.boss_wins=(s.boss_wins or 0)+1 end
  local deck=G.GAME.jfus_divine_deck
  if deck then deck.wins=(deck.wins or 0)+1 end
 end
 local blind_amount=get_blind_amount
 if type(blind_amount)=='function' then
  get_blind_amount=function(...)
   local base=blind_amount(...)
   local s=state()
   local deck=s and G.GAME.jfus_divine_deck
   local long=s and G.GAME.jfus_long_run
   local n=deck and (deck.wins or 0) or (s and s.boss_wins or 0)
   local rate=deck and 2 or 1.25
   if long and (long.difficulty or long.enabled) and not deck then
    n=long.wins or 0
    rate=long.rate or 1.5
   end
   if n<=0 or base==0 then return base end
   local factor=type(to_big)=='function' and to_big(rate)^n or rate^n
   local result=base*factor
   if type(result)~='number' then return result end
   -- Leave room for downstream blind multipliers on native Lua numbers.
   -- Big-number mods use their own exponent range above.
   return math.floor(math.min(1e300,result))
  end
 end
 function L.record_key(k)
  local s=state(); if s and not s.first and k and legendary(G.P_CENTERS[k]) then s.first=k end
 end
 function L.record(card)
  local c=card and card.config and card.config.center
  if card and not card.jfus_preview and not card.jfus_virtual and c then L.record_key(c.key) end
 end
 local add=Card.add_to_deck
 Card.add_to_deck=function(self,from_debuff,...)
  local r=add(self,from_debuff,...)
  if not from_debuff and self.added_to_deck then L.record(self) end
  return r
 end
 -- Existing saves: earliest currently owned legendary is best available proxy.
 local function recover_first()
  local s=state(); if not s or s.first then return end
  for _,card in ipairs(G.jokers and G.jokers.cards or {}) do L.record(card); if s.first then return end end
  for _,entry in ipairs(G.GAME.jfus_reserve or {}) do local c=G.P_CENTERS[entry.key]; if legendary(c) then s.first=entry.key; return end end
 end
 local calc=mod.calculate
 mod.calculate=function(self,context,...)
  local r=calc and calc(self,context,...)
  if context.end_of_round and not context.skip_blind and not context.game_over and not context.individual and not context.repetition and not context.blueprint and not context.retrigger_joker then
   local s=state()
   if s then
    local round=G.GAME.round or 0
    local ante=G.GAME.round_resets and G.GAME.round_resets.ante or 0
    local stamp=tostring(ante)..':'..tostring(round)
    if s.last_round~=stamp then
     s.last_round=stamp; local long=G.GAME.jfus_long_run; if long and (long.difficulty or long.enabled) and long.last_win_round~=round then long.last_win_round=round;long.wins=(long.wins or 0)+1 end; L.boost(context.beat_boss==true or (context.beat_boss==nil and G.GAME.blind and G.GAME.blind.boss))
    end
   end
  end
  return r
 end
 -- Observe actual offers, not create_card calls: mods may retain a private
 -- generator, preselect a key, or use a completely different construction path.
 local checked=setmetatable({},{__mode='k'})
 local restored=setmetatable({},{__mode='k'})
 local loading_depth=0
 local function source_of(area)
  if not run() or not area or type(area.cards)~='table' then return end
  if area==G.shop_jokers then return 'shop' end
  if area==G.pack_cards then return 'pack' end
 end
 local function center(card) return card and card.config and card.config.center end
 local function inc(s,source,field) local k=source..'_'..field;s[k]=(s[k] or 0)+1 end
 local function promote(card,key)
  local old=center(card);local target=G.P_CENTERS[key]
  if not target or type(card.set_ability)~='function' then return false,'set_ability unavailable' end
  local old_bypass=card.bypass_lock
  local old_param_bypass=card.params and card.params.bypass_lock
  local ab=card.ability or {};local eternal,perishable,rental,tally,couponed=ab.eternal,ab.perishable,ab.rental,ab.perish_tally,ab.couponed
  local ok,err=pcall(function()
   card.bypass_lock=true
   if card.params then card.params.bypass_lock=true end
   card:set_ability(target,true,false)
   -- Existing offer retains its edition and compatible native stickers.
   if eternal and target.eternal_compat and card.set_eternal then card:set_eternal(true) end
   if perishable and target.perishable_compat and card.set_perishable then card:set_perishable(true);card.ability.perish_tally=tally or card.ability.perish_tally end
   if rental and card.set_rental then card:set_rental(true) end
   if couponed and card.ability then card.ability.couponed=true end
   if card.set_cost then card:set_cost() end
  end)
  if not ok then
   card.bypass_lock=old_bypass
   if card.params then card.params.bypass_lock=old_param_bypass end
   if center(card)~=old and old then pcall(card.set_ability,card,old,true,false) end
   return false,err
  end
  local c=center(card);return legendary(c) and not c.jfus_divine,'center was replaced'
 end
 -- Cryptid 0.5.17c Long Boi schedules a write to ability.extra.monster
 -- in its set_ability callback. Converting the same object before that
 -- event runs can erase extra (e.g. a vanilla legendary) and crash later.
 -- Queue our conversion behind its initialization in the same base queue.
 -- Do not touch a bought/removed/changed card or a closed pack.
 local function promote_safely(area,card,key,done)
  local old=center(card)
  if not old or old.key~='j_cry_longboi' then
   local ok,err=promote(card,key);done(ok,err);return
  end
  if not (G.E_MANAGER and type(G.E_MANAGER.add_event)=='function' and type(Event)=='function') then
   done(false,'Long Boi: no event manager; conversion skipped');return
  end
  local game=G.GAME
  G.E_MANAGER:add_event(Event({trigger='immediate',func=function()
   if not run() or G.GAME~=game then return true end
   local present=false
   if source_of(area) then
    for _,v in ipairs(area.cards) do if v==card then present=true;break end end
   end
   if not present or center(card)~=old or card.added_to_deck or card.removed or card.jfus_preview or card.jfus_virtual or not eligible(G.P_CENTERS[key],key) then
    done(false,'Long Boi: offer changed before deferred conversion');return true
   end
   local ok,err=promote(card,key);done(ok,err);return true
  end}))
 end
 function L.inspect_offer(area,card,path)
  local source=source_of(area);local c=center(card)
  if not source or loading_depth>0 or not c or c.set~='Joker' or c.jfus_divine or card.added_to_deck or card.jfus_preview or card.jfus_virtual or card.removed then return card end
  if restored[card] or checked[card] then return card end
  checked[card]={game=G.GAME,source=source}
  local record=checked[card];local s=state()
  inc(s,source,'rolls');if path=='scan' then inc(s,source,'scan') end
  local was_legendary=legendary(c)
  if was_legendary then inc(s,source,'natural') end
  if pseudorandom('jfus_legendary_offer_'..source)>=L.chance() then return card end
  inc(s,source,'hits')
  if was_legendary then inc(s,source,'spawned');record.hit=true;record.key=c.key;return card end
  local keys,fallback=shop_pool(source)
  if #keys==0 then inc(s,source,'empty');log('Joker Fusion: tirada '..source..' acertada sin candidatos');return card end
  if fallback then inc(s,source,'fallback') end
  local key=pseudorandom_element(keys,pseudoseed('jfus_legendary_offer_key_'..source))
  promote_safely(area,card,key,function(ok,err)
   if ok then inc(s,source,'spawned');record.hit=true;record.key=key
   else inc(s,source,'overridden');inc(s,source,'errors');log('Joker Fusion: error al convertir oferta '..source..': '..tostring(err)) end
  end)
  return card
 end
 -- A delayed booster callback can outlive its CardArea (CardArea:remove
 -- clears cards). Never resurrect the closed area or insert into another pack.
 -- Only discard unowned, registered orphan offers, after the caller finishes.
 local pending_orphans=setmetatable({},{__mode='k'})
 local function contains(list,card)
  for _,v in pairs(list or {}) do if v==card then return true end end
  return false
 end
 local function discard_late_offer(area,card)
  if not card or pending_orphans[card] or card.added_to_deck or card.removed then return end
  if not (G and G.E_MANAGER and type(Event)=='function' and G.E_MANAGER.add_event) then return end
  local game=G.GAME
  pending_orphans[card]=true
  G.E_MANAGER:add_event(Event({trigger='after',delay=0,blocking=false,blockable=false,func=function()
   pending_orphans[card]=nil
   if not G or G.GAME~=game or card.added_to_deck or card.removed then return true end
   if card.area and type(card.area.cards)=='table' then return true end
   if contains(G.playing_cards,card) then return true end
   -- Check actual membership, not just the area's pointer on the card.
   for _,a in pairs(G.I and G.I.CARDAREA or {}) do
    if contains(a.cards,card) then return true end
   end
   if contains(G.I and G.I.CARD,card) and type(card.remove)=='function' then
    if card.area and type(card.area.cards)~='table' then card.area=nil end
    local ok,err=pcall(card.remove,card)
    if not ok then log('Joker Fusion: limpieza de oferta tardia: '..tostring(err)) end
   end
   return true
  end}))
 end
 -- Normal shop and Buffoon/mixed Joker packs, including forced-key offers.
 -- CardArea:load is guarded separately so continuing a save never rerolls it.
 if CardArea and type(CardArea.emplace)=='function' then
  local emplace=CardArea.emplace
  CardArea.emplace=function(self,card,...)
   if type(self.cards)~='table' then
    -- This is an invalid destination, not a new offer. Do not roll or call
    -- native emplace, which would index #self.cards and crash.
    if G and self==G.pack_cards then discard_late_offer(self,card) end
    return
   end
   L.inspect_offer(self,card,'emplace')
   return emplace(self,card,...)
  end
 end
 if type(Card.load)=='function' then
  local load_card=Card.load
  Card.load=function(self,...)
   local r=load_card(self,...);restored[self]=true;return r
  end
 end
 if CardArea and type(CardArea.load)=='function' then
  local load_area=CardArea.load
  CardArea.load=function(self,...)
   loading_depth=loading_depth+1
   local ok,r=pcall(load_area,self,...)
   loading_depth=loading_depth-1
   if not ok then error(r,0) end
   for _,card in ipairs(self.cards or {}) do restored[card]=true end
   return r
  end
 end
 -- Fallback for Steamodded contexts and mods that bypass emplace entirely.
 local base_calc=mod.calculate
 mod.calculate=function(self,context,...)
  local r=base_calc and base_calc(self,context,...)
  if context.modify_shop_card then L.inspect_offer(G.shop_jokers,context.card,'context') end
  if context.modify_booster_card then L.inspect_offer(G.pack_cards,context.card,'context') end
  return r
 end
 local function scan(area)
  if not area then return end
  for _,card in ipairs(area.cards or {}) do
   L.inspect_offer(area,card,'scan')
   local record=checked[card]
   if record and record.hit and not record.lost and record.game==G.GAME and not legendary(center(card)) then
    record.lost=true;local s=state();inc(s,record.source,'overridden')
    -- Recover once at the final area, without another random roll. If a mod
    -- keeps replacing it, leave it alone and retain the diagnostic.
    local c=center(card)
    if c and c.set=='Joker' and not c.jfus_divine and not card.added_to_deck and record.key and eligible(G.P_CENTERS[record.key],record.key) then
     promote_safely(area,card,record.key,function(ok) if ok then inc(s,record.source,'recovered') end end)
    end
    log('Joker Fusion: otro sistema sustituyo un legendario tras su generacion ('..record.source..')')
   end
  end
 end
 local update=Game.update
 Game.update=function(self,dt,...)
  local r=update(self,dt,...)
  if run() then recover_first();scan(G.shop_jokers);scan(G.pack_cards) end
  L.refresh_diagnostics()
  return r
 end
 local diagnostic={chance='Sin partida activa',shop='Tienda: sin partida',pack='Sobres: sin partida',detail=''}
 L.diagnostic=diagnostic
 function L.refresh_diagnostics()
  local s=state()
  if not s then diagnostic.chance='Sin partida activa';diagnostic.shop='Tienda: sin partida';diagnostic.pack='Sobres: sin partida';diagnostic.detail='';return end
  diagnostic.chance=string.format('Legendarios: %.2f%% (tienda y sobres)',L.chance()*100)
  local function line(source,name)
   return string.format('%s: Tiradas %d | Aciertos %d | Creados %d',name,s[source..'_rolls'],s[source..'_hits'],s[source..'_spawned'])
  end
  diagnostic.shop=line('shop','Tienda');diagnostic.pack=line('pack','Sobres')
  diagnostic.detail=string.format('Sin pool: %d | Sustituidos/fallos: %d | Recuperados: %d | Rescate: %d',s.shop_empty+s.pack_empty,s.shop_overridden+s.pack_overridden,(s.shop_recovered or 0)+(s.pack_recovered or 0),s.shop_scan+s.pack_scan)
 end
 function L.diagnostics() L.refresh_diagnostics();return diagnostic.shop..' | '..diagnostic.pack..' | '..diagnostic.detail end
 function L.first_key()
  recover_first(); local s=state(); if not s then return end
  if s.first and eligible(G.P_CENTERS[s.first],s.first) then return s.first end
  return random_key('jfus_first_legendary')
 end
 function L.room()
  return run() and G.jokers and #G.jokers.cards+(G.GAME.joker_buffer or 0)<G.jokers.config.card_limit
 end
 SMODS.Atlas{key='legendary_spectral',path='legendary_spectral.png',px=71,py=95}
 SMODS.Consumable{key='destino',set='Spectral',atlas='legendary_spectral',pos={x=0,y=0},cost=5,unlocked=true,discovered=true,hidden=false,no_collection=true,in_pool=function() return false end,
  loc_txt={name='Destino',text={'Aumenta en {C:attention}1 punto porcentual{}','la probabilidad en tienda y sobres Joker.','Actual: {C:attention}#1#%{}'}},
  loc_vars=function() return {vars={string.format('%.2f',L.chance()*100)}} end,
  can_use=function() return run() and L.chance()<1 end,
  use=function() local s=state(); if s then s.chance=math.min(1,s.chance+0.01) end end}
 SMODS.Consumable{key='eco_primordial',set='Spectral',atlas='legendary_spectral',pos={x=1,y=0},cost=5,unlocked=true,discovered=true,hidden=false,no_collection=true,in_pool=function() return false end,
  loc_txt={name='Eco primordial',text={'Crea una copia del {C:legendary}primer{}','{C:legendary}legendario{} obtenido en esta partida.','Si no tienes historial, crea uno aleatorio.','{C:inactive}(Necesita un espacio de comodin){}'}},
  can_use=function() return L.room() and #pool()>0 end,
  use=function()
   if not L.room() then return end
   local k=L.first_key(); if not k then return end
   local ok,err=pcall(function()
    local card=SMODS.create_card{set='Joker',area=G.jokers,key=k,skip_materialize=true,no_edition=true,allow_duplicates=true}
    assert(card and card.config.center.key==k,'Legendario incorrecto')
    card:add_to_deck(); G.jokers:emplace(card); L.record(card)
    if card.start_materialize then card:start_materialize() end
   end)
   if not ok then log('Eco primordial: '..tostring(err)) end
  end}
 return L
end
