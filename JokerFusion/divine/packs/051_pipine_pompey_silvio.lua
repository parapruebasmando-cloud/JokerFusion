return function(H)
local R={};local family='pipine'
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
local function discpass(s)return {discards=s.discards}end
local function discrow(fn)return v('Descartes por ronda',fn or f('discards'),'mult','+')end
local D='{C:red}@Descartes por ronda@{} descartes por ronda.'
local X='{X:mult,C:white}@XMulti@{} Multi.'
local function xr()return x('XMulti',f('x'))end
local function rx(s,card)return H.times(1,s.factor,right(card))end
local function px(s)return H.times(1,s.factor,unedited())end
local RX=mainx(rx);local PX=mainx(px)
local RT='Cada comodín desde este hasta el de más a la derecha otorga {X:mult,C:white}@Por comodín@{} Multi. Total: {X:mult,C:white}@Total@{} Multi.'
local PT='Cada comodín sin edición otorga {X:mult,C:white}@Por comodín@{} Multi. Total: {X:mult,C:white}@Total@{} Multi.'
local function factors(fn)return {x('Por comodín',f('factor')),x('Total',fn)}end
local function plus(t,...)for _,r in ipairs({...})do t[#t+1]=r end;return t end
local function rep(s,c,n)if c.repetition and c.cardarea==G.play and king(c.other_card)and not c.other_card.debuff and not c.retrigger_joker then return {repetitions=math.min(20,n)}end end
local function qrep(s,c)return rep(s,c,s.reps*queens())end
local function both(a,b)return function(s,c,card)return a(s,c,card)or b(s,c,card)end end
local Q='Cada {C:money}Reina en mano{} añade {C:attention}@Por Reina@{} reactivaciones a cada Rey que anote. Total por Rey: @Reactivaciones@ (máx. 20).'
local function qrows(fn)return {num('Por Reina','reps'),a('Reactivaciones',fn or function(s)return math.min(20,s.reps*queens())end)}end
local function tagtext()return 'Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias. Las etiquetas de Joker Fusion no cuentan.'end
local function ritual(s,c)if win(c)then s.ritual=s.ritual-specs(s,math.min(3,s.ritual))end end
local function ritualrows()return num('Cargas','ritual')end
local MORT='Se destruye tras derrotar {C:attention}@Jefes restantes@{} jefes.'
-- Discard engines: low resource baseline; thresholds count actual discarded cards.
add('pipine','Pipine²',D..'||'..X..'||Cada {C:red}carta descartada{} aumenta el XMulti en {C:mult}@Ganancia@{}. Cada {C:red}@Meta de descartes@ cartas descartadas{} añade ~studio:studio_discard_gain~ descarte(s) por ronda y multiplica la futura ganancia por @Factor de crecimiento@. {C:inactive}@Avance@{}',{studio_discard_gain=1,discards=2,x=1,gain=.025,n=0,studio_step=200,studio_growth=1.25},function(s,c)if disc(c)then s.x=s.x+s.gain;tick(s,'n',1,s.studio_step or 200,function(n)s.discards=s.discards+(s.studio_discard_gain or 1)*n;s.gain=grow(s.gain,s.studio_growth or 1.25,n) end)end end,mx,discpass,{discrow(),xr(),num('Ganancia','gain','mult'),a('Avance',function(s)return '('..s.n..'/'..(s.studio_step or 200)..')'end),a('Meta de descartes',function(s)return s.studio_step or 200 end),a('Factor de crecimiento',function(s)return s.studio_growth or 1.25 end)})
local function pd(s,card)return s.discards+math.floor(right(card)/3)end
add('pompey','Pipompey',D..' (2 base y 1 más por cada 3 comodines desde este hasta el último).||'..RT..'||Cada {C:red}100 cartas descartadas{} aumenta en 0,05 el XMulti por comodín. {C:inactive}@Avance@{}',{discards=2,factor=1.2,n=0},function(s,c)if disc(c)then tick(s,'n',1,100,function(n)s.factor=s.factor+.05*n end)end end,RX,function(s,card)return {discards=pd(s,card)}end,plus(factors(rx),discrow(pd),prog('n',100)))
local function bankrep(s,c)return rep(s,c,s.bank)end
add('silvio','Pipivio',D..'||Cada {C:red}Reina descartada{} guarda {C:attention}@Por Reina@{} cargas. La próxima mano añade {C:attention}@Reactivaciones@{} reactivaciones a cada Rey que anote (máx. 20). Cargas: @Cargas@. Se gastan al terminar esa mano o al comenzar otra ronda.||Cada {C:red}100 Reinas descartadas{} aumenta en 1 las cargas por Reina y añade 1 descarte por ronda. {C:inactive}@Avance@{}',{discards=2,reps=1,bank=0,n=0},function(s,c)if disc(c)and queen(c.other_card)then s.bank=s.bank+s.reps;tick(s,'n',1,100,function(n)s.reps=s.reps+n;s.discards=s.discards+n end)end;if after(c)or start(c)then s.bank=0 end end,bankrep,discpass,{discrow(),num('Por Reina','reps'),num('Cargas','bank'),a('Reactivaciones',function(s)return math.min(20,s.bank)end),prog('n',100)},nil,false)
add('taillefer','Pipifer',D..'||'..X..'||Cada {C:red}carta descartada{} aumenta el XMulti en 0,05. Cada {C:red}300 cartas descartadas{} prolonga su vida 1 jefe, añade 1 descarte por ronda y multiplica el XMulti por 1,25. {C:inactive}@Avance@{}||'..MORT,{discards=2,x=3,life=4,n=0},function(s,c,card)if disc(c)then s.x=s.x+.05;tick(s,'n',1,300,function(n)s.life=s.life+n;s.discards=s.discards+n;s.x=grow(s.x,1.25,n)end)end;mortal(s,c,card)end,mx,discpass,{discrow(),xr(),prog('n',300),life()},nil,nil,true)
add('talhak','Pipihak',D..'||'..X..'||Cada {C:red}75 cartas descartadas{} guarda 1 carga ritual. {C:inactive}@Avance@{} Cargas: @Cargas@. Al derrotar un jefe gasta hasta 3 para elegir una Espectral Negativa por carga.||Cada 10 Espectrales utilizadas añade 1 descarte por ronda y aumenta el XMulti en 1. {C:inactive}@Espectrales@{}',{discards=2,x=1,ritual=0,n=0,b=0},function(s,c)if disc(c)then tick(s,'n',1,75,function(n)s.ritual=s.ritual+n end)end;ritual(s,c);if spectral(c)then tick(s,'b',1,10,function(n)s.discards=s.discards+n;s.x=s.x+n end)end end,mx,discpass,{discrow(),xr(),prog('n',75),ritualrows(),prog('b',10,'Espectrales')})
local function bp(s)return math.min(.5,s.stock)end
local function bankchips(s)return s.previous*bp(s)end
add('tarlton','Pipilton',D..'||Cada {C:red}carta descartada{} guarda el {C:chips}@Por carta@{} de las fichas de la mano anterior. La próxima mano recibe {C:chips}@Fichas guardadas@{} fichas (máx. 50% de la mano anterior); después se vacía.||Cada {C:red}200 cartas descartadas{} suma 1% a la aportación y añade 1 descarte por ronda. {C:inactive}@Avance@{}|Primera mano: 1.000 fichas de referencia.',{discards=2,ratio=.02,stock=0,previous=1000,n=0},function(s,c)if start(c)then s.stock=0 end;if disc(c)then s.stock=math.min(.5,s.stock+s.ratio);tick(s,'n',1,200,function(n)s.ratio=s.ratio+.01*n;s.discards=s.discards+n end)end;prev(s,c);if after(c)then s.stock=0 end end,mainchips(bankchips),discpass,{discrow(),pct('Por carta',f('ratio')),ch('Fichas guardadas',bankchips),prog('n',200)},nil,false)
local function dtags(s,c)tags(s,c)end
add('toto','Pipitoto',D..'||'..tagtext()..'||Cada {C:red}200 cartas descartadas{} aumenta en 1 las copias (máx. 10). {C:inactive}@Avance@{} Cada 15 etiquetas externas añade 1 descarte por ronda. {C:inactive}@Etiquetas@{}',{discards=2,copies=1,n=0,b=0},function(s,c)dtags(s,c);if disc(c)then tick(s,'n',1,200,function(n)s.copies=math.min(10,s.copies+n)end)end;if external(c)then tick(s,'b',1,15,function(n)s.discards=s.discards+n end)end end,nil,discpass,{discrow(),num('Copias','copies'),prog('n',200),prog('b',15,'Etiquetas')},dtags)
local function pzd(s)return math.floor(unedited()/3)*s.discards end
add('you_zhan','Pipizhan',PT..'||'..D..' (por cada 3 comodines sin edición: @Por grupo@).||Cada {C:red}100 cartas sin edición descartadas{} aumenta en 0,05 el XMulti por comodín. {C:inactive}@Avance@{} Cada {C:red}500 cartas sin edición descartadas{} aumenta en 1 los descartes por grupo. {C:inactive}@Avance2@{}',{factor=1.2,discards=1,n=0,b=0},function(s,c)if disc(c)and plain(c.other_card)then tick(s,'n',1,100,function(n)s.factor=s.factor+.05*n end);tick(s,'b',1,500,function(n)s.discards=s.discards+n end)end end,PX,function(s)return {discards=pzd(s)}end,plus(factors(px),discrow(pzd),num('Por grupo','discards'),prog('n',100),prog('b',500,'Avance2')))
family='pompey'
add('pompey','Pompey²',RT..'||Al derrotar un jefe, aumenta el XMulti por comodín en {C:mult}@Aumento@{} (~studio:studio_gain~ por cada comodín desde este hasta el último). Cada ~studio:studio_step~ jefes multiplica el XMulti por comodín por ~studio:studio_growth~. {C:inactive}@Avance@{}',{studio_gain=0.025,studio_step=10,studio_growth=1.25,factor=1.25,n=0},function(s,c,card)if win(c)then s.factor=s.factor+(s.studio_gain or .025)*right(card);tick(s,'n',1,s.studio_step or 10,function(n)s.factor=grow(s.factor,s.studio_growth or 1.25,n)end)end end,RX,nil,plus(factors(rx),a('Aumento',function(s,card)return (s.studio_gain or .025)*right(card)end),studio_prog('n','studio_step',10)))
local function pr(s,card)return math.min(20,queens()*math.ceil(right(card)/3))end
local function prep(s,c,card)return rep(s,c,pr(s,card))end
add('silvio','Pompesilvio',RT..'||Cada {C:money}Reina en mano{} añade 1 reactivación a cada Rey que anote por cada grupo de hasta 3 comodines considerados. Total: @Reactivaciones@ (máx. 20).||Cada 200 Reyes que anoten aumenta en 0,05 el XMulti por comodín. {C:inactive}@Avance@{}',{factor=1.2,n=0},function(s,c)if after(c)then tick(s,'n',kings(c),200,function(n)s.factor=s.factor+.05*n end)end end,both(RX,prep),nil,plus(factors(rx),a('Reactivaciones',pr),prog('n',200)))
add('taillefer','Pompefer',RT..'||Cada {C:blue}mano jugada{} aumenta en 0,01 el XMulti por comodín. Cada {C:blue}100 manos{} con al menos 4 comodines a su derecha prolonga su vida 1 jefe y multiplica ese XMulti por 1,1. {C:inactive}@Avance@{}||'..MORT,{factor=1.3,life=4,n=0},function(s,c,card)if after(c)then s.factor=s.factor+.01;if right(card)>=5 then tick(s,'n',1,100,function(n)s.life=s.life+n;s.factor=grow(s.factor,1.1,n)end)end end;mortal(s,c,card)end,RX,nil,plus(factors(rx),prog('n',100),life()),nil,nil,true)
local function ps(s,card)return math.min(3,math.max(1,math.floor(right(card)/3)))end
local function preward(s,c,card)if win(c)then specs(s,ps(s,card))end end
add('talhak','Pompehak',RT..'||Al derrotar un jefe permite elegir @Premios@ Espectrales Negativas (1 por cada 3 comodines considerados, mín. 1, máx. 3).||Cada Espectral usada aumenta en 0,025 el XMulti por comodín.',{factor=1.2},function(s,c,card)preward(s,c,card);if spectral(c)then s.factor=s.factor+.025 end end,RX,nil,plus(factors(rx),a('Premios',ps)),preward)
local function tpr(s,card)return math.min(.5,grow(.05,s.factor,right(card)))end
local function tchips(s,c,card)return s.previous*tpr(s,card)end
add('tarlton','Pompelton','Otorga el {C:chips}@Proporción@{} de las fichas de la mano anterior ({C:chips}@Fichas@{} fichas). Empieza en 5%; cada comodín desde este hasta el último multiplica la aportación por {C:chips}@Por comodín@{} (máx. 50% total).||Cada {C:blue}100 manos jugadas{} aumenta en 0,025 el multiplicador de fichas por comodín. {C:inactive}@Avance@{}|Primera mano: 1.000 fichas de referencia.',{factor=1.2,previous=1000,n=0},function(s,c)prev(s,c);if after(c)then tick(s,'n',1,100,function(n)s.factor=s.factor+.025*n end)end end,mainchips(tchips),nil,{pct('Proporción',tpr),ch('Fichas',function(s,card)return s.previous*tpr(s,card)end),x('Por comodín',f('factor')),prog('n',100)})
local function ptags(s,c,card)tags(s,c,math.min(10,math.ceil(right(card)/3)))end
add('toto','Pompetoto',RT..'||Cada etiqueta estándar externa, excepto Doble, crea @Copias@ copias (1 por cada grupo de hasta 3 comodines considerados, máx. 10). Las etiquetas de Joker Fusion no cuentan.||Cada etiqueta externa aumenta en 0,025 el XMulti por comodín.',{factor=1.2},function(s,c,card)ptags(s,c,card);if external(c)then s.factor=s.factor+.025 end end,RX,nil,plus(factors(rx),a('Copias',function(s,card)return math.min(10,math.ceil(right(card)/3))end)),ptags)
local function ztotal(s,card)return H.times(H.times(1,s.factor,right(card,plain)),s.other,left(card))end
add('you_zhan','Pompezhan','Cada comodín sin edición desde este hasta el último otorga {X:mult,C:white}@Derecha@{} Multi. Los de la izquierda otorgan {X:mult,C:white}@Izquierda@{} Multi. Total: {X:mult,C:white}@Total@{} Multi.||Al derrotar un jefe teniendo solo comodines sin edición, aumenta en 0,05 el XMulti de la derecha y en 0,025 el de la izquierda.',{factor=1.3,other=1.15},function(s,c)if win(c)and unedited()==count(G.jokers)then s.factor=s.factor+.05;s.other=s.other+.025 end end,mainx(ztotal),nil,{x('Derecha',f('factor')),x('Izquierda',f('other')),x('Total',ztotal)})
family='silvio'
local function qbuff(s,c)if after(c)then local n=kings(c);if n>0 then H.buff_deck(queen,0,s.gain*n,0)end end end
add('silvio','Silvio²',Q..'||Cada Rey que anote (sin contar reactivaciones) concede {C:mult}@Mejora@{} Multi permanente a todas las Reinas del mazo.||Cada 300 Reyes que anoten aumenta en 1 las reactivaciones por Reina y multiplica las futuras mejoras por 1,25. {C:inactive}@Avance@{}',{reps=1,gain=1,n=0},function(s,c)qbuff(s,c);if after(c)then tick(s,'n',kings(c),300,function(n)s.reps=s.reps+n;s.gain=grow(s.gain,1.25,n) end)end end,qrep,nil,plus(qrows(),v('Mejora',f('gain'),'mult','+'),prog('n',300)),qbuff)
local function death(s)H.buff_deck(royal,0,math.floor(s.x),0)end
add('taillefer','Silvifer',X..'||'..Q..'||Cada Rey que anote aumenta el XMulti en 0,1 sin contar reactivaciones. Cada 300 Reyes que anoten prolonga su vida 1 jefe y multiplica el XMulti por 1,25. {C:inactive}@Avance@{}||'..MORT..' Antes de desaparecer concede @Legado@ Multi permanente a todos los Reyes y Reinas del mazo.',{x=3,reps=1,life=4,n=0},function(s,c,card)if after(c)then local n=kings(c);s.x=s.x+.1*n;tick(s,'n',n,300,function(q)s.life=s.life+q;s.x=grow(s.x,1.25,q)end)end;mortal(s,c,card,death)end,both(mx,qrep),nil,plus(qrows(),xr(),prog('n',300),life(),a('Legado',function(s)return math.floor(s.x)end)),nil,nil,true)
local function royalbuff(s,c)if spectral(c)then H.buff_deck(royal,0,5,0)end end
add('talhak','Silvihak',Q..'||Cada 100 Reyes que anoten guarda 1 carga ritual (sin contar reactivaciones). {C:inactive}@Avance@{} Cargas: @Cargas@. Al derrotar un jefe gasta hasta 3 para elegir una Espectral Negativa por carga.||Cada Espectral usada concede +5 Multi permanente a Reyes y Reinas del mazo. Cada 25 aumenta en 1 las reactivaciones por Reina. {C:inactive}@Espectrales@{}',{reps=1,n=0,b=0,ritual=0},function(s,c)if after(c)then tick(s,'n',kings(c),100,function(n)s.ritual=s.ritual+n end)end;ritual(s,c);royalbuff(s,c);if spectral(c)then tick(s,'b',1,25,function(n)s.reps=s.reps+n end)end end,qrep,nil,plus(qrows(),prog('n',100),ritualrows(),prog('b',25,'Espectrales')),royalbuff)
local function stchips(s,c)return s.previous*math.min(.5,s.ratio*kings(c))end
add('tarlton','Silvilton',Q..'||Cada Rey que anote aporta el {C:chips}@Por Rey@{} de las fichas de la mano anterior, una vez por Rey (máx. 50% entre todos). Actualmente {C:chips}@Fichas por Rey@{} fichas por Rey.||Cada 200 Reyes que anoten aumenta en 1% la aportación por Rey, sin contar reactivaciones. {C:inactive}@Avance@{}|Primera mano: 1.000 fichas de referencia.',{reps=1,ratio=.05,previous=1000,n=0},function(s,c)prev(s,c);if after(c)then tick(s,'n',kings(c),200,function(n)s.ratio=s.ratio+.01*n end)end end,both(qrep,mainchips(stchips)),nil,plus(qrows(),pct('Por Rey',f('ratio')),ch('Fichas por Rey',function(s)return s.previous*math.min(.5,s.ratio)end),prog('n',200)))
add('toto','Silvitoto',Q..'||'..tagtext()..'||Cada 15 etiquetas externas aumenta en 1 las reactivaciones por Reina. {C:inactive}@Etiquetas@{} Cada 300 Reyes que anoten aumenta en 1 las copias (máx. 10), sin contar reactivaciones. {C:inactive}@Avance@{}',{reps=1,copies=1,n=0,b=0},function(s,c)dtags(s,c);if external(c)then tick(s,'b',1,15,function(n)s.reps=s.reps+n end)end;if after(c)then tick(s,'n',kings(c),300,function(n)s.copies=math.min(10,s.copies+n)end)end end,qrep,nil,plus(qrows(),num('Copias','copies'),prog('n',300),prog('b',15,'Etiquetas')),dtags)
local function zrep(s)return math.min(20,queens(plain)*(1+math.floor(unedited()/3)))end
local function szrep(s,c)return rep(s,c,zrep(s))end
add('you_zhan','Silvizhan',PT..'||Cada {C:money}Reina sin edición en mano{} añade 1 reactivación a cada Rey que anote, más 1 por cada 3 comodines sin edición. Total por Rey: @Reactivaciones@ (máx. 20).||Cada 200 Reyes sin edición que anoten aumenta en 0,05 el XMulti por comodín y concede +5 Multi permanente a Reyes y Reinas sin edición del mazo. {C:inactive}@Avance@{}',{factor=1.2,n=0},function(s,c)if after(c)then tick(s,'n',kings(c,plain),200,function(n)s.factor=s.factor+.05*n;H.buff_deck(function(p)return royal(p)and plain(p)end,0,5*n,0)end)end end,both(PX,szrep),nil,plus(factors(px),a('Reactivaciones',zrep),prog('n',200)))
return R
end
