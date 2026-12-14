return function(H)
local R={}
local function clean(c)return H.clean_event(c) end
local function rank(v) local n=H.rank(v);return n and n>=2 and n<=14 and not H.stone(v) and tostring(n) or nil end
local function score(c)return H.played(c) and clean(c) end
local function use(c)return c.using_consumeable and clean(c) end
local function win(c)return H.boss_win(c) end
local function round_end(c)return H.round_end(c) and clean(c) end
local function skip(c)return c.skip_blind and clean(c) end
local function start(c)return c.setting_blind and clean(c) end
local function before(c)return c.before and clean(c) end
local function after(c)return c.after and clean(c) end
local function disc(c)return H.discard(c) and clean(c) end
local function buff(r,ch,m,reps) if r then H.buff_deck(function(v)return rank(v)==r end,ch,m,reps) end end
local function all(ch,m,reps) H.buff_deck(nil,ch,m,reps) end
local function addcount(t,k,n) if not k then return 0 end;t[k]=(t[k] or 0)+(n or 1);return t[k] end
local function ticks(s,k,n,step,fn)local old=s[k] or 0;s[k]=old+n;for i=math.floor(old/step)+1,math.floor(s[k]/step) do fn(i) end end
local function distinct(list,fn)local t={};for _,v in ipairs(list or {}) do local k=fn(v);if k and not v.debuff then t[k]=true end end;return t end
local function count(t,filter)local n=0;for k,v in pairs(t or {}) do if not filter or filter(v,k) then n=n+1 end end;return n end
local function present()local t={};for _,v in ipairs(H.cards(G.playing_cards))do local r=rank(v);if r then t[r]=true end end;return t end
local function extreme(t,high,stream)local ks,best={},nil;for k in pairs(present()) do local n=t[k] or 0;if best==nil or (high and n>best) or (not high and n<best) then best=n;ks={k} elseif n==best then ks[#ks+1]=k end end;table.sort(ks);return H.pick(ks,1,stream)[1] end
local function random_rank(stream)return extreme({},false,stream) end
local function number(v)local r=tonumber(rank(v));return r and r<=10 and r end
local function handstats(c)local h=G.GAME.hands and G.GAME.hands[c.scoring_name];return h and h.chips or 0,h and h.mult or 0 end
local function vouchers()local n=0;for _,v in pairs(G.GAME.used_vouchers or {}) do if v then n=n+1 end end;return n end
local function pos(card)local l=G.jokers.cards or {};for i,v in ipairs(l) do if v==card then return i,#l end end;return 1,1 end
local function eligible(v)return not v.jfus_divine and not v.no_pool_flag and not v.no_doe and not v.demo end
local function external(c)local t=c.tag_added;return clean(c) and type(t)=='table' and t.key and G.P_TAGS and G.P_TAGS[t.key] and not G.P_TAGS[t.key].mod and t.key~='tag_double' and t.key~='tag_orbital' and not t.jfus_tag_copy and not t.jfus_antonio_tag end
local function suit(v)return v and not H.stone(v) and v.base and v.base.suit end
local function random_jokers(n,k) H.random_spawn('Joker',n,true,k,eligible) end
local function choice(n,source)local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q;q[#q+1]={set='Joker',n=n,negative=true,source=source,non_divine=true};H.feedback('Premio disponible') end
local function base(v)return v and v.base and v.base.nominal or 0 end
local function scored_ranks(c)return distinct(c.scoring_hand,rank) end
local function rank_score(c)return score(c) and rank(c.other_card) or nil end
local function held(c)return H.held(c) and clean(c) end
local function add(id,b,name,desc,state,fn,passive)R[#R+1]={id='antonio_'..id,a='j_aij_antonio',b='j_aij_'..b,name=name,desc=desc,state=state,calculate=fn,passive=passive} end
-- 1
add("dongfang","dongfang","Evolución astral",{"Cada Planeta utilizado aumenta permanentemente en +1 el","Multi que reciben todas las cartas del mismo rango","cuando una de ellas puntúa. Comienza otorgando +1 Multi","por puntuación, incluyendo reactivaciones."},{x=1},function(s,c,card)
if use(c) and H.is_planet(c.consumeable) then s.x=s.x+1 end;local r=rank_score(c);if r then buff(r,0,s.x,0) end
end)
-- 2
add("biancolleli","biancolleli","Simetría perfecta",{"Cada carta que puntúe otorga +5 fichas y +1 Multi","permanentes a todas las cartas de su rango. Durante la","evaluación del Divino, añade +50 fichas y +10 Multi por","cada rango diferente que haya puntuado en la mano."},{},function(s,c,card)
local r=rank_score(c);if r then buff(r,5,1,0) end;if c.joker_main then local n=count(scored_ranks(c));return {chips=50*n,mult=10*n} end
end)
-- 3
add("bizco","bizco","Legado compartido",{"Cada carta retenida en mano recibe +2 Multi permanente","por cada carta de su mismo rango que puntúe. Las cartas","retenidas que compartan rango con alguna carta puntuada","otorgan adicionalmente X2 Multi individual."},{seen={}},function(s,c,card)
if before(c) then s.seen={} end;local r=rank_score(c);if r then s.seen[r]=true;for _,v in ipairs(H.cards(G.hand,function(v)return rank(v)==r end))do H.buff_card(v,0,2,0)end end;if held(c) and s.seen[rank(c.other_card)] then return {xmult=2} end
end)
-- 4
add("bogdonoff","bogdonoff","Herencia hipotecada",{"Permite endeudarse hasta −$100. Cada carta que puntúe","otorga +1 Multi permanente a todas las cartas de su","rango, más +1 adicional por cada $50 completos de deuda","existente al comenzar la mano."},{x=1},function(s,c,card)
if before(c) then s.x=1+math.floor(math.max(0,-(G.GAME.dollars or 0))/50) end;local r=rank_score(c);if r then buff(r,0,s.x,0) end
end,function()return {debt=100} end)
-- 5
add("borra","borra","Evolución caótica",{"Jugar una mano, utilizar un descarte, comprar un comodín","o utilizar un consumible otorga +1 Multi permanente a","una carta aleatoria del mazo. Cuando una carta puntúa,","todas las cartas de su rango reciben +2 Multi","permanente."},{},function(s,c,card)
if H.action(c,false,true) then local v=H.pick(H.cards(G.playing_cards),1,'evolucion_caotica')[1];if v then H.buff_card(v,0,1,0) end end;local r=rank_score(c);if r then buff(r,0,2,0) end
end)
-- 6
add("bozo","bozo","Linaje de bufones",{"Al derrotar un jefe, crea un comodín Negativo aleatorio","por cada rango distinto que haya puntuado al menos 20","veces desde el jefe anterior, hasta 10 comodines por","victoria. Cada puntuación otorga también +1 Multi","permanente a todas las cartas de su rango. Los","contadores de puntuaciones se reinician después de cada","jefe."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r then addcount(s.ranks,r);buff(r,0,1,0) end;if win(c) then random_jokers(math.min(10,count(s.ranks,function(n)return n>=20 end)),'linaje_bufones');s.ranks={} end
end)
-- 7
add("cairoli","cairoli","Evolución sin esfuerzo",{"Cada ciega omitida otorga +5 Multi permanente a todas","las cartas del mazo y aumenta permanentemente en +1 la","bonificación que reciben las cartas de un mismo rango al","puntuar una de ellas. Comienza otorgando +1 Multi por","puntuación."},{x=1},function(s,c,card)
if skip(c) then all(0,5,0);s.x=s.x+1 end;local r=rank_score(c);if r then buff(r,0,s.x,0) end
end)
-- 8
add("colquhoun","colquhoun","Prosperidad hereditaria",{"Las cartas que puntúan otorgan $1 y conceden +1 Multi","permanente a todas las cartas de su rango. Cada 25","puntuaciones de un rango aumenta en $1 la recompensa","económica individual de las cartas de ese rango. Cada","rango mantiene su propio contador."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r then local n=addcount(s.ranks,r);buff(r,0,1,0);return {dollars=1+math.floor((n-1)/25)} end
end)
-- 9
add("coryat","coryat","Mercado de los linajes",{"Cada rango que acumule 25 puntuaciones desbloquea una","ranura adicional de tienda y una de paquetes. Cada 3","rangos que alcancen ese umbral desbloquea una ranura de","vale. Cada rango recompensa una sola vez."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r then addcount(s.ranks,r) end
end,function(s)local n=count(s.ranks,function(v)return v>=25 end);return {shop_slots=n,boosters=n,vouchers=math.floor(n/3)} end)
-- 10
add("dacosta","dacosta","Herencia bilateral",{"Cada carta que puntúe otorga +2 Multi permanente a todas","las cartas de su rango si existe un comodín a la","izquierda del Divino y +10 fichas permanentes si existe","uno a su derecha. Cada 50 puntuaciones aumenta ambas","bonificaciones en +1 Multi y +5 fichas, respectivamente."},{n=0,x=2,y=10},function(s,c,card)
local r=rank_score(c);if score(c) then if r then local i,n=pos(card);buff(r,i<n and s.y or 0,i>1 and s.x or 0,0) end;ticks(s,'n',1,50,function()s.x=s.x+1;s.y=s.y+5 end) end
end)
-- 11
add("dicky","dicky","Generación olvidada",{"Cada carta que puntúe almacena una carga para su rango.","Al finalizar la ronda, las cartas que nunca fueron","robadas reciben +5 Multi y +20 fichas permanentes por","cada carga acumulada de su rango. Después se reinician","las cargas de todos los rangos."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r then addcount(s.ranks,r) end;if round_end(c) then for _,v in ipairs(H.cards(G.playing_cards)) do if not H.was_drawn(v) then local n=s.ranks[rank(v)] or 0;H.buff_card(v,20*n,5*n,0) end end;s.ranks={} end
end)
-- 12
add("gonella","gonella","Renovación genética",{"Al vender un comodín sin edición, todas las cartas del","rango que menos veces haya puntuado desde que obtuviste","el Divino reciben +10 Multi y +50 fichas permanentes. Si","existen varios rangos empatados, elige uno","aleatoriamente. Cada venta válida aumenta las futuras","bonificaciones en +2 Multi y +10 fichas."},{ranks={},x=50,y=10},function(s,c,card)
local r=rank_score(c);if r then addcount(s.ranks,r) end;if H.sold_joker(c) and not c.card.edition then local k=extreme(s.ranks,false,'renovacion');if k then buff(k,s.x,s.y,0);s.x=s.x+10;s.y=s.y+2 end end
end)
-- 13
add("hardy","hardy","Evolución metálica",{"Cuando puntúa una carta mejorada, todas las cartas de su","mismo rango reciben +5 fichas y +2 Multi permanentes.","Cada 20 puntuaciones de cartas mejoradas de un rango","añade una reactivación permanente a todas las cartas","existentes de ese rango."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r and H.enhanced(c.other_card) then buff(r,5,2,0);if addcount(s.ranks,r)%20==0 then buff(r,0,0,1) end end
end)
-- 14
add("laurel","laurel","Selección perfecta",{"Cuando puntúa una carta mejorada, todas las cartas","básicas de su rango reciben una mejora aleatoria","permanente. Cada carta mejorada que puntúe otorga además","+1 Multi permanente a todas las cartas de su rango. El","Divino otorga X1 Multi más X0,3 por cada carta mejorada","del mazo."},{},function(s,c,card)
local r=rank_score(c);if r and H.enhanced(c.other_card) then local pool=H.pool('Enhanced');local targets=H.cards(G.playing_cards,function(v)return rank(v)==r end);for _,v in ipairs(targets)do if not H.enhanced(v) then local k=H.pick(pool,1,'seleccion_perfecta')[1];if k and v.set_ability then v:set_ability(G.P_CENTERS[k]) end end;H.buff_card(v,0,1,0)end end;if c.joker_main then return {xmult=1+.3*#H.cards(G.playing_cards,H.enhanced)} end
end)
-- 15
add("marceau","marceau","Resonancia genética",{"Cada carta descartada otorga +2 Multi permanente a todas","las cartas de su rango. Por cada carta descartada del","mismo rango durante la ronda, las cartas que puntúen","reciben una reactivación adicional, hasta 20 por carta.","Los contadores de descartes se reinician al finalizar la","ronda."},{ranks={}},function(s,c,card)
if start(c) or round_end(c) then s.ranks={} end;if disc(c) then local r=rank(c.other_card);if r then buff(r,0,2,0);addcount(s.ranks,r) end end;if c.repetition and c.cardarea==G.play and not c.retrigger_joker and c.other_card and not c.other_card.debuff then local n=math.min(20,s.ranks[rank(c.other_card)] or 0);if n>0 then return {repetitions=n} end end
end)
-- 16
add("melpomene","melpomene","Actores de la eternidad",{"Cada figura que puntúe otorga permanentemente a todas","las cartas de su rango un 50 % de las fichas y del Multi","base de la mano de póker jugada. Cada 25 puntuaciones de","figuras aumenta esa proporción en 10 puntos","porcentuales."},{x=.5,n=0},function(s,c,card)
local r=rank_score(c);if r and H.face(c.other_card) then local ch,m=handstats(c);buff(r,ch*s.x,m*s.x,0);ticks(s,'n',1,25,function()s.x=s.x+.1 end) end
end)
-- 17
add("pablillos","pablillos","Herencia dorada",{"Cada ciega omitida genera 2 etiquetas estándar","aleatorias. Todas las cartas del rango que más veces","haya puntuado desde la última ciega omitida reciben +25","fichas y +5 Multi permanentes. Cada salto aumenta estas","bonificaciones en +10 fichas y +2 Multi. El registro de","puntuaciones se reinicia después de cada salto."},{ranks={},x=25,y=5},function(s,c,card)
local r=rank_score(c);if r then addcount(s.ranks,r) end;if skip(c) then H.random_tags(2,'herencia_dorada');buff(extreme(s.ranks,true,'herencia_dorada_rango'),s.x,s.y,0);s.x=s.x+10;s.y=s.y+2;s.ranks={} end
end)
-- 18
add("pengelding","pengelding","Nobleza enriquecida",{"Cada carta que puntúe otorga +1 Multi permanente a todas","las cartas de su rango y aumenta en $0,50 el valor de","venta del Divino. Las cartas retenidas en mano otorgan","individualmente X1 Multi más X0,5 por cada $10 completos","de valor de venta total de tus comodines."},{},function(s,c,card)
local r=rank_score(c);if r then buff(r,0,1,0);card.ability.extra_value=(card.ability.extra_value or 0)+.5;if card.set_cost then card:set_cost() end end;if held(c) then local n=0;for _,v in ipairs(H.cards(G.jokers))do n=n+(v.sell_cost or 0) end;return {xmult=1+.5*math.floor(n/10)} end
end)
-- 19
add("saluto","saluto","Colección genética",{"Cada vez que un rango alcanza un nuevo múltiplo de 50","puntuaciones, permite elegir y crear un comodín entre 3","opciones Raras aleatorias. Cada 5 recompensas obtenidas","aumenta permanentemente en 1 la cantidad de opciones","disponibles, hasta 10. Los rangos progresan","independientemente."},{ranks={},n=0},function(s,c,card)
local r=rank_score(c);if r and addcount(s.ranks,r)%50==0 then s.n=s.n+1;H.offer('Joker',H.rarities(3,math.min(10,3+math.floor(s.n/5))),1,false,'Colección genética') end
end)
-- 20
add("servilius","servilius","Decreto hereditario",{"Al derrotar un jefe, genera una etiqueta estándar","aleatoria por cada rango diferente que haya puntuado","durante esa ciega. Cada etiqueta obtenida de una fuente","externa otorga +5 Multi permanente a todas las cartas de","un rango aleatorio presente en el mazo."},{ranks={}},function(s,c,card)
if start(c) then s.ranks={} end;local r=rank_score(c);if r and H.boss() then s.ranks[r]=true end;if win(c) then H.random_tags(count(s.ranks),'decreto_hereditario','jfus_antonio_tag');s.ranks={} end;if external(c) then buff(random_rank('decreto_rango'),0,5,0) end
end)
-- 21
add("sommers","sommers","Academia genética",{"Cada carta que puntúe otorga +1 Multi permanente a todas","las cartas de su rango. Cada 10 puntuaciones acumuladas","de un mismo rango sube 2 niveles la mano de póker que","estés jugando al alcanzar el umbral. Cada rango conserva","su propio contador."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r then buff(r,0,1,0);if addcount(s.ranks,r)%10==0 then H.level(c.scoring_name,2,card) end end
end)
-- 22
add("thalia","thalia","Progenitor eterno",{"Si el primer descarte de la ronda contiene exactamente","una carta, todas las cartas de su mismo rango reciben","una reactivación permanente adicional. Cada 5","activaciones válidas aumenta en 1 las reactivaciones","otorgadas por futuros primeros descartes."},{n=0,first=true},function(s,c,card)
if start(c) then s.first=true end;if c.pre_discard and clean(c) and not c.hook and s.first then s.first=false;local list=c.full_hand or G.hand.highlighted or {};if #list==1 then local r=rank(list[1]);if r then buff(r,0,0,1+math.floor(s.n/5));s.n=s.n+1 end end end
end)
-- 23
add("wamba","wamba","Linaje dominante",{"Cada 100 puntuaciones de un mismo rango permite elegir y","crear un comodín Negativo entre 5 opciones aleatorias: 2","Comunes, 2 Poco Comunes y 1 Raro. Cada rango mantiene su","propio contador. Las cartas que puntúan otorgan también","+2 Multi permanente a todas las cartas de su rango."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r then buff(r,0,2,0);if addcount(s.ranks,r)%100==0 then H.offer('Joker',{1,1,2,2,3},1,true,'Linaje dominante') end end
end)
-- 24
add("xinmo","xinmo","Expansión de la especie",{"Cada rango que alcance 100 puntuaciones desbloquea +1","espacio de comodín mientras poseas este Divino. Cada","rango que alcance 25 puntuaciones otorga +1 al tamaño de","mano. Cada puntuación concede además +1 Multi permanente","a todas las cartas de ese rango."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r then addcount(s.ranks,r);buff(r,0,1,0) end
end,function(s)return {joker_slots=count(s.ranks,function(v)return v>=100 end),hand_size=count(s.ranks,function(v)return v>=25 end)} end)
-- 25
add("bebe","bebe","Evolución acelerada",{"Otorga +4 manos por ronda. Cada carta que puntúe concede","+1 Multi permanente a todas las cartas de su rango. Cada","mano jugada durante la ronda aumenta temporalmente en +1","esa bonificación para las siguientes manos. El aumento","temporal se reinicia al comenzar otra ronda."},{n=0},function(s,c,card)
if start(c) then s.n=0 end;local r=rank_score(c);if r then buff(r,0,1+s.n,0) end;if after(c) then s.n=s.n+1 end
end,function()return {hands=4} end)
-- 26
add("dongtong","dongtong","Mutación descontrolada",{"Cada carta que puntúe concede +10 fichas y +2 Multi","permanentes a todas las cartas de su rango. Cada 100","puntuaciones totales aumenta permanentemente en un 50 %","ambas bonificaciones de forma multiplicativa. Los jefes","requieren el doble de puntos mientras poseas este","Divino."},{n=0,x=10,y=2},function(s,c,card)
if start(c) and H.boss() then H.scale_boss(2) end;local r=rank_score(c);if score(c) then buff(r,s.x,s.y,0);ticks(s,'n',1,100,function()s.x=s.x*1.5;s.y=s.y*1.5 end) end
end)
-- 27
add("killigrew","killigrew","Patente genética",{"Cada carta que puntúe otorga +1 Multi permanente a todas","las cartas de su rango, más +1 adicional por cada vale","poseído. Durante la evaluación del Divino, cada rango","distinto que haya puntuado otorga un factor de X1 Multi","más X0,5 por vale poseído."},{},function(s,c,card)
local r=rank_score(c);local n=vouchers();if r then buff(r,0,1+n,0) end;if c.joker_main then return {xmult=H.times(1,1+.5*n,count(scored_ranks(c)))} end
end)
-- 28
add("lavatch","lavatch","Herencia elemental",{"Selecciona un palo aleatorio al comenzar cada ronda.","Cuando puntúa una carta de ese palo, todas las cartas de","su mismo rango reciben +3 Multi permanente. Cada 25","puntuaciones de un palo aumenta en +1 su bonificación","correspondiente. Los cuatro palos progresan","independientemente."},{suits={}},function(s,c,card)
if start(c) then s.suit=H.pick({'Hearts','Diamonds','Clubs','Spades'},1,'herencia_elemental')[1] end;local r=rank_score(c);local k=r and suit(c.other_card);if k then local n=addcount(s.suits,k);if k==s.suit then buff(r,0,3+math.floor((n-1)/25),0) end end
end)
-- 29
add("martellino","martellino","La creación perfecta",{"Cada rango que alcance un nuevo múltiplo de 100","puntuaciones obtiene una carga. Cada carga permite","elegir y crear cualquier comodín no Divino desbloqueado","de tu colección con edición Negativa. Las recompensas","pueden reclamarse desde Premios sin vender el Divino."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r and addcount(s.ranks,r)%100==0 then choice(1,'La creación perfecta') end
end)
-- 30
add("nai_teh","nai_teh","Evolución de masas",{"Al derrotar un jefe, obtiene +1 al tamaño de mano por","cada 3 rangos diferentes que hayan puntuado al menos 10","veces desde el jefe anterior. Cada carta que puntúe","otorga también +1 Multi permanente a todas las cartas de","su rango. Los contadores de puntuación se reinician","después de cada jefe."},{ranks={},n=0},function(s,c,card)
local r=rank_score(c);if r then buff(r,0,1,0);addcount(s.ranks,r) end;if win(c) then s.n=s.n+math.floor(count(s.ranks,function(n)return n>=10 end)/3);s.ranks={} end
end,function(s)return {hand_size=s.n} end)
-- 31
add("pace","pace","Igualdad genética",{"Todos los comodines no legendarios cuestan $4 mientras","poseas este Divino. Cada 50 puntuaciones de cartas del","rango que menos haya puntuado desde que lo obtuviste","genera una recompensa seleccionable entre un comodín","Común, uno Poco Común y uno Raro, elegidos","aleatoriamente. Cada carta que puntúe concede +1 Multi","permanente a las cartas de su rango."},{ranks={},n=0},function(s,c,card)
local r=rank_score(c);if r then local minimum=math.huge;for k in pairs(present())do minimum=math.min(minimum,s.ranks[k] or 0)end;if (s.ranks[r] or 0)==minimum then ticks(s,'n',1,50,function()H.offer('Joker',{1,2,3},1,false,'Igualdad genética')end)end;addcount(s.ranks,r);buff(r,0,1,0)end
end,function()return {shop_nonlegend_price=4} end)
-- 32
add("thomazina","thomazina","Progresión numérica",{"Cada carta numerada que puntúe aumenta permanentemente","en el doble de su valor numérico las fichas de todas las","cartas de su rango. Cada 20 puntuaciones de un rango","numerado duplica la cantidad de fichas que otorgan sus","futuras puntuaciones."},{ranks={}},function(s,c,card)
local r=rank_score(c);local n=r and number(c.other_card);if n then local k=addcount(s.ranks,r);buff(r,H.times(2*n,2,math.floor((k-1)/20)),0,0) end
end)
-- 33
add("touchstone","touchstone","Conocimiento genético",{"Otorga +4 al tamaño de mano. Cada rango diferente","representado entre las cartas retenidas en mano concede","+3 Multi permanente a todas las cartas de ese rango","después de jugar cada mano. Cada 50 manos jugadas","aumenta la bonificación en +1 Multi y obtiene +1 al","tamaño de mano."},{n=0},function(s,c,card)
if after(c) then local ranks=distinct(H.cards(G.hand),rank);for r in pairs(ranks) do buff(r,0,3+math.floor(s.n/50),0) end;s.n=s.n+1 end
end,function(s)return {hand_size=4+math.floor(s.n/50)} end)
-- 34
add("zerco","zerco","Mutación del vacío",{"Cuando una carta puntúa, todas las cartas de su rango","reciben +1 Multi permanente. Cada 25 puntuaciones de un","mismo rango añade una reactivación permanente a una","carta aleatoria de ese rango. Si varias cartas son","elegibles, prioriza las que menos reactivaciones hayan","recibido de este Divino."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r then buff(r,0,1,0);if addcount(s.ranks,r)%25==0 then local list=H.cards(G.playing_cards,function(v)return rank(v)==r end);local min=math.huge;for _,v in ipairs(list)do min=math.min(min,v.ability.jfus_antonio_zerco or 0)end;local candidates={};for _,v in ipairs(list)do if (v.ability.jfus_antonio_zerco or 0)==min then candidates[#candidates+1]=v end end;local v=H.pick(candidates,1,'mutacion_vacio')[1];if v then H.buff_card(v,0,0,1);v.ability.jfus_antonio_zerco=(v.ability.jfus_antonio_zerco or 0)+1 end end end
end)
-- 35
add("angoulevent","angoulevent","Reproducción infinita",{"Reactiva todas las cartas que puntúan 2 veces","adicionales. Cada puntuación, incluyendo reactivaciones,","otorga +2 Multi permanente a todas las cartas de su","rango. Cada 100 puntuaciones de un mismo rango aumenta","en 1 las reactivaciones adicionales de todas las cartas","de ese rango, hasta 20."},{ranks={},studio_reps=2,studio_mult=2,studio_step=100,studio_gain=1,studio_cap=20},function(s,c,card)
local r=rank_score(c);if r then addcount(s.ranks,r);buff(r,0,s.studio_mult or 2,0) end;if c.repetition and c.cardarea==G.play and not c.retrigger_joker and c.other_card and not c.other_card.debuff then return {repetitions=math.min(s.studio_cap or 20,(s.studio_reps or 2)+(s.studio_gain or 1)*math.floor((s.ranks[rank(c.other_card)] or 0)/(s.studio_step or 100)))} end
end)
-- 36
add("archy","archy","Capital hereditario",{"Cada carta que puntúe otorga +1 Multi permanente a todas","las cartas de su rango y almacena $2. Al derrotar la","ciega, entrega todo el dinero acumulado. Cada 100","puntuaciones aumenta permanentemente en $1 la cantidad","almacenada por puntuación."},{n=0,x=2,y=0},function(s,c,card)
local r=rank_score(c);if score(c) then buff(r,0,1,0);s.y=s.y+s.x;ticks(s,'n',1,100,function()s.x=s.x+1 end) end;if round_end(c) then H.money(s.y);s.y=0 end
end)
-- 37
add("bluet","bluet","Genética espectral",{"Cada 25 puntuaciones de un mismo rango crea una carta","Espectral Negativa aleatoria. Cada Espectral utilizada","otorga +10 Multi y +50 fichas permanentes a todas las","cartas del rango que menos veces haya puntuado. En caso","de empate, selecciona uno aleatoriamente."},{ranks={}},function(s,c,card)
local r=rank_score(c);if r and addcount(s.ranks,r)%25==0 then H.random_spawn('Spectral',1,true,'genetica_espectral') end;if use(c) and H.center(c.consumeable) and H.center(c.consumeable).set=='Spectral' then buff(extreme(s.ranks,false,'genetica_espectral_rango'),50,10,0) end
end)
-- 38
add("dor","dor","Evolución terminal",{"Cada carta que puntúe otorga +2 Multi permanente a todas","las cartas de su rango. En la última mano disponible de","la ronda, eleva el Multi final a ^1,3, aumentando el","exponente en 0,05 por cada rango diferente que haya","puntuado durante la ronda."},{ranks={}},function(s,c,card)
if start(c) then s.ranks={} end;local r=rank_score(c);if r then buff(r,0,2,0);s.ranks[r]=true end;if c.final_scoring_step and (G.GAME.current_round.hands_left or 0)==0 then return H.exponent(1.3+.05*count(s.ranks)) end
end)
-- 39
add("eulenspiegel","eulenspiegel","Evolución del tiempo",{"Cada carta que puntúe concede +2 Multi permanente a","todas las cartas de su rango. Al derrotar un jefe,","reduce permanentemente un 15 % los puntos requeridos por","los futuros jefes, de manera multiplicativa, pero","disminuye en +1 la bonificación permanente otorgada por","puntuación, sin bajar de +1. Cada ciega pequeña o grande","derrotada aumenta esa bonificación en +1."},{x=2,n=0},function(s,c,card)
if start(c) and H.boss() then H.scale_boss(.85^s.n) end;local r=rank_score(c);if r then buff(r,0,s.x,0) end;if win(c) then s.n=s.n+1;s.x=math.max(1,s.x-1) elseif round_end(c) then s.x=s.x+1 end
end)
-- 40
add("fantasio","fantasio","Genética universal",{"Cada carta que puntúe concede +2 Multi permanente a","todas las cartas de su rango y +5 fichas permanentes a","todas las cartas de su mismo palo. Si durante una mano","puntúan los cuatro palos originales, duplica las","bonificaciones permanentes de fichas y Multi otorgadas","por el Divino durante esa mano."},{},function(s,c,card)
local r=rank_score(c);if score(c) then local suits=distinct(c.scoring_hand,suit);local f=(suits.Hearts and suits.Diamonds and suits.Clubs and suits.Spades) and 2 or 1;local k=suit(c.other_card);buff(r,0,2*f,0);if k then H.buff_deck(function(v)return suit(v)==k end,5*f,0,0) end end
end)
-- 41
add("fortunato","fortunato","Fósil evolutivo",{"Cada carta de Piedra que puntúe otorga +10 fichas","permanentes a todas las Piedras del mazo. Cada carta","numerada o figura que puntúe concede +1 Multi permanente","a todas las cartas de su rango. Por cada 10 puntuaciones","de Piedras, aumenta ambas bonificaciones en +5 fichas y","+1 Multi, respectivamente."},{x=10,y=1,n=0},function(s,c,card)
if score(c) then if H.stone(c.other_card) then H.buff_deck(H.stone,s.x,0,0);ticks(s,'n',1,10,function()s.x=s.x+5;s.y=s.y+1 end) elseif number(c.other_card) or H.face(c.other_card) then buff(rank(c.other_card),0,s.y,0) end end
end)
-- 42
add("guillaume","guillaume","Supremacía solitaria",{"Mientras poseas menos de 5 comodines, cada carta que","puntúe concede +5 Multi permanente a todas las cartas de","su rango y almacena una carga. Al derrotar un jefe, cada","50 cargas acumuladas desbloquea +1 espacio de comodín","mientras poseas este Divino. Conserva las cargas","sobrantes."},{n=0,x=0},function(s,c,card)
local r=rank_score(c);if score(c) and #H.cards(G.jokers)<5 then buff(r,0,5,0);s.n=s.n+1 end;if win(c) then local n=math.floor(s.n/50);s.x=s.x+n;s.n=s.n%50 end
end,function(s)return {joker_slots=s.x} end)
-- 43
add("komar","komar","Inteligencia colectiva",{"Cada carta que puntúe otorga a todas las cartas de su","rango una bonificación permanente de fichas equivalente","a la suma de las fichas base de las demás cartas","jugadas. Cada carta recibe también +1 Multi permanente","por cada carta distinta que haya puntuado en esa mano."},{},function(s,c,card)
local r=rank_score(c);if r then local n=0;for _,v in ipairs(c.full_hand or G.play.cards or {})do if v~=c.other_card then n=n+base(v) end end;buff(r,n,0,0) end;if after(c) then local seen={};for _,v in ipairs(c.scoring_hand or {})do if not v.debuff then seen[v]=true end end;local n=count(seen);for v in pairs(seen)do H.buff_card(v,0,n,0) end end
end)
-- 44
add("nedda","nedda","Matriarcado",{"Cada Reina retenida en mano otorga X2 Multi individual.","Cada Reina que puntúe aumenta permanentemente en X0,1","ese multiplicador y concede +5 Multi permanente a todas","las Reinas del mazo."},{x=2},function(s,c,card)
if score(c) and H.queen(c.other_card) then s.x=s.x+.1;buff('12',0,5,0) end;if held(c) and H.queen(c.other_card) then return {xmult=s.x} end
end)
-- 45
add("nichola","nichola","Reina primordial",{"Al comenzar cada ronda, todas las Reinas existentes en","el mazo reciben +25 fichas y +5 Multi permanentes. Cada","Reina que puntúe aumenta permanentemente en +5 fichas y","+1 Multi las bonificaciones otorgadas al comienzo de","futuras rondas."},{x=25,y=5},function(s,c,card)
if start(c) then buff('12',s.x,s.y,0) end;if score(c) and H.queen(c.other_card) then s.x=s.x+5;s.y=s.y+1 end
end)
-- 46
add("pellesini","pellesini","Herencia de los caídos",{"Al destruir un comodín no Divino, todas las cartas del","mazo reciben una bonificación permanente según su","rareza: +2 Multi si era Común, +5 si era Poco Común, +15","si era Raro y +50 si era Legendario. Cada 3 comodines","destruidos de una misma rareza genera un comodín","aleatorio nuevo de esa rareza con edición Negativa. Los","comodines generados por esta habilidad no pueden activar","ninguno de sus efectos al destruirse."},{ranks={},seen={}},function(s,c,card)
if clean(c) and c.joker_type_destroyed and not c.selling_card then local v=c.card;local a=H.center(v);if a and a.set=='Joker' and eligible(a) and v.ability and not v.ability.jfus_antonio_pellesini then local r=tonumber(a.rarity) or ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[a.rarity];if r and r>=1 and r<=4 then local id=v.unique_val or v.ID or v.ability.jfus_antonio_pellesini_uid;if not id then G.GAME.jfus_antonio_uid=(G.GAME.jfus_antonio_uid or 0)+1;id='ap'..G.GAME.jfus_antonio_uid;v.ability.jfus_antonio_pellesini_uid=id end;id=tostring(id);if not s.seen[id] then s.seen[id]=true;all(0,({2,5,15,50})[r],0);if addcount(s.ranks,tostring(r))%3==0 then H.random_spawn('Joker',1,true,'herencia_caidos',function(z)return eligible(z) and (z.rarity==a.rarity or z.rarity==r) end,'jfus_antonio_pellesini') end end end end end
end)
-- 47
add("pipine","pipine","Selección por descarte",{"Otorga +5 descartes por ronda. Cada carta descartada","concede +3 Multi permanente a todas las cartas de su","rango. Cada 50 cartas descartadas aumenta","permanentemente en +1 la bonificación por carta","descartada y obtiene un descarte inicial adicional."},{n=0,x=3},function(s,c,card)
if disc(c) then buff(rank(c.other_card),0,s.x,0);ticks(s,'n',1,50,function()s.x=s.x+1 end) end
end,function(s)return {discards=5+math.floor(s.n/50)} end)
-- 48
add("pompey","pompey","Jerarquía evolutiva",{"Cada carta que puntúe concede +1 Multi permanente a","todas las cartas de su rango por cada comodín situado a","la derecha del Divino, incluyéndose a sí mismo. Cada","comodín situado a su izquierda añade +10 fichas","permanentes a esas mismas cartas por puntuación."},{},function(s,c,card)
local r=rank_score(c);if r then local i,n=pos(card);buff(r,10*(i-1),n-i+1,0) end
end)
-- 49
add("silvio","silvio","Sangre de la corona",{"Cada Rey que puntúe otorga +3 Multi permanente a todos","los Reyes del mazo. Cada Reina que puntúe concede +3","Multi permanente a todas las Reinas. Por cada 20","puntuaciones acumuladas de Reinas, aumenta","permanentemente en 1 las reactivaciones que cada Reina","retenida proporciona a todos los Reyes puntuados.","Comienza con una reactivación por Reina, hasta un máximo","conjunto de 20 adicionales por Rey."},{n=0},function(s,c,card)
local r=rank_score(c);if r=='13' or r=='12' then buff(r,0,3,0);if r=='12' then s.n=s.n+1 end end;if c.repetition and c.cardarea==G.play and not c.retrigger_joker and c.other_card and not c.other_card.debuff and rank(c.other_card)=='13' then local n=math.min(20,(1+math.floor(s.n/20))*#H.cards(G.hand,H.queen));if n>0 then return {repetitions=n} end end
end)
-- 50
add("taillefer","taillefer","Evolución desesperada",{"Comienza otorgando X3 Multi y +2 Multi permanente a","todas las cartas del mismo rango que cada carta que","puntúe. Cada mano jugada aumenta en X0,5 el","multiplicador del Divino y en +1 la bonificación","otorgada por puntuación. Se autodestruye después de","derrotar 4 jefes, pero todas las mejoras aplicadas a las","cartas permanecen."},{x=3,y=2,left=4},function(s,c,card)
local r=rank_score(c);if r then buff(r,0,s.y,0) end;if after(c) then s.x=s.x+.5;s.y=s.y+1 end;if win(c) then s.left=s.left-1;if s.left<=0 then H.destroy({card}) end end;if c.joker_main then return {xmult=s.x} end
end)
-- 51
add("talhak","talhak","Ritual genético",{"Cada rango que alcance un nuevo múltiplo de 50","puntuaciones obtiene una carga ritual. Al derrotar un","jefe, cada carga permite elegir y crear una carta","Espectral no secreta con edición Negativa. Cada","Espectral utilizada concede +5 Multi permanente a todas","las cartas existentes en el mazo."},{ranks={},n=0},function(s,c,card)
local r=rank_score(c);if r and addcount(s.ranks,r)%50==0 then s.n=s.n+1 end;if win(c) and s.n>0 then H.queue_choice('Spectral',s.n,true,'Ritual genético');s.n=0 end;if use(c) and H.center(c.consumeable) and H.center(c.consumeable).set=='Spectral' then all(0,5,0) end
end)
-- 52
add("tarlton","tarlton","Memoria hereditaria",{"Cada carta que puntúe concede a todas las cartas de su","rango una bonificación permanente equivalente al 1 % de","las fichas totales obtenidas en la mano anterior de la","misma ronda. Si todavía no has jugado ninguna mano,","concede +10 fichas permanentes en su lugar."},{last=0,seen=false},function(s,c,card)
if start(c) then s.last=0;s.seen=false end;local r=rank_score(c);if r then buff(r,s.seen and s.last*.01 or 10,0,0) end;if c.final_scoring_step and clean(c) and hand_chips then s.last=hand_chips;s.seen=true end
end)
-- 53
add("toto","toto","Linaje del destino",{"Cada 50 puntuaciones totales aumenta permanentemente en","1 la cantidad de copias adicionales de cada etiqueta","estándar obtenida, comenzando con 2 y hasta un máximo de","20. Cada etiqueta válida obtenida de una fuente externa","concede +3 Multi permanente a todas las cartas de un","rango aleatorio. Las etiquetas Dobles y las duplicadas","por Joker Fusion no activan esta habilidad."},{n=0},function(s,c,card)
if score(c) then s.n=s.n+1 end;if external(c) then H.duplicate_tag(c,math.min(20,2+math.floor(s.n/50)));buff(random_rank('linaje_destino'),0,3,0) end
end)
-- 54
add("you_zhan","you_zhan","Pureza genética",{"Cada carta sin edición que puntúe concede +3 Multi","permanente a todas las cartas sin edición de su rango.","Los comodines sin edición otorgan individualmente X2","Multi. Cada 50 puntuaciones de cartas sin edición","aumenta permanentemente en X0,25 ese multiplicador","individual."},{n=0},function(s,c,card)
local r=rank_score(c);if score(c) and not c.other_card.edition then if r then H.buff_deck(function(v)return rank(v)==r and not v.edition end,0,3,0) end;s.n=s.n+1 end;if c.other_joker and H.active(c.other_joker) and not c.other_joker.edition then return {xmult=2+.25*math.floor(s.n/50)} end
end)
return R
end
