-- Studio export 7. Physical progress lives on the Joker, never on a shared center.
return function(H,D,defs,text)
 local M={}
 local labels={xmult='XMulti',mult='Multi',chips='Fichas',emult='Exponente',gain='Incremento',levels='Niveles',hands='Manos',loss='Reducción',discards='Descartes',joker_slots='Espacios',hand_size='Tamaño de mano',credit='Crédito',price='Valor de venta',cash='Dinero',step='Requisito',pct='Porcentaje',bonus='XMulti mejorado',power='Exponente final',factor='Factor',repetitions='Reactivaciones',extra='Reactivaciones de Jota'}
 local suitNames={Spades='Picas',Hearts='Corazones',Diamonds='Diamantes',Clubs='Tréboles'}
 local function round()return G.GAME.current_round or {} end
 local function first()return (round().hands_played or 0)==0 end
 local function last()return round().hands_left==0 end
 local function ante()return G and G.GAME and G.GAME.round_resets and G.GAME.round_resets.ante or 1 end
 local function delta(s,p)return p.hands-math.max(0,ante()-(s.start or ante()))*p.loss end
 local function fmt(n)
  if type(n)=='number' and math.abs(n)<1e9 then return (string.format('%.6f',n):gsub('0+$',''):gsub('%.$',''):gsub('%.',',')) end
  return type(number_format)=='function' and number_format(n) or tostring(n)
 end
 local function display(s,k,p)
  if k=='suit' then return suitNames[s.suit] or s.suit or 'Sin marcar' end
  if k=='royals' then return s.king and (s.queen and 'Ambos' or 'Reyes') or s.queen and 'Reinas' or 'Ninguno' end
  if k=='tags' then
   local t={};for _,key in ipairs(s.tags or {})do
    local d=G and G.localization and G.localization.descriptions and G.localization.descriptions.Tag
    local name=d and d[key] and d[key].name
    t[#t+1]=type(name)=='string' and name or key:gsub('^tag_','')
   end
   return #t>0 and table.concat(t,', ') or 'Ninguna'
  end
  if k=='delta' then return fmt(delta(s,p)) end
  if k=='opening' then return fmt(math.max(1,p.xmult-(s.penalty or 0))) end
  if k=='ending' then return fmt(p.emult+(s.middle or 0)*p.gain) end
  if k=='pardon' then return s.pardon and 'Sí' or 'No' end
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
    f.key='rw719_'..k;defaults[f.key]=n
    f.min=(k=='step' or k=='xmult' or k=='emult' or k=='power') and 1 or 0
    f.max=(k=='emult' or k=='power') and 10 or k=='chips' and 100000 or 100
    f.integer=not (k=='gain' or k=='xmult' or k=='bonus' or k=='power' or k=='emult' or (k=='loss' and i==48))
   end
   fields[#fields+1]=f;return '#'..#fields..'#'
  end)
  for line in body:gmatch('[^|]+')do if #lines>0 then lines[#lines+1]='' end;lines[#lines+1]=line end
  local function params(a)
   local p={}
   for _,f in ipairs(fields)do if f.key then p[f.id]=a[f.key] or f.default end end
   return p
  end
  defs[id]={name=name,state=defaults,desc=lines,studio_fields=fields,studio_revision='rw071.9',
   vars=function(a,v)
    local p,s,out=params(a),a.rw719 or {},{}
    for n,f in ipairs(fields)do
     if f.key then
      local k=f.id
      local field=({bonus='xmult',power='emult',extra='repetitions',credit='debt',cash='dollars',gain='permanent'})[k] or k
      local raw=k=='step' or k=='loss' or k=='price' or k=='factor' or k=='pct'
      out[n]=fmt(raw and p[k] or D.dong.amount(v,nil,field,p[k]))
     else out[n]=display(s,f.id,p) end
    end
    return out
   end,
   calculate=function(a,c,v)
    a.rw719=a.rw719 or {};local s,p=a.rw719,params(a)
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
   copy_score=score and function(a,c,v)return score(a.rw719 or {},c,params(a),v)end,
   passive=passive and function(a,v)a.rw719=a.rw719 or {};return passive(a.rw719,params(a),v)end}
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
 local function undrawn()return H.cards(G.deck,function(v)return not H.was_drawn(v)end)end
 local function removed(c)
  local t,seen={},{}
  if c.remove_playing_cards then for _,v in ipairs(c.removed or c.cards or {})do if not seen[v]then seen[v]=true;t[#t+1]=v end end end
  return t
 end
 local function eligible(v)return H.live(v) and not v.jfus_destroy_pending and not (v.ability and (v.ability.eternal or v.ability.jfus_lineage_anchor)) and not (SMODS.is_eternal and SMODS.is_eternal(v,{destroying_cards=true})) end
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
 local function pick(t,k)return H.pick(t,1,'rw719_'..k)[1]end
 local function queue(set,key,origin,data)
  return H.queue_negative_consumable(set,key,origin,nil,data)
 end
 local function uid(s)
  if not s.owner then G.GAME.jfus719serial=(G.GAME.jfus719serial or 0)+1;s.owner=G.GAME.jfus719serial end
  return s.owner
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
 local function rarity(d)return ({Common=1,Uncommon=2,Rare=3,common=1,uncommon=2,rare=3})[d.rarity] or d.rarity end
 local function choice(i,price)
  local function pool(n)return H.pool('Joker',function(d)return rarity(d)==n and not d.jfus_divine end) end
  local keys={}
  if i==4 then for n=1,2 do local k=pick(pool(n),'pair');if k then keys[#keys+1]=k end end
  else keys=H.pick(pool(3),3,'rw719_rare') end
  if #keys>0 then
   local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q
   q[#q+1]={keys=keys,set='Joker',n=1,negative=true,source=text[i][2],non_divine=true,rw719_pair=price}
  end
 end
 function M.reward(entry,new)
  if not entry.rw719_pair or not new.ability or new.ability.jfus719paid then return end
  local d=H.center(new)
  for _,v in ipairs(H.cards(G.jokers))do
   local other=H.center(v)
   if other and other.key~=d.key and rarity(other)==rarity(d) and not v.ability.jfus719paid then
    for _,p in ipairs({v,new})do
     p.ability.jfus719paid=true;p.ability.extra_value=(p.ability.extra_value or 0)+entry.rw719_pair
     if p.set_cost then pcall(p.set_cost,p) end
    end
    break
   end
  end
 end
 D.engine.reward719=M.reward
 -- Ranks, consumables, rewards and discards
 add(1,function(s,c,p,v)
  if before(c) and count(family(c))==3 then level(c.scoring_name,p.levels,v) end
 end,function(s,c)
  if c.joker_main then return {mult=count(family(c))*(hand(c).mult or 0)} end
 end)
 add(2,function(s,c)
  if c.setting_blind then s.seen={} end
  if not before(c)then return end
  s.seen=s.seen or {};local k=c.scoring_name
  if s.seen[k]then return end
  local pool=H.pool('Planet',function(d)return d.config and (d.config.hand_type==k or d.config.consumeable and d.config.consumeable.hand_type==k)end)
  if pool[1] and queue('Planet',pool[1])then s.seen[k]=true end
 end)
 add(3,function(s,c)
  if c.setting_blind then s.used=0 end
  if consume(c) and consume(c).set=='Spectral'then s.used=(s.used or 0)+1 end
 end,function(s,c,p)
  if c.joker_main and first()then
   local n=#H.cards(G.consumeables,function(v)return (H.center(v) or {}).set=='Spectral'end)
   if n>0 then return {xmult=H.times(1,p.xmult,n)} end
  elseif c.final_scoring_step and last()then return H.exponent(p.emult+p.gain*(s.used or 0)) end
 end)
 add(4,function(s,c,p)if H.boss_win(c) then choice(4,p.price) end end)
 -- Destruction bonuses are settled only when the engine reports actual removals.
 local function sacrifice(s,c,stone)
  if c.setting_blind or c.pre_discard then s.pending={} end
  if not H.discard(c) or c.hook or not c.full_hand then return end
  local v=c.other_card
  if stone and #c.full_hand==1 and not H.stone(v)then change(v,'m_stone');return end
  if not eligible(v) or not (stone and H.stone(v) or not stone and #c.full_hand==1 and H.face(v))then return end
  s.pending=s.pending or {}
  local ids={}
  for _,card in ipairs(keep(c))do
   if stone and not H.enhanced(card) or not stone and suit(card) and suit(card)==suit(v)then ids[cid(card)]=true end
  end
  s.pending[cid(v)]=ids
  return {remove=true}
 end
 local function settle(s,c,k,n)
  for _,lost in ipairs(removed(c))do
   local ids=s.pending and s.pending[cid(lost)]
   if ids then
    s.pending[cid(lost)]=nil
    for _,p in ipairs(H.cards(G.playing_cards))do if ids[cid(p)] then H.buff(p,k,n) end end
   end
  end
 end
 add(6,function(s,c,p)settle(s,c,'perma_bonus',p.chips);return sacrifice(s,c,true) end)
 add(7,function(s,c,p)
  if c.setting_blind then s.count=0 end
  for _,v in ipairs(removed(c))do if H.face(v) then s.count=(s.count or 0)+1 end end
  if H.round_end(c) then
   for _,v in ipairs(H.pick(undrawn(),s.count or 0,'rw719_heir'))do
    addX(v,p.gain);if not v.seal and v.set_seal then v:set_seal('Red',true,true) end
   end
   s.count=0
  end
 end)
 local function vouchers()local n=0;for _,b in pairs(G.GAME.used_vouchers or {})do if b then n=n+1 end end;return n end
 add(8,nil,function(s,c,p)
  if c.joker_main and G.GAME.dollars<0 then return {mult=vouchers()*p.mult*fraction(-G.GAME.dollars,100/p.step)} end
 end,function(s,p)return {debt=vouchers()*p.credit}end)
 add(9,function(s,c)
  s.tags=s.tags or {}
  if c.skip_blind then local k=pick(H.tag_keys(H.standard_tag),'tag');if k then s.tags[#s.tags+1]=k end end
  if H.boss_win(c)then
   local rest,seen={},{}
   for _,k in ipairs(s.tags)do
    if H.tag(k,seen[k] and 1 or 2,'jfus719king')then seen[k]=true else rest[#rest+1]=k end
   end
   s.tags=rest
  end
 end)
 -- Re-evaluate the neighbour's discard context once per adjacent Stone.
 local function gravel(s,c)
  if not H.discard(c) or c.hook or c.jfus_rw_discard_replay or not SMODS.calculate_context then return end
  local cards=c.full_hand or {}
  for i,v in ipairs(cards)do if v==c.other_card then
   for _,j in ipairs({i-1,i+1})do
    if cards[j] and H.stone(cards[j]) and H.live(v) and not v.jfus_destroy_pending then
     local ctx={};for k,val in pairs(c)do ctx[k]=val end
     ctx.jfus_rw_discard_replay=true;ctx.blueprint=nil;ctx.blueprint_card=nil
     SMODS.calculate_context(ctx)
    end
   end
   break
  end end
 end
 add(11,gravel);defs[text[11][1]].copy_reward=gravel
 add(12,nil,function(s,c,p)
  if not c.joker_main then return end
  local n=H.empty_slots();local money=0
  for _,v in ipairs(H.cards(G.jokers))do money=money+(v.sell_cost or 0) end
  local premium=math.min(n,math.max(0,math.floor(money/p.step)))
  if n>0 then return {xmult=H.times(H.times(1,p.bonus,premium),p.xmult,n-premium)} end
 end)
 add(13,function(s,c,p)
  if c.setting_blind then s.suit=nil end
  if not drawn(c)then return end
  if not s.suit and #c.full_hand==1 then s.suit=suit(c.full_hand[1])end
  if not s.suit then return end
  for _,v in ipairs(c.full_hand)do if suit(v)==s.suit then
   for _,q in ipairs(keep(c))do if suit(q)==s.suit then reps(q,p.repetitions) end end
   break
  end end
 end)
 local function memorize(s,c)
  if c.setting_blind then s.types={};s.count=0 end
  if not before(c)then return end
  s.types=s.types or {}
  if not s.types[c.scoring_name]then s.types[c.scoring_name]=true;s.count=count(s.types) end
  local keys={};for k in pairs(s.types)do keys[#keys+1]=k end;table.sort(keys)
  return keys
 end
 add(14,function(s,c,p,v)
  if c.setting_blind then s.paid=false end
  local keys=memorize(s,c)
  if keys and not s.paid and #keys>=p.step then
   s.paid=true;H.adjust_round('hands',1)
   for _,k in ipairs(keys)do level(k,p.levels,v)end
  end
 end,nil,function(s,p)return {hands=p.hands}end)
 local function right(v)
  for i,x in ipairs(G.jokers.cards)do if x==v then return #G.jokers.cards-i end end;return 0
 end
 add(15,nil,function(s,c,p,v)
  if c.joker_main and right(v)>0 then return {xmult=H.times(1,p.xmult,right(v))}end
 end,function(s,p,v)return {joker_slots=p.joker_slots,hand_size=-math.floor(right(v)/p.step)}end)
 add(16,function(s,c,p,v)
  for _,k in ipairs(memorize(s,c) or {})do level(k,p.levels,v) end
 end)
 add(17,function(s,c)
  if c.setting_blind then s.king=nil;s.queen=nil end
  if drawn(c) and #c.full_hand==1 then
   local r=rank(c.full_hand[1]);if r==13 then s.queen=true elseif r==12 then s.king=true end
  end
 end,function(s,c,p)
  if played(c)then local r=rank(c.other_card);if r==12 and s.queen or r==13 and s.king then return {xmult=p.xmult}end end
 end)
 add(18,function(s,c,p)
  if c.setting_blind then s.source=nil;s.spent=false end
  if c.after then s.source=hand_chips;s.bank=0 end
  local d=consume(c)
  if d then
   local a=c.consumeable.ability or {}
   if type(a.jfus719copy)=='table' then
    if a.jfus719copy.owner==uid(s)then s.bank=(s.bank or 0)+a.jfus719copy.chips end
   elseif s.source and not s.spent and d.key then
    s.spent=queue(d.set,d.key,'jfus719copy',{owner=uid(s),chips=fraction(s.source,p.pct)})
   end
  end
  if c.joker_main and (s.bank or 0)>0 then local n=s.bank;s.bank=0;return {chips=n} end
 end)
 add(19,function(s,c,p,v)
  if c.before and last() and H.boss()then H.disable_boss(v,c) end
 end,function(s,c,p)
  if c.final_scoring_step and H.boss() and (first() or last()) then return H.exponent(last() and p.power or p.emult) end
 end)
 add(20,function(s,c,p)
  if c.setting_blind then s.rank=nil end
  local r=rank(played(c))
  if r then s.rank=not s.rank and r or s.rank==r and r or -1 end
  if H.round_end(c) and s.rank and s.rank>0 then
   for _,v in ipairs(undrawn())do if rank(v)==s.rank then reps(v,p.repetitions) end end
  end
 end)
 add(21,function(s,c,p)
  if c.setting_blind then s.count=0 end
  if H.discard(c) then s.count=(s.count or 0)+1 end
  if H.round_end(c)then
   local n=s.count or 0
   for _,v in ipairs(undrawn())do H.buff_card(v,p.chips*n,p.mult*n,0) end
   s.count=0
  end
 end)
 -- Transformations and per-card state
 add(22,function(s,c,p)
  for _,v in ipairs(removed(c))do if rank(v)==12 then
   local changed=false
   for _,q in ipairs(H.cards(G.playing_cards))do if rank(q)==11 and q.set_base then
    local st=SMODS.Suits and SMODS.Suits[suit(q)]
    local front=G.P_CARDS[(st and st.card_key or suit(q):sub(1,1))..'_Q']
    if front then q:set_base(front);H.buff(q,'perma_mult',p.mult);changed=true end
   end end
   if not changed and suit(v)then queen(suit(v),'m_glass',G.discard,function(q)q:set_seal('Red',true,true)end)end
   break
  end end
 end)
 add(23,function(s,c)
  if c.setting_blind then s.created=nil end
  if c.first_hand_drawn and not s.created then
   s.created=true
   queen(pick(suits,'gold'),'m_gold',G.hand,function(q)s.gold=cid(q)end)
  end
  if H.round_end(c)then
   for _,v in ipairs(H.cards(G.hand))do if cid(v)==s.gold and rank(v)==12 and not v.edition then v:set_edition({polychrome=true},true,true)end end
   s.gold=nil
  end
 end)
 add(24,function(s,c,p)
  if not drawn(c)then return end
  local n={}
  for _,v in ipairs(c.full_hand)do local r=rank(v);if r then n[r]=(n[r] or 0)+1 end end
  for _,v in ipairs(keep(c))do if (n[rank(v)] or 0)>=p.step then addX(v,p.gain) end end
 end)
 add(25,function(s,c,p)
  if c.setting_blind then s.suit=pick(suits,'suit') end
  if s.suit and suit(played(c))==s.suit then
   for _,v in ipairs(H.cards(G.playing_cards))do if suit(v)==s.suit then addX(v,p.gain) end end
  end
 end)
 add(26,function(s,c)
  local d=consume(c)
  if not d or not d.key or c.consumeable.ability.jfus719trio then return end
  s.trio=s.trio or {}
  for _,item in ipairs(s.trio)do if item.key==d.key then return end end
  table.insert(s.trio,{key=d.key,set=d.set});s.count=#s.trio
  if s.count==3 then
   local spec={}
   for _,item in ipairs(s.trio)do if item.set=='Spectral' then spec[#spec+1]=item end end
   local a,b=pick(spec,'spectral'),pick(s.trio,'any')
   s.trio={};s.count=0
   if a then queue(a.set,a.key,'jfus719trio') end
   queue(b.set,b.key,'jfus719trio')
  end
 end)
 add(27,function(s,c,p)
  if c.setting_blind then s.created=false;s.epoch=(s.epoch or 0)+1 end
  if not s.created then for _,v in ipairs(removed(c))do if H.face(v) then
   local pool=H.pool('Spectral',function(d)return not d.hidden and d.key~='c_soul' and d.key~='c_black_hole' and not d.soul_set end)
   local k=pick(pool,'seance')
   if k then s.created=queue('Spectral',k,'jfus719seance',{owner=uid(s),epoch=s.epoch}) end
   break
  end end end
  if consume(c)then
   local a=c.consumeable.ability.jfus719seance
   if type(a)=='table' and a.owner==uid(s) and a.epoch==s.epoch then s.ready=true end
  end
  if c.final_scoring_step and s.ready then s.ready=false;return H.exponent(p.emult)end
 end)
 add(28,function(s,c,p)
  if not H.round_end(c)then return end
  local n,pool=0,{}
  for _,v in ipairs(undrawn())do
   if H.enhanced(v) then addX(v,p.gain);n=n+1 else pool[#pool+1]=v end
  end
  local options=H.pool('Enhanced',function(d)return d.key~='m_stone' and not d.replace_base_card end)
  for _,v in ipairs(H.pick(pool,math.floor(n/p.step),'rw719_star'))do
   local k=pick(options,'enhance');if k then change(v,k) end
  end
 end)
 add(29,nil,function(s,c,p)
  if not num(played(c))then return end
  local prev
  for _,v in ipairs(c.scoring_hand or {})do
   if v==c.other_card then
    if not prev then return end
    local diff=math.abs(rank(v)-prev)
    if diff==0 then return {xmult=p.xmult} end
    return {chips=diff*p.chips}
   elseif not v.debuff and num(v)then prev=rank(v) end
  end
 end)
 add(30,function(s,c,p)
  if not s.start then s.start=ante() end
  if c.joker_main and (s.bank or 0)>0 then s.bank=s.bank-1;return {xmult=p.xmult} end
  if H.round_end(c)then s.bank=math.max(0,round().hands_left or 0) end
 end,nil,function(s,p,v)
  if not s.start and v and H.active(v)then s.start=ante() end
  return {hands=delta(s,p)}
 end)
 local function leftover(c,one)
  local scored={}
  for _,v in ipairs(c.scoring_hand or {})do scored[v]=true end
  for _,v in ipairs(c.full_hand or {})do
   if H.live(v) and not scored[v] and not H.stone(v) and (not one or not H.enhanced(v)) then
    change(v,'m_stone');if one then return end
   end
  end
 end
 add(31,function(s,c)
  if c.after then
   leftover(c,true)
   for _,v in ipairs(c.scoring_hand or {})do if H.live(v) and not v.debuff and H.stone(v) and not v.edition then
    v:set_edition({[pick({'foil','holo','polychrome'},'polish')]=true},true,true)
   end end
  end
 end)
 add(32,function(s,c)
  if c.setting_blind then s.bank=0 end
  if c.before then s.paid={} end
  if drawn(c)then
   local k,q=false,false
   for _,v in ipairs(c.full_hand)do k=k or rank(v)==13;q=q or rank(v)==12 end
   if k and q then s.bank=(s.bank or 0)+1 end
  end
 end,function(s,c,p)
  if rep(c) and face(c.other_card) and (s.bank or 0)>0 then
   local id=cid(c.other_card);s.paid=s.paid or {}
   if not s.paid[id]then
    s.bank=s.bank-1;s.paid[id]=true
    return {repetitions=rank(c.other_card)==11 and p.extra or p.repetitions}
   end
  end
 end)
 defs[text[32][1]].copy_score=nil
 add(33,function(s,c,p)settle(s,c,'jfus_perma_reps',p.repetitions);return sacrifice(s,c,false) end)
 add(34,function(s,c)
  if c.setting_blind then s.used=nil;s.first=nil end
  if c.before then s.first=first() end
  if not c.after or s.used or s.first==false or s.first==nil and not first() then return end
  s.used=true
  for _,v in ipairs(c.full_hand or {})do if rank(v)==12 then return end end
  for _,v in ipairs(c.scoring_hand or {})do if rank(v)==13 and not v.debuff and suit(v)then
   queen(suit(v),'c_base',G.hand,function(q)q:set_seal(v.seal or 'Red',true,true)end);return
  end end
 end)
 add(35,function(s,c,p)
  if played(c) and G.GAME.dollars<0 then s.bank=(s.bank or 0)+p.cash end
  if H.round_end(c)then H.money(s.bank or 0);s.bank=0 end
 end,nil,function(s,p)return {debt=p.credit}end)
 add(36,nil,function(s,c,p)
  local r=rank(c.other_card)
  if (played(c) or H.held(c)) and (r==12 or r==13) then return {xmult=p.xmult} end
 end)
 add(37,function(s,c)
  for _,v in ipairs(removed(c))do if H.face(v) then
   local base=v.config and v.config.card
   if not base or not base.suit then base=G.P_CARDS and G.P_CARDS.S_2 end
   make(base,'m_stone',G.discard,function(q)
    q.ability.perma_bonus=(v.ability or {}).perma_bonus or 0
    if v.edition then local ed={};for k,a in pairs(v.edition)do ed[k]=a end;q:set_edition(ed,true,true)end
   end)
  end end
 end,function(s,c,p)if played(c) and H.stone(c.other_card)then return {xmult=p.xmult}end end)
 add(38,function(s,c)if c.after then leftover(c,false) end end,function(s,c)
  if not rep(c)then return end
  local r=rank(c.other_card)
  if r~=12 and r~=13 then return end
  local n,firstCard=0,nil
  for _,v in ipairs(c.scoring_hand or {})do
   if not v.debuff then
    if H.stone(v)then n=n+1 elseif rank(v)==r and not firstCard then firstCard=v end
   end
  end
  if n>0 and firstCard==c.other_card then return {repetitions=n}end
 end)
 add(39,nil,function(s,c,p)
  if H.held(c) and rank(c.other_card)==12 then
   local a=keep(c)
   for i,v in ipairs(a)do if v==c.other_card then
    return {xmult=H.times(1,p.xmult,1+(num(a[i-1]) and 1 or 0)+(num(a[i+1]) and 1 or 0))}
   end end
  end
 end,function(s,p)return {hand_size=p.hand_size}end)
 add(40,function(s,c,p)
  if num(played(c))then s.bank=(s.bank or 0)+p.chips*#keep(c) end
 end,function(s,c)if num(played(c))then return {chips=s.bank or 0}end end)
 add(41,function(s,c)
  if c.setting_blind then s.rescued=false end
  if c.before then
   s.finish=last() and round().discards_left==0
   if last() and round().discards_left==1 and not s.rescued then
    s.rescued=true;H.adjust_round('discards',-1);H.adjust_round('hands',1)
   end
  end
 end,function(s,c,p)if c.final_scoring_step and s.finish then return H.exponent(p.emult)end end,
 function(s,p)return {discards=p.discards}end)
 add(42,function(s,c,p,v)
  if c.setting_blind then s.bank=0;s.source=nil;s.paid=0 end
  if c.after then s.source=(hand_chips or 0)-(s.paid or 0);if s.source<0 then s.source=0 end;s.paid=0 end
  if drawn(c) and s.source then s.bank=fraction(s.source,p.pct*#c.full_hand);s.source=nil end
  if c.joker_main and (s.bank or 0)>0 then local n=s.bank;s.paid=D.dong.amount(v,c,'chips',n);s.bank=0;return {chips=n}end
 end,nil,function(s,p)return {discards=p.discards}end)
 add(43,function(s,c,p)
  local v=played(c)
  if num(v) and rank(v)>2 then H.buff_deck(function(q)return rank(q)==rank(v)-1 end,0,p.mult,0) end
 end,function(s,c,p)if rank(played(c))==2 then return {xmult=p.xmult}end end)
 -- Some loaders send skip_blind only after changing blind_on_deck.
 local captured
 function M.install()
  if M.installed or not (G and G.FUNCS and type(G.FUNCS.skip_blind)=='function')then return end
  M.installed=true
  local old=G.FUNCS.skip_blind
  G.FUNCS.skip_blind=function(...)
   local game=G.GAME
   local r=game and game.round_resets
   captured=r and r.blind_tags and {game=game,key=r.blind_tags[game.blind_on_deck],ante=r.ante}
   return old(...)
  end
 end
 local function skipTag(c)
  local r=G.GAME.round_resets or {}
  local tags=r.blind_tags or {}
  local tag=c.tag or c.skip_tag or c.blind_tag
  if type(tag)=='table'then tag=tag.key end
  if type(tag)=='string'then return tag end
  if captured and captured.game==G.GAME and captured.ante==r.ante and captured.key then return captured.key end
  local b=c.blind or {}
  if type(b)=='table' and b.key=='bl_small' then return tags.Small end
  if type(b)=='table' and b.key=='bl_big' then return tags.Big end
  return tags[r.blind_on_deck or G.GAME.blind_on_deck]
 end
 local function upgrade(key)
  for _,id in ipairs(H.tag_keys())do
   local cfg=G.P_TAGS[id].config or {}
   local base=cfg.aij and cfg.aij.upgrade
   if base==key or type(base)=='string' and 'tag_'..base==key then return id end
  end
  return key
 end
 add(44,function(s,c)
  s.tags=s.tags or {}
  if c.skip_blind then
   local k=skipTag(c)
   if k and G.P_TAGS[k] and H.standard_tag(G.P_TAGS[k],k)then s.tags[#s.tags+1]=k end
  elseif c.skipping_booster and s.tags[1] and H.tag(upgrade(s.tags[1]),1,'jfus719seal')then table.remove(s.tags,1) end
 end)
 add(45,nil,function(s,c,p)
  if not played(c) then return end
  local r=rank(c.other_card);if r~=11 and r~=13 then return end
  for _,v in ipairs(keep(c))do if rank(v)==12 and not v.debuff then
   local set=family(c);local f=set[11] and set[13] and p.factor or 1
   if r==11 then return {chips=(hand(c).chips or 0)*f} end
   return {mult=(hand(c).mult or 0)*f}
  end end
 end)
 local courses={Pair='pair',['Three of a Kind']='three',['Four of a Kind']='four'}
 add(46,function(s,c,p,v)
  if drawn(c) and G.FUNCS and G.FUNCS.get_poker_hand_info then
   local field=courses[G.FUNCS.get_poker_hand_info(c.full_hand)]
   if field then s[field]=(s[field] or 0)+p.levels end
  elseif before(c)then
   local field=courses[c.scoring_name]
   if field and (s[field] or 0)>0 then level(c.scoring_name,s[field],v);s[field]=0 end
  end
 end)
 add(47,function(s,c)
  if c.setting_blind then s.used=false end
  if c.after and not s.used then
   local keys,firstCard={},nil
   for _,v in ipairs(c.scoring_hand or {})do if H.enhanced(v) and not v.debuff then
    keys[H.center(v).key]=true
    if not firstCard and H.live(v) and not v.edition then firstCard=v end
   end end
   if count(keys)>=3 and firstCard then firstCard:set_edition({negative=true},true,true);s.used=true end
  end
 end,function(s,c,p)if played(c) and H.is_negative(c.other_card) then return {xmult=p.xmult}end end)
 add(48,function(s,c,p)
  if c.setting_blind then s.penalty=(s.middle or 0)*p.loss;s.middle=0 end
  if c.before and not first() and not last()then s.middle=(s.middle or 0)+1 end
 end,function(s,c,p)
  if c.joker_main and first()then return {xmult=math.max(1,p.xmult-(s.penalty or 0))} end
  if c.final_scoring_step and last()then return H.exponent(p.emult+p.gain*(s.middle or 0)) end
 end)
 local function suitsOf(c)
  local t={};for _,v in ipairs(c.scoring_hand or {})do if suit(v) and not v.debuff then t[suit(v)]=true end end;return t
 end
 local function palette(s,c,p)
  if not s.prev then return 0 end
  local n=0;for k in pairs(suitsOf(c))do if not s.prev[k]then n=n+1 end end
  return fraction(s.chips or 0,n*p.pct)
 end
 -- Sum the payouts from this physical source and Blueprint copies only
 -- during scoring. They must not seed the next hand's percentage.
 local paid=setmetatable({},{__mode='k'})
 add(49,function(s,c,p,v)
  if c.setting_blind then s.prev=nil;s.chips=0 end
  if c.before or c.setting_blind then paid[v]=nil end
  if c.after then
   local earned=paid[v] or 0;paid[v]=nil
   s.chips=(hand_chips or 0)-earned;if s.chips<0 then s.chips=0 end
   s.prev=suitsOf(c)
  end
 end,function(s,c,p,v)
  if c.joker_main then
   local n=palette(s,c,p)
   if n>0 then
    paid[v]=(paid[v] or 0)+D.dong.amount(v,c,'chips',n)
    return {chips=n}
   end
  end
 end)
 add(50,function(s,c,p,v)
  if c.setting_blind then
   s.discarded=false
   if (c.blind and c.blind.boss) or H.boss()then
    if s.pardon then H.disable_boss(v,c);s.pardon=false end
    choice(50)
   end
  elseif drawn(c) or H.discard(c) and not c.hook then s.discarded=true
  elseif H.boss_win(c) and not s.discarded and (round().discards_used or 0)==0 then s.pardon=true end
 end)
 add(51,function(s,c)
  if c.setting_blind then s.used=false end
  if c.before and not s.used then
   for _,v in ipairs(c.scoring_hand or {})do if H.live(v) and not v.edition and not v.debuff then
    v:set_edition({negative=true},true,true);s.used=true;break
   end end
  end
 end,function(s,c)
  if played(c) and H.is_negative(c.other_card) then
   local n=0;for _,v in ipairs(keep(c))do n=n+(H.stone(v) and 50 or (v.base or {}).nominal or 0) end
   return {chips=n}
  end
 end)
 defs[text[30][1]].eternal_compat=false
 return M
end
