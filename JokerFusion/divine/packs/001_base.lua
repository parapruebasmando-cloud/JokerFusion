-- Each recipe is hand authored. Never reuse an id for another effect.
return function(H)
local C,T,Y,X,P='j_caino','j_triboulet','j_yorick','j_chicot','j_perkeo'
local function r(id,a,b,name,desc,state,fn)
 return {id=id,a=a,b=b,name=name,desc=desc,state=state,calculate=fn}
end
return {
r('sacrificio_real',C,T,'Sacrificio Real',{'Cada figura destruida aumenta en {X:mult,C:white}X0.25{}','el Multi de reyes y reinas al puntuar.','Actual: {X:mult,C:white}X#1#{}'}, {x=2},function(s,c)
 if H.removed(c) then s.x=s.x+0.25*H.faces(c.removed) end
 if H.played(c) and H.royal(c.other_card) then return {xmult=s.x} end
end),
r('reinado_mortal',T,C,'Reinado mortal',{'Cada rey o reina puntuado da {X:mult,C:white}X2{}','Al destruir una figura, gana {X:mult,C:white}X0.5{}','para el Multi general. Actual: X#1#'}, {x=1},function(s,c)
 if H.removed(c) then s.x=s.x+0.5*H.faces(c.removed) end
 if H.played(c) and H.royal(c.other_card) then return {xmult=2} end
 if c.joker_main then return {xmult=s.x} end
end),
r('rey_olvidado',T,Y,'El rey olvidado',{'Descartar un rey aumenta en X0.1 el','Multi de las reinas y viceversa.','Reyes: X#1# | Reinas: X#2#'}, {x=2,y=2},function(s,c)
 if H.discard(c) then local n=H.rank(c.other_card); if n==13 then s.y=s.y+0.1 elseif n==12 then s.x=s.x+0.1 end end
 if H.played(c) then local n=H.rank(c.other_card); if n==13 then return {xmult=s.x} elseif n==12 then return {xmult=s.y} end end
end),
r('extincion',C,C,'Canio - Extincion',{'Cada figura destruida multiplica por X1.25','el Multi actual de este comodin.','Actual: {X:mult,C:white}X#1#{}'}, {x=1},function(s,c)
 if H.removed(c) then s.x=H.times(s.x,1.25,H.faces(c.removed)) end
 if c.joker_main then return {xmult=s.x} end
end),
r('dinastia',T,T,'Triboulet - Dinastia',{'Reyes y reinas al puntuar dan X2, X3, X4...','Incluye reactivaciones. Se reinicia por mano.'}, {x=0,p1_base=2,p1_gain=1},function(s,c)
 if c.before and not c.blueprint then s.x=0 end
 if H.played(c) and H.royal(c.other_card) then s.x=s.x+1; return {xmult=(s.p1_base or 2)+(s.x-1)*(s.p1_gain or 1)} end
end),
r('olvido_infinito',Y,Y,'Yorick - Olvido infinito',{'Cada #2# cartas descartadas gana X1 Multi','y reduce el requisito en 1 (minimo 3).','X#1# Multi | Progreso: #3#'}, {x=1,y=23,z=0},function(s,c)
 if H.discard(c) then s.z=s.z+1; while s.z>=s.y do s.z=s.z-s.y; s.x=s.x+1; s.y=math.max(3,s.y-1) end end
 if c.joker_main then return {xmult=s.x} end
end),
r('dominacion',X,X,'Chicot - Dominacion',{'Desactiva las ciegas jefe seleccionadas.','Cada jefe diferente derrotado gana X1 Multi.','Actual: {X:mult,C:white}X#1#{}'}, {x=1,seen={}},function(s,c,card)
 if c.setting_blind and not c.blueprint then H.disable_boss(card,c) end
 if H.round_end(c) then local k=H.boss_key(); if k and not s.seen[k] then s.seen[k]=true; s.x=s.x+1 end end
 if c.joker_main then return {xmult=s.x} end
end),
r('alquimista_almas',C,P,'Alquimista de almas',{'Cada 3 figuras destruidas crea una copia','negativa de un consumible que poseas,','o un Tarot negativo si no tienes ninguno.','Progreso: #1#/3'}, {x=0},function(s,c,card)
 if H.removed(c) then s.x=s.x+H.faces(c.removed); while s.x>=3 do s.x=s.x-3; H.copy_consumable(card) end end
end),
r('reciclador_eterno',Y,P,'Reciclador eterno',{'Recuerda el ultimo consumible utilizado.','Cada 12 descartes crea una copia negativa.','Progreso: #1#/12'}, {x=0,last=false},function(s,c,card)
 if c.using_consumeable and not c.blueprint then s.last=H.consumable_key(c.consumeable) or false end
 if H.discard(c) and s.last then s.x=s.x+1; if s.x>=12 then s.x=s.x-12; H.spawn_consumable(card,s.last) end end
end),
r('espejo_infinito',P,P,'Perkeo - Espejo infinito',{'Al salir de la tienda, crea una copia','negativa de cada consumible diferente','que poseas (una por tipo).'}, {},function(s,c,card)
 if c.ending_shop and not c.blueprint then H.copy_each(card) end
end),
}
end
