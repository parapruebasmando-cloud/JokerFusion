return function(H)
local R={};local family='archy'
local function clean(c)return H.clean_event(c)end
local function after(c)return clean(c) and c.after end
local function win(c)return H.boss_win(c)end
local function won(c)return clean(c) and H.round_end(c)end
local function score(c)return clean(c) and H.played(c)end
local function start(c)return clean(c) and c.setting_blind end
local function shop(c)return clean(c) and c.ending_shop end
local function spectral(c)local d=H.center(c.consumeable);return clean(c) and c.using_consumeable and d and d.set=='Spectral'end
local function rep(c)return c.repetition and c.cardarea==G.play and not c.blueprint and not c.retrigger_joker and c.other_card and not c.other_card.debuff end
local function rank(p)return not H.stone(p) and H.rank(p)end
local function queen(p)return rank(p)==12 end
local function king(p)return rank(p)==13 end
local function held()return H.cards(G and G.hand)end
local function queens()return #H.cards(G and G.hand,function(p)return queen(p)and not p.debuff end)end
local function hs()return math.max(0,(G and G.hand and G.hand.config and G.hand.config.card_limit)or 8)end
local function money()return math.max(0,(G and G.GAME and G.GAME.dollars)or 0)end
local function units(n,d)return math.floor(n/d)end
local function limit(n,min,max)return math.min(max,math.max(min,n))end
local function count()return #H.cards(G and G.jokers)end
local function plain()return #H.cards(G and G.jokers,function(p)return not p.edition end)end
local function right(card)local n,found=1,false;for _,p in ipairs(H.cards(G and G.jokers))do if p==card then found=true elseif found then n=n+1 end end;return n end
local function last()return ((G.GAME.current_round or {}).hands_left or 1)==0 end
local function tick(s,k,n,step,fn)s[k]=(s[k]or 0)+n;local q=math.floor(s[k]/step);s[k]=s[k]-q*step;if q>0 then fn(q)end end
local function grow(s,n)s.hand_size=(s.hand_size or 0)+n end
local function suits(cards)local seen,n={},0;for _,p in ipairs(cards or {})do local k=p.base and p.base.suit;if (k=='Hearts'or k=='Spades'or k=='Diamonds'or k=='Clubs')and not seen[k]and not H.stone(p)and not p.debuff then seen[k]=true;n=n+1 end end;return n end
local function ranks()local seen,n={},0;for _,p in ipairs(held())do local r=rank(p);if r and not seen[r]and not p.debuff then seen[r]=true;n=n+1 end end;return n end
local function stone(p)local d=G.P_CENTERS.m_stone;if not(d and p.set_ability)then return end;local keep={};for k,z in pairs(p.ability or {})do if type(k)=='string'and(k:match('^perma_')or k=='jfus_perma_reps')then keep[k]=z end end;p:set_ability(d);for k,z in pairs(keep)do p.ability[k]=z end end
local function stones(c)local scored={};for _,p in ipairs(c.scoring_hand or {})do scored[p]=true end;for _,p in ipairs(c.full_hand or {})do if not scored[p]then stone(p)end end end
local function other(c,include_held)local n=0;local seen={};for _,p in ipairs(c.full_hand or H.cards(G.play))do if p~=c.other_card and not seen[p]then n=n+(p.base and p.base.nominal or 0);seen[p]=true end end;if include_held then for _,p in ipairs(held())do if p~=c.other_card and not seen[p]then n=n+(p.base and p.base.nominal or 0);seen[p]=true end end end;return n end
local function external(c)local t=c.tag_added;local d=type(t)=='table'and G.P_TAGS and G.P_TAGS[t.key];if not clean(c)or not d or d.mod or t.key=='tag_double'then return false end;for k,z in pairs(t)do if z and type(k)=='string'and k:match('^jfus_')then return false end end;return true end
local function rarity(r)return ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r]or r end
local function store(s,c)
 if not(clean(c)and c.joker_type_destroyed and not c.selling_card)then return false end
 local p=c.card;local d=H.center(p);if not(d and d.set=='Joker'and not d.jfus_divine and d.rarity~='jfus_divine'and p.ability and not p.ability.jfus_np_rarity_spawn)then return false end
 if not p.ability.jfus_np_destroy_id then G.GAME.jfus_bian_serial=(G.GAME.jfus_bian_serial or 0)+1;p.ability.jfus_np_destroy_id=tostring(G.GAME.jfus_bian_serial)end
 local id=p.ability.jfus_np_destroy_id;if s.seen[id]then return false end;s.seen[id]=true;s.credits[#s.credits+1]=d.rarity;return true
end
local function redeem(s,n,key)
 table.sort(s.credits,function(a,b)local x,y=rarity(a),rarity(b);return (type(x)=='number'and x or 0)>(type(y)=='number'and y or 0)end)
 local i=1;local made=0;while i<=#s.credits and made<n do local r=s.credits[i];local pool=H.pool('Joker',function(d)return not d.jfus_divine and d.rarity~='jfus_divine'and rarity(d.rarity)==rarity(r)end);local k=H.pick(pool,1,key)[1];if k and H.spawn('Joker',k,true,'jfus_np_rarity_spawn')then table.remove(s.credits,i);made=made+1 else i=i+1 end end
end
local function offer(s,types,neg,claim)
 if not H.offer('Joker',types,1,neg,s.title)then return false end
 local e=G.GAME.jfus_choices[#G.GAME.jfus_choices];e.non_divine=true
 if claim then if not s.uid then G.GAME.jfus_bian_serial=(G.GAME.jfus_bian_serial or 0)+1;s.uid='np_'..G.GAME.jfus_bian_serial end;e.claim_owner=s.uid end;return true
end
local function trio(s,n)for i=1,n do offer(s,{1,2,3},true)end end
local function specs(s,n)local pool=H.pool('Spectral',function(d)return d.key~='c_soul'and d.key~='c_black_hole'and not d.soul_set and not d.hidden end);if #pool==0 then return end;for i=1,n do if H.queue_choice('Spectral',1,true,s.title)then local e=G.GAME.jfus_choices[#G.GAME.jfus_choices];e.keys={};for j,k in ipairs(pool)do e.keys[j]=k end end end end
local function v(l,fn,col,pre,suf)return {label=l,fn=fn,colour=col,prefix=pre,suffix=suf}end
local function f(k)return function(s)return s[k]end end
local function a(l,fn)return v(l,fn,'attention')end
local function x(l,fn)return v(l,fn,'mult','X')end
local function ch(l,fn)return v(l,fn,'chips','+')end
local function m(l,fn)return v(l,fn,'mult','+')end
local function cash(l,fn)return v(l,fn,'money','$')end
local function pct(l,fn,col)return v(l,fn,col or 'attention','','%')end
local function prog(k,step,l)return a(l or 'Avance',function(s)return '('..(s[k]or 0)..'/'..step..')'end)end
local function hand()return a('Mano',f('hand_size'))end
local function hp(s)return {hand_size=s.hand_size}end
local function price(n)return function()return {shop_all_nonlegend_price=n}end end
local function add(key,name,desc,state,fn,passive,live,claim)
 local lines={};for line in (desc..'|'):gmatch('(.-)|')do lines[#lines+1]=line end;state.title=name
 R[#R+1]={id=family..'_'..key,a='j_aij_'..family,b='j_aij_'..key,name=name,desc=lines,state=state,calculate=fn,passive=passive,live=live,on_claim=claim}
end
local function cap(n)return math.min(20,n)end
local function rr(n)return {repetitions=cap(n)}end
local function main(c)return c.joker_main end
local function lastwin(c)return won(c) and last()end
local function first(s,c,filter)if start(c)then s.first=false end;if score(c)and not s.first and(not filter or filter(c.other_card))then s.first=true;return true end end
local function rlive()return a('Rep',f('reps'))end
local function xl()return x('Multi',f('x'))end
local function nprog(n)return prog('n',n)end
local function randomspec(n,key)for i=1,n do local k=H.pick(H.pool('Spectral',function(d)return not d.hidden and not d.soul_set and d.key~='c_soul'and d.key~='c_black_hole'end),1,key..i)[1];if k then H.spawn('Spectral',k,true,'jfus_az_spectral')end end end
local function scale(s,c)if start(c)then H.scale_boss(s.scale)end end
local function prev(s,c,initial)if start(c)then s.previous=initial end;if clean(c)and c.final_scoring_step and hand_chips then s.previous=hand_chips end end
local function pay(s)if s.bank>0 then local z=s.bank;s.bank=0;H.money(z);return z end;return 0 end
local function pending(s,n,key)if s.pending>0 and #s.credits>0 then local old=#s.credits;redeem(s,math.min(n,s.pending),key);s.pending=s.pending-(old-#s.credits)end end
local function firsttxt()return 'La primera carta que anote cada ronda' end
local function globaltxt()return 'Reactiva todas las cartas que anoten @Rep@ veces.' end
local function expire(s,c,card)if win(c)then s.left=s.left-1;if s.left<=0 then H.destroy({card})end end end
local function mortal()R[#R].eternal_compat=false end
local function suits_of(c)return suits(c.scoring_hand or {})end
local function buff(p,chip,mult,reps)H.buff_card(p,chip or 0,mult or 0,reps or 0)end
local function num(n)return tonumber(n) or (type(to_number)=='function' and to_number(n)) or 0 end
local function floor(n)return math.floor(num(n))end
local function factor()return x('Factor',f('factor'))end
local function gain()return cash('Pago',f('gain'))end
local function bank()return cash('Banco',f('bank'))end
local function xp()return v('Exponente',f('exponent'),'mult','^')end
local function neg(n,k)randomspec(n,k)end
local function specgain(s,c,n,step,fn)if spectral(c)then tick(s,n,1,step,fn)end end
local function stonepred(p)return H.stone(p)end
local function kings(c)return score(c)and king(c.other_card)end
local function qp(s,c)if rep(c)and king(c.other_card)then return rr(s.reps*queens())end end
local function storepay(s,c)if shop(c)then local n=pay(s);return n end;return 0 end
local function cashout(s,n,step,fn)H.money(n);tick(s,'n',n,step,fn)end
local function totalprev(s)return s.previous*s.factor end
local function raritypay(r)return ({[1]=25,[2]=50,[3]=100,[4]=250})[rarity(r)]or 50 end
local function external_tags(s,c,k)if external(c)then H.tag(c.tag_added.key,s.copies,k);return true end end
local function spectralkey(c)local d=H.center(c.consumeable);return d and d.key end
add('archy','Archy²','Los Comodines no Legendarios y paquetes de mejora cuestan {C:money}$2{}.||Al salir de la tienda, obtienes {C:money}@Pago@{}.||Cada jefe derrotado aumenta el pago en $3.||Cada $1.000 recibidos suma 1 al XMulti. {C:inactive}@Avance@{}||{X:mult,C:white}@Multi@{} Multi.',{gain=10,x=1,n=0},function(s,c)if win(c)then s.gain=s.gain+3 end;if shop(c)then cashout(s,s.gain,1000,function(q)s.x=s.x+q end)end;if main(c)then return {xmult=s.x}end end,function()return {shop_all_nonlegend_price=2,shop_booster_price=2}end,{gain(),xl(),nprog(1000)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('bluet','Archluet','Al seleccionar una ciega, crea @Cantidad@ Espectrales Negativas.||Cada Espectral usada guarda {C:money}$25{}.|Al salir de la tienda, cobra {C:money}@Banco@{}.||Cada $1.000 cobrados añade 1 Espectral (máx. 10). {C:inactive}@Avance@{}',{amount=3,bank=0,n=0},function(s,c)if start(c)then neg(s.amount,'archluet')end;if spectral(c)then s.bank=s.bank+25 end;if shop(c)then tick(s,'n',pay(s),1000,function(q)s.amount=math.min(10,s.amount+q)end)end end,nil,{a('Cantidad',f('amount')),bank(),nprog(1000)})
R[#R].copy_reward=function(s,c,card) if start(c)then neg(s.amount,'archluet') end end
add('dor',"Archy d'Or",'En la última mano, eleva el Multi final a {X:mult,C:white}@Exponente@{}.||Cada ciega ganada con la última mano da {C:money}$100{} y suma 0,05 al exponente.||Al salir de la tienda, obtienes {C:money}$50{}.',{exponent=1.3},function(s,c)if lastwin(c)then H.money(100);s.exponent=s.exponent+.05 end;if shop(c)then H.money(50)end;if c.final_scoring_step and last()then return H.exponent(s.exponent)end end,nil,{xp()})
R[#R].copy_score=function(s,c,card) if c.final_scoring_step and last() then return H.exponent(s.exponent) end end
R[#R].copy_reward=function(s,c,card) if shop(c)then H.money(50) end end
add('eulenspiegel','Archispiegel','{X:mult,C:white}@Multi@{} Multi.||Cada jefe derrotado reduce un 25% los puntos de futuros jefes ({C:attention}@Puntos@{} de los originales), pero pierdes la mitad de tu dinero positivo.||Al salir de la tienda, obtienes {C:money}$100{} y suma 5 al XMulti.',{x=20,scale=1},function(s,c)scale(s,c);if win(c)then s.scale=s.scale*.75;if money()>0 and type(ease_dollars)=='function'then ease_dollars(-money()/2)end end;if shop(c)then H.money(100);s.x=s.x+5 end;if main(c)then return {xmult=s.x}end end,nil,{xl(),pct('Puntos',function(s)return s.scale*100 end)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
R[#R].copy_reward=function(s,c,card) if shop(c)then H.money(100) end end
add('fantasio','Architasio','Cada palo distinto que anote otorga {X:mult,C:white}X2{} Multi y {C:money}@Pago@{}.||Si anotan los 4 palos, duplica el dinero de la habilidad.||Cada 10 manos con los 4 palos aumenta el pago por palo en $5. {C:inactive}@Avance@{}',{gain=5,n=0},function(s,c)local n=suits_of(c);if after(c)then H.money(n*s.gain*(n==4 and 2 or 1));if n==4 then tick(s,'n',1,10,function(q)s.gain=s.gain+5*q end)end end;if main(c)then return {xmult=H.times(1,2,n)}end end,nil,{gain(),nprog(10)})
add('fortunato','Archinato','Las cartas jugadas que no anoten se convierten en Piedras.||Cada Piedra que anote da {C:money}@Pago@{} y gana {C:chips}+25 fichas{} permanentes.||Cada 100 anotaciones de Piedras aumenta el pago en $5. {C:inactive}@Avance@{}',{gain=5,n=0},function(s,c)if after(c)then stones(c)end;if score(c)and stonepred(c.other_card)then local z=s.gain;buff(c.other_card,25,0,0);tick(s,'n',1,100,function(q)s.gain=s.gain+5*q end);return {dollars=z}end end,nil,{gain(),nprog(100)})
add('guillaume','Guillarchy','Cada espacio de comodín vacío otorga {X:mult,C:white}X1,2{} Multi y {C:money}@Pago@{} al salir de la tienda.||Cada 3 jefes derrotados con menos de 5 comodines añade 1 espacio y $1 al pago por espacio. {C:inactive}@Avance@{}',{gain=3,joker_slots=0,n=0},function(s,c)if shop(c)then H.money(s.gain*H.empty_slots())end;if win(c)and count()<5 then tick(s,'n',1,3,function(q)s.joker_slots=s.joker_slots+q;s.gain=s.gain+q end) end;if main(c)then return {xmult=H.times(1,1.2,H.empty_slots())}end end,function(s)return {joker_slots=s.joker_slots}end,{gain(),a('Espacios',f('joker_slots')),nprog(3)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,1.2,H.empty_slots())} end end
R[#R].copy_reward=function(s,c,card) if shop(c)then H.money(s.gain*H.empty_slots()) end end
local function akom()return 1+.5*units(money(),10)end
add('komar','Komarchy','Cada carta que anote otorga el {C:chips}@Proporción@{} de las fichas base de las demás cartas jugadas (100% más 50% por cada $10 que tengas).||Al salir de la tienda, obtienes {C:money}$50{}.',{},function(s,c)if score(c)then return {chips=other(c,false)*akom()}end;if shop(c)then H.money(50)end end,nil,{pct('Proporción',function()return akom()*100 end,'chips')})
R[#R].copy_reward=function(s,c,card) if shop(c)then H.money(50) end end
add('nedda','Archedda','Cada Reina en mano otorga {X:mult,C:white}@Factor@{} Multi y {C:money}@Pago@{} una vez por mano.||Cada 100 Reinas que tengas en mano al jugar aumenta en 0,05 el XMulti y en $1 el pago por Reina. {C:inactive}@Avance@{}',{factor=1.25,gain=1,n=0},function(s,c)if after(c)then H.money(queens()*s.gain);tick(s,'n',queens(),100,function(q)s.factor=s.factor+.05*q;s.gain=s.gain+q end)end;if H.held(c)and queen(c.other_card)then return {xmult=s.factor}end end,nil,{factor(),gain(),nprog(100)})
add('nichola','Archola','Al comenzar la ronda, todas las Reinas ganan {C:chips}+25 fichas{} y {C:mult}+5 Multi{} permanentes por cada {C:money}$100{} que tengas.|(Actualmente {C:chips}@Fichas@{} fichas y {C:mult}@Multi@{} Multi)||Cada Reina que anote da {C:money}$3{}.||Cada $1.000 ganados por las Reinas añade 1 reactivación permanente a todas las Reinas. {C:inactive}@Avance@{}',{n=0},function(s,c)if start(c)then local n=units(money(),100);H.buff_deck(queen,25*n,5*n,0)end;if score(c)and queen(c.other_card)then tick(s,'n',3,1000,function(q)H.buff_deck(queen,0,0,q)end);return {dollars=3}end end,nil,{ch('Fichas',function()return 25*units(money(),100)end),m('Multi',function()return 5*units(money(),100)end),nprog(1000)})
add('pellesini','Archessini','Destruir un comodín no Divino guarda su rareza y da {C:money}$25/$50/$100/$250{} según rareza.||Al salir de la tienda, consume hasta 5 cargas para crear comodines Negativos de esas rarezas.|Cargas: @Cargas@.',{credits={},seen={}},function(s,c)if store(s,c)then H.money(raritypay(s.credits[#s.credits]))end;if shop(c)then redeem(s,5,'archessini')end end,nil,{a('Cargas',function(s)return #s.credits end)})
add('pipine','Piparchy','Otorga {C:red}+@Descartes@{} descartes por ronda.||Cada carta descartada da {C:money}@Pago@{}.||Cada 300 cartas descartadas añade 1 descarte y $1 al pago por carta. {C:inactive}@Avance@{}',{discards=2,gain=1,n=0},function(s,c)if clean(c)and H.discard(c)then H.money(s.gain);tick(s,'n',1,300,function(q)s.discards=s.discards+q;s.gain=s.gain+q end)end end,function(s)return {discards=s.discards}end,{a('Descartes',f('discards')),gain(),nprog(300)})
add('pompey','Pomparchy','Cada comodín a la derecha (incluido este) otorga {X:mult,C:white}@Factor@{} Multi y {C:money}@Pago@{} al salir de la tienda.||Cada 20 salidas de tienda suma 0,05 al XMulti y $1 al pago por comodín. {C:inactive}@Avance@{}',{factor=1.3,gain=2,n=0},function(s,c,card)if shop(c)then H.money(s.gain*right(card));tick(s,'n',1,20,function(q)s.factor=s.factor+.05*q;s.gain=s.gain+q end)end;if main(c)then return {xmult=H.times(1,s.factor,right(card))}end end,nil,{factor(),gain(),nprog(20)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,right(card))} end end
add('silvio','Silvarchy','Cada Reina en mano añade @Rep@ reactivaciones a los Reyes que anoten (máx. 20).||Cada Rey que anote da {C:money}@Pago@{}.||Cada $500 recibidos añade 1 reactivación por Reina y $2 al pago. {C:inactive}@Avance@{}',{reps=2,gain=5,n=0},function(s,c)local r=qp(s,c);if r then return r end;if kings(c)then local z=s.gain;tick(s,'n',z,500,function(q)s.reps=s.reps+q;s.gain=s.gain+2*q end);return {dollars=z}end end,nil,{rlive(),gain(),nprog(500)})
add('taillefer','Archifer','{X:mult,C:white}@Multi@{} Multi.||Cada mano jugada suma 0,1 al XMulti y da {C:money}$1{}.||Se destruye tras @Restantes@ jefes.||Antes de la primera mano de un jefe, paga {C:money}@Precio@{} en Premios para añadir 1 jefe de duración y multiplicar el XMulti por 1,5.|Cada pago duplica el precio.',{x=4,left=4,cost=500,paid=false},function(s,c,card)if start(c)then s.paid=false end;if after(c)then H.money(1);s.x=s.x+.1 end;expire(s,c,card);if main(c)then return {xmult=s.x}end end,nil,{xl(),a('Restantes',f('left')),cash('Precio',f('cost'))});mortal()
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
R[#R].actions=function(s)if s.paid or s.left<=0 or money()<s.cost or type(ease_dollars)~='function'then return {}end;return {{id='archy_extend',label='Prolongar ($'..s.cost..')',run=function()if money()<s.cost or s.paid or not H.boss_action_ready()then return false,'No disponible'end;ease_dollars(-s.cost);s.cost=s.cost*2;s.left=s.left+1;s.x=H.times(s.x,1.5,1);s.paid=true;return true,'Duración ampliada'end}}end
add('talhak','Archihak','Cada jefe derrotado permite elegir @Cantidad@ Espectrales Negativas no secretas.||Cada Espectral usada da {C:money}@Pago@{}.||Cada $1.000 recibidos aumenta el pago en $25 y añade 1 Espectral por jefe (máx. 10). {C:inactive}@Avance@{}',{amount=3,gain=50,n=0},function(s,c)if win(c)then specs(s,s.amount)end;if spectral(c)then cashout(s,s.gain,1000,function(q)s.gain=s.gain+25*q;s.amount=math.min(10,s.amount+q)end)end end,nil,{a('Cantidad',f('amount')),gain(),nprog(1000)})
R[#R].copy_reward=function(s,c,card) if win(c)then specs(s,s.amount) end end
add('tarlton','Archilton','Otorga el {C:chips}@Proporción@{} de las fichas de la mano anterior ({C:chips}@Fichas@{}).||Cada mano guarda $1 por cada 10.000 fichas obtenidas.|Al salir de la tienda, cobra {C:money}@Banco@{}.||Cada $1.000 cobrados aumenta la aportación un 50%. {C:inactive}@Avance@{}|Primera mano: 1.000 fichas de referencia.',{factor=1,previous=1000,bank=0,n=0},function(s,c)if start(c)then s.previous=1000 end;if clean(c)and c.final_scoring_step and hand_chips then s.previous=hand_chips;s.bank=s.bank+math.max(0,floor(hand_chips/10000))end;if shop(c)then tick(s,'n',pay(s),1000,function(q)s.factor=s.factor+.5*q end)end;if main(c)then return {chips=totalprev(s)}end end,nil,{pct('Proporción',function(s)return s.factor*100 end,'chips'),ch('Fichas',totalprev),bank(),nprog(1000)})
R[#R].copy_score=function(s,c,card) if main(c) then return {chips=totalprev(s)} end end
add('toto','Architoto','Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias y da {C:money}@Pago@{}.||Cada $500 recibidos añade 1 copia (máx. 20) y $5 al pago. {C:inactive}@Avance@{}',{copies=3,gain=25,n=0},function(s,c)if external_tags(s,c,'jfus_architoto')then cashout(s,s.gain,500,function(q)s.copies=cap(s.copies+q);s.gain=s.gain+5*q end)end end,nil,{a('Copias',f('copies')),gain(),nprog(500)})
add('you_zhan','Archizhan','Cada comodín sin edición otorga {X:mult,C:white}@Factor@{} Multi y {C:money}@Pago@{} al salir de la tienda.||Cada 25 salidas de tienda suma 0,05 al XMulti y $1 al pago por comodín. {C:inactive}@Avance@{}',{factor=1.3,gain=2,n=0},function(s,c)if shop(c)then H.money(s.gain*plain());tick(s,'n',1,25,function(q)s.factor=s.factor+.05*q;s.gain=s.gain+q end)end;if main(c)then return {xmult=H.times(1,s.factor,plain())}end end,nil,{factor(),gain(),nprog(25)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,plain())} end end
family='bluet'
local function gen(n,k)return 'Al seleccionar una ciega, crea '..n..' Espectrales Negativas.'end
local function amount()return a('Cantidad',f('amount'))end
add('bluet','Bluet²','Al derrotar un jefe, crea @Cantidad@ Espectrales Negativas.||{X:mult,C:white}@Multi@{} Multi.||Cada Espectral usada suma @Ganancia@ al XMulti.||Cada 25 Espectrales usadas añade 1 Espectral por jefe (máx. 5) y multiplica la ganancia de XMulti por 1,25. {C:inactive}@Avance@{}',{amount=1,x=1,gain=.2,n=0},function(s,c)if win(c)then neg(s.amount,'bluet2')end;if spectral(c)then s.x=s.x+s.gain;tick(s,'n',1,25,function(q)s.amount=math.min(5,s.amount+q);s.gain=H.times(s.gain,1.25,q)end)end;if main(c)then return {xmult=s.x}end end,nil,{amount(),xl(),a('Ganancia',f('gain')),nprog(25)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
R[#R].copy_reward=function(s,c,card) if win(c)then neg(s.amount,'bluet2') end end
add('dor',"Bleu d'Or",gen(2)..'||En la última mano, eleva el Multi final a {X:mult,C:white}@Exponente@{}.||Cada Espectral usada suma 0,025 al exponente.||Cada ciega ganada con la última mano crea otras 3 Espectrales Negativas.',{exponent=1.3},function(s,c)if start(c)then neg(2,'bleudor')end;if spectral(c)then s.exponent=s.exponent+.025 end;if lastwin(c)then neg(3,'bleudor_win')end;if c.final_scoring_step and last()then return H.exponent(s.exponent)end end,nil,{xp()})
R[#R].copy_score=function(s,c,card) if c.final_scoring_step and last() then return H.exponent(s.exponent) end end
R[#R].copy_reward=function(s,c,card) if start(c)then neg(2,'bleudor') end;if lastwin(c)then neg(3,'bleudor_win') end end
add('eulenspiegel','Bluespiegel','{X:mult,C:white}@Multi@{} Multi.||Cada Espectral usada suma 2 al XMulti.||Cada jefe derrotado reduce 20% los puntos de futuros jefes ({C:attention}@Puntos@{} de los originales), pero pierde 25% del XMulti (mín. X1).||Cada jefe derrotado crea 5 Espectrales Negativas.',{x=10,scale=1},function(s,c)scale(s,c);if spectral(c)then s.x=s.x+2 end;if win(c)then s.scale=s.scale*.8;s.x=math.max(1,s.x*.75);neg(5,'bluespiegel')end;if main(c)then return {xmult=s.x}end end,nil,{xl(),pct('Puntos',function(s)return s.scale*100 end)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('fantasio','Bluetasio','Cada palo distinto que anote otorga {X:mult,C:white}@Factor@{} Multi.||Cada Espectral usada suma 0,25 al XMulti por palo.||Cada 5 manos en las que anoten los 4 palos crea 2 Espectrales Negativas. {C:inactive}@Avance@{}',{factor=2,n=0},function(s,c)if spectral(c)then s.factor=s.factor+.25 end;if after(c)and suits_of(c)==4 then tick(s,'n',1,5,function(q)neg(2*q,'bluetasio')end)end;if main(c)then return {xmult=H.times(1,s.factor,suits_of(c))}end end,nil,{factor(),nprog(5)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,suits_of(c))} end end
add('fortunato','Fortubluet','Las cartas jugadas que no anoten se convierten en Piedras.||Cada 25 anotaciones de Piedras crea una Espectral Negativa. {C:inactive}@Avance@{}||Cada Espectral usada da {C:chips}+100 fichas{} y {C:mult}+10 Multi{} permanentes a todas las Piedras.||Cada 10 Espectrales usadas añade 1 reactivación permanente a todas las Piedras. {C:inactive}@Uso@{}',{n=0,u=0},function(s,c)if after(c)then stones(c)end;if score(c)and stonepred(c.other_card)then tick(s,'n',1,25,function(q)neg(q,'fortubluet')end)end;if spectral(c)then H.buff_deck(stonepred,100,10,0);tick(s,'u',1,10,function(q)H.buff_deck(stonepred,0,0,q)end)end end,nil,{nprog(25),prog('u',10,'Uso')})
local function bslots()return 1+math.min(1,units(H.empty_slots(),10))end
add('guillaume','Guillabluet','Cada espacio de comodín vacío otorga {X:mult,C:white}X1,2{} Multi.||Al derrotar un jefe, crea @Cantidad@ Espectrales Negativas (1 más otra si tienes 10 espacios vacíos).||Cada 30 Espectrales usadas añade 1 espacio de comodín. {C:inactive}@Avance@{}||Cada 3 jefes derrotados con menos de 5 comodines añade 1 espacio. {C:inactive}@Avance2@{}',{joker_slots=0,n=0,b=0},function(s,c)if win(c)then neg(bslots(),'guillabluet')end;if spectral(c)then tick(s,'n',1,30,function(q)s.joker_slots=s.joker_slots+q end)end;if win(c)and count()<5 then tick(s,'b',1,3,function(q)s.joker_slots=s.joker_slots+q end) end;if main(c)then return {xmult=H.times(1,1.2,H.empty_slots())}end end,function(s)return {joker_slots=s.joker_slots}end,{a('Cantidad',bslots),nprog(30),prog('b',3,'Avance2')})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,1.2,H.empty_slots())} end end
R[#R].copy_reward=function(s,c,card) if win(c)then neg(bslots(),'guillabluet') end end
add('komar','Blumar','Cada carta que anote otorga el {C:chips}@Proporción@{} de las fichas base de las demás cartas jugadas.||Cada Espectral usada aumenta la aportación un 50%.||Cada 10 manos de 5 cartas en las que todas anoten crea 3 Espectrales Negativas. {C:inactive}@Avance@{}',{factor=1,n=0},function(s,c)if spectral(c)then s.factor=s.factor+.5 end;if after(c)and #(c.full_hand or {})==5 and #(c.scoring_hand or {})==5 then tick(s,'n',1,10,function(q)neg(3*q,'blumar')end)end;if score(c)then return {chips=other(c,false)*s.factor}end end,nil,{pct('Proporción',function(s)return 100*s.factor end,'chips'),nprog(10)})
add('nedda','Bluedda','Cada Reina en mano otorga {X:mult,C:white}@Factor@{} Multi.||Cada 25 Reinas en mano al jugar crea una Espectral Negativa. {C:inactive}@Avance@{}||Cada Espectral usada suma 0,25 al XMulti por Reina.',{factor=3,n=0},function(s,c)if after(c)then tick(s,'n',queens(),25,function(q)neg(q,'bluedda')end)end;if spectral(c)then s.factor=s.factor+.25 end;if H.held(c)and queen(c.other_card)then return {xmult=s.factor}end end,nil,{factor(),nprog(25)})
add('nichola','Bluchola',gen(2)..'||Cada Espectral usada da {C:chips}@Fichas@{} fichas y {C:mult}@Multi@{} Multi permanentes a todas las Reinas.||Cada 10 Espectrales usadas añade 1 reactivación permanente a todas las Reinas y duplica las futuras fichas y Multi. {C:inactive}@Avance@{}',{chips=50,mult=10,n=0},function(s,c)if start(c)then neg(2,'bluchola')end;if spectral(c)then H.buff_deck(queen,s.chips,s.mult,0);tick(s,'n',1,10,function(q)H.buff_deck(queen,0,0,q);s.chips=H.times(s.chips,2,q);s.mult=H.times(s.mult,2,q)end)end end,nil,{ch('Fichas',f('chips')),m('Multi',f('mult')),nprog(10)})
R[#R].copy_reward=function(s,c,card) if start(c)then neg(2,'bluchola') end end
local function double_redeem(s,k)
 table.sort(s.credits,function(a,b)local x,y=rarity(a),rarity(b);return (type(x)=='number'and x or 0)>(type(y)=='number'and y or 0)end)
 local r=s.credits[1];if not r then return false end
 local pool=H.pool('Joker',function(d)return not d.jfus_divine and d.rarity~='jfus_divine'and rarity(d.rarity)==rarity(r)end);if #pool==0 then return false end
 for i=1,2 do local key=H.pick(pool,1,k)[1];if not H.spawn('Joker',key,true,'jfus_np_rarity_spawn')then return false end end;table.remove(s.credits,1);return true
end
add('pellesini','Bluessini','Destruir un comodín no Divino guarda su rareza y crea 2 Espectrales Negativas.||Cada 5 Espectrales usadas consume una carga para crear 2 comodines Negativos de esa rareza. {C:inactive}@Avance@{}|Cargas: @Cargas@.',{credits={},seen={},n=0,pending=0},function(s,c)if store(s,c)then neg(2,'bluessini')end;if spectral(c)then tick(s,'n',1,5,function(q)s.pending=s.pending+q end)end;if clean(c)then while s.pending>0 and #s.credits>0 do if not double_redeem(s,'bluessini')then break end;s.pending=s.pending-1 end end end,nil,{a('Cargas',function(s)return #s.credits end),nprog(5)})
add('pipine','Blupine','Otorga {C:red}+@Descartes@{} descartes por ronda.||Cada 20 cartas descartadas crea una Espectral Negativa. {C:inactive}@Avance@{}||Cada 5 Espectrales usadas añade 1 descarte. {C:inactive}@Uso@{}||{X:mult,C:white}@Multi@{} Multi.|Cada 25 Espectrales usadas duplica el XMulti. {C:inactive}@Doble@{}',{discards=5,x=2,n=0,u=0,d=0},function(s,c)if clean(c)and H.discard(c)then tick(s,'n',1,20,function(q)neg(q,'blupine')end)end;if spectral(c)then tick(s,'u',1,5,function(q)s.discards=s.discards+q end);tick(s,'d',1,25,function(q)s.x=H.times(s.x,2,q)end)end;if main(c)then return {xmult=s.x}end end,function(s)return {discards=s.discards}end,{a('Descartes',f('discards')),xl(),nprog(20),prog('u',5,'Uso'),prog('d',25,'Doble')})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('pompey','Blompey','Cada comodín a la derecha (incluido este) otorga {X:mult,C:white}@Factor@{} Multi.||Al seleccionar una ciega, crea una Espectral Negativa por cada 2 comodines considerados (mín. 1, máx. 10).||Cada Espectral usada suma 0,1 al XMulti por comodín.',{factor=2},function(s,c,card)if start(c)then neg(limit(units(right(card),2),1,10),'blompey')end;if spectral(c)then s.factor=s.factor+.1 end;if main(c)then return {xmult=H.times(1,s.factor,right(card))}end end,nil,{factor()})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,right(card))} end end
R[#R].copy_reward=function(s,c,card) if start(c)then neg(limit(units(right(card),2),1,10),'blompey') end end
add('silvio','Bluvio','Cada Reina en mano añade @Rep@ reactivaciones a los Reyes que anoten (máx. 20).||Cada 50 anotaciones de Reyes crea una Espectral Negativa. {C:inactive}@Avance@{}||Cada Espectral usada da {C:mult}+10 Multi{} permanente a todos los Reyes y Reinas.||Cada 10 Espectrales usadas añade 1 reactivación por Reina. {C:inactive}@Uso@{}',{reps=2,n=0,u=0},function(s,c)local r=qp(s,c);if r then return r end;if kings(c)then tick(s,'n',1,50,function(q)neg(q,'bluvio')end)end;if spectral(c)then H.buff_deck(function(p)return king(p)or queen(p)end,0,10,0);tick(s,'u',1,10,function(q)s.reps=s.reps+q end)end end,nil,{rlive(),nprog(50),prog('u',10,'Uso')})
add('taillefer','Bluetaille','{X:mult,C:white}@Multi@{} Multi.||Al derrotar un jefe, crea 1 Espectral Negativa.||Cada 5 Espectrales usadas multiplica el XMulti por 1,25. {C:inactive}@Crecimiento@{}||Se destruye tras @Restantes@ jefes.|Cada 15 Espectrales usadas añade 1 jefe de duración. {C:inactive}@Avance@{}||Antes de destruirse, crea 2 Espectrales Negativas.',{x=3,left=4,n=0,g=0},function(s,c,card)if spectral(c)then tick(s,'g',1,5,function(q)s.x=H.times(s.x,1.25,q)end);tick(s,'n',1,15,function(q)s.left=s.left+q end)end;if win(c)then neg(1,'bluetaille');s.left=s.left-1;if s.left<=0 then neg(2,'bluetaille_end');H.destroy({card})end end;if main(c)then return {xmult=s.x}end end,nil,{xl(),a('Restantes',f('left')),nprog(15),prog('g',5,'Crecimiento')});mortal()
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
R[#R].copy_reward=function(s,c,card) if win(c)then neg(1,'bluetaille') end end
add('talhak','Bluehak',gen(3)..'||Cada jefe derrotado permite elegir 5 Espectrales Negativas no secretas.||{X:mult,C:white}@Multi@{} Multi y {X:mult,C:white}@Exponente@{} al Multi final.||Cada 7 Espectrales de distinto nombre usadas duplica el XMulti y suma 0,05 al exponente. {C:inactive}@Avance@{}',{x=5,exponent=1,marks={},n=0},function(s,c)if start(c)then neg(3,'bluehak')end;if win(c)then specs(s,5)end;if spectral(c)then local k=spectralkey(c);if k and not s.marks[k]then s.marks[k]=true;s.n=s.n+1;if s.n>=7 then s.marks={};s.n=0;s.x=H.times(s.x,2,1);s.exponent=s.exponent+.05 end end end;if c.final_scoring_step then return H.exponent(s.exponent)end;if main(c)then return {xmult=s.x}end end,nil,{xl(),xp(),nprog(7)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
R[#R].copy_reward=function(s,c,card) if start(c)then neg(3,'bluehak') end;if win(c)then specs(s,5) end end
add('tarlton','Bluarlton','Otorga el {C:chips}@Proporción@{} de las fichas de la mano anterior ({C:chips}@Fichas@{}).||Cada Espectral usada aumenta la aportación un 100%.||'..gen(2)..'|Primera mano: 1.000 fichas de referencia.',{factor=2,previous=1000},function(s,c)prev(s,c,1000);if start(c)then neg(2,'bluarlton')end;if spectral(c)then s.factor=s.factor+1 end;if main(c)then return {chips=totalprev(s)}end end,nil,{pct('Proporción',function(s)return 100*s.factor end,'chips'),ch('Fichas',totalprev)})
R[#R].copy_score=function(s,c,card) if main(c) then return {chips=totalprev(s)} end end
R[#R].copy_reward=function(s,c,card) if start(c)then neg(2,'bluarlton') end end
add('toto','Blutoto','Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias y una Espectral Negativa.||{X:mult,C:white}@Multi@{} Multi.||Cada 10 Espectrales usadas añade 1 copia (máx. 20) y suma 2 al XMulti. {C:inactive}@Avance@{}',{copies=2,x=1,n=0},function(s,c)if external_tags(s,c,'jfus_blutoto')then neg(1,'blutoto')end;if spectral(c)then tick(s,'n',1,10,function(q)s.copies=cap(s.copies+q);s.x=s.x+2*q end)end;if main(c)then return {xmult=s.x}end end,nil,{a('Copias',f('copies')),xl(),nprog(10)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
local function bplain()return limit(units(plain(),2),1,10)end
add('you_zhan','Bluezhan','Cada comodín sin edición otorga {X:mult,C:white}@Factor@{} Multi.||Al seleccionar una ciega, crea @Cantidad@ Espectrales Negativas (1 por cada 2 comodines sin edición, mín. 1, máx. 10).||Cada Espectral usada suma 0,25 al XMulti por comodín.',{factor=3},function(s,c)if start(c)then neg(bplain(),'bluezhan')end;if spectral(c)then s.factor=s.factor+.25 end;if main(c)then return {xmult=H.times(1,s.factor,plain())}end end,nil,{factor(),a('Cantidad',bplain)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,plain())} end end
R[#R].copy_reward=function(s,c,card) if start(c)then neg(bplain(),'bluezhan') end end
return R
end
