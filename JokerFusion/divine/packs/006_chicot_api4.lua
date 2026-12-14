return function(H)
local R={}
local function add(id,b,name,desc,state,fn,extra)
 local d={id=id,a='j_chicot',b=b:match('^j_') and b or 'j_aij_'..b,name=name,desc=desc,state=state,calculate=fn}; for k,v in pairs(extra or {}) do d[k]=v end; R[#R+1]=d
end
local function win(c) return H.boss_win(c) end
local function select(c) return c.setting_blind and H.boss() end
local function in_boss() return H.boss() and G.STATES and G.STATE==G.STATES.SELECTING_HAND end
-- 1: optional, chosen from the existing Premios UI before first hand.
add('pacto_enemigo','j_perkeo','Pacto con el enemigo',{'Antes de la primera mano de un jefe, puedes sacrificar','un consumible en Premios para desactivarlo. Al vencerlo','crea #1# copias Negativas; cada victoria suma 1.'},{x=3,key=false},function(s,c,card)
 if c.setting_blind then s.key=false end
 if win(c) and s.key then local k=s.key; s.key=false; local center=G.P_CENTERS[k]; if center then for i=1,s.x do H.spawn(center.set,k,true) end end; s.x=s.x+1 end
end,{actions=function(s,card)
 local a={}; if s.key then return a end
 for i,v in ipairs(G.consumeables and G.consumeables.cards or {}) do if H.can_sacrifice_consumable(v) then local key=H.consumable_key(v); local target=v; local center=H.center(v)
  a[#a+1]={id='sacrifice',target=target,label='Sacrificar '..tostring(center.name or key)..' ('..i..')',run=function() if not H.sacrifice_consumable(target) then return false,'Sacrificio no confirmado' end; s.key=key; H.disable_boss(card,{}); return true,'Pacto realizado' end}
 end end; return a
end})
-- 6: optional payment; debt increase is reversible when joker leaves play.
add('soborno_divino','bogdonoff','Soborno divino',{'Permite deuda de $100 + $50 por jefe sobornado.','Antes de primera mano, paga $25 en Premios para','desactivar al jefe. Al vencerlo cancela hasta $50 de deuda.'},{x=0,paid=false},function(s,c)
 if c.setting_blind then s.paid=false end
 if win(c) and s.paid then s.paid=false; s.x=s.x+1; local n=math.min(50,math.max(0,-(G.GAME.dollars or 0))); if n>0 and ease_dollars then ease_dollars(n) end end
end,{passive=function(s) return {debt=100+50*s.x} end,actions=function(s,card)
 if s.paid or type(ease_dollars)~='function' or (G.GAME.dollars or 0)-25<(G.GAME.bankrupt_at or 0) then return {} end
 return {{id='bribe',label='Sobornar jefe ($25)',run=function() ease_dollars(-25); s.paid=true; H.disable_boss(card,{}); return true,'Jefe sobornado' end}}
end})
-- 12: Blueprint-compatible score effects only are doubled, not state-mutating events.
add('usurpador_divino','dacosta','Usurpador divino',{'Copia comodines adyacentes. Contra jefe protege','a ambos de debilitamiento y copia dos veces sus','efectos de puntuacion compatibles.'},{},function(s,c,card)
 if c.debuff_card or c.debuff_hand then return end
 local scoring=c.joker_main or c.individual or c.repetition or c.other_joker or c.final_scoring_step
 return H.copy_neighbors(card,c,H.boss() and scoring and 2 or 1)
end,{protect=function(s,card,v) for _,j in ipairs(H.adjacent(card)) do if j==v then return true end end end})
-- 13: do not rely on deck position alone; cards drawn then returned are excluded.
add('los_intocables','dicky','Los intocables',{'Al vencer jefe, cartas no robadas ganan X0.5','Multi individual permanente e inmunidad al jefe.'},{},function(s,c)
 if win(c) and H.round_epoch()>0 then for _,v in ipairs(H.cards(G.playing_cards)) do if not H.was_drawn(v) then H.buff(v,'perma_x_mult',.5); H.protect_permanently(v) end end end
end)
-- 24: one first manual discard, even if it contains several cards.
add('elegido_dioses','thalia','Elegido de los dioses',{'Primer descarte manual de un jefe: si contiene una','sola carta, gana 3 reactivaciones e inmunidad permanente.'},{used=false},function(s,c)
 if c.setting_blind then s.used=false end
 if H.boss() and c.pre_discard and not c.hook and H.clean_event(c) and not s.used then s.used=true; if #(c.full_hand or {})==1 then local v=c.full_hand[1]; H.buff(v,'jfus_perma_reps',3); H.protect_permanently(v) end end
end)
-- 36
add('bendicion_vacio','zerco','Bendicion del vacio',{'Al seleccionar jefe aplica Negativa a 3 cartas sin','edicion del mazo. Las cartas de juego Negativas','son inmunes a debilitamiento y se reactivan una vez.'},{p1_count=3,p1_reps=1},function(s,c)
 if select(c) and H.clean_event(c) then for _,v in ipairs(H.pick(H.cards(G.playing_cards,function(v) return not v.edition and v.set_edition end),s.p1_count or 3,'bendicion_vacio')) do v:set_edition({negative=true},true,true) end end
 if H.boss() and c.repetition and c.cardarea==G.play and H.is_negative(c.other_card) and not c.other_card.debuff then return {repetitions=s.p1_reps or 1} end
end,{protect=function(s,card,v) return H.is_playing(v) and H.is_negative(v) end})
-- 44: minimum number of empty slots during the entire boss, not merely at the end.
add('conquistador_solitario','guillaume','Conquistador solitario',{'Al vencer un jefe, guarda 1 carga por espacio','vacío mantenido toda la ronda (máx. 3). Cada 6 cargas concede 1 espacio de comodín.'},{x=0,tracking=false,min=0,stock=0},function(s,c)
 if c.setting_blind then s.tracking=not not H.boss(); s.min=s.tracking and H.empty_slots() or 0 end
 if win(c) and s.tracking then s.stock=(s.stock or 0)+math.min(3,s.min,H.empty_slots());s.x=s.x+math.floor(s.stock/6);s.stock=s.stock%6; s.tracking=false end
end,{passive=function(s) return {joker_slots=s.x} end,observe=function(s) if s.tracking then s.min=math.min(s.min,H.empty_slots()) end end})
-- 51
add('ejercito_indestructible','silvio','Ejercito indestructible',{'Reyes inmunes a debilitamiento del jefe y se reactivan','una vez por Reina retenida. Al vencer jefe, Reinas','mantenidas en mano ganan 1 reactivacion permanente.'},{},function(s,c)
 if c.repetition and c.cardarea==G.play and H.rank(c.other_card)==13 then local n=#H.cards(G.hand,function(v) return H.rank(v)==12 end); if n>0 then return {repetitions=n} end end
 if win(c) then for _,v in ipairs(H.cards(G.hand,function(v) return H.rank(v)==12 and H.stayed_held(v) end)) do H.buff(v,'jfus_perma_reps',1) end end
end,{protect=function(s,card,v) return H.is_playing(v) and H.rank(v)==13 end})
-- 56
add('voluntad_inquebrantable','you_zhan','Voluntad inquebrantable',{'Comodines sin edicion son inmunes al debilitamiento','de jefes y dan X#1# Multi individual. Vencer jefe','solo con comodines sin edicion suma X0.25 al factor.'},{x=2},function(s,c)
 if win(c) then local all=true; for _,v in ipairs(H.cards(G.jokers)) do if v.edition then all=false; break end end; if all then s.x=s.x+.25 end end
 if c.other_joker and H.active(c.other_joker) and not c.other_joker.edition then return {xmult=s.x} end
end,{self_protect=true,protect=function(s,card,v) return v.area==G.jokers and not v.edition end})
return R
end
