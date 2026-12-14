return function(H)
local R={}
local function add(id,b,name,desc,state,fn,passive) R[#R+1]={id=id,a='j_perkeo',b='j_aij_'..b,name=name,desc=desc,state=state,calculate=fn,passive=passive} end
local function use(c) return H.clean_event(c) and c.using_consumeable and H.consumable_key(c.consumeable) end
local function neg(c) return H.is_negative(c.consumeable) end
local function set(c) local a=H.center(c.consumeable);return a and a.set end
local function inv(filter) return H.cards(G.consumeables,function(v)return H.consumable_key(v) and (not filter or filter(v)) end) end
local function groups(filter) local g={};for _,v in ipairs(inv(filter)) do local k=H.consumable_key(v);g[k]=(g[k] or 0)+1 end;return g end
local function keys(g,filter) local out={};for k,n in pairs(g) do if not filter or filter(k,n) then out[#out+1]=k end end;table.sort(out);return out end
local function count(g) local n=0;for _ in pairs(g) do n=n+1 end;return n end
local function copies(n,stream,g) g=g or groups();local k=H.pick(keys(g),1,stream)[1];if k then for i=1,n do H.spawn_consumable(nil,k) end end end
local function copykey(k,n) if k then for i=1,n do H.spawn_consumable(nil,k) end end end
local function ticks(s,k,n,step,fn) local old=s[k] or 0;s[k]=old+n;for i=math.floor(old/step)+1,math.floor(s[k]/step) do fn(i) end end
local function round()return G.GAME.current_round or {} end
local function win(c)return H.boss_win(c) end
local function score(c)return H.played(c) end
local function held(c)return H.held(c) end
local function clean(c)return H.clean_event(c) end
local function ranked(v) local n=H.rank(v);return n and n>=2 and n<=14 and not H.stone(v) and n end
local function numbered(v)local n=ranked(v);return n and n<=10 end
local function buff_rank(r,ch,m,reps) H.buff_deck(function(v)return ranked(v)==r end,ch,m,reps) end
local function random_tarot(n,k) H.random_spawn('Tarot',n,true,k) end
local function ordinary(k) return k and G.P_TAGS and G.P_TAGS[k] and not G.P_TAGS[k].mod and k~='tag_double' and k~='tag_orbital' end
local function external_tag(c) local t=c.tag_added;return clean(c) and type(t)=='table' and ordinary(t.key) and not t.jfus_tag_copy and not t.jfus_perkeo_tag end
local function editionless(v)return not v.edition end
local function passive_max(s) s.max=math.max(s.max or 0,count(groups())) end
-- 1
add("perkeo_antonio","antonio","Formula hereditaria",{"Al utilizar un consumible, identifica el rango de la","carta valida situada mas a la izquierda de tu mano.","Todas las cartas de ese rango existentes en el mazo","reciben +3 Multi permanente. Cada 10 activaciones sobre","un mismo rango, crea una copia Negativa del ultimo","consumible utilizado. Cada rango mantiene su propio","contador."},{ranks={}},function(s,c,card)
if use(c) then local v=H.cards(G.hand,function(v)return ranked(v) end)[1];local r=ranked(v);if r then buff_rank(r,0,3,0);local k=tostring(r);s.ranks[k]=(s.ranks[k] or 0)+1;if s.ranks[k]%10==0 then copykey(use(c),1) end end end
end)
-- 2
add("perkeo_biancolleli","biancolleli","Alquimia perfecta",{"Por cada consumible diferente almacenado, otorga +25","fichas, +25 Multi y X0.15 Multi adicional a un","multiplicador base de X1. Al salir de la tienda, crea","una copia Negativa de un consumible del que solamente","poseas una unidad, si existe."},{},function(s,c,card)
if c.joker_main then local n=count(groups());return {chips=25*n,mult=25*n,xmult=1+.15*n} end;if c.ending_shop and clean(c) then copies(1,'perfecta', (function()local g=groups();for k,n in pairs(g) do if n~=1 then g[k]=nil end end;return g end)()) end
end)
-- 3
add("perkeo_bizco","bizco","Ritual de las cinco cartas",{"Por cada consumible Negativo almacenado, una carta","retenida en mano, comenzando por la izquierda, otorga","X2 Multi durante la evaluacion del Divino. Comienza","afectando hasta 5 cartas. Cada 10 consumibles","utilizados aumenta permanentemente en 1 la cantidad","maxima de cartas beneficiadas."},{n=0},function(s,c,card)
if use(c) then s.n=s.n+1 end;if c.joker_main then local limit=math.min(#inv(H.is_negative),5+math.floor(s.n/10));local n=0;for i,v in ipairs(H.cards(G.hand)) do if i>limit then break end;if not v.debuff then n=n+1 end end;return {xmult=H.times(1,2,n)} end
end)
-- 4
add("perkeo_bogdonoff","bogdonoff","Banco alquimico",{"Permite endeudarse hasta -$100. Por cada $20 completos","de deuda al salir de la tienda, crea una copia Negativa","de un consumible aleatorio que poseas y cancela $10 de","deuda. Calcula las copias segun la deuda existente","antes de la activacion."},{},function(s,c,card)
if c.ending_shop and clean(c) then local n=math.floor(math.max(0,-(G.GAME.dollars or 0))/50);if #inv()>0 then for i=1,n do copies(1,'banco') end;H.money(10*n) end end
end,function()return {debt=100} end)
-- 5
add("perkeo_borra","borra","Reaccion alquimica",{"Comienza con +10 Multi y gana +0,25 Multi por cada","carta que puntue, carta descartada, mano jugada,","comodin comprado, comodin vendido o consumible","utilizado. Cada 100 acciones validas crea una copia","Negativa de un consumible que poseas. Cada consumible","utilizado aumenta permanentemente en +0,05 la ganancia","de Multi por accion."},{x=10,y=.25,n=0},function(s,c,card)
local u=use(c);if score(c) or H.discard(c) and clean(c) or H.action(c,true,true) or H.sold_joker(c) then s.x=s.x+s.y;ticks(s,'n',1,100,function()copies(1,'reaccion') end) end;if u then s.y=s.y+.05 end;if c.joker_main then return {mult=s.x} end
end)
-- 7
add("perkeo_cairoli","cairoli","Renuncia alquimica",{"Cada ciega omitida crea 2 copias Negativas de un","consumible aleatorio que poseas. Cada 10 consumibles","Negativos utilizados aumenta permanentemente en X1 el","Multi del Divino, comenzando en X1."},{n=0,x=1},function(s,c,card)
if c.skip_blind and clean(c) then copies(2,'renuncia') end;if use(c) and neg(c) then ticks(s,'n',1,10,function()s.x=s.x+1 end) end;if c.joker_main then return {xmult=s.x} end
end)
-- 8
add("perkeo_colquhoun","colquhoun","Piedra filosofal",{"Cada consumible utilizado aumenta permanentemente en $1","la recompensa economica de todas las cartas que","puntuan. Comienza otorgando $1 por puntuacion. Cada","$100 generados mediante esta habilidad crea un Tarot","Negativo aleatorio."},{x=1,n=0},function(s,c,card)
if use(c) then s.x=s.x+1 end;if score(c) then ticks(s,'n',s.x,100,function()random_tarot(1,'piedra') end);return {dollars=s.x} end
end)
-- 9
add("perkeo_coryat","coryat","Emporio infinito",{"Por cada nuevo umbral de 3 consumibles distintos que","llegues a poseer simultaneamente, desbloquea una ranura","adicional de tienda y una de paquetes. Por cada umbral","de 6, desbloquea una ranura de vale. Cada umbral","recompensa una sola vez. Al salir de la tienda, crea","una copia Negativa de un consumible del que poseas la","menor cantidad de unidades."},{max=0},function(s,c,card)
passive_max(s);if c.ending_shop and clean(c) then local g=groups();local min=math.huge;for _,n in pairs(g) do min=math.min(min,n) end;for k,n in pairs(g) do if n~=min then g[k]=nil end end;copies(1,'emporio',g) end
end,function(s)passive_max(s);return {shop_slots=math.floor(s.max/3),boosters=math.floor(s.max/3),vouchers=math.floor(s.max/6)} end)
-- 11
add("perkeo_dicky","dicky","Almacen olvidado",{"Al terminar una ronda, todas las cartas que no fueron","robadas durante ella reciben +2 Multi permanente por","cada consumible Negativo almacenado. Si existe al menos","un rango del que no se haya robado ninguna carta","durante la ronda, crea un Tarot Negativo aleatorio.","Maximo un Tarot por ronda."},{},function(s,c,card)
if H.round_end(c) and clean(c) then local n=#inv(H.is_negative);local drawn,undrawn={},{};for _,v in ipairs(H.cards(G.playing_cards)) do local r=ranked(v);if H.was_drawn(v) then if r then drawn[r]=true end else H.buff_card(v,0,2*n,0);if r then undrawn[r]=true end end end;for r in pairs(undrawn) do if not drawn[r] then random_tarot(1,'almacen');break end end end
end)
-- 13
add("perkeo_hardy","hardy","Alquimia de plata",{"Cada consumible utilizado otorga +25 fichas y +5 Multi","permanentes a una carta mejorada aleatoria del mazo.","Cada 5 puntuaciones de cartas mejoradas crea una copia","Negativa de un consumible aleatorio que poseas, con un","maximo de 10 copias generadas por mano."},{n=0,hand=0},function(s,c,card)
if c.before then s.hand=0 end;if use(c) then local v=H.pick(H.cards(G.playing_cards,H.enhanced),1,'plata')[1];if v then H.buff_card(v,25,5,0) end end;if score(c) and H.enhanced(c.other_card) then ticks(s,'n',1,5,function()if s.hand<10 and #inv()>0 then copies(1,'plata');s.hand=s.hand+1 end end) end
end)
-- 14
add("perkeo_laurel","laurel","Jardin alquimico",{"Cada consumible utilizado aplica una mejora aleatoria a","2 cartas basicas distintas del mazo, si existen. Otorga","X1 Multi mas X0.25 por cada carta mejorada y X0.5 por","cada tipo diferente de mejora presente en el mazo."},{},function(s,c,card)
if use(c) then local pool=H.pool('Enhanced');for _,v in ipairs(H.pick(H.cards(G.playing_cards,function(v)return not H.enhanced(v) end),2,'jardin')) do local k=H.pick(pool,1,'jardin_enh')[1];if k and v.set_ability then v:set_ability(G.P_CENTERS[k]) end end end;if c.joker_main then local n,g=0,{};for _,v in ipairs(H.cards(G.playing_cards,H.enhanced)) do n=n+1;g[H.center(v).key]=true end;return {xmult=1+.25*n+.5*count(g)} end
end)
-- 15
add("perkeo_marceau","marceau","Recuerdos duplicados",{"Por cada 3 consumibles Negativos almacenados, anade una","reactivacion a los efectos nativos de las cartas","retenidas en mano, hasta 20 adicionales por carta. Cada","5 cartas descartadas crea una copia Negativa de un","consumible aleatorio que poseas."},{n=0},function(s,c,card)
if H.discard(c) and clean(c) then ticks(s,'n',1,5,function()copies(1,'recuerdos') end) end;if c.repetition and c.cardarea==G.hand and c.other_card and not c.other_card.debuff then local n=math.min(20,math.floor(#inv(H.is_negative)/3));if n>0 then return {repetitions=n} end end
end)
-- 16
add("perkeo_melpomene","melpomene","Teatro alquimico",{"Las figuras que puntuan aportan las fichas y el Multi","base de la mano de poker jugada. Cada Planeta utilizado","aumenta permanentemente en 10 puntos porcentuales la","proporcion de fichas que aportan. Cada Tarot aumenta en","10 puntos porcentuales la proporcion de Multi. Ambas","comienzan en el 100%."},{x=1,y=1},function(s,c,card)
if use(c) then if set(c)=='Planet' then s.x=s.x+.1 elseif set(c)=='Tarot' then s.y=s.y+.1 end end;if score(c) and H.face(c.other_card) then local h=G.GAME.hands and G.GAME.hands[c.scoring_name];if h then return {chips=h.chips*s.x,mult=h.mult*s.y} end end
end)
-- 18
add("perkeo_pengelding","pengelding","Fortuna envasada",{"Cada consumible Negativo utilizado aumenta","permanentemente en $2 el valor de venta de este Divino.","Las cartas retenidas en mano otorgan individualmente X1","Multi mas X0.5 por cada $10 completos de valor de venta","total de tus comodines."},{n=0},function(s,c,card)
if use(c) and neg(c) then s.n=s.n+1;card.ability.extra_value=(card.ability.extra_value or 0)+2;if card.set_cost then card:set_cost() end end;if held(c) then local sum=0;for _,v in ipairs(H.cards(G.jokers)) do sum=sum+(v.sell_cost or 0) end;return {xmult=1+.5*math.floor(sum/10)} end
end)
-- 19
add("perkeo_saluto","saluto","Capsula legendaria",{"Cada 10 consumibles Negativos utilizados permite elegir","gratuitamente un comodin entre 3 opciones Raras","aleatorias. Si utilizas al menos un Tarot, un Planeta y","una Espectral durante una misma ronda, obtienes una","carga especial que anade una opcion Legendaria a tu","proxima recompensa. Maximo una carga especial por","ronda."},{n=0,special=0,cats={},awarded=false},function(s,c,card)
if c.setting_blind then s.cats={};s.awarded=false end;if use(c) then local k=set(c);if k then s.cats[k]=true end;if not s.awarded and s.cats.Tarot and s.cats.Planet and s.cats.Spectral then s.special=s.special+1;s.awarded=true end;if neg(c) then ticks(s,'n',1,10,function()local r={3,3,3};if s.special>0 then r[4]=4;s.special=s.special-1 end;H.offer('Joker',r,1,false,'Capsula legendaria') end) end end
end)
-- 20
add("perkeo_servilius","servilius","Destino embotellado",{"Al derrotar un jefe, genera una etiqueta estandar","aleatoria por cada categoria diferente de consumibles","utilizada desde el jefe anterior: Tarot, Planeta y","Espectral. Cada etiqueta estandar obtenida de una","fuente externa crea una copia Negativa de un consumible","aleatorio que poseas."},{cats={}},function(s,c,card)
if use(c) then local k=set(c);if k=='Tarot' or k=='Planet' or k=='Spectral' then s.cats[k]=true end end;if win(c) then H.random_tags(count(s.cats),'destino','jfus_perkeo_tag');s.cats={} end;if external_tag(c) then copies(1,'destino') end
end)
-- 21
add("perkeo_sommers","sommers","Biblioteca infinita",{"Utilizar un Planeta sube tambien 1 nivel todas las","demas manos de poker. Cada 5 Planetas utilizados","aumenta permanentemente en 1 los niveles adicionales","que reciben las demas manos."},{n=0},function(s,c,card)
if use(c) and set(c)=='Planet' then s.n=s.n+1;local a=H.center(c.consumeable);local h=c.consumeable.ability and c.consumeable.ability.consumeable and c.consumeable.ability.consumeable.hand_type or a.config and a.config.hand_type;if h then for k in pairs(G.GAME.hands or {}) do if k~=h then H.level(k,1+math.floor(s.n/5),card) end end end end
end)
-- 22
add("perkeo_thalia","thalia","Receta prohibida",{"Si el primer descarte de la ronda contiene exactamente","una carta, destruye un consumible Negativo aleatorio","almacenado para otorgarle 3 reactivaciones permanentes","a la carta descartada. Cada 5 sacrificios exitosos de","consumibles aumenta permanentemente en 1 las","reactivaciones otorgadas."},{n=0,used=false},function(s,c,card)
if c.setting_blind then s.used=false end;if H.discard(c) and clean(c) and not s.used then s.used=true;if #(c.full_hand or {})==1 then local v=H.pick(inv(function(v)return H.is_negative(v) and H.can_sacrifice_consumable(v) end),1,'receta')[1];if v and H.sacrifice_consumable(v) then H.buff_card(c.other_card,0,0,3+math.floor(s.n/5));s.n=s.n+1 end end end
end)
-- 24
add("perkeo_xinmo","xinmo","Dimension de bolsillo",{"Cada nuevo umbral de 10 consumibles Negativos","almacenados simultaneamente desbloquea +1 espacio de","comodin mientras poseas este Divino. Cada umbral","recompensa una sola vez. Cada 30 consumibles Negativos","utilizados desbloquea otro espacio adicional. Consumir","o vender consumibles no elimina los espacios obtenidos."},{max=0,n=0},function(s,c,card)
s.max=math.max(s.max,#inv(H.is_negative));if use(c) and neg(c) then s.n=s.n+1 end
end,function(s)s.max=math.max(s.max,#inv(H.is_negative));return {joker_slots=math.floor(s.max/10)+math.floor(s.n/30)} end)
-- 25
add("perkeo_bebe","bebe","Elixir de juventud",{"El primer consumible utilizado entre dos manos recupera","una mano disponible, siempre que estes por debajo de la","cantidad inicial de manos de la ronda. Comienza","permitiendo hasta 4 recuperaciones por ronda. Cada 25","consumibles utilizados aumenta permanentemente en 1 ese","maximo. La posibilidad de recuperacion se restablece","despues de jugar una mano."},{n=0,recovered=0,used=false},function(s,c,card)
if c.setting_blind then s.recovered=0;s.used=false end;if c.after and clean(c) then s.used=false end;if use(c) then local cap=G.GAME.round_resets and G.GAME.round_resets.hands or 0;if not s.used and s.recovered<4+math.floor(s.n/25) and (round().hands_left or 0)<cap then H.adjust_round('hands',1);s.recovered=s.recovered+1;s.used=true end;s.n=s.n+1 end
end)
-- 26
add("perkeo_dongtong","dongtong","Alquimia descontrolada",{"Comienza otorgando X2 Multi y ^1,05 Multi final. Cada","consumible Negativo almacenado anade X0.5 al","multiplicador mientras permanezca en tu inventario.","Cada 10 consumibles Negativos utilizados aumenta","permanentemente en 0,05 el exponente. Los jefes","requieren el doble de puntos mientras poseas este","Divino."},{n=0},function(s,c,card)
if c.setting_blind and clean(c) then H.scale_boss(2) end;if use(c) and neg(c) then s.n=s.n+1 end;if c.joker_main then return {xmult=2+.5*#inv(H.is_negative)} end;if c.final_scoring_step then return H.exponent(1.05+.05*math.floor(s.n/10)) end
end)
-- 28
add("perkeo_lavatch","lavatch","Esencias elementales",{"Selecciona un palo aleatorio al comenzar cada ronda.","Cada consumible utilizado aumenta permanentemente en","X0.1 el multiplicador individual de las cartas de ese","palo. Cada 5 puntuaciones de cartas del palo","seleccionado crea un Tarot Negativo aleatorio, hasta 10","por mano. Los cuatro palos comienzan en X1 y mantienen","contadores independientes."},{factors={Hearts=1,Diamonds=1,Clubs=1,Spades=1},counts={},hand=0},function(s,c,card)
if c.setting_blind then s.suit=H.pick({'Hearts','Diamonds','Clubs','Spades'},1,'esencias')[1] end;if c.before then s.hand=0 end;if use(c) and s.suit then s.factors[s.suit]=s.factors[s.suit]+.1 end;if score(c) then local k=c.other_card.base and c.other_card.base.suit;if k and not H.stone(c.other_card) and s.factors[k] then if k==s.suit then s.counts[k]=(s.counts[k] or 0)+1;if s.counts[k]%5==0 and s.hand<10 then random_tarot(1,'esencias');s.hand=s.hand+1 end end;return {xmult=s.factors[k]} end end
end)
-- 30
add("perkeo_nai_teh","nai_teh","Expansion dimensional",{"Comienza otorgando +2 al tamano de mano. Al derrotar un","jefe, obtiene permanentemente +1 al tamano de mano por","cada grupo de 10 consumibles de nombres diferentes","utilizados desde el jefe anterior. El registro de","nombres se reinicia despues de cada victoria."},{n=0,seen={}},function(s,c,card)
if use(c) then s.seen[use(c)]=true end;if win(c) then s.n=s.n+math.floor(count(s.seen)/10);s.seen={} end
end,function(s)return {hand_size=2+s.n} end)
-- 31
add("perkeo_pace","pace","Mercado de intercambio",{"Cada 4 usos de un mismo consumible permite elegir","gratuitamente un comodin entre 3 opciones: uno Comun,","uno Poco Comun y uno Raro. Si los cuatro consumibles","utilizados eran Negativos, anade una cuarta opcion","Legendaria. Cada consumible mantiene su propio","contador."},{seen={}},function(s,c,card)
if use(c) then local k=use(c);local t=s.seen[k] or {n=0,negative=0};s.seen[k]=t;t.n=t.n+1;if neg(c) then t.negative=t.negative+1 end;if t.n==4 then local r={1,2,3};if t.negative==4 then r[4]=4 end;H.offer('Joker',r,1,false,'Mercado de intercambio');t.n=0;t.negative=0 end end
end)
-- 32
add("perkeo_thomazina","thomazina","Formula numerica",{"Las cartas numeradas otorgan fichas acumulativas,","comenzando en +0 fichas. Cada consumible utilizado","aumenta el contador en +10 fichas y cada puntuacion de","una carta numerada lo aumenta en +2. Cada vez que el","contador cruza un nuevo multiplo de 100, crea una copia","Negativa de un consumible aleatorio que poseas."},{x=0},function(s,c,card)
local n=use(c) and 10 or score(c) and numbered(c.other_card) and 2 or 0;if n>0 then ticks(s,'x',n,100,function()copies(1,'numerica') end) end;if score(c) and numbered(c.other_card) then return {chips=s.x} end
end)
-- 33
add("perkeo_touchstone","touchstone","Oraculo alquimico",{"Otorga +4 al tamano de mano. Cada 5 consumibles","utilizados aumenta permanentemente en 1 el tamano de","mano. Cada carta retenida en mano durante la puntuacion","otorga +10 fichas por cada consumible almacenado y +2","Multi por cada consumible Negativo almacenado."},{n=0},function(s,c,card)
if use(c) then s.n=s.n+1 end;if held(c) then return {chips=10*#inv(),mult=2*#inv(H.is_negative)} end
end,function(s)return {hand_size=4+math.floor(s.n/5)} end)
-- 34
add("perkeo_zerco","zerco","Infeccion del vacio",{"Cada 3 consumibles Negativos utilizados almacena una","carga. La primera carta que puntue en cada mano consume","una carga para obtener +1 reactivacion permanente. Cada","10 cargas consumidas aumenta permanentemente en 1 la","cantidad de copias Negativas de consumibles creadas al","salir de la tienda, comenzando en 0 y hasta un maximo","de 10."},{n=0,charges=0,spent=0,used=false},function(s,c,card)
if c.before then s.used=false end;if use(c) and neg(c) then ticks(s,'n',1,3,function()s.charges=s.charges+1 end) end;if score(c) and not s.used and s.charges>0 then s.used=true;s.charges=s.charges-1;s.spent=s.spent+1;H.buff_card(c.other_card,0,0,1) end;if c.ending_shop and clean(c) then copies(math.min(10,math.floor(s.spent/10)),'infeccion') end
end)
-- 35
add("perkeo_angoulevent","angoulevent","Elixir de repeticion",{"Cada consumible utilizado almacena una reactivacion","adicional para todas las cartas que puntuen en la","siguiente mano. Cada consumible Negativo almacena 2 en","su lugar. Las reactivaciones almacenadas se consumen","despues de jugar esa mano."},{n=0},function(s,c,card)
if use(c) then s.n=s.n+(neg(c) and 2 or 1) end;if c.repetition and c.cardarea==G.play and c.other_card and not c.other_card.debuff and s.n>0 then return {repetitions=s.n} end;if c.after and clean(c) then s.n=0 end
end)
-- 36
add("perkeo_archy","archy","Abundancia absoluta",{"Al salir de la tienda, crea una copia Negativa de un","consumible aleatorio que poseas y entrega $20. Cada 10","consumibles utilizados aumenta permanentemente en $10","la recompensa por tienda y en 1 las copias generadas,","hasta un maximo de 10 copias por salida."},{n=0},function(s,c,card)
if use(c) then s.n=s.n+1 end;if c.ending_shop and clean(c) then local n=math.floor(s.n/10);H.money(20+10*n);copies(math.min(10,1+n),'abundancia') end
end)
-- 37
add("perkeo_bluet","bluet","Invasion espectral",{"Al seleccionar una ciega, crea una Espectral Negativa","aleatoria y una copia Negativa de cada Espectral de","nombre diferente que poseias antes de la activacion.","Las Espectrales generadas durante esa activacion no se","incluyen en el calculo."},{},function(s,c,card)
if c.setting_blind and clean(c) then local g=groups(function(v)return H.center(v).set=='Spectral' end);H.random_spawn('Spectral',1,true,'invasion');for _,k in ipairs(keys(g)) do copykey(k,1) end end
end)
-- 38
add("perkeo_dor","dor","Formula del fin",{"En la ultima mano disponible de la ronda, eleva el","Multi a ^1,3. Cada consumible utilizado durante esa","ronda aumenta el exponente en 0,05. Los consumibles","Negativos lo aumentan en 0,1 en su lugar. El exponente","vuelve a ^1,3 al comenzar una nueva ronda."},{x=1.3},function(s,c,card)
if c.setting_blind then s.x=1.3 end;if use(c) then s.x=s.x+(neg(c) and .1 or .05) end;if c.final_scoring_step and round().hands_left==0 then return H.exponent(s.x) end
end)
-- 39
add("perkeo_eulenspiegel","eulenspiegel","Elixir de la eternidad",{"Comienza otorgando X5 Multi y ^1,5 Multi final. Cada 20","consumibles Negativos utilizados reduce permanentemente","un 15% los puntos requeridos por los futuros jefes, de","manera multiplicativa. Cada jefe derrotado aumenta en","X5 el multiplicador acumulado, pero disminuye en 0,05","el exponente, que nunca baja de ^1."},{x=5,y=1.5,n=0},function(s,c,card)
if use(c) and neg(c) then s.n=s.n+1 end;if c.setting_blind and clean(c) then H.scale_boss(.85^math.floor(s.n/20)) end;if win(c) then s.x=s.x+5;s.y=math.max(1,s.y-.05) end;if c.joker_main then return {xmult=s.x} end;if c.final_scoring_step then return H.exponent(s.y) end
end)
-- 40
add("perkeo_fantasio","fantasio","Esencia universal",{"Las cartas de cada palo comienzan otorgando X2 Multi","individual al puntuar. Utilizar El Sol, La Luna, La","Estrella o El Mundo aumenta permanentemente en X0.5 el","multiplicador correspondiente al palo de ese Tarot, sin","modificar su efecto original. Los cuatro palos","progresan independientemente. Cada vez que los cuatro","multiplicadores alcanzan un nuevo valor entero comun","superior al inicial, crea 4 Tarots Negativos","aleatorios."},{factors={Hearts=2,Diamonds=2,Clubs=2,Spades=2},last=2},function(s,c,card)
if use(c) then local k=({c_sun='Hearts',c_moon='Clubs',c_star='Diamonds',c_world='Spades'})[use(c)];if k then s.factors[k]=s.factors[k]+.5;local m=math.huge;for _,v in pairs(s.factors) do m=math.min(m,v) end;m=math.floor(m);while s.last<m do s.last=s.last+1;random_tarot(4,'universal') end end end;if score(c) then local k=c.other_card.base and c.other_card.base.suit;if k and not H.stone(c.other_card) and s.factors[k] then return {xmult=s.factors[k]} end end
end)
-- 41
add("perkeo_fortunato","fortunato","Piedra filosofal viviente",{"Las cartas jugadas que no puntuan se convierten en","cartas de Piedra despues de resolver la mano. Cada","Piedra que puntue almacena una carga. Al utilizar un","consumible, consume cada grupo de 5 cargas para crear","una copia Negativa del consumible utilizado. Conserva","las cargas sobrantes."},{charges=0},function(s,c,card)
if c.after and clean(c) and c.scoring_hand and c.full_hand and G.P_CENTERS.m_stone then local scored={};for _,v in ipairs(c.scoring_hand) do scored[v]=true end;for _,v in ipairs(c.full_hand) do if not scored[v] and v.set_ability then v:set_ability(G.P_CENTERS.m_stone) end end end;if score(c) and H.stone(c.other_card) then s.charges=s.charges+1 end;if use(c) then local n=math.floor(s.charges/5);if n>0 then copykey(use(c),n);s.charges=s.charges%5 end end
end)
-- 42
add("perkeo_guillaume","guillaume","Alquimista solitario",{"Mientras poseas menos de 5 comodines, cada consumible","Negativo utilizado almacena una carga. Al derrotar un","jefe, convierte cada 10 cargas en +1 espacio de comodin","permanente mientras poseas este Divino. Conserva las","cargas sobrantes."},{charges=0,n=0},function(s,c,card)
if use(c) and neg(c) and #H.cards(G.jokers)<5 then s.charges=s.charges+1 end;if win(c) then s.n=s.n+math.floor(s.charges/10);s.charges=s.charges%10 end
end,function(s)return {joker_slots=s.n} end)
-- 43
add("perkeo_komar","komar","Concentracion de materia",{"Cada consumible utilizado otorga +5 fichas permanentes","a todas las cartas existentes en el mazo. Cada carta","que puntue recibe adicionalmente una cantidad de fichas","equivalente a la suma de las fichas base y las","bonificaciones permanentes de todas las demas cartas","jugadas, sin incluir las fichas generadas por esta","propia habilidad."},{},function(s,c,card)
if use(c) then H.buff_deck(nil,5,0,0) end;if score(c) then local n=0;for _,v in ipairs(c.full_hand or {}) do if v~=c.other_card then n=n+(v.base and v.base.nominal or 0)+(v.ability and v.ability.perma_bonus or 0) end end;return {chips=n} end
end)
-- 47
add("perkeo_pipine","pipine","Elixir del abandono",{"Otorga +3 descartes por ronda. Utilizar un consumible","recupera un descarte disponible, hasta 5 recuperaciones","por ronda y sin superar la cantidad inicial de","descartes. Cada 20 consumibles utilizados aumenta","permanentemente en 1 los descartes iniciales."},{n=0,recovered=0},function(s,c,card)
if c.setting_blind then s.recovered=0 end;if use(c) then local cap=G.GAME.round_resets and G.GAME.round_resets.discards or 0;if s.recovered<5 and (round().discards_left or 0)<cap then H.adjust_round('discards',1);s.recovered=s.recovered+1 end;s.n=s.n+1 end
end,function(s)return {discards=3+math.floor(s.n/20)} end)
-- 48
add("perkeo_pompey","pompey","Jerarquia alquimica",{"Cada comodin situado a la derecha, incluido este","Divino, aporta un factor de X1.5 Multi. Cada consumible","Negativo de nombre diferente almacenado aumenta ese","factor en X0.1. Todos los factores se aplican","multiplicativamente."},{},function(s,c,card)
if c.joker_main then local n,seen=0,false;for _,v in ipairs(H.cards(G.jokers)) do if v==card then seen=true end;if seen then n=n+1 end end;return {xmult=H.times(1,1.5+.1*count(groups(H.is_negative)),n)} end
end)
-- 49
add("perkeo_silvio","silvio","Pocion de sangre real",{"Utilizar un Tarot anade una reactivacion permanente a","un Rey aleatorio del mazo. Utilizar un Planeta aumenta","permanentemente en 1 las reactivaciones adicionales que","proporciona cada Reina retenida en mano a todos los","Reyes que puntuen. Comienza proporcionando una","reactivacion por Reina, con un maximo conjunto de 20","adicionales por Rey mediante este efecto."},{x=1},function(s,c,card)
if use(c) then if set(c)=='Tarot' then local v=H.pick(H.cards(G.playing_cards,function(v)return ranked(v)==13 end),1,'pocion')[1];if v then H.buff_card(v,0,0,1) end elseif set(c)=='Planet' then s.x=s.x+1 end end;if c.repetition and c.cardarea==G.play and c.other_card and not c.other_card.debuff and ranked(c.other_card)==13 then local n=math.min(20,s.x*#H.cards(G.hand,H.queen));if n>0 then return {repetitions=n} end end
end)
-- 50
add("perkeo_taillefer","taillefer","Inmortalidad embotellada",{"Comienza en X3 Multi y gana X0.5 por cada mano jugada.","Se autodestruye despues de derrotar 4 jefes. Cada 10","consumibles utilizados prolonga su duracion un jefe","adicional y aumenta permanentemente en X0.25 su","crecimiento por mano jugada."},{x=3,y=.5,n=0,left=4},function(s,c,card)
if use(c) then ticks(s,'n',1,10,function()s.left=s.left+1;s.y=s.y+.25 end) end;if c.before and clean(c) then s.x=s.x+s.y end;if win(c) then s.left=s.left-1;if s.left<=0 then H.destroy({card}) end end;if c.joker_main then return {xmult=s.x} end
end)
-- 51
add("perkeo_talhak","talhak","Maestro de los rituales",{"Al derrotar un jefe, permite elegir y crear una","Espectral no secreta con edicion Negativa. La primera","vez que utilizas cada Espectral de nombre diferente","desde que obtuviste este Divino, crea 2 copias","Negativas de ella. Cada nombre solamente puede activar","esta recompensa una vez."},{seen={}},function(s,c,card)
if win(c) then H.queue_choice('Spectral',1,true,'Maestro de los rituales') end;if use(c) and set(c)=='Spectral' and not s.seen[use(c)] then s.seen[use(c)]=true;copykey(use(c),2) end
end)
-- 52
add("perkeo_tarlton","tarlton","Esencia de la memoria",{"Cada consumible utilizado almacena el 25% de las fichas","totales de la ultima mano jugada durante la ronda. Los","consumibles Negativos almacenan el 50% en su lugar.","Anade las fichas almacenadas a la siguiente mano y","reinicia el contador. Si todavia no has jugado ninguna","mano durante la ronda, no almacena fichas."},{x=0,last=0},function(s,c,card)
if c.setting_blind then s.last=0 end;if use(c) then s.x=s.x+s.last*(neg(c) and .5 or .25) end;if c.joker_main then local n=s.x;s.x=0;if n>0 then return {chips=n} end end;if c.final_scoring_step and hand_chips then s.last=hand_chips end
end)
-- 53
add("perkeo_toto","toto","Duplicacion universal",{"Cada etiqueta estandar obtenida de una fuente externa,","excepto la etiqueta Doble, genera 2 copias adicionales","y una copia Negativa de un consumible aleatorio que","poseas. Cada 10 etiquetas validas obtenidas aumenta","permanentemente en 1 ambas cantidades de copias, hasta","un maximo de 10 de cada tipo por activacion. Las","etiquetas duplicadas por Joker Fusion no activan esta","habilidad."},{n=0},function(s,c,card)
if external_tag(c) then s.n=s.n+1;local n=math.min(10,2+math.floor(s.n/10));H.duplicate_tag(c,n);copies(math.min(10,1+math.floor(s.n/10)),'duplicacion') end
end)
-- 54
add("perkeo_you_zhan","you_zhan","Pureza alquimica",{"Los comodines sin edicion otorgan X2 Multi individual.","Cada consumible sin edicion utilizado aumenta","permanentemente en X0.1 ese multiplicador. Cada 10","consumibles Negativos utilizados permite reclamar una","copia sin edicion de un consumible aleatorio que","poseas, siempre que haya espacio disponible."},{x=2,n=0},function(s,c,card)
if use(c) then if editionless(c.consumeable) then s.x=s.x+.1 end;if neg(c) then ticks(s,'n',1,10,function()local k=H.pick(keys(groups()),1,'pureza')[1];if k then local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q;q[#q+1]={set='Consumable',keys={k},n=1,negative=false,source='Pureza alquimica'};H.feedback('Premio disponible') end end) end end;if c.other_joker and H.active(c.other_joker) and editionless(c.other_joker) then return {xmult=s.x} end
end)
-- Ten redesigned recipes, 0.17.0. All counters live in saved extra state.
local function ordinary_joker(v) return not v.jfus_divine and v.rarity~='jfus_divine' and not v.no_pool_flag and not v.no_doe and not v.demo end
local function vouchers() local n=0;for _,v in pairs(G.GAME.used_vouchers or {}) do if v then n=n+1 end end;return n end
local function random_jokers(n,key) H.random_spawn('Joker',n,true,key,ordinary_joker) end
add('perkeo_bozo','bozo','Fábrica de bufones',{'Cada 20 consumibles utilizados crea un comodin Negativo.','Al vencer jefe, crea otro por cada 10 usos desde','el jefe anterior (maximo 10).','Usos totales: #1#. Desde ultimo jefe: #2#.'},{x=0,y=0},function(s,c)
 if use(c) then s.y=s.y+1;ticks(s,'x',1,20,function()random_jokers(1,'bufones') end) end
 if win(c) then random_jokers(math.min(10,math.floor(s.y/10)),'bufones_jefe');s.y=0 end
end)
add('perkeo_dacosta',"dacosta",'Espejo triple',{'Si hay comodin a la izquierda, X#1# fichas;','si hay comodin a la derecha, X#2# Multi.','Tarot: +0.1 al factor de fichas; Planeta: +0.1','al factor de Multi. Espectral: +0.25 a ambos.'},{x=2,y=2},function(s,c,card)
 if use(c) then local t=set(c);if t=='Tarot' then s.x=s.x+.1 elseif t=='Planet' then s.y=s.y+.1 elseif t=='Spectral' then s.x=s.x+.25;s.y=s.y+.25 end end
 if c.joker_main then local list=G.jokers.cards or {};for i,v in ipairs(list) do if v==card then local ret={};if H.live(list[i-1]) then ret.xchips=s.x end;if H.live(list[i+1]) then ret.xmult=s.y end;if next(ret) then return ret end;break end end end
end)
add('perkeo_gonella','gonella','Transmutación mercantil',{'Cada 5 usos de una categoria crea 2 consumibles','Negativos aleatorios de esa categoria. Cada 25 usos','de esa categoria suma 1 a la cantidad (maximo 10).','Sus propios consumibles no cuentan.','Usos Tarot: #1#; Planeta: #2#; Espectral: #3#.'},{x=0,y=0,z=0,other={}},function(s,c)
 if not use(c) or (c.consumeable.ability and c.consumeable.ability.jfus_perkeo_gonella) then return end
 local t=set(c);if not t then return end;local k=({Tarot='x',Planet='y',Spectral='z'})[t]
 local store=s;if not k then store=s.other;k=t end
 ticks(store,k,1,5,function(i)H.random_spawn(t,math.min(10,2+math.floor(i*5/25)),true,'transmutacion_'..t,nil,'jfus_perkeo_gonella')end)
end)
add('perkeo_pablillos','pablillos','Alquimia dorada',{'Al saltar una ciega: #2# etiquetas estandar y $#1#.','Cada 10 consumibles usados suma $5; cada 25 suma','1 etiqueta (maximo 20). Usos: #3#.'},{x=20,y=2,z=0},function(s,c)
 if use(c) then s.z=s.z+1;s.x=20+5*math.floor(s.z/10);s.y=math.min(20,2+math.floor(s.z/25)) end
 if c.skip_blind and clean(c) then H.random_tags(s.y,'alquimia_dorada');H.money(s.x) end
end)
add('perkeo_wamba','wamba','Coleccionista obsesivo',{'Cada 25 consumibles usados elige un comodin Negativo','entre 2 comunes, 2 inusuales y 1 raro.','Cada 100 usos suma una opcion rara, hasta 10 totales.','Se conserva en Premios. Usos: #1#.'},{x=0},function(s,c)
 if use(c) then ticks(s,'x',1,25,function(i)local r={1,1,2,2,3};for j=1,math.min(5,math.floor(i*25/100)) do r[#r+1]=3 end;H.offer('Joker',r,1,true,'Coleccionista obsesivo')end) end
end)
add('perkeo_killigrew','killigrew','Contratos alquímicos',{'Cada consumible utilizado suma X0.25 Multi por vale','poseido. Cada 10 usos crea una copia Negativa de','un consumible poseido por vale, maximo 10 copias.','Actual: X#1# Multi. Usos: #2#.'},{x=1,y=0},function(s,c)
 if use(c) then local n=vouchers();s.x=s.x+.25*n;ticks(s,'y',1,10,function()copies(math.min(10,n),'contratos')end) end
 if c.joker_main then return {xmult=s.x} end
end)
add('perkeo_martellino','martellino','El deseo del alquimista',{'Cada 30 usos permite elegir cualquier comodin','no Divino desbloqueado de tu coleccion, Negativo.','Consumibles Negativos cuentan doble. Reclama desde','Premios sin vender este Divino. Usos ponderados: #1#.'},{x=0},function(s,c)
 if use(c) then ticks(s,'x',neg(c) and 2 or 1,30,function()local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q;q[#q+1]={set='Joker',n=1,negative=true,source='El deseo del alquimista',non_divine=true};H.feedback('Premio disponible')end) end
end)
add('perkeo_nedda','nedda','Reina de la alquimia',{'Cada Reina retenida otorga X#1# Multi. Cada consumible','usado suma X0.1, o X0.25 si es Negativo.','Cada 10 puntuaciones de Reinas crea una copia','Negativa de un consumible poseido (maximo 10 por mano).'},{x=2,n=0,hand=0},function(s,c)
 if c.before and clean(c) then s.hand=0 end
 if use(c) then s.x=s.x+(neg(c) and .25 or .1) end
 if score(c) and H.queen(c.other_card) then ticks(s,'n',1,10,function()if s.hand<10 and #inv()>0 then copies(1,'reina_alquimia');s.hand=s.hand+1 end end) end
 if held(c) and H.queen(c.other_card) then return {xmult=s.x} end
end)
add('perkeo_nichola','nichola','Laboratorio de la corona',{'Cada consumible usado da +10 fichas y +2 Multi','permanentes a todas las Reinas del mazo. Negativos','duplican esas bonificaciones. Cada 10 usos otorga','1 reactivacion permanente a todas las Reinas.','Las mejoras persisten. Usos: #1#.'},{x=0},function(s,c)
 if use(c) then local k=neg(c) and 2 or 1;H.buff_deck(H.queen,10*k,2*k,0);ticks(s,'x',1,10,function()H.buff_deck(H.queen,0,0,1)end) end
end)
local function rarity_rank(r) return tonumber(r) or ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r] or 0 end
add('perkeo_pellesini','pellesini','Resurrección alquímica',{'Cada comodin no Divino destruido guarda su rareza.','Cada 10 consumibles Negativos usados consume una','carga, priorizando la rareza mas alta, y crea un','nuevo comodin Negativo de esa rareza.','Conserva usos sobrantes; sus creaciones no dan cargas.','Usos pendientes: #1#. Cargas: #2#.'},{x=0,y=0,credits={}},function(s,c)
 if not clean(c) then return end
 if c.joker_type_destroyed and not c.selling_card then H.store_rarity(s,c) end
 if use(c) and neg(c) then s.x=s.x+1 end
 if s.x>=10 and #s.credits>0 then
  table.sort(s.credits,function(a,b)return rarity_rank(a)>rarity_rank(b) end)
  local made=H.consume_rarity(s,math.floor(s.x/10),'resurreccion_alquimica');s.x=s.x-10*made
 end
 s.y=#s.credits
end)
return R
end
