-- Chicot expansion. All IDs are stable; pending concepts are not registered.
return function(H)
local R={}
local function add(id,b,name,desc,state,fn,passive)
 R[#R+1]={id=id,a='j_chicot',b=b:match('^j_') and b or 'j_aij_'..b,name=name,desc=desc,state=state,calculate=fn,passive=passive}
end
local function blind() return G.GAME and G.GAME.blind end
local function boss() local b=blind(); return b and b.boss end
local function select_boss(c) return c.setting_blind and boss() end
local function win(c) return H.round_end(c) and not c.retrigger_joker and (c.beat_boss==true or (c.beat_boss==nil and boss())) end
local function active_boss() return boss() and not blind().disabled end
local function round() return G.GAME.current_round or {} end
local function held(c) return c.individual and c.cardarea==G.hand and c.other_card and not c.other_card.debuff and not c.end_of_round and not c.repetition end
local function reduce(f) local b=blind(); if b and b.boss and b.chips then b.chips=b.chips*f; if number_format then b.chip_text=number_format(b.chips) end end end
local function vouchers() local n=0; for _,v in pairs(G.GAME.used_vouchers or {}) do if v then n=n+1 end end; return n end
local function enhanced(v) local x=H.center(v); return x and x.set=='Enhanced' end
local function numbered(v) local r=H.rank(v); return r and r>=2 and r<=10 and not (H.center(v) and H.center(v).key=='m_stone') end
local function face_in(list) for _,v in ipairs(list or {}) do if H.face(v) and not v.debuff then return true end end; return false end
local function random_negative(set,n,stream,filter)
 local pool=H.pool(set,filter); for i=1,n do local k=H.pick(pool,1,stream)[1]; if k then H.spawn(set,k,true) end end
end
local function clean_joker(v) return not v.jfus_divine and not v.no_pool_flag and not v.no_doe and not v.demo end
local function clean_spectral(v) return not v.hidden end
local function position(card) for i,v in ipairs(G.jokers.cards) do if v==card then return i end end end
-- 03: charges persist on the planet, not on the divine that granted them.
add('eclipse_destino','dongfang','Eclipse del destino',{'Al vencer jefe, cada Planeta poseido recibe 1 carga.','Cada carga otorga 3 niveles adicionales al usarlo.'},{},function(s,c)
 if win(c) then for _,v in ipairs(H.cards(G.consumeables,H.is_planet)) do H.buff(v,'jfus_planet_levels',3) end end
end)
-- 04
add('justicia_universal','biancolleli','Justicia universal',{'Contra jefe, iguala fichas y Multi al valor mayor.','Cada jefe vencido aumenta ambas estadisticas 10%.','Jefes vencidos: #1#'},{x=0},function(s,c)
 if win(c) then s.x=s.x+1 end
 if c.final_scoring_step and boss() and hand_chips and mult then local m=hand_chips>mult and hand_chips or mult; local target=m*(1+.1*s.x); return {chips=target-hand_chips,mult=target-mult} end
end)
-- 08
add('conquista_caos','bozo','Conquista del caos',{'Al vencer jefe con su habilidad activa, crea 3','comodines Negativos aleatorios; 2 mas si usas','una sola mano.'},{},function(s,c)
 if win(c) and active_boss() then random_negative('Joker',3+((round().hands_played==1) and 2 or 0),'conquista_caos',clean_joker) end
end)
-- 09
add('rebelion_silenciosa','cairoli','Rebelion silenciosa',{'Saltar ciega o paquete reduce 10% el siguiente jefe.','Al vencerlo, cada reduccion se convierte en X0.5.','Multi: X#1# | Reducciones: #2#'},{x=1,y=0},function(s,c)
 if c.skip_blind or c.skipping_booster then s.y=s.y+1 end
 if select_boss(c) then reduce(.9^s.y) end
 if win(c) then s.x=s.x+.5*s.y; s.y=0 end
 if c.joker_main then return {xmult=s.x} end
end)
-- 10
add('recompensa_resistencia','colquhoun','Recompensa por resistencia',{'Cartas puntuadas dan $5 contra jefe. Cada jefe','aumenta $2 esa ganancia y $1 contra otras ciegas.'},{x=0},function(s,c)
 if win(c) then s.x=s.x+1 end
 if H.played(c) then local n=boss() and 5+2*s.x or s.x; if n>0 then return {dollars=n} end end
end)
-- 16
add('fortaleza_natural','laurel','Fortaleza natural',{'Cada carta mejorada reduce 1% los puntos de jefe','multiplicativamente. Contra jefe, las mejoradas dan X1.5.'},{},function(s,c)
 if select_boss(c) then reduce(.99^#H.cards(G.playing_cards,enhanced)) end
 if boss() and H.played(c) and enhanced(c.other_card) then return {xmult=1.5} end
end)
-- 18
add('tragedia_dioses','melpomene','Tragedia de los dioses',{'Figuras contra jefe dan #1# veces fichas y Multi base','de la mano. Vencer jefe usando figuras suma 0.5.'},{x=3,used=false},function(s,c)
 if c.setting_blind then s.used=false end
 if boss() and c.before and face_in(c.scoring_hand) then s.used=true end
 if boss() and H.played(c) and H.face(c.other_card) then local h=G.GAME.hands[c.scoring_name]; if h then return {chips=h.chips*s.x,mult=h.mult*s.x} end end
 if win(c) and s.used then s.x=s.x+.5 end
end)
-- 20
add('fortaleza_oro','pengelding','Fortaleza de oro',{'Cada $10 de valor de venta total: X0.25 extra por','carta retenida y -5% puntos de jefe multiplicativo.'},{},function(s,c)
 local total=0; for _,v in ipairs(H.cards(G.jokers)) do total=total+(v.sell_cost or 0) end; local n=math.floor(math.max(0,total)/10)
 if select_boss(c) then reduce(.95^n) end
 if held(c) then return {xmult=1+.25*n} end
end)
-- 23
add('maestro_desafios','sommers','Maestro de los desafios',{'Contra jefe, cada mano jugada sube 3 niveles.','Al vencerlo, las manos usadas suben 5 niveles mas.'},{used={}},function(s,c,card)
 if c.setting_blind then s.used={} end
 if boss() and c.before and c.scoring_name then s.used[c.scoring_name]=true; H.level(c.scoring_name,3,card) end
 if win(c) then for k in pairs(s.used) do H.level(k,5,card) end end
end)
-- 26
add('territorio_conquistado','xinmo','Territorio conquistado',{'+2 espacios de comodin. Cada 2 jefes vencidos','con habilidad activa: +1 espacio y +1 tamano de mano.'},{x=0},function(s,c) if win(c) and active_boss() then s.x=s.x+1 end end,function(s) local n=math.floor(s.x/2); return {joker_slots=2+n,hand_size=n} end)
-- 27
add('tiempo_divino','bebe','Tiempo divino',{'Duplica manos disponibles al comenzar cada jefe.','Cada mano sobrante da +1 mano para el siguiente jefe','(hasta 20 adicionales). Bonus siguiente: #1#'},{x=0},function(s,c)
 if select_boss(c) then local n=round().hands_left or 0; H.adjust_round('hands',n+s.x); s.x=0 end
 if win(c) then s.x=math.min(20,math.max(0,round().hands_left or 0)) end
end)
-- 29
add('constitucion_divina','killigrew','Constitucion divina',{'Cada vale: X1 Multi adicional y -5% puntos de jefe','multiplicativamente. Con 10 vales desactiva al jefe.'},{},function(s,c,card)
 local n=vouchers(); if select_boss(c) then reduce(.95^n); if n>=10 then H.disable_boss(card,c) end end
 if c.joker_main then return {xmult=1+n} end
end)
-- 31: rewards are serializable and can be claimed later in Premios.
add('ultima_voluntad_divina','martellino','Ultima voluntad divina',{'Cada jefe vencido da una carga. Al vender durante','un jefe, lo desactiva y permite elegir un comodin','Negativo por carga. Cargas: #1#'},{x=0},function(s,c,card)
 if win(c) then s.x=s.x+1 end
 if c.selling_self and boss() and G.STATES and G.STATE==G.STATES.SELECTING_HAND then H.disable_boss(card,c); if s.x>0 and H.queue_choice('Joker',s.x,true,'Ultima voluntad divina') then s.x=0 end end
end)
-- 32
add('universo_creciente','nai_teh','Universo creciente',{'Cada jefe vencido: +2 tamano de mano. Cada carta','sobre el tamano inicial reduce 3% puntos de jefe.'},{x=0},function(s,c)
 if win(c) then s.x=s.x+1 end
 if select_boss(c) then local initial=G.GAME.jfus_initial_hand_size; if initial then reduce(.97^math.max(0,(G.hand.config.card_limit or initial)-initial)) end end
end,function(s) return {hand_size=2*s.x} end)
-- 34
add('rebelion_numeros','thomazina','Rebelion de los numeros',{'Las numeradas ganan +2 fichas acumuladas al puntuar,','+10 contra jefe. Vencerlo solo con numeradas duplica','las fichas. Actual: +#1#'},{x=0,only=true,played=false},function(s,c)
 if c.setting_blind then s.only=true; s.played=false end
 if boss() and c.before then s.played=true; for _,v in ipairs(c.full_hand or {}) do if not numbered(v) then s.only=false end end end
 if H.played(c) and numbered(c.other_card) then s.x=s.x+(boss() and 10 or 2); return {chips=s.x} end
 if win(c) and s.only and s.played then s.x=s.x*2 end
end)
-- 39
add('exorcismo','bluet','Exorcismo',{'Al seleccionar jefe crea 3 Espectrales Negativas.','Cada Espectral usada durante ese jefe reduce sus','puntos 15% multiplicativamente.'},{},function(s,c)
 if select_boss(c) then random_negative('Spectral',3,'exorcismo',clean_spectral) end
 if boss() and c.using_consumeable and H.center(c.consumeable) and H.center(c.consumeable).set=='Spectral' then reduce(.85) end
end)
-- 40
add('extincion_divina','dor','Extincion divina',{'Ultima mano contra jefe: eleva Multi a ^#1#.','Vencerlo usando la ultima mano suma 0.1 al exponente.'},{x=1.5},function(s,c)
 if boss() and c.final_scoring_step and round().hands_left==0 and mult then return {mult=mult^s.x-mult} end
 if win(c) and round().hands_left==0 then s.x=s.x+.1 end
end)
-- 45
add('fuerza_unificada','komar','Fuerza unificada',{'Cartas puntuadas contra jefe reciben fichas base de','las demas jugadas; las debilitadas aportan el triple.'},{},function(s,c)
 if boss() and H.played(c) then local n=0; for _,v in ipairs(c.full_hand or {}) do if v~=c.other_card then n=n+((v.base and v.base.nominal) or 0)*(v.debuff and 3 or 1) end end; return {chips=n} end
end)
-- 49
add('negacion_absoluta','pipine','Negacion absoluta',{'Contra jefe +5 descartes, +1 por jefe vencido.','Cada descarte usado reduce sus puntos 5% multiplicativo.'},{x=0},function(s,c)
 if select_boss(c) then H.adjust_round('discards',5+s.x) end
 if boss() and c.pre_discard and not c.hook then reduce(.95) end
 if win(c) then s.x=s.x+1 end
end)
-- 52
add('ultimo_desafio','taillefer','El ultimo desafio',{'Gana X0.5 por mano, comienza X3. Vencer jefe activo','duplica el Multi. Se destruye al vencerlo sin manos.','Actual: X#1#'},{x=3},function(s,c,card)
 if c.before then s.x=s.x+.5 end
 if c.joker_main then return {xmult=s.x} end
 if win(c) then if active_boss() then s.x=s.x*2 end; if round().hands_left==0 then H.destroy({card}) end end
end)
-- 53
add('arsenal_dioses','talhak','Arsenal de los dioses',{'Al seleccionar jefe, elige #1# Espectral no secreta','Negativa. Vencer jefe activo suma una eleccion.'},{x=1},function(s,c)
 if select_boss(c) then H.queue_choice('Spectral',s.x,true,'Arsenal de los dioses') end
 if win(c) and active_boss() then s.x=s.x+1 end
end)
-- 54
add('memoria_conquista','tarlton','Memoria de la conquista',{'Vencer jefe almacena 5% de las mayores fichas de una','mano contra el. Anade las fichas almacenadas a cada mano.'},{x=0,best=0},function(s,c)
 if c.setting_blind then s.best=0 end
 if c.joker_main then return {chips=s.x} end
 if boss() and c.final_scoring_step and hand_chips and hand_chips>s.best then s.best=hand_chips end
 if win(c) then s.x=s.x+.05*s.best; s.best=0 end
end)
-- 55: tag clones are marked before add_tag; none can recursively clone.
add('victoria_duplicada','toto','Victoria duplicada',{'Cada etiqueta obtenida genera #1# copias adicionales.','Vencer jefe activo suma una copia. No afecta a Doble','ni a las copias de esta habilidad.'},{x=2},function(s,c)
 if win(c) and active_boss() then s.x=s.x+1 end
 H.duplicate_tag(c,s.x)
end)
return R
end
