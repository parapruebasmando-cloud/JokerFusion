return function(H)
local R={};local family='fantasio'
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
local function four(c)return suits_of(c)==4 end
local function suited(p)return not H.stone(p) and p.base and ({Hearts=true,Spades=true,Diamonds=true,Clubs=true})[p.base.suit] and not p.debuff end
local function filtered(c,pred)local out={};for _,p in ipairs(c.scoring_hand or {})do if pred(p) then out[#out+1]=p end end;return out end
local function heldqueens()return H.cards(G and G.hand,function(p)return queen(p) and not p.debuff end)end
local function marks(s,p)if suited(p) then s.marks[p.base.suit]=true end;local n=0;for _ in pairs(s.marks)do n=n+1 end;if n==4 then s.marks={};return true end end
local function marklive()return a('Palos',function(s)local n=0;for _ in pairs(s.marks)do n=n+1 end;return '('..n..'/4)'end)end
local function pctf()return pct('Proporción',function(s)return 100*s.factor end,'chips')end
local function basic(p)local d=H.center(p);return d and (d.key=='c_base' or d.set=='Default')end
local function convert(n,key)for _,p in ipairs(H.pick(H.cards(G.playing_cards,basic),n,key))do stone(p)end end
local function stonecount()return #H.cards(G.playing_cards,H.stone)end
local function stonebuff(ch,m,r)H.buff_deck(H.stone,ch,m,r)end
local function inhand(c)return H.held(c)end
local function sscore(c)return score(c) and H.stone(c.other_card)end
local function sp()return 'Las cartas jugadas que no anoten se convierten en Piedras.'end
local function stdesc()return '{X:mult,C:white}@Factor@{} Multi por cada Piedra que anote.'end
local function mf(s,n)return H.times(1,s.factor,n)end
local function boss_snapshot(s,c)if start(c)then s.four=false end;if after(c)then s.four=four(c) end end
local function creditslive()return a('Cargas',function(s)return #s.credits end)end
local function redeem_pair(s,n,key)
 table.sort(s.credits,function(a,b)local x,y=rarity(a),rarity(b);return (type(x)=='number'and x or 0)>(type(y)=='number'and y or 0)end)
 for _=1,n do local r=s.credits[1];if not r then break end;local pool=H.pool('Joker',function(d)return not d.jfus_divine and d.rarity~='jfus_divine' and rarity(d.rarity)==rarity(r)end);if #pool==0 then break end;local made=0;for j=1,2 do local k=H.pick(pool,1,key..j)[1];if k and H.spawn('Joker',k,true,'jfus_np_rarity_spawn')then made=made+1 end end;if made>0 then table.remove(s.credits,1)else break end end
end
add('fantasio','Fantasio²','Cada carta que anote otorga {X:mult,C:white}@Factor@{} Multi por cada palo diferente que anote.||Cada 10 manos con los 4 palos suma 0,5 al XMulti por palo. {C:inactive}@Avance@{}',{factor=2,n=0},function(s,c)if after(c)and four(c)then tick(s,'n',1,10,function(q)s.factor=s.factor+.5*q end)end;if score(c)then return {xmult=mf(s,suits_of(c))}end end,nil,{factor(),nprog(10)})
add('fortunato','Fantunato',sp()..'||Cada Piedra que anote otorga {X:mult,C:white}X2{} Multi por cada palo diferente que anote.||Si anotan los 4 palos y una Piedra, todas las Piedras ganan {C:chips}+100{} fichas y {C:mult}+25{} Multi permanentes.',{},function(s,c)if sscore(c)then return {xmult=H.times(1,2,suits_of(c))}end;if after(c)then local n=#filtered(c,H.stone);if four(c)and n>0 then stonebuff(100,25,0)end;stones(c)end end,nil,{a('Piedras',stonecount)})
add('guillaume','Fantillaume','Cada palo diferente que anote otorga {X:mult,C:white}@Factor@{} Multi (X3 + 0,5 por espacio vacío).||Cada jefe derrotado con menos de 5 comodines añade 2 espacios, o 4 si anotaron los 4 palos.',{joker_slots=0,four=false},function(s,c)boss_snapshot(s,c);if win(c)and count()<5 then s.joker_slots=s.joker_slots+(s.four and 4 or 2)end;if main(c)then return {xmult=H.times(1,3+.5*H.empty_slots(),suits_of(c))}end end,function(s)return {joker_slots=s.joker_slots}end,{x('Factor',function()return 3+.5*H.empty_slots()end),a('Espacios',f('joker_slots'))})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,3+.5*H.empty_slots(),suits_of(c))} end end
add('komar','Fantomar','Cada carta que anote otorga el {C:chips}@Proporción@{} de las fichas base de las otras cartas jugadas, más 100% por palo diferente que anote.||Cada 25 manos con los 4 palos duplica la aportación base. {C:inactive}@Avance@{}',{factor=1,n=0},function(s,c)if after(c)and four(c)then tick(s,'n',1,25,function(q)s.factor=H.times(s.factor,2,q)end)end;if score(c)then return {chips=other(c,false)*(s.factor+suits_of(c))}end end,nil,{pctf(),nprog(25)})
add('nedda','Fantadda','Cada Reina en mano otorga {X:mult,C:white}@Factor@{} Multi.||Cada palo diferente entre las Reinas en mano otorga otro {X:mult,C:white}@Factor@{} Multi.||Cada 10 manos con los 4 palos entre las Reinas suma 1 a ambos XMulti. {C:inactive}@Avance@{}',{factor=3,n=0},function(s,c)local n=suits(heldqueens());if after(c)and n==4 then tick(s,'n',1,10,function(q)s.factor=s.factor+q end)end;if inhand(c)and queen(c.other_card)then return {xmult=s.factor}end;if main(c)then return {xmult=mf(s,n)}end end,nil,{factor(),nprog(10)})
add('nichola','Fantachola','Al comenzar cada ronda, todas las Reinas ganan {C:chips}@Fichas@{} fichas y {C:mult}@Multi@{} Multi permanentes.||Anotar una Reina marca su palo. Al reunir los 4 palos, duplica futuras bonificaciones y añade 1 reactivación permanente a todas las Reinas. {C:inactive}@Palos@{}',{chips=25,mult=5,marks={}},function(s,c)if start(c)then H.buff_deck(queen,s.chips,s.mult,0)end;if score(c)and queen(c.other_card)and marks(s,c.other_card)then s.chips=s.chips*2;s.mult=s.mult*2;H.buff_deck(queen,0,0,1)end end,nil,{ch('Fichas',f('chips')),m('Multi',f('mult')),marklive()})
add('pellesini','Fantassini','Destruir un comodín no Divino guarda su rareza.||Cada 5 manos con los 4 palos consume 1 carga para crear 2 comodines Negativos de esa rareza. {C:inactive}@Avance@{}|Cargas: @Cargas@.',{credits={},seen={},n=0},function(s,c)store(s,c);if after(c)and four(c)then tick(s,'n',1,5,function(q)redeem_pair(s,q,'fantassini')end)end end,nil,{creditslive(),nprog(5)})
add('pipine','Fantapine','Otorga {C:red}+@Descartes@{} descartes por ronda.||Cada palo diferente que anote otorga {X:mult,C:white}@Factor@{} Multi.||Descartar cartas de los 4 palos suma 0,25 al XMulti por palo. {C:inactive}@Palos@{}||Cada 10 colecciones añade 1 descarte. {C:inactive}@Avance@{}',{discards=5,factor=2,marks={},n=0},function(s,c)if clean(c)and H.discard(c)and marks(s,c.other_card)then s.factor=s.factor+.25;tick(s,'n',1,10,function(q)s.discards=s.discards+q end)end;if main(c)then return {xmult=mf(s,suits_of(c))}end end,function(s)return {discards=s.discards}end,{a('Descartes',f('discards')),factor(),marklive(),nprog(10)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=mf(s,suits_of(c))} end end
add('pompey','Fantompey','Cada comodín a la derecha (incluido este) otorga {X:mult,C:white}@Factor@{} Multi, más 0,5 por palo diferente que anote.||Cada 25 manos con los 4 palos suma 0,25 al XMulti base. {C:inactive}@Avance@{}',{factor=1.5,n=0},function(s,c,card)if after(c)and four(c)then tick(s,'n',1,25,function(q)s.factor=s.factor+.25*q end)end;if main(c)then return {xmult=H.times(1,s.factor+.5*suits_of(c),right(card))}end end,nil,{factor(),nprog(25)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,s.factor+.5*suits_of(c),right(card))} end end
add('silvio','Fantasilvio','Cada Reina en mano añade @Rep@ reactivaciones a los Reyes que anoten.||Un Rey que comparta palo con una Reina en mano recibe otras 3 reactivaciones (máx. 20 total).||Cada 100 anotaciones de Reyes añade 1 reactivación por Reina. {C:inactive}@Avance@{}',{reps=2,n=0},function(s,c)if kings(c)then tick(s,'n',1,100,function(q)s.reps=s.reps+q end)end;if rep(c)and king(c.other_card)then local extra=0;for _,p in ipairs(heldqueens())do if suited(p)and suited(c.other_card)and p.base.suit==c.other_card.base.suit then extra=3;break end end;return rr(s.reps*queens()+extra)end end,nil,{rlive(),nprog(100)})
add('taillefer','Fantaille','Cada palo diferente que anote otorga {X:mult,C:white}@Factor@{} Multi.||Cada mano jugada suma 0,25 al XMulti por palo.||Se destruye tras @Restantes@ jefes.||Cada 25 manos con los 4 palos añade 1 jefe de duración y duplica el XMulti por palo. {C:inactive}@Avance@{}',{factor=5,left=4,n=0},function(s,c,card)if after(c)then s.factor=s.factor+.25;if four(c)then tick(s,'n',1,25,function(q)s.left=s.left+q;s.factor=H.times(s.factor,2,q)end)end end;expire(s,c,card);if main(c)then return {xmult=mf(s,suits_of(c))}end end,nil,{factor(),a('Restantes',f('left')),nprog(25)});mortal()
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=mf(s,suits_of(c))} end end
add('talhak','Fantahak','Cada palo diferente que anote otorga {X:mult,C:white}@Factor@{} Multi.||Cada mano con los 4 palos almacena 1 carga ritual.||Cada jefe consume hasta 10 cargas para elegir Espectrales Negativas no secretas.||Cada Espectral usada suma 0,25 al XMulti por palo.|Cargas: @Cargas@.',{factor=2,charges=0},function(s,c)if after(c)and four(c)then s.charges=s.charges+1 end;if win(c)then local n=math.min(10,s.charges);s.charges=s.charges-n;specs(s,n)end;if spectral(c)then s.factor=s.factor+.25 end;if main(c)then return {xmult=mf(s,suits_of(c))}end end,nil,{factor(),a('Cargas',f('charges'))})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=mf(s,suits_of(c))} end end
add('tarlton','Fantalton','Cada palo diferente que anote otorga el {C:chips}@Proporción@{} de las fichas de la mano anterior ({C:chips}@Fichas@{} por palo).||Cada 10 manos con los 4 palos aumenta la aportación por palo un 25%. {C:inactive}@Avance@{}|Primera mano: 1.000 fichas de referencia.',{factor=.5,previous=1000,n=0},function(s,c)prev(s,c,1000);if after(c)and four(c)then tick(s,'n',1,10,function(q)s.factor=s.factor+.25*q end)end;if main(c)then return {chips=totalprev(s)*suits_of(c)}end end,nil,{pctf(),ch('Fichas',totalprev),nprog(10)})
R[#R].copy_score=function(s,c,card) if main(c) then return {chips=totalprev(s)*suits_of(c)} end end
add('toto','Fantoto','Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias.||Cada 10 manos con los 4 palos añade 1 copia (máx. 20). {C:inactive}@Avance@{}||Cada palo diferente que anote otorga {X:mult,C:white}@Factor@{} Multi.||Cada etiqueta externa suma 0,1 al XMulti por palo.',{copies=2,factor=2,n=0},function(s,c)if external_tags(s,c,'fantoto')then s.factor=s.factor+.1 end;if after(c)and four(c)then tick(s,'n',1,10,function(q)s.copies=cap(s.copies+q)end)end;if main(c)then return {xmult=mf(s,suits_of(c))}end end,nil,{a('Copias',f('copies')),factor(),nprog(10)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=mf(s,suits_of(c))} end end
add('you_zhan','Fantazhan','Cada comodín sin edición otorga {X:mult,C:white}@Factor@{} Multi, más 0,5 por palo diferente que anote sin edición.||Cada 25 manos con los 4 palos sin edición suma 0,25 al XMulti base. {C:inactive}@Avance@{}',{factor=2,n=0},function(s,c)local n=suits(filtered(c,function(p)return not p.edition end));if after(c)and n==4 then tick(s,'n',1,25,function(q)s.factor=s.factor+.25*q end)end;if main(c)then return {xmult=H.times(1,s.factor+.5*n,plain())}end end,nil,{factor(),nprog(25)})
family='fortunato'
add('fortunato','Fortunato²','Las cartas jugadas que no anoten se convierten en Piedras y ganan {C:chips}@Conversión@{} fichas permanentes.||'..stdesc()..' Gana además {C:chips}@Fichas@{} fichas permanentes al anotar.||Cada 100 anotaciones de Piedras suma 0,5 al XMulti y duplica futuras mejoras de fichas. {C:inactive}@Avance@{}',{factor=3,chips=25,convert=100,n=0},function(s,c)if after(c)then local scored={};for _,p in ipairs(c.scoring_hand or {})do scored[p]=true end;for _,p in ipairs(c.full_hand or {})do if not scored[p]then stone(p);buff(p,s.convert,0,0)end end end;if sscore(c)then buff(c.other_card,s.chips,0,0);tick(s,'n',1,100,function(q)s.factor=s.factor+.5*q;s.chips=H.times(s.chips,2,q);s.convert=H.times(s.convert,2,q)end);return {xmult=s.factor}end end,nil,{factor(),ch('Fichas',f('chips')),ch('Conversión',f('convert')),nprog(100)})
add('guillaume','Fortillaume','Cada espacio vacío otorga {X:mult,C:white}X1,2{} Multi.||'..sp()..'||Cada nuevo múltiplo de 25 Piedras en el mazo añade 1 espacio de comodín.||Cada 3 jefes derrotados con menos de 5 comodines añade 1 espacio. Cada jefe válido da {C:chips}+25{} fichas permanentes a todas las Piedras.',{joker_slots=0,high=0,n=0},function(s,c)if after(c)then stones(c)end;if clean(c)then local n=units(stonecount(),25);if n>s.high then s.joker_slots=s.joker_slots+n-s.high;s.high=n end end;if win(c)and count()<5 then s.n=(s.n or 0)+1;if s.n%3==0 then s.joker_slots=s.joker_slots+1 end;stonebuff(25,0,0)end;if main(c)then return {xmult=H.times(1,1.2,H.empty_slots())}end end,function(s)return {joker_slots=s.joker_slots}end,{a('Piedras',stonecount),a('Espacios',f('joker_slots'))})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,1.2,H.empty_slots())} end end
add('komar','Fortumar','Cada Piedra que anote otorga el {C:chips}@Proporción@{} de las fichas base de las otras cartas jugadas y conserva un 10% permanentemente al terminar la mano.||'..sp()..'||Cada 100 anotaciones de Piedras aumenta la aportación un 100%. {C:inactive}@Avance@{}',{factor=3,n=0,pending={}},function(s,c)if sscore(c)then local z=other(c,false)*s.factor;local id=tostring(c.other_card.playing_card or '');if id~='' then s.pending[id]=(s.pending[id] or 0)+z*.1 end;tick(s,'n',1,100,function(q)s.factor=s.factor+q end);return {chips=z}end;if after(c)then for _,p in ipairs(G.playing_cards or {})do local z=s.pending[tostring(p.playing_card or '')];if z then buff(p,z,0,0)end end;s.pending={};stones(c)end end,nil,{pctf(),nprog(100)})
add('nedda','Fortunedda','Cada Reina en mano otorga {X:mult,C:white}@Factor@{} Multi.||Cada Piedra que anote otorga {X:mult,C:white}@Piedra@{} Multi (X1 + 0,5 por Reina en mano).||Cada anotación de una Piedra da {C:mult}+5{} Multi permanente a todas las Reinas.||Cada 100 anotaciones de Piedras suma 0,5 al XMulti por Reina. {C:inactive}@Avance@{}',{factor=3,n=0},function(s,c)if sscore(c)then H.buff_deck(queen,0,5,0);tick(s,'n',1,100,function(q)s.factor=s.factor+.5*q end);return {xmult=1+.5*queens()}end;if inhand(c)and queen(c.other_card)then return {xmult=s.factor}end end,nil,{factor(),x('Piedra',function()return 1+.5*queens()end),nprog(100)})
add('nichola','Fortunichola','Al comenzar cada ronda, todas las Reinas ganan {C:chips}@Fichas@{} fichas y {C:mult}@Multi@{} Multi permanentes (10 y 2 por Piedra en el mazo).||Cada Reina que anote da {C:chips}+25{} fichas permanentes a todas las Piedras.||Cada 100 anotaciones de Reinas o Piedras añade 1 reactivación permanente a ambas. {C:inactive}@Avance@{}',{n=0},function(s,c)if start(c)then H.buff_deck(queen,10*stonecount(),2*stonecount(),0)end;if score(c)then if queen(c.other_card)then stonebuff(25,0,0)end;if queen(c.other_card)or H.stone(c.other_card)then tick(s,'n',1,100,function(q)H.buff_deck(function(p)return queen(p)or H.stone(p)end,0,0,q)end)end end end,nil,{ch('Fichas',function()return 10*stonecount()end),m('Multi',function()return 2*stonecount()end),nprog(100)})
add('pellesini','Fortunessini','Destruir un comodín no Divino guarda su rareza y convierte hasta 3 cartas básicas en Piedras.||Cada 50 anotaciones de Piedras consume 1 carga para crear un comodín Negativo de esa rareza. {C:inactive}@Avance@{}|Cargas: @Cargas@.',{credits={},seen={},n=0},function(s,c)if store(s,c)then convert(3,'fortunessini')end;if sscore(c)then tick(s,'n',1,50,function(q)redeem(s,q,'fortunessini')end)end end,nil,{creditslive(),nprog(50)})
add('pipine','Fortupine','Otorga {C:red}+@Descartes@{} descartes por ronda.||Cada 5 cartas básicas descartadas convierte 1 carta básica en Piedra. {C:inactive}@Básicas@{}||Cada Piedra descartada gana {C:chips}+100{} fichas y {C:mult}+10{} Multi permanentes.||Cada 25 Piedras descartadas añade 1 descarte y 1 reactivación permanente a todas las Piedras. {C:inactive}@Avance@{}',{discards=5,n=0,basic=0},function(s,c)if clean(c)and H.discard(c)then local p=c.other_card;if H.stone(p)then buff(p,100,10,0);tick(s,'n',1,25,function(q)s.discards=s.discards+q;stonebuff(0,0,q)end)elseif basic(p)then tick(s,'basic',1,5,function(q)convert(q,'fortupine')end)end end end,function(s)return {discards=s.discards}end,{a('Descartes',f('discards')),prog('basic',5,'Básicas'),nprog(25)})
add('pompey','Fortumpey','Cada comodín a la derecha (incluido este) otorga {X:mult,C:white}@Factor@{} Multi a cada Piedra que anote.||'..sp()..'||Cada 100 anotaciones de Piedras suma 0,25 al XMulti por comodín. {C:inactive}@Avance@{}',{factor=2,n=0},function(s,c,card)if after(c)then stones(c)end;if sscore(c)then tick(s,'n',1,100,function(q)s.factor=s.factor+.25*q end);return {xmult=mf(s,right(card))}end end,nil,{factor(),nprog(100)})
add('silvio','Fortuvio','Cada Reina en mano añade 2 reactivaciones a Reyes y Piedras que anoten (máx. 20).||Cada Piedra que anote da {C:chips}+10{} fichas permanentes a todos los Reyes.||Cada Rey que anote da {C:mult}+5{} Multi permanente a todas las Piedras.',{},function(s,c)if sscore(c)then H.buff_deck(king,10,0,0)elseif kings(c)then stonebuff(0,5,0)end;if rep(c)and(king(c.other_card)or H.stone(c.other_card))then return rr(2*queens())end end,nil,{a('Rep',function()return cap(2*queens())end)})
add('taillefer','Fortunfer','{X:mult,C:white}@Multi@{} Multi.||Cada Piedra que anote suma 1 al XMulti y gana {C:chips}+50{} fichas permanentes.||Se destruye tras @Restantes@ jefes.||Cada 250 anotaciones de Piedras añade 1 jefe de duración. {C:inactive}@Avance@{}||Antes de destruirse, da su XMulti como Multi permanente a todas las Piedras.',{x=10,left=4,n=0},function(s,c,card)if sscore(c)then s.x=s.x+1;buff(c.other_card,50,0,0);tick(s,'n',1,250,function(q)s.left=s.left+q end)end;if win(c)and s.left==1 then stonebuff(0,s.x,0)end;expire(s,c,card);if main(c)then return {xmult=s.x}end end,nil,{xl(),a('Restantes',f('left')),nprog(250)});mortal()
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=s.x} end end
add('talhak','Fortuhak','Cada 50 anotaciones de Piedras almacena 1 carga ritual. {C:inactive}@Avance@{}||Cada jefe consume hasta 10 cargas para elegir Espectrales Negativas no secretas.||Cada Espectral usada convierte hasta 2 cartas básicas en Piedras y da {C:chips}+50{} fichas y {C:mult}+10{} Multi permanentes a todas las Piedras.|Cargas: @Cargas@.',{charges=0,n=0},function(s,c)if sscore(c)then tick(s,'n',1,50,function(q)s.charges=s.charges+q end)end;if win(c)then local n=math.min(10,s.charges);s.charges=s.charges-n;specs(s,n)end;if spectral(c)then convert(2,'fortuhak');stonebuff(50,10,0)end end,nil,{a('Cargas',f('charges')),nprog(50)})
add('tarlton','Fortarlton','Cada Piedra que anote otorga el {C:chips}@Proporción@{} de las fichas de la mano anterior ({C:chips}@Fichas@{}) y conserva el 5% permanentemente.||Cada 50 anotaciones de Piedras aumenta la aportación un 25%. {C:inactive}@Avance@{}|Primera mano: 1.000 fichas de referencia.',{factor=.5,previous=1000,n=0},function(s,c)prev(s,c,1000);if sscore(c)then local z=totalprev(s);buff(c.other_card,z*.05,0,0);tick(s,'n',1,50,function(q)s.factor=s.factor+.25*q end);return {chips=z}end end,nil,{pctf(),ch('Fichas',totalprev),nprog(50)})
add('toto','Fortoto','Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias y convierte hasta 2 cartas básicas en Piedras.||Cada 100 anotaciones de Piedras añade 1 copia (máx. 20). {C:inactive}@Avance@{}',{copies=2,n=0},function(s,c)if external_tags(s,c,'fortoto')then convert(2,'fortoto')end;if sscore(c)then tick(s,'n',1,100,function(q)s.copies=cap(s.copies+q)end)end end,nil,{a('Copias',f('copies')),nprog(100)})
add('you_zhan','Fortuzhan','Cada comodín sin edición otorga {X:mult,C:white}X2{} Multi.||Cada Piedra sin edición que anote otorga {X:mult,C:white}@Piedra@{} Multi (base @Factor@ + 0,5 por comodín sin edición).||Cada 100 anotaciones de Piedras sin edición suma 0,5 al XMulti base y da {C:chips}+100{} fichas permanentes a todas ellas. {C:inactive}@Avance@{}',{factor=3,n=0},function(s,c)if sscore(c)and not c.other_card.edition then tick(s,'n',1,100,function(q)s.factor=s.factor+.5*q;H.buff_deck(function(p)return H.stone(p)and not p.edition end,100*q,0,0)end);return {xmult=s.factor+.5*plain()}end;if main(c)then return {xmult=H.times(1,2,plain())}end end,nil,{factor(),x('Piedra',function(s)return s.factor+.5*plain()end),nprog(100)})
R[#R].copy_score=function(s,c,card) if main(c) then return {xmult=H.times(1,2,plain())} end end
return R
end
