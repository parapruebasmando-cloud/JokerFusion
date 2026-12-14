return function(H)
local R={}
local function clean(c)return H.clean_event(c)end
local function before(c)return c.before and clean(c)end
local function after(c)return c.after and clean(c)end
local function start(c)return c.setting_blind and clean(c)end
local function win(c)return H.boss_win(c)end
local function finish(c)return H.round_end(c) and clean(c)end
local function skip(c)return c.skip_blind and clean(c)end
local function score(c)return H.played(c) and clean(c)end
local function disc(c)return H.discard(c) and clean(c)end
local function use(c)return clean(c) and c.using_consumeable and H.consumable_key(c.consumeable)end
local function spec(c)return use(c) and H.center(c.consumeable).set=='Spectral'end
local function buy(c)return clean(c) and c.buying_card and H.center(c.card) and H.center(c.card).set=='Joker'end
local function round()return G.GAME.current_round or {}end
local function list()return H.cards(G.hand)end
local function active()return H.cards(G.hand,function(v)return not v.debuff end)end
local function count(t)local n=0;for _ in pairs(t or {})do n=n+1 end;return n end
local function rank(v)return not H.stone(v) and H.rank(v)end
local function suit(v)return v and not H.stone(v) and v.base and v.base.suit end
local function distinct(a,fn)local t={};for _,v in ipairs(a or {})do local k=fn(v);if k then t[k]=true end end;return count(t)end
local function ticks(s,k,n,step,fn)local old=s[k] or 0;s[k]=old+n;for i=math.floor(old/step)+1,math.floor(s[k]/step)do fn(i)end end
local function pos(card)local a=G.jokers.cards or {};for i,v in ipairs(a)do if v==card then return i,#a end end;return 1,1 end
local function eligible(v)return not v.jfus_divine and not v.no_pool_flag and not v.no_doe and not v.demo end
local function spawn(n,k)H.random_spawn('Joker',n,true,k,eligible)end
local function tags(n,k)H.random_tags(n,k,'jfus_bizco_tag')end
local function external(c)local t=c.tag_added;if not(clean(c) and type(t)=='table' and G.P_TAGS and G.P_TAGS[t.key] and not G.P_TAGS[t.key].mod and t.key~='tag_double' and t.key~='tag_orbital' and not t.jfus_tag_copy)then return false end;for k,v in pairs(t)do if v and type(k)=='string' and k:match('^jfus_.*tag')then return false end end;return true end
local function rep(c,area)return c.repetition and not c.blueprint and not c.retrigger_joker and c.cardarea==area and c.other_card and not c.other_card.debuff end
local function base(v)return v and v.base and v.base.nominal or 0 end
local function number(v)local r=rank(v);return r and r>=2 and r<=10 and r end
local function salevalue()local n=0;for _,v in ipairs(H.cards(G.jokers))do n=n+(v.sell_cost or 0)end;return n end
local function vouchers()local n=0;for _,v in pairs(G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
local function offer_all(source)local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q;q[#q+1]={set='Joker',n=1,negative=true,source=source,non_divine=true};H.feedback('Premio disponible')end
local function stats(s,c)if c.scoring_name then s.hand=c.scoring_name end;return (G.GAME.hands or {})[s.hand] or {}end
local function rid(v)local r=H.center(v) and H.center(v).rarity;return tonumber(r) or ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r] or r end
local function sort_credits(s)table.sort(s.credits,function(a,b)local r={Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4};return (tonumber(a) or r[a] or 0)>(tonumber(b) or r[b] or 0)end)end
local function id(v)return tostring(v.playing_card or v.ID or '')end
local function add(key,name,desc,state,fn,passive)R[#R+1]={id='bizco_'..key,a='j_aij_bizco',b='j_aij_'..key,name=name,desc=desc,state=state,calculate=fn,passive=passive}end
-- 1
add("bizco","Ejército invisible",{"Las 5 cartas retenidas situadas más a la izquierda otorgan","individualmente +50 fichas, +10 Multi y X2 Multi. Cada 25","manos jugadas aumenta permanentemente en 1 la cantidad","máxima de cartas beneficiadas y en X0,25 su multiplicador","individual."},{n=0},function(s,c,card)
if c.joker_main then local b=math.floor(s.n/25);local n=0;for i,v in ipairs(list())do if i<=5+b and not v.debuff then n=n+1 end end;return {chips=50*n,mult=10*n,xmult=H.times(1,2+.25*b,n)}end;if after(c)then s.n=s.n+1 end
end)
-- 2
add("bogdonoff","Reserva hipotecada",{"Permite endeudarse hasta −$100. Cada carta retenida otorga","X1,5 Multi, aumentado en X0,25 por cada $50 completos de","deuda actual. Al derrotar una ciega teniendo al menos 5","cartas retenidas y $50 de deuda, amplía permanentemente en","$25 el límite de endeudamiento."},{debt=100,last=0},function(s,c,card)
if start(c)then s.last=0 end;if after(c)then s.last=#list()end;if finish(c)and s.last>=5 and (G.GAME.dollars or 0)<=-50 then s.debt=s.debt+25 end;if c.joker_main then return {xmult=H.times(1,1.5+.25*math.floor(math.max(0,-(G.GAME.dollars or 0))/50),#active())}end
end,function(s)return {debt=s.debt}end)
-- 3
add("borra","Actividad invisible",{"Comienza con +10 Multi acumulado. Cada carta descartada,","carta puntuada, consumible utilizado o comodín comprado","añade +0,5 Multi al contador. Durante la evaluación del","Divino, aplica todo el Multi acumulado una vez por cada","carta retenida en mano."},{x=10},function(s,c,card)
if disc(c)or score(c)or use(c)or buy(c)then s.x=s.x+.5 end;if c.joker_main then return {mult=s.x*#active()}end
end)
-- 4
add("bozo","Circo entre bastidores",{"Cada carta retenida al jugar una mano almacena una carga.","Cada 100 cargas genera un comodín Negativo aleatorio. Al","derrotar un jefe, obtiene 5 cargas adicionales por cada","carta retenida en la última mano. Conserva las cargas","sobrantes."},{n=0,last=0},function(s,c,card)
if start(c)then s.last=0 end;if after(c)then s.last=#list();ticks(s,'n',s.last,100,function()spawn(1,'bizco_bozo')end)end;if win(c)then ticks(s,'n',5*s.last,100,function()spawn(1,'bizco_bozo_boss')end)end
end)
-- 5
add("cairoli","Renuncia estratégica",{"Cada ciega omitida aumenta permanentemente en X0,5 el","multiplicador individual de todas las cartas retenidas,","comenzando en X2. Cada mano jugada con exactamente una","carta y al menos 5 retenidas aumenta ese multiplicador en","X0,1."},{x=2},function(s,c,card)
if skip(c)then s.x=s.x+.5 end;if after(c)and #(c.full_hand or G.play.cards or {})==1 and #list()>=5 then s.x=s.x+.1 end;if c.joker_main then return {xmult=H.times(1,s.x,#active())}end
end)
-- 6
add("colquhoun","Riqueza escondida",{"Cada carta retenida al jugar una mano otorga $2, una sola","vez por carta y mano. Cada jefe derrotado aumenta","permanentemente en $1 esa recompensa. Cada $100 generados","mediante esta habilidad aumenta en +10 el Multi que aporta","individualmente cada carta retenida."},{x=2,n=0,m=0},function(s,c,card)
if win(c)then s.x=s.x+1 end;if after(c)then local n=s.x*#list();H.money(n);ticks(s,'n',n,100,function()s.m=s.m+10 end)end;if c.joker_main then return {mult=s.m*#active()}end
end)
-- 7
add("coryat","Mercado de reserva",{"Cada nuevo umbral de 5 cartas retenidas simultáneamente al","jugar una mano desbloquea una ranura adicional de tienda y","una de paquetes. Cada nuevo umbral de 10 desbloquea una","ranura de vale. Cada umbral recompensa una sola vez.","Comienza otorgando +2 al tamaño de mano."},{record=0},function(s,c,card)
if after(c)then s.record=math.max(s.record,#list())end
end,function(s)return {hand_size=2,shop_slots=math.floor(s.record/5),boosters=math.floor(s.record/5),vouchers=math.floor(s.record/10)}end)
-- 8
add("dacosta","Espejos ocultos",{"Si existe un comodín adyacente a la izquierda, cada carta","retenida aporta +50 fichas. Si existe uno a la derecha,","aporta +10 Multi. Si existen ambos, cada carta retenida","otorga también X1,5 Multi. Cada 50 manos jugadas aumenta","permanentemente las aportaciones en +25 fichas, +5 Multi y","X0,1."},{n=0},function(s,c,card)
if after(c)then s.n=s.n+1 end;if c.joker_main then local i,n=pos(card);local b=math.floor(s.n/50);local h=#active();return {chips=i>1 and (50+25*b)*h or 0,mult=i<n and (10+5*b)*h or 0,xmult=i>1 and i<n and H.times(1,1.5+.1*b,h) or 1}end
end)
-- 9
add("dicky","Los jamás utilizados",{"Al terminar la ronda, las cartas que nunca fueron robadas","reciben +10 fichas y +2 Multi permanentes por cada carta","retenida al jugar la última mano. Las cartas retenidas en","esa última mano reciben una bonificación equivalente al","doble de esos valores."},{last=0,ids={}},function(s,c,card)
if start(c)then s.last=0;s.ids={}end;if after(c)then s.last=#list();s.ids={};for _,v in ipairs(list())do if id(v)~='' then s.ids[id(v)]=true end end end;if finish(c)then for _,v in ipairs(H.cards(G.playing_cards))do if s.ids[id(v)]then H.buff_card(v,20*s.last,4*s.last,0)elseif not H.was_drawn(v)then H.buff_card(v,10*s.last,2*s.last,0)end end end
end)
-- 10
add("gonella","Sustitución silenciosa",{"Cada comodín sin edición vendido aumenta permanentemente","en X0,1 el multiplicador individual de las cartas","retenidas, comenzando en X1,5. Cada 5 ventas válidas","permite elegir un comodín Negativo entre uno Común, uno","Poco Común y uno Raro. Los comodines generados por esta","habilidad no cuentan para futuras ventas válidas."},{x=1.5,n=0},function(s,c,card)
if H.sold_joker(c)and not c.card.edition and not(c.card.ability and c.card.ability.jfus_bizco_trade)then s.x=s.x+.1;ticks(s,'n',1,5,function()if H.offer('Joker',{1,2,3},1,true,'Sustitución silenciosa')then local q=G.GAME.jfus_choices;q[#q].origin='jfus_bizco_trade'end end)end;if c.joker_main then return {xmult=H.times(1,s.x,#active())}end
end)
-- 11
add("hardy","Reserva preciosa",{"Cada carta mejorada retenida al finalizar una mano recibe","+20 fichas y +5 Multi permanentes. Las cartas mejoradas","retenidas otorgan además X2 Multi individual. Cada 100","cartas beneficiadas aumenta en X0,25 ese multiplicador."},{n=0},function(s,c,card)
if after(c)then for _,v in ipairs(H.cards(G.hand,H.enhanced))do H.buff_card(v,20,5,0);s.n=s.n+1 end end;if c.joker_main then local n=0;for _,v in ipairs(active())do if H.enhanced(v)then n=n+1 end end;return {xmult=H.times(1,2+.25*math.floor(s.n/100),n)}end
end)
-- 12
add("laurel","Jardín escondido",{"Cada carta mejorada retenida otorga X3 Multi y cada carta","básica retenida otorga X1,5 Multi. Cada 10 manos jugadas","con al menos 3 cartas mejoradas retenidas aplica una","mejora aleatoria a 3 cartas básicas distintas del mazo, si","existen."},{n=0},function(s,c,card)
if c.joker_main then local x=1;for _,v in ipairs(active())do x=H.times(x,H.enhanced(v)and 3 or 1.5,1)end;return {xmult=x}end;if after(c)and #H.cards(G.hand,H.enhanced)>=3 then ticks(s,'n',1,10,function()for _,v in ipairs(H.pick(H.cards(G.playing_cards,function(w)return not H.enhanced(w)end),3,'bizco_laurel'))do local k=H.pick(H.pool('Enhanced'),1,'bizco_laurel_enh')[1];if k and v.set_ability then v:set_ability(G.P_CENTERS[k])end end end)end
end)
-- 13
add("marceau","Resonancia invisible",{"Cada 5 cartas descartadas durante la ronda añade una","reactivación a los efectos nativos de todas las cartas","retenidas, hasta 20 adicionales por carta. Cada carta","retenida aporta +10 Multi por cada reactivación concedida","por este Divino. El contador se reinicia al finalizar la","ronda."},{n=0},function(s,c,card)
if start(c)or finish(c)then s.n=0 end;if disc(c)then s.n=s.n+1 end;local n=math.min(20,math.floor(s.n/5));if rep(c,G.hand)and n>0 then return {repetitions=n}end;if c.joker_main then return {mult=10*n*#active()}end
end)
-- 14
add("melpomene","Teatro entre sombras",{"Cada figura retenida otorga las fichas y el Multi base de","la mano de póker jugada. Cada 50 figuras retenidas","contabilizadas al jugar manos aumenta permanentemente en","25 puntos porcentuales la proporción de ambas estadísticas","aportadas, comenzando en el 100 %."},{n=0},function(s,c,card)
if c.joker_main then local h=stats(s,c);local n=0;for _,v in ipairs(active())do if H.face(v)then n=n+1 end end;local x=n*(1+.25*math.floor(s.n/50));return {chips=x*(h.chips or 0),mult=x*(h.mult or 0)}end;if after(c)then s.n=s.n+#H.cards(G.hand,H.face)end
end)
-- 15
add("pablillos","Reserva dorada",{"Cada ciega omitida genera 2 etiquetas estándar aleatorias.","Cada etiqueta estándar obtenida de fuentes externas","aumenta permanentemente en +25 fichas y +5 Multi las","aportaciones individuales de todas las cartas retenidas,","comenzando ambas en 0."},{n=0},function(s,c,card)
if skip(c)then tags(2,'bizco_pablillos')end;if external(c)then s.n=s.n+1 end;if c.joker_main then return {chips=25*s.n*#active(),mult=5*s.n*#active()}end
end)
-- 16
add("pengelding","Tesoro invisible",{"Cada carta retenida otorga X1,5 Multi, aumentado en X0,5","por cada $10 completos de valor de venta total de tus","comodines. Cada 50 cartas retenidas contabilizadas al","jugar manos aumenta permanentemente en $5 el valor de","venta del Divino."},{n=0},function(s,c,card)
if after(c)then ticks(s,'n',#list(),50,function()card.ability.extra_value=(card.ability.extra_value or 0)+5;if card.set_cost then card:set_cost()end end)end;if c.joker_main then return {xmult=H.times(1,1.5+.5*math.floor(salevalue()/10),#active())}end
end)
-- 17
add("saluto","Coleccionista reservado",{"Cada 20 manos jugadas con al menos 5 cartas retenidas","permite elegir un comodín entre 3 opciones Raras","aleatorias. Cada nuevo récord de cantidad de cartas","retenidas añade permanentemente una opción adicional por","cada 5 cartas que supere el récord anterior reconocido,","hasta 10 opciones totales."},{n=0,record=0},function(s,c,card)
if after(c)then local h=#list();s.record=math.max(s.record,h);if h>=5 then ticks(s,'n',1,20,function()H.offer('Joker',H.rarities(3,math.min(10,3+math.floor(s.record/5))),1,false,'Coleccionista reservado')end)end end
end)
-- 18
add("servilius","Decreto silencioso",{"Al derrotar un jefe, genera una etiqueta estándar","aleatoria por cada rango diferente representado entre las","cartas retenidas en la última mano. Cada etiqueta estándar","obtenida de fuentes externas aumenta permanentemente en","X0,05 el multiplicador individual de las cartas retenidas,","comenzando en X1,5."},{last=0,x=1.5},function(s,c,card)
if start(c)then s.last=0 end;if after(c)then s.last=distinct(list(),rank)end;if win(c)then tags(s.last,'bizco_servilius')end;if external(c)then s.x=s.x+.05 end;if c.joker_main then return {xmult=H.times(1,s.x,#active())}end
end)
-- 19
add("sommers","Conocimiento reservado",{"Después de jugar una mano de póker, aumenta su nivel en 1","por cada 3 cartas que permanecieron retenidas. Cada 100","manos jugadas reduce en 1 la cantidad de cartas retenidas","necesarias por nivel adicional, hasta un mínimo de una."},{n=0},function(s,c,card)
if after(c)then local d=math.max(1,3-math.floor(s.n/100));local n=math.floor(#list()/d);if n>0 then H.level(c.scoring_name,n,card)end;s.n=s.n+1 end
end)
-- 20
add("thalia","Guardián elegido",{"Si el primer descarte de la ronda contiene exactamente una","carta, todas las cartas que permanecieron retenidas","durante ese descarte reciben una reactivación permanente.","Cada 5 activaciones válidas aumenta en 1 las","reactivaciones otorgadas, hasta 10 por carta y activación."},{used=false,n=0},function(s,c,card)
if start(c)then s.used=false end;if c.pre_discard and clean(c)and not s.used then s.used=true;local a=c.full_hand or {};if #a==1 then local n=math.min(10,1+math.floor(s.n/5));for _,v in ipairs(list())do if v~=a[1]then H.buff_card(v,0,0,n)end end;s.n=s.n+1 end end
end)
-- 21
add("wamba","Diversidad oculta",{"Cada rango diferente representado entre las cartas","retenidas almacena una carga al jugar una mano. Cada 100","cargas permite elegir un comodín Negativo entre 5 opciones","aleatorias: 2 Comunes, 2 Poco Comunes y 1 Raro. Cada","rareza diferente representada entre tus comodines aumenta","en X0,25 el multiplicador individual de las cartas","retenidas, comenzando en X1."},{n=0},function(s,c,card)
if after(c)then ticks(s,'n',distinct(list(),rank),100,function()H.offer('Joker',{1,1,2,2,3},1,true,'Diversidad oculta')end)end;if c.joker_main then return {xmult=H.times(1,1+.25*distinct(H.cards(G.jokers),rid),#active())}end
end)
-- 22
add("xinmo","Dimensión invisible",{"Comienza otorgando +2 al tamaño de mano. Cada nuevo récord","de 10, 20, 30 o más cartas retenidas simultáneamente al","jugar una mano desbloquea +1 espacio de comodín. Cada 100","manos jugadas con al menos 5 cartas retenidas aumenta en 2","el tamaño de mano."},{record=0,n=0},function(s,c,card)
if after(c)then local n=#list();s.record=math.max(s.record,n);if n>=5 then s.n=s.n+1 end end
end,function(s)return {joker_slots=math.floor(s.record/10),hand_size=2+2*math.floor(s.n/100)}end)
-- 23
add("bebe","Tiempo de reserva",{"Otorga +4 manos por ronda. Al jugar una mano dejando al","menos 7 cartas retenidas, recupera una mano disponible","después de puntuar, hasta 2 recuperaciones por ronda. Cada","20 recuperaciones exitosas aumenta permanentemente en 1","las manos iniciales y el máximo de recuperaciones por","ronda."},{n=0,used=0},function(s,c,card)
if start(c)then s.used=0 end;if after(c)and #list()>=7 and s.used<2+math.floor(s.n/20) then local cap=G.GAME.round_resets.hands or 0;if (round().hands_left or 0)<cap then H.adjust_round('hands',1);s.n=s.n+1;s.used=s.used+1 end end
end,function(s)return {hands=4+math.floor(s.n/20)}end)
-- 24
add("dongtong","Reserva descontrolada",{"Cada carta retenida otorga X3 Multi. Cada 50 manos jugadas","aumenta permanentemente en X0,5 ese multiplicador","individual y en 0,025 el exponente global del Divino,","comenzando en ^1. Los jefes requieren el doble de puntos","mientras poseas este Divino."},{n=0},function(s,c,card)
if start(c)then H.scale_boss(2)end;if after(c)then s.n=s.n+1 end;if c.joker_main then return {xmult=H.times(1,3+.5*math.floor(s.n/50),#active())}end;if c.final_scoring_step then return H.exponent(1+.025*math.floor(s.n/50))end
end)
-- 25
add("killigrew","Contratos ocultos",{"Cada carta retenida otorga X1,5 Multi más X0,25 por cada","vale poseído. Si retienes al menos tantas cartas como","vales poseas, el Divino aplica además X2 Multi global por","cada 3 vales completos."},{},function(s,c,card)
if c.joker_main then local v=vouchers();local n=#active();local x=H.times(1,1.5+.25*v,n);if #list()>=v then x=H.times(x,2,math.floor(v/3))end;return {xmult=x}end
end)
-- 26
add("lavatch","Reserva elemental",{"Selecciona un palo aleatorio al comenzar cada ronda. Cada","carta retenida de ese palo otorga X3 Multi. Cada una de","esas cartas aumenta permanentemente en X0,05 el","multiplicador correspondiente al jugar una mano. Los","cuatro palos mantienen progresiones independientes."},{suits={},suit="Hearts"},function(s,c,card)
if start(c)then s.suit=H.pick({'Clubs','Diamonds','Hearts','Spades'},1,'bizco_lavatch')[1]end;if c.joker_main then local n=0;for _,v in ipairs(active())do if suit(v)==s.suit then n=n+1 end end;return {xmult=H.times(1,s.suits[s.suit] or 3,n)}end;if after(c)then for _,v in ipairs(list())do if suit(v)==s.suit then s.suits[s.suit]=(s.suits[s.suit] or 3)+.05 end end end
end)
-- 27
add("martellino","Deseo silencioso",{"Cada mano jugada dejando al menos 5 cartas retenidas","obtiene una carga. Las manos que contengan exactamente una","carta puntuada obtienen 2 cargas en su lugar, siempre que","cumplan la condición de cartas retenidas. Cada 30 cargas","permite elegir y crear cualquier comodín no Divino","desbloqueado de tu colección con edición Negativa."},{n=0},function(s,c,card)
if after(c)and #list()>=5 then ticks(s,'n',#(c.scoring_hand or {})==1 and 2 or 1,30,function()offer_all('Deseo silencioso')end)end
end)
-- 28
add("nai_teh","Horizonte infinito",{"Al derrotar un jefe, obtiene permanentemente +1 al tamaño","de mano por cada 5 cartas retenidas en la última mano.","Cada carta retenida otorga +50 fichas durante la","evaluación del Divino por cada unidad de tamaño de mano","ganada mediante esta habilidad."},{last=0,n=0},function(s,c,card)
if start(c)then s.last=0 end;if after(c)then s.last=#list()end;if win(c)then s.n=s.n+math.floor(s.last/5)end;if c.joker_main then return {chips=50*s.n*#active()}end
end,function(s)return {hand_size=s.n}end)
-- 29
add("pace","Mercado invisible",{"Cada 15 manos jugadas dejando cartas retenidas de al menos","4 rangos diferentes permite elegir gratuitamente un","comodín entre uno Común, uno Poco Común y uno Raro. Si las","15 manos cumplieron también la condición de tener los","cuatro palos originales representados entre las cartas","retenidas, el comodín elegido recibe edición Negativa."},{n=0,all=true},function(s,c,card)
if after(c)then local a=list();if distinct(a,rank)>=4 then s.n=s.n+1;s.all=s.all and distinct(a,suit)==4;if s.n>=15 then H.offer('Joker',{1,2,3},1,s.all,'Mercado invisible');s.n=0;s.all=true end end end
end)
-- 30
add("thomazina","Números ocultos",{"Cada carta numerada retenida aporta fichas equivalentes a","su rango multiplicado por un factor acumulativo que","comienza en 10. Al jugar una mano, aumenta permanentemente","ese factor en 2 por cada carta numerada retenida."},{x=10},function(s,c,card)
if c.joker_main then local n=0;for _,v in ipairs(active())do n=n+(number(v)or 0)end;return {chips=n*s.x}end;if after(c)then for _,v in ipairs(list())do if number(v)then s.x=s.x+2 end end end
end)
-- 31
add("touchstone","Visión infinita",{"Otorga +6 al tamaño de mano. Cada rango diferente","representado entre las cartas retenidas otorga X1,5 Multi,","aplicando los factores sucesivamente. Cada 25 manos","jugadas con al menos 8 cartas retenidas aumenta","permanentemente en 1 el tamaño de mano y en X0,1 el factor","por rango."},{n=0},function(s,c,card)
if after(c)and #list()>=8 then s.n=s.n+1 end;if c.joker_main then return {xmult=H.times(1,1.5+.1*math.floor(s.n/25),distinct(active(),rank))}end
end,function(s)return {hand_size=6+math.floor(s.n/25)}end)
-- 32
add("zerco","Reserva del vacío",{"Después de jugar la primera mano de cada ronda, la carta","retenida situada más a la izquierda recibe 2","reactivaciones permanentes, si existe. Cada 5 activaciones","exitosas aumenta en 1 la cantidad de cartas retenidas","beneficiadas, hasta un máximo de 10 cartas por ronda."},{used=false,n=0},function(s,c,card)
if start(c)then s.used=false end;if after(c)and not s.used then s.used=true;local a=list();if #a>0 then for i=1,math.min(#a,10,1+math.floor(s.n/5))do H.buff_card(a[i],0,0,2)end;s.n=s.n+1 end end
end)
-- 33
add("angoulevent","Legión de reserva",{"Cada 2 cartas retenidas añade una reactivación a todas las","cartas que puntúen. Comienza otorgando también 2","reactivaciones adicionales. Cada 50 manos jugadas aumenta","en 1 las reactivaciones base, hasta un máximo conjunto de","20 adicionales por carta."},{n=0},function(s,c,card)
if after(c)then s.n=s.n+1 end;if rep(c,G.play)then return {repetitions=math.min(20,2+math.floor(#list()/2)+math.floor(s.n/50))}end
end)
-- 34
add("archy","Capital escondido",{"Al derrotar una ciega, obtienes $5 por cada carta retenida","en la última mano. Cada $100 obtenidos mediante esta","habilidad aumenta permanentemente en $1 la recompensa","individual y almacena un crédito para elegir gratuitamente","un consumible entre 3 opciones aleatorias desde Premios."},{last=0,n=0,x=5},function(s,c,card)
if start(c)then s.last=0 end;if after(c)then s.last=#list()end;if finish(c)then local n=s.x*s.last;H.money(n);ticks(s,'n',n,100,function()s.x=s.x+1;H.offer('Consumable',{'Tarot','Planet','Spectral'},1,false,'Capital escondido')end)end
end)
-- 35
add("bluet","Espíritus ocultos",{"Al seleccionar una ciega, crea una Espectral Negativa","aleatoria. Cada Espectral utilizada aumenta","permanentemente en X0,25 el multiplicador individual de","las cartas retenidas, comenzando en X1,5. Cada 10","Espectrales utilizadas de fuentes externas aumenta en 1 la","cantidad generada por ciega, hasta 10."},{n=0,x=1.5},function(s,c,card)
if start(c)then H.random_spawn('Spectral',math.min(10,1+math.floor(s.n/10)),true,'bizco_bluet',nil,'jfus_bizco_bluet')end;if spec(c)then s.x=s.x+.25;if not(c.consumeable.ability and c.consumeable.ability.jfus_bizco_bluet)then s.n=s.n+1 end end;if c.joker_main then return {xmult=H.times(1,s.x,#active())}end
end)
-- 36
add("dor","Última reserva",{"En la última mano disponible de cada ronda, eleva el Multi","final a ^1,3. Cada carta retenida aumenta el exponente en","0,1 durante esa mano. Cada ronda ganada utilizando la","última mano aumenta permanentemente en 0,05 el exponente","base."},{x=1.3,last=false},function(s,c,card)
if start(c)then s.last=false end;if c.final_scoring_step and clean(c)then s.last=(round().hands_left or 0)==0;if s.last then return H.exponent(s.x+.1*#active())end end;if finish(c)and s.last then s.x=s.x+.05 end
end)
-- 37
add("eulenspiegel","Eternidad escondida",{"Comienza otorgando X5 Multi por cada carta retenida. Al","derrotar un jefe, reduce permanentemente un 3 % sus","futuros requisitos de puntuación por cada carta retenida","en la última mano, de forma multiplicativa, pero disminuye","un 20 % el multiplicador individual. Cada ciega pequeña o","grande derrotada aumenta en X1 ese multiplicador, que","nunca baja de X1."},{x=5,n=0,last=0},function(s,c,card)
if start(c)then s.last=0;H.scale_boss(.97^s.n)end;if after(c)then s.last=#list()end;if win(c)then s.n=s.n+s.last;s.x=math.max(1,s.x*.8)elseif finish(c)then s.x=s.x+1 end;if c.joker_main then return {xmult=H.times(1,s.x,#active())}end
end)
-- 38
add("fantasio","Reserva universal",{"Cada palo original diferente representado entre las cartas","retenidas aporta un factor de X3 Multi. Si están","representados los cuatro palos, las cartas retenidas","reciben +5 Multi permanente después de jugar la mano y el","factor por palo aumenta permanentemente en X0,1."},{x=3},function(s,c,card)
if c.joker_main then return {xmult=H.times(1,s.x,distinct(active(),suit))}end;if after(c)and distinct(list(),suit)==4 then for _,v in ipairs(list())do H.buff_card(v,0,5,0)end;s.x=s.x+.1 end
end)
-- 39
add("fortunato","Fortaleza mineral",{"Las cartas de Piedra retenidas otorgan +250 fichas y X3","Multi individual. Cada Piedra que puntúe aumenta","permanentemente en +10 fichas y X0,05 las bonificaciones","de todas las Piedras retenidas. Cada 20 puntuaciones de","Piedras convierte una carta básica aleatoria del mazo en","Piedra, si existe."},{n=0},function(s,c,card)
if c.joker_main then local n=0;for _,v in ipairs(active())do if H.stone(v)then n=n+1 end end;return {chips=n*(250+10*s.n),xmult=H.times(1,3+.05*s.n,n)}end;if score(c)and H.stone(c.other_card)then ticks(s,'n',1,20,function()local v=H.pick(H.cards(G.playing_cards,function(w)return not H.enhanced(w)end),1,'bizco_fortunato')[1];if v and v.set_ability and G.P_CENTERS.m_stone then v:set_ability(G.P_CENTERS.m_stone)end end)end
end)
-- 40
add("guillaume","Soledad acompañada",{"Cada espacio de comodín vacío aumenta en X0,5 el","multiplicador individual de las cartas retenidas,","comenzando en X1. Al derrotar un jefe con menos de 5","comodines y al menos 5 cartas retenidas en la última mano,","obtiene +1 espacio de comodín y +1 al tamaño de mano."},{n=0,last=0},function(s,c,card)
if start(c)then s.last=0 end;if after(c)then s.last=#list()end;if win(c)and #H.cards(G.jokers)<5 and s.last>=5 then s.n=s.n+1 end;if c.joker_main then return {xmult=H.times(1,1+.5*H.empty_slots(),#active())}end
end,function(s)return {joker_slots=s.n,hand_size=s.n}end)
-- 41
add("komar","Fuerza de la retaguardia",{"Cada carta retenida aporta las fichas base combinadas de","todas las cartas jugadas. Cada 50 manos jugadas aumenta","permanentemente en 25 puntos porcentuales la proporción","aportada por carta retenida, comenzando en el 100 %. No","incluye las fichas generadas por esta propia habilidad."},{n=0},function(s,c,card)
if c.joker_main then local n=0;for _,v in ipairs(c.full_hand or G.play.cards or {})do n=n+base(v)end;return {chips=n*#active()*(1+.25*math.floor(s.n/50))}end;if after(c)then s.n=s.n+1 end
end)
-- 42
add("nedda","Consejo de las reinas",{"Cada Reina retenida otorga X4 Multi y aumenta en X0,5 el","multiplicador individual de todas las demás cartas","retenidas, que comienza en X1. Cada 25 Reinas retenidas","contabilizadas al jugar manos aumenta permanentemente en","X0,25 ambas bonificaciones."},{n=0},function(s,c,card)
if c.joker_main then local q=0;local h=active();for _,v in ipairs(h)do if H.queen(v)then q=q+1 end end;local b=.25*math.floor(s.n/25);local x=1;for _,v in ipairs(h)do local is=H.queen(v);local a=1+(q-(is and 1 or 0))*(.5+b);x=H.times(x,a*(is and (4+b)or 1),1)end;return {xmult=x}end;if after(c)then s.n=s.n+#H.cards(G.hand,H.queen)end
end)
-- 43
add("nichola","Protectora de la reserva",{"Al comenzar cada ronda, todas las Reinas existentes","reciben +25 fichas y +5 Multi permanentes. Cada Reina","retenida durante una mano aumenta en +2 fichas y +1 Multi","las bonificaciones que recibirán todas las Reinas al","comenzar futuras rondas."},{n=0},function(s,c,card)
if start(c)then H.buff_deck(H.queen,25+2*s.n,5+s.n,0)end;if after(c)then s.n=s.n+#H.cards(G.hand,H.queen)end
end)
-- 44
add("pellesini","Almas en reserva",{"Cada comodín no Divino destruido almacena una carga","correspondiente a su rareza. Cada 100 cartas retenidas","contabilizadas al jugar manos permite consumir una carga","para generar un comodín aleatorio nuevo de esa rareza con","edición Negativa, priorizando las rarezas más altas. Si no","hay cargas, conserva el contador. Los comodines generados","no producen nuevas cargas al destruirse."},{n=0,credits={}},function(s,c,card)
if after(c)then s.n=s.n+#list()end;if c.joker_type_destroyed and not c.selling_card then H.store_rarity(s,c)end;if after(c)or c.joker_type_destroyed then sort_credits(s);local n=H.consume_rarity(s,math.floor(s.n/100),'bizco_pellesini');s.n=s.n-100*n end
end)
-- 45
add("pipine","Descarte selectivo",{"+2 descartes por ronda.","Cada carta en mano otorga X1,15 Multi.","Cada carta descartada suma 0,01 hasta terminar la ronda.","Cada 100 cartas descartadas suma 0,05 al XMulti habitual."},{n=0,temp=0},function(s,c,card)
if start(c)or finish(c)then s.temp=0 end;if disc(c)then s.n=s.n+1;s.temp=s.temp+.01 end;if c.joker_main then return {xmult=H.times(1,1.15+.05*math.floor(s.n/100)+s.temp,#active())}end
end,function()return {discards=2}end)
-- 46
add("pompey","Jerarquía invisible",{"Cada carta en mano otorga X1,1 Multi por cada comodín a su derecha, incluido este.","Cada 100 manos jugadas aumenta el XMulti por pareja en 0,01."},{n=0},function(s,c,card)
if c.joker_main then local i,n=pos(card);return {xmult=H.times(1,1.1+.01*math.floor(s.n/100),(n-i+1)*#active())}end;if after(c)then s.n=s.n+1 end
end)
-- 47
add("silvio","Estrategia de la corona",{"Cada Reina retenida añade una reactivación a todos los","Reyes que puntúen. Cada Rey retenido otorga X3 Multi. Cada","50 puntuaciones de Reyes aumenta permanentemente en 1 las","reactivaciones proporcionadas por cada Reina y en X0,25 el","multiplicador de los Reyes retenidos. Máximo 20","reactivaciones adicionales por Rey."},{n=0},function(s,c,card)
local b=math.floor(s.n/50);if rep(c,G.play)and rank(c.other_card)==13 then local n=math.min(20,#H.cards(G.hand,H.queen)*(1+b));if n>0 then return {repetitions=n}end end;if score(c)and rank(c.other_card)==13 then s.n=s.n+1 end;if c.joker_main then local n=0;for _,v in ipairs(active())do if rank(v)==13 then n=n+1 end end;return {xmult=H.times(1,3+.25*b,n)}end
end)
-- 48
add("taillefer","Refugio moribundo",{"Cada carta retenida otorga X3 Multi. Cada mano jugada","aumenta permanentemente en X0,25 ese multiplicador","individual. Se autodestruye después de derrotar 4 jefes.","Cada 100 cartas retenidas contabilizadas al jugar manos","prolonga su existencia un jefe adicional."},{x=3,n=0,left=4},function(s,c,card)
if c.joker_main then return {xmult=H.times(1,s.x,#active())}end;if after(c)then s.x=s.x+.25;ticks(s,'n',#list(),100,function()s.left=s.left+1 end)end;if win(c)then s.left=s.left-1;if s.left<=0 then H.destroy({card})end end
end)
-- 49
add("talhak","Ritual de las sombras",{"Cada mano jugada con al menos 5 cartas retenidas almacena","una carga ritual. Al derrotar un jefe, convierte cada 5","cargas en una recompensa que permite elegir y crear una","Espectral no secreta con edición Negativa. Cada Espectral","utilizada concede +5 Multi permanente a todas las cartas","que estén retenidas en mano en ese momento."},{n=0},function(s,c,card)
if after(c)and #list()>=5 then s.n=s.n+1 end;if win(c)then local n=math.floor(s.n/5);if n>0 and H.queue_choice('Spectral',n,true,'Ritual de las sombras')then s.n=s.n-5*n end end;if spec(c)then for _,v in ipairs(list())do H.buff_card(v,0,5,0)end end
end)
-- 50
add("tarlton","Memoria invisible",{"Cada carta retenida aporta un 10 % de las fichas totales","de la mano anterior de la misma ronda. Cada 25 manos","jugadas aumenta permanentemente esa proporción en 5 puntos","porcentuales. En la primera mano de cada ronda, cada carta","retenida otorga +100 fichas en su lugar."},{n=0,ch=nil},function(s,c,card)
if start(c)then s.ch=nil end;if c.joker_main then local x=s.ch and s.ch*(.1+.05*math.floor(s.n/25))or 100;return {chips=x*#active()}end;if c.final_scoring_step and clean(c)and hand_chips then s.ch=hand_chips end;if after(c)then s.n=s.n+1 end
end)
-- 51
add("toto","Destino reservado",{"Cada etiqueta estándar obtenida de fuentes externas,","excepto la Doble, genera 2 copias adicionales. Cada 100","cartas retenidas contabilizadas al jugar manos aumenta","permanentemente en 1 la cantidad de copias, hasta 20. Cada","etiqueta válida obtenida aumenta también en X0,05 el","multiplicador individual de las cartas retenidas,","comenzando en X1."},{n=0,x=1},function(s,c,card)
if after(c)then s.n=s.n+#list()end;if external(c)then H.duplicate_tag(c,math.min(20,2+math.floor(s.n/100)));s.x=s.x+.05 end;if c.joker_main then return {xmult=H.times(1,s.x,#active())}end
end)
-- 52
add("you_zhan","Pureza invisible",{"Cada carta retenida sin edición otorga un factor de X1,5","Multi por cada comodín sin edición poseído. Los factores","se acumulan multiplicativamente. Cada 100 cartas sin","edición retenidas contabilizadas al jugar manos aumenta","permanentemente en X0,1 el factor individual."},{n=0},function(s,c,card)
if c.joker_main then local n=0;for _,v in ipairs(active())do if not v.edition then n=n+1 end end;return {xmult=H.times(1,1.5+.1*math.floor(s.n/100),n*#H.cards(G.jokers,function(v)return not v.edition end))}end;if after(c)then s.n=s.n+#H.cards(G.hand,function(v)return not v.edition end)end
end)
return R
end
