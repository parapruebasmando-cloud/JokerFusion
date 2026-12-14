-- API 3: shared operations. No game hooks are installed until install().
return function(H)
 local E={}
 function H.live(v) return v and not v.removed and not v.getting_sliced and not v.jfus_preview and not v.jfus_virtual end
 function H.center(v) return v and v.config and v.config.center end
 function H.active(v) return H.live(v) and not v.debuff and G.jokers and v.area==G.jokers and v.added_to_deck~=false end
 function H.cards(area,filter) local out={}; for _,v in ipairs(area and (area.cards or area) or {}) do if H.live(v) and (not filter or filter(v)) then out[#out+1]=v end end; return out end
 function H.pick(list,n,key)
  local pool={}; for _,v in ipairs(list or {}) do pool[#pool+1]=v end
  local out={}; for i=1,math.min(math.max(0,math.floor(n)),#pool) do local j=math.min(#pool,1+math.floor(H.random(key)*#pool)); out[#out+1]=table.remove(pool,j) end; return out
 end
 function H.pool(set,filter)
  local out,seen={},{}
  local function add(v,k)
   if type(v)~='table' then return end
   k=v.key or k
   if k and (not E.allow_new_key or E.allow_new_key(k)) and not seen[k] and not v.hidden and not v.no_collection and v.unlocked~=false and not (G.GAME.banned_keys and G.GAME.banned_keys[k]) and (not filter or filter(v)) then seen[k]=true;out[#out+1]=k end
  end
  local registered_pool=(G.P_CENTER_POOLS or {})[set] or {}
  for _,v in ipairs(registered_pool) do add(v) end
  -- Some mods rebuild consumable pools. Fall back only when the native pool is missing or empty.
  if next(registered_pool)==nil and (set=='Tarot' or set=='Planet' or set=='Spectral') then
   for k,v in pairs(G.P_CENTERS or {}) do if v.set==set and v.consumeable then add(v,k) end end
  end
  table.sort(out); return out
 end
 function H.defer(fn)
  local game=G.GAME
  if not G.E_MANAGER or not H.callable(Event) then if E.log then E.log('No se pudo programar un evento: Event no disponible') end;return false end
  G.E_MANAGER:add_event(Event({trigger='after',delay=0,func=function() if G.GAME==game then local ok,err=pcall(fn); if not ok and E.log then E.log(err) end end; return true end})); return true
 end
 function H.destroy(cards)
  if type(SMODS.destroy_cards)~='function' then return false end
  local valid=H.cards(cards,function(v) return not v.jfus_destroy_pending and not (v.ability and (v.ability.jfus_lineage_anchor or v.ability.eternal)) and not (SMODS.is_eternal and SMODS.is_eternal(v,{destroying_cards=true})) end); if #valid==0 then return false end
  for _,v in ipairs(valid) do v.jfus_destroy_pending=true end
  local queued=H.defer(function() local live=H.cards(valid); for _,v in ipairs(valid) do v.jfus_destroy_pending=nil end; if #live>0 then SMODS.destroy_cards(live) end end); if not queued then for _,v in ipairs(valid) do v.jfus_destroy_pending=nil end end; return queued
 end
 function H.sacrifice(n,key,filter)
  local cards=H.pick(H.cards(G.playing_cards,function(v) return H.face(v) and not v.jfus_destroy_pending and not (v.ability and v.ability.eternal) and not (SMODS.is_eternal and SMODS.is_eternal(v,{destroying_cards=true})) and (not filter or filter(v)) end),n,key)
  if #cards>0 and H.destroy(cards) then return #cards end; return 0
 end
 -- Guaranteed negative consumables are run-owned, not tied to the lifetime of a Joker.
 -- Store the entitlement before scheduling. A failed creation must not eat the reward.
 local function pending_consumables()
  local q=G.GAME.jfus_pending_consumables or {};G.GAME.jfus_pending_consumables=q;return q
 end
 local function contains(area,card)
  for _,v in ipairs(area and area.cards or {}) do if v==card then return true end end
  return false
 end
 local function cleanup(v,area)
  if not v then return end
  if v.added_to_deck and v.remove_from_deck then pcall(v.remove_from_deck,v) end
  if contains(area,v) then
   if area.remove_card then pcall(area.remove_card,area,v) end
   for i=#area.cards,1,-1 do if area.cards[i]==v then table.remove(area.cards,i) end end
  end
  if v.remove then pcall(v.remove,v) end
 end
 function E.deliver_consumable(entry)
  if not (G.GAME and G.consumeables and type(G.consumeables.cards)=='table') then return false end
  local q=pending_consumables();local found
  for i,v in ipairs(q) do if v==entry then found=i;break end end
  if not found then return false end
  local area=G.consumeables;local key=entry.key
  if not key then key=H.pick(H.pool(entry.set),1,entry.stream or 'pending_consumable')[1];entry.key=key end
  if not key or not G.P_CENTERS[key] then return false end
  local v;local ok,err=pcall(function()
   local args={set=entry.set,key=key,area=area,no_edition=true,skip_materialize=true,allow_duplicates=true}
   v=SMODS.create_card(args)
   assert(v and H.center(v) and H.center(v).key==key,'No se creo '..key)
   v:set_edition({negative=true},true,true)
   -- A mod may intercept the old edition-table form; accept the native key form as well.
   if not H.is_negative(v) then v:set_edition('e_negative',true,true) end
   assert(H.is_negative(v),'No se aplico Negativo a '..key)
   if entry.origin then v.ability=v.ability or {};v.ability[entry.origin]=entry.rw719 or true end
   v:add_to_deck();area:emplace(v)
   assert(contains(area,v),'El area de consumibles no recibio '..key)
  end)
  if not ok then
   cleanup(v,area)
   if not entry.reported then entry.reported=true;if E.log then E.log('Premio Negativo pendiente: '..tostring(err)) end end
   return false
  end
  for i,e in ipairs(q) do if e==entry then table.remove(q,i);break end end
  if v.start_materialize then pcall(v.start_materialize,v) end
  if type(card_eval_status_text)=='function' and G.C then pcall(card_eval_status_text,v,'extra',nil,nil,nil,{message='Negativo creado',colour=G.C.GREEN}) end
  return true
 end
 function E.retry_consumables(limit)
  if not (G and G.GAME and G.GAME.jfus_pending_consumables) then return end
  local q=G.GAME.jfus_pending_consumables;local batch={}
  for i=1,math.min(limit or 10,#q) do batch[i]=q[i] end
  for _,entry in ipairs(batch) do
   if not E.deliver_consumable(entry) then
    -- A temporarily unavailable centre must not starve other earned rewards.
    for i,v in ipairs(q) do if v==entry then table.remove(q,i);q[#q+1]=entry;break end end
   end
  end
 end
 function H.queue_negative_consumable(set,key,origin,stream,rw719)
  if not (G and G.GAME) then return false end
  local entry={set=set,key=key,origin=origin,stream=stream,rw719=rw719};local q=pending_consumables();q[#q+1]=entry
  H.defer(function() E.deliver_consumable(entry) end)
  return true
 end
 function H.spawn(set,key,negative,origin)
  if negative and set~='Joker' and G.P_CENTERS[key] and G.P_CENTERS[key].consumeable then return H.queue_negative_consumable(set,key,origin) end
  local area=set=='Joker' and G.jokers or G.consumeables
  if not area or not key or not G.P_CENTERS[key] or (E.allow_new_key and not E.allow_new_key(key)) then return false end
  return H.defer(function()
   if E.allow_new_key and not E.allow_new_key(key) then return end
   if not negative and #area.cards>=area.config.card_limit then return end
   local v;local ok,err=pcall(function()
    v=SMODS.create_card{set=set,key=key,area=area,no_edition=true,skip_materialize=true,allow_duplicates=true}
    assert(v and H.center(v) and H.center(v).key==key,'No se creó '..key)
    if negative then v:set_edition({negative=true},true,true);if not H.is_negative(v) then v:set_edition('e_negative',true,true) end;assert(H.is_negative(v),'No se aplicó Negativo a '..key) end
    if origin then v.ability=v.ability or {};v.ability[origin]=true end;v:add_to_deck();area:emplace(v)
    assert(contains(area,v),'El área no recibió '..key)
   end)
   if not ok then cleanup(v,area);error(err,0) end
   if v.start_materialize then v:start_materialize() end
  end)
 end
 -- Serializable choice rewards. Claims run synchronously only from the UI.
 function H.queue_choice(set,n,negative,source)
  n=math.max(0,math.floor(n)); if n==0 then return false end
  local queue=G.GAME.jfus_choices or {}; G.GAME.jfus_choices=queue
  queue[#queue+1]={set=set,n=n,negative=not not negative,source=source}; return true
 end
 function E.choice_keys(entry)
  local out={}; if not entry then return out end
  if entry.keys then for _,key in ipairs(entry.keys) do local c=G.P_CENTERS[key]; if c and (not E.allow_new_key or E.allow_new_key(key)) and (c.unlocked~=false or entry.fusion_ingredient==true) and (not entry.fusion_ingredient or (c.set=='Joker' and (c.rarity==4 or c.rarity=='Legendary' or c.rarity=='legendary') and not c.jfus_divine)) and (not entry.non_divine or (not c.jfus_divine and c.rarity~='jfus_divine')) and not (G.GAME.banned_keys and G.GAME.banned_keys[key]) then out[#out+1]=key end end; return out end
  for key,c in pairs(G.P_CENTERS or {}) do
   if c.set==entry.set and (not E.allow_new_key or E.allow_new_key(key)) and (not entry.non_divine or (not c.jfus_divine and c.rarity~='jfus_divine')) and c.unlocked~=false and not c.no_collection and not c.hidden and (entry.set~='Joker' or c.discovered) and (not entry.martellino_rarity or ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[c.rarity] and ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[c.rarity]<=entry.martellino_rarity or type(c.rarity)=='number' and c.rarity>=1 and c.rarity<=entry.martellino_rarity) and not (G.GAME.banned_keys and G.GAME.banned_keys[key]) then out[#out+1]=key end
  end; table.sort(out); return out
 end
 function E.claim(key,reward_queue)
  local queue=reward_queue or G.GAME.jfus_choices or {}; local entry=queue[1]; if not entry then return false,'Sin recompensas' end
  if key=='jfus_martellino_alternative' and entry.martellino_alternative then
   if not E.on_alternative or not E.on_alternative(entry) then return false,'El comodín ya no está disponible' end
   table.remove(queue,1);return true,'XMulti aumentado'
  end
  local allowed=false; for _,v in ipairs(E.choice_keys(entry)) do if v==key then allowed=true; break end end
  if not allowed then return false,'Carta no disponible' end
  if E.deck_receive then local ok,why=E.deck_receive(key);if not ok then return false,why end end
  local area=entry.set=='Joker' and G.jokers or G.consumeables
  local full=area and not entry.negative and #area.cards>=area.config.card_limit
  local forced=entry.set=='Joker' and E.deck_force_reserve and E.deck_force_reserve(key)
  local stored=(full or forced) and entry.set=='Joker' and E.can_reserve_reward and E.can_reserve_reward()
  if not area or ((full or forced) and not stored) then return false,'Sin espacio. Puedes reclamar después.' end
  local new; local ok,err=pcall(function()
   new=SMODS.create_card{set=G.P_CENTERS[key].set,key=key,area=area,no_edition=true,skip_materialize=true,allow_duplicates=true}
   assert(new and H.center(new).key==key,'Carta incorrecta')
   if entry.fusion_ingredient then new.bypass_lock=true end
   if entry.negative then new:set_edition({negative=true},true,true) elseif entry.random_edition then local k=H.pick(H.edition_keys(),1,'reward_edition')[1];if k then new:set_edition(k,true,true) end end
   if entry.origin then new.ability=new.ability or {};new.ability[entry.origin]=true end
   if entry.martellino_owner then new.ability=new.ability or {};new.ability.jfus_martellino_owner=entry.martellino_owner end
   if E.deck_prepare then E.deck_prepare(new,true) end
   if not stored then new:add_to_deck();area:emplace(new) end
  end)
  if not ok then if new then pcall(function() if new.added_to_deck then new:remove_from_deck() end; if new.area then new.area:remove_card(new) end; new:remove() end) end; if E.log then E.log(err) end; return false,'No se pudo crear' end
  if stored then new.jfus_reward_stored=true;local good,accepted=pcall(E.reserve_reward,new);if not good or not accepted then pcall(function()new:remove()end);return false,'Reserva llena' end end
  if entry.rw719_pair and E.reward719 then E.reward719(entry,new) end
  if entry.claim_owner then local t=G.GAME.jfus_bian_claims or {};G.GAME.jfus_bian_claims=t;t[entry.claim_owner]=(t[entry.claim_owner] or 0)+1 end
  if entry.claim_owner and E.on_claim then local ok,err=pcall(E.on_claim,entry,new);if not ok and E.log then E.log(err)end end
  entry.n=entry.n-1; if entry.keys then for i,k in ipairs(entry.keys) do if k==key then table.remove(entry.keys,i);break end end end; if entry.n==0 or (entry.keys and #entry.keys==0) then table.remove(queue,1) end
  if not stored and new.start_materialize then new:start_materialize() end; return true,stored and 'Enviado a la reserva' or nil
 end
 function H.tag(key,n,origin)
  if not key or not G.P_TAGS or not G.P_TAGS[key] or type(add_tag)~='function' or not H.callable(Tag) then if E.log then E.log('No se pudo crear etiqueta: '..tostring(key)) end;return false end
  return H.defer(function() for i=1,n do local t=Tag(key);t.jfus_generated_reward=true;if origin then t[origin]=true end;add_tag(t) end end)
 end
 function H.tag_keys(filter)
  local keys={}; for k,v in pairs(G.P_TAGS or {}) do if not v.hidden and not (G.GAME.banned_keys and G.GAME.banned_keys[k]) and (not filter or filter(v,k)) then keys[#keys+1]=k end end; table.sort(keys); return keys
 end
 function H.adjust_round(kind,n)
  if n==0 then return end
  local f=kind=='hands' and ease_hands_played or ease_discard
  if type(f)=='function' then f(n) end
 end
 function H.consume_planet_charges(c)
  if not c.using_consumeable or c.blueprint or c.retrigger_joker or not H.is_planet(c.consumeable) then return end
  local v=c.consumeable; local a=v.ability; local n=a and a.jfus_planet_levels or 0
  if n>0 and H.level_planet(v,n) then a.jfus_planet_levels=nil end
 end
 function H.level(hand,n,card) if hand and G.GAME.hands and G.GAME.hands[hand] and type(level_up_hand)=='function' then level_up_hand(card,hand,true,n); return true end end
 function H.buff(v,field,n)
  if not H.live(v) or not v.ability or n==0 then return false end
  local a=v.ability
  if field=='jfus_perma_reps' and type(a.perma_repetitions)=='number' then
   -- Native field used by Thalia; the legacy Joker Fusion scorer must not count it again.
   a.perma_repetitions=a.perma_repetitions+(a.jfus_perma_reps or 0)+n
   a.jfus_perma_reps=nil
  else a[field]=(a[field] or 0)+n end
  return true
 end
 function H.copy_playing(v,edit)
  if not v or type(copy_card)~='function' or not G.deck then return false end
  G.playing_card=(G.playing_card or 0)+1; local new=copy_card(v,nil,nil,G.playing_card)
  if not new then return false end
  new.jfus_destroy_pending=nil; new.getting_sliced=nil; new.removed=nil
  return H.defer(function()
   if edit then new:set_edition(edit,true,true) end
   new:add_to_deck(); G.deck.config.card_limit=G.deck.config.card_limit+1; G.deck:emplace(new); G.playing_cards[#G.playing_cards+1]=new
   if SMODS.calculate_context then SMODS.calculate_context({playing_card_added=true,cards={new}}) end
  end)
 end
 function H.edition_keys() return H.pool('Edition',function(c) return c.key~='e_base' and c.key~='e_negative' end) end
 -- Native Burglar is intentionally compatible in vanilla, but Joker Fusion's
 -- own copying abilities must not duplicate hands or remove discards.
 function H.copy_allowed(v)
  local d=H.center(v);return H.active(v) and d and d.blueprint_compat and d.key~='j_burglar'
 end
 function H.copy_right(card,c,n)
  local effects={}; local pos
  for i,v in ipairs(G.jokers.cards) do if v==card then pos=i; break end end
  if not pos or not SMODS.blueprint_effect then return end
  for i=pos+1,math.min(#G.jokers.cards,pos+n) do local v=G.jokers.cards[i]; if H.copy_allowed(v) then
   local ctx={}; for k,x in pairs(c) do ctx[k]=x end
   local effect=SMODS.blueprint_effect(card,v,ctx); if effect then effects[#effects+1]=effect end
  end end
  -- `extra` is the native effect chain. Keep each returned effect intact.
  local root,tail; local seen={}; for _,effect in ipairs(effects) do if not seen[effect] then if not root then root=effect else tail.extra=effect end; tail=effect; seen[tail]=true; while type(tail.extra)=='table' and not seen[tail.extra] do tail=tail.extra; seen[tail]=true end; if type(tail.extra)=='table' then tail.extra=nil end end end; return root
 end
 function H.shop_booster(key,price,extra,choose)
  if not SMODS.add_booster_to_shop or not G.shop_booster or not G.P_CENTERS[key] then return false end
  local before={}; for _,v in ipairs(G.shop_booster.cards or {}) do before[v]=true end
  SMODS.add_booster_to_shop(key)
  for _,v in ipairs(G.shop_booster.cards or {}) do if not before[v] then
   v.ability.jfus_pack_price=price; v.ability.extra=(v.ability.extra or 0)+(extra or 0); v.ability.choose=(v.ability.choose or 1)+(choose or 0)
   if v.set_cost then v:set_cost() end; return true
  end end; return false
 end
 function H.scale_fields(card,paths,factor)
  -- Explicit allowlist of numerical ability fields, never arbitrary stats or IDs.
  for _,path in ipairs(paths or {}) do local t=card.ability; for i=1,#path-1 do t=type(t)=='table' and t[path[i]] or nil end; local k=path[#path]; if type(t)=='table' and type(t[k])=='number' then t[k]=t[k]*factor end end
 end
 function H.reveal_deck(n) local out={}; local cards=G.deck and G.deck.cards or {}; for i=#cards,math.max(1,#cards-n+1),-1 do out[#out+1]=cards[i] end; return out end
 -- Declarative passive totals; applied deltas live in run data and are reversible.
 local fields={'joker_slots','hand_size','hands','discards','shop_slots','boosters','vouchers','debt','legendary_bonus','shop_price','shop_nonlegend_price','shop_all_nonlegend_price','shop_nonlegend_nondiv_price','shop_booster_price','shop_free_nonlegend','shop_free_booster'}
 function E.aggregate(D)
  local totals={}; for _,k in ipairs(fields) do totals[k]=0 end
  for _,v in ipairs(G.jokers and G.jokers.cards or {}) do local d=H.center(v); d=d and D.by_key[d.key]
   if H.active(v) and v.ability and v.ability.extra and d and d.passive then local ok,p=pcall(d.passive,v.ability.extra,v); if ok and type(p)=='table' then if D.dong then p=D.dong.passive(v,p)end;for _,k in ipairs(fields) do local x=p[k]; if type(x)=='number' and x==x and math.abs(x)<1e9 then if k=='shop_price' or k=='shop_nonlegend_price' or k=='shop_all_nonlegend_price' or k=='shop_nonlegend_nondiv_price' or k=='shop_booster_price' then if x>0 and (totals[k]==0 or x<totals[k]) then totals[k]=x end else totals[k]=totals[k]+x end end end elseif not ok and E.log then E.log(p) end end
  end; if E.deck_slots then totals.joker_slots=totals.joker_slots+(E.deck_slots() or 0) end
  return totals
 end
 local function delta(area,n) if area and area.change_size then area:change_size(n); return true end end
 function E.reconcile(D)
  if not (G and G.GAME and G.jokers and G.GAME.round_resets) then return end
  local game=G.GAME; local old=game.jfus_passives or {}; game.jfus_passives=old
  local t=E.aggregate(D); if G.hand and G.hand.config and type(G.hand.config.card_limit)=='number' and t.hand_size<0 then t.hand_size=math.max(t.hand_size,1-G.hand.config.card_limit+(old.hand_size or 0)) end; local prior_free_joker=old.shop_free_nonlegend or 0;local prior_free_booster=old.shop_free_booster or 0;local prior_booster=old.shop_booster_price or 0;local prior_price=old.shop_price or 0; local prior_nonlegend=old.shop_nonlegend_price or 0; local prior_all_nonlegend=old.shop_all_nonlegend_price or 0;local prior_dong=old.shop_nonlegend_nondiv_price or 0
  local apply={joker_slots=function(n) return delta(G.jokers,n) end,hand_size=function(n) return delta(G.hand,n) end,
   hands=function(n) game.round_resets.hands=game.round_resets.hands+n; return true end,
   discards=function(n) game.round_resets.discards=game.round_resets.discards+n; return true end,
   shop_slots=function(n) if type(change_shop_size)=='function' then change_shop_size(n); return true end end,
   boosters=function(n) if SMODS.change_booster_limit then SMODS.change_booster_limit(n); return true end end,
   vouchers=function(n) if SMODS.change_voucher_limit then SMODS.change_voucher_limit(n); return true end end,
   debt=function(n) game.bankrupt_at=(game.bankrupt_at or 0)-n; return true end,
   legendary_bonus=function() return true end,shop_price=function() return true end,shop_nonlegend_price=function() return true end,shop_all_nonlegend_price=function() return true end,shop_nonlegend_nondiv_price=function()return true end,shop_booster_price=function()return true end,shop_free_nonlegend=function()return true end,shop_free_booster=function()return true end}
  for _,k in ipairs(fields) do local n=t[k]-(old[k] or 0); if n~=0 then local ok,done=pcall(apply[k],n); if ok and done then old[k]=t[k] elseif not ok and E.log then E.log(k..': '..tostring(done)) end end end
  if prior_free_booster~=(old.shop_free_booster or 0) or prior_booster~=(old.shop_booster_price or 0) then for _,v in ipairs(G.shop_booster and G.shop_booster.cards or {})do if v.set_cost then v:set_cost()end end end
  if prior_free_joker~=(old.shop_free_nonlegend or 0) or prior_price~=(old.shop_price or 0) or prior_nonlegend~=(old.shop_nonlegend_price or 0) or prior_all_nonlegend~=(old.shop_all_nonlegend_price or 0) or prior_dong~=(old.shop_nonlegend_nondiv_price or 0) then for _,v in ipairs(G.shop_jokers and G.shop_jokers.cards or {}) do if v.set_cost then v:set_cost() end end end
 end
 function E.install(D,log)
  E.log=log
  local retry_clock=0
  local update=Game.update; Game.update=function(self,dt,...)
   local r=update(self,dt,...)
   if G and G.STAGES and G.STAGE==G.STAGES.RUN then
    if G.GAME and G.hand and G.hand.config and not G.GAME.jfus_initial_hand_size then G.GAME.jfus_initial_hand_size=G.hand.config.card_limit end; E.reconcile(D)
    retry_clock=retry_clock+(dt or 0)
    if retry_clock>=1 then
     retry_clock=0
     if G.GAME and G.GAME.jfus_pending_consumables and #G.GAME.jfus_pending_consumables>0 then
      -- Retry only outside active scoring and overlays; first delivery uses the event queue.
      local states=G.STATES or {};local state=G.STATE
      if not G.OVERLAY_MENU and state~=nil and (state==states.SELECTING_HAND or state==states.SHOP or state==states.BLIND_SELECT) then E.retry_consumables(10) end
     end
    end
   end
   return r
  end
  local suit=Card.is_suit
  if suit then Card.is_suit=function(self,...) if self.ability and self.ability.jfus_all_suits and not self.debuff then return true end; return suit(self,...) end end
  local cost=Card.set_cost
  if cost then Card.set_cost=function(self,...) local r=cost(self,...); if self.ability and self.ability.jfus_pack_price~=nil and G.shop_booster and self.area==G.shop_booster then self.cost=self.ability.jfus_pack_price end; local p=G.GAME and G.GAME.jfus_passives; if p and G.shop_booster and self.area==G.shop_booster and H.center(self) and H.center(self).set=='Booster' and (p.shop_booster_price or 0)>0 then self.cost=p.shop_booster_price end; if p and H.center(self) and H.center(self).set=='Joker' and G.shop_jokers and self.area==G.shop_jokers then local a=H.center(self);local price=p.shop_price or 0;local r=a.rarity;local ordinary=r==1 or r==2 or r==3 or r=='Common' or r=='Uncommon' or r=='Rare' or r=='common' or r=='uncommon' or r=='rare';local np=p.shop_nonlegend_price or 0;if ordinary and np>0 and (price==0 or np<price) then price=np end;local ap=p.shop_all_nonlegend_price or 0;if r~=4 and r~='Legendary' and r~='legendary' and ap>0 and (price==0 or ap<price) then price=ap end;local dp=p.shop_nonlegend_nondiv_price or 0;if dp>0 and r~=4 and r~='Legendary' and r~='legendary' and not a.jfus_divine and r~='jfus_divine' and (price==0 or dp<price)then price=dp end;if (p.shop_free_nonlegend or 0)>0 and r~=4 and r~="Legendary" and r~="legendary" then self.cost=0 elseif price>0 then self.cost=price end end;if p and (p.shop_free_booster or 0)>0 and G.shop_booster and self.area==G.shop_booster and H.center(self) and H.center(self).set=="Booster" then self.cost=0 end; return r end end
  if CardArea and CardArea.emplace then local emplace=CardArea.emplace; CardArea.emplace=function(self,v,...) local r=emplace(self,v,...); if G.shop_jokers and self==G.shop_jokers and type(self.cards)=='table' and v.set_cost then v:set_cost() end; return r end end
 end
 return E
end
