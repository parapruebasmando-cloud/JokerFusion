return function(H)
local R={}
local function u(n,d)return math.floor(n/d)end
local function clean(c)return H.clean_event(c)end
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
local function tick(s,k,n,step,fn)local old=s[k] or 0;s[k]=old+n;for i=u(old,step)+1,u(s[k],step)do fn(i)end end
local function rank(v)return not H.stone(v) and H.rank(v)end
local function queen(v)return rank(v)==12 end
local function king(v)return rank(v)==13 end
local function num(v)local n=rank(v);return n and n>=2 and n<=10 and n end
local function held(f)return #H.cards(G.hand,function(v)return not v.debuff and (not f or f(v))end)end
local function vouchers()local n=0;for _,v in pairs(G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
local function spectral(c)local v=H.center(c.consumeable);return clean(c) and c.using_consumeable and v and v.set=='Spectral'end
local function first(s,c)if start(c)then s.first=true end;if clean(c) and c.pre_discard and not c.hook and s.first then s.first=false;local a=c.full_hand or {};if #a==1 then return a[1]end end end
local function last()return ((G.GAME.current_round or {}).hands_left or 1)==0 end
local function rep(c)return c.repetition and c.cardarea==G.play and not c.retrigger_joker and c.other_card and not c.other_card.debuff end
local function baseother(c)local n=0;for _,v in ipairs(c.full_hand or G.play.cards or {})do if v~=c.other_card then n=n+(v.base and v.base.nominal or 0)end end;return n end
local function rarity(r)return tonumber(r)or({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r]or 0 end
local names={Hearts='Corazones',Diamonds='Diamantes',Clubs='Tréboles',Spades='Picas'}
local function stone(v)local def=G.P_CENTERS.m_stone;if not(def and v.set_ability)then return end;local keep={};for k,val in pairs(v.ability or {})do if type(k)=='string' and (k:match('^perma_')or k=='jfus_perma_reps')then keep[k]=val end end;v:set_ability(def);for k,val in pairs(keep)do v.ability[k]=val end end
local function wish(source)local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q;q[#q+1]={set='Joker',n=1,negative=true,source=source,non_divine=true};H.feedback('Premio disponible')end
local function spec(n,name)local keys=H.pool('Spectral',function(v)return v.key~='c_soul' and v.key~='c_black_hole' and not v.soul_set and not v.hidden end);if #keys==0 then return end;for i=1,n do if H.queue_choice('Spectral',1,true,name)then local q=G.GAME.jfus_choices;local copy={};for j,k in ipairs(keys)do copy[j]=k end;q[#q].keys=copy end end end
local function p(k,l,n)return {field=k,label=l,step=n}end
local function v(l,f,c,pre,suf)return {label=l,fn=f,colour=c,prefix=pre,suffix=suf}end
local function a(l,f)return v(l,f,'attention')end
local function x(l,f)return v(l,f,'mult','X')end
local function ch(l,f)return v(l,f,'chips','+')end
local function mu(l,f)return v(l,f,'mult','+')end
local function money(l,f)return v(l,f,'money','$')end
local function pct(l,f)return v(l,f,'attention','','%')end
local function field(k)return function(s)return s[k]end end
local function add(key,name,desc,state,fn,passive,live)local lines={};for line in desc:gmatch('[^|]+')do lines[#lines+1]=line:gsub("~(%d+)@","|%1@") end;R[#R+1]={id='wamba_'..key,a='j_aij_wamba',b='j_aij_'..key,name=name,desc=lines,state=state,calculate=fn,passive=passive,live=live}end
local function cnt(t)local n=0;for _ in pairs(t or {})do n=n+1 end;return n end
local function cap(n)return math.min(20,n)end
local function xm(f)return x('XMulti actual',f)end
local function ex(f)return v('Exponente final',f,'mult','^')end
local function mixed(name,neg,legend)local t={1,1,2,2,3,3};if legend then t[#t+1]=4 end;return H.offer('Joker',t,1,neg~=false,name)end
local function leg(name)return H.offer('Joker',{4,4,4},1,true,name)end
local function jokers()return H.cards(G and G.jokers)end
local function rk(v)local r=(H.center(v)or {}).rarity;local n=rarity(r);return n~=0 and n or r end
local function byrarity()local t={};for _,v in ipairs(jokers())do local r=rk(v);if r then t[r]=(t[r]or 0)+1 end end;return t end
local function kinds()return cnt(byrarity())end
local function distinct()local t={};for _,v in ipairs(jokers())do local k=(H.center(v)or {}).key;if k then t[k]=true end end;return cnt(t)end
local function pow(base,n)return H.times(1,base,n)end
local function rarepow(f)return pow(f,kinds())end
local function eligible_key(v)local d=H.center(v);return d and d.set=='Joker' and d.key end
-- Persistent collection of center keys; existing holdings are baseline, not acquisitions.
local function scan(s,card,initial,fn)
 s.seen=s.seen or {};local function record(k)if k and not s.seen[k] then s.seen[k]=true;if not initial then s.n=(s.n or 0)+1;if fn then fn(s)end end end end
 local first=not s.collection_started
 if first then s.collection_started=true;initial=true end
 record(eligible_key(card));for _,v in ipairs(jokers())do record(eligible_key(v))end
 for _,e in ipairs(G.GAME.jfus_reserve or {})do record(e.key)end
end
local function track(fn)
 local d=R[#R];d.acquire=function(s,card)scan(s,card,true,fn)end
 d.update=function(s,card)scan(s,card,false,fn)end;d.observe_acquisitions=true
 local calc=d.calculate;d.calculate=function(s,c,card)if clean(c)and not(c.joker_main or c.individual or c.repetition or c.final_scoring_step)then scan(s,card,false,fn)end;return calc(s,c,card)end
end
local function progress(n)return p('n','Comodines adquiridos',n)end
local function paircount(card)
 local groups={};for _,v in ipairs(jokers())do local k=eligible_key(v);local r=rk(v);if v~=card and k and r then local g=groups[r]or {};groups[r]=g;g[k]=(g[k]or 0)+1 end end
 local n=0;for _,g in pairs(groups)do local total,m=0,0;for _,v in pairs(g)do total=total+v;m=math.max(m,v)end;n=n+math.min(u(total,2),total-m)end;return n
end
local function exactfour(card)local t={};local n=0;for _,v in ipairs(jokers())do if v~=card then n=n+1;local r=rk(v);if r then t[r]=true end end end;return n==4 and cnt(t)==4 end
local function yin()
 local a,b={},{};local plain=0;for _,v in ipairs(jokers())do local r=rk(v);if not v.edition then plain=plain+1 end;if r then local t=v.edition and b or a;t[r]=(t[r]or 0)+1 end end
 local n=0;local basic=true;for r,v in pairs(a)do n=n+math.min(v,b[r]or 0)end;for r=1,4 do if not a[r]or not b[r]then basic=false end end;return plain,n,basic
end
local function ranksheld()local t={};for _,v in ipairs(H.cards(G.hand))do local r=rank(v);if r and not v.debuff then t[r]=true end end;return cnt(t)end
local function suits(c)local t={};for _,v in ipairs(c.scoring_hand or {})do local k=v.base and v.base.suit;if names[k]and not v.debuff then t[k]=true end end;return cnt(t)end
local function rightlist(card)local out={};local found=false;for _,v in ipairs(jokers())do if found then out[#out+1]=v end;if v==card then found=true end end;return out end
local function uid(s)if not s.uid then G.GAME.jfus_bian_serial=(G.GAME.jfus_bian_serial or 0)+1;s.uid='wamba_'..G.GAME.jfus_bian_serial end;return s.uid end
local function claimmark(s)local q=G.GAME.jfus_choices;q[#q].claim_owner=uid(s)end
local function claims(s)return (G.GAME.jfus_bian_claims or {})[s.uid or '']or 0 end
local function plainwishes(s,name)wish(name);claimmark(s)end
local function tickmix(s,k,n,d,name)tick(s,k,n,d,function()mixed(name,true)end)end
local function power(n,k)return H.times(n,2,k)end
add('wamba','El arca de Noé','Cada pareja de comodines diferentes de igual rareza (sin este Divino) aplica X3 Multi: @XMulti actual@.|Jefe: elige Negativo entre 2 Comunes, 2 Poco Comunes, 2 Raros y 2 Legendarios.',{},function(s,c,card)if win(c)then H.offer('Joker',{1,1,2,2,3,3,4,4},1,true,'El arca de Noé')end;if c.joker_main then return {xmult=pow(3,paircount(card))}end end,nil,{xm(function(s,card)return pow(3,paircount(card))end)})
add('xinmo','La casa sin paredes','+2 espacios de comodín, +1 cada 5 comodines distintos adquiridos. (@Comodines adquiridos~5@)|Cada rareza distinta proporciona +2 tamaño de mano: @Tamaño extra@.',{n=0},function()end,function(s)return {joker_slots=2+u(s.n,5),hand_size=2*kinds()}end,{progress(5),a('Tamaño extra',function()return 2*kinds()end)})
track()
add('bebe','La baraja de posibilidades','+2 manos iniciales; seleccionar ciega añade @Manos extra@ (1 por rareza distinta).|Cada 25 manos: elige Negativo entre 2 Comunes, 2 Poco Comunes y 2 Raros. (@Manos jugadas~25@)',{n=0},function(s,c)if start(c)then H.adjust_round('hands',kinds())end;if hand(c)then tickmix(s,'n',1,25,'La baraja de posibilidades')end end,function()return {hands=2}end,{a('Manos extra',kinds),p('n','Manos jugadas',25)})
add('dongtong','El efecto Frankenstein','Cada rareza distinta aplica @Factor individual@ Multi (X5 inicial).|Cada 10 comodines distintos adquiridos duplica el factor y suma 0,05 a @Exponente final@. (@Comodines adquiridos~10@)|Jefes X3 puntos.',{n=0},function(s,c)if start(c)then H.scale_boss(3)end;if c.joker_main then return {xmult=rarepow(power(5,u(s.n,10)))}end;if c.final_scoring_step then return H.exponent(1+.05*u(s.n,10))end end,nil,{x('Factor individual',function(s)return power(5,u(s.n,10))end),ex(function(s)return 1+.05*u(s.n,10)end),progress(10)})
track()
local function monopoly(s)local n=u(vouchers(),5);for i=s.high+1,n do if not mixed('El monopolio',true,true)then break end;s.high=i end end
add('killigrew','El monopolio','Cada vale aplica X2 Multi por cada rareza distinta: @XMulti actual@.|Cada nuevo múltiplo de 5 vales: elige Negativo entre 2 Comunes, 2 Poco Comunes, 2 Raros y 1 Legendario. (@Vales premiados@)',{high=0},function(s,c)if clean(c)and not(c.joker_main or c.individual or c.repetition or c.final_scoring_step)then monopoly(s)end;if c.joker_main then return {xmult=pow(2,vouchers()*kinds())}end end,nil,{xm(function()return pow(2,vouchers()*kinds())end),a('Vales premiados',function(s)return s.high*5 end)})
R[#R].update=monopoly
local suitids={Hearts=1,Diamonds=2,Clubs=3,Spades=4}
local function prism(k)local t=byrarity();local other=0;for r,n in pairs(t)do if type(r)~='number'or r<1 or r>4 then other=other+1 end end;return 2+.5*(t[suitids[k]]or 0)+.25*other end
add('lavatch','El prisma de Newton','Al puntuar: Corazones @Corazones@, Diamantes @Diamantes@, Tréboles @Tréboles@, Picas @Picas@ Multi.|X2 inicial; +0,5 por Común, Poco Común, Raro o Legendario respectivamente. Otras rarezas suman 0,25 a todos.',{},function(s,c)if score(c)and not H.stone(c.other_card)then local k=c.other_card.base and c.other_card.base.suit;if suitids[k]then return {xmult=prism(k)}end end end,nil,{x('Corazones',function()return prism('Hearts')end),x('Diamantes',function()return prism('Diamonds')end),x('Tréboles',function()return prism('Clubs')end),x('Picas',function()return prism('Spades')end)})
local function wishneed(s)return math.max(3,10-u(claims(s),5))end
local function wishcheck(s)while s.bank>=wishneed(s)do s.bank=s.bank-wishneed(s);plainwishes(s,'El catálogo de los imposibles')end end
add('martellino','El catálogo de los imposibles','Cada @Comodines necesarios@ comodines distintos adquiridos: elige cualquier comodín no Divino desbloqueado Negativo.|Cada 5 deseos reclamados reduce el requisito en 1 (mín. 3).|Progreso: @Progreso de deseo@.',{n=0,bank=0},function()end,nil,{a('Comodines necesarios',wishneed),a('Progreso de deseo',function(s)return s.bank..' de '..wishneed(s)end)})
track(function(s)s.bank=s.bank+1;wishcheck(s)end);R[#R].on_claim=wishcheck
add('nai_teh','La ciudad de los mil habitantes','Jefe: aumenta tamaño de mano en @Rarezas distintas@ (una unidad por rareza).|Cada 10 unidades ganadas: elige Negativo entre 2 Comunes, 2 Poco Comunes y 2 Raros. (@Tamaño ganado~10@)',{n=0},function(s,c)if win(c)then tickmix(s,'n',kinds(),10,'La ciudad de los mil habitantes')end end,function(s)return {hand_size=s.n}end,{a('Rarezas distintas',kinds),p('n','Tamaño ganado',10)})
add('pace','El bazar de Estambul','Comodines no legendarios cuestan $4.|Salir de tienda: elige gratis entre 2 Comunes, 2 Poco Comunes y 2 Raros; Negativo si posees 4 rarezas distintas al ofrecerse.|Rarezas: @Rarezas distintas@.',{},function(s,c)if clean(c)and c.ending_shop then mixed('El bazar de Estambul',kinds()>=4)end end,function()return {shop_nonlegend_price=4}end,{a('Rarezas distintas',kinds)})
add('thomazina','La tabla periódica','Cartas numeradas puntuadas: suma su valor por cada rareza distinta a @Fichas acumuladas@ fichas (10 iniciales).|Cada 10 comodines distintos adquiridos duplica las fichas. (@Comodines adquiridos~10@)',{n=0,chips=10},function(s,c)if score(c)and num(c.other_card)then s.chips=s.chips+num(c.other_card)*kinds()end;if c.joker_main then return {chips=s.chips}end end,nil,{ch('Fichas acumuladas',field('chips')),progress(10)})
track(function(s)if s.n%10==0 then s.chips=s.chips*2 end end)
local function touch(s)s.high=math.max(s.high,u(distinct(),10))end
add('touchstone','El abanico de posibilidades','+4 tamaño de mano; cada nuevo múltiplo de 10 comodines distintos simultáneos concede +2 permanentes.|Cada rango distinto retenido aporta +50 fichas y +10 Multi por rareza distinta.|Tamaño extra: @Tamaño extra@.',{high=0},function(s,c)if clean(c)and not(c.joker_main or c.individual or c.repetition or c.final_scoring_step)then touch(s)end;if c.joker_main then local n=ranksheld()*kinds();return {chips=50*n,mult=10*n}end end,function(s)return {hand_size=4+2*s.high}end,{a('Tamaño extra',function(s)return 4+2*s.high end),a('Comodines distintos',distinct)})
R[#R].update=touch;R[#R].acquire=touch;R[#R].observe_acquisitions=true
add('zerco','La huella dactilar','Primera carta puntuada por ronda: +50 fichas y +10 Multi permanentes por rareza distinta; @Reactivaciones otorgadas@ reactivaciones permanentes (1 cada 5 comodines distintos, máx. 20).',{first=false},function(s,c)if start(c)then s.first=true end;if score(c)and s.first then s.first=false;H.buff_card(c.other_card,50*kinds(),10*kinds(),cap(u(distinct(),5)))end end,nil,{a('Reactivaciones otorgadas',function()return cap(u(distinct(),5))end)})
add('angoulevent','La orquesta sinfónica','Reactiva cartas puntuadas @Reactivaciones otorgadas@ veces adicionales (1 por rareza distinta, máx. 20).|Cada 10 comodines distintos adquiridos suma 2 al Multi global @XMulti actual@. (@Comodines adquiridos~10@)',{n=0},function(s,c)if rep(c)then return {repetitions=cap(kinds())}end;if c.joker_main then return {xmult=1+2*u(s.n,10)}end end,nil,{a('Reactivaciones otorgadas',function()return cap(kinds())end),xm(function(s)return 1+2*u(s.n,10)end),progress(10)})
track()
add('archy','La feria mundial','Salir de tienda: @Pago por rareza@ por rareza distinta y @Pago por comodín@ por comodín distinto.|Cada jefe duplica ambas recompensas.',{bosses=0},function(s,c)if win(c)then s.bosses=s.bosses+1 end;if clean(c)and c.ending_shop then H.money(power(25*kinds()+5*distinct(),s.bosses))end end,nil,{money('Pago por rareza',function(s)return power(25,s.bosses)end),money('Pago por comodín',function(s)return power(5,s.bosses)end)})
add('bluet','El aquelarre','Seleccionar ciega: @Espectrales generadas@ Espectrales Negativas (1 por rareza distinta, máx. 10).|Cada 10 Espectrales usadas: elige Negativo entre 2 Comunes, 2 Poco Comunes y 2 Raros. (@Espectrales usadas~10@)',{n=0},function(s,c)if start(c)then H.random_spawn('Spectral',math.min(10,kinds()),true,'wamba_bluet',nil,'jfus_bluet')end;if spectral(c)then tickmix(s,'n',1,10,'El aquelarre')end end,nil,{a('Espectrales generadas',function()return math.min(10,kinds())end),p('n','Espectrales usadas',10)})
R[#R].copy_reward=function(s,c,card) if start(c)then H.random_spawn('Spectral',math.min(10,kinds()),true,'wamba_bluet',nil,'jfus_bluet') end end
add('dor','La última pieza del rompecabezas','Última mano: Multi final @Exponente final@ (^1,3 +0,15 por rareza distinta).|Gana ciega con última mano y al menos 4 rarezas: elige Legendario Negativo entre 3 opciones.',{},function(s,c)if H.round_end(c)and clean(c)and last()and kinds()>=4 then leg('La última pieza del rompecabezas')end;if c.final_scoring_step and last()then return H.exponent(1.3+.15*kinds())end end,nil,{ex(function()return 1.3+.15*kinds()end)})
add('eulenspiegel','El círculo de Ouroboros','Cada rareza distinta aplica @Factor individual@ Multi (X4 inicial).|Jefe: reduce requisitos futuros 5% por rareza multiplicativamente y resta 1 al factor (mín. 1).|Cada 5 comodines distintos adquiridos suma 2 al factor. (@Comodines adquiridos~5@)',{n=0,factor=4,scale=1},function(s,c)if start(c)then H.scale_boss(s.scale)end;if win(c)then s.scale=s.scale*.95^kinds();s.factor=math.max(1,s.factor-1)end;if c.joker_main then return {xmult=rarepow(s.factor)}end end,nil,{x('Factor individual',field('factor')),progress(5),pct('Requisito de jefe',function(s)return 100*s.scale end)})
track(function(s)if s.n%5==0 then s.factor=s.factor+2 end end)
add('fantasio','El cubo de Rubik','Cada palo original distinto puntuado aplica @Factor por palo@ Multi (X2 +1 por rareza).|Cuatro palos y al menos 4 rarezas: duplica Multi final, +1 carga.|Cada 10 cargas: elige Legendario Negativo entre 3 opciones. (@Cargas~10@)',{n=0},function(s,c)if c.joker_main then return {xmult=pow(2+kinds(),suits(c))}end;if c.final_scoring_step and suits(c)==4 and kinds()>=4 then return {mult=mult or 0}end;if hand(c)and suits(c)==4 and kinds()>=4 then tick(s,'n',1,10,function()leg('El cubo de Rubik')end)end end,nil,{x('Factor por palo',function()return 2+kinds()end),p('n','Cargas',10)})
add('fortunato','El museo de geología','Tras mano: convierte jugadas no puntuadas en Piedras.|Piedra puntuada: +50 fichas y +10 Multi permanentes por rareza distinta.|Cada 50 puntuaciones de Piedras: elige Negativo entre 2 Comunes, 2 Poco Comunes y 2 Raros. (@Piedras puntuadas~50@)',{n=0},function(s,c)if hand(c)then local seen={};for _,v in ipairs(c.scoring_hand or {})do seen[v]=true end;for _,v in ipairs(c.full_hand or {})do if not seen[v]and H.live(v)then stone(v)end end end;if score(c)and H.stone(c.other_card)then H.buff_card(c.other_card,50*kinds(),10*kinds(),0);tickmix(s,'n',1,50,'El museo de geología')end end,nil,{p('n','Piedras puntuadas',50),ch('Fichas permanentes',function()return 50*kinds()end),mu('Multi permanente',function()return 10*kinds()end)})
add('guillaume','Los cuatro mosqueteros','Exactamente 4 comodines de rarezas distintas sin este Divino: Multi final ^1,5.|Cada espacio vacío aplica X2 Multi: @XMulti actual@.|Jefe con composición exacta: +3 espacios de comodín.',{n=0},function(s,c,card)if win(c)and exactfour(card)then s.n=s.n+3 end;if c.joker_main then return {xmult=pow(2,H.empty_slots())}end;if c.final_scoring_step and exactfour(card)then return H.exponent(1.5)end end,function(s)return {joker_slots=s.n}end,{xm(function()return pow(2,H.empty_slots())end),a('Espacios obtenidos',field('n'))})
add('komar','La fuerza de la unión','Cada carta puntuada recibe @Proporción@ de fichas base de las demás jugadas (100% inicial, +100 puntos por rareza).|Cada 10 comodines distintos adquiridos duplica la proporción base. (@Comodines adquiridos~10@)',{n=0},function(s,c)if score(c)then return {chips=baseother(c)*(power(1,u(s.n,10))+kinds())}end end,nil,{pct('Proporción',function(s)return 100*(power(1,u(s.n,10))+kinds())end),progress(10)})
track()
add('nedda','La corte de las naciones','Cada Reina retenida aplica X2 por rareza distinta: @Factor por Reina@ Multi.|Cada 50 Reinas retenidas al jugar manos (sin reactivaciones): elige Negativo entre 2 Comunes, 2 Poco Comunes y 2 Raros. (@Reinas retenidas~50@)',{n=0},function(s,c)if hand(c)then tickmix(s,'n',held(queen),50,'La corte de las naciones')end;if H.held(c)and queen(c.other_card)then return {xmult=rarepow(2)}end end,nil,{x('Factor por Reina',function()return rarepow(2)end),p('n','Reinas retenidas',50)})
add('nichola','El árbol genealógico','Inicio de ronda: Reinas reciben +25 fichas por Común, +10 Multi por Poco Común, 1 reactivación cada 3 Raros (máx. 20).|Cada Legendario suma 100% a las bonificaciones aditivas.|Fichas @Fichas permanentes@; Multi @Multi permanente@; reactivaciones @Reactivaciones otorgadas@.',{},function(s,c)if start(c)then local t=byrarity();local f=1+(t[4]or 0);H.buff_deck(queen,25*(t[1]or 0)*f,10*(t[2]or 0)*f,cap(u(t[3]or 0,3)))end end,nil,{ch('Fichas permanentes',function()local t=byrarity();return 25*(t[1]or 0)*(1+(t[4]or 0))end),mu('Multi permanente',function()local t=byrarity();return 10*(t[2]or 0)*(1+(t[4]or 0))end),a('Reactivaciones otorgadas',function()return cap(u(byrarity()[3]or 0,3))end)})
local function organ(s)
 local t={};for _,r in ipairs(s.credits)do local n=rarity(r);t[n]=(t[n]or 0)+1 end
 local function remove(r)for i,v in ipairs(s.credits)do if rarity(v)==r then table.remove(s.credits,i);return end end end
 -- Mark generated choice cards with the shared rarity origin via claim hook.
 while (t[4]or 0)>0 do if not leg('El banco de órganos')then break end;G.GAME.jfus_choices[#G.GAME.jfus_choices].origin='jfus_rarity_spawn';remove(4);t[4]=t[4]-1 end
 while (t[1]or 0)>0 and (t[2]or 0)>0 and (t[3]or 0)>0 do if not leg('El banco de órganos')then break end;G.GAME.jfus_choices[#G.GAME.jfus_choices].origin='jfus_rarity_spawn';for r=1,3 do remove(r);t[r]=t[r]-1 end end
end
add('pellesini','El banco de órganos','Destruir no Divino almacena su rareza (excepto creaciones de esta familia).|Consume 1 carga Común, Poco Común y Rara o 1 Legendaria: elige Legendario Negativo entre 3 opciones.|Cargas: @Cargas de rareza@.',{credits={}},function(s,c)if clean(c)and c.joker_type_destroyed and not c.selling_card then H.store_rarity(s,c);organ(s)end end,nil,{a('Cargas de rareza',function(s)return #s.credits end)})
add('pipine','El reciclaje selectivo','+5 descartes iniciales. Marca cada rango descartado hasta reunir los 13.|Al completar: reinicia marcas, +1 descarte inicial y elige Negativo entre 2 Comunes, 2 Poco Comunes y 2 Raros. (@Rangos marcados@/13)',{n=0,marks={}},function(s,c)if clean(c)and H.discard(c)then local r=rank(c.other_card);if r and r>=2 and r<=14 then s.marks[r]=true;if cnt(s.marks)==13 then s.marks={};s.n=s.n+1;mixed('El reciclaje selectivo',true)end end end end,function(s)return {discards=5+s.n}end,{a('Rangos marcados',function(s)return cnt(s.marks)end),a('Descartes extra',function(s)return 5+s.n end)})
local function hierarchy(card)local result=1;local prev;for _,v in ipairs(rightlist(card))do local r=rk(v);result=H.times(result,({[1]=2,[2]=3,[3]=5,[4]=10})[r]or 3,1);if prev and r~=prev then result=H.times(result,2,1)end;prev=r end;return result end
add('pompey','La escalera social','Comodines a la derecha: X2 Común, X3 Poco Común, X5 Raro, X10 Legendario, X3 otros.|Cada pareja adyacente de distinta rareza a la derecha aplica X2 adicional.|@XMulti actual@.',{},function(s,c,card)if c.joker_main then return {xmult=hierarchy(card)}end end,nil,{xm(function(s,card)return hierarchy(card)end)})
add('silvio','La coronación','Cada Reina retenida da 1 reactivación por rareza a cada Rey puntuado (máx. 20 por Rey).|Cada 100 Reyes puntuados: elige Negativo entre 2 Comunes, 2 Poco Comunes y 2 Raros; cada quinto premio añade Legendario. (@Reyes puntuados~100@)',{n=0},function(s,c)if score(c)and king(c.other_card)then tick(s,'n',1,100,function(i)mixed('La coronación',true,i%5==0)end)end;if rep(c)and king(c.other_card)then return {repetitions=cap(held(queen)*kinds())}end end,nil,{p('n','Reyes puntuados',100),a('Reactivaciones por Reina',kinds)})
add('taillefer','Los siete días de la creación','@XMulti actual@ (X5 inicial, +0,5 por rareza por mano).|Autodestrucción tras 7 jefes; cada 7 comodines distintos adquiridos prolonga 1 jefe. (@Comodines adquiridos~7@)|Antes de desaparecer: elige cualquier no Divino desbloqueado Negativo. Restan @Jefes restantes@ jefes.',{n=0,x=5,left=7},function(s,c,card)if hand(c)then s.x=s.x+.5*kinds()end;if win(c)then s.left=s.left-1;if s.left<=0 and not s.paid and H.destroy({card})then s.paid=true;wish('Los siete días de la creación')end end;if c.joker_main then return {xmult=s.x}end end,nil,{xm(field('x')),progress(7),a('Jefes restantes',field('left'))})
track(function(s)if s.n%7==0 then s.left=s.left+1 end end)
add('talhak','La biblioteca de Babel','Jefe: elige Espectral no secreta Negativa por rareza distinta (máx. 10).|Cada 7 Espectrales de nombres distintos usadas: elige Legendario Negativo entre 3 opciones y reinicia registro. (@Espectrales distintas@/7)',{marks={}},function(s,c)if win(c)then spec(math.min(10,kinds()),'La biblioteca de Babel')end;if spectral(c)then local k=H.center(c.consumeable).key;if k then s.marks[k]=true;if cnt(s.marks)>=7 then s.marks={};leg('La biblioteca de Babel')end end end end,nil,{a('Espectrales distintas',function(s)return cnt(s.marks)end)})
R[#R].copy_reward=function(s,c,card) if win(c)then spec(math.min(10,kinds()),'La biblioteca de Babel') end end
add('tarlton','El efecto dominó','Aporta @Fichas adicionales@ fichas: @Proporción@ de fichas de la mano anterior por rareza distinta (primera: 500).|Cambiar de mano de póker aumenta 10 puntos porcentuales la aportación por rareza.',{last=500,n=0,previous=false},function(s,c)if start(c)then s.last=500;s.previous=false end;if c.joker_main then return {chips=s.last*(1+.1*s.n)*kinds()}end;if clean(c)and c.final_scoring_step and hand_chips then s.last=hand_chips end;if hand(c)and c.scoring_name then if s.previous and s.previous~=c.scoring_name then s.n=s.n+1 end;s.previous=c.scoring_name end end,nil,{ch('Fichas adicionales',function(s)return s.last*(1+.1*s.n)*kinds()end),pct('Proporción',function(s)return 100+10*s.n end)})
add('toto','La fábrica de estampillas','Etiqueta estándar externa excepto Doble: @Copias por etiqueta@ copias (1 por rareza, máx. 20).|Cada 10 tipos distintos de etiquetas externas: elige Negativo entre 2 Comunes, 2 Poco Comunes y 2 Raros y reinicia registro. (@Tipos distintos@/10)|Etiquetas Joker Fusion excluidas.',{marks={}},function(s,c)if tag(c,false)and not G.P_TAGS[c.tag_added.key].mod then if tag(c,true)then H.duplicate_tag(c,cap(kinds()))end;local k=c.tag_added.key;s.marks[k]=true;if cnt(s.marks)>=10 then s.marks={};mixed('La fábrica de estampillas',true)end end end,nil,{a('Copias por etiqueta',function()return cap(kinds())end),a('Tipos distintos',function(s)return cnt(s.marks)end)})
add('you_zhan','Yin y Yang','Cada comodín sin edición aplica @Factor sin edición@ Multi (X2 inicial).|Cada pareja de igual rareza, uno con edición y otro sin ella, aplica @Factor por pareja@ Multi (X5 inicial); sin repetir cartas.|Jefe con pareja de cada rareza básica: +1 a ambos factores.',{n=0},function(s,c)local a,b,all=yin();if win(c)and all then s.n=s.n+1 end;if c.joker_main then return {xmult=H.times(pow(2+s.n,a),5+s.n,b)}end end,nil,{x('Factor sin edición',function(s)return 2+s.n end),x('Factor por pareja',function(s)return 5+s.n end),a('Parejas',function()local _,n=yin();return n end)})
return R
end
