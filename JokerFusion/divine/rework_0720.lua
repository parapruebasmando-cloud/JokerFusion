-- Studio export 8. Physical progress lives on the Joker, never on a shared center.
return function(H,D,defs,text)
 local M={}
 local labels={boost='Aumento actual',take='Elecciones',offer='Opciones',saved='Cartas registradas',need='Anotaciones necesarias',progress='Progreso',draws='Robadas por palo',ready='Manos disponibles',shadows='Sombras por palo',extraSize='Bonificación de tamaño',jars='Frascos llenos',nextRank='Próximo rango',marks='Rangos marcados',minimum='Cartas necesarias',currentX='XMulti actual',currentE='Exponente actual',stored='Reactivaciones guardadas',rarity='Rareza ofrecida',bank='Reserva',xmult='XMulti',mult='Multi',chips='Fichas',emult='Exponente',gain='Incremento',levels='Niveles',hands='Manos',loss='Reducción',discards='Descartes',joker_slots='Espacios',hand_size='Tamaño de mano',credit='Crédito',price='Valor de venta',cash='Dinero',step='Requisito',pct='Porcentaje',bonus='XMulti mejorado',power='Exponente final',factor='Factor',repetitions='Reactivaciones',extra='Reactivaciones de Jota'}
 local function round()return G.GAME.current_round or {} end
 local function first()return (round().hands_played or 0)==0 end
 local function last()return round().hands_left==0 end
 local function fmt(n)
  if type(n)=='number' and math.abs(n)<1e9 then return (string.format('%.6f',n):gsub('0+$',''):gsub('%.$',''):gsub('%.',',')) end
  return type(number_format)=='function' and number_format(n) or tostring(n)
 end
 local function display(s,k,p,v)
  if k=='need' then return (s.need or 3) end
  if k=='take' or k=='offer' then return (s.packs or 0)+(k=='take' and 1 or 3) end
  if k=='rarity' then return ({'Común','Inusual','Raro'})[1+(s.packs or 0)] end
  if k=='currentX' then return fmt(D.dong.amount(v,nil,'xmult',(s.base or (p.isBoss and 1 or 2))+(s.bonus or 0))) end
  if k=='currentE' then return fmt(D.dong.amount(v,nil,'emult',s.power or 1)) end
  if k=='minimum' then return s.minimum or 4 end
  if k=='nextRank' then return s.nextRank or 2 end
  if k=='shadows' or k=='draws' then
   local t=s[k] or {};return table.concat({t.Hearts or 0,t.Diamonds or 0,t.Clubs or 0,t.Spades or 0},'/')
  end
  if k=='marks' or k=='ready' then
   local t={}
   for r,d in pairs(s[k] or {})do if d~=false then
    local name=tostring(r)
    if k=='ready' and type(localize)=='function' then local ok,t=pcall(localize,r,'poker_hands');if ok and type(t)=='string'then name=t end end
    t[#t+1]=name
   end end
   table.sort(t);if k=='ready' and #t>2 then return t[1]..' y '..(#t-1)..' más' end;return #t>0 and table.concat(t,', ') or 'Sin marcas'
  end
  if k=='jars' then local n=0;for _ in pairs(s.jars or {})do n=n+1 end;return n end
  return fmt(s[k] or 0)
 end
 local function clean(c)return H.clean_event(c) and not c.jfus_rw_discard_replay and not c.jfus_dong_replay and not c.aij_retriggered_consumable end
 local function add(i,action,score,passive)
  local id,name,source=(table.unpack or unpack)(text[i])
  local fields,defaults,lines={}, {}, {}
  local body=source:gsub('%[([%w_]+)=?([%d.]*)%]',function(k,value)
   local n=tonumber(value)
   local f={id=k,label=labels[k] or k,default=n}
   if n then
    f.key='rw720_'..k;defaults[f.key]=n
    f.min=(k=='step' or k=='xmult' or k=='emult' or k=='power') and 1 or 0
    f.max=(k=='emult' or k=='power') and 10 or k=='chips' and 100000 or 100
    f.integer=not (k=='gain' or k=='xmult' or k=='bonus' or k=='power' or k=='emult' or (k=='loss' and i==48))
   end
   fields[#fields+1]=f;return '#'..#fields..'#'
  end)
  for line in body:gmatch('[^|]+')do if #lines>0 then lines[#lines+1]='' end;lines[#lines+1]=line end
  local function params(a)
   local p={isBoss=i==40}
   for _,f in ipairs(fields)do if f.key then p[f.id]=a[f.key] or f.default end end
   return p
  end
  defs[id]={name=name,state=defaults,desc=lines,studio_fields=fields,studio_revision='rw072.0',
   vars=function(a,v)
    local p,s,out=params(a),a.rw720 or {},{}
    for n,f in ipairs(fields)do
     if f.key then
      local k=f.id
      local field=({bonus='xmult',power='emult',extra='repetitions',credit='debt',cash='dollars',gain='permanent'})[k] or k
      local raw=k=='step' or k=='loss' or k=='price' or k=='factor' or k=='pct'
      out[n]=fmt(raw and p[k] or D.dong.amount(v,nil,field,p[k]))
     else out[n]=display(s,f.id,p,v) end
    end
    return out
   end,
   calculate=function(a,c,v)
    a.rw720=a.rw720 or {};local s,p=a.rw720,params(a)
    if action and clean(c) then
     if c.setting_blind then s.finished=nil end
     if H.round_end(c) and not c.jfus719_sim then
      if s.finished or c.skip_blind then return end
      s.finished=true
     end
     local r=action(s,c,p,v);if r then return r end
    end
    if score then return score(s,c,p,v) end
   end,
   copy_score=score and function(a,c,v)return score(a.rw720 or {},c,params(a),v)end,
   passive=passive and function(a,v)a.rw720=a.rw720 or {};return passive(a.rw720,params(a),v)end}
 end
 local function rank(v)if v and not H.stone(v) then return H.rank(v) end end
 local function suit(v)if v and v.base and not H.stone(v) then return v.base.suit end end
 local function num(v)local n=rank(v);return n and n>=2 and n<=10 end
 local function face(v)local n=rank(v);return n and n>=11 and n<=13 end
 local function cid(v)return tostring(v.playing_card or v.unique_val or v.sort_id or v)end
 local function count(t)local n=0;for _ in pairs(t or {})do n=n+1 end;return n end
 local function drawn(c)return c.pre_discard and not c.hook and c.full_hand and #c.full_hand>0 end
 local function keep(c)
  local excluded={};for _,v in ipairs(c.full_hand or {})do excluded[v]=true end
  return H.cards(G.hand,function(v)return not excluded[v]end)
 end
 local function removed(c)
  local t,seen={},{}
  if c.remove_playing_cards then for _,v in ipairs(c.removed or c.cards or {})do if not seen[v]then seen[v]=true;t[#t+1]=v end end end
  return t
 end
 local function change(v,key)
  if H.live(v) and v.set_ability and G.P_CENTERS[key]then v:set_ability(G.P_CENTERS[key],nil,true) end
 end
 local function played(c)return H.played(c) and c.other_card end
 local function rep(c)return c.repetition and c.cardarea==G.play and c.other_card and not c.other_card.debuff and not c.retrigger_joker end
 local function family(c)
  local a={}
  for _,v in ipairs(c.scoring_hand or {})do if not v.debuff and face(v) then a[rank(v)]=true end end
  return a
 end
 local function hand(c)return (G.GAME.hands or {})[c.scoring_name] or {} end
 local function before(c)return c.before and c.scoring_name end
 local function level(k,n,v)if n>0 and G.GAME.hands[k] then H.level(k,n,v) end end
 local function fraction(n,p)
  local x=n*p/100
  if type(x)=='number' then return math.floor(x) end
  if x.floor then return x:floor() end
  return x
 end
 local function addX(v,n)H.buff(v,'perma_x_mult',n)end
 local function reps(v,n)H.buff(v,'jfus_perma_reps',n)end
 local function pick(t,k)return H.pick(t,1,'rw720_'..k)[1]end
 local function queue(set,key,origin,data)
  return H.queue_negative_consumable(set,key,origin,nil,data)
 end
 local function consume(c)return c.using_consumeable and c.consumeable and H.center(c.consumeable) end
 local suits={'Hearts','Diamonds','Clubs','Spades'}
 local function make(base,key,area,edit)
  if not base or not area or not create_playing_card or not G.P_CENTERS[key]then return end
  local v=create_playing_card({front=base,center=G.P_CENTERS[key]},area,nil,true)
  if not v then return end
  if area==G.hand then v.ability.jfus_draw_epoch=H.round_epoch() end
  if edit then edit(v) end
  if playing_card_joker_effects then playing_card_joker_effects({v}) elseif SMODS.calculate_context then SMODS.calculate_context({playing_card_added=true,cards={v}}) end
  return v
 end
 local function queen(s,key,area,edit)
  local suitsDef=SMODS.Suits and SMODS.Suits[s]
  local prefix=suitsDef and suitsDef.card_key or s:sub(1,1)
  return make(G.P_CARDS and G.P_CARDS[prefix..'_Q'],key,area,edit)
 end
 local function base(v)return H.stone(v) and 50 or v.base and v.base.nominal or 0 end
 local function scoring(c)return H.cards(c.scoring_hand,function(v)return not v.debuff end)end
 local function deck()return H.cards(G.playing_cards)end
 local function set(v,k)if v and not v.edition and v.set_edition and k then v:set_edition(k,true,true) end end
 local function tags()return H.tag_keys(H.standard_tag)end
 local function choices(i,set,keys,n,neg)
  if #keys==0 then return end
  H.queue_choice(set,n or 1,neg,text[i][2])
  local q=G.GAME.jfus_choices;local e=q[#q];e.keys=keys;e.rw720=i;return e
 end
 add(1,function(s,c,p)
  if c.setting_blind or H.round_end(c) then s.boost=0
  elseif drawn(c) then s.boost=(s.boost or 0)+#c.full_hand*p.pct
  elseif c.after then s.boost=(s.boost or 0)/2 end
 end)
 add(2,function(s,c)
  if c.skipping_booster then s.packs=(s.packs or 0)+1 end
  if not c.skip_blind then return end
  local n=1+(s.packs or 0);local pool=tags();if #pool==0 then return end
  local keys={}
  while #keys<n+2 do for _,k in ipairs(H.pick(pool,n+2-#keys,'rw720_tags'))do keys[#keys+1]=k end end
  if choices(2,'Tag',keys,n)then s.packs=0 end
 end)
 add(3,function(s,c,p)
  if drawn(c)then
   s.saved=math.min(#c.full_hand,H.empty_slots());s.bank=0
   for i=1,s.saved do s.bank=s.bank+3*base(c.full_hand[i])end
  elseif c.joker_main and (s.saved or 0)>0 then
   local r={chips=s.bank,mult=s.saved*p.mult};s.saved=0;return r
  elseif H.round_end(c) or c.setting_blind then s.saved=0 end
 end)
 -- #4 retains the installed ability at the author's request.
 add(5,function(s,c,p)
  if drawn(c) and #c.full_hand==2 then
   local a,b=rank(c.full_hand[1]),rank(c.full_hand[2]);if not (a and b)then return end
   for _,v in ipairs(c.full_hand)do
    if a==b then reps(v,p.repetitions)
    else H.buff(v,'perma_mult',p.mult*((v.ability.jfus_perma_reps or 0)+(v.ability.perma_repetitions or 0)))end
   end
  end
 end)
 add(6,function(s,c)
  if c.setting_blind or H.round_end(c)then s.need=3;s.progress=0 end
  if drawn(c) and #c.full_hand==1 then change(c.full_hand[1],'m_stone')end
  if played(c) and H.stone(c.other_card)then
   s.progress=(s.progress or 0)+1
   if s.progress>=(s.need or 3) then H.adjust_round('discards',1);s.progress=0;s.need=(s.need or 3)+1 end
  end
 end,nil,function(s,p)return {discards=p.discards}end)
 add(7,function(s,c)
  if c.setting_blind then s.double={}end
  if drawn(c)then s.double=s.double or {};for _,v in ipairs(c.full_hand)do if num(v)then s.double[rank(v)]=true end end end
 end,function(s,c)
  local v=c.other_card;if H.held(c) and num(v) then return {chips=rank(v)*base(v)*((s.double or {})[rank(v)] and 2 or 1)}end
 end)
 add(8,function(s,c,p)
  if c.setting_blind then s.draws={}end
  if not(c.hand_drawn or c.first_hand_drawn or H.round_end(c)) then return end
  local t,unseen={},{};s.draws=t
  for _,v in ipairs(deck())do local k=suit(v);if k then
   if H.was_drawn(v) then t[k]=(t[k] or 0)+1 else unseen[k]=true end
  end end
  if H.round_end(c)then
   local m=math.huge;for k in pairs(unseen)do m=math.min(m,t[k] or 0)end
   for _,v in ipairs(deck())do if suit(v) and not H.was_drawn(v) and (t[suit(v)] or 0)==m then addX(v,p.gain)end end
  end
 end)
 add(9,function(s,c,p)
  if c.setting_blind then s.pot=nil end
  if c.before then s.paid=0 end
  if played(c)then s.paid=(s.paid or 0)+(c.other_card.ability.rw720_chips or 0)end
  if c.after then local n=(hand_chips or 0)-(s.paid or 0);s.pot=n>0 and n or nil end
  if drawn(c) and s.pot then
   local n=fraction(s.pot,p.pct/#c.full_hand);s.pot=nil
   for _,v in ipairs(c.full_hand)do local a=v.ability;local old=a.perma_bonus or 0
    H.buff(v,'perma_bonus',n);a.rw720_chips=(a.rw720_chips or 0)+((a.perma_bonus or 0)-old)
   end
  end
 end)
 add(10,function(s,c)
  if c.setting_blind then s.ready={} end
  s.ready=s.ready or {}
  if drawn(c)then
   local k=G.FUNCS and G.FUNCS.get_poker_hand_info and G.FUNCS.get_poker_hand_info(c.full_hand) or c.scoring_name
   if k and s.ready[k]==nil then s.ready[k]=true end
  elseif before(c) and s.ready[c.scoring_name]then s.ready[c.scoring_name]=false;H.adjust_round('hands',1)end
 end,nil,function(s,p)return {hands=p.hands}end)
 local function favorite()
  local best,t=0,{}
  for k,h in pairs(G.GAME.hands)do if (h.played or 0)>0 then
   if h.played>best then best=h.played;t={} end
   if h.played==best then t[#t+1]=k end
  end end
  table.sort(t);return pick(t,'favorite')
 end
 add(11,function(s,c,p,v)
  s.last=s.last or {}
  if face(played(c)) and c.scoring_name then s.last[cid(c.other_card)]=c.scoring_name end
  for _,q in ipairs(removed(c))do if face(q) then
   local k=s.last[cid(q)];level(k or favorite(),k and p.levels or 1,v);s.last[cid(q)]=nil
  end end
 end)
 add(12,function(s,c,p)
  s.shadows=s.shadows or {};local t=s.shadows
  for _,v in ipairs(removed(c))do local k=suit(v);if face(v) and k then t[k]=(t[k] or 0)+1 end end
  if c.after then for _,v in ipairs(scoring(c))do local k=suit(v)
   if not v.edition and (t[k] or 0)>0 then set(v,'e_negative');if v.edition then reps(v,p.repetitions);t[k]=t[k]-1 end end
  end end
 end)
 add(13,function(s,c,p)
  for _,v in ipairs(removed(c))do if face(v)then for _,q in ipairs(deck())do if rank(q)==rank(v)-9 then addX(q,p.gain)end end end end
 end,function(s,c,p)if num(played(c)) and rank(c.other_card)<=4 then return {chips=p.chips}end end)
 local function edition(v)return v.edition and (v.edition.key or v.edition.type and 'e_'..v.edition.type or v.edition.negative and 'e_negative')end
 add(14,function(s,c)
  local dead={};for _,v in ipairs(removed(c))do dead[v]=true end
  for _,v in ipairs(removed(c))do if face(v)then
   local pool=H.cards(G.playing_cards,function(q)return not dead[q] and not q.edition and rank(q)==rank(v)end)
   if edition(v)then for _,q in ipairs(pool)do set(q,edition(v))end
   else set(pick(pool,'silver'),G.P_CENTERS.e_aij_silver and 'e_aij_silver' or 'e_foil')end
  end end
 end)
 add(15,function(s,c,p)
  for _,v in ipairs(removed(c))do if rank(v)==13 then for _,q in ipairs(deck())do
   if rank(q)==12 and suit(q)==suit(v)then q.ability.rw720_crown=(q.ability.rw720_crown or 0)+p.gain end
  end end end
 end,function(s,c,p)if H.held(c) and rank(c.other_card)==12 then return {xmult=p.xmult+(c.other_card.ability.rw720_crown or 0)}end end)
 add(16,function(s,c)
  if c.before then s.pot=0 end
  local v=played(c)
  if num(v)then s.pot=(s.pot or 0)+rank(v)
  elseif (rank(v)==12 or rank(v)==13) and (s.pot or 0)>0 then local n=s.pot;s.pot=0;return {mult=3*n}end
 end)
 local paid=setmetatable({},{__mode='k'})
 add(17,function(s,c,p,v)
  if c.setting_blind then s.prev={} end
  if c.before then paid[v]=0 end
  if c.after then s.prev=family(c);local n=(hand_chips or 0)-(paid[v] or 0);s.chips=n>0 and n or 0 end
 end,function(s,c,p,v)
  local r=rank(played(c))
  if r==12 and (s.prev or {})[13]then local n=fraction(s.chips or 0,p.pct);paid[v]=(paid[v] or 0)+D.dong.amount(v,c,'chips',n);return {chips=n}end
  if r==13 and (s.prev or {})[12]then return {xmult=p.xmult}end
 end)
 add(18,nil,function(s,c)
  local v=played(c);local r=rank(v);if r~=12 and r~=13 then return end
  local n,right=0,false;for _,q in ipairs(scoring(c))do
   if q==v then right=true elseif right==(r==12) then n=n+base(q)end
  end;return {chips=4*n}
 end)
 add(19,function(s,c,p)
  local v=played(c);if not v or not H.stone(v)then return end
  local k=v.base.id or v.base.value
  for _,q in ipairs(deck())do if q==v or k and (q.base.id or q.base.value)==k then H.buff(q,'perma_bonus',p.chips)end end
 end)
 add(20,function(s,c)
  if not c.after then return end
  local t={}
  for _,v in ipairs(scoring(c))do local k,e=suit(v),edition(v)
   if k and e then
    t[k]=t[k] or {first=e,seen={}};local x=t[k];x.seen[e]=true
    if count(x.seen)>=3 and not x.done then
     for _,q in ipairs(keep(c))do if suit(q)==k and not q.edition then set(q,x.first);break end end;x.done=true
    end
   end
  end
 end)
 local function size(s,p)return {hand_size=p.hand_size+(s.extraSize or 0)}end
 add(21,nil,function(s,c,p)
  if not c.joker_main then return end
  local t={};for _,v in ipairs(keep(c))do if suit(v)then t[suit(v)]=true end end
  for _,v in ipairs(scoring(c))do if suit(v)then t[suit(v)]=nil end end
  if next(t)then return {xmult=H.times(1,p.xmult,count(t))}end
 end,size)
 add(22,function(s,c,p,v)
  s.stash=s.stash or {}
  if c.before then s.paid=0 end
  if played(c) then local k=cid(c.other_card);local n=s.stash[k]
   if n then s.stash[k]=nil;s.paid=(s.paid or 0)+D.dong.amount(v,c,'chips',n);return {chips=n} end
  elseif c.after then local q=keep(c)[1];local n=(hand_chips or 0)-(s.paid or 0)
   if q and n>0 then local k=cid(q);s.stash[k]=(s.stash[k] or 0)+fraction(n,p.pct)end
  end
 end)
 local nextSuit={Hearts='Spades',Spades='Diamonds',Diamonds='Clubs',Clubs='Hearts'}
 add(23,nil,function(s,c)
  local k=nextSuit[suit(played(c))];if not k then return end
  local n=0;for _,q in ipairs(keep(c))do if suit(q)==k then n=n+base(q)end end
  if n>0 then return {chips=n*3}end
 end)
 add(24,function(s,c)
  if not c.after then return end
  local min,f
  for _,q in ipairs(scoring(c))do if num(q) and (not min or rank(q)<rank(min))then min=q end;if face(q)then f=true end end
  if min then H.buff(min,'perma_mult',hand(c).mult or 0);if f then H.buff(min,'perma_bonus',hand(c).chips or 0)end end
 end)
 add(25,function(s,c)
  if H.round_end(c)then s.extraSize=0;for _,q in ipairs(keep(c))do if rank(q)==12 then s.extraSize=s.extraSize+(q.seal and 2 or 1)end end end
 end,nil,size)
 add(26,nil,function(s,c)
  if not rep(c) or rank(c.other_card)~=13 then return end
  for _,v in ipairs(scoring(c))do if rank(v)==13 then if v~=c.other_card then return end;break end end
  local n,inside,total=0,false,0
  for _,v in ipairs(keep(c))do if rank(v)==12 then inside=true;total=n elseif inside then n=n+1 end end
  if total>0 then return {repetitions=total}end
 end,size)
 local function jump(c)
  local prev
  for _,v in ipairs(scoring(c))do if num(v)then
   if v==c.other_card then return prev and rank(v)-prev end;prev=rank(v)
  end end
 end
 add(27,function(s,c,p)
  if c.before then s.seen={}end
  if played(c) and jump(c)==-2 then
   local k=cid(c.other_card);s.seen=s.seen or {};if not s.seen[k]then H.buff(c.other_card,'perma_bonus',p.chips);s.seen[k]=true end
  end
 end,function(s,c,p)if rep(c) and jump(c)==2 then return {repetitions=p.repetitions}end end)
 add(28,nil,function(s,c)
  if not c.joker_main then return end
  local t={};for _,q in ipairs(scoring(c))do local d=H.center(q);if d and d.key~='c_base' and (d.set=='Enhanced' or H.stone(q))then t[d.key]=0 end end
  for _,q in ipairs(deck())do local k=(H.center(q) or {}).key;if t[k]then t[k]=math.max(t[k],base(q))end end
  local n=0;for _,x in pairs(t)do n=n+x end;if n>0 then return {chips=n*10}end
 end)
 local function wood()
  for _,k in ipairs({'m_aij_wooden','m_aij_wood','m_wooden','m_wood'})do if G.P_CENTERS[k]then return k end end
  for _,v in ipairs(G.P_CENTER_POOLS.Enhanced or {})do if v.key:find('wood') then return v.key end end
  return 'm_steel'
 end
 add(29,function(s,c,p)
  if H.round_end(c)then s.previous=round().hands_played end
  if c.first_hand_drawn and (s.previous or 0)>0 then
   local n=s.previous;s.previous=nil
   queen(pick(suits,'queen'),n==1 and 'm_glass' or wood(),G.hand,function(v)
    if n==1 then v:set_seal('Red',true,true)else H.buff(v,'perma_bonus',p.chips*n)end
   end)
  end
 end)
 add(30,function(s,c)
  if c.after then for _,v in ipairs(scoring(c))do if rank(v)==13 and not v.edition then
   for _,q in ipairs(keep(c))do if rank(q)==12 and H.is_negative(q)then
    set(v,'e_negative');if not q.seal then q:set_seal('Red',true,true)end;return
   end end
  end end end
 end)
 local function vouchers()local n=0;for _,b in pairs(G.GAME.used_vouchers or {})do if b then n=n+1 end end;return n end
 local function used(c,i)
  local d=consume(c)
  if d and d.key and d.consumeable and not c.consumeable.ability['rw720c'..i] then return {set=d.set,key=d.key}end
 end
 local function give(i,d)if d then queue(d.set,d.key,'rw720c'..i)end end
 local function samples(s,c)
  if not c.ending_shop then return end
  local n=math.floor(vouchers()/2);local seen={}
  for _,v in ipairs(H.cards(G.consumeables))do
   local d=H.center(v);if n>0 and d and not seen[d.key] and not v.ability.rw720c31 then seen[d.key]=true;give(31,d);n=n-1 end
  end
 end
 add(31,samples)
 defs[text[31][1]].copy_reward=samples
 add(32,function(s,c)
  s.jars=s.jars or {}
  s.pending=used(c,32) or s.pending
  if c.after and s.pending and (c.scoring_name=='Flush' or c.scoring_name=='Straight Flush')then
   for _,q in ipairs(scoring(c))do local k=suit(q);if nextSuit[k] then s.jars[k]=s.pending;s.pending=nil;break end end
   if count(s.jars)>=4 then for _,k in ipairs(suits)do give(32,s.jars[k])end;s.jars={}end
  end
 end)
 add(33,function(s,c)
  if c.setting_blind then s.pending=nil;s.spent=nil end
  if s.spent then return end
  s.pending=s.pending or used(c,33)
  if round().hands_left==1 and s.pending and (c.first_hand_drawn or c.hand_drawn or c.using_consumeable)then
   s.spent=true;give(33,s.pending);give(33,s.pending)
  end
 end)
 add(34,function(s,c)
  s.marks=s.marks or {};local d=used(c,34)
  if d then local r=s.nextRank or 2;s.marks[r]=d;s.nextRank=r==10 and 2 or r+1 end
  if num(played(c))then local r=rank(c.other_card);give(34,s.marks[r]);s.marks[r]=nil end
 end)
 local function levels(i,s,k,from,to,own)
  if i==35 then
   s.high=s.high or {};local start=math.max(from,s.high[k] or 0);s.high[k]=math.max(start,to)
   if own then return end
   local pool=H.pool('Spectral',function(v)return v.key~='c_soul' and v.key~='c_black_hole' and not v.soul_set end)
   for j=math.floor(start/5)+1,math.floor(to/5)do
    local key=j==4 and to==20 and G.P_CENTERS.c_black_hole and 'c_black_hole' or pick(pool,'spectral')
    if key then queue('Spectral',key,'rw720c35')end
   end
  elseif i==37 and to>from then
   local n=math.floor(to-from);s.reserve=s.reserve or {};s.reserve[k]=(s.reserve[k] or 0)+n;s.stored=(s.stored or 0)+n
  end
 end
 add(35,function()end)
 add(36,function(s,c,p,v)
  if c.setting_blind then s.first=nil end
  if before(c)then
   s.finish=s.first==c.scoring_name and last()
   if not s.first and first()then s.first=c.scoring_name;level(s.first,p.levels,v)end
  end
 end,function(s,c,p)if c.final_scoring_step and s.finish then return H.exponent(p.emult)end end)
 add(37,function(s,c)
  if before(c)then
   local k=c.scoring_name;local t=scoring(c);s.reps={}
   local n=(s.reserve or {})[k] or 0
   if #t>0 and n>0 then
    s.reserve[k]=0;s.stored=(s.stored or 0)-n
    for i,v in ipairs(t)do s.reps[cid(v)]=math.floor(n/#t)+(i<=n%#t and 1 or 0)end
   end
  elseif c.after then s.reps={}end
 end,function(s,c)
  if rep(c)then local n=(s.reps or {})[cid(c.other_card)] or 0;if n>0 then return {repetitions=n}end end
 end)
 defs[text[37][1]].copy_score=nil
 add(38,function(s,c)
  if c.setting_blind then s.minimum=4 end
  if c.after then
   local t=scoring(c);local seen={};for _,q in ipairs(t)do if suit(q)then seen[suit(q)]=true end end
   if #t>=(s.minimum or 4) and count(seen)>=4 then H.adjust_round('hands',1);s.minimum=(s.minimum or 4)+1 end
  end
 end,nil,function(s,p)return {hands=p.hands}end)
 add(39,function(s,c,p)
  if c.setting_blind then s.played=0;s.credited=false end
  if before(c) then
   if (s.played or 0)>0 and not s.credited then s.bonus=(s.bonus or 0)+p.gain end;s.credited=false
   s.played=(s.played or 0)+1
  elseif c.hand_drawn and (s.played or 0)>0 and not s.credited and (round().hands_played or 0)>=s.played then
   s.bonus=(s.bonus or 0)+p.gain;s.credited=true
  elseif H.round_end(c) and s.played==1 then
   local n=math.floor((s.bonus or 0)/2);s.bonus=(s.bonus or 0)-2*n;s.power=(s.power or 1)+n*.05
  end
 end,function(s,c)
  if c.joker_main then return {xmult=2+(s.bonus or 0)}end
  if c.final_scoring_step then return H.exponent(s.power or 1)end
 end)
 add(40,function(s,c,p)
  if c.setting_blind then s.bonus=0 end
  if before(c) and H.boss()then s.bonus=(s.bonus or 0)+p.gain end
  if H.round_end(c)then
   if H.boss_win(c) and H.boss() and not H.boss().disabled then s.base=(s.base or 1)+(s.bonus or 0)/4 end
   s.bonus=0
  end
 end,function(s,c)if c.joker_main then return {xmult=(s.base or 1)+(s.bonus or 0)}end end)
 add(41,nil,function(s,c,p)
  if c.joker_main and G.GAME.dollars<=-20 and H.empty_slots()>0 then return {xmult=H.times(1,p.xmult,H.empty_slots())}end
 end,function(s,p)return {debt=p.credit*H.empty_slots()}end)
 add(42,function(s,c)
  if c.starting_shop then s.credit=G.GAME.dollars<0;s.refund=nil end
  if s.credit and s.refund==nil and (c.buying_card or c.open_booster or c.redeeming_voucher)then
   local v=c.card or c.other_card or c.voucher;local a=v and v.ability
   if a and (a.jfus_rw_shop_epoch==(G.GAME.jfus_rw_shop_epoch or 0) or v.area and (v.area==G.shop_jokers or v.area==G.shop_booster or v.area==G.shop_vouchers))then s.refund=a.jfus_rw_price or v.cost or 0 end
  end
  if c.ending_shop then H.money(s.refund or 0);s.refund=nil;s.credit=nil end
 end,nil,function(s,p)return {debt=p.credit}end)
 local function rarity(d)
  return ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[d.rarity] or d.rarity
 end
 add(43,function(s,c)
  if not c.ending_shop then return end
  local t={}
  for _,v in ipairs(H.cards(G.shop_jokers))do local d=H.center(v);if d and d.set=='Joker' and rarity(d)then local k=rarity(d);t[k]=(t[k] or 0)+1 end end
  for _,v in ipairs(H.cards(G.jokers))do local n=t[rarity(H.center(v) or {})]
   if n then v.ability.extra_value=(v.ability.extra_value or 0)+n;if v.set_cost then v:set_cost()end end
  end
 end,nil,function()return {shop_slots=2}end)
 local function offer(i,n)
  local keys=H.pool('Joker',function(d)return not d.jfus_divine and not d.demo and not d.no_doe and rarity(d)==n end)
  return choices(i,'Joker',H.pick(keys,3,'rw720_offer'..i),1,i==44)
 end
 add(44,function(s,c)
  if c.skipping_booster then s.packs=math.min(2,(s.packs or 0)+1)end
  if c.skip_blind and offer(44,1+(s.packs or 0))then s.packs=0 end
 end)
 local function available(d)
  local owned=G.GAME.used_vouchers or {}
  if not d or d.set~='Voucher' or owned[d.key] or (G.GAME.banned_keys or {})[d.key]then return false end
  for _,k in ipairs(d.requires or {})do if not owned[k]then return false end end
  return true
 end
 add(45,function(s,c)
  if H.boss_win(c)then
   for i=1,math.floor(vouchers()/5)do H.tag(pick(tags(),'treaty'),1,'rw720treaty')end
   choices(45,'Voucher',H.pick(H.pool('Voucher',available),2,'rw720_vouchers'))
  end
 end)
 add(46,function(s,c)
  if c.ending_shop then
   local n=math.min(s.spent or 0,s.bank or 0);H.money(n);s.bank=(s.bank or 0)-n;s.spent=0
  end
 end)
 local function pairsOf(v)
  local t,n,m={},0,0
  for _,q in ipairs(H.cards(G.jokers))do if q~=v then
   local d=H.center(q);local k=d and rarity(d)
   if k then
    local pool=t[k] or {};t[k]=pool;local found
    for i,w in ipairs(pool)do if H.center(w).key~=d.key then found=table.remove(pool,i);break end end
    if found then n=n+1;if edition(q) and edition(found) and edition(q)~=edition(found)then m=m+1 end
    else pool[#pool+1]=q end
   end
  end end
  return n,m
 end
 add(47,nil,function(s,c,p,v)
  if c.joker_main then local _,n=pairsOf(v);if n>0 then return {xmult=H.times(1,p.xmult,n)}end end
 end,function(s,p,v)local n=pairsOf(v);return {joker_slots=n}end)
 local function common(v)return rarity(H.center(v) or {})==1 end
 add(48,function(s,c)
  if H.round_end(c)then local t=H.cards(G.jokers,common);set(t[#t],'e_negative')end
 end,function(s,c,p,v)
  if not c.joker_main then return end
  local on,n=false,0;for _,q in ipairs(H.cards(G.jokers))do if q==v then on=true elseif on and common(q) and H.is_negative(q)then n=n+1 end end
  if n>0 then return {xmult=H.times(1,p.xmult,n)}end
 end)
 add(49,function(s,c)if c.ending_shop then offer(49,3)end end,nil,function(s,p)return {joker_slots=p.joker_slots}end)
 add(50,function(s,c)
  if H.boss_win(c) and H.boss() and not H.boss().disabled and H.tag(pick(tags(),'chicoto'),1,'rw720chicoto')then s.bank=(s.bank or 0)+1 end
 end)
 defs[text[50][1]].actions=function(a,v)
  local s=a.rw720 or {};if (s.bank or 0)<2 or not H.boss_action_ready()then return {}end
  return {{id='rw720chicoto',label='Chicoto · Gastar 2 copias',run=function()
   if s.bank>=2 and H.boss_action_ready() and H.disable_boss(v,{})then s.bank=s.bank-2;return true,'Jefe desactivado' end
   return false,'Solo antes de jugar contra un jefe activo'
  end}}
 end
 local function each(i,fn)
  if not (G and G.GAME and G.jokers)then return end
  for _,v in ipairs(G.jokers.cards or {})do
   if H.active(v) and (H.center(v) or {}).key=='j_jfus_div_'..text[i][1]then
    local a=v.ability.extra;a.rw720=a.rw720 or {};fn(a.rw720,a)
   end
  end
 end
 function M.install()
  if not M.levels and type(level_up_hand)=='function'then
   M.levels=true;local old=level_up_hand
   level_up_hand=function(card,k,instant,n,...)
    local h=G and G.GAME and G.GAME.hands and G.GAME.hands[k]
    local from=h and h.level
    local r=old(card,k,instant,n,...)
    if from and h.level>from then
     local own=card and card.ability and card.ability.rw720c35
     for _,i in ipairs({35,37})do each(i,function(s)levels(i,s,k,from,h.level,own)end)end
    end
    return r
   end
  end
  if not M.tags and type(add_tag)=='function'then
   M.tags=true;local old=add_tag
   add_tag=function(t,...)
    local r=old(t,...)
    if t and t.key and G.P_TAGS and G.P_TAGS[t.key] and H.standard_tag(G.P_TAGS[t.key],t.key)then
     each(46,function(s,a)s.bank=(s.bank or 0)+(a.rw720_cash or 3)end)
    end
    return r
   end
  end
  if not M.shop and G and G.FUNCS and G.FUNCS.reroll_shop then
   M.shop=true;local old=G.FUNCS.reroll_shop
   G.FUNCS.reroll_shop=function(...)
    local cost=round().reroll_cost or 0
    local r=old(...)
    each(46,function(s)s.spent=(s.spent or 0)+math.max(0,cost)end)
    return r
   end
  end
 end
 local E=D.engine
 local keys,claim=E.choice_keys,E.claim
 function E.choice_keys(e)
  if e and e.rw720==2 then return e.keys end
  if e and e.rw720==45 then
   local t={};for _,k in ipairs(e.keys)do if available(G.P_CENTERS[k])then t[#t+1]=k end end;return t
  end
  return keys(e)
 end
 function E.claim(k,q)
  q=q or G.GAME.jfus_choices or {};local e=q[1]
  if not e or not e.rw720 then return claim(k,q)end
  if k=='rw720_pass' and (e.rw720==49 or #E.choice_keys(e)==0)then table.remove(q,1);return true,'Oferta omitida'end
  if e.rw720==49 and H.empty_slots()==0 then return false,'Libera un espacio o pasa'end
  if e.rw720~=2 and e.rw720~=45 then return claim(k,q)end
  local pos;for i,key in ipairs(e.keys)do if k==key then pos=i;break end end
  if not pos then return false,'Opción no válida'end
  if e.rw720==2 then
   if not H.tag(k,1,'rw720tag')then return false,'Etiqueta no disponible'end
  else
   if not available(G.P_CENTERS[k])then return false,'Vale no disponible'end
   local v=SMODS.create_card{set='Voucher',key=k,area=G.play,no_edition=true,skip_materialize=true}
   if not v or not v.redeem then return false,'No se pudo crear el Vale'end
   v.cost=0;v:redeem();if v.start_dissolve then v:start_dissolve()end
  end
  table.remove(e.keys,pos);e.n=e.n-1;if e.n<=0 then table.remove(q,1)end
  return true,e.rw720==2 and 'Etiqueta elegida' or 'Vale elegido'
 end
 return M
end
