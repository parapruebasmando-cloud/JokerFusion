-- First playable rework batch. Preserve recipe keys, isolate old growth counters.
return function(H,D,extra)
 local M={};local defs={};local suit_names={Hearts='Corazones',Diamonds='Diamantes',Clubs='Tréboles',Spades='Picas'}
 local function clean(c)return H.clean_event(c)end
 local function score(c)return clean(c) and H.played(c)end
 local function rep(c)return c.repetition and c.cardarea==G.play and c.other_card and not c.other_card.debuff and not c.retrigger_joker and not c.blueprint end
 local function last()return G.GAME.current_round and G.GAME.current_round.hands_left==0 end
 local function val(s,k,d)local v=s[k];if v==nil then return d end;return v end
 local function fmt(n)if type(n)=='number' and n%1~=0 and math.abs(n)<1e9 then return (string.format('%.6f',n):gsub('0+$',''):gsub('%.$',''):gsub('%.',','))end;return type(number_format)=='function' and number_format(n) or tostring(n)end
 local function key(v)return (H.center(v)or {}).key end
 local function count(id)local n=0;for _,v in ipairs(G and G.jokers and G.jokers.cards or {})do if key(v)=='j_jfus_div_'..id and H.active(v)then n=n+1 end end;return n end
 local function initial_probability(card,n,d)
  if SMODS and SMODS.get_probability_vars then local ok,a,b=pcall(SMODS.get_probability_vars,card,n,d,'jfus_rw_angou');if ok and a and b then return a,b end end
  return n*((G and G.GAME and G.GAME.probabilities or {}).normal or 1),d
 end
 local function chain(s,c,card)
  if not rep(c)then return end
  local n=val(s,'rw_chance',4);local div=val(s,'rw_decay',2);local r=0
  -- Draw the entire independent chain once for each repetition query; the engine
  -- performs the returned number of retriggers without recursively querying us.
  -- A hard technical guard protects against probability-modifying mods.
  for i=1,128 do
   local yes
   if SMODS and SMODS.pseudorandom_probability then yes=SMODS.pseudorandom_probability(card,'jfus_rw_angou',n,1,'jfus_rw_angou')
   else local a,b=initial_probability(card,n,1);yes=H.random('rw_angou')<a/b end
   if not yes then break end;r=r+1;n=n/div
  end
  if r>0 then return {repetitions=r}end
 end
 defs.angoulevent_angoulevent={state={rw_chance=4,rw_decay=2},desc={"Cada carta que anote tiene {C:green}#1# de #2#{}","de volver a anotar.","Cada reactivación divide la probabilidad entre {C:attention}#3#{}.","{C:inactive,s:0.85}Se reinicia para cada carta.{}"},calculate=chain,copy_score=chain,vars=function(s,c)local a,b=initial_probability(c,val(s,'rw_chance',4),1);return {fmt(a),fmt(b),fmt(val(s,'rw_decay',2))}end}
 local function angou_dor_score(s,c)
  if rep(c)then return {repetitions=val(s,'rw_reps',2)}end
  if c.final_scoring_step and last()then return H.exponent(val(s,'rw_base',1.3)+val(s,'rw_charges',0)*val(s,'rw_gain',.005))end
 end
 defs.angoulevent_dor={state={rw_reps=2,rw_charges=0,rw_base=1.3,rw_gain=.005,p1_charge=1},desc={"Las cartas anotan {C:attention}#1#{} veces extra.","Gana {C:attention}#5# cargas{} por cada anotación.","{C:inactive}Cargas: #2# (se reinician por ronda).{}","","En la última mano: {X:jfus_power,C:white}^#3#{} Multi.","{X:jfus_power,C:white}+#4#{} al exponente por carga."},calculate=function(s,c)if clean(c)and c.setting_blind then s.rw_charges=0 end;if score(c)then s.rw_charges=val(s,'rw_charges',0)+val(s,'p1_charge',1) end;return angou_dor_score(s,c)end,copy_score=angou_dor_score,vars=function(s,c)return {fmt(D.dong.amount(c,nil,'repetitions',val(s,'rw_reps',2))),fmt(val(s,'rw_charges',0)),fmt(D.dong.amount(c,nil,'emult',val(s,'rw_base',1.3))),fmt(D.dong.amount(c,nil,'permanent',val(s,'rw_gain',.005))),fmt(val(s,'p1_charge',1))}end}
 local function rare(d)local r=d and d.rarity;return d and d.set=='Joker'and (r==3 or r=='Rare'or r=='rare')end
 local function shop_info(p)
  if not p or not G.GAME then return end;local d=H.center(p)or {};local a=p.ability or {};p.ability=a
  if p.area==G.shop_jokers and G.shop_jokers or p.area==G.shop_booster and G.shop_booster or p.area==G.shop_vouchers and G.shop_vouchers then
   local epoch=G.GAME.jfus_rw_shop_epoch or 0
   if a.jfus_rw_shop_epoch~=epoch then a.jfus_rw_shop_epoch=epoch;a.jfus_rw_initial=d.set~='Voucher' and (not G.GAME.jfus_rw_rerolled or d.set=='Booster');a.jfus_rw_paid=nil;a.jfus_rw_coryat_paid=nil;a.jfus_rw_archeo_paid=nil end
   a.jfus_rw_price=p.cost
  end
 end
 local function purchase(s,c,card)
  if not clean(c)or not(c.buying_card or c.open_booster)then return end
  local p=c.card;local a=p and p.ability;if not a or not a.jfus_rw_initial or a.jfus_rw_shop_epoch~=(G.GAME.jfus_rw_shop_epoch or 0)then return end
  -- Each physical purchase is rewarded once, even if two contexts report it.
  if a.jfus_rw_paid then return end;a.jfus_rw_paid=true
  local n=count('archy_archy');local price=a.jfus_rw_price or p.cost or 0
  if n>0 and type(price)=='number'and price>0 then H.money(price*val(s,'rw_refund',2)*n)end
 end
 defs.archy_archy={state={rw_refund=2},desc={"Al comprar las cartas iniciales y los paquetes","de la tienda, recibes {C:money}#1# veces su precio{}.","{C:inactive,s:0.85}No afecta a cartas de renovaciones.{}"},calculate=purchase,vars=function(s)return {fmt(val(s,'rw_refund',2))}end}
 defs.saluto_archy={state={},desc={"Los comodines {C:rare}Raros{} de la tienda","son {C:money}gratis{}."},calculate=function()end,vars=function()return {}end}
 defs.archy_dor={state={rw_power=1.6},desc={"En la última mano, eleva tu dinero a","{X:jfus_power,C:white}^#1#{}.","{C:inactive,s:0.85}Solo si tienes dinero positivo.{}"},calculate=function(s,c)if clean(c)and c.before and last()then local cash=G.GAME.dollars or 0;if cash>0 then local target=cash^val(s,'rw_power',1.6);if type(target)=='number'then target=math.floor(target)end;H.money(target-cash)end end end,vars=function(s)return {fmt(val(s,'rw_power',1.6))}end}
 defs.antonio_archy={state={rw_pay=2,rw_bank=0},desc={"Cada carta que anote almacena {C:money}$#1#{}.","Cobra al vencer la ciega.","{C:inactive}Dinero acumulado: {}{C:money}$#2#{}."},calculate=function(s,c)if score(c)then s.rw_bank=val(s,'rw_bank',0)+val(s,'rw_pay',2)end;if clean(c)and c.setting_blind then s.rw_bank=0 end;if H.round_end(c)and clean(c)then local n=val(s,'rw_bank',0);s.rw_bank=0;H.money(n)end end,vars=function(s)return {fmt(val(s,'rw_pay',2)),fmt(val(s,'rw_bank',0))}end}
 defs.yorick_lavatch={state={rw_x=1,rw_gain=.3,rw_suit=''},desc={"Cada carta descartada de {C:attention}#1#{}","suma {X:mult,C:white}+#2#{} al XMulti permanente.","{X:mult,C:white}X#3#{} Multi.","{C:inactive}El palo cambia cada ronda.{}"},calculate=function(s,c)if clean(c)and c.setting_blind then s.rw_suit=H.pick({'Clubs','Diamonds','Hearts','Spades'},1,'rw_yorick_lavatch')[1]end;if clean(c)and H.discard(c)and not c.other_card.debuff and not H.stone(c.other_card)and c.other_card.base and c.other_card.base.suit==s.rw_suit then s.rw_x=val(s,'rw_x',1)+val(s,'rw_gain',.3)end;if c.joker_main then return {xmult=val(s,'rw_x',1)}end end,copy_score=function(s,c)if c.joker_main then return {xmult=val(s,'rw_x',1)}end end,vars=function(s,c)return {suit_names[s.rw_suit]or 'palo aleatorio',fmt(D.dong.amount(c,nil,'permanent',val(s,'rw_gain',.3))),fmt(D.dong.amount(c,nil,'xmult',val(s,'rw_x',1))),fmt(defs.yorick_lavatch.state.rw_x)}end}
 defs.dongfang_dongtong={state={p1_reps=3,p1_levels=2,p1_price=2},desc={"Todos los {C:planet}Planetas{} se activan {C:attention}#1#{} veces.","Otorgan el {C:green}#5#%{} de sus estadísticas de nivel.","","Las cartas y paquetes {C:planet}Planeta{} cuestan #4# veces su precio."},vars=function(s,c)return {fmt(D.dong.amount(c,nil,'repetitions',val(s,'p1_reps',3))+1),fmt(val(s,'p1_reps',3)),fmt(val(s,'p1_levels',2)),fmt(val(s,'p1_price',2)),fmt(100*val(s,'p1_levels',2))}end}

 local function original_suit(v)return v and not H.stone(v) and v.base and v.base.suit end
 local function suit_count(cards)local seen,n={},0;for _,v in ipairs(cards or {})do local k=original_suit(v);if k and not seen[k]then seen[k]=true;n=n+1 end end;return n end
 local function physical_id(v)return v and (v.playing_card or v.ID or v.unique_val)end
 local function eligible_face(v)return H.live(v)and H.face(v)and not v.debuff and not v.jfus_destroy_pending and not(v.ability and(v.ability.eternal or v.ability.jfus_lineage_anchor))and not(SMODS.is_eternal and SMODS.is_eternal(v,{destroying_cards=true}))end
 local function rank_of(v)return v and not H.stone(v)and H.rank(v)end
 local function rank_buff(r,n,skip)if not r or r<1 then return end;for _,v in ipairs(H.cards(G.playing_cards))do if rank_of(v)==r and not(skip and skip[v])then H.buff_card(v,0,n,0)end end end
 local function global_x(s,c)if c.joker_main then return {xmult=val(s,'rw_x',1)}end end
 defs.yorick_fantasio={state={rw_x=1,rw_gain=.5},desc={"Todas las {C:attention}cartas{} cuentan como todos los palos.","","Cada vez que descartes los {C:attention}4 palos originales{}","juntos, suma {C:white,X:mult}+#1#{} al XMulti permanente.","{C:inactive,s:0.85}(Actualmente {}{C:white,X:mult}X#2#{}{C:inactive,s:0.85}){}"},calculate=function(s,c)if clean(c)and c.pre_discard and not c.hook and suit_count(c.full_hand or {})>=4 then s.rw_x=val(s,'rw_x',1)+val(s,'rw_gain',.5)end;return global_x(s,c)end,copy_score=global_x,vars=function(s,c)return {fmt(D.dong.amount(c,nil,'permanent',val(s,'rw_gain',.5))),fmt(D.dong.amount(c,nil,'xmult',val(s,'rw_x',1)))}end}
 defs.dicky_pipine={state={rw_discards=5,rw_gain=.1,rw_discarded={}},desc={"{C:red}+#1# descartes{}.","","Al final de la ronda, todas las {C:attention}cartas{} no","robadas o {C:red}descartadas{} esta ronda ganan","{C:white,X:mult}+#2#{} al XMulti permanentemente."},passive=function(s)return {discards=val(s,'rw_discards',5)}end,calculate=function(s,c)if not clean(c)then return end;if c.setting_blind then s.rw_discarded={};s.rw_finished=false end;if H.discard(c)then local k=physical_id(c.other_card);if k then s.rw_discarded=s.rw_discarded or {};s.rw_discarded[tostring(k)]=true end end;if H.round_end(c)and not s.rw_finished then s.rw_finished=true;local seen=s.rw_discarded or {};for _,v in ipairs(H.cards(G.playing_cards))do local k=physical_id(v);if not H.was_drawn(v)or(k and seen[tostring(k)])then H.buff(v,'perma_x_mult',val(s,'rw_gain',.1))end end;s.rw_discarded={}end end,vars=function(s,c)return {fmt(D.dong.amount(c,nil,'discards',val(s,'rw_discards',5))),fmt(D.dong.amount(c,nil,'permanent',val(s,'rw_gain',.1)))}end}
 local function paid_item(c)return clean(c)and(c.buying_card or c.open_booster)and c.card and c.card.ability and c.card.ability.jfus_rw_shop_epoch==(G.GAME.jfus_rw_shop_epoch or 0)and c.card.ability end
 defs.coryat_archy={state={rw_slots=5,rw_packs=3,rw_percent=50,rw_spent=0},desc={"{C:attention}+#1#{} ranuras de tienda y {C:attention}+#2#{} paquetes.","Al salir de la {C:attention}tienda{}, recuperas el {C:money}#3#%{}","del dinero gastado en compras.","{C:inactive,s:0.85}Gasto acumulado: {}{C:money}$#4#{}"},passive=function(s)return {shop_slots=val(s,'rw_slots',5),boosters=val(s,'rw_packs',3)}end,calculate=function(s,c)if not clean(c)then return end;local a=paid_item(c);if a and not a.jfus_rw_coryat_paid then a.jfus_rw_coryat_paid=true;local price=a.jfus_rw_price or 0;if type(price)=='number'and price>0 then for _,j in ipairs(G.jokers.cards or {})do if H.active(j)and key(j)=='j_jfus_div_coryat_archy'then local st=j.ability.extra;st.rw_spent=val(st,'rw_spent',0)+price end end end end;if c.ending_shop then H.money(math.floor(val(s,'rw_spent',0)*(val(s,'rw_percent',50)/100)));s.rw_spent=0 end end,vars=function(s,c)return {fmt(D.dong.amount(c,nil,'shop_slots',val(s,'rw_slots',5))),fmt(D.dong.amount(c,nil,'boosters',val(s,'rw_packs',3))),fmt(val(s,'rw_percent',50)),fmt(val(s,'rw_spent',0))}end}
 local function reproduccion_rep(s,c)if rep(c)then return {repetitions=val(s,'rw_reps',1)}end end
 defs.antonio_angoulevent={state={rw_reps=1,rw_gain=1,rw_counts={}},desc={"Las {C:attention}cartas{} anotan {C:attention}#1#{} vez extra.","","Cada {C:attention}anotación{} da {C:mult}+#2# Multi{} permanente a","todas las cartas de su {C:attention}rango{}.","Cada anotación del mismo rango en esa {C:chips}mano{}","aumenta el incremento en {C:mult}+#2# Multi{}.","{C:inactive,s:0.85}Se reinicia el incremento cada mano.{}"},calculate=function(s,c)if clean(c)and(c.before or c.setting_blind)then s.rw_counts={}end;if score(c)then local r=rank_of(c.other_card);if r and r>0 then s.rw_counts=s.rw_counts or {};local k=tostring(r);local n=(s.rw_counts[k]or 0)+1;s.rw_counts[k]=n;rank_buff(r,n*val(s,'rw_gain',1))end end;return reproduccion_rep(s,c)end,copy_score=reproduccion_rep,vars=function(s,c)return {fmt(D.dong.amount(c,nil,'repetitions',val(s,'rw_reps',1))),fmt(D.dong.amount(c,nil,'permanent',val(s,'rw_gain',1)))}end}
 -- Sacrificial power is local to the last hand; never stored as permanent growth.
 -- Keep physical card references only for the current scoring sequence.
 -- Request removal during the native destruction phase (not context.after,
 -- when the game may already have moved the cards out of G.play).
 local sacrifices=setmetatable({},{__mode='k'})
 local function sacrifice_list(s,c)
  local out,seen={},{}
  for _,v in ipairs(c.scoring_hand or (G.play and G.play.cards)or {})do
   local k=physical_id(v)
   if eligible_face(v)and not seen[v]and (c.scoring_hand or(k and (s.rw_seen or {})[tostring(k)]))then seen[v]=true;out[#out+1]=v end
  end
  return out
 end
 defs.apocalipsis={state={rw_base=1.3,rw_gain=.2,rw_seen={}},desc={"En la {C:blue}última mano{}, eleva el {C:mult}Multi{} a","{C:white,X:jfus_power}^#1#{} más {C:white,X:jfus_power}#2#{} al exponente por cada figura","que anote y pueda destruirse.","","Destruye esas {C:attention}figuras{} al terminar la mano.","{C:inactive,s:0.85}El exponente se reinicia cada ronda.{}"},calculate=function(s,c,card)
  if not clean(c)then return end
  if c.before or c.setting_blind then s.rw_seen={};sacrifices[card]=nil end
  local v=c.destroying_card or c.destroy_card
  if type(v)=='table' and (c.cardarea==G.play or c.destroying_card)then
   local chosen=sacrifices[card]
   if chosen and chosen[v] and eligible_face(v)then return {remove=true}end
   return
  end
  if c.after then sacrifices[card]=nil;s.rw_seen={};return end
  if not last()then return end
  if score(c)and eligible_face(c.other_card)then local k=physical_id(c.other_card);if k then s.rw_seen=s.rw_seen or {};s.rw_seen[tostring(k)]=true end end
  if c.final_scoring_step then
   local list=sacrifice_list(s,c);local chosen={};for _,p in ipairs(list)do chosen[p]=true end;sacrifices[card]=chosen
   return H.exponent(val(s,'rw_base',1.3)+#list*val(s,'rw_gain',.2))
  end
 end,vars=function(s)return {fmt(val(s,'rw_base',1.3)),fmt(val(s,'rw_gain',.2))}end}

 local function fant_score(s,c)if H.played(c)and H.royal(c.other_card)then return {xmult=val(s,'rw_factor',2)*math.max(1,suit_count(c.scoring_hand or G.play.cards))}end end
 defs.triboulet_fantasio={state={rw_factor=2},desc={"Todas las {C:attention}cartas{} cuentan como todos los palos.","","Los {C:attention}Reyes y Reinas{} que anoten otorgan","{C:white,X:mult}X#1#{} Multi por cada palo original distinto","entre las cartas que anoten."},calculate=fant_score,copy_score=fant_score,vars=function(s)return {fmt(val(s,'rw_factor',2))}end}
 local function yor_dor_score(s,c)if c.final_scoring_step and last()then return H.exponent(val(s,'rw_base',1.3)+val(s,'rw_used',0)*val(s,'rw_gain',.1))end end
 defs.yorick_dor={state={rw_base=1.3,rw_gain=.1,rw_used=0},desc={"{C:white,X:jfus_power}^#1#{} Multi en la {C:blue}última mano{}.","","Cada {C:red}descarte{} utilizado suma {C:white,X:jfus_power}#2#{} al exponente.","{C:inactive,s:0.85}Descartes usados: #3# (se reinicia por ronda).{}"},calculate=function(s,c)if clean(c)and c.setting_blind then s.rw_used=0 end;if clean(c)and c.pre_discard and not c.hook and #(c.full_hand or {})>0 then s.rw_used=val(s,'rw_used',0)+1 end;return yor_dor_score(s,c)end,copy_score=yor_dor_score,vars=function(s)return {fmt(val(s,'rw_base',1.3)),fmt(val(s,'rw_gain',.1)),fmt(val(s,'rw_used',0))}end}
 defs.perkeo_archy={state={p1_copies=1},desc={"Al comprar un {C:attention}consumible{} de las cartas iniciales","de la tienda, crea #1# copias {C:dark_edition}Negativas{}."},calculate=function(s,c,card)local a=paid_item(c);if a and c.buying_card and a.jfus_rw_initial and H.consumable_key(c.card)and not a.jfus_rw_archeo_paid then a.jfus_rw_archeo_paid=true;local n=0;for _,v in ipairs(H.cards(G.jokers,H.active))do if key(v)=='j_jfus_div_perkeo_archy' then n=n+val(v.ability.extra,'p1_copies',1)end end;for i=1,n do H.spawn_consumable(card,H.consumable_key(c.card))end end end,vars=function(s)return {fmt(val(s,'p1_copies',1))}end}
 defs.pacto_enemigo={state={rw_reward=2,rw_sacrifice=''},desc={"Al seleccionar un {X:black,C:mult}jefe{}, destruye un consumible","aleatorio para desactivar su habilidad.","","Al derrotarlo, recibe {C:attention}#1#{} copias {C:dark_edition}Negativas{}","del consumible destruido."},calculate=function(s,c,card)if not clean(c)then return end;if c.setting_blind then s.rw_sacrifice='';local b=H.boss();if b and not b.disabled then local v=H.pick(H.cards(G.consumeables,H.can_sacrifice_consumable),1,'rw_chikeo')[1];local k=H.consumable_key(v);if k and H.sacrifice_consumable(v)then H.disable_boss(card,c);s.rw_sacrifice=k end end end;if H.boss_win(c)and s.rw_sacrifice and s.rw_sacrifice~=''then local k=s.rw_sacrifice;s.rw_sacrifice='';for i=1,val(s,'rw_reward',2)do H.spawn_consumable(card,k)end end end,vars=function(s)return {fmt(val(s,'rw_reward',2))}end}
 defs.legado_sangre={state={rw_gain=1,rw_transfer=2},desc={"Cada {C:attention}figura{} que anote otorga {C:mult}+#1# Multi{}","permanente a todas las cartas de su rango.","","Al destruir una figura, otorga {C:attention}#2# veces{} su","{C:mult}Multi permanente{} a las demás cartas de su rango."},calculate=function(s,c)if not clean(c)then return end;if score(c)and H.face(c.other_card)then rank_buff(rank_of(c.other_card),val(s,'rw_gain',1))end;if c.remove_playing_cards then local removed=c.removed or c.cards or {};local skip={};for _,v in ipairs(removed)do skip[v]=true end;for _,v in ipairs(removed)do if H.face(v)then rank_buff(rank_of(v),math.max(0,(v.ability or {}).perma_mult or 0)*val(s,'rw_transfer',2),skip)end end end end,vars=function(s)return {fmt(val(s,'rw_gain',1)),fmt(val(s,'rw_transfer',2))}end}
 local function lava_score(s,c)if H.played(c)then return {xmult=original_suit(c.other_card)==s.rw_suit and val(s,'rw_special',4)or val(s,'rw_factor',2)}end end
 defs.lavatch_fantasio={state={rw_factor=2,rw_special=4,rw_suit=''},desc={"Cada ronda selecciona un palo aleatorio. Todas las","{C:attention}cartas{} cuentan también como ese palo.","","Las cartas que anoten otorgan {C:white,X:mult}X#1#{} Multi.","Si su palo original es el seleccionado, otorgan","{C:white,X:mult}X#2#{} Multi en su lugar.","Palo actual: {C:attention}#3#{}"},calculate=function(s,c)if clean(c)and c.setting_blind then s.rw_suit=H.pick({'Clubs','Diamonds','Hearts','Spades'},1,'rw_lava')[1]end;return lava_score(s,c)end,copy_score=lava_score,vars=function(s)return {fmt(val(s,'rw_factor',2)),fmt(val(s,'rw_special',4)),suit_names[s.rw_suit]or 'palo aleatorio'}end}
 defs.yorick_dongtong={state={rw_discards=-2,p1_replays=2},desc={"Cada {C:attention}carta{} {C:red}descartada{} cuenta como si","hubiera sido descartada {C:attention}#2#{} veces.","","{C:red}#1# descartes{} por ronda."},calculate=function()end,passive=function(s)return {discards=val(s,'rw_discards',-2)}end,vars=function(s)return {fmt(val(s,'rw_discards',-2)),fmt(val(s,'p1_replays',2)+1),fmt(val(s,'p1_replays',2))}end}
 defs.extincion={state={rw_x=1,rw_gain=.5},desc={"Descartar únicamente {C:attention}figuras{} las destruye.","","Cada figura destruida añade {X:mult,C:white}#1#{} al {C:mult}XMulti{}","permanente.","{C:inactive,s:0.85}(Actualmente {}{X:mult,C:white}X#2#{}{C:mult} Multi{C:inactive,s:0.85}){}"},calculate=function(s,c)
  if clean(c)then
   if H.discard(c) and not c.jfus_rw_discard_replay and H.live(c.other_card) and H.face(c.other_card) and not c.other_card.jfus_destroy_pending and not(c.other_card.ability and(c.other_card.ability.eternal or c.other_card.ability.jfus_lineage_anchor)) and not(SMODS.is_eternal and SMODS.is_eternal(c.other_card,{destroying_cards=true})) and #(c.full_hand or {})>0 then
    local all=true;for _,v in ipairs(c.full_hand)do if not H.face(v)then all=false;break end end
    if all then return {remove=true}end
   end
   if c.remove_playing_cards then local seen={};for _,v in ipairs(c.removed or c.cards or {})do if H.face(v)and not seen[v]then seen[v]=true;s.rw_x=val(s,'rw_x',1)+val(s,'rw_gain',.5)end end end
  end;return global_x(s,c)
 end,copy_score=global_x,vars=function(s,c)return {fmt(D.dong.amount(c,nil,'permanent',val(s,'rw_gain',.5))),fmt(D.dong.amount(c,nil,'xmult',val(s,'rw_x',1)))}end}
 defs.bogdonoff_bogdonoff={state={rw_limit=100},desc={"Permite endeudarte hasta {C:money}-$#1#{}.","","Al salir de la {C:attention}tienda{}, el {C:money}dinero{} negativo","se vuelve {C:green}positivo{}."},passive=function(s)return {debt=val(s,'rw_limit',100)}end,calculate=function(s,c,card)
  if clean(c)and c.ending_shop then local cash=G.GAME.dollars or 0;if cash<0 then
   -- Only the first active physical copy converts the debt, even if ease_dollars is asynchronous.
   for _,v in ipairs(G.jokers.cards or {})do if H.active(v)and key(v)=='j_jfus_div_bogdonoff_bogdonoff'then if v==card and type(ease_dollars)=='function'then ease_dollars(-2*cash)end;break end end
  end end
 end,vars=function(s,c)return {fmt(D.dong.amount(c,nil,'debt',val(s,'rw_limit',100)))}end}
 local function cairoli_reps(s,c)if rep(c)and H.rank(c.other_card)==13 then local n=0;for _,v in ipairs(H.cards(G.hand))do if H.queen(v)and not v.debuff then n=n+1 end end;if n>0 then return {repetitions=n*val(s,'rw_reps',1)}end end end
 defs.cairoli_silvio={state={rw_reps=1,rw_card_x=2},desc={"Cada {C:attention}Reina{} que tengas en la mano","reactiva {C:attention}#1#{} vez a los {C:attention}Reyes{}.","","Omitir cualquier {C:attention}paquete potenciador{} o","{C:attention}ciega{} da una {C:attention}Reina{} o un {C:attention}Rey{} con {X:mult,C:white}X#2#{} Multi permanente."},calculate=function(s,c)
  if clean(c)and(c.skip_blind or c.skipping_booster)then
   local k=H.pick({'H_Q','D_Q','C_Q','S_Q','H_K','D_K','C_K','S_K'},1,'rw_cairoli_silvio')[1];local front=G.P_CARDS and G.P_CARDS[k];local center=G.P_CENTERS and G.P_CENTERS.c_base
   if front and center and G.deck and type(create_playing_card)=='function'then H.defer(function()local v=create_playing_card({front=front,center=center},G.deck,nil,true);if v then H.buff(v,'perma_x_mult',val(s,'rw_card_x',2)-1);if SMODS.calculate_context then SMODS.calculate_context({playing_card_added=true,cards={v}})end end end)end
  end;return cairoli_reps(s,c)
 end,copy_score=cairoli_reps,vars=function(s,c)return {fmt(D.dong.amount(c,nil,'repetitions',val(s,'rw_reps',1))),fmt(val(s,'rw_card_x',2))}end}
 defs.bizco_bizco={state={rw_scored=false},desc={"Todas las {C:attention}cartas{} que tengas {C:money}en mano{} anotan."},calculate=function(s,c,card)
  if not clean(c)then return end
  if c.before or c.setting_blind then s.rw_scored=false end
  if c.destroy_card and c.cardarea==G.hand and SMODS.calculate_context and not c.jfus_rw_bizco_destroy then
   return SMODS.calculate_context({full_hand=c.full_hand,scoring_hand=c.scoring_hand,scoring_name=c.scoring_name,poker_hands=c.poker_hands,destroy_card=c.destroy_card,destroying_card=c.destroy_card,cardarea=G.play,jfus_rw_bizco_destroy=true})
  end
  if c.all_in_jest and c.all_in_jest.after_scoring_cards and not s.rw_scored and type(SMODS.score_card)=='function'then
   s.rw_scored=true;local cards=H.cards(G.hand);local ctx={cardarea=G.play,full_hand=c.full_hand,scoring_hand=c.scoring_hand,scoring_name=c.scoring_name,poker_hands=c.poker_hands}
   return {card=card,func=function()for _,v in ipairs(cards)do if H.live(v)and v.area==G.hand then local fresh={};for k,x in pairs(ctx)do fresh[k]=x end;SMODS.score_card(v,fresh)end end end}
  end
 end,vars=function()return {}end}
 defs.biancolleli_biancolleli={state={},desc={"Al finalizar la puntuación, iguala las {C:chips}fichas{}","y el {C:mult}Multi{} al mayor de ambos valores."},calculate=function()end,vars=function()return {}end}
 defs.expansion_cosmica={state={p1_reps=5},desc={"Todos los {C:planet}Planetas{} se activan {C:attention}#1#{} veces.","","Al usar un {C:planet}Planeta{}, activa una vez cada","Planeta distinto de tu inventario, sin consumirlo."},calculate=function()end,vars=function(s,c)return {fmt(D.dong.amount(c,nil,'repetitions',val(s,'p1_reps',5))+1),fmt(val(s,'p1_reps',5))}end}

 local studio_specs={
  yorick_dongtong={{id='descartes',label='Penalización de descartes',default=-2,key='rw_discards',min=-30,max=0,integer=true},{id='total_discards',label='Activaciones totales por carta',default=3},{id="p1_replays",key="p1_replays",label="Activaciones adicionales por descarte",default=2,min=0,max=10,integer=true}},
  extincion={{id='incremento',label='XMulti por figura destruida',default=.5,key='rw_gain',min=0,max=100,integer=false},{id='xmulti',label='XMulti acumulado',default=1}},
  bogdonoff_bogdonoff={{id='limite',label='Límite de deuda',default=100,key='rw_limit',min=0,max=100000,integer=true}},
  cairoli_silvio={{id='reactivaciones',label='Reactivaciones por Reina',default=1,key='rw_reps',min=0,max=100,integer=true},{id='card_x',label='XMulti permanente de la carta creada',default=2,key='rw_card_x',min=1,max=100,integer=false}},
  bizco_bizco={},biancolleli_biancolleli={},
  expansion_cosmica={{id='activaciones',label='Activaciones de Planeta (total)',default=6},{id="p1_reps",key="p1_reps",label="Reactivaciones adicionales de Planetas",default=5,min=0,max=20,integer=true}},
  yorick_fantasio={{["id"]="incremento",["label"]="XMulti por descarte",["default"]=0.5,["key"]="rw_gain",["min"]=0,["max"]=100,["integer"]=false},{["id"]="xmulti",["label"]="XMulti acumulado",["default"]=1}},  dicky_pipine={{["id"]="descartes",["label"]="Descartes adicionales",["default"]=5,["key"]="rw_discards",["min"]=0,["max"]=30,["integer"]=true},{["id"]="incremento",["label"]="XMulti permanente por carta",["default"]=0.1,["key"]="rw_gain",["min"]=0,["max"]=100,["integer"]=false}},  coryat_archy={{["id"]="ranuras",["label"]="Ranuras de tienda",["default"]=5,["key"]="rw_slots",["min"]=0,["max"]=30,["integer"]=true},{["id"]="paquetes",["label"]="Ranuras de paquetes",["default"]=3,["key"]="rw_packs",["min"]=0,["max"]=20,["integer"]=true},{["id"]="reembolso",["label"]="Reembolso (%)",["default"]=50,["key"]="rw_percent",["min"]=0,["max"]=100,["integer"]=false},{["id"]="gasto",["label"]="Gasto acumulado",["default"]=0}},  antonio_angoulevent={{["id"]="reactivaciones",["label"]="Reactivaciones adicionales",["default"]=1,["key"]="rw_reps",["min"]=0,["max"]=100,["integer"]=true},{["id"]="incremento",["label"]="Multi por anotación",["default"]=1,["key"]="rw_gain",["min"]=0,["max"]=100,["integer"]=false}},  apocalipsis={{["id"]="exponente",["label"]="Exponente inicial",["default"]=1.3,["key"]="rw_base",["min"]=1,["max"]=10,["integer"]=false},{["id"]="incremento",["label"]="Exponente por figura",["default"]=0.2,["key"]="rw_gain",["min"]=0,["max"]=2,["integer"]=false}},  triboulet_fantasio={{["id"]="factor",["label"]="XMulti por palo original",["default"]=2,["key"]="rw_factor",["min"]=1,["max"]=100,["integer"]=false}},  yorick_dor={{["id"]="exponente",["label"]="Exponente inicial",["default"]=1.3,["key"]="rw_base",["min"]=1,["max"]=10,["integer"]=false},{["id"]="incremento",["label"]="Exponente por descarte",["default"]=0.1,["key"]="rw_gain",["min"]=0,["max"]=2,["integer"]=false},{["id"]="descartes",["label"]="Descartes utilizados",["default"]=0}},  perkeo_archy={{id="p1_copies",key="p1_copies",label="Copias negativas por compra",default=1,min=0,max=20,integer=true}},  pacto_enemigo={{["id"]="copias",["label"]="Copias Negativas",["default"]=2,["key"]="rw_reward",["min"]=0,["max"]=20,["integer"]=true}},  legado_sangre={{["id"]="incremento",["label"]="Multi por figura",["default"]=1,["key"]="rw_gain",["min"]=0,["max"]=100,["integer"]=false},{["id"]="transferencia",["label"]="Multiplicador de transferencia",["default"]=2,["key"]="rw_transfer",["min"]=0,["max"]=100,["integer"]=false}},  lavatch_fantasio={{["id"]="factor",["label"]="XMulti general",["default"]=2,["key"]="rw_factor",["min"]=1,["max"]=100,["integer"]=false},{["id"]="especial",["label"]="XMulti del palo seleccionado",["default"]=4,["key"]="rw_special",["min"]=1,["max"]=100,["integer"]=false},{["id"]="palo",["label"]="Palo seleccionado",["default"]="palo aleatorio"}},

  angoulevent_angoulevent={
   {id="probabilidad",label="Probabilidad inicial (numerador)",default=4,key="rw_chance",min=0,max=100,integer=false},
   {id="denominador",label="Denominador",default=1},
   {id="division",label="Divisor de probabilidad",default=2,key="rw_decay",min=1.01,max=100,integer=false},
  },
  angoulevent_dor={
   {id="reactivaciones",label="Reactivaciones adicionales",default=2,key="rw_reps",min=0,max=100,integer=true},
   {id="cargas",label="Cargas actuales",default=0},
   {id="exponente",label="Exponente inicial",default=1.3,key="rw_base",min=1,max=10,integer=false},
   {id="incremento",label="Exponente por carga",default=0.005,key="rw_gain",min=0,max=1,integer=false},
   {id="p1_charge",key="p1_charge",label="Cargas por anotación",default=1,min=0,max=100,integer=true},
  },
  archy_archy={
   {id="reembolso",label="Multiplicador de reembolso",default=2,key="rw_refund",min=0,max=100,integer=false},
  },
  saluto_archy={
  },
  archy_dor={
   {id="exponente",label="Exponente del dinero",default=1.6,key="rw_power",min=1,max=5,integer=false},
  },
  antonio_archy={
   {id="pago",label="Dinero por anotación",default=2,key="rw_pay",min=0,max=10000,integer=false},
   {id="acumulado",label="Dinero acumulado",default=0},
  },
  yorick_lavatch={
   {id="palo",label="Palo de la ronda",default="palo aleatorio"},
   {id="incremento",label="XMulti por descarte",default=0.3,key="rw_gain",min=0,max=100,integer=false},
   {id="xmulti",label="XMulti actual",default=1},
   {id="inicial",label="XMulti inicial",default=1,key="rw_x",min=1,max=1000,integer=false},
  },
  dongfang_dongtong={
   {id="activaciones",label="Activaciones de Planeta (total)",default=4},{id="p1_reps",key="p1_reps",label="Reactivaciones adicionales de Planetas",default=3,min=0,max=20,integer=true},{id="p1_levels",key="p1_levels",label="Factor de niveles de Planeta",default=2,min=1,max=10,integer=true},{id="p1_price",key="p1_price",label="Factor de precio de Planetas y paquetes",default=2,min=1,max=10,integer=true},{id="level_percent",label="Porcentaje de niveles",default=200},
  },
 }
 local new_ids={["yorick_dongtong"]=true,["yorick_fantasio"]=true,["dicky_pipine"]=true,["coryat_archy"]=true,["antonio_angoulevent"]=true,["apocalipsis"]=true,["triboulet_fantasio"]=true,["yorick_dor"]=true,["perkeo_archy"]=true,["pacto_enemigo"]=true,["legado_sangre"]=true,["lavatch_fantasio"]=true}
 local styled={["yorick_lavatch"]={"Cada {C:attention}carta{} descartada de {C:attention}#1#{}","suma {X:mult,C:white}+#2#{} al {C:mult}XMulti{} permanente.","{X:mult,C:white}X#3#{} Multi.","{C:inactive}El palo cambia cada ronda.{}"},["angoulevent_dor"]={"Las {C:attention}cartas{} anotan {C:attention}#1#{} veces extra.","","Gana {C:attention}#5# cargas{} por cada anotación.","{C:inactive}Cargas: #2# {}","{C:inactive,s:0.85}se reinician por ronda{}","","En la {C:attention}última{} {C:attention}mano{}: {X:jfus_power,C:white}^#3#{}{C:mult} Multi.{}","{X:jfus_power,C:white}+#4#{} al exponente por {C:attention}carga{}."},["angoulevent_angoulevent"]={"Cada {C:attention}carta{} que {C:attention}anote{} tiene {C:green}#1# de{}","{C:green}#2#{}","de volver a {C:attention}anotar{}.","Cada reactivación divide la","{C:green}probabilidad {}entre {C:attention}#3#{}.","{C:inactive,s:0.85}Se {}{C:inactive,s:0.85}reinicia{}{C:inactive,s:0.85} {}{C:inactive,s:0.85}para{}{C:inactive,s:0.85} {}{C:inactive,s:0.85}cada{}{C:inactive,s:0.85} {}{C:attention}carta{}{C:inactive,s:0.85}.{}"},["archy_dor"]={"En la última mano, eleva tu dinero a","{C:white,X:gold}^#1#{}.","{C:inactive,s:0.85}Solo si tienes dinero positivo.{}"},["archy_archy"]={"Al comprar las {C:attention}cartas{} iniciales y los","{C:attention}paquetes{}","de la tienda, recibes {C:money}#1# veces su{}","{C:money}precio{}.","{C:inactive,s:0.85}No afecta a {}{C:attention}cartas{}{C:inactive,s:0.85} de renovaciones.{}"},["saluto_archy"]={"Los comodines {C:rare}Raros{} de la tienda","son {C:money}gratis{}."},["dongfang_dongtong"]={"Todos los {C:planet}Planetas{} se activan {C:attention}#1#{}","veces","y otorgan el {C:green}#5#%{} de sus estadísticas de","nivel.","","Las {C:attention}cartas{} y paquetes {C:planet}Planeta{} cuestan","#4# veces su precio."},["antonio_archy"]={"Cada {C:attention}carta{} que anote almacena","{C:money}$#1#{}.","Cobra al vencer la {C:attention}ciega{}.","{C:inactive}Dinero acumulado: {}{C:money}$#2#{}."}}
 for id,lines in pairs(styled)do defs[id].desc=lines end
 local rw73={yorick_dongtong=true,extincion=true,bogdonoff_bogdonoff=true,cairoli_silvio=true,bizco_bizco=true,biancolleli_biancolleli=true,expansion_cosmica=true}
 for id,fields in pairs(studio_specs)do defs[id].studio_fields=fields;defs[id].studio_revision=rw73[id] and "rw070.3" or new_ids[id] and "rw070.2" or "rw070.1" end
 local function bucle_score(s,c)
  if c.repetition and c.cardarea==G.play and c.other_card and not c.other_card.debuff and not c.retrigger_joker and not c.end_of_round then
   return {repetitions=val(s,'rw_base',2)+val(s,'rw_gain',1)*math.max(0,(G.GAME.current_round or {}).hands_played or 0)}
  end
 end
 defs.bebe_angoulevent={name='Bucle temporal',state={rw_base=2,rw_gain=1},desc={'Las cartas que anoten se reactivan','{C:attention}#1#{} veces adicionales y {C:attention}+#2#{} por cada','{C:blue}Mano{} jugada en esta ronda.','{C:inactive}(Actualmente #3# reactivaciones){}'},calculate=bucle_score,copy_score=bucle_score,vars=function(s,card)return {fmt(D.dong.amount(card,nil,'repetitions',val(s,'rw_base',2))),fmt(D.dong.amount(card,nil,'repetitions',val(s,'rw_gain',1))),fmt(D.dong.amount(card,nil,'repetitions',val(s,'rw_base',2)+val(s,'rw_gain',1)*math.max(0,(G.GAME.current_round or {}).hands_played or 0)))}end,studio_fields={{id='base',key='rw_base',label='Reactivaciones iniciales',default=2,min=0,max=100,integer=true},{id='gain',key='rw_gain',label='Reactivaciones por mano jugada',default=1,min=0,max=100,integer=true},{id='total',label='Reactivaciones actuales',default=2}},studio_revision='rw071.3'}
 local extension=extra and extra(H,D,defs)
 defs.cairoli_silvio.studio_revision='rw071.3' 
 M.extension=extension
 function M.apply()
  for _,d in ipairs(D.list)do local t=defs[d.id];if t then
   d.rework=t;if t.name then d.name=t.name end;if t.eternal_compat~=nil then d.eternal_compat=t.eternal_compat end;d.desc=t.desc;d.state=t.state;d.live=nil;d.copy_score=t.copy_score;d.copy_reward=t.copy_reward;D.blueprint.defs[d.id]=nil
   if d.id~='dongfang_dongtong'then d.calculate=t.calculate;d.passive=t.passive;d.update=nil;d.acquire=t.acquire;d.on_claim=nil;d.observe=nil;d.actions=t.actions;d.protect=nil;d.observe_acquisitions=nil;d.on_alternative=nil;d.anytime_actions=nil;d.self_protect=nil end
   if d.id=='expansion_cosmica' or d.id=='dongfang_dongtong' then
    d.dong_spec.rework_reps=function(card)local state=card and card.ability and card.ability.extra or d.state;return val(state,'p1_reps',d.id=='expansion_cosmica' and 5 or 3)end
   end
   if d.id=="yorick_dongtong" then d.dong_copy=false;d.dong_spec=nil;d.dong_family=nil end
  end end
 end
 function M.context(c)
  if not(G and G.GAME)or not clean(c)then return end
  if extension then extension.context(c) end
  if c.ending_shop then G.GAME.jfus_rw_shop_epoch=(G.GAME.jfus_rw_shop_epoch or 0)+1;G.GAME.jfus_rw_rerolled=false end
  if c.reroll_shop then G.GAME.jfus_rw_rerolled=true end
 end
 local function big_factor(k) local n=1;for _,v in ipairs(H.cards(G and G.jokers,H.active))do if key(v)=='j_jfus_div_dongfang_dongtong' then n=n*val(v.ability.extra,k,2)end end;return n end
 local function planet_pack(d,p)
  if d.set~='Booster'then return false end
  local k=(d.key or ''):lower();local kind=tostring(d.kind or (d.config or {}).kind or (p.ability or {}).name or ''):lower()
  return k:find('celestial',1,true)or kind:find('celestial',1,true)or kind=='planet'
 end
 function M.install()
  if M.installed then if extension then extension.install() end;return end;M.installed=true
  if Card and Card.is_suit then local old=Card.is_suit;Card.is_suit=function(self,suit,...)
   if G and G.GAME and not self.debuff and original_suit(self) and H.is_playing(self) then
    if count('yorick_fantasio')+count('triboulet_fantasio')>0 then return true end
    for _,j in ipairs(G.jokers and G.jokers.cards or {})do if H.active(j)and key(j)=='j_jfus_div_lavatch_fantasio'and j.ability.extra.rw_suit==suit then return true end end
   end;return old(self,suit,...)
  end end
  if Card and Card.set_cost then local old=Card.set_cost;Card.set_cost=function(self,...)
   local r=old(self,...);if not(G and G.GAME)then return r end
   local d=H.center(self)or {};if self.area==G.shop_jokers and G.shop_jokers and rare(d)and count('saluto_archy')>0 then self.cost=0 end
   if ((self.area==G.shop_jokers and G.shop_jokers and d.set=='Planet')or(self.area==G.shop_booster and G.shop_booster and planet_pack(d,self)))and count('dongfang_dongtong')>0 then self.cost=(self.cost or 0)*big_factor('p1_price')end
   shop_info(self);return r
  end end
  if CardArea and CardArea.emplace then local old=CardArea.emplace;CardArea.emplace=function(self,p,...)
   local r=old(self,p,...);if G and (self==G.shop_jokers or self==G.shop_booster or self==G.shop_vouchers)and p.set_cost then p:set_cost()end;return r
  end end
  if G and G.FUNCS and G.FUNCS.reroll_shop then local old=G.FUNCS.reroll_shop;G.FUNCS.reroll_shop=function(...)
   if G.GAME then G.GAME.jfus_rw_rerolled=true end;return old(...)
  end end
  if Game and Game.update then local old=Game.update;local lastgame,lastsig;Game.update=function(self,...)
   local r=old(self,...);if G and G.GAME then local sig=count('saluto_archy')..':'..count('dongfang_dongtong');if lastgame~=G.GAME or lastsig~=sig then lastgame=G.GAME;lastsig=sig;for _,area in pairs({G.shop_jokers,G.shop_booster})do for _,p in ipairs(area.cards or {})do if p.set_cost then p:set_cost()end end end end end;return r
  end end
  if type(level_up_hand)=='function'then local old=level_up_hand;level_up_hand=function(card,hand,instant,n,...)
   if H.is_planet(card)and count('dongfang_dongtong')>0 then n=(n or 1)*big_factor('p1_levels')end;return old(card,hand,instant,n,...)
  end end
  if extension then extension.install() end
 end
 return M
end
