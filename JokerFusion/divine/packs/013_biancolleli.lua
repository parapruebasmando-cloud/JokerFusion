return function(H)
local R={}
local function clean(c)return H.clean_event(c)end
local function score(c)return H.played(c) and clean(c)end
local function held(c)return H.held(c) and clean(c)end
local function disc(c)return H.discard(c) and clean(c)end
local function after(c)return c.after and clean(c)end
local function before(c)return c.before and clean(c)end
local function start(c)return c.setting_blind and clean(c)end
local function win(c)return H.boss_win(c)end
local function roundend(c)return H.round_end(c) and clean(c)end
local function skip(c)return c.skip_blind and clean(c)end
local function use(c)return clean(c) and c.using_consumeable and H.consumable_key(c.consumeable)end
local function spec(c)return use(c) and H.center(c.consumeable).set=='Spectral'end
local function round()return G.GAME.current_round or {}end
local function stats(s,c)if c.scoring_name then s.hand=c.scoring_name end;return (G.GAME.hands or {})[s.hand] or {}end
local function ticks(s,k,n,step,fn)local old=s[k] or 0;s[k]=old+n;for i=math.floor(old/step)+1,math.floor(s[k]/step)do fn(i)end end
local function count(t)local n=0;for _ in pairs(t or {})do n=n+1 end;return n end
local function rank(v)return not H.stone(v) and H.rank(v)end
local function suit(v)return v and not H.stone(v) and v.base and v.base.suit end
local function distinct(list,fn)local t={};for _,v in ipairs(list or {})do local k=fn(v);if k and not v.debuff then t[k]=true end end;return count(t)end
local function pos(card)local l=G.jokers.cards or {};for i,v in ipairs(l)do if v==card then return i,#l end end;return 1,1 end
local function rarity(v)local r=H.center(v) and H.center(v).rarity;return tonumber(r) or ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r] or r end
local function eligible(v)return not v.jfus_divine and not v.no_pool_flag and not v.no_doe and not v.demo end
local function external(c)local t=c.tag_added;return clean(c) and type(t)=='table' and G.P_TAGS and G.P_TAGS[t.key] and not G.P_TAGS[t.key].mod and t.key~='tag_double' and t.key~='tag_orbital' and not t.jfus_tag_copy and not t.jfus_bian_tag and not t.jfus_perkeo_tag and not t.jfus_dongfang_tag and not t.jfus_antonio_tag end
local function tags(n,k)H.random_tags(n,k,'jfus_bian_tag')end
local function jokers(n,k)H.random_spawn('Joker',n,true,k,eligible)end
local function rep(c,area)return c.repetition and not c.blueprint and not c.retrigger_joker and c.cardarea==area and c.other_card and not c.other_card.debuff end
local function pair(n)return {chips=n,mult=n}end
local function base(v)return v and v.base and v.base.nominal or 0 end
local function number(v)local r=rank(v);return r and r>=2 and r<=10 and r end
local function salevalue()local n=0;for _,v in ipairs(H.cards(G.jokers))do n=n+(v.sell_cost or 0)end;return n end
local function vouchers()local n=0;for _,v in pairs(G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
local function offer_all(source)local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q;q[#q+1]={set='Joker',n=1,negative=true,source=source,non_divine=true};H.feedback('Premio disponible')end
local function uid(s)if not s.uid then G.GAME.jfus_bian_serial=(G.GAME.jfus_bian_serial or 0)+1;s.uid='bian_'..G.GAME.jfus_bian_serial end;return s.uid end
local function lowest()local list={};for k,v in pairs(G.GAME.hands or {})do if v.visible~=false then list[#list+1]=k end end;table.sort(list,function(a,b)local x,y=G.GAME.hands[a].level or 1,G.GAME.hands[b].level or 1;return x==y and a<b or x<y end);local t={};for i=1,math.min(5,#list)do t[list[i]]=true end;return t end
local function add(id,name,desc,state,fn,passive)R[#R+1]={id='biancolleli_'..id,a='j_aij_biancolleli',b='j_aij_'..id,name=name,desc=desc,state=state,calculate=fn,passive=passive}end
-- 1
add("biancolleli","Simetría divina",{"Comienza otorgando +100 fichas y +100 Multi. Después de","cada mano jugada, aumenta ambas bonificaciones en una","cantidad equivalente al 1 % de la menor de sus dos","estadísticas base de puntuación: fichas o Multi de la mano","de póker. Cada jefe derrotado duplica las bonificaciones","acumuladas."},{x=100},function(s,c,card)
if after(c) then local h=stats(s,c);s.x=s.x+.01*math.min(h.chips or 0,h.mult or 0)end;if win(c)then s.x=s.x*2 end;if c.joker_main then return pair(s.x)end
end)
-- 2
add("bizco","Equilibrio oculto",{"Cada carta retenida en mano otorga +20 fichas y +20 Multi","durante la evaluación del Divino. Cada pareja de cartas","retenidas del mismo rango añade un factor de X2 Multi.","Cada 50 manos jugadas aumenta permanentemente en +5 ambas","bonificaciones individuales."},{n=0},function(s,c,card)
if after(c)then s.n=s.n+1 end;if c.joker_main then local r={};local n=0;for _,v in ipairs(H.cards(G.hand))do if not v.debuff then n=n+1;local k=rank(v);if k then r[k]=(r[k] or 0)+1 end end end;local p=0;for _,x in pairs(r)do p=p+math.floor(x/2)end;local a=n*(20+5*math.floor(s.n/50));return {chips=a,mult=a,xmult=H.times(1,2,p)}end
end)
-- 4
add("borra","Orden dentro del caos",{"Cada carta que puntúe, carta descartada, mano jugada o","consumible utilizado aumenta en +1 las fichas acumuladas.","Comprar o vender un comodín y derrotar una ciega aumenta","en +10 el Multi acumulado. El Divino otorga ambas","estadísticas y añade X0,1 Multi por cada 10 puntos","completos que tengan en común. Comienza con +10 fichas,","+10 Multi y X1."},{x=10,y=10},function(s,c,card)
if score(c)or disc(c)or before(c)or use(c)then s.x=s.x+1 end;if H.sold_joker(c)or (clean(c)and c.buying_card and H.center(c.card)and H.center(c.card).set=='Joker')or roundend(c)then s.y=s.y+10 end;if c.joker_main then return {chips=s.x,mult=s.y,xmult=1+.1*math.floor(math.min(s.x,s.y)/10)}end
end)
-- 5
add("bozo","Circo de la armonía",{"Al derrotar un jefe, crea 2 comodines Negativos","aleatorios. Cada comodín Negativo poseído otorga +100","fichas y +100 Multi. Cada jefe derrotado aumenta","permanentemente en +25 ambas aportaciones individuales."},{n=0},function(s,c,card)
if win(c)then s.n=s.n+1;jokers(2,'bian_bozo')end;if c.joker_main then return pair(#H.cards(G.jokers,H.is_negative)*(100+25*s.n))end
end)
-- 6
add("cairoli","Equilibrio de la renuncia",{"Cada ciega omitida aumenta permanentemente en +100 las","fichas y en +25 el Multi del Divino. Cada ciega derrotada","aumenta en +25 las fichas y en +100 el Multi. Otorga","además X0,5 Multi por cada pareja completa de una ciega","omitida y otra derrotada, comenzando en X1."},{a=0,b=0},function(s,c,card)
if skip(c)then s.a=s.a+1 end;if roundend(c)then s.b=s.b+1 end;if c.joker_main then return {chips=100*s.a+25*s.b,mult=25*s.a+100*s.b,xmult=1+.5*math.min(s.a,s.b)}end
end)
-- 7
add("colquhoun","Riqueza simétrica",{"Cada carta que puntúe otorga $2. Por cada $100 ganados","mediante esta habilidad, aumenta permanentemente en +50","las fichas, +50 el Multi y $1 la recompensa por","puntuación. Ambas bonificaciones de puntuación comienzan","en 0."},{n=0,x=2,b=0},function(s,c,card)
if score(c)then local amount=s.x;ticks(s,'n',amount,100,function()s.x=s.x+1;s.b=s.b+50 end);return {dollars=amount}end;if c.joker_main then return pair(s.b)end
end)
-- 8
add("coryat","Mercado equilibrado",{"Comienza otorgando +100 fichas y +100 Multi. Cada comodín","comprado aumenta ambas estadísticas en +25. Cada","consumible comprado las aumenta en +10. Cada 20 compras","válidas desbloquea una ranura adicional de tienda y cada","50 una ranura adicional de paquetes y vales."},{n=0,x=100},function(s,c,card)
if c.buying_card and clean(c)then local a=H.center(c.card);if a and (a.set=='Joker' or a.consumeable)then s.n=s.n+1;s.x=s.x+(a.set=='Joker' and 25 or 10)end end;if c.joker_main then return pair(s.x)end
end,function(s)return {shop_slots=math.floor(s.n/20),boosters=math.floor(s.n/50),vouchers=math.floor(s.n/50)}end)
-- 9
add("dacosta","Simetría bilateral",{"Cada comodín situado a la izquierda del Divino otorga +100","fichas y cada uno situado a la derecha otorga +100 Multi.","Por cada pareja completa de comodines a ambos lados,","aplica un factor de X3 Multi. Cada jefe derrotado aumenta","permanentemente ese factor en 0,5."},{x=3},function(s,c,card)
if win(c)then s.x=s.x+.5 end;if c.joker_main then local i,n=pos(card);return {chips=100*(i-1),mult=100*(n-i),xmult=H.times(1,s.x,math.min(i-1,n-i))}end
end)
-- 10
add("dicky","Armonía olvidada",{"Al terminar la ronda, todas las cartas que no fueron","robadas reciben +20 fichas y +20 Multi permanentes. Cada","100 cartas beneficiadas aumenta en +5 ambas bonificaciones","para las siguientes rondas."},{n=0,x=20},function(s,c,card)
if roundend(c)then local a=H.cards(G.playing_cards,function(v)return not H.was_drawn(v)end);local b=s.x;for _,v in ipairs(a)do H.buff_card(v,b,b,0)end;ticks(s,'n',#a,100,function()s.x=s.x+5 end)end
end)
-- 11
add("gonella","Intercambio perfecto",{"Vender un comodín sin edición otorga permanentemente +50","fichas y +50 Multi al Divino. Cada 5 ventas válidas","permite elegir un comodín nuevo con edición Negativa entre","uno Común, uno Poco Común y uno Raro. Los comodines","generados por esta habilidad no cuentan para futuras","ventas válidas."},{n=0,x=0},function(s,c,card)
if H.sold_joker(c)and not c.card.edition and not (c.card.ability and c.card.ability.jfus_bian_trade)then s.x=s.x+50;ticks(s,'n',1,5,function()if H.offer('Joker',{1,2,3},1,true,'Intercambio perfecto')then local q=G.GAME.jfus_choices;q[#q].origin='jfus_bian_trade'end end)end;if c.joker_main then return pair(s.x)end
end)
-- 12
add("hardy","Metal perfecto",{"Las cartas mejoradas que puntúen ganan permanentemente +10","fichas y +10 Multi individuales. Cada 25 puntuaciones de","cartas mejoradas aumenta permanentemente en +5 ambas","bonificaciones para futuras puntuaciones."},{n=0,x=10},function(s,c,card)
if score(c)and H.enhanced(c.other_card)then H.buff_card(c.other_card,s.x,s.x,0);ticks(s,'n',1,25,function()s.x=s.x+5 end)end
end)
-- 13
add("laurel","Naturaleza armónica",{"Cada carta mejorada presente en el mazo otorga +25 fichas","y +25 Multi al Divino. Cada tipo diferente de mejora","representado aporta además un factor de X1,5 Multi. Cada","20 puntuaciones de cartas mejoradas aumenta en 0,1 ese","factor individual."},{n=0},function(s,c,card)
if score(c)and H.enhanced(c.other_card)then s.n=s.n+1 end;if c.joker_main then local a=H.cards(G.playing_cards,H.enhanced);local n=25*#a;return {chips=n,mult=n,xmult=H.times(1,1.5+.1*math.floor(s.n/20),distinct(a,function(v)return H.center(v).key end))}end
end)
-- 14
add("marceau","Resonancia perfecta",{"Cada carta descartada almacena +25 fichas y cada carta","retenida en mano al puntuar aporta +25 Multi. Por cada","grupo completo de 5 cartas descartadas durante la ronda,","añade una reactivación a los efectos nativos de las cartas","retenidas, hasta 20 adicionales por carta. Las fichas","almacenadas se reinician después de jugar y el contador de","reactivaciones al terminar la ronda."},{n=0,x=0},function(s,c,card)
if start(c)then s.n=0;s.x=0 end;if disc(c)then s.n=s.n+1;s.x=s.x+25 end;if rep(c,G.hand)then local n=math.min(20,math.floor(s.n/5));if n>0 then return {repetitions=n}end end;if c.joker_main then return {chips=s.x,mult=25*#H.cards(G.hand,function(v)return not v.debuff end)}end;if after(c)then s.x=0 end;if roundend(c)then s.n=0 end
end)
-- 15
add("melpomene","Teatro de la simetría",{"Cada figura que puntúe otorga una cantidad de fichas y de","Multi equivalente a la suma de las fichas y el Multi base","de la mano de póker jugada. Cada 100 puntuaciones de","figuras aumenta permanentemente en un 25 % ambas","aportaciones de forma multiplicativa."},{n=0,x=1},function(s,c,card)
if score(c)and H.face(c.other_card)then local h=stats(s,c);local a=((h.chips or 0)+(h.mult or 0))*s.x;ticks(s,'n',1,100,function()s.x=s.x*1.25 end);return pair(a)end
end)
-- 16
add("pablillos","Armonía dorada",{"Cada ciega omitida genera 2 etiquetas estándar aleatorias.","Cada etiqueta estándar obtenida de fuentes externas","aumenta permanentemente en +25 las fichas y +25 el Multi","del Divino, comenzando ambas bonificaciones en 0."},{x=0},function(s,c,card)
if skip(c)then tags(2,'bian_pablillos')end;if external(c)then s.x=s.x+25 end;if c.joker_main then return pair(s.x)end
end)
-- 17
add("pengelding","Patrimonio perfecto",{"Cada carta retenida en mano otorga +10 fichas y +10 Multi","por cada $5 completos de valor de venta total de tus","comodines. Cada jefe derrotado aumenta permanentemente en","$10 el valor de venta del Divino."},{},function(s,c,card)
if win(c)then card.ability.extra_value=(card.ability.extra_value or 0)+10;if card.set_cost then card:set_cost()end end;if held(c)then return pair(10*math.floor(salevalue()/5))end
end)
-- 18
add("saluto","Colección de la armonía",{"Cada 20 manos jugadas permite elegir y crear un comodín","entre 3 opciones Raras aleatorias. Cada comodín Raro","poseído otorga +100 fichas y +100 Multi. Por cada 5","recompensas reclamadas, aumenta en +50 ambas aportaciones","individuales."},{n=0,claimed=0},function(s,c,card)
if after(c)then ticks(s,'n',1,20,function()if H.offer('Joker',{3,3,3},1,false,'Colección de la armonía')then local q=G.GAME.jfus_choices;q[#q].claim_owner=uid(s)end end)end;if s.uid then s.claimed=(G.GAME.jfus_bian_claims or {})[s.uid] or s.claimed end;if c.joker_main then return pair(#H.cards(G.jokers,function(v)return rarity(v)==3 end)*(100+50*math.floor(s.claimed/5)))end
end)
-- 19
add("servilius","Decreto del equilibrio",{"Al derrotar un jefe, genera 3 etiquetas estándar","aleatorias. Cada etiqueta estándar obtenida de fuentes","externas aumenta permanentemente en +50 las fichas y +50","el Multi del Divino. Cada 10 etiquetas válidas aumenta en","1 la cantidad generada por jefe, hasta 20."},{n=0,x=0},function(s,c,card)
if external(c)then s.n=s.n+1;s.x=s.x+50 end;if win(c)then tags(math.min(20,3+math.floor(s.n/10)),'bian_servilius')end;if c.joker_main then return pair(s.x)end
end)
-- 20
add("sommers","Conocimiento absoluto",{"Cada mano de póker jugada sube 1 nivel después de puntuar.","El Divino otorga +10 fichas y +10 Multi por cada nivel de","la mano jugada. Cada 50 manos jugadas aumenta","permanentemente en 1 los niveles obtenidos al jugar y en","+5 ambas aportaciones por nivel."},{n=0},function(s,c,card)
if c.joker_main then return pair((10+5*math.floor(s.n/50))*(stats(s,c).level or 1))end;if after(c)then H.level(c.scoring_name,1+math.floor(s.n/50),card);s.n=s.n+1 end
end)
-- 21
add("thalia","Perfección individual",{"Si el primer descarte de la ronda contiene exactamente una","carta, esta recibe +50 fichas, +50 Multi y una","reactivación permanente. Cada 5 activaciones exitosas","duplica las futuras bonificaciones de fichas y Multi y","aumenta en 1 las reactivaciones otorgadas."},{n=0,x=50,reps=1,used=false},function(s,c,card)
if start(c)then s.used=false end;if disc(c)and not s.used then s.used=true;if #(c.full_hand or {})==1 then H.buff_card(c.other_card,s.x,s.x,s.reps);ticks(s,'n',1,5,function()s.x=s.x*2;s.reps=s.reps+1 end)end end
end)
-- 22
add("wamba","Diversidad perfecta",{"Cada 20 manos de póker jugadas que sean diferentes de la","inmediatamente anterior permite elegir un comodín Negativo","entre 5 opciones: 2 Comunes, 2 Poco Comunes y 1 Raro. Cada","rareza diferente representada entre tus comodines otorga","un factor de X3 Multi."},{n=0},function(s,c,card)
if after(c)and c.scoring_name then if s.last and s.last~=c.scoring_name then ticks(s,'n',1,20,function()H.offer('Joker',{1,1,2,2,3},1,true,'Diversidad perfecta')end)end;s.last=c.scoring_name end;if c.joker_main then return {xmult=H.times(1,3,distinct(H.cards(G.jokers),rarity))}end
end)
-- 23
add("xinmo","Dimensiones paralelas",{"Comienza otorgando +2 espacios de comodín y +2 al tamaño","de mano. Cada 50 manos jugadas aumenta en 1 ambos valores.","Cada espacio de comodín disponible y cada unidad de tamaño","de mano máximo otorgan +25 fichas y +25 Multi al Divino."},{n=0},function(s,c,card)
if after(c)then s.n=s.n+1 end;if c.joker_main then return pair(25*(H.empty_slots()+(G.hand.config.card_limit or 0)))end
end,function(s)local n=2+math.floor(s.n/50);return {joker_slots=n,hand_size=n}end)
-- 24
add("bebe","Tiempo equilibrado",{"Otorga +4 manos por ronda. Cada mano disponible sin","utilizar otorga +100 fichas y cada mano utilizada durante","la ronda otorga +100 Multi. Cada jefe derrotado aumenta","permanentemente en +50 ambas aportaciones."},{x=100,used=0},function(s,c,card)
if start(c)then s.used=0 end;if before(c)then s.used=s.used+1 end;if win(c)then s.x=s.x+50 end;if c.joker_main then return {chips=s.x*(round().hands_left or 0),mult=s.x*s.used}end
end,function()return {hands=4}end)
-- 25
add("dongtong","Simetría descontrolada",{"Comienza otorgando +100 fichas, +100 Multi y X2 Multi.","Cada 10 manos jugadas duplica ambas bonificaciones","aditivas y aumenta en X0,5 el multiplicador. Los jefes","requieren el doble de puntos mientras poseas este Divino."},{n=0,x=100,y=2},function(s,c,card)
if after(c)then ticks(s,'n',1,10,function()s.x=s.x*2;s.y=s.y+.5 end)end;if start(c)then H.scale_boss(2)end;if c.joker_main then return {chips=s.x,mult=s.x,xmult=s.y}end
end)
-- 26
add("killigrew","Contrato de igualdad",{"Cada vale poseído otorga +100 fichas y +100 Multi. Cada 5","vales diferentes añade un factor de X5 Multi. Cada jefe","derrotado aumenta permanentemente en +25 las aportaciones","de fichas y Multi por vale."},{x=100},function(s,c,card)
if win(c)then s.x=s.x+25 end;if c.joker_main then local n=vouchers();return {chips=s.x*n,mult=s.x*n,xmult=H.times(1,5,math.floor(n/5))}end
end)
-- 27
add("lavatch","Equilibrio elemental",{"Selecciona un palo aleatorio al comenzar cada ronda. Las","cartas de ese palo otorgan +25 fichas y +25 Multi","individualmente al puntuar. Cada puntuación aumenta en +2","ambas aportaciones de su palo. Los cuatro palos mantienen","progresiones independientes."},{suits={},suit="Hearts"},function(s,c,card)
if start(c)then s.suit=H.pick({'Clubs','Diamonds','Hearts','Spades'},1,'bian_lavatch')[1]end;if score(c)and suit(c.other_card)==s.suit then local x=s.suits[s.suit] or 25;s.suits[s.suit]=x+2;return pair(x)end
end)
-- 28
add("martellino","Deseo de perfección",{"Cada vez que juegas las 5 manos de póker disponibles de","menor nivel, sin repetir ninguna antes de completar el","conjunto, obtienes una carga de deseo. Cada carga permite","elegir y crear cualquier comodín no Divino desbloqueado de","tu colección con edición Negativa. Al completar el","conjunto, se reinicia el registro y se seleccionan las","cinco manos de menor nivel en ese momento."},{target={},seen={}},function(s,c,card)
if before(c)and count(s.target)==0 then s.target=lowest()end;if after(c)and c.scoring_name then if count(s.target)==0 then s.target=lowest()end;local k=c.scoring_name;if s.target[k]then if s.seen[k]then s.seen={}end;s.seen[k]=true;if count(s.target)==5 and count(s.seen)==5 then offer_all('Deseo de perfección');s.target=lowest();s.seen={}end end end
end)
-- 29
add("nai_teh","Expansión simétrica",{"Al derrotar un jefe, obtiene permanentemente +1 al tamaño","de mano. Cada carta retenida en mano al puntuar otorga +25","fichas y +25 Multi. Cada jefe derrotado aumenta en +10","ambas aportaciones individuales."},{n=0},function(s,c,card)
if win(c)then s.n=s.n+1 end;if held(c)then return pair(25+10*s.n)end
end,function(s)return {hand_size=s.n}end)
-- 30
add("pace","Igualdad comercial",{"Todos los comodines no legendarios cuestan $4 mientras","poseas este Divino. Cada vez que poseas simultáneamente un","nuevo umbral de comodines Comunes, Poco Comunes y Raros en","cantidades iguales o superiores a dicho umbral, permite","elegir gratuitamente un comodín entre esas tres rarezas.","Cada umbral recompensa una sola vez. Cada comodín de esas","rarezas que poseas otorga +50 fichas y +50 Multi."},{n=0},function(s,c,card)
if clean(c) and (c.joker_main or c.buying_card or c.setting_blind or c.ending_shop or c.after or c.selling_card)then local t={0,0,0};for _,v in ipairs(H.cards(G.jokers))do local r=rarity(v);if type(r)=='number' and r>=1 and r<=3 then t[r]=t[r]+1 end end;local n=math.min(t[1],t[2],t[3]);while s.n<n do s.n=s.n+1;H.offer('Joker',{1,2,3},1,false,'Igualdad comercial')end;if c.joker_main then return pair(50*(t[1]+t[2]+t[3]))end end
end,function()return {shop_nonlegend_price=4}end)
-- 31
add("thomazina","Secuencia perfecta",{"Las cartas numeradas que puntúen reciben una bonificación","individual de fichas y Multi que comienza en +2 para ambas","estadísticas. Cada puntuación de una carta numerada","aumenta ambas bonificaciones acumuladas en una cantidad","equivalente a su valor numérico."},{x=2},function(s,c,card)
if score(c)then local n=number(c.other_card);if n then local x=s.x;s.x=s.x+n;return pair(x)end end
end)
-- 32
add("touchstone","Horizonte armónico",{"Otorga +4 al tamaño de mano. Cada rango diferente","representado entre las cartas retenidas durante la","puntuación otorga +50 fichas. Cada palo diferente","representado entre ellas otorga +50 Multi. Cada 25 manos","jugadas aumenta permanentemente en +10 ambas aportaciones."},{n=0},function(s,c,card)
if after(c)then s.n=s.n+1 end;if c.joker_main then local x=50+10*math.floor(s.n/25);return {chips=x*distinct(H.cards(G.hand),rank),mult=x*distinct(H.cards(G.hand),suit)}end
end,function()return {hand_size=4}end)
-- 33
add("zerco","Simetría del vacío",{"La primera carta que puntúe en cada ronda recibe +50","fichas y +50 Multi permanentes. Si ya fue beneficiada","anteriormente por esta habilidad, recibe también una","reactivación permanente adicional. Cada jefe derrotado","aumenta en +25 ambas bonificaciones futuras."},{x=50,used=false},function(s,c,card)
if start(c)then s.used=false end;if score(c)and not s.used then s.used=true;local v=c.other_card;local old=v.ability and v.ability.jfus_bian_void;H.buff_card(v,s.x,s.x,old and 1 or 0);if v.ability then v.ability.jfus_bian_void=true end end;if win(c)then s.x=s.x+25 end
end)
-- 34
add("angoulevent","Resonancia infinita",{"Reactiva todas las cartas que puntúan 2 veces adicionales.","Cada puntuación otorga +10 fichas y +10 Multi. Cada 100","puntuaciones aumenta permanentemente en +5 ambas","bonificaciones y cada 500 añade una reactivación","adicional, hasta un máximo de 20 por carta."},{n=0},function(s,c,card)
if score(c)then local x=10+5*math.floor(s.n/100);s.n=s.n+1;return pair(x)end;if rep(c,G.play)then return {repetitions=math.min(20,2+math.floor(s.n/500))}end
end)
-- 35
add("archy","Prosperidad absoluta",{"Al salir de la tienda, obtienes $20. Por cada $100","completos que poseas al comenzar una mano, el Divino","otorga +100 fichas y +100 Multi. Cada jefe derrotado","aumenta permanentemente en $10 la recompensa por salida de","tienda."},{n=0,cash=0},function(s,c,card)
if before(c)then s.cash=math.max(0,G.GAME.dollars or 0)end;if win(c)then s.n=s.n+1 end;if clean(c)and c.ending_shop then H.money(20+10*s.n)end;if c.joker_main then return pair(100*math.floor(s.cash/100))end
end)
-- 36
add("bluet","Armonía espectral",{"Al seleccionar una ciega, crea una Espectral Negativa","aleatoria. Cada Espectral utilizada aumenta","permanentemente en +100 las fichas y +100 el Multi del","Divino. Cada 10 Espectrales utilizadas aumenta en 1 la","cantidad generada por ciega, hasta 10. Las Espectrales","generadas por este Divino no alimentan el contador de","generación, pero sí aumentan sus bonificaciones de","puntuación."},{n=0,x=0},function(s,c,card)
if start(c)then H.random_spawn('Spectral',math.min(10,1+math.floor(s.n/10)),true,'bian_bluet',nil,'jfus_bian_bluet')end;if spec(c)then s.x=s.x+100;if not (c.consumeable.ability and c.consumeable.ability.jfus_bian_bluet)then s.n=s.n+1 end end;if c.joker_main then return pair(s.x)end
end)
-- 37
add("dor","Perfección terminal",{"Comienza otorgando +20 fichas y +20 Multi. Cada mano","jugada aumenta permanentemente ambas estadísticas en +2.","En la última mano disponible de la ronda, eleva el Multi a","^1,03, aumentando el exponente en 0,005 por cada mano","utilizada anteriormente durante esa ronda."},{x=20},function(s,c,card)
if after(c)then s.x=s.x+2 end;if c.joker_main then return pair(s.x)end;if c.final_scoring_step and round().hands_left==0 then return H.exponent(1.03+.005*(round().hands_played or 0))end
end)
-- 38
add("eulenspiegel","Equilibrio temporal",{"Comienza otorgando +40 fichas y +40 Multi. Cada jefe","derrotado reduce permanentemente un 5 % los puntos","requeridos por futuros jefes, de forma multiplicativa,","pero reduce ambas bonificaciones acumuladas un 20 %. Cada","ciega pequeña o grande derrotada aumenta ambas","estadísticas un 10 % de forma multiplicativa."},{x=40,n=0},function(s,c,card)
if start(c)then H.scale_boss(.95^s.n)end;if win(c)then s.n=s.n+1;s.x=s.x*.8 elseif roundend(c)then s.x=s.x*1.1 end;if c.joker_main then return pair(s.x)end
end)
-- 39
add("fantasio","Armonía universal",{"Cada palo original diferente representado entre las cartas","que puntúan otorga +100 fichas y +100 Multi. Si están","representados los cuatro palos, aplica también X5 Multi.","Cada mano que cumpla esta condición aumenta","permanentemente en 0,25 ese multiplicador."},{x=5},function(s,c,card)
if c.joker_main then local n=distinct(c.scoring_hand,suit);return {chips=100*n,mult=100*n,xmult=n==4 and s.x or 1}end;if after(c)and distinct(c.scoring_hand,suit)==4 then s.x=s.x+.25 end
end)
-- 40
add("fortunato","Simetría mineral",{"Las cartas jugadas que no puntúen se convierten en cartas","de Piedra después de resolver la mano. Cada Piedra que","puntúe recibe permanentemente +20 fichas y +20 Multi. Cada","20 puntuaciones de Piedras aumenta en +10 ambas","bonificaciones futuras."},{n=0,x=20},function(s,c,card)
if after(c)and c.scoring_hand and c.full_hand and G.P_CENTERS.m_stone then local t={};for _,v in ipairs(c.scoring_hand)do t[v]=true end;for _,v in ipairs(c.full_hand)do if not t[v]and v.set_ability then v:set_ability(G.P_CENTERS.m_stone)end end end;if score(c)and H.stone(c.other_card)then H.buff_card(c.other_card,s.x,s.x,0);ticks(s,'n',1,20,function()s.x=s.x+10 end)end
end)
-- 41
add("guillaume","Perfección solitaria",{"Cada espacio de comodín vacío otorga +15 fichas y +15","Multi. Al derrotar un jefe con menos de 5 comodines,","cada 3 victorias así obtiene +1 espacio. Cada victoria aumenta en","+5 ambas aportaciones por espacio vacío."},{n=0},function(s,c,card)
if win(c)and #H.cards(G.jokers)<5 then s.n=s.n+1 end;if c.joker_main then return pair(H.empty_slots()*(15+5*s.n))end
end,function(s)return {joker_slots=math.floor(s.n/3)}end)
-- 42
add("komar","Unidad perfecta",{"Cada carta que puntúe otorga una cantidad de fichas y de","Multi equivalente a las fichas base combinadas de todas","las demás cartas jugadas. Cada 100 puntuaciones aumenta","permanentemente en un 25 % ambas aportaciones de forma","multiplicativa."},{n=0,x=1},function(s,c,card)
if score(c)then local a=0;for _,v in ipairs(c.full_hand or G.play.cards or {})do if v~=c.other_card then a=a+base(v)end end;local x=a*s.x;ticks(s,'n',1,100,function()s.x=s.x*1.25 end);return pair(x)end
end)
-- 43
add("nedda","Reina de la armonía",{"Cada Reina retenida en mano otorga +50 fichas, +50 Multi y","X2 Multi. Cada 10 manos jugadas teniendo al menos una","Reina retenida aumenta permanentemente en +25 las dos","bonificaciones aditivas y en 0,25 su multiplicador","individual."},{n=0},function(s,c,card)
if held(c)and H.queen(c.other_card)then local b=math.floor(s.n/10);return {chips=50+25*b,mult=50+25*b,xmult=2+.25*b}end;if after(c)and #H.cards(G.hand,H.queen)>0 then s.n=s.n+1 end
end)
-- 44
add("nichola","Reina perfecta",{"Al comenzar cada ronda, todas las Reinas existentes en el","mazo reciben +25 fichas y +25 Multi permanentes. Si todas","las Reinas existentes han puntuado al menos una vez","durante la ronda, reciben además una reactivación","permanente al finalizarla. Debe existir al menos una Reina","para activar esta recompensa."},{seen={}},function(s,c,card)
if start(c)then s.seen={};H.buff_deck(H.queen,25,25,0)end;if score(c)and H.queen(c.other_card)then local v=c.other_card;local id=v.playing_card or v.ID;if id then s.seen[tostring(id)]=true end end;if roundend(c)then local a=H.cards(G.playing_cards,H.queen);if #a>0 then local ok=true;for _,v in ipairs(a)do local id=v.playing_card or v.ID;if not id or not s.seen[tostring(id)]then ok=false;break end end;if ok then for _,v in ipairs(a)do H.buff_card(v,0,0,1)end end end end
end)
-- 45
add("pellesini","Equilibrio de las almas",{"Destruir un comodín no Divino almacena una carga","correspondiente a su rareza y concede +100 fichas y +100","Multi permanentes al Divino. Al derrotar un jefe, consume","hasta 3 cargas para generar comodines aleatorios nuevos de","las rarezas correspondientes con edición Negativa,","priorizando las rarezas más altas. Los comodines generados","no activan esta habilidad al destruirse."},{x=0,credits={}},function(s,c,card)
if c.joker_type_destroyed and not c.selling_card then local n=#s.credits;H.store_rarity(s,c);if #s.credits>n then s.x=s.x+100 end end;if win(c)then local function r(v)return tonumber(v)or ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[v]or 0 end;table.sort(s.credits,function(a,b)return r(a)>r(b)end);H.consume_rarity(s,3,'bian_pellesini')end;if c.joker_main then return pair(s.x)end
end)
-- 46
add("pipine","Orden del abandono",{"Otorga +5 descartes por ronda. Cada carta descartada","almacena +25 fichas y +25 Multi para la siguiente mano.","Cada 50 cartas descartadas aumenta permanentemente en +5","ambas aportaciones y obtiene un descarte inicial","adicional. Las bonificaciones almacenadas se consumen","después de jugar una mano."},{n=0,x=0},function(s,c,card)
if disc(c)then s.x=s.x+25+5*math.floor(s.n/50);s.n=s.n+1 end;if c.joker_main then return pair(s.x)end;if after(c)then s.x=0 end
end,function(s)return {discards=5+math.floor(s.n/50)}end)
-- 47
add("pompey","Jerarquía perfecta",{"Cada comodín situado a la derecha, incluido este Divino,","aporta un factor de X2 fichas. Cada comodín situado a la","izquierda, incluido el Divino, aporta un factor de X2","Multi. Cada jefe derrotado aumenta permanentemente ambos","factores individuales en 0,25."},{x=2},function(s,c,card)
if win(c)then s.x=s.x+.25 end;if c.joker_main then local i,n=pos(card);return {xchips=H.times(1,s.x,n-i+1),xmult=H.times(1,s.x,i)}end
end)
-- 48
add("silvio","Unión de las coronas",{"Cada Reina retenida en mano añade una reactivación a todos","los Reyes que puntúen, hasta 20 adicionales por Rey. Cada","puntuación de un Rey otorga +25 fichas y +25 Multi","permanentes a todas las Reinas existentes. Cada 50","puntuaciones de Reyes aumenta en +10 ambas bonificaciones","futuras."},{n=0},function(s,c,card)
if rep(c,G.play)and rank(c.other_card)==13 then local n=math.min(20,#H.cards(G.hand,H.queen));if n>0 then return {repetitions=n}end end;if score(c)and rank(c.other_card)==13 then local n=25+10*math.floor(s.n/50);H.buff_deck(H.queen,n,n,0);s.n=s.n+1 end
end)
-- 49
add("taillefer","Perfección efímera",{"Comienza otorgando +30 fichas y +30 Multi. Cada mano","jugada aumenta ambas estadísticas un 3 % de forma","multiplicativa. Se autodestruye después de derrotar 4","jefes. Antes de desaparecer, concede a todas las cartas","del mazo el 1 % de ambas bonificaciones acumuladas como","fichas y Multi permanentes."},{x=30,left=4},function(s,c,card)
if after(c)then s.x=s.x*1.03 end;if win(c)then s.left=s.left-1;if s.left==0 then H.buff_deck(nil,s.x*.01,s.x*.01,0);H.destroy({card})end end;if c.joker_main then return pair(s.x)end
end)
-- 50
add("talhak","Ritual de la perfección",{"Al derrotar un jefe, permite elegir y crear una Espectral","no secreta con edición Negativa. Cada Espectral utilizada","aumenta permanentemente en +100 las fichas y +100 el Multi","del Divino. Cada 10 Espectrales utilizadas añade un factor","acumulativo de X2 Multi."},{n=0},function(s,c,card)
if win(c)then H.queue_choice('Spectral',1,true,'Ritual de la perfección')end;if spec(c)then s.n=s.n+1 end;if c.joker_main then return {chips=100*s.n,mult=100*s.n,xmult=H.times(1,2,math.floor(s.n/10))}end
end)
-- 51
add("tarlton","Memoria simétrica",{"Durante la evaluación del Divino, otorga fichas","adicionales equivalentes al 50 % de las fichas totales de","la mano anterior de la ronda y Multi adicional equivalente","al 50 % de su Multi total. Cada 20 manos jugadas aumenta","permanentemente ambas proporciones en 10 puntos","porcentuales. No se activa en la primera mano de cada","ronda."},{n=0,ch=0,m=0},function(s,c,card)
if start(c)then s.ch=0;s.m=0 end;if c.joker_main then local x=.5+.1*math.floor(s.n/20);return {chips=s.ch*x,mult=s.m*x}end;if c.final_scoring_step and clean(c)and hand_chips and mult then s.ch=hand_chips;s.m=mult end;if after(c)then s.n=s.n+1 end
end)
-- 52
add("toto","Duplicación perfecta",{"Cada etiqueta estándar obtenida de una fuente externa,","excepto la Doble, genera 2 copias adicionales y aumenta","permanentemente en +25 las fichas y +25 el Multi del","Divino. Cada 10 etiquetas válidas duplica ambas","bonificaciones acumuladas. Las etiquetas duplicadas por","Joker Fusion no activan ninguno de estos efectos."},{n=0,x=0},function(s,c,card)
if external(c)then H.duplicate_tag(c,2);s.x=s.x+25;ticks(s,'n',1,10,function()s.x=s.x*2 end)end;if c.joker_main then return pair(s.x)end
end)
-- 53
add("you_zhan","Simetría primordial",{"Cada comodín sin edición otorga +100 fichas, +100 Multi y","un factor de X2 Multi. Cada jefe derrotado poseyendo","exclusivamente comodines sin edición aumenta","permanentemente en +50 ambas aportaciones aditivas y en","0,25 el factor multiplicativo individual."},{n=0},function(s,c,card)
if win(c)and #H.cards(G.jokers,function(v)return v.edition~=nil end)==0 then s.n=s.n+1 end;if c.other_joker and H.active(c.other_joker)and not c.other_joker.edition then local x=100+50*s.n;return {chips=x,mult=x,xmult=2+.25*s.n}end
end)
return R
end
