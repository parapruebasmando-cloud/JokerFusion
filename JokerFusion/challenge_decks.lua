-- Run-local Back mechanics. Rewards use the existing persistent claim engine.
return function(D,cfg,mod,log,L,ops)
 local B={};local E,H=D.engine,D.helpers
 local function run() return G and G.GAME and G.STAGES and G.STAGE==G.STAGES.RUN end
 local function state() return run() and G.GAME.jfus_challenge_deck end
 local function key(c) return c and (c.jfus_stored and c.key or c.config and c.config.center and c.config.center.key) end
 local function ability(c) return c and (c.jfus_stored and c.data and c.data.ability or c.ability) end
 local function legendary(k) local v=k and G.P_CENTERS[k];return v and not v.jfus_divine and (v.rarity==4 or v.rarity=='Legendary' or v.rarity=='legendary') end
 local function owned(reserved)
  local out={};for _,c in ipairs(G.jokers and G.jokers.cards or {}) do if not c.removed and not c.getting_sliced and not c.jfus_preview and not c.jfus_virtual then out[#out+1]=c end end
  if reserved then for _,c in ipairs(G.GAME.jfus_reserve or {}) do out[#out+1]=c end end;return out
 end
 local function divine(c) return D.by_key[key(c)] end
 local function eternal(c) local a=ability(c);return a and (a.eternal or a.jfus_lineage_anchor) end
 local function contains_key(k,except)
  for _,c in ipairs(owned(true))do if c~=except and key(c)==k then return true end end;return false
 end
 local function pick(keys,n,stream)
  local pool={};for _,k in ipairs(keys)do pool[#pool+1]=k end;table.sort(pool);local out={}
  for i=1,math.min(n,#pool)do local k=pseudorandom_element(pool,pseudoseed('jfus_back_'..stream));if not k then break end;out[#out+1]=k;for j,v in ipairs(pool)do if v==k then table.remove(pool,j);break end end end;return out
 end
 local function queue(s,k,origin)
  s.rewards[#s.rewards+1]={set='Joker',n=1,keys={k},fusion_ingredient=not not legendary(k),origin=origin,source='Baraja especial'}
 end
 local function safe()
  return run() and G.jokers and G.jokers.config and type(G.jokers.cards)=='table' and G.STATES and (G.STATE==G.STATES.SHOP or G.STATE==G.STATES.BLIND_SELECT or G.STATE==G.STATES.SELECTING_HAND) and not (G.OVERLAY_MENU or G.OVERLAY_TUTORIAL or G.TAROT_INTERRUPT or G.VIEWING_DECK or G.SETTINGS and G.SETTINGS.paused or G.CONTROLLER and (G.CONTROLLER.locked or G.CONTROLLER.dragging and G.CONTROLLER.dragging.target))
 end
 local function save() if type(save_run)=='function' then pcall(save_run) end end
 local function slots(s,n) s.slots=(s.slots or 0)+n end
 function B.bonus_slots() local s=state();return s and ((s.kind=='single' and 5 or 0)+(s.slots or 0)) or 0 end
 function B.chance_multiplier()
  local s=state();if not s or s.kind~='diversity' then return 1 end
  local seen,n={},0;for _,c in ipairs(owned(true))do local k=key(c);if legendary(k) and not seen[k] then seen[k]=true;n=n+1 end end;return 1+.1*n
 end
 function B.kind() local s=state();return s and s.kind end
 function B.prepare(card,pre)
  local s=state();if not s or not card or card.jfus_preview or card.jfus_virtual then return end
  local a=ability(card);if not a then return end
  if divine(card) then
   if s.kind=='eternity' then if not card.jfus_stored and card.set_eternal and not a.eternal then card:set_eternal(true) end;a.eternal=true;a.perishable=nil;a.perish_tally=nil end
   if s.kind=='mortality' and a.jfus_mortal_birth==nil then a.jfus_mortal_birth=s.bosses or 0 end
  end
  if not pre and s.kind=='twins' and legendary(key(card)) and not a.jfus_twins_seen then
   a.jfus_twins_seen=true;queue(s,key(card),'jfus_twins_seen')
  end
 end
 function B.can_receive(k)
  local s=state();if not s or not D.by_key[k] then return true end
  if s.kind=='diversity' and contains_key(k) then return false,'Ya tienes este Divino.' end
  return true
 end
 function B.force_reserve(k)
  local s=state();if not s or s.kind~='single' or not D.by_key[k] then return false end
  for _,c in ipairs(owned(false))do if divine(c) then return true end end;return false
 end
 function B.can_restore(e)
  local s=state();if not s then return true end
  if s.kind=='single' and divine(e) and B.force_reserve(key(e)) then return false,'Solo puedes tener un Divino activo.' end
  if s.kind=='diversity' and divine(e) and contains_key(key(e),e) then return false,'Ya tienes este Divino.' end
  return true
 end
 function B.restricted() return B.kind()~=nil end
 -- The preview, catalogue and commit must agree without consuming game RNG.
 local chaosCache={}
 local function randomFusion(s,a,b)
  local g=ops.graph()
  if not g or not g.cards[a] or not g.cards[b] then return {} end
  local tier=math.min(g.cards[a].tier,g.cards[b].tier)
  local salt=tostring((G.GAME.pseudorandom or {}).seed or g.seed)..'/'..s.fusions..'/'..ops.engine.pair(a,b)
  local goal=math.min(5,tier+1+(ops.engine.hash(salt..'/jump')%5==0 and 1 or 0))
  if chaosCache.graph~=g or chaosCache.run~=s or chaosCache.n~=s.fusions then chaosCache={graph=g,run=s,n=s.fusions} end
  for t=goal,tier+1,-1 do
   if not chaosCache[t] then
    local pool=t==5 and D.keys(cfg.include_modded) or g.pools[t]
    local sorted={}
    for _,k in ipairs(pool) do if G.P_CENTERS[k] then sorted[#sorted+1]=k end end
    table.sort(sorted);chaosCache[t]=sorted
   end
   local pool=chaosCache[t]
   if #pool>0 then
    local i=ops.engine.hash(salt..'/result')%#pool
    for j=0,#pool-1 do
     local k=pool[1+(i+j)%#pool]
     if not (G.GAME.banned_keys or {})[k] and (not D.mode_allows or D.mode_allows(k)) then return {k} end
    end
   end
  end
  return {}
 end
 local function offer(e)
  G.GAME.jfus_choices=G.GAME.jfus_choices or {}
  table.insert(G.GAME.jfus_choices,e)
 end
 local function origin(s)
  local ante=(G.GAME.round_resets or {}).ante or 1
  if s.anchor then
   if ante>s.last_ante then
    for i=s.last_ante+1,ante do queue(s,s.anchor) end
    s.last_ante=ante;save()
   end
  elseif not s.offered then
   local pool,seen={},{}
   for _,k in ipairs(D.keys(cfg.include_modded))do
    local d=D.by_key[k]
    for _,v in ipairs({d.a,d.b})do
     if legendary(v) and not seen[v] and not (G.GAME.banned_keys or {})[v] then seen[v]=true;pool[#pool+1]=v end
    end
   end
   if #pool>0 then
    offer{set='Joker',keys=pick(pool,5,'founder'),n=1,fusion_ingredient=true,founder=true,source='Origen · Elige tu Legendario'}
    s.offered=true;save()
   end
  end
 end
 local function ascend(v)
  local a=ability(v)
  if not a or a.jfus_ascended or not legendary(key(v)) then return end
  local pool={}
  for _,d in ipairs(D.uses(key(v),cfg.include_modded))do pool[#pool+1]=d.key end
  if #pool==0 then a.jfus_ascended=true;return end
  local k=a.jfus_ascension_key
  local valid=false
  for _,candidate in ipairs(pool) do if candidate==k then valid=true;break end end
  if not valid then k=pick(pool,1,'ascend')[1];a.jfus_ascension_key=k end
  if k and ops.transform(v,k) then save() end
 end
 local penalties={
  discards='−1 descarte por ronda',hand='−1 tamaño de mano',slots='−1 espacio de consumible',
  blinds='Ciegas ×1,5',prices='Tienda ×1,5'
 }
 local function possible(p)
  if p=='discards' then return (G.GAME.round_resets.discards or 0)>0 end
  if p=='hand' then return G.hand and G.hand.change_size and G.hand.config.card_limit>1 end
  if p=='slots' then return G.consumeables and G.consumeables.change_size and G.consumeables.config.card_limit>#G.consumeables.cards end
  return true
 end
 local function pact()
  local keys=pick(D.keys(cfg.include_modded),1,'pact')
  if #keys==0 then return end
  local pool={}
  for p in pairs(penalties)do if possible(p)then pool[#pool+1]=p end end
  local p=pick(pool,1,'cost')[1]
  offer{set='Joker',keys=keys,n=1,pact=p,source='Pacto permanente · '..penalties[p]}
 end
 local function charge(s,p)
  if p=='discards' then G.GAME.round_resets.discards=G.GAME.round_resets.discards-1
  elseif p=='hand' then G.hand:change_size(-1)
  elseif p=='slots' then G.consumeables:change_size(-1)
  elseif p=='blinds' then s.blinds=(s.blinds or 1)*1.5
  elseif p=='prices' then
   s.prices=(s.prices or 1)*1.5
   for _,area in pairs({G.shop_jokers,G.shop_booster,G.shop_vouchers})do
    for _,v in ipairs(area.cards or {})do if v.set_cost then v:set_cost()end end
   end
  end
 end
 local baseClaim=E.claim
 function E.claim(k,q)
  local s=state()
  local list=q or G.GAME.jfus_choices or {}
  local e=list[1]
  if not s or not e or not (e.pact or e.founder) then return baseClaim(k,q) end
  if e.pact then
   if k=='jfus_decline_pact' then table.remove(list,1);return true,'Pacto rechazado' end
   if not possible(e.pact)then return false,'No puedes pagar el pacto. Libera espacio o recházalo.' end
  end
  local ok,msg=baseClaim(k,q)
  if ok then
   if e.founder then s.anchor=k;s.last_ante=G.GAME.round_resets.ante or 1 end
   if e.pact then charge(s,e.pact) end
  end
  return ok,msg
 end
 if Card and Card.set_cost then
  local cost=Card.set_cost
  Card.set_cost=function(self,...)
   local r=cost(self,...);local s=state()
   if s and s.prices and self.area and (self.area==G.shop_jokers or self.area==G.shop_booster or self.area==G.shop_vouchers) and (self.cost or 0)>0 then
    self.cost=math.ceil(self.cost*s.prices)
   end
   return r
  end
 end
 function B.resolve(items)
  local s=state();if not s or not B.restricted() or #items~=2 then return {} end
  local a,b=key(items[1]),key(items[2]);if not a or not b then return {} end
  if G.GAME.banned_keys and (G.GAME.banned_keys[a] or G.GAME.banned_keys[b]) then return {} end
  if s.kind=='wild' then return randomFusion(s,a,b) end
  if s.kind=='founder' and (legendary(a) or legendary(b)) and a~=s.anchor and b~=s.anchor then return {} end
  if s.kind=='blood' and (legendary(a) or legendary(b)) and a~=b then return {} end
  if s.kind=='evolution' and (D.by_key[a] or D.by_key[b]) then
   local d=D.by_key[a] or D.by_key[b];local k=D.by_key[a] and b or a;local old=D.by_key[a] and items[1] or items[2]
   if not legendary(k) or eternal(old) then return {} end
   local out,seen={},{};for _,ingredient in ipairs({d.a,d.b})do local v=D.lookup(ingredient,k,cfg.include_modded);if v and v.key~=d.key and not seen[v.key] then out[#out+1]=v.key;seen[v.key]=true end end;return out
  end
  if not legendary(a) and not legendary(b) and not D.by_key[a] and not D.by_key[b] and s.kind~='twins' then return nil end
  if not legendary(a) or not legendary(b) then return {} end
  if s.kind=='twins' and a~=b or s.kind=='diversity' and a==b then return {} end
  local d=D.lookup(a,b,cfg.include_modded);if not d or not B.can_receive(d.key) then return {} end
  return {d.key}
 end
 function B.replacement(items,k)
  local s=state();if not s or s.kind~='single' or not D.by_key[k] then return nil end
  for _,c in ipairs(owned(false))do if divine(c) then if eternal(c) then return false,'El Divino activo es Eterno.' end;return c end end
 end
 function B.fused(k,ingredient_keys)
  local s=state()
  if s and s.kind=='wild' then s.fusions=s.fusions+1;return end
  local d=D.by_key[k];if not s or not d then return end
  if s.kind=='hereditary' then local p=pick({d.a,d.b},1,'heritage')[1];if p then queue(s,p) end
  elseif s.kind=='discovery' then
   if not s.seen[k] then s.seen[k]=true;s.fusions=s.fusions+1;H.money(20);if s.fusions%5==0 then slots(s,1) end end
  elseif s.kind=='eternity' then s.fusions=s.fusions+1;if s.fusions%3==0 then slots(s,1) end end
 end
 function B.apply(kind)
  if G.GAME.jfus_challenge_deck then return end
  G.GAME.jfus_challenge_deck={kind=kind,seen={},fusions=0,bosses=0,rewards={},slots=kind=='blood' and 1 or 0,initial=(kind=='mortality' and 3 or kind=='single' and 1 or 0),jobs={}}
 end
 function B.initialize()
  local s=state()
  if s and s.kind=='founder' then origin(s);return end
  if not s or s.initial==0 then return end
  local keys=D.keys(cfg.include_modded);if #keys==0 then return end
  local selected=pick(keys,s.initial,'initial');for _,k in ipairs(selected)do queue(s,k) end;s.initial=s.initial-#selected
 end
 function B.win(c)
  local s=state();if not s or not c.end_of_round or c.skip_blind or c.game_over or c.individual or c.repetition or c.blueprint or c.retrigger_joker then return end
  if not (c.beat_boss==true or c.beat_boss==nil and G.GAME.blind and G.GAME.blind.boss) then return end
  local stamp=tostring(G.GAME.round_resets and G.GAME.round_resets.ante or 0)..':'..tostring(G.GAME.round or 0)
  if s.last_boss==stamp then return end;s.last_boss=stamp
  for _,v in ipairs(owned(true))do B.prepare(v) end;s.bosses=s.bosses+1
  if s.kind=='contract' then pact()
  elseif s.kind=='chaos' then s.jobs[#s.jobs+1]={kind='chaos',boss=s.bosses}
  elseif s.kind=='mortality' then s.jobs[#s.jobs+1]={kind='mortality',boss=s.bosses}
  elseif s.kind=='challenge' then local keys=pick(D.keys(cfg.include_modded),3,'boss_choice');if #keys>0 then local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q;q[#q+1]={set='Joker',n=1,keys=keys,source='Desafío de los dioses'} end end
 end
 function B.difficulty(c)
  local s=state()
  if s and s.blinds and c.setting_blind and not (c.blueprint or c.repetition or c.retrigger_joker) then
   local b=G.GAME.blind
   local id=tostring(G.GAME.round)..'/'..tostring(G.GAME.round_resets.ante)..'/'..tostring(b and b.name)
   if b and b.chips and s.scaled~=id then
    s.scaled=id;b.chips=b.chips*s.blinds
    if number_format then b.chip_text=number_format(b.chips) end
   end
  end
  if not s or s.kind~='challenge' or not c.setting_blind or c.blueprint or c.repetition or c.retrigger_joker then return end
  local blind=G.GAME.blind;if not blind or not blind.boss then return end
  local stamp=tostring(G.GAME.round_resets and G.GAME.round_resets.ante or 0)..':'..tostring(G.GAME.round or 0)
  if s.last_scaled==stamp then return end;s.last_scaled=stamp
  local n=0;for _,v in ipairs(owned(false))do if divine(v) then n=n+1 end end
  if n>0 then H.scale_boss(H.times and H.times(1,2,n) or 2^n) end
 end
 -- Force removal only for this deck's explicit expiration/duplicate rules. No death
 -- payout is granted until the actual card is removed. Keep the existing reserve API.
 function B.process_jobs()
  local s=state();local j=s and s.jobs[1];if not j then return end
  if j.kind=='mortality' then
   for _,v in ipairs(owned(true))do local d=divine(v);local a=ability(v)
    if d and a and a.jfus_mortal_birth~=nil and j.boss-a.jfus_mortal_birth>=3 then
     if not ops.remove(v) then return end;queue(s,d.a);queue(s,d.b)
    end
   end
  elseif j.kind=='chaos' then
   local options={};for _,v in ipairs(owned(false))do if divine(v) and not eternal(v) then options[#options+1]=v end end
   if #options>0 then
    local v;for _,candidate in ipairs(options)do if ability(candidate).jfus_chaos_job==j.boss then v=candidate;break end end
    v=v or pseudorandom_element(options,pseudoseed('jfus_back_chaos_card'));ability(v).jfus_chaos_job=j.boss;local d=divine(v);local pool,seen={},{}
    for _,ingredient in ipairs({d.a,d.b})do for _,other in ipairs(D.uses(ingredient,cfg.include_modded))do if other.key~=d.key and not seen[other.key] then seen[other.key]=true;pool[#pool+1]=other.key end end end
    local k=j.target;if k and D.mode_allows and not D.mode_allows(k) then k=nil end;k=k or pick(pool,1,'chaos_result')[1];j.target=k;if k and not ops.transform(v,k) then return end
   end
  end
  table.remove(s.jobs,1);save()
 end
 function B.observe()
  local s=state();if not s then return end
  for _,v in ipairs(owned(true))do B.prepare(v) end
  if s.kind=='ascend' then
   for _,v in ipairs(owned(true))do ascend(v) end
  elseif s.kind=='blood' then
   for _,v in ipairs(owned(true))do
    local a=ability(v)
    if a and legendary(key(v)) and not a.jfus_blood then
     a.jfus_blood=true
     if #G.jokers.cards+(G.GAME.joker_buffer or 0)<G.jokers.config.card_limit then
      local gift={set='Joker',n=1,keys={key(v)},fusion_ingredient=true,origin='jfus_blood'}
      if not E.claim(key(v),{gift}) then a.jfus_blood=nil end
     end
    end
   end
  elseif s.kind=='diversity' then
   local seen={};for _,v in ipairs(owned(true))do local d=divine(v);if d then if seen[d.key] then if ops.remove(v) then log('Baraja de diversidad: copia duplicada retirada ('..d.key..')') end else seen[d.key]=true end end end
  elseif s.kind=='single' then
   if ops.flush then ops.flush(s) end
   local seen=false;for _,v in ipairs(owned(false))do if divine(v) then if seen then ops.store(v) else seen=true end end end
  end
 end
 function B.deliver()
  local s=state();if not s or not s.rewards[1] then return false end
  local q=s.rewards;local e=q[1];local k=e.keys[1];if (G.GAME.joker_buffer or 0)>0 then return false end
  if s.kind=='diversity' and not B.can_receive(k) then return false end
  local ok=E.claim(k,q);if ok then save() end;return ok
 end
 local defs={
 {'hereditary','Baraja hereditaria',{'Al fusionar dos {C:legendary}Legendarios{},','recuperas uno de los ingredientes','al azar.'}},
 {'twins','Baraja de los gemelos',{'Cada {C:legendary}Legendario{} que consigas','crea una copia adicional.','Solo puedes fusionar dos','Legendarios iguales.'}},
 {'chaos','Baraja del caos',{'Cada {C:attention}jefe{} derrotado transforma','un Divino al azar en otro que','comparta un ingrediente.','{C:inactive}(Excepto Eternos){}'}},
 {'discovery','Baraja del descubridor',{'Cada fusión Divina distinta','que realices te da {C:money}$20{}.','Cada 5 fusiones distintas añade','{C:attention}+1{} espacio de comodín.'}},
 {'eternity','Baraja de la eternidad',{'Todos tus Divinos son {C:attention}Eternos{}.','Cada 3 fusiones Divinas añade','{C:attention}+1{} espacio de comodín.'}},
 {'mortality','Baraja de la mortalidad',{'Comienza con {C:attention}3 Divinos{} aleatorios.','Cada Divino desaparece después de','3 jefes desde que lo consigues,','y recuperas ambos ingredientes.','{C:inactive}(Incluso Eternos y reservados){}'}},
 {'diversity','Baraja de la diversidad',{'Cada Legendario distinto que tengas','aumenta un {C:green}10%{} relativo la suerte','de encontrar Legendarios.','Sin autofusiones ni Divinos repetidos.'}},
 {'evolution','Baraja de la evolución',{'Fusiona un Divino y un Legendario','para sustituir uno de sus ingredientes.','El nuevo Divino empieza de cero.','{C:inactive}(No transforma Eternos){}'}},
 {'challenge','Baraja del desafío de los dioses',{'Cada jefe derrotado te permite elegir','un {C:attention}Divino{} entre 3 aleatorios.','Cada Divino activo duplica los','puntos necesarios de los jefes.'}},
 {'single','Baraja del dios único',{'Comienza con un Divino aleatorio','y {C:attention}+5{} espacios de comodín.','Solo puedes tener un Divino activo.','Una nueva fusión sustituye al anterior.'}}
 }
 SMODS.Atlas{key='challenge_backs',path='challenge_backs.png',px=71,py=95}
 for i,d in ipairs(defs)do local kind=d[1];SMODS.Back{key='challenge_'..kind,atlas='challenge_backs',pos={x=(i-1)%5,y=math.floor((i-1)/5)},unlocked=true,discovered=true,config={},loc_txt={name=d[2],text=d[3]},apply=function()B.apply(kind)end} end
 local extra={
  {'ascend','Baraja de la ascensión',{'Cada {C:legendary}Legendario{} obtenido se convierte','en un {C:attention}Divino{} aleatorio de su linaje.','Si no hay recetas, lo conservas.'}},
  {'blood','Baraja de gemelos de sangre',{'{C:attention}+1{} espacio de comodín.','Cada {C:legendary}Legendario{} genera otro igual','si hay espacio. Solo puedes crear','Divinos con dos Legendarios iguales.'}},
  {'wild','Baraja del caos de fusión',{'Cada pareja da un comodín al azar','de una rareza superior a la menor.','{C:green}1 de 5{} de subir otra rareza.','Dos {C:legendary}Legendarios{} dan un Divino al azar.'}},
  {'contract','Baraja de los pactos',{'Tras cada {C:attention}ciega jefe{}, puedes aceptar','un {C:attention}Divino{} al azar a cambio de','una penalización permanente.'}},
  {'founder','Baraja del origen',{'Elige un {C:legendary}Legendario{} entre 5.','Recibe otro igual en cada nueva apuesta.','Tus fusiones Divinas deben incluirlo.'}}
 }
 SMODS.Atlas{key='line_backs',path='line_backs.png',px=71,py=95}
 for i,d in ipairs(extra)do
  local kind=d[1]
  SMODS.Back{key='challenge_'..kind,atlas='line_backs',pos={x=i-1,y=0},unlocked=true,discovered=true,config={},loc_txt={name=d[2],text=d[3]},apply=function()B.apply(kind)end}
 end
 local calc=mod.calculate;mod.calculate=function(self,c,...)local r=calc and calc(self,c,...);B.difficulty(c);B.win(c);return r end
 local update=Game.update;local elapsed=0;local previous
 Game.update=function(self,dt,...)
  local r=update(self,dt,...);local s=state();if s~=previous then elapsed=0;previous=s end
  if s then elapsed=elapsed+(dt or 0);if elapsed>=.15 and safe() then elapsed=0;B.initialize();B.observe();B.process_jobs();B.deliver() end end;return r
 end
 if CardArea and CardArea.emplace then local old=CardArea.emplace;CardArea.emplace=function(self,v,...)
  local r=old(self,v,...);if state() and self==G.jokers then for _,card in ipairs(self.cards or {})do if card==v then B.prepare(v);break end end end;return r
 end end
 -- Keep copied cards eligible for the twins bonus, but never repeat on restore.
 if type(copy_card)=='function' then local old=copy_card;copy_card=function(c,...)
  local v=old(c,...);local s=state();if s and v and v~=c and v.ability then v.ability.jfus_blood=nil;v.ability.jfus_ascended=nil;v.ability.jfus_ascension_key=nil;v.ability.jfus_twins_seen=nil;v.ability.jfus_mortal_birth=nil end;return v
 end end
 if Card and Card.set_eternal then local old=Card.set_eternal;Card.set_eternal=function(self,v,...)
  if B.kind()=='eternity' and divine(self) and not v and not self.jfus_preview then return end;return old(self,v,...)
 end end
 if Card then for _,method in ipairs({'start_dissolve','shatter'})do local old=Card[method];if type(old)=='function' then Card[method]=function(self,...)if B.kind()=='eternity' and self.area==G.jokers and divine(self) then return end;return old(self,...)end end end end
 -- Claim admission and reserve routing are optional on the shared reward engine.
 E.deck_receive=B.can_receive;E.deck_force_reserve=B.force_reserve;E.deck_prepare=B.prepare;E.deck_slots=B.bonus_slots
 L.deck_chance_multiplier=B.chance_multiplier
 return B
end
