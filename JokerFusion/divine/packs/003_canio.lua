-- Joker Fusion 0.10.0 / API 2. Canio, lote 1.
return function(H)
local R={}
local function add(id,b,name,desc,state,fn)
 R[#R+1]={id=id,a='j_caino',b=b:match('^j_') and b or 'j_aij_'..b,name=name,desc=desc,state=state,calculate=fn}
end
local function faces(c) return H.removed(c) and H.faces(c.removed) or 0 end
local function live(v) return v and not v.removed and not v.getting_sliced end
local function choose(list,key) if #list>0 then return list[math.min(#list,1+math.floor(H.random(key)*#list))] end end
local function basic(v) return live(v) and v.config and v.config.center and v.config.center.key=='c_base' end
local function sample_cards(n,filter,key,fn)
 local list={}; for _,v in ipairs(G.playing_cards or {}) do if filter(v) then list[#list+1]=v end end
 for i=1,math.min(n,#list) do local j=math.min(#list,1+math.floor(H.random(key)*#list)); fn(table.remove(list,j)) end
end
local function pool_keys(set,filter)
 local keys={}; for _,v in ipairs(G.P_CENTER_POOLS[set] or {}) do if v.key and not v.hidden and (not filter or filter(v)) then keys[#keys+1]=v.key end end; table.sort(keys); return keys
end
add('supernova','dongfang','Supernova',{'Cada figura destruida almacena 2 niveles','para el siguiente Planeta.','Niveles almacenados: #1#'},{x=0},function(s,c)
 s.x=s.x+2*faces(c)
 if c.using_consumeable and H.is_planet(c.consumeable) and s.x>0 and H.level_planet(c.consumeable,s.x) then s.x=0 end
end)
add('sangre_oro','colquhoun','Sangre de oro',{'Todas las cartas puntuadas dan $#1#.','Cada figura destruida aumenta $1.'},{x=1},function(s,c)
 s.x=s.x+faces(c); if H.played(c) then return {dollars=s.x} end
end)
add('jardin_muertos','laurel','Jardin de los muertos',{'Cada figura destruida mejora 3 cartas basicas.','X0.3 Multi por carta mejorada, mas X1.'},{},function(s,c)
 local n=faces(c); if n>0 then local keys=pool_keys('Enhanced'); sample_cards(3*n,basic,'jardin',function(v) local k=choose(keys,'jardin_tipo'); if k then v:set_ability(G.P_CENTERS[k]); H.feedback('Carta mejorada!') end end) end
 if c.joker_main then local n=0; for _,v in ipairs(G.playing_cards or {}) do if live(v) and not basic(v) then n=n+1 end end; return {xmult=1+0.3*n} end
end)
add('tesorero_almas','pengelding','Tesorero de almas',{'Cada figura destruida suma $5 al valor de venta.','Cartas retenidas: X1 + X0.5 por cada $10','de valor de venta total.'},{x=0},function(s,c,card)
 local n=faces(c); if n>0 then s.x=s.x+5*n; card.ability.extra_value=(card.ability.extra_value or 0)+5*n; card:set_cost() end
 if c.individual and c.cardarea==G.hand and c.other_card and not c.other_card.debuff and not c.end_of_round then local total=0; for _,v in ipairs(G.jokers.cards) do total=total+(v.sell_cost or 0) end; return {xmult=1+0.5*math.floor(total/10)} end
end)
add('pactos_sangre','killigrew','Pactos de sangre',{'X1 Multi mas X#1# por cada vale poseido.','Cada figura destruida suma X0.25 al aporte.'},{x=1},function(s,c)
 s.x=s.x+0.25*faces(c); if c.joker_main then local n=0; for _,v in pairs(G.GAME.used_vouchers or {}) do if v then n=n+1 end end; return {xmult=1+s.x*n} end
end)
add('purificacion_cromatica','lavatch','Purificacion cromatica',{'Cada figura destruida suma X0.15 al Multi','individual de las cartas de su palo.'},{suits={}},function(s,c)
 if H.removed(c) then for _,v in ipairs(c.removed or {}) do if H.face(v) and v.base and v.base.suit then local k=v.base.suit; s.suits[k]=(s.suits[k] or 1)+0.15 end end end
 if H.played(c) then return {xmult=s.suits[c.other_card.base.suit] or 1} end
end)
add('sucesion_mortal','thomazina','Sucesion mortal',{'Cartas numeradas dan +#1# fichas.','Cada figura destruida suma 5 fichas.','Cada carta numerada puntuada suma 2.'},{x=10},function(s,c)
 s.x=s.x+5*faces(c); if H.played(c) then local r=H.rank(c.other_card); if r and r>=2 and r<=10 then local x=s.x; s.x=x+2; return {chips=x} end end
end)
add('repeticion_final','angoulevent','Repeticion final',{'Reactiva todas las cartas puntuadas #1# veces.','Cada 5 figuras destruidas suma 1 reactivacion.'},{x=2,y=0},function(s,c)
 s.y=s.y+faces(c); while s.y>=5 do s.y=s.y-5; s.x=s.x+1 end
 if c.repetition and c.cardarea==G.play and c.other_card and not c.other_card.debuff then return {repetitions=s.x} end
end)
add('mausoleo_viviente','fortunato','Mausoleo viviente',{'Cada figura destruida convierte 2 cartas basicas en Piedra.','Cada Piedra puntuada suma X0.1 Multi.','Actual: X#1#'},{x=1},function(s,c)
 local n=faces(c); if n>0 and G.P_CENTERS.m_stone then sample_cards(2*n,basic,'mausoleo',function(v) v:set_ability(G.P_CENTERS.m_stone); H.feedback('Piedra creada!') end) end
 if H.played(c) and c.other_card.config.center.key=='m_stone' then s.x=s.x+0.1 end
 if c.joker_main then return {xmult=s.x} end
end)
add('reina_almas','nedda','Reina de las almas',{'Reinas retenidas dan X#1# Multi.','Cada figura destruida suma X0.25.'},{x=2},function(s,c)
 s.x=s.x+0.25*faces(c); if c.individual and c.cardarea==G.hand and not c.end_of_round and c.other_card and not c.other_card.debuff and H.rank(c.other_card)==12 then return {xmult=s.x} end
end)
add('conquistador_almas','pompey','Conquistador de almas',{'X#1# Multi por cada comodin a su derecha,','incluido el mismo, multiplicativamente.','Cada figura destruida suma X0.1 al factor.'},{x=1.5},function(s,c,card)
 s.x=s.x+0.1*faces(c); if c.joker_main then local n=0; for i,v in ipairs(G.jokers.cards) do if v==card then n=#G.jokers.cards-i+1; break end end; return {xmult=H.times(1,s.x,n)} end
end)
add('ultimo_reino','silvio','El ultimo reino',{'Reyes se reactivan por cada Reina retenida.','Cada Reina destruida suma una reactivacion.','Bonus permanente: #1#'},{x=0},function(s,c)
 if H.removed(c) then for _,v in ipairs(c.removed or {}) do if H.rank(v)==12 then s.x=s.x+1 end end end
 if c.repetition and c.cardarea==G.play and H.rank(c.other_card)==13 then local n=s.x; for _,v in ipairs(G.hand.cards or {}) do if H.rank(v)==12 then n=n+1 end end; if n>0 then return {repetitions=n} end end
end)
return R
end
