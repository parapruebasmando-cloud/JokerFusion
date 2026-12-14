-- Fifth reviewed batch. Exact recipe IDs retained; old progress is not reused.
return function(H,D,defs)
 local M={}
 local function clean(c)return H.clean_event(c)end
 local function val(s,k,d)local v=s[k];if v==nil then return d end;return v end
 local function fmt(n)if type(n)=='number' and n%1~=0 and math.abs(n)<1e9 then return (string.format('%.6f',n):gsub('0+$',''):gsub('%.$',''):gsub('%.',','))end;return type(number_format)=='function' and number_format(n) or tostring(n)end
 local function boost(card,k,n)return D.dong.amount(card,nil,k,n)end
 local function field(id,label,default,key,min,max,integer)return {id=id,label=label,default=default,key=key,min=min,max=max,integer=integer}end
 local function add(id,name,state,desc,calculate,copy,passive,vars,fields,reward)
  defs[id]={name=name,state=state,desc=desc,calculate=calculate or function()end,copy_score=copy,copy_reward=reward,passive=passive,vars=vars or function()return {}end,studio_fields=fields or {},studio_revision='rw070.5',eternal_compat=true}
 end
 local function key(v)return (H.center(v)or {}).key end
 local function rank(v)return not H.stone(v) and H.rank(v)end
 local function numbered(v)local r=rank(v);return type(r)=='number' and r>=2 and r<=10 end
 local function face(v)local r=rank(v);return type(r)=='number' and r>=11 and r<=13 end
 local function vouchers()local n=0;for _,v in pairs(G and G.GAME and G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
 local function owners(id)return H.cards(G and G.jokers,function(v)return H.active(v) and key(v)=='j_jfus_div_'..id end)end
 local function repeat_play(n,c)if n>0 and c.repetition and c.cardarea==G.play and c.other_card and not c.other_card.debuff and not c.retrigger_joker and not c.end_of_round then return {repetitions=n}end end
 local function is_rare(v)local r=(H.center(v)or {}).rarity;return r==3 or r=='Rare' or r=='rare' end
 local function contains(area,v)for _,p in ipairs(area and area.cards or {})do if p==v then return true end end;return false end
 local function left()return (G.GAME.current_round or {}).hands_left or 0 end
 local function get_spec_count()return #H.cards(G and G.consumeables,function(v)return (H.center(v)or {}).set=='Spectral'end)end
 local function probability(card,n,d,stream)
  if SMODS and SMODS.pseudorandom_probability then return SMODS.pseudorandom_probability(card,'jfus_rw75_'..stream,n,d,'jfus_rw75_'..stream)end
  return H.random('rw75_'..stream)<n*((G.GAME.probabilities or {}).normal or 1)/d
 end
 local function probvars(card,n,d,stream)
  if card and SMODS and SMODS.get_probability_vars then local ok,a,b=pcall(SMODS.get_probability_vars,card,n,d,'jfus_rw75_'..stream);if ok and a~=nil and b~=nil then return fmt(a),fmt(b)end end
  return fmt(n*((G and G.GAME and G.GAME.probabilities or {}).normal or 1)),fmt(d)
 end
 -- 1: actual owned vouchers, not purchases, no stored counter.
 local function grew_reps(s)return val(s,'rw75_reps',2)+math.floor(vouchers()/val(s,'rw75_vouchers',4))*val(s,'p1_gain',1)end
 local function grew_score(s,c)return repeat_play(grew_reps(s),c)end
 add('killigrew_angoulevent','Angougrew',{rw75_reps=2,rw75_vouchers=4,p1_gain=1},
  {'Las cartas anotan {C:attention}#1#{} veces adicionales,','más {C:attention}#4#{} por cada {C:attention}#2# Vales{} que poseas.','{C:inactive,s:0.85}(Actualmente #3# reactivaciones){}'},grew_score,grew_score,nil,
  function(s,card)return {fmt(boost(card,'repetitions',val(s,'rw75_reps',2))),fmt(val(s,'rw75_vouchers',4)),fmt(boost(card,'repetitions',grew_reps(s))),fmt(boost(card,'repetitions',val(s,'p1_gain',1)))}end,
  {field('base','Reactivaciones base',2,'rw75_reps',0,100,true),field('step','Vales por reactivación',4,'rw75_vouchers',1,1000,true),field('current','Reactivaciones actuales',2),field('p1_gain','Reactivaciones por grupo de vales',1,'p1_gain',0,100,true)})
 -- 2: native dissolve and native exact copy. Wait for the slot to be released
 -- before restoring, then start the next destruction. No copied death events.
 local restored=setmetatable({},{__mode='k'})
 local pending=setmetatable({},{__mode='k'})
 -- Copy before the native dissolve starts: after that point the source may
 -- already be sliced, removed from its area, or have lost its edition state.
 local function snapshot(owner,p)
  local d=H.center(p);local a=p and p.ability
  if not d or (d.set~='Joker' and (not a or a.set~='Joker')) or p==owner or not a or a.jfus_rw74_sold or type(copy_card)~='function' then return end
  local seen=restored[p];if not seen then seen=setmetatable({},{__mode='k'});restored[p]=seen end
  if seen[owner] then return seen[owner] end
  local ok,new=pcall(copy_card,p,nil,nil,nil,false)
  if not ok or not new then if D.engine.log then D.engine.log('Angoussini copia: '..tostring(new))end;return end
  local slots=tonumber(a.card_limit) or tonumber(p.edition and p.edition.card_limit) or (H.is_negative(p) and 1 or 0)
  local entry={card=new,slots=slots,done=false,restored=false};seen[owner]=entry
  return entry
 end
 local function discard_snapshot(entry)
  if entry and not entry.done then entry.done=true;if entry.card and entry.card.remove then pcall(entry.card.remove,entry.card)end end
 end
 local function restore_after_removal(owner,p,entry,callback)
  if not entry or entry.queued or entry.done then return false end
  if not(G and G.E_MANAGER and H.callable(Event))then discard_snapshot(entry);return false end
  entry.queued=true
  local game=G.GAME;local attempts=0
  G.E_MANAGER:add_event(Event({trigger='after',delay=0,blocking=false,blockable=false,func=function()
   if G.GAME~=game then discard_snapshot(entry);return true end
   attempts=attempts+1
   -- Do not block the native dissolve animation. A cancelled destruction
   -- must not create a duplicate or award money.
   if contains(G.jokers,p)then
    if attempts<900 then return false end
    discard_snapshot(entry);if callback then callback(false,false)end;return true
   end
   local area=G.jokers;local new=entry.card
   local limit=area and area.config and area.config.card_limit or 0
   local ok,err=pcall(function()
    if not area or #area.cards+(G.GAME.joker_buffer or 0)>=limit+math.max(0,entry.slots)then discard_snapshot(entry);return end
    new.getting_sliced=nil;new.removed=nil;new.jfus_destroy_pending=nil;new.destroyed=nil;new.dissolve=nil
    if new.ability then new.ability.jfus_rw74_sold=nil;new.ability.jfus_rarity_counted=nil end
    new:add_to_deck();area:emplace(new);entry.restored=true;entry.done=true
    if new.start_materialize then new:start_materialize()end
    if H.active(owner) and owner.juice_up then owner:juice_up(0.3,0.1)end
   end)
   if not ok then discard_snapshot(entry);if D.engine.log then D.engine.log('Angoussini restauracion: '..tostring(err))end end
   if callback then callback(true,entry.restored)end
   return true
  end}));return true
 end
 local function restore(owner,p)
  if not p or not contains(G.jokers,p) then return false end
  local entry=snapshot(owner,p)
  -- The initiating owner has already reserved its own copy; native destruction
  -- notifications must not schedule a second copy of that same card.
  if not entry or entry.chain then return false end
  return restore_after_removal(owner,p,entry)
 end
 local function sacrifice_chain(owner,n)
  if n<=0 or not H.active(owner) or pending[owner] then return end
  pending[owner]=true
  if not H.defer(function()
   pending[owner]=nil
   if not H.active(owner)then return end
   local target;for i=#G.jokers.cards,1,-1 do local p=G.jokers.cards[i];if p~=owner and H.live(p)then target=p;break end end
   if not target or target.jfus_destroy_pending or (target.ability and (target.ability.eternal or target.ability.jfus_lineage_anchor)) or (SMODS.is_eternal and SMODS.is_eternal(target,owner)) or not target.start_dissolve then return end
   local entry=snapshot(owner,target);if not entry or entry.done or entry.queued then return end
   entry.chain=true;pending[owner]=true
   local sale=target.sell_cost or 0
   -- Do not premark getting_sliced: native hooks can use it to reject a
   -- second destruction. The pending guard prevents duplicate initiation.
   local ok,err=pcall(target.start_dissolve,target,{G.C and G.C.MONEY},nil,1)
   if not ok then pending[owner]=nil;discard_snapshot(entry);if D.engine.log then D.engine.log('Angoussini destruccion: '..tostring(err))end;return end
   if not restore_after_removal(owner,target,entry,function(destroyed,recreated)
    pending[owner]=nil
    if destroyed then H.money(sale);sacrifice_chain(owner,n-1)else local seen=restored[target];if seen then seen[owner]=nil end end
   end)then pending[owner]=nil end
  end)then pending[owner]=nil end
 end
 add('angoulevent_pellesini','Angoussini',{rw75_times=3},
  {'Cuando un {C:attention}comodín{} es {C:red}destruido{},','crea una copia exacta.','{C:inactive,s:0.85}(Debe haber espacio){}','','Al seleccionar una ciega, destruye el','comodín del extremo derecho y gana','su {C:money}valor de venta{} {C:attention}#1#{} veces.','{C:inactive,s:0.85}No se destruye a sí mismo.{}'},
  function(s,c,card)if not clean(c)then return end;if c.joker_type_destroyed and not c.selling_card then restore(card,c.card)end;if c.setting_blind then sacrifice_chain(card,val(s,'rw75_times',3))end end,nil,nil,
  function(s)return {fmt(val(s,'rw75_times',3))}end,{field('times','Destrucciones por ciega',3,'rw75_times',0,30,true)})
 -- 3: temporary hand-size bonus; the threshold grows after each crossing.
 local function stone_score(s,c)return repeat_play(val(s,'rw75_reps',2),c)end
 local function stone_passive(s)return {hand_size=val(s,'rw75_size',1)+val(s,'rw75_extra_size',0)}end
 local function stone_goal(s)return val(s,'rw75_goal',val(s,'rw75_start',14))end
 local function stone_reset(s)s.rw75_progress=0;s.rw75_extra_size=0;s.rw75_goal=val(s,'rw75_start',14)end
 add('touchstone_angoulevent','Angoustone',{rw75_reps=2,rw75_size=1,rw75_start=14,rw75_step=7,rw75_gain=1,rw75_extra_size=0,rw75_progress=0},
  {'Las cartas anotan {C:attention}#1#{} veces adicionales.','{C:money}+#2# tamaño de mano{}.','','Cada {C:attention}#3# anotaciones{} aumenta el','{C:money}tamaño de mano{} en {C:money}#4#{} y la próxima','meta en {C:attention}#5#{} anotaciones.','{C:inactive,s:0.85}(#6#/#3#; +#7# tamaño de mano total){}','{C:inactive,s:0.85}El progreso se reinicia cada ronda.{}'},
  function(s,c)
   if clean(c)then
    if c.setting_blind or H.round_end(c)then stone_reset(s);D.engine.reconcile(D)
    elseif H.played(c)then s.rw75_progress=val(s,'rw75_progress',0)+1;local goal=stone_goal(s);local changed=false
     while s.rw75_progress>=goal do s.rw75_progress=s.rw75_progress-goal;s.rw75_extra_size=val(s,'rw75_extra_size',0)+val(s,'rw75_gain',1);goal=goal+val(s,'rw75_step',7);changed=true end
     s.rw75_goal=goal;if changed then D.engine.reconcile(D)end
    end
   end;return stone_score(s,c)
  end,stone_score,stone_passive,
  function(s,card)return {fmt(boost(card,'repetitions',val(s,'rw75_reps',2))),fmt(boost(card,'hand_size',val(s,'rw75_size',1))),fmt(stone_goal(s)),fmt(boost(card,'hand_size',val(s,'rw75_gain',1))),fmt(val(s,'rw75_step',7)),fmt(val(s,'rw75_progress',0)),fmt(boost(card,'hand_size',stone_passive(s).hand_size)),fmt(val(s,'rw75_start',14))}end,
  {field('reps','Reactivaciones adicionales',2,'rw75_reps',0,100,true),field('size','Tamaño de mano inicial adicional',1,'rw75_size',0,100,true),field('goal','Meta actual de anotaciones',14),field('gain','Tamaño de mano ganado por meta',1,'rw75_gain',0,100,true),field('step','Aumento de meta',7,'rw75_step',1,10000,true),field('progress','Anotaciones hacia la meta',0),field('total','Tamaño de mano adicional total',1),field('start','Meta inicial de anotaciones',14,'rw75_start',1,100000,true)})
 -- 4: only actually won blinds contribute; reset the total at the boss.
 local function bozo_passive(s)return {hands=val(s,'rw75_hands',2)}end
 local function bozo_pool(d)return d.set=='Joker' and not d.jfus_divine and d.rarity~='jfus_divine' and not d.no_pool_flag and not d.no_doe and not d.demo end
 add('bozo_bebe','Bozébé',{rw75_hands=2,rw75_step=5,rw75_left=0,rw75_paid=false},
  {'{C:blue}+#1# manos{}.','','Por cada {C:blue}#2# manos sobrantes{} acumuladas','en esta apuesta, crea un comodín','{C:dark_edition}Negativo{} aleatorio al derrotar al jefe.','{C:inactive,s:0.85}(Manos acumuladas: #3#){}'},
  function(s,c)if not clean(c)then return end;if c.setting_blind then s.rw75_paid=false end;if H.round_end(c)and not s.rw75_paid then s.rw75_paid=true;s.rw75_left=val(s,'rw75_left',0)+math.max(0,left());if H.boss_win(c)then local n=math.floor(s.rw75_left/val(s,'rw75_step',5));if SMODS.add_card then for i=1,n do SMODS.add_card({set='Joker',edition='e_negative'})end else H.random_spawn('Joker',n,true,'rw75_bozo_bebe',bozo_pool)end;s.rw75_left=0 end end end,nil,bozo_passive,
  function(s,card)return {fmt(boost(card,'hands',val(s,'rw75_hands',2))),fmt(val(s,'rw75_step',5)),fmt(val(s,'rw75_left',0))}end,
  {field('hands','Manos adicionales',2,'rw75_hands',0,100,true),field('step','Manos sobrantes por Negativo',5,'rw75_step',1,10000,true),field('progress','Manos sobrantes acumuladas',0)})
 -- 5: native AIJ Saluto pack and native Perkeo copying. Sources snapshotted.
 local function rare_pack(s,card)
  local epoch=G.GAME.jfus_rw_shop_epoch or 0;if s.rw75_shop_epoch==epoch then return end;s.rw75_shop_epoch=epoch
  H.defer(function()
   if not G.shop_booster or not SMODS.add_booster_to_shop then return end
   local k;local old=G.GAME.aij_rare_packs_rate;G.GAME.aij_rare_packs_rate=1
   if type(get_pack)=='function'then local ok,v=pcall(get_pack,'jfus_rw75_perkeoluto','aij_rare');if ok and v then k=v.key end end
   G.GAME.aij_rare_packs_rate=old
   if not k or not (G.P_CENTERS[k]or {}).key then local keys=H.pool('Booster',function(d)return d.kind=='aij_rare' or (d.key or ''):match('^p_aij_rare_')end);k=H.pick(keys,1,'rw75_saluto')[1]end
   if k then local pack=SMODS.add_booster_to_shop(k);if pack and pack.ability then pack.ability.couponed=true;pack.ability.jfus_pack_price=0;if pack.set_cost then pack:set_cost()end;pack.cost=0 end end
  end)
 end
 local function copy_consumables(s,c,card)
  if not clean(c)or not c.ending_shop then return end
  local pool=H.cards(G.consumeables,function(v)return H.consumable_key(v)~=nil end);if #pool==0 then return end
  local count=#H.cards(G.jokers,is_rare)*val(s,'p1_copies',1)
  for i=1,count do local source=H.pick(pool,1,'rw75_perkeoluto')[1];local center=H.center(source)
   if source and center then
    if type(copy_card)=='function'then H.defer(function()
     if not G.consumeables then return end;local new=copy_card(source,nil,nil,nil,false)
     if new then new.getting_sliced=nil;new.removed=nil;new:set_edition({negative=true},true,true);new:add_to_deck();G.consumeables:emplace(new);if new.start_materialize then new:start_materialize()end end
    end)else H.queue_negative_consumable(center.set,center.key,'jfus_rw75_perkeoluto')end
   end
  end
 end
 add('perkeo_saluto','Perkeoluto',{rw75_shop_epoch=-1,p1_copies=1},
  {'Crea un {C:rare}Paquete Raro{} gratis','en cada tienda.','','Al salir de la tienda, crea #2# copias','{C:dark_edition}Negativa{} de un consumible aleatorio','que poseas por cada comodín {C:rare}Raro{}','que tengas.','{C:inactive,s:0.85}(Actualmente #1# copias){}'},
  function(s,c,card)if clean(c)and c.starting_shop then rare_pack(s,card)end;copy_consumables(s,c,card)end,nil,nil,
  function(s)return {fmt(#H.cards(G and G.jokers,is_rare)*val(s,'p1_copies',1)),fmt(val(s,'p1_copies',1))}end,{field('copies','Copias por rareza actual',0),{id="p1_copies",key="p1_copies",label="Copias por comodín raro",default=1,min=0,max=20,integer=true}},copy_consumables)
 defs.perkeo_saluto.acquire=function(s,card)if G and G.GAME and G.STATES and G.STATE==G.STATES.SHOP then rare_pack(s,card)end end
 -- 6: one buff per physical discard, even with Yoritong's repeated contexts.
 add('thalia_thalia','Thalia²',{rw75_group=1,rw75_single=5},
  {'Cada carta {C:red}descartada{} gana','{C:attention}+#1# reactivación{} permanentemente.','','Si descartas una sola carta, gana','{C:attention}+#2# reactivaciones{} en su lugar.'},
  function(s,c)if clean(c)and c.pre_discard and not c.hook then local cards=c.full_hand or {};local n=#cards==1 and val(s,'rw75_single',5)or val(s,'rw75_group',1);local seen={};for _,p in ipairs(cards)do if not seen[p]and H.live(p)then seen[p]=true;H.buff_card(p,0,0,n)end end end end,nil,nil,
  function(s,card)return {fmt(boost(card,'repetitions',val(s,'rw75_group',1))),fmt(boost(card,'repetitions',val(s,'rw75_single',5)))}end,
  {field('group','Reactivaciones por carta en descarte múltiple',1,'rw75_group',0,100,true),field('single','Reactivaciones en descarte individual',5,'rw75_single',0,100,true)})
 -- 7: dynamic penalty follows owned physical Jokers; engine enforces minimum 1.
 local function other_count(card)local n=0;for _,v in ipairs(H.cards(G and G.jokers))do if v~=card then n=n+1 end end;return n end
 local function xin_passive(s,card)return {joker_slots=val(s,'rw75_slots',8),hand_size=-val(s,'rw75_loss',1)*other_count(card)}end
 add('xinmo_xinmo','Xinmo²',{rw75_slots=8,rw75_loss=1},
  {'{C:dark_edition}+#1# espacios de comodín{}.','','{C:money}-#2# tamaño de mano{} por cada otro','comodín que poseas.','{C:inactive,s:0.85}(Tamaño de mano mínimo: 1 por esta habilidad){}'},nil,nil,xin_passive,
  function(s,card)return {fmt(boost(card,'joker_slots',val(s,'rw75_slots',8))),fmt(boost(card,'hand_size',val(s,'rw75_loss',1)))}end,
  {field('slots','Espacios de comodín',8,'rw75_slots',0,100,true),field('loss','Tamaño de mano perdido por otro comodín',1,'rw75_loss',0,100,true)})
 -- 8: run-level selection batch doubles actual hands, never base round reset.
 local function bebe_apply(c)
  if not(G and G.GAME and G.GAME.current_round)or not clean(c)then return end
  local game=G.GAME;local round=game.current_round;local epoch=game.jfus_round_epoch or 0
  if c.setting_blind then game.jfus_bebe_applied_epoch=nil;return end
  if not c.first_hand_drawn then return end
  if game.jfus_bebe_applied_epoch==epoch then return end
  local factor=1;for _,v in ipairs(owners('bebe_bebe'))do factor=factor*val(v.ability.extra,'rw75_factor',2)end
  if factor>1 then
   game.jfus_bebe_applied_epoch=epoch
   H.adjust_round('hands',math.max(0,round.hands_left or 0)*(factor-1))
  end
 end
 add('bebe_bebe','Bébé²',{rw75_factor=2},
  {'Al seleccionar una ciega, multiplica','tus {C:blue}manos{} por {C:blue}#1#{}.'},function(s,c)bebe_apply(c)end,nil,nil,
  function(s)return {fmt(val(s,'rw75_factor',2))}end,{field('factor','Multiplicador de manos',2,'rw75_factor',1,10,true)})
 -- 9: native Silver edition applied before scoring, count complete deck.
 local function silver(v)return v.edition and (v.edition.key=='e_aij_silver' or v.edition.aij_silver)end
 local function silver_count()return #H.cards(G and G.playing_cards,silver)end
 local function hardy_total(s)return H.times(1,val(s,'rw75_x',1.2),silver_count())end
 local function hardy_score(s,c)if c.joker_main then return {xmult=hardy_total(s)}end end
 local function enhanced(p)if SMODS.get_enhancements then local a=SMODS.get_enhancements(p);return type(a)=='table'and next(a)~=nil end;return H.enhanced(p)end
 add('hardy_laurel','Hardyrel',{rw75_x=1.2},
  {'Las cartas mejoradas que anoten','obtienen edición {C:aij_silver}Plata{} si no tienen','otra edición.','','{X:mult,C:white}X#1#{} Multi por cada carta con edición','{C:aij_silver}Plata{} en tu baraja.','{C:inactive,s:0.85}(Actualmente {}{X:mult,C:white}X#2#{}{C:inactive,s:0.85} Multi){}'},
  function(s,c)if clean(c)and c.before and G.P_CENTERS.e_aij_silver then for _,p in ipairs(c.scoring_hand or {})do if H.live(p)and not p.debuff and not p.edition and enhanced(p)and p.set_edition then p:set_edition('e_aij_silver',true,true)end end end;return hardy_score(s,c)end,hardy_score,nil,
  function(s,card)return {fmt(boost(card,'xmult',val(s,'rw75_x',1.2))),fmt(boost(card,'xmult',hardy_total(s)))}end,
  {field('x','XMulti por carta Plata',1.2,'rw75_x',1,10,false),field('total','XMulti total',1)})
 -- 10: previous final chips only, reset per blind. Copies read the same value.
 local function tarl_amount(s)local prev=val(s,'rw75_previous',0);if prev==0 then return 0 end;return H.times(prev,val(s,'rw75_factor',2),math.max(0,left()))end
 local function tarl_score(s,c)if c.joker_main then return {chips=tarl_amount(s)}end end
 add('bebe_tarlton','Tarlbé',{rw75_hands=2,rw75_factor=2,rw75_previous=0},
  {'{C:blue}+#1# manos{}.','','Otorga {C:chips}+Fichas{} iguales a las fichas','de la mano anterior de esta ronda.','Cada {C:blue}mano restante{} multiplica esta','bonificación por {C:attention}#2#{}.','{C:inactive,s:0.85}(Fichas anteriores: #3#){}'},
  function(s,c)if clean(c)then if c.setting_blind then s.rw75_previous=0 elseif c.after and hand_chips~=nil then s.rw75_previous=hand_chips end end;return tarl_score(s,c)end,tarl_score,function(s)return {hands=val(s,'rw75_hands',2)}end,
  function(s,card)return {fmt(boost(card,'hands',val(s,'rw75_hands',2))),fmt(val(s,'rw75_factor',2)),fmt(val(s,'rw75_previous',0))}end,
  {field('hands','Manos adicionales',2,'rw75_hands',0,100,true),field('factor','Factor por mano restante',2,'rw75_factor',1,10,false),field('previous','Fichas de la mano anterior',0)})
 -- 11: managed in the existing Dongfang replay engine (including Blueprint).
 add('dongfang_bluet','Bluetfang',{rw75_spectrals=1,rw75_planet_reps=1},
  {'Al seleccionar una ciega, crea {C:attention}#1#{} carta','{C:spectral}Espectral{} {C:dark_edition}Negativa{}.','','Los {C:planet}Planetas{} se activan {C:attention}#2#{} vez adicional','por cada {C:spectral}Espectral{} que tengas.','{C:inactive,s:0.85}(Actualmente #3# reactivaciones){}'},
  function(s,c)if clean(c)and c.setting_blind then H.random_spawn('Spectral',val(s,'rw75_spectrals',1),true,'rw75_bluetfang')end end,nil,nil,
  function(s,card)return {fmt(boost(card,'repetitions',val(s,'rw75_spectrals',1))),fmt(boost(card,'repetitions',val(s,'rw75_planet_reps',1))),fmt(boost(card,'repetitions',val(s,'rw75_planet_reps',1)*get_spec_count()))}end,
  {field('spectrals','Espectrales por ciega',1,'rw75_spectrals',0,100,true),field('reps','Reactivaciones por Espectral',1,'rw75_planet_reps',0,100,true),field('current','Reactivaciones actuales de Planetas',0)})
 -- 12: each voucher × each physical Joker on the right; source excluded.
 local function right_count(card)local found,n=false,0;for _,v in ipairs(H.cards(G and G.jokers))do if found then n=n+1 end;if v==card then found=true end end;return n end
 local function kill_total(s,card)return H.times(1,val(s,'rw75_x',1.5),vouchers()*right_count(card))end
 local function kill_score(s,c,card)if c.joker_main then return {xmult=kill_total(s,card)}end end
 add('killigrew_pompey','Killipom',{rw75_x=1.5},
  {'Cada comodín a la derecha de este','otorga {X:mult,C:white}X#1#{} Multi por cada {C:attention}Vale{}','que poseas.','{C:inactive,s:0.85}(Actualmente {}{X:mult,C:white}X#2#{}{C:inactive,s:0.85} Multi){}'},kill_score,kill_score,nil,
  function(s,card)return {fmt(boost(card,'xmult',val(s,'rw75_x',1.5))),fmt(boost(card,'xmult',kill_total(s,card)))}end,
  {field('x','XMulti por pareja de Vale y comodín',1.5,'rw75_x',1,10,false),field('total','XMulti total',1)})
 -- 13: stable highest-level reference, physical transformations after scoring.
 local function best_hand()
  local hs=G and G.GAME and G.GAME.hands or {};local names,used={},{}
  for _,k in ipairs(G and G.handlist or {})do if hs[k]then names[#names+1]=k;used[k]=true end end
  local remaining={};for k in pairs(hs)do if not used[k]then remaining[#remaining+1]=k end end;table.sort(remaining);for _,k in ipairs(remaining)do names[#names+1]=k end
  local best,bestkey;for _,k in ipairs(names)do local h=hs[k];if h.visible~=false and (not best or (h.level or 1)>(best.level or 1))then best=h;bestkey=k end end;return best,bestkey
 end
 local function melp_score(s,c)if H.played(c)and face(c.other_card)then local h=best_hand();if h then return {chips=h.chips or 0,mult=h.mult or 0}end end end
 local pending_faces=setmetatable({},{__mode='k'})
 add('melpomene_melpomene','Melpomene²',{rw75_num=1,rw75_den=3},
  {'Cada {C:attention}figura{} que anote otorga las','{C:chips}Fichas{} y el {C:mult}Multi{} base de tu','mano de póker de mayor nivel.','','Las cartas numeradas que anoten tienen','{C:green}#1# de #2#{} de convertirse en una','{C:attention}Jota, Reina o Rey{} al terminar la mano.'},
  function(s,c,card)
   if clean(c)then
    if c.before then pending_faces[card]={}end
    if H.played(c)and numbered(c.other_card)then local p=c.other_card;local q=pending_faces[card]or {};pending_faces[card]=q;if not q[p]and probability(card,val(s,'rw75_num',1),val(s,'rw75_den',3),'melp')then q[p]=H.pick({'Jack','Queen','King'},1,'rw75_melp_rank')[1]end end
    if c.after then local q=pending_faces[card]or {};pending_faces[card]=nil;for p,r in pairs(q)do if H.live(p)and numbered(p)and SMODS.change_base then SMODS.change_base(p,nil,r)end end end
   end;return melp_score(s,c)
  end,melp_score,nil,function(s,card)local a,b=probvars(card,val(s,'rw75_num',1),val(s,'rw75_den',3),'melp');return {a,b}end,
  {field('num','Probabilidad: numerador',1,'rw75_num',0,100,true),field('den','Probabilidad: denominador',3,'rw75_den',1,100,true)})
 -- 14: permanent accumulated Chips, half the printed base chips per annotation.
 local function thom_score(s,c)if H.played(c)and numbered(c.other_card)then return {chips=val(s,'rw75_chips',0)}end end
 add('thomazina_thomazina','Thomazina²',{rw75_chips=0,rw75_percent=50},
  {'Cada carta numerada que anote otorga','{C:chips}+#1# Fichas{}.','','Aumenta esta bonificación permanentemente','en el {C:chips}#2#%{} de sus fichas base','cada vez que anota.'},
  function(s,c)if clean(c)and H.played(c)and numbered(c.other_card)then local p=c.other_card;s.rw75_chips=val(s,'rw75_chips',0)+(p.base and p.base.nominal or rank(p))*val(s,'rw75_percent',50)/100 end;return thom_score(s,c)end,thom_score,nil,
  function(s,card)return {fmt(boost(card,'chips',val(s,'rw75_chips',0))),fmt(val(s,'rw75_percent',50))}end,
  {field('chips','Fichas acumuladas',0),field('percent','Porcentaje de fichas base que acumula',50,'rw75_percent',0,10000,false)})
 -- 15: one physical card played, one permanent increment after the hand.
 add('thalia_bebe','Bebéthalia',{rw75_hands=3,rw75_reps=1},
  {'{C:blue}+#1# manos{}.','','Si juegas una sola carta, esta gana','{C:attention}+#2# reactivación{} permanentemente','después de anotar.'},
  function(s,c)if clean(c)and c.after and #(c.full_hand or {})==1 then local p=c.full_hand[1];for _,v in ipairs(c.scoring_hand or {})do if v==p and not p.debuff and H.live(p)then H.buff_card(p,0,0,val(s,'rw75_reps',1));break end end end end,nil,function(s)return {hands=val(s,'rw75_hands',3)}end,
  function(s,card)return {fmt(boost(card,'hands',val(s,'rw75_hands',3))),fmt(boost(card,'repetitions',val(s,'rw75_reps',1)))}end,
  {field('hands','Manos adicionales',3,'rw75_hands',0,100,true),field('reps','Reactivaciones permanentes por mano',1,'rw75_reps',0,100,true)})
 -- 16: use the existing isolated Blueprint route rather than running arbitrary
 -- original calculations twice. Incompatible targets and recursive copies excluded.
 local yu_running=false
 local function append(root,tail,e,seen)
  while type(e)=='table'and not seen[e]do
   seen[e]=true;local part={};for k,v in pairs(e)do if k~='extra'or type(v)~='table'then part[k]=v end end
   if tail then tail.extra=part else root=part end;tail=part;e=e.extra
  end;return root,tail
 end
 local function yu_total(s)return H.times(1,val(s,'rw75_x',.8),#H.cards(G and G.jokers,function(v)return v.edition~=nil end))end
 local function yu_score(s,c)if c.joker_main then return {xmult=yu_total(s)}end end
 add('you_zhan_you_zhan','Yu Sze²',{rw75_x=.8},
  {'Los demás comodines sin edición','repiten una vez sus efectos copiables.','','{X:mult,C:white}X#1#{} Multi por cada comodín','con edición que poseas.','{C:inactive,s:0.85}No repite crecimiento ni efectos estructurales.{}'},yu_score,nil,nil,
  function(s)return {fmt(val(s,'rw75_x',.8))}end,{field('x','XMulti por comodín con edición',.8,'rw75_x',.01,1,false)})
 local unpacker=table.unpack or unpack
 local function pack(...)return {n=select('#',...),...}end
 local function yu_install()
  -- Main installs this after the Dongfang/Dongtong hook. This avoids scaling
  -- an already scaled copied effect a second time in the enclosing hook.
  if M.yu_installed or not D.dong.installed or not (Card and Card.calculate_joker and SMODS.blueprint_effect)then return end
  M.yu_installed=true;local old=Card.calculate_joker
  Card.calculate_joker=function(self,c,...)
   local original=pack(old(self,c,...))
   if not(c and G and G.GAME and G.jokers)or c.blueprint or c.no_blueprint or c.retrigger_joker or c.retrigger_joker_check or yu_running or self.edition or key(self)=='j_jfus_div_you_zhan_you_zhan' or not H.copy_allowed(self)then return unpacker(original,1,original.n)end
   local sources=owners('you_zhan_you_zhan');if #sources==0 then return unpacker(original,1,original.n)end
   local root,tail,seen=nil,nil,{};root,tail=append(root,tail,original[1],seen)
   yu_running=true;local ok,err=pcall(function()
    for _,owner in ipairs(sources)do
     if owner~=self then
      local ctx={};for k,v in pairs(c)do ctx[k]=v end
      local e,triggered=SMODS.blueprint_effect(owner,self,ctx);root,tail=append(root,tail,e,seen)
      if triggered==true then original[2]=true;original.n=math.max(original.n,2)end
     end
    end
   end);yu_running=false;if not ok and D.engine.log then D.engine.log('Yu Sze²: '..tostring(err))end
   if root then original[1]=root;original.n=math.max(original.n,1)end
   return unpacker(original,1,original.n)
  end
 end
 -- 17: first *actual* scored card per hand, not the first selected card.
 local first_scored=setmetatable({},{__mode='k'})
 add('zerco_zerco','Zerco²',{},
  {'La primera carta que anote en cada','mano obtiene edición {C:dark_edition}Negativa{}','si no tiene edición.'},
  function(s,c,card)if not clean(c)then return end;if c.before then first_scored[card]=nil end;if H.played(c)and not first_scored[card]then first_scored[card]=c.other_card end;if c.after then local p=first_scored[card];first_scored[card]=nil;if p and H.live(p)and not p.edition and p.set_edition then H.defer(function()if H.live(p)and not p.edition then p:set_edition({negative=true},true,true)end end)end end end)
 -- First hand is drawn after the game's own hands reset. The same epoch guard
 -- covers both the native Joker callback and mod-level context.
 function M.context(c)bebe_apply(c)end
 function M.install()yu_install()end
 return M
end
