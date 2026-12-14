-- Follow-up reworks. Scale per-instance numeric configuration, never center tables.
return function(H,D,defs)
 local M={}
 local function field(k,label,d,min,max,int)return {id=k,key='rw715_'..k,label=label,default=d,min=min,max=max,integer=int==true}end
 local function val(s,k,d)return s['rw715_'..k]~=nil and s['rw715_'..k] or d end
 local function fmt(v)if type(v)=='number' and v%1~=0 then return (string.format('%.6f',v):gsub('0+$',''):gsub('%.$',''):gsub('%.',','))end;return v end
 local function add(id,name,fields,lines,calc,score,live)
  local s={};for _,f in ipairs(fields)do s[f.key]=f.default end
  if live then fields[#fields+1]={id='current',label='XMulti actual (dinámico)'}end
  defs[id]={name=name,state=s,desc=lines,calculate=calc or function()end,copy_score=score,studio_fields=fields,studio_revision='rw071.5',vars=function(state)local a={};for i,f in ipairs(fields)do if f.key then a[i]=fmt(state[f.key]~=nil and state[f.key]or f.default)end end;if live then a[#fields]=fmt(live(state))end;return a end}
 end
 local function clean(c)return H.clean_event(c) and not c.jfus_rw_discard_replay end
 local blocked={id=true,ID=true,rarity=true,order=true,atlas=true,pos=true,soul_pos=true,card_limit=true,extra_slots_used=true,extra_value=true,cost=true,sell_cost=true,price=true,discovered=true,unlocked=true,level=true,hand_type=true}
 local counts={max_highlighted=true,min_highlighted=true,mod_conv=true,remove_card=true,remove_cards=true,create_cards=true,cards=true,choose=true,repetitions=true,retriggers=true,trigger_count=true,triggers=true,hands=true,discards=true,hand_size=true,joker_slots=true,consumeable_slots=true,card_count=true}
 local function numeric(n,f,k)
  local v=n*f;if v~=v or math.abs(v)==math.huge then return n end
  if counts[k]and n%1==0 then return math.floor(v+.5) end;return v
 end
 -- Detach branches by copy-on-write. Only numeric leaves declared by the card's
 -- center config and present in its runtime ability are changed. Do not invent
 -- values for hard-coded effects or modify shared prototypes, RNG/IDs, or save fields.
 local function scaled(schema,target,f,active)
  if type(schema)~='table'or type(target)~='table'or active[schema] then return target end
  active[schema]=true;local out={};for k,v in pairs(target)do out[k]=v end
  for k,v in pairs(schema)do if type(k)=='string'and not blocked[k]and not k:match('^jfus_')and not k:match('^jest_')then
   if type(v)=='number'and type(target[k])=='number'then out[k]=numeric(target[k],f,k)
   elseif type(v)=='table'and type(target[k])=='table'then out[k]=scaled(v,target[k],f,active)end
  end end
  active[schema]=nil;local mt=getmetatable(target);if type(mt)=='table'then setmetatable(out,mt)end;return out
 end
 local base_planets={c_mercury=true,c_venus=true,c_earth=true,c_mars=true,c_jupiter=true,c_saturn=true,c_uranus=true,c_neptune=true,c_pluto=true,c_planet_x=true,c_ceres=true,c_eris=true}
 local function boost(p,f)
  local d=H.center(p);local a=p and p.ability;if not(d and type(a)=='table'and type(d.config)=='table')then return false end
  if d.jfus_divine then return false end -- never scale other Divine counters/review state
  local new=scaled(d.config,a,f,{})
  if d.consumeable and type(a.consumeable)=='table'then new.consumeable=scaled(d.config,a.consumeable,f,{})end
  -- Base planets implement the level increment in use(), not in numeric config.
  if d.set=='Planet'and base_planets[d.key]and type(d.config.hand_type)=='string'then new.jfus_rw715_planet_factor=(a.jfus_rw715_planet_factor or 1)*f end
  p.ability=new;return true
 end
 M.boost=boost
 local function negative_copy(s)
  local source=H.pick(H.cards(G.consumeables,function(p)return H.consumable_key(p)~=nil end),1,'rw715_perkeo')[1]
  if not source or type(copy_card)~='function'then return end
  local factor=val(s,'factor',2)
  H.defer(function()
   if not G.consumeables or not H.live(source)then return end
   local p=copy_card(source,nil,nil,nil,false);if not p then return end
   p.getting_sliced=nil;p.removed=nil;if type(p.ability)~='table'then return end
   local ability={};for k,x in pairs(p.ability)do ability[k]=x end;p.ability=ability
   boost(p,factor);p.ability.jfus_rw715_shop_price=nil;p.ability.jfus_rw715_shop_done=nil;p:set_edition({negative=true},true,true);if not H.is_negative(p) then p:set_edition('e_negative',true,true)end;assert(H.is_negative(p),'La copia del consumible no recibió Negativo');p:add_to_deck();G.consumeables:emplace(p);if p.start_materialize then p:start_materialize()end
  end)
 end
 add('perkeo_dongtong','Alquimia descontrolada',{field('factor','Factor de estadísticas del consumible',2,1,100,false)},
  {'Al salir de la Tienda, crea una copia {C:dark_edition}Negativa{}','de un consumible aleatorio que poseas','con {C:attention}X#1#{} sus valores numéricos.','','Al entrar en la Tienda, destruye un','Comodín {C:dark_edition}Negativo{} aleatorio.'},function(s,c)
   if not clean(c)then return end
   if c.ending_shop then negative_copy(s)
   elseif c.starting_shop then local p=H.pick(H.cards(G.jokers,function(j)return H.active(j)and H.is_negative(j)and not j.jfus_destroy_pending and not(j.ability and(j.ability.eternal or j.ability.jfus_lineage_anchor))and not(SMODS.is_eternal and SMODS.is_eternal(j,{destroying_cards=true}))end),1,'rw715_sacrifice')[1];if p then H.destroy({p})end end
  end)
 add('dongtong_archy','Architong',{field('stats','Factor de estadísticas de cartas de Tienda',2.5,1,100,false),field('price','Factor de precio',2,1,20,false),field('pack','Factor de cartas y elecciones de Paquete',2,1,10,true)},
  {'Las cartas iniciales y Paquetes de la','Tienda cuestan {C:money}X#2#{} su precio.','','Las cartas tienen {C:attention}X#1#{} sus estadísticas.','Los Paquetes tienen {C:attention}X#3#{} sus cartas','y elecciones.'})
 local function shop_factors()
  local stats,price,pack=1,1,1
  for _,j in ipairs(H.cards(G and G.jokers,H.active))do if (H.center(j)or {}).key=='j_jfus_div_dongtong_archy'then local s=j.ability.extra or {};stats=stats*val(s,'stats',2.5);price=price*val(s,'price',2);pack=pack*val(s,'pack',2)end end
  return stats,price,pack
 end
 local function shop(p,area)
  if not(G and G.GAME and p and p.ability and H.live(p))then return end
  local a=p.ability;local d=H.center(p)or {};if a.jfus_rw715_shop_done or d.set=='Voucher'then return end
  local ispack=G.shop_booster and area==G.shop_booster and d.set=='Booster'
  local iscard=G.shop_jokers and area==G.shop_jokers and not G.GAME.jfus_rw_rerolled and (d.set=='Joker' or d.consumeable or d.set=='Default'or d.set=='Enhanced')
  if not(ispack or iscard)then return end
  local stats,price,pack=shop_factors();if stats==1 and price==1 and pack==1 then return end
  if ispack then
   local size,choose=a.extra,a.choose;if type(size)~='number'then size=(d.config or {}).extra end;if type(choose)~='number'then choose=(d.config or {}).choose end;if type(size)=='number'and type(choose)=='number'then a.extra=math.max(1,math.floor(size*pack+.5));a.choose=math.min(a.extra,math.max(1,math.floor(choose*pack+.5)))end
  else boost(p,stats);a=p.ability end
  a.jfus_rw715_shop_done=true;a.jfus_rw715_shop_price=price;if p.set_cost then p:set_cost()end
 end
 M.shop=shop
 local function gold(k)local t=(G.P_TAGS or {})[k];return t and t.config and t.config.aij and t.config.aij.upgrade end
 add('pablillos_pablillos','Pablillos²',{field('tags','Etiquetas adicionales por salto',2,0,20,true)},
  {'Las Etiquetas compatibles se convierten','en su equivalente {C:money}Dorado{}.','','Al omitir una Ciega, obtén','{C:attention}#1# Etiquetas{} estándar aleatorias adicionales.'},function(s,c)
   if clean(c)and c.skip_blind then H.random_tags(val(s,'tags',2),'rw715_tags','jfus_rw715_tag')end
  end)
 -- User clarification interpreted as +0.15 per $15 of each source, independently.
 local function peng(s)
  local wealth=0;for _,j in ipairs(H.cards(G and G.jokers))do if type(j.sell_cost)=='number'then wealth=wealth+math.max(0,j.sell_cost)end end
  local cash=math.max(0,tonumber(G and G.GAME and G.GAME.dollars)or 0)
  return val(s,'base',1.5)+val(s,'gain',.15)*(math.floor(wealth/val(s,'sellstep',15))+math.floor(cash/val(s,'cashstep',15)))
 end
 local function peng_score(s,c)if H.held(c)then return {xmult=peng(s)}end end
 add('pengelding_pengelding','Pengelding²',{field('base','XMulti inicial por carta retenida',1.5,1,100,false),field('gain','Aumento al XMulti por tramo',.15,0,100,false),field('sellstep','Valor de venta por tramo',15,1,1000000,true),field('cashstep','Dinero disponible por tramo',15,1,1000000,true)},
  {'Cada carta en mano otorga {X:mult,C:white}X#5#{} Multi.','(Inicialmente {X:mult,C:white}X#1#{})','','Aumenta {X:mult,C:white}#2#{} por cada {C:money}$#3#{} de valor de venta','total de tus Comodines y por cada {C:money}$#4#{}','que tengas.'},peng_score,peng_score,peng)
 for _,id in ipairs({'perkeo_dongtong','dongtong_archy'})do local d=assert(D.by_key['j_jfus_div_'..id]);d.dong_spec=nil;d.dong_family=nil;d.dong_partner=nil;d.dong_text=nil;d.dong_copy=nil end
 function M.install()
  if M.installed then return end;M.installed=true
  if Card and Card.set_cost then local old=Card.set_cost;Card.set_cost=function(self,...)
   local r=old(self,...);local a=self.ability or {};if G and ((G.shop_jokers and self.area==G.shop_jokers)or(G.shop_booster and self.area==G.shop_booster))and type(a.jfus_rw715_shop_price)=='number'and type(self.cost)=='number'then self.cost=math.floor(self.cost*a.jfus_rw715_shop_price+.5)end;return r
  end end
  if CardArea and CardArea.emplace then local old=CardArea.emplace;CardArea.emplace=function(self,p,...)local r=old(self,p,...);shop(p,self);return r end end
  if type(level_up_hand)=='function'then local old=level_up_hand;level_up_hand=function(card,hand,instant,n,...)
   local f=card and card.ability and card.ability.jfus_rw715_planet_factor;if type(f)=='number'and H.is_planet(card)then n=math.floor((n or 1)*f+.5)end;return old(card,hand,instant,n,...)
  end end
 end
 return M
end
