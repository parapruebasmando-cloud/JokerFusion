return function(H)
local R={}
local function clean(c)return H.clean_event(c) end
local function use(c)return clean(c) and c.using_consumeable and H.consumable_key(c.consumeable) end
local function planet(c)return use(c) and H.is_planet(c.consumeable) end
local function spectral(c)return use(c) and H.center(c.consumeable).set=='Spectral' end
local function level(c,n) if n>0 then return H.level_planet(c.consumeable,n) end end
local function win(c)return H.boss_win(c) end
local function start(c)return c.setting_blind and clean(c) end
local function score(c)return H.played(c) and clean(c) end
local function skip(c)return c.skip_blind and clean(c) end
local function shop(c)return c.ending_shop and clean(c) end
local function after(c)return c.after and clean(c) end
local function disc(c)return H.discard(c) and clean(c) end
local function held(c)return H.held(c) and clean(c) end
local function round()return G.GAME.current_round or {} end
local function count(t)local n=0;for _ in pairs(t or {})do n=n+1 end;return n end
local function stats(s,c) if c.scoring_name then s.hand=c.scoring_name end;return (G.GAME.hands or {})[s.hand] or {} end
local function lv(s,c)return stats(s,c).level or 1 end
local function ticks(s,k,n,step,fn)local old=s[k] or 0;s[k]=old+n;for i=math.floor(old/step)+1,math.floor(s[k]/step)do fn(i)end end
local function pos(card)local list=G.jokers.cards or {};for i,v in ipairs(list)do if v==card then return i,#list end end;return 1,1 end
local function eligible(v)return not v.jfus_divine and not v.no_pool_flag and not v.no_doe and not v.demo end
local function random(set,n,k,filter,origin) H.random_spawn(set,n,true,k,filter,origin) end
local function vouchers()local n=0;for _,v in pairs(G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
local function external(c)local t=c.tag_added;return clean(c) and type(t)=='table' and G.P_TAGS and G.P_TAGS[t.key] and not G.P_TAGS[t.key].mod and t.key~='tag_double' and t.key~='tag_orbital' and not t.jfus_tag_copy and not t.jfus_dongfang_tag end
local function least()local list,best={},nil;for k,v in pairs(G.GAME.hands or {})do if v.visible~=false then local n=v.level or 1;if best==nil or n<best then list={k};best=n elseif n==best then list[#list+1]=k end end end;table.sort(list);return best or 1,H.pick(list,1,'dongfang_least')[1] end
local function suit(v)return v and not H.stone(v) and v.base and v.base.suit end
local function suits(c)local t={};for _,v in ipairs(c.scoring_hand or {})do local k=suit(v);if k and not v.debuff then t[k]=true end end;return t end
local function numbered(v)local n=H.rank(v);return n and n>=2 and n<=10 and not H.stone(v) end
local function boost(n,key,stone)for _,v in ipairs(H.pick(H.cards(G.playing_cards,function(v)return not H.enhanced(v) end),n,key))do local k=stone and 'm_stone' or H.pick(H.pool('Enhanced'),1,key..'_enh')[1];if k and G.P_CENTERS[k] and v.set_ability then v:set_ability(G.P_CENTERS[k]) end end end
local function choice(n,source)local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q;q[#q+1]={set='Joker',n=n,negative=true,source=source,non_divine=true};H.feedback('Premio disponible') end
local function rep(c,area)return c.repetition and not c.blueprint and not c.retrigger_joker and c.cardarea==area and c.other_card and not c.other_card.debuff end
local function add(id,name,desc,state,fn,passive) R[#R+1]={id='dongfang_'..id,a='j_aij_dongfang',b='j_aij_'..id,name=name,desc=desc,state=state,calculate=fn,passive=passive} end
-- 1
add("biancolleli","Equilibrio celestial",{"Cada Planeta utilizado aumenta permanentemente en +50","fichas y +50 Multi las bonificaciones del Divino. Durante","la puntuación, multiplica ambas bonificaciones por el","nivel de la mano de póker menos desarrollada."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if c.joker_main then local n=50*s.n*least();return {chips=n,mult=n} end
end)
-- 2
add("bizco","Satélites dormidos",{"Cada carta retenida en mano otorga +10 fichas por cada","nivel de la mano de póker jugada. Cada 5 Planetas","utilizados aumenta permanentemente en +5 fichas esta","aportación individual por nivel."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if held(c) then return {chips=(10+5*math.floor(s.n/5))*lv(s,c)} end;if c.before then stats(s,c) end
end)
-- 3
add("bogdonoff","Hipoteca estelar",{"Permite endeudarse hasta −$100. Utilizar un Planeta","concede un nivel adicional por cada $50 completos de deuda","y cancela hasta $5 de deuda por cada nivel adicional","concedido."},{},function(s,c,card)
if planet(c) then local n=math.floor(math.max(0,-(G.GAME.dollars or 0))/50);if level(c,n) then H.money(math.min(n*5,math.max(0,-(G.GAME.dollars or 0)))) end end
end,function()return {debt=100} end)
-- 4
add("borra","Universo en expansión",{"Gana +1 Multi por cada carta que puntúe, carta descartada,","mano jugada o consumible utilizado. Cada Planeta utilizado","añade 1 nivel adicional a su mano de póker y aumenta","permanentemente en +0,5 la ganancia de Multi por acción."},{x=0,y=1},function(s,c,card)
if score(c) or disc(c) or (c.before and clean(c)) or use(c) then s.x=s.x+s.y end;if planet(c) then level(c,1);s.y=s.y+.5 end;if c.joker_main then return {mult=s.x} end
end)
-- 5
add("bozo","Circo intergaláctico",{"Cada 20 Planetas utilizados genera un comodín Negativo","aleatorio. Al derrotar un jefe, genera otro comodín","Negativo si has utilizado al menos 5 Planetas de nombres","diferentes desde el jefe anterior. El registro de nombres","se reinicia después de cada victoria."},{n=0,seen={}},function(s,c,card)
if planet(c) then s.seen[use(c)]=true;ticks(s,'n',1,20,function()random('Joker',1,'circo_intergalactico',eligible)end)end;if win(c) then if count(s.seen)>=5 then random('Joker',1,'circo_boss',eligible) end;s.seen={} end
end)
-- 6
add("cairoli","Órbita abandonada",{"Cada ciega omitida almacena 5 niveles adicionales para el","próximo Planeta utilizado. Al consumir los niveles","almacenados, gana permanentemente X0,25 Multi por cada","nivel adicional concedido, comenzando en X1."},{n=0,x=1},function(s,c,card)
if skip(c) then s.n=s.n+5 end;if planet(c) and level(c,s.n) then s.x=s.x+.25*s.n;s.n=0 end;if c.joker_main then return {xmult=s.x} end
end)
-- 7
add("colquhoun","Economía cósmica",{"Cada carta que puntúe otorga $1 por cada 5 niveles","completos de la mano de póker jugada, hasta $20 por","puntuación. Cada Planeta utilizado aumenta permanentemente","en $1 ese máximo."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if score(c) then return {dollars=math.min(20+s.n,math.floor(lv(s,c)/5))} end
end)
-- 8
add("coryat","Mercado galáctico",{"Cada 10 Planetas utilizados desbloquea una ranura","adicional de tienda. Cada 25 desbloquea una de paquetes y","cada 50 una de vales. Al salir de la tienda, crea un","Planeta Negativo aleatorio."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if shop(c) then random('Planet',1,'mercado_galactico') end
end,function(s)return {shop_slots=math.floor(s.n/10),boosters=math.floor(s.n/25),vouchers=math.floor(s.n/50)} end)
-- 9
add("dacosta","Estrellas gemelas",{"Si existe un comodín a la izquierda del Divino, otorga +20","fichas por cada nivel de la mano de póker jugada. Si","existe uno a su derecha, otorga +5 Multi por nivel. Cada","10 Planetas utilizados aumenta permanentemente estas","aportaciones en +10 fichas y +2 Multi, respectivamente."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if c.joker_main then local i,n=pos(card);local l=lv(s,c);local b=math.floor(s.n/10);return {chips=i>1 and (20+10*b)*l or 0,mult=i<n and (5+2*b)*l or 0} end
end)
-- 10
add("dicky","Constelación invisible",{"Al finalizar la ronda, las cartas que no fueron robadas","reciben +10 fichas y +2 Multi permanentes por cada Planeta","utilizado durante esa ronda. El contador se reinicia al","comenzar la siguiente."},{n=0},function(s,c,card)
if start(c) then s.n=0 end;if planet(c) then s.n=s.n+1 end;if H.round_end(c) and clean(c) then H.buff_deck(function(v)return not H.was_drawn(v) end,10*s.n,2*s.n,0) end
end)
-- 11
add("gonella","Transmutación astronómica",{"Cada 3 Planetas del mismo nombre utilizados genera 2","Planetas Negativos aleatorios de nombres diferentes al","utilizado. Cada nombre mantiene su propio contador. Los","Planetas generados por este Divino no alimentan sus","contadores de generación."},{seen={}},function(s,c,card)
if planet(c) and not (c.consumeable.ability and c.consumeable.ability.jfus_dongfang_gonella) then local k=use(c);s.seen[k]=(s.seen[k] or 0)+1;if s.seen[k]%3==0 then local pool=H.pool('Planet',function(v)return v.key~=k end);for _,p in ipairs(H.pick(pool,2,'transmutacion_astronomica'))do H.spawn('Planet',p,true,'jfus_dongfang_gonella')end end end
end)
-- 12
add("hardy","Meteorito precioso",{"Cada Planeta utilizado otorga +25 fichas y +5 Multi","permanentes a todas las cartas mejoradas existentes en el","mazo. Cada 10 Planetas utilizados añade una reactivación","permanente a 3 cartas mejoradas aleatorias distintas, si","existen."},{n=0},function(s,c,card)
if planet(c) then H.buff_deck(H.enhanced,25,5,0);ticks(s,'n',1,10,function()for _,v in ipairs(H.pick(H.cards(G.playing_cards,H.enhanced),3,'meteorito'))do H.buff_card(v,0,0,1)end end) end
end)
-- 13
add("laurel","Jardín estelar",{"Cada Planeta utilizado aplica una mejora aleatoria a 3","cartas básicas distintas del mazo, si existen. Por cada 10","cartas mejoradas presentes en el mazo, los Planetas","otorgan un nivel adicional. El Divino comienza en X1 Multi","y añade X0,25 por cada carta mejorada."},{},function(s,c,card)
if planet(c) then boost(3,'jardin_estelar');level(c,math.floor(#H.cards(G.playing_cards,H.enhanced)/10)) end;if c.joker_main then return {xmult=1+.25*#H.cards(G.playing_cards,H.enhanced)} end
end)
-- 14
add("marceau","Resonancia orbital",{"Cada carta descartada almacena una carga. Por cada 5","cargas completas, el siguiente Planeta utilizado concede 2","niveles adicionales. Las cargas empleadas se consumen y","las sobrantes se conservan. Cada 20 Planetas utilizados","añade una reactivación a los efectos nativos de las cartas","retenidas en mano, hasta 20 adicionales."},{n=0,charges=0},function(s,c,card)
if disc(c) then s.charges=s.charges+1 end;if planet(c) then s.n=s.n+1;local n=math.floor(s.charges/5);if level(c,2*n) then s.charges=s.charges-5*n end end;if rep(c,G.hand) then local n=math.min(20,math.floor(s.n/20));if n>0 then return {repetitions=n}end end
end)
-- 15
add("melpomene","Teatro del universo",{"Cada figura que puntúe otorga las fichas y el Multi base","de la mano de póker jugada. Cada Planeta utilizado aumenta","permanentemente en 20 puntos porcentuales la proporción de","ambas estadísticas que aportan las figuras, comenzando en","el 100 %."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if score(c) and H.face(c.other_card) then local h=stats(s,c);local f=1+.2*s.n;return {chips=(h.chips or 0)*f,mult=(h.mult or 0)*f} end
end)
-- 16
add("pablillos","Destino astral",{"Cada ciega omitida genera un Planeta Negativo aleatorio y","2 etiquetas estándar aleatorias. Cada 10 Planetas","utilizados aumenta permanentemente en 1 la cantidad de","etiquetas generadas por salto, hasta un máximo de 20."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if skip(c) then random('Planet',1,'destino_astral');H.random_tags(math.min(20,2+math.floor(s.n/10)),'destino_astral','jfus_dongfang_tag') end
end)
-- 17
add("pengelding","Patrimonio celestial",{"Cada Planeta utilizado aumenta permanentemente en $5 el","valor de venta de este Divino. Las cartas retenidas en","mano otorgan individualmente X1 Multi más X0,25 por cada","$10 completos de valor de venta total de tus comodines."},{},function(s,c,card)
if planet(c) then card.ability.extra_value=(card.ability.extra_value or 0)+5;if card.set_cost then card:set_cost()end end;if held(c) then local n=0;for _,v in ipairs(H.cards(G.jokers))do n=n+(v.sell_cost or 0)end;return {xmult=1+.25*math.floor(n/10)}end
end)
-- 19
add("servilius","Decreto de las estrellas",{"Al derrotar un jefe, genera una etiqueta estándar","aleatoria por cada Planeta de nombre diferente utilizado","desde el jefe anterior, hasta 20 etiquetas. Cada etiqueta","estándar obtenida de fuentes externas concede un nivel","adicional a la mano de póker de menor nivel. En caso de","empate, elige una aleatoriamente."},{seen={}},function(s,c,card)
if planet(c) then s.seen[use(c)]=true end;if win(c) then H.random_tags(math.min(20,count(s.seen)),'decreto_estrellas','jfus_dongfang_tag');s.seen={} end;if external(c) then local _,k=least();H.level(k,1,card) end
end)
-- 20
add("sommers","Evolución universal",{"Cada mano de póker jugada sube 2 niveles después de","puntuar. Cada 5 Planetas utilizados aumenta","permanentemente en 1 la cantidad de niveles obtenidos al","jugar cualquier mano de póker. Los Planetas también","conceden 2 niveles adicionales a su mano correspondiente."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1;level(c,2)end;if after(c) then H.level(c.scoring_name,2+math.floor(s.n/5),card)end
end)
-- 21
add("thalia","Estrella elegida",{"Si el primer descarte de la ronda contiene exactamente una","carta, esta recibe una reactivación permanente adicional","por cada 5 Planetas utilizados desde la última activación","válida, con un mínimo de 1 y un máximo de 20. Consume los","usos correspondientes y conserva los sobrantes."},{n=0,done=false},function(s,c,card)
if start(c) then s.done=false end;if planet(c) then s.n=s.n+1 end;if c.pre_discard and clean(c) and not c.hook and not s.done then s.done=true;if #(c.full_hand or {})==1 then local n=math.min(20,math.max(1,math.floor(s.n/5)));H.buff_card(c.full_hand[1],0,0,n);s.n=math.max(0,s.n-5*n)end end
end)
-- 22
add("wamba","Atracción gravitatoria",{"Cada 15 Planetas utilizados permite elegir y crear un","comodín Negativo entre 5 opciones aleatorias: 2 Comunes, 2","Poco Comunes y 1 Raro. Cada 10 Planetas de nombres","diferentes utilizados desde que obtuviste el Divino añade","una opción Rara a todas las recompensas futuras, hasta 10","opciones totales. Cada nombre solo cuenta una vez."},{n=0,seen={}},function(s,c,card)
if planet(c) then s.seen[use(c)]=true;ticks(s,'n',1,15,function()local r={1,1,2,2,3};for i=1,math.min(5,math.floor(count(s.seen)/10))do r[#r+1]=3 end;H.offer('Joker',r,1,true,'Atracción gravitatoria')end)end
end)
-- 23
add("xinmo","Galaxia habitable",{"Cada mano de póker que alcance el nivel 25 desbloquea +1","al tamaño de mano. Cada mano que alcance el nivel 100","desbloquea +1 espacio de comodín. Cada umbral recompensa","una sola vez por mano de póker y los espacios obtenidos","permanecen mientras poseas el Divino."},{h={},j={}},function(s,c,card)
for k,v in pairs(G.GAME.hands or {})do if (v.level or 1)>=25 then s.h[k]=true end;if (v.level or 1)>=100 then s.j[k]=true end end
end,function(s)return {hand_size=count(s.h),joker_slots=count(s.j)} end)
-- 24
add("bebe","Tiempo astronómico",{"Otorga +2 manos por ronda. Cada 3 Planetas utilizados","durante una ronda recupera una mano disponible, sin","superar las manos iniciales. Cada 30 Planetas utilizados","aumenta permanentemente en 1 las manos iniciales por","ronda."},{n=0,r=0},function(s,c,card)
if start(c) then s.r=0 end;if planet(c) then s.n=s.n+1;s.r=s.r+1;if s.r%3==0 and (round().hands_left or 0)<(G.GAME.round_resets.hands or 0) then H.adjust_round('hands',1)end end
end,function(s)return {hands=2+math.floor(s.n/30)} end)
-- 26
add("killigrew","Tratado interplanetario",{"Cada Planeta utilizado concede un nivel adicional por cada","vale que poseas. Durante la puntuación, otorga X1 Multi","más X0,1 por cada nivel completo de la mano de póker","jugada y por cada vale poseído, multiplicando ambas","cantidades entre sí para calcular la bonificación."},{},function(s,c,card)
if planet(c) then level(c,vouchers())end;if c.joker_main then return {xmult=1+.1*lv(s,c)*vouchers()}end
end)
-- 27
add("lavatch","Órbitas elementales",{"Selecciona un palo aleatorio al comenzar cada ronda. Las","cartas de ese palo otorgan X2 Multi individual al puntuar.","Cada Planeta utilizado aumenta permanentemente en X0,25 el","multiplicador del palo seleccionado. Los cuatro palos","conservan su progreso independientemente."},{suits={},suit="Hearts"},function(s,c,card)
if start(c) then s.suit=H.pick({'Clubs','Diamonds','Hearts','Spades'},1,'orbitas_elementales')[1]end;if planet(c) then s.suits[s.suit]=(s.suits[s.suit] or 2)+.25 end;if score(c) and suit(c.other_card)==s.suit then return {xmult=s.suits[s.suit] or 2}end
end)
-- 28
add("martellino","Deseo de las estrellas",{"Cada 25 Planetas utilizados obtiene una carga de deseo.","Cada carga permite elegir y crear cualquier comodín no","Divino desbloqueado de tu colección con edición Negativa.","Los Planetas Negativos cuentan como 2 usos. Las","recompensas pueden reclamarse desde Premios."},{n=0},function(s,c,card)
if planet(c) then ticks(s,'n',H.is_negative(c.consumeable) and 2 or 1,25,function()choice(1,'Deseo de las estrellas')end)end
end)
-- 31
add("thomazina","Secuencia cósmica",{"Las cartas numeradas otorgan fichas acumulativas,","comenzando en +10. Cada puntuación de una carta numerada","aumenta el contador en +2 fichas. Cada Planeta utilizado","aumenta el contador en +50 fichas y aumenta","permanentemente en +1 la ganancia por puntuación."},{x=10,y=2},function(s,c,card)
if planet(c) then s.x=s.x+50;s.y=s.y+1 end;if score(c) and numbered(c.other_card) then local n=s.x;s.x=s.x+s.y;return {chips=n}end
end)
-- 32
add("touchstone","Horizonte del universo",{"Otorga +4 al tamaño de mano. Cada 10 Planetas utilizados","aumenta permanentemente en 1 el tamaño de mano. Cada rango","diferente representado entre las cartas retenidas otorga","un 10 % adicional de las fichas base de la mano de póker","jugada."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if c.joker_main then local t={};for _,v in ipairs(H.cards(G.hand))do local k=H.rank(v);if k and not H.stone(v) then t[k]=true end end;return {chips=.1*count(t)*(stats(s,c).chips or 0)}end
end,function(s)return {hand_size=4+math.floor(s.n/10)}end)
-- 33
add("zerco","Materia oscura",{"Cada 5 Planetas utilizados obtiene una carga. La primera","carta que puntúe en cada mano consume una carga para","recibir +2 reactivaciones permanentes. Cada 10 cargas","consumidas aumenta en 1 los niveles adicionales que","conceden todos los Planetas, comenzando sin niveles","adicionales."},{n=0,charges=0,spent=0,done=false},function(s,c,card)
if c.before and clean(c) then s.done=false end;if planet(c) then level(c,math.floor(s.spent/10));ticks(s,'n',1,5,function()s.charges=s.charges+1 end)end;if score(c) and not s.done then s.done=true;if s.charges>0 then H.buff_card(c.other_card,0,0,2);s.charges=s.charges-1;s.spent=s.spent+1 end end
end)
-- 34
add("angoulevent","Revolución infinita",{"Reactiva todas las cartas que puntúan 2 veces adicionales.","Por cada 25 niveles completos de la mano de póker jugada,","añade otra reactivación a cada carta que puntúe, hasta un","máximo conjunto de 20 reactivaciones adicionales por","carta."},{},function(s,c,card)
if c.before then stats(s,c)end;if rep(c,G.play) then return {repetitions=math.min(20,2+math.floor(lv(s,c)/25))}end
end)
-- 36
add("bluet","Nebulosa espectral",{"Cada 5 Planetas utilizados crea una Espectral Negativa","aleatoria. Cada Espectral utilizada almacena 3 niveles","adicionales para el próximo Planeta. Los niveles","almacenados se consumen al utilizarlo. Los consumibles","generados directamente por este Divino no alimentan su","contador de generación."},{n=0,charges=0},function(s,c,card)
if planet(c) then if level(c,s.charges) then s.charges=0 end;if not (c.consumeable.ability and c.consumeable.ability.jfus_dongfang_bluet) then ticks(s,'n',1,5,function()random('Spectral',1,'nebulosa',nil,'jfus_dongfang_bluet')end)end end;if spectral(c) then s.charges=s.charges+3 end
end)
-- 37
add("dor","Muerte del universo",{"En la última mano disponible de la ronda, eleva el Multi a","^1,3, aumentado en 0,01 por cada nivel de la mano de póker","jugada. Cada 10 Planetas utilizados aumenta","permanentemente en 0,05 el exponente base de esta","habilidad."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if c.before then stats(s,c)end;if c.final_scoring_step and round().hands_left==0 then return H.exponent(1.3+.01*lv(s,c)+.05*math.floor(s.n/10))end
end)
-- 38
add("eulenspiegel","Universo cíclico",{"Comienza otorgando X10 Multi. Cada 10 Planetas utilizados","reduce permanentemente un 10 % los puntos requeridos por","los futuros jefes, de manera multiplicativa. Al derrotar","un jefe, pierde un 20 % del multiplicador acumulado. Cada","Planeta utilizado aumenta dicho multiplicador en X2. Nunca","baja de X1."},{n=0,x=10},function(s,c,card)
if planet(c) then s.n=s.n+1;s.x=s.x+2 end;if start(c) then H.scale_boss(.9^math.floor(s.n/10))end;if win(c) then s.x=math.max(1,s.x*.8)end;if c.joker_main then return {xmult=s.x}end
end)
-- 39
add("fantasio","Cuatro universos",{"Cada palo representado entre las cartas que puntúan","concede un factor de X2 Multi. Cada Planeta utilizado","aumenta permanentemente en X0,1 dicho factor. Si los","cuatro palos están representados, la mano de póker jugada","sube 3 niveles después de puntuar, una sola vez por mano."},{x=2},function(s,c,card)
if planet(c) then s.x=s.x+.1 end;if c.joker_main then return {xmult=H.times(1,s.x,count(suits(c)))}end;if after(c) and count(suits(c))==4 then H.level(c.scoring_name,3,card)end
end)
-- 40
add("fortunato","Cinturón de asteroides",{"Cada Planeta utilizado convierte hasta 2 cartas básicas","aleatorias del mazo en cartas de Piedra. Cada Piedra que","puntúe recibe +10 fichas permanentes por cada nivel","completo de la mano de póker jugada. Cada 20 puntuaciones","de Piedras almacena un nivel adicional para el próximo","Planeta utilizado."},{n=0,charges=0},function(s,c,card)
if planet(c) then if level(c,s.charges) then s.charges=0 end;boost(2,'asteroides',true)end;if score(c) and H.stone(c.other_card) then H.buff_card(c.other_card,10*lv(s,c),0,0);ticks(s,'n',1,20,function()s.charges=s.charges+1 end)end
end)
-- 41
add("guillaume","Estrella solitaria",{"Mientras poseas menos de 5 comodines, todos los Planetas","conceden 3 niveles adicionales. Cada 10 Planetas","utilizados bajo esta condición almacena una carga. Al","derrotar un jefe, convierte las cargas acumuladas en","espacios de comodín adicionales, a razón de un espacio por","carga."},{n=0,charges=0,slots=0},function(s,c,card)
if planet(c) and #H.cards(G.jokers)<5 then level(c,3);ticks(s,'n',1,10,function()s.charges=s.charges+1 end)end;if win(c) then s.slots=s.slots+s.charges;s.charges=0 end
end,function(s)return {joker_slots=s.slots}end)
-- 42
add("komar","Gravedad colectiva",{"Cada carta que puntúe recibe las fichas base combinadas de","todas las demás cartas jugadas, multiplicadas por 1 más el","10 % del nivel de la mano de póker jugada. Cada 10","Planetas utilizados aumenta permanentemente en 5 puntos","porcentuales la bonificación por nivel."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if score(c) then local n=0;for _,v in ipairs(c.full_hand or G.play.cards or {})do if v~=c.other_card then n=n+(v.base and v.base.nominal or 0)end end;return {chips=n*(1+(.1+.05*math.floor(s.n/10))*lv(s,c))}end
end)
-- 43
add("nedda","Reina de las estrellas",{"Cada Reina retenida en mano otorga X2 Multi individual,","aumentado en X0,1 por cada nivel completo de la mano de","póker jugada. Cada 10 Planetas utilizados aumenta","permanentemente en X0,5 el multiplicador base de las","Reinas retenidas."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if c.before then stats(s,c)end;if held(c) and H.queen(c.other_card) then return {xmult=2+.1*lv(s,c)+.5*math.floor(s.n/10)}end
end)
-- 44
add("nichola","Nacimiento de una estrella",{"Cada Planeta utilizado otorga +25 fichas y +5 Multi","permanentes a todas las Reinas existentes en el mazo. Al","derrotar un jefe, todas las Reinas reciben una","reactivación permanente adicional por cada 10 Planetas","utilizados desde el jefe anterior, hasta 20 por Reina.","Conserva los usos sobrantes."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1;H.buff_deck(H.queen,25,5,0)end;if win(c) then local n=math.min(20,math.floor(s.n/10));H.buff_deck(H.queen,0,0,n);s.n=s.n-10*n end
end)
-- 45
add("pellesini","Renacimiento cósmico",{"Cada comodín no Divino destruido almacena una carga","correspondiente a su rareza. Cada 5 Planetas utilizados","permite consumir una carga para generar un comodín","aleatorio nuevo de esa rareza con edición Negativa,","priorizando la rareza más alta disponible. Si no hay","cargas, conserva los usos acumulados. Los comodines","generados no pueden producir nuevas cargas al destruirse."},{n=0,credits={}},function(s,c,card)
if c.joker_type_destroyed and not c.selling_card then H.store_rarity(s,c)end;if planet(c) then s.n=s.n+1 end;if clean(c) and (planet(c) or c.joker_type_destroyed) then local function r(v)return tonumber(v) or ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[v] or 0 end;table.sort(s.credits,function(a,b)return r(a)>r(b)end);local n=H.consume_rarity(s,math.floor(s.n/5),'renacimiento_cosmico');s.n=s.n-5*n end
end)
-- 46
add("pipine","Agujero de gusano",{"Otorga +3 descartes por ronda. Cada Planeta utilizado","recupera un descarte disponible, sin superar la cantidad","inicial de descartes. Cada 10 cartas descartadas almacena","un nivel adicional para el próximo Planeta utilizado. Los","niveles almacenados se consumen al utilizarlo."},{n=0,charges=0},function(s,c,card)
if disc(c) then ticks(s,'n',1,10,function()s.charges=s.charges+1 end)end;if planet(c) then if level(c,s.charges)then s.charges=0 end;if (round().discards_left or 0)<(G.GAME.round_resets.discards or 0) then H.adjust_round('discards',1)end end
end,function()return {discards=3}end)
-- 47
add("pompey","Jerarquía galáctica",{"Cada comodín situado a la derecha, incluido este Divino,","aporta un factor de X1,5 Multi, aumentado en X0,05 por","cada nivel completo de la mano de póker jugada. Los","factores se aplican multiplicativamente. Cada 20 Planetas","utilizados aumenta permanentemente en X0,25 el factor base","individual."},{n=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if c.joker_main then local i,n=pos(card);return {xmult=H.times(1,1.5+.05*lv(s,c)+.25*math.floor(s.n/20),n-i+1)}end
end)
-- 48
add("silvio","Monarquía astral",{"Cada Reina retenida en mano añade una reactivación a todos","los Reyes que puntúen. Por cada 10 niveles completos de la","mano de póker jugada, cada Reina proporciona otra","reactivación. Máximo 20 reactivaciones adicionales por Rey","mediante este efecto. Cada Planeta utilizado otorga","también +5 Multi permanente a todos los Reyes y Reinas del","mazo."},{},function(s,c,card)
if planet(c) then H.buff_deck(function(v)return H.royal(v)end,0,5,0)end;if c.before then stats(s,c)end;if rep(c,G.play) and H.rank(c.other_card)==13 then local n=math.min(20,(1+math.floor(lv(s,c)/10))*#H.cards(G.hand,H.queen));if n>0 then return {repetitions=n}end end
end)
-- 49
add("taillefer","Estrella moribunda",{"Comienza en X3 Multi y gana X0,5 por cada mano jugada. Se","autodestruye después de derrotar 4 jefes. Cada 5 Planetas","utilizados prolonga su duración un jefe adicional y","aumenta permanentemente en X0,25 su crecimiento por mano","jugada."},{x=3,y=.5,left=4,n=0},function(s,c,card)
if planet(c) then ticks(s,'n',1,5,function()s.left=s.left+1;s.y=s.y+.25 end)end;if after(c) then s.x=s.x+s.y end;if win(c) then s.left=s.left-1;if s.left<=0 then H.destroy({card})end end;if c.joker_main then return {xmult=s.x}end
end)
-- 50
add("talhak","Ritual del universo",{"Cada 10 Planetas utilizados obtiene una carga ritual. Al","derrotar un jefe, cada carga permite elegir y crear una","Espectral no secreta con edición Negativa. Cada Espectral","utilizada sube 2 niveles todas las manos de póker."},{n=0,charges=0},function(s,c,card)
if planet(c) then ticks(s,'n',1,10,function()s.charges=s.charges+1 end)end;if win(c) and s.charges>0 then H.queue_choice('Spectral',s.charges,true,'Ritual del universo');s.charges=0 end;if spectral(c) then for k in pairs(G.GAME.hands or {})do H.level(k,2,card)end end
end)
-- 51
add("tarlton","Memoria del cosmos",{"Al terminar cada mano, almacena el 25 % de las fichas","totales obtenidas para añadirlas a la siguiente mano de la","misma ronda. Cada Planeta utilizado aumenta","permanentemente en 5 puntos porcentuales la proporción","almacenada. Las fichas almacenadas se reinician al","comenzar una ronda."},{x=.25,last=0},function(s,c,card)
if start(c) then s.last=0 end;if planet(c) then s.x=s.x+.05 end;if c.joker_main then return {chips=s.last}end;if c.final_scoring_step and clean(c) and hand_chips then s.last=hand_chips*s.x end
end)
-- 52
add("toto","Constelaciones duplicadas",{"Cada etiqueta estándar obtenida de una fuente externa,","excepto la Doble, genera 2 copias adicionales. Cada 10","Planetas utilizados aumenta permanentemente en 1 la","cantidad de copias, hasta 20 por activación. Cada 5","etiquetas válidas obtenidas crea un Planeta Negativo","aleatorio. Las etiquetas duplicadas por Joker Fusion no","activan ninguno de estos efectos."},{n=0,tags=0},function(s,c,card)
if planet(c) then s.n=s.n+1 end;if external(c) then H.duplicate_tag(c,math.min(20,2+math.floor(s.n/10)));ticks(s,'tags',1,5,function()random('Planet',1,'constelaciones_duplicadas')end)end
end)
-- 53
add("you_zhan","Universo primordial",{"Los comodines sin edición otorgan individualmente X2","Multi, aumentado en X0,05 por cada nivel completo de la","mano de póker jugada. Cada Planeta sin edición utilizado","aumenta permanentemente en X0,1 el multiplicador base","individual de los comodines sin edición."},{x=2},function(s,c,card)
if planet(c) and not c.consumeable.edition then s.x=s.x+.1 end;if c.before then stats(s,c)end;if c.other_joker and H.active(c.other_joker) and not c.other_joker.edition then return {xmult=s.x+.05*lv(s,c)}end
end)
return R
end
