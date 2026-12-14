-- API 3. New Canio recipes using shared engine operations. IDs are permanent.
return function(H)
local R={}
local function add(id,b,name,desc,state,fn,passive)
 R[#R+1]={id=id,a='j_caino',b=b:match('^j_') and b or 'j_aij_'..b,name=name,desc=desc,state=state,calculate=fn,passive=passive}
end
local function faces(c) return H.removed(c) and H.faces(c.removed) or 0 end
local function gain(s,c) local n=faces(c); s.n=(s.n or 0)+n; return n end
local function boss(c) return H.round_end(c) and (c.beat_boss or H.boss_key()) end
local function first_face(c) for _,v in ipairs(c.scoring_hand or {}) do if H.face(v) and not v.debuff then return v end end end
local function held(c) return c.individual and c.cardarea==G.hand and c.other_card and not c.other_card.debuff and not c.end_of_round end
local function random_key(set,key,filter) return H.pick(H.pool(set,filter),1,key)[1] end
local function thresholds(s,c,step,fn) local n=faces(c); for i=1,n do s.n=s.n+1; if s.n%step==0 then fn(s.n) end end end
add('ultimo_acto','j_yorick','Ultimo acto',{'Cada 13 descartes obtiene una Sentencia.','Consume una para reactivar 2 veces la primera figura','y destruirla. Cada sacrificio suma una reactivacion.','Sentencias: #1# | Reactivaciones: #2#'},{x=0,y=2,n=0},function(s,c,card)
 if H.discard(c) then s.n=s.n+1; if s.n>=13 then s.n=s.n-13; s.x=s.x+1 end end
 if c.repetition and c.cardarea==G.play and s.x>0 and first_face(c)==c.other_card and not card.jfus_act_target then card.jfus_act_target=c.other_card; s.x=s.x-1; return {repetitions=s.y} end
 if c.before then card.jfus_act_target=nil end
 if c.destroy_card and c.destroy_card==card.jfus_act_target then return {remove=true} end
 if H.removed(c) and card.jfus_act_target then for _,v in ipairs(c.removed or {}) do if v==card.jfus_act_target then s.y=s.y+1; card.jfus_act_target=nil; break end end end
end)
add('verdugo_dioses','j_chicot','Verdugo de dioses',{'Al elegir jefe, sacrifica una figura para desactivarlo.','Cada sacrificio propio reduce 10% los futuros jefes.'},{x=0},function(s,c,card)
 if c.setting_blind and (H.boss_key() or (c.blind and c.blind.boss)) then
  local b=G.GAME.blind; local prior=s.x; if H.sacrifice(1,'verdugo')>0 then H.disable_boss(card,c); s.x=s.x+1 end
  if b and prior>0 then b.chips=b.chips*0.9^prior; if b.chip_text~=nil and number_format then b.chip_text=number_format(b.chips) end end
 end
end)
add('balanza_almas','biancolleli','Balanza de almas',{'Al final suma a la estadistica menor el 5% de la mayor','por figura destruida, maximo 200%.','Figuras: #1#'},{x=0},function(s,c)
 s.x=s.x+faces(c); if c.final_scoring_step and hand_chips and mult then local f=math.min(2,.05*s.x); if hand_chips<mult then return {chips=mult*f} else return {mult=hand_chips*f} end end
end)
add('deuda_sangre','bogdonoff','Deuda de sangre',{'Limite de deuda $50 + $15 por figura destruida.','X1 + X1 por cada $50 de deuda actual.'},{n=0},function(s,c) gain(s,c); if c.joker_main then return {xmult=1+math.floor(math.max(0,-G.GAME.dollars)/50)} end end,function(s) return {debt=50+15*s.n} end)
add('ejercito_muertos','bozo','Ejercito de los muertos',{'Cada 5 figuras destruidas crea un comodin Negativo.','Cada 25 figuras suma un comodin por activacion.'},{n=0},function(s,c)
 thresholds(s,c,5,function(n) for i=1,1+math.floor(n/25) do local k=random_key('Joker','ejercito',function(v) return not v.jfus_divine and not v.no_pool_flag and not v.no_doe and (v.rarity==1 or v.rarity==2 or v.rarity==3 or v.rarity==4) end); if k then H.spawn('Joker',k,true) end end end)
end)
add('renuncia_eterna','cairoli','Renuncia eterna',{'Saltar una ciega o paquete sacrifica hasta 2 figuras.','Cada figura destruida suma X0.75. Actual: X#1#'},{x=1},function(s,c) s.x=s.x+.75*faces(c); if c.skip_blind or c.skipping_booster then H.sacrifice(2,'renuncia') end; if c.joker_main then return {xmult=s.x} end end)
add('mercado_almas','coryat','Mercado de almas',{'Cada 3 figuras: +1 espacio de tienda.','Cada 9: +1 paquete. Cada 18: +1 vale.'},{n=0},function(s,c) gain(s,c) end,function(s) return {shop_slots=math.floor(s.n/3),boosters=math.floor(s.n/9),vouchers=math.floor(s.n/18)} end)
add('rostros_robados','dacosta','Rostros robados',{'Copia el comodin compatible a la derecha.','Cada 5 figuras permite copiar uno mas.'},{n=0},function(s,c,card) gain(s,c); return H.copy_right(card,c,1+math.floor(s.n/5)) end)
add('cementerio_oculto','dicky','Cementerio oculto',{'Al final de ronda destruye figuras que quedaron en el mazo.','Cada figura destruida da X0.25 permanente a 3 cartas.'},{},function(s,c)
 local n=faces(c); if n>0 then for i=1,n do for _,v in ipairs(H.pick(H.cards(G.playing_cards,function(v) for _,d in ipairs(c.removed) do if v==d then return false end end; return true end),3,'cementerio')) do H.buff(v,'perma_x_mult',.25) end end end
 if H.round_end(c) then H.destroy(H.cards(G.deck,H.face)) end
end)
add('reencarnacion_prohibida','gonella','Reencarnacion prohibida',{'Figura destruida sin edicion: copia con edicion aleatoria.','Figura destruida con edicion: suma X2 Multi.','Actual: X#1#'},{x=1},function(s,c)
 if H.removed(c) then for _,v in ipairs(c.removed or {}) do if H.face(v) then if v.edition then s.x=s.x+2 else local k=H.pick(H.edition_keys(),1,'reencarnacion')[1]; if k then H.copy_playing(v,k) end end end end end; if c.joker_main then return {xmult=s.x} end
end)
add('ultima_representacion','melpomene','Ultima representacion',{'Primera figura puntuada da #1# veces fichas y Multi base','de la mano; se destruye. Cada sacrificio suma 1.'},{x=3},function(s,c,card)
 if c.before then card.jfus_repr_target=first_face(c); card.jfus_repr_scored=false end
 if H.played(c) and c.other_card==card.jfus_repr_target and not card.jfus_repr_scored then local h=G.GAME.hands[c.scoring_name]; if h then card.jfus_repr_scored=true; return {chips=h.chips*s.x,mult=h.mult*s.x} end end
 if c.destroy_card and c.destroy_card==card.jfus_repr_target and card.jfus_repr_scored then return {remove=true} end
 if H.removed(c) and card.jfus_repr_target then for _,v in ipairs(c.removed or {}) do if v==card.jfus_repr_target then s.x=s.x+1; card.jfus_repr_target=nil; break end end end
end)
add('conocimiento_prohibido','sommers','Conocimiento prohibido',{'Figuras destruidas tras puntuar suben 3 niveles la mano.','Cada 10 figuras suma un nivel a la recompensa.'},{n=0},function(s,c,card)
 local n=faces(c); if n>0 then for i=1,n do s.n=s.n+1; if c.scoring_hand and c.scoring_name then H.level(c.scoring_name,3+math.floor(s.n/10),card) end end end
end)
add('legado_espectral','thalia','Legado espectral',{'Cada figura destruida almacena 2 reactivaciones.','Primer descarte de ronda de exactamente una carta:','transfiere todas a esa carta. Cargas: #1#'},{x=0,used=false},function(s,c)
 s.x=s.x+2*faces(c); if c.setting_blind then s.used=false end
 if H.discard(c) and not s.used then s.used=true; if #(c.full_hand or {})==1 then H.buff(c.other_card,'jfus_perma_reps',s.x); s.x=0 end end
end)
add('trono_huesos','xinmo','Trono de huesos',{'Comienza con +2 espacios de comodin.','Cada 8 figuras: +1 espacio. Cada 16: +1 mano.'},{n=0},function(s,c) gain(s,c) end,function(s) return {joker_slots=2+math.floor(s.n/8),hand_size=math.floor(s.n/16)} end)
add('vida_despues_muerte','bebe','Vida despues de la muerte',{'+2 manos por ronda. Cada figura recupera una mano.','Cada 5 figuras: +1 mano inicial permanente.'},{n=0},function(s,c) local n=gain(s,c); if n>0 then H.adjust_round('hands',n) end end,function(s) return {hands=2+math.floor(s.n/5)} end)
add('expansion_eterna','nai_teh','Expansion eterna',{'Cada figura: +1 tamano de mano hasta siguiente jefe.','Al derrotarlo, conserva la mitad redondeada abajo.'},{n=0,permanent=0},function(s,c) gain(s,c); if boss(c) then s.permanent=s.permanent+math.floor(s.n/2); s.n=0 end end,function(s) return {hand_size=s.n+s.permanent} end)
add('vacio_absoluto','zerco','Vacio absoluto',{'Cada 3 figuras destruidas obtiene una carga.','Al puntuar carta sin edicion, gasta una carga','para darle Negativa.'},{n=0,x=0},function(s,c) thresholds(s,c,3,function() s.x=s.x+1 end); if H.played(c) and not c.other_card.edition and s.x>0 and c.other_card.set_edition then c.other_card:set_edition({negative=true},true,true); s.x=s.x-1 end end)
add('apocalipsis','dor','Apocalipsis',{'En ultima mano eleva el Multi a ^#1#.','Cada figura destruida suma 0.025 al exponente.'},{x=1.3},function(s,c) s.x=s.x+.025*faces(c); if c.final_scoring_step and G.GAME.current_round.hands_left==0 and mult then return {mult=mult^s.x-mult} end end)
add('sangre_universal','fantasio','Sangre universal',{'Rangos de figuras destruidas pasan a ser todos los palos.','Los rangos transformados dan X1.5 individual.'},{ranks={}},function(s,c) if H.removed(c) then for _,v in ipairs(c.removed or {}) do if H.face(v) then local r=H.rank(v); if r then s.ranks[r]=true; for _,p in ipairs(H.cards(G.playing_cards)) do if H.rank(p)==r then p.ability.jfus_all_suits=true end end end end end end; if H.played(c) and s.ranks[H.rank(c.other_card)] then return {xmult=1.5} end end)
add('reino_caidos','guillaume','Reino de los caidos',{'Al vencer jefe con menos de 5 comodines,','sacrifica hasta 5 figuras. Cada una da +1 espacio.'},{n=0},function(s,c) if boss(c) and #G.jokers.cards<5 then s.n=s.n+H.sacrifice(5,'reino') end end,function(s) return {joker_slots=s.n} end)
add('memoria_muertos','komar','Memoria de los muertos',{'Al destruir figura almacena doble de sus fichas base.','Cada carta puntuada recibe lo almacenado mas fichas','base de todas las otras cartas jugadas. Actual: #1#'},{x=0},function(s,c) if H.removed(c) then for _,v in ipairs(c.removed or {}) do if H.face(v) then s.x=s.x+2*(v.base.nominal or 0) end end end; if H.played(c) then local n=s.x; for _,v in ipairs(c.full_hand or {}) do if v~=c.other_card then n=n+(v.base.nominal or 0) end end; return {chips=n} end end)
add('descarte_infinito','pipine','Descarte infinito',{'+3 descartes por ronda. Cada figura recupera uno.','Cada 5 figuras: +1 descarte inicial permanente.'},{n=0},function(s,c) local n=gain(s,c); if n>0 then H.adjust_round('discards',n) end end,function(s) return {discards=3+math.floor(s.n/5)} end)
add('inmortalidad_robada','taillefer','Inmortalidad robada',{'X#1# Multi; cada mano multiplica por X1,05.','Se destruye tras #2# jefes restantes.','Cada 6 figuras destruidas añade un jefe.'},{x=1,y=4,n=0},function(s,c,card) thresholds(s,c,6,function() s.y=s.y+1 end); if c.before then s.x=H.times(s.x,1.05,1) end; if c.joker_main then return {xmult=s.x} end; if boss(c) then s.y=s.y-1; if s.y<=0 then H.destroy({card}) end end end)
add('recuerdo_eterno','tarlton','Recuerdo eterno',{'Da las fichas de la mano anterior mas bonus permanente.','Cada figura suma 10% de las fichas de la ultima mano.'},{base=0,previous=0},function(s,c)
 local n=faces(c); if n>0 then s.base=s.base+.1*s.previous*n end
 if c.setting_blind then s.previous=0 end
 if c.joker_main then return {chips=s.previous+s.base} end
 if c.final_scoring_step and hand_chips then s.previous=hand_chips end
end)
add('pureza_absoluta','you_zhan','Pureza absoluta',{'Comodines sin edicion dan X#1# tras su puntuacion.','Cada figura sin edicion destruida suma X0.25.'},{x=2},function(s,c) if H.removed(c) then for _,v in ipairs(c.removed or {}) do if H.face(v) and not v.edition then s.x=s.x+.25 end end end; if c.other_joker and H.active(c.other_joker) and not c.other_joker.edition then return {xmult=s.x} end end)
add('deseo_prohibido','martellino','Deseo prohibido',{'Cada 5 figuras destruidas obtiene una carga.','Al vender, elige un comodin de la coleccion por carga.','Cargas: #1#'},{n=0,x=0},function(s,c) thresholds(s,c,5,function() s.x=s.x+1 end); if c.selling_self and s.x>0 then if H.queue_choice('Joker',s.x,false,'Deseo prohibido') then s.x=0 end end end)
add('pacto_espectral','talhak','Pacto espectral',{'Cada 5 figuras destruidas obtiene una carga.','Al vencer jefe, convierte las cargas en elecciones','de Espectrales no secretas Negativas.'},{n=0,x=0},function(s,c) thresholds(s,c,5,function() s.x=s.x+1 end); if boss(c) and s.x>0 and H.queue_choice('Spectral',s.x,true,'Pacto espectral') then s.x=0 end end)
return R
end
