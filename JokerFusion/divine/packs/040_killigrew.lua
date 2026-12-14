return function(H)
local R={}
local function clean(c)return H.clean_event(c)end
local function start(c)return clean(c) and c.setting_blind end
local function hand(c)return clean(c) and c.after end
local function win(c)return H.boss_win(c)end
local function won(c)return clean(c) and H.round_end(c)end
local function score(c)return clean(c) and H.played(c)end
local function last()return ((G.GAME.current_round or {}).hands_left or 1)==0 end
local function cap(n)return math.min(20,n)end
local function pow(x,n)return H.times(1,x,n)end
local function double(x,n)return H.times(x,2,n or 1)end
local function tick(s,k,n,step,fn)local old=s[k]or 0;s[k]=old+n;local count=math.floor(s[k]/step)-math.floor(old/step);if count>0 then fn(count)end end
local function rank(v)return not H.stone(v) and H.rank(v)end
local function queen(v)return rank(v)==12 end
local function king(v)return rank(v)==13 end
local function queens()return #H.cards(G.hand,function(v)return queen(v)and not v.debuff end)end
local function spectral(c)local v=H.center(c.consumeable);return clean(c) and c.using_consumeable and v and v.set=='Spectral'end
local function rep(c)return c.repetition and c.cardarea==G.play and not c.retrigger_joker and c.other_card and not c.other_card.debuff end
local function vouchers()local n=0;for _,v in pairs(G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
local function occupied()return #(G.jokers and G.jokers.cards or {})end
local function plain()return #H.cards(G.jokers,function(v)return not v.edition end)end
local function empty()return H.empty_slots()end
local function right(card)local n=0;local found=false;for _,v in ipairs(H.cards(G.jokers))do if v==card then found=true end;if found then n=n+1 end end;return math.max(1,n)end
local function p(k,l,n)return {field=k,label=l,step=n}end
local function v(l,f,c,pre,suf)return {label=l,fn=f,colour=c,prefix=pre,suffix=suf}end
local function a(l,f)return v(l,f,'attention')end
local function x(l,f)return v(l,f,'mult','X')end
local function ch(l,f)return v(l,f,'chips','+')end
local function mu(l,f)return v(l,f,'mult','+')end
local function cash(l,f)return v(l,f,'money','$')end
local function ex(f)return v('Exponente',f,'mult','^')end
local function field(k)return function(s)return s[k]end end
local function prog(step,label)return p('n',label,step)end
local function sx(f)return x('XMulti',f or field('x'))end
local function add(key,name,desc,state,fn,passive,live)
 local lines={};for line in desc:gmatch('[^|]+')do lines[#lines+1]=line:gsub('~(%d+)@','|%1@')end
 R[#R+1]={id='killigrew_'..key,a='j_aij_killigrew',b='j_aij_'..key,name=name,desc=lines,state=state,calculate=fn,passive=passive,live=live}
end
local function baseother(c)local n=0;for _,v in ipairs(c.full_hand or (G.play and G.play.cards)or {})do if v~=c.other_card then n=n+(v.base and v.base.nominal or 0)end end;return n end
local suits={Hearts='Corazones',Diamonds='Diamantes',Clubs='Tréboles',Spades='Picas'}
local suitkeys={'Hearts','Diamonds','Clubs','Spades'}
local function suitcount(c)local t={};local n=0;for _,v in ipairs(c.scoring_hand or {})do local k=v.base and v.base.suit;if suits[k]and not H.stone(v)and not v.debuff and not t[k]then t[k]=true;n=n+1 end end;return n end
local function stone(v)local def=G.P_CENTERS.m_stone;if not(def and v.set_ability)then return end;local keep={};for k,val in pairs(v.ability or {})do if type(k)=='string' and (k:match('^perma_')or k=='jfus_perma_reps')then keep[k]=val end end;v:set_ability(def);for k,val in pairs(keep)do v.ability[k]=val end end
local function uid(s)if not s.uid then G.GAME.jfus_bian_serial=(G.GAME.jfus_bian_serial or 0)+1;s.uid='killigrew_'..G.GAME.jfus_bian_serial end;return s.uid end
local function wish(s)if H.queue_choice('Joker',1,true,'Martelligrew')then local q=G.GAME.jfus_choices;local e=q[#q];e.claim_owner=uid(s);e.non_divine=true;return true end;return false end
local function spec(n)local keys=H.pool('Spectral',function(v)return v.key~='c_soul' and v.key~='c_black_hole' and not v.soul_set and not v.hidden end);if #keys==0 then return end;for i=1,n do if H.queue_choice('Spectral',1,true,'Killihak')then local q=G.GAME.jfus_choices;local copy={};for j,k in ipairs(keys)do copy[j]=k end;q[#q].keys=copy end end end
local function external(c)local t=c.tag_added;local def=type(t)=='table'and G.P_TAGS and G.P_TAGS[t.key];if not clean(c)or not def or def.mod or t.key=='tag_double'then return false end;for k,v in pairs(t)do if v and type(k)=='string'and(k:match('^jfus_.*tag')or k=='jfus_victoria_copy' or k=='jfus_generated_reward' or k=='jfus_decreto')then return false end end;return true end
-- Thresholds are high-water marks, never re-awarded after losing vouchers.
local function milestones(s,step,fn)
 local target=math.floor(vouchers()/step)
 while s.high<target do if fn(s)==false then return end;s.high=s.high+1 end
end
local function watch(step,fn)
 local function update(s)milestones(s,step,fn)end
 local d=R[#R];local old=d.calculate;d.update=update
 d.calculate=function(s,c,card)if clean(c) and not(c.individual or c.repetition) then update(s)end;return old(s,c,card)end
end
local function vc()return a('Vales',vouchers)end
local function per(f)return x('Por vale',f or field('f'))end
local function total(f)return sx(function(s)return pow((f or field('f'))(s),vouchers())end)end
local function pct(l,f)return v(l,f,'chips','','%')end
local function inc(l,f)return v(l,f,'mult')end
local function each_scored(c,fn)
 local seen={};for _,v in ipairs(c.scoring_hand or {})do if not seen[v] and not v.debuff then seen[v]=true;fn(v)end end
end
local function allfive(c)
 local played=c.full_hand or (G.play and G.play.cards) or {};if #played~=5 then return false end
 local seen={};each_scored(c,function(v)seen[v]=true end);for _,v in ipairs(played)do if not seen[v]then return false end end;return true
end
add('killigrew','Killigrew²','Cada {C:attention}vale{} que poseas otorga {X:mult,C:white}@Por vale@{} Multi|({X:mult,C:white}@XMulti@{} en total). Eleva el Multi final a {X:mult,C:white}@Exponente@{}.|Cada nuevo múltiplo de {C:attention}5 vales{} duplica el XMulti|por vale y suma {X:mult,C:white}0,05{} al exponente.|Cada meta recompensa una sola vez ({C:attention}@Vales@ vales{}).',{f=4,e=1,high=0},function(s,c)if c.joker_main then return {xmult=pow(s.f,vouchers())}end;if c.final_scoring_step then return H.exponent(s.e)end end,nil,{per(),total(),ex(field('e')),vc()})
watch(5,function(s)s.f=double(s.f);s.e=s.e+.05 end)
local function lavgain(s,k)return s.gains[k or s.suit]or 1 end
local function lavfactor(s,k)return 2+lavgain(s,k)*vouchers()end
add('lavatch','Killivatch','Las cartas de {C:attention}@Palo@{} al anotar otorgan|{X:mult,C:white}@Por carta@{} Multi (X2 más {X:mult,C:white}@Por vale@{} por cada vale).|El palo cambia cada ronda. Cada {C:attention}50 anotaciones{}|de ese palo suma {X:mult,C:white}0,25{} a su Multi por vale|{C:attention}(@Anotaciones@/50){}. Cada palo mejora por separado.|{C:attention}Corazones{} {X:mult,C:white}@Corazones@{}  {C:attention}Diamantes{} {X:mult,C:white}@Diamantes@{}|{C:attention}Tréboles{} {X:mult,C:white}@Tréboles@{}  {C:attention}Picas{} {X:mult,C:white}@Picas@{}',{suit='Hearts',counts={},gains={}},function(s,c)if start(c)then s.suit=suitkeys[math.min(4,1+math.floor(H.random('killivatch')*4))]end;if score(c)and not H.stone(c.other_card)and c.other_card.base and c.other_card.base.suit==s.suit then local k=s.suit;local out=lavfactor(s);tick(s.counts,k,1,50,function(n)s.gains[k]=lavgain(s,k)+.25*n end);return {xmult=out}end end,nil,{a('Palo',function(s)return suits[s.suit]end),x('Por carta',function(s)return lavfactor(s)end),inc('Por vale',function(s)return lavgain(s)end),a('Anotaciones',function(s)return (s.counts[s.suit]or 0)%50 end),x('Corazones',function(s)return lavfactor(s,'Hearts')end),x('Diamantes',function(s)return lavfactor(s,'Diamonds')end),x('Tréboles',function(s)return lavfactor(s,'Clubs')end),x('Picas',function(s)return lavfactor(s,'Spades')end)})
add('martellino','Martelligrew','Cada {C:attention}vale{} que poseas otorga {X:mult,C:white}@Por vale@{} Multi|({X:mult,C:white}@XMulti@{} en total).|Cada nuevo múltiplo de {C:attention}3 vales{} permite elegir|cualquier comodín no Divino desbloqueado|de tu colección con edición {C:dark_edition}Negativa{}.|Cada deseo reclamado suma {X:mult,C:white}0,5{} al XMulti por vale.|Cada meta recompensa una vez ({C:attention}@Vales@ vales{}).',{f=2,high=0},function(s,c)if c.joker_main then return {xmult=pow(s.f,vouchers())}end end,nil,{per(),total(),vc()})
watch(3,wish);R[#R].on_claim=function(s)s.f=s.f+.5 end
local function naigain()return math.min(20,math.floor(vouchers()/2))end
add('nai_teh','Nai-Grew','Cada {C:attention}vale{} que poseas otorga {X:mult,C:white}@Por vale@{} Multi|({X:mult,C:white}@XMulti@{} en total).|Al derrotar un jefe, añade 1 al tamaño de mano|por cada 2 vales (máx. 20, {C:attention}+@Expansión@{}).|Cada unidad obtenida suma {X:mult,C:white}0,1{} al XMulti por vale.|{C:attention}+@Tamaño@ al tamaño de mano{} acumulado.',{h=0,f=2},function(s,c)if win(c)then local n=naigain();s.h=s.h+n;s.f=s.f+.1*n end;if c.joker_main then return {xmult=pow(s.f,vouchers())}end end,function(s)return {hand_size=s.h}end,{per(),total(),a('Expansión',naigain),a('Tamaño',field('h'))})
add('pace','Killipace','Los comodines no Legendarios cuestan {C:money}$4{}.|Cada nuevo múltiplo de {C:attention}2 vales{} permite elegir|gratis un {C:common}Común{}, {C:uncommon}Poco común{} o {C:rare}Raro{} aleatorio|con edición {C:dark_edition}Negativa{} ({C:attention}@Vales@ vales{}).|Cada vale que poseas otorga {X:mult,C:white}X3{} Multi|({X:mult,C:white}@XMulti@{} en total).',{high=0},function(s,c)if c.joker_main then return {xmult=pow(3,vouchers())}end end,function()return {shop_all_nonlegend_price=4}end,{vc(),sx(function()return pow(3,vouchers())end)})
watch(2,function()return H.offer('Joker',{1,2,3},1,true,'Killipace')end)
add('thomazina','Thomagrew','Las cartas numeradas al anotar otorgan|{C:chips}@Fichas@ fichas{} y suman al contador su valor|numérico por cada vale que poseas (mín. 1, {C:attention}@Ganancia@ veces{}).|Cada nuevo múltiplo de {C:attention}3 vales{} duplica las|fichas acumuladas ({C:attention}@Vales@ vales{}).',{ch=100,high=0},function(s,c)if score(c)then local r=rank(c.other_card);if r and r>=2 and r<=10 then local out=s.ch;s.ch=s.ch+r*math.max(1,vouchers());return {chips=out}end end end,nil,{ch('Fichas',field('ch')),a('Ganancia',function()return math.max(1,vouchers())end),vc()})
watch(3,function(s)s.ch=double(s.ch)end)
local function handbonus()return 4+math.floor(vouchers()/2)end
add('touchstone','Grewstone','{C:attention}+@Tamaño@ al tamaño de mano{} (4 más 1 por cada 2 vales).|Cada carta que tengas en la mano otorga|{C:chips}@Fichas@ fichas{} y {C:mult}@Multi@ Multi{} por cada vale que poseas|({C:chips}@Fichas carta@{} y {C:mult}@Multi carta@{} por carta).|Cada jefe derrotado aumenta ambas aportaciones|por vale en {C:chips}+25 fichas{} y {C:mult}+5 Multi{}.',{ch=100,m=25},function(s,c)if win(c)then s.ch=s.ch+25;s.m=s.m+5 end;if H.held(c)then return {chips=s.ch*vouchers(),mult=s.m*vouchers()}end end,function()return {hand_size=handbonus()}end,{a('Tamaño',handbonus),ch('Fichas',field('ch')),mu('Multi',field('m')),ch('Fichas carta',function(s)return s.ch*vouchers()end),mu('Multi carta',function(s)return s.m*vouchers()end)})
local function zerreps()return cap(math.floor(vouchers()/2))end
add('zerco','Zerew','La primera carta que anote cada ronda gana|permanentemente {C:chips}@Fichas@ fichas{} y {C:mult}@Multi@ Multi{} por vale|({C:chips}@Fichas carta@{} y {C:mult}@Multi carta@{}), y una reactivación por|cada 2 vales ({C:attention}@Reactivaciones@{}, máx. 20).|Cada {C:attention}10 activaciones{} duplica las fichas y el Multi|que otorga {C:attention}(@Activaciones~10@){}.',{ch=50,m=10,n=0,done=false},function(s,c)if start(c)then s.done=false end;if score(c)and not s.done then s.done=true;H.buff_card(c.other_card,s.ch*vouchers(),s.m*vouchers(),zerreps());tick(s,'n',1,10,function(n)s.ch=double(s.ch,n);s.m=double(s.m,n)end)end end,nil,{ch('Fichas',field('ch')),mu('Multi',field('m')),ch('Fichas carta',function(s)return s.ch*vouchers()end),mu('Multi carta',function(s)return s.m*vouchers()end),a('Reactivaciones',zerreps),prog(10,'Activaciones')})
local function angour()return cap(2+vouchers())end
local function angoux()return pow(5,math.max(0,vouchers()-18))end
add('angoulevent','Angougrew','Las cartas anotan {C:attention}@Reactivaciones@ veces adicionales{}| (2 más 1 por cada vale que poseas, máx. 20).|Cada vale que exceda ese límite otorga|{X:mult,C:white}X5{} Multi ({X:mult,C:white}@XMulti@{} en total).',{},function(s,c)if rep(c)then return {repetitions=angour()}end;if c.joker_main then return {xmult=angoux()}end end,nil,{a('Reactivaciones',angour),sx(angoux)})
add('archy','Archigrew','Al salir de la tienda, obtienes {C:money}@Por vale@{} por cada|vale que poseas ({C:money}@Dinero@{} en total).|Cada jefe derrotado añade {C:money}$25{} al pago por vale.|Cada nuevo múltiplo de {C:attention}5 vales{} duplica ese pago|({C:attention}@Vales@ vales{}).',{pay=50,high=0},function(s,c)if clean(c)and c.ending_shop then H.money(s.pay*vouchers())end;if win(c)then s.pay=s.pay+25 end end,nil,{cash('Por vale',field('pay')),cash('Dinero',function(s)return s.pay*vouchers()end),vc()})
watch(5,function(s)s.pay=double(s.pay)end)
local function bluetn()return math.max(1,math.min(10,math.floor(vouchers()/3)))end
add('bluet','Bluegrew','Al seleccionar una ciega, crea una Espectral|{C:dark_edition}Negativa{} aleatoria por cada 3 vales que poseas|({C:attention}@Espectrales@{}, mín. 1, máx. 10).|Cada vale otorga {X:mult,C:white}@Por vale@{} Multi ({X:mult,C:white}@XMulti@{} en total).|Cada Espectral usada suma {X:mult,C:white}0,1{} al XMulti por vale.',{f=2},function(s,c)if start(c)then H.random_spawn('Spectral',bluetn(),true,'bluegrew')end;if spectral(c)then s.f=s.f+.1 end;if c.joker_main then return {xmult=pow(s.f,vouchers())}end end,nil,{a('Espectrales',bluetn),per(),total()})
R[#R].copy_reward=function(s,c,card) if start(c)then H.random_spawn('Spectral',bluetn(),true,'bluegrew') end end
add('dor',"Grew d'Or",'Cada vale que poseas otorga {X:mult,C:white}X2{} Multi|({X:mult,C:white}@XMulti@{} en total).|En la última mano eleva el Multi final a|{X:mult,C:white}@Exponente@{} (^1,3 más {X:mult,C:white}@Por vale@{} por cada vale).|Cada {C:attention}5 ciegas{} ganadas con la última mano|suma {X:mult,C:white}0,05{} al exponente por vale {C:attention}(@Ciegas~5@){}.',{e=.1,n=0},function(s,c)if won(c)and last()then tick(s,'n',1,5,function(n)s.e=s.e+.05*n end)end;if c.joker_main then return {xmult=pow(2,vouchers())}end;if c.final_scoring_step and last()then return H.exponent(1.3+s.e*vouchers())end end,nil,{sx(function()return pow(2,vouchers())end),ex(function(s)return 1.3+s.e*vouchers()end),inc('Por vale',field('e')),prog(5,'Ciegas')})
local function newvouchers(s)local n=vouchers();if s.seen==nil then s.seen=n end;if n>s.seen then s.f=s.f+2*(n-s.seen);s.seen=n end end
add('eulenspiegel','Killispiegel','Cada vale que poseas otorga {X:mult,C:white}@Por vale@{} Multi|({X:mult,C:white}@XMulti@{} en total). Cada nuevo vale suma {X:mult,C:white}2{} al|XMulti por vale.|Cada jefe derrotado reduce los puntos de futuros|jefes un {C:attention}3%{} por vale (se acumula multiplicando)|y reduce el XMulti por vale un {C:attention}20%{} (mín. X1).|Los jefes requieren el {C:attention}@Requisito@{} de los puntos normales.',{f=5,scale=1},function(s,c)if clean(c)and not(c.individual or c.repetition)then newvouchers(s)end;if start(c)then H.scale_boss(s.scale)end;if win(c)then s.scale=s.scale*.97^vouchers();s.f=math.max(1,s.f*.8)end;if c.joker_main then return {xmult=pow(s.f,vouchers())}end end,nil,{per(),total(),v('Requisito',function(s)return 100*s.scale end,'attention','','%')})
R[#R].acquire=function(s)if s.seen==nil then s.seen=vouchers()end end;R[#R].update=newvouchers
local function fantasio()return 2+.25*vouchers()end
add('fantasio','Killitasio','Cada palo original distinto que anote otorga|{X:mult,C:white}@Por palo@{} Multi (X2 más {X:mult,C:white}0,25{} por cada vale).|Si anotan los cuatro palos, cada carta que anote|gana permanentemente {C:chips}+5 fichas{} y {C:mult}+1 Multi{}|por vale ({C:chips}@Fichas@{} y {C:mult}@Multi@{} por carta).',{ },function(s,c)if hand(c)and suitcount(c)==4 then each_scored(c,function(v)H.buff_card(v,5*vouchers(),vouchers(),0)end)end;if c.joker_main then return {xmult=pow(fantasio(),suitcount(c))}end end,nil,{x('Por palo',fantasio),ch('Fichas',function()return 5*vouchers()end),mu('Multi',vouchers)})
add('fortunato','Fortugrew','Las cartas jugadas que no anoten se convierten|en {C:attention}cartas de Piedra{} después de la mano.|Cada Piedra que anote gana permanentemente|{C:chips}+25 fichas{} y {C:mult}+5 Multi{} por vale que poseas|({C:chips}@Fichas@{} y {C:mult}@Multi@{}).|Cada nuevo múltiplo de {C:attention}5 vales{} añade una reactivación|permanente a todas las Piedras de tu baraja ({C:attention}@Vales@ vales{}).',{high=0},function(s,c)if hand(c)then local seen={};for _,v in ipairs(c.scoring_hand or {})do seen[v]=true end;for _,v in ipairs(c.full_hand or (G.play and G.play.cards)or {})do if not seen[v]then stone(v)end end end;if score(c)and H.stone(c.other_card)then H.buff_card(c.other_card,25*vouchers(),5*vouchers(),0)end end,nil,{ch('Fichas',function()return 25*vouchers()end),mu('Multi',function()return 5*vouchers()end),vc()})
watch(5,function()H.buff_deck(H.stone,0,0,1)end)
local function guillf()return 2+.5*vouchers()end
local function guilln()return 2+math.floor(vouchers()/5)end
add('guillaume','Guilligrew','Cada espacio de comodín vacío otorga|{X:mult,C:white}@Por espacio@{} Multi (X2 más {X:mult,C:white}0,5{} por vale).|En total otorga {X:mult,C:white}@XMulti@{} Multi.|Al derrotar un jefe con menos de 5 comodines,|añade 2 espacios y otro por cada 5 vales ({C:attention}+@Premio@{}).|{C:attention}+@Espacios@ espacios de comodín{} acumulados.',{slots=0},function(s,c)if win(c)and occupied()<5 then s.slots=s.slots+guilln()end;if c.joker_main then return {xmult=pow(guillf(),empty())}end end,function(s)return {joker_slots=s.slots}end,{x('Por espacio',guillf),sx(function()return pow(guillf(),empty())end),a('Premio',guilln),a('Espacios',field('slots'))})
local function komarf()return 1+vouchers()end
add('komar','Komagrew','Cada carta que anote otorga el {C:chips}@Porcentaje@{} de las|fichas base de las demás cartas jugadas| (100% más 100% por cada vale que poseas).|Si juegas 5 cartas y todas anotan, cada una gana|permanentemente el {C:chips}10%{} de las fichas adicionales|que recibió por esta habilidad.',{earned={}},function(s,c)if clean(c)and c.before then s.earned={}end;if score(c)then local out=baseother(c)*komarf();local played=c.full_hand or (G.play and G.play.cards)or {};for i,v in ipairs(played)do if v==c.other_card then s.earned[i]=(s.earned[i]or 0)+out;break end end;return {chips=out}end;if hand(c)then if allfive(c)then for i,v in ipairs(c.full_hand or G.play.cards)do H.buff_card(v,(s.earned[i]or 0)*.1,0,0)end end;s.earned={}end end,nil,{pct('Porcentaje',function()return 100*komarf()end)})
local function nedf(s)return 3+s.g*vouchers()end
add('nedda','Nedagrew','Cada {C:attention}Reina{} que tengas en la mano otorga|{X:mult,C:white}@Por reina@{} Multi (X3 más {X:mult,C:white}@Por vale@{} por vale).|Cada {C:attention}50 Reinas{} que queden en la mano al jugar|suma {X:mult,C:white}0,25{} al XMulti por vale {C:attention}(@Reinas~50@){}.|Las reactivaciones no cuentan.',{g=1,n=0},function(s,c)if hand(c)then tick(s,'n',queens(),50,function(n)s.g=s.g+.25*n end)end;if H.held(c)and queen(c.other_card)then return {xmult=nedf(s)}end end,nil,{x('Por reina',nedf),inc('Por vale',field('g')),prog(50,'Reinas')})
add('nichola','Nichogrew','Al comenzar la ronda, todas las {C:attention}Reinas{} de tu|baraja ganan permanentemente {C:chips}+25 fichas{} y|{C:mult}+5 Multi{} por vale ({C:chips}@Fichas@{} y {C:mult}@Multi@{}).|Cada nuevo múltiplo de {C:attention}5 vales{} añade 2 reactivaciones|permanentes a todas las Reinas.|Cada meta recompensa una sola vez ({C:attention}@Vales@ vales{}).',{high=0},function(s,c)if start(c)then H.buff_deck(queen,25*vouchers(),5*vouchers(),0)end end,nil,{ch('Fichas',function()return 25*vouchers()end),mu('Multi',function()return 5*vouchers()end),vc()})
watch(5,function()H.buff_deck(queen,0,0,2)end)
local function pelln(s)return math.min(10,#s.credits,math.floor(vouchers()/2))end
local function rarityval(r)return ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r]or tonumber(r)or 0 end
add('pellesini','Pelligrew','Cada comodín no Divino {V:1}destruido{} guarda una|carga de su rareza ({C:attention}@Cargas@{}).|Al derrotar un jefe, consume una carga por cada|2 vales para crear comodines {C:dark_edition}Negativos{} de esas|rarezas, las más altas primero ({C:attention}@Premios@{}, máx. 10).|Cada vale otorga {X:mult,C:white}@Por vale@{} Multi ({X:mult,C:white}@XMulti@{} total).|Cada carga consumida suma {X:mult,C:white}0,25{} al XMulti por vale.|Los comodines que crea no cuentan al destruirse.',{f=2,credits={}},function(s,c)if clean(c)and c.joker_type_destroyed and not c.selling_card then H.store_rarity(s,c)end;if win(c)then table.sort(s.credits,function(a,b)return rarityval(a)>rarityval(b)end);local n=H.consume_rarity(s,pelln(s),'pelligrew');s.f=s.f+.25*n end;if c.joker_main then return {xmult=pow(s.f,vouchers())}end end,nil,{a('Cargas',function(s)return #s.credits end),a('Premios',pelln),per(),total()})
local function pipined(s)return s.d+math.floor(vouchers()/2)end
add('pipine','Killipine','{C:attention}+@Descartes@ descartes{} por ronda (5 más 1 por cada|2 vales y los obtenidos al descartar).|Cada vale que poseas otorga {X:mult,C:white}@Por vale@{} Multi|({X:mult,C:white}@XMulti@{} en total). Cada carta descartada|suma {X:mult,C:white}0,01{} al XMulti por vale.|Cada {C:attention}100 cartas descartadas{} añade un descarte|inicial {C:attention}(@Cartas~100@){}.',{d=5,f=2,n=0},function(s,c)if clean(c)and H.discard(c)then s.f=s.f+.01;tick(s,'n',1,100,function(n)s.d=s.d+n end)end;if c.joker_main then return {xmult=pow(s.f,vouchers())}end end,function(s)return {discards=pipined(s)}end,{a('Descartes',pipined),per(),total(),prog(100,'Cartas')})
local function pompf(s)return s.f+.5*vouchers()end
add('pompey','Pompegrew','Este Divino y cada comodín a su derecha|otorgan {X:mult,C:white}@Por comodín@{} Multi ({X:mult,C:white}@XMulti@{} en total).|Cada vale que poseas añade {X:mult,C:white}0,5{} al XMulti|por comodín. Cada nuevo múltiplo de {C:attention}5 vales{}|duplica su XMulti base ({X:mult,C:white}@Base@{}).|{C:attention}(@Vales@ vales){}',{f=2,high=0},function(s,c,card)if c.joker_main then return {xmult=pow(pompf(s),right(card))}end end,nil,{x('Por comodín',pompf),sx(function(s,card)return pow(pompf(s),right(card))end),x('Base',field('f')),vc()})
watch(5,function(s)s.f=double(s.f)end)
local function silvf()return 1+math.floor(vouchers()/3)end
add('silvio','Silvigrew','Cada {C:attention}Reina{} que tengas en la mano añade|{C:attention}@Por reina@ reactivaciones{} a los Reyes (1 más 1|por cada 3 vales, máx. 20 por Rey, {C:attention}@Reactivaciones@{} actuales).|Cada Rey que anote añade permanentemente|{C:chips}+5 fichas{} y {C:mult}+1 Multi{} por vale a todas las Reinas|de tu baraja ({C:chips}@Fichas@{} y {C:mult}@Multi@{}).',{},function(s,c)if score(c)and king(c.other_card)then H.buff_deck(queen,5*vouchers(),vouchers(),0)end;if rep(c)and king(c.other_card)then return {repetitions=cap(silvf()*queens())}end end,nil,{a('Por reina',silvf),a('Reactivaciones',function()return cap(silvf()*queens())end),ch('Fichas',function()return 5*vouchers()end),mu('Multi',vouchers)})
local function tailgain()return .5*math.max(1,vouchers())end
add('taillefer','Taillegrew','{X:mult,C:white}@XMulti@{} Multi. Cada mano jugada suma {X:mult,C:white}0,5{}|al XMulti por vale (mín. 0,5, {X:mult,C:white}@Ganancia@{} en total).|Se {V:1}destruye{} tras derrotar los {C:attention}@Restantes@ jefes{} restantes.|Cada nuevo múltiplo de {C:attention}3 vales{} prolonga su|duración un jefe y duplica su XMulti.|{C:attention}(@Vales@ vales){}',{x=5,left=4,high=0},function(s,c,card)if hand(c)then s.x=s.x+tailgain()end;if win(c)then s.left=math.max(0,s.left-1);if s.left==0 then H.destroy({card})end end;if c.joker_main then return {xmult=s.x}end end,nil,{sx(),inc('Ganancia',tailgain),a('Restantes',field('left')),vc()})
watch(3,function(s)s.left=s.left+1;s.x=double(s.x)end)
local function taln()return math.min(10,math.max(1,math.floor(vouchers()/2)))end
add('talhak','Killihak','Al derrotar un jefe, elige una Espectral no secreta|con edición {C:dark_edition}Negativa{} por cada 2 vales que poseas|({C:attention}@Premios@ elecciones{}, mín. 1, máx. 10).|Cada vale otorga {X:mult,C:white}@Por vale@{} Multi ({X:mult,C:white}@XMulti@{} total).|Cada Espectral usada suma {X:mult,C:white}0,25{} al XMulti por vale.',{f=2},function(s,c)if win(c)then spec(taln())end;if spectral(c)then s.f=s.f+.25 end;if c.joker_main then return {xmult=pow(s.f,vouchers())}end end,nil,{a('Premios',taln),per(),total()})
R[#R].copy_reward=function(s,c,card) if win(c)then spec(taln()) end end
local function tarlf(s)return 1+s.f*vouchers()end
add('tarlton','Tarligrew','Otorga el {C:chips}@Porcentaje@{} de las fichas de la mano|anterior {C:chips}(@Fichas@){} (100% más {C:chips}@Por vale@{} por vale).|Cada nuevo múltiplo de {C:attention}5 vales{} duplica el|porcentaje por vale ({C:attention}@Vales@ vales{}).|La primera mano de cada ronda usa 1.000 fichas.',{f=1,previous=1000,high=0},function(s,c)if start(c)then s.previous=1000 end;if c.joker_main then return {chips=s.previous*tarlf(s)}end;if clean(c)and c.final_scoring_step and hand_chips then s.previous=hand_chips end end,nil,{pct('Porcentaje',function(s)return 100*tarlf(s)end),ch('Fichas',function(s)return s.previous*tarlf(s)end),pct('Por vale',function(s)return 100*s.f end),vc()})
watch(5,function(s)s.f=double(s.f)end)
local function toton()return cap(2+math.floor(vouchers()/2))end
add('toto','Killitoto','Cada etiqueta estándar externa genera|{C:attention}@Copias@ copias{} adicionales (2 más 1 por cada 2 vales,|máx. 20).|Cada vale otorga {X:mult,C:white}@Por vale@{} Multi ({X:mult,C:white}@XMulti@{} total).|Cada etiqueta externa suma {X:mult,C:white}0,1{} al XMulti por vale.|(Excepto Doble y etiquetas de Joker Fusion).',{f=2},function(s,c)if external(c)then H.duplicate_tag(c,toton());s.f=s.f+.1 end;if c.joker_main then return {xmult=pow(s.f,vouchers())}end end,nil,{a('Copias',toton),per(),total()})
local function zhanv()return 2+math.floor(plain()/5)end
local function zhanj()return 2+math.floor(vouchers()/5)end
local function zhanx()return H.times(pow(zhanv(),vouchers()),zhanj(),plain())end
add('you_zhan','Killizhan','Cada vale que poseas otorga {X:mult,C:white}@Por vale@{} Multi y|cada comodín sin edición otorga {X:mult,C:white}@Por comodín@{} Multi|({X:mult,C:white}@XMulti@{} en total).|Por cada {C:attention}5 vales{} suma {X:mult,C:white}1{} al XMulti por comodín|sin edición. Por cada {C:attention}5 comodines sin edición{}|suma {X:mult,C:white}1{} al XMulti por vale.',{},function(s,c)if c.joker_main then return {xmult=zhanx()}end end,nil,{x('Por vale',zhanv),x('Por comodín',zhanj),sx(zhanx)})
return R
end
