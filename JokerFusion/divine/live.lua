-- Live descriptions. Read-only: never invoke calculate or consume random numbers
-- while building a tooltip. Values come from the card's own saved extra state.
return function(load,H,clone)
 local M={}
 local Financial=load('divine/financial_tooltips.lua')()(H);M.financial=Financial
 local function units(n,d)return math.floor(n/d)end
 local function debt()return math.max(0,-(G and G.GAME and G.GAME.dollars or 0))end
 -- In a tooltip, preview the *next* hand, not a stale snapshot from the last hand.
 local function snap()return debt()end
 local function vouchers()local n=0;for _,v in pairs(G and G.GAME and G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
 local function salevalue()local n=0;for _,v in ipairs(H.cards(G and G.jokers))do n=n+(v.sell_cost or 0)end;return n end
 local function count(t)local n=0;for _ in pairs(t or {})do n=n+1 end;return n end
 local meta=load('divine/live_metadata.lua')()(H,units,debt,snap,vouchers,salevalue)
 local suit_names={Hearts='Corazones',Diamonds='Diamantes',Clubs='Tréboles',Spades='Picas'}
 local suit_order={'Hearts','Diamonds','Clubs','Spades'}
 local rank_names={[11]='J',[12]='Q',[13]='K',[14]='A'}
 local function fmt(v)
  if type(v)=='number' and v==v and math.abs(v)<1e9 then return (string.format('%.6f',v):gsub('0+$',''):gsub('%.$',''):gsub('%.',',')) end
  if type(number_format)=='function' and type(v)~='string' then
   local ok,r=pcall(number_format,v);if ok and (type(r)=='string' or type(r)=='number') and tostring(r):match('%S') then return tostring(r) end
  end
  local ok,r=pcall(tostring,v);if ok and r:match('%S') then return r end
  return '—'
 end
 -- Keep named progress counters distinct when a recipe has more than one goal.
 local progress_names={
  borra_coryat={h='Manos',u='Consumibles',b='Compras'},borra_melpomene={h='Manos',u='Consumibles'},
  borra_saluto={p='Puntuaciones',d='Descartadas',u='Consumibles'},borra_servilius={h='Manos',d='Descartadas',p='Puntuaciones',u='Consumibles',b='Compras',v='Ventas'},
  borra_xinmo={p='Puntuaciones',d='Descartadas',u='Consumibles'},borra_bebe={n='Cargas',recovered='Recuperaciones'},borra_pace={b='Compras',u='Consumibles'},
  borra_archy={paid='Dinero cobrado'},repeticion_final={y='Figuras destruidas'},ultimo_acto={n='Descartadas'},astronomia_infinita={y='Planetas'},expansion_cosmica={y='Planetas'},
  alquimista_almas={x='Figuras destruidas'},reciclador_eterno={x='Descartadas'},borra_angoulevent={n='Puntuaciones'},
  borra_borra={n='Acciones'},borra_pipine={n='Descartadas'},borra_gonella={n='Ventas'},borra_fortunato={n='Descartadas'},borra_martellino={n='Esfuerzo'},
  antonio_saluto={n='Premios'},borra_colquhoun={n='Dinero acumulado'},
 }
 local passive_names={joker_slots='Espacios de comodín',hand_size='Tamaño de mano',hands='Manos por ronda',discards='Descartes por ronda',shop_slots='Espacios de tienda',boosters='Espacios de paquetes',vouchers='Espacios de vales',debt='Límite de deuda aportado',legendary_bonus='Prob. legendaria extra',shop_price='Precio fijo',shop_nonlegend_price='Precio normal fijo'}
 local passive_order={'debt','joker_slots','hand_size','hands','discards','shop_slots','boosters','vouchers','legendary_bonus','shop_price','shop_nonlegend_price'}
 local special={}
 local function addvalue(rows,label,v,colour,prefix,suffix)
  local t=type(v)
  if t~='number' and t~='string' and t~='table' and t~='cdata' and t~='userdata' then return end
  rows[#rows+1]={label=label,value=(prefix or '')..fmt(v)..(suffix or ''),colour=colour or 'attention',raw=v,prefix=prefix,suffix=suffix}
 end
 local function progress(rows,label,n,step,mode)
  if type(n)~='number' or n<0 or n~=n then return end
  local current=mode=='once' and math.min(n,step) or mode=='stock' and n or n%step
  -- A saved stockpile that is not spent immediately can contain multiple complete groups.
  local txt=fmt(current)..'/'..fmt(step)
  if mode=='stock' and current>=step then txt=txt..' · '..fmt(units(n,step))..' listos'
  elseif mode=='once' and current>=step then txt=txt..' · listo'
  else txt=txt..' · faltan '..fmt(step-current) end
  if n>=step and mode~='once' and mode~='stock' then txt=txt..' (total '..fmt(n)..')' end
  rows[#rows+1]={label=label,value=txt,colour='attention'}
 end
 -- Explicit current-value formulas for compound, conditional, and indirect effects.
 local function put(id,f)special[id]=f end
 put('bizco_pompey',function(s,c,r)local i,n=1,0;for k,v in ipairs(H.cards(G and G.jokers))do n=k;if v==c then i=k end end;local held=#H.cards(G and G.hand,function(v)return not v.debuff end);local x=1.1+.01*units(s.n or 0,100);addvalue(r,'Factor por pareja',x,'mult','X');addvalue(r,'XMulti actual',H.times(1,x,math.max(1,n-i+1)*held),'mult','X')end)
 put('bizco_pipine',function(s,c,r)local b=1.15+.05*units(s.n or 0,100);addvalue(r,'Multiplicador por carta',b+(s.temp or 0),'mult','X');addvalue(r,'Desglose de XMulti','X'..fmt(b)..' habitual + '..fmt(s.temp or 0)..' de la ronda');r[#r].jfus_parts={base=b,extra=s.temp or 0,field='xmult',prefix='X',suffix=''} end)
 local function round_hands()return math.max(0,G and G.GAME and G.GAME.current_round and G.GAME.current_round.hands_played or 0)end
 local function breakdown(r,label,b,e,suffix,field) addvalue(r,label,fmt(b)..(suffix or '')..' habituales + '..fmt(e)..(suffix or '')..' de la ronda');r[#r].jfus_parts={base=b,extra=e,suffix=suffix or '',field=field or 'repetitions'} end
 put('pactos_sangre',function(s,c,r)addvalue(r,'XMulti de vales',1+s.x*vouchers(),'mult','X');addvalue(r,'Aporte por vale',s.x)end)
 put('dicky_angoulevent',function(s,c,r)breakdown(r,'Desglose de reactivaciones',2+units(s.n or 0,500),s.r or 0)end)
 put('bebe_angoulevent',function(s,c,r)local b=math.min(20,s.base or 2);breakdown(r,'Desglose de reactivaciones',b,math.min(20-b,round_hands()))end)
 put('bebe_tarlton',function(s,c,r)breakdown(r,'Desglose de porcentaje',100*(s.base or 1),100*round_hands(),'%','chips')end)
 local function enhanced_total() local n,g=0,{};for _,v in ipairs(H.cards(G.playing_cards,H.enhanced))do n=n+1;local k=H.center(v);if k and k.key then g[k.key]=true end end;return n,count(g)end
 put('jardin_muertos',function(s,c,r)local n=0;for _,v in ipairs(G.playing_cards or {})do if v and not v.removed and not v.getting_sliced and not(v.config and v.config.center and v.config.center.key=='c_base')then n=n+1 end end;addvalue(r,'XMulti de mejoras',1+.3*n,'mult','X')end)
 put('perkeo_laurel',function(s,c,r)local n,g=enhanced_total();addvalue(r,'XMulti de mejoras',1+.25*n+.5*g,'mult','X')end)
 put('antonio_laurel',function(s,c,r)local n=enhanced_total();addvalue(r,'XMulti de mejoras',1+.3*n,'mult','X')end)
 put('antonio_killigrew',function(s,c,r)local n=vouchers();addvalue(r,'Multi por rango',1+n,'attention','+');addvalue(r,'XMulti por rango',1+.5*n,'mult','X')end)
 put('antonio_bebe',function(s,c,r)addvalue(r,'Multi por anotación',1+(s.n or 0),'mult','+')end)
 put('perkeo_gonella',function(s,c,r)for _,v in ipairs({{'Tarot','x'},{'Planeta','y'},{'Espectral','z'}})do progress(r,v[1],s[v[2]],5);addvalue(r,'Copias de '..v[1],math.min(10,2+units(s[v[2]],25)))end end)
 put('dongfang_wamba',function(s,c,r)local n=count(s.seen);addvalue(r,'Opciones actuales',5+math.min(5,units(n,10)));progress(r,'Planetas distintos',n,10)end)
 put('dongfang_xinmo',function(s,c,r) for k,v in pairs(G and G.GAME and G.GAME.hands or {})do if v.visible~=false then local n=v.level or 1; if type(n)=='number' then addvalue(r,k,fmt(n)..' · '..(n<25 and 'faltan '..fmt(25-n)..' para mano' or n<100 and 'faltan '..fmt(100-n)..' para comodín' or 'completo'))end end end end)
 local function item_progress(s,r,step,negative)
  local keys={};for k in pairs(s.seen or {})do keys[#keys+1]=k end;table.sort(keys)
  if #keys==0 then progress(r,'Usos por consumible',0,step)end
  for _,k in ipairs(keys)do local v=s.seen[k];local name=G and G.P_CENTERS and G.P_CENTERS[k] and G.P_CENTERS[k].name or k:gsub('^c_',''):gsub('_',' ');if type(localize)=='function' then local ok,n=pcall(localize,{type='name_text',set=G.P_CENTERS[k] and G.P_CENTERS[k].set or 'Planet',key=k});if ok and type(n)=='string' and n~='ERROR' then name=n end end;progress(r,name,type(v)=='table' and v.n or v,step);if negative and type(v)=='table' then addvalue(r,'Usos negativos',v.negative or 0)end end
 end
 put('perkeo_pace',function(s,c,r)item_progress(s,r,4,true)end)
 put('dongfang_gonella',function(s,c,r)item_progress(s,r,3,false)end)
 put('borra_angoulevent',function(s,c,r) end) -- both factors are in metadata
 put('bogdonoff_bogdonoff',function(s,c,r)addvalue(r,'Factor por $50',s.x,'mult','X')end)
 put('biancolleli_bogdonoff',function(s,c,r)local n=units(debt(),50);addvalue(r,'Fichas actuales',s.x*n,'chips','+');addvalue(r,'Multi actual',s.x*n,'mult','+');addvalue(r,'XMulti actual',1+.25*n,'mult','X')end)
 put('deuda_sangre',function(s,c,r)addvalue(r,'XMulti actual',1+units(debt(),50),'mult','X')end)
 put('bogdonoff_dongtong',function(s,c,r)addvalue(r,'Exponente actual',1+.1*units(debt(),50),'mult','^')end)
 put('borra_coryat',function(s,c,r)local n=units(s.h,25)+units(s.u,20)+units(s.b,10);addvalue(r,'Fichas actuales',50*n,'chips','+');addvalue(r,'Multi actual',25*n,'mult','+')end)
 put('borra_xinmo',function(s,c,r)end)
 put('borra_dacosta',function(s,c,r)local i,n=1,1;for j,v in ipairs(G and G.jokers and G.jokers.cards or {})do if v==c then i=j;n=#G.jokers.cards;break end end;addvalue(r,'Fichas actuales',s.x*(i>1 and 2 or 1),'chips','+');addvalue(r,'Multi actual',s.y*(i<n and 2 or 1),'mult','+')end)
 put('borra_pompey',function(s,c,r)addvalue(r,'Factor por comodín',1.5+.1*units(s.n,100),'mult','X')end)
 put('borra_silvio',function(s,c,r)addvalue(r,'Reactivaciones por Reina',1+units(s.n,100),'attention')end)
 put('borra_you_zhan',function(s,c,r)addvalue(r,'Factor por comodín',2+.25*units(s.n,100),'mult','X')end)
 put('borra_melpomene',function(s,c,r)addvalue(r,'Proporción de fichas',100+25*units(s.h,10),'chips','','%');addvalue(r,'Proporción de Multi',100+25*units(s.u,10),'mult','','%')end)
 put('borra_nedda',function(s,c,r)addvalue(r,'Factor por Reina',s.x,'mult','X')end)
 put('borra_komar',function(s,c,r)addvalue(r,'Proporción de fichas',100*s.x,'chips','','%')end)
 put('borra_thomazina',function(s,c,r)addvalue(r,'Fichas por carta numerada',s.x,'chips','+')end)
 put('borra_nichola',function(s,c,r)addvalue(r,'Fichas almacenadas',s.x,'chips','+');addvalue(r,'Multi almacenado',s.y,'mult','+')end)
 put('borra_archy',function(s,c,r)addvalue(r,'Dinero pendiente',s.n,'money','$');addvalue(r,'Extra por acción',units(s.paid,250),'money','+$')end)
 put('bizco_bizco',function(s,c,r)addvalue(r,'Cartas beneficiadas',5+units(s.n,25));addvalue(r,'Factor individual',2+.25*units(s.n,25),'mult','X')end)
 put('bizco_angoulevent',function(s,c,r)addvalue(r,'Reactivaciones base',math.min(20,2+units(s.n,50)));addvalue(r,'Con cartas retenidas',math.min(20,2+units(s.n,50)+units(#H.cards(G and G.hand),2)))end)
 put('dongfang_angoulevent',function(s,c,r) local h=G and G.GAME and G.GAME.hands and G.GAME.hands[s.hand];if h then addvalue(r,'Reactivaciones (última mano)',math.min(20,2+units(h.level or 1,25)))end end)
 put('repeticion_final',function(s,c,r)end) -- existing dynamic X/Y text remains unchanged
 put('vacio_absoluto',function(s,c,r)addvalue(r,'Cargas disponibles',s.x)end)
 put('pacto_espectral',function(s,c,r)addvalue(r,'Cargas disponibles',s.x)end)
 put('antonio_lavatch',function(s,c,r)local v=s.suits and s.suits[s.suit] or 0;addvalue(r,'Multi por puntuación',3+units(v,25),'mult','+');progress(r,'Puntuaciones del palo',v,25)end)
 -- Triboulet: progress and per-card factors, never evaluate gameplay callbacks.
 local function tri(k,fn)put('triboulet_'..k,fn)end
 local function trank(v)return v and not H.stone(v) and H.rank(v)end
 local function thold(r)return #H.cards(G and G.hand,function(v)return not v.debuff and trank(v)==r end)end
 local function tcount(a,f)return #H.cards(a,f)end
 local function tpos(c)local a=G and G.jokers and G.jokers.cards or {};for i,v in ipairs(a)do if v==c then return i,#a end end;return 1,1 end
 local function tf(r,l,v)addvalue(r,l,v,'mult','X')end
 local function tp(r,l,n,step,mode)progress(r,l,n or 0,step,mode)end
 local function tc(r,l,v)addvalue(r,l,v,'attention')end
 local function tm(r,l,v)addvalue(r,l,v,'mult','+')end
 local function tch(r,l,v)addvalue(r,l,v,'chips','+')end
 local function td(r,l,v)addvalue(r,l,v,'money','$')end
 local function royal_factor(r,x)tf(r,'Factor por Rey/Reina',x)end
 local function both(r,s,k,mode)tp(r,'Reyes puntuados',s.k,k,mode);tp(r,'Reinas puntuadas',s.q,k,mode)end
 local function tn(r,s,k,mode)tp(r,'Puntuaciones reales',s.n,k,mode)end
 tri('chicot',function(s,c,r)royal_factor(r,s.x)end)
 tri('perkeo',function(s,c,r)both(r,s,5,'stock');royal_factor(r,s.x);tc(r,'Creados esta mano',s.made..'/10')end)
 tri('dongfang',function(s,c,r)tp(r,'Cargas astrales',s.n,5,'stock');tc(r,'Niveles almacenados',2*units(s.n,5));tc(r,'Factor por Rey','X2 + 0,1 por nivel')end)
 tri('biancolleli',function(s,c,r)both(r,s,25);tch(r,'Fichas por Rey',250+50*units(s.k,25));tm(r,'Multi por Reina',50+10*units(s.q,25))end)
 tri('bizco',function(s,c,r)tf(r,'Factor por Rey',3+.5*thold(12));tf(r,'Factor por Reina',3+.5*thold(13))end)
 tri('bogdonoff',function(s,c,r)royal_factor(r,2+.5*units(debt(),50));tc(r,'Deuda para mejora','$50')end)
 tri('borra',function(s,c,r)royal_factor(r,s.x)end)
 tri('bozo',function(s,c,r)both(r,s,25);royal_factor(r,2+.25*tcount(G and G.jokers,H.is_negative))end)
 tri('cairoli',function(s,c,r)tp(r,'Ciegas omitidas',s.n,3);royal_factor(r,2+s.n);tc(r,'Reactivaciones por carta',math.min(20,units(s.n,3)))end)
 tri('colquhoun',function(s,c,r)tp(r,'Dinero generado',s.paid,100);td(r,'Dinero por Rey',s.x);tf(r,'Factor por Reina',s.y)end)
 tri('coryat',function(s,c,r)both(r,s,25);tp(r,'Parejas de puntuaciones',math.min(s.k,s.q),50)end)
 tri('dacosta',function(s,c,r)local i,n=tpos(c);tf(r,'Factor por Rey',i>1 and 4 or 1);tf(r,'Factor por Reina',i<n and 4 or 1);tc(r,'Reactivaciones por carta',i>1 and i<n and 2 or 0)end)
 tri('dicky',function(s,c,r)royal_factor(r,2);tc(r,'Reyes/Reinas no robados',tcount(G and G.playing_cards,function(v)local a=trank(v);return (a==12 or a==13)and G.GAME and not H.was_drawn(v)end))end)
 tri('gonella',function(s,c,r)tp(r,'Ventas válidas',s.n,5)end)
 tri('hardy',function(s,c,r)tp(r,'Puntuaciones mejoradas',s.n,50);royal_factor(r,s.x)end)
 tri('laurel',function(s,c,r)royal_factor(r,2+.1*tcount(G and G.playing_cards,H.enhanced))end)
 tri('marceau',function(s,c,r)tc(r,'Reactivaciones por Rey',math.min(20,s.k));tc(r,'Reactivaciones por Reina',math.min(20,s.q))end)
 tri('melpomene',function(s,c,r)tn(r,s,25);addvalue(r,'Aporte de fichas y Multi',100*s.x,'attention','','%')end)
 tri('pablillos',function(s,c,r)tc(r,'Etiquetas por salto',3)end)
 tri('pengelding',function(s,c,r)tf(r,'Factor por Reina retenida',2+.5*units(salevalue(),10));td(r,'Venta acumulada extra',s.n)end)
 tri('saluto',function(s,c,r)both(r,s,50,'stock');tp(r,'Premios hasta legendario',s.n,5);tc(r,'Premios generados',s.n)end)
 tri('servilius',function(s,c,r)tn(r,s,10,'stock');tc(r,'Etiquetas próximo jefe',math.min(20,units(s.n,10)));royal_factor(r,s.x)end)
 tri('sommers',function(s,c,r)tc(r,'Niveles por Rey distinto',2);tc(r,'Reyes distintos puntuados',count(s.seen))end)
 tri('thalia',function(s,c,r)tp(r,'Coronaciones',s.n,5);tc(r,'Reactivaciones otorgadas',s.x);tm(r,'Multi permanente',s.y);tc(r,'Primer descarte',s.first and 'Disponible' or 'Usado')end)
 tri('wamba',function(s,c,r)tn(r,s,100);local seen={};for _,v in ipairs(H.cards(G and G.jokers))do local a=H.center(v);if a and a.rarity then seen[a.rarity]=true end end;royal_factor(r,2+.5*count(seen))end)
 tri('xinmo',function(s,c,r)both(r,s,100)end)
 tri('bebe',function(s,c,r)tp(r,'Recuperaciones',s.n,25);tc(r,'Recuperaciones de ronda',s.used..'/3')end)
 tri('dongtong',function(s,c,r)tn(r,s,50);royal_factor(r,s.x);addvalue(r,'Exponente actual',s.e,'mult','^')end)
 tri('killigrew',function(s,c,r)royal_factor(r,2+.5*vouchers());tc(r,'Reactivaciones por carta',math.min(20,units(vouchers(),5)))end)
 tri('lavatch',function(s,c,r)tc(r,'Palo actual',suit_names[s.suit] or 'Se elige al iniciar ronda');tf(r,'Factor del palo',(s.suit and s.suits[s.suit])or 5);for _,a in ipairs(suit_order)do tf(r,suit_names[a],s.suits[a]or 5)end end)
 tri('martellino',function(s,c,r)both(r,s,100,'stock')end)
 tri('nai_teh',function(s,c,r)tn(r,s,25,'stock');royal_factor(r,2+.1*s.g)end)
 tri('pace',function(s,c,r)tp(r,'Manos equilibradas',s.n,10)end)
 tri('thomazina',function(s,c,r)tch(r,'Fichas por Rey',s.x);tf(r,'Factor por Reina',2+.1*units(s.x,100));tp(r,'Fichas hasta mejora',s.x,100)end)
 tri('touchstone',function(s,c,r)tn(r,s,100);local n=thold(12)+thold(13);tch(r,'Fichas por retención',100*n);tm(r,'Multi por retención',20*n)end)
 tri('zerco',function(s,c,r)tp(r,'Activaciones',s.n,5);tc(r,'Reactivaciones otorgadas',s.x);tc(r,'Primera carta de ronda',s.used and 'Usado' or 'Disponible')end)
 tri('angoulevent',function(s,c,r)tn(r,s,100);tc(r,'Reactivaciones por carta',math.min(20,3+units(s.n,100)));royal_factor(r,3+.5*math.max(0,units(s.n,100)-17))end)
 tri('archy',function(s,c,r)tp(r,'Dinero cobrado',s.paid,500);td(r,'Dinero pendiente',s.n);td(r,'Dinero por puntuación',5+2*units(s.paid,500));royal_factor(r,s.x)end)
 tri('bluet',function(s,c,r)tn(r,s,20)end)
 tri('dor',function(s,c,r)addvalue(r,'Exponente (última mano)',1.3+.1*count(s.seen),'mult','^')end)
 tri('eulenspiegel',function(s,c,r)royal_factor(r,s.x);addvalue(r,'Requisitos futuros jefes',100*.85^s.b,'attention','','%')end)
 tri('fantasio',function(s,c,r)tc(r,'Factor por palo representado','X5')end)
 tri('fortunato',function(s,c,r)royal_factor(r,2+.1*tcount(G and G.playing_cards,H.stone))end)
 tri('guillaume',function(s,c,r)local n=count(s.seen);tc(r,'Cartas reales distintas',n);tc(r,'Espacios próximo jefe',math.min(5,units(n,3)));royal_factor(r,tcount(G and G.jokers)<5 and 5+.5*(G and G.jokers and H.empty_slots()or 0)or 1)end)
 tri('komar',function(s,c,r)tf(r,'Factor por Reina',2+.5*tcount(G and G.play, function(v)return trank(v)==13 end))end)
 tri('nedda',function(s,c,r)tp(r,'Reyes puntuados',s.n,25);tf(r,'Factor por Reina retenida',s.x);tf(r,'Factor por Reina puntuada',s.y)end)
 tri('nichola',function(s,c,r)royal_factor(r,3)end)
 tri('pellesini',function(s,c,r)tn(r,s,50,'stock')end)
 tri('pipine',function(s,c,r)tp(r,'Reyes/Reinas descartados',s.n,50);tf(r,'Factor por Rey',s.x);tf(r,'Factor por Reina',s.y)end)
 tri('pompey',function(s,c,r)local i,n=tpos(c);tf(r,'Factor por Rey',H.times(1,1.5,n-i+1));tf(r,'Factor por Reina',H.times(1,1.5,i))end)
 tri('silvio',function(s,c,r)tc(r,'Reactivaciones por Rey',math.min(20,2*thold(12)));tc(r,'Reactivaciones por Reina',math.min(20,2*thold(13)))end)
 tri('taillefer',function(s,c,r)tn(r,s,100);royal_factor(r,s.x);tc(r,'Jefes de vida restantes',s.left)end)
 tri('talhak',function(s,c,r)tn(r,s,25,'stock');tc(r,'Cargas rituales',units(s.n,25));royal_factor(r,s.x)end)
 tri('tarlton',function(s,c,r)tn(r,s,50);tch(r,'Fichas por Rey',s.last*s.x);tf(r,'Factor por Reina',s.y)end)
 tri('toto',function(s,c,r)tn(r,s,100);tc(r,'Copias por etiqueta',math.min(20,2+units(s.n,100)));royal_factor(r,s.x)end)
 tri('you_zhan',function(s,c,r)tp(r,'Puntuaciones sin edición',s.n,100);royal_factor(r,s.x+.5*tcount(G and G.jokers,function(v)return not v.edition end))end)
 -- Yorick: current values are computed read-only, with stockpile and threshold labels.
 local function yo(k,fn)put('yorick_'..k,fn)end
 local function yd(r,s,k,mode,label)tp(r,label or 'Cartas descartadas',s.n,k,mode)end
 local function yx(r,s)tf(r,'XMulti actual',s.x)end
 local function yg(r,s)tc(r,'Aumento de XMulti por descarte',s.g)end
 local function ys(r,s,base,selected)
  if selected then tc(r,'Palo actual',suit_names[s.suit] or 'Se elige al iniciar ronda')end
  for _,k in ipairs(suit_order)do tf(r,suit_names[k],(s.suits[k]or base)*(selected and s.suit==k and 2 or 1))end
 end
 yo('chicot',function(s,c,r)yd(r,s,10);tf(r,'XMulti actual',1+units(s.n,10))end)
 yo('antonio',function(s,c,r)yd(r,s,50);tm(r,'Multi permanente por carta',3+units(s.n,50))end)
 yo('dongfang',function(s,c,r)yd(r,s,5);tp(r,'Planetas usados',s.p,10);tc(r,'Niveles almacenados',s.charges);tc(r,'Niveles por 5 descartadas',2+units(s.p,10))end)
 yo('biancolleli',function(s,c,r)yd(r,s,100);tch(r,'Fichas actuales',s.x);tm(r,'Multi actual',s.x)end)
 yo('bizco',function(s,c,r)tf(r,'Factor por carta retenida',s.x)end)
 yo('bogdonoff',function(s,c,r)yd(r,s,50);yx(r,s);tc(r,'Aumento por descartada',.1+.05*units(debt(),50))end)
 yo('borra',function(s,c,r)yd(r,s,100);tm(r,'Multi actual',s.x);tm(r,'Multi por descarte',5*s.g);tm(r,'Multi por otra acción',s.g)end)
 yo('bozo',function(s,c,r)yd(r,s,s.step,'stock');tc(r,'Requisito actual',s.step)end)
 yo('cairoli',function(s,c,r)tc(r,'Cargas disponibles',s.n);yx(r,s);tc(r,'Aumento de XMulti por carga',s.g);tc(r,'Aumento al saltar',s.n*s.g)end)
 yo('colquhoun',function(s,c,r)yd(r,s,50);td(r,'Dinero por descartada',2+units(s.n,50));td(r,'Dinero por puntuada',units(2+units(s.n,50),5))end)
 yo('coryat',function(s,c,r)yd(r,s,25,nil,'Próxima ranura tienda');yd(r,s,50,nil,'Próximo paquete');yd(r,s,100,nil,'Próximo vale')end)
 yo('dacosta',function(s,c,r)yd(r,s,25,nil,'Descartes con ambos vecinos');tch(r,'Fichas actuales',s.x);tm(r,'Multi actual',s.y);tf(r,'XMulti actual',1+.5*units(s.n,25))end)
 yo('dicky',function(s,c,r)tc(r,'Descartadas en ronda',s.n);tch(r,'Fichas por carta no robada',10*s.n);tm(r,'Multi por carta no robada',2*s.n)end)
 yo('gonella',function(s,c,r)yd(r,s,25,'stock')end)
 yo('hardy',function(s,c,r)yd(r,s,10,nil,'Mejoradas descartadas')end)
 yo('laurel',function(s,c,r)yd(r,s,5);tf(r,'XMulti actual',1+.5*tcount(G.playing_cards,H.enhanced))end)
 yo('marceau',function(s,c,r)yd(r,s,3);tc(r,'Reactivaciones actuales',math.min(20,units(s.n,3)));tm(r,'Multi actual',s.x);tm(r,'Multi al terminar ronda',2*s.n)end)
 yo('melpomene',function(s,c,r)addvalue(r,'Aporte de fichas y Multi',s.x*100,'attention','','%')end)
 yo('pablillos',function(s,c,r)yd(r,s,15,'stock');tc(r,'Etiquetas al saltar',2+math.min(18,units(s.n,15)))end)
 yo('pengelding',function(s,c,r)yd(r,s,5);td(r,'Venta extra acumulada',5*units(s.n,5));tf(r,'Factor por carta retenida',1.5+.5*units(salevalue(),10))end)
 yo('saluto',function(s,c,r)yd(r,s,50);tp(r,'Premios hasta más opciones',s.p,5);tp(r,'Premios hasta legendario',s.p,10);tc(r,'Opciones raras actuales',math.min(10,3+units(s.p,5)))end)
 yo('servilius',function(s,c,r)yd(r,s,10,'stock');tc(r,'Etiquetas próximo jefe',math.min(20,units(s.n,10)));yx(r,s)end)
 yo('sommers',function(s,c,r)yd(r,s,5,'stock','Cargas');tc(r,'Niveles siguiente mano',math.min(20,units(s.n,5)))end)
 yo('thalia',function(s,c,r)tp(r,'Activaciones',s.n,5);tc(r,'Primer descarte',s.first and 'Disponible' or 'Usado');tch(r,'Fichas permanentes',H.times(100,2,units(s.n,5)));tm(r,'Multi permanente',H.times(25,2,units(s.n,5)));tc(r,'Reactivaciones permanentes',math.min(20,2+units(s.n,5)))end)
 yo('wamba',function(s,c,r)yd(r,s,50);yx(r,s);local a={};for _,v in ipairs(H.cards(G.jokers))do local z=H.center(v);if z and z.rarity then a[z.rarity]=true end end;tc(r,'Aumento por descartada',.1+.05*count(a))end)
 yo('xinmo',function(s,c,r)yd(r,s,100,nil,'Próximo espacio');yd(r,s,50,nil,'Próxima mano/descarte')end)
 yo('bebe',function(s,c,r)yd(r,s,10,nil,'Próxima recuperación');yd(r,s,100,nil,'Próxima mano inicial');tc(r,'Recuperaciones de ronda',s.r..'/5');tc(r,'Recuperaciones pendientes',s.charges)end)
 yo('dongtong',function(s,c,r)yd(r,s,100);yx(r,s);yg(r,s);addvalue(r,'Exponente actual',s.e,'mult','^')end)
 yo('killigrew',function(s,c,r)yx(r,s);tc(r,'Aumento por descartada',.1*(1+vouchers()))end)
 yo('lavatch',function(s,c,r)ys(r,s,1.5,true)end)
 yo('martellino',function(s,c,r)yd(r,s,100,nil,'Descartes ponderados')end)
 yo('nai_teh',function(s,c,r)yd(r,s,20,'stock');tc(r,'Tamaño al vencer jefe',units(s.n,20));tp(r,'Tamaño hasta otro descarte',s.g,5)end)
 yo('pace',function(s,c,r)yd(r,s,25);tp(r,'Rangos distintos',count(s.seen),10,'once')end)
 yo('thomazina',function(s,c,r)tch(r,'Fichas por numerada',s.x)end)
 yo('touchstone',function(s,c,r)yd(r,s,50);tch(r,'Fichas por rango retenido',50*(4+units(s.n,50)))end)
 yo('zerco',function(s,c,r)yd(r,s,10,'stock');tc(r,'Cargas disponibles',units(s.n,10));tc(r,'Primera carta',s.used and 'Usada' or 'Disponible')end)
 yo('angoulevent',function(s,c,r)yd(r,s,25);tc(r,'Reactivaciones actuales',math.min(20,2+units(s.n,25)));tf(r,'XMulti actual',1+2*math.max(0,units(s.n,25)-18))end)
 yo('archy',function(s,c,r)tp(r,'Dinero cobrado',s.paid,250);td(r,'Dinero pendiente',s.n);td(r,'Dinero por descartada',3+units(s.paid,250))end)
 yo('bluet',function(s,c,r)yd(r,s,15);yx(r,s)end)
 yo('dor',function(s,c,r)yd(r,s,100);tc(r,'Descartadas en ronda',s.r);addvalue(r,'Exponente última mano',1.3+.05*units(s.n,100)+.025*s.r,'mult','^')end)
 yo('eulenspiegel',function(s,c,r)yx(r,s);addvalue(r,'Requisitos futuros jefes',100*.85^s.b,'attention','','%')end)
 yo('fantasio',function(s,c,r)ys(r,s,2,false)end)
 yo('fortunato',function(s,c,r)yd(r,s,20,nil,'Piedras descartadas');yx(r,s)end)
 yo('guillaume',function(s,c,r)yd(r,s,25,'stock','Cargas');tc(r,'Espacios próximo jefe',units(s.n,25));tf(r,'XMulti actual',H.times(1,3,H.empty_slots()))end)
 yo('komar',function(s,c,r)tch(r,'Fichas almacenadas',s.x)end)
 yo('nedda',function(s,c,r)tf(r,'Factor por Reina retenida',s.x)end)
 yo('nichola',function(s,c,r)tch(r,'Fichas por Reina próxima ronda',s.x);tm(r,'Multi por Reina próxima ronda',s.y)end)
 yo('pellesini',function(s,c,r)yd(r,s,25,'stock')end)
 yo('pipine',function(s,c,r)yd(r,s,50,nil,'Próximo descarte inicial');yd(r,s,100,nil,'Próxima duplicación');yx(r,s);yg(r,s)end)
 yo('pompey',function(s,c,r)yd(r,s,10);local i,n=tpos(c);tf(r,'Factor por comodín',1.5+.1*units(s.n,10));tf(r,'XMulti actual',H.times(1,1.5+.1*units(s.n,10),n-i+1))end)
 yo('silvio',function(s,c,r)yd(r,s,5,nil,'Reinas descartadas');tc(r,'Reactivaciones por Reina',1+units(s.n,5));tc(r,'Reactivaciones por Rey',math.min(20,thold(12)*(1+units(s.n,5))))end)
 yo('taillefer',function(s,c,r)yd(r,s,100);yx(r,s);yg(r,s);tc(r,'Jefes de vida restantes',s.left)end)
 yo('talhak',function(s,c,r)yd(r,s,25,'stock');tc(r,'Cargas rituales',units(s.n,25))end)
 yo('tarlton',function(s,c,r)yd(r,s,50);tch(r,'Fichas almacenadas',s.x);addvalue(r,'Proporción por descartada',10+5*units(s.n,50),'attention','','%')end)
 yo('toto',function(s,c,r)yd(r,s,50);tc(r,'Copias por etiqueta',math.min(20,2+units(s.n,50)));yx(r,s)end)
 yo('you_zhan',function(s,c,r)yd(r,s,10,nil,'Descartadas sin edición');local x=2+.25*units(s.n,10);tf(r,'Factor por comodín',x);tf(r,'XMulti actual',H.times(1,x,tcount(G.jokers,function(v)return not v.edition end)))end)
 -- Cairoli: explicit read-only state; never award or mutate on hover.
 local function cai(k,fn)put('cairoli_'..k,fn)end
 local function cs(r,s,k,l)if k then tp(r,l or 'Ciegas omitidas',s.n,k)else tc(r,l or 'Ciegas omitidas',s.n)end end
 cai('cairoli',function(s,c,r)cs(r,s,5);yx(r,s);tc(r,'Aumento por salto',s.g)end)
 cai('colquhoun',function(s,c,r)cs(r,s);td(r,'Pago por carta',2+2*s.n);td(r,'Pago siguiente salto',25*(s.n+1))end)
 cai('coryat',function(s,c,r)cs(r,s,2,'Próximo paquete');cs(r,s,3,'Próximo vale');local n=s.n+units(s.n,2)+units(s.n,3);tch(r,'Fichas actuales',50*n);tm(r,'Multi actual',10*n)end)
 cai('dacosta',function(s,c,r)cs(r,s);local i,n=tpos(c);addvalue(r,'XFichas actual',i>1 and 2+s.n or 1,'chips','X');tf(r,'XMulti actual',i<n and 2+s.n or 1);tf(r,'Factor con vecino',2+s.n)end)
 cai('dicky',function(s,c,r)cs(r,s);tch(r,'Fichas por carta no robada',25*(1+s.n));tm(r,'Multi por carta no robada',5*(1+s.n))end)
 cai('gonella',function(s,c,r)cs(r,s);tc(r,'Cargas para próximo salto',math.min(5,#s.credits))end)
 cai('hardy',function(s,c,r)cs(r,s,3);tc(r,'Mejoradas disponibles',tcount(G.playing_cards,H.enhanced))end)
 cai('laurel',function(s,c,r)cs(r,s,5);local n=tcount(G.playing_cards,H.enhanced);tc(r,'Cartas mejoradas',n);tc(r,'Aumento por mejorada',.5+.25*units(s.n,5));tf(r,'XMulti actual',1+n*(.5+.25*units(s.n,5)))end)
 cai('marceau',function(s,c,r)cs(r,s);tc(r,'Reactivaciones por retenida',math.min(20,s.n));tm(r,'Multi por retenida',s.x)end)
 cai('melpomene',function(s,c,r)cs(r,s);addvalue(r,'Aporte por figura',100*(1+s.n),'attention','','%')end)
 cai('pablillos',function(s,c,r)cs(r,s,3);tc(r,'Etiquetas próximo salto',math.min(20,3+2*units(s.n,3)));yx(r,s)end)
 cai('pengelding',function(s,c,r)cs(r,s);td(r,'Venta extra acumulada',50*s.n);tf(r,'Factor por retenida',1.5+.5*units(salevalue(),10))end)
 cai('saluto',function(s,c,r)tp(r,'Premios hasta legendario',s.n,3);tp(r,'Premios hasta Negativo',s.n,5);tc(r,'Próximo premio',(s.n+1)%3==0 and 'Incluye legendario' or '3 Raros');tc(r,'Próxima edición',(s.n+1)%5==0 and 'Negativa' or 'Normal')end)
 cai('servilius',function(s,c,r)tc(r,'Cargas almacenadas',s.n);tc(r,'Etiquetas próximo jefe',2+math.min(18,s.n));tm(r,'Multi actual',s.x)end)
 cai('sommers',function(s,c,r)cs(r,s,5);tc(r,'Niveles por próximo salto',3+2*units(s.n,5))end)
 cai('thalia',function(s,c,r)tc(r,'Cargas disponibles',s.n);tc(r,'Primer descarte',s.first and 'Disponible' or 'Usado');local n=math.min(10,s.n);tch(r,'Fichas próximas',50*n);tm(r,'Multi próximo',10*n);tc(r,'Reactivaciones próximas',n)end)
 cai('wamba',function(s,c,r)cs(r,s,2);yx(r,s);local a={};for _,v in ipairs(H.cards(G.jokers))do local z=H.center(v);if z and z.rarity then a[z.rarity]=true end end;tc(r,'Aumento por salto',1+.5*count(a))end)
 cai('xinmo',function(s,c,r)cs(r,s,2,'Próximo espacio')end)
 cai('bebe',function(s,c,r)cs(r,s,5,'Próxima mano inicial');tc(r,'Manos almacenadas',s.charges..'/20')end)
 cai('dongtong',function(s,c,r)cs(r,s);yx(r,s);addvalue(r,'Exponente actual',s.e,'mult','^')end)
 cai('killigrew',function(s,c,r)cs(r,s);tf(r,'XMulti acumulado',s.x);tc(r,'Aumento por salto',1+.5*vouchers());tf(r,'XMulti actual',H.times(s.x,2,vouchers()))end)
 cai('lavatch',function(s,c,r)tc(r,'Palo actual',suit_names[s.suit] or 'Se elige al iniciar ronda');tf(r,'Factor del palo',(s.suit and s.suits[s.suit])or 2);tc(r,'Bendiciones pendientes',s.charges);ys(r,s,2,false)end)
 cai('martellino',function(s,c,r)cs(r,s,3);yx(r,s);local n=(G.GAME.jfus_bian_claims or {})[s.uid or '']or 0;tc(r,'Deseos reclamados',n);tc(r,'Aumento por salto',1+n)end)
 cai('nai_teh',function(s,c,r)cs(r,s);tp(r,'Saltos pendientes para jefe',s.pending,3,'stock');tm(r,'Multi por carta retenida',10*(2*s.n+s.g))end)
 cai('pace',function(s,c,r)tp(r,'Premios hasta Negativo',s.n,3);tc(r,'Próxima edición',(s.n+1)%3==0 and 'Negativa' or 'Normal')end)
 cai('thomazina',function(s,c,r)cs(r,s);tch(r,'Fichas por numerada',s.x);tc(r,'Aumento extra por puntuación',2*s.n)end)
 cai('touchstone',function(s,c,r)cs(r,s);tf(r,'Factor por rango retenido',1.5+.1*s.n)end)
 cai('zerco',function(s,c,r)cs(r,s,5);tc(r,'Cargas disponibles',s.charges);tc(r,'Primera carta',s.used and 'Usada' or 'Disponible');tch(r,'Fichas por carga',50+25*units(s.n,5))end)
 cai('angoulevent',function(s,c,r)cs(r,s);tc(r,'Reactivaciones actuales',math.min(20,2+2*s.n));tc(r,'Saltos hasta máximo',math.max(0,9-s.n));tf(r,'XMulti actual',H.times(1,2,math.max(0,s.n-9)))end)
 cai('archy',function(s,c,r)cs(r,s);td(r,'Pago siguiente salto',50+25*s.n);addvalue(r,'Coste al salir de tienda',(50+25*s.n)/2,'money','-$')end)
 cai('bluet',function(s,c,r)cs(r,s,5);tc(r,'Espectrales próximo salto',math.min(10,3+units(s.n,5)));yx(r,s)end)
 cai('dor',function(s,c,r)cs(r,s);tf(r,'XMulti otras manos',2+s.n);addvalue(r,'Exponente última mano',1.5+.1*s.n,'mult','^')end)
 cai('eulenspiegel',function(s,c,r)cs(r,s);yx(r,s);addvalue(r,'Requisitos futuros jefes',100*.9^s.n,'attention','','%')end)
 cai('fantasio',function(s,c,r)cs(r,s);tf(r,'Factor por palo puntuado',2+s.n)end)
 cai('fortunato',function(s,c,r)cs(r,s);tc(r,'Piedras en mazo',tcount(G.playing_cards,H.stone));tf(r,'Factor por Piedra',2+.5*s.n)end)
 cai('guillaume',function(s,c,r)tc(r,'Espacios ganados',s.g);tf(r,'XMulti actual',H.times(1,3,H.empty_slots()));tc(r,'Condición de crecimiento',#H.cards(G.jokers)<5 and 'Activa' or 'Inactiva')end)
 cai('komar',function(s,c,r)cs(r,s);addvalue(r,'Aporte de fichas',100*(1+s.n),'attention','','%')end)
 cai('nedda',function(s,c,r)cs(r,s,3);tf(r,'Factor por Reina retenida',4+2*s.n)end)
 cai('nichola',function(s,c,r)cs(r,s,5);tch(r,'Fichas por Reina próximo salto',100*s.g);tm(r,'Multi por Reina próximo salto',25*s.g)end)
 cai('pellesini',function(s,c,r)cs(r,s);tc(r,'Cargas para próximo salto',math.min(5,#s.credits))end)
 cai('pipine',function(s,c,r)cs(r,s);yx(r,s);tc(r,'Aumento por descartada',.1*(1+s.n))end)
 cai('pompey',function(s,c,r)cs(r,s);local i,n=tpos(c);tf(r,'Factor por comodín',2+.5*s.n);tf(r,'XMulti actual',H.times(1,2+.5*s.n,n-i+1))end)
 cai('silvio',function(s,c,r)cs(r,s);tc(r,'Reactivaciones por Reina',1+s.n);tc(r,'Reactivaciones por Rey',math.min(20,thold(12)*(1+s.n)))end)
 cai('taillefer',function(s,c,r)cs(r,s);yx(r,s);tc(r,'Jefes restantes',s.left);addvalue(r,'Saltos hacia mejora',tostring((s.n or 0)%3)..'/3')end)
 cai('talhak',function(s,c,r)cs(r,s);yx(r,s);tc(r,'Aumento por salto',s.g)end)
 cai('tarlton',function(s,c,r)cs(r,s);addvalue(r,'Proporción de fichas',100*(1+s.n),'attention','','%');tch(r,'Fichas próxima mano',s.last*(1+s.n))end)
 cai('toto',function(s,c,r)cs(r,s);tp(r,'Etiquetas válidas',s.t,10);tc(r,'Copias por etiqueta',math.min(20,2+s.n));tf(r,'XMulti actual',1+units(s.t,10))end)
 cai('you_zhan',function(s,c,r)cs(r,s);tf(r,'Factor por comodín',s.x);tf(r,'XMulti actual',H.times(1,s.x,tcount(G.jokers,function(v)return not v.edition end)))end)
 -- Colquhoun: current monetary contributions and distinct progress counters.
 local function col(k,f)put('colquhoun_'..k,f)end
 local function balance()return math.max(0,G.GAME.dollars or 0)end
 local function cu(d)return units(balance(),d)end
 local function pay(r,n)td(r,'Dinero por puntuación',n)end
 local function cp(r,s,k,label)tp(r,label or 'Puntuaciones',s.n,k)end
 local function threshold(r,s,d,k)td(r,'Récord reconocido',(s.high or 0)*d);td(r,'Próximo umbral',(s.high+1)*d);td(r,'Faltan para umbral',math.max(0,(s.high+1)*d-balance()));if k then tc(r,'Premios pendientes',math.max(0,s.high-s.n))end end
 col('colquhoun',function(s,c,r)pay(r,s.x);tf(r,'XMulti actual',1+.5*cu(100))end)
 col('coryat',function(s,c,r)pay(r,2+units(s.n,10)+units(s.n,20)+units(s.n,30));cp(r,s,10,'Compras para tienda');cp(r,s,20,'Compras para paquete');cp(r,s,30,'Compras para vale')end)
 col('dacosta',function(s,c,r)local i,n=tpos(c);pay(r,i>1 and 3+2*s.n or 0);tm(r,'Multi por carta',i<n and (5+5*s.n)*cu(100)or 0)end)
 col('dicky',function(s,c,r)pay(r,2);tch(r,'Fichas permanentes',10*cu(25));tm(r,'Multi permanente',2*cu(25))end)
 col('gonella',function(s,c,r)pay(r,s.x);tp(r,'Puntuaciones disponibles',s.n,100,'stock')end)
 col('hardy',function(s,c,r)cp(r,s,25,'Puntuaciones mejoradas');pay(r,5+units(s.n,25));tch(r,'Fichas permanentes por carta',10+5*units(s.n,25))end)
 col('laurel',function(s,c,r)local n=units(tcount(G.playing_cards,H.enhanced),10);cp(r,s,50);td(r,'Pago por básica',1+n);td(r,'Pago por mejorada',3+n)end)
 col('marceau',function(s,c,r)cp(r,s,50,'Descartadas');pay(r,2+units(s.n,50));tc(r,'Reactivaciones por retenida',math.min(20,cu(100)))end)
 col('melpomene',function(s,c,r)td(r,'Pago por figura',5);addvalue(r,'Aporte de fichas y Multi',100+25*cu(100),'attention','','%')end)
 col('pablillos',function(s,c,r)pay(r,s.x);tc(r,'Etiquetas por salto',3)end)
 col('pengelding',function(s,c,r)cp(r,s,50);pay(r,math.max(1,units(salevalue(),10)));tf(r,'Factor por retenida',1.5+.25*units(salevalue(),10))end)
 col('saluto',function(s,c,r)threshold(r,s,250,true);tc(r,'Premios generados',s.n);tp(r,'Hasta premio legendario',s.n,4)end)
 col('servilius',function(s,c,r)pay(r,s.x);tc(r,'Etiquetas próximo jefe',math.min(20,cu(100)))end)
 col('sommers',function(s,c,r)cp(r,s,25,'Manos');pay(r,2+units(s.n,25));tc(r,'Niveles próxima mano',math.min(20,cu(100)))end)
 col('thalia',function(s,c,r)tc(r,'Primer descarte',s.first and 'Disponible' or 'Usado');tc(r,'Cartas elegidas',count(s.targets));tch(r,'Fichas permanentes',25*cu(50));tm(r,'Multi permanente',5*cu(50));tc(r,'Reactivaciones otorgadas',math.min(10,cu(250)))end)
 col('wamba',function(s,c,r)local seen={};for _,v in ipairs(H.cards(G.jokers))do local a=H.center(v);if a and a.rarity then seen[a.rarity]=true end end;cp(r,s,100);pay(r,1+3*count(seen))end)
 col('xinmo',function(s,c,r)threshold(r,s,250);pay(r,2)end)
 col('bebe',function(s,c,r)pay(r,2+s.n+s.used);tc(r,'Manos usadas en ronda',s.used)end)
 col('dongtong',function(s,c,r)cp(r,s,100);pay(r,s.x);addvalue(r,'Exponente actual',1+.05*cu(250),'mult','^')end)
 col('killigrew',function(s,c,r)pay(r,1+2*vouchers());tf(r,'Factor por vale',2+.1*cu(100))end)
 col('lavatch',function(s,c,r)tc(r,'Palo actual',suit_names[s.suit]or 'Se elige al iniciar ronda');td(r,'Pago del palo',5+units((s.suit and s.suits[s.suit])or 0,10));for _,k in ipairs(suit_order)do local n=s.suits[k]or 0;td(r,'Pago: '..suit_names[k],5+units(n,10));tp(r,'Progreso: '..suit_names[k],n,10)end end)
 col('martellino',function(s,c,r)cp(r,s,20,'Compras');pay(r,2+units(s.n,10))end)
 col('nai_teh',function(s,c,r)pay(r,2+s.g);tc(r,'Tamaño próximo jefe',math.min(10,cu(250)))end)
 col('pace',function(s,c,r)cp(r,s,10,'Compras');tp(r,'Hasta Negativo',s.p,5);pay(r,2)end)
 col('thomazina',function(s,c,r)tch(r,'Fichas acumuladas',s.x);tch(r,'Ganancia por numerada',2+cu(100))end)
 col('touchstone',function(s,c,r)pay(r,2);tch(r,'Fichas por retenida',25*cu(100));tm(r,'Multi por retenida',5*cu(100))end)
 col('zerco',function(s,c,r)threshold(r,s,500);tc(r,'Cargas disponibles',s.charges);tc(r,'Primera puntuación',s.used and 'Usada' or 'Disponible');tch(r,'Fichas permanentes',50*cu(100));tm(r,'Multi permanente',10*cu(100))end)
 col('angoulevent',function(s,c,r)pay(r,2);tc(r,'Reactivaciones por carta',math.min(20,2+cu(250)))end)
 col('archy',function(s,c,r)pay(r,3+2*s.n);td(r,'Pago al salir de tienda',math.max(20,math.floor(balance()*(.1+.05*s.n))))end)
 col('bluet',function(s,c,r)cp(r,s,100);pay(r,s.x)end)
 col('dor',function(s,c,r)pay(r,3);addvalue(r,'Exponente última mano',1.3+.05*cu(100),'mult','^')end)
 col('eulenspiegel',function(s,c,r)pay(r,2);tf(r,'XMulti actual',s.x);addvalue(r,'Requisitos futuros jefes',100*.95^s.b,'attention','','%')end)
 col('fantasio',function(s,c,r)td(r,'Pago por palo y carta',s.x);tc(r,'Factor por palo','X2')end)
 col('fortunato',function(s,c,r)cp(r,s,20,'Piedras puntuadas');td(r,'Pago por Piedra',10+5*units(s.n,20))end)
 col('guillaume',function(s,c,r)pay(r,2+2*H.empty_slots());tf(r,'XMulti actual',H.times(1,2,H.empty_slots()))end)
 col('komar',function(s,c,r)addvalue(r,'Aporte de fichas',100+25*s.n,'attention','','%')end)
 col('nedda',function(s,c,r)cp(r,s,25,'Reinas puntuadas');td(r,'Pago por Reina',20+5*units(s.n,25));tf(r,'Factor Reina retenida',3+.5*cu(100)+.5*units(s.n,25))end)
 col('nichola',function(s,c,r)td(r,'Pago por Reina',10+s.n);tch(r,'Fichas permanentes por Reina',25*cu(100));tm(r,'Multi permanente por Reina',5*cu(100))end)
 col('pellesini',function(s,c,r)pay(r,2);tp(r,'Puntuaciones disponibles',s.n,100,'stock')end)
 col('pipine',function(s,c,r)cp(r,s,50,'Descartadas');pay(r,2+units(s.n,50));td(r,'Pago por descarte',3+units(s.n,50))end)
 col('pompey',function(s,c,r)local i,n=tpos(c);pay(r,2*(n-i+1));tf(r,'Factor por comodín',1.5+.1*cu(100))end)
 col('silvio',function(s,c,r)td(r,'Pago por Rey',5);tc(r,'Reactivaciones por Rey',math.min(20,thold(12)*(1+cu(250))))end)
 col('taillefer',function(s,c,r)pay(r,5+s.n);tf(r,'XMulti actual',s.x);tc(r,'Jefes restantes',s.left);threshold(r,s,1000)end)
 col('talhak',function(s,c,r)pay(r,s.x);tc(r,'Premios próximo jefe',math.max(1,math.min(10,cu(250))))end)
 col('tarlton',function(s,c,r)pay(r,2);tch(r,'Fichas próxima mano',s.last*(.5+.25*cu(100)))end)
 col('toto',function(s,c,r)pay(r,s.x);tc(r,'Copias por etiqueta',math.min(20,2+cu(250)))end)
 col('you_zhan',function(s,c,r)local n=tcount(G.jokers,function(v)return not v.edition end);pay(r,1+2*n);tf(r,'Factor por comodín',2+.1*cu(100))end)
 -- Editorial previews: same arithmetic as scoring callbacks, without executing them.
 local function edit_ch(r,l,v)addvalue(r,l,v,'chips','+')end
 local function edit_pct(r,l,v)addvalue(r,l,v,'attention','','%')end
 local function edit_mul(r,l,v)addvalue(r,l,v,'mult','X')end
 local function edit_money(r,l,v,prefix)addvalue(r,l,v,'money',prefix or '$')end
 put('recuerdo_eterno',function(s,c,r)edit_ch(r,'Fichas por figura destruida',.1*s.previous)end)
 put('vision_abismo',function(s,c,r)local ranks={};for _,v in ipairs(H.cards(G.hand))do local k=H.rank(v);if k and k>0 then ranks[k]=true end end;edit_mul(r,'XMulti por rangos',1+.5*count(ranks))end)
 put('tesorero_almas',function(s,c,r)local total=0;for _,v in ipairs(G.jokers and G.jokers.cards or {})do total=total+(v.sell_cost or 0)end;edit_mul(r,'XMulti por carta en mano',1+.5*units(total,10))end)
 put('sacrificio_dorado',function(s,c,r)local p=10+5*units(s.n,15);edit_money(r,'Dinero del premio',s.x*p);edit_money(r,'Dinero por etiqueta',p)end)
 put('perkeo_bizco',function(s,c,r)addvalue(r,'Límite de cartas',5+units(s.n,10))end)
 put('perkeo_melpomene',function(s,c,r)edit_pct(r,'Porcentaje de fichas',100*s.x);edit_pct(r,'Porcentaje de Multi',100*s.y)end)
 put('dongfang_marceau',function(s,c,r)addvalue(r,'Niveles extra',2*units(s.charges,5));addvalue(r,'Reactivaciones en mano',math.min(20,units(s.n,20)))end)
 put('dongfang_komar',function(s,c,r)edit_pct(r,'Porcentaje por nivel',10+5*units(s.n,10))end)
 put('wamba_archy',function(s,c,r)local rarities,keys={},{};for _,v in ipairs(H.cards(G.jokers))do local a=H.center(v)or {};local rarity=a.rarity;local k=tonumber(rarity)or({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[rarity]or rarity;if k then rarities[k]=true end;if a.key then keys[a.key]=true end end;edit_money(r,'Pago total tienda',H.times(25*count(rarities)+5*count(keys),2,s.bosses),'+$')end)
 put('thalia_tarlton',function(s,c,r)edit_ch(r,'Fichas de la próxima mejora',s.previous*(.25+.1*s.n))end)
 put('perkeo_tarlton',function(s,c,r)edit_ch(r,'Fichas por consumible',s.last*.25);edit_ch(r,'Fichas por negativo',s.last*.5);edit_ch(r,'Fichas almacenadas',s.x)end)
 put('antonio_tarlton',function(s,c,r)edit_ch(r,'Fichas por rango',s.seen and s.last*.01 or 10)end)
 put('dongfang_tarlton',function(s,c,r)edit_pct(r,'Porcentaje almacenado',s.x*100);edit_ch(r,'Fichas guardadas',s.last)end)
 put('biancolleli_tarlton',function(s,c,r)local x=.5+.1*units(s.n,20);edit_pct(r,'Porcentaje anterior',100*x);edit_ch(r,'Fichas de la mano anterior',s.ch*x);addvalue(r,'Multi de la mano anterior',s.m*x,'mult','+')end)
 put('bizco_tarlton',function(s,c,r)local x=.1+.05*units(s.n,25);edit_pct(r,'Porcentaje anterior',100*x);edit_ch(r,'Fichas por carta en mano',s.ch and s.ch*x or 100)end)
 put('bogdonoff_tarlton',function(s,c,r)edit_ch(r,'Fichas próxima mano',(s.ch or 100)*(1+.25*units(debt(),50)))end)
 put('borra_tarlton',function(s,c,r)local x=.05*units(s.n,100);edit_pct(r,'Porcentaje descarte',100*(.05+x));edit_pct(r,'Porcentaje consumible',100*(.25+x));edit_ch(r,'Fichas por descarte',s.last*(.05+x));edit_ch(r,'Fichas por consumible',s.last*(.25+x));edit_ch(r,'Fichas almacenadas',s.x)end)
 -- Preserve existing rows used by other tests and descriptions.
 local old_tri_tarlton=special.triboulet_tarlton
 put('triboulet_tarlton',function(s,c,r)old_tri_tarlton(s,c,r);edit_pct(r,'Porcentaje anterior',100*s.x)end)
 local old_yorick_tarlton=special.yorick_tarlton
 put('yorick_tarlton',function(s,c,r)old_yorick_tarlton(s,c,r);edit_ch(r,'Fichas por descarte',s.last*(.1+.05*units(s.n,50)))end)
 put('coryat_tarlton',function(s,c,r)edit_ch(r,'Fichas próxima mano',s.last*(1+.25*(3+units(s.n,25))))end)
 put('dacosta_tarlton',function(s,c,r)edit_pct(r,'Porcentaje por vecino',100+25*units(s.n,25))end)
 put('dicky_tarlton',function(s,c,r)edit_ch(r,'Fichas próxima mano',s.last*(1+.05*s.n))end)
 put('gonella_tarlton',function(s,c,r)edit_ch(r,'Fichas próxima mano',s.last*(1+s.n))end)
 put('marceau_tarlton',function(s,c,r)local x=.05*units(s.n,50);edit_ch(r,'Fichas por descarte',s.last*(.25+x));edit_ch(r,'Fichas por carta en mano',s.stock*(.1+x))end)
 put('melpomene_tarlton',function(s,c,r)edit_ch(r,'Fichas por figura',s.last*(.25+.1*units(s.n,50)))end)
 -- Certain fields are tracked for a reason but aren't bonuses (e.g. last hand).
 local suppress={bizco_pipine={temp=true},antonio_bebe={n=true},borra_dacosta={x=true,y=true},borra_nedda={x=true},borra_komar={x=true},borra_thomazina={x=true},borra_nichola={x=true,y=true},borra_archy={n=true},vacio_absoluto={x=true},pacto_espectral={x=true},biancolleli_bogdonoff={x=true,limit=true},bogdonoff_bogdonoff={limit=true}}
 local function field_label(id,k,label)
  local overrides={
   borra_hardy={x='Fichas permanentes',y='Multi permanente'},borra_borra={g='Multi por acción'},borra_bozo={g='Cargas por mano/consumible'},borra_cairoli={g='Cargas por carta',n='Cargas disponibles'},borra_dicky={n='Cargas de ronda'},borra_gonella={g='Multi por puntuación'},borra_dongtong={g='Multi por acción'},borra_thalia={n='Cargas disponibles'},borra_zerco={n='Cargas disponibles'},borra_eulenspiegel={b='Jefes vencidos'},borra_pipine={g='Multi por descarte'},borra_toto={g='Multi por acción'},borra_taillefer={g='Factor de crecimiento'},borra_bebe={r='Recuperaciones de ronda'},
   victoria_dorada={x='Dinero almacenado',y='Dinero por salto',n='Ciegas omitidas'},tesorero_almas={x='Valor de venta ganado'},verdugo_dioses={x='Sacrificios'},perkeo_borra={y='Multi por acción'},perkeo_saluto={special='Cargas legendarias'},perkeo_dor={x='Exponente'},antonio_dongfang={x='Multi permanente por puntuación'},antonio_dacosta={x='Multi permanente',y='Fichas permanentes'},antonio_gonella={x='Fichas permanentes',y='Multi permanente'},antonio_pablillos={x='Fichas permanentes',y='Multi permanente'},antonio_dongtong={x='Fichas permanentes',y='Multi permanente'},antonio_fortunato={x='Fichas permanentes',y='Multi permanente'},antonio_archy={x='Dinero almacenado',y='Dinero por puntuación'},bizco_taillefer={x='Factor por carta retenida'},bogdonoff_dor={x='Exponente base'},bogdonoff_you_zhan={x='Factor base'},
  }
  return overrides[id] and overrides[id][k] or label
 end
 -- Only include last activated effects if they cannot be calculated accurately
 -- from current state; clearly label them as previous, not current.
 local latest=setmetatable({},{__mode='k'})
 function M.record(card,context,ret)
  if type(ret)~='table' then return end
  if not (context.joker_main or context.individual or context.repetition) then return end
  local row=latest[card] or {};latest[card]=row
  for _,key in ipairs({'chips','mult','xmult','x_mult','xchips','x_chips','dollars','repetitions'})do if ret[key]~=nil then row[key]=ret[key] end end
 end
 local stocks={borra_sommers=true,borra_saluto=true,borra_thalia=true,borra_zerco=true,borra_pellesini=true,perkeo_pellesini=true,bizco_pellesini=true,dongfang_pellesini=true}
 local rank_mode_once={antonio_bozo=true,antonio_coryat=true,antonio_xinmo=true,antonio_nai_teh=true}
 function M.rows(def,card)
  local s=card and card.ability and card.ability.extra or def.state or {}
  if type(s)~='table' then s=def.state or {} end
  local m=meta[def.id] or {};local rows={};local seen={}
  local function unique(label,v,col,prefix,suffix)if not seen[label] then seen[label]=true;addvalue(rows,label,v,col,prefix,suffix)end end
  local is_debt=(def.a=='j_aij_bogdonoff' or def.b=='j_aij_bogdonoff')
  if is_debt then unique('Deuda actual',debt(),'money','$') end
  if def.id:match('^pengelding_') then unique('Patrimonio',salevalue(),'money','$') end
  for _,v in ipairs(Financial.rows(def,s,card))do unique(v.label,v.value,v.colour,v.prefix)end
  if m.suit then
   local suit=s[m.suit];local name=suit_names[suit] or 'Se elige al iniciar ronda'
   unique('Palo actual',name,'attention')
  end
  if m.suitmap and type(s[m.suitmap])=='table' then
   local a=s[m.suitmap]; local v=m.suit and s[m.suit]
   if def.id=='antonio_lavatch' then -- this table stores counts, not factors
   elseif m.suit and type((v and a[v]) or m.suitdefault)=='number' then
    local val=(v and a[v]) or m.suitdefault
    if def.id=='biancolleli_lavatch' then unique('Fichas y Multi por carta',val,'attention','+') else unique('Factor del palo',val,'mult','X') end
   elseif not m.suit then
    for _,k in ipairs(suit_order)do unique(suit_names[k],a[k] or m.suitdefault or 1,'mult','X')end
   end
  end
  for _,v in ipairs(m.values or {})do
   local ok,n=pcall(v[3],s)
   if ok and n~=nil then local prefix=(v[1]=='XMulti' or v[1]=='XFichas') and 'X' or v[1]=='Dinero' and '$' or (v[1]=='Fichas' or v[1]=='Multi') and '+' or '';unique(v[1]..' actual',n,v[2],prefix)end
  end
  if special[def.id] and G and G.GAME then pcall(special[def.id],s,card,rows)end
  if def.live and G and G.GAME then
   for _,v in ipairs(def.live) do
    if v.step then progress(rows,v.label,s[v.field] or 0,v.step)
    elseif v.fn then local ok,n=pcall(v.fn,clone(s),card);if ok and n~=nil then unique(v.label,n,v.colour,v.prefix,v.suffix)end end
   end
  end
  if def.passive and G and G.GAME then
   -- Some passive calculators record a high-water mark. Work on a clone so hovering is never an action.
   local ok,p=pcall(def.passive,clone(s),card)
   if ok and type(p)=='table' then for _,k in ipairs(passive_order)do if p[k] and p[k]~=0 then local money=k=='debt' or k=='shop_price' or k=='shop_nonlegend_price';unique(passive_names[k],p[k],money and 'money' or 'attention',money and '$' or '+')end end end
  end
  for _,p in ipairs(m.progress or {})do
   local k,step=p[1],p[2];local label=(progress_names[def.id] or {})[k] or 'Progreso'
   progress(rows,label,s[k] or 0,step,def.id=='borra_servilius' and 'once' or stocks[def.id] and 'stock' or nil)
  end
  for _,p in ipairs(m.maps or {})do
   local field,step=p[1],p[2];if def.id=="antonio_angoulevent" then step=s.studio_step or step end;local a=s[field] or {};local parts={};
   -- All 13 ranks, including zeros, are visible; compact rows keep the description manageable.
   for k=2,14 do local n=a[tostring(k)] or a[k] or 0;if type(n)=='number'then local curr=rank_mode_once[def.id] and math.min(n,step) or n%step;parts[#parts+1]=(rank_names[k] or tostring(k))..':'..fmt(curr)..'/'..step end end
   for i=1,#parts,4 do local t={};for j=i,math.min(i+3,#parts)do t[#t+1]=parts[j]end;rows[#rows+1]={label=i==1 and 'Por rango' or '',value=table.concat(t,'  '),colour='attention'}end
  end
  for _,f in ipairs(m.fields or {})do
   local k,label=f[1],field_label(def.id,f[1],f[2]);if not (suppress[def.id] or {})[k] and not (k=='limit' and seen['Límite de deuda aportado']) and s[k]~=nil then
    local col=label:find('Fichas') and 'chips' or label:find('Multi') and 'mult' or (label:find('Dinero') or label:find('deuda')) and 'money' or 'attention'
    local prefix=label:find('Factor') and 'X' or col=='money' and '$' or '';unique(label,s[k],col,prefix)
   end
  end
  if type(s.credits)=='table' then local by={};for _,v in ipairs(s.credits)do local k=({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[v] or tonumber(v) or 0;by[k]=(by[k] or 0)+1 end;local labels={[1]='C',[2]='PC',[3]='R',[4]='L',[0]='Otra'};local a={};for _,k in ipairs({1,2,3,4,0})do if by[k] then a[#a+1]=labels[k]..': '..by[k]end end;unique('Cargas de rareza',#a>0 and table.concat(a,' · ') or '0','attention')end
  if #rows==0 and latest[card] then
   local last=latest[card];for _,v in ipairs({{'chips','Fichas','chips','+'},{'mult','Multi','mult','+'},{'xmult','XMulti','mult','X'},{'repetitions','Reactivaciones','attention',''}})do if last[v[1]]~=nil then unique('Último '..v[2],last[v[1]],v[3],v[4])end end
  end
  return rows
 end
 function M.panel(def,card)
  if not (G and G.UIT and G.C and G.C.UI) then return nil end
  local ok,rows=pcall(M.rows,def,card);if not ok or #rows==0 then return nil end
  local col={chips=G.C.CHIPS or G.C.BLUE,mult=G.C.MULT or G.C.RED,money=G.C.MONEY or G.C.GOLD,attention=G.C.ORANGE or G.C.GOLD}
  local nodes={};local dark=G.C.UI.TEXT_DARK or G.C.BLACK
  local function tx(s,colour,scale)return {n=G.UIT.T,config={text=s,colour=colour or dark,scale=scale or .25,shadow=false}}end
  nodes[1]={n=G.UIT.R,config={align='cm',padding=.015},nodes={tx(card and card.jfus_preview and 'ESTADO DE REFERENCIA' or 'ESTADO ACTUAL',dark,.26)}}
  for _,v in ipairs(rows)do nodes[#nodes+1]={n=G.UIT.R,config={align='cm',padding=.012},nodes={tx(v.label~='' and v.label..': ' or '',dark,.245),tx(v.value,col[v.colour] or dark,.245)}}end
  return {n=G.UIT.R,config={align='cm',padding=.035},nodes={{n=G.UIT.C,config={align='cm',padding=.045,r=.08,colour=G.C.CLEAR},nodes=nodes}}}
 end
 return M
end
