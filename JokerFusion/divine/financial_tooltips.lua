-- Read-only live financial previews. Reuse the same units and arithmetic as the recipes.
return function(H)
 local M={}
 local function debt()return math.max(0,-(G and G.GAME and G.GAME.dollars or 0))end
 local function sale()local n=0;for _,v in ipairs(H.cards(G and G.jokers))do n=n+(v.sell_cost or 0)end;return n end
 local function u(n,d)return math.floor(n/d)end
 local function pos(card)local a=G and G.jokers and G.jokers.cards or {};for i,v in ipairs(a)do if v==card then return i,#a end end;return 1,1 end
 local function vouchers()local n=0;for _,v in pairs(G and G.GAME and G.GAME.used_vouchers or {})do if v then n=n+1 end end;return n end
 local function row(t,k,v,col,pre) t[#t+1]={label=k,value=v,colour=col or 'attention',prefix=pre} end
 function M.rows(def,s,c)
  local r={};local d=debt();local n=u(d,50);local i,j=pos(c);local id=def.id
  local function a(k,v)row(r,k,v)end
  local function x(k,v)row(r,k,v,'mult','X')end
  local function ch(k,v)row(r,k,v,'chips','+')end
  local function m(k,v)row(r,k,v,'mult','+')end
  local function money(k,v)row(r,k,v,'money','$')end
  if id=='bogdonoff_pompey' then local f=1.5+.25*n;x('XMulti por comodín',f);x('XMulti combinado',H.times(1,f,j-i+1))
  elseif id=='perkeo_bogdonoff' then local copies=#H.cards(G and G.consumeables,function(v)return H.consumable_key(v) end)>0 and u(d,50) or 0;a('Copias al salir',copies);money('Deuda cancelada',10*copies)
  elseif id=='bogdonoff_bozo' then a('Comodines por jefe',math.min(10,u(d,50)))
  elseif id=='bogdonoff_tarlton' then a('Porcentaje actual',100+25*n)
  elseif id=='biancolleli_bogdonoff' then a('Aumento por $50',(s.x or 100));money('Pago sin deuda',20+5*(s.bosses or 0))
  elseif id=='bogdonoff_pengelding' then x('XMulti por carta',1+.25*(u(sale(),10)+n))
  elseif id=='bogdonoff_killigrew' then x('XMulti por vale',2+.1*n)
  elseif id=='bizco_bogdonoff' then x('XMulti por carta',1.5+.25*n)
  elseif id=='triboulet_bogdonoff' then x('XMulti por figura',2+.5*n)
  elseif id=='antonio_bogdonoff' then m('Multi por rango',1+n)
  elseif id=='dongfang_bogdonoff' then a('Niveles adicionales',n);money('Deuda cancelada',math.min(d,5*n))
  elseif id=='bogdonoff_borra' then m('Multi por acción',1+n)
  elseif id=='bogdonoff_cairoli' then a('Aumento al omitir',n)
  elseif id=='bogdonoff_colquhoun' then money('Pago por carta',(s.x or 1)+u(d,50))
  elseif id=='bogdonoff_dacosta' then ch('Fichas con vecino',i>1 and (100+50*(s.n or 0))*n or 0);x('XMulti con vecino',i<j and H.times(1,1.5+.1*(s.n or 0),n) or 1)
  elseif id=='bogdonoff_dicky' then ch('Fichas por carta',10*n);m('Multi por carta',2*n)
  elseif id=='bogdonoff_hardy' then ch('Fichas por carta',5*n);m('Multi por carta',n)
  elseif id=='bogdonoff_marceau' then m('Multi por descarte',10+5*n)
  elseif id=='bogdonoff_melpomene' then a('Porcentaje de mano',100+50*n)
  elseif id=='bogdonoff_pablillos' then a('Etiquetas por salto',math.max(1,math.min(20,n)))
  elseif id=='bogdonoff_saluto' then a('Opciones legendarias actuales',d>=25 and math.min(5,u(d,50)) or 0)
  elseif id=='bogdonoff_servilius' then a('Etiquetas por victoria',math.min(20,2+u(d,50)))
  elseif id=='bogdonoff_sommers' then a('Niveles por mano',1+u(d,50))
  elseif id=='bogdonoff_thalia' then a('Reactivaciones por descarte',math.min(10,u(d,50)))
  elseif id=='bogdonoff_bebe' then a('Manos extra por deuda',math.min(20,u(d,50)))
  elseif id=='bogdonoff_lavatch' then a('Aumento por anotación',.05*n)
  elseif id=='bogdonoff_martellino' then a('Cargas por mano',d>=100 and 3 or d>=50 and 1 or 0)
  elseif id=='bogdonoff_nai_teh' then a('Tamaño por victoria',u(d,50));money('Límite por victoria',10*u(d,50))
  elseif id=='bogdonoff_thomazina' then ch('Fichas acumuladas',s.x or 10);a('Fichas por rango',n)
  elseif id=='bogdonoff_touchstone' then ch('Fichas por carta',25*n);m('Multi por carta',5*n)
  elseif id=='bogdonoff_zerco' then a('Reactivaciones permanentes',math.min(10,u(d,50)))
  elseif id=='bogdonoff_archy' then money('Pago al salir',d>0 and math.floor(d*math.min(.5,.25+.05*(s.n or 0))+1e-9) or 30+10*(s.n or 0))
  elseif id=='bogdonoff_bluet' then a('Espectrales por ciega',math.min(10,u(d,50)))
  elseif id=='bogdonoff_dor' then row(r,'Exponente última mano',(s.x or 1.3)+.05*n,'mult','^')
  elseif id=='bogdonoff_eulenspiegel' then a('Reducción por jefe',100*(1-.95^u(d,50)))
  elseif id=='bogdonoff_fantasio' then x('XMulti por palo',2+.1*n)
  elseif id=='bogdonoff_komar' then a('Porcentaje de fichas',200+100*u(d,50))
  elseif id=='bogdonoff_nedda' then x('XMulti por Reina',3+.5*n)
  elseif id=='bogdonoff_nichola' then ch('Fichas por Reina',10*n);m('Multi por Reina',2*n)
  elseif id=='bogdonoff_pellesini' then a('Cargas a gastar',math.min(10,u(d,50),#(s.credits or {})))
  elseif id=='bogdonoff_pipine' then a('Descartes por deuda',math.min(20,u(d,50)))
  elseif id=='bogdonoff_silvio' then a('Reactivaciones por Reina',1+u(d,50))
  elseif id=='bogdonoff_taillefer' then a('Aumento por mano',.5+.25*n)
  elseif id=='bogdonoff_talhak' then a('Espectrales por jefe',math.min(10,u(d,50)))
  elseif id=='bogdonoff_toto' then a('Copias por etiqueta',math.min(20,2+u(d,50)))
  elseif id=='bogdonoff_you_zhan' then local f=(s.x or 2)+.25*n;x('XMulti por comodín',f);x('XMulti combinado',H.times(1,f,#H.cards(G and G.jokers,function(v)return not v.edition end)))
  end
  return r
 end
 M.debt=debt;M.sale=sale
 return M
end
