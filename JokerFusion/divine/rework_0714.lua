-- Studio reworks 2026-12-13. Latest edited descriptions take precedence over stale proposals.
-- New keys deliberately isolate retired counters and old Studio overrides.
return function(H,D,defs)
 local function field(key,label,default,min,max,int)return {id=key,key='rw714_'..key,label=label,default=default,min=min,max=max,integer=int==true}end
 local function value(s,key,default)local v=s['rw714_'..key];if v==nil then return default end;return v end
 local function fmt(v)if type(v)=='number' and v%1~=0 then return (string.format('%.6f',v):gsub('0+$',''):gsub('%.$',''):gsub('%.',','))end;return v end
 local function add(id,name,fields,state,lines,calc,score,reward,passive,live)
  local studio_fields={};for _,f in ipairs(fields)do state[f.key]=f.default;studio_fields[#studio_fields+1]=f end
  if live then studio_fields[#studio_fields+1]={id='current',label='Valor actual (dinámico)'}end
  defs[id]={name=name,state=state,desc=lines,calculate=calc or function()end,copy_score=score,copy_reward=reward,passive=passive,studio_fields=studio_fields,studio_revision='rw071.4',eternal_compat=true,vars=function(s,card)
   local out={};for i,f in ipairs(fields)do out[i]=fmt(s[f.key]~=nil and s[f.key]or f.default)end
   if live then for _,v in ipairs(live(s,card))do out[#out+1]=fmt(v)end end;return out
  end}
 end
 local function clean(c)return H.clean_event(c) and not c.jfus_rw_discard_replay end
 local function action(c) return H.borra_event(c) end
 local function actions(s)return s.rw714_actions or 0 end
 local function borra_x(s)return value(s,'base',1)+actions(s)*value(s,'gain',.05)end
 local function borra_score(s,c)if c.joker_main then return {xmult=borra_x(s)}end end
 add('borra_borra','Caos absoluto',{field('base','XMulti inicial',1,1,100,false),field('gain','XMulti por acción',.05,0,100,false)},{rw714_actions=0},
  {'{X:mult,C:white}X#1#{} {C:mult}Multi{} inicial. Gana {X:mult,C:white}#2#{} al XMulti','cuando ocurre {E:1,C:attention}cualquier cosa{}.', '{C:inactive}(Actualmente {X:mult,C:white}X#3#{} {C:inactive}Multi){}'},
  function(s,c)if action(c)then s.rw714_actions=actions(s)+1 end;return borra_score(s,c)end,borra_score,nil,nil,function(s)return {borra_x(s)}end)
 -- Each event awards the previous gain, then increases that gain.
 local function borra_gain(s)return actions(s)*value(s,'gain',.25)end
 local function borra_mult(s)local n=actions(s);return value(s,'base',0)+n*(n-1)/2*value(s,'gain',.25)end
 local function borra_d_score(s,c)if c.joker_main then return {mult=borra_mult(s)}end end
 add('borra_dongtong','Aceleración descontrolada',{field('base','Multi inicial',0,0,100000,false),field('gain','Aumento de Multi ganado por acción',.25,0,100,false),field('blind','Factor de puntuación de Ciega por acción',1.01,1,10,false)},{rw714_actions=0},
  {'Gana {C:mult}+#5# Multi{} cuando ocurre','{E:1,C:attention}cualquier cosa{}.', 'Aumenta esta ganancia en {C:mult}+#2#{}','cada vez que ocurre {E:1,C:attention}cualquier cosa{}.', '{C:inactive}(Actualmente {C:mult}+#4# Multi{})','','Cuando ocurre {E:1,C:attention}cualquier cosa{},','multiplica los puntos requeridos','de la Ciega actual por {C:attention}X#3#{}.'},
  function(s,c)
   if action(c)then s.rw714_actions=actions(s)+1;local g=G.GAME;local b=g.blind
    if b and b.chips and g.facing_blind~=false then b.chips=b.chips*value(s,'blind',1.01);if number_format then b.chip_text=number_format(b.chips)else b.chip_text=tostring(b.chips)end end
   end;return borra_d_score(s,c)
  end,borra_d_score,nil,nil,function(s)return {borra_mult(s),borra_gain(s)}end)
 defs.borra_dongtong.studio_revision='rw071.7'
 defs.borra_dongtong.studio_fields[#defs.borra_dongtong.studio_fields+1]={id='current_gain',label='Multi ganado en la próxima acción (dinámico)'}
 local function rep(c,area)return c.repetition and c.cardarea==area and c.other_card and not c.other_card.debuff and not c.retrigger_joker and not c.end_of_round end
 local function solo(s,c)if rep(c,G.play)and #(c.full_hand or G.play.cards or {})==1 then return {repetitions=math.max(0,value(s,'total',7)-1)}end end
 add('dongtong_angoulevent','Angoutong',{field('total','Anotaciones totales de carta única',7,1,100,true)},{},{'Si juegas una sola carta,','esta anota {C:attention}#1# veces{}.'},solo,solo)
 -- Laurel: 1.25 per distinct enhancement (edited text, not stale 1.5 limit).
 local function laurel_factor(s)
  local n,t=0,{};for _,p in ipairs(H.cards(G.playing_cards,H.enhanced))do n=n+1;local k=(H.center(p)or {}).key;if k then t[k]=true end end
  local kinds=0;for _ in pairs(t)do kinds=kinds+1 end
  return H.times(1+value(s,'gain',.25)*n,value(s,'kind',1.25),kinds)
 end
 local function laurel_score(s,c)if c.joker_main then return {xmult=laurel_factor(s)}end end
 add('laurel_laurel','Laurel²',{field('gain','Aumento por carta mejorada',.25,0,100,false),field('kind','Factor por tipo de mejora',1.25,1,100,false)},{},
  {'{X:mult,C:white}X1{} {C:mult}Multi{}, aumenta {X:mult,C:white}#1#{} por cada','carta mejorada de tu baraja.','','Aplica {X:mult,C:white}X#2#{} {C:mult}Multi{} por cada tipo de Mejora','diferente presente en tu baraja.','{C:inactive}(Actualmente {X:mult,C:white}X#3#{} {C:inactive}Multi){}'},laurel_score,laurel_score,nil,nil,function(s)return {laurel_factor(s)}end)
 local function cash(s)return value(s,'base',2)+(s.rw714_wins or 0)*value(s,'increase',2)end
 local function pay(s,c)if H.played(c)then return {dollars=cash(s)}end end
 add('colquhoun_colquhoun','Colquhoun²',{field('base','Dinero inicial por anotación',2,0,10000,false),field('increase','Aumento por Ciega derrotada',2,0,10000,false),field('rankcash','Dinero por rango distinto',2,0,10000,false)},{rw714_wins=0,rw714_ranks={},rw714_won=false},
  {'Cada carta que anote otorga {C:money}$#4#{}.', '(Inicialmente {C:money}$#1#{})','','Al derrotar una Ciega, aumenta este pago','en {C:money}$#2#{} y otorga {C:money}$#3#{} por cada rango','diferente anotado durante esa Ciega.'},
  function(s,c)
   if clean(c)then
    if c.setting_blind then s.rw714_ranks={};s.rw714_won=false end
    if H.played(c)and not H.stone(c.other_card)then local r=H.rank(c.other_card);if r and r>0 then s.rw714_ranks=s.rw714_ranks or {};s.rw714_ranks[tostring(r)]=true end end
    if H.round_end(c)and not s.rw714_won then s.rw714_won=true;s.rw714_wins=(s.rw714_wins or 0)+1;local n=0;for _ in pairs(s.rw714_ranks or {})do n=n+1 end;H.money(n*value(s,'rankcash',2))end
   end;return pay(s,c)
  end,pay,nil,nil,function(s)return {cash(s)}end)
 local function coryat_passive(s)return {shop_slots=value(s,'shops',6),boosters=value(s,'packs',4),vouchers=value(s,'vouchers',2)}end
 add('coryat_coryat','Coryat²',{field('shops','Espacios de Tienda',6,0,30,true),field('packs','Espacios de Paquetes',4,0,30,true),field('vouchers','Espacios de Vales',2,0,30,true),field('step','Compras por premio',5,1,1000,true)},{rw714_buys=0},
  {'{C:attention}+#1#{} espacios de Tienda, {C:attention}+#2#{} de Paquetes','y {C:attention}+#3#{} de Vales.','','Cada {C:attention}#4# Comodines comprados{} permite','elegir gratis uno entre 2 Comunes,','2 Poco Comunes y 2 Raros.','{C:inactive}(#5#){}'},
  function(s,c)if clean(c)and c.buying_card and not c.buying_self and (H.center(c.card)or {}).set=='Joker' then
   s.rw714_buys=(s.rw714_buys or 0)+1;local step=value(s,'step',5)
   while s.rw714_buys>=step do if not H.offer('Joker',{1,1,2,2,3,3},1,false,'Coryat²')then break end;s.rw714_buys=s.rw714_buys-step end
  end end,nil,nil,coryat_passive,function(s)return {tostring(s.rw714_buys or 0)..'/'..value(s,'step',5)}end)
 local function steel(p)
  local center=G.P_CENTERS.m_steel;if not center or not p.set_ability then return end
  local keep={};for k,v in pairs(p.ability or {})do if type(k)=='string'and(k:match('^perma_')or k=='jfus_perma_reps')then keep[k]=v end end
  p:set_ability(center);for k,v in pairs(keep)do p.ability[k]=v end
 end
 add('hardy_hardy','Hardy²',{}, {},{'Las cartas que anoten sin Edición','obtienen edición {C:aij_silver}Plata{}.','','Las cartas que anoten sin Mejora','obtienen mejora de {C:inactive}Acero{}.'},function(s,c)
  if clean(c)and c.before then for _,p in ipairs(c.scoring_hand or {})do if H.live(p)and not p.debuff then
   if not H.enhanced(p)then steel(p)end
   if not p.edition and G.P_CENTERS.e_aij_silver and p.set_edition then p:set_edition('e_aij_silver',true,true)end
  end end end
 end)
 -- Copy all other compatible Jokers using the existing native blueprint route.
 local function all_copy(s,c,card)
  if not(SMODS and SMODS.blueprint_effect)or c.retrigger_joker then return end
  local head,tail,seen=nil,nil,{}
  for _,v in ipairs(H.cards(G.jokers))do if v~=card and (H.center(v)or {}).key~='j_jfus_div_dacosta_dacosta' and H.copy_allowed(v)then
   local ctx={};for k,x in pairs(c)do ctx[k]=x end
   local e=SMODS.blueprint_effect(card,v,ctx)
   if type(e)=='table'and not seen[e]then
    if not head then head=e else tail.extra=e end;tail=e;seen[e]=true
    while type(tail.extra)=='table'and not seen[tail.extra]do tail=tail.extra;seen[tail]=true end
    if type(tail.extra)=='table'then tail.extra=nil end
   end
  end end;return head
 end
 add('dacosta_dacosta','D’acosta²',{}, {},{'Copia las habilidades compatibles de','todos tus otros {C:attention}Comodines{}.'},all_copy,all_copy)
 local function marceau(s,c)
  if not(c.repetition and c.other_card and not c.other_card.debuff and not c.retrigger_joker and not c.end_of_round)then return end
  if c.cardarea==G.hand or (G.discard and c.cardarea==G.discard)or (c.other_context and c.other_context.discard)then return {repetitions=value(s,'reps',5)}end
 end
 add('marceau_marceau','Marceau²',{field('reps','Reactivaciones adicionales',5,0,100,true)},{},{'Reactiva {C:attention}#1# veces{} más todos los efectos','al {C:red}descartar{} y en {C:attention}Mano{}.'},marceau,marceau)
 local function eligible_sale(c,card)
  if not clean(c)or not c.selling_card or c.card==card or not c.card or c.card.edition then return end
  local d=H.center(c.card);if d and d.set=='Joker'and not d.jfus_divine and d.rarity~='jfus_divine'then return d.rarity end
 end
 local function gonella_make(r,n)
  return H.random_spawn('Joker',n,true,'rw714_gonella',function(v)return v.rarity==r and not v.jfus_divine and not v.no_pool_flag and not v.no_doe and not v.demo end,'jfus_rarity_spawn')
 end
 local function gonella_reward(s,c,card)local r=eligible_sale(c,card);if r then gonella_make(r,1)end end
 add('gonella_gonella','Gonella²',{field('step','Ventas por creación adicional',5,1,1000,true)},{rw714_sales=0},
  {'Al vender un Comodín sin Edición, crea','un Comodín {C:dark_edition}Negativo{} de la misma rareza.','','Cada {C:attention}#1#{} ventas de este tipo, crea además','otro Comodín Negativo de esa rareza.','{C:inactive}(#2#){}'},
  function(s,c,card)local r=eligible_sale(c,card);if r then
   gonella_make(r,1);s.rw714_sales=(s.rw714_sales or 0)+1;local step=value(s,'step',5)
   if s.rw714_sales>=step and gonella_make(r,1)>0 then s.rw714_sales=s.rw714_sales-step end
  end end,nil,gonella_reward,nil,function(s)return {tostring(s.rw714_sales or 0)..'/'..value(s,'step',5)}end)
 -- These two definitions no longer grant global Dongtong amplification. Remove
 -- the old routing metadata so it cannot silently keep applying its passive.
 for _,id in ipairs({'borra_dongtong','dongtong_angoulevent'})do
  local d=D.by_key['j_jfus_div_'..id];assert(d,id);d.dong_spec=nil;d.dong_family=nil;d.dong_partner=nil;d.dong_text=nil;d.dong_copy=nil
 end
end
