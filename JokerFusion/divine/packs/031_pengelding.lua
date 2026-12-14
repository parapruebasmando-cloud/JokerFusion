return function(H)
local R={}
local function u(n,d)return math.floor(n/d)end
local function clean(c)return H.clean_event(c)end
local function skip(c)return clean(c) and c.skip_blind end
local function start(c)return clean(c) and c.setting_blind end
local function hand(c)return clean(c) and c.after end
local function win(c)return H.boss_win(c)end
local function score(c)return clean(c) and H.played(c)end
local function tag(c,standard)
 local t=c.tag_added;local def=type(t)=='table' and G.P_TAGS and G.P_TAGS[t.key]
 if not clean(c) or not def then return false end
 for k,v in pairs(t)do if v and type(k)=='string' and k:match('^jfus_.*tag') then return false end end
 if t.jfus_victoria_copy then return false end
 return not standard or (not def.mod and t.key~='tag_double' and t.key~='tag_orbital')
end
local function tags(n,k)H.random_tags(n,'pengelding_'..k,'jfus_tag_copy')end
local function tick(s,k,n,step,fn)local old=s[k] or 0;s[k]=old+n;for i=u(old,step)+1,u(s[k],step)do fn(i)end end
local function rank(v)return not H.stone(v) and H.rank(v)end
local function queen(v)return rank(v)==12 end
local function king(v)return rank(v)==13 end
local function num(v)local n=rank(v);return n and n>=2 and n<=10 and n end
local function held(f)return #H.cards(G.hand,function(v)return not v.debuff and (not f or f(v))end)end
local function salevalue()local n=0;for _,v in ipairs(H.cards(G.jokers))do n=n+(v.sell_cost or 0)end;return n end
local function kinds()local t={};for _,v in ipairs(H.cards(G.jokers))do local a=H.center(v);if a and a.rarity then t[a.rarity]=true end end;local n=0;for _ in pairs(t)do n=n+1 end;return n end
local function vouchers()local n=0;for _,v in pairs(G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
local function spectral(c)local v=H.center(c.consumeable);return clean(c) and c.using_consumeable and v and v.set=='Spectral'end
local function right(card)local a=G.jokers and G.jokers.cards or {};for i,v in ipairs(a)do if v==card then return #a-i+1 end end;return 1 end
local function noedition()return #H.cards(G.jokers,function(v)return not v.edition end)end
local function first(s,c)if start(c)then s.first=true end;if clean(c) and c.pre_discard and not c.hook and s.first then s.first=false;local a=c.full_hand or {};if #a==1 then return a[1]end end end
local function last()return ((G.GAME.current_round or {}).hands_left or 1)==0 end
local function rep(c)return c.repetition and c.cardarea==G.play and not c.retrigger_joker and c.other_card and not c.other_card.debuff end
local function baseother(c)local n=0;for _,v in ipairs(c.full_hand or G.play.cards or {})do if v~=c.other_card then n=n+(v.base and v.base.nominal or 0)end end;return n end
local function rarity(r)return tonumber(r)or({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r]or 0 end
local function consume(s)table.sort(s.credits,function(a,b)return rarity(a)>rarity(b)end);local r=s.credits[1];if not r then return false end;local pool=H.pool('Joker',function(v)return not v.jfus_divine and not v.no_pool_flag and not v.no_doe and not v.demo and v.rarity==r end);if #pool==0 then return false end;if H.spawn('Joker',H.pick(pool,1,'pengelding_pellesini')[1],true,'jfus_rarity_spawn')then table.remove(s.credits,1);return true end;return false end
local names={Hearts='Corazones',Diamonds='Diamantes',Clubs='Tréboles',Spades='Picas'}
local function suitcount(list,original)local t={};for _,v in ipairs(list or {})do local k=v.base and v.base.suit;if names[k] and (original or not H.stone(v)) and not v.debuff then t[k]=true end end;local n=0;for _ in pairs(t)do n=n+1 end;return n end
local function rankcount()local t={};for _,v in ipairs(H.cards(G.hand))do local k=rank(v);if k and not v.debuff then t[k]=true end end;local n=0;for _ in pairs(t)do n=n+1 end;return n end
local function stone(v)local def=G.P_CENTERS.m_stone;if not(def and v.set_ability)then return end;local keep={};for k,val in pairs(v.ability or {})do if type(k)=='string' and (k:match('^perma_')or k=='jfus_perma_reps')then keep[k]=val end end;v:set_ability(def);for k,val in pairs(keep)do v.ability[k]=val end end
local function wish(source)local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q;q[#q+1]={set='Joker',n=1,negative=true,source=source,non_divine=true};H.feedback('Premio disponible')end
local function spec(n,name)for i=1,n do H.queue_choice('Spectral',1,true,name)end end
local function p(k,l,n)return {field=k,label=l,step=n}end
local function v(l,f,c,pre,suf)return {label=l,fn=f,colour=c,prefix=pre,suffix=suf}end
local function a(l,f)return v(l,f,'attention')end
local function x(l,f)return v(l,f,'mult','X')end
local function ch(l,f)return v(l,f,'chips','+')end
local function mu(l,f)return v(l,f,'mult','+')end
local function money(l,f)return v(l,f,'money','$')end
local function pct(l,f)return v(l,f,'attention','','%')end
local function field(k)return function(s)return s[k]end end
local function tp(n)return p('n','Etiquetas externas',n)end
local function add(key,name,desc,state,fn,passive,live)local lines={};for line in desc:gmatch('[^|]+')do lines[#lines+1]=line:gsub("~(%d+)@","|%1@") end;R[#R+1]={id='pengelding_'..key,a='j_aij_pengelding',b='j_aij_'..key,name=name,desc=lines,state=state,calculate=fn,passive=passive,live=live}end
-- Only active joker inventory counts; reserve cards do not inflate wealth.
local function value(step)return u(salevalue(),step)end
local function cap(step,n)return math.min(n,value(step))end
local function heldfactor(base,gain)return base+gain*value(10)end
local function own(card)return card and card.sell_cost or 0 end
local function saleadd(card,n)
 if n==0 then return end
 H.buff(card,'extra_value',n);if card.set_cost then card:set_cost()else card.sell_cost=own(card)+n end
end
local function init(s,card,n)if not s.initialized then s.initialized=true;saleadd(card,n-own(card))end end
local function high(s,step)local n=math.max(s.high or 0,value(step));local delta=n-(s.high or 0);s.high=n;return delta end
local function nextreward(s,step,fn)
 high(s,step);for i=1,math.min(16,s.high-s.n)do if not fn(s.n+1)then break end;s.n=s.n+1 end
end
local function claims(s)return (G.GAME.jfus_bian_claims or {})[s.uid or ''] or 0 end
local function mark(s)
 if not s.uid then G.GAME.jfus_bian_serial=(G.GAME.jfus_bian_serial or 0)+1;s.uid='pengelding_'..G.GAME.jfus_bian_serial end
 local q=G.GAME.jfus_choices;q[#q].claim_owner=s.uid
end
local function salerow()return money('Patrimonio',salevalue)end
local function ownrow()return money('Valor de venta propio',function(s,card)return own(card)end)end
local function hr(f)return x('Factor por retenida',f)end
local function level(c)return ((G.GAME.hands or {})[c.scoring_name] or {}).level or 0 end
local function held_suit(v,k)return v and k and not H.stone(v) and v.base and v.base.suit==k end
local function rightstats(card)
 local n,z=0,0;local found=false;for _,v in ipairs(G.jokers and G.jokers.cards or {})do if v==card then found=true end;if found and H.live(v)then n=n+1;z=z+own(v)end end;return n,z
end
local function plainstats()local n,z=0,0;for _,v in ipairs(H.cards(G.jokers))do if not v.edition then n=n+1;z=z+own(v)end end;return n,z end
local function plainfactor()local _,z=plainstats();return 2+.25*u(z,10)end
local function rightfactor(card)local _,z=rightstats(card);return 1.5+.25*u(z,10)end
local function stones()return #H.cards(G.playing_cards,H.stone)end
local function stonewealth()return salevalue()+5*stones()end
local function frep()return cap(25,18)+2 end
local function lastwin(c)return H.round_end(c) and not c.retrigger_joker and last()end
local function buy(c)local d=H.center(c.card);return clean(c) and c.buying_card and d and d.set=='Joker'end
local function acquire(n)local d=R[#R];d.acquire=function(s,card)init(s,card,n)end end
local function update(fn)R[#R].update=fn end
add('pengelding','La bóveda de Midas','Cada retenida: @Factor por retenida@ Multi (X2 + @Aportación por $10@ por cada $10 de patrimonio).|Cada jefe: +$25 al valor de venta propio y +0,25 a la aportación por $10.',{b=0},function(s,c,card)if win(c)then saleadd(card,25);s.b=s.b+1 end;if H.held(c)then return {xmult=heldfactor(2,1+.25*s.b)}end end,nil,{hr(function(s)return heldfactor(2,1+.25*s.b)end),a('Aportación por $10',function(s)return 1+.25*s.b end),ownrow()})
local function saluto(s)nextreward(s,100,function(n)local r={3,3,3};if n%5==0 then r[4]=4 end;return H.offer('Joker',r,1,true,"Sotheby's")end)end
add('saluto',"Sotheby's",'Cada nuevo umbral de $100 de patrimonio: elige un Raro Negativo entre 3 opciones.|Múltiplos de $500 añaden una opción Legendaria. Una vez por umbral.|Cada retenida: @Factor por retenida@ Multi (X1 +0,5 por $10).|Umbrales premiados: @Umbrales premiados@.',{n=0,high=0},function(s,c)if clean(c)then saluto(s)end;if H.held(c)then return {xmult=heldfactor(1,.5)}end end,nil,{hr(function()return heldfactor(1,.5)end),a('Umbrales premiados',field('n')),salerow()})
update(saluto)
add('servilius','El testamento','Jefe: @Etiquetas por jefe@ etiquetas estándar (1 por $25 de patrimonio, máx. 20).|Cada etiqueta externa: +$5 al valor de venta propio.',{},function(s,c,card)if win(c)then tags(cap(25,20),'servilius')end;if tag(c)then saleadd(card,5)end end,nil,{a('Etiquetas por jefe',function()return cap(25,20)end),ownrow()})
R[#R].copy_reward=function(s,c,card) if win(c)then tags(cap(25,20),'servilius') end end
add('sommers','La universidad de los ricos','Tras mano: +@Niveles por mano@ niveles (1 por $25 de patrimonio, máx. 20).|Cada retenida aporta +5 Multi por nivel de la mano jugada.',{},function(s,c,card)if H.held(c)then return {mult=5*level(c)}end;if hand(c)then H.level(c.scoring_name,cap(25,20),card)end end,nil,{a('Niveles por mano',function()return cap(25,20)end)})
add('thalia','El diamante en bruto','Primer descarte de una carta: @Fichas permanentes@ fichas y @Multi permanente@ Multi permanentes (50 y 10 por $10 de patrimonio).|También @Reactivaciones permanentes@ reactivaciones permanentes (1 por $50, máx. 20).',{first=true},function(s,c)local v=first(s,c);if v then H.buff_card(v,50*value(10),10*value(10),cap(50,20))end end,nil,{ch('Fichas permanentes',function()return 50*value(10)end),mu('Multi permanente',function()return 10*value(10)end),a('Reactivaciones permanentes',function()return cap(50,20)end)})
local function wamba(s)nextreward(s,150,function()return H.offer('Joker',{1,1,2,2,3,3},1,true,'La cartera de inversiones')end)end
add('wamba','La cartera de inversiones','Cada rareza diferente aplica X3 Multi: @XMulti actual@.|Cada nuevo umbral de $150 de patrimonio: elige Negativo entre 2 Comunes, 2 Poco Comunes y 2 Raros.|Una vez por umbral. Premios generados: @Umbrales premiados@.',{n=0,high=0},function(s,c)if clean(c)then wamba(s)end;if c.joker_main then return {xmult=H.times(1,3,kinds())}end end,nil,{x('XMulti actual',function()return H.times(1,3,kinds())end),a('Umbrales premiados',field('n')),salerow()})
update(wamba)
add('xinmo','El bolsillo de Doraemon','+2 espacios de comodín iniciales. Cada nuevo umbral de $100 de patrimonio: +1 espacio.|Cada $50: +1 tamaño de mano. Una vez por umbral.|Récord de patrimonio: @Récord@.',{high=0},function(s,c)if clean(c)then high(s,50)end end,function(s)high(s,50);return {joker_slots=2+u(s.high,2),hand_size=s.high}end,{money('Récord',function(s)return 50*math.max(s.high,value(50))end)})
add('bebe','Comprar tiempo','+3 manos por ronda. Seleccionar ciega: +@Manos extra@ manos (1 por $25 de patrimonio, máx. 20).|Ganar ciega: +$5 de valor de venta propio por mano restante.',{},function(s,c,card)if start(c)then H.adjust_round('hands',cap(25,20))end;if H.round_end(c) and not c.retrigger_joker then saleadd(card,5*math.max(0,(G.GAME.current_round or {}).hands_left or 0))end end,function()return {hands=3}end,{a('Manos extra',function()return cap(25,20)end),ownrow()})
add('dongtong','La burbuja de los tulipanes','Cada retenida: @Factor por retenida@ Multi (X2 +1 por $10 de patrimonio).|Cada jefe duplica el valor de venta propio. Jefes X3 puntos.|Multi final @Exponente final@ (^1 +0,05 por $100).',{},function(s,c,card)if start(c)then H.scale_boss(3)end;if win(c)then saleadd(card,own(card))end;if H.held(c)then return {xmult=heldfactor(2,1)}end;if c.final_scoring_step then return H.exponent(1+.05*value(100))end end,nil,{hr(function()return heldfactor(2,1)end),v('Exponente final',function()return 1+.05*value(100)end,'mult','^'),ownrow()})
add('killigrew','El accionista mayoritario','Cada retenida: @Factor por retenida@ Multi (X1 +0,5 por $10 de patrimonio).|Cada vale añade 0,25 a la aportación individual por cada $10.',{},function(s,c)if H.held(c)then return {xmult=heldfactor(1,.5+.25*vouchers())}end end,nil,{hr(function()return heldfactor(1,.5+.25*vouchers())end)})
add('lavatch','Las cuatro fortunas','Palo de la ronda: @Palo actual@. Retenidas de ese palo: @Factor del palo@ Multi.|X2 inicial +0,5 por $10 de patrimonio.|Cada 25 puntuaciones válidas suma 0,5 al factor base de ese palo; progresos independientes.',{suit='',suits={Hearts=0,Diamonds=0,Clubs=0,Spades=0}},function(s,c)if start(c)then s.suit=H.pick({'Hearts','Diamonds','Clubs','Spades'},1,'pengelding_lavatch')[1]end;if score(c) and held_suit(c.other_card,s.suit)then s.suits[s.suit]=s.suits[s.suit]+1 end;if H.held(c)and held_suit(c.other_card,s.suit)then return {xmult=heldfactor(2+.5*u(s.suits[s.suit],25),.5)}end end,nil,{a('Palo actual',function(s)return names[s.suit]or 'Sin elegir'end),x('Factor del palo',function(s)return heldfactor(2+.5*u(s.suits[s.suit]or 0,25),.5)end),a('Corazones',function(s)return s.suits.Hearts%25 ..'/25'end),a('Diamantes',function(s)return s.suits.Diamonds%25 ..'/25'end),a('Tréboles',function(s)return s.suits.Clubs%25 ..'/25'end),a('Picas',function(s)return s.suits.Spades%25 ..'/25'end)})
local function martellino(s,card)
 local n=claims(s);if n>s.claimed then saleadd(card,25*(n-s.claimed));s.claimed=n end
 nextreward(s,250,function()wish('La oferta que no podrás rechazar');mark(s);return true end)
end
add('martellino','La oferta que no podrás rechazar','Cada nuevo umbral de $250 de patrimonio: elige cualquier comodín no Divino desbloqueado Negativo.|Cada umbral recompensa una sola vez. Cada deseo reclamado: +$25 al valor de venta propio.|Deseos reclamados: @Deseos reclamados@.',{n=0,high=0,claimed=0},function(s,c,card)if clean(c)then martellino(s,card)end end,nil,{a('Deseos reclamados',claims),a('Deseos generados',field('n')),ownrow()})
update(martellino)
add('nai_teh','La mansión de los Winchester','Jefe: +@Tamaño por jefe@ tamaño de mano (1 por $25 de patrimonio, máx. 10).|Cada retenida: @Multi por retenida@ Multi (+10 por unidad obtenida).',{h=0},function(s,c)if win(c)then s.h=s.h+cap(25,10)end;if H.held(c)then return {mult=10*s.h}end end,function(s)return {hand_size=s.h}end,{a('Tamaño por jefe',function()return cap(25,10)end),mu('Multi por retenida',function(s)return 10*s.h end)})
add('pace','Compre ahora, venda después','Comodines no legendarios cuestan $4.|Cada 10 comodines comprados: elige gratis entre Común, Poco Común y Raro.|Si patrimonio alcanza $100 al generar el premio: Negativo.|(@Compras~10@)',{n=0},function(s,c)if buy(c)then tick(s,'n',1,10,function()H.offer('Joker',{1,2,3},1,salevalue()>=100,'Compre ahora, venda después')end)end end,function()return {shop_nonlegend_price=4}end,{p('n','Compras',10),salerow()})
add('thomazina','El ábaco de oro','Numerada puntuada aporta @Fichas acumuladas@ fichas acumulativas (+10 inicial).|Cada puntuación suma su valor por @Factor de patrimonio@ (1 por $10 de patrimonio, mín. 1).',{chips=10},function(s,c)if score(c)then local n=num(c.other_card);if n then s.chips=s.chips+n*math.max(1,value(10));return {chips=s.chips}end end end,nil,{ch('Fichas acumuladas',field('chips')),a('Factor de patrimonio',function()return math.max(1,value(10))end)})
add('touchstone','La caja fuerte','+4 tamaño de mano inicial más 1 por $50 de patrimonio.|Cada retenida: @Fichas por retenida@ fichas y @Multi por retenida@ Multi (50 y 10 por $25).',{},function(s,c)if H.held(c)then return {chips=50*value(25),mult=10*value(25)}end end,function()return {hand_size=4+value(50)}end,{ch('Fichas por retenida',function()return 50*value(25)end),mu('Multi por retenida',function()return 10*value(25)end)})
local function zerco(s)s.stock=s.stock+high(s,100)end
add('zerco','El toque de Midas','Primera carta puntuada de ronda: @Fichas permanentes@ fichas y @Multi permanente@ Multi permanentes (25 y 5 por $10 de patrimonio).|Cada nuevo umbral de $100 almacena 1 carga; gasta hasta 10 por ronda para darle 1 reactivación permanente por carga.|Cargas: @Cargas@.',{stock=0,high=0,first=true},function(s,c)if clean(c)then zerco(s)end;if start(c)then s.first=true end;if score(c)and s.first then s.first=false;local n=math.min(10,s.stock);s.stock=s.stock-n;H.buff_card(c.other_card,25*value(10),5*value(10),n)end end,nil,{ch('Fichas permanentes',function()return 25*value(10)end),mu('Multi permanente',function()return 5*value(10)end),a('Cargas',field('stock'))})
update(zerco)
add('angoulevent','La máquina de interés compuesto','Reactiva todas las puntuadas @Reactivaciones por carta@ veces adicionales (2 +1 por $25 de patrimonio, máx. 20).|Cada 500 puntuaciones: +$10 al valor de venta propio. (@Puntuaciones~500@)',{n=0},function(s,c,card)if score(c)then tick(s,'n',1,500,function()saleadd(card,10)end)end;if rep(c)then return {repetitions=frep()}end end,nil,{a('Reactivaciones por carta',frep),p('n','Puntuaciones',500),ownrow()})
add('archy','Vivir de las rentas','Salir de tienda: cobra @Dinero al salir@ sin vender comodines (@Proporción@ de patrimonio).|Cada jefe suma 5% del valor de venta (20% inicial).|Cada retenida: @Factor por retenida@ Multi (X1 +0,01 por $10).',{b=0},function(s,c)if win(c)then s.b=s.b+1 end;if clean(c)and c.ending_shop then H.money(salevalue()*(.2+.05*s.b))end;if H.held(c)then return {xmult=heldfactor(1,.01)}end end,nil,{money('Dinero al salir',function(s)return salevalue()*(.2+.05*s.b)end),pct('Proporción',function(s)return 20+5*s.b end),hr(function()return heldfactor(1,.01)end)})
add('bluet','El precio de un alma','Seleccionar ciega: @Espectrales por ciega@ Espectrales Negativas aleatorias (1 por $50 de patrimonio, mín. 1, máx. 10).|Cada Espectral usada: +$5 al valor de venta propio.',{},function(s,c,card)if start(c)then H.random_spawn('Spectral',math.max(1,cap(50,10)),true,'pengelding_bluet')end;if spectral(c)then saleadd(card,5)end end,nil,{a('Espectrales por ciega',function()return math.max(1,cap(50,10))end),ownrow()})
R[#R].copy_reward=function(s,c,card) if start(c)then H.random_spawn('Spectral',math.max(1,cap(50,10)),true,'pengelding_bluet') end end
add('dor','La última voluntad','Última mano: Multi final @Exponente última mano@ (^1,3 +0,1 por $25 de patrimonio).|Ganar ciega con última mano: +$25 al valor de venta propio.',{},function(s,c,card)if lastwin(c)then saleadd(card,25)end;if c.final_scoring_step and last()then return H.exponent(1.3+.1*value(25))end end,nil,{v('Exponente última mano',function()return 1.3+.1*value(25)end,'mult','^'),ownrow()})
add('eulenspiegel','Fausto','X10 Multi y $100 de venta iniciales. Cada ciega pequeña o grande ganada: +$25 de venta.|Jefe: reduce futuros jefes 5% multiplicativo por cada $25 de patrimonio; luego pierde 20% de venta propia.|Cada retenida: @Factor por retenida@ Multi (X1 +0,5 por $10).|Requisito futuro: @Requisito de jefe@.',{b=1,initialized=false},function(s,c,card)if clean(c)then init(s,card,100)end;if start(c)then H.scale_boss(s.b)end;if win(c)then s.b=s.b*.95^value(25);saleadd(card,-(own(card)-math.floor(own(card)*.8)))elseif H.round_end(c) and not c.retrigger_joker then saleadd(card,25)end;if c.joker_main then return {xmult=10}end;if H.held(c)then return {xmult=heldfactor(1,.5)}end end,nil,{hr(function()return heldfactor(1,.5)end),pct('Requisito de jefe',function(s)return 100*s.b end),ownrow()})
acquire(100)
add('fantasio','El tesoro del arcoíris','Cada palo original distinto entre retenidas aplica factor @Factor por palo@ Multi (X2 +0,5 por $25 de patrimonio).|Con los cuatro palos: +$2 al valor de venta propio tras la mano.',{},function(s,c,card)if c.joker_main or hand(c)then local n=suitcount(H.cards(G.hand),true);if c.joker_main then return {xmult=H.times(1,2+.5*value(25),n)}end;if n==4 then saleadd(card,2)end end end,nil,{x('Factor por palo',function()return 2+.5*value(25)end),a('Palos retenidos',function()return suitcount(H.cards(G.hand),true)end)})
add('fortunato','Fort Knox','Cada Piedra añade $5 al patrimonio considerado (@Patrimonio considerado@), sin cambiar precios reales.|Piedra puntuada: @Fichas permanentes@ fichas permanentes (+10 por $10 de ese patrimonio).|Cada 25 puntuaciones de Piedra convierte hasta 3 básicas distintas en Piedras. (@Piedras puntuadas~25@)',{n=0},function(s,c)if score(c) and H.stone(c.other_card)then H.buff_card(c.other_card,10*u(stonewealth(),10),0,0);tick(s,'n',1,25,function()for _,v in ipairs(H.pick(H.cards(G.playing_cards,function(v)return not H.enhanced(v)end),3,'pengelding_fortunato'))do stone(v)end end)end end,nil,{money('Patrimonio considerado',stonewealth),ch('Fichas permanentes',function()return 10*u(stonewealth(),10)end),p('n','Piedras puntuadas',25)})
add('guillaume','El avaro','Cada espacio vacío aplica factor @Factor por espacio@ Multi (X1,15 +0,01 por $10 de patrimonio).|Cada jefe con menos de 5 comodines aumenta $5 su valor de venta. Cada 3 jefes válidos añade 1 espacio.',{j=0},function(s,c,card)if win(c)and #G.jokers.cards<5 then s.j=s.j+1;saleadd(card,5)end;if c.joker_main then return {xmult=H.times(1,1.15+.01*value(10),H.empty_slots())}end end,function(s)return {joker_slots=u(s.j,3)}end,{x('Factor por espacio',function()return 1.15+.01*value(10)end),ownrow(),p('j','Jefes válidos',3)})
add('komar','La cooperativa','Cada puntuada aporta @Proporción@ de las fichas base de las demás jugadas (100% +25 puntos por $10 de patrimonio).|Cada 100 puntuaciones: +$5 al valor de venta propio. (@Puntuaciones~100@)',{n=0},function(s,c,card)if score(c)then local k=1+.25*value(10);tick(s,'n',1,100,function()saleadd(card,5)end);return {chips=baseother(c)*k}end end,nil,{pct('Proporción',function()return 100+25*value(10)end),p('n','Puntuaciones',100),ownrow()})
add('nedda','Las joyas de la Corona','Reina retenida: @Factor por Reina@ Multi (X3 +1 por $10 de patrimonio).|Reina puntuada: +$1 al valor de venta propio; si mejorada, +$3.',{},function(s,c,card)if score(c)and queen(c.other_card)then saleadd(card,H.enhanced(c.other_card)and 3 or 1)end;if H.held(c)and queen(c.other_card)then return {xmult=heldfactor(3,1)}end end,nil,{x('Factor por Reina',function()return heldfactor(3,1)end),ownrow()})
add('nichola','La heredera','Inicio de ronda: todas las Reinas reciben @Fichas por Reina@ fichas y @Multi por Reina@ Multi permanentes (10 y 2 por $10 de patrimonio).|Cada jefe: +1 reactivación permanente a todas las Reinas y +$10 al valor de venta propio.',{},function(s,c,card)if start(c)then H.buff_deck(queen,10*value(10),2*value(10),0)end;if win(c)then H.buff_deck(queen,0,0,1);saleadd(card,10)end end,nil,{ch('Fichas por Reina',function()return 10*value(10)end),mu('Multi por Reina',function()return 2*value(10)end),ownrow()})
add('pellesini','La póliza de Lázaro','Destruir no Divino: guarda carga de rareza (@Cargas@).|Jefe: gasta 1 por $25 de patrimonio para generar Negativos de esas rarezas, mayor primero (máx. 10).|Sus creaciones no producen cargas.',{credits={}},function(s,c)if c.joker_type_destroyed and not c.selling_card then H.store_rarity(s,c)end;if win(c)then for i=1,cap(25,10)do if not consume(s)then break end end end end,nil,{a('Cargas',function(s)return #s.credits end),a('Creaciones por jefe',function(s)return math.min(#s.credits,cap(25,10))end)})
add('pipine','Dinero a la basura','+5 descartes iniciales. Cada nuevo umbral de $100 de patrimonio: +1 descarte permanente.|Cada carta descartada: +$1 al valor de venta propio.|Cada retenida: @Factor por retenida@ Multi (X1 +0,5 por $10).',{high=0},function(s,c,card)if clean(c)and H.discard(c)then saleadd(card,1)end;if clean(c)then high(s,100)end;if H.held(c)then return {xmult=heldfactor(1,.5)}end end,function(s)high(s,100);return {discards=5+s.high}end,{hr(function()return heldfactor(1,.5)end),ownrow()})
add('pompey','La pirámide de Wall Street','Cada comodín a la derecha, incluido él mismo, aplica factor @Factor por comodín@ Multi (X1,5 +0,25 por $10 de venta combinada de esos comodines).|Todos los factores se multiplican: @XMulti actual@.',{},function(s,c,card)if c.joker_main then local n=rightstats(card);return {xmult=H.times(1,rightfactor(card),n)}end end,nil,{x('Factor por comodín',function(s,card)return rightfactor(card)end),x('XMulti actual',function(s,card)local n=rightstats(card);return H.times(1,rightfactor(card),n)end)})
add('silvio','Matrimonio por conveniencia','Cada Reina retenida reactiva a Reyes puntuados 1 vez más 1 por $25 de patrimonio (máx. 20 por Rey).|Actualmente @Reactivaciones por Rey@ por Rey.|Cada Rey puntuado: +$1 al valor de venta propio.',{},function(s,c,card)if rep(c)and king(c.other_card)then return {repetitions=math.min(20,held(queen)*(1+value(25)))}end;if score(c)and king(c.other_card)then saleadd(card,1)end end,nil,{a('Reactivaciones por Rey',function()return math.min(20,held(queen)*(1+value(25)))end),ownrow()})
local function life(s)s.left=s.left+high(s,250)end
add('taillefer','Todo o nada','@XMulti actual@ Multi (X5 inicial); venta inicial $50.|Cada mano: +0,5 al XMulti y +$5 de venta propia.|Se destruye tras 4 jefes; cada nuevo umbral de $250 de patrimonio prolonga 1 jefe.|Restan @Jefes restantes@ jefes; antes de destruirse paga el triple de su valor de venta.',{x=5,left=4,high=0,initialized=false,paid=false},function(s,c,card)if clean(c)then init(s,card,50);life(s)end;if hand(c)then s.x=s.x+.5;saleadd(card,5);life(s)end;if win(c)then s.left=s.left-1;if s.left<=0 and not s.paid and H.destroy({card})then s.paid=true;H.money(3*own(card))end end;if c.joker_main then return {xmult=s.x}end end,nil,{x('XMulti actual',field('x')),a('Jefes restantes',field('left')),ownrow(),money('Pago final',function(s,card)return 3*own(card)end)})
acquire(50);update(life)
add('talhak','El mercado negro','Jefe: elige @Espectrales por jefe@ Espectrales no secretas Negativas (1 por $50 de patrimonio, mín. 1, máx. 10).|Cada Espectral usada: +$10 al valor de venta propio y +0,1 al factor por retenida.|Cada retenida: @Factor por retenida@ Multi (X1 inicial).',{t=0},function(s,c,card)if win(c)then spec(math.max(1,cap(50,10)),'El mercado negro')end;if spectral(c)then s.t=s.t+1;saleadd(card,10)end;if H.held(c)then return {xmult=1+.1*s.t}end end,nil,{a('Espectrales por jefe',function()return math.max(1,cap(50,10))end),hr(function(s)return 1+.1*s.t end),ownrow()})
R[#R].copy_reward=function(s,c,card) if win(c)then spec(math.max(1,cap(50,10)),'El mercado negro') end end
add('tarlton','El libro mayor','Aporta @Fichas adicionales@ fichas (@Proporción@ de las fichas totales de mano anterior; primera: 500).|100% inicial +25 puntos porcentuales por $10 de patrimonio.',{last=500},function(s,c)if start(c)then s.last=500 end;if c.joker_main then return {chips=s.last*(1+.25*value(10))}end;if clean(c)and c.final_scoring_step and hand_chips then s.last=hand_chips end end,nil,{ch('Fichas adicionales',function(s)return s.last*(1+.25*value(10))end),pct('Proporción',function()return 100+25*value(10)end)})
add('toto','La fotocopiadora de billetes','Etiqueta estándar externa (no Doble): @Copias por etiqueta@ copias adicionales (2 +1 por $25 de patrimonio, máx. 20).|Cada etiqueta válida: +$5 al valor de venta propio.|Etiquetas de Joker Fusion no activan efectos.',{},function(s,c,card)if tag(c,true)then H.duplicate_tag(c,math.min(20,2+value(25)));saleadd(card,5)end end,nil,{a('Copias por etiqueta',function()return math.min(20,2+value(25))end),ownrow()})
add('you_zhan','Oro de 24 quilates','Cada comodín sin edición aplica factor @Factor por comodín@ Multi (X2 +0,25 por $10 de venta combinada de esos comodines).|Cada jefe con exclusivamente comodines sin edición: +$50 al valor de venta propio.',{},function(s,c,card)if win(c)and noedition()==#H.cards(G.jokers)then saleadd(card,50)end;if c.joker_main then return {xmult=H.times(1,plainfactor(),noedition())}end end,nil,{x('Factor por comodín',plainfactor),ownrow()})
return R
end
