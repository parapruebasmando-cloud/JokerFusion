-- Fourth reviewed batch. Keep IDs and the old definitions outside this batch.
return function(H,D,defs)
 local M={}
 local function clean(c)return H.clean_event(c)end
 local function played(c)return H.played(c)end
 local function held(c)return H.held(c)end
 local function rank(p)return p and not H.stone(p)and H.rank(p)end
 local function queen(p)return rank(p)==12 end
 local function king(p)return rank(p)==13 end
 local function count_cards(cards,filter)local n,seen=0,{};for _,p in ipairs(cards or {})do if not seen[p]and H.live(p)and (not filter or filter(p))then n=n+1;seen[p]=true end end;return n end
 local function active_rank(p,fn)return not p.debuff and fn(p)end
 local function qs()return count_cards(G and G.hand and G.hand.cards,function(p)return active_rank(p,queen)end)end
 local function ks(c,s)if c.scoring_hand then return count_cards(c.scoring_hand,function(p)return active_rank(p,king)end)end;return s.rw74_kings or 0 end
 local function reps(c,area)return c.repetition and c.cardarea==area and c.other_card and not c.other_card.debuff and not c.retrigger_joker and not c.end_of_round end
 local function val(s,k,d)local v=s[k];if v==nil then return d end;return v end
 local function fmt(n)if type(n)=='number' and n%1~=0 and math.abs(n)<1e9 then return (string.format('%.6f',n):gsub('0+$',''):gsub('%.$',''):gsub('%.',','))end;return type(number_format)=='function'and number_format(n)or tostring(n)end
 local function boosted(card,field,v)return D.dong.amount(card,nil,field,v)end
 local function last()return G.GAME.current_round and G.GAME.current_round.hands_left==0 end
 local function first()return G.GAME.current_round and (G.GAME.current_round.hands_played or 0)==0 end
 local function x(s,c)if c.joker_main then return {xmult=val(s,'rw74_x',1)}end end
 local function owners(id)local a={};for _,v in ipairs(G and G.jokers and G.jokers.cards or {})do local d=H.center(v);if H.active(v)and d and d.key=='j_jfus_div_'..id and v.ability and v.ability.extra then a[#a+1]=v end end;return a end
 local function field(id,label,default,key,min,max,integer)return {id=id,label=label,default=default,key=key,min=min,max=max,integer=integer}end
 local function add(id,name,state,desc,calculate,copy,passive,vars,fields)
  defs[id]={name=name,state=state,desc=desc,calculate=calculate or function()end,copy_score=copy,passive=passive,vars=vars or function()return {}end,studio_fields=fields or {},studio_revision='rw070.4',eternal_compat=true}
 end
 local function repeat_play(n,c)if reps(c,G.play)and n>0 then return {repetitions=n}end end
 local function choose_spectral()
  local pool=H.pool('Spectral',function(d)return not d.hidden and not d.soul_set and d.key~='c_soul'and d.key~='c_black_hole'end)
  if #pool==0 then return false end
  if H.queue_choice('Spectral',1,false,'Angouhak')then G.GAME.jfus_choices[#G.GAME.jfus_choices].keys=pool;return true end
  return false
 end
 local function hak_score(s,c)return repeat_play(val(s,'rw74_reps',1),c)end
 add('angoulevent_talhak','Angouhak',{rw74_reps=1,rw74_step=100,rw74_progress=0},
  {'Las {C:attention}cartas{} anotan {C:attention}#1#{} vez adicional.','','Cada {C:attention}#2# anotaciones{}, elige una','carta {C:spectral}Espectral{} no secreta.','{C:inactive,s:0.85}(#3#/#2#){}'},
  function(s,c)if clean(c)and played(c)then s.rw74_progress=val(s,'rw74_progress',0)+1;local step=val(s,'rw74_step',100);while s.rw74_progress>=step do if not choose_spectral()then break end;s.rw74_progress=s.rw74_progress-step end end;return hak_score(s,c)end,hak_score,nil,
  function(s,card)return {fmt(boosted(card,'repetitions',val(s,'rw74_reps',1))),fmt(val(s,'rw74_step',100)),fmt(val(s,'rw74_progress',0))}end,
  {field('reps','Reactivaciones extra',1,'rw74_reps',0,100,true),field('step','Anotaciones por Espectral',100,'rw74_step',1,100000,true),field('progress','Anotaciones acumuladas',0)})
 local function lton_count(s)return math.floor(val(s,'rw74_previous',0)/val(s,'rw74_step',4))*val(s,'p1_gain',1)end
 local function lton_score(s,c)return repeat_play(val(s,'rw74_total',2)-1+lton_count(s),c)end
 add('angoulevent_tarlton','Angoulton',{rw74_total=2,rw74_step=4,rw74_previous=0,rw74_current=0,p1_gain=1},
  {'Las {C:attention}cartas{} anotan {C:attention}#1#{} veces en total,','más {C:attention}#4#{} veces por cada {C:attention}#2# anotaciones{}','de la {C:blue}mano anterior{} esta ronda.','{C:inactive,s:0.85}(Actualmente #3# anotaciones por carta){}'},
  function(s,c)if clean(c)then if c.setting_blind then s.rw74_previous=0;s.rw74_current=0 end;if c.before then s.rw74_current=0 end;if played(c)then s.rw74_current=val(s,'rw74_current',0)+1 end;if c.after then s.rw74_previous=val(s,'rw74_current',0);s.rw74_current=0 end end;return lton_score(s,c)end,lton_score,nil,
  function(s,card)return {fmt(val(s,'rw74_total',2)),fmt(val(s,'rw74_step',4)),fmt(1+boosted(card,'repetitions',val(s,'rw74_total',2)-1+lton_count(s))),fmt(val(s,'p1_gain',1))}end,
  {field('base','Anotaciones base totales',2,'rw74_total',1,100,true),field('step','Anotaciones previas por reactivación',4,'rw74_step',1,10000,true),field('total','Anotaciones por carta',2),{id="p1_gain",key="p1_gain",label="Anotaciones adicionales por meta",default=1,min=0,max=20,integer=true}})
 add('angoulevent_archy','Angourchy',{rw74_rerolls=2},
  {'Las {C:attention}cartas{} y los {C:attention}paquetes{}','de la tienda son {C:money}gratis{} durante','las primeras {C:green}#1#{} renovaciones.'},nil,nil,nil,
  function(s)return {fmt(val(s,'rw74_rerolls',2))}end,{field('rerolls','Renovaciones con cartas gratis',2,'rw74_rerolls',0,100,true)})
 local function spiegel_score(s,c)return repeat_play(val(s,'rw74_reps',4),c)end
 add('angoulevent_eulenspiegel','Angouspiegel',{rw74_reps=4,rw74_goal=50,rw74_step=50,rw74_annotations=0,rw74_penalty=50,rw74_penalty_gain=20,rw74_divisor=2,rw74_decided=false},
  {'Las {C:attention}cartas{} anotan {C:attention}#1#{} veces adicionales.','','Antes de seleccionar al {X:black,C:mult}jefe{},','alcanza {C:attention}#2# anotaciones{} en esta apuesta.','Si lo logras, divide sus puntos entre {C:attention}#3#{}','y aumenta la próxima meta en {C:attention}#4#{}.','','Si fallas, sus puntos aumentan un {C:green}#5#%{}','y la próxima penalización suma {C:green}#6#%{}.','{C:inactive,s:0.85}(#7#/#2#){}','','{C:inactive}Solo se puede vender durante la{}','{C:attention}ciega pequeña{}.'},
  function(s,c)if clean(c)then
   if c.setting_blind then
    if H.boss()and not s.rw74_decided then
     if val(s,'rw74_annotations',0)>=val(s,'rw74_goal',50)then H.scale_boss(1/val(s,'rw74_divisor',2));s.rw74_goal=val(s,'rw74_goal',50)+val(s,'rw74_step',50)
     else H.scale_boss(1+val(s,'rw74_penalty',50)/100);s.rw74_penalty=val(s,'rw74_penalty',50)+val(s,'rw74_penalty_gain',20)end
     s.rw74_decided=true
    end
   end
   if played(c)and not s.rw74_decided then s.rw74_annotations=val(s,'rw74_annotations',0)+1 end
   if H.boss_win(c)then s.rw74_annotations=0;s.rw74_decided=false end
  end;return spiegel_score(s,c)end,spiegel_score,nil,
  function(s,card)return {fmt(boosted(card,'repetitions',val(s,'rw74_reps',4))),fmt(val(s,'rw74_goal',50)),fmt(val(s,'rw74_divisor',2)),fmt(val(s,'rw74_step',50)),fmt(val(s,'rw74_penalty',50)),fmt(val(s,'rw74_penalty_gain',20)),fmt(val(s,'rw74_annotations',0))}end,
  {field('reps','Reactivaciones extra',4,'rw74_reps',0,100,true),field('goal','Meta actual',50),field('divisor','Divisor del jefe',2,'rw74_divisor',1,100,false),field('step','Aumento de meta',50,'rw74_step',1,100000,true),field('penalty','Penalización actual (%)',50),field('penalty_gain','Aumento de penalización (%)',20,'rw74_penalty_gain',0,1000,false),field('progress','Anotaciones antes del jefe',0)})
 local function dor_score(s,c)if c.final_scoring_step and (first()or last())then return H.exponent(val(s,'rw74_power',1.5))end end
 add('dor_dor',"D'or²",{rw74_power=1.5},{'{X:jfus_power,C:white}^#1#{} Multi en la {C:blue}primera{}','y la {C:blue}última mano{} de la ronda.'},dor_score,dor_score,nil,function(s,card)return {fmt(boosted(card,'emult',val(s,'rw74_power',1.5)))}end,{field('power','Exponente',1.5,'rw74_power',1,10,false)})
 add('dicky_dicky','Dicky²',{rw74_gain=.5,rw74_done=false},
  {'Al final de la ronda, las cartas no robadas','ganan {X:mult,C:white}+#1#{} a su XMulti permanente.','','Las {C:red}cartas descartadas{} pierden el','XMulti que les otorgó este comodín.'},
  function(s,c)if not clean(c)then return end
   if c.setting_blind then s.rw74_done=false end
   if H.discard(c)and not c.jfus_rw_discard_replay then local p=c.other_card;local a=p and p.ability;if a then local n=a.jfus_rw74_dicky or 0;if n~=0 then a.perma_x_mult=(a.perma_x_mult or 0)-n;a.jfus_rw74_dicky=nil end end end
   if H.round_end(c)and not s.rw74_done then s.rw74_done=true;for _,p in ipairs(H.cards(G.playing_cards))do if not H.was_drawn(p)and p.ability then local a=p.ability;local old=a.perma_x_mult or 0;H.buff(p,'perma_x_mult',val(s,'rw74_gain',.5));a.jfus_rw74_dicky=(a.jfus_rw74_dicky or 0)+(a.perma_x_mult or 0)-old end end end
  end,nil,nil,function(s,card)return {fmt(boosted(card,'xmult',val(s,'rw74_gain',.5)))}end,{field('gain','XMulti permanente por ronda',.5,'rw74_gain',0,100,false)})
 add('fantasio_fantasio','Fantasio²',{},
  {'Todas las cartas cuentan como','{C:attention}todos los palos y rangos{}','al determinar la {C:blue}mano de póker{}.'})
 local function convert_stones(c)
  local scored={};for _,p in ipairs(c.scoring_hand or {})do scored[p]=true end
  for _,p in ipairs(c.full_hand or {})do if not scored[p]and H.live(p)and not H.stone(p)and p.set_ability and G.P_CENTERS.m_stone then
   local keep={};for k,v in pairs(p.ability or {})do if type(k)=='string'and(k:match('^perma_')or k:match('^jfus_perma_')or k=='jfus_rw74_dicky')then keep[k]=v end end
   p:set_ability(G.P_CENTERS.m_stone);for k,v in pairs(keep)do p.ability[k]=v end
  end end
 end
 local function other_chips(c)local n,seen=0,{};for _,p in ipairs(c.full_hand or G.play.cards or {})do if p~=c.other_card and not seen[p]then seen[p]=true;n=n+(p.base and p.base.nominal or 0)end end;return n end
 local function fortumar_score(s,c)if played(c)and H.stone(c.other_card)then return {chips=val(s,'rw74_factor',2)*other_chips(c)}end end
 add('fortunato_komar','Fortumar',{rw74_factor=2},
  {'Las cartas jugadas que no anoten','se convierten en {C:attention}Piedras{}.','','Cada {C:attention}Piedra{} que anote recibe','{C:chips}#1# veces las fichas base{}','de las demás cartas jugadas.'},
  function(s,c)if clean(c)and c.after then convert_stones(c)end;return fortumar_score(s,c)end,fortumar_score,nil,function(s,card)return {fmt(boosted(card,'chips',val(s,'rw74_factor',2)))}end,{field('factor','Factor de fichas base',2,'rw74_factor',0,100,false)})
 local function fortuna_score(s,c)if reps(c,G.play)and H.stone(c.other_card)then return {repetitions=val(s,'rw74_reps',1)}end end
 add('fortunato_fortunato','Fortunato²',{rw74_chips=50,rw74_reps=1},
  {'Las cartas jugadas que no anoten','se convierten en {C:attention}Piedras{}.','','Las {C:attention}Piedras{} que anoten ganan','{C:chips}+#1# fichas{} permanentes y se','reactivan {C:attention}#2#{} vez adicional.'},
  function(s,c)if clean(c)then if c.after then convert_stones(c)end;if played(c)and H.stone(c.other_card)then H.buff_card(c.other_card,val(s,'rw74_chips',50),0,0)end end;return fortuna_score(s,c)end,fortuna_score,nil,
  function(s,card)return {fmt(boosted(card,'chips',val(s,'rw74_chips',50))),fmt(boosted(card,'repetitions',val(s,'rw74_reps',1)))}end,{field('chips','Fichas permanentes por anotación',50,'rw74_chips',0,100000,true),field('reps','Reactivaciones extra',1,'rw74_reps',0,100,true)})
 local function guill_score(s,c)if c.joker_main then return {xmult=H.times(1,val(s,'rw74_factor',2),H.empty_slots())}end end
 add('guillaume_guillaume','Guillaume²',{rw74_slots=5,rw74_factor=2},
  {'{C:dark_edition}+#1# espacios de comodín{}.','','{X:mult,C:white}X#2#{} Multi por cada espacio','de comodín vacío.','{C:inactive,s:0.85}(Actualmente {}{X:mult,C:white}X#3#{} Multi{C:inactive,s:0.85}){}'},guill_score,guill_score,function(s)return {joker_slots=val(s,'rw74_slots',5)}end,
  function(s,card)local slots=G and G.jokers and G.jokers.config and H.empty_slots()or 0;return {fmt(boosted(card,'joker_slots',val(s,'rw74_slots',5))),fmt(val(s,'rw74_factor',2)),fmt(boosted(card,'xmult',H.times(1,val(s,'rw74_factor',2),slots)))}end,{field('slots','Espacios de comodín',5,'rw74_slots',0,100,true),field('factor','XMulti por espacio vacío',2,'rw74_factor',1,100,false),field('total','XMulti total',1)})
 local function komar_score(s,c)if played(c)then return {chips=val(s,'rw74_factor',3)*other_chips(c)}end end
 add('komar_komar','Komar²',{rw74_factor=3},
  {'Cada carta que anote recibe','{C:chips}#1# veces las fichas base{}','de las demás cartas jugadas.'},komar_score,komar_score,nil,function(s,card)return {fmt(boosted(card,'chips',val(s,'rw74_factor',3)))}end,{field('factor','Factor de fichas base',3,'rw74_factor',0,100,false)})
 add('martellino_martellino','Martellino²',{p1_choices=1},
  {'Al derrotar una {X:black,C:mult}ciega jefe{}, elige','#1# comodines no Divinos desbloqueados','con edición {C:dark_edition}Negativa{}.'},
  function(s,c)if H.boss_win(c)and val(s,'p1_choices',1)>0 and H.queue_choice('Joker',val(s,'p1_choices',1),true,'Martellino²')then local e=G.GAME.jfus_choices[#G.GAME.jfus_choices];e.non_divine=true;local keys={};for k,d in pairs(G.P_CENTERS or {})do if d.set=='Joker'and d.unlocked~=false and not d.no_collection and not d.hidden and not d.jfus_divine and d.rarity~='jfus_divine'and not(G.GAME.banned_keys and G.GAME.banned_keys[k])then keys[#keys+1]=k end end;table.sort(keys);e.keys=keys end end,nil,nil,function(s,card)return {fmt(boosted(card,'repetitions',val(s,'p1_choices',1)))}end,{{id="p1_choices",key="p1_choices",label="Comodines a elegir por jefe",default=1,min=0,max=20,integer=true}})
 local function nedda_score(s,c)
  if held(c)and queen(c.other_card)then return {xmult=val(s,'rw74_factor',5)}end
  if reps(c,G.hand)and queen(c.other_card)and c.other_card.seal=='Red'then return {repetitions=val(s,'rw74_reps',2)}end
 end
 add('nedda_nedda','Nedda²',{rw74_factor=5,rw74_reps=2},
  {'Cada {C:money}Reina en mano{} otorga','{X:mult,C:white}X#1#{} Multi.','','Las {C:money}Reinas en mano{} con {C:red}Sello Rojo{}','se reactivan {C:attention}#2#{} veces adicionales.'},nedda_score,nedda_score,nil,function(s,card)return {fmt(boosted(card,'xmult',val(s,'rw74_factor',5))),fmt(boosted(card,'repetitions',val(s,'rw74_reps',2)))}end,{field('factor','XMulti por Reina',5,'rw74_factor',1,100,false),field('reps','Reactivaciones adicionales',2,'rw74_reps',0,100,true)})
 local function neddivio_score(s,c)
  if held(c)and queen(c.other_card)then return {xmult=val(s,'rw74_factor',3)}end
  if reps(c,G.hand)and queen(c.other_card)then local n=ks(c,s)*val(s,'rw74_reps',1);if n>0 then return {repetitions=n}end end
 end
 local function capture_kings(s,c)if clean(c)and c.before then s.rw74_kings=ks(c,{})end end
 add('nedda_silvio','Neddivio',{rw74_factor=3,rw74_reps=1,rw74_kings=0},
  {'Cada {C:money}Reina en mano{} otorga','{X:mult,C:white}X#1#{} Multi.','','Cada Rey que anote reactiva {C:attention}#2#{} vez','las habilidades de todas las {C:money}Reinas en mano{}.'},function(s,c)capture_kings(s,c);return neddivio_score(s,c)end,neddivio_score,nil,
  function(s,card)return {fmt(boosted(card,'xmult',val(s,'rw74_factor',3))),fmt(boosted(card,'repetitions',val(s,'rw74_reps',1)))}end,{field('factor','XMulti por Reina',3,'rw74_factor',1,100,false),field('reps','Reactivaciones por Rey',1,'rw74_reps',0,100,true)})
 local function neddor_score(s,c)if held(c)and queen(c.other_card)then if last()then local e=H.exponent(val(s,'rw74_power',1.2));if e then e.jfus_rw74_exponent=true end;return e else return {xmult=val(s,'rw74_factor',3)}end end end
 add('dor_nedda','Neddor',{rw74_factor=3,rw74_power=1.2},
  {'Cada {C:money}Reina en mano{} otorga','{X:mult,C:white}X#1#{} Multi.','','En la {C:blue}última mano{}, cada una','otorga {X:jfus_power,C:white}^#2#{} Multi en su lugar.'},neddor_score,neddor_score,nil,function(s,card)return {fmt(boosted(card,'xmult',val(s,'rw74_factor',3))),fmt(boosted(card,'emult',val(s,'rw74_power',1.2)))}end,{field('factor','XMulti por Reina',3,'rw74_factor',1,100,false),field('power','Exponente por Reina',1.2,'rw74_power',1,10,false)})
 local function nichola_count(s)return math.floor(count_cards(G and G.playing_cards,function(p)return queen(p)and H.enhanced(p)end)/val(s,'rw74_step',5))end
 local function create_queen()
  local pool=H.pool('Enhanced',function(d)return d.key~='m_stone'and not d.replace_base_card end)
  local editions=H.edition_keys();local seals={};for k,v in pairs(G.P_SEALS or {})do if type(k)=='string'and not (type(v)=='table'and v.hidden)then seals[#seals+1]=k end end;if #seals==0 then seals={'Red','Blue','Gold','Purple'}end;table.sort(seals)
  local front=G.P_CARDS and G.P_CARDS[H.pick({'H_Q','D_Q','C_Q','S_Q'},1,'rw74_nichola')[1]];local center=G.P_CENTERS[H.pick(pool,1,'rw74_nichola')[1]]
  if not front or not center or type(create_playing_card)~='function'then return end
  local ed=H.pick(editions,1,'rw74_nichola_edition')[1];local seal=H.pick(seals,1,'rw74_nichola_seal')[1]
  -- At first draw, create directly in hand; the engine also updates playing_cards.
  local p=create_playing_card({front=front,center=center},G.hand,nil,true);if not p then return end
  if ed and p.set_edition then p:set_edition(ed,true,true)end;if seal and p.set_seal then p:set_seal(seal,true,true)end
  if p.ability then p.ability.jfus_draw_epoch=H.round_epoch()end;if p.playing_card then G.GAME.jfus_drawn_cards=G.GAME.jfus_drawn_cards or {};G.GAME.jfus_drawn_cards[tostring(p.playing_card)]=H.round_epoch()end
  if SMODS.calculate_context then SMODS.calculate_context({playing_card_added=true,cards={p}})end
 end
 add('nichola_nichola','Nichola²',{rw74_step=5,rw74_done=false},
  {'Al inicio de la ronda, crea en mano una','{C:attention}Reina{} por cada {C:attention}#1# Reinas mejoradas{}','en tu baraja, con Mejora, Edición','y Sello aleatorios.','{C:inactive,s:0.85}(Se crearán #2#){}'},
  function(s,c)if not clean(c)then return end;if c.setting_blind then s.rw74_done=false end;if c.first_hand_drawn and not s.rw74_done then s.rw74_done=true;local n=nichola_count(s);for i=1,n do create_queen()end end end,nil,nil,
  function(s)return {fmt(val(s,'rw74_step',5)),fmt(nichola_count(s))}end,{field('step','Reinas mejoradas por creación',5,'rw74_step',1,10000,true),field('count','Reinas que se crearán',0)})
 add('pellesini_pellesini','Pellesini²',{rw74_count=2,rw74_seen={}},
  {'Al destruir un comodín no Divino,','crea {C:attention}#1#{} comodines aleatorios de','su rareza con edición {C:dark_edition}Negativa{}.','{C:inactive,s:0.85}Los premios de rareza no cuentan.{}'},
  function(s,c)if not clean(c)then return end
   if c.selling_card then if c.card and c.card.ability then c.card.ability.jfus_rw74_sold=true end;return end
   if not c.joker_type_destroyed then return end
   local p=c.card;local d=H.center(p);if not d or d.set~='Joker'or d.jfus_divine or d.rarity=='jfus_divine'or not p.ability or p.ability.jfus_rw74_sold or p.ability.jfus_rarity_spawn or p.ability.jfus_np_rarity_spawn or p.ability.jfus_rw74_pellesini then return end
   -- The native destruction notification can occur more than once for a card.
   if not p.ability.jfus_rw74_destroy_uid then G.GAME.jfus_rw74_serial=(G.GAME.jfus_rw74_serial or 0)+1;p.ability.jfus_rw74_destroy_uid=G.GAME.jfus_rw74_serial end
   local id=tostring(p.ability.jfus_rw74_destroy_uid);s.rw74_seen=s.rw74_seen or {};if s.rw74_seen[id]then return end;s.rw74_seen[id]=true
   local function rarity(r)return ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r]or r end
   local pool=H.pool('Joker',function(v)return rarity(v.rarity)==rarity(d.rarity) and not v.jfus_divine and v.rarity~='jfus_divine'end)
   for i=1,val(s,'rw74_count',2)do local k=H.pick(pool,1,'rw74_pellesini')[1];if k then H.spawn('Joker',k,true,'jfus_rarity_spawn')end end
  end,nil,nil,function(s,card)return {fmt(boosted(card,'repetitions',val(s,'rw74_count',2)))}end,{field('count','Comodines por destrucción',2,'rw74_count',1,20,true)})
 add('archy_pipine','Archipine',{rw74_discards=5,rw74_pay=10},
  {'{C:red}+#1# descartes{} por ronda.','','Al final de la ronda, obtienes','{C:money}$#2#{} por cada descarte restante.'},
  function(s,c)if clean(c)and H.round_end(c)then H.money(math.max(0,(G.GAME.current_round or {}).discards_left or 0)*val(s,'rw74_pay',10))end end,nil,function(s)return {discards=val(s,'rw74_discards',5)}end,
  function(s,card)return {fmt(boosted(card,'discards',val(s,'rw74_discards',5))),fmt(boosted(card,'dollars',val(s,'rw74_pay',10)))}end,{field('discards','Descartes adicionales',5,'rw74_discards',0,100,true),field('pay','Dinero por descarte restante',10,'rw74_pay',0,100000,false)})
 local function pip_prob(s,card)local n,d=val(s,'rw74_chance',val(s,'p1_chance',10)),val(s,'p1_den',10);if card and SMODS and SMODS.get_probability_vars then local ok,a,b=pcall(SMODS.get_probability_vars,card,n,d,'jfus_rw74_pipine');if ok and a and b then return a,b end end;return n*((G and G.GAME and G.GAME.probabilities or {}).normal or 1),d end
 add('pipine_pipine','Pipine²',{rw74_discards=2,p1_chance=10,p1_den=10,p1_decay=1},
  {'{C:red}+#1# descartes{} por ronda.','','{C:green}#2# de #3#{} de probabilidad de no','consumir un {C:red}descarte{}.','Cada éxito reduce la probabilidad en {C:green}#4# de #6#{}.','{C:inactive,s:0.85}Se reinicia cada ronda.{}'},
  function(s,c,card)if not clean(c)then return end;if c.setting_blind then s.rw74_chance=val(s,'p1_chance',10) end
  end,nil,function(s)return {discards=val(s,'rw74_discards',2)}end,function(s,card)local n,d=pip_prob(s,card);return {fmt(boosted(card,'discards',val(s,'rw74_discards',2))),fmt(n),fmt(d),fmt(val(s,'p1_decay',1)),fmt(val(s,'p1_chance',10)),fmt(val(s,'p1_den',10))}end,{field('discards','Descartes adicionales',2,'rw74_discards',0,100,true),field('chance','Probabilidad actual',10),field('denominator','Denominador de probabilidad',10),{id="p1_decay",key="p1_decay",label="Reducción por éxito",default=1,min=0,max=100,integer=true},{id="p1_chance",key="p1_chance",label="Numerador inicial",default=10,min=0,max=100,integer=true},{id="p1_den",key="p1_den",label="Denominador",default=10,min=1,max=100,integer=true}})
 add('cairoli_cairoli','Cairoli²',{rw74_blind=2,rw74_pack=1},
  {'Omitir una ciega genera {C:attention}#1#{}','Etiquetas estándar adicionales.','','Omitir un paquete potenciador','genera {C:attention}#2#{} Etiqueta estándar.','{C:inactive,s:0.85}No genera Doble ni Orbital.{}'},
  function(s,c)if clean(c)then if c.skip_blind then H.random_tags(val(s,'rw74_blind',2),'rw74_cairoli','jfus_rw74_cairoli')elseif c.skipping_booster then H.random_tags(val(s,'rw74_pack',1),'rw74_cairoli','jfus_rw74_cairoli')end end end,nil,nil,
  function(s)return {fmt(val(s,'rw74_blind',2)),fmt(val(s,'rw74_pack',1))}end,{field('blind','Etiquetas por ciega omitida',2,'rw74_blind',0,100,true),field('pack','Etiquetas por paquete omitido',1,'rw74_pack',0,100,true)})
 local function silvio_score(s,c)
  if reps(c,G.play)and king(c.other_card)then local n=qs()*val(s,'rw74_reps',2);if n>0 then return {repetitions=n}end end
  if reps(c,G.hand)and queen(c.other_card)then local n=ks(c,s)*val(s,'rw74_reps',2);if n>0 then return {repetitions=n}end end
 end
 add('silvio_silvio','Silvio²',{rw74_reps=2,rw74_kings=0},
  {'Cada {C:money}Reina en mano{} reactiva los','Reyes que anoten {C:attention}#1#{} veces adicionales.','','Cada Rey que anote reactiva las habilidades','de las {C:money}Reinas en mano{} {C:attention}#1#{} veces adicionales.','{C:inactive,s:0.85}Cuenta cartas, no anotaciones.{}'},function(s,c)capture_kings(s,c);return silvio_score(s,c)end,silvio_score,nil,
  function(s,card)return {fmt(boosted(card,'repetitions',val(s,'rw74_reps',2)))}end,{field('reps','Reactivaciones por carta',2,'rw74_reps',0,100,true)})
 add('taillefer_taillefer','Taillefer²',{rw74_x=1,rw74_factor=1.5},
  {'{X:mult,C:white}X#1#{} Multi.','','Multiplica este XMulti por {X:mult,C:white}X#2#{}','por cada {C:blue}mano jugada{}.','{C:inactive,s:0.85}Se reinicia al derrotar al jefe.{}'},
  function(s,c)if clean(c)then if c.after then s.rw74_x=H.times(val(s,'rw74_x',1),val(s,'rw74_factor',1.5),1)end;if H.boss_win(c)then s.rw74_x=1 end end;return x(s,c)end,x,nil,
  function(s,card)return {fmt(boosted(card,'xmult',val(s,'rw74_x',1))),fmt(val(s,'rw74_factor',1.5))}end,{field('current','XMulti actual',1),field('factor','Factor por mano jugada',1.5,'rw74_factor',1,100,false)})
 local function tarlton_score(s,c)if c.joker_main then return {chips=val(s,'rw74_previous',100)*val(s,'rw74_percent',200)/100}end end
 add('tarlton_tarlton','Tarlton²',{rw74_previous=100,rw74_percent=200},
  {'Otorga el {C:chips}#1#%{} de las fichas','de la {C:blue}mano anterior{}.','{C:inactive,s:0.85}(Actualmente {}{C:chips}+#2# fichas{C:inactive,s:0.85}){}','','Conserva las fichas entre rondas.'},
  function(s,c)if clean(c)and c.after and hand_chips~=nil then s.rw74_previous=hand_chips end;return tarlton_score(s,c)end,tarlton_score,nil,
  function(s,card)return {fmt(boosted(card,'chips',val(s,'rw74_percent',200))),fmt(boosted(card,'chips',val(s,'rw74_previous',100)*val(s,'rw74_percent',200)/100))}end,{field('percent','Porcentaje de fichas anteriores',200,'rw74_percent',0,10000,false),field('chips','Fichas actuales',200)})
 local function external_tag(c)
  local t=c.tag_added;local d=type(t)=='table'and G.P_TAGS and G.P_TAGS[t.key];if not clean(c)or not d or d.mod or not t.key:match('^tag_')then return false end
  return not t.jfus_rw74_toto
 end
 add('toto_toto','Toto²',{rw74_tags=2},
  {'Cada Etiqueta estándar obtenida','genera {C:attention}#1#{} Etiquetas estándar aleatorias.','{C:inactive,s:0.85}Sus propias Etiquetas no cuentan.{}','{C:inactive,s:0.85}No genera Doble ni Orbital.{}'},function(s,c)if external_tag(c)then H.random_tags(val(s,'rw74_tags',2),'rw74_toto','jfus_rw74_toto')end end,nil,nil,
  function(s)return {fmt(val(s,'rw74_tags',2))}end,{field('tags','Etiquetas adicionales',2,'rw74_tags',0,100,true)})
 -- Structural hooks. The poker wildcard is limited to native hand evaluation;
 -- original ranks, card values, seals, and individual scoring effects are untouched.
 function M.can_sell_key(k)
  if k~='j_jfus_div_angoulevent_eulenspiegel'then return true end
  local b=G and G.GAME and G.GAME.blind;local d=b and b.config and b.config.blind
  return not not(b and not b.boss and ((d and d.key=='bl_small')or b.name=='Small Blind')and G.GAME.facing_blind~=false and (not G.STATES or G.STATE==G.STATES.SELECTING_HAND))
 end
 local function shop_refresh()for _,area in pairs({G.shop_jokers,G.shop_booster})do for _,p in ipairs(area.cards or {})do if p.set_cost then p:set_cost()end end end end
 local function reroll_limit()local n=0;for _,v in ipairs(owners('angoulevent_archy'))do n=math.max(n,val(v.ability.extra,'rw74_rerolls',2))end;return n end
 local function rerolls()return G and G.GAME and (G.GAME.jfus_rw74_rerolls or 0)or 0 end
 function M.context(c)
  if not(G and G.GAME)or not clean(c)then return end
   if c.pre_discard and not c.hook and #(c.full_hand or {})>0 and not c.jfus_rw74_pipine_checked then
    -- One refund per physical discard, even with several copies.
    c.jfus_rw74_pipine_checked=true
    for _,p in ipairs(owners('pipine_pipine'))do local a=p.ability.extra;local n=val(a,'rw74_chance',val(a,'p1_chance',10))
     if n>0 then local yes;if SMODS and SMODS.pseudorandom_probability then yes=SMODS.pseudorandom_probability(p,'jfus_rw74_pipine',n,val(a,'p1_den',10),'jfus_rw74_pipine')else local v,d=pip_prob(a,p);yes=H.random('rw74_pipine')<v/d end
      if yes then a.rw74_chance=math.max(0,n-val(a,'p1_decay',1));local game=G.GAME;local round=game.current_round;H.defer(function()if G.GAME==game and game.current_round==round then H.adjust_round('discards',1)end end);break end
     end
    end
   end
  if c.ending_shop then G.GAME.jfus_rw74_rerolls=0 end
 end
 local unpacker=table.unpack or unpack
 local function pack(...)return {n=select('#',...),...}end
 function M.install()
  if type(evaluate_poker_hand)=='function'and not M.poker_installed then
   M.poker_installed=true;local old=evaluate_poker_hand
   evaluate_poker_hand=function(cards,...)
    local t=old(cards,...);if type(t)~='table'or type(cards)~='table'or #owners('fantasio_fantasio')==0 then return t end
    local function offer(name,n)if #cards>=n and (type(t[name])=='table'or G.GAME and G.GAME.hands and G.GAME.hands[name])then local hand={};for i=1,n do hand[i]=cards[i]end;t[name]={hand}end end
    offer('High Card',1);offer('Pair',2);offer('Three of a Kind',3);offer('Two Pair',4);offer('Four of a Kind',4)
    offer('Straight',5);offer('Flush',5);offer('Full House',5);offer('Straight Flush',5);offer('Five of a Kind',5);offer('Flush House',5);offer('Flush Five',5)
    return t
   end
  end
  if Card and Card.set_ability and not M.ability_installed then M.ability_installed=true;local old=Card.set_ability;Card.set_ability=function(self,...)
   local gain=self.ability and self.ability.jfus_rw74_dicky;local r=pack(old(self,...));if gain and self.ability then self.ability.jfus_rw74_dicky=gain end;return unpacker(r,1,r.n)
  end end
  if Card and Card.set_cost and not M.cost_installed then M.cost_installed=true;local old=Card.set_cost;Card.set_cost=function(self,...)
   local r=old(self,...);if G and G.GAME and ((G.shop_jokers and self.area==G.shop_jokers)or(G.shop_booster and self.area==G.shop_booster))then local n=rerolls();if n>=1 and n<=reroll_limit()then self.cost=0 end end;return r
  end end
  if G and G.FUNCS and G.FUNCS.reroll_shop and not M.reroll_installed then M.reroll_installed=true;local old=G.FUNCS.reroll_shop;G.FUNCS.reroll_shop=function(...)
   if G.GAME then G.GAME.jfus_rw74_rerolls=rerolls()+1 end;local r=pack(old(...));if G and G.GAME then H.defer(shop_refresh)end;return unpacker(r,1,r.n)
  end end
  if Card and Card.sell_card and not M.sell_installed then M.sell_installed=true;local old=Card.sell_card;Card.sell_card=function(self,...)
   local d=H.center(self);if not M.can_sell_key(d and d.key)then return end;if self.ability then self.ability.jfus_rw74_sold=true end;return old(self,...)
  end end
  if G and G.FUNCS and G.FUNCS.can_sell_card and not M.sell_ui_installed then M.sell_ui_installed=true;local old=G.FUNCS.can_sell_card;G.FUNCS.can_sell_card=function(e,...)
   local r=old(e,...);local cfg=e and e.config;local d=cfg and H.center(cfg.ref_table);if cfg and d and not M.can_sell_key(d.key)then cfg.button=nil;if G.C then cfg.colour=G.C.UI and G.C.UI.BACKGROUND_INACTIVE or G.C.GREY end end;return r
  end end
  if Game and Game.update and not M.update_installed then M.update_installed=true;local old=Game.update;local game,sig;Game.update=function(self,...)
   local r=old(self,...);if G and G.GAME then local now=reroll_limit()..':'..rerolls();if game~=G.GAME or sig~=now then game=G.GAME;sig=now;shop_refresh()end end;return r
  end end
 end
 return M
end
