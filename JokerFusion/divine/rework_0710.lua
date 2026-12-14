-- Approved Studio v0.19 proposals; separate state from legacy abilities.
return function(H,D,defs)
 local M={}
 local function clean(c)return H.clean_event(c)end
 local function scored(c)return H.played(c)end
 local function rep(c,area)return c.repetition and c.cardarea==area and c.other_card and not c.other_card.debuff and not c.retrigger_joker and not c.end_of_round end
 local function queen(p)return p and not H.stone(p)and H.rank(p)==12 end
 local function suit(p)return p and not H.stone(p)and p.base and p.base.suit end
 local function fmt(n)return type(number_format)=='function'and number_format(n)or tostring(n)end
 local function add(id,name,state,desc,calculate,copy,passive,vars,fields)
  defs[id]={name=name,state=state,desc=desc,calculate=calculate or function()end,copy_score=copy,passive=passive,vars=vars or function()return {}end,studio_fields=fields or {},studio_revision='rw070.10',eternal_compat=true}
 end
 local function field(id,label,default,key,min,max,integer)return {id=id,label=label,default=default,key=key,min=min,max=max,integer=integer}end
 -- Studio P1: explicit configurable values; never treat progress or flags as parameters.
 local function param(s,id,key)
  local k='p1_'..key;local v=s and s[k];if v~=nil then return v end;return defs[id].state[k]
 end
 local function amount(card,k,n)return D.dong.amount(card,nil,k,n)end
 local function unique(cards,filter)local n,seen=0,{};for _,p in ipairs(cards or {})do if not seen[p]and H.live(p)and(not filter or filter(p))then seen[p]=true;n=n+1 end end;return n end
 local function chips(cards,exclude)local n,seen=0,{};for _,p in ipairs(cards or {})do if p~=exclude and not seen[p]then seen[p]=true;n=n+(p.base and p.base.nominal or 0)end end;return n end
 local function vouchers()local n=0;for _,v in pairs(G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
 local function nondiv(v)return not v.jfus_divine and v.rarity~='jfus_divine' and not v.no_pool_flag and not v.no_doe and not v.demo end
 local function firstdraw(s,c,fn)if clean(c)then if c.setting_blind then s.r710_done=false end;if c.first_hand_drawn and not s.r710_done then s.r710_done=true;fn()end end end
 local function make_queen(negative)
  local pool=H.pool('Enhanced',function(d)return d.key~='m_stone'and not d.replace_base_card end)
  local editions=H.edition_keys();local seals={};for k,v in pairs(G.P_SEALS or {})do if type(k)=='string'and not(type(v)=='table'and v.hidden)then seals[#seals+1]=k end end;if #seals==0 then seals={'Red','Blue','Gold','Purple'}end;table.sort(seals)
  local front=G.P_CARDS and G.P_CARDS[H.pick({'H_Q','D_Q','C_Q','S_Q'},1,'rw710_queen')[1]];local center=G.P_CENTERS[H.pick(pool,1,'rw710_enh')[1]]
  if not(front and center and G.hand and type(create_playing_card)=='function')then return end
  local p=create_playing_card({front=front,center=center},G.hand,nil,true);if not p then return end
  local ed=negative and 'e_negative'or H.pick(editions,1,'rw710_ed')[1];local seal=H.pick(seals,1,'rw710_seal')[1]
  if ed and p.set_edition then p:set_edition(ed,true,true)end;if seal and p.set_seal then p:set_seal(seal,true,true)end
  if p.ability then p.ability.jfus_draw_epoch=H.round_epoch()end;if p.playing_card then G.GAME.jfus_drawn_cards=G.GAME.jfus_drawn_cards or {};G.GAME.jfus_drawn_cards[tostring(p.playing_card)]=H.round_epoch()end
  if SMODS.calculate_context then SMODS.calculate_context({playing_card_added=true,cards={p}})end
 end
 -- The original draft changed the initial chain probability from 4/1 to 2/1.
 defs.angoulevent_angoulevent.state.rw_chance=nil;defs.angoulevent_angoulevent.state.r710_chance=2
 for _,f in ipairs(defs.angoulevent_angoulevent.studio_fields or {})do if f.key=='rw_chance'then f.default=2;f.key='r710_chance' end end
 -- The closure has a legacy default of 4. New instances receive 2; migrate existing instances once.
 local oldang=defs.angoulevent_angoulevent.calculate;local oldangcopy=defs.angoulevent_angoulevent.copy_score;local oldangvars=defs.angoulevent_angoulevent.vars
 local function angstate(s)return {rw_chance=s.r710_chance or 2,rw_decay=s.rw_decay}end
 defs.angoulevent_angoulevent.calculate=function(s,c,card)return oldang(angstate(s),c,card)end
 defs.angoulevent_angoulevent.copy_score=function(s,c,card)return oldangcopy(angstate(s),c,card)end
 defs.angoulevent_angoulevent.vars=function(s,card)return oldangvars(angstate(s),card)end
 defs.angoulevent_angoulevent.studio_revision='rw070.10'
 add('hardy_sommers','Hardsommers',{}, {'Después de anotar, sube {C:planet}#1# niveles{} la mano','de póker por cada carta anotada con Mejora y Edición.'},function(s,c,card)if clean(c)and c.after then local n=unique(c.scoring_hand,function(p)return not p.debuff and H.enhanced(p)and p.edition end);if n>0 then H.level(c.scoring_name,n*param(s,'hardy_sommers','levels'),card)end end end)
 add('sommers_pipine','Sommpine',{}, {'{C:red}+#1# descartes{}','','Cada descarte sube {C:planet}#2# niveles{} la mano','de póker formada por las cartas descartadas.'},function(s,c,card)if clean(c)and c.pre_discard and not c.hook and #(c.full_hand or {})>0 and G.FUNCS and G.FUNCS.get_poker_hand_info then local name=G.FUNCS.get_poker_hand_info(c.full_hand);H.level(name,param(s,'sommers_pipine','levels'),card)end end,nil,function(s)return {discards=param(s,'sommers_pipine','discards')}end)
 add('bluet_talhak','Bluehak',{}, {'Al seleccionar una ciega, elige #1# cartas','{C:spectral}Espectral{} no secreta {C:dark_edition}Negativa{}.','','Al derrotar una ciega jefe, elige','{C:attention}#2#{} Espectrales Negativas adicionales.'},function(s,c)if not clean(c)then return end;if c.setting_blind then for i=1,param(s,'bluet_talhak','blind_choices') do H.queue_choice('Spectral',1,true,'Bluehak')end end;if H.boss_win(c)then for i=1,param(s,'bluet_talhak','boss_choices') do H.queue_choice('Spectral',1,true,'Bluehak')end end end)
 local function stone_score(s,c)if scored(c)and H.stone(c.other_card)then local set,n={},0;for _,p in ipairs(H.cards(G.playing_cards,H.enhanced))do local k=H.center(p).key;if k and not set[k]then n=n+1;set[k]=true end end;return {xmult=H.times(1,param(s,'laurel_fortunato','factor'),n)}end end
 add('laurel_fortunato','Forturel',{}, {'Las cartas jugadas que no anoten se convierten','en {C:attention}Cartas de Piedra{}.','','Cada Piedra anotada otorga {X:mult,C:white}X#1#{} Multi','por cada tipo de Mejora diferente en tu baraja.'},function(s,c)if clean(c)and c.after and G.P_CENTERS.m_stone then local seen={};for _,p in ipairs(c.scoring_hand or {})do seen[p]=true end;for _,p in ipairs(c.full_hand or {})do if not seen[p]and H.live(p)and not H.stone(p)and p.set_ability then local saved={};for k,v in pairs(p.ability or {})do if type(k)=='string'and(k:match('^perma_')or k=='jfus_perma_reps')then saved[k]=v end end;p:set_ability(G.P_CENTERS.m_stone);for k,v in pairs(saved)do p.ability[k]=v end end end end;return stone_score(s,c)end,stone_score)
 add('bozo_guillaume','Bozillaume',{}, {'{C:dark_edition}+#1# espacios de comodín{}','','Al derrotar una ciega jefe, crea un comodín','{C:dark_edition}Negativo{} aleatorio por cada #2# espacios vacíos.'},function(s,c)if clean(c)and H.boss_win(c)then H.random_spawn('Joker',math.floor(H.empty_slots()/param(s,'bozo_guillaume','empty_step')),true,'rw710_bozo',nondiv)end end,nil,function(s)return {joker_slots=param(s,'bozo_guillaume','slots')}end)
 add('dicky_thalia','Dickthalia',{}, {'Al terminar la ronda, cada carta no robada','gana permanentemente {C:attention}+#1# reactivaciones{}.'},function(s,c)if clean(c)and c.setting_blind then s.r710_done=false end;if clean(c)and H.round_end(c)and not s.r710_done then s.r710_done=true;for _,p in ipairs(H.cards(G.playing_cards))do if not H.was_drawn(p)then H.buff_card(p,0,0,param(s,'dicky_thalia','reps'))end end end end)
 local function melkomar(s,c)if scored(c)and H.face(c.other_card)then local h=G.GAME.hands and G.GAME.hands[c.scoring_name];return {chips=param(s,'melpomene_komar','factor')*chips(c.full_hand or G.play.cards),mult=h and param(s,'melpomene_komar','factor')*(h.mult or 0)or 0}end end
 add('melpomene_komar','Melkomar',{}, {'Cada figura que anote otorga #1# veces las','{C:chips}fichas base{} de todas las cartas jugadas','y del {C:mult}Multi base{} de la mano de póker.'},melkomar,melkomar)
 add('antonio_fantasio','Antonfasio',{}, {'Cada carta que anote otorga {C:mult}+#1# Multi{}','permanente a todas las demás cartas de tu baraja.'},function(s,c)if clean(c)and scored(c)then local p=c.other_card;H.buff_deck(function(v)return v~=p end,0,param(s,'antonio_fantasio','mult'),0)end end)
 local function guill_score(s,c,card)if c.joker_main then local n=0;for i,p in ipairs(G.jokers.cards)do if p==card then n=#G.jokers.cards-i+1;break end end;return {xmult=H.times(1,param(s,'guillaume_pompey','factor')+param(s,'guillaume_pompey','empty_gain')*H.empty_slots(),n)}end end
 add('guillaume_pompey','Guillompey',{}, {'{C:dark_edition}+#1# espacios de comodín{}','','Cada comodín a su derecha, incluido este,','otorga {X:mult,C:white}X#2#{} Multi, aumentado en #3#','por cada espacio de comodín vacío.'},guill_score,guill_score,function(s)return {joker_slots=param(s,'guillaume_pompey','slots')}end)
 local copying=setmetatable({},{__mode='k'})
 local function copythree(s,c,card)if copying[card]then return end;copying[card]=true;local ok,v=pcall(H.copy_right,card,c,param(s,'dacosta_pompey','count'));copying[card]=nil;if ok then return v elseif D.engine.log then D.engine.log(v)end end
 add('dacosta_pompey','Dacostey',{}, {'Copia las habilidades de los primeros','{C:attention}#1# comodines{} situados a su derecha.'},copythree,copythree)
 local function touchkomar(s,c)if scored(c)then return {chips=param(s,'touchstone_komar','factor')*chips(G.hand.cards)}end end
 add('touchstone_komar','Komastone',{}, {'{C:money}+#1# tamaño de mano{}','','Cada carta que anote otorga #2# veces las','{C:chips}fichas base{} de todas las cartas en mano.'},touchkomar,touchkomar,function(s)return {hand_size=param(s,'touchstone_komar','size')}end)
 local function nedthalia(s,c)if H.held(c)and queen(c.other_card)then return {xmult=param(s,'thalia_nedda','factor')}end end
 add('thalia_nedda','Nedthalia',{}, {'Cada Reina descartada gana','{C:attention}+#1# reactivaciones{} permanentemente.','','Cada Reina en mano otorga {X:mult,C:white}X#2#{} Multi.'},function(s,c)if clean(c)and c.pre_discard and not c.hook then for _,p in ipairs(c.full_hand or {})do if queen(p)then H.buff_card(p,0,0,param(s,'thalia_nedda','reps'))end end end;return nedthalia(s,c)end,nedthalia)
 local function trivs(s,c)if scored(c)and H.royal(c.other_card)then local p=(c.scoring_hand or {})[1];local k=suit(p);return {xmult=k and suit(c.other_card)==k and param(s,'triboulet_lavatch','matching') or param(s,'triboulet_lavatch','factor')}end end
 add('triboulet_lavatch','Trivatch',{}, {'Cada Rey o Reina anotado otorga {X:mult,C:white}X#1#{} Multi,','o {X:mult,C:white}X#2#{} si comparte palo original con','la primera carta anotada de la mano.'},trivs,trivs)
 add('maestro_desafios','Chicommers',{}, {'Desactiva las habilidades de las ciegas jefe.','','Al derrotar una ciega jefe, todas las manos','de póker suben {C:planet}#1# niveles{}.'},function(s,c,card)if not clean(c)then return end;if c.setting_blind then H.disable_boss(card,c)end;if H.boss_win(c)then for k in pairs(G.GAME.hands or {})do H.level(k,param(s,'maestro_desafios','levels'),card)end end end)
 local function bian_score(s,c)if c.joker_main then local n=(s.r710_prev or 0)*param(s,'biancolleli_tarlton','factor');return {chips=n,mult=n}end end
 add('biancolleli_tarlton','Biancolton',{r710_prev=0}, {'Añade a tus {C:chips}fichas{} y {C:mult}Multi{} #2# veces el mayor','de ambos valores finales de la mano anterior','de esta ronda.','{C:inactive}(Actualmente #1#){}'},function(s,c)if clean(c)then if c.setting_blind then s.r710_prev=0 end;if c.after and hand_chips~=nil and mult~=nil then s.r710_prev=hand_chips>mult and hand_chips or mult end end;return bian_score(s,c)end,bian_score,nil,function(s)return {fmt((s.r710_prev or 0)*param(s,'biancolleli_tarlton','factor'))}end,{field('previous','Valor anterior',0)})
 local function set_negative(p)if H.live(p)and not p.edition and p.set_edition then p:set_edition({negative=true},true,true)end end
 local first=setmetatable({},{__mode='k'})
 add('hardy_zerco','Hardzerco',{}, {'La primera carta mejorada que anote en cada','mano obtiene edición {C:dark_edition}Negativa{}','si no tiene Edición.'},function(s,c,card)if not clean(c)then return end;if c.before then first[card]=nil end;if scored(c)and H.enhanced(c.other_card)and not first[card]then first[card]=c.other_card end;if c.after then local p=first[card];first[card]=nil;if p then set_negative(p)end end end)
 local function cory_score(s,c)if c.joker_main then return {xmult=H.times(1,param(s,'coryat_killigrew','factor'),vouchers())}end end
 add('coryat_killigrew','Corygrew',{}, {'{C:attention}+#1# espacios de Vale{}','','{X:mult,C:white}X#2#{} Multi por cada Vale que poseas.'},cory_score,cory_score,function(s)return {vouchers=param(s,'coryat_killigrew','slots')}end)
 local function nednich(s,c)if H.held(c)and queen(c.other_card)then local p=c.other_card;local n=(H.enhanced(p)and 1 or 0)+(p.edition and 1 or 0)+(p.seal and 1 or 0);return {xmult=param(s,'nedda_nichola','factor')^n}end end
 add('nedda_nichola','Neddichola',{}, {'Al comenzar la ronda, crea en mano #1# Reinas','con Mejora, Edición y Sello aleatorios.','','Cada Reina en mano otorga {X:mult,C:white}X#2#{} Multi','por cada propiedad que tenga: Mejora, Edición y Sello.'},function(s,c,card)firstdraw(s,c,function()for i=1,amount(card,'repetitions',param(s,'nedda_nichola','queens')) do make_queen(false)end end);return nednich(s,c)end,nednich)
 add('touchstone_nichola','Nichostone',{}, {'{C:money}+#1# tamaño de mano{}','','Al comenzar la ronda, crea en mano una Reina','con Mejora, Edición y Sello aleatorios','por cada #2# de tamaño de mano.'},function(s,c)firstdraw(s,c,function()local n=math.floor((G.hand.config.card_limit or 0)/param(s,'touchstone_nichola','size_step'));for i=1,n do make_queen(false)end end)end,nil,function(s)return {hand_size=param(s,'touchstone_nichola','size')}end)
 add('touchstone_pipine','Pipistone',{}, {'{C:money}+#1# tamaño de mano{} y {C:red}+#2# descartes{}','','Cada carta descartada otorga {C:chips}+#3# fichas{}','permanentes a las cartas que permanecen en mano.'},function(s,c)if clean(c)and c.pre_discard and not c.hook then local seen={};local n=0;for _,p in ipairs(c.full_hand or {})do if not seen[p]then seen[p]=true;n=n+1 end end;for _,p in ipairs(H.cards(G.hand))do if not seen[p]then H.buff_card(p,param(s,'touchstone_pipine','chips')*n,0,0)end end end end,nil,function(s)return {hand_size=param(s,'touchstone_pipine','size'),discards=param(s,'touchstone_pipine','discards')}end)
 local function borra_rep(s,c)if rep(c,G.play)then return {repetitions=param(s,'borra_angoulevent','base')+(s.r710_extra or 0)}end end
 add('borra_angoulevent','Borranglevent',{r710_extra=0,r710_count=0}, {'Las cartas anotan {C:attention}#1#{} veces adicionales.','','Cada acción da una carga. Al llegar a #2#,','gana #6# reactivaciones adicionales y aumenta','la próxima meta en #7#.','{C:inactive}(#3#/#2#){}'},function(s,c)if H.borra_event(c)then s.r710_count=(s.r710_count or 0)+1;local goal=s.r710_goal or param(s,'borra_angoulevent','goal_start');if s.r710_count>=goal then s.r710_count=s.r710_count-goal;s.r710_extra=(s.r710_extra or 0)+param(s,'borra_angoulevent','reps_gain');s.r710_goal=goal+param(s,'borra_angoulevent','goal_gain') end end;return borra_rep(s,c)end,borra_rep,nil,function(s,card)return {fmt(amount(card,'repetitions',param(s,'borra_angoulevent','base')+(s.r710_extra or 0))),fmt(s.r710_goal or param(s,'borra_angoulevent','goal_start')),fmt(s.r710_count or 0)}end,{field('reps','Reactivaciones actuales',2),field('goal','Meta',100),field('progress','Cargas',0)})
 local function marcedda(s,c)if H.held(c)and queen(c.other_card)then return {xmult=param(s,'marceau_nedda','factor')}end;if rep(c,G.hand)then local p=c.other_card;local list=G.hand.cards;for i,v in ipairs(list)do if v==p then local n=0;for _,q in pairs({list[i-1],list[i+1]})do if queen(q)and not q.debuff then n=n+param(s,'marceau_nedda','reps') end end;if n>0 then return {repetitions=n}end end end end end
 add('marceau_nedda','Marcedda',{}, {'Cada Reina en mano otorga {X:mult,C:white}X#1#{} Multi','y reactiva #2# veces las habilidades de','las cartas adyacentes en mano.'},marcedda,marcedda)
 local function hardedda(s,c)if H.held(c)and queen(c.other_card)and H.enhanced(c.other_card)then return {xmult=param(s,'hardy_nedda','factor')}end end
 add('hardy_nedda','Hardedda',{}, {'Las Reinas mejoradas en mano otorgan','{X:mult,C:white}X#1#{} Multi y, si no tienen Edición,','obtienen edición Plateada al finalizar la mano.'},function(s,c)if clean(c)and c.after and G.P_CENTERS.e_aij_silver then for _,p in ipairs(H.cards(G.hand))do if queen(p)and H.enhanced(p)and not p.debuff and not p.edition and p.set_edition then p:set_edition('e_aij_silver',true,true)end end end;return hardedda(s,c)end,hardedda)
 add('antonio_nichola','Antonchola',{}, {'Al comenzar la ronda, crea en mano #1# Reinas','con Mejora, Edición y Sello aleatorios.','','Cada Reina anotada otorga {C:mult}+#2# Multi{}','permanente a todas las Reinas de tu baraja.'},function(s,c,card)firstdraw(s,c,function()for i=1,amount(card,'repetitions',param(s,'antonio_nichola','queens')) do make_queen(false)end end);if clean(c)and scored(c)and queen(c.other_card)then H.buff_deck(queen,0,param(s,'antonio_nichola','mult'),0)end end)
 add('dicky_bebe','Dickébé',{}, {'{C:blue}+#1# manos{}','','Al ganar una ciega, todas las cartas no robadas','suman permanentemente {X:mult,C:white}+#2#{} a su XMulti','por cada mano restante.'},function(s,c)if clean(c)and c.setting_blind then s.r710_done=false end;if clean(c)and H.round_end(c)and not s.r710_done then s.r710_done=true;local n=math.max(0,(G.GAME.current_round or {}).hands_left or 0)*param(s,'dicky_bebe','gain');for _,p in ipairs(H.cards(G.playing_cards))do if not H.was_drawn(p)then H.buff(p,'perma_x_mult',n)end end end end,nil,function(s)return {hands=param(s,'dicky_bebe','hands')}end)
 add('zerco_nichola','Zerchola',{}, {'Al comenzar la ronda, crea en mano #1# Reinas','con Mejora y Sello aleatorios','y edición {C:dark_edition}Negativa{}.'},function(s,c,card)firstdraw(s,c,function()for i=1,amount(card,'repetitions',param(s,'zerco_nichola','queens')) do make_queen(true)end end)end)
 local function zerco_rep(s,c)if rep(c,G.play)and c.other_card.edition then return {repetitions=param(s,'zerco_angoulevent','reps')}end end
 local pending=setmetatable({},{__mode='k'})
 add('zerco_angoulevent','Zercolevent',{}, {'Las cartas anotadas con Edición','se reactivan {C:attention}#1# veces{}.','','La primera carta sin Edición que anote cada','ronda obtiene edición {C:dark_edition}Negativa{} tras la mano.'},function(s,c,card)if clean(c)then if c.setting_blind then s.r710_done=false;pending[card]=nil end;if scored(c)and not s.r710_done and not c.other_card.edition then s.r710_done=true;pending[card]=c.other_card end;if c.after then local p=pending[card];pending[card]=nil;if p then set_negative(p)end end end;return zerco_rep(s,c)end,zerco_rep)
 local prevfirst=setmetatable({},{__mode='k'})
 add('zerco_tarlton','Zerlton',{r710_prev=0}, {'La primera carta que anote en cada mano','gana permanentemente {C:chips}fichas{} iguales al #1#%','de las fichas de la mano anterior de esta ronda.'},function(s,c,card)if not clean(c)then return end;if c.setting_blind then s.r710_prev=0;prevfirst[card]=nil end;if c.before then prevfirst[card]=nil end;if scored(c)and not prevfirst[card]then prevfirst[card]=true;H.buff_card(c.other_card,(s.r710_prev or 0)*(param(s,'zerco_tarlton','percent')/100),0,0)end;if c.after and hand_chips~=nil then s.r710_prev=hand_chips end end)
 -- Held-card scoring via the same AIJ context used by the existing Bizco².
 local function held_scoring(s,c,card,count,bonus)
  if c.before or c.setting_blind then s.r710_scored=false;s.r710_targets={}end
  if c.destroy_card and c.cardarea==G.hand and not c.jfus_rw710_destroy and SMODS.calculate_context then
   local selected=false;for i,p in ipairs(G.hand.cards or {})do if i<=count and p==c.destroy_card then selected=true end end
   if selected then return SMODS.calculate_context({full_hand=c.full_hand,scoring_hand=c.scoring_hand,scoring_name=c.scoring_name,poker_hands=c.poker_hands,destroy_card=c.destroy_card,destroying_card=c.destroy_card,cardarea=G.play,jfus_rw710_destroy=true})end
  end
  if c.all_in_jest and c.all_in_jest.after_scoring_cards and not s.r710_scored and type(SMODS.score_card)=='function'then
   s.r710_scored=true;local cards={};for i,p in ipairs(G.hand.cards or {})do if i<=count then cards[#cards+1]=p end end
   return {card=card,func=function()for _,p in ipairs(cards)do if H.live(p)and p.area==G.hand then SMODS.score_card(p,{cardarea=G.play,full_hand=c.full_hand,scoring_hand=c.scoring_hand,scoring_name=c.scoring_name,poker_hands=c.poker_hands})end end end}
  end
  if bonus and scored(c)then for i,p in ipairs(G.hand.cards or {})do if i<=count and p==c.other_card then return {chips=bonus*chips(G.hand.cards,p)}end end end
 end
 add('bizco_komar','Bizkomar',{}, {'Las #1# cartas del extremo izquierdo en mano anotan.','','Cada una recibe #2# veces las {C:chips}fichas base{}','de las demás cartas en mano.'},function(s,c,card)if clean(c)then return held_scoring(s,c,card,param(s,'bizco_komar','count'),param(s,'bizco_komar','factor'))end end)
 add('bizco_nai_teh','Bizteh',{r710_size=3}, {'{C:money}+#1# tamaño de mano{}','','Al derrotar una ciega jefe, gana permanentemente','{C:money}+#2# tamaño de mano{}.','','Anotan las primeras #1# cartas','del extremo izquierdo en mano.'},function(s,c,card)if not clean(c)then return end;if H.boss_win(c)then s.r710_size=(s.r710_size or 3)+param(s,'bizco_nai_teh','size_gain') end;return held_scoring(s,c,card,amount(card,'hand_size',s.r710_size or 3),false)end,nil,function(s)return {hand_size=s.r710_size or 3}end,function(s,card)return {fmt(amount(card,'hand_size',s.r710_size or 3))}end,{field('size','Tamaño de mano aportado',3,'r710_size',0,1000,true)})
 -- Free Rare packs queued across shops; generated packs never earn another.
 local function give_packs(s)
  local n=s.r710_packs or 0;if n==0 then return end
  local epoch=G.GAME.jfus_rw_shop_epoch or 0;if s.r710_shop==epoch then return end;s.r710_shop=epoch
  H.defer(function()if not(G.shop_booster and SMODS.add_booster_to_shop)then return end;local pool=H.pool('Booster',function(d)return d.kind=='aij_rare'or(d.key or ''):match('^p_aij_rare_')end);if #pool==0 then return end
   local made=0;for i=1,n do local k=H.pick(pool,1,'rw710_rare')[1];local prior={};for _,v in ipairs(G.shop_booster.cards or {})do prior[v]=true end;local p=SMODS.add_booster_to_shop(k);if not p then for _,v in ipairs(G.shop_booster.cards or {})do if not prior[v]then p=v;break end end end;if p and p.ability then p.ability.jfus_rw710_pack=true;p.ability.couponed=true;p.ability.jfus_pack_price=0;if p.set_cost then p:set_cost()end;p.cost=0;made=made+1 end end;s.r710_packs=math.max(0,(s.r710_packs or 0)-made)
  end)
 end
 add('cairoli_saluto','Cairaluto',{r710_packs=0}, {'Cada paquete omitido crea #3# {C:rare}Paquetes Raros{}','gratis en la próxima tienda.','','Cada ciega omitida crea #2# Paquetes Raros.','{C:inactive}(#1# pendientes; los generados no cuentan){}'},function(s,c,card)if not clean(c)then return end;if c.skip_blind then s.r710_packs=(s.r710_packs or 0)+amount(card,'repetitions',param(s,'cairoli_saluto','skip_blind')) elseif c.skipping_booster and not((c.card or c.booster or {}).ability and (c.card or c.booster).ability.jfus_rw710_pack)then s.r710_packs=(s.r710_packs or 0)+amount(card,'repetitions',param(s,'cairoli_saluto','skip_pack')) elseif c.starting_shop then give_packs(s)end end,nil,nil,function(s)return {fmt(s.r710_packs or 0)}end,{field('pending','Paquetes pendientes',0)})
 -- Preserve cash bonus on the physical card rather than tying it to the owner.
 local function colscore(s,c)if scored(c)then return {dollars=param(s,'colquhoun_thalia','cash')}end end
 add('colquhoun_thalia','Colthalia',{}, {'Cada carta que anote otorga {C:money}$#1#{}.','','Si descartas una sola carta, esta gana','{C:attention}+#2# reactivaciones{} y {C:money}+$#3#{} al anotar,','permanentemente.'},function(s,c)if clean(c)and c.pre_discard and not c.hook and #(c.full_hand or {})==1 then local p=c.full_hand[1];H.buff_card(p,0,0,param(s,'colquhoun_thalia','reps'));H.buff(p,'perma_p_dollars',param(s,'colquhoun_thalia','perma_cash'))end;return colscore(s,c)end,colscore)
 -- Modifier on native pack instance, only once per copy of the Divine.
 local function pack_bonus(p)
  if not p or not p.ability or (H.center(p)or {}).set~='Booster'then return end
  local a=p.ability;local extra,choose,count=0,0,0;for _,j in ipairs(H.cards(G.jokers,H.active))do if (H.center(j)or {}).key=='j_jfus_div_coryat_saluto'then local s=j.ability.extra;extra=extra+param(s,'coryat_saluto','extra');choose=choose+param(s,'coryat_saluto','choose');count=count+1 end end
  local prev=a.jfus_rw710_pack_bonus or 0;local pe=a.jfus_p1_pack_extra or 3*prev;local pc=a.jfus_p1_pack_choose or prev
  if pe~=extra or pc~=choose then a.extra=(a.extra or 0)+extra-pe;a.choose=(a.choose or 1)+choose-pc end
  a.jfus_rw710_pack_bonus=count;a.jfus_p1_pack_extra=extra;a.jfus_p1_pack_choose=choose
 end
 add('coryat_saluto','Coryluto',{}, {'Los paquetes potenciadores contienen','{C:attention}#1# cartas adicionales{} y #2# elecciones más.'},function(s,c)if clean(c)and(c.starting_shop or c.reroll_shop)then H.defer(function()for _,p in ipairs(H.cards(G.shop_booster))do pack_bonus(p)end end)end end)
 local function discardrep(s,c)
  if c.repetition and c.other_card and not c.other_card.debuff and not c.retrigger_joker and (c.cardarea==G.discard or (c.other_context and c.other_context.discard))then return {repetitions=math.max(0,s.r710_discards or 0)*param(s,'marceau_pipine','reps')}end
 end
 add('marceau_pipine','Marcepine',{r710_discards=0},{'{C:red}+#1# descartes{}','','Las habilidades de las cartas descartadas se','reactivan {C:attention}#2#{} veces por cada descarte restante.'},function(s,c)if clean(c)and c.pre_discard then s.r710_discards=math.max(0,(G.GAME.current_round.discards_left or 0)-(c.hook and 0 or 1))end;return discardrep(s,c)end,discardrep,function(s)return {discards=param(s,'marceau_pipine','discards')}end)
 local function gonsze_score(s,c,card)
  if c.joker_main then local edited,plain={},{};for _,p in ipairs(H.cards(G.jokers,H.active))do if p~=card then local r=(H.center(p)or {}).rarity;if r then local t=p.edition and edited or plain;t[r]=(t[r]or 0)+1 end end end;local n=0;for k,x in pairs(plain)do n=n+x*(edited[k]or 0)end;return {xmult=H.times(1,param(s,'gonella_you_zhan','factor'),n)}end
 end
 add('gonella_you_zhan','Gonsze',{r710_sale=false},{'Al vender un comodín sin Edición, crea 2','comodines de su misma rareza, uno con Edición','y otro sin Edición (una vez por ciega).','','Cada comodín sin Edición otorga {X:mult,C:white}X#1#{} Multi','por cada comodín con Edición de su misma rareza.'},function(s,c,card)
  if clean(c)then if c.setting_blind then s.r710_sale=false end;local p=c.card or c.selling_card;local v=type(p)=='table'and H.center(p);if c.selling_card and v and v.set=='Joker'and p~=card and not p.edition and nondiv(v)and not (p.ability or {}).jfus_rw710_gonsze and not s.r710_sale then
   local pool=H.pool('Joker',function(q)return nondiv(q)and q.rarity==v.rarity end);local ed=H.pick(H.edition_keys(),1,'rw710_gonsze_ed')[1];if #pool>0 and ed then s.r710_sale=true;H.defer(function()for i=1,2 do if H.empty_slots()>0 then local k=H.pick(pool,1,'rw710_gonsze')[1];local new=SMODS.create_card{set='Joker',key=k,area=G.jokers,no_edition=true,skip_materialize=true,allow_duplicates=true};if new and H.center(new).key==k then new.ability.jfus_rw710_gonsze=true;if i==1 then new:set_edition(ed,true,true)end;new:add_to_deck();G.jokers:emplace(new);if new.start_materialize then new:start_materialize()end end end end end)end
  end end;return gonsze_score(s,c,card)
 end,gonsze_score)
 local function gold(k)local v=(G.P_TAGS or {})[k];return v and v.config and v.config.aij and v.config.aij.upgrade end
 local function upgraded(k,validate_pool)for _,v in ipairs(H.tag_keys())do local u=gold(v);if u and (u==k or 'tag_'..u==k)then local center=G.P_TAGS[v];if not validate_pool or type(center.in_pool)~='function'then return v end;local ok,allowed=pcall(center.in_pool,center);if ok and allowed then return v end end end end
 add('pablillos_toto','Pablototo',{}, {'Las etiquetas estándar se convierten en sus','equivalentes {C:money}doradas{}.','','Crea #1# copias adicionales de cada etiqueta','dorada obtenida.'},function(s,c)local tag=H.added_tag(c);if clean(c)and tag and gold(tag.key)and not tag.jfus_rw710_tag_copy then H.tag(tag.key,param(s,'pablillos_toto','copies'),'jfus_rw710_tag_copy')end end)
 -- Append slots without changing any old dynamic token or revision identifier.
 local p1={
  biancolleli_tarlton={{id="p1_factor",key="p1_factor",label="Factor del mayor valor anterior",default=1,min=0,max=100,integer=false}},
  coryat_saluto={{id="p1_extra",key="p1_extra",label="Cartas adicionales por paquete",default=3,min=0,max=100,integer=true},{id="p1_choose",key="p1_choose",label="Elecciones adicionales por paquete",default=1,min=0,max=100,integer=true}},
  bizco_nai_teh={{id="p1_size_gain",key="p1_size_gain",label="Tamaño de mano por jefe",default=1,min=0,max=100,integer=true}},
  borra_angoulevent={{id="p1_base",key="p1_base",label="Reactivaciones iniciales",default=2,min=0,max=100,integer=true},{id="p1_goal_start",key="p1_goal_start",label="Meta inicial de acciones",default=100,min=1,max=1000000,integer=true},{id="p1_reps_gain",key="p1_reps_gain",label="Reactivaciones por meta",default=1,min=0,max=100,integer=true},{id="p1_goal_gain",key="p1_goal_gain",label="Aumento de la meta",default=100,min=0,max=1000000,integer=true}},
  bizco_komar={{id="p1_count",key="p1_count",label="Cartas en mano que anotan",default=3,min=0,max=100,integer=true},{id="p1_factor",key="p1_factor",label="Factor de fichas base",default=3,min=0,max=100,integer=false}},
  hardy_sommers={{id="p1_levels",key="p1_levels",label="Niveles por carta mejorada con Edición",default=1,min=0,max=100,integer=true}},
  sommers_pipine={{id="p1_discards",key="p1_discards",label="Descartes adicionales",default=3,min=0,max=100,integer=true},{id="p1_levels",key="p1_levels",label="Niveles por descarte",default=2,min=0,max=100,integer=true}},
  bluet_talhak={{id="p1_blind_choices",key="p1_blind_choices",label="Espectrales al seleccionar ciega",default=1,min=0,max=20,integer=true},{id="p1_boss_choices",key="p1_boss_choices",label="Espectrales adicionales por jefe",default=2,min=0,max=20,integer=true}},
  laurel_fortunato={{id="p1_factor",key="p1_factor",label="XMulti por tipo de Mejora",default=2,min=1,max=100,integer=false}},
  bozo_guillaume={{id="p1_slots",key="p1_slots",label="Espacios de comodín",default=3,min=0,max=100,integer=true},{id="p1_empty_step",key="p1_empty_step",label="Espacios vacíos por recompensa",default=2,min=1,max=100,integer=true}},
  dicky_thalia={{id="p1_reps",key="p1_reps",label="Reactivaciones por carta no robada",default=1,min=0,max=100,integer=true}},
  melpomene_komar={{id="p1_factor",key="p1_factor",label="Factor de fichas y Multi base",default=2,min=0,max=100,integer=false}},
  antonio_fantasio={{id="p1_mult",key="p1_mult",label="Multi permanente por anotación",default=2,min=0,max=1000000,integer=false}},
  guillaume_pompey={{id="p1_slots",key="p1_slots",label="Espacios de comodín",default=5,min=0,max=100,integer=true},{id="p1_factor",key="p1_factor",label="XMulti inicial por comodín",default=2,min=1,max=100,integer=false},{id="p1_empty_gain",key="p1_empty_gain",label="XMulti por espacio vacío",default=1,min=0,max=100,integer=false}},
  dacosta_pompey={{id="p1_count",key="p1_count",label="Comodines a copiar",default=3,min=1,max=20,integer=true}},
  touchstone_komar={{id="p1_size",key="p1_size",label="Tamaño de mano",default=4,min=0,max=100,integer=true},{id="p1_factor",key="p1_factor",label="Factor de fichas base",default=2,min=0,max=100,integer=false}},
  thalia_nedda={{id="p1_reps",key="p1_reps",label="Reactivaciones por Reina descartada",default=2,min=0,max=100,integer=true},{id="p1_factor",key="p1_factor",label="XMulti por Reina en mano",default=3,min=1,max=100,integer=false}},
  triboulet_lavatch={{id="p1_factor",key="p1_factor",label="XMulti normal",default=3,min=1,max=100,integer=false},{id="p1_matching",key="p1_matching",label="XMulti del mismo palo",default=6,min=1,max=100,integer=false}},
  maestro_desafios={{id="p1_levels",key="p1_levels",label="Niveles por jefe derrotado",default=2,min=0,max=100,integer=true}},
  coryat_killigrew={{id="p1_slots",key="p1_slots",label="Espacios de Vale",default=3,min=0,max=100,integer=true},{id="p1_factor",key="p1_factor",label="XMulti por Vale",default=1.5,min=1,max=100,integer=false}},
  nedda_nichola={{id="p1_queens",key="p1_queens",label="Reinas creadas por ronda",default=2,min=0,max=20,integer=true},{id="p1_factor",key="p1_factor",label="XMulti por propiedad",default=2,min=1,max=100,integer=false}},
  touchstone_nichola={{id="p1_size",key="p1_size",label="Tamaño de mano adicional",default=3,min=0,max=100,integer=true},{id="p1_size_step",key="p1_size_step",label="Tamaño de mano por Reina",default=4,min=1,max=100,integer=true}},
  touchstone_pipine={{id="p1_size",key="p1_size",label="Tamaño de mano adicional",default=3,min=0,max=100,integer=true},{id="p1_discards",key="p1_discards",label="Descartes adicionales",default=3,min=0,max=100,integer=true},{id="p1_chips",key="p1_chips",label="Fichas por carta descartada",default=10,min=0,max=1000000,integer=false}},
  marceau_nedda={{id="p1_factor",key="p1_factor",label="XMulti por Reina en mano",default=3,min=1,max=100,integer=false},{id="p1_reps",key="p1_reps",label="Reactivaciones por Reina adyacente",default=2,min=0,max=100,integer=true}},
  hardy_nedda={{id="p1_factor",key="p1_factor",label="XMulti por Reina mejorada",default=4,min=1,max=100,integer=false}},
  antonio_nichola={{id="p1_queens",key="p1_queens",label="Reinas creadas por ronda",default=1,min=0,max=20,integer=true},{id="p1_mult",key="p1_mult",label="Multi permanente por Reina anotada",default=5,min=0,max=1000000,integer=false}},
  dicky_bebe={{id="p1_hands",key="p1_hands",label="Manos adicionales",default=3,min=0,max=100,integer=true},{id="p1_gain",key="p1_gain",label="XMulti por mano restante",default=0.25,min=0,max=100,integer=false}},
  zerco_nichola={{id="p1_queens",key="p1_queens",label="Reinas negativas por ronda",default=2,min=0,max=20,integer=true}},
  zerco_angoulevent={{id="p1_reps",key="p1_reps",label="Reactivaciones de cartas con Edición",default=3,min=0,max=100,integer=true}},
  zerco_tarlton={{id="p1_percent",key="p1_percent",label="Porcentaje de fichas anteriores",default=10,min=0,max=1000,integer=false}},
  cairoli_saluto={{id="p1_skip_blind",key="p1_skip_blind",label="Paquetes por ciega omitida",default=2,min=0,max=20,integer=true},{id="p1_skip_pack",key="p1_skip_pack",label="Paquetes por paquete omitido",default=1,min=0,max=20,integer=true}},
  colquhoun_thalia={{id="p1_cash",key="p1_cash",label="Dinero por anotación",default=2,min=0,max=1000000,integer=false},{id="p1_reps",key="p1_reps",label="Reactivaciones permanentes",default=2,min=0,max=100,integer=true},{id="p1_perma_cash",key="p1_perma_cash",label="Dinero permanente al anotar",default=5,min=0,max=1000000,integer=false}},
  marceau_pipine={{id="p1_discards",key="p1_discards",label="Descartes adicionales",default=4,min=0,max=100,integer=true},{id="p1_reps",key="p1_reps",label="Reactivaciones por descarte restante",default=1,min=0,max=100,integer=true}},
  pablillos_toto={{id="p1_copies",key="p1_copies",label="Copias adicionales de etiqueta dorada",default=2,min=0,max=20,integer=true}},
  gonella_you_zhan={{id="p1_factor",key="p1_factor",label="XMulti por pareja de comodines",default=3,min=1,max=100,integer=false}},
 }
 for id,fields in pairs(p1)do
  local d=assert(defs[id]);local old=d.vars;local offset=#d.studio_fields
  for _,f in ipairs(fields)do d.state[f.key]=f.default;d.studio_fields[#d.studio_fields+1]=f end
  d.vars=function(s,card)
   local out=old(s,card)
   for i,f in ipairs(fields)do local v=s[f.key];if v==nil then v=d.state[f.key]end;v=D.dong.parameter(card,id,f.key,v);out[offset+i]=type(v)=='number' and v%1~=0 and math.abs(v)<1e9 and (string.format('%.6f',v):gsub('0+$',''):gsub('%.$',''):gsub('%.',',')) or fmt(v)end
   return out
  end
 end
 function M.install()
  if M.installed then return end;M.installed=true
  if type(add_tag)=='function'then local old=add_tag;add_tag=function(t,...)if G and G.GAME and G.jokers and t and not gold(t.key)then for _,p in ipairs(H.cards(G.jokers,H.active))do if ((H.center(p)or {}).key=='j_jfus_div_pablillos_toto' or (H.center(p)or {}).key=='j_jfus_div_pablillos_pablillos')then local k=upgraded(t.key,false);if k then local original=t;t=Tag(k);for n,v in pairs(original)do if type(n)=='string'and n:match('^jfus_')then t[n]=v end end;if original.ability and original.ability.orbital_hand then t.ability.orbital_hand=original.ability.orbital_hand end end;break end end end;return old(t,...)end end
  if CardArea and CardArea.emplace then local old=CardArea.emplace;CardArea.emplace=function(self,p,...)local r=old(self,p,...);if G and G.shop_booster==self then pack_bonus(p)end;return r end end
  if Card and Card.open then local old=Card.open;Card.open=function(self,...)pack_bonus(self);return old(self,...)end end
 end
 return M
end
