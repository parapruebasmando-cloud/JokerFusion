return function(H)
local R={};local family='taillefer'
local function clean(c)return H.clean_event(c)end
local function after(c)return clean(c)and c.after end
local function win(c)return H.boss_win(c)end
local function start(c)return clean(c)and c.setting_blind end
local function disc(c)return clean(c)and H.discard(c)end
local function rank(p)return p and not H.stone(p)and H.rank(p)end
local function queen(p)return rank(p)==12 end
local function king(p)return rank(p)==13 end
local function plain(p)return not p.edition end
local function royal(p)return queen(p)or king(p)end
local function count(area,filter)return #H.cards(area,filter)end
local function queens(filter)return count(G and G.hand,function(p)return queen(p)and not p.debuff and (not filter or filter(p))end)end
local function kings(c,filter)local n,seen=0,{};for _,p in ipairs(c.scoring_hand or {})do if king(p)and not p.debuff and not seen[p]and(not filter or filter(p))then seen[p]=true;n=n+1 end end;return n end
local function unedited()return count(G and G.jokers,plain)end
local function right(card,filter)local n,found=0,false;for _,p in ipairs(H.cards(G and G.jokers))do if p==card then found=true end;if found and(not filter or filter(p))then n=n+1 end end;return n end
local function left(card)local n=0;for _,p in ipairs(H.cards(G and G.jokers))do if p==card then break end;if plain(p)then n=n+1 end end;return n end
local function grow(v,r,n)return math.min(1e300,v*r^n)end
local function tick(s,k,n,step,fn)s[k]=(s[k]or 0)+n;local q=math.floor(s[k]/step);s[k]=s[k]-q*step;if q>0 then fn(q)end end
local function spectral(c)local d=H.center(c.consumeable);return clean(c)and c.using_consumeable and d and d.set=='Spectral'end
local function external(c)local t=c.tag_added;local d=type(t)=='table'and G.P_TAGS and G.P_TAGS[t.key];if not clean(c)or not d or d.mod or t.key=='tag_double'then return false end;for k,z in pairs(t)do if z and type(k)=='string'and k:match('^jfus_')then return false end end;return true end
local function specs(s,n)local pool=H.pool('Spectral',function(d)return d.key~='c_soul'and d.key~='c_black_hole'and not d.soul_set and not d.hidden end);if #pool==0 then return 0 end;local made=0;for i=1,n do if H.queue_choice('Spectral',1,true,s.title)then local e=G.GAME.jfus_choices[#G.GAME.jfus_choices];e.keys={};for j,k in ipairs(pool)do e.keys[j]=k end;made=made+1 end end;return made end
local function tags(s,c,n)if external(c)then H.tag(c.tag_added.key,n or s.copies,'jfus_pps_tag')end end
local function prev(s,c)if start(c)then s.previous=1000 end;if clean(c)and c.final_scoring_step and hand_chips then s.previous=hand_chips end end
local function mortal(s,c,card,death)if win(c)then s.life=s.life-1;if s.life<=0 and not s.dead then if H.destroy({card})then s.dead=true;if death then death(s)end end end end end
local function v(l,fn,col,pre,suf)return {label=l,fn=fn,colour=col,prefix=pre,suffix=suf}end
local function f(k)return function(s)return s[k]end end
local function a(l,fn)return v(l,fn,'attention')end
local function x(l,fn)return v(l,fn,'mult','X')end
local function ch(l,fn)return v(l,fn,'chips','+')end
local function num(l,k,col)return v(l,f(k),col or 'attention')end
local function pct(l,fn)return v(l,function(s,card)return fn(s,card)*100 end,'chips','','%')end
local function prog(k,step,l)return a(l or 'Avance',function(s)return '('..(s[k]or 0)..'/'..step..')'end)end
local function studio_prog(k,param,step,l)return a(l or 'Avance',function(s)return '('..(s[k]or 0)..'/'..(s[param]or step)..')'end)end
local function life()return num('Jefes restantes','life')end
local function add(key,name,desc,state,event,score,passive,live,reward,copy,mort)
 local lines={};for line in (desc..'|'):gmatch('(.-)|')do lines[#lines+1]=line end;state.title=name
 R[#R+1]={id=family..'_'..key,a='j_aij_'..family,b='j_aij_'..key,name=name,desc=lines,state=state,calculate=function(s,c,card)local e=score and score(s,c,card);if event then event(s,c,card)end;return e end,passive=passive,live=live,copy_score=copy==false and nil or (copy or score),copy_reward=reward,eternal_compat=not mort}
 -- false must suppress copying even when a scoring formula exists.
 if copy==false then R[#R].copy_score=nil end
end
local function mainx(fn)return function(s,c,card)if c.joker_main then return {xmult=fn(s,card)}end end end
local function mainchips(fn)return function(s,c,card)if c.joker_main then return {chips=fn(s,c,card)}end end end
local mx=mainx(f('x'))
local X='{X:mult,C:white}@XMulti@{} Multi.'
local function xr()return x('XMulti',f('x'))end
local M='Se destruye tras derrotar {C:attention}@Jefes restantes@{} jefes.'
local function plus(t,...)for _,r in ipairs({...})do t[#t+1]=r end;return t end
local function allplain()return unedited()==count(G and G.jokers)end
local function px(s)return H.times(1,s.factor,unedited())end
local PX=mainx(px)
local P='Cada comodín sin edición otorga {X:mult,C:white}@Por comodín@{} Multi. Total: {X:mult,C:white}@Total@{} Multi.'
local function factors()return {x('Por comodín',f('factor')),x('Total',px)}end
local function powrow()return v('Exponente',f('exponent'),'mult','^')end
local E='Eleva el Multi final a {X:mult,C:white}@Exponente@{}.'
local function exp(s,c)if c.final_scoring_step then return H.exponent(s.exponent)end end
local function combo(s,c,card)local r=PX(s,c,card);if r then return r end;if allplain()then return exp(s,c)end end
local function xexp(s,c,card)return mx(s,c,card)or exp(s,c)end
local function pctadd(s,n) s.ratio=math.min(.5,s.ratio+n)end
local function pctgrow(s,r,n)s.ratio=math.min(.5,grow(s.ratio,r,n))end
local function ratio(s)return math.min(.5,s.ratio)end
local function prevchips(s)return s.previous*ratio(s)end
local C='Otorga el {C:chips}@Proporción@{} de las fichas de la mano anterior ({C:chips}@Fichas@{} fichas). Máx. 50%.'
local FIRST='|Primera mano: 1.000 fichas de referencia.'
local function crows()return {pct('Proporción',ratio),ch('Fichas',prevchips)}end
local CS=mainchips(prevchips)
local T='Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias. Las etiquetas de Joker Fusion no cuentan.'
local function tagreward(s,c)tags(s,c)end
local function copies()return num('Copias','copies')end
local function reward(s,c)if win(c)then specs(s,s.prizes)end end
local function spectraltext()return 'Al derrotar un jefe permite elegir @Premios@ Espectrales Negativas no secretas.'end
local function prizes()return num('Premios','prizes')end
local function leg(s) return math.floor(s.x) end
local function legacy(s)H.buff_deck(nil,0,leg(s),0)end
-- Taillefer: growth on actual hands, extensions must not automatically cancel mortality.
add('taillefer','Taillefer²',X..'||Cada {C:blue}mano jugada{} aumenta el XMulti en {C:mult}@Ganancia@{}. Cada {C:blue}~studio:studio_step~ manos{} multiplica el XMulti y su futura ganancia por ~studio:studio_growth~. {C:inactive}@Avance@{}||Cada {C:blue}~studio:studio_life_step~ manos{} prolonga su vida ~studio:studio_life_gain~ jefe(s). {C:inactive}@Vida@{} '..M..' Antes de desaparecer concede {C:mult}@Legado@{} Multi permanente a todas las cartas del mazo.',{studio_step=100,studio_growth=1.25,studio_life_step=200,studio_life_gain=1,x=5,gain=.1,life=8,n=0,b=0},function(s,c,card)if after(c)then s.x=s.x+s.gain;tick(s,'n',1,s.studio_step or 100,function(n)s.x=grow(s.x,s.studio_growth or 1.25,n);s.gain=grow(s.gain,s.studio_growth or 1.25,n)end);tick(s,'b',1,s.studio_life_step or 200,function(n)s.life=s.life+(s.studio_life_gain or 1)*n end)end;mortal(s,c,card,legacy)end,mx,nil,{xr(),num('Ganancia','gain','mult'),studio_prog('n','studio_step',100),studio_prog('b','studio_life_step',200,'Vida'),life(),v('Legado',leg,'mult','+')},nil,nil,true)
add('talhak','Taillehak',X..'||Cada {C:blue}mano jugada{} aumenta el XMulti en 0,1. '..spectraltext()..'||Cada Espectral usada multiplica el XMulti por 1,05. Cada 25 Espectrales prolonga su vida 1 jefe. {C:inactive}@Avance@{}||'..M,{x=3,life=4,prizes=1,n=0},function(s,c,card)if after(c)then s.x=s.x+.1 end;if spectral(c)then s.x=grow(s.x,1.05,1);tick(s,'n',1,25,function(n)s.life=s.life+n end)end;reward(s,c);mortal(s,c,card)end,mx,nil,{xr(),prizes(),prog('n',25),life()},reward,nil,true)
add('tarlton','Taillarlton',C..'||Cada {C:blue}mano jugada{} suma 0,25% a la aportación. Cada {C:blue}150 manos{} prolonga su vida 1 jefe y multiplica la aportación por 1,25 (máx. 50%). {C:inactive}@Avance@{}||'..M..FIRST,{ratio=.1,previous=1000,life=4,n=0},function(s,c,card)prev(s,c);if after(c)then pctadd(s,.0025);tick(s,'n',1,150,function(n)s.life=s.life+n;pctgrow(s,1.25,n)end)end;mortal(s,c,card)end,CS,nil,plus(crows(),prog('n',150),life()),nil,nil,true)
add('toto','Tailletoto',X..'||Cada {C:blue}mano jugada{} aumenta el XMulti en 0,1. '..T..'||Cada etiqueta externa multiplica el XMulti por 1,05. Cada 25 etiquetas externas prolonga su vida 1 jefe y añade 1 copia (máx. 10). {C:inactive}@Avance@{}||'..M,{x=3,life=4,copies=1,n=0},function(s,c,card)if after(c)then s.x=s.x+.1 end;tagreward(s,c);if external(c)then s.x=grow(s.x,1.05,1);tick(s,'n',1,25,function(n)s.life=s.life+n;s.copies=math.min(10,s.copies+n)end)end;mortal(s,c,card)end,mx,nil,{xr(),copies(),prog('n',25),life()},tagreward,nil,true)
add('you_zhan','Taillezhan',P..'||Cada {C:blue}mano jugada{} aumenta en 0,005 el XMulti por comodín. Cada 3 jefes derrotados teniendo solo comodines sin edición prolonga su vida 1 jefe y multiplica el XMulti por comodín por 1,25. {C:inactive}@Avance@{}||'..M,{factor=1.2,life=4,n=0},function(s,c,card)if after(c)then s.factor=s.factor+.005 end;if win(c)and allplain()then tick(s,'n',1,3,function(n)s.life=s.life+n;s.factor=grow(s.factor,1.25,n)end)end;mortal(s,c,card)end,PX,nil,plus(factors(),prog('n',3),life()),nil,nil,true)
family='talhak'
add('talhak','Talhak²',X..'||'..E..'||'..spectraltext()..'||Cada Espectral usada aumenta el XMulti en ~studio:studio_gain~. Cada ~studio:studio_step~ Espectrales añade ~studio:studio_prize_gain~ premio(s) por jefe (máx. ~studio:studio_cap~). {C:inactive}@Avance@{} Cada ~studio:studio_exp_step~ Espectrales aumenta el exponente en ~studio:studio_exp_gain~. {C:inactive}@Ritual@{}',{studio_gain=0.25,studio_step=25,studio_prize_gain=1,studio_cap=5,studio_exp_step=100,studio_exp_gain=0.01,x=2,exponent=1,prizes=1,n=0,b=0},function(s,c)reward(s,c);if spectral(c)then s.x=s.x+(s.studio_gain or .25);tick(s,'n',1,s.studio_step or 25,function(n)s.prizes=math.min(s.studio_cap or 5,s.prizes+(s.studio_prize_gain or 1)*n)end);tick(s,'b',1,s.studio_exp_step or 100,function(n)s.exponent=s.exponent+(s.studio_exp_gain or .01)*n end)end end,xexp,nil,{xr(),powrow(),prizes(),studio_prog('n','studio_step',25),studio_prog('b','studio_exp_step',100,'Ritual')},reward)
add('tarlton','Talhalton',C..'||'..spectraltext()..'||Cada Espectral usada suma 1% a la aportación. Cada 25 Espectrales multiplica la aportación por 1,25 (máx. 50%). {C:inactive}@Avance@{}'..FIRST,{ratio=.1,previous=1000,prizes=1,n=0},function(s,c)prev(s,c);reward(s,c);if spectral(c)then pctadd(s,.01);tick(s,'n',1,25,function(n)pctgrow(s,1.25,n)end)end end,CS,nil,plus(crows(),prizes(),prog('n',25)),reward)
add('toto','Talhatoto',T..'||Cada etiqueta externa guarda 1 carga ritual. Cargas: @Cargas@. Al derrotar un jefe gasta hasta 3 para elegir una Espectral Negativa no secreta por carga.||Cada 25 Espectrales usadas añade 1 copia de etiqueta (máx. 10). {C:inactive}@Avance@{}',{copies=1,ritual=0,n=0},function(s,c)tagreward(s,c);if external(c)then s.ritual=s.ritual+1 end;if win(c)then s.ritual=s.ritual-specs(s,math.min(3,s.ritual))end;if spectral(c)then tick(s,'n',1,25,function(n)s.copies=math.min(10,s.copies+n)end)end end,nil,nil,{copies(),num('Cargas','ritual'),prog('n',25)},tagreward)
local function zp()return math.min(3,math.floor(unedited()/3))end
local function zreward(s,c)if win(c)then specs(s,zp())end end
local function legendary(s) return H.offer('Joker',{4,4,4},1,false,s.title,false)end
add('you_zhan','Talhazhan',P..'||Al derrotar un jefe permite elegir @Premios@ Espectrales Negativas no secretas (1 por cada 3 comodines sin edición, máx. 3).||Cada Espectral usada aumenta en 0,025 el XMulti por comodín. Cada 75 Espectrales permite elegir gratis 1 de 3 Legendarios sin edición. {C:inactive}@Avance@{}',{factor=1.2,n=0},function(s,c)zreward(s,c);if spectral(c)then s.factor=s.factor+.025;s.n=s.n+1;while s.n>=75 do if not legendary(s)then break end;s.n=s.n-75 end end end,PX,nil,plus(factors(),a('Premios',zp),prog('n',75)),zreward)
family='tarlton'
-- Tarlton² keeps its cross-round memory, without feeding back more than half of the prior chips.
add('tarlton','Tarlton²',C..'||Cada {C:blue}mano jugada{} suma ~studio:studio_gain~% a la aportación. Cada {C:blue}~studio:studio_step~ manos{} multiplica la aportación por ~studio:studio_growth~ (máx. 50%). {C:inactive}@Avance@{}||La primera mano usa las fichas de la última mano de la ronda anterior. Antes de jugar una mano: 1.000 fichas.',{studio_gain=0.0025,studio_step=100,studio_growth=1.25,ratio=.15,previous=1000,n=0},function(s,c)if clean(c)and c.final_scoring_step and hand_chips then s.previous=hand_chips end;if after(c)then pctadd(s,s.studio_gain or .0025);tick(s,'n',1,s.studio_step or 100,function(n)pctgrow(s,s.studio_growth or 1.25,n)end)end end,CS,nil,plus(crows(),studio_prog('n','studio_step',100)))
add('toto','Tarltoto',C..'||'..T..'||Cada etiqueta externa suma 1% a la aportación (máx. 50%). Cada {C:blue}100 manos jugadas{} añade 1 copia (máx. 10). {C:inactive}@Avance@{}'..FIRST,{ratio=.1,previous=1000,copies=1,n=0},function(s,c)prev(s,c);tagreward(s,c);if external(c)then pctadd(s,.01)end;if after(c)then tick(s,'n',1,100,function(n)s.copies=math.min(10,s.copies+n)end)end end,CS,nil,plus(crows(),copies(),prog('n',100)),tagreward)
local function zr(s)return math.min(.5,grow(.05,s.chipfactor,unedited()))end
local function zc(s)return s.previous*zr(s)end
local function zscore(s,c,card)if c.joker_main then return {chips=zc(s),xmult=px(s)}end end
add('you_zhan','Tarlzhan',P..'||Otorga el {C:chips}@Proporción@{} de las fichas de la mano anterior ({C:chips}@Fichas@{} fichas). Empieza en 5%; cada comodín sin edición multiplica esa aportación por @Factor fichas@ (máx. 50% total).||Cada {C:blue}50 manos{} teniendo solo comodines sin edición aumenta en 0,025 ambos multiplicadores por comodín. {C:inactive}@Avance@{}'..FIRST,{factor=1.15,chipfactor=1.15,previous=1000,n=0},function(s,c)prev(s,c);if after(c)and allplain()then tick(s,'n',1,50,function(n)s.factor=s.factor+.025*n;s.chipfactor=s.chipfactor+.025*n end)end end,zscore,nil,plus(factors(),pct('Proporción',zr),ch('Fichas',zc),num('Factor fichas','chipfactor','chips'),prog('n',50)))
family='toto'
add('toto','Toto²',X..'||'..T..'||Cada etiqueta externa aumenta el XMulti en ~studio:studio_gain~. Cada ~studio:studio_step~ etiquetas externas añade ~studio:studio_copy_gain~ copia(s) (máx. ~studio:studio_cap~). {C:inactive}@Avance@{} Cada ~studio:studio_growth_step~ etiquetas externas multiplica el XMulti por ~studio:studio_growth~. {C:inactive}@Avance2@{}',{studio_gain=0.25,studio_step=25,studio_copy_gain=1,studio_cap=10,studio_growth_step=100,studio_growth=1.25,x=1,copies=2,n=0,b=0},function(s,c)tagreward(s,c);if external(c)then s.x=s.x+(s.studio_gain or .25);tick(s,'n',1,s.studio_step or 25,function(n)s.copies=math.min(s.studio_cap or 10,s.copies+(s.studio_copy_gain or 1)*n)end);tick(s,'b',1,s.studio_growth_step or 100,function(n)s.x=grow(s.x,s.studio_growth or 1.25,n)end)end end,mx,nil,{xr(),copies(),studio_prog('n','studio_step',25),studio_prog('b','studio_growth_step',100,'Avance2')},tagreward)
local function zcopies()return math.min(10,1+math.floor(unedited()/3))end
local function ztags(s,c)tags(s,c,zcopies())end
add('you_zhan','Totozhan',P..'||Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias (1 base y 1 por cada 3 comodines sin edición, máx. 10). Las etiquetas de Joker Fusion no cuentan.||Cada 15 etiquetas externas aumenta en 0,05 el XMulti por comodín. {C:inactive}@Avance@{}',{factor=1.2,n=0},function(s,c)ztags(s,c);if external(c)then tick(s,'n',1,15,function(n)s.factor=s.factor+.05*n end)end end,PX,nil,plus(factors(),a('Copias',zcopies),prog('n',15)),ztags)
family='you_zhan'
add('you_zhan','You Zhan²',P..'||Con todos los comodines sin edición, eleva el Multi final a {X:mult,C:white}@Exponente@{}.||Cada {C:blue}mano jugada{} con todos los comodines sin edición aumenta en ~studio:studio_gain~ el XMulti por comodín. Cada ~studio:studio_step~ jefes así multiplica ese XMulti por ~studio:studio_growth~ y añade ~studio:studio_slot_gain~ espacio(s) de comodín. {C:inactive}@Avance@{}||Cada ~studio:studio_exp_step~ jefes así aumenta el exponente en ~studio:studio_exp_gain~. {C:inactive}@Avance2@{}|Espacios adicionales: @Espacios@.',{studio_gain=0.005,studio_step=5,studio_growth=1.25,studio_slot_gain=1,studio_exp_step=10,studio_exp_gain=0.01,factor=1.25,exponent=1,slots=0,n=0,b=0},function(s,c)if after(c)and allplain()then s.factor=s.factor+(s.studio_gain or .005) end;if win(c)and allplain()then tick(s,'n',1,s.studio_step or 5,function(n)s.factor=grow(s.factor,s.studio_growth or 1.25,n);s.slots=s.slots+(s.studio_slot_gain or 1)*n end);tick(s,'b',1,s.studio_exp_step or 10,function(n)s.exponent=s.exponent+(s.studio_exp_gain or .01)*n end)end end,combo,function(s)return {joker_slots=s.slots}end,plus(factors(),powrow(),studio_prog('n','studio_step',5),studio_prog('b','studio_exp_step',10,'Avance2'),num('Espacios','slots')))
return R
end
