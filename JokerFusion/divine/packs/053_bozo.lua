return function(H)
local R={}
local function clean(c)return H.clean_event(c)end
local function after(c)return clean(c) and c.after end
local function win(c)return clean(c) and H.boss_win(c)end
local function won(c)return clean(c) and H.round_end(c)end
local function start(c)return clean(c) and c.setting_blind end
local function disc(c)return clean(c) and H.discard(c) end
local function rank(p)return p and not H.stone(p) and H.rank(p)end
local function queen(p)return rank(p)==12 end
local function king(p)return rank(p)==13 end
local function num(p)local r=rank(p);return r and r>=2 and r<=10 and r end
local function count(a,f)return #H.cards(a,f)end
local function neg(p)return H.is_negative(p)end
local function negatives()return count(G.jokers,neg)end
local function external_neg()return count(G.jokers,function(p)return neg(p) and not(p.ability and p.ability.jfus_bozo_spawn)end)end
local function held(f)return count(G.hand,function(p)return not p.debuff and (not f or f(p))end)end
local function scored(c,f)local n,seen=0,{};for _,p in ipairs(c.scoring_hand or {})do if not seen[p] and not p.debuff and (not f or f(p)) then seen[p]=true;n=n+1 end end;return n end
local function vouchers()local n=0;for _,v in pairs(G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
local function rarity(d)local r=d and d.rarity;return ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r]or r end
local function eligible(d,r)local k=rarity(d);return not d.jfus_divine and not d.no_pool_flag and not d.no_doe and not d.demo and (r and k==r or not r and (k==1 or k==2))end
local function spawn(s,r)local pool=H.pool('Joker',function(d)return eligible(d,r)end);local k=H.pick(pool,1,'bozo_'..s.title)[1];return k and H.spawn('Joker',k,true,'jfus_bozo_spawn')end
local function tick(s,k,n,step,fn) s[k]=(s[k]or 0)+n;while s[k]>=step do if fn and fn()==false then break end;s[k]=s[k]-step end end
local function prize(s,k,n,step,r)tick(s,k,n,step,function()return not not spawn(s,r)end)end
local function used(c,set)local d=H.center(c.consumeable);return clean(c) and c.using_consumeable and d and d.set==set end
local function ext(c)local t=c.tag_added;local d=type(t)=='table'and G.P_TAGS and G.P_TAGS[t.key];if not clean(c)or not d or d.mod or t.key=='tag_double'then return false end;for k,v in pairs(t)do if type(k)=='string'and k:match('^jfus_')and v then return false end end;return true end
local function source(c)local p=c.card;local d=H.center(p);return p and d and d.set=='Joker'and not d.jfus_divine and not(p.ability and (p.ability.jfus_bozo_spawn or p.ability.jfus_np_rarity_spawn or p.ability.jfus_rarity_spawn))end
local function sale(c)return clean(c)and c.selling_card and source(c)end
local function destroyed(c)return clean(c)and c.joker_type_destroyed and not c.selling_card and source(c)end
local function count_right(card)local n,found=0,false;for _,p in ipairs(H.cards(G.jokers))do if p==card then found=true end;if found and neg(p)then n=n+1 end end;return n end
local function wealth()local n=0;for _,p in ipairs(H.cards(G.jokers,function(v)return not(v.ability and v.ability.jfus_bozo_spawn)end))do n=n+math.max(0,p.sell_cost or 0)end;return n end
local function suitn(c)local t,n={},0;for _,p in ipairs(c.scoring_hand or {})do local k=p.base and p.base.suit;if k and not p.debuff and not H.stone(p)and not t[k]then t[k]=true;n=n+1 end end;return n end
local function row(l,f,col,pre,suf)return {label=l,fn=f,colour=col or 'attention',prefix=pre,suffix=suf}end
local function field(k)return function(s)return s[k]end end
local function prog(k,step,l)return row(l or 'Avance Bozo',function(s)return '('..(s[k]or 0)..'/'..step..')'end,'inactive')end
local function xr(f,l)return row(l or 'XMulti Bozo',f,'mult','X')end
local function chips(f,l)return row(l or 'Fichas Bozo',f,'chips','+')end
local function money(f,l)return row(l or 'Dinero Bozo',f,'money','$')end
local function mx(f)return function(s,c,card)if c.joker_main then return {xmult=f(s,card)}end end end
local function mc(f)return function(s,c,card)if c.joker_main then return {chips=f(s,card)}end end end
local function individual(f,fn)return function(s,c,card)if H.played(c)and f(c.other_card)then return fn(s,c,card)end end end
local function rep(area,f,n)return function(s,c,card)if c.repetition and c.cardarea==area()and c.other_card and not c.other_card.debuff and f(c.other_card)then local v=n(s,card);if v>0 then return {repetitions=v}end end end end
local function add(k,name,text,state,event,score,live,passive,reward,eternal)
 local lines={};for line in (text..'|'):gmatch('(.-)|')do lines[#lines+1]=line end;state.title=name
 R[#R+1]={id='bozo_'..k,a='j_aij_bozo',b='j_aij_'..k,name=name,desc=lines,state=state,calculate=function(s,c,card)local e=score and score(s,c,card);if clean(c)and event then event(s,c,card)end;return e end,copy_score=score,copy_reward=reward,live=live or {},passive=passive,eternal_compat=eternal~=false}
end
local N='crea 1 comodín Común o Poco Común aleatorio, Negativo.'
local X='{X:mult,C:white}@XMulti Bozo@{} Multi.'
local P=' {C:inactive}@Avance Bozo@{}'
local function normal(s)return spawn(s)end
local function offer(s,types) if not H.offer('Joker',types,1,true,s.title)then return false end;G.GAME.jfus_choices[#G.GAME.jfus_choices].origin='jfus_bozo_spawn';return true end
local function base(s)return s.x end
local function linear(v)return function()return 1+v*negatives()end end
local function each_boss(s,c)if win(c)then normal(s);normal(s)end end
local function count_event(pred,step,r)return function(s,c)if pred(c)then prize(s,'n',1,step,r)end end end
local function cards_event(filter,step,r)return function(s,c)if after(c)then prize(s,'n',scored(c,filter),step,r)end end end
-- Each ordinary prize is deliberately limited to Common/Uncommon, unless explicitly Rare.
add('bozo','Bozo²','Al derrotar un jefe crea 2 comodines aleatorios Comunes o Poco Comunes, Negativos.||Cada 4 jefes derrotados crea además 1 Raro aleatorio Negativo.'..P,{n=0},function(s,c)if win(c)then each_boss(s,c);prize(s,'n',1,4,3)end end,nil,{prog('n',4)},nil,each_boss)
local ar=function()return math.min(3,math.floor(negatives()/4))end
add('angoulevent','Bozolevent','Reactiva cada carta que anote 1 vez por cada 4 comodines Negativos (máx. 3). Actualmente: @Reactivaciones Bozo@.||Cada 150 cartas que anoten (sin contar reactivaciones), '..N..P,{n=0},cards_event(nil,150),rep(function()return G.play end,function()return true end,ar),{row('Reactivaciones Bozo',ar),prog('n',150)})
local ax=linear(.15)
local function arch(s,c)if clean(c)and c.ending_shop then H.money(3+math.min(7,external_neg()))end end
add('archy','Bozarchy','Al salir de la tienda gana {C:money}@Dinero Bozo@{} ($3 más $1 por Negativo no creado por estas fusiones, máx. $10).||'..X..' Aumenta en 0,15 por Negativo que poseas.||Cada 12 salidas de tienda, '..N..P,{n=0},function(s,c)arch(s,c);if c.ending_shop then prize(s,'n',1,12)end end,mx(ax),{money(function()return 3+math.min(7,external_neg())end),xr(ax),prog('n',12)},nil,arch)
local bx=linear(.12)
add('bebe','Bozébé','{C:blue}+1 mano{} por ronda.||'..X..' Aumenta en 0,12 por Negativo que poseas.||Cada 20 manos sobrantes al ganar ciegas, '..N..P,{n=0},function(s,c)if won(c)then prize(s,'n',math.max(0,(G.GAME.current_round or {}).hands_left or 0),20)end end,mx(bx),{xr(bx),prog('n',20)},function()return {hands=1}end)
local function blue(s,c)if win(c)then H.random_spawn('Spectral',1,true,'bozobluet',nil,'jfus_bozo_spectral')end end
add('bluet','Bozobluet','Al derrotar un jefe crea 1 Espectral Negativa aleatoria.||Cada 15 Espectrales utilizadas que no provengan de esta fusión, '..N..P,{n=0},function(s,c)blue(s,c);if used(c,'Spectral')and not(c.consumeable.ability and c.consumeable.ability.jfus_bozo_spectral)then prize(s,'n',1,15)end end,nil,{prog('n',15)},nil,blue)
add('cairoli','Bozairoli',X..'||Cada ciega omitida aumenta el XMulti en 0,4. Cada 6 ciegas omitidas, '..N..P,{x=1,n=0},function(s,c)if c.skip_blind then s.x=s.x+.4;prize(s,'n',1,6)end end,mx(base),{xr(base),prog('n',6)})
local function col(s,c)if H.played(c)and H.face(c.other_card)then return {dollars=1}end end
add('colquhoun','Bozohoun','Cada figura que anote otorga {C:money}$1{}.||Cada 150 figuras que anoten (sin contar reactivaciones), '..N..P,{n=0},cards_event(H.face,150),col,{prog('n',150)})
local function shopbonus(s)return {shop_slots=s.slots}end
add('coryat','Bozoryat','{C:attention}+@Espacios Bozo@ espacios de tienda{}.||Cada 20 comodines no Divinos comprados (excepto los generados por estas fusiones o cargas de rareza), '..N..' y añade 1 espacio de tienda (máx. 4 adicionales).'..P,{n=0,slots=1},function(s,c)if c.buying_card and source(c)then tick(s,'n',1,20,function()if not spawn(s)then return false end;s.slots=math.min(4,s.slots+1)end)end end,nil,{row('Espacios Bozo',field('slots')),prog('n',20)},shopbonus)
local function adjacent_neg(card)local n=0;for _,p in ipairs(H.adjacent(card))do if neg(p)then n=n+1 end end;return n end
local dx=function(s,card)return 1+.75*adjacent_neg(card)end
add('dacosta','Bozacosta',X..' Aumenta en 0,75 por cada vecino Negativo.||Cada 50 manos jugadas con 2 vecinos Negativos, '..N..P,{n=0},function(s,c,card)if after(c)and adjacent_neg(card)==2 then prize(s,'n',1,50)end end,mx(dx),{xr(dx),prog('n',50)})
local function undrawn()return count(G.playing_cards,function(p)return not H.was_drawn(p)end)end
local dc=function(s)return s.ch end
add('dicky','Bozicky','Otorga {C:chips}@Fichas Bozo@{} fichas.||Al ganar una ciega obtiene +1 ficha por carta del mazo que no hayas robado en esa ronda. Cada 300 cartas sin robar, '..N..P,{n=0,ch=0},function(s,c)if won(c)then local n=undrawn();s.ch=s.ch+n;prize(s,'n',n,300)end end,mc(dc),{chips(dc),prog('n',300)})
local ex=function(s)return s.e end
add('dor','Bozod’or','Eleva el Multi final a {X:mult,C:white}@Exponente Bozo@{}.||Cada 5 jefes derrotados aumenta el exponente en 0,01 y '..N..P,{n=0,e=1.01},function(s,c)if win(c)then tick(s,'n',1,5,function()if not spawn(s)then return false end;s.e=s.e+.01 end)end end,function(s,c)if c.final_scoring_step then return H.exponent(s.e)end end,{row('Exponente Bozo',ex,'mult','^'),prog('n',5)})
add('eulenspiegel','Bozenspiegel',X..'||Cada mano jugada aumenta el XMulti en 0,05. Al derrotar un jefe, reduce el XMulti un 10% (mín. X1). Cada 3 jefes, '..N..P,{x=2,n=0},function(s,c)if after(c)then s.x=s.x+.05 end;if win(c)then s.x=math.max(1,s.x*.9);prize(s,'n',1,3)end end,mx(base),{xr(base),prog('n',3)})
local function fan(s,c)if c.joker_main then return {xmult=1+.15*suitn(c)}end end
add('fantasio','Bozasio','Aumenta el XMulti de X1 en 0,15 por cada palo distinto que anote. Última mano: {X:mult,C:white}@XMulti Bozo@{}.||Cada 20 manos con los 4 palos anotando, '..N..P,{n=0,x=1},function(s,c)if after(c)then s.x=1+.15*suitn(c);if suitn(c)>=4 then prize(s,'n',1,20)end end end,fan,{xr(base),prog('n',20)})
local fx=function()return 25+10*negatives()end
add('fortunato','Bozunato','Cada Piedra que anote otorga {C:chips}@Fichas Bozo@{} fichas (25 más 10 por Negativo).||Cada 100 Piedras que anoten (sin contar reactivaciones), '..N..P,{n=0},cards_event(H.stone,100),individual(H.stone,function()return {chips=fx()}end),{chips(fx),prog('n',100)})
add('gonnella','Bozella',X..'||Cada comodín no Divino sin edición vendido (excepto los generados por estas fusiones o cargas de rareza) aumenta el XMulti en 0,15. Cada 12 ventas así, '..N..P,{x=1,n=0},function(s,c)if sale(c)and not c.card.edition then s.x=s.x+.15;prize(s,'n',1,12)end end,mx(base),{xr(base),prog('n',12)})
local gx=function()return 1+.2*H.empty_slots()end
add('guillaume','Bozillaume',X..' Aumenta en 0,2 por espacio vacío.||Cada 3 jefes derrotados con menos de 5 comodines, gana 1 espacio de comodín y '..N..P..' Espacios adicionales: @Espacios Bozo@.',{n=0,slots=0},function(s,c)if win(c)and count(G.jokers)<5 then tick(s,'n',1,3,function()if not spawn(s)then return false end;s.slots=s.slots+1 end)end end,mx(gx),{xr(gx),prog('n',3),row('Espacios Bozo',field('slots'))},function(s)return {joker_slots=s.slots}end)
local hx=function()return 1+.03*math.min(20,negatives())end
add('hardy','Bozardy','Cada carta mejorada que anote otorga {X:mult,C:white}@XMulti Bozo@{} Multi (X1 más 0,03 por Negativo, máx. 20 Negativos).||Cada 150 mejoradas que anoten (sin contar reactivaciones), '..N..P,{n=0},cards_event(H.enhanced,150),individual(H.enhanced,function()return {xmult=hx()}end),{xr(hx),prog('n',150)})
local kx=function()return 1+.25*vouchers()end
add('killigrew','Bozogrew',X..' Aumenta en 0,25 por vale que poseas.||Por cada 4 vales distintos que llegues a poseer, crea 1 Raro aleatorio Negativo. Vales para el próximo premio: @Vales Bozo@.',{high=0},function(s,c)if c.ending_shop or start(c)then local q=math.floor(vouchers()/4);while s.high<q do if not spawn(s,3)then break end;s.high=s.high+1 end end end,mx(kx),{xr(kx),row('Vales Bozo',function(s)return math.max(0,(s.high+1)*4-vouchers())end)})
local function kom(s,c)if H.played(c)then local n=0;for _,p in ipairs(c.full_hand or H.cards(G.play))do if p~=c.other_card then n=n+(p.base and p.base.nominal or 0)end end;return {chips=n*(.25+.025*math.min(10,negatives()))}end end
add('komar','Bozomar','Cada carta que anote recibe el {C:chips}@Porcentaje Bozo@{} de las fichas base de las demás cartas jugadas (25% más 2,5% por Negativo, máx. 50%).||Cada 200 cartas que anoten (sin contar reactivaciones), '..N..P,{n=0},cards_event(nil,200),kom,{row('Porcentaje Bozo',function()return 25+2.5*math.min(10,negatives())end,'chips','','%'),prog('n',200)})
local lx=function()return 1+.04*count(G.playing_cards,H.enhanced)end
add('laurel','Bozorel',X..' Aumenta en 0,04 por carta mejorada en el mazo.||Cada 3 jefes derrotados con al menos 20 cartas mejoradas, '..N..P,{n=0},function(s,c)if win(c)and count(G.playing_cards,H.enhanced)>=20 then prize(s,'n',1,3)end end,mx(lx),{xr(lx),prog('n',3)})
local suits={'Hearts','Diamonds','Spades','Clubs'};local suitnames={Hearts='Corazones',Diamonds='Diamantes',Spades='Picas',Clubs='Tréboles'}
local function suitbonus(s,c)if H.played(c)and c.other_card.base and c.other_card.base.suit==s.suit then return {xmult=1.25}end end
add('lavatch','Bozovatch','Las cartas de @Palo Bozo@ que anoten otorgan X1,25 Multi. El palo cambia al seleccionar cada ciega.||Cada 100 cartas de ese palo que anoten (sin contar reactivaciones), '..N..P,{n=0,suit='Hearts'},function(s,c)if start(c)then s.suit=H.pick(suits,1,'bozovatch')[1]or 'Hearts'end;if after(c)then prize(s,'n',scored(c,function(p)return p.base and p.base.suit==s.suit end),100)end end,suitbonus,{row('Palo Bozo',function(s)return suitnames[s.suit]end),prog('n',100)})
local mr=function()return math.min(2,math.floor(negatives()/5))end
add('marceau','Bozorceau','Reactiva los efectos de las cartas en mano 1 vez por cada 5 Negativos (máx. 2). Actualmente: @Reactivaciones Bozo@.||Cada 200 cartas descartadas, '..N..P,{n=0},count_event(disc,200),rep(function()return G.hand end,function()return true end,mr),{row('Reactivaciones Bozo',mr),prog('n',200)})
add('martellino','Bozellino',X..'||Cada 12 ciegas ganadas permite elegir 1 Negativo entre 3 comodines (Común, Poco Común y Raro). Cada 3 jefes derrotados aumenta el XMulti en 0,5.'..P..' Jefes: @Ciclo Bozo@.',{n=0,b=0,x=1},function(s,c)if won(c)then tick(s,'n',1,12,function()return offer(s,{1,2,3})end)end;if win(c)then tick(s,'b',1,3,function()s.x=s.x+.5 end)end end,mx(base),{xr(base),prog('n',12),prog('b',3,'Ciclo Bozo')})
local function mel(s,c)if H.played(c)and H.face(c.other_card)then local h=(G.GAME.hands or {})[c.scoring_name]or {};return {chips=(h.chips or 0)*.1,mult=(h.mult or 0)*.1}end end
add('melpomene','Bozomene','Cada figura que anote recibe el 10% de las fichas y Multi base de la mano de póker.||Cada 120 figuras que anoten (sin contar reactivaciones), '..N..P,{n=0},cards_event(H.face,120),mel,{prog('n',120)})
add('naiteh','Bozoteh','{C:money}+@Mano Bozo@ cartas en mano{}.||Cada 4 jefes derrotados, añade 1 carta al tamaño de mano y '..N..P,{n=0,hs=1},function(s,c)if win(c)then tick(s,'n',1,4,function()if not spawn(s)then return false end;s.hs=s.hs+1 end)end end,nil,{row('Mano Bozo',field('hs'),'money'),prog('n',4)},function(s)return {hand_size=s.hs}end)
local nx=function()return 1.1+.025*math.min(12,negatives())end
add('nedda','Bozedda','Cada Reina en mano otorga {X:mult,C:white}@XMulti Bozo@{} Multi (X1,1 más 0,025 por Negativo, máx. 12).||Cada 150 Reinas en mano al jugar, '..N..P,{n=0},function(s,c)if after(c)then prize(s,'n',held(queen),150)end end,function(s,c)if H.held(c)and queen(c.other_card)then return {xmult=nx()}end end,{xr(nx),prog('n',150)})
local function nich(s,c)if start(c)then H.buff_deck(queen,5,1,0)end end
add('nichola','Bozochola','Al seleccionar una ciega, todas las Reinas existentes ganan +5 fichas y +1 Multi permanentes.||Cada 100 Reinas que anoten (sin contar reactivaciones), '..N..P,{n=0},function(s,c)nich(s,c);if after(c)then prize(s,'n',scored(c,queen),100)end end,nil,{prog('n',100)},nil,nich)
local function pb(s,c)if clean(c)and c.skip_blind then H.random_tags(1,'bozablillos','jfus_bozo_tag')end end
add('pablillos','Bozablillos','Al omitir una ciega crea 1 etiqueta estándar aleatoria.||Cada 10 ciegas omitidas, '..N..P,{n=0},function(s,c)pb(s,c);if c.skip_blind then prize(s,'n',1,10)end end,nil,{prog('n',10)},nil,pb)
local function pac(s)return 1+.05*math.floor(math.max(0,G.GAME.dollars or 0)/25)end
add('pace','Bozopace',X..' Aumenta en 0,05 por cada $25 que poseas.||Cada 3 jefes derrotados, si posees $100, gasta $100 y crea 1 Raro aleatorio Negativo. Si falta dinero, espera al siguiente jefe.'..P,{n=0},function(s,c)if win(c)then s.n=math.min(3,s.n+1);if s.n>=3 and (G.GAME.dollars or 0)>=100 and spawn(s,3)then ease_dollars(-100);s.n=0 end end end,mx(pac),{xr(pac),prog('n',3)})
add('pellesini','Bozessini','Cada 5 comodines no Divinos destruidos, crea 1 Raro aleatorio Negativo. Los generados por estas fusiones o por cargas de rareza no cuentan.'..P,{n=0,seen={}},function(s,c)if destroyed(c)then local p=c.card;p.ability=p.ability or {};local id=p.unique_val or p.ID or p.ability.jfus_bozo_destroy_uid;if not id then G.GAME.jfus_bozo_destroy_serial=(G.GAME.jfus_bozo_destroy_serial or 0)+1;id='bozo'..G.GAME.jfus_bozo_destroy_serial;p.ability.jfus_bozo_destroy_uid=id end;id=tostring(id);if not s.seen[id]then s.seen[id]=true;prize(s,'n',1,5,3)end end end,nil,{prog('n',5)})
local pg=function()return 1+.05*math.floor(wealth()/10)end
add('pengelding','Bozelding',X..' Aumenta en 0,05 por cada $10 de valor de venta total de tus comodines, sin contar los generados por estas fusiones.||Cada 3 jefes derrotados con $100 de valor de venta o más, '..N..P,{n=0},function(s,c)if win(c)and wealth()>=100 then prize(s,'n',1,3)end end,mx(pg),{xr(pg),prog('n',3)})
add('pipine','Bozopine','{C:red}+2 descartes{} por ronda.||Cada 120 cartas descartadas, '..N..P,{n=0},count_event(disc,120),nil,{prog('n',120)},function()return {discards=2}end)
local px=function(s,card)return 1+.25*count_right(card)end
add('pompey','Bozompey',X..' Aumenta en 0,25 por cada Negativo a su derecha, incluyéndose si es Negativo.||Cada 50 manos con al menos 3 Negativos a su derecha, incluyéndose, '..N..P,{n=0},function(s,c,card)if after(c)and count_right(card)>=3 then prize(s,'n',1,50)end end,mx(px),{xr(px),prog('n',50)})
add('saluto','Bozoluto','Cada 4 jefes derrotados permite elegir 1 Raro Negativo entre 3 opciones aleatorias. '..P,{n=0},function(s,c)if win(c)then tick(s,'n',1,4,function()return offer(s,{3,3,3})end)end end,nil,{prog('n',4)})
local function serv(s,c)if win(c)then H.random_tags(1,'bozervilius','jfus_bozo_tag')end end
add('servillus','Bozervilius','Al derrotar un jefe crea 1 etiqueta estándar aleatoria.||Cada 15 etiquetas estándar externas (excepto Doble), '..N..' Las etiquetas de Joker Fusion no cuentan.'..P,{n=0},function(s,c)serv(s,c);if ext(c)then prize(s,'n',1,15)end end,nil,{prog('n',15)},nil,serv)
local sr=function()return math.min(6,held(queen))end
add('silvio','Bozovio','Cada Reina en mano añade 1 reactivación a cada Rey que anote (máx. 6 por Rey). Actualmente: @Reactivaciones Bozo@.||Cada 100 Reyes que anoten (sin contar reactivaciones), '..N..P,{n=0},cards_event(king,100),rep(function()return G.play end,king,sr),{row('Reactivaciones Bozo',sr),prog('n',100)})
add('sommers','Bozommers','Cada 5 manos jugadas sube 1 nivel a la mano de póker que juegues al completar el objetivo. Cada 100 manos jugadas, '..N..P..' Niveles: @Niveles Bozo@.',{n=0,l=0},function(s,c,card)if after(c)then tick(s,'l',1,5,function()return H.level(c.scoring_name,1,card)==true end);prize(s,'n',1,100)end end,nil,{prog('n',100),prog('l',5,'Niveles Bozo')})
add('taillefer','Bozaille',X..'||Cada mano jugada aumenta el XMulti en 0,08. Cada 100 manos prolonga su existencia 1 jefe y '..N..P..'||Se destruye tras derrotar @Vida Bozo@ jefes.',{n=0,x=3,life=6},function(s,c,card)if after(c)then s.x=s.x+.08;tick(s,'n',1,100,function()if not spawn(s)then return false end;s.life=s.life+1 end)end;if win(c)then s.life=math.max(0,s.life-1);if s.life==0 then H.destroy({card})end end end,mx(base),{xr(base),prog('n',100),row('Vida Bozo',field('life'))},nil,nil,false)
local function tal(s,c)if win(c)then local pool=H.pool('Spectral',function(d)return d.key~='c_soul'and d.key~='c_black_hole'and not d.soul_set and not d.hidden end);if #pool>0 and H.queue_choice('Spectral',1,true,s.title)then G.GAME.jfus_choices[#G.GAME.jfus_choices].keys=pool end end end
add('talhak','Bozohak','Al derrotar un jefe permite elegir 1 Espectral Negativa no secreta.||Cada 20 Espectrales utilizadas, '..N..P,{n=0},function(s,c)tal(s,c);if used(c,'Spectral')then prize(s,'n',1,20)end end,nil,{prog('n',20)},nil,tal)
local tr=function(s)return s.previous*.1 end
add('tarlton','Bozarlton','Otorga el 10% de las fichas de la mano anterior de la ronda ({C:chips}@Fichas Bozo@{} fichas). Primera mano: 1.000 fichas de referencia.||Cada 100 manos jugadas, '..N..P,{n=0,previous=1000},function(s,c)if start(c)then s.previous=1000 end;if c.final_scoring_step and hand_chips then s.previous=hand_chips end;if after(c)then prize(s,'n',1,100)end end,mc(tr),{chips(tr),prog('n',100)})
add('thalia','Bozalia','Si el primer descarte de la ronda contiene una sola carta, esa carta gana +10 fichas y +2 Multi permanentes.||Cada 20 primeros descartes así, '..N..P,{n=0,first=false},function(s,c)if start(c)then s.first=true end;if c.pre_discard and not c.hook and s.first then s.first=false;local a=c.full_hand or {};if #a==1 then H.buff_card(a[1],10,2,0);prize(s,'n',1,20)end end end,nil,{prog('n',20)})
local tx=function(s)return 10+s.ch end
add('thomazina','Bozomazina','Cada carta numerada que anote otorga {C:chips}@Fichas Bozo@{} fichas.||Cada 100 cartas numeradas que anoten (sin contar reactivaciones), aumenta en 5 esas fichas y '..N..P,{n=0,ch=0},function(s,c)if after(c)then tick(s,'n',scored(c,num),100,function()if not spawn(s)then return false end;s.ch=s.ch+5 end)end end,individual(num,function(s)return {chips=tx(s)}end),{chips(tx),prog('n',100)})
local function toto(s,c)if ext(c)then H.tag(c.tag_added.key,1,'jfus_bozo_tag')end end
add('toto','Bozototo','Cada etiqueta estándar externa, excepto Doble, crea 1 copia adicional.||Cada 20 etiquetas externas, '..N..' Las etiquetas de Joker Fusion no cuentan.'..P,{n=0},function(s,c)toto(s,c);if ext(c)then prize(s,'n',1,20)end end,nil,{prog('n',20)},nil,toto)
local tc=function()return 5+2*math.min(15,negatives())end
add('touchstone','Bozostone','{C:money}+1 carta en mano{}. Cada carta en mano otorga {C:chips}@Fichas Bozo@{} fichas (5 más 2 por Negativo, máx. 15).||Cada 250 cartas en mano al jugar, '..N..P,{n=0},function(s,c)if after(c)then prize(s,'n',held(),250)end end,function(s,c)if H.held(c)then return {chips=tc()}end end,{chips(tc),prog('n',250)},function()return {hand_size=1}end)
local function pairs_rarity()local counts,n={},0;for _,p in ipairs(H.cards(G.jokers,neg))do local d=H.center(p);local r=rarity(d);if r then counts[r]=(counts[r]or 0)+1 end end;for _,v in pairs(counts)do n=n+math.floor(v/2)end;return n end
local wx=function()return 1+.35*pairs_rarity()end
add('wamba','Bozamba',X..' Aumenta en 0,35 por pareja de Negativos de igual rareza.||Cada 3 jefes derrotados con al menos 2 parejas, crea 1 Raro aleatorio Negativo.'..P,{n=0},function(s,c)if win(c)and pairs_rarity()>=2 then prize(s,'n',1,3,3)end end,mx(wx),{xr(wx),prog('n',3)})
add('xinmo','Bozoxmo','{C:attention}+@Espacios Bozo@ espacios de comodín{}.||Cada 4 jefes derrotados sin espacios vacíos, añade 1 espacio y '..N..P,{n=0,slots=1},function(s,c)if win(c)and H.empty_slots()==0 then tick(s,'n',1,4,function()if not spawn(s)then return false end;s.slots=s.slots+1 end)end end,nil,{row('Espacios Bozo',field('slots')),prog('n',4)},function(s)return {joker_slots=s.slots}end)
local yx=function()return 1+.2*count(G.jokers,function(p)return not p.edition end)end
add('yu_sze','Bozozhan',X..' Aumenta en 0,2 por comodín sin edición.||Cada 3 jefes derrotados con al menos 4 comodines sin edición, '..N..P,{n=0},function(s,c)if win(c)and count(G.jokers,function(p)return not p.edition end)>=4 then prize(s,'n',1,3)end end,mx(yx),{xr(yx),prog('n',3)})
add('zerco','Bozerco','La primera carta que anote cada ronda gana +10 fichas y +2 Multi permanentes.||Cada 20 primeras cartas mejoradas así, '..N..P,{n=0,first=true},function(s,c)if start(c)then s.first=true end;if H.played(c)and s.first then s.first=false;H.buff_card(c.other_card,10,2,0);prize(s,'n',1,20)end end,nil,{prog('n',20)})
return R
end
