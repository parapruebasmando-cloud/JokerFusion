return function(H)
local R={};local family='dor'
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
-- Snapshot the winning hand before it is discarded; only serializable counts are saved.
local function distinct(cards,pred)local seen,n={},0;for _,p in ipairs(cards or {})do if not seen[p] and pred(p) and not p.debuff then seen[p]=true;n=n+1 end end;return n end
local function snapshot(s,c)
 if start(c)then s.w_suits=0;s.w_queens=0;s.w_kings=0;s.w_stones=0;s.w_last=false end
 if clean(c)and (c.before or c.after)then s.w_suits=suits_of(c);s.w_queens=queens();s.w_kings=distinct(c.scoring_hand,king);s.w_stones=distinct(c.scoring_hand,H.stone);s.w_scored_queens=distinct(c.scoring_hand,queen);s.w_last=last()end
end
local function lw(s,c)return won(c)and (s.w_last or last())end
local function expo(c,n)if c.final_scoring_step then return H.exponent(n)end end
local function last_exp(c,n)if last()then return expo(c,n)end end
local function scale_live()return pct('Puntos',function(s)return 100*s.scale end)end
local function reduce(s,n,k)s.scale=s.scale*(1-n)^k end
local function difficulty(s,c)if start(c)then H.scale_boss(s.scale)end end
local function bossline(n)return 'Cada jefe derrotado reduce un '..n..'% los puntos de futuros jefes. ({C:attention}@Puntos@{} de los originales)'end
local function moneyless()return true end
local function dtext()return 'En la última mano, eleva el Multi final a {X:mult,C:white}@Exponente@{}.'end
local function xltext()return '{X:mult,C:white}@Multi@{} Multi.'end
local function allplain()return count()==plain()end
local function percentfactor()return pct('Proporción',function(s)return 100*s.factor end,'chips')end
local function ebase(s)return s.exponent end
local function esuffix(s,c,extra)return last_exp(c,s.exponent+extra)end
local function usedright(card)return right(card)end
local function ecap(n)return math.min(20,n)end
add('dor','D\'or²',dtext()..'||En las demás manos, eleva el Multi final a {X:mult,C:white}@Normal@{}.||Cada ciega ganada con la última mano suma 0,01 al exponente de esa mano.||Cada 10 victorias así suma 0,01 al exponente de las demás manos. {C:inactive}@Avance@{}',{exponent=1.08,normal=1,n=0},function(s,c) snapshot(s,c);if lw(s,c)then s.exponent=s.exponent+.01;tick(s,'n',1,10,function(q)s.normal=s.normal+.01*q end)end;return expo(c,last()and s.exponent or s.normal)end,nil,{xp(),v('Normal',f('normal'),'mult','^'),nprog(10)})
add('eulenspiegel','Eulendor',dtext()..'||'..bossline(5)..'||Cada jefe derrotado resta 0,02 al exponente (mín. ^1,02).||Cada ciega ganada con la última mano suma 0,01 al exponente.',{exponent=1.1,scale=1},function(s,c)snapshot(s,c);difficulty(s,c);if win(c)then reduce(s,.05,1);s.exponent=math.max(1.02,s.exponent-.02)end;if lw(s,c)then s.exponent=s.exponent+.01 end;return last_exp(c,s.exponent)end,nil,{xp(),scale_live()})
add('fantasio','Fantador','Cada palo diferente que anote otorga {X:mult,C:white}X1,3{} Multi.||En la última mano, eleva el Multi final a {X:mult,C:white}@Exponente@{} más 0,015 por palo que anote.||Ganar con la última mano y los 4 palos suma 0,01 al exponente base.',{exponent=1.03},function(s,c)snapshot(s,c);if lw(s,c)and s.w_suits==4 then s.exponent=s.exponent+.01 end;if main(c)then return {xmult=H.times(1,1.3,suits_of(c))}end;return esuffix(s,c,.015*(c.scoring_hand and suits_of(c)or s.w_suits or 0))end,nil,{xp()})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,1.3,suits_of(c))} end end
add('fortunato','Fortunor','Las cartas jugadas que no anoten se convierten en Piedras.||En la última mano, eleva el Multi final a {X:mult,C:white}^1,3{} más 0,15 por Piedra diferente que anote.||Cada anotación de una Piedra en la última mano le da {C:chips}+250 fichas{} y {C:mult}+25 Multi{} permanentes.',{},function(s,c)snapshot(s,c);if after(c)then stones(c)end;if score(c)and last()and H.stone(c.other_card)then buff(c.other_card,250,25,0)end;return last_exp(c,1.3+.15*(c.scoring_hand and distinct(c.scoring_hand,H.stone)or s.w_stones or 0))end,nil,{v('Exponente',function(s)return 1.3+.15*(s.w_stones or 0)end,'mult','^')})
add('guillaume',"Guilla d'Or",'Cada espacio de comodín vacío otorga {X:mult,C:white}X1,2{} Multi.||En la última mano, eleva el Multi final a {X:mult,C:white}@Exponente@{} (0,01 por espacio vacío, desde ^1,02).||Cada 3 jefes derrotados con menos de 5 comodines añade 1 espacio. {C:inactive}@Avance@{}',{joker_slots=0,n=0},function(s,c)if win(c)and count()<5 then tick(s,'n',1,3,function(q)s.joker_slots=s.joker_slots+q end) end;if main(c)then return {xmult=H.times(1,1.2,H.empty_slots())}end;return last_exp(c,1.02+.01*H.empty_slots())end,function(s)return {joker_slots=s.joker_slots}end,{v('Exponente',function()return 1.02+.01*H.empty_slots()end,'mult','^'),nprog(3)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,1.2,H.empty_slots())} end end
add('komar','Komador','Cada carta que anote otorga el {C:chips}@Proporción@{} de las fichas base de las demás cartas jugadas.||En la última mano, multiplica por 5 esa aportación y eleva el Multi final a {X:mult,C:white}^1,5{}.||Cada 10 ciegas ganadas con la última mano duplica la aportación. {C:inactive}@Avance@{}',{factor=1,n=0},function(s,c)snapshot(s,c);if lw(s,c)then tick(s,'n',1,10,function(q)s.factor=H.times(s.factor,2,q)end)end;if score(c)then return {chips=other(c,false)*s.factor*(last()and 5 or 1)}end;return last_exp(c,1.5)end,nil,{percentfactor(),nprog(10)})
add('nedda','Neddor','Cada Reina en mano otorga {X:mult,C:white}@Factor@{} Multi.||En la última mano, eleva el Multi final a {X:mult,C:white}@Exponente@{} (0,15 por Reina en mano, desde ^1,3).||Al ganar con la última mano, cada Reina en mano suma 0,25 al XMulti por Reina.',{factor=3},function(s,c)snapshot(s,c);if lw(s,c)then s.factor=s.factor+.25*(s.w_queens or queens())end;if H.held(c)and queen(c.other_card)then return {xmult=s.factor}end;return last_exp(c,1.3+.15*queens())end,nil,{factor(),v('Exponente',function()return 1.3+.15*queens()end,'mult','^')})
add('nichola',"Nichol d'Or",'Al comenzar la ronda, da {C:chips}+50 fichas{} y {C:mult}+10 Multi{} permanentes a todas las Reinas.||En la última mano, eleva el Multi final a {X:mult,C:white}^1,3{} más 0,1 por Reina diferente que anote.||Cada ciega ganada con la última mano añade 1 reactivación permanente a todas las Reinas.',{},function(s,c)snapshot(s,c);if start(c)then H.buff_deck(queen,50,10,0)end;if lw(s,c)then H.buff_deck(queen,0,0,1)end;return last_exp(c,1.3+.1*(c.scoring_hand and distinct(c.scoring_hand,queen)or s.w_scored_queens or 0))end,nil,{v('Exponente',function(s)return 1.3+.1*(s.w_scored_queens or 0)end,'mult','^')})
add('pellesini','Pellidor',dtext()..'||Destruir un comodín no Divino guarda su rareza.||Ganar con la última mano consume hasta 3 cargas para crear comodines Negativos de esas rarezas y suma 0,05 al exponente por carga. |Cargas: @Cargas@.',{exponent=1.3,credits={},seen={}},function(s,c)snapshot(s,c);store(s,c);if lw(s,c)then local old=#s.credits;redeem(s,3,'pellidor');s.exponent=s.exponent+.05*(old-#s.credits)end;return last_exp(c,s.exponent)end,nil,{xp(),a('Cargas',function(s)return #s.credits end)})
add('pipine','Pipidor','Otorga {C:red}+@Descartes@{} descartes por ronda.||En la última mano, eleva el Multi final a {X:mult,C:white}@Actual@{} (0,001 por carta descartada esta ronda, desde @Exponente@).||Cada 300 cartas descartadas suma 0,01 al exponente base y añade 1 descarte. {C:inactive}@Avance@{}',{discards=2,exponent=1.05,d=0,n=0},function(s,c)if start(c)then s.d=0 end;if clean(c)and H.discard(c)then s.d=s.d+1;tick(s,'n',1,300,function(q)s.exponent=s.exponent+.01*q;s.discards=s.discards+q end)end;return last_exp(c,s.exponent+.001*s.d)end,function(s)return {discards=s.discards}end,{a('Descartes',f('discards')),xp(),v('Actual',function(s)return s.exponent+.001*s.d end,'mult','^'),nprog(300)})
add('pompey','Pompedor','Cada comodín a la derecha (incluido este) otorga {X:mult,C:white}@Factor@{} Multi.||En la última mano, eleva el Multi final a {X:mult,C:white}@Exponente@{} (0,15 por comodín considerado, desde ^1,3).||Cada 5 ciegas ganadas con la última mano suma 0,5 al XMulti por comodín. {C:inactive}@Avance@{}',{factor=2,n=0},function(s,c,card)snapshot(s,c);if lw(s,c)then tick(s,'n',1,5,function(q)s.factor=s.factor+.5*q end)end;if main(c)then return {xmult=H.times(1,s.factor,right(card))}end;return last_exp(c,1.3+.15*right(card))end,nil,{factor(),v('Exponente',function(s,card)return 1.3+.15*right(card)end,'mult','^'),nprog(5)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,right(card))} end end
add('silvio','Silvior','Cada Reina en mano añade 2 reactivaciones a los Reyes que anoten (5 en la última mano; máx. 20).||En la última mano, eleva el Multi final a {X:mult,C:white}^1,3{} más 0,1 por Rey diferente que anote.||Ganar con la última mano da {C:mult}+25 Multi{} permanente a todos los Reyes y Reinas.',{},function(s,c)snapshot(s,c);if rep(c)and king(c.other_card)then return rr((last()and 5 or 2)*queens())end;if lw(s,c)then H.buff_deck(function(p)return king(p)or queen(p)end,0,25,0)end;return last_exp(c,1.3+.1*(c.scoring_hand and distinct(c.scoring_hand,king)or s.w_kings or 0))end,nil,{v('Exponente',function(s)return 1.3+.1*(s.w_kings or 0)end,'mult','^')})
add('taillefer',"Taille d'Or",xltext()..'||Cada mano jugada suma 0,1 al XMulti.||'..dtext()..'||Se destruye tras @Restantes@ jefes.||Cada 10 ciegas ganadas con la última mano añade 1 jefe de duración y suma 0,015 al exponente. {C:inactive}@Avance@{}',{x=3,exponent=1.05,left=4,n=0},function(s,c,card)snapshot(s,c);if after(c)then s.x=s.x+.1 end;if lw(s,c)then tick(s,'n',1,10,function(q)s.left=s.left+q;s.exponent=s.exponent+.015*q end)end;expire(s,c,card);if main(c)then return {xmult=s.x}end;return last_exp(c,s.exponent)end,nil,{xl(),xp(),a('Restantes',f('left')),nprog(10)});mortal()
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('talhak','Talhador',dtext()..'||Cada Espectral usada suma 0,005 al exponente.||Cada jefe derrotado permite elegir 1 Espectral Negativa no secreta (2 si ganas con la última mano).',{exponent=1.04},function(s,c)snapshot(s,c);if spectral(c)then s.exponent=s.exponent+.005 end;if win(c)then specs(s,lw(s,c)and 2 or 1)end;return last_exp(c,s.exponent)end,nil,{xp()})
add('tarlton',"Tarl d'Or",'Otorga el {C:chips}@Proporción@{} de las fichas de la mano anterior ({C:chips}@Fichas@{}).||En la última mano, duplica esa aportación y eleva el Multi final a {X:mult,C:white}@Exponente@{}.||Cada ciega ganada con la última mano suma 1% a la aportación (máx. 25%) y 0,005 al exponente.|Primera mano: 1.000 fichas de referencia.',{factor=.1,previous=1000,exponent=1.05},function(s,c)snapshot(s,c);prev(s,c,1000);if lw(s,c)then s.factor=math.min(.25,s.factor+.01);s.exponent=s.exponent+.005 end;if main(c)then return {chips=totalprev(s)*(last()and 2 or 1)}end;return last_exp(c,s.exponent)end,nil,{percentfactor(),ch('Fichas',totalprev),xp()})
R[#R].copy_score=function(s,c,card) if main(c) then return {chips=totalprev(s)*(last()and 2 or 1)} end end
add('toto','Totodor',dtext()..'||Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias y suma 0,025 al exponente.||Cada 5 ciegas ganadas con la última mano añade 1 copia (máx. 20). {C:inactive}@Avance@{}',{copies=2,exponent=1.3,n=0},function(s,c)snapshot(s,c);if external_tags(s,c,'jfus_totodor')then s.exponent=s.exponent+.025 end;if lw(s,c)then tick(s,'n',1,5,function(q)s.copies=cap(s.copies+q)end)end;return last_exp(c,s.exponent)end,nil,{xp(),a('Copias',f('copies')),nprog(5)})
add('you_zhan',"D'Orzhan",'Cada comodín sin edición otorga {X:mult,C:white}X1,3{} Multi.||En la última mano, eleva el Multi final a {X:mult,C:white}@Actual@{} (0,01 por comodín sin edición, desde @Exponente@).||Ganar con la última mano y solo comodines sin edición suma 0,005 al exponente base.',{exponent=1.03},function(s,c)snapshot(s,c);if lw(s,c)and allplain()then s.exponent=s.exponent+.005 end;if main(c)then return {xmult=H.times(1,1.3,plain())}end;return last_exp(c,s.exponent+.01*plain())end,nil,{xp(),v('Actual',function(s)return s.exponent+.01*plain()end,'mult','^')})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,1.3,plain())} end end
family='eulenspiegel'
add('eulenspiegel','Eulenspiegel²',xltext()..'||Cada mano jugada suma @Ganancia@ al XMulti.||'..bossline(5)..'||Cada jefe derrotado reduce el XMulti un 25% (mín. X1) y multiplica su futura ganancia por 1,15.',{x=5,gain=.1,scale=1},function(s,c)difficulty(s,c);if after(c)then s.x=s.x+s.gain end;if win(c)then reduce(s,.05,1);s.x=math.max(1,s.x*.75);s.gain=H.times(s.gain,1.15,1) end;if main(c)then return {xmult=s.x}end end,nil,{xl(),a('Ganancia',f('gain')),scale_live()})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('fantasio','Fantaspiegel','Cada palo diferente que anote otorga {X:mult,C:white}@Factor@{} Multi.||Cada jefe derrotado reduce un 7% los puntos de futuros jefes por cada palo que anote en la mano ganadora. ({C:attention}@Puntos@{} de los originales)||Después pierde un 25% del XMulti por palo (mín. X1).||Cada mano en la que anoten los 4 palos suma 0,5 al XMulti por palo.',{factor=5,scale=1},function(s,c)snapshot(s,c);difficulty(s,c);if after(c)and s.w_suits==4 then s.factor=s.factor+.5 end;if win(c)then reduce(s,.07,s.w_suits or 0);s.factor=math.max(1,s.factor*.75)end;if main(c)then return {xmult=H.times(1,s.factor,suits_of(c))}end end,nil,{factor(),scale_live()})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,suits_of(c))} end end
add('fortunato','Fortunspiegel','Las cartas jugadas que no anoten se convierten en Piedras.||{X:mult,C:white}@Multi@{} Multi.||Cada anotación de una Piedra suma 0,5 al XMulti.||Cada jefe derrotado destruye hasta 5 Piedras fuera de la mano y reduce un 10% los puntos de futuros jefes por Piedra destruida. ({C:attention}@Puntos@{} de los originales)',{x=10,scale=1},function(s,c)difficulty(s,c);if after(c)then stones(c)end;if score(c)and H.stone(c.other_card)then s.x=s.x+.5 end;if win(c)then local inhand={};for _,p in ipairs(held())do inhand[p]=true end;local pool=H.cards(G.playing_cards,function(p)return H.stone(p)and not inhand[p]and not p.jfus_destroy_pending and not(p.ability and(p.ability.eternal or p.ability.jfus_lineage_anchor))and not(SMODS.is_eternal and SMODS.is_eternal(p,{destroying_cards=true}))end);local cards=H.pick(pool,5,'fortunspiegel');if #cards>0 and H.destroy(cards)then reduce(s,.1,#cards)end end;if main(c)then return {xmult=s.x}end end,nil,{xl(),scale_live()})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('guillaume','Guillenspiegel','Cada espacio vacío otorga {X:mult,C:white}@Factor@{} Multi.||Cada 3 jefes derrotados con menos de 5 comodines añade 1 espacio y reduce un 5% los puntos de futuros jefes. ({C:attention}@Puntos@{} de los originales)||Al derrotar un jefe resta 0,05 al XMulti por espacio (mín. X1).||Cada 50 manos jugadas suma 0,05 al XMulti por espacio. {C:inactive}@Avance@{}',{factor=1.3,scale=1,joker_slots=0,n=0,b=0},function(s,c)difficulty(s,c);if win(c)then if count()<5 then tick(s,'b',1,3,function(q)s.joker_slots=s.joker_slots+q;reduce(s,.05,q)end)end;s.factor=math.max(1,s.factor-.05)end;if after(c)then tick(s,'n',1,50,function(q)s.factor=s.factor+.05*q end)end;if main(c)then return {xmult=H.times(1,s.factor,H.empty_slots())}end end,function(s)return {joker_slots=s.joker_slots}end,{factor(),scale_live(),nprog(50)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,H.empty_slots())} end end
add('komar','Komaspiegel','Cada carta que anote otorga el {C:chips}@Proporción@{} de las fichas base de las demás cartas jugadas.||'..bossline(25)..'||Cada jefe derrotado disminuye la aportación un 25% (mín. 100%).||Cada 50 anotaciones aumenta la aportación un 100%. {C:inactive}@Avance@{}',{factor=5,scale=1,n=0},function(s,c)difficulty(s,c);if win(c)then reduce(s,.25,1);s.factor=math.max(1,s.factor*.75)end;if score(c)then tick(s,'n',1,50,function(q)s.factor=s.factor+q end);return {chips=other(c,false)*s.factor}end end,nil,{percentfactor(),scale_live(),nprog(50)})
add('nedda','Neddenspiegel','Cada Reina en mano otorga {X:mult,C:white}@Factor@{} Multi.||Cada jefe derrotado reduce un 5% los puntos de futuros jefes por Reina en mano al ganar. ({C:attention}@Puntos@{} de los originales)||Después pierde un 20% del XMulti por Reina (mín. X1).||Cada anotación de una Reina suma 0,1 al XMulti por Reina.',{factor=5,scale=1},function(s,c)snapshot(s,c);difficulty(s,c);if win(c)then reduce(s,.05,s.w_queens or queens());s.factor=math.max(1,s.factor*.8)end;if score(c)and queen(c.other_card)then s.factor=s.factor+.1 end;if H.held(c)and queen(c.other_card)then return {xmult=s.factor}end end,nil,{factor(),scale_live()})
add('nichola','Nicholenspiegel','Al comenzar la ronda, da {C:chips}@Fichas@{} fichas y {C:mult}@Multi@{} Multi permanentes a todas las Reinas.||Cada jefe derrotado reduce un 3% los puntos de futuros jefes por Reina en el mazo. ({C:attention}@Puntos@{} de los originales)||Después reduce un 25% las futuras bonificaciones.||Cada 50 anotaciones de Reinas duplica las futuras bonificaciones. {C:inactive}@Avance@{}',{chips=100,mult=20,scale=1,n=0},function(s,c)difficulty(s,c);if start(c)then H.buff_deck(queen,s.chips,s.mult,0)end;if win(c)then reduce(s,.03,#H.cards(G.playing_cards,queen));s.chips=s.chips*.75;s.mult=s.mult*.75 end;if score(c)and queen(c.other_card)then tick(s,'n',1,50,function(q)s.chips=H.times(s.chips,2,q);s.mult=H.times(s.mult,2,q)end)end end,nil,{ch('Fichas',f('chips')),m('Multi',f('mult')),scale_live(),nprog(50)})
add('pellesini','Pellespiegel','Destruir un comodín no Divino guarda su rareza.||Cada jefe derrotado consume hasta 5 cargas para crear comodines Negativos de esas rarezas.||Cada carga consumida reduce un 5% los puntos de futuros jefes. ({C:attention}@Puntos@{} de los originales)|Cargas: @Cargas@.',{scale=1,credits={},seen={}},function(s,c)difficulty(s,c);store(s,c);if win(c)then local old=#s.credits;redeem(s,5,'pellespiegel');reduce(s,.05,old-#s.credits)end end,nil,{scale_live(),a('Cargas',function(s)return #s.credits end)})
add('pipine','Pipenspiegel','Otorga {C:red}+@Descartes@{} descartes por ronda.||'..xltext()..'||Cada carta descartada suma @Ganancia@ al XMulti.||'..bossline(25)..'||Cada jefe derrotado pierde un 30% del XMulti (mín. X1).||Cada 100 cartas descartadas añade 1 descarte y duplica la futura ganancia de XMulti. {C:inactive}@Avance@{}',{discards=5,x=20,gain=.5,scale=1,n=0},function(s,c)difficulty(s,c);if clean(c)and H.discard(c)then s.x=s.x+s.gain;tick(s,'n',1,100,function(q)s.discards=s.discards+q;s.gain=H.times(s.gain,2,q)end)end;if win(c)then reduce(s,.25,1);s.x=math.max(1,s.x*.7)end;if main(c)then return {xmult=s.x}end end,function(s)return {discards=s.discards}end,{a('Descartes',f('discards')),xl(),a('Ganancia',f('gain')),scale_live(),nprog(100)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('pompey','Pompenspiegel','Cada comodín a la derecha (incluido este) otorga {X:mult,C:white}@Factor@{} Multi.||Cada jefe derrotado reduce un 5% los puntos de futuros jefes por comodín considerado. ({C:attention}@Puntos@{} de los originales)||Después pierde un 20% del XMulti por comodín (mín. X1).||Cada 10 manos jugadas suma 0,5 al XMulti por comodín. {C:inactive}@Avance@{}',{factor=4,scale=1,n=0},function(s,c,card)difficulty(s,c);if win(c)then reduce(s,.05,right(card));s.factor=math.max(1,s.factor*.8)end;if after(c)then tick(s,'n',1,10,function(q)s.factor=s.factor+.5*q end)end;if main(c)then return {xmult=H.times(1,s.factor,right(card))}end end,nil,{factor(),scale_live(),nprog(10)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,right(card))} end end
add('silvio','Silvispiegel','Cada Reina en mano añade @Rep@ reactivaciones a los Reyes que anoten (máx. 20).||Cada jefe derrotado reduce un 5% los puntos de futuros jefes por Rey diferente que anote al ganar. ({C:attention}@Puntos@{} de los originales)||Después pierde 1 reactivación por Reina (mín. 1).||Cada 50 anotaciones de Reyes recupera 1 reactivación por Reina. {C:inactive}@Avance@{}',{reps=3,scale=1,n=0},function(s,c)snapshot(s,c);difficulty(s,c);if win(c)then reduce(s,.05,s.w_kings or 0);s.reps=math.max(1,s.reps-1)end;if kings(c)then tick(s,'n',1,50,function(q)s.reps=cap(s.reps+q)end)end;return qp(s,c)end,nil,{rlive(),scale_live(),nprog(50)})
-- This recipe's reduction belongs to the run, not the host. The global context applies it once per boss.
add('taillefer','Taillespiegel',xltext()..'||Cada mano jugada suma 0,1 al XMulti.||Cada jefe derrotado reduce un 5% los puntos de futuros jefes de forma permanente y reduce el XMulti un 25% (mín. X1).||Se destruye tras @Restantes@ jefes.||Cada 100 manos jugadas añade 1 jefe de duración. {C:inactive}@Avance@{}',{x=5,left=4,n=0},function(s,c,card)if after(c)then s.x=s.x+.1;tick(s,'n',1,100,function(q)s.left=s.left+q end)end;if win(c)then G.GAME.jfus_permanent_boss_factor=(G.GAME.jfus_permanent_boss_factor or 1)*.95;s.x=math.max(1,s.x*.75) end;expire(s,c,card);if main(c)then return {xmult=s.x}end end,nil,{xl(),a('Restantes',f('left')),nprog(100)});mortal()
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('talhak','Eulenhak',xltext()..'||Cada jefe derrotado permite elegir 3 Espectrales Negativas no secretas.||Cada Espectral usada almacena 1 carga ritual y suma 1 al XMulti.||Cada jefe derrotado consume hasta 10 cargas y reduce un 5% los puntos de futuros jefes por carga. ({C:attention}@Puntos@{} de los originales)|Cargas: @Cargas@.',{x=5,scale=1,charges=0},function(s,c)difficulty(s,c);if spectral(c)then s.charges=s.charges+1;s.x=s.x+1 end;if win(c)then specs(s,3);local n=math.min(10,s.charges);s.charges=s.charges-n;reduce(s,.05,n)end;if main(c)then return {xmult=s.x}end end,nil,{xl(),scale_live(),a('Cargas',f('charges'))})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('tarlton','Tarlspiegel','Otorga el {C:chips}@Proporción@{} de las fichas de la mano anterior ({C:chips}@Fichas@{}).||Cada mano jugada aumenta la aportación un 25%.||'..bossline(25)..'||Cada jefe derrotado reduce la aportación a la mitad (mín. 100%).|Primera mano: 1.000 fichas de referencia.',{factor=5,scale=1,previous=1000},function(s,c)difficulty(s,c);prev(s,c,1000);if after(c)then s.factor=s.factor+.25 end;if win(c)then reduce(s,.25,1);s.factor=math.max(1,s.factor*.5)end;if main(c)then return {chips=totalprev(s)}end end,nil,{percentfactor(),ch('Fichas',totalprev),scale_live()})
R[#R].copy_score=function(s,c,card) if main(c) then return {chips=totalprev(s)} end end
add('toto','Eulentoto','Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias.||'..bossline(25)..'||Cada jefe derrotado resta 1 copia (mín. 1).||Cada 5 etiquetas externas obtenidas añade 1 copia (máx. 20). {C:inactive}@Avance@{}',{copies=5,scale=1,n=0},function(s,c)difficulty(s,c);if win(c)then reduce(s,.25,1);s.copies=math.max(1,s.copies-1)end;if external_tags(s,c,'jfus_eulentoto')then tick(s,'n',1,5,function(q)s.copies=cap(s.copies+q)end)end end,nil,{a('Copias',f('copies')),scale_live(),nprog(5)})
add('you_zhan','Eulenzhan','Cada comodín sin edición otorga {X:mult,C:white}@Factor@{} Multi.||Cada jefe derrotado con solo comodines sin edición reduce un 5% los puntos de futuros jefes por comodín. ({C:attention}@Puntos@{} de los originales)||Después pierde un 20% del XMulti por comodín (mín. X1).||Cada 5 manos jugadas con solo comodines sin edición suma 0,5 al XMulti por comodín. {C:inactive}@Avance@{}',{factor=5,scale=1,n=0},function(s,c)difficulty(s,c);if win(c)and allplain()then reduce(s,.05,count());s.factor=math.max(1,s.factor*.8)end;if after(c)and allplain()then tick(s,'n',1,5,function(q)s.factor=s.factor+.5*q end)end;if main(c)then return {xmult=H.times(1,s.factor,plain())}end end,nil,{factor(),scale_live(),nprog(5)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor,plain())} end end
return R
end
